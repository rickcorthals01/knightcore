// Draws docs/city_plan.svg: the new layout of the City (GDD §38), in real metres, north is up, the King at 0,0.
// It fills the streets with houses of the size the game uses, checks that nothing overlaps and prints how
// much open ground is left.   node tools/draw_city_plan.js   (then svg to png with a browser)
const fs = require("fs"), path = require("path");

// --- The plan ---------------------------------------------------------------------------------------------
const WALL = { x: 20, z: 32, a: 290, b: 218, n: 3.5 };
const inWall = (x, z, m = 0) => Math.abs((x - WALL.x) / (WALL.a - m)) ** WALL.n + Math.abs((z - WALL.z) / (WALL.b - m)) ** WALL.n < 1;
const oval = (m, count = 120) => Array.from({ length: count + 1 }, (_, i) => {
	const t = i / count * Math.PI * 2, c = Math.cos(t), s = Math.sin(t);
	return [WALL.x + Math.sign(c) * Math.abs(c) ** (2 / WALL.n) * (WALL.a - m), WALL.z + Math.sign(s) * Math.abs(s) ** (2 / WALL.n) * (WALL.b - m)];
});
// The same line with a point every `step` metres.
const even = (p, step) => p.reduce((o, q) => (Math.hypot(q[0] - o.at(-1)[0], q[1] - o.at(-1)[1]) >= step && o.push(q), o), [p[0]]).concat([p[0]]);
const SQUARE = [-36, -32, 72, 64]; // x, z, width, depth

