"""POST /agent/chat: Ask PaisaPilot, answered as a Server-Sent Events stream."""

from collections.abc import Callable

from fastapi import APIRouter, Depends
from fastapi.responses import StreamingResponse
from sqlalchemy.orm import Session

from app.auth import get_current_uid
from app.config import get_settings
from app.db import get_db, get_session_factory
from app.language import Language, VoiceGender, get_app_language, get_voice_gender
from app.llm.client import LLMClient, get_llm_client
from app.schemas.chat import ChatRequest
from app.services.agent import run_agent
from app.services.usage import count_question

router = APIRouter(prefix="/agent", tags=["agent"])


@router.post("/chat")
def chat(
    body: ChatRequest,
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
    llm: LLMClient = Depends(get_llm_client),
    session_factory: Callable[[], Session] = Depends(get_session_factory),
    language: Language = Depends(get_app_language),
    voice_gender: VoiceGender = Depends(get_voice_gender),
) -> StreamingResponse:
    """Check the daily limit (429 before any streaming), then stream the answer
    in the app's language (X-App-Language: en or hi), with Hindi verb forms
    matching the voice that reads it aloud (X-Voice-Gender: female or male).

    Errors after this point can't change the HTTP status (200 is already
    sent), so they arrive as an `error` event inside the stream.
    """
    count_question(db, uid, get_settings().daily_question_limit)
    return StreamingResponse(
        run_agent(llm, session_factory, uid, body.message, body.history, language, voice_gender),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )
