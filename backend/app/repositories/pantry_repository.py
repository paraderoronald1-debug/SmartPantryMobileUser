from uuid import UUID

from sqlalchemy import Select, func, or_, select
from sqlalchemy.orm import Session

from app.models.enums import PantryStatus
from app.models.pantry_item import PantryItem


class PantryRepository:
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
        statement = self._filtered_query(user_id, search=search, category=category, status=status)
        total = db.scalar(select(func.count()).select_from(statement.subquery())) or 0
        items = db.scalars(
            statement.order_by(PantryItem.expiration_date.asc(), PantryItem.created_at.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        ).all()
        return list(items), total

    def get(self, db: Session, user_id: UUID, item_id: UUID) -> PantryItem | None:
        return db.scalar(select(PantryItem).where(PantryItem.id == item_id, PantryItem.user_id == user_id))

    def create(self, db: Session, item: PantryItem) -> PantryItem:
        db.add(item)
        db.commit()
        db.refresh(item)
        return item

    def update(self, db: Session, item: PantryItem, values: dict) -> PantryItem:
        for key, value in values.items():
            setattr(item, key, value)
        db.add(item)
        db.commit()
        db.refresh(item)
        return item

    def delete(self, db: Session, item: PantryItem) -> None:
        db.delete(item)
        db.commit()

    def all_for_user(self, db: Session, user_id: UUID) -> list[PantryItem]:
        return list(db.scalars(select(PantryItem).where(PantryItem.user_id == user_id)).all())

    def _filtered_query(
        self,
        user_id: UUID,
        *,
        search: str | None,
        category: str | None,
        status: PantryStatus | None,
    ) -> Select[tuple[PantryItem]]:
        statement = select(PantryItem).where(PantryItem.user_id == user_id)
        if search:
            term = f"%{search.strip()}%"
            statement = statement.where(or_(PantryItem.name.ilike(term), PantryItem.barcode.ilike(term)))
        if category:
            statement = statement.where(PantryItem.category == category)
        if status:
            statement = statement.where(PantryItem.status == status)
        return statement
