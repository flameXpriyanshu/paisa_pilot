"""GET /health: lets Cloud Run (and you) check the server is up."""

from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/health")
def health() -> dict[str, str]:
    """No auth, no database: answers as long as the process is running."""
    return {"status": "ok"}
