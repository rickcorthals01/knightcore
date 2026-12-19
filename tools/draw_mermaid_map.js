// Draws docs/mermaid_waterfalls_map.svg: the Mermaid Waterfalls from above (240 x 380 m, north is up; GDD §48).
// You climb it from the bottom to the top.   node tools/draw_mermaid_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 5, MX = 60, MY = 60, WM = 240, HM = 380, W = MX * 2 + WM * S + 620, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 23, o = [];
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

const SHORE = [[26, -14], [31, 50], [24, 110], [32, 170], [26, 230], [36, 285], [56, 322], [64, 350], [58, 394]];
// The four cliffs, from the bottom up, and the river with its four falls.
const CLIFFS = [[[34, 293], [80, 301], [130, 296], [185, 305], [254, 298]], [[24, 226], [70, 233], [125, 229], [180, 236], [254, 228]],
	[[28, 144], [70, 150], [125, 146], [185, 153], [254, 146]], [[28, 74], [75, 80], [130, 76], [190, 82], [254, 74]]];
const RIVER = [[122, 36], [134, 56], [138, 78], [137, 104], [118, 128], [104, 148], [106, 184], [140, 206], [152, 232], [148, 252], [118, 276], [98, 299], [96, 318], [76, 336], [50, 344]];
const PATH = [[96, 394], [108, 362], [146, 344], [190, 330], [206, 304], [206, 284], [172, 280], [130, 270], [88, 262], [62, 250], [56, 230], [52, 206], [58, 178], [76, 160], [104, 153], [134, 160], [172, 172], [200, 166], [206, 150], [204, 130], [166, 126], [118, 127], [86, 124], [64, 104], [58, 78], [64, 54], [92, 42], [112, 42]];
const FALLS = [[138, 79, 8], [104, 149, 13], [152, 233, 9], [98, 299, 8]];
const sea = `${curve(SHORE)}L${X(-20)} ${Y(400)}L${X(-20)} ${Y(-20)}Z`;
const yAt = (p, x) => { for (let i = 0; i < p.length - 1; i++) if (x >= p[i][0] && x <= p[i + 1][0]) return p[i][1] + (p[i + 1][1] - p[i][1]) * (x - p[i][0]) / (p[i + 1][0] - p[i][0]); return p[0][1]; };
const xAt = (p, y) => { for (let i = 0; i < p.length - 1; i++) if (y >= p[i][1] && y <= p[i + 1][1]) return p[i][0] + (p[i + 1][0] - p[i][0]) * (y - p[i][1]) / (p[i + 1][1] - p[i][1]); return 0; };
const CLASS = { witch: "#c0392f", wizard: "#2f8f3e", knight: "#2f66c4" };
const spot = (x, y, who, letter) => put(`<g transform="translate(${X(x)} ${Y(y)})"><rect x="-17" y="-17" width="34" height="34" rx="8" transform="rotate(45)" fill="${CLASS[who]}" stroke="#fff" stroke-width="3"/><text y="7" font-size="20" font-weight="800" fill="#fff" text-anchor="middle">${letter}</text></g>`);

// The magic water walls (Rick's blue lines): each one shuts the way on until that floor is cleared.
const WALLS = [[[161, 238], [167, 250], [158, 264], [138, 272], [119, 287], [108, 298]], [[114, 150], [112, 163], [131, 168], [148, 180], [152, 194], [144, 205], [155, 219], [160, 230]], [[146, 84], [153, 97], [150, 110], [138, 116], [129, 126], [114, 142]]];
ground("#e2c98c", ["#dcc182", "#ead59d", "#d8bc7b"]);
// Dunes: long soft ridges, light on the wind side, dark behind.
for (let i = 0; i < 95; i++) { const x = rnd() * WM, y = rnd() * HM, w = 12 + rnd() * 16, b = 3 + rnd() * 4; const p = [[x - w, y + b], [x - w / 2, y], [x, y - b * 0.4], [x + w / 2, y + b * 0.3], [x + w, y + b * 1.3]];
	put(line(p.map(([a, c]) => [a, c + 1.6]), 2.6, "#b8944f", 'opacity="0.3"'), line(p, 1.6, "#f6e8bd", 'opacity="0.85"')); }
