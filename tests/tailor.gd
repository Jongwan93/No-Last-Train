extends "res://tests/woodsman.gd"
## 옷 수선과 머리 (tailor.gd): 해지는 옷, 깁고 덧대고 물들이기, 옮겨 담기, 머리와 수염
func seam(p, name: String) -> Dictionary:
	for j in Bench.jobs(p)["sew"]: if j["name"] == name: return j
	return {}
func dress(p, ids: Array) -> void:
	p.armors = {}; p.worn = {}; p.cloth = {}
	for id in ids: p.give_armor(id)
func fray(m) -> void:
	var p = await stock(m); p.god = false; dress(p, ["jacket", "jeans", "helmet", "gloves"])
	for h in [0, 37, 100]: for a in 4: for b in 4: for d in 7:
		var c := Tailor.pack(h, a, b, d); if not (Tailor.hp(c) == h and Tailor.patch(c, 0) == a and Tailor.patch(c, 1) == b and Tailor.dye(c) == d and Tailor.hp(Tailor.with_hp(c, 50)) == 50 and Tailor.patch(Tailor.with_patch(c, 1, 2), 0) == a): ok(false, "pack %s" % [[h, a, b, d]])
	for id in Tailor.SOFT: ok(Gear.ARMORS.has(id) and Tailor.SCRAPS.has(Tailor.SOFT[id]) and Items.LIST.has("denim"), id)
	var whole: float = p.block_at("l_arm"); ok(is_equal_approx(whole, 0.3), "new jacket %.2f" % whole)
	for i in 8: Tailor.tear(p, "l_arm", 10.0, false)
	ok(p.cloth["jacket"] < 70 and not p.cloth.has("jeans") and heard.contains("찢어졌다"), "%s %s" % [p.cloth, heard]); ok(p.block_at("l_arm") < whole and p.block_at("l_arm") > 0.05, "covers less")
	for i in 30: Tailor.tear(p, "l_arm", 10.0, false); Tailor.tear(p, "head", 10.0, false)
	ok(p.cloth["jacket"] == 0 and heard.contains("넝마") and p.block_at("l_arm") > 0.05 and not p.cloth.has("helmet"), "a rag, but the helmet holds")
	Tailor.put(p, "jeans", Tailor.pack(100, 0, 3, 0)); ok(p.block_at("l_shin") > p.block_at("l_thigh") + 0.1, "leather knees"); ok(Tailor.guard(p, "l_shin") == 0.65 and Tailor.guard(p, "l_thigh") == 0.0, "teeth stop there")
	for i in 10: Tailor.tear(p, "l_shin", 10.0, false)
	ok(Tailor.hp(p.cloth["jeans"]) > 65 and Tailor.patch(p.cloth["jeans"], 1) == 3, "and wear slower: %d" % Tailor.hp(p.cloth["jeans"]))
	# 물림: 가죽을 덧댄 자리는 병이 덜 옮아요
	var bad := [0, 0]; Difficulty.infect_pct = 100
	for k in 2: for i in 900: p.vit.infected = false; var w := {"kind": "deep", "sev": 20.0, "bleed": 0.0, "band": false}; p.vit.on_wound(w, "zombie", 0.65 * k); bad[k] += 1 if w.has("bite") else 0
	p.vit.reset(); print(bad); ok(bad[1] < bad[0] * 0.55 and bad[1] > 0, "bites %s" % [bad])
	p.health = 100.0; p.cloth = {}; for i in 5: p.health = 100.0; p.hurt(12.0, "chest", false, "zombie")
	ok(p.cloth.has("jacket") and Tailor.hp(p.cloth["jacket"]) < 75, "hits tear it: %s" % p.cloth)
	p.wounds = {}; dress(p, ["fleece", "scarf"]); var warm: float = p.warmth(); p.cloth = {"fleece": 0, "scarf": 0}; ok(p.warmth() < warm * 0.5, "rags let the cold in")
