from fastapi import APIRouter

from app.api.routes.health import router as health_router
from app.api.routes.hotels import router as hotels_router
from app.api.routes.auth import router as auth_router
from app.api.routes.operations import router as operations_router
from app.api.routes.stays_billing import router as stays_billing_router
from app.api.routes.restaurant import router as restaurant_router


api_router = APIRouter()
api_router.include_router(health_router)
api_router.include_router(hotels_router)
api_router.include_router(auth_router)
api_router.include_router(operations_router)
api_router.include_router(stays_billing_router)
api_router.include_router(restaurant_router)
