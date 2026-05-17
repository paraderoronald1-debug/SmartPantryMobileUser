from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.user import User
from app.repositories.notification_repository import NotificationRepository
from app.routes.dependencies import get_current_user
from app.schemas.notification import NotificationRead
from app.services.notification_service import NotificationService

router = APIRouter()
repository = NotificationRepository()
service = NotificationService()


@router.get("/", response_model=list[NotificationRead])
def list_notifications(
    unread_only: bool = Query(default=False),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return repository.list(db, current_user.id, unread_only=unread_only)


@router.post("/scan", response_model=list[NotificationRead])
def scan_notifications(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return service.scan_and_create_alerts(db, current_user.id)


@router.patch("/{notification_id}/read", response_model=NotificationRead)
def mark_notification_read(
    notification_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    notification = repository.mark_read(db, current_user.id, notification_id)
    if notification is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found")
    return notification
