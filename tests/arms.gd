extends "res://tests/skills.gd"
## 무기 갈래의 기술(melee.gd)과 나무 베기(lumber.gd)
var p; var m
func ready_for(main) -> void:
	m = main; quiet(m); m.events.auto = false; p = m.player; var w = m.world; p.position = w.center_of(yard(m, 9, 9) + Vector2i(4, 4)); await wait(0.3); quiet(m); p.set_process(false); rich(p, 12, 40); p.moving = true
func foe(at: Vector2, kind := "walker", chasing := true) -> Node2D:
	var z = m.make_zombie_at(p.position + at); z.set_process(false); z.set_physics_process(false); z.kind = kind; z._stats = Zombie.KINDS[kind]; z.max_health = 1000.0; z.health = 1000.0; z.state = Zombie.State.CHASE if chasing else Zombie.State.WANDER; return z
## 한 번 휘둘러서 놈마다 들어간 피해. keep = 이어 맞힌 수를 그대로
func swing(id: String, zs: Array, keep := false) -> Array:
	p.weapons = {id: 9000}; p.equipped = id; p.off_hand = ""; p._act_cooldown = 0.0; p.swing_t = 0.0; p.health = p.max_health() if not keep else p.health; p.rest_t = 1.5 if not keep else p.rest_t
	if not keep: p.combo = 0; p.stamina = 80.0
	var was: Array = zs.map(func(z): return z.health); p.attack(Vector2.RIGHT); return range(zs.size()).map(func(i): return was[i] - zs[i].health if is_instance_valid(zs[i]) and not zs[i].is_queued_for_deletion() else 9999.0)
func one(id: String, at := Vector2(24, 0), kind := "walker", chasing := true) -> float:
	var z = foe(at, kind, chasing); var got: float = swing(id, [z])[0]; if is_instance_valid(z): z.free()
	return got
func fresh() -> void: rich(p, 12, 40); p.ran_t = 9.0
func all_of(tree: String, ids: Array) -> bool: return ids.all(func(id): return grab(p, tree, id))
func near(a: float, b: float) -> bool: return absf(a - b) < 0.6
func blade(main) -> void:
	await ready_for(main); var base := one("machete"); ok(near(base, 60.0) and p.tree_xp["blade"] > p.tree_xp["might"] and p.tree_xp["axe"] == 0.0, "a machete teaches the blade: %.0f" % base)
	grab(p, "blade", "clean_cut"); ok(near(one("machete"), 72.0) and near(one("club"), 34.0) and near(one("fists"), 12.0), "only blades cut deeper"); grab(p, "might", "bare_fist"); ok(near(one("fists"), 30.0), "bare fists")
	var both = [foe(Vector2(24, 8)), foe(Vector2(24, -8))]; ok(swing("machete", both).all(func(d): return d > 60.0), "still hits them all"); for z in both: z.free()
	grab(p, "blade", "tendon"); var z = foe(Vector2(24, 0)); var pace: float = z.chase_speed(); swing("machete", [z]); ok(near(z.chase_speed(), pace * 0.7) and z.snag_t > 2.5, "cut tendons: %.0f to %.0f" % [pace, z.chase_speed()]); z.free()
	p.ran_t = 0.1; grab(p, "blade", "quick_draw"); p.ran_t = 0.1; ok(near(one("machete"), 108.0), "drawn on the run"); p.ran_t = 9.0
	# 연격: 이어 맞힐수록 빠르고 세게, 헛치면 비싸게
	fresh(); ok(all_of("blade", ["cut_storm", "blood_scent", "blade_dance", "thousand_cuts"]), "the way of the flurry"); p.combo = 0; z = foe(Vector2(24, 0)); var hits: Array = []; var times: Array = []
	for i in 7: z.position = p.position + Vector2(24, 0); p.stamina = 80.0; hits.append(swing("machete", [z], true)[0]); times.append(p._act_cooldown)
	ok(near(hits[0], 72.0) and near(hits[1], 72.0 * 1.08) and near(hits[5], 72.0 * 1.4) and near(hits[6], hits[5]) and times[5] < times[0] * 0.8, "it builds: %s %s" % [hits, times]); ok(p.arm_f("taken", 1.0) == 1.2, "and bares me"); z.free()
	p.combo = 0; swing("machete", []); ok(near(80.0 - p.stamina, 16.0) and p.combo == 0, "a miss costs double: %.1f" % (80.0 - p.stamina))
	z = foe(Vector2(24, 0)); z.health = 5.0; swing("machete", [z]); ok(near(p.stamina, 92.0), "a kill gives breath: %.1f" % p.stamina)
	var at100 := func(id: String) -> float: p.weapons = {id: 50}; p.equipped = id; p.health = 100.0; p.hurt(10.0, "chest"); var d: float = 100.0 - p.health; p.wounds = {}; return d
	ok(at100.call("machete") > at100.call("club") * 1.15, "the dance leaves me open")
	# 암살
	fresh(); var loud := [0.0]; m.world.noise.connect(func(_a, r): loud[0] = maxf(loud[0], r)); ok(all_of("blade", ["throat_cut", "stalk", "one_breath"]), "the way of the knife"); loud[0] = 0.0
	ok(near(one("machete", Vector2(24, 0), "walker", false), 108.0) and loud[0] == 0.0, "a cut throat makes no sound"); ok(near(one("machete"), 60.0) and loud[0] > 0.0, "but a fight does"); ok(p.arm_f("seen", 1.0) == 0.85, "harder to notice")
	grab(p, "blade", "one_point"); ok(one("machete", Vector2(24, 0), "walker", false) == 9999.0 and one("machete", Vector2(24, 0), "brute", false) < 200.0 and near(one("machete"), 48.0), "one point, one cut, worse face to face"); p.equipped = "club"; p.weapons = {"club": 9}; ok(p.arm_f("seen", 1.0) == 1.0, "only with a blade in hand")
