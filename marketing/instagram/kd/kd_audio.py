#!/usr/bin/env python3
"""Kilitli Kapı v3 (iki karakter, anlatıcı yok): kd_audio.py <ep-dir> -> <ep-dir>/kd_timeline.json + kd_mix.wav
Satırlar baştan/sondan kırpılır, 0.45 sn'den uzun iç boşluklar 0.45'e sıkıştırılır, satırlar <=0.06 sn aralıkla dizilir.
SFX (whoosh, boom, drone, geri sayım tikleri) burada sentezlenir; kesim zamanları kd_cuts.json'dan (kd.mjs yazar) değil, kd_timeline.json içindeki "cuts"tan gelir."""
import sys, json, subprocess, wave, os
import numpy as np
ep = sys.argv[1]; SR = 44100
LINES = [("v2_01_elif.mp3","E","Bu anahtarda benim adım yazıyor... ama ben bu binaya hiç gelmedim."),
 ("v2_02_pirinc.mp3","P","Dur! Bir adım daha atarsan bu kapı sonsuza kadar kilitlenir."),
 ("v2_03_elif.mp3","E","Kim konuştu?!"),
 ("v2_04_pirinc.mp3","P","Anahtar yetmez. Bu kapı tek bir kelimeyle açılır."),
 ("v2_05_elif.mp3","E","Bir not... 'Bu kapı, MERAKLI olanı sever.'"),
 ("v2_06_pirinc.mp3","P","Türkçe olmaz. İngilizcesini söyle. Yanlış söylersen... bir daha açılmam."),
 ("v2_07_elif.mp3","E","Dur... bu kelimeyi dün kilit ekranımda görmüştüm!"),
 ("v2_08_pirinc.mp3","P","Üç saniyen var.")]
_cfg=os.path.join(ep,"kd_lines.json")
VARIANT=""
if os.path.exists(_cfg):
    _d=json.load(open(_cfg))
    if isinstance(_d,dict): VARIANT=_d.get("variant","cold"); LINES=[tuple(x) for x in _d["lines"]]
    else: VARIANT="cold"; LINES=[tuple(x) for x in _d]
MAXGAP, GAP, H = (0.28 if os.path.exists(_cfg) else 0.45), 0.04, SR // 100
def load(f):
    subprocess.check_call(["afconvert","-f","WAVE","-d",f"LEI16@{SR}","-c","1",os.path.join(ep,f),"/tmp/kd_x.wav"])
    w = wave.open("/tmp/kd_x.wav"); return np.frombuffer(w.readframes(w.getnframes()),"<i2").astype(np.float32)/32768
def process(x):
    x = x/max(1e-6,np.abs(x).max())
    e = np.array([np.sqrt(np.mean(x[k:k+H]**2)) for k in range(0,len(x)-H,H)]); v = e > 0.03*e.max()
    idx = np.where(v)[0]; a, b = idx[0], idx[-1]+1
    runs=[]; s=None
    for i in range(a,b):
        if v[i] and s is None: s=i
        if not v[i] and s is not None: runs.append([s,i]); s=None
    if s is not None: runs.append([s,b])
    m=[runs[0]]
    for r in runs[1:]:
        if r[0]-m[-1][1] < 12: m[-1][1]=r[1]
        else: m.append(r)
    out=[]; voiced=[]; pos=0
    for k,(s,t) in enumerate(m):
        if k>0:
            gap=min(MAXGAP,(s-m[k-1][1])/100); n=int(gap*SR)
            out.append(np.zeros(n,np.float32)); pos+=n
        seg=x[s*H:t*H]; seg=seg.copy(); f=int(.004*SR); seg[:f]*=np.linspace(0,1,f); seg[-f:]*=np.linspace(1,0,f)
        out.append(seg); voiced.append((pos/SR,(pos+len(seg))/SR)); pos+=len(seg)
    return np.concatenate(out), voiced
tl=[]; chunks=[]; t=0.12
for k,(f,who,text) in enumerate(LINES):
    y,vo = process(load(f)); start=t
    chunks.append((start,y)); end=start+len(y)/SR
    # words: letter-weighted over voiced time only
    words=text.split(); let=lambda w: max(2,len([c for c in w if c.isalnum()]))
    wt=[let(w)+(2 if w[-1] in ".?!" else 0) for w in words]; tot=sum(wt)
    vt=sum(b-a for a,b in vo)
    def real(c):  # voiced-time offset -> time inside the line
        for a,b in vo:
            if c <= b-a+1e-9: return a+c
            c -= b-a
        return vo[-1][1]
    acc=0; ws=[]
    for w,q in zip(words,wt):
        a=real(vt*acc/tot); acc+=q; b=real(vt*(acc-(2 if w[-1] in ".?!" else 0))/tot); ws.append({"t":w,"a":round(start+a,3),"b":round(start+b,3)})
    tl.append({"who":who,"file":f,"s":round(start,3),"e":round(end,3),"words":ws,"voiced":[[round(start+a,3),round(start+b,3)] for a,b in vo]})
    t = end + (0.1 if (k==6 and not VARIANT=="ep2") else GAP) 
