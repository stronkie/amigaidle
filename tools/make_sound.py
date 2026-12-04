#!/usr/bin/env python3
"""make_sound.py - music and sound effects for Stronkie Station Tycoon (from Dev Tycoon / Rescue Tycoon).

Writes src/music.s: instrument samples (chip RAM), the instrument table,
patterns and songs for player.s, and the sound effects with SfxTable.
Also writes build/audio/*.wav previews (a rough Paula mix) to listen to.

Instruments are built so they loop seamlessly: every steady partial is an
exact multiple of the loop length.  The Rhodes plays whole rootless chord
voicings from one sample (maj9, m9, 13, m7b5) so one channel comps chords.

Channels: 0 bass, 1 melody, 2 Rhodes (a voice may borrow it), 3 drums
(a sound effect may borrow it).
"""
import math, os, random, struct, sys, wave
import numpy as np
from scipy import signal

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ENH = '--enhanced' in sys.argv      # the Enhanced edition: longer, richer samples
OUT = os.path.join(ROOT, 'src', 'music_e.s' if ENH else 'music.s')
WAVDIR = os.path.join(ROOT, 'build', 'audio_e' if ENH else 'audio')
os.makedirs(WAVDIR, exist_ok=True)
CLOCK = 3546895
PT = [0, 856, 808, 762, 720, 678, 640, 604, 570, 538, 508, 480, 453, 428, 404, 381, 360, 339, 320, 302, 285,
      269, 254, 240, 226, 214, 202, 190, 180, 170, 160, 151, 143, 135, 127, 120, 113]
rng = np.random.default_rng(1985)


def to8(x, peak=110):
    m = np.max(np.abs(x)) or 1
    return np.clip(np.round(x / m * peak), -127, 127).astype(np.int8)


def fade_in(x, n):
    x = x.copy()
    n = min(n, len(x))
    x[:n] *= np.linspace(0, 1, n)
    return x


# ---------------------------------------------------------------- melodic
def tone_loop(L, partials, attack_len, transient=None):
    """partials: list of (ratio to the L-sample root, amp) - ratio * (cycles) must be
    integer over the loop.  Returns (data, loopstart, looplen)."""
    total = attack_len + L
    t = np.arange(total)
    x = np.zeros(total)
    for r, a in partials:
        x += a * np.sin(2 * np.pi * r * t / L)
    if transient is not None:
        x[:attack_len] += transient(t[:attack_len])
    return x, attack_len, L


def bass_sample():
    L = 128
    parts = [(1, 1.0), (2, 0.55), (3, 0.32), (4, 0.16), (5, 0.08), (6, 0.04)]
    A = L * (22 if ENH else 10)
    def tr(t):
        if ENH:     # upright bass: a finger pluck that rings, bright, then mellow
            env = np.exp(-t / 260.0)
            x = env * (0.9 * np.sin(2 * np.pi * 2 * t / L) + 0.7 * np.sin(2 * np.pi * 3 * t / L)
                       + 0.45 * np.sin(2 * np.pi * 5 * t / L) + 0.3 * np.sin(2 * np.pi * 7 * t / L)
                       + 0.18 * np.sin(2 * np.pi * 9 * t / L))
            x += np.exp(-t / 1400.0) * 0.35 * np.sin(2 * np.pi * 4 * t / L)
            noise = rng.normal(0, 1, len(t)) * np.exp(-t / 40.0) * 0.45
            b, a = signal.butter(2, 0.3)
            return x + signal.lfilter(b, a, noise)
        env = np.exp(-t / 90.0)
        thump = env * (0.9 * np.sin(2 * np.pi * 2 * t / L) + 0.6 * np.sin(2 * np.pi * 3 * t / L)
                       + 0.4 * np.sin(2 * np.pi * 7 * t / L))
        noise = rng.normal(0, 1, len(t)) * np.exp(-t / 25.0) * 0.35
        b, a = signal.butter(2, 0.25)
        return thump + signal.lfilter(b, a, noise)
    x, ls, ll = tone_loop(L, parts, A, tr)
    return to8(fade_in(x, 6), 112), ls, ll


def chord_sample(ratios, k):
    """Rhodes chord: root cycle 64 samples, loop = k root cycles"""
    L = 64
    loop = L * k
    A = loop * max(1, int(math.ceil((3200 if ENH else 1800) / loop)))
    total = A + loop
    t = np.arange(total)
    x = np.zeros(total)
    for i, r in enumerate(ratios):
        ph = rng.uniform(0, 2 * np.pi)
        x += np.sin(2 * np.pi * r * t / L + ph)
        x += 0.18 * np.sin(2 * np.pi * 2 * r * t / L + ph)
        # tine bark + bell, only in the attack
        env = np.exp(-t / (520.0 if ENH else 260.0))
        env[A:] = 0
        x += env * (0.55 * np.sin(2 * np.pi * 3 * r * t / L) + 0.35 * np.sin(2 * np.pi * 7.03 * r * t / L))
        if ENH:     # the warm Rhodes swell: the body comes up after the bark
            body = (1 - np.exp(-t / 900.0)) * 0.25
            body[A:] = 0.25
            x += body * np.sin(2 * np.pi * r * t / L + ph)
    return to8(fade_in(x, 8), 108), A, loop


def vibes_sample():
    L = 32
    A = L * (170 if ENH else 60)
    t = np.arange(A + L)
    x = np.sin(2 * np.pi * t / L) + 0.08 * np.sin(2 * np.pi * 3 * t / L)
    if ENH:         # the motor of the vibraphone: a slow tremolo, a long ring
        fs_note = CLOCK / PT[19]
        trem = 1 - 0.35 * (0.5 - 0.5 * np.cos(2 * np.pi * 5.5 * t / fs_note))
        ring = np.exp(-t / 5200.0) * 0.8 + 0.2
        ring[A:] = ring[A - 1]
        trem[A:] = 1
        x = x * trem * ring
    env = np.exp(-t / 300.0)
    env[A:] = 0
    x += env * (0.7 * np.sin(2 * np.pi * 4 * t / L) + 0.3 * np.sin(2 * np.pi * 10 * t / L))
    x[:40] += rng.normal(0, 1, 40) * np.linspace(0.5, 0, 40)
    return to8(fade_in(x, 4), 108), A, L


def trumpet_sample():
    """muted trumpet: nasal, bright"""
    L = 32
    amps = [1.0, 0.9, 0.95, 0.8, 0.6, 0.45, 0.3, 0.2, 0.12, 0.08, 0.05]
    A = L * (64 if ENH else 24)
    t = np.arange(A + L)
    x = np.zeros(len(t))
    for h, a in enumerate(amps, 1):
        x += a * np.sin(2 * np.pi * h * t / L + h * 0.7)
    # breathy start with the upper harmonics coming in a moment later
    env = np.minimum(1, t / 300.0)
    bright = np.zeros(len(t))
    for h in range(4, 12):
        bright += amps[h - 1] * np.sin(2 * np.pi * h * t / L + h * 0.7)
    x = x - bright * (1 - env)
    x[:120] += rng.normal(0, 1, 120) * np.linspace(0.3, 0, 120)
    if ENH:         # breath in the tone, fading as the note settles
        air = rng.normal(0, 1, len(t))
        b, a = signal.butter(2, [0.15, 0.5], 'band')
        air = signal.lfilter(b, a, air) * np.exp(-t / 900.0) * 0.18
        air[A:] = 0
        x = x + air
    return to8(fade_in(x, 30), 100), A, L


