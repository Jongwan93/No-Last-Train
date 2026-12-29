extends "res://tests/base.gd"
## 경찰과 소방 본부 (civic.gd), 외딴 벌판의 초대형 감옥 (bigjail.gd)
func boot() -> Node: return super.boot()
func reach(s: Sector, from: Vector2i) -> Dictionary:
	var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var nb: Vector2i = c + d
			if not seen.has(nb) and s.has(nb) and ".,:f^vod".contains(s.tile_at(nb)): seen[nb] = true; queue.append(nb)
	return seen
func named(s: Sector, id: String) -> int: return s.things.values().filter(func(t): return t.get("m", t["id"]) == id).size()
## 도시마다 본부가 하나씩 시내에 있고, 정면이 큰길을 봐요. 감옥은 하나뿐이고 어느 마을에서도 멀어요
func plan0(_m) -> void: await _plan([777, 5, 99])
func plan1(_m) -> void: await _plan([1, 42, 12])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var n := {}; var bad := []
		for one in p.grands:
			if not one["kind"] in ["cop", "fire"]: continue
			var t: Dictionary = p.towns[one["town"]]; var k: Vector2i = one["at"]; n[one["kind"] + one["name"]] = true; var to: Vector2i = k + (Vector2i.DOWN if one["face"] == 2 else Vector2i.RIGHT)
			if p.town_at(k) != t or not one["face"] in [2, 3] or p.roads_at(to) & (2 if one["face"] == 2 else 1) == 0 or p.is_wet(k) or p.sites.has(k) or p.stops.has(k) or p.canals.has(k) or p.lines.has(k) or p.venues.has(k) or p.places[k] != "hq_" + one["kind"] or k == p.start_key: bad.append([k, one["kind"]])
		ok(n.size() == 44 and bad.is_empty(), "seed %d: %d headquarters in 22 cities %s" % [sd, n.size(), bad])
		var jails: Array = p.grands.filter(func(o): return o["kind"] == "jail"); ok(jails.size() == 1, "one great prison"); if jails.is_empty(): continue
		var j: Dictionary = jails[0]; var far := Garrison.gap(p, Rect2i(j["at"], j["size"])); var metro := Vector2(p.towns[0]["x"], p.towns[0]["y"]); var d := (Vector2(j["at"]) + Vector2(4, 3.5)).distance_to(metro); var cells := 0
		for y in 7: for x in 8:
			var k: Vector2i = j["at"] + Vector2i(x, y); cells += int(p.places[k] == "jl_cell"); if p.ports.get(k) != j or p.kind_at(k) != Region.WILD or p.is_wet(k) or p.sites.has(k) or p.lines.has(k) or p.shafts.has(k): bad.append(k)
		ok(far >= 5.0 and d < 70.0 and cells == 12 and bad.is_empty(), "%.0f sectors from any town, %.0f from the largest city, %d of cells %s" % [far, d, cells, bad])
		var back: Vector2i = j["way"][-1][0]; var seen := {back: true}; var queue := [back]; var met := false      # 그 길을 따라가면 마을이 나와요
		while not queue.is_empty() and not met:
			var k: Vector2i = queue.pop_back(); met = not p.town_at(k).is_empty()
			for e in [[Vector2i.RIGHT, 2, k], [Vector2i.LEFT, 2, k + Vector2i.LEFT], [Vector2i.DOWN, 1, k], [Vector2i.UP, 1, k + Vector2i.UP]]:
				if p.has(k + e[0]) and p.roads_at(e[2]) & e[1] and not seen.has(k + e[0]): seen[k + e[0]] = true; queue.append(k + e[0])
		ok(met, "a road leads there"); var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
