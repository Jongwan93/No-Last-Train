extends "res://tests/base.gd"
## 큰 도시 열 곳 바깥의 대형 쇼핑몰 (malls.gd)
func boot() -> Node: return super.boot()
## 큰 도시마다 하나씩, 도시를 잡아먹지 않고 바로 바깥에. 길이 이어지고, 다른 시설도 그대로예요
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
func plan2(_m) -> void: await _plan([12, 99])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var names := {}; var bad := []; var n := {}
		for one in p.grands:
			n[one["kind"]] = n.get(one["kind"], 0) + 1
			if one["kind"] != "mall": continue
			names[one["name"]] = true; var t: Dictionary = p.towns[one["town"]]; var near := INF
			for y in one["size"].y: for x in one["size"].x:
				var k: Vector2i = one["at"] + Vector2i(x, y); near = minf(near, Vector2(k).distance_to(Vector2(t["x"], t["y"])) - t["r"])
				if p.kind_at(k) != Region.WILD or p.is_wet(k) or p.lines.has(k) or p.sites.has(k) or p.ports.get(k) != one or not str(p.places[k]).begins_with("ml_"): bad.append(k)
			if near > 12.0 or one["way"].is_empty() or not one["face"] in [2, 3]: bad.append([one["name"], near, one["face"]])
		ok(names.size() == 10 and bad.is_empty(), "seed %d: %d malls just outside the big cities %s" % [sd, names.size(), bad]); ok(n["rail"] == 20 and n["jail"] == 1 and n["cop"] == 22 and n["fire"] == 22 and n["church"] == 21 and n["temple"] == 1, "everything else is still there %s" % n)
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
## 정문으로 들어가 복도를 지나 가게와 큰 매장, 식당가까지 모두 걸어서 닿아요
func walk0(_m) -> void: await _walk(0, 4)
func walk1(_m) -> void: await _walk(4, 7)
func walk2(_m) -> void: await _walk(7, 10)
func _walk(from: int, to: int) -> void:
	var p := Region.new(777); var looks := {}
	for one in p.grands:
		if one["kind"] != "mall": continue
		looks[str(Malls.PLAN[one["name"]])] = true
		if not one["name"] in Malls.PLAN.keys().slice(from, to): continue
		var tiles := {}; var things := {}; var slow := 0; var loot := 0; var foes := 0; var cars := 0; var size: Vector2i = one["size"]
		for i in size.x * size.y:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x)); slow = maxi(slow, Time.get_ticks_msec() - t0); loot += s.loot.size(); cars += s.vehicles.size()
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things: var id: String = s.things[c].get("m", s.things[c]["id"]); things[id] = things.get(id, 0) + 1
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		var start: Vector2i = at.call(160, 3); var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var q: Vector2i = c + d
				if not seen.has(q) and ".,:fod^v".contains(tiles.get(q, "#")): seen[q] = true; queue.append(q)
		var shut := []; var shops := 0; var letters := {}
		for cv in 16: for cu in 20:
			var c := Malls.at(one["name"], cu, cv); letters[c] = true; shops += int(c == "s"); var hit := 0
			for y in 16: for x in 16: hit += int(seen.has(at.call(cu * 16 + x, cv * 16 + y)))
			if hit < 70: shut.append([c, cu, cv, hit])
		ok(shut.is_empty() and shops >= 16, "%s: %d shops, every room open %s" % [Malls.title(one), shops, shut]); ok(["A", "B", "F", "X", "h"].all(func(c): return letters.has(c)), "department store, market, food court and glass halls")
		ok(things.get("foodcounter", 0) >= 1 and things.get("mallshelf", 0) >= 12 and things.get("clothrack", 0) >= 12 and things.get("pylonsign", 0) == 1 and cars > 40 and loot >= 15, "%d shelves, %d racks, %d cars, %d finds" % [things.get("mallshelf", 0), things.get("clothrack", 0), cars, loot]); ok(slow < 1500 and Grand.book(one)["blocks"].size() < 250 and Art.has("ml_%d" % one["look"]), "%d ms at worst, %d blocks" % [slow, Grand.book(one)["blocks"].size()])
	ok(looks.size() == 10, "%d different floor plans" % looks.size()); await process_frame
## 안에 서면 지붕이 걷히고, 바깥에서는 다시 덮여요. 좀비가 많아요
func inside(m) -> void:
	var w = m.world; var p = m.player; var one: Dictionary = w.plan.grands.filter(func(o): return o["kind"] == "mall" and o["town"] == 0)[0]; p.ghost = true
	p.position = w.center_of(Vector2i(Airport.spot(one, 168.5, 82.5).floor())); w.focus(p.position); await wait(2.5)
	var c: Vector2i = w.cell_of(p.position); ok(Grand.mask_at(one, c) == 3 and w.plan.places[w.sector_key(c)] == "ml_hall", "under the glass roof"); ok(m.zombies.get_child_count() > 5, "%d of them around" % m.zombies.get_child_count())
