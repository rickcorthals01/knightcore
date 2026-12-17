// Draws docs/orc_camp_map.svg: a proposal for the Orc Camps from above (460 x 380 m, north is up).
//   node tools/draw_orc_map.js   (then turn the svg into a png with a browser)
const fs = require("fs"), path = require("path");
const S = 4, MX = 60, MY = 60, WM = 460, HM = 380;
const W = MX * 2 + WM * S + 500, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 21;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const o = [];

// --- The layout, in metres from the north-west corner -------------------------------------------------
const MAIN = [[470, 34], [440, 46], [408, 66], [372, 92], [338, 120], [308, 144], [276, 164], [244, 182], [206, 204], [166, 228], [132, 252], [104, 276], [78, 300]];
const DITCH = [[304, -8], [298, 26], [284, 62], [282, 100], [294, 136], [304, 172], [296, 210], [274, 246], [254, 284], [248, 324], [240, 390]];
const PATHS = [
	[[372, 92], [350, 62], [318, 44], [288, 40], [250, 42], [212, 50], [170, 62], [130, 82], [96, 106], [72, 142], [66, 184], [76, 226], [104, 276]],          // north and west
	[[338, 120], [372, 148], [396, 186], [402, 230], [392, 276], [360, 308], [318, 322], [272, 324], [224, 326], [178, 322], [138, 304], [104, 276]],          // south
];
const TRAILS = [
	[[96, 106], [70, 84], [52, 62], [42, 44]],              // the black altar
	[[250, 42], [238, 84], [222, 118], [214, 146]],         // the breach
	[[272, 324], [300, 300], [322, 278]],                   // the prison
	[[224, 326], [222, 296], [208, 270], [200, 254]],       // the drain
];
// The fort's wall: ragged, with gaps where the ways in are.
const FORT = [[262, 170], [248, 146], [226, 140], [204, 150], [184, 138], [160, 152], [146, 172], [134, 196], [140, 222], [148, 240], [170, 246], [184, 260], [208, 252], [232, 258], [246, 236], [262, 222], [268, 196]];
const WALLS = [[[260, 163], [248, 146], [228, 140]], [[203, 149], [184, 138], [160, 152], [146, 172], [134, 196], [139, 222]], [[154, 242], [170, 246], [184, 260], [194, 257]], [[208, 253], [232, 258], [246, 236], [262, 222], [267, 190]]];
// Where nothing random may land: [x, y, radius]
const CLEAR = [[200, 200, 66], [218, 40, 22], [112, 94, 26], [56, 172, 26], [76, 304, 40], [384, 304, 32], [184, 322, 26], [326, 262, 22], [290, 152, 14], [288, 40, 14], [254, 324, 14], [40, 42, 14], [432, 48, 14]];

