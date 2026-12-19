// Draws docs/south_farms_map.svg: the South Farms, tainted by mana and witches (1370 x 800 m, north is up; GDD §48).
// x and y are the world's x - 1270 and z + 4830.   node tools/draw_south_farms_map.js   (then svg to png)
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
	put(`<path d="M${px} ${ny + 110}h${200 * S}m0 -9v18m${-200 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 200 * S + 16}" y="${ny + 117}" font-size="21">200 metres</text>`);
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


// ============================================ The South Farms ============================================
start(1.5, 1370, 800, 47);
const MAIN = smooth([[60, 66], [104, 92], [196, 160], [262, 222], [330, 274], [440, 330], [540, 300], [650, 340], [740, 430], [860, 440], [960, 520], [1080, 540], [1180, 620], [1250, 700], [1300, 840]]);
const WEST = smooth([[-30, 436], [60, 420], [150, 350], [230, 300], [300, 262]]);
const DIRT = [smooth([[440, 330], [480, 210], [590, 130], [730, 104], [830, 180], [850, 300], [860, 440]]), smooth([[540, 300], [520, 430], [560, 560], [690, 640], [850, 660], [980, 620], [1080, 540]]), smooth([[150, 350], [180, 450], [270, 560], [400, 610], [560, 560]]), smooth([[960, 520], [1040, 420], [1180, 370], [1290, 410], [1300, 540], [1180, 620]])];
const EDGE = [[150, -20], [300, 24], [430, 60], [560, 30], [780, 22], [900, 90], [918, 270], [1000, 330], [1190, 306], [1345, 345], [1352, 560], [1350, 820], [1160, 790], [1060, 715], [880, 748], [700, 770], [560, 740], [400, 722], [240, 730], [110, 640], [50, 500], [-30, 470], [-30, 380], [20, 400], [130, 20]];
const PIER = smooth([[398, 609], [388, 660], [396, 714]]), PATH = smooth([[-20, 842], [80, 756], [220, 726], [342, 714], [396, 714], [470, 738], [594, 788], [700, 822]]);
ROADS = [[MAIN, 7], [WEST, 7], ...DIRT.map(p => [p, 5]), [PIER, 5], [PATH, 3]];
const anyRoad = (x, y) => Math.min(...ROADS.map(([l, h]) => near(l, x, y) - h));

// The ground: green round the farmers' hub, dead further out, blue-violet where mana leaked, black-red where the witches worked
ground("#a39a5c", ["#98904f", "#aea768", "#8f8a55"]);
const stain = (n, cx, cy, rx, ry, r, cols, op) => { for (let i = 0; i < n; i++) { const a = rnd() * 6.283, k = Math.sqrt(rnd()); put(blob(cx + Math.cos(a) * rx * k, cy + Math.sin(a) * ry * k, r * (0.6 + rnd() * 0.8), cols[i % cols.length], 0.22, `opacity="${op}"`)); } };
stain(70, 210, 250, 190, 170, 52, ["#7fae52", "#8bb95c", "#74a24a"], 0.55);
stain(60, 400, 500, 230, 110, 46, ["#8f8fc4", "#7f9ab8", "#9a8ac2"], 0.3);
stain(90, 730, 590, 240, 110, 52, ["#7f78c9", "#6f8fd0", "#9177c6"], 0.4);
stain(90, 1180, 560, 190, 200, 56, ["#6f6bd0", "#5f94d8", "#8a6fd0"], 0.5);
stain(110, 660, 170, 240, 120, 50, ["#5f3038", "#4a2a33", "#743a3c"], 0.42);
stain(44, 940, 410, 100, 80, 46, ["#4a1f3c", "#6a2a55", "#3b1c38"], 0.5);
// Lake Sally in the south-west
put(`<path d="${curve([[-20, 860], [68, 785], [200, 755], [343, 741], [470, 769], [584, 820], [650, 860]])}Z" fill="#4f9fc2" stroke="#d9c48a" stroke-width="10"/>`);

