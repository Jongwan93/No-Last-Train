extends "res://tests/choices.gd"
## 계절의 재난: 여름 태풍과 홍수, 겨울 눈보라 (storms.gd, weather.gd)
func day_of(what: String) -> int:
	for d in range(5, 1500): if Weather.spell_of(d, 777) == what: return d
	return -1
func air(m, sort := {}) -> void:      # 날씨를 손에 쥐어요
	setup(m); m.storms.auto = false; m.wildlife.auto = false; m.bonds.auto = false; m.cycle.set_process(false); m.world.season = 3 if sort.has("drift") else 1
	for k in ["flood", "drift", "gale", "blizzard", "rain", "darkness", "fog"]: m.world.set(k, sort.get(k, 0.0))
	m.player.level = 0; m.player.vehicle = null; await wait(0.2); clear_out(m)
func road(m, deep: float, more: bool) -> Vector2i:      # 물이 깊은 길, 얕은 길
	var c0: Vector2i = m.world.start_cell
	for r in range(2, 90): for dy in range(-r, r + 1): for dx in range(-r, r + 1):
		if maxi(absi(dx), absi(dy)) != r: continue
		var c := c0 + Vector2i(dx, dy); if not m.world.is_open(c) or not m.world.is_open(c + Vector2i(1, 0)) or not m.world.is_open(c + Vector2i(2, 0)) or m.world.parked.has(c): continue
		var d: float = m.world.depth_at(m.world.center_of(c)); if (d >= deep if more else d <= deep): return c
	return Vector2i(-1, -1)

func sky(m) -> void:
	var t := day_of("typhoon"); var b := day_of("blizzard"); var at := (t - 1) * 7200.0; print("typhoon ", t, " blizzard ", b); ok(DayCycle.season_of(t) in [1, 2] and DayCycle.season_of(b) == 3, "each in its season")
	ok(Weather.flood_at(at + 600.0, 777) == 0.0 or Weather.spell_of(t - 1, 777) == "typhoon", "dry in the morning"); ok(Weather.flood_at(at + 7000.0, 777) > 0.9, "deep at night"); ok(Weather.flood_at(at + 13000.0, 777) < 0.7 and Weather.flood_at(at + 13000.0, 777) > 0.2, "going down the next day")
	ok(Weather.flood_at(at + 7200.0 * 3.0, 777) < 1.0, "gone in the end"); at = (b - 1) * 7200.0
	ok(Weather.blizzard_at(at + 3000.0, 777) == 1.0 and Weather.rain_at(at + 3000.0, 777) > 0.7 and Weather.wind_at(at + 3000.0, 777, 1.0) > 0.9, "a blizzard is snow and wind"); ok(Weather.drift_at(at + 5000.0, 777) > 0.95 and Weather.drift_at(at + 14400.0 + 3000.0, 777) > 0.3, "the snow stays for days")
	var jump := 0.0
	for i in range(0, 400): jump = maxf(jump, maxf(absf(Weather.flood_at(i * 300.0 + at - 30000.0, 777) - Weather.flood_at(i * 300.0 + at - 29700.0, 777)), absf(Weather.drift_at(i * 300.0 + at - 30000.0, 777) - Weather.drift_at(i * 300.0 + at - 29700.0, 777))))
	ok(jump < 0.2, "no jumps between days: %.2f" % jump); setup(m); m.cycle.day = t; m.cycle.clock = 4000.0; await wait(0.3)
	ok(m.world.gale > 0.8 and m.world.flood > 0.3 and not m.world.mains, "in the middle of it: flood %.2f" % m.world.flood); m.cycle.day = b; m.cycle.clock = 4000.0; await wait(0.3); ok(m.world.blizzard > 0.9 and m.world.fog > 0.8 and m.world.drift > 0.5, "and of the other: fog %.2f" % m.world.fog)
	print(m.radio.lines(0).map(func(x): return x[0]))