// --- Helpers -------------------------------------------------------------------------------------------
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
const straight = p => "M" + p.map(a => `${X(a[0])} ${Y(a[1])}`).join("L");
const jag = (p, w, col, extra = "") => `<path d="${straight(p)}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
function near(p, x, y) {
	let best = 1e9;
	for (let i = 0; i < p.length - 1; i++) {
		const [ax, ay] = p[i], [bx, by] = p[i + 1], dx = bx - ax, dy = by - ay;
		const t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
		best = Math.min(best, Math.hypot(x - ax - dx * t, y - ay - dy * t));
	}
	return best;
}
function blob(x, y, r, col, wob = 0.12, extra = "") {
	const p = [];
	for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2, k = r * (1 - wob + rnd() * wob * 2); p.push([x + Math.cos(a) * k, y + Math.sin(a) * k]); }
	p.push(p[0]);
	return `<path d="${curve(p)}Z" fill="${col}" ${extra}/>`;
}
const circ = (x, y, r, col, extra = "") => `<circle cx="${X(x)}" cy="${Y(y)}" r="${(r * S).toFixed(1)}" fill="${col}" ${extra}/>`;
const rect = (x, y, w, h, rot, col, extra = "") => `<rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" ${extra}/>`;
const INK = 'stroke="#22180f" stroke-width="2"';
const HALO = 'paint-order="stroke" stroke="#f6eed8" stroke-width="7" stroke-linejoin="round"';
function label(x, y, name, sub = "", size = 25, anchor = "middle") {
	let s = `<text x="${X(x)}" y="${Y(y)}" font-size="${size}" font-weight="700" text-anchor="${anchor}" ${HALO}>${name}</text>`;
	sub.split("|").filter(Boolean).forEach((t, i) => s += `<text x="${X(x)}" y="${+Y(y) + 22 + i * 20}" font-size="17" text-anchor="${anchor}" ${HALO}>${t}</text>`);
	return s;
}
const LEVEL = { easy: "#3f8f4a", medium: "#d9822b", hard: "#b3262e", friend: "#7b3fb0" };
const count = (x, y, n, level) => `<g transform="translate(${X(x)} ${Y(y)})"><circle r="18" fill="${LEVEL[level]}" stroke="#fff" stroke-width="3"/><text y="6" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${n}</text></g>`;
const fire = (x, y, r = 1.6) => circ(x, y, r * 1.7, "#3a2d22") + circ(x, y, r, "#ff8c2a") + circ(x, y, r * 0.5, "#ffd76a");
const smoke = (x, y, k = 1) => [[0, 0, 2.4], [2.5, -4, 3.4], [6, -8, 4.6], [11, -12, 5.6]].map(([a, b, r], i) => circ(x + a * k, y + b * k, r * k, "#4a443e", `opacity="${0.34 - i * 0.06}"`)).join("");
const crater = (x, y, r, wet) => blob(x, y, r * 1.35, "#8d7350", 0.14) + blob(x, y, r, "#4b3824", 0.1) + blob(x + r * 0.12, y + r * 0.14, r * 0.66, wet ? "#6d7c74" : "#382a1b", 0.1) + (wet ? circ(x - r * 0.1, y, r * 0.2, "#93a39a", 'opacity="0.7"') : "");
const stakes = (p, gap = 4) => {
	let s = "";
	for (let i = 0; i < p.length - 1; i++) {
		const n = Math.max(1, Math.round(Math.hypot(p[i + 1][0] - p[i][0], p[i + 1][1] - p[i][1]) / gap));
		for (let k = 0; k < n; k++) {
			const x = p[i][0] + (p[i + 1][0] - p[i][0]) * k / n, y = p[i][1] + (p[i + 1][1] - p[i][1]) * k / n;
			s += `<path d="M-8 -8L8 8M8 -8L-8 8" transform="translate(${X(x)} ${Y(y)}) rotate(${rnd() * 40 - 20})" stroke="#2e2013" stroke-width="4.5" stroke-linecap="round"/>`;
		}
	}
	return s;
};
const deadTree = (x, y, r) => {
	let s = circ(x + 0.6, y + 0.8, r * 0.5, "#1d150d", 'opacity="0.3"');
	for (let i = 0; i < 6; i++) {
		const a = i * 1.05 + rnd() * 0.7, l = r * (0.7 + rnd() * 0.5), bx = x + Math.cos(a) * l, by = y + Math.sin(a) * l;
		s += jag([[x, y], [bx, by]], 0.55, "#2b2119") + jag([[x + Math.cos(a) * l * 0.55, y + Math.sin(a) * l * 0.55], [x + Math.cos(a + 0.5) * l * 0.95, y + Math.sin(a + 0.5) * l * 0.95]], 0.35, "#2b2119");
	}
	return s + circ(x, y, r * 0.24, "#1d150d");
};
const stump = (x, y) => circ(x, y, 1.5, "#3d2d1e") + circ(x, y, 1, "#a88457") + circ(x, y, 0.4, "#7b5c38");
const tent = (x, y, rot, col, k = 1) => rect(x, y, 8 * k, 6 * k, rot, col, INK) + `<path d="M${-4 * k * S} 0H${4 * k * S}" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" ${INK}/>`;
const bone = (x, y, rot) => `<path d="M-9 0H9" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" stroke="#e6dcc0" stroke-width="4.5" stroke-linecap="round"/>`;
const skull = (x, y, r) => circ(x, y, r, "#e6dcc0", INK) + circ(x - r * 0.36, y + r * 0.05, r * 0.24, "#22180f") + circ(x + r * 0.36, y + r * 0.05, r * 0.24, "#22180f");
function rock(x, y, r, col) {
	const p = [], n = 6 + Math.floor(rnd() * 3);
	for (let i = 0; i < n; i++) { const a = i / n * 6.283 + rnd() * 0.4, k = r * (0.78 + rnd() * 0.35); p.push([x + Math.cos(a) * k, y + Math.sin(a) * k]); }
	const top = p.map(([a, b]) => [x - r * 0.12 + (a - x) * 0.55, y - r * 0.16 + (b - y) * 0.55]);
	return `<path d="${straight(p)}Z" fill="${col}" stroke="#2c2721" stroke-width="2"/><path d="${straight(top)}Z" fill="#fff" opacity="0.13"/>`;
}
const catapult = (x, y, rot) => `<g transform="translate(${X(x)} ${Y(y)}) rotate(${rot})"><rect x="-14" y="-10" width="28" height="20" fill="#6f4c2b" ${INK}/><circle cx="-12" cy="-12" r="5" fill="#33241a"/><circle cx="-12" cy="12" r="5" fill="#33241a"/><circle cx="12" cy="-12" r="5" fill="#33241a"/><circle cx="12" cy="12" r="5" fill="#33241a"/><path d="M-16 0H26" stroke="#a37643" stroke-width="5"/><circle cx="28" cy="0" r="7" fill="#8a857b" ${INK}/></g>`;

