extends "res://tests/base.gd"
## 사람들이 남긴 것들 (traces.gd)
func boot() -> Node: return super.boot()
func at_site(m, id: String, off := Vector2i(32, 32)) -> Vector2i:
	var key: Vector2i = m.world.plan.sites.find_key(id)
	m.player.level = 0; m.player.lift = 0.0
	m.player.position = m.world.center_of(key * 64 + off)
	await wait(1.0)
	return key
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 지도 여러 장에서: 자리가 충분한지, 두 번 만들어도 같은지, 놓인 것이 규칙에 맞는지
func plan0(m) -> void:
	for sd in [777, 5]:
		var t0 := Time.get_ticks_msec()
		var p := Region.new(sd); var n := {}
		for k in p.sites: n[p.sites[k]] = n.get(p.sites[k], 0) + 1
		print(sd, " ", n, " ", Time.get_ticks_msec() - t0, "ms")
		for id in Traces.SITES: ok(n.get(id, 0) >= (1 if id in ["haven", "refuge", "crossing", "span"] else (3 if id in ["fort_market", "fort_crew", "fort_dark", "fort_base"] else 5)), "seed %d has %s (%d)" % [sd, id, n.get(id, 0)])
		ok(Region.new(sd).sites == p.sites, "same seed, same sites")
		var close := 0
		for k in p.sites:
			if Traces._cheb(k, p.start_key) < 14: close += 1
		ok(close >= 4, "some are near the start (%d)" % close)
func plan1(m) -> void:
	var p: Region = m.world.plan
	var roofs := 0; var kinds := {}; var foes := 0; var bad := 0; var looked := 0; var stuck := 0; var took := 0
	var keys: Array = p.sites.keys().slice(0, 40)
	for i in range(0, p.kind.size()):
		if keys.size() >= 130: break
		if p.kind[i] != Region.WILD and i % 11 == 0: keys.append(Vector2i(i % Region.SW, i / Region.SW))
	keys.append(p.sites.find_key("fort_orphan")); keys.append(p.places.find_key("chinatown"))
	for a in p.ashes: keys.append_array([Vector2i(a["x"], a["y"]), Vector2i(a["x"] + 1, a["y"]), Vector2i(a["x"], a["y"] + 1)])
	for part in ["term", "apron"]:      # 공항의 유리벽과 비행기
		var one: Dictionary = p.airports[2]; keys.append(Airport.area(one, Rect2i(int(one["mid"]) * 64 + 20, one["rows"].find(part) * 64 + 20, 1, 1)).position / 64)
	keys.append(Airport.area(p.bases[0], Rect2i(6 * 64 + 32, 64 + 20, 1, 1)).position / 64)      # 군부대의 정문
	for key in keys:
		var t0 := Time.get_ticks_usec()
		var s := Sector.generate(p, key); took += Time.get_ticks_usec() - t0
		looked += 1; foes += s.foes.size()
		for c in s.things:
			var t: Dictionary = s.things[c]; var info: Dictionary = Traces.THINGS[t["id"]]
			kinds[t["id"]] = kinds.get(t["id"], 0) + 1
			if info.get("solid", false) != (s.tile_at(c) == "J"): bad += 1
			if t["id"] == "word" and not Art.has("t_" + t["word"]): bad += 1
			if info.get("name", "") != "" and info.get("solid", false) and not t["id"] in ["bowl", "airwall", "airjet", "gatepost", "hull"] and not Art.has("m_%s_%d/0" % [t["m"], t["rot"]] if t.has("m") else Traces.art_of(t)): bad += 1; print(t)
			if t.has("text") and "%s" in t["text"]: bad += 1; print(t["text"])
		roofs += int(not s.tops.is_empty())
		for f in s.foes: if not WorldMap.GROUND.contains(s.tile_at(Vector2i(f[0], f[1]))): stuck += 1
		var again := Sector.generate(p, key)
		if again.things != s.things or again.foes != s.foes or again.loot != s.loot or again.tiles != s.tiles: ok(false, "same twice %s" % key)
		# 적었다가 되살려도 같은지
	print(kinds, " foes ", foes, " in ", looked, " sectors, ms each ", took / 1000.0 / looked)
	ok(roofs >= 5, "camps on roofs (%d)" % roofs)
	ok(bad == 0, "things follow the rules (%d)" % bad)
	ok(stuck == 0, "nobody stands in a wall (%d)" % stuck)
	for id in Traces.THINGS:
		if not id in ["manhole", "hive", "spanrail", "spanphone", "dawncase", "spangate", "spangateopen", "pwall", "hull", "ptower", "pgate", "pgateopen", "stand", "swall", "ride", "fairbox", "parkbox", "fairlamp", "stall", "zbar", "zgate", "cage", "offer", "bucket", "gate", "gateopen", "igateopen", "igatepost", "patch", "laundry", "alarm", "mrail", "msign", "mhole", "mup", "mstep", "mpillar", "mgate", "mticket", "mstop", "plate", "msignexit", "mmap", "cliff", "labtrap", "labrail", "labgate", "labgateopen"]: ok(kinds.has(id) or id == "paint", "there is a " + id)
