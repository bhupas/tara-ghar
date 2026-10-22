"""Composes and plays the music of Tara Ghar. Every melody is our own; every instrument is built from maths:
a small lute (tungna), a bamboo flute (bansuri), a bowed sarangi, a madal drum and a bronze bowl, in one wooden room.
Run: "$PY" tools/sound_music.py [piece ...]      writes audio/music/<piece>.ogg

Tunes are written in sargam: S r R g G m M P d D n N, a small letter is the flat one. ' is an octave up, a comma an octave
down, :2 lasts two beats, - is a rest. Before a note: / slides into it, ^ touches the note above first. After it: . is short."""
import re, sys
import numpy as np
from numba import njit
from scipy.signal import butter, sosfilt, oaconvolve
from sound import SR, AUDIO, loudness, save

STEPS = dict(S=0, r=1, R=2, g=3, G=4, m=5, M=6, P=7, d=8, D=9, n=10, N=11)
CR = 64                                  # one control value for 64 samples


def tune(text, sa, start=0.0):
    """The notes of a tune: (beat, beats, hertz or 0, marks)."""
    notes, beat = [], start
    for marks, letter, octave, beats, short in re.findall(r"([/^]*)([SrRgGmMPdDnN-])([',]*):?([\d.]*\d)?(\.?)", text):
        beats = float(beats or 1)
        hz = 0.0 if letter == "-" else sa * 2 ** (STEPS[letter] / 12 + octave.count("'") - octave.count(","))
        notes.append((beat, beats, hz, marks + short))
        beat += beats
    return notes


def beats_in(text):
    return sum(n[1] for n in tune(text, 1))


def clock(bpm, end, phrase=24.0, sway=0.035, slow=0.4, slow_beats=8.0):
    """Beat to seconds, the way people play: phrases lean forward and settle, the end slows down."""
    beat = np.arange(0, end + 64, 0.25)
    speed = bpm / 60 * (1 + sway * np.sin(2 * np.pi * (beat % phrase) / phrase + 0.4))
    speed /= 1 + slow * np.clip((beat - end + slow_beats) / slow_beats, 0, 1) ** 1.5
    time = np.concatenate([[0], np.cumsum(0.25 / speed)])[:-1] + 0.35
    return lambda b: np.interp(b, beat, time)


def swell(beat, phrase=24.0):
    return 0.82 + 0.22 * np.sin(np.pi * (beat % phrase) / phrase)


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, min(high, SR * 0.45)], "band", fs=SR, output="sos"), x)


def slow_noise(rng, n, hz, rate):
    """Random wandering slower than hz, about -1 to 1."""
    x = sosfilt(butter(2, hz, fs=rate, output="sos"), rng.standard_normal(n + int(rate / hz)))[-n:]
    return x / (x.std() + 1e-9)


# ---------------------------------------------------------------- plucked strings

@njit(cache=True)
def _string(out, at, pluck, hz, t60, dull, n):
    """One plucked string: a loop as long as one wave that loses its bright part first (Karplus and Strong, tuned)."""
    size = SR / hz - dull
    whole = int(size - 0.2)
    part = size - whole
    c = (1 - part) / (1 + part)
    keep = 10 ** (-3 / (hz * t60))
    loop = np.zeros(whole)
    p = 0; last = 0.0; ax = 0.0; ay = 0.0
    for i in range(min(n, len(out) - at)):
        s = loop[p]
        f = keep * ((1 - dull) * s + dull * last)
        last = s
        a = c * f + ax - c * ay
        ax = f; ay = a
        v = a + (pluck[i] if i < len(pluck) else 0.0)
        loop[p] = v
        end = n - i
        out[at + i] += v * (end / 2600 if end < 2600 else 1.0)
        p += 1
        if p == whole: p = 0


def body(rng, modes, dry=0.35):
    """The wooden box: a short ring at each of its own tones."""
    t = np.arange(int(0.12 * SR)) / SR
    ir = np.zeros(len(t))
    for hz, q, amp in modes:
        ir += amp * hz / q * np.exp(-np.pi * hz / q * t) * np.sin(2 * np.pi * hz * t + rng.uniform(0, 1))
    ir *= 1 / np.sqrt((ir ** 2).sum())
    ir[0] += dry * 3
    return ir


LUTE = [(178, 11, .9), (262, 14, 1), (395, 18, .9), (540, 20, .6), (735, 22, .6), (1040, 24, .5), (1480, 24, .45), (2150, 22, .4),
        (2900, 20, .3), (3900, 18, .2)]


