extends "res://tests/survival.gd"
## 기술: 갈래와 길, 새 기술의 효과, 기술 창, 머리 위에 뜨는 글 (skills.gd, skill_panel.gd, thought.gd)
func rich(p, level := 9, points := 20) -> void:
	for t in Skills.ORDER:
		if t == "freerun": p.fr_level = level; p.skill_points = points
		else: p.tree_level[t] = level; p.tree_points[t] = points
	p.skills.clear(); p.traits = []; p.refresh_perks()
func no_of(tree: String, id: String) -> int:
	return Skills.list(tree).map(func(s): return s["id"]).find(id)
func grab(p, tree: String, id: String) -> bool:
	p.learn_in(tree, no_of(tree, id)); return p.has_skill(id)
## 표와 그림이 맞는지
func tree(m) -> void:
	var ids := {}; var bad := []
	for t in Skills.ORDER:
		ok(Skills.trunk(t).size() in ([7] if t in Skills.ARMS else [5, 6]) and Skills.TREES[t]["paths"].size() == 2 and Skills.TREES[t]["paths"].all(func(w): return w["skills"].size() == (8 if t in ["blade", "axe"] else 6 if t == "medic" else 4 if t in Skills.ARMS else 3)), t + " forks in two")
		if Art.ready() and not (Glyphs.has("tree_" + t) and Glyphs.has("path_%s0" % t) and Glyphs.has("path_%s1" % t)): bad.append(t)
		for s in Skills.list(t):
			if ids.has(s["id"]): bad.append("twice " + s["id"])
			ids[s["id"]] = true
			if Art.ready() and not Glyphs.has(s["id"]): bad.append("no icon " + s["id"])
			if Skills.path_of(t, s["id"]) >= 0 and (s["need"] < 5 or s["perks"].is_empty()): bad.append("empty " + s["id"])
	if Art.ready():
		for t in Traits.LIST: if not Glyphs.has("t_" + t): bad.append("no icon t_" + t)
		for v in Books.ORDER: if not Glyphs.has("v_" + v): bad.append("no icon v_" + v)
	ok(ids.size() == 183 and bad.is_empty(), "%d skills, all drawn %s" % [ids.size(), bad])
	# 새 효과는 어디선가 쓰여야 해요
	var code := ""
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd") and not f in ["skills.gd", "traits.gd"]: code += FileAccess.get_file_as_string("res://scripts/" + f)
	for t in Skills.ORDER: for s in Skills.list(t): for k in s.get("perks", {}): if not code.contains(('perk_f("%s"' % k) if not "." in k else ('arm_f("%s"' % k.get_slice(".", 1))): bad.append(k)
	ok(Gear.MELEE.keys().all(func(id): return (Gear.school(id) in Skills.ARMS) != (id == "fists")) and Gear.school("bat+nail+grip") == "blunt" and Gear.school("pistol") == "", "every weapon belongs to a tree")
	ok(bad.is_empty(), "every effect is used %s" % [bad])