## 막은 골목: 동네 안에 있고, 담은 거의 다 집이고, 가구는 집과 집 사이와 골목 양 끝에만 있어요. 들판에는 없어요
func blocks(m) -> void:
	for sd in [777, 5]:
		var p := Region.new(sd); var n := 0; var wild := 0; var bad := 0; var loose := 0; var house := 0; var plug := 0; var widest := 0; var alone := 0; var small := 0; var took := 0
		var seen := {}
		for k in p.sites:
			var id: String = p.sites[k]; var kind := "fort" if id.begins_with("fort_") else id
			if not kind in ["fort", "village", "lair"] or k.y < 0 or id == "fort_base": continue   # 승강장 사람들은 tests/subway.gd, 군부대 정문은 tests/grounds.gd가 봐요
			if p.kind_at(k) == Region.WILD: wild += 1
			if seen.get(kind, 0) >= 14: continue
			seen[kind] = seen.get(kind, 0) + 1; n += 1
			var f: Dictionary = Traces.fort_plan(p, k) if kind == "fort" else (Traces.lair_plan(p, k) if kind == "lair" else Traces.village_plan(p, k))
			var t0 := Time.get_ticks_usec(); var s := Sector.generate(p, k); took += Time.get_ticks_usec() - t0
			if not s.has(f["hold"].position) or not s.has(f["hold"].end - Vector2i.ONE): bad += 1; print("out of the sector ", k, f["hold"])
			var r: Rect2i = f["rect"]
			for b in s.buildings:
				var br := Buildings.rect_of(b)
				if br.intersects(f["hold"]) and not f["hold"].encloses(br): bad += 1; print("cut in half ", k, br)
			# 네모의 변마다: 집이거나, 양쪽이 집인 틈이거나, 골목의 끝
			for side in 4:
				var run := 0; var long: int = r.size.x if side < 2 else r.size.y; var ends := (side >= 2) if f["west"] else (side < 2)
				for i in long + 1:
					var c := r.position + (Vector2i(i, 0 if side == 0 else r.size.y - 1) if side < 2 else Vector2i(0 if side == 2 else r.size.x - 1, i))
					if i < long and s.roof_of(c) == 0: run += 1; plug += 1; continue
					if i < long: house += 1
					if run > 0:
						widest = maxi(widest, run)
						if run > (int(f["wide"]) + 3 if ends else 2): loose += 1; print("long wall ", k, " ", run, " side ", side)
						if i == long or i - run == 0: alone += 1
					run = 0
			var others := 0
			for b in s.buildings: if not f["hold"].encloses(Buildings.rect_of(b)): others += 1
			if others < 2: small += 1
		print(sd, " ", seen, " houses ", house, " plugs ", plug, " widest ", widest, " ms ", took / 1000.0 / n)
		ok(wild == 0, "none of them out in a field (%d)" % wild)
		ok(bad == 0, "they fit in the street (%d)" % bad)
		ok(loose == 0 and alone == 0, "furniture only between houses and across the street (%d, %d)" % [loose, alone])
		ok(house > plug * 2, "the houses are the walls (%d to %d)" % [house, plug])
		ok(small <= n / 5, "with a neighbourhood around them (%d of %d alone)" % [small, n])
