"""POST /agent/chat request body."""

from typing import Literal

from pydantic import BaseModel, field_validator

from app import messages

MAX_HISTORY = 6  # the doc: send the last 6 messages as history
MAX_HISTORY_CHARS = 2000  # earlier answers are short; cap anything absurd


class ChatTurn(BaseModel):
    role: Literal["user", "assistant"]
    content: str

    @field_validator("content")
    @classmethod
    def _cap_length(cls, value: str) -> str:
        return value.strip()[:MAX_HISTORY_CHARS]


class ChatRequest(BaseModel):
    message: str
    history: list[ChatTurn] = []

    @field_validator("message")
    @classmethod
    def _message_length(cls, value: str) -> str:
        value = value.strip()
        if not 1 <= len(value) <= 500:
            raise ValueError(messages.CHAT_MESSAGE)
        return value

    @field_validator("history")
    @classmethod
    def _keep_recent(cls, value: list[ChatTurn]) -> list[ChatTurn]:
        recent = [turn for turn in value if turn.content][-MAX_HISTORY:]
        # The conversation sent to the LLM must start with a user turn.
        while recent and recent[0].role != "user":
            recent.pop(0)
        return recent
