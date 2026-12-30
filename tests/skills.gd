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
		ok(Skills.trunk(t).size() in [5, 6] and Skills.TREES[t]["paths"].size() == 2 and Skills.list(t).size() == Skills.trunk(t).size() + 6, t + " forks in two")
		if Art.ready() and not (Glyphs.has("tree_" + t) and Glyphs.has("path_%s0" % t) and Glyphs.has("path_%s1" % t)): bad.append(t)
		for s in Skills.list(t):
			if ids.has(s["id"]): bad.append("twice " + s["id"])
			ids[s["id"]] = true
			if Art.ready() and not Glyphs.has(s["id"]): bad.append("no icon " + s["id"])
			if Skills.path_of(t, s["id"]) >= 0 and (s["need"] < 5 or s["perks"].is_empty()): bad.append("empty " + s["id"])
	if Art.ready():
		for t in Traits.LIST: if not Glyphs.has("t_" + t): bad.append("no icon t_" + t)
		for v in Books.ORDER: if not Glyphs.has("v_" + v): bad.append("no icon v_" + v)
	ok(ids.size() == 68 and bad.is_empty(), "%d skills, all drawn %s" % [ids.size(), bad])
	# 새 효과는 어디선가 쓰여야 해요
	var code := ""
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd") and not f in ["skills.gd", "traits.gd"]: code += FileAccess.get_file_as_string("res://scripts/" + f)
	for t in Skills.ORDER: for s in Skills.list(t): for k in s.get("perks", {}): if not code.contains('perk_f("%s"' % k): bad.append(k)
	ok(bad.is_empty(), "every effect is used %s" % [bad])
## 길은 하나만, 차례대로. 끝내고 나면 다른 길도
func paths(m) -> void:
	quiet(m); var p = m.player
	for t in Skills.ORDER:
		rich(p, 9); var a: Array = Skills.TREES[t]["paths"][0]["skills"]; var b: Array = Skills.TREES[t]["paths"][1]["skills"]
		var early := grab(p, t, a[1]["id"]); var one := grab(p, t, a[0]["id"]); var other := grab(p, t, b[0]["id"])
		ok(not early and one and not other, t + ": in order, one path")
		grab(p, t, a[1]["id"]); grab(p, t, a[2]["id"]); ok(p.has_skill(a[2]["id"]) and not grab(p, t, b[0]["id"]), t + ": still closed at 9")
		if t == "freerun": p.fr_level = Skills.BOTH
		else: p.tree_level[t] = Skills.BOTH
		ok(grab(p, t, b[0]["id"]) and p.points_of(t) == 16, t + ": opens at %d" % Skills.BOTH)
	rich(p, 4); ok(not grab(p, "life", "big_harvest") and grab(p, "life", "forager"), "level first"); rich(p, 9, 0); ok(not grab(p, "life", "soil"), "and a point")
	# 저장, 예전 저장, 일지, 새 사람
	rich(p, 6, 3); grab(p, "life", "soil"); grab(p, "life", "field_medic"); p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m) and p.has_skill("field_medic") and p.tree_level["life"] == 6 and p.tree_points["life"] == 1 and p.perk_f("germ", 1.0) == 0.5, "kept")
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.to_save())); for k in ["tree_level", "tree_xp", "tree_points"]: d[k].erase("life")
	p.from_save(d); ok(p.tree_level["life"] == 0 and p.tree_points["life"] == 0 and p.tree_level["combat"] == 6, "an old save still opens")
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
	for id in ["carver", "field_medic", "tracker"]: grab(p, "life", id)
	p.stuff = {}; a = m.wildlife.make("deer", p.position + Vector2(20, 0), 6, {}); a.hurt(9999.0); p.carve(a); ok(p.stuff["meat"] == n + 2 and p.tree_xp["life"] > xp, "more meat: %d, %d" % [n, p.stuff["meat"]])
	var germs := 0
	for i in 2000: var cut := wound(); p.vit.on_wound(cut, ""); germs += int(cut.has("germ"))
	ok(germs > 110 and germs < 260, "wounds fester half as often: %d of 2000" % germs)
	p.wounds = {"l_hand": wound()}; p.bandages = 1; xp = p.tree_xp["life"]; p.use_bandage(); ok(p.tree_xp["life"] == xp + 5.0, "bandaging teaches")
	p.tree_level["life"] = 0; p.tree_xp["life"] = 0.0; p.tree_points["life"] = 0; p.gain_tree_xp("life", 41.0); ok(p.tree_level["life"] == 1 and p.points_of("life") == 1, "level up")
## 창: Tab, 갈래 고르기, 눌러서 배우기
func window(m) -> void:
	quiet(m); var p = m.player; var s = m.hud.skills; rich(p, 6, 2); await wait(0.2); hold(KEY_TAB, true); hold(KEY_TAB, false); await wait(0.15); ok(s.visible and s.tab == 0 and not m.hud.page.visible and not paused, "opens")
	var room: Vector2 = s.get_viewport_rect().size; ok(s.size.x < room.x * 0.42 and s.size.y < room.y * 0.62, "small: %s" % s.size)
	var at := func(kind: String, what) -> Vector2: return s.position + s._hot.filter(func(h): return h[1] == kind and h[2] is String == what is String and h[2] == what)[0][0].get_center() * s.scale
	click(at.call("tree", 5)); await wait(0.1); ok(s.tab == 5, "picks a tree")
	var i := no_of("life", "soil"); click(at.call("skill", i)); await wait(0.1); ok(s._pick == i and not p.has_skill("soil"), "a click only picks")
	click(at.call("learn", i)); await wait(0.1); ok(p.has_skill("soil") and p.tree_points["life"] == 1, "the button learns"); ok(s._hot.all(func(h): return h[1] != "learn"), "and goes away")
	s._pick = -1; var e := InputEventMouseButton.new(); e.position = (at.call("skill", no_of("life", "field_medic")) - s.position) / s.scale; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.double_click = true; s._gui_input(e); ok(p.has_skill("field_medic"), "a double click learns")
	for t in 6:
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
