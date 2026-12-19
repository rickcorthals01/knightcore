// Draws docs/east_ruins_map.svg (840 x 420 m, north is up), race_track_map.svg (1160 x 560 m) and east_view.svg (GDD §48.15).
// x and y are the world's x - 230 and z + 490 (the track: x - 1090 and z + 690).   node tools/draw_east_maps.js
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
const DOME = (x, y, r, col, rib = "#f2d48a", n = 12) => circ(x + r * 0.12, y + r * 0.18, r, "#120e24", 'opacity="0.45"') + circ(x, y, r, "#efe9f7", DARK) + circ(x, y, r * 0.86, col, DARK) + Array.from({ length: n }, (_, i) => at(x, y, i * 360 / n, `<path d="M0 0V${-r * 0.86 * S}" stroke="${rib}" stroke-width="2"/>`)).join("") + circ(x, y, r * 0.16, "#f2c14e", DARK);
const CRYSTAL = (x, y, k, c = "#9fe0ff") => glow(x, y, k * 2.2, c, 0.2) + [[-0.5, 0.1, 0.55, -18], [0.5, 0.15, 0.6, 20], [0, 0, 1, 0]].map(([a, b, h, r]) => at(x + a * k, y + b * k, r, `<path d="M0 ${-1.5 * h * k * S}L${0.42 * k * S} ${-0.8 * h * k * S}V${0.6 * k * S}H${-0.42 * k * S}V${-0.8 * h * k * S}Z" fill="${c}" ${DARK}/>`)).join("");
const BONE = (x, y, r, k = 1) => at(x, y, r, `<path d="M${-7 * k} 0H${7 * k}" stroke="#1c1830" stroke-width="${6 * k}" stroke-linecap="round"/><path d="M${-7 * k} 0H${7 * k}" stroke="#eee6d2" stroke-width="${3.4 * k}" stroke-linecap="round"/><circle cx="${-8 * k}" cy="${-2 * k}" r="${2.6 * k}" fill="#eee6d2"/><circle cx="${-8 * k}" cy="${2 * k}" r="${2.6 * k}" fill="#eee6d2"/><circle cx="${8 * k}" cy="${-2 * k}" r="${2.6 * k}" fill="#eee6d2"/><circle cx="${8 * k}" cy="${2 * k}" r="${2.6 * k}" fill="#eee6d2"/>`);
const SKULL = (x, y, k = 1) => at(x, y, 0, `<g transform="scale(${k})"><path d="M-9 2Q-10 -11 0 -11Q10 -11 9 2L6 4V10H-6V4Z" fill="#eee6d2" ${DARK}/><circle cx="-4" cy="-2" r="2.8" fill="#1c1830"/><circle cx="4" cy="-2" r="2.8" fill="#1c1830"/><path d="M-2 5V10M2 5V10" stroke="#1c1830" stroke-width="1.5"/></g>`);
const GRAVE = (x, y, open) => rect(x, y + 3.4, 5, 8, 0, open ? "#17121c" : "#4a3f46") + rect(x, y - 1.8, 5, 2.6, 0, "#8a8794") + (open ? BONE(x, y + 4, 60, 0.6) : "");
// A torn witch tent from above, with a ragged hole
const TENT = (x, y, r, c, rot = 0) => { const p = []; for (let i = 0; i < 8; i++) { const a = i * 0.785 + rot, q = r * (i % 3 === 0 ? 0.72 : 1); p.push([x + Math.cos(a) * q, y + Math.sin(a) * q]); } return circ(x + 1.5, y + 2, r, "#120e1a", 'opacity="0.4"') + `<path d="${shape(p)}" fill="${c}" ${DARK}/>` + p.map(([a, b]) => `<path d="M${X(x)} ${Y(y)}L${X(a)} ${Y(b)}" stroke="#1c1830" stroke-width="2" opacity="0.6"/>`).join("") + blob(x + r * 0.35, y + r * 0.2, r * 0.3, "#17121c", 0.3); };
const DEAD = (x, y, r) => { let s = ""; for (let i = 0; i < 6; i++) { const a = i * 1.047 + rnd() * 0.6, l = r * (0.8 + rnd() * 0.5); s += `<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(a) * l * 0.6)} ${Y(y + Math.sin(a) * l * 0.6)}l${(Math.cos(a + 0.5) * l * 0.5 * S).toFixed(1)} ${(Math.sin(a + 0.5) * l * 0.5 * S).toFixed(1)}M${X(x + Math.cos(a) * l * 0.6)} ${Y(y + Math.sin(a) * l * 0.6)}l${(Math.cos(a - 0.4) * l * 0.5 * S).toFixed(1)} ${(Math.sin(a - 0.4) * l * 0.5 * S).toFixed(1)}" stroke="#2a2028" stroke-width="3" fill="none" stroke-linecap="round"/>`; } return s + circ(x, y, r * 0.2, "#4a3a40", DARK); };
// A broken white dome: half gone, with green growing over it
const RUIN = (x, y, r, c) => { let s = circ(x + 1.5, y + 2, r, "#120e24", 'opacity="0.4"') + circ(x, y, r, "#b8b4c4", DARK) + circ(x, y, r * 0.84, "#4a5058", DARK); for (let i = 0; i < 7; i++) if (i !== 2 && i !== 5) { const a = i * 0.898, b = a + 0.8; s += `<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(a) * r * 0.84)} ${Y(y + Math.sin(a) * r * 0.84)}L${X(x + Math.cos(b) * r * 0.84)} ${Y(y + Math.sin(b) * r * 0.84)}Z" fill="${c}" ${DARK}/>`; } for (let i = 0; i < 6; i++) { const a = i * 1.05 + 0.3; s += blob(x + Math.cos(a) * r * 0.85, y + Math.sin(a) * r * 0.85, r * (0.2 + rnd() * 0.16), ["#4f8a3f", "#3f7a44", "#6aa04a"][i % 3], 0.25); } return s; };
const CAR = (x, y, r, c) => at(x, y, r, `<rect x="-11" y="-6.5" width="22" height="13" rx="4" fill="${c}" ${DARK}/><rect x="-4" y="-4.5" width="8" height="9" fill="#dff2ff" ${DARK}/>`);

