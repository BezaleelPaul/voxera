from fastapi import APIRouter
from pydantic import BaseModel
from ..services.voice_flow import BHARAT_TRACKS, VoiceFlowService

router = APIRouter(prefix="/api/v1/voice-flow", tags=["India Runs on Voice"])


class VoiceFlowRequest(BaseModel):
    raw_voice_text: str
    track_id: str = "civic"
    source_language: str = "kn"
    target_language: str = "en"


@router.get("/tracks")
def list_bharat_tracks():
    return BHARAT_TRACKS


@router.post("/process")
def process_voice_flow(req: VoiceFlowRequest):
    return VoiceFlowService.process_track_voice(
        raw_voice_text=req.raw_voice_text,
        track_id=req.track_id,
        source_language=req.source_language,
        target_language=req.target_language,
    )
