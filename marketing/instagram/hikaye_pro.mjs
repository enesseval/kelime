// Haftalık özet → Pro hikâyesi: node hikaye_pro.mjs <out-dir>  (hikaye-1.png, hikaye-2.png)
import puppeteer from "puppeteer-core";
import path from "node:path";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url)), out = path.resolve(process.argv[2]);
const b = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", args: ["--allow-file-access-from-files"] });
const p = await b.newPage(); await p.setViewport({ width: 1080, height: 1920 });
await p.goto("file://" + path.join(here, "hikaye_pro.html")); await p.evaluate(() => document.fonts.ready);
for (const i of [1, 2]) await (await p.$("#f" + i)).screenshot({ path: path.join(out, `hikaye-${i}.png`) });
await b.close();
