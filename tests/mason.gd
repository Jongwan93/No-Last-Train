extends "res://tests/builder.gd"
## 재료별 집: 통나무, 벽돌, 콘크리트. 재료 캐기, 가마, 곁의 보관함에서 꺼내 쓰기, 불 (carpentry.gd, masonry.gd, fixture.gd)
func rich(m) -> Node:
	var p = await stock(m); p.stuff.merge({"log": 60, "brick": 200, "mortar": 90, "rebar": 40, "rooftile": 80, "sand": 40, "clay": 60, "trowel": 1}, true); return p
func kinds(m) -> void:
	var p = await rich(m); var w = m.world; var o := field(m) + Vector2i(1, 1); var last := 0.0; var i := 0
	for mat in ["wood", "log", "brick", "con"]:
		var tail: String = "" if mat == "wood" else "." + mat; var a := o + Vector2i(0, i); i += 1; make(m, "c:wall" + tail, a, Vector2i.RIGHT); var e := Carpentry.key(a, Vector2i.RIGHT)
		ok(w.built.has(e) and w.built[e]["hp"] > last and Carpentry.mat_of(w.built[e]) == mat, "%s stands: %s" % [Carpentry.name_of(w, e) if w.built.has(e) else heard, w.built.get(e)]); last = w.built[e]["hp"] if w.built.has(e) else 0.0
		for b in Carpentry.ALL:
			if Carpentry.cut(b["id"])[1] == mat: for k in b["cost"]: if not (k in ["plank", "scrap", "part"] or Items.LIST.has(k) and Figure.has(k)): ok(false, "%s needs %s" % [b["id"], k])
			for n in BuildPanel.pics(b["id"]): if Art.ready() and not Art.has(n): ok(false, "no picture %s" % n)
	p.stuff.erase("trowel"); make(m, "c:wall.brick", o + Vector2i(0, 5), Vector2i.RIGHT); ok(heard.contains("흙손"), "needs a trowel: " + heard); p.stuff["trowel"] = 1
	# 그 자리에서 다른 재료로
	var e := Carpentry.key(o, Vector2i.RIGHT); make(m, "c:wall.con", o, Vector2i.RIGHT); ok(Carpentry.mat_of(w.built[e]) == "con" and w.built[e]["hp"] == Carpentry.max_hp(w.built[e]), "wood gives way to concrete")
	make(m, "c:door.brick", o, Vector2i.RIGHT); ok(w.built[e]["id"] == "door" and w.barred(o, Vector2i.RIGHT), "a wall becomes a door"); make(m, "c:wall.brick", o, Vector2i.RIGHT); ok(w.built[e]["id"] == "wall" and w.barred(o, Vector2i.RIGHT) and w.door_on(o, Vector2i.RIGHT).x < 0, "and back again")
	Carpentry.hit(w, e, 300.0); var hp: float = w.built[e]["hp"]; var had: int = p.stuff["brick"]; make(m, "c:wall.brick", o, Vector2i.RIGHT); ok(w.built[e]["hp"] > hp and p.stuff["brick"] == had - 2, "mended with two bricks")
	make(m, "c:floor.brick", o + Vector2i(-1, 1), Vector2i.UP); ok(Carpentry.laid(w, o + Vector2i(-1, 0), "floor") == "brick", "a brick floor"); make(m, "c:floor.con", o + Vector2i(-1, 1), Vector2i.UP); ok(Carpentry.laid(w, o + Vector2i(-1, 0), "floor") == "con", "poured over"); make(m, "c:floor.con", o + Vector2i(-1, 1), Vector2i.UP); ok(Carpentry.laid(w, o + Vector2i(-1, 0), "floor") == "", "and lifted")
	# 저장
	var s = w._sector_at(o); var snap: Dictionary = JSON.parse_string(JSON.stringify(w._snapshot(s))); var back = Sector.from_snapshot(s.key, snap); ok(back.extra["own"]["walls"] == w.built, "written down with what it is made of")
## 불: 판자는 다 타고, 통나무는 한 번 버티고, 벽돌은 멀쩡해요
func fire(m) -> void:
	var p = await rich(m); var w = m.world; var o := field(m) + Vector2i(1, 1); var i := 0; var left := {}
	for mat in ["wood", "log", "brick", "con"]:
		var a := o + Vector2i(i * 2, 0); i += 1; Carpentry.lay(w, a, "floor", 0, "wood" if mat == "log" else mat); Carpentry.raise(w, a, Vector2i.UP, "wall", mat); Carpentry.burn(w, a); left[mat] = w.built.get(Carpentry.key(a, Vector2i.UP), {}).get("hp", 0.0)
		if mat in ["wood", "brick"]: ok(w.slabs.has(a) == (mat == "brick"), "floor of " + mat)
	ok(left["wood"] == 0.0 and left["log"] > 0.0 and left["log"] < 300.0 and left["brick"] == 240.0 * 3.4 and left["con"] == 240.0 * 5.5, "what the fire leaves: %s" % left)
	Carpentry.lay(w, o + Vector2i(0, 3), "floor"); Carpentry.lay(w, o + Vector2i(1, 3), "floor", 0, "con"); ok(m.fire.flam(o + Vector2i(0, 3)) > 0.2 and m.fire.flam(o + Vector2i(1, 3)) < 0.1, "a wooden floor catches, concrete does not")
