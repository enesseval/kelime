#!/usr/bin/env python3
"""Dört tanıtımın zaman çizelgelerini (liste/bosluk/kelimeavi/hizlitekrar _tl.json) üretir: python3 make_tl.py
map: çıkış saniyesi o -> kayıt saniyesi s, kırpma (kaynak y px), kart genişliği w ve üst konumu top.
sfx: ritim yatağı + efektler (yanlis_audio.py; zaman birimi vuruş)."""
import json, os
BPM = 126
def beats(sec): return round(sec * BPM / 60, 2)
def seg(o, s, crop, w, top): return {"o": o, "s": s, "crop": crop, "w": w, "top": top}
def build(name, endAt, endSub, segs, pops=(), dings=(), extra=None):
    total = beats(endAt + 2.3)
    sfx = [[0, "thud"]]
    for m in segs[1:]: sfx.append([beats(max(0, m["o"][0] - .05)), "whoosh"])
    for t in pops: sfx.append([beats(t), "pop"])
    for t in dings: sfx.append([beats(t), "ding"])
    sfx.append([beats(endAt - .05), "whoosh"]); sfx.append([beats(endAt + .2), "thud"]); sfx.append([beats(endAt + 1.0), "chime"])
    sfx.sort(key=lambda x: x[0])
    d = {"bpm": BPM, "total": total, "endAt": endAt, "endSub": endSub, "map": segs, "sfx": sfx}
    d.update(extra or {})
    json.dump(d, open(os.path.join(os.path.dirname(__file__), name + "_tl.json"), "w"), ensure_ascii=False)
    print(name, "süre", round(endAt + 2.3, 1), "sn")

# 1) Liste içe aktar. kayıt: liste.MP4 (Bugün sekmesi 1,5-2,5 sn, atlanır; deneme satırları kısa)
build("liste", 11.2, "Kendi kelime listen", [
    seg([0, 1.8],   [0.0, 1.8],    [165, 1250], 1000, 380),   # Dosyalar: YDS listesi dosyaları
    seg([1.8, 3.2], [3.2, 5.2],    [190, 1700], 1000, 380),   # Kelimelerim > Listeler > İçe aktar
    seg([3.2, 5.8], [5.4, 10.4],   [190, 1830], 1000, 380),   # içe aktarma kutusu, Dosyadan seç, 11 kelime
    seg([5.8, 7.2], [10.6, 12.6],  [190, 1750], 1000, 380),   # liste ekranı
    seg([7.2, 8.8], [15.8, 17.7],  [190, 1800], 1000, 380),   # Listeler: widget anahtarı
    seg([8.8, 9.6], [19.0, 19.8],  [190, 2350], 700, 330),    # kilit ekranı: need
    seg([9.6, 11.2], [20.2, 21.8], [190, 2350], 700, 330),    # kilit ekranı: overwhelm (listeden)
], pops=[5.9, 9.7], dings=[5.8, 9.9], extra={"stopStart": 5.0, "stopEnd": 5.6, "hookEnd": 3.2})

# 2) Boşluğu Doldur
build("bosluk", 12.6, "Cümlede kelime öğren", [
    seg([0, 2.0],    [21.2, 22.8], [125, 1400], 1000, 410),
    seg([2.0, 3.8],  [22.9, 24.4], [125, 1400], 1000, 410),
    seg([3.8, 6.0],  [38.8, 43.4], [125, 1400], 1000, 410),
    seg([6.0, 8.2],  [46.0, 50.2], [125, 1400], 1000, 410),
    seg([8.2, 10.2], [58.0, 60.6], [125, 1400], 1000, 410),
    seg([10.2, 12.6], [66.4, 66.4], [125, 1400], 1000, 410),
], pops=[3.1, 5.4, 7.2, 9.6], dings=[3.1, 5.4, 7.2, 9.6, 10.4],
  extra={"chips": [
    {"o": [3.0, 3.8],  "en": "The food here is good.", "tr": "Buradaki yemekler güzel."},
    {"o": [5.3, 6.0],  "en": "The weather is worse today.", "tr": "Hava bugün daha kötü."},
    {"o": [7.2, 8.2],  "en": "It is almost eight o'clock.", "tr": "Saat neredeyse sekiz."},
    {"o": [9.5, 10.2], "en": "Do you remember his name?", "tr": "Onun adını hatırlıyor musun?"}]})

# 3) Kelime Avı (6 kelime; ipucu düğmesine basılan an atlanır, bitiş gösterilir)
build("kelimeavi", 13.2, "Avlayarak kelime öğren", [
    seg([0, 2.0],    [4.8, 7.6],    [390, 2000], 900, 400),
    seg([2.0, 3.8],  [7.8, 9.6],    [390, 2000], 900, 400),
    seg([3.8, 6.2],  [14.6, 18.6],  [390, 2000], 900, 400),
    seg([6.2, 8.2],  [71.2, 73.6],  [390, 2000], 900, 400),
    seg([8.2, 10.2], [85.2, 88.4],  [390, 2000], 900, 400),
    seg([10.2, 11.6], [106.3, 107.3], [390, 2000], 900, 400),
    seg([11.6, 13.2], [108.3, 108.3], [300, 1150], 900, 400),
], pops=[3.0, 4.7, 5.55, 7.4, 9.45, 11.7], dings=[3.0, 4.8, 5.6, 7.4, 9.5, 11.7],
  extra={"found": [[8.8, 1], [16.3, 2], [17.8, 3], [72.6, 4], [87.2, 5], [107.2, 6]],
         "chips": [{"o": [3.0, 3.8], "en": "although", "tr": "rağmen"}, {"o": [4.7, 5.5], "en": "recently", "tr": "son zamanlarda"},
                   {"o": [5.5, 6.2], "en": "advantage", "tr": "avantaj"}, {"o": [7.4, 8.2], "en": "possible", "tr": "mümkün"},
                   {"o": [9.45, 10.2], "en": "actually", "tr": "aslında"}]})

# 4) Hızlı Tekrar (Bugün sekmesi ve Oyna sekmesi atlanır; tur açıldıktan başlar; sonuç ekranı var)
build("hizlitekrar", 12.8, "Günde 2 dakikalık tekrar", [
    seg([0, 2.5],    [4.4, 6.9],   [330, 2560], 780, 340),
    seg([2.5, 4.0],  [7.0, 8.4],   [330, 2560], 780, 340),
    seg([4.0, 6.2],  [10.0, 17.3], [330, 2560], 780, 340),
    seg([6.2, 8.2],  [26.4, 31.4], [330, 2560], 780, 340),
    seg([8.2, 10.6], [32.0, 50.2], [330, 2560], 780, 340),
    seg([10.6, 12.8], [51.2, 51.2], [200, 1400], 900, 360),
], pops=[2.6, 5.6, 7.6, 10.8], dings=[2.6, 5.7, 7.7, 10.7],
  extra={"qs": [[4, 1], [9, 2], [18.4, 3], [23, 4], [26, 5], [32, 6], [34.8, 7], [36.8, 8], [41, 9], [45.5, 10]]})