def lute(rng, n, notes, when, loud=1.0, nail=0.45, ring=1.0, late=0.010, phrase=24.0, course=True):
    """A small gut-strung lute with pairs of strings. nail: 0 soft finger, 1 hard pick."""
    out = np.zeros(n)
    for beat, beats, hz, marks in notes:
        if not hz:
            continue
        t = when(beat) + abs(rng.normal(0, late))
        strong = loud * swell(beat, phrase) * (1.12 if beat % 3 == 0 else 0.94) * rng.uniform(0.86, 1.1)
        long = (when(beat + beats) - when(beat)) * 0.55 if "." in marks else 4.5 * ring
        width = (1.25 - 0.8 * nail) * (1.25 - 0.35 * strong) * 1e-3
        m = max(8, int(width * SR))
        touch = np.sin(np.pi * np.arange(m) / m) ** 1.5 * (1 + 0.35 * rng.standard_normal(m))
        touch /= np.abs(touch).sum() ** 0.5 * m ** 0.25
        where = max(2, int(SR / hz * rng.uniform(0.14, 0.2)))        # plucked a sixth of the way along
        pluck = np.concatenate([touch, np.zeros(where)])
        pluck[where:where + m] -= touch
        t60 = np.clip(3.6 * (220 / hz) ** 0.55, 0.7, 5) * ring
        dull = np.clip(0.24 - 0.12 * nail + 0.05 * (1 - strong), 0.06, 0.4)
        for cents, delay, amp, live in ((0, 0, .62, 1), (1.3, 0, .3, .45)) + (((-2.6, rng.uniform(.003, .009), .4, .9),) if course else ()):
            _string(out, int((t + delay) * SR), pluck * strong * amp, hz * 2 ** ((cents + rng.normal(0, .8)) / 1200), t60 * live, dull,
                    int(min(long, t60 * 1.6) * SR))
        if "^" in marks:
            _string(out, int((t - 0.075) * SR), pluck * strong * .4, hz * 2 ** (2 / 12), .4, dull, int(.075 * SR))
    return oaconvolve(out, body(rng, LUTE))[:n]


# ---------------------------------------------------------------- one long breath or bow: pitch and strength over the whole piece

def line(rng, n, notes, when, sa_scale, finger, slide, attack, release, vib_hz, vib_cents, vib_wait, scoop, late, phrase):
    """Turns notes into one pitch curve and one strength curve. Notes without a rest between them share a breath."""
    m = n // CR + 1
    t = np.arange(m) * CR / SR
    pitch = np.full(m, np.nan)
    amp, vib, start = np.zeros(m), np.zeros(m), np.zeros(m)
    shift = 0.0
    before = None
    for i, (beat, beats, hz, marks) in enumerate(notes):
        if not hz:
            before = None
            continue
        shift = 0.6 * shift + rng.normal(0, late)
        a, b = when(beat) + shift + late, when(beat + beats) + shift * 0.6 + late
        rest_next = i + 1 >= len(notes) or not notes[i + 1][2]
        if "." in marks:
            b = a + (b - a) * 0.55; rest_next = True
        p = np.log2(hz)
        here = (t >= a - 0.08) & (t < b + 0.6)
        goal = np.full(m, p)
        if before is None:
            goal += -scoop / 1200 * np.exp(-np.clip(t - a, 0, None) / 0.045)
        else:
            d = (slide if "/" in marks else finger) * rng.uniform(.85, 1.2)
            x = np.clip((t - a + d * 0.35) / d, 0, 1)
            goal = before + (p - before) * (x * x * (3 - 2 * x))
        if "^" in marks:
            above = min((s for s in sa_scale if s > p + 0.02), default=p + 2 / 12)
            g = rng.uniform(.075, .11)
            x = np.clip((t - a - g) / 0.03, 0, 1)
            goal = np.where(t < a - 0.02, goal, above + (p - above) * x)
        pitch[here] = goal[here]
        long = b - a
        level = swell(beat, phrase) * rng.uniform(.93, 1.05) * (1.05 if long > 0.8 else .95)
        shape = np.interp(t, [a, a + long * .45, b], [.86, 1.0, .78 if rest_next else .9])
        up = np.clip((t - a) / attack, 0, 1) if before is None else 1 - .28 * np.exp(-((t - a) / .022) ** 2)
        down = np.clip((b - t) / release + 1, 0, 1) if rest_next else (t < b)
        part = level * shape * (np.sin(up * np.pi / 2) if before is None else up) * (down ** 1.6 if rest_next else down)
        on = (t >= a) & (t < b + release)
        amp[on] = np.maximum(amp[on], part[on]) if before is None else part[on]
        vib += np.clip((t - a - vib_wait) / .5, 0, 1) * (t < b + .1) * (long > .7) * min(1.0, long / 2)
        if before is None:
            start += (t >= a - .012) * np.exp(-np.clip(t - a, 0, None) / .035)
        before = None if rest_next else p
    known = ~np.isnan(pitch)
    pitch = np.interp(t, t[known], pitch[known])
    beat_of_hand = np.sin(2 * np.pi * np.cumsum(vib_hz * (1 + .06 * slow_noise(rng, m, .8, SR / CR))) * CR / SR)
    pitch += (vib_cents * vib * beat_of_hand + 2.5 * slow_noise(rng, m, 5, SR / CR) + 3 * slow_noise(rng, m, .5, SR / CR)) / 1200
    amp *= 1 + .07 * vib * beat_of_hand + .035 * slow_noise(rng, m, 6, SR / CR)
    amp = np.convolve(amp, np.hanning(25) / np.hanning(25).sum(), "same")            # 35 ms: no finger is quicker
    smooth = lambda c: np.interp(np.arange(n) / CR, np.arange(m), c)
    return smooth(2 ** pitch), np.clip(smooth(amp), 0, None), smooth(start)


