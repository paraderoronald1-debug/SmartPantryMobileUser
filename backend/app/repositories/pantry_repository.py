"""Pantry item repository for pantry-specific database operations."""
from uuid import UUID

from sqlalchemy import Select, func, or_, select
from sqlalchemy.orm import Session

from app.models.enums import PantryStatus
from app.models.pantry_item import PantryItem


class PantryRepository:
    """Repository for pantry item operations."""

    def list(
        self,
        db: Session,
        user_id: UUID,
        *,
        search: str | None = None,
        category: str | None = None,
        status: PantryStatus | None = None,
        page: int = 1,
        page_size: int = 20,
    ) -> tuple[list[PantryItem], int]:
        """Get paginated pantry items with optional filters."""
        statement = self._filtered_query(user_id, search=search, category=category, status=status)
        total = db.scalar(select(func.count()).select_from(statement.subquery())) or 0
        items = db.scalars(
            statement.order_by(PantryItem.expiration_date.asc(), PantryItem.created_at.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        ).all()
        return list(items), total

    def get(self, db: Session, user_id: UUID, item_id: UUID) -> PantryItem | None:
        """Get a specific pantry item."""
        return db.scalar(select(PantryItem).where(PantryItem.id == item_id, PantryItem.user_id == user_id))

    def create(self, db: Session, item: PantryItem) -> PantryItem:
        """Create a new pantry item."""
        db.add(item)
        db.commit()
        db.refresh(item)
        return item

    def update(self, db: Session, item: PantryItem, values: dict) -> PantryItem:
        """Update a pantry item."""
        for key, value in values.items():
            if hasattr(item, key):
                setattr(item, key, value)
        db.add(item)
        db.commit()
        db.refresh(item)
        return item

    def delete(self, db: Session, item: PantryItem) -> None:
        """Delete a pantry item."""
        db.delete(item)
        db.commit()

    def all_for_user(self, db: Session, user_id: UUID) -> list[PantryItem]:
        """Get all pantry items for a user."""
        return list(db.scalars(select(PantryItem).where(PantryItem.user_id == user_id)).all())

    def get_by_category(self, db: Session, user_id: UUID, category: str) -> list[PantryItem]:
        """Get all pantry items in a specific category."""
        return list(db.scalars(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.category == category
        )).all())

    def get_by_status(self, db: Session, user_id: UUID, status: PantryStatus) -> list[PantryItem]:
        """Get pantry items with a specific status."""
        return list(db.scalars(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.status == status
        )).all())

    def get_expiring_soon(self, db: Session, user_id: UUID, days: int = 7) -> list[PantryItem]:
        """Get items expiring within specified days."""
        from datetime import datetime, timedelta
        threshold = datetime.now().date() + timedelta(days=days)
        return list(db.scalars(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.expiration_date <= threshold,
            PantryItem.status != PantryStatus.expired
        )).all())

    def get_expired(self, db: Session, user_id: UUID) -> list[PantryItem]:
        """Get expired items."""
        from datetime import datetime
        return list(db.scalars(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.expiration_date < datetime.now().date()
        )).all())

    def get_low_stock(self, db: Session, user_id: UUID) -> list[PantryItem]:
        """Get items with low stock."""
        return list(db.scalars(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.quantity <= PantryItem.low_stock_threshold,
            PantryItem.status != PantryStatus.expired
        )).all())

    def get_by_barcode(self, db: Session, user_id: UUID, barcode: str) -> PantryItem | None:
        """Get item by barcode."""
        return db.scalar(select(PantryItem).where(
            PantryItem.user_id == user_id,
            PantryItem.barcode == barcode
        ))

    def count_for_user(self, db: Session, user_id: UUID) -> int:
        """Count total items for user."""
        return db.scalar(select(func.count(PantryItem.id)).where(PantryItem.user_id == user_id)) or 0

    def _filtered_query(
        self,
        user_id: UUID,
        *,
        search: str | None,
        category: str | None,
        status: PantryStatus | None,
    ) -> Select[tuple[PantryItem]]:
        """Build a filtered query statement."""
        statement = select(PantryItem).where(PantryItem.user_id == user_id)
        if search:
            term = f"%{search.strip()}%"
            statement = statement.where(or_(PantryItem.name.ilike(term), PantryItem.barcode.ilike(term)))
        if category:
            statement = statement.where(PantryItem.category == category)
        if status:
            statement = statement.where(PantryItem.status == status)
        return statement
