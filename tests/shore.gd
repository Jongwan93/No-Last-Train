extends "res://tests/people.gd"
## 물가의 길: 건너편에 닿는 곧은 다리만 물을 건너요 (shore.gd)
func run() -> void:
	await process_frame
	call(OS.get_cmdline_user_args()[0])
func look(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var ends := []; var turns := []; var wet := 0
		for i in Region.SW * Region.SH:
			var k := Vector2i(i % Region.SW, i / Region.SW)
			if Shore._kept(p, k): continue
			for bit in [1, 2]: wet += int(p.roads[i] & bit != 0 and Shore.soaked(p, k, bit))
			if p.roads_at(k) | p.roads_at(k + Vector2i.LEFT) | p.roads_at(k + Vector2i.UP) == 0 or not p.is_wet(k) or not Shore._drowned(p, k): continue
			var on := Shore.WAY.map(func(d): return Shore._has(p, Shore.edge(k, d)))
			if on.count(true) == 1: ends.append(k)
			elif on.count(true) > 0 and not (on[0] and on[2] or on[1] and on[3]): turns.append(k)
		ok(ends.is_empty(), "seed %d: no road stops out at sea %s" % [sd, ends]); ok(turns.is_empty(), "no corner over the water %s" % [turns]); ok(wet > 0 and wet < 90, "%d blocks of bridge" % wet)
		var seen := {}; var line: Array[Vector2i] = [Vector2i(int(p.towns[0]["x"]), int(p.towns[0]["y"]))]
		for dy in range(-4, 5): for dx in range(-4, 5): if Shore._ways(p, line[0]) == 0 and Shore._ways(p, line[0] + Vector2i(dx, dy)) > 1: line = [line[0] + Vector2i(dx, dy)]
		seen[line[0]] = true; var no := 0
		while no < line.size():
			for d in Shore.WAY: if not seen.has(line[no] + d) and Shore._has(p, Shore.edge(line[no], d)): seen[line[no] + d] = true; line.append(line[no] + d)
			no += 1
		var far: Array = p.towns.filter(func(t): return not range(-3, 4).any(func(dx): return range(-3, 4).any(func(dy): return seen.has(Vector2i(int(t["x"]) + dx, int(t["y"]) + dy)))))
		ok(far.is_empty(), "every town can still be driven to %s" % [far.map(func(t): return t["name"])])
	print("DONE plan FAILS ", fails); quit(fails)
func plan0() -> void: look([777, 1])
func plan1() -> void: look([2, 3, 5])
## 지어 보면: 걷어 낸 변에는 물 위에 길이 없고, 꺾이는 모퉁이는 이가 안 빠져요
func land() -> void:
	var p := Region.new(777); var over := 0; var n := 0; var dry := 0
	for k: Vector2i in p.drowned.keys().slice(0, 24):
		if p.ports.has(k) or p.canals.has(k): continue
		var s := Sector.generate(p, k); var segs := p.segments_near(Rect2(k * 64, Vector2(64, 64))); n += 1
		for bit in [1, 2]:
			if int(p.drowned[k]) & bit == 0: continue
			for i in range(8, 64):
				var c := Vector2i(1, i) if bit == 1 else Vector2i(i, 1); var t: String = s.tiles[c.y * 64 + c.x]
				if p.water_at(k.x * 64 + c.x, k.y * 64 + c.y, segs) == 2: over += int(t == ".")
				else: dry += int(t == ".")
	ok(n > 8 and over == 0, "%d coast blocks, nothing over the water" % n); ok(dry > 0, "the street still runs along the land")
	var bends := 0; var gaps := 0
	for i in Region.SW * Region.SH:
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if bends >= 12 or not p.has(k) or k.x < 1 or k.y < 1 or p.kind_at(k) != Region.WILD or p.ports.has(k) or p.places.has(k) or p.sites.has(k) or p.lines.has(k) or p.ways.has(k) or p.canals.has(k) or not Shore.corner(p, k): continue
		var s := Sector.generate(p, k); bends += 1
		for y in 3: for x in 3: gaps += int(s.tiles[y * 64 + x] != ".")
	ok(bends > 3 and gaps == 0, "%d bends without a missing corner (%d)" % [bends, gaps]); print("DONE land FAILS ", fails); quit(fails)
