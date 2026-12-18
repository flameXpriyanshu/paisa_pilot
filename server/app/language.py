"""Two settings the app sends on every request as headers:

- `X-App-Language: en | hi` (Settings -> Language) decides the language the
  AI writes in: /extract notes and /agent/chat answers.
- `X-Voice-Gender: female | male` (Settings -> Voice) is the voice that reads
  answers aloud. Hindi verbs change with the speaker's gender ("मैं बता सकती
  हूँ" vs "मैं बता सकता हूँ"), so a Hindi answer must match the voice.

They are headers rather than body fields so the same values work for every
endpoint without changing any request body. Anything missing or unknown
falls back to the default (English, female), so an old app behaves as before.
"""

from typing import Literal

from fastapi import Header

Language = Literal["en", "hi"]
VoiceGender = Literal["female", "male"]


def parse_language(value: str | None) -> Language:
    """ "hi" (any case, spaces ignored) is Hindi; everything else is English."""
    return "hi" if (value or "").strip().lower() == "hi" else "en"


def get_app_language(x_app_language: str | None = Header(default=None)) -> Language:
    """FastAPI dependency. FastAPI maps `x_app_language` to the header
    `X-App-Language` (underscores become dashes; header names ignore case)."""
    return parse_language(x_app_language)


def parse_voice_gender(value: str | None) -> VoiceGender:
    """ "male" (any case, spaces ignored) is male; everything else is female,
    the app's default voice."""
    return "male" if (value or "").strip().lower() == "male" else "female"


def get_voice_gender(x_voice_gender: str | None = Header(default=None)) -> VoiceGender:
    """FastAPI dependency for the `X-Voice-Gender` header."""
    return parse_voice_gender(x_voice_gender)