def scale(text, sa):
    return sorted({round(np.log2(hz) + o, 5) for _, _, hz, _ in tune(text, sa) if hz for o in (-1, 0, 1)})


def flute(rng, n, text, sa, when, start=0.0, loud=1.0, air=1.0, phrase=24.0):
    """Bansuri: a nearly pure tone, breath around every overtone, a small puff at the start of each breath."""
    hz, amp, puff = line(rng, n, tune(text, sa, start), when, scale(text, sa), .045, .21, .085, .13, 5.1, 15, .28, 45, .012, phrase)
    turn = 2 * np.pi * np.cumsum(hz) / SR
    out = np.zeros(n)
    for k, (part, power, breath) in enumerate([(1, 1, .020), (.30, 1.7, .016), (.17, 2.1, .013), (.055, 2.6, .008), (.035, 3, .005), (.014, 3.2, .0)], 1):
        high = np.clip((420 / hz) ** (.35 * (k - 1)), .1, 1.4)
        out += part * high * amp ** power * np.sin(k * turn + .3 * k)
        if breath:
            edge = sosfilt(butter(2, 35 + 15 * k, fs=SR, output="sos"), rng.standard_normal(n))
            out += air * breath * edge / edge.std() * np.sin(k * turn + k) * amp ** .8 * (1 + 2.2 * puff)
    wind = band(rng.standard_normal(n), 1800, 6000, 1)
    return loud * (out + air * .0035 * wind / wind.std() * (amp ** .7 + 1.5 * puff * (amp > .01)))


def sarangi(rng, n, text, sa, when, start=0.0, loud=1.0, bright=0.5, phrase=24.0):
    """A bowed string: thirty overtones that move under a fixed wooden body, so every slide and shake changes the colour."""
    notes = tune(text, sa, start)
    hz, amp, puff = line(rng, n, notes, when, scale(text, sa), .075, .26, .17, .24, 5.4, 13, .35, 25, .018, phrase)
    turn = 2 * np.pi * np.cumsum(hz) / SR
    f = np.arange(20, 12000, 10.0)
    colour = sum(a / np.sqrt(1 + (q * (f / c - c / f)) ** 2) for c, q, a in
                 ((270, 3.5, 1), (460, 5, 1.1), (760, 6, .8), (1150, 6, .75), (1750, 6, .5), (2500, 5, .42), (3300, 5, .28)))
    colour *= 10 ** (3.2 * np.interp(f, f[::9], slow_noise(rng, len(f[::9]), 6, 100)) / 20) / (1 + (f / 4200) ** 3)
    c_hz, c_amp = hz[::CR], amp[::CR]
    out = np.zeros(n)
    x = np.arange(n) / CR
    for k in range(1, 31):
        if hz.min() * k > 9000:
            break
        alive = 1 + .16 * slow_noise(rng, len(c_hz), 7, SR / CR)
        strong = np.interp(c_hz * k, f, colour) * k ** -(1.35 - .5 * bright) * c_amp ** (1 + .055 * k * (1 - .5 * bright)) * alive
        out += np.interp(x, np.arange(len(strong)), strong) * np.sin(k * turn + rng.uniform(0, 6.28))
    hair = band(rng.standard_normal(n), 500, 3800, 1)
    hair *= 1 + .8 * np.sin(turn)                                     # the hair grips and slips once per wave
    out += .028 * hair / hair.std() * amp * (1 + .8 * puff)
    halo = np.zeros(n)
    for step in scale(text, sa):                                       # thin strings below that nobody touches, only the air
        tone = 2 ** step
        if 180 < tone < 900:
            _string(halo, 0, out * .02, tone * 2 ** (rng.normal(0, 1.5) / 1200), 2.4, .22, n)
    return loud * (out + .55 * halo)


