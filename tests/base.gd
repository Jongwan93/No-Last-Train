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
	Grip.odds = 0.0          # 시험이 운을 타지 않게. 붙잡기는 scuffle.gd가 켜고 봐요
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
	# 동네에 빈터가 없으면 가까운 들판으로 가요
	var plan: Region = m.world.plan; var k: Vector2i = m.world.sector_key(o)
	for r in range(2, 30):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := k + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != r or not plan.has(q) or not Lab._free(plan, q) or plan.tree_density(q.x * 64 + 32, q.y * 64 + 32) > 8: continue
				m.world.focus(m.world.center_of(q * 64 + Vector2i(32, 32)))
				for y in range(12, 52 - h):
					for x in range(12, 52 - w):
						var c := q * 64 + Vector2i(x, y); var good := true
						for i in w * h:
							if not m.world.is_open(c + Vector2i(i % w, i / w)): good = false; break
						if good: return c
	return Vector2i(-1, -1)
const FAR := Vector2(64 * 48 * 8, 0)
func leave(m) -> void:
	var old: Vector2i = m.world.sector_key(m.world.cell_of(m.player.position))
	m.player.position += FAR; await wait(0.8)
	for i in 80:   # 느린 컴퓨터에서도 정말 치워질 때까지 기다려요
		if not m.world.is_loaded(old) and m.world._far.is_empty(): break
		await wait(0.1)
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
	w.facilities[c + Vector2i(2, 0)].merge({"on": true, "gas": 5.0}, true)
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
	Farm.sow(w.facilities[c], "radish"); w.facilities[c].merge({"at": 1.0, "grow": 0.95, "wet": 1.0}, true)
	b.settle(keys, 0.0, DAY * 0.9)
	ok(w.facilities[c]["ready"] == 0, "no dawn, no harvest")
	b.settle(keys, DAY * 0.9, DAY * 1.1)
	ok(w.facilities[c]["ready"] > 0 and not w.facilities[c + Vector2i(2, 0)]["hungry"], "dawn: it ripened, resident ate one")
	Farm.clear(w.facilities[c])
	b.settle(keys, DAY * 17.0 + 10.0, DAY * 19.0)   # 11월 중순부터 겨울
	ok(w.facilities[c + Vector2i(2, 0)]["hungry"], "winter: resident starves")
	b.settle(keys, DAY * 210.0 + 10.0, DAY * 214.5)
	ok(w.facilities[c]["crop"] == "radish" and w.facilities[c]["ready"] > 0, "summer: the resident sows and tends %s" % w.facilities[c])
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
	z._stats = z._stats.duplicate(); z._stats["sight"] = 1.0      # 놈마다 눈이 달라서 보통 눈으로 맞춰요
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
		p.set_process(false); p.roof_index = 1; p.position = w.center_of(c); p.level = lv[0]; p.lift = w.lift_of(lv[0]); p.facing = f[1]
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
## 용병 의뢰
func bounty(m) -> void:
	var b = m.bounty; var w = m.world; var t = m.trader; var p = m.player
	for z in m.zombies.get_children(): z.queue_free()
	p.set_process(false)
	var kinds := {}
	for i in 40:
		b.offers.clear(); var o: Dictionary = b.offer_of(t)
		if o.is_empty(): ok(false, "empty offer"); break
		var d := Vector2(o["x"], o["y"]).distance_to(Vector2(w.sector_key(t.cell)))
		if d < 3.0 or d > 14.0 or o["reward"] <= 0: ok(false, "bad offer %s" % o)
		if not kinds.has(o["kind"]): print(o)
		kinds[o["kind"]] = o
	ok(kinds.size() == 3, "all kinds offered")
	b.offers[t.cell] = kinds["clear"].duplicate(); print(b.menu_lines(t)); print(b.talk(t))
	ok(b.active["due"] == m.cycle.day + 3 and b.talk(t).contains("아직"), "taken")
	ok(b.menu_lines(t).contains("포기"), "menu shows it"); print(b.note())
	var at: Vector2 = w.center_of(b.target() * 64 + Vector2i(32, 32))
	b.on_kill(at + Vector2(64 * 48 * 3, 0)); ok(b.active["have"] == 0, "elsewhere does not count")
	var z = m.make_zombie_at(p.position + Vector2(100, 0)); z.position = at; z.hurt(9999.0, at); await wait(0.1)
	ok(b.active["have"] == 1, "a real kill counts")
	ok(SaveGame.write(m), "save"); b.active = {}; b.offers.clear(); ok(SaveGame.read(m), "load")
	t = m.traders[Vector2i(b.active["tx"], b.active["ty"])]
	ok(b.active["have"] == 1 and b.active["need"] is int and b.offers[t.cell].has("taken"), "progress saved")
	for i in 40: b.on_kill(at)
	ok(b.done() and b.active["have"] == b.active["need"], "done"); print(b.note())
	var cash: int = p.money; var rep: float = t.reputation; var pay: int = b.active["reward"]
	print(b.talk(t)); ok(p.money == cash + pay and t.reputation == rep + 12.0 and b.active.is_empty(), "paid")
	ok(b.talk(t).contains("오늘은"), "one a day")
	b.offers[t.cell] = kinds["fetch"].duplicate(); b.talk(t)
	at = w.center_of(b.target() * 64 + Vector2i(32, 32))
	b.on_search(at + Vector2(64 * 48, 0)); ok(b.active["tries"] == 0, "must be the right place")
	for i in 6: b.on_search(at)
	ok(b.done(), "found within six searches")
	b.active["have"] = 0; rep = t.reputation
	m.cycle.day = b.active["due"]; b.on_new_day(m.traders); ok(not b.active.is_empty(), "last day still fine")
	m.cycle.day += 1; b.on_new_day(m.traders); ok(b.active.is_empty() and t.reputation == rep - 6.0, "late fails")
## 무기를 팔면 약탈자가 무장해요
func arms(m) -> void:
	var w = m.world; var p = m.player; var s = m.shop
	for z in m.zombies.get_children(): z.queue_free()
	var c := yard(m, 9, 9); p.set_process(false); w.place_facility(c, "S"); var f: Dictionary = w.facilities[c]
	p.weapons = {"club": 60, "hatchet": 33, "pistol": 0}; p.equipped = "club"; p.mags = {"pistol": 4}; p.ammo = {"9mm": 8}
	print(s.handle_key(7, c)); print(s.handle_key(7, c)); print(s.handle_key(7, c)); print(s.handle_key(8, c))
	ok(f["stock"] == {"w:hatchet": 1, "w:pistol": 1, "ammo:9mm": 2} or f["stock"] == {"w:hatchet": 1, "w:pistol": 1, "ammo:9mm": 1}, "on display %s" % f["stock"])
	ok(p.weapons.keys() == ["club"] and p.ammo["9mm"] == 6, "left my hands")
	print(s.menu_text(c))
	ok(SaveGame.write(m), "save"); ok(SaveGame.read(m), "load"); await wait(0.3); f = w.facilities[c]
	ok(f["wear"].get("w:hatchet") == 33, "wear saved")
	s.handle_key(6, c); ok(p.weapons == {"club": 60, "hatchet": 33, "pistol": 0} and p.ammo["9mm"] == 12, "taken back %s %s" % [p.weapons, p.ammo])
	p.equipped = "club"   # 되찾은 손도끼가 더 세서 자동으로 들었어요
	s.handle_key(7, c); s.handle_key(7, c); s.handle_key(8, c); p.add_item("bandage", 2); s.handle_key(3, c); s.handle_key(3, c)
	var pop: float = m.trader.population
	while s.stock_count(f) > 0: s._sell(f)
	ok(f["till"] == 60 + 180 + 42 + 36 and s.arms == 17.0, "sold: till %s arms %s" % [f["till"], s.arms])
	await wait(0.1); ok(m.trader.population >= pop + 1.0 and s.healed == 0, "bandages grow settlements")
	ok(s.to_save()["arms"] == 17.0, "arms saved")
	s.arms = 0.0; m.spawn_raiders(6); ok(m.raiders.get_children().all(func(r): return r.weapon == ""), "unarmed at 0")
	for r in m.raiders.get_children(): r.free()
	s.arms = 100.0; m.spawn_raiders(6); m.spawn_raiders(6); m.spawn_raiders(6)
	var guns: Array = m.raiders.get_children().filter(func(r): return r.weapon == "gun")
	ok(guns.size() > 3 and m.raiders.get_children().all(func(r): return r.weapon != ""), "armed at 100: %d guns" % guns.size())
	for r in m.raiders.get_children(): r.free()
	var r = Raider.new(); r.world = w; r.player = p; r.weapon = "gun"; r.position = w.center_of(c + Vector2i(1, 1)); m.raiders.add_child(r)
	p.position = w.center_of(c + Vector2i(5, 1)); p.level = 0; p.health = 100.0
	for i in 90:
		if p.health < 100.0: break
		await wait(0.1)
	ok(p.health < 100.0 and r.position.distance_to(p.position) > 100.0, "shoots from afar: hp %s" % p.health)
	p.weapons.erase("pistol"); p.ammo = {}; r.hurt(999.0); ok(p.weapons.has("pistol") and p.ammo["9mm"] >= 3, "drops the gun")
## 태양광판, 작업대 생산품, 포탑
func factory(m) -> void:
	var w = m.world; var p = m.player; var b = m.base
	for z in m.zombies.get_children(): z.queue_free()
	p.set_process(false); m.cycle.set_process(false)
	var c := yard(m, 9, 9); var bench := c + Vector2i(2, 2); var sun := c + Vector2i(4, 2); var gun := c + Vector2i(3, 4)
	for e in [[bench, "W"], [sun, "L"], [gun, "A"]]: ok(w.place_facility(e[0], e[1]), "placed " + e[1])
	p.position = w.center_of(bench + Vector2i(0, -1)); p.near_cell = bench; p.near_kind = "W"
	p.stash_scrap = 3; p.stash_parts = 0; b._process(21.0)
	ok(p.stash_parts == 1 and p.stash_scrap == 2, "sun powers the bench")
	print(p.next_make()); b._process(31.0); ok(p.stash_parts == 1 and p.stash_traps == 0, "one part is not enough for a trap")
	print(p.next_make()); b._process(26.0); ok(p.stash_parts == 0 and p.stash_ammo == 4, "ammo made")
	m.cycle.is_night = true; p.stash_parts = 5; b._process(26.0); ok(p.stash_ammo == 4 and not w.facilities[gun]["powered"], "no sun at night")
	m.cycle.is_night = false; p.stash_parts = 0
	var z = m.make_zombie_at(w.center_of(gun + Vector2i(0, 3))); z.set_process(false); z.health = 100.0
	b._process(1.0); ok(z.health == 60.0 and p.stash_ammo == 3, "turret fires")
	b._process(0.1); ok(z.health == 60.0, "waits between shots")
	b._process(1.0); b._process(1.0); await process_frame; ok(not is_instance_valid(z) and p.stash_ammo == 1, "kill")
	b._process(1.0); ok(p.stash_ammo == 1, "no target, no waste")
	p.ammo = {"9mm": 9}; print(p.load_turret()); ok(p.stash_ammo == 10 and p.ammo["9mm"] == 0, "loaded")
	ok(SaveGame.write(m), "save"); p.stash_ammo = 0; ok(SaveGame.read(m), "load"); await wait(0.3)
	ok(p.stash_ammo == 10 and w.facilities[bench]["make"] == "ammo" and w.facilities[gun]["type"] == "A" and w.facilities[sun]["type"] == "L", "all saved")
	var keys: Array[Vector2i] = [w.sector_key(bench)]
	p.stash_parts = 400; w.facilities[bench]["progress"] = 0.0; w.barricade_hp.clear()
	var len: float = DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	print(b.settle(keys, 0.0, len)); ok(p.stash_ammo == 10 + 4 * int(DayCycle.DAY_LEN / 25.0), "away: works by day only: %d" % p.stash_ammo)
	p.near_cell = bench; print(p.take_stash_ammo()); ok(p.stash_ammo == 0 and p.ammo["9mm"] > 100, "ammo out")
## Esc 창
func pausemenu(m) -> void:
	var q = m.pause; m.skills_open = true
	ok(m.close_menus() and not m.skills_open, "esc closes menus first"); ok(not m.close_menus(), "nothing left")
	var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.keycode = KEY_ESCAPE; e.pressed = true
	Input.parse_input_event(e); await process_frame; await process_frame
	ok(q.is_open and paused, "esc pauses"); print(q.text())
	var clock: float = m.cycle.clock; await wait(0.3); ok(m.cycle.clock == clock, "time stands still")
	var v := Difficulty.volume; q.press(KEY_1); ok(Difficulty.volume == v - 10, "volume")
	Difficulty.volume = 0; Difficulty.load_settings(); ok(Difficulty.volume == v - 10, "volume saved"); q.press(KEY_2)
	v = Difficulty.bgm; q.press(KEY_MINUS); Difficulty.bgm = 0; Difficulty.load_settings(); ok(Difficulty.bgm == v - 10, "music has its own dial"); q.press(KEY_EQUAL)
	m.player.in_safe_zone = false
	q.press(KEY_0); ok(q.text().contains("한 번 더"), "asks before quitting unsaved")
	q.press(KEY_3); ok(not q.text().contains("한 번 더"), "another key cancels"); q.press(KEY_3)
	q.press(KEY_8); ok(q.text().contains("한 번 더") and q.is_open, "asks before leaving for the title")
	e = e.duplicate(); Input.parse_input_event(e); await process_frame; await process_frame
	ok(not q.is_open and not paused, "esc resumes")
