"""POST /command: the AI works out what a voice or typed command wants."""

from fastapi import APIRouter, Depends

from app.auth import get_current_uid
from app.language import Language, get_app_language
from app.llm.client import LLMClient, get_llm_client
from app.schemas.command import CommandRequest, CommandResponse
from app.services.command import classify_command

router = APIRouter(tags=["command"])


@router.post("/command", response_model=CommandResponse, dependencies=[Depends(get_current_uid)])
def command(
    body: CommandRequest,
    llm: LLMClient = Depends(get_llm_client),
    language: Language = Depends(get_app_language),
) -> CommandResponse:
    """Signed-in users only (the LLM costs money). Always 200: when the AI
    fails, `action` is "unknown" and the app uses its own keyword rules.
    X-App-Language is context for the model only."""
    return classify_command(llm, body.text, language)
