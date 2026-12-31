extends "res://tests/farmer.gd"
## 숲 생활 (woods.gd): 발자국, 가죽, 채집, 모닥불과 천막
func finish(p) -> void:
	if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
func tracks(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m); p.god = true; m.wildlife.auto = false
	for i in 9: for j in 9: w.set_tile(o + Vector2i(i - 1, j - 1), ",")
	var a = m.wildlife.make("deer", w.center_of(o), 77, {}); a.set_process(false); w.tracks.clear()
	for i in 30: a._moved(a.position + Vector2(8, 0), Vector2.RIGHT, 60.0)
	ok(w.tracks.size() >= 9 and w.tracks.size() <= 14 and not w.tracks[0][6], "%d prints on grass" % w.tracks.size()); var n: int = w.tracks.size()
	p.position = w.tracks[2][0]; p.level = 0; var said: String = m.woods.read(p); print(said); ok(said.begins_with("사슴 발자국이다") and said.contains("오른쪽 아래로"), "read: " + said); ok(m.woods.read(p) == "", "once is enough")
	for j in 9: for i in 9: w.set_tile(o + Vector2i(i - 1, j - 1), ".")
	for i in 20: a._moved(a.position - Vector2(8, 0), Vector2.LEFT, 60.0)
	ok(w.tracks.size() == n, "none on the pavement"); a.health = a.max_health * 0.5
	for i in 20: a._moved(a.position + Vector2(8, 0), Vector2.RIGHT, 60.0)
	ok(w.tracks.size() > n and w.tracks[-1][6] and a.health < a.max_health * 0.5, "but blood shows"); m.woods._told.clear(); p.position = w.tracks[-1][0]; ok(m.woods.read(p).contains("핏방울"), "and tells")
	for i in 9000: if a.state != Animal.State.DEAD: a._moved(a.position + Vector2(8 if i / 20 % 2 else -8, 0), Vector2.RIGHT, 60.0)
	ok(a.state == Animal.State.DEAD, "it bleeds out in the end"); ok(w.tracks.size() <= Woods.MOST, "not without end: %d" % w.tracks.size())
	for i in 24: for j in 24: w.set_tile(o + Vector2i(i - 14, j - 8), ",")          # 어느 쪽에서 오든 흙을 밟게 넓게 깔아요
	var b = m.wildlife.make("gorani", w.center_of(o + Vector2i(7, 7)), 78, {}); w.tracks.clear(); var herd: Array[Animal] = [b]; Woods.trail(w, b.position - Vector2(700, 100), herd)
	ok(w.tracks.size() > 3, "a trail leads to them: %d" % w.tracks.size()); if w.tracks.size() > 1: ok(w.tracks[-1][0].distance_to(b.position) < w.tracks[0][0].distance_to(b.position) and w.tracks[-1][3] > w.tracks[0][3], "fresher as it nears")
	w.now += 99999.0; m.woods.tick(0.5); ok(w.tracks.is_empty(), "gone in time")
	for k in Animal.KINDS: ok(Woods.skin(k, false)[0] in ["", "feather"], k + " needs a blade")
