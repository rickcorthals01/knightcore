// Draws docs/dragonfields_map.svg (1250 x 950 m, north is up) and docs/dragonfields_view.svg (GDD §48).
// x and y are the world's x - 2010 and z + 2600.   node tools/draw_dragonfields_map.js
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


// A dragon from above, nose to the right; one unit is a metre when size is 1 (30 m long)
const DRAGON = (x, y, size, rot, c, c2) => at(x, y, rot, `<g transform="scale(${(S * size).toFixed(2)})" stroke="#1c121a" stroke-width="${(1.6 / size / S * 1.2).toFixed(2)}" stroke-linejoin="round"><path d="M-17 4Q-12 -3 -5 -2L-5 2Q-12 1 -17 4Z" fill="${c}"/><path d="M4 -2Q0 -13 -9 -14L-6 -10L-10 -8L-5 -6L-7 -3Z" fill="${c2}"/><path d="M4 2Q0 13 -9 14L-6 10L-10 8L-5 6L-7 3Z" fill="${c2}"/><ellipse rx="7" ry="3.4" fill="${c}"/><path d="M5 -2Q9 -1.6 10 -2.2Q14 -2 15 0Q14 2 10 2.2Q9 1.6 5 2Z" fill="${c}"/><path d="M10.4 -2L8 -3.4M10.4 2L8 3.4" fill="none"/></g>`);
const GEM = (x, y, k, r = 0) => at(x, y, r, `<g transform="scale(${(k * S).toFixed(2)})" stroke="#3a1250" stroke-width="0.5" stroke-linejoin="round"><path d="M-3 3L-5 -2L-3 -5L-1 3Z" fill="#b04be0"/><path d="M-1.6 3.4L-1.4 -7L0.6 -9L2 -6L2 3.4Z" fill="#d98bff"/><path d="M2 3L3 -3L5 -4.4L5.4 2Z" fill="#9a35cc"/><path d="M-0.6 1V-6" stroke="#fff" opacity="0.7"/></g>`);


// The Old One: a dragon that has slept so long that it became a hill. [x, y, half its width, how high]; drawn with its
// nose to the right, then turned round: on the map it lies at 1470 - x, y + 250, nose to the west.
const OLD = [[300, 655, 3, 3], [262, 590, 9, 8], [285, 515, 16, 16], [355, 462, 30, 34], [445, 440, 62, 78], [540, 442, 74, 96], [628, 424, 54, 74], [688, 384, 32, 44], [722, 338, 27, 38], [770, 314, 36, 52], [818, 318, 27, 38], [846, 326, 12, 18]];
const SPINE = smooth(OLD.map(p => [p[0], p[1]])), val = (i, k) => { const t = i / 12, a = Math.min(OLD.length - 1, Math.floor(t)), b = Math.min(OLD.length - 1, a + 1), f = t - a, e = f * f * (3 - 2 * f); return OLD[a][k] * (1 - e) + OLD[b][k] * e; };
const turn = ([x, y]) => [1470 - x, y + 250], onOld = (x, y, m = 0) => SPINE.some((p, i) => Math.hypot(x - turn(p)[0], y - turn(p)[1]) < val(i, 2) + m) || Math.abs(x - 985) < 130 + m && Math.abs(y - 690) < 98 + m;
const skin = k => { const L = [], Q = []; SPINE.forEach(([x, y], i) => { const [a, b] = SPINE[Math.max(0, i - 1)], [c, d] = SPINE[Math.min(SPINE.length - 1, i + 1)], l = Math.hypot(c - a, d - b) || 1, r = val(i, 2) * k, nx = -(d - b) / l, ny = (c - a) / l; L.push([x + nx * r, y + ny * r]); Q.unshift([x - nx * r, y - ny * r]); }); return [...L, ...Q]; };
function oldOne() {
	put('<g transform="translate(2325 375) scale(-1 1)">', '<g transform="translate(-9 12)" opacity="0.4"><path d="' + shape(skin(1.04)) + '" fill="#1a1219"/></g>');
	for (const [x, y, r, a] of [[452, 516, 30, 20], [604, 494, 27, -15], [440, 366, 26, -20], [596, 356, 24, 15]]) put(at(x, y, a, '<ellipse rx="' + r * 1.25 * S + '" ry="' + r * S + '" fill="#5c4259" stroke="#2a1c28" stroke-width="3"/>'), ...[-1, 0, 1].map(k => circ(x + 26 + k * 2, y + k * 11 + (y > 440 ? 8 : -8), 6, "#8a8076", INK)));
	for (const [k, c] of [[1, "#54405a"], [0.8, "#665070"], [0.58, "#78607f"], [0.36, "#8a7090"]]) put('<path d="' + shape(skin(k)) + '" fill="' + c + '" stroke="#2a1c28" stroke-width="' + (k === 1 ? 4 : 2) + '"/>');
	for (const s of [1, -1]) { const m = y => 440 + s * y; put('<path d="' + curve([[610, m(8)], [560, m(62)], [470, m(88)], [352, m(98)], [392, m(64)], [372, m(44)], [420, m(34)], [416, m(14)], [500, m(16)], [610, m(8)]]) + 'Z" fill="#453250" stroke="#2a1c28" stroke-width="4"/>', ...[[352, 98], [372, 44], [416, 14]].map(([x, y]) => '<path d="M' + X(606) + " " + Y(m(12)) + "Q" + X(490) + " " + Y(m(y * 0.9 + 10)) + " " + X(x) + " " + Y(m(y)) + '" stroke="#2a1c28" stroke-width="3" fill="none"/>')); }
	for (let i = 6; i < SPINE.length - 14; i += 3) put(rock(...SPINE[i], 2 + val(i, 2) * 0.09, "#9a8f86"));
	for (let i = 0; i < 40; i++) { const k = 30 + Math.floor(rnd() * 70), [x, y] = SPINE[k], r = val(k, 2) * 0.8; put(tree(x + (rnd() * 2 - 1) * r, y + (rnd() * 2 - 1) * r, 2.6 + rnd() * 2, ["#8a5f96", "#6b4878", "#5d8a55"])); }
	for (const s of [1, -1]) { const p = curve([[752, 314 + s * 26], [726, 314 + s * 44], [694, 314 + s * 52]]); put('<path d="' + p + '" stroke="#2a1c28" stroke-width="20" fill="none" stroke-linecap="round"/><path d="' + p + '" stroke="#b5a99a" stroke-width="13" fill="none" stroke-linecap="round"/><path d="M' + X(776) + " " + Y(316 + s * 15) + "q12 " + s * 10 + " 26 " + s * 2 + '" stroke="#1a1219" stroke-width="5" fill="none"/>', circ(838, 325 + s * 5, 2.4, "#1a1219")); }
	put(circ(520, 440, 22, "#57432f", INK), circ(520, 440, 15, "#3a2a1c")); for (let i = 0; i < 22; i++) { const a = i * 0.2856; put(at(520 + Math.cos(a) * 18, 440 + Math.sin(a) * 18, deg(a) + 70, R(13, 2, i % 2 ? "#8a5f34" : "#6b4526"))); } for (const [x, y] of [[514, 436], [526, 438], [519, 447]]) put(at(x, y, 20, '<ellipse rx="7" ry="9.5" fill="#e0a83e" ' + INK + "/>"));
	hidden(smooth([[300, 655], [262, 590], [285, 515], [355, 462], [445, 440], [500, 442]])); put("</g>");
}

