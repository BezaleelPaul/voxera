"""
VOXERA SQLite Persistence Layer
Thread-safe, WAL-backed storage for rooms, participants, canonical messages,
community dialect samples, learned dialect mappings, and training jobs.
"""
import json
import os
import sqlite3
import threading
from typing import Dict, List, Optional


class VoxeraStorage:
    def __init__(self, db_path: Optional[str] = None):
        if db_path is None:
            db_path = os.environ.get("VOXERA_DB_PATH")
            if not db_path:
                if os.environ.get("VERCEL"):
                    # Vercel Functions have a read-only filesystem except /tmp;
                    # fall back to an in-memory database (re-seeded per boot).
                    db_path = ":memory:"
                else:
                    db_path = os.path.join(
                        os.path.dirname(os.path.dirname(os.path.dirname(__file__))),
                        "voxera.db",
                    )
        self.db_path = db_path
        self._lock = threading.RLock()
        self._conn = sqlite3.connect(self.db_path, check_same_thread=False)
        self._conn.row_factory = sqlite3.Row
        self._init_schema()

    def _init_schema(self) -> None:
        with self._lock:
            cur = self._conn.cursor()
            if self.db_path != ":memory:":
                cur.execute("PRAGMA journal_mode=WAL;")
            cur.execute("PRAGMA foreign_keys=ON;")
            cur.executescript(
                """
                CREATE TABLE IF NOT EXISTS rooms (
                    room_id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    participants_json TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS messages (
                    id TEXT PRIMARY KEY,
                    room_id TEXT NOT NULL,
                    timestamp TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE CASCADE
                );
                CREATE INDEX IF NOT EXISTS idx_messages_room_ts
                    ON messages(room_id, timestamp);

                CREATE TABLE IF NOT EXISTS dialect_samples (
                    id TEXT PRIMARY KEY,
                    base_language TEXT NOT NULL,
                    dialect_name TEXT NOT NULL,
                    standard_text TEXT NOT NULL,
                    dialect_text TEXT NOT NULL,
                    audio_sample_url TEXT,
                    contributor_name TEXT NOT NULL,
                    timestamp TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS learned_dialects (
                    dialect_text_norm TEXT PRIMARY KEY,
                    dialect_text TEXT NOT NULL,
                    standard_text TEXT NOT NULL,
                    canonical_key TEXT,
                    base_language TEXT NOT NULL,
                    dialect_name TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS training_jobs (
                    job_id TEXT PRIMARY KEY,
                    payload_json TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS translation_feedback (
                    id TEXT PRIMARY KEY,
                    original_text TEXT NOT NULL,
                    detected_language TEXT NOT NULL,
                    manual_source_language TEXT,
                    target_language TEXT NOT NULL,
                    translated_text TEXT NOT NULL,
                    intended INTEGER NOT NULL,
                    created_at TEXT NOT NULL
                );
                """
            )
            self._conn.commit()

    def save_room(self, room_dict: dict) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO rooms (room_id, name, created_at, participants_json)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(room_id) DO UPDATE SET
                    name = excluded.name,
                    participants_json = excluded.participants_json
                """,
                (
                    room_dict["room_id"],
                    room_dict["name"],
                    room_dict["created_at"],
                    json.dumps(room_dict.get("participants", {}), ensure_ascii=False),
                ),
            )
            self._conn.commit()

    def get_room(self, room_id: str) -> Optional[dict]:
        with self._lock:
            row = self._conn.execute(
                "SELECT room_id, name, created_at, participants_json FROM rooms WHERE room_id = ?",
                (room_id,),
            ).fetchone()
            if not row:
                return None
            return {
                "room_id": row["room_id"],
                "name": row["name"],
                "created_at": row["created_at"],
                "participants": json.loads(row["participants_json"]),
            }

    def list_rooms(self) -> List[dict]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT room_id, name, created_at, participants_json FROM rooms ORDER BY created_at ASC"
            ).fetchall()
            return [
                {
                    "room_id": row["room_id"],
                    "name": row["name"],
                    "created_at": row["created_at"],
                    "participants": json.loads(row["participants_json"]),
                }
                for row in rows
            ]

    def save_message(self, msg_dict: dict) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO messages (id, room_id, timestamp, payload_json)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    payload_json = excluded.payload_json
                """,
                (
                    msg_dict["id"],
                    msg_dict["room_id"],
                    msg_dict["timestamp"],
                    json.dumps(msg_dict, ensure_ascii=False),
                ),
            )
            self._conn.commit()

    def get_messages(self, room_id: str) -> List[dict]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT payload_json FROM messages WHERE room_id = ? ORDER BY timestamp ASC",
                (room_id,),
            ).fetchall()
            return [json.loads(r["payload_json"]) for r in rows]

    def get_message(self, room_id: str, message_id: str) -> Optional[dict]:
        with self._lock:
            row = self._conn.execute(
                "SELECT payload_json FROM messages WHERE room_id = ? AND id = ?",
                (room_id, message_id),
            ).fetchone()
            return json.loads(row["payload_json"]) if row else None

    def save_dialect_sample(self, sample_dict: dict) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT OR REPLACE INTO dialect_samples
                (id, base_language, dialect_name, standard_text, dialect_text,
                 audio_sample_url, contributor_name, timestamp)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    sample_dict["id"],
                    sample_dict["base_language"],
                    sample_dict["dialect_name"],
                    sample_dict["standard_text"],
                    sample_dict["dialect_text"],
                    sample_dict.get("audio_sample_url"),
                    sample_dict["contributor_name"],
                    sample_dict["timestamp"],
                ),
            )
            self._conn.commit()

    def list_dialect_samples(self) -> List[dict]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT * FROM dialect_samples ORDER BY timestamp ASC"
            ).fetchall()
            return [dict(r) for r in rows]

    def save_learned_dialect(
        self,
        dialect_text: str,
        standard_text: str,
        canonical_key: Optional[str],
        base_language: str,
        dialect_name: str,
        updated_at: str,
    ) -> None:
        norm = " ".join(dialect_text.strip().lower().split())
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO learned_dialects
                (dialect_text_norm, dialect_text, standard_text, canonical_key,
                 base_language, dialect_name, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(dialect_text_norm) DO UPDATE SET
                    standard_text = excluded.standard_text,
                    canonical_key = excluded.canonical_key,
                    updated_at = excluded.updated_at
                """,
                (
                    norm,
                    dialect_text.strip(),
                    standard_text.strip(),
                    canonical_key,
                    base_language,
                    dialect_name,
                    updated_at,
                ),
            )
            self._conn.commit()

    def get_learned_dialects(self) -> Dict[str, dict]:
        with self._lock:
            rows = self._conn.execute("SELECT * FROM learned_dialects").fetchall()
            return {r["dialect_text_norm"]: dict(r) for r in rows}

    def save_training_job(self, job_dict: dict) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT OR REPLACE INTO training_jobs (job_id, payload_json, created_at)
                VALUES (?, ?, ?)
                """,
                (
                    job_dict["job_id"],
                    json.dumps(job_dict, ensure_ascii=False),
                    job_dict["created_at"],
                ),
            )
            self._conn.commit()

    def list_training_jobs(self) -> List[dict]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT payload_json FROM training_jobs ORDER BY created_at DESC"
            ).fetchall()
            return [json.loads(r["payload_json"]) for r in rows]

    def save_translation_feedback(self, item: dict) -> None:
        with self._lock:
            self._conn.execute(
                """
                INSERT OR REPLACE INTO translation_feedback (
                    id, original_text, detected_language, manual_source_language,
                    target_language, translated_text, intended, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    item["id"],
                    item["original_text"],
                    item["detected_language"],
                    item.get("manual_source_language"),
                    item["target_language"],
                    item["translated_text"],
                    1 if item["intended"] else 0,
                    item["created_at"],
                ),
            )
            self._conn.commit()

    def list_translation_feedback(self, limit: int = 100) -> List[dict]:
        with self._lock:
            rows = self._conn.execute(
                "SELECT * FROM translation_feedback ORDER BY created_at DESC LIMIT ?",
                (limit,),
            ).fetchall()
            result = []
            for r in rows:
                d = dict(r)
                d["intended"] = bool(d["intended"])
                result.append(d)
            return result
