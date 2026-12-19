// Draws docs/knights_hq_map.svg (460 x 460 m, north is up; GDD 48.18).
// x and y are the world x + 880 and z + 4880.   node tools/draw_knights_hq_map.js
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


const DARK = 'stroke="#1f2430" stroke-width="2"', BLUE = "#3f63a8", STONE = "#b4b7c0";
const TOWER = (x, y, r, col = BLUE) => circ(x + r * 0.2, y + r * 0.3, r, "#141a20", 'opacity="0.4"') + circ(x, y, r, STONE, DARK) + circ(x, y, r * 0.8, col, DARK) + Array.from({ length: 10 }, (_, i) => at(x, y, i * 36, `<path d="M0 0V${-r * 0.8 * S}" stroke="#23376a" stroke-width="1.6"/>`)).join("") + circ(x, y, r * 0.16, "#f2c14e", DARK);
const CAR = (x, y, r, col, lance = 0) => at(x, y, r, (lance ? `<path d="M${2 * S} ${2.4 * S}H${9 * S}" stroke="#f4ead0" stroke-width="5"/><path d="M${2 * S} ${2.4 * S}H${9 * S}" stroke="#b3262e" stroke-width="5" stroke-dasharray="7 7"/>` : "") + R(9, 4.6, col) + R(3.4, 3.8, "#cfe2f2", DARK, 0.6));
const TENT = (x, y, r, col) => at(x, y, r, `<path d="M${-6 * S} ${-4 * S}H${6 * S}V${4 * S}H${-6 * S}Z" fill="${col}" ${INK}/><path d="M${-6 * S} 0H${6 * S}" stroke="#2b2116" stroke-width="3"/><path d="M${6 * S} ${-4 * S}L${3 * S} 0L${6 * S} ${4 * S}" fill="#2b2116"/>`);
const FLAG = (x, y) => circ(x, y, 1.2, "#2b2116") + `<path d="M${X(x)} ${Y(y)}v-26l22 6l-22 7" fill="${BLUE}" stroke="#1f2430" stroke-width="2"/>`;

