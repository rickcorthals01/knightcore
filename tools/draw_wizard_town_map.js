// Draws docs/wizard_town_map.svg and docs/wizard_town_side.svg: Wizard Town, where it is always midnight (1250 x 900 m,
// north is up; GDD §48). x and y are the world's x - 2150 and z + 3800.   node tools/draw_wizard_town_map.js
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


// ============================================ Wizard Town, from above ============================================
start(1.7, 1250, 900, 61);
const closed = p => smooth([...p, p[0]]);
const LAKE = closed([[-60, -60], [130, -60], [166, 50], [118, 140], [128, 230], [106, 330], [50, 410], [-60, 440]]);
const T1 = closed([[262, -60], [236, 110], [276, 220], [246, 350], [300, 470], [270, 600], [336, 720], [320, 960], [1310, 960], [1310, -60]]);
const T2 = closed([[560, -60], [524, 110], [586, 220], [536, 330], [590, 430], [610, 540], [670, 640], [640, 740], [780, 860], [880, 960], [1310, 960], [1310, -60]]);
const T3 = closed([[780, -60], [752, 90], [780, 200], [770, 320], [850, 430], [960, 480], [1070, 580], [1180, 690], [1310, 720], [1310, -60]]);
const T4 = closed([[960, 50], [922, 140], [944, 240], [1010, 296], [1110, 300], [1176, 236], [1186, 130], [1120, 50], [1040, 26]]);
const GORGE = smooth([[706, -40], [690, 110], [716, 230], [700, 350], [778, 468], [900, 540], [1020, 640], [1110, 760], [1150, 960]]);
const CANAL = smooth([[640, 400], [560, 396], [470, 392], [390, 376], [320, 340], [240, 300], [100, 280]]);
const SQ = [446, 300], TREE = [574, 486], PRACTICE = [1166, 400];
const ROAD = [
	smooth([[424, -30], [402, 50], [344, 136], [362, 222], [446, 300]]),
	smooth([[-30, 580], [60, 566], [146, 506], [176, 424], [250, 396], [330, 396], [400, 340], [446, 300]]),
	smooth([[176, 424], [160, 350], [166, 270], [174, 190], [232, 120], [344, 136]]),
	smooth([[414, 930], [430, 830], [384, 730], [440, 630], [516, 566], [500, 460], [470, 370], [446, 300]]),
	smooth([[516, 566], [600, 600], [728, 688], [716, 786], [570, 826], [430, 830]]),
	smooth([[446, 300], [540, 268], [610, 170], [696, 140], [796, 130], [852, 210], [836, 300], [900, 372], [1000, 376], [1058, 346], [1062, 292], [1062, 262]]),
	smooth([[716, 786], [840, 806], [960, 790], [1080, 712], [1170, 640], [1200, 560], [1160, 460], [1080, 400], [1000, 376]]),
	smooth([[446, 300], [500, 330], [520, 250], [480, 190], [362, 222]]),
	smooth([[362, 222], [296, 252], [230, 236], [174, 190]]),
	smooth([[384, 730], [300, 660], [240, 590], [146, 506]]),
	smooth([[344, 136], [420, 120], [480, 190]]),
	smooth([[504, 490], [546, 492]]),
	smooth([[330, 396], [372, 470], [440, 520], [516, 566]]),
	smooth([[372, 470], [320, 540], [300, 660]]),
	smooth([[300, 660], [250, 692], [170, 640], [92, 660], [72, 736], [140, 772], [220, 742], [254, 800], [190, 842], [112, 830]]),
	smooth([[600, 600], [650, 588], [630, 536], [692, 540], [700, 494], [640, 462], [672, 438]]),
	smooth([[840, 806], [830, 762], [782, 752], [776, 706], [850, 706], [890, 752], [960, 752], [1002, 714]]),
	smooth([[1160, 460], [1116, 484], [1080, 444], [1030, 424], [1030, 476], [1080, 522], [1130, 540], [1138, 590]])];
// The streets where magic went wrong: name, what happened, road, roofs, glow, ground
const WRONG = [["Grabby Row", "the furniture came alive", 14, ["#8a5a2b", "#a0692f", "#75491f"], "#ffb35a", "#6b4a3a"], ["Page Lane", "the books flew off", 15, ["#cdbb88", "#bda873", "#d8c99b"], "#fff3c0", "#6a6488"], ["Fizzle Street", "a potion never stopped", 16, ["#79b52f", "#5f9a2a", "#8fc63f"], "#b6ff5a", "#3f6a4f"], ["Mirror Row", "your own reflection fights you", 17, ["#a9c4d8", "#8fb0c9", "#c3d8e6"], "#e6f7ff", "#6f7fb8"]];
const STAR = 5, OLD = 6, MAINS = [0, 1, 2, 3, 4], LANES = [7, 8, 9, 10, 11, 12, 13], TROUBLE = [14, 15, 16, 17];
const OLDROAD = smooth([[169, 230], [124, 170]]), SUNK = smooth([[124, 170], [60, 156], [-30, 140]]);
ROADS = ROAD.map((p, i) => [p, MAINS.includes(i) ? 5 : i === STAR ? 7 : i === OLD ? 4.5 : 3]); ROADS.push([OLDROAD, 4]);