# ---------------------------------------------------------------- drum and bowl

def madal(rng, n, strokes, when, loud=1.0):
    """strokes: (beat, kind, strength). G open big skin, D both skins, T small skin ringing, K dry slap, t finger touch."""
    out = np.zeros(n)
    t = np.arange(int(.9 * SR)) / SR
    for beat, kind, strong in strokes:
        at = int((when(beat) + rng.normal(0, .007)) * SR)
        s = strong * rng.uniform(.85, 1.12)
        hit = np.zeros(len(t))
        if kind in "GD":
            base = 88 * rng.uniform(.99, 1.012)
            bend = np.cumsum(1 + .20 * s * np.exp(-t / .045)) / SR
            for ratio, amp, live in ((1, .72, .28), (1.58, .32, .13), (2.12, .2, .09), (2.66, .1, .06), (3.4, .06, .04)):
                hit += amp * np.exp(-t / live) * np.sin(2 * np.pi * base * ratio * bend + .4)
            hit += .10 * s * band(rng.standard_normal(len(t)), 200, 1400, 1) * np.exp(-t / .012)
        if kind in "DTt":
            base = 318 * rng.uniform(.992, 1.008)
            for ratio, amp, live in ((1, .55, .17), (2.01, .75, .14), (3.02, .42, .09), (4.05, .2, .06), (5.1, .1, .04)):
                live *= .35 if kind == "t" else 1
                hit += (.5 if kind == "D" else .62) * amp * s ** (.25 * ratio) * np.exp(-t / live) * np.sin(2 * np.pi * base * ratio * t)
            hit += .22 * s * band(rng.standard_normal(len(t)), 1200, 5200, 1) * np.exp(-t / .006)
        if kind == "K":
            hit += .7 * band(rng.standard_normal(len(t)), 450, 3000, 1) * np.exp(-t / .016)
            hit += .5 * np.exp(-t / .03) * np.sin(2 * np.pi * 205 * t)
        hit[:44] *= np.linspace(0, 1, 44)
        hit = hit[: max(0, n - at)]
        out[at:at + len(hit)] += hit * s * loud
    return out


def bowl(rng, n, notes, when, loud=1.0, live=1.0):
    """A small bronze bowl struck with a soft stick: each tone is a pair that beats slowly."""
    out = np.zeros(n)
    for beat, beats, hz, marks in notes:
        if not hz:
            continue
        at = int((when(beat) + rng.normal(0, .015)) * SR)
        t = np.arange(min(n - at, int(9 * live * SR))) / SR
        s = loud * rng.uniform(.85, 1.1)
        soft = 1 - np.exp(-t / .006)
        for ratio, amp, t60, beating in ((1, 1, 8, .7), (2.76, .5, 5, 1.3), (5.23, .2, 2.6, 2.1), (8.4, .07, 1.2, 3)):
            low = 10 ** (-3 * t / (t60 * live * (300 / hz) ** .3))
            out[at:at + len(t)] += s * amp * soft * low * (np.sin(2 * np.pi * hz * ratio * t) + .6 * np.sin(2 * np.pi * (hz * ratio + beating) * t + 1)) / 1.6
    return out


# ---------------------------------------------------------------- the room

def room(rng, seconds=1.5):
    """A wooden room: a few early walls, then a tail that gets darker."""
    t = np.arange(int(seconds * 1.3 * SR)) / SR
    ears = []
    for side in range(2):
        tail = sum(a * (band(rng.standard_normal(len(t)), lo, hi, 2)) * 10 ** (-3 * t / (seconds * s))
                   for lo, hi, s, a in ((90, 420, 1.1, 1.1), (420, 2200, 1.0, 1), (2200, 7000, .55, .8)))
        tail *= np.clip((t - .012) / .03, 0, 1)
        for d in rng.uniform(.009, .055, 7):
            tail[int(d * SR)] += rng.choice([-1, 1]) * 14 * np.exp(-d / .03) * tail.std()
        ears.append(tail / np.sqrt((tail ** 2).sum()))
    return np.array(ears)


