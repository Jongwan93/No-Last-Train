extends "res://tests/base.gd"
## 지상의 철길: 도시의 중앙역, 마을의 역, 잇는 선로, 기동차 (railway.gd, stations.gd, railcar.gd)
func boot() -> Node: return super.boot()
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
const NEXT := {Subway.N: Vector2i.UP, Subway.E: Vector2i.RIGHT, Subway.SO: Vector2i.DOWN, Subway.W: Vector2i.LEFT}
## 역 스무 곳이 모두 선로로 이어지고, 선로는 구역의 경계마다 꼭 맞아요. 도시와 다른 큰 곳은 안 건드려요
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([1, 42])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var big: Array = p.grands.filter(func(o): return o["kind"] == "rail" and not o.has("small")); var small: Array = p.grands.filter(func(o): return o["kind"] == "rail" and o.has("small"))
		ok(big.size() == 10 and small.size() == 10, "seed %d: %d cities, %d villages, %d sectors of line" % [sd, big.size(), small.size(), p.lines.size()])
		var bad := []; var names := {}
		for one in big + small: names[one["name"]] = true
		ok(names.size() == 20, "every station has its own town")
		var clocks := {}; for one in small: clocks[one["tower"]] = true
		ok(clocks.size() == 10, "ten village clock towers, no two alike %s" % [clocks.keys()])
		for k in p.lines:
			if p.places.get(k, "") == "rs_halt": bad.append_array([] if p.ports[k].has("small") and not p.is_wet(k) and not p.sites.has(k) else [k]); continue   # 마을의 역은 선로 위에 있어요
			if p.ports.has(k) or p.venues.has(k) or p.sites.has(k) or p.kind_at(k) != Region.WILD or p.places.has(k) and p.places[k] != "railway" and not String(p.places[k]).begins_with("rs_"): bad.append([k, p.places.get(k, ""), p.sites.get(k, "")])
		ok(bad.is_empty(), "the lines keep to open country %s" % [bad.slice(0, 4)])
		for one in big:
			for y in one["size"].y: for x in one["size"].x:
				var k: Vector2i = one["at"] + Vector2i(x, y)
				if p.kind_at(k) != Region.WILD or p.is_wet(k) or p.sites.has(k) or p.ports.get(k, {}) != one: bad.append(k)
			var back: Vector2i = one["way"][-1][0]; var town: Dictionary = p.towns[one["town"]]; var d := Vector2(back.x - town["x"], back.y - town["y"]).length() - float(town["r"]); if d >= 4.0: bad.append([one["name"], d])
		ok(bad.is_empty(), "main stations stand outside their cities, on a road %s" % [bad.slice(0, 4)])
		# 선로의 끝은 모두 옆 구역의 선로나 완충기와 만나요
		var ends := {}; var loose := []; var all := p.lines.keys(); all.append_array(p.ports.keys().filter(func(k): return p.ports[k]["kind"] == "rail"))
		for k in all:
			for line in Railway.tracks(p, k):
				for at in [line[0], line[-1]]:
					if at.x < 0.01 or at.y < 0.01 or at.x > 63.99 or at.y > 63.99: ends[Vector2i(((Vector2(k) * 64.0 + at) * 10.0).round())] = ends.get(Vector2i(((Vector2(k) * 64.0 + at) * 10.0).round()), {}).merged({k: true})
		for e in ends: if ends[e].size() < 2: loose.append([Vector2(e) / 640.0, ends[e].keys()])
		ok(ends.size() > 1000 and loose.is_empty(), "%d joints, loose: %s" % [ends.size(), loose.slice(0, 4)])
		# 한 역에서 모든 역까지
		var seen := {all[0]: true}; var queue := [all[0]]
		while not queue.is_empty():
			var k: Vector2i = queue.pop_back()
			var to: Array = []
			if p.lines.has(k):
				for b in NEXT: if int(p.lines[k]) & b: to.append(k + NEXT[b])
			else:
				var one: Dictionary = p.ports[k]
				for y in range(-1, one["size"].y + 1): for x in range(-1, one["size"].x + 1):
					var q: Vector2i = one["at"] + Vector2i(x, y)
					if p.ports.get(q, {}) == one: to.append(q)
					elif p.lines.has(q):
						for b in NEXT: if int(p.lines[q]) & b and p.ports.get(q + NEXT[b], {}) == one: to.append(q)
			for q in to: if not seen.has(q) and (p.lines.has(q) or p.ports.get(q, {}).get("kind", "") == "rail"): seen[q] = true; queue.append(q)
		ok(big.all(func(o): return range(o["size"].x * o["size"].y).any(func(i): return seen.has(o["at"] + Vector2i(i % o["size"].x, i / o["size"].x)))) and small.all(func(o): return seen.has(o["at"])), "one can go from any station to any other (%d of %d)" % [seen.size(), all.size()])
		ok(Region.new(sd).lines == p.lines, "same seed, same lines")
	await process_frame
