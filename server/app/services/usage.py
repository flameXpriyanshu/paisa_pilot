"""The 30-questions-a-day limit for Ask PaisaPilot.

One row per user per (India-time) day. The increment is a single atomic
"insert, or add 1 if the row exists" statement, so two questions sent at the
same moment can't both read 29 and slip through.
"""

from sqlalchemy.dialects.postgresql import insert as postgres_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.orm import Session

from app import messages
from app.errors import AppError
from app.models import AgentUsage
from app.timeutil import today


def count_question(db: Session, uid: str, daily_limit: int) -> int:
    """Count one more question for today; raise 429 once over the limit."""
    insert = postgres_insert if db.get_bind().dialect.name == "postgresql" else sqlite_insert
    statement = (
        insert(AgentUsage)
        .values(user_id=uid, day=today(), count=1)
        .on_conflict_do_update(
            index_elements=["user_id", "day"],
            set_={"count": AgentUsage.count + 1},
        )
        .returning(AgentUsage.count)
    )
    count = db.execute(statement).scalar_one()
    db.commit()
    if count > daily_limit:
        raise AppError(429, "daily_limit", messages.DAILY_LIMIT)
    return count
