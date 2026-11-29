from fastapi import APIRouter, HTTPException
from typing import List, Optional
from pydantic import BaseModel
from ..models.schemas import (
    RoomCreate,
    RoomState,
    JoinRoomRequest,
    IncomingMessage,
    CanonicalMessage,
    ClarificationRequest,
    Modality,
)
from ..services.engine import engine_instance
from .websockets import manager


class EmergencySOSRequest(BaseModel):
    sender_id: str
    source_language: str = "en"
    emergency_type: str = "medical"  # medical, ambulance, police, general
    details: Optional[str] = None

router = APIRouter(prefix="/api/v1/rooms", tags=["Rooms"])


@router.get("", response_model=List[RoomState])
def list_rooms():
    return list(engine_instance.rooms.values())


@router.post("", response_model=RoomState)
def create_room(payload: RoomCreate):
    room = engine_instance.create_room(name=payload.name, host=payload.host_profile)
    return room


@router.get("/{room_id}", response_model=RoomState)
def get_room(room_id: str):
    room = engine_instance.get_room(room_id)
    if not room:
        raise HTTPException(status_code=404, detail="Room not found")
    return room


@router.post("/{room_id}/join", response_model=RoomState)
def join_room(room_id: str, payload: JoinRoomRequest):
    room = engine_instance.join_room(room_id, payload.profile)
    if not room:
        raise HTTPException(status_code=404, detail="Room not found")
    return room


@router.post("/{room_id}/leave/{user_id}", response_model=RoomState)
def leave_room(room_id: str, user_id: str):
    room = engine_instance.leave_room(room_id, user_id)
    if not room:
        raise HTTPException(status_code=404, detail="Room or participant not found")
    return room


@router.get("/{room_id}/messages", response_model=List[CanonicalMessage])
def get_room_messages(room_id: str):
    if room_id not in engine_instance.message_history:
        raise HTTPException(status_code=404, detail="Room not found")
    return engine_instance.message_history[room_id]


@router.post("/{room_id}/messages", response_model=CanonicalMessage)
async def post_message(room_id: str, message: IncomingMessage):
    if room_id not in engine_instance.rooms:
        raise HTTPException(status_code=404, detail="Room not found")
    if room_id != message.room_id:
        message.room_id = room_id
    canonical = engine_instance.process_and_route_message(message)
    await manager.broadcast(room_id, canonical.model_dump())
    return canonical


@router.post("/{room_id}/messages/{message_id}/confirm", response_model=CanonicalMessage)
async def confirm_message(room_id: str, message_id: str, req: ClarificationRequest):
    canonical = engine_instance.confirm_message(
        room_id=room_id,
        message_id=message_id,
        corrected_text=req.corrected_text,
        confirmed=req.confirmed,
    )
    if not canonical:
        raise HTTPException(status_code=404, detail="Message or room not found")
    await manager.broadcast(room_id, canonical.model_dump())
    return canonical


@router.post("/{room_id}/emergency-sos", response_model=CanonicalMessage)
async def trigger_emergency_sos(room_id: str, req: EmergencySOSRequest):
    if room_id not in engine_instance.rooms:
        raise HTTPException(status_code=404, detail="Room not found")

    sos_map = {
        "medical": ("I am in pain and need help. Call an ambulance", ["warning", "healing", "emergency"]),
        "ambulance": ("Call an ambulance", ["warning", "emergency"]),
        "police": ("Please call the police", ["warning", "front_hand"]),
        "general": ("Emergency! I need help", ["warning", "front_hand"]),
    }
    base_text, symbols = sos_map.get(req.emergency_type, sos_map["general"])
    content = f"{base_text}: {req.details}" if req.details else base_text

    incoming = IncomingMessage(
        room_id=room_id,
        sender_id=req.sender_id,
        raw_content=content,
        source_language="en",
        source_modality=Modality.AAC,
        aac_symbols=symbols,
        is_confirmed=True,
        confidence_score=1.0,
    )
    canonical = engine_instance.process_and_route_message(incoming)
    await manager.broadcast(room_id, canonical.model_dump())
    return canonical
