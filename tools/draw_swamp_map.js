// Draws docs/mud_swamps_map.svg: a proposal for the Mud Swamps from above (460 x 420 m, north is up).
// Also checks that you can get from the way in to the hut without going through deep water.
//   node tools/draw_swamp_map.js   (then turn the svg into a png with a browser)
const fs = require("fs"), path = require("path");
const S = 4, MX = 60, MY = 60, WM = 460, HM = 420;
const W = MX * 2 + WM * S + 540, H = MY * 2 + HM * S;
const X = x => +(MX + x * S).toFixed(1), Y = y => +(MY + y * S).toFixed(1);
let seed = 11;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const o = [];

// --- The layout, in metres from the north-west corner. There are no roads in it. ----------------------
// Deep water: [x, y, rx, ry]
const LAKES = [[150, 98, 44, 24], [304, 122, 38, 27], [104, 240, 46, 34], [338, 238, 44, 36], [235, 374, 46, 33], [420, 336, 26, 34], [52, 350, 30, 26]];
// The goblins' river comes in at the top and falls apart into slow streams.
const STREAMS = [
	[[276, -6], [284, 30], [292, 66], [302, 104]], [[281, 22], [250, 58], [212, 78], [172, 92]], [[138, 112], [112, 146], [106, 180], [104, 216]],
	[[314, 140], [336, 168], [338, 208]], [[128, 262], [150, 286], [172, 320], [204, 352]], [[330, 266], [312, 296], [292, 326], [268, 354]],
	[[142, 236], [186, 228], [238, 244], [300, 238]], [[366, 250], [398, 284], [414, 312]], [[84, 266], [62, 300], [54, 330]],
];
// Where you can wade through a stream (the herons stand there): [x, y, radius]
const FORDS = [[216, 77, 11], [288, 50, 10], [108, 172, 10], [336, 180, 10], [186, 229, 11], [296, 320, 10], [400, 286, 9], [62, 298, 9]];
// Firm ground: [x, y, radius]
const FIRM = [[230, 8, 19], [206, 30, 15], [182, 52, 13], [238, 100, 15], [206, 122, 24], [60, 62, 26], [100, 48, 13], [32, 110, 14], [74, 152, 30], [40, 190, 14], [340, 40, 20], [394, 72, 30], [430, 116, 14], [384, 150, 27],
	[426, 190, 14], [262, 168, 15], [226, 186, 13], [172, 176, 15], [160, 206, 10], [292, 196, 12], [214, 268, 16], [252, 280, 14], [184, 282, 11], [234, 316, 20], [276, 296, 10], [34, 262, 17], [100, 306, 15], [112, 356, 19], [160, 384, 14],
	[92, 396, 14], [366, 304, 15], [344, 346, 19], [388, 384, 24], [310, 392, 13], [424, 244, 15], [20, 300, 9], [446, 30, 12], [18, 28, 12], [264, 60, 8], [142, 60, 10], [330, 88, 8]];
const HUT = [235, 377], DAM = [150, 286], TURTLE = [247, 245];
const ROOTS = [[234, 334], [229, 344], [238, 353], [233, 363]];  // under water, from the Purple Hollow to the hut
const GROVE = [234, 318, 52];

