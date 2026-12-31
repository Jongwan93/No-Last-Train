extends "res://tests/indoors.gd"
## 우물과 물탱크, 꼭지, 목욕, 벽난로 (plumbing.gd)
func water(m) -> void:
	var p = await gear(m); p.stuff.merge({"brick": 40, "mortar": 9, "rope": 5, "nails": 90, "bottle": 3}, true); p.planks = 60; p.scrap = 60; p.parts = 20; var w = m.world; m.cycle.set_process(false); w.mains = false; Era.id = "after"; var o := field(m) + Vector2i(1, 1); var R := Vector2i.RIGHT
	for y in 9: for x in 9: w.set_tile(o + Vector2i(x, y), ",")
	make(m, "u:well", o + Vector2i(0, 4), R); var c := o + Vector2i(1, 4); ok(Fixture.at(w, c).get("kind", "") == "well", "a well: " + heard); make(m, "u:tank", o + Vector2i(2, 6), R); var t := o + Vector2i(3, 6); ok(Fixture.at(w, t).get("kind", "") == "tank", "a tank: " + heard); if not w.facilities.has(t): return
	p.position = w.center_of(o + Vector2i(0, 4)); p.near_kind = "U"; p.near_cell = c; ok(m.home.water_near() == "well", "water at the well: " + m.home.water_near()); var ask = m.home.water_ask(); ask.world = w; ask.player = p; ok(ask.left() > 9 and ask.kind() == "rawwater", "it never runs dry"); ask.pressed(2, false); ok(p.stuff.get("rawwater", 0) == 3, "three bottles")
	var f: Dictionary = w.facilities[t]; f["n"] = 0.0; f["at"] = w.now; Fixture.tick(w, 100.0); ok(f["n"] < 1.0, "no pump without power"); w.mains = true; Fixture.tick(w, 100.0); ok(f["n"] > 4.0, "the pump lifts %.1f" % f["n"]); w.mains = false
	var tub := o + Vector2i(6, 6); w.set_furniture(tub, {"type": "bathtub", "rot": 0, "searched": true, "items": {}}); var own: int = m.home.pipe_left(tub); f["n"] = 40.0; m.home.tapped[m.home._tap_key(tub)] = 99; ok(m.home.pipe_left(tub) == 0 and m.home.tap_left(tub) == 40, "the tap runs from the tank: %d (own %d)" % [m.home.tap_left(tub), own])
	p.near_kind = ""; p.near_cell = Vector2i(-1, -1); p.near_furniture = tub; ask = m.home.water_ask(); ask.world = w; ask.player = p; ok(ask.from == "tap" and ask.tanked() and ask.kind() == "rawwater", "tank water"); ok(not ask.tub(), "cold: no fire, no power"); w.mains = true; ok(ask.tub() and ask.text().contains("목욕"), "hot with power")
	p.vit.dirt = 80.0; p.vit.stress = 60.0; p.chill = 50.0; p._chore = {}; p.building = false; ask.pressed(4, false); if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
	ok(p.vit.dirt == 0.0 and p.vit.stress < 20.0 and p.chill == 0.0, "a hot bath: " + heard); ok(int(f["n"]) == 40 - Plumbing.BATH, "used %d" % (40 - int(f["n"]))); ok(Plumbing.source(w, o + Vector2i(40, 6), true) == Fixture.NONE, "pipes only go so far")
func fire(m) -> void:
	var p = await gear(m); p.stuff.merge({"brick": 40, "mortar": 9, "log": 3}, true); var w = m.world; m.cycle.set_process(false); w.mains = false; w.fog = 0.0; var o := field(m) + Vector2i(1, 1); lodge(w, o, 4, "brick")
	make(m, "u:hearth", o + Vector2i(-2, 1), Vector2i.LEFT); ok(heard.contains("굴뚝"), "not outdoors: " + heard); make(m, "u:hearth", o + Vector2i(2, 1), Vector2i.UP); var c := o + Vector2i(2, 0); ok(Fixture.at(w, c).get("kind", "") == "hearth", "a hearth: " + heard); if not w.facilities.has(c): return
	var f: Dictionary = w.facilities[c]; ok(not Fixture.lit(w, c, f), "cold at first"); p.position = w.center_of(o + Vector2i(2, 1)); p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
	ok(f["n"] == Plumbing.LOG and p.stuff["log"] == 2 and Fixture.lit(w, c, f), "lit: " + heard); ok(Plumbing.warms(w, c, f, p), "warm beside it"); m.woods.tick(0.1) if m.get("woods") != null else null; ok(w.fireside, "dries wet clothes"); p.position = w.center_of(o + Vector2i(2, 6)); ok(not Plumbing.warms(w, c, f, p), "not through the wall")
	for z in m.get_tree().get_nodes_in_group("zombies"): z.free()
	var z = Zombie.new(); z.world = w; z.player = p; z.position = w.center_of(c) + Vector2(0, 600); m.zombies.add_child(z); z.set_process(false); w.darkness = 0.0
	for i in 90: m.watch._beat = 0.0; m.watch._call = 0.0; m.watch._process(0.01)
	ok(z.state == Zombie.State.INVESTIGATE, "smoke is seen by day"); z.state = Zombie.State.WANDER; w.darkness = 1.0
	for i in 90: m.watch._beat = 0.0; m.watch._call = 0.0; m.watch._process(0.01)
	ok(z.state == Zombie.State.WANDER, "but not at night"); Fixture.tick(w, Plumbing.LOG + 1.0); ok(f["n"] == 0.0 and not Fixture.lit(w, c, f), "burns out")
