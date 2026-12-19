// Draws docs/mount_juji_map.svg: Mount Juji (Subaru Mountain) from above (420 x 300 m, north is up; GDD §48).
// node tools/draw_juji_map.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");
const S = 5, MX = 60, MY = 60, WM = 420, HM = 300, W = MX * 2 + WM * S + 560, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 41, o = [];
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
const smooth = p => { const q = i => p[Math.max(0, Math.min(p.length - 1, i))], r = []; for (let i = 0; i < p.length - 1; i++) for (let k = 0; k < 12; k++) { const t = k / 12, [a, b, c, d] = [q(i - 1), q(i), q(i + 1), q(i + 2)]; r.push([0, 1].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); } r.push(p[p.length - 1]); return r; };
const wide = (p, w, col, extra = "") => `<path d="M${p.map(([x, y]) => X(x) + " " + Y(y)).join("L")}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
const R = (w, h, col, extra = INK, x = 0, y = 0) => `<rect x="${(x - w / 2) * S}" y="${(y - h / 2) * S}" width="${w * S}" height="${h * S}" fill="${col}" ${extra}/>`;
const deg = r => r * 57.2958;
const drop = (x, y, w, h, r, n) => `<g opacity="0.28">${Array.from({ length: Math.ceil(n) }, (_, i) => at(x + i + 1, y + i + 1, deg(r), R(w, h, "#1c1a22", ""))).join("")}</g>`;
const edo = (x, y, w, h, r, col) => put(drop(x, y, w, h, r, 1.5), at(x, y, deg(r), R(w, h, col) + Array.from({ length: Math.floor(w / 2) }, (_, i) => `<path d="M${(-w / 2 + 1 + i * 2) * S} ${-h / 2 * S}v${h * S}" stroke="#000" opacity="0.18" stroke-width="2"/>`).join("") + R(w, h / 2, "#000", 'opacity="0.15"', 0, h / 4) + R(w + 1, 1.2, "#f0e6cf", 'stroke="#2b2116" stroke-width="1.5"')));
const beside = (p, t, side, d) => { const i = Math.max(0, Math.min(p.length - 2, Math.floor(t * (p.length - 1)))), [ax, ay] = p[i], [bx, by] = p[i + 1], l = Math.hypot(bx - ax, by - ay), f = t * (p.length - 1) - i, ux = (bx - ax) / l, uy = (by - ay) / l; return [ax + (bx - ax) * f - uy * side * d, ay + (by - ay) * f + ux * side * d, Math.atan2(uy, ux) + (side > 0 ? Math.PI : 0)]; };

const FOOT = smooth([[118, 312], [120, 284], [112, 262]]);
const TORII = smooth([[112, 250], [128, 228], [166, 220], [204, 236], [246, 232], [272, 206], [300, 192], [342, 178]]);
const SECRET = smooth([[352, 168], [384, 160], [396, 136], [382, 112], [366, 98]]);
const WALK = [[[354, 95], [322, 88]], [[296, 86], [266, 92]], [[240, 92], [204, 88]]];
const DOWN = smooth([[140, 128], [148, 150], [136, 176], [148, 200], [160, 221]]);
const PILLARS = [[367, 97, 16], [309, 86, 15], [253, 92, 14]];
const GORGE = [[436, 44], [392, 34], [340, 42], [284, 34], [226, 38], [204, 62], [202, 92], [210, 124], [246, 140], [292, 136], [336, 142], [366, 136], [382, 122], [404, 118], [436, 112]];
const cherry = (x, y, r) => { for (let i = 0; i < 16; i++) { const a = rnd() * 6.283, d = r * (0.8 + rnd() * 1.1); put(circ(x + Math.cos(a) * d, y + Math.sin(a) * d, 0.4, i % 2 ? "#f2a9e0" : "#f7c4ea")); }
	put(circ(x + 1, y + 1.4, r, "#1c1a22", 'opacity="0.3"')); for (let i = 0; i < 6; i++) { const a = i * 1.047; put(circ(x + Math.cos(a) * r * 0.45, y + Math.sin(a) * r * 0.45, r * 0.62, ["#d265b8", "#e380cb", "#da72c1"][i % 3])); } put(circ(x - r * 0.2, y - r * 0.25, r * 0.6, "#f09fdb"), circ(x - r * 0.35, y - r * 0.4, r * 0.28, "#fbd5f1")); };
const lamp = (x, y, c = "#ffb52e", g = "#ffd76a") => put(circ(x, y, 3, g, 'opacity="0.45"'), circ(x, y, 1.1, c, 'stroke="#2b2116" stroke-width="1.5"'));

ground("#8168b5", ["#775eab", "#8b73bf", "#7158a5"]);
// The mountain rises to the north-west: grass, then bare rock, then snow
const layer = (p, c) => put(`<path d="${curve([...p, p[0]])}Z" fill="${c}" stroke="#4d3a78" stroke-width="3"/>`);
layer([[-20, 250], [60, 214], [108, 196], [186, 178], [300, 166], [440, 170], [440, -30], [-20, -30]], "#9079c3");
layer([[-20, 196], [50, 176], [120, 160], [200, 148], [300, 146], [440, 148], [440, -30], [-20, -30]], "#9f8acf");
layer([[-20, 160], [30, 148], [74, 140], [92, 110], [104, 70], [120, 36], [150, 14], [160, -30], [-20, -30]], "#8f8a9e");
layer([[-20, 128], [26, 118], [58, 108], [74, 78], [90, 44], [104, 18], [108, -30], [-20, -30]], "#a7a3b4");
layer([[-20, 92], [14, 88], [40, 78], [52, 52], [66, 26], [72, -30], [-20, -30]], "#f1f0f7");
for (let i = 0; i < 26; i++) { const x = rnd() * 112, y = rnd() * 130; if (x * 1.1 + y < 168 && x * 1.1 + y > 96) put(rock(x, y, 2 + rnd() * 3.5, "#7d788c")); }
// The gorge: deep, full of mist, with stone pillars standing in it
const gorge = `${curve([...GORGE, GORGE[0]])}Z`;
put(`<path d="${gorge}" fill="#261d47" stroke="#4b4660" stroke-width="${7 * S}"/><path d="${gorge}" fill="#261d47" stroke="#8d87a3" stroke-width="${3 * S}"/>`);
for (let i = 0; i < 46; i++) { const x = 214 + rnd() * 200, y = 46 + rnd() * 82; if (x > 380 && y > 108 || x < 226 && (y < 60 || y > 114)) continue; put(`<ellipse cx="${X(x)}" cy="${Y(y)}" rx="${(8 + rnd() * 14) * S}" ry="${(3 + rnd() * 4) * S}" fill="${rnd() < 0.5 ? "#a77fe0" : "#d79be8"}" opacity="0.13"/>`); }
for (const [x, y, r] of PILLARS) put(blob(x + 2.5, y + 4, r + 1.5, "#15102b", 0.06, 'opacity="0.6"'), blob(x, y, r, "#6d677f", 0.07, INK), blob(x - 0.5, y - 1, r - 3, "#9f8acf", 0.08));

