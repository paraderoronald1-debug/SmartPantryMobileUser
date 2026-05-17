from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.user import User
from app.routes.dependencies import get_current_user
from app.schemas.analytics import AnalyticsChartsRead, AnalyticsSummaryRead
from app.services.analytics_service import AnalyticsService

router = APIRouter()
service = AnalyticsService()


@router.get("/summary", response_model=AnalyticsSummaryRead)
def analytics_summary(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AnalyticsSummaryRead:
    return service.summary(db, current_user.id)


@router.get("/charts", response_model=AnalyticsChartsRead)
def analytics_charts(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AnalyticsChartsRead:
    return service.charts(db, current_user.id)
