// Kilitli Kapı v3 renderer: window.KD = {imgs, plan, tl}; window.draw(t) paints frame t on #c (window.kimg = current Flow frame or null)
const W = 1080, H = 1920, CX = W / 2;
const cv = document.getElementById("c"), ctx = cv.getContext("2d");
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const seg = (t, a, b) => clamp((t - a) / (b - a));
const lerp = (a, b, p) => a + (b - a) * p;
const easeIO = p => (p < .5 ? 2 * p * p : 1 - Math.pow(-2 * p + 2, 2) / 2);
const easeOut = p => 1 - Math.pow(1 - p, 3);
const backOut = p => { const c = 1.9; return 1 + (c + 1) * Math.pow(p - 1, 3) + c * Math.pow(p - 1, 2); };
const rnd = n => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const { imgs: IMGS, plan: P, tl: TL } = window.KD;
const IM = {}; const loaded = Promise.all(Object.entries(IMGS).map(([k, u]) => new Promise(r => { const i = new Image(); i.onload = () => { IM[k] = i; r(); }; i.src = u; })));
window.storyReady = Promise.all([loaded, document.fonts.load("900 80px Hanken"), document.fonts.load("800 60px Hanken")]);
const COL = { E: { base: "#FFF3DF", pill: "#FFF1DA", tag: "ELİF" }, P: { base: "#F4C66E", pill: "#E8A33A", tag: "PİRİNÇ" } };
const L = TL.lines, CD = TL.cd, FRZ = TL.frz, DARK = TL.dark;
const lastShotStart = P.shots[P.shots.length - 1].a;

// grain tile
const grain = document.createElement("canvas"); grain.width = grain.height = 256;
{ const g = grain.getContext("2d"), d = g.createImageData(256, 256); for (let i = 0; i < d.data.length; i += 4) { const v = 128 + (rnd(i) - .5) * 120; d.data[i] = d.data[i + 1] = d.data[i + 2] = v; d.data[i + 3] = 255; } g.putImageData(d, 0, 0); }
const grainPat = ctx.createPattern(grain, "repeat");

function drawCover(img, z, fx, fy, ax, ay, dx, dy, rot) { // focus (fx,fy) in source fractions placed at canvas (ax*W, ay*H)
  const iw = img.width, ih = img.height, base = Math.max(W / iw, H / ih), s = base * z;
  let x = ax * W - fx * iw * s, y = ay * H - fy * ih * s;
  x = clamp(x, W - iw * s, 0); y = clamp(y, H - ih * s, 0);  // never show edges
  ctx.save(); if (rot) { ctx.translate(CX, H / 2); ctx.rotate(rot); ctx.translate(-CX, -H / 2); }
  ctx.drawImage(img, x + dx, y + dy, iw * s, ih * s); ctx.restore();
}
function camFx(t, tt) { // punches (scale), shakes (offset), cut settle
  let sc = 1, dx = 0, dy = 0;
  for (const p of P.punches) { const d = tt - p.t; if (d >= 0 && d < .5) sc += p.amp * Math.exp(-d * 9) * Math.cos(d * 6); }
  for (const c of P.cuts) { const d = tt - c; if (d >= 0 && d < .25) sc += .06 * (1 - easeOut(d / .25)); }
  for (const s of P.shakes) { const d = tt - s.t; if (d >= 0 && d < s.dur) { const k = (1 - d / s.dur) ** 2 * s.amp, n = Math.floor(tt * 60); dx += (rnd(n * 3 + 1) - .5) * 2 * k; dy += (rnd(n * 3 + 2) - .5) * 2 * k; } }
  dx += Math.sin(tt * 1.7) * 5 + Math.sin(tt * 4.1) * 2; dy += Math.cos(tt * 1.3) * 5 + Math.cos(tt * 3.7) * 2; // handheld sway
  return { sc, dx, dy };
}
const wrapRR = (x, y, w, h, r) => { ctx.beginPath(); ctx.roundRect(x, y, w, h, r); };