// Fields in stripes
let fid = 0; const FIELDS = [];
function field(p, rot, base, stripe, gapm, plant) {
	const id = "s" + fid++, cx = p.reduce((a, q) => a + q[0], 0) / p.length, cy = p.reduce((a, q) => a + q[1], 0) / p.length; let s = ""; FIELDS.push(p);
	for (let v = -200; v < 200; v += gapm) s += `<path d="M${-200 * S} ${(v * S).toFixed(1)}H${200 * S}" stroke="${stripe}" stroke-width="${(gapm * 0.42 * S).toFixed(1)}"/>`;
	put(`<clipPath id="${id}"><path d="${shape(p)}"/></clipPath><g clip-path="url(#${id})"><path d="${shape(p)}" fill="${base}"/>${at(cx, cy, rot, s)}</g><path d="${shape(p)}" fill="none" stroke="#4b4030" stroke-width="4" stroke-linejoin="round" opacity="0.7"/>`);
	if (plant) for (let k = 0; k < 700; k++) { const x = cx + rnd() * 300 - 150, y = cy + rnd() * 300 - 150; if (inside(p, x, y) && near([...p, p[0]], x, y) > 4) put(plant(x, y)); }
}
const WHEAT = ["#dcb54a", "#c79d35"], DEAD = ["#a08a5f", "#8a744c"], BLACK = ["#3a2730", "#24161d"], GLOW = ["#6fc3d8", "#4f9fc8"];
// good fields round the hub
field([[190, 40], [300, 54], [352, 120], [322, 190], [262, 178], [206, 124]], 20, ...WHEAT, 8); field([[372, 96], [430, 110], [450, 190], [420, 284], [352, 240], [346, 196]], 75, "#7a5a36", "#6a4c2c", 8, (x, y) => rnd() < 0.5 ? circ(x, y, 2.2, "#7fbf5a", 'stroke="#3d6b2c" stroke-width="1"') : "");
field([[118, 170], [176, 180], [222, 236], [196, 288], [140, 318], [84, 336]], -30, ...WHEAT, 8);
// dead and strange ones
field([[470, 350], [526, 330], [506, 400], [500, 460], [440, 440], [420, 372]], 40, ...DEAD, 8); field([[570, 336], [640, 366], [704, 436], [640, 500], [556, 490], [546, 400]], -25, ...DEAD, 8);
field([[500, 232], [596, 158], [722, 132], [804, 196], [822, 300], [836, 412], [752, 406], [668, 320], [560, 276], [474, 306]], 62, ...BLACK, 7);
field([[1106, 660], [1180, 660], [1226, 720], [1250, 790], [1160, 770], [1090, 704]], -35, ...GLOW, 8, (x, y) => rnd() < 0.35 ? circ(x, y, 1.6, "#e6fbff", 'opacity="0.9"') : "");
field([[600, 660], [690, 676], [800, 692], [780, 742], [660, 744], [590, 712]], 8, ...GLOW, 8, (x, y) => rnd() < 0.35 ? circ(x, y, 1.6, "#e6fbff", 'opacity="0.9"') : "");
field([[888, 120], [902, 240], [872, 280], [862, 180]], 85, ...DEAD, 8);
// Ways through the black corn
const MAZE = [[[486, 262], [560, 232], [600, 190], [660, 212], [720, 176]], [[600, 190], [628, 262], [700, 262], [740, 320], [800, 300]], [[660, 212], [700, 262]], [[740, 320], [762, 384]], [[720, 176], [770, 220], [740, 320]], [[560, 232], [628, 262]]].map(smooth);
put(...MAZE.map(p => wide(p, 9, "#6d4a4a")), ...MAZE.map(p => wide(p, 6, "#8a6258")));