// [points, width, kind]: main streets (cars both ways), side streets (cars), lanes (on foot, short cuts).
const STREETS = {
	West: [[[-270, 98], [-205, 98], [-150, 72], [-98, 25], [-62, 5], [-36, 0]], 10, "main"],
	South: [[[0, 32], [0, 250]], 10, "main"],
	Avenue: [[[-56, 126], [310, 126]], 10, "main"],
	SouthWest: [[[0, 208], [-60, 208], [-128, 209], [-166, 220], [-196, 236]], 9, "main"],
	NorthWest: [[[-30, -32], [-70, -112]], 9, "main"],
	NorthEast: [[[32, -32], [140, -112]], 9, "main"],
	Top: [[[-70, -112], [140, -112]], 9, "main"],
	Keep: [[[140, -112], [150, -186]], 9, "main"],
	East: [[[140, -112], [176, -62], [200, -52], [300, -52]], 9, "main"],
	Cross: [[[176, -62], [176, 126]], 8, "main"],
	Ring: [even(oval(9, 4000), 4), 6, "side"],
	Workshop: [[[-172, 82], [-172, 13]], 7, "side"],
	Smiths: [[[-36, -20], [-198, -20]], 6, "side"],
	SmithsBend: [[[-146, -20], [-146, 69]], 6, "side"],
	Knights: [[[-56, -84], [-102, -62]], 8, "side"],
	KnightsSouth: [[[-98.5, -44], [-98.5, -20]], 7, "side"],
	HQStreet: [[[-65, -102], [-150, -102]], 8, "main"],
	HQRoad: [[[-150, -102], [-150, -150], [-160, -196]], 8, "main"], // out to the Knights HQ (GDD §31)
	NorthHomes: [[[-150, -102], [-243, -102]], 6, "side"],
	Field: [[[-187, -102], [-187, -86]], 6, "side"],
	ClubLane: [[[8, -117], [8, -112]], 8, "side"],
	Weavers: [[[-158, 76], [-158, 215]], 7, "side"],
	LotWest: [[[-158, 128], [-100, 128]], 6, "side"],
	Tanners: [[[-158, 174], [0, 174]], 6, "side"],
	Quay: [[[0, 68], [113, 68]], 6, "side"],
	QuayEast: [[[113, 68], [113, 126]], 6, "side"],
	TownLane: [[[108, -88], [108, 38]], 6, "side"],
	TownStreet: [[[108, 38], [176, 38]], 6, "side"],
	Wizards: [[[0, 192], [264, 192]], 6, "side"],
	SouthRow: [[[0, 217], [226, 217]], 6, "side"],
	Bakers: [[[214, 126], [214, 217]], 7, "side"],
	Bakers2: [[[146, 159], [284, 159]], 6, "side"],
	ShadyMain: [[[176, 38], [284, 38]], 7, "dirt"],
	ShadyAlley: [[[238, -30], [238, 106]], 4.5, "dirt"],
	ShadyBack: [[[196, 84], [284, 84]], 4, "dirt"],
	ShadyNorth: [[[194, -8], [284, -8]], 4, "dirt"],
	// On foot
	a1: [[[-106, 33], [-106, 94]], 3, "lane"],
	a2: [[[108, 4], [176, 4]], 3, "lane"],
	a3: [[[61, 100], [61, 126]], 3, "lane"],
	a4: [[[-60, 174], [-60, 208]], 3, "lane"],
	a5: [[[66, 192], [66, 217]], 3, "lane"],
	a6: [[[178, 126], [178, 217]], 3, "lane"],
	a7: [[[250, 126], [250, 200]], 3, "lane"],
	a8: [[[-112, -20], [-112, 37]], 3, "lane"],
	a9: [[[-110, 174], [-110, 208]], 3, "lane"],
	a10: [[[-190, 92], [-190, 215]], 3, "lane"],
	a11: [[[-106, 62], [0, 62]], 3, "lane"],
	a12: [[[142, -70], [142, 38]], 3, "lane"],
	a14: [[[-50, -112], [-50, -176]], 3, "lane"],
	a15: [[[-203, 2], [-203, 98]], 3, "lane"],
	a16: [[[113, -112], [113, -176]], 3, "lane"],
	a17: [[[-122, -102], [-122, -173]], 3, "lane"],
	a18: [[[-218, 98], [-218, 196]], 3, "lane"],
};
const WATER = [
	[[[-98, -186], [-98, -140], [-92, -104], [-76, -62], [-66, -30], [-66, 24], [-58, 44], [-40, 52], [50, 52], [104, 53], [124, 60], [129, 84], [129, 130], [131, 165], [144, 205], [158, 250]], 10],
	[[[-96, -128], [-140, -124], [-190, -122], [-218, -86]], 7],
	[[[-218, -86], [-246, -76], [-288, -74]], 7],
];
const PONDS = [[-219, -84, 13], [-226, -32, 13]];
// Open places with a job: [x, z, width, depth, kind, name]
const OPEN = [
	[-247, -97, 45, 95, "park", "The Park"],
	[-256, -4, 50, 50, "park", ""],
	[-215, 44, 9, 49, "park", ""],
	[-201, -86, 28, 50, "sand", ""],
	[-169, -77, 13, 30, "sand", ""],
	[176, -134, 78, 46, "grave", ""],
	[-100, 96, 44, 52, "lot", ""],
	[-30, -155, 62, 38, "lot", ""],
	[-189, 11, 26, 12, "lot", ""],
	[-104, -82, 11, 40, "plaza", ""],
	[47, 73, 13, 34, "plaza", ""],
	[66, 131, 38, 13, "plaza", ""],
	[203, 149, 22, 20, "plaza", ""],
	[135, -3, 14, 14, "plaza", ""],
	[-64, 152, 14, 18, "plaza", ""],
	[-53, -15, 14, 9, "garden", ""],
	[-21, -88, 42, 17, "garden", ""],
	[200, 89, 30, 17, "pit", ""],
	[22, 155, 44, 19, "garden", ""],
	[-83, -158, 17, 40, "garden", ""],
];
// Important buildings: [number, name, x, z, width, depth, turn (0 = door south, 90 east, 180 north, -90 west), colour]
const B = [
	[1, "Market Hall and belfry", 0, -46, 34, 18, 0, "#b5533c"],
	[2, "Town Hall", 66, 0, 60, 44, -90, "#8f9bb0"],
	[3, "Inn", -46, 25, 22, 16, 90, "#d9a441"],
	[4, "Knight Hall", -131, -62, 36, 50, 90, "#5d6f96"],
	[6, "Workshop", -176, 1, 28, 16, 0, "#7d8794"],
	[7, "Arms Shop", -78, 81, 40, 16, 0, "#5f6470"],
	[8, "Clothes Shop", -38, 106, 26, 20, -90, "#cfa1c0"],
	[9, "MagicBurger", -121, 110, 14, 10, 90, "#e0342a"],
	[10, "MysticalEast", -113, 141, 10, 8, 90, "#7d3fd0"],
	[11, "Armour Shop", -80, 162, 26, 12, 180, "#5f6470"],
	[12, "Hospital", 26, 92, 28, 36, -90, "#f2f2f5"],
	[13, "Camelot Cuts", 70, 84, 18, 14, -90, "#cfa1c0"],
	[14, "Job Center", 80, 112, 22, 14, 0, "#9aa7b5"],
	[15, "Potion Seller", 30, 144, 20, 16, 180, "#58a872"],
	[16, "Wizard Guild", 85, 159, 30, 30, 180, "#4a3fa0"],
	[17, "Nightclub", 70, -139, 28, 40, -90, "#3a2a4a"],
	[18, "Greedy Goblin", 128, -80, 22, 16, -143.5, "#6fa04a"],
	[10, "MysticalEast", 204, -76, 10, 8, 0, "#7d3fd0"],
	[20, "Crypt", 215, -126, 8, 8, 0, "#6b6b75"],
	[21, "Jobs (illegal)", 214, 26, 18, 12, 0, "#7a7266"],
	[22, "Strange Potions", 250, 27, 14, 10, 0, "#5b4668"],
	[23, "Shady Inn", 206, 52, 22, 16, 180, "#8a6a48"],
	[10, "MysticalEast", 228, 49, 10, 8, 180, "#7d3fd0"],
	[24, "Gentleman's Club", 264, 57, 30, 24, 180, "#6b1f3f"],
	[25, "The squat", 272, 27, 14, 10, 0, "#7a7266"],
];
const GAS = [[-232, 74, 1], [252, -71, 1]]; // forecourts 30 x 26 with the shop behind (north)
const SHADY = [188, -36, 102, 148];
// The nice houses' ground: only villas here, in their gardens.
const nice = (x, z) => z > -107 && z < -32 && x > -30 - (-32 - z) / 2 + 4 && x < 32 + (-32 - z) * 1.35 - 4;
const VILLAS = [[-35, -98, 180], [-8, -98, 180], [19, -98, 180], [46, -98, 180], [73, -98, 180], [-25.5, -67, -63.4], [39, -58, 36.5], [61, -74, 36.5]].map(([x, z, r]) => [x, z, 15, 12, r]);

// No houses round the Nightclub: that ground is the club's own.
const CLUB = [-48, -181, 160, 64];
const DANCE = [33, -175, 16, 12]; // the open-air dance floor
// Market stalls: [x, z, turn]. Cars circle the King at 26 m.
const STALLS = [[-15, -29, 0], [15, -29, 0], [32, -19.5, -90], [32, -12, -90], [32, 12, -90], [32, 19.5, -90], [32, 27, -90], [17, 29, 180], [24.5, 29, 180], [-17, 29, 180], [-24.5, 29, 180],
	[-17, -14, 50], [17, -14, -50], [-17, 14, 130], [17, 14, -130], [-13, 0, 90], [13, 0, -90]];
