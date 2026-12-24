from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal
from app.models.security import Permission, Role, RolePermission, UserRole


def ensure_permission(db: Session, principal: CurrentPrincipal, permission_code: str) -> None:
    allowed = db.scalar(
        select(Permission.id)
        .join(RolePermission, RolePermission.permission_id == Permission.id)
        .join(Role, Role.id == RolePermission.role_id)
        .join(UserRole, UserRole.role_id == Role.id)
        .where(
            Permission.code == permission_code,
            UserRole.user_id == principal.user_id,
            UserRole.hotel_id == principal.hotel_id,
        )
    )
    if allowed is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Permission insuffisante pour cette opération.",
        )
