"""Database seed script to populate initial data."""
import uuid
from datetime import date, datetime, timedelta
from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.security import hash_password
from app.db.database import SessionLocal, init_db
from app.models.analytics import Analytics
from app.models.budget_report import BudgetReport
from app.models.enums import NotificationType, PantryStatus, UserRole
from app.models.notification import Notification
from app.models.pantry_item import PantryItem
from app.models.user import User


def create_sample_users(db: Session) -> list[User]:
    """Create sample users."""

    users = [
        {
            "id": uuid.uuid4(),
            "name": "John Smith",
            "email": "john@example.com",
            "password_hash": hash_password("password123"),
            "role": UserRole.household_admin,
            "is_active": True,
            "is_verified": True,
        },
        {
            "id": uuid.uuid4(),
            "name": "Jane Smith",
            "email": "jane@example.com",
            "password_hash": hash_password("password123"),
            "role": UserRole.family_member,
            "is_active": True,
            "is_verified": True,
        },
        {
            "id": uuid.uuid4(),
            "name": "Demo User",
            "email": "demo@example.com",
            "password_hash": hash_password("demo123"),
            "role": UserRole.household_admin,
            "is_active": True,
            "is_verified": True,
        },
    ]

    created_users = []
    for user_data in users:
        user = User(**user_data)
        db.add(user)
        created_users.append(user)

    db.commit()
    return created_users


def create_sample_pantry_items(db: Session, user: User) -> list[PantryItem]:
    """Create sample pantry items for a user."""
    items_data = [
        {
            "user_id": user.id,
            "name": "Basmati Rice",
            "category": "Grains",
            "quantity": Decimal("5"),
            "unit": "kg",
            "expiration_date": date.today() + timedelta(days=180),
            "purchase_date": date.today() - timedelta(days=30),
            "estimated_price": Decimal("250"),
            "barcode": "8901234567890",
            "low_stock_threshold": Decimal("1"),
            "status": PantryStatus.fresh,
        },
        {
            "user_id": user.id,
            "name": "Eggs",
            "category": "Protein",
            "quantity": Decimal("12"),
            "unit": "pieces",
            "expiration_date": date.today() + timedelta(days=7),
            "purchase_date": date.today() - timedelta(days=5),
            "estimated_price": Decimal("180"),
            "barcode": "8901234567891",
            "low_stock_threshold": Decimal("6"),
            "status": PantryStatus.fresh,
        },
        {
            "user_id": user.id,
            "name": "Whole Wheat Bread",
            "category": "Bakery",
            "quantity": Decimal("2"),
            "unit": "loaf",
            "expiration_date": date.today() + timedelta(days=3),
            "purchase_date": date.today() - timedelta(days=1),
            "estimated_price": Decimal("80"),
            "barcode": "8901234567892",
            "low_stock_threshold": Decimal("1"),
            "status": PantryStatus.expiring_soon,
        },
        {
            "user_id": user.id,
            "name": "Cooking Oil",
            "category": "Oils & Condiments",
            "quantity": Decimal("1.5"),
            "unit": "liter",
            "expiration_date": date.today() + timedelta(days=360),
            "purchase_date": date.today() - timedelta(days=60),
            "estimated_price": Decimal("400"),
            "barcode": "8901234567893",
            "low_stock_threshold": Decimal("0.5"),
            "status": PantryStatus.fresh,
        },
        {
            "user_id": user.id,
            "name": "Tomato Sauce",
            "category": "Sauces & Condiments",
            "quantity": Decimal("3"),
            "unit": "can",
            "expiration_date": date.today() - timedelta(days=5),
            "purchase_date": date.today() - timedelta(days=90),
            "estimated_price": Decimal("120"),
            "barcode": "8901234567894",
            "low_stock_threshold": Decimal("1"),
            "status": PantryStatus.expired,
        },
        {
            "user_id": user.id,
            "name": "Canned Beans",
            "category": "Protein",
            "quantity": Decimal("2"),
            "unit": "can",
            "expiration_date": date.today() + timedelta(days=2),
            "purchase_date": date.today() - timedelta(days=200),
            "estimated_price": Decimal("100"),
            "barcode": "8901234567895",
            "low_stock_threshold": Decimal("2"),
            "status": PantryStatus.low_stock,
        },
        {
            "user_id": user.id,
            "name": "Fresh Vegetables Mix",
            "category": "Vegetables",
            "quantity": Decimal("3"),
            "unit": "kg",
            "expiration_date": date.today() + timedelta(days=5),
            "purchase_date": date.today() - timedelta(days=2),
            "estimated_price": Decimal("350"),
            "barcode": "8901234567896",
            "low_stock_threshold": Decimal("1"),
            "status": PantryStatus.fresh,
        },
        {
            "user_id": user.id,
            "name": "Pasta",
            "category": "Grains",
            "quantity": Decimal("2"),
            "unit": "kg",
            "expiration_date": date.today() + timedelta(days=365),
            "purchase_date": date.today() - timedelta(days=45),
            "estimated_price": Decimal("200"),
            "barcode": "8901234567897",
            "low_stock_threshold": Decimal("0.5"),
            "status": PantryStatus.fresh,
        },
    ]

    created_items = []
    for item_data in items_data:
        item = PantryItem(**item_data)
        db.add(item)
        created_items.append(item)

    db.commit()
    return created_items


