extends "res://tests/mason.gd"
## 담과 철조망: 담의 갈래, 넘어오는 좀비, 위에 얹은 것 (carpentry.gd의 mid와 TOPS, zombie.gd의 담 넘기)
func ring(w, o: Vector2i, n: int, id: String, mat := "wood") -> void:
	for i in n:
		Carpentry.raise(w, o + Vector2i(i, 0), Vector2i.UP, id, mat); Carpentry.raise(w, o + Vector2i(i, n - 1), Vector2i.DOWN, id, mat); Carpentry.raise(w, o + Vector2i(0, i), Vector2i.LEFT, id, mat); Carpentry.raise(w, o + Vector2i(n - 1, i), Vector2i.RIGHT, id, mat)
func foe(m, at: Vector2, kind := "climber") -> Zombie:
	var z: Zombie = m.make_zombie_at(at, kind); z.state = Zombie.State.CHASE; z.target = m.player.position; return z
func kinds(m) -> void:
	var p = await rich(m); p.stuff.merge({"barbwire": 9, "wire": 9, "glassbottle": 9}, true); var w = m.world; var o := field(m) + Vector2i(1, 1); var i := 0
	for id in ["c:yard", "c:yard.log", "c:yard.brick", "c:yard.con", "c:mesh", "c:ygate"]:
		var a := o + Vector2i(0, i); i += 1; make(m, id, a, Vector2i.RIGHT); var e := Carpentry.key(a, Vector2i.RIGHT); ok(w.built.has(e) and w.barred(a, Vector2i.RIGHT), "%s: %s" % [id, heard if not w.built.has(e) else str(w.built[e])])
		var over := Vector2(w.center_of(a)); ok(w.sight_clear(over, over + Vector2(48, 0)) == (id == "c:mesh"), "seen through only when it is mesh")
	var e := Carpentry.key(o, Vector2i.RIGHT); p.position = w.center_of(o); p.facing = Vector2i.RIGHT; ok(p._find_action().get("hint", "").contains("담"), "I can climb it: %s" % p._find_action())
	make(m, "c:glass", o, Vector2i.RIGHT); ok(not w.built[e].has("top"), "no glass on planks: " + heard); make(m, "c:wire", o, Vector2i.RIGHT); ok(w.built[e].get("top", "") == "wire" and p.stuff["barbwire"] == 8, "wire on top"); ok(p._find_action().get("kind", "") == "blocked", "not even I can climb it now")
	make(m, "c:glass", o + Vector2i(0, 2), Vector2i.RIGHT); ok(w.built[Carpentry.key(o + Vector2i(0, 2), Vector2i.RIGHT)].get("top", "") == "glass", "glass in the brick wall: " + heard)
	var s = w._sector_at(o); var back = Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["own"]["walls"] == w.built, "written down with what is on top")
	ok(not Carpentry._walled(w, o), "a yard wall holds no roof"); var had: int = p.stuff["barbwire"]; p.position = w.center_of(o); p.facing = Vector2i.RIGHT; Carpentry.tear(p); p._chore["t"] = 999.0; p._work_chore(0.01); ok(p.stuff["barbwire"] == had + 1 and not w.built.has(e), "wire comes back")
	var door := Carpentry.key(o + Vector2i(0, 5), Vector2i.RIGHT); p.position = w.center_of(o + Vector2i(0, 5)); p._look_around(); p.use_door(); ok(not w.barred(o + Vector2i(0, 5), Vector2i.RIGHT) and w.built.has(door), "the gate opens")
## 기는 놈은 넘어오고, 철조망에는 걸려 떨어지고, 유리에는 다쳐요
func over(m) -> void:
	var p = await rich(m); p.god = true; var w = m.world; var o := field(m); clear(m); ring(w, o, 5, "yard"); p.position = w.center_of(o + Vector2i(2, 2)); await wait(0.2); ok(w.zone_of(o + Vector2i(2, 2)) >= 0, "a yard is a safe zone")
	for top in ["", "wire", "glass"]:
		if top != "": for e in w.built: Carpentry.crown(w, e, top)
		var z := foe(m, w.center_of(o + Vector2i(2, -2))); var crossed := false; var tried := false; var hp := z.health
		for i in 90:
			await wait(0.1)
			if not is_instance_valid(z): break
			z.state = Zombie.State.CHASE; z._lost = 0.0; z.target = p.position; tried = tried or not z.over.is_empty(); crossed = Rect2i(o, Vector2i(5, 5)).has_point(w.cell_of(z.position)) and z.over.is_empty()
			if crossed or top == "wire" and z.health < hp: break
		if top == "wire": ok(tried and not crossed and (not is_instance_valid(z) or z.health < hp), "caught on the wire")
		else: ok(crossed and (top == "" or z.health < hp), "%s: over the wall (%s, tried %s)" % [top, crossed, tried])
		if is_instance_valid(z): z.queue_free()
		await wait(0.1)
	ok(w.built.values().any(func(b): return b["topp"] < 48.0), "the glass wears down")
## 하나는 못 넘지만 떼로 몰리면 밟고 넘어와요. 집 벽은 못 넘어요
func mob(m) -> void:
	var p = await rich(m); p.god = true; var w = m.world; var o := field(m); clear(m); ring(w, o, 5, "yard", "con"); p.position = w.center_of(o + Vector2i(2, 2)); await wait(0.2)
	var one := foe(m, w.center_of(o + Vector2i(2, -2)), "walker"); for i in 40: await wait(0.1); one.state = Zombie.State.CHASE; one._lost = 0.0
	ok(one.over.is_empty() and not Rect2i(o, Vector2i(5, 5)).has_point(w.cell_of(one.position)), "one alone only pounds"); var all: Array = [one]
	for i in 7: all.append(foe(m, w.center_of(o + Vector2i(1 + i % 3, -2 - i / 3)), "walker"))
	var got := false
	for i in 200:
		await wait(0.1)
		for z in all: if is_instance_valid(z): z.state = Zombie.State.CHASE; z._lost = 0.0; z.target = p.position; got = got or Rect2i(o, Vector2i(5, 5)).has_point(w.cell_of(z.position))
		if got: break
	ok(got, "a crowd climbs over itself")
	Carpentry.raise(w, o + Vector2i(0, 10), Vector2i.UP, "wall"); ok(not one._climb_over(Carpentry.key(o + Vector2i(0, 10), Vector2i.UP)), "but nobody climbs a house wall")
## 마당의 담과 그 안의 집: 바깥 담부터 두드려요
func nested(m) -> void:
	var p = await rich(m); p.god = true; var w = m.world; var o := field(m) - Vector2i(1, 1); clear(m); ring(w, o, 7, "yard"); ring(w, o + Vector2i(2, 2), 3, "wall"); p.position = w.center_of(o + Vector2i(3, 3)); await wait(0.2)
	var z := foe(m, w.center_of(o + Vector2i(3, -2)), "walker"); var outer := false
	for i in 80:
		await wait(0.1); z.state = Zombie.State.CHASE; z._lost = 0.0; z.target = p.position
		if w.built.values().any(func(b): return b["id"] == "yard" and b["hp"] < 150.0): outer = true; break
	ok(outer, "the outer wall first: %s" % z._plank)
func clear(m) -> void:
	for z in m.zombies.get_children(): z.free()