func spear(main) -> void:
	await ready_for(main); var far := Vector2(80, 0); ok(one("spear", far) == 0.0 and near(one("spear", Vector2(40, 0)), 46.0), "out of reach"); grab(p, "spear", "long_thrust"); ok(near(one("spear", far), 46.0), "a longer thrust"); grab(p, "spear", "measure"); ok(near(one("spear", far), 59.8) and near(one("spear", Vector2(30, 0)), 46.0), "best at the tip")
	fresh(); var row := [foe(Vector2(40, 0)), foe(Vector2(95, 0)), foe(Vector2(60, 70))]; var a := swing("spear", row); grab(p, "spear", "skewer"); var b := swing("spear", row); ok(a[1] == 0.0 and near(b[1], 46.0) and b[2] == 0.0, "runs through to the next: %s %s" % [a, b]); for z in row: z.free()
	grab(p, "spear", "deep_flesh"); ok(near(one("spear", Vector2(40, 0), "fat"), 64.4), "deep into fat"); var x: float = p.position.x; grab(p, "spear", "lunge"); ok(near(one("spear", Vector2(94, 0)), 46.0 * 1.35) and p.position.x > x + 20.0, "steps in"); ok(80.0 - p.stamina > 12.0, "and pays for it: %.1f" % (80.0 - p.stamina))
	grab(p, "spear", "run_through"); var lost := 0; var dealt := 0.0
	for i in 300:
		var z = foe(Vector2(40, 0)); var c: Vector2i = m.world.cell_of(z.position); dealt = swing("spear", [z])[0]; z.free()
		if not p.weapons.has("spear"): lost += 1; var got: Dictionary = m.world.take_loot(c, 0); if not (got.has("w:spear") and got["wear:spear"] > 8000): lost = -999
	ok(near(dealt, 46.0 * 1.35 * 1.8) and lost > 12 and lost < 55, "deep, and it sticks sometimes: %.0f, %d of 300" % [dealt, lost])
	# 문지기
	fresh(); ok(all_of("spear", ["brace", "tip_push", "doorman"]), "the way of the doorman"); p.moving = false; ok(near(one("spear", Vector2(40, 0)), 46.0 * 1.3 * 0.9), "standing, in the open"); p.moving = true
	var z = foe(Vector2(40, 0)); swing("spear", [z]); ok(z.position.x > p.position.x + 74.0, "pushed off: %.0f" % (z.position.x - p.position.x)); z.free()
	var c: Vector2i = m.world.cell_of(p.position); ok(not Melee.narrow(p) and Melee.guard(p) == 1.0, "open"); for d in [Vector2i.UP, Vector2i.DOWN]: m.world.set_tile(c + d, "#")
	ok(Melee.narrow(p) and is_equal_approx(Melee.guard(p), 0.6) and near(one("spear", Vector2(40, 0)), 46.0), "a narrow place"); for d in [Vector2i.UP, Vector2i.DOWN]: m.world.set_tile(c + d, ",")
	grab(p, "spear", "spear_wall"); z = foe(Vector2(20, 0)); p.look = Vector2(1, 1); p.stamina = 80.0; p.health = 100.0; p.weapons = {"spear": 50}; p.equipped = "spear"; z._cooldown = 0.0; z.attack_t = 0.34; p.parry_t = 0.0; p._act_cooldown = 0.0; z._process(0.05)
	ok(p.health == 100.0 and z.health < 1000.0 and z.position.x > p.position.x + 40.0, "the wall holds: %.0f %.0f" % [p.health, z.health]); z.position = p.position + Vector2(20, 0); z.stun = 0.0; z.attack_t = 0.34; z._process(0.05); ok(p.health < 100.0, "but not twice at once"); ok(p.arm_f("walk", 1.0) == 0.88, "slow on my feet"); z.free()
	var deer = m.wildlife.make("deer", p.position + Vector2(40, 0), 5, {}); deer.set_process(false); deer.health = 900.0; fresh(); var d0: float = swing("spear", [deer])[0]; grab(p, "spear", "boar_spear"); deer.health = 900.0; deer.position = p.position + Vector2(40, 0); ok(near(swing("spear", [deer])[0], d0 * 1.6), "a hunting spear"); deer.free()
