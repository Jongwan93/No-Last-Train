extends "res://tests/paint.gd"
## 저절로 쏘는 총과 길을 막는 것 (sentry.gd, snares.gd)
func still(m, at: Vector2, hp := 100.0) -> Zombie:
	var z = m.make_zombie_at(at); z.position = at; z.set_process(false); z.set_physics_process(false); z.health = hp; return z
func used(m) -> void:
	var p = m.player; p.moving = false; Sentry.use(p, m.world.facilities[p.near_cell])
	if p.working(): p._chore["t"] = 999.0; p._work_chore(0.01)
func power(m, o: Vector2i, on: bool) -> void:
	var c := o + Vector2i(7, 7); var w = m.world
	if not w.facilities.has(c): w.place_facility(c, "G")
	w.facilities[c].merge({"on": on, "gas": 1.0, "wear": 1.0}, true)
func open_field(m) -> Vector2i:
	var o := field(m); for y in 8: for x in 8: m.world.set_tile(o + Vector2i(x, y), ","); m.world.set_roof(o + Vector2i(x, y), 0)
	return o

## 문 곁의 높은 터렛
func gate(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; p.stuff.merge({"wire": 20, "steel": 20}); p.parts = 60; var o := open_field(m); power(m, o, true)
	make(m, "u:gategun", o + Vector2i(2, 2), Vector2i.DOWN); ok(Fixture.at(w, o + Vector2i(2, 3)).is_empty() and heard.contains("문"), "only beside a gate: " + heard)
	for x in 7: if x != 4: w.place_barricade(o + Vector2i(x, 5))
	make(m, "u:gategun", o + Vector2i(3, 2), Vector2i.DOWN); var c := o + Vector2i(3, 3); var f := Fixture.at(w, c); ok(not f.is_empty() and f["on"] and p.parts == 54, "up beside the gap: " + heard)
	make(m, "u:gategun", o + Vector2i(4, 2), Vector2i.DOWN); ok(Fixture.at(w, o + Vector2i(4, 3)).is_empty(), "one is enough")
	var z := still(m, w.center_of(o + Vector2i(3, 5)) + Vector2(0, 60), 100.0); await wait(1.0); ok(z.health == 100.0, "empty")
	p.near_cell = c; p.near_kind = "U"; p.ammo = {"9mm": 30}; ok(Sentry.duty(p, f) == "load", "E loads it"); used(m); ok(int(f["n"]) == 30 and p.ammo["9mm"] == 0, "thirty rounds: " + heard); print(Sentry.hint(p, f))
	for i in 40: if is_instance_valid(z) and z.health == 100.0: await wait(0.1)
	ok(not is_instance_valid(z) or z.health < 100.0, "over the barricade"); ok(int(f["n"]) < 30, "%d left" % f["n"]); quiet(m)
	# 집의 벽은 못 뚫어요
	var a: Vector2 = w.center_of(c); w.set_tile(o + Vector2i(1, 2), "f"); ok(Sentry.sees(w, a, a + Vector2(200, 0), true), "sees far")
	# 전기가 없으면
	power(m, o, false); await wait(0.3); ok(not f["powered"], "no power"); z = still(m, a + Vector2(100, 0)); await wait(1.0); ok(z.health == 100.0, "sleeps"); ok(Sentry.hint(p, f).contains("전기 없음"), "says so"); power(m, o, true)
	await wait(0.2); used(m); ok(not f["on"], "off by hand"); used(m); ok(f["on"], "on again"); z.health = 100.0
	# 저장
	var n := int(f["n"]); f["on"] = false; ok(SaveGame.write(m), "save"); ok(SaveGame.read(m), "load"); await wait(1.0); f = Fixture.at(w, c); ok(not f.is_empty() and int(f["n"]) == n and not f["on"], "remembered: %s" % f)
	p.position = w.center_of(o + Vector2i(3, 2)); p.near_cell = c; p.ammo = {}; Fixture.take(p, c); ok(Fixture.at(w, c).is_empty() and p.ammo.get("9mm", 0) == n, "rounds come back")

## 앞마당의 산탄 터렛
func front(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; p.stuff.merge({"wire": 20, "steel": 20}); p.parts = 60; var o := open_field(m); power(m, o, true)
	make(m, "u:yardgun", o + Vector2i(3, 2), Vector2i.DOWN); var c := o + Vector2i(3, 3); var f := Fixture.at(w, c); ok(not f.is_empty() and f["hp"] == 260.0, "set up: " + heard); var a: Vector2 = w.center_of(c)
	f["n"] = 40.0; var two := [still(m, a + Vector2(110, 0), 90.0), still(m, a + Vector2(125, 16), 90.0)]; var behind := still(m, a + Vector2(-190, 0), 90.0); await wait(1.4)
	ok(two.all(func(z): return not is_instance_valid(z) or z.health < 90.0), "one blast, two of them"); ok(is_instance_valid(behind), "the far one can wait"); quiet(m)
	# 두드리는 놈
	f["on"] = false; p.position = a + Vector2(0, 260); p.ghost = true; await wait(0.3); var z = m.make_zombie_at(a + Vector2(36, 4)); z.position = a + Vector2(36, 4); var t := 0.0
	while f["hp"] >= 260.0 and t < 6.0: await wait(0.2); t += 0.2
	ok(f["hp"] < 260.0, "it gets hit: %.0f after %.1fs" % [f["hp"], t]); p.ghost = false; quiet(m)
	f["hp"] = 90.0; p.near_cell = c; p.near_kind = "U"; p.position = a + Vector2(0, -30); ok(Sentry.duty(p, f) == "fix", "E mends"); used(m); ok(f["hp"] == 260.0, "mended")
	var fell := [0]; w.sentry_down.connect(func(_c): fell[0] += 1); Sentry.hit(w, c, 999.0); ok(fell[0] == 1 and Fixture.at(w, c).is_empty(), "knocked over"); var pile: Dictionary = w.loot.get(Vector3i(c.x, c.y, 0), {}).get("items", {}); ok(pile.has("ammo:shell"), "shells on the ground: %s" % pile)

## 차 지붕의 터렛
func car(m) -> void:
	var two = await beside(m, "pickup"); var p = two[0]; var v = two[1]; p.stuff.merge({"steel": 4, "wrench": 1, "wire": 9}, true); p.scrap = 9; p.parts = 9; p.ammo = {"556": 60}
	ok(not Plating.can("motorcycle", "autogun") and Plating.can("van", "autogun"), "not on a motorcycle"); ok(await do_car(p, "자동 터렛", "bolt") == "" and Sentry.on(v), "bolted on"); ok(car_job(p, "기관총 받침")["why"] != "", "one thing on a roof")
	ok(await do_car(p, "터렛 탄 채우기") == "" and Sentry.rounds(v) == 60 and p.ammo["556"] == 0, "loaded")
	var w := Vehicle.new(); w.from_record(JSON.parse_string(JSON.stringify(v.to_record()))); ok(Sentry.rounds(w) == 60 and Sentry.awake(w), "saved %s" % w.armor); w.free()
	quiet(m); var z := still(m, v.position + Vector2(220, 0), 90.0); await wait(1.2); ok(z.health == 90.0, "leaves a sleeping one alone"); z.state = Zombie.State.CHASE
	for i in 30: if is_instance_valid(z) and z.health == 90.0: await wait(0.1)
	ok(not is_instance_valid(z) or z.health < 90.0, "but not one that comes"); ok(Sentry.rounds(v) < 60, "%d left" % Sentry.rounds(v)); quiet(m)
	ok(await do_car(p, "터렛 끄기") == "" and not Sentry.awake(v), "off"); var n := Sentry.rounds(v); z = still(m, v.position + Vector2(90, 0)); z.state = Zombie.State.CHASE; await wait(1.0); ok(Sentry.rounds(v) == n and z.health == 100.0, "quiet"); quiet(m)
	p.weapons["crowbar"] = 90; ok(await do_car(p, "자동 터렛 떼어 내기") == "" and not Sentry.on(v) and p.ammo["556"] == n, "taken off with its rounds")

## 길을 막는 것
func block(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; p.stuff.merge({"sand": 50, "rope": 9, "log": 9, "spike": 9, "mortar": 20, "rebar": 9, "steel": 9, "weldrod": 9, "wire": 20, "welder": 1}, true); p.parts = 20; var o := open_field(m)
	var ids := ["sand", "stakes", "slab", "hedge", "volt"]
	for i in 5:
		var c := o + Vector2i(i, 3); make(m, "s:" + ids[i], c + Vector2i.UP, Vector2i.DOWN)
		ok(w.snares.get(c, {}).get("k", "") == ids[i] and (w.tile_at(c) == "B") == Snares.wall(ids[i]), "%s stands: %s" % [Snares.KINDS[ids[i]]["name"], heard]); ok(w.walkable(c, 0) != Snares.wall(ids[i]), "in the way")
		if Art.ready(): for one in BuildPanel.pics("s:" + ids[i]): ok(Art.has(one), one)
	ok(w.barricade_hp[o + Vector2i(2, 3)] >= 1200.0, "concrete holds")
	# 두드리면
	var z := still(m, w.center_of(o + Vector2i(1, 4))); Snares.struck(w, z, o + Vector2i(1, 3)); ok(z.health < 100.0, "runs itself through"); w.damage_barrier(o + Vector2i(0, 3), 100.0); ok(w.barricade_hp[o + Vector2i(0, 3)] < Snares.KINDS["sand"]["hp"] and Snares.left(w, o + Vector2i(0, 3)) < 0.8, "sand pours out")
	make(m, "s:sand", o + Vector2i(0, 2), Vector2i.DOWN); ok(Snares.left(w, o + Vector2i(0, 3)) >= 1.0, "filled again")
	w.damage_barrier(o + Vector2i(1, 3), 999.0); ok(not w.snares.has(o + Vector2i(1, 3)) and w.tile_at(o + Vector2i(1, 3)) == ",", "gone with its cell")
	# 전기
	var v: Vector2 = w.center_of(o + Vector2i(4, 3)); power(m, o, false); await wait(0.2); z.position = v; z.health = 100.0; z.remove_meta("torn") if z.has_meta("torn") else null; Snares.tread(w, z, v); ok(z.health == 100.0, "dead wire"); power(m, o, true); await wait(0.2); Snares.tread(w, z, v); ok(z.health < 80.0 and z.stun > 1.0, "live wire: %.0f" % z.health)
	p.god = false; p.health = 100.0; p.wounds = {}; p.position = v; Snares.mine(p, v); ok(p.health < 100.0 or not p.wounds.is_empty(), "me too"); p.god = true
	# 차
	var car = car_at(m, "car", w.center_of(o + Vector2i(3, 6))); await wait(0.1); car.heading = Vector2.UP; ok(not car._ground_ok(o + Vector2i(3, 3)) and not car._ground_ok(o + Vector2i(2, 3)), "a car stops at both"); car.queue_free()
	# 저장과 걷기
	ok(SaveGame.write(m), "save"); ok(SaveGame.read(m), "load"); await wait(1.0); ok(w.snares.get(o + Vector2i(2, 3), {}).get("k", "") == "slab" and w.tile_at(o + Vector2i(2, 3)) == "B" and w.barricade_hp[o + Vector2i(2, 3)] >= 1200.0, "remembered")
	p.position = w.center_of(o + Vector2i(2, 2)); p.facing = Vector2i.DOWN; var had: int = p.stuff.get("rebar", 0); Snares.take(p); p._chore["t"] = 999.0; p._work_chore(0.01); ok(w.tile_at(o + Vector2i(2, 3)) == "," and p.stuff.get("rebar", 0) == had + 1, "broken up for the steel")
	Blast.drop(p, w.center_of(o + Vector2i(3, 3)), 90.0, 100.0, 0.05); await wait(0.6); ok(not w.snares.has(o + Vector2i(3, 3)), "blown away")
	p.position = w.center_of(o + Vector2i(4, 5)); m.hud.build.show_cat("guard"); m.build_open = true; await wait(0.3); ok(m.hud.build.shown().size() == 9, "nine in the window: %d" % m.hud.build.shown().size())
