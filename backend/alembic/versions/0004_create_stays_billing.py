"""Create stays and transactional billing tables.

Revision ID: 0004_create_stays_billing
Revises: 0003_create_rooms_clients_reservations
"""
from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0004_create_stays_billing"
down_revision: str | None = "0003_create_rooms_clients_reservations"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

uuid = postgresql.UUID(as_uuid=True)


def upgrade() -> None:
    op.create_table(
        "stays",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("reservation_id", uuid, nullable=False),
        sa.Column("client_id", uuid, nullable=False),
        sa.Column("room_id", uuid, nullable=False),
        sa.Column("arrival_date", sa.Date(), nullable=False),
        sa.Column("departure_date", sa.Date(), nullable=False),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="active"),
        sa.Column("checked_in_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("checked_out_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("departure_date > arrival_date", name="ck_stays_valid_period"),
        sa.ForeignKeyConstraint(["client_id"], ["clients.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["reservation_id"], ["reservations.id"]),
        sa.ForeignKeyConstraint(["room_id"], ["rooms.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("reservation_id"),
    )
    op.create_table(
        "payment_methods",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("code", sa.String(length=50), nullable=False),
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "code", name="uq_payment_methods_hotel_code"),
    )
    op.create_table(
        "invoices",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("number", sa.String(length=50), nullable=False),
        sa.Column("client_id", uuid, nullable=False),
        sa.Column("stay_id", uuid, nullable=True),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="open"),
        sa.Column("subtotal", sa.Numeric(14, 2), nullable=False),
        sa.Column("discount", sa.Numeric(14, 2), nullable=False, server_default="0"),
        sa.Column("deposit", sa.Numeric(14, 2), nullable=False, server_default="0"),
        sa.Column("total", sa.Numeric(14, 2), nullable=False),
        sa.Column("paid_amount", sa.Numeric(14, 2), nullable=False, server_default="0"),
        sa.Column("issued_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("closed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("subtotal >= 0 AND discount >= 0 AND deposit >= 0 AND total >= 0", name="ck_invoices_non_negative"),
        sa.ForeignKeyConstraint(["client_id"], ["clients.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["stay_id"], ["stays.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "number", name="uq_invoices_hotel_number"),
    )
    op.create_table(
        "invoice_lines",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("invoice_id", uuid, nullable=False),
        sa.Column("service_code", sa.String(length=50), nullable=False),
        sa.Column("label", sa.String(length=255), nullable=False),
        sa.Column("quantity", sa.Numeric(14, 2), nullable=False),
        sa.Column("unit_price", sa.Numeric(14, 2), nullable=False),
        sa.Column("total", sa.Numeric(14, 2), nullable=False),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["invoice_id"], ["invoices.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_table(
        "payments",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("invoice_id", uuid, nullable=False),
        sa.Column("payment_method_id", uuid, nullable=False),
        sa.Column("amount", sa.Numeric(14, 2), nullable=False),
        sa.Column("reference", sa.String(length=120), nullable=True),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("recorded_by", uuid, nullable=False),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["invoice_id"], ["invoices.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["payment_method_id"], ["payment_methods.id"]),
        sa.ForeignKeyConstraint(["recorded_by"], ["users.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_stays_hotel_status", "stays", ["hotel_id", "status"])
    op.create_index("ix_invoices_hotel_status", "invoices", ["hotel_id", "status"])


def downgrade() -> None:
    op.drop_index("ix_invoices_hotel_status", table_name="invoices")
    op.drop_index("ix_stays_hotel_status", table_name="stays")
    op.drop_table("payments")
    op.drop_table("invoice_lines")
    op.drop_table("invoices")
    op.drop_table("payment_methods")
    op.drop_table("stays")
