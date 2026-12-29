extends "res://tests/base.gd"
## 고속도로와 고가도로 (highway.gd), 요금소와 휴게소 (roadside.gd): 이어지는지, 안 될 곳을 안 지나는지, 오르고 내리고 밑으로 지나는지
func plan0(_m) -> void: await _plan([777])
func plan1(_m) -> void: await _plan([5])
func plan2(_m) -> void: await _plan([12])
func plan3(_m) -> void: await _plan([42])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var ways: Dictionary = p.ways; var bad := []; var cities := {}; var gap := []; var cross := 0
		var again := Region.new(sd); ok(again.ways == ways and again.grands == p.grands, "same seed, same roads"); again.ways = {}; var t0 := Time.get_ticks_msec(); Highway.claim(again); var took := Time.get_ticks_msec() - t0
		for k in ways:
			var one: Dictionary = ways[k]; var bits: int = one["bits"]
			for e in [[Highway.E, Vector2i.RIGHT, Highway.W], [Highway.W, Vector2i.LEFT, Highway.E], [Highway.N, Vector2i.UP, Highway.SO], [Highway.SO, Vector2i.DOWN, Highway.N]]:
				if bits & e[0] and (not ways.has(k + e[1]) or int(ways[k + e[1]]["bits"]) & e[2] == 0): bad.append([k, "one-sided"])
			if p.kind_at(k) != Region.WILD:
				cities[p.town_at(k).get("name", "?")] = cities.get(p.town_at(k).get("name", "?"), 0) + 1
			if (p.places.has(k) or p.sites.has(k) or p.stops.has(k) or p.trains.has(k) or p.venues.has(k)) and not (p.ports.has(k) and p.ports[k]["kind"] == "toll"): bad.append([k, "on", p.places.get(k, "")])
			if k == p.start_key: bad.append([k, "start"])
			if p.lines.has(k) or p.canals.has(k):
				cross += 1
				if not bits in [Highway.E | Highway.W, Highway.N | Highway.SO] or Highway.value(p, k * 64 + Vector2i(32, 32)) != Highway.FLAT: bad.append([k, "crossing"])
			# 이웃과 맞닿은 자리의 높이가 이어져요
			for e in [[Highway.E, Vector2i(63, 32), Vector2i(64, 32)], [Highway.SO, Vector2i(32, 63), Vector2i(32, 64)]]:
				if bits & e[0]:
					var a := Highway.value(p, k * 64 + e[1]); var b := Highway.value(p, k * 64 + e[2])
					if a == 0 or b == 0 or absi(a - b) > 14: gap.append([k, a, b])
			# 일반 도로는 고가 밑으로 지나가요
			var flags := p.roads_at(k)
			for i in Sector.ROAD:
				for e in [[1, Vector2i(i, 32)], [2, Vector2i(32, i)]]:
					if flags & e[0] and p.kind_at(k) == Region.WILD:
						var v := Highway.value(p, k * 64 + e[1])
						if v != 0 and v < Highway.FLAT and bits & (Highway.W if e[0] == 1 else Highway.N): bad.append([k, "level road", v])
		# 모두 한 덩어리인지
		var seen := {}; var parts := 0
		for k in ways:
			if seen.has(k): continue
			parts += 1; var queue := [k]; seen[k] = true
			while not queue.is_empty():
				var c: Vector2i = queue.pop_back()
				for e in [[Highway.E, Vector2i.RIGHT], [Highway.W, Vector2i.LEFT], [Highway.N, Vector2i.UP], [Highway.SO, Vector2i.DOWN]]:
					if int(ways[c]["bits"]) & e[0] and not seen.has(c + e[1]): seen[c + e[1]] = true; queue.append(c + e[1])
		ok(ways.size() > 250 and parts == 1, "seed %d: %d sectors in %d piece(s), %d crossings, %d ms" % [sd, ways.size(), parts, cross, took])
		ok(bad.is_empty(), "nothing in the way %s" % [bad.slice(0, 8)]); ok(gap.is_empty(), "heights meet at the borders %s" % [gap.slice(0, 8)])
		ok(cities.keys().all(func(c): return Highway.CITY.has(c)) and cities.size() == 3, "through the middle of just three cities %s" % cities)
		var near := {}
		for t in p.towns:
			var d := INF
			for k in ways: d = minf(d, Vector2(k - Vector2i(t["x"], t["y"])).length() - t["r"])
			if d < 9.0: near[t["name"]] = snappedf(d, 0.1)
		ok(Highway.NODES.all(func(c): return near.has(c)), "every city on the list is by it %s" % near)
		var toll := p.grands.filter(func(g): return g["kind"] == "toll"); var rest := p.grands.filter(func(g): return g["kind"] == "rest")
		ok(toll.size() >= 5 and rest.size() >= 5, "%d tolls %s, %d rest areas %s" % [toll.size(), toll.map(func(g): return g["name"]), rest.size(), rest.map(func(g): return [Roadside.title(g), g["name"], g["at"]])])
		ok(ways.values().any(func(w): return w.has("torn")), "one stretch has fallen down")
	await process_frame
