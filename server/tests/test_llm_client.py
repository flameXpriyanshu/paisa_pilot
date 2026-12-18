"""LLMClient against the real Anthropic SDK, with the network replaced.

A mock HTTP transport answers instead of api.anthropic.com, so these tests
check the request we send (model, effort, schema, tool_choice) and how we
read the response, for free and offline.
"""

import json

import anthropic
import httpx2
import pytest

from app.llm.client import LLMClient, LLMError, LLMInvalidOutput, TextDelta, ToolResult, TurnDone
from app.schemas.extract import LLMExtraction
from app.services.agent_tools import TOOL_DEFINITIONS

MODEL = "claude-haiku-5-5"


def make_client(handler) -> tuple[LLMClient, list[dict]]:
    """An LLMClient whose SDK talks to `handler` instead of the internet."""
    sent: list[dict] = []

    def record(request: httpx2.Request) -> httpx2.Response:
        sent.append(json.loads(request.content))
        return handler(request)

    llm = LLMClient(api_key="test-key", model=MODEL)
    llm._client = anthropic.Anthropic(
        api_key="test-key",
        http_client=anthropic.DefaultHttpxClient(transport=httpx2.MockTransport(record)),
    )
    return llm, sent


def message_json(content: list[dict], stop_reason: str = "end_turn") -> dict:
    return {
        "id": "msg_test",
        "type": "message",
        "role": "assistant",
        "model": MODEL,
        "content": content,
        "stop_reason": stop_reason,
        "stop_sequence": None,
        "usage": {"input_tokens": 10, "output_tokens": 5},
    }


EXTRACTION = {
    "amount_rupees": 250,
    "merchant": "Auto rickshaw",
    "spent_at": "2026-12-17",
    "category": "Transport",
    "payment_mode": None,
    "note": None,
    "confidence": {"amount": 0.9, "merchant": 0.8, "spent_at": 0.6, "category": 0.9, "payment_mode": 0.1},
}


def test_parse_sends_schema_and_effort_without_thinking_and_reads_json():
    def handler(_request):
        # A thinking block first anyway: blocks are read by type, not position.
        content = [
            {"type": "thinking", "thinking": "", "signature": "sig"},
            {"type": "text", "text": json.dumps(EXTRACTION)},
        ]
        return httpx2.Response(200, json=message_json(content))

    llm, sent = make_client(handler)
    result = llm.parse(system="sys", prompt="250 auto", output_model=LLMExtraction, timeout=5)

    assert result.amount_rupees == 250
    assert result.category.value == "Transport"
    body = sent[0]
    assert body["model"] == MODEL
    assert body["output_config"]["effort"] == "low"
    assert body["output_config"]["format"]["type"] == "json_schema"
    # The model must always decide on a note (text or null), never skip it.
    assert "note" in body["output_config"]["format"]["schema"]["required"]
    # Speed: no thinking for a small JSON form, and a matching token cap.
    assert body["thinking"] == {"type": "disabled"}
    assert body["max_tokens"] == 1024
    assert "temperature" not in body


def test_parse_refusal_is_invalid_output():
    def handler(_request):
        return httpx2.Response(200, json=message_json([], stop_reason="refusal"))

    llm, _ = make_client(handler)
    with pytest.raises(LLMInvalidOutput):
        llm.parse(system="s", prompt="p", output_model=LLMExtraction, timeout=5)


def test_api_errors_become_llm_error():
    def handler(_request):
        return httpx2.Response(
            401, json={"type": "error", "error": {"type": "authentication_error", "message": "bad key"}}
        )

    llm, _ = make_client(handler)
    with pytest.raises(LLMError):
        llm.parse(system="s", prompt="p", output_model=LLMExtraction, timeout=5)


def sse_body(events: list[tuple[str, dict]]) -> bytes:
    return "".join(f"event: {name}\ndata: {json.dumps(data)}\n\n" for name, data in events).encode()


def test_stream_turn_yields_text_then_tool_calls():
    tool_input = {"category": "Food"}
    events = [
        ("message_start", {"type": "message_start", "message": message_json([], stop_reason=None)}),
        ("content_block_start", {"type": "content_block_start", "index": 0,
                                 "content_block": {"type": "text", "text": ""}}),
        ("content_block_delta", {"type": "content_block_delta", "index": 0,
                                 "delta": {"type": "text_delta", "text": "Looking"}}),
        ("content_block_stop", {"type": "content_block_stop", "index": 0}),
        ("content_block_start", {"type": "content_block_start", "index": 1,
                                 "content_block": {"type": "tool_use", "id": "toolu_1",
                                                   "name": "search_expenses", "input": {}}}),
        ("content_block_delta", {"type": "content_block_delta", "index": 1,
                                 "delta": {"type": "input_json_delta",
                                           "partial_json": json.dumps(tool_input)}}),
        ("content_block_stop", {"type": "content_block_stop", "index": 1}),
        ("message_delta", {"type": "message_delta", "delta": {"stop_reason": "tool_use",
                                                              "stop_sequence": None},
                           "usage": {"output_tokens": 12}}),
        ("message_stop", {"type": "message_stop"}),
    ]

    def handler(_request):
        return httpx2.Response(
            200, headers={"content-type": "text/event-stream"}, content=sse_body(events)
        )

    llm, sent = make_client(handler)
    out = list(llm.stream_turn(system="s", messages=[{"role": "user", "content": "q"}],
                               tools=TOOL_DEFINITIONS, allow_tools=False))

    assert out[0] == TextDelta("Looking")
    done = out[-1]
    assert isinstance(done, TurnDone)
    assert done.stop_reason == "tool_use"
    assert done.tool_calls[0].name == "search_expenses"
    assert done.tool_calls[0].input == tool_input
    assert done.assistant_message["role"] == "assistant"

    body = sent[0]
    assert body["stream"] is True
    assert body["tool_choice"] == {"type": "none"}
    assert [t["name"] for t in body["tools"]] == [
        "get_spending_summary", "search_expenses", "compare_periods"
    ]
    assert body["output_config"] == {"effort": "low"}
    assert "thinking" not in body  # the agent keeps adaptive thinking (the default)


def test_tool_results_message_shape():
    llm = LLMClient(api_key="x", model=MODEL)
    message = llm.tool_results_message([ToolResult("toolu_1", "{}"), ToolResult("toolu_2", "bad", True)])
    assert message["role"] == "user"
    assert [b["tool_use_id"] for b in message["content"]] == ["toolu_1", "toolu_2"]
    assert message["content"][1]["is_error"] is True
