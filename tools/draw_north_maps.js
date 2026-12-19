// Draws docs/outskirts_map.svg, docs/mountain_town_map.svg and docs/mountain_peak_map.svg: the three zones on the road
// north out of the City (north is up; GDD §48).   node tools/draw_north_maps.js   (then svg to png with a browser)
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
	put(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4" fill="none"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);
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

// ============================================ The City Outskirts ============================================
{
	start(3.6, 500, 580, 83);
	const MAIN = smooth([[190, 548], [214, 494], [226, 450], [206, 396], [236, 330], [300, 296], [318, 236], [282, 176], [304, 112], [336, 60], [346, -20]]);
	const MUD = [smooth([[206, 396], [150, 384], [108, 350], [116, 290], [164, 260], [212, 276], [236, 330]]), smooth([[300, 296], [350, 306], [392, 292], [428, 254]]), smooth([[282, 176], [222, 170], [178, 128]]), smooth([[318, 236], [374, 214], [420, 168]]), smooth([[226, 450], [180, 440], [130, 420], [92, 392]]), smooth([[164, 260], [168, 322], [150, 384]]), smooth([[350, 306], [344, 350], [352, 402]]), smooth([[215, 420], [274, 392], [352, 402], [404, 384], [436, 348]]), smooth([[352, 402], [340, 440], [350, 472]])];
	const EDGE = [[0, 440], [40, 320], [80, 180], [130, 50], [230, 20], [420, 30], [474, 130], [456, 250], [450, 400], [390, 500], [340, 540]];
	const wall = d => [[-20, 412 + d], [500, 600 + d]];
	ROADS = [[MAIN, 5.5], ...MUD.map(p => [p, 3])];
	const PATCH = [[[126, 302], [154, 288], [157, 330], [140, 362], [121, 342]], [[372, 318], [402, 306], [424, 338], [398, 368], [368, 378], [362, 346]], [[194, 72], [250, 62], [268, 116], [238, 152], [204, 120]], [[392, 92], [440, 100], [446, 150], [424, 146], [396, 176], [372, 190], [356, 140]], [[44, 342], [78, 330], [84, 362], [50, 374]]];
	const YARD = { x: 264, y: 362, w: 44, h: 36, r: -14 }, WELL = [192, 298];
	KEEP = (x, y) => near(wall(0), x, y) > 10 && y < 402 + x * 0.36 && inside(EDGE, x, y) && !PATCH.some(p => inside(p, x, y)) && !within(YARD, x, y, 2) && Math.hypot(x - WELL[0], y - WELL[1]) > 13;
	ground("#8f9a58", ["#86904f", "#9aa663", "#a08a58"]);
	for (let i = 0; i < 46; i++) put(blob(120 + rnd() * 280, 250 + rnd() * 150, 12 + rnd() * 18, "#9c8050", 0.2, 'opacity="0.4"'));
	// Scruffy vegetable patches
	PATCH.forEach((p, i) => {
		const grain = i === 3, lines = Array.from({ length: 80 }, (_, k) => `<path d="M${X(0)} ${Y(k * 10 - 160)}L${X(WM)} ${Y(k * 10 - 40)}" stroke="${grain ? "#b39540" : "#6b4a2a"}" stroke-width="${1.6 * S}"/>`).join("");
		put(`<clipPath id="p${i}"><path d="${shape(p)}"/></clipPath><g clip-path="url(#p${i})"><path d="${shape(p)}" fill="${grain ? "#c9ab52" : "#7d5a35"}"/>${lines}</g><path d="${shape(p)}" fill="none" stroke="#5b4128" stroke-width="6" stroke-dasharray="20 7"/>`);
		if (!grain && i !== 2) for (let k = 0; k < 900; k++) { const x = 30 + rnd() * 420, y = 50 + rnd() * 350; if (inside(p, x, y)) put(circ(x, y, 1.1, "#86b45a", 'stroke="#3d6b2c" stroke-width="1"')); }
	});
	put(wide(wall(0), 14, "#4f9fc2"), wide(wall(18), 14, "#7c8a52"), wide(wall(25), 9, "#4b4640"), wide(wall(25), 6, "#9a958a"));
	const streets = () => { row(MUD, 5, "#5f452b", "#a37e52"); row([MAIN], 9, "#6f6a5f", "#a8a297"); put(wide(MAIN, 0.6, "#f3ecd6", 'stroke-dasharray="14 12"')); };
	// The places with a name first, then houses wherever there's room
	const ned = by(5, 0.97, -1, 11, 10, "#6a4f7a", "Nedward's hut"); by(3, 0.9, -1, 20, 13, "#8a4a36", "Pig farm"); by(3, 0.45, 1, 12, 9, "#9a7a4a", "farmhouse"); by(4, 0.92, 1, 20, 13, "#8a4a36", "Grain farm"); by(4, 0.5, -1, 12, 9, "#9a7a4a", "farmhouse");
	const tavern = by(0, 0.455, -1, 18, 13, "#7a3f4a", "Tavern");
	const size = () => [7 + rnd() * 4, 6 + rnd() * 2], cols = ["#8a6a44", "#9a7a4a", "#7d6248", "#a08a5a", "#7a6a60", "#8f5a3a"];
	houses(1, 0.05, 0.97, 0.035, size, cols); houses(2, 0.05, 0.95, 0.032, size, cols); houses(6, 0.1, 0.92, 0.07, size, cols); houses(7, 0.1, 0.92, 0.07, size, cols); houses(8, 0.04, 0.97, 0.03, size, cols); houses(0, 0.17, 0.58, 0.022, size, cols); houses(5, 0.15, 0.6, 0.12, size, cols, 0.5);
	// Where the enemies live: [x, y, how much room]
	const LAIRS = [[350, 478, 24], [146, 196, 17], [262, 34, 15], [396, 62, 16], [398, 236, 12], [282, 470, 12]];
	check("outskirts");
	for (const b of B) put(blob(b.x, b.y, Math.max(b.w, b.h) * 0.72, "#a5865a", 0.1, 'opacity="0.7"'));
	streets();
	for (let i = 0; i < 26; i++) { const p = MUD[i % MUD.length], q = p[3 + Math.floor(rnd() * (p.length - 6))]; put(blob(q[0], q[1], 1.4 + rnd() * 1.3, "#6f5a44", 0.2, 'opacity="0.75"')); }
	put(at(214, 496, 20, R(13, 17, "#8a5a34") + R(10, 17, "#a8a297", "")), at(206, 518, 20, R(22, 12, "#e2cf9a") + R(6, 14, "#6f7690", INK, -11) + R(6, 14, "#6f7690", INK, 11)));
	for (const b of B) { roof(b); if (!b.name) put(at(b.x, b.y, b.r, R(2.4, 2.2, ["#c9b48a", "#6f5a44", "#b5b0a5"][Math.floor(rnd() * 3)], 'stroke="#2b2116" stroke-width="1"', rnd() * 4 - 2, rnd() * 3 - 1.5))); }
	// Nedward's telescope, pointed at the City
	const tx = ned.x - 12, ty = ned.y + 2; put(at(tx, ty, -35, R(2.4, 11, "#c9a24e") + R(3.2, 3, "#5b3a1c", INK, 0, 5)), circ(tx, ty - 3, 1.4, "#5b3a1c", INK));
	// The scrapyard, the well, washing lines, pigs
	put(at(YARD.x, YARD.y, YARD.r, R(YARD.w, YARD.h, "#85715a", 'stroke="#5b4128" stroke-width="6" stroke-dasharray="16 6"')));
	for (const [x, y, r, c] of [[250, 354, 20, "#8a4a3a"], [261, 351, -60, "#5f6f7a"], [274, 350, 10, "#7a7a5a"], [255, 367, 80, "#5a5a62"], [268, 363, 30, "#9a6a4a"], [278, 364, -20, "#6a7a6a"], [264, 374, -5, "#7a5a6a"]]) put(at(x, y, r, R(4, 8.5, c) + R(2.8, 2.4, "#2b2523", "", 0, -1)));
	put(circ(...WELL, 10, "#b09468"), circ(...WELL, 3.4, "#8d897f", INK), circ(...WELL, 2, "#4f9fc2", INK));
	for (let i = 0; i < 7; i++) put(at(216 + rnd() * 28, 76 + rnd() * 40, rnd() * 360, `<ellipse rx="7" ry="4.5" fill="#e8a5a0" ${INK}/><circle cx="-7" r="3" fill="#d98a86" ${INK}/>`));
	const trees = [], clear = (x, y, r) => LAIRS.every(l => Math.hypot(x - l[0], y - l[1]) > l[2] + r) && ROADS.every(([l, h]) => near(l, x, y) > h + r) && y < 396 + x * 0.36 && !B.some(b => within(b, x, y, r + 1.5));
	for (let g = 0; trees.length < 760 && g < 40000; g++) { const x = rnd() * WM, y = rnd() * HM; if (!inside(EDGE, x, y) && clear(x, y, 7)) trees.push([x, y, 5 + rnd() * 3.5, ["#4a6b36", "#56783d", "#3f5f33"]]); }
	const n = trees.length;
	for (let i = 0; i < 1200; i++) { const x = rnd() * WM, y = rnd() * HM, r = 2.6 + rnd() * 2; if (rnd() < 0.3 && inside(EDGE, x, y) && clear(x, y, r + 2) && !PATCH.some(p => inside(p, x, y) || near([...p, p[0]], x, y) < 5) && !within(YARD, x, y, 6) && Math.hypot(x - WELL[0], y - WELL[1]) > 16 && !trees.slice(n).some(t => Math.hypot(t[0] - x, t[1] - y) < 12)) trees.push([x, y, r, ["#6f8f45", "#7a9a4e"]]); }
	// The bandits' camp, the wild dogs' den, the road robbers' barricade, the crow tree, the rats
	put(blob(350, 478, 22, "#a5865a", 0.1, 'stroke="#5b4128" stroke-width="7" stroke-dasharray="12 5"')); for (const [x, y, c] of [[338, 470, "#7a3f3a"], [362, 470, "#4f5f4a"], [352, 490, "#6a5a3a"], [336, 486, "#5a4a5f"]]) put(at(x, y, x * 7 % 40 - 20, R(8, 7, c) + `<path d="M0 ${-3.5 * S}V${3.5 * S}" stroke="#2b2116" stroke-width="3"/>`)); put(fire(350, 478));
	put(blob(146, 196, 13, "#7d6a4a", 0.12)); for (const [x, y, r] of [[136, 188, 6], [146, 184, 7], [156, 189, 5.5]]) put(rock(x, y, r)); put(circ(146, 193, 3.6, "#1d1612")); for (const [x, y] of [[138, 203], [152, 205]]) put(at(x, y, 30, `<path d="M-7 0H7" stroke="#f3ecd6" stroke-width="3"/><circle cx="-7" r="3" fill="#f3ecd6"/><circle cx="7" r="3" fill="#f3ecd6"/>`));
	put(at(329, 72, 33, R(9, 2.4, "#6b4526", INK, -7, 0) + R(5, 5, "#7a5330", INK, -13, -1) + R(4, 4, "#7a5330", INK, -12, 5)), at(262, 34, 15, R(10, 8, "#4f5f4a")), fire(274, 40), wide(smooth([[276, 42], [298, 56], [320, 72]]), 1.6, "#7d6a4a", 'stroke-dasharray="8 8"'));
	put(tree(396, 62, 9, ["#4a3a30"])); for (let i = 0; i < 8; i++) { const a = i * 0.785; put(at(396 + Math.cos(a) * 12, 62 + Math.sin(a) * 10, i * 40, `<path d="M-9 -4Q-4 -5 0 0Q4 -5 9 -4Q3 -1 0 5Q-3 -1 -9 -4Z" fill="#1d1d24"/>`)); }
	for (const t of trees.sort((a, b) => a[1] - b[1])) put(tree(...t));
	const FOES = [[366, 452, 8, "hard"], [328, 500, 5, "medium"], [166, 180, 6, "easy"], [196, 236, 4, "easy"], [244, 24, 5, "medium"], [352, 78, 4, "medium"], [412, 44, 6, "easy"], [282, 380, 5, "easy"], [398, 236, 6, "easy"], [282, 470, 5, "easy"]]; FOES.forEach(f => count(...f)); console.log("outskirts enemies:", FOES.reduce((a, f) => a + f[2], 0));
	frame();
	label(350, 512, "Bandits' camp", "", 22); label(146, 218, "wild dogs", "", 19); label(240, 48, "road robbers", "", 19, "end"); label(396, 84, "crows", "", 19); label(398, 251, "wild boars", "", 18); label(282, 485, "muggers at Night", "", 18);
	label(264, 340, "The scrapyard", "", 20); label(192, 311, "well", "", 17); label(ned.x + 6, ned.y - 18, "Nedward the Foul", "with his telescope", 22); label(148, 244, "The Mud Lanes", "small crooked houses", 26); label(424, 412, "The Back Lanes", "", 24); label(tavern.x - 4, tavern.y - 11, "Tavern", "", 19); label(232, 62, "pig farm", "", 20); label(414, 124, "grain farm", "", 20);
	way(232, 534, "&#8595; the City, east road gate", "start"); way(358, 18, "to Mountain Town &#8593;", "start");
	panel("The Outskirts", [[dash("#6f6a5f", 30) + dash("#a8a297", 24), "Road (you can drive)"], [dash("#5f452b", 20) + dash("#a37e52", 15), "Mud lanes (you can drive, slowly)"], ['<rect x="12" y="-11" width="32" height="22" fill="#8a6a44" stroke="#2b2116" stroke-width="2"/><path d="M12 0H44" stroke="#2b2116" stroke-width="3"/><rect x="30" y="-8" width="9" height="7" fill="#b5b0a5" stroke="#2b2116"/>', "Small houses, patched roofs"], ['<rect x="8" y="-13" width="40" height="26" fill="#8a4a36" stroke="#2b2116" stroke-width="2"/>', "Farmstead"], [dash("#7d5a35", 26), "Vegetable patches"], [dash("#4f9fc2", 24), "The City's moat"], ['<circle cx="28" r="18" fill="#4a6b36"/>', "Trees on hills: the edge"]], "Who's there (how many)", [["easy", "Easy: dogs, crows, boars, rats, muggers"], ["medium", "Medium: robbers, bandits"], ["hard", "Hard: the bandit boss and his men"]], "outskirts_map.svg");
}

// =============================================== Mountain Town ===============================================
{
	start(3.5, 540, 600, 29);
	const MAIN = smooth([[404, 625], [400, 562], [440, 506], [392, 454], [300, 470], [222, 444], [214, 388], [290, 362], [392, 366], [432, 316], [382, 264], [290, 274], [214, 252], [206, 196], [258, 160], [272, 122]]);
	const SIDE = [smooth([[214, 252], [156, 246], [112, 216]]), smooth([[432, 316], [470, 306]]), smooth([[290, 362], [300, 318], [290, 274]])], STEPS = [smooth([[300, 470], [312, 416], [290, 362]]), smooth([[290, 274], [300, 226], [258, 160]])], UP = smooth([[272, 112], [280, 60], [274, -20]]);
	const FALL = smooth([[440, -20], [452, 90], [492, 190], [506, 300], [494, 420], [520, 520], [560, 580]]), SQ = [300, 318];
	ROADS = [[MAIN, 5.5], ...SIDE.map(p => [p, 3.5]), ...STEPS.map(p => [p, 2.2])];
	KEEP = (x, y) => near(FALL, x, y) > 14 && Math.hypot(x - SQ[0], y - SQ[1]) > 24.5 && !(y < 134 && x > 240 && x < 304) && x > 60 && x < 500 && y > 130 && Math.hypot(x - 100, y - 200) > 22 && !(x > 412 && y > 516 && y < 562 && x < 470);
	ground("#7f9a63", ["#76915a", "#8aa56e", "#6f8955"]);
	layer([[-30, 520], [90, 500], [190, 512], [300, 508], [420, 470], [600, 440], [600, -40], [-30, -40]], "#8d9a7a", "#55604a");
	layer([[-30, 430], [80, 410], [180, 418], [300, 414], [400, 412], [600, 370], [600, -40], [-30, -40]], "#a3a89a", "#646b60");
	layer([[-30, 340], [90, 318], [190, 322], [300, 340], [400, 318], [600, 280], [600, -40], [-30, -40]], "#c3c9cb", "#7b8489");
	layer([[-30, 240], [80, 206], [170, 220], [250, 226], [350, 226], [600, 200], [600, -40], [-30, -40]], "#dde3e8", "#8f9aa3");
	layer([[-30, 130], [90, 110], [200, 138], [330, 142], [450, 120], [600, 110], [600, -40], [-30, -40]], "#f3f6f9", "#a9b4bd");
	put(wide(FALL, 15, "#6b7880"), wide(FALL, 11, "#5fa9c8"), wide(FALL, 4, "#c9e8f2", 'opacity="0.7"'));
	for (const [y, x] of [[196, 493], [318, 505], [440, 497]]) put(at(x, y, 0, R(17, 7, "#eef8fb", 'stroke="#6b7880" stroke-width="2"') + [-6, -3, 0, 3, 6].map(k => `<path d="M${k * S} ${-3 * S}V${3 * S}" stroke="#8cc8de" stroke-width="3"/>`).join("")));
	row(SIDE, 6, "#6f6a5f", "#b5afa3"); row([MAIN], 9, "#5d6066", "#9fa1a5"); put(wide(MAIN, 0.6, "#f6f3ea", 'stroke-dasharray="14 12"'));
	put(...STEPS.map(p => wide(p, 4.4, "#5d6066")), ...STEPS.map(p => wide(p, 3, "#e4e2da", 'stroke-dasharray="6 6"')), wide(UP, 4, "#5d6066"), wide(UP, 2.6, "#d8d2c2"));
	put(blob(...SQ, 25, "#5d6066", 0.04), blob(...SQ, 23.5, "#cfcabd", 0.04));
	// Round the square, by the mine, then the houses
	B.push({ x: 266, y: 318, w: 24, h: 15, r: 90, col: "#8a3f36", name: "Inn" }, { x: 333, y: 318, w: 20, h: 13, r: 90, col: "#4f5f86", name: "Town hall" });
	const smithy = by(1, 0.62, -1, 18, 13, "#4b5560", "Smithy"), shop = by(0, 0.91, -1, 14, 10, "#6f35c9", "MysticalEast");
	const TOWN = ["#7a4a34", "#8a5a3a", "#6f5240", "#5f6a78", "#86503f"], size = () => [10 + rnd() * 4, 8 + rnd() * 2];
	houses(0, 0.17, 0.93, 0.0125, size, TOWN); houses(1, 0.12, 0.6, 0.12, size, TOWN); houses(4, 0.3, 0.8, 0.17, size, TOWN, 0.8); houses(5, 0.2, 0.8, 0.17, size, TOWN, 0.8);
	ROADS.push([[[274, 318], [326, 318]], 0.1]); KEEP = () => true; B.filter(b => /Inn|hall/.test(b.name)).forEach(b => b.square = true); check("mountain town"); ROADS.pop();
	for (const b of [...B].sort((p, q) => p.y - q.y)) { roof(b, b.y < 300 ? 1 : b.y < 400 ? 0.7 : 0); put(at(b.x, b.y, b.r, R(1.8, 1.8, "#8d897f", 'stroke="#2b2116" stroke-width="1.5"', b.w * 0.25, -b.h * 0.2))); }
	put(circ(...SQ, 4.4, "#8d897f", INK), circ(...SQ, 3, "#bfe3ee", INK), circ(...SQ, 1, "#fff", INK)); for (const [x, y] of [[288, 304], [312, 304], [288, 332], [312, 332]]) put(circ(x, y, 3, "#ffd76a", 'opacity="0.5"'), circ(x, y, 1, "#ffb52e", INK));
	// Gas station at the foot, parking at the top, the mine, the lookout
	put(wide([[427, 532], [434, 536]], 9, "#9fa1a5"), at(445, 540, -8, R(38, 24, "#9b9890")), at(438, 536, -8, R(13, 9, "#f3f0e8") + R(2, 5, "#d13b3b", INK, -3) + R(2, 5, "#d13b3b", INK, 3)), at(456, 543, -8, R(10, 13, "#d13b3b")));
	put(at(272, 116, 0, R(44, 19, "#9fa1a5", 'stroke="#5d6066" stroke-width="4"') + [0, 1, 2, 3, 4, 5, 6].map(i => `<path d="M${(-18 + i * 6) * S} ${-9.5 * S}v30" stroke="#f6f3ea" stroke-width="3"/>`).join("") + R(3.6, 7, "#39508c", INK, -9, -4) + R(3.6, 7, "#c9a23b", INK, 9, -4)));
	put(blob(98, 198, 20, "#6b665e", 0.1, INK), at(106, 209, 25, R(11, 8, "#1d1a18") + R(13, 2, "#6b4526", INK, 0, -4) + R(2, 9, "#6b4526", INK, -6) + R(2, 9, "#6b4526", INK, 6)));
	for (const [x, y] of [[128, 208], [135, 213]]) put(at(x, y, 30, R(4, 5, "#7a6a50") + R(2.6, 3, "#3a3432", "")));
	put(circ(474, 305, 8, "#a3713f", INK), circ(474, 305, 6, "none", 'stroke="#4b2d18" stroke-width="2"'));
	const free = (x, y, r) => ROADS.every(([l, h]) => near(l, x, y) > h + r) && near(FALL, x, y) > r + 9 && near(UP, x, y) > r + 3 && !B.some(b => within(b, x, y, r + 1)) && Math.hypot(x - SQ[0], y - SQ[1]) > 27 + r && Math.hypot(x - 100, y - 200) > 24 + r && !(x > 240 && x < 304 && y > 98 && y < 134) && !(x > 412 && x < 474 && y > 518 && y < 562) && Math.hypot(x - 474, y - 305) > 10 + r && Math.hypot(x - 132, y - 210) > 8 + r;
	const ts = []; for (let i = 0; i < 9000 && ts.length < 330; i++) { const x = rnd() * WM, y = rnd() * HM, r = 3.4 + rnd() * 2.8; if (free(x, y, r) && (y > 90 || rnd() < 0.1) && !ts.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * 0.85)) ts.push([x, y, r]); }
	for (const [x, y, r] of ts.sort((a, b) => a[1] - b[1])) y < 340 ? snowtree(x, y, r) : put(tree(x, y, r, ["#3f6b4a", "#4a7a55", "#386044"]));
	rim(330, 20, ["#8d939a", "#9aa1a8", "#7d848c"], (x, y) => near(MAIN, x, y) > 15 && near(UP, x, y) > 11 && near(FALL, x, y) > 13);
	frame();
	label(300, 333, "The Square", "recruit soldiers here", 24); label(262, 302, "Inn", "", 18); label(338, 305, "Town hall", "", 18); label(98, 172, "The mine", "", 24); label(smithy.x, smithy.y + 15, "Smithy", "", 18); label(446, 566, "Gas station", "last fuel before the mountain", 20); label(304, 110, "Parking", "from here you walk", 22, "start"); label(474, 324, "Lookout", "", 18); label(478, 404, "waterfalls", "", 18, "end"); label(318, 422, "steps: a short cut", "", 17, "start"); label(shop.x, shop.y - 9, "MysticalEast", "", 18);
	way(386, 590, "&#8601; to the Outskirts", "end"); way(290, 20, "to the Mountain Peak &#8593;", "start");
	panel("Mountain Town", [[dash("#5d6066", 30) + dash("#9fa1a5", 24), "Road with hairpin bends"], [dash("#5d6066", 17) + dash("#e4e2da", 12, 'stroke-dasharray="6 6"'), "Steps, on foot"], [dash("#6b7880", 28) + dash("#5fa9c8", 21), "River with waterfalls"], ['<rect x="10" y="-12" width="36" height="24" fill="#7a4a34" stroke="#2b2116" stroke-width="2"/><rect x="12" y="-10" width="32" height="9" fill="#f7f9fc"/><rect x="13" y="3" width="30" height="6" fill="#e3e9f2"/>', "Houses: snow on the high ones"], ['<circle cx="28" r="18" fill="#2f5f56"/><circle cx="25" cy="-4" r="11" fill="#eef3f7" opacity="0.85"/>', "Pine trees"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#8d939a" stroke="#3a362f" stroke-width="2"/>', "Rock: the edge"]], "", [], "mountain_town_map.svg");
}

// =============================================== The Mountain Peak ===============================================
{
	start(2.7, 800, 700, 41);
	const WALKS = [smooth([[360, 730], [362, 640], [300, 604], [220, 596], [158, 556], [186, 506], [280, 490]]), smooth([[362, 486], [440, 482], [540, 506], [624, 476], [642, 414], [596, 372], [562, 366]]), smooth([[440, 352], [370, 346], [280, 366], [186, 346], [146, 290], [178, 236], [210, 222]]), smooth([[312, 196], [370, 190], [424, 214], [470, 198], [474, 172]])];
	const SIDEP = [smooth([[642, 414], [694, 398], [722, 360]]), smooth([[540, 118], [600, 128], [650, 168], [700, 190]]), smooth([[412, 118], [366, 120], [330, 104]])], SLED = smooth([[548, 160], [600, 236], [690, 270], [760, 340], [760, 470], [700, 570], [590, 610], [480, 622], [386, 646]]);
	const RAV = [[smooth([[330, 566], [320, 490], [334, 416]]), 62], [smooth([[508, 440], [500, 360], [516, 284]]), 104], [smooth([[276, 296], [262, 210], [252, 120]]), 84]];
	const STONES = [[[294, 494, 5], [308, 480, 6], [326, 494, 5], [342, 480, 5.5]], [[546, 376, 6], [528, 356, 7], [510, 374, 5.5], [492, 350, 7], [472, 366, 6], [456, 346, 5.5]], [[226, 228, 5.5], [242, 208, 6], [258, 222, 5], [274, 198, 6.5], [294, 208, 5]]];
	ground("#a9b0b0", ["#a0a7a7", "#b4bbbb", "#98a09f"]);
	layer([[-40, 640], [140, 636], [260, 640], [420, 600], [560, 580], [700, 620], [860, 600], [860, -40], [-40, -40]], "#c3cacd", "#7b8489");
	layer([[-40, 470], [90, 440], [230, 430], [400, 420], [560, 420], [700, 440], [860, 410], [860, -40], [-40, -40]], "#dbe1e6", "#8f9aa3");
	layer([[-40, 330], [90, 270], [230, 300], [380, 280], [540, 270], [680, 300], [860, 260], [860, -40], [-40, -40]], "#ebeff3", "#a0abb4");
	layer([[120, -40], [170, 90], [300, 150], [390, 226], [520, 224], [610, 160], [690, 60], [720, -40]], "#fbfcfe", "#b3bec8");
	for (let i = 0; i < 110; i++) { const x = rnd() * WM, y = rnd() * 460; put(line([[x, y], [x + 8, y - 2], [x + 18, y]], 1, "#fff", 'opacity="0.8"')); }
	// A ravine: a jagged crack, widest in the middle
	for (const [p, w] of RAV) {
		const n = p.length - 1, jag = p.map(() => [0.82 + rnd() * 0.36, 0.82 + rnd() * 0.36]);
		const side = (s, k, add) => p.map(([x, y], i) => { const a = p[Math.max(0, i - 1)], b = p[Math.min(n, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), d = s * (w / 2 * k * Math.sin(Math.PI * i / n) ** 0.55 * jag[i][s > 0 ? 0 : 1] + add); return [x - (b[1] - a[1]) / l * d, y + (b[0] - a[0]) / l * d]; });
		const crack = (k, add, c, more = "") => put(`<path d="${shape([...side(1, k, add), ...side(-1, k, add).reverse()])}" fill="${c}" stroke-linejoin="round" ${more}/>`);
		crack(1, 6, "#6b757e", 'stroke="#2b2116" stroke-width="2"'); crack(1, 2.5, "#4d565f"); crack(1, 0, "#1b2433"); crack(0.5, 0, "#32435c", 'opacity="0.7"');
	}
	for (const [x, y, r] of STONES.flat()) put(blob(x + 2, y + 3.5, r + 1, "#0c111a", 0.08, 'opacity="0.7"'), blob(x, y, r, "#7d868f", 0.1, INK), blob(x - 0.6, y - 0.8, r * 0.72, "#f3f6f9", 0.1));
	put(wide(SLED, 9, "#7fb4d6", 'opacity="0.55"'), wide(SLED, 5, "#d9eefa"), wide(SLED, 1, "#5a9bc4", 'stroke-dasharray="16 12"'));
	row([...WALKS, ...SIDEP], 4.4, "#5d6066", "#cdb98f");
	// The cottage at the foot
	put(wide([[363, 655], [380, 656]], 3.4, "#cdb98f")); roof({ x: 388, y: 660, w: 16, h: 12, r: -8, col: "#7a4a34" }, 0.8); put(fire(372, 666));
	// The ice cave
	put(blob(728, 344, 20, "#8fb9d0", 0.1, INK), blob(728, 340, 15, "#cfe8f4", 0.12), at(723, 357, 0, R(12, 9, "#13202e")), circ(732, 341, 4, "#b3262e", 'opacity="0.5"'), circ(732, 341, 2, "#ff5a4a", INK));
	// The monastery: gate in the south, halls, and the courtyard at the back
	const hall = (x, y, w, h, r, c) => roof({ x, y, w, h, r, col: c }, 0.55);
	put(at(476, 112, 0, R(138, 118, "#5b6470", 'stroke="#2b2116" stroke-width="3"') + R(132, 112, "#b9bec4", "")), at(476, 92, 0, R(78, 66, "#d8d3c4", INK)));
	hall(476, 142, 78, 26, 0, "#3c4f73"); hall(424, 112, 92, 22, 90, "#3c4f73"); hall(528, 108, 84, 22, 90, "#4b5f86"); for (let i = 0; i < 8; i++) put(at(441 + i * 10, 126.5, 0, R(1.8, 1.8, "#8d897f")));
	put(circ(470, 84, 15, "#8d949c", INK), circ(470, 84, 11, "#b9c0c8", INK), `<path d="M${X(472)} ${Y(75)}l-18 26h14l-8 22l26 -32h-14l10 -16z" fill="#ffd23f" stroke="#2b2116" stroke-width="2.5"/>`);
	for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283 + 0.3; put(circ(470 + Math.cos(a) * 20, 84 + Math.sin(a) * 20, 2, "#3b68b0", INK), circ(470 + Math.cos(a) * 20, 83 + Math.sin(a) * 20, 1.1, "#e8b890", INK)); }
	for (const [x, y] of [[504, 72], [510, 79], [504, 86], [510, 93], [504, 100]]) put(circ(x, y, 2.2, "#c9a24e", INK), at(x, y, 0, `<path d="M-9 0H9" stroke="#6b4526" stroke-width="4"/>`));
	put(at(474, 170, 0, R(20, 7, "#4b5560") + R(8.5, 4, "#c3ccd4", INK, -4.6) + R(8.5, 4, "#c3ccd4", INK, 4.6))); for (const x of [460, 488]) put(circ(x, 170, 6, "#5b6470", INK), circ(x, 170, 3.4, "#3c4f73", INK));
	// The summit with the lightning rod
	put(wide([[476, 60], [478, 34]], 4, "#5d6066"), wide([[476, 60], [478, 34]], 2.6, "#e4e2da", 'stroke-dasharray="6 5"'), circ(478, 26, 12, "#8d949c", INK), circ(478, 26, 8, "#cdd3d9", INK), circ(478, 26, 2.4, "#f2c14e", INK), `<circle cx="${X(478)}" cy="${Y(26)}" r="46" fill="none" stroke="#6fb6ff" stroke-width="4" stroke-dasharray="4 12"/>`);
	for (const [x, y, n] of [[136, 520, 1], [670, 448, 2], [112, 262, 3]]) put(`<g transform="translate(${X(x)} ${Y(y)})"><circle r="26" fill="#fff3b0" opacity="0.75"/><path d="M-4 0Q-26 -20 -24 8Q-14 12 -4 8ZM4 0Q26 -20 24 8Q14 12 4 8Z" fill="#fff" stroke="#8a7a3a" stroke-width="2"/><path d="M0 -8L9 18H-9Z" fill="#f2c14e" stroke="#8a7a3a" stroke-width="2"/><circle cy="-11" r="6" fill="#f6e2c8" stroke="#8a7a3a" stroke-width="2"/><text y="46" font-size="19" font-weight="800" text-anchor="middle" ${HALO}>${n}</text></g>`);
	for (const [x, y] of [[340, 130], [352, 94], [322, 120], [378, 140], [392, 92]]) put(at(x, y, rnd() * 90 - 45, `<ellipse rx="5.5" ry="3.8" fill="#b59a7a" stroke="#2b2116" stroke-width="1.5"/><path d="M5 -2l7 -5M5 0l8 -2" stroke="#b59a7a" stroke-width="3"/>`));
	for (const [x, y] of [[694, 178], [712, 200], [724, 178]]) put(at(x, y, 10, `<ellipse rx="10" ry="6" fill="#f4f1e8" ${INK}/><circle cx="-11" cy="-3" r="4" fill="#f4f1e8" ${INK}/><path d="M-12 -7q4 -9 10 -6" stroke="#5b4128" stroke-width="3" fill="none"/>`));
	const lines = [...WALKS, ...SIDEP, SLED], free = (x, y, r) => lines.every(l => near(l, x, y) > r + 5) && RAV.every(([p, w]) => near(p, x, y) > w / 2 + r + 5) && !(x > 396 && x < 556 && y < 184) && Math.hypot(x - 728, y - 344) > 24 + r && Math.hypot(x - 388, y - 660) > 14 + r && [[136, 524], [670, 452], [112, 266]].every(a => Math.hypot(x - a[0], y - a[1]) > 15 + r);
	const ts = []; for (let i = 0; i < 12000 && ts.length < 360; i++) { const x = rnd() * WM, y = 250 + rnd() * 450, r = 4 + rnd() * 3.6; if (rnd() < (y - 230) / 420 && free(x, y, r) && !ts.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * 0.85)) ts.push([x, y, r]); }
	for (const t of ts.sort((a, b) => a[1] - b[1])) snowtree(...t);
	for (let i = 0; i < 90; i++) { const x = rnd() * WM, y = rnd() * 420, r = 3 + rnd() * 6; if (free(x, y, r)) put(rock(x, y, r, ["#8d959d", "#a0a8af"][i % 2]), circ(x - r * 0.1, y - r * 0.3, r * 0.45, "#fbfcfe", 'opacity="0.9"')); }
	rim(400, 26, ["#8d939a", "#9aa1a8", "#7d848c"], (x, y) => near(WALKS[0], x, y) > 15 && Math.hypot(x - 478, y - 26) > 26, [7, 8]);
	count(232, 574, 3, "easy"); count(570, 520, 4, "medium"); count(270, 338, 5, "medium");
	frame();
	label(402, 668, "The cottage", "you wake up here if you fall", 24, "start"); label(318, 452, "Jump 1", "the broken bridge", 22); label(502, 320, "Jump 2", "the ice pillars", 22); label(262, 168, "Jump 3", "the thin ridge", 22); label(502, 186, "The steel gates", "knock hard: a charged attack", 20, "start"); label(552, 78, "The Thunder Monks", "halls, courtyard, your room", 26, "start"); label(470, 114, "courtyard", "", 17); label(424, 60, "your room", "", 17); label(515, 66, "dummies", "", 17); label(500, 26, "The summit", "lightning strikes here", 20, "start"); label(330, 82, "rabbits", "", 18); label(712, 222, "mountain goats", "", 18); label(728, 314, "Ice cave", "", 20); label(690, 500, "The sled run", "a fast way back down", 22); way(376, 688, "&#8595; to Mountain Town", "start");
	panel("The Mountain Peak", [[dash("#5d6066", 17) + dash("#cdb98f", 12), "Path, only on foot"], ['<rect x="0" y="-14" width="56" height="28" fill="#1b2433"/><circle cx="16" r="8" fill="#f3f6f9" stroke="#2b2116" stroke-width="2"/><circle cx="40" cy="-3" r="7" fill="#f3f6f9" stroke="#2b2116" stroke-width="2"/>', "Ravine: jump from rock to rock"], ['<circle cx="28" r="18" fill="#fff3b0"/><path d="M24 0Q8 -14 8 6Q16 9 24 6ZM32 0Q48 -14 48 6Q40 9 32 6Z" fill="#fff" stroke="#8a7a3a" stroke-width="2"/><path d="M28 -6L34 13H22Z" fill="#f2c14e" stroke="#8a7a3a" stroke-width="2"/>', "The strange image of an angel (3)"], [dash("#7fb4d6", 24) + dash("#d9eefa", 14), "Sled run: open after the monks"], ['<circle cx="28" r="4" fill="#b3262e" stroke="#2b2116"/><circle cx="28" r="12" fill="#b3262e" opacity="0.4"/>', "Demon item (Witch, the war)"], ['<circle cx="28" r="11" fill="#c9a24e" stroke="#2b2116" stroke-width="2"/><path d="M12 0H44" stroke="#6b4526" stroke-width="5"/>', "Target dummies"], ['<path d="M12 8L18 -14L36 -16L46 2L36 15L18 16Z" fill="#8d939a" stroke="#3a362f" stroke-width="2"/>', "Rock: the edge"]], "Mountain wolves (how many)", [["easy", "Easy: a small pack"], ["medium", "Medium: bigger packs"]], "mountain_peak_map.svg");
	console.log("mountain peak", W, H);
}
