extends SceneTree
## 거점과 저장에 관한 시험
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c: fails += 1
func wait(t: float) -> void:
	await create_timer(t).timeout
func _initialize() -> void:
	run()
func boot() -> Node:
	var m: Node = load("res://scripts/main.gd").new()
	m.skip_intro = true
	m.map_seed = 777
	root.add_child(m)
	return m
func run() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	var m := boot()
	await wait(0.4)
	await call(part, m)
	print("DONE ", part, " FAILS ", fails)
	quit(fails)
## 맨땅인 w × h 네모 (한 구역 안에서)
func yard(m, w: int, h: int) -> Vector2i:
	var o: Vector2i = m.world.start_cell
	for r in range(4, 60):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var c := o + Vector2i(dx, dy)
				if m.world.sector_key(c) != m.world.sector_key(c + Vector2i(w - 1, h - 1)): continue
				var good := true
				for y in h:
					for x in w:
						if not m.world.is_open(c + Vector2i(x, y)): good = false; break
					if not good: break
				if good: return c
	return Vector2i(-1, -1)
const FAR := Vector2(64 * 48 * 8, 0)
func leave(m) -> void:
	m.player.position += FAR; await wait(0.8)
func back(m) -> void:
	m.player.position -= FAR; await wait(1.5)
## 저장한 뒤 바뀐 가게 상태가 멀리 갔다 와도 남는지
func stale(m) -> void:
	var c := yard(m, 3, 3)
	m.world.place_facility(c, "S")
	m.world.facilities[c]["stock"]["food"] = 5
	ok(SaveGame.write(m), "save")
	m.world.facilities[c]["stock"]["food"] = 1
	m.world.facilities[c]["till"] = 50
	await leave(m); ok(not m.world.facilities.has(c), "unloaded")
	await back(m)
	ok(m.world.facilities[c]["stock"]["food"] == 1 and m.world.facilities[c]["till"] == 50, "changes after save survive: %s" % m.world.facilities[c])
## 갔다 온 뒤에 바꾼 것이 저장에 제대로 들어가는지
func resave(m) -> void:
	var c := yard(m, 3, 3)
	m.world.place_facility(c, "S")
	m.world.facilities[c]["till"] = 10
	await leave(m); await back(m)
	m.world.facilities[c]["till"] = 99
	m.world.place_facility(c + Vector2i(2, 2), "P")
	ok(SaveGame.write(m), "save")
	m.queue_free(); await wait(0.3)
	m = boot(); await wait(0.6)
	ok(m.world.facilities.get(c, {}).get("till", -1) == 99, "till after reload: %s" % m.world.facilities.get(c, {}))
	ok(m.world.facilities.has(c + Vector2i(2, 2)), "new garden after reload")