func blunt(main) -> void:
	await ready_for(main); ok(near(one("bat"), 40.0) and near(one("bat", Vector2(24, 0), "soldier"), 22.0), "a vest takes half"); grab(p, "blunt", "dent"); ok(near(one("bat", Vector2(24, 0), "soldier"), 40.0), "dented"); grab(p, "blunt", "ring_head"); var z = foe(Vector2(24, 0)); swing("bat", [z]); ok(z.stun >= 1.0, "ears ring"); z.free()
	grab(p, "blunt", "knee_break"); var fell := 0
	for i in 200: z = foe(Vector2(24, 0)); swing("bat", [z]); fell += int(z.floored > 0.0); z.free()
	ok(fell > 28 and fell < 76, "knees give: %d of 200" % fell)
	z = foe(Vector2(24, 0)); z.fell(1.0); var was: Vector2 = z.position; z._process(0.5); ok(z.floored > 0.4 and z.position == was, "stays down"); z._process(0.6); ok(z.floored <= 0.0, "gets up"); var g = foe(Vector2(24, 0), "giant"); g.fell(2.0); ok(g.floored == 0.0, "a giant does not fall"); g.free(); z.free()
	fresh(); ok(all_of("blunt", ["bone_break", "home_run", "crown", "wrecker"]), "the way of bones"); ok(near(one("bat"), 64.0) and near(one("bat", Vector2(24, 0), "brute"), 89.6), "hard on the big ones")
	z = foe(Vector2(24, 0)); p.weapons = {"bat": 99}; p.equipped = "bat"; p.stamina = p.max_stamina(); p._act_cooldown = 0.0; p.rest_t = 1.5; p.combo = 0; p.attack(Vector2.RIGHT); ok(near(1000.0 - z.health, 96.0) and z.position.x > p.position.x + 80.0, "out of the park: %.0f" % (z.position.x - p.position.x)); z.position = p.position + Vector2(24, 0); z.floored = 1.0; z.health = 1000.0; ok(near(swing("bat", [z])[0], 128.0), "on the crown"); ok(p.arm_f("door", 1.0) == 3.0 and p.arm_f("noise", 1.0) == 2.0 and near(p._act_cooldown, Gear.WEAPONS["bat"]["cooldown"] * 1.25), "heavy and loud"); z.free()
	fresh(); var side := Vector2(4, 30); ok(one("bat", side) == 0.0, "beside me"); ok(all_of("blunt", ["wide_swing", "domino", "earthshake"]), "the wide way"); ok(near(one("bat", side), 40.0), "swings wider")
	var row := [foe(Vector2(40, 0)), foe(Vector2(72, 0))]; var got := swing("bat", row); ok(near(got[0], 40.0) and near(got[1], 16.0), "one into the next: %s" % [got]); for one in row: one.free()
	var ring := [foe(Vector2(24, 0)), foe(Vector2(-60, 0)), foe(Vector2(0, 150))]; swing("bat", ring); for i in 2: ring[0].position = p.position + Vector2(24, 0); p.stamina = 80.0; swing("bat", ring, true)
	ok(ring[0].floored > 0.0 and ring[1].floored > 0.0 and ring[2].floored == 0.0, "the ground shakes on the third"); for one in ring: one.free()
	grab(p, "blunt", "berserk"); var loud := [0.0]; m.world.noise.connect(func(_a, r): loud[0] = maxf(loud[0], r)); z = foe(Vector2(24, 0)); p.combo = 0; p.stamina = 80.0; p.health = 30.0; p.rest_t = 1.5; got = swing("bat", [z], true); ok(near(got[0], 56.0) and loud[0] >= 440.0 and p._act_cooldown < 0.3, "seeing red: %s %.0f" % [got, loud[0]]); z.free()
	p.health = 25.0; ok(Melee.guard(p) == 1.0, "guard"); all_of("might", ["thick_skin", "iron_body", "last_stand"]); p.health = 25.0; ok(Melee.guard(p) == 0.5 and p.max_health() == 120.0, "the last stand"); fresh(); all_of("might", ["push_off", "iron_arm", "ram"]); fell = 0
	for i in 60: z = foe(Vector2(20, 0)); p._act_cooldown = 0.0; p.stamina = 100.0; p.shove(Vector2.RIGHT); fell += int(z.floored > 0.0); z.free()
	ok(fell > 15 and fell < 45, "a shove floors: %d of 60" % fell)
