// Draws docs/tower_map.svg (the land round the Tower of Bazel, 960 x 880 m), tower_inside.svg and tower_views.svg (GDD §48).
// The tower is 1800 m tall; one step is KH metres up or KW metres aside: the world's x = 1030 + x * KW, z = -2830 + y * KW.   node tools/draw_tower_map.js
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
	put(`<text x="${px}" y="${y}" font-size="50" font-weight="800">${title}</text><text x="${px}" y="${y + 34}" font-size="21">Layout idea, 960 by 880 metres</text>`); y += 100;
	const row = (pic, t) => { put(`<g transform="translate(${px} ${y})">${pic}</g><text x="${px + 75}" y="${y + 7}" font-size="21">${t}</text>`); y += 48; };
	rows.forEach(r => row(...r)); y += 25;
	put(`<text x="${px}" y="${y}" font-size="26" font-weight="700">${what}</text>`); y += 42;
	levels.forEach(([k, t]) => row(`<circle cx="28" r="17" fill="${LEVEL[k]}" stroke="#fff" stroke-width="3"/>`, t));
	const ny = H - 190;
	put(`<g transform="translate(${px + 30} ${ny})" stroke="#2b2116" stroke-width="5" fill="none"><path d="M0 60V0M-16 20L0 0L16 20"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle" fill="#2b2116" stroke="none">N</text></g>`);
	put(`<path d="M${px} ${ny + 110}h${100 / 1.37 * S}m0 -9v18m${-100 / 1.37 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 100 / 1.37 * S + 16}" y="${ny + 117}" font-size="21">100 metres</text>`);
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


// The tower's shape: [height, half its width], in steps. Above 900 it's broken into floating pieces.
const KH = 1.5, KW = 1.37;
const SHAPE = [[0, 138], [30, 124], [140, 112], [140, 120], [152, 120], [152, 104], [290, 96], [290, 103], [300, 103], [300, 92], [440, 84], [440, 98], [452, 98], [452, 80], [590, 74], [590, 80], [600, 80], [600, 70], [760, 62], [760, 68], [770, 68], [770, 58], [900, 50]];
const PIECES = [[-30, 925, 36, 40], [34, 950, 26, 50], [-6, 1000, 40, 44], [44, 1035, 20, 30], [-42, 1060, 18, 30], [8, 1075, 24, 30]];  // [x, height, half width, how tall]
const TOP = [[1118, 30], [1128, 40], [1134, 40], [1134, 22], [1166, 20], [1166, 27], [1200, 0]];
const half = h => { for (let i = 1; i < SHAPE.length; i++) if (h <= SHAPE[i][0]) { const [a, b] = SHAPE[i - 1], [c, d] = SHAPE[i]; return c === a ? d : b + (d - b) * (h - a) / (c - a); } return 50; };

