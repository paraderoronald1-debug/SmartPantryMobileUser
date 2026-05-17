from pathlib import Path
from uuid import UUID

from fastapi import HTTPException, UploadFile, status

from app.core.config import settings


class StorageService:
    allowed_content_types = {"image/jpeg", "image/png", "image/webp"}
    max_file_size = 5 * 1024 * 1024

    async def save_item_image(self, file: UploadFile, user_id: UUID, item_id: UUID) -> str:
        if file.content_type not in self.allowed_content_types:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Only JPEG, PNG, and WEBP images are supported",
            )

        suffix = Path(file.filename or "image.jpg").suffix.lower()
        if suffix not in {".jpg", ".jpeg", ".png", ".webp"}:
            suffix = ".jpg"

        content = await file.read()
        if len(content) > self.max_file_size:
            raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail="Image is larger than 5MB")

        folder = Path(settings.local_upload_dir) / str(user_id) / str(item_id)
        folder.mkdir(parents=True, exist_ok=True)
        target = folder / f"pantry_item{suffix}"
        target.write_bytes(content)
        return f"/uploads/{user_id}/{item_id}/{target.name}"
