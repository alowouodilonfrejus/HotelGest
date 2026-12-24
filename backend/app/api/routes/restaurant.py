from datetime import UTC, datetime
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal, get_current_principal
from app.core.audit import record_audit
from app.core.authorization import ensure_permission
from app.db.session import get_db
from app.models.hotel_operations import Room
from app.models.restaurant import Consumption, Product, ProductCategory
from app.models.stays_billing import Stay
from app.schemas.restaurant import (
    ConsumptionCreate,
    ConsumptionRead,
    ProductCategoryCreate,
    ProductCategoryRead,
    ProductCreate,
    ProductRead,
)


router = APIRouter(tags=["restaurant"])


@router.get("/product-categories", response_model=list[ProductCategoryRead])
def list_categories(
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db)
) -> list[ProductCategory]:
    return list(db.scalars(select(ProductCategory).where(ProductCategory.hotel_id == principal.hotel_id, ProductCategory.is_active.is_(True)).order_by(ProductCategory.name)))


@router.post("/product-categories", response_model=ProductCategoryRead, status_code=status.HTTP_201_CREATED)
def create_category(
    payload: ProductCategoryCreate,
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db),
) -> ProductCategory:
    ensure_permission(db, principal, "products.manage")
    category = ProductCategory(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(category)
    db.commit()
    db.refresh(category)
    record_audit(db, principal, action="created", entity_type="product_category", entity_id=category.id)
    db.commit()
    return category


@router.get("/products", response_model=list[ProductRead])
def list_products(
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db)
) -> list[Product]:
    return list(db.scalars(select(Product).where(Product.hotel_id == principal.hotel_id, Product.is_available.is_(True)).order_by(Product.name)))


@router.post("/products", response_model=ProductRead, status_code=status.HTTP_201_CREATED)
def create_product(
    payload: ProductCreate,
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db),
) -> Product:
    ensure_permission(db, principal, "products.manage")
    category = db.scalar(select(ProductCategory).where(ProductCategory.id == payload.category_id, ProductCategory.hotel_id == principal.hotel_id, ProductCategory.is_active.is_(True)))
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Catégorie de produit introuvable.")
    product = Product(hotel_id=principal.hotel_id, **payload.model_dump())
    db.add(product)
    db.commit()
    db.refresh(product)
    record_audit(db, principal, action="created", entity_type="product", entity_id=product.id)
    db.commit()
    return product


@router.post("/consumptions", response_model=ConsumptionRead, status_code=status.HTTP_201_CREATED)
def create_consumption(
    payload: ConsumptionCreate,
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db),
) -> Consumption:
    ensure_permission(db, principal, "consumptions.write")
    if (payload.stay_id is None) == (payload.restaurant_table_id is None):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Une consommation doit cibler un séjour ou une table.")
    product = db.scalar(select(Product).where(Product.id == payload.product_id, Product.hotel_id == principal.hotel_id, Product.is_available.is_(True)))
    if product is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Produit indisponible.")
    if payload.stay_id is not None and db.scalar(select(Stay).where(Stay.id == payload.stay_id, Stay.hotel_id == principal.hotel_id, Stay.status == "active")) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Séjour actif introuvable.")
    consumption = Consumption(hotel_id=principal.hotel_id, unit_price=product.unit_price, **payload.model_dump())
    db.add(consumption)
    db.commit()
    db.refresh(consumption)
    record_audit(db, principal, action="created", entity_type="consumption", entity_id=consumption.id)
    db.commit()
    return consumption


@router.get("/consumptions", response_model=list[ConsumptionRead])
def list_consumptions(
    stay_id: UUID | None = None,
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db),
) -> list[Consumption]:
    query = select(Consumption).where(Consumption.hotel_id == principal.hotel_id, Consumption.status == "active")
    if stay_id is not None:
        query = query.where(Consumption.stay_id == stay_id)
    return list(db.scalars(query.order_by(Consumption.consumed_at.desc())))


@router.post("/consumptions/{consumption_id}/cancel", response_model=ConsumptionRead)
def cancel_consumption(
    consumption_id: UUID,
    principal: CurrentPrincipal = Depends(get_current_principal), db: Session = Depends(get_db),
) -> Consumption:
    ensure_permission(db, principal, "consumptions.cancel")
    consumption = db.scalar(select(Consumption).where(Consumption.id == consumption_id, Consumption.hotel_id == principal.hotel_id))
    if consumption is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Consommation introuvable.")
    if consumption.status != "active":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Consommation déjà annulée.")
    consumption.status = "cancelled"
    consumption.cancelled_at = datetime.now(UTC)
    consumption.cancelled_by = principal.user_id
    db.commit()
    db.refresh(consumption)
    record_audit(db, principal, action="cancelled", entity_type="consumption", entity_id=consumption.id)
    db.commit()
    return consumption
