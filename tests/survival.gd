extends "res://tests/base.gd"
## 살아남기에 관한 시험: 감염, 자물쇠, 소리, 물과 음식, 라디오, 불, 마음 등
func quiet(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.player.wounds = {}; m.player.vit.reset()
	m.set_process(true)
func wound(kind := "cut") -> Dictionary:
	return {"kind": kind, "sev": 24.0, "bleed": 0.2, "band": false}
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
	var t = m.traders.values()[0]; var all: Array = t.catalog(5); ok(all.size() == 9 or all.size() == Items.LIST.values().filter(func(x): return x.has("price")).size(), "sold in settlements: %d" % all.size())
	t.reputation = 100.0; p.money = 500; print(t.buy_gear(p, 0, 5)); ok(p.stuff.has(all[0]["item"]), "bought"); print(t.gear_menu_text(p, 5))
	m.bag_open = true; m.body_open = true; await wait(0.2); ok(m.hud.bag.rows().any(func(r: Array) -> bool: return r[0] == all[0]["item"]), "in the bag")
	ok(p.craft_pages() >= 2 and p.craft_menu_text(1).contains("의수"), "second page at the bench")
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
	p.use_vehicle(); await wait(0.1); ok(p.vehicle == shut and l.no_key(shut) and m.ask != null, "inside, no key: %s" % m.ask.text().split("\n")[0])
	var at: Vector2 = shut.position; Input.action_press("ui_up"); shut.speed = 0.0; await wait(0.2); ok(shut.position.distance_to(at) < 2.0, "goes nowhere")
	for i in 12:
		if shut.keyed: break
		l.hotwire(shut); p._chore["need"] = 0.05; await wait(0.15)
	ok(shut.keyed, "hotwired"); var r: Dictionary = shut.to_record(); ok(r["keyed"], "stays that way")
	var old = Vehicle.new(); old.from_record({"id": "o", "kind": "car", "x": 0, "y": 0, "dir": 0, "fuel": 1, "hp": 1, "meter": 2.0, "trip": 1.0}); ok(old.keyed, "cars from old saves still start"); old.free()
