// Makes the sounds of hitting things (GDD §43.1) from scratch: node tools/make_wall_sounds.js [stone, metal, ...]
// (no ElevenLabs credits). <surface>_<fist|sword|gun>_<1-3>.wav in assets/audio/walls.
// Every one is softened before it's saved (the user's rule): no sharp top, no peaks that stick out, a start
// that isn't a click. And short: hits are thuds, nothing airy.
const fs = require("fs"), path = require("path");
const R = 44100, OUT = path.join(__dirname, "..", "assets", "audio", "walls");
fs.mkdirSync(OUT, { recursive: true });
let seed = 4242;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const noise = () => rnd() * 2 - 1;
const low = (a, hz) => { const k = 1 - Math.exp(-2 * Math.PI * hz / R), o = new Float64Array(a.length); let y = 0; for (let i = 0; i < a.length; i++) o[i] = y += k * (a[i] - y); return o; };
const high = (a, hz) => { const l = low(a, hz); return a.map((v, i) => v - l[i]); };

// --- The bits a sound is made of. Each adds to `a`. ---
// A body that rings: [Hz, how loud, how fast it dies]
function ring(a, tones, at = 0) { for (const [f, v, d] of tones) { const p = rnd() * 0.6, g = f * (0.97 + rnd() * 0.06); for (let i = 0; i + at * R < a.length; i++) { const t = i / R; a[Math.round(at * R) + i] += v * Math.exp(-t * d) * Math.sin(2 * Math.PI * g * t + p); } } }
// The low push of a hit: it drops a little.
function thump(a, f, v, d) { for (let i = 0, p = 0; i < a.length; i++) { const t = i / R; p += 2 * Math.PI * f * (1 + 0.8 * Math.exp(-t * 60)) / R; a[i] += v * Math.exp(-t * d) * Math.sin(p); } }
// Dull grit.
function grit(a, hz, v, d, at = 0) { const n = new Float64Array(Math.round(0.2 * R)); for (let i = 0; i < n.length; i++) n[i] = noise() * Math.exp(-i / R * d); const s = low(low(n, hz), hz), up = Math.sqrt(R / hz) * 0.35; for (let i = 0; i < s.length; i++) { const j = Math.round(at * R) + i; if (j < a.length) a[j] += v * up * s[i]; } }
// Crumbs, chips and twigs after it.
function crumbs(a, n, from, to, hz, v) { for (let k = 0; k < n; k++) grit(a, hz * (0.7 + rnd() * 0.7), v * (0.3 + rnd() * 0.7), 160 + rnd() * 120, from + (to - from) * rnd() ** 1.5); }
// Bubbles.
function bloop(a, f, v, at) { for (let i = 0, p = 0; i < 0.09 * R; i++) { const t = i / R, j = Math.round(at * R) + i; p += 2 * Math.PI * f * (1 + t * 7) / R; if (j < a.length) a[j] += v * Math.sin(Math.PI * Math.min(1, t / 0.09)) * Math.exp(-t * 22) * Math.sin(p); } }

