"""Ask PaisaPilot: the tool-calling agent loop, streamed as Server-Sent Events.

The loop, as you'd draw it on a whiteboard:

    question -> LLM -> wants a tool? --yes--> run our fixed query -> result back to LLM -+
                          |                                                             |
                          no (or 4 tool steps used)                 <-------------------+
                          v
                     final answer, streamed word by word

Every step is sent to the app as an SSE event (docs/API.md):
  status   "Checking your expenses…" while a tool runs
  token    the next piece of answer text
  expenses up to 5 rows from the last search, shown under the answer
  done     finished
  error    something failed; the app shows "I couldn't answer that right now."
"""

import json
import logging
from collections.abc import Callable, Iterator
from typing import Any

from sqlalchemy.orm import Session

from app import messages
from app.language import Language, VoiceGender
from app.llm.client import LLMClient, LLMNotConfigured, TextDelta, ToolResult, TurnDone
from app.models import Expense
from app.schemas.chat import ChatTurn
from app.schemas.expense import CATEGORY_VALUES, ExpenseOut
from app.services.agent_tools import SUMMARY_STATUS, TOOL_DEFINITIONS, run_tool, status_for
from app.timeutil import last_week_range, month_range, previous_month_range, today

logger = logging.getLogger(__name__)

MAX_TOOL_STEPS = 4
MAX_EXPENSE_ROWS = 5

# The answer follows the app's language setting (X-App-Language), not the
# question's: someone whose app is in English gets English even if they ask
# in Hindi, so the answer matches the rest of the screen.
ANSWER_LANGUAGE = {
    "en": "Answer in English, even when the question is in Hindi or Hinglish.",
    "hi": "Answer in Hindi written in Devanagari script, even when the question "
    "is in English or Hinglish. Keep merchant names as they appear in the data "
    "(Swiggy, DMart).",
}
# Hindi verbs change with the speaker's gender, and the app reads answers
# aloud in a female or male voice (X-Voice-Gender). A female voice saying
# "मैं बता सकता हूँ" sounds wrong, so the self-references must match it.
# English has no such forms, so English answers get no extra rule.
HINDI_VOICE = {
    "female": 'When you refer to yourself, use feminine forms: "मैं देख रही हूँ", '
    '"मैं बता सकती हूँ", "मैं ढूँढ रही थी". Never use masculine first-person '
    'forms such as "रहा हूँ" or "सकता हूँ".',
    "male": 'When you refer to yourself, use masculine forms: "मैं देख रहा हूँ", '
    '"मैं बता सकता हूँ", "मैं ढूँढ रहा था". Never use feminine first-person forms '
    'such as "रही हूँ" or "सकती हूँ".',
}
HINDI_ADDRESS = (
    'Address the user respectfully as आप, with the standard आप forms '
    '("आपने ₹4,750 खर्च किए", "आप देख सकते हैं").'
)
OFF_TOPIC = {"en": messages.OFF_TOPIC, "hi": messages.OFF_TOPIC_HI}

# The app can read answers aloud (text-to-speech), hence "plain sentences,
# no markdown or bullets": a speaker would read "**" and "|" out loud.
SYSTEM_PROMPT = """You are PaisaPilot, a spending assistant inside an Indian expense \
tracker app. You answer questions about the signed-in user's own expenses.

Today is {today} ({weekday}). Currency is Indian rupees: in every language, \
write amounts like ₹4,750 or ₹1,20,000 (the ₹ sign and Indian digit grouping); \
tool results include a ready "display" string for each amount.
Categories: {categories}. Tool arguments always use these English names.
Useful date ranges:
- this month: {this_month_start} to {this_month_end}
- last month: {last_month_start} to {last_month_end}
- last week (the previous Monday to Sunday): {last_week_start} to {last_week_end}

Questions can be English, Hindi (Devanagari) or Hinglish, typed or spoken. \
In Hindi: इस महीने/is mahine = this month, पिछले महीने/pichhle mahine = last \
month, पिछले हफ़्ते/pichhle hafte = last week, आज/aaj = today, कल/kal = \
yesterday, खाना/khana = food.

Rules:
- {answer_language}
- Get every number from the tools. Never guess, estimate or invent amounts.
- If a period has no expenses, say so plainly.
- When you answer about "last week", state the dates you used.
- Call tools straight away, without writing anything before the tool call.
- The app may read your answer aloud, so write 2-4 short, plain sentences: \
no markdown, tables, headings, bullet points or emojis. The app shows up to 5 \
matching expenses under your answer when you searched, so don't repeat a long list.
- You can only read data. If asked to add, edit or delete an expense, say the \
user can do that from the + button or the Transactions tab.
- No investment, tax or financial advice.
- If the question is not about the user's expenses, reply exactly: \
"{off_topic}\""""


