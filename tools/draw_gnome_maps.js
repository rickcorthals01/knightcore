// Draws docs/gnome_forest_map.svg (1680 x 1230 m, north is up), gnome_wizard_map.svg (450 x 300 m) and gnome_forest_view.svg (GDD §48).
// x and y are the world's x - 240 and z + 1930 (the study: x + 230 and z + 1930).   node tools/draw_gnome_maps.js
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


// A mushroom from above: a home when it's big. glow: the blue ones that give light
const SHROOM = (x, y, r, glow = false) => { let s = (glow ? circ(x, y, r * 2, "#7f8cff", 'opacity="0.22"') : "") + circ(x + r * 0.2, y + r * 0.28, r, "#0c1620", 'opacity="0.45"') + circ(x, y, r, glow ? "#4a3a8c" : "#c22f2f", 'stroke="#1c1218" stroke-width="2"') + circ(x - r * 0.12, y - r * 0.14, r * 0.62, glow ? "#6a5fd0" : "#dc4a40"); const n = r > 4 ? 9 : 4; for (let i = 0; i < n; i++) { const a = i * 2.4, d = r * (0.18 + 0.64 * Math.sqrt(i / n)); s += circ(x + Math.cos(a) * d, y + Math.sin(a) * d, r * 0.11, glow ? "#d9e4ff" : "#fff4e4"); } return s; };
const GNOME = (x, y, r = 0, c = "#c22f2f") => at(x, y, r, `<path d="M${-2.4 * S} ${1.4 * S}L0 ${-4.4 * S}L${2.4 * S} ${1.4 * S}Z" fill="${c}" stroke="#1c1218" stroke-width="2" stroke-linejoin="round"/><path d="M${-2 * S} ${1.4 * S}Q0 ${4.6 * S} ${2 * S} ${1.4 * S}Z" fill="#f4f0ea" stroke="#1c1218" stroke-width="1.5"/>`);
const STAR = (x, y, k = 1) => `<path transform="translate(${X(x)} ${Y(y)}) scale(${k})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="#eaf2ff"/>`;
const GIANT = (x, y, r) => { let s = ""; for (let i = 0; i < 9; i++) { const a = i * 0.698 + rnd() * 0.3, l = r * (1.25 + rnd() * 0.35); s += `<path d="M${X(x)} ${Y(y)}Q${X(x + Math.cos(a + 0.25) * l * 0.6)} ${Y(y + Math.sin(a + 0.25) * l * 0.6)} ${X(x + Math.cos(a) * l)} ${Y(y + Math.sin(a) * l)}" stroke="#241a22" stroke-width="${r * 0.36 * S}" stroke-linecap="round"/><path d="M${X(x)} ${Y(y)}Q${X(x + Math.cos(a + 0.25) * l * 0.6)} ${Y(y + Math.sin(a + 0.25) * l * 0.6)} ${X(x + Math.cos(a) * l)} ${Y(y + Math.sin(a) * l)}" stroke="#5d4650" stroke-width="${r * 0.26 * S}" stroke-linecap="round"/>`; } s += circ(x, y, r * 0.5, "#6b505a", INK); for (let i = 0; i < 8; i++) { const a = i * 0.785 + 0.3; s += circ(x + Math.cos(a) * r * 0.62, y + Math.sin(a) * r * 0.62, r * 0.4, ["#2f5f63", "#35526f", "#2a6a58"][i % 3], 'opacity="0.86"'); } return s + circ(x - r * 0.2, y - r * 0.2, r * 0.45, "#4a7f86", 'opacity="0.8"'); };

