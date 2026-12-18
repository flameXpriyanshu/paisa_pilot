"""Database connection: one SQLAlchemy engine and a session per request.

Supabase's connection pooler (PgBouncer-style) cannot handle prepared
statements, so psycopg's automatic statement preparation is turned off.
"""

from collections.abc import Callable, Iterator

from sqlalchemy import create_engine
from sqlalchemy.engine import Engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.config import get_settings


class Base(DeclarativeBase):
    """Parent class of every ORM model (see app/models.py)."""


def normalize_url(url: str) -> str:
    """Make plain postgres:// URLs use the psycopg 3 driver."""
    for prefix in ("postgres://", "postgresql://"):
        if url.startswith(prefix):
            return "postgresql+psycopg://" + url[len(prefix):]
    return url


def build_engine(url: str) -> Engine:
    """Create the engine with settings that suit the database type."""
    url = normalize_url(url)
    if url.startswith("postgresql"):
        return create_engine(
            url,
            pool_pre_ping=True,  # drop dead connections after Cloud Run idles
            pool_size=5,
            max_overflow=5,
            connect_args={"prepare_threshold": None},  # Supabase pooler
        )
    # SQLite (local experiments): allow use from FastAPI's worker threads.
    return create_engine(url, connect_args={"check_same_thread": False})


engine = build_engine(get_settings().database_url)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def get_db() -> Iterator[Session]:
    """FastAPI dependency: one session per request, always closed afterwards."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def get_session_factory() -> Callable[[], Session]:
    """FastAPI dependency for code that outlives the request (the SSE stream).

    A streaming response keeps running after the endpoint returns, so it opens
    and closes its own session instead of borrowing the request's one.
    """
    return SessionLocal