## 길은 하나만, 차례대로. 끝내고 나면 다른 길도
func paths(m) -> void:
	quiet(m); var p = m.player
	for t in Skills.ORDER:
		rich(p, 9); var a: Array = Skills.TREES[t]["paths"][0]["skills"]; var b: Array = Skills.TREES[t]["paths"][1]["skills"]
		var early := grab(p, t, a[1]["id"]); var one := grab(p, t, a[0]["id"]); var other := grab(p, t, b[0]["id"])
		ok(not early and one and not other, t + ": in order, one path")
		if a.size() > 3 and a[3]["need"] == 11:
			grab(p, t, a[1]["id"]); grab(p, t, a[2]["id"]); ok(not grab(p, t, a[3]["id"]) and not grab(p, t, b[0]["id"]), t + ": the last waits for 11"); p.tree_level[t] = 11; ok(grab(p, t, a[3]["id"]), t + ": learned at 11")
		for s in a: if s["need"] <= p.level_of(t): grab(p, t, s["id"])
		ok(p.has_skill(a[2]["id"]) and not grab(p, t, b[0]["id"]), t + ": still closed at 9")
		if t == "freerun": p.fr_level = Skills.BOTH
		else: p.tree_level[t] = Skills.BOTH
		ok(grab(p, t, b[0]["id"]) and p.points_of(t) == 20 - a.size() - 1, t + ": opens at %d" % Skills.BOTH)
	rich(p, 4); ok(not grab(p, "life", "big_harvest") and grab(p, "life", "forager"), "level first"); rich(p, 9, 0); ok(not grab(p, "life", "soil"), "and a point")
	# 저장, 예전 저장, 일지, 새 사람
	rich(p, 6, 3); grab(p, "life", "soil"); grab(p, "medic", "field_medic"); p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m) and p.has_skill("field_medic") and p.tree_level["life"] == 6 and p.tree_points["life"] == 2 and p.tree_points["medic"] == 2 and p.perk_f("germ", 1.0) == 0.5, "kept")
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.to_save())); for k in ["tree_level", "tree_xp", "tree_points"]: for t in ["life", "medic", "mind"]: d[k].erase(t)
	p.from_save(d); ok(p.tree_level["life"] == 0 and p.tree_points["medic"] == 0 and p.tree_level["mind"] == 0 and p.tree_level["might"] == 6, "an old save still opens")
	# 전투가 한 갈래이고 의술이 생활에 들어 있던 저장: 레벨은 물려받고, 안 배운 만큼 포인트를 돌려받아요
	d["tree_level"] = {"combat": 7, "stealth": 1, "engineer": 0, "trade": 0, "life": 5}; d["tree_xp"] = {"combat": 20.0, "life": 3.0}; d["tree_points"] = {"combat": 1, "life": 1}; d["skills"] = ["heavy_blow", "tough", "steady_aim", "snap_shot", "hard_hit", "clean_dress", "soil"]
	p.from_save(d); ok([p.tree_level["might"], p.tree_points["might"], p.tree_level["gun"], p.tree_points["gun"], p.tree_xp["gun"]] == [7, 6, 7, 4, 20.0], "combat becomes two: %s %s" % [p.tree_level, p.tree_points])
	ok(p.tree_level["medic"] == 5 and p.tree_points["medic"] == 4 and p.tree_level["life"] == 5 and p.tree_points["life"] == 4 and p.has_skill("hard_hit") and not p.tree_level.has("combat"), "and so does living")
	var diary := {"combat": 4, "life": 2}; Skills.inherit(diary); ok(diary == {"might": 4, "gun": 4, "life": 2, "medic": 2, "blade": 2, "spear": 2, "blunt": 2, "axe": 2 }, "an old diary too")
	# 도검과 도끼의 길이 손으로 나뉘기 전의 저장: 길에서 배운 것만 돌려받아요
	rich(p, 8, 1); grab(p, "axe", "split_blow"); p.skills["coup"] = true; p.skills["first_chop"] = true; var was: Dictionary = JSON.parse_string(JSON.stringify(p.to_save())); was.erase("hands"); p.from_save(was); ok(p.has_skill("split_blow") and not p.has_skill("coup") and p.tree_points["axe"] == 2, "choose the hand again: %d" % p.tree_points["axe"]); p.skills["coup"] = true; p.from_save(JSON.parse_string(JSON.stringify(p.to_save()))); ok(p.has_skill("coup"), "but only once")
	# 무기 기술이 근력에 들어 있던 저장 (162단계)
	d["tree_level"] = {"might": 8.0, "gun": 3.0, "medic": 1.0, "life": 1.0, "mind": 0.0}; d["tree_xp"] = {"might": 5.0}; d["tree_points"] = {"might": 1.0, "gun": 1.0}; d["skills"] = ["heavy_blow", "tough", "flurry", "thick_skin", "finisher"]
	p.from_save(d); ok(p.tree_level["might"] == 8 and p.tree_points["might"] == 6 and p.skills.keys() == ["tough", "thick_skin"] and Skills.ARMS.all(func(t): return p.tree_level[t] == 4 and p.tree_points[t] == 4) and p.tree_points["gun"] == 1, "strength gives its weapon skills back: %s %s" % [p.tree_level, p.tree_points])
	p.tree_level["life"] = 6; m.admin.learn_all(); ok(Skills.ORDER.all(func(t): return Skills.list(t).all(func(s): return p.has_skill(s["id"]))), "admin learns both paths")
	p.become("새사람", p.position); ok(p.skills.is_empty() and p.tree_level["life"] == 0 and p.perk_f("wary", 1.0) == 1.0, "a new person starts over")
