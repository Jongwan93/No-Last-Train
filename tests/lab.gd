extends "res://tests/base.gd"
## 지하 연구소 (lab.gd, lab_fit.gd, lab_relief.gd, labs.gd)
func boot() -> Node: return super.boot()
func frames(n: int) -> void:
	for i in n: await process_frame
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 자리: 마을 다섯 곳, 성격은 모두 다르고, 치료제는 한 곳뿐
func plan0(m) -> void: _plan(m, [777, 5])
func plan1(m) -> void: _plan(m, [91, 20261230])
func _plan(m, seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var towns := {}; var looks := {}; var cures := 0; var near := INF
		for l in p.labs:
			towns[l["town"]] = true; looks[l["theme"]] = true; cures += int(l["cure"]); var k: Vector2i = l["key"]
			if int(p.towns[l["town"]]["rank"]) != 0: ok(false, "a village")
			if p.kind_at(k) != Region.WILD or p.roads_at(k) != 0 or p.is_wet(k) or p.rails.has(k) or p.sewers.has(k) or p.places.has(k) or p.sites[k] != "hovel": ok(false, "an empty lot %s" % k)
			var t: Dictionary = p.towns[l["town"]]; near = minf(near, Vector2(k - Vector2i(t["x"], t["y"])).length() - float(t["r"]))
			if Vector2(k - Vector2i(t["x"], t["y"])).length() > float(t["r"]) + 9: ok(false, "close to its village")
		ok(p.labs.size() == 5 and towns.size() == 5 and looks.size() == 5 and cures == 1, "seed %d: five labs %s, one cure" % [sd, p.labs.map(func(l): return l["name"])])
		ok(Region.new(sd).labs == p.labs, "same seed, same labs")
	var q: Region = m.world.plan
	for i in 5:
		for k in [Lab.gate_key(i), Lab.main_key(i), Lab.main_key(i) + Vector2i.RIGHT]: if not q.can_make(k) or Lab.slot_of(k) != i: ok(false, "slots")
	ok(not q.can_make(Vector2i(7, -3)) and not q.can_make(Vector2i(6, -2)) and not q.can_make(Vector2i(46, -3)), "rock around them")
	for k in q.labs.size(): ok(q.place_name(q.labs[k]["key"]) == "", "nothing on the map gives the house away"); break
## 계단통: 층마다 꺾이며 끊기지 않고 내려가고, 마우스가 가리키는 자리를 제대로 찾아요
func _well(m, w, o: Vector2i) -> void:
	var was := INF; var jump := 0.0; var off := 0.0; var shut := 0
	for n in range(1, Lab.FLIGHTS + 1):
		for r: Rect2i in [Lab.pad(n - 1), Lab.leg(n)]:
			var a := Vector2(r.position) + Vector2(1, 1) if r.size == Vector2i(2, 2) else Vector2(r.position) + (Vector2(0.1, 1) if n & 1 else Vector2(1, 0.1)); var b := a if r.size == Vector2i(2, 2) else a + (Vector2(2.8, 0) if n & 1 else Vector2(0, 2.8))
			for k in 8:
				var p := (Vector2(o) + a.lerp(b, k / 7.0)) * 48.0; var h: float = w.relief.at(p.x / 48.0, p.y / 48.0)
				if was != INF: jump = maxf(jump, absf(was - h)); shut += int(h > was + 0.01)
				was = h; off = maxf(off, w.from_iso(w.iso(p)).distance_to(p)); shut += int(not w.walkable(w.cell_of(p), 0) and w.thing_at(w.cell_of(p)).is_empty())
	ok(jump < 12.0 and shut == 0 and off < 6.0, "fourteen flights down without a gap (%.1f, %.1f, %d)" % [jump, off, shut])
	var side: Vector2i = o + Lab.leg(3).position + Vector2i(1, 2); ok(w.thing_at(side).get("id", "") == "labrail" and not w.walkable(side, 0) and not w.walkable(o + Lab.leg(3).position + Vector2i(1, -1), 0), "railed on the open side, wall on the other")
## 본동의 모양을 글자로 (VERBOSE=1)
func draw(p: Dictionary) -> void:
	for y in range(0, 64, 2):
		var row := ""
		for x in range(0, 128, 1):
			var c: int = p["code"][y * 128 + x]
			row += " " if c == 0 else ("." if c == p["hall"] else char(97 + c - 80))
		print(row)
## 짓기: 규칙에 맞고, 카드가 있으면 모든 방에 닿고, 붉은 카드는 붉은 문 밖에 있어요
func dig(m) -> void:
	var p: Region = m.world.plan; var tops := []
	for i in 5:
		var th: int = p.labs[i]["theme"]; draw(Lab.layout(th, hash([p.seed, i])))
		var n := 0; var bad := 0; var kinds := {}; var tiles := {}; var things := {}; var foes := 0; var card := Vector2i.ZERO; var took := 0; var stuck := 0; var lost := 0
		for k in [Lab.gate_key(i), Lab.main_key(i), Lab.main_key(i) + Vector2i.RIGHT]:
			var t0 := Time.get_ticks_usec(); var s := Sector.generate(p, k); s.find_zones(); took = maxi(took, Time.get_ticks_usec() - t0)
			if Sector.generate(p, k).tiles != s.tiles: ok(false, "same twice")
			for y in 64: for x in 64: tiles[Vector2i(s.ox + x, s.oy + y)] = s.tiles[y * 64 + x]
			for c in s.things:
				var t: Dictionary = s.things[c]; things[c] = t; var info: Dictionary = Traces.THINGS[t["id"]]; kinds[t.get("m", t["id"])] = kinds.get(t.get("m", t["id"]), 0) + 1
				if info.get("solid", false) != (s.tile_at(c) == "J"): bad += 1; print("tile ", t)
				if t.has("m") and not Art.has("m_%s_%d/0" % [t["m"], int(t["rot"]) & 1]): bad += 1; print("art ", t["m"])
			for f in s.foes: foes += 1; stuck += int(s.tile_at(Vector2i(f[0], f[1])) != "f")
			for c in s.loot: if s.loot[c]["items"].has("redcard"): card = Vector2i(c.x, c.y); n += 1
		for from: Array in [[Lab.ladder_cell(i) + Vector2i.DOWN, true, false], [Lab.ladder_cell(i) + Vector2i.DOWN, false, false], [Lab.ups(p, i)[0] + Vector2i.DOWN, false, true], [Lab.ups(p, i)[0] + Vector2i.DOWN, false, false]]:
			var seen := {from[0]: true}; var queue: Array[Vector2i] = [from[0]]
			while not queue.is_empty():
				var c: Vector2i = queue.pop_back()
				for d in WorldMap.DIRS:
					var q: Vector2i = c + d
					if seen.has(q) or not tiles.has(q): continue
					if "fdo^v".contains(tiles[q]) or not from[1] and things.get(q, {}).get("id", "") == "labgate" and (things[q]["need"] == "labcard" or not from[2]): seen[q] = true; queue.append(q)
			var down: bool = from[0].x < Lab.main_key(i).x * 64
			if down: ok(seen.has(Lab.holes(i)[0]) != from[1], "%d: the stairwell is %s without the card" % [i, "shut"] if from[1] else "%d: the way down is clear" % i)
			elif from[2]: ok(seen.has(card) and not seen.has(Lab.main_key(i) * 64 + Lab.PLANS[th]["core"].position + Vector2i(1, 1)), "%d: the red card %s is outside the red doors" % [i, card])
			else:
				for c in tiles: if c.x >= Lab.main_key(i).x * 64 and "fdo".contains(tiles[c]) and not seen.has(c): lost += 1
		tops.append(foes); print(Lab.NAMES[th], " ", kinds, " %d us" % took)
		ok(bad == 0 and stuck == 0 and n == 1 and lost < 12, "%s: things sit right, %d corners cut off" % [Lab.NAMES[th], lost])
	ok(tops.min() > 70, "crowded %s" % [tops])
## 들어가기: 옷장을 치우면 뚜껑이 나오고, 사다리, 철문, 계단통, 본동
func way(m) -> void:
	var w = m.world; var u = m.underground; var l = u.labs; var me = m.player; var one: Dictionary = w.plan.labs[2]; var k: Vector2i = one["key"]; var pl := Lab.hovel_plan(k); var trap: Vector2i = pl["trap"]
	m.admin.on = true; m.admin.jump(k); await frames(30); clear_out(m)
	ok(w.building_at(trap) >= 0 and w.furniture.get(trap, {}).get("type", "") == "wardrobe" and w.thing_at(trap).is_empty(), "a wardrobe hides it")
	me.position = w.center_of(trap + Vector2i.DOWN); ok(w.walkable(trap + Vector2i.DOWN, 0), "room in front of it"); await frames(30)
	var d = m.deeds; d._scan(); ok(d.what == "", "nobody tells you"); l.sure[2] = true; d._scan(); ok(d.what == "wardrobe" and l.acts(trap, "shove").size() == 1, "the papers do")
	w.take_furniture(trap); await create_timer(0.7).timeout; ok(w.thing_at(trap).get("id", "") == "labtrap" and l.opened.has(2), "the hatch"); d._scan(); ok(d.what == "labtrap", "in reach")
	print(l.climb(trap)); await frames(5); clear_out(m); ok(w.deep and w.in_lab() and w.sector_key(w.cell_of(me.position)) == Lab.gate_key(2) and w.relief is LabRelief, "down in the cellar")
	ok(w.darkness < 0.2, "the lights are on"); ok(m.underground.lamps().size() > 5, "lamps %d" % m.underground.lamps().size())
	var g: Vector2i = Lab.gate_cells(2)[0]; ok(not w.walkable(g, 0) and l.acts(g, "seal")[0][0].begins_with("힘껏"), "shut"); me.add_item("labcard", 1); print(l.unlock(g)); await frames(2); ok(w.walkable(g, 0) and w.walkable(g + Vector2i.RIGHT, 0) and me.get_item("labcard") == 1, "the pass opens it and stays")
	var hole: Vector2i = Lab.holes(2)[0]; var h0: float = w.relief.at(32.5 + g.x - 31, g.y + 0.5); ok(h0 - w.relief.at(hole.x + 0.5, hole.y + 1.5) > 800.0, "it goes down %s" % h0); _well(m, w, g - Vector2i(31, 7))
	w._ensure(Lab.main_key(2)); ok(u.partner(hole) == Lab.ups(w.plan, 2)[0] and u.partner(Lab.ups(w.plan, 2)[1]) == Lab.holes(2)[1], "stairs meet"); me.position = w.center_of(hole + Vector2i.DOWN); ok(u.cross(hole), "crossed"); await frames(5); clear_out(m)
	ok(w.sector_key(w.cell_of(me.position)) == Lab.main_key(2) and w.relief == w.plan.relief and w.in_lab(), "in the lab: %s" % w.place_name(me.position))
	var red := []; for half in 2: for c in w._ensure(Lab.main_key(2) + Vector2i(half, 0)).things: if w.thing_at(c)["id"] == "labgate": red.append(c)
	me.add_item("redcard", 1); print(l.unlock(red[0])); ok(red.size() >= 3 and red.all(func(c): return w.thing_at(c)["id"] == "labgateopen") and me.get_item("redcard") == 0, "one red card opens all %d and is gone" % red.size())
	ok(u.cross(Lab.ups(w.plan, 2)[0]), "back up"); me.position = w.center_of(Lab.ladder_cell(2) + Vector2i.DOWN); print(l.climb(Lab.ladder_cell(2))); await frames(3); ok(not w.deep and w.cell_of(me.position) == trap and not w.relief is LabRelief, "and out")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(u.to_save())); l.opened.clear(); u.from_save(kept); ok(l.opened.has(2) and l.sure.has(2), "kept")
