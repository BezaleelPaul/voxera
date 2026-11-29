"""
VOXERA Adaptive Conversation Engine
The central routing, adaptation, persistence, and multi-modal distribution engine.
"""
from typing import Dict, List, Optional
from datetime import datetime, timezone
import uuid

from ..db.storage import VoxeraStorage
from ..models.schemas import (
    RoomState,
    CommunicationProfile,
    IncomingMessage,
    CanonicalMessage,
    RecipientPayload,
    Modality,
    OutputModality,
)
from .translation import TranslationService
from .voice_flow import VoiceFlowService


class AdaptiveConversationEngine:
    def __init__(self, storage: Optional[VoxeraStorage] = None):
        self.storage = storage or VoxeraStorage()
        self.rooms: Dict[str, RoomState] = {}
        self.message_history: Dict[str, List[CanonicalMessage]] = {}
        self._load_from_storage()

    def _load_from_storage(self) -> None:
        for room_dict in self.storage.list_rooms():
            room = RoomState(**room_dict)
            self.rooms[room.room_id] = room
            msgs = self.storage.get_messages(room.room_id)
            self.message_history[room.room_id] = [CanonicalMessage(**m) for m in msgs]

    def create_room(
        self, name: str, host: CommunicationProfile, room_id: Optional[str] = None
    ) -> RoomState:
        if not room_id:
            room_id = f"room-{uuid.uuid4().hex[:8]}"
        if room_id in self.rooms:
            return self.rooms[room_id]
        now = datetime.now(timezone.utc).isoformat()
        room = RoomState(
            room_id=room_id,
            name=name,
            created_at=now,
            participants={host.user_id: host},
        )
        self.rooms[room_id] = room
        self.message_history[room_id] = []
        self.storage.save_room(room.model_dump())
        return room

    def get_room(self, room_id: str) -> Optional[RoomState]:
        return self.rooms.get(room_id)

    def join_room(
        self, room_id: str, profile: CommunicationProfile
    ) -> Optional[RoomState]:
        room = self.rooms.get(room_id)
        if not room:
            return None
        room.participants[profile.user_id] = profile
        self.storage.save_room(room.model_dump())
        return room

    def leave_room(self, room_id: str, user_id: str) -> Optional[RoomState]:
        room = self.rooms.get(room_id)
        if not room or user_id not in room.participants:
            return None
        del room.participants[user_id]
        self.storage.save_room(room.model_dump())
        return room

    def process_and_route_message(
        self, incoming: IncomingMessage
    ) -> CanonicalMessage:
        """
        Receives an incoming message from ANY modality, processes translations,
        generates recipient-specific multimodal payloads, preserves raw content,
        and persists to SQLite.
        """
        if incoming.source_modality == Modality.SPEECH and incoming.raw_content.strip():
            cleaned_speech, _ = VoiceFlowService.strip_fillers(incoming.raw_content)
            if cleaned_speech:
                incoming.raw_content = cleaned_speech

        if not incoming.raw_content.strip() and incoming.aac_symbols:
            symbol_phrases = {
                "water_drop": "water",
                "restaurant": "food",
                "front_hand": "I need help",
                "healing": "I am in pain",
                "local_hospital": "Where is the hospital?",
                "medical_services": "Please call a doctor",
                "medication": "I need medicine",
                "warning": "Emergency",
                "emergency": "Call an ambulance",
                "check_circle": "Yes",
                "cancel": "No",
            }
            composed = " ".join(
                symbol_phrases.get(sym, sym.replace("_", " "))
                for sym in incoming.aac_symbols
            )
            incoming.raw_content = composed

        room = self.rooms.get(incoming.room_id)
        sender_name = "Unknown"
        if room and incoming.sender_id in room.participants:
            sender_name = room.participants[incoming.sender_id].display_name

        canonical = CanonicalMessage(
            id=str(uuid.uuid4()),
            room_id=incoming.room_id,
            sender_id=incoming.sender_id,
            sender_name=sender_name,
            source_language=incoming.source_language,
            source_modality=incoming.source_modality,
            raw_content=incoming.raw_content,
            timestamp=datetime.now(timezone.utc).isoformat(),
            confirmation_status="confirmed" if incoming.is_confirmed else "pending",
            confidence_score=incoming.confidence_score,
            recipient_payloads={},
        )

        participants = room.participants.values() if room else []
        for participant in participants:
            payload = self._generate_recipient_payload(incoming, participant)
            canonical.recipient_payloads[participant.user_id] = payload

        if incoming.room_id in self.message_history:
            self.message_history[incoming.room_id].append(canonical)
        if room:
            self.storage.save_message(canonical.model_dump())

        return canonical

    def confirm_message(
        self,
        room_id: str,
        message_id: str,
        corrected_text: Optional[str] = None,
        confirmed: bool = True,
    ) -> Optional[CanonicalMessage]:
        """Confirm or clarify a pending/low-confidence message and re-route payloads."""
        history = self.message_history.get(room_id, [])
        target_msg: Optional[CanonicalMessage] = None
        for msg in history:
            if msg.id == message_id:
                target_msg = msg
                break
        if not target_msg:
            return None

        if corrected_text:
            target_msg.raw_content = corrected_text.strip()
        target_msg.confirmation_status = "confirmed" if confirmed else "rejected"
        target_msg.confidence_score = 1.0 if confirmed else target_msg.confidence_score

        room = self.rooms.get(room_id)
        if room and corrected_text:
            incoming = IncomingMessage(
                room_id=room_id,
                sender_id=target_msg.sender_id,
                raw_content=target_msg.raw_content,
                source_language=target_msg.source_language,
                source_modality=target_msg.source_modality,
                is_confirmed=confirmed,
                confidence_score=1.0,
            )
            for participant in room.participants.values():
                target_msg.recipient_payloads[participant.user_id] = (
                    self._generate_recipient_payload(incoming, participant)
                )
        else:
            for payload in target_msg.recipient_payloads.values():
                payload.needs_clarification = False

        self.storage.save_message(target_msg.model_dump())
        return target_msg

    def _generate_recipient_payload(
        self,
        incoming: IncomingMessage,
        recipient: CommunicationProfile,
    ) -> RecipientPayload:
        """
        Generates custom output tailored specifically to the recipient's:
        - Target Language (any of 22 Indian languages + English)
        - Target Dialect (regional adaptation when configured)
        - Target Modality (Speech & Text, Text Only, AAC Visual, Sign Video)
        - Transliteration / Pronunciation guide for cross-script accessibility
        """
        target_lang = recipient.preferred_language
        translation_res = TranslationService.translate(
            text=incoming.raw_content,
            source_lang=incoming.source_language,
            target_lang=target_lang,
            target_dialect=recipient.preferred_dialect,
        )

        translated_text = translation_res.translated_text
        effective_confidence = min(incoming.confidence_score, translation_res.confidence)
        needs_clarification = (not incoming.is_confirmed) or (effective_confidence < 0.75)

        audio_tts_text = ""
        if recipient.output_method in [OutputModality.SPEECH_AND_TEXT]:
            audio_tts_text = translated_text

        aac_symbols = (
            incoming.aac_symbols
            if incoming.aac_symbols
            else translation_res.mapped_aac_symbols
        )
        sign_video_id = translation_res.sign_language_match

        return RecipientPayload(
            recipient_id=recipient.user_id,
            target_language=target_lang,
            target_modality=recipient.output_method,
            translated_text=translated_text,
            transliteration=translation_res.transliteration,
            original_text=incoming.raw_content,
            audio_tts_text=audio_tts_text,
            aac_symbols=aac_symbols,
            sign_language_video_id=sign_video_id,
            needs_clarification=needs_clarification,
            confidence=round(effective_confidence, 2),
            dialect_adapted=translation_res.translation_tier == "dialect_adapted",
        )


# Global engine singleton
engine_instance = AdaptiveConversationEngine()