def mix(rng, n, tracks, lufs, seconds=1.5):
    """tracks: (sound, loudness in dB against the tune, place -1 left to 1 right, how much room). Returns stereo."""
    dry, send = np.zeros((2, n)), np.zeros((2, n))
    for sound, level, place, far in tracks:
        sound = sound / np.abs(sound).max()
        sound *= 10 ** ((level - 20 - loudness(sound)) / 20)
        a = (place + 1) * np.pi / 4
        for ear, g in enumerate((np.cos(a), np.sin(a))):
            late = int((place if ear == 0 else -place) * 14) if (place > 0) == (ear == 0) else 0
            dry[ear] += g * np.roll(sound, abs(late))
            send[ear] += (.6 + .4 * g) * far * sound
    walls = room(rng, seconds)
    out = dry + np.array([oaconvolve(send[e], walls[e])[:n] for e in range(2)])
    out = sosfilt(butter(2, 45, "high", fs=SR, output="sos"), out).T
    out *= 10 ** ((lufs - loudness(out)) / 20)
    quiet = np.abs(out).max(1) > 10 ** (-62 / 20)
    out = out[: min(n, len(quiet) - np.argmax(quiet[::-1]) + SR // 2)]
    fade = np.ones(len(out)); fade[-int(2.5 * SR):] = np.linspace(1, 0, int(2.5 * SR)) ** 1.5
    return out * fade[:, None]


# ---------------------------------------------------------------- the pieces

def arp(rng, chords, pattern, sa, start=0.0, skip=0.06):
    """One chord a bar, picked in a pattern: '0 2 3 1 2 3' are the strings, - is silence."""
    notes, beat = [], start
    for chord in chords.split("|"):
        tones = [x[2] for x in tune(chord, sa)]
        for p in pattern.split():
            if p != "-" and (rng.random() > skip or beat == start):
                notes.append((beat, 1.0, tones[int(p) % len(tones)], ""))
            beat += 1
    return notes


HOME_A = "G:2 P D:3 | S':2 D P:3 | G:2 R G:2 P | R:6 | G:2 P D:3 | S' R' S' D:3 | P:2 G R:2 G | S:5 -"
HOME_B = "S':2 R' /G':3 | ^R':2 S' D:3 | S':2 D P:2 D | /G:3 R:3 | S:2 R G:2 P | D:2 P /G:3 | R:2 G R S D, | S:5 -"
HOME_CHORDS = "S, P, S G | D,, S G D | S, P, S G | P,, P, R P"
VILLAGE_A = "R:2 G P:3 | D P G P:3 | D:2 S' D P G | R:4 -:2 | R:2 G P:3 | D S' R' ^S':3 | D P G R:2 D, | S:4 -:2"
VILLAGE_B = "S':3 R' S' D | P:2 D S':3 | R':2 G' R' S' D | /P:3 D:2 - | S':2 D P D P | G:2 P /R:3 | G P G R:2 D, | S:4 -:2"
VILLAGE_CHORDS = "P,, R P | S, G P | D,, S G | P,, R P | S, G P | D,, S D | P,, R P | S, G S'"


def home():
    """Fire, wood smoke, somebody else in the room. The theme of the house."""
    rng = np.random.default_rng(11); sa = 196.0
    end = 28 * 6; when = clock(112, end); n = int((when(end) + 7) * SR)
    soft = arp(rng, "|".join([HOME_CHORDS] * 7), "0 2 3 1 3 2", sa)
    top = lute(rng, n, tune(HOME_A, sa * 2, 24), when, .95, .55)
    end_tune = lute(rng, n, tune("G:2 P D:3 | S':6", sa * 2, 26 * 6), when, .6, .4)
    bow = sarangi(rng, n, HOME_B, sa, when, 72, 1, .3)
    pipe = flute(rng, n, HOME_A, sa * 2, when, 120)
    under = sarangi(rng, n, "S:12 | D,:6 P,:6 | S:12 | P,:6 S:12", sa, when, 120, 1, .1, 48)
    return mix(rng, n, [(lute(rng, n, soft, when, .6, .15), -7, -.25, .22), (top + end_tune, -4, .1, .2), (bow, -2, .35, .3), (pipe, -2, -.4, .35), (under, -13, .4, .5)], -20)


def village(fast=False):
    """Neighbours, tools, gossip. Six beats, two steps, a madal. The market plays the same tune quicker and lighter."""
    rng = np.random.default_rng(23 if fast else 21); sa = 392.0
    bars = 4 + 16 + (20 if fast else 24) + 2; end = bars * 6
    when = clock(246 if fast else 208, end, 48, .02, .35, 6); n = int((when(end) + 5) * SR)
    beats = []
    for bar in range(0 if fast else 2, bars - 2):
        b = bar * 6
        plain = [(0, "D", .85), (2, "t", .35), (3, "T", .6), (4, "t", .3), (5, "G", .5)]
        light = [(0, "T", .55), (2, "t", .4), (3, "K", .35), (4, "t", .35), (5, "t", .4)]
        fill = [(0, "D", .85), (1, "t", .4), (2, "T", .55), (3, "G", .7), (4, "T", .5), (5, "T", .65)]
        turn = fill if bar % 4 == 3 else (light if fast and bar % 2 else plain)
        beats += [(b + p, k, s * rng.uniform(.85, 1.1)) for p, k, s in turn if rng.random() > .06]
        if rng.random() < .3:
            beats.append((b + 3.5, "t", .25))
    beats += [(end - 12, "D", .8), (end - 9, "T", .5), (end - 6, "D", .7)]
    drum = madal(rng, n, beats, when, .55 if fast else .6)
    chords = "|".join([VILLAGE_CHORDS] * 6).split("|")[: bars - 2]
    strum = arp(rng, "|".join(chords), "0 - 1 2 - 1" if fast else "0 1 2 1 2 1", sa / 2, 0, .1)
    pluck = lute(rng, n, strum + tune("S, S", sa / 2, end - 12), when, .32 if fast else .46, .4, .6)
    if fast:
        pipe = flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24, 1, .8, 48) + flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24 + 96 + 24, .9, .8, 48)
        pluck += lute(rng, n, tune(VILLAGE_A, sa, 24 + 96 + 24), when, .3, .5, .5)
        return mix(rng, n, [(pipe, 0, .2, .25), (drum, -5, -.25, .16), (pluck, -9, -.45, .2)], -20, 1.2)
    pipe = flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24, 1, 1, 48) + flute(rng, n, VILLAGE_B, sa, when, 24 + 96 + 48 + 48, .9, 1, 48)
    answer = lute(rng, n, tune(VILLAGE_A, sa, 24 + 96), when, .8, .6, .8) + lute(rng, n, tune(VILLAGE_A, sa / 2, 24 + 96 + 96), when, .3, .3, .8)
    bow = sarangi(rng, n, VILLAGE_A, sa / 2, when, 24 + 96 + 48, 1, .4, 48)
    return mix(rng, n, [(pipe, 0, .25, .3), (drum, -5, -.2, .18), (pluck, -8, -.45, .22), (answer, -4, .05, .22), (bow, -2, .45, .3)], -20)


