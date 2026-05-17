from enum import Enum


class UserRole(str, Enum):
    household_admin = "household_admin"
    family_member = "family_member"


class PantryStatus(str, Enum):
    fresh = "fresh"
    expiring_soon = "expiring_soon"
    expired = "expired"
    low_stock = "low_stock"


class NotificationType(str, Enum):
    expiration = "expiration"
    low_stock = "low_stock"
    budget = "budget"
    waste = "waste"
    system = "system"
