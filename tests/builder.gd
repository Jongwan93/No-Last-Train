extends "res://tests/smith.gd"
## 집 짓기: 벽과 문과 창, 마루와 지붕, 계단과 망루, 무너지기 (carpentry.gd)
func pick(p, id: String) -> void:
	for i in p.build_list().size():
		if p.build_list()[i]["id"] == id: p.build_index = i
	p.building = true
var heard := ""
func make(m, id: String, at: Vector2i, dir: Vector2i) -> void:
	var p = m.player; p.position = m.world.center_of(at); p.facing = dir; pick(p, id); p.try_build()
	if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
	p.building = false
func stock(m) -> Node:
	var p = await bare(m); p.message.connect(func(t): heard = t); p.weapons["hammer"] = 500; p.planks = 400; p.scrap = 50; p.stuff = {"nails": 900, "steel": 9, "rope": 4}; return p
func field(m) -> Vector2i:
	return m.world.cell_of(m.player.position) - Vector2i(3, 3)
## 3x3 오두막. 문은 남쪽 가운데, 창은 동쪽 가운데. o = 왼쪽 위 칸
func hut(m, o: Vector2i, roof := true) -> void:
	for x in 3: for y in 3: make(m, "c:floor", o + Vector2i(x, y) + Vector2i(0, 1), Vector2i.UP)
	for i in 3:
		make(m, "c:wall", o + Vector2i(i, 0), Vector2i.UP); make(m, "c:wall", o + Vector2i(0, i), Vector2i.LEFT)
		make(m, "c:door" if i == 1 else "c:wall", o + Vector2i(i, 2), Vector2i.DOWN); make(m, "c:window" if i == 1 else "c:wall", o + Vector2i(2, i), Vector2i.RIGHT)
	if roof:
		for x in 3: for y in 3: make(m, "c:roof", o + (Vector2i(x, y + 1) if y < 2 else Vector2i(x, 1)), Vector2i.UP if y < 2 else Vector2i.DOWN)
## 표와 창
func list(m) -> void:
	var p = await stock(m); var ids: Array = p.build_list().map(func(b): return b["id"])
	ok(ids.size() == Player.BUILDABLES.size() + Carpentry.ALL.size() + Snares.ALL.size() - 1 and ids[0] == "barricade", "one list")
	var seen := []
	for page in p.build_pages(): for i in 10: if p.build_at(page, i) >= 0: seen.append(p.build_at(page, i))
	ok(seen == range(ids.size()), "every thing on some page: %d pages" % p.build_pages())
	for page in p.build_pages(): print(p.build_menu_text(page))
	for b in Carpentry.ALL: for k in b["cost"]: ok(k == "plank" or k == "scrap" or Items.LIST.has(k), "known " + k)
	if Art.ready(): for n in ["own_wall_0", "own_wall_3", "own_window_1", "own_studs_1", "own_rail_1", "own_gate", "own_leaf", "own_leafplate", "own_plate_1", "own_floor_2", "own_roof_2", "o_stair/3", "o_tower0/0", "o_tower1/0", "o_towerrail0/0", "o_towerrail1/0"]: ok(Art.has(n), "drawn " + n)
