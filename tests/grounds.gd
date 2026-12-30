extends "res://tests/base.gd"
## 도시 밖의 큰 곳들: 교도소 (prison.gd)
func boot() -> Node: return super.boot()
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 걸어서 닿는 칸들 (문은 열린 것으로 쳐요)
func reach(s: Sector, from: Vector2i, doors := "od") -> Dictionary:
	var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var nb: Vector2i = c + d
			if not seen.has(nb) and s.has(nb) and (".,:f^v" + doors).contains(s.tile_at(nb)): seen[nb] = true; queue.append(nb)
	return seen
func plan0(m) -> void: await _plan([777, 5])
func plan1(m) -> void: await _plan([91, 12, 99])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var n := {}
		for k in p.places:
			if not Places.BEYOND.has(p.places[k]): continue
			n[p.places[k]] = n.get(p.places[k], 0) + 1
			if p.sites.has(k) or p.stops.has(k) or p.shafts.has(k) or p.is_wet(k) or p.roads_at(k) & 1 == 0: ok(false, "bad ground %s" % k)
		for id in Places.BEYOND: ok(n.get(id, 0) == Places.BEYOND[id]["count"], "seed %d: %d %s" % [sd, n.get(id, 0), id])
		ok(Region.new(sd).places == p.places, "same seed, same places")
	var q := Region.new(777); ok(q.density_at(q.places.find_key("prison")) > 1.0, "crowded"); await process_frame
## 종합운동장: 네 구역이 이어지고, 북문과 서문은 막혔고 남문과 동문으로 들어가요. 관중석은 안을 다 둘러싸요
func arena(m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); ok(p.stadium.x > 0 and int(p.town_at(p.stadium).get("rank", -1)) == 3, "in the biggest city %s" % p.stadium)
		if sd == 5: continue
		var tiles := {}; var foes := 0; var asleep := 0; var piles := 0; var slow := 0; var at := {}; var o: Vector2i = p.stadium * 64
		for id in Stadium.PART:
			var k: Vector2i = p.stadium + Stadium.PART[id]; ok(p.places.get(k, "") == id, id); var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, k); slow = maxi(slow, Time.get_ticks_msec() - t0)
			for i in 4096: tiles[Vector2i(s.ox + i % 64, s.oy + i / 64)] = s.tiles[i]
			foes += s.foes.size(); asleep += s.foes.filter(func(f): return String(f[2]).ends_with("~")).size(); piles += s.loot.size()
			for f in s.foes: if String(f[2]).ends_with("~"): at[Vector2i(f[0], f[1])] = true
		ok(asleep > 200 and asleep < 560, "%d asleep, %d in all" % [asleep, foes]); ok(piles > 25, "%d piles of relief" % piles); ok(slow < 900, "%d ms at worst" % slow)
		var gates: Array = [Vector2i(64, 27), Vector2i(116, 66), Vector2i(64, 112), Vector2i(18, 66)]; var mid := o + Vector2i(64, 66); var got: Array = []
		for g in gates:
			var seen := {mid: true}; var queue := [mid]; var hit := false
			while not queue.is_empty():
				var c: Vector2i = queue.pop_back(); hit = hit or c == o + g
				for d in WorldMap.DIRS:
					var nb: Vector2i = c + d
					# 다른 문으로 돌아가지 않게, 이 문 쪽이 아닌 바깥은 막아 둬요
					if seen.has(nb) or not ".,:fod".contains(tiles.get(nb, " ")) or (Stadium.out_of(nb.x - o.x, nb.y - o.y) > 1.0 and Vector2(nb - o - Stadium.MID).normalized().dot(Vector2(g - Stadium.MID).normalized()) < 0.8): continue
					seen[nb] = true; queue.append(nb)
			got.append(hit)
		ok(got == [false, true, true, false], "north and west are walled up %s" % [got])
		ok(at.keys().all(func(c): return Stadium.out_of(c.x - o.x, c.y - o.y) < 1.0), "asleep on the field")
	await process_frame
## 경기장과 볼링장: 큰 도시마다 야구장, 축구장, 농구장, 네 도시에는 하키장, 중간 도시마다 2군 야구장, 큰 도시와 중간 도시마다 볼링장
func venues(m) -> void:
	for sd in [777, 5, 91, 42]:
		var p := Region.new(sd); var n := {}; var parts := {}
		for k in p.venues:
			if p.venues[k]["kind"] == "race": continue      # 경주장의 자리는 tracks0, tracks1이 봐요
			var one: Dictionary = p.venues[k]; var town: Dictionary = p.towns[one["town"]]; var d: Vector2i = k - one["at"]; var w := Venue.wide(one["kind"], town["name"])
			var out: bool = Bowls.has(one["kind"]) and p.kind_at(one["at"]) == Region.WILD
			ok(d.x >= 0 and d.y >= 0 and d.x < w and d.y < w and p.venues.get(one["at"], {}) == one, "whole %s" % k) if d.x < 0 or d.y < 0 or d.x >= w or d.y >= w else null
			if out != (p.kind_at(k) == Region.WILD) or p.town_at(k) != ({} if out else town) or p.canals.has(k) or p.ports.has(k) or p.is_wet(k) or p.shafts.has(k) or p.burrows.has(k) or p.sites.has(k): ok(false, "bad ground %s" % k)
			if not n.has(town["name"]): n[town["name"]] = {"rank": int(town["rank"])}
			parts[one["at"]] = parts.get(one["at"], 0) + 1
			if k != one["at"]: continue
			n[town["name"]][one["kind"]] = n[town["name"]].get(one["kind"], 0) + 1
			if Bowls.has(one["kind"]):          # 표에 적은 대로 도시 안이나 도시 바로 밖에. 밖의 것은 둘레의 길이 도시와 이어져요
				if out != (Bowls.plan_of(one)["at"] is String): ok(false, "%s %s %s on the wrong side of town" % [sd, town["name"], one["kind"]])
				if out:
					var met := false; var road := 0
					for i in w + 1:
						for e in [[k + Vector2i(i, 0), 2], [k + Vector2i(0, i), 1], [k + Vector2i(i, w), 2], [k + Vector2i(w, i), 1]]: if i < w: road += int(p.roads_at(e[0]) & e[1] != 0)
						for e in [k + Vector2i(i, -1), k + Vector2i(i, w), k + Vector2i(-1, i), k + Vector2i(w, i)]: met = met or p.town_at(e) == town
					ok(met and road >= w * 3, "%d %s %s: %d roads round it, next to town" % [sd, town["name"], one["kind"], road])
		for at in parts: ok(false, "every piece of %s" % at) if parts[at] != Venue.wide(p.venues[at]["kind"], p.venues[at]["name"]) ** 2 else null
		var big := 0; var mid := 0
		for t in n:
			if n[t]["rank"] >= 2: big += 1; ok(n[t].get("ball", 0) == 1 and n[t].get("hoop", 0) == 1 and n[t].get("kick", 0) == 1 and n[t].get("rink", 0) == int(Bowls.HOME[t].has("rink")) and n[t].get("alley", 0) >= 1 and not n[t].has("minor"), "seed %d big %s %s" % [sd, t, n[t]])
			else: mid += 1; ok(n[t].get("minor", 0) == 1 and n[t].get("alley", 0) >= 1 and not n[t].has("ball"), "seed %d mid %s %s" % [sd, t, n[t]])
		ok(big == 10 and mid == 12, "%d big and %d mid" % [big, mid]); ok(Region.new(sd).venues == p.venues, "same seed, same grounds")
	await process_frame
## 지은 모양: 광장에서 경기장 안까지 걸어 들어가고, 관중석은 못 지나가고, 볼링장의 방은 모두 이어져요
func bowls(m) -> void:
	var p := Region.new(777); var done := {}
	for at in p.venues:
		var one: Dictionary = p.venues[at]; var kind: String = one["kind"]
		if one["at"] != at or done.has(kind) or Bowls.has(kind) or Speedway.has(kind): continue
		done[kind] = true; var w := Venue.wide(kind); var tiles := {}; var stand := {}; var slow := 0; var o: Vector2i = at * 64; var last: Sector
		for i in w * w:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, at + Vector2i(i % w, i / w)); slow = maxi(slow, Time.get_ticks_msec() - t0); last = s
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things: if s.things[c]["id"] == "bowl": stand[c] = true
		ok(slow < 900, "%s: %d ms at worst" % [kind, slow])
		var from: Vector2i = o + Vector2i(w * 64 - 3, w * 64 - 3); var seen := {from: true}; var queue := [from]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var nb: Vector2i = c + d
				if not seen.has(nb) and ".,:fod".contains(tiles.get(nb, "#")): seen[nb] = true; queue.append(nb)
		if kind == "alley":
			var b: Dictionary = last.buildings.filter(func(q): return q["type"] == "bowling")[0]; var lost := 0; var names: Array = b["rooms"]["0"].map(func(r): return r[4])
			for y in range(b["y"], b["y"] + b["h"]): for x in range(b["x"], b["x"] + b["w"]): lost += int(tiles[Vector2i(x, y)] == "f" and not seen.has(Vector2i(x, y)))
			ok(lost == 0 and Buildings._all_reachable(last, Rect2i(b["x"], b["y"], b["w"], b["h"])), "every room of the alley (%d lost)" % lost); ok("bowlhall" in names and "pinroom" in names, "%s" % [names])
			ok(last.furniture.values().filter(func(f): return f["type"] == "pinwall").size() >= 12, "a long row of lanes")
			continue
		var mid: Vector2i = o + Vector2i.ONE * (int(Venue.KIND[kind]["home"]) + 30); var hit := false
		for y in range(-3, 4): for x in range(-3, 4): hit = hit or seen.has(mid + Vector2i(x, y))
		ok(hit, "%s: from the street to the field" % kind); ok(stand.size() > 1500, "%s: %d cells of stands" % [kind, stand.size()]); ok(stand.keys().all(func(c): return not seen.has(c)), "nobody walks through the stands")
	ok(done.size() == 3, "%s" % [done.keys()]); await process_frame
## 둘러싼 경기장들: 스물네 곳 모두 길에서 운동장까지 걸어 들어가고, 관중석은 못 지나가요. 네 부분으로 나눠 돌려요
func stands0(m) -> void: await _stands(0)
func stands1(m) -> void: await _stands(1)
func stands2(m) -> void: await _stands(2)
func stands3(m) -> void: await _stands(3)
func _stands(part: int) -> void:
	var p := Region.new(777); var n := 0; var looks := {}
	for at in p.venues:
		var one: Dictionary = p.venues[at]; var kind: String = one["kind"]
		if one["at"] != at or not Bowls.has(kind): continue
		n += 1; looks[str([Bowls.plan_of(one)["form"], Bowls.plan_of(one)["skin"], Bowls.plan_of(one)["out"], Bowls.plan_of(one).get("sides"), Bowls.plan_of(one).get("dome")])] = true
		if n % 4 != part: continue
		var w := Bowls.size(one["name"], kind); var tiles := {}; var stand := {}; var slow := 0; var o: Vector2i = at * 64; var what := "%s %s" % [one["name"], kind]
		for i in w * w:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, at + Vector2i(i % w, i / w)); slow = maxi(slow, Time.get_ticks_msec() - t0)
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things: if s.things[c]["id"] == "bowl": stand[c] = true
		ok(slow < 1200, "%s: %d ms at worst" % [what, slow])
		var from: Vector2i = o + Vector2i(w * 64 - 3, w * 64 - 3); var seen := {from: true}; var queue := [from]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var nb: Vector2i = c + d
				if not seen.has(nb) and ".,:fod".contains(tiles.get(nb, "#")): seen[nb] = true; queue.append(nb)
		var mid: Vector2i = o + Vector2i(Bowls.plan_of(one)["mid"]); var hit := 0
		for y in range(-3, 4): for x in range(-3, 4): hit += int(seen.has(mid + Vector2i(x, y)))
		ok(hit > 8, "%s: from the street to the middle" % what); ok(stand.size() > 1500 and stand.keys().all(func(c): return not seen.has(c)), "%s: %d cells of stands and nobody walks through" % [what, stand.size()])
		ok(Venue.title(one).contains(Bowls.NAMES[kind]) and Bowls.extras(one).size() >= 1, Venue.title(one))
	ok(n == 24 and looks.size() == 24, "%d grounds, %d different" % [n, looks.size()]); await process_frame
