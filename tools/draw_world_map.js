// Draws docs/world_map.svg: the built world from its real shapes (tools/world_shapes.json, saved by
// scenes/tests/borders_test.tscn) and the planned zones where Rick drew them (GDD §31). North is up.
//   node tools/draw_world_map.js
const fs = require("fs"), path = require("path");
const w = JSON.parse(fs.readFileSync(path.join(__dirname, "world_shapes.json")));
const big_ = 'font-weight="700"';
const X0 = -2000, Z0 = -7050, S = 0.25, W = 1660, H = 2190;
const X = x => +((x - X0) * S).toFixed(1), Y = z => +((z - Z0) * S).toFixed(1);
const pts = a => a.map(p => X(p[0]) + "," + Y(p[1])).join(" ");
const o = [];
const poly = (a, fill, stroke, extra = "") => o.push(`<polygon points="${pts(a)}" fill="${fill}" stroke="${stroke}" stroke-width="2.5" stroke-linejoin="round" ${extra}/>`);
const text = (x, z, s, size = 20, extra = "") => s.split("|").forEach((l, i) => o.push(`<text x="${X(x)}" y="${Y(z) + i * size * 1.15}" font-size="${size}" text-anchor="middle" ${extra}>${l}</text>`));
// A smooth line through points.
const curve = a => { let d = `M${X(a[0][0])} ${Y(a[0][1])}`; for (let i = 0; i < a.length - 1; i++) { const p = [a[Math.max(0, i - 1)], a[i], a[i + 1], a[Math.min(a.length - 1, i + 2)]];
  const c1 = [p[1][0] + (p[2][0] - p[0][0]) / 6, p[1][1] + (p[2][1] - p[0][1]) / 6], c2 = [p[2][0] - (p[3][0] - p[1][0]) / 6, p[2][1] - (p[3][1] - p[1][1]) / 6];
  d += ` C${X(c1[0])} ${Y(c1[1])} ${X(c2[0])} ${Y(c2[1])} ${X(p[2][0])} ${Y(p[2][1])}`; } return d; };
const road = (a, planned) => o.push(`<path d="${curve(a)}" fill="none" stroke="${planned ? "#a8663c" : "#7a3b1d"}" stroke-width="${planned ? 5 : 6}" stroke-linecap="round" ${planned ? 'stroke-dasharray="3 12"' : ""}/>`);
// A planned zone: a rounded box, or (shape) any outline. Small zones get their name beside them (at).
const DASH = 'fill-opacity=".6" stroke="#6b5a45" stroke-width="2.5" stroke-dasharray="9 7"';
const label = (x, z, name, sub) => { const n = name.split("|").length, m = sub ? sub.split("|").length : 0, top = z - (n * 23 + m * 17) / 2 / S + 17 / S;
  text(x, top, name, 20, 'font-weight="600"'); if (sub) text(x, top + (n * 23 - 2) / S, sub, 15, 'fill="#5c4d3c"'); };
const zone = (x, z, dx, dz, name, fill, sub = "", at = null) => { o.push(`<rect x="${X(x)}" y="${Y(z)}" width="${dx * S}" height="${dz * S}" rx="14" fill="${fill}" ${DASH}/>`); label(...(at || [x + dx / 2, z + dz / 2]), name, sub); };
const shape = (a, at, name, fill, sub = "") => { o.push(`<polygon points="${pts(a)}" fill="${fill}" stroke-linejoin="round" ${DASH}/>`); label(...at, name, sub); };
const U = a => a.map(p => [(p[0] - 453) * 3.6, (p[1] - 1937) * 3.6]);  // a spot on Rick's drawing, in the world
const V = a => a.map(p => [p[0] * 4.38 - 2000, p[1] * 4.38 - 7050]);  // a spot on Rick's later drawings
const loop = (a, fill, extra) => { const n = a.length, c = curve([...a, a[0], a[1], a[2]]).split(" C"); o.push(`<path d="M${c[1].split(" ").slice(4).join(" ")} C${c.slice(2, n + 2).join(" C")} Z" fill="${fill}" ${extra}/>`); };  // a closed smooth line
const mark = (n, x, z, kind = 0) => o.push(`<circle cx="${X(x)}" cy="${Y(z)}" r="14" fill="${["#c9772b", "#2f7d4f", "#8b2f3a"][kind]}" stroke="#fffaf0" stroke-width="3"/><text x="${X(x)}" y="${Y(z) + 5.5}" font-size="15" font-weight="700" fill="#fff" text-anchor="middle">${n}</text>`);
const dot = (p, s, side = 1) => o.push(`<circle cx="${X(p[0])}" cy="${Y(p[1])}" r="5" fill="#3a2c20"/><text x="${X(p[0]) + 11 * side}" y="${Y(p[1]) + 5}" font-size="15" text-anchor="${side > 0 ? "start" : "end"}">${s}</text>`);
const edge = (x, z, s) => text(x, z, s, 15, 'fill="#8a7a66" font-style="italic"');
const end = n => w.city_roads[n].at(-1);