// ============================================ The Dragonfields from above ============================================
{
	start(1.5, 1250, 950, 23);
	const ROAD = smooth([[610, -20], [592, 90], [500, 180], [372, 250], [318, 360], [350, 480], [452, 570], [490, 680], [452, 790], [430, 880], [430, 970]]), SPILL = [620, 300];
	const TRACKS = [smooth([[350, 480], [250, 500], [160, 470], [96, 400]]), smooth([[318, 360], [420, 330], [530, 312]]), smooth([[592, 90], [720, 120], [830, 100]]), smooth([[452, 790], [600, 815], [800, 835], [1000, 870], [1110, 918], [1170, 905]])];
	// Purple mana runs out of the Spill through cracks in the ground
	const V = [[[620, 300], [730, 220], [840, 195], [940, 120], [1100, 130], [1270, 60]], [[620, 300], [740, 330], [870, 400], [1000, 380], [1120, 440], [1270, 430]], [[620, 300], [645, 420], [600, 485], [626, 566], [690, 600], [738, 665], [722, 750], [690, 830], [716, 900], [700, 970]], [[620, 300], [600, 200], [680, 130], [670, -10]], [[870, 400], [930, 475], [1060, 500]], [[1000, 380], [1060, 300], [1150, 270]], [[840, 195], [900, 260], [880, 310]], [[736, 690], [650, 680], [600, 720], [530, 715]], [[722, 750], [810, 790], [930, 812], [1030, 800], [1110, 850], [1230, 860]], [[810, 790], [850, 850], [820, 900], [830, 970]], [[690, 830], [620, 840], [570, 880]]].map(smooth);
	const GREEN = [[200, 690, 78], [250, 120, 60], [590, 800, 34], [515, 440, 22], [980, 50, 32], [1180, 200, 40], [800, 470, 26]], STREAM = smooth([[-20, 600], [80, 620], [150, 690], [240, 720], [320, 810], [350, 970]]);
	ROADS = [[ROAD, 4.5], ...TRACKS.map(p => [p, 3])]; KEEP = (x, y) => !onOld(x, y, 8) && x > 24 && x < 1226 && y > 24 && y < 926 && near(STREAM, x, y) > 14 && V.every(p => near(p, x, y) > 10) && GREEN.every(([a, b, r]) => Math.hypot(x - a, y - b) > r);
	ground("#7d5c86", ["#8a6894", "#6d4f76", "#936f9c", "#76567f"]);
	for (let i = 0; i < 60; i++) { const a = rnd() * 6.283, d = rnd() * 300; put(blob(SPILL[0] + Math.cos(a) * d, SPILL[1] + Math.sin(a) * d * 0.9, 30 + rnd() * 40, "#a050c4", 0.25, 'opacity="0.13"')); }
	for (let i = 0; i < 2900; i++) { const x = rnd() * WM, y = rnd() * HM; put(`<path d="M${X(x)} ${Y(y)}l${(rnd() * 5 - 1).toFixed(1)} ${(-6 - rnd() * 6).toFixed(1)}" stroke="${["#c79fd2", "#573c60", "#a983b4"][i % 3]}" stroke-width="2" opacity="0.6"/>`); }
	// Nature that still holds on: green islands, with a frayed edge
	for (const [x, y, r] of GREEN) { for (let i = 0; i < r * 0.5; i++) { const a = rnd() * 6.283, d = r * (0.9 + rnd() * 0.55); put(blob(x + Math.cos(a) * d, y + Math.sin(a) * d, 3 + rnd() * 6, "#7f9a5c", 0.3, 'opacity="0.75"')); } put(blob(x, y, r * 1.06, "#8a9a66", 0.14), blob(x, y, r * 0.88, "#74a552", 0.14), blob(x, y, r * 0.5, "#82b85c", 0.2)); }
	put(wide(STREAM, 13, "#4a6a4a"), wide(STREAM, 9, "#5fa8cc"));
	for (let i = 0; i < 26; i++) { const t = Math.floor(rnd() * STREAM.length), [x, y] = STREAM[t]; put(blob(x + (rnd() - 0.5) * 26, y + (rnd() - 0.5) * 26, 5, "#74a552", 0.3, 'opacity="0.85"')); } put(wide(STREAM, 7, "#5fa8cc"));
	for (const [p, i] of V.map((p, i) => [p, i])) { const k = i < 4 ? 1 : 0.65; put(wide(p, 16 * k, "#4a1f60", 'opacity="0.55"'), wide(p, 9 * k, "#2f1140"), wide(p, 6 * k, "#b04be0"), wide(p, 2.4 * k, "#f0c4ff")); }
	row(TRACKS, 5, "#4a3542", "#b39aa0"); row([ROAD], 8, "#4a3542", "#c2aaa8");
	// The Breath: it burns everything before its nose, road and all
	{ const c = [[620, 576], [540, 530], [380, 486], [350, 590], [390, 690], [540, 622], [620, 576]]; put(`<path d="${curve(c)}Z" fill="#1f181c" opacity="0.72"/><path d="${curve([[618, 576], [530, 548], [392, 520], [372, 590], [398, 656], [530, 604], [618, 576]])}Z" fill="#8a2f16" opacity="0.6"/>`); for (let i = 0; i < 60; i++) { const t = rnd(); put(circ(608 - t * 220, 576 + (rnd() - 0.5) * (12 + t * 130), 1 + rnd() * 2.4, ["#ff8c2a", "#ffd76a", "#e0461f"][i % 3], 'opacity="0.85"')); } row([ROAD.filter(([x, y]) => y > 455 && y < 720)], 8, "#3a2a30", "#8f7a78"); }
	// Where a track crosses a crack: planks
	put(at(694, 825, 6, R(16, 8, "#8a5f34") + R(16, 2, "#6b4526")), at(840, 842, 8, R(16, 8, "#8a5f34") + R(16, 2, "#6b4526")), at(675, 112, 12, R(16, 8, "#8a5f34") + R(16, 2, "#6b4526")));
	// The Spill: the wizards' circle, blown apart
	put(blob(...SPILL, 92, "#3a1a4a", 0.1), blob(...SPILL, 76, "#6a2a8c", 0.1), blob(...SPILL, 58, "#b04be0", 0.1), blob(...SPILL, 36, "#e6a8ff", 0.14), blob(SPILL[0] - 6, SPILL[1] - 4, 16, "#fff0ff", 0.2));
	for (let i = 0; i < 14; i++) { const a = i * 0.4488, r = 84 + (i * 7 % 5) * 4; if (i === 3 || i === 9) continue; put(at(SPILL[0] + Math.cos(a) * r, SPILL[1] + Math.sin(a) * r, deg(a) + (i * 37 % 30), R(i % 3 ? 12 : 22, 10, "#8d88a0") + R(5, 3, "#7fe0ff", ""))); }
	put(circ(...SPILL, 104, "none", 'stroke="#e9c8ff" stroke-width="3" stroke-dasharray="34 22" opacity="0.7"'));
	// Purple mana growing as crystals: the dragons' food
	const FEED = [[905, 66, 9], [1080, 210, 9], [760, 270, 8], [960, 310, 9], [1180, 350, 8], [1170, 510, 8], [900, 540, 7], [720, 400, 8], [770, 150, 6], [484, 248, 6], [420, 140, 6], [110, 250, 6], [560, 750, 7], [768, 880, 8], [1060, 830, 7], [240, 850, 6], [1200, 120, 7], [330, 560, 5]];
	for (const [x, y, n] of FEED) { put(blob(x, y, 22, "#a050c4", 0.2, 'opacity="0.35"')); for (let i = 0; i < n; i++) { const a = i / n * 6.283, d = 6 + rnd() * 14; put(GEM(x + Math.cos(a) * d, y + Math.sin(a) * d, 0.8 + rnd() * 0.8, rnd() * 30 - 15)); } }
	// Dragonkin: they live with the dragons and herd them
	const huts = () => { const a = 10 + rnd() * 4; return [a, a * 0.9]; }; houses(1, 0.45, 0.98, 0.045, huts, ["#6b3a2e", "#7d4632", "#5a3230"], 0.95); check("dragonfields");
	for (const b of B) put(circ(b.x + 1.5, b.y + 2, b.w / 2, "#1a1219", 'opacity="0.4"'), circ(b.x, b.y, b.w / 2, b.col, INK), at(b.x, b.y, b.r, [0, 60, 120].map(a => `<path transform="rotate(${a})" d="M${-b.w * 0.6 * S} 0H${b.w * 0.6 * S}" stroke="#e8dcc4" stroke-width="2.6" stroke-linecap="round"/>`).join("")));
	put(circ(72, 376, 12, "#4a2f30", INK), circ(72, 376, 6, "#b04be0"), circ(72, 376, 3, "#f0c4ff")); { const p = [[60, 520], [150, 510], [176, 570], [110, 590], [50, 575], [60, 520]]; put(`<path d="${shape(p)}" fill="none" stroke="#4a2f20" stroke-width="7"/><path d="${shape(p)}" fill="none" stroke="#e8dcc4" stroke-width="3" stroke-dasharray="3 11"/>`); for (const [x, y, r] of [[90, 545, 20], [132, 558, 200], [140, 530, 80]]) put(DRAGON(x, y, 0.7, r, "#8f5a3a", "#6b3f2a")); }
	// Camps
	for (const [x, y, r, c] of [[640, 52, 20, "#5f4a9a"], [664, 76, -30, "#4f7fb5"], [636, 88, 60, "#5f4a9a"], [552, 48, -10, "#4f7fb5"]]) put(at(x, y, r, R(17, 13, c) + `<path d="M${-8.5 * S} 0H${8.5 * S}" stroke="#2b2116" stroke-width="3"/>`)); put(circ(652, 94, 4, "#57432f"), circ(652, 94, 2.4, "#ff8c2a"), sign(572, 112), rect(536, 84, 10, 5, 80, "#b3262e"), rect(838, 94, 17, 13, 10, "#5f4a9a"), rect(846, 112, 9, 6, 0, "#e9d6a4"), circ(858, 98, 4, "#8d88a0", INK));
	// Trees: green, half taken, dead
	const POOL = [[900, 893, 17], [940, 905, 12], [868, 908, 10]]; for (const [x, y, r] of POOL) put(blob(x, y, r + 4, "#c9b49a", 0.08, INK), blob(x, y, r, "#58b8b4", 0.08), circ(x - r * 0.2, y - r * 0.3, r * 0.4, "#e8fbf8", 'opacity="0.55"'));
	const free = (x, y, r) => ROADS.every(([l, h]) => near(l, x, y) > h + r) && V.every(p => near(p, x, y) > 8 + r) && !B.some(b => within(b, x, y, r + 2)) && Math.hypot(x - SPILL[0], y - SPILL[1]) > 118 && near(STREAM, x, y) > 6 + r && !(y < 125 && x > 520 && x < 690) && !(x > 815 && x < 880 && y > 80 && y < 125) && !onOld(x, y, r + 2) && !(x > 375 && x < 625 && y > 490 && y < 680) && POOL.every(([a, b, q]) => Math.hypot(x - a, y - b) > q + r + 5) && !(x < 190 && y > 500 && y < 600) && !FEED.some(([a, b]) => Math.hypot(x - a, y - b) < 24);
	const T = []; for (const [x, y, r] of GREEN) for (let i = 0; i < r * 0.42; i++) { const a = rnd() * 6.283, d = Math.sqrt(rnd()) * r * 0.95, q = [x + Math.cos(a) * d, y + Math.sin(a) * d]; if (free(...q, 5) && !(r > 70 && Math.hypot(q[0] - 206, q[1] - 668) < 34)) T.push([...q, 4 + rnd() * 3, 0]); }
	for (let i = 0; i < 90; i++) { const x = 320 + rnd() * 250, y = 896 + rnd() * 50; if (free(x, y, 5)) T.push([x, y, 6 + rnd() * 4, 0]); }
	for (let i = 0, n = 0; i < 4000 && n < 170; i++) { const x = 20 + rnd() * 1210, y = 20 + rnd() * 910; if (free(x, y, 5) && GREEN.every(([a, b, r]) => Math.hypot(x - a, y - b) > r)) { n++; const d = Math.min(...GREEN.map(([a, b, r]) => Math.hypot(x - a, y - b) - r), Math.abs(y - 920)); T.push([x, y, 4 + rnd() * 3, d < 70 ? 1 : 2]); } }
	for (const [x, y, r, k] of T.sort((a, b) => a[1] - b[1])) if (k === 2) put(`<path d="M${X(x)} ${Y(y)}v-19m0 7l-8 -9m8 5l8 -8" stroke="#2c1c30" stroke-width="4" fill="none" stroke-linecap="round"/>`, rnd() < 0.5 ? circ(x - 5, y - 12, 1.6, "#74a552") : ""); else put(tree(x, y, r, ["#4f7a4c", "#5d8a55", "#436b42"]), k ? `<path d="M${X(x)} ${Y(y - r)}A${r * S} ${r * S} 0 0 1 ${X(x)} ${Y(y + r)}Z" fill="#9a5fb0"/>` : "");
	// The Last Oak
	put(circ(209, 672, 30, "#1c2a18", 'opacity="0.35"'), circ(206, 668, 29, "#3f7f42", INK), circ(198, 660, 19, "#55994f"), circ(214, 676, 12, "#4a8c49"), circ(194, 655, 8, "#7fbf62")); for (let i = 0; i < 26; i++) put(circ(150 + rnd() * 110, 640 + rnd() * 90, 1.3, ["#ffd76a", "#fff", "#ff8fa8"][i % 3]));
	oldOne(); for (const [x, y, r] of [[606, 556, 7], [594, 538, 10], [578, 516, 13]]) put(circ(x, y, r, "#e8dfe4", 'opacity="0.55"'));
	// Dragons: grazing in herds, and the Glutton on top of the Spill
	const PUR = [["#8a3fb0", "#6a2a8c"], ["#a85a3f", "#7d3f2c"], ["#5a7a5c", "#3f5a44"], ["#b04be0", "#7f35a8"]];
	[[878, 88, 1.1, -30], [936, 84, 0.8, 200], [902, 38, 0.9, 80], [1056, 226, 1, -20], [1104, 222, 0.8, 200], [738, 258, 0.8, 40], [986, 326, 1.2, 200], [940, 290, 0.9, 50], [1156, 336, 1, 40], [1192, 530, 1.1, 220], [1146, 520, 0.8, -20], [876, 536, 0.9, 10], [700, 418, 0.8, -40], [744, 408, 0.8, 190], [460, 266, 0.8, -30], [396, 124, 0.7, 30], [92, 236, 0.7, 30], [536, 764, 0.9, -30], [738, 902, 1, -30], [784, 880, 0.8, 160], [1040, 846, 0.9, -40], [218, 862, 0.7, -30], [1178, 104, 0.9, 40]].forEach(([x, y, k, r], i) => put(DRAGON(x, y, k, r, ...PUR[i % 4])));
	put(`<g opacity="0.35" transform="translate(12 16)">${DRAGON(634, 312, 4.4, 205, "#000", "#000")}</g>`, DRAGON(634, 312, 4.4, 205, "#9a3fc4", "#6a2a8c"), at(634, 312, 205, `<ellipse rx="${34 * S}" ry="${21 * S}" fill="#b667da" stroke="#1c121a" stroke-width="3"/><ellipse rx="${20 * S}" ry="${10 * S}" fill="#d99af0"/>`));
	rim(300, 15, ["#6b5f72", "#5d5064", "#7a6d80"], (x, y) => ROADS.every(([l]) => near(l, x, y) > 14) && !(y > 890 && x > 300 && x < 580) && near(STREAM, x, y) > 12, [6, 6]);
	const F = [[90, 290, 5, "easy"], [400, 170, 6, "easy"], [290, 560, 6, "easy"], [270, 890, 6, "easy"], [290, 250, 6, "easy"], [580, 720, 8, "medium"], [516, 222, 6, "medium"], [940, 158, 10, "medium"], [1090, 170, 10, "medium"], [1000, 290, 10, "medium"], [1200, 310, 8, "medium"], [780, 410, 8, "medium"], [940, 560, 8, "medium"], [768, 925, 8, "medium"], [1060, 800, 6, "medium"], [1200, 480, 8, "hard"], [140, 420, 10, "hard"], [190, 540, 8, "hard"], [510, 350, 6, "hard"], [720, 340, 6, "hard"], [1096, 720, 5, "hard"], [860, 690, 5, "hard"]]; F.forEach(f => count(...f)); console.log("enemies", F.reduce((a, f) => a + f[2], 0));
	put(`<path transform="translate(${X(620)} ${(+Y(245)).toFixed(1)}) scale(1.4)" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/>`);
	frame();
	label(620, 408, "The Spill", "the Glutton lives on top of it", 34); label(452, 72, "The Sorry Camp", "wizards; beds, a shop", 23); label(206, 722, "The Last Oak", "safe", 24); label(130, 345, "Dragonkin camp", "they herd the dragons", 21, "start"); label(112, 616, "dragon pen", "", 18); label(250, 112, "Old Meadow", "", 19); label(800, 78, "a wizard who measures", "", 17); label(500, 936, "Green Edge", "", 19, "start");
	label(960, 650, "The Old One", "a sleeping dragon, 700 metres long", 34); label(950, 724, "the Roost", "a mother dragon", 19); label(470, 520, "The Breath", "wait, then run", 22); label(905, 866, "hot springs", "", 18); label(1130, 938, "up its tail", "", 18, "end");
	way(626, 22, "&#8593; Wizard Town (gate)", "start"); way(412, 942, "&#8595; the Elves (gate)", "end");
	panel("The Dragonfields", [[dash("#4a3542", 22) + dash("#c2aaa8", 17), "Road"], ['<rect x="4" y="-15" width="48" height="30" rx="6" fill="#7d5c86"/><path d="M12 10l3 -14m8 14l2 -16m9 16l4 -13" stroke="#c79fd2" stroke-width="3"/>', "Open field: drive anywhere"], [dash("#2f1140", 20) + dash("#b04be0", 13) + dash("#f0c4ff", 5), "Purple mana, in cracks"], ["<path d='M0 0H56' stroke='#e8d3a0' stroke-width='5' stroke-dasharray='9 8'/>", "Path up the Old One, on foot"], ['<rect x="4" y="-15" width="48" height="30" rx="6" fill="#1f181c"/><circle cx="20" r="4" fill="#ff8c2a"/><circle cx="36" cy="4" r="3" fill="#ffd76a"/>', "Burnt by the Breath"], ['<g transform="translate(28 6) scale(1.9)"><path d="M-1.6 3.4L-1.4 -7L0.6 -9L2 -6L2 3.4Z" fill="#d98bff" stroke="#3a1250"/><path d="M-5 3L-6 -2L-4 -4L-2 3ZM3 3L4 -3L6 -4L6 3Z" fill="#b04be0" stroke="#3a1250"/></g>', "Mana crystals: dragon food"], ['<circle cx="28" r="17" fill="#74a552"/><circle cx="28" r="9" fill="#4f7a4c"/>', "Nature that still holds on"], ['<circle cx="28" r="13" fill="#5d8a55"/><path d="M28 -13A13 13 0 0 1 28 13Z" fill="#9a5fb0"/>', "Tree, half taken"], ['<path transform="translate(26 14)" d="M0 0v-22m0 8l-9 -10m9 6l9 -9" stroke="#2c1c30" stroke-width="4" fill="none"/>', "Dead tree"]], "Who's there (how many)", [["easy", "Easy: small drakes"], ["medium", "Medium: grazing dragons"], ["hard", "Hard: Dragonkin, big dragons"]], "dragonfields_map.svg");
	console.log("map", W, H);
}