## 경주장 둘: 도시 밖의 마른 땅에 있고, 길이 이어지고, 한 바퀴를 막힘없이 돌 수 있고, 길에서 트랙 안쪽까지 들어갈 수 있어요
func tracks0(m) -> void: await _tracks(0)
func tracks1(m) -> void: await _tracks(1)
func _tracks(n: int) -> void:
	var p: Region
	for sd in [5, 91, 777]:
		p = Region.new(sd); var got: Array = p.venues.keys().filter(func(k): return p.venues[k]["kind"] == "race" and p.venues[k]["n"] == n)
		var one: Dictionary = p.venues[got[0]]; var size: Vector2i = one["size"]; var bad := 0
		for k in got: bad += int(p.kind_at(k) != Region.WILD or not p.town_at(k).is_empty() or p.is_wet(k) or p.ports.has(k) or p.canals.has(k) or p.sites.has(k) or not String(p.places[k]).begins_with("race_"))
		ok(got.size() == size.x * size.y and bad == 0, "seed %d: %d sectors in the open (%d bad)" % [sd, got.size(), bad]); ok(got.filter(func(k): return p.places[k] == "race_0").size() == 1, "one mark on the map")
		var town: Dictionary = p.towns[one["town"]]; var back: Vector2i = one["way"][-1][0]; var d := Vector2(back.x - town["x"], back.y - town["y"]).length() - float(town["r"])
		ok(town["name"] == Speedway.TRACKS[n]["town"] and d < 4.0 and one["way"].all(func(e): return p.roads_at(e[0]) & e[1] != 0), "the road reaches %s (%.1f)" % [town["name"], d])
	var one: Dictionary = p.venues.values().filter(func(o): return o["kind"] == "race" and o["n"] == n)[0]; var size: Vector2i = one["size"]; var o: Vector2i = one["at"] * 64
	var tiles := {}; var stand := {}; var cars := {}; var slow := 0
	for i in size.x * size.y:
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x)); slow = maxi(slow, Time.get_ticks_msec() - t0)
		for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64) - o] = s.tiles[j]
		for c in s.things: if s.things[c]["id"] == "bowl": stand[c - o] = true
		for v in s.vehicles: cars[v["kind"]] = cars.get(v["kind"], 0) + 1
	ok(slow < 1200, "%d ms at worst" % slow); ok(cars.get(["racer", "formula"][n], 0) >= 8 and cars.size() > 6, str(cars))
	var w := Speedway.way(n); var shut := 0; var many := int(w["long"]); var half: float = Speedway.TRACKS[n]["half"]
	ok(many > 1100 and absf(float(w["long"]) - many) < 1.0, "a lap of %d m" % many)
	for s in many:
		for d in [-half + 1.5, -half * 0.5, 0.0, half * 0.5, half - 1.5]: shut += int(tiles.get(Vector2i((Speedway.spot(w, s, d)[0] as Vector2).floor()), "#") != ".")
	ok(shut == 0, "nothing stands on the track (%d)" % shut)
	var seen := {Vector2i(2, 2): true}; var queue := [Vector2i(2, 2)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for e in WorldMap.DIRS:
			var nb: Vector2i = c + e
			if not seen.has(nb) and ".,:fod".contains(tiles.get(nb, "#")): seen[nb] = true; queue.append(nb)
	ok(seen.has(Vector2i(Speedway.spot(w, w["start"])[0])) and seen.has(Vector2i(Speedway.spot(w, float(w["start"]) + 20.0, [-20.0, -14.0][n])[0])), "from outside to the start line and the pits")
	ok(stand.size() > 3000 and stand.keys().all(func(c): return not seen.has(c)), "%d cells of stands and walls" % stand.size())
	ok(Venue.title(one).contains(Speedway.TEAMS[n]) and Venue.span(one) == size and Speedway.extras(one).size() > 8, Venue.title(one)); await process_frame
## 한 바퀴를 돌면 시간을 말해 주고, 지름길은 안 쳐요. 가장 빠른 기록은 저장돼요
func laps(m) -> void:
	await create_timer(0.3).timeout; m.set_process(false); var w = m.world; var p = m.player; p.ghost = true; p.set_process(false); var L: Laps = m.laps; L.set_process(false); Laps.best = {}
	var said: Array = []; p.message.connect(func(t): said.append(t))
	var car: Vehicle = m._make_vehicle({"id": "lap", "kind": "racer", "x": p.position.x, "y": p.position.y, "dir": 0.0, "fuel": 300.0, "hp": 300.0}); car.set_process(false); p.vehicle = car
	for n in 2:
		var one: Dictionary = w.plan.venues.values().filter(func(o): return o["kind"] == "race" and o["n"] == n)[0]; var way := Speedway.way(n); var long: float = way["long"]
		var go := func(from: float, to: float, v: float, d := 0.0) -> float:
			var took := 0.0; var s := from
			while s < to:
				p.position = (Vector2(one["at"]) * 64.0 + Speedway.spot(way, float(way["start"]) + s, d)[0]) * 48.0; took = maxf(took, L.step(0.1)); s += v * 0.1
			return took
		said.clear(); ok(go.call(-20.0, long * 0.97, 30.0) == 0.0 and said.is_empty(), "no word before the line")
		var took: float = go.call(long * 0.97, long + 6.0, 30.0); ok(absf(took - long / 30.0) < 0.8 and said.size() == 1, "%d: %.1f s, %s" % [n, took, said]); ok(absf(Laps.best[n] - took) < 0.01, "the first record")
		said.clear(); took = go.call(6.0, long + 6.0, 24.0, 3.0); ok(took > long / 24.0 - 1.0 and said.size() == 1 and String(said[0]).contains("늦다"), str(said))
		said.clear(); took = go.call(6.0, long + 6.0, 40.0); ok(absf(Laps.best[n] - took) < 0.01 and String(said[0]).contains("가장 빠르다"), str(said))
		said.clear(); go.call(6.0, long * 0.3, 40.0); go.call(long * 0.7, long + 6.0, 40.0); ok(said.is_empty(), "a shortcut does not count")
		go.call(6.0, long * 0.5, 40.0); go.call(long * 0.5, long * 0.55, 40.0, -34.0 if n == 0 else 30.0); go.call(long * 0.55, long + 6.0, 40.0); ok(said.is_empty(), "nor leaving the track")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(L.to_save())); var was: Dictionary = Laps.best.duplicate(); L.from_save({}); ok(Laps.best.is_empty(), "a new game has no records")
	L.from_save(kept); ok(absf(Laps.best[0] - was[0]) < 0.01 and absf(Laps.best[1] - was[1]) < 0.01 and L.runs == 6, "records are saved"); p.vehicle = null; L.step(0.1); ok(L._n == -1, "nobody walks a lap")
## 관중석 밑과 농구장 안은 비를 막아 주고, 야구장 잔디는 안 막아요. 농구장에 들어서면 지붕이 걷혀요
func cover(m) -> void:
	await create_timer(0.3).timeout; m.set_process(false); var w = m.world; var p = m.player
	var spot := func(kind: String) -> Vector2i: return w.plan.venues.values().filter(func(o): return o["kind"] == kind)[0]["at"] * 64
	var hoop: Vector2i = spot.call("hoop"); var home: Dictionary = w.plan.venues[hoop / 64]; hoop += Vector2i(Bowls.plan_of(home)["mid"]); p.position = w.center_of(hoop); w.focus(p.position); await create_timer(1.0).timeout; w.focus(p.position)
	ok(p.sheltered(), "under the arena roof"); ok(Bowls.look(home, Vector2i(Bowls.plan_of(home)["mid"])).x == 1, "the roof is drawn away"); ok(Bowls.look(home, Vector2i(Bowls.plan_of(home)["mid"]) + Vector2i(62, 62)) == Vector2i.ZERO, "and stays from outside")
	var kick: Vector2i = spot.call("kick"); kick += Vector2i(Bowls.plan_of(w.plan.venues[kick / 64])["mid"]); p.position = w.center_of(kick); w.focus(p.position); await create_timer(1.0).timeout; w.focus(p.position); ok(not p.sheltered(), "open sky over the pitch")
	var ball: Vector2i = spot.call("ball") + Vector2i(80, 80); p.position = w.center_of(ball); w.focus(p.position); await create_timer(1.0).timeout; w.focus(p.position); ok(not p.sheltered(), "open sky over the grass")
## 큰 도시마다 바깥에 공항 하나: 도시의 4분의 1 크기이고, 도시의 구역은 하나도 안 쓰고, 길이 도시까지 이어져요
func ports(m) -> void:
	for sd in [777, 5, 1, 42]:
		var p := Region.new(sd); ok(p.airports.size() == 10, "seed %d: %d airports" % [sd, p.airports.size()]); var names := {}; var bad := 0; var n := 0
		for one in p.airports:
			names[one["name"]] = true; n += one["long"] * one["deep"]; var town: Dictionary = p.towns[one["town"]]; var share: float = one["long"] * one["deep"] / float(Airport.town_size(p, town))
			ok(int(town["rank"]) >= 2 and share > 0.18 and share < 0.3, "%s is %.2f of its city" % [Airport.title(one), share])
			var back: Vector2i = one["way"][-1][0]; var d := Vector2(back.x - town["x"], back.y - town["y"]).length() - float(town["r"]); ok(d < 4.0, "the road reaches %s (%.1f)" % [one["name"], d])
			for e in one["way"]: bad += int(p.roads_at(e[0]) & e[1] == 0)
			for k in 200:         # 돌린 도면은 다시 돌리면 제자리예요
				var c := Vector2i(one["at"]) * 64 + Vector2i(k * 7 % (one["size"].x * 64), k * 13 % (one["size"].y * 64)); var q := Airport.local(one, c); bad += int(Airport.area(one, Rect2i(q, Vector2i.ONE)).position != c)
		for k in p.ports: if p.ports[k]["kind"] == "port": bad += int(p.kind_at(k) != Region.WILD or not p.town_at(k).is_empty() or p.is_wet(k) or p.sites.has(k) or p.stops.has(k) or p.venues.has(k) or not String(p.places[k]).begins_with("air_"))
		ok(names.size() == 10 and p.ports.values().filter(func(o): return o["kind"] == "port").size() == n and bad == 0, "outside the city, on dry land (%d bad)" % bad); ok(Region.new(sd).ports.keys() == p.ports.keys(), "same seed, same airports")
	await process_frame
