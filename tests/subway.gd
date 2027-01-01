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
## 무너진 돌무더기 사이나 가구 뒤에 낀 한두 칸은 갇혀 있어도 괜찮아요
func rubble(s: Sector, x: int, y: int) -> bool:
	for dy in range(-2, 3): for dx in range(-2, 3): if x + dx in range(64) and y + dy in range(64) and s.paving[(y + dy) * 64 + x + dx] == Subway.RUBBLE: return true
	return false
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
		if Subway.folk(p, Subway.down(k)) != "": for x in [31, 62]: queue.append(o + Vector2i(x, 34)); seen[o + Vector2i(x, 34)] = true      # 막고 사는 역은 안과 밖이 따로예요
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS: if not seen.has(c + d) and "fdo^".contains(s.tile_at(c + d)) and s.has(c + d): seen[c + d] = true; queue.append(c + d)
		for y in 64: for x in 64: if "fdo^".contains(s.tiles[y * 64 + x]) and not seen.has(o + Vector2i(x, y)) and not rubble(s, x, y): cut += 1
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
## 굴의 벽을 뚫고 살던 자리: 꼭 다섯 곳, 서로 멀고, 크기도 물건도 다르고, 선로에서 구석까지 닿아요
func burrows(_m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); var sizes := {}; var near := 1e9; var cut := 0; var notes := 0; var foes := 0; var kinds := {}
		var keys: Array = p.burrows.keys()
		for k in keys:
			for q in keys: if q != k: near = minf(near, Vector2(k - q).length())
			var s := Sector.generate(p, Subway.down(k)); var floors := 0; var queue: Array[Vector2i] = []; var seen := {}; var all := 0; var types := {}
			for y in 64: for x in 64:
				var i := y * 64 + x
				if "fdo".contains(s.tiles[i]): all += 1
				if s.paving[i] >= Subway.DIRT: floors += 1
				if queue.is_empty() and s.tiles[i] == "f" and s.paving[i] == Subway.BED: queue.append(Vector2i(s.ox + x, s.oy + y)); seen[queue[0]] = true
			var head := 0
			while head < queue.size():
				var c := queue[head]; head += 1
				for d in WorldMap.DIRS: if not seen.has(c + d) and s.has(c + d) and "fdo".contains(s.tile_at(c + d)): seen[c + d] = true; queue.append(c + d)
			cut += all - queue.size(); sizes[floors] = true; foes += s.foes.size()
			for c in s.furniture: types[s.furniture[c]["type"]] = true
			for c in s.things: types[s.things[c]["id"]] = true; notes += int(s.things[c].get("text", "") == Burrows.LIST[p.burrows[k]]["notes"][0])
			kinds[p.burrows[k]] = types.size()
		ok(keys.size() == 5 and kinds.size() == 5 and near >= 8.0, "seed %d: five of them, %.0f sectors apart at least" % [sd, near])
		ok(cut < 12 and sizes.size() == 5 and notes == 5 and foes >= 15, "cut off %d, sizes %s, notes %d, dead %d, kinds of things %s" % [cut, sizes.keys(), notes, foes, kinds])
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
	p.position = w.center_of(c); await wait(0.3); ok(p.near_note == c, "a map on the wall"); m.read_note(); ok(U.known and w.plan.stops[key]["name"] in m.page, "read it"); m.close_text(); m.hud.toggle_world_map(); await wait(0.2); ok(m.hud.map.visible, "the lines are on my map"); m.hud.toggle_world_map()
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
## 멈춰 선 막차: 안에 좀비가 가득하고, 옆 선로는 비어 있어서 지나갈 수 있어요
func train(m) -> void:
	var p: Region = m.world.plan; var n := 0; var full := 0; var shut := 0; var ways := 0; var blocked := 0; var crowd := 0; var at_stop := 0
	for k in p.trains:
		n += 1; at_stop += int(p.stops.has(k))
		if Subway.folk(p, Subway.down(k)) != "": continue
		var s := Sector.generate(p, Subway.down(k)); var o := Vector2i(s.ox, s.oy); var row: int = p.trains[k]; var inside := 0; var doors := 0
		for f in s.foes: inside += int(Subway.train_row(p, Vector2i(f[0], f[1])) >= 0)
		for x in range(Subway.TRAIN_X, Subway.TRAIN_END + 1): for y in [row, row + 3]: doors += int(s.tiles[y * 64 + x] in ["d", "o"]); shut += int(s.tiles[y * 64 + x] == "d")
		if doors < 12: ok(false, "doors %d at %s" % [doors, k])
		crowd += inside; full += int(inside >= 14)
		# 옆 선로로 끝에서 끝까지
		var free := 32 if row == 28 else 28; var queue: Array[Vector2i] = [o + Vector2i(4, free + 1)]; var seen := {queue[0]: true}
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS: if not seen.has(c + d) and s.has(c + d) and s.tile_at(c + d) == "f": seen[c + d] = true; queue.append(c + d)
		blocked += int(not seen.has(o + Vector2i(59, free + 1)))
	print(n, " trains, ", at_stop, " at stations, ", crowd / maxi(1, n), " in each"); ok(n > 25 and at_stop > 15, "trains stopped all over (%d, %d at stations)" % [n, at_stop]); ok(full >= n * 0.7, "packed (%d of %d)" % [full, n]); ok(blocked == 0, "one can walk past (%d blocked)" % blocked)
	# 문을 열면 쏟아져 나와요
	var key := Vector2i(-1, -1); var w = m.world; var pl = m.player
	for k in p.trains: if key.x < 0 and p.stops.has(k) and p.trains[k] == 32 and Subway.folk(p, Subway.down(k)) == "": key = k
	m.wildlife.auto = false; m.people.auto = false; pl.level = 0; pl.position = w.center_of(Subway.down(key) * 64 + Vector2i(31, 38)); await wait(1.5)
	var held: Array = m.zombies.get_children().filter(func(z): return Subway.train_row(p, w.cell_of(z.position)) >= 0); ok(held.size() >= 8, "passengers inside (%d)" % held.size())
	for z in m.zombies.get_children(): if not z in held: z.free()
	pl.health = 100.0; m.view.queue_redraw(); await wait(0.2); ok(m.view._cutaway.x < 0, "a closed train keeps its roof")
	var door := Vector2i(-1, -1); var o := Subway.down(key) * 64
	for x in range(4, 60): if w.tile_at(o + Vector2i(x, 35)) == "d" and absi(x - 31) < absi(door.x - o.x - 31): door = o + Vector2i(x, 35)
	ok(door.x > 0, "a door on the platform side"); pl.position = w.center_of(door + Vector2i(0, 1)); ok(w.toggle_door(door), "opens"); pl.position = w.center_of(door + Vector2i(0, -1)); await wait(0.3); ok(m.view._cutaway == Subway.down(key), "and shows the inside when I step in")
	pl.position = w.center_of(door + Vector2i(0, 4)); w.make_noise(pl.position, 700.0); var out := 0
	for i in 40:
		await wait(0.25); pl.health = 100.0; out = held.filter(func(z): return is_instance_valid(z) and Subway.train_row(p, w.cell_of(z.position)) < 0).size()
		if out >= 2: break
	ok(out >= 2, "they pour out (%d)" % out)