# ------------------------------------------------------------------ drums
def drum_rate(idx):
    return CLOCK / PT[idx]


def ride(fs, dur=0.42, ping=True):
    n = int(fs * dur)
    t = np.arange(n) / fs
    x = np.zeros(n)
    for f in (3150, 4270, 5340, 6880, 7930):
        x += signal.square(2 * np.pi * f * t + rng.uniform(0, 6))
    x = x / 5
    nz = rng.normal(0, 1, n)
    b, a = signal.butter(2, [3000 / (fs / 2), 7600 / (fs / 2)], 'band')
    x = 0.6 * x + 0.8 * signal.lfilter(b, a, nz)
    x *= np.exp(-t / 0.13) * 0.85 + 0.15 * np.exp(-t / 0.5)
    if ping:
        x += 0.5 * np.sin(2 * np.pi * 2950 * t) * np.exp(-t / 0.09)
    x[:30] *= np.linspace(0.3, 1, 30)
    return x


def chick(fs, dur=0.06):
    n = int(fs * dur)
    t = np.arange(n) / fs
    nz = rng.normal(0, 1, n)
    b, a = signal.butter(2, 5500 / (fs / 2), 'high')
    return signal.lfilter(b, a, nz) * np.exp(-t / 0.012) * 1.2


def brush(fs, dur=0.2):
    n = int(fs * dur)
    t = np.arange(n) / fs
    nz = rng.normal(0, 1, n)
    b, a = signal.butter(2, [900 / (fs / 2), 6000 / (fs / 2)], 'band')
    x = signal.lfilter(b, a, nz) * (np.exp(-t / 0.05) * 1.1 + 0.25 * np.exp(-t / 0.15))
    x += 0.4 * np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.04)
    return x


def snare(fs, dur=0.22):
    n = int(fs * dur)
    t = np.arange(n) / fs
    nz = rng.normal(0, 1, n)
    b, a = signal.butter(2, [1200 / (fs / 2), 7000 / (fs / 2)], 'band')
    x = signal.lfilter(b, a, nz) * np.exp(-t / 0.07) * 1.3
    x += 0.8 * np.sin(2 * np.pi * (200 - 30 * t) * t) * np.exp(-t / 0.05)
    return x


def kick(fs, dur=0.28):
    n = int(fs * dur)
    t = np.arange(n) / fs
    f = 52 + 70 * np.exp(-t / 0.03)
    ph = 2 * np.pi * np.cumsum(f) / fs
    x = np.sin(ph) * np.exp(-t / 0.11)
    x[:int(fs * 0.004)] += rng.normal(0, 0.5, int(fs * 0.004))
    return x


def rim(fs, dur=0.05):
    n = int(fs * dur)
    t = np.arange(n) / fs
    x = np.sin(2 * np.pi * 1700 * t) * np.exp(-t / 0.008) + 0.6 * np.sin(2 * np.pi * 820 * t) * np.exp(-t / 0.01)
    x += rng.normal(0, 0.3, n) * np.exp(-t / 0.004)
    return x


def room(x, fs, dur=0.1, amt=0.2):
    """a small room after the hit (Enhanced only)"""
    if not ENH:
        return x
    n = int(fs * dur)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / (fs * dur / 5))
    b, a = signal.butter(2, 0.35)
    ir = signal.lfilter(b, a, ir)
    y = np.convolve(x, ir)[:len(x) + n] * amt / np.sqrt(n / 50)
    y[:len(x)] += x
    return y


def mix(*xs):
    n = max(len(x) for x in xs)
    out = np.zeros(n)
    for x in xs:
        out[:len(x)] += x
    return out


def even(x):
    if len(x) & 1:
        x = np.append(x, 0)
    return x


# ================================================================ samples
SAMPLES = []          # (label, int8 data)
INSTS = [None]        # (label, loopstart, looplen, vol, decay, floor, vib)


def add_sample(label, data):
    data = even(np.asarray(data, dtype=np.int8))
    SAMPLES.append((label, data))
    return len(data)


def add_inst(label, data, ls, ll, vol, decay, floor, vib=0):
    add_sample(label, data)
    INSTS.append((label, ls, ll, vol, decay, floor, vib))
    return len(INSTS) - 1


def add_drum(label, x, vol, peak=118):
    d = to8(even(x), peak)
    add_sample(label, d)
    INSTS.append((label, None, None, vol, 0, vol, 0))
    return len(INSTS) - 1


d, ls, ll = bass_sample()
I_BASS = add_inst('smp_bass', d, ls, ll, 62, 1, 26)
CHORDS = {'^': ([1.25, 1.5, 1.875, 2.25], 8), 'm': ([1.2, 1.5, 1.8, 2.25], 20),
          '7': ([1.25, 1.75, 2.25, 10 / 3], 12), 'h': ([1.2, 1.4, 1.8, 2.0], 5)}
I_CHORD = {}
for q, lab in (('^', 'maj9'), ('m', 'm9'), ('7', 'dom13'), ('h', 'm7b5')):
    d, ls, ll = chord_sample(*CHORDS[q])
    I_CHORD[q] = add_inst('smp_' + lab, d, ls, ll, 40, 1, 14)
d, ls, ll = vibes_sample()
I_VIBES = add_inst('smp_vibes', d, ls, ll, 50, 1, 6)
d, ls, ll = trumpet_sample()
I_TRUMPET = add_inst('smp_trumpet', d, ls, ll, 42, 0, 38, vib=2)
FS_HI = drum_rate(25)       # cymbals played at note 25
FS_LO = drum_rate(13)       # kick at note 13
DR_HI, DR_LO = 25, 13
DL = 1.1 if ENH else 1.0     # Enhanced: the cymbals ring longer
I_RIDE = add_drum('smp_ride', room(ride(FS_HI, 0.42 * DL), FS_HI), 30)
I_RIDEC = add_drum('smp_ridechick', room(mix(ride(FS_HI, 0.38 * DL), chick(FS_HI)), FS_HI), 32)
I_BRUSH = add_drum('smp_brush', room(brush(FS_HI, 0.2 * DL), FS_HI), 34)
I_SNARE = add_drum('smp_snare', room(snare(FS_HI, 0.22 * DL), FS_HI), 40)
I_KICKR = add_drum('smp_kickride', room(mix(kick(FS_HI, 0.3 * DL), ride(FS_HI, 0.35 * DL) * 0.6), FS_HI), 44)
I_RIM = add_drum('smp_rim', room(rim(FS_HI), FS_HI, 0.15), 30)
I_HAT = add_drum('smp_hat', chick(FS_HI, 0.05) * 0.8, 22)
I_KICKH = add_drum('smp_kickhat', room(mix(kick(FS_HI, 0.25 * DL), chick(FS_HI, 0.05) * 0.5), FS_HI, 0.15), 44)


# ---- V0.4: an instrument per city
def accordion_sample():
    """Paris: a musette accordion - two reeds a little apart (the wobble)"""
    L, k = 32, 48
    amps = [1.0, 0.7, 0.55, 0.45, 0.35, 0.3, 0.22, 0.15, 0.1, 0.06]
    loop = L * k
    A = loop
    t = np.arange(A + loop)
    x = np.zeros(len(t))
    for h, a in enumerate(amps, 1):
        x += a * np.sin(2 * np.pi * h * t / L + h)
        x += 0.8 * a * np.sin(2 * np.pi * h * (k + 1) / k * t / L + 2 * h)     # the second reed
    x *= np.minimum(1, t / 200.0)
    return to8(x, 100), A, loop