## 초대형 군부대: 지도마다 다섯 곳, 모든 마을에서 멀찍이, 길로 이어져 있어요. 작은 군부대도 마을에 안 붙어요
func bases0(m) -> void: await _bases([777, 5, 1])
func bases1(m) -> void: await _bases([42, 12, 99])
func _bases(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var bad := 0; var works := {}; var fates := {}; var near := 999.0; ok(p.bases.size() == 5, "seed %d: %d bases" % [sd, p.bases.size()])
		for one in p.bases:
			works[one["work"]] = true; fates[one["fate"]] = true; near = minf(near, Garrison.gap(p, Rect2i(one["at"], one["size"])))
			for e in one["way"]: bad += int(p.roads_at(e[0]) & e[1] == 0)
			for y in one["size"].y: for x in one["size"].x:
				var k: Vector2i = one["at"] + Vector2i(x, y); bad += int(p.ports.get(k) != one or p.kind_at(k) != Region.WILD or not p.town_at(k).is_empty() or p.is_wet(k) or p.sites.has(k) != (Garrison.held(one) and k == Garrison.gate_key(one)) or p.stops.has(k) or p.venues.has(k) or not String(p.places[k]).begins_with("mil_"))
			var back: Vector2i = one["way"][-1][0]; var seen := {back: true}; var queue := [back]; var met := false      # 그 길을 따라가면 마을이 나와요
			while not queue.is_empty() and not met:
				var k: Vector2i = queue.pop_back(); met = not p.town_at(k).is_empty()
				for e in [[Vector2i.RIGHT, 2, k], [Vector2i.LEFT, 2, k + Vector2i.LEFT], [Vector2i.DOWN, 1, k], [Vector2i.UP, 1, k + Vector2i.UP]]:
					if p.has(k + e[0]) and p.roads_at(e[2]) & e[1] and not seen.has(k + e[0]): seen[k + e[0]] = true; queue.append(k + e[0])
			ok(met, "%s is on a road to a town" % one["name"])
		ok(works.size() == 5 and fates.size() == 5 and bad == 0 and near >= 7.0, "all different, %.0f sectors from any town (%d bad)" % [near, bad]); ok(Region.new(sd).bases == p.bases, "same seed, same bases")
		var posts := p.places.keys().filter(func(k): return p.places[k] == "military"); var least: float = posts.map(func(k): return Garrison.gap(p, Rect2i(k, Vector2i.ONE))).min(); ok(posts.size() >= 3 and least >= 8.0, "%d small posts, %.1f sectors out" % [posts.size(), least])
	await process_frame
## 지은 모양: 정문으로 걸어 들어가 어느 구역이든 닿고, 전차와 헬기와 탄약고가 넉넉하고, 활주로는 비어 있어요
func baseland0(m) -> void: await _camp([0, 1])
func baseland1(m) -> void: await _camp([2, 3, 4])
func _camp(which: Array) -> void:
	var p := Region.new(777)
	for no in which:
		var one: Dictionary = p.bases[no]; var tiles := {}; var slow := 0; var foes := 0; var piles := 0; var blocked := 0; var kinds := {}; var props := {}; var types := {}
		for y in one["size"].y: for x in one["size"].x:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(x, y)); slow = maxi(slow, Time.get_ticks_msec() - t0); foes += s.foes.size(); piles += s.loot.size()
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things:
				var id: String = s.things[c].get("m", s.things[c]["id"]); props[id] = props.get(id, 0) + 1
				if id == "igate": tiles[c] = "."      # 검문을 받으면 열려요
			for v in s.vehicles: kinds[v["kind"]] = kinds.get(v["kind"], 0) + 1; blocked += int(Airport.surf(one, Airport.local(one, Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))).x, Airport.local(one, Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))).y) == Airport.RUNWAY)
			for b in s.buildings: types[b["type"]] = types.get(b["type"], 0) + 1
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		for v in range(7 * 64 + 10, 7 * 64 + 54): for u in range(40, 14 * 64 - 40): blocked += int(tiles[at.call(u, v)] != ".")
		ok(blocked == 0 and slow < 900, "%s: runway clear (%d), %d ms at worst" % [one["name"], blocked, slow])
		var from: Vector2i = at.call(6 * 64 + 24, 1); var seen := {from: true}; var queue := [from]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var nb: Vector2i = c + d
				if not seen.has(nb) and ".,:fod".contains(tiles.get(nb, "#")): seen[nb] = true; queue.append(nb)
		var shut := []
		for row in range(1, 11): for su in 14:
			var open := 0; var got := 0
			for v in range(row * 64 + 8, row * 64 + 58, 3): for u in range(su * 64 + 8, su * 64 + 58, 3): var c: Vector2i = at.call(u, v); if ".,".contains(tiles[c]): open += 1; got += int(seen.has(c))
			if open < 40 or got < open * 0.95: shut.append([su, row, open, got])
		ok(shut.is_empty(), "every zone is reached from the gate %s" % [shut])
		var tanks: int = kinds.get("tank", 0) + kinds.get("apc", 0) + kinds.get("spg", 0); ok(tanks > 8 and types.get("barracks", 0) >= 24 and types.has("armyhq") and types.has("messhall") and types.has("hospital"), "%d tanks and carriers, %s" % [tanks, types])
		ok(foes > 200 and piles > 80 and Garrison.pieces(one).size() >= 5, "%d dead, %d piles, %d aircraft" % [foes, piles, Garrison.pieces(one).size() - 1])
		ok(["guardtower", "igloo", "pillbox", "targets", "firingline", "climbtower", "radome", "bigtank", "oldtank", "podium", "rwall", "hardshelter", "gatepost", "pitberm", "pitback", "camonet", "dometent", "domegreen", "peaktent", "duckbunker", "washbox", "watercart", "towerlamp", "conex", "pullup", "gazebo", "wedge", "searchroof", "detector", "searchtable", "kennel", "gatetower", "armyfuel"].all(func(i): return props.has(i)) and props.get("igloo", 0) > 30, "all in place: %d magazines, %d towers %s" % [props.get("igloo", 0), props.get("guardtower", 0), ["guardtower", "igloo", "pillbox", "targets", "firingline", "climbtower", "radome", "bigtank", "oldtank", "podium", "rwall", "hardshelter", "gatepost", "pitberm", "pitback", "camonet", "dometent", "domegreen", "peaktent", "duckbunker", "washbox", "watercart", "towerlamp", "conex", "pullup", "gazebo", "wedge", "searchroof", "detector", "searchtable", "kennel", "gatetower", "armyfuel"].filter(func(i): return not props.has(i))])
		# 전차는 호 안에 서 있고, 그 주차장은 철조망 얹은 담으로 막혀서 문으로만 드나들어요
		ok(props["pitberm"] >= 16 and props["rwall"] > 1200, "%d berms, %d cells of razor wall" % [props["pitberm"], props["rwall"]])
		var row := -1; var col := -1
		for y in 11: for x in 14: if row < 0 and Garrison.zone(one, x, y) == "T": row = y; col = x
		var span: Vector2i = Garrison._park(col); var leaks := 0
		for u in range(span.x, span.y + 1): for w in [8, 61]: leaks += int(".,:".contains(tiles[at.call(u, row * 64 + w)]))
		for w in range(9, 61): for u in [span.x, span.y]: leaks += int(".,:".contains(tiles[at.call(u, row * 64 + w)]) and (w < 31 or w > 38))
		ok(leaks == 0, "the tank park is shut in (%d gaps)" % leaks)
		if Garrison.held(one):
			var f := Garrison.fort(one); var gaps := 0; var r: Rect2i = f["rect"]
			for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if (x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1) and not c in f["gate"] and not c in f["back"]: gaps += int(tiles[c] != "J")
			var stuck: Array = f["posts"].filter(func(e): return e[1] == "" and not ".,".contains(tiles[e[0]]))
			ok(gaps == 0 and r.size.x * r.size.y == 46 * 54 and stuck.is_empty(), "the gate yard is walled all round (%d gaps, stuck %s)" % [gaps, stuck])
	await process_frame
## 바닷가의 항구 둘과 해군기지: 마을 밖의 해안에 있고, 길로 마을과 이어지고, 앞은 바다예요
func harbors0(m) -> void: await _harbors([777, 5, 1])
func harbors1(m) -> void: await _harbors([42, 12, 99])
func _harbors(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var bad := 0; ok(p.harbors.size() == 3, "seed %d: %d harbours" % [sd, p.harbors.size()])
		for one in p.harbors:
			for e in one["way"]: bad += int(p.roads_at(e[0]) & e[1] == 0)
			var land := Harbor.quay(one) / 64
			for y in one["size"].y: for x in one["size"].x:
				var k: Vector2i = one["at"] + Vector2i(x, y); bad += int(p.ports.get(k) != one or p.kind_at(k) != Region.WILD or not p.town_at(k).is_empty() or p.sites.has(k) or p.stops.has(k) or p.venues.has(k) or not Places.LIST.has(p.places[k]))
				if y >= land: bad += int(p.coast_y(k.x * 64 + 32) > k.y * 64 + 64)
			var queue := [one["way"][0][0]]; var seen := {queue[0]: true}; var met := false      # 앞길을 따라가면 마을이 나와요
			while not queue.is_empty() and not met:
				var k: Vector2i = queue.pop_back(); met = not p.town_at(k).is_empty()
				for e in [[Vector2i.RIGHT, 2, k], [Vector2i.LEFT, 2, k + Vector2i.LEFT], [Vector2i.DOWN, 1, k], [Vector2i.UP, 1, k + Vector2i.UP]]:
					if p.has(k + e[0]) and p.roads_at(e[2]) & e[1] and not seen.has(k + e[0]): seen[k + e[0]] = true; queue.append(k + e[0])
			ok(met, "%s is on a road to a town" % one["name"])
		ok(bad == 0, "on the shore, outside the towns (%d bad)" % bad); ok(Region.new(sd).harbors == p.harbors, "same seed, same harbours")
	await process_frame
## 지은 모양: 앞길에서 걸어 들어가 어느 구역과 부두 끝까지 닿고, 배 속으로는 못 지나가요
func harborland0(m) -> void: await _quay(0)
func harborland1(m) -> void: await _quay(1)
func harborland2(m) -> void: await _quay(2)
func _quay(no: int) -> void:
	var p := Region.new(777); var one: Dictionary = p.harbors[no]; var navy: bool = one["kind"] == "navy"; var tiles := {}; var slow := 0; var foes := 0; var piles := 0; var props := {}; var types := {}; var notes := 0; var boats := 0; var drowned := 0
	for y in one["size"].y: for x in one["size"].x:
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(x, y)); slow = maxi(slow, Time.get_ticks_msec() - t0); foes += s.foes.size(); piles += s.loot.size()
		for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
		for c in s.things: var id: String = s.things[c].get("m", s.things[c]["id"]); props[id] = props.get(id, 0) + 1; notes += int(id == "note")
		for c in s.tops: if s.tops[c]["id"] == "mach": props[s.tops[c]["m"]] = props.get(s.tops[c]["m"], 0) + 1
		for v in s.vehicles:
			var c := Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0)); var wet: bool = s.tiles[(c.y - s.oy) * 64 + c.x - s.ox] == "~"; boats += int(v["kind"] == "boat"); drowned += int(wet != (v["kind"] == "boat"))
		for b in s.buildings: types[b["type"]] = types.get(b["type"], 0) + 1
	var from := Airport.area(one, Rect2i(6 * 64 + 32 if navy else 3 * 64 + 32, 1, 1, 1)).position; var seen := {from: true}; var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS: if not seen.has(c + d) and ".,:fod".contains(tiles.get(c + d, "#")): seen[c + d] = true; queue.append(c + d)
	var shut := []; var land := Harbor.quay(one)
	for row in range(1 if navy else 0, land / 64): for su in 14:
		var open := 0; var got := 0
		for v in range(row * 64 + 12, row * 64 + 58, 3): for u in range(su * 64 + 9, su * 64 + 56, 3): var c := Airport.area(one, Rect2i(u, v, 1, 1)).position; if ".,".contains(tiles[c]): open += 1; got += int(seen.has(c))
		if open < 40 or got < open * 0.95: shut.append([su, row, open, got])
	for e in Harbor.DECK_NAVY if navy else Harbor.DECK_PORT:
		var got := 0; var r: Rect2i = e[0]
		for v in range(r.position.y, r.end.y): for u in range(r.position.x, r.end.x): got += int(seen.has(Airport.area(one, Rect2i(u, v, 1, 1)).position))
		if got < r.get_area() * 0.4: shut.append([r, got])
	ok(shut.is_empty(), "%s: every zone and pier is reached on foot %s" % [one["name"], shut]); ok(slow < 900 and drowned == 0, "%d ms at worst, %d cars in the water" % [slow, drowned])
	var ships: Array = Harbor.pieces(one).map(func(e): return e["id"]); var want: Array = ["destroyer", "subm", "mercyship", "carrierbow", "carferry"] if navy else ["boxbow", "boxbridge", "cruisebow", "carferry", "stscrane", "trawler", "yacht", "tugboat"]
	ok(want.all(func(q): return ships.has(q)), "%d ships and cranes" % ships.size()); ok(foes > 200 and piles > 60 and boats >= (1 if navy else 2) and notes >= (4 if navy else 4), "%d dead, %d piles, %d boats, %d notes" % [foes, piles, boats, notes])
	var items: Array = ["anchormark", "portalcrane", "lighthouse", "bollard", "tetra", "carrierisle", "deckjet", "guardtower", "rwall"] if navy else ["boxstacka", "boxstackb", "rtg", "reacher", "boxcar", "lighthouse", "tetra", "bollard", "netrack", "netheap", "fishbins", "potstack", "icetower", "slipboat", "palm"]
	ok(items.all(func(q): return props.has(q)), "missing %s" % [items.filter(func(q): return not props.has(q))]); ok(types.get("carrier", 0) == 2 if navy else types.get("house", 0) > 15 and types.has("terminal"), "%s" % [types])
	for e in Harbor.pieces(one): for c in e["solid"]: if tiles.get(c) in [".", ","] and e["id"] != "stscrane": drowned += 1
	ok(drowned == 0, "no walking through hulls (%d)" % drowned)
	await process_frame
## 이 층에서 계단으로부터 못 닿는 방의 수
func shut_rooms(w, b, f: int) -> int:
	var from := Buildings.stair_down(b, f); var seen := {from: true}; var queue := [from]; var bad := 0; var r := Buildings.rect_of(b)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for k in 4:
			var nb: Vector2i = c + WorldMap.DIRS[k]
			if r.has_point(nb) and not seen.has(nb) and "fod^v".contains(w.tile_at(nb)) and not w._sector_at(c).walled(c, k): seen[nb] = true; queue.append(nb)
	for q in b["rooms"][str(f)]: bad += int(not seen.keys().any(func(c): return Rect2i(q[0], q[1], q[2], q[3]).has_point(c)))
	return bad
