from datetime import UTC, datetime
from decimal import Decimal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal, get_current_principal
from app.core.audit import record_audit
from app.core.authorization import ensure_permission
from app.db.session import get_db
from app.models.hotel_operations import Client, Reservation, Room
from app.models.stays_billing import Invoice, InvoiceLine, Payment, PaymentMethod, Stay
from app.schemas.stays_billing import (
    InvoiceCreate,
    InvoiceRead,
    PaymentCreate,
    PaymentMethodCreate,
    PaymentMethodRead,
    StayRead,
)


router = APIRouter(tags=["stays-billing"])


@router.post("/stays/{reservation_id}/check-in", response_model=StayRead, status_code=status.HTTP_201_CREATED)
def check_in(
    reservation_id: UUID,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Stay:
    ensure_permission(db, principal, "stays.check_in")
    reservation = db.scalar(
        select(Reservation).where(
            Reservation.id == reservation_id,
            Reservation.hotel_id == principal.hotel_id,
        )
    )
    if reservation is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Réservation introuvable.")
    if reservation.status != "confirmed":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="La réservation n'est pas confirmée.")
    room = db.scalar(select(Room).where(Room.id == reservation.room_id, Room.hotel_id == principal.hotel_id))
    if room is None or room.status in {"dirty", "maintenance"}:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="La chambre ne peut pas recevoir d'arrivée.")
    if db.scalar(select(Stay).where(Stay.reservation_id == reservation.id)) is not None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Cette réservation possède déjà un séjour.")
    stay = Stay(
        hotel_id=principal.hotel_id,
        reservation_id=reservation.id,
        client_id=reservation.client_id,
        room_id=reservation.room_id,
        arrival_date=reservation.arrival_date,
        departure_date=reservation.departure_date,
    )
    db.add(stay)
    room.status = "occupied"
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Impossible de créer le séjour.") from exc
    db.refresh(stay)
    record_audit(db, principal, action="check_in", entity_type="stay", entity_id=stay.id)
    db.commit()
    return stay


