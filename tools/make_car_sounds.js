// Makes the car's and the road's sounds from scratch: node tools/make_car_sounds.js
// (no ElevenLabs credits; see docs/SOUND.md). The loops join up without a click.
const fs = require("fs"), path = require("path");
const R = 22050, OUT = path.join(__dirname, "..", "assets", "audio", "car");
fs.mkdirSync(OUT, { recursive: true });
let seed = 7;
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

{ // The engine: uneven firing (one cylinder is tired), with a rattle.
  const a = buf(2), n = 80;
  for (let i = 0; i < n; i++) {
    const weak = i % 4 === 3 ? 0.55 : 1, v = weak * (0.85 + rnd() * 0.3);
    add(a, i * 2 / n + rnd() * 0.0012, 0.09, t => v * (Math.sin(2 * Math.PI * 78 * t) * Math.exp(-t * 34) + 0.5 * Math.sin(2 * Math.PI * 163 * t) * Math.exp(-t * 60) + 0.35 * noise() * Math.exp(-t * 130)));
    if (i % 8 === 5) add(a, i * 2 / n, 0.03, t => 0.16 * Math.sin(2 * Math.PI * 1900 * t) * Math.exp(-t * 190));
  }
  save("engine_1", low(a, 1500), 0.8);
}
{ // Wind past the windows, in slow gusts.
  const a = buf(6); for (let i = 0; i < a.length; i++) a[i] = noise();
  const b = high(low(low(a, 620), 900), 160);
  save("wind_1", b.map((v, i) => v * (1 + 0.35 * Math.sin(2 * Math.PI * i / a.length * 2) + 0.2 * Math.sin(2 * Math.PI * i / a.length * 5))), 0.7);
}
{ // Tyres on grass and dirt: a rumble with stones in it.
  const a = buf(3); for (let i = 0; i < a.length; i++) a[i] = noise() * 0.5;
  const b = low(a, 260);
  for (let i = 0; i < 150; i++) { const v = 0.05 + rnd() * 0.2; add(b, rnd() * 3, 0.02, t => v * noise() * Math.exp(-t * 230)); }
  save("rough_1", b, 0.7);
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
  save("crackle_" + k, high(low(a, 3800, false), 500, false), 0.5);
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
console.log(fs.readdirSync(OUT).filter(f => f.endsWith(".wav")).join(" "));
