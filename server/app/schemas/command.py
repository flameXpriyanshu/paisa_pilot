"""POST /command shapes (the voice button on Home), plus the JSON shape we
ask the LLM for.

The AI only classifies: it picks one of 10 actions and, for some actions,
one detail (a category, a search word, a theme, a language or a budget).
The app then does the action itself.
"""

from decimal import Decimal
from enum import StrEnum
from typing import Literal

from pydantic import BaseModel, field_validator, model_validator

from app.language import Language
from app.schemas.expense import Category, Money

MAX_TEXT_CHARS = 300
MAX_SEARCH_CHARS = 60  # the same limit as a merchant name
MIN_BUDGET = Decimal("1")  # ₹1
MAX_BUDGET = Decimal("10000000")  # ₹1,00,00,000

Theme = Literal["light", "dark"]


class CommandAction(StrEnum):
    ADD_EXPENSE = "add_expense"
    OPEN_ADD = "open_add"
    SHOW_TRANSACTIONS = "show_transactions"
    ASK = "ask"
    OPEN_HOME = "open_home"
    OPEN_SETTINGS = "open_settings"
    SET_THEME = "set_theme"
    SET_LANGUAGE = "set_language"
    SET_BUDGET = "set_budget"
    UNKNOWN = "unknown"


# The detail fields each action uses (docs/API.md). Every other field is null.
DETAIL_FIELDS = ("category", "search", "theme", "language", "budget")
FIELDS_BY_ACTION: dict[CommandAction, frozenset[str]] = {
    CommandAction.SHOW_TRANSACTIONS: frozenset({"category", "search"}),
    CommandAction.SET_THEME: frozenset({"theme"}),
    CommandAction.SET_LANGUAGE: frozenset({"language"}),
    CommandAction.SET_BUDGET: frozenset({"budget"}),
}


class CommandRequest(BaseModel):
    text: str

    @field_validator("text")
    @classmethod
    def _text_length(cls, value: str) -> str:
        value = value.strip()
        if not 1 <= len(value) <= MAX_TEXT_CHARS:
            raise ValueError(f"Text must be between 1 and {MAX_TEXT_CHARS} characters")
        return value


class CommandResponse(BaseModel):
    action: CommandAction = CommandAction.UNKNOWN
    category: str | None = None
    search: str | None = None
    theme: Theme | None = None
    language: Language | None = None
    budget: Money | None = None

    @model_validator(mode="after")
    def _only_the_actions_fields(self) -> "CommandResponse":
        """Fields that don't apply to the action are always null, whatever
        the service (or the model) put there."""
        used = FIELDS_BY_ACTION.get(self.action, frozenset())
        for name in DETAIL_FIELDS:
            if name not in used:
                setattr(self, name, None)
        return self


# --- What the LLM returns ----------------------------------------------------
# Kept free of numeric constraints, like LLMExtraction: the service checks
# every value itself. No defaults: the model must decide every field.


class LLMCommand(BaseModel):
    action: CommandAction
    category: Category | None
    search: str | None
    theme: Theme | None
    language: Language | None
    budget_rupees: float | None
