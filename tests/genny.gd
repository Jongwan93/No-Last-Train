extends SceneTree
## 휴대용 발전기: 들고 놓기, 기름과 시동, 전기가 닿는 데, 짐칸, 저장, 비운 동안, 배기가스 (power.gd)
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
	m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	return m
func run() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	var m := boot(); await wait(0.4); calm(m)
	await call(part, m)
	print("DONE ", part, " FAILS ", fails)
	quit(fails)
## 도시의 전기가 끊긴 뒤, 좀비 없이
func calm(m) -> void:
	m.cycle.set_process(false); m.world.mains = false; m.world.darkness = 0.0; m.world.rain = 0.0
	for z in m.zombies.get_children(): z.queue_free()
## 하던 일을 끝까지
func work(p) -> void:
	if not p._chore.is_empty(): p.moving = false; p._chore["t"] = p._chore["need"]; p._chore["hp"] = 0.0
	await wait(0.15)
## far칸 안에 집이 있는 밖의 빈 칸 [자리, 집 번호]. gap = 집에서 떨어진 칸
func by_house(m, near: float, far: float) -> Array:
	var w = m.world
	for r in range(2, 60):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var c: Vector2i = w.start_cell + Vector2i(dx, dy)
				if not w.is_open(c) or not w.is_open(c + Vector2i.LEFT) or w.things_on(c) or w.barred(c, Vector2i.LEFT): continue
				for id in w.buildings:
					var b: Rect2i = Buildings.rect_of(w.buildings[id]); var d := Power.gap(Rect2(b), c)
					if b.get_area() < Power.WIDE and d >= near and d < far: return [c, id]
	return [Vector2i(-1, -1), -1]
## 발전기 옆에 서요
func stand(m, c: Vector2i) -> void:
	var p = m.player; p.position = m.world.center_of(c + Vector2i.LEFT); p.facing = Vector2i.RIGHT; p.look = Vector2.RIGHT; await wait(0.2)
func put(m, c: Vector2i, gas: float, wear := 1.0) -> Dictionary:
	ok(m.world.place_facility(c, "G"), "placed"); var f: Dictionary = m.world.facilities[c]; f["gas"] = gas; f["wear"] = wear
	return f

