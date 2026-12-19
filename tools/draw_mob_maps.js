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
const CN = w.city.reduce((a, p) => p[1] < a[1] ? p : a), CE = w.city.reduce((a, p) => p[0] > a[0] ? p : a), CL = Math.hypot(CE[0] - CN[0], CE[1] - CN[1]), AT = (t, h) => [CN[0] + (CE[0] - CN[0]) * t + (CE[1] - CN[1]) / CL * h, CN[1] + (CE[1] - CN[1]) * t - (CE[0] - CN[0]) / CL * h], OFF = (a, b) => [AT(a, 0), AT(a + 0.02, 440), AT(b, 440), AT(b, 0)];  // the City's north side
const NEXT = [["Lake Sally", LAKE, "#5fa6cf"], ["Black Forest road", thin(w["Black Forest"], 5), "#54804f"], ["Mountain Start", thin(w["Mountain Start"], 3), "#93a574"], ["Mountain Drive", thin(w["Mountain Drive"], 5), "#a39e90"], ["Deep Black Forest", w.deep, "#47704a"], ["The Coven", w.coven, "#6f5f80"], ["Hunters Lodge", w["The Hunters Lodge"], "#6d9160"], ["The Mana Well", w["The Mana Well"], "#86b3c4"],
	["Goblin Forest", w.goblins, "#6f9a5c"], ["Smalltowne", w.town, "#b7cf8f"], ["The City", w.city, "#cfc08d"], ["Knights HQ", box(-880, -4880, 460, 460), "#8f9c8c"], ["King's Keep", [[180, -5340], [915, -5340], [938, -5268], [778, -4822], [180, -4822]], "#64885a"], ["Mountain Town", [[815, -5740], [860, -5900], [900, -6130], [1010, -6180], [1240, -6150], [1340, -6020], [1330, -5830], [1230, -5600]], "#b7ad9c"], ["Mountain Peak", PEAK, "#d5d8de"],
	["Subaru Mountain", box(2240, -5440, 420, 300), "#b98f8a"], ["Beach", box(-1210, -2720, 320, 340), "#efdca0"], ["Mermaid Waterfalls", box(-1330, -3420, 430, 300), "#8fc9c6"], ["Gnome Wizard", box(-230, -1930, 450, 300), "#a893c4"], ["Gnome Forest", box(240, -1930, 1680, 1230), "#5d9079"], ["Witches' Camp", box(230, -490, 410, 420), "#9c83a0"], ["Wizard Town", box(2150, -3800, 1250, 900), "#a585cb"], ["Tower of Bazel", box(1030, -2830, 960, 880), "#a998ba"], ["Dragonfields", box(2010, -2600, 1250, 950), "#a864a8"], ["Elves", box(1930, -1600, 680, 800), "#93c49b"], ["Magic race track", box(1090, -690, 1160, 560), "#9dbdd2"], ["First Elf Town", box(640, -490, 430, 420), "#86a67a"], ["Starting Crater", box(-45, 145, 330, 320), "#a58c66"], ["Orc Camps", w.orcs, "#a39684"], ["Mud Swamps", box(-510, 387, 460, 420), "#8d8a6a"], ["Beetleham", box(3230, -560, 970, 510), "#d9cf9c"], ["Automan Desert", box(2900, -5430, 1600, 1100), "#e0b46c"], ["Templar HQ", box(3060, -6230, 600, 480), "#b59a92"], ["Subadoo", box(2200, -4950, 500, 390), "#d3a39c"], ["South Farms", [[1410, -4810], [2050, -4810], [2170, -4740], [2188, -4530], [2270, -4500], [2610, -4490], [2625, -4270], [2610, -4040], [2430, -4040], [2330, -4115], [2150, -4082], [1970, -4060], [1670, -4110], [1510, -4100], [1380, -4190], [1320, -4330], [1262, -4390]], "#cfc487"], ["City Outskirts", OFF(0, 0.56), "#c9bf8c"], ["East Farms", [AT(0.56, 0), AT(0.56, 440), AT(1.14, 390), AT(1, 0)], "#d3c987"]];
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
	mole: () => pa("M-17 13Q-10 4 0 4Q10 4 17 13Z", "#7a5a3c") + pa("M-9 9Q-11 -13 0 -13Q11 -13 9 9Z", "#5a4d52") + el(0, -6, 4, 3, "#e8a0a8") + eye(-4, -9) + eye(4, -9) + ln("M-9 4L-15 0M-9 6L-16 5M9 4L15 0M9 6L16 5", "#f0e4cc", 2.6), cloud: () => pa("M-13 3Q-20 -6 -10 -9Q-6 -19 3 -14Q14 -17 14 -7Q21 -1 12 3Z", "#6d7688") + pa("M-2 3L-6 10L0 9L-3 17L7 7L1 8L4 3Z", "#ffd83d") + eye(-4, -5, "#fff") + eye(4, -5, "#fff"),
	scrap: () => `<rect x="-9" y="-5" width="18" height="13" fill="#8a7a6a" ${O}/><rect x="-6" y="-16" width="12" height="10" fill="#a8654a" ${O}/>` + ln("M-9 -2L-17 5M9 -2L17 -9", "#5f6a78", 4.5) + ln("M-5 8V13M5 8V13", "#1d1813", 4) + eye(-2, -11, "#ffdc5a") + eye(3, -11, "#ffdc5a"), failed: () => folk("#8d93a3", "#aab0bf", ln("M-5 -8H5", "#1d1813", 3) + ln("M0 -15Q8 -20 11 -13", "#c8322f", 3.5) + pa("M-16 -2H-6V6L-11 11L-16 6Z", "#3f63a8") + ln("M9 8L17 1L14 -3", "#dfe3ea", 3)),
	cow: () => beast("#f2efe8", "#e2d4e6", pa("M-8 -5Q-3 -8 -1 -3Q-4 2 -8 -1Z", "#4b3a52", "") + el(13, -13, 5.5, 5, "#e2d4e6") + eye(15, -14, "#b04fd0") + ln("M9 -17L7 -21M17 -17L19 -21", "#efe6cf", 3) + `<circle cx="2" cy="9" r="3" fill="#c96be8"/>`), umbrella: () => pa("M-15 -1Q0 -22 15 -1Q10 -4 5 -1Q0 -4 -5 -1Q-10 -4 -15 -1Z", "#b5384a") + ln("M0 -2V13", "#7a5230", 4) + el(0, -7, 4.5, 3.8, "#fff") + eye(0, -7) + pa("M-3 0H3Q7 5 4 10Q0 7 -3 0Z", "#f08fa0"),
	worm: () => pa("M-18 13Q-12 7 0 8Q12 7 18 13Z", "#c9a05a") + pa("M-8 10Q-12 -14 4 -16Q15 -14 12 -4Q4 -8 7 10Z", "#c98a72") + el(11, -9, 5, 6, "#5a2430") + ln("M8 -13L10 -10M14 -13L12 -10M8 -5L10 -8M14 -5L12 -8", "#fff", 1.8) + ln("M-8 2H6M-7 -5H4", "#8f5a48", 1.6), templar: () => folk("#26458f", "#e0b48c", pa("M-7 -8Q-7 -17 0 -17Q7 -17 7 -8L4 -11H-4Z", "#c9ccd4") + ln("M-3 2H3M0 -1V9", "#d9a83a", 2.6) + ln("M9 9L15 -8", "#c9ccd4", 3)),
	vulture: () => ln("M-3 6V13M4 6V13", "#d9a83a", 3) + pa("M-15 8Q-13 -12 2 -9Q12 -6 9 6Z", "#4b3d3a") + el(6, -6, 6, 3.5, "#efe9dc") + el(10, -13, 4.5, 4.5, "#e0909a") + pa("M13 -14L21 -11L14 -9Z", "#d9a83a") + eye(10, -14), book: () => pa("M0 -4L-17 -10V6L0 11Z", "#7b3fb0") + pa("M0 -4L17 -10V6L0 11Z", "#8d52c4") + pa("M0 -3L-14 -8V3L0 8L14 3V-8Z", "#f7f0d8") + eye(-6, -2) + eye(6, -2) + ln("M-7 4L-4 2L-1 5L2 2L5 5L7 3", "#1d1813", 2),
	fish: () => ln("M-4 5L-6 13H-2M5 5L6 13H10", "#d98a3a", 3) + pa("M-11 0L-20 -8V8Z", "#5f93b5") + el(1, -1, 14, 8, "#7fb3d1") + eye(8, -3) + ln("M12 2Q9 4 7 2", "#1d1813", 2), kart: () => `<rect x="-14" y="-4" width="28" height="9" rx="3" fill="#d8403a" ${O}/><rect x="-16" y="-10" width="5" height="8" fill="#2b2b30" ${O}/>` + el(-9, 7, 5, 5, "#222") + el(9, 7, 5, 5, "#222") + ln("M4 -4L8 -10", "#1d1813", 2.5) + `<circle cx="0" cy="0" r="3.5" fill="#fff"/><path d="M-22 -2H-29M-22 3H-27" stroke="#fff" stroke-width="2"/>`,
	imp: () => ln("M6 8Q18 10 16 0", "#1d1813", 2.6) + folk("#7a2340", "#c43a4a", ln("M-4 -14L-7 -20M4 -14L7 -20", "#2e1a22", 3)), slime: () => pa("M-13 10Q-15 -8 0 -9Q15 -8 13 10Z", "#ffd27a") + pa("M0 -20L2 -14L8 -13L3 -10L5 -4L0 -8L-5 -4L-3 -10L-8 -13L-2 -14Z", "#fff0b0") + eye(-4, 2) + eye(4, 2) + ln("M-2 6Q0 8 2 6", "#1d1813", 1.8), broom: () => ln("M-3 -20L2 2", "#7a5230", 4.5) + pa("M-4 2L7 0L13 13H-8Z", "#d9b25e") + ln("M-4 5L9 4", "#8f2f3c", 3) + eye(0, 8) + eye(6, 8), jelly: () => ln("M-8 -2Q-11 5 -7 11M-2 -2Q-5 6 -1 13M4 -2Q1 6 5 12M9 -2Q7 5 11 10", "#d98ad0", 2.8) + pa("M-14 -1Q-13 -17 0 -17Q13 -17 14 -1Q7 -4 0 -1Q-7 -4 -14 -1Z", "#eaa9e2") + eye(-4, -8) + eye(4, -8),
	rider: () => beast("#e8a0a0", "#f0b4b4", el(20, -4, 2.8, 2.6, "#d98080") + pa("M-6 -5L-5 -14H3L4 -5Z", "#7a5a36") + el(-1, -18, 5, 5, "#79a84a") + pa("M-6 -19L-12 -22L-5 -16Z", "#79a84a") + pa("M4 -19L10 -22L3 -16Z", "#79a84a") + eye(1, -19)),
	yeti: () => pa("M-12 13L-15 -2Q-13 -13 0 -14Q13 -13 15 -2L12 13L4 13L2 7L-2 7L-4 13Z", "#f4f7fb") + el(0, -8, 7, 6, "#9db8d6") + eye(-2, -9) + eye(3, -9) + ln("M-3 -5H3", "#fff", 2), bull: () => beast("#4a3328", "#5b4032", ln("M10 -10Q6 -16 11 -19M18 -10Q23 -15 19 -19", "#efe6cf", 3) + `<circle cx="19" cy="-2" r="2.6" fill="none" stroke="#e3b23c" stroke-width="2"/>`),
	lizard: () => ln("M-8 4L-12 11M6 4L9 11", "#1d1813", 3.5) + ln("M-8 2Q-18 2 -21 -6", "#1d1813", 8) + ln("M-8 2Q-18 2 -21 -6", "#8d9a6a", 5) + el(0, 1, 12, 6, "#8d9a6a") + el(14, -3, 7, 5, "#9dab78") + eye(16, -5), fox: () => ln("M-11 -1Q-20 -2 -21 -11", "#1d1813", 10) + ln("M-11 -1Q-20 -2 -21 -11", "#e07b30", 7) + beast("#e07b30", "#e88a42", pa("M9 -9L9 -17L14 -11Z", "#e07b30") + pa("M19 -5L25 -2L18 0Z", "#fff")),
	monkey: () => ln("M-8 8Q-20 8 -16 -4", "#7a5230", 3.5) + pa("M-8 13L-7 -2H7L8 13Z", "#7a5230") + el(-8, -9, 3.5, 3.5, "#d9b48a") + el(8, -9, 3.5, 3.5, "#d9b48a") + el(0, -8, 8, 7.5, "#7a5230") + el(0, -6, 5, 5, "#e3c29b") + eye(-2, -8) + eye(2, -8), scorpion: () => ln("M-8 4L-13 11M-2 5L-4 12M4 5L6 12", "#1d1813", 2.6) + ln("M-10 0Q-22 -8 -12 -17L-5 -15", "#1d1813", 7) + ln("M-10 0Q-22 -8 -12 -17L-5 -15", "#b5562a", 4) + el(0, 1, 12, 6, "#b5562a") + el(17, -5, 5, 4, "#c9683a") + el(17, 5, 5, 4, "#c9683a") + eye(9, -1),
	gargoyle: () => pa("M-4 -4L-21 -14L-17 4L-6 5ZM4 -4L21 -14L17 4L6 5Z", "#6d6a80") + pa("M-8 13L-7 -4H7L8 13Z", "#8a879c") + el(0, -9, 7, 6.5, "#9a97ac") + ln("M-5 -14L-8 -19M5 -14L8 -19", "#4a4760", 3) + eye(-3, -9, "#ffdc5a") + eye(3, -9, "#ffdc5a"), ember: () => pa("M0 -19Q4 -10 10 -8Q15 4 8 11Q0 15 -8 11Q-15 4 -9 -6Q-5 -4 -5 -9Q-4 -14 0 -19Z", "#f0692a") + pa("M0 -6Q8 2 4 9Q0 11 -4 9Q-8 3 0 -6Z", "#ffd04a", "") + eye(-3, 3) + eye(4, 3),
	mushroom: () => pa("M-6 13L-5 -1H5L6 13Z", "#f0e4cc") + pa("M-15 0Q-13 -16 0 -16Q13 -16 15 0Z", "#b5485f") + `<circle cx="-6" cy="-8" r="2.6" fill="#fff"/><circle cx="4" cy="-11" r="2.2" fill="#fff"/><circle cx="9" cy="-4" r="2" fill="#fff"/>` + eye(-2, 5) + eye(3, 5), frog: () => el(-9, 8, 7, 5, "#4c8f3e") + el(9, 8, 7, 5, "#4c8f3e") + el(0, 2, 13, 10, "#62ad4d") + el(-6, -8, 4, 4, "#f3f0c8") + el(6, -8, 4, 4, "#f3f0c8") + eye(-6, -8) + eye(6, -8) + ln("M-7 3Q0 8 7 3", "#1d1813", 2),
	troll: () => pa("M-12 13L-16 0L-9 -9H9L16 0L12 13H4L2 6H-2L-4 13Z", "#6f8a78") + el(0, -10, 7, 6.5, "#86a38e") + el(3, -8, 3, 2.6, "#a9c2ae") + eye(-3, -12) + eye(2, -13) + ln("M17 10L20 -12", "#6b4526", 6), bee: () => `<ellipse cx="-3" cy="-12" rx="5" ry="8" fill="#e6f4ff" opacity="0.9" ${O}/><ellipse cx="5" cy="-12" rx="5" ry="8" fill="#e6f4ff" opacity="0.9" ${O}/>` + el(0, 0, 13, 8.5, "#f4c22e") + ln("M-5 -7V7M1 -8V8", "#1d1813", 4) + ln("M-13 0L-19 1", "#1d1813", 2.5) + eye(9, -2),
	beetle: () => ln("M-8 5L-12 12M0 6V13M8 5L12 12", "#1d1813", 3) + pa("M-14 5Q-13 -13 1 -13Q13 -12 13 5Z", "#3d6fb5") + ln("M0 -13V5", "#1d1813", 2) + el(15, 0, 6, 5.5, "#2c4f82") + ln("M18 -4L23 -11", "#1d1813", 3) + eye(17, -1, "#fff"), ghost: () => pa("M-10 13L-10 -5Q-9 -17 0 -17Q9 -17 10 -5L10 13L5 8L0 13L-5 8Z", "#dff3ea") + pa("M-10 -8L-17 -12L-9 -3ZM10 -8L17 -12L9 -3Z", "#dff3ea") + eye(-3, -7) + eye(4, -7) + el(0, -1, 2, 3, "#1d1813"),
	warbeast: () => ln(legs, "#1d1813", 5) + el(0, -1, 16, 10, "#5f4a56") + ln("M-10 -10L-7 -16L-3 -10L1 -17L5 -10", "#2e222a", 3) + el(16, -5, 8, 7, "#735a68") + ln("M12 -11L9 -19M20 -11L24 -18", "#efe6cf", 3.5) + eye(18, -7, "#ff5040") + ln("M20 0L23 -4", "#fff", 2.6), croc: () => ln("M-10 5L-12 11M6 5L8 11", "#1d1813", 4) + pa("M-24 4Q-14 -7 4 -6L10 -8L14 -5L27 -2L27 3L8 7H-8Z", "#5f7a45") + ln("M13 2L15 5L17 2L19 5L21 2L23 5L25 2", "#fff", 1.6) + eye(11, -6, "#ffdc5a"), crab: () => ln("M-9 6L-15 12M-4 7L-6 13M4 7L6 13M9 6L15 12", "#1d1813", 2.8) + el(-16, -3, 5, 4, "#d8573a") + el(16, -3, 5, 4, "#d8573a") + el(0, 4, 12, 6, "#d8573a") + pa("M-13 2L-10 -11H8L13 2Z", "#2f5fc0") + pa("M-7 -2L-5 -8H4L6 -2Z", "#cfe6f5") + eye(-3, 5) + eye(4, 5),
	slug: () => pa("M-18 8Q-12 -8 2 -5Q10 -14 15 -6Q18 4 14 8Z", "#6fd0d8") + ln("M11 -9L9 -16M15 -8L17 -15", "#1d1813") + `<circle cx="-5" cy="1" r="2.5" fill="#d8ffff"/><circle cx="3" cy="2" r="2" fill="#d8ffff"/>`, golem: () => pa("M-13 13L-15 -3L-6 -8L7 -8L15 -2L13 13L5 13L3 5L-3 5L-5 13Z", "#8f8c94") + pa("M-6 -8L-4 -17L5 -17L7 -8Z", "#a5a2ab") + eye(-2, -12, "#7ff0ff") + eye(3, -12, "#7ff0ff") + ln("M-9 0L-4 4", "#5d7a48", 3), water: () => pa("M0 -17Q15 0 11 8Q6 14 0 13Q-6 14 -11 8Q-15 0 0 -17Z", "#58b4e6") + eye(-3, 0, "#fff") + eye(4, 0, "#fff") + el(1, 7, 3, 1.6, "#e08a2a") };