const PALMS = [[-38, -170], [-38, -150], [-38, -130], [38, -125], [38, -152], [56, -164], [72, -164], [88, -164], [102, -172], [102, -155], [102, -138], [102, -121], [26, -170], [8, -170], [-10, -170]];
const WELLS = [[220, 164], [53.5, 90], [-95, -53], [146, 8], [-57, 161], [72, 138]];
// Parking spaces 5 m deep: [x, z, width, depth, side by side along x?]
const bays = [[-27, -154.5, 57, 5, 1], [-27, -122.5, 24, 5, 1], [6, -122.5, 24, 5, 1], [-27, -141, 51, 5, 1], [-97, 96.5, 39, 5, 1], [-97, 142.5, 39, 5, 1], [-84, 113, 12, 5, 1], [-84, 134, 12, 5, 1],
	[-188, 11.3, 12, 5, 1], [-168.3, 11.3, 5, 5, 1], [195, -67, 18, 5, 1], [-104.5, 132, 5, 18, 0]];

// --- Geometry ---------------------------------------------------------------------------------------------
let seed = 11;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
function smooth(p) {
	if (p.length < 3 || p.length > 60) return p;
	const q = i => p[Math.max(0, Math.min(p.length - 1, i))], out = [p[0]];
	for (let k = 0; k < p.length - 1; k++) {
		const [a, b, c, d] = [q(k - 1), q(k), q(k + 1), q(k + 2)];
		for (let j = 1; j <= 8; j++) { const t = j / 8; out.push([0, 1].map(i => 0.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t * t + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ** 3))); }
	}
	return out;
}
function near(p, x, z) {
	let best = 1e9;
	for (let i = 1; i < p.length; i++) {
		const [ax, az] = p[i - 1], dx = p[i][0] - ax, dz = p[i][1] - az;
		const t = Math.max(0, Math.min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz || 1)));
		best = Math.min(best, Math.hypot(x - ax - dx * t, z - az - dz * t));
	}
	return best;
}
const inRect = (r, x, z, m = 0) => x > r[0] - m && x < r[0] + r[2] + m && z > r[1] - m && z < r[1] + r[3] + m;
// A turned box {x, z, w, d, r (degrees, like the game's rot_y)}: how far a point is outside it.
function outside(b, x, z) {
	const c = Math.cos(b.r * Math.PI / 180), s = Math.sin(b.r * Math.PI / 180), dx = x - b.x, dz = z - b.z;
	return Math.hypot(Math.max(0, Math.abs(dx * c - dz * s) - b.w / 2), Math.max(0, Math.abs(dx * s + dz * c) - b.d / 2));
}
const ahead = b => [Math.sin(b.r * Math.PI / 180), Math.cos(b.r * Math.PI / 180)];
function dots(b, m = 0) { // points all over a box
	const c = Math.cos(b.r * Math.PI / 180), s = Math.sin(b.r * Math.PI / 180), out = [], nx = Math.ceil(b.w / 2), nz = Math.ceil(b.d / 2);
	for (let i = 0; i <= nx; i++) for (let j = 0; j <= nz; j++) { const u = (i / nx - 0.5) * (b.w - m), v = (j / nz - 0.5) * (b.d - m); out.push([b.x + u * c + v * s, b.z - u * s + v * c]); }
	return out;
}
const streets = Object.entries(STREETS).map(([name, [p, w, kind]]) => ({ name, p: smooth(p), w, kind }));
const water = WATER.map(([p, w]) => ({ p: smooth(p), w }));
const wet = (x, z, m) => water.some(c => near(c.p, x, z) < c.w / 2 + m) || PONDS.some(c => Math.hypot(x - c[0], z - c[1]) < c[2] + m);
const big = B.map(b => ({ no: b[0], name: b[1], x: b[2], z: b[3], w: b[4], d: b[5], r: b[6], col: b[7] }));
for (const [x, z] of GAS) big.push({ no: 5, name: "Gas station", x, z: z - 16, w: 10, d: 7, r: 0, col: "#d8483a" });
for (const v of VILLAS) big.push({ no: 0, name: "villa", x: v[0], z: v[1], w: v[2], d: v[3], r: v[4], col: "#c98a5a" });
const keep = []; // ground in front of important buildings, and other things houses stay off
for (const b of big) if (b.no) { const a = ahead(b), n = b.no == 9 ? 0 : 5; keep.push({ x: b.x + a[0] * (b.d / 2 + n / 2), z: b.z + a[1] * (b.d / 2 + n / 2), w: b.w, d: n, r: b.r }); }
keep.push({ x: -116, z: 110, w: 27, d: 32, r: 90, paved: 1 }); // MagicBurger with its lane and terrace
keep.push({ x: -103.5, z: 141, w: 18, d: 9, r: 90, paved: 1 }, { x: 204, z: -62, w: 18, d: 12, r: 0, paved: 1 }); // night shop parking
for (const [x, z] of GAS) keep.push({ x, z, w: 30, d: 26, r: 0, paved: 1 });
keep.push({ x: -176, z: -12, w: 4, d: 4, r: 0 }, { x: 0, z: -61, w: 14, d: 16, r: 0 }, { x: 41, z: 0, w: 48, d: 6, r: 90 }, { x: 95, z: 178, w: 12, d: 12, r: 0 });

// What's wrong with the plan itself?
const wrong = [];
for (const b of big) for (const [x, z] of dots(b, 0.5)) {
	const bad = [];
	if (!inWall(x, z, 8)) bad.push("wall");
	if (wet(x, z, 1)) bad.push("water");
	for (const s of streets) if (near(s.p, x, z) < s.w / 2) bad.push(s.name);
	for (const o of big) if (o !== b && outside(o, x, z) == 0) bad.push(o.name);
	if (inRect(SQUARE, x, z)) bad.push("square");
	for (const t of bad) wrong.push(`${b.name}: ${t}`);
}
for (const t of new Set(wrong)) console.log("PROBLEM", t);

