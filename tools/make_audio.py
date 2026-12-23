#!/usr/bin/env python3
"""Synthesize every sound in the game: original music, effects and gibberish voices.
Needs numpy and ffmpeg. Usage: tools/make_audio.py [name-filter]"""
import os, subprocess, sys, pathlib
from concurrent.futures import ProcessPoolExecutor
import numpy as np
SR = 32000
ROOT = pathlib.Path(__file__).resolve().parent.parent / "audio"

def t_(d): return np.arange(int(SR * d)) / SR
def env(n, a=.005, r=.05):
    e = np.ones(n); A = min(n, max(1, int(a * SR))); R = min(n, max(1, int(r * SR)))
    e[:A] *= np.linspace(0, 1, A); e[-R:] *= np.linspace(1, 0, R); return e
def lp(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (f / fc) ** 4), len(x))
def bp(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X * (1 / np.sqrt(1 + (f / hi) ** 6)) * (1 - 1 / np.sqrt(1 + (f / lo) ** 6)), len(x))
def noise(d, s=0): return np.random.default_rng(s).standard_normal(int(SR * d))
def hz(m): return 440 * 2 ** ((m - 69) / 12)

# ---------- instruments: (midi, seconds) -> samples ----------
def harm(f, t, amps, dec=0.0, det=0.0):
    o = np.zeros_like(t)
    for i, a in enumerate(amps):
        k = i + 1
        if f * k < SR * .45: o += a * np.sin(2 * np.pi * f * k * (1 + det) * t + k) * np.exp(-dec * k * t)
    return o
def pluck(m, d): t = t_(max(d, .5)); return harm(hz(m), t, [1, .6, .45, .3, .2, .12, .08, .05], 2.6) * env(len(t), .002, .08) * .5
def marimba(m, d): t = t_(.7); f = hz(m); return (np.sin(2*np.pi*f*t)*np.exp(-6*t) + .35*np.sin(2*np.pi*f*3.93*t)*np.exp(-18*t) + .1*np.sin(2*np.pi*f*9.2*t)*np.exp(-40*t)) * env(len(t), .001, .05) * .7
def pan(m, d): t = t_(.9); f = hz(m); return sum(a*np.sin(2*np.pi*f*k*t + .4*np.sin(2*np.pi*5*t))*np.exp(-q*t) for k, a, q in ((1, .8, 4), (2.01, .5, 5), (3.02, .22, 8), (4.1, .1, 12))) * env(len(t), .003, .1) * .6
def accord(m, d):
    t = t_(d); f = hz(m) * (1 + .003 * np.sin(2*np.pi*5.2*t)); p = np.cumsum(f) / SR; o = 0
    for k in range(1, 9): o = o + np.sin(2*np.pi*p*k) / k ** 1.1 * (1 if k % 2 else .6) + .6 * np.sin(2*np.pi*p*k*1.006) / k ** 1.2
    return o * env(len(t), .04, .06) * .2
def bass(m, d): t = t_(d); return np.tanh(harm(hz(m), t, [1, .5, .25, .12], .9) * 1.4) * env(len(t), .006, .05) * .6
def pad(m, d):
    t = t_(d + .4); o = sum(harm(hz(m), t, [1, .4, .25, .12, .06], 0, q) for q in (-.004, 0, .004)); return o * env(len(t), .3, .5) * .12
def brass(m, d):
    t = t_(d); o = harm(hz(m), t, [1, .8, .7, .5, .4, .28, .2, .12]); dull = harm(hz(m), t, [1, .4, .15]); a = np.clip(t / .07, 0, 1); return (dull * (1 - a) + o * a) * env(len(t), .02, .06) * .22
