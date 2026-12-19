// Draws docs/mob_fields_north.svg, mob_fields_west.svg and mob_fields_east.svg (GDD 48.22). North is up.
// The outlines are in mob_zones.js.   node tools/draw_mob_maps.js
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


const { FIELDS, outline } = require("./mob_zones.js"), w = JSON.parse(fs.readFileSync(path.join(__dirname, "world_shapes.json")));
const thin = (a, n) => a.filter((_, i) => i % n === 0), box = (x, y, dx, dy) => [[x, y], [x + dx, y], [x + dx, y + dy], [x, y + dy]];
const LAKE = [[32, 418], [76, 212], [278, 85], [553, 41], [794, 120], [1050, 190], [1220, 270], [1256, 380], [1208, 470], [1218, 560], [1196, 660], [1140, 740], [1040, 762], [838, 829], [510, 873], [290, 884], [106, 915], [-30, 900], [-160, 896], [-196, 866], [-192, 800], [-140, 730], [-60, 670], [6, 590], [30, 500]].map(([x, y]) => [x + 1060, y - 4130]);
const PEAK = [[712, 303], [667, 274], [669, 180], [720, 123], [850, 133], [889, 205], [857, 314], [818, 314], [792, 285], [732, 278]].map(p => [(p[0] - 453) * 3.6, (p[1] - 1937) * 3.6 - 225]);
const NEXT = [["Lake Sally", LAKE, "#5fa6cf"], ["Black Forest road", thin(w["Black Forest"], 5), "#54804f"], ["Mountain Start", thin(w["Mountain Start"], 3), "#93a574"], ["Mountain Drive", thin(w["Mountain Drive"], 5), "#a39e90"], ["Deep Black Forest", w.deep, "#47704a"], ["The Coven", w.coven, "#6f5f80"], ["Hunters Lodge", w["The Hunters Lodge"], "#6d9160"], ["The Mana Well", w["The Mana Well"], "#86b3c4"],
	["Goblin Forest", w.goblins, "#6f9a5c"], ["Smalltowne", w.town, "#b7cf8f"], ["The City", w.city, "#cfc08d"], ["Knights HQ", box(-880, -4880, 460, 460), "#8f9c8c"], ["King's Keep", [[180, -5340], [915, -5340], [938, -5268], [778, -4822], [180, -4822]], "#64885a"], ["Mountain Town", [[815, -5740], [860, -5900], [900, -6130], [1010, -6180], [1240, -6150], [1340, -6020], [1330, -5830], [1230, -5600]], "#b7ad9c"], ["Mountain Peak", PEAK, "#d5d8de"],
	["Subaru Mountain", box(2240, -5440, 420, 300), "#b98f8a"], ["Beach", box(-1210, -2720, 320, 340), "#efdca0"], ["Mermaid Waterfalls", box(-1330, -3420, 430, 300), "#8fc9c6"], ["Gnome Wizard", box(-230, -1930, 450, 300), "#a893c4"], ["Gnome Forest", box(240, -1930, 1680, 1230), "#5d9079"], ["Witches' Camp", box(230, -490, 410, 420), "#9c83a0"], ["Wizard Town", box(2150, -3800, 1250, 900), "#a585cb"], ["Tower of Bazel", box(1030, -2830, 960, 880), "#a998ba"], ["Dragonfields", box(2010, -2600, 1250, 950), "#a864a8"], ["Elves", box(1930, -1600, 680, 800), "#93c49b"], ["Magic race track", box(1090, -690, 1160, 560), "#9dbdd2"]];
