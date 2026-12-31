extends "res://tests/indoors.gd"
## 낚시터: 잔교, 낚시 자리, 통발 (carpentry.gd, fixture.gd, homestead.gd)
func pond(m) -> Vector2i:
	var w = m.world; var o: Vector2i = field(m) + Vector2i(1, 1)
	for y in range(0, 7): for x in range(3, 10): w.set_tile(o + Vector2i(x, y), "~")
	return o
func jetty(m) -> void:
	var p = await gear(m); p.stuff.merge({"log": 20, "rod": 2, "wire": 9, "rope": 9, "rotten": 5, "nails": 90}, true); p.planks = 60; var w = m.world; var o := pond(m); var R := Vector2i.RIGHT
	make(m, "c:pier", o + Vector2i(0, 3), R); ok(heard.contains("물 위"), "not on grass: " + heard)
	for i in 4: make(m, "c:pier", o + Vector2i(2 + i, 3), R)
	var end := o + Vector2i(6, 3); ok(range(4).all(func(i: int) -> bool: return w.slabs.get(o + Vector2i(3 + i, 3), {}).get("pier", false) and w.walkable(o + Vector2i(3 + i, 3), 0)), "four planks out: %s %s" % [w.slabs.get(end, {}), heard])
	var logs: int = p.stuff["log"]; ok(logs == 16, "logs %d" % logs)
	make(m, "u:fishseat", o + Vector2i(5, 3), R); ok(Fixture.at(w, end).get("kind", "") == "fishseat", "a seat at the end: " + heard); ok(p.stuff.get("rod", 0) == 1, "the rod stays there")
	make(m, "u:fishseat", o, Vector2i.LEFT); ok(heard.contains("물에"), "not in the field: " + heard); ok(Fixture.fishy(w, end) < Fixture.fishy(w, o + Vector2i(2, 1)), "better at the end: %.2f %.2f" % [Fixture.fishy(w, end), Fixture.fishy(w, o + Vector2i(2, 1))])
	p.stuff.erase("rod"); p.stuff["fish"] = 0; p.position = w.center_of(o + Vector2i(5, 3)); p.facing = R; p.near_kind = "U"; p.near_cell = end; p.vit.stress = 50.0; Fixture.use(m, p); ok(p.busy_hands() or p.building, "sits down to fish: " + heard); p._chore = {}; p.building = false
	make(m, "u:creel", o + Vector2i(4, 3), Vector2i.DOWN); var c := o + Vector2i(4, 4)
	ok(Fixture.at(w, c).get("kind", "") == "creel" and w.tile_at(c) == "U", "a creel in the water: " + heard); make(m, "u:creel", o, R); ok(heard.contains("물 위"), heard)
	if not w.facilities.has(c): return
	var f: Dictionary = w.facilities[c]; f["at"] = w.now; ok(Fixture.caught(w, f) == 0, "empty at first"); f["at"] = w.now - Fixture.HAUL * 2.1; var slow := Fixture.caught(w, f); f["on"] = true; ok(slow >= 1 and Fixture.caught(w, f) > slow, "bait doubles it: %d %d" % [slow, Fixture.caught(w, f)])
	f["at"] = w.now - 1e6; ok(Fixture.caught(w, f) == Fixture.FULL, "never more than it holds")
	var s = w._sector_at(c); var back := Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["own"]["slabs"].get(end, {}).get("pier", false), "the jetty is written down")
	p.stuff["fish"] = 0; Fixture.take(p, c); if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
	ok(w.tile_at(c) == "~" and not w.facilities.has(c), "lifted out: " + w.tile_at(c))
## 앉아서 낚고, 통발을 건지고, 뜯으면 물로 돌아와요
func haul(m) -> void:
	var p = await gear(m); p.stuff.merge({"rotten": 5, "fish": 0}, true); var w = m.world; m.cycle.set_process(false); var o := pond(m); var R := Vector2i.RIGHT; var c := o + Vector2i(3, 3)
	Fixture.put(w, c, "creel"); var f: Dictionary = w.facilities[c]; f["at"] = w.now - 1e6; p.position = w.center_of(o + Vector2i(2, 3)); p.facing = R; p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); await rest(240)
	ok(p.stuff.get("fish", 0) == Fixture.FULL and f["on"] and p.stuff["rotten"] == 4, "hauled up %d, baited %s: %s" % [p.stuff.get("fish", 0), f["on"], heard]); ok(Fixture.caught(w, f) == 0, "starts over")
	Carpentry.lay(w, o + Vector2i(3, 1), "floor", 0, "wood"); w.slabs[o + Vector2i(3, 1)]["pier"] = true; Carpentry.strip(w, o + Vector2i(3, 1), "floor")
	ok(w.tile_at(o + Vector2i(3, 1)) == "~", "water again: " + w.tile_at(o + Vector2i(3, 1)))
