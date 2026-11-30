"""Coverage guard for the 22 Scheduled Indian languages.

These tests are deterministic and fully offline: they exercise the local
phrasebook, intent matcher and compositional tiers only. Network providers
(Google / MyMemory) and the optional LLM bridge are disabled so the suite
never depends on the internet or on a paid key.

The companion live check is ``tools/translation_smoke_test.py``.
"""

import pytest

from app.services import web_translate
from app.services.translation import TranslationService

# All 22 languages from the Eighth Schedule of the Indian Constitution.
ALL_LANGUAGES = [
    "kn", "hi", "mr", "ne", "sa", "kok", "mai", "doi", "brx", "ta",
    "te", "ml", "bn", "as", "gu", "pa", "or", "ur", "sd", "ks",
    "sat", "mni",
]

# Scripts a language may legitimately use for its output.
SCRIPT_RANGES = {
    "kn": [(0x0C80, 0x0CFF)],
    "hi": [(0x0900, 0x097F)],
    "mr": [(0x0900, 0x097F)],
    "ne": [(0x0900, 0x097F)],
    "sa": [(0x0900, 0x097F)],
    "kok": [(0x0900, 0x097F)],
    "mai": [(0x0900, 0x097F)],
    "doi": [(0x0900, 0x097F)],
    "brx": [(0x0900, 0x097F)],
    "ta": [(0x0B80, 0x0BFF)],
    "te": [(0x0C00, 0x0C7F)],
    "ml": [(0x0D00, 0x0D7F)],
    "bn": [(0x0980, 0x09FF)],
    "as": [(0x0980, 0x09FF)],
    "gu": [(0x0A80, 0x0AFF)],
    "pa": [(0x0A00, 0x0A7F)],
    "or": [(0x0B00, 0x0B7F)],
    "ur": [(0x0600, 0x06FF)],
    "sd": [(0x0600, 0x06FF)],
    "ks": [(0x0600, 0x06FF), (0x0900, 0x097F)],
    "sat": [(0x1C50, 0x1C7F), (0x0900, 0x097F)],
    "mni": [(0xABC0, 0xABFF), (0x0980, 0x09FF), (0x0900, 0x097F)],
}


def _in_target_script(text: str, language: str) -> bool:
    for char in text or "":
        for low, high in SCRIPT_RANGES[language]:
            if low <= ord(char) <= high:
                return True
    return False


@pytest.fixture(autouse=True)
def _offline(monkeypatch):
    """Force the deterministic, offline tiers for every test in this module."""
    monkeypatch.setenv("VOXERA_ENABLE_WEB_TRANSLATE", "0")
    monkeypatch.setenv("VOXERA_ENABLE_LLM", "0")


@pytest.mark.parametrize("language", ALL_LANGUAGES)
def test_need_water_is_covered_in_every_language(language):
    result = TranslationService.translate("I need water", "en", language)
    output = result.translated_text.strip()

    assert output, f"{language}: empty translation"
    assert output.lower() != "i need water", f"{language}: echoed the English input"
    assert _in_target_script(output, language), (
        f"{language}: {output!r} is not in the expected script"
    )
    assert result.confidence >= 0.8, f"{language}: low confidence {result.confidence}"


@pytest.mark.parametrize(
    "text,source",
    [
        ("mujhe paani chahiye", "hi"),
        ("nanage neeru beku", "kn"),
        ("thanni venum da", "ta"),
    ],
)
def test_romanized_input_resolves_to_english(text, source):
    result = TranslationService.translate(text, source, "en")
    assert "water" in result.translated_text.lower(), result.translated_text


def test_free_form_reports_honest_offline_when_web_is_disabled():
    text = "The museum opens at ten on Tuesday."
    result = TranslationService.translate(text, "en", "hi")
    assert result.translation_tier == "offline_original"
    assert result.translated_text == text
    assert result.confidence < 0.5


def test_manipuri_uses_google_mtei_code():
    assert web_translate.GOOGLE_CODE["mni"] == "mni-Mtei"
    assert "mni" not in web_translate.GOOGLE_UNSUPPORTED


def test_only_kashmiri_and_bodo_are_google_unsupported():
    assert web_translate.GOOGLE_UNSUPPORTED == {"ks", "brx"}
