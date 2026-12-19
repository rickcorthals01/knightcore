// Draws docs/beetleham_map.svg (970 x 510 m, north is up; GDD 48.19).
// x and y are the world x - 3230 and z + 560.   node tools/draw_beetleham_map.js
const fs = require("fs"), path = require("path");
const MX = 60, MY = 60, B = [];  // B: the buildings on the map being drawn
let S = 1, WM = 1, HM = 1, W = 1, H = 1, seed = 1, o = [];
const start = (s, w, h, sd) => { S = s; WM = w; HM = h; W = Math.round(MX * 2 + w * s + 620); H = Math.round(MY * 2 + h * s); seed = sd; o = []; B.length = 0; };
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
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
	Array.from({ length: Math.floor(w / 2) }, (_, i) => `<path d="M${-w * S / 2 + (i + 1) * 2 * S} ${-h * S / 2}V${h * S / 2}" stroke="#000" opacity="0.13" stroke-width="2"/>`).join("") + `<path d="M${-w * S / 2} 0H${w * S / 2}" stroke="#2b2116" stroke-width="4"/>`);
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
	put(`<path d="M${px} ${ny + 110}h${100 * S}m0 -9v18m${-100 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 100 * S + 16}" y="${ny + 117}" font-size="21">100 metres</text>`);
	fs.writeFileSync(path.join(__dirname, "../docs", file), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
	o = [];
}
const smooth = p => { const q = i => p[Math.max(0, Math.min(p.length - 1, i))], r = []; for (let i = 0; i < p.length - 1; i++) for (let k = 0; k < 12; k++) { const t = k / 12, [a, b, c, d] = [q(i - 1), q(i), q(i + 1), q(i + 2)]; r.push([0, 1].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); } r.push(p[p.length - 1]); return r; };
const wide = (p, w, col, extra = "") => `<path d="M${p.map(([x, y]) => X(x) + " " + Y(y)).join("L")}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
const R = (w, h, col, extra = INK, x = 0, y = 0) => `<rect x="${(x - w / 2) * S}" y="${(y - h / 2) * S}" width="${w * S}" height="${h * S}" fill="${col}" ${extra}/>`;
const deg = r => r * 57.2958;
const beside = (p, t, side, d) => { const i = Math.max(0, Math.min(p.length - 2, Math.floor(t * (p.length - 1)))), [ax, ay] = p[i], [bx, by] = p[i + 1], l = Math.hypot(bx - ax, by - ay), f = t * (p.length - 1) - i, ux = (bx - ax) / l, uy = (by - ay) / l; return [ax + (bx - ax) * f - uy * side * d, ay + (by - ay) * f + ux * side * d, Math.atan2(uy, ux) + (side > 0 ? Math.PI : 0)]; };
const inside = (p, x, y) => { let c = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if ((p[i][1] > y) !== (p[j][1] > y) && x < (p[j][0] - p[i][0]) * (y - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) c = !c; return c; };
const shape = p => "M" + p.map(([x, y]) => X(x) + " " + Y(y)).join("L") + "Z";
const layer = (p, c, edge) => put(`<path d="${curve([...p, p[0]])}Z" fill="${c}" stroke="${edge}" stroke-width="3"/>`);
const row = (list, w, dark, light) => put(...list.map(p => wide(p, w + 1.6, dark)), ...list.map(p => wide(p, w, light)));

// --- Buildings: each stands on a road; none may touch a road, water or another building ---
let ROADS = [], KEEP = () => true;  // ROADS: [line, half its width]; KEEP(x, y): may something stand here?
const points = b => { const a = b.r / 57.2958, r = []; for (let i = -3; i <= 3; i++) for (let j = -3; j <= 3; j++) { const u = b.w * i / 6, v = b.h * j / 6; r.push([b.x + u * Math.cos(a) - v * Math.sin(a), b.y + u * Math.sin(a) + v * Math.cos(a)]); } return r; };
const within = (b, x, y, m) => { const a = -b.r / 57.2958, u = (x - b.x) * Math.cos(a) - (y - b.y) * Math.sin(a), v = (x - b.x) * Math.sin(a) + (y - b.y) * Math.cos(a); return Math.abs(u) < b.w / 2 + m && Math.abs(v) < b.h / 2 + m; };
const gap = b => Math.min(...points(b).map(p => Math.min(...ROADS.map(([l, h]) => near(l, ...p) - h))));
const clash = (b, m) => B.find(c => c !== b && (points(b).some(p => within(c, ...p, m)) || points(c).some(p => within(b, ...p, m))));
const fits = b => gap(b) > 0.6 && !clash(b, 1.2) && points(b).every(p => KEEP(...p));
const by = (i, t, side, w, h, col, name, away = 2) => { const [x, y, a] = beside(ROADS[i][0], t, side, ROADS[i][1] + away + h / 2), b = { x, y, w, h, r: deg(a), col, name }; B.push(b); return b; };
// Small houses all along a road, wherever one fits
function houses(i, from, to, every, size, cols, chance = 1) {
	for (let t = from; t < to; t += every) for (const side of [1, -1]) {
		if (rnd() > chance) continue;
		const [w, h] = size(), [x, y, a] = beside(ROADS[i][0], t, side, ROADS[i][1] + 1.6 + rnd() * 1.6 + h / 2);
		const b = { x, y, w, h, r: deg(a) + rnd() * 8 - 4, col: cols[Math.floor(rnd() * cols.length)], name: "" };
		if (fits(b)) B.push(b);
	}
}
function check(map) {
	let bad = 0;
	for (const b of B) { const g = gap(b), c = clash(b, 0); if (g < 0 || g > 9 || c || !points(b).every(p => KEEP(...p))) { bad++; console.log("!!", map, b.name || "house", b.x.toFixed(), b.y.toFixed(), "road", g.toFixed(1), c ? "hits " + (c.name || "house") : ""); } }
	console.log(map, W, H, B.length + " buildings, wrong: " + bad);
}
const roof = (b, snow = 0) => put(house(b.x, b.y, b.w, b.h, b.r, b.col), snow ? at(b.x, b.y, b.r, R(b.w - 1.4, b.h * 0.42 * snow, "#f7f9fc", 'opacity="0.95"', 0, -b.h * 0.22) + R(b.w - 3, b.h * 0.3 * snow, "#e3e9f2", 'opacity="0.9"', 0, b.h * 0.25)) : "");
const rim = (n, deep, col, free, q = [5, 5]) => {
	const e = [];
	for (let i = 0; i < n; i++) { const k = i / n * 2 * (WM + HM), d = rnd() * deep, [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : k < 2 * WM + HM ? [k - WM - HM, HM - d] : [d, k - 2 * WM - HM]; if (free(x, y)) e.push([x, y]); }
	for (const [x, y] of e.sort((a, b) => a[1] - b[1])) { const r = q[0] + rnd() * q[1]; put(circ(x + r * 0.2, y + r * 0.35, r * 0.95, "#20242c", 'opacity="0.3"'), rock(x, y, r, col[Math.floor(rnd() * col.length)])); }
};
const snowtree = (x, y, r) => put(circ(x + 0.8, y + 1.2, r, "#20303a", 'opacity="0.3"'), circ(x, y, r, ["#2f5f56", "#376b5f", "#2a544d"][Math.floor(rnd() * 3)]), circ(x - r * 0.18, y - r * 0.22, r * 0.6, "#eef3f7", 'opacity="0.85"'));


const GOLD = "#f2c14e", WHITE = "#f3efe4", SLATE = "#5d7fae", DARK = 'stroke="#2b2f38" stroke-width="2"';
// A little round car, seen from above
const BUG = (x, y, r, col) => at(x, y, r, `<ellipse rx="${3.6 * S}" ry="${2.3 * S}" fill="${col}" ${DARK}/><ellipse cx="${0.3 * S}" rx="${1.8 * S}" ry="${1.5 * S}" fill="#cfe2f2" ${DARK}/>`);

// ============================================ Beetleham ============================================
{
	start(1.6, 970, 510, 77);
	const RIVER = smooth([[930, 40], [880, 120], [800, 196], [700, 244], [590, 272], [490, 300], [410, 346], [340, 410], [290, 470], [266, 540]]);
	const ROAD = smooth([[196, -20], [186, 14], [120, 24], [44, 40], [52, 66], [130, 58], [196, 60], [190, 84], [112, 92], [58, 108], [78, 134], [150, 124], [232, 112], [300, 124], [372, 136], [420, 156], [452, 178]]);
	const LANES = [[[300, 124], [286, 180], [300, 240], [330, 290], [340, 340]], [[420, 156], [416, 210], [400, 250], [388, 296]], [[300, 240], [350, 226], [412, 222]], [[372, 136], [386, 88], [440, 58], [530, 48], [620, 50], [700, 66], [766, 92]], [[232, 112], [198, 156], [190, 214], [232, 262], [330, 290]], [[452, 178], [462, 238], [500, 260], [556, 262]], [[388, 296], [436, 372]], [[436, 372], [490, 404], [570, 410], [650, 392], [716, 372]], [[436, 372], [434, 402], [454, 418]]].map(smooth);
	ROADS = [[ROAD, 5], ...LANES.map(p => [p, 3])];
	const CH = [596, 162], MON = [768, 128];
	const HILLS = [[92, 66, 104], [30, 230, 70], [90, 400, 88], [180, 480, 60], [310, 6, 62], [470, -12, 46], [640, -18, 56], [800, 0, 74], [910, 10, 90], [960, 180, 84], [940, 330, 70], [880, 470, 92], [720, 506, 64], [560, 512, 54]];
	ground("#6f9455", ["#7da35f", "#648a4e", "#8aab66"]);
	for (const [x, y, r] of HILLS) put(blob(x, y, r * 1.16, "#6d8560", 0.12), blob(x, y, r, "#85898e", 0.14)); for (const [x, y, r] of HILLS) put(blob(x - 2, y - 4, r * 0.66, "#a6abb2", 0.16), blob(x - 4, y - 8, r * 0.42, "#f4f7fb", 0.2));
	for (const [x, y, r] of [[330, 190, 150], [560, 160, 130], [500, 410, 96], [700, 140, 76]]) put(blob(x, y, r, "#93b56a", 0.1, 'opacity="0.65"'));
	// The grand river, from a waterfall in the mountains
	put(wide(RIVER, 52, "#cdbb8a"), wide(RIVER, 44, "#2f6f9c"), wide(RIVER, 36, "#4aa6dc"), wide(RIVER, 14, "#7cc6ee", 'opacity="0.7"')); for (let i = 6; i < RIVER.length - 8; i += 7) { const [x, y] = RIVER[i]; put(wide([[x - 8, y + rnd() * 20 - 10], [x + 4, y + rnd() * 20 - 10]], 1.2, "#e6f6ff", 'opacity="0.8"')); }
	put(rect(924, 48, 46, 22, -58, "#e6f6ff", ""), circ(898, 94, 27, "#fff", 'opacity="0.75"'), circ(906, 78, 18, "#fff", 'opacity="0.8"'));
	row([ROAD], 10, "#6b5a48", "#cdbb98"); row(LANES, 5.6, "#6b5a48", "#d6c7a6");
	// The bridge
	{ const a = [394, 306], b = [432, 366]; put(wide([a, b], 12, "#2b2f38"), wide([a, b], 10, "#d8d2c2"), wide([a, b], 6, "#b9b09a")); for (const [x, y] of [a, b]) for (const s of [-6, 6]) put(circ(x + s, y - s * 0.6, 2.2, WHITE, DARK)); }
	// The church: the biggest thing in the valley, on a white terrace above the river
	const [cx, cy] = CH, K = 1.3; put(`<g transform="translate(${X(cx)} ${Y(cy)}) scale(${K}) translate(${-X(cx)} ${-Y(cy)})">`); put(rect(cx + 4, cy + 6, 178, 124, 0, "#1c2418", 'opacity="0.3"'), `<rect x="${X(cx - 88)}" y="${Y(cy - 60)}" width="${176 * S}" height="${120 * S}" rx="26" fill="#e9e2cf" stroke="#6b5a48" stroke-width="4"/>`);
	for (let i = 0; i < 10; i++) for (let j = 0; j < 7; j++) if ((i + j) % 2) put(rect(cx - 79 + i * 17.5, cy - 51 + j * 17, 17.5, 17, 0, "#ded4ba", 'opacity="0.7"'));
	for (let i = 0; i < 6; i++) put(rect(cx + 6, cy + 62 + i * 3.4, 60 + i * 5, 3.2, 0, i % 2 ? "#cfc6b0" : "#f3efe4", 'stroke="#6b5a48" stroke-width="1.5"'));
	for (let i = 0; i < 9; i++) if (i < 3 || i > 5) put(rect(cx - 46 + i * 13, cy, 2.6, 66, 0, "#c9c2b0", DARK));
	put(rect(cx + 2, cy, 118, 48, 0, "#7f9cc4", DARK), house(cx + 2, cy, 118, 28, 0, SLATE), rect(cx + 8, cy, 34, 92, 0, "#7f9cc4", DARK), at(cx + 8, cy, 90, `<rect x="${-46 * S}" y="${-13 * S}" width="${92 * S}" height="${26 * S}" fill="${SLATE}" ${INK}/><rect x="${-46 * S}" y="0" width="${92 * S}" height="${13 * S}" fill="#000" opacity="0.16"/><path d="M${-46 * S} 0H${46 * S}" stroke="#2b2116" stroke-width="4"/>`));
	put(circ(cx + 63, cy, 21, "#7f9cc4", DARK), circ(cx + 63, cy, 14, SLATE, DARK)); for (let i = 0; i < 7; i++) put(at(cx + 63, cy, 12 + i * 26, `<path d="M0 0V${-14 * S}" stroke="#2b2f38" stroke-width="1.6"/>`));
	const dome = (x, y, r, c) => put(circ(x + 2, y + 3, r, "#1c2418", 'opacity="0.35"'), circ(x, y, r, WHITE, DARK), circ(x, y, r * 0.82, c, DARK), ...Array.from({ length: 12 }, (_, i) => at(x, y, i * 30, `<path d="M0 0V${-r * 0.82 * S}" stroke="#a87820" stroke-width="1.8"/>`)), circ(x, y, r * 0.26, WHITE, DARK), at(x, y, 0, `<path d="M0 -11V11M-7 -4H7" stroke="#a87820" stroke-width="4"/>`));
	dome(cx + 8, cy, 19, GOLD); for (const s of [-1, 1]) dome(cx - 58, cy + s * 20, 11, GOLD); for (const [a, b] of [[8, -46], [8, 46]]) put(circ(cx + a, cy + b, 6, WHITE, DARK), circ(cx + a, cy + b, 4, GOLD, DARK));
	put(circ(cx - 66, cy, 6, "#8fd0ff", INK), circ(cx - 66, cy, 3.4, "#e06a8a", INK));
	put("</g>");
	// The monastery, round its garden
	const [mx, my] = MON; put(rect(mx, my, 60, 54, 0, "#9cc07a", 'stroke="#6b5a48" stroke-width="3"'), circ(mx, my, 5, "#4aa6dc", INK), wide([[mx - 22, my], [mx - 6, my]], 4, "#d6c7a6"), wide([[mx + 6, my], [mx + 22, my]], 4, "#d6c7a6"), wide([[mx, my - 18], [mx, my - 6]], 4, "#d6c7a6"), wide([[mx, my + 6], [mx, my + 18]], 4, "#d6c7a6"));
	for (const h of [[mx, my - 27, 72, 13, 0], [mx, my + 27, 72, 13, 0], [mx - 31, my, 42, 12, 90], [mx + 31, my, 42, 12, 90]]) put(house(...h, "#8a6a4a"));
	// Vineyards on the sunny bank, and the berry bushes
	const vines = (x, y, w, h, r) => { put(rect(x, y, w, h, r, "#b99a6a", 'stroke="#6b5a48" stroke-width="2"')); for (let i = 0; i < h / 7 - 1; i++) put(at(x, y, r, `<path d="M${(-w / 2 + 4) * S} ${(-h / 2 + 6 + i * 7) * S}H${(w / 2 - 4) * S}" stroke="#4f8a3a" stroke-width="${3.4 * S}" stroke-dasharray="9 4"/><path d="M${(-w / 2 + 6) * S} ${(-h / 2 + 6 + i * 7) * S}H${(w / 2 - 4) * S}" stroke="#6a3a8a" stroke-width="4" stroke-dasharray="4 13"/>`)); };
	vines(528, 374, 62, 44, -6); vines(606, 366, 64, 42, -6); vines(532, 438, 70, 38, 2); vines(616, 432, 66, 40, -6);
	put(house(472, 424, 26, 14, 20, "#9a5a3c"));
	for (let i = 0; i < 34; i++) { const a = rnd() * 6.283, k = Math.sqrt(rnd()) * 38, x = 742 + Math.cos(a) * k * 1.2, y = 352 + Math.sin(a) * k * 0.8; put(circ(x, y, 4.4, "#3f7a44", 'stroke="#2c5530" stroke-width="1.5"'), circ(x - 1.4, y, 1.1, "#c02a50"), circ(x + 1.4, y + 1, 1.1, "#c02a50"), circ(x, y - 1.6, 1.1, "#5a3a9a")); }
	// The square in front of the church, with the well; little round cars
	put(circ(452, 180, 22, "#d6c7a6", 'stroke="#6b5a48" stroke-width="3"'), circ(452, 180, 5, "#c9c2b0", INK), circ(452, 180, 3, "#2f6f9c", INK), BUG(446, 166, 10, WHITE), BUG(460, 195, 160, WHITE), BUG(126, 58, 4, "#e8c34a"), BUG(437, 186, 80, "#7fb0d8"));
	// Houses along the lanes
	KEEP = (x, y) => near(RIVER, x, y) > 30 && !(Math.abs(x - cx) < 120 && y > cy - 82 && y < cy + 112) && !(Math.abs(x - mx) < 42 && Math.abs(y - my) < 40) && Math.hypot(x - 452, y - 180) > 24 && x > 170 && y > 22 && !(x < 262 && y < 150) && HILLS.every(([a, b, r]) => Math.hypot(x - a, y - b) > r * 0.96);
	const inn = by(0, 0.86, 1, 34, 18, "#a8503a", "The Beetle Inn"), sick = by(0, 0.93, -1, 32, 16, "#e0d8c8", "House of the sick"), mill = by(1, 0.93, 1, 20, 15, "#7a5a3c", "Mill"), smith = by(3, 0.5, -1, 22, 14, "#6a6f78", "Garage"), bake = by(1, 0.3, -1, 20, 14, "#c07a3c", "Bakery");
	const COL = ["#a8503a", "#b5633f", "#8f4a34", "#7a5a3c", "#9a6a3c"];
	houses(0, 0.78, 0.97, 0.03, () => [13 + rnd() * 5, 10 + rnd() * 3], COL, 0.7); for (const i of [1, 2, 3, 4, 5]) houses(i, 0.06, 0.94, 0.1, () => [12 + rnd() * 5, 10 + rnd() * 3], COL, 0.6);
	check("beetleham"); for (const b of [...B].sort((p, q) => p.y - q.y)) { roof(b); put(at(b.x, b.y, b.r, R(2, 2, "#8d8a82", DARK, b.w * 0.25, -b.h * 0.2))); }
	put(circ(mill.x + 13, mill.y + 4, 6.5, "#8a5a30", INK), ...[0, 45, 90, 135].map(r => at(mill.x + 13, mill.y + 4, r, `<path d="M${-6 * S} 0H${6 * S}" stroke="#2b2116" stroke-width="2"/>`)));
	// Lookouts that pretend to be something else
	put(circ(160, 152, 7, "#e0c05a", INK), circ(160, 152, 4, "#c9a53c", INK), circ(822, 262, 6, "#e0c05a", INK), circ(822, 262, 3.4, "#c9a53c", INK));
	// Flowers, pines and rocks
	const free = (x, y, m) => near(RIVER, x, y) > 26 + m && ROADS.every(([l, h]) => near(l, x, y) > h + m) && !B.some(b => within(b, x, y, m)) && !(Math.abs(x - cx) < 116 + m && y > cy - 80 - m && y < cy + 110) && !(Math.abs(x - mx) < 38 + m && Math.abs(y - my) < 36 + m) && Math.hypot(x - 452, y - 180) > 22 + m && !(x > 490 - m && x < 652 + m && y > 340 - m && y < 462 + m) && Math.hypot(x - 742, (y - 352) * 1.3) > 48 + m && Math.hypot(x - 472, y - 424) > 16 + m && Math.hypot(x - 160, y - 152) > 9 + m && Math.hypot(x - 822, y - 262) > 9 + m && y < 520;
	for (let i = 0; i < 700; i++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 1.5) && HILLS.every(([a, b, r]) => Math.hypot(x - a, y - b) > r)) put(circ(x, y, 1, ["#fff", "#f2d86a", "#f0a0c0", "#b4a0f0"][i % 4])); }
	const T = []; for (let i = 0; i < 5200; i++) { const x = rnd() * WM, y = rnd() * HM, town = x > 180 && x < 760 && y > 40 && y < 340; if (town && rnd() > 0.12) continue; if (free(x, y, 5) && HILLS.every(([a, b, r]) => Math.hypot(x - a, y - b) > r * 0.8) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > 10)) T.push([x, y, 4.6 + rnd() * 3]); }
	for (const t of T.sort((a, b) => a[1] - b[1])) { const high = HILLS.some(([a, b, r]) => Math.hypot(t[0] - a, t[1] - b) < r * 1.05); put(high ? snowtree(...t) : tree(...t, ["#3f6b4a", "#4a7850", "#356043", "#5a8a50"])); }
	for (let i = 0; i < 900; i++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 8) && HILLS.some(([a, b, r]) => Math.hypot(x - a, y - b) < r * 0.95) && rnd() > 0.55) put(rock(x, y, 4 + rnd() * 7, ["#8d9096", "#a3a7ad", "#e3e8ee", "#797d84"][i % 4])); }
	count(498, 96, 8, "friend"); count(474, 164, 5, "friend"); count(806, 104, 6, "friend"); count(336, 180, 12, "friend"); count(sick.x + 4, sick.y - 15, 6, "friend"); count(498, 440, 3, "friend"); count(826, 378, 8, "medium"); count(760, 428, 6, "medium");
	frame();
	label(cx + 8, cy + 58, "The Church", "war room underneath", 34); label(mx, my + 52, "Monastery", "guest rooms", 21); label(446, 214, "The square", "", 18); label(676, 262, "Baptism steps", "", 19); label(560, 404, "Vineyards", "", 23); label(744, 318, "Berry bushes", "", 18); label(812, 408, "Wolf woods", "", 23); label(866, 150, "waterfall", "", 18, "end"); 
	label(inn.x, inn.y + 2, "Inn", "", 17); label(sick.x, sick.y + 2, "House of the sick", "", 17); label(mill.x - 2, mill.y + 18, "Mill", "", 17); label(smith.x, smith.y - 10, "Garage", "the blessed car", 17); label(bake.x, bake.y + 2, "Bakery", "", 17);
	label(160, 174, "lookout", "", 16); label(822, 284, "lookout", "", 16);
	way(206, 22, "↑ over the pass, to the elves", "start"); label(136, 82, "hairpins down", "", 17);
	panel("Beetleham", [[dash("#6b5a48", 22) + dash("#cdbb98", 18), "Mountain road, with hairpins"], [dash("#6b5a48", 15) + dash("#d6c7a6", 11), "Lane, on foot"], [dash("#2f6f9c", 28) + dash("#4aa6dc", 20), "The grand river"], [`<g transform="translate(28 0)"><ellipse rx="20" ry="13" fill="${WHITE}" ${DARK}/><ellipse rx="10" ry="8" fill="#cfe2f2" ${DARK}/></g>`, "The paladins' little round cars"], [`<circle cx="28" r="13" fill="#e0c05a" ${INK}/>`, "Haystack: a paladin sits in it"]], "Who you meet", [["friend", "Paladins and villagers"], ["medium", "Wolves: medium"]], "beetleham_map.svg");
	console.log("beetleham", W, H);
}