const HQR = [[620, -4775], [430, -4745], [240, -4800], [100, -4930], [10, -4850], [-47, -4723], [-245, -4590], [-421, -4619]], WT = [[1262, -3174], [1429, -3078], [1717, -3064], [1915, -3157], [2160, -3220]];
const PATHS = [[w.road.map(p => [p[0], p[1]]).filter((_, i) => i % 6 === 0), 9, "#6b5138", "#a98458"], [w.mana_road.filter((_, i) => i % 3 === 0), 7, "#6b5138", "#a98458"], [smooth(HQR), 8, "#6b5138", "#b9a27c"], [smooth(WT), 8, "#6b5138", "#b9a27c"]];
// Little pictures of the mobs, about 34 px wide
const O = 'stroke="#1d1813" stroke-width="2" stroke-linejoin="round"', el = (x, y, a, b, c) => `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${c}" ${O}/>`, pa = (d, c, e = O) => `<path d="${d}" fill="${c}" ${e}/>`, ln = (d, c = "#1d1813", k = 2.5) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${k}" stroke-linecap="round"/>`, eye = (x, y, c = "#1d1813") => `<circle cx="${x}" cy="${y}" r="1.7" fill="${c}"/>`;
const legs = "M-9 5V13M-4 6V13M4 6V13M9 5V13", beast = (c, head, extra = "") => ln(legs, "#1d1813", 3.5) + el(0, 0, 13, 8, c) + el(14, -5, 6.5, 6, head) + eye(16, -6) + extra, folk = (c, skin, extra = "") => pa("M-7 13L-5 -2H5L7 13Z", c) + el(0, -8, 6.5, 6.5, skin) + eye(-2, -8) + eye(3, -8) + extra;
const PIC = {
	goat: () => beast("#efeae0", "#efeae0", ln("M12 -10Q6 -19 3 -9M16 -10Q11 -20 7 -12", "#7b6344", 3) + ln("M15 1V6", "#efeae0", 3)), wolf: () => beast("#8d939c", "#a7adb5", pa("M10 -9L11 -16L15 -10Z", "#6c727b") + pa("M19 -6L25 -3L19 -1Z", "#a7adb5") + ln("M-12 -2L-20 -7", "#8d939c", 5)),
	deer: () => beast("#b5834e", "#c2935e", ln("M12 -10L8 -20M10 -15L4 -17M15 -10L18 -20M17 -15L22 -17", "#6b4a28")), bear: () => ln(legs, "#1d1813", 5) + el(0, -1, 16, 11, "#6b4527") + el(15, -7, 8, 7.5, "#7d5330") + el(11, -14, 3, 3, "#6b4527") + el(18, -14, 3, 3, "#6b4527") + eye(17, -8) + el(21, -4, 3, 2.4, "#c9a27a"),
	boar: () => beast("#6f5238", "#7d5e42", ln("M18 -1L22 -7", "#f4ecd8", 3) + ln("M-8 -8L-5 -12L-2 -8L1 -12L4 -8", "#3b2a1a", 2.5)), unicorn: () => beast("#fbfaff", "#fbfaff", ln("M16 -11L22 -24", "#f2c14a", 3.5) + ln("M9 -11Q4 -6 6 1", "#e58fd0", 4) + ln("M-12 -2Q-20 0 -18 8", "#8fc7f0", 4) + ln("M15 -9L19 -8")),
	goose: () => ln("M-2 6V13M4 6V13", "#e08a2a", 3) + el(0, 1, 12, 8, "#fbfaf4") + ln("M9 -2Q12 -10 9 -15", "#1d1813", 8) + ln("M9 -2Q12 -10 9 -15", "#fbfaf4", 5) + pa("M11 -18L20 -15L11 -12Z", "#e08a2a") + ln("M9 -18L13 -17"), gull: () => ln("M0 6V13M5 6V13", "#e0a02a", 3) + el(1, 0, 13, 8, "#fbfaf4") + pa("M-14 -3Q-4 -9 6 -1Q-4 5 -14 -3Z", "#9aa4ae") + el(12, -8, 6, 5.5, "#fbfaf4") + pa("M17 -9L26 -6L17 -4Z", "#f0b52e") + eye(13, -9),
	spider: () => ln("M-6 0L-16 -8L-19 4M-6 3L-14 4L-16 13M6 0L16 -8L19 4M6 3L14 4L16 13", "#1d1813", 2.8) + el(0, 1, 9, 9, "#3b3140") + el(0, -8, 5.5, 5, "#4d4153") + eye(-2, -9, "#ff5040") + eye(2, -9, "#ff5040"), dummy: () => ln("M0 -2V14M-13 -3H13", "#8a5a30", 5) + el(0, 1, 7, 8, "#d9b25e") + el(0, -11, 6, 6, "#e6c67c") + ln("M-4 -13L-1 -10M-1 -13L-4 -10M2 -13L5 -10M5 -13L2 -10", "#1d1813", 1.6),
	kappa: () => pa("M-9 12Q-12 -4 0 -5Q12 -4 9 12Z", "#5c9a4f") + el(0, -8, 8, 7, "#7cb866") + el(0, -14, 6, 2.6, "#7fd0f2") + eye(-3, -8) + eye(3, -8) + pa("M-3 -5H3L0 -1Z", "#e8c14a"), goblin: () => folk("#7a5a36", "#79a84a", pa("M-6 -9L-15 -13L-6 -5Z", "#79a84a") + pa("M6 -9L15 -13L6 -5Z", "#79a84a")), orc: () => folk("#5a4632", "#5f8a4a", ln("M-3 -4V-8M3 -4V-8", "#fff", 2.4)),
	poacher: () => folk("#4f5d3a", "#e0b48c", pa("M-9 -11H9L5 -16H-5Z", "#6b4f2c") + ln("M9 10L14 -14", "#3a2a1a", 3)), apprentice: () => folk("#5f4fae", "#e6bd98", pa("M-9 -11H9L3 -26Z", "#5f4fae") + `<path d="M-13 6l2 -5l2 5l-2 4zM14 -4l2 -5l2 5l-2 4z" fill="#9fe0ff"/>`), pumpkin: () => ln("M-5 8L-8 14M5 8L8 14", "#4f7a2f", 3.5) + el(0, 0, 14, 10, "#e5821f") + ln("M-5 -8Q-8 0 -5 8M5 -8Q8 0 5 8", "#a8550f", 1.8) + ln("M0 -10L3 -16", "#4f7a2f", 4) + pa("M-8 -3L-3 -2L-6 1ZM8 -3L3 -2L6 1ZM-7 4L0 6L7 4L0 8Z", "#2a160a", ""),
	slug: () => pa("M-18 8Q-12 -8 2 -5Q10 -14 15 -6Q18 4 14 8Z", "#6fd0d8") + ln("M11 -9L9 -16M15 -8L17 -15", "#1d1813") + `<circle cx="-5" cy="1" r="2.5" fill="#d8ffff"/><circle cx="3" cy="2" r="2" fill="#d8ffff"/>`, golem: () => pa("M-13 13L-15 -3L-6 -8L7 -8L15 -2L13 13L5 13L3 5L-3 5L-5 13Z", "#8f8c94") + pa("M-6 -8L-4 -17L5 -17L7 -8Z", "#a5a2ab") + eye(-2, -12, "#7ff0ff") + eye(3, -12, "#7ff0ff") + ln("M-9 0L-4 4", "#5d7a48", 3), water: () => pa("M0 -17Q15 0 11 8Q6 14 0 13Q-6 14 -11 8Q-15 0 0 -17Z", "#58b4e6") + eye(-3, 0, "#fff") + eye(4, 0, "#fff") + el(1, 7, 3, 1.6, "#e08a2a") };