def market():
    return village(True)


def arrival():
    """Rolling down out of the forest into the sunset. One flute, a few strings, a lot of air."""
    rng = np.random.default_rng(5); sa = 293.66
    song = ("P:2 D S':4 - | /R':1.5 S':.5 D P:3 -:2 | m P /D:3 ^P m R:3 - | S R m:1.5 ^P:.5 D:2 /S':4 -:2 | "
            "^R' S' D ^D:.5 P:.5 /m:3 - | R m P:2 /R S:5 -:2")
    end = 6 + beats_in(song) + 8; when = clock(50, end, 12, .05, .3); n = int((when(end) + 7) * SR)
    low = arp(rng, "|".join(["S,, P,, S, P, | S,, m,, S, m, | P,,, P,, R, P, | S,, P,, S, P,"] * 5), "0 1 2 3", sa, 0, .22)
    low = [x for x in low if x[0] < end - 9]
    reply = tune("P'. D' S'':2", sa / 2, 6 + 7) + tune("R'' S'' D':2", sa / 2, 6 + 15) + tune("m' R' S':2", sa / 2, 6 + 25.5)
    glimpse = tune("G' P' D':2 S'':4", sa / 2, end - 9)                # the first notes of the house theme
    pipe = flute(rng, n, song, sa, when, 6, 1, 1.25, 12)
    drone = sarangi(rng, n, "S,:14 | P,,:8 S,:14 | m,,:8 S,:16", sa, when, 4, 1, .05, 60)
    rings = bowl(rng, n, tune("S -:15 P -:15 S -:14 S", sa, 0), when)
    return mix(rng, n, [(pipe, 0, .1, .5), (lute(rng, n, low, when, .6, .1, 1.3, .02), -7, -.3, .35), (lute(rng, n, reply + glimpse, when, .6, .3, 1.2, .02), -4, .35, .4),
                        (drone, -17, 0, .6), (rings, -17, -.1, .6)], -21, 2.4)