// Roads
const GOOD = MAIN.slice(0, MAIN.findIndex(p => p[0] > 470) + 1), BROKEN = MAIN.slice(GOOD.length - 1);
const streets = () => { put(...DIRT.map(p => wide(p, 12, "#5f4a30")), ...DIRT.map(p => wide(p, 9, "#b58f5e")), wide(WEST, 16, "#6f6a5f"), wide(GOOD, 16, "#6f6a5f"), wide(WEST, 12.5, "#a8a297"), wide(GOOD, 12.5, "#a8a297"), wide(GOOD, 1.2, "#f3ecd6", 'stroke-dasharray="14 12"'), wide(WEST, 1.2, "#f3ecd6", 'stroke-dasharray="14 12"')); };
streets();
// The road breaks down: cracks after the hub, then holes, then loose slabs with mana in between, and one crater
const CRATER = [1018, 531];
function brokenRoad() {
	put(wide(BROKEN, 15, "#6b5a40", 'opacity="0.85"'), wide(BROKEN, 11, "#8a7350", 'opacity="0.9"'));
	const step = 5.2; let d = 0, next = 0;
	for (let i = 1; i < BROKEN.length; i++) {
		const [ax, ay] = BROKEN[i - 1], [bx, by] = BROKEN[i], l = Math.hypot(bx - ax, by - ay), r = Math.atan2(by - ay, bx - ax);
		for (; next < d + l; next += step) {
			const f = (next - d) / l, x = ax + (bx - ax) * f, y = ay + (by - ay) * f, k = Math.max(0, Math.min(1, (x - 470) / 720));
			if (Math.hypot(x - CRATER[0], y - CRATER[1]) < 17) continue;
			for (const lane of [-4.2, 0, 4.2]) {
				if (rnd() < k * 0.72 - 0.02) { if (x > 820 && rnd() < 0.3) put(blob(x - Math.sin(r) * lane, y + Math.cos(r) * lane, 2.2, "#63c8f5", 0.3, 'opacity="0.8"')); continue; }
				const s = k * 2.2, jx = (rnd() - 0.5) * s, jy = (rnd() - 0.5) * s, w = step + 0.5 - k * 1.5, h = 4.7 - k * 0.9, c = () => (rnd() - 0.5) * (0.3 + k * 1.6), q = [[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]].map(([a, b]) => ((a + c()) * S).toFixed(1) + " " + ((b + c()) * S).toFixed(1));
				put(at(x - Math.sin(r) * lane + jx, y + Math.cos(r) * lane + jy, deg(r) + (rnd() - 0.5) * 34 * k, `<path d="M${q.join("L")}Z" fill="${["#a8a297", "#9c968b", "#b0aa9f"][Math.floor(rnd() * 3)]}" ${k > 0.12 ? 'stroke="#4b463d" stroke-width="1.2"' : ""}/>`));
			}
			if (k < 0.3 && Math.floor(next / step) % 2) put(at(x, y, deg(r), R(4, 1.2, "#f3ecd6", "")));
			if (rnd() < 0.1 + k * 0.1) { const e = (rnd() - 0.5) * 8; put(at(x, y, deg(r) + 90, `<path d="M${-9} ${e}l5 -4l4 6l5 -5l5 4" fill="none" stroke="#3a342b" stroke-width="2"/>`)); }
		}
		d += l;
	}
	put(blob(...CRATER, 19, "#5b4a34", 0.14), blob(...CRATER, 14.5, "#2b2430", 0.14, INK), blob(CRATER[0] + 1, CRATER[1] + 1, 8.5, "#3f7fe0", 0.18), blob(CRATER[0], CRATER[1], 5, "#63c8f5", 0.2));
	for (const p of DIRT) for (let i = 4; i < p.length - 4; i++) { const [x, y] = p[i], k = (x - 640) / 600; if (k > 0 && rnd() < k * 0.75) put(blob(x + rnd() * 6 - 3, y + rnd() * 6 - 3, 1.6 + rnd() * 2.2, x > 900 && rnd() < 0.4 ? "#5fa8e0" : "#5b4630", 0.25)); }
}
// The City's wall in the west
const WALL = [[137, -20], [6, 408], [-60, 388]]; put(wide(WALL.map(([x, y]) => [x + 22, y + 6]), 14, "#4f9fc2"), wide(WALL, 10, "#4b4640"), wide(WALL, 6.5, "#9a958a"), at(125, 106, 34, R(20, 16, "#a8a297")), at(104, 92, 34, R(14, 26, "#e2cf9a") + R(16, 8, "#6f7690", INK, 0, -14) + R(16, 8, "#6f7690", INK, 0, 14)));

