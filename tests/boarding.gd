extends SceneTree
# 탈것에 타고 내리는 몸짓 (boarding.gd)
var fails := 0
var m: Node
var p: Player
var w: WorldMap
var b: Boarding
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c: fails += 1
func wait(t: float) -> void:
	await create_timer(t).timeout
func _initialize() -> void:
	run()
func clear_out() -> void:
	for z in m.zombies.get_children(): z.queue_free()
## 차 한 대가 넉넉히 들어가는 빈 포장길
func yard() -> Vector2:
	var c0 := w.cell_of(p.position)
	for r in range(3, 400):
		for i in 40:
			var c := c0 + Vector2i(Vector2.from_angle(i * TAU / 40) * r)
			var good := true
			for x in range(-4, 5):
				for y in range(-4, 5):
					var at := c + Vector2i(x, y)
					if w.tile_at(at) != "." or w.is_indoor(at) or not w.walkable(at, 0): good = false; break
				if not good: break
			if good: return w.center_of(c)
	return Vector2.INF
func car_at(kind: String, pos: Vector2, dir := 0.0) -> Vehicle:
	var v: Vehicle = m._make_vehicle({"id": "b_" + kind + str(Time.get_ticks_usec()), "kind": kind, "x": pos.x, "y": pos.y, "dir": dir, "fuel": 50.0, "hp": 300.0})
	v.keyed = true
	return v
func run() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	m = load("res://scripts/main.gd").new(); m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	await wait(0.5)
	p = m.player; w = m.world; b = m.boarding; m.people.auto = false; m.events.auto = false
	clear_out(); var at := yard(); ok(at.is_finite(), "open ground")
	if not at.is_finite(): quit(1); return
	for v in m.vehicles.get_children(): if v.position.distance_to(at) < 900.0: v.queue_free()
	p.position = at; await wait(0.4); clear_out()
	if part.begins_with("every"): await every(at, int(part.trim_prefix("every")))
	elif part == "art": art()
	elif part == "folk": await folk(at)
	else: await rules(at)
	print("DONE ", part, " FAILS ", fails)
	quit(fails)
## 모든 탈것: 타는 몸짓이 끝까지 가고, 내리면 차 곁의 설 수 있는 자리에 서요
func every(at: Vector2, n: int) -> void:
	var kinds := (Boarding.DOORS.keys() + Boarding.HOPS.keys()).filter(func(k): return k != "boat")
	for i in range(n, kinds.size(), 8):
		var kind: String = kinds[i]
		var v := car_at(kind, at, 0.6 * i)
		p.position = Boarding.at(v, Vector2(v.stats()["len"] * -0.5 - 0.9, 0.0)); await wait(0.1); clear_out()
		p.near_vehicle = v; p.vehicle = null
		ok(p.use_vehicle() and p.vehicle == v and b.busy(p) and b.exposed(p) and b.holds(v), kind + ": sets off for the door")
		var seen := {}; var t := 0.0; var open := 0.0
		while b.busy(p) and t < 5.0:
			seen[b.acts[p].step] = true; open = maxf(open, b.swing_of(v, b.acts[p].door)); await process_frame; t += root.get_process_delta_time()
		var leaf: bool = Boarding.DOORS.has(kind) and Boarding.doors_of(v)[0][5] != ""
		ok(t < 3.8 and seen.has("climb") and (not leaf or open > 0.8 and seen.has("shut")) and not b.exposed(p) and not b.holds(v), "%s: in after %.1fs" % [kind, t])
		ok(p.dismount() and b.busy(p) and p.vehicle == null and p.can_stand_here() and v.gap_to(p.position) < 110.0, "%s: steps out %.0f away" % [kind, v.gap_to(p.position)])
		t = 0.0
		while (b.busy(p) or b.ajar.has(v)) and t < 5.0: await process_frame; t += root.get_process_delta_time()
		ok(t < 3.4 and not b.busy(p) and not b.ajar.has(v), "%s: out and shut after %.1fs" % [kind, t])
		v.rider = null; m.vehicles.remove_child(v); v.queue_free(); await process_frame
