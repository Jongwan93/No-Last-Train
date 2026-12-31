extends "res://tests/yard.gd"
## 문에 다는 것: 빗장, 철문, 센서문, 카드 인식기 (doors.gd)
func gear(m) -> Node:
	var p = await rich(m); p.stuff.merge({"steel": 40, "wire": 20, "welder": 1, "wrench": 1, "weldrod": 20}, true); p.parts = 40; p.scrap = 60; return p
func rest(n: int) -> void:
	await create_timer(n / 60.0).timeout
func at_door(m, a: Vector2i, dir := Vector2i.DOWN) -> Vector2i:
	m.player.position = m.world.center_of(a); m.player.facing = dir; m.player._look_around(); return Doors.target(m.player)
## 달고, 바꾸고, 떼고, 저장하기. 건물의 문에도
func fits(m) -> void:
	var p = await gear(m); var w = m.world; var o := field(m) + Vector2i(2, 2)
	make(m, "d:bar", o, Vector2i.DOWN); ok(heard.contains("문을 바라보고"), "needs a door: " + heard)
	Carpentry.raise(w, o, Vector2i.DOWN, "door"); var c := at_door(m, o); ok(c.x >= 0, "a door ahead")
	for b in Doors.ALL:
		for n in BuildPanel.pics(b["id"]): if Art.ready() and not Art.has(n): ok(false, "no picture " + n)
		for t in BuildPanel.tools(b["id"]): if not Bench.TOOLS.has(t): ok(false, "no tool " + t)
	make(m, "d:card", o, Vector2i.DOWN); ok(not w.fits.has(c), "no reader on a plain door: " + heard)
	make(m, "d:bar", o, Vector2i.DOWN); ok(w.fits.get(c, {}).has("bar"), "a bar: %s" % heard)
	at_door(m, o); ok(p.hud_hint().contains("문 열기") if p.has_method("hud_hint") else Doors.hint(p, c).contains("문 열기"), Doors.hint(p, c)); p.use_door(); ok(w.tile_at(c) == "o", "opens"); at_door(m, o); p.use_door(); ok(w.tile_at(c) == "d" and w.fits[c]["down"], "shut from inside, the bar drops")
	at_door(m, o + Vector2i.DOWN, Vector2i.UP); p.use_door(); ok(w.tile_at(c) == "d", "cannot come in from outside: " + heard)
	at_door(m, o); p.open_door(c); ok(w.tile_at(c) == "d", "walking into it does not lift the bar"); p.use_door(); ok(w.tile_at(c) == "o", "E lifts it"); at_door(m, o); p.use_door()
	var bars := 0
	while w.fits[c].has("bar") and bars < 40: w.damage_barrier(c, 12.0); bars += 1
	ok(bars == 13 and w.built[Carpentry.key(o, Vector2i.DOWN)]["hp"] > 160.0, "the bar takes the first %d blows" % bars)
	make(m, "d:iron", o, Vector2i.DOWN); ok(Doors.leaf(w, c) == "iron", "iron door: " + heard); var had: int = p.stuff["steel"]; make(m, "d:steel", o, Vector2i.DOWN); ok(Doors.leaf(w, c) == "steel" and p.stuff["steel"] == had - 3, "steel in its place, some iron back")
	for i in 30: w.damage_barrier(c, 12.0)
	ok(w.built[Carpentry.key(o, Vector2i.DOWN)]["hp"] == Carpentry.max_hp(w.built[Carpentry.key(o, Vector2i.DOWN)]) and w.fits[c]["hp"] == 1240.0, "steel soaks it all"); make(m, "d:steel", o, Vector2i.DOWN); ok(w.fits[c]["hp"] == 1600.0, "mended")
	Carpentry.burn(w, o); ok(true, "burned")
	var s = w._sector_at(c); var snap: Dictionary = JSON.parse_string(JSON.stringify(w._snapshot(s))); ok(Sector.from_snapshot(s.key, snap).extra["fits"] == w.fits, "written down")
	at_door(m, o); if w.fits.has(c): ok(Doors.take(p), "taken off"); p._chore["done"].call() if p._chore.has("done") else null