## 항공모함: 부두에서 격납고로 들어가 두 건물을 지나고, 계단으로 비행갑판에 올라 앞쪽 갑판까지 걸어가요
func carrier(m) -> void:
	var w = m.world; var one: Dictionary = w.plan.harbors[2]; var a: Vector2i = one["at"] * 64 + Harbor.CARRIER.position; m.player.ghost = true
	m.player.position = w.center_of(a + Vector2i(30, 60)); await wait(3.0)
	var ids := [w.building_at(a + Vector2i(4, 20)), w.building_at(a + Vector2i(4, 80))]; ok(ids[0] >= 0 and ids[1] >= 0 and ids[0] != ids[1] and ids.all(func(i): return w.buildings[i]["type"] == "carrier" and int(w.buildings[i]["roof"]) == 3), "two halves %s" % [ids])
	var from := a + Vector2i(25, 9); var seen := {from: true}; var queue := [from]; var rooms := {}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var nb: Vector2i = c + d
			if not seen.has(nb) and not w._sector_at(c).walled(c, WorldMap.DIRS.find(d)) and (nb.x < a.x + 22 or nb.y == a.y + 9) and nb.x >= a.x and nb.y >= a.y and nb.y < a.y + 126 and nb.x <= a.x + 25 and ".,:fod".contains(w.tile_at(nb)): seen[nb] = true; queue.append(nb)
	for no in 2:
		var b: Dictionary = w.buildings[ids[no]]; var r := Buildings.rect_of(b); var in_ := seen.keys().filter(func(c): return r.has_point(c)).size(); ok(in_ > 300, "half %d is entered from the pier (%d cells)" % [no, in_]); ok(Buildings.stair_up(b, 2).x >= 0, "stairs to the deck")
		for f in 3:
			if f > 0: w.floors.go(ids[no], f); await wait(0.2)
			for q in b["rooms"][str(f)]: rooms[q[4]] = true
			if f > 0: ok(shut_rooms(w, b, f) == 0, "floor %d: every cabin has a way in" % f)
		w.floors.go(ids[no], 0)
	ok(["hangarhall", "dorm", "messhall", "infirmary", "armsroom", "meeting"].all(func(q): return rooms.has(q)), "rooms %s" % [rooms.keys()])
	var top: Vector2i = Buildings.stair_up(w.buildings[ids[0]], 2); var walk := {top: true}; queue = [top]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in WorldMap.DIRS:
			var nb: Vector2i = c + d
			if not walk.has(nb) and w.building_at(nb) in ids and w.roof_of(nb) == 3 and not w._tops_block.has(nb): walk[nb] = true; queue.append(nb)
	ok(walk.has(a + Vector2i(9, 120)) and walk.size() > 1800, "the whole flight deck is walkable (%d cells)" % walk.size())
## 지은 모양: 도시 쪽 길에서 터미널을 지나 활주로까지 걸어가고, 유리벽과 비행기는 못 지나가요. 활주로는 끝까지 비어 있어요
func portland(m) -> void:
	var p := Region.new(777); var faces := {}
	for one in p.airports:
		if faces.has(one["face"]) or one["long"] > 20: continue
		faces[one["face"]] = true; var tiles := {}; var slow := 0; var walls := {}; var foes := 0; var piles := 0; var planes := 0; var props := {}; var runway := 0; var blocked := 0; var lay: Array = one["rows"]
		for y in one["size"].y: for x in one["size"].x:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(x, y)); slow = maxi(slow, Time.get_ticks_msec() - t0); foes += s.foes.size(); piles += s.loot.size(); planes += s.vehicles.filter(func(v): return v["kind"] == "plane" and v["hp"] > 0.0).size()
			for j in 4096: tiles[Vector2i(s.ox + j % 64, s.oy + j / 64)] = s.tiles[j]
			for c in s.things:
				if s.things[c]["id"] in ["airwall", "airjet"]: walls[c] = true
				if s.things[c].has("m"): props[s.things[c]["m"]] = props.get(s.things[c]["m"], 0) + 1
			for v in s.vehicles: blocked += int(Airport.surf(one, Airport.local(one, Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))).x, Airport.local(one, Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))).y) == Airport.RUNWAY)
		for y in range(lay.find("run") * 64 + 10, lay.find("run") * 64 + 54): for x in range(40, one["long"] * 64 - 40): runway += 1; blocked += int(tiles[Airport.area(one, Rect2i(x, y, 1, 1)).position] != ".")
		ok(blocked == 0 and runway > 20000, "face %d: a clear runway of %d cells (%d blocked)" % [one["face"], runway, blocked]); ok(slow < 900, "%d ms at worst" % slow)
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		var from: Vector2i = at.call(one["mid"] * 64 + 24, 1); var seen := {from: true}; var queue := [from]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				var nb: Vector2i = c + d
				if not seen.has(nb) and ".,:fod".contains(tiles.get(nb, "#")): seen[nb] = true; queue.append(nb)
		var term: int = lay.find("term") * 64; var hall := 0; var lost := 0
		for u in range(one["t0"] * 64 + 3, one["t1"] * 64 - 3): for w in range(15, 55):
			var c: Vector2i = at.call(u, term + w)
			if tiles[c] == ".": hall += 1; lost += int(not seen.has(c))
		ok(hall > 8000 and lost < 40, "the whole hall is open (%d of %d lost)" % [lost, hall]); ok(seen.has(at.call(one["long"] * 32, lay.find("run") * 64 + 32)), "from the road to the runway"); ok(walls.size() > 900 and walls.keys().all(func(c): return not seen.has(c)), "%d cells of glass and planes" % walls.size())
		ok(foes > 60 and piles > 40 and planes >= 1, "%d dead, %d piles, %d planes that fly" % [foes, piles, planes]); ok(["checkin", "xray", "bagbelt", "gateseat", "atc", "flightboard", "windsock", "radar"].all(func(id): return props.has(id)), "%s" % [props])
		var all := Airport.pieces(one); ok(all.size() > 10 and all.all(func(e): return e["looks"].all(func(l): return Art.has(l[0]) if Art.ready() else true)), "%d planes and bridges" % all.size())
	ok(faces.size() >= 3, "built facing %s" % [faces.keys()]); await process_frame
## 경비행기로 활주로를 달려 뜨고 다시 내려요. 터미널 안은 비를 막아 주고, 들어서면 지붕이 걷혀요
func portfly(m) -> void:
	await create_timer(0.3).timeout; m.set_process(false); var w = m.world; var p = m.player; var one: Dictionary = w.plan.airports.filter(func(o): return o["long"] < 20)[0]; var row: int = one["rows"].find("run") * 64 + 32
	var a := Vector2i(Airport.spot(one, 60, row).floor()); p.position = w.center_of(a); w.focus(p.position); await create_timer(1.2).timeout; w.focus(p.position); clear_out(m)
	var v = m._make_vehicle({"id": "p1", "kind": "plane", "x": w.center_of(a).x, "y": w.center_of(a).y, "dir": Airport.turn(one, Vector2.RIGHT).angle(), "fuel": 200.0, "hp": 180.0, "air": false})
	p.prof["plane"] = 3; v.rider = p; p.vehicle = v; v.used = true; p.set_process(false); await create_timer(0.1).timeout; var said := ""; var far := 0
	for i in 200:
		v.step(0.05, 1.0, 0.0); far = i; p.position = v.position; w.focus(p.position)
		if i % 4 == 0: await process_frame
		if v.speed > 400.0: said = v.toggle_flight()
		if v.air: break
	ok(v.air, "took off after %.1f s: %s" % [far * 0.05, said]); ok(Airport.surf(one, Airport.local(one, w.cell_of(v.position)).x, row) == Airport.RUNWAY, "still over the runway")
	v.position = w.center_of(Vector2i(Airport.spot(one, one["long"] * 32, row).floor())); p.position = v.position; w.focus(p.position); await create_timer(1.0).timeout; ok(v.toggle_flight() == "착륙했다" and not v.air, "landed")
	await create_timer(2.5).timeout      # 바퀴가 닿을 때까지
	v.speed = 0.0; ok(p.dismount(), "out on the ground (%.2f up)" % v.alt); v.queue_free(); var hall: Vector2 = w.center_of(Vector2i(Airport.spot(one, one["mid"] * 64 + 20, one["rows"].find("term") * 64 + 41).floor()))
	p.position = hall; w.focus(hall); await create_timer(1.0).timeout; w.focus(hall); p.set_process(true); await create_timer(0.2).timeout; ok(p.sheltered(), "under the terminal roof"); ok(m.view.venue_mode.get(one["at"], Vector2i.ZERO).x == 1, "the roof is drawn away"); ok(w.place_name(hall).contains("국제공항"), w.place_name(hall))
	p.position = w.center_of(Vector2i(Airport.spot(one, one["mid"] * 64 + 32, one["rows"].find("apron") * 64 + 60).floor())); w.focus(p.position); await create_timer(0.6).timeout; ok(not p.sheltered(), "open sky over the apron")
