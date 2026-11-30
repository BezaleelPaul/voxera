from datetime import datetime, timezone
from typing import Optional
import uuid
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from ..db.storage import VoxeraStorage
from ..models.schemas import (
    BatchTranslationRequest,
    BatchTranslationResponse,
    TranslationRequest,
    TranslationResponse,
)
from ..services.translation import TranslationService
from ..services.indic_lexicon import PAN_INDIAN_PHRASES, ROMAN_TRANSLITERATIONS

router = APIRouter(prefix="/api/v1/translate", tags=["Translation"])
_storage = VoxeraStorage()


class TranslationFeedbackRequest(BaseModel):
    original_text: str
    detected_language: str = "auto"
    manual_source_language: Optional[str] = None
    target_language: str
    translated_text: str
    intended: bool = True


@router.post("", response_model=TranslationResponse)
def translate_text(payload: TranslationRequest):
    return TranslationService.translate(
        text=payload.text,
        source_lang=payload.source_language,
        target_lang=payload.target_language,
        target_dialect=payload.target_dialect,
    )


@router.post("/batch", response_model=BatchTranslationResponse)
def translate_batch(payload: BatchTranslationRequest):
    """Translate one utterance into many languages in a single round-trip."""
    translations = TranslationService.translate_many(
        text=payload.text,
        source_lang=payload.source_language,
        target_languages=payload.target_languages,
        target_dialect=payload.target_dialect,
    )
    source = translations[0].source_language if translations else payload.source_language
    return BatchTranslationResponse(
        original_text=payload.text.strip(),
        source_language=source,
        translations=translations,
    )


@router.get("/model-status")
def get_model_status():
    """Returns custom local LLM bridge configuration and reachability."""
    return TranslationService.get_llm_status()


@router.get("/phrasebook/{lang_code}")
def get_offline_phrasebook(lang_code: str):
    """Returns an offline-cacheable phrasebook with Romanized pronunciation and AAC symbols."""
    if lang_code not in PAN_INDIAN_PHRASES:
        raise HTTPException(status_code=404, detail=f"Language '{lang_code}' not found")
    phrases = PAN_INDIAN_PHRASES[lang_code]
    translit = ROMAN_TRANSLITERATIONS.get(lang_code, {})
    en_table = PAN_INDIAN_PHRASES["en"]
    entries = []
    for key, native_text in phrases.items():
        entries.append({
            "key": key,
            "english": en_table.get(key, key),
            "native_text": native_text,
            "transliteration": translit.get(key, ""),
            "aac_symbols": TranslationService.extract_aac_symbols(
                f"{en_table.get(key, '')} {native_text}"
            ),
        })
    return {
        "language": lang_code,
        "count": len(entries),
        "entries": entries,
    }


@router.post("/feedback")
def submit_translation_feedback(payload: TranslationFeedbackRequest):
    """Store user confirmation or manual language correction for continuous improvement."""
    item = {
        "id": str(uuid.uuid4()),
        "original_text": payload.original_text.strip(),
        "detected_language": payload.detected_language,
        "manual_source_language": payload.manual_source_language,
        "target_language": payload.target_language,
        "translated_text": payload.translated_text.strip(),
        "intended": payload.intended,
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    _storage.save_translation_feedback(item)
    return {"status": "saved", "item": item}


@router.get("/feedback")
def list_translation_feedback(limit: int = 100):
    """Fetch collected translation confirmations and manual corrections."""
    items = _storage.list_translation_feedback(limit=limit)
    return {"count": len(items), "items": items}