## 탈 수 있는 것은 모두 표에 있고, 그림도 모두 구워져 있어요
func art() -> void:
	var none := []
	for kind: String in Vehicle.KINDS:
		if not Boarding.DOORS.has(kind) and not Boarding.HOPS.has(kind) and not Vehicle.KINDS[kind].get("towed", false): none.append(kind)
	print("no motion: ", none)
	ok(none.all(func(k): return k in ["trailer", "bigtrailer", "auto", "cannon", "howitzer"]), "everything you can ride is covered")
	var gone := []
	for kind: String in Boarding.DOORS:
		var n := 16 if kind in ["helicopter", "plane"] else 32
		for d: Array in Boarding.DOORS[kind]["doors"]:
			if d[5] == "": continue
			for i in 64:
				if not Art.has("v_door_%s_%s/%d" % [d[5], "l" if d[1] < 0 or d[4] == "hatch" else "r", i]) and not Art.has("v_door_%s_%s/%dp" % [d[5], "l" if d[1] < 0 or d[4] == "hatch" else "r", i]): gone.append([kind, d[0], i])
			if d[4] == "hatch": continue
			var inside := 0
			for i in n:
				inside += int(Art.has("v_in_%s_%s/%d" % [kind, d[0], i]))
				var a: float = float(i) / n * TAU
				if (cos(a) - sin(a)) * d[1] > 0.0 and not Art.has("v_jamb_%s_%s/%d" % [kind, d[0], i]) and not Art.has("v_jamb_%s_%s/%dp" % [kind, d[0], i]): gone.append([kind, d[0], "jamb", i])
			if inside < n / 3: gone.append([kind, d[0], "inside", inside])
	ok(gone.is_empty(), "all the doors are drawn: %s" % str(gone.slice(0, 8)))
	for s: String in ["carlatch", "cardoor", "carslide"]: ok(ResourceLoader.exists("res://assets/sound/%s_0.ogg" % s), s)
## 조수석과 뒷자리
func folk(at: Vector2) -> void:
	var v := car_at("car", at); p.position = Boarding.at(v, Vector2(0.2, -1.6)); await wait(0.2)
	var f = m.company.meet(Boarding.at(v, Vector2(0.4, 1.7))); f.wild = false
	var g = m.company.meet(Boarding.at(v, Vector2(-0.8, 1.9))); g.wild = false
	await wait(0.2); clear_out()
	p.near_vehicle = v; ok(p.use_vehicle(), "I get in"); var doors := {}; var t := 0.0
	while t < 5.0 and (b.busy(p) or b.busy(f) or b.busy(g) or not f.inside or not g.inside):
		for who in b.acts: doors[who] = Boarding.doors_of(v)[b.acts[who].door][0]
		await process_frame; t += root.get_process_delta_time()
	print(doors.values(), " %.1fs" % t)
	ok(doors.get(p) == "fl", "I use the driver's door"); ok(f.inside and g.inside and t < 4.5, "both are aboard")
	ok("fr" in [doors.get(f), doors.get(g)] and ("rl" in [doors.get(f), doors.get(g)] or "rr" in [doors.get(f), doors.get(g)]), "one in front, one behind")
	ok(p.dismount(), "I get out"); await process_frame; await process_frame; var back := {}
	for who in b.acts: back[who] = Boarding.doors_of(v)[b.acts[who].door][0]
	print(back.values()); ok(back.get(f) == doors.get(f) and back.get(g) == doors.get(g) and back.get(p) == "fl", "each by the same door")
	await wait(2.0); ok(not f.inside and not g.inside and f.visible and b.acts.is_empty() and b.ajar.is_empty(), "all out, doors shut")
	ok(w.can_stand(f.position, 8.0, 0) and w.can_stand(g.position, 8.0, 0), "on firm ground")
	# 아이들
	f.queue_free(); g.queue_free(); var s: Survivor = m.people.meet("kids", Boarding.at(v, Vector2(-0.3, -1.9))); await wait(0.3); s.mind["follow"] = true; s.mind["near"] = true
	p.position = Boarding.at(v, Vector2(0.2, -1.6)); p.near_vehicle = v; ok(p.use_vehicle(), "with the children"); doors = {}; t = 0.0
	while t < 5.0 and (b.busy(p) or b.busy(s) or b.busy(s.mind["sib"]) or not s.inside or not s.mind["sib"].inside):
		for who in b.acts: doors[who] = Boarding.doors_of(v)[b.acts[who].door][0]
		await process_frame; t += root.get_process_delta_time()
	print(doors.values(), " %.1fs" % t); ok(s.inside and s.mind["sib"].inside and doors.has(s) and doors.has(s.mind["sib"]), "the children climb in too")
	p.dismount(); await wait(2.5); ok(not s.inside and s.visible and s.mind["sib"].visible, "and out")
