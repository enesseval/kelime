# Y1 Susayan bitki: su damlası + sevimli ukulele. python3 audio/y1.py  (önce: node tiktok/v2.mjs y1 cues)
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from synth import *
here = os.path.dirname(os.path.abspath(__file__)); W = os.path.join(here, "..", "work")
cu = load_cues(os.path.join(W, "y1.cues.json")); T = cu["total"]; S = [s["o0"] for s in cu["scenes"]]
mix = np.zeros(int((T + .5) * SR)); M = np.zeros_like(mix)
bpm = 96; beat = 60 / bpm; bar = 4 * beat
chords = [  # ukulele G C E A akorları (tel notaları) + kök
    (["G4", "C4", "E4", "C5"], "C3"), (["A4", "C4", "E4", "A4"], "A2"), (["A4", "C4", "F4", "A4"], "F2"), (["G4", "D4", "G4", "B4"], "G2")]
def strum(m, notes, t0, down=True, g=.5, spread=.014):
    order = notes if down else notes[::-1]
    for i, nm in enumerate(order): add(m, pluck(mtof(NOTE(nm)), 1.1, .992, .45 if down else .35, g * (1 - .12 * i * (0 if down else 1))), t0 + i * spread)
nb = int(T / bar) + 1; start = .35
for b in range(nb):
    notes, root = chords[b % 4]; t0 = start + b * bar
    # D _ D U _ U D U (sekizlikler) - hafif, sevimli
    for k, (down, acc) in {0: (1, 1), 2: (1, .7), 3: (0, .55), 5: (0, .55), 6: (1, .8), 7: (0, .55)}.items(): strum(M, notes, t0 + k * beat / 2, bool(down), .42 * acc)
    add(M, pluck(mtof(NOTE(root)), 1.4, .996, .2, .55), t0); add(M, pluck(mtof(NOTE(root)) * 1.5, 1.0, .995, .2, .35), t0 + 2 * beat)
    for k in range(8): add(M, shaker(.07 if k % 2 else .11), t0 + k * beat / 2)
# tatlı melodi: pentatonik çan sesi, sahne 5 (yeşerdi) ve final için
mel = [("E5", 0), ("G5", .5), ("A5", 1), ("G5", 1.5), ("E5", 2), ("D5", 3)]
t_mel = S[4] + .1
for nm, o in mel: add(M, ding(mtof(NOTE(nm)), .22, .6), t_mel + o * beat)
# ---- efektler (kurguyla senkron) ----
X = np.zeros_like(mix)
# 1) susayan bitki: seyrek, ürkek damlalar
for t0, g in [(.35, .3), (1.05, .25), (1.7, .2)]: add(X, drop(g, 380, 1100, .18), t0)
# 2) soru: yumuşak "bu-bıp"
add(X, pop(.45, 700, 330, .14), S[1]); add(X, ding(1046, .25, .5), S[1] + .09)
# 3) harf vuruşları (klavye)
tp = S[2]; letters = [0.0, .75, 1.5, 2.1]
for i, o in enumerate(letters): add(X, keyclick(.55), tp + o); add(X, drop(.2, 700 + 150 * i, 1500 + 200 * i, .1), tp + o + .01)
# 4) doğru: ding + su dökülmesi (damla yağmuru)
add(X, ding(1318, .45, 1.0), S[3]); add(X, ding(1760, .3, .8), S[3] + .12)
rain = [(S[3] + .1 + i * .06 + rng.random() * .03, .22 + .1 * rng.random()) for i in range(26)]
for t0, g in rain: add(X, drop(g, rng.uniform(450, 900), rng.uniform(1300, 2200), rng.uniform(.1, .2)), t0)
add(X, lp(noise(1.6), 2200) * np.sin(np.pi * np.linspace(0, 1, int(1.6 * SR))) * .06, S[3] + .05)  # hafif su şırıltısı
# 5) yeşerme: parıltı
add(X, sparkle(.55, .6), S[4]); add(X, whoosh(.4, .25, True), S[4] - .05)
# 6) son kart
add(X, pop(.5, 1000, 400, .12), S[5]); add(X, ding(1568, .3, 1.2), S[5] + .08)
# ukulele final akoru
strum(M, chords[0][0], S[5] + .02, True, .55, .02)
M = lp(tape(M, .0012, .5), 6500) * .9 + vinyl(T + .5, .006)
M = fade(M, .01, .6)
mix = M * 1.0 + X * 1.15
y = master(mix[:int(T * SR)], -16.0, -1.5, .3)
os.makedirs(W, exist_ok=True); write_wav(os.path.join(W, "y1.wav"), y); report("y1", y)
