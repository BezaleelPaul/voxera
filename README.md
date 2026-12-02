# VOXERA

**Every voice. Every language. Every way of communicating.**

VOXERA is a voice-first, multimodal communication prototype for India. It brings speech, multilingual text, text-to-speech and AAC (augmentative and alternative communication) into one conversation experience.

This repository is prepared for the **Scaler × Wispr Flow — India Runs on Voice, Round 2** prototype requirement: one working flow, easy to start, with no required secret keys.

## Start the prototype

Requirements: Docker Engine and the Docker Compose plugin.

```bash
git clone https://github.com/BezaleelPaul/voxera.git
cd voxera
docker compose up --build
```

Open **http://localhost:8080**. VOXERA first shows its branded startup screen, checks that the API is ready, and then opens the Bharat voice-first demo. While a cloud instance wakes up, the startup screen shows staged progress — contacting the server, waking it, loading Kannada/English voice services, and warming the translation engine — then opens the app automatically when `/health` is ready. If a free instance takes longer than usual, it keeps retrying in the background with a “Retry now” action instead of stopping at an error screen. The Flutter web application and FastAPI backend are served from the same origin. The first Docker build downloads the Flutter SDK image and application dependencies, so it can take several minutes.

Stop it with:

```bash
docker compose down
```

No `.env` file or third-party API key is required to start the application. Optional settings are documented in `.env.example`.

## What is included

- Flutter application for the communication experience.
- FastAPI backend for rooms, messages, translation, voice workflows and text-to-speech.
- Kannada and English communication paths, with additional Indian-language support in the translation services.
- AAC message composition and multimodal conversation models.
- A local eSpeak-NG speech fallback in the container.
- Optional local Whisper transcription support, loaded only when the transcription endpoint is used.

External translation and neural speech services may require internet access. When those services are unavailable, the application should communicate the limitation rather than imply a remote action succeeded. Browser microphone recognition also depends on browser support and microphone permission.

## Docker configuration

Copy `.env.example` to `.env` only if you want to override defaults. The app starts without it.

| Variable | Default | Purpose |
|---|---|---|
| `VOXERA_PORT` | `8080` | Host port exposed by Compose |
| `VOXERA_ENABLE_WEB_TRANSLATE` | `1` | Enable the no-key web translation fallback |
| `VOXERA_WEB_TIMEOUT` | `6.0` | External translation timeout in seconds |
| `VOXERA_WHISPER_MODEL` | `tiny` | Local Whisper model size when transcription is enabled |
| `VOXERA_OFFLINE` | `0` | Disable online TTS/translation fallbacks when set to `1` |

## Useful endpoints

- `/` — Flutter web application
- `/health` — lightweight service readiness check (used by the startup screen and hosting health probe)
- `/docs` — interactive API documentation
- `/api/v1/voice-flow/tracks` — available prototype scenarios
- `/api/v1/voice-flow/process` — process a transcript through filler cleanup, translation and structured output
- `/api/v1/tts/speak` — text-to-speech
- `/api/v1/tts/transcribe` — optional local audio transcription

## Local backend development

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

## Translation coverage

All **22 Scheduled languages** are covered for common phrases (medical, civic, daily needs) by the offline phrasebook/intent engine. Free-form sentences are translated by Google's neural endpoint for **20 of them**; Manipuri is served under Google's `mni-Mtei` code.

Kashmiri (`ks`) and Bodo (`brx`) are not in Google's 249-language list. Arbitrary sentences for them fall back to MyMemory (variable quality) and then the optional LLM bridge (`VOXERA_ENABLE_LLM=1` plus `VOXERA_LLM_URL`/`VOXERA_LLM_API_KEY`, documented in `.env.example`). Without the bridge, Bodo typically returns the source text with low confidence and `translation_tier: offline_original` — never a fabricated translation.

Verify it against a running backend:

```bash
# Offline regression: 22-language phrasebook matrix (no network needed)
VOXERA_DB_PATH=:memory: PYTHONPATH=backend python3 -m pytest -q backend/tests/test_translation_coverage.py

# Live smoke test: phrasebook + neural + Romanized input
python3 tools/translation_smoke_test.py --base-url http://127.0.0.1:8000 -v
python3 tools/translation_smoke_test.py --base-url https://voxera-backend-s58s.onrender.com --strict
```

