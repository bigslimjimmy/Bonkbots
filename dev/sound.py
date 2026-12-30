#!/usr/bin/env python3
"""Dev only: makes every sound in the game from physics, into snd/*.wav.   python3 dev/sound.py [name filter]

A shot is built the way a microphone hears one: the blast wave (a Friedlander pulse: a jump, then a dip), its bounce off the
ground, gas roaring out in bands that die away highest first, the thump in the chest, the action clacking back and home, and
the valley answering. Metal rings as a set of modes that are not in tune with each other. Everything ends in a soft clip, as
a real recording of something that loud does. Names end in _1, _2 ... when there are several takes; src/sfx.gd picks one."""
import math, os, random, struct, sys, wave
from multiprocessing import Pool

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "snd")
TAU = math.tau
R = random.Random()

# ------------------------------------------------------------------ bricks
def zeros(sec): return [0.0] * int(sec * SR)
def noise(sec): u = R.uniform; return [u(-1.0, 1.0) for _ in range(int(sec * SR))]
def add(a, b, g=1.0, at=0.0):
	o = int(at * SR)
	if o + len(b) > len(a): a.extend([0.0] * (o + len(b) - len(a)))
	for i, x in enumerate(b): a[o + i] += x * g
	return a
def gain(a, g): return [x * g for x in a]
def decay(a, t60, attack=0.0):
	"""Falls by 60 dB in t60 seconds."""
	k = math.exp(-6.9078 / (max(t60, 1e-4) * SR)); e = 1.0; o = []; n = int(attack * SR)
	for i, x in enumerate(a):
		o.append(x * e * (i / n if i < n else 1.0)); e *= k
	return o
def shape(a, pts):
	"""Envelope through (seconds, level) points."""
	o = []; j = 0; n = len(pts)
	for i, x in enumerate(a):
		t = i / SR
		while j < n - 2 and t > pts[j + 1][0]: j += 1
		(t0, v0), (t1, v1) = pts[j], pts[j + 1]; k = min(1.0, max(0.0, (t - t0) / max(t1 - t0, 1e-6))); o.append(x * (v0 + (v1 - v0) * k))
	return o
def biquad(a, b0, b1, b2, a1, a2):
	x1 = x2 = y1 = y2 = 0.0; o = []; ap = o.append
	for x in a:
		y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; ap(y)
	return o
def _c(f, q): w = TAU * min(f, SR * 0.47) / SR; return math.cos(w), math.sin(w) / (2.0 * q)
def lp(a, f, q=0.707): c, al = _c(f, q); d = 1 + al; return biquad(a, (1 - c) / 2 / d, (1 - c) / d, (1 - c) / 2 / d, -2 * c / d, (1 - al) / d)
def hp(a, f, q=0.707): c, al = _c(f, q); d = 1 + al; return biquad(a, (1 + c) / 2 / d, -(1 + c) / d, (1 + c) / 2 / d, -2 * c / d, (1 - al) / d)
def bp(a, f, q=1.0): c, al = _c(f, q); d = 1 + al; return biquad(a, al / d, 0.0, -al / d, -2 * c / d, (1 - al) / d)
def bell(a, f, db, q=1.0): c, al = _c(f, q); A = 10 ** (db / 40); d = 1 + al / A; return biquad(a, (1 + al * A) / d, -2 * c / d, (1 - al * A) / d, -2 * c / d, (1 - al / A) / d)
def sweep(a, f, mode="lp", q=0.7):
	"""State variable filter whose corner follows f(seconds)."""
	ic1 = ic2 = 0.0; o = []; k = 1.0 / q; g = 0.0
	for i, x in enumerate(a):
		if i % 32 == 0: g = math.tan(math.pi * min(f(i / SR), SR * 0.45) / SR); a1 = 1.0 / (1.0 + g * (g + k)); a2 = g * a1; a3 = g * a2
		v3 = x - ic2; v1 = a1 * ic1 + a2 * v3; v2 = ic2 + a2 * ic1 + a3 * v3; ic1 = 2 * v1 - ic1; ic2 = 2 * v2 - ic2
		o.append(v2 if mode == "lp" else (v1 if mode == "bp" else x - k * v1 - v2))
	return o
def tone(sec, f, ph=0.0, wave_=None):
	o = []; p = ph; g = callable(f)
	for i in range(int(sec * SR)):
		d = (f(i / SR) if g else f) / SR; p += d
		if wave_ is None: o.append(math.sin(p * TAU)); continue
		q = (p + 0.5) % 1.0; y = 2.0 * q - 1.0; d = max(d, 1e-6) # a saw with its corner rounded to what the sample rate can carry
		if q < d: x = q / d; y -= x + x - x * x - 1.0
		elif q > 1.0 - d: x = (q - 1.0) / d; y -= x * x + x + x + 1.0
		o.append(y)
	return o
def saw(p): return 2.0 * (p - math.floor(p + 0.5))
def clip(a, drive): k = 1.0 / math.tanh(drive); return [math.tanh(x * drive) * k for x in a]
def peak(a): return max(1e-9, max(abs(x) for x in a))
def norm(a, to=0.95): return gain(a, to / peak(a))
def blast(tau, sec=None):
	"""Friedlander's blast wave."""
	n = int((sec or tau * 9) * SR); o = []
	for i in range(n): t = i / SR / tau; o.append((1.0 - t) * math.exp(-t))
	return o
def modes(sec, ms, strike=0.0006):
	"""Struck metal: [frequency, seconds to fall 60 dB, loudness] each, set off by one short knock."""
	a = zeros(sec); n = len(a)
	for f, t, g in ms:
		if f > SR * 0.45: continue
		w = TAU * f / SR; r = math.exp(-6.9078 / (t * SR)); c = 2 * r * math.cos(w); r2 = r * r; y1 = math.sin(R.random() * 0.4) * g; y2 = 0.0; y1 = g * math.sin(w); y2 = 0.0
		for i in range(min(n, int(t * SR * 1.3))): a[i] += y1; y1, y2 = c * y1 - r2 * y2, y1
	k = noise(strike * 6); add(a, decay(hp(k, 1500), strike * 5), 0.35 * max(g for _, _, g in ms)); return a
def plate(f, n, t, bright=1.0, spread=0.10):
	"""Modes of a free plate or bar: ratios that never line up."""
	base = [1.0, 1.59, 2.14, 2.76, 3.47, 4.31, 5.40, 6.62, 7.95, 9.40, 11.1, 13.0, 15.2][:n]
	return [[f * b * R.uniform(1 - spread, 1 + spread), t / (1.0 + i * 0.30) * R.uniform(0.7, 1.3), bright ** i * R.uniform(0.5, 1.0)] for i, b in enumerate(base)]
def wander(sec, hz, lo, hi):
	"""A slow random line, as a function of seconds."""
	n = int(sec * hz) + 4; p = [R.uniform(lo, hi) for _ in range(n)]
	def f(t):
		x = (t * hz) % (n - 1); i = int(x); k = x - i; k = k * k * (3 - 2 * k); return p[i] + (p[i + 1] - p[i]) * k
	return f
def mul(a, f): return [x * f(i / SR) for i, x in enumerate(a)]
def grains(sec, rate, lo, hi, length, dens=None, amp=(0.2, 1.0)):
	"""Crackle: many tiny filtered knocks. dens(t) scales how many."""
	a = zeros(sec + 0.05); t = 0.0
	while t < sec:
		t += R.expovariate(rate) / max(0.02, dens(t) if dens else 1.0)
		if t >= sec: break
		l = R.uniform(*length); add(a, decay(bp(noise(l), R.uniform(lo, hi), R.uniform(0.8, 3.0)), l * 0.9), R.uniform(*amp) ** 2, t)
	return a[:int((sec + 0.05) * SR)]
def fade(a, sec=0.01):
	n = min(len(a), int(sec * SR))
	for i in range(n): a[-1 - i] *= i / n
	return a

# ------------------------------------------------------------------ guns
def valley(sec, bright, dark, t60, flutter=0.6):
	"""What the hills send back: a dense hiss that gets duller, breathing as the far walls answer."""
	n = noise(sec); w = wander(sec, 14.0, 1.0 - flutter, 1.0); k = math.log(dark / bright)
	return shape(decay(mul(sweep(hp(n, 90), lambda t: bright * math.exp(k * min(1.0, t / (sec * 0.7)))), w), t60), [(0.0, 0.0), (0.012, 1.0), (sec * 0.8, 1.0), (sec, 0.0)])
def clack(f, t, g=1.0): return gain(add(modes(t * 1.4, plate(f, 9, t, 0.86)), decay(bp(noise(0.012), f * 2.2, 0.8), 0.008), 0.9), g)
def gun(tau=0.00035, crack=1.0, hiss=(6500, 0.030, 0.9), roar=(1500, 0.085, 0.9), low=(380, 0.16, 0.9), thump=(165, 55, 0.13, 1.0), act=((0.030, 2300, 0.05, 0.10), (0.066, 1700, 0.06, 0.12)),
		tail=(0.55, 3600, 480, 0.55, 0.16), echo=((0.093, 0.10), (0.171, 0.07)), drive=2.6, sec=0.5, muffle=None, top=None):
	a = zeros(sec); v = R.uniform
	add(a, blast(tau * v(0.9, 1.1)), 1.5 * crack); add(a, lp(blast(tau * 1.6), 5200), -0.55 * crack, v(0.0016, 0.0030)); add(a, lp(blast(tau * 2.5), 3000), 0.30 * crack, v(0.0045, 0.0075))
	add(a, decay(hp(noise(hiss[1] * 1.6), hiss[0] * 0.45), hiss[1] * v(0.85, 1.15), 0.0002), hiss[2]); add(a, decay(bp(noise(roar[1] * 1.6), roar[0] * v(0.9, 1.1), 0.55), roar[1] * v(0.9, 1.1), 0.0004), roar[2] * 2.0); add(a, decay(lp(noise(low[1] * 1.5), low[0] * v(0.9, 1.1), 0.9), low[1], 0.0010), low[2] * 2.2)
	f0, f1, t, g = thump; f0 *= v(0.95, 1.05); add(a, decay(tone(t * 1.6, lambda x: f1 + (f0 - f1) * math.exp(-x * 34.0)), t * 1.25, 0.0012), g * 1.25)
	add(a, lp(blast(t * 0.045), 900), g * 0.8)
	dry = a[:]
	for at, f, t2, g2 in act: add(a, clack(f * v(0.95, 1.05), t2, g2), 1.0, at * v(0.95, 1.05))
	if tail[4] > 0: add(a, valley(*tail[:4]), tail[4], 0.010)
	for at, g2 in echo: add(a, lp(hp(dry[:int(0.12 * SR)], 180), 1900), g2 * v(0.7, 1.2), at * v(0.93, 1.07))
	a = a[:int((sec + 0.02) * SR)]; a = hp(clip(a, drive), 32)
	if muffle: a = lp(lp(a, muffle), muffle * 1.4)
	if top: a = bell(a, 3200, top, 0.8)
	return fade(norm(a, 0.97), 0.05)
def distant(sec=1.5, lpf=1300, thump=(105, 46, 0.22), crackle=0.5, t60=1.35):
	"""The same shot from the next hill: mostly thump and valley."""
	a = zeros(sec); add(a, lp(blast(0.0012), 2600), crackle); add(a, decay(lp(noise(0.3), lpf * 0.55), 0.17, 0.003), 1.6); add(a, decay(tone(0.35, lambda x: thump[1] + (thump[0] - thump[1]) * math.exp(-x * 20)), thump[2] * 1.4, 0.003), 0.9)
	add(a, valley(sec, lpf * 1.5, 260, t60, 0.75), 0.55, 0.018); d = a[:int(0.16 * SR)]
	for at, g in ((0.11, 0.30), (0.205, 0.24), (0.33, 0.17), (0.52, 0.10)): add(a, lp(d, 850), g * R.uniform(0.7, 1.2), at * R.uniform(0.9, 1.1))
	return fade(norm(clip(a[:int(sec * SR)], 1.6), 0.90), 0.25)
def after(sec, bright, g60):
	"""The end of a burst rolling away."""
	a = valley(sec, bright, 240, g60, 0.8); d = lp(decay(noise(0.08), 0.07), 900)
	for at, g in ((0.02, 0.8), (0.14, 0.5), (0.27, 0.36), (0.46, 0.22), (0.71, 0.13)): add(a, d, g * 1.6 * R.uniform(0.7, 1.2), at * R.uniform(0.9, 1.1))
	return fade(norm(a[:int(sec * SR)], 0.8), 0.3)

