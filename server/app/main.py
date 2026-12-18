"""Builds the FastAPI app: error handlers plus one router per feature.

Run locally with:  uvicorn app.main:app --reload
"""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.db import Base, engine
from app.errors import register_error_handlers
from app.routers import agent, command, expenses, extract, health, summary

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s: %(message)s")


@asynccontextmanager
async def lifespan(_: FastAPI):
    """For a quick local run on SQLite, create the tables automatically.
    On Postgres (Supabase) the tables come from migrations/001_init.sql."""
    if engine.dialect.name == "sqlite":
        Base.metadata.create_all(engine)
    yield


def create_app() -> FastAPI:
    app = FastAPI(title="PaisaPilot API", version="1.0.0", lifespan=lifespan)
    register_error_handlers(app)
    for module in (health, expenses, summary, extract, command, agent):
        app.include_router(module.router)
    return app


app = create_app()