// --- Ground ----------------------------------------------------------------------------------------------
o.push(`<defs><clipPath id="m"><rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46"/></clipPath></defs><g clip-path="url(#m)">`);
o.push(`<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" fill="#85694a"/>`);
for (let i = 0; i < 170; i++) o.push(blob(rnd() * WM, rnd() * HM, 7 + rnd() * 20, ["#7a5f41", "#917452", "#6f5639", "#80674a"][i % 4], 0.22, 'opacity="0.6"'));
// Grass holds on at the goblins' side and with the Party Orcs; burnt ground round the battle.
o.push(blob(448, 18, 40, "#77804b", 0.2, 'opacity="0.6"'), blob(392, 312, 46, "#7c8650", 0.16, 'opacity="0.75"'), blob(360, 90, 52, "#594530", 0.2, 'opacity="0.55"'), blob(330, 80, 34, "#4e3c2a", 0.2, 'opacity="0.5"'));
// Puddles
for (let i = 0; i < 46; i++) {
	const x = 20 + rnd() * 420, y = 20 + rnd() * 340;
	if (near(MAIN, x, y) < 7 || near(DITCH, x, y) < 14 || CLEAR.some(c => Math.hypot(x - c[0], y - c[1]) < c[2])) continue;
	o.push(`<ellipse cx="${X(x)}" cy="${Y(y)}" rx="${8 + rnd() * 18}" ry="${5 + rnd() * 8}" fill="#5c5f52" opacity="0.75" transform="rotate(${rnd() * 40 - 20} ${X(x)} ${Y(y)})"/>`);
}
// The big ditch: a river of mud with stakes on the fort's side
o.push(line(DITCH, 17, "#5d472e"), line(DITCH, 13, "#3f2f1e"), line(DITCH, 9, "#57452f"));
for (let i = 0; i < 150; i++) {
	const x = 236 + rnd() * 74, y = rnd() * HM;
	if (near(DITCH, x, y) < 4.2) o.push(`<ellipse cx="${X(x)}" cy="${Y(y)}" rx="${3 + rnd() * 9}" ry="${2 + rnd() * 3}" fill="${["#6f5a3f", "#453522", "#7d7561"][i % 3]}" opacity="0.8"/>`);
}
// Roads: trampled mud
for (const p of PATHS) o.push(line(p, 5.2, "#5f4930"), line(p, 3.8, "#b08d62"));
for (const p of TRAILS) o.push(line(p, 1.7, "#d0ab79", 'stroke-dasharray="9 11"'));
o.push(line(MAIN, 8.4, "#553f28"), line(MAIN, 6.6, "#bd9768"), line(MAIN, 3.4, "#8e6d47", 'stroke-dasharray="16 9" opacity="0.6"'), line(MAIN, 2, "#bd9768"));