// Every step down is a little darker.
for (const c of CLIFFS) put(`<path d="${curve(c)}L${X(260)} ${Y(400)}L${X(0)} ${Y(400)}Z" fill="#7a4f1f" opacity="0.07"/>`);
put(blob(88, 350, 34, "#efdcaa", 0.1), blob(66, 372, 26, "#efdcaa", 0.1), blob(118, 366, 22, "#efdcaa", 0.1));
put(`<path d="${sea}" fill="#8b867c" stroke="#8b867c" stroke-width="${8 * S}"/><path d="${sea}" fill="#8fd3df" stroke="#f4fbfa" stroke-width="6"/><path d="${curve(SHORE.map(([x, y]) => [x - 9, y]))}L${X(-20)} ${Y(400)}L${X(-20)} ${Y(-20)}Z" fill="#5bb3d2"/><path d="${curve(SHORE.map(([x, y]) => [x - 22, y]))}L${X(-30)} ${Y(400)}L${X(-30)} ${Y(-20)}Z" fill="#3f88b5"/>`);
put(blob(76, 352, 17, "#efdcaa", 0.1));
// Cliffs
for (const c of CLIFFS) { put(line(c.map(([x, y]) => [x, y + 3.5]), 7, "#4a351c", 'opacity="0.35"'), line(c, 8, "#776c5f"), line(c.map(([x, y]) => [x, y - 2.8]), 2, "#b9b09c"));
	for (let x = 36; x < 240; x += 4.5) { const y = yAt(c, x); put(`<path d="M${X(x + rnd() * 2)} ${Y(y - 1)}L${X(x + rnd() * 3)} ${Y(y + 3.6)}" stroke="#3f3a33" stroke-width="3" opacity="0.6"/>`); } }
// Water: the river, its pools, the lagoon
put(line([...RIVER.slice(0, -2), [80, 334]], 11, "#c9b98d"), blob(122, 36, 18, "#c9b98d", 0.08), blob(137, 102, 17, "#c9b98d", 0.1), `<ellipse cx="${X(108)}" cy="${Y(188)}" rx="${47 * S}" ry="${27 * S}" fill="#dccb98"/>`, blob(149, 252, 16, "#c9b98d", 0.1), blob(96, 318, 16, "#c9b98d", 0.1));
put(line([...RIVER.slice(0, -2), [76, 336], [60, 342]], 8, "#5bb3d2"), blob(122, 36, 14, "#5bb3d2", 0.08), blob(137, 102, 13, "#5bb3d2", 0.1), `<ellipse cx="${X(108)}" cy="${Y(188)}" rx="${42 * S}" ry="${22 * S}" fill="#5bb3d2"/><ellipse cx="${X(106)}" cy="${Y(187)}" rx="${29 * S}" ry="${14 * S}" fill="#3f9cc4"/>`, blob(149, 252, 12, "#5bb3d2", 0.1), blob(96, 318, 12, "#5bb3d2", 0.1));
put(line(PATH, 2.1, "#7d5a35", 'stroke-dasharray="9 12"')); hidden(PATH);
for (const [x, y, w] of FALLS) { put(rect(x, y, w, 11, 0, "#c9effa", "")); for (let k = -w / 2 + 1; k < w / 2; k += 1.6) put(`<path d="M${X(x + k)} ${Y(y - 5)}v55" stroke="#fff" stroke-width="3"/>`); for (let k = 0; k < 9; k++) put(circ(x - w / 2 - 1 + k * (w + 2) / 8, y + 6 + rnd() * 2, 1.2 + rnd(), "#fff", 'opacity="0.85"')); }
put(line(RIVER.slice(1), 0.6, "#ffffff", 'stroke-dasharray="5 16" opacity="0.95"'));
// Steps up each cliff, and the two bridges
for (const [x, y] of [[206, 303], [56, 230], [206, 151], [58, 78]]) for (let k = 0; k < 6; k++) put(rect(x, y + 5 - k * 2, 7, 1.5, 0, "#d9cdb0", 'stroke="#2b2116" stroke-width="1.5"'));
put(rect(124, 269, 19, 5, 14, "#9a7447"), rect(119, 127, 19, 4, 4, "#9a7447"));
for (let k = 0; k < 8; k++) put(at(119, 127, 4, `<path d="M${-40 + k * 11} -10V10" stroke="#2b2116" stroke-width="2"/>`), at(124, 269, 14, `<path d="M${-40 + k * 11} -12V12" stroke="#2b2116" stroke-width="2"/>`));