// The ocean, the desert and the planned zones.
o.push(`<path d="M0 0 H${X(-1080)} C${X(-980)} ${Y(-6100)} ${X(-1180)} ${Y(-5000)} ${X(-1080)} ${Y(-4100)} S${X(-1120)} ${Y(-3000)} ${X(-1070)} ${Y(-2300)} S${X(-980)} ${Y(-1300)} ${X(-1080)} ${Y(-600)} S${X(-1480)} ${Y(100)} ${X(-1500)} ${Y(700)} S${X(-1450)} ${Y(1400)} ${X(-1520)} ${Y(1720)} H0 Z" fill="#a9cbd6"/>`);
text(-1600, -3700, "Ocean", 30, 'fill="#33606f" font-style="italic"');
o.push(`<path d="M${W} ${Y(-6080)} C${X(3760)} ${Y(-6060)} ${X(3640)} ${Y(-5560)} ${X(3420)} ${Y(-5350)} S${X(3180)} ${Y(-5000)} ${X(3200)} ${Y(-4480)} S${X(3700)} ${Y(-4000)} ${W} ${Y(-3800)} Z" fill="#ecc983" stroke="#b8925a" stroke-width="2.5"/>`);
text(3860, -4080, "Desert", 26, 'fill="#7a5a26" font-style="italic"');
zone(-1210, -2720, 320, 340, "Beach", "#efdca0");
zone(-1330, -3420, 430, 300, "Mermaid|Waterfalls", "#8fc9c6");
zone(-880, -4880, 460, 460, "Knights HQ", "#c3c8d8");
shape([[180, -5340], [915, -5340], [938, -5268], [778, -4822], [180, -4822]], [560, -5085], "King's Keep", "#d9c48e");  // where the castle stands that you see from the City
const A = w.city.reduce((a, p) => p[1] < a[1] ? p : a), B = w.city.reduce((a, p) => p[0] > a[0] ? p : a);  // the City's north side
const n_ = Math.hypot(B[0] - A[0], B[1] - A[1]), off = (t, h) => [A[0] + (B[0] - A[0]) * t + (B[1] - A[1]) / n_ * h, A[1] + (B[1] - A[1]) * t - (B[0] - A[0]) / n_ * h];
const mid = (...a) => [a.reduce((s, p) => s + p[0], 0) / a.length, a.reduce((s, p) => s + p[1], 0) / a.length];
shape([off(0, 0), off(0.02, 440), off(0.56, 440), off(0.56, 0)], mid(off(0, 0), off(0, 440), off(0.56, 440), off(0.56, 0)), "City|Outskirts", "#d8cfa0");
shape([off(0.56, 0), off(0.56, 440), off(1.14, 390), off(1, 0)], mid(off(0.56, 0), off(0.56, 440), off(1.14, 390), off(1, 0)), "East|Farms", "#dfd596");
const t0 = off(0.08, 440), t1 = off(0.52, 440);
const peak = U([[712, 303], [667, 274], [669, 180], [720, 123], [850, 133], [889, 205], [857, 314], [818, 314], [792, 285], [732, 278]]).map(p => [p[0], p[1] - 225]);
shape([t0, [860, -5900], [900, -6130], [1010, -6180], [1240, -6150], [1340, -6020], [1330, -5830], t1], [1110, -5920], "Mountain|Town", "#cbbfae");
shape(peak, [1170, -6560], "Mountain Peak", "#d5d6da", "Thunder Monks' monastery|= Thunder Mountain");
zone(2200, -4950, 500, 390, "Subadoo", "#e3b7b1");
zone(2240, -5440, 420, 300, "Subaru|Mountain", "#d9c3c0");
zone(2900, -5430, 1600, 1100, "Automan Desert", "#d99f5c", "battlefield and car fights,|with the Automan Outpost|and the Secret Tunnels");
shape([[1410, -4810], [1570, -4800], [1830, -4800], [2050, -4810], [2170, -4740], [2188, -4530], [2270, -4500], [2610, -4490], [2625, -4270], [2610, -4040], [2430, -4040], [2330, -4115], [2150, -4082], [1970, -4060], [1670, -4110], [1510, -4100], [1380, -4190], [1320, -4330], [1262, -4390], [1290, -4430]], [1950, -4420], "South Farms", "#dfd596", "tainted by mana and witches");
zone(2150, -3800, 1250, 900, "Wizard Town", "#b394d6", "a city of magic on a mountainside,|where it is always midnight,|with the Wizard Academy inside");
zone(1030, -2830, 960, 880, "Tower of Bazel", "#b9a6c9", "1800 metres tall:|you see it from everywhere");
zone(2010, -2600, 1250, 950, "Dragonfields", "#a864a8", "a big open purple plain|where dragons eat mana,|with the Old One asleep in it");
zone(230, -490, 410, 420, "Witches'|Camp", "#b7a0b8", "", [435, -385]); zone(640, -490, 430, 420, "First|Elf Town", "#9dbb8f", "", [855, -385]);
zone(1090, -690, 1160, 560, "Magic race track", "#a9c8dc", "the main road to the elves", [2640, -300]);
zone(3060, -6230, 600, 480, "Templar HQ", "#c9a8a0", "shot to pieces, for|the last attack"); zone(3230, -560, 970, 510, "Beetleham", "#ece2b8", "the paladins' village,|with their church by a river");
road([[3440, -5770], [3500, -5640], [3560, -5480], [3570, -5340]], 1); o.push(`<path d="M${X(2900)} ${Y(-700)}L${X(3080)} ${Y(-1060)}L${X(3150)} ${Y(-960)}L${X(3290)} ${Y(-1290)}L${X(3450)} ${Y(-960)}L${X(3520)} ${Y(-1080)}L${X(3740)} ${Y(-700)}Z" fill="#c9c6c2" stroke="#8d8a86" stroke-width="2.5" stroke-linejoin="round"/><path d="M${X(3230)} ${Y(-1150)}L${X(3290)} ${Y(-1290)}L${X(3358)} ${Y(-1150)}L${X(3320)} ${Y(-1180)}L${X(3290)} ${Y(-1140)}L${X(3262)} ${Y(-1180)}Z" fill="#fff"/>`);
road([[2576, -1206], [2720, -1190], [2860, -1120], [2960, -980], [3160, -930], [3030, -870], [3180, -1000], [3290, -1080], [3400, -1000], [3250, -900], [3500, -870], [3330, -770], [3560, -730], [3420, -650], [3426, -560]], 1);
zone(1930, -1600, 680, 800, "Elves", "#a8d3ae", "a beautiful town|they will leave again:|they study dragons");
zone(-230, -1930, 450, 300, "Gnome|Wizard", "#c8b3dc");
zone(240, -1930, 1680, 1230, "Gnome Forest", "#6fa58c", "one huge untouched forest,|with scrambled mud paths|and villages that hide");
// Lake Sally, and the zones where mobs live (Rick's fourth drawing).
loop([[32, 418], [76, 212], [278, 85], [553, 41], [794, 120], [1050, 190], [1220, 270], [1256, 380], [1208, 470], [1218, 560], [1196, 660], [1140, 740], [1040, 762], [838, 829], [510, 873], [290, 884], [106, 915], [-30, 900], [-160, 896], [-196, 866], [-192, 800], [-140, 730], [-60, 670], [6, 590], [30, 500]].map(([x, y]) => [x + 1060, y - 4130]), "#6fb3d9", 'stroke="#33606f" stroke-width="2.5"');
text(1560, -3660, "Lake Sally", 22, 'font-weight="700" fill="#1f4555"'); text(1560, -3580, "with the drowned town", 15, 'fill="#1f4555"');
const MOBS = [
  [[558, 197], [576, 202], [590, 235], [586, 265], [568, 278], [563, 250]], [[385, 318], [400, 320], [437, 350], [430, 370], [408, 368], [399, 342]], [[489, 336], [545, 338], [556, 352], [545, 364], [500, 363], [488, 350]],
  [[322, 434], [408, 440], [409, 525], [385, 532], [371, 510], [365, 492], [316, 480]], [[905, 388], [925, 380], [954, 383], [950, 407], [920, 412], [903, 403]],
  [[288, 850], [318, 850], [327, 880], [300, 925], [280, 962], [262, 960], [258, 905]], [[358, 1052], [400, 1065], [436, 1080], [447, 1120], [445, 1152], [418, 1152], [395, 1095]],
  [[318, 1166], [336, 1185], [337, 1240], [325, 1274], [262, 1272], [256, 1247], [285, 1228], [290, 1185]], [[318, 1302], [345, 1303], [362, 1345], [378, 1400], [408, 1440], [408, 1478], [378, 1476], [330, 1430], [300, 1390], [300, 1330]],
  [[420, 1327], [455, 1322], [470, 1333], [518, 1332], [518, 1356], [503, 1368], [498, 1396], [450, 1398], [440, 1360], [420, 1350]], [[488, 1454], [552, 1456], [567, 1474], [555, 1495], [484, 1494], [484, 1465]],
  [[368, 1553], [385, 1585], [408, 1597], [405, 1622], [370, 1622], [354, 1605], [358, 1575]], []].filter(m => m.length);
