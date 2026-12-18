"""POST /extract shapes, plus the exact JSON shape we ask the LLM for.

LLMExtraction is what the model must return (structured output). Its
amount is a plain JSON number in rupees, the way people and receipts write
money; the service turns it into an exact 2-decimal Decimal and checks every
value before it reaches the app.
"""

from datetime import date
from typing import Literal

from pydantic import BaseModel, field_validator

from app.schemas.expense import Category, Money, PaymentMode


class ExtractRequest(BaseModel):
    text: str
    source: Literal["text", "receipt"] = "text"

    @field_validator("text")
    @classmethod
    def _text_length(cls, value: str) -> str:
        value = value.strip()
        if not 1 <= len(value) <= 4000:
            raise ValueError("Text must be between 1 and 4000 characters")
        return value


class FieldConfidence(BaseModel):
    amount: float = 0.0
    merchant: float = 0.0
    spent_at: float = 0.0
    category: float = 0.0
    payment_mode: float = 0.0


class ExtractResponse(BaseModel):
    extracted: bool
    amount: Money | None = None
    merchant: str | None = None
    spent_at: date | None = None
    category: str | None = None
    payment_mode: str | None = None
    # What was bought ("Dal and oil"), in the app's language. No confidence
    # score: it's free text the user can edit, not a field we validate.
    note: str | None = None
    confidence: FieldConfidence = FieldConfidence()


# --- What the LLM returns ----------------------------------------------------
# Kept free of numeric constraints: structured output supports a subset of
# JSON Schema, and the service clamps and checks values itself.


class LLMConfidence(BaseModel):
    amount: float
    merchant: float
    spent_at: float
    category: float
    payment_mode: float


class LLMExtraction(BaseModel):
    amount_rupees: float | None
    merchant: str | None
    spent_at: str | None  # YYYY-MM-DD
    category: Category | None
    payment_mode: PaymentMode | None
    # No default on purpose: a required field makes the model always decide
    # (a note or an explicit null) instead of silently leaving it out.
    note: str | None
    confidence: LLMConfidence