def house_dark():
    """A house nobody has slept in for years. Not a threat: only waiting."""
    rng = np.random.default_rng(7); sa = 146.83
    song = "S:3 /g:3 | m /g:3 S:4 -:3 | n, S /m:4 g:2 -:3 | P:3 m /g:2 S n, S:4 -:4 | g:2 m:2 /P:4 m g /S:6"
    end = 6 + beats_in(song) + 6; when = clock(48, end, 13, .05, .3); n = int((when(end) + 8) * SR)
    drops = tune("P' -:4 g'' -:6 n' S'' -:5 P' -:7 m' g' -:6 P' n' -:6 S'' -:4 P' -:3 G' -:1 P' S''", sa, 2)
    rings = tune("S' -:11 P' -:13 S' -:14 n' -:10 S'", sa, 0)
    return mix(rng, n, [(sarangi(rng, n, song, sa, when, 6, 1, .15, 13), 0, .2, .55), (lute(rng, n, drops, when, .5, .2, 1.3, .03, 13), -4, -.35, .5),
                        (bowl(rng, n, rings, when, 1, 1.2), -13, 0, .6)], -23, 2.6)


def forest():
    """Pine needles and light. The flute calls, the strings answer like something far between the trees."""
    rng = np.random.default_rng(13); sa = 329.63
    song = ("S'. ^S' R':.5 S':.5 D:3 -:4 | P D S':.5 R':.5 /G':3 ^R' S':2 -:4 | D. ^D S':.5 D:.5 P:3 -:3 | G P /D:2 P:.5 G:.5 R:3 -:3 | "
            "G' R'. G' R'. S':.5 D:.5 S':3 -:4 | ^G' R':.5 S':.5 D P /D:4 -:3 | P:.5 D:.5 S' /P:2 G R /S:5")
    end = 5 + beats_in(song) + 6; when = clock(66, end, 11, .05, .3); n = int((when(end) + 6) * SR)
    echo = []
    for at, text in ((12, "S'' R''. D':2"), (24, "G''. R'' S'':2"), (35, "D' P'. G':2"), (47, "P'. G' R':2"), (59, "S''. G'' R'':2"), (70, "D'. S'' P':2")):
        echo += tune(text, sa, at)
    steps = [x for x in arp(rng, "|".join(["S, P, S G | D,, S G D | P,, R P S | S, G P S'"] * 6), "0 - 2 1 3 -", sa / 1, 0, .2) if x[0] < end - 8]
    return mix(rng, n, [(flute(rng, n, song, sa, when, 5, 1, 1.3, 11), 0, .15, .5), (lute(rng, n, echo, when, .5, .05, .9, .02, course=False), -6, -.5, .7),
                        (lute(rng, n, steps, when, .6, .1, 1.1), -7, -.15, .3), (sarangi(rng, n, "S,:24 D,,:12 P,,:12 S,:24", sa, when, 3, 1, 0, 70), -19, .45, .6)], -21, 2.0)


