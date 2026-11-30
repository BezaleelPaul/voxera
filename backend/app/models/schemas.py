from enum import Enum
from typing import List, Dict, Optional, Any
from pydantic import BaseModel, Field
import uuid
from datetime import datetime, timezone

class Modality(str, Enum):
    SPEECH = "speech"
    TEXT = "text"
    AAC = "aac"
    SIGN_LANGUAGE = "sign_language"
    SWITCH = "switch"

class OutputModality(str, Enum):
    SPEECH_AND_TEXT = "speech_and_text"
    TEXT_ONLY = "text_only"
    AAC_VISUAL = "aac_visual"
    SIGN_VIDEO = "sign_video"

class CommunicationProfile(BaseModel):
    user_id: str
    display_name: str
    preferred_language: str = "en"  # 22 Scheduled Indian languages + "en"
    preferred_dialect: str = "Standard"
    input_method: Modality = Modality.TEXT
    output_method: OutputModality = OutputModality.TEXT_ONLY
    text_scale: float = 1.0
    high_contrast: bool = False
    scanning_speed_ms: int = 1500

class RoomCreate(BaseModel):
    name: str = "General Room"
    host_profile: CommunicationProfile

class JoinRoomRequest(BaseModel):
    profile: CommunicationProfile

class RoomState(BaseModel):
    room_id: str
    name: str
    created_at: str
    participants: Dict[str, CommunicationProfile] = {}

class IncomingMessage(BaseModel):
    room_id: str
    sender_id: str
    raw_content: str
    source_language: str = "en"
    source_modality: Modality = Modality.TEXT
    aac_symbols: Optional[List[str]] = []
    is_confirmed: bool = True
    confidence_score: float = 1.0

class RecipientPayload(BaseModel):
    recipient_id: str
    target_language: str
    target_modality: OutputModality
    translated_text: str
    transliteration: str = ""
    original_text: str
    audio_tts_text: str
    aac_symbols: List[str] = []
    sign_language_video_id: Optional[str] = None
    needs_clarification: bool = False
    confidence: float = 1.0
    dialect_adapted: bool = False

class ClarificationRequest(BaseModel):
    corrected_text: Optional[str] = None
    confirmed: bool = True

class CanonicalMessage(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    room_id: str
    sender_id: str
    sender_name: str
    source_language: str
    source_modality: Modality
    raw_content: str
    timestamp: str = Field(default_factory=lambda: datetime.now(timezone.utc).isoformat())
    confirmation_status: str = "confirmed"
    confidence_score: float = 1.0
    recipient_payloads: Dict[str, RecipientPayload] = {}

class TranslationRequest(BaseModel):
    text: str
    source_language: str
    target_language: str
    target_dialect: Optional[str] = None

class TranslationResponse(BaseModel):
    original_text: str
    translated_text: str
    transliteration: str = ""
    source_language: str
    target_language: str
    confidence: float
    translation_tier: str = "phrase_matrix"
    mapped_aac_symbols: List[str] = []
    sign_language_match: Optional[str] = None
    # Accent/slang normalisation: what the engine understood and how sure it is.
    normalized_text: str = ""
    matched_intent: Optional[str] = None
    match_score: float = 0.0

class BatchTranslationRequest(BaseModel):
    text: str
    source_language: str = "auto"
    target_languages: List[str]
    target_dialect: Optional[str] = None

class BatchTranslationResponse(BaseModel):
    original_text: str
    source_language: str
    translations: List[TranslationResponse]

class ISLPhrase(BaseModel):
    id: str
    title_en: str
    title_kn: str
    title_hi: str = ""
    titles: Dict[str, str] = {}
    category: str
    description: str
    gesture_steps: List[str] = []
    video_url: str
    thumbnail_icon: str
    tags: List[str]
