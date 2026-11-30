#!/usr/bin/env python3
"""Reels sesi: 126 BPM ritim yatağı (kick/hat/clap/bas) + beat'e oturan SFX. usage: yanlis_audio.py out.wav timeline.json"""
import sys, json, wave, numpy as np
out, tl = sys.argv[1], json.load(open(sys.argv[2])); SR = 44100
B = 60/tl["bpm"]; total = tl["total"]*B; n = int(total*SR)
rng = np.random.default_rng(7)
music = np.zeros(n); sfx = np.zeros(n)
def add(buf, at, seg, g=1.0):
    s = int(at*SR)
    if s >= n: return
    seg = seg[:n-s]; buf[s:s+len(seg)] += g*seg
def T(d): return np.arange(int(d*SR))/SR
def lp(x, a):  # one-pole lowpass, a in (0,1)
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x): acc += a*(v-acc); y[i] = acc
    return y
def kick(g=1):
    t = T(.35); f = 48+110*np.exp(-t*28); ph = 2*np.pi*np.cumsum(f)/SR
    return g*(np.sin(ph)*np.exp(-t*9) + .25*np.exp(-t*300)*rng.standard_normal(len(t)))
def hat(open_=False):
    t = T(.18 if open_ else .05); x = rng.standard_normal(len(t)); x = np.diff(x, prepend=0)
    return x*np.exp(-t*(18 if open_ else 90))*.5
def clap():
    t = T(.2); x = rng.standard_normal(len(t)); x = lp(x, .5)
    env = np.exp(-t*28)+.6*np.exp(-((t-.012)*300)**2)+.5*np.exp(-((t-.024)*300)**2)
    return x*env*.9
def bass(f, d):
    t = T(d); w = np.sign(np.sin(2*np.pi*f*t))*.5+np.sin(2*np.pi*f*t)
    return lp(w, .06)*np.exp(-t*4)*np.minimum(1, t*200)*1.4
def pad(bs, be):
    t = T((be-bs)*B)
    y = sum(a*np.sin(2*np.pi*f*t) for f, a in [(110,.06),(164.8,.045),(220,.04),(261.6,.03),(329.6,.02)])
    y *= np.minimum(1, t/1.5)
    return y
add(music, 0, pad(0, tl["total"]), 1.0)
drop = 4.0; bassn = [55, 55, 0, 65.4, 55, 0, 82.4, 73.4]  # A1 A1 . C2 A1 . E2 D2 (8ths)
total_b = tl["total"]
for k in range(int(total_b*2)):
    b = k/2
    if b >= total_b-1.5: break
    t0 = b*B
    if b >= drop:
        if k % 2 == 0: add(music, t0, kick(), .95)
        if k % 2 == 1: add(music, t0, hat(True) if k % 4 == 3 else hat(), .55)
        else: add(music, t0, hat(), .3)
        if b >= 8 and (k % 4 == 2): add(music, t0, clap(), .5)
        f = bassn[k % 8]
        if f: add(music, t0, bass(f, B*.48), .55)
    else:
        if k % 2 == 1: add(music, t0, hat(), .3)
        if k % 2 == 0 and b >= 2: add(music, t0, kick(), .45)
# question section: sparse sidechain-ish feel is fine; riser handled in sfx
def whoosh(d=.6, up=True):
    t = T(d); x = rng.standard_normal(len(t)); y = np.zeros_like(x); acc = 0.0; z = 0.0
    for i in range(len(t)):
        p = i/len(t); a = (.02+.5*p**2) if up else (.5-.48*p)
        acc += a*(x[i]-acc); z += .5*(acc-z); y[i] = acc-z*0  # lowpass sweep
    env = np.sin(np.pi*np.linspace(0, 1, len(t)))**1.5
    return y*env*3.2
def pop(f0=820):
    t = T(.12); return np.sin(2*np.pi*np.cumsum(f0*np.exp(-t*14)+200)/SR)*np.exp(-t*34)*.55
def send():
    t = T(.35); x = lp(rng.standard_normal(len(t)), .25)*np.sin(np.pi*np.linspace(0, 1, len(t)))*1.8
    tone = np.sin(2*np.pi*np.cumsum(600+1400*t/.35)/SR)*np.exp(-t*12)*.25
    return x+tone