func calm(m) -> void:
	m.events.auto = false; m.player.ghost = true; m.player.set_process(true)
	for z in m.zombies.get_children(): z.queue_free()
## 맞는 구역을 찾아 가요
func to(m, good: Callable) -> Vector2i:
	var w = m.world; var list: Array = w.plan.ways.keys(); list.sort()
	for k in list:
		if not good.call(w.plan, k, w.plan.ways[k]): continue
		m.player.position = w.center_of(k * 64 + Vector2i(32, 14)); w.focus(m.player.position)
		for i in 80:
			await wait(0.1)
			if w._jobs.is_empty() and w._want.is_empty(): break
		calm(m); return k
	return Vector2i(-1, -1)
## 도로를 넘는 자리의 비탈: x를 따라가고, 서쪽 끝에서 내려앉는 구역
func ramp_of(p, k, one) -> bool: return one["bits"] == Highway.E | Highway.W and one["ups"].size() == 1 and one["ups"][0][0] <= 0.0 and one["ups"][0][1] < 12.0 and p.kind_at(k) == Region.WILD and not p.ports.has(k) and not p.is_wet(k)
func put(m, c: Vector2i, level := 0) -> void:
	m.player.level = level; m.player.position = m.world.center_of(c); m.player._rise = 0.0
func climb(m) -> void:
	var w = m.world; var p = m.player; var k: Vector2i = await to(m, ramp_of); ok(k.x >= 0, "at a ramp %s" % k); if k.x < 0: return
	for v in m.vehicles.get_children(): v.free()
	var one: Dictionary = w.plan.ways[k]; var end: float = one["ups"][0][1]
	ok(w.deck_at(k * 64 + Vector2i(60, 32)) == 1 and w.deck_at(k * 64 + Vector2i(2, 32)) == Highway.FLAT, "low on the east, high on the west (%.0f)" % end)
	# 땅에서 비탈을 따라 걸어 올라가요
	for s in [w._sectors[k]]:
		for c in s.things.keys(): if w.deck_at(c) > 0: s.set_tile(c, "."); s.things.erase(c)
	put(m, k * 64 + Vector2i(40, 32)); await wait(0.1); ok(p.level == 0 and p._rise < 0.05, "on the ground")
	var rises := []; var stuck := 0
	var fine := true; var c: Vector2i = w.cell_of(p.position)
	while c.x > k.x * 64 + 3 and stuck < 60:
		var to_c: Vector2i = c + Vector2i.LEFT; if not p._can_step(w.center_of(to_c)): fine = false; break
		p.position = w.center_of(to_c); c = to_c; var off := Highway.tread(w, p); rises.append(p.level + off); stuck += 1
	ok(fine and p.level == 1 and rises[-1] == 1.0, "walks up to the deck (stopped at %s, level %d)" % [c - k * 64, p.level])
	var smooth := true
	for i in rises.size() - 1: smooth = smooth and rises[i + 1] >= rises[i] - 0.001 and rises[i + 1] - rises[i] < 0.09
	ok(smooth, "and never jumps %s" % [rises.map(func(r): return snappedf(r, 0.01))])
	p.position = w.center_of(Vector2i(c.x, k.y * 64 + 26)); ok(not p._can_step(w.center_of(Vector2i(c.x, k.y * 64 + 25))), "the parapet holds")
	# 도로 쪽 밑으로는 그냥 지나가요
	put(m, k * 64 + Vector2i(3, 24)); var free := true
	for y in range(25, 40):
		var q := k * 64 + Vector2i(3, y); free = free and p._can_step(w.center_of(q)); p.position = w.center_of(q); Highway.tread(w, p)
	ok(free and p.level == 0, "the road goes under it")
	# 비탈의 옆은 벽이에요
	put(m, k * 64 + Vector2i(int(end) + 4, 25)); ok(not p._can_step(Vector2(k * 64 + Vector2i(int(end) + 4, 26)) * 48.0 + Vector2(24, 2)), "the side of the ramp is a wall")
