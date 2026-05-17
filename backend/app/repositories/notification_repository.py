from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.notification import Notification


class NotificationRepository:
    def list(self, db: Session, user_id: UUID, unread_only: bool = False) -> list[Notification]:
        statement = select(Notification).where(Notification.user_id == user_id)
        if unread_only:
            statement = statement.where(Notification.is_read.is_(False))
        return list(db.scalars(statement.order_by(Notification.created_at.desc()).limit(100)).all())

    def create(self, db: Session, notification: Notification) -> Notification:
        db.add(notification)
        db.commit()
        db.refresh(notification)
        return notification

    def mark_read(self, db: Session, user_id: UUID, notification_id: UUID) -> Notification | None:
        notification = db.scalar(
            select(Notification).where(Notification.user_id == user_id, Notification.id == notification_id)
        )
        if notification is None:
            return None
        notification.is_read = True
        db.add(notification)
        db.commit()
        db.refresh(notification)
        return notification