def g_rifle(): return gun()
def g_smg(): return gun(tau=0.00026, hiss=(7000, 0.024, 0.9), roar=(1900, 0.055, 0.9), low=(430, 0.10, 0.7), thump=(190, 72, 0.085, 0.75), act=((0.022, 2900, 0.04, 0.13), (0.046, 2300, 0.045, 0.14)), tail=(0.34, 3800, 600, 0.36, 0.12), echo=((0.08, 0.06),), drive=2.3, sec=0.34)
def g_lmg(): return gun(tau=0.00048, hiss=(5200, 0.034, 0.8), roar=(1150, 0.11, 1.0), low=(300, 0.20, 1.1), thump=(150, 47, 0.17, 1.2), act=((0.036, 1500, 0.07, 0.14), (0.078, 1150, 0.08, 0.16)), tail=(0.6, 3000, 420, 0.6, 0.17), drive=3.0, sec=0.56)
def g_shotgun(): return gun(tau=0.0009, crack=0.9, hiss=(4300, 0.06, 0.9), roar=(850, 0.17, 1.2), low=(240, 0.30, 1.3), thump=(128, 40, 0.26, 1.35), act=((0.16, 950, 0.10, 0.12), (0.235, 1250, 0.09, 0.14)), tail=(1.1, 3000, 340, 1.05, 0.22), echo=((0.105, 0.13), (0.19, 0.10), (0.31, 0.07)), drive=3.4, sec=1.15)
def g_sniper(): return gun(tau=0.0006, crack=1.3, hiss=(5600, 0.055, 1.0), roar=(1000, 0.19, 1.2), low=(260, 0.34, 1.3), thump=(140, 36, 0.32, 1.3), act=((0.30, 1300, 0.10, 0.07), (0.62, 1000, 0.12, 0.08)), tail=(1.9, 3600, 300, 1.8, 0.26), echo=((0.12, 0.17), (0.235, 0.13), (0.39, 0.10), (0.60, 0.06)), drive=3.6, sec=1.95)
def g_pistol(): return gun(tau=0.00028, hiss=(6800, 0.028, 0.9), roar=(1700, 0.07, 0.95), low=(420, 0.12, 0.8), thump=(185, 66, 0.10, 0.9), act=((0.024, 3100, 0.04, 0.14), (0.052, 2500, 0.045, 0.15)), tail=(0.55, 3800, 520, 0.55, 0.14), echo=((0.09, 0.08), (0.165, 0.05)), drive=2.4, sec=0.5)
def g_machpistol(): return gun(tau=0.00022, hiss=(7600, 0.020, 0.9), roar=(2200, 0.045, 0.9), low=(480, 0.08, 0.6), thump=(205, 80, 0.07, 0.7), act=((0.018, 3400, 0.032, 0.14), (0.038, 2800, 0.035, 0.15)), tail=(0.26, 4000, 700, 0.28, 0.10), echo=(), drive=2.2, sec=0.27)
def g_magnum(): return gun(tau=0.0007, crack=1.2, hiss=(5000, 0.045, 0.95), roar=(950, 0.15, 1.15), low=(270, 0.26, 1.2), thump=(135, 42, 0.23, 1.25), act=((0.12, 2100, 0.06, 0.07),), tail=(1.0, 3300, 360, 1.0, 0.21), echo=((0.10, 0.13), (0.18, 0.09), (0.30, 0.06)), drive=3.2, sec=1.05)
def g_minigun(): return gun(tau=0.0004, hiss=(5200, 0.022, 0.7), roar=(1100, 0.06, 1.0), low=(320, 0.10, 1.1), thump=(150, 60, 0.09, 1.1), act=((0.012, 1500, 0.03, 0.10),), tail=(0.24, 2600, 500, 0.26, 0.12), echo=(), drive=2.8, sec=0.25)
def missile_():
	a = zeros(1.5); add(a, lp(blast(0.002), 2500), 1.2); add(a, decay(tone(0.4, lambda t: 48 + 70 * math.exp(-t * 22)), 0.30, 0.002), 1.1); n = noise(1.5)
	add(a, shape(sweep(n, lambda t: 5200 * math.exp(-t * 1.5) + 500, "bp", 0.6), [(0, 0.0), (0.02, 1.0), (0.18, 0.75), (0.7, 0.35), (1.5, 0.0)]), 1.7); add(a, shape(lp(noise(1.5), 170), [(0, 0.2), (0.05, 1.0), (0.5, 0.5), (1.5, 0.0)]), 3.0); return fade(norm(clip(a, 2.4), 0.95), 0.1)

# ------------------------------------------------------------------ things that blow up
def boom(size=1.0, debris=1.0, sec=2.8, metal=0.4):
	a = zeros(sec); v = R.uniform; add(a, blast(0.0045 * size), 1.9); add(a, blast(0.0011), 0.9); add(a, lp(blast(0.008 * size), 700), -0.6, 0.006)
	add(a, decay(tone(1.4, lambda t: 27 / size ** 0.3 + 70 * math.exp(-t * 11.0)), 1.05 * size, 0.002), 1.5); add(a, decay(tone(0.5, lambda t: 62 + 120 * math.exp(-t * 26.0)), 0.30, 0.001), 0.9)
	n = noise(sec); add(a, shape(sweep(n, lambda t: 210 + 6200 * math.exp(-t * 7.5 / size)), [(0, 1.0), (0.05, 0.95), (0.25, 0.50), (0.8, 0.20), (sec, 0.0)]), 1.9); add(a, shape(mul(lp(noise(sec), 130), wander(sec, 9.0, 0.3, 1.0)), [(0, 0.2), (0.06, 1.0), (1.0, 0.45), (sec, 0.0)]), 4.2)
	a = clip(a, 2.8); add(a, valley(sec, 2300, 210, 2.0, 0.8), 0.16, 0.02)
	if debris: # earth and small stones coming down again
		add(a, grains(sec - 0.4, 85, 500, 4200, (0.004, 0.022), lambda t: math.exp(-((t - 0.45) / 0.55) ** 2) + 0.03), 0.30 * debris, 0.18)
	for _ in range(int(6 * metal * 2)): add(a, modes(0.5, plate(v(500, 2300), 8, v(0.12, 0.4), 0.8)), v(0.02, 0.08) * metal * 2, v(0.25, 1.6))
	return fade(norm(a[:int(sec * SR)], 0.97), 0.4)
def boom_far():
	a = zeros(3.0); add(a, decay(tone(1.6, lambda t: 30 + 34 * math.exp(-t * 7)), 1.2, 0.012), 1.2); add(a, shape(mul(sweep(noise(3.0), lambda t: 150 + 900 * math.exp(-t * 3)), wander(3, 7, 0.4, 1.0)), [(0, 0.0), (0.02, 1.0), (0.5, 0.5), (3.0, 0.0)]), 1.5); return fade(norm(clip(a, 1.7), 0.92), 0.6)
def core():
	"""A reactor letting go: a crack of arcing current, then the blast, then the shell of the thing ringing down over the ground."""
	a = boom(0.85, 0.5, 2.6, 1.0); z = zeros(0.9); s = shape(tone(0.9, lambda t: 2600 * math.exp(-t * 3.4) + 90), [(0, 0.9), (0.10, 0.5), (0.9, 0.0)]); w = [x * (1.0 if saw(i / SR * 71.0) > 0 else 0.25) for i, x in enumerate(s)]; add(z, w, 0.28); add(z, grains(0.7, 190, 2500, 9000, (0.001, 0.006), lambda t: math.exp(-t * 4)), 0.8)
	add(a, z, 0.75); return fade(norm(clip(a, 1.4), 0.97), 0.4)

# ------------------------------------------------------------------ metal, ground, machinery
def servo(sec, f0, f1, g=1.0, grit=0.35):
	"""A geared motor winding from f0 to f1."""
	k = lambda t: f0 + (f1 - f0) * (0.5 - 0.5 * math.cos(math.pi * min(1.0, t / sec))); w = R.uniform(-0.02, 0.02); a = tone(sec, lambda t: k(t) * (1 + w * math.sin(t * 90))); b = tone(sec, lambda t: k(t) * 2.98, 0.3, saw); c = tone(sec, lambda t: k(t) * 7.1, 0.1)
	o = [x * 0.5 + y * 0.18 + z * 0.10 for x, y, z in zip(a, b, c)]; add(o, sweep(noise(sec), lambda t: k(t) * 5.0, "bp", 2.0), grit); o = o[:int(sec * SR)]; return gain(shape(lp(o, 5200), [(0, 0), (sec * 0.18, 1.0), (sec * 0.7, 0.8), (sec, 0.0)]), g)
def step(kind):
	"""A hundred kilos of machine: heel, then the ball of the foot, on something."""
	v = R.uniform; a = zeros(0.36); gap = v(0.055, 0.085)
	for i, (at, g) in enumerate(((0.0, 1.0), (gap, 0.55))):
		add(a, decay(tone(0.16, lambda t: 46 + 62 * math.exp(-t * 40.0)), 0.13, 0.002), 0.95 * g, at); add(a, decay(lp(noise(0.09), 240), 0.09, 0.001), 1.9 * g, at)
		if kind == "earth": add(a, decay(bp(noise(0.12), v(700, 1100), 0.6), 0.085, 0.004), 0.75 * g, at); add(a, grains(0.12, 260, 1800, 6500, (0.002, 0.008), lambda t: math.exp(-t * 18)), 0.42 * g, at + 0.004)
		if kind == "stone": add(a, decay(bp(noise(0.05), v(1500, 2300), 0.7), 0.032), 1.0 * g, at); add(a, grains(0.13, 330, 1500, 5200, (0.002, 0.010), lambda t: math.exp(-t * 14)), 0.70 * g, at + 0.003)
		if kind == "metal": add(a, modes(0.34, plate(v(190, 240), 11, 0.30, 0.86)), 0.30 * g, at); add(a, modes(0.1, plate(v(1500, 2100), 6, 0.07, 0.8)), 0.16 * g, at + 0.002)
		if kind == "snow": n = noise(0.17); add(a, shape(sweep(n, lambda t: 1300 + 1500 * math.sin(min(1.0, t / 0.15) * math.pi), "bp", 1.3), [(0, 0), (0.03, 1.0), (0.10, 0.7), (0.17, 0)]), 1.1 * g, at); add(a, grains(0.15, 480, 900, 3600, (0.002, 0.007)), 0.55 * g, at)
	add(a, clack(v(1900, 2800), 0.045, 0.05), 1.0, 0.006); add(a, servo(0.17, v(210, 260), v(330, 420), 0.055), 1.0, 0.05); return fade(norm(clip(a, 1.5), 0.85), 0.04)
def land():
	a = zeros(0.75); add(a, blast(0.006), 0.8); add(a, decay(tone(0.35, lambda t: 38 + 70 * math.exp(-t * 24)), 0.28, 0.002), 1.3); add(a, decay(lp(noise(0.2), 420), 0.17), 2.0); add(a, modes(0.6, plate(150, 11, 0.30, 0.84)), 0.24); add(a, grains(0.4, 150, 700, 4200, (0.003, 0.012), lambda t: math.exp(-t * 8)), 0.4, 0.01)
	for i in range(4): add(a, clack(R.uniform(1300, 2900), 0.06, 0.07), 1.0, R.uniform(0.01, 0.16))
	add(a, shape(hp(noise(0.34), 2600), [(0, 0), (0.05, 1), (0.34, 0)]), 0.10, 0.07); add(a, servo(0.30, 420, 170, 0.12), 1.0, 0.04); return fade(norm(clip(a, 1.7), 0.92), 0.1)
def jump(): a = zeros(0.42); add(a, servo(0.26, 170, 620, 0.55, 0.5)); add(a, shape(hp(noise(0.26), 1900), [(0, 0.2), (0.02, 1), (0.26, 0)]), 0.36, 0.03); add(a, decay(lp(noise(0.12), 380), 0.11), 1.3); add(a, clack(1500, 0.07, 0.16), 1.0, 0.012); return fade(norm(clip(a, 1.4), 0.75), 0.05)
def hitmetal():
	"""A round on armour plate."""
	v = R.uniform; a = zeros(0.42); add(a, blast(0.0005), 1.1); add(a, modes(0.42, plate(v(620, 980), 12, v(0.16, 0.30), 0.93)), 0.36); add(a, decay(bp(noise(0.03), 3800, 0.7), 0.018), 1.2); add(a, decay(tone(0.09, 170), 0.07), 0.6); add(a, grains(0.22, 150, 4500, 11000, (0.001, 0.004), lambda t: math.exp(-t * 16)), 0.35); return fade(norm(clip(a, 1.6), 0.9), 0.05)
def armour(): # the same, felt from outside: duller, heavier
	v = R.uniform; a = zeros(0.30); add(a, blast(0.0008), 0.9); add(a, modes(0.3, plate(v(330, 460), 10, v(0.09, 0.15), 0.90)), 0.42); add(a, decay(lp(noise(0.06), 1800), 0.045), 1.3); add(a, decay(tone(0.12, lambda t: 95 + 90 * math.exp(-t * 50)), 0.10), 0.9); add(a, grains(0.16, 130, 5000, 11000, (0.001, 0.003), lambda t: math.exp(-t * 20)), 0.30); return fade(norm(clip(a, 1.8), 0.9), 0.05)
def hitstone(): v = R.uniform; a = zeros(0.42); add(a, blast(0.0004), 1.2); add(a, decay(bp(noise(0.06), v(2100, 3000), 0.6), 0.04), 1.6); add(a, decay(lp(noise(0.08), 600), 0.06), 1.3); add(a, grains(0.38, 170, 1500, 6500, (0.002, 0.008), lambda t: math.exp(-((t - 0.10) / 0.12) ** 2)), 0.55); return fade(norm(clip(a, 1.6), 0.85), 0.05)
def hitearth(): v = R.uniform; a = zeros(0.36); add(a, decay(lp(noise(0.12), v(520, 760)), 0.085, 0.0006), 2.2); add(a, decay(tone(0.1, lambda t: 80 + 90 * math.exp(-t * 60)), 0.07), 0.9); add(a, grains(0.32, 230, 1200, 5000, (0.002, 0.009), lambda t: math.exp(-((t - 0.09) / 0.11) ** 2)), 0.40); return fade(norm(clip(a, 1.5), 0.8), 0.05)
def hitsnow(): a = zeros(0.26); add(a, decay(lp(noise(0.12), 900), 0.08, 0.001), 2.0); add(a, decay(bp(noise(0.2), 2600, 0.8), 0.14, 0.006), 0.8); return fade(norm(a, 0.7), 0.05)
def ricochet():
	f = R.uniform(2300, 3900); s = R.uniform(0.45, 0.75); k = R.uniform(2.6, 4.2); a = tone(s, lambda t: f * math.exp(-t * k) + 420); b = tone(s, lambda t: (f * math.exp(-t * k) + 420) * 1.51, 0.3); w = R.uniform(24, 46); o = [(x + 0.45 * y) * (0.72 + 0.28 * math.sin(TAU * w * i / SR)) for i, (x, y) in enumerate(zip(a, b))]
	o = shape(o, [(0, 0.0), (0.012, 1.0), (s * 0.4, 0.45), (s, 0.0)]); add(o, shape(sweep(noise(s), lambda t: 2.2 * f * math.exp(-t * k) + 600, "bp", 3.0), [(0, 0.0), (0.01, 1.0), (s, 0.0)]), 0.8); add(o, blast(0.0004), 0.6); return norm(o, 0.6)
def snap(): # a round going past the ear: its own little shock wave, then torn air
	a = zeros(0.22); add(a, blast(0.00016), 1.4); add(a, blast(0.00016), -0.9, 0.00055); add(a, decay(hp(noise(0.05), 3000), 0.028), 0.6); add(a, shape(sweep(noise(0.2), lambda t: 5200 * math.exp(-t * 12) + 700, "bp", 1.4), [(0, 0.2), (0.02, 1.0), (0.2, 0)]), 0.7, 0.002); return norm(clip(a, 1.6), 0.8)
def brass_(shell=False):
	v = R.uniform; a = zeros(0.8); t = 0.0; g = 1.0; f = v(3900, 5200) if not shell else v(1100, 1500)
	for i in range(R.randint(3, 5)):
		add(a, modes(0.22, plate(f * v(0.97, 1.03), 7 if not shell else 5, (0.13 if not shell else 0.03) * v(0.7, 1.2), 0.82, 0.05)), g, t); add(a, decay(bp(noise(0.006), 6000 if not shell else 1900, 0.8), 0.005), g * 0.6, t); t += v(0.055, 0.13) * (1.0 - i * 0.14); g *= v(0.42, 0.66)
	return fade(norm(a, 0.6), 0.1)
