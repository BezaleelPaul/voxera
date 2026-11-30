# VOXERA — Pan-Indian Adaptive Multimodal Communication Architecture

**Tagline:** *Every voice. Every language. Every way of communicating.*

VOXERA is engineered to eliminate India's four-dimensional communication barrier:
1. **Linguistic Diversity** — All 22 Scheduled Languages of India + English.
2. **Regional Dialect Gap** — Community-driven dialect normalization & reverse dialect adaptation (e.g., North Karnataka/Dharwad, Kundapura, Bhojpuri, Madurai/Kongu Tamil, Telangana Telugu).
3. **Cross-Script & Literacy Barrier** — Automatic Romanized Indic input understanding (Hinglish, Kanglish, Tanglish, Tenglish) and Romanized pronunciation guides (`transliteration`) alongside native scripts.
4. **Sensory, Speech & Motor Accessibility** — Tripartite routing across Speech/Text, AAC Symbol Boards, Switch Scanning, and curated Indian Sign Language (ISL) step-by-step gesture guides.

## System Architecture

```
+-----------------------+        WebSocket / REST        +-----------------------------------+
|   Flutter Frontend    | <----------------------------> |         FastAPI Backend           |
|  (Android/Web/Linux)  |                                |                                   |
| - Live Conversation   |   CanonicalMessage +           | - AdaptiveConversationEngine      |
| - AAC Symbol Board    |   RecipientPayloads            | - Multi-Tier TranslationService   |
| - ISL Sign Library    |   (per-user lang/dialect/      | - Closed-Loop DialectTrainer      |
| - BhashaLab Trainer   |    modality/transliteration)   | - SignLanguageService (ISL)       |
| - Offline Phrasebook  |                                | - SQLite WAL Storage (voxera.db)  |
+-----------------------+                                +-----------------------------------+
```

## Frontend Experience — one screen, all output
The app opens into a single **live console** (`lib/screens/deck/deck_screen.dart`).
There are no tabs and no dashboard. The screen is one continuous output stream
with a composer pinned to the bottom:

- **Output stream** — every utterance lands as a card: detected language → the
  selected target languages, original text (plus a "heard → understood as" line
  when accent/slang normalisation fired), translated text in each language, Romanized
  pronunciation, confidence, translation tier, and a per-language speak button. The
  newest card appears first, large and highlighted; older ones compact into a
  readable history.
- **Live state** — the status line shows *Listening*, *Translating*, or *Ready*,
  plus a running count of outputs and languages produced.
- **Composer** — one glazed bar with a tap-to-start mic, a free-text field for any
  script or Romanized Indic, and send. Auto-speak can be muted from the header.
- **Sheets, not screens** — rooms, AAC, ISL, dialect lab, phrasebook, Bharat
  tracks, switch access, sensory settings and profile all open as overlays on top
  of the conversation, so context is never lost.

Design language (`lib/core/design/voxera_design.dart`, `lib/widgets/aurora_kit.dart`):
monsoon-night glass, saffron→rose→iris→aqua gradients, and a breathing voice
core. Content is capped at a 720 px column on desktop.

The previous feature screens remain available from the Tools sheet, so no
backend contract changed.

## Multi-Tier Translation & Adaptation Pipeline

The engine resolves any utterance — spoken with a strong accent, typed in slang,
Romanized Indic, or a full native-script sentence — into high-quality output in
every selected language.

0. **Accent/Slang Intent Matcher (`speech_matcher.py`):** Before translation, the
   utterance is scored against a phonetic fingerprint index of the phrasebook,
   community dialects and ~120 slang aliases (`paani do yaar`, `aspatre ellide`,
   `thanni venum da`, `I need watar`). Whisper mishearings and filler words are
   collapsed onto a canonical intent, so the phrasebook can render it perfectly.
   The original words are still returned (`original_text`) so the UI can show what
   was heard alongside what was understood (`normalized_text`, `matched_intent`).
1. **Tier 1 (Learned & Static Dialect Normalizer):** Normalizes regional dialects and community-contributed phrases stored in SQLite (`learned_dialects`) and `DIALECT_NORMALIZATION_MAP`.
2. **Tier 2 (22-Language Pan-Indian Lexicon + Romanized Bridge):** Resolves native scripts and Romanized Indic inputs (`paani chahiye`, `neeru beku`, `thanni venum`) to canonical intents, adapting output to the recipient's `preferred_language` and `preferred_dialect` with Romanized pronunciation guides.
3. **Tier 3 (Compositional Code-Switch Engine):** Handles mixed-language Indian sentences (e.g., `"Bhai please paani dena"`) by composing detected intent clauses.
4. **Tier 4 (Neural Web Translation — primary quality path):** Free-form text is translated with Google's neural endpoint (native script + Romanization via `&dt=t&dt=rm`) and falls back to MyMemory. `web_translate.py` adds caching, transliteration and `transliterate_romanized` (Google Input Tools) for Romanized→native upgrades.
5. **Tier 5 (Optional Local LLM Bridge):** For the two pairs Google omits (`ks`, `brx`), after the MyMemory fallback, routes through `VOXERA_LLM_URL` when `VOXERA_ENABLE_LLM=1`. Manipuri is served by Google as `mni-Mtei`, so it no longer needs the bridge.
6. **Tier 6 (Honest Offline):** If nothing matches, the original text is returned
   with low confidence — never a fabricated `[KN] English` string.

The default output is multilingual: Kannada, Hindi, Tamil and Telugu are
translated in one round-trip via `POST /api/v1/translate/batch`, each with native
script, Romanized pronunciation and a per-language speak button. The target set is
user-editable from the deck's language sheet.

## Running & Verifying
```bash
# Backend tests (16 tests)
cd backend && VOXERA_DB_PATH=:memory: python3 -m pytest -v

# Start Backend
cd backend && python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# Frontend tests
cd frontend && flutter test
```
