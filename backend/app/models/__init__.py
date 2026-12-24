"""Modèles SQLAlchemy HotelGest."""

from app.models.hotel import Hotel
from app.models.security import Permission, Role, RolePermission, Session, User, UserHotel, UserRole
from app.models.hotel_operations import Client, Reservation, Room, RoomCategory
from app.models.stays_billing import Invoice, InvoiceLine, Payment, PaymentMethod, Stay
from app.models.restaurant import Consumption, Product, ProductCategory, RestaurantTable
from app.models.audit import AuditLog

__all__ = [
    "Client",
    "Consumption",
    "AuditLog",
    "Hotel",
    "Invoice",
    "InvoiceLine",
    "Payment",
    "PaymentMethod",
    "Product",
    "ProductCategory",
    "Permission",
    "Reservation",
    "Role",
    "RolePermission",
    "Room",
    "RoomCategory",
    "RestaurantTable",
    "Session",
    "Stay",
    "User",
    "UserHotel",
    "UserRole",
]