def saw_sample(L=32, k=24, n=14, bright=1.0):
    """Berlin: a detuned saw synth"""
    loop = L * k
    A = loop
    t = np.arange(A + loop)
    x = np.zeros(len(t))
    for h in range(1, n + 1):
        a = (1.0 / h) * (bright ** (h - 1))
        x += a * np.sin(2 * np.pi * h * t / L)
        x += 0.7 * a * np.sin(2 * np.pi * h * (k + 1) / k * t / L + h * 0.5)
    return to8(fade_in(x, 6), 104), A, loop


def mandolin_sample():
    """Rome: a plucked mandolin (two strings), bright and short"""
    L = 32
    A = L * 70
    t = np.arange(A + L)
    x = np.zeros(len(t))
    for h in range(1, 12):
        dec = np.exp(-t * h / 900.0)
        x += (1.0 / h ** 0.8) * dec * (np.sin(2 * np.pi * h * t / L) + 0.8 * np.sin(2 * np.pi * h * 1.004 * t / L + h))
    x[:30] += rng.normal(0, 1, 30) * np.linspace(0.8, 0, 30)
    x[A:] = x[A - L:A] * 0 + np.sin(2 * np.pi * t[A:] / L) * 0.05
    return to8(x, 110), A, L


def square_sample():
    """London: a round square lead (pop)"""
    L = 32
    A = L * 8
    t = np.arange(A + L)
    x = np.zeros(len(t))
    for h in (1, 3, 5, 7, 9, 11):
        x += (1.0 / h) * 0.9 ** h * np.sin(2 * np.pi * h * t / L)
    x += 0.25 * np.sin(2 * np.pi * 2 * t / L)
    return to8(fade_in(x, 8), 100), A, L


def brass_sample():
    """Tokyo: city pop synth brass"""
    L, k = 32, 16
    loop = L * k
    A = loop * 2
    t = np.arange(A + loop)
    x = np.zeros(len(t))
    for h in range(1, 10):
        a = 0.85 ** h
        x += a * np.sin(2 * np.pi * h * t / L)
        x += 0.6 * a * np.sin(2 * np.pi * h * (k + 1) / k * t / L + h)
    swell = np.minimum(1, t / 600.0)
    x *= 0.4 + 0.6 * swell
    return to8(x, 100), A, loop


d, ls, ll = accordion_sample()
I_ACCORDION = add_inst('smp_accordion', d, ls, ll, 46, 0, 40, vib=1)
d, ls, ll = saw_sample()
I_SAW = add_inst('smp_saw', d, ls, ll, 40, 1, 24, vib=0)
d, ls, ll = saw_sample(L=128, k=4, n=10, bright=0.8)
I_SAWBASS = add_inst('smp_sawbass', d, ls, ll, 52, 2, 20)
d, ls, ll = mandolin_sample()
I_MANDOLIN = add_inst('smp_mandolin', d, ls, ll, 48, 3, 4)
d, ls, ll = square_sample()
I_SQUARE = add_inst('smp_square', d, ls, ll, 38, 0, 34, vib=1)
d, ls, ll = brass_sample()
I_BRASS = add_inst('smp_brass', d, ls, ll, 42, 0, 38, vib=1)
LEADS = {'vibes': None, 'trumpet': None, 'accordion': I_ACCORDION, 'saw': I_SAW, 'mandolin': I_MANDOLIN,
         'square': I_SQUARE, 'brass': I_BRASS}
SUSTAIN = ('trumpet', 'accordion', 'saw', 'square', 'brass')

# ============================================================ composition
NOTE = {'C': 0, 'Db': 1, 'C#': 1, 'D': 2, 'Eb': 3, 'D#': 3, 'E': 4, 'F': 5, 'Gb': 6, 'F#': 6, 'G': 7,
        'Ab': 8, 'G#': 8, 'A': 9, 'Bb': 10, 'A#': 10, 'B': 11}
TONES = {'^': [0, 4, 7, 11, 14], 'm': [0, 3, 7, 10, 14], '7': [0, 4, 7, 10, 14], 'h': [0, 3, 6, 10]}
SCALES = {'^': [0, 2, 4, 5, 7, 9, 11], 'm': [0, 2, 3, 5, 7, 9, 10], '7': [0, 2, 4, 5, 7, 9, 10],
          'h': [0, 1, 3, 5, 6, 8, 10]}


def parse_chord(s):
    for q in ('^', 'm', '7', 'h'):
        if s.endswith(q):
            return NOTE[s[:-1]], q
    raise ValueError(s)


def parse_prog(text):
    bars = []
    for b in text.split('|'):
        b = b.strip()
        if b:
            bars.append([parse_chord(c) for c in b.split()])
    return bars


def chord_at(bars, bar, beat):
    ch = bars[bar % len(bars)]
    if len(ch) == 1:
        return ch[0]
    return ch[0] if beat < 2 else ch[1]


def nearest(pc, ref, lo, hi):
    best = None
    for o in range(0, 10):
        m = pc + 12 * o
        if lo <= m <= hi and (best is None or abs(m - ref) < abs(best - ref)):
            best = m
    return best