// ============================================ The land round the tower ============================================
{
	start(2.3, 700, 640, 71);
	const C = [360, 300], WEST = smooth([[-20, 236], [80, 262], [150, 292], [222, 300]]), LOOP = smooth([[150, 292], [168, 400], [220, 478], [310, 506], [440, 506], [556, 440], [604, 330], [584, 206], [500, 112], [410, 92], [344, 118]]), SOUTH = smooth([[310, 506], [290, 570], [262, 660]]);
	const LANES = [smooth([[604, 330], [654, 296], [646, 226], [584, 206]]), smooth([[556, 440], [628, 440], [652, 380], [604, 330]]), smooth([[584, 206], [628, 150], [590, 90], [500, 112]]), smooth([[168, 400], [100, 440], [70, 380]])];
	ROADS = [[WEST, 3.4], [LOOP, 3.4], [SOUTH, 2.8], ...LANES.map(p => [p, 2.2])];
	const CAMP = [96, 318], ring = (r, w = 0.05, t = 0) => Array.from({ length: 11 }, (_, i) => { const a = i / 11 * 6.283 + t; return [C[0] + Math.cos(a) * r * (1 - w + (i * 7 % 3) * w), C[1] + Math.sin(a) * r * (1 - w + (i * 5 % 3) * w)]; });
	KEEP = (x, y) => Math.hypot(x - C[0], y - C[1]) > 152 && x > 26 && x < 676 && y > 26 && y < 616 && Math.hypot(x - CAMP[0], y - CAMP[1]) > 46 && !(x < 480 && y < 80);
	ground("#7f8f63", ["#76865b", "#8a996c", "#8b8468"]);
	for (let i = 0; i < 80; i++) { const a = rnd() * 6.283, d = 120 + rnd() * 110; put(blob(C[0] + Math.cos(a) * d, C[1] + Math.sin(a) * d, 18 + rnd() * 18, ["#9a9480", "#8c8876"][i % 2], 0.2, 'opacity="0.5"')); }
	// Its shadow runs right off the map
	put(`<path d="M${X(C[0] - 84)} ${Y(C[1] - 92)}L${X(C[0] + 92)} ${Y(C[1] + 84)}L${X(760)} ${Y(-30)}L${X(690)} ${Y(-90)}Z" fill="#2b2f3a" opacity="0.28"/>`);
	row(LANES, 3.8, "#5f5646", "#a39a86"); row([SOUTH], 4.6, "#5f4a30", "#b59a6e"); row([LOOP, WEST], 6.2, "#5f5646", "#b5ac98");
	// Builders' Town: the empty houses of the people who built it
	const STONE = ["#8d8a84", "#7c7a78", "#9a958a", "#86807a"]; const size = () => [8 + rnd() * 5, 6.4 + rnd() * 2.2];
	houses(1, 0.6, 0.95, 0.013, size, STONE, 0.9); houses(3, 0.08, 0.92, 0.035, size, STONE); houses(4, 0.08, 0.92, 0.035, size, STONE); houses(5, 0.08, 0.92, 0.035, size, STONE);
	check("tower land");
	for (const b of B) { roof(b); if (rnd() < 0.55) put(at(b.x, b.y, b.r, `<path d="M${-b.w * 0.5 * S} ${-b.h * 0.5 * S}L${b.w * 0.1 * S} ${-b.h * 0.5 * S}L${-b.w * 0.06 * S} ${-b.h * 0.05 * S}L${-b.w * 0.3 * S} ${b.h * 0.14 * S}L${-b.w * 0.5 * S} ${-b.h * 0.1 * S}Z" fill="#3a362f" ${INK}/>`)); }
	// The tower from above: feet like walls, then step on step, the hole in its side, the pieces at the top
	for (let i = 0; i < 9; i++) { const a = i * 0.698 + 0.35; put(at(C[0] + Math.cos(a) * 132, C[1] + Math.sin(a) * 132, deg(a), R(46, 20, "#6f6b7a") + R(46, 9, "#8a8596", "") + R(8, 24, "#5d5968", INK, 21))); }
	[[138, "#57536a"], [124, "#6d6982"], [112, "#7f7a95"], [98, "#6a6680"], [92, "#8a85a0"], [80, "#716c88"], [70, "#938eaa"], [58, "#7a7592"], [50, "#4a4660"]].forEach(([r, c], k) => put(`<path d="${shape(ring(r, 0.015, k * 0.09))}" fill="${c}" stroke="#2b2735" stroke-width="3"/>`));
	for (let i = 0; i < 70; i++) { const a = rnd() * 6.283, d = 58 + rnd() * 76; put(circ(C[0] + Math.cos(a) * d, C[1] + Math.sin(a) * d, 1.3, i % 3 ? "#7fd4ff" : "#ffd76a", 'opacity="0.9"')); }
	put(circ(...C, 36, "#7fd4ff", 'opacity="0.35"'), circ(...C, 20, "#bfefff", 'opacity="0.6"')); for (const [x, , w] of PIECES) put(at(C[0] + x * 0.9, C[1] + (w * 1.7 - 46), x * 3, R(w * 0.9, w * 0.7, "#9c97b4"))); put(circ(...C, 14, "#f2c14e", INK), circ(...C, 8, "#fff6d8", INK));
	put(at(226, 300, 0, R(16, 26, "#2b2735") + R(9, 18, "#7fd4ff", "")));
	// The wooden stair somebody began: it stops after 60 metres
	for (let i = 0; i < 9; i++) put(at(258 + i * 8.5, 176 - i * 5, -30, R(10, 7, i % 2 ? "#a9773f" : "#8a5f34"))); put(at(335, 130, -30, R(9, 7, "none", 'stroke="#b3262e" stroke-width="4" stroke-dasharray="6 5"')));
	// Climbers' Camp
	put(blob(...CAMP, 40, "#b59a6e", 0.08), circ(96, 318, 4.4, "#57432f"), circ(96, 318, 2.8, "#ff8c2a"), circ(96, 318, 1.4, "#ffd76a")); for (const [x, y, r, c] of [[76, 298, 30, "#c9524a"], [118, 336, -40, "#4f7fb5"], [72, 334, 100, "#d9a13e"], [100, 348, 170, "#5f9a5a"], [64, 316, 70, "#8a5fb0"]]) put(at(x, y, r, R(13, 10, c) + `<path d="M${-6.5 * S} 0H${6.5 * S}" stroke="#2b2116" stroke-width="3"/>`)); put(at(122, 306, 0, R(12, 8, "#8a5f34") + R(12, 3, "#e9d6a4")), sign(134, 278), rect(48, 276, 9, 5, 12, "#b3262e"), rect(60, 280, 9, 5, 12, "#4a6a8a"));
	// Pieces that fell off, big as houses
	for (const [x, y, r] of [[470, 560, 17], [420, 590, 11], [520, 530, 12], [558, 580, 20], [610, 520, 14], [390, 548, 8], [500, 600, 9], [140, 540, 15], [90, 560, 9], [190, 560, 10], [200, 130, 14], [150, 90, 10], [250, 60, 12], [440, 40, 9], [60, 130, 9]]) put(circ(x, y, r * 1.5, "#6f6a58", 'opacity="0.5"'), circ(x + 2, y + 4, r, "#20242c", 'opacity="0.35"'), rock(x, y, r, "#8a85a0"), circ(x + r * 0.2, y - r * 0.1, r * 0.16, "#7fd4ff", 'opacity="0.8"'));
	const T = []; for (let i = 0; i < 4000 && T.length < 300; i++) { const x = rnd() * WM, y = rnd() * HM, r = 4 + rnd() * 3, edge = Math.min(x, y, WM - x, HM - y); if (ROADS.every(([l, h]) => near(l, x, y) > h + r + 1) && !B.some(b => within(b, x, y, r)) && Math.hypot(x - C[0], y - C[1]) > 172 && Math.hypot(x - CAMP[0], y - CAMP[1]) > 48 + r && (edge < 34 || (x < 250 && rnd() < 0.4))) T.push([x, y, r, ["#4f6f45", "#5a7a4c", "#45653f"]]); } for (const t of T.sort((a, b) => a[1] - b[1])) put(tree(...t));
	rim(230, 14, ["#8d897f", "#7d7a72", "#9a968a"], (x, y) => ROADS.every(([l]) => near(l, x, y) > 13), [5, 5]);
	const F = [[120, 190, 6, "easy"], [60, 480, 6, "easy"], [210, 90, 5, "easy"], [160, 500, 5, "medium"], [612, 260, 6, "medium"], [640, 400, 6, "medium"], [560, 140, 6, "medium"], [470, 100, 5, "medium"], [430, 552, 4, "hard"], [580, 540, 4, "hard"]]; F.forEach(f => count(...f)); console.log("outside:", F.reduce((a, f) => a + f[2], 0));
	frame();
	label(360, 384, "The Tower of Bazel", "1800 metres tall, 380 wide", 34); label(206, 330, "the door", "", 19); label(96, 372, "Climbers' Camp", "people who gave up: beds, a shop", 22); label(614, 178, "Builders' Town", "empty; stone guards", 25); label(516, 576, "The Stone Field", "what fell off the tower", 24); label(300, 120, "the wooden stair", "it stops after 60 metres", 18, "end"); label(590, 40, "the shadow", "", 18);
	way(16, 222, "&#8592; the Mana Well", "start"); way(276, 620, "&#8595; the Gnomes", "start");
	panel("The Tower of Bazel", [[dash("#5f5646", 24) + dash("#b5ac98", 19), "Road (you can drive)"], [dash("#5f4a30", 18) + dash("#b59a6e", 14), "Forest path to the Gnomes"], ['<circle cx="28" r="20" fill="#57536a" stroke="#2b2735" stroke-width="2"/><circle cx="28" r="14" fill="#7f7a95"/><circle cx="28" r="7" fill="#bfefff"/>', "The tower"], ['<rect x="8" y="-12" width="40" height="24" fill="#8d8a84" stroke="#2b2116" stroke-width="2"/><path d="M8 -12H32L24 0L8 4Z" fill="#3a362f"/>', "Broken houses"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#8a85a0" stroke="#3a362f" stroke-width="2"/>', "Fallen pieces, some still glow"], [dash("#2b2f3a", 24, 'opacity="0.35"'), "Its shadow; it moves with the sun"]], "Who's there (how many)", [["easy", "Easy: jackdaws, boars"], ["medium", "Medium: stone guards"], ["hard", "Hard: big stone guards"]], "tower_map.svg");
	console.log("land", W, H);
}

// ============================================ The tower inside ============================================
{
	const w = 2000, h = 2640, s = [], cx = 640, sx = x => cx + x * 3.2, sy = m => 2470 - m * 1.86; let sd = 11; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	const f = n => (+n).toFixed(1), P = a => "M" + a.map(([x, y]) => f(sx(x)) + " " + f(sy(y))).join("L") + "Z", IN = 'stroke="#1c1828" stroke-width="4" stroke-linejoin="round"';
	s.push(`<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#161338"/><stop offset="0.28" stop-color="#3d4a8a"/><stop offset="0.62" stop-color="#7fb0d8"/><stop offset="1" stop-color="#d8e8ee"/></linearGradient><clipPath id="c"><rect x="40" y="40" width="1240" height="2560" rx="40"/></clipPath><clipPath id="t"><path d="${P([...SHAPE.map(([m, a]) => [-a + 7, m]), ...[...SHAPE].reverse().map(([m, a]) => [a - 7, m])])}"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><g clip-path="url(#c)"><rect width="${w}" height="${h}" fill="url(#s)"/>`);
	for (let i = 0; i < 130; i++) s.push(`<circle cx="${f(40 + rr() * 1240)}" cy="${f(40 + rr() * 560)}" r="${f(0.8 + rr() * 2)}" fill="#fff" opacity="${f(0.4 + rr() * 0.6)}"/>`);
	const cloud = (x, y, k, o = 0.9) => s.push(`<g fill="#f4f8fc" opacity="${o}"><ellipse cx="${x}" cy="${y}" rx="${120 * k}" ry="${26 * k}"/><circle cx="${x - 46 * k}" cy="${y - 16 * k}" r="${34 * k}"/><circle cx="${x + 6 * k}" cy="${y - 30 * k}" r="${44 * k}"/><circle cx="${x + 56 * k}" cy="${y - 14 * k}" r="${30 * k}"/></g>`);
	cloud(150, sy(700), 1.2); cloud(1130, sy(650), 1.3); cloud(220, sy(610), 0.9, 0.7); cloud(1190, sy(760), 0.8, 0.7); cloud(130, sy(420), 0.7, 0.6); cloud(1180, sy(330), 0.8, 0.5);
	s.push(`<path d="M0 ${sy(0)}H1300V${h}H0Z" fill="#6f8a55" stroke="#2b2116" stroke-width="4"/>`);
	// The outside, then the rooms
	for (const [a, b] of [[-200, -118], [200, 118]]) s.push(`<path d="${P([[a, 0], [b, 130], [b * 0.9, 0]])}" fill="#57536a" ${IN}/>`);
	s.push(`<path d="${P([...SHAPE.map(([m, a]) => [-a, m]), ...[...SHAPE].reverse().map(([m, a]) => [a, m])])}" fill="#6d6982" ${IN}/><g clip-path="url(#t)">`);
	const ROOMS = [[0, 146, "#3a3650"], [146, 295, "#4a3a2c"], [295, 446, "#2c4a60"], [446, 595, "#35573c"], [595, 765, "#7f9fc4"], [765, 900, "#100e18"]];
	for (const [a, b, c] of ROOMS) s.push(`<rect x="${sx(-140)}" y="${f(sy(b - 4))}" width="${280 * 3.2}" height="${f((b - a - 8) * 1.86)}" fill="${c}"/>`);
	const led = (x, m, wd, c = "#a39cc0") => s.push(`<rect x="${f(sx(x - wd / 2))}" y="${f(sy(m))}" width="${f(wd * 3.2)}" height="11" rx="3" fill="${c}" ${IN}/>`);
	const PATH = [];
	// 1. The Hall of No Stairs: a few steps that go nowhere
	const L1 = [[-88, 22, 34], [-46, 44, 26], [4, 36, 24], [50, 60, 28], [84, 88, 26], [40, 108, 24], [-14, 94, 26], [-60, 116, 30]]; L1.forEach(a => led(...a)); s.push(`<path d="M${f(sx(60))} ${f(sy(4))}h26v-14h26v-14h26v-14h26v-14h26v56Z" fill="#8a85a0" ${IN}/>`);
	// 2. The Clockwork
	const gear = (x, m, r, c) => { const X0 = sx(x), y0 = sy(m); let d = ""; for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283, k = i % 2 ? r : r * 0.84; d += (i ? "L" : "M") + f(X0 + Math.cos(a) * k) + " " + f(y0 + Math.sin(a) * k) + "L" + f(X0 + Math.cos(a + 0.2) * k) + " " + f(y0 + Math.sin(a + 0.2) * k); } s.push(`<path d="${d}Z" fill="${c}" ${IN}/><circle cx="${f(X0)}" cy="${f(y0)}" r="${f(r * 0.5)}" fill="#4a3a2c" ${IN}/><circle cx="${f(X0)}" cy="${f(y0)}" r="${f(r * 0.2)}" fill="${c}" ${IN}/>`); };
	const L2 = [[-56, 178], [-2, 200], [48, 186], [62, 236], [4, 258], [-50, 244]]; L2.forEach(([x, m], i) => gear(x, m, [64, 52, 46, 60, 48, 56][i], ["#c9973e", "#a8743a", "#d9b04e"][i % 3]));
	// 3. The Glass Halls
	for (const x of [-62, -22, 20, 58]) s.push(`<rect x="${f(sx(x))}" y="${f(sy(440))}" width="9" height="${f(140 * 1.86)}" fill="#bfefff" opacity="0.65" stroke="#eafaff" stroke-width="2"/>`);
	const L3 = [[-76, 318, 20], [-40, 334, 20], [0, 352, 20], [40, 338, 20], [72, 366, 16], [40, 390, 20], [0, 406, 20], [-42, 420, 22]]; L3.forEach(a => led(...a, "#d8f3ff"));
	// 4. Bazel's Garden
	s.push(`<path d="M${f(sx(-90))} ${f(sy(462))}Q${f(sx(-20))} ${f(sy(474))} ${f(sx(90))} ${f(sy(460))}V${f(sy(446))}H${f(sx(-90))}Z" fill="#5f9a4a" ${IN}/>`); const tr = (x, m, r, c) => s.push(`<path d="M${f(sx(x))} ${f(sy(m))}v${-r * 1.5}" stroke="#6b4526" stroke-width="${f(r * 0.3)}"/><circle cx="${f(sx(x))}" cy="${f(sy(m) - r * 2)}" r="${r}" fill="${c}" ${IN}/><circle cx="${f(sx(x) - r * 0.3)}" cy="${f(sy(m) - r * 2.3)}" r="${f(r * 0.4)}" fill="#fff" opacity="0.18"/>`); tr(-54, 466, 40, "#3f8f5a"); tr(52, 464, 34, "#b06fc4"); tr(70, 462, 24, "#3f8f5a"); for (const [x, c] of [[-22, "#c9524a"], [8, "#4f7fb5"], [30, "#d9a13e"]]) s.push(`<path d="M${f(sx(x)) - 30} ${f(sy(466))}L${f(sx(x))} ${f(sy(466) - 46)}L${f(+sx(x) + 30)} ${f(sy(466))}Z" fill="${c}" ${IN}/>`); s.push(`<circle cx="${f(sx(-6))}" cy="${f(sy(466) - 10)}" r="9" fill="#ff8c2a"/>`); const L4 = [[-50, 520, 24], [0, 538, 24], [42, 560, 24], [-6, 576, 26]]; L4.forEach(a => led(...a, "#86b45a"));
	// 5. The Open Side: half the wall is gone
	const L5 = [[-44, 622, 20], [20, 634, 18], [52, 664, 22], [4, 690, 18], [-38, 712, 20], [14, 736, 20]];
	s.push("</g>", `<path d="M${f(sx(40))} ${f(sy(612))}L${f(sx(64))} ${f(sy(606))}L${f(sx(78))} ${f(sy(606))}V${f(sy(752))}L${f(sx(60))} ${f(sy(748))}L${f(sx(36))} ${f(sy(724))}L${f(sx(52))} ${f(sy(700))}L${f(sx(30))} ${f(sy(672))}L${f(sx(48))} ${f(sy(640))}Z" fill="#8fb2d8"/>`); L5.forEach(a => led(...a)); led(92, 650, 20); led(98, 700, 16); cloud(sx(86), sy(676), 0.8, 0.85); cloud(sx(-70), sy(640), 0.5, 0.7);
	// 6. The Dark: small lights
	const L6 = [[-34, 786, 18], [12, 800, 16], [38, 826, 16], [-4, 846, 16], [-34, 866, 18], [6, 884, 20]]; for (const [x, m] of L6) s.push(`<circle cx="${f(sx(x))}" cy="${f(sy(m + 8))}" r="34" fill="#ffd76a" opacity="0.13"/><circle cx="${f(sx(x))}" cy="${f(sy(m + 8))}" r="4" fill="#ffd76a"/>`); L6.forEach(a => led(...a, "#3a3650")); for (const [x, m] of [[24, 812], [-22, 832], [30, 862], [-16, 888]]) s.push(`<circle cx="${f(sx(x))}" cy="${f(sy(m))}" r="4" fill="#ff5a6a"/><circle cx="${f(sx(x) + 13)}" cy="${f(sy(m))}" r="4" fill="#ff5a6a"/>`);
	// 7. The Broken Crown, 8. the top
	s.push(`<path d="M${f(sx(-18))} ${f(sy(902))}L${f(sx(-6))} ${f(sy(1200))}H${f(sx(6))}L${f(sx(18))} ${f(sy(902))}Z" fill="#9fe3ff" opacity="0.35"/>`);
	for (const [x, m, wd, t] of PIECES) s.push(`<path d="${P([[x - wd, m + t / 2], [x + wd * 0.9, m + t / 2], [x + wd, m + t * 0.1], [x + wd * 0.4, m - t / 2], [x - wd * 0.3, m - t * 0.3], [x - wd * 0.9, m - t * 0.1]])}" fill="#7f7a95" ${IN}/><rect x="${f(sx(x) - 6)}" y="${f(sy(m + t * 0.3))}" width="12" height="22" rx="6" fill="#7fd4ff"/>`);
	const L7 = PIECES.map(([x, m, , t]) => [x, m + t / 2]);
	s.push(`<path d="${P([...TOP.map(([m, a]) => [-a, m]), ...[...TOP].reverse().map(([m, a]) => [a, m]), [10, 1104], [-8, 1100]])}" fill="#8a85a0" ${IN}/><rect x="${f(sx(-9))}" y="${f(sy(1160))}" width="${f(18 * 3.2)}" height="${f(26 * 1.86)}" rx="20" fill="#fff3c0" ${IN}/><path d="M${cx - 12} ${f(sy(1146))}h24v26h-24Z" fill="#f2e2b0" stroke="#8a6a2e" stroke-width="3"/><path d="M${f(sx(0))} ${f(sy(1200))}V90" stroke="#bfefff" stroke-width="10" opacity="0.7"/><circle cx="${cx}" cy="${f(sy(1200))}" r="11" fill="#eafaff"/>`);
	const bx = sx(62), by2 = sy(985); s.push(`<path d="M${f(bx - 26)} ${f(by2 + 54)}L${f(bx - 20)} ${f(by2)}Q${f(bx)} ${f(by2 - 30)} ${f(bx + 20)} ${f(by2)}L${f(bx + 26)} ${f(by2 + 54)}Z" fill="#2c2f6a" ${IN}/><circle cx="${f(bx)}" cy="${f(by2 - 14)}" r="13" fill="#0d0b1a"/><circle cx="${f(bx - 5)}" cy="${f(by2 - 15)}" r="3" fill="#7fd4ff"/><circle cx="${f(bx + 5)}" cy="${f(by2 - 15)}" r="3" fill="#7fd4ff"/><path d="M${f(bx - 20)} ${f(by2 - 20)}L${f(bx + 6)} ${f(by2 - 74)}L${f(bx + 20)} ${f(by2 - 20)}Z" fill="#2c2f6a" ${IN}/><path transform="translate(${f(bx)} ${f(by2 - 92)})" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/>`);
	// Your way up: jump by jump
	const way2 = [[-120, 6], ...L1.map(a => [a[0], a[1] + 6]), ...L2.map(([x, m]) => [x, m + 26]), ...L3.map(a => [a[0], a[1] + 6]), [-10, 470], ...L4.map(a => [a[0], a[1] + 6]), ...L5.map(a => [a[0], a[1] + 6]), ...L6.map(a => [a[0], a[1] + 6]), ...L7, [0, 1142]];
	for (let i = 1; i < way2.length; i++) { const [a, b] = way2[i - 1], [c, d] = way2[i], mx = (sx(a) + sx(c)) / 2, my = (sy(b) + sy(d)) / 2 - 26; s.push(`<path d="M${f(sx(a))} ${f(sy(b))}Q${f(mx)} ${f(my)} ${f(sx(c))} ${f(sy(d))}" fill="none" stroke="#7fe0ff" stroke-width="4" stroke-dasharray="3 10" stroke-linecap="round"/><circle cx="${f(sx(c))}" cy="${f(sy(d))}" r="7" fill="#7fe0ff" stroke="#fff" stroke-width="2"/>`); } console.log("jumps drawn:", way2.length - 1);
	// The pages of the scroll, the blink stones, how many live where
	for (const [x, m] of [[-92, 8], [-58, 303], [-30, 602]]) s.push(`<g transform="translate(${f(sx(x) - 34)} ${f(sy(m) - 22)}) rotate(-10)"><rect x="-13" y="-16" width="26" height="32" fill="#fff3c0" stroke="#8a6a2e" stroke-width="3"/><path d="M-7 -8H7M-7 -1H7M-7 6H3" stroke="#8a6a2e" stroke-width="2"/></g>`);
	for (const [x, m] of [[104, 4], [76, 150], [78, 299], [64, 462], [-58, 600], [-46, 768], [-34, 902]]) s.push(`<g transform="translate(${f(sx(x))} ${f(sy(m))})"><ellipse rx="26" ry="7" fill="#3f7fe0" stroke="#bfefff" stroke-width="3"/><path d="M-9 -6L0 -38L9 -6Z" fill="#7fd4ff" stroke="#2c2f6a" stroke-width="3"/></g>`);
	const cnt = (x, m, n, l) => s.push(`<g transform="translate(${f(sx(x))} ${f(sy(m))})"><circle r="19" fill="${LEVEL[l]}" stroke="#fff" stroke-width="3"/><text y="6" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${n}</text></g>`); const F = [[20, 78, 4, "easy"], [-20, 224, 8, "easy"], [34, 212, 4, "medium"], [-20, 376, 8, "medium"], [-20, 666, 8, "medium"], [18, 866, 10, "medium"], [-20, 820, 4, "hard"]]; F.forEach(a => cnt(...a)); console.log("inside:", F.reduce((a, b) => a + b[2], 0));
	// To compare: a house, the Academy
	s.push(`<rect x="1150" y="${f(sy(5))}" width="16" height="10" fill="#b5562f" ${IN}/><path d="M1146 ${f(sy(5))}L1158 ${f(sy(10))}L1170 ${f(sy(5))}Z" fill="#8f3f2a" ${IN}/><path d="M1200 ${f(sy(0))}V${f(sy(40))}H1207V${f(sy(30))}H1215V${f(sy(67))}H1226V${f(sy(30))}H1234V${f(sy(47))}H1241V${f(sy(0))}Z" fill="#4f4a80" ${IN}/>`);
	s.push("</g>", `<rect x="40" y="40" width="1240" height="2560" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`);
	const tt = (x, y, t, z = 18, e = "middle") => s.push(`<text x="${x}" y="${y}" font-size="${z}" font-weight="600" text-anchor="${e}" ${HALO}>${t}</text>`); tt(1161, sy(0) + 44, "a house"); tt(1222, sy(0) + 70, "the Academy"); tt(sx(-150), sy(0) + 44, "the door", 22);
	for (let m = 0; m <= 1800; m += 150) s.push(`<path d="M1280 ${f(sy(m / KH))}h${m % 300 ? 10 : 18}" stroke="#2b2116" stroke-width="3"/>${m % 300 ? "" : `<text x="1304" y="${f(sy(m / KH) + 6)}" font-size="18">${m} m</text>`}`);
	const IDX = [[1166, "8. The top", "The old scroll of Bazel. From now on you can teleport|everywhere in the world. Then: jump off, and teleport|just before you hit the ground."], [1010, "7. The Broken Crown", "Pieces that float round a beam of mana. The boss:|Bazel's Shadow, who teleports just like you."], [832, "6. The Dark", "You can only go where you see. Light the ledges|with your magic, or find the lamps."], [680, "5. The Open Side", "The wall is gone and you're in the clouds, in the wind.|Page three: 25 metres far, and in mid-air."], [520, "4. Bazel's Garden", "Safe. Wizards who got stuck here years ago, with beds,|a shop and a balcony with the best view so far."], [370, "3. The Glass Halls", "You see where you want to go, but you can't walk there.|Page two: teleport through glass."], [222, "2. The Clockwork", "Ledges on gears that turn. Jump at the right moment."], [78, "1. The Hall of No Stairs", "Bazel never built stairs. Page one lies by the door:|teleport yourself, 15 metres, only in this tower."]];
	s.push(`<text x="1390" y="112" font-size="46" font-weight="800">Inside the tower</text><text x="1392" y="146" font-size="21">1800 metres; drawn about twice as wide as it is</text>`);
	for (const [m, t, u] of IDX) { const y = Math.max(230, sy(m)); s.push(`<text x="1390" y="${f(y)}" font-size="31" font-weight="700">${t}</text>${u.split("|").map((l, i) => `<text x="1390" y="${f(y + 32 + i * 26)}" font-size="21">${l}</text>`).join("")}`); }
	s.push(`<g transform="translate(1390 2440)"><path d="M0 0H50" stroke="#2fa8d8" stroke-width="5" stroke-dasharray="3 10" stroke-linecap="round"/><circle cx="56" r="8" fill="#7fe0ff" stroke="#2c2f6a" stroke-width="2"/><text x="84" y="7" font-size="21">The way up (only some of the jumps)</text><g transform="translate(30 52)"><ellipse rx="26" ry="7" fill="#3f7fe0" stroke="#2c2f6a" stroke-width="2"/><path d="M-9 -6L0 -34L9 -6Z" fill="#7fd4ff" stroke="#2c2f6a" stroke-width="3"/></g><text x="84" y="52" font-size="21">Blink stone: to the next floor, or back to this one</text><g transform="translate(30 98)"><rect x="-12" y="-15" width="24" height="30" fill="#fff3c0" stroke="#8a6a2e" stroke-width="3"/></g><text x="84" y="104" font-size="21">A page of the scroll: you can do more</text></g>`);
	fs.writeFileSync(path.join(__dirname, "../docs/tower_inside.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}

// ============================================ What you see from far away (the game's own camera: 75 degrees) ============================================
{
	const pw = 1120, ph = 630, w = pw * 2 + 120, h = ph * 2 + 270, FOC = ph / 2 / Math.tan(37.5 / 57.2958), s = []; let sd = 3; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647, f = n => (+n).toFixed(1);
	s.push(`<rect width="${w}" height="${h}" fill="#f2e8d0"/><text x="50" y="84" font-size="46" font-weight="800">What you see of the tower</text><text x="52" y="120" font-size="21">Real size on your screen: the game's camera, the real distances on the world map, a tower of 1800 metres.</text>`);
	const VIEWS = [["Smalltowne", 2840, 5, ["#8fc4e8", "#e4eef0"], "#6f9a55", "houses"], ["The City, from the wall", 2500, 8, ["#e8955f", "#f6d9a0"], "#8a7a55", "wall"], ["Wizard Town, at midnight", 1520, 18, ["#0d0a26", "#3a2a66"], "#2a2148", "cones"], ["The Mana Well, looking up", 860, 34, ["#6fa8d8", "#d8e8ee"], "#5f8a55", "stones"]];
	VIEWS.forEach(([name, dist, pitch, sky, land, fg], n) => {
		const ox = 50 + (n % 2) * (pw + 20), oy = 150 + (n >> 1) * (ph + 50), p = pitch / 57.2958, night = n === 2, dusk = n === 1;
		const pr = (x, m, d = dist) => { x *= KW; m *= KH; const z = d * Math.cos(p) + m * Math.sin(p), y = m * Math.cos(p) - d * Math.sin(p); return [ox + pw * 0.56 + FOC * x / z, oy + ph / 2 - FOC * y / z]; }, P = a => "M" + a.map(([x, m]) => pr(x, m).map(f).join(" ")).join("L") + "Z", hor = pr(0, 0, 1e6)[1];
		s.push(`<defs><linearGradient id="g${n}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${sky[0]}"/><stop offset="1" stop-color="${sky[1]}"/></linearGradient><clipPath id="v${n}"><rect x="${ox}" y="${oy}" width="${pw}" height="${ph}" rx="26"/></clipPath><linearGradient id="h${n}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${night ? "#5a5490" : dusk ? "#6a5068" : "#6d6f92"}"/><stop offset="1" stop-color="${night ? "#4a3f78" : dusk ? "#b98a78" : "#9fb0c4"}"/></linearGradient></defs><g clip-path="url(#v${n})"><rect x="${ox}" y="${oy}" width="${pw}" height="${ph}" fill="url(#g${n})"/>`);
		if (night) for (let i = 0; i < 170; i++) s.push(`<circle cx="${f(ox + rr() * pw)}" cy="${f(oy + rr() * ph * 0.8)}" r="${f(0.6 + rr() * 1.5)}" fill="#fff"/>`);
		const k = FOC / dist, cl = (x, m, r, o) => { const [a, b] = pr(x, m); s.push(`<g fill="${night ? "#8a84c4" : dusk ? "#f9c9a0" : "#fff"}" opacity="${o}"><ellipse cx="${f(a)}" cy="${f(b)}" rx="${f(r * k)}" ry="${f(r * 0.17 * k)}"/><ellipse cx="${f(a + r * 0.25 * k)}" cy="${f(b - r * 0.1 * k)}" rx="${f(r * 0.5 * k)}" ry="${f(r * 0.2 * k)}"/></g>`); };
		// Hills behind it
		const hill = (m, d, c, sdx) => { let q = `M${ox} ${oy + ph}`; for (let i = 0; i <= 28; i++) { const x = ox + pw * i / 28, t = m * (0.55 + 0.45 * Math.sin(i * 0.9 + sdx) * Math.sin(i * 0.37 + sdx * 2)); q += `L${f(x)} ${f(pr(0, t, d)[1])}`; } s.push(`<path d="${q}L${ox + pw} ${oy + ph}Z" fill="${c}"/>`); };
		hill(dist * 0.06, dist * 1.4, night ? "#2f2560" : dusk ? "#b08078" : "#9db8c8", 1);
		cl(-420, 640, 420, 0.5); cl(520, 760, 380, 0.5);
		// The beam and the tower
		const [bx, b0] = pr(0, 1200), [, b1] = pr(0, 1650); s.push(`<path d="M${f(bx - 3 - 8 * k)} ${f(b0)}L${f(bx - 1)} ${f(b1)}h2L${f(bx + 3 + 8 * k)} ${f(b0)}Z" fill="${night ? "#9fe3ff" : "#eafaff"}" opacity="0.75"/>`);
		for (const [a, b] of [[-200, -118], [200, 118]]) s.push(`<path d="${P([[a, 0], [b, 130], [b * 0.9, 0]])}" fill="url(#h${n})"/>`);
		s.push(`<path d="${P([...SHAPE.map(([m, a]) => [-a, m]), ...[...SHAPE].reverse().map(([m, a]) => [a, m])])}" fill="url(#h${n})"/>`); for (const [m, a] of SHAPE.filter((q, i) => i && SHAPE[i - 1][0] === q[0] && q[1] > SHAPE[i - 1][1])) s.push(`<path d="M${pr(-a, m).map(f).join(" ")}L${pr(a, m).map(f).join(" ")}" stroke="${night ? "#2a2148" : "#4f4a66"}" stroke-width="${f(Math.max(1, 5 * k))}" opacity="0.7"/>`);
		s.push(`<path d="${P([...SHAPE.filter(q => q[0] < 901).map(([m, a]) => [a * 0.35, m]), ...[...SHAPE].reverse().map(([m, a]) => [a, m])])}" fill="#1c1838" opacity="0.2"/><path d="${P([[-16, 902], [-5, 1190], [5, 1190], [16, 902]])}" fill="#9fe3ff" opacity="0.6"/>`);
		for (const [x, m, wd, t] of PIECES) s.push(`<path d="${P([[x - wd, m + t / 2], [x + wd * 0.9, m + t / 2], [x + wd, m + t * 0.1], [x + wd * 0.4, m - t / 2], [x - wd * 0.3, m - t * 0.3], [x - wd * 0.9, m - t * 0.1]])}" fill="${night ? "#5a5490" : dusk ? "#6a5068" : "#6d6f92"}"/>`);
		s.push(`<path d="${P([...TOP.map(([m, a]) => [-a, m]), ...[...TOP].reverse().map(([m, a]) => [a, m])])}" fill="${night ? "#5a5490" : dusk ? "#6a5068" : "#6d6f92"}"/>`);
		for (let i = 0; i < 90; i++) { const m = 30 + rr() * 850, a = half(m) * (rr() * 1.7 - 0.85), [x, y] = pr(a, m); s.push(`<rect x="${f(x)}" y="${f(y)}" width="${f(Math.max(1, 5 * k))}" height="${f(Math.max(1.4, 10 * k))}" fill="${i % 3 ? "#9fe3ff" : "#ffd76a"}" opacity="${night || dusk ? 0.95 : 0.6}"/>`); }
		cl(-60, 655, 230, night ? 0.55 : 0.85); cl(130, 610, 190, night ? 0.5 : 0.8); cl(20, 450, 120, 0.35);
		// The land before it
		if (n < 3) hill(dist * 0.028, dist * 0.6, night ? "#221a48" : dusk ? "#8f6a5f" : "#7fa07a", 4); s.push(`<rect x="${ox}" y="${f(hor)}" width="${pw}" height="${ph}" fill="${land}"/>`);
		const B0 = oy + ph, box = (x, y, a, b, c) => `<rect x="${f(x)}" y="${f(y)}" width="${f(a)}" height="${f(b)}" fill="${c}" stroke="#1c1828" stroke-width="3"/>`;
		if (fg === "houses") { s.push(`<path d="M${ox + 380} ${B0}Q${ox + 560} ${hor + 130} ${ox + 600} ${f(hor)}h26Q${ox + 690} ${hor + 130} ${ox + 760} ${B0}Z" fill="#c9a870"/>`); for (const [x, a, b, c] of [[40, 190, 130, "#b5562f"], [250, 120, 84, "#8a5a3a"], [840, 170, 110, "#a8482c"], [1010, 150, 140, "#7a5a3a"]]) s.push(box(ox + x, hor + 90 - b, a, b, "#e2cfa4"), `<path d="M${ox + x - 16} ${f(hor + 92 - b)}L${ox + x + a / 2} ${f(hor + 92 - b * 1.75)}L${ox + x + a + 16} ${f(hor + 92 - b)}Z" fill="${c}" stroke="#1c1828" stroke-width="3"/>`, box(ox + x + a * 0.4, hor + 90 - b * 0.5, a * 0.18, b * 0.5, "#6b4526")); }
		if (fg === "wall") for (let i = 0; i < 15; i++) s.push(box(ox + i * 80 - 10, B0 - 168, 52, 70, "#7f7468"), i ? "" : box(ox - 20, B0 - 110, pw + 60, 130, "#8f8476"));
		if (fg === "cones") for (const [x, a, b, c] of [[30, 120, 170, "#b5562f"], [190, 90, 120, "#5f4a9a"], [300, 110, 90, "#6f4f9f"], [850, 100, 140, "#2f7f72"], [980, 120, 190, "#5f4a9a"]]) s.push(box(ox + x, hor + 70 - b, a, b + 60, "#3a3466"), `<path d="M${ox + x - 18} ${f(hor + 70 - b)}Q${ox + x + a * 0.4} ${f(hor + 60 - b * 1.2)} ${ox + x + a / 2} ${f(hor + 70 - b * 1.9)}Q${ox + x + a * 0.6} ${f(hor + 60 - b * 1.2)} ${ox + x + a + 18} ${f(hor + 70 - b)}Z" fill="${c}" stroke="#0d0a1a" stroke-width="3"/><rect x="${ox + x + a * 0.36}" y="${f(hor + 94 - b)}" width="${a * 0.28}" height="34" rx="12" fill="${x % 60 ? "#54f0a0" : "#ffd76a"}"/>`);
		if (fg === "stones") { s.push(`<path d="M${ox + 470} ${B0}Q${ox + 600} ${hor + 60} ${ox + 622} ${f(hor)}h14Q${ox + 660} ${hor + 60} ${ox + 800} ${B0}Z" fill="#c9a870"/>`); for (const [x, a, b] of [[60, 80, 190], [230, 60, 130], [900, 70, 150], [1010, 84, 210]]) s.push(`<path d="M${ox + x} ${B0}L${ox + x + 8} ${B0 - b}L${ox + x + a - 12} ${B0 - b - 14}L${ox + x + a} ${B0}Z" fill="#6f7388" stroke="#1c1828" stroke-width="3"/><path d="M${ox + x + a * 0.4} ${B0 - b * 0.7}v26m-10 -13h20" stroke="#7fe0ff" stroke-width="4"/>`); }
		s.push("</g>", `<rect x="${ox}" y="${oy}" width="${pw}" height="${ph}" rx="26" fill="none" stroke="#2b2116" stroke-width="5"/><text x="${ox + 26}" y="${oy + 46}" font-size="28" font-weight="700" ${HALO}>${name}</text><text x="${ox + 26}" y="${oy + 74}" font-size="19" ${HALO}>${(dist / 1000).toFixed(1)} km away</text>`);
	});
	fs.writeFileSync(path.join(__dirname, "../docs/tower_views.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`); console.log("views", w, h);
}