// ============================================ The Gnome Forest ============================================
{
	start(1.1, 1680, 1230, 41); LEVEL.hunt = "#2f7fb5"; LEVEL.later = "#6b5f52";
	// Scrambled mud paths: they wind, split, stop and fade away
	const A = [[-20, 140], [70, 170], [130, 110], [210, 200], [170, 290], [270, 330], [350, 290], [400, 390], [330, 470], [430, 540], [540, 500], [610, 590], [720, 610], [700, 700], [820, 720]], HUB = [820, 720];
	const MAINS = [A, [[-20, 680], [80, 700], [120, 620], [210, 660], [260, 580], [330, 620], [290, 530], [330, 470]], [[1149, -20], [1130, 80], [1180, 150], [1090, 220], [1120, 310], [1040, 370], [1060, 470], [980, 560], [1010, 650], [900, 660], HUB], [[1700, 980], [1600, 960], [1560, 1040], [1510, 900], [1400, 880], [1350, 780], [1240, 800], [1180, 720], [1100, 760], [1010, 650]], [[960, 1250], [940, 1160], [1000, 1090], [910, 1030], [930, 940], [840, 880], [880, 790], HUB]].map(smooth);
	const SPURS = [[[210, 200], [300, 140], [370, 180], [440, 120]], [[430, 540], [380, 620], [470, 680], [540, 640]], [[1090, 220], [990, 180], [960, 260]], [[930, 940], [820, 980], [760, 920], [680, 960]], [[1510, 900], [1570, 820], [1500, 740], [1600, 750]], [[1180, 720], [1260, 660], [1210, 560], [1310, 520]], [[120, 620], [60, 520], [140, 440], [80, 360]], [[700, 700], [610, 740], [600, 840], [500, 870]], [[1560, 1040], [1630, 1110], [1540, 1150]], [[170, 290], [90, 290], [40, 240]], [[1000, 1090], [1100, 1080], [1160, 1150]], [[720, 610], [760, 540], [700, 460]], [[330, 620], [250, 720], [280, 800]], [[1180, 150], [1240, 90], [1330, 120]]].map(smooth);
	const PATHS = [...MAINS, ...SPURS]; ROADS = PATHS.map(p => [p, 2]);
	const mv = (p, a, b) => p.map(([x, y]) => [x + a, y + b]);
	const LAKE = mv([[925, 262], [948, 206], [1008, 176], [1078, 182], [1120, 226], [1112, 290], [1060, 338], [988, 346], [938, 318]], 308, 68), LC = [1330, 330], POND = mv([[262, 606], [300, 566], [352, 572], [372, 612], [344, 652], [290, 656]], 82, 190);
	const BROOK = [smooth([[1296, 414], [1240, 500], [1290, 590], [1200, 640], [1130, 800], [1215, 900], [1250, 1000], [1200, 1110], [1250, 1250]]), smooth([[860, 510], [780, 590], [660, 660], [540, 730], [434, 762]]), smooth([[372, 846], [340, 940], [270, 1000], [310, 1100], [250, 1250]]), smooth([[1500, -20], [1520, 80], [1430, 140], [1400, 190]])];
	// Clearings: [x, y, radius]
	const OPEN = [[540, 330, 68], [860, 500, 76], [1010, 930, 46], [1080, 890, 40], [1160, 980, 34], [1430, 1020, 64], [230, 60, 34], [1570, 640, 46], [850, 140, 36], [640, 1090, 66], [150, 1040, 74], [1250, 1160, 32], [1600, 330, 52], [60, 860, 40], [700, 300, 36], [460, 1010, 34], [1000, 60, 28], [1420, 640, 34], [820, 1130, 30], [480, 560, 24], [1640, 1180, 30]];
	const TRAILS = [[[350, 290], [420, 270], [490, 310]], [[720, 610], [790, 560], [830, 540]], [[930, 940], [970, 900], [1010, 930]], [[700, 300], [780, 230], [830, 160]], [[590, 310], [650, 290], [700, 300]], [[860, 440], [820, 330], [850, 180]], [[1400, 880], [1390, 940], [1410, 980]], [[1600, 750], [1610, 700], [1580, 670]], [[680, 960], [640, 1010], [640, 1060]], [[1160, 990], [1280, 1060], [1370, 1030]], [[640, 1120], [730, 1170], [810, 1140]], [[1310, 520], [1380, 570], [1420, 630]], [[130, 110], [180, 90], [220, 70]]].map(smooth);
	ground("#1f3a3c", ["#24474a", "#1b3240", "#2a3f58", "#1f4a40"]);
	for (let i = 0; i < 110; i++) put(blob(rnd() * WM, rnd() * HM, 40 + rnd() * 60, i % 2 ? "#3f4a9a" : "#2f7a5a", 0.25, 'opacity="0.2"'));
	for (const [x, y, r] of OPEN) put(blob(x, y, r * 1.25, "#2f6a4a", 0.16, 'opacity="0.8"'), blob(x, y, r, "#3f9450", 0.14), blob(x, y, r * 0.66, "#57b058", 0.2, 'opacity="0.8"'));
	for (const t of TRAILS) put(wide(t, 9, "#2f6a4a", 'opacity="0.55"')); put(...PATHS.map(p => wide(p, 13, "#2f6a4a", 'opacity="0.6"')));
	put(...BROOK.map(p => wide(p, 9, "#16303a")), ...BROOK.map(p => wide(p, 5.5, "#2f6fc0")));
	layer(LAKE, "#1a5f78", "#0f2630"); const IN2 = LAKE.map(([x, y]) => [LC[0] + (x - LC[0]) * 0.72, LC[1] + (y - LC[1]) * 0.72]); put(`<path d="${curve([...IN2, IN2[0]])}Z" fill="#2a86a0" opacity="0.8"/>`); for (let i = 0; i < 46; i++) { const a = rnd() * 6.283, d = Math.sqrt(rnd()) * 0.84; put(STAR(LC[0] + Math.cos(a) * d * 90, LC[1] + Math.sin(a) * d * 76, 0.5 + rnd() * 0.8)); }
	layer(POND, "#2338b8", "#0f1a40"); for (const [x, y, r] of [[372, 790, 9], [398, 822, 11], [427, 790, 8], [388, 774, 6], [430, 822, 6]]) put(at(x, y, x, `<path d="M0 0L${r * S} ${-3}A${r * S} ${r * S} 0 1 1 ${r * S} 3Z" fill="#5fc04a" stroke="#1c3a1c" stroke-width="2"/>`)); put(at(398, 820, 0, `<ellipse rx="6" ry="8" fill="#8ae05a" stroke="#1c3a1c" stroke-width="2"/><circle cx="-4" cy="-7" r="3" fill="#fff" stroke="#1c3a1c"/><circle cx="4" cy="-7" r="3" fill="#fff" stroke="#1c3a1c"/>`), GNOME(412, 802));
	const CLIFF = smooth(mv([[930, 170], [980, 140], [1050, 132], [1120, 150], [1160, 200], [1170, 270]], 308, 68)); put(wide(CLIFF, 30, "#14202a", 'opacity="0.6"')); for (let i = 0; i < CLIFF.length; i += 2) put(rock(CLIFF[i][0] + rnd() * 6, CLIFF[i][1] + rnd() * 6, 13 + rnd() * 6, ["#5a6078", "#4c5268", "#686e88"][i % 3])); put(at(1364, 228, 6, R(26, 48, "#9fd0ff", 'opacity="0.9"') + R(5, 48, "#fff", 'opacity="0.8"', -6) + R(3, 48, "#fff", 'opacity="0.8"', 5)), circ(1368, 256, 15, "#eaf6ff", 'opacity="0.6"'));
	// Mud: in patches, with gaps where grass grew over it
	for (const [k, p] of PATHS.entries()) { let gap = 0; const mud = [], n = p.length; for (let i = 0; i < n - 1; i++) { if (gap > 0) { gap--; continue; } const fade = k < MAINS.length ? 1 : 1 - i / n * 0.65; mud.push([p[i], p[i + 1], fade]); if (rnd() < (k < MAINS.length ? 0.09 : 0.2)) gap = 1 + Math.floor(rnd() * 2); } for (const [c, e] of [["#2a1f1c", 1.5], ["#80614a", 0]]) for (const [a, b, g] of mud) put(wide([a, b], (4.4 + e) * g, c)); for (const [a] of mud) if (rnd() < 0.35) put(blob(a[0] + rnd() * 6 - 3, a[1] + rnd() * 6 - 3, 2 + rnd() * 2.4, "#80614a", 0.3)); }
	for (const p of PATHS) for (const b of BROOK) for (let i = 1; i < p.length - 1; i++) if (near(b, ...p[i]) < 3) { put(...[-6, 0, 6].map(d => { const l = Math.atan2(p[i + 1][1] - p[i - 1][1], p[i + 1][0] - p[i - 1][0]); return circ(p[i][0] + Math.cos(l) * d, p[i][1] + Math.sin(l) * d, 2.3, "#9a9fb8", INK); })); break; }
	const dry = (x, y, r) => !inside(LAKE, x, y) && !inside(POND, x, y) && LAKE.every(([a, b]) => Math.hypot(a - x, b - y) > r + 8) && POND.every(([a, b]) => Math.hypot(a - x, b - y) > r + 6) && BROOK.every(b => near(b, x, y) > r + 4) && near(CLIFF, x, y) > r + 16;
	// The fallen giant of Loghouse
	const LOG = smooth([[585, 1112], [620, 1096], [662, 1082], [704, 1064]]), onLog = (x, y, r) => near(LOG, x, y) < 12 + r;
	const HOME = []; const home = (x, y, r, g) => { if (dry(x, y, r) && !onLog(x, y, r) && PATHS.every(p => near(p, x, y) > r + 6) && HOME.every(h => Math.hypot(h[0] - x, h[1] - y) > h[2] + r + 2)) { HOME.push([x, y, r, g]); return 1; } return 0; };
	home(540, 302, 18, true); for (const [vx, vy, vr, n, g] of [[540, 330, 62, 16, 0.7], [1430, 1020, 60, 15, 0.2], [850, 140, 32, 6, 0.5], [640, 1090, 62, 9, 0.3]]) for (let i = 0, k = 0; i < 500 && k < n; i++) { const a = rnd() * 6.283, d = vr * (0.45 + rnd() * 0.6), x = vx + Math.cos(a) * d, y = vy + Math.sin(a) * d; if (Math.hypot(x - 540, y - 342) > 22 && Math.hypot(x - 1430, y - 1020) > 36) k += home(x, y, 5.5 + rnd() * 4, rnd() < g); }
	const ROW = smooth(mv([[700, 655], [735, 606], [780, 596], [820, 640], [862, 696]], 310, 290)); for (let i = 0; i < ROW.length - 1; i += 3) for (const s of [1, -1]) { const [a, b] = ROW[i], [c, d] = ROW[i + 1], l = Math.hypot(c - a, d - b); home(a - (d - b) / l * s * 13, b + (c - a) / l * s * 13, 6.5 + rnd() * 2.4, false); }
	put(wide(ROW, 8, "#2a3448"), wide(ROW, 6, "#9aa4c8", 'stroke-dasharray="7 9"')); console.log("homes", HOME.length);
	put(circ(540, 342, 14, "#4a4f78", INK), circ(540, 342, 11, "none", 'stroke="#bfd0ff" stroke-width="3"'), circ(540, 342, 7, "none", 'stroke="#bfd0ff" stroke-width="2" stroke-dasharray="6 4"'), circ(540, 342, 4.4, "#1c1822", INK), circ(540, 342, 3, "#9fc4ff")); for (const [a, b] of [[-18, 4], [18, 5], [-9, 18], [9, 18]]) put(circ(540 + a, 342 + b, 3, "#3f7a4a", INK));
	for (let i = 0; i < 50; i++) { const a = rnd() * 6.283, d = Math.sqrt(rnd()) * 24; put(at(1570 + Math.cos(a) * d, 636 + Math.sin(a) * d * 0.8, rnd() * 360, R(4 + rnd() * 7, 3 + rnd() * 5, ["#c9524a", "#d9a13e", "#4f7fb5", "#e9d6a4", "#8a5f34", "#b04be0"][i % 6], 'stroke="#1c1218" stroke-width="1.5"'))); }
	// Empty dens: for the forest creatures that come later
	const DENS = [[1600, 330], [60, 860], [700, 300], [1420, 640], [460, 1010], [1640, 1180]];
	const T = [], open = (x, y, r) => OPEN.some(([a, b, q]) => Math.hypot(x - a, y - b) < q * 0.95 + r * 0.4) || PATHS.some(p => near(p, x, y) < 4 + r * 0.7) || TRAILS.some(p => near(p, x, y) < 1.5 + r * 0.6) || !dry(x, y, r * 0.5) || HOME.some(h => Math.hypot(h[0] - x, h[1] - y) < h[2] + r * 0.7) || near(ROW, x, y) < 12 + r * 0.6;
	const BIG = [[860, 486, 44], [1430, 1046, 38], [240, 420, 26], [640, 180, 26], [400, 220, 24], [1010, 270, 24], [1200, 420, 22], [720, 800, 28], [500, 940, 24], [180, 780, 26], [1020, 1160, 26], [1340, 1170, 24], [1480, 500, 26], [1600, 480, 22], [1300, 720, 26], [1060, 560, 18], [760, 400, 20], [400, 1120, 26], [60, 1160, 24], [1620, 880, 24], [1610, 60, 26], [1340, 40, 24], [720, 50, 24], [60, 60, 22], [240, 900, 22], [820, 1050, 22], [1480, 830, 18], [560, 430, 18], [940, 360, 20], [640, 880, 20], [1100, 1010, 18], [1560, 1100, 18]];
	for (let i = 0; i < 40000 && T.length < 2300; i++) { const x = rnd() * WM, y = rnd() * HM, r = 9 + rnd() * 6; if (!open(x, y, r) && BIG.every(b => Math.hypot(b[0] - x, b[1] - y) > b[2] * 1.2 + r * 0.6) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > (t[2] + r) * 0.6)) T.push([x, y, r]); }
	for (const t of T.sort((a, b) => a[1] - b[1])) put(tree(...t, ["#28555a", "#2f4f72", "#2a6454", "#3a4a80", "#23484f", "#4a4a88", "#2f6a4a"])); console.log("trees", T.length);
	for (let i = 0; i < 70; i++) put(blob(rnd() * WM, rnd() * HM, 30 + rnd() * 50, ["#8f9cf0", "#a08ae8"][i % 2], 0.28, 'opacity="0.12"'));
	for (const b of BIG) put(GIANT(...b)); put(wide(LOG, 23, "#1c1418"), wide(LOG, 20, "#6b4c3c"), wide(LOG, 9, "#7f5c48"), circ(...LOG[LOG.length - 1], 10, "#2a1c18", INK)); for (const i of [5, 13, 21, 29]) put(circ(LOG[i][0], LOG[i][1] + 2, 2.8, "#ffd76a", INK));
	for (const h of HOME) put(SHROOM(...h));
	for (const [x, y] of DENS) put(at(x, y, 0, `<path d="M${-17 * S} ${9 * S}Q${-16 * S} ${-14 * S} 0 ${-15 * S}Q${16 * S} ${-14 * S} ${17 * S} ${9 * S}Z" fill="#5a6078" ${INK}/><path d="M${-9 * S} ${9 * S}Q${-8 * S} ${-6 * S} 0 ${-7 * S}Q${8 * S} ${-6 * S} ${9 * S} ${9 * S}Z" fill="#0c0f16"/>`));
	for (let i = 0, n = 0; i < 3000 && n < 190; i++) { const o = rnd() < 0.6 ? OPEN[Math.floor(rnd() * OPEN.length)] : null, p = PATHS[Math.floor(rnd() * PATHS.length)], q = p[Math.floor(rnd() * p.length)], a = rnd() * 6.283, x = o ? o[0] + Math.cos(a) * o[2] * rnd() : q[0] + Math.cos(a) * 11, y = o ? o[1] + Math.sin(a) * o[2] * rnd() : q[1] + Math.sin(a) * 11; if (!dry(x, y, 1) || onLog(x, y, 2) || HOME.some(h => Math.hypot(h[0] - x, h[1] - y) < h[2] + 4) || DENS.some(h => Math.hypot(h[0] - x, h[1] - y) < 20) || PATHS.some(p => near(p, x, y) < 5)) continue; n++; put(n % 3 === 0 ? SHROOM(x, y, 2.4 + rnd() * 1.8, n % 2 === 0) : n % 3 === 1 ? circ(x, y, 1.8, "#a78bff") + circ(x + 2.4, y + 1, 1.5, "#d0b8ff") : STAR(x, y, 0.5 + rnd() * 0.5)); }
	for (const [x, y, c] of [[584, 372, "#c22f2f"], [508, 312, "#2f4ac2"], [1080, 894, "#c22f2f"], [1140, 942, "#2f8f5a"], [1398, 986, "#c22f2f"], [1468, 1004, "#2f4ac2"], [866, 158, "#2f8f5a"], [1236, 406, "#2f5f4a"], [1250, 418, "#2f5f4a"], [1546, 664, "#c22f2f"], [300, 270, "#c22f2f"], [620, 1126, "#2f4ac2"], [1290, 860, "#c22f2f"]]) put(GNOME(x, y, 0, c));
	for (const [x, y] of [[1298, 358], [1358, 298]]) put(circ(x, y, 4.6, "#3f8a5a", INK), circ(x - 1.6, y - 0.6, 1, "#b8ff9a"), circ(x + 1.6, y - 0.6, 1, "#b8ff9a"));
	put(at(902, 552, 30, R(14, 6, "#4a2f2a") + R(5, 5, "#8aa898", INK, 9)));
	// Deer on the open places
	const DEER = (x, y, r) => at(x, y, r, `<ellipse rx="8" ry="4" fill="#a86a3c" ${INK}/><circle cx="10" r="3.4" fill="#b87a48" ${INK}/><path d="M11 -3l4 -6m-2 3l5 -1M11 3l4 6m-2 -3l5 1" stroke="#2b2116" stroke-width="2" fill="none"/>`); for (const [x, y, r] of [[120, 1020, 20], [170, 1060, 200], [140, 1074, 90], [186, 1010, -40], [1004, 66, 30], [814, 1134, 160], [470, 566, 10]]) put(DEER(x, y, r));
	put(...TRAILS.map(t => wide(t, 1.6, "#ffe9a6", 'stroke-dasharray="3 11" opacity="0.85"')));
	for (const [x, y] of [[230, 60], [1250, 1160], [820, 1130]]) { put(circ(x, y, 14, "#7f8cff", 'opacity="0.3"')); for (let i = 0; i < 11; i++) put(SHROOM(x + Math.cos(i * 0.571) * 14, y + Math.sin(i * 0.571) * 14, 2.8, true)); }
	const F = [[190, 1090, 12, "hunt"], [100, 440, 8, "hunt"], [470, 90, 8, "hunt"], [960, 110, 8, "hunt"], [420, 900, 10, "hunt"], [760, 1180, 10, "hunt"], [1180, 560, 8, "hunt"], [1500, 220, 8, "hunt"], [1640, 560, 8, "hunt"], [380, 1180, 10, "hunt"], [1120, 1170, 10, "hunt"], [600, 530, 8, "hunt"], [140, 740, 8, "easy"], [260, 1180, 8, "easy"], [560, 960, 8, "easy"], [1500, 1160, 8, "easy"], [300, 400, 6, "medium"], [700, 120, 6, "medium"], [1000, 440, 6, "medium"], [760, 870, 6, "medium"], [1270, 940, 6, "medium"], [1440, 780, 6, "medium"], [560, 800, 6, "medium"], [1560, 420, 4, "hard"], [60, 1000, 4, "hard"], [900, 1200, 4, "hard"], [1640, 820, 4, "hard"], [620, 60, 4, "hard"], [280, 680, 4, "hard"]]; F.forEach(f => count(...f)); for (const k of ["hunt", "easy", "medium", "hard"]) console.log(k, F.filter(f => f[3] === k).reduce((a, f) => a + f[2], 0)); for (const [x, y, n] of [[614, 316, 18], [1006, 896, 14], [1500, 1054, 16], [888, 118, 6], [716, 1104, 12]]) count(x, y, n, "friend");
	for (const [x, y] of DENS) put(`<g transform="translate(${X(x + 24)} ${Y(y - 16)})"><circle r="15" fill="#6b5f52" stroke="#fff" stroke-width="3"/><text y="7" font-size="20" font-weight="700" fill="#fff" text-anchor="middle">?</text></g>`);
	frame();
	label(540, 414, "Mooncap", "village, round the cauldron", 27); label(850, 590, "The Dreaming Tree", "", 24); label(1090, 1030, "Redcap Row", "village", 25); label(1430, 1106, "Underroot", "village under the roots", 25); label(1330, 342, "The Star Pool", "", 27); label(400, 880, "Frog Pond", "", 23); label(1570, 694, "The Pile", "everything that|ever disappeared", 22); label(760, 160, "Pocket", "", 20); label(640, 1166, "Loghouse", "village in a fallen tree", 24); label(150, 970, "Stag Meadow", "", 23); label(230, 34, "fairy ring", "", 16); label(1250, 1196, "fairy ring", "", 16); label(820, 1164, "fairy ring", "", 16);
	way(14, 124, "&#8592; the Gnome Wizard", "start"); way(14, 668, "&#8592; the Hunters Lodge", "start"); way(1164, 28, "&#8593; the Tower of Bazel", "start"); way(1666, 962, "the Elves &#8594;", "end"); way(976, 1222, "&#8595; the magic race track", "start");
	panel("The Gnome Forest", [['<path d="M0 0H22M32 0H56" stroke="#2a1f1c" stroke-width="11" stroke-linecap="round"/><path d="M0 0H22M32 0H56" stroke="#80614a" stroke-width="8" stroke-linecap="round"/>', "Scrambled mud path, on foot"], ['<path d="M0 0H56" stroke="#2f6a4a" stroke-width="16"/><path d="M0 0H56" stroke="#e9c84a" stroke-width="4" stroke-dasharray="3 10"/>', "Gnome trail: you can't see it"], ['<circle cx="14" r="13" fill="#c22f2f" stroke="#1c1218" stroke-width="2"/><circle cx="10" cy="-4" r="2.6" fill="#fff"/><circle cx="19" cy="2" r="2.6" fill="#fff"/><circle cx="44" r="13" fill="#4a3a8c" stroke="#1c1218" stroke-width="2"/><circle cx="40" cy="-4" r="2.6" fill="#d9e4ff"/><circle cx="49" cy="2" r="2.6" fill="#d9e4ff"/>', "Gnome houses; blue gives light"], ['<rect x="4" y="-15" width="48" height="30" rx="10" fill="#57b058"/>', "Open place with bright moss"], ['<circle cx="28" r="18" fill="#35526f"/><circle cx="28" r="8" fill="#6b505a" stroke="#2b2116" stroke-width="2"/>', "Giant old tree"], ['<circle cx="28" r="15" fill="#6b5f52" stroke="#fff" stroke-width="3"/><text x="28" y="7" font-size="20" font-weight="700" fill="#fff" text-anchor="middle">?</text>', "Empty den, for creatures later"]], "Who's there (how many)", [["friend", "Gnomes, if they let you see them"], ["hunt", "To hunt: deer, hares, foxes"], ["easy", "Easy: boars"], ["medium", "Medium: will-o'-the-wisps"], ["hard", "Hard: bears"]], "gnome_forest_map.svg");
	console.log("forest", W, H);
}