## 새 효과들
func effects(m) -> void:
	quiet(m); m.events.auto = false; var p = m.player; var w = m.world; p.position = w.center_of(yard(m, 9, 9) + Vector2i(4, 4)); await wait(0.3); quiet(m); rich(p, 12)
	var loud: Array = [0.0]; w.noise.connect(func(_at, r): loud[0] = maxf(loud[0], r))
	var hit := func(chasing: bool) -> float:
		var z = m.make_zombie_at(p.position + Vector2(24, 0))
		z.set_process(false); z.set_physics_process(false); z.health = 9999.0; z.state = Zombie.State.CHASE if chasing else Zombie.State.WANDER
		p.weapons = {"club": 60}; p.equipped = "club"; p._act_cooldown = 0.0; p.swing_t = 0.0; p.stamina = 100.0; loud[0] = 0.0; p.attack(Vector2.RIGHT); z.free(); return loud[0]
	var plain: float = hit.call(false); for id in ["far_throw", "choke"]: grab(p, "stealth", id)
	var soft: float = hit.call(false); var seen: float = hit.call(true); ok(plain > 0.0 and soft < plain * 0.4 and seen > plain * 0.9, "a silent kill: %.0f, %.0f, seen %.0f" % [plain, soft, seen])
	# 짚라인 재료, 의뢰, 차 고치기
	ok(p.zip_need() == Player.ZIP_COST, "dear"); for id in ["cat_land", "high_pipe", "rigger"]: grab(p, "freerun", id)
	ok(p.zip_need() == {"part": 1, "scrap": 1} and p.perk_f("pipe_add", 0.0) == 2.0, "cheap"); 
	var v: Vehicle = get_nodes_in_group("vehicles")[0]
	v.hp = 10.0; v.repair(); var once: float = v.hp - 10.0; v.hp = 10.0; v.repair(2.0); ok(v.hp - 10.0 > once * 1.5 or v.hp == Vehicle.KINDS[v.kind]["hp"], "mends twice: %.0f, %.0f" % [once, v.hp - 10.0])
	# 생활: 고기, 소독, 배우는 만큼 오르는지
	p.stuff = {}; p.weapons = {"knife": 50}; var a = m.wildlife.make("deer", p.position + Vector2(20, 0), 5, {}); a.hurt(9999.0); var xp: float = p.tree_xp["life"]; p.carve(a); var n: int = p.stuff["meat"]
	for id in ["carver", "dry_throat", "tracker"]: grab(p, "life", id)
	grab(p, "medic", "field_medic")
	p.stuff = {}; a = m.wildlife.make("deer", p.position + Vector2(20, 0), 6, {}); a.hurt(9999.0); p.carve(a); ok(p.stuff["meat"] == n + 2 and p.tree_xp["life"] > xp, "more meat: %d, %d" % [n, p.stuff["meat"]])
	var germs := 0
	for i in 2000: var cut := wound(); p.vit.on_wound(cut, ""); germs += int(cut.has("germ"))
	ok(germs > 110 and germs < 260, "wounds fester half as often: %d of 2000" % germs)
	p.wounds = {"l_hand": wound()}; p.bandages = 1; xp = p.tree_xp["medic"]; p.use_bandage(); ok(p.tree_xp["medic"] == xp + 5.0, "bandaging teaches")
	p.tree_level["life"] = 0; p.tree_xp["life"] = 0.0; p.tree_points["life"] = 0; p.gain_tree_xp("life", 41.0); ok(p.tree_level["life"] == 1 and p.points_of("life") == 1, "level up")
