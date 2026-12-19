// Draws docs/lake_sally_map.svg and docs/lake_sally_side.svg: Lake Sally and the drowned town (1530 x 1110 m, north is up;
// GDD §48). x and y are the world's x - 1060 and z + 4130.   node tools/draw_lake_sally_map.js
const fs = require("fs"), path = require("path");
const MX = 60, MY = 60, B = [];  // B: the buildings on the map being drawn
let S = 1, WM = 1, HM = 1, W = 1, H = 1, seed = 1, o = [];
const start = (s, w, h, sd) => { S = s; WM = w; HM = h; W = Math.round(MX * 2 + w * s + 620); H = Math.round(MY * 2 + h * s); seed = sd; o = []; B.length = 0; };
const OX = 240, X = x => (MX + (x + OX) * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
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
	for (let i = 0; i < 120; i++) put(blob((rnd() * WM - OX), rnd() * HM, 8 + rnd() * 20, spots[i % spots.length], 0.2, 'opacity="0.5"')); };
// Trees everywhere that's free: thick along the edge.
function forest(n, cols, dark, free, edge = () => true) {
	const all = [];
	for (let i = 0; i < n; i++) { const x = (rnd() * WM - OX), y = rnd() * HM; if (free(x, y, 5)) all.push([x, y, 3 + rnd() * 2.8, cols]); }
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
	for (let i = 0; i < n; i++) { const k = i / n * 2 * (WM + HM), d = rnd() * deep, [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : k < 2 * WM + HM ? [k - WM - HM, HM - d] : [d, k - 2 * WM - HM]; if (free(x - OX, y)) e.push([x - OX, y]); }
	for (const [x, y] of e.sort((a, b) => a[1] - b[1])) { const r = q[0] + rnd() * q[1]; put(circ(x + r * 0.2, y + r * 0.35, r * 0.95, "#20242c", 'opacity="0.3"'), rock(x, y, r, col[Math.floor(rnd() * col.length)])); }
};
const snowtree = (x, y, r) => put(circ(x + 0.8, y + 1.2, r, "#20303a", 'opacity="0.3"'), circ(x, y, r, ["#2f5f56", "#376b5f", "#2a544d"][Math.floor(rnd() * 3)]), circ(x - r * 0.18, y - r * 0.22, r * 0.6, "#eef3f7", 'opacity="0.85"'));


// ============================================ Lake Sally, from above ============================================
start(1.35, 1530, 1110, 47);
const closed = p => smooth([...p, p[0]]);
const LAKE = closed([[32, 418], [76, 212], [278, 85], [553, 41], [794, 120], [1050, 190], [1220, 270], [1256, 380], [1208, 470], [1218, 560], [1196, 660], [1140, 740], [1040, 762], [838, 829], [510, 873], [390, 882], [290, 884], [220, 880], [160, 892], [106, 930], [58, 890], [16, 894], [-30, 900], [-68, 892], [-110, 886], [-160, 896], [-196, 866], [-192, 800], [-140, 730], [-60, 670], [6, 590], [30, 500]]);
const MANA = [10, 976];
const STEP = closed([[84, 430], [124, 246], [300, 138], [556, 96], [780, 172], [1010, 246], [1140, 330], [1160, 420], [1130, 520], [1120, 620], [1060, 690], [960, 716], [800, 772], [520, 812], [240, 750], [112, 630]]);
const FLOOR = closed([[128, 440], [170, 282], [330, 190], [560, 146], [760, 222], [960, 290], [1066, 372], [1080, 470], [1050, 590], [960, 650], [780, 712], [540, 752], [280, 700], [160, 610]]);
const DEEP = closed([[112, 440], [180, 372], [262, 420], [290, 510], [262, 610], [200, 650], [140, 590]]);
const WELL = [640, 444], HALL = [318, 268], DRY = [842, 420];
const ROAD = [
	smooth([[1259, 560], [1214, 500], [1150, 486], [1070, 470], [970, 506], [880, 470], [760, 480], [640, 444], [540, 388], [450, 340], [356, 296]]),
	smooth([[880, 470], [850, 364], [760, 296], [680, 252], [590, 262], [552, 320], [540, 388]]),
	smooth([[760, 480], [742, 570], [650, 640], [550, 662], [470, 604], [440, 500], [486, 420], [540, 388]]),
	smooth([[742, 570], [830, 630], [890, 700], [930, 790], [948, 850], [940, 936]]),
	smooth([[470, 604], [390, 634], [316, 586]]),
	smooth([[970, 506], [1000, 410], [940, 330], [850, 364]]),
	smooth([[680, 252], [664, 190], [560, 178], [470, 210], [450, 340]]),
	smooth([[640, 444], [610, 540], [650, 640]]),
	smooth([[-250, 1026], [-180, 1017], [-46, 1000], [10, 1004], [76, 990], [160, 966], [202, 956], [369, 1052], [657, 1066], [855, 973], [1060, 910], [1150, 896], [1236, 836], [1266, 754], [1250, 680], [1256, 600], [1264, 520], [1330, 440]]),
	smooth([[10, 1004], [6, 1036], [16, 1072], [10, 1108], [18, 1180]]),
	smooth([[26, 344], [20, 290], [48, 190], [150, 102], [290, 56], [430, 26], [552, 14], [680, 38], [804, 88], [930, 130], [1060, 164], [1180, 222]]),
	smooth([[26, 344], [-20, 420], [-14, 510], [-46, 600], [-120, 680], [-196, 740], [-228, 820], [-222, 920], [-196, 1018]]),
	smooth([[160, 966], [220, 920], [330, 914], [510, 904], [700, 884], [840, 862], [944, 838]]),
	smooth([[-260, 236], [-196, 268], [-150, 226], [-96, 290], [-50, 268], [26, 344]]),
	smooth([[610, -30], [606, 14]])];
const TOWER = 9, FOOT = [10, 11, 12, 13], FARM = 14;
const SHORE = 8, UNDER = [0, 1, 2, 3, 4, 5, 6, 7];
ROADS = ROAD.map((p, i) => [p, i === SHORE || i === TOWER ? 5 : FOOT.includes(i) ? 2 : i === 0 ? 5 : 3.6]);

ground("#7f9a55", ["#76904d", "#8aa560", "#6f8a4c"]);
// Wizard Town's midnight begins in the east; wet ground along the south shore
for (let i = 0; i < 70; i++) { const y = rnd() * HM; put(blob(1200 + rnd() * 100, y, 34 + rnd() * 22, ["#4a4f80", "#3f4672", "#544a86"][i % 3], 0.2, `opacity="${0.2 + rnd() * 0.25}"`)); }
for (let i = 0; i < 46; i++) put(blob(230 + rnd() * 780, 850 + rnd() * 210, 16 + rnd() * 22, ["#5f8a6a", "#6a8f5a"][i % 2], 0.2, 'opacity="0.45"'));
// The lake: sand, shallow, the step down, the floor, the Deep
put(`<defs><radialGradient id="deep"><stop offset="0" stop-color="#04101f"/><stop offset="0.7" stop-color="#0a2440"/><stop offset="1" stop-color="#123c5e"/></radialGradient><radialGradient id="beam"><stop offset="0" stop-color="#bfefff" stop-opacity="0.5"/><stop offset="1" stop-color="#bfefff" stop-opacity="0"/></radialGradient></defs>`);
put(`<path d="${shape(LAKE)}" fill="#4fa3c7" stroke="#d9c48e" stroke-width="${12 * S}"/>`, `<path d="${shape(LAKE)}" fill="#4fa3c7" stroke="#8fd0e2" stroke-width="5"/>`, `<path d="${shape(STEP)}" fill="#3685ae" stroke="#4a9bc0" stroke-width="5"/>`, `<path d="${shape(FLOOR)}" fill="#276a92" stroke="#3a7fa6" stroke-width="5"/>`);
for (let i = 0; i < 170; i++) { const x = (rnd() * WM - OX), y = rnd() * HM; if (inside(FLOOR, x, y)) put(blob(x, y, 12 + rnd() * 18, ["#2f7a78", "#24608a", "#357f8a"][i % 3], 0.2, 'opacity="0.35"')); }
put(`<path d="${shape(DEEP)}" fill="url(#deep)" stroke="#5b8fa8" stroke-width="4" stroke-dasharray="14 6"/>`);
for (const [x, y, r] of [[640, 440, 120], [900, 400, 90], [520, 240, 80], [600, 640, 80], [380, 330, 80]]) put(circ(x, y, r, "url(#beam)"));

// --- Roads ---
row(UNDER.slice(1).map(i => ROAD[i]), 6, "#1c4258", "#6f9aa0"); row([ROAD[0]], 9, "#1c4258", "#83aab0"); row([ROAD[SHORE]], 9, "#5f4a30", "#b59a6e");
put(wide(ROAD[SHORE].slice(-76), 10.6, "#3a2f5c"), wide(ROAD[SHORE].slice(-76), 9, "#b3a3d6"));
const land = [ROAD[0], ROAD[3]].map(p => p.filter(([x, y]) => !inside(LAKE, x, y))); row(land, 6, "#5f4a30", "#b59a6e"); row([ROAD[SHORE], ROAD[TOWER]], 9, "#5f4a30", "#b59a6e"); row([ROAD[FARM]], 6, "#5f4a30", "#b59a6e"); put(circ(...MANA, 32, "#5f4a30"), circ(...MANA, 31, "#b59a6e")); for (const i of FOOT) put(wide(ROAD[i], 3, "#6b5636"), wide(ROAD[i], 2, "#e3cf9a", 'stroke-dasharray="11 8"')); put(wide(ROAD[SHORE].slice(-76), 10.6, "#3a2f5c"), wide(ROAD[SHORE].slice(-76), 9, "#b3a3d6"));
// --- The drowned town ---
KEEP = (x, y) => (inside(FLOOR, x, y) ? near(FLOOR, x, y) > 6 && !inside(DEEP, x, y) && near(DEEP, x, y) > 14 && Math.hypot(x - WELL[0], y - WELL[1]) > 30 && Math.hypot(x - HALL[0], y - HALL[1]) > 54 && Math.hypot(x - DRY[0], y - DRY[1]) > 25 : inside(STEP, x, y) ? near(STEP, x, y) > 4 && near(FLOOR, x, y) > 4 : !inside(LAKE, x, y) && near(LAKE, x, y) > 9 && x > 20 && x < 1276);
const SCALES = ["#5f5a9a", "#6a6cae", "#544f86", "#4f6a94", "#5a7a90"];
for (const i of UNDER) for (let t = 0.05; t < 0.96; t += i === 0 ? 0.016 : 0.032) for (const side of [1, -1]) {
	if (rnd() < 0.2) continue;
	const tower = rnd() < 0.24, w = tower ? 12 + rnd() * 3 : 14 + rnd() * 7, h = tower ? w : 11 + rnd() * 3, [x, y, a] = beside(ROADS[i][0], t, side, ROADS[i][1] + 2 + rnd() * 2 + h / 2), b = { x, y, w, h, r: deg(a) + rnd() * 26 - 13, col: SCALES[Math.floor(rnd() * 5)], name: "", tower, sunk: true };
	if (inside(LAKE, x, y) && fits(b)) B.push(b);
}
for (let t = 0.6; t < 0.99; t += 0.012) for (const side of [1, -1]) { const w = 11 + rnd() * 4, h = 9 + rnd() * 2, [x, y, a] = beside(ROADS[SHORE][0], t, side, 7 + rnd() * 2 + h / 2), b = { x, y, w, h, r: deg(a) + rnd() * 10 - 5, col: ["#a8482c", "#b5562f", "#8f3f2a"][Math.floor(rnd() * 3)], name: "" }; if (x > 1110 && fits(b)) B.push(b); }
check("lake sally");
const sunkTower = (x, y, r, c) => put(circ(x + 2, y + 3, r, "#061826", 'opacity="0.5"'), circ(x, y, r, c, INK), ...Array.from({ length: 8 }, (_, k) => `<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(k * 0.785) * r)} ${Y(y + Math.sin(k * 0.785) * r)}" stroke="#14202e" stroke-width="1.5" opacity="0.6"/>`), circ(x, y, 1.4, "#c9b478", INK));
for (const b of B) { b.tower ? sunkTower(b.x, b.y, b.w / 2, b.col) : roof(b); if (b.sunk && rnd() < 0.34) put(at(b.x, b.y, b.r, `<path d="M${-3 * S} ${-2 * S}L${-1 * S} ${-3.4 * S}L${2 * S} ${-2.2 * S}L${3 * S} ${0.6 * S}L${0.4 * S} ${2.4 * S}L${-2.6 * S} ${1.2 * S}Z" fill="#071a2a" stroke="#2b2116" stroke-width="1.5"/>`)); }
// The Mana Well (already built): its round well with standing stones
put(circ(...MANA, 24, "#8d897f", INK), circ(...MANA, 18, "#b5b0a5", INK), circ(...MANA, 11, "#2b8fd0", INK), circ(...MANA, 6, "#9fe8ff")); for (let k = 0; k < 8; k++) put(at(MANA[0] + Math.cos(k * 0.785) * 21, MANA[1] + Math.sin(k * 0.785) * 21, k * 45, R(5, 3, "#5d6478"))); put(wide(smooth([[2, 952], [-14, 934], [-12, 912], [-16, 894]]), 5, "#9fe8ff", 'opacity="0.6"'), wide(smooth([[2, 952], [-14, 934], [-12, 912], [-16, 894]]), 2.4, "#3fc0f0"));
// The wall of Wizard Town, where the shore path stops
put(wide(smooth([[1150, 178], [1196, 214], [1222, 262]]), 7, "#2b2148"), wide(smooth([[1150, 178], [1196, 214], [1222, 262]]), 4.6, "#6a6596"));
// The Old Hall, at the end of the main street
{
	const [x, y] = HALL, C = [[-34, -28], [30, -34], [40, 14], [8, 36], [-36, 26]].map(([a, b]) => [x + a, y + b]); put(`<path d="${shape(C)}" fill="#4f7f8a"/>`, wide([...C, C[0]], 8, "#14283a"), wide([...C, C[0]], 5.4, "#5f7f94"));
	roof({ x: x - 4, y: y - 8, w: 44, h: 20, r: -8, col: "#5a5796" }); for (const c of C) sunkTower(...c, 8, "#504c88"); sunkTower(x - 6, y - 10, 11, "#6a68ac"); put(circ(x + 10, y + 16, 5, "#83aab0", INK));
}
// Sally's well, broken to pieces, on its square
put(circ(...WELL, 28, "#1c4258"), circ(...WELL, 26, "#7fa8ae"), circ(...WELL, 15, "#2c2f6a", INK), circ(...WELL, 11.5, "#7fa8ae", INK)); for (let k = 0; k < 8; k++) { const a = k * 0.785; put(at(WELL[0] + Math.cos(a) * 13.3, WELL[1] + Math.sin(a) * 13.3, deg(a) + 90, `<path d="M-9 2L-3 -3L1 3L8 -3" fill="none" stroke="#f2d34e" stroke-width="3"/>`)); }
put(circ(...WELL, 5.5, "#04101f", INK)); for (const [a, b, r] of [[-5, 4, 2.6], [6, 2, 2.2], [2, -7, 2.4], [18, -12, 2.8], [-19, 9, 2.5], [12, 18, 2]]) put(rock(WELL[0] + a, WELL[1] + b, r, "#5a6f88")); put(circ(...WELL, 3, "#6ff0c8", 'opacity="0.8"'));
// The Dry Tavern in its bubble of air
put(circ(...DRY, 25, "#dff6ff", 'opacity="0.3" stroke="#eafaff" stroke-width="4"'), circ(...DRY, 20, "#b59a6e", 'opacity="0.8"')); roof({ x: DRY[0], y: DRY[1], w: 24, h: 16, r: 14, col: "#a8482c" }); put(circ(DRY[0] - 12, DRY[1] - 13, 4.5, "#fff", 'opacity="0.6"'), circ(DRY[0] + 9, DRY[1] + 9, 1.6, "#ffd76a"), circ(DRY[0] - 7, DRY[1] + 10, 1.6, "#ffd76a"));
// Kelp, coral, shells, fish
const free = (x, y, r) => inside(STEP, x, y) && !inside(DEEP, x, y) && ROADS.every(([l, h]) => near(l, x, y) > h + r) && !B.some(b => within(b, x, y, r)) && Math.hypot(x - WELL[0], y - WELL[1]) > 30 && Math.hypot(x - HALL[0], y - HALL[1]) > 52 && Math.hypot(x - DRY[0], y - DRY[1]) > 28;
for (let i = 0, n = 0; i < 5000 && n < 260; i++) {
	const x = (rnd() * WM - OX), y = rnd() * HM; if (!free(x, y, 5)) continue; n++;
	const k = n % 5; if (k < 3) put(at(x, y, rnd() * 360, [0, 1, 2, 3].map(j => `<path d="M0 0Q${6 + j * 2} ${-6 + j * 5} ${14 + (j % 2) * 5} ${-12 + j * 8}" stroke="${["#3f9a6a", "#2f7f5f", "#5fb07a"][n % 3]}" stroke-width="3.4" fill="none" stroke-linecap="round"/>`).join("")));
	else put(at(x, y, rnd() * 360, [-40, -14, 14, 40].map(a => `<path d="M0 0L${Math.sin(a / 57) * 13} ${-Math.cos(a / 57) * 13}" stroke="${["#e0555f", "#f08a5f", "#d977b8"][n % 3]}" stroke-width="4" stroke-linecap="round"/>`).join("")));
}
for (let i = 0; i < 420; i++) { const x = (rnd() * WM - OX), y = rnd() * HM; if (inside(LAKE, x, y)) put(circ(x, y, 0.7 + rnd() * 1.3, "#dff6ff", 'opacity="0.4"')); }
// Breathing spots: bubbles of air from the ground
const AIR = [[1040, 520], [930, 440], [700, 392], [604, 220], [700, 636], [492, 536], [430, 286], [380, 600]];
for (const [x, y] of AIR) put(circ(x, y, 10, "#bfefff", 'opacity="0.35" stroke="#eafaff" stroke-width="3"'), circ(x - 2, y + 2, 4.6, "#eafaff", 'opacity="0.85"'), circ(x + 4.5, y - 3.5, 2.8, "#eafaff", 'opacity="0.85"'), circ(x + 1, y - 7, 1.7, "#fff"));
// The Deep: something big turns around down there
put(at(196, 506, -62, `<path d="M-78 0Q-40 -34 26 -22Q58 -14 84 0Q58 14 26 22Q-40 34 -78 0ZM-70 0L-104 -26L-96 0L-104 26Z" fill="#1d4a5c" opacity="0.9"/><path d="M-20 -26L4 -44L16 -24Z" fill="#1d4a5c" opacity="0.9"/><circle cx="54" cy="-7" r="5" fill="#ffd23f"/>`)); put(`<path transform="translate(${X(196)} ${Y(426)})" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3" stroke-linejoin="round"/>`);

// --- On the water ---
const pier = (x, y, w, r) => put(at(x, y, r, `<rect x="${-w / 2 * S + 3}" y="${-2.5 * S + 6}" width="${w * S}" height="${6 * S}" fill="#06202e" opacity="0.4"/>` + R(w, 6, "#9a6a42") + Array.from({ length: 10 }, (_, k) => `<path d="M${(-w / 2 + k * w / 9) * S} ${-3 * S}v${6 * S}" stroke="#3b2413" stroke-width="2"/>`).join("")));
const boat = (x, y, r, c = "#9a6a42") => put(at(x + 3, y + 6, r, `<path d="M${-9 * S} 0Q${-4 * S} ${-5 * S} ${9 * S} 0Q${-4 * S} ${5 * S} ${-9 * S} 0Z" fill="#06202e" opacity="0.35"/>`), at(x, y, r, `<path d="M${-9 * S} 0Q${-4 * S} ${-5 * S} ${9 * S} 0Q${-4 * S} ${5 * S} ${-9 * S} 0Z" fill="${c}" ${INK}/><path d="M${-2 * S} ${-3 * S}v${6 * S}M${2 * S} ${-2.4 * S}v${4.8 * S}" stroke="#3b2413" stroke-width="4"/>`));
pier(1206, 450, 56, 12); pier(1200, 530, 62, -4); pier(1186, 674, 54, 20); pier(430, 866, 46, 96); pier(612, 72, 52, 88); pier(26, 872, 46, 90); pier(58, 344, 40, 10);
boat(1150, 440, 30); boat(1166, 584, -20, "#7a4fb5"); boat(1140, 640, 60); boat(404, 826, 20); boat(632, 104, 100, "#a8482c"); boat(590, 112, 80); boat(2, 852, 20, "#3b68b0"); boat(52, 846, -30); boat(96, 366, 30);
for (const [x, y, c] of [[1190, 447, "#7a4fb5"], [1202, 451, "#3b68b0"], [1182, 530, "#7a4fb5"], [1194, 529, "#2f7f72"], [1176, 671, "#3b68b0"], [428, 850, "#a8482c"]]) put(circ(x, y, 2.4, c, INK));
// Where the old roads go into the water
for (const [x, y, r] of [[1170, 490, 8], [942, 812, 82]]) put(at(x, y, r, [0, 1, 2, 3].map(k => R(3, 11, "#c7d8d4", INK, k * 4.4 - 6)).join("")));

// --- The land around it ---
const dry = (x, y, r) => !inside(LAKE, x, y) && near(LAKE, x, y) > r + 8 && ROADS.every(([l, h]) => near(l, x, y) > h + r + 1) && !B.some(b => within(b, x, y, r + 1)) && Math.hypot(x - MANA[0], y - MANA[1]) > 36 + r;
for (let i = 0; i < 26; i++) { const x = 230 + rnd() * 800, y = 860 + rnd() * 220; if (dry(x, y, 15)) put(blob(x, y, 9 + rnd() * 8, "#9cc0b0", 0.2, 'opacity="0.7"'), blob(x, y, 6 + rnd() * 7, "#5fb4d4", 0.2)); }
for (let i = 0; i < 300; i++) { const q = LAKE[Math.floor(rnd() * LAKE.length)], x = q[0] + rnd() * 30 - 15, y = q[1] + rnd() * 30 - 15; if (q[0] < 1130 && ROADS.every(([l]) => near(l, x, y) > 5)) put(`<path d="M${X(x)} ${Y(y)}l-3 -13M${X(x)} ${Y(y)}l2 -16M${X(x)} ${Y(y)}l6 -11" stroke="#5f7f35" stroke-width="2.4" fill="none"/>`); }
const all = []; for (let i = 0; i < 9000 && all.length < 640; i++) { const x = (rnd() * WM - OX), y = rnd() * HM, r = 5 + rnd() * 5; if (!dry(x, y, r) || all.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * 0.85)) continue; if (y > 840 && x > 220 && x < 1040 && rnd() < 0.82) continue; all.push([x, y, r, x > 1190 ? ["#6a3fa0", "#2f6f6a", "#3a5fa0"] : x < 260 && y < 820 ? ["#4f7a3f", "#45703a", "#5a8548"] : ["#5a8548", "#6a9552", "#4f7a3f"]]); }
for (const t of all.sort((a, b) => a[1] - b[1])) put(tree(...t));
rim(360, 24, ["#8d897f", "#7d7a72", "#9a968a"], (x, y) => ROADS.every(([l]) => near(l, x, y) > 15) && !inside(LAKE, x, y) && near(LAKE, x, y) > 10 && (x < -200 || y > 1060), [9, 9]);

