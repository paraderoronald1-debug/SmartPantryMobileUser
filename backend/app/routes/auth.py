from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.user import User
from app.routes.dependencies import get_current_user
from app.schemas.auth import TokenResponse, UserCreate, UserLogin, UserRead
from app.services.auth_service import AuthService

router = APIRouter(tags=["authentication"])
service = AuthService()


@router.post(
    "/register",
    response_model=TokenResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Register a new user",
)
def register(payload: UserCreate, db: Session = Depends(get_db)) -> TokenResponse:
    """
    Register a new user account.

    Returns access token and user information.
    """
    return service.register(db, payload)


@router.post(
    "/login",
    response_model=TokenResponse,
    summary="Login with email and password",
)
def login(payload: UserLogin, db: Session = Depends(get_db)) -> TokenResponse:
    """
    Login with email and password.

    Returns access token and user information.
    """
    return service.login(db, payload)


@router.get(
    "/me",
    response_model=UserRead,
    summary="Get current user profile",
)
def get_me(current_user: User = Depends(get_current_user)) -> User:
    """
    Get the profile of the currently authenticated user.
    """
    return current_user


@router.post(
    "/refresh",
    response_model=TokenResponse,
    summary="Refresh access token",
)
def refresh_token(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)) -> TokenResponse:
    """
    Refresh access token using current authentication.
    """
    return service.refresh_token(db, current_user)


@router.post(
    "/logout",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Logout user",
)
def logout(current_user: User = Depends(get_current_user)) -> None:
    """
    Logout user. Client should discard the token.
    """
    pass