const MOB = 'fill-opacity=".16" stroke="#c8322f" stroke-width="3" stroke-dasharray="2 6" stroke-linecap="round"';
for (const m of MOBS) loop(V(m), "#c8322f", MOB);
// Rick's fifth drawing (2026-12-17): more mob zones, and the hunter.
const MOBS2 = [
  [[733, 851], [800, 860], [870, 862], [926, 847], [926, 868], [880, 890], [820, 893], [750, 884], [728, 868]], [[745, 918], [830, 918], [880, 908], [938, 880], [932, 905], [905, 928], [850, 932], [748, 936]],
  [[652, 943], [668, 942], [667, 985], [676, 1035], [686, 1068], [684, 1084], [670, 1084], [652, 1055], [642, 1010], [642, 965]], [[722, 941], [745, 946], [800, 948], [862, 942], [862, 954], [790, 959], [735, 957], [716, 950]],
  [[1067, 1385], [1094, 1386], [1096, 1430], [1070, 1470], [1035, 1477], [988, 1470], [986, 1450], [1042, 1446], [1064, 1430]]];
for (const m of MOBS2) loop(V(m), "#c8322f", MOB);
const RED = 'font-style="italic" fill="#a3221f"', who = (x, y, s) => text(...V([[x, y]])[0], s, 14, RED);
who(820, 880, "water elementals"); who(447, 1345, "boars");
// What's built.
const LODGE = w["The Hunters Lodge"], WELL = w["The Mana Well"], on = (r, a) => a.map(([x, y]) => [0, 1].map(i => r[0][i] + (r[1][i] - r[0][i]) * x / 380 + (r[3][i] - r[0][i]) * y / 300));  // a spot on a hub's own map
poly(w["Black Forest"], "#5f8a5c", "#2f4a2e"); poly(w["Mountain Start"], "#98ab78", "#2f4a2e"); poly(w["Mountain Drive"], "#aaa597", "#2f4a2e");
poly(w.deep, "#4f7a50", "#2f4a2e"); poly(w.coven, "#6f5f80", "#2c2436"); poly(LODGE, "#6d9160", "#2f4a2e"); poly(WELL, "#86b3c4", "#2f4a5e"); poly(w.goblins, "#7fa36a", "#2f4a2e"); poly(w.orcs, "#a39684", "#3d342a"); poly([[-510, 387], [-50, 387], [-50, 807], [-510, 807]], "#8d8a6a", "#3a3a2a"); poly(w.town, "#b7cf8f", "#2f4a2e"); poly(w.city, "#cfc08d", "#4a3c22"); poly(w.city_wall, "#e8dcb8", "#4a3c22");
for (const k of ["West", "South", "SouthWest", "Avenue", "Keep", "East", "HQRoad", "NorthWest", "NorthEast", "Top"]) o.push(`<polyline points="${pts(w.city_roads[k])}" fill="none" stroke="#a98a5e" stroke-width="3"/>`);
// Roads.
const P = w.places;
road(w.road.filter((_, i) => i % 6 == 0).concat([w.road.at(-1)]));
road([w.road[17], [-230, -385], P["Coven"] ? w.coven_places["Witch cottage"] : [-281, -414]]);
road([[-14,14],[-78,78],[-100,100],[-125,107],[-160,129],[-202,147],[-250,185],[-288,212],[-335,227],[-382,243],[-415,269],[-462,315],[-518,365],[-540,381],[-560,389],[-592,409],[-628,435],[-662,463],[-692,487],[-724,507],[-756,525],[-794,547],[-834,571],[-868,595],[-896,619],[-922,643]]);  // through the Goblin Forest to the Orc Camps