## 승강장을 막고 사는 사람들의 자리
func folk(m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); var n := {}; var close := 0
		for k in p.sites:
			if k.y >= 0: continue
			n[p.sites[k]] = n.get(p.sites[k], 0) + 1; close += int(Traces._cheb(Subway.up(k), p.start_key) <= 40)
		ok(n.size() == 3 and close >= 1, "seed %d: %s, %d within reach" % [sd, n, close])
	var p: Region = m.world.plan; var F = m.forts
	for k in p.sites:
		if k.y >= 0: continue
		var s := Sector.generate(p, k); var f := Traces.fort_plan(p, k); var o := Vector2i(s.ox, s.oy)
		for c in f["gate"] + f["back"]: if s.things.get(c, {}).get("id", "") != "gate": ok(false, "gate %s" % c)
		for c in [f["box"], f["box2"]]: if s.things.get(c, {}).get("id", "") != "offer": ok(false, "box %s" % c)
		var queue: Array[Vector2i] = [o + Vector2i(31, 34)]; var seen := {queue[0]: true}; var leak := false; var ups := 0
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back(); leak = leak or not f["rect"].has_point(c); ups += int(s.tile_at(c) == "^")
			for d in WorldMap.DIRS: if not seen.has(c + d) and s.has(c + d) and "fdo^".contains(s.tile_at(c + d)): seen[c + d] = true; queue.append(c + d)
		if leak or ups < 4 or not s.foes.is_empty(): ok(false, "%s closed %s, stairs %d, foes %d" % [k, not leak, ups, s.foes.size()])
		for e in f["posts"]: if s.tile_at(e[0]) != "f": ok(false, "guard stands at %s" % e[0])
		ok(true, "%s: %s" % [F.title(k), Forts.KINDS[f["kind"]]["people"]])
	ok(F.pen_pal(p.sites.keys().filter(func(k): return k.y >= 0 and String(p.sites[k]).begins_with("fort_"))[0]).y >= 0, "letters above stay above")