func drive(m) -> void:
	var w = m.world; var k: Vector2i = await to(m, ramp_of); ok(k.x >= 0, "at a ramp"); if k.x < 0: return
	for v in m.vehicles.get_children(): v.free()
	w.parked.clear(); w.parked_up.clear(); var end := int(w.plan.ways[k]["ups"][0][1])
	for c in w._sectors[k].things.keys(): if w.deck_at(c) > 0: w._sectors[k].set_tile(c, "."); w._sectors[k].things.erase(c)
	var mk := func(id: String, c: Vector2i, dir: float, level := 0): return m._make_vehicle({"id": id, "kind": "car", "x": w.center_of(c).x, "y": w.center_of(c).y, "dir": dir, "fuel": 30.0, "hp": Vehicle.KINDS["car"]["hp"], "keyed": true, "level": level})
	var v = mk.call("h1", k * 64 + Vector2i(44, 30), PI)
	ok(v._ground_ok(k * 64 + Vector2i(43, 30)) and v.level == 0, "a car on the flat"); var hs := []; var fine := true
	for x in range(43, 2, -1):
		var c := k * 64 + Vector2i(x, 30); fine = fine and v._ground_ok(c); v.position = w.center_of(c); v._tread(); hs.append(v.height())
	ok(fine and v.level == 1 and is_equal_approx(hs[-1], w.lift_of(1)), "drives up onto the deck (%.2f)" % hs[-1])
	ok(not v._ground_ok(k * 64 + Vector2i(3, 24)), "and does not fall off"); v._perch_on(); ok(not v._perch.is_empty() and not w.walkable(v._perch[0], 1) and w.parked.get(v._perch[0]) != v, "parked up there it blocks the deck, not the road below")
	var u = mk.call("h2", k * 64 + Vector2i(3, 22), PI * 0.5); var under := true
	for y in range(23, 41):
		var c := k * 64 + Vector2i(3, y); under = under and u._ground_ok(c) and not u._hits_parked(w.center_of(c), Vector2.DOWN); u.position = w.center_of(c); u._tread()
	ok(under and u.level == 0, "another drives under it"); u.position = w.center_of(k * 64 + Vector2i(end + 4, 24)); u._tread(); ok(not u._ground_ok(k * 64 + Vector2i(end + 4, 26)), "but not into the side of the ramp")
	var rec: Dictionary = JSON.parse_string(JSON.stringify(v.to_record())); ok(int(rec.get("level", 0)) == 1, "the level is saved"); v.free(); var again = m._make_vehicle(rec); ok(again.level == 1 and again.height() > 0.9, "and loaded")
func chase(m) -> void:
	var w = m.world; var p = m.player; var k: Vector2i = await to(m, ramp_of); ok(k.x >= 0, "at a ramp"); if k.x < 0: return
	for v in m.vehicles.get_children(): v.free()
	w.parked.clear(); w.parked_up.clear(); for c in w._sectors[k].things.keys(): if w.deck_at(c) > 0: w._sectors[k].set_tile(c, "."); w._sectors[k].things.erase(c)
	put(m, k * 64 + Vector2i(6, 32), 1); p.ghost = false; p.set_process(false); var end := int(w.plan.ways[k]["ups"][0][1])
	var z = m._make_zombie(k * 64 + Vector2i(end + 22, 22), "walker"); z.state = z.State.CHASE; z.target = p.position
	var top := 0; var best := INF; Engine.time_scale = 4.0
	for i in 400:
		await wait(0.05); if not is_instance_valid(z): break
		z.state = z.State.CHASE; z.target = p.position; top = maxi(top, z.level); best = minf(best, z.position.distance_to(p.position))
		if top == 1 and best < 90.0: break
	Engine.time_scale = 1.0; ok(top == 1 and best < 200.0, "it comes round by the ramp (level %d, %.0f px away)" % [top, best])
	var up := Region.new(777); var some := 0
	for key in up.ways:
		if up.kind_at(key) == Region.WILD or some > 0: continue
		var s := Sector.generate(up, key); for f in s.foes: some += int(String(f[2]).ends_with("^"))
	ok(some > 0, "some are already up there")
## 구역을 지어 봐요: 고가 밑이 트였는지, 비탈과 땅에 붙은 길에 아무것도 안 걸치는지, 얼마나 걸리는지
func build0(m) -> void: await _build(m, 0)
func build1(m) -> void: await _build(m, 1)
func build2(m) -> void: await _build(m, 2)
func _build(m, part: int) -> void:
	var p := Region.new(777); var keys: Array = p.ways.keys(); keys.sort(); var bad := []; var slow := 0; var cars := [0, 0]; var signs := 0; var piers := 0; var n := 0
	for i in range(part, keys.size(), 9):
		var k: Vector2i = keys[i]; var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, k); slow = maxi(slow, Time.get_ticks_msec() - t0); var deck := Highway.heights(p, k); var span := Highway.pieces(p, k); n += 1
		for y in 64: for x in 64:
			var v := deck[y * 64 + x]; var c := Vector2i(s.ox + x, s.oy + y)
			if v > 0 and v < Highway.FLAT and not p.ports.has(k) and s.tile_at(c) != "." and not s.things.has(c): bad.append([k, x, y, s.tile_at(c), v])
			if v > 0 and s.roof[y * 64 + x] > 0 and not p.ports.has(k): bad.append([k, x, y, "roof"])
		for v in s.vehicles: cars[int(v.get("level", 0))] += 1
		for c in s.things: signs += int(s.things[c].has("sign")); piers += int(String(s.things[c].get("m", "")).begins_with("hwpier"))
		if (p.ways[k]["high"] or not p.ways[k]["ups"].is_empty()) and span.is_empty() and p.kind_at(k) != Region.WILD: bad.append([k, "no pieces"])
	ok(bad.is_empty(), "%d sectors clear %s" % [n, bad.slice(0, 8)]); ok(slow < 900, "slowest %d ms" % slow); ok(cars[0] > 0 and piers > 0, "cars %s, %d signs, %d piers" % [cars, signs, piers]); await process_frame