## 떠나 있던 시간 정산
func away(m) -> void:
	var DAY := DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	var w = m.world; var p = m.player; var b = m.base
	var c := yard(m, 8, 5)
	w.place_facility(c, "W"); w.place_facility(c + Vector2i(2, 0), "G"); w.place_facility(c + Vector2i(4, 0), "P")
	w.facilities[c + Vector2i(2, 0)]["on"] = true
	p.stash_scrap = 30; p.stash_parts = 0
	var texts: Array = []
	b.settled.connect(func(t: String) -> void: texts.append(t))
	var walk: Vector2 = p.position
	await leave(m)
	m.cycle.clock += 200.0   # 200초 → 부품 10개 (약탈 확률은 아주 낮아요)
	b.rng.seed = 5
	await back(m)
	print(texts)
	ok(texts.size() == 1, "one report")
	ok(p.stash_scrap + p.stash_parts == 30 and p.stash_parts >= 10 and p.stash_parts <= 11, "crafted while away: %d" % p.stash_parts)
	await leave(m); await back(m)
	ok(texts.size() == 1, "short trip is silent")
	ok(w.pending_left.is_empty(), "nothing pending")
	# 저장하고 불러와도 두 번 정산하지 않아요
	var parts: int = p.stash_parts
	ok(SaveGame.write(m), "save"); m.queue_free(); await wait(0.3)
	m = boot(); await wait(1.2)
	ok(absi(m.player.stash_parts - parts) <= 1, "no double settle on load: %d vs %d" % [m.player.stash_parts, parts])
	# 규칙만 따로: 날짜, 계절, 주민, 가게, 약탈, 습격
	w = m.world; p = m.player; b = m.base
	for f in w.facilities.keys(): w.remove_facility(f)
	var keys: Array[Vector2i] = [w.sector_key(c)]
	w.place_facility(c, "P"); w.place_facility(c + Vector2i(2, 0), "D")
	w.set_resident(c + Vector2i(2, 0), "민준")
	p.stash_scrap = 0; p.stash_parts = 0
	b.settle(keys, 0.0, DAY * 0.9)
	ok(w.facilities[c]["ready"] == 0, "no dawn, no harvest")
	b.settle(keys, DAY * 0.9, DAY * 1.1)
	ok(w.facilities[c]["ready"] == 0 and not w.facilities[c + Vector2i(2, 0)]["hungry"], "dawn: grew one, resident ate it")
	b.settle(keys, DAY * 9.0 + 10.0, DAY * 11.0)
	ok(w.facilities[c + Vector2i(2, 0)]["hungry"], "winter: resident starves")
	b.settle(keys, DAY * 12.0 + 10.0, DAY * 16.5)
	ok(w.facilities[c]["ready"] == 1 and not w.facilities[c + Vector2i(2, 0)]["hungry"], "summer: leftover %d" % w.facilities[c]["ready"])
	# 약탈: 재산이 많으면 언젠가 당하고, 잃는 양이 맞아요
	w.place_facility(c + Vector2i(4, 0), "W")
	p.stash_scrap = 1000; p.stash_parts = 0
	var note: String = b.settle(keys, 0.0, DAY * 6)
	print(note); ok(p.stash_scrap < 1000 and p.stash_scrap >= 0 and note.contains("약탈"), "robbed: %d left" % p.stash_scrap)
	# 경비가 있으면 덜 당해요
	var lost := [0, 0]
	for guard in [0, 1]:
		w.facilities[c + Vector2i(2, 0)]["role"] = guard
		b.rng.seed = 1
		for i in 200:
			w.facilities[c + Vector2i(2, 0)]["hungry"] = false
			p.stash_scrap = 100; m.shop.grudge = 0.0
			b.settle(keys, 0.0, 3000.0)
			lost[guard] += 100 - p.stash_scrap
	ok(lost[1] < lost[0] * 0.7, "guard helps: %s" % [lost])
	# 바리케이드
	for i in 6: w.place_barricade(c + Vector2i(i, 3))
	p.stash_scrap = 0
	note = b.settle(keys, 0.0, DAY * 20); print(note)
	ok(w.barricade_hp.size() < 6 and note.contains("바리케이드"), "walls worn: %d left" % w.barricade_hp.size())
## 떠나 있는 동안의 가게
func awayshop(m) -> void:
	var w = m.world; var p = m.player; var b = m.base
	var c := yard(m, 9, 9)
	var o := c + Vector2i(1, 1)
	for i in 5:
		for e in [o + Vector2i(i, 0), o + Vector2i(i, 4), o + Vector2i(0, i), o + Vector2i(4, i)]:
			if e != o + Vector2i(2, 4): w.place_barricade(e)
	var s := o + Vector2i(2, 4); var bed := o + Vector2i(1, 1)
	w.place_facility(s, "S"); w.place_facility(bed, "D")
	ok(w.shop_spot(s).x >= 0, "shop is open")
	var keys: Array[Vector2i] = [w.sector_key(c)]
	w.facilities[s]["stock"]["food"] = 4; p.stash_parts = 10
	b.settle(keys, 0.0, 1500.0)
	ok(w.facilities[s]["till"] == 0 and m.shop.stock_count(w.facilities[s]) == 4, "nobody minds the shop: closed")
	w.set_resident(bed, "서연"); w.facilities[bed]["role"] = 2
	b.rng.seed = 3
	var note: String = b.settle(keys, 0.0, 3500.0); print(note)
	ok(p.stash_parts == 0 and m.shop.stock_count(w.facilities[s]) == 0, "keeper sold everything")
	ok(note.contains("가게 수입 336원"), "income is 4 food + 10 parts")
	var day := DayCycle.DAY_LEN
	w.facilities[s]["stock"]["food"] = 4; w.facilities[s]["till"] = 0
	b.settle(keys, day + 1.0, day + 3000.0)
	ok(m.shop.stock_count(w.facilities[s]) == 4, "closed at night")
