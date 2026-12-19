// Draws docs/templar_hq_map.svg (600 x 480 m, north is up; GDD 48.21).
// x and y are the world x - 3060 and z + 6230.   node tools/draw_templar_hq_map.js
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


const BLUE = "#26458f", GOLD = "#d9a83a", WHITE = "#eeebe2", DARK = 'stroke="#2b2f38" stroke-width="2"';
const CAR = (x, y, r, col = "#2f5fc0", burnt = false) => at(x, y, r, R(9, 4.6, burnt ? "#3f3a38" : col) + R(3.4, 3.8, burnt ? "#1f1c1b" : "#cfe2f2", DARK, 0.6) + (burnt ? "" : R(1.2, 4.8, GOLD, "", -4)));
const TENT = (x, y, r, col) => at(x, y, r, `<path d="M${-7 * S} ${-5 * S}H${7 * S}V${5 * S}H${-7 * S}Z" fill="${col}" ${INK}/><path d="M${-7 * S} 0H${7 * S}" stroke="#2b2116" stroke-width="3"/><path d="M${7 * S} ${-5 * S}L${3.5 * S} 0L${7 * S} ${5 * S}" fill="#2b2116"/>`);
const CRATER = (x, y, r) => blob(x, y, r * 1.25, "#8f7a52", 0.14) + blob(x, y, r, "#5f4f38", 0.12) + blob(x + 1, y + 1, r * 0.6, "#3d3226", 0.12);
const TOWER = (x, y, r, broken = false) => circ(x + r * 0.2, y + r * 0.3, r, "#141a20", 'opacity="0.4"') + circ(x, y, r, WHITE, DARK) + (broken ? blob(x, y, r * 0.78, "#4b4640", 0.2, DARK) + rock(x + r * 0.3, y, r * 0.35, "#cfcabd") + rock(x - r * 0.35, y + r * 0.2, r * 0.3, "#b9b3a6") : circ(x, y, r * 0.8, BLUE, DARK) + circ(x, y, r * 0.22, GOLD, DARK));