func carry(m) -> void:
	var p = m.player; var w = m.world; var c: Vector2i = by_house(m, 1.0, 9.0)[0]; ok(c.x >= 0, "a yard by a house")
	p.add_item("genny", 1); ok(p.hauling.get("type", "") == "genny" and p.get_item("genny") == 0, "both arms, not the bag")
	await stand(m, c); ok(Movers.can_put(p) and p.hint.contains("내려놓기"), "hint: " + p.hint)
	p.unload_arms(); await wait(0.2); ok(w.facilities.get(c, {}).get("type", "") == "G" and p.hauling.is_empty(), "set down outside any safe zone")
	var f: Dictionary = w.facilities[c]; ok(f["gas"] == Power.TANK and not f["on"], "fuel kept, engine off"); f["gas"] = 0.0
	ok(p.near_kind == "G" and p.hint.contains("살피기"), "hint: " + p.hint)
	var ask := Power.GenAsk.new(c); m.open_ask(ask); ok(ask.alive() and ask.text().contains("말랐다") and ask.text().contains("건물"), ask.text().replace("\n", " / "))
	var said: Array = []; p.message.connect(func(t): said.append(t))
	ask.start(); await work(p); ok(not f["on"] and said[-1].contains("기름"), "dry: %s" % said[-1])
	p.fuel = 0; ok(ask.pour() == "연료통이 없다", "no can"); p.fuel = 2; ask.pour(); await work(p); ok(p.fuel == 1 and is_equal_approx(f["gas"], 1.0), "one can in")
	ask.drain(); await work(p); ok(p.fuel == 2 and f["gas"] < 0.01, "and out again"); ask.pour(); await work(p)
	ask.start(); await work(p); ok(f["on"] and w.grid.has(c), "running"); ok(ask.acts().size() == 1, "only the off switch while it runs")
	Movers.lift(p); ok(p._chore.is_empty() and w.facilities.has(c), "cannot lift it while it runs"); ask.stop(); await wait(0.1); ok(not f["on"] and w.grid.is_empty(), "off")
	f["wear"] = 0.0; ask.start(); await work(p); ok(not f["on"], "seized"); p.parts = 2; ask.fix(); await work(p); ok(is_equal_approx(f["wear"], 0.35) and p.parts == 0, "mended with two parts")
	var gas: float = f["gas"]; Movers.lift(p); await work(p); ok(not w.facilities.has(c) and is_equal_approx(p.hauling["gas"], gas) and w.is_open(c), "lifted with its fuel")
	# 짐칸에 싣고 내리기
	for v in m.vehicles.get_children(): v.free()
	var v = m._make_vehicle({"id": "g1", "kind": "car", "x": p.position.x, "y": p.position.y + 60, "dir": 0.0, "fuel": 9.0, "hp": 100.0, "keyed": true}); await wait(0.2)
	ok(p.near_vehicle == v and p.hint.contains("싣기"), "hint: " + p.hint); p.unload_arms(); ok(v.cargo.get("genny", 0) == 1 and p.hauling.is_empty() and v.room_for("genny") == 0, "in the trunk, one at most")
	v.from_record(JSON.parse_string(JSON.stringify(v.to_record()))); await wait(0.1)
	var pages: Array = p.trunk_pages(v); var at := -1
	for i in pages.size(): if pages[i].has("genny"): at = i
	ok(at > 0, "listed in the trunk"); p.trunk_key(v, 0, true, true, at); ok(v.cargo.has("genny"), "not swept into the bag")
	print(p.trunk_key(v, pages[at].find("genny") + 1, true, false, at)); ok(p.hauling.get("type", "") == "genny" and not v.cargo.has("genny") and absf(p.hauling["gas"] - gas) < 0.02 and absf(p.hauling["wear"] - 0.35) < 0.02, "taken out as it went in")

