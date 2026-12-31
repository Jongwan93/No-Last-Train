extends "res://tests/indoors.gd"
## 지하실과 땅굴, 비상구 (cellar.gd)
## 밑에 아무 굴도 없는 구역의 풀밭
func bedrock(m) -> Vector2i:
	var w = m.world; var k: Vector2i = w.sector_key(w.cell_of(m.player.position)); var best := k; var far := 99.0
	for y in range(-8, 9): for x in range(-8, 9):
		var q := k + Vector2i(x, y); var free := true
		for dy in range(-1, 2): for dx in range(-1, 2): if w.plan.can_make(Subway.down(q + Vector2i(dx, dy))): free = false
		if free and w.plan.has(q) and w.plan.kind_at(q) != Region.WILD and Vector2(x, y).length() < far: far = Vector2(x, y).length(); best = q
	m.player.position = w.center_of(best * 64 + Vector2i(20, 24)); w.focus(m.player.position); for y in range(16, 36): for x in range(14, 44): w.set_tile(best * 64 + Vector2i(x, y), ",")
	return best * 64 + Vector2i(20, 20)
func done(m) -> void:
	if m.player.working(): m.player._chore["t"] = 999.0; m.player._work_chore(0.01)
	m.player.building = false
func cellar(m) -> void:
	var p = await gear(m); p.stuff.merge({"rope": 9, "nails": 90}, true); p.planks = 90; var w = m.world; m.cycle.set_process(false); w.mains = false; var o := bedrock(m); for z in m.zombies.get_children(): z.free()
	var at := Vector2i(clampi(o.x & 63, 14, 44), clampi(o.y & 63, 14, 44)) + Vector2i(o.x & ~63, o.y & ~63); w.focus(w.center_of(at))
	for y in range(-2, 5): for x in range(-2, 14): w.set_tile(at + Vector2i(x, y), ",")
	p.weapons.erase("shovel"); p.weapons.erase("pickaxe"); make(m, "u:hatch", at, Vector2i.RIGHT); ok(heard.contains("삽"), "needs a shovel: " + heard); p.weapons["shovel"] = 100; p.equipped = "shovel"
	var key: Vector2i = w.sector_key(at); ok(Cellar.deep(Cellar.under(at)) and w.sector_key(Cellar.under(at)) == Subway.down(key), "right below"); make(m, "u:hatch", at, Vector2i.RIGHT); var c := at + Vector2i(1, 0); var low := Cellar.under(c)
	ok(Fixture.at(w, c).get("kind", "") == "hatch" and Fixture.at(w, low).get("kind", "") == "rungs", "a hatch and a ladder: " + heard); if not w.facilities.has(low): return
	ok(w.tile_at(low + Vector2i(1, 1)) == "f" and w.tile_at(low + Vector2i(2, 0)) == "w", "a room of rock"); ok(p.stuff.get("clay", 0) >= 6, "clay from the hole")
	p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); done(m); ok(w.deep and p.position.y < 0.0 and w.cell_of(p.position).distance_to(low) < 2.0, "climbed down: %s" % heard); ok(w.is_loaded(key) or w._twin == key or Cellar.twin_of(w, w.cell_of(p.position)) == key, "the house above stays")
	ok(w.zone_of(w.cell_of(p.position)) >= 0, "a safe place"); ok(w.place_name(p.position) == "지하실" or w.plan.rails.has(key) or w.plan.sewers.has(key), w.place_name(p.position))
	p.planks = 3; p.position = w.center_of(low + Vector2i(1, 0)); p.facing = Vector2i.RIGHT; ok(Cellar.face(p) == low + Vector2i(2, 0), "a wall to dig"); for i in 3: p.stamina = 100.0; p.position = w.center_of(low + Vector2i(1 + i, 0)); Cellar.dig(p); done(m)
	ok(w.tile_at(low + Vector2i(4, 0)) == "f" and p.planks == 0, "three steps of tunnel"); p.stamina = 100.0; p.position = w.center_of(low + Vector2i(4, 0)); Cellar.dig(p); ok(heard.contains("판자"), "props needed: " + heard)
	p.planks = 9; make(m, "u:shaft", low + Vector2i(3, 0), Vector2i.RIGHT); var out := Cellar.above(low + Vector2i(4, 0)); ok(Fixture.at(w, out).get("kind", "") == "hatch" and w.facilities[out]["tag"] == ("hidden" if w.roof_of(out) == 0 else ""), "a hidden way out: " + heard)
	make(m, "u:candles", low + Vector2i(0, 1), Vector2i.LEFT); var spots: Array[Array] = []; Cellar.lights(w, spots, 1.0); ok(spots.size() >= 2, "%d lights" % spots.size())
	p.near_kind = "U"; p.near_cell = low + Vector2i(4, 0); Fixture.use(m, p); done(m); ok(not w.deep and w.cell_of(p.position).distance_to(out) < 2.0, "out in the grass: %s" % w.cell_of(p.position))
	ok(w.to_save()["cellars"].has([key.x, key.y]) or w.plan.rails.has(key) or w.plan.sewers.has(key), "remembered"); p.near_kind = "U"; p.near_cell = c; w.focus(w.center_of(c)); Fixture.take(p, c); ok(not w.facilities.has(c) and not w.facilities.has(low) and w.tile_at(low) == "f", "the hatch comes off, the hole stays")
	var s = w._ensure(Subway.down(key)); var back := Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.tiles[((low.y & 63)) * 64 + (low.x & 63) + 2] == "f" and back.paving[(low.y & 63) * 64 + (low.x & 63) + 2] == Subway.DIRT, "the tunnel is written down")
## 저장하고 다시 열어도 지하실에 있어요
func reopen(m) -> void:
	var p = await gear(m); p.stuff.merge({"rope": 9, "nails": 90}, true); p.planks = 90; var w = m.world; var o := bedrock(m); var at := Vector2i(clampi(o.x & 63, 14, 44), clampi(o.y & 63, 14, 44)) + Vector2i(o.x & ~63, o.y & ~63); w.focus(w.center_of(at)); for x in 3: w.set_tile(at + Vector2i(x, 0), ",")
	p.weapons["shovel"] = 100; make(m, "u:hatch", at, Vector2i.RIGHT); var low := Cellar.under(at + Vector2i(1, 0)); if not w.facilities.has(low): ok(false, heard); return
	Cellar.climb(m, p, at + Vector2i(1, 0)); await rest(30); ok(w.deep, "below"); var data: Dictionary = JSON.parse_string(JSON.stringify(w.to_save())); w.from_save(data); ok(w.plan.can_make(w.sector_key(low)), "can be made again"); w.focus(w.center_of(low)); await rest(10)
	ok(w.tile_at(low + Vector2i(1, 0)) == "f" and Fixture.at(w, low).get("kind", "") == "rungs", "still there: %s" % w.tile_at(low + Vector2i(1, 0)))
