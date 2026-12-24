from fastapi import FastAPI

from app.api.router import api_router
from app.core.config import settings


app = FastAPI(
    title="HotelGest API",
    version="0.1.0",
    description="API REST sécurisée pour la gestion hôtelière HotelGest.",
    docs_url="/docs",
    openapi_url="/openapi.json",
)
app.include_router(api_router, prefix="/api/v1")


@app.get("/", include_in_schema=False)
def root() -> dict[str, str]:
    return {"name": settings.app_name, "docs": "/docs"}