// Mana: puddles that glow
const puddle = (x, y, r) => put(blob(x, y, r * 1.7, "#7fe3ff", 0.15, 'opacity="0.22"'), blob(x, y, r, "#3f7fe0", 0.18, 'stroke="#2b3f8a" stroke-width="2"'), blob(x - r * 0.1, y - r * 0.1, r * 0.6, "#63c8f5", 0.2), circ(x - r * 0.25, y - r * 0.25, r * 0.18, "#eafcff"));
for (const [x, y, r] of [[222, 420, 9], [320, 400, 11], [470, 520, 13], [345, 545, 10], [480, 640, 14], [620, 600, 13], [660, 560, 9], [820, 560, 16], [890, 590, 11], [760, 610, 9], [930, 680, 18], [1020, 470, 12], [1100, 440, 15], [1250, 450, 13], [1230, 560, 16], [1120, 590, 10], [1310, 640, 17], [1200, 700, 10], [1060, 660, 9]]) puddle(x, y, r);
// Giant vegetables
const bigCabbage = (x, y, r) => put(circ(x + 3, y + 4, r, "#1c2a18", 'opacity="0.35"'), blob(x, y, r, "#5fa84a", 0.1, INK), blob(x, y, r * 0.72, "#86c766", 0.12), blob(x, y, r * 0.4, "#c5ecA0", 0.12));
const bigPumpkin = (x, y, r) => put(circ(x + 3, y + 4, r, "#2a2a12", 'opacity="0.35"'), circ(x, y, r, "#e8801f", INK), ...[0.75, 0.42].map(k => at(x, y, 0, `<ellipse rx="${r * k * S}" ry="${r * S}" fill="none" stroke="#a9530f" stroke-width="2"/>`)), circ(x, y, r * 0.16, "#3f6b25", INK));
const bigCarrot = (x, y, r, l) => put(at(x + 3, y + 4, r, `<path d="M${-l * S} 0L${l * 0.6 * S} ${-l * 0.3 * S}V${l * 0.3 * S}Z" fill="#1c2a18" opacity="0.3"/>`), at(x, y, r, `<path d="M${-l * S} 0L${l * 0.6 * S} ${-l * 0.3 * S}Q${l * 0.85 * S} 0 ${l * 0.6 * S} ${l * 0.3 * S}Z" fill="#ee7a2a" ${INK}/><path d="M${l * 0.7 * S} 0l14 -12M${l * 0.7 * S} 0l18 0M${l * 0.7 * S} 0l14 12" stroke="#3f8f3a" stroke-width="5" stroke-linecap="round"/>`));
for (const [x, y, r] of [[300, 470, 14], [412, 470, 13], [352, 430, 9], [240, 490, 9], [430, 550, 11]]) bigCabbage(x, y, r); for (const [x, y, r] of [[362, 490, 15], [270, 430, 10], [390, 560, 9]]) bigPumpkin(x, y, r); bigCarrot(320, 516, 24, 22); bigCarrot(404, 416, -38, 18); bigCarrot(228, 452, 70, 13);
// Floating pieces of field
for (const [x, y, r] of [[690, 540, 19], [738, 506, 14], [774, 552, 22], [724, 586, 12], [830, 508, 12], [826, 610, 13]]) { put(blob(x + 13, y + 19, r * 0.95, "#1c1a3a", 0.1, 'opacity="0.35"'), blob(x + 2, y + 5, r, "#5b4128", 0.12, INK), blob(x, y, r, "#8fb45c", 0.1, INK), at(x, y, 25, [-0.45, -0.15, 0.15, 0.45].map(k => `<path d="M${-r * 0.6 * S} ${r * k * S}H${r * 0.6 * S}" stroke="#c79d35" stroke-width="4"/>`).join(""))); }

