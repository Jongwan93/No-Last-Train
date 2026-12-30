extends "res://tests/builder.gd"
## 농사 (farm.gd): 심고, 자라고, 마르고, 얼고, 벌레와 새, 거두기, 주민
const D := 7200.0
func plot(crop := "", wet := 1.0) -> Dictionary:
	var f := Farm.BLANK.duplicate(true); f["at"] = 1.0; f["wet"] = wet
	if crop != "": Farm.sow(f, crop)
	return f
## 비가 안 오는 셈: 날마다 물을 주면서 days만큼. from = 시작하는 날
func days(w, f: Dictionary, from: int, n: float, care := true) -> void:
	var t := from * D + 1.0; f["at"] = t; var end := t + n * D
	while t < end - 1.0:
		if care: f["wet"] = 1.0; f["pest"] = 0.0
		t = minf(end, t + D * 0.25); Farm.grow(w, Vector2i(5, 5), f, t, care)
func when(season: int) -> int:
	for d in range(2, 400): if DayCycle.season_of(d) == season and DayCycle.season_of(d + 9) == season: return d
	return -1
func grow(m) -> void:
	var w = m.world
	for c in Farm.CROPS:
		var k: Dictionary = Farm.CROPS[c]; ok(Items.LIST.has("seed_" + c) and Items.LIST.has(k["give"]) and k["n"] > 0, "%s has a seed and a yield" % k["name"])
		for id in ["seed_" + c, k["give"]]: ok(Figure.has(id) or not Art.ready(), "icon " + id)
		for s in 3: ok(Art.has("o_crop_%s%d/0" % [c, s]) or not Art.ready(), "drawn %s %d" % [c, s])
		var f := plot(c); f["crow"] = true; days(w, f, when(k["seasons"][0]), k["days"] * (1.6 if k["seasons"][0] == 3 else 1.05)); ok(f["grow"] >= 1.0 and int(f["ready"]) == k["n"], "%s ripe in %.1f days: %d" % [k["name"], k["days"], f["ready"]])
	var summer := when(1); var winter := when(3)
	var a := plot("tomato"); var b := plot("tomato"); b["feed"] = 1.0; days(w, a, summer, 2.0); days(w, b, summer, 2.0); ok(b["grow"] > a["grow"] * 1.25, "fed grows faster %.2f %.2f" % [a["grow"], b["grow"]])
	a = plot("corn"); days(w, a, when(0), 2.0); b = plot("corn"); days(w, b, summer, 2.0); ok(a["grow"] < b["grow"] * 0.5 and a["grow"] > 0.0, "out of season is slow")
	a = plot("tomato"); days(w, a, winter, 1.0); ok(a["dead"], "frost kills"); a = plot("tomato"); a["cover"] = true; days(w, a, winter, 3.0); ok(not a["dead"] and a["grow"] > 0.3, "but not under plastic %.2f" % a["grow"]); a = plot("spinach"); days(w, a, winter, 2.0); ok(not a["dead"] and a["grow"] > 0.4, "spinach does not mind")
	a = plot("carrot"); a["cover"] = true; days(w, a, summer, 6.0, false); ok(a["dead"] or a["wet"] <= 0.0 and a["vigor"] < 0.3, "forgotten under plastic, it dries up"); print(Farm.word(a), Farm.state(a, 1))
	# 벌레와 새
	var bugs := 0; var birds := 0; var kept := 0
	for i in 40:
		a = plot("pumpkin"); a["crow"] = true; var from := summer * D + 1.0 - fmod(summer * D, D); a["at"] = summer * D; for q in 12: a["wet"] = 1.0; Farm.grow(w, Vector2i(i, 7), a, summer * D + (q + 1) * D * 0.25); if a["pest"] > 0.0: bugs += 1; break
		for crow in [false, true]:
			b = plot("potato"); b["grow"] = 1.0; b["ready"] = 5; b["crow"] = crow; b["at"] = summer * D; Farm.grow(w, Vector2i(i, 9), b, (summer + 3) * D)
			if crow: kept += int(b["ready"]) if not b["dead"] else 0
			else: birds += 5 - int(b["ready"])
	ok(bugs > 6 and bugs < 34, "bugs come to some: %d of 40" % bugs); ok(birds > 15 and kept == 200, "birds take %d, the scarecrow keeps %d" % [birds, kept])
	a = plot("carrot"); a["pest"] = 0.5; a["at"] = summer * D; Farm.grow(w, Vector2i(5, 5), a, (summer + 0.4) * D, true); ok(a["pest"] == 0.0, "hens eat them")
	a = plot("strawberry"); for i in 3: a["grow"] = 1.0; a["ready"] = 1; Farm.spent(a); ok(a["crop"] == "strawberry" and a["grow"] < 1.0, "bears again")
	a["grow"] = 1.0; a["ready"] = 1; Farm.spent(a); ok(a["crop"] == "", "until it does not")
	# 가까이서 셈하나 멀리서 한 번에 셈하나 같아요
	a = plot("wheat"); b = plot("wheat"); a["at"] = 200 * D; b["at"] = 200 * D; for i in 36: Farm.grow(w, Vector2i(3, 3), a, 200 * D + (i + 1) * 600.0)
	Farm.grow(w, Vector2i(3, 3), b, 200 * D + 36 * 600.0); ok(absf(a["grow"] - b["grow"]) < 0.001 and absf(a["wet"] - b["wet"]) < 0.001, "same near or far")
