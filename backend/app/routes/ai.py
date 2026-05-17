from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.user import User
from app.routes.dependencies import get_current_user
from app.schemas.ai import AiRecommendationRequest, AiRecommendationResponse
from app.services.ai_service import AiService

router = APIRouter()
service = AiService()


@router.post("/budget-plan", response_model=AiRecommendationResponse)
async def generate_budget_plan(
    payload: AiRecommendationRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> AiRecommendationResponse:
    return await service.budget_plan(db, current_user.id, payload)