// ============================================ The Templar HQ ============================================
{
	start(2, 600, 480, 63);
	const ROAD = smooth([[380, 500], [384, 452], [402, 410], [394, 360], [400, 318], [400, 262]]), UP = smooth([[386, 446], [300, 452], [222, 440], [176, 412], [148, 372]]), RING = Array.from({ length: 41 }, (_, i) => [400 + Math.cos(i * 0.15708) * 66, 168 + Math.sin(i * 0.15708) * 66]);
	const INNER = [[[358, 119], [334, 106]], [[454, 130], [474, 120]], [[446, 215], [462, 226]], [[342, 200], [320, 212]]].map(smooth);
	const FULL = [[270, 60], [400, 30], [520, 70], [556, 180], [520, 290], [400, 318], [290, 280], [250, 170]];
	const WALLS = [[[262, 202], [250, 170], [270, 60], [400, 30], [428, 39]], [[456, 49], [520, 70], [556, 180], [541, 226]], [[527, 269], [520, 290], [420, 314]], [[380, 311], [290, 280], [281, 255]]];
	ROADS = [[ROAD, 5], [UP, 4], [RING, 5]];
	ground("#c8b47c", ["#d3c08a", "#b7a46c", "#bfae78", "#d9c48c"]);
	for (let i = 0; i < 40; i++) put(blob(rnd() * WM, rnd() * 200, 16 + rnd() * 24, "#9fa566", 0.2, 'opacity="0.4"')); for (let i = 0; i < 30; i++) put(blob(rnd() * WM, 360 + rnd() * 120, 18 + rnd() * 26, "#e3c88c", 0.2, 'opacity="0.5"'));
	// The hill, across from the fortress
	const hx = 126, hy = 320; put(blob(hx + 5, hy + 8, 112, "#6b5a3a", 0.05, 'opacity="0.35"')); for (const [r, c] of [[110, "#b3a268"], [88, "#a8a562"], [66, "#a3ad66"], [44, "#b2bd76"]]) put(blob(hx, hy, r, c, 0.05, 'stroke="#7d6f42" stroke-width="3"'));
	// The dry ditch round the wall
	const ditch = FULL.map(([x, y]) => [403 + (x - 403) * 1.13, 174 + (y - 174) * 1.14]); put(`<path d="${shape(ditch)}" fill="none" stroke="#6b5a3a" stroke-width="${17 * S}" stroke-linejoin="round"/>`, `<path d="${shape(ditch)}" fill="none" stroke="#94804f" stroke-width="${12 * S}" stroke-linejoin="round"/>`);
	row([ROAD], 11, "#4f4a44", "#8a847a"); row([UP], 7, "#6b5a3a", "#d8c596"); put(line(ROAD, 0.8, "#e9e2d0", 'stroke-dasharray="14 14"'));
	// The yard
	put(`<path d="${shape(FULL)}" fill="#c9c3b4"/>`); for (let i = 0; i < 420; i++) { const x = 250 + rnd() * 306, y = 30 + rnd() * 288; if (inside(FULL, x, y)) put(rect(x, y, 5, 3.4, rnd() * 10 - 5, ["#d6d1c4", "#b9b3a4", "#a9a291"][i % 3], 'opacity="0.6"')); }
	put(wide(RING, 11, "#4f4a44"), wide(RING, 9, "#8a847a"), wide([[400, 320], [400, 236]], 11, "#4f4a44"), wide([[400, 330], [400, 232]], 9, "#8a847a")); row(INNER, 6, "#4f4a44", "#8a847a");
	// What's left of the wall
	for (const w of WALLS) { const d = "M" + w.map(([x, y]) => X(x) + " " + Y(y)).join("L"); put(`<path d="${d}" fill="none" stroke="#2b2f38" stroke-width="${12 * S}" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${WHITE}" stroke-width="${10 * S}" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="#c4beae" stroke-width="${10 * S}" stroke-dasharray="8 10" opacity="0.5"/><path d="${d}" fill="none" stroke="#faf8f2" stroke-width="${5 * S}" stroke-linejoin="round"/>`); }
	const rubble = (x, y, n, r) => { for (let i = 0; i < n; i++) { const a = rnd() * 6.283, k = Math.sqrt(rnd()) * r; put(rock(x + Math.cos(a) * k, y + Math.sin(a) * k, 2.4 + rnd() * 5, ["#eeebe2", "#d6d1c4", "#a9a291", "#7d776a"][i % 4])); } };
	rubble(262, 232, 46, 28); rubble(440, 42, 16, 14); rubble(540, 250, 30, 22);
	for (const [x, y, b] of [[270, 60], [400, 30, 1], [520, 70], [556, 180, 1], [520, 290], [290, 280, 1], [250, 170, 1]]) put(TOWER(x, y, 14, b)); put(TOWER(419, 315, 11), TOWER(381, 312, 11, 1), rect(404, 322, 12, 4, 24, "#8a5a30"), rect(394, 330, 10, 4, -50, "#8a5a30"));
	// The Round Temple, half its dome gone
	put(circ(405, 174, 48, "#141a20", 'opacity="0.35"'), circ(400, 168, 48, WHITE, INK), circ(400, 168, 40, BLUE, INK), ...Array.from({ length: 16 }, (_, i) => at(400, 168, i * 22.5, `<path d="M0 0V${-40 * S}" stroke="${GOLD}" stroke-width="2.4"/>`)), circ(400, 168, 22, "none", `stroke="${GOLD}" stroke-width="3"`));
	put(`<path d="M${[[400, 166], [416, 136], [432, 132], [446, 148], [450, 166], [442, 186], [426, 198], [418, 184], [408, 180]].map(([x, y]) => X(x) + " " + Y(y)).join("L")}Z" fill="#37322d" ${INK}/>`, circ(424, 164, 9, "#8f8a7e", INK), rect(424, 164, 5, 7, 0, GOLD)); rubble(440, 190, 12, 12); for (let i = 0; i < 12; i++) put(circ(400 + Math.cos(i * 0.5236) * 44, 168 + Math.sin(i * 0.5236) * 44, 2.2, "#fff", DARK));
	// The buildings in the yard
	put(house(318, 92, 62, 22, -14, BLUE), blob(336, 88, 11, "#37322d", 0.2), house(492, 106, 54, 28, 18, "#5f6a78"), blob(504, 104, 12, "#37322d", 0.22), house(306, 226, 34, 20, 72, "#8f8a7e"), house(344, 264, 38, 18, 18, BLUE));
	for (const [x, y, r] of [[476, 132, 20], [492, 137, 24], [508, 142, 10]]) put(CAR(x, y, r, "#2f5fc0", x === 508));
	// The perfect parking: every car exactly between its lines, except one
	put(rect(484, 232, 62, 44, 0, "#5f5a55", INK)); for (let i = 0; i < 8; i++) for (const y of [219, 245]) put(rect(457 + i * 7.8, y, 0.7, 13, 0, "#fff", "")); for (let i = 0; i < 7; i++) for (const y of [219, 245]) { if (i === 4 && y === 245) put(CAR(461 + i * 7.8, 240, 52, "#c0392b")); else if ((i + y) % 5) put(CAR(461 + i * 7.8, y, y > 230 ? 90 : -90, "#2f5fc0", (i * 3 + y) % 7 === 0)); }
	// The radio mast
	put(...[17, 12, 7].map(r => circ(364, 62, r, "none", 'stroke="#c0392b" stroke-width="3" stroke-dasharray="10 7"')), at(364, 62, 45, R(9, 9, "#c9ccd4") + `<path d="M${-4.5 * S} ${-4.5 * S}L${4.5 * S} ${4.5 * S}M${4.5 * S} ${-4.5 * S}L${-4.5 * S} ${4.5 * S}" stroke="#c0392b" stroke-width="3"/>`));
	// No man's land: craters, wrecks, and what the Automans left behind
	for (const [x, y, r] of [[226, 262, 9], [196, 206, 7], [252, 322, 10], [318, 336, 8], [342, 378, 7], [236, 372, 6], [296, 392, 9], [448, 358, 9], [520, 344, 7], [578, 290, 10], [470, 420, 7], [160, 190, 6], [356, 232, 7], [448, 282, 6], [330, 160, 7], [286, 140, 6], [572, 90, 7], [470, 74, 6]]) put(CRATER(x, y, r));
	for (const [x, y, r, b] of [[270, 296, 30, 1], [214, 326, -20, 1], [346, 346, 80, 1], [430, 384, 10, 1], [506, 380, -40, 1], [322, 420, 12, 1], [562, 330, 60, 1], [268, 254, 100, 1]]) put(CAR(x, y, r, "", b), circ(x + 4, y - 5, 4, "#3a3432", 'opacity="0.4"'));
	const barricade = (x, y, r) => put(at(x, y, r, R(20, 2.4, "#6b4526") + [-7, 0, 7].map(d => `<path d="M${(d - 3) * S} ${-4 * S}L${(d + 3) * S} ${4 * S}M${(d + 3) * S} ${-4 * S}L${(d - 3) * S} ${4 * S}" stroke="#8a5a30" stroke-width="4"/>`).join(""))); for (const q of [[238, 296, 60], [252, 350, 40], [302, 362, 14], [356, 396, -10], [440, 400, 14], [214, 244, 76]]) barricade(...q);
	// The Templars' camp, burnt down by the Automans
	put(blob(120, 110, 66, "#8f7f58", 0.1, 'opacity="0.8"'), blob(120, 110, 44, "#5f5340", 0.14, 'opacity="0.7"')); for (const [x, y, r, c] of [[92, 84, 20, "#4b4640"], [122, 72, -8, "#26458f"], [152, 92, 50, "#4b4640"], [84, 122, -30, "#4b4640"], [156, 130, 10, "#26458f"], [118, 146, 76, "#4b4640"]]) put(TENT(x, y, r, c), blob(x + 2, y, 3.4, "#17151c", 0.25)); put(fire(120, 108), CAR(70, 100, 60, "", 1), CAR(176, 112, 100, "", 1), CAR(136, 112, -20, "", 1));
	// Your army on the hill
	for (const [x, y, r, c] of [[98, 292, 20, "#3f63a8"], [122, 282, -10, "#e9d6a4"], [84, 322, 70, "#e9d6a4"], [96, 350, -30, "#3f63a8"], [146, 296, 30, "#3f63a8"], [122, 360, 10, "#e9d6a4"]]) put(TENT(x, y, r, c)); put(fire(118, 322), circ(150, 330, 1.6, "#2b2116"), `<path d="M${X(150)} ${Y(330)}v-46l40 11l-40 12" fill="#3f63a8" stroke="#1f2430" stroke-width="2"/>`);
	for (const [x, y] of [[182, 296], [190, 322], [184, 348]]) put(at(x, y, -24, R(11, 7, "#8a5a30") + R(12, 1.6, "#5f3f22", DARK, 4) + `<circle cx="${10 * S}" r="5" fill="#5f5952" ${DARK}/>`));
	// The drain, and the way the Automans come back
	put(circ(226, 128, 5, "#17151c", INK), `<circle cx="${X(226)}" cy="${Y(128)}" r="17" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/>`, line([[226, 128], [262, 140], [296, 190], [302, 214]], 2, "#39d0ff", 'stroke-dasharray="9 9"').replace('stroke-linecap="round" ', ""));
	const BACK = [[604, 226], [580, 244], [548, 250], [516, 248]]; put(line(BACK, 3, "#9c2436", 'stroke-dasharray="16 10"').replace('stroke-linecap="round" ', ""), at(518, 248, 180, `<path d="M0 -14L22 0L0 14Z" fill="#9c2436" ${INK}/>`));
	// Edges
	const free = (x, y, m) => near(ROAD, x, y) > 12 + m && near(UP, x, y) > 8 + m && !inside(ditch, x, y) && near([...ditch, ditch[0]], x, y) > 10 + m && Math.hypot(x - hx, y - hy) > 112 + m && Math.hypot(x - 120, y - 110) > 62 && !(x > 575 && y > 205 && y < 310);
	rim(230, 24, ["#a9916a", "#8f7a56", "#bba47a"], (x, y) => free(x, y, 8), [6, 8]); for (let i = 0; i < 90; i++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 8)) put(circ(x, y, 1.6 + rnd() * 2, ["#8f9a54", "#a3a85e"][i % 2]), circ(x + 2, y + 1, 1.4, "#7a8448")); }
	count(150, 260, 40, "friend"); count(244, 212, 10, "medium"); count(424, 296, 8, "medium"); count(362, 222, 12, "medium"); count(294, 108, 8, "medium"); count(522, 214, 6, "medium"); count(528, 120, 6, "medium"); count(380, 148, 8, "hard"); count(424, 148, 1, "hard");
	frame();
	label(124, 400, "The Hill", "your army starts here", 30); label(398, 190, "The Round Temple", "the Grand Master", 24); label(318, 84, "Barracks", "", 19); label(492, 92, "Tuning hall", "", 19); label(484, 272, "The perfect parking", "", 19); label(346, 264, "Fines office", "", 18); label(306, 240, "Jail", "", 18); label(392, 60, "Templar Radio", "", 18, "start"); label(120, 46, "The burnt camp", "", 22); count(98, 108, 6, "medium"); label(222, 196, "The big hole", "", 22, "end"); label(436, 338, "broken gate", "", 18, "start"); label(212, 106, "old drain", "", 18, "end"); label(590, 196, "the Automans", "come back here", 18, "end");
	way(402, 466, "↓ the Automan Desert", "start");
	panel("The Templar HQ", [[dash("#2b2f38", 26) + dash(WHITE, 21), "White wall, shot to pieces"], [dash("#4f4a44", 24) + dash("#8a847a", 19), "Road"], [`<g transform="translate(28 0)"><circle r="8" fill="#17151c"/><circle r="15" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/></g>`, "Secret way in, through the jail"], [`<g transform="translate(28 0)"><rect x="-20" y="-10" width="40" height="20" fill="#3f3a38" ${INK}/></g>`, "Wreck: cover"], [dash("#9c2436", 7, 'stroke-dasharray="16 10"'), "After you win: run!"]], "Who you meet", [["friend", "Your army"], ["medium", "Templars: medium"], ["hard", "The guard and the Grand Master"]], "templar_hq_map.svg");
	console.log("templar", W, H);
}
