// 14 videoluk dizi (ses + kapak + TikTok/Instagram dışa aktarım).
//   node tiktok/v2.mjs <ad> cues                    -> work/<ad>.cues.json (ses sentezi için sahne zamanları)
//   node tiktok/v2.mjs <ad> stills <t1> <t2>...      -> out/kontrol/videolar/<ad>/t*.png
//   node tiktok/v2.mjs <ad> build <çıktı-klasörü>    -> kare üret, work/<ad>.wav ile tiktok.mp4 + instagram.mp4 + kapak.jpg
import puppeteer from "puppeteer-core";
import fs from "node:fs"; import path from "node:path";
import { execFileSync } from "node:child_process"; import { fileURLToPath } from "node:url";
import { VIDEOS } from "./videos2.mjs";
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, "..");
const [name, mode, ...rest] = process.argv.slice(2); const V = VIDEOS[name]; if (!V) throw new Error("video yok: " + name);
const FPS = 30; let t = 0; const scenes = V.scenes.map(s => { const o = { ...s, o0: t, o1: t + s.d }; t += s.d; return o; });
const TOTAL = t, N = Math.round(TOTAL * FPS);
const work = path.join(here, "work"); fs.mkdirSync(work, { recursive: true });
fs.writeFileSync(path.join(work, name + ".cues.json"), JSON.stringify({ total: TOTAL, scenes: scenes.map(s => ({ o0: s.o0, o1: s.o1, kind: s.kind, tag: s.tag || null })) }));
if (mode === "cues") { console.log(name, TOTAL.toFixed(2), "sn,", scenes.length, "sahne"); process.exit(0); }
const cov = V.cover ? { ...V.cover, o0: TOTAL + 10, o1: TOTAL + 12, d: 2, first: true } : null;
const SC = cov ? [...scenes, cov] : scenes;
const b64 = f => "data:image/png;base64," + fs.readFileSync(path.join(root, "shots", f)).toString("base64");
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
const page = await browser.newPage(); await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
await page.evaluateOnNewDocument((i, sc, theme) => { window.ICON = i; window.SC = sc; window.THEMENAME = theme; }, b64("icon.png"), SC, V.theme || "navy");
page.on("pageerror", e => console.log("PAGE ERROR", e.message));
await page.goto("file://" + path.join(here, "frame2.html")); await page.evaluate(() => window.ready);
const stills = mode === "stills" ? rest.map(Number) : null;
const ts = stills || Array.from({ length: N }, (_, i) => i / FPS);
const rf = path.join(root, "frames", "tt2_" + name); fs.rmSync(rf, { recursive: true, force: true }); fs.mkdirSync(rf, { recursive: true });
const need = {}; const items = ts.map((tt, i) => ({ tt, i })); if (cov && mode === "build") items.push({ tt: cov.o0 + .5, i: -1 });
for (const { tt, i } of items) { const k = SC.findIndex(s => tt >= s.o0 && tt < s.o1); if (k < 0) continue; const s = SC[k]; if (s.kind !== "rec") continue;
  const src = s.s[0] + (s.s[1] - s.s[0]) * Math.min(1, (tt - s.o0) / s.d); (need[k] ||= []).push([i, Math.round(src * 30) / 30]); }
const frameOf = {};
for (const [k, list] of Object.entries(need)) {
  const s = SC[k], d = path.join(rf, "s" + k); fs.mkdirSync(d, { recursive: true });
  fs.writeFileSync(path.join(d, "plan.json"), JSON.stringify(list.map(([, st]) => [st, s.crop[0], s.crop[1]])));
  execFileSync("swift", [path.join(root, "tanitim", "rec_frames.swift"), s.file, d, path.join(d, "plan.json")], { stdio: "ignore" });
  list.forEach(([i], j) => { frameOf[i] = "file://" + path.join(d, String(j).padStart(5, "0") + ".jpg"); });
}
const clip = { x: 0, y: 0, width: 1080, height: 1920 };
if (stills) { const od = path.join(root, "out", "kontrol", "videolar", name); fs.mkdirSync(od, { recursive: true });
  for (let i = 0; i < ts.length; i++) { await page.evaluate((t, f) => window.draw(t, f), ts[i], frameOf[i] || null); await page.screenshot({ path: path.join(od, `t${ts[i].toFixed(2)}.png`), clip }); }
  await browser.close(); fs.rmSync(rf, { recursive: true, force: true }); process.exit(0); }
const outDir = path.resolve(rest[0]); fs.mkdirSync(outDir, { recursive: true });
const dir = path.join(root, "frames", "tt2_" + name + "_out"); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
for (let i = 0; i < N; i++) { await page.evaluate((t, f) => window.draw(t, f), i / FPS, frameOf[i] || null); await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip }); }
if (cov) { await page.evaluate((t, f) => window.draw(t, f), cov.o0 + .5, frameOf[-1] || null); await page.screenshot({ path: path.join(outDir, "kapak.jpg"), type: "jpeg", quality: 95, clip }); }
await browser.close();
const wav = path.join(work, name + ".wav"); if (!fs.existsSync(wav)) throw new Error("ses yok: " + wav);
for (const [f, br] of [["tiktok.mp4", "10000000"], ["instagram.mp4", "12000000"]])
  execFileSync("swift", [path.join(root, "encode.swift"), dir, path.join(outDir, f), String(FPS), wav], { stdio: "inherit", env: { ...process.env, KK_BITRATE: br } });
fs.rmSync(dir, { recursive: true, force: true }); fs.rmSync(rf, { recursive: true, force: true });
console.log("ok", name, TOTAL.toFixed(1) + " sn");