// ============================================ Standing in the south, looking north ============================================
{
	const w = 2300, h = 1010, s = [], f = n => (+n).toFixed(1), IN = 'stroke="#1c121a" stroke-width="4" stroke-linejoin="round"'; let sd = 5; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647, HZ = 560;
	s.push(`<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5a6fa8"/><stop offset="0.65" stop-color="#c9a6cf"/><stop offset="1" stop-color="#f2cfc0"/></linearGradient><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a583ae"/><stop offset="1" stop-color="#5f4468"/></linearGradient><linearGradient id="b" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#d98bff" stop-opacity="0.8"/><stop offset="1" stop-color="#d98bff" stop-opacity="0"/></linearGradient><clipPath id="c"><rect x="50" y="110" width="2200" height="850" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><text x="52" y="78" font-size="46" font-weight="800">Standing in the Dragonfields</text><g clip-path="url(#c)"><rect width="${w}" height="${HZ + 10}" fill="url(#s)"/>`);
	for (const [x, y, k] of [[500, 210, 1], [1300, 170, 1.3], [2050, 260, 0.9]]) s.push(`<g fill="#fff" opacity="0.55"><ellipse cx="${x}" cy="${y}" rx="${150 * k}" ry="${22 * k}"/><circle cx="${x}" cy="${y - 18 * k}" r="${34 * k}"/><circle cx="${x + 50 * k}" cy="${y - 10 * k}" r="${26 * k}"/></g>`);
	// The Tower of Bazel, the hills
	s.push(`<g transform="translate(-1075 0)"><path d="M1760 ${HZ}L1800 60H1870L1910 ${HZ}Z" fill="#8f86b4" opacity="0.8"/><path d="M1786 250H1884M1778 360H1892M1768 470H1902" stroke="#6f6894" stroke-width="5"/></g>`); for (let i = 0; i < 40; i++) s.push(`<rect x="${f(725 + rr() * 68)}" y="${f(120 + rr() * 410)}" width="4" height="7" fill="#ffe9a6"/>`);
	let q = `M0 ${h}`; for (let i = 0; i <= 46; i++) q += `L${i * 50} ${f(HZ - 16 - 15 * Math.sin(i * 0.8) * Math.sin(i * 0.31))}`; s.push(`<path d="${q}V${h}Z" fill="#8a7aa0"/><rect y="${HZ}" width="${w}" height="${h}" fill="url(#g)"/>`);
	// Cracks of purple mana, wider when nearer
	const crack = p => { const L = [], Q = []; p.forEach(([x, y], i) => { const r = 2 + (y - HZ) * 0.075 + (i % 2) * 2; L.push(f(x - r * 1.8) + " " + y); Q.unshift(f(x + r * 1.8) + " " + y); }); s.push(`<path d="M${[...L, ...Q].join("L")}Z" fill="#c66bf0" stroke="#2f1140" stroke-width="5" stroke-linejoin="round"/>`); };
	crack([[990, 592], [930, 625], [990, 665], [880, 725], [940, 795], [800, 875], [830, 970]]); crack([[1040, 592], [1130, 620], [1105, 652], [1290, 690], [1450, 740], [1420, 820], [1620, 970]]); crack([[1425, 815], [1330, 865], [1350, 905], [1260, 970]]);
	for (let i = 0; i < 1300; i++) { const y = HZ + 6 + Math.pow(rr(), 1.3) * 420, k = (y - HZ) / 420; s.push(`<path d="M${f(rr() * w)} ${f(y)}l${f((rr() - 0.3) * 12 * k)} ${f(-4 - 30 * k)}" stroke="${["#c9a0d4", "#4f3858", "#9a74a6"][i % 3]}" stroke-width="${f(1 + 3 * k)}" opacity="0.8"/>`); }
	// Green islands
	const isle = (x, y, r) => { s.push(`<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${f(r * 0.2)}" fill="#8a9a66"/><ellipse cx="${x}" cy="${y}" rx="${f(r * 0.88)}" ry="${f(r * 0.15)}" fill="#74a552"/>`); for (let i = 0; i < r * 0.5; i++) { const a = rr() * 6.283, d = Math.sqrt(rr()); s.push(`<path d="M${f(x + Math.cos(a) * d * r)} ${f(y + Math.sin(a) * d * r * 0.17)}v${f(-r * 0.06)}" stroke="${["#5d8a45", "#8ec266"][i % 2]}" stroke-width="3"/>`); } };
	const oak = (x, y, k) => s.push(`<path d="M${x - 26 * k} ${y}Q${x - 12 * k} ${y - 60 * k} ${x - 20 * k} ${y - 130 * k}H${x + 22 * k}Q${x + 12 * k} ${y - 60 * k} ${x + 30 * k} ${y}Z" fill="#6b4a34" ${IN}/>`, ...[[0, -230, 92, "#3f7f42"], [-92, -180, 66, "#4a8c49"], [94, -176, 70, "#3f7f42"], [-40, -270, 60, "#55994f"], [50, -260, 62, "#4a8c49"], [-70, -220, 30, "#7fbf62"]].map(([a, b, r, c]) => `<circle cx="${f(x + a * k)}" cy="${f(y + b * k)}" r="${f(r * k)}" fill="${c}"/>`));
	isle(590, 610, 70); for (const [a, r] of [[566, 12], [590, 16], [618, 13]]) s.push(`<path d="M${a} 610v-22" stroke="#5a3f2c" stroke-width="5"/><circle cx="${a}" cy="${586 - r * 0.5}" r="${r}" fill="#55994f"/>`);
	isle(360, 800, 290); oak(340, 800, 1.35); for (let i = 0; i < 40; i++) { const a = rr() * 6.283, d = Math.sqrt(rr()); s.push(`<circle cx="${f(360 + Math.cos(a) * d * 240)}" cy="${f(800 + Math.sin(a) * d * 40)}" r="5" fill="${["#ffd76a", "#fff", "#ff8fa8"][i % 3]}"/>`); }
	// A dragon from the side, its head in the food; nose to the right
	const drag = (x, y, k, c, c2, flip = 1) => s.push(`<g transform="translate(${x} ${y}) scale(${k * flip} ${k})" stroke="#1c121a" stroke-width="${f(4 / k)}" stroke-linejoin="round"><path d="M-60 -46Q-120 -40 -150 -4L-158 -12L-166 4L-146 8Q-110 -14 -56 -18Z" fill="${c}"/><path d="M-36 -10L-40 2H-18L-16 -12ZM28 -10L30 2H50L46 -14Z" fill="${c2}"/><path d="M-70 -30Q-60 -78 0 -78Q50 -78 62 -46Q84 -50 96 -26L120 -20Q130 -12 126 -4L98 -2Q78 -2 64 -18Q40 2 0 0Q-60 0 -70 -30Z" fill="${c}"/><path d="M-50 -14Q0 8 48 -14Q0 -6 -50 -14Z" fill="${c2}"/><path d="M10 -70Q-10 -140 -86 -146L-66 -122L-92 -112L-60 -96L-70 -82L-30 -66Z" fill="${c2}"/><path d="M92 -30L80 -50L100 -32Z" fill="#e8dcc4"/><circle cx="106" cy="-16" r="3" fill="#1c121a"/></g>`);
	const gems = (x, y, k) => s.push(`<g transform="translate(${x} ${y}) scale(${k})" stroke="#3a1250" stroke-width="3" stroke-linejoin="round"><path d="M-40 6L-52 -30L-36 -48L-18 6Z" fill="#b04be0"/><path d="M-18 8L-14 -66L2 -86L18 -62L18 8Z" fill="#d98bff"/><path d="M18 6L28 -34L46 -44L50 6Z" fill="#9a35cc"/><path d="M-4 -2V-60" stroke="#fff" opacity="0.7"/></g>`);
	s.push('<g transform="translate(-170 0)">');
	s.push(`<path d="M1030 590L1090 130H1250L1310 590Z" fill="url(#b)"/><ellipse cx="1170" cy="592" rx="170" ry="20" fill="#e6a8ff" stroke="#2f1140" stroke-width="5"/>`); for (const [a, b] of [[1010, 60], [1046, 36], [1300, 70], [1336, 30]]) s.push(`<path d="M${a} 600V${600 - b}L${a + 24} ${592 - b}V600Z" fill="#8d88a0" ${IN}/>`);
	s.push(`<ellipse cx="1166" cy="528" rx="104" ry="66" fill="#b667da" ${IN}/>`); drag(1160, 592, 1.05, "#9a3fc4", "#6a2a8c", -1); s.push(`<ellipse cx="1172" cy="546" rx="74" ry="42" fill="#b667da" ${IN}/><ellipse cx="1172" cy="556" rx="48" ry="24" fill="#d99af0"/><path transform="translate(1044 548) scale(0.9)" d="M-19 9L-22 -10L-9 -1L0 -16L9 -1L22 -10L19 9Z" fill="#ffd23f" stroke="#2b2116" stroke-width="3"/></g>`);
	// The Old One: a hill with a head
	{ const k = 1.75, x = a => (a - 250) * k, y = m => 640 - m * k, wing = (c, d) => '<path d="M' + [x(610), y(70 + d)] + "Q" + [x(560), y(150 + d), x(470), y(128 + d)] + "Q" + [x(400), y(112 + d), x(340), y(34)] + "Q" + [x(392), y(56), x(420), y(42)] + "Q" + [x(450), y(62), x(480), y(48)] + "Q" + [x(530), y(72), x(610), y(70 + d)] + 'Z" fill="' + c + '" ' + IN + "/>";
		s.push('<g transform="translate(2260 0) scale(-1 1)">', '<ellipse cx="' + x(560) + '" cy="645" rx="560" ry="16" fill="#4f3858" opacity="0.7"/>', wing("#3a2a44", 12)); let d = "M" + f(x(300)) + " " + f(y(-4)); SPINE.forEach(([a], i) => { if (i > 21) d += "L" + f(x(a)) + " " + f(y(val(i, 3))); }); s.push('<path d="' + d + "L" + f(x(850)) + " " + f(y(4)) + "L" + f(x(800)) + " " + f(y(-4)) + 'Z" fill="#6e5675" ' + IN + "/>");
		const T = "M" + SPINE.slice(0, 40).map(([a], i) => f(x(a)) + " " + f(y(val(i, 3) * 0.5))).join("L"); s.push('<path d="' + T + '" stroke="#1c121a" stroke-width="38" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="' + T + '" stroke="#7a6080" stroke-width="30" fill="none" stroke-linecap="round" stroke-linejoin="round"/>', wing("#4a3656", 0), ...[[340, 34], [420, 42], [480, 48]].map(([a, m]) => '<path d="M' + [x(604), y(72)] + "Q" + [x(500), y(130), x(a), y(m)] + '" stroke="#1c121a" stroke-width="3" fill="none"/>'));
		for (const [a, r] of [[440, 30], [605, 27]]) s.push('<ellipse cx="' + x(a) + '" cy="' + y(14) + '" rx="' + r * 1.5 * k + '" ry="' + r * 0.9 * k + '" fill="#5c4663" ' + IN + "/>", ...[0, 1, 2].map(i => '<path d="M' + x(a + 34 + i * 8) + " " + y(4) + 'q20 4 24 16h-26Z" fill="#b5a99a" ' + IN + "/>"));
		for (let i = 34; i < SPINE.length - 22; i += 4) { const a = SPINE[i][0], m = val(i, 3); if (a > 478 && a < 566) continue; s.push('<path d="M' + f(x(a) - 9) + " " + f(y(m - 2)) + "L" + f(x(a) - 5) + " " + f(y(m + 7 + m * 0.09)) + "L" + f(x(a) + 10) + " " + f(y(m - 2)) + 'Z" fill="#9a8f86" ' + IN + "/>"); }
		for (let i = 0; i < 26; i++) { const a = 440 + rr() * 200, m = 18 + rr() * 38; s.push('<path d="M' + f(x(a)) + " " + f(y(m)) + 'v-12" stroke="#2a1c20" stroke-width="3"/><circle cx="' + f(x(a)) + '" cy="' + f(y(m) - 16) + '" r="' + f(6 + rr() * 4) + '" fill="' + ["#9a5fb0", "#5d8a55", "#6b4878"][i % 3] + '"/>'); }
		s.push('<path d="M' + [x(768), y(48)] + "Q" + [x(730), y(86), x(694), y(78)] + "Q" + [x(722), y(66), x(748), y(40)] + 'Z" fill="#b5a99a" ' + IN + '/><path d="M' + [x(776), y(32)] + 'q14 11 30 0" stroke="#1c121a" stroke-width="6" fill="none"/><path d="M' + [x(850), y(8)] + "Q" + [x(820), y(14), x(790), y(8)] + '" stroke="#1c121a" stroke-width="4" fill="none"/><circle cx="' + x(838) + '" cy="' + y(17) + '" r="4" fill="#1c121a"/>');
		s.push('<path d="M' + [x(486), y(96)] + "Q" + [x(520), y(84), x(556), y(96)] + "L" + [x(548), y(106)] + "Q" + [x(520), y(98), x(494), y(106)] + 'Z" fill="#8a5f34" ' + IN + '/><g transform="translate(' + [x(520), y(105)] + ') scale(0.8)"><path d="M-64 8Q-40 -26 -8 -20Q4 -52 22 -54Q46 -56 52 -40L30 -36Q26 -4 8 10Z" fill="#a85a3f" ' + IN + '/><path d="M-14 -18L-54 -78L-30 -62L-16 -86L4 -58L12 -34Z" fill="#7d3f2c" ' + IN + "/></g></g>"); for (const [a, m, r] of [[1196, 596, 11], [1182, 566, 17], [1166, 526, 25]]) s.push('<circle cx="' + a + '" cy="' + m + '" r="' + r + '" fill="#f4e4e8" opacity="0.6"/>'); }
	gems(770, 640, 0.4); drag(708, 646, 0.4, "#a85a3f", "#7d3f2c"); drag(826, 650, 0.36, "#8a3fb0", "#6a2a8c", -1); gems(1480, 735, 0.75); drag(1370, 745, 0.75, "#5a7a5c", "#3f5a44"); drag(1590, 748, 0.7, "#a85a3f", "#7d3f2c", -1); gems(2010, 850, 1.3); drag(1800, 874, 1.35, "#8a3fb0", "#6a2a8c"); gems(700, 900, 0.9); gems(1180, 790, 0.6); gems(560, 690, 0.4);
	// Trees that lose: half green, half purple; dead ones
	for (const [x, y, k] of [[680, 800, 1], [1290, 760, 0.6], [1060, 700, 0.45]]) s.push(`<path d="M${x} ${y}v${-90 * k}" stroke="#4a3430" stroke-width="${18 * k}"/><circle cx="${x}" cy="${y - 130 * k}" r="${62 * k}" fill="#5d8a55" ${IN}/><path d="M${x} ${y - 192 * k}A${62 * k} ${62 * k} 0 0 1 ${x} ${y - 68 * k}Z" fill="#9a5fb0"/>`); for (const [x, y, k] of [[2150, 720, 1], [1080, 760, 0.6], [1180, 910, 1.2]]) s.push(`<path d="M${x} ${y}v${-120 * k}m0 ${40 * k}l${-40 * k} ${-50 * k}m${40 * k} ${25 * k}l${40 * k} ${-44 * k}" stroke="#2c1c30" stroke-width="${14 * k}" fill="none" stroke-linecap="round"/><ellipse cx="${x - 34 * k}" cy="${y - 124 * k}" rx="${8 * k}" ry="${5 * k}" fill="#74a552"/>`);
	for (const [x, y, z] of [[640, 260, 1.2], [1480, 250, 0.8], [2080, 300, 0.7], [1220, 330, 0.5]]) s.push(`<path transform="translate(${x} ${y}) scale(${z})" d="M-60 4Q-34 -2 -20 0Q-40 -34 -70 -36Q-30 -52 2 -8L26 -12L44 -4L24 4Q8 10 -10 8Q-34 6 -60 4Z" fill="#4a2a58"/>`);
	const tt = (a, b, t, z = 24, e = "middle") => s.push(`<text x="${a}" y="${b}" font-size="${z}" font-weight="700" text-anchor="${e}" ${HALO}>${t}</text>`);
	s.push("</g>", `<rect x="50" y="110" width="2200" height="850" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`); tt(360, 880, "The Last Oak", 30); tt(1000, 432, "The Glutton, on the Spill", 28); tt(1830, 345, "The Old One", 34); tt(815, 170, "the Tower of Bazel", 22, "start"); tt(1800, 930, "dragons eating purple mana", 24); tt(680, 850, "half taken", 19);
	fs.writeFileSync(path.join(__dirname, "../docs/dragonfields_view.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
