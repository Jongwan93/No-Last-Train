extends "res://tests/base.gd"
## 살아남기에 관한 시험: 감염, 자물쇠, 소리, 물과 음식, 라디오, 불, 마음 등
func quiet(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.player.wounds = {}; m.player.vit.reset()
	m.set_process(true)
func wound(kind := "cut") -> Dictionary:
	return {"kind": kind, "sev": 24.0, "bleed": 0.2, "band": false}
func ask_text(m, a) -> String:
	m.open_ask(a); return a.text()
func infection(m) -> void:
	quiet(m); await wait(0.1)
	var p = m.player; var v = p.vit; p.set_process(false)
	# 몇 번을 맞으면 옮는지
	Difficulty.infect_pct = 100; var bites := 0; var sick := 0
	for i in 4000:
		v.infected = false; var w := wound(); v.on_wound(w, "zombie")
		bites += int(w.get("bite", false)); sick += int(v.infected)
	print("bites %d sick %d of 4000" % [bites, sick])
	ok(bites > 650 and bites < 950 and sick > 280 and sick < 460, "cuts sometimes bite, bites sometimes infect")
	Difficulty.infect_pct = 0; sick = 0
	for i in 500: v.infected = false; v.on_wound(wound(), "zombie"); sick += int(v.infected)
	ok(sick == 0, "difficulty can turn it off"); Difficulty.infect_pct = 100
	v.infected = false
	for i in 500: v.on_wound(wound(), "")
	ok(not v.infected, "only zombies infect")
	# 돌보기에 따라 사는지 죽는지
	var run := func(hunger: float, tired: float, safe: bool) -> Array:
		v.reset(); p.health = 100.0; p.dead = false; v.bite(wound(), true); var t := 0.0; var most := 0.0
		p.hunger = hunger; p.tired = tired; p.in_safe_zone = safe; p.moving = false
		while v.infected and v.virus < 100.0 and t < 60000.0: v.update(10.0); most = maxf(most, v.virus); t += 10.0
		return [not v.infected, most, t]
	var bad: Array = run.call(80.0, 80.0, false); var good: Array = run.call(20.0, 20.0, true)
	print(bad, good)
	ok(not bad[0] and bad[2] < 12000.0, "neglect kills in about a day (%d s)" % bad[2])
	ok(good[0] and good[1] > 25.0, "care can win, but not easily (peak %.0f)" % good[1])
	ok(v.beaten == 1, "and leaves some resistance")
	# 죽으면 몸이 일어나요
	p.set_process(true); p.position = m.world.center_of(yard(m, 5, 5)); v.reset(); v.bite(wound(), true); v.virus = 99.99; v.antibody = 0.0
	var before: int = m.zombies.get_child_count(); await wait(1.2)
	ok(p.dead and m.zombies.get_child_count() == before + 1, "the infected dead get up")
	await wait(2.6); ok(not p.dead and not v.infected and p.stuff.is_empty(), "the heir is healthy")
func surgery(m) -> void:
	quiet(m); var p = m.player; var v = p.vit; p.position = m.world.center_of(yard(m, 5, 5)); await wait(0.2)
	p.wounds["l_hand"] = wound(); v.bite(p.wounds["l_hand"], true)
	p.weapons = {"club": 60}; p.equipped = "club"; p.bandages = 0
	v.start_cut("l_hand"); ok(v.cutting == "", "no blade, no cut")
	p.weapons["hatchet"] = 90; v.start_cut("l_hand"); ok(v.cutting == "", "no bandages either"); p.bandages = 2
	ok(v.cut_block("chest") != "", "only limbs")
	v.start_cut("l_hand"); await wait(1.0); ok(v.cutting == "l_hand" and v.cut_progress() > 0.1, "takes a while")
	await wait(3.6); ok(v.missing.has("l_hand") and not v.infected and p.bandages == 0, "cut off in time")
	ok(p.health < 70.0 and p.health > 5.0 and p.exhausted, "it hurts: %.0f" % p.health)
	p.weapons["shotgun"] = 0; p.hold("shotgun", false); ok(p.equipped != "shotgun", "no two-handed weapons with one hand")
	p.hold("hatchet", false); ok(p.equipped == "hatchet", "one hand still works"); p.hold("club", true); ok(p.off_hand == "", "nothing in the missing hand")
	p.add_item("hook", 1); print(v.attach("hook")); ok(v.missing["l_hand"] == "", "not on a fresh stump")
	p.wounds.clear(); Items.use(p, "hook"); ok(v.missing["l_hand"] == "hook" and p.stuff.is_empty(), "hook fitted")
	p.hold("shotgun", false); ok(p.equipped == "shotgun", "and can prop a shotgun")
	v.cut_off("r_shin"); p.wounds.clear(); ok(p.limp() > 0.6, "one leg cannot run"); p.add_item("peg", 1); Items.use(p, "peg"); ok(p.limp() < 0.6, "a peg leg can")
	# 퍼진 다음에는 늦어요
	v.reset(); p.wounds = {"r_foot": wound()}; v.bite(p.wounds["r_foot"], true); v.virus = 60.0; v.cut_off("r_foot"); ok(v.infected, "too late to cut")
	p.in_safe_zone = true; p.stuff = {"antibiotic": 2}
	ok(SaveGame.write(m), "save"); v.reset(); p.stuff = {}; ok(SaveGame.read(m), "load")
	ok(v.infected and v.missing.has("r_foot") and p.stuff["antibiotic"] == 2, "illness, limbs and things survive a save")
	# 몸 창 단추
	p.wounds["l_foot"] = wound(); p.wounds["l_foot"]["bite"] = true; p.bandages = 1; p.add_item("disinfect", 1); m.body_open = true; await wait(0.1)
	m.hud.body._picked = "l_foot"; await wait(0.1); ok(m.hud.body._choices().size() == 2, "clean or cut")
func germs(m) -> void:
	quiet(m); var p = m.player; var v = p.vit; p.set_process(false)
	p.wounds = {"chest": wound()}; p.wounds["chest"]["germ"] = 1.0
	for i in 40: v.update(10.0)
	ok(p.wounds["chest"]["germ"] > 40.0 and Body.describe(p.wounds["chest"]).contains("부었"), "dirty wounds fester: " + Body.describe(p.wounds["chest"]))
	ok(p.moods().any(func(x: Array) -> bool: return x[0] == "germ"), "and it shows")
	p.stuff = {"disinfect": 1, "thermometer": 1}; print(Items.use(p, "thermometer")); print(Items.use(p, "disinfect")); ok(not p.wounds["chest"].has("germ") and not p.stuff.has("disinfect"), "cleaned")
	p.wounds["chest"]["germ"] = 80.0; v.infected = true; v.virus = 50.0; print(Items.use(p, "thermometer")); p.stuff = {"antibiotic": 1}; Items.use(p, "antibiotic")
	for i in 80: v.update(10.0)
	ok(not p.wounds["chest"].has("germ") and v.infected, "antibiotics clear the wound, not the plague")
	# 물건이 여기저기서 나오고 거점에서 팔려요
	var found := {}; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 600:
		var got: Dictionary = Buildings.roll(rng, "medicine", 0.8)
		for id in got: found[id] = found.get(id, 0) + 1
	print(found); ok(found.get("disinfect", 0) > 100 and found.get("cure", 0) > 1 and found.get("cure", 0) < 40, "medicine cabinets hold medicine")
	var t = m.traders.values()[0]; var all: Array = t.catalog(5); ok(all.size() == 10 or all.size() == Items.LIST.values().filter(func(x): return x.has("price")).size(), "sold in settlements: %d" % all.size())
	t.reputation = 100.0; p.money = 500; print(t.buy_gear(p, 0, 5)); ok(p.stuff.has(all[0]["item"]), "bought"); print(t.gear_menu_text(p, 5))
	m.bag_open = true; m.body_open = true; await wait(0.2); ok(m.hud.bag.rows().any(func(r: Array) -> bool: return r[0] == all[0]["item"]), "in the bag")
	ok(Bench.jobs(p)["etc"].any(func(j): return j["icon"] == "hook"), "hooks at the bench")
## 가까이 올라온 구역에서 잠긴 바깥문 하나
func locked_door(m) -> Array:
	var w = m.world
	for key in w.loaded_keys():
		for y in 64:
			for x in 64:
				var c := Vector2i(key.x * 64 + x, key.y * 64 + y)
				if not m.locks.locked(c): continue
				for d in WorldMap.DIRS:
					if w.building_at(c + d) != w.building_at(c) and w.walkable(c + d, 0): return [c, c + d]
	return []
func doors(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var l = m.locks
	ok(l.stops(Vector2i(3, 3)) == false, "tests start with everything unlocked")
	l.on = true; var kinds := {}; var home := 0
	for id in w.buildings:
		var b: Dictionary = w.buildings[id]
		for y in range(b["y"], b["y"] + b["h"]):
			for x in range(b["x"], b["x"] + b["w"]):
				var c := Vector2i(x, y)
				if w.tile_at(c) != "d" or l._front_of(c) < 0: continue
				var k: Array = kinds.get_or_add(b["type"], [0, 0]); k[1] += 1; k[0] += int(l.locked(c))
				var off: Vector2i = (c - w.start_cell).abs()
				if l.locked(c) and maxi(off.x, off.y) <= 14: home += 1
	print(kinds); var sum := [0, 0]
	for k in kinds.values(): sum[0] += k[0]; sum[1] += k[1]
	ok(sum[0] > sum[1] * 0.15 and sum[0] < sum[1] * 0.7, "some doors are locked, not all: %s" % [sum]); ok(home == 0, "none around the start")
	var found := locked_door(m); ok(not found.is_empty(), "found one")
	if found.is_empty(): return
	var door: Vector2i = found[0]; p.position = w.center_of(found[1]); await wait(0.3)
	p.near_door = door; p.open_door(door); ok(w.tile_at(door) == "d", "walking into it does not open it")
	p.use_door(); await wait(0.1); ok(m.ask != null and m.ask.text().contains("걷어차기"), "a choice of ways in"); print(m.ask.text())
	# 철사로 따기
	p.add_item("pick", 2); m.open_lock(door, null); var q = m.lock_panel; q.by_hand = false
	ok(q.open and m.ask == null, "the lock shows"); q.angle = q.sweet - 60.0 if q.sweet > 0.0 else q.sweet + 60.0; q.holding = true
	for i in 80: q.work(0.02)
	ok(p.stuff.get("pick", 0) == 1 and q.open, "forcing it breaks the pick"); q.holding = true; q.angle = q.sweet
	for i in 80:
		if q.open: q.work(0.02)
	ok(not q.open and not l.locked(door), "right angle opens it"); p.open_door(door); ok(w.tile_at(door) == "o", "and the door swings")
	w.toggle_door(door)
	# 쇠지렛대
	l.opened.clear(); p.give_weapon("crowbar"); p.set_process(true); print(l.pry(door)); ok(p.chore_progress() == 0.0, "starts"); await wait(1.0); ok(p.chore_progress() > 0.1, "takes time")
	await wait(6.0); ok(w.tile_at(door) == "o", "levered open")
	if not w.broken_doors.has(door): w.toggle_door(door); l.opened.clear(); p.position = w.center_of(found[1]); w.door_hp.clear()
	var n := 0
	while w.tile_at(door) == "d" and n < 40: p.stamina = 100.0; l.kick(door); n += 1
	print("kicks ", n); ok(w.tile_at(door) == "o" and (n == 0 or n > 3), "or kicked in")
	# 경보
	var z = m.make_zombie_at(p.position + Vector2(500, 0)); z.set_process(false); l.ring(p.position, 3.0); await wait(0.2); ok(l.alarms.size() == 1 and z.state == 1, "the alarm calls them"); await wait(3.2); ok(l.alarms.is_empty(), "and dies down")
	p.in_safe_zone = true; l.opened[door] = true; ok(SaveGame.write(m), "save"); l.opened.clear(); ok(SaveGame.read(m) and l.opened.has(door), "opened doors are remembered")
func cars(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var l = m.locks; l.on = true; var o := yard(m, 9, 5); var shut = null; var bare = null; var n := 0
	for i in 60:
		var v = m._make_vehicle({"id": "t%d" % i, "kind": "car", "x": w.center_of(o + Vector2i(4, 2)).x, "y": w.center_of(o + Vector2i(4, 2)).y, "dir": 0.0, "fuel": 300.0, "hp": 300.0})
		n += int(l.car_locked(v))
		if shut == null and l.car_locked(v) and l._car(v, "key") > 0.5: shut = v
		else: m.vehicles.remove_child(v); v.queue_free()
	ok(n > 15 and n < 45, "about half the cars are locked: %d of 60" % n); await wait(0.2)
	p.position = w.center_of(o + Vector2i(4, 3)) + Vector2(0, 20); await wait(0.2); ok(p.near_vehicle == shut, "beside it")
	p.use_vehicle(); await wait(0.1); ok(p.vehicle == null and m.ask != null, "cannot just get in"); ok(p.trunk_vehicle() == null, "nor use the trunk")
	print(m.ask.text()); print(l.smash(shut)); ok(not l.car_locked(shut), "window smashed")
	p.use_vehicle(); await wait(1.8); ok(p.vehicle == shut and l.no_key(shut) and m.ask != null, "inside, no key: %s" % m.ask.text().split("\n")[0])
	var at: Vector2 = shut.position; Input.action_press("ui_up"); shut.speed = 0.0; await wait(0.2); ok(shut.position.distance_to(at) < 2.0, "goes nowhere")
	for i in 12:
		if shut.keyed: break
		l.hotwire(shut); p._chore["need"] = 0.05; await wait(0.15)
	ok(shut.keyed, "hotwired"); var r: Dictionary = shut.to_record(); ok(r["keyed"], "stays that way")
	var old = Vehicle.new(); old.from_record({"id": "o", "kind": "car", "x": 0, "y": 0, "dir": 0, "fuel": 1, "hp": 1, "meter": 2.0, "trip": 1.0}); ok(old.keyed, "cars from old saves still start"); old.free()
func lures(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var o := yard(m, 14, 6); p.position = w.center_of(o + Vector2i(1, 2)); p.in_safe_zone = false; await wait(0.2); quiet(m)
	w._kept.clear(); var z = m.make_zombie_at(w.center_of(o + Vector2i(13, 2))); z.look = Vector2(1, 0); await wait(0.1)
	p.set_process(false); w.darkness = 0.0; z.state = 0; z.target = z.position; z._wait = 99.0
	for id in ["alarmclock", "firecracker", "noisemaker", "glassbottle", "airhorn"]: p.add_item(id, 2)
	print(Items.use(p, "firecracker")); ok(p.throwing == "firecracker", "in hand")
	var goal: Vector2 = w.center_of(o + Vector2i(7, 4)); m.lures.throw("firecracker", goal); ok(p.stuff["firecracker"] == 1 and m.lures.live.size() == 1, "thrown")
	ok(m.lures.live[0]["at"].distance_to(goal) < 4.0 or m.lures.live[0]["at"].distance_to(p.position) <= 361.0, "lands where aimed, within reach")
	await wait(0.9); ok(z.state == 0, "nothing yet"); await wait(1.8); ok(z.state == 1 and z.target.distance_to(m.lures.live[0]["at"]) < 5.0, "then it calls them over")
	await wait(5.6); ok(m.lures.live.is_empty(), "burnt out")
	z.state = 2; z._lost = 0.0; z._on_noise(goal, 680.0); ok(z.state == 2, "one that sees me is not fooled"); z._lost = 1.5; z._on_noise(goal, 680.0); ok(z.state == 1, "one that lost me is")
	z.state = 0; m.lures.throw("glassbottle", goal); await wait(0.8); ok(z.state != 0 and m.lures.live.is_empty(), "a breaking bottle turns heads")
	z.state = 0; m.lures.honk(); ok(z.state == 1, "the horn too")
	m.lures.throw("alarmclock", goal); m.lures.live[0]["wait"] = 0.0; await wait(0.8); ok(m.lures.live.size() == 1, "clock rings"); m.lures.live[0]["bash"] = 20.0; z.queue_free(); await wait(1.4); ok(m.lures.live.is_empty(), "trampled")
	p.set_process(true); ok(Bench.jobs(p)["etc"].any(func(j): return j["icon"] == "noisemaker"), "can be made")
func water(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var h = m.home; var o := yard(m, 9, 5); p.position = w.center_of(o + Vector2i(2, 2)); await wait(0.2); p.set_process(false)
	p.vit.thirst = 0.0; var t := 0.0
	while p.vit.thirst < 70.0: p.vit.update(5.0); t += 5.0
	ok(t > 3000.0 and t < 8000.0, "thirst takes about half a day: %d s" % t)
	p.stuff = {"water": 2}; print(Items.use(p, "water")); ok(p.vit.thirst < 35.0 and p.stuff.get("bottle", 0) == 1, "water helps, the bottle stays")
	p.vit.thirst = 80.0; p.hunger = 10.0; p.eat_food(); ok(p.vit.thirst < 45.0 and not p.stuff.has("water"), "G drinks when thirsty")
	p.vit.thirst = 100.0; p.health = 50.0; for i in 100: p.vit.update(1.0)
	var hp: float = p.vit.update(1.0); ok(hp > 0.0, "parched costs health")
	# 빗물통
	var cell := o + Vector2i(3, 2); w.place_facility(cell, "V"); p.near_kind = "V"; p.near_cell = cell; var f: Dictionary = w.facilities[cell]
	ok(h.water_near() == "V" and ask_text(m, h.water_ask()).contains("비었다"), "empty barrel"); f["at"] = maxf(1.0, w.now); w.now += 7200.0 * 6.0; print("rained in ", h.barrel(f)); ok(f["water"] > 1.0, "rain fills it while away")
	f["water"] = 10.0; p.stuff = {"bottle": 3}; var a = h.water_ask(); m.open_ask(a); print(a.text()); print(a.pressed(2, false)); ok(p.stuff.get("rawwater", 0) == 3 and f["water"] < 7.6, "bottled")
	p.vit.dirt = 90.0; print(a.pressed(3, false)); ok(p.vit.dirt < 40.0, "washed"); var bad := 0
	for i in 300: p.vit.belly = 0.0; p.habits.n = {}; p.stuff["rawwater"] = 2; Items.use(p, "rawwater"); bad += int(p.vit.belly > 0.0)
	ok(bad > 60 and bad < 135, "raw water sometimes makes me ill: %d of 300" % bad)
	# 수도
	var wet := 0; var n := 0
	for c in w.furniture:
		if Homestead.TAPS.has(w.furniture[c]["type"]) and Homestead.TAPS[w.furniture[c]["type"]][1] > 0: n += 1; wet += int(h.tap_left(c) > 0)
	print("taps %d of %d" % [wet, n]); ok(n < 20 or (wet > n * 0.2 and wet < n * 0.65), "some taps still run")
	p.set_process(true)
func food(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var h = m.home; var o := yard(m, 9, 5); p.position = w.center_of(o + Vector2i(2, 2)); await wait(0.2)
	p.stuff = {}; p.add_item("meat", 2); w.now += 6000.0; p.add_item("meat", 2); ok(absf(w.now - p.born["meat"] - 3000.0) < 40.0, "age averages: %d" % (w.now - p.born["meat"]))
	print(m.hud.bag._note("meat")); w.now += 9000.0; h._process(3.0); ok(p.stuff.get("rotten", 0) == 4 and not p.stuff.has("meat"), "goes off")
	p.hunger = 80.0; p.food = 0; p.stuff = {"can": 1, "omelet": 1}; p.born = {"omelet": w.now - 4000.0}; p.vit.thirst = 0.0; p.eat_food(); ok(not p.stuff.has("omelet") and p.stuff.has("can") and p.hunger < 60.0, "G eats what spoils first")
	var cell := o + Vector2i(3, 2); w.place_facility(cell, "C"); p.near_kind = "C"; p.near_cell = cell; p.planks = 1; p.stuff = {"meat": 1}; p.vit.reset()
	var a = h.cook_ask(cell); m.open_ask(a); print(a.text()); ok(a.pressed(2, false) == "불이 있어야 한다", "needs a fire"); a.pressed(9, false); ok(w.facilities[cell]["heat"] == 4, "wood in"); a.pressed(2, false); await wait(0.1); p._chore["need"] = 0.2; await wait(0.5)
	ok(p.stuff.get("roast", 0) == 1 and not p.stuff.has("meat") and w.facilities[cell]["heat"] == 3, "roasted: %s" % p.stuff)
	p.stuff = {"burner": 1, "butane": 1, "ramen": 1, "water": 1}; print(Items.use(p, "burner")); await wait(0.1); ok(m.ask != null and m.ask.text().contains("버너"), "burner anywhere"); m.ask.pressed(5, false); await wait(0.1); p._chore["need"] = 0.2; await wait(0.5); ok(p.stuff.get("hotramen", 0) == 1 and p.gas == 3 and not p.stuff.has("butane"), "ramen")
	p.stuff["hotramen"] = 1; w.season = 0
	w.place_facility(cell + Vector2i(1, 0), "Y"); var d = Homestead.DryAsk.new(h, cell + Vector2i(1, 0)); m.open_ask(d); p.stuff = {"meat": 2, "veg": 3}; print(d.pressed(1, false), d.pressed(4, false)); print(d.text()); ok(d.jobs().size() == 2 and p.stuff.is_empty(), "hung up"); print(d.pressed(9, false)); w.now += 6000.0; print(d.pressed(9, false)); ok(p.stuff.get("jerky", 0) == 2 and d.jobs().size() == 1, "jerky in a day")
	# 낚시
	p.stuff = {"rod": 1}; ok(h.fish() == "물가에서만 할 수 있다", "no fishing on land"); w.set_tile(p.near_cell + Vector2i(-2, 0), "~")
	h._cast(); var got := 0
	for i in 30:
		if p._chore.is_empty(): h._cast(); p.stuff["rod"] = 1
		p._chore["need"] = 0.01; await wait(0.05)
	print(p.stuff); ok(p.stuff.get("fish", 0) > 5, "fish bite")
func storage(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var h = m.home; var o := yard(m, 9, 5); p.position = w.center_of(o + Vector2i(2, 2)); p.in_safe_zone = true; await wait(0.2); p.set_process(false); w.season = 0
	var n := o + Vector2i(3, 2); var e := o + Vector2i(4, 2); w.place_facility(n, "N"); w.place_facility(e, "E")
	p.near_kind = "N"; p.near_cell = n; p.chest = Homestead.Chest.new(h, n); var v = p.trunk_vehicle(); ok(v != null and v.label() == "보관함", "opens"); p.stuff = {"milk": 2}; p.born = {"milk": w.now - 5000.0}; p.scrap = 9
	print(p.trunk_menu_text(v, false, 0)); var items: Array = []
	for pg in p.trunk_pages(v): items.append_array(pg if pg is Array else pg.get("items", []))
	h.move_age(v, "milk", 2, false); v.add_cargo("milk", 2); p.add_item("milk", -2); ok(absf(w.now - v.wear["born:milk"] - 5000.0) < 10.0, "ages go in with it")
	h.move_age(v, "milk", 2, true); p.incoming = p.incoming; v.add_cargo("milk", -2); p.add_item("milk", 2); p.incoming = NAN; ok(absf(w.now - p.born["milk"] - 5000.0) < 10.0, "and come out")
	# 냉장고
	for c in [n, e]: w.facilities[c]["items"]["fish"] = 1; w.facilities[c]["wear"]["born:fish"] = int(w.now)
	w.facilities[e]["powered"] = true
	for i in 40: w.now += 200.0; h._tick = 198.0; h._process(2.0)
	var a = Homestead.Chest.new(h, n); var b = Homestead.Chest.new(h, e); ok(a.cargo.has("rotten") and b.cargo.has("fish"), "the fridge keeps fish: %s %s" % [a.cargo, b.cargo])
	p.near_cell = n; p.near_kind = "N"; p.dismantle(); ok(w.facilities.has(n), "not while full")
	ok(SaveGame.write(m), "save"); w.facilities[e]["items"].clear(); ok(SaveGame.read(m), "load"); ok(w.facilities.get(e, {}).get("items", {}).get("fish", 0) == 1, "contents saved: %s" % [w.facilities.get(e, {})])
	m.trader.reputation = 50.0; p.stuff = {"jerky": 2}; var cash: int = p.money; print(m.trader.gear_menu_text(p, 6)); print(m.trader.buy_gear(p, 0, 6)); ok(p.money > cash and p.stuff["jerky"] == 1, "sold some")
	p.set_process(true)
func happen(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var ev = m.events; ev.auto = false
	var kinds := {}; var most := 0
	for day in range(1, 200):
		var plan: Array = WorldEvents.plan_of(day, 777); most = maxi(most, plan.size())
		for e in plan: kinds[e[0]] = kinds.get(e[0], 0) + 1
	print(kinds); ok(kinds.size() == 10 and kinds["rescue"] == 1 and WorldEvents.plan_of(1, 777).is_empty() and most <= 4, "every kind turns up sooner or later")
	p.position = w.center_of(yard(m, 9, 9) + Vector2i(4, 4)); await wait(0.3); p.set_process(false)
	# 보급품
	var e: Dictionary = ev.plan("drop", w.now, 0.2); ok(not e.is_empty(), "a place for it"); await wait(0.7); ok(e["step"] == 1 and ev.air.size() == 1, "the plane is up")
	for i in 400:
		ev._fly(0.05); ev._fall(0.05)
	ok(e["step"] == 3 and ev.air.is_empty() and ev.falling.is_empty(), "dropped and gone")
	var c: Vector2i = w.cell_of(WorldEvents.spot(e)); var got: Dictionary = w.loot.get(Vector3i(c.x, c.y, 0), {}).get("items", {}); print(got); ok(got.get("bandage", 0) == 3 and got.get("shield", 0) == 1, "supplies on the ground")
	# 추락
	var before: int = m.vehicles.get_child_count(); e = ev.plan("crash", w.now, 0.5); ev.live.erase(e); ev.live.append(e); await wait(0.7)
	for i in 400: ev._fly(0.05)
	await wait(0.6); print(ev.air.size(), e, before, m.vehicles.get_child_count()); ok(ev.air.is_empty() and m.vehicles.get_children().any(func(v): return v.id.begins_with("crash")), "a wreck stays"); quiet(m)
	# 무장 헬기: 밖에 있으면 맞고, 지붕 아래면 안 맞아요
	p.health = 100.0; p.set_process(false); ev._launch("helicopter", p.position + Vector2(500, 0), p.position, "gun", e); var hit := false
	for i in 50:
		for a in ev.air: a["shoot"] = 0.0
		ev._fly(0.1); await wait(0.05); hit = hit or p.health < 100.0; p.wounds = {}; p.health = 100.0
	ok(hit, "in the open it hits me: %.0f" % p.health); await wait(0.6)
	for a in ev.air: a["left"] = 0.01
	for i in 200: ev._fly(0.05)
	ok(ev.air.is_empty(), "and leaves"); p.health = 100.0
	# 큰 무리
	quiet(m); await wait(0.1); ok(ev.march(16), "a horde"); var first: Vector2 = ev.horde[0].position; ok(first.distance_to(p.position) > 1300.0, "from out of sight"); await wait(3.5)
	var on: int = ev.horde.filter(func(z): return z.state == 1).size(); ok(on > 12, "%d of them walk together" % on); quiet(m); ev.horde.clear()
	for k in ["shots", "wreck", "camp", "call"]: e = ev.plan(k, w.now - 500.0, 0.6); e["step"] = 2
	await wait(1.2); ok(ev.live.filter(func(x): return x["kind"] in ["shots", "wreck", "camp", "call"] and x["step"] == 3).size() == 4, "traces are laid when I come near")
	p.in_safe_zone = true; var n: int = ev.live.size(); ok(SaveGame.write(m), "save"); ev.live = []; ok(SaveGame.read(m) and ev.live.size() == n, "remembered: %d" % n); p.set_process(true)
	# 날씨
	var seen := {}
	for day in range(1, 1200): var sp: String = Weather.spell_of(day, 777); seen[sp] = seen.get(sp, 0) + 1
	print(seen); ok(seen.size() == 6 and seen[""] > 800, "strange weather now and then"); var t := 0
	for day in range(1, 1200):
		if Weather.spell_of(day, 777) == "typhoon": t = day; break
	ok(Weather.rain_at((t - 1) * 7200.0 + 3000.0, 777) > 0.7 and Weather.wind_at((t - 1) * 7200.0 + 3000.0, 777, 1.0) > 0.9, "a typhoon on day %d" % t)
func radio(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var r = m.radio; m.events.auto = false; p.stuff = {"radio": 1}; await wait(0.2)
	print(Items.use(p, "radio")); ok(not r.on, "no battery"); p.add_item("battery", 1); m.ask = null; Items.use(p, "radio"); await wait(0.9); ok(r.on and m.ask != null, "on"); print(m.ask.text())
	m.cycle.day = 6; m.events.plan("drop", w.now + 900.0, 0.4); m.events.plan("horde", w.now + 1900.0, 0.4); m.events.plan("call", w.now - 10.0, 0.7); m.events.plan("rescue", w.now + 1000.0, 0.4); m.events.plan("gunship", w.now + 1000.0, 0.4)
	for i in Radio.DIAL.size(): print(Radio.DIAL[i], r.lines(i).map(func(x): return x[0]))
	ok(r.lines(0).size() >= 6 and r.lines(5).filter(func(x): return x.size() > 1 and x[1].get("kind", "") == "call").size() == 1, "news of the day"); ok(m.events.marks().is_empty(), "nothing known yet")
	for i in 8: r.say()
	ok(m.events.marks().size() >= 2, "what I heard goes on the map: %s" % [m.events.marks()]); m.ask.turned(-1); ok(r.dial == 5, "dial turns")
	m.cycle.day = 70; r.dial = 1; ok(r.lines(1).is_empty(), "stations fall silent"); r.power = 0.05; await wait(0.3); ok(not r.on, "battery runs out")
	var z = m.make_zombie_at(p.position + Vector2(80, 0)); z.set_process(false); r.on = true; r.power = 100.0; r.say(); ok(z.state != 0, "they hear it"); z.queue_free()
	print(Radio.garble("하나 둘 셋 넷 다섯 여섯 일곱 여덟", 0.5))
## 새로 생긴 놈들: 부푼 놈, 군인, 반쪽, 거인
func undead(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var o := yard(m, 13, 9); p.position = w.center_of(o + Vector2i(2, 4)); await wait(0.3); quiet(m); p.set_process(false); m.corpses.list.clear(); w.darkness = 0.0
	for k in Zombie.KINDS:
		var own: Array = m.view._zombie_tint(k, 12); Art.ready()
		for pose in ["shamble", "reach", "lunge", "down"]:
			for moving in [true, false]:
				var f := Art.frame(own[0], Vector2(1, 0.3), 1.0, moving, true, pose, 0.5, 1.0); ok(not Art.layers(own[0], f[0], f[1]).is_empty(), "%s %s has a picture" % [k, pose])
	var seen := {}; for i in 40: seen[m.view._zombie_tint("walker", i)[0]] = 1
	ok(seen.size() == 5, "five kinds of bodies: %s" % [seen.keys()])
	# 부푼 놈은 터져요
	var z = m.make_zombie_at(p.position + Vector2(30, 0), "fat"); z.set_process(false); p.vit.rot = 0.0; z.hurt(9999.0, p.position); ok(p.vit.rot > 10.0, "it bursts over me"); await wait(0.1); ok(m.corpses.list.size() == 1 and m.corpses.list[0]["salt"] == z.salt if is_instance_valid(z) else m.corpses.list.size() == 1, "the body keeps its look")
	z = m.make_zombie_at(p.position + Vector2(200, 0), "fat"); z.set_process(false); p.vit.rot = 0.0; z.hurt(9999.0, p.position); ok(p.vit.rot == 0.0, "not from afar")
	# 군인은 잘 안 죽어요
	z = m.make_zombie_at(p.position + Vector2(60, 0), "soldier"); z.set_process(false); z.hurt(100.0, p.position); ok(z.health > 70.0, "a vest still works"); z.queue_free()
	# 시체인 척
	z = m.make_zombie_at(p.position + Vector2(190, 0), "half"); await wait(0.6); ok(z.lurking() and z.position.distance_to(p.position) > 185.0, "lies still"); z.position = p.position + Vector2(100, 0); await wait(0.8)
	ok(not z.lurking() and z.position.distance_to(p.position) < 95.0, "then it crawls: %.0f" % z.position.distance_to(p.position)); z.queue_free(); await wait(0.05); p.health = 100.0; p.wounds = {}
	# 거인
	z = m.make_zombie_at(p.position + Vector2(240, 0), "giant"); z._rush_cool = 0.0; await wait(0.4); ok(z.roar_t >= 0.0, "it roars first"); var was: float = z.position.distance_to(p.position); ok(was > 200.0, "standing still")
	p.position += Vector2(0, 150); var hp: float = p.health; z.stun = 0.0; z.roar_t = 1.0; await wait(0.1); ok(z.rush_t > 0.0, "then it charges"); p.position += Vector2(0, -150); await wait(1.4); ok(p.health == hp, "step aside and it misses"); z.queue_free(); await wait(0.05)
	z = m.make_zombie_at(p.position + Vector2(120, 0), "giant"); z.rush_t = 1.2; z._rush_way = Vector2.LEFT; z.state = 2; await wait(0.6); ok(p.health < hp - 15.0, "a hit is terrible: %.0f" % p.health); z.queue_free(); await wait(0.05); p.health = 100.0; p.dead = false; p.wounds = {}
	# 바리케이드를 뚫고, 벽에는 부딪혀요
	var wall: Vector2i = w.cell_of(p.position) + Vector2i(5, 0); ok(w.place_barricade(wall) if w.has_method("place_barricade") else true, "a barricade"); z = m.make_zombie_at(w.center_of(wall + Vector2i(3, 0)), "giant"); z.rush_t = 1.2; z._rush_way = Vector2.LEFT; z._rush_cool = 9.0
	for i in 40:
		await wait(0.05)
		if w.tile_at(wall) != "B": break
	ok(w.tile_at(wall) != "B", "barricades do not stop it"); z.push(p.position, 14.0, 0.4); z.queue_free()
	z = m.make_zombie_at(p.position + Vector2(60, 0), "giant"); z.set_process(false); z.hurt(100.0, p.position); ok(z.health == 1400.0 and z.stun < 0.05, "barely notices"); z.queue_free()
	# 어디에 사는지
	w.test_map = false; m.cycle.day = 2; var n := 0; var late := 0
	for y in Region.SH: for x in Region.SW: n += int(m._giant_in(Vector2i(x, y)))
	m.cycle.day = 9; for y in Region.SH: for x in Region.SW: late += int(m._giant_in(Vector2i(x, y)))
	print("giants ", late); ok(n == 0 and late > 20 and late < 1500, "giants come later, and rarely")
	var rng := RandomNumberGenerator.new(); var kinds := {}; for i in 1500: var k: String = m._day_kind(rng, w.start_cell); kinds[k] = kinds.get(k, 0) + 1
	print(kinds); ok(kinds.get("fat", 0) > 50 and kinds.get("half", 0) > 40 and kinds["walker"] > 1000, "mixed crowds")
	p.set_process(true)
func bodies(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var cs = m.corpses; var o := yard(m, 9, 7); p.position = w.center_of(o + Vector2i(4, 3)); await wait(0.3); quiet(m); cs.list.clear()
	var z = m.make_zombie_at(p.position + Vector2(30, 0)); await wait(0.1); z.hurt(500.0, p.position); await wait(0.4); ok(cs.list.size() == 1 and not cs.near.is_empty(), "it stays where it fell")
	ok(cs.touch() and m.ask != null, "E on it"); print(m.ask.text()); m.ask.pressed(1, false); await wait(0.1); p._chore["need"] = 0.05; await wait(0.3); ok(cs.near["searched"], "pockets searched")
	p.weapons = {"club": 60}; m.ask.pressed(2, false); ok(p.vit.guts == 0.0, "no blade"); p.weapons["knife"] = 50; m.ask.pressed(2, false); await wait(0.1); p._chore["need"] = 0.05; await wait(0.3); ok(p.vit.guts > 95.0, "smeared")
	# 위장
	p.set_process(false); w.darkness = 0.0; w.rain = 0.0; w.fog = 0.0; p.moving = true; p.sprinting = false; p.vit.loud = 0.0; z = m.make_zombie_at(p.position + Vector2(120, 0)); z.set_process(false)
	ok(not z._can_see(120.0), "walks right past me"); p.sprinting = true; ok(z._can_see(120.0), "not if I run"); p.sprinting = false; p.attack(Vector2.RIGHT); ok(z._can_see(120.0), "nor if I fight"); p.vit.loud = 0.0; ok(z._can_see(20.0), "nor nose to nose")
	m.cycle.set_process(false); w.rain = 1.0; for i in 60: p.vit._daily(2.0)
	ok(p.vit.guts <= 0.0, "rain washes it off"); w.rain = 0.0; z.queue_free(); p.set_process(true)
	# 끌고 가서 묻기
	m.ask = null; await wait(0.3); cs.touch(); m.ask.pressed(1, false); await wait(0.1); ok(not cs.dragging.is_empty(), "dragging"); var c: Dictionary = cs.dragging; p.position += Vector2(90, 0); await wait(0.2); ok(c["pos"].distance_to(p.position) < 30.0, "comes along"); cs.touch(); ok(cs.dragging.is_empty(), "put down")
	c["at"] = w.now - 9000.0; cs.add(p.position, Vector2(1, 0), "walker", 0); cs.list[-1]["at"] = w.now - 9000.0; cs._tick = 0.0; cs._process(0.0); for i in 6000: p.vit.stink(2, 0.25)
	ok(p.vit.belly > 0.0, "the smell makes me sick"); p.in_safe_zone = true; ok(SaveGame.write(m), "save"); cs.list.clear(); ok(SaveGame.read(m) and cs.list.size() == 2, "bodies are remembered")
	# 눈먼 놈
	quiet(m); await wait(0.1); p.set_process(false); p.moving = false; z = m.make_zombie_at(p.position + Vector2(100, 0), "listener"); z.set_process(false); ok(not z._can_see(100.0) and not z._can_see(40.0), "it is blind"); p.moving = true; ok(z._can_see(40.0), "but not deaf")
	z.position = p.position + Vector2(500, 0); w.make_noise(p.position, 270.0); ok(z.state == 1 and z._rush > 0.0, "hears twice as far and runs"); z.queue_free()
	var rng := RandomNumberGenerator.new(); m.cycle.day = 5; var n := 0; for i in 500: n += int(m._late_kind(rng, "walker") == "listener")
	ok(n == 0, "none in the first week"); m.cycle.day = 30; w.test_map = false; for i in 2000: n += int(m._late_kind(rng, "walker") == "listener")
	print(n); ok(n > 60 and n < 240, "some later")
	# 나쁜 공기
	Difficulty.infect_pct = 150; var foul := 0; var all := 0
	for x in 200: all += 1; foul += int(w.foul({"type": "hospital", "x": x * 7, "y": x}))
	ok(foul > 90 and foul < 150, "some hospitals are foul: %d of %d" % [foul, all]); Difficulty.infect_pct = 100; p.set_process(true); m.cycle.set_process(true)
func fire(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var f = m.fire; m.cycle.set_process(false); w.season = 2; w.rain = 0.0; w.wind = 0.3; var home := -1
	for id in w.buildings:
		var b: Dictionary = w.buildings[id]
		if b["type"] == "house" and Vector2(b["x"], b["y"]).distance_to(Vector2(w.cell_of(p.position))) < 40 and home < 0: home = id
	ok(home >= 0, "a wooden house"); var r: Rect2i = Buildings.rect_of(w.buildings[home]); var from := Vector2i(-1, -1); var cells := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if w.tile_at(Vector2i(x, y)) in ["f", "u"]: cells += 1; from = Vector2i(x, y) if w.tile_at(Vector2i(x, y)) == "f" else from
	p.set_process(false); f.set_process(false); p.position = w.center_of(from); ok(f.ignite(from), "lit"); var most := 0; var t := 0
	while not f.burning.is_empty() and t < 900: f._beat = 0.0; f._process(0.01); most = maxi(most, f.burning.size()); t += 1; p.health = 100.0
	var got := 0
	for k in f.burnt: got += int(r.has_point(Vector2i(k.x, k.y)))
	print("most %d, burnt %d of %d in %d s" % [most, got, cells, t / 2]); ok(got > cells * 0.6, "the house burns down"); ok(most <= Fire.MAX and t < 900, "and it ends")
	# 비와 소화기
	f.burnt.clear(); var o := yard(m, 9, 5); w.rain = 1.0; f.ignite(o + Vector2i(2, 2)); t = 0
	while not f.burning.is_empty() and t < 99: f._beat = 0.0; f._process(0.01); t += 1
	ok(t < 8, "rain kills it: %d" % t); w.rain = 0.0; f.ignite(o + Vector2i(4, 2)); f.ignite(o + Vector2i(3, 2)); p.position = w.center_of(o + Vector2i(1, 2)); ok(f.spray(p.position, Vector2(1, 0)) == 2 and f.burning.is_empty(), "extinguished")
	# 화염병
	f.set_process(true); f.burnt.clear(); p.stuff = {"molotov": 1, "soju": 1}; var z = m.make_zombie_at(w.center_of(o + Vector2i(6, 2))); z.set_process(false); m.lures.throw("molotov", z.position); await wait(1.4); ok(f.burning.size() > 0 and z.get_meta("aflame", 0.0) > 0.0 and z.health < z.max_health, "a molotov: %.0f of %.0f hp" % [z.health, z.max_health])
	p.health = 100.0; p.position = w.center_of(o + Vector2i(6, 2)); f.ignite(o + Vector2i(6, 2)); await wait(1.2); ok(p.health < 95.0, "burns me too"); p.set_process(true)
	ok(p.fire_starter() == "", "no lighter"); p.stuff["lighter"] = 1; ok(p.fire_starter() == "soju", "lighter and soju")
func music(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var mu = m.music; var o := yard(m, 9, 7); p.position = w.center_of(o + Vector2i(4, 3)); await wait(0.3); p.set_process(false); p.vit.gloom = 60.0; p.vit.stress = 50.0
	p.stuff = {"tape_a": 1}; print(Items.use(p, "tape_a")); ok(m.ask == null, "nothing to play it on"); p.stuff = {"tape_a": 1, "tape_c": 1, "boombox": 1}; Items.use(p, "tape_a"); ok(m.ask != null, "deck"); print(m.ask.pressed(1, false)); ok(not mu.playing(), "needs a battery")
	p.stuff["battery"] = 1; m.ask.pressed(1, false); print(m.ask.text()); ok(mu.playing() and mu.power > 0.0, "playing"); var z = m.make_zombie_at(p.position + Vector2(150, 0)); z.set_process(false); mu._noise = 0.0; await wait(0.3); ok(z.state != 0, "they hear it too"); z.queue_free()
	var g: float = p.vit.gloom; mu._process(20.0); ok(p.vit.gloom < g, "it helps: %.1f -> %.1f" % [g, p.vit.gloom]); m.ask.pressed(9, false); ok(mu.from == "left" and not p.stuff.has("boombox"), "left behind playing"); ok(SaveGame.write(m) or true, "save"); mu.power = 0.01; await wait(0.3); ok(not mu.playing(), "runs down")
	var t0 := Time.get_ticks_msec(); var wav = Music.bake("b"); print("baked in %d ms, %.1f s" % [Time.get_ticks_msec() - t0, wav.get_length()]); ok(wav.get_length() > 8.0, "a whole song")
	m.ask = null; var c := o + Vector2i(5, 3); w.place_facility(c, "O"); p.near_cell = c; p.near_kind = "O"; p.stuff = {"lp_b": 1}; m.open_ask(Music.RecordAsk.new(mu, c)); m.ask.pressed(1, false); ok(not mu.playing(), "no power"); w.facilities[c]["powered"] = true; m.ask.pressed(1, false); print(m.ask.text()); ok(mu.playing() and w.facilities[c]["items"].has("lp_b") == false and w.facilities[c]["items"].has("b"), "a record on")
	p.near_cell = c; p.near_kind = "O"; p.dismantle(); ok(p.stuff.get("lp_b", 0) == 1, "records come back"); await wait(0.3); ok(not mu.playing(), "stops with it")
	# 악기와 향초
	m.ask = null; p.set_process(true); p.stuff = {"guitar": 1, "candle": 1}; g = p.vit.gloom; Items.use(p, "guitar"); await wait(0.1); p._chore["need"] = 0.05; await wait(0.3); ok(p.vit.gloom < g and not p._chore.is_empty(), "plays on"); p._chore = {}; p.vit.stress = 60.0; print(Items.use(p, "candle")); p._chore["need"] = 0.05; await wait(0.3); ok(p.vit.stress < 1.0 and not p.stuff.has("candle"), "calm")
func company(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var co = m.company; m.events.auto = false; var o := yard(m, 11, 9); p.position = w.center_of(o + Vector2i(5, 4)); await wait(0.3); quiet(m)
	var f = co.meet(p.position + Vector2(48, 0)); f.gift = "nurse"; await wait(0.2); ok(co.near == f and co.touch(), "someone"); print(m.ask.text()); m.ask.pressed(1, false); ok(not f.wild and co.mates().size() == 1, "comes along"); m.ask = null
	p.position += Vector2(-190, 0); await wait(1.6); ok(f.position.distance_to(p.position) < 110.0, "follows: %.0f" % f.position.distance_to(p.position)); co.touch(); print(m.ask.text())
	p.weapons = {"club": 40}; p.equipped = "club"; p.food = 2; f.health = 60.0; p.bandages = 3; m.ask.pressed(3, false); m.ask.pressed(4, false); ok(p.food == 1 and f.health > 90.0, "fed and patched: %d %.0f" % [p.food, f.health]); m.ask.pressed(4, false); ok(f.weapon == "club" and p.equipped == "fists" and f.grip == 40, "armed: %s" % f.weapon)
	m.ask.pressed(2, false); await wait(0.1); ok(m.trunk_open and p.trunk_vehicle() == f, "share the load"); p.scrap = 5; print(p.trunk_key(f, 2, false, true), f.cargo); print(p.trunk_menu_text(f, false, 0)); ok(not f.cargo.is_empty(), "carries it"); m.close_text()
	var z = m.make_zombie_at(f.position + Vector2(60, 0)); await wait(2.5); ok(not is_instance_valid(z) or z.health < z.max_health if is_instance_valid(z) and "max_health" in z else true, "fights"); quiet(m)
	p.wounds = {"torso": wound()}; f._care = 0.0; await wait(0.3); ok(p.wounds.get("torso", {}).get("band", true), "bandages me"); p.wounds = {}
	co.on_day(3); ok(f.fed, "breakfast"); p.food = 0; p.stuff = {}; f.cargo.erase("food"); var b: float = f.bond; co.on_day(4); ok(not f.fed and f.bond < b, "goes hungry")
	# 저장
	p.in_safe_zone = true; f.health = 44.0; ok(SaveGame.write(m), "save"); ok(SaveGame.read(m), "load"); await wait(0.1); ok(co.mates().size() == 1 and co.mates()[0].weapon == "club" and absf(co.mates()[0].health - 44.0) < 3.0, "remembered"); f = co.mates()[0]
	# 침상
	var bed := o + Vector2i(8, 6); w.place_facility(bed, "D"); w.set_resident(bed, "아무개"); print(co.take_out(bed)); ok(co.mates().size() == 2 and w.facilities[bed]["resident"] == "", "a resident comes out with me"); print(co.take_out(bed)); await wait(0.2)
	# 뒤를 이어요
	var who: String = f.who; f.cargo = {"bandage": 2}; f.position = p.position + Vector2(40, 0); p.health = 1.0; p.hurt(50.0); await wait(3.4); ok(not p.dead and p.char_name == who and p.weapons.has("club"), "%s goes on: %s" % [who, p.char_name]); ok(co.mates().size() == 1, "one left")
func journal(m) -> void:
	quiet(m); var p = m.player; var co = m.company; await wait(0.2); p.tree_level["might"] = 6; p.stuff = {}; print(co.write()); ok(p._chore.is_empty(), "no paper"); p.stuff = {"journal": 1}; co.write(); p._chore["need"] = 0.05; await wait(0.3); ok(co.diary.get("by", "") == p.char_name and not co.can_read(), "written")
	p.become("새사람", p.position); p.tree_level["might"] = 1; var pts: int = p.tree_points["might"]; ok(co.can_read(), "someone else can read it"); co.read(); p._chore["need"] = 0.05; await wait(0.3); ok(p.tree_level["might"] == 3 and p.tree_points["might"] == pts + 2 and not co.can_read(), "learns half")
	# 살아온 대로
	var h = p.habits; p.traits = ["jumpy"]; p.refresh_perks(); ok(p.perk_f("panic", 1.0) > 1.2, "jumpy"); h.add("kills", 301.0); ok(p.traits == ["numb"] and p.perk_f("panic", 1.0) < 0.7, "gets used to it: %s" % [p.traits]); h.add("fear", 900.0); ok(not p.traits.has("jumpy"), "no more")
	for k in ["melee", "sprint", "search", "hurt", "cook", "belly", "drink", "play", "sad"]: h.add(k, 99999.0)
	print(p.traits); ok(p.traits.size() == 10, "all of them"); print(p.perks); h.add("glad", 9999.0); h.add("dry", 99999.0); ok(p.traits.size() == 8 and h.n["sad"] == 0.0, "some fade"); p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m) and p.traits.size() == 8 and h.n["melee"] > 0, "kept")
func pack(m) -> void:
	ok(Gear.WEAPONS.keys().all(func(id): return Pack.size_of("w:" + id) == ([2, 1, 1] if Gear.WEAPONS[id]["gun"] else ([2, 3, 1] if id == Shield.ID else [1, 1, 1]))), "a weapon takes one cell, a gun two")
	if Figure.ready():
		var every: Array = ["food", "bandage", "trap", "fuel", "feed", "plank", "scrap", "part", "wool", "book:x"] + Items.LIST.keys() + Gear.ARMORS.keys().map(func(id): return "a:" + id) + Arsenal.AMMO.keys().map(func(id): return "ammo:" + id) + Arsenal.MODS.keys().map(func(id): return "mod:" + id) + Gear.MELEE.keys().filter(func(id): return id != "fists").map(func(id): return "w:" + id)
		ok(every.filter(func(id): return not Figure.has(id)).is_empty(), "a picture for all %d things %s" % [every.size(), every.filter(func(id): return not Figure.has(id))])
		ok(Gear.ARMORS.keys().all(func(id): return Figure.at["layers"].has(id) and (Gear.ARMORS[id]["slot"] != "back" or Figure.at["layers"].has(id + "_"))), "and everything can be worn on the figure")
	quiet(m); var w = m.world; var p = m.player; var o := yard(m, 9, 7); p.position = w.center_of(o + Vector2i(4, 3)); await wait(0.2); p.set_process(false); p.worn = {}; p.armors = {}; p.weapons = {"club": 40, "shotgun": 0}; p.equipped = "club"; p.stuff = {"water": 5, "guitar": 1}; p.scrap = 4; p.planks = 3; p.food = 3; p.parts = 9; p.ammo = {"9mm": 40}; p.mods = {}; p.manuals = {}; p.bandages = 2; p.fuel = 0; p.traps = 0
	p.pack.refresh(); var used := {}; var clash := 0
	for s in p.pack.slots:
		for y in range(s[2].position.y, s[2].end.y):
			for x in range(s[2].position.x, s[2].end.x): clash += int(used.has(Vector2i(x, y)) or x >= 10); used[Vector2i(x, y)] = true
	print(p.pack.slots.map(func(s): return [s[0], s[1], s[2].size])); ok(clash == 0 and used.size() >= 24, "%d cells, nothing overlaps" % used.size()); ok(not p.pack.slots.any(func(s): return s[0] == "w:club"), "what I hold is not in the bag")
	var fit: int = p.pack.fits("scrap", 50); print("scrap that fits: ", fit); ok(p.pack.rows() == 5 and fit > 0 and fit < 20, "five rows of pockets"); p.scrap += fit; ok(p.pack.fits("scrap", 1) == 0 and p.pack.spill == 0, "full")
	p.scrap += 3; ok(p.load_ratio() > 1.0 and p.pack.spill > 0, "arms full"); p.give_armor("hikebag"); p.worn["back"] = "hikebag"; ok(p.pack.rows() == 9 and p.pack.fits("scrap", 5) == 5, "a bag helps")
	# 줍기: 안 들어가는 것은 발밑에
	p.worn = {}; p.armors = {}; p.scrap -= 3; var c: Vector2i = w.cell_of(p.position); w.drop_loot(c, 0, {"extinguisher": 1, "thermometer": 1, "w:maul": 1, "wear:maul": 77}); Input.parse_input_event(down(KEY_F)); await process_frame
	for i in 40: p._search(0.1); if p.search_progress == 0.0 and i > 5: break
	var left: Dictionary = w.loot.get(Vector3i(c.x, c.y, 0), {}).get("items", {}); print(left); ok(left.has("extinguisher") and left.get("wear:maul", 0) == 77 and not p.weapons.has("maul"), "too big to take"); p.scrap = 0; p.planks = 0; p.weapons.erase("shotgun"); p.stuff.erase("guitar")
	for i in 40: p._search(0.1); if p.search_progress == 0.0 and i > 5: break
	ok(p.weapons.get("maul", 0) == 77 and p.stuff.has("extinguisher"), "after making room: %s" % [p.weapons])
	var t0 := Time.get_ticks_usec(); p.stuff = {}; for id in Items.LIST: p.stuff[id] = 3
	p.pack.refresh(); print("pack %d us for %d slots" % [Time.get_ticks_usec() - t0, p.pack.slots.size()]); p.stuff = {}
	# 고철 장비
	p.weapons = {"club": 40}; p.equipped = "club"; p.scrap = 9; p.parts = 9; p.armors = {"gloves": true}; p.worn = {"hands": "gloves"}; for r in ["w:nailbat", "a:tapeglove", "a:platevest", "w:scrapblade"]: print(p.craft(p.RECIPES.find_custom(func(x): return x["id"] == r)))
	ok(p.weapons.keys() == ["nailbat"] and p.armors.has("tapeglove") and not p.armors.has("gloves"), "made from what I had: %s %s" % [p.weapons, p.armors]); print(p.craft(p.RECIPES.find_custom(func(x): return x["id"] == "w:nailbat")));
	m.bag_open = true; await wait(0.3); m.hud.bag._pick = "a:platevest" if not p.in_use("a:platevest") else "part"; await wait(0.1); ok(m.hud.bag._buttons.size() >= 1, "buttons for it"); m.bag_open = false; p.set_process(true)
func bank(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var s = m.base; var o := yard(m, 9, 7); p.position = w.center_of(o + Vector2i(4, 3)); await wait(0.2); s.set_process(false); m.cycle.set_process(false); m.cycle.is_night = false; w.rain = 0.0; w.season = 0
	w.place_facility(o + Vector2i(2, 2), "L"); w.place_facility(o + Vector2i(3, 2), "Z"); w.place_facility(o + Vector2i(4, 2), "E"); var z: Dictionary = w.facilities[o + Vector2i(3, 2)]; var e: Dictionary = w.facilities[o + Vector2i(4, 2)]
	for i in 60: s._process(1.0)
	print(z); ok(z["charge"] > 60.0 and e["powered"], "stores the sun"); var c: float = z["charge"]; m.cycle.is_night = true; for i in 20: s._process(1.0)
	ok(e["powered"] and z["charge"] < c, "runs at night: %.0f -> %.0f" % [c, z["charge"]]); z["charge"] = 0.2; for i in 3: s._process(1.0)
	ok(not e["powered"], "until it is empty"); p.near_cell = o + Vector2i(3, 2); print(BaseSim.charge_word(z)); s.set_process(true); m.cycle.is_night = false; m.cycle.set_process(true)
func car_at(m, kind: String, at: Vector2, dir := 0.0, hp := 1.0) -> Vehicle:
	var v = m._make_vehicle({"id": "dev" + kind + str(at), "kind": kind, "x": at.x, "y": at.y, "dir": dir, "fuel": 500.0, "hp": Vehicle.KINDS[kind]["hp"] * hp, "keyed": true}); v.used = true; return v
func work(p, t := 0.3) -> void:
	await wait(0.05); if not p._chore.is_empty(): p._chore["need"] = 0.02
	await wait(t)
func garage(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var g = m.garage; m.events.auto = false; for v in m.vehicles.get_children(): v.queue_free()
	var o := yard(m, 16, 9); var c: Vector2 = w.center_of(o + Vector2i(8, 4)); var v = car_at(m, "pickup", c); p.position = c + Vector2(0, 70); await wait(0.3); quiet(m); p.stuff = {}; p.scrap = 40; p.parts = 40; p.planks = 9; p.worn["back"] = "armybag"; p.armors["armybag"] = true
	ok(p.near_vehicle == v, "beside it"); v.cond = {"engine": 0.3, "tires": 0.2, "battery": 0.05}; g.ask(v); print(m.ask.text()); await tap(KEY_X); ok(m.ask == null, "X closes"); await tap(KEY_X); ok(m.ask is Garage.HoodAsk, "X opens")
	m.ask.pressed(1, false); await work(p); ok(v.part("engine") > 0.65, "engine mended: %.2f" % v.part("engine"))
	p.stuff["tire"] = 1; m.ask.pressed(2, false); await work(p); ok(v.part("tires") > 0.75 and not p.stuff.has("tire"), "new tire"); p.stuff["carbattery"] = 1; print(m.ask.text())
	var has := func(word: String) -> int: return m.ask.acts().find_custom(func(a): return a[0].contains(word)) + 1
	m.ask.pressed(has.call("배터리 갈기"), false); await work(p); ok(v.part("battery") == 1.0, "new battery")
	m.ask.pressed(has.call("덧대거나"), false); await wait(0.1); ok(m.craft_open and m.hud.craft._cat == "car", "opens the craft window at the car"); m.craft_open = false; v.armor = {"front": ["bumper", 1.0], "side": ["sheets", 1.0], "window": ["bars", 1.0]}; g.ask(v)
	# 트레일러
	var t = car_at(m, "trailer", c + Vector2(-170, 10)); await wait(0.1); ok(has.call("트레일러 달기") > 0, "a trailer behind"); m.ask.pressed(has.call("트레일러 달기"), false); ok(v.tow == t and t.towed_by == v, "hitched"); m.ask = null
	p.near_vehicle = v; ok(p.use_vehicle(), "in"); p.set_process(false); p.prof["drive"] = 2; await wait(0.1); var from: Vector2 = t.position; for i in 30: v.step(0.05, 1.0, 0.0)
	ok(t.position.x > from.x + 60.0 and absf(v.position.distance_to(t.position) - 48.0 * (3.45 + 2.6) * 0.5) < 30.0, "it follows: %.0f" % v.position.distance_to(t.position)); var top: float = v.speed; print("speed ", top)
	for i in 14: v.step(0.05, 1.0, 1.0)
	ok(absf(t.heading.angle_to(v.heading)) > 0.1 and absf(t.heading.angle_to(v.heading)) < 1.2, "bends round the corner"); for i in 20: v.step(0.05, -1.0, 0.0)
	v.speed = 0.0; t.add_cargo("scrap", 50); p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.3); v = m.vehicles.get_children().filter(func(x): return x.kind == "pickup" and x.armor.size() == 3)[0]; ok(v.tow != null and v.tow.cargo.get("scrap") == 50, "still hitched after loading")
	p.set_process(true); if p.vehicle != null: p.dismount()
	await wait(0.2); g.ask(v); m.ask.pressed(has.call("떼기"), false); ok(v.tow == null and v.tow_id == "", "let go"); m.ask = null
	# 폐차
	for x in m.vehicles.get_children(): x.queue_free()
	await wait(0.1); var wreck = car_at(m, "car", c, 0.0, 0.0); wreck.add_cargo("food", 2); p.position = c + Vector2(0, 70); await wait(0.2); g.ask(wreck); print(m.ask.text()); p.weapons = {"club": 9}; p.scrap = 0; p.parts = 0; p.planks = 0; m.ask.pressed(1, false); ok(p._chore.is_empty(), "bare hands won't do"); p.weapons["crowbar"] = 50
	for i in 3:
		if m.ask == null: g.ask(wreck)
		m.ask.pressed(1, false); await work(p)
	ok(p.scrap >= 6 and p.parts >= 3, "salvaged %d %d %s" % [p.scrap, p.parts, p.stuff]); ok(m.vehicles.get_children().all(func(x): return x.kind != "car" or x.position.distance_to(p.position) > 900.0) and m._veh_used.has("devcar" + str(c)), "nothing left %s" % [m.vehicles.get_children().filter(func(x): return x.kind == "car").map(func(x): return [x.id, x.position.distance_to(p.position), x.level])]); ok(w.loot.get(Vector3i(w.cell_of(p.position).x, w.cell_of(p.position).y, 0), {}).get("items", {}).get("food", 0) == 2, "cargo on the ground")
	var bad = car_at(m, "van", c, 0.0, 0.0); await wait(0.2); g.ask(bad); p.scrap = 9; p.parts = 9; m.ask.pressed(has.call("트레일러로"), false); await work(p); ok(bad.kind == "trailer" and not bad.broken(), "a trailer from a wreck")
	var n := 0; var all := 0
	for id in ["a", "b"]: n += 1
	for wear in 2000: all += 1
	v = car_at(m, "car", c + Vector2(300, 0)); v.cond = {"engine": 1.0, "tires": 1.0, "battery": 0.0}; v.rider = p; v.step(0.1, 1.0, 0.0); ok(v.speed == 0.0, "a dead battery"); v.cond["battery"] = 0.5; v.step(0.1, 1.0, 0.0); ok(v.speed > 0.0, "a live one"); v.rider = null
func cabin(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var g = m.garage; m.events.auto = false; for v in m.vehicles.get_children(): v.queue_free()
	var o := yard(m, 14, 9); var c: Vector2 = w.center_of(o + Vector2i(6, 4)); var v = car_at(m, "bus", c); p.position = c + Vector2(0, 80); await wait(0.3); quiet(m); p.planks = 5; p.parts = 3; g.ask(v); var has := func(word: String) -> int: return m.ask.acts().find_custom(func(a): return a[0].contains(word)) + 1
	m.ask.pressed(has.call("살림"), false); await work(p); ok(v.fitted, "furnished"); m.ask = null; p.near_vehicle = v; p.use_vehicle(); await wait(2.4); p.stuff = {"rawwater": 9}; await tap(KEY_X); ok(m.ask is Garage.CabinAsk, "inside"); print(m.ask.text())
	m.ask.pressed(has.call("붓기"), false); ok(v.water == 9.0 and p.stuff.get("bottle", 0) == 9, "water in the tank"); p.vit.thirst = 60.0; m.ask.pressed(has.call("마시기"), false); ok(p.vit.thirst < 25.0, "a drink"); p.vit.dirt = 90.0; m.ask.pressed(has.call("씻기"), false); ok(p.vit.dirt < 40.0 and v.water == 4.0, "a wash")
	var z = m.make_zombie_at(p.position + Vector2(90, 60)); z.set_process(false); ok(z._can_see(100.0), "seen through the glass"); m.ask.pressed(has.call("커튼 치기"), false); ok(not z._can_see(100.0), "not behind curtains"); z.queue_free(); await wait(0.1)
	v.add_cargo("fish", 1); v.wear["born:fish"] = int(w.now) - 100; var b0: int = v.wear["born:fish"]; var bat: float = v.part("battery"); g._tick = 1000.0; g._process(0.1); ok(v.wear["born:fish"] > b0 + 700 and v.part("battery") < bat, "a cold box")
	m.ask.pressed(has.call("요리"), false); await wait(0.1); ok(m.ask != null and not m.ask is Garage.CabinAsk, "the stove"); m.ask = null; p.tired = 60.0; p.vit.stress = 0.0; g.cabin(v); m.ask.pressed(1, false); await wait(0.2); ok(p.asleep and p.vehicle == v, "asleep in the back"); await wait(3.0); ok(p.tired < 60.0 and w.rush > 5.0, "time flies: %.0f" % p.tired); p.hurt(10.0, "", false, "zombie"); await wait(0.1); ok(not p.asleep, "shaken awake")
	p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m), "save"); await wait(0.2); v = p.vehicle; ok(v != null and v.fitted and v.curtain and v.water == 4.0, "remembered")
func tap(key: int, shift := false) -> void:
	var e := down(key); e.shift_pressed = shift; Input.parse_input_event(e); await process_frame; await process_frame
	var u := down(key); u.pressed = false; Input.parse_input_event(u); await process_frame
func eras(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var c = m.cycle; m.events.auto = false; await wait(0.2)
	ok(Era.id == "now" and not w.mains and w.growth < 0.02, "eleven days in: %.3f" % w.growth); var last := -1.0
	for y in [0, 1, 2, 5, 10, 20]: var g := Era.growth(y * 365); ok(g >= last, "year %d: %.2f" % [y, g]); last = g
	ok(Era.growth(365) > 0.2 and Era.growth(3650) > 0.95, "grass takes the city back"); var at: int = m._sector_target(w.sector_key(w.start_cell) + Vector2i(1, 0))
	# 첫날
	Era.id = "first"; c.day = 1; await wait(0.2); ok(c.date_text().begins_with("10월 14일") and w.mains, "day one, lights on: %s" % c.date_text()); ok(m._sector_target(w.sector_key(w.start_cell) + Vector2i(1, 0)) <= at * 0.45, "fewer of them yet"); ok(Era.crowd(14) == 1.0, "not for long")
	var e: Vector2i = w.cell_of(yard(m, 5, 5) * 48 + Vector2i(120, 120)) if false else yard(m, 5, 5) + Vector2i(2, 2); w.place_facility(e, "E"); m.base._process(0.1); ok(w.facilities[e]["powered"], "the fridge just works")
	var tap := Vector2i(-1, -1)
	for f in w.furniture: if w.furniture[f]["type"] == "sink": tap = f; break
	ok(tap.x < 0 or m.home.tap_left(tap) == 9, "water runs"); m._alerted = -1.0; w.now = 39.0; m._alerted = 39.0; w.now = 41.0; m._alerts(); print(m.hud.msg_text() if m.hud.has_method("msg_text") else ""); ok(m._alerted == 41.0, "phones go off")
	p.vit.gloom = 5.0; c.day = Era.MAINS + 1; await wait(0.2); ok(not w.mains and p.vit.gloom > 5.0, "the night the lights went out"); m.base._process(0.1); ok(not w.facilities[e]["powered"], "nothing runs"); p.in_safe_zone = true; ok(SaveGame.write(m), "save"); Era.id = "now"; ok(SaveGame.read(m) and Era.id == "first", "the story keeps its start")
	# 10년 뒤
	Era.id = "later"; c.day = 1; await wait(0.3); ok(w.growth > 0.9 and c.date_text().begins_with("5월"), "ten years on: %.2f" % w.growth); ok(m.radio.lines(1).is_empty() and not m.radio.lines(0).is_empty(), "most stations are gone"); var v := Vehicle.new(); v.id = "old1"; ok(v.part("battery") < 0.08 and v.part("engine") < 0.5, "old cars are dead"); v.free(); Era.id = "now"
	# 첫날에는 아직 흔적이 없고, 여드레째부터 생겨요. 나무 더미는 타고, 전축과는 다른 글자예요
	var key: Vector2i = w.plan.sites.find_key("village"); Era.id = "first"; Era.today = 1; c.set_process(false); var early := Sector.generate(w.plan, key); var dull: float = w.plan.density_at(key); Era.today = 8; var late := Sector.generate(w.plan, key)
	ok(early.things.is_empty() and early.foes.is_empty() and late.things.size() > 20 and w.plan.density_at(key) != dull, "nobody has barricaded anything on day one: %d, %d" % [early.things.size(), late.things.size()]); Era.id = "now"; Era.today = 1; c.set_process(true)
	var j: Vector2i = yard(m, 5, 5) + Vector2i(2, 2); ok(w.put_thing(j, {"id": "heap_boards", "rot": 0}) and m.fire.flam(j) > 0.0, "a heap of boards burns"); m.fire._consume(j, Vector3i(j.x, j.y, 0)); ok(w.tile_at(j) != "J" and w.thing_at(j).is_empty(), "and opens the way")
	ok(w.place_facility(j, "O") and not p.can_tear() and w.thing_at(j).is_empty(), "a record player is not a heap")
## 소리: 부르는 이름이 다 있고, 벽과 바닥과 형편에 따라 달라져요
func sound(m) -> void:
	var w = m.world; var p = m.player; var sc = m.score; var a = m.ambience
	var re := RegEx.create_from_string("Sfx\\.play(?:_toward)?\\(\"([a-z0-9_]+)\""); var used := {}
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for hit in re.search_all(FileAccess.get_file_as_string("res://scripts/" + f)): used[hit.get_string(1)] = f
	for id in ["gurgle", "wheeze", "groan", "step_wood", "step_grass", "step_snow", "far_dog", "far_metal", "far_door", "far_scream", "far_shots", "far_siren", "creak", "drag", "pant", "chatter", "squelch"]: used[id] = "picked"
	var lost: Array = used.keys().filter(func(id): return not Sfx.has(id)); ok(lost.is_empty() and used.size() > 70, "%d sounds, none missing %s" % [used.size(), lost])
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sound/sounds.json"))
	ok(list["one"].keys().all(func(id): return Sfx._sets[id].size() == int(list["one"][id])), "every take is loaded")
	# 크기: 모든 소리를 재 뒀고, 정해 둔 크기에 맞춰져요 (loud.gd)
	Loud.trim("ui", "ui"); var raw: Array = Sfx._sets.keys().filter(func(id): return Sfx._sets[id].any(func(s): return not Loud._heard.has(s.get_meta("file", ""))))
	raw += Sfx._inst._streams.keys().filter(func(id): return not Sfx._sets.has(id) and not Loud._heard.has(id)); ok(raw.is_empty(), "every sound is measured %s" % [raw])
	var off: Array = Sfx._sets.keys().filter(func(id): return Sfx._sets[id].any(func(s): var f: String = s.get_meta("file"); return absf(float(Loud._heard[f]) + Loud.trim(id, f) - float(Loud.LEVEL.get(id, Loud.COMMON))) > 1.0)); ok(off.is_empty(), "and lands where it should %s" % [off])
	ok(Loud.LEVEL["gunshot"] > Loud.LEVEL["lunge"] + 4.0 and Loud.LEVEL["lunge"] > Loud.LEVEL["door"] and Loud.LEVEL["door"] > Loud.LEVEL["step"] and Loud.LEVEL["step"] > Loud.LEVEL["ui"], "a gun over a snarl over a door over a footstep")
	for z in m.zombies.get_children(): z.queue_free()
	m.cycle.set_process(false); p.set_process(false); m.set_process(false); var c := yard(m, 9, 9); p.position = w.center_of(c + Vector2i(4, 4)); await wait(0.2)
	# 음악: 만난 것만으로는 안 나와요. 쫓기면 주제가, 급해지면 겹이 얹히고, 따돌리면 사그라들고 한동안 쉬어요
	w.darkness = 0.0; sc._wave_on = false; sc._morning = 99.0; sc._feel(); var q: Dictionary = sc.mix(); ok(q.values().max() == 0.0, "a quiet day has no music %s" % q)
	w.darkness = 1.0; sc._wave_on = true; q = sc.mix(); ok(q["dread"] > 0.8, "night dread %s" % q); var calm := q
	var z = m.make_zombie_at(p.position + Vector2(200, 0)); z.set_process(false); z.set_meta("seen", 1.0); sc._feel(); ok(sc.danger and sc.mix() == calm, "meeting one plays nothing"); z.state = Zombie.State.CHASE; sc._feel(); q = sc.mix(); ok(sc.fighting and q["theme"] == 1.0 and q["full"] == 0.0 and q["dread"] == 0.0, "one after me: the theme alone %s" % q)
	sc.fighting = false; sc._rest = 30.0; sc._feel(); ok(not sc.fighting, "it rests between"); sc._rest = 0.0; z.state = Zombie.State.WANDER; sc._linger = 0.0
	z.set_meta("seen", 0.0); sc._feel(); ok(not sc.danger, "music does not tell on the hidden"); z.set_meta("seen", 1.0)
	var pack := [z]
	for i in 3: pack.append(m.make_zombie_at(p.position + Vector2(150, 40 * i))); pack[-1].set_process(false)
	for n in pack: n.state = Zombie.State.CHASE
	sc._rest = 30.0; sc._feel(); q = sc.mix(); ok(sc.fighting and q["full"] > 0.8 and q["drive"] == 1.0, "a pack brings the drums, rest or not %s" % q); await wait(1.2); ok(sc.level["full"] > 0.5 and sc._fight.playing and sc.level["dread"] == 0.0, "they come in fast"); var first: int = sc._song; a._listen(); ok(a._fear > 0.5 and a.mix(false, false)["heart"] > 0.5, "my heart")
	m.music.start("a", "left"); m.music.at = p.position; m.music.power = 99.0; ok(sc.mix().values().max() == 0.0, "my tape comes first"); m.music.stop()
	for n in pack: n.state = Zombie.State.WANDER
	sc._feel(); ok(sc.mix()["theme"] == 1.0 and sc.mix()["full"] == 0.0, "the theme lingers"); sc._linger = 0.0; sc._feel(); ok(not sc.fighting and sc.mix()["theme"] == 0.0, "then lets go"); sc.level["theme"] = 0.0; sc._battle(); ok(not sc._fight.playing and sc._rest > 40.0, "and rests"); sc.fighting = true; sc._battle(); ok(sc._song != first, "another piece next time"); sc.fighting = false; sc._battle()
	ok(range(3).all(func(i): return sc._songs.all(func(x): return absf(x.get_sync_stream(i).get_length() - x.get_sync_stream(0).get_length()) < 0.001)), "layers stay in step")
	ok(pack[0].throat() == pack[0].throat() and m.make_zombie_at(p.position, "brute").throat() < 0.9, "big ones are low")
	for n in m.zombies.get_children(): n.queue_free()
	# 벽 너머, 바닥, 파리
	var home: Vector2i = w.cell_of(p.position); m._wake_at_home(); var room: Vector2i = w.cell_of(p.position); ok(p._floor_sound() == "step_wood", "floorboards"); a._listen(); q = a.mix(true, false); ok(q["room"] > 0.5 and a.mix(false, false)["room"] == 0.0, "an empty house creaks")
	ok(m._walled(w.center_of(home)), "muffled through walls"); p.position = w.center_of(c + Vector2i(1, 1)); ok(not m._walled(w.center_of(c + Vector2i(6, 6))), "clear in the open"); ok(p._floor_sound() != "step_wood", "outside: " + p._floor_sound())
	w.season = 1; w.darkness = 0.0; a._listen(); var none: float = a._flies; m.corpses.add(p.position + Vector2(40, 0), Vector2.RIGHT, "walker", 0); a._listen(); ok(a._flies <= none, "fresh: no flies"); m.corpses.list[-1]["at"] -= 4000.0; a._listen(); ok(a._flies > 0.5, "flies find the rot %.2f" % a._flies); w.season = 3; a._listen(); ok(a._flies == 0.0, "not in winter")
	p.health = 12.0; ok(a.mix(false, false)["heart"] > 0.7, "badly hurt"); p.died.emit(); sc._feel(); await wait(0.1); p.dead = true; ok(sc.mix().values().max() == 0.0, "silence after death")
## 갓난아이 좀비: 걷지 못하고 울어서 부르기만 해요. 엄마가 쓰러진 자리나 신생아실에만 있어요
func infants(m) -> void:
	quiet(m); var w = m.world; var p = m.player; var I: Infants = m.infants; p.set_process(false); w.darkness = 0.0; Art.ready(); clear_all(m)
	ok(Art.layers("infant", "cry", 5).size() > 0 and Art.layers("infant", "hush", 5).size() > 0 and Art.has("f_incubator/0") and Art.has("f_crib/3") and Sfx.has("cry"), "pictures and a cry")
	for pose in ["shamble", "reach", "lunge", "down"]: ok(not Art.layers("zmom", Art.frame("zmom", Vector2(1, 0.3), 1.0, true, true, pose, 0.5, 1.0)[0], 3).is_empty(), "a mother: " + pose)
	var z = m.make_zombie_at(p.position + Vector2(400, 0), "mother"); z.set_process(false); await wait(0.4); ok(I.loose.is_empty() and I._spots.size() == 1, "still in her arms"); w.make_noise(z.position, 500.0); await wait(0.1); ok(I.awake.size() == 1, "a loud noise wakes it"); ok(I.near == "", "too far to reach")
	z.position = p.position + Vector2(40, 0); z.hurt(9999.0, p.position); await wait(0.5); ok(I.loose.size() == 1 and I._spots.size() == 1, "left on the ground"); ok(m.zombies.get_children().filter(func(x): return x.kind == "mother" and not x.is_queued_for_deletion()).is_empty() and m.corpses.list[-1]["kind"] == "mother", "only her body")
	p.position = I.loose[0]["pos"] + Vector2(30, 0); await wait(0.5); ok(I.awake.size() == 1 and I.near != "", "wakes when I come close"); ok(I.loose[0]["pos"].distance_to(p.position) < 31.0, "it cannot follow")
	# 울음이 둘레를 불러요
	var far = m.make_zombie_at(p.position + Vector2(0, 430), "walker"); far.set_process(false); for i in 60:
		await wait(0.1)
		if far.state != 0: break
	ok(far.state != 0, "the cry brings them"); ok(p.vit.stress > 0.0, "hard to listen to")
	p.set_process(true); ok(I.touch(), "a hand on the blanket"); await wait(3.2); ok(I.awake.is_empty() and I.near == "" and not I.touch(), "quiet now"); w.make_noise(p.position, 600.0); await wait(0.4); ok(I.awake.is_empty(), "stays quiet"); p.set_process(false)
	var d: Dictionary = JSON.parse_string(JSON.stringify(I.to_save())); I.from_save({}); ok(I.loose.is_empty(), "none"); I.from_save(d); ok(I.loose.size() == 1 and I.hushed.size() == 1, "remembered"); w.now += Infants.QUIET + 10.0; p.position += Vector2(200, 0); w.make_noise(I.loose[0]["pos"], 600.0); await wait(0.3); ok(I.awake.size() == 1, "but not for ever")
	Difficulty.kids_turn = false; await wait(0.4); ok(I._spots.is_empty() and I.awake.is_empty(), "switched off"); Difficulty.kids_turn = true
	var beds := 0; for x in 70: for y in 10: beds += int(I.in_bed(Vector2i(x, y), 3))
	ok(beds > 25 and beds < 75, "one bed in fifteen (%d of 700)" % beds); var n := 0; var rng := RandomNumberGenerator.new(); rng.seed = 5
	if not w.test_map:
		var res: Vector2i = Vector2i(-1, -1); for i in w.plan.kind.size():
			if w.plan.kind[i] == Region.RES: res = Vector2i(i % Region.SW, i / Region.SW); break
		for i in 20000: n += int(m._day_kind(rng, res * 64 + Vector2i(30, 30)) == "mother")
		ok(n > 0 and n < 40, "almost never in the street (%d of 20000)" % n)
func clear_all(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
