"""The agent's 3 read-only tools.

The LLM never writes SQL. It can only ask for one of these functions by name,
with a few arguments we validate first. Each function runs a fixed query whose
first filter is the signed-in user's id, so the model cannot read another
user's data, change anything, or run a query we didn't write.

Results go back to the LLM as JSON: each amount is a rupee number plus a
ready-made "₹1,20,000" string, so the model never formats money itself.
The maths stays in Decimal; json.dumps can't write a Decimal, so _money()
turns each amount into a plain JSON number at the very end.
"""

import json
from dataclasses import dataclass, field
from datetime import date
from decimal import Decimal
from typing import Annotated, Any, Literal

from pydantic import BaseModel, Field, ValidationError, model_validator
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app import messages
from app.models import Expense
from app.money import format_inr, rupees_to_json, to_rupees
from app.schemas.expense import Category
from app.services.expense_service import escape_like

SUMMARY_STATUS = messages.SUMMARY_STATUS
SEARCH_STATUS = messages.SEARCH_STATUS
MAX_GROUPS = 31  # enough for every day of a month

# --- Tool definitions sent to the LLM (name, description, JSON schema) -------

TOOL_DEFINITIONS: list[dict[str, Any]] = [
    {
        "name": "get_spending_summary",
        "description": (
            "Total spending between two dates (inclusive), split into groups. "
            "Use it for 'how much did I spend' questions. group_by is 'category' "
            "(default), 'merchant' or 'day'."
        ),
        "input_schema": {
            "type": "object",
            "properties": {
                "start": {"type": "string", "format": "date", "description": "YYYY-MM-DD"},
                "end": {"type": "string", "format": "date", "description": "YYYY-MM-DD"},
                "group_by": {"type": "string", "enum": ["category", "merchant", "day"]},
            },
            "required": ["start", "end"],
        },
    },
    {
        "name": "search_expenses",
        "description": (
            "Find individual expenses, largest amount first. All filters are "
            "optional: query matches merchant or note text, category is one of "
            "the 8 categories, start/end limit the dates (inclusive). Use it for "
            "'biggest expense', 'what did I buy at X' or to list expenses."
        ),
        "input_schema": {
            "type": "object",
            "properties": {
                "query": {"type": "string", "description": "Text to find in merchant or note"},
                "category": {"type": "string", "enum": [c.value for c in Category]},
                "start": {"type": "string", "format": "date", "description": "YYYY-MM-DD"},
                "end": {"type": "string", "format": "date", "description": "YYYY-MM-DD"},
                "limit": {"type": "integer", "minimum": 1, "maximum": 20},
            },
            "required": [],
        },
    },
    {
        "name": "compare_periods",
        "description": (
            "Compare total spending of two periods, overall and per category. "
            "Period A is the earlier one, period B the later one; change = B - A."
        ),
        "input_schema": {
            "type": "object",
            "properties": {
                "a_start": {"type": "string", "format": "date"},
                "a_end": {"type": "string", "format": "date"},
                "b_start": {"type": "string", "format": "date"},
                "b_end": {"type": "string", "format": "date"},
            },
            "required": ["a_start", "a_end", "b_start", "b_end"],
        },
    },
]


# --- Argument models: the LLM's input is untrusted, so validate it ----------


def _check_order(start: date | None, end: date | None) -> None:
    if start and end and start > end:
        raise ValueError("start must be on or before end")


class SummaryArgs(BaseModel):
    start: date
    end: date
    group_by: Literal["category", "merchant", "day"] = "category"

    @model_validator(mode="after")
    def _order(self) -> "SummaryArgs":
        _check_order(self.start, self.end)
        return self


class SearchArgs(BaseModel):
    query: Annotated[str, Field(max_length=60)] | None = None
    category: Category | None = None
    start: date | None = None
    end: date | None = None
    limit: Annotated[int, Field(ge=1, le=20)] = 10

    @model_validator(mode="after")
    def _order(self) -> "SearchArgs":
        _check_order(self.start, self.end)
        return self


class CompareArgs(BaseModel):
    a_start: date
    a_end: date
    b_start: date
    b_end: date

    @model_validator(mode="after")
    def _order(self) -> "CompareArgs":
        _check_order(self.a_start, self.a_end)
        _check_order(self.b_start, self.b_end)
        return self


# --- The queries -------------------------------------------------------------


def _money(amount: Decimal) -> dict[str, Any]:
    return {"rupees": rupees_to_json(amount), "display": format_inr(amount)}


def _in_range(uid: str, start: date | None, end: date | None) -> list[Any]:
    conditions: list[Any] = [Expense.user_id == uid]
    if start:
        conditions.append(Expense.spent_at >= start)
    if end:
        conditions.append(Expense.spent_at <= end)
    return conditions


def _category_totals(db: Session, uid: str, start: date, end: date) -> dict[str, Decimal]:
    total = func.sum(Expense.amount)
    rows = db.execute(
        select(Expense.category, total)
        .where(*_in_range(uid, start, end))
        .group_by(Expense.category)
        .order_by(total.desc())
    ).all()
    return {category: to_rupees(amount) for category, amount in rows}


