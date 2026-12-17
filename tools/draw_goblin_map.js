// Draws docs/goblin_forest_map.svg: a proposal for the Goblin Forest from above (440 x 340 m, north is up).
//   node tools/draw_goblin_map.js   (then turn the svg into a png with a browser)
const fs = require("fs"), path = require("path");
const S = 4, MX = 60, MY = 60, WM = 440, HM = 340;
const W = MX * 2 + WM * S + 480, H = MY * 2 + HM * S;
const X = x => (MX + x * S).toFixed(1), Y = y => (MY + y * S).toFixed(1);
let seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const o = [];

// --- The layout, in metres from the north-west corner -------------------------------------------------
const RIVER = [[108, 8], [116, 34], [132, 60], [162, 78], [205, 90], [252, 102], [284, 124], [300, 160], [298, 205], [288, 248], [292, 290], [306, 348]];
const MAIN = [[448, 52], [415, 58], [380, 82], [338, 100], [310, 122], [290, 138], [268, 154], [252, 165], [205, 180], [158, 196], [125, 222], [98, 248], [78, 268], [48, 296], [22, 318], [-8, 340]];
const PATHS = [
	[[338, 100], [318, 74], [286, 54], [252, 44], [218, 46], [186, 58], [163, 78], [140, 98], [112, 108], [82, 104]],   // north loop
	[[82, 104], [58, 136], [52, 176], [64, 216], [78, 262]],                                                              // west side
	[[338, 100], [360, 130], [372, 170], [362, 212], [330, 242], [289, 250], [252, 262], [218, 274], [170, 278], [124, 274], [80, 266]], // south loop
	[[252, 262], [262, 300], [258, 348]],                                                                                 // to the swamps
];
const TRAILS = [
	[[82, 104], [84, 70], [98, 38], [109, 26]],             // the cave
	[[218, 274], [214, 250], [208, 226], [205, 205]],       // the hole in the fence
	[[362, 212], [384, 244], [392, 276]],                   // the dump
];
const TOWN = [205, 180], TOWN_R = 46;
// Clearings without trees: [x, y, radius]
const CLEAR = [[380, 56, 25], [372, 176, 24], [230, 44, 18], [82, 100, 22], [216, 278, 26], [74, 268, 32], [392, 282, 20], [108, 22, 13], [334, 104, 12], [262, 306, 8], [290, 138, 13], [289, 250, 13], [163, 78, 13], [...TOWN, TOWN_R + 9].flat()];

// --- Helpers -------------------------------------------------------------------------------------------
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
const circ = (x, y, r, col, extra = "") => `<circle cx="${X(x)}" cy="${Y(y)}" r="${(r * S).toFixed(1)}" fill="${col}" ${extra}/>`;
const rect = (x, y, w, h, rot, col, extra = "") => `<rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" ${extra}/>`;
const INK = 'stroke="#2b2116" stroke-width="2"';
function label(x, y, name, sub = "", size = 25, anchor = "middle") {
	const st = 'paint-order="stroke" stroke="#f6eed8" stroke-width="7" stroke-linejoin="round"';
	let s = `<text x="${X(x)}" y="${Y(y)}" font-size="${size}" font-weight="700" text-anchor="${anchor}" ${st}>${name}</text>`;
	sub.split("|").filter(Boolean).forEach((t, i) => s += `<text x="${X(x)}" y="${+Y(y) + 22 + i * 20}" font-size="17" text-anchor="${anchor}" ${st}>${t}</text>`);
	return s;
}
const hut = (x, y, r, col = "#9a7444") => circ(x, y, r, col, INK) + circ(x, y, r * 0.35, "#5f4527");
const fire = (x, y) => circ(x, y, 2, "#5a5148") + circ(x, y, 1.2, "#ff8c2a");
const tent = (x, y, rot, col) => rect(x, y, 7, 5, rot, col, INK) + `<path d="M${-3.5 * S} 0H${3.5 * S}" transform="translate(${X(x)} ${Y(y)}) rotate(${rot})" ${INK}/>`;
const count = (x, y, n, level) => `<g transform="translate(${X(x)} ${Y(y)})"><circle r="17" fill="${LEVEL[level]}" stroke="#fff" stroke-width="3"/><text y="6" font-size="17" font-weight="700" fill="#fff" text-anchor="middle">${n}</text></g>`;
const LEVEL = { easy: "#3f8f4a", medium: "#d9822b", hard: "#b3262e" };

