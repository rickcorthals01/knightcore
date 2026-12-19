// Draws docs/kings_keep_map.svg (720 x 520 m, north is up) and kings_keep_inside.svg (GDD 48.17).
// x and y are the world x - 180 and z + 5340.   node tools/draw_keep_maps.js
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

// ============================================ King's Keep from above ============================================
{
	start(2, 720, 520, 57);
	const CX = 494, CY = 274, RT = 19.8, ca = Math.cos(RT / 57.2958), sa = Math.sin(RT / 57.2958), p = (u, v) => [CX + ca * u - sa * v, CY + sa * u + ca * v];  // u: to the City, v: to its right
	const EDGE = y => 519.5 + (735 - y) * 0.36;  // the City's edge
	const ring = (u0, r0, u1, r1, n = 34) => Array.from({ length: n }, (_, i) => { const a = i / n * 6.2832, c = Math.cos(a), s = Math.sin(a); const w = 1 + 0.03 * Math.sin(a * 5) + 0.02 * Math.sin(a * 9 + 1); return p(c > 0 ? u0 + c * r0 * w : u1 + c * r1 * w, s * (c > 0 ? r0 : r0 + (r1 - r0) * Math.min(1, -c * 1.6)) * w); });
	const ROAD = smooth([[704, 271], [672, 282], [652, 326], [622, 396], [550, 462], [450, 482], [350, 446], [270, 392], [170, 350], [112, 272], [126, 190], [176, 158], p(-282, 0)]);
	const GATE = p(-282, 0), WOODS = smooth([[126, 190], [80, 140], [40, 120], [-20, 110]]), SIDE = [[[672, 282], [664, 264], [659, 248]], [[270, 392], [244, 424], [214, 440]], [[112, 272], [76, 290]], [[350, 446], [330, 466]]].map(smooth);
	ROADS = [[ROAD, 5], [WOODS, 2.6], ...SIDE.map(q => [q, 3])];
	const FOOT = ring(0, 150, -205, 140), MID = ring(0, 132, -200, 122), TOP = ring(0, 108, -196, 102);
	ground("#5c7a52", ["#6a8a5c", "#4f6d48", "#748f62"]);
	row([ROAD], 10, "#4f4a44", "#c3b596"); row([WOODS, ...SIDE], 5, "#5f4a33", "#c3b596");
	// The hill with its cliffs
	put(`<path d="${curve([...FOOT, FOOT[0]].map(([x, y]) => [x + 5, y + 8]))}Z" fill="#141a20" opacity="0.3"/>`); layer(FOOT, "#7d8a70", "#3c4436"); layer(MID, "#8f8d86", "#3a3a3a"); layer(TOP, "#8fa474", "#3c4436");
	const LAST = ROAD.slice(-22); for (let i = 0; i < 9000; i++) { const x = rnd() * WM, y = rnd() * HM; if (near(LAST, x, y) < 13 || inside(TOP, x, y) || !inside(FOOT, x, y) || (!inside(MID, x, y) && rnd() > 0.12) || rnd() > 0.5) continue; put(rock(x, y, 3.4 + rnd() * 4.6, ["#8d9096", "#797d84", "#a3a59f"][i % 3])); }
	row([smooth([ROAD[ROAD.length - 14], GATE])], 10, "#4f4a44", "#c3b596");
	// The gardens, inside their own wall
	const GW = [[-270, -78], [-96, -86], [-96, 86], [-270, 78]].map(q => p(...q));
	put(`<path d="${shape(GW)}" fill="#86b061" stroke="#2b2f38" stroke-width="18"/><path d="${shape(GW)}" fill="none" stroke="#c9ccd4" stroke-width="13"/>`);
	put(wide([p(-268, 0), p(-84, 0)], 13, "#e6d9b4"), wide([p(-186, -68), p(-186, 68)], 9, "#e6d9b4"));
	for (const [u, v] of [[-230, -40], [-230, 40], [-140, -42], [-140, 42]]) { const [x, y] = p(u, v); put(at(x, y, RT, R(64, 48, "#3f7a44") + R(56, 40, "#a8cc7c", "") + R(42, 28, "#3f7a44", "") + R(36, 22, "#d8c27a", "") + `<path d="M${-30 * S} ${-22 * S}L${30 * S} ${22 * S}M${30 * S} ${-22 * S}L${-30 * S} ${22 * S}" stroke="#a8cc7c" stroke-width="7"/><circle r="${9 * S}" fill="#3f7a44"/><circle r="${6 * S}" fill="${u * v > 0 ? "#d8304a" : "#f2d86a"}"/>`)); }
	{ const [x, y] = p(-186, 0); put(circ(x, y, 17, "#e6d9b4", INK), circ(x, y, 12.5, "#c9ccd4", INK), circ(x, y, 10, "#5fc0ea", INK), circ(x, y, 3, "#f2c14e", INK)); }
	for (const q of [[-270, -78], [-270, 78], [-96, -86], [-96, 86]]) put(TOWER(...p(...q), 10)); put(rect(...p(-272, 0), 16, 18, RT, "#8a5a30"), TOWER(...p(-272, -14), 9), TOWER(...p(-272, 14), 9));
	// The castle: the same halls and towers as the one you see today, and the Guards' Hall towards the gardens
	put(circ(CX + 5, CY + 8, 96, "#141a20", 'opacity="0.35"'), circ(CX, CY, 96, STONE, DARK), circ(CX, CY, 89, "#aaa69b", DARK));
	const hall = (u, v, lu, lv, col) => { const [x, y] = p(u, v); put(lv > lu ? house(x, y, lv, lu, RT - 90, col) : house(x, y, lu, lv, RT, col)); };
	hall(-66, 0, 66, 34, "#5a78a8"); hall(38, -8, 25, 50, "#5a78a8"); hall(17, 34, 46, 42, "#4f6fa6"); hall(10, -40, 38, 38, "#4f6fa6"); hall(0, 0, 50, 71, "#4a6fb4");
	for (const [x, z, r] of [[-36, 22, 3.6], [36, 24, 3.6], [4, 43, 3.8], [-18, 40, 3.6], [24, 37, 3.6], [-27, 14, 3.6], [28, 10, 4], [9, 24, 3.2], [-10, 23, 3.4], [27, -8, 3.4], [14, 2, 4.2], [-19, 2, 4.6], [-4, -6, 6]]) put(TOWER(...p(z * 2.1, -x * 2.1), r * (r > 5 ? 2.9 : 2.1)));
	put(FLAG(...p(-12.6, 8.4)));
	// The stables, the orchard, the Mirror Pond, the guard post
	put(house(196, 452, 54, 20, -22, "#9a6a3c"), CAR(236, 436, 40, "#b3262e"), CAR(250, 446, 40, "#3f63a8"));
	put(rect(343, 492, 98, 44, 8, "#9fb86a", "")); for (let i = 0; i < 6; i++) for (let j = 0; j < 4; j++) { const x = 300 + i * 14 + j * 3, y = 474 + j * 11; if (y < 510) put(circ(x, y, 4.6, "#4f8a4a"), circ(x + 1, y - 1, 1.2, "#d8304a"), circ(x - 2, y + 1, 1.2, "#d8304a")); }
	put(blob(52, 312, 36, "#2f5f8a", 0.1, INK), blob(52, 312, 26, "#7fc4ea", 0.1, 'opacity="0.6"')); put(house(658, 238, 20, 13, RT - 90, "#5a78a8"));
	// The secret tunnel from the cellar
	const TUNNEL = [p(-20, -20), p(-40, -110), [484, 84], [440, 46]]; put(line(TUNNEL, 2.4, "#7b3fb0", 'stroke-dasharray="11 11"').replace('stroke-linecap="round" ', "")); put(circ(440, 46, 7, "#4b4a46", INK), circ(440, 46, 4, "#17151c"));
	// The City, behind its wall and moat
	const far = [[EDGE(-10), -10], [EDGE(530), 530]], city = [[...far[0]], [740, -10], [740, 530], far[1]];
	const sh = d => [[EDGE(-10) + d, -10], [EDGE(530) + d, 530]]; put(`<path d="${shape([...far, [760, 530], [760, -10]])}" fill="#a39a7c"/>`, wide(sh(14), 13, "#2c5f80"), wide(sh(14), 9, "#4aa6dc"), wide(sh(30), 9, "#2b2f38"), wide(sh(30), 7, STONE));
	for (let y = 100; y < 520; y += 17) for (let k = 0; k < 8; k++) { const x = EDGE(y) + 48 + k * 19; if (x < 735 && Math.abs(y - 275) > 16) put(house(x, y, 15, 10, RT + (k % 2) * 90, ["#4f7a5a", "#5a6f78", "#4a6a58"][(k + y) % 3])); }
	put(wide([[690, 272], [735, 276]], 11, "#4f4a44"), wide([[682, 271], [740, 277]], 9, "#c3b596"), TOWER(714, 263, 6, "#5a6f78"), TOWER(713, 287, 6, "#5a6f78"));
	// The King's Woods
	const free = (x, y, m) => x < EDGE(y) - m && !inside(FOOT, x, y) && ROADS.every(([l, h]) => near(l, x, y) > h + m) && Math.hypot(x - 196, y - 452) > 36 + m && !(x > 290 && x < 390 && y > 462) && Math.hypot(x - 52, y - 312) > 40 + m && Math.hypot(x - 440, y - 46) > 10 + m && Math.hypot(x - 242, y - 440) > 16;
	const T = []; for (let i = 0; i < 2600; i++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 5) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > 8)) T.push([x, y, 4.4 + rnd() * 3.4]); }
	for (const t of T.sort((a, b) => a[1] - b[1])) put(tree(...t, ["#3f6b4a", "#4a7850", "#356043", "#5a8a50"]));
	const c = (u, v, n) => count(...p(u, v), n, "friend"); c(-272, 34, 4); c(-200, -60, 4); c(-66, 26, 12); c(40, 30, 14); count(660, 214, 2, "friend"); count(226, 462, 3, "friend");
	frame();
	label(...p(22, 0), "The Keep", "", 34); label(...p(-178, 34), "The King's Gardens", "", 25); label(...p(-70, -24), "Guards' Hall", "", 18); label(...p(-292, -46), "Gatehouse", "", 20);
	label(188, 482, "Royal stables", "", 20); label(398, 472, "Orchard", "", 18); label(54, 358, "Mirror Pond", "", 19); label(300, 34, "The King's Woods", "", 24); label(452, 34, "secret way out", "", 18, "start"); label(560, 494, "one road, round and up", "", 18);
	way(712, 306, "the City →", "end"); way(14, 94, "← mobs", "start");
	panel("King's Keep", [[dash("#4f4a44", 28) + dash("#c3b596", 23), "The King's Road: it climbs 60 metres"], [dash("#5f4a33", 16) + dash("#c3b596", 11), "Path"], [dash("#7b3fb0", 6, 'stroke-dasharray="11 11"'), "Secret tunnel, from the cellar"], [dash("#4aa6dc", 18), "The City's moat"]], "Safe, until the final battle", [["friend", "Guards (how many)"]], "kings_keep_map.svg");
	console.log("keep", W, H);
}