## 이 칸이 대피선에 선 열차인지 (stations.gd의 _parade)
func parked(s: Sector, i: int) -> bool:
	var t: Dictionary = s.things.get(Vector2i(s.ox + i % 64, s.oy + i / 64), {}); if t.has("of"): t = s.things.get(Vector2i(t["of"][0], t["of"][1]), {})
	return t.get("m", "").left(3) in ["cth", "ctc"]
## 기차가 지나는 자리에는 아무것도 없어요 (멈춰 선 기차는 빼고). 물 위는 다리예요
func land0(_m) -> void: await _land(777, 0)
func land1(_m) -> void: await _land(777, 1)
func land2(_m) -> void: await _land(42, 0)
func _land(sd: int, part: int) -> void:
	var p := Region.new(sd); var keys: Array = p.lines.keys(); var bad := []; var spans := 0; var truss := 0; var trains := 0; var n := 0; var again := 0; var slow := 0
	var wet: Array = keys.filter(func(k): return p.is_wet(k) or p.canals.has(k)); var pick: Array = wet.slice(part * 25, part * 25 + 25); var step := maxi(1, keys.size() / 60)
	for i in range(part * step / 2, keys.size(), step): pick.append(keys[i])
	for k in pick:
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, k); slow = maxi(slow, Time.get_ticks_msec() - t0); var near := Railway.band(p, k); n += 1; var stopped := false
		for c in s.things: if s.things[c].get("m", "") in ["coacha", "coachb", "coachc", "locoa", "tankcar", "hopper", "freightbox"]: stopped = true
		for c in s.things: truss += int(s.things[c].get("m", "") == "truss")
		trains += int(stopped)
		for i in 4096:
			if near[i] != 2: continue
			spans += int(s.paving[i] == Sector.PIER)
			if s.tiles[i] == "~" or not stopped and not ".,:".contains(s.tiles[i]) and not parked(s, i): bad.append([k, i % 64, i / 64, s.tiles[i]])
		if n % 20 == 0: again += int(Sector.generate(p, k).tiles != s.tiles)
	ok(bad.is_empty(), "%d sectors, the way is clear %s" % [n, bad.slice(0, 5)]); ok(spans > 300 and truss > 4, "%d cells of bridge, %d trusses, %d stopped trains" % [spans, truss, trains]); ok(again == 0 and slow < 900, "the same every time, %d ms at worst" % slow)
	await process_frame