def clang():
	v = R.uniform; f = v(210, 420); a = zeros(1.0); add(a, modes(1.0, plate(f, 13, v(0.45, 0.8), 0.90)), 0.6); add(a, modes(0.3, plate(f * 5.3, 6, 0.12, 0.8)), 0.25); add(a, decay(lp(noise(0.05), 2500), 0.035), 1.0); add(a, decay(tone(0.1, 110), 0.08), 0.7)
	if R.random() < 0.7: add(a, modes(0.6, plate(f * v(1.02, 1.1), 11, 0.3, 0.88)), 0.22, v(0.08, 0.17))
	return fade(norm(clip(a, 1.5), 0.9), 0.15)

# ------------------------------------------------------------------ handling a weapon
def mag_out(): a = zeros(0.42); add(a, clack(2600, 0.035, 0.5)); add(a, shape(bp(noise(0.16), 2400, 0.8), [(0, 0.2), (0.05, 1), (0.16, 0)]), 0.42, 0.02); add(a, clack(1100, 0.07, 0.6), 1.0, 0.13); add(a, decay(lp(noise(0.06), 700), 0.05), 0.7, 0.13); return norm(clip(a, 1.3), 0.7)
def mag_in(): a = zeros(0.42); add(a, shape(bp(noise(0.09), 2000, 0.8), [(0, 0.1), (0.07, 1), (0.09, 0)]), 0.35); add(a, clack(850, 0.09, 1.0), 1.0, 0.085); add(a, decay(lp(noise(0.07), 900), 0.055), 1.5, 0.085); add(a, clack(2900, 0.035, 0.55), 1.0, 0.108); add(a, decay(tone(0.08, 130), 0.06), 0.7, 0.085); return norm(clip(a, 1.6), 0.85)
def bolt_(): a = zeros(0.42); add(a, clack(1900, 0.05, 0.6)); add(a, shape(bp(noise(0.08), 3100, 0.9), [(0, 1), (0.08, 0.3)]), 0.30, 0.006); add(a, clack(1350, 0.10, 1.1), 1.0, 0.078); add(a, clack(3300, 0.05, 0.5), 1.0, 0.082); add(a, decay(lp(noise(0.05), 1500), 0.04), 1.1, 0.078); return norm(clip(a, 1.6), 0.85)
def reload_(): a = zeros(1.0); add(a, mag_out(), 0.8); add(a, mag_in(), 1.0, 0.42); add(a, bolt_(), 0.9, 0.74); return norm(a, 0.8)
def draw(): a = zeros(0.4); add(a, shape(bp(noise(0.22), 1500, 0.6), [(0, 0), (0.08, 1), (0.22, 0)]), 0.7); add(a, servo(0.22, 240, 380, 0.22), 1.0, 0.02); add(a, clack(1700, 0.05, 0.35), 1.0, 0.15); add(a, clack(2500, 0.035, 0.25), 1.0, 0.21); return norm(a, 0.5)
def aim(up): a = zeros(0.2); add(a, servo(0.12, 300 if up else 460, 480 if up else 280, 0.35)); add(a, shape(bp(noise(0.1), 1900, 0.7), [(0, 0), (0.04, 1), (0.1, 0)]), 0.35); add(a, clack(3000, 0.022, 0.18), 1.0, 0.085); return norm(a, 0.34)
def empty(): a = zeros(0.12); add(a, clack(3100, 0.025, 0.8)); add(a, clack(2100, 0.03, 0.5), 1.0, 0.016); return norm(a, 0.55)
def swing(): s = 0.36; a = shape(sweep(noise(s), lambda t: 260 + 1500 * math.sin(min(1.0, t / 0.26) * math.pi) ** 2, "bp", 1.1), [(0, 0), (0.14, 1.0), (0.36, 0)]); add(a, servo(0.2, 190, 420, 0.18)); return norm(a, 0.7)
def melee(): a = zeros(0.55); add(a, blast(0.0016), 1.2); add(a, modes(0.5, plate(R.uniform(270, 380), 12, 0.22, 0.88)), 0.5); add(a, decay(lp(noise(0.12), 1500), 0.08), 1.6); add(a, decay(tone(0.2, lambda t: 62 + 110 * math.exp(-t * 40)), 0.16), 1.3); add(a, grains(0.3, 130, 2500, 9000, (0.001, 0.005), lambda t: math.exp(-t * 11)), 0.4, 0.01); return fade(norm(clip(a, 2.2), 0.95), 0.08)
def bonk(): # forty centimetres of rubber on a steel skull
	a = zeros(0.95); f = R.uniform(150, 175); add(a, decay(tone(0.4, lambda t: f * (0.72 + 0.5 * math.exp(-t * 30.0))), 0.30, 0.001), 1.6); add(a, decay(tone(0.3, lambda t: f * 2.32 * (0.8 + 0.3 * math.exp(-t * 30.0))), 0.15, 0.001), 0.6); add(a, decay(lp(noise(0.06), 900), 0.045, 0.001), 2.0); add(a, modes(0.9, plate(R.uniform(470, 560), 9, 0.65, 0.72)), 0.22, 0.004); add(a, blast(0.003), 0.6); return fade(norm(clip(a, 1.9), 0.97), 0.1)
def block(): # the same rubber on a handle held across: short, dull, with the arms behind it giving way
	a = zeros(0.5); f = R.uniform(105, 125); add(a, decay(tone(0.22, lambda t: f * (0.75 + 0.45 * math.exp(-t * 36.0))), 0.13, 0.001), 1.5); add(a, decay(lp(noise(0.05), 1300), 0.034, 0.0008), 1.9); add(a, modes(0.4, plate(R.uniform(300, 360), 8, 0.16, 0.70)), 0.30, 0.002); add(a, servo(0.16, 330, 190, 0.20), 1.0, 0.03); return fade(norm(clip(a, 1.8), 0.9), 0.06)
def m_slam(): # nine kilos of steel on a robot: the shell caves in, and what is left of it rings
	a = zeros(1.1); v = R.uniform; f = v(74, 88); add(a, blast(0.0022), 1.5); add(a, decay(tone(0.5, lambda t: f * (0.70 + 1.5 * math.exp(-t * 34.0))), 0.30, 0.001), 1.8); add(a, decay(lp(noise(0.10), v(1300, 1700)), 0.060, 0.0008), 2.0); add(a, modes(1.0, plate(v(168, 205), 12, 0.42, 0.84)), 0.40, 0.002); add(a, modes(0.5, plate(v(690, 860), 9, 0.17, 0.80)), 0.24, 0.003)
	add(a, grains(0.34, 90, 1400, 6200, (0.002, 0.010), lambda t: math.exp(-t * 10)), 0.42, 0.012); return fade(norm(clip(a, 2.1), 0.97), 0.12)
def m_clank(): # the same head on a steel handle held across
	a = zeros(0.8); v = R.uniform(0.95, 1.06); add(a, blast(0.0012), 1.2); add(a, decay(lp(noise(0.04), 2600), 0.026, 0.0006), 1.6); add(a, modes(0.75, plate(R.uniform(395, 470), 12, 0.34, 0.88)), 0.50, 0.001); add(a, modes(0.5, [[1510 * v, 0.24, 1.0], [2380 * v, 0.17, 0.6], [3920 * v, 0.10, 0.35]]), 0.26, 0.001)
	add(a, decay(tone(0.18, lambda t: 78 + 95 * math.exp(-t * 40)), 0.12), 1.2); add(a, servo(0.16, 330, 190, 0.18), 1.0, 0.03); return fade(norm(clip(a, 1.7), 0.92), 0.12)
def m_slash(): # a burning blade going round: air torn, and the current in it leaning into the turn
	s = 0.42; v = R.uniform(0.94, 1.07); a = shape(sweep(noise(s), lambda t: 700 + 3300 * math.sin(min(1.0, t / 0.28) * math.pi) ** 2, "bp", 0.9), [(0, 0), (0.13, 1.0), (0.20, 0.7), (s, 0)])
	h = tone(s, lambda t: (92 + 78 * math.sin(min(1.0, t / 0.30) * math.pi)) * v, 0, saw); add(a, shape(lp(h, 1500), [(0, 0.25), (0.14, 1.0), (s, 0)]), 0.42); add(a, shape(arc(s, 60, 0.5), [(0, 0.2), (0.14, 1.0), (s, 0)]), 0.22); return fade(norm(clip(a, 1.3), 0.50), 0.06)
def m_cut(): # it goes in hot: a crack, a hiss, and drops of what was armour
	a = zeros(0.8); v = R.uniform; add(a, blast(0.0008), 1.3); add(a, decay(bp(noise(0.05), v(2700, 3500), 0.7), 0.030), 1.7); add(a, shape(hp(noise(0.5), 3600), [(0, 0), (0.012, 1.0), (0.10, 0.42), (0.5, 0)]), 0.42, 0.004); add(a, arc(0.30, 110, 0.8), 0.40, 0.006)
	add(a, modes(0.5, plate(v(820, 1010), 9, 0.17, 0.85)), 0.26, 0.002); add(a, decay(tone(0.2, lambda t: 66 + 150 * math.exp(-t * 36)), 0.14), 1.3); add(a, grains(0.5, 60, 2200, 7800, (0.002, 0.009), lambda t: math.exp(-t * 5)), 0.24, 0.05); return fade(norm(clip(a, 1.9), 0.95), 0.12)
def m_clash(): # current meets current: a flat bang, both of them ring and spit
	a = zeros(0.9); v = R.uniform(0.96, 1.05); add(a, blast(0.0008), 1.3); add(a, decay(bp(noise(0.04), 4200, 0.7), 0.022), 1.5); add(a, modes(0.8, [[873 * v, 0.34, 1.0], [881 * v, 0.30, 0.7], [2140 * v, 0.22, 0.55], [3870 * v, 0.13, 0.35]]), 0.42, 0.001); add(a, arc(0.42, 130, 0.9), 0.46, 0.004)
	add(a, decay(lp(tone(0.35, lambda t: 118 + 40 * math.exp(-t * 9), 0, saw), 1400), 0.24), 0.50); add(a, decay(tone(0.16, lambda t: 80 + 130 * math.exp(-t * 40)), 0.11), 1.0); return fade(norm(clip(a, 1.7), 0.92), 0.14)
def m_fall(): # something heavy coming down from a long way up: the air it pushes along, and a whistle that drops as it gets near
	s = 2.35; a = shape(sweep(noise(s), lambda t: 380 + 1500 * (t / s) ** 2.4, "bp", 0.7), [(0, 0), (0.5, 0.18), (1.6, 0.6), (2.15, 1.0), (2.25, 0.2), (s, 0)]); add(a, shape(tone(s, lambda t: 1500 - 900 * (t / s) ** 1.6 + 14 * math.sin(TAU * 9 * t)), [(0, 0), (0.6, 0.16), (2.0, 0.42), (2.2, 0.0), (s, 0)]), 0.22)
	add(a, shape(lp(noise(s), 210), [(0, 0), (1.2, 0.3), (2.15, 1.0), (2.25, 0.2), (s, 0)]), 1.6); return fade(norm(clip(a, 1.3), 0.85), 0.05)
def skid(): # a hundred kilos on rubber and grit, going one way and wanting the other
	v = R.uniform; d = v(0.30, 0.38); f = v(1500, 1900); a = zeros(d + 0.10); add(a, shape(sweep(noise(d), lambda t: f * math.exp(-t * 3.4) + 260, "bp", 1.5), [(0, 0), (0.025, 1.0), (d * 0.45, 0.65), (d, 0)]), 1.0); add(a, shape(lp(noise(d), 420), [(0, 0), (0.02, 1.0), (d, 0)]), 0.8)
	add(a, grains(d, 150, 700, 4600, (0.002, 0.012), lambda t: math.exp(-t * 6)), 0.55, 0.01); w = v(29, 36); add(a, [x * (0.55 + 0.45 * math.sin(TAU * w * i / SR)) for i, x in enumerate(shape(bp(noise(d), 780, 3.5), [(0, 0), (0.05, 1.0), (d, 0)]))], 0.7); return fade(norm(clip(a, 1.4), 0.85), 0.06)
def crunch(): # a spine: one deep blow, then everything along it giving way in turn
	v = R.uniform; a = zeros(1.0); add(a, blast(0.0024), 1.6); add(a, decay(tone(0.6, lambda t: 46 * (0.8 + 1.7 * math.exp(-t * 26.0))), 0.36, 0.001), 2.0); add(a, decay(lp(noise(0.12), 1500), 0.07, 0.0008), 1.7)
	for i in range(7): add(a, modes(0.22, plate(v(260, 900), 8, v(0.05, 0.13), 0.88)), 0.75 * 0.86 ** i, 0.014 + i * v(0.018, 0.027)); add(a, decay(bp(noise(0.03), v(1400, 3800), 0.8), 0.016), 0.9 * 0.86 ** i, 0.014 + i * 0.022)
	add(a, grains(0.5, 110, 1200, 6000, (0.002, 0.012), lambda t: math.exp(-t * 7)), 0.5, 0.03); add(a, servo(0.45, 300, 70, 0.10, 0.6), 1.0, 0.10); return fade(norm(clip(a, 2.3), 0.97), 0.12)
def kit(): # a new limb: it goes in, turns, and locks
	a = zeros(0.9); v = R.uniform; add(a, decay(lp(noise(0.05), 1800), 0.03, 0.0008), 1.2, 0.0); add(a, modes(0.4, plate(430, 9, 0.12, 0.82)), 0.6, 0.002); add(a, servo(0.34, 210, 640, 0.40), 1.0, 0.09); add(a, decay(bp(noise(0.03), 2600, 0.8), 0.016), 1.3, 0.44); add(a, modes(0.4, plate(620, 9, 0.16, 0.84)), 0.8, 0.442); add(a, decay(tone(0.25, lambda t: 62 + 90 * math.exp(-t * 36)), 0.16, 0.001), 1.2, 0.44); return fade(norm(clip(a, 1.6), 0.85), 0.10)
