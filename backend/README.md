# Smart Pantry Backend

FastAPI backend for the Smart Pantry Management System.

## Run locally

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
uvicorn app.main:app --reload
```

Create the PostgreSQL database before starting:

```sql
CREATE DATABASE smart_pantry;
```

Tables are automatically created on startup with:

```python
Base.metadata.create_all(bind=engine)
```

## API

- `GET /health`
- `POST /api/v1/auth/register`
- `POST /api/v1/auth/login`
- `GET /api/v1/auth/me`
- `GET /api/v1/pantry`
- `POST /api/v1/pantry`
- `GET /api/v1/pantry/{item_id}`
- `PUT /api/v1/pantry/{item_id}`
- `DELETE /api/v1/pantry/{item_id}`
- `POST /api/v1/pantry/{item_id}/image`
- `GET /api/v1/analytics/summary`
- `GET /api/v1/analytics/charts`
- `POST /api/v1/ai/budget-plan`
- `GET /api/v1/notifications`
- `POST /api/v1/notifications/scan`
- `PATCH /api/v1/notifications/{notification_id}/read`

## Alembic

```bash
cd backend
alembic revision --autogenerate -m "initial schema"
alembic upgrade head
```
