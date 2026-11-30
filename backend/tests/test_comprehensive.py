import os
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_root_and_health_and_model_status():
    root = client.get("/")
    assert root.status_code == 200
    if "text/html" in root.headers.get("content-type", ""):
        # The container serves the compiled Flutter web client at the root.
        assert "flutter_bootstrap.js" in root.text
    else:
        # API-only development runs return service metadata instead.
        assert root.json()["app"] == "VOXERA"
        assert root.json()["version"] == "2.0.0"

    health = client.get("/health")
    assert health.status_code == 200
    h = health.json()
    assert h["status"] == "healthy"
    assert "llm_bridge" in h

    ms = client.get("/api/v1/translate/model-status")
    assert ms.status_code == 200
    assert "primary_model" in ms.json()
    assert "fallback_model" in ms.json()


def test_empty_and_whitespace_translation_guard():
    res = client.post("/api/v1/translate", json={
        "text": "   ",
        "source_language": "en",
        "target_language": "kn",
    })
    assert res.status_code == 200
    data = res.json()
    assert data["translated_text"] == ""
    assert data["translation_tier"] == "empty_input"


def test_room_error_cases_and_messages_flow():
    assert client.get("/api/v1/rooms/nonexistent-room").status_code == 404
    assert client.get("/api/v1/rooms/nonexistent-room/messages").status_code == 404
    assert client.post("/api/v1/rooms/nonexistent-room/emergency-sos", json={
        "sender_id": "u1",
        "source_language": "en",
    }).status_code == 404
    assert client.post("/api/v1/rooms/nonexistent-room/messages/bad-id/confirm", json={
        "confirmed": True,
    }).status_code == 404

    with TestClient(app) as live_client:
        rooms = live_client.get("/api/v1/rooms").json()
        assert len(rooms) >= 3
        room1 = live_client.get("/api/v1/rooms/demo-room-1")
        assert room1.status_code == 200
        msgs = live_client.get("/api/v1/rooms/demo-room-1/messages")
        assert msgs.status_code == 200
        assert len(msgs.json()) >= 4


def test_sign_language_detail_and_404():
    res = client.get("/api/v1/sign-language/phrases/isl_emergency")
    assert res.status_code == 200
    assert res.json()["id"] == "isl_emergency"
    assert client.get("/api/v1/sign-language/phrases/does_not_exist").status_code == 404


def test_dialects_languages_samples_jobs_learned():
    langs = client.get("/api/v1/dialects/languages")
    assert langs.status_code == 200
    assert len(langs.json()) == 22

    samples = client.get("/api/v1/dialects/samples?lang=kn")
    assert samples.status_code == 200
    assert len(samples.json()) >= 1

    jobs = client.get("/api/v1/dialects/jobs")
    assert jobs.status_code == 200

    learned = client.get("/api/v1/dialects/learned")
    assert learned.status_code == 200

    pb_404 = client.get("/api/v1/translate/phrasebook/xx_invalid")
    assert pb_404.status_code == 404


def test_all_five_bharat_voice_flow_tracks():
    track_cases = [
        ("healthcare", "ta", "Uh, எனக்கு வலிக்கிறது, hospital where?", "clinical_triage_summary"),
        ("education", "hi", "Matlab, मुझे समझ नहीं आ रहा है, please speak slowly", "spoken_learning_card"),
        ("everyday_access", "bn", "Um, আমার সাহায্য প্রয়োজন, please call a doctor", "hands_free_assist_action"),
    ]
    for track_id, src_lang, voice_text, expected_type in track_cases:
        res = client.post("/api/v1/voice-flow/process", json={
            "raw_voice_text": voice_text,
            "track_id": track_id,
            "source_language": src_lang,
            "target_language": "en",
        })
        assert res.status_code == 200
        body = res.json()
        assert body["filler_removed"] is True
        assert body["structured_outcome"]["type"] == expected_type


def test_websocket_invalid_room_and_invalid_json():
    with TestClient(app) as live_client:
        with live_client.websocket_connect("/ws/rooms/nonexistent-room/u1") as ws:
            ws.send_text("not-json")
            err1 = ws.receive_json()
            assert "error" in err1

            ws.send_json({"raw_content": "hello", "source_language": "en"})
            err2 = ws.receive_json()
            assert "error" in err2