// ============================================ The witches' camp and the first elf town ============================================
{
	start(2.1, 840, 420, 31);
	const ROAD = smooth([[-20, 300], [60, 290], [130, 250], [210, 262], [290, 232], [370, 214], [430, 222], [500, 252], [580, 238], [640, 190], [720, 184], [790, 214], [860, 210]]);
	const BITS = [[[130, 250], [122, 190], [106, 140]], [[210, 262], [214, 200], [232, 148]], [[210, 262], [196, 310], [176, 342]], [[290, 232], [316, 290], [322, 326]], [[290, 232], [318, 170], [326, 120]], [[500, 252], [506, 190], [520, 140]], [[580, 238], [580, 290], [566, 330]], [[640, 190], [650, 130], [676, 100]], [[720, 184], [724, 250], [716, 300]]].map(smooth);
	const BROOK = smooth([[416, -20], [402, 60], [424, 140], [404, 214], [420, 300], [400, 360], [414, 440]]);
	ground("#57504f", ["#5f5658", "#4a4348", "#675a50"]);
	for (let i = 0; i < 90; i++) { const x = 400 + rnd() * 460, y = rnd() * 420; put(blob(x, y, 18 + rnd() * 24, ["#3f7a4a", "#4f8a4f", "#356a48"][i % 3], 0.25, `opacity="${x < 440 ? 0.35 : 0.65}"`)); }
	for (let i = 0; i < 26; i++) put(blob(rnd() * 390, rnd() * 420, 14 + rnd() * 24, ["#6a4a86", "#4f7a3f"][i % 2], 0.3, 'opacity="0.22"'));
	put(wide(BROOK, 10, "#2a2a30"), wide(BROOK, 7, "#4a7f7a")); row([...BITS], 4.4, "#3a2f2c", "#8a7766"); row([ROAD], 8, "#3a2f2c", "#a3917c");
	for (let i = 0; i < ROAD.length - 1; i += 4) put(blob(ROAD[i][0] + rnd() * 5 - 2.5, ROAD[i][1] + rnd() * 5 - 2.5, 1.6 + rnd() * 1.8, ROAD[i][0] < 410 ? "#57504f" : "#4f8a4f", 0.3));
	put(wide([[398, 215], [432, 222]], 9, "#4a3826"), wide([[398, 215], [432, 222]], 7, "#9a7a50", 'stroke-dasharray="6 3"').replace(/stroke-linecap="round" /, ""));
	// The camp: the spilled cauldron in the middle
	put(circ(196, 120, 0.1, "none")); put(blob(252, 124, 30, "#4fc04a", 0.3, 'opacity="0.35"'), blob(256, 128, 20, "#7cf05a", 0.35, 'opacity="0.8"'), blob(272, 146, 9, "#7cf05a", 0.4, 'opacity="0.8"'), at(236, 110, -38, `<ellipse rx="${13 * S}" ry="${15 * S}" fill="#1f1a26" ${INK}/><ellipse cx="${6 * S}" rx="${6 * S}" ry="${13 * S}" fill="#4a8a3a" ${INK}/>`)); for (let i = 0; i < 9; i++) { const a = i * 0.698; put(rock(242 + Math.cos(a) * 40, 120 + Math.sin(a) * 36, 4.4, "#7a7684")); }
	for (const [x, y, r, c, q] of [[92, 116, 13, "#5f3f86", 0], [124, 96, 10, "#7a2f5a", 0.4], [66, 152, 10, "#4a3a78", 0.9], [130, 152, 9, "#5f3f86", 1.4], [152, 352, 12, "#7a2f5a", 0.2], [192, 366, 10, "#4a3a78", 0.8], [174, 320, 0.1, "#000", 0]]) if (r > 1) put(TENT(x, y, r, c, q));
	put(rect(98, 176, 16, 3, 8, "#6b4526"), ...[92, 97, 102].map((x, i) => at(x, 174, 12 * i - 10, R(1.4, 12, "#a9773f") + R(3.6, 5, "#d9b45a", INK, 0, 6))));
	// The Bone Field: graves that opened
	for (let i = 0; i < 6; i++) for (let j = 0; j < 4; j++) put(GRAVE(290 + i * 13 + (j % 2) * 3, 322 + j * 17, (i * 3 + j) % 4 !== 1));
	// The Bone Giant's hollow
	put(blob(326, 92, 34, "#3a3238", 0.14), blob(326, 92, 24, "#2a242c", 0.16)); for (let i = 0; i < 26; i++) { const a = rnd() * 6.283, d = 8 + rnd() * 24; put(BONE(326 + Math.cos(a) * d, 92 + Math.sin(a) * d, rnd() * 180, 0.7 + rnd() * 0.7)); } put(SKULL(326, 92, 2.3));
	for (let i = 0; i < 26; i++) { const x = rnd() * 380, y = rnd() * 410; if (near(ROAD, x, y) > 6) put(i % 4 ? BONE(x, y, rnd() * 180, 0.6) : SKULL(x, y, 0.6)); }
	// The first elf town: burned and grown over
	const bx = 530, by0 = 104; for (let i = 0; i < 9; i++) { const a = i * 0.698 + 0.2, q = [bx + Math.cos(a + 0.3) * 26, by0 + Math.sin(a + 0.3) * 26], e = [bx + Math.cos(a) * 44, by0 + Math.sin(a) * 44]; for (const [w, c] of [[8, "#0f0c14"], [6, "#3a3440"]]) put(`<path d="M${X(bx)} ${Y(by0)}Q${X(q[0])} ${Y(q[1])} ${X(e[0])} ${Y(e[1])}" fill="none" stroke="${c}" stroke-width="${w * S}" stroke-linecap="round"/>`); } put(circ(bx, by0, 20, "#2a2430", INK), circ(bx, by0, 14, "#4a3f4c", INK), circ(bx, by0, 8, "#17121c"), glow(bx, by0, 12, "#b040d0", 0.3)); for (let i = 0; i < 9; i++) { const a = i * 0.7, d = 24 + rnd() * 16; put(blob(bx + Math.cos(a) * d, by0 + Math.sin(a) * d, 4 + rnd() * 3, ["#4f8a3f", "#6aa04a"][i % 2], 0.25)); }
	put(RUIN(694, 88, 25, "#b8934a"), RUIN(738, 104, 10, "#5f86a8"), RUIN(656, 72, 9, "#5f86a8"));
	put(rect(716, 336, 66, 50, 6, "#c4c0cc"), at(716, 336, 6, `<path d="M${-24 * S} ${-14 * S}Q0 ${-22 * S} ${24 * S} ${-14 * S}V${12 * S}Q0 ${22 * S} ${-24 * S} ${12 * S}Z" fill="#4a8a5a" ${INK}/><path d="M${-18 * S} ${-10 * S}Q0 ${-17 * S} ${18 * S} ${-10 * S}" stroke="#2f5f4a" stroke-width="4" fill="none" stroke-dasharray="9 7"/>`)); for (const [x, y, r] of [[690, 318, 30], [744, 356, -20], [736, 316, 70], [682, 352, 100]]) put(at(x, y, r, R(17, 4, "#efe9f7") + R(1, 4, "#8a86a0", "", -3) + R(1, 4, "#8a86a0", "", 3))); for (let i = 0; i < 8; i++) put(blob(686 + rnd() * 60, 312 + rnd() * 48, 4 + rnd() * 4, ["#4f8a3f", "#6aa04a", "#3f7a44"][i % 3], 0.3));
	for (const [x, y, r] of [[540, 342, 8], [562, 352, 7], [584, 340, 8], [556, 324, 6], [600, 360, 6]]) put(circ(x, y, r, "#4f6f8a", DARK), ...[0, 60, 120].map(a => at(x, y, a + x, `<path d="M${-r * S} 0H${r * S}" stroke="#a8bccc" stroke-width="2"/>`)), blob(x + 2, y + 2, r * 0.45, "#17121c", 0.3), blob(x - r * 0.6, y - r * 0.5, r * 0.5, "#5f9a48", 0.3));
	const solid = [[242, 120, 50], [96, 128, 56], [172, 352, 40], [326, 92, 42], [326, 354, 56], [bx, by0, 50], [694, 90, 44], [738, 104, 16], [716, 336, 46], [568, 344, 46]], free = (x, y, r) => solid.every(([a, b, q]) => Math.hypot(x - a, y - b) > q + r * 0.7) && near(ROAD, x, y) > 6 + r * 0.8 && BITS.every(p => near(p, x, y) > 3 + r * 0.7) && near(BROOK, x, y) > 6 + r * 0.8;
	const T = []; for (let i = 0; i < 20000 && T.length < 330; i++) { const x = rnd() * WM, y = rnd() * HM, d = x < 400, r = d ? 7 + rnd() * 4 : 7 + rnd() * 7; if (free(x, y, r) && (!d || rnd() < 0.05) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > (t[2] + r) * (d ? 1 : 0.66))) T.push([x, y, r, d]); } console.log("ruins trees", T.length);
	for (const [x, y, r, d] of T.sort((a, b) => a[1] - b[1])) put(d ? DEAD(x, y, r) : tree(x, y, r, ["#3f7a44", "#4f8a4a", "#2f6a4a", "#5f9a48", "#3f6a5a"]));
	for (let i = 0, n = 0; i < 2000 && n < 110; i++) { const x = 440 + rnd() * 395, y = rnd() * HM; if (near(ROAD, x, y) < 5 || T.some(t => Math.hypot(t[0] - x, t[1] - y) < t[2])) continue; n++; put(circ(x, y, 1.3, ["#f090c8", "#a78bff", "#ffd0e8"][n % 3])); }
	for (const [x, y, n, l] of [[62, 200, 6, "easy"], [160, 120, 6, "easy"], [170, 214, 5, "easy"], [216, 338, 6, "easy"], [280, 344, 8, "easy"], [272, 200, 4, "medium"], [110, 330, 5, "easy"], [372, 130, 1, "hard"], [372, 300, 4, "medium"], [580, 130, 6, "medium"], [470, 180, 5, "medium"], [630, 120, 6, "medium"], [640, 260, 6, "medium"], [530, 300, 6, "medium"], [766, 320, 8, "medium"], [788, 130, 5, "medium"], [480, 360, 6, "medium"], [650, 372, 5, "medium"]]) count(x, y, n, l);
	frame();
	label(206, 34, "The Witches' Camp", "left behind", 32); label(630, 34, "The First Elf Town", "nature took it back", 32); label(242, 172, "The Spilled Cauldron", "", 22); label(326, 394, "The Bone Field", "", 22); label(326, 140, "The Bone Giant", "", 22); label(96, 82, "torn tents", "", 18); label(530, 160, "The Burned Tree", "", 22); label(694, 128, "The Broken Dome", "", 22); label(716, 374, "The Green Baths", "", 22); label(568, 380, "fallen homes", "", 18);
	way(8, 322, "&#8592; Smalltowne", "start"); way(834, 240, "the race track &#8594;", "end");
	panel("The road east", [[dash("#3a2f2c", 20) + dash("#a3917c", 16), "Old road, full of holes"], ['<rect x="18" y="-14" width="20" height="9" fill="#8a8794" stroke="#2b2116" stroke-width="2"/><rect x="18" y="-5" width="20" height="22" fill="#17121c" stroke="#2b2116" stroke-width="2"/>', "Open grave"], ['<circle cx="28" r="17" fill="#b8b4c4" stroke="#1c1830" stroke-width="2"/><path d="M28 0L42 -8A16 16 0 0 1 36 14ZM28 0L14 8A16 16 0 0 1 20 -14Z" fill="#b8934a" stroke="#1c1830" stroke-width="2"/><circle cx="14" cy="10" r="6" fill="#4f8a3f"/>', "Elf building in ruins"]], "Who's there (how many)", [["easy", "Easy: skeletons"], ["medium", "Medium: undead, some overgrown"], ["hard", "Boss: the Bone Giant"]], "east_ruins_map.svg"); console.log("ruins", W, H);
}