// Do two turned boxes overlap (or come closer than `gap`)? Exact, corner to corner.
const corners = b => { const c = Math.cos(b.r * Math.PI / 180), s = Math.sin(b.r * Math.PI / 180); return [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([i, j]) => [b.x + i * b.w / 2 * c + j * b.d / 2 * s, b.z - i * b.w / 2 * s + j * b.d / 2 * c]); };
function touch(a, b, gap = 0) {
	if (Math.hypot(a.x - b.x, a.z - b.z) > (Math.hypot(a.w, a.d) + Math.hypot(b.w, b.d)) / 2 + gap) return false;
	const p = corners(a), q = corners(b);
	for (const t of [a, b]) for (const k of [0, 90]) {
		const u = [Math.cos((t.r + k) * Math.PI / 180), -Math.sin((t.r + k) * Math.PI / 180)], on = c => c.map(v => v[0] * u[0] + v[1] * u[1]), m = on(p), n = on(q);
		if (Math.min(...m) >= Math.max(...n) + gap || Math.min(...n) >= Math.max(...m) + gap) return false;
	}
	return true;
}
const open = OPEN.map(o => ({ x: o[0] + o[2] / 2, z: o[1] + o[3] / 2, w: o[2], d: o[3], r: 0 }));
const square = { x: 0, z: 0, w: 72, d: 64, r: 0 };
const sides = [[188, 38, 1.6, 148], [290, 38, 1.6, 148], [239, -36, 102, 1.6], [239, 112, 102, 1.6]].map(([x, z, w, d]) => ({ x, z, w, d, r: 0 }));
const houses = [];
// Is there room for this house? Houses of its own row may touch it; everything else keeps its distance.
function free(b, mine) {
	if (big.some(o => touch(b, o, o.no ? 1.5 : 5)) || keep.some(o => o.d && touch(b, o, 0.5)) || open.some(o => touch(b, o, 1)) || touch(b, square, 2.5) || sides.some(o => touch(b, o, 1))) return false;
	if (houses.some(h => touch(b, h, 1.5)) || mine.some(h => touch(b, h, -0.02)) || nice(b.x, b.z) || inRect(CLUB, b.x, b.z)) return false;
	for (const [x, z] of dots(b)) if (!inWall(x, z, 5) || wet(x, z, 2.4) || streets.some(s => near(s.p, x, z) < s.w / 2 + 1.2)) return false;
	return true;
}
// A terrace along one side of a street: every front on one line, wall to wall, at least `least` houses.
function row(p, w, side, deep, width, least) {
	const line = [];
	for (let i = 1; i < p.length; i++) {
		const [a, b] = [p[i - 1], p[i]], len = Math.hypot(b[0] - a[0], b[1] - a[1]), n = [-(b[1] - a[1]) / len * side, (b[0] - a[0]) / len * side];
		for (let t = 0; t < len; t += 0.25) line.push([a[0] + (b[0] - a[0]) * t / len + n[0] * (w / 2 + 1.5), a[1] + (b[1] - a[1]) * t / len + n[1] * (w / 2 + 1.5)]);
	}
	let run = [];
	const done = () => { if (run.length >= least) houses.push(...run); run = []; };
	for (let i = 0; i < line.length;) {
		const wide = width();
		let j = i; while (j < line.length && Math.hypot(line[j][0] - line[i][0], line[j][1] - line[i][1]) < wide) j++;
		if (j >= line.length) break;
		const [a, b] = [line[i], line[j]], len = Math.hypot(b[0] - a[0], b[1] - a[1]), d = [(b[0] - a[0]) / len, (b[1] - a[1]) / len], n = [-d[1] * side, d[0] * side];
		const h = { x: (a[0] + b[0]) / 2 + n[0] * deep / 2, z: (a[1] + b[1]) / 2 + n[1] * deep / 2, w: len, d: deep, r: Math.atan2(-n[0], -n[1]) * 180 / Math.PI };
		const last = run[run.length - 1], turn = last ? Math.abs(((h.r - last.r + 540) % 360) - 180) : 0;
		if (turn < 14 && free(h, run)) { run.push(h); i = j; } else if (run.length) done(); else i++;
	}
	done();
}
const town = () => 6.8 + rnd() * 2.4, shack = () => 6 + rnd() * 1.8;
for (const [deep, least] of [[11, 3], [9, 3], [8, 3]]) {
	for (const e of [[[36, 32], [-36, 32]], [[-36, 32], [-36, -32]], [[-36, -32], [36, -32]]]) row(e, 4, 1, deep, town, least); // round the market square
	for (const kind of ["main", "side", "lane"]) for (const s of streets) if (s.kind == kind) for (const side of [1, -1]) row(s.p, s.w, side, deep, town, least);
	for (const side of [1, -1]) for (const c of water.slice(0, 2)) { // along the quays
		const before = houses.length;
		row(c.p, c.w + 4, side, deep, town, 4);
		houses.slice(before).forEach(h => h.quay = [c, side]);
	}
}
for (const deep of [8, 6.5]) for (const s of streets) if (s.kind == "dirt") for (const side of [1, -1]) row(s.p, s.w, side, deep, shack, 2);
// A quay with houses on it is a walkway, joined to the streets at both ends.
for (const c of water.slice(0, 2)) for (const side of [1, -1]) {
	const p = [];
	for (let i = 1; i < c.p.length; i++) {
		const [a, b] = [c.p[i - 1], c.p[i]], len = Math.hypot(b[0] - a[0], b[1] - a[1]), m = c.w / 2 + 1.5;
		for (let t = 0; t < len; t += 1) p.push([a[0] + (b[0] - a[0]) * t / len - (b[1] - a[1]) / len * side * m, a[1] + (b[1] - a[1]) * t / len + (b[0] - a[0]) / len * side * m]);
	}
	const mine = houses.filter(h => h.quay && h.quay[0] == c && h.quay[1] == side), cars = streets.filter(s => !s.quay);
	let run = [];
	const done = () => { if (run.length > 8 && mine.some(h => near(run, h.x, h.z) < h.d / 2 + 2.5)) streets.push({ name: "Quay" + streets.length, p: run, w: 3, kind: "lane", quay: true }), console.log("walkway", run[0].map(Math.round), run.at(-1).map(Math.round)); run = []; };
	for (const q of p) if (!inWall(...q, 4) || cars.some(s => near(s.p, ...q) < s.w / 2 - 1)) { if (run.length) run.push(q); done(); } else run.push(q);
	done();
}
for (const q of streets.filter(s => s.quay)) for (let i = houses.length; i--;) if (dots(houses[i]).some(([x, z]) => near(q.p, x, z) < q.w / 2 + 0.2)) houses.splice(i, 1);
// The last word: nothing overlaps, and every house has a street at its door.
for (const h of houses) { const a = h.r * Math.PI / 180, d = h.d / 2 + 1.8; if (!streets.some(s => near(s.p, h.x + Math.sin(a) * d, h.z + Math.cos(a) * d) < s.w / 2 + 1) && outside(square, h.x + Math.sin(a) * d, h.z + Math.cos(a) * d) > 3) console.log("NO STREET", h.x.toFixed(), h.z.toFixed()); }
let bad = 0;
houses.forEach((h, i) => {
	for (const o of houses.slice(i + 1).concat(big)) if (touch(h, o, -0.03)) { bad++; console.log("OVERLAP", h.x.toFixed(), h.z.toFixed(), o.name || "house"); }
	for (const [x, z] of dots(h)) if (wet(x, z, 0) || streets.some(s => near(s.p, x, z) < s.w / 2)) { bad++; console.log("ON A STREET OR IN THE WATER", x, z); break; }
});
console.log(bad, "overlaps,", houses.length, "houses");

