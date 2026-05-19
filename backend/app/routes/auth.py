"""Authentication routes for user registration, login, and token management."""
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.user import User
from app.routes.dependencies import get_current_user
from app.schemas.auth import (
    PasswordChange,
    TokenRefresh,
    TokenRefreshResponse,
    TokenResponse,
    UserCreate,
    UserLogin,
    UserRead,
    UserUpdate,
)
from app.services.auth_service import AuthService

router = APIRouter(tags=["authentication"])
service = AuthService()


@router.post(
    "/register",
    response_model=TokenResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Register a new user",
    responses={
        201: {"description": "User registered successfully"},
        409: {"description": "Email already registered"},
    },
)
def register(payload: UserCreate, db: Session = Depends(get_db)) -> TokenResponse:
    """
    Register a new user account.

    - **name**: User's full name (2-120 characters)
    - **email**: User's email address (must be unique)
    - **password**: Password (minimum 8 characters)
    - **role**: User role (household_admin or family_member)

    Returns access token and user information.
    """
    return service.register(db, payload)


@router.post(
    "/login",
    response_model=TokenResponse,
    summary="Login with email and password",
    responses={
        200: {"description": "Login successful"},
        401: {"description": "Invalid credentials"},
        403: {"description": "Account disabled"},
    },
)
def login(payload: UserLogin, db: Session = Depends(get_db)) -> TokenResponse:
    """
    Authenticate user with email and password.

    - **email**: User's email address
    - **password**: User's password

    Returns access token and user information.
    """
    return service.login(db, payload)


@router.get(
    "/me",
    response_model=UserRead,
    summary="Get current user profile",
    responses={
        200: {"description": "User profile retrieved"},
        401: {"description": "Unauthorized"},
    },
)
def get_me(current_user: User = Depends(get_current_user)) -> UserRead:
    """
    Get the profile of the currently authenticated user.

    Requires valid JWT token in Authorization header.
    """
    return current_user


@router.put(
    "/me",
    response_model=UserRead,
    summary="Update current user profile",
    responses={
        200: {"description": "Profile updated successfully"},
        401: {"description": "Unauthorized"},
        409: {"description": "Email already in use"},
    },
)
def update_profile(
    payload: UserUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> User:
    """
    Update the current user's profile information.

    - **name**: New user name (optional)
    - **email**: New email address (optional, must be unique)

    Requires valid JWT token in Authorization header.
    """
    from app.repositories.user_repository import UserRepository

    repo = UserRepository()

    # Check if new email is already in use by another user
    if payload.email and payload.email != current_user.email:
        if repo.email_exists(db, payload.email):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email is already in use",
            )

    # Update user
    update_data = {}
    if payload.name is not None:
        update_data["name"] = payload.name.strip()
    if payload.email is not None:
        update_data["email"] = payload.email.lower().strip()

    if update_data:
        updated_user = repo.update(db, current_user.id, update_data)
        return updated_user

    return current_user


@router.post(
    "/change-password",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Change current user's password",
    responses={
        204: {"description": "Password changed successfully"},
        401: {"description": "Unauthorized or invalid old password"},
    },
)
def change_password(
    payload: PasswordChange,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> None:
    """
    Change the current user's password.

    - **old_password**: Current password
    - **new_password**: New password (must be at least 8 characters)
    - **confirm_password**: Confirmation of new password

    Requires valid JWT token in Authorization header.
    """
    from app.core.jwt_utils import hash_password, verify_password
    from app.repositories.user_repository import UserRepository

    # Verify old password
    if not verify_password(payload.old_password, current_user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid old password",
        )

    # Verify new password matches confirmation
    if payload.new_password != payload.confirm_password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="New password and confirmation do not match",
        )

    # Update password
    repo = UserRepository()
    repo.update(
        db,
        current_user.id,
        {"password_hash": hash_password(payload.new_password)},
    )


@router.post(
    "/refresh",
    response_model=TokenResponse,
    summary="Refresh access token",
    responses={
        200: {"description": "Token refreshed successfully"},
        401: {"description": "Unauthorized"},
    },
)
def refresh_token(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> TokenResponse:
    """
    Refresh the access token using current authentication.

    This endpoint allows you to get a new access token without re-authenticating.
    Useful when the current token is about to expire.

    Requires valid JWT token in Authorization header.
    """
    return service.refresh_token(db, current_user)


@router.post(
    "/logout",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Logout user",
    responses={
        204: {"description": "Logout successful"},
        401: {"description": "Unauthorized"},
    },
)
def logout(current_user: User = Depends(get_current_user)) -> None:
    """
    Logout the current user.

    The client should discard the token after this call.
    The token remains valid on the server until it expires naturally.

    Requires valid JWT token in Authorization header.
    """
    pass
