"""User repository for user-specific database operations."""
from __future__ import annotations

from typing import Any
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.user import User


class UserRepository:
    """Repository for user operations."""

    def get_by_id(self, db: Session, user_id: UUID | str) -> User | None:
        """Get user by primary key."""
        try:
            parsed_id = user_id if isinstance(user_id, UUID) else UUID(str(user_id))
        except ValueError:
            return None
        return db.get(User, parsed_id)

    def get_by_email(self, db: Session, email: str) -> User | None:
        """Get user by email address."""
        return db.scalar(select(User).where(User.email == email.lower().strip()))

    def get_by_name(self, db: Session, name: str) -> list[User]:
        """Get users by name (contains search)."""
        return db.scalars(select(User).where(User.name.ilike(f"%{name}%"))).all()

    def get_all(self, db: Session, skip: int = 0, limit: int = 100) -> list[User]:
        """Get all users with pagination."""
        return db.scalars(select(User).offset(skip).limit(limit)).all()

    def get_active_users(self, db: Session, skip: int = 0, limit: int = 100) -> list[User]:
        """Get all active users."""
        return db.scalars(select(User).where(User.is_active == True).offset(skip).limit(limit)).all()

    def get_by_role(self, db: Session, role: str, skip: int = 0, limit: int = 100) -> list[User]:
        """Get users by role."""
        return db.scalars(select(User).where(User.role == role).offset(skip).limit(limit)).all()

    def create(self, db: Session, user: User) -> User:
        """Create a new user."""
        db.add(user)
        db.commit()
        db.refresh(user)
        return user

    def update(self, db: Session, user_id: UUID | str, obj_in: dict[str, Any]) -> User | None:
        """Update user."""
        db_user = self.get_by_id(db, user_id)
        if not db_user:
            return None
        for field, value in obj_in.items():
            if hasattr(db_user, field):
                setattr(db_user, field, value)
        db.add(db_user)
        db.commit()
        db.refresh(db_user)
        return db_user

    def delete(self, db: Session, user_id: UUID | str) -> bool:
        """Delete user."""
        db_user = self.get_by_id(db, user_id)
        if not db_user:
            return False
        db.delete(db_user)
        db.commit()
        return True

    def deactivate_user(self, db: Session, user_id: UUID | str) -> User | None:
        """Deactivate a user account."""
        return self.update(db, user_id, {"is_active": False})

    def activate_user(self, db: Session, user_id: UUID | str) -> User | None:
        """Activate a user account."""
        return self.update(db, user_id, {"is_active": True})

    def mark_verified(self, db: Session, user_id: UUID | str) -> User | None:
        """Mark user as email verified."""
        return self.update(db, user_id, {"is_verified": True})

    def email_exists(self, db: Session, email: str) -> bool:
        """Check if email already exists."""
        return db.scalar(select(User).where(User.email == email.lower().strip())) is not None

    def count_active_users(self, db: Session) -> int:
        """Count active users."""
        return db.query(User).filter(User.is_active == True).count()
