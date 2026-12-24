from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class LoginRequest(BaseModel):
    username: str = Field(min_length=1, max_length=120)
    password: str = Field(min_length=1, max_length=256)
    hotel_id: UUID | None = None


class BootstrapRequest(BaseModel):
    hotel_id: UUID
    username: str = Field(min_length=3, max_length=120)
    display_name: str = Field(min_length=1, max_length=160)
    password: str = Field(min_length=8, max_length=256)


class AuthUserRead(BaseModel):
    id: UUID
    username: str
    display_name: str
    hotel_id: UUID
    roles: list[str]


class LoginResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_at: datetime
    user: AuthUserRead


class MessageResponse(BaseModel):
    message: str
