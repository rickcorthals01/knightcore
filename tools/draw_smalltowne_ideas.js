// Draws docs/smalltowne_ideas.svg: Smalltowne as it is now, with ideas for new things on top (numbered).
//   node tools/draw_smalltowne_ideas.js   (then turn the svg into a png with a browser)
// Positions are the game's own metres: x is east, z is south, the roundabout is 0,0.
const fs = require("fs"), path = require("path");
const S = 6.4, X0 = -82, Z0 = -84, WM = 218, HM = 212, M = 50;
const W = Math.round(M * 2 + WM * S + 640), H = Math.round(M * 2 + HM * S);
const X = x => (M + (x - X0) * S).toFixed(1), Y = z => (M + (z - Z0) * S).toFixed(1);
let seed = 11;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const o = [];
const INK = 'stroke="#2b2116" stroke-width="2.5"', NEW = 'stroke="#e0218a" stroke-width="5"';

function curve(p) {
	const q = i => p[Math.max(0, Math.min(p.length - 1, i))];
	let d = `M${X(p[0][0])} ${Y(p[0][1])}`;
	for (let i = 0; i < p.length - 1; i++) {
		const a = q(i - 1), b = q(i), c = q(i + 1), e = q(i + 2);
		d += `C${X(b[0] + (c[0] - a[0]) / 6)} ${Y(b[1] + (c[1] - a[1]) / 6)} ${X(c[0] - (e[0] - b[0]) / 6)} ${Y(c[1] - (e[1] - b[1]) / 6)} ${X(c[0])} ${Y(c[1])}`;
	}
	return d;
}
const line = (p, w, col, extra = "") => `<path d="${curve(p)}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linecap="round" ${extra}/>`;
const circ = (x, z, r, col, extra = "") => `<circle cx="${X(x)}" cy="${Y(z)}" r="${(r * S).toFixed(1)}" fill="${col}" ${extra}/>`;
const rect = (x, z, w, h, rot, col, extra = "") => `<rect x="${-w * S / 2}" y="${-h * S / 2}" width="${w * S}" height="${h * S}" fill="${col}" transform="translate(${X(x)} ${Y(z)}) rotate(${rot})" ${extra}/>`;
const house = (x, z, w, h, rot, col, edge = INK) => rect(x, z, w, h, rot, col, edge) + `<path d="M${-w * S / 2} 0H${w * S / 2}" transform="translate(${X(x)} ${Y(z)}) rotate(${rot})" stroke="#2b2116" stroke-width="2" opacity="0.6"/>`;
const label = (x, z, t, size = 21) => `<text x="${X(x)}" y="${Y(z)}" font-size="${size}" font-weight="700" text-anchor="middle" paint-order="stroke" stroke="#f6eed8" stroke-width="6" stroke-linejoin="round">${t}</text>`;
const tag = (x, z, n) => `<g transform="translate(${X(x)} ${Y(z)})"><circle r="19" fill="#e0218a" stroke="#fff" stroke-width="4"/><text y="8" font-size="22" font-weight="800" fill="#fff" text-anchor="middle">${n}</text></g>`;
const near = (p, x, z) => {
	let b = 1e9;
	for (let i = 0; i < p.length - 1; i++) {
		const [ax, az] = p[i], dx = p[i + 1][0] - ax, dz = p[i + 1][1] - az, t = Math.max(0, Math.min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)));
		b = Math.min(b, Math.hypot(x - ax - dx * t, z - az - dz * t));
	}
	return b;
};

// --- What's there now ---------------------------------------------------------------------------------
const ROADS = [[[0, 0], [-90, -90]], [[0, 0], [28, -28]], [[0, 0], [-76, 76]]];
const PATHS = [[[0, 15], [0, 92]], [[37, -30], [60, -31], [85, -29], [134, -30]]];
const LANE = [[14, 10], [26, 18.5], [38, 25], [44, 37], [38, 51], [24, 58], [10, 58], [0, 56]];
const KEEP = [[0, 0, 24], [0, -31, 17], [-30, 0, 9], [34, 4, 13], [30, -42, 14], [-46, -31, 16], [-57, -21, 9], [-28, -50, 10], [-9, 31, 13], [-10, 50, 8], [106, -44, 10], [124, -43, 7], [108, -17, 16], [0, 112, 22]];
const HOMES = [[-27, -14.5, 7.5, 6.5, 62, "#b5654a"], [-27, 14.5, 7.5, 6.5, -62, "#5f7fa3"], [30, -13.5, 7.5, 6.5, 24, "#7a9a5a"], [19.5, 25.5, 7.5, 6.5, -38, "#c98f3d"], [8.5, 28, 7, 6.5, -16, "#8f5f96"],
	[48, 24, 8, 6.5, 62, "#b5654a"], [54, 39, 8, 7, 85, "#7a9a5a"], [47, 56, 8, 6.5, -50, "#5f7fa3"], [26, 67, 8, 6.5, 6, "#c98f3d"]];
