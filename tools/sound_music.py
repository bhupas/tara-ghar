"""Composes and plays the music of Tara Ghar. Every melody is our own. The lute, the flute, the bow and the hand drum are recorded notes
(CC0), one file a note; the bronze bowl, the string machine and the glass piano of the star years are maths. All in one wooden room, on tape.
Run: "$PY" tools/sound_music.py <folder with the recordings> [piece ...]      writes audio/music/<piece>.ogg

The notes lie in dl/music of that folder. They come from github.com/sgossner/VCSL: Strumstick_Finger_*, TenRecorder_Sus_* (Baroque Tenor Recorder), Darbuka_*, Quinto_*, and
Harp_<note> (Folk Harp, EWHarp_Normal_<note>_v2_RR1); and from github.com/sgossner/VSCO-2-CE: Violin_<note> (Solo Violin, LLVln_ArcoVib_<note>_p)
and Cello_<note> (Cello Section, susvib). Sharps are written As, Cs, Ds, Fs, Gs.

Tunes are written in sargam: S r R g G m M P d D n N, a small letter is the flat one. ' is an octave up, a comma an octave
down, :2 lasts two beats, - is a rest. Before a note: / slides into it, ^ touches the note above first. After it: . is short."""
import re, sys
from functools import cache
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.ndimage import map_coordinates, spline_filter1d
from scipy.signal import butter, sosfilt, oaconvolve, resample_poly
from sound import SR, STAR, AUDIO, loudness, save

STEPS = dict(S=0, r=1, R=2, g=3, G=4, m=5, M=6, P=7, d=8, D=9, n=10, N=11)
NOTES = Path(".")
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


# ---------------------------------------------------------------- recorded notes