def answer_language_rule(language: Language, voice_gender: VoiceGender = "female") -> str:
    """The language rule; in Hindi it also fixes the assistant's gender and
    the respectful आप address."""
    rule = ANSWER_LANGUAGE[language]
    if language == "hi":
        rule = f"{rule} {HINDI_VOICE[voice_gender]} {HINDI_ADDRESS}"
    return rule


def build_system_prompt(language: Language = "en", voice_gender: VoiceGender = "female") -> str:
    """The system prompt with today's date, ready-made date ranges, the
    answer language and (in Hindi) the voice's grammatical gender.

    Computing "last week" in Python instead of asking the model to do date
    maths is cheaper and removes a whole class of wrong answers.
    """
    day = today()
    this_start, this_end = month_range(day)
    last_start, last_end = previous_month_range(day)
    week_start, week_end = last_week_range(day)
    return SYSTEM_PROMPT.format(
        answer_language=answer_language_rule(language, voice_gender),
        today=day.isoformat(),
        weekday=day.strftime("%A"),
        categories=", ".join(CATEGORY_VALUES),
        this_month_start=this_start.isoformat(),
        this_month_end=this_end.isoformat(),
        last_month_start=last_start.isoformat(),
        last_month_end=last_end.isoformat(),
        last_week_start=week_start.isoformat(),
        last_week_end=week_end.isoformat(),
        off_topic=OFF_TOPIC[language],
    )


def sse(event: str, data: dict[str, Any]) -> str:
    """Format one Server-Sent Event: an `event:` line, a `data:` line, a blank line."""
    return f"event: {event}\ndata: {json.dumps(data, ensure_ascii=False)}\n\n"


def _expense_json(row: Expense) -> dict[str, Any]:
    return ExpenseOut.model_validate(row).model_dump(mode="json")


def run_agent(
    llm: LLMClient,
    session_factory: Callable[[], Session],
    uid: str,
    question: str,
    history: list[ChatTurn],
    language: Language = "en",
    voice_gender: VoiceGender = "female",
) -> Iterator[str]:
    """Answer one question. Yields SSE-formatted strings for StreamingResponse.

    This runs after the endpoint has returned, so it opens its own database
    session instead of using the request's one. `language` is the app's
    language (X-App-Language): the answer is written in it. `voice_gender`
    (X-Voice-Gender) sets the assistant's verb forms in Hindi.
    """
    try:
        with session_factory() as db:
            conversation: list[dict[str, Any]] = [
                {"role": turn.role, "content": turn.content} for turn in history
            ]
            conversation.append({"role": "user", "content": question})
            system = build_system_prompt(language, voice_gender)

            yield sse("status", {"text": messages.localize(SUMMARY_STATUS, language)})

            last_rows: list[Expense] = []
            wrote_text = False
            for step in range(MAX_TOOL_STEPS + 1):
                # After 4 tool steps the model must answer with what it has.
                allow_tools = step < MAX_TOOL_STEPS
                turn: TurnDone | None = None
                started_text = False
                for event in llm.stream_turn(
                    system=system,
                    messages=conversation,
                    tools=TOOL_DEFINITIONS,
                    allow_tools=allow_tools,
                ):
                    if isinstance(event, TextDelta):
                        if wrote_text and not started_text:
                            # Text from an earlier turn: keep paragraphs apart.
                            yield sse("token", {"text": "\n\n"})
                        started_text = True
                        wrote_text = True
                        yield sse("token", {"text": event.text})
                    else:
                        turn = event

                if turn is None:
                    raise RuntimeError("LLM turn ended without a TurnDone")
                if turn.stop_reason == "refusal" and not wrote_text:
                    yield sse("token", {"text": OFF_TOPIC[language]})
                    wrote_text = True
                if turn.stop_reason != "tool_use" or not turn.tool_calls:
                    break  # final answer (or cut off): stop looping

                conversation.append(turn.assistant_message)
                results: list[ToolResult] = []
                for call in turn.tool_calls:
                    yield sse("status", {"text": status_for(call.name, call.input, language)})
                    outcome = run_tool(db, uid, call.name, call.input)
                    if outcome.rows:
                        last_rows = outcome.rows
                    results.append(ToolResult(call.id, outcome.content, outcome.is_error))
                conversation.append(llm.tool_results_message(results))

            if not wrote_text:
                raise RuntimeError("Agent finished without any answer text")
            if last_rows:
                rows = [_expense_json(row) for row in last_rows[:MAX_EXPENSE_ROWS]]
                yield sse("expenses", {"items": rows})
            yield sse("done", {})
    except LLMNotConfigured as exc:
        # Expected until the key is added: one log line, no traceback.
        logger.warning("Agent skipped: %s", exc)
        yield sse("error", {"code": "server_error", "message": messages.localize(messages.AGENT_ERROR, language)})
    except Exception:
        logger.exception("Agent failed for question: %.80s", question)
        yield sse("error", {"code": "server_error", "message": messages.localize(messages.AGENT_ERROR, language)})