const FOES = [[1020, 466, 5, "easy"], [940, 520, 6, "easy"], [820, 492, 5, "easy"], [968, 366, 6, "easy"], [880, 660, 6, "easy"], [800, 330, 6, "medium"], [640, 252, 6, "medium"], [566, 296, 5, "medium"], [600, 184, 6, "medium"], [470, 250, 5, "medium"], [748, 548, 6, "medium"], [604, 660, 6, "medium"], [450, 560, 6, "medium"], [622, 560, 5, "medium"], [420, 326, 6, "hard"], [372, 326, 5, "hard"], [336, 606, 6, "hard"],
	[300, 900, 6, "easy"], [400, 950, 6, "easy"], [520, 920, 6, "easy"], [350, 1000, 5, "easy"], [640, 940, 6, "medium"], [760, 890, 6, "medium"], [500, 1010, 6, "medium"], [770, 960, 5, "medium"], [870, 900, 4, "hard"], [640, 1010, 4, "hard"]];
FOES.forEach(f => count(...f)); console.log("lake enemies:", FOES.reduce((a, f) => a + f[2], 0));
frame();
label(840, 178, "Lake Sally", "the Grand Lake", 38); label(WELL[0] + 34, WELL[1] - 8, "The Wishing Well", "broken by the young wizard", 23, "start"); label(HALL[0] - 16, HALL[1] - 52, "The Old Hall", "drowned wizards keep watch", 23); label(DRY[0] + 30, DRY[1] + 2, "The Dry Tavern", "air, beds and people: safe", 21, "start"); label(196, 366, "The Deep", "the Old Pike", 25); label(52, 988, "The Mana Well", "", 24, "start"); label(54, 870, "the planks", "", 17, "start"); label(626, 60, "the farmers' pier", "", 17, "start"); label(-84, 246, "the cliff steps", "", 18); label(84, 340, "the ledge", "dive in", 17, "start"); label(1140, 168, "shut until the gate opens", "", 16, "end"); label(-100, 820, "Mana Bay", "", 22);
label(690, 596, "The drowned town", "", 25, "start"); label(1092, 552, "the old road", "goes down into the water", 17); label(1010, 800, "the south steps", "", 17, "start"); label(446, 836, "fishing", "", 17, "start"); label(1178, 700, "the searchers' piers", "", 18, "end"); label(600, 966, "The South Shore", "water elementals", 26);
for (const [x, y, t] of [[1130, 250, "-5 m"], [1050, 300, "-15 m"], [520, 468, "-30 m"], [196, 590, "-60 m"]]) put(`<g transform="translate(${X(x)} ${Y(y)})"><rect x="-36" y="-17" width="72" height="26" rx="13" fill="#0a2440" stroke="#dff6ff" stroke-width="2"/><text y="3" font-size="17" font-weight="700" text-anchor="middle" fill="#fff">${t}</text></g>`);
way(-226, 1052, "&#8592; Mountain Drive", "start"); way(30, 1096, "&#8595; the Tower of Bazel", "start"); way(1070, 946, "Wizard Town, the gate", "middle"); way(1280, 330, "Wizard Town &#8594;", "end"); way(620, 22, "&#8593; the South Farms", "start"); way(-226, 214, "&#8592; up to Mountain Drive", "start");
panel("Lake Sally", [[dash("#5f4a30", 22) + dash("#b59a6e", 17), "Road (you can drive)"], [dash("#6b5636", 9) + dash("#e3cf9a", 6, 'stroke-dasharray="11 8"'), "Shore path, on foot"], [dash("#1c4258", 22) + dash("#83aab0", 17), "Drowned streets, on foot"], ['<rect x="0" y="-12" width="19" height="24" fill="#4fa3c7"/><rect x="19" y="-12" width="19" height="24" fill="#3685ae"/><rect x="38" y="-12" width="19" height="24" fill="#276a92"/>', "Shallow, deeper, the lake floor"], ['<circle cx="28" r="15" fill="#bfefff" opacity="0.6" stroke="#5fa8c8" stroke-width="3"/><circle cx="25" cy="3" r="6" fill="#fff"/><circle cx="34" cy="-5" r="4" fill="#fff"/>', "Bubbles: breathe in here"], ['<rect x="8" y="-13" width="40" height="26" fill="#5f5a9a" stroke="#2b2116" stroke-width="2"/><path d="M20 -5L28 -9L36 -3L33 5L23 6Z" fill="#071a2a"/>', "Drowned houses, crooked or broken"], ['<path d="M6 0Q16 -12 52 0Q16 12 6 0Z" fill="#9a6a42" stroke="#2b2116" stroke-width="2"/>', "Boats: row out and jump in"], ['<path transform="translate(28 4)" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3" stroke-linejoin="round"/>', "Boss"], ['<rect x="-6" y="-13" width="68" height="26" rx="13" fill="#0a2440" stroke="#8fd0e2" stroke-width="2"/><text x="28" y="6" font-size="15" font-weight="700" text-anchor="middle" fill="#fff">-30 m</text>', "Depth"], ['<rect x="8" y="-12" width="40" height="24" fill="#b5562f" stroke="#2b2116" stroke-width="2"/>', "Wizard Town's first houses"], ['<circle cx="28" r="18" fill="#8d897f" stroke="#2b2116" stroke-width="2"/><circle cx="28" r="10" fill="#2b8fd0" stroke="#2b2116" stroke-width="2"/><circle cx="28" r="5" fill="#9fe8ff"/>', "The Mana Well (already built)"]], "Who's there (how many)", [["easy", "Easy: pikes, small elementals"], ["medium", "Medium: drowned wizards, eels, elementals"], ["hard", "Hard: the Hall's guards, big elementals"]], "lake_sally_map.svg");
console.log("lake", W, H);