const EXTRA = [[68, -41, 14], [-56, 63, 5], [23, 43, 14]];
const VIEW = (x, z) => z > 60 && z < 108 && Math.abs(x) < 4 + (108 - z) * 0.32;   // the view from the hill stays open

o.push(`<defs><clipPath id="m"><rect x="${M}" y="${M}" width="${WM * S}" height="${HM * S}" rx="40"/></clipPath></defs><g clip-path="url(#m)"><rect x="${M}" y="${M}" width="${WM * S}" height="${HM * S}" fill="#86a55d"/>`);
for (let i = 0; i < 120; i++) o.push(circ(X0 + rnd() * WM, Z0 + rnd() * HM, 4 + rnd() * 9, ["#8cab62", "#7d9c55"][i % 2], 'opacity="0.5"'));
o.push(circ(0, 112, 21, "#97b56c"), circ(0, 112, 14, "#a4c077"), circ(0, 112, 7, "#b2cc86"));
for (const p of PATHS) o.push(line(p, 3.4, "#a67c4b"));
for (const p of ROADS) o.push(line(p, 8.6, "#6e665c"), line(p, 7.6, "#a39b90"));
o.push(circ(30, -30, 9.5, "#a39b90"), circ(-46, -31, 12, "#a39b90"));
o.push(rect(0, -30, 25, 22, 0, "#a39b90"), circ(0, 0, 18, "#6e665c"), circ(0, 0, 17.4, "#b7afa3"));
// New lane
o.push(line(LANE, 4.4, "#e0218a"), line(LANE, 3.4, "#b9aa92"));
// Gardens inside the loop
for (const [x, z, c] of [[20, 40, "#7a5a38"], [27, 40, "#6d8f3f"], [20, 47, "#6d8f3f"], [27, 47, "#7a5a38"]]) o.push(rect(x, z, 6, 5.4, 0, c, NEW.replace("5\"", "3\"")));
for (let i = 0; i < 4; i++) for (const [x, z] of [[20, 40], [27, 40], [20, 47], [27, 47]]) o.push(rect(x, z - 2 + i * 1.35, 5, 0.35, 0, "#c9d98a"));
// Field halfway down the dirt path
o.push(rect(68, -42, 22, 14, 0, "#c9a94a", NEW));
for (let i = 0; i < 10; i++) o.push(rect(59 + i * 2.05, -42, 0.5, 12.5, 0, "#a5862f"));
o.push(circ(68, -42, 1, "#5b3d22", INK));
// Park, buildings
o.push(rect(-9, 31, 12, 20, 0, "#9cc06c", 'stroke="#3d6b33" stroke-width="5"'), line([[-9, 21], [-9, 46]], 1.8, "#a67c4b"));
for (const [x, z] of [[-13, 23], [-5, 24], [-13, 37], [-5, 36], [-5, 31]]) o.push(circ(x, z, 2.4, "#d987c4"), circ(x - .6, z - .6, 1.2, "#eba9da"));
o.push(house(0, -30, 14, 10, 0, "#d0342c"), circ(0, -30, 3, "#e9b04a", INK), house(-30, 0, 10, 8, 90, "#6a35b0"), house(34, 4, 16, 14, 90, "#a4543a"), house(30, -46, 14, 10, 0, "#5b6b80"));
o.push(house(-57, -21, 13, 7, 45, "#8a5a36"), house(-28, -50, 12, 10, 45, "#56683f"), house(-10, 50, 8, 7, 0, "#c73a52"), house(106, -44, 14, 10, 0, "#8a4a35"), house(124, -43, 8, 7, 0, "#a4543a"), rect(108, -17, 24, 18, 0, "none", 'stroke="#7a5a34" stroke-width="5" stroke-dasharray="4 6"'));
// New houses
for (const h of HOMES) o.push(house(...h, NEW));
// New centrepiece: one fountain with the statue in it
o.push(circ(0, 0, 8, "#8fb564", INK), circ(0, 0, 5.4, "#8a8378", NEW), circ(0, 0, 4.4, "#5fa8d3"), circ(0, 0, 2, "#6f6a62", INK), circ(0, 0, 0.9, "#57b7ff"));
// Stalls
for (const [x, z, r, c] of [[-12.6, 18, 35, "#d8b04a"], [5.5, 20.4, -15, "#c2504a"], [12.5, 18, -38, "#5a8fb0"]]) o.push(rect(x, z, 4.6, 3, r, c, NEW));
// Gate arch on the forest path, post on the goblin road
o.push(rect(0, 66, 8, 1.6, 0, "#8a6238", NEW), rect(-56, 63, 5, 5, 45, "#8a6238", NEW), rect(-61, 61, 10, 1.2, 45, "#5b3d22", INK));