const pic = (k, x, y, s = 1, flip = 1) => `<g transform="translate(${X(x)} ${Y(y)}) scale(${s * flip} ${s})"><ellipse cx="0" cy="14" rx="15" ry="4" fill="#000" opacity="0.25"/>${PIC[k]()}</g>`;
// What grows there: colours of the field, of the land outside, and the small things on the grass
const pine = ["#2f5a3c", "#3a6a45", "#284f36"], leaf = ["#3c6b3f", "#4a7d48", "#2f5a36"], tuft = (x, y, c) => `<path d="M${X(x)} ${Y(y)}l-4 -9M${X(x)} ${Y(y)}v-11M${X(x)} ${Y(y)}l4 -9" stroke="${c}" stroke-width="2" fill="none"/>`, flower = (x, y, c) => `<circle cx="${X(x)}" cy="${Y(y)}" r="3.2" fill="${c}"/><circle cx="${X(x)}" cy="${Y(y)}" r="1.2" fill="#fff3b0"/>`;
const pick = a => a[Math.floor(rnd() * a.length)];
const STAR = (x, y, k, c) => `<path transform="translate(${X(x)} ${Y(y)}) scale(${k})" d="M0 -9L1.6 -1.6L9 0L1.6 1.6L0 9L-1.6 1.6L-9 0L-1.6 -1.6Z" fill="${c}"/>`;
const LAND = {
	taint: { g: "#8f9a6a", s: ["#9c83a0", "#a3a86f", "#7f8a5c"], out: "#5c5a58", edge: "tree", small: (x, y) => rnd() < 0.3 ? circ(x, y, 2 + rnd() * 4, "#b04fd0", 'opacity="0.6"') : tuft(x, y, "#5a6138") },
	desert: { g: "#e2c078", s: ["#ecd093", "#d3ae66"], out: "#b8925a", edge: "rock", small: (x, y) => rnd() < 0.3 ? tuft(x, y, "#8f8a4a") : rock(x, y, 1.5 + rnd() * 2.5, "#c9a263") }, sand: { g: "#ead7a0", s: ["#f2e3b5", "#dfc98d"], out: "#8f9a72", edge: "rock", small: (x, y) => rnd() < 0.5 ? rect(x, y, 5, 2.6, rnd() * 90, pick(["#7d8794", "#a3573a", "#5f6a78"])) : tuft(x, y, "#9a9a5a") },
	night: { g: "#6f6a94", s: ["#7f7aa8", "#615c84"], out: "#45405f", edge: "rock", small: (x, y) => rnd() < 0.3 ? STAR(x, y, 0.8, "#e8e4ff") : tuft(x, y, "#454a6a") }, scorch: { g: "#7a5f58", s: ["#8a6d62", "#694f4a"], out: "#4f3f3f", edge: "rock", small: (x, y) => rnd() < 0.4 ? circ(x, y, 1.5 + rnd() * 2.5, "#ff8c2a", 'opacity="0.8"') : rock(x, y, 1.5 + rnd() * 3, "#4a3a38") },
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
const SMALL = {
	R: ["snow",[["mole",10,1,"medium",4],["mole",1,1.7,"hard",1]],"10 mine moles and a big one","They dug out of the mine. They come up right under you."],
	S: ["park",[["bull",8,1.1,"medium",3],["bull",1,1.7,"hard",1]],"8 bulls and Big Bertus","Escaped from the City market. Don't come in a red car."],
	T: ["cliff",[["lizard",10,1,"medium",4],["lizard",1,1.8,"hard",1]],"10 rock lizards and a huge one","They drop their tail and run. The tail fights on."],
	U: ["meadow",[["fox",12,1,"easy",4]],"12 foxes","They stole the farms' chickens. Bring one back."],
	V: ["forest",[["monkey",14,1,"easy",4],["monkey",1,1.6,"medium",1]],"14 monkeys and the Old Monkey","They throw fruit. Block it and you can eat it."],
	W: ["desert",[["scorpion",12,1,"medium",4],["scorpion",1,1.8,"hard",1]],"12 scorpions and a giant one","Poison. Stay away from the tail."],
	X: ["night",[["gargoyle",8,1.1,"hard",5]],"8 gargoyles","They only move when you don't look."],
	Y: ["scorch",[["ember",10,1,"hard",4],["ember",1,1.7,"hard",1]],"10 fire elementals and a big one","Born from dragon fire. Dodge long enough and they burn out."],
	Z: ["forest",[["mushroom",16,1,"easy",4],["mushroom",1,1.8,"medium",1]],"16 angry mushrooms and a fat one","Their dust makes you sneeze."],
	AA: ["shore",[["frog",12,1,"medium",4],["frog",1,1.8,"hard",1]],"12 giant frogs and the Frog King","Grown huge on mana water. Their tongue pulls you in."],
	AB: ["stone",[["troll",3,1.6,"hard",3]],"3 trolls","Slow, and very strong. Behind the frogs."],
	AC: ["elf",[["bee",16,1,"easy",4],["bee",1,1.8,"medium",1]],"16 giant bees and the Queen","The elves' bees. Their honey heals you."],
	AD: ["meadow",[["beetle",12,1,"medium",4],["beetle",1,1.8,"hard",1]],"12 giant beetles and a very big one","Flip them on their back and they're helpless."],
	AE: ["witch",[["ghost",10,1,"medium",4]],"10 elf ghosts","From the first elf town. Magic hurts them most."],
	AF: ["forest",[["rider",8,1.1,"medium",4]],"8 goblins on pigs","Knock the goblin off and the pig runs away."],
	AG: ["shore",[["croc",6,1.2,"hard",4]],"6 crocodiles","Right behind the Mud Swamps. Not for beginners."],
	AH: ["sand",[["crab",8,1,"easy",3],["crab",1,1.7,"medium",1]],"8 wreck crabs and a big one","They wear car parts as a shell."],
	AI: ["snow",[["yeti",5,1.3,"hard",4]],"5 yetis","They throw snowballs the size of your head."],
	AJ: ["snow",[["cloud",10,1,"medium",4],["cloud",1,1.7,"hard",1]],"10 small thunderclouds and a big one","The Thunder Monks lost them. Lightning follows metal."],
	AK: ["witch",[["scrap",10,1,"medium",4],["scrap",1,1.7,"hard",1]],"10 scrap men and a big one","Scrapyard rubbish that got up. Arms first, then the rest."],
	AL: ["park",[["failed",10,1,"medium",4]],"10 failed knights","Failed the exam. They block a lot, mostly the wrong way."],
	AM: ["taint",[["cow",8,1.1,"medium",3],["cow",1,1.7,"hard",1]],"8 tainted cows and a big one","Two heads. They spit glowing milk."],
	AN: ["park",[["umbrella",10,1,"medium",4]],"10 one-eyed umbrellas","Old umbrellas that came alive. They hop, and they lick."],
	AO: ["desert",[["worm",4,1.4,"hard",4]],"4 sand worms","They hear you walk. Stand still and they lose you."],
	AP: ["stone",[["templar",10,1,"medium",4]],"10 Templars who ran away","Hiding from the war. They still fine you for parking."],
	AQ: ["desert",[["vulture",12,1,"easy",4],["vulture",1,1.7,"medium",1]],"12 vultures and an old one","They grab what your enemies drop. Be faster."],
	AR: ["night",[["book",12,1,"medium",4],["book",1,1.7,"hard",1]],"12 loose spell books and a thick one","They bite, and open on a random spell."],
	AS: ["shore",[["fish",12,1,"easy",4],["fish",1,1.7,"medium",1]],"12 fish with legs and a fat one","They walked out of the lake. Nobody knows why."],
	AT: ["magic",[["kart",8,1,"medium",4]],"8 loose race karts","Nobody's in them. They still race."],
	AU: ["scorch",[["imp",14,1,"medium",4],["imp",1,1.7,"hard",1]],"14 imps and a big one","From the Dark. They run when the church bells ring."],
	AV: ["meadow",[["slime",8,1,"easy",3]],"8 star slimes","They came down with you. The easiest mobs there are."],
	AW: ["forest",[["warbeast",5,1.3,"hard",4]],"5 War Beasts","Run away from the camps. The orcs don't want them back."],
	AX: ["witch",[["broom",10,1,"easy",4]],"10 loose brooms","They sweep you off your feet."],
	AY: ["shore",[["jelly",10,1,"medium",4],["jelly",1,1.7,"hard",1]],"10 floating jellyfish and a big one","They float over the grass. Touching them stings."],
};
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
	["elf", [["unicorn", 8, 1.1, "hard", 3], ["unicorn", 1, 1.7, "hard", 1]], "8 unicorns and the Old Mare", "The elves say they're gentle. They aren't."],
	...FIELDS.slice(17).map(f => SMALL[f.id]) ];
