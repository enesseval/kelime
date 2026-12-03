// Kilitli Kapı v3 plan: timeline (kd_audio.py) -> shots, punches, shakes, cuts. Used by kd.mjs (node) and shipped to kd.html.
export function makePlan(tl) {
  const L = tl.lines, b = i => +(L[i].s - 0.03).toFixed(3), end = tl.total;
  const w = (i, pre) => L[i].words.find(x => x.t.toLowerCase().replace(/[^\p{L}]/gu, "").startsWith(pre));
  if (tl.variant === "ep2") return ep2Plan(tl, L, b, end, w);
  if (tl.variant === "cold") return coldPlan(tl, L, b, end, w);
  const tBu = w(3, "bu") && L[3].words.filter(x => x.t.toLowerCase() === "bu")[0].a - 0.03;
  const tYan = w(5, "yanlış").a - 0.03;
  const shots = [
    { a: 0, b: b(1), kind: "flow", dir: "flow1_frames", src: 0, z: [1.0, 1.1], f: [[.5, .58], [.46, .64]] },
    { a: b(1), b: b(2), kind: "flow", dir: "flow3_frames", src: 0, z: [1.0, 1.18], f: [[.5, .6], [.5, .62]] },
    { a: b(2), b: b(3), kind: "flow", dir: "flow1_frames", src: 6.4, z: [1.25, 1.75], f: [[.45, .66], [.42, .68]] },
    { a: b(3), b: tBu, kind: "img", key: "R1", z: [1.15, 1.5], f: [[.53, .5], [.53, .5]] },
    { a: tBu, b: b(4), kind: "img", key: "R12", z: [1.05, 1.4], f: [[.5, .5], [.46, .46]] },
    { a: b(4), b: b(5), kind: "flow", dir: "flow2_frames", src: 0, z: [1.0, 1.22], f: [[.5, .8], [.55, .78]] },
    { a: b(5), b: tYan, kind: "img", key: "R3", z: [1.8, 2.5], f: [[.72, .46], [.72, .47]] },
    { a: tYan, b: b(6), kind: "img", key: "R1", z: [1.5, 2.1], f: [[.53, .52], [.53, .5]] },
    { a: b(6), b: b(7), kind: "phone", z: [1.0, 1.6] },
    { a: b(7), b: end + 1, kind: "flow", dir: "flow3_frames", src: 5.9, z: [1.05, 1.45], f: [[.5, .6], [.5, .6]], anc: [.5, .58] },
  ];
  const punches = [
    { t: w(0, "ama").a - 0.03, amp: .07 }, { t: w(1, "kilitlenir").a - 0.03, amp: .1 },
    { t: L[2].s, amp: .12 }, { t: w(4, "merakli") ? w(4, "merakli").a - 0.03 : L[4].s, amp: .08 },
    { t: tYan + 0.9, amp: .06 }, { t: w(6, "görmüştüm").a - 0.03, amp: .08 },
  ];
  const shakes = [{ t: b(1), amp: 30, dur: .55 }, { t: L[2].s, amp: 16, dur: .35 }, { t: b(7) + 0.05, amp: 12, dur: .3 },
    { t: tl.frz, amp: 34, dur: .45 }];
  const hb = L[5].words.filter(x => x.t.toLowerCase() === "bir").pop().a;
  return { shots, punches, shakes, cuts: shots.slice(1).map(s => +s.a.toFixed(3)), red: [hb, hb + .38, hb + .76], redEnd: L[5].e, tYan };
}

