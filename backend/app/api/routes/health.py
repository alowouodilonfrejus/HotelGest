from fastapi import APIRouter


router = APIRouter(tags=["health"])


@router.get("/health", summary="Vérifier la disponibilité de l'API")
def health() -> dict[str, str]:
    return {"status": "ok"}