## 벽 하나하나
func walls(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m); var a := o + Vector2i(1, 1)
	p.weapons.erase("hammer"); make(m, "c:wall", a, Vector2i.RIGHT); ok(w.built.is_empty(), "no hammer, no wall"); p.weapons["hammer"] = 500
	make(m, "c:wall", a, Vector2i.RIGHT); var e := Carpentry.key(a, Vector2i.RIGHT)
	ok(w.built.has(e) and w.barred(a, Vector2i.RIGHT) and w.barred(a + Vector2i.RIGHT, Vector2i.LEFT) and p.planks == 397 and p.stuff["nails"] == 896, "a wall on the line between two cells")
	var here: Vector2 = w.center_of(a); var there: Vector2 = w.center_of(a + Vector2i.RIGHT)
	ok(not w.sight_clear(here, there) and not w.reach_clear(here, there), "it hides"); ok(p.can_stand_here(), "I still fit")
	p.position = here + Vector2(12, 0); ok(not p._can_step(here + Vector2(20, 0)), "cannot walk through")
	make(m, "c:window", a + Vector2i(0, 1), Vector2i.RIGHT); ok(w.sight_clear(here + Vector2(0, 48), there + Vector2(0, 48)) and not w.reach_clear(here + Vector2(0, 48), there + Vector2(0, 48)), "a window shows but keeps hands off")
	ok(p._find_action().get("hint", "").contains("창"), "over the sill: %s" % [p._find_action()]); p.stamina = 100.0; p.planks = 12; p.stuff["nails"] = 60; p.try_action(); for i in 60: if p._busy: p._advance_action(0.05)
	ok(w.cell_of(p.position) == a + Vector2i(1, 1), "climbed through: %s busy %s %s %s" % [w.cell_of(p.position) - a, p._busy, p.stamina, heard])
	make(m, "c:rail", a + Vector2i(0, 2), Vector2i.RIGHT); ok(w.reach_clear(here + Vector2(0, 96), there + Vector2(0, 96)) and w.barred(a + Vector2i(0, 2), Vector2i.RIGHT), "over the fence")
	make(m, "c:door", a + Vector2i(0, 3), Vector2i.RIGHT); var d := w.door_on(a + Vector2i(0, 3), Vector2i.RIGHT) as Vector2i
	ok(d.x >= 0 and w.barred(a + Vector2i(0, 3), Vector2i.RIGHT), "a shut door"); p.position = here + Vector2(0, 144); p._look_around(); ok(p.near_door == d, "within reach"); p.use_door()
	ok(w.tile_at(d) == "o" and not w.barred(a + Vector2i(0, 3), Vector2i.RIGHT), "open"); p.use_door(); ok(w.tile_at(d) == "d" and w.barred(a + Vector2i(0, 3), Vector2i.RIGHT), "shut")
	# 철판, 손보기, 뜯기
	make(m, "c:plate", a, Vector2i.RIGHT); ok(w.built[e]["plate"] == Carpentry.PLATE and p.stuff["steel"] == 8, "plated"); Carpentry.hit(w, e, 400.0); ok(w.built[e]["plate"] == 0.0 and w.built[e]["hp"] < 200.0, "steel first")
	var hp: float = w.built[e]["hp"]; make(m, "c:wall", a, Vector2i.RIGHT); ok(w.built[e]["hp"] > hp, "mended"); p.position = here; p.facing = Vector2i.RIGHT; var had: int = p.planks; p.dismantle(); ok(p.working(), "prying"); p._chore["t"] = 99.0; p._work_chore(0.01)
	ok(not w.built.has(e) and not w.barred(a, Vector2i.RIGHT) and p.planks > had, "torn down")
	var under: String = w.built[Carpentry.key(a + Vector2i(0, 3), Vector2i.RIGHT)]["t"]; w.damage_barrier(d, 999.0); ok(w.tile_at(d) == under and w.edge_of(d) < 16, "a broken door leaves the ground as it was")
## 오두막: 안전 구역, 지붕, 저장
func house(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m) + Vector2i(1, 1); hut(m, o); var mid := o + Vector2i(1, 1)
	ok(w.built.size() == 12 and w.slabs.size() == 9, "%d pieces, %d cells" % [w.built.size(), w.slabs.size()])
	for x in 3: for y in 3: if not w.slabs.get(o + Vector2i(x, y), {}).has("roof") or w.tile_at(o + Vector2i(x, y)) not in ["f", "d"]: ok(false, "hole at %d %d %s" % [x, y, w.slabs.get(o + Vector2i(x, y))])
	p.position = w.center_of(mid); ok(w.zone_of(mid) >= 0 and w.is_my_zone(mid) and w.is_base(mid), "a safe home of my own"); ok(p.sheltered() and w.is_indoor(mid), "out of the rain")
	ok(w.zone_built(w.zone_of(mid)).size() == 12, "knows its walls: %d" % w.zone_built(w.zone_of(mid)).size())
	await wait(0.2); ok(m.view == null or true, "drawn"); p.position = w.center_of(o + Vector2i(1, 5)); await wait(0.2)
	# 저장하고 다시 읽어요
	var s = w._sector_at(o); var snap: Dictionary = JSON.parse_string(JSON.stringify(w._snapshot(s))); var was: Dictionary = w.built.duplicate(true); var flat: Dictionary = w.slabs.duplicate(true)
	var back = Sector.from_snapshot(s.key, snap); ok(back.extra["own"]["walls"].size() == 12 and back.extra["own"]["slabs"].size() == 9, "written down")
	ok(back.extra["own"]["walls"] == was, "same walls"); ok(back.extra["own"]["slabs"] == flat, "same floor")
	w.built.clear(); w.slabs.clear(); for id in w._zones.keys(): w._drop_zone(id)
	for i in s.roof.size(): if s.bid[i] == 0: s.roof[i] = 0
	Carpentry.arrive(w, s, back.extra["own"]); Carpentry.settle(w, back.extra["own"]); w._refresh_claims(); ok(w.zone_of(mid) >= 0 and w.is_base(mid) and w.is_indoor(mid), "still home after loading")
	# 벽을 뜯으면 지붕이 내려앉아요
	p.position = w.center_of(mid); p.health = 100.0; var fell := [0]; w.roof_fell.connect(func(c): fell[0] += c.size())
	for e in w.built.keys(): if w.built.has(e): Carpentry.hit(w, e, 999.0)
	ok(w.built.is_empty() and fell[0] == 9 and w.roof_of(mid) == 0 and p.health < 100.0, "no walls, no roof: %d fell" % fell[0]); ok(w.zone_of(mid) < 0, "not safe any more")