def rain():
    """Drops off the roof edge, a bow by the window. The notes are those of the rain ragas: S R m P n."""
    rng = np.random.default_rng(17); sa = 146.83
    song = ("P:4 /m:2 | R:6 | m:2 /R:2 S:2 | n,:2 S:4 | R:2 /m:4 | P:3 n:1 /P:2 | m:3 /R:3 | S:5 - | "
            "P:2 n:4 | /S':5 n | P:2 /m:2 P:2 | /R:6 | m:2 P:1 /m:3 | R:2 S:2 n,:2 | S:6")
    end = 18 + beats_in(song) + 10; when = clock(74, end, 24, .03, .3); n = int((when(end) + 6) * SR)
    drip = []
    bars = "S P S' R' | S P S' R' | P, R P S' | n,, m n R' | S P S' m' | P, R P n".split("|")
    for half in range(int((end - 6) * 2)):
        tones = [x[2] for x in tune(bars[(half // 12) % len(bars)], sa)]
        if rng.random() < .8:
            drip.append((half / 2, .5, tones[(0, 2, 1, 3, 2, 1)[half % 6]] * (1 if half % 6 else .5 if tones[0] > 140 else 1), ""))
    loose = [(b, .5, sa * 4 * 2 ** (rng.choice([0, 2, 5, 7, 10]) / 12), ".") for b in np.sort(rng.uniform(4, end - 6, 26))]
    return mix(rng, n, [(sarangi(rng, n, song, sa * 2, when, 18, 1, .2, 24), 0, .25, .45), (lute(rng, n, drip, when, .6, .1, .8, .012), -4, -.3, .3),
                        (lute(rng, n, loose, when, .5, .3, .4, .02, course=False), -11, .55, .7),
                        (flute(rng, n, "S:6 R:4 /m:8 P:6 /S:8", sa * 2, when, 18 + 48, 1, 1.4, 40), -9, -.5, .6)], -21, 1.9)


def night():
    """The house theme half asleep: a low flute, a bronze bowl, the strings barely touched."""
    rng = np.random.default_rng(19); sa = 220.0
    song = "G P D:4 -:2 | S' D P:4 -:2 | G R /G:2 P /R:4 -:3 | G P D:3 /S':3 -:2 | ^D P G /R:3 -:3 | P, D, S:2 R /G:4 -:2 | R S D, /S:6"
    end = 8 + beats_in(song) + 6; when = clock(54, end, 8, .05, .35); n = int((when(end) + 9) * SR)
    rings = [x for x in tune("S -:7 P -:7 " * 6, sa * 2, 0) if x[0] < end - 3]
    low = [x for x in arp(rng, "|".join(["S,, P,, S, G, | D,,, S,, G, D,"] * 9), "0 1 - 2 - 3 - -", sa, 2, .12) if x[0] < end - 6]
    return mix(rng, n, [(flute(rng, n, song, sa, when, 8, 1, 1.4, 8), 0, .15, .5), (bowl(rng, n, rings, when, 1, 1.3), -12, -.25, .5),
                        (lute(rng, n, low, when, .6, 0, 1.4, .02), -5, -.2, .35), (sarangi(rng, n, "S,:32 P,,:16 S,:24", sa, when, 4, 1, 0, 80), -18, .35, .6)], -23, 2.4)


def kitler():
    """Four white paws on a wall. He has seen you. He does not hurry."""
    rng = np.random.default_rng(29); sa = 261.63
    song = ("S. - G. - | P:.5. M:.5. P. -:2 | D. P. M:.5 P:.5 G | -:2 R. - | S. - G. - | P:.5. D:.5. S'. -:2 | D:.5 P:.5 G. R. D,. | S:2 -:2 | "
            "S'. - D. - | P:.5. D:.5. P:.5. M:.5. G - | R. G. P:.5 G:.5 R. | -:4 | G P D:2 | S' D P:2 | G:.5 R:.5 D,. R. G. | S:3 -")
    again = song[song.index("S'. - D."):]                            # he goes on as if he had not stopped to look
    end = 4 + beats_in(song) + 4 + beats_in(again) + 3; second = 4 + beats_in(song) + 4; when = clock(98, end, 16, .04, .4, 5); n = int((when(end) + 5) * SR)
    paws = lute(rng, n, tune(song, sa * 2, 4) + tune(again, sa * 2, second), when, .8, .5, .7, .008, 16, course=False)
    walk = "S,. -. P,. -. | S,. -. P,. -. | D,,. -. G,. -. | P,,. -. R,. -. |" * 8
    walk = lute(rng, n, [x for x in tune(walk, sa, 4) if x[0] < end - 4 and not second - 4 <= x[0] < second] + tune("S, S,,", sa, end - 3), when, .5, .15, .7, .01, 16)
    taps = [(b + o, k, s) for b in np.arange(4, end - 6, 4.0) for o, k, s in ((1, "t", .5), (2.5, "t", .35), (3, "K", .3)) if rng.random() < .85]
    pipe = flute(rng, n, "G P D:2 | S' D P:2 | G:.5 R:.5 D,. R. G. | S:3 -", sa * 2, when, second + beats_in(again) - 16, 1, 1, 16)
    bows = sarangi(rng, n, "/S:2 -:44 | /G:2 -:26 /S:2", sa, when, 4 + 14, 1, .3, 16)
    ting = bowl(rng, n, tune("S'' -:15 P'' -:15 S'' -:19 D'' -:15 S''", sa, 4 + 11), when, 1, .5)
    return mix(rng, n, [(paws, -1, .1, .22), (walk, -6, -.3, .2), (madal(rng, n, taps, when), -11, -.1, .18), (pipe, -3, .35, .35), (bows, -9, .4, .4), (ting, -14, .5, .4)], -21, 1.2)


PIECES = [arrival, house_dark, home, village, market, forest, rain, night, kitler]

if __name__ == "__main__":
    for piece in PIECES:
        if len(sys.argv) < 2 or piece.__name__ in sys.argv[1:]:
            sound = piece()
            save(AUDIO / "music" / f"{piece.__name__}.ogg", sound, 0.55)
            print(f"{piece.__name__:12s} {len(sound) / SR:6.1f} s  {loudness(sound):6.1f} LUFS  peak {20 * np.log10(np.abs(sound).max()):5.1f} dB")