## 다가가고, 들어가고, 지나가고, 무너지는 것까지
func guests(m) -> void:
	var p = m.player; var w = m.world; var F = m.forts; m.wildlife.auto = false; m.people.auto = false; F.auto = false; m.cycle.set_process(false); w.mains = false
	for kind in ["market", "crew", "dark"]:
		var k: Vector2i = w.plan.sites.find_key("fort_" + kind); var f: Dictionary = F.plan_of(k); p.level = 0; p.health = 100.0; p.equipped = "fists"; p.light_on = true
		# 땅 위의 계단은 안쪽에서 막아 뒀어요
		var over := Subway.up(k); p.position = w.center_of(over * 64 + Vector2i(32, 32)); await wait(0.6); clear_out(m); var top := hole(m, over); F.of(k)["trust"] = 10.0; ok(top.x >= 0 and not m.underground.cross(top) and p.position.y > 0.0, kind + ": stairs are shut")
		p.position = w.center_of(k * 64 + Vector2i(-9, 33)); p.health = 100.0; await wait(1.6); clear_out(m); ok(w.deep and F.here.has(k) and F.here[k]["folk"].size() >= 5, "%d people" % (F.here[k]["folk"].size() if F.here.has(k) else 0))
		F.of(k)["trust"] = Forts.KINDS[kind]["trust"]
		if kind == "dark":
			ok(F.mood(k) == 0, "a light makes me one of them"); p.light_on = false; ok(F.mood(k) >= 2, "dark is good manners")
		elif kind == "crew":
			ok(F.mood(k) < 3, "strangers wait"); F.of(k)["trust"] = 45.0
		p.position = w.center_of(k * 64 + Vector2i(1, 33)); p.health = 100.0
		for i in 20:
			await wait(0.2); clear_out(m)
			if F.gate_open(k): break
		ok(F.gate_open(k), "%s opens: '%s'" % [kind, F.barred(k)]); ok(p.health >= 99.0, "nobody shot me")
		p.position = w.center_of(k * 64 + Vector2i(31, 37)); await wait(0.8); ok(F.inside(k, p.position) and not F.gate_open(k), "shut behind me"); ok(p.health >= 99.0, "welcome inside")
		var lit: int = m.underground.lamps().size(); ok((lit > 6) == (kind != "dark"), "%d lamps" % lit)
		if kind == "dark": p.light_on = true; await wait(0.6); ok(F.here[k]["rule"] > 0.0, "lights bother them"); p.light_on = false
		var ask = Forts.FortAsk.new(F, k, F.here[k]["folk"].filter(func(z): return z.kid == 0)[0]); ask.player = p; ok(ask.acts().size() >= 3 and ask.text().contains(F.title(k)), "talk"); F.of(k)["trust"] = 70.0; var labels := []
		for a in ask.acts(): labels.append(a[0])
		ok(ask.acts().size() > 4, "%s" % [labels])
		p.position = w.center_of(k * 64 + Vector2i(58, 33)); await wait(0.6); ok(F.gate_open(k), "the far gate lets me through"); p.position = w.center_of(k * 64 + Vector2i(63, 33)); await wait(1.0); ok(not F.inside(k, p.position), "out the other side")
		ok(F.bearing(Vector2(w.center_of(over * 64)), F.gate_at(k)).contains("조금"), "directions go by the street above")
		F.besiege(k); var men := get_nodes_in_group("raiders").filter(func(z): return z.has_meta("siege")); var n: int = men.size(); ok(n >= 8, "they come down the line (%d)" % n); for z in men: z.free()
		F.here[k]["kills"] = 0; F.of(k)["siege"] = 0.0; F.fall(k, 3); F.here.erase(k); F._ruin(k); ok(w.walkable(f["gate"][0], 0) and w.walkable(f["back"][0], 0), "after the end the way is open"); ok(w.zone_of(f["gate"][0] + Vector2i(5, 0)) < 0, "and not safe")