// ============================================ The halls inside ============================================
{
	const S0 = 5.2; start(S0, 292, 236, 5); W = Math.round(40 + 292 * S0); H = Math.round(150 + 236 * S0); const MXX = 20 - MX, MYY = 110 - MY; let body = []; 
	const WALLC = "#4a4d58";
	const win = (x, y, w, vert, cols = ["#8fd0ff"]) => { for (let i = 0; i < w; i += 5) put(rect(vert ? x : x + i + 2.5, vert ? y + i + 2.5 : y, vert ? 1.6 : 3.4, vert ? 3.4 : 1.6, 0, cols[(i / 5) % cols.length], 'stroke="#2b2116" stroke-width="1"')); };
	const room = (x, y, w, h, col, name = "", sub = "", size = 19, dy = 0) => { put(rect(x + w / 2, y + h / 2, w, h, 0, col, `stroke="${WALLC}" stroke-width="9"`)); if (name) L.push([x + w / 2, y + h / 2 + 1 + dy, name, sub, size]); };
	const door = (x, y, vert = false, w = 5) => D.push(rect(x, y, vert ? 2.4 : w, vert ? w : 2.4, 0, "#c99a5a", 'stroke="#2b2116" stroke-width="1.5"'));
	const G = "#f2c14e", pil = (x, y, c = G) => circ(x, y, 1.1, "#2b2116", 'opacity="0.3"') + circ(x, y, 1, c, DARK), sofa = (x, y, r) => at(x, y, r, R(7, 3, "#a3242e") + R(7, 1, "#7a1820", "", 0, -1)), guard = (x, y) => circ(x, y, 0.9, "#23262e", 'stroke="#f2c14e" stroke-width="1.6"'), lamp = (x, y) => circ(x, y, 1.7, "#fff0b8", 'stroke="#c9932a" stroke-width="2"') + circ(x, y, 0.6, G), table = (x, y, w, h) => rect(x, y, w, h, 0, "#8a5a30") + Array.from({ length: Math.floor(w / 3) }, (_, i) => circ(x - w / 2 + 1.5 + i * 3, y - h / 2 - 1.2, 0.8, "#5f3f22") + circ(x - w / 2 + 1.5 + i * 3, y + h / 2 + 1.2, 0.8, "#5f3f22")).join(""), bed = (x, y, r = 0, c = "#3f63a8") => at(x, y, r, R(4, 6, "#f4ead0") + R(4, 3.8, c, DARK, 0, 1.1)), shelf = (x, y, w, h) => rect(x, y, w, h, 0, "#6b4526");
	const step = (n, x, y) => N.push(`<circle cx="${X(x)}" cy="${Y(y)}" r="19" fill="#b3262e" stroke="#fff" stroke-width="3"/><text x="${X(x)}" y="${+Y(y) + 7}" font-size="20" font-weight="800" fill="#fff" text-anchor="middle">${n}</text>`);
	let L = [], D = [], N = [];
	const carpet = (x, y, w, h) => rect(x, y, w, h, 0, "#b3262e", 'stroke="#f2c14e" stroke-width="3"');
	const title = (x, y, t, s) => put(`<text x="${X(x)}" y="${Y(y)}" font-size="28" font-weight="800">${t}</text><text x="${X(x)}" y="${+Y(y) + 24}" font-size="18">${s}</text>`);
	// --- The ground floor
	const a = 6, b = 14; title(a, b + 2, "Ground floor", "you come in on the left");
	const g = (x, y, ...r) => room(a + x, b + y, ...r);
	g(0, 15, 22, 22, "#b8b0a0", "Guards'|", "beds", 17); g(22, 15, 22, 22, "#b8b0a0", "Armoury", "", 17); g(44, 4, 36, 24, "#cfc6b4", "Chapel", "", 19, 6); g(80, 11, 28, 24, "#d6c19a", "Kitchens", "", 19); g(108, 11, 22, 24, "#c9b48c", "Servants", "", 17); g(130, 4, 40, 24, "#a98a64", "Trophy hall", "", 19);
	g(0, 63, 44, 22, "#cdb9a0", "Waiting room", "you wait long here", 19, -3); g(44, 72, 36, 26, "#b08a5c", "Library", "two floors high", 19); g(80, 65, 34, 28, "#c2b08a", "Ghoulie's office", "he really rules", 18, -2); g(114, 65, 16, 28, "#b5a47e", "Paper-|", "work", 15); g(130, 72, 40, 24, "#9aa0ac", "War room", "", 19, -6);
	g(0, 37, 44, 26, "#dfe3e2", "", ""); g(44, 28, 36, 44, "#d9d6d2", "", ""); g(80, 35, 50, 30, "#c99a62", "", ""); g(130, 28, 40, 44, "#ead9a8", "", "");
	const q = (x, y) => [a + x, b + y];
	put(carpet(...q(22, 50), 42, 5)); for (let i = 0; i < 6; i++) for (const y of [41, 59]) put(pil(...q(5 + i * 7, y), "#f4f0ea"), guard(...q(8.5 + i * 7, y + (y < 50 ? 2 : -2))));
	const stairs = (x, y, up) => { put(circ(x, y, 9, "#c9c4bd", INK), Array.from({ length: 8 }, (_, i) => at(x, y, i * 45, `<path d="M0 ${-8 * S}L6 -8L0 0L-6 -8Z" fill="#6f7fb0"/>`)).join("")); for (const s of [1, -1]) { for (let i = 0; i < 13; i++) { const t = -0.2 + i * 0.22; put(at(x + Math.cos(Math.PI - t) * 14, y + s * Math.sin(Math.PI - t) * 14, -s * deg(Math.PI - t) * -1, R(7, 2.8, i % 2 ? "#b3262e" : "#c73a40", 'stroke="#f2c14e" stroke-width="1.5"'))); } } for (const [cx, cy] of [[-15, -19], [15, -19], [-15, 19], [15, 19]]) put(circ(x + cx, y + cy, 1.8, "#4f8a4a"), circ(x + cx, y + cy, 0.9, "#fff")); };
	stairs(...q(62, 50)); put(table(...q(105, 43), 40, 3.4), table(...q(105, 57), 40, 3.4), lamp(...q(92, 50)), lamp(...q(105, 50)), lamp(...q(118, 50)));
	put(circ(...q(150, 50), 15, "#f6e8bf", INK), circ(...q(150, 50), 9, "#e3c88c", INK), lamp(...q(150, 50))); for (let i = 0; i < 12; i++) put(pil(a + 150 + Math.cos(i * 0.5236) * 17.5, b + 50 + Math.sin(i * 0.5236) * 18.5));
	for (let i = 0; i < 4; i++) put(rect(...q(51 + i * 7.4, 17), 5, 1.6, 0, "#8a5a30")); put(rect(...q(62, 8), 7, 3, 0, "#f4f0ea"), bed(...q(5, 20)), bed(...q(11, 20)), bed(...q(17, 20)), shelf(...q(33, 18), 16, 2), table(...q(94, 17), 18, 3), rect(...q(84, 30), 4, 6, 0, "#57432f"), table(...q(119, 17), 10, 3));
	for (let i = 0; i < 5; i++) put(circ(...q(136 + i * 7, 9), 1.8, "#7a4a2a", INK)); for (let i = 0; i < 6; i++) put(rect(...q(6 + i * 6, 80), 2.4, 2.4, 0, "#8a5a30")); for (let i = 0; i < 5; i++) put(shelf(...q(50 + i * 6, 93), 2, 8), shelf(...q(50 + i * 6, 77), 2, 6)); put(rect(...q(97, 87), 12, 5, 0, "#6b4526"), rect(...q(95, 86.5), 3, 2.4, 10, "#fff"), rect(...q(100, 87), 3, 2.4, -14, "#fff")); for (let i = 0; i < 9; i++) put(rect(...q(117 + (i % 3) * 5, 70 + Math.floor(i / 3) * 4), 3.4, 2.6, rnd() * 30 - 15, "#f4f0e0")); put(circ(...q(150, 88), 5, "#8a5a30", INK), circ(...q(150, 88), 3.6, "#8fa474")); for (let i = 0; i < 8; i++) put(circ(a + 150 + Math.cos(i * 0.785) * 6.8, b + 88 + Math.sin(i * 0.785) * 6.8, 0.9, "#5f3f22"));
	for (const [x, y, v, w] of [[0, 50, 1, 8], [44, 50, 1, 8], [80, 50, 1, 7], [130, 50, 1, 7], [12, 37], [33, 37], [22, 63], [62, 28], [62, 72], [94, 35], [119, 35], [97, 65], [114, 79, 1, 4], [150, 28], [150, 72], [108, 23, 1, 4]]) door(...q(x, y), !!v, w || 5);
	win(a + 46, b + 4, 32, false, ["#8fd0ff", "#e06a8a", "#f2d86a", "#7ac08a"]); win(a + 170, b + 32, 36, true); win(a + 132, b + 96, 36, false); win(a + 2, b + 85, 40, false); win(a + 2, b + 15, 40, false);
	L.push([a + 22, b + 47, "Guards' Hall", "", 24], [a + 62, b + 68, "Grand Stairs", "", 22], [a + 105, b + 51.5, "Feast hall", "", 24], [a + 150, b + 60, "Ballroom", "", 24]); step(1, a + 5, b + 50); step(2, a + 49, b + 34);
	// --- The first floor
	const b2 = 128; title(a, b2 + 2, "First floor", "up the Grand Stairs"); const f = (x, y, ...r) => room(a + x, b2 + y, ...r), q2 = (x, y) => [a + x, b2 + y];
	for (let i = 0; i < 4; i++) { f(i * 11, 15, 11, 22, "#c9b0a0"); f(i * 11, 63, 11, 22, "#c9b0a0"); put(bed(...q2(5.5 + i * 11, 20)), bed(...q2(5.5 + i * 11, 80), 180, "#a3242e")); door(...q2(5.5 + i * 11, 37), false, 3.4); door(...q2(5.5 + i * 11, 63), false, 3.4); }
	f(0, 37, 44, 26, "#b7a48a"); f(44, 6, 36, 22, "#cdb9d0", "Music room", "", 19, 4); f(80, 13, 30, 24, "#a98a64", "King's study", "", 17, 0); f(110, 13, 20, 24, "#9aa0ac", "", "", 16); f(44, 72, 36, 24, "#b08a5c", "Library", "upstairs", 19); f(80, 63, 24, 22, "#d8c0b0", "Dressing room", "", 16, 3); f(104, 63, 26, 22, "#d6c19a", "Small dining room", "", 15, -5);
	f(44, 28, 36, 44, "#d9d6d2"); f(80, 37, 50, 26, "#f0dca6"); f(130, 24, 44, 52, "#e9e6e2");
	for (let i = 0; i < 11; i++) for (let j = 0; j < 13; j++) if ((i + j) % 2) put(rect(...q2(132 + i * 4, 26 + j * 4), 4, 4, 0, "#3a4a44", ""));
	for (let i = 0; i < 6; i++) put(rect(...q2(5 + i * 7, 39.4), 4, 2, 0, i % 2 ? "#7a4a2a" : "#3f63a8", 'stroke="#f2c14e" stroke-width="3"'), rect(...q2(5 + i * 7, 60.6), 4, 2, 0, i % 2 ? "#a3242e" : "#4f8a4a", 'stroke="#f2c14e" stroke-width="3"'));
	stairs(...q2(62, 50)); for (let i = 0; i < 7; i++) put(pil(...q2(83.5 + i * 7, 41)), pil(...q2(83.5 + i * 7, 59))); for (let i = 0; i < 3; i++) put(lamp(...q2(90 + i * 15, 50)), sofa(...q2(87 + i * 16, 57), 180), sofa(...q2(87 + i * 16, 43), 0));
	put(carpet(...q2(147, 50), 33, 6)); put(circ(...q2(166, 50), 8, "#b9bcc6", INK), circ(...q2(166, 50), 6, "#cdd0d8", INK), rect(...q2(163, 50), 6, 6, 0, "#b3262e", 'stroke="#f2c14e" stroke-width="3"'), rect(...q2(168, 50), 4.4, 6, 0, "#a3242e", 'stroke="#f2c14e" stroke-width="5"')); for (let i = 0; i < 4; i++) for (const y of [29, 71]) put(guard(...q2(137 + i * 8, y)), pil(...q2(141 + i * 8, y))); put(lamp(...q2(142, 38)), lamp(...q2(142, 62)), lamp(...q2(158, 38)), lamp(...q2(158, 62)));
	put(rect(...q2(62, 12), 8, 5, 0, "#17151c"), shelf(...q2(95, 16), 22, 2.2), rect(...q2(95, 32), 9, 4, 0, "#6b4526"), table(...q2(117, 79), 14, 3.4), rect(...q2(92, 68), 18, 2, 0, "#8a5a30")); for (let i = 0; i < 5; i++) put(shelf(...q2(50 + i * 6, 91), 2, 7), shelf(...q2(50 + i * 6, 76.6), 2, 5)); for (let i = 0; i < 9; i++) put(at(...q2(120, 25), i * 40, R(2.2, 8, i % 2 ? "#8d919c" : "#c9ccd4", DARK, 0, -5)));
	for (const [x, y, v, w] of [[44, 50, 1, 8], [80, 50, 1, 7], [130, 50, 1, 9], [62, 28], [62, 72], [95, 37], [120, 37], [92, 63], [117, 63]]) door(...q2(x, y), !!v, w || 5);
	const GLASS = ["#8fd0ff", "#e06a8a", "#f2d86a", "#7ac08a", "#b48ae0"]; win(a + 174, b2 + 27, 46, true, GLASS); win(a + 134, b2 + 24, 36, false, GLASS); win(a + 134, b2 + 76, 36, false, GLASS); win(a + 2, b2 + 15, 40, false); win(a + 2, b2 + 85, 40, false);
	L.push([a + 22, b2 + 51.5, "Portrait gallery", "", 22], [a + 22, b2 + 28, "Guest rooms", "", 18], [a + 22, b2 + 74, "Guest rooms", "", 18], [a + 105, b2 + 51.5, "Golden Gallery", "", 24], [a + 147, b2 + 45, "Throne room", "", 26], [a + 120, b2 + 33, "King's stairs", "", 15]); step(3, a + 84.5, b2 + 50); step(4, a + 135, b2 + 50);
	// --- The top of the tall tower
	const tx = 214, ty = 48; title(192, b + 2, "The King's rooms", "at the top of the tall tower"); put(`<path d="M${X(tx + 8)} ${Y(ty - 15)}A${17 * S} ${17 * S} 0 0 1 ${X(tx + 8)} ${Y(ty + 15)}L${X(tx + 8)} ${Y(ty + 22)}A${25 * S} ${25 * S} 0 0 0 ${X(tx + 8)} ${Y(ty - 22)}Z" fill="#cdd0d8" stroke="${WALLC}" stroke-width="5"/>`, circ(tx, ty, 18, "#a3503f", `stroke="${WALLC}" stroke-width="9"`), circ(tx, ty, 11, "#c98a5a"), at(tx - 6, ty, -90, R(9, 11, "#f4ead0") + R(9, 7, "#a3242e", DARK, 0, 2)), sofa(tx + 5, ty + 11, 150), rect(tx + 6, ty - 11, 7, 3, 25, "#6b4526"));
	D.push(rect(tx + 17.6, ty, 2.4, 8, 0, "#c99a5a", 'stroke="#2b2116" stroke-width="1.5"')); L.push([tx, ty - 13, "Bedroom", "", 20], [tx + 26, ty + 26, "Balcony over the City", "", 18]);
	put(circ(264, 44, 11, "#8fb0c8", `stroke="${WALLC}" stroke-width="9"`), circ(264, 44, 6, "#5fc0ea", INK)); L.push([264, 59.5, "Bath", "one floor down", 18]);
	// --- The cellar
	const k = 128; title(192, k + 2, "The cellar", "the way down is in the kitchens"); const ce = (x, y, ...r) => room(192 + x, k + y, ...r), qc = (x, y) => [192 + x, k + y];
	ce(0, 12, 40, 30, "#7a6a5a", "Wine cellar", "", 19, 1); ce(40, 12, 44, 30, "#6d6a64", "Store rooms", "", 19, 1); ce(0, 42, 30, 34, "#b89a4a", "Treasury", "", 19, 9); ce(30, 42, 12, 34, "#57544f"); ce(42, 42, 42, 34, "#5f6068", "Dungeon", "", 19, 1);
	for (let i = 0; i < 5; i++) put(circ(...qc(6 + i * 7, 18), 2.4, "#8a5a30", INK), circ(...qc(6 + i * 7, 36), 2.4, "#8a5a30", INK)); for (let i = 0; i < 7; i++) put(rect(...qc(46 + i * 5.4, i % 2 ? 17 : 36), 4, 4, i * 9, "#b98a52")); for (let i = 0; i < 12; i++) put(circ(...qc(5 + (i % 6) * 4, 48 + Math.floor(i / 6) * 4), 1.5, G, DARK));
	for (let i = 1; i < 4; i++) put(rect(...qc(42 + i * 10.5, 48), 0.8, 12, 0, "#2b2116", ""), rect(...qc(42 + i * 10.5, 70), 0.8, 12, 0, "#2b2116", "")); put(wide([qc(42, 54), qc(84, 54)], 0.6, "#17151c", 'stroke-dasharray="5 5"').replace('stroke-linecap="round" ', ""), wide([qc(42, 64), qc(84, 64)], 0.6, "#17151c", 'stroke-dasharray="5 5"').replace('stroke-linecap="round" ', ""));
	for (const [x, y, v, w] of [[40, 27, 1], [36, 42, 0, 4], [30, 59, 1, 4], [42, 59, 1, 4]]) door(...qc(x, y), !!v, w || 5);
	// --- The secret passages
	const sec = pts => D.push(wide(pts, 1.1, "#7b3fb0", 'stroke-dasharray="10 8"').replace('stroke-linecap="round" ', "")), dot = (x, y, t) => D.push(circ(x, y, 1.9, "#7b3fb0", 'stroke="#fff" stroke-width="2"') + `<text x="${X(x)}" y="${+Y(y) + 5}" font-size="14" font-weight="700" fill="#fff" text-anchor="middle">${t}</text>`);
	dot(tx - 14, ty + 9, "A"); dot(...q2(107, 33), "A"); sec([q2(82, 20), q2(80, 30), q2(80, 72), q2(76, 80)]); dot(...q2(76, 80), "B"); dot(...q(76, 80), "B"); sec([q(76, 80), q(76, 94)]); dot(...q(76, 94), "C"); dot(...qc(4, 27), "C"); sec([qc(4, 27), qc(-5, 27), qc(-5, 92)]); put(`<text x="${X(192)}" y="${Y(k + 84)}" font-size="18" font-weight="700" fill="#7b3fb0">↓ out to the King's Woods</text>`);
	for (const [x, y, n, s2, z] of L) { const t = n.replace(/\|$/, ""); label(x, y, t, s2, z); } put(...D, ...N);
	put(`<g transform="translate(${X(192)} ${Y(222)})"><circle cx="19" cy="0" r="17" fill="#b3262e" stroke="#fff" stroke-width="3"/><text x="19" y="7" font-size="19" font-weight="800" fill="#fff" text-anchor="middle">1</text><text x="48" y="7" font-size="20">The King's way: 1 to 4, each hall grander</text><path d="M0 40H40" stroke="#7b3fb0" stroke-width="6" stroke-dasharray="10 8"/><text x="48" y="47" font-size="20">Secret passage: A to A, B to B, C to C</text></g>`);
	const out = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/><text x="50" y="66" font-size="46" font-weight="800">Inside King's Keep</text><text x="500" y="64" font-size="21">170 metres from the gardens to the throne</text><g transform="translate(${MXX} ${MYY})">${o.join("\n")}</g></svg>`;
	fs.writeFileSync(path.join(__dirname, "../docs/kings_keep_inside.svg"), out); console.log("inside", W, H);
}