// --- No man's land: trenches, craters and stakes between the goblins and the fort -----------------------------
const zig = (a, b, n, w) => { const p = []; for (let i = 0; i <= n; i++) { const t = i / n, s = i % 2 ? w : -w, l = Math.hypot(b[0] - a[0], b[1] - a[1]); p.push([a[0] + (b[0] - a[0]) * t - (b[1] - a[1]) / l * s, a[1] + (b[1] - a[1]) * t + (b[0] - a[0]) / l * s]); } return p; };
for (const p of [zig([384, 26], [396, 62], 4, 3), zig([412, 78], [436, 128], 5, 3), zig([316, 66], [328, 104], 4, 3), zig([354, 138], [346, 182], 5, 3)]) o.push(jag(p, 5.4, "#9b7f57"), jag(p, 3.4, "#33251a"), jag(p, 1.1, "#7b5c38", 'stroke-dasharray="5 9"'));
o.push(stakes([[338, 72], [344, 96]]), stakes([[367, 160], [362, 184]]), stakes([[372, 44], [380, 68]]), stakes([[398, 88], [412, 124]]), stakes([[316, 168], [314, 206], [300, 238]], 6));
for (const [x, y, r, w] of [[358, 78, 6, 1], [346, 48, 5, 0], [386, 104, 7, 1], [372, 122, 4.4, 0], [394, 140, 5.4, 1], [356, 108, 3.8, 0], [404, 44, 4.2, 0], [378, 166, 5, 0], [418, 150, 6, 1], [332, 188, 5.4, 1], [424, 100, 4, 0], [322, 20, 5, 1], [360, 26, 4.4, 0]]) o.push(crater(x, y, r, w));
// Craters elsewhere: the catapults aren't very precise
const craters = [];
for (let i = 0; i < 400 && craters.length < 44; i++) {
	const x = 24 + rnd() * 415, y = 24 + rnd() * 335, r = 2.4 + rnd() * 3.4;
	if (near(MAIN, x, y) < r + 7 || PATHS.some(p => near(p, x, y) < r + 5) || TRAILS.some(p => near(p, x, y) < r + 3) || near(DITCH, x, y) < r + 12) continue;
	if (CLEAR.some(c => Math.hypot(x - c[0], y - c[1]) < c[2] + r) || craters.some(c => Math.hypot(x - c[0], y - c[1]) < 22) || (x > 310 && y < 200)) continue;
	craters.push([x, y, r]);
	o.push(crater(x, y, r, rnd() < 0.5));
}

// --- Dead trees, stumps, and rocks round the edge ------------------------------------------------------------------
const things = [];
for (let i = 0; i < 5000; i++) {
	const x = rnd() * (WM + 8) - 4, y = rnd() * (HM + 8) - 4, edge = Math.min(x, y, WM - x, HM - y), border = edge < 11;
	const r = border ? 6 + rnd() * 5 : 3.4 + rnd() * 2.2;
	if (near(MAIN, x, y) < r + 5 || PATHS.some(p => near(p, x, y) < r + 3) || TRAILS.some(p => near(p, x, y) < r + 1.5) || near(DITCH, x, y) < r + (border ? 5 : 9)) continue;
	if (!border && (CLEAR.some(c => Math.hypot(x - c[0], y - c[1]) < c[2] + r * 0.6) || craters.some(c => Math.hypot(x - c[0], y - c[1]) < c[2] * 1.5 + r) || (x > 312 && y < 196))) continue;
	if (things.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * (border ? 0.6 : 1.7))) continue;
	things.push([x, y, r, border]);
}
things.sort((a, b) => a[1] - b[1]);
for (const [x, y, r, b] of things) o.push(b ? rock(x, y, r, ["#6f685c", "#7c7466", "#625b50"][Math.floor(rnd() * 3)]) : rnd() < 0.62 ? deadTree(x, y, r) : stump(x, y));
for (const [x, y, r] of [[430, 22, 5], [446, 72, 5], [430, 188, 4.5], [438, 226, 5], [436, 258, 4.5]]) o.push(deadTree(x, y, r));

