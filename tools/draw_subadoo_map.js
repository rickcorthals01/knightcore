// Draws docs/subadoo_map.svg: Subadoo from above (500 x 390 m, north is up; GDD §48): old Edo in the west, a canal
// with one bridge, and a modern part in the east.   node tools/draw_subadoo_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 4, MX = 60, MY = 60, WM = 500, HM = 390, W = MX * 2 + WM * S + 600, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 31, o = [];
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
	put(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);
	fs.writeFileSync(path.join(__dirname, "../docs", file), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
	o = [];
}

const CANAL = [[264, -14], [257, 60], [249, 130], [250, 200], [257, 270], [251, 340], [244, 404]];
const cx = y => { for (let i = 0; i < CANAL.length - 1; i++) if (y >= CANAL[i][1] && y <= CANAL[i + 1][1]) return CANAL[i][0] + (CANAL[i + 1][0] - CANAL[i][0]) * (y - CANAL[i][1]) / (CANAL[i + 1][1] - CANAL[i][1]); return 250; };
// Old Edo: one road for cars, the rest are lanes on foot. The modern part: streets in a grid.
const EDO_ROAD = [[[-10, 232], [112, 232], [112, 200], [232, 200]], [[164, 200], [164, -10]]];
const LANES = [[[60, 112], [226, 112]], [[70, 112], [70, 316]], [[70, 316], [230, 316]], [[164, 200], [164, 316]], [[112, 232], [112, 316]], [[112, 112], [112, 60]], [[60, 156], [164, 156]], [[164, 258], [226, 258]], [[226, 40], [222, 112], [222, 200], [227, 258], [226, 316], [222, 352]]];
const TOKYO = [[[268, 200], [462, 200]], [[352, 44], [352, 346]], [[352, 44], [510, 44]], [[462, 44], [462, 346]], [[352, 346], [462, 346]], [[462, 262], [510, 262]], [[352, 122], [462, 122]]];
const ALLEYS = [[[282, 60], [280, 130], [280, 200], [284, 270], [280, 346]], [[280, 122], [352, 122]], [[282, 270], [352, 270]], [[280, 346], [352, 346]]];
const poly = (p, w, col, extra = "") => `<path d="M${p.map(([x, y]) => X(x) + " " + Y(y)).join("L")}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
const all = [...EDO_ROAD, ...LANES, ...TOKYO, ...ALLEYS], taken = [];
const gap = (x, y) => Math.min(...all.map(p => near(p, x, y)));

ground("#a9b56f", ["#9fac66", "#b4bf7b", "#98a661"]);
put(`<path d="M${X(34)} ${Y(30)}L${X(cx(30))} ${Y(30)}L${X(cx(360))} ${Y(360)}L${X(34)} ${Y(360)}Z" fill="#aaa3c4"/>`);
put(`<path d="M${X(cx(-10))} ${Y(-14)}L${X(520)} ${Y(-14)}L${X(520)} ${Y(404)}L${X(cx(400))} ${Y(404)}Z" fill="#b9b8ba"/>`);
// Rice fields outside the gate
for (const [x, y, w, h] of [[14, 188, 24, 36], [14, 148, 24, 36], [14, 268, 24, 44], [14, 310, 24, 34]]) { put(rect(x, y, w, h, 0, "#8fc3bd", 'stroke="#7c8a4a" stroke-width="5"')); for (let i = -h / 2 + 4; i < h / 2 - 2; i += 4) put(`<path d="M${X(x - w / 2 + 2)} ${Y(y + i)}h${(w - 4) * S}" stroke="#5f9a4e" stroke-width="4" stroke-dasharray="3 7"/>`); }
// Canal
put(line(CANAL, 34, "#8c8272"), line(CANAL, 27, "#4f93b8"), line(CANAL, 14, "#62a6c8"));
for (const y of [30, 84, 140, 246, 300, 352]) put(`<path d="M${X(cx(y) - 5)} ${Y(y)}q8 -8 20 0t20 0" fill="none" stroke="#dff4ff" stroke-width="3" opacity="0.8"/>`);
// Streets
put(...LANES.map(p => poly(p, 6, "#6a6488")), ...LANES.map(p => poly(p, 4.6, "#cbc6de")), ...EDO_ROAD.map(p => poly(p, 11, "#4a4568")), ...EDO_ROAD.map(p => poly(p, 9, "#8e89ab")));
put(...ALLEYS.map(p => poly(p, 7, "#7a4a40")), ...ALLEYS.map(p => poly(p, 5.4, "#c08a76")), ...TOKYO.map(p => poly(p, 15, "#e2dfdc")), ...TOKYO.map(p => poly(p, 11, "#55555c")), ...TOKYO.map(p => poly(p, 0.5, "#f1ecd8", 'stroke-dasharray="14 14"')));

const shadow = (x, y, w, h, d) => `<path d="M${X(x - w / 2)} ${Y(y + h / 2)}L${X(x - w / 2 + d)} ${Y(y + h / 2 + d)}L${X(x + w / 2 + d)} ${Y(y + h / 2 + d)}L${X(x + w / 2 + d)} ${Y(y - h / 2 + d)}L${X(x + w / 2)} ${Y(y - h / 2)}Z" fill="#1c1a22" opacity="0.28"/>`;
// Old houses: tiled roofs with a ridge. Modern ones: flat roofs with machines on top; the longer the shadow, the taller.
function edo(x, y, w, h, col) { put(shadow(x, y, w, h, 1.6), rect(x, y, w, h, 0, col)); const lie = w >= h; for (let k = 2; k < (lie ? w : h); k += 2) put(lie ? `<path d="M${X(x - w / 2 + k)} ${Y(y - h / 2)}v${h * S}" stroke="#000" opacity="0.16" stroke-width="2"/>` : `<path d="M${X(x - w / 2)} ${Y(y - h / 2 + k)}h${w * S}" stroke="#000" opacity="0.16" stroke-width="2"/>`);
	put(lie ? rect(x, y + h / 4, w, h / 2, 0, "#000", 'opacity="0.14"') : rect(x + w / 4, y, w / 2, h, 0, "#000", 'opacity="0.14"'), lie ? rect(x, y, w + 1, 1.3, 0, "#f0e6cf", 'stroke="#2b2116" stroke-width="1.5"') : rect(x, y, 1.3, h + 1, 0, "#f0e6cf", 'stroke="#2b2116" stroke-width="1.5"')); }
function tower(x, y, w, h, col, tall = 4, neon = "") { put(shadow(x, y, w, h, tall), rect(x, y, w, h, 0, col), rect(x, y, w - 2.4, h - 2.4, 0, "none", 'stroke="#fff" stroke-width="2" opacity="0.45"')); for (let i = 0; i < 3; i++) put(rect(x - w / 4 + rnd() * w / 2, y - h / 4 + rnd() * h / 2, 2.6, 2, 0, "#e9e7e3", 'stroke="#2b2116" stroke-width="1.2"')); if (neon) put(rect(x, y + h / 2 - 0.6, w, 1.8, 0, neon, "")); }
const keep = (x, y, w, h) => taken.push([x, y, w, h]);
const clash = (x, y, w, h) => taken.some(([a, b, c, d]) => Math.abs(a - x) < (c + w) / 2 + 2 && Math.abs(b - y) < (d + h) / 2 + 2);
const clear = (x, y, w, h, road) => { for (let i = -1; i <= 1; i += 0.5) for (let j = -1; j <= 1; j += 0.5) if (gap(x + i * w / 2, y + j * h / 2) < road) return false; return !clash(x, y, w, h); };

const PLACES = { inn: [88, 212, 30, 20], dojo: [138, 178, 40, 34], oil: [136, 244, 22, 15], sake1: [203, 226, 24, 13], sake2: [203, 243, 24, 13], sake3: [203, 277, 24, 13], fish: [205, 338, 24, 16], park: [92, 250, 26, 24],
	rent: [324, 178, 34, 18], kara1: [322, 222, 38, 18], kara2: [322, 246, 38, 18], vend: [316, 146, 46, 30], mb: [380, 83, 34, 50], me: [432, 83, 38, 50], hq3: [380, 160, 32, 44], hq4: [432, 160, 38, 44], burger: [380, 222, 32, 22], night: [432, 222, 34, 22], garage: [382, 258, 34, 24], course: [420, 308, 62, 50], gate: [46, 232, 14, 42] };
Object.values(PLACES).forEach(p => keep(...p));
const ROOFS = ["#33406e", "#3d4b7c", "#2c3760", "#46406e", "#3a3558"], FLAT = ["#5d74c9", "#d9a93a", "#d65a72", "#8f9fd8", "#e58fb5", "#4fae9a", "#c9c4d8"];
for (let y = 42; y < 354; y += 3) for (let x = 46; x < cx(y) - 30; x += 3) { const a = rnd() < 0.6, w = a ? 13 + rnd() * 5 : 9 + rnd() * 2, h = a ? 9 + rnd() * 2 : 13 + rnd() * 4; if (clear(x, y, w, h, 4.2) && gap(x, y) < 24) { keep(x, y, w, h); if (gap(x, y) < 5.5 + 12) edo(x, y, w, h, ROOFS[Math.floor(rnd() * 5)]); } }
for (let y = 24; y < 372; y += 3) for (let x = cx(y) + 40; x < 475; x += 3) { const w = 15 + rnd() * 12, h = 14 + rnd() * 10; if (clear(x, y, w, h, 8.5)) { keep(x, y, w, h); tower(x, y, w, h, FLAT[Math.floor(rnd() * 7)], 2.5 + rnd() * 4, rnd() < 0.75 ? ["#ff4fa0", "#35d0ff", "#ffd23f", "#9b6bff"][Math.floor(rnd() * 4)] : ""); } }

for (const y of [62, 84, 106, 128, 150, 172, 194, 216, 238, 290, 312, 334, 356]) tower(481, y, 16, 15, FLAT[Math.floor(rnd() * 7)], 3, ["#ff4fa0", "#35d0ff", "#ffd23f"][Math.floor(rnd() * 3)]);
// Trees along the city streets
const street = (x, y) => clash(x, y, 1, 1) || gap(x, y) < 7 || put(circ(x + 0.7, y + 1, 2.7, "#1c1a22", 'opacity="0.3"'), circ(x, y, 2.7, rnd() < 0.4 ? "#d9a441" : "#5f9a62"), circ(x - 0.7, y - 0.8, 1.2, "#fff", 'opacity="0.25"'));
for (let y = 60; y < 340; y += 15) for (const x of [343.4, 360.6, 453.4]) street(x, y); for (let x = 290; x < 455; x += 15) for (const y of [191.4, 208.6]) street(x, y);

// === Old Edo ===
const b = (k, f, ...r) => f(...PLACES[k], ...r);
b("inn", edo, "#5b3f8c"); b("oil", edo, "#2a2a3c"); for (const k of ["sake1", "sake2", "sake3"]) { b(k, edo, "#7a3f78"); for (let i = -1; i < 2; i++) put(circ(PLACES[k][0] + 13.5, PLACES[k][1] + i * 4, 1.2, "#e8432e", INK)); } b("fish", edo, "#6b7f86");
put(rect(138, 178, 40, 34, 0, "#d9d3e6", 'stroke="#3a3558" stroke-width="5"')); edo(138, 170, 32, 14, "#3f4a56"); for (let i = 0; i < 4; i++) put(circ(126 + i * 8, 188, 1.3, "#b98b50", INK));
put(rect(92, 250, 26, 24, 0, "#9690b2", 'stroke="#4a4568" stroke-width="3"')); for (let i = 0; i < 5; i++) put(`<path d="M${X(81 + i * 5.5)} ${Y(239)}v36" stroke="#f2ead2" stroke-width="3"/>`); put(rect(89.5, 244, 3.4, 6.4, 0, "#39508c"), rect(100.4, 244, 3.4, 6.4, 0, "#a8392e"));
for (const y of [222, 242]) put(circ(46, y, 2.6, "#b3332a", INK)); put(rect(46, 232, 4, 26, 0, "#b3332a"), rect(49.4, 232, 1.8, 22, 0, "#7d221c"));  // the gate
for (const x of [154, 174]) put(circ(x, 34, 2.2, "#b3332a", INK)); put(rect(164, 34, 26, 3.4, 0, "#b3332a"));
put(rect(232, 338, 18, 4, 0, "#9a7447"), at(246, 347, 70, `<path d="M-26 0Q-16 -12 12 -11L28 0L12 11Q-16 12 -26 0Z" fill="#a8573a" ${INK}/>`));
// Big purple cherry trees along the canal and between the houses, petals under them, lanterns along the streets (Rick's pictures)
const cherry = (x, y, r) => { for (let i = 0; i < 16; i++) { const a = rnd() * 6.283, d = r * (0.8 + rnd() * 1.1); put(circ(x + Math.cos(a) * d, y + Math.sin(a) * d, 0.45, i % 2 ? "#f2a9e0" : "#e58fd6")); }
	put(circ(x + 1, y + 1.4, r, "#1c1a22", 'opacity="0.3"')); for (let i = 0; i < 6; i++) { const a = i * 1.047; put(circ(x + Math.cos(a) * r * 0.45, y + Math.sin(a) * r * 0.45, r * 0.62, ["#9a5bd2", "#b070e0", "#a765da"][i % 3])); } put(circ(x - r * 0.2, y - r * 0.25, r * 0.6, "#c98cec"), circ(x - r * 0.35, y - r * 0.4, r * 0.28, "#eac2f8")); };
const lamp = (x, y) => clash(x, y, 0, 0) || put(circ(x, y, 3.6, "#ffd76a", 'opacity="0.4"'), circ(x, y, 1.3, "#ffb52e", 'stroke="#2b2116" stroke-width="1.5"'));
for (const y of [50, 74, 98, 124, 148, 172, 230, 252, 276, 300, 322]) cherry(cx(y) - 20.5, y, 5.6);
for (let i = 0; i < 2600; i++) { const x = 44 + rnd() * 178, y = 44 + rnd() * 306, r = 4.6 + rnd() * 2.6; if (clear(x, y, r * 1.5, r * 1.5, 4.5) && !clash(x, y, r * 1.5, r * 1.5)) { keep(x, y, r * 2.6, r * 2.6); cherry(x, y, r); } }
for (let x = 62; x < 112; x += 16) lamp(x, 225.5); for (let x = 122; x < 226; x += 17) { if (Math.abs(x - 164) > 8) lamp(x, 193.5); } for (let y = 56; y < 190; y += 22) lamp(170.5, y); for (const y of [62, 88, 136, 162, 218, 244, 270, 306]) lamp(217.5, y);
// The bridge
const bx = cx(200); put(rect(bx + 1, 202.5, 46, 15, 0, "#1c1a22", 'opacity="0.3"'), rect(bx, 200, 46, 13, 0, "#c23a2e")); for (let i = -21; i <= 21; i += 3) put(rect(bx + i, 200, 0.4, 10, 0, "#6f1d16", "")); for (const x of [-22, -8, 8, 22]) for (const y of [-6.5, 6.5]) put(circ(bx + x, 200 + y, 1.3, "#f2c14e", INK));

// === The modern part ===
put(rect(352, 200, 15, 15, 0, "#55555c", "")); for (const [dx, dy, r] of [[0, -11, 0], [0, 11, 0], [-11, 0, 90], [11, 0, 90]]) for (let i = -4; i <= 4; i += 2) put(at(352 + dx, 200 + dy, r, `<rect x="${i * S - 3}" y="-12" width="6" height="24" fill="#f4f1ea"/>`)); for (const r of [45, -45]) put(at(352, 200, r, `<path d="M-36 0H36" stroke="#f4f1ea" stroke-width="18" stroke-dasharray="6 6"/>`));
b("mb", tower, "#d9432f", 9, "#ffd23f"); b("me", tower, "#4b3f86", 11, "#ff4fa0"); b("hq3", tower, "#b98a3c", 7, "#35d0ff"); b("hq4", tower, "#3d7f7a", 8, "#9dff6b");
b("kara1", tower, "#8d3f8f", 4, "#ff4fa0"); b("kara2", tower, "#4c4aa0", 4, "#35d0ff"); b("rent", tower, "#d97fa6", 4, "#ffffff"); b("burger", tower, "#c9573c", 2, "#ffd23f"); b("night", tower, "#6a4f8c", 2, "#c79bff"); b("garage", tower, "#7a8288", 2, "#f2a33a");
put(rect(316, 146, 46, 30, 0, "#c9c6c6", 'stroke="#77757a" stroke-width="3"')); for (let i = 0; i < 9; i++) for (const y of [135, 157]) put(rect(297 + i * 4.8, y, 3.4, 4, 0, ["#e8432e", "#35a7d6", "#f2c14e", "#4fae5a"][i % 4], 'stroke="#2b2116" stroke-width="1.5"'));
put(rect(420, 308, 62, 50, 0, "#67676e", 'stroke="#3d3d42" stroke-width="3"'), `<rect x="${X(397)}" y="${Y(291)}" width="${46 * S}" height="${34 * S}" rx="50" fill="#8fae6a" stroke="#f1ecd8" stroke-width="4"/>`, rect(420, 308, 1, 34, 0, "#67676e", 'stroke="#67676e" stroke-width="22"')); for (let i = 0; i < 6; i++) put(circ(400 + i * 8, 329, 0.9, "#f2832a", INK)); put(rect(404, 287, 3.4, 6.4, 90, "#39508c"));
// The edge: bamboo and trees round the old part, a concrete wall round the new one
for (let i = 0; i < 620; i++) { const t = rnd() * 3, d = rnd() * 22; const [x, y] = t < 1 ? [rnd() * (cx(0) - 22), d] : t < 2 ? [rnd() * 5, rnd() * HM] : [rnd() * (cx(380) - 20), HM - d * 0.9]; if (gap(x, y) > 11) put(tree(x, y, 4 + rnd() * 3, ["#4f8a45", "#5d9a4c", "#437a3e", "#6aa852"])); }
put(poly([[cx(6) + 18, 6], [494, 6], [494, 36]], 4, "#6f6e74"), poly([[494, 54], [494, 252]], 4, "#6f6e74"), poly([[494, 272], [494, 384], [cx(384) + 18, 384]], 4, "#6f6e74"));
const CLASS = { witch: "#c0392f", wizard: "#2f8f3e", knight: "#2f66c4" };
const spot = (x, y, who, letter) => put(`<g transform="translate(${X(x)} ${Y(y)})"><rect x="-17" y="-17" width="34" height="34" rx="8" transform="rotate(45)" fill="${CLASS[who]}" stroke="#fff" stroke-width="3"/><text y="7" font-size="20" font-weight="800" fill="#fff" text-anchor="middle">${letter}</text></g>`);
spot(121, 163, "knight", "K"); spot(147, 240, "witch", "W"); spot(340, 170, "wizard", "W");
frame();

put(`<g opacity="0.95"><text x="${X(112)}" y="${Y(88)}" font-size="48" font-weight="800" text-anchor="middle" ${HALO}>Old Edo</text><text x="${X(408)}" y="${Y(27)}" font-size="44" font-weight="800" text-anchor="middle" ${HALO}>The New City</text></g>`);
const L = (k, t, sub = "", size = 20, dy = 0) => label(PLACES[k][0], PLACES[k][1] + 1.5 + dy, t, sub, size);
L("inn", "Inn", "the old man"); L("dojo", "Dojo", "katana", 21, 4); L("oil", "Oil shop", "", 18, 4); L("park", "Parking", "", 18, 5); label(203, 235.5, "Sake bars", "", 21); L("fish", "Fisherman", "sushi", 18);
label(250, 190, "The bridge", "", 22); label(cx(90), 92, "Canal", "", 22); label(46, 215, "gate", "", 17);
L("mb", "MagicBurger", "head office", 21); L("me", "MysticalEast", "head office", 21); L("hq3", "Head office", "yours to pick", 18); L("hq4", "Head office", "yours to pick", 18);
L("kara1", "Karaoke", "", 20); L("kara2", "Karaoke", "", 20); L("rent", "Rent-a-", "Girlfriend", 18, -2); L("vend", "Vending machines", "", 18); L("burger", "MagicBurger", "", 18); L("night", "Night shop", "", 18); L("garage", "Garage", "", 18); L("course", "Driving school", "", 21);
label(352, 214, "Big Crossing", "", 20);
way(5, 245, "&#8592; to the City", "start"); way(170, 22, "&#8593; to Mount Juji", "start"); way(492, 46, "to the Automan Outpost &#8594;", "end"); way(492, 264, "to the Secret Tunnels &#8594;", "end");
const diamond = c => `<rect x="15" y="-13" width="26" height="26" rx="6" transform="rotate(45 28 0)" fill="${CLASS[c]}" stroke="#fff" stroke-width="3"/>`;
panel("Subadoo", [[dash("#4a4568", 28) + dash("#8e89ab", 22), "Stone road (you can drive)"], [dash("#6a6488", 18) + dash("#cbc6de", 13), "Lanes, on foot"], [dash("#e2dfdc", 32) + dash("#55555c", 22), "City street (you can drive)"], [dash("#7a4a40", 20) + dash("#c08a76", 15), "Shopping alleys, on foot"],
	['<circle cx="28" r="17" fill="#b070e0"/><circle cx="24" cy="-5" r="8" fill="#e3b0f5"/>', "Purple cherry trees"], ['<circle cx="28" r="13" fill="#ffd76a" opacity="0.45"/><circle cx="28" r="6" fill="#ffb52e" stroke="#2b2116" stroke-width="1.5"/>', "Stone lanterns"], [diamond("knight"), "Knight: the katana"], [diamond("witch"), "Witch: the Curse of Oil"], [diamond("wizard"), "Wizard: Rent-a-Girlfriend"], ['<circle cx="28" r="17" fill="#4f8a45"/>', "Bamboo: the edge"], [dash("#6f6e74", 14), "City wall: the edge"]],
	"", [], "subadoo_map.svg");
console.log(W, H);
