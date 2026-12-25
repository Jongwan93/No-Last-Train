extends "res://tests/base.gd"
## 지하철 (subway.gd, underground.gd)
func boot() -> Node: return super.boot()
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 이 역이나 비상구의 땅 위 계단 칸 하나
func hole(m, key: Vector2i, n := 0) -> Vector2i:
	var side: Array = m.underground._side(key, n)
	return side[0] if not side.is_empty() else Vector2i(-1, -1)
## 노선: 모든 마을에 역이 있고, 선로만 따라 어디든 갈 수 있어요
func plan(m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); var t0 := Time.get_ticks_msec(); var towns := {}
		for k in p.stops:
			towns[p.stops[k]["town"]] = true
			if int(p.rails[k]) & (Subway.N | Subway.SO): ok(false, "a station is only crossed east and west")
			if p.kind_at(k) == Region.WILD or p.places.has(k) or p.sites.has(k): ok(false, "station in a town street %s" % k)
		ok(towns.size() == p.towns.size() and p.stops.size() > p.towns.size() + 20, "seed %d: %d stations for %d towns" % [sd, p.stops.size(), p.towns.size()])
		var first: Vector2i = p.stops.keys()[0]; var seen := {first: true}; var queue := [first]
		while not queue.is_empty():
			var k: Vector2i = queue.pop_back()
			for way in Subway.STEP:
				if int(p.rails[k]) & way:
					var b: Vector2i = k + Subway.STEP[way]
					if not int(p.rails[b]) & int(Subway.BACK[way]): ok(false, "both sides agree %s" % k)
					if not seen.has(b): seen[b] = true; queue.append(b)
		var left := 0
		for k in p.stops: left += int(not seen.has(k))
		ok(left == 0 and seen.size() == p.rails.size(), "one network, %d sectors, %d stations cut off" % [seen.size(), left])
		ok(p.shafts.size() > 40, "ways out between stations (%d)" % p.shafts.size())
		ok(Region.new(sd).rails == p.rails, "same seed, same lines"); print(Time.get_ticks_msec() - t0, "ms to check")
	var names := {}
	for k in m.world.plan.stops: names[m.world.plan.stops[k]["name"]] = true
	ok(names.size() == m.world.plan.stops.size(), "every station has its own name")
	var one: Vector2i = m.world.plan.stops.keys()[0]; print(Subway.map_text(m.world.plan, one)); ok(Subway.next_stops(m.world.plan, one, Subway.E).size() + Subway.next_stops(m.world.plan, one, Subway.W).size() > 0, "the map says where the line goes")
## 땅속 구역: 규칙에 맞고, 출구에서 선로까지 걸어갈 수 있고, 양 끝이 이웃과 이어져요
func dig(m) -> void:
	var p: Region = m.world.plan; var took := 0; var slow := 0; var bad := 0; var stuck := 0; var kinds := {}; var looked := 0; var cut := 0; var doors := 0; var zones := 0
	var keys: Array = p.stops.keys(); var rest: Array = p.rails.keys(); keys.append_array(p.shafts.keys().slice(0, 30))
	for i in range(0, rest.size(), 9): keys.append(rest[i])
	for k in keys:
		var t0 := Time.get_ticks_usec(); var s := Sector.generate(p, Subway.down(k)); s.find_zones(); t0 = Time.get_ticks_usec() - t0; took += t0; slow = maxi(slow, t0); looked += 1; zones += s.shut.size()
		if Sector.generate(p, Subway.down(k)).tiles != s.tiles: ok(false, "same twice")
		for c in s.things:
			var t: Dictionary = s.things[c]; var info: Dictionary = Traces.THINGS[t["id"]]; kinds[t["id"]] = kinds.get(t["id"], 0) + 1
			if info.get("solid", false) != (s.tile_at(c) == "J"): bad += 1; print("tile ", t)
			if t.has("art") and not Art.has(t["art"]) or info.get("solid", false) and not Art.has(Traces.art_of(t)): bad += 1; print("art ", t)
		for f in s.foes: stuck += int(s.tile_at(Vector2i(f[0], f[1])) != "f")
		# 어디든 닿는지: 선로에서 시작해서
		var o := Vector2i(s.ox, s.oy); var seen := {}; var queue: Array[Vector2i] = []
		for y in 64: for x in 64: if queue.is_empty() and s.tiles[y * 64 + x] == "f" and s.paving[y * 64 + x] == Subway.BED: queue.append(o + Vector2i(x, y)); seen[queue[0]] = true
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS: if not seen.has(c + d) and "fdo^".contains(s.tile_at(c + d)) and s.has(c + d): seen[c + d] = true; queue.append(c + d)
		for y in 64: for x in 64: if "fdo^".contains(s.tiles[y * 64 + x]) and not seen.has(o + Vector2i(x, y)): cut += 1
		for y in 64: for x in 64: doors += int(s.tiles[y * 64 + x] == "d")
		for e in Subway.exits(p, k): if s.tile_at(e[0]) != "^" or not seen.has(e[0]): ok(false, "a way up in %s" % k)
		for way in Subway.STEP:
			var at: Vector2i = o + {Subway.N: Vector2i(31, 0), Subway.E: Vector2i(63, 31), Subway.SO: Vector2i(31, 63), Subway.W: Vector2i(0, 31)}[way]
			if (int(p.rails[k]) & way != 0) != (s.tile_at(at) == "f"): ok(false, "open towards the next one %s %d" % [k, way])
	print(kinds, "  ms each ", took / 1000.0 / looked, " worst ", slow / 1000.0)
	ok(bad == 0, "things follow the rules (%d)" % bad); ok(stuck == 0, "nobody stands in a wall (%d)" % stuck); ok(cut < 60, "no closed corners (%d of %d sectors)" % [cut, looked]); ok(doors > 60 and zones > 40, "rooms with doors (%d, %d can be shut)" % [doors, zones])
	for id in ["mpillar", "mgate", "mticket", "mstop", "plate", "mmap", "note", "cot"]: ok(kinds.has(id), "there is a " + id)
