"""Base repository with common CRUD operations."""
from __future__ import annotations

from typing import Any, Generic, TypeVar

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.database import Base

T = TypeVar("T", bound=Base)


class BaseRepository(Generic[T]):
    """Generic repository for common CRUD operations."""

    def __init__(self, db: Session, model: type[T]) -> None:
        """Initialize repository with database session and model."""
        self.db = db
        self.model = model

    def create(self, obj_in: dict[str, Any]) -> T:
        """Create a new object in the database."""
        db_obj = self.model(**obj_in)
        self.db.add(db_obj)
        self.db.commit()
        self.db.refresh(db_obj)
        return db_obj

    def get_by_id(self, obj_id: Any) -> T | None:
        """Get object by primary key."""
        return self.db.query(self.model).filter(self.model.id == obj_id).first()

    def get_all(self, skip: int = 0, limit: int = 100) -> list[T]:
        """Get all objects with pagination."""
        return self.db.query(self.model).offset(skip).limit(limit).all()

    def update(self, obj_id: Any, obj_in: dict[str, Any]) -> T | None:
        """Update an object in the database."""
        db_obj = self.get_by_id(obj_id)
        if not db_obj:
            return None
        for field, value in obj_in.items():
            setattr(db_obj, field, value)
        self.db.add(db_obj)
        self.db.commit()
        self.db.refresh(db_obj)
        return db_obj

    def delete(self, obj_id: Any) -> bool:
        """Delete an object from the database."""
        db_obj = self.get_by_id(obj_id)
        if not db_obj:
            return False
        self.db.delete(db_obj)
        self.db.commit()
        return True

    def count(self) -> int:
        """Count total objects."""
        return self.db.query(self.model).count()

    def exists(self, obj_id: Any) -> bool:
        """Check if object exists by id."""
        return self.db.query(self.model).filter(self.model.id == obj_id).first() is not None
