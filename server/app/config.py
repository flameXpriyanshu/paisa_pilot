"""App settings, read once from environment variables (or server/.env in development).

Every secret lives here and only here, so the app code never reads os.environ
directly and tests can swap settings in one place.
"""

from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

SERVER_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=SERVER_DIR / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Postgres on Supabase in production; SQLite works for quick local runs.
    database_url: str = "sqlite:///./paisapilot.db"

    # LLM provider key and model. Only app/llm/client.py uses these.
    llm_api_key: str = ""
    llm_model: str = "claude-haiku-5-5"

    # Firebase project whose ID tokens we accept.
    firebase_project_id: str = ""

    # "Today" for date rules, monthly totals and the daily question limit.
    app_timezone: str = "Asia/Kolkata"

    daily_question_limit: int = 30


@lru_cache
def get_settings() -> Settings:
    """Return the settings object, created once per process."""
    return Settings()