def recv():
    t = T(.3); return (np.sin(2*np.pi*880*t)*np.exp(-t*20)+np.sin(2*np.pi*1320*np.maximum(t-.07, 0))*(t>.07)*np.exp(-np.maximum(t-.07, 0)*20))*.4
def tick(f=2200, g=.4):
    t = T(.04); return np.sin(2*np.pi*f*t)*np.exp(-t*110)*g
def thud():
    t = T(.5); f = 38+90*np.exp(-t*20); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*7)*1.1+.4*np.exp(-t*200)*rng.standard_normal(len(t))
def boom():
    t = T(1.4); x = lp(rng.standard_normal(len(t)), .05)*np.exp(-t*5)*2.2
    return x+np.sin(2*np.pi*(46-8*t)*t)*np.exp(-t*3.2)*1.0
def stamp(): 
    a = thud(); b = boom(); y = np.zeros(len(b)); y[:len(a)] += a; return y*.9+b*.6
def glitch():
    t = T(.28); seg = np.zeros(len(t)); step = int(.035*SR)
    for i in range(0, len(t), step):
        f = rng.choice([180, 520, 1300, 90]); seg[i:i+step] = np.sign(np.sin(2*np.pi*f*t[i:i+step]))*(rng.random() > .3)
    seg = np.round(seg*rng.random(len(t))*4)/4; return seg*np.exp(-t*5)*.35
def ding():
    t = T(1.0); return (np.sin(2*np.pi*1320*t)+.5*np.sin(2*np.pi*1980*t)+.3*np.sin(2*np.pi*2640*t))*np.exp(-t*5)*.28
def chime():
    y = np.zeros(int(1.6*SR)); t = T(.9)
    for i, f in enumerate([784, 988, 1175, 1568]):
        s = int(i*.09*SR); seg = np.sin(2*np.pi*f*t)*np.exp(-t*4)*.3; y[s:s+len(seg)] += seg[:len(y)-s]
    return y
def burst():
    t = T(.5); x = rng.standard_normal(len(t)); x = np.diff(x, prepend=0); return x*np.exp(-t*9)*.45
def riser(d):
    t = T(d); x = rng.standard_normal(len(t)); env = (t/d)**2.2
    return np.diff(x, prepend=0)*env*.35+np.sin(2*np.pi*np.cumsum(200+1600*(t/d)**2)/SR)*env*.12
for b, ty in tl["sfx"]:
    at = b*B
    if ty == "whoosh": add(sfx, max(0, at-.0), whoosh(.55), .55)
    elif ty == "pop": add(sfx, at, pop(700+120*(int(b*10) % 5)), .9)
    elif ty == "send": add(sfx, at, send(), .9)
    elif ty == "recv": add(sfx, at, recv(), 1)
    elif ty == "tick": add(sfx, at, tick(), .8)
    elif ty == "tick2": add(sfx, at, tick(1500, .9), 1)
    elif ty == "thud": add(sfx, at, thud(), .9)
    elif ty == "boom": add(sfx, at, boom(), .55)
    elif ty == "stamp": add(sfx, at, stamp(), 1)
    elif ty == "glitch": add(sfx, at, glitch(), .9)
    elif ty == "ding": add(sfx, at, ding(), .8)
    elif ty == "chime": add(sfx, at, chime(), .9)
    elif ty == "burst": add(sfx, at, burst(), .9)
    elif ty == "riser": add(sfx, at, riser(4.5*B), .9)
t = np.arange(n)/SR
# duck music under big hits a little, fade
duck = np.ones(n)
for b, ty in tl["sfx"]:
    if ty in ("stamp", "boom"):
        s = int(b*B*SR); L = int(.35*SR); duck[s:s+L] *= np.minimum(1, .45+.55*np.linspace(0, 1, min(L, n-s)))
y = music*duck*.42 + sfx*.8
y *= np.minimum(1, t/.05)*np.minimum(1, (total-t)/.9)
y = np.tanh(y*1.1)/np.tanh(1.1); y = y/np.max(np.abs(y))*.8
print("peak", float(np.max(np.abs(y))), "rms", float(np.sqrt(np.mean(y**2))))
w = wave.open(out, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32767).astype(np.int16).tobytes()); w.close()