ground("#2b4a58", ["#27434f", "#305260", "#2a3f5a"]);
// A plateau: its cliff first (seen from the south), then its top
const plateau = (p, h, top, face, dark) => { for (let k = h; k > 0; k -= 1.2) put(`<path d="${shape(p.map(([x, y]) => [x, y + k]))}" fill="${k > h * 0.5 ? dark : face}"/>`); put(`<path d="${shape(p)}" fill="${top}" stroke="#8d86c9" stroke-width="3"/>`); };
const tint = (p, n, cols) => { for (let i = 0; i < n; i++) { const x = rnd() * WM, y = rnd() * HM; if (inside(p, x, y) && near(p, x, y) > 24) put(blob(x, y, 10 + rnd() * 13, cols[i % cols.length], 0.2, 'opacity="0.5"')); } };
plateau(T1, 12, "#35496f", "#3a3560", "#241f42"); tint(T1, 120, ["#3b5278", "#313f66", "#3f4a7c"]);
plateau(T2, 15, "#413f7a", "#443a6c", "#271f47"); tint(T2, 110, ["#4a4788", "#39376c", "#4f4080"]);
plateau(T3, 17, "#4f468c", "#4f4278", "#2c234e"); tint(T3, 90, ["#594f9b", "#463d7e", "#5d4a94"]);
// The lake, with the drowned town under the water
put(`<path d="${shape(LAKE)}" fill="#1f5f86" stroke="#7a86b8" stroke-width="${4 * S}"/><path d="${shape(LAKE)}" fill="#1f5f86"/>`);
for (const [x, y, r, q] of [[48, 70, 11, 10], [76, 96, 9, -20], [34, 112, 10, 30], [66, 140, 12, 5], [30, 168, 9, -10], [78, 180, 8, 22], [52, 212, 10, -25], [24, 240, 8, 14]]) put(at(x, y, q, R(r * 1.5, r, "#123f5e", 'opacity="0.75"') + `<path d="M${-r * 0.75 * S} 0H${r * 0.75 * S}" stroke="#2f7ea6" stroke-width="2" opacity="0.8"/>`)); put(circ(56, 118, 7, "#123f5e", 'opacity="0.8"'), circ(56, 118, 3, "#6ff0c8", 'opacity="0.7"'));
for (let i = 0; i < 34; i++) { const x = rnd() * 130, y = rnd() * 390; if (inside(LAKE, x, y) && near(LAKE, x, y) > 8) put(circ(x, y, 1.3, ["#f2a9e0", "#8fe3c8", "#ffe08a"][i % 3], 'opacity="0.8"')); }
// The gorge: 40 metres deep, with glowing mana at the bottom
const jag = GORGE.map(() => [0.8 + rnd() * 0.4, 0.8 + rnd() * 0.4]);
const rim2 = (s, half) => GORGE.map(([x, y], i) => { const a = GORGE[Math.max(0, i - 1)], b = GORGE[Math.min(GORGE.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), d = s * half * jag[i][s > 0 ? 0 : 1]; return [x - (b[1] - a[1]) / l * d, y + (b[0] - a[0]) / l * d]; });
for (const [half, c] of [[35, "#6d659c"], [30, "#3c3566"], [26, "#1a1434"], [13, "#231c4c"]]) put(`<path d="${shape([...rim2(1, half), ...rim2(-1, half).reverse()])}" fill="${c}" stroke-linejoin="round"/>`);
put(wide(GORGE, 7, "#4f8dff", 'opacity="0.35"'), wide(GORGE, 3.4, "#7fd4ff", 'opacity="0.85"')); for (let i = 0; i < 60; i++) { const q = GORGE[Math.floor(rnd() * GORGE.length)]; put(circ(q[0] + rnd() * 36 - 18, q[1] + rnd() * 10 - 5, 1 + rnd() * 1.6, ["#6ff0c8", "#c79bff", "#7fd4ff"][i % 3], 'opacity="0.85"')); }
// The canal, falling from step to step into the lake
put(wide(CANAL, 13, "#7a76a8"), wide(CANAL, 9.5, "#2a7fa8"), wide(CANAL, 3, "#7fd4ec", 'opacity="0.6"'), circ(650, 402, 19, "#7a76a8"), circ(650, 402, 17, "#2a7fa8"));
for (const p of [T1, T2]) { const q = CANAL.reduce((a, c) => near(p, ...c) < near(p, ...a) ? c : a); put(at(q[0], q[1] + 4, 0, R(13, 14, "#bfe9f7", 'stroke="#7a76a8" stroke-width="2"') + [-4, 0, 4].map(k => `<path d="M${k * S} ${-7 * S}V${7 * S}" stroke="#5fb4d4" stroke-width="3"/>`).join(""))); }

for (const [, , i, , , g] of WRONG) for (let k = 4; k < ROAD[i].length; k += 3) put(blob(...ROAD[i][k], 25, g, 0.18, 'opacity="0.22"'));
// --- Roads ---
const cobbles = () => {
	row(TROUBLE.map(i => ROAD[i]), 7.5, "#1f1836", "#8d80ad");
	row(LANES.map(i => ROAD[i]), 5, "#3a2f5c", "#9d8bc9"); row(MAINS.map(i => ROAD[i]), 9, "#3a2f5c", "#b3a3d6"); put(wide(ROAD[OLD], 9, "#3a2f5c", 'stroke-dasharray="26 5"'), wide(ROAD[OLD], 7, "#8478a6", 'stroke-dasharray="22 9"'));
	put(wide(SUNK, 7, "#123f5e", 'opacity="0.75"'), wide(SUNK, 5, "#5f94a8", 'opacity="0.55"'), wide(OLDROAD, 8.6, "#3a2f5c"), wide(OLDROAD, 7, "#b3a3d6")); const s = ROAD[STAR]; put(wide(s, 20, "#6f8dff", 'opacity="0.28"'), wide(s, 14.5, "#2a2358"), wide(s, 12, "#4a4fc0"), ...[-3.6, 0, 3.6].map((d, k) => wide(s.map(([x, y], i) => { const a = s[Math.max(0, i - 1)], b = s[Math.min(s.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [x - (b[1] - a[1]) / l * d, y + (b[0] - a[0]) / l * d]; }), k === 1 ? 0.8 : 1.5, "#dfe6ff", k === 1 ? 'opacity="0.7"' : "")));
};
cobbles();

// --- Buildings ---
const cliff = (x, y) => Math.min(near(T1, x, y), near(T2, x, y), near(T3, x, y), near(T4, x, y));
KEEP = (x, y) => near(CANAL, x, y) > 8.5 && !inside(LAKE, x, y) && near(LAKE, x, y) > 4 && near(GORGE, x, y) > 44 && cliff(x, y) > 5 && Math.hypot(x - SQ[0], y - SQ[1]) > 31 && Math.hypot(x - TREE[0], y - TREE[1]) > 29 && Math.hypot(x - 650, y - 402) > 24 && x > 26 && x < 1222 && y > 30 && y < 872 && Math.hypot(x - PRACTICE[0], y - PRACTICE[1]) > 34 && !inside(T4, x, y);
const named = (i, t, side, w, h, col, name, kind = "house") => { for (let k = 0; k < 40; k++) { const u = t + (k % 2 ? -1 : 1) * Math.ceil(k / 2) * 0.008, [x, y, a] = beside(ROADS[i][0], u, side, ROADS[i][1] + 2 + h / 2), b = { x, y, w, h, r: deg(a), col, name, kind }; if (fits(b)) { B.push(b); return b; } } console.log("!! no room for", name); return { x: 0, y: 0 }; };
const inn = named(2, 0.5, -1, 22, 15, "#a8482c", "The Wizard Inn"), tavern = named(3, 0.585, -1, 20, 15, "#6a3f8a", "Lantern Tavern"), potions = named(0, 0.72, -1, 17, 13, "#3f7f6b", "Potions"), robes = named(7, 0.3, 1, 15, 11, "#7a3f8f", "Robes"), wands = named(1, 0.8, 1, 16, 12, "#4f4fa8", "Magic weapons"), burger = named(0, 0.3, 1, 18, 13, "#c9302c", "MagicBurger"), books = named(10, 0.5, -1, 16, 12, "#4a5aa0", "Books"), gas = named(1, 0.16, 1, 22, 15, "#3f9fc8", "Mana fuel"), pets = named(12, 0.5, 1, 15, 11, "#8a5a3a", "Pets"), hall = named(5, 0.06, -1, 1, 1, "", "x");
if (hall.name) B.splice(B.indexOf(hall), 1);
const LAKESIDE = ["#a8482c", "#b5562f", "#8f3f2a"], PURPLE = ["#5f4a9a", "#6f4f9f", "#4f4590", "#7a4a8f"], HILL = ["#2f7f72", "#3a8f7a", "#2a6f70"], GRIM = ["#3f3a5f", "#4a3f66", "#45405a"];
function town(i, from, to, every, chance = 1) {
	for (let t = from; t < to; t += every) for (const side of [1, -1]) {
		if (rnd() > chance) continue;
		const cone = rnd() < 0.42, w = cone ? 9 + rnd() * 4 : 10 + rnd() * 5, h = cone ? w : 8 + rnd() * 3, [x, y, a] = beside(ROADS[i][0], t, side, ROADS[i][1] + 1.6 + rnd() * 2 + h / 2);
		const cols = TROUBLE.includes(i) ? WRONG[i - 14][3] : x < 250 ? LAKESIDE : i === OLD ? GRIM : y > 560 ? HILL : PURPLE, b = { x, y, w, h, r: deg(a) + rnd() * 14 - 7, col: cols[Math.floor(rnd() * cols.length)], name: "", kind: cone ? "cone" : "house" };
		if (fits(b)) B.push(b);
	}
}
MAINS.forEach(i => town(i, 0.05, 0.96, 0.011)); LANES.forEach(i => town(i, 0.06, 0.95, 0.03)); TROUBLE.forEach(i => town(i, 0.07, 0.93, 0.02)); town(STAR, 0.07, 0.2, 0.012); town(OLD, 0.5, 0.86, 0.02, 0.55); town(OLD, 0.08, 0.22, 0.02, 0.7);
check("wizard town");
const glow = (x, y, c = "#ffd76a", r = 1.1) => put(circ(x, y, r * 3, c, 'opacity="0.22"'), circ(x, y, r, c));
const cone = (x, y, r, c) => put(circ(x + 2, y + 3, r, "#0c0a1c", 'opacity="0.45"'), circ(x, y, r, c, INK), ...Array.from({ length: 10 }, (_, k) => `<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(k * 0.628) * r)} ${Y(y + Math.sin(k * 0.628) * r)}" stroke="#14102a" stroke-width="1.5" opacity="0.5"/>`), circ(x - r * 0.28, y - r * 0.3, r * 0.45, "#fff", 'opacity="0.13"'), circ(x, y, 1.1, "#f2c14e", INK));
for (const b of [...B].sort((p, q) => p.y - q.y)) { b.kind === "cone" ? cone(b.x, b.y, b.w / 2, b.col) : roof(b); const a = b.r / 57.3; glow(b.x - Math.sin(a) * -b.h * 0.52, b.y + Math.cos(a) * -b.h * 0.52 + b.h * 0, rnd() < 0.22 ? "#54f0a0" : "#ffd76a", 0.9); }
// Bridges wherever a road meets the canal or the gorge
for (const [i, p] of ROAD.entries()) for (const [w, half] of [[CANAL, 8], [GORGE, 36]]) {
	let best = null; for (let k = 1; k < p.length; k++) { const d = near(w, ...p[k]); if (d < 4 && (!best || d < best.d)) best = { d, k }; } if (!best) continue;
	const part = p.filter((q, k) => Math.abs(k - best.k) < 14 && near(w, ...q) < half), wd = ROADS[i][1] * 2; if (part.length < 2) { const q = p[best.k], z = p[best.k - 1]; part.splice(0, 9, ...[-1, 1].map(s => { const l = Math.hypot(q[0] - z[0], q[1] - z[1]); return [q[0] + (q[0] - z[0]) / l * half * s, q[1] + (q[1] - z[1]) / l * half * s]; })); }
	if (half > 20) put(wide(part.map(([x, y]) => [x + 6, y + 12]), wd + 4, "#0c0820", 'opacity="0.5"'));
	put(`<g>${wide(part, wd + 5, "#8d86c9").replace('stroke-linecap="round"', 'stroke-linecap="butt"')}${wide(part, wd + 1.5, i === STAR ? "#4a4fc0" : "#b3a3d6").replace('stroke-linecap="round"', 'stroke-linecap="butt"')}</g>`);
	if (i === STAR) { put(wide(part, 9, "#6f7cff").replace('stroke-linecap="round"', 'stroke-linecap="butt"'), wide(part, 1.6, "#eef2ff")); for (const q of [part[0], part[Math.floor(part.length / 2)], part[part.length - 1]]) put(circ(q[0], q[1] - 9.5, 2.6, "#ffb52e", INK), circ(q[0], q[1] + 9.5, 2.6, "#ffb52e", INK)); }
}
// The four streets: a gate at the start, strange lights, a boss tower at the end
for (const [, , i, cols, g] of WRONG) {
	const p = ROAD[i], a = p[2], e = p[p.length - 1], z = p[p.length - 2], l = Math.hypot(e[0] - z[0], e[1] - z[1]), q = [e[0] + (e[0] - z[0]) / l * 9, e[1] + (e[1] - z[1]) / l * 9];
	put(at(a[0], a[1], deg(Math.atan2(p[3][1] - p[1][1], p[3][0] - p[1][0])), R(4, 15, "#2b2148") + `<circle cy="${-7.5 * S}" r="6" fill="${g}" stroke="#2b2116" stroke-width="2"/><circle cy="${7.5 * S}" r="6" fill="${g}" stroke="#2b2116" stroke-width="2"/>`));
	for (let k = 5; k < p.length - 2; k += 2) glow(p[k][0] + rnd() * 5 - 2.5, p[k][1] + rnd() * 5 - 2.5, g, 1.1);
	put(circ(...q, 17, "#1f1836"), circ(...q, 15.5, "#8d80ad")); cone(...q, 11, cols[1]); put(`<path transform="translate(${X(q[0])} ${Y(q[1]) - 24})" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3" stroke-linejoin="round"/>`);
}
// Piers on the lake, with people who look for the drowned town
for (const [x, y, w, r] of [[122, 120, 44, 12], [118, 196, 50, -4], [104, 344, 42, 20]]) { put(at(x - 14, y, r, R(w, 5, "#8a5f3a") + Array.from({ length: 9 }, (_, k) => `<path d="M${(-w / 2 + k * w / 8) * S} ${-2.5 * S}v${5 * S}" stroke="#3b2413" stroke-width="2"/>`).join(""))); for (let k = 0; k < 2; k++) put(circ(x - 26 + k * 9, y - 1 + (k ? 1 : -3) * 0.5, 2.1, ["#7a4fb5", "#3b68b0"][k], INK)); }
// Midnight Square and the clock that stands still
put(circ(...SQ, 30, "#3a2f5c"), circ(...SQ, 28, "#c7b9e6"), circ(...SQ, 20, "none", 'stroke="#8f7fc0" stroke-width="3"')); put(circ(SQ[0] + 3, SQ[1] + 4, 9.5, "#14102a", 'opacity="0.5"'), circ(...SQ, 9.5, "#4a4590", INK), circ(...SQ, 7.4, "#fff6d8", INK), at(...SQ, 0, `<path d="M0 2V${-6 * S}M0 2V${-4.2 * S}" stroke="#2b2116" stroke-width="4"/><circle r="3" fill="#2b2116"/>`)); for (let k = 0; k < 8; k++) glow(SQ[0] + Math.cos(k * 0.785) * 24, SQ[1] + Math.sin(k * 0.785) * 24, "#ffcf5a", 1.2);
// The great blue tree with the tavern's tables under it
put(circ(...TREE, 27, "#6f5f9a"), circ(...TREE, 25, "#a594cc")); for (let k = 0; k < 7; k++) { const a = k * 0.898 + 0.3; put(circ(TREE[0] + Math.cos(a) * 19, TREE[1] + Math.sin(a) * 19, 2.6, "#7a4a2a", INK)); glow(TREE[0] + Math.cos(a + 0.4) * 22, TREE[1] + Math.sin(a + 0.4) * 22, "#ffcf5a", 1.2); } for (let k = 0; k < 7; k++) put(circ(TREE[0] + Math.cos(k * 0.898) * 7.5, TREE[1] + Math.sin(k * 0.898) * 7.5, 7.5, ["#2f6f9f", "#3a7fb5", "#2a5f94"][k % 3], 'opacity="0.95"')); put(circ(TREE[0] - 2, TREE[1] - 3, 6, "#5fa8d8")); for (let k = 0; k < 9; k++) put(circ(TREE[0] + rnd() * 22 - 11, TREE[1] + rnd() * 22 - 11, 1.1, "#d79bff"));

// === The Academy on its rock ===
plateau(T4, 34, "#5f57a0", "#5a4d86", "#2f2654"); put(wide(ROAD[STAR].slice(-24), 14.5, "#2a2358"), wide(ROAD[STAR].slice(-24), 12, "#4a4fc0"), wide(ROAD[STAR].slice(-24), 2, "#dfe6ff"));
const AC = [[986, 240], [974, 120], [1040, 64], [1124, 84], [1146, 190], [1106, 250], [1062, 258], [1020, 256]];
put(`<path d="${shape(AC)}" fill="#8a84b8"/>`, wide([...AC, AC[0]], 9, "#2f2a52"), wide([...AC, AC[0]], 6, "#6a6596")); const keep = (x, y, w, h, r, c) => roof({ x, y, w, h, r, col: c });
keep(1056, 130, 92, 34, 8, "#3f3f7f"); keep(1004, 176, 70, 22, 84, "#484590"); keep(1116, 178, 66, 20, 82, "#484590"); put(circ(1060, 196, 20, "#b7aee0", INK), circ(1060, 196, 7, "#4f8dff", INK), circ(1060, 196, 3.4, "#bfe9ff"));
for (const [x, y] of AC) cone(x, y, 9, "#2f3570"); cone(1056, 128, 17, "#3a4590"); cone(1016, 122, 11, "#2f3570"); cone(1098, 136, 11, "#2f3570"); put(at(1062, 258, 0, R(16, 8, "#4a4fc0"))); cone(1050, 258, 6, "#2f3570"); cone(1074, 258, 6, "#2f3570"); for (const [x, y] of [[1030, 140], [1082, 146], [1004, 160], [1004, 196], [1116, 160], [1116, 196]]) glow(x, y, "#ffd76a", 1.6);
put(circ(1086, 226, 4.4, "#14102a", INK), circ(1086, 226, 2, "#ff5a6a"));
// Practice ground
put(circ(...PRACTICE, 31, "#2c234e"), circ(...PRACTICE, 29, "#8f82c0"), circ(...PRACTICE, 18, "none", 'stroke="#5f52a0" stroke-width="4"')); for (const [x, y] of [[1150, 384], [1160, 380], [1172, 380], [1182, 385]]) put(circ(x, y, 2.8, "#c9a24e", INK)); put(circ(1160, 414, 2.6, "#7a4fb5", INK), circ(1174, 414, 2.6, "#3b68b0", INK));

// === Up in the sky: the mana that falls upward, and the floating islands ===
const UP = [766, 452];
for (const [x, y, r] of [[838, 590, 44], [944, 664, 33], [890, 470, 15], [1010, 560, 13]]) put(blob(x + 24, y + 44, r, "#07051a", 0.1, 'opacity="0.42"'));
put(circ(...UP, 22, "#7fd4ff", 'opacity="0.25"'), circ(...UP, 14, "#7fd4ff", 'opacity="0.5"'), circ(...UP, 8, "#eafaff")); for (let k = 0; k < 14; k++) put(circ(UP[0] + k * 4.4, UP[1] + k * 7, 5.5 - k * 0.16, k % 2 ? "#9fe3ff" : "#dff6ff", 'opacity="0.75"'));
const isle = (x, y, r, top = "#4f8f6a") => put(blob(x + 2, y + 9, r * 0.92, "#2b2148", 0.12), blob(x + 1, y + 5, r * 0.98, "#5a4d86", 0.1, INK), blob(x, y, r, top, 0.08, INK));
isle(838, 590, 44, "#4a7f80"); isle(944, 664, 33, "#5f57a0"); isle(890, 470, 15, "#5f57a0"); isle(1010, 560, 13, "#5f57a0"); 
for (let k = 0; k < 16; k++) { const a = rnd() * 6.283, d = 12 + rnd() * 26; put(circ(838 + Math.cos(a) * d, 590 + Math.sin(a) * d, 3 + rnd() * 2.4, ["#d79bff", "#f2a9e0", "#8fe3ff"][k % 3], 'stroke="#2b2148" stroke-width="1.5"')); } put(circ(838, 590, 8, "#bfe9ff", INK), circ(838, 590, 5, "#f7f3ff"));
cone(944, 662, 18, "#2f3570"); put(at(952, 650, 38, R(6, 24, "#c9a24e") + R(8, 4, "#8a6a2e", INK, 0, -11))); 
for (const [a, b, n] of [[[874, 616], [918, 644], 4], [[884, 572], [1000, 566], 6], [[900, 486], [872, 556], 4], [[1008, 546], [962, 388], 7]]) for (let k = 0; k < n; k++) { const f = (k + 0.5) / n; put(circ(a[0] + (b[0] - a[0]) * f + 2, a[1] + (b[1] - a[1]) * f + 4, 4, "#07051a", 'opacity="0.4"'), circ(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, 4, "#b7aee0", INK)); }

// Trees: purple, blue and dark green, with fireflies; crystals and rock at the edge
// Glowing mushrooms to pick for potions
for (const [mx, my, n] of [[622, 300, 16], [612, 66, 14], [870, 70, 14], [540, 716, 12]]) for (let i = 0; i < n; i++) { const a = rnd() * 6.283, d = Math.sqrt(rnd()) * 26, x = mx + Math.cos(a) * d, y = my + Math.sin(a) * d * 0.8; put(circ(x, y, 4.2, "#6ff0c8", 'opacity="0.2"'), circ(x, y, 2.5, ["#6ff0c8", "#f2a9e0", "#8fe3ff"][i % 3], 'stroke="#1a1434" stroke-width="1.5"'), circ(x - 0.7, y - 0.7, 0.6, "#fff")); }
const list = [], clear = (x, y, r) => ROADS.every(([l, h]) => near(l, x, y) > h + r + 1) && near(CANAL, x, y) > 8 + r && near(GORGE, x, y) > 40 + r && [[622, 300], [612, 66], [870, 70], [540, 716]].every(([a, b]) => Math.hypot(x - a, y - b) > 28 + r) && TROUBLE.every(i => Math.hypot(x - ROAD[i][ROAD[i].length - 1][0], y - ROAD[i][ROAD[i].length - 1][1]) > 26 + r) && !inside(LAKE, x, y) && near(LAKE, x, y) > r + 3 && cliff(x, y) > r + 5 && !inside(T4, x, y) && !B.some(b => within(b, x, y, r + 1)) && Math.hypot(x - SQ[0], y - SQ[1]) > 32 + r && Math.hypot(x - TREE[0], y - TREE[1]) > 28 + r && Math.hypot(x - PRACTICE[0], y - PRACTICE[1]) > 32 + r && Math.hypot(x - 650, y - 402) > 20 + r && [[838, 590, 52], [944, 664, 42], [890, 470, 20], [1010, 560, 18]].every(([a, b, c]) => Math.hypot(x - a, y - b) > c + r);
for (let i = 0; i < 9000 && list.length < 520; i++) { const x = rnd() * WM, y = rnd() * HM, r = 4.5 + rnd() * 4.5; if (clear(x, y, r) && !list.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * 0.9)) list.push([x, y, r, [["#6a3fa0", "#7a4fb5", "#5a3590"], ["#2a5f70", "#2f6f6a", "#26556a"], ["#3a5fa0", "#34528f", "#466fb5"]][Math.floor(rnd() * 3)]]); }
for (const t of list.sort((a, b) => a[1] - b[1])) put(tree(...t)); for (let i = 0; i < 130; i++) { const x = rnd() * WM, y = rnd() * HM; if (!inside(LAKE, x, y)) glow(x, y, ["#ffe08a", "#8fe3c8", "#d79bff"][i % 3], 0.7); }
rim(560, 26, ["#4f4878", "#5a5288", "#443d69"], (x, y) => ROADS.every(([l]) => near(l, x, y) > 15) && !(x < 175 && y < 430) && near(GORGE, x, y) > 34 && !inside(T4, x, y), [9, 10]);
for (let i = 0; i < 46; i++) { const s = i % 3, x = s === 0 ? WM - 14 - rnd() * 22 : rnd() * WM, y = s === 0 ? rnd() * HM : s === 1 ? 14 + rnd() * 16 : HM - 12 - rnd() * 16; if (x > 190 && ROADS.every(([l]) => near(l, x, y) > 16)) put(at(x, y, rnd() * 50 - 25, `<path d="M0 -20L7 -4L4 10H-4L-7 -4Z" fill="${["#8fe3ff", "#c79bff", "#f2a9e0"][i % 3]}" stroke="#2b2148" stroke-width="2"/>`)); }
const FOES = [[206, 662, 8, "easy"], [116, 648, 8, "easy"], [76, 700, 8, "easy"], [180, 762, 8, "easy"], [246, 772, 8, "easy"], [150, 840, 4, "medium"], [642, 562, 6, "medium"], [698, 518, 7, "medium"], [662, 478, 6, "medium"], [800, 758, 7, "medium"], [812, 700, 7, "medium"], [876, 734, 8, "medium"], [930, 758, 8, "medium"], [1098, 464, 5, "hard"], [1028, 450, 6, "hard"], [1060, 506, 6, "hard"], [1120, 536, 6, "hard"], [1070, 600, 6, "medium"], [1190, 780, 7, "medium"], [1196, 690, 6, "medium"], [1086, 830, 6, "hard"]];
FOES.forEach(f => count(...f)); console.log("wizard enemies:", FOES.reduce((a, f) => a + f[2], 0));
frame();

label(62, 262, "The drowned town", "under the water", 20); label(204, 330, "The Lake Quarter", "", 26); label(inn.x + 4, inn.y + 18, "The Wizard Inn", "", 18); label(SQ[0], SQ[1] + 24, "Midnight Square", "the clock stands still", 23); label(TREE[0], TREE[1] + 34, "The Blue Tree", "", 20); label(tavern.x - 12, tavern.y + 2, "Lantern Tavern", "", 18, "end"); label(potions.x, potions.y - 11, "Potions", "", 17); label(robes.x + 14, robes.y + 6, "Robes", "", 17, "start"); label(wands.x, wands.y + 14, "Magic weapons", "", 17); label(burger.x, burger.y - 10, "MagicBurger", "", 17); label(books.x + 2, books.y + 14, "Books", "", 17); label(gas.x, gas.y + 17, "Mana fuel", "", 18); label(pets.x, pets.y + 13, "Pets", "", 17);
label(500, 88, "The Lantern Streets", "", 26); label(560, 756, "The Hill Gardens", "round houses on green banks", 26); label(826, 92, "The Star Road", "you can drive on starlight", 26); label(1060, 44, "The Wizard Academy", "", 32); label(1094, 236, "cellar", "", 16, "start"); label(1166, 360, "Practice ground", "", 19); label(792, 424, "The Upfall", "mana falls up: jump in", 24, "start"); label(838, 650, "The Moon Garden", "", 22); label(944, 704, "The Star Tower", "", 21); label(930, 520, "stepping stones", "", 16); label(1166, 840, "The Wild Side", "spells that got away", 26); label(706, 300, "The Gorge", "", 22); label(160, 706, ...WRONG[0].slice(0, 2), 26); label(664, 628, ...WRONG[1].slice(0, 2), 24); label(934, 782, ...WRONG[2].slice(0, 2), 24); label(1108, 420, "Mirror Row", "", 24); label(1090, 566, "your own reflection fights you", "", 16); label(612, 340, "glowing mushrooms", "pick them for potions", 17);
for (const [x, y, t] of [[214, 470, "+5 m"], [336, 610, "+15 m"], [660, 672, "+35 m"], [880, 330, "+60 m"], [960, 284, "+95 m"], [716, 64, "-40 m"], [838, 560, "+120 m"]]) put(`<g transform="translate(${X(x)} ${Y(y)})"><rect x="-36" y="-17" width="72" height="26" rx="13" fill="#1a1434" stroke="#dfe6ff" stroke-width="2"/><text y="3" font-size="17" font-weight="700" text-anchor="middle" fill="#fff">${t}</text></g>`);
way(440, 24, "&#8593; to the South Farms", "start"); way(14, 610, "&#8592; to the Mana Well", "start"); way(436, 884, "&#8595; to the Dragonfields", "start"); way(10, 34, "Lake Sally", "start"); label(70, 150, "the old road", "", 16);
panel("Wizard Town", [[dash("#3a2f5c", 28) + dash("#b3a3d6", 22), "Purple stone road (you can drive)"], [dash("#3a2f5c", 18) + dash("#9d8bc9", 13), "Lanes and steps, on foot"], [dash("#6f8dff", 32, 'opacity="0.4"') + dash("#4a4fc0", 22) + dash("#eef2ff", 3), "The Star Road: light, and fast"], ['<circle cx="28" r="20" fill="#7fd4ff" opacity="0.3"/><circle cx="28" r="11" fill="#7fd4ff"/><circle cx="28" r="6" fill="#fff"/>', "The Upfall: takes you up"], ['<circle cx="28" cy="5" r="17" fill="#2b2148"/><circle cx="28" r="17" fill="#4a7f80" stroke="#2b2116" stroke-width="2"/>', "Floating island"], ['<circle cx="28" r="15" fill="#a8482c" stroke="#2b2116" stroke-width="2"/><circle cx="28" r="3" fill="#f2c14e"/>', "Red roofs: by the lake"], ['<circle cx="28" r="15" fill="#5f4a9a" stroke="#2b2116" stroke-width="2"/><circle cx="28" r="3" fill="#f2c14e"/>', "Purple roofs: the old town"], ['<circle cx="28" r="15" fill="#2f7f72" stroke="#2b2116" stroke-width="2"/><circle cx="28" r="3" fill="#f2c14e"/>', "Green roofs: the hills"], ['<circle cx="8" r="11" fill="#8a5a2b" stroke="#2b2116" stroke-width="2"/><circle cx="23" r="11" fill="#cdbb88" stroke="#2b2116" stroke-width="2"/><circle cx="38" r="11" fill="#79b52f" stroke="#2b2116" stroke-width="2"/><circle cx="53" r="11" fill="#a9c4d8" stroke="#2b2116" stroke-width="2"/>', "Streets where magic went wrong"], ['<path transform="translate(28 4)" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3" stroke-linejoin="round"/>', "Boss tower at the end of the street"], ['<rect x="-2" y="-13" width="60" height="26" rx="13" fill="#1a1434" stroke="#8d86c9" stroke-width="2"/><text x="28" y="6" font-size="15" font-weight="700" text-anchor="middle" fill="#fff">+15 m</text>', "Height above the lake"], ['<path d="M28 -20L36 -4L32 12H24L20 -4Z" fill="#8fe3ff" stroke="#2b2148" stroke-width="2"/>', "Rock and crystal: the edge"]], "Who's there (how many)", [["easy", "Easy: living furniture"], ["medium", "Medium: books, potion slimes, stray spells"], ["hard", "Hard: your reflections, a spell that grew"]], "wizard_town_map.svg");
console.log("wizard", W, H);

// ============================================ Wizard Town, from the side ============================================
{
	const w = 2300, h = 1060, s = [], sx = x => 60 + x * 1.75, sy = m => 830 - m * 3.4; let sd = 5; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	s.push(`<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0d0a26"/><stop offset="0.6" stop-color="#2c1f5e"/><stop offset="1" stop-color="#4a2f7a"/></linearGradient><clipPath id="c"><rect x="40" y="40" width="2220" height="980" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><g clip-path="url(#c)"><rect width="${w}" height="${h}" fill="url(#sky)"/>`);
	for (let i = 0; i < 260; i++) s.push(`<circle cx="${rr() * w}" cy="${rr() * 620}" r="${0.8 + rr() * 2}" fill="#fff" opacity="${0.4 + rr() * 0.6}"/>`);
	s.push(`<circle cx="1260" cy="250" r="170" fill="#8f9be0"/><circle cx="1260" cy="250" r="170" fill="none" stroke="#dfe6ff" stroke-width="3" opacity="0.6"/><path d="M1105 190Q1260 250 1420 200M1096 270Q1260 330 1424 280M1125 350Q1260 390 1395 350" stroke="#b9c3f5" stroke-width="16" fill="none" opacity="0.5"/><ellipse cx="420" cy="180" rx="130" ry="34" fill="#3fae7a" opacity="0.25"/><ellipse cx="560" cy="210" rx="120" ry="30" fill="#c0394f" opacity="0.25"/>`);
	const land = [[-60, -26], [150, -26], [176, 4], [250, 5], [262, 15], [430, 17], [560, 17], [580, 35], [672, 37], [690, -40], [764, -40], [782, 58], [900, 62], [940, 62], [962, 95], [1180, 95], [1196, 60], [1270, 62]];
	s.push(`<path d="M${land.map(([x, m]) => sx(x) + " " + sy(m)).join("L")}L${w} ${h}L0 ${h}Z" fill="#2a2148" stroke="#8d86c9" stroke-width="5" stroke-linejoin="round"/><path d="M${sx(-40)} ${sy(0)}H${sx(172)}L${sx(150)} ${sy(-26)}H${sx(-40)}Z" fill="#1f7fb0" opacity="0.85"/>`);
	const hs = (x, m, wd, ht, c, lit = "#ffd76a", tall = 1.5) => { const X0 = sx(x), y0 = sy(m); s.push(`<rect x="${X0 - wd / 2}" y="${y0 - ht}" width="${wd}" height="${ht}" fill="#3a3466" stroke="#14102a" stroke-width="3"/><path d="M${X0 - wd * 0.72} ${y0 - ht}Q${X0 - wd * 0.2} ${y0 - ht - ht * tall * 0.4} ${X0} ${y0 - ht - ht * tall}Q${X0 + wd * 0.2} ${y0 - ht - ht * tall * 0.4} ${X0 + wd * 0.72} ${y0 - ht}Z" fill="${c}" stroke="#14102a" stroke-width="3"/><rect x="${X0 - 5}" y="${y0 - ht * 0.7}" width="10" height="14" rx="4" fill="${lit}"/>`); };
	for (const [x, q] of [[40, 22], [70, 34], [100, 26], [126, 18]]) s.push(`<g opacity="0.75"><rect x="${sx(x) - 14}" y="${sy(-26) - q}" width="28" height="${q}" fill="#123f5e"/><path d="M${sx(x) - 20} ${sy(-26) - q}L${sx(x)} ${sy(-26) - q - 26}L${sx(x) + 20} ${sy(-26) - q}Z" fill="#123f5e"/></g>`); s.push(`<circle cx="${sx(70)}" cy="${sy(-26) - 20}" r="5" fill="#6ff0c8"/>`);
	[[190, 34, 44], [212, 28, 34], [236, 36, 52]].forEach(([x, a, b]) => hs(x, 5, a, b, "#b5562f", "#8ff0c0")); [[284, 34, 40], [312, 30, 60], [340, 36, 38], [366, 28, 48], [500, 34, 44], [528, 30, 62], [552, 34, 36]].forEach(([x, a, b], i) => hs(x, 16, a, b, i % 2 ? "#6f4f9f" : "#5f4a9a", i === 1 ? "#54f0a0" : "#ffd76a")); [[606, 36, 36], [634, 32, 50], [658, 30, 34]].forEach(([x, a, b]) => hs(x, 36, a, b, "#2f7f72", "#ffd76a", 1.9));
	const cx = sx(440), cy = sy(17); s.push(`<rect x="${cx - 24}" y="${cy - 150}" width="48" height="150" fill="#4a4590" stroke="#14102a" stroke-width="3"/><path d="M${cx - 34} ${cy - 150}L${cx} ${cy - 230}L${cx + 34} ${cy - 150}Z" fill="#3a2f6a" stroke="#14102a" stroke-width="3"/><circle cx="${cx}" cy="${cy - 118}" r="19" fill="#fff6d8" stroke="#14102a" stroke-width="3"/><path d="M${cx} ${cy - 118}v-15" stroke="#14102a" stroke-width="4"/>`);
	// The Star Road over the gorge and up to the Academy
	s.push(`<path d="M${sx(470)} ${sy(18)}Q${sx(600)} ${sy(46)} ${sx(727)} ${sy(56)}T${sx(960)} ${sy(80)}T${sx(1040)} ${sy(95)}" stroke="#6f8dff" stroke-width="30" fill="none" opacity="0.35"/><path d="M${sx(470)} ${sy(18)}Q${sx(600)} ${sy(46)} ${sx(727)} ${sy(56)}T${sx(960)} ${sy(80)}T${sx(1040)} ${sy(95)}" stroke="#7f95ff" stroke-width="13" fill="none"/><path d="M${sx(470)} ${sy(18)}Q${sx(600)} ${sy(46)} ${sx(727)} ${sy(56)}T${sx(960)} ${sy(80)}T${sx(1040)} ${sy(95)}" stroke="#fff" stroke-width="3" fill="none"/>`);
	// The Academy
	const ax = sx(1080), ay = sy(95); s.push(`<rect x="${ax - 130}" y="${ay - 110}" width="260" height="110" fill="#4f4a80" stroke="#14102a" stroke-width="4"/>`); for (const [d, t, wd] of [[-130, 190, 44], [-62, 250, 40], [0, 330, 58], [70, 230, 40], [130, 180, 44]]) s.push(`<rect x="${ax + d - wd / 2}" y="${ay - t}" width="${wd}" height="${t}" fill="#5a5490" stroke="#14102a" stroke-width="4"/><path d="M${ax + d - wd * 0.75} ${ay - t}L${ax + d} ${ay - t - wd * 1.9}L${ax + d + wd * 0.75} ${ay - t}Z" fill="#2a2a5c" stroke="#14102a" stroke-width="4"/>${[0.25, 0.5, 0.75].map(f => `<rect x="${ax + d - 5}" y="${ay - t * f - 20}" width="10" height="18" rx="5" fill="#ffd76a"/>`).join("")}`);
	// The Upfall and the islands
	const ux = sx(727); s.push(`<path d="M${ux - 20} ${sy(-40)}Q${ux - 8} ${sy(40)} ${sx(770)} ${sy(124)}H${sx(800)}Q${ux + 30} ${sy(40)} ${ux + 24} ${sy(-40)}Z" fill="#7fd4ff" opacity="0.55"/>${[0, 1, 2, 3, 4].map(k => `<path d="M${ux - 12 + k * 7} ${sy(-38)}Q${ux + k * 7} ${sy(40)} ${sx(774) + k * 9} ${sy(122)}" stroke="#eafaff" stroke-width="3" fill="none" stroke-dasharray="26 16"/>`).join("")}<ellipse cx="${ux}" cy="${sy(-40)}" rx="64" ry="9" fill="#4f8dff"/>`);
	const is = (x, m, r, c) => s.push(`<path d="M${sx(x) - r} ${sy(m)}Q${sx(x) - r * 0.5} ${sy(m) + r * 0.9} ${sx(x)} ${sy(m) + r * 1.15}Q${sx(x) + r * 0.55} ${sy(m) + r * 0.8} ${sx(x) + r} ${sy(m)}Z" fill="#4a3f78" stroke="#14102a" stroke-width="4"/><ellipse cx="${sx(x)}" cy="${sy(m)}" rx="${r}" ry="${r * 0.16}" fill="${c}" stroke="#14102a" stroke-width="3"/>`);
	is(808, 122, 92, "#4a7f80"); for (let k = 0; k < 8; k++) s.push(`<circle cx="${sx(808) - 66 + k * 19}" cy="${sy(122) - 10 - (k % 3) * 7}" r="11" fill="${["#d79bff", "#f2a9e0", "#8fe3ff"][k % 3]}" stroke="#14102a" stroke-width="2"/>`); is(920, 146, 60, "#5f57a0"); hs(920, 147, 44, 62, "#2f3570"); s.push(`<path d="M${sx(920) + 6} ${sy(147) - 70}l58 -44" stroke="#c9a24e" stroke-width="14"/>`); 
	s.push("</g>", `<rect x="40" y="40" width="2220" height="980" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`);
	const tx = (x, y, t, sub = "", z = 25) => s.push(`<text x="${x}" y="${y}" font-size="${z}" font-weight="700" text-anchor="middle" ${HALO}>${t}</text>${sub ? `<text x="${x}" y="${y + 23}" font-size="18" text-anchor="middle" ${HALO}>${sub}</text>` : ""}`);
	s.push(`<text x="86" y="108" font-size="46" font-weight="800" fill="#f6eed8">Wizard Town from the side</text><text x="88" y="142" font-size="21" fill="#f6eed8">West (the lake) on the left, east (the Academy) on the right. Heights drawn about twice as high as they are.</text>`);
	tx(sx(84), 962, "The drowned town", "Lake Sally"); tx(sx(212), 872, "The Lake Quarter", "+5 m"); tx(sx(440), 872, "Midnight Square and the Lantern Streets", "+15 m"); tx(sx(632), 800, "Hill Gardens", "+35 m"); tx(ux, 1000, "The Gorge, -40 m"); tx(ux - 130, 560, "The Upfall", "mana falls up"); tx(sx(846), 712, "The Star Road"); tx(ax, 560, "The Wizard Academy", "+95 m"); tx(sx(790), 338, "The Moon Garden", "+120 m"); tx(sx(920) + 30, 178, "The Star Tower", "+145 m");
	fs.writeFileSync(path.join(__dirname, "../docs/wizard_town_side.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
