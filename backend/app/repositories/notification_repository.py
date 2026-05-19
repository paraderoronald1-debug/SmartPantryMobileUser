"""Notification repository for notification-specific database operations."""
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.enums import NotificationType
from app.models.notification import Notification


class NotificationRepository:
    """Repository for notification operations."""

    def list(self, db: Session, user_id: UUID, unread_only: bool = False, limit: int = 100) -> list[Notification]:
        """Get notifications for a user."""
        statement = select(Notification).where(Notification.user_id == user_id)
        if unread_only:
            statement = statement.where(Notification.is_read.is_(False))
        return list(db.scalars(statement.order_by(Notification.created_at.desc()).limit(limit)).all())

    def get(self, db: Session, user_id: UUID, notification_id: UUID) -> Notification | None:
        """Get a specific notification."""
        return db.scalar(select(Notification).where(
            Notification.user_id == user_id,
            Notification.id == notification_id
        ))

    def create(self, db: Session, notification: Notification) -> Notification:
        """Create a new notification."""
        db.add(notification)
        db.commit()
        db.refresh(notification)
        return notification

    def mark_read(self, db: Session, user_id: UUID, notification_id: UUID) -> Notification | None:
        """Mark a notification as read."""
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

    def mark_all_read(self, db: Session, user_id: UUID) -> int:
        """Mark all notifications as read and return count."""
        notifications = db.scalars(select(Notification).where(
            Notification.user_id == user_id,
            Notification.is_read.is_(False)
        )).all()
        count = 0
        for notif in notifications:
            notif.is_read = True
            db.add(notif)
            count += 1
        db.commit()
        return count

    def delete(self, db: Session, user_id: UUID, notification_id: UUID) -> bool:
        """Delete a notification."""
        notification = self.get(db, user_id, notification_id)
        if not notification:
            return False
        db.delete(notification)
        db.commit()
        return True

    def delete_old(self, db: Session, user_id: UUID, days: int = 30) -> int:
        """Delete old notifications (default 30 days)."""
        from datetime import datetime, timedelta
        cutoff = datetime.now() - timedelta(days=days)
        notifications = db.scalars(select(Notification).where(
            Notification.user_id == user_id,
            Notification.created_at < cutoff
        )).all()
        count = 0
        for notif in notifications:
            db.delete(notif)
            count += 1
        db.commit()
        return count

    def count_unread(self, db: Session, user_id: UUID) -> int:
        """Count unread notifications."""
        return db.scalar(select(func.count(Notification.id)).where(
            Notification.user_id == user_id,
            Notification.is_read.is_(False)
        )) or 0

    def count_by_type(self, db: Session, user_id: UUID, notification_type: NotificationType) -> int:
        """Count notifications by type."""
        return db.scalar(select(func.count(Notification.id)).where(
            Notification.user_id == user_id,
            Notification.type == notification_type
        )) or 0
