// Draws docs/elves_map.svg (680 x 800 m, north is up) and elves_view.svg (GDD §48.14).
// x and y are the world's x - 1930 and z + 1600.   node tools/draw_elves_map.js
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


const DARK = 'stroke="#1c1830" stroke-width="2"';
const STAR = (x, y, k = 1, c = "#eaf2ff") => `<path transform="translate(${X(x)} ${Y(y)}) scale(${k})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="${c}"/>`;
const glow = (x, y, r, c, a = 0.22) => circ(x, y, r, c, `opacity="${a}"`) + circ(x, y, r * 0.65, c, `opacity="${a}"`);
// A round roof from above, with ribs and a gold tip
const DOME = (x, y, r, col, rib = "#f2d48a", n = 12) => circ(x + r * 0.12, y + r * 0.18, r, "#120e24", 'opacity="0.45"') + circ(x, y, r, "#efe9f7", DARK) + circ(x, y, r * 0.86, col, DARK) + Array.from({ length: n }, (_, i) => at(x, y, i * 360 / n, `<path d="M0 0V${-r * 0.86 * S}" stroke="${rib}" stroke-width="2"/>`)).join("") + circ(x, y, r * 0.5, "none", `stroke="${rib}" stroke-width="2"`) + circ(x, y, r * 0.16, "#f2c14e", DARK);
const POD = (x, y, r = 6) => glow(x, y, r * 2, "#8fd0ff", 0.16) + circ(x, y, r, "#3f78b8", DARK) + Array.from({ length: 8 }, (_, i) => at(x, y, i * 45, `<path d="M0 0V${-r * S}" stroke="#cfeaff" stroke-width="1.6"/>`)).join("") + circ(x, y, r * 0.3, "#e6f6ff", DARK);
const CRYSTAL = (x, y, k, c = "#b98cf0") => glow(x, y, k * 2.2, c, 0.2) + [[-0.5, 0.1, 0.55, -18], [0.5, 0.15, 0.6, 20], [0, 0, 1, 0]].map(([a, b, h, r]) => at(x + a * k, y + b * k, r, `<path d="M0 ${-1.5 * h * k * S}L${0.42 * k * S} ${-0.8 * h * k * S}V${0.6 * k * S}H${-0.42 * k * S}V${-0.8 * h * k * S}Z" fill="${c}" ${DARK}/><path d="M0 ${-1.5 * h * k * S}V${0.6 * k * S}H${-0.42 * k * S}V${-0.8 * h * k * S}Z" fill="#fff" opacity="0.35"/>`)).join("");
const PILLAR = (x, y, r = 1.9) => circ(x + 0.7, y + 1, r, "#120e24", 'opacity="0.4"') + circ(x, y, r, "#f4f0fa", DARK);
const CRATE = (x, y, r = 0, w = 5) => at(x, y, r, R(w, w, "#b98a52") + `<path d="M${-w / 2 * S} ${-w / 2 * S}L${w / 2 * S} ${w / 2 * S}" stroke="#5f4126" stroke-width="2"/>`);