def get_spending_summary(db: Session, uid: str, args: SummaryArgs) -> dict[str, Any]:
    """Totals between two dates, grouped by category, merchant or day."""
    group_column = {
        "category": Expense.category,
        "merchant": Expense.merchant,
        "day": Expense.spent_at,
    }[args.group_by]
    total = func.sum(Expense.amount)
    count = func.count(Expense.id)
    query = select(group_column, total, count).where(*_in_range(uid, args.start, args.end))
    query = query.group_by(group_column)
    query = query.order_by(group_column) if args.group_by == "day" else query.order_by(total.desc())
    rows = db.execute(query.limit(MAX_GROUPS)).all()

    # The grand total comes from its own query: with many merchants or days,
    # the group list is cut at MAX_GROUPS but the total must still be exact.
    grand_total, expense_count = db.execute(
        select(func.coalesce(total, 0), count).where(*_in_range(uid, args.start, args.end))
    ).one()
    return {
        "start": args.start.isoformat(),
        "end": args.end.isoformat(),
        "total": _money(to_rupees(grand_total)),
        "expense_count": int(expense_count),
        "group_by": args.group_by,
        "groups": [
            {"key": str(key), "total": _money(to_rupees(amount)), "count": int(n)}
            for key, amount, n in rows
        ],
    }


def search_expenses(db: Session, uid: str, args: SearchArgs) -> tuple[dict[str, Any], list[Expense]]:
    """Matching expenses, largest first. Also returns the rows for the app."""
    query = select(Expense).where(*_in_range(uid, args.start, args.end))
    if args.category:
        query = query.where(Expense.category == args.category.value)
    if args.query:
        pattern = f"%{escape_like(args.query.strip())}%"
        query = query.where(
            or_(
                Expense.merchant.ilike(pattern, escape="\\"),
                Expense.note.ilike(pattern, escape="\\"),
            )
        )
    query = query.order_by(Expense.amount.desc(), Expense.spent_at.desc()).limit(args.limit)
    rows = list(db.scalars(query))

    result = {
        "count": len(rows),
        "expenses": [
            {
                "date": row.spent_at.isoformat(),
                "merchant": row.merchant,
                "category": row.category,
                "amount": _money(row.amount),
                "payment_mode": row.payment_mode,
                "note": row.note,
            }
            for row in rows
        ],
    }
    return result, rows


def compare_periods(db: Session, uid: str, args: CompareArgs) -> dict[str, Any]:
    """Totals of two periods, per-category totals, and the change B - A."""
    a_by_category = _category_totals(db, uid, args.a_start, args.a_end)
    b_by_category = _category_totals(db, uid, args.b_start, args.b_end)
    a_total = sum(a_by_category.values(), Decimal(0))
    b_total = sum(b_by_category.values(), Decimal(0))
    change = b_total - a_total
    # A percentage isn't money, so a float is fine once the Decimal maths is done.
    percent = float(round(change * 100 / a_total, 1)) if a_total else None

    return {
        "period_a": {
            "start": args.a_start.isoformat(),
            "end": args.a_end.isoformat(),
            "total": _money(a_total),
            "by_category": {k: _money(v) for k, v in a_by_category.items()},
        },
        "period_b": {
            "start": args.b_start.isoformat(),
            "end": args.b_end.isoformat(),
            "total": _money(b_total),
            "by_category": {k: _money(v) for k, v in b_by_category.items()},
        },
        "change": _money(change),
        "change_percent": percent,  # None when period A had no spending
    }


# --- Dispatch ------------------------------------------------------------------


@dataclass
class ToolOutcome:
    content: str  # JSON text for the LLM
    is_error: bool = False
    rows: list[Expense] = field(default_factory=list)  # search results for the app


def status_for(name: str, raw_input: dict[str, Any], language: str = "en") -> str:
    """The status line the app shows while this tool runs, in the app's
    language (Hindi when X-App-Language is hi)."""
    if name == "search_expenses":
        return messages.localize(SEARCH_STATUS, language)
    if name == "compare_periods":
        try:
            month_a = date.fromisoformat(str(raw_input.get("a_start"))).month
            month_b = date.fromisoformat(str(raw_input.get("b_start"))).month
        except ValueError:
            return messages.localize(SUMMARY_STATUS, language)
        if month_a != month_b:
            return messages.compare_status(month_a, month_b, language)
    return messages.localize(SUMMARY_STATUS, language)


def run_tool(db: Session, uid: str, name: str, raw_input: dict[str, Any]) -> ToolOutcome:
    """Validate the LLM's arguments, run the matching query, return JSON text.

    Bad arguments or an unknown tool name come back as an error result the
    model can read and correct, instead of crashing the conversation.
    """
    try:
        if name == "get_spending_summary":
            result = get_spending_summary(db, uid, SummaryArgs.model_validate(raw_input))
            return ToolOutcome(json.dumps(result, ensure_ascii=False))
        if name == "search_expenses":
            result, rows = search_expenses(db, uid, SearchArgs.model_validate(raw_input))
            return ToolOutcome(json.dumps(result, ensure_ascii=False), rows=rows)
        if name == "compare_periods":
            result = compare_periods(db, uid, CompareArgs.model_validate(raw_input))
            return ToolOutcome(json.dumps(result, ensure_ascii=False))
    except ValidationError as exc:
        problems = "; ".join(f"{'.'.join(map(str, e['loc']))}: {e['msg']}" for e in exc.errors())
        return ToolOutcome(f"Invalid arguments: {problems}", is_error=True)
    return ToolOutcome(f"Unknown tool: {name}", is_error=True)
