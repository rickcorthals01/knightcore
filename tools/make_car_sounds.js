// Makes the car's and the road's sounds from scratch: node tools/make_car_sounds.js
// (no ElevenLabs credits; see docs/SOUND.md). The loops join up without a click,
// as long as Godot imports them uncompressed (compress/mode=0 in their .import): compressed, they tick.
const fs = require("fs"), path = require("path");
const R = 22050, OUT = path.join(__dirname, "..", "assets", "audio", "car");
fs.mkdirSync(OUT, { recursive: true });
let seed = 1965652856;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const noise = () => rnd() * 2 - 1;
const buf = s => new Float64Array(Math.round(s * R));
function save(name, a, loud = 0.8) {
  let top = 0; for (const v of a) top = Math.max(top, Math.abs(v));
  const b = Buffer.alloc(44 + a.length * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + a.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(a.length * 2, 40);
  a.forEach((v, i) => b.writeInt16LE(Math.round(v / top * loud * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, name + ".wav"), b);
}
// Low-pass going round twice, so the end runs into the start.
function low(a, hz, round = true) { const k = 1 - Math.exp(-2 * Math.PI * hz / R), o = new Float64Array(a.length); let y = 0; for (let t = round ? 0 : 1; t < 2; t++) for (let i = 0; i < a.length; i++) { y += k * (a[i] - y); o[i] = y; } return o; }
const high = (a, hz, round) => { const l = low(a, hz, round); return a.map((v, i) => v - l[i]); };
const add = (a, at, len, f) => { for (let i = 0; i < len * R; i++) a[(Math.round(at * R) + i) % a.length] += f(i / R, i); };

{ // Wind past the windows, in slow gusts.
  const a = buf(6); for (let i = 0; i < a.length; i++) a[i] = noise();
  const b = high(low(low(a, 620), 900), 160);
  save("wind_1", b.map((v, i) => v * (1 + 0.35 * Math.sin(2 * Math.PI * i / a.length * 2) + 0.2 * Math.sin(2 * Math.PI * i / a.length * 5))), 0.7);
}
{ // Tyres on grass and dirt: a rumble with stones in it.
  const a = buf(3); for (let i = 0; i < a.length; i++) a[i] = noise() * 0.5;
  const b = low(a, 260);
  for (let i = 0; i < 150; i++) { const v = 0.05 + rnd() * 0.2; add(b, rnd() * 3, 0.02, t => v * noise() * Math.exp(-t * 230)); }
  save("rough_1", low(low(b, 1100), 1100), 0.6);
}
{ // The sad horn: two notes that don't agree, and it gives up at the end.
  const a = buf(0.95); let p = 0, q = 0;
  for (let i = 0; i < a.length; i++) {
    const t = i / R, sag = t < 0.55 ? 1 : 1 - (t - 0.55) * 0.35, e = Math.min(1, t * 60) * (t < 0.6 ? 1 : Math.max(0, 1 - (t - 0.6) / 0.35));
    p += 2 * Math.PI * 311 * sag / R; q += 2 * Math.PI * 370 * sag / R;
    for (let h = 1; h < 9; h++) a[i] += e * (Math.sin(p * h) + 0.8 * Math.sin(q * h)) / h ** 1.1 * (h % 2 ? 1 : 0.5);
  }
  save("horn_1", low(a, 2600, false), 0.7);
}
for (let k = 1; k <= 3; k++) { // Looking for a radio station.
  const a = buf(0.5 + k * 0.1), from = 500 + 700 * rnd(), to = 900 + 1600 * rnd();
  let p = 0;
  for (let i = 0; i < a.length; i++) { const t = i / a.length, e = Math.sin(Math.PI * t) ** 0.5; p += 2 * Math.PI * (from + (to - from) * t) / R; a[i] = e * (noise() * (0.5 + 0.5 * (Math.sin(t * 40 + k) > 0.2)) + 0.25 * Math.sin(p)); }
  save("crackle_" + k, high(low(low(a, 1700, false), 1700, false), 300, false), 0.4);
}
for (let k = 1; k <= 2; k++) { // A plank that gives way.
  const a = buf(0.7);
  for (let i = 0; i < 9; i++) { const at = i === 0 ? 0.005 : rnd() ** 2 * 0.3, v = i === 0 ? 1 : 0.2 + rnd() * 0.5, f = 350 + rnd() * 900; for (let j = 0; j < 0.12 * R; j++) { const t = j / R; a[Math.round(at * R) + j] += v * Math.exp(-t * 55) * (noise() * 0.8 + Math.sin(2 * Math.PI * f * t)); } }
  for (let j = 0; j < 0.3 * R; j++) { const t = j / R; a[j] += Math.sin(2 * Math.PI * 95 * t) * Math.exp(-t * 14); }
  save("plank_" + k, a, 0.85);
}
{ // Somebody who was here isn't.
  const a = buf(0.6);
  for (let i = 0; i < a.length; i++) { const t = i / R; a[i] = noise() * Math.exp(-t * 7) * Math.min(1, t * 90); }
  const b = low(a, 900, false); for (let i = 0; i < b.length; i++) { const t = i / R; b[i] += 0.25 * Math.sin(2 * Math.PI * (700 * t - 420 * t * t)) * Math.exp(-t * 8) * Math.min(1, t * 90); }
  save("poof_1", b, 0.75);
}
{ // The engine: a low, round hum that wanders a little. 9 s long, so you don't hear it go round.
  const L = 9, a = buf(L), n = 40 * L;
  // Slow waves that fit the loop exactly.
  const wave = [2, 3, 5, 7, 11].map(k => [k, rnd() * 2 * Math.PI, 0.5 + rnd() * 0.5]);
  const drift = t => wave.reduce((m, [k, p, v]) => m + v * Math.sin(2 * Math.PI * k * t / L + p), 0) / 5;
  for (let i = 0; i < n; i++) {
    const at = i / 40, v = (i % 4 === 3 ? 0.88 : 1) * (0.94 + rnd() * 0.12) * (1 + 0.22 * drift(at));
    add(a, at + rnd() * 0.0008, 0.12, t => v * Math.min(1, t * 350) * (Math.sin(2 * Math.PI * 78 * t) * Math.exp(-t * 27) + 0.3 * Math.sin(2 * Math.PI * 160 * t) * Math.exp(-t * 45) + 0.1 * noise() * Math.exp(-t * 60)));
  }
  save("engine_1", low(low(a, 420), 600), 0.62);
}
{ // Tyres on wooden planks: a hollow knock for every board, a little uneven, over a low rumble.
  const L = 4, n = 36, a = buf(L);
  for (let i = 0; i < a.length; i++) a[i] = noise() * 0.5;
  const b = low(low(a, 170), 300).map(v => v * 1.6);
  for (let i = 0; i < n; i++) {
    const v = 0.55 + rnd() * 0.45, f = 105 + rnd() * 45;
    add(b, (i + 0.25 * rnd()) * L / n, 0.16, t => v * Math.min(1, t * 250) * (Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 34) + 0.35 * Math.sin(2 * Math.PI * f * 2.7 * t) * Math.exp(-t * 55) + 0.15 * noise() * Math.exp(-t * 90)));
  }
  save("tyre_wood_1", low(b, 900), 0.6);
}
{ // Tyres on cobbles and paving: a soft, low patter.
  const L = 5, a = buf(L);
  for (let i = 0; i < a.length; i++) a[i] = noise() * 0.5;
  const b = low(low(a, 220), 320);
  for (let i = 0; i < 130; i++) { const v = 0.08 + rnd() * 0.1, f = 120 + rnd() * 90; add(b, rnd() * L, 0.06, t => v * Math.min(1, t * 300) * Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 70)); }
  save("tyre_stone_1", low(b, 700), 0.5);
}
{ // Tyres on grass: a soft swish that comes and goes.
  const L = 5, a = buf(L);
  for (let i = 0; i < a.length; i++) a[i] = noise();
  const b = high(low(low(a, 900), 900), 180);
  save("tyre_grass_1", b.map((v, i) => v * (1 + 0.25 * Math.sin(2 * Math.PI * 3 * i / a.length) + 0.15 * Math.sin(2 * Math.PI * 11 * i / a.length))), 0.5);
}
for (let k = 1; k <= 3; k++) { // An axle rolling on or off the planks.
  const a = buf(0.35), f = 78 + k * 7;
  for (const [at, v] of [[0, 1], [0.035 + k * 0.006, 0.55]]) add(a, at, 0.28, t => v * Math.min(1, t * 200) * (Math.sin(2 * Math.PI * f * t) * Math.exp(-t * 22) + 0.3 * Math.sin(2 * Math.PI * f * 2.4 * t) * Math.exp(-t * 45) + 0.12 * noise() * Math.exp(-t * 80)));
  save("boards_" + k, low(a, 800, false), 0.6);
}
console.log(fs.readdirSync(OUT).filter(f => f.endsWith(".wav")).join(" "));
