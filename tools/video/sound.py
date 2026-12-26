"""Hangsávot készít egy videóvázlathoz: minden hang itt számolódik, nincs benne idegen felvétel."""
import json, subprocess, sys, wave
import numpy as np

R = 44100
spec = json.load(open(sys.argv[1]))
N = int(spec["total"] * R)
mix = np.zeros(N + R * 6)
rng = np.random.default_rng(3)


def put(at, s, gain=1.0):
    i = int(at * R)
    mix[i:i + len(s)] += s[: max(0, len(mix) - i)] * gain


def tone(f, d, decay, harmonics=((1, 1.0),)):
    t = np.arange(int(d * R)) / R
    return sum(a * np.sin(2 * np.pi * f * h * t) for h, a in harmonics) * np.exp(-t * decay) * np.minimum(1, t / 0.004)


def noise(d, decay, smooth):
    s = np.convolve(rng.normal(size=int(d * R)), np.ones(smooth) / smooth, "same") * np.sqrt(smooth)
    return s * np.exp(-np.arange(len(s)) / R * decay)


BELL = ((1, 1), (2.01, .6), (2.76, .5), (5.4, .25), (0.5, .5))
SFX = {
    "bell": lambda: tone(196, 5, 0.9, BELL) * .34,
    "hit": lambda: tone(46, 2.2, 1.8, ((1, 1), (1.5, .4))) * .7 + noise(2.2, 5, 60) * .16,
    "step": lambda: noise(.12, 45, 24) * .16,
    "knock": lambda: tone(140, .22, 30) * .6 + noise(.22, 50, 12) * .25,
    "lamp": lambda: noise(.3, 70, 4) * .3 + tone(2100, .3, 14) * .06,
    "heart": lambda: np.concatenate([tone(52, .2, 14) * .8, tone(46, .5, 10) * .6]),
    "rise": lambda: np.sin(2 * np.pi * np.cumsum(np.linspace(90, 420, int(1.6 * R))) / R) * np.linspace(0, 1, int(1.6 * R)) ** 2 * .22,
}
# Halk, sötét alap: két elhangolt mély hang és egy távoli zenedoboz saját dallammal
t = np.arange(N) / R
mix[:N] += (np.sin(2 * np.pi * 55 * t) + np.sin(2 * np.pi * 55.4 * t) + .5 * np.sin(2 * np.pi * 82.2 * t)) * .05 * np.minimum(1, t / 1.5)
for k, semi in enumerate([0, 3, 7, 6, 3, 0, -4, -1] * 20):
    at = .4 + k * .52
    if at < spec["total"] - 1:
        put(at, tone(523.25 * 2 ** (semi / 12), 1.6, 3.6, ((1, 1), (3, .22), (6.1, .08))), .07)
for at, name in spec["sfx"]:
    put(at, SFX[name]())
if spec.get("voice"):
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", spec["file"], "-f", "f32le", "-ac", "1", "-ar", str(R), "-"])
    said, talk = np.frombuffer(raw, "<f4"), np.zeros(len(mix))
    said = said / max(.05, np.abs(said).max())
    for at, a, b in spec["voice"]:
        s = said[int(max(0, a - .04) * R):int((b + .12) * R)].copy()
        fade = min(len(s) // 2, int(.03 * R))
        s[:fade] *= np.linspace(0, 1, fade)
        s[-fade:] *= np.linspace(1, 0, fade)
        talk[int((at - .04) * R):][:len(s)] += s
    # Beszéd közben halkul a zene és a hangeffekt
    loud = np.convolve(np.abs(talk)[::100], np.ones(110) / 110, "same").repeat(100)[:len(mix)]
    mix = mix * (1 - .6 * np.clip(np.pad(loud, (0, len(mix) - len(loud))) * 14, 0, 1)) * .8 + talk * .75
mix = np.tanh(mix[:N] * 1.25)
mix[-int(.4 * R):] *= np.linspace(1, 0, int(.4 * R))
with wave.open(sys.argv[2], "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes((mix * 30000).astype("<i2").tobytes())
