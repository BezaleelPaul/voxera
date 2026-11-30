import math
import os
import shutil
import subprocess
import tempfile
import threading
import urllib.parse
import urllib.request
from collections import OrderedDict
from typing import Dict, Tuple
from fastapi import APIRouter, File, HTTPException, Query, UploadFile
from fastapi.responses import Response

from ..services.speech_matcher import SpeechMatcher

router = APIRouter(prefix="/api/v1/tts", tags=["Text-to-Speech"])
_AUDIO_CACHE: "OrderedDict[Tuple[str, str], bytes]" = OrderedDict()
_AUDIO_CACHE_MAX = 128

_DEFAULT_PIPER_BIN = shutil.which("piper") or "/home/bezaleelpaul/.local/bin/piper"
_DEFAULT_PIPER_MODEL = os.environ.get(
    "VOXERA_PIPER_MODEL",
    "/home/bezaleelpaul/.gemini/antigravity-cli/brain/3ea3fdc6-c390-4e77-8a4c-e9bb633cfb3d/scratch/voxera-video/piper-voice/en_US-lessac-medium.onnx",
)

# Meta MMS-TTS neural VITS models for natural local Indic pronunciation
_MMS_INDIC_MODELS: Dict[str, str] = {
    "kn": "facebook/mms-tts-kan",
    "hi": "facebook/mms-tts-hin",
    "ta": "facebook/mms-tts-tam",
    "te": "facebook/mms-tts-tel",
    "ml": "facebook/mms-tts-mal",
    "mr": "facebook/mms-tts-mar",
    "bn": "facebook/mms-tts-ben",
    "gu": "facebook/mms-tts-guj",
    "pa": "facebook/mms-tts-pan",
    "or": "facebook/mms-tts-ory",
    "as": "facebook/mms-tts-asm",
    "ne": "facebook/mms-tts-nep",
}

_ESPEAK_LANG_MAP = {
    "en": "en",
    "kn": "kn",
    "hi": "hi",
    "ta": "ta",
    "te": "te",
    "ml": "ml",
    "mr": "mr",
    "bn": "bn",
    "gu": "gu",
    "pa": "pa",
    "or": "or",
    "as": "as",
    "ur": "ur",
    "ne": "ne",
    "sa": "hi",
    "kok": "hi",
    "mai": "hi",
    "doi": "hi",
    "ks": "ur",
    "sd": "sd",
}

_MMS_CACHE: Dict[str, Tuple[object, object]] = {}
_WHISPER_MODEL = None
_WHISPER_LOCK = threading.Lock()


def _get_whisper_model():
    global _WHISPER_MODEL
    if _WHISPER_MODEL is None:
        from faster_whisper import WhisperModel
        # `small` is noticeably better than `base`/`tiny` on Indian accents and
        # code-switched speech.  Fall back to `base` if the machine is tight.
        model_name = os.environ.get("VOXERA_WHISPER_MODEL", "small")
        try:
            _WHISPER_MODEL = WhisperModel(
                model_name,
                device="cpu",
                compute_type="int8",
                cpu_threads=max(1, min(4, os.cpu_count() or 2)),
            )
        except Exception:
            _WHISPER_MODEL = WhisperModel(
                "base",
                device="cpu",
                compute_type="int8",
                cpu_threads=max(1, min(4, os.cpu_count() or 2)),
            )
    return _WHISPER_MODEL


def warmup_whisper() -> None:
    """Preload the ASR model in the background so the first tap is fast."""
    try:
        _get_whisper_model()
    except Exception:
        pass


_SUPPORTED_STT_LANGS = {
    "en", "kn", "hi", "ta", "te", "ml", "mr", "bn", "gu", "pa", "ur", "ne",
    "as", "or", "sa", "sd",
}