// ============================================ The magic race track: the main road to the elves ============================================
{
	start(1.5, 1160, 560, 37);
	const PT = [[-20, 410], [40, 414], [104, 436], [200, 470], [330, 480], [440, 436], [430, 350], [330, 318], [220, 330], [146, 270], [150, 160], [220, 90], [340, 78], [420, 140], [410, 230], [480, 290], [590, 262], [620, 165], [700, 84], [820, 74], [896, 150], [840, 246], [700, 316], [604, 390], [632, 476], [760, 508], [900, 480], [966, 390], [930, 292], [1000, 218], [1080, 176], [1098, 80], [1090, -20]];
	const ROAD = smooth(PT), from = (a, b) => ROAD.slice(Math.round(a * 12), Math.round(b * 12) + 1), on = (t, s = 0) => { const i = Math.round(t * 12), [a, b] = ROAD[i], [c, d] = ROAD[i + 1], l = Math.hypot(c - a, d - b) || 1; return [a - (d - b) / l * s, b + (c - a) / l * s, deg(Math.atan2(d - b, c - a))]; };
	const LIGHT = from(1.8, 32), WALK = smooth([[110, -20], [104, 60], [112, 150], [100, 250], [108, 340], [104, 400], [112, 430]]);
	const CUT = [[[434, 352], [470, 336], [474, 292]], [[838, 250], [880, 262], [928, 290]]].map(smooth);
	ground("#3f7a5c", ["#4a8a66", "#376a52", "#4f8f86", "#5a9a5a"]); for (let i = 0; i < 26; i++) put(blob(rnd() * 56, rnd() * 560, 14 + rnd() * 14, ["#57504f", "#4a4348"][i % 2], 0.3, 'opacity="0.75"'));
	put(wide(LIGHT, 60, "#7fe0ff", 'opacity="0.1"'), wide(LIGHT, 40, "#7fe0ff", 'opacity="0.12"')); row([WALK], 3.6, "#2a1f1c", "#80614a");
	const GAP = [[514, 250], [560, 236], [566, 300], [540, 340], [508, 324]]; layer(GAP, "#2a4a8c", "#14182c");
	const SOLID = [[126, 486, 24], [1048, 60, 24], [735, 150, 0]], T = [];
	const bare = (x, y, r) => near(ROAD, x, y) > 10 + r * 0.8 && near(WALK, x, y) > 3 + r * 0.8 && CUT.every(c => near(c, x, y) > 4 + r * 0.7) && SOLID.every(([a, b, q]) => Math.hypot(x - a, y - b) > q + r * 0.7) && !inside(GAP, x, y) && near([...GAP, GAP[0]], x, y) > 2 + r * 0.7 && !(x > 66 && x < 92);
	for (let i = 0; i < 40000 && T.length < 800; i++) { const x = rnd() * WM, y = rnd() * HM, r = 7 + rnd() * 6; if (bare(x, y, r) && T.every(t => Math.hypot(t[0] - x, t[1] - y) > (t[2] + r) * 0.68)) T.push([x, y, r]); } console.log("track trees", T.length);
	for (const [x, y, r] of T.sort((a, b) => a[1] - b[1])) put(x < 66 ? DEAD(x, y, r) : tree(x, y, r, ["#3f8f62", "#4a9a58", "#3f7f80", "#5a6ab8", "#7a5ab0", "#4f8f4a"]));
	for (const c of CUT) put(wide(c, 8, "#4a3826"), wide(c, 6, "#a98a5e", 'stroke-dasharray="10 10"'));
	// The old road, then the road of light; the changing corner; the piece that floats
	const CH = [[[900, 480], [880, 400], [882, 340], [930, 292]], [[900, 480], [1010, 470], [1040, 360], [930, 292]]].map(smooth); for (const c of CH) put(wide(c, 13, "#8fe8ff", 'opacity="0.45" stroke-dasharray="16 22"'));
	row([from(0, 2)], 10, "#3a2f2c", "#a3917c"); put(wide(from(17.4, 20.4), 15, "#0c1620", 'opacity="0.4" transform="translate(14 28)"'));
	put(wide(LIGHT, 17, "#1b2250"), wide(LIGHT, 15, "#8fe8ff"), wide(LIGHT, 12, "#3a4a8c"), wide(LIGHT, 1, "#e6f8ff", 'stroke-dasharray="12 16"'));
	const FL = from(17.4, 20.4); put(wide(FL, 17, "#1b2250"), wide(FL, 15, "#ffb0f0"), wide(FL, 12, "#6a4ab8"), wide(FL, 1, "#fff", 'stroke-dasharray="4 10"'));
	{ const [x, y, r] = on(15.15); put(at(x, y, r, R(9, 14, "#e0b44a") + `<path d="M-9 -10V10M0 -10V10M9 -10V10" stroke="#1c1830" stroke-width="3"/>`)); const J = from(15.35, 15.85); put(wide(J, 18, "#2a4a8c"), wide(J, 1.4, "#fff", 'stroke-dasharray="3 9"')); }
	{ const [x, y] = on(24.6); put(...[["#1b2250", 17], ["#8fe8ff", 12], ["#3a4a8c", 6]].map(([c, w]) => circ(x, y - 13, 17, "none", `stroke="${c}" stroke-width="${w}"`))); }
	for (const t of [3.4, 14.5, 17.1, 23.6, 29.3]) { const [x, y, r] = on(t); put(at(x, y, r, `<path d="M-16 -8L-6 0L-16 8M-4 -8L6 0L-4 8M8 -8L18 0L8 8" stroke="#ffe45a" stroke-width="5" fill="none"/>`)); }
	for (const t of [7.5, 12.6, 21.5, 26.2]) { const [x, y] = on(t, 2); put(blob(x, y, 6, "#b060f0", 0.25, DARK), circ(x - 1, y - 1, 2, "#e0b0ff")); }
	for (const [t, c] of [[6.2, "#b3262e"], [22.4, "#e9e2d0"], [30.5, "#8fb4dc"]]) { const [x, y, r] = on(t, 2); put(CAR(x, y, r, c)); }
	// The line of crystals with the gate, the guards, and how far the skeletons got
	for (let y = 16; y < 560; y += 27) if (Math.abs(y - 424) > 20) put(CRYSTAL(78 + Math.sin(y) * 3, y, 6)); put(rect(78, 408, 7, 7, 0, "#efe9f7"), rect(72, 438, 7, 7, 0, "#efe9f7"), wide([[78, 408], [72, 438]], 2.4, "#8fe8ff"), glow(76, 424, 20, "#8fe8ff", 0.25));
	put(DOME(126, 490, 12, "#4a8fc8"), ...[[150, 496], [164, 502]].map(([x, y]) => CAR(x, y, 14, "#8fb4dc")), DOME(1048, 60, 12, "#d9a13e")); put(wide([[126, 478], [134, 456]], 4, "#aba6dc"), wide([[1060, 64], [1086, 72]], 4, "#aba6dc"));
	for (const [x, y, r] of [[214, 494, 30], [260, 460, 80], [300, 498, 10], [458, 400, 60], [410, 462, 140], [300, 300, 20]]) put(BONE(x, y, r, 0.9)); for (const [x, y] of [[240, 500], [350, 504], [464, 440], [446, 320], [716, 470]]) put(SKULL(x, y, 0.8));
	for (const [x, y] of [[40, 90], [30, 180], [50, 250], [34, 330], [36, 520], [52, 466]]) put(SKULL(x, y, 0.9));
	for (const [x, y, n, l] of [[24, 130, 6, "easy"], [24, 290, 6, "easy"], [22, 480, 6, "easy"], [154, 474, 4, "friend"], [1022, 44, 3, "friend"]]) count(x, y, n, l);
	frame();
	label(150, 534, "The Light Gate", "guards; a cart if you have no car", 21, "start"); label(540, 222, "The Jump", "", 21); label(760, 46, "The Floating Road", "", 23); label(694, 440, "The Loop", "", 23); label(1034, 440, "The Corner", "that changes", 21, "start"); label(726, 474, "how far the best skeleton got", "", 16, "start"); label(492, 352, "short cut", "", 17, "start"); label(890, 248, "short cut", "", 17, "start"); label(950, 46, "welcome post", "", 18);
	way(6, 396, "&#8592; elf ruins", "start"); way(122, 18, "&#8593; the Gnome Forest, on foot", "start"); way(1080, 22, "the Elves &#8593;", "end");
	panel("The Magic Race Track", [['<path d="M0 0H56" stroke="#1b2250" stroke-width="25"/><path d="M0 0H56" stroke="#8fe8ff" stroke-width="21"/><path d="M0 0H56" stroke="#3a4a8c" stroke-width="15"/>', "The main road to the elves"], ['<path d="M28 -18L35 -8V10H21V-8Z" fill="#9fe0ff" stroke="#1c1830" stroke-width="2"/>', "Crystal: keeps the dead out"], ['<path d="M6 -9L18 0L6 9M22 -9L34 0L22 9M38 -9L50 0L38 9" stroke="#1c1830" stroke-width="9" fill="none"/><path d="M6 -9L18 0L6 9M22 -9L34 0L22 9M38 -9L50 0L38 9" stroke="#ffe45a" stroke-width="5" fill="none"/>', "Makes you faster"], ['<circle cx="28" r="12" fill="#b060f0" stroke="#1c1830" stroke-width="2"/>', "Mana puddle: you slide"], [dash("#a98a5e", 10, 'stroke-dasharray="14 8"'), "Short cut, if you find it"], [dash("#2a1f1c", 12) + dash("#80614a", 8), "Mud path, on foot"]], "Who's there (how many)", [["friend", "Elf guards"], ["easy", "Skeletons, outside the light"]], "race_track_map.svg"); console.log("track", W, H);
}

