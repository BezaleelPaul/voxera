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

- **Output stream** — every utterance lands as a card: detected language → target
  language, original text, translated text, Romanized pronunciation, confidence,
  translation tier, replay button. The newest card appears first, large and highlighted;
  older ones compact into a readable history.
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
1. **Tier 1 (Learned & Static Dialect Normalizer):** Normalizes regional dialects and community-contributed phrases stored in SQLite (`learned_dialects`) and `DIALECT_NORMALIZATION_MAP`.
2. **Tier 2 (22-Language Pan-Indian Lexicon + Romanized Bridge):** Resolves native scripts and Romanized Indic inputs (`paani chahiye`, `neeru beku`, `thanni venum`) to canonical intents, adapting output to the recipient's `preferred_language` and `preferred_dialect` with Romanized pronunciation guides.
3. **Tier 3 (Compositional Code-Switch Engine):** Handles mixed-language Indian sentences (e.g., `"Bhai please paani dena"`) by composing detected intent clauses.
4. **Tier 4 (Optional Local LLM Bridge):** When `VOXERA_ENABLE_LLM=1`, routes arbitrary freeform sentences through `VOXERA_LLM_URL` (e.g., OmniRoute `http://127.0.0.1:20128/v1/chat/completions`) with a 2-second timeout and graceful offline fallback.

## Running & Verifying
```bash
# Backend tests (16 tests)
cd backend && VOXERA_DB_PATH=:memory: python3 -m pytest -v

# Start Backend
cd backend && python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# Frontend tests
cd frontend && flutter test
```
