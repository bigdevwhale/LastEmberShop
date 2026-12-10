"""Writes the two music loops: art/music_road.ogg (map, workshop, story) and art/music_battle.ogg.
Everything is synthesised here, so the tunes carry no outside licence. Run: python tools/make_music.py
Each loop is rendered on a ring (notes and echoes that run past the end wrap to the start), so it repeats without a seam."""
import numpy as np, subprocess, wave, os, sys
SR = 32000
NOTE = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}

def hz(name):
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[pitch] - 9) / 12 + octave - 4)

class Ring:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.left = np.zeros(self.n)
        self.right = np.zeros(self.n)

    def add(self, at, sound, pan=0.0, gain=1.0):
        idx = (int(at * SR) + np.arange(len(sound))) % self.n
        np.add.at(self.left, idx, sound * gain * (1 - pan) * 0.5 * 2 ** 0.5)
        np.add.at(self.right, idx, sound * gain * (1 + pan) * 0.5 * 2 ** 0.5)

    def echo(self, delay, feedback, mix):
        # a feedback delay computed on the ring, so the tail of the last bar falls into the first
        for ch in ('left', 'right'):
            dry = getattr(self, ch)
            spec = np.fft.rfft(dry)
            w = np.exp(-2j * np.pi * np.fft.rfftfreq(self.n) * int(delay * SR))
            damp = 1.0 / (1.0 + (np.fft.rfftfreq(self.n, 1 / SR) / 3500.0) ** 2)
            wet = np.fft.irfft(spec * w * damp / (1 - feedback * w * damp), self.n)
            setattr(self, ch, dry + mix * wet)

def box(freq, seconds, bright=1.0):
    """Music box / kalimba: a struck tine with two quickly fading overtones."""
    t = np.arange(int(seconds * SR)) / SR
    tone = np.sin(2 * np.pi * freq * t) * np.exp(-t * 3.2)
    tone += 0.35 * bright * np.sin(2 * np.pi * freq * 3.0 * t) * np.exp(-t * 9)
    tone += 0.12 * bright * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t * 16)
    return tone * np.minimum(1, t / 0.004)

def pad(freqs, seconds):
    """A warm held chord: slightly detuned sines that swell and fade."""
    t = np.arange(int(seconds * SR)) / SR
    out = np.zeros_like(t)
    for f in freqs:
        for d in (-0.35, 0.3):
            out += np.sin(2 * np.pi * (f + d) * t + d * 7) + 0.25 * np.sin(2 * np.pi * 2 * (f + d) * t)
    env = np.minimum(1, t / (seconds * 0.35)) * np.minimum(1, (seconds - t) / (seconds * 0.4))
    return out * env / (2 * len(freqs))

def bass(freq, seconds):
    t = np.arange(int(seconds * SR)) / SR
    return (np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(4 * np.pi * freq * t)) * np.exp(-t * 2.2) * np.minimum(1, t / 0.012)