func act(q, p, word: String) -> String:
	q.text()
	for i in q.acts.size():
		if String(q.acts[i][0]).begins_with(word):
			var said: String = q.pressed(i + 1, false)
			if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
			return said
	return "없음"
func hands(m) -> void:
	var p = await stock(m); var w = m.world; m.cycle.day = when(0); m.cycle._process(0.0); var o := field(m) + Vector2i(1, 1); p.god = true
	for i in 6: for j in 5: w.set_tile(o + Vector2i(i, j), ",")
	make(m, "P", o + Vector2i(2, 1), Vector2i.DOWN); var c := o + Vector2i(2, 2); ok(w.facilities.get(c, {}).get("crop", "x") == "", "a plot outside any safe zone")
	w.place_facility(c + Vector2i(1, 0), "P"); p.position = w.center_of(c + Vector2i.UP); p.near_kind = "P"; p.near_cell = c; p.stuff = {}; p.planks = 9; var q = Farm.ask(m.home, c); m.open_ask(q); print(q.text())
	ok(act(q, p, "씨 뿌리기").contains("없다"), "no seeds"); p.stuff = {"seed_radish": 1, "seed_corn": 2, "rawwater": 1, "compost": 1, "soap": 1, "vinyl": 1, "wire": 1}; p.bandages = 1
	act(q, p, "씨 뿌리기"); print(q.text()); ok(q.sowing and q.text().contains("철이 아니다"), "tells the season"); act(q, p, "무"); var f: Dictionary = w.facilities[c]; ok(f["crop"] == "radish" and not p.stuff.has("seed_radish"), "sown")
	f["wet"] = 0.0; act(q, p, "물 주기"); ok(f["wet"] == 1.0 and p.stuff.get("bottle", 0) == 1, "a bottle of water"); f["wet"] = 0.1; ok(act(q, p, "물 주기").contains("없다"), "no more water")
	act(q, p, "거름"); ok(f["feed"] == 1.0, "compost"); f["pest"] = 0.6; print(q.text()); act(q, p, "벌레"); ok(f["pest"] == 0.0 and f["safe"] > w.now + D * 2.0, "soap keeps bugs off")
	act(q, p, "비닐 덮기"); ok(f["cover"] and not p.stuff.has("vinyl"), "covered"); act(q, p, "허수아비"); ok(f["crow"], "a scarecrow"); act(q, p, "비닐 걷기"); ok(not f["cover"] and p.stuff["vinyl"] == 1, "and uncovered")
	# 물뿌리개는 빗물통에서
	w.place_facility(c + Vector2i(3, 1), "V"); w.facilities[c + Vector2i(3, 1)]["water"] = 9.0; p.stuff["wateringcan"] = 1; f["wet"] = 0.1; w.facilities[c + Vector2i(1, 0)]["wet"] = 0.1; act(q, p, "물 주기")
	ok(f["wet"] == 1.0 and w.facilities[c + Vector2i(1, 0)]["wet"] == 1.0 and w.facilities[c + Vector2i(3, 1)]["water"] < 7.2, "waters both from the barrel")
	f["grow"] = 1.0; f["ready"] = 3; act(q, p, "거두기"); ok(p.stuff.get("veg", 0) >= 3 and f["crop"] == "", "reaped %s: %s" % [p.stuff, heard]); f["crop"] = "corn"; act(q, p, "뽑아내기"); ok(f["crop"] == "", "pulled out")
	Farm.sow(f, "corn"); f["grow"] = 0.5; f["cover"] = true; var s = w._sector_at(c); var back = Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); var g: Dictionary = back.extra["facilities"].get(c, {}); ok(g.get("crop", "") == "corn" and is_equal_approx(g["grow"], 0.5) and g["cover"] == true and g["ready"] is int, "written down %s" % g)
	Farm.drown(f); ok(f["dead"], "a flood ruins it")
	# 요리와 퇴비
	w.place_facility(c + Vector2i(-2, 0), "C"); w.facilities[c + Vector2i(-2, 0)]["heat"] = 9; p.near_kind = "C"; p.near_cell = c + Vector2i(-2, 0); q = m.home.cook_ask(p.near_cell); m.open_ask(q); p.stuff = {"potato": 1, "corn": 2, "pumpkin": 1, "water": 2}; q.turned(1); print(q.text())
	for i in 3: q.pressed(i + 1, false); p._chore["t"] = 999.0; p._work_chore(0.01)
	ok(p.stuff.get("bakedpotato", 0) == 1 and p.stuff.get("boiledcorn", 0) == 2 and p.stuff.get("porridge", 0) == 2, "cooked %s" % p.stuff)
	for id in ["bakedpotato", "boiledcorn", "porridge", "wateringcan", "compost", "fertilizer", "vinyl"]: ok(Figure.has(id) or not Art.ready(), "icon " + id)
	var rng := RandomNumberGenerator.new(); rng.seed = 3; var seen := {}
	for i in 600: rng.randf(); for k in Items.add_loot({}, rng, ["goods", "planks", "kitchen"][i % 3], 0.2): seen[k] = 1
	ok(Farm.CROPS.keys().all(func(x): return seen.has("seed_" + x)) and seen.has("wateringcan") and seen.has("vinyl"), "all found somewhere")
