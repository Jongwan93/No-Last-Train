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
func plan(m) -> void:
	for sd in [777, 5, 91, 12, 99]:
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
	ok(came > 10 and m.zombies.get_child_count() == was + came, "%d came" % came); var drained := 0; for k in m._zpop: if not m._zactive.has(k): drained += m._sector_target(k) - int(m._zpop[k][0])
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
