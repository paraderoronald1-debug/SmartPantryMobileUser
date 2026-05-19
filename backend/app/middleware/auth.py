"""Authentication middleware for JWT token validation."""
from fastapi import HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.jwt_utils import decode_access_token

security = HTTPBearer(auto_error=False)


class AuthenticationMiddleware:
    """Middleware for validating JWT tokens in requests."""

    @staticmethod
    def extract_token(request: Request) -> str | None:
        """
        Extract JWT token from request headers.

        Args:
            request: HTTP request object

        Returns:
            Token string or None if not present
        """
        authorization = request.headers.get("Authorization")
        if not authorization:
            return None

        try:
            parts = authorization.split()
            if len(parts) != 2 or parts[0].lower() != "bearer":
                return None
            return parts[1]
        except (IndexError, AttributeError):
            return None

    @staticmethod
    def validate_token(token: str) -> dict:
        """
        Validate and decode JWT token.

        Args:
            token: JWT token string

        Returns:
            Decoded token payload

        Raises:
            HTTPException: If token is invalid or expired
        """
        try:
            payload = decode_access_token(token)
            return payload
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid or expired token",
                headers={"WWW-Authenticate": "Bearer"},
            ) from exc