// ============================================ The Gnome Wizard's study ============================================
{
	start(3.4, 450, 300, 17);
	const ROAD = smooth([[-20, 178], [50, 172], [110, 182], [158, 178]]), PATH = smooth([[176, 160], [226, 152], [280, 168], [336, 158], [392, 140], [470, 134]]), BITS = [smooth([[226, 152], [222, 128], [206, 112]]), smooth([[280, 168], [276, 200], [262, 222]]), smooth([[336, 158], [350, 190], [364, 206]])];
	ROADS = [[ROAD, 4], [PATH, 1.8]]; ground("#5f8a4c", ["#6a9654", "#547d46", "#4c7048"]);
	for (let i = 0; i < 70; i++) { const x = 280 + rnd() * 200, y = rnd() * 300; put(blob(x, y, 12 + rnd() * 16, i % 2 ? "#2f6a5a" : "#3f5a8c", 0.25, `opacity="${(0.15 + Math.max(0, x - 280) / 400).toFixed(2)}"`)); }
	put(blob(170, 178, 20, "#b59a6e", 0.08)); row([ROAD], 8, "#5f4a30", "#c9a870"); row([PATH, ...BITS], 3.4, "#4a3826", "#a98a5e");
	put(rect(158, 188, 9, 4.6, 12, "#b3262e"), rect(176, 190, 9, 4.6, -8, "#4a6a8a"));
	// The study: a crooked round tower with a wing; the telescope looks at the forest
	put(house(188, 96, 30, 17, -8, "#5f4a9a"), circ(209, 94, 13, "#1c2a18", 'opacity="0.35"'), circ(207, 91, 12.5, "#8a7fb8", INK), circ(207, 91, 9.5, "#4f3f8c", INK)); for (let i = 0; i < 8; i++) put(at(207, 91, i * 45, `<path d="M0 0V${-9.4 * S}" stroke="#2b2350" stroke-width="2"/>`)); put(circ(207, 91, 2, "#f2c14e", INK), at(222, 90, 14, R(13, 3.2, "#c9973e") + R(3, 4.4, "#e9d6a4", INK, 7)), rect(176, 84, 4, 4, 0, "#8d88a0"));
	// The garden with garden gnomes: bait, in rows
	put(`<path d="${shape([[112, 62], [160, 58], [163, 112], [116, 118]])}" fill="#6fae52" stroke="#e9d6a4" stroke-width="5" stroke-dasharray="12 6"/>`); for (let i = 0; i < 5; i++) for (let j = 0; j < 4; j++) { const x = 122 + i * 8.6, y = 74 + j * 11; if ((i * 4 + j) % 7 === 3) put(circ(x, y, 1.7, "#57432f"), `<text x="${X(x)}" y="${+Y(y) - 10}" font-size="16" font-weight="700" fill="#b3262e" text-anchor="middle">?</text>`); else put(GNOME(x, y, 0, ["#c22f2f", "#2f4ac2", "#d9a13e"][(i + j) % 3])); }
	// The board with missing things, the washing line with one sock, the bench
	put(rect(196, 136, 15, 2, 0, "#6b4526"), rect(196, 132.6, 14, 6, 0, "#e9d6a4"), ...[190, 194, 198, 202].map(x => rect(x, 132.6, 2.6, 3.6, x * 3, "#fff", 'stroke="#2b2116" stroke-width="1"')), `<path d="M${X(228)} ${Y(112)}Q${X(244)} ${Y(117)} ${X(260)} ${Y(110)}" stroke="#2b2116" stroke-width="3" fill="none"/>`, rect(238, 116, 2, 4.6, 8, "#c9524a"), circ(228, 112, 1, "#6b4526"), circ(260, 110, 1, "#6b4526"));
	// The little house built for gnomes: nobody ever moved in
	put(blob(318, 128, 13, "#6fae52", 0.1), SHROOM(318, 126, 7), rect(318, 134.4, 2.4, 3, 0, "#6b4526"), sign(304, 138));
	// Hides to watch from, with a bush on the roof
	for (const [x, y] of [[262, 226], [366, 210]]) put(rect(x, y, 11, 9, 8, "#6b4526"), circ(x - 3, y - 2, 4, "#4f7a3f"), circ(x + 3, y + 1, 4.4, "#5f8a4a"), circ(x, y - 3, 3, "#44693a"));
	// Strings with bells, and the last lamp
	const STR = smooth([[404, 20], [396, 70], [408, 120], [400, 170], [410, 230], [402, 285]]);  for (const [x, y] of [[232, 144], [300, 174], [384, 152]]) put(circ(x, y, 8, "#ffd76a", 'opacity="0.28"'), circ(x, y, 1.5, "#ffd76a", INK));
	// Footprints in plaster, drawn round with chalk
	for (const [x, y] of [[330, 232], [338, 238], [346, 233], [354, 240], [362, 236], [372, 242]]) put(circ(x, y, 3, "none", 'stroke="#fff" stroke-width="2" stroke-dasharray="4 4"'), at(x, y, 80, `<ellipse rx="4" ry="2.4" fill="#3a2a20"/>`));
	for (const [x, y, c] of [[290, 148, "#c22f2f"], [430, 100, "#2f4ac2"], [436, 190, "#c22f2f"], [150, 138, "#2f8f5a"]]) put(GNOME(x, y, 12, c));
	const T = [], busy = (x, y, r) => near(ROAD, x, y) < 7 + r * 0.8 || [PATH, ...BITS].some(p => near(p, x, y) < 3 + r * 0.8) || Math.hypot(x - 170, y - 180) < 22 + r || (x > 104 - r && x < 270 + r && y > 54 - r && y < 144 + r) || [[318, 128, 18], [262, 226, 11], [366, 210, 11], [350, 237, 26]].some(([a, b, q]) => Math.hypot(x - a, y - b) < q + r * 0.8);
	for (let i = 0; i < 9000 && T.length < 300; i++) { const x = rnd() * WM, y = rnd() * HM, e = x / WM, r = 4.5 + rnd() * 3 + e * 4; if (!busy(x, y, r) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > (t[2] + r) * 0.72) && (e > 0.55 || y < 48 || y > 206 || x < 100)) T.push([x, y, r, e]); }
	for (const [x, y, r, e] of T.sort((a, b) => a[1] - b[1])) put(tree(x, y, r, e > 0.8 ? ["#28555a", "#2f4f72", "#3a4a80"] : e > 0.6 ? ["#3a6a52", "#2f5f63"] : ["#4f7a4c", "#5d8a55", "#436b42"]));
	for (let i = 0; i < 30; i++) { const x = 300 + rnd() * 145, y = 20 + rnd() * 260; if (!busy(x, y, 1) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > t[2])) put(SHROOM(x, y, 1.6 + rnd() * 1.4, x > 400)); }
	put(wide(STR, 0.6, "#e9e2d0")); for (let i = 3; i < STR.length; i += 5) put(circ(...STR[i], 1.3, "#f2c14e", 'stroke="#2b2116" stroke-width="1.5"'));
	for (let i = 0; i < 14; i++) put(blob(380 + rnd() * 80, rnd() * 300, 18 + rnd() * 18, "#8f9cf0", 0.28, 'opacity="0.16"'));
	frame();
	label(196, 68, "The Study", "the Gnome Wizard lives here", 28); label(136, 130, "garden gnomes, as bait", "", 19); label(176, 150, "board: things that disappeared", "", 17); label(246, 127, "one sock left", "", 17); label(318, 148, "gnome house", "nobody moved in", 19); label(262, 240, "hide", "", 18); label(366, 224, "hide", "", 18); label(352, 252, "footprints", "", 18); label(394, 60, "strings with bells", "", 18, "end"); label(158, 206, "parking", "", 18);
	way(8, 162, "&#8592; the Black Forest", "start"); way(444, 152, "the Gnome Forest &#8594;", "end");
	panel("The Gnome Wizard", [[dash("#5f4a30", 22) + dash("#c9a870", 17), "Road: it stops here"], [dash("#4a3826", 14) + dash("#a98a5e", 10), "Path to the forest"], ['<path d="M18 4L28 -18L38 4Z" fill="#c22f2f" stroke="#1c1218" stroke-width="2"/><path d="M20 4Q28 20 36 4Z" fill="#f4f0ea" stroke="#1c1218" stroke-width="2"/>', "Gnome, real or fake"], ['<circle cx="28" r="6" fill="#57432f"/><text x="28" y="-8" font-size="18" font-weight="700" fill="#b3262e" text-anchor="middle">?</text>', "One that disappeared"], ['<path d="M0 0H56" stroke="#8a8272" stroke-width="3"/><circle cx="14" r="6" fill="#f2c14e" stroke="#2b2116" stroke-width="2"/><circle cx="42" r="6" fill="#f2c14e" stroke="#2b2116" stroke-width="2"/>', "Strings with bells"]], "Safe: beds, a shop", [["friend", "The Gnome Wizard"]], "gnome_wizard_map.svg");
	console.log("study", W, H);
}

