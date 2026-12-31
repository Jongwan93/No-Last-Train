extends "res://tests/indoors.gd"
## 투광등과 마당등, 경보 종 (nightwatch.gd)
func lone(m, at: Vector2) -> Node2D:
	for z in m.get_tree().get_nodes_in_group("zombies"): z.free()
	m.spawner.set_process(false) if m.get("spawner") != null else null
	var z = Zombie.new(); z.world = m.world; z.player = m.player; z.position = at; m.zombies.add_child(z); z.set_process(false); return z
func light(m) -> void:
	var p = await gear(m); p.stuff.merge({"rope": 9}, true); p.parts = 30; p.scrap = 60; var w = m.world; m.cycle.set_process(false); w.mains = true; w.fog = 0.0; w.darkness = 1.0; var o := field(m) + Vector2i(1, 1); m.watch.set_process(false)
	make(m, "u:flood", o + Vector2i(1, 2), Vector2i.RIGHT); var c := o + Vector2i(2, 2); ok(Fixture.at(w, c).get("kind", "") == "flood" and w.facilities[c]["rot"] == 1, "a floodlight facing away: %s" % heard); if not w.facilities.has(c): return
	var f: Dictionary = w.facilities[c]; p.position = w.center_of(o + Vector2i(-6, 2)); p.moving = false
	var z = lone(m, w.center_of(c) + Vector2(200, 20)); z.moving = false; f["n"] = 0.0; m.watch._look(c, f, 0.2); ok(not f["on"], "standing still is not seen"); z.moving = true; m.watch._look(c, f, 0.2); ok(f["on"] and Fixture.lit(w, c, f), "lit when it walks")
	z.position = w.center_of(c) - Vector2(200, 0); m.watch._look(c, f, 1.0); ok(f["on"], "stays on a while"); m.watch._look(c, f, Nightwatch.STAY); ok(not f["on"], "behind it is dark again")
	z.position = w.center_of(c) + Vector2(200, 0); w.mains = false; m.watch._look(c, f, 0.2); ok(not f["on"], "no power, no light"); w.mains = true
	p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); z.moving = false; m.watch._look(c, f, 0.2); ok(f["tag"] == "on" and f["on"], "kept on: " + heard); ok(Fixture.lights(w, p).size() >= 1, "a real light")
	z.position = w.center_of(c) + Vector2(0, 700); z.state = Zombie.State.WANDER; for i in 60: m.watch._beat = 0.0; m.watch._call = 0.0; m.watch._process(0.01)
	ok(z.state == Zombie.State.INVESTIGATE, "the light draws it"); z.state = Zombie.State.WANDER; w.darkness = 0.1; for i in 60: m.watch._beat = 0.0; m.watch._call = 0.0; m.watch._process(0.01)
	ok(z.state == Zombie.State.WANDER, "not by day"); Fixture.use(m, p); m.watch._look(c, f, 0.2); ok(not f["on"], "switched off")
	make(m, "u:yardlamp", o + Vector2i(1, 4), Vector2i.RIGHT); var y := o + Vector2i(2, 4); ok(not Fixture.lit(w, y, w.facilities[y]), "a yard lamp sleeps by day"); w.darkness = 0.9; ok(Fixture.lit(w, y, w.facilities[y]), "and wakes at dusk")
func bell(m) -> void:
	var p = await gear(m); p.stuff.merge({"rope": 9}, true); p.scrap = 60; var w = m.world; m.cycle.set_process(false); var o := field(m) + Vector2i(1, 1); var got: Array = []; w.noise.connect(func(_a, r): got.append(r))
	make(m, "c:wall", o + Vector2i(4, 1), Vector2i.UP); make(m, "u:bell", o + Vector2i(1, 2), Vector2i.RIGHT); var c := o + Vector2i(2, 2); ok(Fixture.at(w, c).get("kind", "") == "bell", "a bell: " + heard)
	got.clear(); p.position = w.center_of(o); var e := Carpentry.key(o + Vector2i(4, 1), Vector2i.UP); ok(w.built.has(e), "a wall"); Carpentry.hit(w, e, 1.0); ok(m.watch._ring.is_empty(), "a knock is not enough"); Carpentry.hit(w, e, 99999.0)
	ok(m.watch._ring.has(c) and got.has(Nightwatch.LOUD * w.muffle(Nightwatch.LOUD)), "it rings: %s" % [got]); ok(heard.contains("종이 울린다"), heard)
	var seen := {}; for i in 40: seen[m.watch.swing(c, i * 0.05)] = true
	ok(seen.size() == 3, "it swings"); m.watch._toll(Nightwatch.TOLL + 0.1); ok(m.watch._ring.is_empty(), "then falls silent"); p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); ok(m.watch._ring.has(c), "rung by hand"); m.watch._ring.clear()
	w.remove_facility(c); m.watch.alarm(w.center_of(c), "문이 뚫렸다"); ok(m.watch._ring.is_empty(), "no bell, no ringing")
	for b in Fixture.all():
		for n in Fixture.pics(b["id"].trim_prefix("u:")): if Art.ready() and not Art.has(n): ok(false, "no picture " + n)
