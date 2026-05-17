from collections import defaultdict
from datetime import date
from decimal import Decimal
from uuid import UUID

from sqlalchemy.orm import Session

from app.models.enums import PantryStatus
from app.repositories.pantry_repository import PantryRepository
from app.schemas.analytics import AnalyticsChartsRead, AnalyticsSummaryRead, ChartPoint


class AnalyticsService:
    def __init__(self) -> None:
        self.pantry = PantryRepository()

    def summary(self, db: Session, user_id: UUID) -> AnalyticsSummaryRead:
        items = self.pantry.all_for_user(db, user_id)
        total_spend = sum((item.estimated_price for item in items), Decimal("0"))
        expired = [item for item in items if item.status == PantryStatus.expired]
        expiring = [item for item in items if item.status == PantryStatus.expiring_soon]
        low_stock = [item for item in items if item.status == PantryStatus.low_stock]
        waste_score = min(100, int((len(expired) * 24) + (len(expiring) * 11)))
        monthly_prediction = total_spend * Decimal("1.16") if items else Decimal("0")
        budget_saved = max(Decimal("0"), monthly_prediction - total_spend)
        expiring_this_week = sum(1 for item in items if 0 <= (item.expiration_date - date.today()).days <= 7)

        return AnalyticsSummaryRead(
            total_spend=total_spend,
            waste_score=waste_score,
            budget_saved=budget_saved,
            monthly_prediction=monthly_prediction,
            expiring_this_week=expiring_this_week,
            low_stock_items=len(low_stock),
        )

    def charts(self, db: Session, user_id: UUID) -> AnalyticsChartsRead:
        items = self.pantry.all_for_user(db, user_id)
        monthly_spend: dict[str, Decimal] = defaultdict(lambda: Decimal("0"))
        waste_by_category: dict[str, int] = defaultdict(int)
        consumption_by_item: dict[str, float] = defaultdict(float)

        for item in items:
            month = item.purchase_date.strftime("%b")
            monthly_spend[month] += item.estimated_price
            consumption_by_item[item.name] += float(item.quantity)
            if item.status in {PantryStatus.expired, PantryStatus.expiring_soon}:
                waste_by_category[item.category] += 1

        savings = []
        running_saved = Decimal("0")
        for label, spend in sorted(monthly_spend.items()):
            running_saved += spend * Decimal("0.08")
            savings.append(ChartPoint(label=label, value=float(running_saved)))

        return AnalyticsChartsRead(
            monthly_spending=[ChartPoint(label=label, value=float(value)) for label, value in sorted(monthly_spend.items())],
            waste_distribution=[ChartPoint(label=label, value=float(value)) for label, value in waste_by_category.items()],
            pantry_consumption=[
                ChartPoint(label=label, value=value)
                for label, value in sorted(consumption_by_item.items(), key=lambda pair: pair[1], reverse=True)[:8]
            ],
            savings_overview=savings,
        )
