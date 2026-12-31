extends "res://tests/indoors.gd"
## 2층집: 지붕 위에 벽과 지붕을 한 겹 더 (loft.gd)
func finish(m) -> void:
	if m.player.working(): m.player._chore["t"] = 999.0; m.player._work_chore(0.01)
	m.player.building = false
func ground(m) -> Vector2i:
	var w = m.world; m.cycle.set_process(false); m.weather.set_process(false); w.darkness = 0.0; w.rain = 0.0; for z in m.zombies.get_children(): z.free()
	var o := field(m) + Vector2i(1, 1); for y in range(-3, 9): for x in range(-3, 9): w.set_tile(o + Vector2i(x, y), ",")
	lodge(w, o, 4); Carpentry.lay(w, o + Vector2i(0, 2), "stair", 0); return o
func high(m, id: String, at: Vector2i, dir: Vector2i) -> void:
	var p = m.player; p.level = 1; p.lift = 1.0; p.position = m.world.center_of(at); p.facing = dir; p.stamina = 100.0
	var list: Array = p.build_list(); for i in list.size(): if list[i]["id"] == id: p.roof_index = i
	p.building = true; p.try_build(); finish(m)
func build(m) -> void:
	var p = await gear(m); var w = m.world; p.planks = 400; p.stuff["nails"] = 900; var o := ground(m); p.level = 0; ok(not Loft.up(p) and p.build_list().all(func(b): return not String(b["id"]).begins_with("l:")), "nothing for it on the ground")
	high(m, "l:wall", o, Vector2i.UP); var e := Carpentry.key(o, Vector2i.UP); ok(w.lofts.has(e) and not Loft.clear(w, Carpentry.middle(e), 10.0), "a wall on the roof: " + heard); if not w.lofts.has(e): return
	ok(not p._can_step(w.center_of(o) + Vector2(0, -28)), "can't walk through"); ok(p._can_step(w.center_of(o) + Vector2(-28, 0)), "but off the edge"); high(m, "l:rail", o, Vector2i.LEFT); ok(not p._can_step(w.center_of(o) + Vector2(-28, 0)), "a rail holds me")
	ok(Loft.stop(w, w.center_of(o), w.center_of(o) + Vector2(0, -400), true) < 0.2 and Loft.stop(w, w.center_of(o), w.center_of(o) + Vector2(-400, 0), true) == 1.0, "bullets stop at the wall, not at the rail")
	high(m, "l:roof", o + Vector2i(0, 1), Vector2i.UP); ok(Loft.covered(w, o), "a roof over it: " + heard); p.position = w.center_of(o); ok(p.sheltered(), "out of the rain"); high(m, "l:door", o + Vector2i(1, 0), Vector2i.RIGHT); var d := Carpentry.key(o + Vector2i(1, 0), Vector2i.RIGHT)
	ok(w.lofts.has(d), "a door: " + heard); p.position = w.center_of(o + Vector2i(1, 0)); p.facing = Vector2i.RIGHT; ok(Loft.hint(p).contains("열기"), Loft.hint(p)); Loft.use(m, p); ok(w.lofts[d]["open"] and p._can_step(w.center_of(o + Vector2i(1, 0)) + Vector2(28, 0)), "open")
	high(m, "l:put.chest", o + Vector2i(1, 1), Vector2i.DOWN); var c := o + Vector2i(1, 2); ok(w.slabs[c].has("put") and not w.walkable(c, 1), "a chest: " + heard); p._look_around(); ok(p.near_kind == "N" and w.facilities.has(p.near_cell), "within reach"); w.slabs[c]["put"]["items"]["plank"] = 3; ok(Masonry._stores(p).is_empty(), "far from the ground stores")
	var chest = Homestead.Chest.new(m.home, p.near_cell); chest.add_cargo("nails", 5); ok(w.slabs[c]["put"]["items"]["nails"] == 5, "it holds things")
	var s = w._sector_at(o); var back := Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["own"]["lofts"].size() == w.lofts.size() and back.extra["own"]["slabs"][c]["put"]["items"]["plank"] == 3 and back.extra["own"]["lofts"][d]["open"], "written down")
	p.position = w.center_of(o); p.facing = Vector2i.UP; ok(p.build_list().size() > 20, "a page of its own"); p._look_around(); Loft.tear(p); finish(m); ok(not w.lofts.has(e), "torn out"); high(m, "l:wall.log", o, Vector2i.UP); Carpentry.strip(w, o, "roof"); ok(not w.lofts.has(e) and not w.slabs[o].has("roof2"), "falls with the floor under it")
	for b in Loft.all():
		for n in BuildPanel.pics(b["id"]): if Art.ready() and not Art.has(n): ok(false, "no picture " + n)
## 좀비가 계단으로 올라와 위층 문을 두드려요
func stairs(m) -> void:
	var p = await gear(m); var w = m.world; var o := ground(m); p.god = true
	for y in 4: Loft.raise(w, Carpentry.key(o + Vector2i(1, y), Vector2i.RIGHT), "door" if y == 1 else "wall")
	for x in range(2, 4): Loft.raise(w, Carpentry.key(o + Vector2i(x, 0), Vector2i.UP), "wall"); Loft.raise(w, Carpentry.key(o + Vector2i(x, 3), Vector2i.DOWN), "window")
	for y in 4: Loft.raise(w, Carpentry.key(o + Vector2i(3, y), Vector2i.RIGHT), "wall")
	p.level = 1; p.lift = 1.0; p.position = w.center_of(o + Vector2i(3, 1)); w.set_view_level(1)
	var z := Zombie.new(); z.world = w; z.player = p; z.position = w.center_of(o + Vector2i(1, 3)); m.zombies.add_child(z); ok(Loft.way_to(w, z, p) == w.center_of(o + Vector2i(0, 3)), "knows the stairs"); var e := Carpentry.key(o + Vector2i(1, 1), Vector2i.RIGHT); var full: float = w.lofts[e]["hp"]; Engine.time_scale = 3.0
	for i in 60:
		z.state = Zombie.State.CHASE; z.target = p.position; z._lost = 0.0; await rest(20); if z.level == 1: break
	ok(z.level == 1 and absf(z.lift - 1.0) < 0.1, "walked up: level %d at %s, %s" % [z.level, w.cell_of(z.position) - o, z.over])
	for i in 60:
		z.state = Zombie.State.CHASE; z.target = p.position; z._lost = 0.0; await rest(20); if w.lofts.get(e, {"hp": 0.0})["hp"] < full: break
	ok(w.lofts.get(e, {"hp": 0.0})["hp"] < full, "beats on the door: %s at %s" % [w.lofts.get(e, {}), w.cell_of(z.position) - o]); Loft.hit(w, e, 9999.0); ok(not w.lofts.has(e), "and it gives")
	for i in 60:
		z.state = Zombie.State.CHASE; z.target = p.position; z._lost = 0.0; await rest(20); if z.position.distance_to(p.position) < 60.0: break
	Engine.time_scale = 1.0; ok(z.position.distance_to(p.position) < 60.0, "comes through: %.0f" % z.position.distance_to(p.position))
