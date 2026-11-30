"""
VOXERA online translation bridges.

Small, dependency-free clients for high-quality neural translation with
romanized pronunciation.  Every helper fails closed: if the network or the
provider is unavailable the caller transparently falls back to the offline
phrasebook / LLM tiers.

Providers are intentionally ordered by output quality:
  1. Google neural translate (native Indic scripts + romanization)
  2. MyMemory (translation memory fallback, no romanization)
  3. Google Input Tools (Romanized Indic -> native script normalization)
"""
from __future__ import annotations

import html
import json
import re
import threading
import urllib.parse
import urllib.request
from collections import OrderedDict
from typing import Dict, List, Optional

_USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/124.0 Safari/537.36"
)

_GOOGLE_URL = "https://clients5.google.com/translate_a/single"
_MYMEMORY_URL = "https://api.mymemory.translated.net/get"
_INPUT_TOOLS_URL = "https://inputtools.google.com/request"

# Google publishes 249 languages and serves Manipuri as "mni-Mtei". Kashmiri
# (ks) and Bodo (brx) are not in that list, so free-form text for those pairs
# falls through to the optional LLM bridge. Their common phrases still come
# from the local phrasebook / intent matcher, which covers all 22 languages.
GOOGLE_UNSUPPORTED = {"ks", "brx"}

# Language codes that Google expects differently from our ISO-ish codes.
GOOGLE_CODE = {
    "or": "or",
    "kok": "kok",
    "mai": "mai",
    "doi": "doi",
    "sat": "sat",
    "mni": "mni-Mtei",
}

_CACHE_MAX = 768
_cache: "OrderedDict[tuple, Dict]" = OrderedDict()
_cache_lock = threading.Lock()


def _cache_get(key: tuple) -> Optional[Dict]:
    with _cache_lock:
        value = _cache.get(key)
        if value is not None:
            _cache.move_to_end(key)
        return dict(value) if value else None


def _cache_put(key: tuple, value: Dict) -> None:
    with _cache_lock:
        _cache[key] = dict(value)
        _cache.move_to_end(key)
        while len(_cache) > _CACHE_MAX:
            _cache.popitem(last=False)


def _http_json(url: str, timeout: float) -> object:
    req = urllib.request.Request(url, headers={"User-Agent": _USER_AGENT})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        raw = resp.read().decode("utf-8", errors="replace")
    return json.loads(raw)


def _clean_cell(value: object) -> str:
    if not isinstance(value, str):
        return ""
    return re.sub(r"\s+", " ", value).strip()


def _looks_translated(text: str, source: str, target: str) -> bool:
    """Reject provider responses that simply echo the input."""
    source_norm = re.sub(r"\s+", " ", source.strip().lower())
    target_norm = re.sub(r"\s+", " ", text.strip().lower())
    if not target_norm:
        return False
    if source == target:
        return True
    if source_norm == target_norm:
        return False
    return True


def translate_google(
    text: str,
    source_lang: str = "auto",
    target_lang: str = "en",
    timeout: float = 6.0,
) -> Optional[Dict]:
    """Neural translation with native script and Romanized pronunciation."""
    text = text.strip()
    if not text:
        return None
    sl = "auto" if source_lang in {"auto", ""} else GOOGLE_CODE.get(source_lang, source_lang)
    tl = GOOGLE_CODE.get(target_lang, target_lang)
    if tl in GOOGLE_UNSUPPORTED:
        return None

    key = ("google", text, sl, tl)
    cached = _cache_get(key)
    if cached:
        return cached

    query = urllib.parse.urlencode(
        {
            "client": "dict-chrome-ex",
            "sl": sl,
            "tl": tl,
            "q": text,
        }
    ) + "&dt=t&dt=rm"
    try:
        data = _http_json(f"{_GOOGLE_URL}?{query}", timeout=timeout)
    except Exception:
        return None

    if not isinstance(data, list) or not data or not isinstance(data[0], list):
        return None

    chunks: List[str] = []
    translit_chunks: List[str] = []
    for chunk in data[0]:
        if not isinstance(chunk, list):
            continue
        if chunk and isinstance(chunk[0], str):
            part = _clean_cell(chunk[0])
            if part:
                chunks.append(part)
        if len(chunk) > 2 and isinstance(chunk[2], str):
            part = _clean_cell(chunk[2])
            if part:
                translit_chunks.append(part)
    translated = _clean_cell(" ".join(chunks))
    if not translated:
        return None

    transliteration = _clean_cell(" ".join(translit_chunks))
    if not transliteration and len(data) > 1 and isinstance(data[1], list):
        second = data[1]
        if len(second) >= 3 and isinstance(second[2], str):
            transliteration = _clean_cell(second[2])

    detected = source_lang
    if len(data) > 2 and isinstance(data[2], str) and data[2]:
        detected = data[2]

    if not _looks_translated(translated, text, target_lang):
        return None

    result = {
        "text": translated,
        "transliteration": transliteration,
        "detected_language": detected,
        "provider": "google_neural",
        "confidence": 0.94,
    }
    _cache_put(key, result)
    return result


