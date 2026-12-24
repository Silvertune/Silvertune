// A videóvázlatok képsorai. Egy kép: d = hossz (mp), say = felirat (több darab is lehet), cam = [honnan, hova, látószög],
// put = [ki, x, z, merre néz (fok), { walk, size, face, point, y }]; 0 fok = -Z, 180 = +Z, 90 = -X, -90 = +X felé.
const mix = (a, b, k) => a + (b - a) * k, ease = (k) => k * k * (3 - 2 * k), step = 7.5;
const move = (a, b) => (t, k) => [a[0].map((v, i) => mix(v, b[0][i], ease(k))), a[1].map((v, i) => mix(v, b[1][i], ease(k))), mix(a[2] ?? 60, b[2] ?? 60, k)];
const steps = (d) => [...Array(Math.floor(d / .42))].map((_, i) => [i * .42 + .1, "step"]);
const END = (say, mood = "dusk") => ({ d: 3.2, mood, say, title: true, cam: move([[9, 7, -52], [0, 30, 0], 62], [[5, 7, -47], [0, 31, 0], 58]), sfx: [[0, "bell"]] });
// Körbe járó szomszédok a téren
const crowd = (t, who, stop) => who.map((n, i) => { const a = i / who.length * 6.283 + (stop ?? t) * .32, r = 14.5 + i % 2 * 2; return [n, Math.cos(a) * r, Math.sin(a) * r, Math.atan2(Math.sin(a), -Math.cos(a)) * 57.3, { walk: stop === undefined ? t * step + i : 0 }]; });
const ALL = ["N2", "N3", "N4", "N5", "N6", "N7", "N8", "N9"], ROW = (f) => ALL.map((n, i) => [n, -12.25 + i * 3.5, -44 - (i % 2) * 2.4, 180, f?.(n, i) ?? {}]);