## 본부 마흔넷: 길에서 걸어 들어가 로비와 안쪽 방, 차고와 뒷마당까지 닿아요. 도시의 길은 그대로예요
func hq0(_m) -> void: await _hq(0, 8)
func hq1(_m) -> void: await _hq(8, 15)
func hq2(_m) -> void: await _hq(15, 22)
func _hq(from: int, to: int) -> void:
	var p := Region.new(777); var names: Array = Civic.LOOK.keys().slice(from, to)
	for one in p.grands:
		if not one["kind"] in ["cop", "fire"] or not one["name"] in names: continue
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"]); var ms := Time.get_ticks_msec() - t0
		var at := func(u: float, v: float) -> Vector2i: return Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
		var seen := reach(s, at.call(30, 1)); var road := 0; var cop: bool = one["kind"] == "cop"; var miss := []
		for i in range(8, 60): road += int(s.paving[i * 64 + 1] != Sector.WALK) + int(s.paving[64 + i] != Sector.WALK)      # 차선도 길이에요
		for r in ([Rect2i(12, 13, 30, 9), Rect2i(12, 23, 9, 12), Rect2i(22, 23, 12, 12), Rect2i(35, 23, 7, 6), Rect2i(44, 16, 10, 19), Rect2i(10, 45, 44, 8)] if cop else [Rect2i(16, 15, 28, 18), Rect2i(46, 15, 11, 8), Rect2i(46, 24, 11, 11), Rect2i(16, 38, 40, 4), Rect2i(16, 1, 40, 12)]):
			var hit := 0
			for y in r.size.y: for x in r.size.x: hit += int(seen.has(at.call(r.position.x + x, r.position.y + y)))
			if hit < r.get_area() * 0.3: miss.append([r, hit])
		var cars: int = s.vehicles.filter(func(v): return v["kind"] in (["police"] if cop else ["firetruck", "ambulance"])).size()
		ok(miss.is_empty() and road > 70 and s.loot.size() >= 3, "%s: every room open %s, city roads kept (%d), %d finds" % [Airport.title(one), miss, road, s.loot.size()])
		ok(cars >= (9 if cop else 5) and (named(s, "copstar") == 1 and named(s, "coplamp") == 2 and named(s, "radiomast") == 1 and named(s, "policerack") >= 3 and named(s, "holdcage") == 1 and named(s, "wallscreen") == 1 if cop else named(s, "gearrack") == 2 and named(s, "firebell") == 1 and named(s, "laddertruck") == 1 and named(s, "firehelmet") == 1) and ms < 1500, "%d of its own cars, fitted out, %d ms" % [cars, ms])
	var looks := {}
	for one in p.grands: if one["kind"] == "cop": looks[str(Grand.book(one)["blocks"])] = true
	ok(looks.size() == 22 and Art.has("cv_cop_0") and Art.has("cv_fire_21"), "%d different police buildings" % looks.size()); await process_frame
## 동네의 작은 경찰서와 소방서 앞에도 순찰차와 소방차가 서 있어요
func corner(_m) -> void:
	var p := Region.new(777); var seen := {"police": 0, "fire": 0}; var none := []
	for k in p.places:
		var what: String = p.places[k]
		if not seen.has(what) or seen[what] >= 9: continue
		seen[what] += 1; var s := Sector.generate(p, k)
		var n: int = s.vehicles.filter(func(v): return v["kind"] == ("police" if what == "police" else "firetruck")).size()
		if n == 0: none.append([what, k])
	ok(seen["police"] >= 4 and seen["fire"] >= 4 and none.is_empty(), "%s small stations, none without its own cars %s" % [seen, none]); await process_frame
