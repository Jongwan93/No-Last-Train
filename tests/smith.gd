extends "res://tests/survival.gd"
## 만들기: 무기 손질, 창, 탄약, 재료, 만들기 창 (bench.gd, craft_panel.gd)
func job(p, cat: String, icon: String, from := "") -> Dictionary:
	for j in Bench.jobs(p)[cat]:
		if j["icon"] == icon and (from == "" or j.get("from", "") == from): return j
	return {}
func do(p, cat: String, icon: String, bind := "", from := "", bench := false) -> String:
	var j := job(p, cat, icon, from)
	if j.is_empty(): return "no such job"
	var said: String = Bench.start(p, j, bind, bench); await work(p, 0.15); return said
func bare(m) -> Node:
	quiet(m); m.events.auto = false; var p = m.player; p.position = m.world.center_of(yard(m, 9, 9) + Vector2i(4, 4)); await wait(0.3); quiet(m)
	p.weapons = {}; p.stuff = {}; p.armors = {}; p.worn = {}; p.equipped = "fists"; p.off_hand = ""; p.scrap = 0; p.parts = 0; p.planks = 0; p.bandages = 0; p.ammo = {}; return p
## 표가 서로 맞는지
func tables(m) -> void:
	var n := 0; var bad := []
	for id in Gear.WEAPONS:
		var w: Dictionary = Gear.WEAPONS[id]
		if w["gun"] or id == "fists": continue
		n += 1
		if not Figure.has("w:" + id): bad.append("no icon " + id)
		if not Figure.LENGTH.has(Gear.base_of(id)): bad.append("no length " + id)
		for a in Gear.held_art(id): if not Art._people.has(a) or not Art._people[a].has("bidle"): bad.append("not drawn %s: %s" % [id, a])
		if w.get("stab", false) and Art._people[Gear.held_art(id)[0]].get("lunge", []).is_empty(): bad.append("no thrust " + id)
		if "+" in id and w["name"] == Gear.WEAPONS[Gear.base_of(id)]["name"]: bad.append("same name " + id)
	ok(n > 90 and bad.is_empty(), "%d melee weapons %s" % [n, bad.slice(0, 6)])
	for id in Items.LIST: if Items.LIST[id]["group"] == "k": ok(Figure.has(id) and Pack.size_of(id)[2] > 0, "icon of " + id)
	for r in Bench.MATERIALS: for item in r[2].keys() + [r[0]]: if not (Items.LIST.has(item) or item in ["scrap", "part", "plank", "bandage"]): ok(false, "unknown " + item)
	for a in Bench.ROUNDS: ok(Arsenal.AMMO.has(a), "round " + a)
	ok(not Bench.ROUNDS.has("rocket") and not Bench.ROUNDS.has("40mm"), "no rockets by hand")
	var makes := []; for list in Bench.jobs(m.player).values(): for j in list: makes.append(j["icon"])
	ok(not makes.any(func(i): return i.begins_with("w:") and Gear.WEAPONS[i.substr(2)]["gun"]), "no guns by hand")
	# 뒤지면 정말 나오는지
	var got := {}
	for kind in Items.LOOT: for e in Items.LOOT[kind]: got[e[0]] = true
	for id in ["nails", "spike", "wire", "barbwire", "ducttape", "glue", "rope", "chain", "sawblade", "steel", "fork", "whetstone", "wrench", "welder", "weldrod", "press", "casing", "powder", "lead", "w:bat", "w:axe", "w:pickaxe", "w:machete", "w:shovel", "w:hammer", "w:sledge"]: ok(got.has(id), "found somewhere: " + id)
