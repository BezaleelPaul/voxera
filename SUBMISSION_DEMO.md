# VOXERA — Round 2 demo runbook (maximum 3 minutes)

## Before recording
1. Start the app from a clean checkout with `docker compose up --build`.
2. Open `http://localhost:8080` in Chrome or Edge.
3. Wait for the VOXERA startup screen to confirm that the API is ready; it then routes into the demo experience.
4. Allow microphone access. Confirm the browser exposes Kannada speech recognition.
5. Choose English as the recipient/output language in the profile if the flow asks for it.
6. Keep the demo to the working voice path. Do not demonstrate simulated government filing or clinical triage as real actions.

## Timed script

| Time | Show | Narration |
|---|---|---|
| 0:00–0:15 | VOXERA opening screen | “In India, a conversation can break down because people speak different languages—or communicate in different ways. VOXERA makes voice the starting point.” |
| 0:15–0:35 | Open the India Runs on Voice flow and choose the Kannada track | “We are demonstrating one focused flow: Kannada speech translated into English, with the result available as text and speech.” |
| 0:35–1:05 | Tap **Speak naturally** and say: “Um, ನನಗೆ ನೀರು ಬೇಕು” | “I speak naturally. VOXERA captures the utterance and shows me the transcript before I use it.” |
| 1:05–1:25 | Show and, if needed, correct the transcript | “The transcript is editable. The user remains in control if recognition makes a mistake.” |
| 1:25–1:55 | Tap **Run Wispr Voice Flow & Extract Action**; show cleaned text and translation | “The pipeline removes supported fillers, processes the message and returns a translated result. We review the meaning rather than silently trusting an uncertain transcript.” |
| 1:55–2:15 | Tap **Play translated response** | “The translated response can be heard, not only read.” |
| 2:15–2:35 | Briefly show the AAC board / accessible communication mode | “VOXERA also includes AAC and alternative access, so communication is not limited to people who can speak.” |
| 2:35–2:55 | Show GitHub README and Docker Compose command | “The public code starts with one Docker Compose command and does not require a paid API key just to launch.” |

## Recording rules
- Record the actual app. Do not use edited overlays to imply an action happened when it did not.
- Keep the microphone and recognized transcript visible.
- Do not claim the app files a real BBMP complaint, creates a clinical record, dispatches emergency services, or performs automatic ISL recognition.
- If browser speech recognition is unavailable, show the editable transcript fallback honestly. Do not describe typed input as live voice recognition.
- Keep the final upload public or unlisted and under three minutes.

## Final checks
- [ ] Fresh Docker startup completes.
- [ ] Startup screen waits for `/health` and proceeds when the backend is ready.
- [ ] If the backend is unavailable, the startup screen displays a retry action.
- [ ] Main Flutter screen appears at port 8080.
- [ ] Browser microphone permission is granted.
- [ ] Kannada locale is available in the browser speech engine.
- [ ] Transcript is visible and editable.
- [ ] Translation returns a meaningful result for the chosen utterance.
- [ ] Speech playback is audible.
- [ ] No secret key or private dashboard is visible in the recording.