def whistle(m, d): t = t_(d); v = 1 + .008 * np.sin(2*np.pi*5.5*t) * np.clip(t * 4, 0, 1); return (np.sin(2*np.pi*np.cumsum(hz(m) * v) / SR) + .04 * lp(noise(d, m), 3000)[:len(t)]) * env(len(t), .03, .06) * .35
def koto(m, d): t = t_(1.0); b = 1 + .02 * np.exp(-t * 14); p = np.cumsum(hz(m) * b) / SR; return sum(np.sin(2*np.pi*p*k) * np.exp(-t * (2.2 + k * 1.3)) / k for k in range(1, 9)) * env(len(t), .001, .1) * .42
def choir(m, d):
    t = t_(d + .3); o = harm(hz(m), t, [1, .8, .5, .5, .35, .2, .12, .1, .05]) * (1 + .1*np.sin(2*np.pi*4.8*t)); return bp(o, 250, 1100) * env(len(t), .15, .35) * .4
def kick(): t = t_(.28); return np.sin(2*np.pi*(48*t + 14*(1 - np.exp(-t * 32)))) * np.exp(-t * 13) * .95
def snare(): t = t_(.2); return (bp(noise(.2, 3), 900, 7000) * np.exp(-t * 22) * .5 + np.sin(2*np.pi*190*t) * np.exp(-t * 26) * .4)
def hat(o=False): d = .22 if o else .06; t = t_(d); return bp(noise(d, 5), 6000, 14000) * np.exp(-t * (14 if o else 60)) * .35
def shaker(): t = t_(.09); return bp(noise(.09, 9), 4000, 11000) * np.sin(np.pi * t / .09) * .22
def tom(m=45): t = t_(.35); return np.sin(2*np.pi*(hz(m)*t + 6*(1 - np.exp(-t * 20)))) * np.exp(-t * 9) * .8
def clave(): t = t_(.06); return np.sin(2*np.pi*2300*t) * np.exp(-t * 70) * .35
INS = dict(pluck=pluck, marimba=marimba, pan=pan, accord=accord, bass=bass, pad=pad, brass=brass, whistle=whistle, koto=koto, choir=choir)

SC = dict(major=[0, 2, 4, 5, 7, 9, 11], minor=[0, 2, 3, 5, 7, 8, 10], dorian=[0, 2, 3, 5, 7, 9, 10], mixo=[0, 2, 4, 5, 7, 9, 10], lydian=[0, 2, 4, 6, 7, 9, 11], harm=[0, 2, 3, 5, 7, 8, 11])
# Each track: tempo, key, scale, chord degrees per bar, lead voices, comping, groove, and a seed for the tune writer.
TR = dict(
 title=dict(bpm=104, key=62, sc="mixo", ch=[0, 6, 3, 0, 0, 6, 4, 4, 3, 0, 6, 3, 0, 4, 0, 0], lead=["accord", "whistle"], comp="pluck", groove="jig", seed=4, pad="pad"),
 town=dict(bpm=112, key=60, sc="major", ch=[0, 3, 4, 0, 5, 3, 4, 4, 0, 3, 1, 4, 3, 4, 0, 0], lead=["pan", "marimba"], comp="pluck", groove="calypso", seed=12, pad=None),
 sea=dict(bpm=92, key=57, sc="major", ch=[0, 4, 5, 3, 0, 4, 3, 3, 1, 5, 3, 4, 0, 4, 3, 0], lead=["whistle", "accord"], comp="pluck", groove="sway", seed=21, pad="pad"),
 battle=dict(bpm=152, key=57, sc="harm", ch=[0, 0, 5, 4, 0, 3, 4, 4, 0, 0, 5, 4, 3, 5, 4, 0], lead=["brass", "accord"], comp="pluck", groove="drive", seed=33, pad="choir"),
 pirate=dict(bpm=126, key=55, sc="dorian", ch=[0, 6, 0, 3, 0, 6, 4, 0, 2, 6, 0, 3, 0, 6, 0, 0], lead=["accord", "pluck"], comp="accord", groove="jig", seed=45, pad=None),
 ninja=dict(bpm=96, key=59, sc="minor", ch=[0, 0, 5, 5, 3, 3, 4, 4, 0, 0, 6, 6, 5, 3, 4, 4], lead=["koto", "marimba"], comp="marimba", groove="sneak", seed=52, pad="pad"),
 weird=dict(bpm=78, key=61, sc="lydian", ch=[0, 1, 0, 1, 4, 3, 1, 1, 0, 1, 5, 1, 3, 1, 0, 0], lead=["pan", "choir"], comp="marimba", groove="waltz", seed=64, pad="choir"),
 boss=dict(bpm=164, key=54, sc="harm", ch=[0, 5, 3, 4, 0, 5, 4, 4, 5, 6, 0, 0, 3, 5, 4, 4], lead=["brass", "pan"], comp="brass", groove="drive", seed=71, pad="choir"),
 sad=dict(bpm=66, key=57, sc="minor", ch=[0, 5, 2, 6, 0, 3, 4, 4, 0, 5, 2, 6, 3, 4, 0, 0], lead=["whistle", "pluck"], comp="pluck", groove="none", seed=80, pad="pad"),
 rhythm=dict(bpm=120, key=60, sc="mixo", ch=[0, 0, 3, 3, 0, 0, 4, 3, 0, 0, 3, 3, 5, 3, 4, 4], lead=["brass", "marimba"], comp="pan", groove="disco", seed=93, pad="pad"),
)