// --- Can you get there? -------------------------------------------------------------------------------------
function near(p, x, y) {
	let best = 1e9;
	for (let i = 0; i < p.length - 1; i++) {
		const [ax, ay] = p[i], [bx, by] = p[i + 1], dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
		best = Math.min(best, Math.hypot(x - ax - dx * t, y - ay - dy * t));
	}
	return best;
}
const inLake = (x, y, k = 0) => LAKES.some(l => ((x - l[0]) / (l[2] + k)) ** 2 + ((y - l[1]) / (l[3] + k)) ** 2 < 1);
const firm = (x, y, k = 0) => FIRM.some(f => Math.hypot(x - f[0], y - f[1]) < f[2] + k) || Math.hypot(x - HUT[0], y - HUT[1]) < 13 + k;
const ford = (x, y) => FORDS.some(f => Math.hypot(x - f[0], y - f[1]) < f[2]) || Math.hypot(x - DAM[0], y - DAM[1]) < 9 || near(ROOTS, x, y) < 3;
const deep = (x, y) => !firm(x, y) && !ford(x, y) && (inLake(x, y) || STREAMS.some(s => near(s, x, y) < 6));
function walk(blocked) {
	const key = (x, y) => y * 231 + x, far = new Map([[key(115, 2), 0]]), todo = [[115, 2]];
	while (todo.length) {
		const [x, y] = todo.shift(), d = far.get(key(x, y));
		for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
			const u = x + a, v = y + b;
			if (u < 4 || v < 1 || u > 226 || v > 206 || far.has(key(u, v)) || deep(u * 2, v * 2) || blocked(u * 2, v * 2)) continue;
			far.set(key(u, v), d + 2); todo.push([u, v]);
		}
	}
	return (x, y) => far.get(key(Math.round(x / 2), Math.round(y / 2)));
}
const all = walk(() => false);
for (const [n, p] of [["hut", HUT], ["ribs", [74, 152]], ["split rock", [384, 150]], ["leaning tree", [206, 122]], ["hollow", [234, 316]], ["nest", [388, 384]], ["leeches", [112, 356]], ["frogs", [60, 62]], ["wallow", [394, 72]]]) console.log(n, all(...p));
if (all(...HUT) === undefined) throw "you can't reach the hut";

// --- Helpers ---------------------------------------------------------------------------------------------------
function curve(p) {
	const q = i => p[Math.max(0, Math.min(p.length - 1, i))];
	let d = `M${X(p[0][0])} ${Y(p[0][1])}`;
	for (let i = 0; i < p.length - 1; i++) {
		const a = q(i - 1), b = q(i), c = q(i + 1), e = q(i + 2);
		d += `C${X(b[0] + (c[0] - a[0]) / 6)} ${Y(b[1] + (c[1] - a[1]) / 6)} ${X(c[0] - (e[0] - b[0]) / 6)} ${Y(c[1] - (e[1] - b[1]) / 6)} ${X(c[0])} ${Y(c[1])}`;
	}
	return d;
}
const line = (p, w, col, extra = "") => `<path d="${curve(p)}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
function oval(x, y, rx, ry, col, wob, s, extra = "") {  // the same seed gives the same shape
	const keep = seed; seed = s;
	const p = [];
	for (let i = 0; i < 15; i++) { const a = i / 15 * Math.PI * 2, k = 1 - wob + rnd() * wob * 2; p.push([x + Math.cos(a) * rx * k, y + Math.sin(a) * ry * k]); }
	p.push(p[0]); seed = keep;
	return `<path d="${curve(p)}Z" fill="${col}" ${extra}/>`;
}
const circ = (x, y, r, col, extra = "") => `<circle cx="${X(x)}" cy="${Y(y)}" r="${(r * S).toFixed(1)}" fill="${col}" ${extra}/>`;
const rect = (x, y, w, h, rot, col, extra = "") => `<rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" ${extra}/>`;
const INK = 'stroke="#1c1a22" stroke-width="2"', HALO = 'paint-order="stroke" stroke="#f3edda" stroke-width="7" stroke-linejoin="round"';
function label(x, y, name, sub = "", size = 25, anchor = "middle") {
	let s = `<text x="${X(x)}" y="${Y(y)}" font-size="${size}" font-weight="700" text-anchor="${anchor}" ${HALO}>${name}</text>`;
	sub.split("|").filter(Boolean).forEach((t, i) => s += `<text x="${X(x)}" y="${+Y(y) + 22 + i * 20}" font-size="17" text-anchor="${anchor}" ${HALO}>${t}</text>`);
	return s;
}
const LEVEL = { calm: "#3f8f4a", medium: "#d9822b", hard: "#b3262e" };
const count = (x, y, n, level) => `<g transform="translate(${X(x)} ${Y(y)})"><circle r="18" fill="${LEVEL[level]}" stroke="#fff" stroke-width="3"/><text y="6" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${n}</text></g>`;
const heron = (x, y) => `<g transform="translate(${X(x)} ${Y(y)})" stroke="#1c1a22" stroke-width="2.5" fill="none"><ellipse cx="0" cy="0" rx="12" ry="7" fill="#f4f6f2"/><path d="M10 -3C16 -8 11 -16 17 -20L28 -17" stroke-width="3.5"/><path d="M-2 7V20M4 7V20"/></g>`;
const wisp = (x, y) => [[0, 0], [2.4, -1.6], [-2, 1.8], [1, 2.6], [-2.6, -1.4]].map(([a, b]) => circ(x + a, y + b, 0.75, "#f7f08a") + circ(x + a, y + b, 1.5, "#f7f08a", 'opacity="0.25"')).join("");
const reed = (x, y) => `<path d="M0 0L-3 -13M0 0L1 -16M0 0L5 -12" transform="translate(${X(x)} ${Y(y)})" stroke="#a9a35c" stroke-width="2.4" stroke-linecap="round"/>`;
const purple = y => Math.max(0, Math.min(1, (y - 215) / 110));
const mix = (a, b, t) => "#" + [1, 3, 5].map(i => Math.round(parseInt(a.substr(i, 2), 16) * (1 - t) + parseInt(b.substr(i, 2), 16) * t).toString(16).padStart(2, "0")).join("");

