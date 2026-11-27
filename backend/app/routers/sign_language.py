from fastapi import APIRouter, HTTPException, Query
from typing import List, Optional
from ..models.schemas import ISLPhrase
from ..services.sign_language import SignLanguageService

router = APIRouter(prefix="/api/v1/sign-language", tags=["Sign Language"])

@router.get("/phrases", response_model=List[ISLPhrase])
def get_phrases(q: Optional[str] = Query(None, description="Optional search query")):
    if q:
        return SignLanguageService.search_phrases(q)
    return SignLanguageService.get_all_phrases()

@router.get("/phrases/{phrase_id}", response_model=ISLPhrase)
def get_phrase_by_id(phrase_id: str):
    phrase = SignLanguageService.get_phrase_by_id(phrase_id)
    if not phrase:
        raise HTTPException(status_code=404, detail="ISL phrase not found")
    return phrase