// --- Ground, river, roads --------------------------------------------------------------------------------
o.push(`<defs><clipPath id="m"><rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46"/></clipPath></defs><g clip-path="url(#m)">`);
o.push(`<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" fill="#7f9d58"/>`);
for (let i = 0; i < 90; i++) o.push(blob(rnd() * WM, rnd() * HM, 8 + rnd() * 18, ["#86a55d", "#779452", "#8bab63"][i % 3], 0.2, 'opacity="0.6"'));
// The ground gets muddier and burnt towards the orcs, and wet towards the swamps.
o.push(blob(40, 310, 75, "#8d7a4e", 0.15, 'opacity="0.55"'), blob(268, 338, 40, "#5f7a55", 0.15, 'opacity="0.8"'));
for (const c of CLEAR) o.push(blob(c[0], c[1], c[2], "#b3ad72", 0.07));
o.push(line(RIVER, 15, "#8f8a5c"), line(RIVER, 11, "#4f8fb0"), line(RIVER, 5, "#6aa8c5"));
for (const p of PATHS) o.push(line(p, 4.6, "#8a6a40"), line(p, 3.4, "#c39a62"));
for (const p of TRAILS) o.push(line(p, 1.6, "#c39a62", 'stroke-dasharray="9 11"'));
o.push(line(MAIN, 7.6, "#7a5a34"), line(MAIN, 6, "#d2aa70"));

// --- Trees -----------------------------------------------------------------------------------------------
const trees = [];
for (let i = 0; i < 9000; i++) {
	const x = rnd() * (WM + 10) - 5, y = rnd() * (HM + 10) - 5;
	const border = Math.min(x, y, WM - x, HM - y) < 15;
	const r = border ? 5 + rnd() * 3 : 3 + rnd() * 3.2;
	if (near(MAIN, x, y) < r + 5 || PATHS.some(p => near(p, x, y) < r + 3) || TRAILS.some(p => near(p, x, y) < r + 1.4) || near(RIVER, x, y) < r + 7) continue;
	if (CLEAR.some(c => Math.hypot(x - c[0], y - c[1]) < c[2] + r * 0.7)) continue;
	if (trees.some(t => Math.hypot(t[0] - x, t[1] - y) < (t[2] + r) * (border ? 0.62 : 0.86))) continue;
	if (!border && rnd() < 0.25) continue;
	trees.push([x, y, r, border]);
}
trees.sort((a, b) => a[1] - b[1]);
for (const [x, y, r, b] of trees) {
	const c = b ? ["#2f4f2c", "#2a4728", "#35562f"] : ["#4a7336", "#54803c", "#3f6831"];
	o.push(circ(x + 0.9, y + 1.1, r, "#1d2a14", 'opacity="0.35"'), circ(x, y, r, c[Math.floor(rnd() * 3)]), circ(x - r * 0.25, y - r * 0.28, r * 0.55, "#fff", 'opacity="0.1"'));
}