## 자는 떼: 조용하면 안 깨고, 옆에서 걷거나 총을 쏘면 깨요. 멀어졌다 돌아와도 그대로 자고 있어요
func sleepers(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; var o: Vector2i = w.plan.stadium * 64; p.position = w.center_of(o + Vector2i(64, 100)); w.focus(p.position)
	for i in 80:
		await create_timer(0.1).timeout; p.health = 100.0
		if m.zombies.get_children().filter(func(z): return z.dozing).size() > 180: break
	var down: Array = m.zombies.get_children().filter(func(z): return z.dozing); ok(down.size() > 180, "%d asleep" % down.size()); m.set_process(false); m.cycle.set_process(false); w.darkness = 0.0
	for z in m.zombies.get_children(): if not z.dozing: z.queue_free()
	var z: Zombie = down[0]; p.position = z.position + Vector2(0, 90); await create_timer(0.5).timeout; ok(z.dozing and z.lurking() and z.health > 0.0, "sleeps while I stand by"); ok(down.filter(func(q): return is_instance_valid(q) and q.dozing).size() > down.size() - 6, "so do the others")
	w.make_noise(p.position, 100.0); ok(z.dozing, "a soft step"); w.make_noise(p.position, 200.0); ok(not z.dozing and z.rise > 0.0, "a loud one"); z.hurt(1.0, p.position); await create_timer(3.0).timeout; ok(z.state == Zombie.State.CHASE or z.state == Zombie.State.INVESTIGATE, "up and after me"); p.health = 100.0
	var n: int = down.filter(func(q): return is_instance_valid(q) and q.dozing).size(); w.make_noise(w.center_of(o + Vector2i(64, 66)), 2600.0); var up: int = down.filter(func(q): return is_instance_valid(q) and not q.dozing).size(); ok(up > 250, "a gunshot wakes them all (%d)" % up); p.health = 100.0
	var one: Zombie = m.make_zombie_at(w.center_of(o + Vector2i(66, 66))); var key: Vector2i = w.sector_key(w.cell_of(one.position)); one.dozing = true; one.set_meta("nest", key); m._nests[key] = []; m._zactive[key] = true
	p.position = w.center_of(w.start_cell); m._stream_zombies(); ok(m._nests[key].any(func(f): return String(f[2]) == "walker~"), "remembered asleep")
## 지은 모양: 담에는 철문 말고 틈이 없고, 안은 다 걸어서 닿아요
func jail(m) -> void:
	for sd in [777, 5]:
		var p := Region.new(sd); var key: Vector2i = p.places.find_key("prison"); var s := Sector.generate(p, key); var o := key * 64
		var out := reach(s, o + Vector2i(1, 31)); var yard: Vector2i = o + Vector2i(30, 32)
		ok(out.has(yard), "in through the open gate")
		for y in Prison.GATE: ok(s.things.get(o + Vector2i(6, y), {}).get("id", "") == "pgateopen", "gate leaf %d" % y); s.set_tile(o + Vector2i(6, y), "J")
		ok(not reach(s, o + Vector2i(1, 31)).has(yard), "no other way in"); var inside := reach(s, yard); var lost := 0
		for y in range(o.y + 7, o.y + 57): for x in range(o.x + 7, o.x + 57): lost += int(".,f".contains(s.tile_at(Vector2i(x, y))) and not inside.has(Vector2i(x, y)))
		ok(lost == 0, "every corner can be walked to (%d lost)" % lost); var blocks := s.buildings.filter(func(b): return b["type"] == "cellblock"); ok(blocks.size() == 2 and s.buildings.size() == 5, "two blocks, five buildings")
		for b in blocks:
			var cells := Prison.cells_of(b); var good := 0
			for d in cells: good += int(s.tile_at(d) == "d" and s.tile_at(d + Vector2i(1, 0)) == "w" and s.furniture.values().size() > 0 and (s.tile_at(d + Vector2i.UP) == "f" or s.tile_at(d + Vector2i.UP) == "f"))
			ok(cells.size() == 12 and good == 12, "twelve barred cells (%d good)" % good)
			var r := Buildings.rect_of(b); ok(s.furniture.keys().any(func(c): return r.has_point(c) and s.furniture[c]["type"] == "cellpanel"), "a lever board"); ok(s.furniture.keys().filter(func(c): return r.has_point(c) and s.furniture[c]["type"] == "bunk").size() >= 12, "bunks")
			ok(s.things.keys().any(func(c): return r.has_point(c) and s.things[c].has("text")), "something to read")
		ok(s.vehicles.size() >= 3, "%d vehicles" % s.vehicles.size())
	await process_frame
## 놀이: 갇힌 놈, 철창, 열쇠, 조작반, 담 안의 거점, 녹슨 자물쇠, 저장
func prison(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; var J = m.prison; var key: Vector2i = w.plan.places.find_key("prison"); var o := key * 64
	m.locks.on = false; p.position = w.center_of(o + Vector2i(14, 26)); w.focus(p.position)
	for i in 60:
		await create_timer(0.1).timeout
		if J._blocks.has(key): break
	ok(J._blocks.has(key), "the prison is known"); await create_timer(1.0).timeout; m.set_process(false)
	var held: Array = m.zombies.get_children().filter(func(z): return z.has_meta("cell")); ok(held.size() > 10 and held.size() < 25, "%d behind bars" % held.size())
	for z in m.zombies.get_children(): if not z.has_meta("cell"): z.queue_free()
	await create_timer(0.3).timeout; ok(held.all(func(z): return w.pens.has(w.cell_of(z.position))), "each in a cell")
	var id: Vector3i = held[0].get_meta("cell"); var door := Vector2i(id.x, id.y); var hall := door + (Vector2i.DOWN if w.pens.has(door + Vector2i.UP) else Vector2i.UP)
	ok(w.sight_clear(w.center_of(hall), w.center_of(door - (hall - door))) and w.reach_clear(w.center_of(hall), w.center_of(door - (hall - door))), "seen and speared through the bars")
	w.damage_barrier(door, 9999.0); ok(w.tile_at(door) == "d", "bars do not break"); ok(not w.toggle_door(door), "and do not open by hand")
	p.position = w.center_of(hall); p.look = Vector2.ZERO; await create_timer(0.2).timeout; p.health = 100.0; p._look_around(); ok(p.near_door == door, "at the bars"); p.use_door(); ok(w.tile_at(door) == "d", "locked without a key")
	J.keys[key] = true; p.use_door(); ok(w.tile_at(door) == "o" and not held[0].has_meta("cell") and J.emptied.has(id), "the key opens one"); p.health = 100.0
	held[0].position = w.center_of(door - (hall - door)); held[0].state = Zombie.State.WANDER; J.shut_cell(door); ok(w.tile_at(door) == "d" and held[0].has_meta("cell") and not J.emptied.has(id), "shut in again")
	held[0].hurt(9999.0, p.position); await create_timer(0.6).timeout; ok(J.emptied.has(id) and not is_instance_valid(J._live.get(id)), "a dead one stays dead")
	# 철문을 닫으면 담 안이 다 내 집
	p.position = w.center_of(o + Vector2i(7, 32)); await create_timer(0.6).timeout; ok(J.near == "gate" and J.hint() != "", "by the gate"); ok(not J.gate_shut(key) and not w.homes.has(key), "open at first")
	var z2: Zombie = m.make_zombie_at(w.center_of(o + Vector2i(30, 32))); z2.set_physics_process(false); z2.set_process(false); J.push_gate(key); ok(J.gate_shut(key) and not w.homes.has(key), "shut, but not alone")
	ok(not w.walkable(o + Vector2i(6, 31), 0) and not w.can_break_fence(o + Vector2i(6, 31)), "nothing gets through"); z2.queue_free(); await create_timer(1.0).timeout
	ok(w.homes.has(key) and w.is_my_zone(o + Vector2i(30, 32)) and w.is_base(o + Vector2i(30, 32)) and w.by_zone(o + Vector2i(30, 32)), "all of it is mine"); ok(not w.is_settlement(o + Vector2i(30, 32)) and w.zone_of(o + Vector2i(3, 32)) < 0, "but not the road")
	var was: int = m.zombies.get_child_count(); m._add_zombies(key, 12); ok(m.zombies.get_children().all(func(z): return z.has_meta("cell") or not J.inside_of(key).has_point(w.cell_of(z.position))), "none wander in"); ok(m.zombies.get_child_count() >= was, "")
	for z in m.zombies.get_children(): if not z.has_meta("cell"): z.queue_free()
	ok(w.place_facility(o + Vector2i(30, 31), "D") and w.free_bed() == o + Vector2i(30, 31), "room for people")
	# 녹슨 자물쇠
	var left: int = J.still_in(key).size(); await process_frame; ok(J.break_one() and J.still_in(key).size() == left - 1, "a lock gives way (%d left)" % (left - 1)); await create_timer(0.7).timeout; ok(not w.homes.has(key), "no longer safe")
	for z in m.zombies.get_children(): if not z.has_meta("cell"): z.queue_free()
	await create_timer(0.7).timeout; ok(w.homes.has(key), "safe again")
	# 조작반
	var b: Dictionary = J._blocks[key][0]; var at := Vector2i(-1, -1)
	for c in w.furniture: if w.furniture[c]["type"] == "cellpanel" and Buildings.rect_of(b).has_point(c): at = c
	for d in WorldMap.DIRS: if w.walkable(at + d, 0): p.position = w.center_of(at + d)
	await create_timer(0.6).timeout; ok(J.touch() and m.ask != null, "the board answers"); var a = m.ask; print(a.text()); ok(a.text().contains("모두 열기"), "opens them all"); J.pull_all(b, true); p.health = 100.0
	ok(Prison.cells_of(b).keys().all(func(d): return w.tile_at(d) == "o"), "every cell open"); for z in m.zombies.get_children(): if not z.has_meta("cell"): z.queue_free()
	await create_timer(0.4).timeout; J.pull_all(b, false); ok(Prison.cells_of(b).keys().filter(func(d): return w.tile_at(d) == "d").size() >= 11, "and shut")
	# 위층
	var i: int = w.building_at(Vector2i(b["x"] + 2, b["y"] + 5)); p.position = w.center_of(w.floors.landing(Buildings.stair_up(b, 0), 0)); w.floors.go(i, 1); p.floor_changed.emit(); await create_timer(0.8).timeout
	var up: Array = m.zombies.get_children().filter(func(z): return z.floor_at == 1); ok(up.size() > 3 and up.all(func(z): return z.has_meta("cell") and z.visible), "%d upstairs" % up.size()); w.floors.go(i, 0); p.floor_changed.emit(); await create_timer(0.3).timeout
	ok(up.all(func(z): return not is_instance_valid(z) or not z.visible), "they stay up there")
	var save: Dictionary = JSON.parse_string(JSON.stringify(J.to_save())); var n: int = J.emptied.size(); J.from_save(save); ok(J.emptied.size() == n and J.keys.has(key) and w.homes.has(key), "remembered"); await create_timer(0.7).timeout; ok(J._blocks.has(key), "learned again")

## 놀이공원의 모양: 정문으로 들어가서 제어반과 모든 길에 닿고, 큰 도시 가까이에 있어요
func fairland(m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); var key: Vector2i = p.places.find_key("funfair"); var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, key); var ms := Time.get_ticks_msec() - t0; var o := key * 64
		var near := p.towns.any(func(t): return int(t["rank"]) >= 2 and Vector2(key - Vector2i(t["x"], t["y"])).length() - float(t["r"]) <= 5.0); ok(near, "by a city"); ok(ms < 900, "%d ms" % ms)
		var got := reach(s, o + Vector2i(1, 31)); var n := {}
		for c in s.things: n[s.things[c]["id"]] = n.get(s.things[c]["id"], 0) + 1
		print(n); ok(n.get("ride", 0) > 90 and n.get("stall", 0) >= 8 and n.get("fairlamp", 0) >= 14 and n.get("fairbox", 0) == 1, "rides, stalls and lamps")
		ok([Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)].any(func(d): return got.has(o + Funfair.BOX + d)), "the board can be reached"); ok(got.has(o + Vector2i(31, 38)) and got.has(o + Vector2i(47, 18)) and got.has(o + Vector2i(27, 46)), "so can the rides")
		ok(s.buildings.size() == 3 and s.buildings.all(func(b): return Buildings.rect_of(b).size.x > 0), "three buildings"); ok(s.foes.size() > 20, "%d visitors" % s.foes.size())
		var line := Funfair.track(); var blocked := 0
		for e in line: if e[1] < 58.0 and WorldMap.GROUND.contains(s.tile_at(o + Vector2i((e[0] as Vector2).floor()))): blocked += 1
		ok(blocked < 6, "low track is in the way (%d open)" % blocked); ok(line.size() > 180 and line.all(func(e): return e[0].x > 5.0 and e[0].x < 59.0 and e[0].y > 40.0 and e[0].y < 59.0), "%d bits of track inside the fence" % line.size())
	await process_frame
## 전기와 미끼: 연료, 시계 스위치, 음악, 몰려오는 놈들, 비어 가는 동네, 안전바, 저장
func fair(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; var F = m.funfair; var key: Vector2i = w.plan.places.find_key("funfair"); var o := key * 64
	m.cycle.set_process(false); w.mains = false; p.position = w.center_of(o + Funfair.BOX + Vector2i(0, 1)); w.focus(p.position)
	for i in 60:
		await create_timer(0.1).timeout; p.health = 100.0; p.position = w.center_of(o + Funfair.BOX + Vector2i(0, 1))
		if F.near and m._zactive.has(key): break
	ok(F.near and F.hint() != "", "at the board"); m.set_process(false); for z in m.zombies.get_children(): if z.position.distance_to(p.position) < 900.0: z.queue_free()
	await process_frame; ok(F.touch() and m.ask != null, "it answers"); var a = m.ask; p.fuel = 0; print(a.text()); ok(not a.text().contains("올린다") and not F.turn_on(key), "no power, no fuel"); p.fuel = 2; ok(a.text().contains("연료를 붓는다"), "pour some"); a.pressed(1, false); ok(p.fuel == 1 and F.park(key)["left"] >= Funfair.BURN, "a can goes in")
	ok(a.text().contains("올린다") and a.text().contains("시계"), "ready"); F.park(key)["wait"] = 0.3; await create_timer(0.6).timeout; ok(F.park(key)["on"], "the clock starts it"); p.health = 100.0
	await create_timer(1.5).timeout; ok(F.music().x > 0.2 and F.music().y > 0.6, "music %s" % F.music()); w.darkness = 0.8; ok(F.lights().size() >= 6 and F.lights()[0][3] > 0.05, "lights"); w.darkness = 0.0; p.health = 100.0
	ok(m.ambience.mix(false, false)["organ"] > 0.2, "heard outside"); var far: Zombie = m.make_zombie_at(w.center_of(o + Vector2i(1, 6))); w.make_noise(F._middle(key), Funfair.LOUD); ok(far.state == Zombie.State.INVESTIGATE, "it calls them")
	# 둘레에서 끌려와요
	p.position = w.center_of(o + Vector2i(56, 56)); var was: int = m.zombies.get_child_count(); var came := 0; for i in 60: came += int(F._pull(key))
	ok(came > 10 and m.zombies.get_child_count() == was + came, "%d came" % came); var drained := 0; for k in m._zpop: if not m._zactive.has(k) and maxi(absi(k.x - key.x), absi(k.y - key.y)) <= 4: drained += m._sector_target(k) - int(m._zpop[k][0])
	ok(drained >= came, "from the streets around (%d)" % drained); ok(m.zombies.get_children().slice(-came).all(func(z): return z.position.distance_to(p.position) >= m.view_reach()), "never before my eyes"); for z in m.zombies.get_children(): z.queue_free()
	await process_frame; p.health = 100.0
	# 떠나 있어도 모여요
	m._zactive.erase(key); var n0: int = m._nests[key].size(); for i in 20: F._pull(key)
	ok(m._nests[key].size() > n0 + 5, "they gather while I am away"); m._zactive[key] = true
	# 꼭대기의 차가 내려와요
	var q: Dictionary = F.park(key); q["spin"] = 1.0; var top: float = q["train"]; var line := Funfair.track(); ok(line[int(top)][1] > 200.0, "stuck near the top (%d)" % line[int(top)][1])
	for i in 4000:
		F._run_train(key, q, 0.02)
		if q["ridden"]: break
	ok(q["ridden"] and q["stop"] > 0.0 and line[int(q["train"])][1] < 40.0, "it comes down to the platform"); ok(m.zombies.get_children().filter(func(z): return not z.is_queued_for_deletion()).size() >= 6, "and they get off"); for z in m.zombies.get_children(): z.queue_free()
	var save: Dictionary = JSON.parse_string(JSON.stringify(F.to_save())); F.from_save(save); ok(F.park(key)["on"] and F.park(key)["ridden"] and F.park(key)["left"] > 100.0, "remembered")
	F.park(key)["left"] = 0.05; await create_timer(0.4).timeout; ok(not F.park(key)["on"] and F.music().y < 1.0, "the fuel runs out"); w.mains = true; ok(F.turn_on(key), "town power needs none"); F.turn_off(key); ok(not F.park(key)["on"], "off")
	var masks := 0; for i in 80: var z = m.make_zombie_at(w.center_of(o + Vector2i(30, 38))); z.set_meta("nest", key)
	F._dress(key); for z in m.zombies.get_children(): masks += int(z.has_meta("mask"))
	ok(masks > 0 or not Art.ready(), "%d in costume" % masks)

## 꿈나라 랜드의 제어반: 구역마다 하나씩 있고, 걸어서 닿아요
func midwayland(m) -> void:
	for sd in [777, 5]:
		var p := Region.new(sd); var all := Park.boxes(p); ok(all.size() == 11 and all.values().has("main"), "seed %d: %d boards" % [sd, all.size()])
		for land in Park.RING: ok(all.values().has(land), "a breaker for " + land)
		var some: Array = all.keys(); for c: Vector2i in ([some[0]] + some.slice(1 + sd % 4, 4 + sd % 4)):
			var s := Sector.generate(p, Vector2i(c.x >> 6, c.y >> 6)); var id: String = s.things.get(c, {}).get("id", "nothing"); var o := Vector2i(s.ox, s.oy)
			ok(id == ("parkbox" if all[c] == "main" else "fairbox"), "%s stands at %s (%s)" % [id, c - o, all[c]])
			var got := reach(s, o + (Vector2i(32, 40))) if s.is_open(o + Vector2i(32, 40)) and all[c] == "main" else reach(s, o + Vector2i(32, 58)); ok([Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)].any(func(d): return got.has(c + d)), "within reach on foot")
	for id in ["megacoaster", "flume", "coaster"]:
		var w := Rides.way(id); ok(w["at"].size() > 100 and w["all"] > 10.0, "%s takes %.0f s" % [id, w["all"]]); var jump := 0.0; for i in range(1, w["at"].size()): jump = maxf(jump, w["at"][i].distance_to(w["at"][i - 1]))
		ok(jump < 1.2, "no gaps (%.2f)" % jump)
	var w2 := Rides.way("megacoaster"); ok(Rides.along(w2, Rides.mega_time(0.0))[0].z > 9.0, "the train begins stuck at the top"); ok(is_equal_approx(Rides.mega_time(999.0), Rides.mega_time(999.0 + w2["all"] + Rides.REST)), "round and round")
	ok(Rides.lift(1.0) == 0.0 and Rides.lift(11.0) > 300.0 and Rides.lift(13.0) < 100.0, "the drop tower drops")
	await process_frame