const drive = w.road.reduce((a, p) => Math.hypot(p[0] - 43, p[1] + 3312) < Math.hypot(a[0] - 43, a[1] + 3312) ? p : a);
const DP = w.deep_places;
road([w.road.reduce((a, p) => Math.hypot(p[0] - w.deep_gate[0], p[1] - w.deep_gate[1]) < Math.hypot(a[0] - w.deep_gate[0], a[1] - w.deep_gate[1]) ? p : a), w.deep_gate, ...w.deep_track]);
road([[-690, -2540], [-780, -2560], [-890, -2540]], 1); road([[-1000, -2720], [-960, -2860], [-1010, -2980], [-1000, -3120]], 1);
road([end("HQRoad"), [620, -4775], [430, -4745], [240, -4800], [100, -4930], [10, -4850], ...U([[440, 625], [385, 662], [336, 654]])], 1);
road([end("Keep"), [832, -5014], [802, -4944], [730, -4878], [630, -4858], [450, -4948], [292, -5068], [306, -5150], [409, -5162]], 1);
road([end("East"), off(0.33, 120)], 1); road([off(0.3, 385), off(0.3, 510)], 1); road([[1120, -6120], [1130, -6260]], 1);
road([end("Avenue"), off(0.76, 110)], 1); road([...U([[918, 455], [942, 505], [912, 545], [945, 558], [985, 535], [1040, 499], [1058, 520], [1045, 580], [1052, 613]]), [2200, -4760]], 1);
road([[2450, -4950], [2450, -5140]], 1); road([[2640, -4950], [2740, -5040], [2940, -5010]], 1); road([[2700, -4740], [2820, -4710], [2940, -4700]], 1);
road([end("South"), U([[902, 659]])[0]], 1); road([end("SouthWest"), U([[880, 730]])[0]], 1);
road([[2540, -4090], [2590, -3960], [2574, -3800]], 1);
road([...w.mana_road.filter((_, i) => i % 3 == 0), ...on(WELL, [[40, 176], [134, 156], [190, 150], [256, 148], [340, 126], [378, 116]])]); road([[1262, -3174], ...U([[850, 1082], [930, 1086], [985, 1060]]), [2160, -3220]], 1);
road(on(WELL, [[190, 150], [190, 268], [196, 298]])); road([[1077, -2988], ...U([[727, 1190]]), [1030, -2507], [1110, -2480]], 1);
road([[2574, -2900], [2580, -2740], [2620, -2600]], 1);
road([[130, -80], [180, -170], [230, -190], [290, -200], [360, -240], [440, -228], [520, -258], [600, -276], [660, -268], [730, -238], [810, -252], [870, -300], [950, -306], [1020, -276], [1090, -280]], 1);
road([[1090, -280], [1194, -254], [1290, -220], [1420, -210], [1530, -254], [1520, -340], [1420, -372], [1310, -360], [1236, -420], [1240, -530], [1310, -600], [1430, -612], [1510, -550], [1500, -460], [1570, -400], [1680, -428], [1710, -525], [1790, -606], [1910, -616], [1986, -540], [1930, -444], [1790, -374], [1694, -300], [1722, -214], [1850, -182], [1990, -210], [2056, -300], [2020, -398], [2090, -472], [2170, -514], [2188, -610], [2180, -790]], 1);
road([[2180, -790], [2230, -870], [2410, -880], [2530, -940], [2575, -1120], [2565, -1330], [2500, -1480], [2445, -1560], [2440, -1650]], 1);
road([[220, -1790], [310, -1760], [370, -1820], [450, -1730], [410, -1640], [510, -1600]], 1);
road([[1400, -2060], [1389, -1953], [1370, -1850], [1420, -1780], [1330, -1710], [1360, -1620]], 1);
road([[1960, -950], [1840, -970], [1800, -890], [1750, -1030], [1640, -1050]], 1); road([[1152, -560], [1200, -700], [1180, -770], [1240, -840], [1150, -900]], 1);
road([w.road[45], ...on(LODGE, [[8, 220], [70, 196], [150, 174], [232, 160], [330, 130], [376, 124]])]); road([on(LODGE, [[384, 123]])[0], [240, -1250], [320, -1230], [360, -1310], [450, -1270], [500, -1350]], 1);
text(...on(LODGE, [[190, 80]])[0], "Hunters|Lodge", 18, big_); text(...on(WELL, [[190, 70]])[0], "Mana Well", 18, big_);
// Names.
const big = 'font-weight="700"';
text(330, 260, "Smalltowne", 24, big); text(1090, -4880, "The City", 30, big);
text(20, -1500, "Black|Forest", 22, big); text(-230, -2700, "Mountain Start", 22, big); text(580, -3640, "Mountain Drive", 22, big);
for (const k of ["Witch cottage", "Coven", "Dancing Hill"]) o.push(`<circle cx="${X(w.coven_places[k][0])}" cy="${Y(w.coven_places[k][1])}" r="5" fill="#f2e8d0"/>`); text(-700, -455, "The Coven|Dancing Hill|Witch cottage", 15);
dot(P["Starting hill"], "Starting hill"); dot(P["Gas station"], "Gas station"); dot(P["Tower of Bazel"], ""); text(-160, -2860, "Tower of Bazel (for now)", 15); dot(P["Thunder Monks"], "", -1); dot(P["Nedward"], "Nedward the Foul", -1);
text(130, -4070, "Thunder Monks|(for now)", 15);

