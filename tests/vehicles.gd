extends SceneTree
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c: fails += 1
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e)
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
func find(m: Node, id: String) -> Array:
	return m.vehicles.get_children().filter(func(v): return v.id == id)
func run() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	var m := boot()
	await wait(0.5)
	var p = m.player
	var car = null
	for v in m.vehicles.get_children():
		if v.kind == "car" and v.position.distance_to(p.position) < 400: car = v
	ok(car != null, "start car exists")
	for z in m.zombies.get_children(): z.queue_free()
	p.position = m.world.center_of(m.world.cell_of(car.position) + Vector2i(1, 0))
	await wait(0.2)
	ok(p.near_vehicle == car, "near car")
	if part == "repair": await repair(p, car)
	elif part == "repaircap": await repaircap(p, car)
	elif part == "trade": await trade(m, p, car)
	elif part == "trunk": await trunk(m, p, car)
	elif part == "block": await block(m, p, car)
	elif part == "siege": await siege(m, p, car)
	elif part == "roof": await roof(m, p, car)
	elif part == "trunksave": await trunksave(m, p, car)
	elif part == "trunkgear": await trunkgear(m, p, car)
	elif part == "fleet": await fleet(m, p, car)
	else: await save(m, p, car)
	print("DONE ", part, " FAILS ", fails)
	quit(fails)
func repair(p, car) -> void:
	car.hp = 0.0
	p.parts = 2
	key(KEY_T, true); await wait(2.4)
	print(p.hint)
	ok(car.hp == 0.0 and p.parts == 2, "2 parts cannot revive wreck")
	p.parts = 4
	await wait(1.0); print(p.hint); ok(p.repair_progress > 0.2, "progress running")
	key(KEY_T, false); await wait(0.2)
	ok(p.repair_progress == 0.0 and p.parts == 4, "release cancels, no cost")
	print(p.hint)
	key(KEY_T, true); await wait(2.3)
	ok(car.hp == 40.0 and p.parts == 1, "revive costs 3 -> hp %s parts %s" % [car.hp, p.parts])
	await wait(2.0); key(KEY_T, false)
	ok(car.hp == 80.0 and p.parts == 0, "next costs 1 -> hp %s parts %s" % [car.hp, p.parts])
	await wait(0.2); print(p.hint)
func repaircap(p, car) -> void:
	car.hp = 310.0; p.parts = 5
	key(KEY_T, true); await wait(4.6); key(KEY_T, false)
	ok(car.hp == 320.0 and p.parts == 4, "caps at max, stops spending")
	ok(p.use_vehicle() and p.vehicle == car, "can ride repaired car")
func trade(m, p, car) -> void:
	p.money = 100; p.fuel = 0
	var t = m.trader
	p.set_process(false); p.near_trader = true; p.near_kind = "T"; p.near_cell = t.cell
	m.trade_open = true; await process_frame; await process_frame
	var price: int = t.buy_price("fuel")
	var carfuel: float = car.fuel
	key(KEY_C, true); key(KEY_C, false); await wait(0.1)
	ok(p.fuel == 1 and p.money == 100 - price and car.fuel == carfuel, "C buys fuel for %d" % price)
	ok(t.buy_price("fuel") > price, "price rises")
	print(t.menu_text(p))
	p.money = 0
	key(KEY_C, true); key(KEY_C, false); await wait(0.1)
	ok(p.fuel == 1 and p.money == 0, "no money no fuel")
	m.trade_open = false
	var d: Dictionary = t.to_save().duplicate(true); d["buy_mult"].erase("fuel"); t.from_save(d)
	ok(t.buy_price("fuel") > 0, "old trader save loads")
	m.admin.give("part", 10); ok(p.parts >= 10, "dev parts")
func save(m, p, car) -> void:
	car.hp = 300.0; car.repair(); car.fuel = 10.0
	p.fuel = 1; p.refuel()
	ok(car.fuel == 160.0 and p.fuel == 0, "refuel")
	ok(p.vehicle == null and car.used, "touched but never ridden")
	var id: String = car.id
	ok(SaveGame.write(m), "save")
	m.queue_free(); await wait(0.3)
	m = boot(); await wait(0.5)
	var got := find(m, id)
	ok(got.size() == 1, "one copy after load (%d)" % got.size())
	ok(got.size() > 0 and got[0].hp == 320.0 and absf(got[0].fuel - 160.0) < 0.01, "repair and fuel kept")
	var home: Vector2 = m.player.position
	m.player.position = home + Vector2(64 * 48 * 8, 0); await wait(1.5)
	ok(find(m, id).is_empty(), "unloaded when far")
	m.player.position = home; await wait(1.0)
	got = find(m, id)
	ok(got.size() == 1 and got[0].hp == 320.0, "kept after leaving and returning")

