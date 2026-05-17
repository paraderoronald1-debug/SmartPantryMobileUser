from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel


class AiRecommendationRequest(BaseModel):
    monthly_budget: Decimal | None = None
    household_size: int | None = None
    dietary_notes: str | None = None


class AiRecommendationResponse(BaseModel):
    recommendations: list[str]
    insights: list[str]
    grocery_suggestions: list[str]
    predicted_monthly_spend: Decimal
    waste_risk_score: int
    generated_at: datetime
    source: str