@router.post("/transcribe")
async def transcribe_audio(
    file: UploadFile = File(...),
    lang: str = Query("auto", description="ISO language hint or 'auto' for automatic detection"),
):
    """Transcribe recorded WAV/audio and normalise accents/slang to an intent."""
    data = await file.read()
    if not data or len(data) < 100:
        raise HTTPException(status_code=400, detail="Audio file is empty")

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp.write(data)
        tmp_path = tmp.name

    try:
        model = _get_whisper_model()
        lang_hint = lang.lower().split("-")[0].split("_")[0]
        if lang_hint == "auto" or lang_hint not in _SUPPORTED_STT_LANGS:
            lang_hint = None

        # faster-whisper is not thread-safe; serialise access to the model.
        with _WHISPER_LOCK:
            segments, info = model.transcribe(
                tmp_path,
                language=lang_hint,
                vad_filter=True,
                beam_size=5,
                temperature=0.0,
                condition_on_previous_text=False,
                # Reject near-silent / background-only audio instead of
                # returning a hallucinated sentence.
                no_speech_threshold=0.6,
                language_detection_threshold=0.5,
            )
            segment_list = list(segments)

        text = " ".join(
            seg.text.strip() for seg in segment_list if seg.text.strip()
        ).strip()
        detected = getattr(info, "language", None) or lang_hint or "en"

        probabilities = [
            math.exp(seg.avg_logprob)
            for seg in segment_list
            if getattr(seg, "avg_logprob", None) is not None
        ]
        confidence = (
            round(sum(probabilities) / len(probabilities), 3)
            if probabilities
            else 0.0
        )

        match = SpeechMatcher.match(text, detected)
        alternatives = [
            {
                "text": item.phrase,
                "intent": item.canonical_key,
                "score": item.score,
            }
            for item in match.matches[1:4]
            if item.canonical_key
        ]
        return {
            "text": text,
            "raw_text": text,
            "normalized_text": match.normalized_text if match.confident else text,
            "language": detected,
            "canonical_key": match.canonical_key if match.confident else None,
            "match_score": round(match.score, 3) if match.confident else 0.0,
            "confidence": confidence,
            "alternatives": alternatives,
        }
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Transcription failed: {exc}")
    finally:
        if os.path.exists(tmp_path):
            os.remove(tmp_path)


def _prepare_tts_text(text: str, lang_code: str) -> str:
    """Clean punctuation & normalize colloquial endings for clearer neural TTS articulation."""
    cleaned = " ".join(text.strip().split())
    if lang_code != "en":
        # Strip trailing ?/! that can cause VITS to clip final slang syllables
        cleaned = cleaned.rstrip("?!।.").strip()
    return cleaned or text.strip()


_GOOGLE_TTS_LANGS = {
    "en": "en-in",
    "kn": "kn",
    "hi": "hi",
    "ta": "ta",
    "te": "te",
    "ml": "ml",
    "mr": "mr",
    "bn": "bn",
    "gu": "gu",
    "pa": "pa",
    "ur": "ur",
    "ne": "ne",
    "sd": "sd",
    # Closest supported neural voice for languages Google TTS omits.
    "ks": "ur",
    "doi": "hi",
    "kok": "mr",
    "mai": "hi",
    "brx": "hi",
    "mni": "bn",
    "sat": "or",
}


def _try_google_indian_tts(text: str, lang_code: str, out_mp3_path: str) -> bool:
    """Fetch natural Indian-accented neural speech from Google TTS (online primary)."""
    if os.environ.get("VOXERA_OFFLINE", "0") == "1":
        return False
    tl = _GOOGLE_TTS_LANGS.get(lang_code)
    if not tl:
        return False
    try:
        q = urllib.parse.quote(text[:200])
        url = f"https://translate.google.com/translate_tts?ie=UTF-8&client=tw-ob&tl={tl}&q={q}"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=3.0) as resp:
            if resp.status == 200:
                data = resp.read()
                if len(data) > 512:
                    with open(out_mp3_path, "wb") as f:
                        f.write(data)
                    return True
    except Exception:
        pass
    return False


def _try_mms_indic_tts(text: str, lang_code: str, out_path: str) -> bool:
    """Synthesize natural neural Indic speech using Meta MMS-TTS (VitsModel)."""
    repo_id = _MMS_INDIC_MODELS.get(lang_code)
    if not repo_id:
        return False
    try:
        import numpy as np
        import scipy.io.wavfile
        import torch
        from transformers import AutoTokenizer, VitsModel

        if repo_id not in _MMS_CACHE:
            model = VitsModel.from_pretrained(repo_id, local_files_only=os.environ.get("VOXERA_OFFLINE", "0") == "1")
            tok = AutoTokenizer.from_pretrained(repo_id, local_files_only=os.environ.get("VOXERA_OFFLINE", "0") == "1")
            model.speaking_rate = 0.90
            model.noise_scale = 0.45
            _MMS_CACHE[repo_id] = (model, tok)

        model, tok = _MMS_CACHE[repo_id]
        tts_text = _prepare_tts_text(text, lang_code)
        inputs = tok(tts_text, return_tensors="pt")
        with torch.no_grad():
            wav = model(**inputs).waveform[0].cpu().numpy()
        wav_i16 = (np.clip(wav, -1.0, 1.0) * 32767).astype(np.int16)
        scipy.io.wavfile.write(out_path, model.config.sampling_rate, wav_i16)
        return True
    except Exception:
        return False