// --- Ground and water --------------------------------------------------------------------------------------------
o.push(`<defs><clipPath id="m"><rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46"/></clipPath><radialGradient id="mist"><stop offset="0" stop-color="#7fd0c8" stop-opacity=".34"/><stop offset="1" stop-color="#7fd0c8" stop-opacity="0"/></radialGradient></defs><g clip-path="url(#m)">`);
o.push(`<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" fill="#6f7658"/>`);
for (let i = 0; i < 230; i++) { const x = rnd() * WM, y = rnd() * HM; o.push(oval(x, y, 8 + rnd() * 20, 5 + rnd() * 12, mix(["#667052", "#7a7d5c", "#5f6c57"][i % 3], ["#5c5266", "#68596c", "#504a60"][i % 3], purple(y) * 0.75), 0.2, i + 50, 'opacity="0.65"')); }
for (const s of STREAMS) o.push(line(s, 15, "#4d6260", 'opacity="0.6"'), line(s, 11.5, "#23343f"));
LAKES.forEach((l, i) => o.push(oval(l[0], l[1], l[2] + 3, l[3] + 3, "#4d6260", 0.07, 900 + i, 'opacity="0.6"'), oval(l[0], l[1], l[2], l[3], "#23343f", 0.07, 900 + i)));
// Glowing veins in the deep water
for (let i = 0; i < 2600; i++) {
	let x = rnd() * WM, y = rnd() * HM;
	if (!deep(x, y) || rnd() > 0.16 + purple(y) * 0.9) continue;
	let d = `M${X(x)} ${Y(y)}`, a = rnd() * 6.3;
	for (let k = 0; k < 4; k++) { a += rnd() * 1.8 - 0.9; x += Math.cos(a) * 2.4; y += Math.sin(a) * 1.7; if (!deep(x, y)) break; d += `L${X(x)} ${Y(y)}`; }
	o.push(`<path d="${d}" fill="none" stroke="${["#b77bff", "#e58fd0", "#f0a77c"][i % 3]}" stroke-width="${1.4 + rnd() * 1.8}" opacity="${0.45 + rnd() * 0.45}" stroke-linecap="round"/>`);
}
for (const f of FORDS) o.push(oval(f[0], f[1], f[2], f[2] * 0.8, "#6b7c6c", 0.14, Math.round(f[0] * 7)));
FIRM.forEach((f, i) => o.push(oval(f[0], f[1], f[2] + 1.6, (f[2] + 1.6) * 0.94, "#3f4a35", 0.12, 400 + i, 'opacity="0.55"'), oval(f[0], f[1], f[2], f[2] * 0.94, mix("#8f9a58", "#7b6a80", purple(f[1]) * 0.8), 0.12, 400 + i), oval(f[0] - 1, f[1] - 1, f[2] * 0.6, f[2] * 0.56, mix("#a3ab68", "#8d7892", purple(f[1]) * 0.8), 0.16, 500 + i, 'opacity="0.7"')));
for (let i = 0; i < 1500; i++) { const x = rnd() * WM, y = rnd() * HM; if (!deep(x, y) && !firm(x, y, -2) && (inLake(x, y, 9) || firm(x, y, 5) || STREAMS.some(s => near(s, x, y) < 10))) o.push(reed(x, y)); }