def m_thud(): # and there it is
	a = zeros(2.2); v = R.uniform; f = v(44, 50); add(a, blast(0.004), 1.6); add(a, decay(tone(0.9, lambda t: f * (0.72 + 1.7 * math.exp(-t * 20.0))), 0.55, 0.001), 2.0); add(a, decay(lp(noise(0.30), v(620, 820)), 0.16, 0.001), 2.2); add(a, modes(1.6, plate(v(112, 132), 13, 0.70, 0.86)), 0.36, 0.004); add(a, modes(0.7, plate(v(420, 520), 9, 0.22, 0.82)), 0.18, 0.006)
	add(a, grains(1.5, 70, 500, 4200, (0.003, 0.018), lambda t: math.exp(-t * 3.2)), 0.55, 0.05); add(a, shape(hp(noise(1.6), 2600), [(0, 0), (0.25, 0.10), (0.6, 0.30), (1.6, 0)]), 0.12, 0.3); return fade(norm(clip(a, 2.2), 0.97), 0.3)
def glint(): # a blow about to land, for the ear: thin, high and over at once
	a = zeros(0.3); add(a, modes(0.28, [[4180, 0.06, 1.0], [6270, 0.045, 0.5], [2790, 0.05, 0.35]]), 0.6); return fade(norm(a, 0.5), 0.05)
def parry(): # steel meets the handle square on and rings; the blow goes back where it came from
	a = zeros(1.1); v = R.uniform(0.97, 1.03); add(a, blast(0.0012), 1.1); add(a, decay(bp(noise(0.03), 5200, 0.8), 0.016), 1.5); add(a, modes(1.0, [[1180 * v, 0.55, 1.0], [1187 * v, 0.50, 0.7], [2790 * v, 0.38, 0.55], [4630 * v, 0.22, 0.35], [6900 * v, 0.12, 0.2]]), 0.55); add(a, decay(tone(0.16, lambda t: 90 + 170 * math.exp(-t * 40)), 0.11), 1.0); add(a, decay(lp(noise(0.05), 1100), 0.03), 1.0); return fade(norm(clip(a, 1.5), 0.92), 0.2)
def pop(): # the neck seal lets go and a spring follows
	a = zeros(0.95); add(a, blast(0.0022), 1.6); add(a, decay(tone(0.14, lambda t: 210 + 520 * min(1.0, t / 0.06)), 0.10, 0.001), 1.1); add(a, shape(hp(noise(0.4), 1700), [(0, 1), (0.05, 0.6), (0.4, 0)]), 0.42, 0.004); add(a, modes(0.5, plate(780, 10, 0.26, 0.88)), 0.34, 0.003)
	z = tone(0.8, lambda t: 260 + 70 * math.sin(TAU * 21 * t) * math.exp(-t * 4) + 90 * t); y = tone(0.8, lambda t: 782 + 190 * math.sin(TAU * 21 * t) * math.exp(-t * 4) + 210 * t); add(a, decay([p + 0.4 * q for p, q in zip(z, y)], 0.75, 0.004), 0.30, 0.03); return fade(norm(clip(a, 1.7), 0.95), 0.1)
def boing(): z = tone(0.8, lambda t: 190 + 70 * math.sin(TAU * 15 * t) * math.exp(-t * 3) + 60 * t); y = tone(0.8, lambda t: 575 + 200 * math.sin(TAU * 15 * t) * math.exp(-t * 3) + 160 * t); a = decay([p + 0.45 * q for p, q in zip(z, y)], 0.8, 0.003); add(a, modes(0.4, plate(1300, 6, 0.2, 0.8)), 0.2); return fade(norm(a, 0.7), 0.1)
def bounce(): a = zeros(0.2); add(a, modes(0.2, plate(R.uniform(900, 1250), 8, 0.09, 0.85)), 0.8); add(a, decay(lp(noise(0.04), 1300), 0.03), 1.0); add(a, decay(tone(0.05, 190), 0.04), 0.6); return norm(clip(a, 1.4), 0.7)

# ------------------------------------------------------------------ jets, shields, current
def jet(sec, f0, f1, g=1.0): a = zeros(sec); add(a, shape(sweep(noise(sec), lambda t: f0 + (f1 - f0) * (t / sec), "bp", 0.7), [(0, 0), (0.02, 1.0), (sec * 0.4, 0.6), (sec, 0)]), 1.6); add(a, shape(lp(noise(sec), 210), [(0, 0), (0.02, 1.0), (sec, 0)]), 3.2); add(a, blast(0.002), 0.7); add(a, shape(tone(sec, lambda t: 420 + 900 * t / sec), [(0, 0), (0.03, 1), (sec, 0)]), 0.10); return fade(norm(clip(a, 1.9), 0.9 * g), 0.05)
def arc(sec, rate, g=1.0): # current jumping about
	a = zeros(sec); t = 0.0
	while t < sec: l = R.uniform(0.006, 0.05); z = [x * (1.0 if saw(i / SR * R.choice((60, 120, 180))) > -0.2 else 0.1) for i, x in enumerate(noise(l))]; add(a, decay(hp(z, R.uniform(900, 3200)), l), R.uniform(0.3, 1.0), t); add(a, blast(0.00015), R.uniform(0.2, 0.9), t); t += R.expovariate(rate)
	return gain(a[:int(sec * SR)], g)
def shield_hit(): v = R.uniform(0.94, 1.06); a = zeros(0.32); add(a, decay(tone(0.3, lambda t: (1150 + 1500 * math.exp(-t * 60)) * v), 0.14), 0.42); add(a, modes(0.3, [[x * v, 0.18, 0.5] for x in (1730, 2610, 3980, 5470)]), 0.40); add(a, arc(0.12, 90), 0.55); add(a, decay(tone(0.1, 140), 0.08), 0.7); return fade(norm(clip(a, 1.5), 0.8), 0.05)
def shield_down():
	a = zeros(1.2); add(a, blast(0.0012), 1.0); add(a, arc(0.5, 60), 0.6); add(a, shape(tone(1.0, lambda t: 920 * math.exp(-t * 2.6) + 55, 0, saw), [(0, 0.7), (0.2, 0.5), (1.0, 0)]), 0.30)
	for _ in range(26): add(a, modes(0.3, [[R.uniform(2400, 9000), R.uniform(0.05, 0.22), 1.0]]), R.uniform(0.03, 0.14), abs(R.gauss(0.03, 0.12)))
	return fade(norm(clip(lp(a, 9500), 1.6), 0.9), 0.2)
def shield_up(): s = 1.15; a = shape(tone(s, lambda t: 120 + 330 * (t / s) ** 1.6), [(0, 0), (0.8, 0.8), (1.0, 1.0), (s, 0)]); b = shape(tone(s, lambda t: (120 + 330 * (t / s) ** 1.6) * 3.01), [(0, 0), (1.0, 1.0), (s, 0)]); o = [x * 0.6 + y * 0.22 for x, y in zip(a, b)]; add(o, shape(sweep(noise(s), lambda t: 600 + 5200 * (t / s) ** 2, "bp", 3.0), [(0, 0), (1.0, 1.0), (s, 0)]), 0.35); add(o, modes(0.5, [[1320, 0.4, 0.5], [1980, 0.35, 0.4], [2637, 0.3, 0.3]]), 0.35, 0.98); return fade(norm(o, 0.7), 0.1)
def stun(): a = arc(1.1, 45, 0.9); add(a, blast(0.003), 1.4); add(a, shape(tone(1.1, lambda t: 1800 * math.exp(-t * 3.5) + 60, 0, saw), [(0, 0.8), (0.3, 0.4), (1.1, 0)]), 0.4); add(a, decay(tone(0.6, lambda t: 42 + 90 * math.exp(-t * 16)), 0.4), 1.0); return fade(norm(clip(a, 2.0), 0.95), 0.2)
def hurt(): a = zeros(0.38); add(a, armour(), 1.0); add(a, decay(tone(0.3, lambda t: 58 + 70 * math.exp(-t * 26)), 0.22), 1.2); add(a, arc(0.13, 80), 0.32, 0.01); return fade(norm(clip(a, 1.9), 0.9), 0.05)

def coil(): # a rail discharging: a real rifle's crack slowed down, the current that drove it, and the air closing behind the slug
	sec = 1.6; a = squash(cut(*MN[SHOT % 4], sec, 0, 0.66), 0.60, 0.012); a = norm(shape(a, [(0, 1.0), (0.08, 0.8), (0.25, 0.35), (sec, 0.05)]), 1.0); e = norm(squash(echo(*MNM[SHOT % 3], sec, 0, 0.72), 0.42, 0.05), 1.0); add(a, shape(e, [(0, 0), (0.02, 1.0), (0.7, 0.5), (sec, 0.0)]), 0.5)
	add(a, arc(0.16, 110), 0.55); add(a, shape(tone(0.6, lambda t: 3400 * math.exp(-t * 13) + 118), [(0, 0.9), (0.05, 0.6), (0.6, 0.0)]), 0.42); add(a, lp(shape(tone(0.7, lambda t: 118 - 40 * t, 0, saw), [(0, 0.8), (0.2, 0.45), (0.7, 0.0)]), 1500), 0.30); add(a, decay(tone(0.7, lambda t: 38 + 120 * math.exp(-t * 24)), 0.45, 0.001), 0.95)
	a = clip(a, 2.4); add(a, modes(1.2, [[f, t, 0.5] for f, t in ((1187, 1.0), (1779, 0.8), (2963, 0.6), (4211, 0.4))]), 0.05, 0.01); return fade(norm(a[:int(sec * SR)], 0.97), 0.3)
def coil_tap(): a = squash(cut(*PP[SHOT % 4], 0.36, 0, 0.9), 0.5, 0.010); add(a, arc(0.06, 160), 0.45); add(a, decay(tone(0.2, lambda t: 1500 * math.exp(-t * 22) + 150), 0.12), 0.5); return fade(norm(clip(a, 1.8), 0.85), 0.05)
def pulse(): v = R.uniform(0.92, 1.08); a = arc(0.13, 150, 0.9); add(a, blast(0.0003), 0.9); add(a, decay(tone(0.16, lambda t: (640 + 1700 * math.exp(-t * 70)) * v), 0.10), 0.7); add(a, decay(tone(0.1, 118 * v), 0.09), 0.9); add(a, decay(bp(noise(0.15), 2600, 0.7), 0.06), 0.8); return fade(norm(clip(a, 2.0), 0.9), 0.03)
def pulse_idle(): return fade(norm(arc(0.15, 28), 0.5), 0.03)
def chrono(): v = R.uniform(0.95, 1.05); a = squash(cut(*G12[SHOT % 4], 0.6, 0, 0.72), 0.5, 0.012); add(a, decay(tone(0.4, lambda t: (92 + 420 * math.exp(-t * 28)) * v), 0.26), 1.3); add(a, decay(tone(0.3, lambda t: (640 + 900 * math.exp(-t * 30)) * v), 0.15), 0.4); add(a, decay(bp(noise(0.2), 900, 0.6), 0.12), 1.5); a = clip(a, 2.0); add(a, valley(0.55, 2400, 400, 0.5), 0.14, 0.01); return fade(norm(a, 0.93), 0.1)
def chrono_hit(): a = zeros(0.8); add(a, decay(lp(noise(0.2), 1200), 0.12), 1.6); add(a, shape(tone(0.75, lambda t: 230 - 150 * t + 60 * math.sin(TAU * (26 - 22 * t) * t)), [(0, 1), (0.15, 0.45), (0.75, 0)]), 0.6); add(a, arc(0.3, 50), 0.3); add(a, decay(tone(0.3, lambda t: 50 + 90 * math.exp(-t * 20)), 0.25), 1.0); return fade(norm(clip(a, 1.7), 0.9), 0.1)
def gravity(): a = gain(squash(cut(*G12M[SHOT % 3], 1.0, 0, 0.55), 0.4, 0.03), 0.6); add(a, decay(tone(0.8, lambda t: 34 + 190 * math.exp(-t * 11)), 0.6), 1.6); add(a, shape(sweep(noise(0.6), lambda t: 3000 * math.exp(-t * 9) + 140, "bp", 1.0), [(0, 1), (0.6, 0)]), 1.2); add(a, blast(0.0015), 0.9); add(a, shape(tone(0.7, lambda t: 260 - 170 * t + 24 * math.sin(TAU * 31 * t)), [(0, 0.8), (0.7, 0)]), 0.3); return fade(norm(clip(a, 1.9), 0.95), 0.2)
def well(): s = 1.5; a = shape(tone(s, lambda t: 41 + 30 * (t / s) ** 2), [(0, 0), (0.08, 0.8), (1.3, 1.0), (s, 0)]); add(a, shape(tone(s, lambda t: 88 + 300 * (t / s) ** 3 + 9 * math.sin(TAU * 7 * t)), [(0, 0), (0.1, 0.5), (1.4, 1.0), (s, 0)]), 0.5); add(a, shape(sweep(noise(s), lambda t: 200 + 2600 * (t / s) ** 2, "bp", 1.6), [(0, 0.1), (1.4, 1.0), (s, 0)]), 0.9); return fade(norm(clip(a, 1.6), 0.9), 0.04)
def implode(): a = r_boom(1.12, 0, 2.6); add(a, shape(tone(0.8, lambda t: 1500 * math.exp(-t * 5) + 60, 0, saw), [(0, 0.8), (0.8, 0)]), 0.18); return fade(norm(clip(a, 1.4), 0.97), 0.4)
def vent(): s = 1.5; a = shape(sweep(noise(s), lambda t: 6200 * math.exp(-t * 1.5) + 700, "bp", 0.6), [(0, 0), (0.03, 1.0), (0.4, 0.55), (s, 0)]); add(a, shape(tone(s, lambda t: 380 - 210 * t / s, 0, saw), [(0, 0.5), (0.5, 0.2), (s, 0)]), 0.10); add(a, clack(900, 0.12, 0.6)); add(a, clack(1500, 0.08, 0.4), 1.0, 0.09); add(a, grains(s, 28, 3000, 8000, (0.002, 0.006), lambda t: 0.3 + t), 0.35); return fade(norm(clip(a, 1.4), 0.85), 0.2)

# ------------------------------------------------------------------ what the visor and the menu say: struck glass and wood, no buzzers
def bar(f, t=0.5, g=1.0): return gain(modes(t * 1.2, [[f, t, 1.0], [f * 2.756, t * 0.45, 0.32], [f * 5.404, t * 0.22, 0.14]], 0.0004), g)
def tune(seq, stepx, t, to, soft=5200):
	a = zeros(len(seq) * stepx + t * 1.3)
	for i, f in enumerate(seq):
		for q in (f if isinstance(f, (list, tuple)) else [f]):
			if q: add(a, bar(q, t), 1.0, i * stepx)
	return fade(norm(lp(a, soft), to), 0.1)