// Paths
put(wide(FOOT, 9.6, "#4a4568"), wide(FOOT, 8, "#8e89ab"), wide(TORII, 5.4, "#5d5580"), wide(TORII, 4, "#e2e2ee"));
put(wide(SECRET, 4, "#5b3a1c"), wide(SECRET, 3, "#b98b50"), wide(DOWN, 3.4, "#5d5580"), wide(DOWN, 2.2, "#e2e2ee", 'stroke-dasharray="7 9"'));
for (const [[ax, ay], [bx, by]] of WALK) { const l = Math.hypot(bx - ax, by - ay), r = Math.atan2(by - ay, bx - ax), mx = (ax + bx) / 2, my = (ay + by) / 2; put(at(mx + 1.5, my + 3, deg(r), R(l, 6, "#0f0a20", 'opacity="0.5"')), at(mx, my, deg(r), R(l, 5.4, "#a3713f") + Array.from({ length: Math.floor(l / 2) }, (_, i) => `<path d="M${(-l / 2 + 1 + i * 2) * S} -12V12" stroke="#4b2d18" stroke-width="2" opacity="0.6"/>`).join("") + [-2.9, 2.9].map(y => R(l, 0.8, "#7a2f5a", "", 0, y) + [-0.5, -0.17, 0.17, 0.5].map(k => `<circle cx="${k * l * S}" cy="${y * S}" r="5" fill="#f2c14e" ${INK}/>`).join("")).join(""))); }
// Red gates all along the way up
for (let t = 0.04; t < 0.97; t += 0.043) { const [x, y, r] = beside(TORII, t, -1, 0); put(at(x + 0.8, y + 1, deg(r) + 90, R(9.5, 1.6, "#1c1a22", 'opacity="0.35"')), at(x, y, deg(r) + 90, R(9.5, 1.5, "#c23a2e", 'stroke="#5d1812" stroke-width="2"') + [-3.2, 3.2].map(k => `<circle cx="${k * S}" cy="0" r="4.5" fill="#8c241b"/>`).join(""))); }
// The car park at the foot
put(at(112, 256, 4, R(36, 14, "#9690b2", 'stroke="#4a4568" stroke-width="3"') + [0, 1, 2, 3, 4, 5].map(i => `<path d="M${(-15 + i * 6) * S} ${-7 * S}v34" stroke="#f2ead2" stroke-width="3"/>`).join("") + R(3.4, 6, "#39508c", INK, -12, -3) + R(3.4, 6, "#a8392e", INK, 6, -3)));
// The Lookout: a platform with a little shrine
put(circ(346, 172, 13, "#5d5580"), circ(346, 172, 11.8, "#cfcfe0")); edo(350, 163, 11, 8, 0.2, "#33406e"); put(rect(338, 181, 8, 2, 25, "#7a5330"));
// The temple on the edge of the gorge
put(blob(158, 92, 42, "#4b4660", 0.05), blob(158, 91, 39.5, "#c4c4d8", 0.05));
edo(150, 70, 44, 24, 0, "#2c3760"); edo(150, 70, 26, 14, 0, "#3d4b7c"); put(circ(150, 70, 1.6, "#f2c14e", INK));
edo(124, 98, 18, 18, 0, "#33406e"); edo(124, 98, 11, 11, 0.785, "#3d4b7c"); edo(152, 117, 22, 12, 0.08, "#5b3f8c");
put(circ(190, 90, 12.5, "#1c1a22", 'opacity="0.35"'), circ(189, 88, 12, "#a3713f", INK), circ(189, 88, 9, "none", 'stroke="#4b2d18" stroke-width="2"'), circ(189, 88, 4, "none", 'stroke="#f2c14e" stroke-width="4"'));

