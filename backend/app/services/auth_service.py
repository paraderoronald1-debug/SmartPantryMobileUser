"""Authentication service for user registration, login, and token management."""
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.core.jwt_utils import create_access_token, hash_password, verify_password
from app.models.user import User
from app.repositories.user_repository import UserRepository
from app.schemas.auth import TokenResponse, UserCreate, UserLogin


class AuthService:
    """Service for handling authentication operations."""

    def __init__(self) -> None:
        """Initialize auth service with user repository."""
        self.users = UserRepository()

    def register(self, db: Session, payload: UserCreate) -> TokenResponse:
        """
        Register a new user account.

        Args:
            db: Database session
            payload: User registration data

        Returns:
            TokenResponse with access token and user data

        Raises:
            HTTPException: If email is already registered
        """
        if self.users.get_by_email(db, payload.email):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email is already registered",
            )

        user = User(
            name=payload.name.strip(),
            email=payload.email.lower().strip(),
            password_hash=hash_password(payload.password),
            role=payload.role,
        )
        user = self.users.create(db, user)
        token = create_access_token(subject=str(user.id), role=user.role.value)
        return TokenResponse(access_token=token, user=user)

    def login(self, db: Session, payload: UserLogin) -> TokenResponse:
        """
        Authenticate user with email and password.

        Args:
            db: Database session
            payload: Login credentials

        Returns:
            TokenResponse with access token and user data

        Raises:
            HTTPException: If credentials are invalid or account is disabled
        """
        user = self.users.get_by_email(db, payload.email)
        if user is None or not verify_password(payload.password, user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid email or password",
            )
        if not user.is_active:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Account is disabled",
            )

        token = create_access_token(subject=str(user.id), role=user.role.value)
        return TokenResponse(access_token=token, user=user)

    def refresh_token(self, db: Session, user: User) -> TokenResponse:
        """
        Refresh access token for an authenticated user.

        Args:
            db: Database session
            user: Current authenticated user

        Returns:
            TokenResponse with new access token

        Raises:
            HTTPException: If user is not active
        """
        if not user.is_active:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Account is disabled",
            )

        token = create_access_token(subject=str(user.id), role=user.role.value)
        return TokenResponse(access_token=token, user=user)