class Song:
    def __init__(self, name, prog, style, lead, speed, swing, reps_melody=None, seed=0, stop=False,
                 key=None):
        self.name, self.style, self.lead, self.speed, self.swing = name, style, lead, speed, swing
        self.bars = parse_prog(prog)
        self.seed = seed
        self.stop = stop
        n = len(self.bars)
        assert n % 8 == 0, (name, n)
        self.rows = [[[0, 0] for _ in range(4)] for _ in range(n * 8)]
        self.rnd = random.Random(seed)

    def put(self, row, ch, note, inst):
        if 0 <= row < len(self.rows):
            self.rows[row][ch] = [note, inst]

    # ---------------- bass
    def pool(self, root, q, lo, hi, scale=True):
        pcs = set((root + t) % 12 for t in TONES[q])
        if scale:
            pcs |= set((root + t) % 12 for t in SCALES[q])
        return [m for m in range(lo, hi + 1) if m % 12 in pcs]

    def walk(self, n0, root, q, a, length):
        """notes for one chord: n0 (root) ... approach note a (to the next chord)"""
        r = self.rnd
        if length == 2:
            return [n0, a]
        ct = set((root + t) % 12 for t in TONES[q][:4])
        cand = self.pool(root, q, 28, 50)
        best, bs = None, 1e9
        for n1 in cand:
            for n2 in cand:
                sc = 0
                for x, y in ((n0, n1), (n1, n2), (n2, a)):
                    d = abs(y - x)
                    if d == 0:
                        sc += 8
                    elif d > 7:
                        sc += (d - 7) * 2
                    elif d > 4:
                        sc += 1
                sc += 0 if n2 % 12 in ct else 2.5
                sc += 0 if n1 % 12 in ct else 1
                d1, d2, d3 = n1 - n0, n2 - n1, a - n2
                if (d1 > 0) == (d2 > 0) == (d3 > 0):
                    sc -= 1.5                     # a smooth line in one direction
                sc += r.random() * 2
                if sc < bs:
                    bs, best = sc, (n1, n2)
        return [n0, best[0], best[1], a]

    def bass(self):
        r = self.rnd
        prev = 36
        nb = len(self.bars)
        for bar in range(nb):
            if self.style == 'bossa':
                root, q = chord_at(self.bars, bar, 0)
                rt = nearest(root, prev, 31, 45)
                fifth = rt + 7 if rt + 7 <= 50 else rt - 5
                for row, m in ((0, rt), (3, fifth), (4, fifth), (7, rt)):
                    self.put(bar * 8 + row, 0, m - 23, I_BASS)
                prev = rt
                continue
            if self.style in ('manouche', 'pop', 'electro', 'tarantella', 'citypop'):
                root, q = chord_at(self.bars, bar, 0)
                rt = nearest(root, prev, 31, 45)
                fifth = rt + 7 if rt + 7 <= 50 else rt - 5
                inst = I_SAWBASS if self.style == 'electro' else I_BASS
                pat = {'manouche': ((0, rt), (4, fifth)),
                       'pop': ((0, rt), (2, rt), (4, rt), (5, rt), (6, fifth)),
                       'electro': tuple((r_, rt if r_ % 2 == 0 else rt + 12) for r_ in range(8)),
                       'tarantella': ((0, rt), (3, fifth), (4, rt), (7, fifth)),
                       'citypop': ((0, rt), (2, rt + 12), (3, rt), (5, fifth), (6, rt + 12), (7, rt))}[self.style]
                for row, m in pat:
                    if row >= 4 and self.style in ('pop', 'citypop', 'tarantella'):
                        r2, q2 = chord_at(self.bars, bar, 2)
                        if r2 != root:
                            m = nearest(r2, m, 31, 50)
                    m = max(28, min(57, m))
                    self.put(bar * 8 + row, 0, m - 23, inst)
                prev = rt
                continue
            ch = self.bars[bar % nb]
            segs = [(0, 4, ch[0])] if len(ch) == 1 else [(0, 2, ch[0]), (2, 2, ch[1])]
            for si, (beat, length, (root, q)) in enumerate(segs):
                nroot = segs[si + 1][2][0] if si + 1 < len(segs) else chord_at(self.bars, bar + 1, 0)[0]
                n0 = nearest(root, prev, 28, 46)
                if abs(n0 - prev) > 7:
                    alt = n0 - 12 if n0 > prev else n0 + 12
                    if 28 <= alt <= 46:
                        n0 = alt
                t = nearest(nroot, n0, 28, 48)
                if self.style == 'ballad':
                    if length == 4:
                        f = n0 + 7 if n0 + 7 <= 48 else n0 - 5
                        notes = [(beat, n0), (beat + 2, f)]
                    else:
                        notes = [(beat, n0)]
                else:
                    opts = [t + d for d in (-1, 1, 1, -1, 2, -2) if t + d != n0 and 28 <= t + d <= 50]
                    a = r.choice(opts) if opts else t
                    ns = self.walk(n0, root, q, a, length)
                    notes = list(zip(range(beat, beat + length), ns))
                for bt, m in notes:
                    m = max(28, min(50, m))
                    self.put(bar * 8 + bt * 2, 0, m - 23, I_BASS)
                    prev = m

    # ---------------- Rhodes
    def comp(self):
        r = self.rnd
        STY = {'manouche': [[2, 6]], 'pop': [[0, 3, 6], [0, 3, 6]], 'electro': [[0], [0, 6]],
               'tarantella': [[2, 6]], 'citypop': [[1, 3, 6], [0, 3, 5]]}
        if self.style in STY:
            nb = len(self.bars)
            for bar in range(nb):
                pat = STY[self.style][bar % len(STY[self.style])]
                for row in pat:
                    root, q = chord_at(self.bars, bar, row // 2)
                    m = nearest(root, 54, 48, 59)
                    self.put(bar * 8 + row, 2, m - 35, I_CHORD[q])
                    if self.style in ('manouche', 'tarantella') and row + 1 < 8:
                        self.put(bar * 8 + row + 1, 2, 255, 0)      # a short chop
            return
        if self.style == 'ballad':
            pats = [[0], [0, 4], [0, 5]]
        elif self.style == 'bossa':
            pats = [[0, 3, 6], [1, 4, 6]]
        else:
            pats = [[0, 3], [3, 6], [1, 4], [0, 5], [2, 7], [0, 3, 7]]
        nb = len(self.bars)
        for bar in range(nb):
            pat = pats[bar % 2] if self.style == 'bossa' else r.choice(pats)
            for row in pat:
                beat = row // 2
                if row == 7 and r.random() < 0.7:     # push the next bar's chord
                    root, q = chord_at(self.bars, bar + 1, 0)
                else:
                    root, q = chord_at(self.bars, bar, beat)
                m = nearest(root, 54, 48, 59)
                self.put(bar * 8 + row, 2, m - 35, I_CHORD[q])

    # ---------------- drums
    def drums(self):
        r = self.rnd
        nb = len(self.bars)
        for bar in range(nb):
            base = bar * 8
            last = bar % 8 == 7
            DR = {'manouche': {0: I_HAT, 2: I_BRUSH, 4: I_HAT, 6: I_BRUSH},
                  'pop': {0: I_KICKH, 1: I_HAT, 2: I_SNARE, 3: I_HAT, 4: I_KICKH, 5: I_KICKH, 6: I_SNARE, 7: I_HAT},
                  'electro': {0: I_KICKH, 1: I_HAT, 2: I_SNARE, 3: I_KICKH, 4: I_KICKH, 5: I_HAT, 6: I_SNARE, 7: I_HAT},
                  'tarantella': {0: I_KICKH, 1: I_HAT, 2: I_RIM, 3: I_HAT, 4: I_KICKH, 5: I_HAT, 6: I_RIM, 7: I_HAT},
                  'citypop': {0: I_KICKH, 1: I_HAT, 2: I_SNARE, 3: I_HAT, 4: I_HAT, 5: I_KICKH, 6: I_SNARE, 7: I_HAT}}
            if self.style in DR:
                seq = dict(DR[self.style])
                if last and self.style != 'manouche':
                    seq.update({5: I_SNARE, 6: I_SNARE, 7: I_SNARE})
                for row, ins in seq.items():
                    self.put(base + row, 3, DR_HI, ins)
                continue
            if self.style == 'bossa':
                rims = [0, 3, 6] if bar % 2 == 0 else [2, 5]
                for row in range(8):
                    if row in (0, 4):
                        self.put(base + row, 3, DR_HI, I_KICKH)
                    elif row in rims:
                        self.put(base + row, 3, DR_HI, I_RIM)
                    else:
                        self.put(base + row, 3, DR_HI, I_HAT)
                continue
            if self.style == 'ballad':
                self.put(base + 0, 3, DR_HI, I_BRUSH)
                self.put(base + 2, 3, DR_HI, I_RIDEC)
                self.put(base + 4, 3, DR_HI, I_BRUSH)
                self.put(base + 6, 3, DR_HI, I_RIDEC)
                if r.random() < 0.4:
                    self.put(base + 7, 3, DR_HI, I_RIDE)
                continue
            seq = {0: I_RIDE, 2: I_RIDEC, 3: I_RIDE, 4: I_RIDE, 6: I_RIDEC, 7: I_RIDE}
            if bar % 4 == 0:
                seq[0] = I_KICKR
            for row in (3, 5, 7):
                if r.random() < (0.22 if self.style == 'swing' else 0.32):
                    seq[row] = I_BRUSH if self.style == 'swing' else I_SNARE
            if last:
                seq.update({4: I_SNARE, 5: I_SNARE, 6: I_KICKR, 7: I_SNARE})
            for row, ins in seq.items():
                self.put(base + row, 3, DR_HI, ins)

    # ---------------- melody
    CELLS = [
        [(0, 2), (2, 1), (3, 3), (6, 2), (8, 6)],
        [(1, 1), (2, 1), (3, 1), (4, 2), (6, 2), (8, 4)],
        [(0, 3), (3, 1), (4, 2), (6, 1), (7, 5)],
        [(2, 1), (3, 1), (4, 1), (5, 1), (6, 2), (8, 2), (10, 4)],
        [(0, 1), (1, 1), (2, 2), (4, 4), (11, 1), (12, 4)],
        [(0, 4), (4, 2), (6, 2), (8, 8)],
    ]
    BALLAD_CELLS = [
        [(0, 4), (4, 2), (6, 2), (8, 8)],
        [(0, 6), (6, 2), (8, 6)],
        [(2, 2), (4, 4), (8, 8)],
    ]

    def melody(self, form):
        """form: string of section letters, one per 8 bars, e.g. 'AABA'.
        The same letter gets the same melody (on its own chords)."""
        r = self.rnd
        lead = I_TRUMPET if self.lead == 'trumpet' else (LEADS.get(self.lead) or I_VIBES)
        cells = self.BALLAD_CELLS if self.style == 'ballad' else self.CELLS
        sections = {}
        prev = 70
        for si, letter in enumerate(form):
            if letter not in sections:
                # a motif per section: four 2-bar phrases, 1 and 3 share a rhythm
                c1, c2 = r.sample(cells, 2)
                contour = [r.choice([1, 1, -1, 2, -2, 1, -1]) for _ in range(16)]
                sections[letter] = (c1, c2, contour, r.randint(0, 1000))
            c1, c2, contour, sd = sections[letter]
            rr = random.Random(sd)
            for ph in range(4):
                cell = c1 if ph in (0, 2) else c2
                if ph == 3:
                    cell = [(0, 2), (2, 2), (4, 12)] if self.style != 'fast' else [(0, 1), (1, 1), (2, 2), (4, 4)]
                bar0 = si * 8 + ph * 2
                notes = []
                direction = rr.choice([1, -1])
                for ni, (pos, dur) in enumerate(cell):
                    row = bar0 * 8 + pos
                    bar = row // 8
                    beat = (row % 8) // 2
                    root, q = chord_at(self.bars, bar, beat)
                    strong = (row % 2 == 0)
                    lastnote = ni == len(cell) - 1
                    ct = set((root + t) % 12 for t in TONES[q][1:])
                    cand = self.pool(root, q, 62, 79)
                    if ni > 0 and contour[(ph * 4 + ni) % 16] < 0 and rr.random() < 0.35:
                        direction = -direction
                    best, bs = None, 1e9
                    for m in cand:
                        d = m - prev
                        sc = 0
                        if d == 0:
                            sc += 6
                        elif abs(d) > 7:
                            sc += 4 + abs(d) - 7
                        elif abs(d) > 4:
                            sc += 1.5
                        if (strong and dur >= 2) or lastnote or ni == 0:
                            sc += 0 if m % 12 in ct else 5
                        if d != 0 and (d > 0) != (direction > 0):
                            sc += 1.5
                        sc += abs(m - 70) * 0.12
                        sc += rr.random() * 1.5
                        if sc < bs:
                            bs, best = sc, m
                    m = best
                    if m >= 77:
                        direction = -1
                    if m <= 64:
                        direction = 1
                    notes.append((row, dur, m))
                    prev = m
                for row, dur, m in notes:
                    self.put(row, 1, m - 47, lead)
                    if self.lead == 'mandolin':            # tremolo: the note again every row
                        for k in range(1, dur):
                            self.put(row + k, 1, m - 47, lead)
                    if self.lead in SUSTAIN:
                        end = row + dur
                        if end < len(self.rows) and self.rows[end][1][0] == 0:
                            self.rows[end][1] = [255, 0]
                # the trumpet stops at the end of the phrase
                if self.lead in SUSTAIN:
                    row, dur, m = notes[-1]
                    end = min(row + max(dur - 1, 1), len(self.rows) - 1)
                    if self.rows[end][1][0] == 0:
                        self.rows[end][1] = [255, 0]

    def build(self, form):
        self.bass()
        self.comp()
        self.drums()
        if form:
            self.melody(form)
        pats = []
        for p in range(len(self.rows) // 64):
            b = bytearray()
            for row in self.rows[p * 64:(p + 1) * 64]:
                for ch in range(4):
                    b += bytes(row[ch])
            pats.append(bytes(b))
        return pats


SONGS = []


def song(label, prog, style, lead, speed, swing, form, seed, stop=False, order=None):
    s = Song(label, prog, style, lead, speed, swing, seed=seed, stop=stop)
    pats = s.build(form)
    SONGS.append((label, speed, swing, pats, stop, order, s))


# Title: a bright, happy swing in F
song('SongTitle',
     'F^ | Dm | Gm | C7 | F^ | Bb^ | Gm C7 | F^ C7 |'
     'F^ | Dm | Gm | C7 | Am | D7 | Gm C7 | F^ |'
     'Bb^ | Bb^ | Am | D7 | Gm | C7 | F^ | C7 |'
     'F^ | Dm | Gm | C7 | Am | D7 | Gm C7 | F^ |',
     'swing', 'vibes', 8, 2, 'AABA', 1964)
song('SongCity', 'F^ | Bb^ | Gm C7 | F^ | Dm | Gm | C7 | F^ |', 'fast', 'trumpet', 6, 2, 'A', 101, stop=True)
# V0.4: every city its own music
song('SongParis',          # a musette waltz feel: accordion and guitar chops, in A minor
     'Am | Am | Dm | Dm | E7 | E7 | Am | E7 |'
     'Am | Am | Dm | Dm | Bh E7 | Am | Bh E7 | Am |', 'manouche', 'accordion', 7, 2, 'AB', 1889)
song('SongLondon',         # British pop: square lead, backbeat
     'D^ | A7 | Bm | G^ | D^ | A7 | G^ | A7 |'
     'Bm | G^ | D^ | A7 | Em | G^ | A7 | D^ |', 'pop', 'square', 6, 0, 'AB', 1966)
song('SongBerlin',         # electro: saw synth, sequenced bass
     'Em | Em | C^ | D^ | Em | Em | C^ | Bm |'
     'Am | Am | Em | Em | C^ | D^ | Bm | Em |', 'electro', 'saw', 6, 0, 'AB', 1989)
song('SongRome',           # a tarantella: mandolin tremolo, in D minor
     'Dm | Dm | A7 | A7 | A7 | A7 | Dm | Dm |'
     'Gm | Gm | Dm | Dm | A7 | A7 | Dm | Dm |', 'tarantella', 'mandolin', 5, 0, 'AB', 1960)
song('SongTokyo',          # city pop: synth brass, funky bass
     'Bb^ | A7 | Dm | Cm F7 | Bb^ | A7 | Dm | Gm C7 |'
     'Bb^ | A7 | Dm | Cm F7 | Gm | A7 | Dm | Dm |', 'citypop', 'brass', 6, 0, 'AB', 1983)
WEEK = ['SongParis', 'SongLondon', 'SongBerlin', 'SongRome', 'SongTokyo']

# ======================================================== sound effects
SFX_PER = 322
SFX_FS = CLOCK / SFX_PER
SFX = []      # (name, data, loop ticks, volume)


def sfx(name, x, loop=0, vol=50, peak=112, per=None):
    SFX.append((name, even(to8(x, peak)), loop, vol, per or SFX_PER))


def T(d):
    return np.arange(int(SFX_FS * d)) / SFX_FS


def env_exp(t, tau):
    return np.exp(-t / tau)


def bell(f, d, tau, parts=((1, 1), (2.76, .4), (5.4, .2))):
    t = T(d)
    return sum(a * np.sin(2 * np.pi * f * r * t) for r, a in parts) * env_exp(t, tau)


def noise(d):
    return rng.normal(0, 1, len(T(d)))


def bp(x, lo, hi):
    b, a = signal.butter(2, [lo / (SFX_FS / 2), min(hi, SFX_FS / 2 - 100) / (SFX_FS / 2)], 'band')
    return signal.lfilter(b, a, x)


def lp(x, f):
    b, a = signal.butter(2, f / (SFX_FS / 2))
    return signal.lfilter(b, a, x)


def cat(*xs):
    return np.concatenate(xs)


def sil(d):
    return np.zeros(len(T(d)))


t = T(0.035)
sfx('SELECT', (np.sin(2 * np.pi * 1180 * t) + 0.5 * np.sin(2 * np.pi * 2650 * t)) * env_exp(t, 0.008)
    + bp(noise(0.035), 1500, 4500) * env_exp(t, 0.003) * 0.6, vol=40)
t = T(0.02)
sfx('TICK', np.sin(2 * np.pi * 2300 * t) * env_exp(t, 0.004), vol=34)
t = T(0.05)
sfx('TYPE', bp(noise(0.05), 800, 5000) * env_exp(t, 0.006) + 0.6 * np.sin(2 * np.pi * 420 * t) * env_exp(t, 0.01), vol=40)
t = T(0.28)
f = np.where(t < 0.13, 196, 147)
sfx('BUZZ', np.sign(np.sin(2 * np.pi * np.cumsum(f) / SFX_FS)) * 0.5 * (1 - np.exp(-t / 0.005))
    * np.where(t < 0.13, env_exp(t, 0.2), env_exp(t - 0.13, 0.12)), vol=36)
# telephone: two short trills of two bells
ring = (bell(1050, 0.34, 0.2) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 22 * T(0.34))))
        + bell(1320, 0.34, 0.2) * (0.5 - 0.5 * np.sign(np.sin(2 * np.pi * 22 * T(0.34)))))
