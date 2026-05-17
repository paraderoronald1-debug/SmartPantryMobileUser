from uuid import UUID

from fastapi import APIRouter, Depends, File, Query, UploadFile, status
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.enums import PantryStatus
from app.models.user import User
from app.routes.dependencies import get_current_user
from app.schemas.pantry import PantryItemCreate, PantryItemPage, PantryItemRead, PantryItemUpdate
from app.services.pantry_service import PantryService
from app.services.storage_service import StorageService

router = APIRouter()
service = PantryService()
storage = StorageService()


@router.get("/", response_model=PantryItemPage)
def list_pantry_items(
    search: str | None = None,
    category: str | None = None,
    status_filter: PantryStatus | None = Query(default=None, alias="status"),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> PantryItemPage:
    return service.list_items(
        db,
        current_user.id,
        search=search,
        category=category,
        status_filter=status_filter,
        page=page,
        page_size=page_size,
    )


@router.post("/", response_model=PantryItemRead, status_code=status.HTTP_201_CREATED)
def create_pantry_item(
    payload: PantryItemCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return service.create_item(db, current_user.id, payload)


@router.get("/{item_id}", response_model=PantryItemRead)
def get_pantry_item(
    item_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return service.get_required(db, current_user.id, item_id)


@router.put("/{item_id}", response_model=PantryItemRead)
def update_pantry_item(
    item_id: UUID,
    payload: PantryItemUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return service.update_item(db, current_user.id, item_id, payload)


@router.delete("/{item_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_pantry_item(
    item_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> None:
    service.delete_item(db, current_user.id, item_id)


@router.post("/{item_id}/image", response_model=PantryItemRead)
async def upload_pantry_image(
    item_id: UUID,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    item = service.get_required(db, current_user.id, item_id)
    image_url = await storage.save_item_image(file, current_user.id, item.id)
    return service.update_image(db, item, image_url)