## 첫 화면: 이어하기, 새로 시작, 도입 글, 처음 화면으로
func start(m) -> void:
	m.queue_free(); await wait(0.2); Difficulty.use(Difficulty.PRESETS[1])
	var up := func() -> StartScreen:
		for i in 80:
			await wait(0.1)
			if current_scene == null: continue
			for n in current_scene.find_children("*", "Control", true, false):
				if n is StartScreen and paused: return n
		return null
	change_scene_to_file("res://main.tscn"); var s: StartScreen = await up.call()
	ok(s != null and s.mode == "title" and not s.saved and not s.broken and not current_scene.hud.visible, "title without a save")
	s.press(KEY_ENTER); ok(s.mode == "new", "new story"); s.press(KEY_ESCAPE); ok(s.mode == "title", "back")
	s.open("set"); s.line = 0; var v := Difficulty.volume; s.press(KEY_LEFT); ok(Difficulty.volume == v - 10, "volume"); s.press(KEY_RIGHT)
	s.open("new"); s.press(KEY_DOWN); s.press(KEY_DOWN); s.who = "가람"; Difficulty.use(Difficulty.PRESETS[2]); s.press(KEY_ENTER)
	await wait(0.3); s = await up.call(); var g = current_scene; var p = g.player
	ok(s != null and s.mode == "story" and s.lines.size() == 4, "story"); print(s.lines)
	ok(p.char_name == "가람" and p.job == "police" and p.weapons.has("pistol") and g.world.zombie_target == 120, "the person I made")
	ok(g.world.is_indoor(g.world.cell_of(p.position)) and g.world.zone_of(g.world.cell_of(p.position)) >= 0, "wakes up in a shut house")
	ok(g.zombies.get_children().all(func(z) -> bool: return g.world.building_at(g.world.cell_of(z.position)) != g.world.building_at(g.world.cell_of(p.position))), "alone")
	ok(SaveGame.exists(), "saved from the first moment"); s.press(KEY_SPACE); ok(s._leaving < 0.0, "first key shows it all"); s.press(KEY_SPACE); await wait(1.6)
	ok(not paused and g.hud.visible and is_equal_approx(g.cam.zoom.x, g.ZOOM) and SaveGame.exists(), "the game runs and is saved")
	p.scrap = 77; g.pause.open(); g.player.in_safe_zone = true; g.pause.press(KEY_8); await wait(0.3); s = await up.call(); g = current_scene
	ok(s != null and s.mode == "title" and s.saved and g.player.scrap == 77, "back to the title with everything saved"); print(g.story_line())
	s.press(KEY_DOWN); s.press(KEY_ENTER); ok(s.mode == "new" and SaveGame.exists(), "making someone new keeps the save"); s.press(KEY_ESCAPE)
	s.press(KEY_ENTER); await wait(1.4); ok(not paused and g.player.char_name == "가람" and g.player.scrap == 77, "continue")
	g.player.health = 0.0; g.player.died.emit(); await wait(2.8); s = await up.call()
	ok(s != null and s.heir and s.mode == "new", "someone new after death"); s.press(KEY_ESCAPE); ok(s.mode == "new", "no way back"); s.who = "나루"; s.job = 0; s.begin(); await wait(1.4)
	ok(not paused and g.player.char_name == "나루" and g.player.job == "none" and not g.player.weapons.has("pistol"), "goes on as them")
	var f := FileAccess.open(SaveGame.PATH, FileAccess.WRITE); f.store_string("{ 망가진"); f.close(); reload_current_scene(); await wait(0.3); s = await up.call()
	ok(s != null and s.broken and not s.saved and SaveGame.exists(), "a broken save is told, not wiped")
## 약탈자 야영지 의뢰
func camp(m) -> void:
	var b = m.bounty; var w = m.world; var p = m.player; var t = m.trader
	p.set_process(false); m._raid_checked = true
	b.offers.clear(); var o: Dictionary = b.offer_of(t)
	while o["kind"] != "camp": b.offers.clear(); o = b.offer_of(t)
	print(b.menu_lines(t)); b.talk(t); print(b.note())
	ok(m.raiders.get_children().all(func(r): return r.has_meta("lair")) and not b.fire_at().is_finite(), "nobody until I come close")
	p.position = w.center_of(b.target() * 64 + Vector2i(32, 32)); await wait(1.5)
	ok(b.active["cx"] >= 0, "camp picked"); p.position = b.fire_at() + Vector2(700, 0); await wait(0.8)
	for z in m.zombies.get_children(): z.queue_free()
	var mine := func() -> Array: return m.raiders.get_children().filter(func(r): return not r.has_meta("lair"))   # 멀리 있는 소굴 사람은 빼고
	var gang: Array = mine.call(); var need: int = b.active["need"]
	ok(gang.size() == need, "%d raiders at the camp" % gang.size())
	for i in 6:   # 나중에 흘러든 좀비와 싸우러 나가면 재는 게 흐려져요
		for z in m.zombies.get_children(): z.queue_free()
		await wait(0.5)
	ok(gang.all(func(r): return r.position.distance_to(r.camp) < 260.0), "they stay by the fire %s" % [gang.map(func(r): return [int(r.position.distance_to(r.camp)), r.state, int(r.position.distance_to(p.position))])])
	gang[0].hurt(1.0); ok(gang.all(func(r): return r._angry <= 0.0), "a zombie's bite is not my fault")
	gang[0].hurt(9999.0, p.position); await wait(0.1); ok(b.active["have"] == 1, "kill counts")
	gang[1].hurt(5.0, p.position); ok(gang[1]._angry > 0.0, "hit one, wake them")
	ok(SaveGame.write(m), "save"); ok(SaveGame.read(m), "load"); await wait(0.9)
	ok(mine.call().size() == need - 1 and b.active["have"] == 1, "the rest come back: %d" % mine.call().size())
	for r in mine.call(): r.hurt(9999.0, p.position)
	await wait(0.7); ok(b.done() and mine.call().is_empty(), "cleared, nobody respawns"); print(b.note())
## 첫 목표
func goals(m) -> void:
	var g = m.goals; var w = m.world; var p = m.player
	p.set_process(false); m.cycle.set_process(false)
	ok(g.current()["id"] == "search" and g.note().contains("뒤지기"), "starts with searching")
	var z = m.make_zombie_at(p.position + Vector2(900, 0)); z.hurt(9999.0, p.position); ok(g.done.has("kill") and g.current()["id"] == "search", "early ones count, order kept")
	g.on_search(p.position); ok(g.current()["id"] == "zone", "next")
	var c := yard(m, 4, 4); w.place_facility(c, "W"); w.place_facility(c + Vector2i(1, 0), "L"); await wait(1.2)
	ok(g.done.has("bench") and g.done.has("power"), "bench and power")
	p.in_safe_zone = true; m.cycle.day = 2; m.bounty.finished = 1; await wait(0.7)
	ok(g.done.has("zone") and g.done.has("night") and g.done.has("job"), "zone, night, job")
	ok(SaveGame.write(m), "save"); var n: int = g.done.size(); g.done = {}; ok(SaveGame.read(m), "load"); ok(g.done.size() >= n, "saved")
	p.position = w.center_of(m.trader.cell + Vector2i(0, 1)); p.level = 0
	for d in WorldMap.DIRS: if w.is_settlement(m.trader.cell + d): p.position = w.center_of(m.trader.cell + d)
	await wait(0.7); ok(g.done.has("trader"), "trader found")
	g.finish("sleep"); g.finish("shop"); ok(g.current().get("id", "") == "pet", "then an animal"); g.finish("pet"); ok(g.current().is_empty() and g.note() == "", "all done, line gone")
	g.done = {}; Difficulty.show_goals = false; ok(g.note() == "", "can be hidden"); Difficulty.show_goals = true
## 몸 상태: 다치고, 피가 나고, 붕대를 감고, 배가 고파져요
## 어떤 자세도, 어떤 짐승과 놀이기구도 8방향으로만 돌지 않아요
func round(_m) -> void:
	if not Art.ready(): ok(true, "no art here"); return
	var few := []; var gaps := []; var seen := 0
	for who: String in Art._people:
		for anim: String in Art._people[who]:
			if who == "trough" or who in ["horse", "saddle"] or anim == "horse" or anim == "ride" or anim == "scoot" or anim.begins_with("cyc") or anim == "climb" and who != "human" and who != "pack" and who != "hat": continue      # 이미 16이나 32방향이거나 쓰지 않는 것
			seen += 1; var half: Array = Art._halves.get(who, {}).get(anim, []); var all: Array = Art._people[who][anim]
			if half.is_empty(): few.append(who + "/" + anim)
			elif half.size() != all.size(): gaps.append(who + "/" + anim)
			else: for i in all.size(): if all[i].is_empty() != half[i].is_empty() and not who.begins_with("w_") and not who.begins_with("h_") and not who in ["pack", "hat", "beardl"]: gaps.append("%s/%s %d" % [who, anim, i])
	ok(seen > 200 and few.is_empty(), "%d poses, all with sixteen directions %s" % [seen, few]); ok(gaps.is_empty(), "no missing frame %s" % [gaps.slice(0, 6)])
	for who in ["horse", "saddle"]: ok(Art._people[who]["down"].size() == 16, who)
	for id in ["Rcup0", "Rcup6", "Rchair0", "Rchair1"]: ok(Art.has(id + "/31") and Art.has(id + "/0"), id + " turns in thirty-two steps")
	for id in ["v_car", "v_bus", "v_bicycle"]: ok(Art.has(id + "/31"), id)
	for e in [["victim", "slump"], ["rat", "run"], ["infant", "cry"], ["human", "sit"]]:
		var n: int = Art._people[e[0]][e[1]].size() / 8; var ways := {}; for d in 16: ways[Art.turned(e[0], e[1], Vector2.from_angle(d * TAU / 16.0), n)] = true
		ok(ways.size() == 16, "%s %s" % e)


## 겨눈 채 걸으면 다리가 실제로 가는 쪽으로 디뎌요: 뒷걸음, 옆걸음
func strafe(m) -> void:
	var c := yard(m, 12, 10); var p = m.player; var v = m.view; p.set_process(false); v.set_process(false); p.moving = true; p.aiming = true
	for face in [0.0, 1.3, 3.0]:
		p.look = Vector2.from_angle(face); p.set_meta("yaw", face)
		for go in 8:
			p.position = m.world.center_of(c + Vector2i(5, 5)); var way := Vector2.from_angle(face + go * PI / 4.0); var step := Vector2(way.x + way.y, way.y - way.x).normalized() * 1.7; var was := -1.0; var jump := 0.0
			for i in 8: v._tread(p); await process_frame; p.position += step; var now: float = p.get_meta("stride", 0.0); jump = maxf(jump, absf(angle_difference(was, now)) if was >= 0.0 else 0.0); was = now
			ok(p.get_meta("go", 0) == go, "facing %.1f, going %d (%d)" % [face, go, p.get_meta("go", 0)]); ok(jump > 0.05 and jump < 0.8, "an even step (%.2f)" % jump)
	if Art.ready():
		for i in 16:
			var look := Vector2.from_angle(i * TAU / 16.0)
			for go in 8: if Art.tread(look, go, 1.0).size() != 2 or not Art.tread(look, go, 1.0).all(func(l): return l[0] == 2 or l[0] == 3): ok(false, "legs %d %d" % [i, go])
			if Art.tread(look, 6, 1.0) != Art.tread(look, 2, TAU - 1.0): ok(false, "left is right the other way round")
			if Art.tread(look, i % 8, 1.0, "woman").size() != 2: ok(false, "her legs %d" % i)
		ok(Art.tread(Vector2.RIGHT, 0, 1.0) != Art.tread(Vector2.RIGHT, 2, 1.0) and Art.tread(Vector2.RIGHT, 0, 1.0) != Art.tread(Vector2.RIGHT, 4, 1.0), "forward, sideways and back all differ")
	# 경계에서 깜빡이지 않아요
	p.set_meta("yaw", 0.0); p.set_meta("trod_at", -9); var flips := 0; var last: int = p.get_meta("go"); for i in 40:
		var way := Vector2.from_angle(PI / 8.0 + (0.06 if i % 2 else -0.06)); v._tread(p); await process_frame; p.position += Vector2(way.x + way.y, way.y - way.x); flips += int(p.get_meta("go") != last); last = p.get_meta("go")
	ok(flips <= 1, "steady between two ways (%d)" % flips)