## 꿈나라 랜드의 전기: 연료, 차례로 켜지기, 구역 차단기, 불빛, 음악, 몰려오는 놈들, 열차에서 내리는 이들, 불꽃놀이, 저장
func midway(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; var M = m.midway; var box: Vector2i = Park.boxes(w.plan).find_key("main"); var gate: Vector2i = w.plan.park["gate"]
	m.cycle.set_process(false); w.mains = false; p.fuel = 0; p.ghost = true; p.position = w.center_of(box + Vector2i(0, 1)); w.focus(p.position)
	for i in 60:
		await create_timer(0.1).timeout; p.health = 100.0; p.position = w.center_of(box + Vector2i(0, 1))
		if M.near == "main" and m._zactive.has(gate): break
	ok(M.near == "main" and M.hint() != "", "at the main board"); m.set_process(false); clear_out(m); await process_frame
	ok(M.touch() and m.ask != null, "it answers"); var a = m.ask; print(a.text()); ok(not a.text().contains("스위치를 올린다") and not M.turn_on(), "no power, no fuel"); p.fuel = 2; ok(M.pour() and p.fuel == 1 and M.left >= Midway.BURN and a.text().contains("중앙 스위치를 올린다"), "a can goes in")
	ok(M.thirst() > 0.95, "all of it is thirsty"); for k in Park.RING: M.land(k)["cut"] = true
	ok(M.thirst() < 0.3, "the castle alone is not"); for k in Park.RING: M.land(k)["cut"] = false
	M.wait = 0.2; await create_timer(0.5).timeout; ok(M.up, "the clock starts it"); ok(M.land("")["spin"] >= 0.0 and M.land("world")["spin"] == 0.0, "one land after another")
	for i in 260: M._process(0.1)
	await process_frame      # 소리의 크기는 프레임마다 한 번 재요
	ok(Park.RING.all(func(k): return M.land(k)["spin"] == 1.0) and M.spin(box) == 1.0, "all awake"); ok(M.music().x > 0.4 and is_equal_approx(M.music().y, 1.0) and m.ambience.mix(false, false)["organ"] > 0.2, "music %s" % M.music()); ok(m.signals.sources().any(func(s): return s[0] == M.beacon()), "seen from afar")
	w.darkness = 1.0; M._relight(); ok(M.level(box) == 4 and M.level(Vector2i(100, 100)) == 0 and M.tone(box).r > 2.0 and M.tone(Vector2i(100, 100)) == Color.WHITE, "flooded with light, the city is not")
	# 차단기
	var far: String = "speed"; M.throw(far, true); for i in 120: M._process(0.1)
	ok(M.land(far)["spin"] == 0.0 and M.land("fairy")["spin"] == 1.0, "one land is dark"); var t: float = M.land(far)["turn"]; M._process(0.1); ok(M.land(far)["turn"] == t, "and stands still"); M.throw(far, false); M.land(far)["hold"] = 0.0
	# 몰려와요
	M.left = 9999.0; var lit: Vector2i = w.plan.park["cells"].keys().filter(func(k): return w.plan.park["cells"][k]["land"] == "fairy" and not m._zactive.has(k))[0]; m._zpop[lit] = [2, m.cycle.day]; var came := 0; for i in 40: came += int(M._pull(lit))
	ok(came >= 5 and int(m._zpop[lit][0]) == 2 + came if not m._nests.has(lit) else came >= 5, "%d gather in the light" % came); for i in 80: M._pull(lit)
	ok(M._count(lit) <= Midway.CROWD if not m._nests.has(lit) else m._nests[lit].size() <= Midway.CROWD, "but not without end")
	var walker: Zombie = m.make_zombie_at(w.center_of(gate * 64 + Vector2i(32, 40))); w.make_noise(M._middle(gate), Midway.LOUD); ok(walker.state == Zombie.State.INVESTIGATE, "it calls them"); clear_out(m)
	# 꼭대기의 열차
	var top: Vector2i = w.plan.park["cells"].keys().filter(func(k): return w.plan.park["cells"][k]["land"] == "speed" and w.plan.park["cells"][k].has("grand"))[0]; M.let_off = false; M._was_top = true; M.land("speed")["turn"] = 0.0; M.land("speed")["spin"] = 1.0; m._zactive[top] = true
	p.position = w.center_of(top * 64 + Vector2i(32, 52)); w.focus(p.position); await create_timer(1.0).timeout; clear_out(m); M.land("speed")["turn"] = 0.0; M.let_off = false; M._was_top = true
	for i in 1200:
		M.land("speed")["turn"] += 0.1; M._come_down()
		if M.let_off: break
	ok(M.let_off and m.zombies.get_child_count() >= 5, "%d get off the train" % m.zombies.get_child_count()); clear_out(m)
	# 불꽃놀이
	ok(M.begin_show() and M.shows == Midway.SHOWS - 1 and not M.begin_show(), "one show at a time"); for i in 60: M._process(0.1)
	ok(M.bursts.size() > 0, "%d in the sky" % M.bursts.size()); ok(M.lights().size() > 0 or M.bursts.size() > 0, "and light"); M.show = 0.0
	var save: Dictionary = JSON.parse_string(JSON.stringify(M.to_save())); M.throw("ghost", true); M.from_save(save); ok(M.up and M.let_off and M.shows == Midway.SHOWS - 1 and not M.land("ghost")["cut"] and M.land("fairy")["spin"] == 1.0, "remembered"); M.from_save({}); ok(not M.up and M.shows == Midway.SHOWS, "old saves start dark")
	M.up = true; M.left = 0.01; M._process(0.1); ok(not M.up, "the fuel runs out"); w.mains = true; ok(M.turn_on(), "town power needs none"); M.turn_off(); w.darkness = 0.0; M._relight()

## 동물원의 모양: 우리 넷이 모두 열려 있어서 안까지 걸어 들어가요
func zooland(m) -> void:
	for sd in [777, 5, 91]:
		var p := Region.new(sd); var key: Vector2i = p.places.find_key("zoo"); var s := Sector.generate(p, key); var o := key * 64; var got := reach(s, o + Vector2i(1, 32)); var n := {}
		for c in s.things: n[s.things[c]["id"]] = n.get(s.things[c]["id"], 0) + 1
		print(n); ok(n.get("zbar", 0) > 230 and n.get("zgate", 0) == 4 and n.get("board", 0) >= 4 and n.get("note", 0) >= 3, "bars, gates and signs"); ok(s.buildings.size() == 2, "two buildings")
		for q in Zoo.PENS:
			var r: Rect2i = q["r"]; var walk := 0; var wet := 0; var rock := 0
			for y in range(r.position.y + 1, r.end.y - 1): for x in range(r.position.x + 1, r.end.x - 1): walk += int(got.has(o + Vector2i(x, y))); wet += int(s.tile_at(o + Vector2i(x, y)) == "~"); rock += int(s.tile_at(o + Vector2i(x, y)) == "R")
			ok(walk > 120 and wet > 15 and rock > 3, "%s: %d floor, %d water, %d rock" % [q["who"], walk, wet, rock]); s.set_tile(o + q["door"], "J"); s.set_tile(o + q["door"] + Vector2i(1, 0), "J")
		var shut := reach(s, o + Vector2i(1, 32)); ok(Zoo.PENS.all(func(q): return not shut.has(o + q["r"].get_center() + Vector2i(0, 5))), "no other way in"); ok(got.has(o + Vector2i(38, 32)), "into the aviary")
	await process_frame
## 떼: 도시를 떠돌고, 내 가까이에서 풀려나고, 쓰러뜨리면 다시는 안 나와요
func zoo(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; var Z = m.zoo; m.wildlife.auto = false; m.wildlife.set_process(false); Z.set_process(false); Z.bands.clear(); Z._begin()
	ok(Z.bands.size() == Zoo.HERDS.size(), "%d bands" % Z.bands.size()); var size := 64.0 * 48.0
	for b in Z.bands: ok((b["at"] / size).distance_to(Z.city() if b["hunt"] else Vector2(Z.home())) < 7.0, "%s starts where it should" % b["kind"])
	m.cycle.day = 3; var t: Dictionary = Z.bands[0]; t["at"] = p.position + Vector2(size * 6.0, 0); var came := 0
	for i in 200: Z._aim(t); came += int(t["goal"].distance_to(p.position) < 800.0)
	ok(came > 30 and came < 120, "now and then it comes for me (%d)" % came); t["goal"] = p.position; var far: float = t["at"].distance_to(p.position); for i in 30: Z._tick = 0.0; t["rest"] = 0.0; Z._process(1.0)
	ok(t["at"].distance_to(p.position) < far - 800.0, "on its way")
	for k in [2, 3, 5, 6, 7]:
		var b: Dictionary = Z.bands[k]; var done := false
		for i in 20:
			done = Z.appear(b)
			if done: break
		ok(done and b["live"].size() == b["n"], "%s: %d" % [b["kind"], b["live"].size()]); ok(b["live"].all(func(a): return a.position.distance_to(p.position) > 900.0), "out of sight")
		for a in b["live"]: ok(not Art.ready() or not Art.layers(a.art(), "idle", 0).is_empty(), a.kind + " has a face")
	var lions: Dictionary = Z.bands[2]; ok(lions["live"][0].kind == "lion" and lions["live"][1].kind == "lioness", "a lion and his lionesses")
	lions["live"][1].hurt(9999.0); Z._watch(lions); ok(lions["n"] == 3, "one lioness fewer"); var who: Animal = lions["live"][1]; ok(who.dead() and who.meat > 0, "and meat"); for a in lions["live"]: a.hurt(9999.0)
	Z._watch(lions); ok(lions["n"] == 0 and lions["live"].is_empty(), "gone for good"); var elly: Dictionary = Z.bands[5]; for a in elly["live"]: a.queue_free()
	await process_frame; Z._watch(elly); ok(elly["n"] == 2 and elly["live"].is_empty(), "the ones that wandered off are still out there")
	var save: Dictionary = JSON.parse_string(JSON.stringify(Z.to_save())); Z.from_save(save); ok(Z.bands.size() == Zoo.HERDS.size() and Z.bands[2]["n"] == 0 and Z.bands[5]["n"] == 2, "remembered"); ok(m.wildlife._made.has("lion") or m.sfx._streams.has("lion"), "a roar")
## 호랑이: 등을 보이면 다가와 덮치고, 눈을 마주치면 엎드려 멈추고, 큰 소리에 달아나요
func hunted(m) -> void:
	await create_timer(0.4).timeout; var w = m.world; var p = m.player; m.wildlife.auto = false; m.set_process(false); m.cycle.set_process(false); w.darkness = 0.0; m.zoo.set_process(false); clear_out(m); for a in m.wildlife.get_children(): a.queue_free()
	var o := Vector2i(-1, -1)      # 탁 트인 들판
	for y in range(2, w.height / 64 - 2):
		for x in range(2, w.width / 64 - 2):
			if w.plan.kind_at(Vector2i(x, y)) == Region.WILD and w.plan.places.get(Vector2i(x, y), "") == "zoo": o = Vector2i(x, y) * 64
	p.position = w.center_of(o + Vector2i(12, 33)); w.focus(p.position); await create_timer(1.0).timeout; clear_out(m); p.position = w.center_of(o + Vector2i(12, 33)); p.set_process(false); p.set_physics_process(false); p.in_safe_zone = false
	var away := Vector2(-1, -1); var toward := Vector2(1, 1)       # look는 화면 방향이에요: (세계 +x) = (1, 1)
	var t: Animal = m.wildlife.make("tiger", p.position + Vector2(420, 0), 5, {}); p.look = away; p.moving = true; p.health = 100.0
	await create_timer(0.8).timeout; ok(t.state != Animal.State.STALK and t.state != Animal.State.HUNT, "a tiger does not hunt me unprovoked"); t.position = p.position + Vector2(420, 0); t._rest(); t.stun = 0.0; t._angry = 60.0
	for i in 40:
		await create_timer(0.05).timeout
		if t.state == Animal.State.STALK: break
	ok(t.state == Animal.State.STALK, "it has seen me"); var d0 := t.position.distance_to(p.position); await create_timer(0.6).timeout; ok(t.position.distance_to(p.position) < d0 - 15.0 and t.anim == "stalk", "creeps up behind (%d)" % int(d0 - t.position.distance_to(p.position)))
	p.look = toward; await create_timer(0.15).timeout; var at := t.position; await create_timer(0.5).timeout; ok(t.position == at and t.anim == "lie" and t.state == Animal.State.STALK, "freezes when I look")
	p.look = away
	for i in 160:
		await create_timer(0.05).timeout
		if p.health < 100.0: break
	ok(p.health < 100.0 and p.health > 30.0, "and pounces when I do not (%d)" % p.health); await create_timer(0.7).timeout; ok(t.state == Animal.State.FLEE, "then slips away"); p.health = 100.0
	t.state = Animal.State.STALK; t._foe = p; t._t = 0.2; t.position = p.position + Vector2(300, 0); p.look = toward; await create_timer(0.6).timeout; ok(t.state == Animal.State.FLEE, "stared down"); p.look = away
	t._rest(); t._foe = null; t.position = p.position + Vector2(300, 0); t._fear = 0.0; w.make_noise(p.position, 700.0); w.make_noise(p.position, 700.0); await create_timer(0.15).timeout; ok(t.state == Animal.State.FLEE, "gunfire drives it off")
	var b: Animal = m.wildlife.make("bear", p.position + Vector2(120, 0), 6, {}); w.rain = 0.0; var hp: float = b.health; await create_timer(0.8).timeout; ok(b.state in [Animal.State.STALK, Animal.State.HUNT], "the bear warns"); b.hurt(20.0, p.position); ok(b.health < hp and b.stun < 0.1, "hard to shove"); b.queue_free()
	var e: Animal = m.wildlife.make("elephant", p.position + Vector2(260, 0), 7, {}); var z: Zombie = m.make_zombie_at(e.position + Vector2(70, 0)); z.set_physics_process(false); z.set_process(false); var zh: float = z.health
	for i in 80:
		await create_timer(0.05).timeout; p.health = 100.0
		if not is_instance_valid(z) or z.health < zh: break
	ok(not is_instance_valid(z) or z.health < zh, "the elephant tramples the dead")
## 운하와 개울 (canals.gd): 막다른 물길이 없고, 끝은 모두 강이나 바다예요
func canals0(_m) -> void: await _canals([777, 5])
func canals1(_m) -> void: await _canals([91, 12])
func canals2(_m) -> void: await _canals([1, 42])
func canals3(_m) -> void: await _canals([99, 2024])
func _canals(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var bad := []; var ends := 0; var towns := {}
		for k in p.canals:
			var way: int = p.canals[k]["way"]; towns[p.town_at(k).get("name", "")] = true
			for w in Canals.WAYS:
				if way & w and not int(p.canals.get(k + Canals.WAYS[w], {"way": 0})["way"]) & Canals.BACK[w]: bad.append(k)
			if way in [0, 1, 2, 4, 8]:
				ends += 1
				if not Canals._open_water(p, k): bad.append(k)
			if p.sites.has(k) or p.stops.has(k) or p.shafts.has(k) or p.burrows.has(k) or p.venues.has(k) or p.ports.has(k): bad.append(k)
		ok(bad.is_empty(), "seed %d: no dead ends in %d sectors %s" % [sd, p.canals.size(), bad.slice(0, 5)]); ok(ends >= 2, "%d mouths" % ends)
		# 어느 물길에서 출발해도 강이나 바다에 닿아요
		var seen := {}; var queue: Array = p.canals.keys().filter(func(k): return Canals._open_water(p, k))
		for k in queue: seen[k] = true
		while not queue.is_empty():
			var k: Vector2i = queue.pop_back()
			for w in Canals.WAYS:
				if p.canals[k]["way"] & w and not seen.has(k + Canals.WAYS[w]): seen[k + Canals.WAYS[w]] = true; queue.append(k + Canals.WAYS[w])
		ok(seen.size() == p.canals.size(), "all joined to the river or the sea: %d of %d" % [seen.size(), p.canals.size()])
		for n in ["밀브룩", "노스게이트", "콜드워터"]: ok(towns.has(n), "seed %d: water through %s" % [sd, n])
		ok(Region.new(sd).canals == p.canals, "same seed, same canals")
	await process_frame
## 지은 물길: 구역의 경계에서 어긋나지 않고, 길과 만나는 데만 다리이고, 길로 사방에 걸어서 닿아요
func canalland0(_m) -> void: await _canalland(777)
func canalland1(_m) -> void: await _canalland(1)
func canalland2(_m) -> void: await _canalland(42)
func _canalland(sd: int) -> void:
	var p := Region.new(sd); var keys: Array = p.canals.keys(); var dry := []; var torn := []; var cut := []; var n := 0; var worst := 0
	for i in range(sd % 7, keys.size(), maxi(1, keys.size() / 70)):
		var k: Vector2i = keys[i]; var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, k); worst = maxi(worst, Time.get_ticks_msec() - t0); n += 1
		var m := Canals.mask(p, k); var wet := 0; var all := 0
		for c in 4096:
			if m[c] != 2: continue
			all += 1; wet += int(s.tiles[c] in "~J")
			if not s.tiles[c] in "~J.,:fbB": dry.append([k, c % 64, c / 64, s.tiles[c]])
		if wet < all * 0.6: dry.append([k, wet, all])
		# 도심에서 물이 물길의 자리 밖으로 한 칸도 새지 않아요
		if p.dense_at(k) > 0:
			for c in 4096:
				if s.tiles[c] == "~" and m[c] != 2 and not p.is_wet(k): dry.append([k, "spill", c % 64, c / 64]); break
		for w in [Canals.R, Canals.D]:
			if not p.canals[k]["way"] & w: continue
			var o := Canals.mask(p, k + Canals.WAYS[w]); var touch := false
			for a in 64: touch = touch or (m[a * 64 + 63] == 2 and o[a * 64] == 2 if w == Canals.R else m[63 * 64 + a] == 2 and o[a] == 2)
			if not touch: torn.append([k, w])
		if p.dense_at(k) > 0:
			var seen := reach(s, Vector2i(s.ox + 2, s.oy + 2))
			for c in [Vector2i(62, 2), Vector2i(2, 62), Vector2i(63, 63)]:
				if s.tile_at(Vector2i(s.ox, s.oy) + c) in ".," and not seen.has(Vector2i(s.ox, s.oy) + c): cut.append([k, c])
	ok(n > 50, "%d sectors" % n); ok(dry.is_empty(), "water all the way %s" % [dry.slice(0, 6)]); ok(torn.is_empty(), "meets its neighbour %s" % [torn.slice(0, 6)]); ok(cut.is_empty(), "walkable %s" % [cut.slice(0, 6)]); ok(worst < 900, "%d ms at worst" % worst)
	await process_frame
## 보트 (boating.gd): 운하의 다리 밑을 지나 옆 구역까지 가고, 그동안은 위에서 안 보이고, 내릴 수도 없어요
func boats(m) -> void:
	var p = m.player; var w = m.world; var q: Region = w.plan; p.ghost = false; p.god = false
	var from := Vector2i(-1, -1)
	for k in q.canals:
		var way: int = q.canals[k]["way"]; var on: Vector2i = k + Vector2i.DOWN
		if q.dense_at(k) > 0 and q.dense_at(on) > 0 and way & Canals.D and int(q.canals[on]["way"]) & Canals.D and int(q.canals[k]["wide"]) == 4 and not q.places.has(k) and not q.places.has(on): from = k; break
	ok(from.x >= 0, "a canal that runs on south %s" % from)
	p.position = w.center_of(from * 64 + Vector2i(31, 45)); await wait(1.6); clear_out(m)
	# 이 길의 집배를 피해서 서쪽이나 동쪽 두 칸으로
	var lane := 0.0
	for x in [34.0, 36.0]:
		var free := true
		for y in range(40, 64 + 30): for dx in [-1, 0]: free = free and w.tile_at(from * 64 + Vector2i(int(x) + dx, y)) in ["~", "."]
		if free: lane = x; break
	ok(lane > 0.0, "a free lane past the houseboats")
	var at := Vector2(from * 64) * 48.0 + Vector2(lane, 50.0) * 48.0
	var v = m._make_vehicle({"id": "b1", "kind": "boat", "x": at.x, "y": at.y, "dir": PI / 2, "fuel": 300.0, "hp": 200.0}); await process_frame
	p.vehicle = v; v.rider = p; p.prof["sail"] = 1; p.position = v.position; p.set_process(false); v.keyed = true; v.cond = {"engine": 1.0, "tires": 1.0, "battery": 1.0}
	var under := 0; var hid := true; var stuck := true; var z = m.make_zombie_at(v.position + Vector2(90, 0)); z.set_process(false); z.kind = "walker"; z.state = Zombie.State.CHASE; z.remove_from_group("zombies")
	for i in 400:
		v.step(1.0 / 60.0, 1.0 if v.speed < 240.0 else 0.0, 0.0); p.position = v.position
		if v.below:
			under += 1; z.position = v.position + Vector2(60, 0); hid = hid and not z._can_see(60.0)
			if under == 20: stuck = not p.dismount() and p.vehicle == v
		if v.position.y > (from.y * 64 + 64 + 20) * 48.0: break
	ok(v.position.y > (from.y * 64 + 64 + 14) * 48.0, "through the bridge into the next block (%.1f)" % (v.position.y / 48.0 - from.y * 64)); ok(under > 20 and hid, "unseen under the bridge for %d frames" % under); ok(stuck, "no getting off under a bridge"); ok(not v.below, "out in the open again")
	# 물에 뜬 짐
	var c: Vector2i = w.cell_of(v.position); w.loot.erase(Vector3i(c.x, c.y, 0)); w.drop_loot(c, 0, {"plank": 3, "bandage": 1}); v.speed = 20.0; Boating.step(v)
	ok(int(v.cargo.get("plank", 0)) == 3 and int(v.cargo.get("bandage", 0)) == 1 and not w.loot.has(Vector3i(c.x, c.y, 0)), "fished out %s" % v.cargo)
	# 배로 떨어지는 놈
	z.queue_free(); var health: float = p.health; var one = m.make_zombie_at(v.position + Vector2(40, 0)); Boating.fall(one, v, true); await wait(0.6)
	ok(p.health < health and not is_instance_valid(one), "one drops into the boat: %.0f -> %.0f" % [health, p.health])
	health = p.health; one = m.make_zombie_at(v.position + Vector2(40, 0)); Boating.fall(one, v, false); await wait(0.6)
	ok(p.health >= health - 1.0 and not is_instance_valid(one), "one misses and goes under")
	await process_frame
## 강을 건너는 도로도 배가 밑으로 지나는 다리예요
func spans(m) -> void:
	var p = m.player; var w = m.world; var q: Region = w.plan
	var spans := 0; var tries := 0
	for i in range(0, q.river.size() - 1):
		var mid: Vector2 = q.river[i]
		for dy in range(-6, 7):
			var k := Vector2i(int(mid.x / 64.0), int(mid.y / 64.0) + dy)
			if tries < 4 and q.has(k) and q.is_wet(k) and q.roads_at(k) & 2 and not q.ports.has(k):
				tries += 1; p.position = w.center_of(k * 64 + Vector2i(32, 1)); await wait(0.7)
				for x in 64: spans += int(Boating.deck(w, k * 64 + Vector2i(x, 1)))
	ok(tries == 0 or spans > 20, "%d road cells over the river on %d crossings" % [spans, tries])
	await process_frame
## 선착장과 떠내려온 짐이 물길 곳곳에 있어요. 다시 지어도 같은 자리예요
func docks(_m) -> void:
	var p := Region.new(777); var piers := 0; var moored := 0; var floats := 0; var town := 0; var bad := 0; var keys: Array = p.canals.keys()
	for i in range(0, keys.size(), maxi(1, keys.size() / 130)):
		var k: Vector2i = keys[i]; var s := Sector.generate(p, k); var here := s.paving.count(Sector.PIER)
		town += int(s.kind != Region.WILD); piers += int(here > 0)
		if here > 0:
			var b := s.vehicles.filter(func(v): return v["kind"] == "boat"); moored += int(not b.is_empty())
			for v in b: if s.tile_at(Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))) != "~": bad += 1
			if Sector.generate(p, k).paving != s.paving: bad += 1
		for l in s.loot: floats += int(s.tile_at(Vector2i(l.x, l.y)) == "~")
	ok(piers >= 8 and piers < town, "%d piers in %d town blocks" % [piers, town]); ok(moored == piers and bad == 0, "a boat at every pier (%d, %d bad)" % [moored, bad]); ok(floats >= 15, "%d bundles adrift" % floats)
	await process_frame