const pic = (k, x, y, s = 1, flip = 1) => `<g transform="translate(${X(x)} ${Y(y)}) scale(${s * flip} ${s})"><ellipse cx="0" cy="14" rx="15" ry="4" fill="#000" opacity="0.25"/>${PIC[k]()}</g>`;
// What grows there: colours of the field, of the land outside, and the small things on the grass
const pine = ["#2f5a3c", "#3a6a45", "#284f36"], leaf = ["#3c6b3f", "#4a7d48", "#2f5a36"], tuft = (x, y, c) => `<path d="M${X(x)} ${Y(y)}l-4 -9M${X(x)} ${Y(y)}v-11M${X(x)} ${Y(y)}l4 -9" stroke="${c}" stroke-width="2" fill="none"/>`, flower = (x, y, c) => `<circle cx="${X(x)}" cy="${Y(y)}" r="3.2" fill="${c}"/><circle cx="${X(x)}" cy="${Y(y)}" r="1.2" fill="#fff3b0"/>`;
const pick = a => a[Math.floor(rnd() * a.length)];
const STAR = (x, y, k, c) => `<path transform="translate(${X(x)} ${Y(y)}) scale(${k})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="${c}"/>`;
const LAND = {
	snow: { g: "#c9d0bd", s: ["#f2f5f8", "#dfe6e6", "#b3bfa0"], out: "#8d949c", edge: "rock", small: (x, y) => rnd() < 0.5 ? tuft(x, y, "#7f9168") : rock(x, y, 1.5 + rnd() * 2.5, "#a9adb3") },
	moor: { g: "#9a9a68", s: ["#a78ba0", "#8b8f5e", "#adab78"], out: "#6b7358", edge: "rock", small: (x, y) => rnd() < 0.6 ? flower(x, y, "#a56fa8") : tuft(x, y, "#6a6b3e") },
	park: { g: "#9cc070", s: ["#8bb262", "#aace80", "#93b868"], out: "#4f7a4c", edge: "tree", small: (x, y) => rnd() < 0.5 ? flower(x, y, pick(["#f2d24a", "#fff", "#d94f5c"])) : tuft(x, y, "#5f8a45") },
	rice: { g: "#8fb765", s: ["#a1c775", "#82ab5a"], out: "#6f9156", edge: "tree", small: (x, y) => tuft(x, y, "#5c8a38") },
	cliff: { g: "#b4bd82", s: ["#c5cb96", "#a4ae72"], out: "#9a948a", edge: "rock", small: (x, y) => rnd() < 0.6 ? tuft(x, y, "#7d8a4c") : rock(x, y, 1.5 + rnd() * 2, "#d2cec4") },
	forest: { g: "#7fa05c", s: ["#8fb06a", "#719250"], out: "#3d6340", edge: "tree", small: (x, y) => rnd() < 0.3 ? flower(x, y, "#d8d2f0") : tuft(x, y, "#4f7038") },
	web: { g: "#7a8a5a", s: ["#6b7a4e", "#8a9868"], out: "#37533a", edge: "tree", small: (x, y) => rnd() < 0.12 ? at(x, y, rnd() * 90, [0, 45, 90, 135].map(a => `<path transform="rotate(${a})" d="M-17 0H17" stroke="#fff" stroke-width="1.5" opacity="0.85"/>`).join("") + [6, 11, 16].map(r => `<circle r="${r}" fill="none" stroke="#fff" stroke-width="1.2" opacity="0.8"/>`).join("")) : tuft(x, y, "#4f5f38") },
	witch: { g: "#93935e", s: ["#85844f", "#a3a06a"], out: "#57604a", edge: "tree", small: (x, y) => rnd() < 0.35 ? circ(x, y, 1.6, "#e5821f", 'stroke="#1d1813" stroke-width="1.5"') : tuft(x, y, "#5f7a38") },
	meadow: { g: "#a9cf77", s: ["#b9dc88", "#98c067"], out: "#5c8a52", edge: "tree", small: (x, y) => rnd() < 0.5 ? flower(x, y, pick(["#fff", "#f2d24a", "#e88fb0"])) : tuft(x, y, "#6a9a48") },
	shore: { g: "#8fc0a0", s: ["#7fb3a8", "#a2cfa8"], out: "#6f9a7c", edge: "tree", small: (x, y) => rnd() < 0.3 ? circ(x, y, 4 + rnd() * 5, "#6fb8dc", 'opacity="0.7"') : tuft(x, y, "#4d8a70") },
	mana: { g: "#86bfa6", s: ["#76b3b0", "#99ccaa"], out: "#5f8f7c", edge: "tree", small: (x, y) => rnd() < 0.25 ? circ(x, y, 2.6, "#f0f4ff", INK) + circ(x, y, 1.6, "#6fd0f0") : rnd() < 0.5 ? flower(x, y, "#7fe0ff") : tuft(x, y, "#3f8a74") },
	stone: { g: "#a5a197", s: ["#b4afa6", "#948fa0"], out: "#7d7886", edge: "rock", small: (x, y) => rnd() < 0.6 ? rock(x, y, 2 + rnd() * 5, "#8f8c94") : tuft(x, y, "#6d7a55") },
	magic: { g: "#a5a6b8", s: ["#b6aecb", "#95a5a0"], out: "#77718c", edge: "rock", small: (x, y) => rnd() < 0.35 ? STAR(x, y, 1, "#f4f0ff") : tuft(x, y, "#6a7a68") },
	elf: { g: "#b3dba6", s: ["#c5e6bb", "#a3d0a6"], out: "#6fa283", edge: "tree", small: (x, y) => rnd() < 0.7 ? flower(x, y, pick(["#f5a8d4", "#b9a5f2", "#fff", "#8fd0f5"])) : tuft(x, y, "#6fae78") } };
