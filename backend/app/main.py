"""
VOXERA - An Adaptive, Multimodal Communication Platform
FastAPI Backend Application
"""
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .routers import rooms, translation, sign_language, websockets, dialects, voice_flow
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
    yield


app = FastAPI(
    title="VOXERA Adaptive Multimodal Communication API",
    description="Adaptive Conversation Engine connecting speech, AAC, sign language, and multilingual participants across all 22 Scheduled Indian Languages.",
    version="2.0.0",
    lifespan=lifespan,
)

# Enable CORS for Flutter Android, Desktop, and Web
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include Routers
app.include_router(rooms.router)
app.include_router(translation.router)
app.include_router(sign_language.router)
app.include_router(websockets.router)
app.include_router(dialects.router)
app.include_router(voice_flow.router)

@app.get("/")
def read_root():
    return {
        "app": "VOXERA",
        "tagline": "Every voice. Every language. Every way of communicating.",
        "status": "online",
        "version": "1.0.0"
    }

@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "engine": "active",
        "active_rooms": len(engine_instance.rooms)
    }