func axe(main) -> void:
	await ready_for(main); p.rest_t = 1.0; ok(near(one("axe"), 92.0) and near(one("shovel"), 52.0) and p.tree_xp["axe"] > 0.0, "an axe"); ok(all_of("axe", ["coup", "first_chop", "returning", "headsman"]), "the headsman's way")
	var z = foe(Vector2(24, 0)); z.health = 480.0; ok(swing("axe", [z])[0] == 9999.0, "finishes the weak"); ok(p.chained, "and swings on"); z = foe(Vector2(24, 0)); p.stamina = 80.0; p.combo = 0; p.rest_t = 1.5; swing("axe", [z], true); ok(near(p._act_cooldown, 0.4), "twice as soon: %.2f" % p._act_cooldown); p.rest_t = 3.0; z.health = 1000.0; z.position = p.position + Vector2(24, 0); p.stamina = 80.0; ok(near(swing("axe", [z], true)[0], 92.0 * 1.7 * 2.0), "a rested blow"); z.free()
	swing("axe", []); ok(near(p._act_cooldown, 1.6), "a miss is slow: %.2f" % p._act_cooldown)
	var wear := func() -> int:
		var n := 0
		for i in 200: var one_z = foe(Vector2(24, 0)); swing("axe", [one_z]); n += 9000 - int(p.weapons["axe"]); one_z.free()
		return n
	fresh(); var a: int = wear.call(); grab(p, "axe", "spare_edge"); var b: int = wear.call(); ok(a == 200 and b > 100 and b < 165, "lasts longer: %d, %d" % [a, b])
