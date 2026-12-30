"""How often does the hands-free listener wake, rightly and wrongly? (docs/37)

Synthetic voices only: use it to compare settings, not as a real-world rate.
Reads the word list and rule from the app, so it measures what ships.

  python3 -m venv /tmp/wake && /tmp/wake/bin/pip install vosk numpy espeakng-loader
  /tmp/wake/bin/python scripts/wake_word_eval.py [path to the Vosk model]
"""
import collections
import ctypes
import json
import pathlib
import re
import sys

import espeakng_loader
import numpy as np
from vosk import KaldiRecognizer, Model, SetLogLevel

MAIN = pathlib.Path(__file__).resolve().parent.parent / "app/android/app/src/main"
SERVICE = (MAIN / "kotlin/bd/bolo/bolo_app/WakeWordService.kt").read_text(encoding="utf-8")
BLOCK = re.search(r"DISTRACTORS = \((.*?)\)\.split", SERVICE, re.S).group(1)
DISTRACTORS = "".join(re.findall(r'"([^"]*)"', BLOCK)).split()

CALLS = ["হে বলো", "হেই বলো"]
SENTENCES = """আমাকে বলো তুমি কোথায়|কী হয়েছে বলো তো|ওকে বলো কাল আসতে|ভালো আছি|কথা বলো না|বলো বলো কী খবর|আচ্ছা বলো
ভালো|চলো যাই|হ্যালো কে বলছেন|তুমি বলো আমি শুনছি|এই বলো না কী হয়েছে|সে বলো কেন এলো না|কে বলো তো|কে বলেছে তোমাকে
হ্যাঁ বলো|হ্যাঁ ভালো|কেমন আছো ভালো|আরে বলো না|মাকে বলো ভাত দিতে|খেয়ে বলো কেমন হয়েছে|সত্যি করে বলো|বলো|খুব ভালো হয়েছে
হ্যালো বলো|আচ্ছা ঠিক আছে বলো|এই ভালো|হে ভালো|হায় বলো|আর বলো|কেন বলো|দেখে বলো|সে ভালো|এটা ভালো|হেঁটে চলো|এই চলো
হেসে বলো|তাহলে বলো|না বলো|কে ভালো|পরে বলো|বেশ ভালো|ওই বলো|যে বলো""".replace("\n", "|").split("|")
VOICES = ["bn", "bn+f3", "bn+m3", "bn+f2"]
RATES = [(130, 50), (160, 50), (150, 35), (150, 75)]

_espeak = ctypes.CDLL(espeakng_loader.get_library_path())
_chunks = []


@ctypes.CFUNCTYPE(ctypes.c_int, ctypes.POINTER(ctypes.c_short), ctypes.c_int, ctypes.c_void_p)
def _collect(wav, n, _events):
    if wav and n:
        _chunks.append(np.ctypeslib.as_array(wav, (n,)).copy())
    return 0


_RATE = _espeak.espeak_Initialize(2, 0, espeakng_loader.get_data_path().encode(), 0)
_espeak.espeak_SetSynthCallback(_collect)


def say(text, voice, rate, pitch):
    """16 kHz PCM with a little noise around it."""
    _chunks.clear()
    _espeak.espeak_SetVoiceByName(voice.encode())
    _espeak.espeak_SetParameter(1, rate, 0)
    _espeak.espeak_SetParameter(3, pitch, 0)
    raw = text.encode()
    _espeak.espeak_Synth(raw, len(raw) + 1, 0, 0, 0, 1, None, None)
    _espeak.espeak_Synchronize()
    x = np.concatenate(_chunks).astype(float)
    x = np.interp(np.arange(int(len(x) * 16000 / _RATE)) * _RATE / 16000, np.arange(len(x)), x)
    quiet = np.random.default_rng(0).normal(0, 15, 12800)
    return np.clip(np.concatenate([quiet, x, quiet]), -32768, 32767).astype(np.int16).tobytes()


def utterances(rec, pcm):
    rec.Reset()
    out = [json.loads(rec.Result()) for i in range(0, len(pcm), 6400) if rec.AcceptWaveform(pcm[i:i + 6400])]
    return [u.get("result", []) for u in out + [json.loads(rec.FinalResult())]]


def recognizer(model, words):
    rec = KaldiRecognizer(model, 16000, json.dumps([*dict.fromkeys(words), "[unk]"], ensure_ascii=False))
    rec.SetWords(True)
    return rec


def main():
    SetLogLevel(-1)
    model = Model(sys.argv[1] if len(sys.argv) > 1 else str(MAIN / "assets/vosk-model-en"))
    now = recognizer(model, ["hey bolo", "hey", "bolo", *DISTRACTORS])
    before = recognizer(model, ["bolo", *DISTRACTORS[:DISTRACTORS.index("are") + 1]])
    name = lambda us, t: any(w["word"] == "bolo" and w["conf"] >= t for u in us for w in u)
    call = lambda us, t: any([w["word"] for w in u] == ["hey", "bolo"] and all(w["conf"] >= t for w in u) for u in us)
    clips = {k: [(t, say(t, v, *r)) for t in texts for v in VOICES for r in RATES]
             for k, texts in (("calls", CALLS), ("sentences", SENTENCES))}
    for label, rec, rule in (("name alone (up to v1.9.1)", before, name), ('"Hey Bolo" (now)', now, call)):
        heard = {k: [(t, utterances(rec, pcm)) for t, pcm in c] for k, c in clips.items()}
        for t in (0.5, 0.6, 0.75):
            wrong = [text for text, us in heard["sentences"] if rule(us, t)]
            right = sum(rule(us, t) for _, us in heard["calls"])
            print(f"{label:28} confidence {t}: calls heard {right}/{len(heard['calls'])}, "
                  f"false wakes {len(wrong)}/{len(heard['sentences'])}", collections.Counter(wrong).most_common(3))


if __name__ == "__main__":
    main()