## 삽으로 진흙을 파고, 가마에 굽고, 곁의 보관함에서 꺼내 쌓아요
func bake(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m) + Vector2i(1, 1); w.set_tile(o, "~"); w.set_tile(o + Vector2i(1, 0), ","); w.set_tile(o + Vector2i(1, 1), ":")
	p.planks = 0; p.scrap = 0; p.stuff = {}; p.position = w.center_of(o + Vector2i(2, 0)); p.facing = Vector2i.LEFT; ok(Masonry.dig(p).is_empty(), "nothing with bare hands"); p.weapons["shovel"] = 100; p.equipped = "shovel";
	ok(Masonry.hint(p).contains("진흙"), "clay by the water: " + Masonry.hint(p))
	ok(Masonry.use(p), "digging"); for i in 9: if p.working(): p.stamina = 100.0; p._chore["t"] = 999.0; p._work_chore(0.01)
	ok(p.stuff.get("clay", 0) == 16 and Masonry.dig(p).is_empty(), "four scoops and the bank is spent: %s" % p.stuff.get("clay", 0)); p.position = w.center_of(o + Vector2i(2, 1)); ok(Masonry.dig(p).get("item", "") == "sand", "sand on the beach")
	var kept := Masonry.write(w); Masonry.read(w, JSON.parse_string(JSON.stringify(kept))); ok(Masonry.taken(w, o + Vector2i(1, 0)) == 4, "remembered")
	p.planks = 400; p.scrap = 40 # 가마
	p.stuff["clay"] = 30; var at := o + Vector2i(3, 3); make(m, "u:kiln", at + Vector2i(0, 1), Vector2i.UP); ok(Fixture.at(w, at).get("kind", "") == "kiln", "a kiln: " + heard); p.position = w.center_of(at + Vector2i(0, 1)); p.facing = Vector2i.UP; p._look_around()
	ok(p.near_kind == "U" and Fixture.hint(p).contains("벽돌"), Fixture.hint(p)); Fixture.use(m, p); ok(m.ask != null and "벽돌" in m.ask.text(), "opens"); print(m.ask.text())
	ok(m.ask.pressed(1, false).contains("불이") and p.stuff["clay"] == 10 and p.planks == 398, "lit: %d clay %d planks" % [p.stuff["clay"], p.planks]); ok(Fixture.burning(w, Fixture.at(w, at)) and m.ask.pressed(9, false).contains("뜨거"), "still hot")
	var f: Dictionary = Homestead.parse(JSON.parse_string(JSON.stringify(Fixture.at(w, at)))); ok(f.keys() == Fixture.at(w, at).keys() and f["jobs"][0][0] == "brick" and absf(f["jobs"][0][2] - Fixture.at(w, at)["jobs"][0][2]) < 0.01, "saved as it was: %s" % f)
	w.now += 1000.0; ok(m.ask.pressed(9, false).contains("벽돌") and p.stuff.get("brick", 0) == 8, "eight bricks")
	# 보관함과 바닥 더미
	p.stuff["trowel"] = 1; p.stuff.erase("mortar"); w.place_facility(o + Vector2i(5, 1), "N"); w.facilities[o + Vector2i(5, 1)]["items"] = {"brick": 20, "mortar": 3}; w.drop_loot(o + Vector2i(4, 5), 0, {"brick": 5}); p.stuff["brick"] = 2
	p.position = w.center_of(o + Vector2i(4, 3)); ok(Masonry.have(p, "brick") == 27, "all within reach: %d" % Masonry.have(p, "brick")); make(m, "c:wall.brick", o + Vector2i(4, 3), Vector2i.RIGHT)
	ok(w.built.has(Carpentry.key(o + Vector2i(4, 3), Vector2i.RIGHT)) and p.stuff.get("brick", 0) == 0 and Masonry.have(p, "brick") == 21, "taken from the box: %s" % heard)
	p.position = w.center_of(at + Vector2i(0, 1)); p.facing = Vector2i.UP; p._look_around(); p.dismantle(); ok(not w.facilities.has(at), "kiln pulled down")
## 공사판의 더미와 불탄 마을의 벽
func piles(m) -> void:
	var p = await stock(m); var w = m.world; var c: Vector2i = w.cell_of(p.position) + Vector2i(0, -1); p.facing = Vector2i.UP; var s = w._sector_at(c)
	for id in Masonry.PILES:
		s.things[c] = {"id": id, "rot": 0, "under": "."}; s.set_tile(c, "J"); w.dug.clear(); p.weapons["shovel"] = 100; p.equipped = "shovel"; p.stuff = {}; p.planks = 0; p.scrap = 0
		ok(Masonry.use(p) and p.working(), "%s: %s" % [id, Masonry.hint(p)]); p.stamina = 100.0; if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01); p._chore = {}
		ok(p.get_item(Masonry.PILES[id][0]) == Masonry.PILES[id][1], "gives " + Masonry.PILES[id][0])
## 짓기 창: 모든 것이 어느 갈래엔가 있고, 고르면 바로 지어요
func panel(m) -> void:
	var p = await rich(m); m.build_open = true; await wait(0.2); var b: BuildPanel = m.hud.build; ok(b.visible, "open"); var seen := {}
	for k in b.cats():
		b.show_cat(k)
		for mat in Carpentry.MATS: b.mat = mat; for i in b.shown(): seen[i] = true
		await wait(0.1); ok(b._buttons.size() > 3, "%s: %d things" % [k, b.shown().size()])
	ok(seen.size() == p.build_list().size(), "nothing left out: %d of %d" % [seen.size(), p.build_list().size()])
	for one in p.build_list(): if Art.ready() and not String(one["id"]).begins_with("b:") and not BuildPanel.STAND.has(one["id"]) and not BuildPanel.pics(one["id"]).any(func(n): return Art.has(n)): ok(false, "no picture of " + one["id"])
	b.cat = "home"; b.mat = "brick"; b.pick(0); ok(p.building and p.build_list()[p.build_index]["id"] == "c:wall.brick" and m.build_open, "picked, and the window stays"); b.turn(1); ok(b.cat == "plan", "next page")