## 나무 베기: 앞의 나무, 토막, 쓰러지는 쪽, 패기
func felling(main) -> void:
	await ready_for(main); var w = m.world; var c: Vector2i = w.cell_of(p.position) + Vector2i.RIGHT; p.facing = Vector2i.RIGHT; p.moving = false; w.set_tile(c, "t"); p.weapons = {"bat": 9}; p.equipped = "bat"
	ok(Lumber.hint(p) == "" and not Lumber.use(p), "a bat fells nothing"); p.weapons = {"axe": 500}; p.equipped = "axe"; ok(Lumber.hint(p) == "E: 나무 베기", "with an axe")
	var loud := [0.0]; w.noise.connect(func(_a, r): loud[0] = maxf(loud[0], r)); var work := func(secs: float) -> void: for i in int(secs / 0.1): p.stamina = 100.0; p.swing_t = 0.0; p._work_chore(0.1)
	var need := func() -> float: Lumber.use(p); var n: float = p._chore["need"]; p._chore = {}; return n
	p.notch = [Lumber.NONE, 0.0]; var slow: float = need.call(); p.equipped = "hatchet"; p.weapons["hatchet"] = 500; var small: float = need.call(); p.equipped = "axe"; grab(p, "axe", "lumber_arm"); ok(near(slow, 13.0) and near(small, 21.0) and near(need.call(), 7.8), "how long it takes")
	Lumber.use(p); work.call(4.0); ok(p.working() and w.tile_at(c) == "t" and loud[0] >= 300.0 and p.notch[1] > 0.3, "chopping: %.2f" % p.notch[1]); p._chore = {}; ok(need.call() < 5.5, "the notch stays"); fresh()
	var z = foe(Vector2(100, 0)); var off = foe(Vector2(40, 90)); var xp: float = p.tree_xp["axe"]; Lumber.use(p); work.call(14.0); var spot := c + Vector2i.RIGHT; var n: int = Lumber.logs_at(w, spot)
	ok(w.tile_at(c) == "," and n >= 4 and n <= 6 and p.tree_xp["axe"] == xp + 12.0, "timber: %d logs" % n); await wait(1.0); ok(z.health == 1000.0 and off.health == 1000.0, "only knocks them"); ok(p.weapons["axe"] < 500, "the edge wears")
	# 기술: 하나 더, 깔아뭉개기, 안 닳기
	grab(p, "axe", "read_grain"); grab(p, "axe", "timber"); grab(p, "axe", "spare_edge"); w.take_loot(spot, 0); w.set_tile(c, "t"); p.weapons = {"axe": 500}; z.position = p.position + Vector2(100, 0); Lumber.use(p); work.call(14.0); ok(Lumber.logs_at(w, spot) == n + 1, "reads the grain"); await wait(1.0); ok(z.health == 580.0 and off.health == 1000.0 and p.weapons["axe"] == 500, "crushed under it: %.0f" % z.health); z.free(); off.free()
	# 패기: 판자가 더미에 쌓이고, 다 패면 끝
	p.position = w.center_of(c); ok(Lumber.hint(p).begins_with("E: 장작 패기   X: 묶어 메기"), Lumber.hint(p)); n = Lumber.logs_at(w, spot); Lumber.use(p); work.call(n * 3.0 + 1.0); var pile: Dictionary = w.loot[Vector3i(spot.x, spot.y, 0)]["items"]; ok(pile["plank"] == n and not pile.has("log") and not p.working(), "split into planks: %s" % [pile]); w.take_loot(spot, 0)
	p.stuff = {"log": 3}; grab(p, "axe", "log_master"); ok(Lumber.planks(p) == 2, "a better splitter"); var job: Dictionary = Bench.jobs(p)["mat"].filter(func(j): return j["icon"] == "plank")[0]; p.planks = 0; job["done"].call(""); ok(p.planks == 2, "at the bench too")
	# 마을의 나무, 숲
	w.set_tile(c + Vector2i.RIGHT, "t"); ok(Lumber.wooded(w, c), "among trees"); grab(p, "axe", "ox_back"); ok(p.perk_f("carry_add", 0.0) == 12.0 and p.perk_f("sprint_speed", 1.0) < 1.0, "an ox"); grab(p, "axe", "forest_lord"); p.rest_t = 1.0; ok(near(one("axe"), 92.0 * 1.3), "at home in the woods")
	# 모닥불
	p.planks = 0; p.stuff = {"log": 1, "lighter": 1}; var f := c + Vector2i.LEFT * 2; w.facilities[f] = {"type": "Q", "heat": 3, "at": w.now}; Woods.feed(p, f); ok(w.facilities[f]["heat"] == 11 and p.get_item("log") == 0, "a log burns long"); w.facilities.erase(f)