// Cold open (deneme): Pirinç "Dur!" on frame 0 with a big hook card, then Elif.
function coldPlan(tl, L, b, end, w) {
  const tBir = w(0, "bir").a - 0.03, tDaha = w(0, "daha").a - 0.03, tKadar = w(0, "kadar").a - 0.03, tBu0 = L[0].words.find(x => x.t.toLowerCase() === "bu").a - 0.03, tAma = w(2, "ama").a - 0.03;
  const tBu = L[3].words.filter(x => x.t.toLowerCase() === "bu")[0].a - 0.03, tYan = w(5, "yanlış").a - 0.03;
  const shots = [
    { a: 0, b: tBir, kind: "flow", dir: "flow3_frames", src: 5.9, z: [1.12, 1.22], f: [[.5, .6], [.5, .6]], anc: [.5, .6] },
    { a: tBir, b: tDaha, kind: "flow", dir: "flow3_frames", src: 6.2, z: [1.7, 1.95], f: [[.5, .52], [.5, .52]] },
    { a: tDaha, b: tBu0, kind: "flow", dir: "flow3_frames", src: 6.4, z: [2.3, 2.6], f: [[.5, .62], [.5, .64]] },
    { a: tBu0, b: tKadar, kind: "flow", dir: "flow3_frames", src: 6.6, z: [1.0, 1.15], f: [[.5, .6], [.5, .6]] },
    { a: tKadar, b: b(1), kind: "img", key: "R1", z: [1.2, 1.45], f: [[.53, .5], [.53, .5]] },
    { a: b(1), b: b(2), kind: "flow", dir: "flow1_frames", src: 6.4, z: [1.25, 1.75], f: [[.45, .66], [.42, .68]] },
    { a: b(2), b: tAma, kind: "flow", dir: "flow1_frames", src: 0, z: [1.0, 1.1], f: [[.5, .58], [.46, .64]] },
    { a: tAma, b: b(3), kind: "img", key: "R3", z: [1.1, 1.35], f: [[.5, .5], [.52, .5]] },
    { a: b(3), b: tBu, kind: "img", key: "R1", z: [1.15, 1.5], f: [[.53, .5], [.53, .5]] },
    { a: tBu, b: b(4), kind: "img", key: "R12", z: [1.05, 1.4], f: [[.5, .5], [.46, .46]] },
    { a: b(4), b: b(5), kind: "flow", dir: "flow2_frames", src: 0, z: [1.0, 1.22], f: [[.5, .8], [.55, .78]] },
    { a: b(5), b: tYan, kind: "img", key: "R3", z: [1.8, 2.5], f: [[.72, .46], [.72, .47]] },
    { a: tYan, b: b(6), kind: "img", key: "R1", z: [1.5, 2.1], f: [[.53, .52], [.53, .5]] },
    { a: b(6), b: b(7), kind: "phone", z: [1.0, 1.6] },
    { a: b(7), b: end + 1, kind: "flow", dir: "flow3_frames", src: 5.9, z: [1.05, 1.45], f: [[.5, .6], [.5, .6]], anc: [.5, .58] },
  ];
  const punches = [{ t: tBir, amp: .08 }, { t: w(0, "kilitlenir").a - 0.03, amp: .1 }, { t: L[1].s, amp: .12 }, { t: tAma, amp: .07 },
    { t: w(4, "merakli") ? w(4, "merakli").a - 0.03 : L[4].s, amp: .08 }, { t: tYan + 0.9, amp: .06 }, { t: w(6, "görmüştüm").a - 0.03, amp: .08 }];
  const shakes = [{ t: 0.08, amp: 30, dur: .55 }, { t: L[1].s, amp: 16, dur: .35 }, { t: b(7) + 0.05, amp: 12, dur: .3 }, { t: tl.frz, amp: 34, dur: .45 }];
  const hb = L[5].words.filter(x => x.t.toLowerCase() === "bir").pop().a;
  return { shots, punches, shakes, cuts: shots.slice(1).map(s => +s.a.toFixed(3)), red: [hb, hb + .38, hb + .76], redEnd: L[5].e, tYan,
    hook: { lines: ["BU KAPI", "TEK KELİMEYLE", "AÇILIR"], end: b(1) } };
}