# The menu: a drum machine wired to a terminal. Every press is a hit (skin, stick, a tick of hat) with a chirp of data on top of it.
def crush(a, levels=20, hold=4):
	"""Few steps up and down and few in time: the grain of an old converter."""
	o = []; q = 0.0
	for i, x in enumerate(a):
		if i % hold == 0: q = round(x * levels) / levels
		o.append(q)
	return o
def chirp(f0, f1, t, ratio=1.41, index=2.4):
	"""One FM blip that falls or climbs from f0 to f1: metallic at the first instant, a clean tone right after."""
	o = []; p = q = 0.0; n = int(t * 1.6 * SR)
	for i in range(n): x = i / SR; f = f1 + (f0 - f1) * math.exp(-x * 60.0); p += TAU * f / SR; q += TAU * f * ratio / SR; o.append(math.sin(p + index * math.exp(-x * 85.0) * math.sin(q)))
	return decay(o, t, 0.0004)
def tapped(f0, f1, t=0.034, skin=1.0, hat=1.0, low=(260, 118)):
	a = zeros(0.16); add(a, lp(crush(chirp(f0, f1, t)), 6800), 0.62); add(a, decay(clip(tone(0.09, lambda x: low[1] + (low[0] - low[1]) * math.exp(-x * 75.0)), 1.8), 0.050, 0.0005), 0.85 * skin); add(a, decay(bp(noise(0.02), 1900, 0.7), 0.009, 0.0002), 0.7 * skin); add(a, decay(hp(noise(0.03), 7200), 0.012, 0.0002), 0.16 * hat); return a
def rattle(seq, stepx, to, end=None):
	a = zeros(len(seq) * stepx + 0.40)
	for i, q in enumerate(seq):
		if q: add(a, tapped(*q), 1.0, i * stepx)
	if end: add(a, end, 1.0, len(seq) * stepx)
	return fade(norm(clip(a, 1.3), to), 0.05)
def u_move(): f = [640, 720, 580, 810][SHOT % 4]; return fade(norm(tapped(f * 1.5, f, 0.026, 0.8, 1.0), 0.80), 0.02)
def u_ok(): return rattle([(900, 620, 0.030, 1.2), (1500, 1240, 0.052, 0.5, 1.6)], 0.052, 0.86)
def u_back(): return rattle([(1050, 820, 0.026, 0.6), (560, 400, 0.046, 1.3, 0.6, (230, 88))], 0.052, 0.86)
def u_deny(): b = lambda: decay(lp(crush(tone(0.09, 98, 0, saw), 8, 6), 2400), 0.09, 0.001); a = zeros(0.34); add(a, tapped(300, 180, 0.03, 1.4, 0.3, (200, 74)), 0.9); add(a, b(), 0.55); add(a, tapped(250, 150, 0.03, 1.4, 0.3, (190, 70)), 0.9, 0.095); add(a, b(), 0.55, 0.095); return fade(norm(clip(a, 1.6), 0.82), 0.04)
def u_buy(): z = zeros(0.4); add(z, slam(210, 58, 0.16), 0.9); add(z, decay(bp(noise(0.12), 2100, 0.6), 0.09, 0.0006), 0.5); add(z, crush(chirp(1500, 1320, 0.16, 2.0, 1.2), 40, 2), 0.35); return rattle([(700, 520, 0.022, 0.5), (820, 660, 0.022, 0.3), (980, 780, 0.022, 0.5), (1160, 990, 0.022, 0.3)], 0.042, 0.88, z)
def hit(): a = zeros(0.10); add(a, decay(clip(tone(0.06, lambda t: 300 + 520 * math.exp(-t * 95)), 1.8), 0.045, 0.0005), 1.0); add(a, decay(bp(noise(0.02), 1500, 0.8), 0.010), 0.8); return fade(norm(a, 0.6), 0.02) # a knock on the glass
def hithead(): a = zeros(0.5); add(a, modes(0.45, [[2093, 0.40, 1.0], [3141, 0.32, 0.6], [5230, 0.18, 0.4], [7411, 0.10, 0.25]]), 0.8); add(a, decay(bp(noise(0.02), 4200, 1.0), 0.012), 1.0); return fade(norm(a, 0.7), 0.05)
def kill(): a = zeros(0.9); add(a, decay(tone(0.25, lambda t: 70 + 90 * math.exp(-t * 30)), 0.18), 1.4); add(a, bar(659, 0.6), 0.7, 0.01); add(a, bar(988, 0.7), 0.7, 0.075); add(a, decay(bp(noise(0.03), 2500, 0.8), 0.02), 0.8); return fade(norm(clip(a, 1.3), 0.8), 0.1)

# ------------------------------------------------------------------ loops
def seamless(a, x):
	"""Folds the last x seconds over the first, so the end runs into the beginning."""
	n = int(x * SR); o = a[:-n]
	for i in range(n): k = i / n; o[i] = o[i] * math.sqrt(k) + a[len(a) - n + i] * math.sqrt(1 - k)
	return o
def spin(): # six barrels and the motor that turns them, one second at full speed
	a = tone(1.0, 300, 0, saw); b = tone(1.0, 75, 0, saw); c = tone(1.0, 1201); o = [0.20 * x + 0.35 * y + 0.10 * z for x, y, z in zip(a, b, c)]; n = seamless(bp(noise(1.2), 1500, 0.8), 0.2); add(o, [x * (0.6 + 0.4 * math.sin(TAU * 25 * i / SR)) for i, x in enumerate(n)], 0.7); return norm(lp(o[:SR], 5200), 0.7)
def coil_up(): a = tone(1.0, 110); b = tone(1.0, 220, 0, saw); c = tone(1.0, 331); d = tone(1.0, 1760); return norm(lp([0.5 * w + 0.22 * x + 0.28 * y + 0.12 * z * (0.5 + 0.5 * math.sin(TAU * 22 * i / SR)) for i, (w, x, y, z) in enumerate(zip(a, b, c, d))], 4200), 0.7)
def chrono_up(): a = tone(1.0, 72); b = tone(1.0, 144, 0, saw); c = tone(1.0, 433); return norm(lp([(0.6 * x + 0.3 * y) * (0.65 + 0.35 * math.sin(TAU * 12 * i / SR)) + 0.15 * z for i, (x, y, z) in enumerate(zip(a, b, c))], 2600), 0.7)
def thermal(): # a steady jet of something very hot
	n = seamless(mul(bp(noise(1.25), 900, 0.5), wander(1.25, 30, 0.6, 1.0)), 0.25); h = seamless(hp(noise(1.25), 3500), 0.25); r = seamless(lp(noise(1.25), 160), 0.25); a = tone(1.0, 88, 0, saw); return norm(clip([1.5 * x + 0.30 * y + 2.6 * z + 0.14 * q for x, y, z, q in zip(n, h, r, a)], 1.6), 0.8)

def wind(sec, lo, hi, gust, body=0.5, whistle=0.0):
	k = wander(sec, 0.35, 0.0, 1.0); k2 = wander(sec, 1.3, 0.0, 1.0); g = lambda t: 0.72 * k(t) + 0.28 * k2(t)
	a = sweep(noise(sec), lambda t: lo + (hi - lo) * g(t), "bp", 0.55); a = mul(a, lambda t: (1.0 - gust) + gust * g(t) * 1.4); add(a, mul(lp(noise(sec), 120), lambda t: 0.4 + 0.6 * g(t)), body * 3.0)
	if whistle: add(a, mul(sweep(noise(sec), lambda t: 520 + 620 * g(t), "bp", 14.0), lambda t: g(t) ** 2), whistle * 4.0)
	return a[:int(sec * SR)]
def bird(kind):
	v = R.uniform
	if kind == 0: # a run of falling whistles
		a = []; f = v(2700, 3700)
		for i in range(R.randint(3, 6)): l = v(0.07, 0.13); a += shape(tone(l, lambda t: f * (1.12 - 0.35 * t / l)), [(0, 0), (l * 0.2, 1), (l, 0)]) + zeros(v(0.04, 0.08)); f *= v(0.96, 1.03)
		return a
	if kind == 1: # trill
		f = v(3600, 4900); l = v(0.4, 0.9); w = v(22, 34); return shape([x * (0.5 + 0.5 * math.sin(TAU * w * i / SR)) for i, x in enumerate(tone(l, lambda t: f + 380 * math.sin(TAU * w * t)))], [(0, 0), (l * 0.3, 1), (l, 0)])
	f = v(780, 1050); return shape(tone(0.24, lambda t: f + 120 * math.sin(math.pi * t / 0.24)), [(0, 0), (0.06, 1), (0.24, 0)]) + zeros(0.14) + shape(tone(0.34, lambda t: f * 0.86), [(0, 0), (0.05, 1), (0.34, 0)])
def far_(a, f): return lp(a, f)
def amb(kind, sec=22.0):
	"""Two channels of a place with nobody in it."""
	x = 2.0; s = sec + x; ch = []
	rnd = [(R.uniform(0.3, sec - 2.5), R.randrange(3), R.random(), R.uniform(0.10, 0.42)) for _ in range(26)]; birds = [bird(k) for _, k, _, _ in rnd]
	for c in range(2):
		if kind == "valley": a = gain(wind(s, 260, 900, 0.7, 0.35), 0.55); add(a, mul(bp(noise(s), 4200, 0.8), wander(s, 0.5, 0.15, 1.0)), 0.11) # leaves
		elif kind == "desert": a = gain(wind(s, 180, 1100, 0.85, 0.6, 0.10), 0.8); add(a, mul(hp(noise(s), 4200), lambda t, w=wander(s, 0.6, 0.0, 1.0): w(t) ** 2), 0.07)
		elif kind == "blizzard": a = gain(wind(s, 320, 1900, 0.75, 0.9, 0.22), 1.0); add(a, mul(hp(noise(s), 3000), wander(s, 1.4, 0.2, 1.0)), 0.13)
		elif kind == "fire": a = mul(lp(noise(s), 95), wander(s, 0.8, 0.45, 1.0)); a = gain(a, 5.0); add(a, wind(s, 140, 520, 0.6, 0.4), 0.5); add(a, grains(s, 9, 700, 3800, (0.002, 0.014)), 0.55)
		elif kind == "space": # a hull: air handling, a far reactor, plates ticking as they cool
			a = tone(s, 48.5 + c * 0.35); add(a, tone(s, 97.2 - c * 0.3), 0.35); a = gain(a, 0.30); add(a, mul(bp(noise(s), 420, 0.6), wander(s, 0.3, 0.6, 1.0)), 0.55); add(a, mul(lp(noise(s), 90), wander(s, 0.4, 0.5, 1.0)), 2.2)
			for _ in range(5): add(a, lp(modes(1.0, plate(R.uniform(240, 700), 8, 0.7, 0.8)), 1600), R.uniform(0.02, 0.06), R.uniform(1, sec - 2))
		elif kind == "rain": # rain on tin and stone, gutters, a city rolling by, and a bar a street away with the door shut
			a = mul(bp(noise(s), 5200, 0.35), wander(s, 0.4, 0.55, 1.0)); a = gain(a, 0.85); add(a, mul(bp(noise(s), 1500, 0.5), wander(s, 0.5, 0.5, 1.0)), 0.40); add(a, grains(s, 60, 1800, 6500, (0.002, 0.007)), 0.30); add(a, grains(s, 7, 500, 1500, (0.012, 0.035)), 0.22); add(a, mul(lp(noise(s), 130), wander(s, 0.25, 0.4, 1.0)), 2.4)
			t_ = 0.0; b_ = zeros(s)
			while t_ < s - 0.4: add(b_, decay(tone(0.30, lambda t: 52 + 40 * math.exp(-t * 40)), 0.14, 0.004), 1.0, t_); t_ += 24.0 / 44.0
			add(a, lp(b_, 110), 0.16 + 0.05 * c)
		elif kind == "aloft": # nothing below but weather: a wide wind, ropes that complain, and something hung in the trees that rings
			a = gain(wind(s, 200, 820, 0.75, 0.5, 0.05), 0.75); add(a, mul(bp(noise(s), 3900, 0.7), wander(s, 0.45, 0.05, 1.0)), 0.10)
			for f_, g_ in ((146.8, 0.05), (220.0, 0.035), (293.7, 0.02)): add(a, mul(tone(s, f_ + c * 0.4), wander(s, 0.22, 0.0, 1.0)), g_)
			for (at, _, p, g) in rnd[:15]: q = 587.3 * [1.0, 1.125, 1.25, 1.5, 1.6875, 2.0, 2.25][int(p * 6.99)]; side = p if c else 1 - p; add(a, modes(3.0, [[q, 2.6, 1.0], [q * 2.76, 1.1, 0.30], [q * 5.40, 0.4, 0.10]]), g * 0.16 * (0.3 + 0.7 * side), min(at, sec - 3.2))
			for (at, _, p, g) in rnd[20:]: add(a, bp(decay(tone(0.5, lambda t, p=p: 92 + 70 * p + 26 * math.sin(9 * t), 0, saw), 0.42, 0.10), 480, 1.6), g * 0.13, at)
		else: # quarantine: transformers, dripping, a fan with a bad bearing
			a = tone(s, 60, 0, saw); a = gain(lp(a, 420), 0.22); add(a, mul(bp(noise(s), 300, 0.6), lambda t: 0.75 + 0.25 * math.sin(TAU * 2.0 * t)), 0.9); add(a, mul(lp(noise(s), 100), wander(s, 0.4, 0.5, 1.0)), 2.0)
			for _ in range(9): q = R.uniform(1300, 2500); add(a, decay(tone(0.12, lambda t: q * (1 + 1.4 * t)), 0.07, 0.002), R.uniform(0.03, 0.12), R.uniform(0.5, sec - 1))
		if kind == "valley":
			for (at, _, p, g), b in zip(rnd, birds): w = lp(b, 1500 + 5200 * g * 2); side = p if c else 1 - p; add(a, w, g * 0.16 * (0.3 + 0.7 * side), at); add(a, lp(w, 1900), g * 0.05, at + 0.13 + 0.05 * c)
			i0 = tone(s, 4650 + c * 40); add(a, [q * max(0.0, math.sin(TAU * 17 * i / SR)) for i, q in enumerate(i0)], 0.012) # insects
		ch.append(seamless(a[:int(s * SR)], x))
	k = 0.55 / max(peak(ch[0]), peak(ch[1])); return [gain(ch[0], k), gain(ch[1], k)]