// ============================================ What the forest feels like ============================================
{
	const w = 2300, h = 1200, s = [], f = n => (+n).toFixed(1), IN = 'stroke="#0f0c18" stroke-width="4" stroke-linejoin="round"'; let sd = 9; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	s.push(`<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0c0b26"/><stop offset="0.55" stop-color="#3a3f9a"/><stop offset="1" stop-color="#6a78d8"/></linearGradient><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2f7a52"/><stop offset="1" stop-color="#123528"/></linearGradient><radialGradient id="gl"><stop offset="0" stop-color="#a8c0ff" stop-opacity="0.75"/><stop offset="1" stop-color="#7f8cff" stop-opacity="0"/></radialGradient><linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a86a8"/><stop offset="1" stop-color="#101f78"/></linearGradient><clipPath id="c"><rect x="50" y="110" width="2200" height="1040" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><text x="52" y="78" font-size="46" font-weight="800">In the Gnome Forest</text><g clip-path="url(#c)"><rect width="${w}" height="${h}" fill="url(#s)"/>`);
	for (let i = 0; i < 90; i++) s.push(`<circle cx="${f(rr() * w)}" cy="${f(110 + rr() * 260)}" r="${f(0.7 + rr() * 1.8)}" fill="#fff"/>`); s.push(`<circle cx="1190" cy="270" r="190" fill="url(#gl)"/><circle cx="1190" cy="270" r="84" fill="#dfe8ff"/><circle cx="1164" cy="250" r="15" fill="#b8c6ee"/><circle cx="1212" cy="292" r="22" fill="#b8c6ee"/><circle cx="1218" cy="236" r="9" fill="#b8c6ee"/>`);
	const trunk = (x, y, k, c) => { const H2 = 1900; if (Math.abs(x - 1190) < 130) return; s.push(`<path d="M${x - 130 * k} ${y}Q${x - 52 * k} ${y - 70 * k} ${x - 44 * k} ${y - 240 * k}Q${x - 40 * k} ${y - 420 * k} ${x - 56 * k} ${y - H2 * k}H${x + 56 * k}Q${x + 38 * k} ${y - 420 * k} ${x + 46 * k} ${y - 240 * k}Q${x + 56 * k} ${y - 70 * k} ${x + 140 * k} ${y}Q${x + 60 * k} ${y - 26 * k} ${x + 34 * k} ${y + 8 * k}Q${x} ${y - 30 * k} ${x - 30 * k} ${y + 8 * k}Q${x - 60 * k} ${y - 26 * k} ${x - 130 * k} ${y}Z" fill="${c}"/>`); };
	for (let i = 0; i < 15; i++) trunk(60 + i * 160 + rr() * 60, 700, 0.45 + rr() * 0.2, "#5058b0"); s.push(`<rect y="560" width="${w}" height="180" fill="#7f8ce8" opacity="0.35"/>`); for (const [x, k] of [[330, 0.75], [770, 0.6], [1450, 0.62], [1960, 0.8]]) trunk(x, 740, k, "#3a3f86");
	for (let i = 0; i < 70; i++) { const x = rr() * w, y = 100 + rr() * 150; if (Math.abs(x - 1190) < 190) continue; s.push(`<circle cx="${f(x)}" cy="${f(y)}" r="${f(50 + rr() * 60)}" fill="${["#1c2f4a", "#22405a", "#1a3a48"][i % 3]}"/>`); } for (let i = 0; i < 30; i++) { const x = rr() * w; if (Math.abs(x - 1190) > 190) s.push(`<path d="M${f(x)} 220q${f(rr() * 16 - 8)} 60 0 ${f(60 + rr() * 140)}" stroke="#1a3a48" stroke-width="4" fill="none"/>`); }
	s.push(`<path d="M0 740Q500 700 1100 730T2300 720V${h}H0Z" fill="url(#g)"/>`); for (let i = 0; i < 70; i++) s.push(`<ellipse cx="${f(rr() * w)}" cy="${f(750 + rr() * 400)}" rx="${f(30 + rr() * 60)}" ry="${f(6 + rr() * 10)}" fill="#5fd060" opacity="0.28"/>`);
	// The path of old stones, into the trees
	s.push(`<path d="M980 1180Q1020 960 1130 860Q1200 790 1180 730H1214Q1250 800 1230 870Q1230 980 1330 1180Z" fill="#2a3458"/>`); for (let i = 0; i < 34; i++) { const t = i / 34, y = 742 + t * t * 420, k = 0.15 + t * t, c = 1196 - Math.sin(t * 2.2) * 34 * (t < 0.7 ? 1 : 0.6) - t * 20; s.push(`<ellipse cx="${f(c + (i % 2 ? 1 : -1) * 70 * k)}" cy="${f(y)}" rx="${f(74 * k)}" ry="${f(20 * k)}" fill="#98a6dc" stroke="#2a3458" stroke-width="3"/>`); }
	// A mushroom from the side
	const mush = (x, y, k, glow, door) => { const cap = glow ? "#4a2f6a" : "#b82a2a", dot = glow ? "#b8ccff" : "#fff4e4"; if (glow) s.push(`<circle cx="${x}" cy="${y - 250 * k}" r="${330 * k}" fill="url(#gl)"/>`); s.push(`<path d="M${x - 58 * k} ${y}Q${x - 34 * k} ${y - 110 * k} ${x - 48 * k} ${y - 230 * k}H${x + 48 * k}Q${x + 34 * k} ${y - 110 * k} ${x + 66 * k} ${y}Z" fill="${glow ? "#8f8cd0" : "#d8d4e0"}" ${IN}/><ellipse cx="${x}" cy="${y - 222 * k}" rx="${176 * k}" ry="${34 * k}" fill="${glow ? "#c8d0ff" : "#b8a8a8"}" ${IN}/><path d="M${x - 182 * k} ${y - 224 * k}Q${x - 190 * k} ${y - 330 * k} ${x - 70 * k} ${y - 372 * k}Q${x - 10 * k} ${y - 440 * k} ${x + 50 * k} ${y - 376 * k}Q${x + 188 * k} ${y - 336 * k} ${x + 182 * k} ${y - 224 * k}Q${x} ${y - 262 * k} ${x - 182 * k} ${y - 224 * k}Z" fill="${cap}" ${IN}/>`); for (const [a, b, r] of [[-120, -272, 15], [-70, -320, 18], [-10, -292, 14], [0, -380, 14], [60, -330, 19], [120, -282, 16], [30, -268, 9], [-150, -248, 8], [150, -246, 8], [-40, -350, 8]]) s.push(`<ellipse cx="${f(x + a * k)}" cy="${f(y + b * k)}" rx="${f(r * k)}" ry="${f(r * 0.75 * k)}" fill="${dot}"/>`); if (door) s.push(`<path d="M${x - 24 * k} ${y}V${y - 50 * k}Q${x} ${y - 86 * k} ${x + 24 * k} ${y - 50 * k}V${y}Z" fill="#5f3f24" ${IN}/><circle cx="${x + 13 * k}" cy="${y - 34 * k}" r="${4 * k}" fill="#f2c14e"/><circle cx="${x + 4 * k}" cy="${y - 130 * k}" r="${13 * k}" fill="#ffd76a" ${IN}/>`); };
	mush(1010, 780, 0.3, false, true); mush(1370, 786, 0.34, false, true); mush(930, 850, 0.45, false); mush(1480, 880, 0.55, false); mush(1090, 752, 0.16, false); mush(1290, 752, 0.16, false);
	mush(480, 850, 1.15, true, true); mush(190, 800, 0.5, true); mush(760, 800, 0.4, true);
	// Steps, cauldron, and company round it
	for (let i = 0; i < 4; i++) s.push(`<ellipse cx="490" cy="${862 + i * 17}" rx="${130 + i * 38}" ry="${18 + i * 4}" fill="${["#7a80b8", "#6a70a8"][i % 2]}" ${IN}/>`);
	s.push(`<ellipse cx="500" cy="1030" rx="180" ry="40" fill="#4a4f78" ${IN}/><ellipse cx="500" cy="1028" rx="146" ry="29" fill="none" stroke="#cfdcff" stroke-width="6"/><ellipse cx="500" cy="1028" rx="104" ry="19" fill="none" stroke="#cfdcff" stroke-width="4" stroke-dasharray="26 12"/><circle cx="500" cy="900" r="150" fill="url(#gl)"/><path d="M470 966Q440 880 486 830Q474 790 506 750Q504 800 530 840Q566 890 530 966Z" fill="#8fb8ff" opacity="0.8"/><path d="M486 966Q474 900 500 850Q530 910 514 966Z" fill="#eaf4ff"/><path d="M440 962Q430 1030 500 1032Q570 1030 560 962Z" fill="#241f2c" ${IN}/><ellipse cx="500" cy="962" rx="64" ry="14" fill="#bcd6ff" ${IN}/>`);
	const gnome = (x, y, k, hat, coat, back = false) => s.push(`<g transform="translate(${x} ${y}) scale(${k})"><path d="M-26 -8v12h22v-12M4 -8v12h22v-12" fill="#2b2230" ${IN}/><path d="M-40 -6Q-44 -66 0 -72Q44 -66 40 -6Z" fill="${coat}" ${IN}/><path d="M-30 -78L-58 -92L-28 -92ZM30 -78L58 -92L28 -92Z" fill="#d8a48a" ${IN}/><circle cx="0" cy="-84" r="27" fill="#e0b094" ${IN}/>${back ? "" : '<path d="M-27 -84Q-30 -24 0 -14Q30 -24 27 -84Q14 -70 0 -72Q-14 -70 -27 -84Z" fill="#f4f0ee" stroke="#0f0c18" stroke-width="4"/><circle cx="0" cy="-80" r="7" fill="#e89a84" stroke="#0f0c18" stroke-width="3"/><circle cx="-11" cy="-90" r="3" fill="#0f0c18"/><circle cx="11" cy="-90" r="3" fill="#0f0c18"/>'}<path d="M-33 -94Q-14 -150 6 -206Q16 -150 33 -94Q0 -106 -33 -94Z" fill="${hat}" ${IN}/></g>`);
	const troll = (x, y, k, c) => s.push(`<g transform="translate(${x} ${y}) scale(${k} ${Math.abs(k)})"><path d="M-38 0Q-44 -66 0 -70Q44 -66 38 0Z" fill="#3a4a30" ${IN}/><path d="M-26 -88L-84 -112L-30 -70ZM26 -88L84 -112L30 -70Z" fill="${c}" ${IN}/><ellipse cx="0" cy="-88" rx="32" ry="29" fill="${c}" ${IN}/><circle cx="-11" cy="-94" r="6" fill="#fff"/><circle cx="11" cy="-94" r="6" fill="#fff"/><circle cx="-9" cy="-94" r="3" fill="#0f0c18"/><circle cx="13" cy="-94" r="3" fill="#0f0c18"/><path d="M0 -88q8 8 0 12" stroke="#0f0c18" stroke-width="3" fill="none"/><path d="M-14 -72q14 10 28 0" stroke="#0f0c18" stroke-width="4" fill="none"/></g>`);
	troll(290, 1066, 0.95, "#4f8a5a"); troll(720, 1074, 0.95, "#5a8a6a"); gnome(370, 1120, 0.85, "#c22f2f", "#2f4ac2"); gnome(630, 1128, 0.85, "#2f5f4a", "#3a3f5a");
	// One gnome on the path that has seen you: gone in a moment
	s.push(`<circle cx="1190" cy="960" r="150" fill="url(#gl)"/>`); gnome(1190, 1010, 1.05, "#c22f2f", "#2f4ac2"); for (let i = 0; i < 18; i++) { const a = i * 0.349, d = 96 + rr() * 60; s.push(`<path transform="translate(${f(1190 + Math.cos(a) * d)} ${f(930 + Math.sin(a) * d)}) scale(${f(0.8 + rr() * 1.2)})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="#fff"/>`); }
	// The pool: a frog and a gnome in a deep talk, and eyes in the water
	s.push(`<path d="M1540 900Q1640 846 1880 850T2300 830V1170H1500Q1480 960 1540 900Z" fill="url(#p)" ${IN}/><path d="M1990 400H2090L2110 850H1970Z" fill="#b8d4ff" opacity="0.75"/><path d="M2010 400V850M2050 400V850M2078 400V850" stroke="#fff" stroke-width="6" opacity="0.7"/><ellipse cx="2040" cy="856" rx="110" ry="20" fill="#fff" opacity="0.6"/><path d="M1900 860Q1890 560 1960 420H2000L1986 856ZM2096 856L2086 420H2130Q2200 560 2300 600V860Z" fill="#3a3f66" ${IN}/>`);
	for (let i = 0; i < 80; i++) { const y = 890 + rr() * 250; s.push(`<path transform="translate(${f(1570 + rr() * 680)} ${f(y)}) scale(${f(0.5 + (y - 890) / 220 * (0.5 + rr()))})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="#cfe4ff"/>`); }
	s.push(`<g><clipPath id="wt"><rect x="1700" y="700" width="300" height="288"/></clipPath><g clip-path="url(#wt)">`); gnome(1850, 1020, 1.2, "#d0452a", "#a82a2a"); s.push(`</g><path d="M1790 988Q1850 1002 1914 988" stroke="#9fc4ff" stroke-width="5" fill="none"/></g><ellipse cx="1660" cy="1086" rx="130" ry="30" fill="#5fc04a" ${IN}/><path d="M1620 1080Q1600 1010 1650 990Q1652 950 1688 946Q1726 950 1718 990L1700 1010Q1712 1060 1696 1082Z" fill="#6fd04a" ${IN}/><path d="M1690 1004Q1700 1050 1686 1080H1670Q1688 1040 1690 1004Z" fill="#f2d24a"/><circle cx="1696" cy="958" r="13" fill="#fff" ${IN}/><circle cx="1700" cy="958" r="6" fill="#0f0c18"/><path d="M1620 1080Q1590 1050 1630 1040Q1660 1050 1664 1084Z" fill="#57b038" ${IN}/>`);
	s.push(`<path d="M2060 996Q2058 946 2100 944Q2142 946 2140 996Z" fill="#2f7a52" ${IN}/><path d="M2068 966L2030 946L2070 954ZM2132 966L2170 946L2130 954Z" fill="#2f7a52" ${IN}/><circle cx="2086" cy="968" r="7" fill="#b8ff8a"/><circle cx="2114" cy="968" r="7" fill="#b8ff8a"/><path d="M2046 998Q2100 1010 2154 998" stroke="#9fc4ff" stroke-width="5" fill="none"/>`);
	for (let i = 0; i < 260; i++) { const x = rr() * w, y = 900 + rr() * 260, k = (y - 740) / 420; if (x > 1500 || Math.abs(x - 1160) < 190 || Math.hypot((x - 500) / 1.5, y - 1020) < 190) continue; s.push(`<path d="M${f(x)} ${f(y)}q${f(rr() * 14 - 7)} ${f(-20 * k)} ${f(rr() * 20 - 10)} ${f(-46 * k)}" stroke="${["#2f9a52", "#1c6a42", "#57d05a"][i % 3]}" stroke-width="${f(2 + 3 * k)}" fill="none" stroke-linecap="round"/>${i % 9 === 0 ? `<circle cx="${f(x)}" cy="${f(y - 44 * k)}" r="7" fill="#a78bff"/>` : ""}`); }
	for (const [x, y, r] of [[900, 560, 9], [1330, 500, 8], [1560, 640, 10], [1420, 420, 7], [860, 420, 7], [1090, 640, 7]]) s.push(`<circle cx="${x}" cy="${y}" r="${r * 4}" fill="url(#gl)"/><circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`);
	const tt = (a, b, t, z = 24) => s.push(`<text x="${a}" y="${b}" font-size="${z}" font-weight="700" text-anchor="middle" ${HALO}>${t}</text>`);
	s.push("</g>", `<rect x="50" y="110" width="2200" height="1040" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`); tt(470, 326, "Mooncap", 34); tt(1190, 1060, "it has seen you: gone in a moment", 24); tt(1850, 1140, "Frog Pond", 28); tt(2040, 380, "the Star Pool's waterfall", 22);
	fs.writeFileSync(path.join(__dirname, "../docs/gnome_forest_view.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