for (const k in DP) o.push(`<circle cx="${X(DP[k][0])}" cy="${Y(DP[k][1])}" r="5" fill="#f2e8d0"/>`);
text((w.deep[0][0] + w.deep[2][0]) / 2, Math.max(...w.deep.map(p => p[1])) + 75, "Great Oak, Glowing Pond|Wolf den, Druid Rave|Goblin Camp", 15);
text((w.deep[0][0] + w.deep[2][0]) / 2, Math.min(...w.deep.map(p => p[1])) - 30, "Deep Black Forest", 19, 'font-weight="700"');
text(-372, 150, "Goblin", 20, big); text(-210, 310, "Forest", 20, big); text(-790, 680, "Orc Camps", 20, big); text(-280, 600, "Mud Swamps", 18, big); text(-275, 740, "Witch's hut", 14);
// Joins.
mark(1, -95, -190, 1); mark(2, -155, -375, 1); mark(3, w.deep_gate[0] + 45, w.deep_gate[1], 1); mark(4, -765, -2555); mark(5, w.road.at(-1)[0] - 20, w.road.at(-1)[1] + 110, 1);
mark(6, -100, 100, 1); mark(7, -540, 381, 1); mark(8, -280, 387, 1); mark(9, 220, -180); mark(10, end("HQRoad")[0] - 30, end("HQRoad")[1] - 60); mark(11, end("Keep")[0] - 40, end("Keep")[1] - 60);
mark(12, ...end("East")); mark(13, ...end("Avenue")); mark(14, end("South")[0] + 40, end("South")[1]); mark(15, end("SouthWest")[0] + 40, end("SouthWest")[1]);
mark(16, w.mana_road[2][0], w.mana_road[2][1], 1); mark(17, 2130, -3235, 2); mark(18, 2574, -3830, 2); mark(19, 2575, -2870, 2); mark(21, -225, -1780); mark(22, 1389, -1942); mark(23, 1925, -950); mark(28, 1200, -700); mark(29, 640, -262); mark(30, 1082, -280); mark(31, 2184, -745); mark(32, 3565, -5430); mark(33, 2626, -1204);
mark(20, 2440, -1625, 2);
// The ways to Lake Sally, and the path along its shore
const LS = a => a.map(([x, y]) => [x + 1060, y - 4130]);
o.push(...[[[-196, 1018], [-222, 920], [-228, 820], [-196, 740], [-120, 680], [-46, 600], [-14, 510], [-20, 420], [26, 344], [20, 290], [48, 190], [150, 102], [290, 56], [430, 26], [552, 14], [680, 38], [804, 88], [930, 130], [1060, 164], [1160, 215]]].map(a => `<polyline points="${pts(LS(a))}" fill="none" stroke="#a8683c" stroke-width="2.5" stroke-dasharray="2 6" stroke-linecap="round"/>`));
road([w.road.reduce((a, p) => Math.hypot(p[0] - 560, p[1] + 3960) < Math.hypot(a[0] - 560, a[1] + 3960) ? p : a), [760, -3900], [900, -3850], ...LS([[26, 344]])], 1); road(LS([[606, -100], [606, 40]]), 1);
mark(24, 900, -3850); mark(25, 1666, -4150); mark(26, 1086, -3345); mark(27, 2262, -3640, 2);
// What closes the edges.
edge(-560, -630, "thick trees, rocks"); edge(-290, 880, "deep swamp"); edge(500, 560, "thick forest, hills"); edge(-650, -3560, "cliffs");
edge(-60, -3900, "mountainside"); edge(1740, -6660, "snow and|sheer rock"); edge(2060, -5560, "rice fields,|hills"); edge(3600, -3350, "steep hills"); edge(-650, -4350, "mountains"); edge(3520, -2240, "scorched rock");
// Title and legend.
o.push(`<text x="850" y="1795" font-size="40" font-weight="700">The world of Knightcore</text>`);
const L = 1825, row = (i, svg, s) => o.push(`<g transform="translate(850 ${L + i * 37})">${svg}<text x="64" y="20" font-size="19">${s}</text></g>`);
row(0, '<rect width="44" height="26" rx="5" fill="#b7cf8f" stroke="#2f4a2e" stroke-width="2.5"/>', "Built (real shape and size)");
row(1, '<rect width="44" height="26" rx="8" fill="#d8cfa0" fill-opacity=".55" stroke="#6b5a45" stroke-width="2.5" stroke-dasharray="7 5"/>', "Planned (place and size are a proposal)");
row(2, '<path d="M0 13H44" stroke="#7a3b1d" stroke-width="6" stroke-linecap="round"/>', "Road you can take now");
row(3, '<path d="M2 13H44" stroke="#a8663c" stroke-width="5" stroke-linecap="round" stroke-dasharray="3 12"/>', "Planned road");
row(4, '<circle cx="22" cy="13" r="13" fill="#2f7d4f"/>', "Connected"); row(5, '<circle cx="22" cy="13" r="13" fill="#c9772b"/>', "To connect: shut for now"); row(6, '<circle cx="22" cy="13" r="13" fill="#8b2f3a"/>', "Gate: opens later in the story");
row(7, '<text x="22" y="20" font-size="15" font-style="italic" fill="#8a7a66" text-anchor="middle">cliffs</text>', "What could close off the edge there");
row(8, `<rect width="44" height="26" rx="12" fill="#c8322f" ${MOB}/>`, "Mobs to fight and farm");
o.push(`<g transform="translate(850 2165)"><path d="M0 0v12M0 6H250M250 0v12" stroke="#3a2c20" stroke-width="3" fill="none"/><text x="266" y="13" font-size="18">1 kilometre</text></g><g transform="translate(1400 1850)"><path d="M0 60V0M-12 18L0 -6L12 18" stroke="#3a2c20" stroke-width="4" fill="none"/><text y="-16" font-size="24" font-weight="700" text-anchor="middle">N</text></g>`);
fs.writeFileSync(path.join(__dirname, "../docs/world_map.svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="Segoe UI, Arial, sans-serif" fill="#2e2318"><rect width="${W}" height="${H}" fill="#f2e8d0"/>${o.join("\n")}</svg>`);
