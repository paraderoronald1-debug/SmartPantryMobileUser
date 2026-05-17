from decimal import Decimal

from pydantic import BaseModel


class AnalyticsSummaryRead(BaseModel):
    total_spend: Decimal
    waste_score: int
    budget_saved: Decimal
    monthly_prediction: Decimal
    expiring_this_week: int
    low_stock_items: int


class ChartPoint(BaseModel):
    label: str
    value: float


class AnalyticsChartsRead(BaseModel):
    monthly_spending: list[ChartPoint]
    waste_distribution: list[ChartPoint]
    pantry_consumption: list[ChartPoint]
    savings_overview: list[ChartPoint]