## 몸은 휙 돌지 않고 부드럽게 돌아서요. 걸음도 단번에 꺾이지 않아요
func turning(m) -> void:
	var c := yard(m, 12, 10); var p = m.player; var v = m.view; p.position = m.world.center_of(c + Vector2i(5, 5)); p.set_process(false); p.look = Vector2(1, 0); await wait(0.6)
	ok(v.yaw(p).dot(Vector2(1, 0)) > 0.99, "facing right"); p.look = Vector2(-1, 0.01); var seen := {}; var last: Vector2 = v.yaw(p); var most := 0.0; var dt := 0.0; var slow := 0.0
	for i in 60:
		await process_frame; var now: Vector2 = v.yaw(p); var step := absf(last.angle_to(now)); most = maxf(most, step - maxf(PI * IsoView.TURN_ME[0], IsoView.TURN_ME[1]) * dt); last = now; dt = v.get_process_delta_time();      # 컴퓨터가 바빠서 한 장면이 길면 그만큼 더 돌아요. 이 신호는 몸이 돌기 전에 오니까 앞 장면의 시간으로 재요
		seen[Art.frame("human", now, 0.0, false, false, "", 0.0, 0.0)[1]] = true; if absf(now.angle_to(p.look)) > 0.05: slow = maxf(slow, dt)
	ok(last.dot(Vector2(-1, 0)) > 0.95 and most < 0.02, "turns round step by step (%.2f over)" % most); if Art.ready(): ok(seen.size() >= 4 or slow > 0.04, "through the poses between (%d, slowest frame %.3f)" % [seen.size(), slow])      # 한 장이 너무 길면 사이 자세를 건너뛰는 것이 맞아요
	if Art.ready():
		for who in ["human", "woman", "h_long", "zombie", "brute", "w_club", "hat", "pack"]:
			var n := 0
			for i in 16: n += int(Art.frame(who, Vector2.from_angle(i * TAU / 16.0), 0.0, true, true, "bwalk" if who == "w_club" else ("shamble" if who in ["zombie", "brute"] else "one"), 0.0, 0.0)[1] >= Art.HALF)
			ok(n == 8, "%s has sixteen directions" % who)
	for q in m.zombies.get_children(): q.free()
	var z = m.make_zombie_at(p.position + Vector2(130, 0)); z.set_process(false); var way := Vector2.RIGHT; z.set_meta("way", way)
	for i in 6: way = WorldMap.steer(z, Vector2(0, 100), 0.016)
	ok(way.x > 0.2 and way.y > 0.3, "a zombie curves into a corner %s" % way)
	for i in 60: way = WorldMap.steer(z, Vector2(0, 100), 0.016)
	ok(way.y > 0.99, "and ends up on course")
## 넘어지기: 발이 걸리거나 떠밀리면 나자빠졌다가 일어나요. 직업과 특성에 따라 안 넘어져요
func tumble(m) -> void:
	var c := yard(m, 12, 10); var p = m.player; p.position = m.world.center_of(c + Vector2i(5, 5)); p.traits = []; p.refresh_perks(); await wait(0.2)
	for q in m.zombies.get_children(): q.free()
	var at: Vector2 = p.position; ok(p.topple(Vector2.RIGHT, true) and p.is_busy() and p.pose == "trip", "tripped"); await wait(0.25); var part: float = p.down_part()
	ok(part > 0.2 and part < 1.0, "falling (%.2f)" % part); await wait(0.3); ok(p.position.x > at.x + 6.0 and p.health < 100.0, "slides forward and scrapes a hand: %.0f" % (p.position.x - at.x))
	p.attack(Vector2.LEFT); ok(p.swing_t <= 0.0, "cannot swing from the ground"); await wait(1.3); ok(not p.is_busy() and p.pose == "" and p.down_t < 0.0, "and gets up")
	ok(not p.topple(Vector2.RIGHT, true), "not straight down again"); p._steady = 0.0
	var z = m.make_zombie_at(p.position + Vector2(30, 0), "brute"); z.set_process(false); ok(p.knock(z.position, 1.0) and p.pose == "knock" and p.look.x > 0.0, "a big one knocks me back, facing it"); await wait(2.2); ok(not p.is_busy(), "up again")
	z.set_process(true); var fell := 0
	for i in 40:
		p.health = 100.0; p._steady = 0.0; z.position = p.position + Vector2(24, 0); z._cooldown = 0.0; z.attack_t = 0.34; z.stun = 0.0; await process_frame; await process_frame
		if p.down_t >= 0.0: fell += 1; p.down_t = -1.0; p._busy = false; p.pose = ""
	ok(fell > 4 and fell < 32, "a brute's blow floors me sometimes: %d of 40" % fell); z.free()
	p.traits = ["bouncer"]; p.refresh_perks(); p._steady = 0.0; ok(not p.knock(at, 1.0), "a guard never goes down")
	p.traits = []; p.refresh_perks(); p.fr_level = 0; var plain: float = p.trip_chance(); p.traits = ["fast_feet"]; p.refresh_perks(); ok(plain > 0.05 and p.trip_chance() == 0.0, "an athlete never catches a foot (others %.2f)" % plain)
	p.traits = []; p.refresh_perks(); p.stamina = 5.0; ok(p.trip_chance() > plain, "tired feet catch more"); p.stamina = 100.0; p._steady = 0.0; p._snag = true
	p._busy = true; p._t = 0.0; p._dur = 0.1; p._from = p.position; p._to = p.position + Vector2(20, 0); p._h_from = 0.0; p._h_to = 0.0; p._end_level = 0; p._end_noise = 10.0; p._end_xp = 0.0; await wait(0.25); ok(p.pose == "trip", "a caught foot ends the vault on the ground")
	if Art.ready():
		for who in ["human", "pack", "hat", "w_club", "w_ak"]:
			for how in ["trip", "knock", "rise", "riseb"]: ok(not Art.layers(who, how, Art.frame(who, Vector2.RIGHT, 0.0, false, false, how, 0.5, 0.0)[1]).is_empty() or who == "w_club", "%s %s drawn" % [who, how])
	var got := {}
	for i in 13:
		var w = load("res://scripts/zombie.gd").new(); w.world = m.world; w.player = p; w.salt = i; w._build(); got[w.build] = [w.arm(), w._stats["damage"], w._stats["health"]]; w.free()
	ok(got["ztall"][0] > got["zombie"][0] and got["zarm"][1] < got["zombie"][1] and got["zburn"][2] > got["zombie"][2], "bodies differ: %s" % got)
## 지도 모으기: 사는 동네만 알고 시작하고, 지도를 주우면 그 도시와 둘레의 길이 그려져요
## 휠로 가까이, 멀리 보기
func wheel(m) -> void:
	await wait(0.4); var far: float = m.ZOOM; var spot := Vector2(500, 330)
	var turn := func(up: bool, at: Vector2, n := 1) -> void:
		var mv := InputEventMouseMotion.new(); mv.position = at; mv.global_position = at; root.push_input(mv, true); await process_frame
		for i in n:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN; e.pressed = true; e.factor = 1.0; e.position = at; e.global_position = at; root.push_input(e, true)
		await wait(0.4)
	await turn.call(false, spot); ok(is_equal_approx(m.cam.zoom.x, far), "no farther than usual")
	await turn.call(true, spot); ok(is_equal_approx(m.cam.zoom.x, far * m.ZOOM_STEP), "one notch closer: %.2f" % m.cam.zoom.x)
	await turn.call(true, spot, 30); ok(is_equal_approx(m.cam.zoom.x, m.ZOOM_IN), "stops at the closest")
	await turn.call(false, spot, 30); ok(is_equal_approx(m.cam.zoom.x, far), "and back to usual")
	m.hud._map_root.visible = true; await process_frame; var px: float = m.hud._map_px; var on: Vector2 = m.hud._map_root.get_global_rect().get_center()
	await turn.call(true, on); ok(m.hud._map_px > px and is_equal_approx(m.cam.zoom.x, far), "over the minimap only the minimap zooms")
	m.hud._map_root.visible = false; m.bag_open = true; await wait(0.2)
	await turn.call(true, m.hud.bag.get_global_rect().get_center()); ok(is_equal_approx(m.cam.zoom.x, far), "over a window the view stays")
	m.bag_open = false; await wait(0.2); await turn.call(true, spot); m.cam.zoom = Vector2.ONE * 1.6; await wait(0.3); ok(is_equal_approx(m.cam.zoom.x, 1.6), "left alone once it settles")
func maps(m) -> void:
	var a = m.maps; var plan = m.world.plan; var h = m.hud; await wait(0.5)
	ok(a.known.size() == 1 and plan.towns[a.known.keys()[0]]["start"], "I know only my own town"); var metro := Vector2i(plan.towns[0]["x"], plan.towns[0]["y"])
	ok(a.shows(plan.start_key) and not a.shows(metro), "the big city is blank"); var seen := {}
	for i in 60: seen[a.pick(plan.start_key)] = true
	ok(seen.size() > 1 and not seen.has(a.known.keys()[0]), "maps found here are of places I lack (%d kinds)" % seen.size())
	var hits := 0
	for i in 60: hits += int(a.pick(metro) == 0)
	ok(hits > 25, "in a city it is mostly that city's map: %d of 60" % hits); a.learn(0); ok(a.shows(metro) and a.shows(metro + Vector2i(24, 0)), "and it adds the city and what is around it")
	var p = m.player; var before: int = a.known.size(); p.near_furniture = Vector2i(5, 5); var got: String = a.found(p.position); ok(got.ends_with("지도") and a.known.size() == before + 1, "picking one up: " + got)
	key(m, KEY_M); await wait(2.5); ok(h.map.visible and h.map._near.size() > 0 and h.map._jobs.is_empty(), "M opens it, and my town is drawn in detail"); ok(not h._map_root.visible, "the minimap stays shut")
	var keep: Color = h.map._far.get_image().get_pixelv(metro); ok(keep.a > 0.9 and h.map._far.get_image().get_pixel(5, 5).a < 0.1, "unknown land stays blank")
	key(m, KEY_N); await wait(0.2); ok(h._map_root.visible and h.map.visible, "N opens the minimap beside it"); key(m, KEY_N); key(m, KEY_M); await wait(0.1); ok(not h._map_root.visible and not h.map.visible, "and both close")
	ok(SaveGame.write(m), "save"); var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_save())); a.begin(); ok(a.known.size() == 1, "fresh"); a.from_save(d); ok(a.known.size() == before + 1 and not a.open_all, "comes back")
	m.admin.on = true; ok(a.shows(Vector2i(3, 3)), "the admin sees it all"); m.admin.on = false; ok(not a.shows(Vector2i(3, 3)), "and not afterwards"); a.open_all = true; d = a.to_save(); a.open_all = false; a.from_save(d); ok(a.open_all, "the new-game choice is kept")
	var rng := RandomNumberGenerator.new(); rng.seed = 3; var n := 0
	for i in 1000: n += int(Buildings.roll(rng, "books", 0.5).has("citymap"))
	ok(n > 50 and n < 160, "bookshelves hold maps: %d in 1000" % n)
## 도시의 지도를 다 모으면 온 땅이 빈틈없이 밝혀지고, 전국 지도는 한 번에 온 땅의 모양과 도시 이름을 보여 줘요
func atlas(m) -> void:
	if Art.ready(): var mixed := Buildings.FURNITURE.keys().filter(func(id): return Plants.is_machine(id) and Art.has("f_%s/0" % id)); ok(mixed.is_empty() and Art.has("f_cooler/0"), "furniture is never drawn as a factory machine %s" % [mixed])
	var a = m.maps; var plan = m.world.plan; var h = m.hud; var p = m.player; await wait(0.3)
	var t0 := Time.get_ticks_msec(); a._share(); var took := Time.get_ticks_msec() - t0; ok(took < 700, "sharing out the land: %d ms" % took)
	var wrong := 0; var some := RandomNumberGenerator.new(); some.seed = 5
	for i in 400:
		var k := Vector2i(some.randi() % Region.SW, some.randi() % Region.SH); var least := INF
		for t in plan.towns: least = minf(least, Vector2(k.x - t["x"], k.y - t["y"]).length() - t["r"])
		var t: Dictionary = plan.towns[a._owner[k.y * Region.SW + k.x]]; wrong += int(Vector2(k.x - t["x"], k.y - t["y"]).length() - t["r"] > least + 0.01 or not a.land(a._owner[k.y * Region.SW + k.x]).has_point(k))
	ok(wrong == 0, "every place belongs to the nearest town, %d wrong" % wrong)
	h.map._full = plan.map_image(); h.map._full.convert(Image.FORMAT_RGBA8)
	var lit := func() -> int:
		var data: PackedByteArray = h.map._masked().get_data(); var n := 0
		for i in range(3, data.size(), 4): n += int(data[i] > 0)
		return n
	var before: int = lit.call(); var last := before; var grew := true
	for i in plan.towns.size():
		if i == 20 or i == 35: var now: int = lit.call(); grew = grew and now > last; last = now
		a.learn(i)
	ok(before < 336 * 336 / 5 and grew and lit.call() == 336 * 336, "from %d patches to all %d with all %d maps" % [before, lit.call(), plan.towns.size()])
	ok(a.shows(Vector2i(0, 0)) and a.shows(Vector2i(335, 335)) and not a.shows(Vector2i(-1, 4)) and a.pick(plan.start_key) == -1, "to the corners, and no more to find")
	# 전국 지도
	a.begin(); var far: Dictionary = plan.towns[0]; var there := Vector2i(far["x"], far["y"]); ok(not a.nation and not a.shows(there), "blank again")
	p.near_furniture = Vector2i(5, 5); var known: int = a.known.size(); ok(a.found_nation(p.position) == "전국 지도" and a.nation and a.known.size() == known and not a.knows(0), "the national map")
	key(m, KEY_M); await wait(0.6); var img: Image = h.map._far.get_image(); ok(img.get_pixel(0, 0).a > 0.9 and img.get_pixel(335, 335).a > 0.9 and img.get_pixelv(there).a > 0.9, "shows all the land"); ok(not a.shows(there), "but the places of a city need its own map"); key(m, KEY_M)
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_save())); a.begin(); a.from_save(d); ok(a.nation, "comes back"); d.erase("nation"); a.from_save(d); ok(not a.nation, "an old save has none")
	a.nation = true; ok(a.found_nation(p.position).ends_with("지도") and a.known.size() == known + 1, "a second one counts as a town map")
	# 진짜로 바닥에서 주워요
	for z in m.zombies.get_children(): z.queue_free()
	a.begin(); p.near_furniture = Vector2i(-1, -1); p.position = m.world.center_of(yard(m, 3, 3) + Vector2i.ONE); await wait(0.1); m.world.drop_loot(m.world.cell_of(p.position), p.level, {"nationmap": 1})
	var e := InputEventKey.new(); e.physical_keycode = KEY_F; e.keycode = KEY_F; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); var said := [""]; p.message.connect(func(s): said[0] = s)
	for i in 60: if not a.nation: await wait(0.1)
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); ok(a.nation and said[0].contains("전국 지도"), "picked up off the ground: " + said[0])
	# 나오는 곳: 총기함과 무기고에서 드물게, 역 셋에 하나쯤의 안내소
	var rng := RandomNumberGenerator.new(); rng.seed = 4; var got := [0, 0, 0]
	for i in 3000:
		got[0] += int(Buildings.roll(rng, "guns", 0.5).has("nationmap")); got[1] += int(Buildings.roll(rng, "arms", 0.5).has("nationmap")); got[2] += int(Buildings.roll(rng, "books", 0.5).has("nationmap"))
	ok(got[0] in range(80, 170) and got[1] in range(100, 210) and got[2] == 0, "rare in armories: %s in 3000" % str(got))