def _master_voice_wav(raw_path: str, out_path: str) -> bool:
    """Apply broadcast voice EQ, gentle compression, and loudness normalization."""
    if not shutil.which("ffmpeg"):
        return False
    try:
        subprocess.run(
            [
                "ffmpeg", "-y", "-i", raw_path,
                "-af", (
                    "highpass=f=85,lowpass=f=7500,"
                    "acompressor=threshold=-18dB:ratio=3:attack=5:release=60,"
                    "loudnorm=I=-16:TP=-1.5:LRA=11"
                ),
                "-ar", "48000", "-ac", "1", out_path,
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=10,
        )
        return True
    except Exception:
        return False


@router.get("/speak")
def speak_text(
    text: str = Query(..., min_length=1, max_length=500),
    lang: str = Query("en", min_length=2, max_length=10),
):
    """Synthesize studio-mastered neural WAV audio (Piper for English, Meta MMS-TTS for Indic, espeak-ng fallback)."""
    cleaned = text.strip()
    if not cleaned:
        raise HTTPException(status_code=400, detail="Text must not be empty")

    lang_code = lang.lower()
    cache_key = (lang_code, cleaned)
    if cache_key in _AUDIO_CACHE:
        _AUDIO_CACHE.move_to_end(cache_key)
        return Response(
            content=_AUDIO_CACHE[cache_key],
            media_type="audio/wav",
            headers={"Cache-Control": "public, max-age=3600", "X-TTS-Cache": "HIT"},
        )
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as raw_tmp:
        raw_path = raw_tmp.name
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as mastered_tmp:
        mastered_path = mastered_tmp.name

    try:
        synthesized = False
        raw_mp3 = raw_path + ".mp3"

        # 1. Online primary: Natural Indian-accented Google Neural TTS
        if _try_google_indian_tts(cleaned, lang_code, raw_mp3):
            raw_path_to_master = raw_mp3
            synthesized = True
        else:
            raw_path_to_master = raw_path

        # 2. Offline fallback: Piper neural English
        if (
            not synthesized
            and lang_code == "en"
            and os.path.exists(_DEFAULT_PIPER_BIN)
            and os.path.exists(_DEFAULT_PIPER_MODEL)
        ):
            try:
                subprocess.run(
                    [_DEFAULT_PIPER_BIN, "--model", _DEFAULT_PIPER_MODEL, "--output_file", raw_path],
                    input=cleaned.encode("utf-8"),
                    check=True,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    timeout=10,
                )
                synthesized = True
            except Exception:
                synthesized = False

        # 3. Offline fallback: Meta MMS-TTS neural Indic
        if not synthesized and lang_code in _MMS_INDIC_MODELS:
            synthesized = _try_mms_indic_tts(cleaned, lang_code, raw_path)

        # 4. Last-resort offline fallback: espeak-ng
        if not synthesized:
            voice = _ESPEAK_LANG_MAP.get(lang_code, "en")
            subprocess.run(
                ["espeak-ng", "-v", voice, "-s", "145", "-w", raw_path, cleaned],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=8,
            )

        if _master_voice_wav(raw_path_to_master, mastered_path):
            final_path = mastered_path
        elif raw_path_to_master != raw_path:
            # Google TTS returns MP3. If ffmpeg is absent or mastering fails,
            # never return the still-empty WAV temp file as a successful response.
            voice = _ESPEAK_LANG_MAP.get(lang_code, "en")
            subprocess.run(
                ["espeak-ng", "-v", voice, "-s", "145", "-w", raw_path, cleaned],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=8,
            )
            final_path = raw_path
        else:
            final_path = raw_path

        with open(final_path, "rb") as f:
            wav_bytes = f.read()

        _AUDIO_CACHE[cache_key] = wav_bytes
        if len(_AUDIO_CACHE) > _AUDIO_CACHE_MAX:
            _AUDIO_CACHE.popitem(last=False)

        return Response(
            content=wav_bytes,
            media_type="audio/wav",
            headers={"Cache-Control": "public, max-age=3600", "X-TTS-Cache": "MISS"},
        )
    except FileNotFoundError:
        raise HTTPException(status_code=503, detail="TTS engine not installed on server")
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"TTS synthesis failed: {exc}")
    finally:
        for p in (raw_path, raw_path + ".mp3", mastered_path):
            if os.path.exists(p):
                os.remove(p)