// --- How much is open? --------------------------------------------------------------------------------------
const count = {}, all = houses.concat(big); let total = 0;
const wild = [];
for (let z = WALL.z - 220; z < WALL.z + 220; z += 3) for (let x = WALL.x - 292; x < WALL.x + 292; x += 3) {
	if (!inWall(x, z)) continue;
	total++;
	let k = "open ground", m = 1e9;
	for (const b of all) m = Math.min(m, outside(b, x, z));
	if (m == 0) k = "buildings";
	else if (wet(x, z, 2)) k = "water";
	else if (streets.some(s => near(s.p, x, z) < s.w / 2 + 1.5) || inRect(SQUARE, x, z)) k = "streets and squares";
	else if (OPEN.some(o => inRect(o, x, z)) || keep.some(o => outside(o, x, z) == 0)) k = "places with a use";
	else if (m > 12) { k = "empty (over 12 m from anything)"; wild.push([x, z]); }
	count[k] = (count[k] || 0) + 1;
}
for (const k in count) console.log(k, (count[k] / total * 100).toFixed(1) + "%");
console.log("inside the wall", total * 9, "m2; houses", houses.length, "important", big.filter(b => b.no).length);

// --- Drawing ------------------------------------------------------------------------------------------------
const S = 4, MX = 50, MY = 60, X0 = -345, Z0 = -205, WM = 745, HM = 476, PANEL = 560;
const W = MX * 2 + WM * S + PANEL, H = MY * 2 + HM * S;
const X = x => (MX + (x - X0) * S).toFixed(1), Y = z => (MY + (z - Z0) * S).toFixed(1);
const o = [], put = (...s) => o.push(...s);
const INK = 'stroke="#2b2116" stroke-width="2"', HALO = 'paint-order="stroke" stroke="#f6eed8" stroke-width="8" stroke-linejoin="round"';
const path2 = p => "M" + p.map(([x, z]) => `${X(x)} ${Y(z)}`).join("L");
const line = (p, w, col, extra = "") => put(`<path d="${path2(p)}" fill="none" stroke="${col}" stroke-width="${w * S}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`);
const rect = (r, col, extra = "") => put(`<rect x="${X(r[0])}" y="${Y(r[1])}" width="${r[2] * S}" height="${r[3] * S}" fill="${col}" ${extra}/>`);
const circ = (x, z, r, col, extra = "") => put(`<circle cx="${X(x)}" cy="${Y(z)}" r="${r * S}" fill="${col}" ${extra}/>`);
const tree = (x, z, r) => { circ(x + 0.6, z + 0.8, r, "#1c2a18", 'opacity="0.3"'); circ(x, z, r, ["#4d8a45", "#3f7a3c", "#5c9a50"][Math.floor(rnd() * 3)]); circ(x - r * 0.25, z - r * 0.3, r * 0.45, "#fff", 'opacity="0.12"'); };
const box = (b, col, ridge, extra = INK) => {
	const w = b.w * S, d = b.d * S;
	put(`<g transform="translate(${X(b.x)} ${Y(b.z)}) rotate(${-b.r})"><rect x="${-w / 2 + 4}" y="${-d / 2 + 5}" width="${w}" height="${d}" fill="#1c2a18" opacity="0.28"/><rect x="${-w / 2}" y="${-d / 2}" width="${w}" height="${d}" fill="${col}" ${extra}/>` +
		(ridge ? `<path d="M0 ${-d / 2}V${d / 2}" stroke="#2b2116" opacity="0.45" stroke-width="2"/><rect x="0" y="${-d / 2}" width="${w / 2}" height="${d}" fill="#000" opacity="0.1"/>` : `<path d="M${-5} ${d / 2}h10" stroke="#ffe08a" stroke-width="7"/>`) + `</g>`);
};
const text = (x, z, t, size = 26, col = "#2b2116", extra = "") => put(`<text x="${X(x)}" y="${Y(z)}" font-size="${size}" font-weight="700" fill="${col}" text-anchor="middle" ${HALO} ${extra}>${t}</text>`);

