from datetime import date
from decimal import Decimal
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.models.enums import PantryStatus
from app.models.pantry_item import PantryItem
from app.repositories.pantry_repository import PantryRepository
from app.schemas.common import PaginationMeta
from app.schemas.pantry import PantryItemCreate, PantryItemPage, PantryItemUpdate


class PantryService:
    def __init__(self) -> None:
        self.repository = PantryRepository()

    def list_items(
        self,
        db: Session,
        user_id: UUID,
        *,
        search: str | None,
        category: str | None,
        status_filter: PantryStatus | None,
        page: int,
        page_size: int,
    ) -> PantryItemPage:
        items, total = self.repository.list(
            db,
            user_id,
            search=search,
            category=category,
            status=status_filter,
            page=page,
            page_size=page_size,
        )
        return PantryItemPage(items=items, meta=PaginationMeta(page=page, page_size=page_size, total=total))

    def create_item(self, db: Session, user_id: UUID, payload: PantryItemCreate) -> PantryItem:
        item = PantryItem(
            user_id=user_id,
            name=payload.name,
            category=payload.category,
            quantity=payload.quantity,
            unit=payload.unit,
            expiration_date=payload.expiration_date,
            purchase_date=payload.purchase_date,
            estimated_price=payload.estimated_price,
            barcode=payload.barcode,
            image_url=payload.image_url,
            low_stock_threshold=payload.low_stock_threshold,
            status=self.evaluate_status(payload.quantity, payload.expiration_date, payload.low_stock_threshold),
        )
        return self.repository.create(db, item)

    def update_item(self, db: Session, user_id: UUID, item_id: UUID, payload: PantryItemUpdate) -> PantryItem:
        item = self.get_required(db, user_id, item_id)
        values = payload.model_dump(exclude_unset=True)
        quantity = values.get("quantity", item.quantity)
        expiration_date = values.get("expiration_date", item.expiration_date)
        low_stock_threshold = values.get("low_stock_threshold", item.low_stock_threshold)
        values["status"] = self.evaluate_status(quantity, expiration_date, low_stock_threshold)
        return self.repository.update(db, item, values)

    def delete_item(self, db: Session, user_id: UUID, item_id: UUID) -> None:
        item = self.get_required(db, user_id, item_id)
        self.repository.delete(db, item)

    def get_required(self, db: Session, user_id: UUID, item_id: UUID) -> PantryItem:
        item = self.repository.get(db, user_id, item_id)
        if item is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Pantry item not found")
        return item

    def update_image(self, db: Session, item: PantryItem, image_url: str) -> PantryItem:
        return self.repository.update(db, item, {"image_url": image_url})

    def evaluate_status(
        self,
        quantity: Decimal,
        expiration_date: date,
        low_stock_threshold: Decimal,
    ) -> PantryStatus:
        if expiration_date < date.today():
            return PantryStatus.expired
        if quantity <= low_stock_threshold:
            return PantryStatus.low_stock
        if (expiration_date - date.today()).days <= 7:
            return PantryStatus.expiring_soon
        return PantryStatus.fresh