## 더미: 넘고, 뜯고, 거점 벽으로 쓰고, 덩치가 부수고
func heap(m) -> void:
	clear_out(m)
	var c := yard(m, 7, 7)
	for i in 5:
		for e in [Vector2i(i, 0), Vector2i(i, 4), Vector2i(0, i), Vector2i(4, i)]:
			if m.world.tile_at(c + e) != "J": ok(m.world.put_thing(c + e, {"id": "heap_boards", "rot": 0}), "put") if i == 0 and e == Vector2i.ZERO else m.world.put_thing(c + e, {"id": "heap_boards", "rot": 0})
	var mid := c + Vector2i(2, 2)
	ok(m.world.zone_of(mid) >= 0, "a closed ring of junk is safe")
	ok(not m.world.walkable(c, 0) and m.world.passable_over(c), "blocks the dead, not climbers")
	m.player.position = m.world.center_of(c + Vector2i(2, 1)); m.player.facing = Vector2i(0, -1)
	await wait(0.2)
	ok(m.player.hint.contains("넘기") and m.player.hint.contains("뜯어내기"), "hint: " + m.player.hint)
	m.player.stamina = 100.0; m.player.try_action(); await wait(0.6)
	ok(m.world.cell_of(m.player.position) == c + Vector2i(2, -1), "climbed over")
	m.player.facing = Vector2i(0, 1)
	var had: int = m.player.planks
	Input.parse_input_event(tap(KEY_X, true)); await wait(3.3); Input.parse_input_event(tap(KEY_X, false)); await wait(0.1)
	ok(m.world.tile_at(c + Vector2i(2, 0)) != "J" and m.player.planks > had, "tore it down (%d planks)" % (m.player.planks - had))
	ok(m.world.zone_of(mid) < 0, "the ring is open now")
	m.world.place_barricade(c + Vector2i(2, 0)); ok(m.world.is_my_zone(mid), "plugging the hole makes it mine")
	for i in 10: m.world.damage_barrier(c + Vector2i(1, 0), 40.0)
	ok(m.world.tile_at(c + Vector2i(1, 0)) != "J", "a brute breaks through")
	# 저장하고 되살려요
	await leave(m); await back(m)
	ok(m.world.tile_at(c + Vector2i(4, 4)) == "J" and m.world.thing_at(c + Vector2i(4, 4))["id"] == "heap_boards" and m.world.thing_at(c + Vector2i(1, 0)).is_empty(), "remembered")
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.3)
	ok(m.world.tile_at(c + Vector2i(4, 4)) == "J" and m.world.thing_at(c + Vector2i(4, 4))["id"] == "heap_boards", "still there after loading")
	m.world.take_thing(c + Vector2i(4, 4)); ok(m.world.tile_at(c + Vector2i(4, 4)) == ".", "the ground came back")