// surface_weapon: [seconds, dull above Hz, dB next to the others, how]
const S = {
  stone_fist: [0.26, 1500, 0, a => { thump(a, 82, 1, 26); grit(a, 900, 0.8, 70); crumbs(a, 4, 0.05, 0.2, 1500, 0.12); }],
  stone_sword: [0.42, 2300, 0, a => { thump(a, 120, 0.7, 30); ring(a, [[430, 0.4, 17], [745, 0.35, 21], [1180, 0.22, 28], [1720, 0.1, 36]]); grit(a, 1600, 0.6, 45); }],
  stone_gun: [0.34, 2200, 0, a => { thump(a, 105, 0.8, 34); grit(a, 2000, 1, 60); crumbs(a, 8, 0.04, 0.28, 1900, 0.3); }],
  plaster_fist: [0.32, 1500, 0, a => { thump(a, 100, 1, 24); ring(a, [[215, 0.35, 30]]); grit(a, 1100, 0.6, 55); crumbs(a, 9, 0.05, 0.28, 1700, 0.2); }],
  plaster_sword: [0.36, 1900, -1, a => { thump(a, 115, 0.7, 30); for (let k = 0; k < 7; k++) grit(a, 1700, 0.4, 90, 0.012 * k); crumbs(a, 8, 0.08, 0.32, 1700, 0.2); }],
  plaster_gun: [0.36, 2000, 0, a => { thump(a, 110, 1, 30); grit(a, 1700, 0.9, 55); crumbs(a, 12, 0.04, 0.32, 1800, 0.25); }],
  // (wood and glass: tools/make_break_sounds.py)
  // A bush going poof (Bushes): a soft whump and a shower of leaves. node tools/make_wall_sounds.js bush
  bush_poof: [0.7, 1900, -2, a => { thump(a, 64, 0.7, 16); grit(a, 1100, 0.7, 22); crumbs(a, 34, 0.0, 0.55, 2000, 0.6); }],
  metal_fist: [0.7, 1300, 0, a => { thump(a, 92, 0.6, 24); ring(a, [[138, 0.6, 8], [221, 0.5, 10], [352, 0.35, 12], [560, 0.16, 16], [870, 0.07, 22]]); grit(a, 800, 0.3, 90); }],
  metal_sword: [0.75, 2100, -1, a => { thump(a, 120, 0.5, 30); ring(a, [[322, 0.5, 8], [548, 0.45, 10], [905, 0.3, 13], [1390, 0.16, 18], [1950, 0.07, 26]]); grit(a, 1500, 0.35, 90); }],
  metal_gun: [0.55, 2200, -1, a => { thump(a, 130, 0.5, 36); ring(a, [[610, 0.45, 12], [980, 0.35, 15], [1560, 0.2, 20]]); grit(a, 1900, 0.5, 100); }],
  earth_fist: [0.24, 800, 0, a => { thump(a, 68, 1, 28); grit(a, 480, 0.9, 50); }],
  earth_sword: [0.26, 1100, 0, a => { thump(a, 78, 0.8, 30); grit(a, 800, 1, 45); crumbs(a, 4, 0.06, 0.2, 900, 0.2); }],
  earth_gun: [0.32, 1100, 0, a => { thump(a, 72, 1, 24); grit(a, 800, 0.9, 40); crumbs(a, 9, 0.06, 0.28, 900, 0.3); }],
  leaves_fist: [0.28, 2000, -4, a => { crumbs(a, 16, 0, 0.2, 1700, 0.9); thump(a, 95, 0.25, 40); }],
  leaves_sword: [0.26, 2200, -4, a => { crumbs(a, 18, 0, 0.15, 1900, 0.9); ring(a, [[420, 0.3, 60]], 0.03); }],
  leaves_gun: [0.24, 2200, -4, a => { crumbs(a, 14, 0, 0.12, 1900, 1); }],
  water_fist: [0.4, 1300, -2, a => { thump(a, 88, 0.6, 26); grit(a, 800, 0.6, 24); for (let k = 0; k < 5; k++) bloop(a, 260 + rnd() * 380, 0.4, 0.05 + rnd() * 0.22); }],
  water_sword: [0.42, 1500, -2, a => { thump(a, 92, 0.5, 26); grit(a, 1000, 0.7, 22); for (let k = 0; k < 6; k++) bloop(a, 300 + rnd() * 450, 0.35, 0.04 + rnd() * 0.25); }],
  water_gun: [0.45, 1400, -1, a => { thump(a, 80, 0.9, 20); grit(a, 900, 0.8, 20); for (let k = 0; k < 7; k++) bloop(a, 240 + rnd() * 420, 0.4, 0.06 + rnd() * 0.26); }],
};

// --- Softer, the same way tools/make_sounds.py does it ---
function soften(a, dull, out = 1.9) {
  let x = low(low(a, dull), dull);
  x = high(x, 45);
  const w = Math.round(R / 200), e = new Float64Array(x.length);
  let s = 0;
  for (let i = 0; i < x.length + w; i++) { if (i < x.length) s += x[i] ** 2; if (i >= w) s -= x[i - w] ** 2; const j = i - (w >> 1); if (j >= 0 && j < x.length) e[j] = Math.sqrt(Math.max(0, s) / w + 1e-12); }
  const top = Math.max(...e), loud = Array.from(e).filter(v => v > top * 0.05), body = Math.sqrt(loud.reduce((m, v) => m + v * v, 0) / loud.length);
  x = x.map((v, i) => v * Math.max(e[i] / (body * out), 1) ** -0.75);
  const n = Math.round(R * 0.004), z = Math.min(Math.round(R * 0.05), x.length >> 2);
  for (let i = 0; i < n; i++) x[i] *= Math.sin(i / n * Math.PI / 2) ** 2;
  for (let i = 0; i < z; i++) x[x.length - 1 - i] *= i / z;
  return x;
}
function save(name, x, db) {  // the loudest 0.1 s decides, like the other sounds
  const n = Math.round(R / 10); let best = 0, s = 0;
  for (let i = 0; i < x.length; i++) { s += x[i] ** 2; if (i >= n) s -= x[i - n] ** 2; best = Math.max(best, s / n); }
  const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0), g = Math.min(10 ** (db / 20) / Math.sqrt(best), 0.85 / top);
  const b = Buffer.alloc(44 + x.length * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => b.writeInt16LE(Math.round(v * g * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, name + ".wav"), b);
}
const only = process.argv[2] || "";  // "stone": makes just those again
for (const [name, [len, dull, db, how, out]] of Object.entries(S)) if (name.startsWith(only))
  for (let k = 1; k <= 3; k++) { const a = new Float64Array(Math.round(len * R)); how(a); save(`${name}_${k}`, soften(a, dull, out), -21 + db); }
console.log(Object.keys(S).length * 3, "sounds");
