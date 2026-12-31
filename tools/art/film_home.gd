extends "res://tools/art/film.gd"
## 요령 창의 "집" 쪽에 나오는 영상들. 찍는 법은 film.gd와 같아요.

## 바뀐 땅을 이 자리부터 다시 그려요 (한꺼번에 바꾸면 화면이 못 따라와서)
func redo(m, c: Vector2i) -> void:
	for k in m.view._chunks: m.view._chunks[k].dirty = maxi(absi(k.x - (c.x >> 4)), absi(k.y - (c.y >> 4))) < 1
## 집을 지을 만한 빈 풀밭의 왼쪽 위 칸
func meadow(m, under := false) -> Vector2i:
	var w = m.world; var k: Vector2i = w.sector_key(w.cell_of(m.player.position)); var best := Vector2i.ZERO; var few := 9999; var tried := 0
	for r in range(1, 40):
		for y in range(-r, r + 1): for x in range(-r, r + 1):
			var q := k + Vector2i(x, y)
			if maxi(absi(x), absi(y)) != r or few < 20 or not w.plan.has(q) or w.plan.kind_at(q) != Region.WILD: continue
			if under and range(9).any(func(i: int) -> bool: return w.plan.can_make(Subway.down(q + Vector2i(i % 3 - 1, i / 3 - 1)))): continue
			var o := q * 64 + Vector2i(22, 24); w.focus(w.center_of(o)); var bad := 0; tried += 1
			for dy in range(-20, 36, 4): for dx in range(-20, 40, 4): bad += int(not w.tile_at(o + Vector2i(dx, dy)) in [",", "t", ":"])
			if bad < few: few = bad; best = o
		if few < 20 or tried > 60: break
	print("JOBS meadow ", best, " ", few); m.player.position = w.center_of(best); w.focus(m.player.position); wipe(w, Rect2i(best - Vector2i(10, 10), Vector2i(38, 34))); return best
