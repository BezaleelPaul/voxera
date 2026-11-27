import tempfile
import os
from fastapi.testclient import TestClient
from app.main import app
from app.db.storage import VoxeraStorage
from app.services.engine import AdaptiveConversationEngine
from app.services.indic_lexicon import PAN_INDIAN_PHRASES
from app.models.schemas import (
    CommunicationProfile,
    IncomingMessage,
    Modality,
    OutputModality,
)

client = TestClient(app)


def test_all_22_scheduled_languages_plus_english_supported():
    expected_codes = {
        "en", "kn", "hi", "ta", "te", "ml", "mr", "bn", "gu", "pa",
        "or", "as", "ur", "kok", "mai", "ne", "sa", "doi", "ks", "sd",
        "sat", "brx", "mni",
    }
    assert expected_codes.issubset(set(PAN_INDIAN_PHRASES.keys()))
    for code in expected_codes:
        res = client.post("/api/v1/translate", json={
            "text": "I need water",
            "source_language": "en",
            "target_language": code,
        })
        assert res.status_code == 200
        data = res.json()
        assert data["translated_text"]
        assert not data["translated_text"].startswith("[")


def test_romanized_indic_to_native_and_transliteration():
    res = client.post("/api/v1/translate", json={
        "text": "paani chahiye",
        "source_language": "hi",
        "target_language": "kn",
    })
    assert res.status_code == 200
    data = res.json()
    assert data["translated_text"] == "ನನಗೆ ನೀರು ಬೇಕು"
    assert data["transliteration"] == "Nanage neeru beku"
    assert "water_drop" in data["mapped_aac_symbols"]


def test_compositional_multi_intent_translation():
    res = client.post("/api/v1/translate", json={
        "text": "Hello! I have severe pain and need help",
        "source_language": "en",
        "target_language": "hi",
    })
    assert res.status_code == 200
    data = res.json()
    assert data["translation_tier"] == "compositional_intent"
    assert "नमस्ते" in data["translated_text"]
    assert "मुझे मदद चाहिए" in data["translated_text"]
    assert "healing" in data["mapped_aac_symbols"]
    assert "front_hand" in data["mapped_aac_symbols"]


def test_closed_loop_community_dialect_learning():
    # Uses frontend-style alias fields to verify contract compatibility
    sample_res = client.post("/api/v1/dialects/samples", json={
        "language": "kn",
        "dialect": "Soliga Tribal Kannada",
        "dialect_phrase": "ನಮ್ಗೆ ಕುಡಿಯೋಕೆ ತಣ್ಣೀರ್ ಕೊಡಿ",
        "standard_phrase": "ನನಗೆ ನೀರು ಬೇಕು",
        "contributor_name": "Maadesh",
    })
    assert sample_res.status_code == 200

    train_res = client.post("/api/v1/dialects/train", json={
        "language": "kn",
        "dialect": "Soliga Tribal Kannada",
        "epochs": 5,
    })
    assert train_res.status_code == 200
    assert train_res.json()["job"]["learned_mappings"] >= 1

    norm_res = client.post("/api/v1/dialects/normalize", json={
        "text": "ನಮ್ಗೆ ಕುಡಿಯೋಕೆ ತಣ್ಣೀರ್ ಕೊಡಿ",
        "language": "kn",
        "dialect": "Soliga Tribal Kannada",
    })
    assert norm_res.status_code == 200
    assert norm_res.json()["applied"] is True
    assert norm_res.json()["normalized_text"] == "ನನಗೆ ನೀರು ಬೇಕು"

    trans_res = client.post("/api/v1/translate", json={
        "text": "ನಮ್ಗೆ ಕುಡಿಯೋಕೆ ತಣ್ಣೀರ್ ಕೊಡಿ",
        "source_language": "kn",
        "target_language": "en",
    })
    assert trans_res.status_code == 200
    assert trans_res.json()["translated_text"] == "I need water"


