import pytest
from fastapi.testclient import TestClient
from app.main import app
from app.models.schemas import (
    CommunicationProfile,
    Modality,
    OutputModality,
    IncomingMessage
)
from app.services.engine import engine_instance

client = TestClient(app)

def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"

def test_translation_kannada_to_english():
    response = client.post("/api/v1/translate", json={
        "text": "ನನಗೆ ನೀರು ಬೇಕು",
        "source_language": "kn",
        "target_language": "en"
    })
    assert response.status_code == 200
    data = response.json()
    assert data["translated_text"] == "I need water"
    assert "water_drop" in data["mapped_aac_symbols"]
    assert data["sign_language_match"] == "isl_need_water"

def test_translation_english_to_kannada():
    response = client.post("/api/v1/translate", json={
        "text": "Where is the hospital?",
        "source_language": "en",
        "target_language": "kn"
    })
    assert response.status_code == 200
    data = response.json()
    assert data["translated_text"] == "ಆಸ್ಪತ್ರೆ ಎಲ್ಲಿದೆ?"
    assert data["sign_language_match"] == "isl_hospital"

def test_dialect_normalization_north_karnataka_and_bhojpuri():
    # North Karnataka dialect
    res1 = client.post("/api/v1/translate", json={
        "text": "ನನಗ ನೀರ್ ಬೇಕ್ರೀ",
        "source_language": "kn",
        "target_language": "en"
    })
    assert res1.status_code == 200
    assert res1.json()["translated_text"] == "I need water"

    # Bhojpuri dialect
    res2 = client.post("/api/v1/translate", json={
        "text": "का हाल बा?",
        "source_language": "hi",
        "target_language": "en"
    })
    assert res2.status_code == 200
    assert res2.json()["translated_text"] == "How are you?"

def test_adaptive_conversation_engine_tripartite_routing():
    host = CommunicationProfile(
        user_id="user_a",
        display_name="Ravi (Kannada)",
        preferred_language="kn",
        input_method=Modality.SPEECH,
        output_method=OutputModality.SPEECH_AND_TEXT
    )
    room = engine_instance.create_room("Test Adaptive Room", host)
    
    user_b = CommunicationProfile(
        user_id="user_b",
        display_name="Sarah (English)",
        preferred_language="en",
        input_method=Modality.TEXT,
        output_method=OutputModality.SPEECH_AND_TEXT
    )
    user_c = CommunicationProfile(
        user_id="user_c",
        display_name="Kiran (AAC)",
        preferred_language="en",
        input_method=Modality.AAC,
        output_method=OutputModality.AAC_VISUAL
    )
    engine_instance.join_room(room.room_id, user_b)
    engine_instance.join_room(room.room_id, user_c)

    # 1. Person A speaks Kannada: "ನನಗೆ ಸಹಾಯ ಬೇಕು" (I need help)
    msg_a = IncomingMessage(
        room_id=room.room_id,
        sender_id="user_a",
        raw_content="ನನಗೆ ಸಹಾಯ ಬೇಕು",
        source_language="kn",
        source_modality=Modality.SPEECH
    )
    canonical = engine_instance.process_and_route_message(msg_a)

    payload_b = canonical.recipient_payloads["user_b"]
    assert payload_b.translated_text == "I need help"
    assert payload_b.audio_tts_text == "I need help"
    assert payload_b.target_language == "en"

    payload_c = canonical.recipient_payloads["user_c"]
    assert "front_hand" in payload_c.aac_symbols
    assert payload_c.sign_language_video_id == "isl_need_help"

    # 2. Person C responds via AAC: "water"
    msg_c = IncomingMessage(
        room_id=room.room_id,
        sender_id="user_c",
        raw_content="water",
        source_language="en",
        source_modality=Modality.AAC,
        aac_symbols=["water_drop"]
    )
    canonical_c = engine_instance.process_and_route_message(msg_c)

    payload_a = canonical_c.recipient_payloads["user_a"]
    assert payload_a.translated_text == "ನೀರು"
    assert payload_a.audio_tts_text == "ನೀರು"

def test_dialect_training_api():
    # 1. Get 22 Indian languages
    res = client.get("/api/v1/dialects/languages")
    assert res.status_code == 200
    languages = res.json()
    assert len(languages) >= 22

    # 2. Add dialect sample
    sample_res = client.post("/api/v1/dialects/samples", json={
        "base_language": "kn",
        "dialect_name": "Kundapura Kannada",
        "standard_text": "ನನಗೆ ನೀರು ಬೇಕು",
        "dialect_text": "ನನಿಗೆ ನೀರ್ ಬೇಕು ಮಾರ್ರೆ",
        "contributor_name": "Prashanth"
    })
    assert sample_res.status_code == 200
    assert sample_res.json()["dialect_text"] == "ನನಿಗೆ ನೀರ್ ಬೇಕು ಮಾರ್ರೆ"

    # 3. Trigger fine-tuning pass
    train_res = client.post("/api/v1/dialects/train", json={
        "base_model": "AI4Bharat/IndicConformer-v2",
        "target_dialect": "North Karnataka"
    })
    assert train_res.status_code == 200
    assert train_res.json()["status"] == "success"