## 근력, 사격, 의술의 새 효과
func split(m) -> void:
	quiet(m); m.events.auto = false; var p = m.player; var w = m.world; var v = p.vit; p.position = w.center_of(yard(m, 9, 9) + Vector2i(4, 4)); await wait(0.3); quiet(m); p.set_process(false); rich(p, 12)
	var foe := func(at: float) -> Node2D:
		var z = m.make_zombie_at(p.position + Vector2(at, 0)); z.set_process(false); z.set_physics_process(false); z.health = 9999.0; z.state = Zombie.State.WANDER; return z
	# 근력: 힘이 덜 들고, 맞은 놈이 밀려나요
	var swing := func() -> Array:
		var z = foe.call(24.0); p.weapons = {"club": 60}; p.equipped = "club"; p._act_cooldown = 0.0; p.swing_t = 0.0; p.stamina = 100.0; var at: Vector2 = z.position; p.attack(Vector2.RIGHT); var out := [100.0 - p.stamina, z.position.distance_to(at)]; z.free(); return out
	var a: Array = swing.call(); for id in ["push_off", "iron_arm"]: grab(p, "might", id)
	var b: Array = swing.call(); ok(b[0] < a[0] * 0.7, "easier: %s, %s" % [a, b]); var cap: float = p.carry_max(); grab(p, "might", "strong_back"); ok(p.carry_max() == cap + 5.0, "carries more")
	# 사격: 하나를 더 꿰뚫고, 멀리 닿고, 못 본 놈에게 세게
	p.weapons = {"pistol": 1}; p.equipped = "pistol"; var g: Dictionary = p.gun("pistol").duplicate()
	var fire := func() -> Array:
		var zs: Array = [foe.call(40.0), foe.call(80.0)]; p.mags = {"pistol": 5}; p.reload_t = 0.0; p._act_cooldown = 0.0; p.swing_t = 0.0; p.kick = 0.0; p.drift = 0.0; p.aiming = true; p.aim_time = 9.0; p.attack(Vector2.RIGHT); var out: Array = zs.map(func(z): return 9999.0 - z.health); for z in zs: z.free()
		return out
	a = fire.call(); for id in ["far_eye", "punch_through", "first_round", "steady_wrist"]: grab(p, "gun", id)
	b = fire.call(); var n: Dictionary = p.gun("pistol"); ok(a[0] > 0.0 and a[1] == 0.0 and b[1] > 0.0 and is_equal_approx(b[0], a[0] * 1.6), "shoots through: %s, %s" % [a, b])
	ok(n["range"] > g["range"] * 1.2 and n["recoil"] < g["recoil"] and Gear.WEAPONS["pistol"]["range"] == g["range"], "the gun in my hand, not the table"); p.aiming = false
	# 의술: 피, 아무는 빠르기, 약, 약초
	p.wounds = {"l_arm": wound()}; p.wounds["l_arm"]["bleed"] = 1.0; var blood: float = p.bleeding(); grab(p, "medic", "stanch"); ok(is_equal_approx(p.bleeding(), blood * 0.6), "bleeds less")
	var dull := func() -> float: v.dull = 0.0; p.stuff = {"painkiller": 1}; v.use("painkiller"); return v.dull
	var once: float = dull.call(); grab(p, "medic", "dosage"); ok(is_equal_approx(dull.call(), once * 1.5), "pills last")
	grab(p, "medic", "saver"); var kept := 0
	for i in 400: p.stuff = {"antibiotic": 1}; v.use("antibiotic"); kept += int(p.stuff.has("antibiotic"))
	ok(kept > 95 and kept < 175, "and last longer in the box: %d of 400" % kept)
	for id in ["immune", "herbal", "last_cure"]: grab(p, "medic", id)
	p.wounds = {"chest": wound()}; p.wounds["chest"]["germ"] = 90.0; p.stuff = {"poultice": 5}; v.clean("chest", "poultice"); ok(not p.wounds["chest"].has("germ"), "herbs clean a wound")
	Difficulty.infect_pct = 100; v.shield = 0.0; v.beaten = 0; var sick := 0
	for i in 4000: v.infected = false; v.on_wound(wound(), "zombie"); sick += int(v.infected)
	ok(sick > 110 and sick < 260, "half as likely to catch it: %d of 4000" % sick); v.reset()
	rich(p, 12); p.wounds = {"chest": wound()}; p.wounds["chest"]["sev"] = 60.0; p.health = 100.0; var top: float = p.health_cap(); for id in ["field_medic", "steady_knife", "life_hand", "mend"]: grab(p, "medic", id)
	ok(p.health_cap() > top and is_equal_approx(p.perk_f("heal_speed", 1.0), 1.3 * 1.2 * 1.4), "wounds weigh less")
	var hp := func() -> float: v.reset(); p.wounds = {}; p.bandages = 2; p.health = 100.0; v.cut_off("l_hand"); return 100.0 - p.health
	ok(hp.call() < 20.0, "a steady knife"); v.reset()
	var h0: float = p.hunger; p.wounds = {}; p.hunger = 10.0; v.thirst = 10.0; for i in 20: p._update_body(1.0)
	var slow: Array = [p.hunger - 10.0, v.thirst - 10.0]; grab(p, "life", "thrifty"); grab(p, "life", "dry_throat"); p.hunger = 10.0; v.thirst = 10.0; for i in 20: p._update_body(1.0)
	ok(p.hunger - 10.0 < slow[0] * 0.85 and v.thirst - 10.0 < slow[1] * 0.8, "eats and drinks less %s" % [slow])