export const SHOTS = {
  // --- ikon és borítóképek (frame = méret képpontban)
  icon: [{ d: 1, frame: [1024, 1024], mood: "dusk", cam: [[-1.4, 8, -34.2], [-1, 12.6, -26], 46], put: [["Smiler", 0.55, -26.6, 10]], at: () => ({ lights: [[-3.5, 12, -36]] }) }],
  cover1: [{ d: 1, frame: [1920, 1080], mood: "dusk", cam: [[0, 6.4, -27], [0, 4.4, -44], 44], put: ["N2", "N3", "N4", "N5", "N6", "N7", "N8"].map((n, i) => [n, -9.6 + i * 3.2, -42 - (i % 2) * 1.6, 180, n === "N5" ? { face: "none" } : {}]), at: () => ({ lights: [[0, 9, -34]] }), words: [["ONE OF THEM ISN'T HUMAN", .89, 118, "#ffce6e"]] }],
  cover2: [{ d: 1, frame: [1920, 1080], mood: "night", lamps: ["Lamp10"], cam: [[-3, 3.6, -31], [-13, 5.4, -46], 50], put: [["N1", -4.9, -39.9, -140, { walk: 1.2 }], ["Warden", -16.4, -44.4, -138]], at: () => ({ lights: [[-12.6, 4.4, -43], [-6, 5, -33]] }), words: [["NO SHADOWS AFTER 8 PM", .89, 118, "#ffce6e"]] }],
  cover3: [{ d: 1, frame: [1920, 1080], mood: "dusk", cam: [[0, 4.6, -28], [0, 6.7, -46], 50], put: [["N1", -4.4, -38, 180], ["Smiler", 1.6, -41.5, 172]], at: () => ({ lights: [[-1, 7, -33]] }), words: [["EVERYONE MUST SMILE", .89, 118, "#ffce6e"]] }],
  // --- videók
  1: [
    { d: 2.6, say: "In this town, you're not allowed to stop walking.", cam: (t) => [[-22 + t * 8, 5.4, -33], [-22 + t * 8, 4.2, -42], 58], put: (t) => [["N1", -22 + t * 8, -42, -90, { walk: t * step }], ["N4", -32 + t * 8, -46, -90, { walk: t * step + 1 }]], sfx: [[0, "hit"], ...steps(2.6)] },
    { d: 4.6, say: ["Not to talk.", "Not to tie your shoes.", "Not even to sleep."], cam: move([[26, 17, -26], [0, 3, 0], 60], [[31, 12, -14], [0, 3, 0], 56]), put: (t) => crowd(t, ALL), sfx: steps(4.6) },
    { d: 4.4, say: ["I asked my neighbour why.", "He slowed down to answer."], cam: (t) => [[8 + Math.min(t, 2.6) * 4.4, 4.6, -33.5], [6 + Math.min(t, 2.6) * 4.4, 4, -42], 50], put: (t) => { const x = 4 + Math.min(t, 2.6) * 4.4; return [["N1", 4 + t * 6, -44.5, -90, { walk: t * step }], ["N2", x, -41, t > 2.6 ? 180 : -90, { walk: t < 2.6 ? t * 5 : 0 }]]; }, sfx: steps(2.6) },
    { d: 2.6, say: "He never finished the sentence.", hot: true, red: true, cam: move([[15.4, 4.6, -27], [15.4, 4.4, -44], 46], [[15.4, 4.6, -30], [15.4, 4.9, -44], 42]), put: () => [["N2", 15.4, -41, 180], ["Warden", 15.4, -45.6, 180]], sfx: [[0, "hit"], [.9, "heart"], [1.7, "heart"]] },
    { d: 1.2, cam: [[15.4, 4.8, -33], [15.4, 5, -44], 46], sfx: [] },
    { d: 4.2, mood: "dusk", say: "I've been walking for three days now.", cam: (t) => [[42, 4.6, -30 + t * 7 + 11], [42, 4, -30 + t * 7], 54], put: (t) => [["N1", 42, -30 + t * 7, 180, { walk: t * step }]], sfx: steps(4.2) },
    { d: 5.2, mood: "night", say: ["But tonight the bell rang.", "And everyone else stopped."], cam: (t) => [[Math.cos(.32 * t - .35) * 33, 8, Math.sin(.32 * t - .35) * 33], [Math.cos(.32 * t) * 8, 4, Math.sin(.32 * t) * 8], 56], put: (t) => [...crowd(t, ALL, 1), ["N1", Math.cos(.32 * t) * 19, Math.sin(.32 * t) * 19, Math.atan2(Math.sin(.32 * t), -Math.cos(.32 * t)) * 57.3, { walk: t * step }]], sfx: [[0, "bell"], [1.1, "bell"], [2.2, "bell"], [3.4, "heart"], [4.3, "heart"]] },
    { d: 1.6, mood: "night", red: true, say: "Everyone but me.", hot: true, cam: [[Math.cos(1.2) * 34, 5, Math.sin(1.2) * 34], [Math.cos(1.1) * 18, 4.4, Math.sin(1.1) * 18], 46], put: () => [["N1", Math.cos(1.1) * 20, Math.sin(1.1) * 20, 157], ["Warden", Math.cos(1.1) * 15.5, Math.sin(1.1) * 15.5, 157]], sfx: [[0, "hit"]] },
    END("Would you survive?", "night"),
  ],
  2: [
    { d: 3, mood: "night", lamps: [], say: "In this town, nobody has a shadow after 8 PM.", cam: move([[3, 24, -34], [0, 34, 0], 50], [[2, 27, -26], [0, 34.5, 0], 46]), sfx: [[0, "bell"]] },
    { d: 4.4, mood: "night", say: ["So when the lamps turn on,", "we stay out of the light."], cam: [[34, 7, -32], [-20, 3, -52], 60], at: (t) => ({ lamps: ["Lamp14", "Lamp10", "Lamp9"].slice(0, Math.floor(t / .8)) }), put: (t) => [["N1", 4, -36 + Math.min(t, 1.6) * -1, 60, { walk: t < 1.6 ? t * step : 0 }], ["N3", 7, -35, 60, { size: .66 }]], sfx: [[.8, "lamp"], [1.6, "lamp"], [2.4, "lamp"]] },
    { d: 4.2, mood: "night", lamps: ["Lamp10"], say: ["My little brother forgot.", "He stepped under one."], cam: move([[-8, 4.6, -35], [-17, 2.6, -47], 54], [[-10, 4, -37], [-18, 2.4, -48], 48]), at: () => ({ spot: [-21, 10.5, -50] }), put: (t) => [["N3", -9 - Math.min(t, 2.4) * 3.6, -46.5, 90, { size: .66, walk: t < 2.4 ? t * 9 : 0 }]], sfx: steps(2.4) },
    { d: 2.6, mood: "night", lamps: ["Lamp10"], say: "He had a shadow.", hot: true, red: true, cam: move([[-9, 9, -37], [-16.6, 1.2, -46], 48], [[-10, 8, -38], [-16, .8, -45.4], 42]), at: () => ({ spot: [-21, 10.5, -50] }), put: [["N3", -17.6, -46.5, 90, { size: .66 }]], sfx: [[0, "hit"], [1.2, "heart"], [2, "heart"]] },
    { d: 5, mood: "night", lamps: [], say: ["The Warden doesn't run.", "He just brings his own light."], cam: (t) => [[-2, 3.4, -42], [-30, 5.4, -42], 46], at: (t) => ({ lights: [[-38 + t * 4.4 + 1.2, 4, -44]] }), put: (t) => [["Warden", -38 + t * 4.4, -42, -90, { walk: t * 3 }]], sfx: [[.4, "heart"], [1.5, "heart"], [2.5, "heart"], [3.3, "heart"], [4, "heart"], [3.4, "rise"]] },
    { d: 5, mood: "dusk", say: ["Today, my brother came home.", "With no shadow at all."], cam: move([[2, 5.4, -36], [0, 3.6, -52], 52], [[1, 4, -43], [0, 3, -52], 42]), put: [["N3", 0, -50.5, 180, { size: .66, face: "red" }]], sfx: [[0, "knock"], [.3, "knock"], [3.1, "hit"]] },
    END("Stay in the dark.", "night"),
  ],
  3: [
    { d: 2.6, say: "In this town, everyone has to smile.", cam: move([[-12, 5, -36], [-12, 4.6, -44], 40], [[-12, 5, -37.5], [-12, 4.7, -44], 34]), put: () => ROW(), sfx: [[0, "hit"]] },
    { d: 4.2, say: ["You can rest your face", "when he's not looking."], cam: move([[34, 5, -35], [-30, 5, -47], 56], [[26, 5, -36], [-30, 5, -47], 56]), put: (t) => [["N1", 12 + t * -3, -43, 90, { walk: t * 6 }]], sfx: steps(4.2) },
    { d: 4.6, say: ["But he's tall.", "And he's always looking."], hot: true, cam: move([[4, 3, -36], [-20, 7, -55], 56], [[1, 3, -38], [-20, 7.4, -55], 40]), put: (t) => [["Smiler", -26 + t * 1.6, -54, mix(-90, -140, Math.min(1, t / 3)), { walk: t * 2.6 }]], sfx: [[.2, "heart"], [1.4, "heart"], [2.3, "hit"], [3.3, "heart"]] },
    { d: 5, mood: "dusk", say: ["I smile when I'm tired.", "When I'm sad.", "When I'm scared."], cam: move([[17, 5, -39], [8, 5.6, -43], 58], [[14.5, 4.6, -39.5], [8, 5.8, -43], 50]), put: (t) => [["N1", 10.5, -43, 90], ["Smiler", 5.2 - Math.max(0, 2 - t), -43, -90, { walk: t < 2 ? t * 3 : 0 }]], sfx: [[.5, "heart"], [1.6, "heart"], [2.6, "heart"], [3.4, "heart"], [4.2, "heart"]] },
    { d: 4.6, mood: "dusk", red: true, say: ["Yesterday he leaned down and said:", "\"You can stop now.\""], cam: move([[7.6, 7, -36], [7.6, 9, -46], 48], [[7.6, 8.6, -39.6], [7.6, 10, -46], 44]), put: [["Smiler", 7.6, -44.6, 180]], sfx: [[0, "rise"], [2.3, "hit"]] },
    { d: 3.2, mood: "night", say: "I can't.", hot: true, cam: move([[0, 4.8, -35.5], [0, 4.7, -43], 40], [[0, 4.7, -38.6], [0, 4.7, -43], 34]), at: (t) => ({ fade: Math.max(0, (t - 1.8) / 1.4) }), put: [["N1", 0, -43, 180]], sfx: [[0, "heart"], [1, "heart"], [2, "heart"]] },
    END("How long can you smile?"),
  ],
  4: [
    { d: 3, say: "In this town, you never knock on the same door twice.", cam: move([[-38, 5, -44], [-42, 4.4, -56], 52], [[-39.5, 5, -47], [-42, 4.6, -56], 46]), put: [["N1", -41, -52.2, 0, { point: true }]], sfx: [[.4, "knock"], [.7, "knock"], [1, "knock"]] },
    { d: 3.6, say: ["The first time,", "your neighbour answers."], cam: move([[-42, 5, -44], [-42, 4.4, -54], 46], [[-42, 5, -46], [-42, 4.6, -54], 42]), put: [["N7", -42, -53.4, 180]], sfx: [[.1, "step"]] },
    { d: 4, say: ["The second time,", "something else does."], hot: true, red: true, mood: "dusk", cam: move([[-42, 4.6, -36], [-42, 4.6, -54], 46], [[-42, 4.6, -39.5], [-42, 5, -54], 44]), put: (t) => t > 1.9 ? [["Warden", -42, -52.4, 180]] : [], sfx: [[.2, "knock"], [.5, "knock"], [.8, "knock"], [1.9, "hit"]] },
    ...[["Red.", -42, "N1"], ["Blue.", 0, "N1"], ["Yellow.", 42, "N1"]].map(([say, x]) => ({ d: 1.3, say, cam: move([[x + 3, 5, -44], [x, 4.6, -56], 48], [[x + 2, 5, -46], [x, 4.6, -56], 46]), put: [["N1", x + 1, -52.2, 0, { point: true }]], sfx: [[.1, "knock"], [.35, "knock"]] })),
    { d: 4.6, say: ["This morning,", "all the doors had changed colour."], cam: move([[20, 8, -34], [0, 4.4, -56], 56], [[-20, 8, -34], [0, 4.4, -56], 56]), at: (t) => { const c = [0xe87aa4, 0x46b4ba, 0x42925a, 0xec7a36, 0x964eb0], i = Math.floor(t / .55); return { doors: { House1: c[i % 5], House2: c[(i + 2) % 5], House3: c[(i + 4) % 5] } }; }, put: [["N1", 0, -43, 0]], sfx: [0, 1, 2, 3, 4, 5, 6, 7].map((i) => [i * .55, "lamp"]) },
    { d: 5, mood: "night", lamps: [], say: ["And someone was knocking on mine.", "For the second time."], cam: move([[9, 5, -42], [0, 5, -54], 54], [[5, 5, -45], [0, 5.4, -54], 48]), put: [["Warden", 0, -51.6, 0]], at: () => ({ lights: [[2.4, 5, -52]] }), sfx: [[.5, "knock"], [.8, "knock"], [1.1, "knock"], [2.6, "hit"], [3.4, "heart"], [4.2, "heart"]] },
    END("Remember your doors.", "night"),
  ],
  5: [
    { d: 3, say: "In this town, one of your neighbours isn't human.", cam: move([[-11, 6, -30], [-4, 4, -45], 58], [[9, 6, -30], [3, 4, -45], 58]), put: () => ROW(), sfx: [[0, "hit"]] },
    ...[["No face.", "N6", { face: "none" }], ["Red eyes.", "N4", { face: "red" }], ["Too tall.", "N9", { size: 1.45 }]].map(([say, n, o]) => ({ d: 1.4, say, hot: true, mood: "dusk", cam: move([[2, 5, -36.5], [0, o.size ? 6 : 4.6, -43], 46], [[1, 5, -37.6], [0, o.size ? 6.3 : 4.7, -43], 40]), put: [[n, 0, -43, 180, o], ...(o.size ? [["N3", 3.2, -43, 180], ["N8", -3.4, -43.5, 180]] : [])], sfx: [[0, "hit"]] })),
    { d: 3.4, say: ["Point at the right one,", "and you're safe."], cam: move([[6, 6, -31], [0, 4, -43], 54], [[4, 5.6, -33], [0, 4, -43], 52]), put: [["N1", 2, -36.5, 10, { point: true }], ["N2", 1, -44, 180], ["N5", -3, -44.6, 180], ["N7", 5, -44.6, 180]], sfx: [[1.4, "bell"]] },
    { d: 3, say: "If you're wrong, you're next.", hot: true, red: true, cam: move([[0, 4.8, -24], [0, 4.2, -41], 48], [[0, 4.8, -26.5], [0, 4.6, -41], 42]), put: [["N8", 0, -38, 180], ["Warden", 0, -42.4, 180]], sfx: [[0, "hit"], [1, "heart"], [1.8, "heart"]] },
    { d: 4.4, say: ["Today I checked everyone.", "They were all normal."], cam: move([[-13, 5, -36.5], [-13, 4.4, -45], 46], [[13, 5, -36.5], [13, 4.4, -45], 46]), put: () => ROW(), sfx: steps(4.4) },
    { d: 4.4, mood: "dusk", say: ["Then I noticed", "they were all pointing at me."], hot: true, cam: move([[0, 5, -32], [0, 4.4, -45], 62], [[0, 5, -35.5], [0, 4.6, -45], 60]), at: (t) => ({ red: t > 1.4 }), put: (t) => ROW(() => ({ point: t > 1.4 })), sfx: [[0, "rise"], [1.5, "hit"], [2.5, "heart"], [3.3, "heart"]] },
    END("Can you find it?"),
  ],
};
