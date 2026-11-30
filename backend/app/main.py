"""
VOXERA - An Adaptive, Multimodal Communication Platform
FastAPI Backend Application
"""
from contextlib import asynccontextmanager
import os
import re
import time
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from .routers import rooms, translation, sign_language, websockets, dialects, voice_flow, tts
from .models.schemas import CommunicationProfile, IncomingMessage, Modality, OutputModality
from .services.engine import engine_instance


def _seed_demo_rooms() -> None:
    if "demo-room-1" not in engine_instance.rooms:
        host_profile = CommunicationProfile(
            user_id="user_a_kannada",
            display_name="Ravi (Kannada)",
            preferred_language="kn",
            preferred_dialect="Standard Bangalore / Mysore",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        room1 = engine_instance.create_room(
            name="Bengaluru Multimodal Confluence",
            host=host_profile,
            room_id="demo-room-1",
        )
        person_b = CommunicationProfile(
            user_id="user_b_english",
            display_name="Sarah (English)",
            preferred_language="en",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        person_c = CommunicationProfile(
            user_id="user_c_aac",
            display_name="Kiran (AAC Non-speaking)",
            preferred_language="en",
            input_method=Modality.AAC,
            output_method=OutputModality.AAC_VISUAL,
            high_contrast=True,
            scanning_speed_ms=1200,
        )
        person_d = CommunicationProfile(
            user_id="user_d_isl",
            display_name="Priya (ISL Signer)",
            preferred_language="kn",
            input_method=Modality.SIGN_LANGUAGE,
            output_method=OutputModality.SIGN_VIDEO,
        )
        engine_instance.join_room(room1.room_id, person_b)
        engine_instance.join_room(room1.room_id, person_c)
        engine_instance.join_room(room1.room_id, person_d)

        if not engine_instance.message_history.get(room1.room_id):
            engine_instance.process_and_route_message(IncomingMessage(
                room_id=room1.room_id,
                sender_id=host_profile.user_id,
                source_language="kn",
                source_modality=Modality.SPEECH,
                raw_content="ನಮಸ್ಕಾರ! ಎಲ್ಲರಿಗೂ ಸ್ವಾಗತ. ನಿಮಗೆ ನೀರು ಬೇಕೇ?",
                is_confirmed=True,
            ))
            engine_instance.process_and_route_message(IncomingMessage(
                room_id=room1.room_id,
                sender_id=person_b.user_id,
                source_language="en",
                source_modality=Modality.SPEECH,
                raw_content="Hello Ravi! Yes, please give me some water.",
                is_confirmed=True,
            ))
            engine_instance.process_and_route_message(IncomingMessage(
                room_id=room1.room_id,
                sender_id=person_c.user_id,
                source_language="en",
                source_modality=Modality.AAC,
                raw_content="I need water",
                aac_symbols=["water_drop", "front_hand"],
                is_confirmed=True,
            ))
            engine_instance.process_and_route_message(IncomingMessage(
                room_id=room1.room_id,
                sender_id=person_d.user_id,
                source_language="kn",
                source_modality=Modality.SIGN_LANGUAGE,
                raw_content="ಧನ್ಯವಾದಗಳು",
                is_confirmed=True,
            ))

    if "room-hospital-er" not in engine_instance.rooms:
        doc_profile = CommunicationProfile(
            user_id="doc_sharma",
            display_name="Dr. Sharma (Chief Medical)",
            preferred_language="hi",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        room2 = engine_instance.create_room(
            name="Apollo Hospital ER & Triage Room",
            host=doc_profile,
            room_id="room-hospital-er",
        )
        patient_aac = CommunicationProfile(
            user_id="patient_aac_1",
            display_name="Dev (Non-verbal Patient)",
            preferred_language="en",
            input_method=Modality.AAC,
            output_method=OutputModality.AAC_VISUAL,
        )
        nurse_kn = CommunicationProfile(
            user_id="nurse_radha",
            display_name="Nurse Radha (Kannada)",
            preferred_language="kn",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        engine_instance.join_room(room2.room_id, patient_aac)
        engine_instance.join_room(room2.room_id, nurse_kn)
        if not engine_instance.message_history.get(room2.room_id):
            engine_instance.process_and_route_message(IncomingMessage(
                room_id=room2.room_id,
                sender_id=patient_aac.user_id,
                source_language="en",
                source_modality=Modality.AAC,
                raw_content="I have severe pain and need help",
                aac_symbols=["healing", "front_hand"],
                is_confirmed=True,
            ))

    if "room-dharwad-circle" not in engine_instance.rooms:
        dharwad_host = CommunicationProfile(
            user_id="user_dharwad_basava",
            display_name="Basavaraj (Dharwad)",
            preferred_language="kn",
            preferred_dialect="North Karnataka (Hubli / Dharwad / Belagavi)",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        room3 = engine_instance.create_room(
            name="Hubli-Dharwad Bhasha Koota",
            host=dharwad_host,
            room_id="room-dharwad-circle",
        )
        bhojpuri_user = CommunicationProfile(
            user_id="user_bhojpuri_munna",
            display_name="Munna Lal (Bhojpuri)",
            preferred_language="hi",
            preferred_dialect="Bhojpuri",
            input_method=Modality.SPEECH,
            output_method=OutputModality.SPEECH_AND_TEXT,
        )
        engine_instance.join_room(room3.room_id, bhojpuri_user)


@asynccontextmanager
async def lifespan(app: FastAPI):
    _seed_demo_rooms()
    print(f"VOXERA Engine ready. Loaded {len(engine_instance.rooms)} active multimodal rooms.")
    # Preload the local ASR model on a background thread so the first mic tap
    # transcribes in ~1s instead of ~15s while the checkpoint downloads/loads.
    if os.environ.get("VOXERA_PRELOAD_WHISPER", "0") == "1":
        import threading
        threading.Thread(target=tts.warmup_whisper, daemon=True).start()
    yield


app = FastAPI(
    title="VOXERA Adaptive Multimodal Communication API",
    description="Adaptive Conversation Engine connecting speech, AAC, sign language, and multilingual participants across all 22 Scheduled Indian Languages.",
    version="2.0.0",
    lifespan=lifespan,
)

# Same-origin web deployments do not need CORS. Native/local clients can
# explicitly add trusted origins through VOXERA_CORS_ORIGINS.
_cors_origins = [
    origin.strip()
    for origin in os.environ.get(
        "VOXERA_CORS_ORIGINS",
        "http://localhost:8080,http://127.0.0.1:8080",
    ).split(",")
    if origin.strip()
]
# GitHub Pages builds (e.g. https://bezaleelpaul.github.io/voxera/) call the
# Render API cross-origin, so allow project Pages origins without weakening
# the explicit allow-list used by native and local clients.
_cors_origin_regex = os.environ.get(
    "VOXERA_CORS_ORIGIN_REGEX",
    r"https://[a-zA-Z0-9-]+\.github\.io",
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=_cors_origins,
    allow_origin_regex=_cors_origin_regex or None,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)

# Include Routers
app.include_router(rooms.router)
app.include_router(translation.router)
app.include_router(sign_language.router)
app.include_router(websockets.router)
app.include_router(dialects.router)
app.include_router(voice_flow.router)
app.include_router(tts.router)


@app.middleware("http")
async def add_process_time_header(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    elapsed_ms = (time.perf_counter() - start) * 1000.0
    response.headers["X-Process-Time-Ms"] = f"{elapsed_ms:.1f}"
    return response


# --- Static asset caching -------------------------------------------------
# Flutter's release build ships a large CanvasKit wasm bundle and a few MB of
# JavaScript. Without Cache-Control headers the browser re-downloads them on
# every visit and Cloudflare cannot edge-cache them. Entry points must stay
# revalidated so a new deploy is picked up immediately; content-hashed assets
# can be cached forever.
_NO_CACHE_PATHS = {
    "/",
    "/index.html",
    "/flutter_service_worker.js",
    "/flutter_bootstrap.js",
    "/flutter.js",
    "/main.dart.js",
    "/manifest.json",
    "/version.json",
    "/assets/AssetManifest.bin",
    "/assets/AssetManifest.bin.json",
    "/assets/FontManifest.json",
    "/assets/NOTICES",
}
_STATIC_PREFIXES = ("/assets/", "/canvaskit/", "/icons/")
_HASHED_ASSET = re.compile(r"[-.][0-9a-f]{8,}\.(?:js|json|wasm|css|png|jpe?g|gif|svg|webp|woff2?|ttf|otf|bin)$", re.IGNORECASE)


@app.middleware("http")
async def add_static_cache_headers(request: Request, call_next):
    response = await call_next(request)
    if request.method not in ("GET", "HEAD"):
        return response

    path = request.url.path
    if "cache-control" not in response.headers:
        if path == "/health":
            # Never let a CDN/browser answer the readiness probe from cache:
            # the keep-alive ping must actually reach the socket to keep the
            # free Render instance warm.
            response.headers["Cache-Control"] = "no-store"
        elif path in _NO_CACHE_PATHS:
            response.headers["Cache-Control"] = "no-cache"
        elif _HASHED_ASSET.search(path):
            response.headers["Cache-Control"] = "public, max-age=31536000, immutable"
        elif path.startswith(_STATIC_PREFIXES):
            response.headers["Cache-Control"] = "public, max-age=86400"

    # Keep compressed/uncompressed variants correctly separated at the CDN.
    if request.method == "GET":
        response.headers.add_vary_header("Accept-Encoding")
    return response


_WEB_BUILD_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(__file__))),
    "frontend", "build", "web",
)
if os.path.isdir(_WEB_BUILD_DIR):
    app.mount("/app", StaticFiles(directory=_WEB_BUILD_DIR, html=True), name="voxera_web_alias")

@app.get("/")
def read_root():
    index_file = os.path.join(_WEB_BUILD_DIR, "index.html")
    if os.path.isfile(index_file):
        return FileResponse(index_file)
    return {
        "app": "VOXERA",
        "tagline": "Every voice. Every language. Every way of communicating.",
        "status": "online",
        "version": "2.0.0",
        "hint": "Build the Flutter web client to serve the main application at this address."
    }

@app.get("/health")
def health_check():
    from .services.translation import TranslationService
    return {
        "status": "healthy",
        "engine": "active",
        "active_rooms": len(engine_instance.rooms),
        "llm_bridge": TranslationService.get_llm_status(),
    }

# Mount the Flutter asset server last so API routes and /health keep priority.
if os.path.isdir(_WEB_BUILD_DIR):
    app.mount("/", StaticFiles(directory=_WEB_BUILD_DIR, html=True), name="voxera_web")
