import json
from datetime import date, datetime, timezone
from decimal import Decimal
from uuid import UUID

import httpx
from sqlalchemy.orm import Session

from app.core.config import settings
from app.models.budget_report import BudgetReport
from app.models.enums import PantryStatus
from app.repositories.budget_report_repository import BudgetReportRepository
from app.repositories.pantry_repository import PantryRepository
from app.schemas.ai import AiRecommendationRequest, AiRecommendationResponse
from app.services.analytics_service import AnalyticsService


class AiService:
    def __init__(self) -> None:
        self.pantry = PantryRepository()
        self.analytics = AnalyticsService()
        self.reports = BudgetReportRepository()

    async def budget_plan(
        self,
        db: Session,
        user_id: UUID,
        payload: AiRecommendationRequest,
    ) -> AiRecommendationResponse:
        items = self.pantry.all_for_user(db, user_id)
        summary = self.analytics.summary(db, user_id)
        response = await self._groq_budget_plan(items, summary, payload)
        if response is None:
            response = self._fallback_budget_plan(items, summary)

        report = BudgetReport(
            user_id=user_id,
            month=date.today().replace(day=1),
            total_spend=summary.total_spend,
            predicted_spend=response.predicted_monthly_spend,
            recommendations=response.recommendations,
            insights=response.insights,
        )
        self.reports.create(db, report)
        return response

    async def _groq_budget_plan(self, items, summary, payload: AiRecommendationRequest) -> AiRecommendationResponse | None:
        if not settings.groq_api_key:
            return None

        pantry_snapshot = [
            {
                "name": item.name,
                "category": item.category,
                "quantity": float(item.quantity),
                "unit": item.unit,
                "expiration_date": item.expiration_date.isoformat(),
                "status": item.status.value,
                "estimated_price": float(item.estimated_price),
            }
            for item in items[:60]
        ]
        prompt = {
            "task": "Generate a Smart Pantry budget and waste reduction plan.",
            "required_json_keys": [
                "recommendations",
                "insights",
                "grocery_suggestions",
                "predicted_monthly_spend",
                "waste_risk_score",
            ],
            "pantry_items": pantry_snapshot,
            "analytics_summary": summary.model_dump(mode="json"),
            "household_context": payload.model_dump(mode="json"),
        }

        async with httpx.AsyncClient(timeout=30) as client:
            result = await client.post(
                "https://api.groq.com/openai/v1/chat/completions",
                headers={"Authorization": f"Bearer {settings.groq_api_key}"},
                json={
                    "model": settings.groq_model,
                    "messages": [
                        {
                            "role": "system",
                            "content": "Return compact valid JSON only. No markdown.",
                        },
                        {"role": "user", "content": json.dumps(prompt)},
                    ],
                    "temperature": 0.4,
                    "response_format": {"type": "json_object"},
                },
            )
        if result.status_code >= 400:
            return None

        content = result.json()["choices"][0]["message"]["content"]
        data = json.loads(content)
        return AiRecommendationResponse(
            recommendations=list(data.get("recommendations", []))[:6],
            insights=list(data.get("insights", []))[:6],
            grocery_suggestions=list(data.get("grocery_suggestions", []))[:8],
            predicted_monthly_spend=Decimal(str(data.get("predicted_monthly_spend", summary.monthly_prediction))),
            waste_risk_score=int(data.get("waste_risk_score", summary.waste_score)),
            generated_at=datetime.now(timezone.utc),
            source="groq",
        )

    def _fallback_budget_plan(self, items, summary) -> AiRecommendationResponse:
        expiring = [item for item in items if item.status in {PantryStatus.expiring_soon, PantryStatus.expired}]
        low_stock = [item for item in items if item.status == PantryStatus.low_stock]
        recommendations = [
            "Use expiring pantry stock before reordering.",
            "Delay non-essential snacks until core staples are restocked.",
            "Plan two meals around items expiring within seven days.",
        ]
        if low_stock:
            recommendations.append(
                "Restock low-quantity essentials: " + ", ".join(item.name for item in low_stock[:4]) + "."
            )
        insights = [
            f"{len(expiring)} item(s) require waste-prevention attention.",
            f"Projected monthly spend is {summary.monthly_prediction}.",
            "Buying smaller quantities of short-shelf-life items can reduce waste.",
        ]
        grocery_suggestions = [item.name for item in low_stock[:8]] or ["Rice", "Eggs", "Vegetables", "Cooking oil"]
        return AiRecommendationResponse(
            recommendations=recommendations,
            insights=insights,
            grocery_suggestions=grocery_suggestions,
            predicted_monthly_spend=summary.monthly_prediction,
            waste_risk_score=summary.waste_score,
            generated_at=datetime.now(timezone.utc),
            source="local_fallback",
        )
