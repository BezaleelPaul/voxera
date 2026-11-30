"""
VOXERA × Wispr Flow Voice-First Intelligence
1. Multilingual Filler Removal (English + Indic conversational fillers)
2. 5-Track Bharat Voice Action Router:
   - Track 01: Civic Services (Bengaluru · Kannada + English)
   - Track 02: Healthcare (Madurai · Tamil + English)
   - Track 03: Education (Patna · Hindi/Bhojpuri + English)
   - Track 04: Small Business / Kirana Khata (Indore · Hindi + English)
   - Track 05: Everyday Access (Kolkata · Bengali + English)
"""
import re
import uuid
from typing import Dict, List, Optional, Tuple
from .translation import TranslationService

# English & Indic conversational fillers to strip in Wispr Flow style
_FILLER_PATTERNS: List[str] = [
    r"\bum+\b",
    r"\buh+\b",
    r"\ber+\b",
    r"\bah+\b",
    r"\byou know\b",
    r"\bbasically\b",
    r"\bactually\b",
    r"\bmatlab\b",
    r"\barre\b",
    r"\bhaan toh\b",
    r"\babbe\b",
    r"\beno\b",
    r"\bandre\b",
    r"\bennamo\b",
]

BHARAT_TRACKS: List[Dict] = [
    {
        "id": "civic",
        "number": "01",
        "title": "Civic Services",
        "subtitle": "Voice-based grievance filing",
        "unlocks": "Public services for people who can't fill a form",
        "city": "Bengaluru",
        "languages": "Kannada + English",
        "source_language": "kn",
        "color_hex": "#F0D7FF",
        "sample_voice": "Um, ನನಗೆ ನೀರು ಬೇಕು, basically water supply problem in ward 12",
    },
    {
        "id": "healthcare",
        "number": "02",
        "title": "Healthcare",
        "subtitle": "Symptom intake in regional languages",
        "unlocks": "Care for patients who think in their mother tongue",
        "city": "Madurai",
        "languages": "Tamil + English",
        "source_language": "ta",
        "color_hex": "#FFD6F4",
        "sample_voice": "Uh, எனக்கு வலிக்கிறது, hospital where?",
    },
    {
        "id": "education",
        "number": "03",
        "title": "Education",
        "subtitle": "Spoken quizzes in a student's own language",
        "unlocks": "Learning for first-generation students",
        "city": "Patna",
        "languages": "Hindi / Bhojpuri + English",
        "source_language": "hi",
        "color_hex": "#E3ECFF",
        "sample_voice": "Matlab, मुझे समझ नहीं आ रहा है, please speak slowly",
    },
    {
        "id": "small_business",
        "number": "04",
        "title": "Small Business",
        "subtitle": "Voice bookkeeping for shopkeepers",
        "unlocks": "Digital tools for India's kirana stores",
        "city": "Indore",
        "languages": "Hindi + English",
        "source_language": "hi",
        "color_hex": "#FFE2BF",
        "sample_voice": "Arre, Ramesh ko 250 rupay udhaar likh do, UPI payment?",
    },
    {
        "id": "everyday_access",
        "number": "05",
        "title": "Everyday Access",
        "subtitle": "Hands-free apps for older users",
        "unlocks": "Independence for elders and people with disabilities",
        "city": "Kolkata",
        "languages": "Bengali + English",
        "source_language": "bn",
        "color_hex": "#D6F0E0",
        "sample_voice": "Um, আমার সাহায্য প্রয়োজন, please call a doctor",
    },
]


