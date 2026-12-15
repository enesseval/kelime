"""Yerel ses sentezi (yalnızca numpy). İndirme yok, insan sesi yok.
Her video kendi audio/<ad>.py dosyasında bu kütüphaneyi kullanır."""
import numpy as np, wave, json, os
SR = 44100
rng = np.random.default_rng(7)

def tt(d): return np.arange(int(d * SR)) / SR
def mtof(m): return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)
def NOTE(name):
    n = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    s = 1 if "#" in name else 0; b = -1 if (len(name) > 2 and name[1] == "b") else 0
    return 12 * (int(name[-1]) + 1) + n[name[0]] + s + b

# ---------- süzgeçler ----------
def fft_filter(x, fn):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X * fn(f), len(x))
def lp(x, fc, order=2):  # yumuşak alçak geçiren
    return fft_filter(x, lambda f: 1 / (1 + (f / fc) ** (2 * order)) ** .5)
def hp(x, fc, order=2):
    return fft_filter(x, lambda f: 1 - 1 / (1 + (f / fc) ** (2 * order)) ** .5)
def bp(x, lo, hi): return hp(lp(x, hi), lo)
def noise(d): return rng.standard_normal(int(d * SR))
def pink(d):
    n = int(d * SR); w = rng.standard_normal(n); X = np.fft.rfft(w); f = np.fft.rfftfreq(n, 1 / SR); f[0] = 1
    return np.fft.irfft(X / np.sqrt(f), n) * 80

# ---------- zarflar ----------
def adsr(n, a=.005, d=.1, s=.7, r=.1):
    a, d, r = int(a * SR), int(d * SR), int(r * SR); e = np.ones(n) * s
    a = min(a, n); e[:a] = np.linspace(0, 1, a, endpoint=False) if a else 1
    d2 = min(d, max(0, n - a)); e[a:a + d2] = np.linspace(1, s, d2)
    r = min(r, n); e[n - r:] *= np.linspace(1, 0, r)
    return e
def expenv(n, tau): return np.exp(-np.arange(n) / SR / tau)

# ---------- çalgılar ----------
def pluck(freq, dur=1.2, decay=.993, bright=.55, gain=1.0):
    """Karplus-Strong tel (ukulele / gitar)."""
    P = max(2, int(round(SR / freq))); n = int(dur * SR)
    b = rng.uniform(-1, 1, P); b = lp(b, 700 + 7000 * bright, 1) if P > 8 else b; b -= b.mean()
    out = np.zeros(n + P); out[:P] = b
    for i in range(P, n + P): out[i] = decay * .5 * (out[i - P] + out[i - P + 1 if i - P + 1 < i else i - P])
    y = out[:n]; y *= adsr(n, .001, .05, 1, .05)
    return y / (np.abs(y).max() + 1e-9) * gain
def epiano(freq, dur=1.0, gain=.5, bright=1.0):
    t = tt(dur); n = len(t); e = expenv(n, .6 * min(1.5, dur))
    mod = np.sin(2 * np.pi * freq * 14 * t) * np.exp(-t * 14) * .2 * bright
    y = np.sin(2 * np.pi * freq * t + 2.0 * bright * e * np.sin(2 * np.pi * freq * t + mod)) * e
    y += .25 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 3)
    return y * adsr(n, .003, .05, 1, .08) * gain
def saw(freq, dur, det=0.0, n_osc=1):
    t = tt(dur); y = np.zeros(len(t))
    for k in range(n_osc):
        f = freq * (1 + det * (k - (n_osc - 1) / 2)); ph = (f * t + rng.random()) % 1; y += 2 * ph - 1
    return y / n_osc
def square(freq, dur, duty=.5):
    t = tt(dur); return np.where((freq * t) % 1 < duty, 1.0, -1.0)
def pad(freqs, dur, gain=.3, bright=1500):
    y = sum(saw(f, dur, .004, 3) for f in freqs) / len(freqs)
    return lp(y, bright) * adsr(len(y), .4, .3, .8, .6) * gain
def bass(freq, dur, gain=.6, glide=None):
    t = tt(dur); f = freq if glide is None else np.linspace(glide, freq, len(t))
    ph = 2 * np.pi * np.cumsum(f) / SR; y = np.sin(ph) + .25 * np.sin(2 * ph)
    return np.tanh(y * 1.4) * adsr(len(t), .004, .1, .85, .06) * gain
def kick(gain=1.0, f0=150, f1=48, dur=.35):
    t = tt(dur); f = f1 + (f0 - f1) * np.exp(-t * 28); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    return np.tanh(y * 1.5) * gain
def snare(gain=.7, dur=.25):
    t = tt(dur); n = bp(noise(dur), 1500, 9000) * np.exp(-t * 20); b = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * .6
    return (n * 1.5 + b) * gain
def hat(gain=.3, dur=.07, open_=False):
    d = .25 if open_ else dur; t = tt(d); return hp(noise(d), 7000) * np.exp(-t * (14 if open_ else 55)) * gain
def clap(gain=.6):
    t = tt(.2); n = bp(noise(.2), 900, 4500); e = np.exp(-t * 28) + .6 * np.exp(-((t - .012) % .02) * 200) * (t < .04); return n * e * gain
