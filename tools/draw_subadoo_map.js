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

// The layout follows Rick's picture of a fishing village: one winding road along the water, boathouses on the water
// side, houses packed along the other side and a hill behind. Nothing is square; every house turns with its street.
const smooth = p => { const q = i => p[Math.max(0, Math.min(p.length - 1, i))], r = []; for (let i = 0; i < p.length - 1; i++) for (let k = 0; k < 12; k++) { const t = k / 12, [a, b, c, d] = [q(i - 1), q(i), q(i + 1), q(i + 2)]; r.push([0, 1].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); } r.push(p[p.length - 1]); return r; };
const CANAL = smooth([[312, -14], [300, 36], [268, 84], [242, 128], [240, 178], [266, 226], [284, 280], [266, 338], [250, 404]]);
const cx = y => { for (let i = 0; i < CANAL.length - 1; i++) if (y >= CANAL[i][1] && y <= CANAL[i + 1][1]) return CANAL[i][0] + (CANAL[i + 1][0] - CANAL[i][0]) * (y - CANAL[i][1]) / (CANAL[i + 1][1] - CANAL[i][1]); return 260; };
const MAIN = smooth([[-10, 268], [44, 262], [84, 240], [112, 210], [146, 196], [180, 186], [206, 166], [216, 160]]), MOUNT = smooth([[146, 196], [140, 166], [152, 134], [180, 108], [188, 72], [172, 38], [176, -10]]);
const WATER = smooth([[262, 42], [232, 82], [208, 122], [205, 166], [224, 214], [246, 262], [246, 302], [228, 344]]);
const EDO_ROAD = [MAIN, MOUNT], LANES = [WATER, smooth([[84, 240], [88, 282], [116, 318], [164, 330], [228, 344]]), smooth([[146, 196], [150, 236], [174, 264], [210, 270], [247, 280]]), smooth([[150, 236], [122, 262], [128, 292], [164, 330]]), smooth([[180, 108], [206, 112], [216, 106]]), smooth([[112, 210], [98, 178], [96, 140]]), smooth([[262, 42], [240, 27], [208, 32], [178, 50]])];
const AVENUE = smooth([[264, 160], [304, 166], [346, 186], [402, 202], [466, 196]]), NORTH = smooth([[346, 186], [342, 138], [356, 88], [400, 56], [456, 50], [510, 58]]), SOUTH = smooth([[346, 186], [336, 236], [352, 290], [396, 330], [444, 324], [474, 284], [476, 236], [466, 196], [472, 146], [474, 98], [456, 50]]), STAR = smooth([[346, 186], [384, 152], [426, 122], [474, 98]]), EAST = smooth([[476, 240], [494, 236], [510, 238]]);
const TOKYO = [AVENUE, NORTH, SOUTH, STAR, EAST, smooth([[440, 284], [474, 284]])], ALLEYS = [smooth([[330, 30], [314, 68], [284, 108], [268, 134], [268, 160], [276, 196], [300, 234], [314, 282], [298, 336], [286, 366]]), smooth([[284, 108], [312, 118], [344, 122]]), smooth([[300, 234], [320, 232], [336, 236]]), smooth([[312, 290], [332, 300], [358, 298]]), smooth([[286, 366], [318, 369], [356, 366], [388, 354], [398, 332]]), smooth([[330, 30], [352, 22], [384, 30], [400, 54]]), smooth([[402, 202], [396, 228], [412, 246], [440, 249], [476, 243]])];
const WALLS = [[[322, 7], [400, 7], [466, 10], [495, 32]], [[495, 76], [496, 120], [496, 180], [495, 222]], [[495, 254], [494, 320], [474, 366], [410, 384], [340, 384], [282, 384]]].map(smooth);
const all = [...EDO_ROAD, ...LANES, ...TOKYO, ...ALLEYS], boxes = [];
const gap = (x, y, set = all) => Math.min(...set.map(p => near(p, x, y)));
const wide = (p, w, col, extra = "") => `<path d="M${p.map(([x, y]) => X(x) + " " + Y(y)).join("L")}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
// Boxes that may not overlap, turned any way
const corners = (x, y, w, h, r) => { const c = Math.cos(r), s = Math.sin(r); return [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => [x + a * w / 2 * c - b * h / 2 * s, y + a * w / 2 * s + b * h / 2 * c]); };
const apart = (A, B) => [A, B].some(P => [0, 1].some(i => { const n = [P[i + 1][1] - P[i][1], P[i][0] - P[i + 1][0]], d = Q => Q.map(q => q[0] * n[0] + q[1] * n[1]); const a = d(A), b = d(B); return Math.max(...a) < Math.min(...b) || Math.max(...b) < Math.min(...a); }));
const fits = (x, y, w, h, r, m = 1) => { const c = corners(x, y, w + m, h + m, r); return boxes.every(b => apart(b, c)); };
const take = (x, y, w, h, r) => boxes.push(corners(x, y, w, h, r));
const offRoad = (x, y, w, h, r) => [...corners(x, y, w, h, r), ...corners(x, y, w, 0.1, r), ...corners(x, y, 0.1, h, r)].every(([a, b]) => WALLS.every(p => near(p, a, b) > 2.6) && a < 494 && EDO_ROAD.every(p => near(p, a, b) > 4.8) && LANES.every(p => near(p, a, b) > 2.9) && TOKYO.every(p => near(p, a, b) > 7.8) && ALLEYS.every(p => near(p, a, b) > 3.2));
const dry = (x, y, w, h, r, m = 17) => corners(x, y, w, h, r).every(([a, b]) => near(CANAL, a, b) > m);

ground("#9179c4", ["#876fba", "#9b85cc", "#8069b3"]);
for (const [x, y, r] of [[18, 214, 17], [16, 182, 14], [22, 306, 18], [44, 300, 11], [40, 202, 11]]) { put(blob(x, y, r, "#8fc3bd", 0.1, 'stroke="#7c8a4a" stroke-width="5"')); for (let i = -r * 0.6; i < r * 0.6; i += 4) put(`<path d="M${X(x - r * 0.65)} ${Y(y + i)}h${r * 1.3 * S}" stroke="#5f9a4e" stroke-width="4" stroke-dasharray="3 7"/>`); }
const EAST_SIDE = `M${CANAL.map(([x, y]) => X(x) + " " + Y(y)).join("L")}L${X(520)} ${Y(404)}L${X(520)} ${Y(-14)}Z`;
put(`<path d="${EAST_SIDE}" fill="#b9b8ba"/>`);
// Stone paving lies round the streets of the old part
put(...[...EDO_ROAD.map(p => p.filter(q => q[0] > 46 && q[1] > 30)), ...LANES].map(p => wide(p, 36, "#b7bbd0")));
// The hill with the dojo on top
for (const [k, c] of [[46, "#7d65b0"], [38, "#8b74bf"], [30, "#9a85cb"], [22, "#ab98d8"]]) put(`<ellipse cx="${X(88)}" cy="${Y(122)}" rx="${k * S}" ry="${k * 0.88 * S}" fill="${c}" stroke="#5d478c" stroke-width="3" transform="rotate(-24 ${X(88)} ${Y(122)})"/>`);
// Canal
put(wide(CANAL, 34, "#77708a"), wide(CANAL, 28, "#4f93b8"), wide(CANAL, 14, "#62a6c8"));
for (const y of [20, 66, 106, 206, 250, 300, 356]) put(`<path d="M${X(cx(y) - 2)} ${Y(y)}q8 -8 20 0t20 0" fill="none" stroke="#dff4ff" stroke-width="3" opacity="0.8"/>`);
put(...LANES.map(p => wide(p, 6, "#6a6488")), ...EDO_ROAD.map(p => wide(p, 10, "#4a4568")), ...LANES.map(p => wide(p, 4.6, "#e2e2ee")), ...EDO_ROAD.map(p => wide(p, 8, "#8e89ab")));
put(...ALLEYS.map(p => wide(p, 7, "#7a4a40")), ...ALLEYS.map(p => wide(p, 5.4, "#c08a76")), ...TOKYO.map(p => wide(p, 14.6, "#e2dfdc")), ...TOKYO.map(p => wide(p, 11, "#55555c")), ...TOKYO.map(p => wide(p, 0.5, "#f1ecd8", 'stroke-dasharray="14 14"')));

const R = (w, h, col, extra = INK, x = 0, y = 0) => `<rect x="${(x - w / 2) * S}" y="${(y - h / 2) * S}" width="${w * S}" height="${h * S}" fill="${col}" ${extra}/>`;
const deg = r => r * 57.2958;
const drop = (x, y, w, h, r, n) => `<g opacity="0.28">${Array.from({ length: Math.ceil(n) }, (_, i) => at(x + i + 1, y + i + 1, deg(r), R(w, h, "#1c1a22", ""))).join("")}</g>`;
const edo = (x, y, w, h, r, col) => put(drop(x, y, w, h, r, 1.5), at(x, y, deg(r), R(w, h, col) + Array.from({ length: Math.floor(w / 2) }, (_, i) => `<path d="M${(-w / 2 + 1 + i * 2) * S} ${-h / 2 * S}v${h * S}" stroke="#000" opacity="0.18" stroke-width="2"/>`).join("") + R(w, h / 2, "#000", 'opacity="0.15"', 0, h / 4) + R(w + 1, 1.2, "#f0e6cf", 'stroke="#2b2116" stroke-width="1.5"')));
const tower = (x, y, w, h, r, col, tall, neon) => put(drop(x, y, w, h, r, tall), at(x, y, deg(r), R(w, h, col) + R(w - 2.4, h - 2.4, "none", 'stroke="#fff" stroke-width="2" opacity="0.45"') + [0, 1].map(() => R(2.6, 2, "#e9e7e3", 'stroke="#2b2116" stroke-width="1.2"', (rnd() - 0.5) * w * 0.6, (rnd() < 0.5 ? -1 : 1) * h * 0.33)).join("") + (neon ? R(w, 1.8, neon, "", 0, h / 2 - 0.6) : "")));
// A spot beside a street: t along it (0 to 1), side -1 or 1, d metres from the middle. The front faces the street.
const beside = (p, t, side, d) => { const i = Math.max(0, Math.min(p.length - 2, Math.floor(t * (p.length - 1)))), [ax, ay] = p[i], [bx, by] = p[i + 1], l = Math.hypot(bx - ax, by - ay), f = t * (p.length - 1) - i, ux = (bx - ax) / l, uy = (by - ay) / l; return [ax + (bx - ax) * f - uy * side * d, ay + (by - ay) * f + ux * side * d, Math.atan2(uy, ux) + (side > 0 ? Math.PI : 0)]; };
const ROOFS = ["#33406e", "#3d4b7c", "#2c3760", "#46406e", "#3a3558"], FLAT = ["#5d74c9", "#d9a93a", "#d65a72", "#8f9fd8", "#e58fb5", "#4fae9a", "#c9c4d8"], NEON = ["#ff4fa0", "#35d0ff", "#ffd23f", "#9b6bff"], pick = a => a[Math.floor(rnd() * a.length)];
const texts = [], lab = (x, y, t, sub = "", size = 20) => texts.push([x, y + 1.5, t, sub, size]);

// === The places ===
take(46, 261, 12, 34, 0);
const place = (p, t, side, w, h, road, draw, t1, t2, size) => { const [x, y, r] = beside(p, t, side, road + h / 2); take(x, y, w, h, r); draw(x, y, w, h, r); if (t1) lab(x, y, t1, t2, size); return [x, y, r]; };
const E = c => (...a) => edo(...a, c), T = (c, tall, n) => (...a) => tower(...a, c, tall, n);
take(90, 126, 44, 36, -0.4); put(at(90, 126, -23, R(42, 34, "#d9d3e6", 'stroke="#3a3558" stroke-width="5"'))); edo(87, 119, 32, 14, -0.4, "#2f3a52"); lab(94, 133, "Dojo", "katana", 21);
place(MAIN, 0.43, -1, 28, 18, 6, E("#5b3f8c"), "Inn", "the old man", 20);
const [px, py] = place(MAIN, 0.40, 1, 26, 20, 6, (x, y, w, h, r) => put(at(x, y, deg(r), R(w, h, "#9690b2", 'stroke="#4a4568" stroke-width="3"') + [0, 1, 2, 3, 4].map(i => `<path d="M${(-11 + i * 5.5) * S} ${-h / 2 * S}v32" stroke="#f2ead2" stroke-width="3"/>`).join("") + R(3.4, 6.4, "#39508c", INK, -8, -5.5) + R(3.4, 6.4, "#a8392e", INK, 3, -5.5))), "Parking", "", 18);
const oil = place(LANES[2], 0.30, 1, 20, 14, 4, E("#2a2a3c"), "Oil shop", "", 18);
for (const t of [0.56, 0.64, 0.72]) { const [x, y, r] = place(WATER, t, 1, 19, 13, 4, E("#7a3f78")); for (let i = -1; i < 2; i++) { const c = Math.cos(r), s = Math.sin(r); put(circ(x + i * 5 * c - 7.5 * s, y + i * 5 * s + 7.5 * c, 1.2, "#e8432e", INK)); } if (t === 0.64) lab(x, y, "Sake bars", "", 21); }
const fish = place(WATER, 0.93, 1, 22, 14, 4, E("#5c7a8a"), "Fisherman", "sushi", 18);
place(NORTH, 0.50, 1, 36, 40, 9, T("#d9432f", 9, "#ffd23f"), "MagicBurger", "head office", 20);
place(NORTH, 0.73, 1, 36, 34, 9, T("#4b3f86", 10, "#ff4fa0"), "MysticalEast", "head office", 20);
place(STAR, 0.62, 1, 34, 30, 9, T("#b98a3c", 7, "#35d0ff"), "Head office", "yours to pick", 18);
place(AVENUE, 0.80, -1, 34, 26, 9, T("#3d7f7a", 7, "#9dff6b"), "Head office", "yours to pick", 18);
const rent = place(AVENUE, 0.30, -1, 30, 17, 9, T("#d97fa6", 4, "#ffffff"), "Rent-a-", "Girlfriend", 18);
place(AVENUE, 0.60, 1, 30, 20, 9, T("#c9573c", 2, "#ffd23f"), "MagicBurger", "", 18); place(AVENUE, 0.83, 1, 30, 20, 9, T("#6a4f8c", 2, "#c79bff"), "Night shop", "", 18);
place(ALLEYS[2], 0.45, -1, 30, 18, 4.5, T("#8d3f8f", 4, "#ff4fa0"), "Karaoke", "", 20); place(ALLEYS[0], 0.745, -1, 28, 18, 4.5, T("#4c4aa0", 4, "#35d0ff"), "Karaoke", "", 20);
place(SOUTH, 0.13, -1, 30, 22, 9, T("#7a8288", 2, "#f2a33a"), "Garage", "", 18);
take(418, 282, 62, 46, -0.12); put(at(418, 282, -7, R(62, 46, "#67676e", 'stroke="#3d3d42" stroke-width="3"') + `<rect x="${-23 * S}" y="${-15 * S}" width="${46 * S}" height="${30 * S}" rx="56" fill="#8fae6a" stroke="#f1ecd8" stroke-width="4"/>` + R(5.5, 31, "#67676e", "") + [0, 1, 2, 3, 4, 5].map(i => `<circle cx="${(-20 + i * 8) * S}" cy="${19 * S}" r="4" fill="#f2832a" ${INK}/>`).join("") + R(6.4, 3.4, "#39508c", INK, -14, -19))); lab(418, 282, "Driving school", "", 21);
place(ALLEYS[1], 0.55, -1, 44, 16, 4.5, (x, y, w, h, r) => put(at(x, y, deg(r), R(w, h, "#c9c6c6", 'stroke="#77757a" stroke-width="3"') + Array.from({ length: 9 }, (_, i) => R(3.4, 4, ["#e8432e", "#35a7d6", "#f2c14e", "#4fae5a"][i % 4], 'stroke="#2b2116" stroke-width="1.5"', -19 + i * 4.8, 5) + R(3.4, 4, ["#4fae5a", "#e8432e", "#35a7d6", "#f2c14e"][i % 4], 'stroke="#2b2116" stroke-width="1.5"', -19 + i * 4.8, -5)).join(""))), "Vending machines", "", 18);

// === Boathouses: between the winding lane and the water, each with its boat ===
const BRIDGE = [240, 160];
for (let t = 0.10; t < 0.99; t += 0.0385) { const [x, y, r] = beside(WATER, t, -1, 0), [nx, ny] = beside(WATER, t, -1, 1), dx = nx - x, dy = ny - y; let d = 4; while (d < 40 && near(CANAL, x + dx * d, y + dy * d) > 13) d++; const len = Math.min(d - 3.4, 17); const mx = x + dx * (3.6 + len / 2), my = y + dy * (3.6 + len / 2);
	if (len < 7 || Math.hypot(mx - BRIDGE[0], my - BRIDGE[1]) < 23 || !fits(mx, my, 8.4, len, r) || !offRoad(mx, my, 8, len - 1, r)) continue; take(mx, my, 8.4, len, r);
	edo(mx, my, len, 8.2, r + Math.PI / 2, pick(["#4a5a78", "#55648a", "#3f4d70"])); const bx = x + dx * (6.5 + len + 3), by = y + dy * (6.5 + len + 3); put(at(bx, by, deg(Math.atan2(dy, dx)), `<path d="M-18 -7Q0 -10 20 0Q0 10 -18 7Z" fill="#a8673f" ${INK}/><path d="M-10 0H8" stroke="#f0e6cf" stroke-width="3"/>`)); }

// === All the other houses: in rows, turned with the street ===
function row(p, road, make, from = 0.02, to = 0.98, setback = 0) { for (const side of [-1, 1]) for (let t = from; t < to; t += 0.006) { const [w, h] = make(), [x, y, r] = beside(p, t, side, road + h / 2 + setback); if (x < 52 && p === MAIN || y < 40 && p === MOUNT || y < 16 || y > 374 || x > 486) continue;
	const old = x < cx(Math.max(0, Math.min(389, y))); if (!dry(x, y, w, h, r) || !offRoad(x, y, w, h, r) || !fits(x, y, w, h, r, 1.2)) continue; if (old && Math.hypot((x - 88) / 45, (y - 122) / 42) < 1) continue; take(x, y, w, h, r); old ? edo(x, y, w, h, r, pick(ROOFS)) : tower(x, y, w, h, r, pick(FLAT), 2 + rnd() * 4, rnd() < 0.8 ? pick(NEON) : ""); } }
const old = () => [10 + rnd() * 5, 9 + rnd() * 3], neu = () => [14 + rnd() * 9, 13 + rnd() * 7], shop = () => [10 + rnd() * 5, 10 + rnd() * 4];
EDO_ROAD.forEach(p => row(p, 5.6, old)); LANES.forEach(p => row(p, 3.8, old));
TOKYO.forEach(p => row(p, 8.6, neu)); ALLEYS.forEach(p => row(p, 4, shop));

// Check: every building must stand on a street, lane or alley (at most 4 m from its edge).
const lone = boxes.filter(b => { const pts = b.flatMap((p, i) => { const q = b[(i + 1) % 4]; return [0, 0.25, 0.5, 0.75].map(f => [p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f]); });
	const edge = (set, half) => Math.min(...pts.map(([x, y]) => gap(x, y, set) - half)); return Math.min(edge(EDO_ROAD, 4), edge(LANES, 2.3), edge(TOKYO, 7.3), edge(ALLEYS, 2.7)) > 4; });
console.log(boxes.length + " buildings, without a street: " + lone.length, lone.map(b => [(b[0][0] + b[2][0]) / 2, (b[0][1] + b[2][1]) / 2].map(Math.round).join(",")).join("  "));

// Purple cherry trees, petals and lanterns
const free = (x, y, r) => boxes.every(b => apart(b, corners(x, y, r * 2, r * 2, 0))) && gap(x, y, EDO_ROAD) > r + 5 && gap(x, y, LANES) > r + 2;
const cherry = (x, y, r) => { for (let i = 0; i < 16; i++) { const a = rnd() * 6.283, d = r * (0.8 + rnd() * 1.1); put(circ(x + Math.cos(a) * d, y + Math.sin(a) * d, 0.45, i % 2 ? "#f2a9e0" : "#e58fd6")); }
	put(circ(x + 1, y + 1.4, r, "#1c1a22", 'opacity="0.3"')); for (let i = 0; i < 6; i++) { const a = i * 1.047; put(circ(x + Math.cos(a) * r * 0.45, y + Math.sin(a) * r * 0.45, r * 0.62, ["#d265b8", "#e380cb", "#da72c1"][i % 3])); } put(circ(x - r * 0.2, y - r * 0.25, r * 0.6, "#f09fdb"), circ(x - r * 0.35, y - r * 0.4, r * 0.28, "#fbd5f1")); };
for (let i = 0, n = 0; i < 6000 && n < 46; i++) { const x = 46 + rnd() * 200, y = 34 + rnd() * 326, r = 4.2 + rnd() * 2.8; if (x < cx(y) - 22 && free(x, y, r * 0.85) && (gap(x, y, [...EDO_ROAD, ...LANES]) < 22 || Math.hypot(x - 88, y - 122) < 44)) { take(x, y, r * 2.4, r * 2.4, 0); cherry(x, y, r); n++; } }
const lamp = (p, t, side, d) => { const [x, y] = beside(p, t, side, d); if (boxes.every(b => apart(b, corners(x, y, 1, 1, 0))) && gap(x, y) > 2.6) put(circ(x, y, 3.4, "#ffd76a", 'opacity="0.4"'), circ(x, y, 1.2, "#ffb52e", 'stroke="#2b2116" stroke-width="1.5"')); };
for (let t = 0.2; t < 1; t += 0.055) { lamp(MAIN, t, -1, 5); lamp(MOUNT, t - 0.12, 1, 5); } for (let t = 0.04; t < 1; t += 0.06) lamp(WATER, t, 1, 3.2);
const street = (p, t, side) => { const [x, y] = beside(p, t, side, 8); if (boxes.every(b => apart(b, corners(x, y, 2.5, 2.5, 0))) && TOKYO.every(q => near(q, x, y) > 7) && ALLEYS.every(q => near(q, x, y) > 5)) put(circ(x + 0.7, y + 1, 2.4, "#1c1a22", 'opacity="0.3"'), circ(x, y, 2.4, rnd() < 0.4 ? "#d9a441" : "#5f9a62"), circ(x - 0.6, y - 0.7, 1, "#fff", 'opacity="0.25"')); };
for (const p of [AVENUE, NORTH, STAR, SOUTH]) for (let t = 0.06; t < 0.97; t += p === SOUTH ? 0.034 : 0.085) for (const s of [-1, 1]) street(p, t, s);

// The gate, the way to the mountain, the bridge, the crossing
for (const y of [251, 272]) put(circ(48, y, 2.4, "#b3332a", INK)); put(rect(48, 261.5, 4, 25, -8, "#b3332a"), rect(51.4, 261.2, 1.8, 21, -8, "#7d221c"));
for (const x of [163, 185]) put(circ(x, 34, 2.2, "#b3332a", INK)); put(rect(174, 34, 28, 3.4, 4, "#b3332a"));
put(rect(BRIDGE[0] + 1, BRIDGE[1] + 2.5, 50, 14, 0, "#1c1a22", 'opacity="0.3"'), rect(...BRIDGE, 50, 12, 0, "#c23a2e")); for (let i = -23; i <= 23; i += 3) put(rect(BRIDGE[0] + i, BRIDGE[1], 0.4, 9, 0, "#6f1d16", "")); for (const x of [-24, -8, 8, 24]) for (const y of [-6, 6]) put(circ(BRIDGE[0] + x, BRIDGE[1] + y, 1.3, "#f2c14e", INK));
put(circ(346, 186, 9, "#55555c")); for (const [p, t] of [[AVENUE, 0.43], [AVENUE, 0.56], [NORTH, 0.065], [SOUTH, 0.033], [STAR, 0.085]]) { const [x, y, r] = beside(p, t, -1, 0); put(at(x, y, deg(r) + 90, [-4, -2, 0, 2, 4].map(i => `<rect x="${i * S - 3}" y="-9" width="6" height="18" fill="#f4f1ea"/>`).join(""))); }
put(at(346, 186, 20, `<path d="M-22 0H22M0 -22V22" stroke="#f4f1ea" stroke-width="12" stroke-dasharray="5 5"/>`));
// The edge
for (let i = 0; i < 900; i++) { const t = rnd() * 3, d = rnd() * 24; const [x, y] = t < 1 ? [rnd() * (cx(6) - 24), d] : t < 2 ? [rnd() * 12, rnd() * HM] : [rnd() * (cx(378) - 22), HM - d]; if (gap(x, y) > 10 && near(CANAL, x, y) > 22 && boxes.every(b => apart(b, corners(x, y, 6, 6, 0))) && !(x < 34 && y > 168 && y < 324)) put(tree(x, y, 4 + rnd() * 3, ["#3f7f6b", "#4a8f74", "#356e60", "#57a083"])); }
put(...WALLS.map(p => wide(p, 4, "#6f6e74")));
const CLASS = { witch: "#c0392f", wizard: "#2f8f3e", knight: "#2f66c4" };
const spot = (x, y, who, letter) => put(`<g transform="translate(${X(x)} ${Y(y)})"><rect x="-17" y="-17" width="34" height="34" rx="8" transform="rotate(45)" fill="${CLASS[who]}" stroke="#fff" stroke-width="3"/><text y="7" font-size="20" font-weight="800" fill="#fff" text-anchor="middle">${letter}</text></g>`);
spot(70, 112, "knight", "K"); spot(oil[0] - 9, oil[1] - 8, "witch", "W"); spot(rent[0] + 16, rent[1] - 8, "wizard", "W");
frame();

put(`<text x="${X(112)}" y="${Y(70)}" font-size="48" font-weight="800" text-anchor="middle" ${HALO}>Old Edo</text><text x="${X(410)}" y="${Y(30)}" font-size="44" font-weight="800" text-anchor="middle" ${HALO}>The New City</text>`);
for (const t of texts) label(...t);
label(240, 150, "The bridge", "", 21); label(cx(90) + 2, 90, "Canal", "", 21); label(48, 246, "gate", "", 17); label(330, 203, "Big Crossing", "", 19);
way(5, 281, "&#8592; to the City", "start"); way(164, 22, "to Mount Juji &#8593;", "end"); way(496, 46, "to the Automan Outpost &#8594;", "end"); way(496, 250, "to the Secret Tunnels &#8594;", "end");
const diamond = c => `<rect x="15" y="-13" width="26" height="26" rx="6" transform="rotate(45 28 0)" fill="${CLASS[c]}" stroke="#fff" stroke-width="3"/>`;
panel("Subadoo", [[dash("#4a4568", 28) + dash("#8e89ab", 22), "Stone road (you can drive)"], [dash("#6a6488", 18) + dash("#e2e2ee", 13), "Lanes, on foot"], [dash("#e2dfdc", 32) + dash("#55555c", 22), "City street (you can drive)"], [dash("#7a4a40", 20) + dash("#c08a76", 15), "Shopping alleys, on foot"],
	['<circle cx="28" r="17" fill="#e380cb"/><circle cx="24" cy="-5" r="8" fill="#fbd5f1"/>', "Cherry trees"], ['<circle cx="28" r="13" fill="#ffd76a" opacity="0.45"/><circle cx="28" r="6" fill="#ffb52e" stroke="#2b2116" stroke-width="1.5"/>', "Stone lanterns"], [diamond("knight"), "Knight: the katana"], [diamond("witch"), "Witch: the Curse of Oil"], [diamond("wizard"), "Wizard: Rent-a-Girlfriend"], ['<circle cx="28" r="17" fill="#3f7f6b"/>', "Bamboo: the edge"], [dash("#9179c4", 26), "Purple grass"], [dash("#6f6e74", 14), "City wall: the edge"]],
	"", [], "subadoo_map.svg");
console.log(W, H);
