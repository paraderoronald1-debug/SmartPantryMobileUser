from fastapi import APIRouter

from app.routes import ai, analytics, auth, notifications, pantry

api_router = APIRouter()
api_router.include_router(auth.router, prefix="/auth", tags=["Authentication"])
api_router.include_router(pantry.router, prefix="/pantry", tags=["Pantry"])
api_router.include_router(analytics.router, prefix="/analytics", tags=["Analytics"])
api_router.include_router(ai.router, prefix="/ai", tags=["AI"])
api_router.include_router(notifications.router, prefix="/notifications", tags=["Notifications"])