## 안개와 손전등
func mood(m) -> void:
	var heavy := 0
	for d in range(1, 101):
		var f := DayCycle.fog_of(d)
		if f < 0.0 or f > 1.0: ok(false, "fog range")
		if f > 0.5: heavy += 1
		if f != DayCycle.fog_of(d): ok(false, "fog changes")
	ok(heavy > 15 and heavy < 60, "foggy days %d / 100" % heavy)
	var p = m.player; var w = m.world
	for z in m.zombies.get_children(): z.queue_free()
	p.set_process(false); m.cycle.set_process(false)
	var c := yard(m, 8, 1); p.position = w.center_of(c)
	var z = m.make_zombie_at(w.center_of(c + Vector2i(5, 0))); z.set_process(false)   # 240 떨어진 곳
	w.darkness = 0.0; w.fog = 0.0; ok(z._can_see(240.0), "clear day: seen")
	w.fog = 1.0; ok(not z._can_see(240.0), "fog hides me")
	w.fog = 0.0; w.darkness = 1.0; p.light_on = true; ok(z._can_see(240.0), "torch gives me away")
	p.light_on = false; ok(not z._can_see(240.0), "dark without torch")
	var d: Dictionary = p.to_save(); p.light_on = true; p.from_save(d); ok(not p.light_on, "torch saved")
## 지붕 끝 칸과 방향: 걸 수 있는 자리 하나
func zip_place(m, lv: int, to: int) -> Array:
	var w = m.world
	for id in w.buildings:
		var b = w.buildings[id]
		for y in range(b["y"], b["y"] + b["h"]):
			for x in range(b["x"], b["x"] + b["w"]):
				var c := Vector2i(x, y)
				if w.roof_of(c) != lv: continue
				for d in WorldMap.DIRS:
					var s: Dictionary = w.zipline_spot(c, d, lv)
					if not s.is_empty() and s["level"] == to and absi(s["to"].x - x) + absi(s["to"].y - y) > 3: return [c, d, s]
	return []
func zip(m) -> void:
	var p = m.player; var w = m.world
	for z in m.zombies.get_children(): z.queue_free()
	for lv in [[1, 1], [2, 1]]:
		var f := zip_place(m, lv[0], lv[1])
		if f.is_empty(): ok(false, "no place %s" % [lv]); continue
		var c: Vector2i = f[0]; var to: Vector2i = f[2]["to"]
		p.set_process(false); p.position = w.center_of(c); p.level = lv[0]; p.lift = w.lift_of(lv[0]); p.facing = f[1]
		p.skills.erase("zipline"); p.parts = 3; p.scrap = 2; p.try_build(); ok(w.ziplines.is_empty(), "needs the skill")
		p.skills["zipline"] = true; print(p._find_action())
		p.try_build(); ok(w.ziplines.size() == 1 and p.parts == 0 and p.scrap == 0, "built and paid")
		p.parts = 3; p.scrap = 2; p.try_build(); ok(w.ziplines.size() == 1 and p.parts == 3, "not twice")
		p.stamina = 100.0; print(p._find_action()["hint"]); p.try_action(); ok(p.is_busy(), "riding")
		for i in 300: if p.is_busy(): p._advance_action(0.02)
		ok(w.cell_of(p.position) == to and p.level == lv[1] and absf(p.lift - w.lift_of(lv[1])) < 0.01, "arrived")
		p.facing = -f[1]; p.stamina = 100.0; print(p._find_action()["hint"]); p.try_action()
		for i in 300: if p.is_busy(): p._advance_action(0.02)
		ok(w.cell_of(p.position) == c and p.level == lv[0], "rode back")
		if lv[0] == 2:
			ok(SaveGame.write(m), "save"); w.ziplines.clear(); ok(SaveGame.read(m), "load")
			ok(w.ziplines.size() == 1 and w.ziplines[0]["a"] == c and w.ziplines[0]["b"] == to, "zipline saved")
			p.facing = f[1]
		else: p.facing = f[1]
		p.parts = 0; p.dismantle(); ok(w.ziplines.is_empty() and p.parts == 3, "taken down")
