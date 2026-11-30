"""
VOXERA Translation, Dialect Normalization & Cross-Script Bridge Service
Supports all 22 Scheduled Indian Languages + English, Romanized Indic inputs,
learned community dialects, compositional multi-clause fallback, and optional
local LLM translation (e.g., OmniRoute) with graceful offline fallback.
"""
import json
import os
import re
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from typing import Dict, List, Optional, Tuple
from ..models.schemas import TranslationResponse
from .indic_lexicon import (
    AAC_KEYWORDS,
    DIALECT_NORMALIZATION_MAP,
    PAN_INDIAN_PHRASES,
    REVERSE_DIALECT_ADAPTATIONS,
    ROMANIZED_INPUT_MAP,
    ROMAN_TRANSLITERATIONS,
)
from . import web_translate
from .speech_matcher import MatchResult, SpeechMatcher

_LANG_NAMES: Dict[str, str] = {
    "en": "English",
    "kn": "Kannada",
    "hi": "Hindi",
    "ta": "Tamil",
    "te": "Telugu",
    "ml": "Malayalam",
    "mr": "Marathi",
    "bn": "Bengali",
    "gu": "Gujarati",
    "pa": "Punjabi",
    "or": "Odia",
    "as": "Assamese",
    "ur": "Urdu",
    "kok": "Konkani",
    "mai": "Maithili",
    "ne": "Nepali",
    "sa": "Sanskrit",
    "doi": "Dogri",
    "ks": "Kashmiri",
    "sd": "Sindhi",
    "sat": "Santali",
    "brx": "Bodo",
    "mni": "Manipuri",
}

# Clause/keyword intent triggers for compositional fallback
_INTENT_TRIGGERS: List[Tuple[str, List[str]]] = [
    ("hello", ["hello", "hi ", "namaste", "namaskara", "vanakkam", "ನಮಸ್ಕಾರ", "नमस्ते", "வணக்கம்", "నమస్కారం"]),
    ("thank_you", ["thank", "dhanyavaad", "dhanyavadagalu", "nandri", "shukriya", "ಧನ್ಯವಾದ", "धन्यवाद", "நன்றி", "ధన్యవాదాలు"]),
    ("need_water", ["need water", "want water", "paani chahiye", "paani dena", "water beku", "neeru beku", "thanni venum", "ನೀರು ಬೇಕ", "पानी चाहिए", "தண்ணீர் வேண்டும்", "నీళ్లు కావాలి"]),
    ("water", ["water", "paani", "neeru", "thanni", "ನೀರು", "पानी", "தண்ணீர்", "నీళ్లు", "വെള്ളം", "জল"]),
    ("need_food", ["need food", "hungry", "khana chahiye", "oota beku", "ಊಟ ಬೇಕ", "खाना चाहिए", "உணவு வேண்டும்"]),
    ("need_help", ["need help", "help me", "madad", "sahaya", "udhavi", "ಸಹಾಯ ಬೇಕ", "ಮದದ", "मदद", "உதவி தேவை", "సహాయం కావాలి"]),
    ("pain", ["pain", "hurts", "dard", "nov", "ನೋವ", "दर्द", "வலி", "నొప్పి", "വേദന"]),
    ("hospital", ["hospital", "aspatre", "aspataal", "ಆಸ್ಪತ್ರೆ", "अस्पताल", "மருத்துவமனை", "ఆసుపత్రి"]),
    ("doctor", ["doctor", "vaidya", "ವೈದ್ಯ", "डॉक्टर", "மருத்துவர்"]),
    ("medicine", ["medicine", "dawai", "aushadha", "ಔಷಧ", "दवाई", "மருந்து"]),
    ("emergency", ["emergency", "urgent", "ತುರ್ತು", "आपातकालीन", "அவசரநிலை"]),
    ("ambulance", ["ambulance", "ಆಂಬ್ಯುಲೆನ್ಸ್", "एम्बुलेंस"]),
    ("police", ["police", "ಪೊಲೀಸ್", "पुलिस"]),
    ("upi_payment", ["upi", "gpay", "phonepe", "paytm", "ಯುಪಿಐ", "यूपीआई"]),
    ("yes", ["yes", "haan", "haudu", "ಹೌದು", "हाँ", "ஆம்", "అవును"]),
    ("no", ["no ", "nahin", "illa", "ಇಲ್ಲ", "नहीं", "இல்லை", "కాదు"]),
]

