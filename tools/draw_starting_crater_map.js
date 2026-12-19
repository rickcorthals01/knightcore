// Draws docs/starting_crater_map.svg (330 x 320 m, north is up; GDD 48.23).
// x and y are the world x + 45 and z - 145.   node tools/draw_starting_crater_map.js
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
	put(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);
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


const DARK = 'stroke="#2b2f38" stroke-width="2"';
// ============================================ The Starting Crater ============================================
{
	start(3, 330, 320, 47);
	const cx = 190, cy = 198, ROAD = smooth([[45, -10], [45, 24], [58, 58], [88, 82], [116, 108], [139, 132]]), DOWN = smooth([[139, 132], [134, 168], [150, 206], [182, 222], [212, 208], [214, 182], [196, 178]]);
	ROADS = [[ROAD, 4], [DOWN, 2]];
	const pt = (a, r) => [cx + Math.cos(a) * r, cy + Math.sin(a) * r], d = (x, y) => Math.hypot(x - cx, y - cy);
	ground("#8fb765", ["#9cc472", "#82a95a", "#a8cc7e"]);
	// The burnt ring and the crater, 130 m across and 14 m deep
	for (const [r, c, e] of [[118, "#8a9658", 0.6], [100, "#7d7a4e", 0.8], [84, "#6b5f45", 1]]) put(blob(cx, cy, r, c, 0.08, `opacity="${e}"`));
	for (let i = 0; i < 34; i++) { const a = i / 34 * 6.283 + rnd() * 0.12, r0 = 70, r1 = 92 + rnd() * 46, [x0, y0] = pt(a, r0), [x1, y1] = pt(a + 0.02, r1); put(`<path d="M${X(x0 - Math.sin(a) * 3)} ${Y(y0 + Math.cos(a) * 3)}L${X(x1)} ${Y(y1)}L${X(x0 + Math.sin(a) * 3)} ${Y(y0 - Math.cos(a) * 3)}Z" fill="#5a4c38" opacity="0.6"/>`); }
	for (const [r, c] of [[70, "#a58c66"], [61, "#7d6548"], [48, "#69533b"], [34, "#58452f"], [20, "#463624"]]) put(blob(cx, cy, r, c, 0.04, 'stroke="#33271a" stroke-width="2.5"'));
	for (let i = 0; i < 26; i++) { const a = rnd() * 6.283, r = 24 + rnd() * 34; put(wide([pt(a, r), pt(a + 0.05, r + 8 + rnd() * 5)], 0.7, "#33271a", 'opacity="0.6"')); }
	for (let i = 0; i < 60; i++) { const a = rnd() * 6.283, [x, y] = pt(a, 64 + rnd() * 9); if (near(ROAD, x, y) > 9 && near(DOWN, x, y) > 6) put(rock(x, y, 2 + rnd() * 3.4, ["#7d6548", "#8d7a5e", "#6b5a44"][i % 3])); }
	row([ROAD], 8, "#6b4a2a", "#c79a62"); row([DOWN], 4, "#33271a", "#a5835a");
	// Where you landed: a hole in your shape
	put(circ(cx, cy, 12, "#ff9a3c", 'opacity="0.25"'), circ(cx, cy, 8, "#ffc15a", 'opacity="0.3"'), at(cx, cy, 14, `<g fill="#17100a" stroke="#ff9a3c" stroke-width="2.5" stroke-linejoin="round"><path d="M-5 -8L-25 -17L-28 -10L-8 0L-8 11L-17 31L-9 34L0 15L9 34L17 31L8 11L8 0L28 -10L25 -17L5 -8Z"/><circle cy="-17" r="8"/></g>`));
	// Trees knocked over, all pointing away from you
	for (let i = 0; i < 64; i++) { const a = rnd() * 6.283, r = 92 + rnd() * 34, [x, y] = pt(a, r); if (near(ROAD, x, y) < 13 || x < 8 || y < 8 || x > WM - 8 || y > HM - 8 || (x < 105 && y < 130)) continue; const l = 8 + rnd() * 6; put(at(x, y, deg(a), `<path d="M${-l * S / 2} 2H${l * S / 2}" stroke="#1c2a18" stroke-width="9" opacity="0.3"/><path d="M${-l * S / 2} 0H${l * S / 2}" stroke="#2b1d10" stroke-width="9" stroke-linecap="round"/><path d="M${-l * S / 2} 0H${l * S / 2}" stroke="#7a5532" stroke-width="5.5" stroke-linecap="round"/>` + (r > 108 ? `<ellipse cx="${l * S / 2}" rx="13" ry="10" fill="#4f7d45" ${INK}/>` : ""))); }
	// Glowing chips that came down with you
	const chip = (x, y) => circ(x, y, 4, "#ffb347", 'opacity="0.3"') + at(x, y, rnd() * 60, `<path d="M0 -8L6 0L0 8L-6 0Z" fill="#ffd27a" ${INK}/>`); for (const [a, r] of [[0.4, 40], [1.3, 52], [2.2, 88], [3.6, 50], [4.4, 84], [5.2, 44], [5.8, 96], [0.9, 102], [3.1, 100]]) put(chip(...pt(a, r)));
	// The flattened car, still warm
	put(circ(262, 152, 11, "#3a3026", 'opacity="0.6"'), at(262, 152, 24, `<rect x="-20" y="-11" width="40" height="22" rx="5" fill="#2f5fc0" ${INK}/><path d="M-16 -6L14 8M-8 9L12 -8M-18 3L6 -9" stroke="#17233f" stroke-width="2"/><circle cx="-23" cy="-13" r="4.5" fill="#1d1d20"/><circle cx="25" cy="12" r="4.5" fill="#1d1d20"/><circle cx="22" cy="-15" r="4.5" fill="#1d1d20"/>`), circ(266, 144, 4, "#777", 'opacity="0.5"'), circ(270, 138, 5.5, "#999", 'opacity="0.35"'));
	// EnergyKnight's spot on the edge, with the first view of town
	put(circ(128, 121, 13, "#c7a878", INK), rect(122, 127, 9, 2.6, 45, "#8a5a30"), at(130, 113, 0, `<path d="M0 10V-34M0 -32L26 -24L0 -15Z" fill="#3f63a8" stroke="#1f2430" stroke-width="3"/>`)); for (const [x, y] of [[134, 127], [136.5, 124], [132, 130], [119, 119], [120, 115.5]]) put(at(x, y, rnd() * 180, `<rect x="-5" y="-3" width="10" height="6" rx="1.5" fill="#3fd06a" ${DARK}/>`));
	for (const t of [[113, 112], [119, 106]]) put(`<path d="M${X(t[0])} ${Y(t[1])}L${X(t[0] - 24)} ${Y(t[1] - 30)}" stroke="#7b3fb0" stroke-width="4" stroke-dasharray="9 7"/>`); put(at(90, 79, 51 - 90, `<path d="M-9 8L0 -10L9 8Z" fill="#7b3fb0"/>`));
	// The field with the scarecrow, by the town's south gate
	put(rect(98, 36, 56, 38, 0, "#d9bd5e", INK)); for (let i = 0; i < 9; i++) put(rect(98, 20 + i * 4, 53, 0.9, 0, "#b8983f", "")); put(at(98, 36, 0, `<path d="M0 20V-20M-17 -6H17" stroke="#6b4526" stroke-width="5"/><circle cy="-20" r="8" fill="#e6c67c" ${INK}/><path d="M-12 -25H12L5 -38H-5Z" fill="#6b4526" ${INK}/>`)); put(rect(38, 8, 2.6, 7, 0, "#8d8a94"), rect(52, 8, 2.6, 7, 0, "#8d8a94"));
	// Gawkers from town
	put(rect(93, 108, 10, 4, 40, "#a9773f"), sign(84, 98)); for (const [x, y] of [[87, 117], [91, 119]]) put(circ(x, y, 1.8, "#7b3fb0", INK));
	const dark = ["#3f6b3c", "#4b7a45", "#35603a"]; for (let i = 0; i < 900; i++) { const x = rnd() * WM, y = rnd() * HM, e = Math.min(x, WM - x, HM - y, x > 60 ? y : 99); if (d(x, y) > 134 && near(ROAD, x, y) > 12 && !(x > 66 && x < 130 && y < 54) && !(x > 76 && x < 104 && y > 88 && y < 126) && (e < 30 || rnd() < 0.5)) put(tree(x, y, 4 + rnd() * 3.4, dark)); }
	for (let i = 0; i < 700; i++) { const k = rnd(), [x, y] = k < 0.36 ? [WM - rnd() * 16, rnd() * HM] : k < 0.72 ? [rnd() * WM, HM - rnd() * 16] : k < 0.86 ? [rnd() * 14, 30 + rnd() * HM] : [140 + rnd() * 190, rnd() * 13]; put(tree(x, y, 5 + rnd() * 3.4, dark)); }
	frame();
	label(190, 262, "The crater", "you made this", 34); label(190, 226, "you wake up here", "", 20); label(136, 99, "The edge", "EnergyKnight, and the first view of town", 22, "start"); label(262, 172, "flattened car", "still warm", 18); label(98, 65, "the scarecrow's field", "", 18); label(70, 130, "people looking", "from later that day", 18); label(262, 92, "fallen trees", "they all point away from you", 18);
	way(60, 11, "↑ Smalltowne", "start");
	panel("The Starting Crater", [[dash("#6b4a2a", 28) + dash("#c79a62", 23), "Dirt road to Smalltowne"], [dash("#33271a", 16) + dash("#a5835a", 12), "The way up out of the crater"], [dash("#5a4c38", 18), "Burnt ground"], [`<g transform="translate(28 0)"><circle r="13" fill="#ffb347" opacity="0.35"/><path d="M0 -10L8 0L0 10L-8 0Z" fill="#ffd27a" ${INK}/></g>`, "Glowing chips: they came down with you"], [dash("#7b3fb0", 5, 'stroke-dasharray="11 7"'), "What you look at"]], "Safe: no enemies", [["friend", "EnergyKnight, later people from town"]], "starting_crater_map.svg");
	console.log("crater", W, H);
}
