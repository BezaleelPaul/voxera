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

## Public 24/7 hosting (Render)

`render.yaml` deploys the whole prototype — Flutter web client and FastAPI — as one Docker web service on Render.

1. Sign in to [Render](https://render.com) and choose **New + → Blueprint**.
2. Connect the `BezaleelPaul/voxera` repository and apply the Blueprint.
3. Wait for the Docker build to finish, then open the service URL.
4. Check that `/health` returns `{"status":"healthy",...}`. The current live deployment is <https://voxera-backend-s58s.onrender.com>.

Render's free plan sleeps a service after roughly 15 minutes without traffic, so the first visit can take 60–90 seconds. The VOXERA splash screen waits for `/health` and retries automatically. To keep the demo warm:

- The scheduled **Keep VOXERA warm** GitHub Actions workflow in `.github/workflows/keep-alive.yml` pings `/health` every 5 minutes. If your service has a different URL, set a repository variable named `VOXERA_PUBLIC_URL` under **Settings → Secrets and variables → Actions → Variables**.
- For a guaranteed wake-up, add a free 5-minute HTTP monitor at an uptime service such as UptimeRobot, or run a local scheduler that curls `/health` every 5 minutes. The static Flutter page also starts the first `/health` request before the engine finishes booting, reducing the wait on a cold start.
- You can also create a free 5-minute HTTP monitor at an uptime service such as UptimeRobot.

The Blueprint intentionally uses `VOXERA_DB_PATH=:memory:`: rooms and messages are demo data and reset whenever Render restarts the service. Do not treat this deployment as persistent production storage.
