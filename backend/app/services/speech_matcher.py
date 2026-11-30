"""
VOXERA accent-tolerant speech matcher.

Whisper gives us a phonetic transcript; this module turns that transcript into
the phrase the speaker *meant*.  It is deliberately inspired by audio
fingerprinting: every known phrase (22-language phrasebook, community dialect
phrases and common Indian slang) gets a phonetic fingerprint, and an incoming
transcript is scored against that index with edit distance + token overlap +
consonant-skeleton similarity.

The result is a high-confidence canonical intent that the translation engine
can render perfectly, even when the microphone heard ``paani do yaar`` instead
of ``I need water``.
"""
from __future__ import annotations

import re
import unicodedata
from dataclasses import dataclass, field
from difflib import SequenceMatcher
from typing import Dict, List, Optional, Tuple

from .indic_lexicon import (
    DIALECT_NORMALIZATION_MAP,
    PAN_INDIAN_PHRASES,
    ROMANIZED_INPUT_MAP,
    ROMAN_TRANSLITERATIONS,
)

# Common Indian-English / Romanized-Indic ways of saying the same intent.
# Keys are normalized lowercase phrases, values are canonical intent keys.
SPEECH_ALIASES: Dict[str, str] = {
    "kya haal hai": "how_are_you",
    "kaise ho": "how_are_you",
    "kaise hain aap": "how_are_you",
    "kemon acho": "how_are_you",
    "hegiddira": "how_are_you",
    "chennagiddira": "how_are_you",
    "ela unnaru": "how_are_you",
    "eppadi irukkinga": "how_are_you",
    "namaskara hegiddira": "how_are_you",
    "paani do": "need_water",
    "paani de do": "need_water",
    "paani dedo": "need_water",
    "mujhe paani do": "need_water",
    "neeru kodu": "need_water",
    "neeru kodi": "need_water",
    "thanni kudu": "need_water",
    "thanni kudunga": "need_water",
    "neellu ivvu": "need_water",
    "vellam tharu": "need_water",
    "doctor ko bulao": "doctor",
    "daktar ko bulao": "doctor",
    "doctor ku kare": "doctor",
    "doctor a koopdu": "doctor",
    "doctor ni pilavandi": "doctor",
    "hospital kahan hai": "hospital",
    "aspatre ellide": "hospital",
    "aaspatri ekkada": "hospital",
    "hospital enga irukku": "hospital",
    "madad karo": "need_help",
    "help karo": "need_help",
    "sahaya maadi": "need_help",
    "udhavi pannunga": "need_help",
    "sahayam cheyandi": "need_help",
    "kitna paisa": "how_much",
    "kitna hua": "how_much",
    "eshtu aaytu": "how_much",
    "evlo aachu": "how_much",
    "entha price": "how_much",
    "upi chalega": "upi_payment",
    "gpay chalega": "upi_payment",
    "phonepe chalega": "upi_payment",
    "paytm chalega": "upi_payment",
    "samajh nahi aaya": "do_not_understand",
    "arthu agilla": "do_not_understand",
    "puriyala": "do_not_understand",
    "artham kaledu": "do_not_understand",
    "dhanyavaad": "thank_you",
    "dhanyavadagalu": "thank_you",
    "bahut dhanyavaad": "thank_you",
    "romba nandri": "thank_you",
    "chala thanks": "thank_you",
    # Extra real-world pronunciations / ASR spellings.
    "paani dena": "need_water",
    "pani dena": "need_water",
    "paani chahiye": "need_water",
    "pani chahiye": "need_water",
    "paani kavali": "need_water",
    "neeru kodu": "need_water",
    "neeru beku": "need_water",
    "neeru bekku": "need_water",
    "thanni venum": "need_water",
    "thanni venu": "need_water",
    "thanni kudu": "need_water",
    "neellu kavali": "need_water",
    "neellu ivvu": "need_water",
    "vellam venam": "need_water",
    "bachao": "need_help",
    "bachaao": "need_help",
    "kaapadu": "need_help",
    "kaapadandi": "need_help",
    "sahayam kavali": "need_help",
    "udhavi venum": "need_help",
    "dard hai": "pain",
    "novu ide": "pain",
    "vali irukku": "pain",
    "noppi undi": "pain",
    "vedana undu": "pain",
    "toilet kahan hai": "washroom",
    "washroom kahan hai": "washroom",
    "shauchalay kahan hai": "washroom",
    "toilet ellide": "washroom",
    "toilet enga irukku": "washroom",
    "kitna paisa lagega": "how_much",
    "eshtu aagutte": "how_much",
    "evlo aagum": "how_much",
    "entha rate": "how_much",
    "train station kahan hai": "train_station",
    "bus stand kahan hai": "bus_station",
    "police ko bulao": "police",
    "police kare": "police",
    "police ku koopdu": "police",
    "medicine chahiye": "medicine",
    "dawai chahiye": "medicine",
    "oushadha beku": "medicine",
    "marundhu venum": "medicine",
    "mandu kavali": "medicine",
    "khana chahiye": "need_food",
    "oota beku": "need_food",
    "saapadu venum": "need_food",
    "annam kavali": "need_food",
    "dheere bolo": "speak_slowly",
    "slowly bolo": "speak_slowly",
    "nidhana maadi": "speak_slowly",
    "melisa pesunga": "speak_slowly",
    "haan": "yes",
    "han": "yes",
    "ha": "yes",
    "ila": "no",
    "nahi": "no",
    "illai": "no",
    "kadhu": "no",
}

