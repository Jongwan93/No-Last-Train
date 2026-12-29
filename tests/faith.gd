extends "res://tests/base.gd"
## 도시마다 하나씩 있는 교회 (faith.gd), 차이나타운 옆 산 위의 절과 큰 불상 (temple.gd, relief.gd)
func boot() -> Node: return super.boot()
func reach(tiles: Dictionary, from: Vector2i) -> Dictionary:
	var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var q: Vector2i = c + d
			if not seen.has(q) and ".,:fod^v".contains(tiles.get(q, "#")): seen[q] = true; queue.append(q)
	return seen
func gather(s: Sector, tiles: Dictionary, things: Dictionary) -> void:
	for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
	for c in s.things: things[c] = s.things[c].get("m", s.things[c]["id"])
## 도시 스물하나에 교회 하나씩, 제일 큰 도시에는 산과 절. 차이나타운은 산기슭에 붙어요
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
func plan2(_m) -> void: await _plan([12, 99])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var names := {}; var bad := []
		for one in p.grands:
			if one["kind"] != "church": continue
			var t: Dictionary = p.towns[one["town"]]; var k: Vector2i = one["at"]; names[one["name"]] = true; var to: Vector2i = k + (Vector2i.DOWN if one["face"] == 2 else Vector2i.RIGHT)
			if p.town_at(k) != t or p.places[k] != "fa_church" or not one["face"] in [2, 3] or p.roads_at(to) & (2 if one["face"] == 2 else 1) == 0 or p.is_wet(k) or p.sites.has(k) or p.stops.has(k) or p.lines.has(k): bad.append(k)
		ok(names.size() == 21 and not names.has(p.towns[0]["name"]) and bad.is_empty(), "seed %d: %d churches in as many cities %s" % [sd, names.size(), bad])
		var hills: Array = p.grands.filter(func(o): return o["kind"] == "temple"); ok(hills.size() == 1 and p.relief != null, "one mountain with a temple"); if hills.is_empty(): continue
		var h: Dictionary = hills[0]; var r := Rect2i(h["at"], h["size"]); var gap := INF; var china := INF; var n := 0
		for y in r.size.y: for x in r.size.x:
			var k: Vector2i = r.position + Vector2i(x, y)
			if not p.town_at(k).is_empty() or p.is_wet(k) or p.lines.has(k) or p.sites.has(k): bad.append(k)
		for k in p.places:
			if p.town_at(k) != p.towns[0]: continue
			var d := Vector2(k).distance_to(Vector2(k.clamp(r.position, r.end - Vector2i.ONE))); gap = minf(gap, d)
			if p.places[k] == "chinatown": n += 1; china = minf(china, d)
		ok(bad.is_empty() and n >= 3 and china <= 4.0, "outside the city; %d sectors of Chinatown, the nearest %.1f away %s" % [n, china, bad])
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
## 땅의 높이: 앞쪽 땅이 뒤쪽 땅을 가리지 않고, 화면의 점에서 땅의 칸으로 되돌아와요
func slope(_m) -> void:
	for sd in [777, 42]:
		var r = Region.new(sd).relief; var worst := -INF; var q := r.rect as Rect2i; var off := 0.0; var g := RandomNumberGenerator.new(); g.seed = 4
		for y in range(q.position.y, q.end.y - 1):
			for x in range(q.position.x, q.end.x - 1): worst = maxf(worst, r.at(x + 1, y + 1) - r.at(x, y))
		ok(worst < 32.0 and r.top > 900.0, "rises %d px, never more than %.1f toward the viewer" % [r.top, worst])
		for i in 400:
			var a := Vector2(q.position) + Vector2(g.randf() * q.size.x, g.randf() * q.size.y); var s := Vector2((a.x - a.y) * 32.0, (a.x + a.y) * 16.0 - r.at(a.x, a.y)); s.y += r.under(s)
			off = maxf(off, a.distance_to(Vector2(s.x / 32.0 + s.y / 16.0, s.y / 16.0 - s.x / 32.0) * 0.5))
		ok(off < 0.05, "the pointer finds the right cell (%.3f)" % off)
		var c := q.position; ok(absf(r.at(c.x, c.y)) < 1.0 and absf(r.at(q.end.x - 1, c.y)) < 1.0 and absf(r.at(c.x, q.end.y - 1)) < 1.0, "level with the land at the corners")
	await process_frame
