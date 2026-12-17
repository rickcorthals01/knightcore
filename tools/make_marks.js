// Draws the marks you leave on things (GDD §43.1): node tools/make_marks.js -> assets/textures/marks/*.png
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const N = 128, OUT = path.join(__dirname, "..", "assets", "textures", "marks");
fs.mkdirSync(OUT, { recursive: true });
let seed = 99;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v)), step = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
// Smooth lumps.
const grid = Array.from({ length: 4096 }, rnd), g = (x, y) => grid[((y & 63) << 6) | (x & 63)];
function lump(x, y) { const i = Math.floor(x), j = Math.floor(y), u = step(0, 1, x - i), v = step(0, 1, y - j); return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v; }
const cloud = (x, y) => lump(x, y) * 0.55 + lump(x * 2.1 + 9, y * 2.1) * 0.3 + lump(x * 4.3, y * 4.3 + 5) * 0.15;

function png(name, f) {  // f(x, y) -> [r, g, b, a], x and y from -1 to 1
  const raw = Buffer.alloc((N * 4 + 1) * N);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const c = f((x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1), o = y * (N * 4 + 1) + 1 + x * 4, edge = Math.min(x, y, N - 1 - x, N - 1 - y); for (let k = 0; k < 4; k++) raw[o + k] = Math.round(clamp(c[k]) * 255 * (k === 3 ? clamp(edge / 4) : 1)); }
  const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
  const crc = b => { let c = 0xffffffff; for (const v of b) c = table[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const part = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(t, 4); d.copy(b, 8); b.writeUInt32BE(crc(b.subarray(4, 8 + d.length)), 8 + d.length); return b; };
  const head = Buffer.alloc(13); head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 6;
  fs.writeFileSync(path.join(OUT, name + ".png"), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part("IHDR", head), part("IDAT", zlib.deflateSync(raw)), part("IEND", Buffer.alloc(0))]));
}
const toLine = (px, py, [ax, ay, bx, by]) => { const dx = bx - ax, dy = by - ay, t = clamp(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)); return [Math.hypot(px - ax - dx * t, py - ay - dy * t), t]; };