# ASR spelling / pronunciation corrections applied before matching.
_ASR_CORRECTIONS: List[Tuple[str, str]] = [
    (r"\bpaining\b", "pain"),
    (r"\bpaining me\b", "pain"),
    (r"\bhaving pain\b", "pain"),
    (r"\bnot feeling well\b", "i am not well"),
    (r"\bfeeling sick\b", "i am not well"),
    (r"\bwant to drink water\b", "need water"),
    (r"\bneed to drink water\b", "need water"),
    (r"\bwater please\b", "need water"),
    (r"\bpaani\b", "paani"),
    (r"\bthanni\b", "thanni"),
    (r"\bneeru\b", "neeru"),
    (r"\bneellu\b", "neellu"),
    (r"\bdaktar\b", "doctor"),
    (r"\bdoc\b", "doctor"),
    (r"\bhospital',? kahan\b", "hospital kahan hai"),
    (r"\bambulance bulao\b", "call an ambulance"),
    (r"\bdon'?t\b", "do not"),
    (r"\bcan'?t\b", "cannot"),
    (r"\bwon'?t\b", "will not"),
    (r"\bi'?m\b", "i am"),
    (r"\bim\b", "i am"),
    (r"\bu\b", "you"),
    (r"\bur\b", "your"),
    (r"\bpls\b", "please"),
    (r"\bplz\b", "please"),
    (r"\bwanna\b", "want to"),
    (r"\bgonna\b", "going to"),
    (r"\bgotta\b", "got to"),
    (r"\bwatur\b", "water"),
    (r"\bwatar\b", "water"),
    (r"\bwatter\b", "water"),
    (r"\bpani\b", "paani"),
    (r"\bneer\b", "neeru"),
    (r"\bthani\b", "thanni"),
    (r"\bnellu\b", "neellu"),
]

_STRIP_WORDS = {
    "a", "an", "the", "bhai", "yaar", "bro", "machan", "guru", "dost", "sir",
    "madam", "ji", "please", "pls", "plz", "kindly", "just", "only", "na",
    "da", "re", "lo", "le", "ya", "haan", "haanji", "ok", "okay", "so",
    "very", "really", "much", "too", "now", "then", "um", "uh", "like",
}

_VOWELS = set("aeiouy")


def _strip_accents(text: str) -> str:
    normalized = unicodedata.normalize("NFKD", text)
    return "".join(ch for ch in normalized if not unicodedata.combining(ch))


def _tokens(text: str) -> List[str]:
    cleaned = _strip_accents(text.lower())
    cleaned = re.sub(r"[^\w\s\u0900-\u0DFF\u0600-\u06FF]", " ", cleaned)
    return [tok for tok in cleaned.split() if tok]


def _meaningful_tokens(text: str) -> List[str]:
    return [tok for tok in _tokens(text) if tok not in _STRIP_WORDS]


def _consonant_skeleton(token: str) -> str:
    if not token:
        return token
    skeleton = "".join(ch for ch in token if ch not in _VOWELS)
    return skeleton or token


def _ascii_phonetic(token: str) -> str:
    value = token
    replacements = [
        ("ph", "f"), ("gh", "g"), ("kh", "k"), ("bh", "b"), ("dh", "d"),
        ("th", "t"), ("ch", "c"), ("sh", "s"), ("zh", "l"), ("ck", "k"),
        ("qu", "k"), ("x", "ks"), ("w", "v"), ("z", "j"),
    ]
    for src, dst in replacements:
        value = value.replace(src, dst)
    value = re.sub(r"(.)\1+", r"\1", value)
    value = re.sub(r"[^a-z0-9]", "", value)
    return _consonant_skeleton(value) if value else token


