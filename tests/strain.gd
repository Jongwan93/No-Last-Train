extends "res://tests/base.gd"
## 지하 연구소의 특수 좀비(strain.gd)와 시제품 총(proto.gd), 방호복
func boot() -> Node: return super.boot()
func frames(n: int) -> void:
	for i in n: await process_frame
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 빈 마당에 나와 서요. 시간은 시험이 직접 흘려요
var at := Vector2.ZERO
func ready_yard(m) -> void:
	var p = m.player; m.set_process(false); p.set_process(false); m.strain.set_process(false); clear_out(m)
	at = m.world.center_of(yard(m, 12, 12) + Vector2i(1, 5)); p.position = at; p.level = 0; p.lift = 0.0; p.worn = {}; p.health = p.max_health(); p.wounds = {}
func put(m, kind: String, dx: float, dy := 0.0) -> Zombie:
	var z: Zombie = m.make_zombie_at(at + Vector2(dx, dy), kind); z.set_process(false); z.state = Zombie.State.CHASE; z.knack = 0.0; return z
func run_for(m, z: Zombie, secs: float, until := Callable()) -> float:
	var t := 0.0
	while t < secs:
		if is_instance_valid(z) and not z.is_queued_for_deletion(): z._process(0.03)
		m.strain._process(0.03); t += 0.03
		if until.is_valid() and until.call(): return t
	return t
func kinds(m) -> void:
	await ready_yard(m); var bad := []; var place := {}
	for th in 5:
		for room in Lab.ROOMS[th] + ["armory", "chief", "wash", "core"]:
			for k in Lab.WHO[room]: place[k] = true; if not Zombie.KINDS.has(k): bad.append(k)
	ok(bad.is_empty() and Strain.KIN.all(func(k): return place.has(k) or k == "subject"), "every kind lives in some room: %s" % [place.keys()])
	for k in Strain.KIN:
		var look: Array = IsoView._zombie_tint(k, 3)
		for pose in ["shamble", "reach", "lunge", "down"]: if Art.layers(look[0], pose, 0).is_empty(): bad.append(k + pose)
		var z := put(m, k, 90.0); m.view.queue_redraw(); if z.max_health != Zombie.KINDS[k]["health"]: bad.append(k)
	ok(bad.is_empty(), "each one has its own body %s" % [bad]); await frames(4)
	for z in m.zombies.get_children(): z.health = 1.0; z.twice = true; z.hurt(50.0, at)
	await frames(4); ok(m.corpses.list.size() >= 9, "all of them can fall")
	var got := {}
	for i in 60: for k in Strain.KIN: var c := {"kind": k, "searched": false}; m.player.stuff.erase("tissue"); m.corpses.pockets(c); got[k] = maxi(got.get(k, 0), m.player.stuff.get("tissue", 0))
	ok(got["subject"] == 3 and got["hunter"] == 1 and got["doctor"] == 0, "samples: %s" % [got])
	for s in ["screech", "spit", "sizzle", "pounce", "zap", "coil", "frost", "needle", "seeker"]: if not Sfx.has(s): bad.append(s)
	ok(bad.is_empty(), "sounds %s" % [bad])
