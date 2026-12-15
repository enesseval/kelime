// 1.4 tanıtımları (Instagram + TikTok, tek dosya): node tiktok/make.mjs <video-adı> <out-dir> [still t ...]
// Sahne listesi videos.mjs'de. Çıktı: <out-dir>/<ad>.mp4 + kapak.png ; ses yok.
import puppeteer from "puppeteer-core";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { VIDEOS } from "./videos.mjs";
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, "..");
const name = process.argv[2], outDir = path.resolve(process.argv[3]), stills = process.argv.slice(4).map(Number);
const V = VIDEOS[name]; if (!V) throw new Error("video yok: " + name);
const FPS = 30; let t = 0; const scenes = V.scenes.map(s => { const o = { ...s, o0: t, o1: t + s.d }; t += s.d; return o; });
const TOTAL = t, N = Math.round(TOTAL * FPS);
const b64 = f => "data:image/png;base64," + fs.readFileSync(path.join(root, "shots", f)).toString("base64");
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
const page = await browser.newPage();
await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
await page.evaluateOnNewDocument((i, sc, end) => { window.ICON = i; window.SC = sc; window.END = end; }, b64("icon.png"), scenes, V.end || null);
page.on("pageerror", e => console.log("PAGE ERROR", e.message));
await page.goto("file://" + path.join(here, "frame.html"));
await page.evaluate(() => window.ready);
const ts = stills.length ? stills : Array.from({ length: N }, (_, i) => i / FPS);
// kayıt sahneleri için kare planı
const rf = path.join(root, "frames", "tt_" + name); fs.rmSync(rf, { recursive: true, force: true }); fs.mkdirSync(rf, { recursive: true });
const need = {}; // sahne idx -> [[ts idx, srcTime]]
ts.forEach((tt, i) => { const k = scenes.findIndex(s => tt >= s.o0 && tt < s.o1); if (k < 0) return; const s = scenes[k]; if (s.kind !== "rec") return;
  const src = s.s[0] + (s.s[1] - s.s[0]) * Math.min(1, (tt - s.o0) / s.d); (need[k] ||= []).push([i, Math.round(src * 30) / 30]); });
const frameOf = {};
for (const [k, list] of Object.entries(need)) {
  const s = scenes[k], d = path.join(rf, "s" + k); fs.mkdirSync(d, { recursive: true });
  fs.writeFileSync(path.join(d, "plan.json"), JSON.stringify(list.map(([, st]) => [st, s.crop[0], s.crop[1]])));
  execFileSync("swift", [path.join(here, "..", "tanitim", "rec_frames.swift"), s.file, d, path.join(d, "plan.json")], { stdio: "ignore" });
  list.forEach(([i], j) => { frameOf[i] = "file://" + path.join(d, String(j).padStart(5, "0") + ".jpg"); });
}
const clip = { x: 0, y: 0, width: 1080, height: 1920 };
fs.mkdirSync(outDir, { recursive: true });
if (stills.length) { for (let i = 0; i < ts.length; i++) { await page.evaluate((t, f) => window.draw(t, f), ts[i], frameOf[i] || null); await page.screenshot({ path: path.join(outDir, `t${ts[i].toFixed(2)}.png`), clip }); } await browser.close(); process.exit(0); }
const dir = path.join(root, "frames", "tt_" + name + "_out"); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
for (let i = 0; i < N; i++) { await page.evaluate((t, f) => window.draw(t, f), i / FPS, frameOf[i] || null); await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip }); }
if (V.coverAt != null) { await page.evaluate((t, f) => window.draw(t, f), V.coverAt, frameOf[Math.round(V.coverAt * FPS)] || null); await page.screenshot({ path: path.join(outDir, "kapak.png"), clip }); }
await browser.close();
execFileSync("swift", [path.join(root, "encode.swift"), dir, path.join(outDir, name + ".mp4"), String(FPS)], { stdio: "inherit" });
fs.rmSync(dir, { recursive: true, force: true }); fs.rmSync(rf, { recursive: true, force: true });
console.log("ok", name, TOTAL.toFixed(1) + " sn");
