extends "res://tests/base.gd"
## 사람의 생김새와 움직임에 관한 시험
## 그 사람을 그리고 무게를 실은 다음의 발에서 머리까지: [머리가 앞으로 쏠린 만큼, 키]
func stand_up(m, n: Node2D) -> Array:
	var v: IsoView = m.view; var mesh := IsoView.Mesh2.new(); var foot := v._iso(n.position); mesh.pts = PackedVector2Array([foot, foot + Vector2(0, -50)]); Gait.weigh(v, n, mesh, 0)
	return [mesh.pts[1].x - foot.x, foot.y - mesh.pts[1].y, mesh.pts[0].distance_to(foot)]
## 내딛으면 앞으로 쏠리고, 멈추면 뒤로 버티고, 맞거나 쏘거나 뛰어내리면 몸이 흔들려요
func weigh(m) -> void:
	var o := yard(m, 14, 9); var p = m.player; var v = m.view; m.set_process(false); v.set_process(false); p.set_process(false); m.zombies.process_mode = Node.PROCESS_MODE_DISABLED; p.position = m.world.center_of(o + Vector2i(4, 4)); p.look = Vector2(1, 0); p.set_meta("yaw", 0.0)
	stand_up(m, p); await process_frame; var way := Vector2(1, -1).normalized() * 3.0; var most := 0.0; var end := 0.0; var foot := 0.0
	for i in 60: p.position += way; var a := stand_up(m, p); most = maxf(most, a[0]); end = a[0]; foot = maxf(foot, a[2]); await process_frame
	ok(most > 1.0 and end < most * 0.6, "leans into the first steps: %.2f, then %.2f" % [most, end]); ok(foot < 0.01, "on planted feet"); var back := 0.0
	for i in 10: back = minf(back, stand_up(m, p)[0]); await process_frame
	ok(back < -1.0, "and rocks back when stopping: %.2f" % back); for i in 90: stand_up(m, p); await process_frame
	var tall := []; for i in 50: v._time = i * 0.1; tall.append(stand_up(m, p)[1]); await process_frame
	ok(tall.max() - tall.min() > 0.3 and tall.max() - tall.min() < 2.0, "breathes: %.2f" % (tall.max() - tall.min())); var calm: float = stand_up(m, p)[0]
	p.hurt_flash = 0.2; ok(stand_up(m, p)[0] < calm - 2.0, "flinches when hit"); p.hurt_flash = 0.0; await process_frame
	v.tracer(p.position, p.position + Vector2(100, -100), 0.0); ok(v.kick_of(p) > 0.9 and stand_up(m, p)[0] < calm - 1.0, "a gun shoves the shoulder"); v._time += 1.0; ok(v.kick_of(p) == 0.0, "and it passes")
	p.lift = 0.6; stand_up(m, p); await process_frame; p.lift = 0.0; ok(stand_up(m, p)[1] < 47.0, "knees give on landing: %.1f" % stand_up(m, p)[1]); for i in 60: stand_up(m, p); await process_frame
	ok(stand_up(m, p)[1] > 49.0, "and straighten"); p.sprinting = true; m.world.rain = 0.0; v._bits.clear()
	for i in 40: p.position += way * (-1.0 if i > 20 else 1.0); p.anim_phase += 0.3; stand_up(m, p); await process_frame
	ok(v._bits.size() >= 6, "dust under running feet: %d" % v._bits.size()); p.sprinting = false
	var z = m.make_zombie_at(p.position + Vector2(100, 0)); z.set_process(false); z.runs = false; var sway := []
	for i in 40: z.position += way * 0.4; z.anim_phase += 0.3; sway.append(stand_up(m, z)[0]); await process_frame
	ok(sway.max() - sway.min() > 2.0, "the dead lurch: %.1f" % (sway.max() - sway.min()))