def test_sqlite_persistence_across_engine_restarts():
    with tempfile.TemporaryDirectory() as tmpdir:
        db_path = os.path.join(tmpdir, "test_voxera.db")
        engine1 = AdaptiveConversationEngine(storage=VoxeraStorage(db_path))
        host = CommunicationProfile(
            user_id="host_1",
            display_name="Anita",
            preferred_language="hi",
            preferred_dialect="Bhojpuri",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        room = engine1.create_room("Persistent Village Health Room", host)
        engine1.process_and_route_message(IncomingMessage(
            room_id=room.room_id,
            sender_id="host_1",
            raw_content="मुझे पानी चाहिए",
            source_language="hi",
            source_modality=Modality.SPEECH,
        ))

        # Simulate server restart by creating a new engine instance on the same DB
        engine2 = AdaptiveConversationEngine(storage=VoxeraStorage(db_path))
        restored_room = engine2.get_room(room.room_id)
        assert restored_room is not None
        assert restored_room.name == "Persistent Village Health Room"
        assert "host_1" in restored_room.participants
        assert restored_room.participants["host_1"].preferred_dialect == "Bhojpuri"
        assert len(engine2.message_history[room.room_id]) == 1
        assert engine2.message_history[room.room_id][0].raw_content == "मुझे पानी चाहिए"


def test_reverse_dialect_adaptation_and_clarification_flow():
    host = CommunicationProfile(
        user_id="u_en",
        display_name="Doctor",
        preferred_language="en",
        input_method=Modality.SPEECH,
        output_method=OutputModality.SPEECH_AND_TEXT,
    )
    dharwad_user = CommunicationProfile(
        user_id="u_nk",
        display_name="Basava",
        preferred_language="kn",
        preferred_dialect="North Karnataka (Hubli / Dharwad / Belagavi)",
        input_method=Modality.SPEECH,
        output_method=OutputModality.SPEECH_AND_TEXT,
    )
    room_res = client.post("/api/v1/rooms", json={
        "name": "Dialect & Clarification Room",
        "host_profile": host.model_dump(),
    })
    assert room_res.status_code == 200
    room_id = room_res.json()["room_id"]

    join_res = client.post(f"/api/v1/rooms/{room_id}/join", json={
        "profile": dharwad_user.model_dump(),
    })
    assert join_res.status_code == 200

    # Post unconfirmed / ambiguous message
    msg_res = client.post(f"/api/v1/rooms/{room_id}/messages", json={
        "room_id": room_id,
        "sender_id": "u_en",
        "raw_content": "ambiguous mumble",
        "source_language": "en",
        "source_modality": "speech",
        "is_confirmed": False,
        "confidence_score": 0.55,
    })
    assert msg_res.status_code == 200
    msg_data = msg_res.json()
    assert msg_data["confirmation_status"] == "pending"
    assert msg_data["recipient_payloads"]["u_nk"]["needs_clarification"] is True

    # Confirm with corrected text -> should adapt to North Karnataka dialect!
    confirm_res = client.post(
        f"/api/v1/rooms/{room_id}/messages/{msg_data['id']}/confirm",
        json={"corrected_text": "I need water", "confirmed": True},
    )
    assert confirm_res.status_code == 200
    confirmed = confirm_res.json()
    assert confirmed["confirmation_status"] == "confirmed"
    nk_payload = confirmed["recipient_payloads"]["u_nk"]
    assert nk_payload["needs_clarification"] is False
    assert nk_payload["translated_text"] == "ನನಗ ನೀರ್ ಬೇಕ್ರೀ"
    assert nk_payload["dialect_adapted"] is True


def test_expanded_isl_library_and_search():
    res = client.get("/api/v1/sign-language/phrases")
    assert res.status_code == 200
    phrases = res.json()
    assert len(phrases) >= 14
    assert all(len(p["gesture_steps"]) >= 2 for p in phrases)

    search_res = client.get("/api/v1/sign-language/phrases?q=emergency")
    assert search_res.status_code == 200
    assert any(p["id"] == "isl_emergency" for p in search_res.json())


def test_offline_phrasebook_and_code_switching():
    pb_res = client.get("/api/v1/translate/phrasebook/kn")
    assert pb_res.status_code == 200
    pb = pb_res.json()
    assert pb["language"] == "kn"
    assert pb["count"] >= 20
    assert any(e["key"] == "need_water" and e["transliteration"] == "Nanage neeru beku" for e in pb["entries"])

    # Code-switched Hinglish/Kanglish sentence
    cs_res = client.post("/api/v1/translate", json={
        "text": "Bhai please paani dena",
        "source_language": "hi",
        "target_language": "ta",
    })
    assert cs_res.status_code == 200
    assert "தண்ணீர்" in cs_res.json()["translated_text"]


def test_emergency_sos_broadcast_across_languages():
    with TestClient(app) as live_client:
        sos_res = live_client.post("/api/v1/rooms/demo-room-1/emergency-sos", json={
            "sender_id": "user_c_aac",
            "source_language": "en",
            "emergency_type": "medical",
        })
        assert sos_res.status_code == 200
        data = sos_res.json()
        assert "warning" in data["recipient_payloads"]["user_a_kannada"]["aac_symbols"]
        assert "ನನಗೆ ನೋವಾಗುತ್ತಿದೆ" in data["recipient_payloads"]["user_a_kannada"]["translated_text"]


def test_websocket_live_multimodal_routing():
    with TestClient(app) as live_client:
        with live_client.websocket_connect("/ws/rooms/demo-room-1/user_b_english") as ws:
            ws.send_json({
                "raw_content": "I need water",
                "source_language": "en",
                "source_modality": "speech",
                "is_confirmed": True,
                "confidence_score": 1.0,
            })
            broadcast = ws.receive_json()
            assert broadcast["room_id"] == "demo-room-1"
            assert broadcast["sender_id"] == "user_b_english"
            kn_payload = broadcast["recipient_payloads"]["user_a_kannada"]
            assert kn_payload["translated_text"] == "ನನಗೆ ನೀರು ಬೇಕು"
            assert kn_payload["transliteration"] == "Nanage neeru beku"
            assert "water_drop" in kn_payload["aac_symbols"]


def test_aac_symbol_only_composition():
    with TestClient(app) as live_client:
        res = live_client.post("/api/v1/rooms/demo-room-1/messages", json={
            "room_id": "demo-room-1",
            "sender_id": "user_c_aac",
            "raw_content": "",
            "source_language": "en",
            "source_modality": "aac",
            "aac_symbols": ["healing", "medical_services"],
            "is_confirmed": True,
        })
        assert res.status_code == 200
        data = res.json()
        assert data["raw_content"] == "I am in pain Please call a doctor"
        kn = data["recipient_payloads"]["user_a_kannada"]
        assert "ನನಗೆ ನೋವಾಗುತ್ತಿದೆ" in kn["translated_text"]
        assert "ವೈದ್ಯರನ್ನು" in kn["translated_text"]


def test_wispr_filler_removal_and_5_bharat_tracks():
    tracks_res = client.get("/api/v1/voice-flow/tracks")
    assert tracks_res.status_code == 200
    tracks = tracks_res.json()
    assert len(tracks) == 5
    assert {t["city"] for t in tracks} == {"Bengaluru", "Madurai", "Patna", "Indore", "Kolkata"}

    # Civic track (Bengaluru, Kannada + English with fillers)
    civic_res = client.post("/api/v1/voice-flow/process", json={
        "raw_voice_text": "Um, ನನಗೆ ನೀರು ಬೇಕು, basically water problem",
        "track_id": "civic",
        "source_language": "kn",
        "target_language": "en",
    })
    assert civic_res.status_code == 200
    civic = civic_res.json()
    assert civic["filler_removed"] is True
    assert "um" in civic["removed_fillers"]
    assert civic["structured_outcome"]["type"] == "civic_grievance_ticket"
    assert civic["structured_outcome"]["category"] == "Water Supply"

    # Small business Kirana Khata track (Indore, Hindi + English with Indic filler)
    biz_res = client.post("/api/v1/voice-flow/process", json={
        "raw_voice_text": "Arre, Ramesh ko 250 rupay udhaar likh do",
        "track_id": "small_business",
        "source_language": "hi",
        "target_language": "en",
    })
    assert biz_res.status_code == 200
    biz = biz_res.json()
    assert biz["filler_removed"] is True
    assert biz["structured_outcome"]["type"] == "kirana_khata_entry"
    assert biz["structured_outcome"]["amount"] == "₹250"
    assert biz["structured_outcome"]["entry_type"] == "Credit (Udhaar)"