func flood(m) -> void:
	await air(m, {"flood": 1.0}); var w = m.world; var p = m.player; var c := road(m, 0.6, true); var dry := road(m, 0.02, false); ok(c.x >= 0 and dry.x >= 0, "low streets and high ones: %s %s" % [c, dry])
	var wet := 0; var all := 0
	for y in range(-40, 41, 2): for x in range(-40, 41, 2):
		var q: Vector2i = w.start_cell + Vector2i(x, y); if w.is_open(q) and w.roof_of(q) <= 0: all += 1; wet += int(w.depth_at(w.center_of(q)) > 0.1)
	print("under water: %d of %d" % [wet, all]); p.position = w.center_of(c); p.wet = 0.0; await wait(0.7); ok(p.wet > 60.0, "soaked: %.0f" % p.wet); ok(w.mire(p.position) < 0.7, "slow"); ok(p._floor_sound() == "wade", "it splashes")
	ok(m.storms._sheet.visible, "the water is drawn"); p.wounds = {"l_foot": {"sev": 1.0}} if p.wounds is Dictionary else {}; p.wounds = {}
	var z = m.make_zombie_at(p.position + Vector2(60, 0)); z.set_process(false); z.dozing = true; z.under = "water"; await wait(0.2); z.wake(); ok(z.under == "" and z.rise > 0.0, "one stands up out of the water"); z.queue_free()
	# 집 안과 땅속에는 안 차요
	var inside := Vector2i(-1, -1)
	for r in range(1, 60): for dy in range(-r, r + 1): for dx in range(-r, r + 1):
		var q: Vector2i = w.start_cell + Vector2i(dx, dy); if inside.x < 0 and w.roof_of(q) > 0 and w.depth_at(w.center_of(q), true) > 0.4: inside = q
	ok(inside.x >= 0 and w.depth_at(w.center_of(inside)) == 0.0, "not indoors"); w.place_facility(dry, "G"); w.place_facility(c, "G"); w.facilities[c].merge({"on": true, "gas": 5.0}, true); w.facilities[dry].merge({"on": true, "gas": 5.0}, true); await wait(0.6); ok(not w.facilities[c]["on"], "a drowned generator"); ok(w.facilities[dry]["on"], "the high one runs")
	w.deep = true; ok(w.depth_at(w.center_of(c)) == 0.0, "nothing underground"); w.deep = false; m.cycle.day = day_of("typhoon"); m.cycle.clock = 5000.0; w.deep = true; m.cycle.set_air(); ok(w.flood == 0.0 and w.gale == 0.0 and w.rain == 0.0, "calm below"); w.deep = false

func cars(m) -> void:
	await air(m, {"flood": 1.0}); var w = m.world; var c := road(m, 0.7, true); var v := Vehicle.new(); v.world = w; v.kind = "car"; v.position = w.center_of(c); m.vehicles.add_child(v); m.player.position = v.position; await wait(0.2); m.player.vehicle = v; v.rider = m.player; v.fuel = 50.0
	var was: float = v.part("engine"); Input.action_press("ui_up") if InputMap.has_action("ui_up") else null; await wait(1.5); ok(v.part("engine") < was, "water in the engine: %.1f -> %.1f" % [was, v.part("engine")]); m.player.vehicle = null; v.rider = null; v.queue_free()
	var b := Vehicle.new(); b.world = w; b.kind = "boat"; ok(b._ground_ok(c), "a boat goes down the street"); ok(not b._ground_ok(road(m, 0.0, false)), "not on dry road"); w.flood = 0.0; ok(not b._ground_ok(c), "nor after"); b.free()