def stream(sec=8.0): # running water: a thousand small bubbles over a rush
	x = 1.0; s = sec + x; a = mul(bp(noise(s), 900, 0.45), wander(s, 2.5, 0.6, 1.0)); add(a, hp(noise(s), 2600), 0.18); t = 0.0
	while t < sec: f = R.uniform(420, 1900); l = R.uniform(0.02, 0.07); add(a, decay(tone(l, lambda q, f=f, l=l: f * (1.0 + 0.5 * q / l)), l * 1.1, 0.003), R.uniform(0.05, 0.4), t); t += R.expovariate(60)
	return norm(seamless(a[:int(s * SR)], x), 0.6)

# ------------------------------------------------------------------ recordings (all CC0, see snd/README.md); BONK_REC says where they were unpacked
import subprocess, array, functools
REC = os.environ.get("BONK_REC", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "dl"))
GUNLIB = "guns/x/Prepared SFX Library/"
@functools.lru_cache(maxsize=6)
def raw(path, ch, pitch):
	"""A whole recording, one channel (0 left, 1 right), played at another speed."""
	src = os.path.join(REC, path); i = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=sample_rate,channels", "-of", "csv=p=0", src], capture_output=True, text=True).stdout.strip().split(","); sr, n = int(i[0]), int(i[1])
	r = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-af", "pan=mono|c0=c%d,asetrate=%d,aresample=%d" % (min(ch, n - 1), int(sr * pitch), SR), "-f", "f32le", "-"], capture_output=True); a = array.array("f"); a.frombytes(r.stdout[:len(r.stdout) // 4 * 4])
	if not a: raise SystemExit("cannot read " + src)
	return a
def cut(path, at, sec, ch=0, pitch=1.0, snapto=True, lead=0.0006):
	"""sec seconds from about `at` (in the recording's own time), starting right on the attack, at full level."""
	a = raw(path, ch, pitch); i = max(0, int(at / pitch * SR))
	if snapto:
		w = a[max(0, i - int(0.02 * SR)):i + int(0.10 * SR)]; top = max(max(w), -min(w)) * 0.12; b = max(0, i - int(0.02 * SR)); i = next((b + k for k, x in enumerate(w) if abs(x) > top), i)
	i = max(0, i - int(lead * SR)); o = list(a[i:i + int(sec * SR)]); o += [0.0] * (int(sec * SR) - len(o)); return fade(norm(o, 1.0), min(0.03, sec * 0.2))
def squash(a, power, rel, floor=0.004):
	"""Turns the quiet up: level to the power (1 - power). rel: how quickly it lets go after a peak."""
	k = math.exp(-1.0 / (rel * SR)); e = 0.0; o = []; q = -power
	for x in a:
		v = abs(x); e = v if v > e * k else e * k; o.append(x * (e if e > floor else floor) ** q)
	return o
def echo(path, at, sec, ch, pitch):
	"""What comes back to a microphone further off: starts at the first strong reflection, so it carries straight on from the crack."""
	a = cut(path, at, 0.40, ch, pitch); h = int(0.004 * SR); lo = int(0.045 / pitch * SR); hi = int(0.26 / pitch * SR); e = [max(abs(x) for x in a[i:i + h]) for i in range(lo, hi, h)]; k = max(range(len(e)), key=lambda i: e[i] * (1.0 - 0.4 * i / len(e)))
	return cut(path, at + (lo + k * h) / SR * pitch - 0.004, sec, ch, pitch, False)
def G(name): return GUNLIB + name + ".wav"
def take(i, n): return i % n
SHOT = 0 # which take is being made; job() sets it
# near takes, mid takes: [file, second]; pitch; seconds; squash of the crack; level of: echo, thump [f0, f1, t60, g], action [[at, kind, level], ...], drive
AK = [[G("AK-47/C_28P"), t] for t in (0.61, 3.26, 6.02, 9.16)]; AKM = [[G("AK-47/C_31P"), 0.34], [G("AK-47/C_31P"), 4.40], [G("AK-47/C_34P"), 5.17]]
AR = [[G("AR-15/D_32P"), 0.70], [G("AR-15/D_32P"), 5.65]]; ARM = [[G("AR-15/D_24P"), 0.55], [G("AR-15/D_24P"), 3.91]]
K9 = [[G("Carl Gustav M45/G_31P"), t] for t in (0.31, 3.50, 6.73)]; K9M = [[G("Carl Gustav M45/G_20P"), t] for t in (0.35, 2.26, 5.27)]
PP = [[G("PPSh/P_30P"), t] for t in (4.39, 8.24, 11.42, 15.09)]; BRM = [[G("Bersa/F_41P"), 0.44], [G("Bersa/F_41P"), 4.81]]
W9 = [[G("Walther PPQ/X_39P"), t] for t in (1.41, 6.44, 10.66)]; W9M = [[G("Walther PPQ/X_31P"), 1.08], [G("Walther PPQ/X_31P"), 5.24]]
C45 = [[G("1911/A_42P"), 0.94], [G("1911/A_42P"), 5.00]]; C45M = [[G("1911/A_34P"), 1.54], [G("1911/A_34P"), 6.65]]
G12 = [[G("Nova/O_21P"), 0.43], [G("Nova/O_21P"), 3.46], [G("Model 12/K_22P"), 0.84], [G("CD/H_21P"), 0.46]]; G12M = [[G("Nova/O_17P"), 0.69], [G("Model 12/K_17P"), 0.91], [G("Mossberg/N_26P"), 0.79]]
MN = [[G("Mosin Nagant/M_21P"), t] for t in (1.03, 5.02, 9.15, 14.14)]; MNM = [[G("Mosin Nagant/M_26P"), t] for t in (1.14, 6.10, 10.74)]
ARMS = {
	"rifle": [AR, ARM, 0.97, 0.62, 0.62, 0.46, [150, 54, 0.11, 0.62], [[0.030, "act", 0.10], [0.068, "act", 0.12]], 2.1],
	"smg": [K9, K9M, 1.06, 0.42, 0.60, 0.34, [185, 74, 0.075, 0.46], [[0.022, "act", 0.12], [0.046, "act", 0.13]], 2.0],
	"lmg": [AK, AKM, 0.86, 0.70, 0.62, 0.48, [135, 46, 0.15, 0.80], [[0.038, "act", 0.13], [0.082, "act", 0.15]], 2.4],
	"shotgun": [G12, G12M, 0.90, 1.25, 0.64, 0.60, [118, 38, 0.24, 0.95], [[0.245, "pump", 0.26]], 2.7],
	"sniper": [MN, MNM, 0.88, 1.90, 0.62, 0.66, [125, 35, 0.30, 0.95], [[0.225, "bolt_a", 0.16], [0.60, "bolt_b", 0.18]], 2.8],
	"pistol": [W9, W9M, 0.98, 0.55, 0.60, 0.40, [175, 64, 0.09, 0.55], [[0.024, "act", 0.13], [0.054, "act", 0.15]], 2.1],
	"machpistol": [PP, BRM, 1.05, 0.34, 0.58, 0.30, [195, 80, 0.06, 0.42], [[0.018, "act", 0.12], [0.040, "act", 0.13]], 1.9],
	"magnum": [C45, C45M, 0.80, 1.10, 0.64, 0.60, [128, 42, 0.21, 0.90], [[0.16, "act", 0.05]], 2.7],
	"minigun": [AK, AKM, 0.94, 0.28, 0.60, 0.26, [140, 60, 0.08, 0.75], [], 2.4]}
def action(kind):
	if kind == "pump": return cut("reload/shotgun.wav", 0.05, 0.36, 0, 0.94, False)
	if kind == "bolt_a": return cut("woodmetal/x/lock_open_01.ogg", 0.04, 0.16, 0, 0.8)
	if kind == "bolt_b": a = cut("reload/rifle.wav", 1.20, 0.20, 0, 0.82); return add(a, cut("woodmetal/x/lock_open_01.ogg", 0.48, 0.18, 0, 0.85), 0.5, 0.05)
	a = cut("reload/bullet1.wav", 0.13, 0.05, 0, R.uniform(0.62, 0.8)); return add(a, clack(R.uniform(1700, 2600), 0.04, 0.6), 0.6)
# What makes a shot a blow and not a tick, on small speakers too: the punch [f0, f1, t60, level] that drops through the low middle, where a Deck
# can still play it, and the roar of the powder behind it [centre, seconds, level].
PUNCH = {
	"rifle": [[640, 150, 0.085, 1.00], [560, 0.075, 0.95]], "smg": [[760, 205, 0.055, 0.85], [700, 0.050, 0.80]], "lmg": [[540, 125, 0.110, 1.10], [470, 0.095, 1.05]], "shotgun": [[430, 92, 0.170, 1.20], [380, 0.170, 1.25]],
	"sniper": [[480, 96, 0.190, 1.25], [420, 0.200, 1.20]], "pistol": [[700, 180, 0.070, 0.95], [640, 0.060, 0.85]], "machpistol": [[820, 235, 0.045, 0.80], [780, 0.040, 0.75]], "magnum": [[470, 104, 0.150, 1.20], [430, 0.140, 1.10]], "minigun": [[560, 140, 0.060, 1.05], [500, 0.050, 0.95]]}