## 작은 마을 서른 곳: 모두 다르고, 적어 둔 것이 다 있는 것들이에요 (villages.gd)
func villages(_m) -> void:
	var FACES := {}; for t in Themes.FACE.values(): for g in t.values(): for f in g: FACES[f] = true
	ok(Villages.LIST.size() == 30, "thirty"); var used := {}
	for key in ["line", "heart", "top", "shops"]:
		used = {}
		for n in Villages.LIST: used[str(Villages.LIST[n][key])] = true
		ok(used.size() == 30 or (key == "shops" and used.size() >= 27), "%s: %d kinds" % [key, used.size()])
	used = {}
	for n in Villages.LIST:
		var t: Dictionary = Villages.LIST[n]; var look := Streets.look(t["how"], n); used[str([look, t["wall"], t.get("tint", [])])] = true
		ok(Region.TOWN_NAMES.has(n), n); ok(Places.LIST.has(Villages.id_of(n)) and Villages.town_of(Villages.id_of(n)) == t, "%s has a square" % n)
		for tile in ["walk", "road"]: ok(not look.has(tile) or Art.has(look[tile]), "%s %s" % [n, tile])
		for lay in look["roof"]: ok(Art.has(lay[0]), "%s roof %s" % [n, lay[0]])
		ok(Art.has("s_lamp_%s/0" % look["lamp"]), "%s lamp" % n)
		for id in look["things"]: ok(id in Streets.CLASSIC or Art.has("s_st_%s/2" % id), "%s %s" % [n, id])
		for id in t["lawn"] + ([t["crop"]] if t["crop"] != "" else []): ok(Themes.SIZE.has(id) or Plants.SIZE.has(id), "%s %s" % [n, id])
		for w in t["wall"]: for f in t["wall"][w]: ok(f == "" or FACES.has(f), "%s %s" % [n, f])
		for id in t["shops"]: ok(Buildings.TYPES.has(id), "%s %s" % [n, id])
		for op in t["heart"]:
			if op[0] in ["m", "rows", "ring"]: ok(Themes.SIZE.has(op[1]) or Plants.SIZE.has(op[1]), "%s %s" % [n, op[1]])
			if op[0] == "v": ok(Vehicle.KINDS.has(op[1]), "%s %s" % [n, op[1]])
	ok(used.size() == 30, "%d looks" % used.size()); await process_frame