// --- The places --------------------------------------------------------------------------------------------------------
// The gate on the road in
o.push(rect(436, 47.5, 5, 17, 64, "#4b3018", INK), skull(430, 39, 2.8), skull(441, 57, 2.8));
// Wrecked things in no man's land
o.push(catapult(350, 148, 200), rect(398, 120, 10, 6, 30, "#6b4426", INK), circ(404, 125, 2, "#33241a", INK), rect(331, 46, 9, 5, -30, "#6b4426", INK), smoke(398, 118), smoke(330, 45, 0.9), fire(400, 119, 1.3), fire(363, 98, 1.2));
for (const [x, y, r] of [[370, 110, 20], [345, 85, 70], [390, 82, 120], [366, 150, 10], [336, 112, 50], [380, 136, 80]]) o.push(bone(x, y, r));
// Drawbridge
o.push(rect(294, 153, 23, 9, -34, "#6b4a2a", INK));
for (let i = -4; i <= 4; i++) o.push(rect(294 + i * 2.1, 153 - i * 1.42, 0.5, 9, -34, "#3d2a18"));
o.push(rect(283, 151, 4, 4, -34, "#4b3018", INK), rect(289, 166, 4, 4, -34, "#4b3018", INK));
// The fallen siege tower over the ditch (north)
o.push(rect(291, 40, 30, 10, 2, "#5b3d22", INK), rect(291, 40, 30, 5, 2, "#8a6238"));
for (let i = -3; i <= 3; i++) o.push(rect(291 + i * 4.3, 40, 0.8, 10, 2, "#3d2a18"));
o.push(circ(277, 33.5, 2.6, "#33241a", INK), circ(277, 46.5, 2.6, "#33241a", INK), circ(305, 34, 2.6, "#33241a", INK), circ(305, 47, 2.6, "#33241a", INK));
// Planks (south)
for (let i = 0; i < 7; i++) o.push(rect(239 + i * 3.4, 324 + Math.sin(i * 2) * 1, 2.4, 6.5, rnd() * 24 - 12, "#8a6a40", INK));
// Catapult hill
o.push(blob(216, 38, 19, "#94795a", 0.05), blob(216, 37, 13, "#a3886a", 0.05), catapult(206, 32, 40), catapult(221, 28, 30), catapult(228, 41, 36), circ(208, 44, 1.8, "#8a857b", INK), circ(211.5, 45, 1.8, "#8a857b", INK), circ(210, 41.6, 1.8, "#8a857b", INK));
// Burnt village
for (const [x, y, w, h, r] of [[100, 84, 11, 8, 12], [118, 78, 9, 8, -10], [128, 96, 10, 8, 30], [112, 108, 10, 7, -8]]) o.push(rect(x, y, w, h, r, "#2f261e", INK), rect(x, y, w * 0.72, h * 0.66, r, "#4d4034"), rect(x + 2, y - 1, w * 0.6, 0.9, r + 35, "#191410"), rect(x - 2, y + 1, w * 0.5, 0.9, r - 40, "#191410"));
o.push(circ(112, 94, 2.6, "#8a857b", INK), circ(112, 94, 1.5, "#22180f"), smoke(119, 76), smoke(100, 82, 0.8));
// The black altar, hidden
o.push(blob(40, 42, 11, "#3a2f3a", 0.1), rect(40, 41, 6, 4, 8, "#1b1420", INK), circ(40, 41, 1.2, "#b04be0"), circ(40, 41, 4.5, "#b04be0", 'opacity="0.18"'));
for (let i = 0; i < 5; i++) o.push(rect(40 + Math.cos(i * 1.26) * 8, 42 + Math.sin(i * 1.26) * 8, 1.6, 2.6, i * 50, "#15101a", INK));
// War beasts
o.push(rect(48, 160, 17, 15, -8, "#6a5135", 'stroke="#2e2013" stroke-width="6"'), rect(44, 184, 16, 14, 10, "#6a5135", 'stroke="#2e2013" stroke-width="6"'));
for (const [x, y, r] of [[45, 158, 20], [52, 163, -30], [44, 185, 60]]) o.push(`<g transform="translate(${X(x)} ${Y(y)}) rotate(${r})"><ellipse rx="17" ry="10" fill="#33271d" ${INK}/><circle cx="17" r="7" fill="#463527" ${INK}/><path d="M20 -6L28 -9M20 6L28 9" stroke="#e6dcc0" stroke-width="3.5"/></g>`);
// Prison cages
for (const [x, y, r] of [[318, 254, 10], [332, 252, -12], [326, 268, 4]]) { o.push(rect(x, y, 8, 8, r, "#8d7350", INK)); for (let i = -3; i <= 3; i++) o.push(rect(x + i * 1.1, y, 0.35, 8, r, "#2e2013")); }
o.push(tent(340, 266, 30, "#6e3a28"), fire(334, 274, 1.3));
// Mud wrestling
o.push(circ(184, 318, 15, "#5d472e", INK), circ(184, 318, 12, "#4a3725"), blob(184, 318, 9, "#6e573b", 0.14), circ(181, 316, 1.7, "#5f7a3a", INK), circ(187, 319, 1.7, "#5f7a3a", INK));
for (let a = 200; a < 345; a += 16) o.push(rect(184 + Math.cos(a / 57.3) * 18.5, 318 + Math.sin(a / 57.3) * 18.5, 4, 2, a + 90, "#8a6238", INK));
// The Party Orcs
o.push(blob(386, 306, 24, "#a9a565", 0.06), circ(386, 306, 8, "#b04be0", 'opacity="0.22"'), circ(386, 306, 4.6, "#33271d", INK), circ(386, 306, 3.4, "#9d3fe0"), circ(385, 305, 1, "#e3b5ff"));
o.push(tent(370, 296, -30, "#8e4cc0", 1.1), tent(401, 293, 30, "#d0568f", 1.1), tent(402, 318, -25, "#4f86b8", 1.1), tent(373, 320, 20, "#d8a13f", 1.1), rect(388, 288, 9, 4, 0, "#5b3d22", INK), circ(382, 288, 2.2, "#22180f", INK), circ(394, 288, 2.2, "#22180f", INK));
o.push(`<path d="M${X(370)} ${Y(296)}Q${X(386)} ${Y(300)} ${X(401)} ${Y(293)}" stroke="#22180f" stroke-width="2" fill="none"/>`);
["#ffd76a", "#ff7fb0", "#8fe0ff", "#b5ff8a", "#ffd76a"].forEach((c, i) => o.push(circ(374 + i * 5.6, 297.6 + Math.sin((i + 0.6) * 0.62) * 0.9, 0.9, c)));