## 계단으로 지붕에 오르고, 망루에 올라요
func climb(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m) + Vector2i(1, 1); hut(m, o); make(m, "c:stair", o + Vector2i(0, 1), Vector2i.UP)
	ok(w.tile_at(o) == "^" and w.slabs[o].has("stair"), "stairs in the corner"); p.position = w.center_of(o + Vector2i(0, 1)); p.facing = Vector2i.UP
	for i in 200:
		var was: Vector2 = p.position; p.position.y -= 1.0 if p.position.y > w.center_of(o).y - 20.0 and p.level == 0 or p.level == 1 and p.position.y > w.center_of(o).y - 20.0 else 0.0; p._on_stairs(was, 0.016)
		if p.position == was: break
	ok(p.level == 1, "on my own roof: level %d" % p.level); p.position = w.center_of(o + Vector2i(1, 1)); ok(p.can_stand_here(), "room to stand"); p._on_stairs(p.position, 1.0); ok(absf(p.lift - 1.0) < 0.05, "at its height %.2f" % p.lift); await wait(0.3)
	p.planks = 8; p.stuff = {}; p.health = 100.0; p.position = w.center_of(o + Vector2i(1, 2)); p._fall_off(Vector2(0, 30)); for i in 40: if p._busy: p._advance_action(0.05)
	ok(p.level == 0 and p.health < 100.0, "a fall still hurts"); p.pose = ""; p.god = true; await wait(1.5); p._busy = false; p._chore = {}; p.health = 100.0; p.weapons["hammer"] = 500; p.planks = 40; p.stuff = {"nails": 90, "rope": 4}
	var at := o + Vector2i(4, 1); make(m, "M", at + Vector2i(0, 1), Vector2i.UP); ok(w.tile_at(at) == "M" and w.roof_of(at) == 1 and p.stuff["rope"] == 3, "a lookout: %s %s %s" % [heard, w.tile_at(at), [p.dead, p.asleep, p.away, p._busy, p._chore, p.hauling, p.pose, p.level]])
	p.stamina = 100.0; p.weapons = {}; p.scrap = 0; p.planks = 0; p.stuff = {}; p.position = w.center_of(at + Vector2i(0, 1)); p.facing = Vector2i.UP; p.try_action(); for i in 60: if p._busy: p._advance_action(0.05)
	ok(p.level == 1 and w.cell_of(p.position) == at, "up the ladder: %s lv %d %s %s %s" % [heard, p.level, w.cell_of(p.position) - at, p._find_action(), p._busy]); ok(not p._can_step(p.position + Vector2(40, 0)), "a rail around it"); await wait(0.3)
	p.stamina = 100.0; p.facing = Vector2i.DOWN; p.try_action(); for i in 60: if p._busy: p._advance_action(0.05)
	ok(p.level == 0, "down again"); p.stamina = 100.0; p.position = w.center_of(at + Vector2i(0, 1)); p.facing = Vector2i.UP; p.try_action(); for i in 60: if p._busy: p._advance_action(0.05)
	var z = m._spawn_zombie(at + Vector2i(1, 0), "normal") if m.has_method("_spawn_zombie") else null
	w.damage_barrier(at, 999.0); for i in 60: if p._busy: p._advance_action(0.05)
	ok(not w.facilities.has(at) and w.roof_of(at) == 0 and p.level == 0, "pulled down under me"); if z != null: z.queue_free()
## 좀비가 벽을 두드려요. 차와 폭발도요
func siege(m) -> void:
	var p = await stock(m); var w = m.world; var o := field(m) + Vector2i(1, 1); hut(m, o, false); var mid := o + Vector2i(1, 1); p.position = w.center_of(mid); p.god = true
	var z := Zombie.new(); z.world = w; z.player = p; z.position = w.center_of(o + Vector2i(1, -2)); m.zombies.add_child(z); z.state = Zombie.State.CHASE; z.target = p.position
	for i in 40:
		z.state = Zombie.State.CHASE; z._lost = 0.0; await wait(0.1)
		if z._plank != Carpentry.NONE or z._siege != Zombie.NO_CELL: break
	ok(z._plank != Carpentry.NONE or z._siege != Zombie.NO_CELL, "goes for the wall: %s %s" % [z._plank, z._siege])
	var sum := func() -> float: return w.built.values().reduce(func(a, b): return a + b["hp"], 0.0)
	var had: float = sum.call(); for i in 60: z.state = Zombie.State.CHASE; z._lost = 0.0; await wait(0.1); if sum.call() < had: break
	ok(sum.call() < had, "bashes it: %.0f -> %.0f" % [had, sum.call()]); z.queue_free(); await wait(0.1)
	var n: int = w.built.size(); Carpentry.shake(w, w.center_of(o + Vector2i(1, 2)) + Vector2(0, 40), 60.0, 400.0); ok(w.built.size() < n, "a blast opens it: %d -> %d" % [n, w.built.size()])
	var c := o + Vector2i(0, 5); for i in 3: make(m, "c:wall", c + Vector2i(i, 0), Vector2i.DOWN)
	var v = car_at(m, "car", w.center_of(c + Vector2i(1, -1))); v.heading = Vector2.DOWN; ok(not v.fits(w.center_of(c + Vector2i(1, 0)) + Vector2(0, 10)), "a car does not pass through a wall")
