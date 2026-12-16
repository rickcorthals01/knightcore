// Draws docs/world_map.svg: the built world from its real shapes (tools/world_shapes.json, saved by
// scenes/tests/borders_test.tscn) and the planned zones where Rick drew them (GDD §31). North is up.
//   node tools/draw_world_map.js
const fs = require("fs"), path = require("path");
const w = JSON.parse(fs.readFileSync(path.join(__dirname, "world_shapes.json")));
const X0 = -2000, Z0 = -7050, S = 0.25, W = 1500, H = 2190;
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
o.push(`<path d="M${W} ${Y(-6080)} C${X(3760)} ${Y(-6060)} ${X(3640)} ${Y(-5560)} ${X(3420)} ${Y(-5350)} S${X(3180)} ${Y(-5000)} ${X(3200)} ${Y(-4680)} S${X(3700)} ${Y(-4330)} ${W} ${Y(-4130)} Z" fill="#ecc983" stroke="#b8925a" stroke-width="2.5"/>`);
text(3680, -5000, "Desert", 26, 'fill="#7a5a26" font-style="italic"');
zone(-1210, -2720, 320, 340, "Beach", "#efdca0");
zone(-1330, -3420, 430, 300, "Mermaid|Waterfalls", "#8fc9c6");
zone(-820, 270, 500, 400, "Goblin Forest", "#9dba85");
zone(-1330, 730, 560, 470, "Orc Camps", "#cfae84");
zone(-700, 800, 680, 420, "Mud Swamps", "#a9a47c");
zone(-880, -4880, 460, 460, "Knights HQ", "#c3c8d8");
zone(-200, -6130, 600, 480, "King's Keep", "#d9c48e");
const A = w.city.reduce((a, p) => p[1] < a[1] ? p : a), B = w.city.reduce((a, p) => p[0] > a[0] ? p : a);  // the City's north side
const n_ = Math.hypot(B[0] - A[0], B[1] - A[1]), off = (t, h) => [A[0] + (B[0] - A[0]) * t + (B[1] - A[1]) / n_ * h, A[1] + (B[1] - A[1]) * t - (B[0] - A[0]) / n_ * h];
const mid = (...a) => [a.reduce((s, p) => s + p[0], 0) / a.length, a.reduce((s, p) => s + p[1], 0) / a.length];
shape([off(0, 0), off(0.02, 440), off(0.56, 440), off(0.56, 0)], mid(off(0, 0), off(0, 440), off(0.56, 440), off(0.56, 0)), "City|Outskirts", "#d8cfa0");
shape([off(0.56, 0), off(0.56, 440), off(1.14, 390), off(1, 0)], mid(off(0.56, 0), off(0.56, 440), off(1.14, 390), off(1, 0)), "East|Farms", "#dfd596");
const t0 = off(0.08, 440), t1 = off(0.52, 440);
const peak = U([[712, 303], [667, 274], [669, 180], [720, 123], [850, 133], [889, 205], [857, 314], [818, 314], [792, 285], [732, 278]]).map(p => [p[0], p[1] - 225]);
shape([t0, [860, -5900], [900, -6130], [1010, -6180], [1240, -6150], [1340, -6020], [1330, -5830], t1], [1110, -5920], "Mountain|Town", "#cbbfae");
shape(peak, [1170, -6560], "Mountain Peak", "#d5d6da", "Thunder Monks' monastery|= Thunder Mountain");
zone(2200, -4950, 500, 390, "Subaruville", "#e3b7b1");
zone(2240, -5440, 420, 300, "Subaru|Mountain", "#d9c3c0");
zone(2940, -5200, 380, 360, "Automan|Outpost", "#d99f5c");
zone(2940, -4830, 380, 290, "Secret|Tunnels", "#a98f72");
shape(U([[939, 624], [1029, 629], [1007, 765], [920, 759], [875, 745], [893, 675]]), [1800, -4470], "South Farms", "#dfd596");
zone(2230, -3790, 600, 700, "Wizard Town", "#b394d6", "a city of magic,|with the Wizard|Academy inside");
zone(890, -3290, 280, 280, "Mana|Well", "#9fc4e8");
zone(1170, -2550, 350, 320, "Tower|of Bazel", "#b9a6c9");
shape(U([[1104, 1285], [1117, 1277], [1190, 1278], [1232, 1298], [1244, 1335], [1230, 1342], [1104, 1346]]), [2590, -2250], "Dragonfields", "#a864a8");
zone(1930, -1030, 620, 240, "Elves", "#a8d3ae", "idea, to be designed");
zone(-230, -1930, 450, 300, "Gnome|Wizard", "#c8b3dc");
zone(1100, -1580, 270, 210, "Gnomes", "#e0b98a");
zone(340, -330, 150, 130, "", "#d6d0c0"); zone(780, -290, 170, 130, "", "#d6d0c0");
// Lake Sally, and the zones where mobs live (Rick's fourth drawing).
loop(V([[706, 762], [716, 715], [762, 686], [825, 676], [880, 694], [940, 714], [966, 745], [966, 795], [940, 826], [890, 856], [815, 866], [745, 850], [714, 815]]), "#6fb3d9", 'stroke="#33606f" stroke-width="2.5"');
text(1560, -3660, "Lake Sally", 22, 'font-weight="700" fill="#1f4555"'); text(1560, -3580, "the Grand Lake", 15, 'fill="#1f4555"');
const MOBS = [
  [[558, 197], [576, 202], [590, 235], [586, 265], [568, 278], [563, 250]], [[385, 318], [400, 320], [437, 350], [430, 370], [408, 368], [399, 342]], [[489, 336], [545, 338], [556, 352], [545, 364], [500, 363], [488, 350]],
  [[322, 434], [408, 440], [409, 525], [385, 532], [371, 510], [365, 492], [316, 480]], [[905, 388], [925, 380], [954, 383], [950, 407], [920, 412], [903, 403]],
  [[288, 850], [318, 850], [327, 880], [300, 925], [280, 962], [262, 960], [258, 905]], [[358, 1052], [400, 1065], [436, 1080], [447, 1120], [445, 1152], [418, 1152], [395, 1095]],
  [[318, 1166], [336, 1185], [337, 1240], [325, 1274], [262, 1272], [256, 1247], [285, 1228], [290, 1185]], [[318, 1302], [345, 1303], [362, 1345], [378, 1400], [408, 1440], [408, 1478], [378, 1476], [330, 1430], [300, 1390], [300, 1330]],
  [[420, 1327], [455, 1322], [470, 1333], [518, 1332], [518, 1356], [503, 1368], [498, 1396], [450, 1398], [440, 1360], [420, 1350]], [[488, 1441], [552, 1445], [567, 1470], [555, 1495], [484, 1494], [484, 1465]],
  [[368, 1553], [385, 1585], [408, 1597], [405, 1622], [370, 1622], [354, 1605], [358, 1575]], [[712, 1165], [729, 1175], [722, 1200], [690, 1238], [673, 1220], [685, 1185]], [[690, 1298], [706, 1307], [750, 1308], [752, 1338], [725, 1354], [680, 1350], [664, 1325], [668, 1305]]];