// --- Trees: few and far apart in the north, dark and close in the south ----------------------------------------------
const trees = [], OPEN = [[74, 152, 24], [384, 150, 20], [206, 122, 17], [388, 384, 11], [394, 72, 16], [60, 62, 13], [HUT[0], HUT[1], 17], [234, 316, 11], [230, 8, 15], [112, 356, 8], [DAM[0], DAM[1], 11], [TURTLE[0], TURTLE[1], 14], [140, 340, 13]];
for (let i = 0; i < 6000; i++) {
	const x = rnd() * (WM + 8) - 4, y = rnd() * (HM + 8) - 4, side = Math.min(x, WM - x, y, HM - y), border = side < 13, dark = Math.hypot(x - GROVE[0], y - GROVE[1]) < GROVE[2] || y > 330;
	const r = border ? 6 + rnd() * 4 : 4 + rnd() * 3.4;
	if (OPEN.some(c => Math.hypot(x - c[0], y - c[1]) < c[2] + r * 0.7) || near(ROOTS, x, y) < r + 1 || FORDS.some(f => Math.hypot(x - f[0], y - f[1]) < f[2] * 0.7 + r)) continue;
	if (!border && (deep(x, y) || rnd() > (dark ? 0.5 : 0.035))) continue;
	if (border && x > 214 && x < 246 && y < 20) continue;
	if (trees.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * (border ? 0.62 : 0.95))) continue;
	trees.push([x, y, r]);
}
trees.sort((a, b) => a[1] - b[1]).forEach(([x, y, r], i) => {
	const t = purple(y), c = mix(["#566b45", "#4a6148", "#64734a"][i % 3], ["#5d2f73", "#6f3277", "#472a63"][i % 3], t);
	for (let k = 0; k < 5; k++) { const a = k * 1.26 + i; o.push(`<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(a) * r * 1.15)} ${Y(y + Math.sin(a) * r * 1.15)}" stroke="#4b3c30" stroke-width="4" stroke-linecap="round"/>`); }
	o.push(oval(x + 0.8, y + 1, r, r, "#16131c", 0.14, i + 2000, 'opacity="0.35"'), oval(x, y, r, r, c, 0.14, i + 2000, INK), oval(x - r * 0.2, y - r * 0.22, r * 0.5, r * 0.45, mix(c, "#ffffff", 0.16), 0.16, i + 3000));
});