function phoneScene(t, p, fx) { // blurred warm backdrop (R7) + phone mockup with the real lock-screen shot, restyled warm
  const bg = IM.R7, ls = IM["kilit-2"];
  ctx.save(); ctx.filter = "blur(26px) brightness(.62) saturate(1.2) sepia(.35)"; drawCover(bg, 1.35, .5, .5, .5, .5, fx.dx * .4, fx.dy * .4, 0); ctx.restore();
  const pw = 600, ph = Math.round(pw * ls.height / ls.width), z = lerp(1.0, 1.5, easeIO(p));
  const PS = P.shots.find(s => s.kind === "phone"), slide = 1 - easeOut(seg(t, PS.a, PS.a + .45));
  ctx.save(); ctx.translate(CX + fx.dx, 720 + slide * 900 + fx.dy);
  // zoom toward the word (bottom-left of the screen)
  const tx = -pw * .26, ty = ph * .29; ctx.translate(tx * (z - 1) * -1, ty * (z - 1) * -1); ctx.scale(z * fx.sc, z * fx.sc);
  ctx.rotate(lerp(-.05, -.012, easeOut(seg(t, PS.a, PS.a + .6))));
  ctx.shadowColor = "rgba(0,0,0,.65)"; ctx.shadowBlur = 70; ctx.shadowOffsetY = 30;
  wrapRR(-pw / 2 - 16, -ph / 2 - 16, pw + 32, ph + 32, 84); ctx.fillStyle = "#16100A"; ctx.fill(); ctx.shadowColor = "transparent";
  ctx.save(); wrapRR(-pw / 2, -ph / 2, pw, ph, 70); ctx.clip();
  ctx.filter = "sepia(.85) saturate(1.5) hue-rotate(-22deg) brightness(.92) contrast(1.05)"; ctx.drawImage(ls, -pw / 2, -ph / 2, pw, ph); ctx.filter = "none";
  ctx.fillStyle = "rgba(255,150,40,.16)"; ctx.fillRect(-pw / 2, -ph / 2, pw, ph);
  // hide the widget word (foster + meaning) behind blur + frost, show "?"; replace the date with "1 Ara Sal"
  const k = pw / ls.width, sx = v => -pw / 2 + v * k, sy = v => -ph / 2 + v * k;
  const mask = (x, y, w, h, frost) => { ctx.save(); wrapRR(sx(x), sy(y), w * k, h * k, 14 * k); ctx.clip();
    ctx.filter = "blur(22px) sepia(.85) saturate(1.5) hue-rotate(-22deg) brightness(.95)"; ctx.drawImage(ls, -pw / 2, -ph / 2, pw, ph); ctx.filter = "none";
    ctx.fillStyle = `rgba(255,225,185,${frost})`; ctx.fillRect(sx(x), sy(y), w * k, h * k); ctx.restore(); };
  mask(40, 1370, 520, 120, .5);
  ctx.fillStyle = "rgba(60,30,10,.8)"; ctx.font = `800 ${58 * k}px Hanken`; ctx.textAlign = "left"; ctx.textBaseline = "middle"; ctx.fillText("?", sx(80), sy(1432));
  const ph2 = P.phone || {}, date = ph2.date === undefined ? "1 Ara Sal" : ph2.date;
  for (const m of ph2.extraMasks || []) mask(...m);
  if (date) { mask(285, 200, 260, 56, .15);
    ctx.fillStyle = "#FFEBD2"; ctx.font = `600 ${40 * k}px Hanken`; ctx.textAlign = "center"; ctx.fillText(date, sx(414), sy(230)); }
  ctx.restore();
  // glow ring on the word (foster) when Elif says "kelimeyi"
  const gl = (P.phone && P.phone.glow) || { line: 6, pre: "kelimeyi" }, gL = L[gl.line], w = gL.words.find(x => x.t.toLowerCase().startsWith(gl.pre)), gEnd = Math.min(gL.e, PS.b), gp = seg(t, w.a - .1, w.a + .2) * (1 - seg(t, gEnd - .3, gEnd + .1));
  if (gp > 0) { const gx = -pw / 2 + pw * .28, gy = -ph / 2 + ph * .795, pul = .5 + .5 * Math.sin(t * 9);
    ctx.globalAlpha = gp; ctx.strokeStyle = `rgba(255,190,80,${.55 + .35 * pul})`; ctx.lineWidth = 6; ctx.shadowColor = "rgba(255,170,60,.9)"; ctx.shadowBlur = 34;
    wrapRR(gx - pw * .22, gy - 38, pw * .44, 82, 40); ctx.stroke(); }
  ctx.restore();
}