// Cracks: crooked lines from the middle, that split.
function cracks(arms, far) {
  const lines = [];
  const walk = (x, y, a, left, wide) => { while (left > 0) { const l = 0.1 + rnd() * 0.1, nx = x + Math.cos(a) * l, ny = y + Math.sin(a) * l; lines.push([x, y, nx, ny, wide, wide * 0.75]); if (rnd() < 0.28 && left > 0.25) walk(nx, ny, a + (rnd() < 0.5 ? -1 : 1) * (0.6 + rnd() * 0.5), left * 0.5, wide * 0.6); x = nx; y = ny; a += (rnd() - 0.5) * 1.1; left -= l; wide *= 0.78; } };
  const turn = rnd() * 6;
  for (let i = 0; i < arms; i++) walk(0, 0, turn + i / arms * 2 * Math.PI + (rnd() - 0.5) * 0.7, far * (0.6 + rnd() * 0.4), 0.034);
  return lines;
}
[[4, 0.42, 0.1], [6, 0.68, 0.17], [9, 0.95, 0.27]].forEach(([arms, far, pit], k) => {
  const lines = cracks(arms, far), q = k * 7.7;
  png("crack_" + (k + 1), (x, y) => {
    let a = 0;
    for (const l of lines) { const [d, t] = toLine(x, y, l), w = l[4] + (l[5] - l[4]) * t; a = Math.max(a, 1 - step(w * 0.35, w + 0.012, d)); }
    const r = Math.hypot(x, y) / (0.75 + 0.5 * cloud(x * 3 + q, y * 3)), hole = 1 - step(pit * 0.7, pit, r), dust = (1 - step(pit, pit + 0.28, r)) * 0.28;
    const dark = Math.max(a * 0.88, hole * 0.62);
    return dark > dust ? [0.09, 0.08, 0.07, dark] : [0.85, 0.82, 0.76, dust];
  });
});
// A scuff: knocked-off dust.
png("scuff", (x, y) => { const r = Math.hypot(x, y * 1.25), c = cloud(x * 5 + 20, y * 5); return [0.86, 0.83, 0.78, (1 - step(0.15, 0.9, r)) * step(0.3, 0.62, c + 0.22 * (1 - r)) * 0.75]; });
// A dent: dark on top, light below.
png("dent", (x, y) => { const r = Math.hypot(x, y) / (0.9 + 0.2 * cloud(x * 2 + 3, y * 2 + 3)), a = 1 - step(0.45, 0.85, r), up = clamp(0.5 - y * 0.9); const m = step(0.2, 0.6, up); return [0.95 - 0.89 * m, 0.93 - 0.88 * m, 0.88 - 0.83 * m, a * (0.16 * (1 - m) + (0.3 + up * 0.4) * m)]; });
// What a sword leaves: one slash line along x. Pale on hard things, deep in soft ones.
for (const [name, n, wide, pale] of [["scratch_1", 2, 0.05, 1], ["scratch_2", 3, 0.042, 1], ["cut_1", 1, 0.085, 0], ["cut_2", 1, 0.07, 0]]) {
  const set = Array.from({ length: n }, (_, i) => [(i - (n - 1) / 2) * 0.16, (rnd() - 0.5) * 0.14, 0.72 + rnd() * 0.22, wide * (i ? 0.6 + rnd() * 0.4 : 1), rnd() * 50]).slice(0, 1);  // (never more: it looked like claws)
  if (pale) set[0][0] = 0;
  const crooked = pale ? 0.018 : 0.05;
  png(name, (x, y) => {
    let a = 0, rim = 0;
    for (const [off, slope, far, w, q] of set) { const d = Math.abs(y - off - slope * x - (lump(x * 4 + q, q) - 0.5) * crooked), end = 1 - step(far * 0.55, far, Math.abs(x)), ww = w * (0.35 + 0.65 * end) * (0.75 + 0.5 * lump(x * 9 + q, 3)); if (end > 0) { a = Math.max(a, end * (1 - step(ww * 0.4, ww, d))); rim = Math.max(rim, end * (1 - step(ww, ww * 2.2, d))); } }
    if (pale) return a > 0.05 ? [0.93, 0.91, 0.86, a * 0.8] : [0.1, 0.09, 0.08, rim * 0.22];
    return a > 0.35 ? [0.07, 0.05, 0.035, a * 0.9] : [0.83, 0.68, 0.48, Math.max(a, rim) * 0.7];
  });
}
// Bullet holes, in stone and in wood.
for (const [name, wood] of [["hole", 0], ["hole_wood", 1]]) png(name, (x, y) => {
  const b = Math.atan2(y, x), r = Math.hypot(x * (wood ? 0.6 : 1), y) / (0.8 + 0.5 * lump(b * 2.5 + 20, wood * 9)), a = 1 - step(0.2, 0.27, r), rim = 1 - step(0.3, 0.72, r * (0.7 + 0.6 * cloud(x * 6, y * 6)));
  return a > 0.4 ? [0.04, 0.035, 0.03, a * 0.95] : wood ? [0.86, 0.71, 0.5, rim * 0.85] : [0.88, 0.85, 0.8, rim * 0.7];
});
// What a Fireball leaves, and the embers in it.
const soot = (x, y) => { const b = Math.atan2(y, x), r = Math.hypot(x, y) / (0.62 + 0.42 * lump(b * 3 + 30, 2) + 0.16 * cloud(x * 4, y * 4)); return [r, 1 - step(0.25, 1.05, r)]; };
png("burn", (x, y) => { const [r, a] = soot(x, y), c = cloud(x * 5 + 7, y * 5); return [0.035 + 0.05 * c, 0.03 + 0.04 * c, 0.028 + 0.03 * c, a * (0.72 + 0.28 * c) * (r < 0.5 ? 0.96 : 0.9)]; });
png("ember", (x, y) => { const [r, a] = soot(x, y), v = Math.abs(cloud(x * 6 + 40, y * 6) - 0.5) * 2, e = a * (1 - step(0.03, 0.2, v)) * (1 - step(0.3, 0.8, r)); return [1 * e, 0.36 * e, 0.06 * e, e]; });
console.log(fs.readdirSync(OUT).filter(f => f.endsWith(".png")).join(" "));