func tricks(m) -> void:
	await ready_yard(m); var p = m.player
	# 산: 서 있으면 맞고, 비키면 웅덩이만 남아요
	var z := put(m, "spitter", 220.0); run_for(m, z, 3.0, func(): return not m.strain.pools.is_empty()); ok(p.health < p.max_health() and m.strain.pools.size() == 1, "acid lands on whoever stands still"); z.free()
	m.strain.pools.clear(); p.health = p.max_health(); z = put(m, "spitter", 220.0); run_for(m, z, 3.0, func(): return not m.strain.globs.is_empty()); p.position = at + Vector2(0, 90); var was: float = p.health
	run_for(m, null, 1.0); ok(p.health == was and m.strain.pools.size() == 1, "stepping aside works"); p.position = m.strain.pools[0]["at"]; run_for(m, null, 1.2); ok(p.health < was, "the puddle burns"); z.free(); run_for(m, null, 7.0); ok(m.strain.pools.is_empty(), "and dries up")
	# 비명: 멀리 있는 놈까지 불러요
	p.position = at; p.health = p.max_health(); p.wounds = {}; var far: Zombie = m.make_zombie_at(at + Vector2(420.0, 60.0), "walker"); far.set_process(false); far.state = Zombie.State.WANDER; z = put(m, "screamer", 200.0); p.kick = 0.0
	run_for(m, z, 1.0); ok(far.state == Zombie.State.INVESTIGATE and p.kick > 0.3, "a scream wakes the rest and shakes the hands"); far.free(); z.free()
	# 덮치기
	z = put(m, "hunter", 170.0); run_for(m, z, 0.9); ok(p.health < p.max_health(), "the hunter leaps"); z.free()
	p.health = p.max_health(); p.wounds = {}; p._busy = false; p.down_t = -1.0; z = put(m, "hunter", 170.0); run_for(m, z, 0.6, func(): return z.leap_t > 0.0); p.position = at + Vector2(0, 80); run_for(m, z, 0.5); ok(p.health == p.max_health() and z.stun > 0.0, "it misses and stumbles"); z.free()
	# 환자는 한 번 다시 일어나요
	p.position = at; z = put(m, "patient", 200.0); z.hurt(500.0, at); ok(not z.is_queued_for_deletion() and z.rise > 0.0 and z.health > 0.0, "a patient is not done"); run_for(m, z, 5.0, func(): return z.rise <= 0.0); ok(z.rise <= 0.0, "it gets up"); z.hurt(500.0, at); ok(z.is_queued_for_deletion(), "once")
	# 방호복 좀비의 가스
	await frames(2); p.position = at + Vector2(0, 60); p.health = p.max_health(); z = put(m, "suit", 30.0, 40.0); z.hurt(900.0, at); run_for(m, null, 1.6); var hurt: float = p.max_health() - p.health; ok(hurt > 3.0, "its suit leaks gas"); p.worn["mask"] = "gasmask"; p.vit.filter = 100.0; p.health = p.max_health(); run_for(m, null, 1.6); ok(p.health == p.max_health(), "a filter keeps it out"); p.worn = {}
	# 유리 같은 놈
	z = put(m, "glass", 190.0); var a := Strain.fade(z); z.position = at + Vector2(20, 60); ok(a < 0.2 and Strain.fade(z) > 0.55, "hard to see from afar"); z.position = at + Vector2(190, 0); z.hurt(5.0, at); ok(Strain.fade(z) > 0.8, "blood shows"); z.free()
	# 철판과 거대한 실험체
	z = put(m, "heavy", 200.0); z.hurt(100.0, at); ok(z.health > 220.0 and z.heavy(), "plates"); z.free()
	z = put(m, "subject", 200.0); run_for(m, z, 0.9, func(): return not m.strain.globs.is_empty()); ok(m.strain.globs.size() >= 6, "acid in every direction"); z.fell(3.0); ok(z.floored == 0.0, "it does not fall"); var room: Zombie = put(m, "walker", 330.0); room.state = Zombie.State.WANDER
	z.hurt(1700.0, at); ok(z.twice and room.state == Zombie.State.INVESTIGATE, "half dead, it screams"); z.hurt(1700.0, at); ok(z.is_queued_for_deletion(), "it can be killed")
func guns(m) -> void:
	await ready_yard(m); var p = m.player; p.aiming = true; p.aim_time = 3.0; p._aim_far = 400.0
	var fire := func(id: String) -> void: p.weapons = {id: 0}; p.equipped = id; p.off_hand = ""; p.mags = {id: 9}; p._act_cooldown = 0.0; p.kick = 0.0; p.drift = 0.0; p.aim_time = 3.0; p.reload_t = 0.0; p.attack(Vector2.RIGHT)
	var hp := func() -> Array: return m.zombies.get_children().filter(func(z): return not z.is_queued_for_deletion()).map(func(z): return snappedf(z.health / z.max_health, 0.01))
	for i in 4: put(m, "brute", 160.0 + i * 60.0, 70.0 if i % 2 else 0.0)
	fire.call("arcrifle"); ok(hp.call().all(func(v): return v < 1.0), "lightning jumps along: %s" % [hp.call()]); clear_out(m)
	var z := put(m, "brute", 200.0); fire.call("needler"); ok(z.floored > 10.0 and z.health > 200.0, "the needle puts a brute to sleep"); z.free(); z = put(m, "giant", 200.0); fire.call("needler"); ok(z.stun > 4.0, "even a giant stops"); z.free()
	z = put(m, "walker", 120.0); z.health = 5000.0; for i in 9: fire.call("cryogun")
	ok(z.chill >= 1.0 and z.stun > 3.0, "frozen: %.2f" % z.chill); var was := z.health; fire.call("cryogun"); ok(was - z.health > 26.0, "ice is brittle"); var far := put(m, "walker", 330.0); fire.call("cryogun"); ok(far.health == far.max_health, "but it does not reach far"); clear_out(m)
	for i in 5: put(m, "brute", 120.0 + i * 70.0)
	fire.call("coilgun"); ok(hp.call().is_empty(), "one shot, the whole row"); await frames(2)
	z = put(m, "walker", 300.0, 70.0); fire.call("seekrifle"); ok(z.health < z.max_health, "the round bends"); z.position = at + Vector2(-200.0, 0.0); was = z.health; fire.call("seekrifle"); ok(z.health == was, "not behind the back"); z.free()
	z = put(m, "walker", 300.0); fire.call("dawnrifle"); ok(not is_instance_valid(z) or z.is_queued_for_deletion() or z.health < 0.0, "the rifle hits hard"); ok(p.brass.is_empty(), "no brass")
	# 여기서만 나와요
	var bad := []; var ids: Array = Arsenal.GUNS.keys().filter(func(id): return Proto.only_lab(id)); ok(ids.size() == 6, "%s" % [ids])
	for w in Arsenal.WHERE.values(): for id in ids: if w.has(id): bad.append(id)
	for day in 60: for tab in [1, 2]: for e in trade(m, day, tab): if Proto.only_lab(String(e["item"]).trim_prefix("w:")) or Arsenal.AMMO.get(String(e["item"]).trim_prefix("ammo:"), {}).has("lab"): bad.append(e["item"])
	ok(bad.is_empty(), "nowhere else %s" % [bad]); for mod in Arsenal.MODS: for id in ids: if Arsenal.fits(id, mod): bad.append(id)
	ok(bad.is_empty(), "nothing screws on")
	p.weapons = {"arcrifle": 0}; ok(Bench.jobs(p)["ammo"].any(func(j): return j["icon"] == "ammo:cell") and not Bench.jobs(p)["ammo"].any(func(j): return j["icon"] == "ammo:cryo"), "owners can make its cells")
	m.view.queue_redraw(); for k in [["arc", 3], ["coil", 2], ["frost", 2], ["seek", 9]]: m.strain.beam(PackedVector2Array(range(k[1]).map(func(i): return at + Vector2(i * 40.0, 0))), k[0], 0.0)
	m.strain.spit(at, at + Vector2(200, 0)); m.strain.leak(at); m.strain.puddle(at, 30.0); await frames(4); ok(true, "drawn")
