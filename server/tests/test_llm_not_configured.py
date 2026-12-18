"""Without an API key the AI features switch off quickly and quietly."""

import logging

import pytest

from app.llm.client import LLMClient, LLMNotConfigured
from app.services.agent import run_agent
from app.services.extraction import extract_expense


@pytest.fixture
def no_env_key(monkeypatch):
    monkeypatch.delenv("ANTHROPIC_API_KEY", raising=False)


@pytest.mark.parametrize("key", ["", "sk-ant-..."])
def test_missing_or_placeholder_key_is_not_configured(no_env_key, key):
    llm = LLMClient(api_key=key, model="claude-haiku-5-5")
    assert not llm.is_configured
    with pytest.raises(LLMNotConfigured):
        llm.parse(system="s", prompt="p", output_model=object, timeout=5)


def test_real_looking_key_is_configured(no_env_key):
    assert LLMClient(api_key="sk-ant-api03-abc", model="m").is_configured


def test_extraction_without_key_tries_once_and_returns_empty(no_env_key, caplog):
    llm = LLMClient(api_key="", model="m")
    calls = []
    original = llm.parse

    def counting_parse(**kwargs):
        calls.append(1)
        return original(**kwargs)

    llm.parse = counting_parse
    result = extract_expense(llm, "250 auto", "text")
    assert result.extracted is False and result.amount is None
    assert len(calls) == 1  # no pointless retry
    assert not [r for r in caplog.records if r.levelno >= logging.ERROR]


def test_agent_without_key_sends_error_event_without_traceback(no_env_key, caplog):
    llm = LLMClient(api_key="", model="m")

    class NoSession:
        def __enter__(self):
            return None

        def __exit__(self, *exc):
            return False

    events = list(run_agent(llm, NoSession, "uid-1", "How much on food?", []))
    assert events[-1].startswith("event: error")
    assert not [r for r in caplog.records if r.levelno >= logging.ERROR]