function subtitles(t) { // bottom third, 2-4 words at a time, active word highlighted
  let li = -1; for (let i = 0; i < L.length; i++) if (t >= L[i].s - .02) li = i;
  if (li < 0) return; const ln = L[li]; if (t > ln.e + .25) return;
  const chunks = []; let cur = [];
  ln.words.forEach((w, i) => { cur.push(w); const brk = /[.?!…]$|,$|\.\.\.$/.test(w.t), next = ln.words[i + 1];
    if (cur.length >= 4 || brk || (cur.length >= 3 && next && next.t.length > 7)) { chunks.push(cur); cur = []; } });
  if (cur.length) { if (chunks.length && cur.length === 1) chunks[chunks.length - 1].push(...cur); else chunks.push(cur); }
  let ci = chunks.findIndex((c, i) => t < (chunks[i + 1] ? chunks[i + 1][0].a - .02 : 1e9)); if (ci < 0) ci = chunks.length - 1;
  const ch = chunks[ci], col = COL[ln.who]; if (t < ch[0].a - .02) return;
  const y = li === L.length - 1 ? 1335 : 1390, fs = 88, pad = 26;
  ctx.font = `900 ${fs}px Hanken`; const ws = ch.map(w => ctx.measureText(w.t.replace(/^'/, "")).width), sp = 30;
  const tot = ws.reduce((a, b) => a + b, 0) + sp * (ch.length - 1) + 2 * pad * 0, pop = easeOut(seg(t, ch[0].a - .02, ch[0].a + .12));
  ctx.save(); ctx.globalAlpha = Math.min(1, pop) * (1 - seg(t, ln.e + .1, ln.e + .25) * (ci === chunks.length - 1 ? 1 : 0));
  ctx.translate(CX, y); const sc = (.92 + .08 * pop) * Math.min(1, 940 / (tot + 60)); ctx.scale(sc, sc); ctx.textBaseline = "middle"; ctx.textAlign = "left"; ctx.lineJoin = "round";
  // name tag
  ctx.font = "800 34px Hanken"; ctx.letterSpacing = "8px"; ctx.fillStyle = col.pill; ctx.textAlign = "center"; ctx.shadowColor = "rgba(0,0,0,.8)"; ctx.shadowBlur = 10; ctx.fillText(col.tag, 0, -88); ctx.letterSpacing = "0px"; ctx.shadowColor = "transparent";
  ctx.font = `900 ${fs}px Hanken`; ctx.textAlign = "left";
  let x = -tot / 2;
  ch.forEach((w, i) => { const txt = w.t.replace(/^'/, ""), act = t >= w.a - .02 && t < (ch[i + 1] ? ch[i + 1].a - .02 : w.b + .3), wp = easeOut(seg(t, w.a - .02, w.a + .1));
    if (act) { const bw = ws[i] + 40, k = 1 + .12 * (1 - wp); ctx.save(); ctx.translate(x + ws[i] / 2, 0); ctx.scale(k, k);
      ctx.fillStyle = col.pill; ctx.shadowColor = "rgba(0,0,0,.5)"; ctx.shadowBlur = 20; ctx.shadowOffsetY = 6; wrapRR(-bw / 2, -66, bw, 132, 40); ctx.fill(); ctx.shadowColor = "transparent";
      ctx.fillStyle = "#2A1A0C"; ctx.textAlign = "center"; ctx.fillText(txt, 0, 4); ctx.restore(); }
    else { ctx.lineWidth = 16; ctx.strokeStyle = "rgba(24,12,4,.92)"; ctx.shadowColor = "rgba(0,0,0,.6)"; ctx.shadowBlur = 16; ctx.strokeText(txt, x, 4); ctx.shadowColor = "transparent";
      ctx.fillStyle = col.base; ctx.globalAlpha *= 1; ctx.fillText(txt, x, 4); }
    x += ws[i] + sp; });
  ctx.restore();
}

function hookCard(t) { // frame 0 fully drawn; fades out at the first cut to Elif
  const a = 1 - seg(t, P.hook.end, P.hook.end + .3), ls = P.hook.lines, fs = 118, lh = 128, y0 = 330;
  ctx.save(); ctx.globalAlpha = a; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.lineJoin = "round";
  ls.forEach((s, i) => { const y = y0 + i * lh, big = i === 1; ctx.font = `900 ${big ? fs + 10 : fs}px Hanken`;
    ctx.lineWidth = 22; ctx.strokeStyle = "rgba(20,10,3,.95)"; ctx.shadowColor = "rgba(0,0,0,.7)"; ctx.shadowBlur = 30; ctx.strokeText(s, CX, y); ctx.shadowColor = "transparent";
    ctx.fillStyle = big ? "#FFB347" : "#FFF3DF"; ctx.fillText(s, CX, y); });
  ctx.restore();
}

function cornerCard(t) { // small "previous answer" pill under the hook
  const a = 1 - seg(t, P.corner.end, P.corner.end + .3); ctx.save(); ctx.globalAlpha = a;
  ctx.font = "800 44px Hanken"; const tw = ctx.measureText(P.corner.text).width + 70, y = 590;
  wrapRR(CX - tw / 2, y, tw, 78, 39); ctx.fillStyle = "rgba(22,12,5,.8)"; ctx.fill(); ctx.lineWidth = 3; ctx.strokeStyle = "rgba(232,163,58,.85)"; ctx.stroke();
  ctx.fillStyle = "#FFE9C4"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.fillText(P.corner.text, CX, y + 41); ctx.restore();
}

function ending(t) {
  if (t < lastShotStart) return;
  const a = easeOut(seg(t, lastShotStart + .05, lastShotStart + .4));
  // dark question card (only top element)
  ctx.save(); ctx.globalAlpha = a; ctx.translate(0, (1 - a) * -30);
  const EN = P.ending || { q: "Kapı hangi kelimeyle açılır?", ch: ["CURIOUS", "BRAVE"], fs: 54, y: 180 }, bh0 = EN.fs * 2.1;
  ctx.font = `800 ${EN.fs}px Hanken`; const q = EN.q, w = ctx.measureText(q).width + EN.fs * 1.9;
  ctx.shadowColor = "rgba(0,0,0,.5)"; ctx.shadowBlur = 30; wrapRR(CX - w / 2, EN.y, w, bh0, bh0 / 2); ctx.fillStyle = "rgba(22,12,5,.78)"; ctx.fill(); ctx.shadowColor = "transparent";
  ctx.lineWidth = 3; ctx.strokeStyle = "rgba(232,163,58,.8)"; ctx.stroke();
  ctx.fillStyle = "#FFE9C4"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.fillText(q, CX, EN.y + bh0 / 2 + 2); ctx.restore();
  // buttons slam in
  const ch = EN.ch, cols = ["#E49839", "#2E5B86"], bw = 440, bh = 150, gap = 36, x0 = CX - (bw * 2 + gap) / 2;
  ch.forEach((c, i) => { const s0 = lastShotStart + .12 + i * .14, p = seg(t, s0, s0 + .4); if (p <= 0) return;
    const sc = lerp(1.9, 1, backOut(p)), by = 1520, bx = x0 + i * (bw + gap);
    ctx.save(); ctx.translate(bx + bw / 2, by + bh / 2); ctx.scale(sc, sc); ctx.globalAlpha = Math.min(1, p * 3);
    ctx.shadowColor = "rgba(0,0,0,.6)"; ctx.shadowBlur = 30; ctx.shadowOffsetY = 12; wrapRR(-bw / 2, -bh / 2, bw, bh, 46); ctx.fillStyle = cols[i]; ctx.fill(); ctx.shadowColor = "transparent";
    ctx.lineWidth = 4; ctx.strokeStyle = "rgba(255,240,215,.55)"; ctx.stroke();
    ctx.fillStyle = i ? "#FFF3DF" : "#2A1A0C"; ctx.font = "900 62px Hanken"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.fillText(c, 0, 3); ctx.restore(); });
  // countdown 3-2-1
  if (t >= CD && t < FRZ && !window.NOSUB) { const n = 3 - Math.floor(t - CD), p = (t - CD) % 1, k = lerp(1.7, 1, easeOut(seg(p, 0, .22))) * (1 + .04 * p);
    ctx.save(); ctx.translate(CX, (P.ending && P.ending.cdY) || 500); ctx.scale(k, k); ctx.globalAlpha = Math.min(1, p * 8) * (1 - seg(p, .85, 1) * .35);
    ctx.font = "900 300px Hanken"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.lineJoin = "round";
    ctx.shadowColor = "rgba(255,140,30,.7)"; ctx.shadowBlur = 60; ctx.lineWidth = 34; ctx.strokeStyle = "rgba(30,14,4,.9)"; ctx.strokeText(n, 0, 0); ctx.shadowColor = "transparent";
    ctx.fillStyle = n === 1 ? "#FF7A2E" : "#FFD27A"; ctx.fillText(n, 0, 0);
    ctx.lineWidth = 8; ctx.strokeStyle = `rgba(255,210,122,${.7 * (1 - p)})`; ctx.beginPath(); ctx.arc(0, 0, 190 + 170 * p, 0, 7); ctx.stroke(); ctx.restore(); }
}

window.draw = function (t) {
  const tt = t >= FRZ ? FRZ : t;                       // freeze the picture on "1"
  const fx = camFx(t, tt);
  let shot = P.shots[0]; for (const s of P.shots) if (tt >= s.a) shot = s;
  const p = clamp((tt - shot.a) / (Math.min(shot.b, TL.total) - shot.a));
  ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.fillStyle = "#0A0603"; ctx.fillRect(0, 0, W, H);
  if (shot.kind === "phone") phoneScene(tt, p, fx);
  else {
    const img = shot.kind === "flow" ? window.kimg : IM[shot.key];
    if (img) { const z = lerp(shot.z[0], shot.z[1], easeIO(p)) * fx.sc, fcs = shot.f, a = shot.anc || [.5, .5];
      drawCover(img, z, lerp(fcs[0][0], fcs[1][0], p), lerp(fcs[0][1], fcs[1][1], p), a[0], a[1], fx.dx, fx.dy, Math.sin(tt * .6) * .006); }
  }
  // grade: warm soft-light + vignette (+ red pulse) + grain
  ctx.globalCompositeOperation = "soft-light"; ctx.fillStyle = "rgba(255,150,50,.34)"; ctx.fillRect(0, 0, W, H);
  ctx.globalCompositeOperation = "multiply"; const g = ctx.createRadialGradient(CX, 900, 450, CX, 960, 1300); g.addColorStop(0, "rgba(255,255,255,1)"); g.addColorStop(1, "rgba(52,30,14,1)"); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  ctx.globalCompositeOperation = "source-over";
  let red = 0; for (const r of P.red) { const d = tt - r; if (d >= 0 && d < .38) red = Math.max(red, Math.exp(-d * 7)); }
  if (tt > P.red[0] - .05 && tt < P.redEnd + .3) red = Math.max(red, .22 * (1 - seg(tt, P.redEnd - .1, P.redEnd + .3)));
  if (red > 0) { const r = ctx.createRadialGradient(CX, 960, 300, CX, 960, 1250); r.addColorStop(0, "rgba(120,10,0,0)"); r.addColorStop(1, `rgba(150,12,0,${.7 * red})`); ctx.fillStyle = r; ctx.fillRect(0, 0, W, H); }
  ctx.globalCompositeOperation = "overlay"; ctx.globalAlpha = .13; ctx.save(); ctx.translate(Math.floor(rnd(Math.floor(t * 30)) * 256), Math.floor(rnd(Math.floor(t * 30) + 9) * 256)); ctx.fillStyle = grainPat; ctx.fillRect(-256, -256, W + 512, H + 512); ctx.restore();
  ctx.globalCompositeOperation = "source-over"; ctx.globalAlpha = 1;
  // cut flash
  for (const c of P.cuts) { const d = t - c; if (d >= 0 && d < .12) { ctx.fillStyle = `rgba(255,236,200,${.32 * (1 - d / .12)})`; ctx.fillRect(0, 0, W, H); } }
  if (t >= DARK) { const a = easeOut(seg(t, DARK, DARK + .5)) * .86; ctx.fillStyle = `rgba(14,8,3,${a})`; ctx.fillRect(0, 0, W, H); }
  if (P.hook && t < P.hook.end + .3) hookCard(t);
  if (P.corner && t < P.corner.end + .3) cornerCard(t);
  if (!window.NOSUB) subtitles(t);
  ending(t);
  if (t >= FRZ) { const f = 1 - seg(t, FRZ, FRZ + .3); if (f > 0) { ctx.fillStyle = `rgba(255,240,215,${f})`; ctx.fillRect(0, 0, W, H); }
    const a = easeOut(seg(t, DARK + .25, DARK + .85)); ctx.save(); ctx.globalAlpha = a; ctx.translate(0, (1 - a) * 18);
    ctx.font = "800 84px Hanken"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.shadowColor = "rgba(0,0,0,.7)"; ctx.shadowBlur = 24; ctx.fillStyle = "#FFE9C4"; ctx.fillText("Devamı gelecek...", CX, 930);
    ctx.font = "700 34px Hanken"; ctx.letterSpacing = "10px"; ctx.fillStyle = "rgba(244,198,110,.8)"; ctx.fillText("KİLİTLİ KAPI", CX + 5, 1030); ctx.restore(); }
};
