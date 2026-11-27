import json
from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from typing import Dict, Set
from ..models.schemas import IncomingMessage
from ..services.engine import engine_instance

router = APIRouter(tags=["WebSockets"])

class ConnectionManager:
    def __init__(self):
        # room_id -> set of active WebSockets
        self.active_rooms: Dict[str, Set[WebSocket]] = {}

    async def connect(self, room_id: str, websocket: WebSocket):
        await websocket.accept()
        if room_id not in self.active_rooms:
            self.active_rooms[room_id] = set()
        self.active_rooms[room_id].add(websocket)

    def disconnect(self, room_id: str, websocket: WebSocket):
        if room_id in self.active_rooms:
            self.active_rooms[room_id].discard(websocket)
            if not self.active_rooms[room_id]:
                del self.active_rooms[room_id]

    async def broadcast(self, room_id: str, message_dict: dict):
        if room_id in self.active_rooms:
            payload_str = json.dumps(message_dict)
            for connection in list(self.active_rooms[room_id]):
                try:
                    await connection.send_text(payload_str)
                except Exception:
                    self.disconnect(room_id, connection)

manager = ConnectionManager()

@router.websocket("/ws/rooms/{room_id}/{user_id}")
async def websocket_endpoint(websocket: WebSocket, room_id: str, user_id: str):
    await manager.connect(room_id, websocket)
    try:
        while True:
            data = await websocket.receive_text()
            try:
                payload = json.loads(data)
                if room_id not in engine_instance.rooms:
                    await websocket.send_text(json.dumps({"error": f"Room '{room_id}' not found"}))
                    continue
                # Map incoming JSON into IncomingMessage
                incoming = IncomingMessage(
                    room_id=room_id,
                    sender_id=user_id,
                    raw_content=payload.get("raw_content", ""),
                    source_language=payload.get("source_language", "en"),
                    source_modality=payload.get("source_modality", "text"),
                    aac_symbols=payload.get("aac_symbols", []),
                    is_confirmed=payload.get("is_confirmed", True),
                    confidence_score=payload.get("confidence_score", 1.0)
                )
                canonical = engine_instance.process_and_route_message(incoming)
                # Broadcast canonical routing to everyone in the room
                await manager.broadcast(room_id, canonical.model_dump())
            except Exception as e:
                await websocket.send_text(json.dumps({"error": f"Invalid message format: {str(e)}"}))
    except WebSocketDisconnect:
        manager.disconnect(room_id, websocket)
