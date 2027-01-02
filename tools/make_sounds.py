"""Makes the sounds of the epilogue: the song of the spirits, the hum of the crystal, and The Avenger taking a new shape.

    python3 tools/make_sounds.py

All of them are placeholders, like the other files in audio/.
"""
import os, wave, numpy as np
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
RATE = 22050
rng = np.random.RandomState(7)

def save(name, s, loud=0.8):
    s = s / np.abs(s).max() * loud
    with wave.open(f"{OUT}/{name}.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((s * 32767).astype("<i2").tobytes())

def hz(note): return 440 * 2 ** ((note - 69) / 12)

def voices(note, seconds, count=5, attack=.35, release=.6):
    """Some people who hum the same note, each a little differently."""
    n = int(seconds * RATE); t = np.arange(n) / RATE; out = np.zeros(n)
    for _ in range(count):
        f = hz(note) * 2 ** (rng.normal(0, 5) / 1200)
        bend = .004 * np.sin(2 * np.pi * rng.uniform(4.4, 5.4) * t + rng.uniform(0, 6)) * np.clip(t / .8, 0, 1)
        phase = 2 * np.pi * np.cumsum(f * (1 + bend)) / RATE + rng.uniform(0, 6)
        for k, a in ((1, 1), (2, .38), (3, .14), (4, .05)): out += a * np.sin(k * phase)
    return out * np.clip(t / attack, 0, 1) * np.clip((seconds - t) / release, 0, 1)

def song():
    """Eight slow bars in three-four time, so that it can begin again at its end."""
    beat = .95; total = 24 * beat; s = np.zeros(int(total * RATE)); n = len(s)
    def put(note, at, length, loud, **how):
        v = voices(note, length * beat + .5, **how) * loud; i = (np.arange(len(v)) + int(at * beat * RATE)) % n; np.add.at(s, i, v)
    tune = [(69,0,2),(72,2,1),(71,3,2),(69,5,1),(67,6,2),(64,8,1),(65,9,3),(69,12,2),(74,14,1),(72,15,2),(71,17,1),(69,18,1.5),(67,19.5,.5),(68,20,1),(69,21,3)]
    for note, at, length in tune: put(note, at, length, 1.); put(note - 12, at, length, .5, count=3)
    for bar, chord in enumerate([(45,52,60),(43,50,59),(48,55,60),(41,53,60),(38,50,57),(40,52,56),(40,52,59),(45,52,57)]):
        for note in chord: put(note, bar * 3, 3, .34, count=3, attack=.9, release=1.)
    for d, g in ((.11, .35), (.23, .28), (.41, .2), (.67, .13)): s = s + g * np.roll(s, int(d * RATE))   # a large, empty place
    save("placeholder_spirits", s)

def hum():
    n = RATE * 6; t = np.arange(n) / RATE; s = np.zeros(n)
    for f, a, w in ((220, 1, 2), (330, .6, 3), (440, .5, 1), (660, .22, 4), (880, .12, 5)): s += a * np.sin(2 * np.pi * f * t) * (.65 + .35 * np.sin(2 * np.pi * w * t / 6))
    save("placeholder_crystal", s, .6)

def shape():
    t = np.arange(int(.42 * RATE)) / RATE; f = 520 * (1 + 1.1 * np.clip(t / .16, 0, 1)); p = 2 * np.pi * np.cumsum(f) / RATE
    save("placeholder_shape", (np.sin(p) + .5 * np.sin(2.01 * p) + .3 * np.sin(3.98 * p)) * np.exp(-t * 9) * np.clip(t / .008, 0, 1))

song(); hum(); shape()