func tap(k: int, shift := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = true; e.shift_pressed = shift
	Input.parse_input_event(e)
	key(k, false)
	await wait(0.08)
func clear(p) -> void:
	for i in p.TRUNK_ITEMS: p.add_item(i, -p.get_item(i))
func trunk(m, p, car) -> void:
	clear(p)
	p.scrap = 45; p.fuel = 2; p.food = 3
	var total: float = p.carried_weight()
	print(p.hint)
	await tap(KEY_L); ok(m.trunk_open and p.arrows_taken, "L opens")
	await tap(KEY_2); ok(car.cargo == {"food": 1} and p.food == 2, "load one")
	await tap(KEY_4, true)
	ok(car.cargo.get("scrap") == 39 and p.scrap == 6, "shift loads what fits: %s" % car.cargo)
	ok(car.cargo_weight() <= 80.0, "cap kept %s" % car.cargo_weight())
	await tap(KEY_7); ok(p.fuel == 2 and not car.cargo.has("fuel"), "full refuses fuel")
	ok(absf(p.carried_weight() + car.cargo_weight() - total) < 0.001, "nothing lost")
	print(m.player.trunk_menu_text(car, false))
	await tap(KEY_Q); ok(m.trunk_taking, "Q switches")
	await tap(KEY_4); ok(p.scrap == 7 and car.cargo["scrap"] == 38, "take one")
	await tap(KEY_0); print(p.pack.spill, car.cargo); ok(car.cargo.has("scrap") and p.scrap + car.cargo["scrap"] == 45 and p.scrap > 7 and p.pack.spill == 0, "takes what the bag holds: %d" % p.scrap)
	p.food += car.cargo.get("food", 0); car.cargo.clear(); p.scrap = 0; car.cargo["scrap"] = 5; await tap(KEY_0); ok(car.cargo.is_empty() and p.scrap == 5, "take all"); p.scrap = 45
	await tap(KEY_9); await tap(KEY_1); ok(p.planks == 0 and car.cargo.is_empty(), "empty and unused keys do nothing")
	await tap(KEY_TAB); ok(m.skills_open and not m.trunk_open, "Tab swaps menu")
	await tap(KEY_TAB); await tap(KEY_L); await tap(KEY_E)
	ok(not m.trunk_open and p.vehicle == null, "E closes without boarding")
	await tap(KEY_L); p.position += Vector2(300, 0); await wait(0.1)
	ok(not m.trunk_open and not p.arrows_taken, "walking away closes")
	p.position = car.position + Vector2(48, 0); await wait(0.1)
	await tap(KEY_E); ok(p.vehicle == car, "boarded")
	await tap(KEY_L); ok(m.trunk_open, "opens while seated"); await tap(KEY_1); await tap(KEY_L)
	car.speed = 300.0; await tap(KEY_L); ok(not m.trunk_open, "refuses while moving")
	for k in Vehicle.KINDS:
		ok(Vehicle.KINDS[k]["trunk"] > 0.0, "trunk " + k)
func trunksave(m, p, car) -> void:
	clear(p); p.scrap = 5; p.fuel = 1
	p.trunk_key(car, 0, false, true)
	var want := {"scrap": 5, "fuel": 1}
	ok(car.cargo == want and p.vehicle == null, "loaded, never ridden")
	var old: Dictionary = car.to_record(); old.erase("cargo")
	var v := Vehicle.new(); v.from_record(old); ok(v.cargo.is_empty(), "old record loads"); v.free()
	var id: String = car.id
	ok(SaveGame.write(m), "save")
	m.queue_free(); await wait(0.3)
	m = boot(); await wait(0.5)
	var got := find(m, id)
	ok(got.size() == 1 and got[0].cargo == want, "cargo after load")
	var home: Vector2 = m.player.position
	m.player.position = home + Vector2(64 * 48 * 8, 0); await wait(1.5)
	ok(find(m, id).is_empty(), "unloaded when far")
	m.player.position = home; await wait(1.0)
	got = find(m, id)
	ok(got.size() == 1 and got[0].cargo == want, "cargo after leaving and returning")
	m.player.become("heir", home); ok(got[0].cargo == want, "cargo survives death")

# 빈 맨땅 네모를 찾아요
func yard(m, w: int, h: int) -> Vector2i:
	var o: Vector2i = m.world.start_cell
	for r in range(6, 60):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var good := true
				for y in h:
					for x in w:
						if not m.world.is_open(o + Vector2i(dx + x, dy + y)): good = false; break
					if not good: break
				if good: return o + Vector2i(dx, dy)
	return Vector2i(-1, -1)
func place(car, w, cell: Vector2i, dir: Vector2) -> void:
	car.position = w.center_of(cell); car.heading = dir; car.update_parking()
func block(m, p, car) -> void:
	var w = m.world
	var y := yard(m, 9, 9)
	ok(y.x >= 0, "yard")
	var c := y + Vector2i(4, 4)
	p.position = w.center_of(c); await process_frame
	place(car, w, c, Vector2.RIGHT)
	ok(car._parked.size() == 3 and not w.walkable(c, 0) and not w.is_open(c), "car blocks %s" % [car._parked.size()])
	ok(w.can_stand(p.position, 12.0, 0), "player pushed out of car")
	ok(not w.place_barricade(c), "no barricade inside car")
	p.position = w.center_of(c + Vector2i(0, 1)); p.facing = Vector2i.UP; p.stamina = 100.0
	await wait(0.1); print(p.hint)
	p.try_action(); await wait(0.5)
	ok(w.cell_of(p.position) == c + Vector2i(0, -1), "vault across")
	p.position = w.center_of(c + Vector2i(-2, 0)); p.facing = Vector2i.RIGHT; p.stamina = 100.0
	p.try_action(); await wait(0.9)
	ok(w.cell_of(p.position) == c + Vector2i(2, 0), "vault lengthwise")
	var from: Vector2 = w.center_of(c + Vector2i(0, 2))
	var pos := from; var goal: Vector2 = w.center_of(c + Vector2i(0, -2)); var through := false
	for i in 12:
		pos = w.next_step(pos, goal); through = through or w.parked.has(w.cell_of(pos))
	ok(pos.distance_to(goal) < 1.0 and not through, "zombie path goes round")
	var other = m._make_vehicle({"id": "x1", "kind": "car", "x": w.center_of(c + Vector2i(0, 3)).x, "y": w.center_of(c + Vector2i(0, 3)).y, "dir": -PI / 2, "fuel": 100.0, "hp": 300.0})
	ok(other.fits(other.position) and not other.fits(car.position), "cars collide"); other.queue_free()
	car.hp = 0.0; await wait(0.1); ok(w.walkable(c, 0), "wreck passable")
	car.hp = 50.0; await wait(0.1); ok(not w.walkable(c, 0), "repaired blocks again")
	p.position = w.center_of(c + Vector2i(0, 1)); await wait(0.1)
	ok(p.near_vehicle == car and p.use_vehicle() and w.walkable(c, 0), "boarding frees road")
	ok(p.dismount() and not w.walkable(c, 0) and w.can_stand(p.position, 12.0, 0), "parking blocks again")
	car.queue_free(); await wait(0.1); ok(w.walkable(c, 0) and not w.parked.values().has(car), "removed frees")
	for kind in ["bicycle", "motorcycle"]:
		var b = m._make_vehicle({"id": kind, "kind": kind, "x": w.center_of(c).x, "y": w.center_of(c).y, "dir": 0.0, "fuel": 100.0, "hp": 60.0})
		ok(b._parked.is_empty(), kind + " does not block"); b.queue_free()
	await process_frame
func siege(m, p, car) -> void:
	var w = m.world
	var y := yard(m, 11, 11)
	# 5x5 마당을 바리케이드로 두르고 위쪽 가운데 세 칸만 차로 막아요
	var o := y + Vector2i(3, 3)
	p.position = w.center_of(o + Vector2i(2, 2))
	for i in 5:
		for c in [o + Vector2i(i, 0), o + Vector2i(i, 4), o + Vector2i(0, i), o + Vector2i(4, i)]:
			if c.y == o.y and i >= 1 and i <= 3 and c.x == o.x + i: continue
			w.place_barricade(c)
	place(car, w, o + Vector2i(2, -2), Vector2.RIGHT)
	await wait(0.1); ok(not p.in_safe_zone, "open yard is not safe")
	place(car, w, o + Vector2i(2, 0), Vector2.RIGHT)
	await wait(0.1); ok(p.in_safe_zone and w.is_base(w.cell_of(p.position)), "car seals the yard")
	car.hp = 30.0; car.used = false
	var z = m.make_zombie_at(w.center_of(o + Vector2i(2, -2)))
	z.state = Zombie.State.CHASE; z.target = p.position
	var t := 0.0
	while car.hp > 0.0 and t < 12.0: await wait(0.25); t += 0.25
	ok(car.hp == 0.0 and car.used, "zombie broke the car in %.1fs" % t)
	await wait(0.1); ok(not p.in_safe_zone, "yard open again")
	t = 0.0; var hp: float = p.health
	while p.health >= hp and t < 6.0: await wait(0.25); t += 0.25
	ok(p.health < hp, "zombie gets in")
func roof(m, p, car) -> void:
	var w = m.world
	for lv in [1, 2]:
		var spot := Vector2i(-1, -1)
		for id in w.buildings:
			var b = w.buildings[id]
			var c := Vector2i(b["x"] + b["w"] / 2, b["y"] + b["h"] / 2)
			if w.roof_of(c) == lv and w.roof_of(c + Vector2i(1, 0)) == lv and w.roof_of(c + Vector2i(0, 1)) == lv and w.roof_of(c + Vector2i(-1, 0)) == lv and w.roof_of(c + Vector2i(0, -1)) == lv: spot = c; break
		if spot.x < 0: print("SKIP no roof level ", lv); continue
		var h = m._make_vehicle({"id": "h%d" % lv, "kind": "helicopter", "x": w.center_of(spot).x, "y": w.center_of(spot).y, "dir": 0.0, "fuel": 200.0, "hp": 250.0, "air": true})
		p.prof["heli"] = 3; p.level = 0; h.rider = p; p.vehicle = h; h.used = true
		await wait(0.1); ok(p.flying, "flying")
		print(h.toggle_flight()); await wait(1.5)
		ok(not h.air and h.level == lv and p.level == lv and not p.flying, "landed on roof %d" % lv)
		ok(absf(p.lift - w.lift_of(lv)) < 0.01, "height matches roof")
		ok(p.dismount() and p.level == lv and p.can_stand_here(), "stepped out on roof")
		await wait(1.5); print(p.hint); ok(p.near_vehicle == h and h._parked.is_empty(), "heli reachable")
		var v := Vehicle.new(); v.world = w; v.from_record(h.to_record()); ok(v.level == lv, "level saved"); v.free()
		ok(p.use_vehicle(), "board again"); await wait(1.6); h.toggle_flight(); await wait(1.5)
		ok(h.air and p.flying and p.level == 0 and absf(p.lift - Vehicle.FLY_LIFT) < 0.01, "took off")
		h.fuel = 0.0; p.health = 100.0; await wait(1.5)
		ok(not h.air and h.level == lv and not p.dead, "dry tank settles on roof")
		p.dismount(); h.queue_free(); await process_frame
## 짐칸에 장비와 교본 싣기
func trunkgear(m, p, car) -> void:
	clear(p)
	p.weapons = {"club": 41, "pistol": 0}; p.equipped = "club"; p.mags = {"pistol": 7}; p.ammo = {"9mm": 5}
	p.armors = {}; p.body_armor = ""; p.head_armor = ""; p.manuals = {}
	p.give_armor("jacket"); p.give_armor("vest"); p.add_item("book:drive1", 2); p.reading = "drive1"
	var pages: Array = p.trunk_pages(car); print(pages[1])
	ok(pages[1] == ["w:club", "w:pistol", "a:jacket", "a:vest", "ammo:9mm", "book:drive1"], "gear page")
	await tap(KEY_L); await tap(KEY_D); ok(m.trunk_page == 0, "D still walks"); await tap(KEY_RIGHT); ok(m.trunk_page == 1, "arrow turns page")
	await tap(KEY_2); ok(not p.weapons.has("pistol") and p.ammo["9mm"] == 12 and car.cargo.get("w:pistol") == 1, "pistol unloaded and stored")
	await tap(KEY_1); ok(p.equipped == "fists" and car.wear.get("w:club") == 41, "club stored with wear")
	print(p.trunk_menu_text(car, false, 1))
	await tap(KEY_4); ok(p.body_armor == "jacket" and not p.armors.has("vest"), "falls back to jacket")
	await tap(KEY_0); ok(p.body_armor == "jacket" and p.ammo.get("9mm", 0) == 0 and p.manuals.is_empty() and p.reading == "", "all but worn")
	ok(absf(car.cargo_weight() - (1.0 + 1.2 + 4.0 + 0.24 + 0.6)) < 0.001, "weight %s" % car.cargo_weight())
	var v := Vehicle.new(); v.from_record(JSON.parse_string(JSON.stringify(car.to_record())))
	ok(v.cargo == car.cargo and v.wear == car.wear, "record keeps gear"); v.free()
	p.give_weapon("club"); await tap(KEY_Q)
	print(p.trunk_key(car, 1, true, false, 1)); ok(car.cargo.has("w:club") and p.weapons["club"] == 60, "no second club")
	p.weapons.erase("club"); p.equipped = "fists"
	await tap(KEY_0); ok(car.cargo.is_empty() and car.wear.is_empty(), "all out: %s" % car.cargo)
	ok(p.weapons == {"club": 41, "pistol": 0} and p.ammo["9mm"] == 12 and p.body_armor == "vest" and p.manuals == {"drive1": 2}, "all back %s %s" % [p.weapons, p.manuals])
## 새 차들: 긴 차의 자리, 큰 차를 모는 숙련도, 포, 무한궤도, 달린 거리
func fleet(m, p, car) -> void:
	var w = m.world
	var y := yard(m, 13, 6); var c := y + Vector2i(6, 3)
	ok(y.x >= 0, "yard"); car.queue_free(); await process_frame
	var make := func(kind: String, at: Vector2i, dir: float) -> Vehicle:
		return m._make_vehicle({"id": kind + str(at), "kind": kind, "x": w.center_of(at).x, "y": w.center_of(at).y, "dir": dir, "fuel": 300.0, "hp": Vehicle.KINDS[kind]["hp"], "shells": 3})
	for kind in Vehicle.KINDS:
		var st: Dictionary = Vehicle.KINDS[kind]
		if kind in ["trailer", "handcar"]: continue   # 상자로 그려요
		if kind == "horse":   # 말은 짐승 그림판에 있어요
			ok(not Art.layers("horse", "run", 0).is_empty() and not Art.layers("saddle", "run", 0).is_empty(), "art horse")
			continue
		ok(Art.has("v_%s/0" % kind) and (not st.has("gun") or Art.has("v_%s_gun/0" % kind)), "art " + kind)
	var bus: Vehicle = make.call("bus", c, 0.0)
	ok(bus._parked.size() >= 5 and bus._parked.size() <= 7, "bus blocks %d cells" % bus._parked.size())
	p.position = w.center_of(c + Vector2i(2, 1)); await wait(0.15)
	ok(p.near_vehicle == bus and p.use_vehicle(), "board from the back door")
	p.prof["drive"] = 0; bus.step(0.1, 1.0, 0.0); ok(bus.speed == 0.0, "no licence, no bus")
	p.prof["drive"] = 1; var at: Vector2 = bus.position; var had: float = bus.odometer()
	for i in 6: bus.step(0.05, 1.0, 0.0)
	ok(bus.position.x > at.x and bus.trip > 0.0 and bus.meter > had, "bus drives, odometer runs")
	ok(p.dismount() and w.can_stand(p.position, 12.0, 0), "off the bus"); bus.queue_free(); await process_frame
	# 탱크: 세워 둔 차를 밟고, 포를 쏴요
	p.prof["drive"] = 2
	var tank: Vehicle = make.call("tank", c + Vector2i(-4, 0), 0.0); var taxi: Vehicle = make.call("taxi", c + Vector2i(1, 0), PI / 2)
	p.position = w.center_of(c + Vector2i(-4, 1)); await wait(0.15)
	ok(p.near_vehicle == tank and p.use_vehicle(), "in the tank"); p.set_process(false)
	for i in 40: tank.step(0.05, 1.0, 0.0)
	ok(taxi.broken() and tank.position.x > w.center_of(c).x, "tank rolls over the taxi")
	tank.position = w.center_of(c + Vector2i(-5, 0)); tank.speed = 0.0
	var z = m.make_zombie_at(w.center_of(c + Vector2i(3, 0))); await process_frame
	ok(tank.fire(tank.position + Vector2(60, 0)) != "" and tank.shells == 3, "too close"); tank.reload = 0.0
	tank.fire(z.position); ok(tank.shells == 2 and tank.reload > 1.0, "shot"); await wait(0.5)
	ok(not is_instance_valid(z) or z.is_queued_for_deletion() or z.health <= 0.0, "shell kills")
	var hp: float = tank.hp; tank.damage(100.0); ok(hp - tank.hp < 25.0, "armour")
	var v := Vehicle.new(); v.from_record(JSON.parse_string(JSON.stringify(tank.to_record()))); ok(v.shells == 2 and absf(v.trip - tank.trip) < 0.001, "shells and trip saved"); v.free()
	p.set_process(true); ok(p.dismount(), "out")