def shaker(gain=.2, dur=.09):
    t = tt(dur); return bp(noise(dur), 4500, 11000) * np.sin(np.pi * t / dur) ** 2 * gain

# ---------- efektler ----------
def ding(freq=1318, gain=.5, dur=1.0):
    t = tt(dur); y = 0
    for r, a, dc in [(1, 1, 3.5), (2.76, .4, 5), (5.4, .2, 8), (8.9, .1, 12)]: y = y + a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * dc)
    return y * gain * adsr(len(t), .001, .05, 1, .1)
def pop(gain=.6, f0=900, f1=250, dur=.12):
    t = tt(dur); f = f1 + (f0 - f1) * np.exp(-t * 60); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 32) * gain
def tick(gain=.5, f=2400, dur=.04):
    t = tt(dur); return (np.sin(2 * np.pi * f * t) * .7 + hp(noise(dur), 3000) * .5) * np.exp(-t * 130) * gain
def tock(gain=.5): return tick(gain, 1500, .05)
def drop(gain=.6, f0=500, f1=1700, dur=.16):
    """su damlası: yükselen kısa sinüs."""
    t = tt(dur); f = f0 + (f1 - f0) * (1 - np.exp(-t * 28)); y = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return y * np.exp(-t * 22) * adsr(len(t), .002, .02, 1, .03) * gain
def drips(times_gains, total, seed_f=(520, 1500)):
    out = np.zeros(int(total * SR))
    for t0, g in times_gains: add(out, drop(g, seed_f[0] * rng.uniform(.8, 1.3), seed_f[1] * rng.uniform(.8, 1.2), rng.uniform(.12, .2)), t0)
    return out
def whoosh(dur=.5, gain=.5, up=True):
    n = int(dur * SR); x = noise(dur); out = np.zeros(n)
    for i, fc in enumerate([300, 700, 1500, 3000, 6000]):
        c = (i + .5) / 5 if up else 1 - (i + .5) / 5
        e = np.exp(-((np.arange(n) / n - c) ** 2) / (2 * .12 ** 2)); out += lp(hp(x, fc * .6), fc * 1.6) * e
    return out * np.sin(np.pi * np.arange(n) / n) ** 1.5 * gain / 2
def keyclick(gain=.5):
    t = tt(.03); return (hp(noise(.03), 1800) * 1.0 + np.sin(2 * np.pi * 1100 * t) * .4) * np.exp(-t * 180) * gain
def unlock(gain=.5):
    y = np.zeros(int(.6 * SR)); add(y, tick(.6, 900, .05), 0); add(y, pop(.4, 1500, 900, .08), .07); add(y, ding(1760, .3, .5), .14); return y * gain / .6
def riser(dur, gain=.4, f0=200, f1=2500):
    n = int(dur * SR); x = noise(dur); out = np.zeros(n); k = 6
    for i in range(k):
        fc = f0 * (f1 / f0) ** (i / (k - 1)); e = np.clip((np.arange(n) / n - i / k * .8) * 3, 0, 1)
        out += lp(hp(x, fc * .7), fc * 1.5) * e
    return out * (np.arange(n) / n) ** 2 * gain / 3
def boom(gain=.9, dur=1.2):
    t = tt(dur); f = 40 + 90 * np.exp(-t * 6); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.5); y += lp(noise(dur), 300) * np.exp(-t * 6) * .8
    return np.tanh(y) * gain
def crackle_burst(gain=.5, dur=.7):
    t = tt(dur); y = np.zeros(len(t))
    for _ in range(int(dur * 70)):
        i = int(rng.random() ** 1.5 * len(t) * .9); k = min(len(t) - i, int(.01 * SR)); y[i:i + k] += rng.standard_normal(k) * np.exp(-np.arange(k) / SR * 400) * rng.uniform(.2, 1)
    return hp(y, 1200) * np.exp(-t * 3) * gain
def firework(gain=.6):
    y = np.zeros(int(1.4 * SR)); add(y, whoosh(.35, .3, True), 0); add(y, boom(.5, .7), .33); add(y, crackle_burst(.6, .9), .36); return y * gain
def bird(gain=.2, seed=None):
    r = np.random.default_rng(seed); d = r.uniform(.12, .22); t = tt(d); f0 = r.uniform(2600, 4200); f = f0 * (1 + .25 * np.sin(2 * np.pi * r.uniform(12, 25) * t))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2 * gain
def chirps(times, gain=.15):
    y = np.zeros(int((max(times) + 1) * SR))
    for i, t0 in enumerate(times):
        for j in range(rng.integers(2, 5)): add(y, bird(gain, int(t0 * 100 + j + i)), t0 + j * .17)
    return y
def stab(freq, dur=.35, gain=.6):
    """dramatik pirinç vuruşu (dan)."""
    y = sum(saw(freq * k, dur, .003, 3) for k in (1, 1.5, 2)) / 3; return lp(y, 1100) * adsr(len(y), .01, .1, .8, .15) * gain
