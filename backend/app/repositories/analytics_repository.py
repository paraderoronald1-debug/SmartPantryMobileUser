"""Analytics repository for analytics-specific database operations."""
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.analytics import Analytics


class AnalyticsRepository:
    """Repository for analytics operations."""

    def create(self, db: Session, analytics: Analytics) -> Analytics:
        """Create a new analytics record."""
        db.add(analytics)
        db.commit()
        db.refresh(analytics)
        return analytics

    def get(self, db: Session, user_id: UUID, analytics_id: UUID) -> Analytics | None:
        """Get a specific analytics record."""
        return db.scalar(select(Analytics).where(
            Analytics.user_id == user_id,
            Analytics.id == analytics_id
        ))

    def get_latest_for_user(self, db: Session, user_id: UUID) -> Analytics | None:
        """Get the latest analytics record for a user."""
        return db.scalar(select(Analytics).where(
            Analytics.user_id == user_id
        ).order_by(Analytics.period_month.desc()).limit(1))

    def get_all_for_user(self, db: Session, user_id: UUID, limit: int = 12) -> list[Analytics]:
        """Get analytics records for a user (last N months, default 12)."""
        return list(db.scalars(select(Analytics).where(
            Analytics.user_id == user_id
        ).order_by(Analytics.period_month.desc()).limit(limit)).all())

    def get_by_period(self, db: Session, user_id: UUID, period_month) -> Analytics | None:
        """Get analytics for a specific period."""
        return db.scalar(select(Analytics).where(
            Analytics.user_id == user_id,
            Analytics.period_month == period_month
        ))

    def update(self, db: Session, analytics: Analytics, values: dict) -> Analytics:
        """Update an analytics record."""
        for key, value in values.items():
            if hasattr(analytics, key):
                setattr(analytics, key, value)
        db.add(analytics)
        db.commit()
        db.refresh(analytics)
        return analytics

    def delete(self, db: Session, user_id: UUID, analytics_id: UUID) -> bool:
        """Delete an analytics record."""
        analytics = self.get(db, user_id, analytics_id)
        if not analytics:
            return False
        db.delete(analytics)
        db.commit()
        return True

    def count_for_user(self, db: Session, user_id: UUID) -> int:
        """Count total analytics records for user."""
        return db.scalar(select(func.count(Analytics.id)).where(
            Analytics.user_id == user_id
        )) or 0

    def get_total_spend(self, db: Session, user_id: UUID) -> float:
        """Get total spending across all periods."""
        result = db.scalar(select(func.sum(Analytics.total_spend)).where(
            Analytics.user_id == user_id
        ))
        return float(result) if result else 0.0

    def get_total_waste_score(self, db: Session, user_id: UUID) -> int:
        """Get total waste score across all periods."""
        result = db.scalar(select(func.sum(Analytics.waste_score)).where(
            Analytics.user_id == user_id
        ))
        return int(result) if result else 0

    def get_total_saved(self, db: Session, user_id: UUID) -> float:
        """Get total saved across all periods."""
        result = db.scalar(select(func.sum(Analytics.budget_saved)).where(
            Analytics.user_id == user_id
        ))
        return float(result) if result else 0.0
