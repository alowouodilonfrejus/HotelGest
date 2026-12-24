from uuid import UUID

from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal
from app.models.audit import AuditLog


def record_audit(
    db: Session,
    principal: CurrentPrincipal,
    *,
    action: str,
    entity_type: str,
    entity_id: UUID | None = None,
    before_data: dict | None = None,
    after_data: dict | None = None,
) -> None:
    db.add(
        AuditLog(
            hotel_id=principal.hotel_id,
            user_id=principal.user_id,
            action=action,
            entity_type=entity_type,
            entity_id=entity_id,
            before_data=before_data,
            after_data=after_data,
        )
    )
