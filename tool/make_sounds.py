"""Synthesizes every FluxBloom sound effect into assets/sfx (no samples used)."""
import math, random, struct, wave, pathlib

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sfx"

def save(name, samples, gain=0.6):
    peak = max(abs(s) for s in samples) or 1
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / peak * gain * 32767)) for s in samples))

def buf(sec): return [0.0] * int(RATE * sec)

def tone(b, at, freq, dur, amp=1.0, decay=6.0, slide=0.0, harm=(1.0, 0.25, 0.08)):
    start, phase = int(at * RATE), 0.0
    for i in range(min(int(dur * RATE), len(b) - start)):
        t = i / RATE
        phase += 2 * math.pi * (freq + slide * t) / RATE
        env = min(1, t / 0.004) * math.exp(-decay * t) * min(1, (dur - t) / 0.01)
        b[start + i] += amp * env * sum(h * math.sin((k + 1) * phase) for k, h in enumerate(harm))

rng = random.Random(7)
def noise(b, at, dur, amp, cutoff, decay):
    start, y = int(at * RATE), 0.0
    for i in range(min(int(dur * RATE), len(b) - start)):
        y += cutoff * (rng.uniform(-1, 1) - y)
        b[start + i] += amp * y * math.exp(-decay * i / RATE)

b = buf(.14); tone(b, 0, 330, .12, 1, 38, -600); noise(b, 0, .05, .9, .35, 70); save("turn", b, .5)
b = buf(.12); tone(b, 0, 520, .1, 1, 40, 900); save("tap", b, .4)
b = buf(.2); tone(b, 0, 420, .16, 1, 22, -1200); save("undo", b, .45)
b = buf(.34); [tone(b, i * .05, f, .22, .8, 13, 1700, (1, .1)) for i, f in enumerate((420, 560, 700))]; save("flow", b, .35)
b = buf(.7); tone(b, 0, 784, .6, 1, 7); tone(b, .07, 1175, .6, .8, 7); save("bloom", b, .45)
b = buf(.6); [tone(b, i * .07, f, .35, .8, 9) for i, f in enumerate((659, 880, 1319))]; save("hint", b, .45)
b = buf(1.9)
for i, f in enumerate((523, 659, 784, 1047, 1319)): tone(b, i * .1, f, 1.2, .8, 4)
for f in (523, 784, 1047, 1568): tone(b, .55, f, 1.3, .5, 3)
save("win", b, .55)