// 1. The mouth: a sign, stepping stones
put(sign(120, 350)); for (const [x, y, r] of [[50, 330, 5], [40, 316, 6], [44, 362, 5], [36, 340, 4]]) put(rock(x, y, r));
// 2. The Harpooner, an undead sailor: the boss who guards the way in. He hangs round his boat.
put(at(206, 256, 90, `<path d="M-58 0Q-44 -30 0 -32Q44 -30 58 0Q44 30 0 32Q-44 30 -58 0Z" fill="#8a4f35" ${INK}/><path d="M-58 0H58" stroke="#2b2116" stroke-width="5"/>${[-36, -18, 0, 18, 36].map(x => `<path d="M${x} -27V27" stroke="#2b2116" stroke-width="2" opacity="0.5"/>`).join("")}`));
put(circ(189, 255, 20, "none", 'stroke="#b3262e" stroke-width="3" stroke-dasharray="6 9"'));
put(at(184, 250, 0, `<path d="M-40 24L34 -30" stroke="#4b2d18" stroke-width="5"/><path d="M34 -30L22 -28L30 -18ZM34 -30L44 -38" fill="#c9ccd2" stroke="#2b2116" stroke-width="3"/><circle r="23" fill="#b3262e" stroke="#fff" stroke-width="4"/><path d="M-11 -4a11 11 0 1 1 22 0v5l-4 3v6h-14v-6l-4 -3Z" fill="#fff"/><circle cx="-4.5" cy="-3" r="3" fill="#b3262e"/><circle cx="4.5" cy="-3" r="3" fill="#b3262e"/>`));
// 3. The lagoon: rocks to lie on, the mermaids, the grotto behind the falls
for (const [x, y, r] of [[84, 190, 4], [94, 202, 3.4], [128, 178, 4], [136, 194, 3.6]]) put(rock(x, y, r, "#a39d90"));
const mermaid = (x, y, r, hair, tail) => put(at(x, y, r, `<path d="M0 0Q10 10 22 6Q30 2 36 8L34 -2L40 -10Q30 -8 22 -4Q10 -8 0 -6Z" fill="${tail}" stroke="#2b2116" stroke-width="1.5"/><ellipse cx="-4" cy="-3" rx="8" ry="6" fill="#eab892" stroke="#2b2116" stroke-width="1.5"/><circle cx="-13" cy="-3" r="7" fill="${hair}" stroke="#2b2116" stroke-width="1.5"/>`));
mermaid(84, 188, 10, "#c0392f", "#2fa58c"); mermaid(129, 176, 160, "#e8c25a", "#7b5fc0"); mermaid(110, 194, -20, "#2b2116", "#2f9fc0"); mermaid(98, 176, 200, "#b65fa8", "#3fae6a"); mermaid(136, 193, 30, "#e8743b", "#d0467f");
put(rock(72, 196, 6.5, "#c9c3b4")); put(`<path d="M${X(92)} ${Y(147)}Q${X(104)} ${Y(134)} ${X(116)} ${Y(147)}Z" fill="#1d1a22" ${INK}/>`);
// 4. A ship, up on a cliff
put(at(60, 124, -24, `<path d="M-72 0Q-56 -30 10 -28L64 0L10 28Q-56 30 -72 0Z" fill="#6b4a33" ${INK}/><path d="M-50 -14H16L44 0L16 14H-50Z" fill="#9a7447" stroke="#2b2116"/><circle cx="-12" cy="0" r="6" fill="#4b2d18"/><path d="M-12 0L34 -52" stroke="#4b2d18" stroke-width="7"/><path d="M8 -14L30 -46L40 -18Z" fill="#e9dfc8" stroke="#2b2116" opacity="0.9"/><path d="M-34 -10L-20 8L-40 12Z" fill="#1d1a22"/>`));
// The top: the spring between the singing stones
for (let i = 0; i < 6; i++) { const a = -2.75 + i * 0.5; put(rock(122 + Math.cos(a) * 19, 36 + Math.sin(a) * 18, 3.6, "#7e8594")); }
put(circ(122, 34, 5, "#8ff0ff", 'opacity="0.8"'), circ(122, 34, 2.4, "#f2ffff"));
put(rect(144, 66, 11, 4, 62, "#9a7447"));

