"""POST /agent/chat end to end with a scripted fake LLM."""

from datetime import date
from decimal import Decimal

from app import messages
from app.llm.client import LLMError, TextDelta, TurnDone
from app.services.agent import MAX_TOOL_STEPS
from app.timeutil import today
from tests.conftest import add_expense, answer_turn, parse_sse, tool_turn


def ask(client, message="How much did I spend on food this month?", **kwargs):
    return client.post("/agent/chat", json={"message": message, **kwargs})


def test_tool_then_answer_streams_events_in_order(client, db, fake_llm):
    add_expense(db, amount=Decimal("890.50"), merchant="Dominos", category="Food")
    add_expense(db, amount=450, merchant="Swiggy", category="Food")
    start = today().replace(day=1).isoformat()
    fake_llm.turns = [
        tool_turn("search_expenses", {"category": "Food", "start": start}),
        answer_turn("You spent ", "₹1,340.50 on food."),
    ]

    response = ask(client)
    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/event-stream")
    events = parse_sse(response.text)

    names = [name for name, _ in events]
    assert names == ["status", "status", "token", "token", "expenses", "done"]
    assert events[1][1] == {"text": "Searching your expenses…"}
    assert "".join(data["text"] for name, data in events if name == "token") == "You spent ₹1,340.50 on food."

    items = events[4][1]["items"]
    assert [e["merchant"] for e in items] == ["Dominos", "Swiggy"]
    assert items[0]["amount"] == 890.5  # full Expense objects, amounts in rupees
    assert items[1]["amount"] == 450
    assert set(items[0]) >= {"id", "category", "payment_mode", "spent_at", "created_at"}

    # The tool result went back to the model as the next user message.
    second_call = fake_llm.stream_calls[1]["messages"]
    assert second_call[-1]["role"] == "user"
    assert second_call[-1]["content"][0]["type"] == "tool_result"
    assert "Dominos" in second_call[-1]["content"][0]["content"]


def test_answer_without_tools_has_no_expenses_event(client, fake_llm):
    fake_llm.turns = [answer_turn(messages.OFF_TOPIC)]
    events = parse_sse(ask(client, "Write me a poem").text)
    assert [name for name, _ in events] == ["status", "token", "done"]


def test_expenses_event_has_at_most_five_rows(client, db, fake_llm):
    for i in range(8):
        add_expense(db, amount=10 * (i + 1), merchant=f"Shop {i}")
    fake_llm.turns = [tool_turn("search_expenses", {"limit": 20}), answer_turn("Here you go.")]
    events = dict(parse_sse(ask(client).text))
    assert len(events["expenses"]["items"]) == 5


def test_system_prompt_has_dates_and_history_is_sent(client, fake_llm):
    fake_llm.turns = [answer_turn("ok")]
    history = [
        {"role": "assistant", "content": "orphan answer"},  # dropped: must start with user
        {"role": "user", "content": "Biggest expense last week"},
        {"role": "assistant", "content": "Your biggest was Dominos."},
    ]
    ask(client, "And this week?", history=history)
    call = fake_llm.stream_calls[0]
    assert today().isoformat() in call["system"]
    assert "Monday to Sunday" in call["system"]
    # Answers may be spoken by text-to-speech: plain sentences, no markdown.
    assert "read your answer aloud" in call["system"]
    assert "no markdown, tables, headings, bullet points" in call["system"]
    # Hindi and Hinglish questions are understood (the answer language is
    # tested in test_language.py).
    assert "पिछले महीने/pichhle mahine = last month" in call["system"]
    assert [m["role"] for m in call["messages"]] == ["user", "assistant", "user"]
    assert call["messages"][-1]["content"] == "And this week?"


def test_history_is_capped_at_six(client, fake_llm):
    fake_llm.turns = [answer_turn("ok")]
    history = [
        {"role": "user" if i % 2 == 0 else "assistant", "content": f"turn {i}"} for i in range(10)
    ]
    ask(client, history=history)
    assert len(fake_llm.stream_calls[0]["messages"]) == 7  # 6 history + the new question


