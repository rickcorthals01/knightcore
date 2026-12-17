// Draws docs/hunters_lodge_map.svg and docs/mana_well_map.svg: proposals for the two quest hubs from above
// (380 x 300 m each, north is up; GDD §36).   node tools/draw_hub_maps.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 5, MX = 60, MY = 60, WM = 380, HM = 300, W = MX * 2 + WM * S + 520, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 7, o = [];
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
const ROAD = [dash("#7d5a35", 28) + dash("#d3aa70", 22), "Road (you can drive)"];

// === The Hunters Lodge =====================================================================================
(() => {
	const WEST = [[-10, 222], [34, 210], [70, 196], [112, 182], [150, 174], [190, 170]], EAST = [[190, 170], [232, 160], [280, 144], [330, 130], [392, 124]];
	const STREAM = [[128, -10], [120, 30], [100, 66], [72, 96], [56, 134], [54, 172], [60, 206], [50, 250], [58, 312]];
	const TRACKS = [[318, 52], [284, 58], [248, 92], [224, 112], [214, 96], [176, 94], [146, 108], [126, 142], [92, 172], [64, 186], [30, 198], [-8, 206]];
	const SPOTS = [[190, 150, 46], [124, 250, 30], [278, 238, 32], [318, 56, 32], [72, 54, 26]];
	ground("#6f9a52", ["#658f4b", "#7ba65b", "#5f8747"]);
	for (const [x, y, r] of SPOTS) put(blob(x, y, r, "#a5b56a", 0.1));
	put(blob(190, 152, 36, "#b99f69", 0.08), blob(318, 56, 24, "#8f8455", 0.14), blob(278, 238, 20, "#7a5f3d", 0.12));
	put(line(STREAM, 9, "#7d8a55"), line(STREAM, 6.6, "#4f93b8"), line(STREAM, 3, "#74b3d1"));
	roads(WEST, EAST);
	hidden(TRACKS);
	for (let i = 0; i < TRACKS.length - 1; i++) for (const t of [0.25, 0.75]) { const x = TRACKS[i][0] + (TRACKS[i + 1][0] - TRACKS[i][0]) * t, y = TRACKS[i][1] + (TRACKS[i + 1][1] - TRACKS[i][1]) * t; put(circ(x - 0.8, y, 0.9, "#4b2d18"), circ(x + 0.8, y - 0.4, 0.9, "#4b2d18")); }
	forest(520, ["#3c6b34", "#4a7a3b", "#447236", "#55853f"], ["#25482a", "#2d5230", "#31593a"], (x, y, r) => [WEST, EAST].every(p => near(p, x, y) > r + 4) && near(STREAM, x, y) > r + 4 && near(TRACKS, x, y) > r && SPOTS.every(s => Math.hypot(x - s[0], y - s[1]) > s[2] + 1));
	// Bridges
	put(rect(62, 199, 14, 8, -20, "#8a5f35"));
	// The yard
	put(house(190, 128, 30, 17, 0, "#7a4a28"), house(190, 140, 12, 7, 0, "#8d5a32"), rect(177, 122, 3, 3, 0, "#8d897f"));
	[[177, 116, 2.4], [180, 111, 3.2], [185, 106, 4]].forEach(([x, y, r], i) => put(circ(x, y, r, "#e9e4d8", `opacity="${0.7 - i * 0.18}"`)));
	put(at(190, 144, 0, `<path d="M-4 0C-30 -4 -34 -22 -30 -34M-20 -10C-30 -14 -40 -14 -46 -20M4 0C30 -4 34 -22 30 -34M20 -10C30 -14 40 -14 46 -20" fill="none" stroke="#f0e4c4" stroke-width="5" stroke-linecap="round"/>`));
	put(fire(190, 155)); for (const [x, y, r] of [[184, 154, 70], [196, 154, -70], [190, 161, 0]]) put(rect(x, y, 5, 1.4, r, "#6b4526"));
	put(sign(170, 152), house(224, 134, 12, 9, 12, "#8f6b3f"), house(156, 134, 10, 7, -8, "#97734a"));
	for (const [x, y] of [[150, 143], [155, 144], [160, 142]]) put(circ(x, y, 1.2, "#5b3d22"), circ(x + 1.3, y - 0.5, 0.7, "#5b3d22"));
	for (let i = 0; i < 3; i++) put(rect(217 + i * 6, 144, 4, 2.6, 12, ["#b58a5a", "#8d6239", "#cda877"][i]));
	put(rect(208, 178, 9, 1.4, 30, "#6b4526")); for (const [x, y] of [[228, 187], [231, 181], [224, 192]]) put(circ(x, y, 1.9, "#f3ead2", INK), circ(x, y, 0.9, "#b3262e"));
	put(rect(160, 182, 4.5, 9, -24, "#a33a2c"), rect(168, 184, 4.5, 9, -24, "#4b6b8a"));
	// Acorn Oaks, the wallow, the broken wood, the wolf rocks
	for (const [x, y] of [[112, 240], [134, 244], [124, 264], [106, 258]]) put(tree(x, y, 7.5, ["#6f8a35", "#7d973d"]));
	put(blob(278, 238, 13, "#5a4227", 0.1), blob(280, 240, 8, "#453019", 0.1));
	for (let i = 0; i < 13; i++) { const x = 296 + rnd() * 44, y = 36 + rnd() * 40; put(rect(x, y, 10 + rnd() * 4, 1.6, rnd() * 180, "#6b4a2b"), circ(x, y, 1.3, "#c79c66", INK)); }
	for (const [x, y, r] of [[62, 42, 8], [78, 40, 10], [88, 56, 7], [60, 60, 6], [72, 52, 5]]) put(rock(x, y, r));
	put(circ(76, 50, 2.8, "#2a2520"));
	put(seat(146, 236), seat(256, 226), seat(290, 76), seat(96, 76));
	count(124, 252, 6, "easy"); count(292, 250, 6, "medium"); count(334, 44, 4, "hard"); count(54, 76, 5, "medium"); count(338, 176, "deer", "friend");
	frame();
	label(190, 105, "Hunters Lodge", "", 32); label(160, 152, "hunt board", "", 16, "end"); label(240, 130, "pelt shed", "", 16, "start"); label(148, 130, "dog kennel", "", 16, "end"); label(236, 184, "shooting range", "", 16, "start"); label(180, 192, "parking", "", 16);
	label(124, 280, "Acorn Oaks", "boars"); label(278, 272, "The Wallow", "angry boars"); label(318, 24, "The Broken Wood", "big tuskers"); label(78, 25, "Wolf Rocks", "wolves and their den"); label(338, 190, "Deer", "they run away", 22);
	label(236, 60, "the big one's tracks", "", 17); label(150, 226, "high seat", "", 16, "start");
	way(8, 236, "&#8592; to the Black Forest road", "start"); way(372, 118, "to the Gnomes &#8594;", "end");
	panel("Hunters Lodge", [ROAD, [dash("#e8d3a0", 7, 'stroke-dasharray="9 8"') + '<circle cx="18" r="5" fill="#4b2d18"/><circle cx="40" r="5" fill="#4b2d18"/>', "Tracks (Boar Hunt)"], [dash("#4f93b8", 22), "Stream (you can wade)"],
		['<rect x="17" y="-11" width="22" height="22" fill="#a9773f" stroke="#2b2116" stroke-width="2"/><rect x="24" y="-11" width="8" height="22" fill="#6b4526"/>', "High seat (climb it)"], ['<circle cx="28" r="18" fill="#2d5230"/>', "Thick trees: the edge"]],
		"Animals (how many)", [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"], ["friend", "Harmless"]], "hunters_lodge_map.svg");
})();

// === The Mana Well =========================================================================================
(() => {
	seed = 99;
	const WELL = [190, 136], WEST = [[-10, 178], [40, 176], [90, 168], [134, 156], [164, 146]], EAST = [[216, 142], [256, 148], [300, 142], [340, 126], [392, 112]], SOUTH = [[190, 162], [186, 196], [196, 232], [190, 268], [196, 312]];
	const LAKE = [[-20, 64], [30, 58], [70, 46], [112, 52], [150, 60], [196, 54], [236, 46], [270, 56], [310, 62], [348, 48], [400, 40]];
	const SPILL = [[182, 128], [166, 112], [160, 94], [168, 76], [164, 54]], SPILL2 = [[200, 146], [224, 170], [252, 190], [282, 214]];
	const SPOTS = [[190, 140, 46], [84, 92, 28], [286, 84, 28], [292, 220, 32], [112, 238, 38]];
	ground("#78a56a", ["#6d9a62", "#86b377", "#6a9a70"]);
	put(`<path d="${curve(LAKE)}L${X(400)} ${Y(-20)}L${X(-20)} ${Y(-20)}Z" fill="#d8cc9a" stroke="#d8cc9a" stroke-width="${9 * S}"/><path d="${curve(LAKE)}L${X(400)} ${Y(-20)}L${X(-20)} ${Y(-20)}Z" fill="#5aa6cf"/><path d="${curve(LAKE.map(([x, y]) => [x, y - 16]))}L${X(400)} ${Y(-20)}L${X(-20)} ${Y(-20)}Z" fill="#3f88b5"/>`);
	for (const [x, y, r] of SPOTS) put(blob(x, y, r, "#a9c07e", 0.1));
	put(blob(292, 220, 19, "#5aa6cf", 0.12), blob(292, 220, 12, "#3f88b5", 0.12)); for (const [x, y, r] of [[72, 90, 7], [92, 84, 5], [90, 100, 6], [76, 104, 4]]) put(blob(x, y, r, "#6db4d6", 0.15));
	roads(WEST, EAST, SOUTH, Array.from({ length: 25 }, (_, i) => [WELL[0] + Math.cos(i * 0.2618) * 31, WELL[1] + Math.sin(i * 0.2618) * 31]));
	for (const s of [SPILL, SPILL2]) put(line(s, 6, "#bff0ff", 'opacity="0.5"'), line(s, 3.2, "#3fc6f0"), line(s, 1.2, "#e2fbff"));
	const lake = (x, y) => y < 72;
	forest(230, ["#4c8560", "#5a9468", "#478069", "#639c62"], ["#2c5a4a", "#336353", "#3a6c50"], (x, y, r) => !lake(x, y) && [WEST, EAST, SOUTH].every(p => near(p, x, y) > r + 4) && near(SPILL, x, y) > r + 7 && near(SPILL2, x, y) > r + 7 && SPOTS.every(s => Math.hypot(x - s[0], y - s[1]) > s[2] + 1));
	// Everything along the water has grown too big.
	const flower = (x, y, r, c) => put(circ(x + 0.8, y + 1, r * 1.1, "#1c2a18", 'opacity="0.25"'), ...Array.from({ length: 8 }, (_, i) => circ(x + Math.cos(i * 0.785) * r * 0.75, y + Math.sin(i * 0.785) * r * 0.75, r * 0.42, c, 'stroke="#2b2116" stroke-width="1"')), circ(x, y, r * 0.5, "#f6c945", INK));
	const shroom = (x, y, r, c) => put(circ(x + 1, y + 1.2, r, "#1c2a18", 'opacity="0.3"'), circ(x, y, r, c, INK), ...[[0.4, 0.3], [-0.4, 0.35], [0, -0.5], [-0.5, -0.25], [0.5, -0.3]].map(([a, b]) => circ(x + a * r, y + b * r, r * 0.17, "#fff6e0")));
	flower(150, 108, 5, "#f7f3ea"); flower(176, 98, 4, "#f2a7c3"); flower(149, 79, 4.6, "#c9a4ee"); flower(179, 78, 3.6, "#f7f3ea"); flower(242, 168, 4.6, "#f2a7c3"); flower(262, 206, 5, "#f7f3ea"); flower(247, 200, 3.6, "#c9a4ee");
	shroom(144, 94, 4, "#4f8fd6"); shroom(182, 88, 3.2, "#8a5fd0"); shroom(268, 186, 4.6, "#4f8fd6");
	const snail = (x, y, r) => put(at(x, y, r, `<path d="M-22 8Q0 16 26 6L30 -4" fill="none" stroke="#cdb98c" stroke-width="10" stroke-linecap="round"/><circle cx="-4" cy="-2" r="15" fill="#b0743f" ${INK}/><path d="M-4 -2m-8 0a8 8 0 1 1 8 8a5 5 0 0 1 -4 -8" fill="none" stroke="#5b3a1c" stroke-width="3"/>`)); snail(136, 120, -20); snail(256, 174, 160);
	// The well: steps, wall, glowing water, and the stones that float above it.
	put(circ(...WELL, 27, "#c3bda9"), circ(...WELL, 27, "none", INK)); for (const r of [23, 19, 15]) put(circ(...WELL, r, ["#b5ae99", "#cfc8b3", "#b5ae99"][(23 - r) / 4], INK));
	put(circ(...WELL, 11, "#8d8778", INK), circ(...WELL, 8.4, "#1f9fd8", INK), circ(...WELL, 6, "#6fe0ff"), circ(...WELL, 3, "#eaffff"));
	for (let i = 0; i < 8; i++) { const a = i * 0.785 + 0.3; put(at(WELL[0] + Math.cos(a) * 21, WELL[1] + Math.sin(a) * 21, a * 57.3, `<rect x="-9" y="-14" width="18" height="28" rx="4" fill="#767e8f" ${INK}/><path d="M0 -7V7M-4 0H4" stroke="#8fe9ff" stroke-width="3"/>`)); }
	put(rect(190, 148, 6, 3.4, 0, "#6b4526"));
	// The keeper, the board, the bottles
	shroom(236, 120, 8, "#c0475a"); put(rect(230, 127, 2.6, 2.2, 40, "#5b3a1c")); put(sign(156, 166), rect(148, 132, 8, 4.4, 10, "#7a4f86")); for (let i = 0; i < 5; i++) put(circ(145 + i * 1.6, 132 + i * 0.28, 0.7, "#7fe5ff", INK));
	put(fire(226, 102)); put(rect(172, 178, 4.5, 9, 80, "#a33a2c"));
	// The pier, the shallows, the meadow with the stones
	for (let i = 0; i < 8; i++) put(rect(206, 60 - i * 4, 6, 3, 0, "#9a7447")); put(rect(206, 28, 13, 7, 0, "#9a7447"));
	for (const [x, y, r] of [[268, 70, 4], [292, 72, 5], [304, 82, 3.5], [276, 86, 3]]) put(rock(x, y, r));
	for (let i = 0; i < 7; i++) { const a = i * 0.9 + 0.2; put(rock(112 + Math.cos(a) * 24, 240 + Math.sin(a) * 22, 4.2, "#7e8594")); }
	put(circ(112, 240, 32, "none", 'stroke="#b3262e" stroke-width="3" stroke-dasharray="6 9"'));
	put(rect(350, 122, 3, 15, -16, "#4a3660"), circ(348, 114, 2.4, "#6a4f8c", INK), circ(352, 131, 2.4, "#6a4f8c", INK));
	const wave = (x, y) => put(`<path d="M${X(x - 4)} ${Y(y)}q8 -10 20 0t20 0" fill="none" stroke="#dff4ff" stroke-width="3" opacity="0.8"/>`); [[40, 30], [90, 18], [140, 34], [250, 22], [310, 34], [350, 16], [20, 12]].forEach(p => wave(...p));
	count(82, 94, 6, "easy"); count(296, 64, 6, "medium"); count(292, 220, 3, "hard"); count(112, 240, 8, "medium"); count(122, 126, "2", "friend");
	frame();
	label(176, 196, "The Mana Well", "", 32, "end"); label(240, 108, "Keeper's house", "bed inside", 17, "start"); label(152, 178, "quest board", "", 16, "end"); label(141, 139, "bottle cart", "", 16, "end");
	label(62, 120, "Drowned Meadow", "small water elementals", 24); label(318, 96, "The Shallows", "water elementals", 24); label(292, 268, "The Spill", "big water elementals"); label(112, 276, "Stone Meadow", "boars; the giant boar's fight");
	label(222, 36, "The planks", "waiting for Sally", 20, "start"); label(60, 34, "Lake Sally", "", 30); label(136, 80, "everything here", "grew too big", 17, "end"); label(354, 146, "gate (shut)", "", 16);
	way(8, 196, "&#8592; to Mountain Drive", "start"); way(374, 106, "to Wizard Town &#8594;", "end"); way(204, 292, "&#8595; to the Tower of Bazel", "start");
	panel("The Mana Well", [ROAD, [dash("#bff0ff", 26) + dash("#3fc6f0", 14), "Mana water: things grow"], [dash("#5aa6cf", 24), "Lake and ponds"],
		['<circle cx="28" r="16" fill="#c0475a" stroke="#2b2116" stroke-width="2"/><circle cx="22" cy="-5" r="3" fill="#fff6e0"/><circle cx="35" cy="4" r="3" fill="#fff6e0"/>', "Giant plants and mushrooms"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#7e8594" stroke="#3a362f" stroke-width="2"/>', "Standing stones"], ['<circle cx="28" r="18" fill="#336353"/>', "Thick trees: the edge"]],
		"Who's there (how many)", [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"], ["friend", "Harmless giant snails"]], "mana_well_map.svg");
})();
console.log(W, H);