sfx('WARN', cat(ring, sil(0.12), ring), vol=42)
# car: starter, the engine catches and revs
ts = T(0.32)
starter = np.sign(np.sin(2 * np.pi * 18 * ts)) * 0.4 * bp(noise(0.32), 200, 1500) + 0.3 * np.sin(2 * np.pi * 95 * ts)
te = T(0.75)
fr = 32 + 40 * np.minimum(1, te / 0.35) - 12 * np.maximum(0, te - 0.45)
ph = 2 * np.pi * np.cumsum(fr) / SFX_FS
eng = (signal.sawtooth(ph) * 0.6 + 0.4 * np.sign(np.sin(ph * 2))) * np.minimum(1, te / 0.03) * np.minimum(1, (0.75 - te) / 0.2)
eng = lp(eng, 1400) + 0.15 * bp(noise(0.75), 300, 2000)
sfx('ENGINE', cat(starter, eng), vol=46)
# trap: zap crackle, snap, sparkle up
tz = T(0.25)
crack = bp(noise(0.25), 1500, 5000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 37 * tz))) + 0.5 * signal.sawtooth(2 * np.pi * (180 + 600 * tz) * tz)
tsn = T(0.06)
snap = bp(noise(0.06), 600, 4000) * env_exp(tsn, 0.01) * 1.6
spark = sum(bell(f, 0.5, 0.18) * np.concatenate([np.zeros(int(SFX_FS * i * 0.06)), np.ones(len(T(0.5)) - int(SFX_FS * i * 0.06))])
            for i, f in enumerate((1047, 1319, 1568, 2093)))