func sewing(m) -> void:
	var p = await stock(m); p.god = true; dress(p, ["jacket", "jeans", "vest", "sneakers", "hikebag"]); p.planks = 0; p.scrap = 0; p.stuff = {}; p.weapons = {"fists": 0}; p.bandages = 0
	p.cloth = {"jacket": 30}; var names: Array = Bench.jobs(p)["sew"].map(func(j): return j["name"]); print(names)
	ok(names.has("가죽 재킷 깁기") and not names.has("청바지 깁기") and names.has("청바지 무릎에 덧대기") and not names.any(func(n): return n.begins_with("방검복")), "what can be sewn")
	var job := seam(p, "가죽 재킷 깁기"); ok(Bench.why_not(p, job, "p_leather", false).contains("반짇고리"), "needs a needle"); p.stuff["sewkit"] = 1; ok(Bench.why_not(p, job, "p_leather", false) == "재료가 모자란다", "and leather")
	p.stuff.merge({"leather": 3, "denim": 3, "water": 9, "dyered": 1, "dyeblue": 1}); ok(Bench.start(p, job, "p_leather", false) == "", "begins"); finish(p); ok(p.cloth["jacket"] >= 75 and p.stuff["leather"] == 2, "mended: %s" % p.cloth)
	Bench.start(p, seam(p, "가죽 재킷 깁기"), "p_leather", false); finish(p); ok(not p.cloth.has("jacket"), "good as new")
	Bench.start(p, seam(p, "청바지 무릎에 덧대기"), "p_denim", false); finish(p); ok(Tailor.patch(p.cloth["jeans"], 1) == 2 and Tailor.hp(p.cloth["jeans"]) == 100, "patched %s" % p.cloth); ok(seam(p, "청바지 무릎에 덧대기")["binds"] == ["p_leather"], "only better ones after")
	ok(Tailor.note(p, "jeans").contains("무릎에 데님을"), Tailor.note(p, "jeans"))
	job = seam(p, "청바지 물들이기"); ok(Bench.why_not(p, job, "d_red", false).contains("벗어야"), "not while on"); p.wear("jeans"); job = seam(p, "청바지 물들이기"); ok(Bench.start(p, job, "d_red", false) == "", "dye"); finish(p)
	ok(Tailor.dye(p.cloth["jeans"]) == 1 and Tailor.patch(p.cloth["jeans"], 1) == 2 and Tailor.color(p, "jeans") == Tailor.COLORS[1] and not p.stuff.has("dyered"), "red jeans")
	for d in Tailor.DYES.slice(1): ok(Items.LIST.has(Bench.BINDS[d]["cost"].keys()[0]), d)
	for id in ["denim", "scissors", "razor", "dyered", "dyeyellow", "dyegreen", "dyeblue", "dyeblack", "bleach"]: ok(Items.LIST.has(id) and (Figure.has(id) or not Art.ready()), "item " + id)
	# 버렸다 줍고, 저장하고 불러와요
	var c: int = p.cloth["jeans"]; p.level = 0; p.position = m.world.center_of(field(m) + Vector2i(4, 4)); p.drop_item("a:jeans", 1); ok(not p.armors.has("jeans") and not p.cloth.has("jeans"), "dropped"); await pick_up(m, p)
	ok(p.armors.has("jeans") and p.cloth.get("jeans", 0) == c, "same jeans back: %s" % p.cloth)
	ok(SaveGame.write(m), "save"); p.cloth = {}; p.hair = 0.0; ok(SaveGame.read(m), "load"); ok(p.cloth.get("jeans", 0) == c and p.hair > 0.5, "kept")
	var v = m._make_vehicle({"id": "tl", "kind": "truck", "x": p.position.x + 90.0, "y": p.position.y, "dir": 0.0, "fuel": 0.0, "hp": 100.0, "air": false, "tint": 0, "cargo": {}, "wear": {}})
	if v != null: p.wear("jeans") if p.in_use("a:jeans") else null; p._move_single(v, "a:jeans", false); ok(v.wear.get("a:jeans", 0) == c and not p.cloth.has("jeans"), "in the trunk"); p._move_single(v, "a:jeans", true); ok(p.cloth.get("jeans", 0) == c and not v.wear.has("a:jeans"), "and out")
	if p.in_use("a:jeans"): p.wear("jeans")
	ok(Tailor.strip(p, "jeans").contains("가위나 칼"), "tough"); p.stuff["scissors"] = 1; var had: int = p.stuff["denim"]; print(Tailor.strip(p, "jeans")); ok(p.stuff["denim"] == had + 2 and not p.armors.has("jeans"), "cut up")
