// Ortak: dört yeni tanıtım şablonu (liste, bosluk, kelimeavi, hizlitekrar) için çerçeve.
// Her .html kendi window.overlay(t, s, m) işlevini tanımlar; burada kayıt kareleri, kesim parlaması ve bitiş kartı var.
const TL = window.TL, ICON = window.ICON;
const CL = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), ez = x => 1 - Math.pow(1 - CL(x), 3), spring = x => { x = CL(x); return x >= 1 ? 1 : 1 - Math.exp(-7 * x) * Math.cos(11 * x); };
const lin = (t, a, b, x, y) => b === a ? x : x + (t - a) / (b - a) * (y - x);
const rec = document.getElementById("rec"), stage = document.getElementById("stage"), flash = document.getElementById("flash"), wrap = document.getElementById("wrap");
const segAt = t => TL.map.find(m => t >= m.o[0] && t < m.o[1]) || null;
const srcOf = (t, m) => lin(t, m.o[0], m.o[1], m.s[0], m.s[1]);
window.srcAt = t => { const m = segAt(t); return m ? { s: srcOf(t, m), crop: m.crop, m } : null; };
const hook = (txt, size, color, extra = "") => `<div class="hook" style="font-size:${size}px;${color ? "color:" + color + ";" : ""}${extra}">${txt}</div>`;
const chip = (en, tr, a, top, size = 88, stack = false) => { const k = spring(a / .35); return `<div class="abs" style="top:${top}px;opacity:${CL(a * 8)};transform:translateY(${(1 - k) * 60}px) scale(${.8 + .2 * k})"><div class="chip"${stack ? ' style="padding:20px 40px 24px"' : ""}><b style="font-size:${size}px">${en}</b>${stack ? `<div style="font-size:44px;font-weight:700;color:#6B655C;margin-top:8px">${tr}</div>` : `<span>${tr}</span>`}</div></div>`; };
// kartın altına kısa adım yazısı
const cap = (txt, m, a = 1) => `<div class="abs" style="top:${Math.min(1760, Math.round(m.top + (m.crop[1] - m.crop[0]) * m.w / 1242 + 36))}px;opacity:${CL(a * 6)}"><div class="hook" style="font-size:64px;color:#E8EAF4">${txt}</div></div>`;
const pill = (txt, bg = "#FFD23F", fg = "#1B1916") => `<span class="pill" style="background:${bg};color:${fg}">${txt}</span>`;
const mmss = s => { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); };
function endCard(u) {
  const k = spring(u / .5);
  let h = `<div style="position:absolute;inset:0;background:#F7F3EA"></div>`;
  h += `<div class="abs" style="top:470px;color:#1B1916;opacity:${CL(u * 5)};transform:translateY(${(1 - k) * 80}px)"><img src="${ICON}" style="width:190px;height:190px;border-radius:46px;box-shadow:0 20px 50px rgba(0,0,0,.18)"><div style="font-weight:900;font-size:110px;letter-spacing:-.02em;margin-top:30px">Kilit Kelime</div><div style="font-family:News,serif;font-style:italic;font-size:76px;margin-top:18px;color:#335AA6">${TL.endSub}</div></div>`;
  if (u > .5) { const k2 = spring((u - .5) / .4), p = x => `<span style="display:inline-block;margin:0 14px;padding:22px 50px;border-radius:44px;background:#1B1916;color:#F7F3EA;font-size:50px;font-weight:800">${x}</span>`;
    h += `<div class="abs" style="top:1200px;opacity:${CL((u - .5) * 5)};transform:scale(${.7 + .3 * k2})">${p("iPhone")}${p("Android")}</div>`; }
  return h;
}
const FLASH = TL.map.slice(1).map(m => m.o[0]).concat([TL.endAt]);
window.draw = async function (t, frame, cover) {
  wrap.style.transform = cover ? "translateY(250px)" : "none";
  let h = "";
  if (t < TL.endAt) {
    const m = segAt(t), s = srcOf(t, m);
    rec.style.width = m.w + "px"; rec.style.left = (1080 - m.w) / 2 + "px"; rec.style.top = m.top + "px";
    if (frame) { rec.src = frame; await rec.decode().catch(() => {}); }
    rec.style.display = "block";
    const u = t - m.o[0]; rec.style.transform = m === TL.map[0] ? "none" : `scale(${.955 + .045 * spring(u / .35)})`;
    h = window.overlay(t, s, m, cover);
  } else { rec.style.display = "none"; h = endCard(t - TL.endAt); }
  stage.innerHTML = h;
  let fa = 0; for (const c of FLASH) { const d = t - c; if (d >= 0 && d < .15) fa = Math.max(fa, .5 * (1 - d / .15)); }
  flash.style.opacity = fa;
};
window.ready = new Promise(r => document.fonts.ready.then(r));