// The fort
o.push(`<path d="${straight(FORT)}Z" fill="#6f5639"/>`, blob(200, 200, 44, "#7d6243", 0.1));
for (const c of [[170, 168, 14], [228, 226, 13], [176, 236, 10]]) o.push(blob(...c, "#624b31", 0.2, 'opacity="0.8"'));
o.push(line(MAIN.slice(6, 12), 6.6, "#bd9768"), line(MAIN.slice(6, 12), 3.4, "#8e6d47", 'stroke-dasharray="16 9" opacity="0.6"'));
for (const p of WALLS) { o.push(jag(p, 4.4, "#2e2013"), jag(p, 2.6, "#75502d", 'stroke-dasharray="9 3"')); o.push(stakes(p.map(([x, y]) => [x + (x - 200) * 0.07, y + (y - 200) * 0.09]), 7)); }
for (const [x, y] of [[260, 163], [267, 190], [139, 222], [154, 242]]) o.push(rect(x, y, 8, 8, 30, "#4b3018", INK), rect(x, y, 4.4, 4.4, 30, "#7b5430"));
// The breach: a wall in pieces
for (const [x, y, r] of [[216, 150, 20], [222, 146, 70], [209, 156, 120], [214, 160, 40]]) o.push(rect(x, y, 6, 1.8, r, "#75502d", INK));
// The drain
o.push(circ(201, 255, 3.4, "#22180f", INK), circ(201, 255, 2, "#57452f"));
// Chief's hall, huts, forge, cooking pots, smashing yard
o.push(rect(168, 190, 24, 14, 62, "#5b3d22", INK), rect(168, 190, 24, 5, 62, "#7b5430"), skull(175, 203, 2.6));
for (const [x, y, r, c] of [[170, 160, 20, "#7a3b2a"], [188, 153, -10, "#5d4a35"], [240, 160, 40, "#7a3b2a"], [252, 208, 10, "#5d4a35"], [247, 224, 50, "#7a3b2a"], [230, 243, -20, "#5d4a35"], [183, 246, 25, "#7a3b2a"], [152, 206, 70, "#5d4a35"]]) o.push(tent(x, y, r, c, 1.15));
o.push(rect(236, 206, 12, 8, 10, "#4a443e", INK), fire(233, 206, 2), smoke(236, 203), fire(196, 226, 2), circ(204, 230, 3, "#33271d", INK), circ(204, 230, 2, "#7c8a3c"));
o.push(circ(222, 224, 11, "#54402a", INK));
for (let i = 0; i < 22; i++) { const a = rnd() * 6.3, r = Math.sqrt(rnd()) * 9; o.push(rect(222 + Math.cos(a) * r, 224 + Math.sin(a) * r, 1.4 + rnd() * 3, 1 + rnd() * 1.6, rnd() * 180, ["#8c5a3a", "#8a857b", "#b59a4a", "#7a3b2a"][i % 4], 'stroke="#22180f" stroke-width="1.2"')); }
// The Big Orc: the giant statue, one arm lying beside it
o.push(`<g transform="translate(${X(206)} ${Y(178)}) rotate(-28)"><ellipse cx="8" cy="10" rx="52" ry="32" fill="#1d150d" opacity="0.35"/><rect x="-46" y="-30" width="92" height="60" rx="10" fill="#4b3018" ${INK}/><ellipse rx="40" ry="23" fill="#8a6238" ${INK}/><path d="M34 6L66 30" stroke="#22180f" stroke-width="20" stroke-linecap="round"/><path d="M34 6L66 30" stroke="#8a6238" stroke-width="15" stroke-linecap="round"/><circle cx="68" cy="32" r="12" fill="#a37643" ${INK}/><circle cy="3" r="17" fill="#5f7a3a" ${INK}/><path d="M-8 14L-10 24M8 14L10 24" stroke="#e6dcc0" stroke-width="6" stroke-linecap="round"/><circle cx="-6" cy="6" r="2.6" fill="#ffd76a"/><circle cx="6" cy="6" r="2.6" fill="#ffd76a"/></g>`);
o.push(`<g transform="translate(${X(188)} ${Y(176)}) rotate(70)"><path d="M0 0H34" stroke="#22180f" stroke-width="19" stroke-linecap="round"/><path d="M0 0H34" stroke="#8a6238" stroke-width="14" stroke-linecap="round"/><circle cx="38" r="11" fill="#a37643" ${INK}/></g>`);