## 지능: 경험치, 책, 넓어지는 지도
func mind(m) -> void:
	quiet(m); var p = m.player; var a = m.maps; var plan = m.world.plan; await wait(0.6); p.set_process(false); a.set_process(false); rich(p, 0, 0); p.tree_xp["might"] = 0.0; p.tree_xp["mind"] = 0.0
	p.gain_tree_xp("might", 10.0); ok(p.tree_xp["might"] == 10.0 and p.tree_xp["mind"] == 0.0, "as it was")
	rich(p, 12); for id in ["quick_study", "memory", "digest"]: grab(p, "mind", id)
	p.tree_xp["might"] = 0.0; p.fr_xp = 0.0; p.gain_tree_xp("might", 10.0); p.gain_tree_xp("freerun", 10.0); ok(is_equal_approx(p.tree_xp["might"], 13.915) and is_equal_approx(p.fr_xp, 13.915), "learns everything faster: %.2f, %.2f" % [p.tree_xp["might"], p.fr_xp])
	grab(p, "mind", "side_look"); p.tree_xp["mind"] = 0.0; p.gain_tree_xp("gun", 10.0); ok(is_equal_approx(p.tree_xp["mind"], 1.5 * 1.3915), "and learns by watching: %.3f" % p.tree_xp["mind"])
	grab(p, "mind", "epiphany"); var got := 0
	for i in 400: got += p._new_points()
	ok(got > 460 and got < 540, "a spare point now and then: %d of 400" % got)
	# 교본
	p.manuals = {"drive1": 1}; var id: String = p.manuals.keys()[0]
	for one in ["drive1", "drive:1", "book:drive1"]: if Books.parse(one).size() == 2 and Books.SKILLS.has(Books.parse(one)[0]): id = one
	p.manuals = {id: 1}; p.reading = id; p.moving = false; p._read(1.0); var slow: float = p.read_done[id]; grab(p, "mind", "fast_reader"); p.read_done.clear(); p._read(1.0); ok(is_equal_approx(slow, 1.0) and p.read_done[id] > 1.6, "reads faster: %s" % id)
	var before: float = p.tree_xp["mind"]; p.read_done[id] = 99999.0; p._read(1.0); ok(p.prof["drive"] == 1 and p.tree_xp["mind"] > before, "a manual feeds the mind"); p.reading = ""
	# 가진 지도의 둘레
	var lit := func() -> int:
		var n := 0
		for y in range(0, Region.SH, 3): for x in range(0, Region.SW, 3): n += int(a.shows(Vector2i(x, y)))
		return n
	rich(p, 12); a.begin(); a.walked.clear(); var home: int = a.known.keys()[0]; var narrow: int = lit.call(); grab(p, "mind", "map_sense"); var wide: int = lit.call(); ok(a.rim(home) == 6 and wide > narrow * 1.1, "the map I have grows: %d, %d" % [narrow, wide])
	# 이웃 도시, 걸어서 밝히기
	grab(p, "mind", "neighbor"); var said: String = a.found(p.position); ok(a.known.size() == 3 and said.contains("이웃한"), said)
	for one in ["far_sight", "head_atlas"]: grab(p, "mind", one)
	said = a.found(p.position); ok(a.known.size() == 6 and a.rim(home) == 14, said); a.walked.clear(); a._here = Vector2i(-1, -1); a._tick = 0.0; a._process(1.0); ok(a.walked.size() > 5 and a.walked.size() <= 13, "sees farther on foot: %d" % a.walked.size())
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_save())); var full: int = lit.call(); rich(p, 0, 0); a.begin(); a.from_save(d); ok(a.rim(home) == 14 and lit.call() == full, "the next person keeps the map")
	m.hud.map.toggle(); m.hud.map.zoom = 12.0; await wait(2.5); ok(m.hud.map._near.has(home + 14000) and m.hud.map._near[home + 14000] is ImageTexture and m.hud.map._near[home + 14000].get_width() == a.land(home).size.x * m.hud.map.FINE, "and it is drawn to its edge"); m.hud.map.toggle()