## 궤도차가 달릴 선로: 구역마다 이어지고, 갈림길에서 고르고, 한쪽 선로는 거의 어디나 살아 있어요
func rails(m) -> void:
	var w = m.world; var p: Region = w.plan; var bad := 0; var ends := 0; var n := 0; var forks := 0
	for k in p.rails:
		var bits: int = p.rails[k]; var o := Vector2(Subway.down(k)) * 64.0
		for i in Subway.tracks(bits).size():
			var line := Subway.tracks(bits)[i]; var long := Railcar.length(line)
			for sg in [1.0, -1.0]:
				n += 1
				var on := {"key": Subway.down(k), "line": i, "s": long * 0.5, "sign": sg, "at": (o + Railcar.along(line, long * 0.5)[0]) * 48.0, "way": Railcar.along(line, long * 0.5)[1] * sg}
				var far := Railcar.advance(w, on, long * 0.5 + 1.0)
				var tip: Vector2 = line[-1] if sg > 0.0 else line[0]
				if far.is_empty(): ends += 1; bad += int(tip.x < 1.0 or tip.x > 63.0 or tip.y < 1.0 or tip.y > 63.0); continue
				bad += int(far["way"].dot((far["at"] - on["at"]).normalized()) < 0.2 or absf(far["way"].length() - 1.0) > 0.01 or far["key"] == on["key"])
				var back := Railcar.advance(w, far, -1.6); bad += int(back.is_empty() or back["way"].dot(far["way"]) < 0.95)
				if Railcar.choices(w, far, 1.0).size() > 1: forks += 1
	ok(bad == 0, "every line goes on into the next sector (%d of %d)" % [bad, n]); ok(ends > 4 and forks > 60, "%d dead ends, %d ways into a fork" % [ends, forks])
	# 갈림길에서 기울인 쪽으로
	var got := {}
	for k in p.rails:
		if p.rails[k] != (Subway.E | Subway.W | Subway.SO): continue
		for lean in [0.0, 1.0, -1.0]:
			var on := Railcar.find(w, w.center_of(Subway.down(k) * 64 + Vector2i(1, 33)), Vector2.RIGHT, 2.0)
			for i in 300:
				on = Railcar.fork(w, on, 1.0, lean); var next := Railcar.advance(w, on, 0.25, lean); if next.is_empty(): break
				on = next; if on["key"] != Subway.down(k): break
			got[lean] = Vector2i(on["key"]) - Subway.down(k)
		break
	ok(got == {0.0: Vector2i.RIGHT, 1.0: Vector2i.DOWN, -1.0: Vector2i.RIGHT}, "lean to choose %s" % got)
	# 곧은 터널과 역마다 남은 선로가 있는지
	var shut := 0; var both := 0; var seen := 0; var wrecks := 0; var notes := 0; var v := Vehicle.new(); v.world = w
	var straight: Array = p.rails.keys().filter(func(k): return p.rails[k] == (Subway.E | Subway.W))
	for j in range(0, straight.size(), maxi(1, straight.size() / 160)):
		var k: Vector2i = straight[j]; var s := Sector.generate(p, Subway.down(k)); var open := [true, true]; seen += 1
		wrecks += s.vehicles.filter(func(r): return r["kind"] == "handcar").size()
		for c in s.things: notes += int(s.things[c].get("text", "") == Railcar.DRAWING)
		for x in 64: for t in 2: for y in ([29, 30] if t == 0 else [33, 34]): if not WorldMap.GROUND.contains(s.tiles[y * 64 + x]) and s.things.get(Vector2i(s.ox + x, s.oy + y), {}).get("id", "") != "gate": open[t] = false
		shut += int(not open[0] and not open[1]); both += int(open[0] and open[1])
	ok(shut < seen * 0.12, "one track is open nearly everywhere (%d shut, %d both open of %d)" % [shut, both, seen]); ok(wrecks > 0 and notes > 0, "%d wrecks, %d drawings" % [wrecks, notes]); v.free()
