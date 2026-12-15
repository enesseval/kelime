// Özel sahneler/bindirmeler. CUSTOM[ad](u, sahne, t, argümanlar) → html
const CL=(x,a=0,b=1)=>Math.min(b,Math.max(a,x));
const THEMES={navy:{bg:"radial-gradient(120% 70% at 50% 35%,#1d2236 0%,#0d0f17 70%)",acc:"#FFD23F"},
 green:{bg:"radial-gradient(120% 70% at 50% 35%,#1f3a2a 0%,#0c1a12 70%)",acc:"#FFD23F"},
 plum:{bg:"radial-gradient(120% 70% at 50% 35%,#3a1f4a 0%,#120a1a 70%)",acc:"#7CF0C8"},
 ink:{bg:"#0b0b0d",acc:"#FF5A5F"},
 warm:{bg:"radial-gradient(120% 70% at 50% 35%,#4a2d1d 0%,#1a0f09 70%)",acc:"#FFD23F"},
 blue:{bg:"radial-gradient(120% 70% at 50% 35%,#16365f 0%,#07101c 70%)",acc:"#8EE0FF"}};
const THEME=THEMES[window.THEMENAME||"navy"];
const CUSTOM={
 // büyük geri sayım rakamı (a.from..1), sahne süresine eşit bölünür
 count:(u,s,t,a)=>{const n=a.n||3,step=s.d/n,i=Math.min(n-1,Math.floor(u/step)),v=n-i,p=(u%step)/step;
  return `<div class="abs" style="left:0;width:930px;top:${a.top||1180}px;text-align:center;font-weight:900;font-size:${a.size||300}px;color:var(--acc);transform:scale(${1.25-.25*Math.min(1,p*4)});opacity:${1-.35*p};text-shadow:0 10px 0 rgba(0,0,0,.4)">${v}</div>`},
 // zaman çubuğu
 bar:(u,s,t,a)=>`<div class="abs" style="left:90px;width:750px;top:${a.top||1100}px;height:26px;border-radius:13px;background:rgba(255,255,255,.15)"><div style="width:${100*(1-CL(u/s.d))}%;height:100%;border-radius:13px;background:var(--acc)"></div></div>`,
 // düz metin kartı: html, top, size
 text:(u,s,t,a)=>`<div class="big" style="top:${a.top||700}px;font-size:${a.size||110}px;opacity:${CL(u*8)};transform:scale(${.92+.08*CL(u*6)})">${a.html}</div>`,
 // büyük çevirili kart (liste): tr ve en
 card:(u,s,t,a)=>{const p=CL(u*7);return `<div class="abs" style="left:60px;width:810px;top:${a.top||560}px;border-radius:50px;background:#F4F1EB;color:#1B1916;padding:70px 50px;text-align:center;box-shadow:0 30px 80px rgba(0,0,0,.5);opacity:${p};transform:translateY(${(1-p)*50}px)">${a.html}</div>`},
 // tam sahne özel: arka plan + bindirmeler
 scene:(u,s,t)=>(s.layers||[]).map(f=>CUSTOM[f[0]](u,s,t,f[1])).join(""),
};