// S2E2 "Unutan geçemez": key wall on frame 0 with hook, Pirinç / Elif / phone, REMEMBER vs REMIND.
function ep2Plan(tl, L, b, end, w) {
  const a = (i, pre) => w(i, pre).a - 0.03;
  const tAnahtar = a(0, "anahtar"), tUnutan = a(0, "unutan"), tAma = a(1, "ama"), tVe = a(2, "ve"), tUnuttun = a(2, "unuttun");
  const tHat = a(3, "hatırlamam"), tYan = a(4, "yanlış"), tAnahtarin = a(4, "anahtarın");
  const shots = [
    { a: 0, b: tAnahtar, kind: "flow", dir: "flow1_frames", src: 0, z: [1.0, 1.06], f: [[.5, .5], [.5, .5]] },
    { a: tAnahtar, b: tUnutan, kind: "flow", dir: "flow1_frames", src: 3.2, z: [1.0, 1.1], f: [[.5, .5], [.5, .5]] },
    { a: tUnutan, b: b(1), kind: "flow", dir: "flow3_frames", src: 5.9, z: [1.1, 1.3], f: [[.5, .6], [.5, .6]], anc: [.5, .6] },
    { a: b(1), b: tAma, kind: "img", key: "m3", z: [1.05, 1.22], f: [[.5, .45], [.5, .43]] },
    { a: tAma, b: b(2), kind: "flow", dir: "flow2_frames", src: 0, z: [1.0, 1.12], f: [[.5, .55], [.5, .55]] },
    { a: b(2), b: tVe, kind: "flow", dir: "flow3_frames", src: 6.2, z: [1.7, 1.95], f: [[.5, .52], [.5, .52]] },
    { a: tVe, b: tUnuttun, kind: "img", key: "m1", z: [1.1, 1.45], f: [[.5, .5], [.5, .5]] },
    { a: tUnuttun, b: b(3), kind: "img", key: "m3", z: [1.3, 1.5], f: [[.5, .42], [.5, .42]] },
    { a: b(3), b: tHat, kind: "phone", z: [1.0, 1.6] },
    { a: tHat, b: b(4), kind: "img", key: "m3", z: [1.5, 1.7], f: [[.5, .4], [.5, .4]] },
    { a: b(4), b: tYan, kind: "flow", dir: "flow3_frames", src: 6.4, z: [1.0, 1.2], f: [[.5, .6], [.5, .6]] },
    { a: tYan, b: tAnahtarin, kind: "flow", dir: "flow2_frames", src: 1.2, z: [1.2, 1.45], f: [[.5, .55], [.5, .55]] },
    { a: tAnahtarin, b: end + 1, kind: "flow", dir: "flow3_frames", src: 5.9, z: [1.05, 1.45], f: [[.5, .6], [.5, .6]], anc: [.5, .62] },
  ];
  const punches = [{ t: a(1, "adım"), amp: .1 }, { t: tUnuttun, amp: .09 }, { t: a(3, "görmüştüm"), amp: .08 }, { t: a(4, "hangisi"), amp: .07 }, { t: a(4, "kalır"), amp: .08 }];
  const shakes = [{ t: 0.08, amp: 22, dur: .5 }, { t: a(1, "adım"), amp: 16, dur: .35 }, { t: L[2].s, amp: 12, dur: .3 }, { t: tl.frz, amp: 34, dur: .45 }];
  const hb = w(4, "söylersen").a;
  return { shots, punches, shakes, cuts: shots.slice(1).map(s => +s.a.toFixed(3)), red: [hb, hb + .38, hb + .76], redEnd: L[4].e, tYan,
    imgs: ["R1", "R7", "m1", "m2", "m3"],
    hook: { lines: ["UNUTAN", "GEÇEMEZ"], end: tUnutan },
    corner: { text: "Geçen bölüm: CURIOUS ✓", end: tAnahtar + 0.6 },
    phone: { date: null, glow: { line: 3, pre: "kilit" }, extraMasks: [[20, 45, 220, 60, .35]] },
    ending: { q: "“Hatırlamak” hangisi?", ch: ["REMEMBER", "REMIND"], fs: 74, y: 300, cdY: 820 } };
}