// --- The landmarks and the animals -------------------------------------------------------------------------------------
// The Leaning Tree
o.push(`<g transform="translate(${X(206)} ${Y(122)}) rotate(-24)"><path d="M-62 26C-30 8 20 12 86 -16" stroke="#1c1a22" stroke-width="30" fill="none" stroke-linecap="round"/><path d="M-62 26C-30 8 20 12 86 -16" stroke="#7b6249" stroke-width="24" fill="none" stroke-linecap="round"/>${[[-70, 6], [-84, 30], [-66, 50], [-46, 46]].map(p => `<path d="M-56 26L${p[0]} ${p[1]}" stroke="#7b6249" stroke-width="10" stroke-linecap="round"/>`).join("")}</g>`);
for (const [x, y, r] of [[226, 110, 8], [234, 102, 9], [224, 99, 7], [238, 113, 6.5]]) o.push(oval(x, y, r, r, "#6d8450", 0.15, x * 3, INK));
// The Ribs
o.push(`<g transform="translate(${X(74)} ${Y(152)}) rotate(16)" fill="none" stroke-linecap="round"><path d="M-74 0H70" stroke="#1c1a22" stroke-width="12"/><path d="M-74 0H70" stroke="#e9e2c8" stroke-width="8"/>${[-46, -28, -10, 8, 26, 44].map((x, i) => { const h = 48 - Math.abs(i - 2.5) * 7; return [1, -1].map(s => `<path d="M${x} 0C${x + 4} ${s * h * 0.6} ${x + 10} ${s * h} ${x + 20} ${s * h}" stroke="#1c1a22" stroke-width="10"/><path d="M${x} 0C${x + 4} ${s * h * 0.6} ${x + 10} ${s * h} ${x + 20} ${s * h}" stroke="#e9e2c8" stroke-width="6.5"/>`).join(""); }).join("")}<ellipse cx="-92" rx="24" ry="17" fill="#e9e2c8" stroke="#1c1a22" stroke-width="2.5"/><circle cx="-96" cy="-7" r="4.5" fill="#1c1a22" stroke="none"/><circle cx="-96" cy="7" r="4.5" fill="#1c1a22" stroke="none"/></g>`);
// The Split Rock
o.push(`<g transform="translate(${X(384)} ${Y(150)})" stroke="#1c1a22" stroke-width="2.5"><path d="M-8 -62L-58 -34L-66 22L-30 54L-12 40Z" fill="#8a8c88"/><path d="M10 -58L50 -44L66 4L44 46L2 50Z" fill="#7b7e7c"/><path d="M-14 -46L-46 -26L-48 8L-18 16Z" fill="#a4a6a0" stroke="none"/><path d="M16 -44L42 -34L50 0L16 8Z" fill="#94968f" stroke="none"/></g>`);
// The Old Turtle
o.push(`<g transform="translate(${X(TURTLE[0])} ${Y(TURTLE[1])}) rotate(-12)" ${INK}><ellipse cx="50" rx="17" ry="12" fill="#77854f"/>${[[26, 30, 40], [-28, 30, -40], [26, -30, -40], [-28, -30, 40]].map(([x, y, r]) => `<ellipse cx="${x}" cy="${y}" rx="17" ry="9" fill="#77854f" transform="rotate(${r} ${x} ${y})"/>`).join("")}<ellipse rx="46" ry="34" fill="#5f5b3c"/><path d="M-20 -14L0 -22L20 -14L20 14L0 22L-20 14ZM-20 -14L-34 -20M20 -14L34 -20M-20 14L-34 20M20 14L34 20M0 -22V-33M0 22V33" fill="#757048"/></g>`);
o.push(oval(TURTLE[0] - 3, TURTLE[1] - 2, 3.4, 3.2, "#6d8450", 0.15, 5, INK));
// The beavers' dam
for (let i = 0; i < 34; i++) o.push(rect(DAM[0] + (rnd() * 17 - 8.5), DAM[1] + (rnd() * 7 - 3.5), 5 + rnd() * 5, 0.9, rnd() * 70 - 70, ["#8a6a44", "#6b4f33", "#a3845a"][i % 3], 'stroke="#1c1a22" stroke-width="1.2"'));
// The Purple Hollow: great trunks with a roof of leaves, the water glows between them
o.push(circ(234, 316, 12, "#23343f", INK), circ(234, 316, 12, "#b77bff", 'opacity="0.35"'));
for (let i = 0; i < 7; i++) { const a = i * 0.9 + 0.35; o.push(circ(234 + Math.cos(a) * 17, 316 + Math.sin(a) * 14, 3.2, "#6b5844", INK), circ(234 + Math.cos(a) * 17, 316 + Math.sin(a) * 14, 1.6, "#94806a")); }
// The roots under water, and the hut
ROOTS.forEach((p, i) => i && o.push(`<path d="M${X(ROOTS[i - 1][0])} ${Y(ROOTS[i - 1][1])}L${X(p[0])} ${Y(p[1])}" stroke="#94806a" stroke-width="12" stroke-linecap="round" opacity="0.85"/>`));
o.push(oval(HUT[0], HUT[1], 13, 12, "#5d5068", 0.1, 77, INK), circ(HUT[0], HUT[1], 12, "#8dff9a", 'opacity="0.16"'), rect(HUT[0], HUT[1], 10, 8, -8, "#3c2c33", INK), `<path d="M-24 -20L0 -30L24 -20L20 18L-20 18Z" fill="#54384f" transform="translate(${X(HUT[0])} ${Y(HUT[1])}) rotate(-8)" ${INK}/>`, rect(HUT[0] + 1, HUT[1] + 2, 2.2, 2.2, -8, "#a8ff9e"), circ(HUT[0] + 8, HUT[1] + 5, 1.6, "#22180f", INK), circ(HUT[0] + 8, HUT[1] + 5, 1, "#8dff6a"));
// The magpies' tree
o.push(circ(388, 384, 4, "#6b5844", INK), oval(388, 383, 8.5, 6, "#8a6a44", 0.16, 91, INK), oval(388, 383, 5, 3.4, "#4b3828", 0.16, 92));
for (let i = 0; i < 9; i++) o.push(circ(385 + rnd() * 6, 381.5 + rnd() * 3.4, 0.7, ["#ffd76a", "#dfe7ee", "#8fe0ff"][i % 3]));
// Mud the boars roll in, frogs on their leaves, leeches
o.push(oval(394, 72, 13, 10, "#5b4630", 0.12, 33, INK), oval(394, 72, 8, 6, "#6f573c", 0.14, 34));
for (let i = 0; i < 12; i++) { const a = i * 2.4, r = 4 + i * 0.9; o.push(circ(60 + Math.cos(a) * r, 62 + Math.sin(a) * r, 2, "#5f9a4c", 'stroke="#2f4a2e" stroke-width="1.5"')); }
o.push(oval(60, 62, 5.5, 4.6, "#55803f", 0.08, 35, INK), circ(58, 58.6, 1.3, "#f7f08a", INK), circ(62.4, 58.6, 1.3, "#f7f08a", INK));
o.push(oval(140, 340, 14, 10, "#3a2f33", 0.16, 36, 'opacity="0.85"'));
// Crocodiles
for (const [x, y, r] of [[326, 228, 25], [350, 246, -35], [338, 258, 80], [420, 330, 60]]) o.push(`<g transform="translate(${X(x)} ${Y(y)}) rotate(${r})"><path d="M-34 0L-10 -7H14L38 -3V3L14 7H-10Z" fill="#55663b" ${INK}/><circle cx="16" cy="-5" r="2.4" fill="#f7f08a"/><circle cx="16" cy="5" r="2.4" fill="#f7f08a"/></g>`);
for (const f of FORDS) o.push(heron(f[0], f[1] - 1));
for (const [x, y] of [[134, 94], [166, 102], [318, 112], [290, 130], [88, 236], [120, 250], [356, 226], [208, 370], [262, 382], [44, 350], [176, 326]]) o.push(wisp(x, y));
// Mist
for (const [x, y, r] of [[150, 100, 70], [306, 124, 62], [104, 240, 78], [338, 240, 74], [235, 300, 46], [420, 336, 50], [60, 350, 55], [230, 200, 60]]) o.push(circ(x, y, r, "url(#mist)"));
// What you can see from where
for (const [a, b] of [[[230, 12], [214, 106]], [[196, 130], [100, 150]], [[222, 122], [366, 148]], [[90, 164], [232, 300]], [[372, 166], [242, 300]], [[206, 138], [232, 300]]]) o.push(`<path d="M${X(a[0])} ${Y(a[1])}L${X(b[0])} ${Y(b[1])}" stroke="#fff7d0" stroke-width="3" stroke-dasharray="3 13" stroke-linecap="round" opacity="0.9"/>`);
o.push(count(78, 78, 6, "calm"), count(412, 84, 5, "medium"), count(312, 252, 3, "hard"), count(434, 306, 1, "hard"), count(438, 222, 4, "medium"), count(152, 350, 6, "medium"), count(162, 296, 3, "calm"), count(264, 254, 1, "calm"), count(404, 377, 5, "calm"));
o.push("</g>", `<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46" fill="none" stroke="#1c1a22" stroke-width="5"/>`);

