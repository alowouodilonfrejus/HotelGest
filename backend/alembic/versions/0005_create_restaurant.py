"""Create restaurant and bar catalog and consumptions.

Revision ID: 0005_create_restaurant
Revises: 0004_create_stays_billing
"""
from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0005_create_restaurant"
down_revision: str | None = "0004_create_stays_billing"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

uuid = postgresql.UUID(as_uuid=True)


def upgrade() -> None:
    op.create_table(
        "product_categories",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("name", sa.String(length=120), nullable=False),
        sa.Column("service_code", sa.String(length=50), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "name", name="uq_product_categories_hotel_name"),
    )
    op.create_table(
        "products",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("category_id", uuid, nullable=False),
        sa.Column("name", sa.String(length=160), nullable=False),
        sa.Column("unit_price", sa.Numeric(14, 2), nullable=False),
        sa.Column("is_available", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.ForeignKeyConstraint(["category_id"], ["product_categories.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_table(
        "restaurant_tables",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("number", sa.String(length=30), nullable=False),
        sa.Column("label", sa.String(length=120), nullable=True),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="available"),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("hotel_id", "number", name="uq_restaurant_tables_hotel_number"),
    )
    op.create_table(
        "consumptions",
        sa.Column("id", uuid, nullable=False),
        sa.Column("hotel_id", uuid, nullable=False),
        sa.Column("product_id", uuid, nullable=False),
        sa.Column("stay_id", uuid, nullable=True),
        sa.Column("restaurant_table_id", uuid, nullable=True),
        sa.Column("quantity", sa.Numeric(14, 2), nullable=False),
        sa.Column("unit_price", sa.Numeric(14, 2), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("status", sa.String(length=30), nullable=False, server_default="active"),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("cancelled_by", uuid, nullable=True),
        sa.CheckConstraint("quantity > 0", name="ck_consumptions_positive_quantity"),
        sa.CheckConstraint("(stay_id IS NULL) <> (restaurant_table_id IS NULL)", name="ck_consumptions_one_target"),
        sa.ForeignKeyConstraint(["cancelled_by"], ["users.id"]),
        sa.ForeignKeyConstraint(["hotel_id"], ["hotels.id"]),
        sa.ForeignKeyConstraint(["product_id"], ["products.id"]),
        sa.ForeignKeyConstraint(["restaurant_table_id"], ["restaurant_tables.id"]),
        sa.ForeignKeyConstraint(["stay_id"], ["stays.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_consumptions_hotel_stay", "consumptions", ["hotel_id", "stay_id", "status"])


def downgrade() -> None:
    op.drop_index("ix_consumptions_hotel_stay", table_name="consumptions")
    op.drop_table("consumptions")
    op.drop_table("restaurant_tables")
    op.drop_table("products")
    op.drop_table("product_categories")