put(`<rect width="${W}" height="${H}" fill="#e9dcb8"/>`);
line(oval(-10), 12, "#4f9fc4"); // the moat
put(`<path d="${path2(oval(0))}Z" fill="#a9b98a"/>`);
const CLASSY = { park: "#7fae62", garden: "#8dba6c", grave: "#8b9a7c", lot: "#a8a49b", plaza: "#d8cfb8", sand: "#d8bd86", pit: "#a08563" };
rect(SHADY, "#b39b78");
const paved = OPEN.filter(r => ["lot", "plaza", "sand"].includes(r[4]));
const green = r => r[4] == "park";
for (const r of OPEN) if (!paved.includes(r)) rect(r, CLASSY[r[4]], `rx="10" ${INK}`);
for (const r of OPEN.filter(green)) rect(r, CLASSY.park, 'rx="10"');
for (const c of water) { line(c.p, c.w + 5, "#cfc6ae"); }
for (const p of PONDS) circ(p[0], p[1], p[2] + 1.5, "#cfc6ae");
for (const c of water) line(c.p, c.w, "#4f9fc4");
for (const p of PONDS) circ(p[0], p[1], p[2], "#4f9fc4");
const order = ["lane", "dirt", "side", "main"], COL = { main: "#f1e2b6", side: "#e6d6ac", dirt: "#8f744f", lane: "#e6d6ac" };
for (const k of order) for (const s of streets) if (s.kind == k) line(s.p, s.w + 1, "#6e5c3c");
// Edges first, then everything you can walk on: so every street is open where it meets a street, a square or a yard.
const EDGE = 'stroke="#6e5c3c" stroke-width="4"';
for (const r of paved) rect(r, CLASSY[r[4]], `rx="6" ${EDGE}`);
rect(SQUARE, "#f1e2b6", EDGE);
for (const k of order) for (const s of streets) if (s.kind == k) line(s.p, s.w - (k == "lane" ? 0.6 : 0), COL[k]);
for (const s of streets) if (s.kind == "main") line(s.p, 0.35, "#b79c62", 'stroke-dasharray="14 16"');
for (const r of paved) rect(r, CLASSY[r[4]], 'rx="6"');
rect(SQUARE, "#f1e2b6"); // the market square
for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283; circ(Math.cos(a) * 20, Math.sin(a) * 20, 0.5, "#b79c62"); }
circ(0, 0, 7, "#c9c9cf", INK); circ(0, 0, 3, "#8f95a5", INK);
STALLS.forEach(([x, z, r], i) => box({ x, z, w: 4.6, d: 2.6, r }, ["#d9534f", "#4f8fd9", "#e0b03c", "#5aa85a", "#e8e2d0", "#b86bd0"][i % 6], false, 'stroke="#2b2116" stroke-width="2"'));
for (const b of keep.filter(k => k.paved)) box({ ...b }, "#a8a49b", false, 'stroke="#6e5c3c" stroke-width="2"');
// Parking: a space every 3 m along both long edges, some with a car in it
const CARCOL = ["#b94a3c", "#3f5f9a", "#d9d4c6", "#3b3b42", "#8a7a3a"];
for (const [x, z, w, d, along] of bays) for (let i = 0; i <= Math.floor((along ? w : d) / 3); i++) {
	rect(along ? [x + i * 3 - 0.12, z, 0.24, d] : [x, z + i * 3 - 0.12, w, 0.24], "#f4f1e6");
	if (i < Math.floor((along ? w : d) / 3) && rnd() < 0.35) rect(along ? [x + i * 3 + 0.55, z + 0.6, 1.9, 3.9] : [x + 0.6, z + i * 3 + 0.55, 3.9, 1.9], CARCOL[Math.floor(rnd() * 5)], 'rx="3"');
}
// Round the Nightclub: carpet, searchlights, dance floor, palms
rect([32, -141, 18, 4], "#c22f4f"); for (const z of [-146, -132]) circ(47, z, 1.6, "#ff5ad0", INK);
for (let i = 0; i < 8; i++) for (let j = 0; j < 6; j++) rect([DANCE[0] + i * 2, DANCE[1] + j * 2, 2, 2], ["#ff5ad0", "#7d5cff", "#3fd0ff", "#2b2140"][(i * 3 + j * 5) % 4]);
for (const [x, z] of PALMS) { circ(x, z, 2, "#3f8a5c", INK); circ(x, z, 0.7, "#ff8ae0"); }
// Graves, park trees, gardens
for (let i = 0; i < 12; i++) for (let j = 0; j < 4; j++) if (!(i > 4 && i < 8 && j == 0)) rect([181.5 + i * 6, -129 + j * 10, 1.4, 2.6], "#d8d8d2", 'rx="3"');
const roofs = ["#b5533c", "#a9613f", "#c27a4a", "#8e4a3a", "#6f7f93", "#b98a4e"], shabby = ["#7a6a55", "#6b5d4c", "#847257"];
for (const h of houses) box(h, inRect(SHADY, h.x, h.z) ? shabby[Math.floor(rnd() * 3)] : roofs[Math.floor(rnd() * 6)], true, 'stroke="#2b2116" stroke-width="1.5"');
for (let i = 0; i < 2600; i++) {
	const x = X0 + rnd() * WM, z = Z0 + rnd() * HM, park = OPEN.find(r => inRect(r, x, z, -2)), r = 1.6 + rnd() * 1.6;
	if (!inWall(x, z, 8) || inRect(SHADY, x, z, 2) || wet(x, z, 3) || streets.some(s => near(s.p, x, z) < s.w / 2 + r) || inRect(SQUARE, x, z, 2)) continue;
	if (park && !["park", "garden"].includes(park[4])) continue;
	if (!park && rnd() < 0.5 || all.some(b => outside(b, x, z) < r) || keep.some(b => outside(b, x, z) < r)) continue;
	if (nice(x, z) && rnd() < 0.3) continue;
	if (park && park[4] == "park" && Math.abs(x + 218 - Math.sin(z / 14) * 6) < 3) continue;
	tree(x, z, r);
}
line(Array.from({ length: 42 }, (_, i) => [-218 + Math.sin((-68 + i * 2.8) / 14) * 6, -68 + i * 2.8]), 2, "#e6d6ac");
line([[-212.5, 34], [-203, 34]], 2, "#e6d6ac"); line([[-215.5, 0], [-203, 2]], 2, "#e6d6ac");
for (const b of big) box(b, b.col, false, 'stroke="#2b2116" stroke-width="3"');
// MagicBurger's drive-through lane and terrace
rect([-104.5, 102, 4.5, 16.5], "#d8cfb8"); for (const z of [104, 109, 114]) circ(-108, z, 1.5, "#e0342a", INK);
put(`<path d="${path2([[-100, 99.5], [-131, 99.5], [-131, 120.5], [-100, 120.5]])}" fill="none" stroke="#e9e2cf" stroke-width="3" stroke-dasharray="12 9"/>`);
rect([-6.5, -63.5, 13, 13], "#d98a4a", INK); circ(0, -57, 3, "#f6d27a"); // the belfry
circ(95, 178, 5.5, "#6f62d0", INK); circ(95, 178, 2, "#ffe08a"); // the wizards' tower
for (const z of [-80, -44]) circ(-106, z, 3.4, "#41507a", INK);
for (const [x, z] of WELLS) { circ(x, z, 2, "#cfc6ae", INK); circ(x, z, 1.2, "#4f9fc4"); }
circ(215, 97.5, 1.8, "#ff8c2a", INK);
// The shady wall with one gate, the City wall with its towers and gates
put(`<path d="${path2([[188, 33], [188, -36], [290, -36], [290, 112], [188, 112], [188, 43]])}" fill="none" stroke="#4a443c" stroke-width="10"/>`);
put(`<path d="${path2(oval(0))}Z" fill="none" stroke="#4a443c" stroke-width="16"/><path d="${path2(oval(0))}Z" fill="none" stroke="#b9b4a8" stroke-width="9"/>`);
oval(0).forEach((p, i) => { if (i % 8 == 4) circ(p[0], p[1], 3.6, "#8f95a5", INK); });
const gates = [[-270, 98, 0, "West gate"], [0, 250, 90, "South gate"], [-196, 236, 52, "South-west gate"], [310, 126, 0, "East gate"], [308, -52, 0, "North-east gate"], [150, -186, 90, "Keep gate"], [-155.5, -175.5, 77, "Knights gate"]];
for (const [x, z, a] of gates) put(`<g transform="translate(${X(x)} ${Y(z)}) rotate(${a})"><rect x="-34" y="-20" width="68" height="40" fill="#f1e2b6" ${INK}/><rect x="-18" y="-38" width="36" height="20" fill="#8f95a5" ${INK}/><rect x="-18" y="18" width="36" height="20" fill="#8f95a5" ${INK}/></g>`);
// Names
const place = (x, z, a, b) => { text(x, z, a, 38, "#5a1f14"); if (b) text(x, z + 7.5, b, 21, "#5a1f14"); };
place(-225, -56, "The Park"); place(2, -76, "Nice houses"); place(214, 152, "Bakers' houses"); place(-140, 44, "Workshop lane"); place(60, 206, "South houses"); place(-84, 194, "Weavers' houses");
place(246, 6, "Shady district"); place(141, -22, "Town lane");
const num = (b, dx = 0, dz = 0) => put(`<g transform="translate(${X(b.x + dx)} ${Y(b.z + dz)})"><circle r="23" fill="#fff6dd" stroke="#2b2116" stroke-width="3"/><text y="9" font-size="25" font-weight="700" text-anchor="middle" fill="#2b2116">${b.no}</text></g>`);
for (const b of big) if (b.no) num(b, b.no == 5 ? 0 : 0, Math.min(b.w, b.d) < 11 ? -9 : 0);
num({ no: 19, x: 238, z: -108 }); num({ no: 26, x: -185, z: -60 });
const way = (x, z, t, anchor) => put(`<text x="${X(x)}" y="${Y(z)}" font-size="26" font-weight="700" fill="#7a2f1d" text-anchor="${anchor}" ${HALO}>${t}</text>`);
way(-343, 116, "&#8592; Mountain Drive", "start"); way(-172, -194, "&#8598; Knights HQ", "end"); way(158, -190, "King's Keep &#8593;", "start"); way(12, 262, "South (shut) &#8595;", "start"); way(330, 128, "East (shut)", "start"); way(328, -50, "North-east (shut)", "start"); way(-218, 250, "South-west (shut)", "end");
text(0, 14, "The King", 24);