## 중앙역 열 곳: 광장에서 대합실을 지나 승강장과 기동차까지 걸어서 가요. 지붕 밑이고, 도시마다 달라요
func hall0(_m) -> void: await _halls(0, 3)
func hall1(_m) -> void: await _halls(3, 6)
func hall2(_m) -> void: await _halls(6, 8)
func hall3(_m) -> void: await _halls(8, 10)
func _halls(from: int, to: int) -> void:
	var p := Region.new(777); var big: Array = p.grands.filter(func(o): return o["kind"] == "rail" and not o.has("small"))
	for one in big.slice(from, to):
		var o: Vector2i = one["at"] * 64; var size: Vector2i = one["size"]; var tiles := {}; var loot := 0; var bus := []; var things := {}; var slow := 0; var foes := 0
		for i in size.x * size.y:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x)); slow = maxi(slow, Time.get_ticks_msec() - t0)
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			loot += s.loot.size(); foes += s.undead.size() if "undead" in s else 0
			for c in s.things: var id: String = s.things[c].get("m", s.things[c]["id"]); things[id] = things.get(id, 0) + 1
			for v in s.vehicles: if v["kind"] == "railbus": bus.append(Vector2(v["x"], v["y"]) / 48.0)
		var start := Vector2i(Airport.spot(one, Stations.core(one) if Stations.is_end(one) else one["long"] * 32.0, 2.5).floor()); var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var q: Vector2i = c + d
				if not seen.has(q) and ".,:fod".contains(tiles.get(q, "#")): seen[q] = true; queue.append(q)
		var got := 0
		for u in range(10, int(one["long"]) * 64 - 10, 6): for v in range(60, int(one["deep"]) * 64 - 20, 6): got += int(seen.has(Vector2i(Airport.spot(one, u, v).floor())))
		ok(bus.size() == 1 and seen.has(Vector2i(bus[0].floor())), "%s: a railbus waits %s and one can walk to it" % [Airport.title(one), bus]); ok(got > 200 and loot > 10, "%d places reached, %d finds" % [got, loot])
		ok(things.get("platsign", 0) >= 6 and things.get("bigboard", 0) >= 1 and things.get("clk%d" % Clocks.at(one["name"]), 0) == 1, "signs %d, boards %d, clock %d" % [things.get("platsign", 0), things.get("bigboard", 0), things.get("clk%d" % Clocks.at(one["name"]), 0)]); ok(slow < 1500, "%d ms at worst" % slow)
	var looks := {}
	for one in big: looks[str(Grand.book(one)["blocks"])] = true
	var floors := {}
	for one in big:
		var c := int(Stations.core(one)) if Stations.is_end(one) else int(one["long"]) * 32; var pat := []
		for i in 400: pat.append(Clocks.paving(one, Vector2i(c - 20 + i % 40, 12 + i / 40 * 3)))
		floors[str(pat)] = true; ok(Themes.SIZE["clk%d" % Clocks.at(one["name"])][2] > 900 and Clocks.PLAN[one["name"]].size() > 10, "%s: a tall clock tower over a furnished square" % one["name"])
	ok(looks.size() == 10 and floors.size() == 10, "ten different stations on ten different squares"); await process_frame
## 마을의 역 열 곳: 역사에 들어갈 수 있고, 선로가 비어 있어요
func halts(_m) -> void:
	var p := Region.new(777); var n := 0
	for one in p.grands:
		if not one.has("small"): continue
		var s := Sector.generate(p, one["at"]); var b := s.buildings.filter(func(e): return e["type"] == "railhouse"); var near := Railway.band(p, one["at"]); var shut := 0; n += 1
		for i in 4096: shut += int(near[i] == 2 and not ".,:".contains(s.tiles[i]) and not parked(s, i))
		var c := Vector2i(Airport.spot(one, 30.5, 4.5).floor()); var seen := reach(s, c)
		var tower := 0; for t in s.things: tower += int(s.things[t].get("m", "") == "ht%d" % one["tower"])
		ok(tower == 1, "a clock tower on the square")
		ok(b.size() == 1 and shut == 0, "%s: %d station house, %d in the way" % [Airport.title(one), b.size(), shut]); if b.is_empty(): continue
		var inside := Vector2i(b[0]["x"] + b[0]["w"] / 2, b[0]["y"] + b[0]["h"] / 2); var hit := 0
		for y in b[0]["h"]: for x in b[0]["w"]: hit += int(seen.has(Vector2i(b[0]["x"] + x, b[0]["y"] + y)))
		ok(hit > 60, "a way in from the street %s (%d)" % [inside, hit]); var on := 0
		for u in range(6, 58): for v in [22, 23, 24, 25, 26, 38, 39, 40, 41, 42]: on += int(seen.has(Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())))
		ok(on > 400, "and to both platforms (%d)" % on)
	ok(n == 10, "ten halts"); await process_frame
func reach(s: Sector, from: Vector2i) -> Dictionary:
	var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var nb: Vector2i = c + d
			if not seen.has(nb) and s.has(nb) and ".,:f^vod".contains(s.tile_at(nb)): seen[nb] = true; queue.append(nb)
	return seen