// ============================================ The Knights HQ ============================================
{
	start(2.7, 460, 460, 41);
	const ROAD = smooth([[480, 276], [418, 286], [386, 330], [392, 382], [340, 420], [282, 406], [246, 366], [232, 318], [232, 262]]);
	const SPURS = [[[282, 406], [248, 398], [212, 394]], [[334, 420], [328, 404]], [[392, 382], [414, 392]]].map(smooth);
	const PATHS = [[[418, 286], [388, 258], [374, 190], [370, 120], [384, 60]], [[108, 200], [84, 204], [58, 214]], [[84, 204], [66, 176], [62, 152]], [[58, 214], [44, 262], [62, 318], [86, 362]], [[232, 262], [232, 160]]].map(smooth);
	const COURSE = smooth([[388, 258], [424, 240], [436, 200], [408, 172], [434, 138], [412, 104], [434, 70], [384, 60]]);
	const WALL = [[140, 118], [232, 78], [330, 104], [352, 196], [318, 288], [258, 310], [206, 310], [146, 284], [112, 200]];
	const FIELD = [130, 394, 168, 58];
	ROADS = [[ROAD, 5], ...SPURS.map(p => [p, 4]), ...PATHS.map(p => [p, 2.4]), [COURSE, 3]];
	ground("#6d8560", ["#7b9468", "#5f7856", "#8a9a74", "#667f5c"]);
	// The mountain behind the castle
	for (const [x, y, r, c] of [[230, 2, 78, "#878b90"], [130, 14, 62, "#7d8187"], [330, 6, 50, "#7d8187"], [40, 20, 50, "#74797f"], [224, -6, 54, "#b9bec6"], [226, -10, 34, "#f2f5f9"], [124, 0, 36, "#dfe4ea"], [328, -6, 26, "#dfe4ea"]]) put(blob(x, y, r, c, 0.14));
	for (const [x, y, r] of [[232, 200, 138], [130, 394, 96], [424, 396, 34], [60, 110, 46], [52, 214, 30], [326, 392, 32]]) put(blob(x, y, r, "#8fa474", 0.08, 'opacity="0.8"'));
	row([ROAD, ...SPURS], 10, "#4f4a44", "#b6aa94"); row(PATHS, 4.8, "#5f4a33", "#cbb083");
	// The obstacle course
	put(wide(COURSE, 7.6, "#5f4a33"), wide(COURSE, 6, "#e0c07a"));
	const on = t => { const i = Math.floor(t * (COURSE.length - 2)), [a, b] = [COURSE[i], COURSE[i + 1]]; return [a[0], a[1], deg(Math.atan2(b[1] - a[1], b[0] - a[0]))]; };
	[0.12, 0.2, 0.28, 0.42, 0.5, 0.64, 0.72, 0.88].forEach((t, i) => { const [x, y, r] = on(t); put(at(x, y, r, [R(3, 10, "#8a5a30"), R(2.4, 10, "#6d7078"), Array.from({ length: 4 }, (_, k) => R(1.2, 9, "#8a5a30", DARK, k * 2.6 - 4)).join(""), `<ellipse rx="${6 * S}" ry="${4 * S}" fill="#5a3f28" ${INK}/>`][i % 4])); });
	// The castle: yard, wall, buildings
	put(`<path d="${shape(WALL.map(([x, y]) => [x + 4, y + 6]))}" fill="#141a20" opacity="0.35"/>`, `<path d="${shape(WALL)}" fill="#a9a59b" stroke="#2b2116" stroke-width="3"/>`);
	for (let i = 0; i < 420; i++) { const x = 112 + rnd() * 240, y = 78 + rnd() * 232; if (inside(WALL, x, y)) put(rect(x, y, 3 + rnd() * 2, 2.4, rnd() * 20 - 10, ["#b8b4a9", "#9b978d", "#8fa07c"][i % 3], 'opacity="0.6"')); }
	put(wide(smooth([[232, 318], [232, 240]]), 11, "#cdbf9f"), circ(232, 212, 36, "#cdbf9f", INK), circ(232, 212, 29, BLUE, INK), circ(232, 212, 25, "#d9cda9", INK), at(232, 212, 0, `<path d="M0 ${-20 * S}V${14 * S}M${-11 * S} ${8 * S}H${11 * S}" stroke="${BLUE}" stroke-width="${4 * S}"/><circle cy="${18 * S}" r="${3 * S}" fill="#f2c14e" ${DARK}/>`));
	const ring = [...WALL, WALL[0]];
	for (const [w, c] of [[8.4, "#2b2f38"], [7, STONE]]) put(`<path d="${shape(WALL)}" fill="none" stroke="${c}" stroke-width="${w * S}" stroke-linejoin="round"/>`);
	put(`<path d="${shape(WALL)}" fill="none" stroke="#8d919c" stroke-width="${7 * S}" stroke-dasharray="7 9" opacity="0.6"/>`, `<path d="${shape(WALL)}" fill="none" stroke="#c9ccd4" stroke-width="${3.4 * S}"/>`);
	put(rect(232, 310, 14, 10, 0, "#8a5a30"), rect(109, 200, 10, 9, 0, "#8a5a30"));
	put(...WALL.filter(p => p[1] !== 310 && p[0] !== 112).map(([x, y]) => TOWER(x, y, 11)), TOWER(217, 310, 10), TOWER(247, 310, 10), TOWER(116, 184, 7), TOWER(116, 217, 7));
	const HOUSES = [[232, 132, 98, 40, 0, "#4a6fb4"], [326, 153, 46, 20, 76, "#5a78a8"], [141, 160, 54, 20, 109, "#5a78a8"], [182, 282, 44, 18, 23, "#5a78a8"], [284, 283, 44, 18, -20, "#9a6a3c"]];
	for (const h of HOUSES) put(house(...h));
	put(TOWER(184, 124, 17), TOWER(280, 124, 17), rect(232, 154, 18, 8, 0, "#cdd0d8"), FLAG(184, 122), FLAG(280, 122));
	// The sword yard
	put(circ(298, 228, 23, "#8a5a30", INK), circ(298, 228, 21, "#e3c88c", INK)); for (const [x, y] of [[286, 218], [310, 220], [298, 242]]) put(rect(x, y, 1.6, 6, 0, "#6b4526"), rect(x, y - 1, 6, 1.6, 0, "#6b4526"));
	put(TENT(170, 226, 80, "#e9d6a4"), TENT(186, 244, 60, "#8fb0e0"));
	// The jousting field, for cars
	const [fx, fy, fw, fh] = FIELD; put(`<rect x="${X(fx - fw / 2)}" y="${Y(fy - fh / 2)}" width="${fw * S}" height="${fh * S}" rx="${26 * S}" fill="#d8b878" stroke="#5f4a33" stroke-width="6"/>`, line([[fx - 58, fy], [fx + 58, fy]], 2.4, "#2b2116"), line([[fx - 58, fy], [fx + 58, fy]], 1.6, "#f4ead0", 'stroke-dasharray="14 14"'), CAR(76, 384, 0, "#3f63a8", 1), CAR(184, 405, 180, "#b3262e", 1));
	for (let i = 0; i < 3; i++) put(rect(130, 360 - i * 3.6, 84, 3, 0, ["#8a5a30", "#a9773f", "#c08a4c"][i])); for (let i = 0; i < 7; i++) put(FLAG(92 + i * 12.6, 350));
	// The car garage
	put(rect(326, 412, 40, 14, 0, "#b6aa94", 'stroke="#4f4a44" stroke-width="2"'), house(326, 390, 48, 24, 0, "#5f6a78")); for (const x of [312, 326, 340]) put(rect(x, 403, 9, 3, 0, "#2b2f38")); put(CAR(316, 412, 90, "#b3262e"), CAR(335, 412, 90, "#e9e2d0"));
	// The muster field
	for (const [x, y, r, c] of [[412, 408, 20, "#e9d6a4"], [432, 414, -14, "#8fb0e0"], [436, 392, 70, "#e9d6a4"], [418, 426, 0, "#8fb0e0"], [440, 374, 90, "#8fb0e0"]]) put(TENT(x, y, r, c)); put(fire(424, 396));
	// The shooting range: five lanes, shooting at the mountain
	put(rect(62, 108, 52, 84, 0, "#b9a878"), house(62, 150, 54, 9, 0, "#8a5a30")); for (let i = 0; i < 5; i++) { const x = 42 + i * 10; put(i ? line([[x - 5, 144], [x - 5, 68]], 0.5, "#6b4526") : "", circ(x, 72 + (i % 2) * 14, 3.8, "#f4ead0", INK), circ(x, 72 + (i % 2) * 14, 2.4, "#b3262e"), circ(x, 72 + (i % 2) * 14, 1, "#f4ead0")); }
	// The Rose Lookout, over the cliffs and the ocean
	put(circ(48, 214, 17, "#c9ccd4", INK), circ(48, 214, 13, "#dcdde2", INK), rect(42, 214, 3, 9, 0, "#8a5a30")); for (let i = 0; i < 16; i++) { const a = -2.2 + i * 0.295; put(circ(48 + Math.cos(a) * 20, 214 + Math.sin(a) * 20, 3.2, "#3f7a44"), circ(48 + Math.cos(a) * 20, 214 + Math.sin(a) * 20, 1.7, i % 3 ? "#d8304a" : "#f4a0b8")); }
	// Pines and rocks
	const free = (x, y, m = 4) => !(x > 372 && x < 446 && y < 56) && !inside(WALL, x, y) && near(ring, x, y) > 12 + m && ROADS.every(([l, h]) => near(l, x, y) > h + m) && !(Math.abs(x - fx) < 88 + m && y > 338 - m && y < 424 + m) && !(Math.abs(x - 62) < 30 + m && y > 62 && y < 160) && Math.hypot(x - 48, y - 214) > 25 + m && Math.hypot(x - 424, y - 396) > 30 + m && !(Math.abs(x - 326) < 28 + m && y > 372 && y < 424);
	const T = []; for (let i = 0; i < 1100; i++) { const x = rnd() * WM, y = 50 + rnd() * 410; if (free(x, y, 4) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > 6)) T.push([x, y, 3.4 + rnd() * 2.6]); }
	for (const t of T.sort((a, b) => a[1] - b[1])) put(t[1] < 105 ? snowtree(...t) : tree(...t, ["#3f6b4a", "#4a7850", "#356043"]));
	rim(150, 16, ["#8d9096", "#797d84", "#9a9da2"], (x, y) => free(x, y, 7), [5, 6]); for (let i = 0; i < 70; i++) { const x = rnd() * WM, y = rnd() * 55; if (free(x, y, 6)) put(rock(x, y, 4 + rnd() * 6, ["#8d9096", "#a3a7ad", "#e3e8ee"][i % 3])); }
	count(250, 184, 6, "friend"); count(272, 150, 8, "friend"); count(318, 244, 5, "friend"); count(262, 322, 2, "friend"); count(342, 136, 2, "friend"); count(92, 132, 4, "friend"); count(206, 366, 5, "friend"); count(358, 398, 3, "friend"); count(446, 222, 3, "friend"); count(68, 232, 1, "friend");
	frame();
	label(232, 108, "The Great Hall", "", 27); label(232, 252, "The Yard", "", 24); label(298, 262, "Sword yard", "EnergyKnight", 20); label(328, 180, "Armoury", "", 19); label(148, 160, "Your room", "Ghoulie waits here", 19); label(180, 286, "Gym", "", 19); label(286, 288, "Stables", "", 19);
	label(130, 432, "The jousting field", "knight cars: Lance", 25); label(326, 370, "The garage", "Rollo", 22); label(416, 440, "The army's tents", "", 20); label(62, 52, "Shooting range", "Bossman Steve", 21); label(50, 250, "The Rose Lookout", "for dates", 19); label(416, 158, "Obstacle course", "", 20); label(232, 338, "gate", "", 17);
	way(446, 268, "the City →", "end"); way(446, 34, "↑ open field, mobs", "end");
	panel("Knights HQ", [[dash("#4f4a44", 28) + dash("#b6aa94", 23), "Road, up to the yard"], [dash("#5f4a33", 14) + dash("#cbb083", 10), "Path, on foot"], [dash("#5f4a33", 20) + dash("#e0c07a", 15), "Obstacle course"], [`<g transform="translate(28 4) scale(0.75)"><rect x="-26" y="-12" width="48" height="24" rx="4" fill="#3f63a8" ${INK}/><path d="M22 8h26" stroke="#b3262e" stroke-width="6"/></g>`, "Knight car with a lance"]], "Safe: no fights", [["friend", "Knights (how many)"]], "knights_hq_map.svg");
	console.log("knights hq", W, H);
}