def translate_mymemory(
    text: str,
    source_lang: str,
    target_lang: str,
    timeout: float = 6.0,
) -> Optional[Dict]:
    """Translation-memory fallback used when Google has no language pair."""
    text = text.strip()
    if not text or source_lang in {"auto", ""} or source_lang == target_lang:
        return None
    key = ("mymemory", text, source_lang, target_lang)
    cached = _cache_get(key)
    if cached:
        return cached
    query = urllib.parse.urlencode(
        {"q": text, "langpair": f"{source_lang}|{target_lang}"}
    )
    try:
        data = _http_json(f"{_MYMEMORY_URL}?{query}", timeout=timeout)
    except Exception:
        return None
    if not isinstance(data, dict):
        return None
    response_data = data.get("responseData") or {}
    translated = _clean_cell(response_data.get("translatedText"))
    if not translated:
        return None
    if translated.upper().startswith("MYMEMORY WARNING"):
        return None
    translated = html.unescape(translated)
    if not translated or "QUERY LENGTH LIMIT" in translated.upper():
        return None
    if "INVALID" in translated.upper() and len(translated) < 80:
        return None
    if not _looks_translated(translated, text, target_lang):
        return None
    result = {
        "text": translated,
        "transliteration": "",
        "detected_language": source_lang,
        "provider": "mymemory",
        "confidence": 0.84,
    }
    _cache_put(key, result)
    return result


def transliterate_romanized(text: str, language: str, timeout: float = 4.0) -> Optional[str]:
    """Convert Romanized Indic input (e.g. ``nanage neeru beku``) to native script."""
    text = text.strip()
    if not text:
        return None
    key = ("inputtools", text, language)
    cached = _cache_get(key)
    if cached:
        return cached.get("text")
    query = urllib.parse.urlencode(
        {"text": text, "itc": f"{language}-t-i0-und", "num": "1"}
    )
    try:
        data = _http_json(f"{_INPUT_TOOLS_URL}?{query}", timeout=timeout)
    except Exception:
        return None
    try:
        native = data[1][0][1][0]
    except Exception:
        return None
    native = _clean_cell(native)
    if not native or native == text:
        return None
    _cache_put(key, {"text": native})
    return native


def romanize(text: str, language: str, timeout: float = 5.0) -> str:
    """Return a Romanized pronunciation guide for native-script text."""
    text = text.strip()
    if not text or language == "en":
        return ""
    try:
        # Asking for a translation to English while requesting dt=rm gives us
        # the provider's pronunciation layer for the *source* text.
        data = _http_json(
            f"{_GOOGLE_URL}?"
            + urllib.parse.urlencode(
                {
                    "client": "dict-chrome-ex",
                    "sl": language,
                    "tl": "en",
                    "q": text,
                }
            )
            + "&dt=t&dt=rm",
            timeout=timeout,
        )
        parts: List[str] = []
        if isinstance(data, list) and data and isinstance(data[0], list):
            for chunk in data[0]:
                if not isinstance(chunk, list):
                    continue
                for idx in (3, 2):
                    if len(chunk) > idx and isinstance(chunk[idx], str):
                        part = _clean_cell(chunk[idx])
                        if part:
                            parts.append(part)
                            break
        if parts:
            return _clean_cell(" ".join(parts))
        if len(data) > 1 and isinstance(data[1], list):
            second = data[1]
            if len(second) >= 3 and isinstance(second[2], str):
                return _clean_cell(second[2])
    except Exception:
        pass
    return ""