## 사람마다 몸과 머리 모양과 살색이 달라요. 같은 사람은 늘 같아요
func folk(m) -> void:
	var seen := {}; var tones := {}
	for i in 400: var a := Folk.who(i, i % 2 == 0, i % 3 == 0); seen[a[0] + a[-1 if i % 3 else -2]] = true; tones[Folk.skin(i)] = true; if a != Folk.who(i, i % 2 == 0, i % 3 == 0): ok(false, "not the same person twice")
	ok(seen.size() >= 8 and tones.size() == Folk.SKINS.size(), "%d looks, %d skins" % [seen.size(), tones.size()])
	if Art.ready():
		for b in Folk.BODIES:
			ok(Art._people[b]["walk"].size() == 96 and Art._people[b]["run"].size() == 96, b + " walks in twelve frames"); var steps := {}
			for i in 60: steps[Art.frame(b, Vector2.RIGHT, i * TAU / 60.0, true, false, "", 0.0, 0.0)[1]] = true
			ok(steps.size() == 12, "every one of them is used"); for h in Folk.MOPS[b]: for anim in Art._people[b]: ok(Art._people[h].has(anim) or anim.begins_with("legs"), "%s/%s" % [h, anim]) if not Art._people[h].has(anim) else null
			for w in ["w_pipe", "w_bat", "w_katana", "w_rifle"]: for anim in ["bwalk", "brun", "gwalk", "grun"]: if Art._people[w].has(anim): ok(Art._people[w][anim].size() == 96, "%s/%s keeps step" % [w, anim])
	var p = m.player; p.lady = true; p.mane = ""; p.hair = 2.0; ok(Tailor.mop(p) == "h_bob", "a bob"); ok(SaveGame.write(m), "save"); p.lady = false; ok(SaveGame.read(m) and p.lady, "remembered")
	var s := StartScreen.new(); s.main = m; s.lady = true; s.mane = "h_long"; s.tone = 2; var d := s.looks(); p.lady = false; StartScreen.face(p, d); ok(p.lady and Tailor.hair_step(p) == 3 and p.hair_own == 2, "as chosen"); s.free()
	if Figure.ready(): for id in ["one_a", "one_b", "one_c", "one_d", "pistol", "short", "rifle", "long", "bow", "pole", "sword"]: ok(Figure.poses.has(id + "_w") and Figure.poses[id]["layers"].keys().all(func(a: String) -> bool: return a.ends_with("_f") or Figure.poses[id + "_w"]["layers"].has(a)) and ResourceLoader.exists("res://assets/art/pose_%s_w.png" % id), id + " for her")
## 발이 땅에서 미끄러지지 않아요: 걸음은 나아간 거리만큼만 나아가고, 몸은 가는 쪽을 봐요
func steps(m) -> void:
	var c := yard(m, 16, 9); var p = m.player; var w = m.world; p.position = w.center_of(c + Vector2i(1, 7)); p.set_process(false); w.rain = 0.0; w.blizzard = 0.0
	ok(absf(Gait.turn(Gait.WALK / Gait.GROUND, Gait.WALK, 9.0) - TAU) < 0.001, "one turn of the drawing is one pair of steps"); ok(Gait.turn(500.0, 1.0, 0.1) < TAU * 0.3, "legs only go so fast")
	for how in [["walker", Zombie.SPEED_WANDER, false], ["walker", Zombie.SPEED_SHAMBLE, true], ["brute", Zombie.SPEED_WANDER, false], ["kid", 90.0, true]]:
		var z = m.make_zombie_at(w.center_of(c + Vector2i(2, 2)), how[0]); z.set_process(false); z.salt = 0; z._build(); var far := 0.0; var was: Vector2 = z.position; var slid := 0.0; var fast := []; var goal: Vector2 = w.center_of(c + Vector2i(12, 2))
		await process_frame
		for i in 60:
			if i % 6 == 0: await process_frame
			z._walk(1.0 / 60.0, how[1], goal, false); far += z.position.distance_to(was); fast.append(z.position.distance_to(was) * 60.0); slid = maxf(slid, absf(z.look.angle_to(Vector2(z.position.x - was.x - z.position.y + was.y, z.position.x - was.x + z.position.y - was.y)))); was = z.position
		var metres: float = (Gait.REACH if how[2] else Gait.SHAMBLE) * Gait.LIMBS.get(z.build, 1.0); ok(z.striding == how[2] and absf(z.anim_phase - TAU * far * Gait.GROUND / metres) < 0.35, "%s at %d: %.1f turns over %.1f m" % [how[0], how[1], z.anim_phase / TAU, far * Gait.GROUND]); ok(slid < 0.01, "facing the way it goes")
		ok(absf(far - how[1]) < how[1] * 0.15, "no slower for it (%.0f)" % far); ok(how[2] or fast.max() > fast.min() * 1.6, "one lurch at a time: %.0f to %.0f" % [fast.min(), fast.max()]); z.queue_free()
	var f := Friend.new(); f.world = w; f.player = p; f.company = m.company if "company" in m else null; f.set_process(false); f.position = w.center_of(c + Vector2i(2, 4)); m.residents.add_child(f); f.set_process(false)
	for how in [[Friend.WALK, false, Gait.WALK], [Friend.RUN, true, Gait.RUN]]:
		f.position = w.center_of(c + Vector2i(2, 4)); f.anim_phase = 0.0; var from: Vector2 = f.position; for i in 30: f._step(1.0 / 60.0, w.center_of(c + Vector2i(13, 4)), how[0])
		ok(f.running == how[1] and f.anim_phase <= TAU * f.position.distance_to(from) * Gait.GROUND / how[2] + 0.01, "a friend at %d" % how[0])
	p.set_meta("yaw", 0.0); ok(Gait.swing(p, Vector2(1, -1)) == 1.0 and Gait.swing(p, Vector2(-1, 1)) < 0.5, "turning round costs a step")