// Per field: land, the mobs [picture, how many, size, level, groups], what stands there, and two lines of text
const G = [
	["snow", [["goat", 14, 1, "medium", 4], ["goat", 1, 1.7, "hard", 1]], "14 mountain goats and the Old Ram", "They ram you. Off a ledge, if they can."],
	["moor", [["wolf", 12, 1, "medium", 3], ["wolf", 2, 1.5, "hard", 1]], "12 wolves and 2 pack leaders", "Beat both leaders and the packs run off."],
	["park", [["deer", 10, 1, "friend", 3], ["poacher", 8, 1, "medium", 2]], "10 royal deer and 8 poachers", "The deer only run. The poachers shoot."],
	["park", [["dummy", 16, 1, "easy", 4], ["dummy", 1, 1.7, "medium", 1]], "16 loose training dummies and a big one", "Hit once too often. Now they hit back."],
	["rice", [["kappa", 12, 1, "medium", 4], ["kappa", 1, 1.6, "hard", 1]], "12 kappas and the Old Kappa", "Bow. They bow back, spill their water, and are weak."],
	["cliff", [["gull", 18, 1, "easy", 4], ["gull", 1, 1.7, "medium", 1]], "18 giant gulls and the Gull King", "They steal food from your bag. Beat them, get it back."],
	["web", [["spider", 12, 1, "medium", 4], ["spider", 1, 1.8, "hard", 1]], "12 giant spiders and a very big one", "Webs slow you down. Fire burns them away."],
	["forest", [["bear", 7, 1.1, "medium", 4], ["bear", 1, 1.9, "hard", 1]], "7 bears and the Sleeping Bear", "The big one sleeps. You can leave it that way."],
	["forest", [["goblin", 18, 1, "easy", 6], ["orc", 3, 1.35, "medium", 1]], "18 goblins and 3 orcs", "In packs of three, with piles of stolen things."],
	["forest", [["boar", 12, 1, "medium", 4], ["boar", 4, 1.6, "hard", 1]], "Boars and tuskers: already built", "The grounds round the Hunters Lodge. Nothing changes."],
	["witch", [["pumpkin", 14, 1, "medium", 4], ["pumpkin", 1, 1.9, "hard", 1]], "14 walking pumpkins and a giant one", "They look like normal pumpkins until you come close."],
	["meadow", [["goose", 12, 1, "easy", 4], ["goose", 1, 1.7, "medium", 1]], "12 angry geese and the Goose King", "The first field by Smalltowne. Easy, but humiliating."],
	["shore", [["water", 12, 1, "medium", 4], ["water", 3, 1.6, "hard", 1]], "Water elementals: on Lake Sally's map", "Small ones by the well, bigger ones further east."],
	["mana", [["slug", 14, 1, "medium", 4], ["slug", 1, 1.8, "hard", 1]], "14 glow slugs and a fat one", "They drank mana water. They shoot it back at you."],
	["stone", [["golem", 8, 1.1, "hard", 5]], "8 stone golems", "Just rocks, until you walk past."],
	["magic", [["apprentice", 12, 1, "medium", 5]], "12 lost apprentices", "They teleport, mostly to the wrong place."],
	["elf", [["unicorn", 8, 1.1, "hard", 3], ["unicorn", 1, 1.7, "hard", 1]], "8 unicorns and the Old Mare", "The elves say they're gentle. They aren't."] ];
