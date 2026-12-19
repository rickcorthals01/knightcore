// Draws the picture of every item and buff (GDD §46) as small svgs in assets/ui/items/<id>.svg.
//   node tools/make_item_pictures.js        (then import)
// An item or buff with its own icon (the energy drink) uses that instead.
const fs = require("fs"), path = require("path");
const OUT = path.join(__dirname, "..", "assets", "ui", "items");
fs.mkdirSync(OUT, { recursive: true });
const L = 'stroke="#22180e" stroke-width="2"';
const p = (d, fill, line = L) => `<path d="${d}" fill="${fill}" ${line}/>`;
const line = (d, color, w = 3) => `<path d="${d}" fill="none" stroke="${color}" stroke-width="${w}"/>`;
const box = (x, y, w, h, fill, rx = 0, l = L) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" fill="${fill}" ${l}/>`;
const dot = (x, y, r, fill, l = L) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${l}/>`;

// --- The shapes ---
const helmet = (c, plume = "") => p("M12 40V24a12 13 0 0 1 24 0v16l-8 3V28h-8v15z", c) + (plume ? p("M24 11c-2-6 8-8 12-3-5-1-8 1-8 4z", plume, "") : "");
const coat = (c, trim = "#2b1a0d") => p("M14 10l10 5 10-5 8 8-6 6v17H12V24l-6-6z", c) + line("M24 15v26", trim, 2);
const shirt = (c, more = "") => p("M15 9q9 7 18 0l9 9-6 6v17H12V24l-6-6z", c) + more;
const robe = (c, belt) => p("M16 7h16l6 34H10z", c) + line("M12.500 26h23", belt, 4) + line("M24 7v34", "#22180e", 2);
const gloves = c => p("M14 40V22l3-9 4 1v7l3-10 4 1-1 10 5-7 3 2-4 12v11z", c);
const legs = c => p("M14 8h20l2 33h-9l-3-20-3 20h-9z", c);
const skirt = c => p("M16 10h16l8 28-7 3-9-3-9 3-7-3z", c) + line("M15 14h18", "#22180e", 2);
const boots = (c, top = "") => p("M16 8h13v19l12 6v7H14z", c) + (top ? box(14, 7, 17, 6, top) : "");
const sword = (blade, hilt) => p("M38 6l3 3-22 24-5-5z", blade) + line("M11 25l12 12M13 35l-6 6", hilt, 5);
const dagger = (blade, hilt) => p("M40 6q0 14-18 24l-5-5Q27 7 40 6z", blade) + line("M12 24l12 12M15 33l-7 7", hilt, 5);
const hat = (c, band) => p("M8 38q16 7 32 0l-7-4-3-12 4-9-8-7-11 28z", c) + line("M15 32q9 4 18 0", band, 4);
const rings = line("M10 30a8 8 0 1 0 16 0a8 8 0 1 0-16 0", "#e2b94e", 4) + line("M24 22a7 7 0 1 0 14 0a7 7 0 1 0-14 0", "#cfd4de", 4) + p("M18 14l4 4-4 5-4-5z", "#d8352a") + p("M31 7l4 4-4 5-4-5z", "#4a7ff0");
const nails = [10, 18, 26, 34].map((x, i) => p(`M${x} ${[20, 14, 13, 18][i]}q3-10 6 0v22h-6z`, "#d9a98a") + p(`M${x} ${[22, 16, 15, 20][i]}q3-16 6 0z`, "#4b1a5e")).join("");
const shades = p("M5 18h38v4q-1 12-9 12-7 0-9-10h-2q-2 10-9 10-8 0-9-12z", "#101014", 'stroke="#77778a" stroke-width="2"') + line("M12 24l5 5M30 24l5 5", "#5c5c6a", 2);
const veil = p("M24 6q15 2 14 20l3 15-9-4-8 5-8-5-9 4 3-15Q9 8 24 6z", "#3a2446") + p("M17 22q7-7 14 0v8q-7 6-14 0z", "#1a1020") + dot(21, 26, 1.500, "#e04f6f", "") + dot(27, 26, 1.500, "#e04f6f", "");
const belt = box(6, 19, 36, 11, "#7c4b25") + `<rect x="18" y="16" width="13" height="17" fill="none" stroke="#e2b94e" stroke-width="3"/>`;
const beer = box(11, 15, 20, 26, "#d99a26") + line("M31 20h7v13h-7", "#cbbd97") + p("M9 16q3-8 8-4 5-6 9 0 6-2 7 5z", "#fff6df", "");
const burger = (extra = "") => p("M8 22q16-18 32 0z", "#d18a3a", "") + p("M7 23h34v5H7z", "#6bb04a", "") + p("M8 28h32v5H8z", "#6b3a1c", "") + p("M8 33h32q0 7-6 7H14q-6 0-6-7z", "#d18a3a", "") + extra;
const smoke = p("M8 33l26-12 2 5-26 12z", "#f1ece0", 'stroke="#555555" stroke-width="1"') + p("M34 21l5-2 2 5-5 2z", "#e2622a", "") + line("M40 17q-5-5 1-10", "#bbbbbb", 2);
const potion = (c, more = "") => p("M20 8h8v9q9 4 9 13 0 11-13 11T11 30q0-9 9-13z", "#cfe0e6") + p("M13 29h22q0 10-11 10T13 29z", c, "") + box(19, 5, 10, 5, "#8a5a34") + more;
const bottle = (c, label) => p("M20 6h8v9q6 3 6 9v18H14V24q0-6 6-9z", c) + box(15, 26, 18, 10, label);
const apple = p("M24 15q12-7 15 5 1 13-9 21-6 2-6 0 0 2-6 0Q8 33 9 20q3-12 15-5z", "#cf2b25") + line("M24 15q0-6 4-9", "#5e3b1e", 3) + p("M27 11q6-6 10-2-4 6-10 2z", "#5fa23c", "");
const bag = (c, sign) => p("M12 8l3 2 3-2 3 2 3-2 3 2 3-2 3 2 3-2v33l-3-2-3 2-3-2-3 2-3-2-3 2-3-2-3 2z", c) + dot(24, 24, 7, sign);
const bowl = p("M6 23h36q0 17-13 18H19Q6 40 6 23z", "#8a5a34") + p("M8 23q16-9 32 0z", "#b5562c") + dot(19, 21, 2, "#e8913a", "") + dot(28, 20, 2, "#7aa54a", "") + line("M17 13q-3-4 0-7M28 13q-3-4 0-7", "#d8d2c4", 2);
const lunch = box(7, 17, 34, 23, "#cf5a52", 4) + line("M17 17q7-10 14 0", "#e8dcc0", 3) + line("M7 27h34", "#22180e", 2) + p("M24 37l-6-5q-1-5 3-4l3 2 3-2q4-1 3 4z", "#ffe3e8", "");
const drop = (c, s) => `<g transform="translate(${24 - 24 * s} ${26 - 26 * s}) scale(${s})">` + p("M24 6q14 17 14 24a14 12 0 0 1-28 0Q10 23 24 6z", c) + p("M17 27q0 7 6 9-9 0-6-9z", "#ffffff", "") + "</g>";
const pelt = c => p("M14 8l5 5h10l5-5 3 8-4 5 2 10 5 6-7 4-5-5h-8l-5 5-7-4 5-6 2-10-4-5z", c) + line("M24 16v15", "#00000055", 3).replace("#00000055", "#1c1209");
const tusk = (c, s = 1) => `<g transform="translate(${24 - 24 * s} ${26 - 26 * s}) scale(${s})">` + p("M10 8q0 31 31 30-6 8-17 5Q7 38 10 8z", c) + "</g>";
const fang = p("M16 8h15q4 22-11 34 3-17-4-34z", "#e9e2c6") + p("M15 6h17v6H15z", "#3a2a3f");
const letter = box(7, 13, 34, 24, "#e8dab4") + line("M7 13l17 14 17-14", "#22180e", 2) + dot(24, 27, 4, "#b02a2a");
const key = `<circle cx="17" cy="17" r="7" fill="none" stroke="#e0c050" stroke-width="5"/>` + line("M22 22l15 15m-5-5l5-5m-9 1l4-4", "#e0c050", 5);
const coins = dot(17, 30, 9, "#d8a52c") + dot(30, 32, 9, "#e9bd42") + dot(25, 19, 9, "#f3cf5c") + line("M25 15v8", "#8a6414", 2);
const mushroom = box(19, 24, 10, 17, "#efe3c8", 3) + p("M7 26q2-18 17-18t17 18z", "#a8542c") + dot(17, 18, 3, "#f3e2c0", "") + dot(28, 14, 2.500, "#f3e2c0", "") + dot(32, 21, 2.500, "#f3e2c0", "");
const parcel = box(8, 13, 32, 27, "#b08450") + line("M24 13v27M8 25h32", "#e8dcc0", 3) + line("M24 13q-9-9-9-3t9 3q9-9 9-3t-9 3", "#e8dcc0", 2);
const orb = dot(24, 22, 14, "#69b8ee") + dot(19, 17, 4, "#e6f7ff", "") + p("M13 41l4-8h14l4 8z", "#b08a3c");
const gun = p("M10 13h32v8H27l-3 6H10z", "#9aa3b2") + box(18, 11, 11, 13, "#6b7280", 2) + p("M8 22h10l-4 19H4z", "#7c4b25") + line("M18 27q1 6 7 3l1-5", "#9aa3b2", 2);
const crate = box(8, 11, 32, 30, "#9a6a38") + line("M8 20h32M8 32h32M14 11l20 30", "#22180e", 2);
const bundle = p("M10 30q0-16 16-18 14 0 13 13-2 14-17 15-12 0-12-10z", "#b9cdea") + line("M13 25q10 2 20 13M20 14q9 5 16 17", "#7f97bd", 2) + dot(29, 20, 5, "#f0c9a4");
const club = p("M9 40q-4-2 0-7 14-9 16-26 8-5 13 1 3 22-21 33-4 2-8-1z", "#eadfbe") + line("M10 33l7 7M14 29l7 7", "#7c4b25", 3);
const pack = line("M16 14q8-9 16 0", "#5e3b1e") + box(11, 13, 26, 29, "#8a5a34", 6) + p("M11 22q13 9 26 0v-4q0-5-6-5H17q-6 0-6 5z", "#a36d40") + box(21, 23, 6, 7, "#d6b04a") + box(16, 32, 16, 7, "#744a29", 2);
const face = (c, mouth, eyes = "cross", more = "") => dot(24, 25, 14, c) + (eyes === "cross" ? line("M15 19l6 6m0-6l-6 6m12-6l6 6m0-6l-6 6", "#22180e", 2) : eyes === "half" ? line("M15 22h6M27 22h6", "#22180e", 3) : dot(18, 22, 2, "#22180e", "") + dot(30, 22, 2, "#22180e", "")) + line(mouth, "#22180e", 2) + more;
const sad = "M18 34q6-6 12 0", happy = "M17 30q7 8 14 0", flat = "M18 32h12";
const heart = (c, more = "") => p("M24 41L9 26Q3 14 14 11q7-1 10 6 3-7 10-6 11 3 5 15z", c) + more;
const belly = (c, n) => p("M14 9q10 5 20 0l5 8-2 24H11L9 17z", "#d9a98a") + p("M14 21q10-6 20 0 3 14-10 15-13-1-10-15z", c) + line("M24 31v2", "#22180e", 3) + (n > 1 ? line("M40 14l4-4M8 14l-4-4", "#f3cf5c", 3) : "");
const bolt = (c, more = "") => p("M29 5L11 27h11l-5 17 20-24H26z", c) + more;
const skull = p("M10 23Q10 7 24 7t14 16q0 7-5 9v8H15v-8q-5-2-5-9z", "#d9d4c4") + dot(18, 23, 4, "#22180e", "") + dot(30, 23, 4, "#22180e", "") + line("M21 35v5M27 35v5", "#22180e", 2);

const PICTURES = {
  knight_helmet: helmet("#b9bec9", "#3f8a3f"), debug_knight_helmet: helmet("#8d93a0"), knight_gauntlets: gloves("#aab0bc"), debug_iron_gauntlets: gloves("#7c828e"),
  leather_gloves: gloves("#9b6b3d"), knight_sword: sword("#d5dae3", "#d9a93c"), kings_sword: sword("#ffe9a8", "#c22a22"), debug_sword: sword("#9c7a5c", "#5e3b1e"),
  grandmas_sweater_knight: shirt("#9e3361", line("M12 27h24M12 33h24", "#f3d9e4", 2)), grandmas_sweater_wizard: shirt("#9e3361", line("M12 27h24M12 33h24", "#f3d9e4", 2)),
  blacked_out_shades: shades, broodmother_veil: veil, coven_boots: boots("#33263a"), coven_robe: robe("#4a2c5c", "#b08ad0"), coven_skirt: skirt("#4a3054"),
  witch_hat: hat("#3b2a4a", "#8fae5a"), witch_nails: nails, debug_witch_nails: nails,
  wizard_hat: hat("#2f4fa8", "#f3cf5c"), debug_wizard_hat: hat("#52679c", "#cfd4de"), wizard_rings: rings, debug_wizard_rings: rings, debug_leather_jacket: coat("#6b4426"),
  rag_chestpiece: shirt("#7a6142", line("M17 22l5 5M30 30l-5 5", "#22180e", 2)), rag_legs: legs("#6e6a5a"), cheap_belt: belt, broken_boots: boots("#5a4028"),
  boar_boots: boots("#6f4526", "#a3825c"), rain_boots: boots("#e6bf26"), hunters_armor: coat("#5c4f26", "#d6b04a"), keepers_cloak: robe("#2c5a8c", "#8fe0ff"),
  wolf_coat: coat("#8b8d98", "#e8e8ee"), giant_boar_tusk: club,
  apple, beer, magic_burger: burger(), car_burger: burger(dot(14, 41, 4, "#26262c") + dot(34, 41, 4, "#26262c")), crisps: bag("#e2b93a", "#cf2b25"),
  hunters_stew: bowl, packed_lunch: lunch, silk_road_smokes: smoke, energy_drink: box(15, 8, 18, 34, "#2aa05a", 3) + p("M26 13l-8 13h6l-3 11 9-14h-6z", "#f4e04a", ""),
  mana_potion: potion("#4a7ff0"), well_water: potion("#4ccdf2"), rage_juice: potion("#d8352a"), big_brain_brew: potion("#f07ac0"), boar_potion: potion("#8a5a34"),
  instant_death: potion("#7be04a", dot(21, 32, 1.800, "#22180e", "") + dot(27, 32, 1.800, "#22180e", "") + line("M20 37h8", "#22180e", 2)), wizard_brew: potion("#8c5ae6"),
  cure_potion: potion("#6cd0f0", line("M24 24v8M20 28h8", "#ffffff", 3)), strange_potions: potion("#8ae66a"), strong_boar_potion: potion("#8a5a34", line("M19 22q5 4 10 0", "#efe6c8", 3)),
  death_delivery: p("M19 6h10v8l7 8v20H12V22l7-8z", "#c9a872") + line("M12 26l24 8M14 36l20-12", "#7c5a30", 2),
  boar_pelt: pelt("#7a5436"), deer_pelt: pelt("#b07a48"), wolf_pelt: pelt("#8b8d98"), boar_tusk: tusk("#efe6c8", 0.8), big_tusk: tusk("#f7ecc0", 1.05),
  mana_drop: drop("#4cc0ff", 0.75), big_mana_drop: drop("#73e6ff", 1.05),
  bobs_letter: letter, car_keys: key, mildreds_money: coins, mushroom, parcel, personal_orb: orb, revolver: gun, sacrificial_blade: dagger("#c9ced8", "#9c1f2e"),
  spider_fang: fang, stolen_supplies: crate, swaddled_bundle: bundle, bag: pack,
  // Buffs without an item of their own.
  brewed: bolt("#a08cff", dot(38, 12, 4, "#ffffff", "")), cancer: skull, charmed: heart("#ff7ab8", line("M15 20l5 5M33 18l-5 5", "#ffffff", 2)), dizzy: face("#8fae5a", "M16 33q4-5 8 0t8 0"),
  failed_flirt: heart("#d04f84", line("M24 17l-4 7 7 5-4 8", "#22180e", 3)), smitten: heart("#ff6a9a"),
  fat: belly("#e8b994", 2), filled: belly("#8a4a24", 2), full: belly("#c98a4a", 1), hangover: face("#8fae5a", sad), nic_sick: face("#a8b84a", "M16 34q4-5 8 0t8 0", "half"),
  sugar_crash: bolt("#8a6ab0", line("M9 41h30", "#ff8d7d", 4)), well_rested: line("M12 12h16L12 30h16M30 24h9l-9 11h9", "#cfc4ff", 4),
  wizard_drained: drop("#6b6480", 0.95), wizard_spark: bolt("#b8a4ff"),
};
["#f3cf5c", "#f0b840", "#eaa030", "#e0802a", "#d85a2a"].forEach((c, i) => PICTURES["drunk_" + (i + 1)] = face(c, i < 3 ? happy : flat, i < 2 ? "open" : i < 4 ? "half" : "cross", p("M36 30q5 6 0 9-5-3 0-9z", "#8fd0ff", "")));

for (const [id, art] of Object.entries(PICTURES))
  fs.writeFileSync(path.join(OUT, id + ".svg"), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="128" height="128">${art.replace(/(\.\d)00/g, "$1")}</svg>\n`);
console.log(Object.keys(PICTURES).length, "pictures");
