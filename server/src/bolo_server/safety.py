"""Sensitive-content rules and handling of untrusted text.

The phone applies the same rules first (SensitiveText.kt); the server checks again so a
bug or an old app version can't make the LLM process an OTP or a password.
"""

from __future__ import annotations

import re

# One-time codes, PINs, passwords, card and bank details: never processed, stored or
# suggested. Bangla and English wording, because messages arrive in both.
_SENSITIVE_WORDS = re.compile(
    r"\b(otp|one[- ]time (?:pass(?:word|code)|code)|verification code|security code|"
    r"passcode|password|passwd|pin(?: code| number)?|cvv|cvc|card number|"
    r"account number|routing number|iban|swift|bkash pin|nagad pin|login code|2fa|"
    r"auth(?:entication)? code)\b"
    r"|ওটিপি|পাসওয়ার্ড|পাসওয়ার্ড|পিন নম্বর|পিন কোড|ভেরিফিকেশন কোড|গোপন কোড|কার্ড নম্বর",
    re.IGNORECASE,
)
# A 4-8 digit code close to a word like "code" (e.g. "Your code is 482913").
_CODE_NEAR_WORD = re.compile(
    r"(code|কোড|otp|pin|পিন)\D{0,25}\b\d{4,8}\b|\b\d{4,8}\b\D{0,25}(code|কোড|otp|pin|পিন)",
    re.IGNORECASE,
)
# Payment card numbers (13-19 digits, spaces/dashes allowed) that pass the Luhn check.
_CARD = re.compile(r"\b(?:\d[ -]?){13,19}\b")


def _luhn_ok(digits: str) -> bool:
    total = 0
    for i, ch in enumerate(reversed(digits)):
        n = int(ch)
        if i % 2 == 1:
            n *= 2
            if n > 9:
                n -= 9
        total += n
    return total % 10 == 0


def is_sensitive(text: str) -> bool:
    """True if the text looks like it carries a secret: OTP, password, PIN, card…"""
    if not text:
        return False
    if _SENSITIVE_WORDS.search(text) or _CODE_NEAR_WORD.search(text):
        return True
    for match in _CARD.finditer(text):
        digits = re.sub(r"\D", "", match.group())
        if 13 <= len(digits) <= 19 and _luhn_ok(digits):
            return True
    return False


_TAG = re.compile(r"</?\s*(untrusted|incoming_message|field_text|instruction)[^>]*>", re.I)


def quote_untrusted(text: str) -> str:
    """Neutralise anything that could close or forge the data delimiters in a prompt."""
    return _TAG.sub("", text).replace("```", "'''")


_PREAMBLE = re.compile(
    r"^\s*(here(?: is|'s)[^:\n]{0,60}:|sure[,!.]?[^:\n]{0,60}:|output:|result:|"
    r"rewritten text:|translation:|corrected text:|reply:)\s*",
    re.IGNORECASE,
)


def clean_model_text(text: str) -> str:
    """Strip the chatty wrappers small models add around an answer."""
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S).strip()
    text = _TAG.sub("", text).strip()
    text = _PREAMBLE.sub("", text).strip()
    if len(text) >= 2 and text[0] == text[-1] and text[0] in "\"'“”`":
        text = text[1:-1].strip()
    if text.startswith("“") and text.endswith("”"):
        text = text[1:-1].strip()
    return text
