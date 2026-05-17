from __future__ import annotations

import uuid
from datetime import date
from decimal import Decimal

from sqlalchemy import Date, ForeignKey, Index, JSON, Numeric
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.database import Base
from app.models.base import TimestampMixin


class BudgetReport(TimestampMixin, Base):
    __tablename__ = "budget_reports"
    __table_args__ = (Index("ix_budget_reports_user_month", "user_id", "month"),)

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    month: Mapped[date] = mapped_column(Date, nullable=False)
    total_spend: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    predicted_spend: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, default=0)
    recommendations: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    insights: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)

    owner = relationship("User", back_populates="budget_reports")
