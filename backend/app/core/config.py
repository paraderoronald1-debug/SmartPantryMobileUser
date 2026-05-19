"""Application configuration settings."""
from functools import lru_cache

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        populate_by_name=True,
    )

    # Application settings
    app_name: str = Field(default="Smart Pantry API", alias="APP_NAME")
    environment: str = Field(default="development", alias="ENVIRONMENT")
    api_v1_prefix: str = "/api/v1"

    # Database settings
    database_url: str = Field(
        default="postgresql+psycopg://postgres:postgres@localhost:5432/smart_pantry",
        alias="DATABASE_URL",
    )

    # JWT settings
    jwt_secret_key: str = Field(
        default="replace-this-with-a-long-random-production-secret",
        alias="JWT_SECRET_KEY",
    )
    jwt_algorithm: str = Field(default="HS256", alias="JWT_ALGORITHM")
    access_token_expire_minutes: int = Field(
        default=1440,  # 24 hours
        alias="ACCESS_TOKEN_EXPIRE_MINUTES",
    )
    refresh_token_expire_days: int = Field(default=7, alias="REFRESH_TOKEN_EXPIRE_DAYS")

    # CORS settings
    cors_origins: list[str] = Field(
        default=[
            "http://localhost:3000",
            "http://localhost:5173",
            "http://localhost:8080",
            "http://127.0.0.1:8080",
        ],
        alias="CORS_ORIGINS",
    )

    # API settings
    max_upload_size: int = Field(default=10 * 1024 * 1024, alias="MAX_UPLOAD_SIZE")  # 10 MB
    local_upload_dir: str = Field(default="uploads", alias="UPLOAD_DIR")

    # Database Echo (for SQLAlchemy logging)
    database_echo: bool = Field(default=False, alias="DATABASE_ECHO")

    # Supabase settings
    supabase_url: str | None = Field(default=None, alias="SUPABASE_URL")
    supabase_key: str | None = Field(default=None, alias="SUPABASE_KEY")

    # AI settings
    groq_api_key: str | None = Field(default=None, alias="GROQ_API_KEY")
    groq_model: str = Field(default="llama-3.3-70b-versatile", alias="GROQ_MODEL")

    # Authentication settings
    password_reset_token_expire_hours: int = Field(
        default=24,
        alias="PASSWORD_RESET_TOKEN_EXPIRE_HOURS",
    )
    email_verification_token_expire_hours: int = Field(
        default=48,
        alias="EMAIL_VERIFICATION_TOKEN_EXPIRE_HOURS",
    )

    # Logging
    log_level: str = Field(default="INFO", alias="LOG_LEVEL")

    @field_validator("cors_origins", mode="before")
    @classmethod
    def parse_cors_origins(cls, value: str | list[str]) -> list[str]:
        """Parse CORS origins from string or list."""
        if isinstance(value, str):
            return [origin.strip() for origin in value.split(",") if origin.strip()]
        return value

    @property
    def is_production(self) -> bool:
        """Check if application is running in production."""
        return self.environment.lower() == "production"

    @property
    def is_development(self) -> bool:
        """Check if application is running in development."""
        return self.environment.lower() == "development"


@lru_cache
def get_settings() -> Settings:
    """Get cached settings instance."""
    return Settings()


settings = get_settings()