// --- The places --------------------------------------------------------------------------------------------
// Knights' camp
o.push(tent(370, 44, -20, "#c8ccd6"), tent(383, 40, 5, "#b9452f"), tent(394, 46, 25, "#c8ccd6"), fire(382, 53), rect(366, 56, 1, 7, 10, "#7a5a34", INK), rect(396, 57, 3, 3, 0, "#8a6a40", INK));
// Robbed wagon at the split
o.push(rect(331, 111, 9, 5, 25, "#7a5532", INK), circ(327, 105, 1.8, "#4a3520", INK), circ(338, 115, 1.8, "#4a3520", INK), rect(322, 112, 2.4, 2.4, 20, "#c79a55", INK), rect(327, 117, 2.4, 2.4, 50, "#c79a55", INK));
// Toll bridge
o.push(rect(289, 138.5, 22, 9, -39, "#a9a296", INK), rect(289, 138.5, 22, 5.5, -39, "#c4bdb0"), hut(302, 142, 4));
// Fallen giant over the river
o.push(line([[146, 92], [163, 78], [181, 63]], 7, "#4b341f"), line([[146, 92], [163, 78], [181, 63]], 5, "#7d5834"), circ(145, 93, 5.5, "#4b341f"), circ(183, 61, 3.6, "#c9a36b", INK));
// Ford
for (let i = 0; i < 7; i++) o.push(circ(281 + i * 2.8, 250 + (i % 2) * 2.2 - 1, 1.5, "#b8b2a4", INK));
// Swamp: boards and pools
o.push(circ(247, 320, 5, "#4c6b52"), circ(278, 318, 6, "#4c6b52"), circ(272, 332, 4, "#4c6b52"));
for (let i = 0; i < 9; i++) o.push(rect(261.5 - i * 0.35, 303 + i * 4.2, 6, 2.8, 0, "#8a6a40", INK));
// Mushrooms
for (const [x, y, r] of [[222, 36, 3.4], [232, 33, 2.4], [240, 38, 3], [219, 53, 2.2], [238, 52, 2.6]]) o.push(circ(x, y, r * 1.9, "#8ef0d0", 'opacity="0.35"'), circ(x, y, r, "#d34f6a", INK), circ(x - r * .3, y - r * .2, r * .25, "#fff"), circ(x + r * .4, y + r * .3, r * .2, "#fff"));
// Old watchtower on its hill
o.push(circ(80, 97, 17, "#98a566"), circ(80, 97, 12, "#a7b173"), circ(80, 97, 7, "#8e8a82", INK), circ(80, 97, 4.4, "#5e5a54", INK), rect(90, 103, 4, 3, 30, "#8e8a82", INK), rect(70, 106, 3, 3, 10, "#8e8a82", INK));
// Waterfall and cave
o.push(`<path d="M${X(84)} ${Y(-2)}L${X(88)} ${Y(13)}L${X(101)} ${Y(17)}L${X(116)} ${Y(16)}L${X(130)} ${Y(12)}L${X(138)} ${Y(-2)}Z" fill="#7e7a72" ${INK}/>`, rect(108, 15, 8, 9, 0, "#dff1f7"), rect(100.5, 17, 5, 4, 0, "#1e1a16", INK));
// Boar pens
o.push(rect(358, 181, 15, 13, 8, "#9b7d4c", 'stroke="#4a3520" stroke-width="5"'), rect(385, 172, 13, 12, -10, "#9b7d4c", 'stroke="#4a3520" stroke-width="5"'));
for (const [x, y] of [[355, 179], [361, 184], [382, 170], [387, 174]]) o.push(`<ellipse cx="${X(x)}" cy="${Y(y)}" rx="8" ry="5" fill="#3b2a1e"/>`);
o.push(hut(383, 190, 4));
// Woodcutters
for (const [x, y, r] of [[203, 287, 0], [206, 291, 0], [230, 290, 70]]) o.push(rect(x, y, 12, 2.6, r, "#8a6238", INK));
for (const [x, y] of [[225, 266], [232, 280], [201, 268], [196, 280], [237, 270]]) o.push(circ(x, y, 1.6, "#d9b27a", INK));
o.push(hut(211, 263, 4), fire(220, 283));
// War camp
for (const [a, b] of [[14, 118], [152, 256], [284, 304], [330, 350]]) {
	const p = [];
	for (let k = a; k <= b; k += 4) p.push([74 + Math.cos(k * Math.PI / 180) * 27, 270 + Math.sin(k * Math.PI / 180) * 27]);
	o.push(line(p, 1.8, "#3d2a18", 'stroke-dasharray="3 10"'));
}
for (const p of [[60, 258], [62, 282], [86, 286], [93, 262], [74, 250]]) o.push(tent(p[0], p[1], p[0] * 7 % 60, "#8c3b2c"));
o.push(fire(77, 270), rect(68, 270, 3, 3, 45, "#d8d0b8", INK));
// Gate to the orcs
o.push(rect(17, 322, 5, 15, 40, "#5b3d22", INK), circ(12.5, 317, 2.6, "#d8d0b8", INK), circ(22, 328, 2.6, "#d8d0b8", INK));
// Swamp gate
o.push(rect(260.5, 298, 11, 2.4, 0, "#5b3d22", INK));
// The dump
for (let i = 0; i < 26; i++) { const a = rnd() * 6.3, r = Math.sqrt(rnd()) * 11; o.push(rect(394 + Math.cos(a) * r, 284 + Math.sin(a) * r, 2 + rnd() * 3, 2 + rnd() * 3, rnd() * 90, ["#8c5a3a", "#6d7f8c", "#b59a4a", "#7a6a8c"][i % 4], 'stroke="#2b2116" stroke-width="1.5"')); }
// Goblin Town: fence with a gate east and west, a hole south
const at = a => [TOWN[0] + Math.cos(a * Math.PI / 180) * TOWN_R, TOWN[1] + Math.sin(a * Math.PI / 180) * TOWN_R];
o.push(circ(...TOWN, TOWN_R, "#a58a58"));
o.push(line(MAIN.slice(6, 11), 6, "#d2aa70"));
for (const [a, b] of [[-6, 82], [92, 154], [166, 334]]) { const p = []; for (let k = a; k <= b; k += 4) p.push(at(k)); o.push(line(p, 2.6, "#3d2a18"), line(p, 1.4, "#8a6238", 'stroke-dasharray="6 3"')); }
for (const a of [-29, -3, 151, 169]) o.push(circ(...at(a), 3.4, "#6b4a2a", INK));
for (const [x, y, r] of [[176, 165, 5], [184, 153, 4.4], [198, 146, 5], [214, 147, 4.2], [228, 154, 4.6], [172, 206, 4.6], [184, 214, 5], [233, 196, 5], [226, 209, 4.4], [238, 183, 3.8], [190, 168, 3.8]]) o.push(hut(x, y, r));
for (const [x, y, c] of [[222, 166, "#c2504a"], [230, 170, "#d8b04a"], [216, 190, "#5a8fb0"]]) o.push(rect(x, y, 6, 4, -18, c, INK));
o.push(circ(190, 197, 8.5, "#6e5230", INK), circ(190, 197, 6, "#c9a873", INK));   // the fighting pit
o.push(`<g transform="translate(${X(206)} ${Y(172)})">` + [[34, 0, "#6b4a2a"], [28, 18, "#8c5a3a"], [22, 40, "#6d7f8c"], [15, 10, "#b59a4a"], [8, 30, "#c2504a"]].map(([r, a, c]) => `<rect x="${-r}" y="${-r}" width="${r * 2}" height="${r * 2}" fill="${c}" ${INK} transform="rotate(${a})"/>`).join("") + "</g>");