def tune(c, rng):
    """Write a 16-bar AABA melody: a rhythmic motif, chord tones on strong beats, steps between."""
    sc = SC[c["sc"]]; meter = 3 if c["groove"] in ("jig", "waltz", "sway") else 4
    grid = meter * 2
    cells = [[2, 1, 1, 2], [3, 1, 2], [1, 1, 1, 1, 2], [2, 2, 1, 1], [4, 2], [1, 1, 2, 2]] if meter == 3 else [[3, 1, 2, 2], [2, 1, 1, 2, 2], [1, 1, 2, 1, 1, 2], [3, 3, 2], [4, 1, 1, 2], [2, 2, 3, 1]]
    def phrase(bars):
        pos = int(rng.choice([4, 7, 9])); out = []; mot = [cells[rng.integers(len(cells))] for _ in range(2)]
        for b in range(4):
            r = mot[b % 2] if b < 3 else ([grid - 2, 2] if grid > 6 else [4, 2]); x = 0; deg = c["ch"][bars + b]
            for i, l in enumerate(r):
                if i == 0 or x == grid // 2:
                    tones = [deg + o + q for o in (0, 7, 14) for q in (0, 2, 4)]; pos = min(tones, key=lambda z: abs(z - pos) + rng.random() * 1.4)
                else: pos += int(rng.choice([-2, -1, -1, 1, 1, 2]))
                pos = int(np.clip(pos, 2, 15)); out.append((b * grid + x, l, pos)); x += l
        return out
    A = phrase(0); B = phrase(8); res = []
    for k, ph in enumerate((A, A, B, A)):
        for (x, l, p) in ph:
            if k in (1, 3) and x >= 3 * grid: p = 7 if k == 3 else 8
            res.append((k * 4 * grid + x, l, p))
    return res, meter, sc