// ============================================ The elves' town ============================================
{
	start(1.8, 680, 800, 23);
	const ROAD = smooth([[250, 820], [280, 766], [380, 742], [470, 730], [575, 712], [636, 620], [645, 480], [640, 300], [606, 170], [528, 80], [510, -20]]);
	const MUD = smooth([[-20, 650], [14, 640], [34, 662], [62, 646]]);
	const PATHS = [[[62, 646], [120, 664], [190, 652], [250, 668], [318, 690]], [[440, 722], [400, 700], [330, 692]], [[318, 590], [300, 552], [306, 480], [330, 420], [338, 366]], [[338, 366], [270, 350], [212, 320]], [[165, 254], [150, 210], [122, 160]], [[300, 262], [230, 220], [150, 210]], [[372, 258], [400, 200], [424, 124]], [[408, 112], [370, 92], [340, 96]], [[440, 120], [478, 100], [524, 84]], [[392, 310], [450, 330], [496, 372]], [[400, 200], [450, 222], [500, 226], [560, 250], [638, 290]], [[500, 420], [478, 470], [476, 512]], [[600, 400], [643, 420]], [[476, 566], [500, 620], [480, 690]], [[500, 620], [548, 634]], [[120, 664], [110, 610], [142, 560], [172, 548]], [[120, 664], [130, 720], [190, 752], [268, 768]]].map(smooth);
	const LAKE = [[122, 545], [165, 500], [228, 484], [290, 500], [350, 486], [420, 484], [450, 530], [440, 580], [396, 602], [340, 566], [288, 556], [248, 590], [196, 616], [146, 600]];
	const BROOKS = [smooth([[96, 120], [70, 190], [84, 280], [70, 380], [110, 470], [150, 530]]), smooth([[146, 590], [90, 600], [70, 690], [84, 760], [60, 820]])];
	ROADS = [[ROAD, 4], ...PATHS.map(p => [p, 2.4])];
	ground("#3a6a5c", ["#44786a", "#35604f", "#4a6f86", "#4f8a5f"]);
	for (let i = 0; i < 60; i++) put(blob(rnd() * WM, rnd() * HM, 24 + rnd() * 34, ["#6a5ab8", "#4a8fb0", "#5fae6a"][i % 3], 0.25, 'opacity="0.16"'));
	for (const [x, y, r] of [[340, 300, 86], [165, 300, 62], [325, 650, 74], [550, 396, 74], [476, 540, 46], [500, 226, 46], [424, 100, 60], [326, 92, 40], [112, 132, 46], [560, 640, 48], [170, 750, 36], [585, 560, 32]]) put(blob(x, y, r, "#4f9a68", 0.12, 'opacity="0.75"'), blob(x, y, r * 0.7, "#62b070", 0.16, 'opacity="0.5"'));
	row(BROOKS, 8, "#1d3a66", "#4aa6dc"); layer(LAKE, "#3a5cc0", "#1b2250"); put(`<path d="${curve([...LAKE, LAKE[0]].map(([x, y]) => [286 + (x - 286) * 0.82, 548 + (y - 548) * 0.7]))}Z" fill="#5f7ee0" opacity="0.6"/>`);
	row([ROAD], 8, "#4a3f5c", "#c4b4cc"); row([MUD], 3.6, "#2a1f1c", "#80614a"); row(PATHS, 5, "#3a3560", "#aba6dc"); put(...PATHS.map(p => wide(p, 4.2, "#8f8ac8", 'stroke-dasharray="3 9" stroke-linecap="butt" opacity="0.8"').replace('stroke-linecap="round" ', "")));
	put(blob(470, 712, 24, "#c4b4cc", 0.08), rect(458, 708, 9, 4.6, 70, "#b3262e"), rect(474, 706, 9, 4.6, 84, "#3f6fb0"), rect(488, 711, 9, 4.6, 98, "#e9e2d0"));
	// The line of crystals in the north: it keeps the purple mana out
	for (let i = 0; i < 22; i++) { const x = 16 + i * 31; put(x > 420 && x < 660 ? glow(x, -8, 26, "#b040d0", 0.16) : glow(x, -12, 22, "#b040d0", 0.16)); if (Math.abs(x - 512) > 18) put(CRYSTAL(x, 20 + Math.sin(i * 1.7) * 5, 5, "#9fe0ff")); }
	// The Great Tree: a house with floors round its trunk
	const gx = 340, gy = 300; put(glow(gx, gy, 84, "#7fc0ff", 0.14)); for (let i = 0; i < 9; i++) { const a = i * 0.698 + 0.2, q = [gx + Math.cos(a + 0.3) * 42, gy + Math.sin(a + 0.3) * 42], e = [gx + Math.cos(a) * 68, gy + Math.sin(a) * 68]; for (const [w, c] of [[11, "#1c1830"], [9, "#8fb4dc"]]) put(`<path d="M${X(gx)} ${Y(gy)}Q${X(q[0])} ${Y(q[1])} ${X(e[0])} ${Y(e[1])}" fill="none" stroke="${c}" stroke-width="${w * S}" stroke-linecap="round"/>`); }
	for (let i = 0; i < 13; i++) { const a = i * 0.483; put(circ(gx + Math.cos(a) * 44, gy + Math.sin(a) * 44, 15, ["#3f7a68", "#4a6a9a", "#4f8f6a"][i % 3], 'opacity="0.85"')); }
	put(DOME(gx, gy, 30, "#4a7fc8", "#cfeaff", 16)); for (const [a, r] of [[0.5, 11], [2.4, 13], [4.3, 10]]) put(wide([[gx, gy], [gx + Math.cos(a) * 44, gy + Math.sin(a) * 44]], 3, "#8fb4dc"), DOME(gx + Math.cos(a) * 48, gy + Math.sin(a) * 48, r, "#5a6fd0", "#cfeaff", 10));
	// The Hall of the Seed: one tree in a pool that gives light, under an open roof
	put(circ(168, 305, 45, "#120e24", 'opacity="0.4"'), circ(165, 300, 45, "#8a86b8", INK), circ(165, 300, 37, "#5f5c94", INK), glow(165, 300, 44, "#4ff0ff", 0.2), circ(165, 300, 31, "#3fe0f0", INK), circ(165, 300, 24, "#7ff4ff", 'opacity="0.7"'), circ(165, 300, 12, "#cfd6ea", INK), circ(165, 300, 9, "#4f9a50")); for (const [a, b, c] of [[-5, -3, "#7cc04a"], [5, -2, "#e0d24a"], [0, 5, "#5fae4a"], [0, -6, "#c8d84a"]]) put(circ(165 + a, 300 + b, 6, c, 'opacity="0.9"')); for (let i = 0; i < 12; i++) put(PILLAR(165 + Math.cos(i * 0.5236) * 41, 300 + Math.sin(i * 0.5236) * 41, 2.4)); put(R && rect(206, 318, 8, 9, 24, "#8f8ac8"), rect(165, 257, 9, 7, 0, "#8f8ac8"));
	// The Ivy Steps and the blue waterfall
	put(wide(smooth([[40, 96], [74, 78], [116, 80], [150, 100]]), 16, "#4a5078"), wide(smooth([[40, 96], [74, 78], [116, 80], [150, 100]]), 12, "#3f8a52")); put(rect(150, 122, 34, 22, 20, "#c88a94"), at(150, 122, 20, R(30, 5, "#3f8a52", "", 0, -7) + [-10, 0, 10].map(x => R(5, 7, "#3a2238", DARK, x, 5)).join("")), glow(94, 108, 18, "#4fb0ff", 0.3), rect(94, 96, 12, 22, 0, "#8fd4ff", ""), rect(94, 96, 3, 22, 0, "#fff", 'opacity="0.8"'), circ(95, 112, 9, "#e6f6ff", 'opacity="0.8"')); for (let i = 0; i < 5; i++) put(rect(128 - i * 1.6, 146 + i * 4, 18, 3, 12, i % 2 ? "#a890c8" : "#bfa8da"));
	// The Dragon Watch: telescope tower, drawing tables, scales; the Nest with three eggs
	put(rect(452, 92, 34, 18, -12, "#efe9f7"), at(452, 92, -12, R(30, 14, "#6a5ab8") + `<path d="M${-15 * S} 0H${15 * S}" stroke="#f2d48a" stroke-width="3"/>`), DOME(424, 96, 20, "#5a4aa8"), at(436, 78, -48, R(30, 5, "#e0b44a") + R(5, 7.4, "#f4ead0", INK, 16)));
	put(circ(326, 90, 22, "#efe9f7", INK), circ(326, 90, 18, "#7a5a3a", INK), blob(326, 90, 14, "#c99a5a", 0.12)); for (const [x, y, c] of [[320, 86, "#b040d0"], [332, 88, "#3fa0c0"], [325, 97, "#d0683f"]]) put(glow(x, y, 7, c, 0.2), at(x, y, 0, `<ellipse rx="${3.3 * S}" ry="${4.4 * S}" fill="${c}" ${INK}/><path d="M-4 -3l4 4l4 -4" stroke="#fff" stroke-width="1.6" fill="none"/>`)); for (let i = 0; i < 8; i++) put(PILLAR(326 + Math.cos(i * 0.785 + 0.4) * 21, 90 + Math.sin(i * 0.785 + 0.4) * 21));
	// The Moon Garden: rings of flowers
	put(circ(500, 214, 5, "none")); for (const [r, c] of [[32, "#c860b8"], [24, "#6a5ad8"], [16, "#f090b8"]]) for (let i = 0; i < r * 1.1; i++) { const a = i / (r * 1.1) * 6.283; if (Math.abs(Math.sin(a)) > 0.3) put(circ(500 + Math.cos(a) * r, 226 + Math.sin(a) * r, 2.4, c), circ(500 + Math.cos(a) * r, 226 + Math.sin(a) * r, 0.9, "#fff")); } put(circ(500, 226, 8, "#efe9f7", INK), circ(500, 226, 6, "#5fc8f0", INK), STAR(500, 226, 1.4));
	// The Marble Baths: a wide pool with a pattern, pillars and pink light
	put(rect(552, 396, 98, 88, 0, "#120e24", 'opacity="0.35"'), rect(548, 392, 98, 88, 0, "#f1ecf6"), rect(562, 360, 62, 19, 0, "#e7a8d4"), at(562, 360, 0, R(62, 8, "#d488c0", "", 0, -5.5) + `<path d="M${-31 * S} 0H${31 * S}" stroke="#7a4a78" stroke-width="3"/>`)); for (let i = 0; i < 8; i++) put(PILLAR(535 + i * 7.8, 373)); put(`<path d="M${X(508)} ${Y(388)}Q${X(548)} ${Y(376)} ${X(588)} ${Y(388)}V${Y(414)}Q${X(548)} ${Y(440)} ${X(508)} ${Y(414)}Z" fill="#2fd0d0" ${INK}/><path d="M${X(514)} ${Y(392)}Q${X(548)} ${Y(382)} ${X(582)} ${Y(392)}V${Y(411)}Q${X(548)} ${Y(432)} ${X(514)} ${Y(411)}Z" fill="none" stroke="#1d4a80" stroke-width="4" stroke-dasharray="10 5"/><path d="M${X(526)} ${Y(388)}L${X(570)} ${Y(422)}M${X(570)} ${Y(388)}L${X(526)} ${Y(422)}" stroke="#1d4a80" stroke-width="3" opacity="0.7"/>`, glow(548, 396, 20, "#ff9fe0", 0.2)); for (const x of [506, 590]) for (const y of [392, 404, 416]) put(PILLAR(x, y));
	// The Star Terrace: a black and white floor over the water
	for (let i = 0; i < 9; i++) for (let j = 0; j < 8; j++) put(rect(442 + i * 6, 518 + j * 6, 6, 6, 0, (i + j) % 2 ? "#2a2444" : "#f0d8e8", "")); put(rect(466, 539, 54, 48, 0, "none", 'stroke="#c8849c" stroke-width="6"')); for (const [x, y] of [[442, 518], [466, 518], [490, 518], [442, 560], [466, 560], [490, 560], [490, 539]]) put(PILLAR(x, y, 3)); for (const [x, y] of [[452, 528], [482, 550]]) put(circ(x, y, 2.8, "#a85a3c", DARK), circ(x, y, 2.2, "#3f9a50"));
	// The Gold Dome with the crystal garden
	put(circ(325, 650, 41, "#c9c2e6", INK), DOME(325, 650, 31, "#d9a13e", "#fff0c0", 18)); for (let i = 0; i < 12; i++) put(PILLAR(325 + Math.cos(i * 0.5236 + 0.26) * 38, 650 + Math.sin(i * 0.5236 + 0.26) * 38)); put(DOME(262, 628, 11, "#4a8fc8"), DOME(386, 640, 10, "#4a8fc8"));
	for (const [x, y, k, c] of [[272, 682, 6, "#c48cf0"], [286, 708, 4, "#8fe0ff"], [378, 676, 6, "#8fe0ff"], [392, 664, 4, "#f09fd8"], [252, 608, 4, "#8fe0ff"], [372, 612, 5, "#c48cf0"], [280, 604, 4, "#f09fd8"], [362, 712, 4, "#c48cf0"], [240, 646, 4, "#c48cf0"]]) put(CRYSTAL(x, y, k, c));
	// The gazebo on its island, lilies, swans
	put(circ(190, 548, 21, "#4f9a68", INK), DOME(190, 546, 12, "#7fb8a0", "#e9fff0")); put(wide(smooth([[166, 548], [150, 552], [134, 566]]), 7, "#3a3560"), wide(smooth([[166, 548], [150, 552], [134, 566]]), 5, "#c9c2e6"));
	for (let i = 0; i < 400 && i >= 0; i++) { const x = 122 + rnd() * 330, y = 484 + rnd() * 132; if (inside(LAKE, x, y) && LAKE.every(([a, b]) => Math.hypot(a - x, b - y) > 8) && Math.hypot(x - 190, y - 548) > 26 && Math.abs(x - 303) > 12 && Math.hypot(x - 150, y - 556) > 20 && i % 5 < 2) put(circ(x, y, 2.6, "#4f9a50", 'stroke="#1c3a2c" stroke-width="1.5"'), i % 4 ? "" : circ(x, y, 1.3, "#e0a0f0")); }
	for (const [x, y, r] of [[380, 530, 20], [392, 538, 10], [238, 530, 160]]) put(at(x, y, r, `<ellipse rx="9" ry="5" fill="#fff" ${DARK}/><circle cx="10" cy="-2" r="3" fill="#fff" ${DARK}/><path d="M13 -2h5" stroke="#f08a3a" stroke-width="3"/>`));
	// The Goose Bridge, over the middle of the lake
	put(wide([[303, 566], [300, 530], [303, 494]], 12, "#3a3560"), wide([[303, 566], [300, 530], [303, 494]], 8, "#c9c2e6"), wide([[303, 566], [300, 530], [303, 494]], 8, "#8f8ac8", 'stroke-dasharray="3 9" stroke-linecap="butt"').replace('stroke-linecap="round" ', "")); for (const [x, y] of [[296, 570], [310, 570], [296, 490], [310, 490]]) put(circ(x, y, 2.6, "#efe9f7", INK)); put(at(316, 590, 0, `<ellipse rx="9" ry="6" fill="#fff" ${DARK}/><circle cx="9" cy="-6" r="3.4" fill="#fff" ${DARK}/><path d="M12 -6h5" stroke="#f08a3a" stroke-width="3"/>`)); for (let i = 0; i < 4; i++) put(circ(324 + i * 3, 596 + i * 1.6, 1.3, "#f2c14e", DARK));
	// Packing up: crates, carts, and the bare ring where a house stood
	for (const [x, y, r, w] of [[548, 654, 8, 6], [556, 655, -10, 6], [552, 662, 30, 5], [564, 662, 4, 7], [574, 656, 18, 5], [541, 663, -8, 4]]) put(CRATE(x, y, r, w)); for (const [x, y, r] of [[578, 634, -20], [596, 652, 30]]) put(at(x, y, r, R(18, 9, "#8fb4dc") + R(12, 6, "#e6f6ff", DARK) + [-6, 6].map(a => R(4, 1.6, "#2b2116", "", a, -5.4) + R(4, 1.6, "#2b2116", "", a, 5.4)).join("")));
	put(circ(585, 560, 21, "#a8c08a", 'stroke="#f4f0fa" stroke-width="3" stroke-dasharray="9 8"'), blob(585, 560, 13, "#c0cf9c", 0.2)); for (let i = 0; i < 5; i++) put(PILLAR(585 + Math.cos(i * 1.1) * 21, 560 + Math.sin(i * 1.1) * 21)); put(at(580, 566, 34, R(16, 3.6, "#f4f0fa")), at(592, 554, -20, R(13, 3.6, "#f4f0fa")));
	// The hanging homes
	const PODS = []; const solid = [[gx, gy, 72], [165, 300, 50], [115, 110, 56], [438, 94, 50], [326, 90, 28], [500, 226, 38], [548, 392, 68], [466, 539, 42], [325, 650, 50], [262, 628, 14], [386, 640, 14], [190, 548, 26], [570, 650, 38], [585, 560, 26], [470, 712, 26]];
	const free = (x, y, r) => solid.every(([a, b, q]) => Math.hypot(x - a, y - b) > q + r * 0.7) && near(ROAD, x, y) > 6 + r * 0.8 && [...PATHS, MUD].every(p => near(p, x, y) > 3.4 + r * 0.8) && !inside(LAKE, x, y) && near([...LAKE, LAKE[0]], x, y) > 3 + r * 0.8 && BROOKS.every(b => near(b, x, y) > 5 + r * 0.8);
	for (const [cx, cy, q, n] of [[200, 160, 70, 7], [180, 410, 60, 7], [180, 712, 70, 8], [430, 260, 50, 4], [400, 430, 55, 5], [560, 300, 50, 4]]) for (let i = 0, k = 0; i < 900 && k < n; i++) { const a = rnd() * 6.283, d = q * Math.sqrt(rnd()), x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d; if (free(x, y, 8) && PODS.every(p => Math.hypot(p[0] - x, p[1] - y) > 23)) { PODS.push([x, y]); k++; } } console.log("pods", PODS.length);
	const T = []; for (let i = 0; i < 30000 && T.length < 470; i++) { const x = rnd() * WM, y = rnd() * HM, r = 8 + rnd() * 6; if (y > 34 && free(x, y, r) && PODS.every(p => Math.hypot(p[0] - x, p[1] - y) > 6 + r * 0.8) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > (t[2] + r) * 0.7)) T.push([x, y, r]); } console.log("trees", T.length);
	for (const t of T.sort((a, b) => a[1] - b[1])) put(tree(...t, ["#3f7f62", "#4a8f68", "#3f6f86", "#5a62a8", "#7a5ab0", "#3a7470", "#a870b8"]));
	for (const [x, y] of PODS) put(POD(x, y, 6.4));
	for (let i = 0, n = 0; i < 6000 && n < 330; i++) { const x = rnd() * WM, y = 30 + rnd() * (HM - 30); if (!free(x, y, 1) || T.some(t => Math.hypot(t[0] - x, t[1] - y) < t[2]) || PODS.some(p => Math.hypot(p[0] - x, p[1] - y) < 8)) continue; n++; put(n % 9 === 0 ? STAR(x, y, 0.7, "#fff0a8") : circ(x, y, 1.5, ["#f090c8", "#a78bff", "#ffd0e8", "#ffb45a", "#8fd0ff"][n % 5])); }
	for (const p of [...PATHS]) for (let i = 4; i < p.length - 2; i += 11) { const [a, b] = p[i], [c, d] = p[i + 1], l = Math.hypot(c - a, d - b) || 1, x = a - (d - b) / l * 4.4, y = b + (c - a) / l * 4.4; if (!inside(LAKE, x, y)) put(glow(x, y, 5, "#ffcf6a", 0.28), circ(x, y, 1.2, "#ffe9a0", DARK)); }
	for (const [x, y, n] of [[378, 338, 12], [206, 270, 4], [470, 128, 6], [354, 112, 2], [606, 352, 8], [510, 540, 5], [368, 692, 9], [606, 678, 6], [226, 726, 8], [204, 424, 6]]) count(x, y, n, "friend");
	frame();
	label(340, 386, "The Great Tree", "", 27); label(165, 362, "Hall of the Seed", "a tree from their home", 23); label(112, 62, "The Ivy Steps", "", 21); label(424, 60, "The Dragon Watch", "", 24); label(318, 128, "The Nest", "three dragon eggs", 21); label(500, 272, "The Moon Garden", "", 20); label(548, 452, "The Marble Baths", "", 24); label(466, 584, "The Star Terrace", "", 21); label(325, 712, "The Gold Dome", "crystal garden, shops, beds", 24); label(192, 580, "Lily Lake", "", 22); label(314, 512, "Goose Bridge", "", 19, "start"); label(560, 682, "packing up", "", 19); label(585, 592, "already gone", "", 18); label(180, 772, "The Hanging Homes", "", 21); label(470, 762, "parking", "", 18);
	way(8, 630, "&#8592; the Gnome Forest", "start"); way(520, 22, "&#8593; the Dragonfields (gate)", "start"); way(262, 792, "&#8595; the magic race track", "start");
	panel("The Elves", [[dash("#4a3f5c", 18) + dash("#c4b4cc", 14), "Road, round the town"], [dash("#3a3560", 13) + dash("#aba6dc", 9), "Stone path with lights"], ['<circle cx="28" r="13" fill="#3f78b8" stroke="#1c1830" stroke-width="2"/><path d="M28 -13V13M15 0H41M19 -9L37 9M37 -9L19 9" stroke="#cfeaff" stroke-width="1.6"/>', "Home, hanging in a tree"], ['<path d="M28 -18L35 -8V10H21V-8Z" fill="#9fe0ff" stroke="#1c1830" stroke-width="2"/>', "Crystal: keeps the purple out"], ['<rect x="17" y="-11" width="22" height="22" fill="#b98a52" stroke="#2b2116" stroke-width="2"/><path d="M17 -11L39 11" stroke="#5f4126" stroke-width="2"/>', "Crates: they won't stay"]], "Safe: no fights", [["friend", "Elves (how many)"]], "elves_map.svg");
	console.log("elves", W, H);
}