func pick_up(m, p) -> void:
	p.moving = false; Input.action_release("ui_up"); var e := InputEventKey.new(); e.physical_keycode = KEY_F; e.keycode = KEY_F; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events()
	for i in 40: p._search(0.2)
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await wait(0.05)
func hair(m) -> void:
	var p = await stock(m); p.god = true; p.stuff = {}; p.weapons = {"fists": 0}; p.worn = {}; p.lady = false; Tailor.fresh_face(p); print(p.mane); ok(Tailor.hair_step(p) >= 1 and Mane.LIST.has(p.mane) and Tailor.beard_step(p) == 0, "fresh and shaved")
	var saw := {}; for d in 24: Tailor.grow(p, 7200.0); saw[[Tailor.hair_step(p), Tailor.beard_step(p)]] = d
	print(saw); ok(Tailor.hair_step(p) == 3 and Tailor.beard_step(p) == 3 and saw.size() >= 4, "grown in time"); ok(p.warmth() > 0.1, "shaggy is warm"); ok(Tailor.grabbed(p, "head") and not Tailor.grabbed(p, "l_arm"), "can be grabbed"); p.give_armor("helmet"); p.worn["head"] = "helmet"; ok(not Tailor.grabbed(p, "head"), "not under a helmet"); p.worn = {}
	var q = m.salon; m.open_salon(false); ok(q.open and q.mop == Tailor.mop(p), "opens as is"); ok(q.why_mop("h_bob").contains("가위나 칼") and q.why_mop("").contains("면도기"), "needs scissors"); ok(q.why_mop("h_braid") == "", "tying needs none")
	q.mop = "h_braid"; ok(q.go() == "" and p.working() and not q.open, "tying"); finish(p); ok(Tailor.mop(p) == "h_braid" and Tailor.hair_step(p) == 3 and not Tailor.grabbed(p, "head"), "a braid is hard to grab: " + heard)
	p.stuff.merge({"scissors": 1, "razor": 1, "dyeblue": 1, "water": 1}); m.open_salon(false); q.mop = "h_perm"; q.go(); finish(p); ok(Tailor.hair_step(p) == 2 and Tailor.mop(p) == "h_perm" and heard.contains("삐뚤빼뚤"), "bob: " + heard)
	m.open_salon(false); ok(q.why_mop("h_long").contains("자라야") and q.go() == "", "cannot be longer"); q.mop = "h_comma"; q.chin = 2; q.go(); finish(p); ok(Tailor.mop(p) == "h_comma" and Tailor.beard_step(p) == 2, "comma and a beard")
	m.open_salon(false); ok(q.why_chin(3).contains("자라야"), "no longer beard"); q.chin = 0; q.go(); finish(p); ok(Tailor.beard_step(p) == 0 and Tailor.hair_step(p) == 1, "neat")
	m.open_salon(false); q.dye = 1; ok(q.go().contains("물이 있어야"), "no red dye"); ok(not p.working(), "nothing done"); q.dye = 4; q.go(); finish(p); ok(p.hair_dye == 4 and Tailor.hair_color(p) == Tailor.COLORS[4] and not p.stuff.has("water"), "blue")
	m.open_salon(false); q.mop = ""; q.go(); finish(p); ok(Tailor.hair_step(p) == 0 and Tailor.mop(p) == "" and p.hair_dye == 0, "bald"); Tailor.grow(p, 7200.0 * 30); ok(Tailor.hair_step(p) >= 2, "grows back"); p.hair = 3.0; p.stuff = {}; m.open_salon(true); ok(q.why_mop("h_bob") == "" and q.why_mop("") == "", "the barber has everything"); ok(m.close_menus() and not q.open, "closes")
	for id in Mane.LIST: Mane.cut(p, id); ok(Tailor.mop(p) == id and Tailor.hair_step(p) == Mane.LIST[id]["step"], id)
	Mane.cut(p, "h_wave"); ok(SaveGame.write(m), "save"); p.mane = ""; ok(SaveGame.read(m) and Tailor.mop(p) == "h_wave", "kept"); p.lady = true; p.beard = 0.0; Tailor.grow(p, 7200.0 * 9); ok(p.beard == 0.0, "no beard"); p.lady = false
	if Figure.ready() and Art.ready():
		for pose in Figure.poses: if pose != "held": for id in Mane.LIST: ok(Figure.poses[pose]["layers"].has(id) and Figure.poses[pose]["layers"].has(id + "_s"), "%s %s" % [pose, id])
		for id in ["beard", "beard2"]: ok(Figure.at["layers"].has(id), id)
		for who in Mane.LIST.keys() + ["beardl"]: for i in 16: ok(not Art.layers(who, "idle", i % 8 * 4 + (Art.HALF if i >= 8 else 0)).is_empty(), "%s %d" % [who, i]) if i % 5 == 0 else null
		var t := Time.get_ticks_usec(); Figure._plain("jeans", Figure.at["layers"]["jeans"], Figure.tex); print("gray ", (Time.get_ticks_usec() - t) / 1000, "ms"); ok(Figure._gray.has("jeans"), "plain copy")
	p.become("다음", p.position); ok(p.cloth.is_empty() and Tailor.hair_step(p) >= 1, "a new face")
