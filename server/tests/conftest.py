"""Shared test setup.

- An in-memory SQLite database replaces Postgres (fresh for every test).
- Firebase is skipped: the `X-Test-User` header says who is calling
  (default "user-a"), so isolation tests can act as two different users.
- A FakeLLM replaces Claude, scripted per test, so tests are free and fast.
"""

import os

os.environ["DATABASE_URL"] = "sqlite://"  # must be set before the app is imported

import uuid
from collections.abc import Iterator
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from typing import Any

import pytest
from fastapi import Header
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app.auth import get_current_uid
from app.db import Base, get_db, get_session_factory
from app.llm.client import TextDelta, ToolCall, ToolResult, TurnDone, get_llm_client
from app.main import app
from app.models import Expense
from app.timeutil import today


class FakeLLM:
    """Stands in for LLMClient. Give it what parse() returns (or raises) and
    the events each stream_turn() call yields, in order."""

    def __init__(self, parse_results: list[Any] | None = None, turns: list[Any] | None = None):
        self.parse_results = list(parse_results or [])
        self.turns = list(turns or [])
        self.parse_calls: list[dict[str, Any]] = []
        self.stream_calls: list[dict[str, Any]] = []

    def parse(self, *, system, prompt, output_model, timeout):
        self.parse_calls.append({"system": system, "prompt": prompt, "timeout": timeout})
        result = self.parse_results.pop(0)
        if isinstance(result, Exception):
            raise result
        return result

    def stream_turn(self, *, system, messages, tools, allow_tools=True):
        self.stream_calls.append(
            {"system": system, "messages": list(messages), "allow_tools": allow_tools}
        )
        turn = self.turns.pop(0)
        if isinstance(turn, Exception):
            raise turn
        yield from turn

    def tool_results_message(self, results: list[ToolResult]) -> dict[str, Any]:
        return {
            "role": "user",
            "content": [
                {"type": "tool_result", "tool_use_id": r.call_id, "content": r.content,
                 "is_error": r.is_error}
                for r in results
            ],
        }


def tool_turn(name: str, tool_input: dict[str, Any], call_id: str = "call_1") -> list[Any]:
    """A scripted model turn that asks for one tool."""
    return [
        TurnDone(
            stop_reason="tool_use",
            tool_calls=[ToolCall(id=call_id, name=name, input=tool_input)],
            assistant_message={"role": "assistant", "content": [{"type": "tool_use", "id": call_id}]},
        )
    ]


def answer_turn(*pieces: str) -> list[Any]:
    """A scripted model turn that streams a final answer."""
    return [*(TextDelta(p) for p in pieces), TurnDone(stop_reason="end_turn")]


@pytest.fixture
def session_factory() -> Iterator[sessionmaker]:
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    Base.metadata.create_all(engine)
    yield sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    engine.dispose()


@pytest.fixture
def db(session_factory) -> Iterator[Session]:
    session = session_factory()
    yield session
    session.close()


@pytest.fixture
def fake_llm() -> FakeLLM:
    return FakeLLM()


@pytest.fixture
def client(session_factory, fake_llm) -> Iterator[TestClient]:
    def override_db() -> Iterator[Session]:
        session = session_factory()
        try:
            yield session
        finally:
            session.close()

    def override_uid(x_test_user: str = Header(default="user-a")) -> str:
        return x_test_user

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[get_session_factory] = lambda: session_factory
    app.dependency_overrides[get_current_uid] = override_uid
    app.dependency_overrides[get_llm_client] = lambda: fake_llm
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


def add_expense(
    db: Session,
    *,
    user_id: str = "user-a",
    amount: Decimal | int = 450,
    merchant: str = "Swiggy",
    category: str = "Food",
    payment_mode: str = "UPI",
    spent_at: date | None = None,
    note: str | None = None,
    created_at: datetime | None = None,
) -> Expense:
    """Insert a row directly (skips API validation; handy for seeding)."""
    now = created_at or datetime.now(timezone.utc) - timedelta(hours=1)
    expense = Expense(
        id=uuid.uuid4(),
        user_id=user_id,
        amount=Decimal(amount),
        merchant=merchant,
        category=category,
        payment_mode=payment_mode,
        spent_at=spent_at or today(),
        note=note,
        source="manual",
        created_at=now,
        updated_at=now,
    )
    db.add(expense)
    db.commit()
    return expense


def parse_sse(text: str) -> list[tuple[str, dict[str, Any]]]:
    """Split an SSE body into (event, data) pairs."""
    import json

    events = []
    for block in text.strip().split("\n\n"):
        name, data = None, None
        for line in block.splitlines():
            if line.startswith("event: "):
                name = line[len("event: "):]
            elif line.startswith("data: "):
                data = json.loads(line[len("data: "):])
        if name is not None:
            events.append((name, data))
    return events