def phonetic_key(text: str) -> str:
    """Language-neutral Romanized phonetic fingerprint."""
    words = []
    for token in _meaningful_tokens(text):
        words.append(_ascii_phonetic(token) if token.isascii() else token)
    return " ".join(words)


def _word_similarity(a: str, b: str) -> float:
    """Pronunciation tolerance for one word, e.g. watar ~ water, neeru ~ niru."""
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    ratio = SequenceMatcher(None, a, b).ratio()
    skeleton_equal = _ascii_phonetic(a) == _ascii_phonetic(b) if (
        a.isascii() and b.isascii()
    ) else False
    if skeleton_equal and min(len(a), len(b)) >= 3:
        return max(ratio, 0.92)
    if min(len(a), len(b)) >= 4 and (a in b or b in a):
        return max(ratio, 0.88)
    return ratio


def _token_coverage(
    query_tokens: List[str], candidate_tokens: List[str]
) -> Tuple[float, float]:
    """Return (forward, reverse) token coverage under fuzzy word matching."""
    if not query_tokens or not candidate_tokens:
        return 0.0, 0.0
    used: set[int] = set()
    matched_query = 0
    for query_token in query_tokens:
        best_score = 0.0
        best_index = -1
        for index, candidate_token in enumerate(candidate_tokens):
            if index in used:
                continue
            score = _word_similarity(query_token, candidate_token)
            if score > best_score:
                best_score = score
                best_index = index
        if best_score >= 0.82 and best_index >= 0:
            matched_query += 1
            used.add(best_index)
    forward = matched_query / len(query_tokens)
    reverse = len(used) / len(candidate_tokens)
    return forward, reverse


def _fuzzy_score(query: str, candidate: str) -> float:
    query_tokens = _meaningful_tokens(query)
    candidate_tokens = _meaningful_tokens(candidate)
    if not query_tokens or not candidate_tokens:
        return 0.0
    forward, reverse = _token_coverage(query_tokens, candidate_tokens)
    ratio = SequenceMatcher(
        None, " ".join(query_tokens), " ".join(candidate_tokens)
    ).ratio()
    phonetic = SequenceMatcher(
        None, phonetic_key(query), phonetic_key(candidate)
    ).ratio()
    exact = 1.0 if query_tokens == candidate_tokens else 0.0
    return (
        0.60 * forward
        + 0.16 * reverse
        + 0.12 * ratio
        + 0.07 * phonetic
        + 0.05 * exact
    )


def _script_language(text: str) -> str:
    for ch in text:
        cp = ord(ch)
        if 0x0C80 <= cp <= 0x0CFF:
            return "kn"
        if 0x0900 <= cp <= 0x097F:
            return "hi"
        if 0x0B80 <= cp <= 0x0BFF:
            return "ta"
        if 0x0C00 <= cp <= 0x0C7F:
            return "te"
        if 0x0D00 <= cp <= 0x0D7F:
            return "ml"
        if 0x0980 <= cp <= 0x09FF:
            return "bn"
        if 0x0A80 <= cp <= 0x0AFF:
            return "gu"
        if 0x0A00 <= cp <= 0x0A7F:
            return "pa"
        if 0x0B00 <= cp <= 0x0B7F:
            return "or"
        if 0x0600 <= cp <= 0x06FF:
            return "ur"
    return "en"


@dataclass
class PhraseMatch:
    phrase: str
    normalized_text: str
    canonical_key: Optional[str]
    language: str
    score: float
    coverage: float = 1.0


@dataclass
class MatchResult:
    original_text: str
    normalized_text: str
    canonical_key: Optional[str] = None
    score: float = 0.0
    matched_phrase: Optional[str] = None
    matches: List[PhraseMatch] = field(default_factory=list)

    @property
    def confident(self) -> bool:
        return self.score >= 0.74 and self.canonical_key is not None


