from datetime import date, datetime
from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.models.enums import PantryStatus
from app.schemas.common import PaginationMeta


def clean_text(value: str | None) -> str | None:
    if value is None:
        return None
    return value.strip().replace("<", "").replace(">", "")


class PantryItemBase(BaseModel):
    name: str = Field(min_length=1, max_length=160)
    category: str = Field(min_length=1, max_length=80)
    quantity: Decimal = Field(ge=0)
    unit: str = Field(min_length=1, max_length=40)
    expiration_date: date
    purchase_date: date
    estimated_price: Decimal = Field(default=0, ge=0)
    barcode: str | None = Field(default=None, max_length=80)
    image_url: str | None = Field(default=None, max_length=500)
    low_stock_threshold: Decimal = Field(default=3, ge=0)

    @field_validator("name", "category", "unit", "barcode", "image_url", mode="before")
    @classmethod
    def sanitize_text(cls, value: str | None) -> str | None:
        return clean_text(value)


class PantryItemCreate(PantryItemBase):
    pass


class PantryItemUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=160)
    category: str | None = Field(default=None, min_length=1, max_length=80)
    quantity: Decimal | None = Field(default=None, ge=0)
    unit: str | None = Field(default=None, min_length=1, max_length=40)
    expiration_date: date | None = None
    purchase_date: date | None = None
    estimated_price: Decimal | None = Field(default=None, ge=0)
    barcode: str | None = Field(default=None, max_length=80)
    image_url: str | None = Field(default=None, max_length=500)
    low_stock_threshold: Decimal | None = Field(default=None, ge=0)

    @field_validator("name", "category", "unit", "barcode", "image_url", mode="before")
    @classmethod
    def sanitize_text(cls, value: str | None) -> str | None:
        return clean_text(value)


class PantryItemRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    user_id: UUID
    name: str
    category: str
    quantity: Decimal
    unit: str
    expiration_date: date
    purchase_date: date
    estimated_price: Decimal
    barcode: str | None
    image_url: str | None
    low_stock_threshold: Decimal
    status: PantryStatus
    created_at: datetime
    updated_at: datetime


class PantryItemPage(BaseModel):
    items: list[PantryItemRead]
    meta: PaginationMeta