## 역의 안내소에 남은 전국 지도
func atlasrail(_m) -> void:
	var with := 0; var all := 0
	for one in Region.new(777).grands.filter(func(o): return o["kind"] == "rail" and not o.has("small")):
		all += 1; var due: bool = hash([one["name"], one["at"]]) % 3 == 0; var n := 0; if not due: continue
		var p := Region.new(777); var size: Vector2i = one["size"]
		for i in size.x * size.y:
			var s := Sector.generate(p, one["at"] + Vector2i(i % size.x, i / size.x))
			for k in s.loot: n += int(s.loot[k]["items"].has("nationmap"))
		with += 1; ok(n == 1, "%s has %d" % [Airport.title(one), n])
	ok(with >= 1 and with < all, "%d stations of %d" % [with, all])
func key(m, code: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = true; m._unhandled_input(e)
func body(m) -> void:
	# 모형의 부위와 오른쪽 목록이 같은 곳을 가리켜요
	var panel = m.hud.body; ok(Body.PARTS.keys().all(func(id): return Figure.part_at(Figure.spot(id, panel.FOOT, panel.ZOOM)[0], panel.FOOT, panel.ZOOM) == id), "every part of the figure can be pointed at")
	ok(range(Body.PARTS.size()).all(func(i): return panel._part_at(panel._row(i).get_center()) == Body.PARTS.keys()[i] and panel._row(i).end.y < panel.size.y - 66), "and has its own line")
	var p = m.player; p.set_process(false); m.cycle.set_process(false)
	p.armors = {}; p.worn = {}; p.refresh_perks()
	p.hurt(14.0, "l_arm"); ok(p.wounds["l_arm"]["kind"] == "cut" and p.bleeding() > 0.2 and is_equal_approx(p.health, 86.0), "cut bleeds")
	p.hurt(4.0, "chest"); ok(p.wounds["chest"]["kind"] == "scratch", "scratch")
	var hp: float = p.health; for i in 10: p._update_body(1.0)
	ok(p.health < hp - 1.5, "loses blood"); print(p.moods())
	p.bandages = 1; p.use_bandage(); ok(p.wounds["l_arm"]["band"] and p.bandages == 0 and p.bleeding() < 0.1, "worst first")
	p.use_bandage(); ok(not p.wounds["chest"]["band"], "no bandage left")
	ok(p.health_cap() < p.max_health(), "wounds hold health down")
	for i in 900: p._update_body(1.0)
	ok(p.wounds.is_empty() and p.health > 80.0, "heals: %s hp %d" % [p.wounds, p.health])
	p.hurt(18.0, "r_shin", true); ok(p.wounds["r_shin"]["kind"] == "bruise" and p.limp() > 0.3, "bruised leg limps %.2f" % p.limp())
	p.give_armor("vest"); p.wounds = {}; p.health = 100.0
	p.hurt(20.0, "chest"); var a: float = 100.0 - p.health; p.health = 100.0; p.hurt(20.0, "r_arm")
	ok(a < 10.0 and is_equal_approx(100.0 - p.health, 20.0), "vest covers the torso only")
	p.hunger = 80.0; p.food = 1; p.eat_food(); ok(p.hunger < 55.0 and p.food == 0, "eating")
	p.wounds = {}; p.hurt(12.0, "neck"); p.hunger = 33.0
	ok(SaveGame.write(m), "save"); p.wounds = {}; p.hunger = 0.0; ok(SaveGame.read(m), "load")
	ok(p.wounds.has("neck") and p.wounds["neck"]["bleed"] > 0.0 and absf(p.hunger - 33.0) < 0.1, "body saved")
	p.wounds = {"head": {"kind": "deep", "sev": 90.0, "bleed": 2.0, "band": false}}; p.health = 3.0
	p._update_body(1.0); p._update_body(1.0); ok(p.dead, "bleeds out")
## 소지품: 칸마다 걸치기, 두 손, 버리고 줍기, 시계
func bag(m) -> void:
	var p = m.player; var w = m.world; m.cycle.set_process(false)
	for z in m.zombies.get_children(): z.queue_free()
	ok(p.worn.get("legs") == "jeans" and p.worn.get("feet") == "sneakers", "starts dressed")
	await wait(0.2); ok(not m.hud.watch.visible and not m.hud.dash.visible, "no watch, no clock")
	p.give_armor("watch"); await wait(0.2); ok(m.hud.watch.visible, "watch shows the time"); print(m.cycle.date_text(), " ", m.cycle.clock_text())
	var cap: float = p.carry_max(); p.give_armor("hikebag"); ok(is_equal_approx(p.carry_max(), cap + 14.0), "bag carries more")
	p.give_armor("schoolbag"); ok(p.worn["back"] == "hikebag", "keeps the better one")
	p.wear("schoolbag"); ok(p.worn["back"] == "schoolbag", "swap by hand"); p.wear("schoolbag"); ok(not p.worn.has("back"), "take off")
	p.give_weapon("knife"); p.give_weapon("pistol"); p.give_weapon("shotgun"); p.hold("club", false) if p.equipped != "club" else null
	p.hold("knife", true); ok(p.off_hand == "knife" and p.equipped == "club", "two hands")
	var used := {}; for i in 4: p.stamina = 100.0; p._act_cooldown = 0.0; used[p._attack_hand()] = true; p.attack(Vector2.RIGHT)
	ok(used.has("club") and used.has("knife"), "hands take turns")
	p.hold("pistol", true); p.aiming = true; ok(p._attack_hand() == "pistol", "aim with the gun hand"); p.aiming = false; ok(p._attack_hand() == "club", "swing with the other")
	p.hold("shotgun", false); ok(p.off_hand == "" and p.equipped == "shotgun", "shotgun needs both"); p.hold("shotgun", true); ok(p.off_hand == "", "not one handed")
	p.weapons["club"] = 23; p.drop_item("club", 1); ok(p.weapons.has("club"), "bad name does nothing")
	p.drop_item("w:club", 1); p.drop_item("food", 3); p.food = 0
	var key := Vector3i(w.cell_of(p.position).x, w.cell_of(p.position).y, 0)
	ok(not p.weapons.has("club") and w.loot.has(key) and w.loot[key]["items"].has("drop"), "dropped")
	p.set_process(false); Input.parse_input_event(down(KEY_F)); await process_frame
	for i in 30: p._search(0.1)
	ok(p.weapons.get("club") == 23 and not w.loot.has(key), "picked up with its wear"); p.set_process(true)
	m.bag_open = true; await wait(0.2); var rows: Array = m.hud.bag.rows(); print(rows)
	ok(m.hud.bag.visible and rows.any(func(r): return r[0] == "a:hikebag") and not rows.any(func(r): return r[0] == "a:watch"), "worn things leave the list")
	ok(m.close_menus() and not m.bag_open, "esc closes")
	ok(SaveGame.write(m), "save"); p.worn = {}; p.off_hand = ""; ok(SaveGame.read(m), "load"); ok(p.worn.get("wrist") == "watch", "worn saved")
	# 예전 저장 (몸과 머리만 있던 때)
	var d: Dictionary = p.to_save(); d.erase("worn"); d["armors"] = ["vest", "helmet"]; d["body_armor"] = "vest"; p.from_save(d)
	ok(p.body_armor == "vest" and p.head_armor == "helmet" and p.worn.has("legs"), "old save dresses")
	p.become("다음", p.position); ok(p.armors.size() == 2 and p.wounds.is_empty() and not p.armors.has("watch"), "successor starts plain")
	var seen := {}; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 4000: for k in ["clothes", "desk", "locker", "guns", "arms", "fire", "tools"]: for it in Buildings.roll(rng, k, 0.5): seen[it] = seen.get(it, 0) + 1
	for id in Gear.ARMORS: if not seen.has("a:" + id) and not id in ["ironpads", "ironshin", "fleece", "tirevest", "platevest", "potlid", "chainneck", "tapeglove", "furcoat", "furhat", "moccasins", "hidebag", "sealsuit", "sealarmy"]: ok(false, "never found: " + id)
	ok(seen.has("a:watch"), "watches: %d" % seen["a:watch"])
## 시야: 앞은 보이고, 등 뒤와 벽 너머는 안 보이고, 바로 옆은 느껴져요. 보이지 않게 된 좀비는 서서히 사라져요
func sight(m) -> void:
	var c: Vector2i = yard(m, 9, 9) + Vector2i(4, 4); var w = m.world; var s := Sight.new(); s.on = true
	var at: Vector2 = w.center_of(c); var t := 48.0
	s.update(w, at, Vector2(1, 0), 0)
	ok(s.sees(at + Vector2(4 * t, 0)), "앞쪽 네 칸은 보임")
	ok(not s.sees(at - Vector2(4 * t, 0)), "등 뒤 네 칸은 안 보임")
	ok(s.sees(at - Vector2(1.5 * t, 0)), "바로 뒤는 느껴짐")
	ok(s.sees(at - Vector2(4 * t, 0), true), "우리 편은 등 뒤에 있어도 보임")
	w.set_tile(c + Vector2i(2, 0), "d"); s.forget(); s.update(w, at, Vector2(1, 0), 0)
	ok(not s.sees(at + Vector2(4 * t, 0)), "닫힌 문 너머는 안 보임")
	ok(s.cell_seen(c + Vector2i(2, 0)) and not s.cell_seen(c + Vector2i(4, 0)), "문은 보이고 그 뒤 칸은 안 보임")
	w.set_tile(c + Vector2i(2, 0), "o"); s.forget(); s.update(w, at, Vector2(1, 0), 0)
	ok(s.sees(at + Vector2(4 * t, 0)), "문을 열면 보임")
	s.update(w, at, Vector2.ZERO, 0)
	ok(s.sees(at - Vector2(4 * t, 0)), "탈것 안에서는 뒤도 보임")
	w.set_tile(c + Vector2i(2, 0), ".")
	for z in m.zombies.get_children(): z.queue_free()
	var p = m.player; p.position = at; p.set_process(false); p.look = Vector2(1, 1)
	var z = m.make_zombie_at(at + Vector2(3.5 * t, 0)); z.set_process(false)
	await wait(0.6); ok(z.get_meta("seen") == 1.0, "앞의 좀비는 화면에 보임")
	p.look = Vector2(-1, -1)
	await wait(0.6); ok(z.get_meta("seen") == 0.0, "돌아서면 화면에서 사라짐")
	ok(Art.ready(), "새 그림이 불러와짐")
	m.view.swap_art(); await wait(0.2); ok(not Art.ready(), "예전 그림으로 바뀜")
	m.view.swap_art(); await wait(0.2); ok(Art.ready(), "다시 새 그림")
func down(key: int) -> InputEventKey:
	var e := InputEventKey.new(); e.keycode = key; e.physical_keycode = key; e.pressed = true
	return e

## 계단이 있는 n층 이상 건물 하나 (가까운 것부터)
func tower(m, n: int, type := "") -> int:
	var best := -1; var bd := INF
	for id in m.world.buildings:
		var b = m.world.buildings[id]
		var d: float = Vector2(b["x"] - m.world.start_cell.x, b["y"] - m.world.start_cell.y).length()
		if b["st"] and b["roof"] >= n and Buildings.stair_up(b, b["roof"] - 1).x >= 0 and (type == "" or b["type"] == type) and d < bd: bd = d; best = id
	return best
func finish(p) -> void:
	for i in 400: if p.is_busy(): p._advance_action(0.02)
## 계단 옆에 서서 계단으로 걸어 들어가고, 다음 층에서 걸어 나와요
func take(p, w, stair: Vector2i) -> bool:
	var at: Vector2i = w.floors.landing(stair, p.level)
	if at.x < 0 or not p.is_stair(stair): return false
	p.position = w.center_of(at); p._on_stairs(p.position, 1.0)
	var way: Vector2 = Vector2(stair - at)
	for i in 40:
		var was: Vector2 = p.position
		if not p._can_step(was + way * 3.0): return false
		p.position += way * 3.0; p._on_stairs(was, 0.02)
		if p._stair_done: break
	if not p._stair_done: return false
	var mid: Vector2 = p.position; p.position = w.center_of(w.floors.landing(stair, p.level)); p._on_stairs(mid, 1.0)
	return true
func hold(k: int, on: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e)
## 지도에서 그 방향으로 가려면 누를 키
func keys_to(d: Vector2i) -> Array: return {Vector2i.DOWN: [KEY_A, KEY_S], Vector2i.UP: [KEY_D, KEY_W], Vector2i.RIGHT: [KEY_D, KEY_S], Vector2i.LEFT: [KEY_A, KEY_W]}[d]
## 진짜 키로 계단을 걸어 오르고, 중간에 물러서고, 옥상 끝에서 떨어져요
func walkup(m) -> void:
	var p = m.player; var w = m.world; var fl = w.floors
	var id := tower(m, 2); var b = w.buildings[id]; var stair := Buildings.stair_up(b, 0); var at: Vector2i = fl.landing(stair, 0)
	p.position = w.center_of(at); p.level = 0; await wait(0.3)
	for z in m.zombies.get_children(): z.queue_free()
	var aim := InputEventMouseButton.new(); aim.button_index = MOUSE_BUTTON_RIGHT; aim.pressed = true; Input.parse_input_event(aim)
	for k in keys_to(stair - at): hold(k, true)
	var t := 0.0; var most := 0.0; var aimed := true
	while fl.now == 0 and t < 4.0: await process_frame; t += 1.0 / 60.0; most = maxf(most, p.lift); aimed = aimed and (p.aiming or t < 0.1)
	ok(fl.now == 1 and most > 0.2 and aimed and not p.is_busy(), "walked up while aiming, rose %.2f" % most)
	await wait(0.6); ok(fl.now == 1 and absf(p.lift) < 0.01, "stays up while the keys are held")
	for k in keys_to(stair - at): hold(k, false)
	aim = aim.duplicate(); aim.pressed = false; Input.parse_input_event(aim); await wait(0.1)
	# 내려가다가 돌아서기
	var land: Vector2i = fl.landing(stair, 0); p.position = w.center_of(land); await wait(0.2)
	for k in keys_to(stair - land): hold(k, true)
	t = 0.0
	while p.lift > -0.1 and t < 3.0: await process_frame; t += 1.0 / 60.0
	for k in keys_to(stair - land): hold(k, false)
	ok(fl.now == 1 and p.lift <= -0.1, "halfway down")
	for k in keys_to(land - stair): hold(k, true)
	await wait(0.9)
	for k in keys_to(land - stair): hold(k, false)
	await wait(0.4); ok(fl.now == 1 and absf(p.lift) < 0.01 and not p.is_stair(w.cell_of(p.position)), "turned back")
	# 옥상 끝에서 걸어 나가면 떨어져요. 막지 않아요.
	fl.go(id, 0)
	for n in [1, 2, 5]:
		for bb in w.buildings.values():
			var e := Vector2i(bb["x"], bb["y"] + 2)
			if (bb["roof"] == n or n == 5 and bb["roof"] >= 4) and w.surface_of(e + Vector2i.LEFT) == 0 and w.surface_of(e + Vector2i(-2, 0)) == 0:
				p.position = w.center_of(e); p.level = bb["roof"]; p.lift = w.lift_of(p.level); p.wounds = {}; p.health = 100.0; p.skills.clear(); p.worn.erase("feet")
				for k in keys_to(Vector2i.LEFT): hold(k, true)
				t = 0.0
				while (p.level > 0 or p.is_busy()) and t < 4.0: await process_frame; t += 1.0 / 60.0
				for k in keys_to(Vector2i.LEFT): hold(k, false)
				print(n, " storeys: health ", p.health, " wounds ", p.wounds.keys())
				ok(p.level == 0 and (p.dead if n == 5 else p.health < [0, 95, 70][n] and not p.dead), "fell %d" % n); await wait(0.1); break
func shape(w, b) -> String:
	var out := ""
	for y in range(b["y"], b["y"] + b["h"]): for x in range(b["x"], b["x"] + b["w"]): out += w.tile_at(Vector2i(x, y))
	return out
## 계단으로만 위층과 옥상에 가고, 층마다 하던 것이 그대로 남아요
func stairs(m) -> void:
	var p = m.player; var w = m.world; var fl = w.floors
	for z in m.zombies.get_children(): z.queue_free()
	p.set_process(false)
	var id := tower(m, 3); var b = w.buildings[id]; var top: int = b["roof"]
	print(b)
	# 벽 앞에서 Space를 눌러도 못 올라가요
	var climbed := 0; var tried := 0
	for bb in w.buildings.values():
		for x in range(bb["x"], bb["x"] + bb["w"]):
			var c := Vector2i(x, bb["y"] - 1)
			if not w.is_open(c): continue
			p.position = w.center_of(c); p.level = 0; p.facing = Vector2i.DOWN; tried += 1
			if p._find_action().has("kind"): climbed += 1
	ok(tried > 50 and climbed == 0, "no climbing (%d tries)" % tried)
	var ground := shape(w, b)
	ok(take(p, w, Buildings.stair_up(b, 0)) and fl.now == 1 and p.level == 0 and p.can_stand_here(), "first floor up")
	ok(shape(w, b) != ground and w.is_indoor(w.cell_of(p.position)), "different floor plan")
	var got := Vector2i(-1, -1)
	for c in w.furniture:
		if fl.has(c) and not w.furniture[c]["searched"]: got = c; break
	w.furniture[got]["searched"] = true; w.touch(got)
	w.drop_loot(w.cell_of(p.position), 0, {"food": 3})
	var first := shape(w, b); var at1: Vector2i = w.cell_of(p.position)
	for k in range(1, top - 1): ok(take(p, w, Buildings.stair_up(b, k)) and fl.now == k + 1, "floor %d" % (k + 1))
	ok(not w.has_loot(at1, 0), "pile stays on its own floor")
	ok(take(p, w, Buildings.stair_up(b, top - 1)) and fl.now == 0 and p.level == top and absf(p.lift - w.lift_of(top)) < 0.01, "roof")
	ok(shape(w, b) == ground, "ground floor back")
	# 옥상 끝에서도 막지 않아요
	p.position = w.center_of(Vector2i(b["x"], b["y"] + 3)); p.facing = Vector2i.LEFT
	ok(p._find_action().is_empty() and p._can_step(p.position + Vector2(-40, 0)), "nothing stops you at the edge")
	ok(take(p, w, Buildings.stair_up(b, top - 1)) and fl.now == top - 1 and p.level == 0, "back inside from roof")
	for k in range(top - 1, 1, -1): ok(take(p, w, Buildings.stair_down(b, k)) and fl.now == k - 1, "down to %d" % (k - 1))
	ok(shape(w, b) == first and w.furniture[got]["searched"] and w.has_loot(at1, 0), "first floor as I left it")
	# 위층에서 저장하고 불러오기
	var spot: Vector2 = p.position
	ok(SaveGame.write(m), "save upstairs"); ok(shape(w, b) == first and fl.now == 1, "still upstairs after saving")
	fl.go(id, 0); ok(shape(w, b) == ground, "ground ok")
	ok(SaveGame.read(m), "load"); fl = w.floors
	id = w.building_at(w.cell_of(p.position)); b = w.buildings[id]
	ok(fl.now == 1 and p.position.distance_to(spot) < 1.0 and shape(w, b) == first and w.furniture[got]["searched"] and w.has_loot(at1, 0), "loaded upstairs")
	ok(take(p, w, Buildings.stair_down(b, 1)) and fl.now == 0 and shape(w, b) == ground, "ground after loading")
	# 멀리 갔다 와도 위층이 남아 있어요
	await leave(m); await back(m)
	id = w.building_at(w.cell_of(p.position)); b = w.buildings[id]
	ok(take(p, w, Buildings.stair_up(b, 0)) and shape(w, b) == first and w.furniture[got]["searched"], "upstairs kept while far")
	# 위층에서 갑자기 옮겨지면 (다시 태어날 때) 땅 층으로 돌아와요
	p.position = w.center_of(w.start_cell); fl.tick(0.1, p); ok(fl.now == 0 and shape(w, b) == ground, "teleport restores ground")
## 한 번 휘두르면 가장 가까운 놈이 제대로, 옆의 한 놈은 절반만 맞아요. 칼은 한 마리만
func brawl(m) -> void:
	var p = m.player; var w = m.world
	p.position = w.center_of(yard(m, 5, 5) + Vector2i(1, 2)); p.level = 0; await wait(0.2)
	for z in m.zombies.get_children(): z.free()
	m.set_process(false)
	for id in Gear.WEAPONS.keys().filter(func(k): return not Gear.WEAPONS[k]["gun"]):
		var zs := []
		for i in 3:
			var z = m.make_zombie_at(p.position + Vector2(22 + i * 6, (i - 1) * 9)); z.set_process(false); z.set_physics_process(false); z.state = Zombie.State.CHASE; zs.append(z)
		p.weapons[id] = 50; p.equipped = id; p.off_hand = ""; p.stamina = 100.0; p._act_cooldown = 0.0
		p.attack(Vector2.RIGHT)
		var lost: Array = zs.map(func(z): return snappedf((z.max_health - z.health) / Gear.WEAPONS[id]["damage"], 0.01))
		ok(lost == [1.0, 1.0, 1.0], "%s cleaves %s" % [id, lost])
		for z in zs: z.free()
## 총: 표가 맞는지, 모든 총이 나가는지, 반동과 연발과 부착물, 로켓
func arsenal(m) -> void:
	var p = m.player; var w = m.world; m.set_process(false); p.set_process(false)
	p.position = w.center_of(yard(m, 9, 9) + Vector2i(1, 4)); p.level = 0; p.lift = 0.0; w.set_view_level(0)
	for z in m.zombies.get_children(): z.free()
	var bad: Array = []; var seen := {}
	for id in Arsenal.GUNS:
		var g: Array = Arsenal.GUNS[id]; var s: Dictionary = Gear.WEAPONS[id]
		if g.size() != 12 or not Arsenal.drawn() or not Arsenal._book.has(id) or not Arsenal.KINDS.has(g[1]) or not Arsenal.AMMO.has(g[2]) or not Art.ready() or not Art._people.has("w_" + s["held"]): bad.append(id)
		seen[[g[3], g[4], g[7], g[8]]] = true
	ok(bad.is_empty() and Arsenal.GUNS.size() >= 65 and seen.size() == Arsenal.GUNS.size(), "%d guns, each its own damage, rate, recoil, range %s" % [Arsenal.GUNS.size(), bad])
	for kind in ["pistol", "smg", "ar", "shotgun", "mg", "sniper", "launcher"]: ok(Arsenal.GUNS.values().any(func(g): return g[1] == kind), kind)
	var found := {}
	for place in Arsenal.WHERE: for id in Arsenal.WHERE[place]: found[id] = true; if not Arsenal.GUNS.has(id): bad.append(id)
	ok(bad.is_empty() and Arsenal.GUNS.keys().all(func(id): return found.has(id) or id in ["bowself", "xbowscrap"] or Proto.only_lab(id)), "every gun lies somewhere: %s" % [Arsenal.GUNS.keys().filter(func(id): return not found.has(id))])
	p.aiming = true; p.aim_time = 2.0; p._aim_far = 400.0
	for id in Arsenal.GUNS:
		p.weapons = {id: 0}; p.equipped = id; p.off_hand = ""; p.mags = {id: 3}; p._act_cooldown = 0.0; p.kick = 0.0; p.drift = 0.0; p.reload_t = 0.0
		p.attack(Vector2.RIGHT)
		if p.mags[id] != 2 or p.kick <= 0.0: bad.append(id)
	ok(bad.is_empty(), "all fire and kick %s" % [bad]); await wait(1.0); p.health = p.max_health(); p.wounds = {}
	# 반동: 이어 쏘면 벌어지고, 부착물을 달면 덜해요
	p.weapons = {"m4": 0}; p.equipped = "m4"; p.mags = {"m4": 30}; p.mods = {"compensator": 1, "vgrip": 1, "extmag": 1, "suppressor": 1, "scope4": 1, "choke": 1}
	var burst := func() -> float:
		p.kick = 0.0; p.drift = 0.0
		for i in 8: p._act_cooldown = 0.0; p.mags["m4"] = 30; p.attack(Vector2.RIGHT)
		return p.kick
	p.kick = 0.0; var calm: float = p.gun_spread(p.gun("m4")); var bare: float = burst.call(); ok(p.gun_spread(p.gun("m4")) > calm * 3.0, "a burst opens up: %.3f to %.3f" % [calm, p.gun_spread(p.gun("m4"))])
	p.attach("compensator"); p.attach("vgrip"); var held: float = burst.call(); ok(held < bare * 0.62, "grip and compensator tame it: %.2f, was %.2f" % [held, bare])
	p.attach("extmag"); ok(p.gun("m4")["mag"] == 45 and p.mods == {"suppressor": 1, "scope4": 1, "choke": 1}, "bigger magazine"); p.attach("choke"); ok(p.mods.has("choke"), "a choke does not fit a rifle")
	p.attach("suppressor"); ok(p.gun("m4")["noise"] < 300.0 and p.mods.has("compensator"), "suppressor takes the compensator's place"); p.attach("scope4"); ok(p.look_ahead() > 0.3, "scope looks ahead")
	p.mags["m4"] = 45; p.ammo = {}; p.detach("m4", "mag"); ok(p.mags["m4"] == 30 and p.ammo["556"] == 15, "spare rounds come back")
	ok(SaveGame.write(m), "save"); p.gun_mods = {}; p.mods = {}; p._tuned = {}; ok(SaveGame.read(m) and p.gun_mods["m4"].size() == 3 and p.mods.has("extmag") and p.gun("m4")["quiet"], "attachments saved")
	p.set_process(false); p.drop_item("w:m4", 1); ok(not p.weapons.has("m4") and p.gun_mods.is_empty() and p.mods.has("scope4"), "dropping a gun keeps the attachments")
	# 연발은 누르고 있으면 이어 나가고, 권총은 한 발씩
	p.position = w.center_of(yard(m, 9, 9) + Vector2i(1, 4)); p.aiming = false
	for id in ["mp5", "pistol"]:
		p.weapons = {id: 0}; p.equipped = id; p.mags = {id: 12}; p._act_cooldown = 0.0; p.reload_t = 0.0; p._trigger = true; Input.action_press("ui_accept")
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; Input.parse_input_event(e); await process_frame
		p._trigger = true
		for i in 8: p._act_cooldown = 0.0; p._hold_trigger()
		var left: int = p.mags[id]; ok(left <= 4 if id == "mp5" else left >= 11, "%s has %d of 12 left" % [id, left]); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await process_frame
	# 로켓은 무리를 한꺼번에, 가까이서 쏘면 나도 다쳐요
	p.health = p.max_health(); p.wounds = {}; var zs: Array = []
	for i in 5: var z = m.make_zombie_at(p.position + Vector2(230 + i * 12, (i - 2) * 25)); z.set_process(false); zs.append(z)
	p.weapons = {"rpg7": 0}; p.equipped = "rpg7"; p.mags = {"rpg7": 1}; p._act_cooldown = 0.0; p.kick = 0.0; p.drift = 0.0; p.aiming = true; p.aim_time = 3.0; p._aim_far = 260.0; p.attack(Vector2.RIGHT)
	await wait(0.6); ok(zs.all(func(z): return not is_instance_valid(z) or z.health <= 0.0) and p.health == p.max_health(), "one rocket, five down, I am fine")
	p.mags = {"rpg7": 1}; p._act_cooldown = 0.0; p.kick = 0.0; p._aim_far = 50.0; p.attack(Vector2.RIGHT); await wait(0.4); ok(p.health < p.max_health() * 0.7, "too close: %d" % p.health)
	# 뒤지는 난수를 건드리지 않아요 (옛 저장의 가구 자리가 그대로예요)
	var rng := RandomNumberGenerator.new(); rng.seed = 4; var st := rng.state; var lot := {}
	for k in ["guns", "arms", "crate2", "desk"]: Arsenal.add_loot({}, rng, k); ok(rng.state == st, "loot leaves the dice alone: " + k)
	for i in 6000: for it in Buildings.roll(rng, "arms", 0.7): lot[it] = lot.get(it, 0) + 1
	ok(lot.keys().filter(func(i): return i.begins_with("w:")).size() >= 38 and lot.keys().filter(func(i): return i.begins_with("mod:")).size() == Arsenal.MODS.size(), "armories: %d kinds of guns" % lot.keys().filter(func(i): return i.begins_with("w:")).size())
	# 상인
	var t = m.trader; t.reputation = 100.0; p.money = 99999; p.weapons = {}
	for tab in 4: print(t.gear_menu_text(p, tab)); ok(t.catalog(tab).size() >= 6 and t.catalog(tab).size() <= 10, "tab %d sells %d" % [tab, t.catalog(tab).size()])
	print(t.buy_gear(p, 0, 1)); ok(p.weapons.size() == 1, "bought a gun"); var was: Array = t.catalog(1).map(func(g): return g["item"]); t.on_new_day(); ok(t.catalog(1).map(func(g): return g["item"]) != was, "new stock in the morning")
## 보조창: 떠 있어도 시간이 흐르고, 싸우고, 걸을 수 있어요. 창 위의 클릭만 창이 가져가요
func click(at: Vector2, down := true, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new(); e.position = at; e.global_position = at; e.button_index = button; e.pressed = down; root.push_input(e, true)
func windows(m) -> void:
	var p = m.player; var h = m.hud
	for z in m.zombies.get_children(): z.free()
	hold(KEY_I, true); hold(KEY_I, false); hold(KEY_H, true); hold(KEY_H, false); hold(KEY_TAB, true); hold(KEY_TAB, false); await wait(0.15)
	ok(m.bag_open and m.body_open and m.skills_open and h.bag.visible and h.body.visible and h.skills.visible, "three windows at once")
	var room: Vector2 = h.bag.get_viewport_rect().size
	for w in [h.bag, h.body, h.skills]: ok(w.size.x < room.x * 0.42 and w.size.y < room.y * 0.62, "%s is small: %s of %s" % [w.id, w.size, room])
	var clock: float = m.cycle.clock; var at: Vector2 = p.position; hold(KEY_D, true); await wait(0.4); hold(KEY_D, false)
	ok(not paused and m.cycle.clock > clock and p.position.distance_to(at) > 10.0 and h.skills.tab == 0, "time flows and I can walk")
	p.swing_t = 0.0; p._act_cooldown = 0.0; p.stamina = 100.0; click(Vector2(room.x * 0.5, room.y * 0.9)); click(Vector2(room.x * 0.5, room.y * 0.9), false); await process_frame
	ok(p.swing_t > 0.0, "a click outside swings"); await wait(0.7)
	p.swing_t = 0.0; click(h.bag.position + Vector2(200, 200)); click(h.bag.position + Vector2(200, 200), false); await process_frame; ok(p.swing_t == 0.0, "a click on the window does not")
	hold(KEY_RIGHT, true); hold(KEY_RIGHT, false); await wait(0.1); ok(h.skills.tab == 1, "arrow turns the page")
	var row: Array = h.skills._hot.filter(func(e): return e[1] == "tree")[0]; click(h.skills.position + row[0].get_center() * h.skills.scale); await wait(0.1); ok(h.skills.tab == 0, "so does a click")
	h.bag._gui_input(press(Vector2(100, 10), true)); var move := InputEventMouseMotion.new(); move.position = Vector2(300, 60); h.bag._gui_input(move); h.bag._gui_input(press(Vector2(100, 10), false))
	ok(h.bag.position.is_equal_approx(Vector2(224, 110)), "dragged to %s" % h.bag.position); Difficulty.windows = {}; Difficulty.load_settings(); ok(Difficulty.windows["bag"] == [224.0, 110.0], "remembers where")
	h.bag._gui_input(press(Vector2(h.bag.size.x - 8, 10), true)); await wait(0.1); ok(not m.bag_open and m.body_open, "x closes one")
	hold(KEY_ESCAPE, true); hold(KEY_ESCAPE, false); await wait(0.1); ok(not m.body_open and not m.skills_open and not paused, "esc closes the rest")
func press(at: Vector2, down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new(); e.position = at; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; return e
## 승강기: 부르고, 타고, 층을 고르면 그 층에 내려요. 쫓아오던 좀비는 계단으로 따라와요
func lift(m) -> void:
	var p = m.player; var w = m.world; var fl = w.floors; var l = m.lift
	# 상가를 찾아가요
	var pl = w.plan; var found := false
	for i in range(pl.kind.size()):
		var key := Vector2i(i % Region.SW, i / Region.SW)
		if found or pl.kind[i] != Region.COM: continue
		for b in Sector.generate(pl, key).buildings:
			if b["type"] == "mall" and Interiors.lift_of(b).x >= 0 and not found:
				found = true; p.position = w.center_of(Interiors.lift_front(b))
	ok(found, "a mall with a lift"); await wait(1.0)
	for z in m.zombies.get_children(): z.queue_free()
	await wait(0.1)
	var id: int = w.building_at(w.cell_of(p.position)); var b = w.buildings[id]; var front := Interiors.lift_front(b); var top: int = b["roof"]
	ok(w.tile_at(front) == "f" and w.barred(front, -Interiors.lift_way(b)) and p.near_lift, "standing at the lift door")
	hold(KEY_E, true); hold(KEY_E, false); await wait(0.1)
	ok(l._state == "coming" and not l.inside, "called"); l._left = 0.0; await wait(0.1)
	ok(l._state == "here" and m.view.lift_open == Interiors.lift_of(b), "door open")
	hold(KEY_E, true); hold(KEY_E, false); await wait(0.1); ok(l.inside and l.visible and l.size.x < 600.0, "inside")
	m.close_menus(); ok(not l.inside, "can step out"); l.press()
	var z = m.make_zombie_at(p.position + Vector2(130, 0)); z.state = Zombie.State.CHASE; z.alert(p.position)
	var ground := shape(w, b)
	l.choose(top - 1); ok(not paused and p.away and l._state == "ride", "riding, the world goes on"); var hp: float = p.health; p.hurt(20.0); ok(p.health == hp, "nothing reaches me inside"); l._left = 0.0; await wait(0.15)
	ok(not p.away and fl.now == top - 1 and w.cell_of(p.position) == front and p.level == 0 and p.can_stand_here(), "top floor by lift")
	ok(shape(w, b) != ground and l._state == "here", "different floor, door open")
	ok(fl._climbing(z), "the chaser takes the stairs")
	l.press(); l.choose(0); l._left = 0.0; await wait(0.15); ok(fl.now == 0 and shape(w, b) == ground, "back on the ground")
	# 문 앞이 막힌 층에서는 내릴 수 없어요
	l.press(); l.choose(1); l._left = 0.0; await wait(0.15);
	ok(fl.now == 1, "second floor"); var under: String = w.tile_at(front); w.set_tile(front, "u") if w.has_method("set_tile") else w._sector_at(front).set_tile(front, "u")
	p.position = w.center_of(front + Interiors.lift_way(b)); fl.go(id, 0); p.position = w.center_of(front); await wait(0.1)
	l._reset(); l._bid = id; l._state = "here"; l._left = 5.0; l.press(); l.choose(1); l._left = 0.0; await wait(0.15)
	ok(fl.now == 0 and w.cell_of(p.position) == front and under == "f", "blocked door sends you back")
	# 모든 층에서 승강기 앞이 비어 있는지, 고장 난 승강기도 있는지
	var bad := 0; var broken := 0; var all := 0
	for n in 40:
		var rng := RandomNumberGenerator.new(); rng.seed = n; var s := Sector.new(Vector2i(40, 40)); s.fill_rect(Rect2i(s.ox, s.oy, 64, 64), ".")
		var type: String = Interiors.LIFTS.keys()[n % Interiors.LIFTS.size()]
		var r := Rect2i(s.ox + 6 + n % 9, s.oy + 7, 11 + n % 5 * 2, 11 + n % 3 * 4); Buildings.build(s, rng, r, type, 6)
		var e: Dictionary = s.buildings[0]
		if Interiors.lift_of(e).x < 0: bad += 1; continue
		all += 1; broken += int(not Interiors.lift_works(e))
		for k in 6:
			if k > 0: s.furniture.clear(); Buildings.plan_floor(s, rng, e, k)
			if s.tile_at(Interiors.lift_front(e)) != "f" or not s.walled(Interiors.lift_of(e), WorldMap.DIRS.find(-Interiors.lift_way(e))) or not Buildings._all_reachable(s, r): bad += 1
	ok(bad == 0 and broken > 0 and broken < all, "lift doors clear on every floor (%d bad, %d of %d out of order)" % [bad, broken, all])
## 좀비가 계단으로 쫓아오고, 계단 앞을 막으면 안전해요
## 나무와 나무 사이, 나무와 집 사이를 지나가요
func gaps(m) -> void:
	var p = m.player; var w = m.world; var o := yard(m, 9, 9); m.set_process(false)
	for z in m.zombies.get_children(): z.free()
	p.god = true
	var go := func(from: Vector2, d: Vector2i, secs: float) -> Array:
		p.position = from; p._pace = Vector2.ZERO; p.edging = false; p._edge_t = 0.0; await wait(0.1)
		for k in keys_to(d): hold(k, true)
		var edged := 0.0; var t := 0.0; var last: Vector2 = p.position; var still := 0.0; var clear := true
		while t < secs:
			await process_frame; var dt: float = root.get_process_delta_time(); t += dt
			if p.edging: edged += dt
			still = still + dt if p.position.distance_to(last) < 0.05 else 0.0
			last = p.position
			for dy in range(-1, 2): for dx in range(-1, 2):
				var c: Vector2i = w.cell_of(last) + Vector2i(dx, dy)
				if w.tile_at(c) == "t" and last.distance_to(w.center_of(c)) < 8.0 + 6.5: clear = false
		for k in keys_to(d): hold(k, false)
		await wait(0.1)
		return [p.position - from, edged, clear]
	# 한 줄로 늘어선 나무들
	for x in 9: w.set_tile(o + Vector2i(x, 4), "t")
	var r: Array = await go.call(w.center_of(o + Vector2i(4, 2)) + Vector2(24, 0), Vector2i.DOWN, 2.2)
	ok(r[0].y > 96.0 and r[1] > 0.15 and r[2], "between two trees %s, sideways %.2f s" % [r[0].round(), r[1]])
	r = await go.call(w.center_of(o + Vector2i(4, 2)), Vector2i.DOWN, 2.4)
	ok(r[0].y > 96.0 and r[2], "round a trunk dead ahead %s" % r[0].round())
	r = await go.call(w.center_of(o + Vector2i(1, 2)), Vector2i.RIGHT, 1.0)
	ok(r[0].x > 110.0 and r[1] == 0.0, "open ground stays quick %s" % r[0].round())
	# 좀비도 그 사이로 따라와요
	p.position = w.center_of(o + Vector2i(4, 7))
	var z = m.make_zombie_at(w.center_of(o + Vector2i(4, 1))); z.kind = "normal"; z.state = Zombie.State.CHASE
	var t := 0.0
	while z.position.distance_to(p.position) > 44.0 and t < 9.0: z.alert(p.position); z.state = Zombie.State.CHASE; z.target = p.position; await wait(0.1); t += 0.1
	ok(z.position.distance_to(p.position) <= 44.0 and t < 7.0, "zombie came through in %.1f s, %d away" % [t, z.position.distance_to(p.position)])
	z.free()
	# 나무 바로 옆에 붙어 서도 닿아요
	p.position = w.center_of(o + Vector2i(4, 4)) + Vector2(23, 0)
	z = m.make_zombie_at(w.center_of(o + Vector2i(2, 1))); t = 0.0
	while z.position.distance_to(p.position) > 44.0 and t < 7.0: z.alert(p.position); z.state = Zombie.State.CHASE; z.target = p.position; await wait(0.1); t += 0.1
	ok(z.position.distance_to(p.position) <= 44.0, "no hiding beside a trunk")
	z.free()
	# 나무와 벽 사이는 모로 서서
	for x in 9: w.set_tile(o + Vector2i(x, 4), "," if x == 4 else "#")
	w.set_tile(o + Vector2i(4, 4), "t")
	r = await go.call(w.center_of(o + Vector2i(4, 2)) + Vector2(-15, 0), Vector2i.DOWN, 3.4)
	ok(r[0].y > 96.0 and r[1] > 0.3 and r[2], "between a trunk and a wall %s, sideways %.2f s" % [r[0].round(), r[1]])
	r = await go.call(w.center_of(o + Vector2i(1, 2)), Vector2i.DOWN, 1.4)
	ok(r[0].y < 70.0 and r[1] == 0.0, "a wall is still a wall %s" % r[0].round())
	# 나무로 둘러싼 자리는 안전하지 않아요
	for y in range(5, 9): for x in 9: w.set_tile(o + Vector2i(x, y), ",")
	for y in range(5, 8): for x in range(2, 5): if x != 3 or y != 6: w.set_tile(o + Vector2i(x, y), "t")
	w._rezone(o + Vector2i(3, 6)); ok(w.zone_of(o + Vector2i(3, 6)) < 0, "a ring of trees is no shelter")
## 칠 때는 발을 멈추고, 뒤질 때는 무릎을 꿇어요
func moves(m) -> void:
	for z in m.zombies.get_children(): z.free()
	m.set_process(false); var c := yard(m, 10, 8); var p = m.player; var w = m.world; p.position = w.center_of(c + Vector2i(4, 4)); p.stamina = 100.0
	p.weapons = {"club": 900, "spear": 900}; p.equipped = "club"; await wait(0.2)
	hold(KEY_D, true); await wait(0.3); var v0: float = p._pace.length(); ok(p.moving and v0 > 100.0, "walking"); p.attack(Vector2.RIGHT); var at: Vector2 = p.position; await wait(0.16)
	ok(p.swinging() and p.position.distance_to(at) < 6.0 and not p.moving, "stands still while swinging (%.1f)" % p.position.distance_to(at)); await wait(0.5); ok(p.position.distance_to(at) > 20.0, "and walks on"); hold(KEY_D, false); await wait(0.3)
	p.equipped = "spear"; at = p.position
	for i in 12: p._act_cooldown = 0.0; p.stamina = 100.0; p.attack(Vector2.RIGHT); await wait(0.05)
	ok(p.position == at, "twelve thrusts and not a step forward"); await wait(0.5)
	w.drop_loot(w.cell_of(p.position), 0, {"scrap": 1}); hold(KEY_F, true); await wait(0.5)
	ok(p.stoop == "kneel" and p.stoop_t >= 1.0 and p.search_progress > 0.0, "kneels to search"); var part: float = p.stoop_part(); await wait(0.2); ok(p.stoop_part() != part, "hands at work"); hold(KEY_F, false); await wait(0.5); ok(p.stoop == "", "and gets up")
	if Art.ready():
		for who in ["human", "woman", "pack", "hat", "hathelm", "hatwide", "hatknit", "hatpeak", "hattall", "beardl"] + Folk.MOPS["human"] + Folk.MOPS["woman"]:
			for pose in ["kneel", "rummage"]: for i in 16:
				var f: Array = Art.frame(who, Vector2.from_angle(i * TAU / 16.0), 0.0, false, false, pose, 0.45, 0.0); if f[0] != pose or Art.layers(who, f[0], f[1]).is_empty() and who != "beardl": ok(false, "%s %s %d" % [who, pose, i])
		for id in Gear.BRIMS.values(): for anim in Art._people["hat"]: if not anim.begins_with("legs") and not Art._people[id].has(anim): ok(false, "%s %s" % [id, anim])
		ok(true, "every layer kneels")
## 집으로 숨고 문을 닫아도, 쫓아오던 놈은 그 문을 두드려요
func knock(m) -> void:
	var p = m.player; var w = m.world; var c := Vector2i(-1, -1); var d := Vector2i.ZERO
	for z in m.zombies.get_children(): z.free()
	m.set_process(false)
	for id in w.buildings:
		var r: Rect2i = Buildings.rect_of(w.buildings[id])
		if c.x >= 0 or not w.buildings[id]["type"] in ["house", "lodge"]: continue
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
			var q := Vector2i(x, y); var k := Sector.leaf_of(w.edge_of(q))
			if c.x < 0 and w.tile_at(q) in ["d", "o"] and k >= 0 and w.building_at(q + WorldMap.DIRS[k]) != id and w.is_open(q + WorldMap.DIRS[k]) and [2, 3, 4, 5].all(func(n: int) -> bool: return w.is_open(q + WorldMap.DIRS[k] * n) and w.walkable(q + WorldMap.DIRS[k] * n, 0)): c = q; d = WorldMap.DIRS[k]
	ok(c.x >= 0, "a front door %s %s" % [c, d]); if c.x < 0: return
	if w.tile_at(c) == "o": w.toggle_door(c)
	var door: Vector2i = c; p.set_process(false); p.position = w.center_of(c); var out: Vector2 = w.center_of(c + d)
	var chase := func(n: int) -> Array:
		var all := []
		for i in n:
			var z = m.make_zombie_at(out + Vector2(d) * (30.0 + 34.0 * i)); z.state = Zombie.State.CHASE; z.target = out; z._lost = Zombie.LOSE_TIME - 0.2; all.append(z)
		return all
	var z = chase.call(1)[0]; var t := 0.0; w.door_hp.erase(door); var first := -1.0
	while t < 20.0 and w.tile_at(door) == "d":
		p.health = 100.0; await wait(0.1); t += 0.1
		if first < 0.0 and z.bashing: first = t
	ok(first > 0.0 and first < 4.0, "knocks after %.1f s" % first); ok(w.tile_at(door) != "d" and t - first > 5.0 and t - first < 16.0, "the door held %.1f s" % (t - first))
	t = 0.0
	while t < 6.0 and not w.building_at(w.cell_of(z.position)) >= 0: p.health = 100.0; await wait(0.1); t += 0.1
	ok(w.building_at(w.cell_of(z.position)) >= 0, "and it came in"); z.free()
	# 옆에서 어슬렁거리던 놈도 같이
	w.broken_doors.erase(door); w.door_hp.erase(door)
	if w.tile_at(door) != "d": w.toggle_door(door)
	ok(w.tile_at(door) == "d", "shut again"); p.health = 100.0; z = chase.call(1)[0]; var idle = m.make_zombie_at(out + Vector2(d) * 90.0 + Vector2(d.y, d.x) * 50.0); idle._start_wander(); t = 0.0
	while t < 9.0 and idle._siege != door: p.health = 100.0; w.door_hp.erase(door); await wait(0.1); t += 0.1
	ok(idle._siege == door, "others join in"); z.free(); idle.free()
	# 안에서 난 소리
	w.door_hp.erase(door); z = m.make_zombie_at(out + Vector2(d) * 120.0); z._start_wander(); w.make_noise(p.position, 400.0); t = 0.0
	while t < 9.0 and not z.bashing: p.health = 100.0; await wait(0.1); t += 0.1
	ok(z.bashing, "a noise inside brings it to the door"); z._give_up = 0.0; await wait(0.3); ok(z._siege == Vector2i(-1, -1) or z._siege == Zombie.NO_CELL, "and it tires of it"); z.free()
	# 문을 닫고 자도 찾아와요
	var s = m.sleep; p.asleep = true; p.in_safe_zone = true; m.cycle.is_night = true; m.cycle.heat = 60.0; var mild: float = s.exposed(); ok(mild > 0.1 and mild < 1.0, "a shut door is only a door %.2f" % mild)
	z = m.make_zombie_at(out + Vector2(d) * 200.0); z._start_wander(); var hours := 0
	while z.state == Zombie.State.WANDER and hours < 900: s._hour = 0.0; s._prowl(1.0); hours += 1
	ok(z.state == Zombie.State.INVESTIGATE, "comes in the night after %d tries" % hours); p.asleep = false
func stairchase(m) -> void:
	var p = m.player; var w = m.world; var fl = w.floors
	for z in m.zombies.get_children(): z.queue_free()
	await process_frame
	var id := tower(m, 3); var b = w.buildings[id]
	p.position = w.center_of(fl.landing(Buildings.stair_up(b, 0), 0))
	var z = m.make_zombie_at(p.position + Vector2(40, 40)); 
	z.state = Zombie.State.CHASE; z.target = p.position; p.health = 100.0
	p.set_process(false); ok(take(p, w, Buildings.stair_up(b, 0)), "go up")
	for o in m.zombies.get_children(): if o != z: o.queue_free()
	ok(fl.now == 1 and not z.visible and z.level < 0, "zombie left behind for now")
	var t := 0.0
	while not z.visible and t < 6.0: p.health = 100.0; await wait(0.1); t += 0.1
	ok(z.visible and z.floor_at == 1 and fl.has(w.cell_of(z.position)) and t > 0.5, "followed up in %.1f s" % t)
	# 바깥의 좀비가 소리를 듣고 문으로 들어와요
	z.queue_free(); await process_frame
	var out: Vector2i = fl._ways[0]
	z = m.make_zombie_at(w.center_of(out)); z.alert(p.position); z.state = Zombie.State.CHASE; z.target = p.position
	t = 0.0
	while not fl.has(w.cell_of(z.position)) and t < 16.0: p.health = 100.0; z.alert(p.position); await wait(0.1); t += 0.1
	ok(fl.has(w.cell_of(z.position)) and z.floor_at == 1, "came in from the street in %.1f s" % t)
	# 옥상까지
	p.health = 100.0; z.position = p.position + Vector2(30, 0) if w.can_stand(p.position + Vector2(30, 0), 10.0, 0) else z.position
	z.state = Zombie.State.CHASE; z.target = p.position
	var top: int = b["roof"]
	for k in range(1, top): take(p, w, Buildings.stair_up(b, k))
	for o in m.zombies.get_children(): if o != z: o.queue_free()
	ok(p.level == top, "on roof")
	t = 0.0
	while z.level != top and t < 20.0: p.health = 100.0; await wait(0.1); t += 0.1
	ok(z.level == top and w.can_stand(z.position, 10.0, top), "zombie reached the roof in %.1f s" % t)
	z.queue_free(); await process_frame
	# 계단 앞 막기
	take(p, w, Buildings.stair_up(b, top - 1)); fl.go(id, 1); p.level = 0; p.lift = 0.0
	for o in m.zombies.get_children(): o.queue_free()
	var way: Vector2i = Buildings.stair_down(b, 1); var up: Vector2i = Buildings.stair_up(b, 1)
	p.position = w.center_of(way + Vector2i(1, 1))
	for s in [way, up]:
		for d in WorldMap.DIRS: if w.walkable(s + d, 0): w.place_barricade(s + d)
	ok(w.zone_of(w.cell_of(p.position)) >= 0 and w.is_base(w.cell_of(p.position)), "blocked stairs make a safe floor")
	z = m.make_zombie_at(p.position); z.floor_at = 0; fl.climb(z, 0.1)
	p.planks = 20; p.scrap = 9; p.facing = Vector2i.DOWN; p.build_index = 2; var had: int = w.facilities.size(); p.try_build(); ok(w.facilities.size() == had, "no workbench upstairs")
	var wall: Array = w.zone_barricades(w.zone_of(w.cell_of(p.position)))
	await wait(0.6); ok(not z.visible and wall.any(func(c): return w.tile_at(c) == "B" and w.barricade_hp[c] < 100.0), "zombie bangs on the barricade")
	fl.go(id, 0); ok(w.zone_of(way) == -1, "ground is not that zone")
## 옥상 사이 널빤지 다리
func bridge(m) -> void:
	var p = m.player; var w = m.world
	for z in m.zombies.get_children(): z.queue_free()
	p.set_process(false)
	var c := Vector2i(-1, -1); var dir := Vector2i.ZERO; var gap: Array[Vector2i] = []
	for id in w.buildings:
		var b = w.buildings[id]
		for y in range(b["y"], b["y"] + b["h"]): for x in range(b["x"], b["x"] + b["w"]): for d in WorldMap.DIRS:
			if c.x >= 0: continue
			var s: Array[Vector2i] = w.bridge_spot(Vector2i(x, y), d, b["roof"], 3)
			if s.size() == 2 and b["roof"] >= 2: c = Vector2i(x, y); dir = d; gap = s
	ok(c.x >= 0, "found a gap")
	var lv: int = w.roof_of(c); var over: Vector2i = c + dir * 3
	p.position = w.center_of(c); p.level = lv; p.lift = w.lift_of(lv); p.facing = dir; p.roof_index = 0
	ok(p._find_action().get("kind", "") == "", "no jump across")
	p.planks = 3; p.try_build(); ok(w.bridges.is_empty() and p.planks == 3, "not enough planks")
	p.planks = 5; p.try_build(); ok(w.bridges.size() == 2 and p.planks == 1, "built")
	for i in 4: ok(w.can_stand(w.center_of(c + dir * i), 10.0, lv), "step %d" % i)
	ok(not w.walkable(gap[0] + Vector2i(dir.y, dir.x), lv) or w.roof_of(gap[0] + Vector2i(dir.y, dir.x)) == lv, "nothing beside the bridge")
	ok(w.next_step(w.center_of(c), w.center_of(over), lv) == w.center_of(gap[0]), "zombies can cross")
	p.position = w.center_of(gap[0]); ok(SaveGame.write(m), "save"); w.bridges.clear(); ok(SaveGame.read(m) and w.bridges.size() == 2 and p.level == lv and p.position == w.center_of(gap[0]), "bridge saved")
	p.position = w.center_of(c); p.facing = dir
	var z = m.make_zombie_at(w.center_of(gap[0])); z.level = lv; z.lift = p.lift
	p.dismantle(); ok(w.bridges.is_empty() and p.planks == 5 and (z.health < 100.0 or z.is_queued_for_deletion()) and z.level == 0, "taken up, zombie falls")
	# 배관을 탈 줄 알면 낮은 옥상 끝에서 Space로 다치지 않고 내려와요
	for id in w.buildings:
		var b = w.buildings[id]
		var e := Vector2i(b["x"], b["y"] + 2)
		if b["roof"] == 1 and w.surface_of(e + Vector2i.LEFT) == 0:
			p.position = w.center_of(e); p.level = 1; p.lift = 1.0; p.facing = Vector2i.LEFT; p.wounds = {}; p.health = 100.0; p.skills = {"pipe": true}
			p.try_action(); finish(p); ok(p.level == 0 and p.health == 100.0, "down the pipe"); break
## 날씨: 언제 오는지, 소리와 시야, 젖고 마르기, 배경 소리
func weather(m) -> void:
	var p = m.player; var w = m.world
	var DAY := DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	var wet := 0.0; var most := 0.0; var jump := 0.0; var last := 0.0
	for i in 40000:   # 50일을 9초마다
		var r := Weather.rain_at(i * 9.0, 777)
		if r > 0.05: wet += 1.0
		most = maxf(most, r); jump = maxf(jump, absf(r - last)); last = r
	ok(wet / 40000.0 > 0.06 and wet / 40000.0 < 0.3, "rains %.1f%% of the time" % (wet / 400.0))
	ok(most > 0.75 and most <= 1.0 and jump < 0.12, "from drizzle to storm %.2f, no jumps %.3f" % [most, jump])
	var dry := true
	for i in 360: dry = dry and Weather.rain_at(i * 10.0, i) == 0.0
	ok(dry, "first day is dry")
	p.set_process(false); m.cycle.set_process(false); m.weather.set_process(false)
	for z in m.zombies.get_children(): z.queue_free()
	await wait(0.1)
	var c := yard(m, 12, 1); p.position = w.center_of(c); w.darkness = 0.0; w.fog = 0.0; w.season = 0
	var z = m.make_zombie_at(w.center_of(c + Vector2i(4, 0))); z.set_process(false)   # 192 떨어진 곳
	z._stats = z._stats.duplicate(); z._stats["sight"] = 1.0      # 놈마다 눈이 달라서 보통 눈으로 맞춰요
	w.rain = 1.0; w.din = Weather.din_of(1.0, false, 0.0)
	w.make_noise(p.position, 230.0); ok(z.state == Zombie.State.WANDER, "rain drowns my running")
	w.make_noise(p.position, 700.0); ok(z.state == Zombie.State.INVESTIGATE, "but not a gunshot")
	z.state = Zombie.State.WANDER; w.din = 0.0
	w.make_noise(p.position, 230.0); ok(z.state == Zombie.State.INVESTIGATE, "dry: running is heard")
	ok(Weather.din_of(1.0, true, 0.0) < 0.25 and Weather.din_of(0.8, false, 1.0) > 0.7, "snow is soft, thunder is loud")
	z.position = p.position + Vector2(230, 0); ok(not z._can_see(230.0), "rain hides me")
	w.rain = 0.0; ok(z._can_see(230.0), "clear: seen")
	# 젖고 마르기
	w.rain = 1.0; ok(not p.sheltered(), "outside")
	for i in 200: p._update_wet(1.0)
	ok(p.wet > 40.0 and p.moods().any(func(x): return x[0] == "wet"), "soaked %.0f" % p.wet)
	var coat: float = p.wet; p.wet = 0.0; p.give_armor("raincoat"); p._put_on("body", "raincoat"); p.refresh_perks()
	for i in 200: p._update_wet(1.0)
	ok(p.wet < coat * 0.3, "raincoat keeps dry %.0f" % p.wet)
	p.wet = 0.0; w.rain = 0.2
	for i in 5000: p._update_wet(1.0)
	ok(p.wet < 40.0, "drizzle only dampens %.0f" % p.wet)
	var d: Dictionary = p.to_save(); p.wet = 0.0; p.from_save(d); ok(p.wet > 20.0, "wet saved")
	m._wake_at_home(); ok(p.sheltered(), "home has a roof")
	ok(m._roof_over_me().has_point(w.cell_of(p.position)), "no rain in my room")
	w.rain = 1.0; var was: float = p.wet
	for i in 100: p._update_wet(1.0)
	ok(p.wet < was, "dries inside")
	# 배경 소리
	ok(Ambience.LOOPS.all(func(id): return m.ambience._loops[id].stream != null and m.ambience._loops[id].stream.loop), "loops are there")
	var a = m.ambience
	ok(a.mix(false, false)["rain"] > a.mix(true, true)["rain"] * 3.0 and a.mix(true, true)["roof"] > 0.5, "rain outside, patter inside")
	w.rain = 0.0; w.darkness = 1.0; w.season = 1; a._calm = 1.0; ok(a.mix(false, false)["bugs"] > 0.8, "summer night bugs")
	p.position = w.center_of(c); w.din = 0.0; w.make_noise(p.position, 200.0); ok(a.mix(false, false)["bugs"] == 0.0, "noise hushes them")
	for i in 14: m.make_zombie_at(p.position + Vector2(900 + i * 10, 0)).set_process(false)
	a._listen(); ok(a._crowd > 0.2 and not a._voices.is_empty(), "crowd is heard %.2f" % a._crowd)
	m.weather.strike(0.0); ok(m.weather.flash > 0.9, "lightning")
	m.weather.set_process(true); await wait(0.8); ok(w.din > 0.5, "thunder covers noise %.2f" % w.din)
## 시작 마을의 집에서 침대 옆에 서요. 돌려주는 값 = 침대 칸
func _bedside(m) -> Vector2i:
	m._wake_at_home(); m._follow(); m.set_process(false)
	for z in m.zombies.get_children(): z.queue_free()
	await wait(0.3)
	for dir in WorldMap.DIRS:
		var at: Vector2i = m.world.cell_of(m.player.position) + dir
		if Sleep.BEDS.has(m.world.furniture.get(at, {}).get("type", "")): return at
	return Vector2i(-1, -1)
## 밤새 푹 자면: 시간, 몸, 거점의 기계
func night(m) -> void:
	var p = m.player; var w = m.world; var s = m.sleep
	var bed: Vector2i = await _bedside(m)
	p.tired = 88.0; p.hunger = 20.0
	m.cycle.clock = DayCycle.DAY_LEN + 300.0; m.cycle.is_night = true; m.cycle._next_wave = DayCycle.DAY_LEN + 420.0; m.cycle.heat = 0.0
	p.stash_scrap = 40; p.stash_parts = 0
	var c := yard(m, 4, 1); w.place_facility(c, "W"); w.place_facility(c + Vector2i(2, 0), "G"); w.facilities[c + Vector2i(2, 0)].merge({"on": true, "gas": 5.0, "timer": 1e9}, true)
	ok(s.lie_down(bed) == "" and p.asleep and not p.has_light(), "asleep, torch out")
	ok(p.is_busy() and not m.can_save(), "no saving in bed")
	# 발전기가 도니까 소음이 쌓여요. 운에 맡기지 않게 지워 가며 재요
	var t0 := Time.get_ticks_msec(); var day: int = m.cycle.day
	while p.asleep and Time.get_ticks_msec() - t0 < 32000:
		m.cycle.heat = 0.0; await process_frame
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	ok(m.cycle.day == day + 1 and m.cycle.clock < 300.0 and not p.asleep and secs < 30.0, "slept till dawn in %.0fs" % secs)
	ok(p.tired < 5.0 and p.hunger > 25.0 and p.hunger < 60.0 and w.rush == 1.0, "rested %.0f, hungry %.0f" % [p.tired, p.hunger])
	ok(p.stash_parts > 10, "workbench ran all night: %d" % p.stash_parts)
	ok(m.goals.done.has("sleep"), "goal done")
## 잠: 졸음, 못 자는 때, 깨우는 것들
func asleep(m) -> void:
	var p = m.player; var w = m.world; var s = m.sleep
	var bed: Vector2i = await _bedside(m)
	ok(bed.x >= 0 and p.near_bed == bed, "bed next to me")
	p.tired = 0.0; var full: float = p.max_stamina(); p.set_process(false)
	for i in 3600: p._update_body(1.0)
	ok(p.tired > 35.0 and p.tired < 55.0, "tired after a day %.0f" % p.tired)
	for i in 3600: p._update_body(1.0)
	ok(p.tired > 80.0 and p.max_stamina() < full * 0.9 and p.moods().any(func(x): return x[0] == "tired"), "worn out after a sleepless night %.0f" % p.tired)
	p.hunger = 20.0; p.set_process(true)
	# 못 자는 때
	p.tired = 5.0; ok(s.lie_down(bed) != "" and not p.asleep, "not sleepy by day")
	p.tired = 70.0; p.wounds = {"head": {"kind": "cut", "sev": 20.0, "bleed": 0.2, "band": false}}; ok(s.lie_down(bed) != "", "not while bleeding"); p.wounds = {}
	var z = m.make_zombie_at(p.position + Vector2(400, 0)); z.set_process(false); z.state = Zombie.State.CHASE
	ok(s.lie_down(bed) != "", "not while hunted"); z.queue_free(); await wait(0.05)
	m.cycle.clock = DayCycle.DAY_LEN + 300.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	# 조용하면 지나가고 시끄러웠으면 찾아와요
	ok(not s.passes_by(), "awake: raids come")
	p.tired = 60.0; var hits := [0, 0]
	for loud in 2:
		m.cycle.heat = 100.0 * loud
		for i in 200:
			p.asleep = true
			if not s.passes_by(): hits[loud] += 1
	ok(hits[0] == 0 and hits[1] > 70 and hits[1] < 150, "quiet nights are safe: %s" % [hits])
	p.asleep = false; m.cycle.heat = 0.0
	# 깨우는 것들
	ok(s.lie_down(bed) == "", "again"); await wait(1.0)
	var c := yard(m, 4, 1); w.place_facility(c, "G"); w.make_noise(w.center_of(c), 5000.0); ok(p.asleep, "used to the generator")
	w.make_noise(p.position + Vector2(150, 0), 170.0); ok(not p.asleep, "banging wakes me")
	s.lie_down(bed); await wait(0.5); p.hurt(5.0, "chest"); await wait(0.1); ok(not p.asleep, "pain wakes me"); p.wounds = {}
	s.lie_down(bed); z = m.make_zombie_at(p.position + Vector2(600, 0)); z.set_process(false); z.state = Zombie.State.INVESTIGATE; await wait(2.0)
	ok(p.asleep and w.rush == 1.0, "time slows while something prowls")
	z.position = p.position + Vector2(150, 0); await wait(0.1); ok(not p.asleep, "wakes when it is close")
	# 문을 열어 두면 떠돌던 놈이 찾아와요
	z.state = Zombie.State.WANDER; z.position = p.position + Vector2(900, 0)
	for i in 400: s._hour = 0.0; s._prowl(1.0)
	ok(z.state == Zombie.State.INVESTIGATE, "open door invites them")
	p.tired = 97.0; var d: Dictionary = p.to_save(); p.tired = 0.0; p.from_save(d); ok(p.tired == 97.0, "saved")
	s._nod = 0.0; await wait(0.4); ok(s.lids > 0.3, "eyelids droop %.2f" % s.lids)