last=tl[-1]["e"]; CD=last+0.2   # countdown 3 at CD
FRZ=CD+3.0; DARK=FRZ+0.25; TOTAL=round(FRZ+2.2,2)
cuts=[]  # filled by kd.mjs-independent list: computed here so audio and picture agree
json.dump({"variant":VARIANT,"lines":tl,"cd":round(CD,3),"frz":round(FRZ,3),"dark":round(DARK,3),"total":TOTAL},open(os.path.join(ep,"kd_timeline.json"),"w"),ensure_ascii=False,indent=1)
print("total",TOTAL,[ (l["s"],l["e"]) for l in tl])

# ---- audio mix ----
cutfile=os.path.join(ep,"kd_cuts.json")
CUTS=json.load(open(cutfile)) if os.path.exists(cutfile) else [l["s"]-0.03 for l in tl[1:]]
n=int(TOTAL*SR); tt=np.arange(n)/SR; rng=np.random.default_rng(3)
voice=np.zeros(n,np.float32)
for st,y in chunks:
    i=int(st*SR); voice[i:i+len(y)]+=y[:max(0,min(len(y),n-i))]
sfx=np.zeros(n,np.float32)
def at(sig,start,g=1.0):
    i=int(start*SR)
    if i<0 or i>=n: return
    j=min(n,i+len(sig)); sfx[i:j]+=g*sig[:j-i]
def lp(x,k): return np.convolve(x,np.ones(k)/k,"same")
def whoosh(d=.28):
    k=np.arange(int(d*SR))/SR; nz=rng.standard_normal(len(k)).astype(np.float32)
    f=lp(nz,6)-lp(nz,60)   # band-ish
    return f*np.sin(np.pi*np.clip(k/d,0,1))**1.5
def boom():
    k=np.arange(int(2.4*SR))/SR; f=44+90*np.exp(-k*11)
    s=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-k*2.1); c=lp(rng.standard_normal(len(k)),40)*np.exp(-k*9)
    return (s+0.9*c).astype(np.float32)
def tick(p=1.0):
    k=np.arange(int(.35*SR))/SR; th=np.sin(2*np.pi*(150*p)*k)*np.exp(-k*16); cl=lp(rng.standard_normal(len(k)),12)*np.exp(-k*70)
    return (th+0.7*cl).astype(np.float32)
for c in CUTS: at(whoosh(),c-0.12,0.55)
def wd(i,pre): return [x for x in tl[i]["words"] if x["t"].lower().startswith(pre)][-1]["a"]
if VARIANT=="ep2":
    at(boom(),max(0,tl[0]["s"]-0.03),1.7)
    at(whoosh(.2),tl[1]["s"]-0.1,.6); at(boom()*0.6,wd(1,"adım")-0.03,0.9)
    at(boom()*0.7,tl[2]["s"]-0.03,1.0)
    hb=wd(4,"söylersen")
    for q in range(3): at(boom()[:int(.5*SR)]*0.5,hb+q*0.38,0.9)
    SW0=tl[3]["s"]; R0=wd(4,"anahtarın")
else:
    bt=CUTS[0] if len(CUTS)>0 else tl[1]["s"]
    at(boom(),tl[1]["s"]-0.03,1.7)
    if os.path.exists(_cfg): at(boom(),max(0,tl[0]["s"]-0.03),1.7)
    at(whoosh(.2),tl[2]["s"]-0.1,.6)
    at(boom()*0.6,tl[2]["s"]-0.03,0.9)
    # red-pulse heartbeat under "bir daha açılmam"
    w6=tl[5]["words"]; hb=[x for x in w6 if x["t"].lower().startswith("bir")][-1]["a"]
    for q in range(3): at(boom()[:int(.5*SR)]*0.5,hb+q*0.38,0.9)
    SW0=tl[6]["s"]; R0=tl[7]["s"]
for q,p in enumerate((1.0,1.0,1.0)): at(tick(p),CD+q,1.4)   # 3,2,1
at(boom(),FRZ,1.9); at(whoosh(.5),FRZ-0.4,0.9)
# drone: low sine/saw stack, detuned beating, tremolo; swells into the countdown
sw=0.55+0.45*np.clip((tt-SW0)/(CD-SW0),0,1)
dr=np.zeros(n,np.float32)
for f,a in ((55,1.0),(55.4,0.8),(82.4,.5),(110.5,.3),(164.8,.12)):
    dr+=a*(np.sin(2*np.pi*f*tt)+0.25*np.sin(4*np.pi*f*tt))
dr*=0.75+0.25*np.sin(2*np.pi*0.23*tt)
nz=lp(rng.standard_normal(n).astype(np.float32),300); dr+=3*nz/np.abs(nz).max()*0.4
dr*=sw; dr/=np.abs(dr).max()
rise=np.zeros(n,np.float32); r0=R0; i0=int(r0*SR); k=np.arange(int((FRZ-r0)*SR))/SR; L=k[-1]
rise[i0:i0+len(k)]=(np.sin(2*np.pi*np.cumsum(90+260*(k/L)**2)/SR)*(k/L)**2*0.5).astype(np.float32)[:n-i0]

fade=np.clip((TOTAL-tt)/0.8,0,1)*np.clip(tt/0.05,0,1)
duck=1-0.35*(np.abs(voice)>0.02)   # crude: not needed, keep drone constant but low
mix=0.95*voice+0.14*dr+0.18*rise+0.55*sfx/max(1,np.abs(sfx).max())*1.0
mix*=fade; mix=np.tanh(mix*1.15)/np.tanh(1.15)*0.95
o=wave.open(os.path.join(ep,"kd_mix.wav"),"wb"); o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((mix*32767).astype("<i2").tobytes()); o.close()
