"""LLMClient: a small wrapper around the Claude API (Anthropic Python SDK).

This is the ONLY file that imports `anthropic`. The rest of the server talks
to the neutral types below (TextDelta, TurnDone, ToolCall, ToolResult,
LLMError), so switching to another provider means rewriting this one file.

Two jobs:
- parse(): one request that must come back as a validated Pydantic object
  (structured output). Used by POST /extract and POST /command.
- stream_turn(): one streamed turn of the agent loop. Yields text as it
  arrives, then a TurnDone saying which tools the model wants to call.
  Used by POST /agent/chat.

Model notes (Claude Haiku 5.5): it thinks before answering by default
(adaptive thinking), so a response can start with `thinking` blocks. We read
blocks by type, never by position, and we send the assistant's full content
back unchanged in the tool loop. Sampling settings (temperature etc.) are
not sent: this model rejects non-default values. `effort: low` keeps it fast
and cheap.

Speed: parse() turns thinking off (`thinking: disabled`, allowed at effort
high or below). Filling a small fixed JSON form doesn't need it, and
skipping it saves the time the user spends watching a spinner. The agent
keeps adaptive thinking: choosing tools and dates benefits from it.
"""

import logging
import os
from collections.abc import Iterator
from dataclasses import dataclass, field
from functools import lru_cache
from typing import Any, TypeVar

import anthropic
from pydantic import BaseModel, ValidationError

from app.config import get_settings

logger = logging.getLogger(__name__)

T = TypeVar("T", bound=BaseModel)

EXTRACT_MAX_TOKENS = 1024  # a small JSON answer (no thinking): a few hundred tokens at most
AGENT_MAX_TOKENS = 4096  # short chat answer + room for thinking


# --- Provider-neutral types -------------------------------------------------


class LLMError(Exception):
    """The LLM call failed (network, rate limit, bad key, provider outage)."""


class LLMNotConfigured(LLMError):
    """No API key is set, so the AI features are off. Not worth a retry."""


class LLMTimeout(LLMError):
    """The LLM did not answer in time."""


class LLMInvalidOutput(LLMError):
    """The LLM answered, but not with something we can use."""


@dataclass(frozen=True)
class ToolCall:
    id: str
    name: str
    input: dict[str, Any]


@dataclass(frozen=True)
class ToolResult:
    call_id: str
    content: str
    is_error: bool = False


@dataclass(frozen=True)
class TextDelta:
    """A piece of answer text, forwarded to the app as an SSE `token`."""

    text: str


@dataclass(frozen=True)
class TurnDone:
    """End of one model turn.

    stop_reason: "end_turn", "tool_use", "max_tokens" or "refusal".
    assistant_message: append it to the conversation as-is before the tool
    results; its shape belongs to the provider.
    """

    stop_reason: str
    tool_calls: list[ToolCall] = field(default_factory=list)
    assistant_message: dict[str, Any] = field(default_factory=dict)


# --- Claude implementation --------------------------------------------------