## 일주문에서 돌계단을 걸어 올라 마당과 대웅전, 불상, 꼭대기까지 닿아요. 축대는 못 넘어요
func climb(_m) -> void:
	var p := Region.new(777); var one: Dictionary = p.relief.one; var tiles := {}; var things := {}; var slow := 0; var loot := 0; var size: Vector2i = one["size"]
	for i in size.x * size.y:
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x)); slow = maxi(slow, Time.get_ticks_msec() - t0); gather(s, tiles, things); loot += s.loot.size()
	var at := func(u: float, v: float) -> Vector2i: return Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
	var seen := reach(tiles, at.call(160, 2))
	for e in [["the gate", 160, 16], ["the arched bridge", 160, 32], ["the west pavilion", 88, 34], ["the east pavilion", 238, 35], ["a small stone bridge", 53, 34], ["the first stairs", 160, 67], ["the hall of kings", 160, 92], ["the second stairs", 160, 126], ["the courtyard", 160, 150], ["the main hall", 160, 186], ["the living quarters", 112, 150], ["the kitchen", 206, 152], ["the third stairs", 160, 211], ["the Buddha", 160, 238], ["the summit", 160, 332]]:
		var hit := 0
		for y in range(-3, 4): for x in range(-3, 4): hit += int(seen.has(at.call(e[1] + x, e[2] + y)))
		ok(hit > 12, "%s can be reached (%d)" % [e[0], hit])
	var open := 0; var sheer := 0
	for y in range(p.relief.rect.position.y, p.relief.rect.end.y): for x in range(p.relief.rect.position.x, p.relief.rect.end.x):
		if p.relief.sheer(Vector2i(x, y)): sheer += 1; open += int(seen.has(Vector2i(x, y)))
	ok(sheer > 300 and open == 0, "%d cells of cliff and wall, %d of them walkable" % [sheer, open])
	var count := func(id: String) -> int: return things.values().filter(func(t): return t == id).size()
	ok(count.call("pgmir") == 2 and count.call("pgsk") >= 4 and count.call("pgda") == 2 and count.call("pgjn") >= 3 and count.call("haetae") == 2, "stone pagodas: %d great, %d of three tiers, %d ornate, %d slim, and %d haetae at the gate" % [count.call("pgmir"), count.call("pgsk"), count.call("pgda"), count.call("pgjn"), count.call("haetae")])
	var pond := {}; var queue: Array = [at.call(28, 36)]; var wide := 0
	while not queue.is_empty():          # 물 위의 연꽃 밑도 물이고, 다리 밑으로도 흘러요
		var c: Vector2i = queue.pop_back()
		if pond.has(c): continue
		pond[c] = true; wide += int(tiles.get(c, "#") == "~")
		for d in WorldMap.DIRS:
			var q := Airport.local(one, c + d)
			if Temple.wet(q.x + 0.5, q.y + 0.5): queue.append(c + d)
	ok(wide > 2500 and pond.has(at.call(292, 34)) and pond.has(at.call(182, 32)), "one water from pond to pond, %d cells of it open" % wide)
	var lamps := 0
	for id in Lanterns.KINDS: lamps += count.call(id)
	ok(count.call("lotusbed0") + count.call("lotusbed1") >= 12 and count.call("lotusglow") >= 20 and lamps >= 80 and count.call("giwawall") >= 20, "%d lotus beds, %d lanterns, %d lengths of tiled wall" % [count.call("lotusbed0") + count.call("lotusbed1"), lamps, count.call("giwawall")])
	ok(count.call("bridgeside0") == 1 and count.call("bridgeside1") == 1 and count.call("stonerail") >= 20 and Temple.SIGNS.values().all(func(t): return RegEx.create_from_string("^[\\x{4E00}-\\x{9FFF}]+$").search(t) != null), "stone bridges, and every board in Chinese")
	ok(count.call("bigbuddha") == 1 and count.call("goldtriad") == 1 and Themes.SIZE["bigbuddha"][2] > 1000, "one great Buddha, taller than a tower"); ok(range(4).all(func(i): return count.call("king%d" % i) == 1), "four guardian kings"); ok(loot >= 6 and slow < 1500, "%d finds, %d ms at worst" % [loot, slow]); await process_frame