class SpeechMatcher:
    """Builds the phonetic phrase index once per process."""

    _index: Optional[List[PhraseMatch]] = None
    _alias_index: Optional[List[PhraseMatch]] = None

    @classmethod
    def _build_index(cls) -> None:
        if cls._index is not None:
            return
        index: List[PhraseMatch] = []
        for language, table in PAN_INDIAN_PHRASES.items():
            translit = ROMAN_TRANSLITERATIONS.get(language, {})
            for key, native in table.items():
                index.append(
                    PhraseMatch(
                        phrase=native,
                        normalized_text=native,
                        canonical_key=key,
                        language=language,
                        score=1.0,
                    )
                )
                roman = translit.get(key)
                if roman:
                    index.append(
                        PhraseMatch(
                            phrase=roman,
                            normalized_text=native,
                            canonical_key=key,
                            language=language,
                            score=1.0,
                        )
                    )
        for dialect_text, key in DIALECT_NORMALIZATION_MAP.items():
            table = PAN_INDIAN_PHRASES.get("kn", {})
            # Dialect map is mostly Kannada/Hindi/Tamil/Telugu; resolve the
            # standard phrase by trying each language table.
            standard = next(
                (
                    lang_table.get(key, dialect_text)
                    for lang_table in PAN_INDIAN_PHRASES.values()
                    if key in lang_table
                ),
                dialect_text,
            )
            index.append(
                PhraseMatch(
                    phrase=dialect_text,
                    normalized_text=standard,
                    canonical_key=key,
                    language="auto",
                    score=1.0,
                )
            )
        aliases: List[PhraseMatch] = []
        en_table = PAN_INDIAN_PHRASES["en"]
        for phrase, key in {**ROMANIZED_INPUT_MAP, **SPEECH_ALIASES}.items():
            aliases.append(
                PhraseMatch(
                    phrase=phrase,
                    normalized_text=en_table.get(key, phrase),
                    canonical_key=key,
                    language="en",
                    score=1.0,
                )
            )
        cls._index = index
        cls._alias_index = aliases

    @classmethod
    def match(cls, text: str, language: str = "auto", limit: int = 4) -> MatchResult:
        cls._build_index()
        original = " ".join(text.strip().split())
        if not original:
            return MatchResult(original_text="", normalized_text="")

        corrected = original
        for pattern, replacement in _ASR_CORRECTIONS:
            corrected = re.sub(pattern, replacement, corrected, flags=re.IGNORECASE)
        corrected = re.sub(r"\s+", " ", corrected).strip()

        query_native = corrected.lower().strip()
        query_is_native = not query_native.isascii()
        scored: List[PhraseMatch] = []

        for entry in (cls._alias_index or []) + (cls._index or []):
            if language not in {"auto", "en"} and entry.language not in {
                language,
                "auto",
                "en",
            }:
                continue
            candidate = entry.phrase
            candidate_is_native = not candidate.isascii()
            if query_is_native != candidate_is_native:
                continue
            if candidate_is_native:
                score = SequenceMatcher(
                    None, query_native, candidate.lower()
                ).ratio()
                if query_native == candidate.strip().lower():
                    score = 1.0
                coverage = 1.0 if score >= 0.8 else 0.0
            else:
                score = _fuzzy_score(corrected, candidate)
                query_tokens = _meaningful_tokens(corrected)
                candidate_tokens = _meaningful_tokens(candidate)
                coverage, _ = _token_coverage(query_tokens, candidate_tokens)
            if score <= 0.45:
                continue
            scored.append(
                PhraseMatch(
                    phrase=entry.phrase,
                    normalized_text=entry.normalized_text,
                    canonical_key=entry.canonical_key,
                    language=entry.language,
                    score=round(score, 4),
                    coverage=round(coverage, 4),
                )
            )

        scored.sort(key=lambda item: item.score, reverse=True)
        # De-duplicate by canonical key + normalized text.
        unique: List[PhraseMatch] = []
        seen = set()
        for item in scored:
            marker = (item.canonical_key, item.normalized_text)
            if marker in seen:
                continue
            seen.add(marker)
            unique.append(item)
            if len(unique) >= limit:
                break

        best = unique[0] if unique else None
        # Native-script text already carrying an exact phrase should win.
        exact = next(
            (item for item in unique if item.phrase.strip().lower() == query_native),
            None,
        )
        if exact:
            best = exact

        if best and best.canonical_key and best.score >= 0.72 and best.coverage >= 0.62:
            ambiguous = any(
                item.canonical_key
                and item.canonical_key != best.canonical_key
                and abs(item.score - best.score) < 0.035
                for item in unique[1:]
            )
            if not ambiguous:
                return MatchResult(
                    original_text=original,
                    normalized_text=best.normalized_text,
                    canonical_key=best.canonical_key,
                    score=best.score,
                    matched_phrase=best.phrase,
                    matches=unique,
                )
        return MatchResult(
            original_text=original,
            normalized_text=corrected,
            score=best.score if best else 0.0,
            matched_phrase=best.phrase if best else None,
            matches=unique,
        )