## 기동차: 기름으로 역을 빠져나가 들판을 달려요. 기름이 없으면 안 가요
func drive(m) -> void:
	var p = m.player; var w = m.world; p.ghost = true; p.set_process(false); p.set_physics_process(false); var q: Region = w.plan
	var one: Dictionary = q.grands.filter(func(o): return o["kind"] == "rail" and not o.has("small"))[0]; var free := Stations.free_track(one); var rows := Stations.rows(one)
	var at := Airport.spot(one, rows[free], 250.0) if Stations.is_end(one) else Airport.spot(one, one["long"] * 32.0, rows[free])
	p.position = at * 48.0; w.focus(p.position); await wait(2.5); w.focus(p.position); clear_out(m); var bus: Vehicle = null
	for v in m.vehicles.get_children(): if v.kind == "railbus": bus = v
	ok(bus != null, "the railbus is here"); if bus == null: return
	p.near_vehicle = bus; p.vehicle = null; bus.keyed = true; bus.cond = {"engine": 1.0, "tires": 1.0, "battery": 1.0}; ok(p.use_vehicle() and p.vehicle == bus, "on board"); bus.hp = 1300.0
	bus.fuel = 0.0; for i in 60: bus.step(1.0 / 60.0, 1.0, 0.0)
	ok(absf(bus.speed) < 1.0, "no fuel, no go"); bus.fuel = 1400.0; var keys := {}; var top := 0.0; var dir := 1.0; var from := bus.position; var worst := 0.0
	for turn in 2:                       # 완충기 쪽으로 향해 있으면 뒤로
		for i in 5200:
			bus.step(1.0 / 60.0, dir if absf(bus.speed) < 620.0 else 0.0, 0.0); p.position = bus.position; w.focus(p.position); var k := Vector2i((bus.position / 48.0 / 64.0).floor()); keys[k] = q.lines.has(k); top = maxf(top, absf(bus.speed))
			if i % 40 == 0:
				clear_out(m); await process_frame
				var c := bus.position / 48.0 - Vector2(k) * 64.0; var near := 99.0
				for line in Railway.tracks(q, k): near = minf(near, Railcar.nearest(line, c)[0])
				worst = maxf(worst, near)
			if keys.values().count(true) >= 5: break
			if i > 500 and absf(bus.speed) < 5.0: break
		if keys.values().count(true) >= 5: break
		dir = -dir; bus.speed = 0.0
	ok(keys.values().count(true) >= 5, "out of the station and over %d sectors of open line (%.0f cells away)" % [keys.values().count(true), bus.position.distance_to(from) / 48.0]); ok(top > 500.0 and worst < 0.3, "%.0f fast, never off the rails (%.2f)" % [top, worst]); ok(bus.fuel < 1395.0 and bus.fuel > 1000.0, "fuel %.0f" % bus.fuel)
	ok(Railway.next_stop(q, q.grands[-1]["at"], Subway.E) is String, "names the next stop"); bus.speed = 0.0; p.vehicle = null; await process_frame
## 역마다 지붕 밖의 대피선에 그 도시만의 열차가 한 줄로 서 있고, 본선은 막지 않아요
func parade(_m) -> void:
	var p := Region.new(777); var looks := {}
	for one in p.grands:
		if one["kind"] != "rail": continue
		var seen := {}; var off := 0; var on_main := 0; var small: bool = one.has("small")
		for i in one["size"].x * one["size"].y:
			var key: Vector2i = one["at"] + Vector2i(i % one["size"].x, i / one["size"].x)
			var lines := Railway.tracks(p, key)
			if lines.is_empty(): continue
			var s := Sector.generate(p, key)
			for c in s.things:
				var t: Dictionary = s.things[c]; var id: String = t.get("m", "")
				if not id.left(3) in ["cth", "ctc"]: continue
				seen[id] = seen.get(id, 0) + 1
				var size := Plants.span(id, t["rot"]); var from: Vector2i = c - size + Vector2i.ONE; var mid := Vector2(from - Vector2i(s.ox, s.oy)) + Vector2(size) * 0.5; var near := INF
				for n in lines.size():
					var d: float = Railcar.nearest(lines[n], mid)[0]; near = minf(near, d)
					if small and n < 2 and d < 3.0: on_main += 1
				off += int(near > 0.6)
				for y in size.y: for x in size.x: off += int(s.tile_at(from + Vector2i(x, y)) != "J")
		var no := 0; var many := 0
		for id: String in seen: no = int(id.right(1)); many += seen[id]
		looks[["small" if small else "big", no]] = true
		ok(seen.size() == 2 and seen.get("cth%d" % no, 0) >= 1 and many >= (2 if small else 4) and off == 0 and on_main == 0 and Art.has("m_cth%d_0/0" % no) and Art.has("m_ctc%d_1/0" % no), "%s: %s off the rails %d, on the main line %d" % [Stations.title(one), seen, off, on_main])
	ok(looks.size() == 20, "every station its own train (%d)" % looks.size()); await process_frame
