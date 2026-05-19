"""FastAPI dependencies for authentication and authorization."""
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session

from app.core.jwt_utils import decode_access_token
from app.db.database import get_db
from app.models.enums import UserRole
from app.models.user import User
from app.repositories.user_repository import UserRepository

# OAuth2 scheme for JWT token in Authorization header
oauth2_scheme = OAuth2PasswordBearer(
    tokenUrl="/api/v1/auth/login",
    scopes={"read": "Read access", "write": "Write access"},
)


def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: Session = Depends(get_db),
) -> User:
    """
    Get the current authenticated user from JWT token.

    Validates the JWT token and retrieves the associated user from the database.

    Args:
        token: JWT token from Authorization header
        db: Database session

    Returns:
        Authenticated User object

    Raises:
        HTTPException: If token is invalid, expired, or user not found
    """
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


def get_current_active_user(
    current_user: User = Depends(get_current_user),
) -> User:
    """
    Get the current active user.

    Ensures the user account is active.

    Args:
        current_user: Current authenticated user

    Returns:
        Active User object

    Raises:
        HTTPException: If user account is disabled
    """
    if not current_user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Inactive user",
        )
    return current_user


def require_household_admin(
    current_user: User = Depends(get_current_user),
) -> User:
    """
    Require that the current user has household admin role.

    Used to protect admin-only endpoints.

    Args:
        current_user: Current authenticated user

    Returns:
        User with household_admin role

    Raises:
        HTTPException: If user doesn't have household admin role
    """
    if current_user.role != UserRole.household_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Household admin role required",
        )
    return current_user


def require_verified_user(
    current_user: User = Depends(get_current_user),
) -> User:
    """
    Require that the current user has verified their email.

    Args:
        current_user: Current authenticated user

    Returns:
        User with verified email

    Raises:
        HTTPException: If user hasn't verified their email
    """
    if not current_user.is_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Email verification required",
        )
    return current_user