// ============================================ Lake Sally, from the side ============================================
{
	const w = 2300, h = 1000, s = [], sx = x => 60 + x * 1.7, sy = m => 330 - m * 8.2; let sd = 9; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	s.push(`<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#a9d3e6"/><stop offset="0.72" stop-color="#9cc3e0"/><stop offset="0.92" stop-color="#3a2f6a"/><stop offset="1" stop-color="#17123a"/></linearGradient><linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4fb4dc"/><stop offset="0.5" stop-color="#22689a"/><stop offset="1" stop-color="#081c33"/></linearGradient><linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#dff9ff" stop-opacity="0.45"/><stop offset="1" stop-color="#dff9ff" stop-opacity="0"/></linearGradient><clipPath id="c"><rect x="40" y="40" width="2220" height="920" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><g clip-path="url(#c)"><rect width="${w}" height="${h}" fill="url(#a)"/>`);
	for (let i = 0; i < 50; i++) s.push(`<circle cx="${2040 + rr() * 220}" cy="${50 + rr() * 220}" r="${0.8 + rr() * 2}" fill="#fff"/>`);
	s.push(`<rect y="${sy(0)}" width="${w}" height="${h}" fill="url(#w)"/>`);
	for (const [x, a, b] of [[500, 60, 190], [760, 50, 150], [1060, 90, 240], [1380, 60, 170], [1660, 50, 150]]) s.push(`<path d="M${x} ${sy(0)}h${a}L${x + a + b * 0.3} ${sy(-30)}H${x - b * 0.5}Z" fill="url(#r)"/>`);
	const land = [[-40, 14], [10, 12], [34, 0], [84, -6], [112, -30], [134, -58], [200, -61], [262, -56], [290, -32], [420, -30], [700, -30], [980, -29], [1060, -24], [1120, -15], [1170, -6], [1214, 0.6], [1236, 5], [1330, 6]];
	const hs = (x, m, wd, ht, c, r, lit = "") => { s.push(`<g transform="translate(${sx(x)} ${sy(m) + 8}) rotate(${r})"><rect x="${-wd / 2}" y="${-ht}" width="${wd}" height="${ht}" fill="#4a6478" stroke="#0c1c2a" stroke-width="3"/><path d="M${-wd * 0.66} ${-ht}L${-wd * 0.1} ${-ht - ht * 1.1}L${wd * 0.1} ${-ht - ht * 1.1}L${wd * 0.66} ${-ht}Z" fill="${c}" stroke="#0c1c2a" stroke-width="3"/><path d="M${-wd * 0.48} ${-ht * 1.32}H${wd * 0.48}M${-wd * 0.32} ${-ht * 1.64}H${wd * 0.32}" stroke="#0c1c2a" stroke-width="2" opacity="0.5"/><rect x="-6" y="${-ht * 0.72}" width="12" height="16" rx="5" fill="${lit || "#0c1c2a"}"/></g>`); };
	[[430, 46, 60, 9], [474, 36, 84, -6], [516, 50, 52, 13], [556, 38, 70, -10], [596, 44, 58, 5], [700, 46, 66, -8], [738, 34, 92, 6], [776, 48, 54, -13], [888, 44, 62, 8], [926, 34, 82, -7], [964, 46, 52, 11], [1004, 38, 60, -5]].forEach(([x, a, b, r], i) => hs(x, x > 980 ? -28 : -30, a, b, ["#5f5a9a", "#6a6cae", "#4f6a94"][i % 3], r, i % 4 === 1 ? "#6ff0c8" : ""));
	// Hall, well, tavern
	const hx = sx(345), hy = sy(-30.5); s.push(`<rect x="${hx - 74}" y="${hy - 74}" width="148" height="80" fill="#4f6a80" stroke="#0c1c2a" stroke-width="4"/>`); for (const [d, t] of [[-74, 108], [-26, 156], [28, 132], [74, 102]]) s.push(`<rect x="${hx + d - 15}" y="${hy - t}" width="30" height="${t + 6}" fill="#5a7890" stroke="#0c1c2a" stroke-width="3"/><path d="M${hx + d - 23} ${hy - t}L${hx + d} ${hy - t - 50}L${hx + d + 23} ${hy - t}Z" fill="#504c88" stroke="#0c1c2a" stroke-width="3"/><rect x="${hx + d - 4}" y="${hy - t * 0.7}" width="8" height="14" rx="4" fill="#6ff0c8"/>`);
	const wx = sx(648), wy = sy(-30) + 4; s.push(`<path d="M${wx - 46} ${wy}v-22h92v22Z" fill="#2c2f6a" stroke="#0c1c2a" stroke-width="3"/><path d="M${wx - 40} ${wy - 8}l10 -9l8 9l10 -9l8 9l10 -9l8 9l10 -9l8 9" stroke="#f2d34e" stroke-width="3" fill="none"/><path d="M${wx - 20} ${wy - 22}l6 -34l12 8l8 -12l14 38Z" fill="#5a6f88" stroke="#0c1c2a" stroke-width="3"/><circle cx="${wx}" cy="${wy - 70}" r="7" fill="#6ff0c8" opacity="0.8"/>`);
	const tx = sx(832), ty = sy(-30) + 4; s.push(`<circle cx="${tx}" cy="${ty - 38}" r="72" fill="#eafaff" opacity="0.4" stroke="#fff" stroke-width="4"/>`); hs(832, -30.5, 64, 44, "#a8482c", 0, "#ffd76a"); s.push(`<circle cx="${tx - 34}" cy="${ty - 78}" r="11" fill="#fff" opacity="0.7"/>`);
	s.push(`<path d="M${land.map(([x, m]) => sx(x) + " " + sy(m)).join("L")}L${w + 40} ${sy(6)}V${h}H-40Z" fill="#37506a" stroke="#86a6b4" stroke-width="5" stroke-linejoin="round"/>`);
	// The pike
	s.push(`<g transform="translate(${sx(198)} ${sy(-47)})"><path d="M-84 0Q-40 -36 30 -23Q66 -14 92 2Q66 16 30 24Q-40 36 -84 0ZM-76 0L-114 -28L-104 0L-114 28Z" fill="#2f6a6a" stroke="#0c1c2a" stroke-width="3"/><path d="M50 10L92 2M58 8l4 6l4 -8l4 6l4 -7" stroke="#dff6ff" stroke-width="2" fill="none"/><circle cx="54" cy="-7" r="6" fill="#ffd23f"/><path transform="translate(10 -40)" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/></g>`);
	// Kelp, coral, bubbles
	for (const x of [388, 412, 620, 672, 806, 862, 1030]) s.push(`<path d="M${sx(x)} ${sy(x > 1050 ? -22 : -30) + 4}q-16 -34 2 -64t-2 -62M${sx(x) + 12} ${sy(x > 1050 ? -22 : -30) + 4}q14 -26 0 -52" stroke="#3f9a6a" stroke-width="7" fill="none" stroke-linecap="round"/>`);
	for (const x of [402, 540, 720, 910, 1046]) s.push(`<path d="M${sx(x)} ${sy(-30) + 4}v-26m0 8l-14 -18m14 10l14 -18" stroke="#e0555f" stroke-width="7" fill="none" stroke-linecap="round"/>`);
	for (const x of [458, 700, 944]) for (let k = 0; k < 9; k++) s.push(`<circle cx="${sx(x) + rr() * 30 - 15}" cy="${sy(-28) - k * 23}" r="${4 + rr() * 9}" fill="#dff9ff" opacity="0.55" stroke="#fff" stroke-width="2"/>`);
	// Surface, boat, pier
	s.push(`<path d="M${sx(34)} ${sy(0)}H${sx(1212)}" stroke="#eafaff" stroke-width="5" opacity="0.8"/><path d="M${sx(600)} ${sy(0) - 16}h130q-12 34 -34 34h-64q-20 0 -32 -34Z" fill="#9a6a42" stroke="#2b2116" stroke-width="4"/><path d="M${sx(600) + 42} ${sy(0) - 16}l10 -20h20l10 20Z" fill="#7a4fb5" stroke="#2b2116" stroke-width="3"/><circle cx="${sx(600) + 62}" cy="${sy(0) - 44}" r="12" fill="#e8b48a" stroke="#2b2116" stroke-width="3"/><path d="M${sx(600) + 44} ${sy(0) - 54}h36l-16 -42Z" fill="#7a4fb5" stroke="#2b2116" stroke-width="3"/>`, `<path d="M${sx(1130)} ${sy(0) - 18}H${sx(1216)}" stroke="#9a6a42" stroke-width="13"/>${[1136, 1160, 1184].map(x => `<path d="M${sx(x)} ${sy(0) - 14}V${sy(0) + 46}" stroke="#6b4526" stroke-width="8"/>`).join("")}`);
	for (const [x, c] of [[1240, "#b5562f"], [1270, "#a8482c"]]) s.push(`<rect x="${sx(x) - 20}" y="${sy(6) - 44}" width="40" height="44" fill="#3a3466" stroke="#14102a" stroke-width="3"/><path d="M${sx(x) - 30} ${sy(6) - 44}L${sx(x)} ${sy(6) - 104}L${sx(x) + 30} ${sy(6) - 44}Z" fill="${c}" stroke="#14102a" stroke-width="3"/><rect x="${sx(x) - 5}" y="${sy(6) - 32}" width="10" height="14" rx="4" fill="#ffd76a"/>`);
	s.push("</g>", `<rect x="40" y="40" width="2220" height="920" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`);
	const tt = (x, y, t, sub = "", z = 25) => s.push(`<text x="${x}" y="${y}" font-size="${z}" font-weight="700" text-anchor="middle" ${HALO}>${t}</text>${sub ? `<text x="${x}" y="${y + 23}" font-size="18" text-anchor="middle" ${HALO}>${sub}</text>` : ""}`);
	s.push(`<text x="130" y="112" font-size="46" font-weight="800">Lake Sally from the side</text><text x="132" y="146" font-size="21">West (the cliffs) on the left, Wizard Town on the right. Depths drawn about five times as deep as they are.</text>`);
	tt(sx(200), 890, "The Deep, -60 m", "the Old Pike"); tt(hx, 640, "The Old Hall"); tt(wx, 640, "The Wishing Well"); tt(tx, 640, "The Dry Tavern", "safe, with air"); tt(sx(510), 690, "The drowned town, -30 m"); tt(sx(944), 690, "bubbles: breathe in here", "", 20); tt(sx(1140), 500, "the old road", "walk straight in", 21); tt(sx(1176), 262, "the searchers' piers", "", 21); tt(2176, 420, "Wizard Town", "always midnight", 22);
	fs.writeFileSync(path.join(__dirname, "../docs/lake_sally_side.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
