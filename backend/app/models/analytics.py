from __future__ import annotations

import uuid
from datetime import date
from decimal import Decimal

from sqlalchemy import Date, ForeignKey, Index, JSON, Numeric, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.database import Base
from app.models.base import TimestampMixin


class Analytics(TimestampMixin, Base):
    __tablename__ = "analytics"
    __table_args__ = (
        UniqueConstraint("user_id", "period_month", name="uq_analytics_user_period"),
        Index("ix_analytics_user_period", "user_id", "period_month"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    period_month: Mapped[date] = mapped_column(Date, nullable=False)
    total_spend: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    waste_score: Mapped[int] = mapped_column(nullable=False, default=0)
    budget_saved: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    monthly_prediction: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    metrics: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)

    owner = relationship("User", back_populates="analytics")