def thump(seconds=0.22):
    t = np.arange(int(seconds * SR)) / SR
    return np.sin(2 * np.pi * (48 * t + 40 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 16)

def shaker(rng, seconds=0.07):
    t = np.arange(int(seconds * SR)) / SR
    noise = rng.standard_normal(len(t))
    noise = np.diff(noise, prepend=0)  # keep the hiss, drop the rumble
    return noise * np.exp(-t * 70)

# i - VI - III - VII in D minor; the melody stays on D minor pentatonic so it sits on every chord
CHORDS = [('D', ['D3', 'F3', 'A3']), ('A#', ['A#2', 'D3', 'F3']), ('F', ['F3', 'A3', 'C4']), ('C', ['C3', 'E3', 'G3'])]
PENTA = ['D4', 'F4', 'G4', 'A4', 'C5', 'D5', 'F5', 'G5', 'A5']
CHORD_TONES = {'D': [0, 1, 3, 5, 6, 8], 'A#': [0, 1, 5, 6], 'F': [1, 3, 4, 6, 8], 'C': [2, 4, 7]}

def melody(rng, bars, steps, density):
    """A motif, the motif answered, a contrast, and the motif again: A A' B A."""
    def phrase():
        line, at = [], rng.integers(2, 6)
        for step in range(steps):
            strong = step % (steps // 2) == 0
            if strong or rng.random() < density:
                at = int(np.clip(at + rng.choice([-2, -1, -1, 0, 1, 1, 2]), 0, len(PENTA) - 1))
                line.append((step, at))
        return line
    a, b = phrase(), phrase()
    answer = [(s, int(np.clip(n + (1 if s >= steps // 2 else 0), 0, len(PENTA) - 1))) for s, n in a]
    plan = [a, answer, b, a]
    return [plan[(bar // (bars // 4)) % 4] if bars >= 4 else a for bar in range(bars)]

def settle(note, root):
    # on a strong step the melody lands on a tone of the chord under it
    tones = CHORD_TONES[root]
    return min(tones, key=lambda c: abs(c - note))

def road():
    bpm, bars = 66, 16
    beat = 60 / bpm
    ring = Ring(bars * 4 * beat)
    rng = np.random.default_rng(11)
    tune = melody(rng, bars, 8, 0.38)
    for bar in range(bars):
        root, chord = CHORDS[(bar // 2) % 4]
        start = bar * 4 * beat
        if bar % 2 == 0:
            ring.add(start, pad([hz(n) for n in chord], 8 * beat * 1.08), 0.0, 0.16)
            ring.add(start, bass(hz(chord[0]) / 2, 3.0), 0.0, 0.30)
        else:
            ring.add(start + 2 * beat, bass(hz(chord[2]) / 2, 2.0), 0.0, 0.2)
        for step, note in tune[bar]:
            if step % 4 == 0: note = settle(note, root)
            ring.add(start + step * beat / 2 + rng.uniform(0, 0.012), box(hz(PENTA[note]), 2.4), rng.uniform(-0.35, 0.35), 0.24 if step % 4 == 0 else 0.17)
        # a low tine under the tune every other beat, like a slow clock
        for k in (1, 3):
            ring.add(start + k * beat, box(hz(chord[k % 3]), 1.6, 0.4), -0.2, 0.07)
    ring.echo(beat * 0.75, 0.42, 0.3)
    return ring

def battle():
    bpm, bars = 96, 16
    beat = 60 / bpm
    ring = Ring(bars * 4 * beat)
    rng = np.random.default_rng(23)
    tune = melody(rng, bars, 8, 0.3)
    for bar in range(bars):
        root, chord = CHORDS[(bar // 2) % 4]
        start = bar * 4 * beat
        if bar % 2 == 0: ring.add(start, pad([hz(n) for n in chord], 8 * beat * 1.05), 0.0, 0.11)
        arp = [chord[0], chord[2], chord[1], chord[2], chord[0], chord[2], chord[1], chord[2]]
        for step in range(8):
            ring.add(start + step * beat / 2, box(hz(arp[step]) * 2, 0.9, 0.7), 0.3 if step % 2 else -0.3, 0.10 if step % 2 else 0.13)
            if step % 2 == 1: ring.add(start + step * beat / 2, shaker(rng), 0.4, 0.045)
        for k in range(4):
            ring.add(start + k * beat, thump(), 0.0, 0.34 if k in (0, 2) else 0.2)
            if k in (0, 2): ring.add(start + k * beat, bass(hz(chord[0]) / 2, 1.1), 0.0, 0.26)
        if bar % 4 == 3: ring.add(start + 3.5 * beat, bass(hz(chord[2]) / 2, 0.5), 0.0, 0.22)
        for step, note in tune[bar]:
            if step % 4 == 0: note = settle(note, root)
            ring.add(start + step * beat / 2, box(hz(PENTA[note]), 1.8), rng.uniform(-0.25, 0.25), 0.21 if step % 4 == 0 else 0.15)
    ring.echo(beat * 0.75, 0.33, 0.22)
    return ring

def save(ring, name):
    stereo = np.stack([ring.left, ring.right], 1)
    stereo = np.tanh(stereo / np.abs(stereo).max() * 1.1) * 0.82
    here = os.path.dirname(os.path.abspath(__file__))
    raw = os.path.join(here, name + '.wav')
    with wave.open(raw, 'wb') as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((stereo * 32767).astype('<i2').tobytes())
    out = os.path.join(here, '..', 'art', name + '.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', raw, '-c:a', 'libvorbis', '-q:a', '2', out], check=True)
    os.remove(raw)
    print(name, '%.1f s' % (ring.n / SR), os.path.getsize(out) // 1024, 'KiB')

if __name__ == '__main__':
    save(road(), 'music_road')
    save(battle(), 'music_battle')