## 땅 위의 입구: 모든 역에 나 있고, 길을 막지 않아요
func ways(m) -> void:
	var p: Region = m.world.plan; var lost := 0; var n := 0; var shut := 0; var took := 0; var keys: Array = p.stops.keys(); keys.append_array(p.shafts.keys().slice(0, 25))
	for k in keys:
		var s := Sector.generate(p, k); var was := s.tiles.duplicate(); var t0 := Time.get_ticks_usec(); Subway.open_ways(s, p); took += Time.get_ticks_usec() - t0
		var want := Subway.exits(p, k).size(); n += want; var got := 0
		for c in s.things:
			if s.things[c]["id"] != "mhole": continue
			got += 1
			if s.tile_at(c) != "v": ok(false, "a stair there")
			var out := Vector2i.DOWN if int(s.things[c]["rot"]) == 0 else Vector2i.UP
			if not s.is_open(c + out) or not s.is_open(c + out * 2) or not s.is_open(c + out * 3): shut += 1
		lost += want - got
		var again := s.things.size(); Subway.open_ways(s, p); if s.things.size() != again: ok(false, "opened twice")
	print(took / 1000.0 / keys.size(), "ms each"); ok(lost == 0, "every way out has a mouth (%d of %d missing)" % [lost, n]); ok(shut == 0, "all can be walked into (%d)" % shut)
