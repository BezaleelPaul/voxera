from fastapi import APIRouter, HTTPException
from ..models.schemas import TranslationRequest, TranslationResponse
from ..services.translation import TranslationService
from ..services.indic_lexicon import PAN_INDIAN_PHRASES, ROMAN_TRANSLITERATIONS

router = APIRouter(prefix="/api/v1/translate", tags=["Translation"])


@router.post("", response_model=TranslationResponse)
def translate_text(payload: TranslationRequest):
    return TranslationService.translate(
        text=payload.text,
        source_lang=payload.source_language,
        target_lang=payload.target_language,
        target_dialect=payload.target_dialect,
    )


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
