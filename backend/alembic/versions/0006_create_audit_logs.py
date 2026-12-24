"""Create immutable audit logs.

Revision ID: 0006_create_audit_logs
Revises: 0005_create_restaurant
"""
from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0006_create_audit_logs"
down_revision: str | None = "0005_create_restaurant"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "audit_logs",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("hotel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("action", sa.String(length=120), nullable=False),
        sa.Column("entity_type", sa.String(length=120), nullable=False),
        sa.Column("entity_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("before_data", postgresql.JSONB(), nullable=True),
        sa.Column("after_data", postgresql.JSONB(), nullable=True),
        sa.Column("request_id", sa.String(length=100), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_audit_logs_hotel_created_at", "audit_logs", ["hotel_id", "created_at"])
    op.create_index("ix_audit_logs_hotel_entity", "audit_logs", ["hotel_id", "entity_type", "entity_id"])


def downgrade() -> None:
    op.drop_index("ix_audit_logs_hotel_entity", table_name="audit_logs")
    op.drop_index("ix_audit_logs_hotel_created_at", table_name="audit_logs")
    op.drop_table("audit_logs")