func tap(k: int, down: bool) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; return e
## 마을에 두고 떠난 좀비는 몇 번을 갔다 와도, 옆 구역으로 흘러나갔어도, 저장했다 불러와도 그대로예요
func villagers(m) -> void:
	var of := func(key) -> Array: return m.zombies.get_children().filter(func(z): return z.get_meta("nest", Vector2i(-1, -1)) == key)
	var k: Vector2i = await at_site(m, "village", Vector2i(60, 60)); var p = m.player; var here: Vector2 = p.position
	m.cycle.set_process(false); m.zombies.process_mode = Node.PROCESS_MODE_DISABLED; var n: int = of.call(k).size(); ok(n >= 5, "%d villagers" % n)
	var was := Difficulty.zombie_count; Difficulty.zombie_count = 10       # 전에는 적게 두면 올 때마다 절반이 사라졌어요
	for i in 3: await leave(m); ok(of.call(k).is_empty(), "gone from sight"); await back(m); ok(of.call(k).size() == n, "trip %d: %d of %d" % [i + 1, of.call(k).size(), n])
	# 하나는 옆 구역으로 흘러나가고, 하나는 벽 속 칸에 적혔고, 하나는 죽어요
	var all: Array = of.call(k); var out := Vector2i(-1, -1)
	for y in 64: if out.x < 0 and m.world.walkable(k * 64 + Vector2i(66, y), 0): out = k * 64 + Vector2i(66, y)
	ok(out.x >= 0 and m.world.sector_key(out) != k, "a spot next door"); all[0].position = m.world.center_of(out); all[1].queue_free(); m.zombies.remove_child(all[1])
	await leave(m); m._nests[k][0][0] = k.x * 64; await back(m); ok(of.call(k).size() == n - 1, "one strayed, one killed: %d of %d" % [of.call(k).size(), n])
	ok(of.call(k).all(func(z): return m.world.sector_key(m.world.cell_of(z.position)) == k), "all at home again")
	# 저장하고 불러온 뒤에
	all = of.call(k); all[0].dozing = true; ok(SaveGame.write(m) and SaveGame.read(m), "saved"); m.zombies.process_mode = Node.PROCESS_MODE_DISABLED; await wait(0.3)
	ok(of.call(k).size() == n - 1 and of.call(k).filter(func(z): return z.dozing).size() == 1, "loaded with their village: %d" % of.call(k).size())
	p.position = here; await leave(m); await back(m); ok(of.call(k).size() == n - 1, "and still there after leaving: %d" % of.call(k).size()); Difficulty.zombie_count = was
## 버려진 마을: 한쪽이 뚫려 있고, 메우면 거점이 돼요
func village(m) -> void:
	var k: Vector2i = await at_site(m, "village", Vector2i(60, 60))
	var s = m.world._sectors[k]
	var bed := Vector2i.ZERO
	for c in m.world.facilities: if s.has(c) and m.world.facilities[c]["type"] == "D": bed = c
	ok(bed != Vector2i.ZERO and m.world.free_bed().x < 0, "beds nobody may move into yet")
	var alive := 0
	for z in m.zombies.get_children(): if z.has_meta("nest") and z.get_meta("nest") == k: alive += 1
	ok(alive >= 5, "the villagers are still here (%d)" % alive)
	# 떠났다 와도 그대로 있어요
	for z in m.zombies.get_children(): if z.has_meta("nest") and z.get_meta("nest") == k and alive > 3: alive -= 1; m.zombies.remove_child(z); z.queue_free()
	await leave(m); await back(m)
	var now := 0
	for z in m.zombies.get_children(): if z.has_meta("nest") and z.get_meta("nest") == k: now += 1
	ok(now == alive, "the ones I killed stay dead (%d, %d)" % [now, alive])
	clear_out(m)
	# 뚫린 칸을 찾아서 바리케이드로 막아요
	var r: Rect2i = Traces.village_plan(m.world.plan, k)["rect"]; var lo := r.position; var hi := r.end - Vector2i.ONE
	var holes := 0
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			if (x == lo.x or y == lo.y or x == hi.x or y == hi.y) and m.world.walkable(c, 0): m.world.place_barricade(c); holes += 1
	ok(holes >= 2 and holes <= 4, "the wall is broken in one place (%d)" % holes)
	var inside := bed
	for d in WorldMap.DIRS: if m.world.zone_of(bed + d) >= 0: inside = bed + d
	ok(m.world.is_base(inside), "mended, it is a base")
	ok(m.world.free_bed().x >= 0, "and the beds are mine")
	m.player.position = m.world.center_of(inside); await wait(0.3); ok(m.player.in_safe_zone, "safe inside")