func typhoon(m) -> void:
	await air(m, {"gale": 1.0, "rain": 1.0}); m.storms.auto = true; var w = m.world; var p = m.player; p.position = w.center_of(road(m, 0.0, false)); p.health = 100.0; m.storms._hit = 0.0; await wait(0.6); ok(p.health < 100.0, "something flew by: %.0f" % p.health)
	var heard := [0.0]; w.noise.connect(func(_at, r): heard[0] = maxf(heard[0], r)); m.storms._bang = 0.0; await wait(0.5); ok(heard[0] >= 220.0, "a sign comes down")
	var c: Vector2i = road(m, 0.0, false) + Vector2i(1, 0); w.set_tile(c, "B"); w.barricade_hp = {c: 100.0}; m.storms._bang = 0.0; await wait(0.5); ok(w.barricade_hp.get(c, 0.0) < 100.0, "boards come loose"); ok(m.bonds.gathering(), "everyone stays by the fire")

func blizzard(m) -> void:
	await air(m, {"blizzard": 1.0, "rain": 1.0, "drift": 0.8}); var w = m.world; var p = m.player; p.position = w.center_of(road(m, 0.0, false)); p.chill = 0.0; await wait(1.5); var one: float = p.chill; ok(one > 0.15, "getting cold: %.2f" % one)
	p.chill = 60.0; var shown := []; p.vit.moods(shown); ok(shown.any(func(x): return x[0] == "cold"), "it shows"); ok(w.mire(p.position) < 0.75, "knee deep"); ok(p._floor_sound() == "step_snow", "crunch")
	p.chill = 99.0; p.health = 100.0; await wait(1.5); ok(p.health < 100.0, "freezing to death slowly"); w.blizzard = 0.0; w.deep = true; one = p.chill; await wait(1.0); ok(p.chill < one, "thaws underground"); w.deep = false; w.blizzard = 1.0
	m.storms.auto = true; var near = m.make_zombie_at(p.position + Vector2(100, 0)); var spot: Vector2 = w._free_spot(p.position + Vector2(760, 0))
	for i in 40: if w.roof_of(w.cell_of(spot)) > 0: spot = w._free_spot(p.position + Vector2(760, 0).rotated(0.15 * i))
	var far = m.make_zombie_at(spot)
	for z in [near, far]: z.set_process(false); z.state = Zombie.State.WANDER
	for i in 900: m.storms._lie_low()
	ok(near.under == "" and far.under == "snow" and far.dozing, "they lie under the snow, out of sight"); far.wake(); ok(far.under == "", "until something wakes them")
	ok(SaveGame.write(m), "save"); p.chill = 0.0; ok(SaveGame.read(m) and p.chill > 80.0, "still cold after loading")

func drifts(m) -> void:
	await air(m, {"drift": 1.0}); var w = m.world; var p = m.player; var S = m.storms; var door := Vector2i(-1, -1)
	for r in range(1, 60): for dy in range(-r, r + 1): for dx in range(-r, r + 1):
		var q: Vector2i = w.start_cell + Vector2i(dx, dy); if door.x < 0 and w.tile_at(q) == "d" and S.snowed_in(q): door = q
	ok(door.x >= 0, "a door under the snow"); p.near_door = door; ok(p.use_door() and w.tile_at(door) == "d" and not p._chore.is_empty(), "digging"); p._chore["need"] = 0.05; p.moving = false; p.set_process(true); p.position = w.center_of(door) + Vector2(0, 40); await wait(0.5)
	if w.tile_at(door) == "d": p.near_door = door; p._chore = {}; S.dig(door); p._chore["done"].call()
	ok(S.dug.has(door) and w.tile_at(door) != "d", "open"); ok(SaveGame.write(m), "save"); S.dug.clear(); ok(SaveGame.read(m) and S.dug.has(door), "stays dug")
	w.set("drift", 1.0); p.position = w.center_of(road(m, 0.0, false)); await wait(0.6); var n: int = S.prints.size()
	for i in 5: p.position += Vector2(30, 0); await wait(0.3)
	ok(S.prints.size() >= n + 4, "footprints: %d" % (S.prints.size() - n)); w.drift = 0.0; await wait(0.5); ok(S.prints.is_empty() and S.dug.is_empty(), "gone with the thaw")