// --- How many goblins ---------------------------------------------------------------------------------------
o.push(count(300, 127, 2, "easy"), count(246, 45, 4, "easy"), count(354, 167, 5, "medium"), count(196, 262, 5, "medium"), count(222, 136, "15+", "medium"), count(45, 258, 10, "hard"));
o.push("</g>");
o.push(`<rect x="${MX}" y="${MY}" width="${WM * S}" height="${HM * S}" rx="46" fill="none" stroke="#2b2116" stroke-width="5"/>`);

// --- Names -----------------------------------------------------------------------------------------------------
o.push(label(382, 25, "Knights' camp", "safe place, quests"), label(346, 128, "Robbed wagon", "", 20, "start"), label(318, 152, "Toll bridge", "", 22, "start"));
o.push(label(205, 241, "Goblin Town", "", 34), label(206, 161, "Junk Tower", "", 18), label(190, 211, "fighting pit", "", 16), label(226, 180, "market", "", 16));
o.push(label(243, 22, "Glowing mushrooms", ""), label(128, 112, "Fallen giant", "", 20, "start"), label(110, 127, "Old watchtower", "see the whole forest"), label(126, 34, "Waterfall cave", "hidden treasure", 22, "start"));
o.push(label(374, 204, "Boar pens"), label(216, 304, "Woodcutters"), label(76, 308, "War camp", "at war with the orcs"), label(392, 309, "The dump", "what goblins won't eat"), label(305, 254, "Stepping stones", "", 20, "start"), label(217, 252, "hole in the fence", "", 16, "start"));
const exit = (x, y, t, a) => `<text x="${X(x)}" y="${Y(y)}" font-size="22" font-weight="700" fill="#7a2f1d" text-anchor="${a}" paint-order="stroke" stroke="#f6eed8" stroke-width="7">${t}</text>`;
o.push(exit(434, 80, "to Smalltowne &#8594;", "end"), exit(32, 334, "&#8592; to the Orc Camps", "start"), exit(270, 336, "&#8595; to the Mud Swamps", "start"));

// --- Side panel --------------------------------------------------------------------------------------------------
const px = MX + WM * S + 45;
let py = 130;
o.push(`<text x="${px}" y="${py}" font-size="50" font-weight="800">Goblin Forest</text><text x="${px}" y="${py + 34}" font-size="21">Layout idea, 440 by 340 metres</text>`);
py += 100;
const row = (pic, t) => { o.push(`<g transform="translate(${px} ${py})">${pic}</g><text x="${px + 75}" y="${py + 7}" font-size="21">${t}</text>`); py += 48; };
const bar = (c, w, d = "") => `<path d="M0 0H56" stroke="${c}" stroke-width="${w}" ${d}/>`;
row(bar("#7a5a34", 28) + bar("#d2aa70", 22), "Main road (you can drive)");
row(bar("#8a6a40", 18) + bar("#c39a62", 13), "Forest path");
row(bar("#c39a62", 7, 'stroke-dasharray="9 8"'), "Hidden trail");
row(bar("#4f8fb0", 24), "River");
row('<circle cx="28" r="20" fill="#2f4f2c"/>', "Thick trees: the edge");
py += 25;
o.push(`<text x="${px}" y="${py}" font-size="26" font-weight="700">Goblins (how many)</text>`); py += 42;
for (const [k, t] of [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]]) row(`<circle cx="28" r="17" fill="${LEVEL[k]}" stroke="#fff" stroke-width="3"/>`, t);
const ny = H - 190;
o.push(`<g transform="translate(${px + 30} ${ny})" stroke="#2b2116" stroke-width="5" fill="none"><path d="M0 60V0M-16 20L0 0L16 20"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle" fill="#2b2116" stroke="none">N</text></g>`);
o.push(`<path d="M${px} ${ny + 110}h${50 * S}m0 -9v18m${-50 * S} -18v18" stroke="#2b2116" stroke-width="4"/><text x="${px + 50 * S + 16}" y="${ny + 117}" font-size="21">50 metres</text>`);

fs.writeFileSync(path.join(__dirname, "../docs/goblin_forest_map.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
console.log(W, H, trees.length, "trees");