sfx('CATCH', cat(crack * 0.7, snap, spark * 0.6), vol=48)
# slimed: splat and a sad wobble
tp = T(0.12)
splat = lp(noise(0.12), 1800) * env_exp(tp, 0.03) * 1.4 + np.sin(2 * np.pi * 90 * tp) * env_exp(tp, 0.05)
tw = T(0.4)
wob = np.sin(2 * np.pi * np.cumsum(380 - 500 * tw + 30 * np.sin(2 * np.pi * 9 * tw)) / SFX_FS) * env_exp(tw, 0.2) * 0.6
sfx('SLIMED', cat(splat, wob), vol=48)
# cash register: clunk, ding, drawer
tc = T(0.05)
clunk = bp(noise(0.05), 300, 2500) * env_exp(tc, 0.012) * 1.5
ding = bell(2093, 0.55, 0.25, ((1, 1), (2.0, .3), (3.0, .15)))
drawer = bp(noise(0.25), 1500, 5000) * np.linspace(0.6, 0, len(T(0.25)))
sfx('BUY', cat(clunk, mix(ding, np.concatenate([np.zeros(int(SFX_FS * 0.25)), drawer]))), vol=46)
# proton beam: a looping crackling buzz (loop of whole cycles)
nb = int(SFX_FS * 0.3)
tb = np.arange(nb) / SFX_FS
fz = round(110 * 0.3) / 0.3
beam = signal.sawtooth(2 * np.pi * fz * tb) * 0.5 + 0.3 * np.sign(np.sin(2 * np.pi * fz * 3 * tb))
beam += bp(rng.normal(0, 1, nb), 2000, 5000) * (0.4 + 0.3 * np.sin(2 * np.pi * (1 / 0.3) * 7 * tb))
sfx('ZAP', beam, loop=4, vol=36)
# pick up a piece: bright arpeggio
pick = mix(*[np.concatenate([np.zeros(int(SFX_FS * i * 0.045)), bell(f, 0.3, 0.1)]) for i, f in enumerate((1568, 1976, 2349, 3136))])
sfx('PICKUP', pick, vol=46)
# ghost appears: whoosh
tw = T(0.35)
sfx('WHOOSH', bp(noise(0.35), 400, 2500) * np.sin(np.pi * tw / 0.35) + 0.3 * np.sin(2 * np.pi * np.cumsum(600 + 900 * tw) / SFX_FS) * np.sin(np.pi * tw / 0.35), vol=36)
# tally count
t = T(0.03)
sfx('COUNT', np.sign(np.sin(2 * np.pi * 1600 * t)) * env_exp(t, 0.01) * 0.6, vol=34)
# ---- V2.1: the sounds of the city, played now and then on the map (and a siren
# for the wagons, a pickaxe for digging).  Lower rates: less chip memory.
def TT(d, fs):
    return np.arange(int(fs * d)) / fs
def nz(d, fs):
    return rng.normal(0, 1, int(fs * d))
def bpf(x, lo, hi, fs):
    b, a = signal.butter(2, [lo / (fs / 2), min(hi / (fs / 2), 0.99)], 'band')
    return signal.lfilter(b, a, x)
