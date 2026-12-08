// Ortak sürücü: node <ad>.mjs <out.mp4>            -> video
//               node <ad>.mjs <outdir> t1 t2 ...    -> belirli anlardan PNG
//               node <ad>.mjs <outdir> cover        -> kapak.png (1080x1920, başlık ızgara kırpmasına göre aşağı alınmış)
import puppeteer from "puppeteer-core";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, "..");
export async function run(name, recFile) {
  const out = path.resolve(process.argv[2]), arg = process.argv.slice(3), cover = arg[0] === "cover", stills = cover ? [0] : arg.map(Number);
  const TL = JSON.parse(fs.readFileSync(path.join(here, name + "_tl.json"), "utf8"));
  const FPS = 30, TOTAL = TL.total * 60 / TL.bpm, N = Math.round(TOTAL * FPS);
  const b64 = f => "data:image/png;base64," + fs.readFileSync(path.join(root, "shots", f)).toString("base64");
  const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files", "--font-render-hinting=none"] });
  const page = await browser.newPage();
  await page.setViewport({ width: 1080, height: 1920, deviceScaleFactor: 1 });
  await page.evaluateOnNewDocument((i, tl) => { window.ICON = i; window.TL = tl; }, b64("icon.png"), TL);
  page.on("pageerror", e => console.log("PAGE ERROR", e.message));
  await page.goto("file://" + path.join(here, name + ".html"));
  await page.evaluate(() => window.ready);
  const ts = stills.length ? stills : Array.from({ length: N }, (_, i) => i / FPS);
  const plan = [], idx = [];
  for (const t of ts) {
    if (t >= TL.endAt) { idx.push(-1); continue; }
    const r = await page.evaluate(t => window.srcAt(t), t);
    idx.push(plan.length); plan.push([Math.round(r.s * 30) / 30, r.crop[0], r.crop[1]]);
  }
  const rf = path.join(root, "frames", name + "_src"); fs.rmSync(rf, { recursive: true, force: true });
  fs.mkdirSync(rf, { recursive: true }); fs.writeFileSync(path.join(rf, "plan.json"), JSON.stringify(plan));
  execFileSync("swift", [path.join(here, "rec_frames.swift"), path.join(here, "rec", recFile), rf, path.join(rf, "plan.json")], { stdio: "inherit" });
  const fr = i => idx[i] < 0 ? null : "file://" + path.join(rf, String(idx[i]).padStart(5, "0") + ".jpg");
  const clip = { x: 0, y: 0, width: 1080, height: 1920 };
  if (stills.length) {
    fs.mkdirSync(out, { recursive: true });
    for (let i = 0; i < ts.length; i++) { await page.evaluate((t, f, c) => window.draw(t, f, c), ts[i], fr(i), cover); await page.screenshot({ path: path.join(out, cover ? "kapak.png" : `t${ts[i].toFixed(2)}.png`), clip }); }
    await browser.close(); return;
  }
  const dir = path.join(root, "frames", name); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
  for (let i = 0; i < N; i++) { await page.evaluate((t, f) => window.draw(t, f), i / FPS, fr(i)); await page.screenshot({ path: path.join(dir, String(i).padStart(5, "0") + ".jpg"), type: "jpeg", quality: 93, clip }); }
  await browser.close();
  execFileSync("python3", [path.join(root, "yanlis_audio.py"), path.join(root, "frames", name + ".wav"), path.join(here, name + "_tl.json")], { stdio: "inherit" });
  execFileSync("swift", [path.join(root, "encode.swift"), dir, out, String(FPS), path.join(root, "frames", name + ".wav")], { stdio: "inherit" });
  fs.rmSync(dir, { recursive: true, force: true }); fs.rmSync(rf, { recursive: true, force: true });
  console.log("ok", out);
}
