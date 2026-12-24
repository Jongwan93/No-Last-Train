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
func plan(m) -> void:
	for sd in [777, 5]:
		var t0 := Time.get_ticks_msec()
		var p := Region.new(sd); var n := {}
		for k in p.sites: n[p.sites[k]] = n.get(p.sites[k], 0) + 1
		print(sd, " ", n, " ", Time.get_ticks_msec() - t0, "ms")
		for id in Traces.SITES: ok(n.get(id, 0) >= (1 if id == "haven" else 5), "seed %d has %s (%d)" % [sd, id, n.get(id, 0)])
		ok(Region.new(sd).sites == p.sites, "same seed, same sites")
		var close := 0
		for k in p.sites:
			if Traces._cheb(k, p.start_key) < 14: close += 1
		ok(close >= 4, "some are near the start (%d)" % close)
	var p: Region = m.world.plan
	var roofs := 0; var kinds := {}; var foes := 0; var bad := 0; var looked := 0; var stuck := 0; var took := 0
	var keys: Array = p.sites.keys().slice(0, 40)
	for i in range(0, p.kind.size()):
		if keys.size() >= 130: break
		if p.kind[i] != Region.WILD and i % 11 == 0: keys.append(Vector2i(i % Region.SW, i / Region.SW))
	for key in keys:
		var t0 := Time.get_ticks_usec()
		var s := Sector.generate(p, key); took += Time.get_ticks_usec() - t0
		looked += 1; foes += s.foes.size()
		for c in s.things:
			var t: Dictionary = s.things[c]; var info: Dictionary = Traces.THINGS[t["id"]]
			kinds[t["id"]] = kinds.get(t["id"], 0) + 1
			if info.get("solid", false) != (s.tile_at(c) == "J"): bad += 1
			if t["id"] == "word" and not Art.has("t_" + t["word"]): bad += 1
			if info.get("name", "") != "" and info.get("solid", false) and not Art.has(Traces.art_of(t)): bad += 1; print(t)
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
		if not id in ["cage", "offer", "bucket", "gate", "gateopen", "igateopen", "igatepost", "patch", "laundry"]: ok(kinds.has(id) or id == "paint", "there is a " + id)
## 막은 골목: 동네 안에 있고, 담은 거의 다 집이고, 가구는 집과 집 사이와 골목 양 끝에만 있어요. 들판에는 없어요
func blocks(m) -> void:
	for sd in [777, 5]:
		var p := Region.new(sd); var n := 0; var wild := 0; var bad := 0; var loose := 0; var house := 0; var plug := 0; var widest := 0; var alone := 0; var small := 0; var took := 0
		var seen := {}
		for k in p.sites:
			var id: String = p.sites[k]; var kind := "fort" if id.begins_with("fort_") else id
			if not kind in ["fort", "village", "lair"]: continue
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
	Input.parse_input_event(key(KEY_X, true)); await wait(3.3); Input.parse_input_event(key(KEY_X, false)); await wait(0.1)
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
func key(k: int, down: bool) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; return e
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
	for d in WorldMap.DIRS: if m.world.walkable(sign + d, 0): here = sign + d
	m.player.position = m.world.center_of(here); m.player.facing = sign - here; await wait(0.2)
	ok(m.player.near_note == sign and m.player.hint.contains("읽기"), "can read the sign: " + m.player.hint)
	m._unhandled_input(key(KEY_E, true)); await wait(0.1)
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