const trees = [];
for (let i = 0; i < 5000; i++) {
	const x = X0 + rnd() * WM, z = Z0 + rnd() * HM, r = 3 + rnd() * 2;
	if (Math.hypot(x, z) < 46 && rnd() < 0.8) continue;
	if (ROADS.some(p => near(p, x, z) < r + 5.5) || [...PATHS, LANE].some(p => near(p, x, z) < r + 2.8) || VIEW(x, z)) continue;
	if ([...KEEP, ...EXTRA, ...HOMES.map(h => [h[0], h[1], 6])].some(k => Math.hypot(x - k[0], z - k[1]) < k[2] + r) || trees.some(t => Math.hypot(t[0] - x, t[1] - z) < (t[2] + r) * 0.85)) continue;
	trees.push([x, z, r]);
}
for (const [x, z, r] of trees) o.push(circ(x + .6, z + .8, r, "#1d2a14", 'opacity="0.35"'), circ(x, z, r, ["#4a7336", "#54803c", "#3f6831"][Math.floor(rnd() * 3)]), circ(x - r * .25, z - r * .28, r * .5, "#fff", 'opacity="0.1"'));
o.push("</g>", `<rect x="${M}" y="${M}" width="${WM * S}" height="${HM * S}" rx="40" fill="none" stroke="#2b2116" stroke-width="5"/>`);

o.push(label(0, -36.5, "MagicBurger"), label(-31, 8.8, "MysticalEast"), label(35, 4.5, "Tavern"), label(30, -52.5, "Job Center"), label(-29, -58, "Globby's"), label(-60, -13.5, "Last Stop"), label(-9, 33, "Park"), label(-10, 56.5, "Rosie"), label(112, -51, "Horse breeder"), label(0, 118, "Starting hill"), label(-58, -75, "to the City", 19), label(-60, 78, "to the goblins", 19));
for (const [x, z, t] of [[-27, -8.8, "Vex"], [-24, 21.5, "sisters"], [32, -7.6, "Daisy"], [30, 31, "Merchant"], [11, 36, "Your home"], [57, 22, "Granny"], [63, 39.5, "Gerald"], [56, 57, "Farmer"], [26, 73, "closed curtains"]]) o.push(label(x, z, t, 18));
for (const [x, z] of [[33, 53], [35.5, 50], [31, 50]]) o.push(circ(x, z, 0.8, "#fff", 'stroke="#2b2116" stroke-width="2"'), circ(x + .7, z - .3, 0.35, "#e0a020"));
o.push(rect(16.5, 15.2, 0.9, 4, -42, "#5b3d22", NEW));
for (const [x, z, n] of [[0, -11, 1], [-35, -18, 2], [-35, 18, 2], [36.5, -17, 2], [20.5, 31.5, 2], [46, 31, 3], [0, 23, 4], [23.5, 43.5, 5], [7.5, 66, 6], [68, -52, 7], [-49, 66, 8], [2.6, 29, 9], [20.5, 13, 10], [33, 46.5, 11]]) o.push(tag(x, z, n));

const px = M + WM * S + 40;
o.push(`<text x="${px}" y="110" font-size="50" font-weight="800">Smalltowne</text><text x="${px}" y="146" font-size="23">Ideas on top of what's there now.</text><text x="${px}" y="176" font-size="23" fill="#e0218a" font-weight="700">Pink is new.</text>`);
let py = 235;
for (const [n, t, ...ls] of [
	[1, "One tall centrepiece", "Statue and fountain in one, about", "12 m high. You see it from the hill."],
	[2, "Close the square", "5 small houses in the empty gaps."],
	[3, "Back Lane", "A crooked lane with 4 homes. It makes", "a loop: square, lane, path, park."],
	[4, "Market stalls", "3 stalls, so the square has a use."],
	[5, "Vegetable gardens", "The Farmer works here by day."],
	[6, "Town gate and a clear view", "Trees cut back, so you see the town", "from the starting hill."],
	[7, "A field with a scarecrow", "It stands somewhere else every day."],
	[8, "Goblin warning post", "Hints at the Goblin Forest early."],
	[9, "Your home, later", "Only the house for now, door shut."],
	[10, "Notice board", "Small side quests from the neighbours."],
	[11, "Chickens", "Don't hit the chickens."]]) {
	o.push(`<g transform="translate(${px + 20} ${py - 8})"><circle r="21" fill="#e0218a"/><text y="8" font-size="24" font-weight="800" fill="#fff" text-anchor="middle">${n}</text></g><text x="${px + 58}" y="${py}" font-size="26" font-weight="700">${t}</text>`);
	ls.forEach((l, i) => o.push(`<text x="${px + 58}" y="${py + 32 + i * 28}" font-size="22">${l}</text>`));
	py += 53 + ls.length * 28;
}
o.push(`<g transform="translate(${px + 20} ${H - 170})"><path d="M0 60V0M-16 20L0 0L16 20" stroke="#2b2116" stroke-width="5" fill="none"/><text y="-12" font-size="30" font-weight="700" text-anchor="middle">N</text></g><path d="M${px} ${H - 70}h${20 * S}m0 -9v18m${-20 * S} -18v18" stroke="#2b2116" stroke-width="4"/><text x="${px + 20 * S + 16}" y="${H - 62}" font-size="22">20 metres</text>`);
fs.writeFileSync(path.join(__dirname, "../docs/smalltowne_ideas.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2b2116"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
console.log(W, H);