func hides(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; p.stuff = {}; p.weapons = {"fists": 0, "knife": 100}; m.wildlife.auto = false
	for k in Woods.HIDES: ok(Items.LIST.has(Woods.HIDES[k][0]) and Animal.KINDS.has(k), k)
	var a = m.wildlife.make("deer", p.position + Vector2(20, 0), 5, {}); a.hurt(9999.0); p.carve(a); ok(p.stuff.get("rawhide", 0) == 2 and heard.contains("날가죽"), heard)
	a = m.wildlife.make("bear", p.position + Vector2(20, 0), 6, {}); a.hurt(9999.0); p.carve(a); ok(p.stuff.get("pelt", 0) == 3, heard); p.weapons.erase("knife"); a = m.wildlife.make("doe", p.position + Vector2(20, 0), 7, {}); a.hurt(9999.0); p.carve(a); ok(p.stuff["rawhide"] == 2, "no blade: " + heard); p.weapons["knife"] = 100
	# 말려서 옷으로
	var c := field(m) + Vector2i(1, 1); w.set_tile(c, "."); w.place_facility(c, "Y"); var q := Homestead.DryAsk.new(m.home, c); m.open_ask(q); print(q.text())
	for i in Homestead.KEEPING.size(): if Homestead.KEEPING[i]["make"] in ["leather", "fur"]: q.pressed(i + 1, false)
	ok(Homestead.KEEPING.size() < 9, "nine is for taking down"); for j in 40: w.now += 200.0
	q.pressed(9, false); ok(p.stuff.get("leather", 0) == 2 and p.stuff.get("fur", 0) == 1, "cured: %s" % p.stuff)
	p.stuff.merge({"leather": 30, "fur": 9, "rope": 2, "feather": 2, "nails": 9}, true); p.planks = 5
	for no in [true, false]:
		if not no: p.stuff["sewkit"] = 1
		for s in Bench.SEWN:
			var job: Dictionary = Bench.jobs(p)["wear"].filter(func(j): return j["icon"] == "a:" + s[0])[0]; var why := Bench.why_not(p, job, "", true); ok((why != "") == no, "%s: %s" % [job["name"], why])
			if not no: job["done"].call(""); ok(p.get_item("a:" + s[0]) > 0 or p.worn.values().has(s[0]), "made " + s[0])
	for id in ["furcoat", "furhat", "moccasins", "hidebag"]: ok(Figure.has("a:" + id) or not Art.ready(), "icon " + id); if Art.ready(): ok(Figure.at["layers"].has(id), "drawn on me " + id)
	p.worn = {}; var cold: float = p.warmth(); p.worn = {"body": "furcoat", "head": "furhat"}; ok(cold == 0.0 and p.warmth() == 1.0, "warm")
	for id in ["mushroom", "badcap", "greens", "herb", "berry", "acorn", "ginseng", "tent", "sewkit", "leather", "fur", "rawhide", "pelt", "feather", "poultice", "herbtea", "namul", "acornjelly", "roastmush"]: ok(Items.LIST.has(id) and (Figure.has(id) or not Art.ready()), "item " + id)
	p.wounds = {"r_arm": {"kind": "bite", "sev": 40.0, "bleed": 0.0, "band": true, "germ": 60.0}}; p.stuff["poultice"] = 1; ok(p.vit.use("poultice").contains("약초") and p.wounds["r_arm"]["germ"] < 20.0 and not p.stuff.has("poultice"), "poultice")
func forage(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; p.stuff = {}; var o := field(m); var s = w._sector_at(o)
	for t in Woods.GROWS: for g in t: for id in g: ok(Items.LIST.has(id) and Woods.PICK.has(id), id)
	var sum := {}; var spots := 0; w.test_map = false; var was: int = s.kind; s.kind = Region.WILD
	for y in 64: for x in 64: s.tiles[y * 64 + x] = "t" if (x * 7 + y * 13) % 11 == 0 else ","; s.roof[y * 64 + x] = 0
	for season in 4:
		w.season = season; s.wild_of = -1; var g := Woods.grown(w, s); print(season, " ", g.size()); spots += g.size(); ok(g.size() > (3 if season == 3 else 12) and g.size() < 80, "%d things in season %d" % [g.size(), season])
		for c in g: sum[g[c]] = sum.get(g[c], 0) + 1
		ok(Woods.grown(w, s) == g, "the same each time")
	print(sum); ok(sum.get("mushroom", 0) > 5 and sum.get("acorn", 0) > 3 and sum.get("ginseng", 0) < 6, "kinds")
	w.season = 2; s.wild_of = -1; var grown := Woods.grown(w, s); var c: Vector2i = grown.keys()[grown.size() / 2]; p.position = w.center_of(c); p.facing = Vector2i.DOWN; ok(Woods.hint(p).begins_with("E: "), Woods.hint(p))
	var id: String = grown[c]; ok(Woods.pick(p) and p.working(), "picking"); finish(p); ok(p.stuff.get(id, 0) > 0 and Woods.at(w, c) == "", "picked: " + heard); var d: Dictionary = JSON.parse_string(JSON.stringify(m.home.to_save())); w.picked = {}; ok(Woods.at(w, c) == id, "there again"); m.home.from_save(d); ok(Woods.at(w, c) == "", "written down")
	w.now += Woods.REGROW + 1.0; ok(Woods.at(w, c) == id, "grows back"); s.kind = was
	p.stuff = {"badcap": 1, "ginseng": 1}; p.hunger = 50.0; p.vit.guts = 0.0 if "guts" in p.vit else 0.0; p.tired = 80.0; m.home.eat("ginseng"); ok(p.tired < 45.0, "ginseng wakes me")
	p.stuff = {"mushroom": 4, "greens": 3, "acorn": 6, "herb": 2, "water": 3}; p.near_kind = "Q"
	var f := o + Vector2i(1, 1); w.set_tile(f, "."); w.place_facility(f, "Q"); w.facilities[f]["heat"] = 12; p.near_cell = f; var q = m.home.cook_ask(f); m.open_ask(q)
	for page in 3:
		print(q.text()); for i in q.dishes().size(): if q.dishes()[i]["name"] in ["버섯 굽기", "나물 무치기", "도토리묵 쑤기", "약초 달이기"]: q.pressed(i + 1, false); finish(p)
		q.turned(1)
	ok(p.stuff.get("roastmush", 0) == 1 and p.stuff.get("namul", 0) == 1 and p.stuff.get("acornjelly", 0) == 2 and p.stuff.get("herbtea", 0) == 1, "cooked %s" % p.stuff)
func camp(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; var o := field(m); p.stuff = {"tent": 1}; p.planks = 9; m.wildlife.auto = false
	for i in 7: for j in 7: w.set_tile(o + Vector2i(i, j), ",")
	make(m, "Q", o + Vector2i(1, 1), Vector2i.DOWN); var c := o + Vector2i(1, 2); ok(w.facilities.get(c, {}).get("type", "") == "Q" and p.planks == 7, "a fire outdoors"); p.position = w.center_of(c + Vector2i.UP); p.facing = Vector2i.DOWN; p._look_around(); ok(p.near_kind == "Q", "near it")
	w.rain = 0.0; ok(Woods.feed(p, c).contains("라이터가 없다") and p.working(), "rubbing sticks"); finish(p); var f: Dictionary = w.facilities[c]; ok(f["heat"] == 4 and p.planks == 6, "lit"); ok(Woods.feed(p, c) == "" and f["heat"] == 8, "fed")
	p.chill = 50.0; p.wet = 60.0; m.woods.tick(0.5); ok(w.fireside, "warm by it"); for i in 20: p.vit.update(0.5)
	ok(p.chill < 45.0 and p.wet < 58.0, "thaws %.0f and dries %.0f" % [p.chill, p.wet]); var boar = m.wildlife.make("boar", w.center_of(c) + Vector2(120, 0), 9, {}); boar._angry = 0.0; m.woods.tick(0.5); ok(boar.state == Animal.State.FLEE, "a boar shies from it"); boar.queue_free()
	w.now += Woods.BURN * 5.5; m.woods.tick(0.5); ok(f["heat"] == 3, "burns down: %s" % f["heat"]); w.now += 9999.0; m.woods.tick(0.5); ok(f["heat"] == 0 and not w.fireside, "out"); w.rain = 1.0; ok(Woods.feed(p, c).contains("젖어서"), "not in the rain"); p.stuff["lighter"] = 1; Woods.feed(p, c); finish(p); ok(f["heat"] == 4, "with a lighter it is"); w.rain = 0.0
	make(m, "I", o + Vector2i(4, 2), Vector2i.DOWN); var t := o + Vector2i(4, 3); ok(w.facilities.get(t, {}).get("type", "") == "I" and not p.stuff.has("tent"), "a tent"); ok(not w.walkable(t, 0), "in the way")
	p.position = w.center_of(t + Vector2i.UP); p.tired = 90.0; p.hunger = 0.0; p.wounds = {}; p._look_around(); ok(p.near_kind == "I", "at the flap"); m._lie_down(p.near_cell); ok(p.asleep and p.sheltered() and Woods.tented(p) and is_equal_approx(m.sleep._soft, Woods.TENT), "asleep inside"); m.sleep.wake(""); ok(not p.sheltered(), "and out again")
	var s = w._sector_at(t); var back = Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["facilities"].get(t, {}).get("type", "") == "I" and int(back.extra["facilities"][c]["heat"]) == 4, "written down")
	p.near_kind = "I"; p.near_cell = t; p.dismantle(); ok(p.stuff.get("tent", 0) == 1 and not w.facilities.has(t), "packed: " + heard); p.near_kind = "Q"; p.near_cell = c; p.dismantle(); ok(not w.facilities.has(c), heard)
	if Art.ready(): for id in ["o_tent/0", "o_tent/3", "o_fire0/0", "o_fire1/0", "o_mushroom/1", "o_ginseng/0"]: ok(Art.has(id), "drawn " + id)