const busy = (x, y, r) => near(FOOT, x, y) < r + 6 || near(TORII, x, y) < r + 5.5 || near(SECRET, x, y) < r + 4 || near(DOWN, x, y) < r + 3 || Math.hypot(x - 158, y - 92) < 43 + r || Math.hypot(x - 346, y - 172) < 14 + r || Math.hypot(x - 112, y - 256) < 22 + r || PILLARS.some(p => Math.hypot(x - p[0], y - p[1]) < 24);
const inGorge = (x, y, r) => y > 26 - r && y < 146 + r && x > 196 - r;
const list = [];
for (let i = 0; i < 4000 && list.length < 190; i++) { const x = rnd() * WM, y = rnd() * HM, r = 4 + rnd() * 2.6; if (busy(x, y, r) || inGorge(x, y, r) || x * 1.1 + y < 190 && x < 124 || list.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * 0.9)) continue; list.push([x, y, r, near(TORII, x, y) < 26 || y < 160 ? rnd() < 0.6 : rnd() < 0.2]); }
for (const [x, y, r, pink] of list.sort((a, b) => a[1] - b[1])) pink ? cherry(x, y, r) : put(tree(x, y, r, ["#2f6a66", "#3a7a72", "#275a5a"]));
for (const [x, y, r] of [[124, 74, 5], [186, 112, 5.5], [174, 120, 4.5], [132, 122, 4.5], [184, 64, 5], [309, 82, 4], [370, 92, 4.4], [250, 88, 4]]) cherry(x, y, r);
// Stone everywhere along the edge, so you can't walk off the mountain
const edge = []; for (let i = 0; i < 330; i++) { const d = rnd() * 11, k = i / 330 * (2 * HM + WM), [x, y] = k < HM ? [d, HM - k] : k < HM + WM ? [WM - (k - HM), HM - d] : [WM - d, k - HM - WM]; if (near(FOOT, x, y) > 13 && !(x < 20 && y < 168) && !inGorge(x, y, 6)) edge.push([x, y]); }
for (const [x, y] of edge.sort((a, b) => a[1] - b[1])) { const q = 4.5 + rnd() * 4; put(circ(x + 1, y + 2, q * 0.95, "#1c1430", 'opacity="0.35"'), rock(x, y, q, ["#6d677f", "#7d788c", "#5f5a72"][Math.floor(rnd() * 3)])); }
// Lanterns: yellow on the way everybody knows, blue on the secret way
for (const t of [0.1, 0.24, 0.38, 0.52, 0.66, 0.8]) { const [x, y] = beside(TORII, t, 1, 6); lamp(x, y); }
for (const t of [0.16, 0.42, 0.66]) { const [x, y] = beside(SECRET, t, -1, 4.5); lamp(x, y, "#7fe5ff", "#39b8ff"); } for (const [x, y] of [[356, 104], [299, 94], [262, 101], [240, 84], [203, 78]]) lamp(x, y, "#7fe5ff", "#39b8ff");
const monk = (x, y) => put(circ(x, y + 0.4, 1.9, "#e8862e", INK), circ(x, y - 0.5, 1.1, "#eab892", INK)); monk(183, 86); monk(195, 89); monk(160, 92); monk(146, 91);
frame();

