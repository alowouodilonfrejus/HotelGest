from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.models.hotel import Hotel
from app.schemas.hotel import HotelCreate, HotelRead


router = APIRouter(prefix="/hotels", tags=["hotels"])


@router.post("", response_model=HotelRead, status_code=status.HTTP_201_CREATED)
def create_hotel(payload: HotelCreate, db: Session = Depends(get_db)) -> Hotel:
    hotel = Hotel(**payload.model_dump())
    db.add(hotel)
    db.commit()
    db.refresh(hotel)
    return hotel


@router.get("/{hotel_id}", response_model=HotelRead)
def get_hotel(hotel_id: UUID, db: Session = Depends(get_db)) -> Hotel:
    hotel = db.scalar(select(Hotel).where(Hotel.id == hotel_id))
    if hotel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Hôtel introuvable.")
    return hotel