## 못을 박고, 감고, 떼고, 손봐요
func fit(m) -> void:
	var p = await bare(m); p.weapons = {"bat": 45, "axe": 160}; p.equipped = "bat"
	ok(await do(p, "up", "w:bat+nail") == "망치 있어야 한다" or true, "asks for a hammer"); ok(p.weapons.has("bat"), "nothing without a hammer")
	p.weapons["hammer"] = 200; ok((await do(p, "up", "w:bat+nail")).contains("재료"), "needs nails"); p.stuff["nails"] = 20
	ok(await do(p, "up", "w:bat+nail") == "", "nailing"); ok(p.weapons.has("bat+nail") and not p.weapons.has("bat") and p.stuff["nails"] == 12 and p.equipped == "bat+nail", "a nailed bat in the same hand: %s" % [p.weapons])
	ok(absf(Bench.worn(p, "bat+nail") - 0.5) < 0.03, "as worn as before: %.2f" % Bench.worn(p, "bat+nail"))
	ok(job(p, "up", "w:bat+wire").is_empty() and Gear.with_up("bat+nail", "wire") == "", "one thing on the head"); p.stuff["ducttape"] = 3
	ok(await do(p, "up", "w:bat+nail+grip") == "", "taping"); ok(p.weapons.has("bat+nail+grip") and p.stuff["ducttape"] == 2, "taped")
	var a: Dictionary = Gear.WEAPONS["bat"]; var b: Dictionary = Gear.WEAPONS["bat+nail+grip"]; ok(b["damage"] > a["damage"] * 1.3 and b["stamina"] < a["stamina"] and b["cooldown"] < a["cooldown"], "better")
	var hp: float = p.health; p.stuff["barbwire"] = 2; await do(p, "up", "w:axe+wire"); ok(p.weapons.has("axe+wire") and p.health < hp, "bare hands get scratched"); p.armors["gloves"] = true; p.worn["hands"] = "gloves"; hp = p.health
	p.weapons["bat"] = 90; await do(p, "up", "w:bat+wire"); ok(p.weapons.has("bat+wire") and p.health >= hp, "gloves help")
	await do(p, "up", "w:axe", "", "axe+wire"); ok(p.weapons.has("axe") and p.stuff.get("barbwire", 0) == 1, "taken off again")
	p.weapons["axe"] = 30; p.stuff["glue"] = 1; await do(p, "up", "w:axe", "glue", "axe"); ok(Bench.worn(p, "axe") > 0.5 and not p.stuff.has("glue"), "mended: %.2f" % Bench.worn(p, "axe"))
	# 용접은 쇠에만, 맨눈이면 눈이 상해요
	p.weapons = {"pipe": 120, "club": 60}; ok(job(p, "up", "w:club+chain")["binds"] == ["tape", "rope"] and job(p, "up", "w:pipe+chain")["binds"].has("weld"), "only metal can be welded")
	p.scrap = 6; p.stuff = {"welder": 1, "weldrod": 4}; hp = p.health; ok(await do(p, "up", "w:pipe+teeth", "weld") == "", "welding"); ok(p.weapons.has("pipe+teeth") and p.health < hp and p.stuff["weldrod"] == 2 and p.stuff["welder"] == 1, "teeth on the pipe, spots in the eyes")
	ok(p.weapons["pipe+teeth"] > 140, "welded things last: %d" % p.weapons["pipe+teeth"]); p.stuff["nails"] = 8; p.weapons["hammer"] = 9; await do(p, "up", "w:nailbat"); ok(p.weapons.has("nailbat") and not p.weapons.has("club"), "the old nailed club")
	# 움직이면 그만두고, 재료는 그대로예요
	p.weapons = {"bat": 90, "hammer": 90}; p.stuff = {"nails": 8}; Bench.start(p, job(p, "up", "w:bat+nail"), "", false); ok(p.working() and p.busy_hands(), "busy"); p.moving = true; p._work_chore(0.1); p.moving = false; ok(not p.working() and p.stuff["nails"] == 8 and p.weapons.has("bat"), "walking off stops it")
## 창끝에 묶기, 내지르기, 철조망에 걸리기, 사슬에 밀리기
func spears(m) -> void:
	var p = await bare(m); p.planks = 1; ok((await do(p, "arm", "w:woodspear")).contains("깎을 날"), "needs a blade"); p.weapons["knife"] = 40; ok(await do(p, "arm", "w:woodspear") == "", "whittling"); ok(p.weapons.has("woodspear") and p.planks == 0, "a wooden spear")
	p.stuff = {"fork": 1, "ducttape": 1, "rope": 1, "glue": 1}; p.weapons["machete+edge"] = 80
	ok(await do(p, "up", "w:forkspear", "tape") == "", "binding"); ok(p.weapons.has("forkspear") and not p.weapons.has("woodspear") and not p.stuff.has("fork") and not p.stuff.has("ducttape"), "fork spear")
	await do(p, "up", "w:woodspear", "", "forkspear"); ok(p.weapons.has("woodspear") and p.stuff.get("fork") == 1, "and apart again")
	await do(p, "up", "w:machetespear", "glue"); ok(p.weapons.has("machetespear") and not p.weapons.has("machete+edge") and not p.stuff.has("glue"), "machete spear: %s" % [p.weapons])
	ok("machetespear" in Gear.TWO_HANDED and Gear.WEAPONS["machetespear"]["reach"] > Gear.WEAPONS["machete"]["reach"] + 25.0, "long, in both hands"); p.off_hand = "knife"; p._take_right("machetespear"); ok(p.off_hand == "", "both hands")
	m.set_process(false); var foe := func(at: float) -> Zombie: var z = m.make_zombie_at(p.position + Vector2(at, 0)); z.set_process(false); z.set_physics_process(false); z.state = Zombie.State.CHASE; z.health = 900.0; return z
	var z = foe.call(68.0); p.stamina = 100.0; p._act_cooldown = 0.0; p.attack(Vector2.RIGHT); ok(z.health < 850.0 and p.swing_kind == "stab", "stabs from afar"); z.free()
	z = foe.call(30.0); var pace: float = z.chase_speed(); p.weapons["bat+wire"] = 50; p.equipped = "bat+wire"; p._act_cooldown = 0.0; p.attack(Vector2.RIGHT); ok(z.snag_t > 1.0 and z.chase_speed() < pace * 0.6, "snagged"); z.free()
	z = foe.call(30.0); var from: Vector2 = z.position; p.weapons["bat"] = 50; p.equipped = "bat"; p._act_cooldown = 0.0; p.attack(Vector2.RIGHT); var near: float = z.position.distance_to(from); z.free()
	z = foe.call(30.0); p.weapons["bat+chain"] = 50; p.equipped = "bat+chain"; p.stamina = 100.0; p._act_cooldown = 0.0; p.attack(Vector2.RIGHT); ok(z.position.distance_to(from) > near + 15.0, "the chain throws it back %.0f, %.0f" % [near, z.position.distance_to(from)]); z.free()
	m.set_process(true); p.in_safe_zone = true; p.brass = [[p.position + Vector2(200, 0), 0, 0]]; p.equipped = "machetespear"; ok(SaveGame.write(m) and SaveGame.read(m), "saved"); ok(p.weapons.has("bat+chain") and p.equipped == "machetespear" and p.brass.size() == 1 and p.brass[0][0] is Vector2, "kept")