# Words that carry no meaning once an intent trigger has matched.  Used to
# decide whether a short code-switched phrase ("bhai please paani dena") should
# use the fast compositional tier or the higher-quality neural tier.
_FILLER_WORDS = {
    "a", "an", "and", "bhai", "behen", "bro", "dost", "friend", "garu", "ji",
    "karo", "kar", "kari", "kori", "dena", "do", "de", "dijiye", "please",
    "pls", "plz", "sir", "madam", "the", "to", "me", "my", "i", "am", "is",
    "some", "little", "kindly", "just", "only", "also", "for", "of", "now",
    "have", "has", "severe", "really", "very", "much", "bad", "call", "get",
    "give", "bring", "want", "need", "in", "an", "on", "at", "with", "from",
    "by", "here", "there", "this", "that", "please",
}

_INDIC_RANGES = (
    (0x0900, 0x097F), (0x0980, 0x09FF), (0x0A00, 0x0A7F), (0x0A80, 0x0AFF),
    (0x0B00, 0x0B7F), (0x0B80, 0x0BFF), (0x0C00, 0x0C7F), (0x0C80, 0x0CFF),
    (0x0D00, 0x0D7F), (0x0600, 0x06FF),
)


def _contains_indic_script(text: str) -> bool:
    for ch in text:
        cp = ord(ch)
        if any(lo <= cp <= hi for lo, hi in _INDIC_RANGES):
            return True
    return False


def _is_ascii(text: str) -> bool:
    return all(ord(ch) < 128 for ch in text)


def _should_compose(text: str, matched_keys: List[str]) -> bool:
    """Use the fast intent composer only when it can faithfully cover the text.

    Full native-script sentences always go to the neural tier because word
    order and grammar matter there; short English/Code-switched inputs keep the
    deterministic community phrasebook path.
    """
    if not matched_keys:
        return False
    if _contains_indic_script(text):
        return False
    remainder = f" {text.lower()} "
    for key in matched_keys:
        for trigger_key, triggers in _INTENT_TRIGGERS:
            if trigger_key != key:
                continue
            for trigger in triggers:
                remainder = remainder.replace(trigger, " ")
    leftover = re.findall(r"[a-z']+", remainder)
    return all(word in _FILLER_WORDS for word in leftover)



