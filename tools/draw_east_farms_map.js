// Draws docs/east_farms_map.svg: the East Farms, between the City's Avenue gate and Subadoo (560 x 580 m, north is up;
// GDD §48). x and y are the world's x - 1200 and z + 5620.   node tools/draw_east_farms_map.js   (then svg to png)
const fs = require("fs"), path = require("path");
const S = 3.6, MX = 60, MY = 60, WM = 560, HM = 580, W = MX * 2 + WM * S + 620, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 71, o = [];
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

const MAIN = smooth([[92, 516], [102, 482], [118, 440], [166, 406], [232, 392], [276, 346], [256, 290], [290, 240], [350, 232], [392, 276], [440, 292], [484, 256], [575, 246]]);
const LANES = [smooth([[166, 406], [150, 345], [176, 285], [184, 215], [226, 150], [286, 128], [312, 180], [290, 240]]), smooth([[232, 392], [246, 440], [236, 478]]), smooth([[392, 276], [410, 222], [398, 168]]), smooth([[176, 285], [216, 296], [256, 290]])];
const ALL = [MAIN, ...LANES], STREAM = smooth([[392, -30], [380, 10], [344, 96], [354, 170], [344, 232], [332, 300], [350, 360], [330, 440], [312, 566]]);
const EDGE = [[36, 466], [82, 320], [130, 190], [190, 50], [270, 34], [360, 30], [446, 78], [520, 170], [560, 215], [560, 290], [520, 322], [440, 360], [390, 440], [340, 520], [310, 560]];
const inside = (p, x, y) => { let c = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if ((p[i][1] > y) !== (p[j][1] > y) && x < (p[j][0] - p[i][0]) * (y - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) c = !c; return c; };
const roadGap = (x, y) => Math.min(...ALL.map(p => near(p, x, y)));

ground("#8fb45c", ["#84aa54", "#9bbf67", "#a5c470"]);
// === Fields ===
let fid = 0;
const shape = p => "M" + p.map(([x, y]) => X(x) + " " + Y(y)).join("L") + "Z";
const FIELDS = [];
function field(p, rot, base, row, gap, plant) {
	const id = "f" + fid++, cx = p.reduce((a, q) => a + q[0], 0) / p.length, cy = p.reduce((a, q) => a + q[1], 0) / p.length; let s = "";
	FIELDS.push(p);
	for (let v = -130; v < 130; v += gap) s += `<path d="M${-130 * S} ${(v * S).toFixed(1)}H${130 * S}" stroke="${row}" stroke-width="${(gap * 0.42 * S).toFixed(1)}"/>`;
	put(`<clipPath id="${id}"><path d="${shape(p)}"/></clipPath><g clip-path="url(#${id})"><path d="${shape(p)}" fill="${base}"/>${at(cx, cy, rot, s)}</g><path d="${shape(p)}" fill="none" stroke="#5f7a3a" stroke-width="7" stroke-linejoin="round"/>`);
	if (plant) { const a = rot / 57.3; for (let v = -130; v < 130; v += plant[0]) for (let u = -130; u < 130; u += plant[0]) { const x = cx + u * Math.cos(a) - v * Math.sin(a), y = cy + u * Math.sin(a) + v * Math.cos(a); if ([[-3, 0], [3, 0], [0, 3], [0, -3]].every(([i, j]) => inside(p, x + i, y + j)) && rnd() > 0.12) put(plant[1](x + rnd() - 0.5, y + rnd() - 0.5)); } }
}
const pumpkin = (x, y, r = 1.7) => circ(x + 0.5, y + 0.7, r, "#2a2a12", 'opacity="0.35"') + circ(x, y, r, "#e8801f", 'stroke="#7a3a0a" stroke-width="1.5"') + at(x, y, 0, `<ellipse rx="${r * 0.4 * S}" ry="${r * S}" fill="none" stroke="#a9530f" stroke-width="1.5"/>`) + circ(x, y, r * 0.22, "#3f6b25");
const cabbage = (x, y) => circ(x, y, 1.5, "#7fbf5a", 'stroke="#3d6b2c" stroke-width="1.2"') + circ(x, y, 0.7, "#b9e08d"), sunflower = (x, y) => circ(x, y, 1.6, "#f6c62c") + circ(x, y, 0.75, "#5a3716");
const WHEAT = ["#dcb54a", "#c79d35"], CORN = ["#6f9a3c", "#4f7a2b"], SOIL = ["#8a6238", "#785330"];
const PUMPKINS = [[262, 412], [290, 374], [314, 344], [326, 366], [320, 428], [296, 506], [256, 506], [260, 462]];
field(PUMPKINS, 22, ...SOIL, 6, [6, (x, y) => pumpkin(x, y)]);
field([[144, 432], [176, 420], [226, 408], [234, 440], [222, 470], [196, 490], [138, 470]], -14, ...SOIL, 5, [5, cabbage]);
field([[62, 440], [94, 342], [136, 344], [150, 396], [106, 432]], 70, ...WHEAT, 4);
field([[104, 318], [148, 196], [172, 218], [162, 282], [140, 330]], 70, ...CORN, 4);
field([[196, 224], [234, 166], [256, 200], [246, 274], [214, 282], [190, 272]], -20, ...WHEAT, 4);
field([[246, 158], [280, 142], [298, 182], [280, 228], [256, 262], [268, 200]], 60, "#6f9a3c", "#5b8633", 6, [6, sunflower]);
field([[172, 304], [212, 310], [244, 306], [260, 344], [224, 378], [174, 390], [162, 346]], 10, ...WHEAT, 4);
field([[352, 264], [390, 292], [424, 306], [412, 346], [374, 366], [362, 340], [346, 300]], 55, ...CORN, 4);
// Orchard in rows, and the cows' meadow inside a fence
const ORCHARD = [[206, 118], [230, 62], [290, 48], [338, 52], [326, 100], [300, 114], [240, 130]], MEADOW = [[372, 56], [432, 92], [494, 172], [500, 226], [474, 244], [430, 262], [424, 190], [416, 146], [362, 130]];
put(`<path d="${shape(ORCHARD)}" fill="#a3c96f"/>`, `<path d="${shape(MEADOW)}" fill="#a9cf74"/><path d="${shape(MEADOW)}" fill="none" stroke="#6b4526" stroke-width="5"/><path d="${shape(MEADOW)}" fill="none" stroke="#e9d6a4" stroke-width="5" stroke-dasharray="3 20"/>`);
// === Water, roads ===
put(wide(STREAM, 12, "#4d7a4a"), wide(STREAM, 9, "#4f9fc2"), wide(STREAM, 3, "#8cc8de", 'opacity="0.6"'));
put(...LANES.map(p => wide(p, 6, "#7d5a35")), ...LANES.map(p => wide(p, 4.6, "#d3aa70")), wide(MAIN, 11, "#6f6a5f"), wide(MAIN, 9, "#a8a297"), wide(MAIN, 0.6, "#f3ecd6", 'stroke-dasharray="14 12"'));
put(at(345, 232.5, 2, R(18, 13, "#8a5a34") + R(18, 9, "#a8a297", "")));
// The City's wall and moat in the south-west, with the gate
const wall = (d) => [[-20, 452 + d], [440, 618 + d]]; put(wide(wall(0), 14, "#4f9fc2"), wide(wall(18), 14, "#7c9a5a"), wide(wall(24), 9, "#4b4640"), wide(wall(24), 6, "#9a958a")); put(at(98, 496, 20, R(13, 17, "#8a5a34") + R(10, 17, "#a8a297", "")), at(92, 516, 20, R(22, 12, "#e2cf9a") + R(6, 14, "#6f7690", INK, -11) + R(6, 14, "#6f7690", INK, 11)));

// === Buildings: [x, y, w, h, turn, roof, name]; every one must stand on a road ===
const B = [], build = (x, y, w, h, r, c, name) => { B.push({ x, y, w, h, r, name }); };
const by = (p, t, side, w, h, c, name, gap = 2.5) => { const [x, y, a] = beside(p, t, side, (p === MAIN ? 5.5 : 3) + gap + h / 2); build(x, y, w, h, deg(a), c, name); };
const RED = "#a8402f", BROWN = "#9a6a3c", STRAW = "#c9a24e", GREY = "#7c7f8c";
by(MAIN, 0.17, 1, 12, 9, BROWN, "house"); by(MAIN, 0.205, 1, 11, 9, STRAW, "house"); by(MAIN, 0.185, -1, 12, 9, STRAW, "house"); by(MAIN, 0.285, -1, 12, 9, BROWN, "house"); by(MAIN, 0.32, 1, 11, 9, RED, "house");
by(LANES[0], 0.1, -1, 11, 9, STRAW, "house"); by(LANES[0], 0.3, -1, 12, 9, BROWN, "house"); by(LANES[0], 0.42, 1, 11, 9, STRAW, "house"); by(LANES[0], 0.87, -1, 12, 9, BROWN, "house");
by(LANES[1], 0.86, 1, 24, 15, RED, "Pumpkin barn"); by(LANES[1], 0.66, -1, 13, 10, STRAW, "Pumpkin farmhouse");
by(LANES[2], 0.93, -1, 26, 15, RED, "Cow barn"); by(LANES[2], 0.62, -1, 14, 10, BROWN, "Cow farmhouse");
by(LANES[0], 0.66, -1, 24, 14, RED, "Orchard barn"); by(LANES[0], 0.76, 1, 13, 10, STRAW, "Orchard farmhouse");
by(LANES[3], 0.22, -1, 13, 10, STRAW, "Miller's house"); by(MAIN, 0.6, 1, 13, 7, "#3f8f6a", "Farm stand", 3);
const MILL = [222, 279]; B.push({ x: MILL[0], y: MILL[1], w: 13, h: 13, r: 0, name: "Windmill" });
for (const b of B) put(blob(b.x, b.y, Math.max(b.w, b.h) * 0.78, "#c9a66c", 0.08)); put(...LANES.map(p => wide(p, 4.6, "#d3aa70")), wide(MAIN, 11, "#6f6a5f"), wide(MAIN, 9, "#a8a297"), wide(MAIN, 0.6, "#f3ecd6", 'stroke-dasharray="14 12"'), at(345, 232.5, 2, R(18, 13, "#8a5a34") + R(18, 9, "#a8a297", "")));
const COL = { "Farm stand": "#3f8f6a" }; 
for (const b of B) if (b.name !== "Windmill") { const barn = /barn/.test(b.name), c = barn ? "#a8402f" : b.name === "Farm stand" ? COL[b.name] : [BROWN, STRAW, "#8f5a3a", GREY][Math.floor(rnd() * 4)]; put(house(b.x, b.y, b.w, b.h, b.r, c)); if (barn) put(at(b.x, b.y, b.r, `<path d="M${-b.w * S / 2} 0H${b.w * S / 2}" stroke="#f3ecd6" stroke-width="5"/>`), circ(b.x, b.y, 1.6, "#e9d6a4", INK)); }
put(circ(MILL[0] + 1, MILL[1] + 1.5, 6.5, "#1c2a18", 'opacity="0.35"'), circ(...MILL, 6.5, "#e9dfc6", INK), circ(...MILL, 4.4, "#8f5a3a", INK), at(...MILL, 28, [0, 90, 180, 270].map(a => `<g transform="rotate(${a})">${R(3.4, 13, "#f6eed8", INK, 1.2, -9.5)}${R(0.6, 16, "#5b3a1c", "", 0, -8)}</g>`).join("") + `<circle r="5" fill="#5b3a1c"/>`));
// Gas station and burger place on the last bend, on tarmac
put(wide([[458, 290], [466, 300]], 9, "#a8a297"), wide([[508, 254], [512, 268]], 9, "#a8a297"), at(474, 305, -22, R(42, 26, "#a5a09a")), at(518, 276, -2, R(40, 24, "#a5a09a")));
put(at(480, 311, -22, R(13, 8, "#d13b3b")), at(467, 301, -22, R(15, 9, "#f3f0e8") + R(2, 5, "#d13b3b", INK, -3) + R(2, 5, "#d13b3b", INK, 3)), at(526, 278, -2, R(15, 11, "#6f35c9") + R(15, 2, "#f2c14e", "", 0, -4.5)), ...[503, 508, 513].map((x, i) => at(x, 281, 0, R(3.4, 7, ["#c93a3a", "#e9e9ee", "#3b68b0"][i]))));
// Things in the fields
const cow = (x, y, r) => at(x, y, r, `<ellipse rx="${2.2 * S}" ry="${1.2 * S}" fill="#fff" ${INK}/><ellipse cx="4" cy="-1" rx="${0.8 * S}" ry="${0.6 * S}" fill="#2b2116"/><circle cx="${-2.5 * S}" r="${0.8 * S}" fill="#4a3526" ${INK}/>`);
for (const [x, y, r] of [[386, 84, 20], [402, 104, 200], [428, 118, 60], [446, 150, 10], [470, 180, 150], [452, 206, -30], [480, 214, 80], [440, 236, 190]]) put(cow(x, y, r));
for (let i = 0; i < 9; i++) { const x = 380 + rnd() * 12, y = 192 + rnd() * 12; put(circ(x, y, 0.8, "#fff", INK), circ(x + 0.7, y - 0.3, 0.35, "#d13b3b")); }
const scare = (x, y) => put(at(x, y, 12, R(8, 1, "#6b4526") + R(3, 4, "#39508c") + `<circle cy="${-2.6 * S}" r="${1.5 * S}" fill="#e2b84f" ${INK}/>`)); scare(284, 452); scare(206, 250); scare(206, 344); scare(376, 306);
for (const [x, y] of [[232, 250], [184, 362], [236, 350], [108, 400], [84, 420]]) put(circ(x, y, 2.6, "#f0d27a", INK), circ(x, y, 1.2, "#c79d35"));
for (let a = 0; a < 9; a++) for (let b = 0; b < 8; b++) { const x = 212 + a * 13.5 + (b % 2) * 5, y = 54 + b * 11 - a * 0.8; if (inside(ORCHARD, x, y) && inside(ORCHARD, x + 4, y + 4) && inside(ORCHARD, x - 4, y - 4) && !B.some(q => Math.hypot(q.x - x, q.y - y) < 17)) { put(tree(x, y, 4.4, ["#4f8f3c", "#5a9c45"])); for (let i = 0; i < 4; i++) put(circ(x + rnd() * 5 - 2.5, y + rnd() * 5 - 2.5, 0.6, "#d13b3b")); } }
// The five big pumpkins of the Witch's quest
const FIVE = [[302, 376], [282, 406], [308, 418], [276, 438], [288, 484]];
FIVE.forEach(([x, y], i) => put(circ(x, y, 7, "#c46bff", 'opacity="0.35"'), pumpkin(x, y, 4.6), `<text x="${X(x)}" y="${+Y(y) + 6}" font-size="17" font-weight="800" fill="#fff" stroke="#3b1a52" stroke-width="4" paint-order="stroke" text-anchor="middle">${i + 1}</text>`));
// The edge: hills and thick trees; a few loose trees and hedges inside
const trees = []; let guard = 0;
while (trees.length < 1150 && guard++ < 30000) { const x = rnd() * WM, y = rnd() * HM; if (inside(EDGE, x, y) || y > 440 + x * 0.36 || near(MAIN, x, y) < 12 || near(STREAM, x, y) < 13) continue; trees.push([x, y, 5 + rnd() * 3.5, ["#3f6b33", "#4a7a3b", "#386230"]]); }
for (let i = 0; i < 900; i++) { const x = rnd() * WM, y = rnd() * HM; if (inside(EDGE, x, y) && y < 430 + x * 0.36 && roadGap(x, y) > 9 && near(STREAM, x, y) > 9 && ![...FIELDS, ORCHARD, MEADOW].some(p => inside(p, x, y) || near([...p, p[0]], x, y) < 5) && !B.some(b => Math.hypot(b.x - x, b.y - y) < 16) && !(x > 445 && y > 262 && y < 325) && !trees.slice(1150).some(t => Math.hypot(t[0] - x, t[1] - y) < 9) && rnd() < 0.35) trees.push([x, y, 3 + rnd() * 2, ["#5f9a45", "#6aa64d"]]); }
for (const t of trees.sort((a, b) => a[1] - b[1])) put(tree(...t));
frame();

label(336, 470, "The Pumpkin Field", "the Witch's 5 big pumpkins", 28, "start"); label(224, 505, "pumpkin farm", "", 18); label(236, 258, "Windmill", "", 20); label(276, 80, "The orchard", "apples", 24); label(456, 142, "The cow meadow", "", 24); label(392, 150, "cow farm", "", 18); label(200, 208, "wheat", "", 18, "start"); label(218, 344, "wheat", "", 18); label(134, 268, "corn", "", 18); label(270, 188, "sunflowers", "", 18); label(184, 450, "cabbages", "", 18); label(390, 326, "corn", "", 18); label(312, 274, "farm stand", "", 18); label(112, 428, "small houses", "", 18, "end"); label(474, 334, "Gas station", "", 20); label(524, 303, "MagicBurger", "", 20); label(345, 216, "bridge", "", 17);
way(116, 552, "&#8601; the City, Avenue gate", "start"); way(550, 232, "to Subadoo &#8594;", "end");
panel("The East Farms", [[dash("#6f6a5f", 30) + dash("#a8a297", 24), "Road to Subadoo: wide bends, downhill"], [dash("#7d5a35", 20) + dash("#d3aa70", 15), "Farm lanes (you can drive)"], [dash("#4d7a4a", 28) + dash("#4f9fc2", 21), "River"],
	['<circle cx="28" r="22" fill="#c46bff" opacity="0.35"/><circle cx="28" r="15" fill="#e8801f" stroke="#7a3a0a" stroke-width="2"/><text x="28" y="6" font-size="17" font-weight="800" fill="#fff" stroke="#3b1a52" stroke-width="4" paint-order="stroke" text-anchor="middle">1</text>', "Pumpkin Army: make them pumpkin men"], ['<rect x="8" y="-13" width="40" height="26" fill="#a8402f" stroke="#2b2116" stroke-width="2"/><path d="M8 0H48" stroke="#f3ecd6" stroke-width="4"/>', "Barn"], ['<rect x="12" y="-11" width="32" height="22" fill="#c9a24e" stroke="#2b2116" stroke-width="2"/><path d="M12 0H44" stroke="#2b2116" stroke-width="3"/>', "House"], ['<rect x="13" y="-2" width="30" height="4" fill="#6b4526"/><rect x="22" y="-8" width="12" height="16" fill="#39508c" stroke="#2b2116"/><circle cx="28" cy="-12" r="6" fill="#e2b84f" stroke="#2b2116"/>', "Scarecrow"], ['<circle cx="28" r="18" fill="#3f6b33"/>', "Trees on hills: the edge"]], "", [], "east_farms_map.svg");
// The check: every building on a road, none on top of a road, the water or another building
let bad = 0; for (const b of B) { const a = b.r / 57.2958, pts = []; for (let i = -4; i <= 4; i++) for (let j = -4; j <= 4; j++) { const u = b.w * i / 8, v = b.h * j / 8; pts.push([b.x + u * Math.cos(a) - v * Math.sin(a), b.y + u * Math.sin(a) + v * Math.cos(a)]); }
	const gap = Math.min(...pts.map(p => Math.min(near(MAIN, ...p) - 5.5, ...LANES.map(l => near(l, ...p) - 3)))), wet = Math.min(...pts.map(p => near(STREAM, ...p))), hit = B.find(c => c !== b && Math.hypot(c.x - b.x, c.y - b.y) < (Math.max(c.w, c.h) + Math.max(b.w, b.h)) / 2);
	if (gap < 0 || gap > 8 || wet < 6 || hit) { bad++; console.log("!!", b.name, b.x.toFixed(), b.y.toFixed(), "gap", gap.toFixed(1), "water", wet.toFixed(), hit ? "hits " + hit.name : ""); } }
console.log(W, H, B.length + " buildings, wrong: " + bad);
