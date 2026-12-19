// Draws docs/beach_map.svg: the Beach from above (320 x 290 m, north is up; GDD §48), after Rick's own
// sketch "Developer Text Folder/beach map.jpg".   node tools/draw_beach_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 5, MX = 60, MY = 60, WM = 320, HM = 290, W = MX * 2 + WM * S + 560, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 11, o = [];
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

const SHORE = [[122, -14], [124, 12], [117, 36], [125, 58], [113, 90], [107, 130], [101, 170], [98, 205], [104, 232], [96, 260], [88, 304]];
const SAND = [[140, -14], [146, 20], [160, 42], [170, 58], [170, 120], [168, 180], [164, 200], [150, 232], [132, 252], [118, 272], [106, 304]];
const ROAD = [[334, 140], [306, 139], [288, 145], [279, 160], [277, 186], [275, 212], [266, 227], [248, 231], [214, 229]];
const NORTH = [[167, 56], [158, 36], [146, 16], [140, -10]];
const area = (p, side) => `${curve(p)}L${X(side)} ${Y(310)}L${X(side)} ${Y(-20)}Z`;
const xAt = (p, y) => { for (let i = 0; i < p.length - 1; i++) if (y >= p[i][1] && y <= p[i + 1][1]) return p[i][0] + (p[i + 1][0] - p[i][0]) * (y - p[i][1]) / (p[i + 1][1] - p[i][1]); return 0; };
const IDEA = "#1d5f8a";
const idea = (x, y, name, sub = "", anchor = "middle") => { put(`<g fill="${IDEA}">`); label(x, y, name, sub, 20, anchor); put("</g>"); };
const palm = (x, y, r = 4.4) => put(circ(x + 1.2, y + 1.4, r * 0.8, "#1c2a18", 'opacity="0.28"'), ...Array.from({ length: 7 }, (_, i) => { const a = i * 0.8976 + rnd() * 0.4; return `<path d="M${X(x)} ${Y(y)}Q${X(x + Math.cos(a + 0.35) * r * 0.7)} ${Y(y + Math.sin(a + 0.35) * r * 0.7)} ${X(x + Math.cos(a) * r)} ${Y(y + Math.sin(a) * r)}" stroke="${i % 2 ? "#3f8f4a" : "#56a654"}" stroke-width="9" stroke-linecap="round" fill="none"/>`; }), circ(x, y, 0.8, "#6b4526"));
const parasol = (x, y, r, a, b) => put(circ(x + 0.8, y + 1, r, "#1c2a18", 'opacity="0.25"'), ...Array.from({ length: 8 }, (_, i) => `<path d="M${X(x)} ${Y(y)}L${X(x + Math.cos(i * 0.785) * r)} ${Y(y + Math.sin(i * 0.785) * r)}A${r * S} ${r * S} 0 0 1 ${X(x + Math.cos((i + 1) * 0.785) * r)} ${Y(y + Math.sin((i + 1) * 0.785) * r)}Z" fill="${i % 2 ? a : b}"/>`), circ(x, y, r, "none", INK));

ground("#8fb565", ["#83a95c", "#9bc070", "#7fa75f"]);
put(`<path d="${area(SAND, -20)}" fill="#ecd9a0"/>`);
for (let i = 0; i < 260; i++) { const y = rnd() * HM, a = xAt(SHORE, y), b = xAt(SAND, y); put(circ(a + (b - a) * rnd(), y, 0.35, "#cdb679")); }
put(`<path d="${area(SHORE, -20)}" fill="#d6bf85" stroke="#d6bf85" stroke-width="${7 * S}"/><path d="${area(SHORE, -20)}" fill="#8fd3df" stroke="#f4fbfa" stroke-width="6"/><path d="${area(SHORE.map(([x, y]) => [x - 18, y]), -20)}" fill="#5bb3d2"/><path d="${area(SHORE.map(([x, y]) => [x - 48, y]), -20)}" fill="#3f88b5"/>`);
for (const [x, y] of [[20, 30], [60, 60], [34, 96], [14, 150], [66, 140], [30, 190], [24, 246], [60, 268], [78, 18]]) put(`<path d="M${X(x - 4)} ${Y(y)}q8 -10 20 0t20 0" fill="none" stroke="#dff4ff" stroke-width="3" opacity="0.8"/>`);

// Beach Drive and the parking lot
put(line(ROAD, 9, "#4d4844"), line(ROAD, 7.6, "#77716c"), line(ROAD, 0.4, "#e9dfc0", 'stroke-dasharray="16 14"'));
put(rect(174, 220, 86, 32, 3, "#77716c", 'stroke="#4d4844" stroke-width="4"'));
put(at(174, 220, 3, Array.from({ length: 15 }, (_, i) => `<path d="M${-200 + i * 28} -78v34M${-200 + i * 28} 44v34" stroke="#f2ead2" stroke-width="3"/>`).join("")));
for (const [x, y, c] of [[137, 206, "#a8392e"], [160, 207, "#39508c"], [148, 231, "#758a7a"], [182, 233, "#c9b98f"]]) put(rect(x, y, 3.4, 6.4, 3, c));

// Boardwalk and the beach bar
put(rect(166, 120, 8, 138, 0.6, "#b78b55")); for (let i = 0; i < 34; i++) put(rect(166, 53 + i * 4, 8, 0.2, 0, "#6b4526", ""));
hidden(NORTH);
const STALLS = [["Fruity Juice", "#e8743b"], ["Fried Fish", "#3f88b5"], ["Cocktails", "#d0467f"], ["Coconutz", "#5b9a48"]];
STALLS.forEach(([n, c], i) => { const y = 72 + i * 30; put(rect(180.8, y + 1, 15, 24, 0, "#1c2a18", 'opacity="0.3"'), rect(180, y, 15, 24, 0, "#c69a5c")); for (let k = 0; k < 6; k++) put(rect(173.6, y - 10 + k * 4, 4, 4, 0, k % 2 ? "#fff6e0" : c, 'stroke="#2b2116" stroke-width="1"')); for (let k = 0; k < 3; k++) put(circ(168.6, y - 6 + k * 6, 1.1, "#6b4526", INK)); });