class LLMClient:
    def __init__(self, api_key: str, model: str):
        self._api_key = api_key or None  # None: SDK reads ANTHROPIC_API_KEY
        self._model = model
        self._client: anthropic.Anthropic | None = None

    @property
    def is_configured(self) -> bool:
        """False when no key is set, or it is still the `sk-ant-...`
        placeholder from .env.example (real keys never contain "...")."""
        key = self._api_key or os.environ.get("ANTHROPIC_API_KEY", "")
        return bool(key) and "..." not in key

    def _sdk(self) -> anthropic.Anthropic:
        """Create the SDK client on first use, so a missing key fails a request
        (which callers handle) instead of crashing the server at startup.
        Without a key we stop here with a clear error, instead of letting the
        SDK fail deep inside every request."""
        if not self.is_configured:
            raise LLMNotConfigured("AI is off: LLM_API_KEY is not set (see docs/guide/10-claude-api-key.md)")
        if self._client is None:
            try:
                self._client = anthropic.Anthropic(api_key=self._api_key)
            except anthropic.AnthropicError as exc:
                raise LLMError(f"LLM client not configured: {exc}") from exc
        return self._client

    def parse(self, *, system: str, prompt: str, output_model: type[T], timeout: float) -> T:
        """Ask once and return the answer as a validated `output_model`.

        Structured output makes the model answer in the model's JSON schema;
        Pydantic then validates it. No SDK retries: the caller owns the
        retry-once rule and the overall time limit. Thinking is off for speed
        (see the module docstring).
        """
        try:
            response = self._sdk().with_options(timeout=timeout, max_retries=0).messages.parse(
                model=self._model,
                max_tokens=EXTRACT_MAX_TOKENS,
                system=system,
                messages=[{"role": "user", "content": prompt}],
                output_format=output_model,
                output_config={"effort": "low"},
                thinking={"type": "disabled"},
            )
        except anthropic.APITimeoutError as exc:
            raise LLMTimeout("LLM timed out") from exc
        except ValidationError as exc:
            raise LLMInvalidOutput(f"Output failed validation: {exc}") from exc
        except anthropic.RateLimitError as exc:
            raise LLMError("LLM rate limited") from exc
        except anthropic.AuthenticationError as exc:
            logger.error("LLM API key rejected")
            raise LLMError("LLM authentication failed") from exc
        except anthropic.APIStatusError as exc:
            raise LLMError(f"LLM API error {exc.status_code}") from exc
        except anthropic.APIConnectionError as exc:
            raise LLMError("Could not reach the LLM") from exc

        if response.stop_reason in ("refusal", "max_tokens") or response.parsed_output is None:
            raise LLMInvalidOutput(f"No usable output (stop_reason={response.stop_reason})")
        return response.parsed_output

    def stream_turn(
        self,
        *,
        system: str,
        messages: list[dict[str, Any]],
        tools: list[dict[str, Any]],
        allow_tools: bool = True,
    ) -> Iterator[TextDelta | TurnDone]:
        """Stream one turn: yield TextDelta pieces, then exactly one TurnDone.

        With allow_tools=False the model must answer in text. The tool list is
        still sent because earlier messages contain tool calls.
        """
        request: dict[str, Any] = {
            "model": self._model,
            "max_tokens": AGENT_MAX_TOKENS,
            "system": system,
            "messages": messages,
            "tools": tools,
            "output_config": {"effort": "low"},
        }
        if not allow_tools:
            request["tool_choice"] = {"type": "none"}

        try:
            with self._sdk().with_options(timeout=60.0).messages.stream(**request) as stream:
                for event in stream:
                    if event.type == "text" and event.text:
                        yield TextDelta(event.text)
                final = stream.get_final_message()
        except anthropic.APITimeoutError as exc:
            raise LLMTimeout("LLM timed out") from exc
        except anthropic.RateLimitError as exc:
            raise LLMError("LLM rate limited") from exc
        except anthropic.AuthenticationError as exc:
            logger.error("LLM API key rejected")
            raise LLMError("LLM authentication failed") from exc
        except anthropic.APIStatusError as exc:
            raise LLMError(f"LLM API error {exc.status_code}") from exc
        except anthropic.APIConnectionError as exc:
            raise LLMError("Could not reach the LLM") from exc

        tool_calls = [
            ToolCall(id=block.id, name=block.name, input=block.input if isinstance(block.input, dict) else {})
            for block in final.content
            if block.type == "tool_use"
        ]
        yield TurnDone(
            stop_reason=final.stop_reason or "end_turn",
            tool_calls=tool_calls,
            # The full content, thinking blocks included, goes back unchanged.
            assistant_message={"role": "assistant", "content": final.content},
        )

    def tool_results_message(self, results: list[ToolResult]) -> dict[str, Any]:
        """All tool results of one turn go back together in one user message."""
        return {
            "role": "user",
            "content": [
                {
                    "type": "tool_result",
                    "tool_use_id": result.call_id,
                    "content": result.content,
                    "is_error": result.is_error,
                }
                for result in results
            ],
        }


@lru_cache
def get_llm_client() -> LLMClient:
    """FastAPI dependency: one shared client per process (tests override it)."""
    settings = get_settings()
    return LLMClient(api_key=settings.llm_api_key, model=settings.llm_model)
