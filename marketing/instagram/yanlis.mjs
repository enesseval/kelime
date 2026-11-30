// Yanlış arkadaş kelimeler Reels v2: node yanlis.mjs <out.mp4> [t ...]  (t values = stills)
import puppeteer from "puppeteer-core";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(process.argv[2]), stills = process.argv.slice(3).map(Number);
const TL = JSON.parse(fs.readFileSync(path.join(here, "yanlis_timeline.json"), "utf8"));
const FPS = 30, TOTAL = TL.total * 60 / TL.bpm;
const b64 = f => "data:image/png;base64," + fs.readFileSync(path.join(here, "shots", f)).toString("base64");
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
const page = await browser.newPage();
await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
await page.evaluateOnNewDocument((i, s, tl) => { window.ICON = i; window.SHOT = s; window.TL = tl; }, b64("icon.png"), b64("kilit-cumle.png"), TL);
page.on("pageerror", e => console.log("PAGE ERROR", e.message));
await page.goto("file://" + path.join(here, "yanlis.html"));
await page.evaluate(() => window.ready);
const clip = { x: 0, y: 0, width: 1080, height: 1920 };
if (stills.length) { fs.mkdirSync(out, { recursive: true }); for (const t of stills) { await page.evaluate(t => window.draw(t), t); await page.screenshot({ path: path.join(out, `t${t.toFixed(2)}.png`), clip }); } await browser.close(); process.exit(0); }
const dir = path.join(here, "frames", "yanlis"); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
for (let i = 0; i < Math.round(TOTAL * FPS); i++) { await page.evaluate(t => window.draw(t), i / FPS); await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip }); }
await browser.close();
execFileSync("python3", [path.join(here, "yanlis_audio.py"), path.join(here, "frames", "yanlis.wav"), path.join(here, "yanlis_timeline.json")], { stdio: "inherit" });
execFileSync("swift", [path.join(here, "encode.swift"), dir, out, String(FPS), path.join(here, "frames", "yanlis.wav")], { stdio: "inherit" });
fs.rmSync(dir, { recursive: true, force: true });
console.log("ok", out);
