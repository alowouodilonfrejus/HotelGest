from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class HotelCreate(BaseModel):
    legal_name: str = Field(min_length=1, max_length=160)
    trade_name: str = Field(min_length=1, max_length=160)
    address: str | None = Field(default=None, max_length=255)
    phone: str | None = Field(default=None, max_length=40)
    email: str | None = Field(default=None, max_length=255)
    currency: str = Field(default="XOF", min_length=3, max_length=3)
    timezone: str = Field(default="Africa/Porto-Novo", max_length=64)


class HotelRead(HotelCreate):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    is_active: bool
    created_at: datetime
    updated_at: datetime
