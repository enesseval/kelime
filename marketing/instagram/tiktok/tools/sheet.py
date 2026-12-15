# python3 sheet.py <video> <out.jpg> [n | t1,t2,...] [crop=y0:y1 (kaynak piksel)]  -> iletişim sayfası (probe.swift kullanır)
import sys, subprocess, glob, os, tempfile, re
from PIL import Image, ImageDraw
v, out = sys.argv[1], sys.argv[2]; a = sys.argv[3] if len(sys.argv) > 3 else "8"
here = os.path.dirname(os.path.abspath(__file__))
info = subprocess.run(["swift", here + "/probe.swift", v], capture_output=True, text=True).stdout
dur = float(re.search(r"süre ([\d.]+)", info).group(1)); print(info.strip().splitlines()[-1])
ts = [float(x) for x in a.split(",")] if "," in a else [round(dur * (i + .5) / int(a), 2) for i in range(int(a))]
d = tempfile.mkdtemp()
subprocess.run(["swift", here + "/probe.swift", v, *map(str, ts), "--out", d], capture_output=True)
fs = sorted(glob.glob(d + "/t*.jpg")); ims = [Image.open(f) for f in fs]
w, h = 270, 480; n = len(ims); cols = min(n, 8); rows = (n + cols - 1) // cols
S = Image.new("RGB", (cols * w, rows * h), "#222"); dr = ImageDraw.Draw(S)
for i, im in enumerate(ims):
    im = im.copy(); im.thumbnail((w, h)); S.paste(im, ((i % cols) * w, (i // cols) * h)); dr.text(((i % cols) * w + 6, (i // cols) * h + 6), os.path.basename(fs[i])[1:-4], fill="red")
S.save(out, quality=85)
