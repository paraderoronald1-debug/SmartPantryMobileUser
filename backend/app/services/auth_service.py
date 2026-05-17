from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.core.security import hash_password, verify_password
from app.core.jwt_utils import create_access_token
from app.models.user import User
from app.repositories.user_repository import UserRepository
from app.schemas.auth import TokenResponse, UserCreate, UserLogin


class AuthService:
    def __init__(self) -> None:
        self.users = UserRepository()

    def register(self, db: Session, payload: UserCreate) -> TokenResponse:
        if self.users.get_by_email(db, payload.email):
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Email is already registered")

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
        user = self.users.get_by_email(db, payload.email)
        if user is None or not verify_password(payload.password, user.password_hash):
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password")
        if not user.is_active:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Account is disabled")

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
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Account is disabled")
        
        token = create_access_token(subject=str(user.id), role=user.role.value)
        return TokenResponse(access_token=token, user=user)
