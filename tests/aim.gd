extends "res://tests/base.gd"
## 총 겨누기: 거리, 겨눈 시간, 막 쏘기, 사격 레벨, 조준점 (player.gd의 gun_spread와 mark, crosshair.gd)
func boot() -> Node: return super.boot()
func frames(n: int) -> void:
	for i in n: await process_frame
func ready_gun(p, id: String, held := 9.0, moving := false) -> void:
	p.weapons = {id: 0}; p.equipped = id; p.off_hand = ""; p.mags = {id: 9}; p.gun_mods = {}; p._tuned = {}; p.kick = 0.0; p.drift = 0.0; p.reload_t = 0.0; p._act_cooldown = 0.0; p.moving = moving; p.aiming = held >= 0.0; p.aim_time = maxf(0.0, held); p.wounds = {}
## 이만큼 떨어진 몸통을 백 번에 몇 번 맞히는지 (퍼짐으로 셈해요)
func odds(p, far: float) -> int: return roundi(100.0 * minf(1.0, asin(minf(1.0, 15.0 / far)) / p.gun_spread(p.gun(p.equipped))))
## 가까울수록, 오래 겨눌수록, 사격이 늘수록 잘 맞아요
func spread(m) -> void:
	var p = m.player; p.set_process(false); p.skills = {}; p.perks = {}; p.vit.stress = 0.0; p.vit.drunk = 0.0; p.chill = 0.0; p.tree_level["gun"] = 0
	for id in ["pistol", "mp5", "m4", "rifle", "m24"]:
		var line := ""
		for lv in [0, 5, 10]:
			p.tree_level["gun"] = lv
			for held in [-1.0, 0.01, 0.6, 9.0]: ready_gun(p, id, held); line += "  %d/%s %s" % [lv, held, [60.0, 150.0, 300.0, 600.0].map(func(f): return odds(p, f))]
		print("ODDS ", id, line); p.tree_level["gun"] = 0
	ready_gun(p, "pistol"); var near := odds(p, 120.0); var mid := odds(p, 400.0); var far := odds(p, 700.0); ok(near == 100 and mid < near and far < mid and far > 20, "near %d, far %d, very far %d" % [near, mid, far])
	var was := 9.0
	for t in [-1.0, 0.01, 0.3, 0.8, 1.6]: ready_gun(p, "pistol", t); var s: float = p.gun_spread(p.gun("pistol")); ok(s < was * 0.95, "held %.2f: %.3f" % [t, s]); was = s
	ready_gun(p, "pistol", 9.0, true); ok(p.gun_spread(p.gun("pistol")) > was * 1.15, "walking spoils it")
	ready_gun(p, "pistol", -1.0); ok(odds(p, 60.0) >= 90 and odds(p, 300.0) < 30, "from the hip: %d up close, %d far" % [odds(p, 60.0), odds(p, 300.0)])
	ready_gun(p, "m24", -1.0); var blind := odds(p, 300.0); ready_gun(p, "m24"); ok(blind < 50 and odds(p, 600.0) == 100, "a sniper rifle needs the scope: %d, then sure" % blind)
	was = 9.0
	for lv in [0, 3, 6, 10]: p.tree_level["gun"] = lv; ready_gun(p, "pistol", 0.5); var s: float = p.gun_spread(p.gun("pistol")); ok(s < was * 0.93, "level %d: %.3f" % [lv, s]); was = s
	p.tree_level["gun"] = 0
	# 막 쏘면 흐트러지고, 끊어 쏘면 버텨요
	for id in ["pistol", "m4"]:
		var after := []
		for gap in [0.0, 0.9]:
			ready_gun(p, id); var s0: float = p.gun_spread(p.gun(id))
			for i in 8:
				p.mags[id] = 9; p._act_cooldown = 0.0; p.attack(Vector2.RIGHT); var rest: float = p.gun(id)["cooldown"] + gap; p.kick = maxf(0.0, p.kick - Player.KICK_CALM * rest); p.aim_time = minf(p.aim_time + rest, p.hold_secs(p.gun(id)))
			after.append(p.gun_spread(p.gun(id)) / s0)
		ok(after[0] > 2.0 and after[1] < 1.3, "%s: spraying x%.1f, one at a time x%.1f" % [id, after[0], after[1]])
	# 진짜로 쏴서 세어 봐요
	seed(7); var o: Vector2 = p.position; var z: Zombie = m.make_zombie_at(o + Vector2(60, 0)); z.set_process(false); p.god = true; var hits := []
	for far2 in [70.0, 380.0]:
		for held in [9.0, 0.01]:
			var n := 0
			for i in 150:
				ready_gun(p, "pistol", held); z.position = o + Vector2(far2, 0); var s: float = p.gun_spread(p.gun("pistol")); n += int(p._on_line(Vector2.RIGHT.rotated(randf_range(-s, s)), 430.0).has(z))
			hits.append(n)
	ok(hits[0] == 150 and hits[2] > hits[3] * 2 and hits[2] < 145, "hits of 150: %s" % [hits])
## 커서가 가리킨 몸을 맞히고, 겨눌 때 커서가 조준점으로 바뀌어요
func cross(m) -> void:
	var p = m.player; var w = m.world; var c: Crosshair = m.hud.cross; await frames(3); ok(not c.visible and c.player == p, "no crosshair until I aim")
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
	p.set_process(false); ready_gun(p, "pistol")
	for d in [Vector2(160, -160), Vector2(-160, 160), Vector2(170, 170), Vector2(0, 200)]:
		var z: Zombie = m.make_zombie_at(p.position + d); z.set_process(false); await frames(1); var foot: Vector2 = w.iso(z.position)
		for up in [0.0, 26.0, 48.0]: ok(p.mark_of(foot - Vector2(0, up)) == z.position, "pointing %d up his body" % up)
		z.position = p.position + Vector2(0, 900); var open: Vector2 = p.mark_of(foot - Vector2(0, Player.CHEST)); ok(open.distance_to(p.position + d) < 14.0, "and at chest height with nobody there %s" % open.distance_to(p.position + d)); m.zombies.remove_child(z); z.queue_free()
	await frames(2); ok(c.visible and c.is_visible_in_tree(), "aiming a gun shows it"); p._mark = p.position + Vector2(200, 0); p._mark_key = [Engine.get_process_frames(), p.get_global_mouse_position(), p.position]; ready_gun(p, "pistol", 0.01); var wide := c.aim_gap(); ready_gun(p, "pistol"); ok(c.aim_gap() < wide * 0.6, "it closes: %.0f to %.0f" % [wide, c.aim_gap()])
	p.weapons["axe"] = 90; p.equipped = "axe"; await frames(2); ok(not c.visible, "not for an axe"); ready_gun(p, "shotgun"); await frames(3); ok(c.visible, "a ring for a shotgun"); p.throwing = "bottle"; await frames(2); ok(not c.visible, "nor when throwing"); p.throwing = ""
	p.aiming = false; await frames(2); ok(not c.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the arrow comes back"); ready_gun(p, "m4"); await frames(2); p.dead = true; await frames(2); ok(not c.visible, "gone when I die")