// ============================================ What the road east feels like ============================================
{
	const w = 2300, h = 1200, s = [], f = n => (+n).toFixed(1), IN = 'stroke="#14102a" stroke-width="4" stroke-linejoin="round"'; let sd = 21; const rr = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
	const rg = (id, c) => `<radialGradient id="${id}"><stop offset="0" stop-color="${c}" stop-opacity="0.85"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`;
	s.push(`<defs><linearGradient id="s" x1="0" y1="0" x2="1" y2="0.25"><stop offset="0" stop-color="#1c1a22"/><stop offset="0.35" stop-color="#2c3240"/><stop offset="0.62" stop-color="#2c3a78"/><stop offset="1" stop-color="#6a4ac0"/></linearGradient><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#3a3234"/><stop offset="0.3" stop-color="#40403a"/><stop offset="0.42" stop-color="#2f6a3c"/><stop offset="1" stop-color="#2f7a5a"/></linearGradient><linearGradient id="lw" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8fe8ff" stop-opacity="0"/><stop offset="1" stop-color="#c8f6ff" stop-opacity="0.75"/></linearGradient>${rg("gr", "#7cf05a")}${rg("b", "#8fe0ff")}${rg("y", "#ffe08a")}<clipPath id="c"><rect x="50" y="110" width="2200" height="1040" rx="40"/></clipPath></defs><rect width="${w}" height="${h}" fill="#f2e8d0"/><text x="52" y="78" font-size="46" font-weight="800">The road east: from the dead to the light</text><g clip-path="url(#c)"><rect width="${w}" height="${h}" fill="url(#s)"/>`);
	for (let i = 0; i < 150; i++) s.push(`<circle cx="${f(900 + rr() * 1400)}" cy="${f(110 + rr() * 380)}" r="${f(0.6 + rr() * 2)}" fill="#fff"/>`);
	for (let i = 0; i < 26; i++) s.push(`<ellipse cx="${f(rr() * 900)}" cy="${f(130 + rr() * 130)}" rx="${f(90 + rr() * 120)}" ry="${f(20 + rr() * 34)}" fill="${["#2c2830", "#3a343c", "#242028"][i % 3]}" opacity="0.8"/>`);
	s.push(`<path d="M0 640Q300 580 640 620T1300 600T2300 620V800H0Z" fill="#1f2230"/>`);
	const bush = (x, y, r, c) => s.push(`<circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="${c}"/>`);
	for (let i = 0; i < 60; i++) bush(840 + rr() * 1460, 650 + rr() * 60, 34 + rr() * 50, ["#1f4a38", "#2a5a4a", "#2f4a78", "#4a3f8c"][i % 4]);
	s.push(`<path d="M0 720Q600 690 1150 715T2300 700V${h}H0Z" fill="url(#g)"/>`);
	const dead = (x, y, k) => s.push(`<path d="M${x} ${y}Q${x + 6 * k} ${y - 120 * k} ${x - 8 * k} ${y - 230 * k}M${x} ${y - 110 * k}Q${x + 50 * k} ${y - 170 * k} ${x + 96 * k} ${y - 186 * k}M${x + 50 * k} ${y - 160 * k}l16 ${-60 * k}M${x - 2 * k} ${y - 160 * k}Q${x - 50 * k} ${y - 210 * k} ${x - 90 * k} ${y - 216 * k}M${x - 46 * k} ${y - 200 * k}l-10 ${-54 * k}M${x - 8 * k} ${y - 228 * k}l${30 * k} ${-60 * k}M${x - 8 * k} ${y - 228 * k}l${-30 * k} ${-56 * k}" stroke="#15121a" stroke-width="${f(15 * k)}" fill="none" stroke-linecap="round"/>`);
	dead(110, 760, 1.5); dead(600, 730, 1.1); dead(380, 720, 0.8); dead(780, 720, 0.7);
	// The road, through everything and up to the gate
	s.push(`<path d="M-20 1000Q360 900 760 960T1440 930Q1540 910 1600 860L1640 890Q1560 980 1440 1000Q1100 1060 760 1040T-20 1100Z" fill="#8a7868" ${IN}/>`); for (let i = 0; i < 16; i++) s.push(`<ellipse cx="${f(60 + i * 88)}" cy="${f(1000 + Math.sin(i * 1.3) * 20)}" rx="${f(12 + rr() * 20)}" ry="${f(5 + rr() * 5)}" fill="${i < 8 ? "#4a3f3a" : "#4f8a4a"}"/>`);
	// The witches' camp: torn tents, spilled cauldron
	const tent = (x, y, k, c, d) => s.push(`<path d="M${x - 110 * k} ${y}L${x - 14 * k} ${y - 190 * k}L${x + 10 * k} ${y - 186 * k}L${x + 120 * k} ${y}L${x + 84 * k} ${y - 8 * k}L${x + 60 * k} ${y + 10 * k}L${x + 30 * k} ${y - 4 * k}H${x - 60 * k}Z" fill="${c}" ${IN}/><path d="M${x - 2 * k} ${y - 188 * k}L${x - 40 * k} ${y - 4 * k}H${x + 22 * k}Z" fill="#0f0c14"/><path d="M${x + 40 * k} ${y - 110 * k}l${26 * k} ${46 * k}l${-18 * k} ${4 * k}l${8 * k} ${30 * k}l${-30 * k} ${-40 * k}Z" fill="${d}"/><path d="M${x - 14 * k} ${y - 190 * k}l${-10 * k} ${-34 * k}M${x + 6 * k} ${y - 188 * k}l${14 * k} ${-30 * k}" stroke="#4a3426" stroke-width="${8 * k}"/><path d="M${x - 76 * k} ${y - 60 * k}q${14 * k} ${-16 * k} ${26 * k} 0q${-12 * k} ${-5 * k} ${-26 * k} 0Z" fill="#d8c8f0"/>`);
	tent(210, 850, 1.15, "#5a3a80", "#120e18"); tent(480, 800, 0.8, "#6a2a50", "#120e18");
	s.push(`<circle cx="700" cy="850" r="230" fill="url(#gr)" opacity="0.6"/><path d="M640 880Q760 850 830 890Q900 920 800 930Q700 950 620 920Q580 890 640 880Z" fill="#7cf05a" ${IN}/><g transform="translate(620 850) rotate(58)"><path d="M-78 -50Q-96 60 0 64Q96 60 78 -50Z" fill="#1f1a26" ${IN}/><ellipse cy="-50" rx="84" ry="20" fill="#4ab03a" ${IN}/></g>`); for (const [x, y, r] of [[700, 820, 9], [740, 780, 6], [780, 830, 11], [690, 760, 5]]) s.push(`<circle cx="${x}" cy="${y}" r="${r}" fill="#a8ff8a" ${IN}/>`);
	// A skeleton. moss: plants grow on it
	const skel = (x, y, k, o2 = {}) => { const B = 'stroke="#14102a" stroke-width="13" fill="none" stroke-linecap="round"', b = 'stroke="#e9e0c8" stroke-width="7" fill="none" stroke-linecap="round"', limbs = `${o2.half ? "" : "M-8 -70L-20 -36L-16 0M8 -70L20 -38L24 0"}M-20 -136L-${o2.up ? 52 : 44} -${o2.up ? 150 : 104}L-${o2.up ? 66 : 34} -${o2.up ? 196 : 74}M20 -136L46 -${o2.reach ? 134 : 108}L${o2.reach ? 88 : 62} -${o2.reach ? 140 : 88}M0 -74V-150`; s.push(`<g transform="translate(${x} ${y}) scale(${k} ${Math.abs(k)})"><path d="${limbs}" ${B}/><path d="${limbs}" ${b}/>${o2.half ? "" : '<path d="M-15 -74H15L8 -62H-8Z" fill="#e9e0c8" stroke="#14102a" stroke-width="3"/>'}${[-136, -122, -108, -95].map((v, i) => `<path d="M${-22 + i * 2} ${v}Q0 ${v + 10} ${22 - i * 2} ${v}" stroke="#14102a" stroke-width="10" fill="none" stroke-linecap="round"/><path d="M${-22 + i * 2} ${v}Q0 ${v + 10} ${22 - i * 2} ${v}" stroke="#e9e0c8" stroke-width="5" fill="none" stroke-linecap="round"/>`).join("")}<path d="M-22 -172Q-24 -206 0 -206Q24 -206 22 -172L14 -166V-154H-14V-166Z" fill="#efe6d0" ${IN}/><ellipse cx="-9" cy="-180" rx="6" ry="8" fill="#14102a"/><ellipse cx="9" cy="-180" rx="6" ry="8" fill="#14102a"/><circle cx="-8" cy="-180" r="2.6" fill="${o2.eye || "#8aff6a"}"/><circle cx="10" cy="-180" r="2.6" fill="${o2.eye || "#8aff6a"}"/><path d="M-6 -164V-155M0 -164V-155M6 -164V-155" stroke="#14102a" stroke-width="2.5"/>${o2.hat ? '<path d="M-44 -192Q0 -208 44 -192Q0 -180 -44 -192Z" fill="#3a2a58" stroke="#14102a" stroke-width="4"/><path d="M-22 -198Q-10 -240 18 -262Q8 -226 22 -198Q0 -206 -22 -198Z" fill="#3a2a58" stroke="#14102a" stroke-width="4"/>' : ""}${o2.moss ? '<path d="M-24 -190Q-20 -214 2 -212Q24 -212 24 -192Q10 -202 0 -196Q-12 -202 -24 -190Z" fill="#5f9a48" stroke="#14102a" stroke-width="3"/><circle cx="-12" cy="-212" r="7" fill="#f080c0" stroke="#14102a" stroke-width="2"/><circle cx="8" cy="-215" r="8" fill="#ffb0dc" stroke="#14102a" stroke-width="2"/><circle cx="8" cy="-215" r="3" fill="#ffe08a"/><circle cx="-12" cy="-212" r="2.6" fill="#ffe08a"/><path d="M-22 -134Q-30 -110 -14 -96Q4 -100 -2 -124Q-10 -138 -22 -134ZM10 -84q14 8 8 30" fill="#4f8a3f" stroke="#14102a" stroke-width="3"/>' : ""}</g>`); };
	const grave = (x, y, k) => { s.push(`<ellipse cx="${x}" cy="${y}" rx="${80 * k}" ry="${22 * k}" fill="#120e14" ${IN}/><path d="M${x - 30 * k} ${y - 16 * k}V${y - 80 * k}Q${x} ${y - 116 * k} ${x + 30 * k} ${y - 80 * k}V${y - 16 * k}Z" fill="#7a7784" ${IN}/><path d="M${x - 12 * k} ${y - 72 * k}h${24 * k}M${x} ${y - 88 * k}v${40 * k}" stroke="#4a4754" stroke-width="5"/>`); };
	grave(130, 1120, 1); grave(330, 1130, 1.1); grave(520, 1120, 0.9); s.push('<clipPath id="q1"><rect x="200" y="800" width="260" height="336"/></clipPath><g clip-path="url(#q1)">'); skel(336, 1200, 1.15, { half: true, up: true }); s.push("</g>"); skel(130, 1010, 0.9, { hat: true }); skel(430, 960, 0.8, { up: true }); skel(760, 1130, 1, { reach: true });
	// The first elf town: half a dome, a black tree, plants over it all
	s.push(`<path d="M1010 740Q1040 560 1000 330Q940 260 900 250M1010 420Q1070 340 1150 330M1004 360Q1020 260 1000 180M1120 740Q1080 560 1090 400M1086 460Q1150 420 1200 420" stroke="#14101a" stroke-width="46" fill="none" stroke-linecap="round"/><path d="M1000 740Q1050 540 1040 330H1080Q1070 560 1140 740Z" fill="#14101a"/><path d="M1050 690Q1066 560 1058 440" stroke="#b040d0" stroke-width="7" fill="none" opacity="0.8"/><path d="M960 500q-20 60 -6 90M1150 340q10 50 -4 90M900 256q-12 40 0 70" stroke="#3f7a3a" stroke-width="7" fill="none"/>`);
	s.push(`<path d="M1180 830V800H1430V830Z" fill="#a8a2b8" ${IN}/>`); for (const [x, t] of [[1196, 640], [1240, 640], [1290, 690], [1370, 730], [1414, 660]]) s.push(`<path d="M${x - 10} 800V${t}l8 -12l12 8V800Z" fill="#cfc9da" ${IN}/>`); s.push(`<path d="M1176 640V612H1262L1276 640Z" fill="#b8b2c8" ${IN}/><path d="M1186 612Q1190 510 1286 490L1276 530L1300 540L1272 576L1264 612Z" fill="#b8934a" ${IN}/><path d="M1440 826L1560 800L1566 822L1446 850Z" fill="#cfc9da" ${IN}/>`);
	for (const [x, y, r] of [[1190, 806, 26], [1226, 620, 18], [1260, 800, 20], [1320, 816, 30], [1400, 806, 24], [1196, 700, 14], [1500, 826, 22], [1030, 750, 30], [1120, 756, 26], [1240, 500, 14]]) for (let i = 0; i < 5; i++) bush(x + (rr() - 0.5) * r * 2, y + (rr() - 0.5) * r, r * (0.4 + rr() * 0.5), ["#3f7a3a", "#5a9a48", "#2f6a40"][i % 3]);
	skel(960, 930, 0.95, { moss: true, eye: "#ff9ae0" }); skel(1180, 1120, 1.1, { moss: true, reach: true, eye: "#ff9ae0" }); skel(1400, 900, 0.75, { moss: true, eye: "#ff9ae0", reach: true });
	for (let i = 0; i < 170; i++) { const x = 860 + rr() * 660, y = 760 + rr() * 390; if (y > 910 && y < 1050) continue; s.push(`<path d="M${f(x)} ${f(y)}q-6 -16 ${f(rr() * 14 - 7)} -32" stroke="${["#4f9a48", "#2f6a3c"][i % 2]}" stroke-width="5" fill="none" stroke-linecap="round"/>${i % 5 === 0 ? `<circle cx="${f(x)}" cy="${f(y - 34)}" r="7" fill="${["#f080c0", "#a78bff"][i % 2]}"/>` : ""}`); }
	// The track: a wall of light, up and away
	const T1 = "M1640 1180Q1560 960 1680 820Q1800 700 1990 690Q2180 690 2180 590Q2170 500 2020 500Q1860 500 1790 420Q1740 350 1860 300Q2000 250 2300 270";
	s.push(`<circle cx="1640" cy="880" r="330" fill="url(#b)" opacity="0.7"/><path d="M1600 1190Q1520 950 1650 800V420Q1520 560 1540 800Z" fill="url(#lw)" opacity="0.55"/>`);
	for (const [c, q] of [["#14102a", 0], ["#8fe8ff", 8], ["#33418a", 26]]) s.push(`<path d="M${1560 + q} 1190Q${1480 + q} 950 ${1640 + q * 0.5} 812Q1780 690 1980 ${684 + q * 0.2}Q2110 682 2110 ${604}Q2100 ${548} 1990 ${540}Q1850 530 1790 450Q1740 370 1870 318Q2010 264 2300 280V${300 - q * 0.1}Q2020 ${288} 1890 ${336}Q1790 380 1826 440Q1880 ${508 + q * 0.05} 2000 ${516}Q2160 528 2170 ${604}Q2170 726 2000 ${738 - q * 0.5}Q1880 748 ${1830 - q * 0.7} 850Q${1770 - q} 980 ${1860 - q} 1190Z" fill="${c}"/>`);
	s.push(`<path d="M1706 1180Q1650 970 1736 850Q1820 740 1990 712" stroke="#fff" stroke-width="10" stroke-dasharray="44 30" fill="none"/><g fill="none"><ellipse cx="2060" cy="420" rx="92" ry="120" stroke="#14102a" stroke-width="46"/><ellipse cx="2060" cy="420" rx="92" ry="120" stroke="#8fe8ff" stroke-width="38"/><ellipse cx="2060" cy="420" rx="92" ry="120" stroke="#33418a" stroke-width="22"/></g>`);
	for (const [x, y, k] of [[1700, 1010, 1], [1702, 940, 0.8]]) s.push(`<path d="M${x - 50 * k} ${y + 24 * k}L${x} ${y}L${x + 50 * k} ${y + 24 * k}" stroke="#ffe45a" stroke-width="${12 * k}" fill="none"/>`);
	// Cars from behind, lights on
	const car = (x, y, k, c, hat) => s.push(`<g transform="translate(${x} ${y}) scale(${k})"><ellipse cy="4" rx="96" ry="16" fill="#0f0c18" opacity="0.5"/><rect x="-82" y="-26" width="30" height="32" rx="6" fill="#14102a"/><rect x="52" y="-26" width="30" height="32" rx="6" fill="#14102a"/><path d="M-88 -14V-56Q-84 -74 -62 -76L-44 -118H44L62 -76Q84 -74 88 -56V-14Z" fill="${c}" ${IN}/><path d="M-50 -78L-36 -108H36L50 -78Z" fill="#a8dcff" ${IN}/>${hat}<rect x="-78" y="-56" width="28" height="15" rx="4" fill="#ff4a4a" ${IN}/><rect x="50" y="-56" width="28" height="15" rx="4" fill="#ff4a4a" ${IN}/><path d="M-96 -92H96V-80H-96ZM-70 -80V-70M70 -80V-70" fill="#f2c14e" ${IN}/></g>`);
	car(1735, 1100, 0.95, "#c22f2f", ""); car(1790, 830, 0.5, "#7a4ac0", '<path d="M-30 -118L0 -190L30 -118Z" fill="#3a2a58" stroke="#14102a" stroke-width="5"/>'); car(2010, 720, 0.32, "#4f9a50", "");
	// Crystals, elves with a flag, the crowd
	const cry = (x, y, k) => { s.push(`<circle cx="${x}" cy="${y - 50 * k}" r="${130 * k}" fill="url(#b)"/>`); for (const [a, q, r] of [[-34, 0.62, -16], [36, 0.7, 14], [0, 1, 0]]) s.push(`<g transform="translate(${x + a * k} ${y}) rotate(${r}) scale(${k * q})"><path d="M-24 0V-104L0 -150L24 -104V0Z" fill="#9fe8ff" ${IN}/><path d="M-24 0V-104L0 -150V0Z" fill="#fff" opacity="0.4"/></g>`); }; cry(1530, 1140, 0.8); cry(1590, 800, 0.5);
	cry(2120, 1010, 0.6); cry(2220, 960, 0.5);
	s.push(`<g transform="translate(1965 1130) scale(1.05)"><path d="M-44 0Q-30 -110 -24 -176H24Q30 -110 46 0Z" fill="#3f8a78" ${IN}/><path d="M-28 -120h56" stroke="#f2d48a" stroke-width="6"/><path d="M20 -164L70 -220" stroke="#14102a" stroke-width="26" stroke-linecap="round"/><path d="M20 -164L70 -220" stroke="#3f8a78" stroke-width="18" stroke-linecap="round"/><path d="M70 -190V-340" stroke="#6b4526" stroke-width="9"/><path d="M70 -336H112V-318" stroke="#6b4526" stroke-width="8" fill="none"/><circle cx="112" cy="-284" r="90" fill="url(#y)"/><path d="M94 -316H130L124 -252H100Z" fill="#ffe9a0" ${IN}/><path d="M-26 -232Q-40 -160 -28 -128H28Q40 -160 26 -232Z" fill="#f0e6c0" ${IN}/><path d="M-18 -214L-50 -232L-19 -202ZM18 -214L50 -232L19 -202Z" fill="#e8c4a4" ${IN}/><ellipse cy="-212" rx="21" ry="26" fill="#e8c4a4" ${IN}/><path d="M-22 -212Q-24 -246 0 -246Q24 -246 22 -212Q12 -232 0 -232Q-12 -232 -22 -212Z" fill="#f0e6c0" ${IN}/><path d="M-12 -210h8M4 -210h8" stroke="#14102a" stroke-width="3"/><path d="M-6 -196h12" stroke="#14102a" stroke-width="3"/></g>`);
	for (let i = 0; i < 90; i++) { const x = 1880 + rr() * 370, y = 1010 + rr() * 140; if (x < 2030) continue; s.push(`<path d="M${f(x)} ${f(y)}v-18" stroke="#4fae62" stroke-width="4"/><circle cx="${f(x)}" cy="${f(y - 20)}" r="6" fill="${["#f080c0", "#a78bff", "#ffb45a"][i % 3]}"/>`); }
	skel(1490, 1060, 1, { reach: true }); s.push(`<g transform="rotate(156 1900 640)">`); skel(1900, 700, 0.62, { up: true, reach: true }); s.push(`</g><path d="M1890 480v40M1920 470v50M1860 500v30" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity="0.8"/>`);
	const tt = (a, b, t, z = 28) => s.push(`<text x="${a}" y="${b}" font-size="${z}" font-weight="700" text-anchor="middle" ${HALO}>${t}</text>`);
	s.push("</g>", `<rect x="50" y="110" width="2200" height="1040" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`); tt(360, 560, "The Witches' Camp", 34); tt(1130, 230, "The First Elf Town", 34); tt(1860, 190, "The Magic Race Track", 34); tt(1440, 520, "the light stops them", 24); tt(1860, 226, "the main road to the elves", 22); tt(1800, 660, "too slow", 22);
	fs.writeFileSync(path.join(__dirname, "../docs/east_view.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116">${s.join("\n")}</svg>`);
}
