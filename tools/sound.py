"""Makes every sound file in audio/ from free recordings and a little maths. Run: "$PY" tools/sound.py <folder with the recordings> [name ...]"""
import sys
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt, lfilter, resample_poly, fftconvolve

SR = 44100
AUDIO = Path(__file__).resolve().parents[1] / "audio"


def loudness(x, window=0.4, gate=True):
    """Loudness as the ear hears it (ITU BS.1770). gate=False gives the loudest moment instead of the average."""
    x = np.atleast_2d(x.T).T
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x, axis=0)
    y = lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], y, axis=0)
    size = int(window * SR)
    if len(y) < size:
        y = np.pad(y, ((0, size - len(y)), (0, 0)))
    total = np.cumsum(np.pad((y ** 2).sum(1), (1, 0)))
    step = size // 4
    power = (total[size::step] - total[:-size:step][: len(total[size::step])]) / size + 1e-12
    db = -0.691 + 10 * np.log10(power)
    if not gate:
        return db.max()
    loud = power[db > -70]
    loud = loud[-0.691 + 10 * np.log10(loud) > -0.691 + 10 * np.log10(loud.mean()) - 10]
    return -0.691 + 10 * np.log10(loud.mean())


def save(path, x, small=0.5):
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.clip(x, -1, 1).astype(np.float32)
    if path.suffix == ".wav":
        return sf.write(path, x, SR, subtype="PCM_16")
    with sf.SoundFile(path, "w", SR, 1 if x.ndim == 1 else x.shape[1], format="OGG", subtype="VORBIS", compression_level=small) as f:
        for i in range(0, len(x), 8192):                # the encoder overflows its stack on long writes
            f.write(x[i:i + 8192])


# ---------------------------------------------------------------- small tools

ROOT = Path(".")
FILES = {}