// Skull Hill: the War Chief
o.push(blob(74, 304, 35, "#7f6546", 0.06), blob(72, 306, 27, "#8d7352", 0.06), blob(69, 309, 19, "#9b805d", 0.06), line([[104, 276], [94, 290], [80, 298], [70, 306]], 3.8, "#b08d62"));
o.push(circ(66, 311, 10.5, "#5d472e", INK), circ(66, 311, 8.5, "#a38a65"));
for (let i = 0; i < 10; i++) { const a = i * 0.628 + 0.3; o.push(`<path d="M0 0L14 0" transform="translate(${X(66 + Math.cos(a) * 11)} ${Y(311 + Math.sin(a) * 11)}) rotate(${a * 57.3})" stroke="#e6dcc0" stroke-width="7" stroke-linecap="round"/>`); }
o.push(rect(61, 315, 6, 5, 40, "#4b3018", INK), skull(61, 315, 3.4), fire(78, 290, 1.4), fire(92, 304, 1.4));

// --- How many orcs ---------------------------------------------------------------------------------------------------------
o.push(count(352, 92, 6, "easy"), count(192, 42, 4, "medium"), count(38, 146, 5, "medium"), count(308, 268, 5, "medium"), count(204, 322, 4, "easy"), count(150, 158, "20+", "hard"), count(98, 322, "8", "hard"), count(412, 306, 6, "friend"));
o.push("</g>");
o.push(`<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46" fill="none" stroke="#22180f" stroke-width="5"/>`);