label(147, 43, "The Secret Temple", "the old monk lives here", 30); label(190, 106, "practice floor", "", 17); label(152, 132, "guest house", "", 16);
label(310, 112, "The Gorge", "deep, and full of mist", 25); label(309, 64, "wooden walkways", "", 18); label(350, 196, "The Lookout", "everyone thinks this is the top", 25); label(399, 178, "the secret way:", "follow the blue lanterns", 19, "end"); 
label(212, 258, "The Red Gates", "the way everybody knows", 25); label(112, 272, "parking", "", 17); label(38, 46, "The summit", "snow", 25); label(130, 190, "shortcut", "you open it from the top", 17, "end");
for (const [x, y, t] of [[78, 262, "foot"], [306, 222, "+25 m"], [395, 190, "+40 m"], [212, 148, "+60 m"]]) label(x, y, t, "", 18);
way(130, 292, "&#8595; to Old Edo", "start");
panel("Mount Juji", [[dash("#4a4568", 28) + dash("#8e89ab", 22), "Road (you can drive)"], [dash("#5d5580", 20) + dash("#e2e2ee", 14), "Steps, on foot"], [dash("#5b3a1c", 22) + dash("#b98b50", 15), "Wooden walkway"], [dash("#c23a2e", 8) + '<path d="M14 -14V14M42 -14V14" stroke="#8c241b" stroke-width="6"/>', "Red gates"],
	['<circle cx="28" r="16" fill="#39b8ff" opacity="0.45"/><circle cx="28" r="6" fill="#7fe5ff" stroke="#2b2116" stroke-width="1.5"/>', "Blue lanterns: the secret way"], ['<circle cx="28" r="17" fill="#e380cb"/><circle cx="24" cy="-5" r="8" fill="#fbd5f1"/>', "Cherry trees"], ['<circle cx="28" r="17" fill="#2f6a66"/>', "Pine trees"], [dash("#8168b5", 26), "Purple grass"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#6d677f" stroke="#3a362f" stroke-width="2"/>', "Stone: the edge"], ['<circle cx="28" cy="4" r="10" fill="#e8862e" stroke="#2b2116" stroke-width="2"/><circle cx="28" cy="-2" r="6" fill="#eab892" stroke="#2b2116" stroke-width="2"/>', "Monks"]], "", [], "mount_juji_map.svg");
console.log(W, H);
