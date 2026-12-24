from datetime import date, datetime
from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class RoomCategoryCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    capacity: int = Field(gt=0, le=100)
    base_rate: Decimal = Field(ge=0, max_digits=14, decimal_places=2)
    description: str | None = None


class RoomCategoryRead(RoomCategoryCreate):
    model_config = ConfigDict(from_attributes=True)

    id: UUID


class RoomCreate(BaseModel):
    category_id: UUID
    number: str = Field(min_length=1, max_length=30)
    status: str = Field(default="free", pattern="^(free|reserved|occupied|dirty|clean|maintenance)$")
    notes: str | None = None


class RoomRead(RoomCreate):
    model_config = ConfigDict(from_attributes=True)

    id: UUID


class ClientCreate(BaseModel):
    first_name: str = Field(min_length=1, max_length=120)
    last_name: str = Field(min_length=1, max_length=120)
    phone: str = Field(min_length=1, max_length=40)
    email: str | None = Field(default=None, max_length=255)
    address: str | None = Field(default=None, max_length=255)
    nationality: str | None = Field(default=None, max_length=80)
    identity_type: str | None = Field(default=None, max_length=40)
    identity_number: str | None = Field(default=None, max_length=100)


class ClientRead(ClientCreate):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    created_at: datetime


class ReservationCreate(BaseModel):
    number: str = Field(min_length=1, max_length=50)
    client_id: UUID
    room_id: UUID
    arrival_date: date
    departure_date: date
    deposit_amount: Decimal = Field(default=Decimal("0"), ge=0, max_digits=14, decimal_places=2)
    notes: str | None = None


class ReservationRead(ReservationCreate):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    hotel_id: UUID
    status: str
    created_at: datetime