def create_sample_analytics(db: Session, user: User) -> list[Analytics]:
    """Create sample analytics records for a user."""
    analytics_list = []

    # Create analytics for the last 6 months
    for i in range(6):
        period_month = date.today() - timedelta(days=30 * i)
        period_month = period_month.replace(day=1)

        analytics = Analytics(
            id=uuid.uuid4(),
            user_id=user.id,
            period_month=period_month,
            total_spend=Decimal(f"{2500 + (i * 150)}"),
            waste_score=30 + (i * 5),
            budget_saved=Decimal(f"{500 + (i * 100)}"),
            monthly_prediction=Decimal(f"{2800 + (i * 150)}"),
            metrics={
                "average_item_price": 350,
                "categories_bought": 8,
                "items_wasted": 2 + i,
                "savings_percent": 15 + (i * 2),
                "top_category": "Grains",
                "consumption_rate": 0.85 + (i * 0.05),
            },
        )
        db.add(analytics)
        analytics_list.append(analytics)

    db.commit()
    return analytics_list


def create_sample_budget_reports(db: Session, user: User) -> list[BudgetReport]:
    """Create sample budget reports for a user."""
    reports = []

    # Create reports for the last 3 months
    for i in range(3):
        month = date.today() - timedelta(days=30 * i)
        month = month.replace(day=1)

        report = BudgetReport(
            id=uuid.uuid4(),
            user_id=user.id,
            month=month,
            total_spend=Decimal(f"{2500 + (i * 150)}"),
            predicted_spend=Decimal(f"{2800 + (i * 150)}"),
            recommendations=[
                "Buy rice in bulk this month - prices are low",
                "You're spending more on vegetables. Consider frozen options",
                "Stock up on canned goods while they're on sale",
                "Your oil usage is higher than average",
            ],
            insights=[
                "You saved 15% compared to last month",
                "Grains are your largest expense category",
                "Food waste decreased by 20%",
            ],
        )
        db.add(report)
        reports.append(report)

    db.commit()
    return reports


def create_sample_notifications(db: Session, user: User) -> list[Notification]:
    """Create sample notifications for a user."""
    notifications = [
        Notification(
            id=uuid.uuid4(),
            user_id=user.id,
            title="Bread is expiring soon",
            message="Your Whole Wheat Bread expires in 3 days. Consider using it today!",
            type=NotificationType.expiration,
            is_read=False,
        ),
        Notification(
            id=uuid.uuid4(),
            user_id=user.id,
            title="Low stock alert",
            message="You're running low on Canned Beans (2 remaining). Add to shopping list?",
            type=NotificationType.low_stock,
            is_read=False,
        ),
        Notification(
            id=uuid.uuid4(),
            user_id=user.id,
            title="Budget update",
            message="You've spent 78% of your weekly budget. Be careful with purchases.",
            type=NotificationType.budget,
            is_read=True,
        ),
        Notification(
            id=uuid.uuid4(),
            user_id=user.id,
            title="Waste alert",
            message="Tomato Sauce has expired. Please remove it from your pantry.",
            type=NotificationType.waste,
            is_read=True,
        ),
        Notification(
            id=uuid.uuid4(),
            user_id=user.id,
            title="AI Recommendation",
            message="Based on your pantry, I suggest making Pasta Primavera this week!",
            type=NotificationType.system,
            is_read=False,
        ),
    ]

    for notif in notifications:
        db.add(notif)

    db.commit()
    return notifications


def seed_database() -> None:
    """Seed the database with sample data."""
    print("🌱 Seeding database...")

    try:
        # Initialize database schema
        init_db()
        print("✅ Database schema initialized")

        db = SessionLocal()

        # Create sample users
        print("👥 Creating sample users...")
        users = create_sample_users(db)
        print(f"✅ Created {len(users)} users")

        # Create sample data for each user
        for user in users:
            print(f"\n📦 Creating data for user: {user.name}")

            # Pantry items
            pantry_items = create_sample_pantry_items(db, user)
            print(f"✅ Created {len(pantry_items)} pantry items")

            # Analytics
            analytics = create_sample_analytics(db, user)
            print(f"✅ Created {len(analytics)} analytics records")

            # Budget reports
            reports = create_sample_budget_reports(db, user)
            print(f"✅ Created {len(reports)} budget reports")

            # Notifications
            notifs = create_sample_notifications(db, user)
            print(f"✅ Created {len(notifs)} notifications")

        db.close()
        print("\n" + "=" * 50)
        print("✨ Database seeding completed successfully!")
        print("=" * 50)
        print("\nTest credentials:")
        print("  Email: demo@example.com")
        print("  Password: demo123")
        print("=" * 50)

    except Exception as e:
        print(f"❌ Error seeding database: {e}")
        raise


if __name__ == "__main__":
    seed_database()