func reach(m) -> void:
	var p = m.player; var w = m.world; var got := by_house(m, 5.0, 9.0); var c: Vector2i = got[0]; ok(c.x >= 0, "a yard"); await stand(m, c)
	var r: Rect2i = Buildings.rect_of(w.buildings[got[1]]); var far: Vector2i = r.position; var rev: int = w.grid_rev
	if Vector2(r.end - Vector2i.ONE - c).length() > Vector2(far - c).length(): far = r.end - Vector2i.ONE
	ok(not w.power_at(far), "dark before"); var f := put(m, c, 3.0); await wait(0.1); ok(not w.power_at(far), "off: still dark"); f["on"] = true; await wait(0.15)
	ok(w.power_at(far) and w.grid_rev > rev, "the whole house gets power"); ok(w.power_at(c + Vector2i(0, 15)) and not w.power_at(c + Vector2i(0, 90)), "but not the whole town")
	# 창문과 방의 불
	var lit := 0; var dark := 0
	for x in r.size.x: for k in 3: lit += int(m.view._glass(r.position + Vector2i(x, 0), x * 7 + k, k, k) == 3)
	f["on"] = false; await wait(0.15)
	for x in r.size.x: for k in 3: dark += int(m.view._glass(r.position + Vector2i(x, 0), x * 7 + k, k, k) == 3)
	ok(lit > dark, "windows lit %d, dark %d" % [lit, dark]); var room := Vector2i(-1, -1)
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if room.x < 0 and w.is_indoor(Vector2i(x, y)) and w.walkable(Vector2i(x, y), 0): room = Vector2i(x, y)
	w.darkness = 1.0; p.position = w.center_of(room); await wait(0.2); ok(m._lit_rooms().is_empty(), "rooms dark"); f["on"] = true; await wait(0.2); ok(not m._lit_rooms().is_empty() and m.room_lamps[0].enabled, "rooms lit: %d" % m._lit_rooms().size())
	# 시설과 닿는 거리
	var e := Vector2i(-1, -1); var out := Vector2i(-1, -1)
	for i in range(3, 40): for q: Vector2i in [c + Vector2i(0, i), c + Vector2i(0, -i), c + Vector2i(i, 0), c + Vector2i(-i, 0)]:
		if w.is_open(q) and w.building_at(q) < 0:
			if i > 8 and i < 19 and e.x < 0: e = q
			if i > 24 and out.x < 0: out = q
	w.place_facility(e, "E"); w.place_facility(out, "E"); await wait(0.15); ok(w.facilities[e]["powered"] and not w.facilities[out]["powered"], "a fridge in reach runs, one beyond does not")
	var slow := Power.rate(w, c, Power.REACH); w.place_facility(e + Vector2i.UP, "O"); w.place_facility(e + Vector2i.DOWN, "W"); ok(Power.rate(w, c, Power.REACH) > slow, "more plugged in, more fuel: %.2f" % slow)
	# 기름이 떨어지면 멎어요
	f["gas"] = 0.0002; await wait(0.8); ok(not f["on"] and w.grid.is_empty() and not w.facilities[e]["powered"], "out of fuel, everything stops")
	var g := {"gas": 1.0, "wear": 1.0, "on": true}; Power.spend(g, 600.0, 1.0); ok(is_equal_approx(g["gas"], 0.75) and g["on"], "a quarter can in ten minutes"); Power.spend(g, 1e6, 1.0); ok(g["gas"] == 0.0 and not g["on"], "and then dry")

func keep(m) -> void:
	var w = m.world; var c: Vector2i = by_house(m, 5.0, 9.0)[0]; var f := put(m, c, 3.0, 0.7); f["rot"] = 2; f["on"] = true; await wait(0.2)
	m.player.hauling = Power.armful(1.5, 0.4); ok(SaveGame.write(m), "save"); m.queue_free(); await wait(0.3); m = boot(); await wait(0.8); m.cycle.set_process(false); m.world.mains = false
	f = m.world.facilities.get(c, {}); ok(f.get("on", false) and f["gas"] > 2.9 and absf(f["wear"] - 0.7) < 0.01 and f["rot"] == 2, "same after loading: %s" % f); ok(is_equal_approx(float(m.player.hauling["gas"]), 1.5), "the one in my arms too")
	await wait(0.2); ok(m.world.grid.has(c), "still running")
	# 옛 저장의 발전기에는 기름이 조금 들어 있어요. 남의 집 벽 밖에 두어도 내 집이 되지는 않아요
	w = m.world; m.player.hauling = {}; m.player.become("다른 사람", m.player.position); ok(m.player.hauling.is_empty(), "the next one starts with empty arms")
	# 비운 동안: 기름이 있을 때까지만 가공해요
	var b = m.base; var p = m.player; for q in w.facilities.keys(): w.remove_facility(q)
	w.place_facility(c, "G"); var bench: Vector2i = c + Vector2i.LEFT; ok(w.place_facility(bench, "W"), "a bench beside it"); f = w.facilities[c]; f["on"] = true; var speed := Power.rate(w, c, Power.REACH); f["gas"] = 200.0 * speed / Power.CAN
	p.stash_scrap = 500; p.stash_parts = 0; b.shop.grudge = 0.0; b.rng.seed = 5; var keys: Array[Vector2i] = [w.sector_key(c)]; var cells: Array[Vector2i] = [bench]; var r := {}
	b._away_craft(cells, 2000.0, r, true); ok(p.stash_parts >= 9 and p.stash_parts <= 14, "200 seconds of fuel, %d parts" % p.stash_parts); b._away_burn([c, bench] as Array[Vector2i], 2000.0); ok(not f["on"] and f["gas"] == 0.0, "ran dry while I was away"); ok(b._power_secs(bench, 100.0, true) == 0.0, "no more power")