## 주민이 돌보는 밭
func folk(m) -> void:
	await bare(m); var w = m.world; var b = m.base; var o := field(m) + Vector2i(1, 1); var bed := o + Vector2i(3, 0)
	for f in w.facilities.keys(): w.remove_facility(f)
	w.place_facility(o, "P"); w.place_facility(bed, "D"); w.set_resident(bed, "민준"); var s := when(0); var r := {}; w.facilities[o]["at"] = s * D
	var fed := 0; for i in 12: r = {}; b._grow_and_eat(w.facilities.keys(), 0, r, (s + i + 1) * D); fed += 0 if w.facilities[bed]["hungry"] else 1
	ok(w.facilities[o]["crop"] == "radish" or w.facilities[o]["ready"] > 0, "sown by the resident"); ok(fed >= 8, "one plot feeds one most days: %d of 12" % fed)
	Farm.clear(w.facilities[o]); r = {}; b._grow_and_eat(w.facilities.keys(), 3, r, (when(3) + 1) * D); ok(w.facilities[bed]["hungry"] and w.facilities[o]["crop"] == "", "nothing in winter")
	w.place_facility(o + Vector2i(1, 2), "N"); w.facilities[o + Vector2i(1, 2)]["items"] = {"potato": 1}; b._grow_and_eat(w.facilities.keys(), 3, r, (when(3) + 2) * D); ok(not w.facilities[bed]["hungry"] and w.facilities[o + Vector2i(1, 2)]["items"].is_empty(), "eats from the store box")
