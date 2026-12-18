"""Expense request/response models with the doc's validation rules.

The app checks the same rules for instant feedback, but the server must
never trust the app, so every rule is enforced again here.
"""

import uuid
from datetime import date, datetime, timezone
from decimal import Decimal
from enum import StrEnum
from typing import Annotated, Any, Literal

from pydantic import (
    AfterValidator,
    BaseModel,
    BeforeValidator,
    ConfigDict,
    Field,
    PlainSerializer,
    WithJsonSchema,
    field_serializer,
)

from app import messages
from app.money import TWO_PLACES, rupees_to_json, to_rupees
from app.timeutil import today

MIN_AMOUNT = Decimal("1")  # ₹1
MAX_AMOUNT = Decimal("1000000")  # ₹10,00,000


class Category(StrEnum):
    FOOD = "Food"
    GROCERIES = "Groceries"
    TRANSPORT = "Transport"
    SHOPPING = "Shopping"
    BILLS = "Bills"
    ENTERTAINMENT = "Entertainment"
    HEALTH = "Health"
    OTHER = "Other"


class PaymentMode(StrEnum):
    UPI = "UPI"
    CARD = "Card"
    CASH = "Cash"
    OTHER = "Other"


Source = Literal["text", "receipt", "manual"]

CATEGORY_VALUES = [c.value for c in Category]
PAYMENT_MODE_VALUES = [p.value for p in PaymentMode]


# --- Rule checks shared by create and update -------------------------------


def check_amount(value: Any) -> Decimal:
    """Rupees from ₹1 to ₹10,00,000 with at most 2 decimal places.

    Only real numbers pass: true, "450", null, NaN and Infinity are rejected
    (bool is a subclass of int in Python, hence its own check). 450.555 is
    rejected rather than silently rounded: the server must not save a
    different amount from the one the user typed.
    """
    if isinstance(value, bool) or not isinstance(value, (int, float, Decimal)):
        raise ValueError(messages.AMOUNT)
    # Through str() for floats: Decimal(0.1) is 0.1000000000000000055511...,
    # Decimal(str(0.1)) is exactly 0.1, the number the JSON actually had.
    amount = Decimal(str(value)) if isinstance(value, float) else Decimal(value)
    # is_finite first: comparing NaN with < raises instead of returning False.
    if not amount.is_finite() or not MIN_AMOUNT <= amount <= MAX_AMOUNT:
        raise ValueError(messages.AMOUNT)
    if amount != amount.quantize(TWO_PLACES):
        raise ValueError(messages.AMOUNT)  # more than 2 decimal places
    return to_rupees(amount)


def check_merchant(value: Any) -> str:
    if not isinstance(value, str):
        raise ValueError(messages.MERCHANT)
    value = value.strip()
    if not 1 <= len(value) <= 60:
        raise ValueError(messages.MERCHANT)
    return value


def check_category(value: Any) -> str:
    if value not in CATEGORY_VALUES:
        raise ValueError(messages.CATEGORY)
    return value


def check_payment_mode(value: Any) -> str:
    if value not in PAYMENT_MODE_VALUES:
        raise ValueError(messages.PAYMENT_MODE)
    return value


def check_spent_at(value: date) -> date:
    if value > today():
        raise ValueError(messages.DATE)
    return value


def check_note(value: Any) -> str | None:
    if value is None:
        return None
    if not isinstance(value, str):
        raise ValueError(messages.NOTE)
    value = value.strip()
    if len(value) > 200:
        raise ValueError(messages.NOTE)
    return value or None


# --- Field types: the base type plus the rule check -------------------------

# Money in responses: an exact Decimal inside Python, a plain JSON number
# (350 or 450.5) on the wire, never a string. WithJsonSchema makes /docs say
# "number" too; by default Pydantic advertises a Decimal as number-or-string.
Money = Annotated[
    Decimal,
    PlainSerializer(rupees_to_json, return_type=int | float, when_used="json"),
    WithJsonSchema({"type": "number"}),
]

# Money in requests: check_amount turns the JSON number into exact rupees.
Amount = Annotated[
    Decimal,
    BeforeValidator(check_amount),
    WithJsonSchema({"type": "number", "minimum": int(MIN_AMOUNT), "maximum": int(MAX_AMOUNT)}),
]
Merchant = Annotated[str, BeforeValidator(check_merchant)]
CategoryValue = Annotated[str, BeforeValidator(check_category)]
PaymentModeValue = Annotated[str, BeforeValidator(check_payment_mode)]
SpentAt = Annotated[date, AfterValidator(check_spent_at)]
Note = Annotated[str | None, BeforeValidator(check_note)]


# --- Request bodies ---------------------------------------------------------


class ExpenseCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    amount: Amount
    merchant: Merchant
    category: CategoryValue
    payment_mode: PaymentModeValue
    spent_at: SpentAt
    note: Note = None
    source: Source = "manual"
    ai_confidence: Annotated[float, Field(ge=0.0, le=1.0)] | None = None


class ExpenseUpdate(BaseModel):
    """Any subset of fields. Only fields present in the JSON are changed.

    A missing field defaults to None and is skipped (we read the body with
    exclude_unset). Defaults are not validated, but an explicit null IS, so
    {"amount": null} fails the amount rule. Only `note` may be null,
    which clears it.
    """

    model_config = ConfigDict(extra="ignore")

    amount: Amount = None  # type: ignore[assignment]
    merchant: Merchant = None  # type: ignore[assignment]
    category: CategoryValue = None  # type: ignore[assignment]
    payment_mode: PaymentModeValue = None  # type: ignore[assignment]
    spent_at: SpentAt = None  # type: ignore[assignment]
    note: Note = None


# --- Responses --------------------------------------------------------------


class ExpenseOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    amount: Money
    merchant: str
    category: str
    payment_mode: str
    spent_at: date
    note: str | None
    source: str
    ai_confidence: float | None
    created_at: datetime
    updated_at: datetime

    @field_serializer("created_at", "updated_at")
    def _as_utc(self, value: datetime) -> str:
        # SQLite drops the timezone; Postgres keeps it. Always send UTC with "Z".
        if value.tzinfo is None:
            value = value.replace(tzinfo=timezone.utc)
        return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


class ExpenseList(BaseModel):
    items: list[ExpenseOut]
    limit: int
    offset: int
    has_more: bool
