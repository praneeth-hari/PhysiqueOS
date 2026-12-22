# PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
"""Makes the app's sounds, so they are our own work. Run from the repository
root with NumPy installed: python3 tool/physiqueos/sounds/make_sounds.py"""

import wave

import numpy as np

RATE = 44100


def tone(start_hz, end_hz, ms, decay_ms, volume):
    """A sine gliding from one pitch to the other and dying away."""
    n = RATE * ms // 1000
    phase = 2 * np.pi * np.cumsum(np.linspace(start_hz, end_hz, n)) / RATE
    envelope = np.exp(-np.arange(n) / RATE / (decay_ms / 1000))
    # No clicks at either end.
    envelope[:88] *= np.linspace(0, 1, 88)
    envelope[-176:] *= np.linspace(1, 0, 176)
    return volume * np.sin(phase) * envelope


def save(name, *parts):
    """Each part is (starts at ms, samples)."""
    at = [(RATE * ms // 1000, samples) for ms, samples in parts]
    mixed = np.zeros(max(i + len(samples) for i, samples in at))
    for i, samples in at:
        mixed[i : i + len(samples)] += samples
    path = f"android/app/src/main/res/raw/physiqueos_{name}.wav"
    with wave.open(path, "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes((mixed * 32767).astype("<i2").tobytes())


save("tap", (0, tone(420, 260, 55, 14, 0.22)))
save(
    "set_done",
    (0, tone(420, 320, 60, 16, 0.24)),
    (70, tone(640, 560, 80, 22, 0.24)),
)
save(
    "workout_done",
    (0, tone(392, 392, 200, 55, 0.22)),
    (110, tone(523, 523, 220, 60, 0.22)),
    (220, tone(659, 659, 420, 110, 0.24)),
)