def lpf(x, f, fs):
    b, a = signal.butter(2, f / (fs / 2))
    return signal.lfilter(b, a, x)
P_SIREN, P_LOW = 480, 644
FS_SIREN, FS_LOW = CLOCK / P_SIREN, CLOCK / P_LOW
# siren: the wee-woo of a Zapper Wagon
t = TT(0.8, FS_SIREN)
fr = np.where((t % 0.4) < 0.2, 960, 720)
sir = np.sign(np.sin(2 * np.pi * np.cumsum(fr) / FS_SIREN)) * 0.35 + np.sin(2 * np.pi * np.cumsum(fr) / FS_SIREN) * 0.5
sir = lpf(sir, 2600, FS_SIREN) * np.minimum(1, t / 0.03) * np.minimum(1, (0.8 - t) / 0.08)
sfx('SIREN', sir, vol=40, per=P_SIREN)
# a car horn far away, two short toots
t = TT(0.12, FS_SIREN)
toot = (signal.sawtooth(2 * np.pi * 330 * t) + signal.sawtooth(2 * np.pi * 415 * t)) * 0.4 * np.minimum(1, t / 0.01) * np.minimum(1, (0.12 - t) / 0.02)
toot = lpf(toot, 1800, FS_SIREN)
sfx('HORN', np.concatenate([toot, np.zeros(int(FS_SIREN * 0.07)), toot]), vol=22, per=P_SIREN)
# crickets on a summer night: three chirps
t = TT(0.06, SFX_FS)
chirp = np.sin(2 * np.pi * 4300 * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 75 * t))) * np.sin(np.pi * t / 0.06)
gap = np.zeros(int(SFX_FS * 0.09))
sfx('CRICKET', np.concatenate([chirp, gap, chirp, gap, chirp]), vol=18)
# a gust of wind
t = TT(1.0, FS_LOW)
gust = lpf(nz(1.0, FS_LOW), 500, FS_LOW) * np.sin(np.pi * t / 1.0) ** 2 * 1.6
sfx('WIND', gust, vol=20, per=P_LOW)
# rain patter on the roofs
t = TT(0.8, FS_LOW)
drops = (rng.random(len(t)) < 0.08) * rng.normal(0, 1, len(t))
rain = bpf(drops + 0.25 * nz(0.8, FS_LOW), 600, 2600, FS_LOW) * np.minimum(1, t / 0.15) * np.minimum(1, (0.8 - t) / 0.2)
sfx('RAIN', rain, vol=20, per=P_LOW)
# a pickaxe hits the rock
t = T(0.14)
dig = bell(1800, 0.14, 0.03, ((1, 1), (2.3, .5), (3.9, .3))) + bp(noise(0.14), 800, 3500) * env_exp(t, 0.012) * 1.2
sfx('DIG', dig, vol=40)
# station chime: ding-dong (arrival)
ch = mix(bell(784, 0.9, 0.35, ((1, 1), (2.0, .25), (3.0, .1))),
         np.concatenate([np.zeros(int(SFX_FS * 0.32)), bell(622, 0.9, 0.4, ((1, 1), (2.0, .25), (3.0, .1)))]))
sfx('CHIME', ch, vol=28)
# a fanfare: three rising bells (milestones, goals)
fan = mix(bell(1047, 0.7, 0.25, ((1, 1), (2.0, .2))),
          np.concatenate([np.zeros(int(SFX_FS * 0.12)), bell(1319, 0.6, 0.25, ((1, 1), (2.0, .2)))]),
          np.concatenate([np.zeros(int(SFX_FS * 0.24)), bell(1568, 0.8, 0.35, ((1, 1), (2.0, .2)))]))
sfx('FANFARE', fan, vol=32)
# train horn: a soft two-tone toot
t = TT(0.45, FS_SIREN)
th = (signal.sawtooth(2 * np.pi * 233 * t) + signal.sawtooth(2 * np.pi * 294 * t) + 0.6 * signal.sawtooth(2 * np.pi * 349 * t)) * 0.35
th = lpf(th, 1100, FS_SIREN) * np.minimum(1, t / 0.06) * np.minimum(1, (0.45 - t) / 0.12)
sfx('TOOT', th, vol=22, per=P_SIREN)
# a coin: tiny high ping (a passenger takes a seat)
t = T(0.06)
t = T(0.09)
sfx('COIN', bell(1760, 0.09, 0.03, ((1, 1), (3.0, .15))) * np.minimum(1, t / 0.002), vol=11)
# ---- V0.4: the sounds of the station (low rates: little chip memory)
# the crowd: many voices far away, a murmur
t = TT(1.6, FS_LOW)
mur = np.zeros(len(t))
for k in range(14):                       # voices: formant noise bursts that come and go
    f0 = rng.uniform(300, 900)
    v = bpf(nz(1.6, FS_LOW), f0, f0 * 1.6, FS_LOW)
    amp = np.clip(np.sin(2 * np.pi * (t * rng.uniform(1.5, 4) + rng.random())), 0, 1) ** 2
    mur += v * amp
mur = lpf(mur, 1600, FS_LOW) + 0.3 * lpf(nz(1.6, FS_LOW), 300, FS_LOW)
mur *= np.minimum(1, t / 0.25) * np.minimum(1, (1.6 - t) / 0.25)
sfx('MURMUR', mur, vol=12, per=P_LOW)
# the announcement: bing-bang-bong, then a voice through the speakers
t = TT(0.3, FS_LOW)
def pabell(f):
    tt = TT(0.55, FS_LOW)
    return (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * 2 * f * tt)) * np.exp(-tt / 0.22)
bells = np.concatenate([pabell(523), pabell(659)[:int(FS_LOW * 0.3)], pabell(784)])
tv = TT(1.3, FS_LOW)
syl = (np.sin(2 * np.pi * 6.5 * tv + 1) > -0.2).astype(float)          # syllables
pitch = 140 + 25 * np.sin(2 * np.pi * 0.8 * tv)
glott = signal.sawtooth(2 * np.pi * np.cumsum(pitch) / FS_LOW)
voice = bpf(glott, 500, 2400, FS_LOW) * syl * np.minimum(1, tv / 0.05) * np.minimum(1, (1.3 - tv) / 0.1)
voice = np.tanh(voice * 2.5) * 0.6                                     # the tannoy
sfx('PA', np.concatenate([bells * 0.9, np.zeros(int(FS_LOW * 0.15)), voice]), vol=20, per=P_LOW)
# brakes: a squeal and the hiss of the air
t = TT(1.0, FS_SIREN)
sq = np.sin(2 * np.pi * np.cumsum(2200 - 500 * t + 40 * np.sin(2 * np.pi * 7 * t)) / FS_SIREN) * np.exp(-t / 0.5) * 0.5
hiss = bpf(nz(1.0, FS_SIREN), 1500, 3500, FS_SIREN) * np.clip((t - 0.55) * 4, 0, 1) * np.exp(-(t - 0.55).clip(0) / 0.2)
br = (sq + hiss * 0.8) * np.minimum(1, t / 0.08)
sfx('BRAKE', br, vol=18, per=P_SIREN)
# the doors close: beep beep beep
t = TT(0.11, FS_SIREN)
beep = np.sign(np.sin(2 * np.pi * 1200 * t)) * 0.4 * np.minimum(1, t / 0.005) * np.minimum(1, (0.11 - t) / 0.01)
gap = np.zeros(int(FS_SIREN * 0.07))
sfx('DOORS', lpf(np.concatenate([beep, gap, beep, gap, beep]), 3000, FS_SIREN), vol=16, per=P_SIREN)
# the guard's whistle
t = TT(0.5, FS_SIREN)
wh = np.sin(2 * np.pi * np.cumsum(2900 + 120 * np.sign(np.sin(2 * np.pi * 28 * t))) / FS_SIREN) * 0.6
wh += bpf(nz(0.5, FS_SIREN), 2500, 3400, FS_SIREN) * 0.25
wh *= np.minimum(1, t / 0.02) * np.minimum(1, (0.5 - t) / 0.05)
sfx('WHISTLE', wh, vol=16, per=P_SIREN)
KEEP = ('SELECT', 'TICK', 'BUZZ', 'BUY', 'PICKUP', 'WHOOSH', 'COUNT', 'CHIME', 'TOOT', 'COIN', 'FANFARE',
        'MURMUR', 'PA', 'BRAKE', 'DOORS', 'WHISTLE')
