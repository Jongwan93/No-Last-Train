extends "res://tests/base.gd"
## 큰 도시 열 곳 바깥의 대학 (campus.gd)
func boot() -> Node: return super.boot()
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
func plan2(_m) -> void: await _plan([12, 99])
## 큰 도시마다 하나씩, 도시를 잡아먹지 않고 바깥에. 다른 시설도 그대로예요
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var names := {}; var bad := []; var n := {}
		for one in p.grands:
			n[one["kind"]] = n.get(one["kind"], 0) + 1
			if one["kind"] != "univ": continue
			names[one["name"]] = true; var t: Dictionary = p.towns[one["town"]]; var near := INF
			for y in one["size"].y: for x in one["size"].x:
				var k: Vector2i = one["at"] + Vector2i(x, y); near = minf(near, Vector2(k).distance_to(Vector2(t["x"], t["y"])) - t["r"])
				if p.kind_at(k) != Region.WILD or p.is_wet(k) or p.lines.has(k) or p.sites.has(k) or p.ports.get(k) != one or not str(p.places[k]).begins_with("uc_"): bad.append(k)
			if near > 26.0 or one["way"].is_empty(): bad.append([one["name"], near])
		ok(names.size() == 10 and bad.is_empty(), "seed %d: %d campuses just outside the big cities %s" % [sd, names.size(), bad]); ok(n["mall"] == 10 and n["rail"] == 20 and n["jail"] == 1 and n["cop"] == 22 and n["fire"] == 22 and n["elem"] == 52 and n["high"] == 22 and n["temple"] == 1, "everything else still there")
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
func walk0(_m) -> void: await _walk(0, 3)
func walk1(_m) -> void: await _walk(3, 6)
func walk2(_m) -> void: await _walk(6, 8)
func walk3(_m) -> void: await _walk(8, 10)
## 정문에서 걸어서 모든 건물의 모든 방에 닿아요. 물은 막혀 있어요
func _walk(from: int, to: int) -> void:
	var p := Region.new(777); var looks := {}
	for one in p.grands:
		if one["kind"] != "univ": continue
		looks[str(Campus.PLAN[one["name"]])] = true; var name: String = one["name"]
		if not name in Campus.PLAN.keys().slice(from, to): continue
		var tiles := {}; var things := {}; var slow := 0; var loot := 0; var notes := 0; var size: Vector2i = one["size"]
		for i in size.x * size.y:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x)); slow = maxi(slow, Time.get_ticks_msec() - t0); loot += s.loot.size()
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things: var id: String = s.things[c].get("m", s.things[c]["id"]); things[id] = things.get(id, 0) + 1
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		var start: Vector2i = at.call(160, 12); var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var q: Vector2i = c + d
				if not seen.has(q) and ".,:fod^v".contains(tiles.get(q, "#")): seen[q] = true; queue.append(q)
		var shut := []; var rooms := 0; var wet := 0
		for cv in 16: for cu in 20:
			var c := Campus.at(name, cu, cv); var hit := 0; rooms += int(Campus.HOUSE.contains(c))
			for y in 16: for x in 16: hit += int(seen.has(at.call(cu * 16 + x, cv * 16 + y))); wet += int(c == "w" and tiles.get(at.call(cu * 16 + x, cv * 16 + y), "") == "~")
			if c != "w" and hit < 70: shut.append([c, cu, cv, hit])
		ok(shut.is_empty() and rooms >= 60, "%s: %d rooms, all open %s" % [Campus.title(one), rooms, shut]); ok((wet > 1500) == Campus.PLAN[name].any(func(r): return r.contains("w")), "%d cells of water" % wet)
		ok(things.get("almamater", 0) == 1 and things.get("namestone", 0) == 1 and things.get("bookstack", 0) >= 20 and things.get("classdesks", 0) >= 20 and things.get("bedset", 0) >= 8 and loot >= 15 and slow < 1500 and Art.has("uc_%d" % one["look"]), "%d shelves, %d desk rows, %d beds, %d finds, slowest %d ms" % [things.get("bookstack", 0), things.get("classdesks", 0), things.get("bedset", 0), loot, slow])
	ok(looks.size() == 10, "%d different campuses" % looks.size()); await process_frame