## 타는 동안의 규칙
func rules(at: Vector2) -> void:
	var v := car_at("car", at); p.position = Boarding.at(v, Vector2(0.2, -1.6)); await wait(0.2); clear_out()
	p.near_vehicle = v; p.use_vehicle(); Input.action_press("ui_up"); await wait(0.3)
	ok(b.busy(p) and v.speed == 0.0, "does not move while I climb in"); var h: float = p.health; p.hurt(5.0); ok(p.health < h, "the car does not cover me yet"); Input.action_release("ui_up")
	await wait(1.6); ok(not b.busy(p), "seated"); p.health = p.max_health(); h = p.health; p.hurt(5.0); ok(p.health == h, "now it does")
	# 타다 말기
	p.dismount(); await wait(1.6); p.near_vehicle = v; p.use_vehicle(); await wait(0.1); ok(b.busy(p) and p.dismount() and p.vehicle == null and not b.exposed(p), "can give up half way"); await wait(1.0); ok(not b.busy(p) and b.ajar.is_empty(), "and the door shuts")
	# 운전석 쪽이 막히면 조수석으로
	v.heading = Vector2.RIGHT; var wall := car_at("truck", Boarding.at(v, Vector2(0.2, -1.15))); wall.heading = Vector2.RIGHT; wall.update_parking(); await wait(0.2)
	p.position = Boarding.at(v, Vector2(0.4, 1.6)); p.near_vehicle = v; p.use_vehicle(); ok(b.busy(p) and Boarding.doors_of(v)[b.acts[p].door][0] == "fr", "round by the passenger door"); await wait(2.0)
	p.dismount(); ok(v.gap_to(p.position) < 80.0 and Boarding.to_car(v, p.position).y > 0.0, "and out the same way"); await wait(2.4)
	wall.queue_free(); await wait(0.1)
	# 가까운 문으로 타서 운전석으로 옮겨 앉아요
	p.position = Boarding.at(v, Vector2(-0.75, 1.2)); p.near_vehicle = v; p.use_vehicle(); ok(Boarding.doors_of(v)[b.acts[p].door][0] == "rr", "the back door is nearer"); var seen := {}; var t := 0.0
	while b.busy(p) and t < 5.0: seen[b.acts[p].step] = true; await process_frame; t += root.get_process_delta_time()
	ok(seen.has("over") and t < 3.5, "and I climb over to the wheel (%.1fs)" % t); p.dismount(); ok(Boarding.doors_of(v)[b.acts[p].door][0] == "fl", "out by my own door"); seen = {}; t = 0.0
	while b.busy(p) and t < 5.0: seen[b.acts[p].step] = true; await process_frame; t += root.get_process_delta_time()
	ok(seen.has("shut") and not b.ajar.has(v) or b.swing_of(v, 0) < 0.2, "I push it shut behind me")
	# 달리다가 내리면 먼저 세워요
	p.near_vehicle = v; p.use_vehicle(); await wait(2.0); v.speed = 150.0; p.use_vehicle(); await process_frame; ok(p.vehicle == v and v.speed > 60.0, "brakes first (%.0f)" % v.speed); t = 0.0
	while p.vehicle != null and t < 5.0: await process_frame; t += root.get_process_delta_time()
	ok(p.vehicle == null and b.busy(p) and t < 4.2, "then gets out after %.1fs" % t); await wait(1.8)
	# 움직이는 차에는 몸짓 없이
	v.speed = 200.0; ok(not b.enter(p, v, p.position, 0), "no motion at speed"); v.speed = 0.0
	# 죽거나 차가 사라져도 남지 않아요
	p.near_vehicle = v; p.use_vehicle(); await wait(0.1); v.rider = null; p.vehicle = null; v.queue_free(); await wait(0.2); ok(b.acts.is_empty() and b.ajar.is_empty(), "nothing left behind when the car is gone")
