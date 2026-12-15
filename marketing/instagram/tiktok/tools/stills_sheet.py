# python3 stills_sheet.py <klasör> <out.jpg>  -> klasördeki png karelerden iletişim sayfası
import sys, glob, os
from PIL import Image, ImageDraw
fs = sorted(glob.glob(sys.argv[1] + "/t*.png")); w, h = 270, 480; cols = min(len(fs), 8); rows = (len(fs) + cols - 1) // cols
S = Image.new("RGB", (cols * w, rows * h), "#222"); d = ImageDraw.Draw(S)
for i, f in enumerate(fs):
    im = Image.open(f).convert("RGB").resize((w, h)); S.paste(im, ((i % cols) * w, (i // cols) * h)); d.text(((i % cols) * w + 6, (i // cols) * h + 6), os.path.basename(f)[1:-4], fill="red")
S.save(sys.argv[2], quality=85)
