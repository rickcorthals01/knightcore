// Draws docs/automan_outpost_map.svg: a close-up of the Automan Outpost with the Secret Tunnels under it (380 x 560 m, north is
// up; GDD §48).   node tools/draw_outpost_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 4, MX = 60, MY = 60, WM = 380, HM = 560, W = MX * 2 + WM * S + 620, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 53, o = [];
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const put = (...s) => o.push(...s);

// --- Helpers ---------------------------------------------------------------------------------------------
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
const roads = (...a) => put(...a.map(p => line(p, 7.6, "#7d5a35")), ...a.map(p => line(p, 6, "#d3aa70")));
const hidden = p => put(line(p, 1.3, "#e8d3a0", 'stroke-dasharray="9 10"'));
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
const INK = 'stroke="#2b2116" stroke-width="2"', HALO = 'paint-order="stroke" stroke="#f6eed8" stroke-width="7" stroke-linejoin="round"';
const circ = (x, y, r, col, extra = "") => `<circle cx="${X(x)}" cy="${Y(y)}" r="${(r * S).toFixed(1)}" fill="${col}" ${extra}/>`;
const at = (x, y, rot, s) => `<g transform="translate(${X(x)} ${Y(y)}) rotate(${rot})">${s}</g>`;
const rect = (x, y, w, h, rot, col, extra = INK) => at(x, y, rot, `<rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" ${extra}/>`);
const label = (x, y, name, sub = "", size = 25, anchor = "middle") => put(`<text x="${X(x)}" y="${Y(y)}" font-size="${size}" font-weight="700" text-anchor="${anchor}" ${HALO}>${name}</text>` +
	sub.split("|").filter(Boolean).map((t, i) => `<text x="${X(x)}" y="${+Y(y) + 22 + i * 20}" font-size="17" text-anchor="${anchor}" ${HALO}>${t}</text>`).join(""));
const way = (x, y, t, anchor) => put(`<text x="${X(x)}" y="${Y(y)}" font-size="22" font-weight="700" fill="#7a2f1d" text-anchor="${anchor}" ${HALO}>${t}</text>`);
const LEVEL = { easy: "#3f8f4a", medium: "#d9822b", hard: "#b3262e", friend: "#7b3fb0" };
const count = (x, y, n, level) => put(`<g transform="translate(${X(x)} ${Y(y)})"><circle r="19" fill="${LEVEL[level]}" stroke="#fff" stroke-width="3"/><text y="6" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${n}</text></g>`);
const fire = (x, y) => circ(x, y, 2.4, "#57432f") + circ(x, y, 1.4, "#ff8c2a") + circ(x, y, 0.7, "#ffd76a");
const tree = (x, y, r, cols) => circ(x + 0.8, y + 1, r, "#1c2a18", 'opacity="0.35"') + circ(x, y, r, cols[Math.floor(rnd() * cols.length)]) + circ(x - r * 0.25, y - r * 0.3, r * 0.5, "#fff", 'opacity="0.1"');
const rock = (x, y, r, col = "#8d897f") => { const p = []; for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283 + rnd() * 0.4, k = r * (0.75 + rnd() * 0.35); p.push(`${X(x + Math.cos(a) * k)} ${Y(y + Math.sin(a) * k)}`); } return `<path d="M${p.join("L")}Z" fill="${col}" stroke="#3a362f" stroke-width="2"/>`; };
const sign = (x, y) => rect(x, y, 4.4, 1.4, 0, "#6b4526") + rect(x, y - 1.4, 5.2, 2.4, 0, "#e9d6a4");
const seat = (x, y) => [[-1.6, -1.6], [1.6, -1.6], [-1.6, 1.6], [1.6, 1.6]].map(([a, b]) => circ(x + a, y + b, 0.5, "#3d2a18")).join("") + rect(x, y, 3.4, 3.4, 0, "#a9773f") + rect(x, y, 1.2, 3.4, 0, "#6b4526", "");
// A log cabin: its roof from above, with a ridge and a chimney.
const house = (x, y, w, h, rot, col) => at(x, y, rot, `<rect x="${-w * S / 2 + 5}" y="${-h * S / 2 + 6}" width="${w * S}" height="${h * S}" fill="#1c2a18" opacity="0.35"/><rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" ${INK}/><rect x="${-w * S / 2}" y="0" width="${w * S}" height="${h * S / 2}" fill="#000" opacity="0.16"/>` +
	Array.from({ length: Math.floor(w / 2) }, (_, i) => `<path d="M${-w * S / 2 + (i + 1) * 10} ${-h * S / 2}V${h * S / 2}" stroke="#000" opacity="0.13" stroke-width="2"/>`).join("") + `<path d="M${-w * S / 2} 0H${w * S / 2}" stroke="#2b2116" stroke-width="4"/>`);
