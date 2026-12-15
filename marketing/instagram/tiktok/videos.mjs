// Sahne listeleri. kind: rec (simülatör kaydı, s=[kaynak sn başı, sonu]) | img (sabit görüntü) | end (bitiş kartı).
// Ekran güvenli alanı: yazılar y 300-1500, sağdan 150 px, alttan 350 px boş.
import path from "node:path";
import { fileURLToPath } from "node:url";
const R = f => path.join(path.dirname(fileURLToPath(import.meta.url)), "rec", f);
const Y = "#FFD23F";
const quiz = { crop: [250, 1560], w: 860, top: 640 };
const word = { crop: [250, 1050], w: 860, top: 640 };
const garden = { crop: [330, 1900], w: 700, top: 640 };
const gardenLow = { crop: [1000, 2560], w: 720, top: 640 };
export const VIDEOS = {
  sula: {
    coverAt: 0.6, end: { sub: "Unuttuğun kelime, bahçende kurur." },
    scenes: [
      { d: 2.2, kind: "rec", file: R("sula_bahce.mov"), s: [0.4, 1.6], ...garden, first: true, hook: { lines: [["Bahçendeki 7 bitki", 86], ["<b>kurudu</b>", 120]] }, sub: "7 kelimeyi unuttun" },
      { d: 2.3, kind: "rec", file: R("sula_quiz.mov"), s: [11, 19.5], ...quiz, hook: { lines: [["2 dakikada <b>sula</b>", 92]] } },
      { d: 2.2, kind: "rec", file: R("sula_quiz.mov"), s: [119, 137], ...word, hook: { lines: [["Kelimeyi <b>yaz</b>", 92]] } },
      { d: 2.0, kind: "rec", file: R("sula_quiz.mov"), s: [143, 151], ...quiz, hook: { lines: [["Doğru bildikçe", 80], ["<b>suyunu alır</b>", 96]] } },
      { d: 2.2, kind: "rec", file: R("sula_quiz.mov"), s: [281, 286], ...garden, hook: { lines: [["Hepsi <b>yeşerdi</b>", 100]] } },
      { d: 1.8, kind: "rec", file: R("sula_quiz.mov"), s: [300, 301], ...gardenLow, hook: { lines: [["2 dakika. 7 kelime.", 84]] } },
      { d: 2.0, kind: "end" },
    ],
  },
};

const grid = { crop: [260, 1700], w: 770, top: 640 };
const gimg = { ...garden };
VIDEOS.avi = {
  coverAt: 0.6, end: { sub: "Kelime Avı artık çapraz da." },
  scenes: [
    { d: 2.4, kind: "rec", file: R("kelimeavi.mov"), s: [5, 6], ...grid, first: true, hook: { lines: [["Bu ızgarada", 86], ["<b>6 kelime</b> saklı", 108]] }, sub: "Kaçını bulursun?" },
    { d: 2.6, kind: "rec", file: R("kelimeavi.mov"), s: [118, 124], ...grid, hook: { lines: [["İpucu <b>harf harf</b>", 92], ["açılıyor", 92]] } },
    { d: 2.8, kind: "rec", file: R("kelimeavi.mov"), s: [124, 134], ...grid, hook: { lines: [["Kelimeler <b>çapraz</b>", 92], ["da saklanıyor", 92]] } },
    { d: 2.2, kind: "rec", file: R("kelimeavi.mov"), s: [134, 134.5], crop: [250, 2200], w: 640, top: 640, hook: { lines: [["Sen kaçını", 92], ["<b>bulursun?</b>", 108]] } },
    { d: 2.0, kind: "end" },
  ],
};
VIDEOS.buyume = {
  coverAt: 0.6, end: { sub: "Unuttuğun kelime, bahçende kurur." },
  scenes: [
    { d: 2.6, kind: "img", file: R("bahce_5.png"), ...gimg, crop: [330, 1350], w: 800, top: 640, first: true, hook: { lines: [["Her kelime", 92], ["bir <b>bitki</b>", 108]] } },
    { d: 2.6, kind: "img", file: R("bahce_25.png"), ...gimg, hook: { lines: [["Doğru bildikçe", 84], ["<b>büyür</b>", 108]] } },
    { d: 2.8, kind: "img", file: R("bahce_25.png"), crop: [700, 1180], w: 860, top: 700, hook: { lines: [["Tekrarı geciktirirsen", 76], ["<b>susar</b> 💧", 108]] } },
    { d: 2.6, kind: "img", file: R("bahce_60_sulandi.png"), ...gimg, hook: { lines: [["Sulayınca", 84], ["<b>yeşerir</b>", 108]] } },
    { d: 2.0, kind: "end" },
  ],
};
VIDEOS.tema = {
  coverAt: 3.0, end: { sub: "Bahçeni istediğin gibi boya." },
  scenes: [
    { d: 2.4, kind: "rec", file: R("sula_bahce.mov"), s: [0.4, 1.6], ...garden, first: true, hook: { lines: [["Bahçen <b>gündüz</b>", 92]] } },
    { d: 2.6, kind: "img", file: R("tema_gece.png"), ...gimg, hook: { lines: [["... gece de", 92], ["<b>güzel</b>", 108]] } },
    { d: 2.6, kind: "img", file: R("tema_sonbahar.png"), ...gimg, hook: { lines: [["... sonbahar da", 92]] } },
    { d: 2.6, kind: "img", file: R("tema_gece.png"), ...gimg, hook: { lines: [["Gece ve Sonbahar:", 76], ["<b>Pro</b> ile", 108]] }, sub: "Gündüz teması ücretsiz" },
    { d: 2.0, kind: "end" },
  ],
};
VIDEOS.buyur = {
  coverAt: 0.6, end: { sub: "Her gün birkaç kelime." },
  scenes: [
    { d: 2.4, kind: "img", file: R("bahce_5.png"), ...gimg, crop: [330, 1350], w: 800, top: 640, first: true, hook: { lines: [["Bahçen <b>böyle</b>", 92], ["başlar: 5 bitki", 84]] } },
    { d: 2.6, kind: "img", file: R("bahce_25.png"), ...gimg, hook: { lines: [["25 kelime,", 92], ["25 bitki", 92]] } },
    { d: 2.8, kind: "img", file: R("bahce_60_sulandi.png"), ...gimg, hook: { lines: [["<b>60</b> bitki", 120]] } },
    { d: 2.0, kind: "end" },
  ],
};