def src(name, a=0.0, b=None, ears=1):
    """Seconds a to b of the recording with this file name."""
    if not FILES:
        FILES.update({p.name: p for d in ("dl/snd", "src") for p in sorted((ROOT / d).rglob("*.*"))})
    with sf.SoundFile(FILES[name]) as f:
        f.seek(int(a * f.samplerate))
        x = f.read(-1 if b is None else int((b - a) * f.samplerate), always_2d=True)
        rate = f.samplerate
    x = x.mean(1) if ears == 1 else np.repeat(x, 2, 1)[:, :2] if x.shape[1] == 1 else x[:, :2]
    if rate != SR:
        d = np.gcd(rate, SR)
        x = resample_poly(x, SR // d, rate // d, axis=0)
    return x


def lp(x, hz, order=2): return sosfilt(butter(order, hz, "low", fs=SR, output="sos"), x, axis=0)
def hp(x, hz, order=2): return sosfilt(butter(order, hz, "high", fs=SR, output="sos"), x, axis=0)
def bp(x, a, b, order=1): return sosfilt(butter(order, [a, b], "band", fs=SR, output="sos"), x, axis=0)
def secs(s): return np.arange(int(s * SR)) / SR
def hiss(rng, s): return rng.standard_normal(int(s * SR))
def unit(x): return x / (np.abs(x).max() + 1e-9)


def speed(x, r):
    """Plays faster (r above 1, higher) or slower (lower)."""
    at = np.arange(0, len(x) - 1, r)
    return np.interp(at, np.arange(len(x)), x)


def mixed(*layers):
    """layers: (sound, second it starts, strength)."""
    out = np.zeros(max(int(at * SR) + len(x) for x, at, _ in layers))
    for x, at, g in layers:
        i = int(at * SR)
        out[i:i + len(x)] += unit(x) * g
    return out


def ring(s, tones, attack=0.001):
    """tones: (hertz, strength, seconds until it is almost gone)."""
    t = secs(s)
    x = sum(g * np.exp(-6.9 * t / d) * np.sin(2 * np.pi * hz * t + i) for i, (hz, g, d) in enumerate(tones))
    return x * np.clip(t / attack, 0, 1)


def shape(s, *points):
    """A strength curve through (second, value)."""
    t, v = zip(*points)
    return np.interp(secs(s), t, v)


def drawn(x, *points):
    """The sound with a strength curve through (second, value)."""
    t, v = zip(*points)
    return x * np.interp(np.arange(len(x)) / SR, t, v)


def wander(rng, s, hz):
    x = lp(rng.standard_normal(int(s * SR / 64) + 4000).repeat(1), min(hz * 64, SR * .45))[4000:]
    x = np.interp(secs(s) * SR / 64, np.arange(len(x)), x)
    return x / (x.std() + 1e-9)


def grains(rng, s, per_second, grain, spread=0.6):
    """Many small sounds scattered over s seconds, wrapped round so the end meets the start."""
    n = int(s * SR)
    out = np.zeros(n)
    for at in rng.integers(0, n, int(s * per_second)):
        g = grain(rng) * np.exp(rng.normal(0, spread))
        out[(at + np.arange(len(g))) % n] += g
    return out


def round_loop(x, s, cross=1.5, even=2.0):
    """Cuts s seconds that repeat without a seam, and evens out slow changes in strength."""
    mono = x if x.ndim == 1 else x.mean(1)
    size = int(even * SR)
    power = np.convolve(np.pad(mono ** 2, size // 2, mode="reflect"), np.ones(size) / size, "same")[size // 2:][: len(mono)] if size < 1 else \
        _box(mono ** 2, size)
    gain = (np.sqrt(power.mean()) / np.sqrt(power + 1e-12)) ** 0.7
    x = x * (gain if x.ndim == 1 else gain[:, None])
    n, c = int(s * SR), int(cross * SR)
    assert len(x) >= n + c, f"needs {(n + c) / SR:.1f} s, has {len(x) / SR:.1f}"
    up = np.sin(np.linspace(0, np.pi / 2, c))
    up = up if x.ndim == 1 else up[:, None]
    return np.concatenate([x[:c] * up + x[n:n + c] * up[::-1], x[c:n]])


def hit(x):
    """Starts where the blow lands, so the hand and the ear agree."""
    return x[max(0, np.argmax(np.abs(x) > np.abs(x).max() * .3) - 130):]


def around(change, x, s=0.5):
    """Applies a filter to a loop as if it had already been playing."""
    n = int(s * SR)
    return change(np.concatenate([x[-n:], x]))[n:]


def _box(p, size):
    total = np.cumsum(np.pad(p, (size // 2 + 1, size // 2), mode="reflect"))
    return (total[size:] - total[:-size])[: len(p)] / size


def limited(x, ceiling, mode="nearest"):
    """Turns single spikes down, starting a moment before they come, so nothing clips and nothing crackles."""
    peak = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    gain = np.minimum(1, 10 ** (ceiling / 20) / (peak + 1e-9))
    gain = uniform_filter1d(minimum_filter1d(gain, 177, mode=mode), 177, mode=mode)
    return x * (gain if x.ndim == 1 else gain[:, None])


def pressed(x, hard):
    """Presses a heavy sound together, so it can be loud without clipping."""
    return np.tanh(unit(x) * hard)


def finish(x, lufs, fade=0.02):
    """Trims silence, softens both ends, sets the loudness; peaks stay under the ceiling."""
    x = x - x.mean()
    loud = np.abs(x) > np.abs(x).max() * 10 ** (-46 / 20)
    x = x[max(0, np.argmax(loud) - 60): len(x) - max(0, np.argmax(loud[::-1]) - int(0.03 * SR))].copy()
    x[:60] *= np.linspace(0, 1, 60)
    n = min(int(fade * SR), len(x) // 3)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    ceiling = min(-3, lufs + 17)                                        # a tiny click must not stab
    x *= 10 ** ((lufs - loudness(x, gate=False)) / 20)
    x *= min(1, 10 ** ((ceiling + 20) / 20) / np.abs(x).max())
    return limited(x, ceiling)


# ---------------------------------------------------------------- made sounds

WOOD = [(290, 1, .05), (470, .9, .045), (810, .7, .035), (1350, .6, .025), (2200, .4, .018), (3300, .25, .012)]


def creak(rng, s, low, high):
    """Dry wood sticks and slips: a row of tiny knocks whose pace rises and falls."""
    n = int(s * SR)
    pace = low + (high - low) * np.clip(np.sin(np.linspace(0, np.pi, n)) + .25 * wander(rng, s, 3), 0.05, 1.3)
    ticks = np.flatnonzero(np.diff(np.floor(np.cumsum(pace) / SR)))
    knocks = [ring(.06, [(hz * rng.uniform(.9, 1.1), g * rng.uniform(.4, 1.2), d) for hz, g, d in WOOD], .0004) for _ in range(6)]
    out = np.zeros(n + len(knocks[0]) + 99)
    for i in ticks:
        j = i + int(rng.uniform(0, .12) * SR / pace[i])
        out[j:j + len(knocks[0])] += knocks[rng.integers(6)] * rng.uniform(.4, 1) * np.sin(np.pi * i / n) ** .5
    return out


def match(rng):
    s = 1.3
    rasp = bp(hiss(rng, s), 1800, 7000) * shape(s, (0, 0), (.02, 1), (.16, .8), (.24, 0), (s, 0)) * (1 + .7 * np.clip(wander(rng, s, 70), -1, 2))
    flare = bp(hiss(rng, s), 250, 3200) * shape(s, (0, 0), (.17, 0), (.27, 1), (.5, .5), (1.2, .06), (s, 0)) * (1 + .3 * wander(rng, s, 25))
    return rasp * .8 + flare


def whoosh(rng):
    s = 2.0
    body = lp(hiss(rng, s), 420) * 3.2 * shape(s, (0, 0), (.22, 1), (.6, .6), (1.9, 0), (s, 0)) * (1 + .45 * wander(rng, s, 14))
    air = bp(hiss(rng, s), 500, 2400) * shape(s, (0, 0), (.18, 1), (.5, .3), (1.5, 0), (s, 0)) * (1 + .4 * wander(rng, s, 20))
    return mixed((body + air * .7, 0, 1), (drawn(src("07_Fire_After_Rain_Forest.mp3", 30 + 8 * rng.random(), 40)[: int(1.9 * SR)], (0, 0), (.3, 1), (1.9, 0)), .1, .5))


def cloth(rng, s, order=1):
    x = bp(hiss(rng, s), 350, 3000) * np.clip(shape(s, (0, 0), (s * .3, 1), (s * .6, .5), (s, 0)) * (1 + .6 * wander(rng, s, 12)), 0, None)
    return x[::order]


def broom(rng):
    """One stroke of a straw broom: many thin stems over earth."""
    s = rng.uniform(.5, .62)
    stems = grains(rng, s, 900, lambda r: bp(r.standard_normal(130), 1500, 7500) * np.exp(-np.arange(130) / 30), .8)
    drag = bp(hiss(rng, s), 700, 4500)
    return (stems / stems.std() + .7 * drag / drag.std()) * shape(s, (0, 0), (s * .25, .7), (s * .7, 1), (s, 0)) ** 1.3


def pant(rng):
    """A happy dog: in and out, five times."""
    parts, at = [], 0.0
    for i in range(10):
        s = .15 if i % 2 else .12
        breath = bp(hiss(rng, s), 700 if i % 2 else 1100, 2300 if i % 2 else 3300, 2) * np.sin(np.linspace(0, np.pi, int(s * SR))) ** 1.4
        parts.append((breath, at, (1 if i % 2 else .55) * rng.uniform(.85, 1)))
        at += s + rng.uniform(.015, .035)
    return mixed(*parts)


def cow(rng, s, low):
    """A long low call: throat pulses through a big mouth that opens and closes."""
    t = secs(s) / s
    hz = low * np.interp(t, [0, .15, .55, .85, 1], [.82, 1.05, 1.22, 1.08, .75]) * (1 + .006 * wander(rng, s, 9))
    turn = np.cumsum(hz) / SR
    throat = 2 * (turn % 1) - 1 + .10 * hiss(rng, s)[: len(turn)] * (.5 + .5 * np.sin(2 * np.pi * turn))
    throat = lp(throat, 1500, 1)
    shut, wide = np.zeros(len(t)), np.zeros(len(t))
    for hz_, q, g in ((210, 5, 1), (480, 5, .25), (2100, 6, .05)): shut += g * bp(throat, hz_ * (1 - .5 / q), hz_ * (1 + .5 / q))
    for hz_, q, g in ((330, 4, 1), (760, 5, .8), (1250, 6, .35), (2500, 7, .12)): wide += g * bp(throat, hz_ * (1 - .5 / q), hz_ * (1 + .5 / q))
    opening = np.interp(t, [0, .22, .4, .8, 1], [0, .1, .9, .75, .1])
    return (shut * (1 - opening) + wide * opening) * np.interp(t, [0, .08, .3, .8, 1], [0, .55, 1, .8, 0])


def bird_whistle(rng, notes):
    """notes: (second, length, hertz at the start, hertz at the end)."""
    s = max(at + length for at, length, *_ in notes) + .5
    out = np.zeros(int(s * SR))
    for at, length, a, b in notes:
        t = np.linspace(0, 1, int(length * SR))
        turn = 2 * np.pi * np.cumsum(a + (b - a) * t ** 1.5 + 25 * np.sin(np.pi * t)) / SR
        x = (np.sin(turn) + .06 * np.sin(2 * turn) + .02 * np.sin(3 * turn)) * np.sin(np.pi * t ** .8) ** .7
        x += .03 * bp(rng.standard_normal(len(t)), 500, 1400) * np.sin(np.pi * t)
        out[int(at * SR):][: len(x)] += x
    return far_away(rng, out)


def far_away(rng, x, wet=.35, s=1.4):
    """Hills answer."""
    tail = bp(hiss(rng, s), 200, 2600) * 10 ** (-3 * secs(s) / s) * np.clip(secs(s) / .05, 0, 1)
    tail /= np.sqrt((tail ** 2).sum())
    return np.pad(x, (0, len(tail) - 1)) + wet * fftconvolve(x, tail)


def robot(kind, rng):
    """Kanchha: old brass, small springs, a voice like a music box in a kettle."""
    shell = lambda x: x + .5 * bp(x, 700, 1100) + .35 * bp(x, 1900, 2500)
    if kind == "squeak":
        s = rng.uniform(.28, .4)
        t = secs(s)
        hz = 620 * rng.uniform(.9, 1.15) * (1 + .35 * np.sin(np.pi * t / s) + .03 * wander(rng, s, 30))
        turn = 2 * np.pi * np.cumsum(hz) / SR
        x = (np.sin(turn) + .5 * np.sin(2 * turn) + .25 * np.sin(3 * turn)) * (1 + .5 * wander(rng, s, 55)) * np.sin(np.pi * t / s)
        return mixed((lp(shell(x), 4200), 0, 1), (ring(.12, [(940, 1, .1), (2310, .5, .06)]), s, .35))
    if kind == "beep":
        out = []
        for i, hz in enumerate(rng.permutation([523, 659, 784])[: 2]):
            t = secs(.17)
            x = np.sin(2 * np.pi * hz * t + .8 * np.sin(2 * np.pi * hz * 2.01 * t) * np.exp(-t / .05)) * np.sin(np.pi * t / .17) ** .6
            out.append((shell(lp(x, 3500)), i * .19, 1 - .15 * i))
        return mixed(*out)
    s = 1.25
    t = secs(s) / s
    hz = 440 * 2 ** (-(7 / 12) * np.clip((t - .25) / .6, 0, 1) ** 1.3) * (1 + .012 * np.sin(2 * np.pi * 5.5 * t * s) * t)
    turn = 2 * np.pi * np.cumsum(hz) / SR
    x = (np.sin(turn) + .35 * np.sin(2 * turn) + .16 * np.sin(3 * turn)) * np.interp(t, [0, .06, .7, 1], [0, 1, .7, 0])
    return mixed((lp(shell(x), 2800), 0, 1), (creak(rng, .4, 20, 45), .8, .12))


def thunder(rng, s):
    x = np.cumsum(hiss(rng, s)); x = hp(lp(x, 150), 28)
    rolls = sum(g * np.exp(-((secs(s) - at) / w) ** 2) for at, w, g in
                [(s * .18, .35, .6), (s * .28, .7, 1)] + [(rng.uniform(.35, .8) * s, rng.uniform(.4, 1.1), rng.uniform(.25, .6)) for _ in range(4)])
    return x * rolls * (1 + .5 * wander(rng, s, 5)).clip(.1) * np.interp(secs(s), [0, .4, s - 1.5, s], [0, 1, 1, 0])


BOWL = lambda hz, live: [(hz, 1, 6 * live), (hz * 1.0028, .6, 6 * live), (hz * 2.76, .45, 3.5 * live), (hz * 2.765, .3, 3.4 * live), (hz * 5.2, .16, 1.6 * live), (hz * 8.4, .05, .8 * live)]


def horn(rng, song, wrong=(0, -38, 22)):
    """The pride of every mountain bus: an air horn with three trumpets, none of them quite in tune with the others.
    song: (second, length, trumpets)."""
    s = max(at + long for at, long, _ in song) + .1
    out = np.zeros(int(s * SR))
    for at, long, trumpets in song:
        for k in trumpets:
            t = secs(long)
            air = np.interp(t, [0, .05, long - .09, long], [0, 1, 1, 0])
            hz = (392, 494, 587)[k] * 2 ** (wrong[k] / 1200) * (.94 + .06 * np.clip(t / .07, 0, 1)) * (1 + .003 * wander(rng, long, 9)) * (1 - .05 * np.clip((t - long + .09) / .09, 0, 1))
            turn = 2 * np.pi * np.cumsum(hz) / SR
            x = sum(np.sin(h * turn + h) * h ** -.75 * air ** (1 + h * .12) for h in range(1, 15))
            x = x + .9 * bp(x, 900, 1500) + .5 * bp(x, 2300, 3000)                   # the flare of the trumpet
            out[int(at * SR):][: len(x)] += lp(x, 4200)
    return far_away(rng, out, .3, 1.8)


def metal(hz, live=1.0):
    """Bronze as thick as a hand: low, short, a little sour."""
    return [(hz, 1, 1.1 * live), (hz * 1.47, .5, .8 * live), (hz * 2.09, .55, .6 * live), (hz * 2.76, .3, .4 * live), (hz * 4.1, .15, .2 * live)]


def grind(rng, s, depth=1.0):
    """Stone turns on bronze: many small slips, each one a grain."""
    slips = np.clip(wander(rng, s, 26), -.6, 2.5) + .7
    stone = lp(hiss(rng, s), 520, 1) * 1.6 + .5 * bp(hiss(rng, s), 600, 2200)
    hum = bp(hiss(rng, s), 98 * .96, 98 * 1.05, 2) * 22 + bp(hiss(rng, s), 205, 216, 2) * 9
    return (stone * slips + depth * hum * (.6 + .4 * slips)) * shape(s, (0, 0), (s * .2, .8), (s * .8, 1), (s, 0))


def laughs(rng, people, s, start=.5):
    """So many people laugh together. Every voice comes from the recordings, higher or lower, at its own moment."""
    clips = [("Laughter.wav", .55, 2.7), ("Laughter.wav", 2.95, 4.85), ("Laughter.wav", 7.1, 8.6), ("Laughters.ogg", 37.5, 39.3), ("Laughters.ogg", 45.2, 47.2), ("Laughters.ogg", 52.4, 54.4),
             ("Laughters.ogg", .7, 2.4), ("Laughters.ogg", 31.8, 32.9), ("group_giggling.ogg", 0, 2.1), ("group_giggling.ogg", 2.1, 5.2)]
    parts = []
    for i in range(people):
        f, a, b = clips[(i * 7 + rng.integers(3)) % len(clips)]
        x = speed(hp(src(f, a, b), 170), rng.uniform(.8, 1.22))[: int((s - .1) * SR)]
        x = drawn(x, (0, 1), (max(.1, len(x) / SR - .25), 1), (len(x) / SR, 0))
        parts.append((x, rng.uniform(0, start), rng.uniform(.5, 1)))
    return mixed(*parts)[: int(s * SR)]


def tune_fx(text, sa, s, step, soft=.2):
    import sound_music as m
    rng = np.random.default_rng(3); n = int(s * SR)
    return m.lute(rng, n, m.tune(text, sa), lambda b: .05 + np.asarray(b, float) * step, .7, soft, 1, .01)


STAR = (1174.7, 1318.5, 1760)          # S R P in D: the three notes of the star, everywhere the same


def pick(rng, *files): return [src(f) for f in files]


def hum(rng, base, size, notes):
    """Somebody says something, and you hear only the tune of it: a throat, a nose, a mouth that opens a little. No word in any language.
    base: hertz; size: 1 for a man, more for a smaller head; notes: (second, length, half tones at the start, at the end, how far the mouth opens)."""
    parts = []
    for at, long, a, b, wide in notes:
        t = secs(long); k = t / long
        hz = base * 2 ** ((a + (b - a) * k ** 1.3 + .7 * np.sin(np.pi * k)) / 12) * (1 + .004 * np.sin(2 * np.pi * 5.2 * t) + .003 * wander(rng, long, 8))
        turn = 2 * np.pi * np.cumsum(hz) / SR
        throat = sum(np.sin(h * turn + h) * h ** -1.25 for h in range(1, int(3600 / base)))
        nose = bp(throat, 210 * size, 330 * size) + .12 * bp(throat, 900 * size, 1200 * size)
        low, high = ((460, 850), (620, 1100), (400, 1700), (330, 760))[rng.integers(4)]          # o, a, e, u
        mouth = bp(throat, low * size * .85, low * size * 1.15) + .55 * bp(throat, high * size * .9, high * size * 1.1) + .06 * bp(throat, 2300 * size, 2700 * size)
        opens = wide * np.sin(np.pi * np.clip(k * 1.15 - .12, 0, 1)) ** .8
        breath = .03 * bp(hiss(rng, long)[: len(t)], 900, 2600)
        parts.append((lp((unit(nose) * (1 - opens) + unit(mouth) * opens + breath) * np.interp(t, [0, .035, long * .55, long], [0, 1, .8, 0]) ** 1.2, 2600 * size ** .5), at, .75 + .25 * wide))
    return mixed(*parts)


## the tunes of five things people say: a question, a friendly one, a little story, a surprise, a thought
SAID = [[(0, .17, 0, 1, .3), (.2, .30, 2, 6, .7)],
        [(0, .15, 3, 3, .7), (.17, .14, 4, 3, .3), (.33, .33, 2, -2, .8)],
        [(0, .13, 0, 1, .4), (.15, .13, 3, 3, .8), (.30, .13, 1, 1, .3), (.45, .14, 4, 3, .8), (.62, .30, 1, -3, .5)],
        [(0, .30, 2, 7, .9), (.36, .22, 3, 0, .4)],
        [(0, .34, 1, -1, .05), (.40, .15, 2, 2, .7), (.57, .28, 0, -3, .4)]]


def kalimba(hz, live=1.0):
    """A thin iron tongue on a small box, plucked with the thumb."""
    return [(hz, 1, .9 * live), (hz * 2, .22, .45 * live), (hz * 3.01, .06, .25 * live), (hz * 5.4, .09, .07 * live)]


def drop(rng, a, b, s=.09):
    """A small round pop: a tone that jumps up and is gone."""
    t = secs(s)
    return np.sin(2 * np.pi * np.cumsum(a + (b - a) * (t / s) ** .6) / SR) * np.exp(-t / (s * .3)) * np.clip(t / .003, 0, 1)


def flight(rng):
    """Small wings, away: many quick strokes that get fainter."""
    s = .85; t = secs(s); strokes = 2 * np.pi * np.cumsum(np.interp(t, [0, .2, s], [27, 22, 17])) / SR
    return lp(bp(hiss(rng, s), 500, 3000), 3400) * np.clip(np.sin(strokes), 0, 1) ** 1.6 * shape(s, (0, 0), (.04, 1), (.35, .5), (s, 0)) ** 1.5


def slaps(rng, i):
    """Washing at the tap: wet cloth on a flat stone, twice or three times, and the water that runs off."""
    gap = rng.uniform(.52, .62); wet = lambda k: mixed((lp(hiss(rng, .16), 900) * shape(.16, (0, 0), (.006, 1), (.05, .35), (.16, 0)), 0, 1), (lp(speed(src("splash_0%d.ogg" % (3 + (i + k) % 5)), 1.1), 3000), .01, .45))
    return mixed(*[(wet(k), gap * k, 1 - .15 * k) for k in range(2 + i % 2)], (lp(src("bubble_0%d.ogg" % (1 + i % 3)), 2500), gap * 2.6, .2))


# ---------------------------------------------------------------- every one-shot: name: (loudest moment in LUFS, its variants)

def shots():
    r = np.random.default_rng
    many = lambda pattern, *numbers: [src(pattern % n) for n in numbers]
    board = [14.29, 22.45, 25.29, 42.19, 49.38, 60.13]
    pour = lambda a, b: src("kitchensink01.wav", a, b)
    voice = lambda a, b, c: drawn(lp(hp(mixed((src("Market_recorded_audio_of_transaction.ogg", a, a + 3.6), 0, 1), (src("Market_recorded_audio.ogg", b, b + 3.4), .3, .8),
                                        (src("Market_activities_taking_place_record.ogg", c, c + 3), .1, .7)), 140), 750), (0, 0), (.5, 1), (2.9, 1), (3.7, 0))
    return {
        # the house
        "door_creak": (-23, lambda: [speed(src("qubodup-DoorOpen04.ogg", .16, .53), .55), speed(src("qubodup-DoorOpen03.ogg", .33, .54), .42), creak(r(1), 1.1, 14, 46), creak(r(2), .8, 20, 60)]),
        "door_open": (-23, lambda: many("qubodup-DoorOpen%02d.ogg", 1, 5, 7)),
        "door": (-25, lambda: [mixed((x, 0, 1), (creak(r(40 + i), .6, 14, 40), .15, .16)) for i, x in enumerate(many("qubodup-DoorOpen%02d.ogg", 1, 5, 7))]),       # swings either way
        "shutter": (-26, lambda: [mixed((creak(r(44 + i), .4, 24, 70), 0, .14), (lp(src("wood_close_0%d.ogg" % (1 + i % 2)), 5000), .3, 1), (lp(src("wood_misc_0%d.ogg" % (i + 1)), 4000), .05, .3)) for i in range(3)]),
        "door_close": (-21, lambda: [hit(x) for x in many("qubodup-DoorClose%02d.ogg", 1, 3, 5)]),
        "door_fall": (-14, lambda: [pressed(mixed((creak(r(3 + i), .7, 16, 70), 0, .30), (lp(hiss(r(5), .5), 500) * shape(.5, (0, 0), (.45, 1), (.5, 0)), .5, .25),
                                          (speed(src("wood_slam_01.ogg"), .72), .95, 1), (ring(.6, [(52, 1, .5), (83, .6, .3), (131, .4, .2)]), .95, .9),
                                          (lp(speed(src("wood_falling_0%d.ogg" % (2 + i)), .85), 5000), 1.12, .4),
                                          (bp(hiss(r(6), 1.6), 600, 3500) * shape(1.6, (0, 0), (.1, 1), (1.6, 0)) ** 2, 1.0, .08)), 3) for i in range(2)]),
        "knock": (-22, lambda: [mixed(*[(lp(src("wood_hit_0%d.ogg" % k), 2600), at, g) for at, g in ((0, .9), (.23, 1), (.45, .85))]) for k in (1, 4)]),
        "stove_door": (-24, lambda: [mixed((speed(src("metal_open_01.ogg"), .8), 0, 1), (creak(r(8), .3, 40, 90), .05, .15)), speed(src("metal_close_01.ogg"), .78)]),
        "match": (-26, lambda: [match(r(i)) for i in (1, 2, 3)]),
        "fire_whoosh": (-22, lambda: [whoosh(r(i)) for i in (1, 2)]),
        "log_pick": (-27, lambda: many("item_wood_0%d.ogg", 1, 2, 3)),
        "log_drop": (-20, lambda: [hit(lp(speed(x, .85), 6000)) for x in many("wood_falling_0%d.ogg", 1, 3, 4, 5)]),
        "drawer": (-25, lambda: [mixed((bp(hiss(r(i), .45), 250, 2600) * shape(.45, (0, 0), (.1, .8), (.4, 1), (.45, 0)) * (1 + .5 * wander(r(i), .45, 40)), 0, .35),
                                       (lp(src("wood_close_0%d.ogg" % i), 4000), .38, 1)) for i in (1, 2)]),
        "switch": (-27, lambda: [lp(x, 7000) for x in many("sfx100v2_switch_0%d.ogg", 1, 2)]),
        "tap": (-26, lambda: [mixed((creak(r(20 + i), .22, 60, 160), 0, .25), (drawn(lp(pour(4 + i, 5.4 + i), 4500), (0, 0), (.12, 1), (1.05, .9), (1.4, 0)), .18, 1),
                                    (speed(src("bubble_01.ogg"), 1.3), 1.65, .25)) for i in range(2)]),
        "sit": (-31, lambda: [mixed((cloth(r(i), .5), 0, 1), (creak(r(i), .35, 12, 30), .25, .5)) for i in (1, 2, 3)]),
        "stand": (-31, lambda: [mixed((creak(r(i), .25, 14, 34), 0, .4), (cloth(r(i), .45, -1), .08, 1)) for i in (4, 5)]),
        "lamp_on": (-22, lambda: [mixed((lp(src("sfx100v2_switch_01.ogg"), 5000), 0, .35), (match(r(9 + i))[int(.17 * SR):], .1, .35),
                                        (ring(4.5, BOWL(hz, .8), .05), .28, .55), (ring(4.0, BOWL(hz * 1.5, .7), .09), .55, .35)) for i, hz in enumerate((392, 440, 349))]),
        "lamp_off": (-28, lambda: [mixed((lp(src("sfx100v2_switch_0%d.ogg" % (1 + i)), 4000), 0, .6), (lp(hiss(r(48 + i), .35), 900) * shape(.35, (0, 0), (.04, 1), (.35, 0)) ** 2, .06, .5)) for i in (0, 1)]),
        # paper
        "paper": (-29, lambda: [hp(x, 120) for x in many("paper_0%d.ogg", 1, 2, 3)]),
        "page": (-29, lambda: many("book_flip.%d.ogg", 1, 4, 6, 9)),
        "book": (-28, lambda: [mixed((lp(src("book_0%d.ogg" % i), 5000), 0, 1), (cloth(r(i), .3), .05, .3)) for i in (1, 2, 4)]),
        "notebook": (-27, lambda: many("book_0%d.ogg", 1, 2, 3)),
        # cooking and tea
        "pour_tea": (-26, lambda: [hp(src("pour_tea.wav", 1.8, 5.4), 150), speed(hp(src("pour_tea.wav", 1.8, 5.0), 150), 1.1)]),
        "cup": (-28, lambda: [lp(x, 7000) for x in [src("cup_on_table_01.ogg"), src("dishes_01.ogg"), src("dishes_03.ogg")]]),
        "kettle": (-27, lambda: [mixed((drawn(lp(src("boiling.wav", a, a + 3.2), 3000), (0, 0), (.6, 1), (2.6, 1), (3.2, 0)), 0, .8),
                                       (bp(hiss(r(i), 3), 1500, 5000) * shape(3, (0, 0), (1.2, 1), (2.4, .8), (3, 0)) * (1 + .2 * wander(r(i), 3, 8)), .1, .22),
                                       (grains(r(i), 2.4, 9, lambda q: ring(.09, [(1240 * q.uniform(.97, 1.03), 1, .08), (2870, .5, .05)]), .5), .5, .3)) for i, a in ((1, 20), (2, 60))]),
        "chop": (-23, lambda: [hit(lp(src("kitchencuttingboard01.wav", a, a + .33), 6500)) for a in board]),
        "sizzle": (-26, lambda: [drawn(lp(hp(src("fryingpan01.wav", a, a + 3), 350), 5200, 1), (0, 0), (.05, 1), (.6, .75), (2.2, .5), (3, 0)) for a in (3, 24, 47)]),
        "stir": (-28, lambda: [mixed((lp(speed(src("forkonplate01.wav", a, b), .8), 3200), 0, 1), (speed(src("bubble_0%d.ogg" % i), .8), .4, .3)) for i, a, b in ((1, 9.0, 10.45), (2, 11.05, 12.7), (3, 16.1, 17.6))]),
        "pots": (-25, lambda: [lp(x, 3800) for x in [src("pot_01.ogg"), src("pot_02.ogg"), src("dishes_02.ogg"), src("dishes_04.ogg")]]),
        "water_pot": (-24, lambda: [mixed((lp(src("pot_0%d.ogg" % i), 3000), 0, 1), (lp(speed(src("splash_0%d.ogg" % (i + 2)), .7), 1800), .12, .45), (speed(src("bubble_0%d.ogg" % i), .7), .5, .3)) for i in (1, 2)]),
        # fishing
        "cast": (-28, lambda: [bp(hiss(r(60 + i), .5), 500, 3600) * shape(.5, (0, 0), (.16, .5), (.24, 1), (.33, .25), (.5, 0)) ** 1.6 for i in range(2)]),
        "plop": (-29, lambda: [mixed((lp(speed(src("bubble_0%d.ogg" % i), .95), 3500), 0, 1), (lp(speed(src("splash_0%d.ogg" % (i + 1)), 1.3), 3000), .01, .3)) for i in (1, 2, 3)]),
        "nibble": (-33, lambda: [lp(speed(src("bubble_0%d.ogg" % i), 1.5), 5000) for i in (1, 2, 3)]),
        "bite": (-22, lambda: [mixed((lp(speed(src("bubble_0%d.ogg" % i), .6), 1800), 0, 1), (lp(speed(src("splash_0%d.ogg" % (i + 3)), .8), 3800), .03, .8)) for i in (1, 2)]),
        "fish_splash": (-23, lambda: [lp(hp(speed(src("splash_%02d.ogg" % i), k), 150), 6500) for i, k in ((3, 1.0), (5, .9), (7, 1.05), (9, .95))]),
        "rod_creak": (-31, lambda: [creak(r(64 + i), .7, 22, 60) for i in range(3)]),
        # the farm and the paths
        "dig": (-22, lambda: [hp(speed(src("dig_underground_1.mp3", .1, 1.75), k), 60) for k in (.92, 1.04, 1.16)]),
        "hoe": (-22, lambda: [mixed((lp(src("wood_hit_02.ogg"), 900), 0, .6), (drawn(hp(speed(src("dig_underground_1.mp3", .45, .95), k), 80), (0, 1), (.15, .8), (.5 / k, 0)), .01, 1),
                                    (ring(.15, [(2350 * k, 1, .1), (3900, .4, .06)]), 0, .10)) for k in (1.1, 1.2, 1.32)]),
        "plant": (-28, lambda: [mixed((lp(speed(src("Fantozzi-Sand%s.ogg" % a), .75), 2500), 0, .8), (lp(speed(src("mud02.ogg"), .8), 2500), .28, 1), (lp(speed(src("Fantozzi-Sand%s.ogg" % b), .7), 2200), .55, .8)) for a, b in (("L1", "R1"), ("L2", "R3"), ("L3", "R2"))]),
        "water_plants": (-27, lambda: [mixed((drawn(lp(hp(pour(a, a + 3), 700), 5200, 1), (0, 0), (.4, .8), (1.2, .6), (2.3, 1), (3, 0)), 0, 1),
                                             (grains(r(a), 2.6, 26, lambda q: ring(.05, [(q.uniform(700, 1900), 1, .035)], .002), .5), .3, .4)) for a in (10, 16)]),
        "pick_crop": (-27, lambda: [mixed((speed(src("leaves0%d.ogg" % i), .8), 0, 1), (lp(src("wood_cracking_0%d.ogg" % k), 5000), .2, .45), (speed(src("leaves02.ogg"), .95), .3, .6)) for i, k in ((1, 1), (2, 2), (1, 4))]),
        "stone_set": (-20, lambda: [mixed((hit(speed(src("item_stone_0%d.ogg" % i), .72)), 0, 1), (ring(.25, [(74, 1, .2), (121, .6, .12)]), .02, .5), (lp(src("sfx100v2_stones_0%d.ogg" % (1 + i % 3)), 5000), .2, .25)) for i in (1, 2, 3, 4)]),
        "sweep": (-29, lambda: [broom(r(i)) for i in range(1, 6)]),
        # the market
        "coin": (-27, lambda: [lp(x, 8000) for x in [src("item_coins_01.ogg"), src("coin_drop.ogg", .42, 1.2)]]),
        "coins": (-26, lambda: [lp(x, 8000) for x in many("item_coins_0%d.ogg", 2, 3, 4)]),
        "scales": (-27, lambda: [mixed((lp(src("chain_0%d.ogg" % i), 6000), 0, .35), (ring(1.2, [(612 * k, 1, .7), (1490 * k, .6, .45), (2740 * k, .35, .3), (4200 * k, .15, .15)], .002), .35, .8),
                                       (ring(.2, [(1900 * k, 1, .08), (3100, .6, .05)]), .9, .5), (ring(.9, [(618 * k, 1, .6), (1504 * k, .5, .4)], .003), .93, .4)) for i, k in ((1, 1.0), (2, .93))]),
        "basket": (-31, lambda: [mixed(*[(grains(r(30 + i + k), .32, 70, lambda q: ring(.03, [(q.uniform(500, 2600), 1, .015), (q.uniform(200, 420), .5, .02)], .0005), .9) * np.hanning(int(.32 * SR)), .27 * k, .9 - .3 * k) for k in range(2)]) for i in range(3)]),
        # the bicycle
        "bell_bike": (-21, lambda: [lp(src("rotating_bicycle_bell-1.wav"), 6500), lp(speed(src("rotating_bicycle_bell-1.wav"), .94), 6500)]),
        "hop": (-29, lambda: [mixed((lp(src("chain_0%d.ogg" % i), 5000), .02, .6), (cloth(r(i), .22), 0, .5)) for i in (1, 2, 3)]),
        "land": (-22, lambda: [mixed((ring(.3, [(68, 1, .22), (112, .7, .14), (190, .3, .08)]), 0, 1), (lp(src("chain_0%d.ogg" % i), 5500), .03, .6), (lp(src("Fantozzi-SandR%d.ogg" % i), 3500), 0, .5)) for i in (1, 2, 3)]),
        "brake": (-28, lambda: [mixed((bp(hiss(r(i), .7), 500, 2600) * shape(.7, (0, 0), (.08, 1), (.45, .8), (.7, 0)) * (1 + .4 * wander(r(i), .7, 35)), 0, 1),
                                      (np.sin(2 * np.pi * np.cumsum(880 * k * (1 + .01 * wander(r(i), .7, 20)) - 140 * secs(.7)) / SR) * shape(.7, (0, 0), (.15, .5), (.5, 1), (.7, 0)) ** 2, 0, .13)) for i, k in ((1, 1), (2, 1.12))]),
        # animals
        "cat_mew": (-23, lambda: [lp(x, 7500) for x in [hp(src("cat_softmew.wav", .15, 2.3), 200), hp(src("cat_mewfood.wav", .5, 1.1), 250), hp(src("cat_mewpurr2.wav", .1, 1.4), 200), hp(src("Meow.ogg"), 200)]]),
        "purr": (-25, lambda: [drawn(for_phones(warm_purr(src("cat_purrsleepy_loop.wav", a, a + 2.6)), -7, 1300), (0, 0), (.4, 1), (2.0, 1), (2.6, 0)) for a in (.2, 2.8)]),
        "dog_bark": (-19, lambda: [hp(src("dog_barking_mono.wav", a, b), 130) for a, b in ((0, .32), (.5, .84), (1.67, 2.04))]),
        "dog_pant": (-30, lambda: [pant(r(i)) for i in (1, 2)]),
        "chicken": (-24, lambda: [lp(hp(x, 250), 7000) for x in [src("Hen_announcing_shes_lain_an_egg.wav", .3, 1.65), src("Chickens_demanding_food.wav", 5.6, 6.6), src("Chickens_demanding_food.wav", 8.55, 10.0), src("Chickens_demanding_food.wav", 1.95, 3.2)]]),
        "rooster": (-20, lambda: [lp(hp(x, 350), 5500) for x in [src("Medium_rooster_crowing.wav", 2.85, 5.45), src("Small_rooster_crowing.wav", 2.65, 4.2)]]),
        "goat": (-21, lambda: [hp(src("Herd_of_goats_bleating.wav", a, b), 160) for a, b in ((13.45, 14.6), (39.2, 40.75), (16.6, 17.3), (24.45, 26.2))]),
        "cow": (-20, lambda: [far_away(r(i), cow(r(i), s, hz), .12, .5) for i, s, hz in ((1, 2.1, 92), (2, 1.6, 104), (3, 2.5, 84))]),
        "cow_bell": (-28, lambda: [lp(hp(src("Cowbell.ogg", a, b), 250), 5000) for a, b in ((0, 1.1), (1.95, 3.0), (5.95, 6.7))]),
        "duck": (-22, lambda: [lp(hp(src("Ducks_snatching.ogg", a, b), 380, 4), 6500) for a, b in ((.86, 1.66), (1.41, 2.2), (1.98, 2.75))]),
        "crow": (-22, lambda: [mixed((src("crow_caw.wav"), 0, 1), (speed(src("crow_caw.wav"), 1.04), .75, .8)), src("crow_caw.wav"), hp(src("Crows.ogg", 6.05, 6.65), 500)]),
        "owl": (-24, lambda: [drawn(hp(src("Barred_Owl_Yellowstone_National_Park.ogg", .25, 5.1), 250), (0, 0), (.1, 1), (4.2, 1), (4.85, 0)), speed(drawn(hp(src("Barred_Owl_Yellowstone_National_Park.ogg", 1.7, 5.1), 250), (0, 0), (.1, 1), (2.8, 1), (3.4, 0)), .93)]),
        "cuckoo": (-24, lambda: [bird_whistle(r(1), [(0, .16, 960, 930), (.27, .16, 960, 920), (.54, .17, 820, 790), (.88, .3, 700, 660)]),       # the Indian cuckoo: kaphal pakyo
                                 bird_whistle(r(2), [(0, .15, 950, 930), (.26, .16, 955, 915), (.53, .17, 815, 790), (.86, .31, 695, 655), (2.3, .16, 955, 925), (2.57, .16, 950, 915), (2.84, .17, 815, 785), (3.18, .3, 695, 650)])]),
        "frog": (-26, lambda: [lp(hp(src(f), 300, 4), 5000) for f in ("croak_01_0.mp3", "croak_02.mp3", "croak_04.mp3", "ribbit_02.mp3")]),
        # Kanchha
        "robot_squeak": (-28, lambda: [robot("squeak", r(i)) for i in range(4)]),
        "robot_beep": (-26, lambda: [robot("beep", r(i)) for i in range(4)]),
        "robot_sad": (-25, lambda: [robot("sad", r(1))]),
        # work and far things
        "hammer": (-21, lambda: [lp(x, 6500) for x in many("hammer_0%d.ogg", 1, 2, 3, 4)]),
        "forge": (-20, lambda: [far_away(r(i), mixed(*[(lp(speed(src("blacksmithhammer.wav"), k * q), 5000), at, g) for at, g, q in hits]), .15, .8)
                                for i, k, hits in ((1, 1, ((0, 1, 1), (.62, .9, 1.01), (1.24, 1, .99), (1.55, .35, 1.2))), (2, 1.05, ((0, .9, 1), (.6, 1, 1.02), (.9, .35, 1.2))), (3, .97, ((0, 1, 1), (.65, .9, 1), (1.3, .95, 1.01), (1.95, 1, .99))))]),
        "voices": (-27, lambda: [voice(20, 30, 5), voice(55, 78, 21), voice(88, 44, 38)]),
        "thunder_far": (-19, lambda: [for_phones(x, -10, 800) for x in (thunder(r(4), 6.5), thunder(r(7), 8), drawn(lp(speed(src("sfx100v2_thunder_01.ogg"), .7), 320), (0, 0), (.3, 1), (6.5, 1), (7.4, 0)))]),
        "temple_bell": (-20, lambda: [speed(src("Striking_a_bell_15cm_large.wav", a, b), k) for a, b, k in ((15.3, 22.5, .62), (32.05, 39, .62), (46.28, 50.7, .66))]),
        "sheep": (-22, lambda: [lp(hp(x, 170), 7000) for x in [src("Sheep_bleating.ogg", .5, 1.72), src("Sheep_bleating.ogg", 5.55, 7.2), src("Corner_of_a_sheep_field_in_summer.wav", 10.0, 11.5), speed(src("Corner_of_a_sheep_field_in_summer.wav", 18.95, 20.3), 1.22)]]),
        "sheep_bell": (-30, lambda: [mixed(*[(lp(hp(speed(src("Cowbell.ogg", a, b), 1.55 * k), 500), 6500), at, g) for a, b, at, g in ((0, 1.1, 0, 1), (1.95, 3.0, .33, .6), (5.95, 6.7, .6, .75))]) for k in (.94, 1.0, 1.08)]),
        "crow_many": (-22, lambda: [far_away(r(i), mixed(*[(speed(hp(src("crow_caw.wav") if k % 3 else src("Crows.ogg", 6.05, 6.65), 300), r(90 * i + k).uniform(.84, 1.16)), r(i * 40 + k).uniform(0, 3.4), r(i * 70 + k).uniform(.25, 1)) for k in range(13)]), .11) for i in (1, 2)]),
        "cat_answer": (-26, lambda: [far_away(r(2), mixed(*[(lp(hp(speed(src("cat_mewfood.wav", .5, 1.1), k), 260), hz), at, g) for at, g, hz in ((0, 1, 3600), (.72, .4, 2000), (1.5, .17, 1300))]), .16, 1.6) for k in (.9, .97)]),
        "cat_eats": (-31, lambda: [mixed((lp(hp(speed(src("RabbitEating.wav", a, a + 3.3), .82), 160), 4200), 0, 1), *[(lp(speed(src("slime_0%d.ogg" % (1 + 2 * k)), 1.5), 3000), .5 + 1.1 * k, .22) for k in range(3)]) for a in (1.0, 6.0)]),
        # the bus, the storm, the feasts
        "bus_horn": (-16, lambda: [horn(r(1), [(0, .16, (0,)), (.2, .16, (1,)), (.4, .16, (2,)), (.62, 1.5, (0, 1, 2))]), horn(r(2), [(0, .2, (2,)), (.24, .2, (1,)), (.48, .2, (2,)), (.74, .2, (1,)), (1.0, 1.25, (0, 1, 2))])]),
        "thunder_near": (-15, lambda: [pressed(drawn(lp(hp(src("Storm_thunderbolts.wav", a, a + s), 32), 2600), (0, 0), (.05, 1), (.5, .7), (s - 3, .9), (s, 0)), 2.2) for a, s in ((67.9, 11), (88.35, 12))]),
        "crowd_happy": (-23, lambda: [laughs(r(i), n, 2.8) for i, n in ((1, 7), (2, 9), (3, 8))]),
        "splash_colour": (-26, lambda: [mixed((lp(hiss(r(i), .5), 700) * shape(.5, (0, 0), (.02, 1), (.14, .35), (.5, 0)) + .25 * bp(hiss(r(i), .5), 1500, 5000) * shape(.5, (0, 0), (.03, 1), (.3, .3), (.5, 0)), 0, 1),
                                               (far_away(r(i), lp(laughs(r(20 + i), 3, 1.9, .3), 2200), .7), .25, .34)) for i in range(4)]),
        "bowls": (-26, lambda: [mixed(*[(lp(speed(src(("dishes_01.ogg", "dishes_03.ogg", "cup_on_table_01.ogg", "pot_01.ogg")[k % 4]), r(i * 30 + k).uniform(.72, 1.02)), 5200), .24 * k + r(i * 50 + k).uniform(0, .13), r(i * 60 + k).uniform(.5, 1)) for k in range(12)]) for i in (1, 2)]),
        "cloth": (-29, lambda: [mixed((cloth(r(70 + i), .55), 0, 1), (lp(hiss(r(70 + i), .22), 420) * shape(.22, (0, 0), (.03, 1), (.22, 0)), .16, .7)) for i in range(3)]),
        # the kite and the swing
        "kite_wind": (-28, lambda: [mixed((bp(hiss(r(i), 3), 260, 1700) * (.35 + .65 * np.clip(wander(r(i), 3, .9), -.6, 1.6).clip(0)) * (1 + .75 * np.sin(2 * np.pi * np.cumsum(17 + 5 * wander(r(80 + i), 3, 1.5)) / SR)).clip(.1) * shape(3, (0, 0), (.5, 1), (2.4, 1), (3, 0)), 0, 1),
                                           (grains(r(i), 2.6, 11, lambda q: bp(q.standard_normal(500), 900, 5200) * np.exp(-np.arange(500) / 110), .5) * shape(2.6, (0, 0), (.6, 1), (2.6, 0)), .2, .4)) for i in (1, 2, 3)]),
        "kite_string": (-30, lambda: [mixed((np.sin(2 * np.pi * np.cumsum(hz * (1 + .22 * np.sin(np.pi * secs(.9) / .9)) * (1 + .01 * wander(r(i), .9, 18))) / SR) * (1 + .5 * wander(r(i), .9, 30)) * shape(.9, (0, 0), (.1, 1), (.9, 0)) ** 1.5, 0, .5),
                                             (bp(hiss(r(i), .9), 1200, 5200) * shape(.9, (0, 0), (.15, 1), (.7, .5), (.9, 0)) * (1 + .6 * wander(r(i), .9, 45)), 0, .8), (creak(r(i), .8, 40, 90), .05, .14)) for i, hz in ((1, 236), (2, 262), (3, 220))]),
        "hand_bell": (-27, lambda: [mixed(*[(ring(1.6, [(hz, 1, 1.5), (hz * 1.004, .6, 1.4), (hz * 2.42, .5, .8), (hz * 4.1, .3, .4)], .001), .0 + i * gap, .55 + .45 * np.sin(np.pi * (i + 1) / (n + 1))) for i in range(n)]) for hz, gap, n in ((1568, .15, 9), (1865, .13, 12), (1397, .17, 8))]),
        "swing_creak": (-29, lambda: [mixed((lp(creak(r(50 + i), 1.1, 9, 26 + 3 * i), 2400), 0, 1), (bp(hiss(r(i), 1.1), 250, 900) * shape(1.1, (0, 0), (.5, 1), (1.1, 0)), 0, .16)) for i in range(4)]),
        # work of the year
        "rice_plant": (-28, lambda: [mixed((lp(speed(src("mud02.ogg"), .7 + .07 * i), 2300), 0, 1), (lp(speed(src("bubble_0%d.ogg" % (1 + i % 3)), .8), 2600), .2, .22), (lp(speed(src("splash_0%d.ogg" % (4 + i)), 1.15), 3200), .06, .28)) for i in range(4)]),
        "honey": (-30, lambda: [mixed((lp(speed(src("slime_0%d.ogg" % a), .55), 1700), 0, 1), (lp(speed(src("slime_0%d.ogg" % b), .7), 2200), .4, .5), (lp(speed(src("bubble_0%d.ogg" % (1 + i)), .5), 1200), .75, .2)) for i, (a, b) in enumerate(((1, 5), (3, 7), (5, 1)))]),
        "coal": (-26, lambda: [mixed((hit(lp(speed(src("item_stone_0%d.ogg" % i), 1.12), 4800)), 0, 1), (lp(speed(src("sfx100v2_stones_0%d.ogg" % i), 1.1), 4500), .1, .5), (ring(.25, metal(410, .3)), .02, .16)) for i in (1, 2, 3)]),
        "glass_wipe": (-31, lambda: [mixed((cloth(r(i), .6), 0, .8), (np.sin(2 * np.pi * np.cumsum(hz * (1 + .3 * np.sin(np.pi * secs(.45) / .45)) * (1 + .012 * wander(r(i), .45, 25))) / SR) * shape(.45, (0, 0), (.12, 1), (.45, 0)) ** 2 * (1 + .4 * wander(r(i), .45, 60)), .1, .3)) for i, hz in ((1, 1050), (2, 1180), (3, 960))]),
        # the old star machines
        "machine_turn": (-22, lambda: [mixed((grind(r(i), 1.05), 0, 1), (ring(1.4, metal(146.8 * k, 1.3), .002), 1.0, .75), (lp(hit(speed(src("item_stone_0%d.ogg" % i), .5)), 1500), .99, .8), (ring(.3, [(58, 1, .25), (91, .6, .16)], .003), 1.0, .7)) for i, k in ((1, 1), (2, 1.06), (3, .945))]),
        "machine_done": (-20, lambda: [mixed(*[(ring(1.2, metal(146.8 * k, 1.2), .002), at, .5) for at, k in ((0, 1), (.21, 1.335), (.38, 1.5))], (ring(.3, [(52, 1, .3)], .003), .38, .6),
                                             *[(ring(6.5, BOWL(hz, 1), .09), .5, g) for hz, g in ((73.4, .5), (110, .6), (146.8, .8), (220, .6), (370, .3))],
                                             *[(ring(4, BOWL(hz, .6), .006), 1.25 + .42 * k, .75) for k, hz in enumerate(STAR)])]),
        "job_done": (-25, lambda: [tune_fx(t, 392, 2.6, .23, .3) for t in ("P, D, S:3", "S R G:3", "G, P, S:3", "D, S G:3")]),
        # small magic, sleep
        "star_chime": (-25, lambda: [mixed(*[(ring(3.5, BOWL(hz, .5), .004), i * gap, .9 - .1 * i) for i, hz in enumerate(notes)]) for gap, notes in ((.17, (1175, 1319, 1760, 2349)), (.21, (1319, 1760, 1976)))]),
        "sleep": (-26, lambda: [mixed((tune_fx("G D, P, S,:3", 392, 5, .62), 0, .8), (ring(5, BOWL(196, 1), .06), 1.9, .4))]),
        "wake": (-25, lambda: [mixed((tune_fx("S, P, D, S G:3", 392, 4.5, .34), 0, .9), (bird_whistle(r(5), [(0, .09, 2500, 2900), (.14, .08, 2700, 3100), (.27, .14, 3000, 2500)]), 1.6, .12))]),
        # small answers to small things: under your own hands, and never twice alike
        "voice_man": (-36, lambda: [hum(r(300 + i), 122, 1.0, said) for i, said in enumerate(SAID)]),
        "voice_woman": (-36, lambda: [hum(r(310 + i), 212, 1.16, said) for i, said in enumerate(SAID)]),
        "voice_child": (-36, lambda: [hum(r(320 + i), 292, 1.34, said) for i, said in enumerate(SAID)]),
        "got": (-37, lambda: [mixed((drop(r(1), 330 * k, 620 * k), 0, .7), (ring(.7, kalimba(880 * k, .7), .002), .035, .55)) for k in (1, 1.125, 1.335, .89)]),
        "fond": (-35, lambda: [mixed(*[(ring(1.3, kalimba(hz), .003), .12 * n, .8 + .1 * n) for n, hz in enumerate(notes)]) for notes in ((587, 880), (659, 988), (587, 740, 880))]),
        "tick": (-43, lambda: [ring(.06, [(1180 * k, 1, .035), (1930 * k, .35, .02), (540 * k, .4, .03)], .001) for k in (1, 1.06, .94)]),
        "camera": (-34, lambda: [mixed(*[(mixed((bp(hiss(r(70 + i + k), .04), 1400, 6000) * shape(.04, (0, 0), (.002, 1), (.04, 0)) ** 2, 0, 1), (ring(.07, [(410 * p, 1, .02), (1720 * p, .5, .015), (3100, .2, .01)]), 0, .8)), at, g)
                                       for k, (at, g, p) in enumerate(((0, .8, 1.0), (.075, 1, .86)))]) for i in (1, 5)]),          # opens, closes
        "print_out": (-37, lambda: [mixed((lp(mixed(*[(np.sin(2 * np.pi * np.cumsum(94 * k * n * (1 + .012 * np.sin(2 * np.pi * 7 * secs(1.25))) * shape(1.25, (0, .55), (.14, 1), (1.1, 1), (1.25, .6))) / SR), 0, g) for n, g in ((1, 1), (2, .7), (3, .45), (5, .25), (8, .12))]), 1500) * shape(1.25, (0, 0), (.06, 1), (1.12, .9), (1.25, 0)), 0, .7),
            *[(ring(.03, [(1450 * k, 1, .008), (2300 * k, .4, .005)], .0008), .1 + .043 * n, .16 + .05 * (n % 3)) for n in range(24)], (cloth(r(90), 1.1), .08, .25), (ring(.09, [(330 * k, 1, .04), (890 * k, .5, .02)], .001), 1.2, .8)) for k in (1, 1.05)]),          # a small motor, its wheels, paper, and it stops
        "press": (-38, lambda: [mixed((ring(.12, [(520 * k, 1, .08), (1010 * k, .4, .04)], .001), 0, .8), (ring(.6, kalimba(1175 * k, .6), .002), .02, .35)) for k in (1, 1.125)]),
        "plank": (-43, lambda: [mixed((ring(.14, [(168 * k, 1, .10), (291 * k, .7, .07), (505 * k, .4, .04), (840 * k, .2, .02)], .001), 0, 1), (ring(.08, [(310 * k, 1, .05), (620, .4, .03)], .001), .055, .35)) for k in (1, 1.09, .93, 1.18, .87)]),
        "bike_stand": (-37, lambda: [mixed((lp(src("chain_0%d.ogg" % i), 4200), .03, .6), (ring(.2, [(760 * k, 1, .1), (1890 * k, .5, .06)], .001), .1, .45), (cloth(r(i), .3), 0, .4), (ring(.9, [(2350 * k, 1, .8), (2362 * k, .7, .7)], .003), .12, .10)) for i, k in ((1, 1), (2, 1.08))]),
        "dog_happy": (-34, lambda: [mixed(*[(lp(hp(speed(src("dog_barking_mono.wav", a, b), k * q), 200), 2300), at, g) for (a, b), at, g, q in zip(((.5, .84), (0, .32), (1.67, 2.04)), (0, .27, .58), (.7, 1, .5), (1, 1.06, 1.12))][: 2 + n % 2]) for n, k in enumerate((1.36, 1.44, 1.3))]),
        "milk": (-37, lambda: [mixed(*[(mixed((lp(bp(hiss(r(i * 9 + n), .3), 900, 3600), 3800) * shape(.3, (0, 0), (.05, 1), (.2, .7), (.3, 0)), 0, 1), (ring(.3, [(690 * k, 1, .2), (1540 * k, .4, .1)], .03), .02, .3)), .42 * n, 1 - .12 * (n % 2)) for n in range(4)]) for i, k in ((1, 1), (2, .9))]),
        "snip": (-38, lambda: [mixed(*[(mixed((bp(hiss(r(i * 9 + n), .13), 2200, 6000) * shape(.13, (0, 0), (.09, 1), (.13, 0)), 0, .6), (ring(.12, [(2450, 1, .07), (3900, .5, .04)], .0006), .11, .5)), .3 * n, 1) for n in range(3)]) for i in (1, 2)]),
        "wings": (-37, lambda: [flight(r(i)) for i in (1, 2, 3)]),
        "chirp": (-35, lambda: [bird_whistle(r(330 + i), [(at, .07, 3300 * k, 3900 * k) if n % 2 else (at, .06, 4100 * k, 3500 * k) for n, at in enumerate(times)]) for i, (k, times) in enumerate(((1, (0, .13)), (1.06, (0, .1, .22)), (.94, (0,)), (1.02, (0, .16, .27, .37))))]),
        "wash": (-29, lambda: [slaps(r(340 + i), i) for i in range(3)]),
        "kids": (-27, lambda: [far_away(r(350 + i), lp(mixed(*[(speed(hp(src("group_giggling.ogg", a, b), 220), k), at, g) for a, b, k, at, g in parts]), 2600), .5) for i, parts in enumerate((((0, 2.1, 1.16, 0, 1), (2.1, 5.2, 1.3, .5, .6)), ((2.1, 5.2, 1.12, 0, 1), (0, 2.1, 1.34, .9, .5)), ((0, 2.1, 1.25, 0, .8), (0, 2.1, 1.08, .7, .7))))]),
    }


def for_phones(x, db, top):
    """Phones play almost nothing below 350 Hz: bent overtones from there to top, this many dB against the sound, let the ear fill in the rest."""
    over = bp(np.tanh(8 * unit(x)), 380, top, 2)
    return x + over * 10 ** ((loudness(x, gate=False) + db - loudness(over, gate=False)) / 20)


def warm_purr(x):
    """The recording is almost all below 80 Hz, which small speakers cannot play: the bend adds the tones above."""
    x = unit(hp(x, 24))
    return .5 * hp(x, 45) + .8 * bp(np.tanh(3.5 * x) - .4 * x, 90, 700)


def steps():
    r = np.random.default_rng
    many = lambda pattern, *numbers: [src(pattern % n) for n in numbers]
    walk = [(2.0, 2.4), (4.9, 5.3), (7.9, 8.22), (6.84, 7.3), (8.62, 9.0), (18.18, 18.63)]
    forest = [hp(src("11_Footsteps_In_Forest.mp3", a, b), 90) for a, b in walk]
    sand = [src("Fantozzi-Sand%s.ogg" % k) for k in ("L1", "R1", "L2", "R2", "L3", "R3")]
    stone = [src("Fantozzi-Stone%s.ogg" % k) for k in ("L1", "R1", "L2", "R2", "L3", "R3")]
    wet = many("sfx100v2_footstep_wet_0%d.ogg", 1, 2, 3)
    thud = lambda hz, d: ring(d * 1.5, [(hz, 1, d), (hz * 1.7, .5, d * .6)], .004)
    return {
        "leaves": (-28, [mixed((lp(speed(src("leaves0%d.ogg" % (1 + i % 2)), .82 + .07 * i), 7000), 0, 1), (lp(x, 7000), .02, .45)) for i, x in enumerate(forest)]),
        "grass": (-32, [mixed((lp(hp(x, 200), 3800, 1), 0, 1), (lp(y, 700), 0, .5)) for x, y in zip(forest, sand)]),
        "dirt": (-31, [mixed((lp(x, 3000, 1), 0, 1), (thud(85, .08), .01, .35)) for x in sand]),
        "gravel": (-28, [lp(x, 7500) for x in many("Corsica_S-Walking_on_snow_covered_gravel_%02d.flac", 2, 5, 8, 11, 14, 17)]),
        "stone": (-30, [lp(x, 5500) for x in stone]),
        "mud": (-29, [mixed((lp(speed(w, .75), 2600), 0, .7), (lp(speed(src("slime_0%d.ogg" % k), .8), 1800), .03, .5), (thud(75, .1), 0, .4)) for w, k in zip(wet + wet[:1], (1, 3, 5, 7))]),
        "snow": (-29, [lp(x, 6500) for x in many("snow_step_dry-0%d.flac", 1, 2, 3, 4)]),
        "water": (-27, [mixed((lp(speed(src("splash_%02d.ogg" % k), .9), 5000), 0, 1), (lp(w, 4000), .02, .4)) for k, w in zip((4, 6, 8, 10), wet + wet)]),
        "wood": (-29, [mixed((lp(x, 2600), 0, 1), (thud(105, .07), .005, .3)) for x in many("sfx100v2_footstep_wood_0%d.ogg", 1, 2, 3, 4) + many("wood0%d.ogg", 1, 3)]),
        "wet": (-32, [lp(x, 5500) for x in wet + [src("sfx100v2_footstep_wet_02.ogg")[::1] * .9, speed(wet[0], .9)][1:]]),
    }


# ---------------------------------------------------------------- every loop: name: (average loudness, sound)

def loops():
    r = np.random.default_rng
    many_layers = lambda x, s, at, g: sum(k * x[int(a * SR): int(a * SR) + int(s * SR)] for a, k in zip(at, g))
    level = lambda x, lufs=-20: x * 10 ** ((lufs - loudness(x)) / 20)
    grit = lambda low, high, n: lambda q: bp(q.standard_normal(n), low, high) * np.exp(-np.arange(n) / (n / 5))
    river = lambda a, s, ears=1: src("02_River_High_Flow.mp3", a, a + s, ears)

    def swell(x):
        """Insects sing in waves, each side in its own time. The waves fit the loop."""
        t = 2 * np.pi * np.arange(len(x)) / len(x)
        return x * np.clip([.42 + .34 * np.cos(3 * t + a) + .24 * np.cos(7 * t + 2 * a) for a in (0, 1.9)], .04, 1).T

    def rolling(seed, density, low, high, size, bumps, s=5.0):
        """A tyre on the ground: small grit, a soft hum, some bumps."""
        q = r(seed)
        x = grains(q, s, density, grit(low, high, size), .7)
        hum = round_loop(bp(hiss(q, s + 1), 70, 260), s, .8, .5)
        thumps = grains(q, s, bumps, lambda k: ring(.06, [(k.uniform(90, 170), 1, .05)], .003), .4)
        return level(x, -22) * 1.0 + level(hum, -27) + (level(thumps, -24) if bumps else 0)

    def clicks(seed, count, s, tones, uneven):
        q = r(seed); out = np.zeros(int(s * SR)); n = len(out)
        for i in range(count):
            c = ring(.02, [(hz * q.uniform(.98, 1.02), g, d) for hz, g, d in tones], .0002) * q.uniform(1 - uneven, 1)
            out[(int((i + q.uniform(-.04, .04)) * n / count) + np.arange(len(c))) % n] += c
        return out

    def wind(seed, s, low, high):
        """Air over a ridge: hiss whose tone climbs with every gust. Two ears, two slightly different gusts."""
        ears = []
        for side in range(2):
            q = r(seed + side); g = r(seed)
            n = hiss(q, s + 3)
            gust = np.clip(.5 + .33 * wander(g, s + 3, .16) + .1 * wander(q, s + 3, .5), .05, 1.2)
            ears.append(lp(n, low, 1) * (.35 + .4 * gust) + bp(n, low, high * .6) * gust ** 1.6 + .5 * bp(n, high * .5, high) * gust ** 2.6)
        return np.array(ears).T

    def diesel():
        """An old four-cylinder at rest: 24 thumps a second, one of them late, and everything on the bus that is loose."""
        q = r(91); s, count = 6.0, 144; out = np.zeros(int(s * SR)); n = len(out)
        lazy = [(1, 0), (.82, .06), (.95, -.03), (.62, .12)]
        for i in range(count):
            g, late = lazy[i % 4]; at = int((i + late + q.normal(0, .015)) * n / count); g = g * q.uniform(.85, 1.1)
            thump = ring(.12, [(47, 1, .1), (71, .8, .08), (118, .55, .06), (190, .3, .045)], .003)
            knock = bp(q.standard_normal(1400), 700, 2600) * np.exp(-np.arange(1400) / 170) * .5
            for x, late_, k in ((thump, 0, g), (knock, 60, g * .55)): out[(at + late_ + np.arange(len(x))) % n] += x * k
        shake = level(grains(q, s, 46, lambda k: ring(.04, [(k.uniform(900, 3100), 1, .02), (k.uniform(300, 700), .7, .03)], .0004), .6), -34)
        body = level(round_loop(src("engine_sound.mp3", 1.2, 9), s, 1), -27)
        return around(lambda v: lp(for_phones(v, -7, 1600), 3200), level(out, -22) + body + shake)

    def feast():
        """A drum, clapping hands and people who laugh, from the far side of the market."""
        import sound_music as m
        q = r(95); s = 24.0; when = lambda b: np.asarray(b, float) * s / 80 + .05; plain = [(0, "D", .9), (1.5, "t", .4), (2, "T", .6), (3, "T", .4), (4, "G", .75), (5, "T", .5), (6, "K", .5), (7, "t", .4)]
        beats = m.drums(10, 8, plain, [(0, "D", .9), (1, "T", .5), (2, "T", .6), (3, "G", .7), (4, "T", .6), (5, "T", .7), (6, "D", .8), (7, "T", .6)], q)
        n = int(s * SR); drum = m.madal(q, n + SR, beats, when, 293.66); drum[:SR] += drum[n:]; drum = drum[:n]
        claps = np.zeros(n)
        for b in range(10):
            for beat in (2, 6):
                for hand in range(6):
                    c = bp(q.standard_normal(1500), 700, 2600) * np.exp(-np.arange(1500) / 220); claps[(int((when(b * 8 + beat) + q.normal(0, .018)) * SR) + np.arange(1500)) % n] += c * q.uniform(.4, 1)
        people = np.zeros(n)
        for k in range(9):
            x = laughs(r(200 + k), q.integers(2, 5), 2.6); people[(int((k + q.uniform(0, .6)) * s / 9 * SR) + np.arange(len(x))) % n] += unit(x) * q.uniform(.4, 1)
        out = around(lambda v: lp(hp(v, 60), 3400, 1), level(drum, -20) + level(claps, -31) + level(people, -26))
        return np.roll(out, -int(8.4 * SR))          # the file starts between two strokes

    def flutter():
        """Thin paper on two sticks, trembling in a wind that comes and goes."""
        q = r(96); s = 9.0; n = int(s * SR); out = np.zeros(n)
        sheets = [unit(hp(src("paper_0%d.ogg" % i), 250)) for i in (1, 2, 3)]
        wind = lambda t: .55 + .28 * np.sin(2 * np.pi * 2 * t / s) + .17 * np.sin(2 * np.pi * 5 * t / s + 1)
        t = 0.0
        while t < s:
            sheet = sheets[q.integers(3)]; m = int(q.uniform(.045, .08) * SR); a = q.integers(0, len(sheet) - m)
            flap = unit(sheet[a:a + m]) * np.sin(np.pi * np.linspace(0, 1, m) ** .6) ** 1.5
            out[(int(t * SR) + np.arange(m)) % n] += flap * wind(t) ** 1.6 * q.uniform(.6, 1)
            t += q.normal(1, .12) / (8 + 9 * wind(t))
        return around(lambda v: lp(v, 5200, 1), out)

    def murmur():
        """Real market voices, laid over each other until no word is left, heard from the next lane."""
        parts = [("Audio_recording_of_market_activities.ogg", (62, 98, 134, 168)), ("Market_recorded_audio.ogg", (18, 52)), ("Market_recorded_audio_of_transaction.ogg", (8, 60)),
                 ("Market_activities_taking_place_record.ogg", (2, 25))]
        x = 0
        for f, starts in parts:
            for i, a in enumerate(starts):
                x = x + level(round_loop(src(f, a, a + 42), 40, 1.5, .8), -20 - i) * r(a).uniform(.7, 1)
        x = around(lambda v: lp(hp(v, 170), 1500), x)
        sheds = level(round_loop(lp(src("Flea_market_in_the_rain.wav", 60, 102), 900), 40, 1.5, 1), -30)
        return x + sheds

    def roof():
        """Rain on slate, from inside: a soft roar in the rafters and single drops."""
        ears = []
        for side in range(2):
            q = r(60 + side)
            roar = round_loop(src("amb_rain_loop_1.ogg", 5 + side * 20, 37 + side * 20), 30, 1.5)
            roar = around(lambda v: lp(v, 900, 1) + .8 * bp(v, 180, 420), roar)
            drops = grains(q, 30, 34, lambda k: ring(.05, [(k.uniform(380, 900), 1, .03), (k.uniform(1300, 2400), .35, .012)], .0008), .7)
            ears.append(level(roar, -20) + level(around(lambda v: lp(v, 2600), drops), -27))
        return np.array(ears).T

    def bees():
        """Nine of them over the marigolds. Each comes nearer and goes away again in its own time."""
        s = 9.0; q = r(360); out = np.zeros(int((s + 1.5) * SR))
        for i in range(9):
            hz = q.uniform(168, 262) * (1 + .035 * wander(q, s + 1.5, .8) + .008 * wander(q, s + 1.5, 9))
            turn = 2 * np.pi * np.cumsum(hz) / SR
            out += sum(np.sin(h * turn + i) * h ** -1.1 for h in range(1, 9)) * np.clip(.35 + .5 * wander(q, s + 1.5, .35), .03, 1.5) ** 1.5 * q.uniform(.4, 1)
        return around(lambda v: lp(hp(v, 140), 1700), round_loop(out, s, 1.2, 1))

    return {
        # weather and nature, both ears
        "birds_dawn": (-24, lambda: round_loop(lp(hp(src("Reveil_des_oiseaux.ogg", 62, 107, 2), 900), 8500), 43)),
        "birds_day": (-27, lambda: round_loop(lp(hp(src("Birdsong_mild_sunny_day.wav", 1, 34.8, 2), 1300, 6), 6500, 4), 32)),
        "insects": (-36, lambda: swell(round_loop(lp(hp(src("04_Rainforest_Night_Guatemala.mp3", 100, 134, 2), 3500), 5500, 4), 32))),
        "crickets": (-28, lambda: round_loop(lp(hp(src("09_Night_River_Crickets_Frogs.mp3", 20, 62, 2), 1700), 7000), 40)),
        "wind": (-25, lambda: round_loop(wind(50, 45, 220, 1300), 45, 2.5, 30)),
        "trees": (-28, lambda: round_loop(hp(src("08_Autumn_Forest_Morasko.mp3", 60, 97, 2), 130), 35)),
        "rain": (-24, lambda: round_loop(lp(hp(src("amb_rain_loop_1.ogg", 10, 52, 2), 120), 7000, 1), 40)),
        "rain_roof": (-24, roof),
        # things in a place, one ear
        "river": (-23, lambda: round_loop(hp(river(60, 42), 70), 40)),
        "falls": (-21, lambda: round_loop(many_layers(np.concatenate([lp(speed(river(100, 40), .62), 4000), np.zeros(1)]), 26, (0, 14, 30), (1, .8, .8)), 24)),
        "market": (-25, murmur),
        "stove": (-27, lambda: level(round_loop(hp(src("fire.wav", 0, 14.4), 55), 13, 1), -21) + level(grains(r(70), 13, 2.2, lambda q: bp(q.standard_normal(500), 900, 5200) * np.exp(-np.arange(500) / q.uniform(25, 90)), .9), -26)),
        "bus": (-21, diesel),
        "feast": (-24, feast),
        "kite_flutter": (-28, flutter),
        "bees": (-29, bees),
        "kitchen": (-28, lambda: level(round_loop(lp(src("cooking_without_cover_01_0.ogg", 0, 9.9), 3500), 8.8, 1), -21) + level(round_loop(lp(src("boilingwater01.wav", 5, 15), 1800), 8.8, 1), -25)),
        "tap": (-26, lambda: round_loop(lp(hp(src("kitchensink01.wav", 6, 15), 200), 4000, 1), 8, .8)),
        "purr": (-26, lambda: round_loop(for_phones(lp(warm_purr(src("cat_purractive_loop.wav")), 1100, 4), -7, 1300), 7.2, .6)),
        # the bicycle
        "tyre_dirt": (-29, lambda: rolling(1, 160, 500, 2800, 180, 5)),
        "tyre_gravel": (-26, lambda: rolling(2, 420, 900, 5200, 260, 3)),
        "tyre_stone": (-29, lambda: rolling(3, 60, 400, 2200, 160, 14)),
        "tyre_grass": (-31, lambda: rolling(4, 700, 900, 3600, 420, 2)),
        "tyre_wet": (-28, lambda: rolling(5, 260, 500, 3000, 300, 3) + level(round_loop(lp(hp(src("kitchensink01.wav", 16, 22), 500), 3000), 5, .8), -26)),
        "freewheel": (-33, lambda: clicks(6, 40, 2.0, [(2650, 1, .012), (4100, .6, .008), (980, .5, .02)], .3)),
        "chain": (-34, lambda: clicks(7, 30, 2.0, [(1450, 1, .012), (2900, .5, .007), (420, .7, .02)], .6) + .02 * round_loop(bp(hiss(r(8), 3), 800, 2400), 2, .5)),
        "ride_wind": (-26, lambda: round_loop(wind(80, 12, 160, 900), 12, 2, 10)),
    }


if __name__ == "__main__":
    ROOT = Path(sys.argv[1])
    wanted = sys.argv[2:]
    for folder, table in (("fx", shots()), ("step", steps()), ("loop", loops())):
        for name, (lufs, make) in table.items():
            if wanted and name not in wanted and folder not in wanted:
                continue
            sounds = make() if callable(make) else make
            if folder == "loop":
                x = sounds * 10 ** ((lufs - loudness(sounds)) / 20)
                x = limited(x, min(-3, lufs + 15), "wrap")
                save(AUDIO / folder / f"{name}.ogg", x, .8)
                print(f"{folder}/{name:14s} {len(x) / SR:6.1f} s  {loudness(x):6.1f} LUFS  peak {20 * np.log10(np.abs(x).max()):5.1f}")
                continue
            kind = "wav" if folder == "step" else "ogg"      # Godot needs 0.9 ms to start an OGG and 0.01 ms for a WAV: too slow for every step
            for old in (AUDIO / folder).glob(f"{name}_[0-9].{kind}"):
                old.unlink()
            for i, x in enumerate(sounds, 1):
                x = finish(x, lufs)
                save(AUDIO / folder / f"{name}_{i}.{kind}", x, .6)
                print(f"{folder}/{name}_{i:<3d} {len(x) / SR:6.2f} s  {loudness(x, gate=False):6.1f} (wanted {lufs})  peak {20 * np.log10(np.abs(x).max()):5.1f}")