## 이 네모 안을 빈 풀밭으로
func wipe(w, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		var q := Vector2i(x, y)
		if w.building_at(q) < 0: w.take_thing(q); w.set_tile(q, ",")
	for q in w.loot.keys(): if r.has_point(Vector2i(q.x, q.y)): w.loot.erase(q)
## 채비를 하고 풀밭에 서요. mid = 카메라가 볼 칸
func lot(m, zoom: float, mid: Vector2i, stand: Vector2i) -> Vector2i:
	await stock(m); await ready_set(m, zoom); var p = m.player; var o := meadow(m); p.weapons = {"hammer": 500}; p.equipped = "hammer"; p.planks = 90; p.scrap = 50; p.parts = 40; p.stamina = 100.0
	p.stuff = {"nails": 900, "rope": 9, "log": 30, "brick": 200, "mortar": 60, "trowel": 1, "barbwire": 30}; m.world.mains = true
	p.position = m.world.center_of(o + stand); _still = m.world.center_of(o + mid); await wait(1.0); clear(m); m.corpses.list.clear()
	for c in m.get_children(): if c is Signals: c.visible = false
	snapcam(m); return o
func shell_of(w, o: Vector2i, mat: String, size := Vector2i(4, 4), roof := true, door := 1, win := 2) -> void:
	for y in size.y: for x in size.x: Carpentry.lay(w, o + Vector2i(x, y), "floor", 0, "wood" if mat == "log" else mat)
	for x in size.x: Carpentry.raise(w, o + Vector2i(x, 0), Vector2i.UP, "wall", mat); Carpentry.raise(w, o + Vector2i(x, size.y - 1), Vector2i.DOWN, "door" if x == door else ("window" if x == win else "wall"), mat)
	for y in size.y: Carpentry.raise(w, o + Vector2i(0, y), Vector2i.LEFT, "wall", mat); Carpentry.raise(w, o + Vector2i(size.x - 1, y), Vector2i.RIGHT, "window" if y == 1 else "wall", mat)
	if roof: for y in size.y: for x in size.x: Carpentry.lay(w, o + Vector2i(x, y), "roof", 0, mat)
func night(m, dark := 1.0) -> void:
	m.cycle.clock = 5400.0; m.cycle.set_air(); m.cycle.darkness = dark; m.world.darkness = dark
func set_piece(w, c: Vector2i, what: String, rot := 0) -> void: w.set_furniture(c, {"type": what, "rot": rot, "searched": true, "items": {}})
## 놈들이 저 자리를 잊지 않게
func keep(zs: Array, at: Callable) -> void:
	for z in zs: if is_instance_valid(z) and z.health > 0.0: z.state = Zombie.State.CHASE; z.target = at.call(); z._lost = 0.0

# ------------------------------------------------- 세우기
func f_mason(m) -> void:
	var o := await lot(m, 2.0, Vector2i(6, 5), Vector2i(4, 5)); var w = m.world; var p = m.player
	for y in range(3, 11): for x in range(-1, 3): w.set_tile(o + Vector2i(x, y), "~")
	p.weapons["shovel"] = 90; p.equipped = "shovel"; p.facing = Vector2i.LEFT; p.look = way(-1, -0.2); Fixture.put(w, o + Vector2i(7, 3), "kiln"); await roll(0.4)
	Masonry.use(p); if p.working(): p._chore["need"] = 1.6
	else: print("JOBS dig ", Masonry.dig(p))
	await roll(1.8); p._chore = {}
	p.equipped = "hammer"; p.position = w.center_of(o + Vector2i(7, 5)); p.facing = Vector2i.UP; p.look = way(0, -1); w.facilities[o + Vector2i(7, 3)]["jobs"] = [["brick", 8, w.now + 9999.0]]; Sfx.play("rustle"); await roll(1.6)
	p.position = w.center_of(o + Vector2i(8, 7)); p.look = way(1, -0.2)
	for i in 4: Carpentry.raise(w, o + Vector2i(10, 4 + i), Vector2i.RIGHT, "window" if i == 1 else "wall", "brick"); await roll(0.3)
	for i in 4: Carpentry.raise(w, o + Vector2i(7 + i, 7), Vector2i.DOWN, "door" if i == 1 else "wall", "brick") if i > 1 else null; await roll(0.25)
	await roll(0.8)
func f_upper(m) -> void:
	var o := await lot(m, 1.5, Vector2i(6, 5), Vector2i(6, 11)); var w = m.world; var p = m.player; var a := o + Vector2i(3, 3); shell_of(w, a, "brick", Vector2i(6, 4)); Carpentry.lay(w, a + Vector2i(0, 2), "stair", 0); p.look = way(0, -1); await wait(0.5); await roll(0.6)
	for x in range(1, 6): Loft.raise(w, Carpentry.key(a + Vector2i(x, 0), Vector2i.UP), "wall", "wood"); await roll(0.09)
	for y in 3: Loft.raise(w, Carpentry.key(a + Vector2i(5, y), Vector2i.RIGHT), "window" if y == 1 else "wall", "wood"); Loft.raise(w, Carpentry.key(a + Vector2i(1, y), Vector2i.LEFT), "door" if y == 1 else "wall", "wood"); await roll(0.12)
	for x in range(1, 6): Loft.raise(w, Carpentry.key(a + Vector2i(x, 2), Vector2i.DOWN), "window" if x in [2, 4] else ("door" if x == 3 else "wall"), "wood"); await roll(0.09)
	for y in 3: for x in range(1, 6): Loft.cover(w, a + Vector2i(x, y), "brick"); if x % 2: await roll(0.05)
	for x in 6: Loft.raise(w, Carpentry.key(a + Vector2i(x, 3), Vector2i.DOWN), "rail"); await roll(0.06)
	Loft.raise(w, Carpentry.key(a + Vector2i(5, 3), Vector2i.RIGHT), "rail"); Loft.place(w, a + Vector2i(4, 0), "bed", 0); Loft.place(w, a + Vector2i(2, 0), "chest", 0); await roll(0.8)
	give(p, "rifle", 0); p.mags = {"rifle": 5}; p.ammo = {"rifle": 9}; p.level = 1; p.lift = 1.0; w.set_view_level(1); p.position = w.center_of(a + Vector2i(3, 3)); _still = w.center_of(a + Vector2i(3, 5)); var zs := []
	for i in 2: zs.append(dead_at(m, w.center_of(a + Vector2i(3 + i * 2, 9 + i)), true)); zs[i].health = 20.0
	aim(m, zs[0].position); button(MOUSE_BUTTON_RIGHT, true); await roll(1.5, func(_t): aim(m, zs[0].position))
	for z in zs:
		await roll(0.7, func(_t): if is_instance_valid(z): aim(m, z.position))
		button(MOUSE_BUTTON_LEFT, true); await roll(0.08); button(MOUSE_BUTTON_LEFT, false); await roll(0.7)
	button(MOUSE_BUTTON_RIGHT, false); await roll(0.3)
func f_draft(m) -> void:
	var o := await lot(m, 1.75, Vector2i(6, 5), Vector2i(6, 10)); var w = m.world; var p = m.player; p.look = way(0, -1); await roll(0.4); var plan := Blueprint.layout(Blueprint.SHAPES["house"], o + Vector2i(6, 8), Vector2i.UP); var keys: Array = plan.keys()
	for k in keys: Blueprint._put(w, k, plan[k], "brick")
	Sfx.play("ui"); await roll(1.4); var rank := {"floor": 0, "roof": 2, "stair": 3}; keys.sort_custom(func(a, b): return [rank.get(plan[a], 1), a.y, a.x] < [rank.get(plan[b], 1), b.y, b.x])
	for i in keys.size():
		var k: Vector4i = keys[i]; if rank.get(plan[k], 1) == 1: _up(w, k, plan[k], "brick")
		else: Carpentry.lay(w, Vector2i(k.x, k.y), plan[k], 0, "brick")
		if i % 2: await roll(0.05)
	await roll(1.1)
func _up(w, k: Vector4i, id: String, mat: String) -> void:
	for d in WorldMap.DIRS:
		for c in [Vector2i(k.x, k.y), Vector2i(k.x, k.y) - d]: if Carpentry.key(c, d) == Vector3i(k.x, k.y, k.z): Carpentry.raise(w, c, d, id, mat); return
func f_mend(m) -> void:
	var o := await lot(m, 2.1, Vector2i(5, 5), Vector2i(4, 8)); var w = m.world; var p = m.player; var a := o + Vector2i(3, 3); shell_of(w, a, "wood", Vector2i(4, 4)); w.rain = 0.55
	for y in 4: for x in 4: w.slabs[a + Vector2i(x, y)]["worn"] = 0.6 + 0.4 * ((x + y) % 2); w.slabs[a + Vector2i(x, y)]["w"] = w.now; w.touch(a + Vector2i(x, y))
	for e in w.built: w.built[e]["hp"] *= 0.4; w.built[e]["w"] = w.now
	p.position = w.center_of(a + Vector2i(3, 4)); p.facing = Vector2i.UP; p.look = way(1, -1); await wait(0.4); await roll(1.3); Upkeep.use(p); if p.working(): p._chore["need"] = 1.3
	else: print("JOBS mend ", Upkeep.hint(p))
	await roll(1.5)
	p.position = w.center_of(a + Vector2i(1, 2)); p.facing = Vector2i.LEFT; await roll(0.9); var i := 0
	for y in 4: for x in 4: Upkeep.fresh(w, a + Vector2i(x, y)); w.changed.emit(); i += 1; if i % 4 == 0: await roll(0.2)
	for e in w.built: w.built[e]["hp"] = Carpentry.max_hp(w.built[e])
	p.position = w.center_of(a + Vector2i(3, 5)); await roll(1.2)

# ------------------------------------------------- 지키기
func f_yard(m) -> void:
	var o := await lot(m, 2.0, Vector2i(6, 6), Vector2i(6, 4)); var w = m.world; var p = m.player; var here := func() -> Vector2: return p.position; p.look = way(0, 1)
	for i in 11: Carpentry.raise(w, o + Vector2i(1 + i, 1), Vector2i.UP, "mesh", "wood")
	for i in 6: Carpentry.raise(w, o + Vector2i(1, 1 + i), Vector2i.LEFT, "mesh", "wood"); Carpentry.raise(w, o + Vector2i(11, 1 + i), Vector2i.RIGHT, "mesh", "wood")
	for i in 11: Carpentry.raise(w, o + Vector2i(1 + i, 6), Vector2i.DOWN, "mesh", "wood"); await roll(0.06)
	var z := dead_at(m, w.center_of(o + Vector2i(5, 9)), true, "climber"); var zs := [z]; var t := 0.0
	while t < 3.2 and w.cell_of(z.position).y > o.y + 6 or t < 0.4: keep(zs, here); await roll(0.1); t += 0.1
	give(p, "bat"); aim(m, z.position); await roll(0.3); button(MOUSE_BUTTON_LEFT, true); await roll(0.12); button(MOUSE_BUTTON_LEFT, false); z.hurt(999.0, p.position); await roll(0.6)
	for e in w.built.keys(): if e.y < o.y + 7 or e.z != 0: Carpentry.crown(w, e, "wire")
	for i in 11: Carpentry.crown(w, Carpentry.key(o + Vector2i(1 + i, 6), Vector2i.DOWN), "wire"); Sfx.play("clack"); await roll(0.07)
	zs = []; for i in 3: zs.append(dead_at(m, w.center_of(o + Vector2i(5 + i, 8 + i % 2)), true, "climber"))
	p.position = w.center_of(o + Vector2i(6, 4)); await roll(3.4, func(_t): keep(zs, here))
func f_gate(m) -> void:
	var o := await lot(m, 2.2, Vector2i(5, 6), Vector2i(4, 9)); var w = m.world; var p = m.player; var a := o + Vector2i(3, 2); shell_of(w, a, "con", Vector2i(4, 4), true, 1, 3); var c: Vector2i = w.door_beside(a + Vector2i(1, 3), Vector2i.DOWN); Doors.fit(w, c, "slide", 1); Doors.fit(w, c, "card", 1); w.fits[c]["on"] = true
	give(p, "bat"); await wait(0.4); clear(m); var z := dead_at(m, w.center_of(a + Vector2i(1, 14)), true)
	await walk_to(p, w.center_of(a + Vector2i(1, 2)), 2.2); p.look = way(0, 1); var inside: Vector2 = p.position
	await roll(4.6, func(_t): keep([z], func(): return inside); z.set_meta("seen", 1.0))
## 걸어서 가요 (글쇠를 눌러서)
func walk_to(p, to: Vector2, most: float) -> void:
	var t := 0.0; var down := {}
	while t < most and p.position.distance_to(to) > 14.0:
		var d: Vector2 = (to - p.position).normalized(); var s := Vector2(d.x - d.y, d.x + d.y); var want := {KEY_D: s.x > 0.35, KEY_A: s.x < -0.35, KEY_S: s.y > 0.35, KEY_W: s.y < -0.35}
		for k in want: if want[k] != down.get(k, false): hold(k, want[k]); down[k] = want[k]
		await roll(0.08); t += 0.08
	for k in down: hold(k, false)
func f_lamp(m) -> void:
	var o := await lot(m, 1.8, Vector2i(7, 7), Vector2i(4, 7)); var w = m.world; var p = m.player; shell_of(w, o + Vector2i(3, 2), "brick", Vector2i(5, 4)); night(m)
	Fixture.put(w, o + Vector2i(8, 6), "flood", 1); Fixture.put(w, o + Vector2i(2, 7), "yardlamp"); Fixture.put(w, o + Vector2i(5, 7), "bell"); w.facilities[o + Vector2i(2, 7)]["on"] = true; Snares.put(w, o + Vector2i(10, 7), "cans", 0)
	p.look = way(1, 0.2); give(p, "bat"); await wait(0.4); clear(m); await roll(0.8); var zs := []; for i in 2: zs.append(dead_at(m, w.center_of(o + Vector2i(14, 6 + i)), true))
	await roll(1.8, func(_t): keep(zs, func(): return w.center_of(o + Vector2i(9, 7)))); m.watch.ring(o + Vector2i(5, 7)); await roll(2.8, func(_t): keep(zs, func(): return w.center_of(o + Vector2i(9, 7))))
func f_moat(m) -> void:
	var o := await lot(m, 1.75, Vector2i(6, 7), Vector2i(6, 6)); var w = m.world; var p = m.player; shell_of(w, o + Vector2i(4, 1), "brick", Vector2i(5, 4), true, 2, 3); p.weapons["shovel"] = 90; p.equipped = "shovel"; p.facing = Vector2i.DOWN; p.look = way(0, 1); await roll(0.3)
	for x in 15: for y in [8, 9]: w.slabs[o + Vector2i(x - 1, y)] = {"moat": true}; redo(m, o + Vector2i(x - 1, y)); if y == 9: await roll(0.05)
	await roll(0.2); Moat.span_over(w, o + Vector2i(6, 7), Vector2i.DOWN); Sfx.play("wood"); p.position = w.center_of(o + Vector2i(6, 7)); p.facing = Vector2i.DOWN; await roll(0.7); var zs := []
	for i in 4: zs.append(dead_at(m, w.center_of(o + Vector2i(3 + i * 2, 13 + i % 2)), true)); zs[i].health = 400.0
	var here := func() -> Vector2: return p.position
	Moat.use(p); if p.working(): p._chore["need"] = 0.7
	else: print("JOBS winch ", Moat.hint(p))
	await roll(1.3, func(_t): keep(zs, here)); await walk_to(p, w.center_of(o + Vector2i(10, 6)), 1.6); p.look = way(-0.6, 1); await roll(2.4, func(_t): keep(zs, here))
func f_garage(m) -> void:
	var o := await lot(m, 1.7, Vector2i(6, 7), Vector2i(10, 9)); var w = m.world; var p = m.player; var a := o + Vector2i(3, 1); shell_of(w, a, "con", Vector2i(5, 5), true, 9, 0)
	for x in [2, 3]: Carpentry.pull(w, Carpentry.key(a + Vector2i(x, 4), Vector2i.DOWN), false); Carpentry.raise(w, a + Vector2i(x, 4), Vector2i.DOWN, "shutter")
	p.prof["drive"] = 3; var e := Carpentry.key(a + Vector2i(2, 4), Vector2i.DOWN); var out: Vector2 = Carpentry.middle(e) + Vector2(24, 330); var v := car_at(m, "car", out, -PI / 2.0); v.fuel = 50.0; await wait(0.3); clear(m); p.position = out + Vector2(60, 0); p.near_vehicle = v; p.use_vehicle(); await wait(1.3); snapcam(m); await roll(0.5)
	hold(KEY_W, true); var t := 0.0
	while t < 4.0 and v.position.y > Carpentry.middle(e).y - 110.0:
		var off: float = angle_difference(-PI / 2.0, v.heading.angle()) + clampf((v.position.x - out.x) * 0.01, -0.3, 0.3); hold(KEY_D, off < -0.1); hold(KEY_A, off > 0.1); await roll(0.05); t += 0.05
	hold(KEY_W, false); hold(KEY_D, false); hold(KEY_A, false); hold(KEY_S, true); await roll(0.5); hold(KEY_S, false); await roll(1.6)

# ------------------------------------------------- 살기
func f_trim(m) -> void:
	var o := await lot(m, 2.3, Vector2i(6, 4), Vector2i(5, 5)); var w = m.world; var p = m.player; var a := o + Vector2i(3, 2); shell_of(w, a, "brick", Vector2i(6, 5)); p.look = way(0.4, 1); night(m, 0.35); await wait(0.6); await roll(0.8); Carpentry.pull(w, Carpentry.key(a + Vector2i(2, 0), Vector2i.UP), false); Carpentry.raise(w, a + Vector2i(2, 0), Vector2i.UP, "window", "brick")
	for q in Decor.room(w, a + Vector2i(1, 1)): Decor.put(w, q, "wall", "flower")
	Sfx.play("rustle"); await roll(0.7)
	for q in Decor.room(w, a + Vector2i(1, 1)): Decor.put(w, q, "floor", "oak")
	Sfx.play("wood"); await roll(0.7)
	for y in 2: for x in 3: Decor.put(w, a + Vector2i(2 + x, 2 + y), "rug", "red"); redo(m, a + Vector2i(2 + x, 2 + y)); await roll(0.08)
	for e in [[0, 0, "h0", "frame0"], [2, 0, "h0", "curtain"], [3, 0, "h0", "clock"], [5, 0, "h0", "trophy"], [0, 1, "h2", "frame1"], [0, 3, "h2", "shelf"]]: Decor.put(w, a + Vector2i(e[0], e[1]), e[2], e[3]); Sfx.play("clack"); await roll(0.22)
	for f in [["bed", 4, 0, 0], ["plant", 1, 0, 0], ["roundtable", 3, 3, 0], ["sofa", 0, 4, 0]]: set_piece(w, a + Vector2i(f[1], f[2]), f[0], f[3]); Sfx.play("wood"); await roll(0.25)
	Fixture.put(w, a + Vector2i(0, 2), "lamp"); w.facilities[a + Vector2i(0, 2)]["on"] = true; w.changed.emit(); await roll(1.6)
func f_water(m) -> void:
	var o := await lot(m, 1.9, Vector2i(5, 6), Vector2i(4, 8)); var w = m.world; var p = m.player; var a := o + Vector2i(5, 2); shell_of(w, a, "brick", Vector2i(5, 4)); Fixture.put(w, a, "hearth", 0); Fixture.put(w, o + Vector2i(2, 4), "well"); Fixture.put(w, o + Vector2i(3, 7), "tank"); w.facilities[o + Vector2i(3, 7)]["n"] = 10.0
	for e in [["bathtub", 4, 0, 0], ["sink", 3, 0, 0]]: set_piece(w, a + Vector2i(e[1], e[2]), e[0], e[3])
	p.look = way(-0.5, -0.5); await wait(0.5); await roll(0.4); w.rain = 0.7; await roll(1.9, func(t): w.facilities[o + Vector2i(3, 7)]["n"] = 10.0 + t * 25.0); w.rain = 0.0
	night(m, 0.75); near(m, 2.3); p.position = w.center_of(a + Vector2i(1, 2)); p.look = way(-0.3, -1); _still = w.center_of(a + Vector2i(2, 2)); snapcam(m); await wait(0.4); await roll(0.7); w.facilities[a]["n"] = 3000.0; w.facilities[a]["on"] = true; w.changed.emit(); await roll(3.0)
func f_cellar(m) -> void:
	await stock(m); await ready_set(m, 2.2); var w = m.world; var p = m.player; var at := meadow(m, true)
	p.weapons = {"shovel": 90}; p.equipped = "shovel"; p.planks = 40; p.stuff = {"rope": 9, "nails": 90, "clay": 0}; p.stamina = 100.0; var c := at + Vector2i(1, 0); p.position = w.center_of(at); p.facing = Vector2i.RIGHT; p.look = way(1, 1); await wait(0.8); clear(m); m.corpses.list.clear(); m.signals.visible = false; _still = w.center_of(c); snapcam(m)
	p.begin_chore(1.2, func(): print(Cellar.build(p, "hatch", c)), "hammer"); await roll(1.6); p.near_kind = "U"; p.near_cell = c; Fixture.use(m, p); if p.working(): p._chore["need"] = 0.6
	await roll(0.7); var low := Cellar.under(c); Fixture.put(w, low + Vector2i(-1, -1), "candles"); w.facilities[low + Vector2i(-1, -1)]["n"] = 9999.0; w.facilities[low + Vector2i(-1, -1)]["on"] = true; _still = w.center_of(low + Vector2i(1, 0)); await wait(0.5); snapcam(m)
	for i in 4:
		p.position = w.center_of(low + Vector2i(1 + i, 0)); p.facing = Vector2i.RIGHT; p.look = way(1, 1); p.light_on = true; p.stamina = 100.0; Cellar.dig(p); if p.working(): p._chore["need"] = 0.6
		else: print("JOBS dig ", Cellar.face(p))
		_still = p.position; await roll(0.75)
	set_piece(w, low + Vector2i(0, 1), "bed", 3); await roll(0.9)
func f_pier(m) -> void:
	var o := await lot(m, 1.9, Vector2i(8, 6), Vector2i(3, 6)); var w = m.world; var p = m.player
	for y in range(-2, 16): for x in range(5, 20): w.set_tile(o + Vector2i(x, y), "~")
	p.look = way(1, 1); await wait(0.6); await roll(0.4)
	for i in 6: Carpentry.lay(w, o + Vector2i(5 + i, 6), "floor", 0, "wood"); w.slabs[o + Vector2i(5 + i, 6)]["pier"] = true; redo(m, o + Vector2i(5 + i, 6)); Sfx.play("wood"); p.position = w.center_of(o + Vector2i(4 + i, 6)); await roll(0.3)
	Fixture.put(w, o + Vector2i(10, 6), "fishseat"); Fixture.put(w, o + Vector2i(8, 7), "creel"); await roll(0.6); p.near_kind = "U"; p.near_cell = o + Vector2i(10, 6); Fixture.use(m, p); if p.working(): p._chore["need"] = 2.6
	await roll(3.6)
