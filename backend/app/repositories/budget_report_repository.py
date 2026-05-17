from sqlalchemy.orm import Session

from app.models.budget_report import BudgetReport


class BudgetReportRepository:
    def create(self, db: Session, report: BudgetReport) -> BudgetReport:
        db.add(report)
        db.commit()
        db.refresh(report)
        return report
