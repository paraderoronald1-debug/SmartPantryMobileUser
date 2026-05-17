from datetime import date
from uuid import UUID

from sqlalchemy.orm import Session

from app.models.enums import NotificationType, PantryStatus
from app.models.notification import Notification
from app.repositories.notification_repository import NotificationRepository
from app.repositories.pantry_repository import PantryRepository


class NotificationService:
    def __init__(self) -> None:
        self.notifications = NotificationRepository()
        self.pantry = PantryRepository()

    def scan_and_create_alerts(self, db: Session, user_id: UUID) -> list[Notification]:
        created: list[Notification] = []
        for item in self.pantry.all_for_user(db, user_id):
            days_left = (item.expiration_date - date.today()).days
            if item.status == PantryStatus.low_stock:
                created.append(
                    self.notifications.create(
                        db,
                        Notification(
                            user_id=user_id,
                            title=f"{item.name} is low stock",
                            message=f"Only {item.quantity} {item.unit} remaining. Add it to the essentials list.",
                            type=NotificationType.low_stock,
                        ),
                    )
                )
            elif days_left <= 7:
                title = f"{item.name} has expired" if days_left < 0 else f"{item.name} expires soon"
                message = "Remove or review this item." if days_left < 0 else f"Use within {days_left} days to avoid waste."
                created.append(
                    self.notifications.create(
                        db,
                        Notification(user_id=user_id, title=title, message=message, type=NotificationType.expiration),
                    )
                )
        return created
