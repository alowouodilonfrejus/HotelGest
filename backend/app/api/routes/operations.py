from datetime import date

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal, get_current_principal
from app.core.audit import record_audit
from app.core.authorization import ensure_permission
from app.db.session import get_db
from app.models.hotel_operations import Client, Reservation, Room, RoomCategory
from app.schemas.operations import (
    ClientCreate,
    ClientRead,
    ReservationCreate,
    ReservationRead,
    RoomCategoryCreate,
    RoomCategoryRead,
    RoomCreate,
    RoomRead,
)


router = APIRouter(tags=["operations"])


@router.get("/room-categories", response_model=list[RoomCategoryRead])
def list_room_categories(
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[RoomCategory]:
    return list(
        db.scalars(
            select(RoomCategory)
            .where(RoomCategory.hotel_id == principal.hotel_id, RoomCategory.is_active.is_(True))
            .order_by(RoomCategory.name)
        )
    )


@router.post("/room-categories", response_model=RoomCategoryRead, status_code=status.HTTP_201_CREATED)
def create_room_category(
    payload: RoomCategoryCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> RoomCategory:
    ensure_permission(db, principal, "rooms.manage")
    category = RoomCategory(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(category)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Cette catégorie existe déjà.") from exc
    db.refresh(category)
    record_audit(db, principal, action="created", entity_type="room_category", entity_id=category.id)
    db.commit()
    return category


@router.get("/rooms", response_model=list[RoomRead])
def list_rooms(
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[Room]:
    return list(
        db.scalars(
            select(Room)
            .where(Room.hotel_id == principal.hotel_id, Room.is_active.is_(True))
            .order_by(Room.number)
        )
    )


@router.post("/rooms", response_model=RoomRead, status_code=status.HTTP_201_CREATED)
def create_room(
    payload: RoomCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Room:
    ensure_permission(db, principal, "rooms.manage")
    category = db.scalar(
        select(RoomCategory).where(
            RoomCategory.id == payload.category_id,
            RoomCategory.hotel_id == principal.hotel_id,
            RoomCategory.is_active.is_(True),
        )
    )
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Catégorie introuvable.")
    room = Room(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(room)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Ce numéro de chambre existe déjà.") from exc
    db.refresh(room)
    record_audit(db, principal, action="created", entity_type="room", entity_id=room.id)
    db.commit()
    return room


@router.get("/clients", response_model=list[ClientRead])
def list_clients(
    q: str | None = None,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[Client]:
    query = select(Client).where(Client.hotel_id == principal.hotel_id, Client.archived_at.is_(None))
    if q:
        pattern = f"%{q.strip()}%"
        query = query.where(
            (Client.first_name.ilike(pattern))
            | (Client.last_name.ilike(pattern))
            | (Client.phone.ilike(pattern))
        )
    return list(db.scalars(query.order_by(Client.last_name, Client.first_name)))


@router.post("/clients", response_model=ClientRead, status_code=status.HTTP_201_CREATED)
def create_client(
    payload: ClientCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Client:
    ensure_permission(db, principal, "clients.write")
    client = Client(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(client)
    db.commit()
    db.refresh(client)
    record_audit(db, principal, action="created", entity_type="client", entity_id=client.id)
    db.commit()
    return client


@router.get("/reservations", response_model=list[ReservationRead])
def list_reservations(
    from_date: date | None = None,
    to_date: date | None = None,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[Reservation]:
    query = select(Reservation).where(Reservation.hotel_id == principal.hotel_id)
    if from_date:
        query = query.where(Reservation.departure_date > from_date)
    if to_date:
        query = query.where(Reservation.arrival_date < to_date)
    return list(db.scalars(query.order_by(Reservation.arrival_date, Reservation.room_id)))


@router.post("/reservations", response_model=ReservationRead, status_code=status.HTTP_201_CREATED)
def create_reservation(
    payload: ReservationCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Reservation:
    ensure_permission(db, principal, "reservations.write")
    if payload.departure_date <= payload.arrival_date:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="La date de départ doit être postérieure à l'arrivée.")
    client = db.scalar(
        select(Client).where(Client.id == payload.client_id, Client.hotel_id == principal.hotel_id)
    )
    room = db.scalar(select(Room).where(Room.id == payload.room_id, Room.hotel_id == principal.hotel_id))
    if client is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client introuvable.")
    if room is None or not room.is_active:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chambre introuvable.")
    reservation = Reservation(hotel_id=principal.hotel_id, created_by=principal.user_id, **payload.model_dump())
    db.add(reservation)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="La chambre est déjà réservée sur cette période ou le numéro existe déjà.",
        ) from exc
    db.refresh(reservation)
    record_audit(db, principal, action="created", entity_type="reservation", entity_id=reservation.id)
    db.commit()
    return reservation
