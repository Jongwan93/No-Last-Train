extends "res://tests/base.gd"
## 짓다 만 공사판 (shells.gd)
func boot() -> Node: return super.boot()
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
## 거의 모든 마을에 하나씩, 도시에는 몇 곳만
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var small := 0; var big := 0; var kinds := {}; var bad := []
		for one in p.grands:
			if one["kind"] != "shell": continue
			var k: Vector2i = one["at"]; var to: Vector2i = k + (Vector2i.DOWN if one["face"] == 2 else Vector2i.RIGHT); kinds[one["look"]] = true
			if Villages.LIST.has(one["name"]): small += 1
			else: big += 1
			if p.town_at(k) != p.towns[one["town"]] or p.places[k] != "cs_shell" or p.roads_at(to) & (2 if one["face"] == 2 else 1) == 0 or p.is_wet(k) or p.sites.has(k) or p.stops.has(k) or k == p.start_key: bad.append(k)
		ok(small >= 24 and big >= 5 and big <= 9 and kinds.size() == 5 and bad.is_empty(), "seed %d: %d in villages, %d in cities, %d kinds %s" % [sd, small, big, kinds.size(), bad])
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
## 정문으로 들어가 마당과 뼈대 안까지 걸어서 닿고, 저마다의 물건이 있어요
func inside(_m) -> void:
	var p := Region.new(777); var want := {"flats": [Rect2i(12, 31, 22, 18), Rect2i(45, 33, 14, 16)], "homes": [Rect2i(12, 13, 11, 9), Rect2i(46, 35, 11, 9)], "hall": [Rect2i(12, 23, 44, 28)], "pit": [Rect2i(32, 18, 10, 30)], "resort": [Rect2i(11, 33, 48, 11), Rect2i(11, 46, 12, 9)]}; var jib := 0
	for one in p.grands:
		if one["kind"] != "shell": continue
		var kind: String = Shells.TYPES[one["look"]]; var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"]); var ms := Time.get_ticks_msec() - t0
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		var start: Vector2i = at.call(37, 5); var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var q: Vector2i = c + d
				if not seen.has(q) and s.has(q) and ".,:fod^v".contains(s.tile_at(q)): seen[q] = true; queue.append(q)
		var miss := []
		for r in want[kind]:
			var hit := 0
			for y in r.size.y: for x in r.size.x: hit += int(seen.has(at.call(r.position.x + x, r.position.y + y)))
			if hit < r.get_area() * 0.5: miss.append([r, hit])
		var over: int = s.things.keys().filter(func(c): return Traces.THINGS[s.things[c]["id"]].get("solid", false) != (s.tile_at(c) == "J")).size(); ok(over == 0, "nothing grows through the things (%d)" % over)
		var n := {}
		for t in s.things.values(): n[t.get("m", "")] = n.get(t.get("m", ""), 0) + 1
		jib += int(Grand.book(one)["signs"].any(func(e): return e["what"] == "jib"))
		ok(miss.is_empty() and n.get("hoarding", 0) >= 9 and n.get("excavator", 0) >= 1 and n.get("scafftower", 0) + n.get("rebarpile", 0) >= 1 and s.loot.size() >= 3 and ms < 900, "%s: open %s, %d panels, %d diggers, %d finds, %d ms" % [Shells.title(one), miss, n.get("hoarding", 0), n.get("excavator", 0), s.loot.size(), ms])
	ok(jib >= 5, "%d tower cranes" % jib); await process_frame