// Medieval Poke Bowl with its four tables, the night shop, the outfit store
put(blob(236, 112, 46, "#d8c48d", 0.06), house(238, 80, 36, 20, 0, "#a8573a"), rect(238, 91.5, 9, 3, 0, "#e9d6a4"));
put(circ(252, 73, 3.4, "#f3ead2", INK), circ(252, 73, 2.2, "#e77f67"));
for (const [x, y] of [[216, 115], [258, 117], [214, 143], [256, 144]]) { for (let k = 0; k < 4; k++) put(circ(x + Math.cos(k * 1.571 + 0.78) * 6.4, y + Math.sin(k * 1.571 + 0.78) * 6.4, 1.2, "#6b4526", INK)); parasol(x, y, 5, "#d9b25f", "#c39743"); }
put(house(299, 184, 14, 24, 0, "#6a4f8c"), rect(291, 184, 1.4, 12, 0, "#c79bff"));
put(house(250, 250, 36, 15, -3, "#4aa3a0"), rect(250, 241.6, 10, 2, -3, "#f2c14e"));

// Life on the sand
for (const [x, y, a, b] of [[130, 96, "#d0467f", "#fff6e0"], [146, 112, "#e8743b", "#fff6e0"], [126, 134, "#3f88b5", "#fff6e0"], [145, 150, "#f2c14e", "#fff6e0"], [124, 172, "#5b9a48", "#fff6e0"]]) { put(rect(x + 5.5, y + 2, 2.6, 6, 12, a)); parasol(x, y, 4.2, a, b); }
put(...[0, 1, 2, 3].map(i => rect(140 + Math.cos(i * 1.57 + 0.6) * 6, 68 + Math.sin(i * 1.57 + 0.6) * 6, 5, 1.4, i * 90 + 124, "#7a5330")), fire(140, 68));
for (let i = 0; i < 13; i++) put(rect(101 - i * 3.6, 192, 3.2, 6, 0, "#9a7447")); put(rect(52, 192, 9, 12, 0, "#9a7447"));
put(at(52, 206, 0, `<path d="M-34 0Q-20 -18 20 -15L38 0L20 15Q-20 18 -34 0Z" fill="#a8573a" ${INK}/><path d="M-18 -6H14V6H-18Z" fill="#e2c48c" stroke="#2b2116"/>`));
for (const [x, y, r] of [[84, 272, 7], [94, 262, 5], [76, 262, 5], [102, 276, 6], [90, 284, 8], [108, 284, 5], [74, 282, 6]]) put(rock(x, y, r, "#8b8a88")); put(circ(93, 272, 3, "#1d1a22", INK));
count(121, 246, 6, "easy");

const free = (x, y, r) => x > xAt(SAND, y) + r + 3 && near(ROAD, x, y) > r + 6 && near(NORTH, x, y) > r + 3 && !(x < 226 && y > 198 && y < 244) && !(x < 196 && y > 50 && y < 200) && !(x > 198 && x < 268 && y > 62 && y < 160) && !(x > 286 && x < 312 && y > 166 && y < 202) && !(x > 226 && x < 274 && y > 236 && y < 264);
forest(120, ["#5b9a48", "#6aa852", "#4f8d47"], ["#3b6f3c", "#447a41", "#356739"], free, (x, y) => x > 120);
for (const [x, y] of [[152, 60], [156, 92], [153, 132], [156, 176], [196, 58], [197, 100], [196, 146], [204, 190], [226, 206], [244, 190], [262, 206], [266, 170], [230, 170], [292, 128], [314, 128], [300, 152], [316, 154], [200, 178], [222, 250], [280, 246], [136, 24], [150, 190], [272, 92], [204, 66]]) palm(x, y);
frame();

label(42, 124, "The ocean", "", 32); label(136, 186, "Sand", "", 22);
STALLS.forEach(([n], i) => label(191, 73 + i * 30, n, "", 19, "start"));
label(238, 60, "Medieval Poke Bowl", "", 25); label(236, 131, "4 tables", "", 17); label(174, 221, "Parking lot", "", 23);
label(299, 208, "Night shop", "", 20); label(250, 270, "Beach outfit store", "", 23); label(166, 46, "boardwalk", "", 17, "start");
idea(54, 178, "Pier", "the fisherman's boat"); idea(140, 81, "Campfire", "evenings, dates"); idea(62, 247, "Sea cave", "crabs; the demon item, later");
way(312, 131, "Beach Drive &#8594;", "end"); way(152, 12, "&#8593; to the Mermaid Waterfalls (on foot)", "start");
panel("The Beach", [[dash("#4d4844", 28) + dash("#77716c", 22), "Road (you can drive)"], [dash("#b78b55", 24), "Boardwalk"], [dash("#ecd9a0", 24), "Sand"], [dash("#d8c08a", 24, 'stroke-dasharray="9 8"'), "Path on foot"],
	['<circle cx="28" r="17" fill="#447a41"/>', "Thick trees: the edge"], [`<text x="0" y="8" font-size="22" font-weight="700" fill="${IDEA}">Abc</text>`, "Claude's ideas, not in your sketch"]],
	"Who's there (how many)", [["easy", "Easy: crabs"]], "beach_map.svg");
console.log(W, H);