## 읽기, 벽보, 검문소, 피난길, 대피소
func sites(m) -> void:
	var k: Vector2i = await at_site(m, "fort_post", Vector2i(50, 60)); clear_out(m)
	var sign := Vector2i.ZERO
	for c in m.world._sectors[k].things: if m.world._sectors[k].things[c].has("text"): sign = c
	var here := sign
	for d in WorldMap.DIRS: if m.world.walkable(sign + d, 0) and not m.world.barred(sign, d): here = sign + d
	m.player.position = m.world.center_of(here); m.player.facing = sign - here; await wait(0.2)
	ok(m.player.near_note == sign and m.player.hint.contains("읽기"), "can read the sign: " + m.player.hint)
	m._unhandled_input(tap(KEY_E, true)); await wait(0.1)
	ok(m.page != "" and m.hud.page.visible, "reading"); m.player.position += Vector2(150, 0); await wait(0.1); ok(m.page == "", "walked away")
	var ammo := 0
	for l in m.world._sectors[k].loot.values(): for i in l["items"]: if i.begins_with("ammo"): ammo += l["items"][i]
	ok(ammo >= 15, "ammunition at the checkpoint (%d)" % ammo)
	k = await at_site(m, "jam", Vector2i(30, 40)); clear_out(m)
	var cars := 0; var full := 0; var car = null
	for v in m.vehicles.get_children():
		if m.world.sector_key(m.world.cell_of(v.position)) == k:
			cars += 1
			if not v.cargo.is_empty(): full += 1; car = v
	ok(cars >= 12 and full >= 6, "a line of dead cars (%d, %d with luggage)" % [cars, full])
	var p: Vector2 = car.position; var id: String = car.id
	car.add_cargo(car.cargo.keys()[0], -99); var left: Dictionary = car.cargo.duplicate()
	await leave(m); await back(m)
	for v in m.vehicles.get_children(): if v.id == id: ok(v.cargo == left, "what I took is gone")
	k = await at_site(m, "shelter", Vector2i(1, 1))
	ok(m.world._sectors[k].foes.size() >= 14, "the shelter is full (%d)" % m.world._sectors[k].foes.size())