## 불타 버린 마을 말고는 어느 지도에서나 한복판이 있고, 적은 상징물이 다 서고, 건물마다 걸어서 닿아요
func hearts0(_m) -> void: await _hearts([777, 1])
func hearts1(_m) -> void: await _hearts([5, 42])
func hearts2(_m) -> void: await _hearts([12, 99])
func _hearts(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); ok(Region.new(sd).places == p.places, "same places"); var got := 0
		for t in p.towns:
			if not Villages.LIST.has(t["name"]): continue
			var id := Villages.id_of(t["name"]); var k = p.places.find_key(id)
			if k == null: ok(p.ash_at(Vector2i(t["x"], t["y"])) > 0, "%d %s has no square" % [sd, t["name"]]); continue
			got += 1; ok(p.town_at(k) == t and not p.sites.has(k) and not p.stops.has(k), "in its own village"); var s := Sector.generate(p, k)
			for op in Villages.LIST[t["name"]]["heart"]:
				if op[0] == "m": ok(s.things.has(Vector2i(s.ox + op[2], s.oy + op[3])), "%d %s lacks %s" % [sd, t["name"], op[1]])
			var seen := reach(s, Vector2i(s.ox + 1, s.oy + 1)); var from := Vector2i(-1, -1)
			for b in s.buildings:
				var r := Buildings.rect_of(b); var hit := false
				for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): hit = hit or seen.has(Vector2i(x, y))
				ok(hit, "%d %s: %s shut in" % [sd, t["name"], b["type"]])
				ok(b.has("top"), "%s roof colour" % t["name"])
		ok(got >= 26, "%d squares" % got); await process_frame
## 마을마다 하나씩 있는 일: 서른 곳 모두 자리가 있고, 일마다 드는 것과 나오는 것이 맞고, 저장돼요
func crafts(m) -> void:
	var C = m.crafts; var p = m.player; var w = m.world; p.ghost = true; m.set_process(false); clear_out(m)
	ok(Crafts.LIST.size() == 30 and Crafts.LIST.keys().all(func(n): return Villages.LIST.has(n)), "thirty villages"); var ids := {}; var sounds := {}
	for n in Crafts.LIST:
		var one: Dictionary = Crafts.LIST[n]; ids[str(one["acts"])] = true
		ok(Villages.LIST[n]["heart"].any(func(op): return op[0] == "m" and op[1] == one["at"]), "%s has %s" % [n, one["at"]])
		for a in one["acts"]:
			for id in a.get("need", {}).keys() + a.get("make", {}).keys() + ([a["have"]] if a.has("have") else []): ok(Player.ITEM_NAME.has(id) or Items.LIST.has(id) or id == "fuel" or (id.begins_with("w:") and Gear.WEAPONS.has(id.substr(2))), "%s: %s" % [n, id])
			ok(a.has("said") or a.has("fx"), "%s says something" % a["id"])
			if a.has("sound"): sounds[a["sound"]] = true
	ok(ids.size() == 30, "all different"); ok(C.spots().size() >= 26, "%d places on this map" % C.spots().size())
	# 가서 서면 손이 닿아요
	var mill: Rect2i = C.spots().get("리버사이드", Rect2i()); ok(mill.size.x > 0, "a mill")
	p.position = w.center_of(mill.position + Vector2i(mill.size.x / 2, mill.size.y)); w.focus(p.position)
	for i in 40:
		await create_timer(0.1).timeout; p.position = w.center_of(mill.position + Vector2i(mill.size.x / 2, mill.size.y)); p.health = 100.0; C._scan()
		if C.near != "": break
	ok(C.near == "리버사이드" and C.hint().contains("물레방아"), C.hint()); ok(C.touch() and m.ask.text().contains("곡식을 빻는다"), "it asks"); print(m.ask.text())
	ok(m.ask.pressed(1, false) == "모자라다" and p._chore.is_empty(), "nothing to grind"); p.stuff["grain"] = 2; m.ask.pressed(1, false); ok(not p._chore.is_empty(), "grinding"); ok(p.get_item("grain") == 2, "paid at the end")
	p._chore["t"] = 99.0; p._work_chore(0.1); ok(p.get_item("grain") == 0 and p.get_item("flour") == 2, "flour")
	ok(C.why_not("리버사이드", C.act_of("리버사이드", "sweep")) == "", "sweeps"); C._done("리버사이드", C.act_of("리버사이드", "sweep")); ok(C.why_not("리버사이드", C.act_of("리버사이드", "sweep")) != "", "not twice")
	# 나머지 일들도 끝까지
	p.equipped = "club"; p.weapons = {"club": 5, "crowbar": 100}; var worked := 0
	for n in Crafts.LIST:
		for a in Crafts.LIST[n]["acts"]:
			if not C.spots().has(n) or C.when(n, a["id"]) >= 0.0: continue
			if a.has("after") and C.when(n, a["after"]) < 0.0: ok(false, "%s after %s" % [a["id"], a["after"]])
			for id in a.get("need", {}): p.add_item(id, a["need"][id])
			if a.has("have") and p.get_item(a["have"]) == 0: p.add_item(a["have"], 3)
			if a["id"] == "crop": w.now += Crafts.DAY + 1.0
			if a.get("same", "") != "" or a.has("every"): w.now += Crafts.DAY
			if a.get("hot", false): C.hot_until = w.now + 10.0
			w.darkness = 0.9 if a.get("night", false) else 0.4; w.rain = 0.0
			var car: Vehicle = null
			if a.get("fx", "") in ["tune", "jump"]:
				ok(C.why_not(n, a) != "", "nothing parked"); car = Vehicle.new(); car.world = w; car.kind = "motorcycle" if a["fx"] == "tune" else "suv"; car.position = p.position + Vector2(80, 0); m.vehicles.add_child(car); car.cond["battery"] = 0.1
			var had: Dictionary = {}; for id in a.get("make", {}): had[id] = p.get_item(id)
			var said := [""]; var hear := func(t): said[0] = t
			p.message.connect(hear); ok(C.why_not(n, a) == "", "%s %s: %s" % [n, a["id"], C.why_not(n, a)]); C._done(n, a); p.message.disconnect(hear)
			ok(said[0] != "", "%s %s → %s" % [n, a["id"], said[0]]); worked += 1; p.health = 100.0
			for id in had: ok(p.get_item(id) > int(had[id]) or id.begins_with("w:"), "%s gives %s" % [a["id"], id])
			if car != null: ok(car.part("battery") == 1.0, "charged"); m.vehicles.remove_child(car); car.free()
	ok(p.weapons["club"] == 60, "sharpened"); ok(worked > 40, "%d jobs done" % worked); clear_out(m)
	# 정각의 종
	if C.spots().has("체스터필드"):
		C.tied = false; var at := Rect2(C.spots()["체스터필드"]).get_center() * 48.0; p.position = at; var heard := [0]; var f := func(_q, _r): heard[0] += 1
		w.noise.connect(f); C._hour = 3; w.now = 4 * Crafts.HOUR + 1.0; C._chime(); C._chime(); ok(heard[0] == 1, "strikes once"); C.tied = true; w.now += Crafts.HOUR; C._chime(); ok(heard[0] == 1, "tied up"); w.noise.disconnect(f)
	# 물건 쓰기
	p.near_trader = false; p.stuff["silver"] = 1; Items.use(p, "silver"); ok(p.stuff.get("silver", 0) == 1, "nobody to buy"); p.near_trader = true; var cash: int = p.money; Items.use(p, "silver"); ok(p.money == cash + Items.SILVER, "sold")
	m.corpses.list.clear(); m.corpses.add(p.position + Vector2(40, 0), Vector2.RIGHT, "walker", w.floors.now); p.stuff["lime"] = 1; Items.use(p, "lime"); ok(m.corpses.list.is_empty() and p.stuff.get("lime", 0) == 0, "limed")
	var data: Dictionary = JSON.parse_string(JSON.stringify(C.to_save())); var was: Dictionary = C.log.duplicate(); C.from_save(data); ok(C.log.size() == was.size() and C.tied and absf(C.when("체스터필드", "fix") - float(was["체스터필드/fix"])) < 0.1, "saved")
