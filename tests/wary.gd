extends "res://tests/people.gd"
## 길에서 만나는 사람들의 조심성 (wary.gd)
func lot(m) -> Vector2i:
	var c := yard(m, 15, 9); var p = m.player; p.god = true; m.people.auto = false;
	for y in 9: for x in 15: m.world.set_tile(c + Vector2i(x, y), ",")
	p.position = m.world.center_of(c + Vector2i(7, 8)); await wait(0.5); clear_out(m); return c
func still(m, at: Vector2) -> Zombie:
	var z = m.make_zombie_at(at); z.runs = false; z.state = Zombie.State.WANDER; z._wait = 99.0; z.target = at; return z
## 뒤지러 다니는 사람: 저들 곁을 비켜 가고, 먼저 안 덤벼요
func sneak(m) -> void:
	var c: Vector2i = await lot(m); var w = m.world; var z := still(m, w.center_of(c + Vector2i(7, 4))); z.set_process(false)
	var s = m.people.meet("trade", w.center_of(c + Vector2i(1, 4))); s.duty = "roam"; m.people.set_process(false); s.go = w.center_of(c + Vector2i(13, 4)); s.pace = 120.0
	var least := INF; var hushed := false
	for i in 200:
		await wait(0.1); least = minf(least, s.position.distance_to(z.position)); hushed = hushed or float(s.get_meta("hush", 1.0)) <= 0.5
		if s.position.distance_to(s.go) < 40.0: break
	ok(z.health >= z.max_health, "never touched it"); ok(least > 75.0, "gave it a wide berth (%.0f)" % least); ok(hushed, "held their breath"); ok(s.position.distance_to(s.go) < 60.0, "and got there (%.0f)" % s.position.distance_to(s.go)); s.queue_free()
## 들키면 달아나고, 잡히면 밀쳐 내요
func flee(m) -> void:
	var c: Vector2i = await lot(m); var w = m.world; m.people.set_process(false); m.player.position = w.center_of(c + Vector2i(1, 8)) + Vector2(0, 2000)
	var s = m.people.meet("need", w.center_of(c + Vector2i(4, 4))); s.go = Vector2.INF; var z := still(m, s.position + Vector2(95, 0)); z._wait = 0.0; z.alert(s.position); var far := 0.0
	for i in 40: await wait(0.1); far = maxf(far, s.position.distance_to(z.position))
	ok(far > 150.0, "ran from it (%.0f)" % far); ok(z.health > z.max_health * 0.6, "did not stand and fight (%.0f)" % z.health); z.queue_free(); s.queue_free(); await wait(0.1)
	s = m.people.meet("need", w.center_of(c + Vector2i(7, 4))); s.go = Vector2.INF; z = still(m, s.position + Vector2(30, 0)); var gap := 0.0
	for i in 6: await wait(0.1); gap = maxf(gap, s.position.distance_to(z.position))
	ok(gap > 55.0, "shoved it off (%.0f)" % gap); ok(z.health < z.max_health and z.health > 50.0, "a shove, not a kill (%.0f)" % z.health); z.queue_free(); s.queue_free()
## 오는 길에 뒤지고, 도움을 기다리는 사람은 숨어 있어요
func chores(m) -> void:
	var c: Vector2i = await lot(m); var w = m.world; m.people.set_process(false); var found := false
	# 빈 들판일 수도 있으니 뒤질 만한 것을 둘레에 놓아요
	for y in range(-20, 21, 4): for x in range(-20, 21, 4): if w.is_open(c + Vector2i(x, y)) and not Rect2i(0, 0, 15, 9).has_point(Vector2i(x, y)): w.set_tile(c + Vector2i(x, y), "x")
	for i in 8:
		var s = m.people.meet("trade"); if s == null: continue
		if s.nerve != null and not s.nerve.chores.is_empty():
			found = true; var at: Vector2 = s.nerve.chores[0]; s.position = at + Vector2(3, 0); var dug := false
			for k in 12: await wait(0.1); dug = dug or s.nerve.rummaging()
			ok(dug, "rummages on the way"); s.queue_free(); break
		s.queue_free()
	ok(found, "has something to look for"); var f = m.company.meet(w.center_of(c + Vector2i(5, 4))); f.health = 30.0; var z := still(m, f.position + Vector2(130, 0)); z.set_process(false); await wait(1.5)
	ok(z.health >= z.max_health and f.health > 20.0, "the hurt one keeps quiet"); f.wild = false; await wait(0.2); ok(f.nerve == null and not f.has_meta("hush"), "then follows me"); f.queue_free()
## 사냥꾼: 강하고, 잡으러 다니고, 같이 잡으면 나눠요
func cull(m) -> void:
	var c: Vector2i = await lot(m); var w = m.world; var p = m.player; var P = m.people; var s = P.meet("cull", p.position + Vector2(70, -40)); await wait(0.7)
	ok(s.gun and s.helmet and s.health > Survivor.HP * 2.0, "built for it (%.0f)" % s.health); ok(s.mind["said"], "says hello"); s.position = p.position + Vector2(50, 0); await wait(0.3); ok(P.touch(), "talk"); print(m.ask.text())
	var x: float = p.tree_xp.get("gun", 0.0) if "tree_xp" in p else 0.0; m.ask.pressed(2, false); ok(m.ask.line != "", "a lesson"); m.ask.pressed(1, false); ok(s.mind["kind"] == "hunt", "off we go"); m.close_text()
	var all := []; for i in 5: all.append(still(m, w.center_of(c + Vector2i(2 + i * 2, 1))))
	var hp: float = s.health
	for i in 220:
		await wait(0.1); all = all.filter(func(z): return is_instance_valid(z) and not z.is_queued_for_deletion())
		if all.is_empty(): break
	ok(all.is_empty(), "five down (%d left, %d counted)" % [all.size(), s.nerve.kills]); ok(s.health > hp * 0.7, "hardly a scratch (%.0f)" % s.health)
	clear_out(m); var n: int = p.get_item("ammo:9mm"); s.mind["left"] = 0.0
	for i in 40:
		await wait(0.1); clear_out(m)
		if s.mind["kind"] == "done": break
	ok(s.mind["kind"] == "done" and p.get_item("ammo:9mm") > n, "shared out (%d)" % (p.get_item("ammo:9mm") - n))
