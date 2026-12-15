# python3 spec.py <wav|mp4-yerine-wav> <out.png> -> spektrogram + dalga biçimi (ses sağlık kontrolü)
import sys, wave, numpy as np
from PIL import Image
w = wave.open(sys.argv[1]); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768; sr = w.getframerate()
n = 2048; hop = 512; win = np.hanning(n); fr = [np.abs(np.fft.rfft(x[i:i + n] * win)) for i in range(0, len(x) - n, hop)]
S = 20 * np.log10(np.array(fr).T[:400] + 1e-6); S = np.clip((S + 20) / 80, 0, 1)[::-1]
img = Image.fromarray((S * 255).astype("uint8")).resize((1400, 400))
wv = Image.new("L", (1400, 120), 0); pk = np.abs(x[:len(x) // 1400 * 1400]).reshape(1400, -1).max(1)
for i, p in enumerate(pk): 
    h = int(p * 60); wv.paste(255, (i, 60 - h, i + 1, 60 + h))
out = Image.new("L", (1400, 520)); out.paste(img, (0, 0)); out.paste(wv, (0, 400)); out.save(sys.argv[2])
print("tepe %.3f  kırpılan örnek %d  sessiz bölüm(>.5sn) %s" % (np.abs(x).max(), (np.abs(x) > .99).sum(), "yok" if np.convolve(np.abs(x) < 1e-3, np.ones(int(sr*.5)), "valid").max() < int(sr*.5) else "VAR"))
