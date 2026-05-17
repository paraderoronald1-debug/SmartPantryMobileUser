from __future__ import annotations

import uuid
from datetime import date
from decimal import Decimal

from sqlalchemy import Date, Enum as SAEnum, ForeignKey, Index, Numeric, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.database import Base
from app.models.base import TimestampMixin
from app.models.enums import PantryStatus


class PantryItem(TimestampMixin, Base):
    __tablename__ = "pantry_items"
    __table_args__ = (
        Index("ix_pantry_items_user_status", "user_id", "status"),
        Index("ix_pantry_items_user_category", "user_id", "category"),
        Index("ix_pantry_items_expiration_date", "expiration_date"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    name: Mapped[str] = mapped_column(String(160), nullable=False, index=True)
    category: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    quantity: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    unit: Mapped[str] = mapped_column(String(40), nullable=False)
    expiration_date: Mapped[date] = mapped_column(Date, nullable=False)
    purchase_date: Mapped[date] = mapped_column(Date, nullable=False)
    estimated_price: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    barcode: Mapped[str | None] = mapped_column(String(80), nullable=True, index=True)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    low_stock_threshold: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False, default=3)
    status: Mapped[PantryStatus] = mapped_column(
        SAEnum(PantryStatus, name="pantry_status", native_enum=False),
        default=PantryStatus.fresh,
        nullable=False,
        index=True,
    )

    owner = relationship("User", back_populates="pantry_items")
