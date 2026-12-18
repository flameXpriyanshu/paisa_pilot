"""Database tables as SQLAlchemy ORM classes.

There is no users table: Firebase owns users, and every row stores the
Firebase uid. Money is exact decimal rupees: NUMERIC(10,2) in the database
and Decimal in Python (₹450.50 is Decimal("450.50")), never float, so totals
never pick up rounding errors. The Postgres version with CHECK constraints is
in migrations/.
"""

import uuid
from datetime import date, datetime, timezone
from decimal import Decimal

from sqlalchemy import Date, DateTime, Float, Index, Integer, Numeric, String, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.db import Base


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


class Expense(Base):
    __tablename__ = "expenses"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    user_id: Mapped[str] = mapped_column(String(128), nullable=False)
    amount: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    merchant: Mapped[str] = mapped_column(String(60), nullable=False)
    category: Mapped[str] = mapped_column(String(20), nullable=False)
    payment_mode: Mapped[str] = mapped_column(String(10), nullable=False)
    spent_at: Mapped[date] = mapped_column(Date, nullable=False)
    note: Mapped[str | None] = mapped_column(String(200), nullable=True)
    source: Mapped[str] = mapped_column(String(10), nullable=False, default="manual")
    ai_confidence: Mapped[float | None] = mapped_column(Float, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, onupdate=utc_now
    )


# Every list query filters by user and sorts newest first, so index exactly that.
Index(
    "ix_expenses_user_spent",
    Expense.user_id,
    Expense.spent_at.desc(),
    Expense.created_at.desc(),
)


class AgentUsage(Base):
    """How many questions a user asked the agent on one (India-time) day."""

    __tablename__ = "agent_usage"

    user_id: Mapped[str] = mapped_column(String(128), primary_key=True)
    day: Mapped[date] = mapped_column(Date, primary_key=True)
    count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