class TranslationService:
    # Runtime learned dialect mappings: normalized_dialect_text -> dict
    _learned_dialects: Dict[str, dict] = {}
    _loaded_from_db: bool = False

    @classmethod
    def _ensure_learned_loaded(cls) -> None:
        if cls._loaded_from_db:
            return
        try:
            from ..db.storage import VoxeraStorage
            storage = VoxeraStorage()
            cls._learned_dialects.update(storage.get_learned_dialects())
        except Exception:
            pass
        cls._loaded_from_db = True

    @classmethod
    def register_learned_dialect(
        cls,
        dialect_text: str,
        standard_text: str,
        canonical_key: Optional[str],
        base_language: str,
        dialect_name: str,
    ) -> None:
        norm = cls._norm_text(dialect_text)
        cls._learned_dialects[norm] = {
            "dialect_text_norm": norm,
            "dialect_text": dialect_text.strip(),
            "standard_text": standard_text.strip(),
            "canonical_key": canonical_key,
            "base_language": base_language,
            "dialect_name": dialect_name,
        }

    @staticmethod
    def _norm_text(text: str) -> str:
        cleaned = re.sub(r"[?!.,।]+", "", text.strip().lower())
        return " ".join(cleaned.split())

    @classmethod
    def detect_language(cls, text: str) -> str:
        """Auto-detect Indian script or Romanized Indic / English language."""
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

        norm = cls._norm_text(text)
        if any(k in norm for k in ("beku", "illa", "haudu", "namaskara", "neeru", "oota", "hegiddira", "maadakattiri")):
            return "kn"
        if any(k in norm for k in ("chahiye", "madad", "paani", "khana", "namaste", "dhanyavaad", "shukriya", "kya", "kaise")):
            return "hi"
        if any(k in norm for k in ("vanakkam", "nandri", "thanni", "venum", "eppadi")):
            return "ta"
        if any(k in norm for k in ("namaskaram", "neellu", "kaavali", "ela unnaru")):
            return "te"
        return "en"

    @classmethod
    def resolve_canonical_key(cls, text: str, source_lang: str = "en") -> Optional[str]:
        cleaned = text.strip()
        lower = cleaned.lower()
        norm = cls._norm_text(cleaned)

        # 1. Learned dialect map
        cls._ensure_learned_loaded()
        if norm in cls._learned_dialects:
            entry = cls._learned_dialects[norm]
            if entry.get("canonical_key"):
                return entry["canonical_key"]

        # 2. Static dialect normalizer (exact + punctuation-stripped)
        if cleaned in DIALECT_NORMALIZATION_MAP:
            return DIALECT_NORMALIZATION_MAP[cleaned]
        for k, v in DIALECT_NORMALIZATION_MAP.items():
            if cls._norm_text(k) == norm:
                return v

        # 3. Romanized Indic input
        if norm in ROMANIZED_INPUT_MAP:
            return ROMANIZED_INPUT_MAP[norm]

        # 4. Source language table
        src_table = PAN_INDIAN_PHRASES.get(source_lang, {})
        for key, val in src_table.items():
            if val.lower() == lower or cls._norm_text(val) == norm:
                return key

        # 5. Cross-language lookup (handles Romanized/English or mismatched source_lang)
        for lang_table in PAN_INDIAN_PHRASES.values():
            for key, val in lang_table.items():
                if val.lower() == lower or cls._norm_text(val) == norm:
                    return key

        return None

    @classmethod
    def normalize_dialect(
        cls, text: str, language: str = "kn", dialect: Optional[str] = None
    ) -> dict:
        cls._ensure_learned_loaded()
        norm = cls._norm_text(text)

        if norm in cls._learned_dialects:
            entry = cls._learned_dialects[norm]
            return {
                "original_text": text,
                "normalized_text": entry["standard_text"],
                "canonical_key": entry.get("canonical_key"),
                "applied": True,
                "source": "community_learned",
            }

        canonical_key = cls.resolve_canonical_key(text, language)
        if canonical_key:
            std = PAN_INDIAN_PHRASES.get(language, PAN_INDIAN_PHRASES["en"]).get(
                canonical_key, text
            )
            return {
                "original_text": text,
                "normalized_text": std,
                "canonical_key": canonical_key,
                "applied": std != text.strip(),
                "source": "indic_normalizer",
            }

        return {
            "original_text": text,
            "normalized_text": text,
            "canonical_key": None,
            "applied": False,
            "source": "passthrough",
        }

    @classmethod
    def _adapt_to_dialect(
        cls, canonical_key: str, target_dialect: Optional[str]
    ) -> Optional[str]:
        if not target_dialect:
            return None
        td_lower = target_dialect.lower()
        for dialect_prefix, mapping in REVERSE_DIALECT_ADAPTATIONS.items():
            if dialect_prefix in td_lower and canonical_key in mapping:
                return mapping[canonical_key]
        return None

    @classmethod
    def _compose_from_intents(
        cls, text: str, target_lang: str
    ) -> Tuple[Optional[str], List[str]]:
        lower = f" {text.lower()} "
        matched_keys: List[str] = []
        for key, triggers in _INTENT_TRIGGERS:
            if any(t in lower or t in text for t in triggers):
                # Avoid redundant 'water' if 'need_water' already matched
                if key == "water" and "need_water" in matched_keys:
                    continue
                matched_keys.append(key)

        if not matched_keys:
            return None, []

        target_table = PAN_INDIAN_PHRASES.get(target_lang, PAN_INDIAN_PHRASES["en"])
        parts = [target_table.get(k, PAN_INDIAN_PHRASES["en"].get(k, k)) for k in matched_keys]
        return " ".join(parts), matched_keys

    @classmethod
    def get_llm_status(cls) -> Dict:
        enabled = os.environ.get("VOXERA_ENABLE_LLM", "0") == "1"
        llm_url = os.environ.get(
            "VOXERA_LLM_URL", "http://127.0.0.1:11434/v1/chat/completions"
        )
        model = os.environ.get("VOXERA_LLM_MODEL", "voxera-indic:custom")
        fallback_model = os.environ.get("VOXERA_LLM_FALLBACK_MODEL", "thinkingpods:custom")
        timeout = float(os.environ.get("VOXERA_LLM_TIMEOUT", "12.0"))
        reachable = False
        available_models: List[str] = []
        if enabled:
            try:
                base_url = llm_url.split("/v1/")[0]
                req = urllib.request.Request(f"{base_url}/api/tags", method="GET")
                with urllib.request.urlopen(req, timeout=1.5) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                    available_models = [m.get("name", "") for m in data.get("models", [])]
                    reachable = True
            except Exception:
                reachable = False
        return {
            "enabled": enabled,
            "reachable": reachable,
            "llm_url": llm_url,
            "primary_model": model,
            "fallback_model": fallback_model,
            "timeout_seconds": timeout,
            "available_models": available_models,
            "web_translate_enabled": os.environ.get(
                "VOXERA_ENABLE_WEB_TRANSLATE", "1"
            ) == "1",
        }

    @staticmethod
    def _call_llm_endpoint(
        llm_url: str,
        model: str,
        text: str,
        source_lang: str,
        target_lang: str,
        target_dialect: Optional[str] = None,
        timeout: float = 12.0,
    ) -> Optional[str]:
        src_name = _LANG_NAMES.get(source_lang, source_lang)
        tgt_name = _LANG_NAMES.get(target_lang, target_lang)
        dialect_clause = (
            f" in the '{target_dialect}' regional dialect"
            if target_dialect and target_dialect.lower() != "standard"
            else ""
        )
        payload = {
            "model": model,
            "messages": [
                {
                    "role": "system",
                    "content": (
                        f"You are a professional {src_name} to {tgt_name} translator for India. "
                        f"Translate the user's message naturally into {tgt_name}{dialect_clause}, "
                        "using the standard native script. Preserve names, numbers, and intent. "
                        "Do not explain, transliterate, or add notes. "
                        "Return only the translated sentence."
                    ),
                },
                {"role": "user", "content": text},
            ],
            "temperature": 0.0,
            "max_tokens": 220,
        }
        headers = {"Content-Type": "application/json"}
        api_key = os.environ.get("VOXERA_LLM_API_KEY", "").strip()
        if api_key:
            headers["Authorization"] = f"Bearer {api_key}"
        req = urllib.request.Request(
            llm_url,
            data=json.dumps(payload).encode("utf-8"),
            headers=headers,
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            content = data["choices"][0]["message"]["content"].strip()
            return content.strip('"\'') or None

    @classmethod
    def _try_llm_translate(
        cls,
        text: str,
        source_lang: str,
        target_lang: str,
        target_dialect: Optional[str] = None,
    ) -> Optional[str]:
        if os.environ.get("VOXERA_ENABLE_LLM", "0") != "1":
            return None
        llm_url = os.environ.get(
            "VOXERA_LLM_URL", "http://127.0.0.1:11434/v1/chat/completions"
        )
        primary_model = os.environ.get("VOXERA_LLM_MODEL", "voxera-indic:custom")
        fallback_model = os.environ.get("VOXERA_LLM_FALLBACK_MODEL", "thinkingpods:custom")
        timeout = float(os.environ.get("VOXERA_LLM_TIMEOUT", "12.0"))

        models_to_try = [primary_model]
        if fallback_model and fallback_model != primary_model:
            models_to_try.append(fallback_model)

        for model in models_to_try:
            try:
                result = cls._call_llm_endpoint(
                    llm_url=llm_url,
                    model=model,
                    text=text,
                    source_lang=source_lang,
                    target_lang=target_lang,
                    target_dialect=target_dialect,
                    timeout=timeout,
                )
                if result:
                    return result
            except Exception:
                continue
        return None

    # ------------------------------------------------------------------
    # Online neural bridge
    # ------------------------------------------------------------------
    @classmethod
    def _online_translate(
        cls,
        text: str,
        source_lang: str,
        target_lang: str,
    ) -> Optional[dict]:
        """Return {text, transliteration, detected_language, provider} or None."""
        if os.environ.get("VOXERA_ENABLE_WEB_TRANSLATE", "1") != "1":
            return None
        timeout = float(os.environ.get("VOXERA_WEB_TIMEOUT", "6.0"))

        # Free-form ASCII input may be English *or* Romanized Indic.  Let the
        # provider detect it so "mujhe bazaar jana hai" is not treated as English.
        provider_source = (
            "auto"
            if source_lang in {"auto", ""} or (_is_ascii(text) and source_lang == "en")
            else source_lang
        )
        result = web_translate.translate_google(
            text, provider_source, target_lang, timeout=timeout
        )
        if not result:
            if source_lang not in {"auto", ""}:
                result = web_translate.translate_mymemory(
                    text, source_lang, target_lang, timeout=timeout
                )
            return result

        detected = (result.get("detected_language") or "").lower()
        output = result.get("text", "")
        # Romanized Kannada/Telugu is often returned as-is.  Convert it to the
        # native script first, then translate again.
        if (
            detected
            and detected not in {"en", ""}
            and detected not in web_translate.GOOGLE_UNSUPPORTED
            and _is_ascii(text)
            and _is_ascii(output)
        ):
            native = web_translate.transliterate_romanized(text, detected, timeout=timeout)
            if native:
                retry = web_translate.translate_google(
                    native, detected, target_lang, timeout=timeout
                )
                if retry:
                    retry["detected_language"] = detected
                    retry["source_native_text"] = native
                    return retry
        return result

    @staticmethod
    def _clean_llm_output(
        output: Optional[str], source_text: str, target_lang: str
    ) -> Optional[str]:
        if not output:
            return None
        cleaned = output.strip().strip('"\'`').strip()
        cleaned = re.sub(
            r"^(translation|translated text|output|answer)\s*[:\-]\s*",
            "",
            cleaned,
            flags=re.IGNORECASE,
        )
        cleaned = cleaned.split("\n")[0].strip().strip('"\'`').strip()
        if not cleaned:
            return None
        if TranslationService._norm_text(cleaned) == TranslationService._norm_text(
            source_text
        ):
            return None
        if target_lang != "en":
            letters = [c for c in cleaned if c.isalpha()]
            if letters:
                latin_ratio = sum(1 for c in letters if ord(c) < 128) / len(letters)
                if latin_ratio > 0.55:
                    return None
        return cleaned

    # ------------------------------------------------------------------
    # Public translation API
    # ------------------------------------------------------------------
    @classmethod
    def translate(
        cls,
        text: str,
        source_lang: str,
        target_lang: str,
        target_dialect: Optional[str] = None,
        _match: Optional[MatchResult] = None,
    ) -> TranslationResponse:
        cleaned = text.strip()
        auto_source = not source_lang or source_lang.lower() == "auto"
        if auto_source:
            source_lang = cls.detect_language(cleaned) if cleaned else "en"
        if not cleaned:
            return TranslationResponse(
                original_text="",
                translated_text="",
                transliteration="",
                source_language=source_lang,
                target_language=target_lang,
                confidence=1.0,
                translation_tier="empty_input",
                mapped_aac_symbols=[],
                sign_language_match=None,
            )
        lower = cleaned.lower()

        # Accent/slang tolerance: map messy ASR output ("watur", "paani do yaar",
        # "aspatre ellide") onto a canonical intent before translating.  The
        # original words are still returned so the UI can show what was heard.
        match = _match if _match is not None else SpeechMatcher.match(
            cleaned, source_lang
        )
        matched = match.confident and match.canonical_key is not None
        effective_text = match.normalized_text if matched else cleaned
        understood_key = match.canonical_key if matched else None
        normalized_text = (
            effective_text
            if effective_text.strip().lower() != cleaned.strip().lower()
            else ""
        )
        match_score = match.score if matched else 0.0

        # Same-language output: keep the original but upgrade Romanized Indic
        # into its native script so every card still feels complete.
        if source_lang == target_lang and not target_dialect:
            canonical_same = understood_key or cls.resolve_canonical_key(
                cleaned, source_lang
            )
            translit = (
                ROMAN_TRANSLITERATIONS.get(target_lang, {}).get(canonical_same, "")
                if canonical_same
                else ""
            )
            translated_same = cleaned
            tier = "same_language"
            if matched and understood_key:
                translated_same = PAN_INDIAN_PHRASES.get(target_lang, {}).get(
                    understood_key, effective_text
                )
                tier = "speech_intent"
            elif _is_ascii(cleaned) and target_lang not in {"en", ""}:
                native = web_translate.transliterate_romanized(cleaned, target_lang)
                if native:
                    translated_same = native
                    translit = translit or cleaned
                    tier = "romanized_native"
            return TranslationResponse(
                original_text=cleaned,
                translated_text=translated_same,
                transliteration=translit,
                source_language=source_lang,
                target_language=target_lang,
                confidence=1.0 if matched else 1.0,
                translation_tier=tier,
                mapped_aac_symbols=cls.extract_aac_symbols(cleaned),
                sign_language_match=cls._match_sign_language(cleaned, lower),
                normalized_text=normalized_text,
                matched_intent=understood_key,
                match_score=match_score,
            )

        canonical_key = understood_key or cls.resolve_canonical_key(
            cleaned, source_lang
        )
        translated_text: Optional[str] = None
        transliteration = ""
        confidence = 0.99 if matched else 0.98
        tier = "speech_intent" if matched else "phrase_matrix"

        # Tier 1: exact phrasebook / speech intent / learned community dialect.
        if canonical_key:
            dialect_variant = cls._adapt_to_dialect(canonical_key, target_dialect)
            if dialect_variant:
                translated_text = dialect_variant
                tier = "dialect_adapted"
            else:
                target_table = PAN_INDIAN_PHRASES.get(
                    target_lang, PAN_INDIAN_PHRASES["en"]
                )
                translated_text = target_table.get(
                    canonical_key, PAN_INDIAN_PHRASES["en"].get(canonical_key)
                )
            transliteration = ROMAN_TRANSLITERATIONS.get(target_lang, {}).get(
                canonical_key, ""
            )
        else:
            # Community-created dialect pairs can act as exact matches.
            cls._ensure_learned_loaded()
            norm = cls._norm_text(cleaned)
            if norm in cls._learned_dialects:
                learned = cls._learned_dialects[norm]
                if learned["base_language"] == target_lang:
                    translated_text = learned["standard_text"]
                    confidence = 0.95
                    tier = "community_learned"

        # Tier 2: deterministic composition for short code-switched phrases.
        if not translated_text:
            composed, matched_keys = cls._compose_from_intents(
                effective_text, target_lang
            )
            if composed and _should_compose(effective_text, matched_keys):
                translated_text = composed
                translit_parts = [
                    ROMAN_TRANSLITERATIONS.get(target_lang, {}).get(k, "")
                    for k in matched_keys
                ]
                transliteration = " ".join(p for p in translit_parts if p)
                confidence = 0.88
                tier = "compositional_intent"

        # Tier 3: real neural translation (the main quality path for free text).
        if not translated_text:
            online = cls._online_translate(effective_text, source_lang, target_lang)
            if online and online.get("text"):
                translated_text = online["text"]
                transliteration = online.get("transliteration", "") or ""
                confidence = float(online.get("confidence", 0.93))
                tier = online.get("provider", "neural_translate")
                detected = (online.get("detected_language") or "").lower()
                if auto_source and detected and detected not in {"auto", ""}:
                    source_lang = detected
                if not transliteration and target_lang != "en":
                    transliteration = web_translate.romanize(
                        translated_text, target_lang
                    )

        # Tier 4: local LLM bridge for pairs the web providers do not support.
        if not translated_text:
            llm_out = cls._try_llm_translate(
                effective_text,
                source_lang,
                target_lang,
                target_dialect=target_dialect,
            )
            llm_out = cls._clean_llm_output(llm_out, cleaned, target_lang)
            if llm_out:
                translated_text = llm_out
                confidence = 0.86
                tier = "llm_bridge"

        # Tier 5: honest offline behaviour.  Never fabricate a "[KN] English"
        # string: keep the source text and surface the low confidence instead.
        if not translated_text:
            translated_text = cleaned
            confidence = 0.45
            tier = "offline_original"

        aac_symbols = cls.extract_aac_symbols(f"{cleaned} {translated_text}")
        sign_match = cls._match_sign_language(f"{cleaned} {translated_text}", lower)

        return TranslationResponse(
            original_text=cleaned,
            translated_text=translated_text,
            transliteration=transliteration,
            source_language=source_lang,
            target_language=target_lang,
            confidence=confidence,
            translation_tier=tier,
            mapped_aac_symbols=aac_symbols,
            sign_language_match=sign_match,
            normalized_text=normalized_text,
            matched_intent=understood_key,
            match_score=match_score,
        )

    @classmethod
    def translate_many(
        cls,
        text: str,
        source_lang: str,
        target_languages: List[str],
        target_dialect: Optional[str] = None,
    ) -> List[TranslationResponse]:
        """Translate one utterance into several languages concurrently."""
        cleaned = text.strip()
        if not cleaned:
            return []
        if not source_lang or source_lang.lower() == "auto":
            source_lang = cls.detect_language(cleaned)

        targets: List[str] = []
        for target in target_languages:
            target = (target or "").strip()
            if target and target not in targets:
                targets.append(target)
        if not targets:
            return []

        # Score the utterance against the phonetic phrase index once, then
        # reuse the canonical intent for every target language.
        match = SpeechMatcher.match(cleaned, source_lang)
        if len(targets) == 1:
            return [
                cls.translate(
                    cleaned,
                    source_lang,
                    targets[0],
                    target_dialect,
                    _match=match,
                )
            ]

        workers = max(1, min(8, len(targets)))
        with ThreadPoolExecutor(max_workers=workers) as pool:
            futures = [
                pool.submit(
                    cls.translate,
                    cleaned,
                    source_lang,
                    target,
                    target_dialect,
                    _match=match,
                )
                for target in targets
            ]
            results: List[TranslationResponse] = []
            for future in futures:
                try:
                    results.append(future.result())
                except Exception:
                    results.append(
                        TranslationResponse(
                            original_text=cleaned,
                            translated_text=cleaned,
                            source_language=source_lang,
                            target_language="en",
                            confidence=0.3,
                            translation_tier="error",
                        )
                    )
        return results

    @staticmethod
    def _match_sign_language(text: str, lower: str) -> Optional[str]:
        if "help" in lower or "ಸಹಾಯ" in text or "मदद" in text or "உதவி" in text or "సహాయం" in text:
            return "isl_need_help"
        if "water" in lower or "ನೀರು" in text or "ನೀರ್" in text or "पानी" in text or "தண்ணீர்" in text or "నీళ్లు" in text:
            return "isl_need_water"
        if "hospital" in lower or "ಆಸ್ಪತ್ರೆ" in text or "अस्पताल" in text or "மருத்துவமனை" in text:
            return "isl_hospital"
        if "hello" in lower or "ನಮಸ್ಕಾರ" in text or "नमस्ते" in text or "வணக்கம்" in text or "నమస్కారం" in text:
            return "isl_hello"
        if "thank" in lower or "ಧನ್ಯವಾದ" in text or "धन्यवाद" in text or "நன்றி" in text:
            return "isl_thank_you"
        if "pain" in lower or "ನೋವು" in text or "दर्द" in text or "வலி" in text:
            return "isl_pain"
        if "doctor" in lower or "ವೈದ್ಯ" in text or "डॉक्टर" in text:
            return "isl_doctor"
        if "emergency" in lower or "ತುರ್ತು" in text or "आपातकालीन" in text:
            return "isl_emergency"
        return None

    @staticmethod
    def extract_aac_symbols(text: str) -> List[str]:
        lower = text.lower()
        symbols: List[str] = []
        for word, sym in AAC_KEYWORDS.items():
            if (word in lower or word in text) and sym not in symbols:
                symbols.append(sym)
        return symbols
