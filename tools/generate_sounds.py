"""Create original procedural WAV cues for the Carrom project (no downloads)."""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "sounds"
random.seed(23)


def write(name: str, samples: list[float], loop: bool = False) -> None:
    peak = max(1e-9, max(abs(x) for x in samples))
    pcm = bytearray()
    for x in samples:
        pcm += struct.pack("<h", int(max(-1.0, min(1.0, x / max(1.0, peak))) * 32767))
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm)
    print(f"generated {path.name} ({len(samples) / RATE:.2f}s)")


def cue(duration: float, fn) -> list[float]:
    return [fn(i / RATE) for i in range(int(duration * RATE))]


def tone(t: float, freq: float, amp: float, decay: float, phase: float = 0.0) -> float:
    env = math.exp(-t / decay)
    return amp * env * math.sin(2 * math.pi * freq * t + phase)


def noise_burst(t: float, amp: float, decay: float, cutoff: float = 1.0) -> float:
    return random.uniform(-1, 1) * amp * math.exp(-t / decay) * cutoff


def make() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write("shot", cue(.22, lambda t: tone(t, 145 - 90 * t, .55, .045) + tone(t, 420, .16, .025) + noise_burst(t, .14, .012)))
    write("coin_hit", cue(.105, lambda t: tone(t, 1650 - 400 * t, .34, .018) + noise_burst(t, .20, .006)))
    write("rail", cue(.22, lambda t: tone(t, 210, .34, .065) + tone(t, 520, .12, .035) + noise_burst(t, .06, .01)))
    write("pocket", cue(.42, lambda t: tone(t, 92 - 32 * t, .48, .14) + tone(t, 185, .12, .12)))
    write("queen", cue(.82, lambda t: tone(t, 98 - 25 * t, .44, .19) + tone(t, 880, .22, .55) + tone(t, 1320, .12, .48, .3)))
    write("pull", cue(.11, lambda t: tone(t, 330 + 320 * t, .07, .09) + noise_burst(t, .015, .035)))
    write("button", cue(.065, lambda t: tone(t, 720 - 300 * t, .17, .018) + noise_burst(t, .08, .004)))
    write("turn", cue(.31, lambda t: tone(t, 587.33, .15, .20) + tone(t, 880, .06, .17, .2)))
    write("foul", cue(.31, lambda t: tone(t, 105 - 18 * t, .25, .16) + tone(t, 156, .09, .12, .5) + noise_burst(t, .025, .04)))
    notes_win = [(0.00, 523.25), (.12, 659.25), (.24, 783.99), (.42, 1046.5)]
    write("win", cue(.85, lambda t: sum(tone(t - start, freq, .20, .22) for start, freq in notes_win if t >= start)))
    notes_lose = [(0.00, 440.0), (.18, 349.23), (.37, 261.63)]
    write("lose", cue(.82, lambda t: sum(tone(t - start, freq, .16, .24) for start, freq in notes_lose if t >= start)))

    # Quiet, seamless three-second wooden-room ambience with no sharp attack.
    duration = 3.0
    samples = []
    for i in range(int(duration * RATE)):
        t = i / RATE
        phase = t / duration
        env = 0.5 - 0.5 * math.cos(2 * math.pi * phase)
        value = (math.sin(2 * math.pi * 110 * t) * .045 + math.sin(2 * math.pi * 164.81 * t) * .025 + math.sin(2 * math.pi * 220 * t) * .012)
        samples.append(value * (0.55 + 0.45 * env))
    write("background", samples)


if __name__ == "__main__":
    make()