const PW = 620, PH = 440;
function picture(i) {
	const f = FIELDS[i], [land, mobs] = G[i], L = LAND[land], F0 = outline(f), xs = F0.map(p => p[0]), ys = F0.map(p => p[1]); let x0 = Math.min(...xs) - 55, x1 = Math.max(...xs) + 55, y0 = Math.min(...ys) - 55, y1 = Math.max(...ys) + 55;
	const s = Math.min(PW / (x1 - x0), PH / (y1 - y0)); { const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2; x0 = cx - PW / s / 2; x1 = cx + PW / s / 2; y0 = cy - PH / s / 2; y1 = cy + PH / s / 2; }
	start(s, x1 - x0, y1 - y0, 101 + i * 37); const T = p => p.map(([x, y]) => [x - x0, y - y0]), F = T(F0);
	const near2 = [...FIELDS.filter(q => q !== f).map(q => [q.name, outline(q), LAND[G[FIELDS.indexOf(q)][0]].g]), ...NEXT].map(([n, a, c]) => [n, T(a), c]).filter(([, a]) => a.some(([x, y]) => x > -300 && y > -300 && x < WM + 300 && y < HM + 300) || inside(a, WM / 2, HM / 2) || [[0, 0], [WM, 0], [WM, HM], [0, HM]].some(p => inside(a, ...p)));
	const built = (x, y) => near2.some(([, a]) => inside(a, x, y)), coast = y0 > -600 ? -1500 : -1085, sea = x => x + x0 < coast, u = 1 / s, way2 = PATHS.map(p => T(p[0])), road2 = (x, y, m) => way2.some(p => near(p, x, y) < m);
	ground(L.out, [L.out]);
	if (x0 < coast) put(`<rect x="${MX}" y="${MY}" width="${X(coast - x0) - MX}" height="${HM * S}" fill="#a9cbd6"/>`);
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
	for (const [n, a] of near2) { const q = []; for (let x = 6; x < WM; x += WM / 50) for (let y = 6; y < HM; y += HM / 36) if (inside(a, x, y) && x > (n.length * 4.8 + 8) * u && x < WM - (n.length * 4.8 + 8) * u && y > 22 * u && y < HM - 14 * u && !(x > WM - 260 * u && y > HM - 48 * u) && !near2.some(([m, b], j) => j > near2.findIndex(z => z[0] === n) && inside(b, x, y))) q.push([x, y]); if (q.length < 12) continue;
		const cx = q.reduce((t, p) => t + p[0], 0) / q.length, cy = q.reduce((t, p) => t + p[1], 0) / q.length, p = q.reduce((b, p) => Math.hypot(p[0] - cx, p[1] - cy) < Math.hypot(b[0] - cx, b[1] - cy) ? p : b); put(`<text x="${X(p[0])}" y="${Y(p[1])}" font-size="17" font-weight="700" fill="#3a2c20" text-anchor="middle" ${HALO}>${n}</text>`); }
	put("</g>", `<rect x="${MX}" y="${MY}" width="${PW}" height="${PH}" rx="26" fill="none" stroke="#2b2116" stroke-width="4"/>`, `<g transform="translate(${MX + PW - 24 - 100 * s} ${MY + PH - 18})"><path d="M0 0H${100 * s}M0 -6V6M${100 * s} -6V6" stroke="#fff8e6" stroke-width="7"/><path d="M0 0H${100 * s}M0 -6V6M${100 * s} -6V6" stroke="#2b2116" stroke-width="3"/><text x="${50 * s}" y="-9" font-size="13" text-anchor="middle" ${HALO}>100 m</text></g>`);
	return o.join("\n").replace(/id="m"/, `id="m${i}"`).replace("url(#m)", `url(#m${i})`).replace(/id="f"/, `id="f${i}"`).replace("url(#f)", `url(#f${i})`).replace('rx="46"', 'rx="26"');
}
function sheet(file, title, list) {
	const cols = 3, rows = Math.ceil(list.length / cols), CW = PW + 40, CH = PH + 116, TW = cols * CW + 60, TH = 120 + rows * CH + 20; let s = "";
	list.forEach((i, k) => { const x = 50 + (k % cols) * CW, y = 120 + Math.floor(k / cols) * CH, t = G[i]; s += `<svg x="${x - 4}" y="${y - 4}" width="${PW + 8}" height="${PH + 8}" viewBox="${MX - 4} ${MY - 4} ${PW + 8} ${PH + 8}">${picture(i)}</svg><circle cx="${x + 16}" cy="${y + PH + 28}" r="15" fill="#a3221f"/><text x="${x + 16}" y="${y + PH + 34}" font-size="${FIELDS[i].id[1] ? 14 : 17}" font-weight="700" fill="#fff" text-anchor="middle">${FIELDS[i].id}</text><text x="${x + 42}" y="${y + PH + 36}" font-size="24" font-weight="700">${FIELDS[i].name}</text><text x="${x + 2}" y="${y + PH + 62}" font-size="17" font-weight="600">${t[2]}</text><text x="${x + 2}" y="${y + PH + 84}" font-size="16" fill="#5c4d3c">${t[3]}</text>`; });
	const kx = list.length % 3 ? 50 + (list.length % 3) * CW + 30 : 0, ky = 120 + (rows - 1) * CH + 60;
	if (list.length % 3 === 0) s += [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]].map(([l, t], j) => `<circle cx="${TW - 420 + j * 125}" cy="58" r="13" fill="${LEVEL[l]}" stroke="#fff" stroke-width="2.5"/><text x="${TW - 400 + j * 125}" y="64" font-size="18">${t}</text>`).join("");
	else s += `<text x="${kx}" y="${ky}" font-size="22" font-weight="700">What the colours mean</text>` + [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"], ["friend", "Harmless"]].map(([l, t], j) => `<circle cx="${kx + 16}" cy="${ky + 36 + j * 38}" r="13" fill="${LEVEL[l]}" stroke="#fff" stroke-width="2.5"/><text x="${kx + 44}" y="${ky + 42 + j * 38}" font-size="18">${t}</text>`).join("") + `<text x="${kx}" y="${ky + 210}" font-size="18">The number is how many. North is up.</text><text x="${kx}" y="${ky + 238}" font-size="18">No roads: you walk in where the trees or rocks stop.</text>`;
	fs.writeFileSync(path.join(__dirname, "../docs/" + file), `<svg xmlns="http://www.w3.org/2000/svg" width="${TW}" height="${TH}" viewBox="0 0 ${TW} ${TH}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${TW}" height="${TH}" fill="#f2e8d0"/><text x="50" y="74" font-size="46" font-weight="900" font-family="Segoe UI Black, Segoe UI, Arial">${title}</text>${s}</svg>`); console.log(file, TW, TH);
}
sheet("mob_fields_north.svg", "Mob fields: the north", [0, 1, 2, 3, 4]); sheet("mob_fields_west.svg", "Mob fields: the coast and the Black Forest", [5, 6, 7, 8, 9, 10, 11]); sheet("mob_fields_east.svg", "Mob fields: the Mana Well, the Tower and the elves", [12, 13, 14, 15, 16]);
const ids = s => s.split(" ").map(i => FIELDS.findIndex(f => f.id === i));
sheet("mob_fields_small_1.svg", "Small mob fields: the mountains and the City", ids("AI AJ R AK U S AL T")); sheet("mob_fields_small_2.svg", "Small mob fields: Subadoo, the desert and the farms", ids("V AN AM AO W AQ AP X"));
sheet("mob_fields_small_3.svg", "Small mob fields: the middle and the east", ids("AR Y AA AB AS Z AC AT AD")); sheet("mob_fields_small_4.svg", "Small mob fields: the coast and the south", ids("AV AX AF AW AG AE AH AY AU"));
