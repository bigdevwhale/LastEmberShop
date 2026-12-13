# Writes art/ambience.wav: a quiet, seamless loop of a stove crackling under a night wind.
# Run: python tools/make_ambience.py  (needs numpy and scipy)
import os
import wave

import numpy as np
from scipy.signal import butter, lfilter

RATE = 22050
SECONDS = 24
FADE = 2.0  # seconds of crossfade that make the loop seamless
rng = np.random.default_rng(1731)


def band(x, lo, hi):
    b, a = butter(2, [lo / (RATE / 2), hi / (RATE / 2)], btype="band")
    return lfilter(b, a, x)


def lowpass(x, hz):
    b, a = butter(2, hz / (RATE / 2))
    return lfilter(b, a, x)


n = int(RATE * (SECONDS + FADE))
t = np.arange(n) / RATE

# the fire's breath: low rumbling noise that swells slowly
breath = lowpass(rng.standard_normal(n), 220)
breath *= 0.55 + 0.45 * np.sin(2 * np.pi * t / 7.3) ** 2
breath /= np.abs(breath).max()

# wind past the shell: band noise with long, uneven gusts
gust = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 11.0 + 0.6 * np.sin(2 * np.pi * t / 4.1)))
wind = band(rng.standard_normal(n), 300, 900) * gust ** 2
wind /= np.abs(wind).max()

# crackles: short decaying ticks, a few a second, now and then a little cluster
crackle = np.zeros(n)
time = 0.0
while time < SECONDS + FADE - 0.2:
    time += rng.exponential(0.32)
    burst = 1 if rng.random() < 0.8 else rng.integers(2, 5)
    for k in range(burst):
        start = int((time + k * rng.uniform(0.015, 0.05)) * RATE)
        length = int(RATE * rng.uniform(0.004, 0.02))
        if start + length >= n:
            continue
        tick = rng.standard_normal(length) * np.exp(-np.linspace(0, rng.uniform(5, 9), length))
        crackle[start:start + length] += tick * rng.uniform(0.25, 1.0)
crackle = band(crackle, 1200, 6000)
crackle /= np.abs(crackle).max()

mix = 0.45 * breath + 0.22 * wind + 0.5 * crackle

# fold the tail onto the head so the end flows straight into the start
f = int(RATE * FADE)
body = mix[: n - f].copy()
ramp = np.linspace(0, 1, f)
body[:f] = mix[n - f:] * (1 - ramp) + body[:f] * ramp

body /= np.abs(body).max()
pcm = (body * 0.6 * 32767).astype(np.int16)

out = os.path.join(os.path.dirname(__file__), "..", "art", "ambience.wav")
with wave.open(out, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(pcm.tobytes())
print("wrote", os.path.normpath(out), len(pcm) / RATE, "s")
