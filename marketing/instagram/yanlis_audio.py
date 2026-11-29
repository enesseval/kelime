#!/usr/bin/env python3
"""Reels sesi: alçak müzik yatağı + kelime geçişlerinde tik. usage: yanlis_audio.py out.wav total"""
import sys, wave, numpy as np
out, total = sys.argv[1], float(sys.argv[2]); SR = 44100
n = int(total*SR); t = np.arange(n)/SR; y = np.zeros(n)
# pad: Am-ish chord, slow tremolo, fade in/out
for f, a in [(110,.05),(164.8,.035),(220,.03),(261.6,.02)]:
    y += a*np.sin(2*np.pi*f*t)*(0.8+0.2*np.sin(2*np.pi*0.25*t))
# soft pulse on every beat (100 bpm)
beat = 60/100
for k in range(int(total/beat)):
    s = int(k*beat*SR); L = int(.12*SR); tt = np.arange(L)/SR
    seg = .09*np.sin(2*np.pi*70*tt)*np.exp(-tt*28)
    y[s:s+L] += seg[:n-s]
def tick(at, f=1800, g=.16):
    s = int(at*SR); L = int(.05*SR); tt = np.arange(L)/SR
    seg = g*np.sin(2*np.pi*f*tt)*np.exp(-tt*90); seg[:n-s] if s<n else None
    y[s:s+L] += seg[:max(0,min(L,n-s))]
for at in [0,.9,1.6,2.2,3.4,4.5,5.3,7.8,8.9,9.6,10.3,12.8,13.9,14.7,15.3,17.8,18.4,18.9,19.8]: tick(at)
for at in [3.4,7.8,12.8,17.8,21.8]: tick(at,700,.22)   # section hits
tick(2.2,300,.3); tick(9.6,300,.3); tick(14.7,300,.3)    # "değil" thud
tick(26.8,1200,.2)
y *= np.minimum(1, t/1.0)*np.minimum(1,(total-t)/1.5)
y = np.clip(y/np.max(np.abs(y))*0.7, -1, 1)
w = wave.open(out, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32767).astype(np.int16).tobytes()); w.close()
