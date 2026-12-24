"""Create rooms, clients and reservations with overlap protection.

Revision ID: 0003_create_rooms_clients_reservations
Revises: 0002_create_security
"""
from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0003_create_rooms_clients_reservations"
down_revision: str | None = "0002_create_security"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

uuid = postgresql.UUID(as_uuid=True)


def upgrade() -> None:
    op.create_table(
        "room_categories",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("name", sa.String(length=120), nullable=False),
        sa.Column("capacity", sa.Integer(), nullable=False),
        sa.Column("base_rate", sa.Numeric(14, 2), nullable=False, server_default="0"),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "name", name="uq_room_categories_hotel_name"),
    )
    op.create_table(
        "rooms",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("category_id", uuid, nullable=False),
        sa.Column("number", sa.String(length=30), nullable=False),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="free"),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.ForeignKeyConstraint(["category_id"], ["room_categories.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "number", name="uq_rooms_hotel_number"),
    )
    op.create_table(
        "clients",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("first_name", sa.String(length=120), nullable=False),
        sa.Column("last_name", sa.String(length=120), nullable=False),
        sa.Column("phone", sa.String(length=40), nullable=False),
        sa.Column("email", sa.String(length=255), nullable=True),
        sa.Column("address", sa.String(length=255), nullable=True),
        sa.Column("nationality", sa.String(length=80), nullable=True),
        sa.Column("identity_type", sa.String(length=40), nullable=True),
        sa.Column("identity_number", sa.String(length=100), nullable=True),
        sa.Column("archived_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_table(
        "reservations",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("number", sa.String(length=50), nullable=False),
        sa.Column("client_id", uuid, nullable=False),
        sa.Column("room_id", uuid, nullable=False),
        sa.Column("arrival_date", sa.Date(), nullable=False),
        sa.Column("departure_date", sa.Date(), nullable=False),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="confirmed"),
        sa.Column("deposit_amount", sa.Numeric(14, 2), nullable=False, server_default="0"),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("cancellation_reason", sa.Text(), nullable=True),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("cancelled_by", uuid, nullable=True),
        sa.Column("created_by", uuid, nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.CheckConstraint("departure_date > arrival_date", name="ck_reservations_valid_period"),
        sa.ForeignKeyConstraint(["cancelled_by"], ["users.id"]),
        sa.ForeignKeyConstraint(["client_id"], ["clients.id"]),
        sa.ForeignKeyConstraint(["created_by"], ["users.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["room_id"], ["rooms.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "number", name="uq_reservations_hotel_number"),
    )
    op.execute("CREATE EXTENSION IF NOT EXISTS btree_gist")
    op.execute(
        """
        ALTER TABLE reservations
        ADD CONSTRAINT reservations_confirmed_no_overlap
        EXCLUDE USING gist (
            hotel_id WITH =,
            room_id WITH =,
            daterange(arrival_date, departure_date, '[)') WITH &&
        ) WHERE (status = 'confirmed')
        """
    )
    op.create_index("ix_rooms_hotel_status", "rooms", ["hotel_id", "status"])
    op.create_index("ix_reservations_hotel_dates", "reservations", ["hotel_id", "arrival_date", "departure_date"])
    op.create_index("ix_clients_hotel_phone", "clients", ["hotel_id", "phone"])


def downgrade() -> None:
    op.drop_index("ix_clients_hotel_phone", table_name="clients")
    op.drop_index("ix_reservations_hotel_dates", table_name="reservations")
    op.drop_index("ix_rooms_hotel_status", table_name="rooms")
    op.drop_table("reservations")
    op.drop_table("clients")
    op.drop_table("rooms")
    op.drop_table("room_categories")