// --- Names --------------------------------------------------------------------------------------------------------------------
o.push(label(404, 172, "No man's land", "goblins and orcs fight|each other here", 28));
o.push(label(250, 18, "Catapult hill", "breaks whatever's on the road", 24), label(318, 60, "Fallen siege tower", "", 20, "start"), label(312, 160, "Drawbridge", "", 21, "start"), label(262, 338, "Planks", "", 20, "start"));
o.push(label(120, 124, "Burnt village"), label(60, 30, "Black altar", "for War with the Dark", 21, "start"), label(52, 206, "War beasts"), label(340, 290, "Prison cages"), label(184, 346, "Mud wrestling"));
o.push(label(200, 276, "The Orc Fort", "", 34), label(214, 197, "The Big Orc", "", 19), label(150, 187, "chief's hall", "", 16), label(236, 218, "forge", "", 16), label(222, 239, "smashing yard", "", 16), label(226, 133, "the breach", "", 16, "start"), label(206, 258, "the drain", "", 16, "start"));
o.push(label(392, 338, "Party Orcs", "friendly: purp, music, a place to rest"), label(72, 338, "Skull Hill", "the War Chief"));
o.push(`<text x="${X(454)}" y="${Y(72)}" font-size="22" font-weight="700" fill="#7a2f1d" text-anchor="end" ${HALO}>to the Goblin Forest &#8594;</text>`);

// --- Side panel --------------------------------------------------------------------------------------------------------------------
const px = MX + WM * S + 45;
let py = 130;
o.push(`<text x="${px}" y="${py}" font-size="50" font-weight="800">Orc Camps</text><text x="${px}" y="${py + 34}" font-size="21">Layout idea, 460 by 380 metres</text>`);
py += 100;
const row = (pic, t) => { o.push(`<g transform="translate(${px} ${py})">${pic}</g><text x="${px + 75}" y="${py + 7}" font-size="21">${t}</text>`); py += 48; };
const bar = (c, w, d = "") => `<path d="M0 0H56" stroke="${c}" stroke-width="${w}" ${d}/>`;
row(bar("#553f28", 28) + bar("#bd9768", 22), "War road (you can drive)");
row(bar("#5f4930", 18) + bar("#b08d62", 13), "Path");
row(bar("#c39a62", 7, 'stroke-dasharray="9 8"'), "Hidden trail");
row(bar("#3f2f1e", 26) + bar("#57452f", 17), "The big ditch: deep mud");
row(bar("#9b7f57", 22) + bar("#33251a", 14), "Trench");
row('<circle cx="28" r="19" fill="#8d7350"/><circle cx="28" r="14" fill="#4b3824"/><circle cx="29" cy="1" r="9" fill="#6d7c74"/>', "Crater");
row('<path d="M10 8L18 -14L38 -18L48 2L36 16L18 17Z" fill="#6f685c" stroke="#2c2721" stroke-width="2"/>', "Rocks: the edge");
py += 25;
o.push(`<text x="${px}" y="${py}" font-size="26" font-weight="700">Orcs (how many)</text>`); py += 42;
for (const [k, t] of [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"], ["friend", "Friendly"]]) row(`<circle cx="28" r="17" fill="${LEVEL[k]}" stroke="#fff" stroke-width="3"/>`, t);
const ny = H - 190;
o.push(`<g transform="translate(${px + 30} ${ny})" stroke="#2b2116" stroke-width="5" fill="none"><path d="M0 60V0M-16 20L0 0L16 20"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle" fill="#2b2116" stroke="none">N</text></g>`);
o.push(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);

fs.writeFileSync(path.join(__dirname, "../docs/orc_camp_map.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
console.log(W, H);