def render(name):
    c = TR[name]; rng = np.random.default_rng(c["seed"]); mel, meter, sc = tune(c, rng)
    beat = 60 / c["bpm"]; e8 = beat / 2; grid = meter * 2; bars = 16; reps = 2
    total = bars * reps * meter * beat; n = int(total * SR); L = np.zeros(n + SR * 2); Rr = np.zeros(n + SR * 2)
    def put(x, at, g=1., p=0.):
        i = int(at * SR)
        if i >= len(L): return
        x = x[:len(L) - i]; L[i:i + len(x)] += x * g * np.sqrt((1 - p) / 2) * 1.2; Rr[i:i + len(x)] += x * g * np.sqrt((1 + p) / 2) * 1.2
    def note(d, base): return base + 12 * (d // 7) + sc[d % 7]
    cache = {}
    def ins(k, m, d):
        q = (k, m, round(d, 3))
        if q not in cache: cache[q] = INS[k](m, d)
        return cache[q]
    for rep in range(reps):
        T0 = rep * bars * meter * beat; lead = c["lead"][rep % 2]
        for x, l, p in mel:
            hum = rng.normal(0, .006)
            put(ins(lead, note(p, c["key"]), l * e8 * .92), max(0, T0 + x * e8 + hum), .8 if lead != "whistle" else .95, .12)
            if rep == 1 and x % grid == 0: put(ins(c["lead"][0], note(p + 2, c["key"]), l * e8 * .9), T0 + x * e8, .32, -.4)
        for b in range(bars):
            deg = c["ch"][b]; t0 = T0 + b * meter * beat; root = note(deg, c["key"]) - 24
            if c["pad"]:
                for q in (0, 2, 4): put(ins(c["pad"], note(deg + q, c["key"]) - 12, meter * beat), t0, .55, (q - 2) * .25)
            g = c["groove"]; tri = [note(deg + q, c["key"]) - 12 for q in (0, 2, 4)]
            cm = lambda beat_at, d=.4, v=.4: [put(ins(c["comp"], m, d * beat), t0 + beat_at * beat, v, -.3 + .2 * i) for i, m in enumerate(tri)]
            bs = lambda at, d, off=0, v=.9: put(ins("bass", root + off, d * beat), t0 + at * beat, v)
            if g == "jig":
                bs(0, .9); bs(1.5, .9, 7); [cm(a, .4, .34) for a in (.5, 1, 2, 2.5)]; put(kick(), t0, .7); put(tom(50), t0 + 1.5 * beat, .4); [put(shaker(), t0 + i * e8, .8 if i % 3 else 1.2, .4) for i in range(6)]
                if b % 2: put(snare(), t0 + 2.5 * beat, .25)
            elif g == "calypso":
                [bs(a, .6, o) for a, o in ((0, 0), (1.5, 7), (2, 4 if c["sc"] == "major" else 3), (3, 7))]; [cm(a, .35, .3) for a in (.5, 1.5, 2.5, 3.5)]; [put(clave(), t0 + a * beat, .7, .5) for a in ((0, .75, 1.5) if b % 2 == 0 else (1, 2, 3))]
                put(kick(), t0, .7); put(kick(), t0 + 2 * beat, .6); [put(shaker(), t0 + i * e8 / 2 * 1, .6 if i % 2 else 1, -.4) for i in range(16)]; put(snare(), t0 + 3 * beat, .22)
            elif g == "sway":
                bs(0, 1.4); bs(2, .8, 7, .6); [put(ins(c["comp"], tri[i % 3] + (12 if i > 2 else 0), .5), t0 + i * e8, .38, -.35) for i in range(6)]; [put(shaker(), t0 + i * beat, .9, .3) for i in range(3)]
            elif g == "drive":
                [bs(i * .5, .4, 12 if i % 4 == 3 else 0, .8) for i in range(8)]; [cm(a, .3, .24) for a in (0, .75, 1.5, 2.5, 3.25)]
                [put(kick(), t0 + a * beat, .9) for a in (0, 1.5, 2)]; [put(snare(), t0 + a * beat, .75) for a in (1, 3)]; [put(hat(i % 4 == 2), t0 + i * e8, .6, .3) for i in range(8)]
                if b % 4 == 3: [put(tom(52 - i * 3), t0 + (3 + i * .25) * beat, .8, -.5 + i * .3) for i in range(4)]
            elif g == "sneak":
                [bs(a, .3, o, .85) for a, o in ((0, 0), (1.5, 0), (2, 3), (3, 7))]; [put(ins(c["comp"], tri[k % 3] + 12, .3), t0 + a * beat, .26, .45) for k, a in enumerate((.5, 1.25, 2.5, 3.5))]; [put(clave(), t0 + a * beat, .35, -.5) for a in (1, 3)]
                [put(hat(), t0 + i * beat / 4, .32 if i % 4 else .6, .25) for i in range(16)]; put(kick(), t0, .55)
            elif g == "waltz":
                bs(0, 1.0, 0, .6); [put(ins(c["comp"], m + 12, .4), t0 + (1 + k % 2) * beat, .22, .3 * (-1) ** k) for k, m in enumerate(tri)]
            elif g == "disco":
                [bs(i * .5, .35, 12 * (i % 2), .8) for i in range(8)]; [put(kick(), t0 + i * beat, .9) for i in range(4)]; [put(snare(), t0 + a * beat, .6) for a in (1, 3)]; [put(hat(True), t0 + (i + .5) * beat, .6, .2) for i in range(4)]; [cm(a, .25, .3) for a in (.75, 1.5, 2.75, 3.5)]
            else: bs(0, 2.5, 0, .5); [put(ins(c["comp"], tri[i % 3] + 12 * (i // 3), .8), t0 + i * e8, .34, -.2 + .1 * i) for i in range(min(grid, 6))]
    out = np.stack([L, Rr], 1)
    for dl, g in ((.031, .2), (.053, .16), (.089, .13), (.137, .1), (.211, .08)): # small room
        k = int(dl * SR); w = out[:-k, ::-1] * g; out[k:] += w
    tail = out[n:].copy(); out = out[:n]; out[:len(tail)] += tail # wrap the tail so the loop is seamless
    return np.tanh(out / np.abs(out).max() * 1.35) * .82

# ---------- voices ----------
VOW = dict(a=(730, 1090, 2440), e=(530, 1840, 2480), i=(300, 2250, 3000), o=(570, 840, 2410), u=(320, 870, 2240), A=(660, 1720, 2410))
def vowel(v, d, f0, bend=0., breath=0.03, rough=0.):
    t = t_(d); f = f0 * (1 + bend * (t / d - .5)) * (1 + .012 * np.sin(2*np.pi*6*t)) * (1 + rough * np.sin(2*np.pi*31*t) * .06)
    src = np.zeros_like(t); p = np.cumsum(f) / SR
    for k in range(1, 40):
        if f0 * k > 5200: break
        src += np.sin(2*np.pi*p*k) / k ** .9
    src = src * (1 - breath) + noise(d, int(f0) % 97)[:len(t)] * breath * 3
    X = np.fft.rfft(src); fr = np.fft.rfftfreq(len(src), 1 / SR); H = 0
    for F, g, bw in zip(VOW[v], (1, .6, .3), (90, 120, 180)): H = H + g / (1 + ((fr - F) / bw) ** 2)
    return np.fft.irfft(X * (H + .012), len(src))
def cons(k, s=1):
    if k in "bdg": t = t_(.03); return np.sin(2*np.pi*dict(b=110, d=170, g=140)[k]*t) * env(len(t), .002, .015) * .6
    if k in "ptk": return bp(noise(.03, s), dict(p=300, t=2500, k=1200)[k], dict(p=1500, t=8000, k=3500)[k]) * env(960, .001, .02) * .5
    if k in "szf": return bp(noise(.06, s), 3500, 9000) * env(1920, .015, .02) * .25
    if k in "mnl": t = t_(.05); return np.sin(2*np.pi*210*t) * env(len(t), .01, .01) * .5
    return np.zeros(10)
SYL = ["ba", "do", "gi", "ma", "nu", "pe", "ko", "ti", "sA", "la", "zo", "fe", "mi", "dA", "gu", "no"]
def syll(s, mode="n"):
    d = .13; v = vowel(s[1], d, 180, .12, .9 if mode == "w" else .03, 0) if mode != "r" else np.sign(np.sin(2*np.pi*140*t_(d))) * .5 * (1 + np.sin(2*np.pi*48*t_(d))) + .4 * vowel(s[1], d, 140)
    v = v / np.abs(v).max() * env(len(v), .012, .05); return norm(np.concatenate([cons(s[0]) * .8, v]), .75 if mode != "w" else .5)
def norm(x, g=.9): return x / max(np.abs(x).max(), 1e-6) * g
def yell(parts, f0, rough=.6):
    o = [];
    for v, d, b, c in parts:
        if c: o.append(cons(c, 4) * 1.2)
        x = vowel(v, d, f0 * (1 + b * .2), b, .06, rough); o.append(x / np.abs(x).max() * env(len(x), .015, .04))
    x = np.tanh(np.concatenate(o) * 2.4); r = np.zeros(len(x) + SR); r[:len(x)] = x
    for dl, g in ((.09, .3), (.19, .2), (.33, .14), (.5, .08)): k = int(dl * SR); r[k:k + len(x)] += x * g
    return norm(r, .95)

def seq(notes, ins="pan", gap=.11, d=.3):
    o = np.zeros(int(SR * (gap * len(notes) + 1.4)))
    for i, m in enumerate(notes):
        for mm in (m if isinstance(m, tuple) else (m,)): x = INS[ins](mm, d); k = int(i * gap * SR); o[k:k + len(x)] += x[:len(o) - k]
    return norm(o)
def boom(d=1.6, f=52, s=1, crack=1.): t = t_(d); return norm(np.tanh(2.2 * (np.sin(2*np.pi*(f*t + 9*(1 - np.exp(-t*18)))) * np.exp(-t*4.5) + lp(noise(d, s), 700) * np.exp(-t*5) * 2.2 + crack * noise(d, s+1) * np.exp(-t*40) * .5)))
def sweep(d, f0, f1, k=1.): t = t_(d); f = f0 * (f1 / f0) ** (t / d); return np.sin(2*np.pi*np.cumsum(f) / SR) * env(len(t), .005, .05) * k
def loopify(x, f=.5): k = int(f * SR); a = x[:-k].copy(); r = np.linspace(0, 1, k); a[:k] = a[:k] * np.sqrt(r) + x[-k:] * np.sqrt(1 - r); return a
def mix(*xs): n = max(len(x) for x in xs); o = np.zeros(n); [o.__iadd__(np.pad(x, (0, n - len(x)))) for x in xs]; return o
def delay(x, d): return np.concatenate([np.zeros(int(d * SR)), x])
def clang(s=0): t = t_(.6); r = np.random.default_rng(s); return norm(sum(np.sin(2*np.pi*f*r.uniform(.94, 1.06)*t) * np.exp(-t*q) for f, q in ((1850, 9), (2730, 11), (3910, 14), (5230, 18), (7100, 25))) + bp(noise(.6, s), 3000, 9000) * np.exp(-t*50), .7)

def sfx():
    S = {}
    S["cannon"] = lambda: boom(1.7, 50, 1); S["cannon2"] = lambda: boom(1.4, 62, 7); S["explode"] = lambda: boom(2.0, 40, 11, 1.5)
    S["splash"] = lambda: norm(bp(noise(.9, 2), 500, 5000) * np.exp(-t_(.9)*5) * np.clip(t_(.9)*40, 0, 1), .6)
    S["woodhit"] = lambda: norm(mix(boom(.5, 95, 5, 2.) * .8, bp(noise(.4, 6), 400, 2400) * np.exp(-t_(.4)*16)), .85)
    S["hit"] = lambda: norm(mix(sweep(.13, 320, 70), bp(noise(.12, 8), 500, 3000) * np.exp(-t_(.12)*40)), .8)
    for i in range(3): S["clang%d" % i] = lambda i=i: clang(i)
    S["whoosh"] = lambda: norm(bp(noise(.28, 3), 600, 3500) * np.sin(np.pi*t_(.28)/.28)**2, .4)
    S["coin"] = lambda: seq([88, 93], "marimba", .06, .2); S["pickup"] = lambda: seq([79, 83, 86, 91], "marimba", .055); S["blip"] = lambda: norm(marimba(84, .1)[:4000] * env(4000, .001, .05), .35)
    S["select"] = lambda: norm(marimba(76, .1)[:5000] * env(5000, .001, .08), .5); S["error"] = lambda: seq([55, 54], "brass", .13, .13)
    S["stamp"] = lambda: norm(mix(boom(.35, 85, 2, 3.), delay(norm(bp(noise(.09, 5), 1500, 6000)) * .3 * env(2880, .001, .08), .16)), .95)
    S["thunder"] = lambda: norm(lp(noise(4.5, 12), 260) * np.exp(-t_(4.5)*.9) * (1 + .7*np.sin(2*np.pi*2.3*t_(4.5)) * np.sin(2*np.pi*.9*t_(4.5))) + .25 * noise(4.5, 13) * np.exp(-t_(4.5)*11), .95)
    S["rain"] = lambda: norm(loopify(bp(noise(6, 21), 1500, 9000) * .6 + lp(noise(6, 22), 900) * .4), .4)
    S["ocean"] = lambda: norm(loopify(lp(noise(12.5, 31), 700) * (.5 + .35*np.sin(2*np.pi*t_(12.5)/6)) + bp(noise(12.5, 32), 1500, 6000) * .12 * np.clip(np.sin(2*np.pi*t_(12.5)/6), 0, 1)), .5)
    S["wind"] = lambda: norm(loopify(bp(noise(8.5, 41), 200, 800) * (.6 + .4*np.sin(2*np.pi*t_(8.5)/4))), .45)
    S["fire"] = lambda: norm(loopify(lp(noise(4, 51), 500) * .5 + bp(noise(4, 52), 1500, 6000) * (np.random.default_rng(3).random(4*SR) > .9995).astype(float).cumsum() % 2 * .05), .35)
    S["step"] = lambda: norm(lp(noise(.08, 61), 900) * np.exp(-t_(.08)*50), .35); S["stepwood"] = lambda: norm(mix(sweep(.07, 210, 120), lp(noise(.05, 62), 1500) * .1 * np.exp(-t_(.05)*50)), .4)
    S["jump"] = lambda: norm(sweep(.18, 260, 620), .3); S["dodge"] = lambda: norm(bp(noise(.22, 71), 300, 1800) * np.sin(np.pi*t_(.22)/.22), .4); S["boing"] = lambda: norm(sum(np.sin(2*np.pi*(180*t_(.7) + 14*np.sin(2*np.pi*(18 - 12*t_(.7))*t_(.7)))) * np.exp(-t_(.7)*5) for _ in (0,)), .6)
    S["gull"] = lambda: norm(np.concatenate([sweep(.16, 1500, 2100) + .5*sweep(.16, 3000, 4200), np.zeros(1500), sweep(.28, 2100, 1300) + .5*sweep(.28, 4200, 2600), np.zeros(1500), sweep(.24, 2000, 1250)]), .25)
    S["honk"] = lambda: norm(np.tanh(3*vowel("A", .28, 260, -.25, .1, 2.)), .8); S["bikebell"] = lambda: norm(mix(clang(9), delay(clang(9), .12)), .5); S["bell"] = lambda: norm(sum(a*np.sin(2*np.pi*f*t_(2.2))*np.exp(-t_(2.2)*q) for f, a, q in ((523, 1, 2), (1046, .6, 3), (1570, .4, 4), (2210, .25, 6))), .6)
    S["poof"] = lambda: norm(lp(noise(.45, 81), 1800) * np.exp(-t_(.45)*9) * np.clip(t_(.45)*60, 0, 1), .6); S["throw"] = lambda: norm(bp(noise(.16, 82), 1500, 6000) * np.sin(np.pi*t_(.16)/.16), .4)
    S["fall"] = lambda: norm(sweep(1.1, 1400, 260) * .7 + .2*sweep(1.1, 2800, 520), .45); S["bonk"] = lambda: norm(mix(sweep(.22, 520, 180), clang(4)*.35), .8); S["splat"] = lambda: norm(lp(noise(.35, 91), 1300) * np.exp(-t_(.35)*14) * (1 + np.sin(2*np.pi*44*t_(.35))), .7)
    S["piano"] = lambda: norm(mix(*[delay(pluck(m, 1.5), .004*i) for i, m in enumerate((36, 37, 43, 49, 54, 61, 66, 73, 78))], boom(1.0, 60, 3)*.5), .9); S["zap"] = lambda: norm(np.sign(np.sin(2*np.pi*90*t_(.6))) * noise(.6, 95) * np.exp(-t_(.6)*5) + sweep(.6, 3000, 200)*.5, .7)
    S["applause"] = lambda: norm(sum(np.roll(bp(noise(3, 100+i), 900, 4500) * (np.sin(2*np.pi*(4.5+i*.37)*t_(3)+i) > .72), i*400) for i in range(10)) * env(3*SR, .3, 1.2), .5); S["boo"] = lambda: norm(sum(vowel("u", 1.4, f, -.2, .1) for f in (110, 131, 147, 165)) * env(int(1.4*SR), .2, .4), .5)
    S["whistleblow"] = lambda: norm(np.sin(2*np.pi*2600*t_(.5) + 6*np.sin(2*np.pi*28*t_(.5))) * env(SR//2, .02, .08), .35); S["horn"] = lambda: norm(harm(98, t_(1.8), [1, .8, .7, .5, .4, .3, .2]) * env(int(1.8*SR), .1, .3) + harm(123, t_(1.8), [1, .8, .6, .4, .3]) * env(int(1.8*SR), .1, .3), .7)
    S["sail"] = lambda: norm(lp(noise(.5, 111), 1400) * np.sin(np.pi*t_(.5)/.5) * (1 + .5*np.sin(2*np.pi*14*t_(.5))), .4); S["dig"] = lambda: norm(bp(noise(.25, 112), 400, 3000) * np.exp(-t_(.25)*14), .5); S["paper"] = lambda: norm(bp(noise(.3, 113), 2500, 9000) * (np.sin(2*np.pi*23*t_(.3)) > 0) * np.exp(-t_(.3)*8), .3)
    S["j_join"] = lambda: seq([67, 72, 76, (79, 84)], "brass", .14, .4); S["j_quest"] = lambda: seq([72, 76, 79, (76, 84)], "pan", .13); S["j_win"] = lambda: seq([67, 67, 67, (72, 76), 0+74, (76, 79, 84)], "brass", .15, .45); S["j_fail"] = lambda: seq([64, 63, 62, (49, 61)], "brass", .26, .5); S["j_island"] = lambda: seq([60, 67, 72, 76, (72, 79, 84)], "accord", .16, .5); S["j_chapter"] = lambda: norm(mix(seq([48, 55, (60, 64, 67)], "choir", .5, 1.6), seq([(36, 48), 43, (36, 60)], "brass", .5, 1.0)), .9)
    S["y_lucky"] = lambda: yell([("o", .3, .35, "l"), ("i", 1.15, -.35, "k")], 330); S["y_object"] = lambda: yell([("o", .13, .1, ""), ("e", .32, .3, "b"), ("o", .4, -.3, "s")], 290, .4); S["y_ahh"] = lambda: yell([("a", .8, -.5, "")], 420, .5); S["y_oof"] = lambda: norm(vowel("u", .18, 210, -.6, .2) * env(int(.18*SR), .01, .08), .5); S["y_arr"] = lambda: yell([("a", .5, -.3, "")], 130, 1.2); S["y_cheer"] = lambda: yell([("e", .5, .5, "")], 300, .3)
    return S

def save(x, path, q):
    path.parent.mkdir(parents=True, exist_ok=True); ch = 2 if x.ndim == 2 else 1
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), str(path)], input=x.astype("<f4").tobytes(), check=True)
def job(a):
    kind, name = a
    if kind == "music": save(render(name), ROOT / "music" / f"{name}.ogg", 5)
    elif kind == "sfx": save(np.asarray(sfx()[name](), float), ROOT / "sfx" / f"{name}.ogg", 5)
    else: m, i = name; save(syll(SYL[i], m), ROOT / "voice" / f"{m}{i}.ogg", 4)
    return f"{kind}/{name}"
if __name__ == "__main__":
    os.environ["OMP_NUM_THREADS"] = "1"; f = sys.argv[1] if len(sys.argv) > 1 else ""
    jobs = [("music", k) for k in TR] + [("sfx", k) for k in sfx()] + [("voice", (m, i)) for m in "nwr" for i in range(len(SYL))]
    jobs = [j for j in jobs if f in str(j)]
    with ProcessPoolExecutor(12) as ex: done = list(ex.map(job, jobs))
    print(len(done), "files")