// Stone all along the edge, a few loose rocks and some dune grass.
const open = (x, y, r) => x > xAt(SHORE, y) + r + 5 && near(RIVER, x, y) > r + 6 && near(PATH, x, y) > r + 3;
const free = (x, y, r) => open(x, y, r) && CLIFFS.every(c => Math.abs(y - yAt(c, x)) > r + 6) && Math.hypot((x - 108) / 50, (y - 188) / 31) > 1.06 && Math.hypot(x - 190, y - 254) > 30 && Math.hypot(x - 60, y - 122) > 24 && Math.hypot(x - 122, y - 36) > 27 && !(y > 318 && x < 140) && Math.hypot(x - 149, y - 252) > 19 && Math.hypot(x - 137, y - 102) > 20;
for (let i = 0; i < 110; i++) { const x = 34 + rnd() * 190, y = rnd() * HM; if (!free(x, y, 3)) continue;
	put(i % 3 ? at(x, y, 0, [-9, -5, 0, 5, 9].map(k => `<path d="M${k * 0.4} 6Q${k * 0.6} -4 ${k * 1.3} ${-12 + Math.abs(k) * 0.6}" stroke="#8d9450" stroke-width="3" fill="none" stroke-linecap="round"/>`).join("")) : rock(x, y, 1.8 + rnd() * 2.2, "#a0917a")); }
const STONE = ["#7d766c", "#8b8378", "#6d675f", "#958c7f"], wall = [];
for (let i = 0; i < 400; i++) { const k = i / 400 * (2 * WM + HM), d = rnd() * 16, [x, y] = k < WM ? [k, d] : k < WM + HM ? [WM - d, k - WM] : [2 * WM + HM - k, HM - d]; if (x > xAt(SHORE, y) + 12 && near(PATH, x, y) > 12 && Math.hypot(x - 122, y - 36) > 30 && !(x < 130 && y > 340)) wall.push([x, y]); }
for (const [x, y] of wall.sort((a, b) => a[1] - b[1])) { const q = 5 + rnd() * 4.5; put(circ(x + 1, y + 2, q * 0.95, "#3a2c18", 'opacity="0.3"'), rock(x, y, q, STONE[Math.floor(rnd() * 4)]), `<path d="M${X(x - q * 0.45)} ${Y(y - q * 0.25)}L${X(x)} ${Y(y - q * 0.5)}L${X(x + q * 0.35)} ${Y(y - q * 0.3)}" stroke="#c4baa8" stroke-width="4" fill="none" opacity="0.8"/>`); }
for (const w of WALLS) put(line(w, 4.6, "#7a5cff", 'opacity="0.35"'), line(w, 2.4, "#3b2fd0"), line(w, 0.9, "#b9f1ff", 'stroke-dasharray="3 11"'));
const crab = (x, y) => put(at(x, y, 0, `<path d="M-13 4L-21 9M-13 0L-22 0M13 4L21 9M13 0L22 0M-9 -7L-17 -15M9 -7L17 -15" stroke="#8f2f1c" stroke-width="4" stroke-linecap="round"/><ellipse rx="13" ry="10" fill="#d9542f" ${INK}/><circle cx="-18" cy="-17" r="5" fill="#d9542f" ${INK}/><circle cx="18" cy="-17" r="5" fill="#d9542f" ${INK}/><circle cx="-4" cy="-6" r="2" fill="#2b2116"/><circle cx="4" cy="-6" r="2" fill="#2b2116"/>`));
for (const [x, y] of [[159, 134], [168, 139], [182, 136], [190, 130]]) crab(x, y);
mermaid(116, 42, 10, "#5fd0c8", "#f2c14e");
count(174, 131, 8, "medium");
count(84, 108, 5, "medium"); count(110, 206, 5, "friend");
spot(172, 242, "knight", "K"); spot(104, 138, "witch", "W"); spot(122, 14, "wizard", "W");
frame();

