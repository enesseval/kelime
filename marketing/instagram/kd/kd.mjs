// node kd.mjs <ep-dir> <out.mp4> [t ...]   (extra t = stills). Needs kd_timeline.json + kd_mix.wav (python3 kd_audio.py <ep-dir>); writes kd_cuts.json first time.
import puppeteer from "puppeteer-core";
import fs from "node:fs"; import path from "node:path";
import { execFileSync } from "node:child_process"; import { fileURLToPath } from "node:url";
import { makePlan } from "./kd_plan.mjs";
const here = path.dirname(fileURLToPath(import.meta.url)), up = path.join(here, "..");
const ep = path.resolve(process.argv[2]), outFile = path.resolve(process.argv[3]), stills = process.argv.slice(4).map(Number);
const tl = JSON.parse(fs.readFileSync(path.join(ep, "kd_timeline.json"))), plan = makePlan(tl);
fs.writeFileSync(path.join(ep, "kd_cuts.json"), JSON.stringify(plan.cuts));
const uri = f => `data:image/${f.endsWith(".png") ? "png" : "jpeg"};base64,` + fs.readFileSync(path.join(ep, f)).toString("base64");
const imgs = Object.fromEntries((plan.imgs || ["R1", "R3", "R7", "R12"]).map(k => [k, uri(k + ".jpg")]).concat([["kilit-2", uri("kilit-2.png")]]));
const FPS = 30, TOTAL = tl.total;
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
const page = await browser.newPage(); await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
await page.evaluateOnNewDocument(s => { window.KD = s; }, { imgs, plan, tl });
if (process.env.COVER) await page.evaluateOnNewDocument(() => { window.NOSUB = true; });
page.on("pageerror", e => console.log("PAGE ERROR", e.message)); page.on("console", m => { if (m.type() === "error") console.log("CONSOLE", m.text()); });
await page.goto("file://" + path.join(here, "kd.html")); await page.evaluate(() => window.storyReady);
const counts = {}; const nF = d => counts[d] ??= fs.readdirSync(path.join(ep, d)).filter(f => f.endsWith(".jpg")).length;
async function setFlow(t) {
  const tt = t >= tl.frz ? tl.frz : t, s = plan.shots.findLast(s => tt >= s.a);
  if (!s || s.kind !== "flow") { await page.evaluate(() => { window.kimg = null; }); return; }
  const idx = Math.min(nF(s.dir) - 1, Math.max(0, Math.round((s.src + (tt - s.a)) * FPS)));
  const d = "data:image/jpeg;base64," + fs.readFileSync(path.join(ep, s.dir, String(idx).padStart(5, "0") + ".jpg")).toString("base64");
  await page.evaluate(src => new Promise(r => { const im = new Image(); im.onload = () => { window.kimg = im; r(); }; im.src = src; }), d);
}
if (stills.length) { fs.mkdirSync(outFile, { recursive: true });
  for (const t of stills) { await setFlow(t); await page.evaluate(t => window.draw(t), t); await page.screenshot({ path: path.join(outFile, `t${t.toFixed(2)}.png`), clip: { x: 0, y: 0, width: 1080, height: 1920 } }); }
  await browser.close(); process.exit(0); }
const dir = path.join(here, "frames_kd"); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
for (let i = 0, n = Math.round(TOTAL * FPS); i < n; i++) { const t = i / FPS; await setFlow(t); await page.evaluate(t => window.draw(t), t);
  await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip: { x: 0, y: 0, width: 1080, height: 1920 } }); }
await browser.close(); fs.mkdirSync(path.dirname(outFile), { recursive: true });
execFileSync("swift", [path.join(up, "encode.swift"), dir, outFile, String(FPS), path.join(ep, "kd_mix.wav")], { stdio: "inherit" });
fs.rmSync(dir, { recursive: true, force: true }); console.log("OK", outFile, TOTAL);
