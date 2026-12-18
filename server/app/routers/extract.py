"""POST /extract: AI fills in the expense form from text or receipt text."""

from fastapi import APIRouter, Depends

from app.auth import get_current_uid
from app.language import Language, get_app_language
from app.llm.client import LLMClient, get_llm_client
from app.schemas.extract import ExtractRequest, ExtractResponse
from app.services.extraction import extract_expense

router = APIRouter(tags=["extract"])


@router.post("/extract", response_model=ExtractResponse, dependencies=[Depends(get_current_uid)])
def extract(
    body: ExtractRequest,
    llm: LLMClient = Depends(get_llm_client),
    language: Language = Depends(get_app_language),
) -> ExtractResponse:
    """Signed-in users only (the LLM costs money). Always 200: when the AI
    fails, `extracted` is false and the app opens an empty Confirm screen.
    X-App-Language picks the note's language (en or hi)."""
    return extract_expense(llm, body.text, body.source, language)