def shot(id, ch, own):
	near, mid, pitch, sec, sq, eg, (f0, f1, t6, tg), acts, drive = ARMS[id]; i = SHOT; v = 1.0 + (i % 4 - 1.5) * 0.012; n = near[i % len(near)]; m = mid[(i + i // len(near)) % len(mid)]; (p0, p1, pt, pg), (rc, rt, rg) = PUNCH[id]
	a = squash(cut(*n, sec, ch, pitch * v), sq, 0.010); a = shape(a, [(0, 1.0), (0.05, 1.0), (0.16, 0.55), (sec, 0.10)]); a = bell(bell(bell(hp(a, 45), 3000, 1.0, 0.6), 640, 5.0, 0.7), 260, 3.0, 0.8)
	e = squash(echo(*m, sec, ch, pitch * v), 0.42, 0.045); e = norm(shape(e, [(0, 0.0), (0.014, 0.9), (0.05, 1.0), (sec * 0.45, 0.66), (sec * 0.8, 0.34), (sec, 0.0)]), 1.0); o = gain(norm(a, 1.0), 0.85); add(o, e, (eg + 0.06) * (1.0 if own else 1.35))
	punch = clip(tone(pt * 2.2, lambda x: (p1 + (p0 - p1) * math.exp(-x * 46.0)) * v), 2.4); add(o, decay(punch, pt * 1.5, 0.0009), pg * (0.80 if own else 0.66), 0.0008)
	roar = squash(bp(noise(rt * 2.4), rc * v, 0.55), 0.25, 0.02); add(o, decay(norm(roar, 1.0), rt * 1.7, 0.0015), rg * (0.72 if own else 0.62), 0.001)
	add(o, decay(tone(t6 * 1.7, lambda x: f1 + (f0 - f1) * math.exp(-x * 32.0)), t6 * 1.3, 0.0012), tg * (0.62 if own else 0.45), 0.001)
	for at, kind, g in acts: add(o, lp(action(kind), 2600) if kind == "act" else action(kind), g * (0.75 if own else 0.35), at)
	return fade(hp(lp(clip(o[:int(sec * SR)], drive * 1.15), 9500), 42), 0.06)
def own(id): st = R.getstate(); l = shot(id, 0, True); R.setstate(st); r = shot(id, 1, True); k = 0.97 / max(peak(l), peak(r)); return [gain(l, k), gain(r, k)]
def world(id): return norm(shot(id, 0, False), 0.97)
XENO = {"rifle": (2300, 170, 0.15, 58), "smg": (2900, 260, 0.10, 84), "lmg": (1650, 120, 0.19, 50), "shotgun": (1150, 66, 0.32, 40), "sniper": (3700, 60, 0.50, 34), "pistol": (2600, 215, 0.14, 66), "magnum": (1450, 80, 0.28, 42), "machpistol": (3250, 300, 0.09, 92)}
def alien(id, ch, own):
	"""The Xenobots' own: the same weight behind it, with the powder taken out and a falling cry of current put in. One throat, two notes that beat."""
	f0, f1, t, buzz = XENO[id]; a = shot(id, ch, own); a = gain(lp(a, 2100), 0.95); v = R.uniform(0.95, 1.05); L = min(len(a) / SR, t * 3.2)
	def cry(k): return lambda s: (f1 + (f0 - f1) * math.exp(-s * 5.2 / t)) * v * k
	x = tone(L, cry(1.0), 0, saw); y = tone(L, cry(1.507)); z = tone(L, cry(0.5)); m = [0.30 * p + 0.42 * q + 0.62 * r for p, q, r in zip(x, y, z)]
	m = [s * (0.72 + 0.28 * math.sin(TAU * buzz * i / SR)) for i, s in enumerate(m)]; m = decay(lp(m, 5200), t * 2.0, 0.0008)
	add(a, m, 0.50); add(a, arc(min(L, 0.16), 120), 0.16, 0.004); add(a, blast(0.0007), 0.6); add(a, decay(tone(L, lambda s: 44 + 120 * math.exp(-s * 26)), t * 1.6), 0.55)
	return fade(clip(a, 1.7), 0.04)
def x_own(id): st = R.getstate(); l = alien(id, 0, True); R.setstate(st); r = alien(id, 1, True); k = 0.97 / max(peak(l), peak(r)); return [gain(l, k), gain(r, k)]
def x_world(id): return norm(alien(id, 0, False), 0.97)
def far(heavy):
	"""The same shot from the next hill: the mid take, with the edge taken off by the air."""
	m = (AKM + MNM) if heavy else (W9M + K9M); q = m[SHOT * 2 % len(m)]; sec = 1.7 if heavy else 1.1; a = squash(echo(*q, sec, SHOT % 2, 0.80 if heavy else 0.92), 0.36, 0.06); add(a, lp(cut(*q, 0.08, SHOT % 2, 0.80 if heavy else 0.92), 1800), 0.8); a = lp(lp(hp(a, 45), 1500 if heavy else 2100), 3200); add(a, decay(tone(0.3, lambda x: 48 + 50 * math.exp(-x * 20)), 0.24, 0.004), 0.5 if heavy else 0.25)
	return fade(norm(clip(a, 1.5), 0.92), 0.4)
def rolling():
	"""What the hills still say after a burst has stopped."""
	q = [[G("AK-47/C_36P"), 5.03], [G("AK-47/C_36P"), 1.20], [G("AK-47/C_34P"), 13.75]][SHOT % 3]; o = []
	for c in (0, 1): a = squash(cut(*q, 1.7, c, 0.92), 0.45, 0.06); a = lp(shape(a, [(0, 0.0), (0.05, 0.5), (0.12, 1.0), (1.2, 0.7), (1.7, 0.0)]), 3800); o.append(a)
	k = 0.8 / max(peak(o[0]), peak(o[1])); return [gain(x, k) for x in o]

RK = "breaking/x/bfh1_rock_"; MT = "breaking/x/bfh1_metal_"; WM = "woodmetal/x/"
def debris(sec, n, metal):
	"""Clods, stones and plates coming down."""
	a = zeros(sec)
	for _ in range(n): f = R.choice(["falling_01", "falling_02", "falling_03", "falling_04", "falling_05", "falling_08", "breaking_01"]); t = abs(R.gauss(0.55, 0.45)) + 0.12; add(a, lp(cut(RK + f + ".ogg", 0.0, 0.6, 0, R.uniform(0.55, 1.0), False), R.uniform(2200, 6000)), R.uniform(0.15, 0.7), min(t, sec - 0.7))
	for _ in range(metal): f = R.choice([MT + "falling_01.ogg", MT + "falling_02.ogg", MT + "falling_03.ogg", WM + "metal_falling_01.ogg", WM + "metal_slam_01.ogg"]); add(a, cut(f, 0.0, 0.8, 0, R.uniform(0.6, 1.0), False), R.uniform(0.2, 0.6), R.uniform(0.3, max(0.4, sec - 0.9)))
	return a[:int(sec * SR)]
def tick(f, t, q=2.2):
	"""One spark letting go: a click with a colour."""
	return decay(bp(noise(max(0.004, t * 1.4)), f, q), t, 0.00015)
def spark_rain(sec, n, late=0.0, metal=0.5):
	"""White-hot bits thrown out and burning off: crackle in clumps, thick at first; some whistle down, some bounce and ring."""
	a = zeros(sec); v = R.uniform; t = late
	while t < sec - 0.08:
		k = 1.0 - (t - late) / (sec - late); burst = R.choice([1, 1, 2, 3, 5]) if k > 0.35 else 1
		for _ in range(burst): add(a, tick(v(3200, 12500), v(0.0025, 0.011)), v(0.25, 1.0) * k ** 1.1, min(sec - 0.05, t + abs(R.gauss(0, 0.006))))
		if R.random() < 0.10 * k + 0.02: f = v(5200, 9000); L = v(0.02, 0.05); add(a, decay(tone(L, lambda s: f * (1.0 - 0.55 * s / L)), L * 1.2, 0.001), 0.22 * k, t) # one whistles off
		if R.random() < 0.10 * metal: f = v(2600, 6200); add(a, decay(tone(0.09, f), 0.07, 0.0004), 0.20 * k, t); add(a, decay(tone(0.06, f * 2.76), 0.04, 0.0004), 0.12 * k, t) # one lands on steel
		t += R.expovariate(n / sec) * (0.45 + 1.6 * (1.0 - k))
	return a[:int(sec * SR)]
def shorts(sec, n):
	"""Current jumping a gap: n hard buzzing snaps, each cut off dead."""
	a = zeros(sec); v = R.uniform
	for i in range(n):
		L = v(0.018, 0.075); hz = v(90, 190); z = hp(noise(L), 1500); z = [x * (1.0 if (j * hz / SR) % 1.0 < 0.34 else 0.06) for j, x in enumerate(z)]; add(z, tone(L, lambda s: hz * 2, 0, saw), 0.35); add(a, z, v(0.45, 1.0) * (1.0 - 0.55 * i / n), (i + v(0.0, 0.8)) / n * (sec - 0.09)); add(a, tick(v(2500, 6000), 0.012), 0.9, (i + v(0.0, 0.8)) / n * (sec - 0.09))
	return a[:int(sec * SR)]
def slam(f0, f1, t60, drive=2.6):
	"""The hit itself, made like a drum: skin, stick and a slap of air."""
	a = decay(tone(t60 * 1.5, lambda t: f1 + (f0 - f1) * math.exp(-t * 34.0)), t60, 0.0006); add(a, decay(hp(noise(0.09), 1400), 0.055, 0.0002), 0.55); add(a, decay(bp(noise(0.16), 420, 0.8), 0.11, 0.0004), 0.9); add(a, blast(0.0006), 0.8); return norm(clip(a, drive), 1.0)
def cookoff(sec, n):
	"""Small things going off after the big one."""
	a = zeros(sec)
	for i in range(n): p = R.uniform(1.5, 2.4); c = squash(cut(*BRM[i % 2], 0.12, 0, p * 0.55), 0.35, 0.008); add(c, slam(R.uniform(260, 420), 95, 0.06), 0.6); add(a, c, R.uniform(0.35, 0.8) * (1.0 - 0.4 * i / n), 0.085 + (i + R.uniform(-0.25, 0.35)) * (sec - 0.25) / n)
	return a[:int(sec * SR)]
def punchy(o, sec, size, pops, zaps, rain):
	"""An explosion with its tail pulled in, a drum on the front of it and sparks all over it."""
	o = shape(norm(o, 1.0), [(0, 1.0), (0.07, 0.95), (0.16, 0.42), (0.45, 0.24), (1.2, 0.13), (sec, 0.0)]); a = zeros(sec); add(a, slam(230 / size, 44, 0.30 * size), 1.15); add(a, o, 0.80, 0.004); add(a, cookoff(0.62, pops), 0.42, 0.03); a = clip(norm(a, 1.0), 1.9)
	add(a, shorts(0.55, zaps), 0.34, 0.05); add(a, spark_rain(sec - 0.05, rain, 0.015), 0.50, 0.02); return fade(norm(clip(a[:int(sec * SR)], 1.15), 0.97), 0.35)
def r_sparks():
	"""What is still spitting when the bang is over."""
	sec = R.uniform(1.1, 1.6); a = spark_rain(sec, 105, 0.0, 0.9); add(a, shorts(sec * 0.75, 4), 0.50, 0.05); return fade(norm(clip(a[:int(sec * SR)], 1.5), 0.85), 0.2)
def r_boom2(): return punchy(r_boom(1.0, 1, 2.6), 2.6, 1.0, R.choice([2, 3, 3, 4]), 5, 130)
def r_core2(): a = r_core()[:int(2.3 * SR)]; return punchy(a, 2.3, 0.85, R.choice([1, 2, 3]), 9, 190)
def r_pop2(): a = r_pop(); b = zeros(1.0); add(b, slam(300, 88, 0.10), 0.9); add(b, a, 0.85); add(b, shorts(0.4, 4), 0.40, 0.02); add(b, spark_rain(0.9, 70, 0.0, 0.7), 0.45, 0.01); return fade(norm(clip(b[:int(1.0 * SR)], 1.5), 0.95), 0.12)
def r_boom(size=1.0, metal=1, sec=3.0):
	"""An explosion: a twelve-bore and a cannon slowed down until they are big, the pressure under them, and the ground coming down again."""
	i = SHOT; a = squash(cut(*G12M[i % 3], sec, 0, 0.46 / size), 0.50, 0.05); b = cut("bang/x/cannon_0%d.ogg" % (1 + i % 2), 0.0, 1.7, 0, 0.62 / size); c = squash(cut(*MNM[i % 3], sec, 1, 0.40), 0.42, 0.10)
	o = gain(norm(a, 1.0), 0.9); add(o, norm(squash(b, 0.2, 0.05), 1.0), 0.45); add(o, norm(lp(c, 1500), 1.0), 0.45); add(o, blast(0.0040 * size), 1.1); add(o, blast(0.0008), 0.5)
	add(o, decay(tone(1.5, lambda t: 27 / size ** 0.3 + 66 * math.exp(-t * 10.0)), 1.1 * size, 0.002), 1.15); add(o, decay(lp(noise(1.2), 150), 0.9, 0.02), 1.7); o = shape(o[:int(sec * SR)], [(0, 1.0), (0.10, 0.85), (0.30, 0.46), (0.8, 0.24), (1.6, 0.12), (sec, 0.03)]); o = bell(bell(o, 800, 5.0, 0.45), 55, -3.0, 0.8); o = clip(norm(o, 1.0), 2.2); add(o, debris(sec, int(12 * size), metal * 3), 0.17); return fade(norm(o, 0.97), 0.5)
def r_core(): # current first, then the blast, then the shell of the thing
	a = r_boom(0.86, 2, 2.7); z = core_zap(); add(a, z, 0.55); add(a, cut(MT + "falling_01.ogg", 0.0, 1.0, 0, 0.7, False), 0.20, 0.55); return fade(norm(a, 0.97), 0.4)
def core_zap(): z = zeros(0.9); s = shape(tone(0.9, lambda t: 2600 * math.exp(-t * 3.4) + 90), [(0, 0.9), (0.10, 0.5), (0.9, 0.0)]); add(z, [x * (1.0 if saw(i / SR * 71.0) > 0 else 0.25) for i, x in enumerate(s)], 0.28); add(z, arc(0.5, 40), 0.7); return z
def r_boom_far(): a = squash(cut(*MNM[SHOT % 3], 3.0, 0, 0.42), 0.45, 0.10); a = lp(lp(a, 620), 900); a = norm(shape(a, [(0, 1), (0.2, 0.8), (0.8, 0.35), (3.0, 0.06)]), 1.0); add(a, decay(tone(1.6, lambda t: 30 + 30 * math.exp(-t * 7)), 1.2, 0.012), 0.6); return fade(norm(clip(a, 1.3), 0.92), 0.7)

def pick(l): return l[SHOT % len(l)]
def tread(kind):
	"""A hundred kilos of machine setting a foot down on something."""
	v = R.uniform; i = SHOT; a = zeros(0.42); add(a, decay(tone(0.18, lambda t: 44 + 58 * math.exp(-t * 38.0)), 0.14, 0.002), 0.75); add(a, decay(lp(noise(0.09), 230), 0.08, 0.001), 1.3)
	if kind == "earth": add(a, cut("fant/x/Fantozzi-footsteps/flac/Fantozzi-Sand%s.flac" % pick(["L1", "R1", "L2", "R3", "L3"]), 0.0, 0.40, 0, v(0.66, 0.76), False), 1.0); add(a, cut("impacts/x/Impacts/Impact %d.wav" % pick([4, 9, 6, 8, 7]), 0.05, 0.25, 0, v(0.9, 1.1)), 0.35)
	if kind == "stone": add(a, cut("fant/x/Fantozzi-footsteps/flac/Fantozzi-Stone%s.flac" % pick(["L1", "R1", "L2", "R2", "R3"]), 0.0, 0.40, 0, v(0.68, 0.78), False), 0.85); add(a, cut("steps/x/metal_steps_%02d.wav" % (1 + (i * 5) % 25), 0.0, 0.14, 0, v(0.70, 0.82), False), 0.75)
	if kind == "metal": add(a, cut("steps/x/metal_steps_%02d.wav" % (2 + (i * 5) % 24), 0.0, 0.14, 0, v(0.62, 0.74), False), 0.8); add(a, cut(pick([MT + "hit_02.ogg", MT + "hit_04.ogg", WM + "metal_sheet_05.ogg", MT + "hit_05.ogg", WM + "metal_slam_01.ogg"]), 0.0, 0.40, 0, v(0.55, 0.68)), 0.55)
	if kind == "snow": add(a, cut("snow/x/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_%02d.flac" % (1 + i * 3), 0.0, 0.42, 0, v(0.74, 0.86), False), 1.1)
	add(a, action("act"), 0.07, 0.02); add(a, servo(0.17, v(210, 260), v(330, 420), 0.04), 1.0, 0.05); return fade(norm(clip(a[:int(0.42 * SR)], 1.5), 0.85), 0.06)
def r_land():
	a = zeros(0.8); add(a, cut("impacts/x/Impacts/Impact %d.wav" % pick([1, 5]), 0.04, 0.6, 0, 0.72), 1.0); add(a, cut(WM + "metal_slam_01.ogg", 0.05, 0.5, 0, 0.62), 0.5); add(a, cut(pick([MT + "hit_03.ogg", MT + "falling_02.ogg"]), 0.0, 0.5, 0, 0.66), 0.28, 0.03); add(a, decay(tone(0.35, lambda t: 38 + 66 * math.exp(-t * 24)), 0.28, 0.002), 1.0); add(a, servo(0.30, 420, 170, 0.10), 1.0, 0.05)
	add(a, cut("fant/x/Fantozzi-footsteps/flac/Fantozzi-SandR%d.flac" % (1 + SHOT), 0.0, 0.4, 0, 0.6, False), 0.4, 0.02); return fade(norm(clip(a[:int(0.8 * SR)], 1.6), 0.92), 0.1)
def dent(f, t, g): return gain(decay(clip(tone(t * 2.0, lambda x: f * (0.42 + 0.58 * math.exp(-x * 70.0))), 2.0), t * 1.4, 0.0006), g) # plate giving way under it: a knock, not a ting
def r_hitmetal(): a = zeros(0.45); add(a, blast(0.0009), 0.8); add(a, lp(cut(pick([WM + "metal_hit_02.ogg", WM + "metal_hit_04.ogg", MT + "hit_06.ogg", WM + "metal_hit_02.ogg"]), 0.0, 0.40, 0, R.uniform(0.62, 0.74)), 2400), 0.65); add(a, dent(R.uniform(420, 540), 0.055, 0.9)); add(a, decay(bp(noise(0.05), 1500, 0.6), 0.03), 0.6); return fade(norm(clip(a, 1.8), 0.85), 0.08)
def r_armour(): a = zeros(0.34); add(a, blast(0.0012), 0.8); add(a, lp(cut(pick([MT + "hit_02.ogg", MT + "hit_05.ogg", MT + "hit_04.ogg", MT + "hit_02.ogg"]), 0.0, 0.30, 0, R.uniform(0.55, 0.66)), 1900), 0.6); add(a, dent(R.uniform(330, 420), 0.075, 1.1)); add(a, decay(bp(noise(0.06), 900, 0.6), 0.035), 0.7); return fade(norm(clip(a, 2.0), 0.9), 0.06)
def r_hitstone(): a = zeros(0.6); add(a, blast(0.0004), 1.0); add(a, cut(pick([RK + "breaking_02.ogg", RK + "falling_05.ogg", RK + "breaking_01.ogg", RK + "falling_08.ogg"]), 0.0, 0.55, 0, R.uniform(0.75, 0.9), False), 0.9); add(a, squash(cut(pick([RK + "falling_01.ogg", RK + "falling_03.ogg", RK + "falling_09.ogg", "sfx2/x/sfx100v2_stones_01.ogg"]), 0.0, 0.5, 0, 0.9, False), 0.3, 0.03), 0.22, 0.05); add(a, decay(lp(noise(0.08), 700), 0.055), 1.1); return fade(norm(clip(a[:int(0.6 * SR)], 1.6), 0.88), 0.08)
def r_hitearth(): a = zeros(0.45); add(a, cut("impacts/x/Impacts/Impact %d.wav" % pick([7, 8, 6]), 0.05, 0.3, 0, R.uniform(1.0, 1.2)), 1.0); add(a, cut("fant/x/Fantozzi-footsteps/flac/Fantozzi-Sand%s.flac" % pick(["L2", "R3", "L1"]), 0.0, 0.42, 0, R.uniform(0.85, 1.0), False), 0.7, 0.004); add(a, decay(lp(noise(0.1), 620), 0.06), 0.9); return fade(norm(clip(a, 1.6), 0.82), 0.08)
def r_hitsnow(): a = zeros(0.4); add(a, cut("snow/x/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_%02d.flac" % (2 + SHOT * 7), 0.0, 0.35, 0, 1.15, False), 0.9); add(a, decay(lp(noise(0.1), 800), 0.06), 1.2); return fade(norm(clip(a, 1.4), 0.75), 0.08)
def r_case(): f = pick([MT + "falling_05.ogg", MT + "falling_04.ogg", "reload/bullet1.wav", MT + "falling_05.ogg"]); a = cut(f, 0.12 if "bullet" in f else 0.0, 0.42, 0, R.uniform(1.05, 1.35)); add(a, brass_(), 0.55, 0.0); return fade(norm(hp(a, 900), 0.6), 0.08)
def r_clang(): a = zeros(1.0); add(a, cut(pick(["metal/bong1.wav", MT + "falling_02.ogg", WM + "metal_sheet_03.ogg", "sfx2/x/sfx100v2_metal_hit_01.ogg"]), 0.0, 0.95, 0, R.uniform(0.75, 0.95)), 1.0); add(a, cut(pick([WM + "metal_slam_01.ogg", MT + "hit_03.ogg"]), 0.0, 0.5, 0, 0.8), 0.6); add(a, blast(0.0012), 0.5); return fade(norm(clip(a, 1.5), 0.9), 0.15)

HAND = "reload/hand.wav"; RIF = "reload/rifle.wav"
def r_mag_out(): a = zeros(0.4); add(a, cut(HAND, 0.10, 0.10, 0, 0.78), 0.8); add(a, cut(RIF, 0.25, 0.10, 0, 0.85), 0.7, 0.05); add(a, shape(bp(noise(0.12), 2200, 0.8), [(0, 0.2), (0.05, 1), (0.12, 0)]), 0.16, 0.06); return fade(norm(a, 0.72), 0.04)
def r_mag_in(): a = zeros(0.42); add(a, cut("reload/clip1.wav", 0.03, 0.18, 0, 0.88, False), 0.8); add(a, cut(HAND, 0.65, 0.12, 0, 0.80), 0.7, 0.10); add(a, decay(lp(noise(0.07), 800), 0.05), 0.8, 0.10); return fade(norm(clip(a, 1.4), 0.86), 0.04)
def r_bolt(): return fade(norm(clip(cut(RIF, 1.185, 0.26, 0, 0.92, False), 1.5), 0.86), 0.04)
def r_slide(): return fade(norm(clip(cut(HAND, 1.045, 0.27, 0, 0.94, False), 1.4), 0.82), 0.04)
def r_reload(): a = zeros(1.0); add(a, r_mag_out(), 0.8); add(a, r_mag_in(), 1.0, 0.40); add(a, r_bolt(), 0.9, 0.72); return norm(a, 0.8)
def r_draw(): a = zeros(0.4); add(a, cut(pick(["inter/x/metal_interactions/metal_interaction1.wav", "sfx2/x/sfx100v2_metal_05.ogg"]), 0.0, 0.35, 0, 0.9, False), 0.6); add(a, servo(0.2, 240, 380, 0.12), 1.0, 0.02); add(a, shape(bp(noise(0.2), 1500, 0.6), [(0, 0), (0.08, 1), (0.2, 0)]), 0.35); return fade(norm(a, 0.5), 0.05)
def r_empty(): a = cut("reload/clip2.wav", 0.07, 0.06, 0, 1.2); add(a, cut("sfx2/x/sfx100v2_switch_01.ogg", 0.0, 0.10, 0, 1.2), 0.4, 0.01); return norm(a, 0.55)
def r_swing(): a = cut("inter/x/metal_interactions/metal_swing1.wav", 0.03, 0.40, 0, 1.0, False); a = lp(a, 2600); add(a, swing(), 0.8, 0.0); return fade(norm(a, 0.7), 0.05)
def r_melee(): a = r_armour(); add(a, cut(WM + "metal_slam_01.ogg", 0.05, 0.5, 0, 0.78), 0.8); add(a, cut("impacts/x/Impacts/Impact %d.wav" % pick([1, 5]), 0.04, 0.4, 0, 0.85), 0.8); add(a, decay(tone(0.2, lambda t: 58 + 90 * math.exp(-t * 40)), 0.16), 0.8); return fade(norm(clip(a, 2.0), 0.95), 0.08)
def r_pop(): a = zeros(1.0); add(a, blast(0.0022), 1.2); add(a, squash(cut(*C45[SHOT % 2], 0.25, 0, 0.62), 0.4, 0.01), 0.6); add(a, cut(WM + "metal_spring_0%d.ogg" % (1 + SHOT % 2), 0.0, 0.6, 0, 0.8), 0.55, 0.01); add(a, cut(MT + "hit_03.ogg", 0.0, 0.4, 0, 0.9), 0.6); add(a, shape(hp(noise(0.4), 1700), [(0, 1), (0.05, 0.6), (0.4, 0)]), 0.22, 0.004); return fade(norm(clip(a, 1.7), 0.95), 0.1)
def r_boing(): return fade(norm(cut(WM + "metal_spring_01.ogg", 0.0, 0.7, 0, 0.75), 0.75), 0.1)
def r_bounce(): return fade(norm(cut("metal/clink%s.wav" % pick(["1_0", "2", "3"]), 0.0, 0.26, 0, 0.8), 0.7), 0.05)
def r_missile(): a = missile_(); add(a, cut("scifi/x/Audio/thrusterFire_00%d.ogg" % (SHOT + 1), 0.5, 1.5, 0, 1.2, False), 0.5, 0.02); return fade(norm(clip(shape(a[:int(1.5 * SR)], [(0, 1), (0.3, 1), (1.5, 0)]), 1.6), 0.95), 0.1)
def r_jet(sec, f0, f1): a = jet(sec, f0, f1); add(a, shape(cut("sfx2/x/sfx100v2_air_02.ogg", 0.0, sec, 0, 0.8, False), [(0, 1), (sec, 0)]), 0.45); return fade(norm(a[:int(sec * SR)], 0.9), 0.05)
def r_stream(): return norm(lp(seamless(list(raw("sfx2/x/sfx100v2_loop_water_03.ogg", 0, 0.9)), 0.4), 7000), 0.7)
def r_thermal(): a = thermal(); b = seamless(list(raw("scifi/x/Audio/thrusterFire_002.ogg", 0, 1.25)[4000:4000 + int(1.25 * SR)]), 0.25); return norm(clip([x * 0.6 + y * 0.8 for x, y in zip(a, b)], 1.4), 0.8)

def two(f, *k):
	"""Own shots are heard in both ears: the same blast, with the valley answering differently left and right."""
	seed = R.random(); R.seed(seed); a = f(*k); R.seed(seed); b = f(*k); n = min(len(a), len(b)); d = int(0.0011 * SR); q = n / SR + 0.01; z = valley(q, 3000, 420, q * 0.8, 0.8); y = valley(q, 3000, 420, q * 0.8, 0.8)
	l = [a[i] * 0.94 + z[i] * 0.07 for i in range(n)]; r = [b[i] * 0.80 + (b[i - d] * 0.14 if i >= d else 0.0) + y[i] * 0.07 for i in range(n)]; k2 = 0.97 / max(peak(l), peak(r)); return [gain(l, k2), gain(r, k2)]

# name: [maker, takes]
GUNS_OLD = {"rifle": g_rifle, "smg": g_smg, "lmg": g_lmg, "shotgun": g_shotgun, "sniper": g_sniper, "pistol": g_pistol, "magnum": g_magnum, "machpistol": g_machpistol, "minigun": g_minigun}
ALL = {}
for g_ in ARMS: ALL[g_] = [lambda g_=g_: world(g_), 4]; ALL["my_" + g_] = [lambda g_=g_: own(g_), 4]
for g_ in XENO: ALL["x_" + g_] = [lambda g_=g_: x_world(g_), 3]; ALL["my_x_" + g_] = [lambda g_=g_: x_own(g_), 3]
ALL["far_light"] = [lambda: far(False), 3]; ALL["far_heavy"] = [lambda: far(True), 3]
ALL.update({"tail": [rolling, 3], "missile": [r_missile, 2], "boom": [r_boom2, 5], "boom_far": [r_boom_far, 2], "core": [r_core2, 5], "sparks": [r_sparks, 5],
	"step_earth": [lambda: tread("earth"), 5], "step_stone": [lambda: tread("stone"), 5], "step_metal": [lambda: tread("metal"), 5], "step_snow": [lambda: tread("snow"), 5], "land": [r_land, 2], "jump": [jump, 2], "servo": [lambda: norm(servo(R.uniform(0.18, 0.28), R.uniform(180, 300), R.uniform(300, 520)), 0.5), 4],
	"hit_metal": [r_hitmetal, 4], "armour": [r_armour, 4], "hit_stone": [r_hitstone, 4], "hit_earth": [r_hitearth, 3], "hit_snow": [r_hitsnow, 2], "ricochet": [ricochet, 4], "snap": [snap, 3], "case": [r_case, 4], "shell": [lambda: brass_(True), 3], "clang": [r_clang, 4],
	"mag_out": [r_mag_out, 1], "mag_in": [r_mag_in, 1], "bolt": [r_bolt, 1], "slide": [r_slide, 1], "reload": [r_reload, 1], "draw": [r_draw, 2], "aim_in": [lambda: aim(True), 1], "aim_out": [lambda: aim(False), 1], "empty": [r_empty, 1], "swing": [r_swing, 1], "melee": [r_melee, 2], "bonk": [bonk, 3], "block": [block, 3], "slam": [m_slam, 4], "skid": [skid, 3], "crunch": [crunch, 2], "kit": [kit, 1], "fall": [m_fall, 1], "thud": [m_thud, 2], "clank": [m_clank, 3], "slash": [m_slash, 3], "cut": [m_cut, 3], "clash": [m_clash, 3], "parry": [parry, 2], "glint": [glint, 1], "pop": [r_pop2, 4], "boing": [r_boing, 1], "bounce": [r_bounce, 3],
	"dash": [lambda: r_jet(0.5, 2600, 500), 1], "pad": [lambda: r_jet(0.85, 700, 2600), 1], "shield_hit": [shield_hit, 3], "shield_down": [shield_down, 1], "shield_up": [shield_up, 1], "stun": [stun, 1], "hurt": [hurt, 3],
	"coil": [coil, 2], "coil_tap": [coil_tap, 2], "pulse": [pulse, 4], "pulse_idle": [pulse_idle, 3], "vent": [vent, 1], "chrono": [chrono, 3], "chrono_hit": [chrono_hit, 2], "gravity": [gravity, 2], "well": [well, 1], "implode": [implode, 1],
	"hit": [hit, 2], "hithead": [hithead, 1], "kill": [kill, 1], "pickup": [lambda: tune([587, 880], 0.07, 0.35, 0.5), 1], "beep": [lambda: tune([1175], 0.05, 0.16, 0.5), 1], "tell": [lambda: tune([587, 0, 880], 0.06, 0.25, 0.4), 1], "ui": [u_move, 4], "ui_ok": [u_ok, 1], "ui_back": [u_back, 1], "buy": [u_buy, 1],
	"deny": [u_deny, 1], "start": [lambda: tune([440, 440, (880, 660)], 0.17, 0.6, 0.6), 1], "win": [lambda: tune([523, 659, 784, (1047, 784), 784, (1047, 1319, 784)], 0.13, 0.9, 0.7), 1], "lose": [lambda: tune([392, 330, 262, (196, 131)], 0.18, 0.9, 0.65, 3000), 1],
	"loop_spin": [spin, 1], "loop_coil_up": [coil_up, 1], "loop_chrono_up": [chrono_up, 1], "loop_thermal": [r_thermal, 1], "loop_stream": [r_stream, 1]})
for k_ in ("valley", "desert", "blizzard", "fire", "space", "ward", "rain", "aloft"): ALL["amb_" + k_] = [lambda k_=k_: amb(k_), 1]

def write(name, a):
	st = isinstance(a[0], list); ch = a if st else [a]; n = min(len(c) for c in ch); b = bytearray(n * 2 * len(ch)); i = 0
	for s in zip(*ch):
		for x in s: struct.pack_into("<h", b, i, int(max(-1.0, min(1.0, x)) * 32600)); i += 2
	with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w: w.setnchannels(len(ch)); w.setsampwidth(2); w.setframerate(SR); w.writeframes(bytes(b))
	if name.startswith("amb_"): # long and soft: these can be squeezed
		f = os.path.join(OUT, name); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f + ".wav", "-c:a", "libvorbis", "-q:a", "4", f + ".ogg"], check=True); os.remove(f + ".wav")
	return n / SR
def job(q):
	global SHOT; name, i, n = q; SHOT = i; R.seed("%s %d" % (name, i)); f = ALL[name][0]; a = f(); return name, i, write(name if n == 1 else "%s_%d" % (name, i + 1), a)
if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True); want = sys.argv[1] if len(sys.argv) > 1 else ""; jobs = [(k, i, v[1]) for k, v in ALL.items() if any(w in k for w in want.split(",")) and not (len(sys.argv) > 2 and k in sys.argv[2].split(",")) for i in range(v[1])]; total = 0.0
	with Pool(6) as p:
		for name, i, s in p.imap_unordered(job, jobs): total += s
	print("%d sounds, %.0f seconds" % (len(jobs), total))