## 만들고, 타고, 부딪히고, 옮기고, 저장해요
func handcar(m) -> void:
	var p = m.player; var w = m.world; m.wildlife.auto = false; m.people.auto = false; m.forts.auto = false; m.cycle.set_process(false)
	# 좌우로 모두 곧고 아무것도 없는 터널 두 구역
	var k := Vector2i(-1, -1)
	for a in w.plan.rails:
		if [a, a + Vector2i.RIGHT].all(func(q): return w.plan.rails.get(q, 0) == (Subway.E | Subway.W) and not w.plan.stops.has(q) and not w.plan.shafts.has(q) and not w.plan.trains.has(q)):
			var s := Sector.generate(w.plan, Subway.down(a)); var s2 := Sector.generate(w.plan, Subway.down(a + Vector2i.RIGHT)); var good := true
			for y in [29, 30, 33, 34]: for x in 64: good = good and s.tiles[y * 64 + x] == "f" and s2.tiles[y * 64 + x] == "f"
			if good and s.vehicles.is_empty() and s2.vehicles.is_empty(): k = Subway.down(a); break
	ok(k.x >= 0, "a clear stretch"); p.level = 0; p.position = w.center_of(k * 64 + Vector2i(10, 31)); await wait(1.0); clear_out(m); p.health = 100.0
	p.facing = Vector2i.UP; p.look = Vector2(1, -1); p.building = true
	ok(not p.build_list().any(func(b): return b["id"] == "handcar"), "not in the list before I know how")
	m.page = ""; p.tree_level["engineer"] = 0; p.near_note = Vector2i(-1, -1); w.put_thing(w.cell_of(p.position) + Vector2i(1, 0), {"id": "note", "rot": 0, "text": Railcar.DRAWING}); p.near_note = w.cell_of(p.position) + Vector2i(1, 0); m.read_note(); ok(not Railcar.can_make(p), "too clumsy yet")
	p.tree_level["engineer"] = 1; m.read_note(); ok(Railcar.can_make(p) and p.build_list()[-1]["id"] == "handcar", "learned from the drawing"); m.close_text()
	p.build_index = p.build_list().size() - 1; p.planks = 0; p.try_build(); ok(p._chore.is_empty(), "needs things"); p.planks = 9; p.parts = 9; p.scrap = 9
	p.facing = Vector2i(0, 1); p.position = w.center_of(k * 64 + Vector2i(10, 29)); w.set_process(true); var side: Dictionary = Railcar.site(w, k * 64 + Vector2i(10, 24), Vector2.RIGHT); ok(side.has("why"), "only on the rails"); p.try_build(); ok(not p._chore.is_empty(), "working on it")
	p._chore["t"] = 15.9; await wait(0.5); var car: Vehicle = null
	for v in m.vehicles.get_children(): if v.kind == "handcar": car = v
	ok(car != null and p.planks == 3 and p.parts == 3 and p.scrap == 3, "built"); if car == null: return
	ok(absf(car.position.y / 48.0 - (k.y * 64 + 30)) < 0.05 and absf(car.heading.x) > 0.99, "it stands on the north track"); ok(p.can_stand_here(), "and not on me")
	p.near_vehicle = car; p.vehicle = null; ok(p.use_vehicle() and p.vehicle == car, "on board"); car.heading = Vector2.RIGHT; car.rail = {}; p.stamina = p.max_stamina(); var from := car.position; p.set_physics_process(false); p.set_process(false)
	for i in 240: car.step(1.0 / 60.0, 1.0, 0.0)
	var fast := car.speed; ok(fast > 300.0 and car.position.x - from.x > 600.0 and absf(car.position.y - from.y) < 0.5, "it rolls (%.0f)" % fast); ok(p.stamina < p.max_stamina() - 8.0, "and tires me")
	for i in 60: car.step(1.0 / 60.0, 0.0, 0.0)
	ok(car.speed > fast * 0.8, "iron wheels keep rolling (%.0f)" % car.speed)
	for i in 200: car.step(1.0 / 60.0, -1.0 if car.speed > 0.0 else 0.0, 0.0)
	ok(car.speed <= 0.0, "brake"); 
	for i in 90: car.step(1.0 / 60.0, -1.0, 0.0)
	ok(car.speed < -100.0, "and back again"); car.speed = 0.0; p.exhausted = true
	for i in 400: car.step(1.0 / 60.0, 1.0, 0.0)
	ok(car.speed < 240.0, "worn out, half as fast (%.0f)" % car.speed); p.exhausted = false; p.stamina = p.max_stamina()
	# 앞이 막히면
	car.position = Vector2((k.x * 64 + 8) * 48.0, (k.y * 64 + 30) * 48.0); car.rail = {}; car.speed = 0.0; var wall := k * 64 + Vector2i(30, 30); w.put_thing(wall, {"id": "heap_boards", "rot": 1}); var hp := car.hp
	for i in 400: car.step(1.0 / 60.0, 1.0, 0.0)
	ok(car.speed < 60.0 and car.position.x / 48.0 < wall.x - 0.9 and car.position.x / 48.0 > wall.x - 2.0 and car.hp < hp, "stops at a heap (%.1f, hp %.0f)" % [wall.x - car.position.x / 48.0, car.hp]); car.speed = 0.0
	# 옆 선로로 옮겨서 지나가기
	var ask := Railcar.CarAsk.new(car); ask.player = p; ask.world = w; ask.main = m; ok(ask.alive() and ask.acts().size() == 1 and ask.text().contains("옆 선로"), "only lifting while aboard"); ask.pressed(1, false); p._chore["t"] = 99.0; p._work_chore(0.1)
	ok(absf(car.position.y / 48.0 - (k.y * 64 + 34)) < 0.05, "over to the other track"); var x0 := car.position.x
	for i in 200: car.step(1.0 / 60.0, 1.0, 0.0)
	ok(car.position.x > x0 + 500.0, "past the heap")
	# 구역의 경계를 넘어서
	for i in 1500:
		p.position = car.position; w.focus(p.position); car.step(1.0 / 60.0, 1.0, 0.0)
		if w.sector_key(w.cell_of(car.position)).x > k.x: break
	ok(w.sector_key(w.cell_of(car.position)).x == k.x + 1, "into the next sector"); car.speed = 0.0
	# 좀비는 치고 지나가요
	var z: Zombie = m.make_zombie_at(car.position + Vector2(260, 0)); z.set_physics_process(false); z.set_process(false); var life: float = z.health
	for i in 200: car.step(1.0 / 60.0, 1.0, 0.0)
	ok(not is_instance_valid(z) or z.is_queued_for_deletion() or z.health < life, "it hits what stands on the line")
	# 저장하고 다시
	car.speed = 0.0; var rec := car.to_record(); var again := Vehicle.new(); again.world = w; again.from_record(rec); ok(again.kind == "handcar" and again.position.distance_to(car.position) < 0.1, "remembered"); again.free()
	p.set_physics_process(true); p.set_process(true); ok(p.dismount() and p.vehicle == null and p.can_stand_here(), "off again"); await wait(0.3)
	# 선로반이 가르쳐 줘요
	p.skills.erase("railcar"); var ck: Vector2i = w.plan.sites.find_key("fort_crew"); m.forts.of(ck)["trust"] = 80.0; p.position = w.center_of(ck * 64 + Vector2i(31, 38)); await wait(1.6); clear_out(m); p.health = 100.0
	var talk = Forts.FortAsk.new(m.forts, ck, m.forts._speaker(ck)); talk.player = p; talk.world = w; talk.main = m; var found := false
	for a in talk.acts(): if a[0].begins_with("선로에서 굴릴"): a[1].call(); found = true; break
	ok(found and Railcar.can_make(p), "the crew shows me how")
	# 문 앞에 다가가면 열어 줘요
	p.position = w.center_of(ck * 64 + Vector2i(-14, 33)); await wait(1.0); clear_out(m); var ride: Vehicle = m.place_handcar(Railcar.find(w, w.center_of(ck * 64 + Vector2i(-12, 33)), Vector2.RIGHT, 1.6)); p.near_vehicle = ride; p.use_vehicle(); ride.heading = Vector2.RIGHT; ride.rail = {}; var passed := false
	for i in 200:
		for j in 6: ride.step(1.0 / 60.0, 1.0 if ride.speed < 260.0 else 0.0, 0.0)
		p.position = ride.position; await process_frame
		if ride.position.x / 48.0 > ck.x * 64 + 66: passed = true; break
	ok(passed, "through the crew's station on the south track (%.1f)" % (ride.position.x / 48.0 - ck.x * 64))