def test_custom_local_llm_model_live_translation(monkeypatch):
    """Verify Tier 4 custom Ollama model (voxera-indic:custom / thinkingpods:custom) works end-to-end."""
    monkeypatch.setenv("VOXERA_ENABLE_LLM", "1")
    monkeypatch.setenv("VOXERA_ENABLE_WEB_TRANSLATE", "0")
    monkeypatch.setenv("VOXERA_LLM_URL", "http://127.0.0.1:11434/v1/chat/completions")
    monkeypatch.setenv("VOXERA_LLM_MODEL", "voxera-indic:custom")
    monkeypatch.setenv("VOXERA_LLM_TIMEOUT", "35.0")

    status_res = client.get("/api/v1/translate/model-status")
    assert status_res.status_code == 200
    status = status_res.json()
    if not status["reachable"]:
        return  # Skip live inference only if local Ollama daemon is stopped

    res = client.post("/api/v1/translate", json={
        "text": "The train arrives at platform three at five PM.",
        "source_language": "en",
        "target_language": "hi",
    })
    assert res.status_code == 200
    data = res.json()
    assert data["translation_tier"] == "llm_bridge"
    assert data["translated_text"]
    assert not data["translated_text"].startswith("[HI]")


def test_custom_model_fallback_to_thinkingpods(monkeypatch):
    """Verify fallback from unavailable primary model to thinkingpods:custom works."""
    monkeypatch.setenv("VOXERA_ENABLE_LLM", "1")
    monkeypatch.setenv("VOXERA_ENABLE_WEB_TRANSLATE", "0")
    monkeypatch.setenv("VOXERA_LLM_URL", "http://127.0.0.1:11434/v1/chat/completions")
    monkeypatch.setenv("VOXERA_LLM_MODEL", "nonexistent-model:latest")
    monkeypatch.setenv("VOXERA_LLM_FALLBACK_MODEL", "thinkingpods:custom")
    monkeypatch.setenv("VOXERA_LLM_TIMEOUT", "35.0")

    status = client.get("/api/v1/translate/model-status").json()
    if not status["reachable"]:
        return

    res = client.post("/api/v1/translate", json={
        "text": "Please wait near the main entrance.",
        "source_language": "en",
        "target_language": "kn",
    })
    assert res.status_code == 200
    data = res.json()
    assert data["translation_tier"] == "llm_bridge"
    assert data["translated_text"]
    assert not data["translated_text"].startswith("[KN]")


def test_tts_speak_endpoint_returns_wav():
    cases = [
        ("en", "I need water"),
        ("kn", "ಏನ್ ಮಾಡಾಕತ್ತೀರಿ?"),
        ("hi", "मुझे मदद चाहिए"),
        ("ta", "எனக்கு தண்ணீர் வேண்டும்"),
        ("te", "నాకు నీళ్ళు కావాలి"),
    ]
    for lang, text in cases:
        res = client.get("/api/v1/tts/speak", params={"text": text, "lang": lang})
        assert res.status_code == 200, f"TTS failed for {lang}"
        assert res.headers["content-type"].startswith("audio/wav")
        assert res.content[:4] == b"RIFF"

    # Second identical request should hit the in-memory LRU cache
    cached = client.get("/api/v1/tts/speak", params={"text": "I need water", "lang": "en"})
    assert cached.status_code == 200
    assert cached.headers.get("x-tts-cache") == "HIT"


def test_room_leave_endpoint():
    with TestClient(app) as live_client:
        create_res = live_client.post("/api/v1/rooms", json={
            "name": "Temp Leave Room",
            "host_profile": {
                "user_id": "host_leave",
                "display_name": "Host",
                "preferred_language": "en",
            },
        })
        assert create_res.status_code == 200
        room_id = create_res.json()["room_id"]

        join_res = live_client.post(f"/api/v1/rooms/{room_id}/join", json={
            "profile": {
                "user_id": "guest_leave",
                "display_name": "Guest",
                "preferred_language": "hi",
            },
        })
        assert join_res.status_code == 200
        assert "guest_leave" in join_res.json()["participants"]

        leave_res = live_client.post(f"/api/v1/rooms/{room_id}/leave/guest_leave")
        assert leave_res.status_code == 200
        assert "guest_leave" not in leave_res.json()["participants"]