// Witch circles
const circle = (x, y, r) => { put(circ(x, y, r * 1.5, "#d1223a", 'opacity="0.16"'), circ(x, y, r, "#2b1018", 'stroke="#ff4a5a" stroke-width="4"'), circ(x, y, r * 0.72, "none", 'stroke="#ff4a5a" stroke-width="2"')); const p = k => `${X(x + Math.sin(k * 2.513) * r * 0.95)} ${Y(y - Math.cos(k * 2.513) * r * 0.95)}`; put(`<path d="M${p(0)}L${p(1)}L${p(2)}L${p(3)}L${p(4)}Z" fill="none" stroke="#ff4a5a" stroke-width="2.5"/>`); for (let i = 0; i < 5; i++) put(circ(x + Math.sin(i * 1.257) * r * 1.2, y - Math.cos(i * 1.257) * r * 1.2, 1.8, "#ffcf5a", INK)); };
circle(548, 92, 14); circle(770, 258, 13); circle(836, 92, 14); circle(1080, 360, 12);
// The Rotten Heart
put(blob(934, 396, 46, "#2a1226", 0.12, 'stroke="#12060f" stroke-width="4"'), blob(934, 396, 34, "#4a1c44", 0.16)); for (let i = 0; i < 11; i++) { const a = i / 11 * 6.283 + rnd() * 0.3, l = 52 + rnd() * 34; put(line([[934 + Math.cos(a) * 18, 396 + Math.sin(a) * 18], [934 + Math.cos(a + 0.25) * l * 0.6, 396 + Math.sin(a + 0.25) * l * 0.6], [934 + Math.cos(a) * l, 396 + Math.sin(a) * l]], 3.6, "#2a1226")); } put(blob(934, 396, 19, "#b3264a", 0.14, INK), blob(931, 392, 11, "#e0567a", 0.16), circ(928, 389, 3.5, "#7fe3ff"), circ(940, 401, 2.6, "#7fe3ff"));