put(at(14, 190, -90, `<text font-size="30" font-weight="700" text-anchor="middle" ${HALO}>The ocean</text>`));
label(67, 362, "1. The Mouth", "the river meets the sea", 25, "start"); label(198, 270, "2. The Harpooner", "undead, and the boss here", 25, "end"); label(108, 220, "3. The Lagoon", "", 25);
label(184, 197, "The mermaids", "talk them round, or kill them", 19); label(71, 211, "flat rock", "dates", 16); label(120, 140, "The Grotto", "behind the water", 19, "start");
label(160, 112, "4. The Ship", "first the crabs, then the ship", 25, "start"); label(146, 30, "5. The Singing Spring", "a friendly mermaid lives here", 25, "start"); label(154, 64, "jump in:", "the river takes you down", 18, "start");
["sea level", "+8 m", "+18 m", "+30 m", "+42 m"].forEach((t, i) => label(234, [324, 284, 212, 138, 60][i], t, "", 18, "end"));
way(112, 374, "&#8595; to the Beach", "start");
panel("Mermaid Waterfalls", [[dash("#d8c08a", 24, 'stroke-dasharray="9 8"'), "The way up, on foot"], [dash("#5bb3d2", 24) + dash("#fff", 4, 'stroke-dasharray="5 10"'), "The river: the fast way down"], [dash("#6f685e", 26) + '<path d="M0 -9H56" stroke="#b9b09c" stroke-width="6"/>', "Cliff"], [dash("#b9a8f0", 24) + dash("#3b2fd0", 12) + dash("#b9f1ff", 4, 'stroke-dasharray="3 9"'), "Water wall: clear the floor first"],
	['<g transform="translate(14 0)">' + [0, 1, 2, 3].map(k => `<rect y="${-18 + k * 10}" width="30" height="7" fill="#d9cdb0" stroke="#2b2116"/>`).join("") + "</g>", "Steps up"],
	...[["knight", "Knight: the harpoon, from the boss"], ["witch", "Witch: Rivers of Blood"], ["wizard", "Wizard: a water spell"]].map(([c, t]) => [`<rect x="15" y="-13" width="26" height="26" rx="6" transform="rotate(45 28 0)" fill="${CLASS[c]}" stroke="#fff" stroke-width="3"/>`, t]), ['<path d="M10 8L16 -14L36 -17L47 2L36 16L18 16Z" fill="#7d766c" stroke="#3a362f" stroke-width="2"/>', "Stone: the edge"]],
	"Who's there (how many)", [["hard", "Boss: the Harpooner (1)"], ["medium", "Medium: crabs, drowned sailors"], ["friend", "Mermaids: persuade or kill"]], "mermaid_waterfalls_map.svg");
console.log(W, H);
