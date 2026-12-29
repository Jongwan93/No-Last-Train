extends "res://tests/base.gd"
## 도시마다의 초등학교, 중학교, 고등학교 (schools.gd)
func boot() -> Node: return super.boot()
func reach(s: Sector, from: Vector2i) -> Dictionary:
	var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var q: Vector2i = c + d
			if not seen.has(q) and s.has(q) and ".,:fod^v".contains(s.tile_at(q)): seen[q] = true; queue.append(q)
	return seen
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
func plan2(_m) -> void: await _plan([12, 99])
## 도시 스물두 곳에 셋씩. 저마다 시내의 빈 구역이고 정문 앞에 길이 있어요
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var got := {}; var bad := []
		for one in p.grands:
			if not Schools.WORDS.has(one["kind"]): continue
			var k: Vector2i = one["at"]; var to: Vector2i = k + (Vector2i.DOWN if one["face"] == 2 else Vector2i.RIGHT)
			got[one["name"]] = got.get(one["name"], []) + [one["kind"]]
			if p.town_at(k) != p.towns[one["town"]] or p.places[k] != "sc_" + one["kind"] or p.roads_at(to) & (2 if one["face"] == 2 else 1) == 0 or p.is_wet(k) or p.sites.has(k) or p.stops.has(k): bad.append(k)
		ok(got.size() == 22 and got.values().all(func(v): return v.size() == 3) and bad.is_empty(), "seed %d: three schools in each of %d cities %s" % [sd, got.size(), bad])
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
func rooms0(_m) -> void: await _rooms(0, 8)
func rooms1(_m) -> void: await _rooms(8, 15)
func rooms2(_m) -> void: await _rooms(15, 22)
## 정문에서 운동장을 지나 교실마다 걸어 들어가고, 저마다의 물건이 있어요
func _rooms(from: int, to: int) -> void:
	var p := Region.new(777); var names: Array = Civic.LOOK.keys().slice(from, to); var looks := {}
	var want := {"elem": [[Rect2i(10, 5, 34, 22), Rect2i(11, 37, 48, 3), Rect2i(11, 41, 9, 6), Rect2i(21, 41, 9, 6), Rect2i(31, 41, 9, 6), Rect2i(41, 41, 9, 6), Rect2i(51, 41, 8, 6), Rect2i(11, 49, 12, 6)], {"playtower": 1, "junglegym": 1, "swings": 1, "goalpost": 2, "classdesks": 5, "chalkboard": 4}],
		"mid": [[Rect2i(10, 5, 33, 22), Rect2i(47, 5, 14, 20), Rect2i(10, 36, 33, 3), Rect2i(10, 40, 8, 7), Rect2i(19, 40, 8, 7), Rect2i(28, 40, 7, 7), Rect2i(47, 33, 14, 20)], {"goalpost": 2, "hoopa": 2, "hoopb": 2, "classdesks": 3, "bikerack": 1}],
		"high": [[Rect2i(10, 4, 45, 22), Rect2i(10, 34, 50, 3), Rect2i(10, 38, 9, 5), Rect2i(20, 38, 9, 5), Rect2i(42, 38, 9, 5), Rect2i(10, 45, 11, 10), Rect2i(49, 45, 11, 10)], {"goalpost": 2, "bleacher": 2, "generalstatue": 1, "classdesks": 7, "bikerack": 3, "lunchtable": 2}]}
	for one in p.grands:
		if not want.has(one["kind"]): continue
		looks[str(Grand.book(one)["blocks"])] = true
		if not one["name"] in names: continue
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"]); var ms := Time.get_ticks_msec() - t0
		var at := func(u: float, v: float) -> Vector2i: return Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
		var seen := reach(s, at.call(24 if one["kind"] == "mid" else 33, 3)); var miss := []; var road := 0; var few := []
		for i in range(8, 60): road += int(s.paving[i * 64 + 1] != Sector.WALK) + int(s.paving[64 + i] != Sector.WALK)
		for r in want[one["kind"]][0]:
			var hit := 0
			for y in r.size.y: for x in r.size.x: hit += int(seen.has(at.call(r.position.x + x, r.position.y + y)))
			if hit < r.get_area() * 0.3: miss.append([r, hit])
		for id in want[one["kind"]][1]:
			var n: int = s.things.values().filter(func(t): return t.get("m", "") == id).size()
			if n < want[one["kind"]][1][id]: few.append([id, n])
		ok(miss.is_empty() and few.is_empty() and road > 70 and s.loot.size() >= 3 and ms < 1500 and Art.has("sc_%s_%d" % [one["kind"], one["look"]]), "%s: open %s, fitted %s, roads %d, %d finds, %d ms" % [Schools.title(one), miss, few, road, s.loot.size(), ms])
	ok(looks.size() == 66, "%d different schools" % looks.size()); await process_frame