@router.get("/stays/active", response_model=list[StayRead])
def active_stays(
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[Stay]:
    return list(
        db.scalars(
            select(Stay)
            .where(Stay.hotel_id == principal.hotel_id, Stay.status == "active")
            .order_by(Stay.arrival_date)
        )
    )


@router.post("/stays/{stay_id}/check-out", response_model=StayRead)
def check_out(
    stay_id: UUID,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Stay:
    ensure_permission(db, principal, "stays.check_out")
    stay = db.scalar(
        select(Stay).where(Stay.id == stay_id, Stay.hotel_id == principal.hotel_id).with_for_update()
    )
    if stay is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séjour introuvable.")
    if stay.status != "active":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Ce séjour est déjà clôturé.")
    invoice = db.scalar(
        select(Invoice).where(Invoice.stay_id == stay.id, Invoice.hotel_id == principal.hotel_id).with_for_update()
    )
    if invoice is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Une facture ouverte est requise pour le départ.")
    if invoice.total - invoice.deposit - invoice.paid_amount > 0:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Le solde doit être réglé avant le départ.")
    room = db.scalar(select(Room).where(Room.id == stay.room_id, Room.hotel_id == principal.hotel_id).with_for_update())
    if room is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chambre introuvable.")
    if invoice.status == "open":
        invoice.status = "closed"
        invoice.closed_at = datetime.now(UTC)
    stay.status = "completed"
    stay.checked_out_at = datetime.now(UTC)
    room.status = "dirty"
    db.commit()
    db.refresh(stay)
    record_audit(db, principal, action="check_out", entity_type="stay", entity_id=stay.id)
    db.commit()
    return stay


@router.get("/payment-methods", response_model=list[PaymentMethodRead])
def list_payment_methods(
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> list[PaymentMethod]:
    return list(db.scalars(select(PaymentMethod).where(PaymentMethod.hotel_id == principal.hotel_id, PaymentMethod.is_active.is_(True))))


@router.post("/payment-methods", response_model=PaymentMethodRead, status_code=status.HTTP_201_CREATED)
def create_payment_method(
    payload: PaymentMethodCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> PaymentMethod:
    ensure_permission(db, principal, "settings.write")
    method = PaymentMethod(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(method)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Ce moyen de paiement existe déjà.") from exc
    db.refresh(method)
    record_audit(db, principal, action="created", entity_type="payment_method", entity_id=method.id)
    db.commit()
    return method


@router.post("/invoices", response_model=InvoiceRead, status_code=status.HTTP_201_CREATED)
def create_invoice(
    payload: InvoiceCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Invoice:
    ensure_permission(db, principal, "invoices.write")
    client = db.scalar(select(Client).where(Client.id == payload.client_id, Client.hotel_id == principal.hotel_id))
    if client is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client introuvable.")
    if payload.stay_id is not None and db.scalar(select(Stay).where(Stay.id == payload.stay_id, Stay.hotel_id == principal.hotel_id)) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séjour introuvable.")
    subtotal = sum((line.quantity * line.unit_price for line in payload.lines), Decimal("0"))
    total = subtotal - payload.discount
    if total < 0:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="La réduction dépasse le sous-total.")
    invoice = Invoice(
        hotel_id=principal.hotel_id,
        number=payload.number,
        client_id=payload.client_id,
        stay_id=payload.stay_id,
        subtotal=subtotal,
        discount=payload.discount,
        deposit=payload.deposit,
        total=total,
    )
    db.add(invoice)
    db.flush()
    for line in payload.lines:
        db.add(
            InvoiceLine(
                hotel_id=principal.hotel_id,
                invoice_id=invoice.id,
                service_code=line.service_code,
                label=line.label,
                quantity=line.quantity,
                unit_price=line.unit_price,
                total=line.quantity * line.unit_price,
            )
        )
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Le numéro de facture existe déjà.") from exc
    db.refresh(invoice)
    record_audit(db, principal, action="created", entity_type="invoice", entity_id=invoice.id)
    db.commit()
    return invoice


@router.post("/invoices/{invoice_id}/payments", response_model=InvoiceRead)
def add_payment(
    invoice_id: UUID,
    payload: PaymentCreate,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Invoice:
    ensure_permission(db, principal, "payments.write")
    invoice = db.scalar(
        select(Invoice).where(Invoice.id == invoice_id, Invoice.hotel_id == principal.hotel_id).with_for_update()
    )
    if invoice is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Facture introuvable.")
    if invoice.status != "open":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="La facture est clôturée.")
    method = db.scalar(select(PaymentMethod).where(PaymentMethod.id == payload.payment_method_id, PaymentMethod.hotel_id == principal.hotel_id, PaymentMethod.is_active.is_(True)))
    if method is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Moyen de paiement introuvable.")
    balance = invoice.total - invoice.deposit - invoice.paid_amount
    if payload.amount > balance:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Le paiement dépasse le solde.")
    db.add(Payment(hotel_id=principal.hotel_id, invoice_id=invoice.id, payment_method_id=method.id, amount=payload.amount, reference=payload.reference, recorded_by=principal.user_id))
    invoice.paid_amount += payload.amount
    db.commit()
    db.refresh(invoice)
    record_audit(db, principal, action="payment_recorded", entity_type="invoice", entity_id=invoice.id, after_data={"amount": str(payload.amount)})
    db.commit()
    return invoice


@router.post("/invoices/{invoice_id}/close", response_model=InvoiceRead)
def close_invoice(
    invoice_id: UUID,
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> Invoice:
    ensure_permission(db, principal, "invoices.close")
    invoice = db.scalar(select(Invoice).where(Invoice.id == invoice_id, Invoice.hotel_id == principal.hotel_id).with_for_update())
    if invoice is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Facture introuvable.")
    if invoice.status != "open":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="La facture n'est pas ouverte.")
    if invoice.total - invoice.deposit - invoice.paid_amount > 0:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Le solde doit être réglé avant la clôture.")
    invoice.status = "closed"
    invoice.closed_at = datetime.now(UTC)
    db.commit()
    db.refresh(invoice)
    record_audit(db, principal, action="closed", entity_type="invoice", entity_id=invoice.id)
    db.commit()
    return invoice
