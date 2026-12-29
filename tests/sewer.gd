extends "res://tests/base.gd"
## 하수도 (sewer.gd): 정해 둔 도시에만 있는지, 물길이 모두 이어지는지, 맨홀로 오르내리는지, 도면과 방들이 되는지
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([12, 42])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var got := {}; var bad := []; var holes := {}; var hearts := {}
		for k in p.sewers:
			var one: Dictionary = p.sewers[k]; got[one["city"]] = got.get(one["city"], 0) + 1; holes[one["city"]] = holes.get(one["city"], 0) + int(one["hole"]); hearts[one["city"]] = hearts.get(one["city"], 0) + int(one["kind"] == "heart")
			if p.rails.has(k) or p.kind_at(k) == Region.WILD or int(one["bits"]) == 0: bad.append(k)
			for way in Subway.STEP:
				if int(one["bits"]) & way and (not p.sewers.has(k + Subway.STEP[way]) or int(p.sewers[k + Subway.STEP[way]]["bits"]) & int(Subway.BACK[way]) == 0): bad.append([k, way])
		ok(bad.is_empty() and got.size() == Sewer.CITY.size() and got.keys().all(func(c): return Sewer.CITY.has(c)), "seed %d: %s %s" % [sd, got, bad])
		ok(got.keys().all(func(c): return hearts[c] == 1 and holes[c] >= 3), "seed %d: one hidden room, manholes %s" % [sd, holes])
		ok(Region.new(sd).sewers == p.sewers, "same seed, same sewers")
	await process_frame
func rooms0(_m) -> void: await _rooms(0)
func rooms1(_m) -> void: await _rooms(1)
## 도시 하나의 하수도를 다 지어서 어디든 걸어서 닿는지, 땅 위의 뚜껑이 있는지
func _rooms(part: int) -> void:
	var p := Region.new(777)
	for city in Sewer.CITY:
		if int(Sewer.CITY[city]["no"]) % 2 != part: continue
		var open := {}; var n := {}; var loot := 0; var notes := 0; var odd := []; var slow := 0; var lids := 0; var holes := 0; var ladders := 0; var start := Vector2i(-1, -1); var props := {}
		for k in p.sewers:
			if p.sewers[k]["city"] != city: continue
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, Subway.down(k)); slow = maxi(slow, Time.get_ticks_msec() - t0); loot += s.loot.size()
			for y in 64: for x in 64: if ".,:fod".contains(s.tiles[y * 64 + x]): open[Vector2i(s.ox + x, s.oy + y)] = true
			for c in s.things:
				var id: String = s.things[c].get("m", s.things[c]["id"]); props[id] = props.get(id, 0) + 1; notes += int(s.things[c].has("text"))
				if Traces.THINGS[s.things[c]["id"]].get("solid", false) != (s.tile_at(c) == "J"): odd.append([c, id])
			for c in s.loot: for item in s.loot[c]["items"]: n[item] = true
			var way := Sewer.way_of(s)
			if p.sewers[k]["hole"]:
				holes += 1; ladders += int(way.x >= 0)
				var up := Sector.generate(p, k); Sewer.open_lids(up, p); lids += int(Sewer.way_of(up).x >= 0)
				for d in WorldMap.DIRS: if way.x >= 0 and open.has(way + d): start = way + d
		var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS: if open.has(c + d) and not seen.has(c + d): seen[c + d] = true; queue.append(c + d)
		var lost := open.keys().filter(func(c): return not seen.has(c))
		ok(lost.size() < open.size() * 0.006 and odd.is_empty(), "%s: %d cells, %d cut off %s, odd %s" % [city, open.size(), lost.size(), lost.slice(0, 3), odd.slice(0, 3)])
		ok(ladders == holes and lids >= holes - 1, "%s: %d ladders, %d lids of %d" % [city, ladders, lids, holes])
		ok(loot >= 10 and notes >= 3 and slow < 700, "%s: %d bags, %d notes, %d ms, %s" % [city, loot, notes, slow, props])
		var strange := n.keys().filter(func(i): return i in ["medicine", "rope", "tape", "rag"]); ok(strange.is_empty(), "%s: real things only %s" % [city, strange])
	await process_frame
func calm(m) -> void:
	m.events.auto = false; m.player.ghost = true; m.player.set_process(true)
	for z in m.zombies.get_children(): z.queue_free()
func work(p) -> void:
	await wait(0.05)
	if not p._chore.is_empty(): p._chore["need"] = 0.02
	await wait(0.25)
