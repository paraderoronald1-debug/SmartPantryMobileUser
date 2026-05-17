from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session

from app.core.jwt_utils import decode_access_token
from app.db.database import get_db
from app.models.enums import UserRole
from app.models.user import User
from app.repositories.user_repository import UserRepository

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")


def get_current_user(token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)) -> User:
    """Get the current authenticated user from JWT token."""
    credentials_error = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = decode_access_token(token)
    except ValueError as exc:
        raise credentials_error from exc

    subject = payload.get("sub")
    if subject is None:
        raise credentials_error

    user = UserRepository().get_by_id(db, subject)
    if user is None or not user.is_active:
        raise credentials_error
    return user


def require_household_admin(current_user: User = Depends(get_current_user)) -> User:
    """Require that the current user has household admin role."""
    if current_user.role != UserRole.household_admin:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Household admin role required")
    return current_user