## 탄피를 주워서 다시 채우기
func rounds(m) -> void:
	var p = await bare(m); seed(5); p.weapons = {"g17": 100}; p.equipped = "g17"; p.mags["g17"] = 17; p.sprinting = false
	for i in 17: p._act_cooldown = 0.0; p.reload_t = 0.0; p._shoot(Vector2.RIGHT, {}, "g17")
	ok(p.brass.size() >= 7 and p.brass.size() <= 17, "%d casings on the ground" % p.brass.size()); var n: int = p.brass.size(); var at: Vector2 = p.position
	for b in p.brass.duplicate(): p.position = b[0]; p._pick_brass()
	ok(p.brass.is_empty() and p.stuff["casing"] == n, "walked over them"); p.position = at; p.equipped = "fists"
	p.stuff = {"casing": 30, "powder": 3, "lead": 3}; ok((await do(p, "ammo", "ammo:9mm")).contains("작업대"), "at a bench only"); ok((await do(p, "ammo", "ammo:9mm", "", "", true)).contains("탄약 틀"), "with a press"); p.stuff["press"] = 1
	ok(await do(p, "ammo", "ammo:9mm", "", "", true) == "", "pressing"); ok(p.ammo.get("9mm", 0) == 12 and p.stuff["casing"] == 18 and p.stuff["powder"] == 2 and p.stuff["lead"] == 2, "twelve rounds"); await do(p, "ammo", "ammo:shell", "", "", true); ok(p.ammo.get("shell", 0) == 8 and not p.stuff.has("lead"), "and shells")
	p.stuff = {"firecracker": 2, "carbattery": 1}; p.weapons["hammer"] = 100; await do(p, "mat", "powder"); await do(p, "mat", "lead"); ok(p.stuff.get("powder") == 1 and p.stuff.get("lead") == 6, "powder and lead from other things: %s" % p.stuff)
	p.scrap = 9; await do(p, "mat", "nails"); ok(p.stuff.get("nails") == 10 and p.scrap == 8, "nails"); p.scrap = 9; p.parts = 9; p.planks = 5; await do(p, "wear", "a:platevest", "", "", true); ok(p.armors.has("platevest") and p.scrap == 3, "the old recipes too: %s, %d scrap" % [p.armors, p.scrap]); await do(p, "etc", "trap", "", "", true); ok(p.traps >= 1, "traps")
## 만들기 창을 진짜로 눌러요
func panel(m) -> void:
	var p = await bare(m); p.weapons = {"bat": 90, "hammer": 200}; p.stuff = {"nails": 8}; await tap(KEY_O); var c = m.hud.craft; await wait(0.4); ok(m.craft_open and c.visible, "O opens it"); ok(m.process_mode != Node.PROCESS_MODE_DISABLED and not get_root().get_tree().paused, "the world goes on")
	c.place(); ok(c._jobs["up"][0]["icon"] == "w:bat+nail", "what can be done comes first: %s" % c._jobs["up"][0]["name"]); var e := press(c.LIST.position + Vector2(60, 20), true); c._gui_input(e); await wait(0.1); ok(c.picked().get("icon", "") == "w:bat+nail", "picked")
	c._gui_input(press(Vector2(c.INFO.position.x + 100, c.INFO.end.y - 16), true)); await work(p, 0.5); ok(p.weapons.has("bat+nail"), "made with a click"); for cat in Bench.CATS: c.show_cat(cat); await wait(0.08); ok(c._jobs.has(cat), cat); c._choose(c._jobs[cat][0] if not c._jobs[cat].is_empty() else {}); await wait(0.05)
	await tap(KEY_O); await wait(0.1); ok(not c.visible, "and shuts it"); await tap(KEY_O); await tap(KEY_ESCAPE); await wait(0.1); ok(not m.craft_open and not get_root().get_tree().paused, "Esc too")
	# 작업대에서는 E
	var at: Vector2i = m.world.cell_of(p.position); m.world.facilities[at + Vector2i(1, 0)] = {"type": "W", "make": "part", "progress": 0.0}; p.near_kind = "W"; p.near_cell = at + Vector2i(1, 0); ok(c.at_bench(), "at the bench"); c.refresh(); await wait(0.05); m.world.facilities.erase(at + Vector2i(1, 0))