func fumes(m) -> void:
	var p = m.player; var w = m.world; var room := Vector2i(-1, -1); var id := -1
	for b in w.buildings:
		var r: Rect2i = Buildings.rect_of(w.buildings[b])
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
			var q := Vector2i(x, y)
			if room.x < 0 and r.get_area() < 400 and w.walkable(q, 0) and w.walkable(q + Vector2i.LEFT, 0) and w.is_indoor(q) and w.is_indoor(q + Vector2i.LEFT) and w.tile_at(q) == "f" and w.tile_at(q + Vector2i.LEFT) == "f" and not w.barred(q, Vector2i.LEFT): room = q; id = b
	ok(room.x >= 0, "a room"); await stand(m, room); var f := put(m, room, 5.0); await wait(0.1); ok(Power.fumes(w, p) == 0.0, "off: clean air"); f["on"] = true; await wait(0.2); ok(Power.fumes(w, p) == 1.0, "exhaust indoors")
	p.set_process(false); var hp: float = p.health; for i in 20: p.vit._exhaust(1.0)
	ok(p.health == hp, "a while before it hurts"); for i in 60: p.vit._exhaust(1.0)
	ok(p.health < hp and p.vit.gassed > 0.6, "then it does: %.0f → %.0f" % [hp, p.health]); hp = p.health
	p.position = w.center_of(by_house(m, 2.0, 9.0)[0]); ok(Power.fumes(w, p) == 0.0, "fine outside"); for i in 60: p.vit._exhaust(1.0)
	ok(p.vit.gassed == 0.0 and p.health == hp, "clears my head")

## 세상에 놓여 있는 것과 짓기
func found(m) -> void:
	var w = m.world; var p = m.player; var plan: Region = w.plan; var n := {}; var seen := {}; var most := 0
	for i in 260:
		var k: Vector2i = plan.start + Vector2i(i % 20 - 10, i / 20 - 6) if "start" in plan else w.sector_key(w.start_cell) + Vector2i(i % 20 - 10, i / 20 - 6)
		if not plan.has(k): continue
		var kind := plan.kind_at(k); var s := Sector.generate(plan, k); seen[kind] = seen.get(kind, 0) + 1; var got := 0
		for q in s.furniture: got += int(s.furniture[q]["type"] == "genny")
		n[kind] = n.get(kind, 0) + got; most = maxi(most, got)
	var total := 0
	for k in n: total += n[k]
	ok(total >= 3 and total <= 60 and most <= 4, "%d generators in 260 sectors, most %d; by kind %s of %s" % [total, most, n, seen])
	var c: Vector2i = by_house(m, 3.0, 9.0)[0]; await stand(m, c)
	w.set_furniture(c, {"type": "genny", "rot": 1, "items": {}, "searched": true}); await wait(0.2); ok(p.hint.contains("X: 휴대용 발전기 들기"), "hint: " + p.hint)
	ok(Movers.lift(p), "lift"); await work(p); ok(p.hauling.get("type", "") == "genny" and p.hauling.has("gas") and p.hauling["wear"] >= 0.3, "%s" % p.hauling); p.unload_arms(); await wait(0.1); ok(w.facilities.get(c, {}).get("type", "") == "G", "set down and ready")
	w.remove_facility(c); p.parts = 10; p.scrap = 6; p.building = true
	for i in Player.BUILDABLES.size(): if Player.BUILDABLES[i]["id"] == "G": p.build_index = i
	await wait(0.1); p.try_build(); ok(w.facilities.get(c, {}).get("wear", 0.0) == 0.6 and p.parts == 0 and w.facilities[c]["gas"] == 0.0, "home-made: empty and rough")