class VoiceFlowService:
    @staticmethod
    def strip_fillers(text: str) -> Tuple[str, List[str]]:
        removed: List[str] = []
        cleaned = text.strip()
        for pat in _FILLER_PATTERNS:
            matches = re.findall(pat, cleaned, flags=re.IGNORECASE)
            if matches:
                removed.extend(m.lower() for m in matches)
                cleaned = re.sub(pat, " ", cleaned, flags=re.IGNORECASE)
        # Clean extra commas/spaces left behind by filler removal
        cleaned = re.sub(r"\s*,\s*,+", ",", cleaned)
        cleaned = re.sub(r"^\s*,\s*", "", cleaned)
        cleaned = re.sub(r"\s{2,}", " ", cleaned).strip()
        return cleaned, removed

    @classmethod
    def process_track_voice(
        cls,
        raw_voice_text: str,
        track_id: str,
        source_language: str = "hi",
        target_language: str = "en",
    ) -> Dict:
        cleaned_text, removed_fillers = cls.strip_fillers(raw_voice_text)
        translation = TranslationService.translate(
            text=cleaned_text or raw_voice_text,
            source_lang=source_language,
            target_lang=target_language,
        )
        structured = cls._extract_track_outcome(track_id, cleaned_text, translation.translated_text)
        return {
            "raw_text": raw_voice_text,
            "cleaned_text": cleaned_text,
            "removed_fillers": removed_fillers,
            "filler_removed": len(removed_fillers) > 0,
            "track_id": track_id,
            "translation": translation.model_dump(),
            "structured_outcome": structured,
        }

    @staticmethod
    def _extract_track_outcome(track_id: str, cleaned_text: str, translated_text: str) -> Dict:
        lower = f"{cleaned_text} {translated_text}".lower()

        if track_id == "civic":
            category = "Water Supply" if any(w in lower for w in ["water", "ನೀರು", "पानी", "paani"]) else (
                "Road & Streetlight" if any(w in lower for w in ["road", "pothole", "light"]) else "General Civic Grievance"
            )
            return {
                "type": "civic_grievance_ticket",
                "ticket_id": f"BBMP-{uuid.uuid4().hex[:6].upper()}",
                "category": category,
                "priority": "High" if "emergency" in lower or "help" in lower else "Standard",
                "status": "Draft created — not submitted to BBMP",
                "disclaimer": "Demonstration only; no government complaint is filed.",
            }

        if track_id == "healthcare":
            severity = "Urgent" if any(w in lower for w in ["pain", "emergency", "hospital", "doctor", "ವಲಿ", "வலி", "दर्द"]) else "Routine"
            return {
                "type": "clinical_triage_summary",
                "triage_id": f"TRIAGE-{uuid.uuid4().hex[:6].upper()}",
                "severity": severity,
                "chief_complaint": translated_text,
                "recommended_action": "Consider contacting a qualified clinician" if severity == "Urgent" else "Consider scheduling a consultation",
                "disclaimer": "Demonstration only; not a diagnosis, medical triage decision or clinical record.",
            }

        if track_id == "education":
            return {
                "type": "spoken_learning_card",
                "mode": "Pace-Adapted Audio Tutor",
                "student_intent": "Needs slower explanation" if any(w in lower for w in ["understand", "slowly", "समझ"]) else "Active spoken response",
                "next_prompt": "Break concept into 2-sentence mother-tongue audio + spoken quiz.",
            }

        if track_id == "small_business":
            amounts = re.findall(r"\b\d+(?:\.\d{1,2})?\b", cleaned_text)
            amount = f"₹{amounts[0]}" if amounts else "₹0"
            entry_type = "Credit (Udhaar)" if any(w in lower for w in ["udhaar", "credit", "baaki"]) else (
                "UPI Payment" if "upi" in lower else "Cash Sale"
            )
            return {
                "type": "kirana_khata_entry",
                "ledger_id": f"KHATA-{uuid.uuid4().hex[:5].upper()}",
                "entry_type": entry_type,
                "amount": amount,
                "status": "Preview only — not saved to a ledger",
                "disclaimer": "Demonstration only; no real ledger entry or payment is created.",
            }

        # everyday_access
        return {
            "type": "hands_free_assist_action",
            "accessibility_mode": "Voice + AAC + ISL Multimodal",
            "tts_ready": True,
            "summary": translated_text,
        }
