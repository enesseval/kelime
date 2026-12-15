// 14 videolük dizi: sahne listeleri. kind: rec | img | custom | end. Güvenli alan: yazı y 300-1500, sağdan 150, alttan 350 boş.
import path from "node:path"; import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url));
const R = f => path.join(here, "rec", f), T = f => path.join(here, "..", "tanitim", "rec", f);
const quizWord = { crop: [250, 1050], w: 860, top: 640 };
const garden = { crop: [330, 1700], w: 700, top: 640 };
export const VIDEOS = {};

VIDEOS.y1 = {
  theme: "green",
  cover: { kind: "rec", file: R("sula_bahce.mov"), s: [0.4, 0.4], ...garden, w: 900, left: 90, top: 420, dim: true, big: { left: 90, top: 780, size: 170, html: "BİTKİM<br><b>SUSADI</b>" } },
  scenes: [
    { d: 2.2, tag: "garden", kind: "rec", file: R("sula_bahce.mov"), s: [0.4, 1.6], ...garden, first: true, subTop: 1480, hook: { lines: [["Bitkim susadı.", 100], ["Suyu da <b>İngilizce kelime</b>", 66]] }, sub: "60 bitkiden 7'si susamış" },
    { d: 2.4, tag: "think", kind: "rec", file: R("sula_quiz.mov"), s: [119, 119.5], ...quizWord, over: [["bar", { top: 1320 }]], hook: { lines: [["Sulamak için:", 76], ["<b>soğuk</b> = ?", 112]] } },
    { d: 2.4, tag: "type", kind: "rec", file: R("sula_quiz.mov"), s: [119.5, 127.5], ...quizWord, hook: { lines: [["Harf harf <b>yaz</b>", 96]] } },
    { d: 2.2, tag: "right", kind: "rec", file: R("sula_quiz.mov"), s: [133, 135], crop: [250, 2480], w: 640, top: 600, hook: { lines: [["Doğru bildin,", 84], ["<b>suyunu aldı</b>", 100]] } },
    { d: 2.2, tag: "grown", kind: "rec", file: R("sula_quiz.mov"), s: [281, 286], ...garden, subTop: 1480, hook: { lines: [["Bitkim <b>yeşerdi</b>", 100]] }, sub: "Bugün hepsi sulandı." },
    { d: 2.6, tag: "end", kind: "end", q: "Sen hangi kelimeyle sulardın?" },
  ],
};