## 사고 난 차, 시신, 핏자국
func aftermath(m) -> void:
	var w = m.world; var p = m.player; var pl = w.plan; Art.ready()
	for how in Aftermath.WRECKS:
		for id in Aftermath.WRECKS[how]:
			var all := true
			for i in 16: all = all and Art.has("w_%s_%s/%d" % [how, id, i])
			ok(all, "%s %s is drawn" % [how, id])
	for id in ["smear0", "smear1", "scorch0", "scorch1", "glass0", "glass1", "steps", "oil", "skid", "pool3", "t_gush", "t_hands", "t_slid"]: ok(Art.has(id), id)
	var hairs: Array[Color] = [Color.BLACK]
	for who in ["fallen", "fsoldier", "fburnt"]:
		for salt in [1, 12]:
			for pose in Aftermath.POSES: ok(not Art.layers(Aftermath.look_of(who, salt, hairs)[0], pose, 3).is_empty(), "%s %s" % [who, pose])
	var fates := {}; var dead := {}; var town := 0; var cars := 0; var blocked := 0; var same := true; var where: Vector2i
	for i in range(0, pl.kind.size(), 11):
		var key := Vector2i(i % Region.SW, i / Region.SW)
		if not pl.kind[i] in [Region.RES, Region.COM, Region.DOWN] or town > 60: continue
		town += 1; var s := Sector.generate(pl, key)
		if town % 12 == 0: var t := Sector.generate(pl, key); same = same and str(t.vehicles) == str(s.vehicles) and str(t.things) == str(s.things)
		for v in s.vehicles:
			var f: String = v.get("fate", "")
			if f == "": continue
			cars += 1; fates[f] = fates.get(f, 0) + 1
			if v["hp"] > 0.0 or not Aftermath.WRECKS[f].has(v["kind"]): blocked += 1
		for c in s.things:
			var d := Aftermath.dead_in(s.things[c])
			if not d.is_empty(): dead[d["who"]] = dead.get(d["who"], 0) + 1; where = c if d["who"] == "fallen" and d["pose"] == "back" and s.roof_of(c) == 0 else where
	print(town, " ", fates, dead); ok(fates.size() == 6 and cars > town * 3, "all sorts of wrecks: %.1f a block" % [float(cars) / town]); ok(blocked == 0, "every wreck has a picture and no life"); ok(same, "the same city every time")
	ok(dead.get("fallen", 0) > town * 4 and dead.get("fsoldier", 0) > 0 and dead.get("walker", 0) > 0 and dead.get("fburnt", 0) > 0, "the dead are everywhere")
	# 다가가면 뒤질 수 있는 시체가 돼요
	p.position = w.center_of(where + Vector2i(3, 0)); await wait(1.6); p.set_process(false); m.corpses.list.clear(); ok(w.thing_at(where).get("id", "") == "dead", "lying there"); p.position = w.center_of(where); await wait(0.5)
	ok(w.thing_at(where).get("id", "") != "dead" and m.corpses.list.size() >= 1 and not m.corpses.near.is_empty(), "now I can touch it"); var c: Dictionary = m.corpses.near; ok(c["pose"] == "back" and c["kind"] == "fallen" and c["pos"] == w.center_of(where), "same body, same place")
	p.in_safe_zone = true; ok(SaveGame.write(m), "save"); m.corpses.list.clear(); ok(SaveGame.read(m), "load"); await wait(0.3); var back: Array = m.corpses.list.filter(func(x): return x["pos"] == w.center_of(where)); ok(back.size() == 1 and back[0]["pose"] == "back" and back[0]["salt"] == c["salt"], "remembered")
	# 부서진 차는 길을 막고, 못 부수고, 뼈대만 남은 것은 못 고쳐요
	p.set_process(false); p.position = w.center_of(w.start_cell); await wait(1.6); var y := yard(m, 9, 5); var v = m._make_vehicle({"id": "t1", "kind": "car", "x": w.center_of(y + Vector2i(4, 2)).x, "y": w.center_of(y + Vector2i(4, 2)).y, "dir": 0.0, "fuel": 1.0, "hp": 0.0, "fate": "burnt"}); await wait(0.1)
	ok(v.gone() and not v.can_repair() and w.parked.has(y + Vector2i(4, 2)) and not w.can_bash(y + Vector2i(4, 2)), "a burnt car is a wall"); w.damage_barrier(y + Vector2i(4, 2), 100.0); ok(w.parked.has(y + Vector2i(4, 2)), "and stays one")
	v.fate = "crash"; ok(v.can_repair(), "a crashed one can be fixed"); v.repair(); ok(v.fate == "" and not v.broken(), "good as new"); var r: Dictionary = v.to_record(); ok(r["fate"] == "", "record"); v.queue_free()
	Era.id = "first"; var n := 0
	for i in range(0, pl.kind.size(), 23):
		if pl.kind[i] == Region.COM and n < 9999: for q in Sector.generate(pl, Vector2i(i % Region.SW, i / Region.SW)).vehicles: n += int(q.get("fate", "") != "")
	Era.id = "now"; print("first day wrecks ", n)