SFX[:] = [x for x in SFX if x[0] in KEEP]
SFX_NAMES = [s[0] for s in SFX]


# ================================================================ output
def dcb(label, data):
    lines = []
    data = bytes((int(v) & 255) for v in data)
    for i in range(0, len(data), 32):
        pre = label if i == 0 else ''
        lines.append('%s\tdc.b\t%s' % (pre, ','.join('$%02x' % b for b in data[i:i + 32])))
    return lines


def main():
    out = ['; generated by make_sound.py - music for Stronkie Station Tycoon', '\tsection\tsampdata,data_c']
    out.append('smp_null\tdc.b\t0,0,0,0')
    for label, data in SAMPLES:
        out += dcb(label, data)
    out.append('\teven')
    for name, data, loop, vol, per in SFX:
        out += dcb('sfx_' + name.lower(), data)
    out.append('\teven')
    out.append('\tsection\tmusdata,data')
    out.append('InstTable:\t; sample, words, loop, loopwords, vol, decay, floor, vibrato')
    out.append('\tdc.l\tsmp_null\n\tdc.w\t2\n\tdc.l\tsmp_null\n\tdc.w\t2,0,0,0,0')
    sizes = dict((l, len(d)) for l, d in SAMPLES)
    for label, ls, ll, vol, dec, flo, vib in INSTS[1:]:
        words = sizes[label] // 2
        if ls is None:
            out.append('\tdc.l\t%s\n\tdc.w\t%d\n\tdc.l\tsmp_null\n\tdc.w\t2,%d,%d,%d,%d' % (label, words, vol, dec, flo, vib))
        else:
            out.append('\tdc.l\t%s\n\tdc.w\t%d\n\tdc.l\t%s+%d\n\tdc.w\t%d,%d,%d,%d,%d' % (label, words, label, ls, ll // 2, vol, dec, flo, vib))
    out.append('PeriodTable:\tdc.w\t' + ','.join(str(p) for p in PT))
    out.append('Patterns:')
    pnum = 0
    orders = {}
    for label, speed, swing, pats, stop, order, s in SONGS:
        orders[label] = list(range(pnum, pnum + len(pats)))
        for p in pats:
            out += dcb('', p)
        pnum += len(pats)
    for label, speed, swing, pats, stop, order, s in SONGS:
        o = orders[label]
        tail = '$fe' if stop else '$ff,0'
        out.append('%s:\tdc.b\t%d,%d,%s,%s' % (label, speed, swing, ','.join(str(x) for x in o), tail))
    out.append('\teven')
    out.append('NWORKSONGS\tequ\t%d' % len(WEEK))
    out.append('WorkSongs:\tdc.l\t' + ','.join(WEEK))
    out.append('\tsection\tsfxtab,data')
    out.append('SfxTable:\t; sample, words, period, loop ticks, volume, copy flag')
    for i, (name, data, loop, vol, per) in enumerate(SFX):
        out.append('SFX_%s\tequ\t%d' % (name, i))
        out.append('\tdc.l\tsfx_%s\n\tdc.w\t%d,%d,%d,%d,0' % (name.lower(), len(data) // 2, per, loop, vol))
    out.append('SFXBUFSIZE\tequ\t4')
    out.append('\tsection\tcode,code')
    open(OUT, 'w').write('\n'.join(out) + '\n')
    total = sum(len(d) for _, d in SAMPLES) + sum(len(d) for _, d, _, _, _ in SFX)
    print('samples + sfx (chip): %d bytes, patterns: %d (%d bytes)' % (total, pnum, pnum * 512))
    previews()


# ------------------------------------------------- preview: a Paula-ish mix
def render_song(label, seconds=40, rate=22050):
    s = [x for x in SONGS if x[0] == label][0]
    _, speed, swing, pats, stop, order, song_ = s
    sizes = dict((l, d) for l, d in SAMPLES)
    rows = song_.rows
    chans = [None] * 4
    outL = []
    tick_len = rate // 50
    row = 0
    MUSVOL = 30
    while len(outL) * tick_len < seconds * rate and row < len(rows) * 2:
        r = rows[row % len(rows)]
        ticks = speed + (swing if row % 2 == 0 else -swing)
        for ch in range(4):
            note, ins = r[ch]
            if note == 255:
                if chans[ch]:
                    chans[ch]['vol'] = 0
            elif note:
                label2, ls, ll, vol, dec, flo, vib = INSTS[ins]
                chans[ch] = dict(data=sizes[label2].astype(float), pos=0.0, step=CLOCK / PT[note] / rate,
                                 ls=ls, ll=ll, vol=vol, dec=dec, flo=flo)
        for _ in range(ticks):
            buf = np.zeros(tick_len)
            for ch in range(4):
                c = chans[ch]
                if not c or c['vol'] <= 0:
                    continue
                idx = c['pos'] + c['step'] * np.arange(tick_len)
                d = c['data']
                if c['ls'] is None:
                    ok = idx < len(d)
                    v = np.zeros(tick_len)
                    v[ok] = d[idx[ok].astype(int)]
                else:
                    over = idx >= len(d)
                    idx2 = idx.copy()
                    idx2[over] = c['ls'] + (idx[over] - c['ls']) % c['ll']
                    v = d[idx2.astype(int)]
                c['pos'] = idx[-1] + c['step']
                if c['ls'] is not None and c['pos'] >= len(d):
                    c['pos'] = c['ls'] + (c['pos'] - c['ls']) % c['ll']
                buf += v * c['vol'] * MUSVOL / 64 / 64
                vol = c['vol'] - c['dec']
                c['vol'] = max(vol, min(c['flo'], c['vol']))
            outL.append(buf)
        row += 1
    x = np.concatenate(outL)
    x = x / (np.max(np.abs(x)) or 1) * 0.9
    w = wave.open(os.path.join(WAVDIR, label + '.wav'), 'wb')
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(rate)
    w.writeframes((x * 32767).astype(np.int16).tobytes())
    w.close()


def previews():
    for label, *_ in SONGS:
        render_song(label, 30)
    for name, data, loop, vol, per in SFX:
        w = wave.open(os.path.join(WAVDIR, 'sfx_' + name.lower() + '.wav'), 'wb')
        w.setnchannels(1)
        w.setsampwidth(1)
        w.setframerate(int(CLOCK / per))
        w.writeframes((data.astype(np.int16) + 128).astype(np.uint8).tobytes())
        w.close()


if __name__ == '__main__':
    main()