const ground = (base, spots) => { put(`<defs><clipPath id="m"><rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46"/></clipPath></defs><g clip-path="url(#m)"><rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" fill="${base}"/>`);
	for (let i = 0; i < 120; i++) put(blob(rnd() * WM, rnd() * HM, 8 + rnd() * 20, spots[i % spots.length], 0.2, 'opacity="0.5"')); };
// Trees everywhere that's free: thick along the edge.
function forest(n, cols, dark, free, edge = () => true) {
	const all = [];
	for (let i = 0; i < n; i++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 5)) all.push([x, y, 3 + rnd() * 2.8, cols]); }
	for (let i = 0; i < 520; i++) { const k = i / 520 * 2 * (WM + HM), d = rnd() * 17; const [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : k < 2 * WM + HM ? [k - WM - HM, HM - d] : [d, k - 2 * WM - HM];
		if (edge(x, y) && free(x, y, 3)) all.push([x, y, 5 + rnd() * 3, dark]); }
	for (const t of all.sort((a, b) => a[1] - b[1])) put(tree(...t));
}
const frame = () => put("</g>", `<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46" fill="none" stroke="#2b2116" stroke-width="5"/>`);
const dash = (c, w, d = "") => `<path d="M0 0H56" stroke="${c}" stroke-width="${w}" ${d}/>`;
function panel(title, rows, what, levels, file) {
	const px = MX + WM * S + 45; let y = 130;
	put(`<text x="${px}" y="${y}" font-size="50" font-weight="800">${title}</text><text x="${px}" y="${y + 34}" font-size="21">Layout idea, ${WM} by ${HM} metres</text>`); y += 100;
	const row = (pic, t) => { put(`<g transform="translate(${px} ${y})">${pic}</g><text x="${px + 75}" y="${y + 7}" font-size="21">${t}</text>`); y += 48; };
	rows.forEach(r => row(...r)); y += 25;
	put(`<text x="${px}" y="${y}" font-size="26" font-weight="700">${what}</text>`); y += 42;
	levels.forEach(([k, t]) => row(`<circle cx="28" r="17" fill="${LEVEL[k]}" stroke="#fff" stroke-width="3"/>`, t));
	const ny = H - 190;
	put(`<g transform="translate(${px + 30} ${ny})" stroke="#2b2116" stroke-width="5" fill="none"><path d="M0 60V0M-16 20L0 0L16 20"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle" fill="#2b2116" stroke="none">N</text></g>`);
	put(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);
	fs.writeFileSync(path.join(__dirname, "../docs", file), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
	o = [];
}
const smooth = p => { const q = i => p[Math.max(0, Math.min(p.length - 1, i))], r = []; for (let i = 0; i < p.length - 1; i++) for (let k = 0; k < 12; k++) { const t = k / 12, [a, b, c, d] = [q(i - 1), q(i), q(i + 1), q(i + 2)]; r.push([0, 1].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); } r.push(p[p.length - 1]); return r; };
const wide = (p, w, col, extra = "") => `<path d="M${p.map(([x, y]) => X(x) + " " + Y(y)).join("L")}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
const R = (w, h, col, extra = INK, x = 0, y = 0) => `<rect x="${(x - w / 2) * S}" y="${(y - h / 2) * S}" width="${w * S}" height="${h * S}" fill="${col}" ${extra}/>`;
const deg = r => r * 57.2958;
const drop = (x, y, w, h, r, n) => `<g opacity="0.28">${Array.from({ length: Math.ceil(n) }, (_, i) => at(x + i + 1, y + i + 1, deg(r), R(w, h, "#1c1a22", ""))).join("")}</g>`;

const WALL = [[98, 190], [116, 214], [108, 262], [172, 296], [262, 288], [332, 240], [352, 164], [330, 88], [258, 46], [170, 36], [96, 68], [84, 128], [92, 156]];
const ROADS = [smooth([[-10, 196], [36, 190], [70, 178], [95, 173], [140, 172], [176, 174]]), smooth([[236, 190], [262, 204], [286, 214]])];
const PATHS = [smooth([[206, 136], [200, 112], [172, 98], [134, 96]]), smooth([[200, 112], [206, 84], [204, 64]]), smooth([[238, 156], [262, 144], [280, 130]]), smooth([[184, 202], [166, 222], [152, 236]]), smooth([[204, 210], [206, 232], [214, 250]]), smooth([[166, 222], [176, 244], [180, 262]]), smooth([[-10, 452], [24, 448], [52, 430]])];
const TUNNELS = [smooth([[58, 426], [92, 410], [128, 424], [168, 412], [196, 378], [194, 326], [184, 274]]), smooth([[168, 412], [212, 430], [256, 420], [300, 388], [316, 340], [306, 284], [296, 234]]), smooth([[128, 424], [116, 470], [152, 506], [208, 500], [240, 462], [248, 424]]), smooth([[208, 500], [262, 514], [312, 492]])];
const CAVES = [[128, 424, 17], [250, 422, 25], [152, 506, 15], [314, 490, 19]];

ground("#dfba74", ["#d7b069", "#e8c888", "#cfa75f"]);
for (let i = 0; i < 105; i++) { const x = rnd() * WM, y = rnd() * HM, w = 12 + rnd() * 18, b = 3 + rnd() * 4, p = [[x - w, y + b], [x - w / 2, y], [x, y - b * 0.4], [x + w / 2, y + b * 0.3], [x + w, y + b * 1.3]]; put(line(p.map(([a, c]) => [a, c + 1.6]), 2.4, "#a97f3c", 'opacity="0.28"'), line(p, 1.4, "#f5dda6", 'opacity="0.85"')); }

// === The tunnels: drawn as if the ground is cut open ===
put(`<path d="${curve([[20, 396], [90, 352], [170, 336], [270, 330], [350, 352], [372, 430], [356, 520], [270, 546], [150, 544], [60, 516], [16, 460], [20, 396]])}Z" fill="#7d5a35" opacity="0.5" stroke="#5b3a1c" stroke-width="4" stroke-dasharray="14 10"/>`);
put(...TUNNELS.map(p => wide(p, 13, "#2e1d10")), ...CAVES.map(([x, y, r]) => blob(x, y, r + 3, "#2e1d10", 0.08)), ...TUNNELS.map(p => wide(p, 8, "#a8824f")), ...CAVES.map(([x, y, r]) => blob(x, y, r, "#a8824f", 0.08)));
put(blob(258, 426, 13, "#3f7f93", 0.12, INK), blob(258, 426, 8, "#5fa7ba", 0.12));
for (const p of TUNNELS) for (let i = 6; i < p.length - 4; i += 9) { if (CAVES.some(([x, y, r]) => Math.hypot(p[i][0] - x, p[i][1] - y) < r + 4)) continue; const a = Math.atan2(p[i + 1][1] - p[i][1], p[i + 1][0] - p[i][0]); put(at(p[i][0], p[i][1], deg(a), R(1.2, 9.6, "#5b3a1c", 'stroke="#2b1a0c" stroke-width="1.5"'))); }
const crate = (x, y, r = 0, c = "#b98545") => put(at(x, y, r, R(4.6, 4.6, c) + `<path d="M-9 -9L9 9M9 -9L-9 9" stroke="#5b3a1c" stroke-width="2"/>`));
[[120, 416, 5], [126, 415, -8], [122, 422, 12], [135, 433, 20]].forEach(c => crate(...c)); [[306, 482, 0], [312, 480, 10], [322, 494, -12]].forEach(c => crate(...c, "#6f7f8f")); put(circ(318, 485, 2.6, "#f2c14e", INK));
for (let i = 0; i < 7; i++) put(rock(268 + rnd() * 10 - 4, 512 + rnd() * 8 - 4, 2 + rnd() * 2, "#7d6a52"));
for (const [x, y] of [[92, 410], [180, 400], [195, 340], [222, 430], [304, 380], [312, 310], [118, 474], [228, 478]]) put(circ(x, y, 4, "#ffb54d", 'opacity="0.45"'), circ(x, y, 1.2, "#ffd76a", 'stroke="#2b2116" stroke-width="1.5"'));

// === The outpost ===
const poly = p => "M" + p.map(([x, y]) => X(x) + " " + Y(y)).join("L");
put(`<path d="${poly(WALL)}Z" fill="#cda867"/>`);
put(...PATHS.map(p => wide(p, 6, "#9a7442")), ...PATHS.map(p => wide(p, 4.6, "#ecd29a")), ...ROADS.map(p => wide(p, 11, "#5a5048")), ...ROADS.map(p => wide(p, 9, "#77706a")));
put(blob(206, 173, 39, "#5a5048", 0.05), blob(206, 173, 37, "#66605c", 0.05));
for (const [x, y, r] of [[198, 168, 17], [213, 178, 15], [204, 180, 23], [212, 166, 11]]) put(`<circle cx="${X(x)}" cy="${Y(y)}" r="${r * S}" fill="none" stroke="#2d2a29" stroke-width="5" opacity="0.6" stroke-dasharray="${r * 14} ${r * 6}"/><circle cx="${X(x)}" cy="${Y(y)}" r="${(r - 1.8) * S}" fill="none" stroke="#2d2a29" stroke-width="5" opacity="0.6" stroke-dasharray="${r * 14} ${r * 6}"/>`);
put(wide(WALL, 8, "#6f5230"), wide(WALL, 6, "#b48a50"), wide(WALL, 1.4, "#e0bd83", 'stroke-dasharray="10 9"'));
const tower = (x, y) => put(circ(x + 1.2, y + 1.6, 7, "#2b1a0c", 'opacity="0.35"'), circ(x, y, 7, "#b48a50", INK), circ(x, y, 5, "#8f2f3c", INK), circ(x - 1.3, y - 1.5, 2, "#c25a62"), circ(x, y, 0.9, "#f2c14e", INK));
WALL.slice(1, -1).forEach(([x, y]) => tower(x, y)); tower(98, 190); tower(92, 156); put(rect(93, 173, 5, 26, 10, "#5b3a1c"), rect(96.4, 173, 1.8, 20, 10, "#f2c14e"));
// A tent from above: cloth in strips round a pole; the big ones have a gold top
const tent = (x, y, r, a, b, n = 12, gold = false) => { put(circ(x + 1.4, y + 1.8, r, "#2b1a0c", 'opacity="0.35"')); for (let i = 0; i < n; i++) { const p = k => `${X(x + Math.cos(k / n * 6.2832) * r)} ${Y(y + Math.sin(k / n * 6.2832) * r)}`; put(`<path d="M${X(x)} ${Y(y)}L${p(i)}L${p(i + 1)}Z" fill="${i % 2 ? a : b}" stroke="#2b2116" stroke-width="1.5"/>`); } put(circ(x, y, gold ? r * 0.16 : 0.9, "#f2c14e", INK)); };
[[124, 82], [146, 78], [168, 80], [118, 108], [140, 112], [162, 112], [186, 62], [224, 66], [226, 88], [184, 92]].forEach(([x, y], i) => tent(x, y, 8.5, i % 2 ? "#2f6f6a" : "#2c3550", "#ece3cf", 10));
tent(296, 122, 27, "#9c2436", "#f0dfb8", 20, true); tent(272, 104, 10, "#9c2436", "#f0dfb8", 12); tent(322, 142, 10, "#9c2436", "#f0dfb8", 12);
for (const [x, y] of [[270, 128], [276, 144]]) put(circ(x, y, 1.4, "#ffb52e", INK));
const flat = (x, y, w, h, r, c, strip) => put(at(x + 1.4, y + 1.8, r, R(w, h, "#2b1a0c", 'opacity="0.35"')), at(x, y, r, R(w, h, c) + R(w - 2, h - 2, "none", 'stroke="#fff" stroke-width="2" opacity="0.4"') + (strip ? R(w, 2, strip, "", 0, -h / 2 + 1) : "")));
flat(184, 272, 26, 17, 6, "#e6e2da", "#d13b3b"); for (let i = 0; i < 5; i++) put(at(173 + i * 5.2, 264 + i * 0.6, 6, R(2.4, 2, ["#d13b3b", "#ffffff", "#2f66c4"][i % 3], "")));
flat(138, 240, 22, 16, -14, "#d98b3a", "#f2c14e"); put(circ(146, 228, 2.4, "#8a4f2a", INK), circ(146, 228, 1.1, "#ff8c2a")); flat(228, 258, 28, 18, -8, "#5c3f7a", "#e3b0f5"); for (const [x, y] of [[206, 268], [212, 272], [244, 272]]) put(circ(x, y, 2.2, "#9c2436", INK), circ(x, y, 0.9, "#f2c14e"));
flat(296, 222, 38, 26, -22, "#77808a", "#f2a33a"); for (const [x, y] of [[326, 198], [333, 188]]) put(circ(x + 0.8, y + 1, 5, "#2b1a0c", 'opacity="0.35"'), circ(x, y, 5, "#c94a2f", INK), circ(x - 1, y - 1.2, 2, "#e88a6a"));
// Black cars, all facing the square
const car = (x, y, r, c = "#1d1f26") => put(at(x, y, r, R(3.8, 8, c) + R(2.8, 2, "#8fb4c9", "", 0, -1.4) + R(2.8, 1.2, "#8fb4c9", "", 0, 2.6) + R(0.8, 0.6, "#fff3b0", "", -1.2, -3.8) + R(0.8, 0.6, "#fff3b0", "", 1.2, -3.8)));
[-64, -50, -36].forEach(a => car(206 + Math.cos(a / 57.3) * 33, 173 + Math.sin(a / 57.3) * 33, a - 90)); [128, 142, 112].forEach(a => car(206 + Math.cos(a / 57.3) * 32, 173 + Math.sin(a / 57.3) * 32, a - 90)); car(208, 168, 48); car(274, 208, 75, "#e9e9ee"); car(270, 222, 70);
// Cannons with loudspeakers on the wall
for (const [x, y, r] of [[87, 142, -100], [103, 238, -80], [132, 52, -30], [132, 274, -150]]) put(at(x, y, r, R(2.6, 8, "#33343c", INK, 0, -3) + R(5.4, 4, "#1d1f26", INK, 0, 2) + `<circle cx="0" cy="${2 * S}" r="5" fill="#8b8d97" ${INK}/>`));
// Where the tunnels come up, and the way in
const hatch = (x, y) => put(circ(x, y, 3.6, "#1d1208", INK), `<circle cx="${X(x)}" cy="${Y(y)}" r="${5.4 * S}" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/>`); hatch(188, 276); hatch(293, 228); hatch(55, 428);
for (const [x, y, r] of [[46, 416, 6], [58, 414, 5], [68, 418, 4.5], [44, 437, 4], [66, 438, 4]]) put(rock(x, y, r, "#9a7f58"));
// No edge: this is a close-up out of the big desert (draw_desert_map.js)
const edge = []; for (let i = 0; i < 0; i++) { const k = i / 520 * 2 * (WM + HM), d = rnd() * 12, [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : k < 2 * WM + HM ? [k - WM - HM, HM - d] : [d, k - 2 * WM - HM]; if (near(ROADS[0], x, y) > 14 && near(PATHS[6], x, y) > 12) edge.push([x, y]); }
for (const [x, y] of edge.sort((a, b) => a[1] - b[1])) { const q = 4.5 + rnd() * 4.5; put(circ(x + 1, y + 2, q * 0.95, "#3a2c18", 'opacity="0.3"'), rock(x, y, q, ["#a9875a", "#b8966a", "#967548"][Math.floor(rnd() * 3)])); }
for (let i = 0; i < 70; i++) { const x = 20 + rnd() * 340, y = 16 + rnd() * 320; const inside = x > 80 && x < 356 && y > 30 && y < 302; if (!inside && near(ROADS[0], x, y) > 12) put(rnd() < 0.5 ? rock(x, y, 2 + rnd() * 3, "#a9875a") : at(x, y, 0, [-9, -5, 0, 5, 9].map(k => `<path d="M${k * 0.4} 6Q${k * 0.6} -4 ${k * 1.3} ${-12 + Math.abs(k) * 0.6}" stroke="#8d8446" stroke-width="3" fill="none" stroke-linecap="round"/>`).join(""))); }
count(76, 160, 4, "medium"); count(206, 148, 8, "medium"); count(150, 95, 6, "medium"); count(262, 152, 4, "hard"); count(310, 240, 3, "medium"); count(152, 494, 4, "easy"); count(240, 408, 5, "medium");
const goal = (x, y, n) => put(`<g transform="translate(${X(x)} ${Y(y)})"><path d="M0 -22L6 -7L22 -7L9 3L14 19L0 9L-14 19L-9 3L-22 -7L-6 -7Z" fill="#ffd23f" stroke="#2b2116" stroke-width="2.5"/><text y="7" font-size="17" font-weight="800" text-anchor="middle">${n}</text></g>`); goal(296, 108, 1); goal(330, 206, 2); goal(120, 254, 2); goal(312, 222, 2);
frame();

label(296, 157, "The Great Tent", "the leader; the battle plans", 24); label(152, 130, "The camp", "sleeping tents", 22); label(206, 186, "Drift Square", "", 24); label(128, 226, "Grill", "", 18, "end"); label(176, 287, "Barber", "", 19, "end"); label(246, 246, "Tea lounge", "", 19, "start");
label(312, 206, "Workshop", "", 22, "end"); label(340, 180, "fuel", "", 17, "end"); label(70, 148, "main gate", "", 18, "end"); label(96, 286, "music cannons", "", 17);
label(200, 322, "up behind the mirror", "", 17, "start"); label(302, 292, "up under a car", "", 17, "end");
label(190, 366, "The Secret Tunnels", "under the ground", 30); label(52, 458, "The old well", "way in", 20, "start"); label(128, 448, "Store room", "", 18); label(256, 458, "The pool", "", 19, "start"); label(152, 532, "Guards' den", "", 18); label(314, 519, "Treasure", "behind the rubble", 18);
label(262, 24, "The Automan Outpost", "", 34);
way(6, 212, "&#8592; to the battlefield", "start"); way(8, 474, "&#8592; from the dry river", "start");
panel("The Outpost", [[dash("#5a5048", 28) + dash("#77706a", 22), "Road (you can drive)"], [dash("#9a7442", 20) + dash("#ecd29a", 15), "Path, on foot"], [dash("#2e1d10", 32) + dash("#a8824f", 18), "Tunnel, under the ground"], ['<circle cx="28" r="12" fill="#1d1208"/><circle cx="28" r="18" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/>', "Where a tunnel comes up"], [dash("#6f5230", 28) + dash("#b48a50", 21), "Wall with towers"],
	['<path d="M28 -22L34 -7L50 -7L37 3L42 19L28 9L14 19L19 3L6 -7L22 -7Z" fill="#ffd23f" stroke="#2b2116" stroke-width="2.5"/><text x="28" y="7" font-size="17" font-weight="800" text-anchor="middle">1</text>', "Mission 1: steal the battle plans"], ['<path d="M28 -22L34 -7L50 -7L37 3L42 19L28 9L14 19L19 3L6 -7L22 -7Z" fill="#ffd23f" stroke="#2b2116" stroke-width="2.5"/><text x="28" y="7" font-size="17" font-weight="800" text-anchor="middle">2</text>', "Mission 2: things to break"]],
	"Who's there (how many)", [["easy", "Easy: sleepy guards"], ["medium", "Medium: Automans"], ["hard", "Hard: the leader's guards"]], "automan_outpost_map.svg");
console.log(W, H);