## 걸어서 내려갔다 올라와요
func walk(m) -> void:
	var p = m.player; var w = m.world; var key := Vector2i(-1, -1); var U = m.underground; m.wildlife.auto = false; m.people.auto = false
	for k in w.plan.stops: if key.x < 0 and w.plan.stops[k]["rank"] == 1 and w.plan.kind_at(k) != Region.START: key = k
	p.level = 0; p.position = w.center_of(key * 64 + Vector2i(32, 32)); await wait(0.5); clear_out(m)
	var top := hole(m, key); ok(top.x >= 0, "a mouth of the subway at " + w.plan.stops[key]["name"])
	var at: Vector2i = w.floors.landing(top, 0); p.position = w.center_of(at); p.health = 100.0; await wait(0.8); clear_out(m)
	ok(w.is_loaded(Subway.down(key)) or not w._jobs.is_empty() or not w._want.is_empty(), "the other side gets ready"); 
	for i in 40:
		if w.is_loaded(Subway.down(key)): break
		await wait(0.2)
	ok(w.is_loaded(Subway.down(key)), "and is ready before I go"); clear_out(m)
	var z = m.make_zombie_at(w._free_spot(p.position + Vector2(0, -150)), "walker"); z.alert(p.position); z.state = Zombie.State.CHASE
	m.cycle.clock = 300.0; w.rain = 0.5
	for k in keys_to(top - at): hold(k, true)
	var t := 0.0
	while not w.deep and t < 4.0: await process_frame; t += 1.0 / 60.0
	ok(w.deep and p.position.y < 0.0 and p.lift > 0.0, "walked down"); await wait(0.9)
	for k in keys_to(top - at): hold(k, false)
	await wait(0.2); ok(not p.is_stair(w.cell_of(p.position)) and absf(p.lift) < 0.01, "and out onto the platform, lift %.2f" % p.lift)
	ok(w.darkness == 1.0 and w.rain == 0.0 and w.spell == "" and p.sheltered(), "dark and dry down there"); ok(w.place_name(p.position) == w.plan.stops[key]["name"], w.place_name(p.position)); ok(U.been.has(key), "been there")
	ok(absf(w.tier_of(w.cell_of(p.position)) - w.tier_of(Subway.above(w.cell_of(p.position)))) < 0.001, "as good as above"); await wait(2.6)
	ok(is_instance_valid(z) and z.visible and z.position.y < 0.0 and z.position.distance_to(p.position) < 600.0, "it came down after me"); clear_out(m); p.health = 100.0
	ok(m._cell_around_player(RandomNumberGenerator.new(), 300.0, 900.0).x < 0, "nobody comes by down here"); m._spawn_raid(12, "x"); var came: int = m.zombies.get_child_count(); ok(came <= 4 * 2, "a few of the night find the stairs (%d)" % came); clear_out(m)
	# 노선도
	var c := Vector2i(-1, -1)
	for x in w._sector_at(w.cell_of(p.position)).things: if w.thing_at(x)["id"] == "mmap": c = x
	p.position = w.center_of(c); await wait(0.3); ok(p.near_note == c, "a map on the wall"); m.read_note(); ok(U.known and w.plan.stops[key]["name"] in m.page, "read it"); m.close_text(); m.hud.toggle_world_map(); await wait(0.2); ok(m.hud._wm_root != null, "the lines are on my map"); m.hud.toggle_world_map()
	# 선로를 따라 다음 구역으로
	var way: int = Subway.E if int(w.plan.rails[key]) & Subway.E else Subway.W; var next: Vector2i = Subway.down(key) + Subway.STEP[way]
	p.position = w.center_of(next * 64 + Vector2i(31, 31)); await wait(0.6); ok(w.tile_at(w.cell_of(p.position)) == "f" and w.can_stand(p.position, 14.0, 0), "the tunnel goes on"); clear_out(m)
	# 다시 올라가요
	var up: Vector2i = Subway.exits(w.plan, key)[0][0]; at = w.floors.landing(up, 0); p.position = w.center_of(at); await wait(1.6); clear_out(m); p.health = 100.0
	for k in keys_to(up - at): hold(k, true)
	t = 0.0
	while w.deep and t < 4.0: await process_frame; t += 1.0 / 60.0
	await wait(0.9)
	for k in keys_to(up - at): hold(k, false)
	await wait(0.2); ok(not w.deep and p.position.y > 0.0 and Vector2(w.cell_of(p.position) - top).length() < 8.0 and absf(p.lift) < 0.01, "back in the street"); ok(w.darkness < 0.1, "and it is day")
## 땅속에서 저장하고 불러와요
func keep(m) -> void:
	var p = m.player; var w = m.world; var key: Vector2i = w.plan.stops.keys()[3]; m.wildlife.auto = false
	p.level = 0; p.position = w.center_of(Subway.exits(w.plan, key)[0][0] + Vector2i(0, 1)); await wait(1.2); clear_out(m); ok(w.deep, "underground"); m.underground.known = true; m.underground.been[key] = true
	var box := Vector2i(-1, -1)
	for c in w.furniture: if c.y < 0 and w.sector_key(c) == Subway.down(key): box = c
	w.furniture[box]["items"] = {"part": 7}; w.furniture[box]["searched"] = true; w.touch(box)
	var pos: Vector2 = p.position; ok(SaveGame.write(m), "saved"); m.underground.known = false; m.underground.been.clear(); p.position = w.center_of(w.start_cell); await wait(0.4); ok(not w.deep, "elsewhere")
	ok(SaveGame.read(m), "loaded"); await wait(0.6); ok(w.deep and p.position.distance_to(pos) < 60.0, "still down there"); ok(m.underground.known and m.underground.been.has(key), "what I know"); ok(w.furniture.get(box, {}).get("items", {}).get("part", 0) == 7, "what I left in the box")
