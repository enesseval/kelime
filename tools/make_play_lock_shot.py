from PIL import Image,ImageDraw,ImageFont
R='/Users/enes/Desktop/kelime/'
src=Image.open(R+'android/store-raw/kilit.png').convert('RGB')
x0,y0,x1,y1=53,217,447,1068
k=1080/(x1-x0); W,H=1080,round((y1-y0)*k)
im=Image.new('RGB',(W,H)); d=ImageDraw.Draw(im)
# gradient sampled from a column with no text
cols=[src.getpixel((400,min(y1-70,max(y0+70,y0+int(i/k))))) for i in range(H)]
import math
def sm(i,w=90):
    a=cols[max(0,i-w):i+w+1]; return tuple(round(sum(c[j] for c in a)/len(a)) for j in range(3))
for i in range(H): d.line([(0,i),(W,i)],fill=sm(i))
def f(p,s,w):
    t=ImageFont.truetype(R+p,s)
    ax=t.get_variation_axes(); v=[]
    for a in ax:
        n=a['name']; n=n.decode() if isinstance(n,bytes) else n
        v.append(w if 'eight' in n else max(a['minimum'],min(a['maximum'],72)) if 'ptical' in n else a['default'])
    t.set_variation_by_axes(v); return t
def at(x,y): return ((x-x0)*k,(y-y0)*k)
def fit(text,p,w,width):   # size that gives the measured width
    s=20
    while f(p,s,w).getlength(text)<width*k: s+=1
    return f(p,s,w)
HG,NR='Fonts/HankenGrotesk.ttf','Fonts/Newsreader.ttf'
def put(text,font,left,base,col): d.text(at(left,base),text,font=font,fill=col,anchor='ls')
put('09:41',fit('09:41',HG,300,138),181,344,(222,227,236))
put('similar',fit('similar',NR,400,162),89,470,(244,241,235))
put('sıfat · benzer',fit('sıfat · benzer',HG,500,109),89,513,(235,236,240))
im.save(R+'docs/store-shots/raw-android/kilit-ekrani.png'); print(im.size)
