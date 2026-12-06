"""Generate original game sound effects using synthesized audio."""

import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050
OUTPUT = Path(__file__).resolve().parents[1] / "sfx"


def envelope(t, duration):
    attack = min(1.0, t / 0.015)
    release = max(0.0, 1.0 - t / duration)
    return attack * release**2


def write_sound(name, duration, synth):
    samples = bytearray()

    for i in range(int(SAMPLE_RATE * duration)):
        t = i / SAMPLE_RATE
        value = synth(t, duration) * envelope(t, duration)
        value = max(-1.0, min(1.0, value))
        samples.extend(struct.pack("<h", int(value * 32767)))

    path = OUTPUT / f"{name}.wav"

    with wave.open(str(path), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(SAMPLE_RATE)
        audio.writeframes(samples)

    print(f"Generated {path.name}")


def start_sound(t, duration):
    phase = math.tau * (330 * t + 400 * t * t)

    return (
        0.45 * math.sin(phase)
        + 0.15 * math.sin(phase * 2)
    )


def fruit_sound(t, duration):
    return (
        0.45 * math.sin(math.tau * 880 * t)
        + 0.22 * math.sin(math.tau * 1320 * t)
        + 0.10 * math.sin(math.tau * 1760 * t)
    )


rng = random.Random(121)


def crash_sound(t, duration):
    phase = math.tau * (180 * t - 120 * t * t)

    return (
        0.5 * math.sin(phase)
        + 0.2 * rng.uniform(-1.0, 1.0)
    )


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)

    write_sound("start", 0.4, start_sound)
    write_sound("fruit", 0.25, fruit_sound)
    write_sound("crash", 0.6, crash_sound)


if __name__ == "__main__":
    main()