const MOB = 'fill-opacity=".16" stroke="#c8322f" stroke-width="3" stroke-dasharray="2 6" stroke-linecap="round"';
for (const m of MOBS) loop(V(m), "#c8322f", MOB);
// What's built.
poly(w["Black Forest"], "#5f8a5c", "#2f4a2e"); poly(w["Mountain Start"], "#98ab78", "#2f4a2e"); poly(w["Mountain Drive"], "#aaa597", "#2f4a2e");
poly(w.deep, "#4f7a50", "#2f4a2e"); poly(w.coven, "#6f5f80", "#2c2436"); poly(w.town, "#b7cf8f", "#2f4a2e"); poly(w.city, "#cfc08d", "#4a3c22"); poly(w.city_wall, "#e8dcb8", "#4a3c22");
for (const k of ["West", "South", "SouthWest", "Avenue", "Keep", "East", "NorthWest", "NorthEast", "Top"]) o.push(`<polyline points="${pts(w.city_roads[k])}" fill="none" stroke="#a98a5e" stroke-width="3"/>`);
// Roads.
const cw = w.city_wall.reduce((a, p) => Math.abs(p[1] + 4800) < Math.abs(a[1] + 4800) && p[0] < 1000 ? p : a, [0, 0]);
const P = w.places;
road(w.road.filter((_, i) => i % 6 == 0).concat([w.road.at(-1)]));
road([w.road[17], [-230, -385], P["Coven"] ? w.coven_places["Witch cottage"] : [-281, -414]]);
road([[-105, 105], [-230, 240], [-320, 330]], 1);
road([[-760, 640], [-800, 690], [-850, 730]], 1); road([[-530, 670], [-510, 735], [-490, 800]], 1);
const drive = w.road.reduce((a, p) => Math.hypot(p[0] - 43, p[1] + 3312) < Math.hypot(a[0] - 43, a[1] + 3312) ? p : a);
const DP = w.deep_places;
road([w.road.reduce((a, p) => Math.hypot(p[0] - w.deep_gate[0], p[1] - w.deep_gate[1]) < Math.hypot(a[0] - w.deep_gate[0], a[1] - w.deep_gate[1]) ? p : a), w.deep_gate, ...w.deep_track]);
road([[-690, -2540], [-780, -2560], [-890, -2540]], 1); road([[-1000, -2720], [-960, -2860], [-1010, -2980], [-1000, -3120]], 1);
road([cw, ...U([[605, 612], [545, 590], [490, 551], [440, 625], [385, 662], [336, 654]])], 1);
road([end("Keep"), [600, -5330], [480, -5700], [400, -5800]], 1);
road([end("East"), off(0.33, 120)], 1); road([off(0.3, 385), off(0.3, 510)], 1); road([[1120, -6120], [1130, -6260]], 1);
road([end("Avenue"), off(0.76, 110)], 1); road([...U([[918, 455], [942, 505], [912, 545], [945, 558], [985, 535], [1040, 499], [1058, 520], [1045, 580], [1052, 613]]), [2200, -4760]], 1);
road([[2450, -4950], [2450, -5140]], 1); road([[2640, -4950], [2740, -5040], [2940, -5010]], 1); road([[2700, -4740], [2820, -4710], [2940, -4700]], 1);
road([end("South"), U([[902, 659]])[0]], 1); road([end("SouthWest"), U([[880, 730]])[0]], 1);
road([...U([[1013, 720], [1110, 725], [1190, 750], [1204, 790], [1180, 850]]), [2610, -3790]], 1);
road([drive, ...U([[520, 1065], [620, 1082]]), [890, -3190]], 1); road([[1170, -3150], ...U([[850, 1082], [930, 1086], [985, 1060]]), [2230, -3330]], 1);
road([[1040, -3010], ...U([[727, 1190]]), [1070, -2480], [1170, -2440]], 1);
road([[2600, -3090], [2580, -2740], [2620, -2376]], 1);
road([[130, -80], [230, -190], [340, -260]], 1); road([[490, -270], [580, -310], [660, -240], [780, -230]], 1);
road([[860, -290], ...U([[713, 1830], [712, 1805], [696, 1797], [725, 1783], [773, 1778], [775, 1790], [767, 1815], [785, 1828], [850, 1825], [930, 1805], [938, 1795], [915, 1783], [878, 1780], [868, 1797], [845, 1798], [822, 1783], [835, 1762], [870, 1755], [980, 1748], [1050, 1730], [1069, 1717]]), [2180, -790]], 1);
road([[2250, -1010], [2330, -1280], [2230, -1560], [2460, -1830], [2440, -2128]], 1);
road([[220, -1785], ...V([[580, 1201], [635, 1220], [668, 1255]]), [1100, -1490]], 1);
road([[1235, -1580], ...V([[760, 1230], [743, 1180], [764, 1130]]), [1330, -2230]], 1);
road([[1370, -1440], ...V([[790, 1300], [835, 1313], [850, 1340], [878, 1353]]), [1940, -1010]], 1);
// Names.
const big = 'font-weight="700"';
text(330, 260, "Smalltowne", 24, big); text(1090, -4880, "The City", 30, big);
text(190, -1500, "Black Forest", 22, big); text(-230, -2700, "Mountain Start", 22, big); text(580, -3640, "Mountain Drive", 22, big);
for (const k of ["Witch cottage", "Coven", "Dancing Hill"]) o.push(`<circle cx="${X(w.coven_places[k][0])}" cy="${Y(w.coven_places[k][1])}" r="5" fill="#f2e8d0"/>`); text(-700, -455, "The Coven|Dancing Hill|Witch cottage", 15);
dot(P["Starting hill"], "Starting hill"); dot(P["Gas station"], "Gas station"); dot(P["Tower of Bazel"], ""); text(-160, -2860, "Tower of Bazel (for now)", 15); dot(P["Thunder Monks"], "", -1); dot(P["Nedward"], "Nedward the Foul", -1);
text(130, -4070, "Thunder Monks|(for now)", 15);
text(1900, -330, "Magic race track", 20, 'font-weight="600"'); text(410, -385, "room for more", 15, 'fill="#5c4d3c"'); text(870, -100, "room for more", 15, 'fill="#5c4d3c"');
for (const k in DP) o.push(`<circle cx="${X(DP[k][0])}" cy="${Y(DP[k][1])}" r="5" fill="#f2e8d0"/>`);
text((w.deep[0][0] + w.deep[2][0]) / 2, Math.max(...w.deep.map(p => p[1])) + 75, "Great Oak, Glowing Pond|Wolf den, Druid Rave|Goblin Camp", 15);
text((w.deep[0][0] + w.deep[2][0]) / 2, Math.min(...w.deep.map(p => p[1])) - 30, "Deep Black Forest", 19, 'font-weight="700"');
// Joins.
mark(1, -95, -190, 1); mark(2, -155, -375, 1); mark(3, w.deep_gate[0] + 45, w.deep_gate[1], 1); mark(4, -765, -2555); mark(5, w.road.at(-1)[0] - 20, w.road.at(-1)[1] + 110, 1);
mark(6, -150, 165); mark(7, -800, 690); mark(8, -510, 735); mark(9, 220, -180); mark(10, cw[0] - 70, cw[1]); mark(11, end("Keep")[0] - 40, end("Keep")[1] - 60);
mark(12, ...end("East")); mark(13, ...end("Avenue")); mark(14, end("South")[0] + 40, end("South")[1]); mark(15, end("SouthWest")[0] + 40, end("SouthWest")[1]);
mark(16, drive[0] + 110, drive[1] + 60); mark(17, 2180, -3330, 2); mark(18, 2610, -3840, 2); mark(19, 2590, -2900, 2); mark(21, -225, -1780); mark(22, 1245, -1660); mark(23, 1470, -1370);
mark(20, 2250, -1070, 2);
// What closes the edges.
edge(-560, -630, "thick trees, rocks"); edge(-360, 1290, "deep swamp"); edge(500, 560, "thick forest, hills"); edge(-650, -3560, "cliffs");
edge(-60, -3900, "mountainside"); edge(1740, -6660, "snow and|sheer rock"); edge(2060, -5560, "rice fields,|hills"); edge(3230, -3400, "steep hills"); edge(-650, -4350, "mountains"); edge(3230, -2240, "scorched rock"); edge(700, -1500, "wild forest, hills");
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
