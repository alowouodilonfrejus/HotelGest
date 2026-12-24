from datetime import date, datetime
from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, Field


class StayRead(BaseModel):
    id: UUID
    reservation_id: UUID
    client_id: UUID
    room_id: UUID
    arrival_date: date
    departure_date: date
    status: str
    checked_in_at: datetime
    checked_out_at: datetime | None = None


class PaymentMethodCreate(BaseModel):
    code: str = Field(min_length=1, max_length=50)
    name: str = Field(min_length=1, max_length=100)


class PaymentMethodRead(PaymentMethodCreate):
    id: UUID


class InvoiceLineCreate(BaseModel):
    service_code: str = Field(min_length=1, max_length=50)
    label: str = Field(min_length=1, max_length=255)
    quantity: Decimal = Field(gt=0, max_digits=14, decimal_places=2)
    unit_price: Decimal = Field(ge=0, max_digits=14, decimal_places=2)


class InvoiceCreate(BaseModel):
    number: str = Field(min_length=1, max_length=50)
    client_id: UUID
    stay_id: UUID | None = None
    discount: Decimal = Field(default=Decimal("0"), ge=0, max_digits=14, decimal_places=2)
    deposit: Decimal = Field(default=Decimal("0"), ge=0, max_digits=14, decimal_places=2)
    lines: list[InvoiceLineCreate] = Field(min_length=1)


class InvoiceRead(BaseModel):
    id: UUID
    number: str
    client_id: UUID
    stay_id: UUID | None
    status: str
    subtotal: Decimal
    discount: Decimal
    deposit: Decimal
    total: Decimal
    paid_amount: Decimal
    issued_at: datetime


class PaymentCreate(BaseModel):
    payment_method_id: UUID
    amount: Decimal = Field(gt=0, max_digits=14, decimal_places=2)
    reference: str | None = Field(default=None, max_length=120)
