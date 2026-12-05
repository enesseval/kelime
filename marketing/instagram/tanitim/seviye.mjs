// Cmt 05.12 seviye tanıtımı: node tanitim/bulmaca.mjs <out.mp4> [t ...]
import puppeteer from "puppeteer-core";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, "..");
const out = path.resolve(process.argv[2]), stills = process.argv.slice(3).map(Number);
const TL = JSON.parse(fs.readFileSync(path.join(here, "seviye_tl.json"), "utf8"));
const FPS = 30, TOTAL = TL.total * 60 / TL.bpm, N = Math.round(TOTAL * FPS);
const b64 = f => "data:image/png;base64," + fs.readFileSync(path.join(root, "shots", f)).toString("base64");
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
const page = await browser.newPage();
await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
await page.evaluateOnNewDocument((i, tl) => { window.ICON = i; window.TL = tl; }, b64("icon.png"), TL);
page.on("pageerror", e => console.log("PAGE ERROR", e.message));
await page.goto("file://" + path.join(here, "seviye.html"));
await page.evaluate(() => window.ready);
// source frames: one per output frame before the end card
const ts = stills.length ? stills : Array.from({ length: N }, (_, i) => i / FPS);
const plan = [], idx = [];
for (const t of ts) {
  if (t >= TL.seg.E[0]) { idx.push(-1); continue; }
  const s = await page.evaluate(t => window.srcAt(t), t), c = t >= TL.seg.D[0] ? TL.crop.D : TL.crop.G;
  idx.push(plan.length); plan.push([Math.round(s * 30) / 30, c[0][0], c[0][1]], [Math.round(s * 30) / 30, c[1][0], c[1][1]]);
}
const rf = path.join(root, "frames", "seviye_src"); fs.rmSync(rf, { recursive: true, force: true });
fs.mkdirSync(rf, { recursive: true }); fs.writeFileSync(path.join(rf, "plan.json"), JSON.stringify(plan));
execFileSync("swift", [path.join(here, "rec_frames.swift"), path.join(here, "rec", "seviye.MP4"), rf, path.join(rf, "plan.json")], { stdio: "inherit" });
const fr = i => idx[i] < 0 ? null : ["file://" + path.join(rf, String(idx[i]).padStart(5, "0") + ".jpg"), "file://" + path.join(rf, String(idx[i] + 1).padStart(5, "0") + ".jpg")];
const clip = { x: 0, y: 0, width: 1080, height: 1920 };
if (stills.length) { fs.mkdirSync(out, { recursive: true }); for (let i = 0; i < ts.length; i++) { await page.evaluate((t, f) => window.draw(t, f), ts[i], fr(i)); await page.screenshot({ path: path.join(out, `t${ts[i].toFixed(2)}.png`), clip }); } await browser.close(); process.exit(0); }
const dir = path.join(root, "frames", "seviye"); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
for (let i = 0; i < N; i++) { await page.evaluate((t, f) => window.draw(t, f), i / FPS, fr(i)); await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip }); }
await browser.close();
execFileSync("python3", [path.join(root, "yanlis_audio.py"), path.join(root, "frames", "seviye.wav"), path.join(here, "seviye_tl.json")], { stdio: "inherit" });
execFileSync("swift", [path.join(root, "encode.swift"), dir, out, String(FPS), path.join(root, "frames", "seviye.wav")], { stdio: "inherit" });
fs.rmSync(dir, { recursive: true, force: true }); fs.rmSync(rf, { recursive: true, force: true });
console.log("ok", out);
