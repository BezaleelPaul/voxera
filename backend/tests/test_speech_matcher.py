"""Unit tests for the accent/slang-tolerant speech matcher (Shazam-style
phonetic fingerprinting over the phrase index)."""

from app.services.speech_matcher import SpeechMatcher


def _intent(text: str, language: str = "auto"):
    return SpeechMatcher.match(text, language)


def test_clean_english_is_matched():
    result = _intent("I need water")
    assert result.confident
    assert result.canonical_key == "need_water"


def test_asr_misspelling_is_normalised():
    for raw in ("I need watar", "i need watur", "I need watter"):
        result = _intent(raw)
        assert result.confident, raw
        assert result.canonical_key == "need_water"
        assert result.normalized_text == "I need water"


def test_hindi_slang_is_normalised():
    result = _intent("bhai please paani dena")
    assert result.confident
    assert result.canonical_key == "need_water"


def test_filler_words_are_ignored():
    result = _intent("paani do yaar")
    assert result.confident
    assert result.canonical_key == "need_water"


def test_tamil_and_kannada_slang():
    assert _intent("thanni venum da").canonical_key == "need_water"
    assert _intent("neeru beku").canonical_key == "need_water"


def test_kannada_hospital_slang():
    result = _intent("aspatre ellide")
    assert result.confident
    assert result.canonical_key == "hospital"


def test_native_script_kannada():
    result = _intent("ನನಗೆ ನೀರು ಬೇಕು")
    assert result.confident
    assert result.canonical_key == "need_water"


def test_native_script_hindi():
    assert _intent("मुझे पानी चाहिए").canonical_key == "need_water"


def test_contractions_normalised():
    result = _intent("I dont understand")
    assert result.confident
    assert result.canonical_key == "do_not_understand"


def test_freeform_sentence_not_hijacked():
    # Extra content must keep it on the neural translation path, not collapse
    # into a single phrasebook intent.
    result = _intent("Hello! I have severe pain and need help")
    assert not result.confident
    result2 = _intent("Please call my family")
    assert not result2.confident


def test_thank_you_variants():
    assert _intent("thank you so much").canonical_key == "thank_you"
    assert _intent("romba nandri").canonical_key == "thank_you"