func near(m, id: String, city: String) -> Vector2i:
	var w = m.world
	for k in w.plan.sewers:
		if w.plan.sewers[k]["city"] != city or id == "manhole" and not w.plan.sewers[k]["hole"]: continue
		var at: Vector2i = k if id == "manhole" else Subway.down(k); var s = w._ensure(at)
		for c in s.things:
			if s.things[c].get("m", s.things[c]["id"]) != id: continue
			for y in range(-3, 4): for x in range(-3, 4):
				var q: Vector2i = c + Vector2i(x, y)
				if not ".,:f".contains(w.tile_at(q)): continue
				m.player.position = w.center_of(q); w.focus(m.player.position); w.deep = m.player.position.y < 0.0; m.player.near_vehicle = null; m.deeds._scan()
				if m.deeds.what == id: calm(m); return m.deeds.near
	return Vector2i(-1, -1)
## 뚜껑을 들추고 내려갔다가 사다리로 올라와요. 뒤쫓던 놈은 따라오지 못해요
func climb(m) -> void:
	calm(m); var w = m.world; var p = m.player; var c := await near(m, "manhole", "그레이하버"); ok(c.x >= 0, "beside a lid"); if c.x < 0: return
	var z = m._make_zombie(w.cell_of(p.position) + Vector2i(1, 0), "walker"); z.alert(p.position)
	m.deeds.acts(c, "manhole")[0][1].call(); await work(p); ok(p.position.y < 0.0 and w.deep and w.away, "down the ladder"); await wait(0.6)
	ok(is_instance_valid(z) == false or z.position.y > 0.0, "it cannot climb down after me"); ok(w.place_name(p.position).contains("벽돌 하수도"), w.place_name(p.position)); ok(m.underground.lamps().size() > 0, "light falls through the lid")
	m.deeds._scan(); ok(m.deeds.what == "ladderup", "beside the ladder"); if m.deeds.what != "ladderup": return
	m.deeds.acts(m.deeds.near, "ladderup")[0][1].call(); await work(p); ok(p.position.y > 0.0 and not w.deep and Vector2(w.cell_of(p.position) - c).length() < 2.0, "up again at the same lid")
## 물에 들어가면 젖고 더러워져요. 도면을 읽으면 지도에 남아요. 방마다 하는 일
func below(m) -> void:
	calm(m); var w = m.world; var p = m.player; var c := await near(m, "drainmap", "그레이하버"); ok(c.x >= 0, "at the plan on the wall"); if c.x < 0: return
	m.deeds.acts(c, "drainmap")[0][1].call(); await work(p); ok(m.underground.pipes.has("그레이하버") and m.deeds.acts(c, "drainmap").is_empty(), "copied the pipes")
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.underground.to_save())); m.underground.pipes.clear(); m.underground.from_save(d); ok(m.underground.pipes.has("그레이하버"), "kept in the save")
	var k: Vector2i = w.sector_key(w.cell_of(p.position)); var wet := Vector2i(-1, -1)
	for y in 64: for x in 64: if Sewer.is_water(w.paving_at(k.x * 64 + x, k.y * 64 + y)) and w.tile_at(k * 64 + Vector2i(x, y)) == "f": wet = k * 64 + Vector2i(x, y)
	p.position = w.center_of(wet); p.wet = 0.0; var dirt: float = p.vit.dirt; for i in 6: m.underground._wade()
	ok(p.wet > 10.0 and p.vit.dirt > dirt, "wading: wet %.0f" % p.wet)
	c = await near(m, "moonstill", "스톤크릭"); ok(c.x >= 0, "at the still"); if c.x >= 0:
		p.add_item("glassbottle", 3 - p.get_item("glassbottle")); var had: int = p.get_item("soju"); m.deeds.acts(c, "moonstill")[0][1].call(); await work(p); ok(p.get_item("soju") == had + 3 and m.deeds.acts(c, "moonstill").is_empty(), "three bottles, then wait a day")
	c = await near(m, "steampipes", "메이플턴"); ok(c.x >= 0, "at the steam pipes"); if c.x >= 0: w.mains = true; p.wet = 70.0; m.deeds.acts(c, "steampipes")[0][1].call(); await work(p); ok(p.wet <= 35.0, "drier: %.0f" % p.wet)
	c = await near(m, "gatorplush", "그레이하버"); ok(c.x >= 0, "the white one"); if c.x >= 0: m.deeds.acts(c, "gatorplush")[0][1].call(); await work(p); ok(m.deeds.acts(c, "gatorplush").is_empty(), "shook hands")
	c = await near(m, "shanty", "레드필드"); ok(c.x >= 0 and m.deeds.acts(c, "shanty").size() == 1, "a shelter to look through")