// ============================================ What the town feels like ============================================
{
	const w = 2300, h = 1200, s = [], f = n => (+n).toFixed(1), IN = 'stroke="#14102a" stroke-width="4" stroke-linejoin="round"'; let sd = 12; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	const lg = (id, ...c) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${c.map((k, i) => `<stop offset="${i / (c.length - 1)}" stop-color="${k}"/>`).join("")}</linearGradient>`, rg = (id, c) => `<radialGradient id="${id}"><stop offset="0" stop-color="${c}" stop-opacity="0.8"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`;
	s.push(`<defs>${lg("s", "#120f38", "#43308c", "#b070c8")}${lg("g", "#3f8a62", "#173a34")}${lg("lk", "#8a70d8", "#2a48a8", "#1c2670")}${lg("tr", "#8fc0f0", "#5f8cd0", "#4a68b0")}${lg("pk", "#ffc0e6", "#e080c0")}${lg("au", "#ffe08a", "#c98a30")}${lg("bt", "#3fe0dc", "#1898b0")}${rg("b", "#8fd0ff")}${rg("y", "#ffd27a")}${rg("v", "#c060ff")}<clipPath id="c"><rect x="50" y="110" width="2200" height="1040" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><text x="52" y="78" font-size="46" font-weight="800">The town of the elves</text><g clip-path="url(#c)"><rect width="${w}" height="760" fill="url(#s)"/>`);
	for (let i = 0; i < 260; i++) s.push(`<circle cx="${f(rr() * w)}" cy="${f(110 + rr() * 420)}" r="${f(0.6 + rr() * 2)}" fill="#fff" opacity="${f(0.4 + rr() * 0.6)}"/>`);
	// Far away: the purple glow of the Dragonfields and a dragon in the sky
	s.push(`<ellipse cx="1290" cy="660" rx="520" ry="190" fill="url(#v)"/><path d="M0 700Q200 640 420 676T900 650Q1100 610 1260 650T1700 640Q2000 620 2300 670V800H0Z" fill="#2a2260"/>`);
	s.push(`<g transform="translate(1290 250) scale(1.25)" fill="#1a1238"><path d="M-10 0Q-60 -70 -150 -60Q-110 -44 -112 -20Q-84 -34 -72 -8Q-50 -20 -34 6Q-10 18 14 8Q40 -20 62 -8Q72 -34 100 -22Q98 -46 138 -64Q52 -72 14 -4Z"/><path d="M-30 6Q-70 30 -104 14Q-86 34 -60 30Q-30 28 -6 16ZM10 8Q34 22 48 10L70 12L54 0Q40 -8 22 0Z"/></g>`);
	const bush = (x, y, r, c) => s.push(`<circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="${c}"/>`);
	for (let i = 0; i < 70; i++) bush(rr() * w, 700 + rr() * 50, 30 + rr() * 40, ["#2f4a78", "#3a3f86", "#2f5f6a", "#5a4a98"][i % 4]);
	s.push(`<path d="M0 750Q600 720 1150 745T2300 735V${h}H0Z" fill="url(#g)"/>`);
	// Trees that frame it
	const trunk = (x, k, c) => s.push(`<path d="M${x - 60 * k} 800Q${x - 26 * k} 640 ${x - 30 * k} 100H${x + 30 * k}Q${x + 26 * k} 640 ${x + 64 * k} 800Z" fill="${c}"/>`); trunk(760, 0.7, "#2a2a5c"); trunk(1620, 0.8, "#2a2a5c"); trunk(2220, 1.2, "#231f4c"); trunk(930, 0.4, "#34347a");
	// The lake, with lilies
	s.push(`<path d="M640 860Q900 780 1260 790T1760 850Q1830 930 1640 990T1060 1030Q640 1010 640 860Z" fill="url(#lk)" ${IN}/>`);
	const dome = (x, y, k, top, lit, n = 6) => { s.push(`<circle cx="${x}" cy="${y - 80 * k}" r="${230 * k}" fill="url(#${lit})"/><path d="M${x - 120 * k} ${y}V${y - 18 * k}H${x + 120 * k}V${y}Z" fill="#c9bfe4" ${IN}/><rect x="${x - 88 * k}" y="${y - 130 * k}" width="${176 * k}" height="${112 * k}" fill="${lit === "y" ? "#ffe0a0" : "#8fd8ff"}" opacity="0.75"/>`); for (let i = 0; i < n; i++) { const a = x - 96 * k + i * 192 * k / (n - 1); s.push(`<rect x="${f(a - 7 * k)}" y="${y - 134 * k}" width="${14 * k}" height="${116 * k}" fill="#f0eafa" ${IN}/>`); } s.push(`<path d="M${x - 118 * k} ${y - 134 * k}H${x + 118 * k}V${y - 156 * k}H${x - 118 * k}Z" fill="#e6def4" ${IN}/><path d="M${x - 104 * k} ${y - 156 * k}Q${x - 96 * k} ${y - 262 * k} ${x} ${y - 270 * k}Q${x + 96 * k} ${y - 262 * k} ${x + 104 * k} ${y - 156 * k}Z" fill="${top}" ${IN}/>`); for (const b of [-60, -22, 22, 60]) s.push(`<path d="M${x + b * k} ${y - 156 * k}Q${x + b * 0.9 * k} ${y - 236 * k} ${x} ${y - 270 * k}" stroke="#fff2c8" stroke-width="3" fill="none" opacity="0.8"/>`); s.push(`<path d="M${x - 9 * k} ${y - 268 * k}L${x} ${y - 330 * k}L${x + 9 * k} ${y - 268 * k}Z" fill="#f2c14e" ${IN}/>`); };
	dome(1400, 800, 0.95, "url(#au)", "y", 8); dome(1600, 806, 0.42, "#4a8fc8", "b", 5); dome(1010, 806, 0.5, "#6fae98", "b", 5);
	for (let i = 0; i < 16; i++) { const y = 800 + rr() * 170, x = 1400 + (rr() - 0.5) * 200; s.push(`<path d="M${f(x)} ${f(y + 20)}h${f(30 + rr() * 60)}" stroke="#ffd98a" stroke-width="5" opacity="0.5" stroke-linecap="round"/>`); }
	// The arched bridge with its goose
	s.push(`<path d="M740 900Q880 760 1060 880L1090 930H1040Q890 800 790 944L716 946Z" fill="#9a90d0" ${IN}/><path d="M736 862Q880 716 1070 846" stroke="#e6def4" stroke-width="12" fill="none"/>`); for (let i = 0; i < 12; i++) { const t = i / 11, x = 736 + 334 * t, y = (1 - t) * (1 - t) * 862 + 2 * t * (1 - t) * 716 + t * t * 846; s.push(`<path d="M${f(x)} ${f(y)}v42" stroke="#e6def4" stroke-width="7"/>`); } for (const [x, y] of [[730, 862], [1076, 850]]) s.push(`<rect x="${x - 14}" y="${y}" width="28" height="74" fill="#c9bfe4" ${IN}/><circle cx="${x}" cy="${y - 12}" r="17" fill="#e6def4" ${IN}/>`);
	for (let i = 0; i < 36; i++) { const x = 720 + rr() * 980, y = 900 + rr() * 100; if (x > 1560 && y < 910 || x < 800 && y > 970 || x < 1100 && y < 950 || x > 1500 && y > 975) continue; s.push(`<ellipse cx="${f(x)}" cy="${f(y)}" rx="26" ry="8" fill="#4fa060" stroke="#1c3a2c" stroke-width="2"/>`); if (i % 3 === 0) s.push(`<path d="M${f(x - 12)} ${f(y - 3)}L${f(x - 6)} ${f(y - 18)}L${f(x)} ${f(y - 6)}L${f(x + 6)} ${f(y - 18)}L${f(x + 12)} ${f(y - 3)}Z" fill="#e6a0f0" stroke="#5a2f78" stroke-width="2"/>`); }
	// The Great Tree: glowing windows on floors round a blue trunk
	s.push(`<circle cx="360" cy="420" r="430" fill="url(#b)"/><path d="M180 900Q262 760 270 560Q276 330 250 60H470Q440 330 452 560Q462 770 600 890Q540 884 500 860Q470 900 476 960Q440 900 400 866Q360 900 352 968Q330 900 300 872Q250 886 180 900Z" fill="url(#tr)" ${IN}/>`); for (const x of [300, 340, 390, 424]) s.push(`<path d="M${x} 840Q${x + 14} 600 ${x - 8} 320" stroke="#3f5f9c" stroke-width="5" fill="none" opacity="0.7"/>`);
	const floor = (x, y, k) => { s.push(`<path d="M${x - 150 * k} ${y}Q${x} ${y + 60 * k} ${x + 150 * k} ${y}L${x + 120 * k} ${y - 22 * k}H${x - 120 * k}Z" fill="#4a5a9c" ${IN}/><rect x="${x - 112 * k}" y="${y - 130 * k}" width="${224 * k}" height="${118 * k}" fill="#2f3a78" ${IN}/>`); for (let i = 0; i < 5; i++) { const a = x - 92 * k + i * 46 * k; s.push(`<path d="M${f(a - 15 * k)} ${y - 22 * k}V${y - 88 * k}Q${f(a)} ${y - 126 * k} ${f(a + 15 * k)} ${y - 88 * k}V${y - 22 * k}Z" fill="#a8e6ff" stroke="#14102a" stroke-width="3"/><path d="M${f(a)} ${y - 108 * k}V${y - 22 * k}" stroke="#3f78b8" stroke-width="3"/>`); } s.push(`<path d="M${x - 146 * k} ${y - 130 * k}Q${x} ${y - 250 * k} ${x + 146 * k} ${y - 130 * k}Z" fill="#3a5fb0" ${IN}/>`); for (const a of [-120, -60, 60, 120]) s.push(`<path d="M${x + a * k} ${y + 8 * k}v${f((50 + Math.abs(a) * 0.5) * k)}" stroke="#cfeaff" stroke-width="3"/><circle cx="${x + a * k}" cy="${f(y + (62 + Math.abs(a) * 0.5) * k)}" r="${9 * k}" fill="#e6f8ff"/>`); };
	s.push(`<path d="M440 560Q540 530 584 500" stroke="#5f8cd0" stroke-width="36" fill="none" stroke-linecap="round"/><path d="M280 660Q190 640 150 610" stroke="#5f8cd0" stroke-width="30" fill="none" stroke-linecap="round"/>`); floor(360, 420, 1.25); floor(590, 500, 0.62); floor(140, 610, 0.55);
	s.push(`<path d="M250 890Q400 850 470 760Q500 700 440 640Q340 600 280 680" stroke="#14102a" stroke-width="30" fill="none" stroke-linecap="round"/><path d="M250 890Q400 850 470 760Q500 700 440 640Q340 600 280 680" stroke="#b8d8ff" stroke-width="22" fill="none" stroke-linecap="round"/>`);
	for (let i = 0; i < 40; i++) { const x = rr() * w, y = 110 + rr() * 70; if (x > 1000 && x < 1560) continue; bush(x, y, 46 + rr() * 50, ["#274a5c", "#2f3f78", "#2f5f5a", "#54408c"][i % 4]); }
	// Homes on strings of light
	const pod = (x, y, k) => { s.push(`<path d="M${x} 110V${y - 100 * k}" stroke="#cfeaff" stroke-width="3" opacity="0.6"/>`); for (let b = 130; b < y - 100 * k; b += 26) s.push(`<circle cx="${x + (b % 4) - 2}" cy="${b}" r="5" fill="#e6f8ff"/>`); s.push(`<circle cx="${x}" cy="${y}" r="${170 * k}" fill="url(#b)"/><path d="M${x} ${y - 110 * k}Q${x + 24 * k} ${y - 30 * k} ${x + 96 * k} ${y + 10 * k}Q${x + 70 * k} ${y + 70 * k} ${x} ${y + 74 * k}Q${x - 70 * k} ${y + 70 * k} ${x - 96 * k} ${y + 10 * k}Q${x - 24 * k} ${y - 30 * k} ${x} ${y - 110 * k}Z" fill="#4f8ac8" ${IN}/><path d="M${x} ${y - 110 * k}Q${x - 6 * k} 0 ${x} ${y + 74 * k}" stroke="none" fill="none"/><path d="M${x - 96 * k} ${y + 10 * k}Q${x} ${y + 44 * k} ${x + 96 * k} ${y + 10 * k}" stroke="#cfeaff" stroke-width="4" fill="none"/><ellipse cx="${x}" cy="${y + 2 * k}" rx="${20 * k}" ry="${26 * k}" fill="#ffe9a8" ${IN}/>`); }; pod(820, 530, 0.75); pod(960, 420, 0.5); pod(1690, 500, 0.6);
	// The Marble Baths, with pink light
	s.push(`<circle cx="2030" cy="640" r="380" fill="url(#y)" opacity="0.35"/><rect x="1800" y="520" width="440" height="300" fill="url(#pk)" ${IN}/>`); for (let i = 0; i < 4; i++) s.push(`<path d="M${1846 + i * 110} 806V650Q${1876 + i * 110} 600 ${1906 + i * 110} 650V806Z" fill="#c868b0" opacity="0.6"/>`); s.push(`<path d="M1770 520H2270V470H1770Z" fill="#efe8f8" ${IN}/><path d="M1760 470L2020 350L2280 470Z" fill="#e2d8f0" ${IN}/><path d="M1850 452L2020 374L2190 452Z" fill="#c4b6e0" stroke="#14102a" stroke-width="3"/><path d="M1960 444Q1970 404 2006 412Q2024 384 2040 412Q2076 402 2084 444Q2050 428 2022 444Q1990 428 1960 444Z" fill="#f4eefc" stroke="#14102a" stroke-width="3"/>`);
	for (let i = 0; i < 5; i++) { const x = 1806 + i * 108; s.push(`<path d="M${x - 20} 820V806H${x - 15}L${x - 12} 546H${x - 20}V520H${x + 20}V546H${x + 12}L${x + 15} 806H${x + 20}V820Z" fill="#f4eefc" ${IN}/><path d="M${x - 4} 550V804M${x + 5} 550V804" stroke="#c4b6e0" stroke-width="3"/>`); } s.push(`<path d="M1760 820H2300V846H1740ZM1740 846H2300V872H1716Z" fill="#dcd2ee" ${IN}/><path d="M1700 872H2300V1060Q1960 1080 1690 960Q1660 910 1700 872Z" fill="url(#bt)" ${IN}/>`); for (let i = 0; i < 5; i++) s.push(`<path d="M${1800 + i * 108} 884v${60 + i * 22}" stroke="#ffc8ec" stroke-width="16" opacity="0.5" stroke-linecap="round"/>`); s.push(`<path d="M1730 910Q1980 1040 2300 1020M1760 890Q1990 1000 2300 980" stroke="#1d4a80" stroke-width="9" fill="none" opacity="0.7" stroke-dasharray="36 10"/>`);
	// The path, flowers and crystals in front
	s.push(`<path d="M520 1180Q640 1060 700 1000Q740 960 716 930H800Q820 980 800 1030Q770 1090 800 1180Z" fill="#4a4488"/>`); for (let i = 0; i < 26; i++) { const t = i / 26, y = 940 + t * 230, k = 0.5 + t, c = 758 - t * t * 90; s.push(`<ellipse cx="${f(c + (i % 3 - 1) * 46 * k)}" cy="${f(y)}" rx="${f(27 * k)}" ry="${f(11 * k)}" fill="${["#b0a8e6", "#9a92d8", "#c0b8ee"][i % 3]}" stroke="#4a4488" stroke-width="3"/>`); }
	const cry = (x, y, k, c) => { s.push(`<circle cx="${x}" cy="${y - 50 * k}" r="${130 * k}" fill="url(#${c === "#8fe0ff" ? "b" : "v"})" opacity="0.7"/>`); for (const [a, q, r] of [[-34, 0.62, -16], [36, 0.7, 14], [0, 1, 0]]) s.push(`<g transform="translate(${x + a * k} ${y}) rotate(${r}) scale(${k * q})"><path d="M-24 0V-104L0 -150L24 -104V0Z" fill="${c}" ${IN}/><path d="M-24 0V-104L0 -150V0Z" fill="#fff" opacity="0.4"/></g>`); };
	for (let i = 0; i < 330; i++) { const x = rr() * w, y = 910 + rr() * 250; if (x > 640 && y < 1040 && x < 1860 || x > 1660 && y < 1090 || Math.abs(x - 690) < 170 || x > 1100 && x < 1520 && y > 1040) continue; const k = (y - 780) / 260; s.push(`<path d="M${f(x)} ${f(y)}v${f(-22 * k)}" stroke="#4fae62" stroke-width="3"/><circle cx="${f(x)}" cy="${f(y - 24 * k)}" r="${f(6 * k)}" fill="${["#f080c0", "#a78bff", "#ffb0dc", "#ff9a5a", "#8fc8ff"][i % 5]}"/><circle cx="${f(x)}" cy="${f(y - 24 * k)}" r="${f(2 * k)}" fill="#fff"/>`); }
	cry(120, 1130, 0.9, "#c48cf0"); cry(1640, 1140, 0.8, "#8fe0ff"); cry(960, 1140, 0.7, "#8fe0ff"); cry(2130, 1150, 0.85, "#c48cf0");
	s.push(`<g transform="translate(860 1070)"><ellipse rx="52" ry="30" fill="#fff" ${IN}/><path d="M26 -12Q44 -50 36 -86Q38 -108 60 -104Q70 -96 58 -84Q62 -40 48 4Z" fill="#fff" ${IN}/><path d="M64 -100l22 8l-22 6z" fill="#f08a3a" ${IN}/><circle cx="54" cy="-96" r="4" fill="#14102a"/><path d="M-6 28v18M12 28v18" stroke="#f08a3a" stroke-width="6"/></g>`); for (let i = 0; i < 3; i++) s.push(`<g transform="translate(${760 - i * 42} ${1098 + i * 8})"><ellipse rx="15" ry="11" fill="#ffd24a" ${IN}/><circle cx="12" cy="-12" r="9" fill="#ffd24a" ${IN}/><path d="M20 -12h9" stroke="#f08a3a" stroke-width="5"/></g>`);
	// Elves: tall, calm, in long robes; one draws a dragon, one packs a crate
	const elf = (x, y, k, robe, hair, skin, arm) => s.push(`<g transform="translate(${x} ${y}) scale(${k} ${Math.abs(k)})"><path d="M-44 0Q-30 -110 -24 -176H24Q30 -110 46 0Z" fill="${robe}" ${IN}/><path d="M-6 -176L0 0" stroke="#f2d48a" stroke-width="6"/><path d="M-28 -120h56" stroke="#f2d48a" stroke-width="6"/>${arm}<path d="M-26 -232Q-40 -160 -28 -128H28Q40 -160 26 -232Z" fill="${hair}" ${IN}/><rect x="-8" y="-188" width="16" height="18" fill="${skin}"/><path d="M-18 -214L-50 -232L-19 -202ZM18 -214L50 -232L19 -202Z" fill="${skin}" ${IN}/><ellipse cy="-212" rx="21" ry="26" fill="${skin}" ${IN}/><path d="M-22 -212Q-24 -246 0 -246Q24 -246 22 -212Q12 -232 0 -232Q-12 -232 -22 -212Z" fill="${hair}" ${IN}/><circle cx="-8" cy="-210" r="3" fill="#14102a"/><circle cx="8" cy="-210" r="3" fill="#14102a"/><path d="M-5 -197h10" stroke="#14102a" stroke-width="3"/><path d="M-20 -234Q0 -224 20 -234" stroke="#f2c14e" stroke-width="5" fill="none"/></g>`);
	const crate = (x, y, k) => s.push(`<g transform="translate(${x} ${y}) scale(${k})"><rect x="-60" y="-90" width="120" height="90" fill="#b98a52" ${IN}/><path d="M-60 -70H60M-60 -20H60M-44 -70L44 -20" stroke="#6b4526" stroke-width="7"/></g>`);
	crate(1350, 1130, 1); crate(1476, 1136, 0.9); crate(1410, 1042, 0.85); s.push(`<path d="M1374 966Q1386 920 1410 920Q1434 920 1446 966Z" fill="#b040d0" ${IN}/><path d="M1392 944l10 10l10 -10l10 10l10 -10" stroke="#f0c8ff" stroke-width="4" fill="none"/>`);
	elf(1250, 1136, 0.95, "#3f8a78", "#f0e6c0", "#e8c4a4", `<path d="M20 -164Q60 -130 84 -112" stroke="#14102a" stroke-width="26" fill="none" stroke-linecap="round"/><path d="M20 -164Q60 -130 84 -112" stroke="#3f8a78" stroke-width="18" fill="none" stroke-linecap="round"/>`);
	elf(1130, 1120, 0.9, "#6a5ac0", "#3a2a3a", "#a87858", `<path d="M-20 -160Q-50 -120 -30 -100" stroke="#14102a" stroke-width="24" fill="none" stroke-linecap="round"/><path d="M-20 -160Q-50 -120 -30 -100" stroke="#6a5ac0" stroke-width="16" fill="none" stroke-linecap="round"/><path d="M-64 -126L-6 -134L-2 -86L-58 -78Z" fill="#fbf4e0" ${IN}/><path d="M-50 -100Q-40 -120 -30 -104Q-22 -122 -14 -104" stroke="#7a2fa0" stroke-width="5" fill="none"/>`);
	const fly = (x, y, k, c, r) => s.push(`<g transform="translate(${x} ${y}) rotate(${r}) scale(${k})"><path d="M0 0Q-30 -44 -46 -20Q-46 2 0 4Q46 2 46 -20Q30 -44 0 0ZM0 4Q-34 10 -24 30Q-10 34 0 6Q10 34 24 30Q34 10 0 4Z" fill="${c}" ${IN}/><path d="M0 -8V16" stroke="#14102a" stroke-width="6" stroke-linecap="round"/></g>`); fly(580, 900, 0.8, "#4fb8ff", -20); fly(470, 1080, 1, "#ffa83a", 18); fly(1010, 960, 0.6, "#ffa83a", 30); fly(1780, 1100, 0.9, "#4fb8ff", 12); fly(1220, 700, 0.5, "#f080d0", -14); fly(260, 1010, 0.7, "#f080d0", 24);
	for (let i = 0; i < 46; i++) s.push(`<circle cx="${f(rr() * w)}" cy="${f(480 + rr() * 560)}" r="${f(2.5 + rr() * 3)}" fill="#fff0a0"/>`);
	const tt = (a, b, t, z = 26) => s.push(`<text x="${a}" y="${b}" font-size="${z}" font-weight="700" text-anchor="middle" ${HALO}>${t}</text>`);
	s.push("</g>", `<rect x="50" y="110" width="2200" height="1040" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`); tt(360, 990, "The Great Tree", 32); tt(1400, 470, "The Gold Dome"); tt(2020, 336, "The Marble Baths"); tt(1300, 360, "what they came for", 22); tt(1412, 1140, "packing up", 24); tt(890, 720, "Goose Bridge", 22);
	fs.writeFileSync(path.join(__dirname, "../docs/elves_view.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