## 창: Tab, 갈래 고르기, 눌러서 배우기
func window(m) -> void:
	quiet(m); var p = m.player; var s = m.hud.skills; rich(p, 6, 2); await wait(0.2); hold(KEY_TAB, true); hold(KEY_TAB, false); await wait(0.15); ok(s.visible and s.tab == 0 and not m.hud.page.visible and not paused, "opens")
	var room: Vector2 = s.get_viewport_rect().size; ok(s.size.x < room.x * 0.42 and s.size.y < room.y * 0.62, "small: %s" % s.size)
	var at := func(kind: String, what) -> Vector2: return s.position + s._hot.filter(func(h): return h[1] == kind and h[2] is String == what is String and h[2] == what)[0][0].get_center() * s.scale
	var rows: Array = s._hot.filter(func(h): return h[1] == "tree"); ok(rows.size() == Skills.ORDER.size() and rows.all(func(h): return h[0].size == rows[0][0].size and h[0].position.x == rows[0][0].position.x), "every tree is a row of its own")
	var living: int = Skills.ORDER.find("life"); click(at.call("tree", living)); await wait(0.1); ok(s.tab == living, "picks a tree")
	var i := no_of("life", "soil"); click(at.call("skill", i)); await wait(0.1); ok(s._pick == i and not p.has_skill("soil"), "a click only picks")
	click(at.call("learn", i)); await wait(0.1); ok(p.has_skill("soil") and p.tree_points["life"] == 1, "the button learns"); ok(s._hot.all(func(h): return h[1] != "learn"), "and goes away")
	s._pick = -1; var e := InputEventMouseButton.new(); e.position = (at.call("skill", no_of("life", "big_harvest")) - s.position) / s.scale; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.double_click = true; s._gui_input(e); ok(p.has_skill("big_harvest"), "a double click learns")
	for t in Skills.ORDER.size():
		s.show_tree(t); await wait(0.05); var bad: Array = s._hot.filter(func(h): return not Rect2(Vector2.ZERO, s.size).encloses(h[0])); ok(s._hot.filter(func(h): return h[1] == "skill").size() == Skills.list(Skills.ORDER[t]).size() and bad.is_empty(), "%s fits %s" % [Skills.ORDER[t], bad])
	p.traits = Traits.LIST.keys().slice(0, 18); await wait(0.05); ok(s._hot.all(func(h): return s.size.y > h[0].end.y), "room for eighteen traits"); p.traits = []
	hold(KEY_TAB, true); hold(KEY_TAB, false); await wait(0.1); ok(not s.visible, "closes")
## 머리 위의 글
func felt(m) -> void:
	quiet(m); var p = m.player; var t = m.hud.thought; p.traits = []; p.refresh_perks(); m.hud._msg.text = ""; await wait(0.2); ok(not t.visible, "nothing yet")
	p.habits.add("melee", 121.0); p.habits.add("sprint", 1501.0); await wait(0.7); ok(t.showing()[0] == "t_hardened" and t.showing()[1] == "굳은살" and m.hud._msg.text == "", "above the head, not below")
	var head: Vector2 = root.get_canvas_transform() * m.world.iso(p.position); var mid: float = t.position.x + t.size.x * t.scale.x * 0.5
	ok(absf(mid - head.x) < 3.0 and t.position.y + t.size.y < head.y - 40.0, "over me: %s %s" % [t.position, head]); ok(t.mouse_filter == Control.MOUSE_FILTER_IGNORE, "does not catch clicks")
	t._t = Thought.STAY; await wait(0.7); ok(t.showing()[0] == "t_lungs", "one after another"); p.asleep = true; await process_frame; await process_frame; ok(not t.visible, "waits while I sleep"); p.asleep = false
	t._t = Thought.STAY; await wait(0.2); ok(not t.visible, "then gone"); p.traits.append("downcast"); p.habits.add("glad", 9999.0); await wait(0.1); ok(t.showing()[0] == "t_downcast" and t.showing()[1] == "" and not p.traits.has("downcast"), "losing one too")