const PW = 620, PH = 440;
function picture(i) {
	const f = FIELDS[i], [land, mobs] = G[i], L = LAND[land], F0 = outline(f), xs = F0.map(p => p[0]), ys = F0.map(p => p[1]); let x0 = Math.min(...xs) - 55, x1 = Math.max(...xs) + 55, y0 = Math.min(...ys) - 55, y1 = Math.max(...ys) + 55;
	const s = Math.min(PW / (x1 - x0), PH / (y1 - y0)); { const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2; x0 = cx - PW / s / 2; x1 = cx + PW / s / 2; y0 = cy - PH / s / 2; y1 = cy + PH / s / 2; }
	start(s, x1 - x0, y1 - y0, 101 + i * 37); const T = p => p.map(([x, y]) => [x - x0, y - y0]), F = T(F0);
	const near2 = [...FIELDS.slice(0, G.length).filter(q => q !== f).map(q => [q.name, outline(q), LAND[G[FIELDS.indexOf(q)][0]].g]), ...NEXT].map(([n, a, c]) => [n, T(a), c]).filter(([, a]) => a.some(([x, y]) => x > -300 && y > -300 && x < WM + 300 && y < HM + 300) || inside(a, WM / 2, HM / 2) || [[0, 0], [WM, 0], [WM, HM], [0, HM]].some(p => inside(a, ...p)));
	const built = (x, y) => near2.some(([, a]) => inside(a, x, y)), sea = x => x + x0 < -1085, u = 1 / s, way2 = PATHS.map(p => T(p[0])), road2 = (x, y, m) => way2.some(p => near(p, x, y) < m);
	ground(L.out, [L.out]);
	if (x0 < -1085) put(`<rect x="${MX}" y="${MY}" width="${X(-1085 - x0) - MX}" height="${HM * S}" fill="#a9cbd6"/>`);
	put(`<path d="${shape(F)}" fill="${L.g}"/>`, `<clipPath id="f"><path d="${shape(F)}"/></clipPath><g clip-path="url(#f)">`);
	for (let k = 0; k < 70; k++) put(blob(rnd() * WM, rnd() * HM, (14 + rnd() * 30) * u, pick(L.s), 0.2, 'opacity="0.55"'));
	if (land === "rice") for (let a = 0; a < WM; a += 46) for (let b = (a / 46 % 2) * 14 - 10; b < HM; b += 32) put(rect(a + 22, b + 15, 41, 27, 2, ["#7fc0cf", "#93cbb8", "#88b85f"][Math.floor(rnd() * 3)], 'stroke="#6f8f48" stroke-width="3"'));
	put("</g>");
	for (const [, a, c] of near2) put(`<path d="${shape(a)}" fill="${c}" stroke="#2b2116" stroke-width="2" stroke-opacity="0.5"/>`);
	PATHS.forEach(([, q, d, l], k) => { if (way2[k].some(([x, y]) => x > -60 && y > -60 && x < WM + 60 && y < HM + 60)) put(wide(way2[k], q + 3, d), wide(way2[k], q, l)); });
	// The land outside: trees or rocks, so you can only walk in where it's open
	const step = 17 * u, spots = []; for (let x = 0; x < WM + step; x += step) for (let y = 0; y < HM + step; y += step) { const a = x + (rnd() - 0.5) * step, b = y + (rnd() - 0.5) * step; if (!inside(F, a, b) && !built(a, b) && !sea(a) && !road2(a, b, 12)) { if (near([...F, F[0]], a, b) < 70 * u || rnd() < 0.55) spots.push([a, b]); } }
	for (const [a, b] of spots) put(L.edge === "rock" && rnd() < 0.85 ? rock(a, b, (7 + rnd() * 7) * u, pick(land === "snow" ? ["#8f959c", "#a5abb2", "#e6ebf0"] : ["#a39d92", "#8a857c", "#b5b0a4"])) : tree(a, b, (7 + rnd() * 6) * u, land === "snow" ? pine : leaf));
	// The mobs' spots, spread over the field
	const free = (x, y, m) => inside(F, x, y) && !built(x, y) && near([...F, F[0]], x, y) > m * u && !road2(x, y, 10 + m * u * 0.6), all = []; for (let k = 0; k < 2500; k++) { const p = [rnd() * WM, rnd() * HM]; if (free(...p, 24)) all.push(p); } if (all.length < 8) for (let k = 0; k < 4000; k++) { const p = [rnd() * WM, rnd() * HM]; if (free(...p, 13)) all.push(p); }
	for (let k = 0; k < 260; k++) { const x = rnd() * WM, y = rnd() * HM; if (free(x, y, 6)) put(L.small(x, y)); }
	const used = [], doors = T(f.doors), far = p => Math.min(1e9, ...used.map(q => Math.hypot(p[0] - q[0], p[1] - q[1]))), dr = p => Math.min(1e9, ...doors.map(q => Math.hypot(p[0] - q[0], p[1] - q[1]))), next = big => { const p = all.reduce((b, p) => { const v = Math.min(far(p), 150 * u) + Math.min(dr(p), big ? 1e9 : 90 * u) * (big ? 0.4 : 0.5); return v > b[0] ? [v, p] : b; }, [-1, all[0]])[1]; used.push(p); return p; };
	const badges = []; for (const [k, n, size, level, groups] of [...mobs].sort((a, b) => b[2] - a[2])) for (let g = 0; g < groups; g++) { const m = Math.floor(n / groups) + (g < n % groups ? 1 : 0), p = next(size > 1.4), show = Math.min(m, 5);
		for (let q = 0; q < show; q++) { const a = q / show * 6.283 + g, r = show > 1 ? 21 * u * Math.max(1, size * 0.9) : 0; let x = p[0] + Math.cos(a) * r, y = p[1] + Math.sin(a) * r * 0.75; if (!inside(F, x, y) || built(x, y)) [x, y] = [p[0] + (rnd() - 0.5) * 12 * u, p[1] + (rnd() - 0.5) * 12 * u]; put(pic(k, x, y, size * 0.8, rnd() < 0.5 ? -1 : 1)); } badges.push([p[0], p[1] - (show > 1 ? 2 : 22 * size) * u, m, level]); }
	for (const b of badges) put(`<g transform="translate(${X(b[0])} ${Y(b[1])})"><circle r="12" fill="${LEVEL[b[3]]}" stroke="#fff" stroke-width="2.5"/><text y="5" font-size="14" font-weight="700" fill="#fff" text-anchor="middle">${b[2]}</text></g>`);
	// Names of what's next to it, in the middle of the part you see
	for (const [n, a] of near2) { const q = []; for (let x = 6; x < WM; x += WM / 50) for (let y = 6; y < HM; y += HM / 36) if (inside(a, x, y) && x > (n.length * 4.8 + 8) * u && x < WM - (n.length * 4.8 + 8) * u && y > 22 * u && y < HM - 14 * u && !near2.some(([m, b], j) => j > near2.findIndex(z => z[0] === n) && inside(b, x, y))) q.push([x, y]); if (q.length < 12) continue;
		const cx = q.reduce((t, p) => t + p[0], 0) / q.length, cy = q.reduce((t, p) => t + p[1], 0) / q.length, p = q.reduce((b, p) => Math.hypot(p[0] - cx, p[1] - cy) < Math.hypot(b[0] - cx, b[1] - cy) ? p : b); put(`<text x="${X(p[0])}" y="${Y(p[1])}" font-size="17" font-weight="700" fill="#3a2c20" text-anchor="middle" ${HALO}>${n}</text>`); }
	put("</g>", `<rect x="${MX}" y="${MY}" width="${PW}" height="${PH}" rx="26" fill="none" stroke="#2b2116" stroke-width="4"/>`, `<g transform="translate(${MX + PW - 24 - 100 * s} ${MY + PH - 18})"><path d="M0 0H${100 * s}M0 -6V6M${100 * s} -6V6" stroke="#fff8e6" stroke-width="7"/><path d="M0 0H${100 * s}M0 -6V6M${100 * s} -6V6" stroke="#2b2116" stroke-width="3"/><text x="${50 * s}" y="-9" font-size="13" text-anchor="middle" ${HALO}>100 m</text></g>`);
	return o.join("\n").replace(/id="m"/, `id="m${i}"`).replace("url(#m)", `url(#m${i})`).replace(/id="f"/, `id="f${i}"`).replace("url(#f)", `url(#f${i})`).replace('rx="46"', 'rx="26"');
}
function sheet(file, title, list) {
	const cols = 3, rows = Math.ceil(list.length / cols), CW = PW + 40, CH = PH + 116, TW = cols * CW + 60, TH = 120 + rows * CH + 20; let s = "";
	list.forEach((i, k) => { const x = 50 + (k % cols) * CW, y = 120 + Math.floor(k / cols) * CH, t = G[i]; s += `<svg x="${x - 4}" y="${y - 4}" width="${PW + 8}" height="${PH + 8}" viewBox="${MX - 4} ${MY - 4} ${PW + 8} ${PH + 8}">${picture(i)}</svg><circle cx="${x + 16}" cy="${y + PH + 28}" r="15" fill="#a3221f"/><text x="${x + 16}" y="${y + PH + 34}" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${FIELDS[i].id}</text><text x="${x + 42}" y="${y + PH + 36}" font-size="24" font-weight="700">${FIELDS[i].name}</text><text x="${x + 2}" y="${y + PH + 62}" font-size="17" font-weight="600">${t[2]}</text><text x="${x + 2}" y="${y + PH + 84}" font-size="16" fill="#5c4d3c">${t[3]}</text>`; });
	const kx = list.length % 3 ? 50 + (list.length % 3) * CW + 30 : 0, ky = 120 + (rows - 1) * CH + 60;
	s += `<text x="${kx}" y="${ky}" font-size="22" font-weight="700">What the colours mean</text>` + [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"], ["friend", "Harmless"]].map(([l, t], j) => `<circle cx="${kx + 16}" cy="${ky + 36 + j * 38}" r="13" fill="${LEVEL[l]}" stroke="#fff" stroke-width="2.5"/><text x="${kx + 44}" y="${ky + 42 + j * 38}" font-size="18">${t}</text>`).join("") + `<text x="${kx}" y="${ky + 210}" font-size="18">The number is how many. North is up.</text><text x="${kx}" y="${ky + 238}" font-size="18">No roads: you walk in where the trees or rocks stop.</text>`;
	fs.writeFileSync(path.join(__dirname, "../docs/" + file), `<svg xmlns="http://www.w3.org/2000/svg" width="${TW}" height="${TH}" viewBox="0 0 ${TW} ${TH}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${TW}" height="${TH}" fill="#f2e8d0"/><text x="50" y="74" font-size="46" font-weight="900" font-family="Segoe UI Black, Segoe UI, Arial">${title}</text>${s}</svg>`); console.log(file, TW, TH);
}
sheet("mob_fields_north.svg", "Mob fields: the north", [0, 1, 2, 3, 4]); sheet("mob_fields_west.svg", "Mob fields: the coast and the Black Forest", [5, 6, 7, 8, 9, 10, 11]); sheet("mob_fields_east.svg", "Mob fields: the Mana Well, the Tower and the elves", [12, 13, 14, 15, 16]);