## 묶어 메기: 근력만큼, 밧줄로
func bundle(main) -> void:
	await ready_for(main); var w = m.world; var c: Vector2i = w.cell_of(p.position); p.facing = Vector2i.RIGHT; p.moving = false; p.stuff = {}
	var most := func(level: int) -> int: p.tree_level["might"] = level; return Lumber.most(p)
	ok([0, 3, 6, 9, 12, 20].map(most) == [4, 8, 12, 16, 20, 20], "by strength: %s" % [[0, 3, 6, 9, 12, 20].map(most)]); p.tree_level["might"] = 0; grab(p, "axe", "shoulder_log"); ok(Lumber.most(p) == 8, "a practiced shoulder"); ok(Pack.size_of("log") == [2, 1, 2] and Pack.size_of("plank") == [1, 1, 4], "stacks double"); p.stuff = {"log": 2}; p.planks = 2; var kg: float = p.carried_weight(); p.skills.clear(); p.refresh_perks(); ok(near(p.carried_weight() - kg, 4.5) and Pack.wood == 1, "and weighs half"); p.stuff = {}; p.planks = 0
	w.drop_loot(c, 0, {"log": 11}); p.tree_level["might"] = 5; ok(Lumber.hint(p).contains("X: 묶어 메기"), Lumber.hint(p)); ok(Lumber.tie(p) and not p.working(), "no rope, no bundle"); p.stuff = {"rope": 1}; Lumber.tie(p); ok(p.working(), "tying"); for i in 60: p._work_chore(0.1)
	ok(Lumber.hauled(p) == 10 and Lumber.logs_at(w, c) == 1 and p.get_item("rope") == 0, "ten on my back: %s" % [p.hauling]); ok(not p._can_fight() and near(Lumber.slow(p) * 100.0, 58.0), "slow, hands full"); p.stamina = 100.0
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.to_save())); p.from_save(d); p.set_process(false); ok(Lumber.hauled(p) == 10, "kept in a save"); await wait(0.3)
	w.take_loot(c, 0); p.near_vehicle = null; p.unload_arms(); var spot := c + Vector2i.RIGHT; ok(p.hauling.is_empty() and Lumber.logs_at(w, spot) == 10 and w.loot[Vector3i(spot.x, spot.y, 0)]["items"]["rope"] == 1, "put down, still tied: %s %s" % [p.hauling, w.loot.keys().filter(func(k): return Vector2i(k.x, k.y).distance_to(c) < 5).map(func(k): return [k, w.loot[k]])]); Lumber.tie(p); for i in 60: p._work_chore(0.1)
	ok(Lumber.hauled(p) == 10 and not w.has_loot(spot, 0), "and up again without another rope")
	# 짐칸에 싣고 내리기
	var v: Vehicle = get_nodes_in_group("vehicles").filter(func(x): return x.trunk_cap() >= 40.0)[0]; v.cargo = {}; v.position = p.position + Vector2(30, 0); p.near_vehicle = v; p.near_kind = ""; var room: int = v.room_for("log"); ok(Lumber.trunk(p) == v, "a trunk nearby: room for %d" % room); p.unload_arms(); ok(v.cargo["log"] == mini(10, room) and (Lumber.hauled(p) == maxi(0, 10 - room)), "loaded"); p.hauling = {}; p.stuff = {"rope": 1}; v.cargo = {"log": 9}; Lumber.tie(p); for i in 60: p._work_chore(0.1)
	ok(Lumber.hauled(p) == 9 and not v.cargo.has("log") and p.get_item("rope") == 0, "and tied up out of the trunk"); p.become("새사람", p.position); ok(p.hauling.is_empty() and p.combo == 0, "a new person carries nothing")