// --- The hub and the farms ---
KEEP = (x, y) => inside(EDGE, x, y) && !FIELDS.some(p => inside(p, x, y)) && near(WALL, x, y) > 16;
const HUB = [[236, 228], [250, 204], [292, 198], [330, 214], [372, 252], [388, 300], [366, 336], [316, 344], [262, 330], [232, 284]];
put(`<path d="${shape(HUB)}" fill="#c9a66c"/>`); streets(); brokenRoad(); put(wide(PIER, 11, "#5f4a30"), wide(PIER, 8, "#b58f5e"), wide(PATH, 3.4, "#6b5636"), wide(PATH, 2.2, "#e3cf9a", 'stroke-dasharray="12 9"'), at(398, 764, 88, R(60, 7, "#9a6a42") + Array.from({ length: 11 }, (_, k) => `<path d="M${(-30 + k * 6) * S} ${-3.5 * S}v${7 * S}" stroke="#3b2413" stroke-width="2"/>`).join("")), ...[[424, 786, 60, "#a8482c"], [372, 790, 110, "#9a6a42"]].map(([x, y, r, c]) => at(x, y, r, `<path d="M${-9 * S} 0Q${-4 * S} ${-5 * S} ${9 * S} 0Q${-4 * S} ${5 * S} ${-9 * S} 0Z" fill="${c}" ${INK}/>`))); put(blob(306, 268, 21, "#6f6a5f", 0.04), blob(306, 268, 19, "#d8c79c", 0.04));
const YARD = [[[306, 268], [282, 290]], [[306, 268], [316, 296]], [[316, 290], [342, 312]], [[306, 268], [330, 254]]]; put(...YARD.map(p => wide(p, 5, "#e8d6a8"))); put(blob(306, 268, 19, "#d8c79c", 0.04));
put(wide([...HUB, HUB[0]], 5, "#4b3320", 'stroke-dasharray="9 3"'), wide([...HUB, HUB[0]], 2, "#a3713f", 'stroke-dasharray="9 3"'));
for (const [x, y, r] of [[248, 207, 40], [370, 296, 32], [238, 296, -32]]) put(at(x, y, r, R(13, 17, "#a8a297", "") + R(4, 5, "#7a5330", INK, 0, -10.5) + R(4, 5, "#7a5330", INK, 0, 10.5)));
const b = (x, y, w, h, r, col, name) => B.push({ x, y, w, h, r, col, name });
b(298, 222, 26, 15, 36, "#a8402f", "Great barn"); b(336, 246, 18, 12, 36, "#9a6a3c", "Kitchen"); b(264, 264, 17, 11, -32, "#c9a24e", "Sleeping house"); b(282, 306, 20, 13, -30, "#8a5a3a", "Farm shop"); b(322, 310, 18, 12, 30, "#c9a24e", "Workshed"); b(350, 320, 14, 10, 28, "#9a6a3c", "Stable");
const RUIN = "#6f6258";
by(0, 0.5, 1, 22, 14, RUIN, "Split Oak farm", 3); by(2, 0.36, -1, 24, 15, "#3f3234", "Burnt farm", 3); by(2, 0.43, -1, 15, 11, "#3f3234", "burnt house", 3); by(3, 0.43, 1, 24, 15, RUIN, "Lake farm", 3); by(3, 0.5, 1, 15, 11, RUIN, "old house", 3); by(4, 0.62, 1, 22, 14, RUIN, "Reed farm", 3); by(5, 0.62, -1, 24, 15, RUIN, "Last farm", 3); by(5, 0.7, -1, 14, 10, RUIN, "old house", 3); by(2, 0.12, 1, 16, 11, RUIN, "old house", 3); by(4, 0.3, 1, 15, 11, RUIN, "old house", 3);
const hubRoad = [[[306, 268], [306, 268.1]], 24]; ROADS.push(hubRoad, ...YARD.map(p => [p, 2.5])); check("south farms"); ROADS.length -= 1 + YARD.length;
for (const q of [...B].sort((p, q) => p.y - q.y)) { if ([RUIN, "#3f3234"].includes(q.col)) { put(blob(q.x, q.y, Math.max(q.w, q.h) * 0.8, "#7a6a4a", 0.14, 'opacity="0.7"')); roof(q); put(at(q.x, q.y, q.r, `<path d="M${-q.w * 0.2 * S} ${-q.h / 2 * S}l8 9l-5 8l10 7l-3 9l9 -2l4 -12l8 -4l-6 -15Z" fill="#1d1612"/>`)); } else roof(q); }
// People in the hub, a fire and a well
put(fire(306, 268)); for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283; put(circ(306 + Math.cos(a) * 10, 268 + Math.sin(a) * 10, 2.4, ["#3b68b0", "#a8402f", "#3f8f4a"][i % 3], INK), circ(306 + Math.cos(a) * 10, 267 + Math.sin(a) * 10, 1.3, "#e8b890", INK)); }
// The wizards' dump: carts and barrels round a big puddle
puddle(1168, 496, 27); for (let i = 0; i < 26; i++) { const a = rnd() * 6.283, d = 32 + rnd() * 22, x = 1168 + Math.cos(a) * d, y = 496 + Math.sin(a) * d * 0.85; if (anyRoad(x, y) > 5) put(circ(x, y, 3.2, ["#5f4aa8", "#7a5330", "#3f5fa8"][i % 3], INK), circ(x, y, 1.4, i % 2 ? "#63c8f5" : "#2b2116")); } for (const [x, y, r] of [[1128, 530, 30], [1206, 528, -20]]) put(at(x, y, r, R(16, 9, "#7a5330") + [-5, 5].map(k => `<circle cx="${k * S}" cy="${-5.5 * S}" r="5" fill="#2b2116"/><circle cx="${k * S}" cy="${5.5 * S}" r="5" fill="#2b2116"/>`).join("") + `<circle r="8" fill="#63c8f5" ${INK}/>`));