## Important prototype boundaries

VOXERA is a communication prototype, not an emergency dispatch system, a clinical decision-support system, or an official government filing service. Generated civic and healthcare summaries are demonstrations and are not submitted to external authorities or medical records. Sign-language content must be treated as a curated learning aid, not automatic sign-language translation.

## Architecture

- **Frontend:** Flutter / Dart
- **API:** FastAPI / Python
- **Speech:** browser/device speech recognition, optional local Whisper transcription, TTS with local eSpeak-NG fallback
- **Translation:** local phrase and normalization logic with optional no-key online translation fallback
- **Communication:** REST and WebSocket endpoints

## Submission

The Round 2 submission includes this public repository, a short demonstration video and a text-readable pitch deck PDF. See `SUBMISSION_DEMO.md` for the recording runbook and exact prototype scope.

## Public hosting (Render + GitHub Pages)

`render.yaml` deploys the whole prototype — Flutter web client and FastAPI — as one Docker web service on Render.

1. Sign in to [Render](https://render.com) and choose **New + → Blueprint**.
2. Connect the `BezaleelPaul/voxera` repository and apply the Blueprint.
3. Wait for the Docker build to finish, then open the service URL.
4. Check that `/health` returns `{"status":"healthy",...}`. The current live deployment is <https://voxera-backend-s58s.onrender.com>.

### Fastest link for demos (loads instantly)

Use the static **GitHub Pages** build as the entry point:

**<https://bezaleelpaul.github.io/voxera/>**

Pages is CDN-hosted and never sleeps, so the VOXERA shell and splash screen appear in under a second. The build already points at the Render API, so while a sleeping backend wakes the splash screen shows staged progress instead of a blank page. Opening the Render URL directly means the *backend* must wake before even the HTML is served, which is why that URL can sit blank for 60–90 seconds.

The **Deploy frontend to GitHub Pages** workflow rebuilds and republishes this
site whenever `frontend/**` changes on `main`, baking in the live Render API and
WebSocket URLs. To point the demo at a different backend, set the repository
variable `VOXERA_PUBLIC_URL`; no code change is needed. Any deployed build can
also be re-pointed at runtime with `?api=https://host` (and `?ws=wss://host`).

### Keeping the backend warm (always-on)

Render's free plan sleeps a web service after roughly 15 minutes without traffic, so a cold `/health` can take 60–90 seconds. Important: GitHub's **scheduled** Actions are best-effort — they can be delayed by many minutes and are disabled after 60 days of repository inactivity. This repository currently has a keep-alive workflow (`.github/workflows/keep-alive.yml`) but GitHub has not fired its schedule reliably, so **do not rely on it alone** for a live demo.

Pick one of these for guaranteed warmth:

- **External monitor (free, most reliable):** create a free 5-minute HTTP monitor (for example UptimeRobot or cron-job.org) pointing at `https://voxera-backend-s58s.onrender.com/health`. This is the recommended free-tier setup.
- **Paid instance:** upgrade the Render service to an always-on plan, which removes sleep entirely.
- **Manual trigger:** run the **Keep VOXERA warm** workflow from the Actions tab (or `gh workflow run keep-alive.yml`) before a demo.

If your service has a different URL, set a repository variable named `VOXERA_PUBLIC_URL` under **Settings → Secrets and variables → Actions → Variables**.

`/health` is sent with `Cache-Control: no-store`, so CDNs and browsers cannot answer the probe from cache — the ping always reaches the Render socket.

### Static asset caching

The backend serves the Flutter web build with explicit `Cache-Control` headers: entry points (`/`, `main.dart.js`, the service worker, asset manifests) are revalidated on every load so deploys appear immediately, while the large CanvasKit wasm bundle and other immutable assets are cached for a day (hashed assets for a year). This stops repeat visitors from re-downloading the multi-megabyte renderer through Render.

The Blueprint intentionally uses `VOXERA_DB_PATH=:memory:`: rooms and messages are demo data and reset whenever Render restarts the service. Do not treat this deployment as persistent production storage.