## 불탄 마을 둘: 하나는 반쯤, 하나는 싹. 성한 차도 요새도 없고, 폐허마다 들어갈 수 있고, 아직 타는 데는 뜨거워요
func ashes(m) -> void:
	var w = m.world; var p = m.player; Art.ready()
	for sd in [777, 5, 91]:
		var q := Region.new(sd); var hows := []
		for a in q.ashes: hows.append(a["how"])
		ok(hows == [1, 2], "seed %d burnt two villages %s" % [sd, hows]); ok(Region.new(sd).ashes == q.ashes, "the same two")
		for a in q.ashes:
			var t: Dictionary = q.towns.filter(func(x): return x["x"] == a["x"] and x["y"] == a["y"])[0]; ok(t["rank"] == 0 and not t["start"], "a small one")
		for k in q.sites: if q.ash_at(k) > 0: ok(false, "somebody lives in the ashes %s" % k)
	var pl: Region = w.plan
	for a in pl.ashes:
		var houses := 0; var half := 0; var cars := 0; var alive := 0; var n := {}; var shut := 0; var cold := 0; var bad := 0; var hot := Vector2i(-1, -1); var done := 0
		for dy in range(-a["r"], a["r"] + 1):
			for dx in range(-a["r"], a["r"] + 1):
				var key := Vector2i(a["x"] + dx, a["y"] + dy)
				if pl.ash_at(key) != a["how"] or done >= 9: continue
				done += 1; var s := Sector.generate(pl, key); var t := Sector.generate(pl, key); ok(t.things == s.things and t.tiles == s.tiles and str(t.vehicles) == str(s.vehicles), "same twice %s" % key)
				houses += s.buildings.size(); for b in s.buildings: half += int(b.has("ash"))
				for v in s.vehicles: cars += 1; alive += int(v["hp"] > 0.0 or not Aftermath.WRECKS[v["fate"]].has(v["kind"]))
				for c in s.things:
					var th: Dictionary = s.things[c]; n[th["id"]] = n.get(th["id"], 0) + 1; var info: Dictionary = Traces.THINGS[th["id"]]
					if info.get("solid", false) != (s.tile_at(c) == "J") or th["id"] != "part" and info.get("solid", false) and not Art.has(Traces.art_of(th)): bad += 1; print(th)
					if th["id"] == "blaze" and hot.x < 0 and s.is_open(c + Vector2i(1, 0)): hot = c
				# 길에서 걸어 들어가 봐요
				var seen := {}; var todo: Array[Vector2i] = []
				for i in 64 * 64:
					var c := Vector2i(s.ox + i % 64, s.oy + i / 64)
					if s.is_open(c) and s.paving[i] != Sector.ASH and (i % 64 in [0, 63] or i / 64 in [0, 63]): todo.append(c); seen[c] = true
				while not todo.is_empty():
					var c: Vector2i = todo.pop_back()
					for d in WorldMap.DIRS: if s.has(c + d) and not seen.has(c + d) and s.is_open(c + d): seen[c + d] = true; todo.append(c + d)
				for i in 64 * 64: if s.paving[i] == Sector.ASH and s.is_open(Vector2i(s.ox + i % 64, s.oy + i / 64)): cold += 1; shut += int(not seen.has(Vector2i(s.ox + i % 64, s.oy + i / 64)))
		print(a, " houses ", houses, " half ", half, " cars ", cars, " ", n, " floor ", cold, " shut ", shut)
		ok(houses == 0 if a["how"] == 2 else (half == houses and houses > 10), "how the houses stand"); ok(cars > done * 3 and alive == 0, "every car burnt (%d)" % cars); ok(bad == 0, "things follow the rules")
		for id in ["crack", "crater", "fissure", "scorch", "cinder"]: ok(n.has(id), "there is a " + id)
		ok(cold > 60 and shut <= cold / 25, "ruins can be walked into (%d of %d shut)" % [shut, cold]); ok(hot.x >= 0, "still burning")
		# 불 옆은 뜨거워요
		p.level = 0; p.lift = 0.0; p.position = w.center_of(hot + Vector2i(1, 0)); await wait(2.0); clear_out(m)
		ok(w.ash_near(hot) > 0.6 and m.fire.hot.size() > 0, "ash in the air, embers near"); p.position = w.center_of(hot); p.health = 100.0; await wait(1.2); ok(p.health < 100.0, "the fire bites (%.0f)" % p.health); p.health = 100.0
	p.position = w.center_of(w.start_cell); await wait(1.0); ok(w.ash_near(w.start_cell) == 0.0, "clean air at home")