// Reeds along the lake
for (let i = 0; i < 90; i++) { const x = 150 + rnd() * 450, y = 752 + ((x - 360) / 210) ** 2 * 52 - 4 - rnd() * 14; put(at(x, y, 0, [-5, 0, 5].map(k => `<path d="M${k * 0.4} 7Q${k * 0.6} -2 ${k} ${-11 + Math.abs(k) * 0.6}" stroke="#6f8a3f" stroke-width="2.5" fill="none" stroke-linecap="round"/>`).join(""))); }
// Trees: dead ones inside, thick ones and rock at the edge
const trees = []; const roomy = (x, y, r) => anyRoad(x, y) > r + 2 && near(WALL, x, y) > 34 && !B.some(q => within(q, x, y, r + 3)) && !(y > 720 && x > 150 && x < 590);
for (let g = 0; trees.length < 900 && g < 60000; g++) { const x = rnd() * WM, y = rnd() * HM; if (!inside(EDGE, x, y) && x > 20 && roomy(x, y, 9) && !(x < 150 && y < 400)) trees.push([x, y, 10 + rnd() * 7, x < 500 ? ["#3f6b33", "#4a7a3b", "#386230"] : x < 920 && y < 400 ? ["#3b3433", "#4a3d3a", "#322b2e"] : ["#4b5f86", "#54699a", "#455a7d"]]); }
const n = trees.length; for (let i = 0; i < 2600; i++) { const x = rnd() * WM, y = rnd() * HM, r = 4 + rnd() * 3; if (rnd() < 0.14 && inside(EDGE, x, y) && roomy(x, y, r) && !inside(HUB, x, y) && !FIELDS.some(p => inside(p, x, y) || near([...p, p[0]], x, y) < 6) && Math.hypot(x - 934, y - 396) > 85 && Math.hypot(x - 1168, y - 496) > 62 && !(x > 660 && x < 850 && y > 485 && y < 640) && !(x > 210 && x < 450 && y > 395 && y < 580)) trees.push([x, y, r, x < 380 ? ["#5f9a45", "#6aa64d"] : y < 400 ? ["#4a3a36", "#5a4640"] : ["#6a78b8", "#7a6fb5"]]); }
for (const t of trees.sort((p, q) => p[1] - q[1])) put(tree(...t));

// Who's there: easy near the hub, harder the further you go
const PACKS = [[448, 480, 6, "easy"], [196, 560, 7, "easy"], [196, 690, 8, "easy"], [330, 690, 8, "easy"], [470, 700, 8, "medium"], [600, 420, 8, "easy"], [248, 520, 6, "easy"], [340, 590, 7, "easy"], [372, 452, 8, "easy"], [520, 190, 7, "medium"], [612, 226, 9, "medium"], [704, 236, 10, "medium"], [790, 340, 8, "medium"], [548, 122, 6, "medium"], [700, 70, 8, "medium"], [860, 220, 9, "medium"], [836, 124, 8, "hard"], [470, 580, 8, "medium"], [590, 520, 8, "medium"], [690, 590, 9, "medium"], [800, 590, 10, "medium"], [870, 705, 9, "medium"], [700, 712, 8, "medium"], [900, 500, 8, "hard"], [1012, 366, 8, "hard"], [1010, 660, 10, "hard"], [1120, 410, 9, "hard"], [1240, 500, 10, "hard"], [1100, 500, 9, "hard"], [1280, 600, 9, "hard"], [1180, 740, 10, "hard"], [1250, 356, 8, "hard"]];
PACKS.forEach(p => count(...p)); const total = PACKS.reduce((a, p) => a + p[2], 0);
put(`<g transform="translate(${X(934)} ${Y(352)})"><path d="M-20 12L-20 -8L-10 2L0 -14L10 2L20 -8L20 12Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/></g>`);
frame();