def pitch(x, low=45, high=1600):
    """The deepest dip of the average difference between the sound and itself, shifted (YIN)."""
    size = 8192; x = x[int(.35 * SR):][:size + SR // low + 2]
    x = np.pad(x, (0, size + SR // low + 2 - len(x)))
    lag = np.arange(1, SR // low)
    d = np.array([((x[:size:2] - x[i:size + i:2]) ** 2).sum() for i in lag])
    d *= lag / (np.cumsum(d) + 1e-12)
    i = SR // high + np.where(d[SR // high:] < max(.12, d[SR // high:].min() * 1.6))[0][0]
    while i + 1 < len(d) and d[i + 1] < d[i]:
        i += 1
    a, b, c = d[i - 1], d[i], d[min(i + 1, len(d) - 1)]
    return SR / (lag[i] + .5 * (a - c) / (a - 2 * b + c + 1e-12))


@cache
def notes_of(start):
    """Every recorded note whose file begins like this, low to high: (hertz, sound ready for read, seconds, file name)."""
    out = []
    for f in sorted(NOTES.glob(start + "*.wav")):
        x, rate = sf.read(f, always_2d=True); x = x.mean(1)
        if rate != SR:
            x = resample_poly(x, SR, rate)
        x = x[max(0, np.argmax(np.abs(x) > np.abs(x).max() * .02) - 150):]
        letter, octave = re.findall(r"_([A-G]s?)(\d)", f.stem)[0]
        said = int(octave) + "C Cs D Ds E F Fs G Gs A As B".split().index(letter) / 12
        out.append([pitch(x), spline_filter1d(x / np.sqrt((x[int(.2 * SR):int(1.6 * SR)] ** 2).mean()) * .1), len(x) / SR, f.stem, said])
    assert out, f"no notes {start}* in {NOTES}"
    off = np.array([said - np.log2(hz) for hz, *_, said in out])
    for one, wrong in zip(out, np.round(off - np.median(off))):             # a weak ground tone is easily heard an octave too high: most of them are right
        one[0] *= 2 ** wrong
    return sorted((one[:4] for one in out), key=lambda one: one[0])


def near(bank, hz):
    return min(bank, key=lambda one: abs(np.log2(one[0] / hz)) + (.04 if one[0] < hz else 0))


def read(x, where):
    return map_coordinates(x, [where], order=3, mode="constant", prefilter=False)


def lute(rng, n, notes, when, loud=1.0, nail=0.45, ring=1.0, late=0.010, phrase=24.0):
    """A small lute with metal strings, a harp for the lowest ones. nail: 0 soft finger, 1 hard pick."""
    out = np.zeros(n)
    for beat, beats, hz, marks in notes:
        if not hz:
            continue
        t = when(beat) + abs(rng.normal(0, late))
        strong = loud * swell(beat, phrase) * (1.12 if beat % 3 == 0 else 0.94) * rng.uniform(0.88, 1.08)
        bank = notes_of("Harp_") if hz < 150 else [one for one in notes_of("Strumstick_Finger") if ("vl3" if strong > .82 and nail > .4 else "vl2") in one[3]]
        own, x, seconds, _ = near(bank, hz * 2 ** (rng.choice([0, 0, .8]) / 12))            # not always the very same recording
        step = hz * 2 ** (rng.normal(0, 2) / 1200) / own
        live = (when(beat + beats) - when(beat)) * .55 if "." in marks else min(3.6 * ring, seconds / step - .05)
        at = int(t * SR); m = min(int(live * SR), n - at); fade = min(m, int(.35 * SR))
        tone = read(x, np.arange(m) * step); tone[-fade:] *= np.linspace(1, 0, fade) ** 2
        out[at:at + m] += tone / np.abs(tone[:int(.4 * SR)]).max() * strong * .5
        if "^" in marks:
            m = int(.075 * SR); tone = read(x, np.arange(m) * step * 2 ** (2 / 12)); tone[-600:] *= np.linspace(1, 0, 600)
            out[at - m:at] += tone / np.abs(tone).max() * strong * .2
    return out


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


def breath(bank, rng, n, text, sa, when, start, phrase, hand, skip, wind, join):
    """The hand comes from line(): one pitch and one strength over the whole piece. Under them run the recordings, one a note."""
    notes = tune(text, sa, start)
    hz, amp, puff = line(rng, n, notes, when, scale(text, sa), *hand, phrase)
    out = np.zeros(n); before = False; j = int(join * SR)
    for i, (beat, beats, f, marks) in enumerate(notes):
        if not f:
            before = False
            continue
        after = i + 1 < len(notes) and notes[i + 1][2] > 0 and "." not in marks
        a = max(0, int((when(beat) - (join / 2 if before else .03)) * SR)); b = min(n, int((when(beat + beats) + (join / 2 if after else .5)) * SR))
        own, x, seconds, _ = near(bank, f)
        where = np.cumsum(hz[a:b] / own) + (rng.uniform(skip, skip + .5) * SR if before else 0)
        room = (seconds - .6) * SR
        where = np.where(where > room, room - np.abs((where - room) % (2 * SR) - SR), where)            # longer than the recording: back and forth
        tone = read(x, where)
        if before: tone[:j] *= np.sin(np.linspace(0, np.pi / 2, j))
        if after: tone[-j:] *= np.cos(np.linspace(0, np.pi / 2, j))
        out[a:b] += tone; before = after
    air = band(rng.standard_normal(n), 1500, 6500, 1)
    return out * 10 * amp + wind * air / air.std() * (amp ** .7 + 1.6 * puff * (amp > .01))


def flute(rng, n, text, sa, when, start=0.0, loud=1.0, air=1.0, phrase=24.0):
    """A wooden flute, with a little more breath than it was recorded with."""
    return loud * breath(notes_of("TenRecorder_Sus_"), rng, n, text, sa, when, start, phrase, (.045, .21, .07, .13, 5.1, 14, .28, 40, .012), .5, .012 * air, .05)


def sarangi(rng, n, text, sa, when, start=0.0, loud=1.0, phrase=24.0):
    """A bowed string that slides from note to note: a violin, or cellos when the tune goes deeper than that. They shake by themselves."""
    deep = min(x[2] for x in tune(text, sa) if x[2]) < 150
    return loud * breath(notes_of("Cello_" if deep else "Violin_"), rng, n, text, sa, when, start, phrase, (.075, .26, .16, .26, 5.4, 3, .35, 25, .018), 1.2, 0, .09)


# ---------------------------------------------------------------- the star years: a string machine, a glass piano, tape

def held(chords, sa, size, start=0.0, end=1e9):
    """The chords of an arp, each as one long sound."""
    return [(start + i * size, size, hz, "") for i, chord in enumerate(chords.split("|")) for hz in sorted({x[2] for x in tune(chord, sa)}) if start + i * size < end]


def pad(rng, n, notes, when, detune):
    """A warm string machine: three slightly different saws a note, little above 900 Hz, opening and closing slowly."""
    out = np.zeros(n); t = np.arange(n) / SR
    for beat, beats, hz, marks in notes:
        a = max(0, int((when(beat) - .3) * SR)); b = min(n, int((when(beat + beats) + 1.1) * SR)); m = np.arange(b - a); s = t[a:b]
        shape = np.sin(np.clip(m / (.9 * SR), 0, 1) * np.pi / 2) * np.sin(np.clip((b - a - m) / (1.3 * SR), 0, 1) * np.pi / 2)
        while hz < 150:
            hz *= 2
        for cents in (-detune, 0, detune * .8):
            g = hz * 2 ** ((cents + rng.normal(0, 1)) / 1200)
            turn = 2 * np.pi * g * s + .35 * np.sin(2 * np.pi * (.31 + .01 * cents) * s + cents) + rng.uniform(0, 6.28)
            for k in range(1, 9):
                if g * k < 2600:
                    out[a:b] += shape * np.sin(k * turn) / k / np.sqrt(1 + (g * k / (620 + 260 * np.sin(2 * np.pi * s / 19))) ** 4)
    return out


def wide(rng, n, notes, when, level, far=.35):
    """Two pads, one for each ear, as tracks for mix."""
    return [(pad(rng, n, notes, when, 7), level, -.8, far), (pad(rng, n, notes, when, 9), level, .8, far)]


def glass(rng, n, notes, when, loud=1.0):
    """The electric piano of those years: one tone shakes another, brightest at the touch."""
    out = np.zeros(n)
    for beat, beats, hz, marks in notes:
        if not hz:
            continue
        at = int((when(beat) + abs(rng.normal(0, .008))) * SR); t = np.arange(min(n - at, int(3.2 * SR))) / SR
        s = loud * swell(beat) * rng.uniform(.85, 1.1)
        x = np.exp(-t / .95) * np.sin(2 * np.pi * hz * t + (1.1 * np.exp(-t / .35) + .15) * s * np.sin(2 * np.pi * hz * t))
        x += .16 * np.exp(-t / .12) * np.sin(2 * np.pi * hz * 7 * t)
        x *= 1 + .16 * np.sin(2 * np.pi * 4.6 * t); x[:90] *= np.linspace(0, 1, 90); x[-4000:] *= np.linspace(1, 0, 4000)
        out[at:at + len(t)] += s * x
    return out


def tape(x):
    """Old tape: the speed breathes by a few cents, the very top is soft, loud moments round off."""
    t = np.arange(len(x)) / SR
    where = np.clip(t * SR + SR * (.00035 * np.sin(2 * np.pi * .55 * t) + .00004 * np.sin(2 * np.pi * 6.3 * t)), 0, len(x) - 1)
    x = np.stack([read(spline_filter1d(ear), where) for ear in x.T], 1)
    return np.tanh(sosfilt(butter(1, 9500, fs=SR, output="sos"), x, axis=0) * 1.5) / 1.5


# ---------------------------------------------------------------- drum and bowl

@cache
def hit_of(name, hz):
    """One recorded stroke, its skin tuned to hz (0: as it is), its loudest moment 1."""
    x, rate = sf.read(NOTES / f"{name}.wav", always_2d=True); x = x.mean(1)
    x = x[max(0, np.argmax(np.abs(x) > np.abs(x).max() * .05) - 40):]
    own = np.abs(np.fft.rfft(x[int(.02 * rate):int(.25 * rate)], 1 << 17)); own[:int(100 * (1 << 17) / rate)] = 0          # the stand hums below that
    step = rate / SR * (hz / (own.argmax() * rate / (1 << 17)) if hz else 1)
    x = read(spline_filter1d(x), np.arange(0, len(x) - 1, step))[:SR]; x[-2000:] *= np.linspace(1, 0, 2000)
    return x / np.abs(x).max()


def madal(rng, n, strokes, when, sa, loud=1.0):
    """A hand drum. strokes: (beat, kind, strength). G open big skin, D both skins, T small skin ringing, K dry slap, t finger touch.
    The small skin is tuned to the nearest S or P of the song, as players do."""
    tuned = min((sa * o * k / 318 for o in (.25, .5, 1, 2) for k in (1, 1.5)), key=lambda q: abs(np.log(q)))
    out = np.zeros(n)
    for beat, kind, strong in strokes:
        at = int((when(beat) + rng.normal(0, .007)) * SR); s = strong * rng.uniform(.85, 1.12) * loud; turn = rng.integers(1, 3)
        parts = []
        if kind in "GD": parts.append((f"Darbuka_1_hit_vl2_rr{turn}", 96 * tuned, .8))
        if kind in "DT": parts.append((f"Quinto_HitN_v3_rr{turn}_Sum", 318 * tuned, .55 if kind == "D" else .75))
        if kind == "t": parts.append(("Quinto_HitN_v2_rr1_Sum", 318 * tuned, .6))
        if kind == "K": parts.append(("Darbuka_2_hit_vl2_rr1", 0, .7))
        for name, hz, power in parts:
            hit = hit_of(name, hz)[: max(0, n - at)]
            out[at:at + len(hit)] += hit * s * power * (np.exp(-np.arange(len(hit)) / SR / .07) if kind == "t" else 1)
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
    out = tape(out * 10 ** ((lufs - loudness(out)) / 20))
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
    bow = sarangi(rng, n, HOME_B, sa, when, 72, 1)
    pipe = flute(rng, n, HOME_A, sa * 2, when, 120)
    keys = glass(rng, n, [x for x in arp(rng, "|".join([HOME_CHORDS] * 7), "0 - 2 - 3 -", sa * 2, 0, 0) if x[0] < 24 or x[0] >= 72], when, .7)
    return mix(rng, n, [(lute(rng, n, soft, when, .6, .15), -8, -.25, .22), (top + end_tune, -4, .1, .22), (bow, -3, .35, .4), (pipe, -2, -.3, .4), (keys, -12, .45, .4),
                        *wide(rng, n, held("|".join([HOME_CHORDS] * 7), sa, 6), when, -13)], -20, 1.8)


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
    drum = madal(rng, n, beats, when, sa, .55 if fast else .6)
    chords = "|".join([VILLAGE_CHORDS] * 6).split("|")[: bars - 2]
    strum = arp(rng, "|".join(chords), "0 - 1 2 - 1" if fast else "0 1 2 1 2 1", sa / 2, 0, .1)
    pluck = lute(rng, n, strum + tune("S, S", sa / 2, end - 12), when, .32 if fast else .46, .4, .6)
    if fast:
        pipe = flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24, 1, .8, 48) + flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24 + 96 + 24, .9, .8, 48)
        pluck += lute(rng, n, tune(VILLAGE_A, sa, 24 + 96 + 24), when, .3, .5, .5)
        return mix(rng, n, [(pipe, 0, .2, .25), (drum, -5, -.25, .16), (pluck, -9, -.45, .2)], -20, 1.2)
    pipe = flute(rng, n, VILLAGE_A + VILLAGE_B, sa, when, 24, 1, 1, 48) + flute(rng, n, VILLAGE_B, sa, when, 24 + 96 + 48 + 48, .9, 1, 48)
    answer = lute(rng, n, tune(VILLAGE_A, sa, 24 + 96), when, .8, .6, .8) + lute(rng, n, tune(VILLAGE_A, sa / 2, 24 + 96 + 96), when, .3, .3, .8)
    bow = sarangi(rng, n, VILLAGE_A, sa / 2, when, 24 + 96 + 48, 1, 48)
    return mix(rng, n, [(pipe, 0, .25, .3), (drum, -5, -.2, .18), (pluck, -8, -.45, .22), (answer, -4, .05, .22), (bow, -2, .45, .3)], -20)


def market():
    return village(True)


def arrival():
    """Rolling down out of the forest into the sunset. One flute, a few strings, a lot of air."""
    rng = np.random.default_rng(5); sa = 293.66
    song = ("P:2 D S':4 - | /R':1.5 S':.5 D P:3 -:2 | m P /D:3 ^P m R:3 - | S R m:1.5 ^P:.5 D:2 /S':4 -:2 | "
            "^R' S' D ^D:.5 P:.5 /m:3 - | R m P:2 /R S:5 -:2")
    end = 6 + beats_in(song) + 8; when = clock(50, end, 12, .05, .3); n = int((when(end) + 7) * SR)
    chords = "|".join(["S,, P,, S, P, | S,, m,, S, m, | P,,, P,, R, P, | S,, P,, S, P,"] * 5)
    low = arp(rng, chords, "0 1 2 3", sa, 0, .22)
    low = [x for x in low if x[0] < end - 9]
    reply = tune("P'. D' S'':2", sa / 2, 6 + 7) + tune("R'' S'' D':2", sa / 2, 6 + 15) + tune("m' R' S':2", sa / 2, 6 + 25.5)
    glimpse = tune("G' P' D':2 S'':4", sa / 2, end - 9)                # the first notes of the house theme
    pipe = flute(rng, n, song, sa, when, 6, 1, 1.25, 12)
    rings = bowl(rng, n, tune("S -:15 P -:15 S -:14 S", sa, 0), when)
    return mix(rng, n, [(pipe, 0, .1, .5), (lute(rng, n, low, when, .6, .1, 1.3, .02), -7, -.3, .35), (lute(rng, n, reply + glimpse, when, .6, .3, 1.2, .02), -4, .35, .4),
                        *wide(rng, n, held(chords, sa, 4, 0, end - 6), when, -14, .5), (rings, -17, -.1, .6)], -21, 2.4)


def house_dark():
    """A house nobody has slept in for years. Not a threat: only waiting."""
    rng = np.random.default_rng(7); sa = 146.83
    song = "S:3 /g:3 | m /g:3 S:4 -:3 | n, S /m:4 g:2 -:3 | P:3 m /g:2 S n, S:4 -:4 | g:2 m:2 /P:4 m g /S:6"
    end = 6 + beats_in(song) + 6; when = clock(48, end, 13, .05, .3); n = int((when(end) + 8) * SR)
    drops = tune("P' -:4 g'' -:6 n' S'' -:5 P' -:7 m' g' -:6 P' n' -:6 S'' -:4 P' -:3 G' -:1 P' S''", sa, 2)
    rings = tune("S' -:11 P' -:13 S' -:14 n' -:10 S'", sa, 0)
    return mix(rng, n, [(sarangi(rng, n, song, sa, when, 6, 1, 13), 0, .2, .55), (glass(rng, n, drops, when, .7), -5, -.35, .6),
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
    chords = "|".join(["S, P, S G | D,, S G D | P,, R P S | S, G P S'"] * 6)
    steps = [x for x in arp(rng, chords, "0 - 2 1 3 -", sa, 0, .2) if x[0] < end - 8]
    return mix(rng, n, [(flute(rng, n, song, sa, when, 5, 1, 1.3, 11), 0, .15, .5), (lute(rng, n, echo, when, .5, .05, .9, .02), -6, -.5, .7),
                        (lute(rng, n, steps, when, .6, .1, 1.1), -7, -.15, .3), *wide(rng, n, held(chords, sa, 6, 0, end - 7), when, -15, .5)], -21, 2.0)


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
    return mix(rng, n, [(sarangi(rng, n, song, sa * 2, when, 18, 1, 24), 0, .25, .45), (lute(rng, n, drip, when, .6, .1, .8, .012), -4, -.3, .3),
                        (glass(rng, n, loose, when, .7), -14, .55, .7),
                        (flute(rng, n, "S:6 R:4 /m:8 P:6 /S:8", sa * 2, when, 18 + 48, 1, 1.4, 40), -9, -.5, .6)], -21, 1.9)


def night():
    """The house theme half asleep: a low flute, a bronze bowl, the strings barely touched."""
    rng = np.random.default_rng(19); sa = 220.0
    song = "G P D:4 -:2 | S' D P:4 -:2 | G R /G:2 P /R:4 -:3 | G P D:3 /S':3 -:2 | ^D P G /R:3 -:3 | P, D, S:2 R /G:4 -:2 | R S D, /S:6"
    end = 8 + beats_in(song) + 6; when = clock(54, end, 8, .05, .35); n = int((when(end) + 9) * SR)
    rings = [x for x in tune("S -:7 P -:7 " * 6, sa * 2, 0) if x[0] < end - 3]
    chords = "|".join(["S,, P,, S, G, | D,,, S,, G, D,"] * 9)
    low = [x for x in arp(rng, chords, "0 1 - 2 - 3 - -", sa, 2, .12) if x[0] < end - 6]
    return mix(rng, n, [(flute(rng, n, song, sa, when, 8, 1, 1.4, 8), 0, .15, .5), (bowl(rng, n, rings, when, 1, 1.3), -12, -.25, .5),
                        (lute(rng, n, low, when, .6, 0, 1.4, .02), -5, -.2, .35), *wide(rng, n, held(chords, sa, 8, 2, end - 6), when, -14, .5)], -23, 2.4)


def kitler():
    """Four white paws on a wall. He has seen you. He does not hurry."""
    rng = np.random.default_rng(29); sa = 261.63
    song = ("S. - G. - | P:.5. M:.5. P. -:2 | D. P. M:.5 P:.5 G | -:2 R. - | S. - G. - | P:.5. D:.5. S'. -:2 | D:.5 P:.5 G. R. D,. | S:2 -:2 | "
            "S'. - D. - | P:.5. D:.5. P:.5. M:.5. G - | R. G. P:.5 G:.5 R. | -:4 | G P D:2 | S' D P:2 | G:.5 R:.5 D,. R. G. | S:3 -")
    again = song[song.index("S'. - D."):]                            # he goes on as if he had not stopped to look
    end = 4 + beats_in(song) + 4 + beats_in(again) + 3; second = 4 + beats_in(song) + 4; when = clock(98, end, 16, .04, .4, 5); n = int((when(end) + 5) * SR)
    paws = lute(rng, n, tune(song, sa * 2, 4) + tune(again, sa * 2, second), when, .8, .5, .7, .008, 16)
    walk = "S,. -. P,. -. | S,. -. P,. -. | D,,. -. G,. -. | P,,. -. R,. -. |" * 8
    walk = lute(rng, n, [x for x in tune(walk, sa, 4) if x[0] < end - 4 and not second - 4 <= x[0] < second] + tune("S, S,,", sa, end - 3), when, .5, .15, .7, .01, 16)
    taps = [(b + o, k, s) for b in np.arange(4, end - 6, 4.0) for o, k, s in ((1, "t", .5), (2.5, "t", .35), (3, "K", .3)) if rng.random() < .85]
    pipe = flute(rng, n, "G P D:2 | S' D P:2 | G:.5 R:.5 D,. R. G. | S:3 -", sa * 2, when, second + beats_in(again) - 16, 1, 1, 16)
    bows = sarangi(rng, n, "/S:2 -:44 | /G:2 -:26 /S:2", sa, when, 4 + 14, 1, 16)
    ting = bowl(rng, n, tune("S'' -:15 P'' -:15 S'' -:19 D'' -:15 S''", sa, 4 + 11), when, 1, .5)
    return mix(rng, n, [(paws, -1, .1, .22), (walk, -6, -.3, .2), (madal(rng, n, taps, when, sa), -11, -.1, .18), (pipe, -3, .35, .35), (bows, -9, .4, .4), (ting, -14, .5, .4)], -21, 1.2)


def star(sa_beat, step=1.0, last=6.0):
    """The three notes of the star, at the height they have everywhere: STAR in tools/sound.py."""
    return [(sa_beat + i * step, last if i == 2 else step, hz, "") for i, hz in enumerate(STAR)]


def drums(bars, size, plain, fill, rng, start=0, every=4):
    """One pattern a bar, a fill at the end of every phrase. Patterns: (beat, stroke, strength)."""
    return [(start + b * size + p, k, s * rng.uniform(.85, 1.1)) for b in range(bars) for p, k, s in (fill if b % every == every - 1 else plain) if rng.random() > .05]


def race():
    """Rajan against you: strings that run, a drum that pushes, and a tune that trips over its own feet on purpose."""
    rng = np.random.default_rng(37); sa = 293.66
    a = "S. S. P,. D,. S. R. G:2 | R. G. R. S. D,:2 P,:2 | S. S. P,. D,. S. R. G. P. | /M P G. R. S:2 -:2"
    b = "P. P. G. P. D. P. S':2 | D. S'. D. P. G:2 R:2 | P. P. G. P. D. S'. R'. G'. | R'. S'. D. P. S':2 -:2"
    c = "-:2 M P -:2 M P | D. P. M. P. G:2 -:2 | -:2 R G -:2 R G | P. G. R. D,. S:2 -:2"
    form = [a, a, b, a, c, b, a]; end = 16 + 32 * len(form) + 12; when = clock(268, end, 32, .015, .25, 6); n = int((when(end) + 3) * SR)
    top = [x for i, part in enumerate(form) for x in tune(part, sa * (2 if i in (3, 6) else 1), 16 + 32 * i)] + tune("S'. P. D. P. M. P. S:4", sa, end - 11)
    run = [x for x in arp(rng, "|".join(["S,, P,, S, G,", "D,,, D,, S, G,", "S,, P,, S, P,", "P,,, P,, R, P,"] * 16), "0 2 1 2", sa, 0, .05) if x[0] < end - 11]
    run = [(b0, .5, hz, ".") for b0, _, hz, _ in run]
    push = drums((end - 12) // 8, 8, [(0, "D", .8), (2, "t", .4), (3, "T", .45), (4, "G", .6), (6, "T", .6), (7, "t", .4)],
                 [(0, "D", .8), (1, "T", .4), (2, "T", .5), (3, "G", .6), (4, "T", .5), (5, "K", .4), (6, "T", .7), (7, "T", .55)], rng) + [(end - 11, "D", .8), (end - 5, "D", .9)]
    pipe = flute(rng, n, " | ".join([b, a, c, b, a]), sa * 2, when, 16 + 64, 1, .7, 32)
    slide = sarangi(rng, n, "/G:4 -:4 | -:8 | /D:4 -:4 | -:4 /S:4", sa, when, 16 + 128, 1, 32)
    return mix(rng, n, [(lute(rng, n, top, when, .9, .75, .55, .004, 32), 0, .1, .15), (lute(rng, n, run, when, .55, .5, .4, .004, 32), -8, -.4, .15),
                        (madal(rng, n, push, when, sa), -8, -.1, .14), (pipe, -7, .4, .25), (slide, -9, -.45, .3)], -20, 1.0)


def holi():
    """The festival ground at noon. Two hands on a drum, small cymbals, one flute that cannot stand still."""
    rng = np.random.default_rng(41); sa = 392.0
    a = "S R m:2 P D P:2 | m R m P m R S:2 | D, S R m R:2 S D, | S:4 -:4"
    b = "P D S':2 R' S' D:2 | P D S' D P m P:2 | D S' R' m' ^R':2 S' D | P:4 -:4"
    c = "D S' D P m P m R | m P m R S R D,:2 | P,. D,. S. R. m. R. S. D,. | S:4 -:4"
    form = [a, a, b, a, "", c, b, a]; end = 16 + 32 * len(form) + 8; when = clock(236, end, 32, .02, .3, 6); n = int((when(end) + 4) * SR)
    plain = [(0, "D", .85), (1.5, "t", .35), (2, "T", .55), (3, "t", .4), (4, "G", .7), (5, "T", .45), (6, "K", .45), (7, "t", .35)]
    fill = [(0, "D", .8), (1, "T", .5), (2, "T", .55), (3, "G", .6), (4, "T", .5), (4.5, "t", .4), (5, "T", .6), (6, "D", .7), (7, "T", .6)]
    beats = drums((end - 8) // 8, 8, plain, fill, rng) + [(end - 8, "D", .9), (end - 6, "T", .5), (end - 4, "D", .9)]
    claps = [(b0 + p, "K", s) for b0 in range(16 + 128, 16 + 160, 8) for p, s in ((2, .8), (3, .6), (6, .9))]
    song = [(i, part) for i, part in enumerate(form) if part]
    pipe = sum(flute(rng, n, part, sa, when, 16 + 32 * i, 1, .8, 32) for i, part in song)
    pluck = [x for x in arp(rng, "|".join(["S, P, S R", "m,, D,, m, P,", "S, P, R S", "S, P, S P,"] * 20), "0 - 1 2", sa / 2, 0, .08) if x[0] < end - 8]
    second = lute(rng, n, tune(a, sa / 1, 16 + 96) + tune(b + "|" + a, sa / 2, 16 + 192), when, .7, .5, .6, .006, 32)
    ting = bowl(rng, n, [(b0, 1, 3136 * (1 if b0 % 8 else 1.06), "") for b0 in range(16, end - 8, 4)], when, 1, .16)
    return mix(rng, n, [(pipe, 0, .15, .22), (madal(rng, n, beats, when, sa), -5, -.15, .15), (madal(rng, n, claps, when, sa), -10, .5, .4), (lute(rng, n, pluck, when, .4, .4, .5, .006, 32), -10, -.45, .2),
                        (second, -6, .4, .2), (ting, -19, .3, .2)], -20, 1.1)


def monsoon():
    """It has rained since yesterday and it will rain tomorrow. A low flute under the roof, a bow that only breathes."""
    rng = np.random.default_rng(43); sa = 277.18
    song = ("/R:5 m:1 /R:4 -:3 | m P:3 n:1 /P:4 -:3 | m P n:2 /S':6 -:3 | n P /m:3 R m /R:4 -:3 | S R n,:3 /S:5 -:3 | "
            "P:2 /S':4 R' S' n:2 P:4 -:3 | m P n P /m:3 /R:5 -:3 | R m R S n,:2 /S:6")
    end = 8 + beats_in(song) + 4; when = clock(66, end, 13, .05, .3); n = int((when(end) + 7) * SR)
    chords = "|".join(["S, P, S R", "n,, P, S m", "S, P, n S'", "P,, R, P, R"] * 9)
    drops = [x for x in arp(rng, chords, "0 - 1 - 2 3 - -", sa, 2, .15) if x[0] < end - 5]
    answer = [x for at, t in ((19, "S'' n' P':2"), (33, "R'' S'' n':2"), (60, "P' m' R':2"), (75, "n' P' m':2"), (90, "m' R' S':2")) for x in tune(t, sa, at)]
    swell_ = sarangi(rng, n, "/S:6 -:20 /P,:6 -:20 /m,:6 -:18 /S:6", sa, when, 8 + 9, 1, 26)
    return mix(rng, n, [(flute(rng, n, song, sa, when, 8, 1, 1.5, 13), 0, .1, .5), *wide(rng, n, held(chords, sa, 8, 2, end - 6), when, -14, .5), (swell_, -9, .45, .5), (lute(rng, n, drops, when, .5, .05, 1.2, .02, 13), -7, -.3, .4),
                        (lute(rng, n, answer, when, .4, .2, .8, .02, 13), -9, .5, .6), (bowl(rng, n, tune("S' -:25 P -:25 S' -:27 S'", sa / 2, 0), when, 1, 1.3), -17, 0, .6)], -22, 2.4)


def dashain():
    """The first clear morning after the rain. Kites, golden rice, a sky with no top."""
    rng = np.random.default_rng(47); sa = 329.63
    a = "S R P:4 | D P S':4 | R' S' D:2 P:2 | G:4 -:2 | S R P:4 | D S' G':4 | R' S' D P R':2 | S':5 -"
    b = "G':3 R' S' R' | G':2 P':3 - | G' R' S':2 D S' | R':5 - | P':3 G' R' S' | D:2 S':3 - | P D S' R' G' R' | S':5 -"
    end = 12 + 48 * 4 + 12; when = clock(166, end, 48, .03, .35, 6); n = int((when(end) + 6) * SR)
    chords = "|".join(["S, P, S G", "D,, S, G, D,", "S, P, R P", "P,, R, P, R"] * 9)
    strum = [x for x in arp(rng, chords, "0 1 2 3 2 1", sa, 0, .06) if x[0] < end - 10]
    pipe = flute(rng, n, a, sa, when, 12, 1, 1.0, 48) + flute(rng, n, b + "|" + a, sa, when, 12 + 96, 1, 1.0, 48)
    pluck = lute(rng, n, tune(a, sa, 12 + 48) + tune(a, sa / 1, 12 + 144) + tune("S' D P S:3", sa, end - 9), when, .85, .55, 1)
    bow = sarangi(rng, n, "P,:6 S:6 G,:4 P,:2 G,:6 | P,:6 S:6 R:4 D,:2 S:6 | G:6 R:4 G:2 | S:6 P,:6 | G:6 D,:4 S:2 | P,:6 S:6 | " + a, sa, when, 12 + 48, 1, 48)
    light = [(b0 * 6 + p, k, s) for b0 in range(10, (end - 12) // 6) for p, k, s in ((0, "D", .6), (2, "t", .35), (3, "T", .5), (5, "t", .4)) if rng.random() > .06]
    return mix(rng, n, [(pipe, 0, .15, .4), (lute(rng, n, strum, when, .55, .3, 1), -8, -.35, .25), (pluck, -4, .3, .25), (bow, -6, -.4, .4), *wide(rng, n, held(chords, sa, 6, 0, end - 7), when, -15), (madal(rng, n, light + [(end - 9, "D", .7)], when, sa), -10, -.1, .2),
                        (bowl(rng, n, tune("S' -:47 S' -:47 S' -:47 S' -:47 S'", sa, 12), when, 1, .8), -16, .4, .5)], -20, 1.8)


def high_pass():
    """Air with nothing in it. One flute, one low string. Then somebody small is there, and it is warm."""
    rng = np.random.default_rng(53); sa = 587.33
    thin = "P,:4 -:3 | n, /S:5 -:3 | R S n, P,:4 -:4 | g,:2 R, /P,:5 -:4 | S R /g:4 R S -:4 | n, P, g,:2 /R,:5 -:5"
    warm = "G,:2 P, D,:3 - | S:2 D, P,:3 - | G,:2 R, G,:2 P, | /R,:4 -:2 | G, P, D,:2 S R | S:6"
    turn = 6 + beats_in(thin); end = turn + beats_in(warm) + 9; when = clock(72, end, 14, .05, .3); n = int((when(end) + 7) * SR)
    low = wide(rng, n, tune("S,,:20 g,,:9 P,,,:12 S,,:16", sa, 3), when, -14, .6)
    chords = "|".join(["S,, P,, S, G,", "D,,, S,, G,, D,,", "S,, P,, S, G,", "P,,, R,, P,, R,", "D,,, S,, G,, D,,", "S,, P,, S, G,", "S,, P,, S, G,"])
    glow = wide(rng, n, held(chords, sa, 6, turn, end - 5), when, -11, .5)
    strings = [x for x in arp(rng, chords, "0 1 2 3 2 1", sa, turn, .05) if x[0] < end - 5]
    tune_ = lute(rng, n, tune(warm, sa / 2, turn), when, .5, .3, 1.2, .015)
    return mix(rng, n, [(flute(rng, n, thin + "|" + warm, sa, when, 6, 1, 1.7, 14), 0, .1, .7), *low, *glow, (lute(rng, n, strings, when, .6, .1, 1.2, .015), -6, -.3, .35), (tune_, -8, .3, .35),
                        (bowl(rng, n, star(end - 9, 1.5), when, 1, .8), -10, .2, .7), (bowl(rng, n, tune("S,,,:1", sa, turn), when, 1, 1.2), -13, 0, .6)], -22, 3.0)


def last_lamp():
    """Begins with one lamp in one kitchen. Then a neighbour comes, then the next one, then all of them stand on the roof."""
    rng = np.random.default_rng(59); sa = 196.0
    end = 48 * 3 + 24 + 14; when = clock(124, end, 48, .035, .4, 8); n = int((when(end) + 7) * SR)
    half = "G:2 P D:3 | S' R' S' D:3 | P:2 G R:2 G | S:6"
    soft = [x for x in arp(rng, "|".join([HOME_CHORDS] * 8), "0 2 3 1 3 2", sa) if 18 <= x[0] < end - 12]
    alone = lute(rng, n, tune(HOME_A, sa * 2, 0), when, .8, .45, 1.1)
    bow = sarangi(rng, n, HOME_B, sa, when, 48, 1) + sarangi(rng, n, HOME_A + "|" + half, sa, when, 96, 1)
    pipe = flute(rng, n, HOME_A + "|" + half, sa * 2, when, 96)
    joined = lute(rng, n, tune(HOME_A + "|" + half, sa * 2, 96), when, .9, .6)
    deep = sarangi(rng, n, "S,:12 D,,:6 P,,:6 S,:12 P,,:6 S,:6 | S,:6 D,,:6 P,,:6 S,:12", sa * 1, when, 96, 1, 48)
    steps = [(b0 * 6 + p, k, s * (.55 if b0 < 16 else .75 if b0 < 24 else 1)) for b0 in range(12, 28) for p, k, s in ((0, "D", .85), (2, "t", .4), (3, "T", .6), (4, "t", .35), (5, "G", .5)) if rng.random() > .04]
    rings = bowl(rng, n, tune("S:24 P:24 S:24 S:14", sa * 2, 96), when, 1, 1)
    return mix(rng, n, [(alone, -4, .05, .22), (lute(rng, n, soft, when, .6, .15), -9, -.25, .22), (bow, -2, .35, .3), (pipe, -1, -.35, .35), (joined, -5, .1, .2), (deep, -9, .4, .4), *wide(rng, n, held("|".join([HOME_CHORDS] * 5), sa, 6, 48, end - 12), when, -14),
                        (madal(rng, n, steps + [(end - 14, "D", .8)], when, sa), -6, -.1, .2), (rings, -12, .1, .5), (bowl(rng, n, star(end - 12, 1.5), when, 1, .9), -9, .25, .6)], -19.5, 1.8)


def he_comes():
    """Four white paws on the middle of the road. One note; then one more; at the door the whole village plays, and stops with the last step still open."""
    rng = np.random.default_rng(61); sa = 261.63
    song = ("S. -:3 | S. - G. - | S. - G. - | P:.5. M:.5. P. -:2 | D. P. M:.5 P:.5 G | -:2 R. - | S. - G. - | P:.5. D:.5. S'. -:2 | D:.5 P:.5 G. R. D,. | S:2 -:2 | "
            "S'. - D. - | P:.5. D:.5. P:.5. M:.5. G - | R. G. P:.5 G:.5 R. | G. P. D. S'. | G P D:2 | S' D P:2 | G' R' S':2 | D S' R':4 -:2")
    end = beats_in(song); when = clock(86, end, 16, .02, .3, 6); n = int((when(end) + 5) * SR)
    paws = lute(rng, n, tune(song, sa * 2), when, .8, .5, .7, .006, 16)
    walk = "S,. -. P,. -. | S,. -. P,. -. | D,,. -. G,. -. | P,,. -. R,. -. |" * 4
    walk = lute(rng, n, [x for x in tune(walk, sa, 12) if x[0] < end - 8] + tune("P,, P, R", sa, end - 6), when, .6, .2, .8, .008, 16)
    taps = [(b0 + o, k, s * (.5 if b0 < 36 else 1)) for b0 in np.arange(20, end - 8, 4.0) for o, k, s in (((1, "t", .5), (2.5, "t", .35), (3, "K", .3)) if b0 < 40 else ((0, "D", .7), (1, "t", .5), (2, "T", .55), (2.5, "t", .4), (3, "G", .5)))]
    pipe = flute(rng, n, "S':3 D | P:2 G:2 | R G P R | G P D S' | G P D:2 | S' D P:2 | G' R' S':2 | D S' R':5", sa * 2, when, 40, 1, 1, 16)
    bows = sarangi(rng, n, "S:4 G:4 D,:4 S:4 | D:3 G | P:2 M G | R:4 | P,:4 | S:4 | P,:2 D,:2 | S:4 | G, S R:5", sa, when, 24, 1, 16)
    nearer = np.interp(np.arange(n) / SR, [0, when(44)], [.22, 1])  # he is far away at first
    ting = bowl(rng, n, tune("S' -:15 S' -:15 S' -:15 S' -:15 P", sa, 8), when, 1, .7)
    return mix(rng, n, [(paws * nearer, -3, .1, .22), (walk * nearer, -6, -.3, .2), (madal(rng, n, taps, when, sa), -6, -.1, .18), (pipe, -2, .35, .35), (bows, -5, .4, .4), (ting, -13, .5, .4)], -20.5, 1.6)


def tihar():
    """Evening. On every step in the valley somebody is putting down a small light and shielding it with one hand."""
    rng = np.random.default_rng(67); sa = 220.0
    a = "P:2 D S':3 | D P G:4 | G:2 P D:3 | P G R:4 | S R G:2 P:2 | /S':3 D P:2 | G P G R:3 | S:5 -"
    b = "S':2 R' G':3 | R' S' D:4 | S':2 D P:3 | G P D:4 | R':2 S' D:3 | P D /G:4 | R G P:2 D:2 | S':5 -"
    end = 24 + 48 * 3 + 12; when = clock(116, end, 48, .035, .35); n = int((when(end) + 7) * SR)
    chords = "|".join(["S, P, S G", "S, P, S G", "D,, S, G, D,", "P,, P, R P", "S, P, S G", "D,, S, G, D,", "P,, P, R P", "S, P, S G"] * 4)
    soft = [x for x in arp(rng, chords, "0 1 2 3 2 1", sa, 0, .05) if x[0] < end - 9]
    bells = [(b0 * 6 + p, 1, sa * k, "") for b0 in range((end - 9) // 6) for p, k in (((0, 8), (2, 6), (4, 5)) if b0 % 2 else ((0, 6), (3, 8))) if rng.random() > .12]
    pipe = flute(rng, n, a, sa * 2, when, 24) + flute(rng, n, a, sa * 2, when, 24 + 96)
    bow = sarangi(rng, n, b, sa, when, 24 + 48, 1) + sarangi(rng, n, "S:12 | D,:6 P,:6 | S:12 | P,:6 S:6", sa, when, 24 + 96, .5, 48)
    second = lute(rng, n, tune(a, sa, 24 + 96) + tune("P D S:6", sa * 2, end - 9), when, .6, .4)
    feet = [(b0 * 6 + p, k, s) for b0 in range(12, (end - 12) // 6) for p, k, s in ((0, "G", .4), (3, "t", .45), (5, "t", .3))]
    return mix(rng, n, [(pipe, 0, -.15, .4), (bow, -2, .35, .35), (lute(rng, n, soft, when, .6, .15), -7, -.3, .25), *wide(rng, n, held(chords, sa, 6, 0, end - 7), when, -14), (bowl(rng, n, bells, when, 1, .28), -14, .3, .5), (second, -7, .2, .25), (madal(rng, n, feet, when, sa), -13, -.1, .2),
                        (bowl(rng, n, tune("S -:47 S -:47 S -:47 S", sa, 0), when, 1, 1.2), -14, 0, .6)], -21, 2.0)


def the_end():
    """One hundred and eight lamps, seen from the roof. The first line of the house, and then the star."""
    rng = np.random.default_rng(71); sa = 293.66
    end = 24 + 9; when = clock(53, end, 24, .04, .3, 7); n = int((when(end) + 7) * SR)
    line_ = "G:2 P D:3 | S':2 D P:3 | G:2 R S:2 R | S:5 -"
    chords = "S,, P,, S, G, | D,,, S,, G,, D,, | S,, P,, R, G, | S,, P,, S, G, | S,, P,, S, R,"
    soft = [x for x in arp(rng, chords, "0 1 2 3 2 1", sa, 0, 0) if x[0] < end - 6]
    return mix(rng, n, [(flute(rng, n, line_, sa, when, 0, 1, 1.4), -1, -.15, .55), (lute(rng, n, tune(line_, sa, 0), when, .6, .3, 1.2, .015), -5, .15, .3), (lute(rng, n, soft, when, .55, .1, 1.3, .015), -7, -.3, .35),
                        *wide(rng, n, held(chords, sa, 6), when, -13, .5), (bowl(rng, n, star(24, 1.5), when, 1, 1.2), -4, .1, .7), (bowl(rng, n, tune("S,", sa, 24), when, 1, 1.2), -10, 0, .6)], -22, 2.8)


PIECES = [arrival, house_dark, home, village, market, forest, rain, night, kitler,
          race, holi, monsoon, dashain, high_pass, last_lamp, he_comes, tihar, the_end]

if __name__ == "__main__":
    NOTES = Path(sys.argv[1]) / "dl/music"
    for piece in PIECES:
        if len(sys.argv) < 3 or piece.__name__ in sys.argv[2:]:
            sound = piece()
            save(AUDIO / "music" / f"{piece.__name__}.ogg", sound, 0.8)
            print(f"{piece.__name__:12s} {len(sound) / SR:6.1f} s  {loudness(sound):6.1f} LUFS  peak {20 * np.log10(np.abs(sound).max()):5.1f} dB")
