from datetime import datetime
from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, Field


class ProductCategoryCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    service_code: str = Field(min_length=1, max_length=50)


class ProductCategoryRead(ProductCategoryCreate):
    id: UUID


class ProductCreate(BaseModel):
    category_id: UUID
    name: str = Field(min_length=1, max_length=160)
    unit_price: Decimal = Field(ge=0, max_digits=14, decimal_places=2)


class ProductRead(ProductCreate):
    id: UUID
    is_available: bool


class ConsumptionCreate(BaseModel):
    product_id: UUID
    stay_id: UUID | None = None
    restaurant_table_id: UUID | None = None
    quantity: Decimal = Field(gt=0, max_digits=14, decimal_places=2)


class ConsumptionRead(ConsumptionCreate):
    id: UUID
    unit_price: Decimal
    consumed_at: datetime
    status: str