label(306, 186, "The Farmers' Hub", "safe; quests, beds, a shop", 28); label(262, 112, "good wheat", "", 17); label(334, 398, "The Giant Vegetables", "", 24); label(646, 182, "The Black Corn", "a maze; demons", 28); label(606, 66, "Burnt farm", "", 18); label(760, 474, "The Floating Fields", "jump from piece to piece", 25); label(934, 452, "The Rotten Heart", "where mana and corruption meet", 24); label(1166, 444, "The Wizards' Dump", "barrels of old mana", 25); label(1018, 560, "crater", "go round it", 18); label(1170, 690, "shining wheat", "", 18); label(690, 730, "shining wheat", "", 18); label(270, 786, "Lake Sally", "", 24); label(440, 752, "the farmers' pier", "boats to the drowned town", 18, "start"); label(26, 732, "shore path", "", 17, "start"); label(262, 690, "The Lake Shore", "slugs in the reeds", 22); label(600, 455, "dead fields", "", 18);
way(140, 56, "&#8598; the City, south road gate", "start"); way(10, 462, "&#8592; the City, south-west gate", "start"); way(1282, 786, "to Wizard Town &#8595;", "end"); way(1300, 280, "Subadoo &#8593;", "end");
const svg = (s) => s;
panel("The South Farms", [[dash("#6f6a5f", 28) + dash("#a8a297", 22), "Road"], [dash("#6b5a40", 24) + '<rect x="2" y="-9" width="14" height="10" fill="#a8a297" stroke="#4b463d" transform="rotate(-8 9 -4)"/><rect x="22" y="-3" width="13" height="10" fill="#a8a297" stroke="#4b463d" transform="rotate(14 28 2)"/><rect x="41" y="-9" width="12" height="9" fill="#a8a297" stroke="#4b463d" transform="rotate(-20 47 -4)"/>', "Broken road: worse the deeper you go"], [dash("#5f4a30", 20) + dash("#b58f5e", 15), "Farm tracks (you can drive)"], ['<circle cx="28" r="20" fill="#7fe3ff" opacity="0.3"/><circle cx="28" r="13" fill="#3f7fe0" stroke="#2b3f8a" stroke-width="2"/><circle cx="27" cy="-1" r="7" fill="#63c8f5"/>', "Spilled mana: clean it up"], ['<circle cx="28" r="16" fill="#2b1018" stroke="#ff4a5a" stroke-width="3"/><path d="M28 -14L36 11L15 -4H41L20 11Z" fill="none" stroke="#ff4a5a" stroke-width="2"/>', "Witch circle: demons come out, break it"], [dash("#3a2730", 26), "Corrupted crops"], [dash("#6fc3d8", 26), "Crops full of mana"], ['<rect x="10" y="-12" width="36" height="24" fill="#6f6258" stroke="#2b2116" stroke-width="2"/><path d="M22 -12l6 8l-4 7l9 6l5 -12l-4 -9Z" fill="#1d1612"/>', "Empty farm: win it back"], ['<path d="M8 12L8 -8L18 2L28 -14L38 2L48 -8L48 12Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/>', "Boss"], ['<circle cx="28" r="18" fill="#3f6b33"/>', "Trees on hills: the edge"]],
	"Who's there (how many)", [["easy", "Easy: crazy vegetables, scarecrows"], ["medium", "Medium: slugs, small demons"], ["hard", "Hard: big demons, mana monsters"]], "south_farms_map.svg");
console.log("south farms", W, H, "enemies:", total);
