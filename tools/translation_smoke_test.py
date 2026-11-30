#!/usr/bin/env python3
"""Live translation smoke test for a running VOXERA backend.

It checks that translated text is actually in the target language's script
(not just echoed English) for:

  * a known phrase  -> exercises the offline phrasebook / intent tiers
  * a novel sentence -> exercises the neural (Google/MyMemory) tier
  * Romanized Indic input -> exercises the accent/slang normaliser

Dependency-free (stdlib only), so it can be run anywhere.

Usage:
  python3 tools/translation_smoke_test.py
  python3 tools/translation_smoke_test.py --base-url https://voxera-backend-s58s.onrender.com
  VOXERA_BASE_URL=https://voxera-backend-s58s.onrender.com python3 tools/translation_smoke_test.py --strict

Exit status is 0 when every language passes the phrasebook matrix. With
--strict it also requires the novel-sentence matrix to reach --novel-min.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request

ALL_LANGUAGES = [
    "kn", "hi", "mr", "ne", "sa", "kok", "mai", "doi", "brx", "ta",
    "te", "ml", "bn", "as", "gu", "pa", "or", "ur", "sd", "ks",
    "sat", "mni",
]

NAMES = {
    "kn": "Kannada", "hi": "Hindi", "mr": "Marathi", "ne": "Nepali",
    "sa": "Sanskrit", "kok": "Konkani", "mai": "Maithili", "doi": "Dogri",
    "brx": "Bodo", "ta": "Tamil", "te": "Telugu", "ml": "Malayalam",
    "bn": "Bengali", "as": "Assamese", "gu": "Gujarati", "pa": "Punjabi",
    "or": "Odia", "ur": "Urdu", "sd": "Sindhi", "ks": "Kashmiri",
    "sat": "Santhali", "mni": "Manipuri",
}

# Scripts a language may legitimately use for its output.
SCRIPT_RANGES = {
    "kn": [(0x0C80, 0x0CFF)],
    "hi": [(0x0900, 0x097F)], "mr": [(0x0900, 0x097F)], "ne": [(0x0900, 0x097F)],
    "sa": [(0x0900, 0x097F)], "kok": [(0x0900, 0x097F)], "mai": [(0x0900, 0x097F)],
    "doi": [(0x0900, 0x097F)], "brx": [(0x0900, 0x097F)],
    "ta": [(0x0B80, 0x0BFF)],
    "te": [(0x0C00, 0x0C7F)],
    "ml": [(0x0D00, 0x0D7F)],
    "bn": [(0x0980, 0x09FF)], "as": [(0x0980, 0x09FF)],
    "gu": [(0x0A80, 0x0AFF)],
    "pa": [(0x0A00, 0x0A7F)],
    "or": [(0x0B00, 0x0B7F)],
    "ur": [(0x0600, 0x06FF)], "sd": [(0x0600, 0x06FF)],
    "ks": [(0x0600, 0x06FF), (0x0900, 0x097F)],
    "sat": [(0x1C50, 0x1C7F), (0x0900, 0x097F)],
    "mni": [(0xABC0, 0xABFF), (0x0980, 0x09FF), (0x0900, 0x097F)],
}


def in_script(text: str, language: str) -> bool:
    for char in text or "":
        for low, high in SCRIPT_RANGES[language]:
            if low <= ord(char) <= high:
                return True
    return False


def http_json(url: str, payload: dict | None = None, timeout: float = 90.0):
    data = None
    headers = {"Accept": "application/json"}
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if data else "GET")
    with urllib.request.urlopen(req, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def wait_for_health(base: str, attempts: int = 30) -> bool:
    for attempt in range(1, attempts + 1):
        try:
            data = http_json(f"{base}/health", timeout=15)
            if data.get("status") == "healthy":
                return True
        except Exception:
            pass
        if attempt < attempts:
            time.sleep(3)
    return False


def run_matrix(base: str, title: str, text: str, source: str, verbose: bool):
    print(f"\n=== {title} ===")
    print(f"source ({source}): {text!r}")
    data = http_json(
        f"{base}/api/v1/translate/batch",
        {"text": text, "source_language": source, "target_languages": ALL_LANGUAGES},
    )
    passed = 0
    for item in data.get("translations", []):
        target = item.get("target_language")
        output = (item.get("translated_text") or "").strip()
        tier = item.get("translation_tier", "?")
        ok = bool(output) and output != text.strip() and in_script(output, target)
        passed += 1 if ok else 0
        if verbose or not ok:
            status = "PASS" if ok else "FAIL"
            print(f"  [{status}] {target:3} {NAMES.get(target, target):10} tier={tier:16} {output[:70]}")
    total = len(data.get("translations", []))
    print(f"  -> {passed}/{total} in the correct script")
    return passed, total


def run_romanized(base: str, samples: list[tuple[str, str, str]]):
    print("\n=== Romanized input ===")
    passed = 0
    for text, source, expect in samples:
        item = http_json(
            f"{base}/api/v1/translate",
            {"text": text, "source_language": source, "target_language": "en"},
        )
        output = (item.get("translated_text") or "").lower()
        ok = expect in output
        passed += 1 if ok else 0
        print(f"  [{'PASS' if ok else 'FAIL'}] ({source}) {text!r} -> {output!r}")
    print(f"  -> {passed}/{len(samples)} understood")
    return passed, len(samples)


def main() -> int:
    parser = argparse.ArgumentParser(description="Live VOXERA translation smoke test")
    parser.add_argument(
        "--base-url",
        default=os.environ.get("VOXERA_BASE_URL", "http://127.0.0.1:8000"),
        help="Backend base URL (default: %(default)s)",
    )
    parser.add_argument("--novel-min", type=int, default=20,
                        help="Novel-sentence pass threshold used with --strict (default: %(default)s)")
    parser.add_argument("--strict", action="store_true",
                        help="Exit non-zero if the novel-sentence matrix is below --novel-min")
    parser.add_argument("-v", "--verbose", action="store_true",
                        help="Print every language row, not just failures")
    args = parser.parse_args()

    base = args.base_url.rstrip("/")
    print(f"VOXERA translation smoke test -> {base}")
    if not wait_for_health(base):
        print("ERROR: backend /health did not become healthy")
        return 2
    print("backend healthy")

    phrase_ok, phrase_total = run_matrix(
        base, "Known phrase (phrasebook tier)", "I need water", "en", args.verbose
    )
    novel_ok, novel_total = run_matrix(
        base,
        "Novel sentence (neural tier)",
        "The train to Mysore leaves at six in the evening from platform three.",
        "en",
        args.verbose,
    )
    roman_ok, roman_total = run_romanized(
        base,
        [("mujhe paani chahiye", "hi", "water"),
         ("nanage neeru beku", "kn", "water"),
         ("thanni venum da", "ta", "water")],
    )

    print("\n================ SUMMARY ================")
    print(f"  phrasebook : {phrase_ok}/{phrase_total}")
    print(f"  neural     : {novel_ok}/{novel_total}")
    print(f"  romanized  : {roman_ok}/{roman_total}")
    print("  note: Manipuri uses Google's mni-Mtei code. Kashmiri/Bodo are not in")
    print("        Google's list; they fall back to MyMemory/LLM. Common phrases")
    print("        for all 22 languages stay covered by the phrasebook.")

    if phrase_ok < phrase_total:
        return 1
    if args.strict and novel_ok < args.novel_min:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