// The panel
const px = MX + WM * S + 60; let py = 120;
const say = (t, size = 25, bold = 400, dx = 0, gap = 1.36) => { put(`<text x="${px + dx}" y="${py}" font-size="${size}" font-weight="${bold}" fill="#2b2116">${t}</text>`); py += size * gap; };
say("The City", 58, 700); say("New plan, " + "580 x 436 m (was 720 x 536)", 25);
py += 20; say("Important buildings", 31, 700);
const names = { 5: "Gas station (2)", 10: "MysticalEast (3)", 19: "Graveyard", 26: "Sparring field" };
const list = {}; for (const b of big) if (b.no) list[b.no] = names[b.no] || b.name; list[19] = names[19]; list[26] = names[26];
for (const k of Object.keys(list).sort((a, b) => a - b)) { put(`<text x="${px + 34}" y="${py}" font-size="25" font-weight="700" text-anchor="end" fill="#5a1f14">${k}</text>`); say(list[k], 25, 400, 50, 1.32); }
py += 22; say("Streets", 31, 700);
for (const [c, w, t] of [["main", 34, "Main street: cars, shops"], ["side", 22, "Side street: cars, houses"], ["lane", 11, "Lane: on foot, a short cut"], ["dirt", 20, "Shady streets: dirt"]]) {
	put(`<path d="M${px} ${py - 9}h70" stroke="#6e5c3c" stroke-width="${w + 4}"/><path d="M${px} ${py - 9}h70" stroke="${COL[c]}" stroke-width="${w}"/>`); say(t, 25, 400, 90, 1.75);
}
py += 10; say("Open places", 31, 700);
for (const [c, t] of [["plaza", "Small square with a well"], ["garden", "Garden"], ["park", "Park"], ["lot", "Parking"], ["pit", "Fire barrel yard"]]) {
	put(`<rect x="${px}" y="${py - 24}" width="60" height="30" rx="6" fill="${CLASSY[c]}" ${INK}/>`); say(t, 25, 400, 90, 1.55);
}
py += 30; put(`<path d="M${px} ${py}h${100 * S}M${px} ${py - 10}v20M${px + 100 * S} ${py - 10}v20" stroke="#2b2116" stroke-width="4"/>`); py += 34; say("100 m: about 22 seconds on foot", 23);
fs.writeFileSync(path.join(__dirname, "..", "docs", "city_plan.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Georgia, serif">${o.join("\n")}</svg>`);
console.log(W, H);
if (process.argv[2]) fs.writeFileSync(process.argv[2], JSON.stringify(wild));

// --- For the game: scripts/levels/city_plan.gd ---------------------------------------------------------------
const n2 = v => String(+v.toFixed(2)), v2 = ([x, z]) => `Vector2(${n2(x)}, ${n2(z)})`;
// Fewer points where it's straight, and never more than 12 m between two.
function thin(p, tol = 0.08) {
	let far = 0, at = 0;
	for (let i = 1; i < p.length - 1; i++) { const d = near([p[0], p.at(-1)], ...p[i]); if (d > far) { far = d; at = i; } }
	if (Math.hypot(p[0][0] - p.at(-1)[0], p[0][1] - p.at(-1)[1]) < 0.1 && p.length > 4) { at = p.length >> 1; far = 1; }
	return far > tol ? thin(p.slice(0, at + 1), tol).slice(0, -1).concat(thin(p.slice(at), tol)) : [p[0], p.at(-1)];
}
const step12 = p => p.slice(1).reduce((o, b) => { const a = o.at(-1), n = Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / 12); for (let j = 1; j <= n; j++) o.push([a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n]); return o; }, [p[0]]);
// The main roads go on outside the wall, to the edge of the land.
const OUT = { West: [-330, 98], South: [0, 314], SouthWest: [-300, 291], Avenue: [376, 126], Keep: [159, -256], East: [376, -52], HQRoad: [-173, -256] };
const gd = ["class_name CityPlan", "## The City's layout (GDD §38). Written by tools/draw_city_plan.js: change the plan there, not here.", "## Metres, the King at 0, 0, x east, y (z) south. Turns in radians, like rotation.y.", ""];
gd.push("## [name, kind, width, centre line]", "const STREETS := [");
for (const k of ["lane", "dirt", "side", "main"]) for (const s of streets) if (s.kind == k) { let p = thin(s.p); if (OUT[s.name]) p = s.name == "West" ? [OUT.West, ...p] : [...p, OUT[s.name]]; gd.push(`\t["${s.name}", "${k}", ${s.w}, [${step12(p).map(v2).join(", ")}]],`); }
gd.push("]", "## [centre line, width]", "const WATER := [", ...water.map(w => `\t[[${step12(thin(w.p)).map(v2).join(", ")}], ${w.w}],`), "]", `const PONDS := [${PONDS.map(p => `[${v2(p)}, ${p[2]}]`).join(", ")}]`);
gd.push("## [kind, ground]", "const OPEN := [", ...OPEN.map(r => `\t["${r[4]}", Rect2(${r.slice(0, 4).join(", ")})],`), "]");
const turn = r => n2(r * Math.PI / 180 * 1000) / 1000;
gd.push("## [middle, size, turn]: wall to wall, fronts on one line", "const HOUSES := [", ...houses.filter(h => !inRect(SHADY, h.x, h.z)).map(h => `\t[${v2([h.x, h.z])}, ${v2([h.w, h.d])}, ${turn(h.r)}],`), "]");
gd.push("const SHACKS := [", ...houses.filter(h => inRect(SHADY, h.x, h.z)).map(h => `\t[${v2([h.x, h.z])}, ${v2([h.w, h.d])}, ${turn(h.r)}],`), "]");
gd.push("const VILLAS := [", ...VILLAS.map(v => `\t[${v2(v)}, ${v2([v[2], v[3]])}, ${turn(v[4])}],`), "]");
gd.push(`const STALLS := [${STALLS.map(t => `[${v2(t)}, ${turn(t[2])}]`).join(", ")}]`, `const WELLS := [${WELLS.map(v2).join(", ")}]`, `const PALMS := [${PALMS.map(v2).join(", ")}]`, `const DANCE_FLOOR := Rect2(${DANCE.join(", ")})`);
gd.push("## Parking spaces, 3 m wide and 5 m deep: [ground, side by side along x?]", `const BAYS := [${bays.map(b => `[Rect2(${b.slice(0, 4).join(", ")}), ${!!b[4]}]`).join(", ")}]`, "");
fs.writeFileSync(path.join(__dirname, "..", "scripts", "levels", "city_plan.gd"), gd.join("\n"));