// --- Names ----------------------------------------------------------------------------------------------------------------
o.push(label(206, 150, "The Leaning Tree", "climb it to look round", 28), label(74, 186, "The Ribs", "something huge died here", 28), label(384, 178, "The Split Rock", "", 28));
o.push(label(216, 262, "The Old Turtle", "its back is a bridge, if it's there", 22), label(234, 296, "The Purple Hollow", "", 28), label(236, 398, "The witch's hut", "", 30));
o.push(label(60, 92, "Frog choir", "silent when danger is near"), label(394, 98, "Boar wallow"), label(344, 212, "Crocodile water"), label(426, 258, "Snakes"), label(118, 378, "Leech mire"), label(146, 272, "Beaver dam", "", 22), label(388, 402, "Magpies' nest", "everything shiny you ever lost", 22));
o.push(`<text x="${X(252)}" y="${Y(9)}" font-size="22" font-weight="700" fill="#33505c" ${HALO}>&#8593; to the Goblin Forest</text>`, `<text x="${X(296)}" y="${Y(24)}" font-size="17" font-style="italic" fill="#33505c" ${HALO}>the river ends here</text>`);

// --- Side panel -------------------------------------------------------------------------------------------------------------
const px = MX + WM * S + 45;
let py = 130;
o.push(`<text x="${px}" y="${py}" font-size="50" font-weight="800">Mud Swamps</text><text x="${px}" y="${py + 34}" font-size="21">Layout idea, 460 by 420 metres</text><text x="${px}" y="${py + 64}" font-size="21" font-style="italic">No roads, no signs, no people</text>`);
py += 130;
const row = (pic, t, sub = "") => { o.push(`<g transform="translate(${px} ${py})">${pic}</g><text x="${px + 75}" y="${py + (sub ? -2 : 7)}" font-size="21">${t}</text>${sub ? `<text x="${px + 75}" y="${py + 20}" font-size="16" fill="#5a5048">${sub}</text>` : ""}`); py += 58; };
const head = t => { py += 12; o.push(`<text x="${px}" y="${py}" font-size="26" font-weight="700">${t}</text>`); py += 46; };
const patch = c => `<ellipse cx="28" rx="27" ry="18" fill="${c}" stroke="#3f4a35" stroke-width="2"/>`;
head("Read the ground");
row(patch("#9aa360"), "Firm ground", "you walk and fight normally");
row(patch("#6f7658"), "Wet mud, reeds", "slower");
row(patch("#23343f") + '<path d="M10 2L20 -5L28 3L40 -3" stroke="#b77bff" stroke-width="3" fill="none"/>', "Deep water", "you sink; glows at night");
head("Read the animals");
row(`<g transform="translate(28 4)" stroke="#1c1a22" stroke-width="2.5" fill="none"><ellipse rx="12" ry="7" fill="#f4f6f2"/><path d="M10 -3C16 -8 11 -16 17 -20L28 -17" stroke-width="3.5"/><path d="M-2 7V20M4 7V20"/></g>`, "Heron", "you can wade here");
row([[0, 0], [10, -7], [-9, 7], [5, 10], [-11, -6]].map(([a, b]) => `<circle cx="${28 + a}" cy="${b}" r="4" fill="#e8dd55" stroke="#8a7f2a"/>`).join(""), "Fireflies", "deep water: stay away");
head("Find your way");
row('<path d="M2 0H56" stroke="#8a7f5a" stroke-width="4" stroke-dasharray="3 11" stroke-linecap="round"/>', "What you see from where", "always the next landmark");
head("Animals (how many)");
for (const [k, t] of [["calm", "Harmless"], ["medium", "Medium"], ["hard", "Hard"]]) row(`<circle cx="28" r="17" fill="${LEVEL[k]}" stroke="#fff" stroke-width="3"/>`, t);
const ny = H - 170;
o.push(`<g transform="translate(${px + 30} ${ny})" stroke="#2b2116" stroke-width="5" fill="none"><path d="M0 60V0M-16 20L0 0L16 20"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle" fill="#2b2116" stroke="none">N</text></g>`);
o.push(`<path d="M${px} ${ny + 100}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4"/><text x="${px + 50 * S + 16}" y="${ny + 107}" font-size="21">50 metres</text>`);

fs.writeFileSync(path.join(__dirname, "../docs/mud_swamps_map.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f3edda"/>${o.join("\n")}</svg>`);
console.log(W, H);
