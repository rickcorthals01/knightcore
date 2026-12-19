// Draws docs/desert_map.svg: the Automan Desert, the battlefield for wars and car combat (1600 x 1100 m, north is up;
// GDD §48).   node tools/draw_desert_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 1.25, MX = 60, MY = 60, WM = 1600, HM = 1100, W = MX * 2 + WM * S + 620, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 67, o = [];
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
	Array.from({ length: Math.floor(w / 2) }, (_, i) => `<path d="M${-w * S / 2 + (i + 1) * 10} ${-h * S / 2}V${h * S / 2}" stroke="#000" opacity="0.13" stroke-width="2"/>`).join("") + `<path d="M${-w * S / 2} 0H${w * S / 2}" stroke="#2b2116" stroke-width="4"/>`);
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

const ROAD = smooth([[-30, 430], [90, 440], [230, 500], [420, 520], [620, 500], [820, 470], [980, 490], [1104, 478]]);
const TRACKS = [smooth([[230, 500], [300, 360], [470, 250], [640, 250], [780, 220], [960, 190], [1130, 240], [1300, 220], [1440, 320], [1480, 480], [1430, 640], [1330, 720]]), smooth([[420, 520], [430, 640], [360, 760]]), smooth([[820, 470], [800, 620], [860, 800]]), smooth([[640, 250], [610, 370], [620, 500]]), smooth([[90, 440], [120, 620], [200, 730]]), smooth([[702, 238], [716, 170], [690, 90], [696, -30]])];
const RIVER = smooth([[110, 700], [220, 760], [360, 770], [470, 850], [620, 880], [740, 810], [880, 800], [1000, 750], [1110, 770], [1200, 860], [1330, 850], [1400, 740], [1330, 700], [1270, 650]]);
ground("#dfba74", ["#d7b069", "#e8c888", "#cfa75f"]);
for (let i = 0; i < 60; i++) put(blob(rnd() * WM, rnd() * HM, 50 + rnd() * 70, ["#d7b069", "#e8c888", "#d3ab63"][i % 3], 0.2, 'opacity="0.45"'));
// The flat: hard white ground, nothing in the way
put(`<path d="${curve([[400, 420], [520, 340], [720, 330], [900, 370], [980, 470], [940, 590], [780, 660], [560, 660], [420, 590], [370, 500], [400, 420]])}Z" fill="#f1e2bb" stroke="#e0c88f" stroke-width="10"/>`);
for (let i = 0; i < 150; i++) { const a = rnd() * 6.283, k = Math.sqrt(rnd()), x = 675 + Math.cos(a) * 270 * k, y = 498 + Math.sin(a) * 140 * k, s = 6 + rnd() * 10; put(`<path d="M${X(x)} ${Y(y)}l${s} ${s * 0.5}l${s * 0.8} ${-s * 0.6}M${X(x)} ${Y(y)}l${-s * 0.5} ${s}" fill="none" stroke="#cdb37a" stroke-width="2" opacity="0.8"/>`); }
// Dunes: the biggest in the north are jumps
const dune = (x, y, w, b, big) => { const p = [[x - w, y + b], [x - w / 2, y], [x, y - b * 0.4], [x + w / 2, y + b * 0.3], [x + w, y + b * 1.3]]; put(line(p.map(([a, c]) => [a, c + b * 0.35]), big ? 14 : 8, "#a97f3c", 'opacity="0.3"'), line(p, big ? 8 : 4.5, "#f8e4b2", 'opacity="0.9"')); };
for (let i = 0; i < 150; i++) { const x = rnd() * WM, y = rnd() * HM; if (Math.hypot((x - 675) / 340, (y - 498) / 190) > 1 && near(RIVER, x, y) > 60 && Math.hypot(x - 1230, y - 470) > 190) dune(x, y, 35 + rnd() * 45, 10 + rnd() * 10, false); }
for (const [x, y, w] of [[960, 90, 90], [1080, 130, 80], [1200, 80, 95], [1340, 130, 85], [1440, 200, 70], [1260, 170, 60]]) dune(x, y, w, 26, true);
// The dry river: a deep, winding way through the south
put(wide(RIVER, 62, "#8f6b3a"), wide(RIVER, 50, "#b48a50"), wide(RIVER, 38, "#c9a263"), wide(RIVER, 3, "#9a7442", 'stroke-dasharray="24 20"'));
put(...TRACKS.map(p => wide(p, 18, "#b98f4e", 'opacity="0.8"')), ...TRACKS.map(p => wide(p, 9, "#d9b672", 'stroke-dasharray="30 12"')), wide(ROAD, 20, "#5a5048"), wide(ROAD, 15, "#77706a"), wide(ROAD, 1.6, "#f1e2bb", 'stroke-dasharray="18 16"'));
const ramp = (x, y, r) => put(at(x, y, r, R(22, 14, "#b98545") + `<path d="M-8 -6L2 0L-8 6" fill="none" stroke="#fff6e0" stroke-width="4"/>`));
for (const [x, y, r] of [[470, 815, 30], [760, 790, -40], [1010, 752, -15], [960, 140, 0], [1200, 130, 0], [1440, 250, 60], [690, 235, -10]]) ramp(x, y, r);
// Rock towers to hide behind and drive round
for (const [x, y, r] of [[330, 640, 34], [520, 700, 24], [560, 160, 30], [880, 660, 28], [1000, 330, 30], [960, 620, 22], [700, 960, 40], [1120, 940, 34], [300, 930, 38], [880, 960, 26], [1480, 850, 36], [160, 280, 30], [380, 170, 26]]) { put(blob(x + 7, y + 10, r * 1.1, "#3a2c18", 0.1, 'opacity="0.3"'), blob(x, y, r, "#a9774a", 0.1, INK), blob(x - 2, y - 3, r * 0.72, "#c4925e", 0.1), blob(x - 4, y - 5, r * 0.4, "#d9ad78", 0.1)); }
// Wrecks: cover on the flat
for (const [x, y, r] of [[500, 440, 20], [590, 590, -50], [730, 420, 70], [800, 560, 10], [880, 430, -20], [660, 620, 40]]) put(at(x, y, r, R(9, 18, "#4a4340", INK) + R(6, 5, "#2b2523", "") ), circ(x + 7, y - 9, 5, "#3a3432", 'opacity="0.5"'));
// Our camp on the west side
const tent = (x, y, r, a, b, n = 10) => { put(circ(x + 3, y + 4, r, "#2b1a0c", 'opacity="0.35"')); for (let i = 0; i < n; i++) { const p = k => `${X(x + Math.cos(k / n * 6.2832) * r)} ${Y(y + Math.sin(k / n * 6.2832) * r)}`; put(`<path d="M${X(x)} ${Y(y)}L${p(i)}L${p(i + 1)}Z" fill="${i % 2 ? a : b}" stroke="#2b2116" stroke-width="1.2"/>`); } };
put(blob(240, 430, 70, "#c9a263", 0.08)); for (const [x, y, r] of [[226, 402, 20], [262, 396, 14], [196, 430, 13], [280, 428, 13], [214, 456, 12]]) tent(x, y, r, "#2f66c4", "#f3ead2"); for (const [x, y] of [[250, 452], [264, 456], [278, 460]]) put(at(x, y, 20, R(7, 14, "#39508c")));
// A Templar camp the Automans burnt down
put(blob(470, 120, 62, "#8f7346", 0.1, 'opacity="0.8"'), blob(470, 120, 42, "#5f4d34", 0.14, 'opacity="0.7"')); for (const [x, y, r, c] of [[444, 98, 14, "#4b4640"], [480, 88, 11, "#26458f"], [506, 116, 13, "#4b4640"], [488, 148, 11, "#26458f"], [446, 142, 13, "#4b4640"]]) { tent(x, y, r, c, "#8f8a7e"); put(blob(x + 2, y, 5, "#17151c", 0.25)); } for (const [x, y, r] of [[424, 120, 30], [470, 122, -50]]) put(at(x, y, r, R(9, 18, "#4a4340", INK) + R(6, 5, "#2b2523", "")));
// The outpost, at its real size
const OX = 1012, OY = 300, WALL = [[98, 190], [116, 214], [108, 262], [172, 296], [262, 288], [332, 240], [352, 164], [330, 88], [258, 46], [170, 36], [96, 68], [84, 128], [92, 156]].map(([x, y]) => [x + OX, y + OY]);
const poly = p => "M" + p.map(([x, y]) => X(x) + " " + Y(y)).join("L");
put(`<path d="${poly(WALL)}Z" fill="#cda867"/>`, circ(206 + OX, 173 + OY, 37, "#66605c", INK), wide(smooth([[1104, 478], [1150, 473], [1200, 473]]), 12, "#77706a"), wide(WALL, 14, "#6f5230"), wide(WALL, 9, "#b48a50")); WALL.forEach(([x, y]) => put(circ(x, y, 9, "#8f2f3c", INK)));
tent(296 + OX, 122 + OY, 29, "#9c2436", "#f0dfb8", 14); for (const [x, y] of [[124, 82], [146, 78], [168, 82], [128, 108], [152, 110]]) tent(x + OX, y + OY, 10, "#2f6f6a", "#ece3cf", 8); for (const [x, y, w, h, r, c] of [[184, 268, 28, 18, 6, "#e6e2da"], [138, 240, 24, 17, -14, "#d98b3a"], [228, 256, 30, 19, -8, "#5c3f7a"], [296, 222, 40, 28, -22, "#77808a"]]) put(at(x + OX, y + OY, r, R(w, h, c)));
put(circ(1067, 728, 8, "#1d1208", INK), `<circle cx="${X(1067)}" cy="${Y(728)}" r="17" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/>`);
// Small Automan posts with a flag, and fuel
const post = (x, y) => { put(circ(x, y, 24, "#cda867", 'stroke="#6f5230" stroke-width="6" stroke-dasharray="16 6"')); tent(x - 7, y + 5, 9, "#9c2436", "#f0dfb8", 8); put(`<path d="M${X(x + 9)} ${Y(y + 10)}V${Y(y - 26)}l24 8l-24 8" fill="#9c2436" stroke="#2b2116" stroke-width="2.5"/>`); };
[[760, 255], [870, 590], [470, 660], [1040, 160], [1470, 560], [640, 830]].forEach(p => post(...p));
const fuel = (x, y) => put(circ(x + 2, y + 3, 9, "#2b1a0c", 'opacity="0.35"'), circ(x, y, 9, "#c94a2f", INK), circ(x + 14, y + 5, 7, "#c94a2f", INK), circ(x - 2, y - 2, 3.5, "#e88a6a"));
[[330, 480], [600, 300], [1000, 420], [900, 840], [1380, 260], [1440, 690], [380, 820]].forEach(p => fuel(...p));
// Automan cars on patrol
const car = (x, y, r) => put(at(x, y, r, R(9, 18, "#1d1f26") + R(6.6, 5, "#8fb4c9", "", 0, -3))); for (const [x, y, r] of [[905, 470, -85], [918, 492, -85], [880, 452, -70], [1150, 232, 80], [1180, 236, 80], [1490, 440, 170], [840, 700, 160], [560, 262, -80], [730, 832, 60]]) car(x, y, r);
const edge = []; for (let i = 0; i < 620; i++) { const k = i / 620 * 2 * (WM + HM), d = rnd() * 34, [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : k < 2 * WM + HM ? [k - WM - HM, HM - d] : [d, k - 2 * WM - HM]; if (near(ROAD, x, y) > 44 && near(TRACKS[TRACKS.length - 1], x, y) > 40 && !(x < 60 && y > 600 && y < 720)) edge.push([x, y]); }
put(wide(smooth([[-30, 650], [40, 660], [112, 702]]), 16, "#d9b672"));
for (const [x, y] of edge.sort((a, b) => a[1] - b[1])) { const q = 13 + rnd() * 14; put(circ(x + 3, y + 5, q * 0.95, "#3a2c18", 'opacity="0.3"'), rock(x, y, q, ["#a9875a", "#b8966a", "#967548"][Math.floor(rnd() * 3)])); }
frame();

label(675, 535, "The Flat", "open ground: big battles and car fights", 40); label(1230, 285, "The Automan Outpost", "", 32); label(240, 345, "Our camp", "where your army gathers", 28); label(470, 196, "Burnt Templar camp", "", 22); way(730, 62, "&#8593; to the Templar HQ", "start");
label(1190, 60, "The Big Dunes", "jumps", 28); label(590, 935, "The Dry River", "deep and winding: car chases", 30); label(1068, 705, "the old well", "", 19); label(1300, 920, "The Secret Tunnels", "go under the wall", 24); label(330, 648, "rock towers", "", 18); label(800, 590, "wrecks", "", 18, "end");
way(20, 405, "&#8592; to Subadoo", "start"); way(40, 625, "&#8592; to Subadoo, the back way", "start");
panel("The Automan Desert", [[dash("#5a5048", 28) + dash("#77706a", 22), "Road"], [dash("#b98f4e", 24) + dash("#d9b672", 12, 'stroke-dasharray="14 6"'), "Sand track: big loops to race"], [dash("#8f6b3a", 32) + dash("#c9a263", 20), "The dry river"], [dash("#f1e2bb", 26), "Flat, hard ground"],
	['<rect x="10" y="-11" width="36" height="22" fill="#b98545" stroke="#2b2116" stroke-width="2"/><path d="M20 -7L34 0L20 7" fill="none" stroke="#fff6e0" stroke-width="4"/>', "Ramp"], ['<circle cx="22" r="11" fill="#c94a2f" stroke="#2b2116" stroke-width="2"/><circle cx="38" cy="4" r="9" fill="#c94a2f" stroke="#2b2116" stroke-width="2"/>', "Fuel: fill up, or blow it up"], ['<path d="M20 18V-18l26 9l-26 9" fill="#9c2436" stroke="#2b2116" stroke-width="2.5"/>', "Automan post: take the flag"], ['<rect x="20" y="-16" width="16" height="32" fill="#1d1f26" stroke="#2b2116"/><rect x="22" y="-9" width="12" height="8" fill="#8fb4c9"/>', "Automan cars on patrol"], ['<circle cx="28" r="8" fill="#1d1208"/><circle cx="28" r="16" fill="none" stroke="#39d0ff" stroke-width="4" stroke-dasharray="6 6"/>', "Secret way in"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#a9875a" stroke="#3a362f" stroke-width="2"/>', "Rock: the edge"]], "", [], "desert_map.svg");
console.log(W, H);