## 교회 스물하나: 앞마당에서 본당과 제단까지 걸어가고, 의자와 묘지가 있고, 생김새가 모두 달라요
func rooms0(_m) -> void: await _rooms(0, 11)
func rooms1(_m) -> void: await _rooms(11, 21)
func _rooms(from: int, to: int) -> void:
	var p := Region.new(777); var names: Array = Faith.LOOK.keys().slice(from, to); var looks := {}
	for one in p.grands:
		if one["kind"] != "church": continue
		looks[str(Grand.book(one)["blocks"])] = true
		if not one["name"] in names: continue
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"]); var ms := Time.get_ticks_msec() - t0; var tiles := {}; var things := {}; gather(s, tiles, things)
		var at := func(u: float, v: float) -> Vector2i: return Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
		var seen := reach(tiles, at.call(33, 3)); var miss := []; var road := 0
		for i in range(8, 60): road += int(s.paving[i * 64 + 1] != Sector.WALK) + int(s.paving[64 + i] != Sector.WALK)
		for r in [Rect2i(21, 14, 24, 30), Rect2i(27, 46, 12, 7), Rect2i(52, 14, 4, 40)]:
			var hit := 0
			for y in r.size.y: for x in r.size.x: hit += int(seen.has(at.call(r.position.x + x, r.position.y + y)))
			if hit < r.get_area() * 0.3: miss.append([r, hit])
		var n := func(id: String) -> int: return things.values().filter(func(t): return t == id).size()
		ok(miss.is_empty() and road > 70 and ms < 1500, "%s: open to walk in %s, city roads kept (%d), %d ms" % [Faith.title(one), miss, road, ms])
		ok(n.call("pew") >= 6 and n.call("altar") == 1 and n.call("rood") == 1 and n.call("organ") == 1 and n.call("tomb") >= 8 and s.loot.size() >= 3 and Art.has("fa_%d" % one["look"]), "%s: %d pews, %d graves, %d finds, altar %d rood %d organ %d face %d" % [one["name"], n.call("pew"), n.call("tomb"), s.loot.size(), n.call("altar"), n.call("rood"), n.call("organ"), one["face"]])
	ok(looks.size() == 21, "%d different churches" % looks.size()); await process_frame
## 산을 오르면 화면에서도 올라가고, 비탈에서는 느려져요. 마우스가 가리키는 칸도 맞아요
func walk(m) -> void:
	var w = m.world; var p = m.player; var one: Dictionary = w.relief.one; p.ghost = true
	p.position = w.center_of(Vector2i(Airport.spot(one, 154.5, 146.5).floor())); w.focus(p.position); await wait(2.5)
	var c: Vector2i = w.cell_of(p.position); ok(w.relief.at(c.x, c.y) > 500.0 and w.walkable(c, 0), "standing in the courtyard, %d px up" % w.relief.at(c.x, c.y))
	var s: Vector2 = w.iso_t(c.x + 0.5, c.y + 0.5); ok(w.from_iso(s).distance_to(w.center_of(c)) < 6.0, "the pointer lands on the same cell")
	var up := (Airport.spot(one, 160, 210) - Airport.spot(one, 160, 205)).normalized(); var on := Airport.spot(one, 160.5, 208.5) * WorldMap.TILE; ok(w.relief.pace(on, up) < 0.95 and w.relief.pace(p.position, up) > 0.99, "slower on the stairs (%.2f)" % w.relief.pace(on, up))
	var lit := Lanterns.lights(w, p.position); ok(lit.size() >= 6 and float(lit[0][4]) > 1.0, "%d lanterns around the courtyard" % lit.size())