func trade(m, day: int, tab: int) -> Array:
	var t: Trader = Trader.new(); t.cell = Vector2i(3, 4); t.stock_day = day; var out := t.catalog(tab); t.free(); return out
func suit(m) -> void:
	await ready_yard(m); var p = m.player
	for id in ["sealsuit", "sealarmy"]:
		p.worn = {}; p.armors = {}; p.give_armor(id); p.wounds = {}; ok(p.sealed() and p.masked(), id); p.health = p.max_health(); p.vit.infected = false
		for i in 300: p.hurt(46.0, "", false, "zombie")
		ok(p.health == p.max_health() and p.wounds.is_empty() and not p.vit.infected, "three hundred bites and not a scratch")
		var z := put(m, "hunter", 150.0); run_for(m, z, 1.5); ok(p.down_t < 0.0 and p.health == p.max_health(), "nobody knocks it over"); z.free(); z = put(m, "walker", 18.0); run_for(m, z, 3.0); ok(p.health == p.max_health(), "claws slide off"); z.free()
		m.strain.puddle(p.position, 30.0); m.strain.leak(p.position); run_for(m, null, 3.0); ok(p.health == p.max_health(), "acid and gas stay out")
		p.hurt(30.0, "chest"); ok(p.health < p.max_health(), "a bullet still hurts"); p.hurt(30.0, "", true); m.strain.pools.clear(); m.strain.clouds.clear()
	m.bag_open = true; await frames(4); m.bag_open = false; ok(SaveGame.write(m), "save"); p.worn = {}; ok(SaveGame.read(m) and p.sealed(), "still on after loading"); m.view.queue_redraw(); await frames(3)
	p.wear("sealarmy"); ok(not p.sealed(), "taken off"); p.health = p.max_health(); p.hurt(10.0, "", false, "zombie"); ok(p.health < p.max_health(), "skin again")
## 무기고: 그 연구소의 총과 방호복이 붉은 문 뒤에 있어요
func room(m) -> void:
	var plan: Region = m.world.plan; var guns := {}
	for i in 5:
		var th: int = plan.labs[i]["theme"]; var r: Rect2i = Rect2i(); var lay := Lab.layout(th, hash([plan.seed, i])); var got := {}; var foes := {}
		for one in lay["rooms"]: if one["kind"] == "armory": r = one["r"]
		for k in 2:
			var s := Sector.generate(plan, Lab.main_key(i) + Vector2i(k, 0))
			for c in s.loot: if r.has_point(Vector2i(c.x, c.y) - Lab.main_key(i) * 64): got.merge(s.loot[c]["items"])
			for f in s.foes: foes[f[2]] = foes.get(f[2], 0) + 1
		var gun: String = Proto.KIT[th][0]; guns[gun] = true
		ok(got.has("w:" + gun) and got.has("a:" + Proto.KIT[th][1]) and got.has("w:dawnrifle") and got.has("ammo:" + Arsenal.GUNS[gun][2]), "%s: %s" % [Lab.NAMES[th], got.keys()])
		ok(foes.get("subject", 0) == 1 and foes.size() >= 6, "%s" % [foes])
	ok(guns.size() == 5, "a different gun in each")
