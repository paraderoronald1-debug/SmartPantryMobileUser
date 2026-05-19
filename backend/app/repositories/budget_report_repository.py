"""Budget report repository for budget-specific database operations."""
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.budget_report import BudgetReport


class BudgetReportRepository:
    """Repository for budget report operations."""

    def create(self, db: Session, report: BudgetReport) -> BudgetReport:
        """Create a new budget report."""
        db.add(report)
        db.commit()
        db.refresh(report)
        return report

    def get(self, db: Session, user_id: UUID, report_id: UUID) -> BudgetReport | None:
        """Get a specific budget report."""
        return db.scalar(select(BudgetReport).where(
            BudgetReport.user_id == user_id,
            BudgetReport.id == report_id
        ))

    def get_latest_for_user(self, db: Session, user_id: UUID) -> BudgetReport | None:
        """Get the latest budget report for a user."""
        return db.scalar(select(BudgetReport).where(
            BudgetReport.user_id == user_id
        ).order_by(BudgetReport.month.desc()).limit(1))

    def get_all_for_user(self, db: Session, user_id: UUID, limit: int = 12) -> list[BudgetReport]:
        """Get budget reports for a user (last N months, default 12)."""
        return list(db.scalars(select(BudgetReport).where(
            BudgetReport.user_id == user_id
        ).order_by(BudgetReport.month.desc()).limit(limit)).all())

    def update(self, db: Session, report: BudgetReport, values: dict) -> BudgetReport:
        """Update a budget report."""
        for key, value in values.items():
            if hasattr(report, key):
                setattr(report, key, value)
        db.add(report)
        db.commit()
        db.refresh(report)
        return report

    def delete(self, db: Session, user_id: UUID, report_id: UUID) -> bool:
        """Delete a budget report."""
        report = self.get(db, user_id, report_id)
        if not report:
            return False
        db.delete(report)
        db.commit()
        return True

    def count_for_user(self, db: Session, user_id: UUID) -> int:
        """Count total budget reports for user."""
        return db.scalar(select(func.count(BudgetReport.id)).where(
            BudgetReport.user_id == user_id
        )) or 0
