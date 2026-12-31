extends "res://tests/indoors.gd"
## 해자, 도개교, 저절로 열리는 차고 셔터 (moat.gd)
func finish(m) -> void:
	if m.player.working(): m.player._chore["t"] = 999.0; m.player._work_chore(0.01)
	m.player.building = false
func dig(m, at: Vector2i, dir: Vector2i, id := "c:moat") -> void:
	m.player.stamina = 100.0; make(m, id, at, dir); finish(m)
func moat(m) -> void:
	var p = await gear(m); var w = m.world; m.cycle.set_process(false); for z in m.zombies.get_children(): z.free()
	p.stuff.merge({"rope": 9, "nails": 90}, true); p.planks = 60; p.stuff["log"] = 9; p.stuff["clay"] = 0; var o := field(m) + Vector2i(1, 2)
	for y in range(-2, 8): for x in range(-1, 8): w.set_tile(o + Vector2i(x, y), ",")
	p.weapons.erase("shovel"); p.weapons.erase("pickaxe"); dig(m, o, Vector2i.DOWN); ok(heard.contains("삽"), "needs a shovel: " + heard); p.weapons["shovel"] = 100
	dig(m, o, Vector2i.DOWN); var a := o + Vector2i(0, 1); ok(Moat.wet(w, a) and p.stuff["clay"] == 2, "a hole full of water: " + heard)
	ok(w.depth_at(w.center_of(a)) == Moat.DEPTH and w.mire(w.center_of(a)) == Moat.MIRE and w.mire(w.center_of(o)) == 1.0, "slow going"); ok(w.walkable(a, 0) and w.can_stand(w.center_of(a), 10.0, 0), "but they can walk in")
	dig(m, o, Vector2i.DOWN); ok(not Moat.wet(w, a) and p.stuff.get("clay", 0) == 0 and not w.slabs.has(a), "filled in again: " + heard)
	for y in [1, 2]: for x in range(-1, 8): w.slabs[o + Vector2i(x, y)] = {"moat": true}
	dig(m, o, Vector2i.LEFT, "c:bridge"); ok(heard.contains("해자"), heard); var planks: int = p.planks; dig(m, o, Vector2i.DOWN, "c:bridge"); var e := Carpentry.key(o, Vector2i.DOWN)
	ok(w.built.get(e, {}).get("id", "") == "draw" and int(w.built[e]["n"]) == 2 and p.planks < planks, "a bridge over two: " + heard); if not w.built.has(e): return
	ok(not Moat.wet(w, a) and w.mire(w.center_of(a)) == 1.0 and not w.barred(o, Vector2i.DOWN), "dry feet"); ok(Moat.wet(w, a + Vector2i.RIGHT), "still wet beside it")
	p.position = w.center_of(o); p.facing = Vector2i.DOWN; ok(Moat.hint(p).contains("올리기"), Moat.hint(p)); ok(Moat.use(p), "at the winch"); finish(m)
	ok(w.built[e]["up"] and w.barred(o, Vector2i.DOWN) and Moat.wet(w, a), "drawn up: " + heard); ok(not w.can_stand(Carpentry.middle(e), 10.0, 0), "nobody squeezes by")
	var s = w._sector_at(o); var back := Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra.has("own") and JSON.stringify(back.extra["own"]).contains("moat"), "written down")
	p.position = w.center_of(o); p.facing = Vector2i.DOWN; Moat.use(p); finish(m); ok(not w.built[e]["up"] and not Moat.wet(w, a), "down again"); Carpentry.pull(w, e, false); ok(Moat.wet(w, a) and not w.barred(o, Vector2i.DOWN), "gone without a trace")
	var z = m._spawn_zombie_at(w.center_of(a), "") if m.has_method("_spawn_zombie_at") else null
	if z != null: z.free()
	p.position = w.center_of(a); ok(m.home.water_near() == "river", "water to scoop"); ok(m.home.fish().contains("해자"), "no fish")
func garage(m) -> void:
	var p = await gear(m); var w = m.world; m.cycle.set_process(false); for z in m.zombies.get_children(): z.free()
	p.stuff.merge({"nails": 90}, true); var o := field(m) + Vector2i(1, 1); for y in range(-2, 9): for x in range(-1, 8): w.set_tile(o + Vector2i(x, y), ",")
	lodge(w, o, 4); for x in [1, 2]: Carpentry.pull(w, Carpentry.key(o + Vector2i(x, 3), Vector2i.DOWN), false)
	for x in [1, 2]: dig(m, o + Vector2i(x, 3), Vector2i.DOWN, "c:shutter")
	var e := Carpentry.key(o + Vector2i(1, 3), Vector2i.DOWN); ok(w.built.get(e, {}).get("id", "") == "shutter", "a shutter: " + heard); if not w.built.has(e): return
	var at: Vector2i = w.built[e]["at"]; ok(w.tile_at(at) == "d" and w.barred(o + Vector2i(1, 3), Vector2i.DOWN), "shut"); p.position = w.center_of(o + Vector2i(1, 3)); p.facing = Vector2i.DOWN; ok(Doors.why_not(p, "bar").contains("셔터"), Doors.why_not(p, "bar"))
	var out: Vector2 = Carpentry.middle(e) + Vector2(32, 170); var car = m._make_vehicle({"id": "g1", "kind": "car", "x": out.x, "y": out.y, "dir": -PI / 2, "fuel": 100.0, "hp": 300.0})
	w.mains = false; p.position = out; p.near_vehicle = car; ok(p.use_vehicle(), "at the wheel"); await rest(40); ok(w.tile_at(at) == "d", "no power, no luck")
	w.mains = true; await rest(60); ok(w.tile_at(at) == "o", "it rolls up for the car"); var through := true
	for i in 9:
		var q: Vector2 = out + Vector2(0, -i * 28.0)
		through = through and car.fits(q)
	ok(through, "the car fits through both"); ok(p.dismount(), "out"); car.queue_free(); await rest(20); p.position = w.center_of(o + Vector2i(1, 6)); await rest(170); ok(w.tile_at(at) == "d", "and down behind it")
	ok(w.toggle_door(at) and w.tile_at(at) == "o", "by hand"); await rest(170); ok(w.tile_at(at) == "o", "left the way I left it")
	for n in ["shutter", "moat", "bridge"]:
		for pic in BuildPanel.pics("c:" + n): ok(Art.has(pic), "picture " + pic)