## 감옥: 정문에서 걸어서 관제탑, 식당, 수용동 스물넷, 작업장까지. 담과 울타리는 끊긴 데 말고는 이어져요
func jail(_m) -> void:
	var p := Region.new(777); var one: Dictionary = p.grands.filter(func(o): return o["kind"] == "jail")[0]; var tiles := {}; var things := {}; var blocks := []; var slow := 0; var loot := 0; var shut := 0; var things_at := {}
	for i in 56:
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % 8, i / 8)); slow = maxi(slow, Time.get_ticks_msec() - t0)
		for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
		for c in s.things: var id: String = s.things[c].get("m", s.things[c]["id"]); things[id] = things.get(id, 0) + 1; things_at[c] = id
		blocks.append_array(s.buildings.filter(func(b): return b["type"] == "cellblock")); loot += s.loot.size()
		for c in s.things: if s.tile_at(c) == "J" and s.things[c].get("under") == "f": s.set_tile(c, "f")
		for b in s.buildings: shut += int(not Buildings._all_reachable(s, Buildings.rect_of(b)))
	var at := func(u: float, v: float) -> Vector2i: return Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
	var seen := {at.call(257, 8): true}; var queue := seen.keys()
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var q: Vector2i = c + d
			if not seen.has(q) and ".,:fod^v".contains(tiles.get(q, "#")): seen[q] = true; queue.append(q)
	var cells := 0; var open := 0
	for b in blocks:
		cells += Prison.cells_of(b).size() * int(b["roof"]); var hit := 0
		for y in b["h"]: for x in b["w"]: hit += int(seen.has(Vector2i(b["x"] + x, b["y"] + y)))
		open += int(hit > 150)
	ok(shut == 0, "no door opens onto a stairwell (%d)" % shut)
	ok(blocks.size() == 24 and open == 24 and cells >= 1400, "%d cellblocks, %d open to walk in, %d cells" % [blocks.size(), open, cells])
	for e in [["the hall", 262, 110], ["the visiting room", 224, 104], ["the tower", 257, 226], ["the mess", 257, 344], ["the kitchen", 257, 366], ["the long corridor", 197, 200], ["the other corridor", 316, 300], ["the chapel", 220, 290], ["the yard", 100, 350], ["the workshops", 257, 424]]:
		var hit := 0
		for y in range(-3, 4): for x in range(-3, 4): hit += int(seen.has(at.call(e[1] + x, e[2] + y)))
		ok(hit > 12, "%s can be reached (%d)" % [e[0], hit])
	var gaps := 0; var wall := 0
	for u in range(15, 497): for v in [78, 433]: gaps += int(things_at.get(at.call(u, v), "") in ["", "cinder"] and tiles[at.call(u, v)] != "J"); wall += int(things_at.get(at.call(u, v), "") == "pwall")
	for v in range(79, 433): for u in [15, 496]: gaps += int(things_at.get(at.call(u, v), "") in ["", "cinder"]); wall += int(things_at.get(at.call(u, v), "") == "pwall")
	ok(wall > 1500 and gaps in range(4, 12), "%d cells of wall, %d of breach" % [wall, gaps]); ok(things.get("watchpost", 0) >= 14 and things.get("pgateopen", 0) == 13 and loot >= 8, "%d watchtowers, gate %d, %d finds" % [things.get("watchpost", 0), things.get("pgateopen", 0), loot])
	ok(slow < 1500, "%d ms at worst" % slow); await process_frame
## 감방과 조작반이 작은 교도소와 똑같이 움직여요. 가까운 동에만 갇힌 놈이 있어요
func cells(m) -> void:
	var w = m.world; var p = m.player; var J = m.prison; var one: Dictionary = w.plan.grands.filter(func(o): return o["kind"] == "jail")[0]; p.ghost = true
	p.position = w.center_of(Vector2i(Airport.spot(one, 120.5, 158.5).floor())); w.focus(p.position); await wait(3.0); var key: Vector2i = w.sector_key(w.cell_of(p.position))
	ok(w.plan.places[key] == "jl_cell" and J._blocks.has(key) and J._blocks[key].size() == 2, "two cellblocks known here"); if not J._blocks.has(key): return
	J._scan(); var held := 0
	for z in m.zombies.get_children(): held += int(z.has_meta("cell"))
	ok(held > 4 and held < 110, "%d locked in nearby" % held); ok(not w.homes.has(key), "no one owns the great prison")
	var b: Dictionary = J._blocks[key][0]; var doors: Array = Prison.cells_of(b).keys(); ok(w.grilles.has(doors[0]) and w.tile_at(doors[0]) == "d", "bars across the cells"); J.open_cell(doors[0]); ok(w.tile_at(doors[0]) == "o", "one cell opened"); J.pull_all(b, true)
	ok(doors.all(func(d): return w.tile_at(d) == "o"), "the lever opens them all"); p.position = w.center_of(w.start_cell); w.focus(p.position); await wait(2.0); ok(not J._blocks.has(key), "forgotten when far away")