## 건물의 문: 부서지면 문짝을 새로 달아요
func house(m) -> void:
	var p = await gear(m); var w = m.world; var c := Vector2i(-1, -1); var a := c; var d := Vector2i.ZERO
	for id in w.buildings:
		var r := Buildings.rect_of(w.buildings[id])
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
			var q := Vector2i(x, y)
			if c.x < 0 and w.tile_at(q) in ["d", "o"] and not w.is_settlement(q):
				for dir in WorldMap.DIRS: if c.x < 0 and w.walkable(q - dir, 0) and w.door_beside(q - dir, dir) == q: c = q; a = q - dir; d = dir
	ok(c.x >= 0, "a house door at %s" % c); if c.x < 0: return
	if w.tile_at(c) == "o": w.toggle_door(c)
	while w.tile_at(c) == "d": w.damage_barrier(c, 20.0)
	ok(w.broken_doors.has(c), "kicked in"); make(m, "d:leaf", a, d); ok(not w.broken_doors.has(c), "a new leaf: " + heard); if w.tile_at(c) == "o": w.toggle_door(c)
	make(m, "c:plate", a, d); ok(w.fits.get(c, {}).get("plate", 0.0) == Carpentry.PLATE, "plate on a house door: " + heard); var n := 0
	while w.tile_at(c) == "d" and n < 99: w.damage_barrier(c, 20.0); n += 1
	ok(n == 19 and not w.fits.has(c), "it held %d blows and is gone" % n); make(m, "d:iron", a, d); ok(Doors.leaf(w, c) == "iron" and not w.broken_doors.has(c), "an iron door in the hole")
	if w.tile_at(c) == "o": w.toggle_door(c)
	m.fire._burned(Vector3i(c.x, c.y, 0)) if m.fire.has_method("_burned") else null; ok(w.tile_at(c) == "d", "iron does not burn")
## 센서문: 전기가 있어야 돌고, 좀비에게도 열려요. 카드가 있으면 나와 우리 편에게만
func sensor(m) -> void:
	var p = await gear(m); var w = m.world; var o := field(m) + Vector2i(2, 2); m.cycle.set_process(false); w.mains = true
	Carpentry.raise(w, o, Vector2i.DOWN, "door"); var c := at_door(m, o); Doors.fit(w, c, "slide", 0); var far: Vector2 = w.center_of(o) + Vector2(0, -260)
	for z in m.zombies.get_children(): z.queue_free()
	p.position = far; await rest(12); ok(w.tile_at(c) == "d", "shut while nobody is there"); p.position = w.center_of(o); await rest(20); ok(w.tile_at(c) == "o", "opens for me")
	p.position = far; await rest(100); ok(w.tile_at(c) == "d", "and closes behind me")
	var z: Zombie = m.make_zombie_at(w.center_of(o + Vector2i.DOWN), "walker"); z.set_process(false); z.set_physics_process(false); await rest(20); ok(w.tile_at(c) == "o", "and for the dead"); z.position = far + Vector2(300, 0); await rest(100); ok(w.tile_at(c) == "d", "shut again")
	make(m, "d:card", o, Vector2i.DOWN); ok(w.fits[c].has("card"), "a reader: " + heard); p.position = far; await rest(100); z.position = w.center_of(o + Vector2i.DOWN); await rest(30); ok(w.tile_at(c) == "d", "the reader keeps the dead out"); p.position = w.center_of(o); await rest(20); ok(w.tile_at(c) == "o", "but knows me")
	z.position = far + Vector2(300, 0); p.position = far; await rest(100); w.mains = false; p.position = w.center_of(o); p.facing = Vector2i.DOWN; await rest(20); ok(w.tile_at(c) == "d" and Doors.hint(p, c).contains("손으로"), "no power, no door: " + Doors.hint(p, c))
	at_door(m, o); p.use_door(); await rest(160); ok(w.tile_at(c) == "o", "pushed open by hand")