def test_loop_stops_after_four_tool_steps(client, fake_llm):
    tool = {"start": "2026-12-01", "end": "2026-12-31"}
    fake_llm.turns = [tool_turn("get_spending_summary", tool, f"c{i}") for i in range(MAX_TOOL_STEPS)]
    fake_llm.turns.append(answer_turn("Done."))
    events = parse_sse(ask(client).text)
    assert events[-1][0] == "done"
    assert len(fake_llm.stream_calls) == MAX_TOOL_STEPS + 1
    assert [c["allow_tools"] for c in fake_llm.stream_calls] == [True] * MAX_TOOL_STEPS + [False]


def test_bad_tool_input_goes_back_as_error_result(client, fake_llm):
    fake_llm.turns = [
        tool_turn("get_spending_summary", {"start": "last month"}),
        answer_turn("Sorry."),
    ]
    ask(client)
    result = fake_llm.stream_calls[1]["messages"][-1]["content"][0]
    assert result["is_error"] is True


def test_compare_status_names_the_months(client, fake_llm):
    fake_llm.turns = [
        tool_turn("compare_periods", {"a_start": "2026-11-01", "a_end": "2026-11-30",
                                      "b_start": "2026-12-01", "b_end": "2026-12-31"}),
        answer_turn("Less than November."),
    ]
    events = parse_sse(ask(client, "Compare with last month").text)
    assert ("status", {"text": "Comparing November and December…"}) in events


def test_llm_failure_becomes_error_event(client, fake_llm):
    fake_llm.turns = [LLMError("provider down")]
    events = parse_sse(ask(client).text)
    assert events[-1] == (
        "error", {"code": "server_error", "message": "I couldn't answer that right now."}
    )
    assert "done" not in [name for name, _ in events]


def test_refusal_without_text_gets_polite_answer(client, fake_llm):
    fake_llm.turns = [[TurnDone(stop_reason="refusal")]]
    events = parse_sse(ask(client).text)
    assert ("token", {"text": messages.OFF_TOPIC}) in events
    assert events[-1][0] == "done"


def test_text_from_two_turns_is_separated(client, fake_llm):
    fake_llm.turns = [
        [TextDelta("Let me check."), *tool_turn("search_expenses", {})],
        answer_turn("Nothing found."),
    ]
    events = parse_sse(ask(client).text)
    text = "".join(d["text"] for n, d in events if n == "token")
    assert text == "Let me check.\n\nNothing found."


def test_message_validation(client):
    for bad in ("", "   ", "x" * 501):
        response = ask(client, bad)
        assert response.status_code == 422
        assert response.json()["error"] == {
            "code": "validation_error",
            "message": messages.CHAT_MESSAGE,
            "field": "message",
        }


def test_31st_question_of_the_day_is_429(client, fake_llm):
    fake_llm.turns = [answer_turn("ok") for _ in range(30)]
    for _ in range(30):
        assert ask(client).status_code == 200

    response = ask(client)
    assert response.status_code == 429
    assert response.json()["error"] == {
        "code": "daily_limit",
        "message": "You've used today's 30 questions. Try again tomorrow.",
        "field": None,
    }
    # The limit is per user.
    fake_llm.turns = [answer_turn("ok")]
    assert ask(client).status_code == 429
    response = client.post("/agent/chat", json={"message": "hi"}, headers={"X-Test-User": "user-b"})
    assert response.status_code == 200


def test_invalid_question_does_not_use_up_the_limit(client, db):
    ask(client, "")
    from app.models import AgentUsage

    assert db.query(AgentUsage).count() == 0


def test_old_usage_row_does_not_block_today(client, db, fake_llm):
    from app.models import AgentUsage

    db.add(AgentUsage(user_id="user-a", day=date(2020, 1, 1), count=99))
    db.commit()
    fake_llm.turns = [answer_turn("ok")]
    assert ask(client).status_code == 200