def sparkle(gain=.3, dur=.5):
    y = np.zeros(int(dur * SR))
    for i in range(6): add(y, ding(rng.choice([1568, 2093, 2637, 3136]), .2, .35), i * .045)
    return y * gain
def cafe_ambience(dur, gain=.12):
    y = lp(pink(dur), 3200) * .5
    # konuşma mırıltısı: 150-600 Hz'de yavaş modüle edilen gürültü
    m = bp(noise(dur), 180, 900); lfo = .55 + .45 * np.abs(np.sin(2 * np.pi * np.cumsum(.7 + .5 * lp(noise(dur), 2)) / SR)); y += m * lfo * 1.2
    for _ in range(int(dur * 1.1)): i = rng.integers(0, max(1, len(y) - 4000)); y[i:i + 4000] += ding(rng.uniform(3000, 5200), .12, .09)[:4000] * 1.0 if len(y) - i >= 4000 else 0
    return y / np.abs(y).max() * gain
def vinyl(dur, gain=.04):
    y = np.zeros(int(dur * SR))
    for _ in range(int(dur * 9)): i = rng.integers(0, len(y) - 300); y[i:i + 300] += rng.standard_normal(300) * np.exp(-np.arange(300) / 40) * rng.uniform(.3, 1)
    return (y + hp(noise(dur), 2500) * .03) * gain * 4
def tape(x, depth=.0025, rate=.6):
    """hafif perde dalgalanması (lo-fi)."""
    n = len(x); pos = np.arange(n) + depth * SR * np.sin(2 * np.pi * rate * np.arange(n) / SR); return np.interp(pos, np.arange(n), x)

# ---------- karıştırma ----------
def add(mix, sig, t0, gain=1.0):
    i = int(t0 * SR)
    if i >= len(mix): return mix
    if i < 0: sig = sig[-i:]; i = 0
    k = min(len(sig), len(mix) - i); mix[i:i + k] += sig[:k] * gain; return mix
def sidechain(x, hits, depth=.5, rel=.18):
    """vuruşlarda müziği kısa süre kıs (kick/pompa)."""
    env = np.ones(len(x))
    for t0 in hits:
        i = int(t0 * SR); k = int(rel * SR)
        if i < len(x): seg = env[i:i + k]; seg[:] = np.minimum(seg, 1 - depth * np.exp(-np.arange(len(seg)) / (SR * rel * .4)))
    return x * env
def fade(x, a=.01, r=.25):
    x = x.copy(); n = len(x); i = int(a * SR); x[:i] *= np.linspace(0, 1, i); j = int(r * SR); x[n - j:] *= np.linspace(1, 0, j); return x

def lufs(x):
    """ITU BS.1770 bütünleşik ses şiddeti (mono)."""
    # K ağırlıklandırma: yüksek raf + 38 Hz yüksek geçiren (48 kHz katsayıları; 44.1 kHz için yaklaşık, ±0.2 dB)
    def biquad(x, b, a):
        y = np.zeros(len(x)); x1 = x2 = y1 = y2 = 0.0; b0, b1, b2 = b; a1, a2 = a
        xl = x.tolist(); yl = [0.0] * len(xl)
        for i, v in enumerate(xl):
            o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = o; yl[i] = o
        return np.array(yl)
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K = np.tan(np.pi * f0 / SR); Vh = 10 ** (G / 20); Vb = Vh ** .4985; a0 = 1 + K / Q + K * K
    b = ((Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0); a = (2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0)
    s1 = biquad(x, b, a)
    f0, Q = 38.13547087602444, 0.5003270373238773; K = np.tan(np.pi * f0 / SR); a0 = 1 + K / Q + K * K
    s2 = biquad(s1, (1, -2, 1), (2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0))
    n = int(.4 * SR); hop = int(.1 * SR)
    z = np.array([np.mean(s2[i:i + n] ** 2) for i in range(0, len(s2) - n + 1, hop)])
    l = -.691 + 10 * np.log10(z + 1e-12); keep = l > -70
    if not keep.any(): return -70
    rel = -.691 + 10 * np.log10(np.mean(z[keep])) - 10; keep = keep & (l > rel)
    return -.691 + 10 * np.log10(np.mean(z[keep]) + 1e-12)

def master(x, target=-16.0, ceiling_db=-1.5, fadeout=.25):
    x = fade(x - np.mean(x), .01, fadeout)
    for _ in range(3):  # ses şiddeti hedefe, tepe tavanın altında kalsın
        L = lufs(x); g = 10 ** ((target - L) / 20); x = x * g
        c = 10 ** (ceiling_db / 20)
        x = np.where(np.abs(x) > c * .7, np.sign(x) * (c * .7 + (c - c * .7) * np.tanh((np.abs(x) - c * .7) / (c - c * .7))), x)
    return x

def write_wav(path, x):
    y = np.clip(x, -1, 1); w = wave.open(path, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()

def load_cues(path):
    return json.load(open(path))

def report(name, x):
    print(f"{name}: süre {len(x)/SR:.2f} sn  ses şiddeti {lufs(x):.1f} LUFS  tepe {20*np.log10(np.abs(x).max()+1e-9):.1f} dBFS")
