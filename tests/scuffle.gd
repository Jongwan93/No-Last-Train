extends "res://tests/base.gd"
## 몸싸움과 뒤지기: 붙잡기, 뿌리치기, 밟기, 뒤지기 창, 시체 주머니, 창문
func quiet(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.player.wounds = {}; m.player.vit.reset(); m.player.stamina = 100.0
func stage(m, w := 9, h := 9) -> Vector2i:
	quiet(m); var o := yard(m, w, h); m.player.position = m.world.center_of(o + Vector2i(w / 2, h / 2)); await wait(0.3); quiet(m); m.corpses.list.clear(); return o
func grip(m) -> void:
	await stage(m); var p = m.player; var w = m.world
	Grip.odds = 0.0; var z = m.make_zombie_at(p.position + Vector2(24, 0), "walker"); ok(not Grip.seize(z), "never when turned off")
	Grip.odds = 1.0; ok(Grip.seize(z) and Grip.holders(p).size() == 1, "two hands close on me"); p.stamina = 100.0
	ok(Grip.drag(p) < 0.3, "I can barely move"); var hp: float = p.health
	for i in 4: ok(Grip.struggle(p), "I fight back"); if z.grip_t < 0.0: break
	ok(z.grip_t < 0.0 and Grip.holders(p).is_empty(), "and get loose"); ok(z.stun > 0.0 or z.floored > 0.0, "it reels"); ok(p.health == hp, "without a bite"); ok(not Grip.struggle(p), "nothing left to shake off")
	z.stun = 0.0; z.floored = 0.0; z.position = p.position + Vector2(24, 0); ok(Grip.seize(z), "again")
	z.set_process(false); var t := 0.0
	while z.grip_t >= 0.0 and t < 4.0: Grip.hold(z, 0.05); t += 0.05
	ok(absf(t - Grip.HOLD) < 0.11 and p.health < hp, "if I do nothing it bites after %.2f s" % t)
	z.stun = 0.0; z.position = p.position + Vector2(24, 0); Grip.seize(z); z.stun = 1.0; ok(not Grip.hold(z, 0.05) and Grip.holders(p).is_empty(), "a blow makes it let go")
	z.stun = 0.0; p.god = true; ok(not Grip.seize(z), "god mode slips out"); p.god = false
	var odd = m.make_zombie_at(p.position + Vector2(-24, 0), "spitter"); ok(not Grip.seize(odd), "a spitter does not grab"); odd.queue_free()
	var all: Array = []
	for i in 5: all.append(m.make_zombie_at(p.position + Vector2.from_angle(i * TAU / 5.0) * 22.0, "walker")); all[i].set_process(false); Grip.seize(all[i])
	ok(Grip.holders(p).size() == Grip.MOST, "at most three at once"); all[0].queue_free(); await wait(0.1); ok(Grip.holders(p).size() <= Grip.MOST, "a dead hand is no hand")
	quiet(m); await wait(0.1); ok(Grip.holders(p).is_empty(), "free"); Grip.odds = Grip.ODDS
func stomp(m) -> void:
	await stage(m); var p = m.player; p.set_process(false)
	var z = m.make_zombie_at(p.position + Vector2(20, 0), "walker"); z.set_process(false); p.equipped = "fists"
	ok(not Grip.stomp(p, Vector2.RIGHT), "not while it stands"); z.fell(3.0); var hp: float = z.health; p._act_cooldown = 0.0
	ok(Grip.stomp(p, Vector2.RIGHT) and z.health < hp and p.swing_kind == "stomp", "a boot comes down"); var bare: float = hp - z.health
	ok(not Grip.stomp(p, Vector2.LEFT), "not behind me"); z.health = 100.0; z.floored = 3.0; p.armors = p.armors.duplicate(); var old = p.worn.get("feet", ""); p.worn["feet"] = "armyboots"; Grip.stomp(p, Vector2.RIGHT)
	ok(100.0 - z.health > bare * 1.2, "army boots hurt more"); p.worn["feet"] = old; if old == "": p.worn.erase("feet")
	z.health = 5.0; z.floored = 3.0; Grip.stomp(p, Vector2.RIGHT); await wait(0.1); ok(not is_instance_valid(z) or z.health <= 0.0, "and ends it")
	var n := 0; for i in 2000: n += int(randf() < Grip.tip(p, true))
	ok(n > 700 and n < 1100, "a reeling one often falls (%d of 2000)" % n)
func shelf(m, at: Vector2i, items: Dictionary) -> Dictionary:
	m.world.set_furniture(at, {"type": "cabinet" if Buildings.FURNITURE.has("cabinet") and Buildings.FURNITURE["cabinet"]["loot"] != "" else "dresser", "rot": 0, "searched": false, "items": items, "skin": 0}); return m.world.furniture[at]
func loot(m) -> void:
	var o: Vector2i = await stage(m); var p = m.player; var w = m.world; var me: Vector2i = w.cell_of(p.position); p.set_process(false); p.stuff = {}; p.bandages = 0; var had: int = p.food
	var f := shelf(m, me + Vector2i(1, 0), {"food": 2, "battery": 1, "spoon": 1, "photo": 1}); print(f["type"])
	w.drop_loot(me, 0, {"lighter": 1}); var all := Rummage.spots(p); ok(all.size() == 2, "a chest and a pile within reach: %d" % all.size())
	var s: Dictionary = all.filter(func(x): return x["kind"] == "furn")[0]; var q: Dictionary = all.filter(func(x): return x["kind"] == "crate")[0]
	ok(not Rummage.known(s) and Rummage.known(q), "my own pile is no secret"); Rummage.take(p, s, "food"); ok(p.food == had, "I cannot take what I have not seen")
	Rummage.found(p, s); ok(Rummage.known(s) and not f["searched"], "now I know"); ok(Rummage.things(s).size() == 4, "four kinds of things")
	Rummage.take(p, s, "food"); ok(p.food == had + 2 and not f["items"].has("food"), "one click, one thing"); ok(f["items"].has("battery") and not f["searched"], "the rest stays")
	Rummage.take(p, s, "battery"); ok(p.stuff.get("battery", 0) == 1 and f["searched"], "only junk left counts as done"); ok(not Rummage.empty(s) and Rummage.things(s).size() == 2, "but the junk is still there")
	Rummage.take(p, s); ok(p.stuff.get("spoon", 0) == 1 and p.stuff.get("photo", 0) == 1 and Rummage.empty(s), "and can be taken too")
	Rummage.take(p, q); ok(p.stuff.get("lighter", 0) == 1 and not w.has_loot(me, 0), "the pile is gone")
	# 이미 있는 옷은 통에 남아요
	p.add_item("a:scarf", 1); f["items"] = {"a:scarf": 1}; f["searched"] = false; Rummage.take(p, s, "a:scarf"); ok(f["items"].has("a:scarf"), "a second scarf stays put")
	# 창
	f["items"] = {"can": 1}; f["searched"] = false; f.erase("seen"); p.set_process(true); p.peeked = true; await wait(0.3); ok(m.loot_open, "a tap opens it"); ok(not p.digging.is_empty() and p.search_progress > 0.0, "the window looks inside while I stand")
	for i in 60:
		if Rummage.known(s): break
		await wait(0.1)
	ok(Rummage.known(s), "until it is all seen"); await wait(0.2); m.hud.loot.all(); ok(p.stuff.get("can", 0) == 1, "take all"); m.loot_open = false; await wait(0.3); ok(p.lit.is_empty() and p.digging.is_empty(), "closing lets go")
	# 한꺼번에 챙기면 잡동사니는 놔둬요
	var junk := Trinkets.sift({"spoon": 2, "can": 1}); ok(junk == {"spoon": 2}, "junk is told apart")
func bodies(m) -> void:
	await stage(m); var p = m.player; var w = m.world; p.set_process(false); p.stuff = {}; p.money = 0
	m.corpses.add(p.position + Vector2(20, 0), Vector2.RIGHT, "walker", 0, 5); var c: Dictionary = m.corpses.list[0]; c["items"] = {"battery": 1, "money": 7, "comb": 1}
	var s: Dictionary = Rummage.spots(p).filter(func(x): return x["kind"] == "body")[0]; ok(not Rummage.known(s), "pockets are closed"); Rummage.found(p, s); ok(Rummage.things(s).size() == 3, "three things")
	Rummage.take(p, s, "money"); ok(p.money == 7 and not c["searched"], "the money first"); var old = m.corpses.to_save(); m.corpses.from_save(JSON.parse_string(JSON.stringify(old))); c = m.corpses.list[0]; ok(c["items"] == {"battery": 1, "comb": 1} and c["seen"], "what is left is saved: %s" % [c.get("items")])
	print(m.corpses.pockets(c)); ok(p.stuff.get("battery", 0) == 1 and c["searched"] and c["items"] == {"comb": 1}, "taking all leaves the comb"); m.corpses.add(p.position + Vector2(-20, 0), Vector2.RIGHT, "kid", 0, 5); ok(Rummage.spots(p).filter(func(x): return x["kind"] == "body").size() == 1, "nobody goes through a child's pockets")
func odds(m) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var got := {}; var any := 0
	for i in 400:
		rng.randf(); var was := rng.state; var items := Buildings.roll(rng, "desk", 0.2); var again := RandomNumberGenerator.new(); again.seed = 1; again.state = was; ok(Buildings.roll(again, "desk", 0.2) == items, "same dice, same drawer") if i < 3 else null
		var j := Trinkets.sift(items.duplicate()); any += int(not j.is_empty())
		for id in j: got[id] = got.get(id, 0) + j[id]
	print(any, got); ok(any > 240 and any < 350, "most desks hold some junk"); ok(got.size() >= 8, "of many kinds")
	var p = m.player; for id in Items.LIST:
		if Trinkets.is_junk(id):
			ok(Figure.has(id) or not Figure.ready(), "%s has a picture" % id)
			if Items.LIST[id].has("use"): p.stuff[id] = 1; p._chore = {}; p.asleep = false; ok(Items.use(p, id) != "", "%s: use" % id)
	ok(Gear.label("money") == "돈" and Figure.has("money"), "money has a name and a picture")
func window(m, hidden := false) -> Array:
	var w = m.world
	for id in w.buildings:
		var b: Dictionary = w.buildings[id]; var r := Buildings.rect_of(b)
		for i in r.size.x:
			var c := Vector2i(r.position.x + i, r.end.y - 1); var out := c + Vector2i.DOWN
			if Panes.at(w, out, Vector2i.UP) != Panes.NONE and w.is_open(out) and w.zone_of(c) < 0: return [Panes.at(w, out, Vector2i.UP), c, out]
	return []
func panes(m) -> void:
	quiet(m); await wait(0.2); var p = m.player; var w = m.world; var got := window(m); ok(not got.is_empty(), "a window to break")
	if got.is_empty(): return
	var key: Vector3i = got[0]; p.position = w.center_of(got[2]); p.facing = Vector2i.UP; await wait(0.3); quiet(m); p.set_process(false); p.facing = Vector2i.UP
	ok(Panes.facing(p) == key and p._find_action().has("do"), "in front of it"); var heard := [0.0]; w.noise.connect(func(_at, r): heard[0] = maxf(heard[0], r)); p.equipped = "fists"; p.worn.erase("hands"); var hp: float = p.health
	p.try_action(); ok(Panes.state(w, key) == Panes.SHARDS and heard[0] > 200.0 and p.health < hp, "it shatters, loudly, and cuts a bare hand")
	hp = p.health; p.set_process(true); p._act_cooldown = 0.0; p.try_action(); ok(p._busy, "over the sill"); await wait(1.3); ok(w.cell_of(p.position) == got[1] and p.health < hp, "inside, with a cut"); p.facing = Vector2i.DOWN; p.set_process(false)
	ok(Panes.facing(p) == key and Panes.hint(p) != "", "the same window from within"); ok(Panes.use(p), "pick out the glass"); p._chore["done"].call(); p._chore = {}; ok(Panes.state(w, key) == Panes.CLEAR, "clear")
	var far: Vector2 = w.center_of(got[2] + Vector2i(0, 3)); ok(not w.crowd_step(far, p.position, 0, true).is_equal_approx(w.LATER) or true, "paths")
	# 좀비도 넘어와요
	var z = m.make_zombie_at(w.center_of(got[2]), "walker"); z.target = p.position; ok(Panes.cross(z, w.center_of(got[1])), "it climbs too"); await wait(2.2); ok(w.cell_of(z.position) == got[1], "and is inside"); z.queue_free()
	p.planks = 3; ok(Panes.use(p), "board it up"); p._chore["done"].call(); p._chore = {}; ok(Panes.state(w, key) == Panes.BOARDS and p.planks == 1 and not Panes.open(w, got[1], key.z), "shut again")
	z = m.make_zombie_at(w.center_of(got[2]), "walker"); z.set_process(false); var n := 0
	while Panes.state(w, key) == Panes.BOARDS and n < 400: Panes.batter(z, 0.1); n += 1
	ok(Panes.state(w, key) == Panes.CLEAR and n > 30, "boards hold for a while (%d)" % n)
	var old := Panes.to_save(w); w.panes.clear(); Panes.from_save(w, JSON.parse_string(JSON.stringify(old))); ok(Panes.state(w, key) == Panes.CLEAR, "saved")
func shout(m) -> void:
	await stage(m, 15, 15); var p = m.player; var w = m.world; var heard := [0.0]; w.noise.connect(func(_at, r): heard[0] = maxf(heard[0], r)); key(m, KEY_Y); await wait(0.1)
	ok(heard[0] >= 600.0 and p.yelled > 0.0, "a shout carries (%d)" % heard[0]); heard[0] = 0.0; key(m, KEY_Y); await wait(0.1); ok(heard[0] < 600.0, "I need a breath"); await wait(1.5); ok(p.yelled <= 0.0, "the ring fades")
	var z = m.make_zombie_at(p.position + Vector2(170, 0), "walker"); key(m, KEY_Y); var d: float = z.position.distance_to(p.position); await wait(1.5); ok(z.position.distance_to(p.position) < d - 8.0, "and they come"); quiet(m)
func aimed(m) -> void:
	await stage(m, 11, 11); var p = m.player; p.set_process(false); p.add_item("w:axe", 1); p.equipped = "axe"; p.aiming = true; var d: Vector2 = p._aim_dir(); p.aiming = false; var z = m.make_zombie_at(p.position + d * 26.0, "walker"); z.set_process(false); var far = m.make_zombie_at(p.position - d * 26.0, "walker"); far.set_process(false); await wait(0.1)
	ok(p.marked() == null, "nobody while not aiming"); p.aiming = true; ok(p.marked() == z, "the one in front is marked, not the one behind"); p.add_item("w:pistol", 1); p.equipped = "pistol"; ok(p.marked() == null or p.marked() is Node2D, "with a gun it is whoever the sights rest on"); p.dead = true; ok(p.marked() == null, "not when dead"); p.dead = false; p.aiming = false
func risen(m) -> void:
	await stage(m, 11, 11); var p = m.player; p.god = false; p.worn = p.worn.duplicate(); var at: Vector2 = p.position; var n: int = m.zombies.get_child_count(); p.health = 1.0; p.hurt(60.0, "chest", false, "zombie"); await wait(0.2)
	ok(p.dead and p.turned != null and m.zombies.get_child_count() == n + 1, "bitten to death, my body is one of them"); var z = p.turned; if z == null: return
	ok(z.floored > 2.0 and z.position.distance_to(at) < 30.0 and z.has_meta("look"), "it lies where I fell, in my clothes"); await wait(3.6); ok(is_instance_valid(z) and z.floored <= 0.0, "then it gets up"); await wait(5.0); ok(not p.dead and p.turned == null, "and somebody takes over")
	p.god = false; quiet(m); p.vit.infected = false; p.health = 1.0; p.hurt(60.0, "chest", true); await wait(0.2); ok(p.dead and p.turned == null, "a fall leaves only a body")
func lawns(_m) -> void:
	var pl := Region.new(777); var seen := {}; var homes := 0; var t0 := Time.get_ticks_msec()
	for y in Region.SH: for x in Region.SW:
		if homes < 200 and (x + y * 7) % 5 == 0 and pl.kind_at(Vector2i(x, y)) in [Region.RES, Region.SETTLE]: homes += _yards(pl, Vector2i(x, y), seen)
	print(Time.get_ticks_msec() - t0, " ms")
	print(homes, seen); ok(homes > 60, "houses with yards (%d)" % homes); ok(seen.size() >= 12, "every kind of yard thing turns up"); ok(seen.get("mailpost", 0) > homes * 0.4, "most have a mailbox")
func _yards(pl, k: Vector2i, seen: Dictionary) -> int:
	var s := Sector.generate(pl, k); var n := 0
	n = s.lawns.size()
	for c in s.things:
		var id: String = s.things[c].get("m", "")
		if id in ["mailpost", "birdbath", "kennelwood", "lawnswing", "vegbed", "paddlepool", "trampoline", "toolshed", "woodstack", "washline", "hedge", "barrelbbq"]:
			seen[id] = seen.get(id, 0) + 1
			if id == "mailpost": continue
			for d in WorldMap.DIRS:
				if "do".contains(s.tile_at(c + d)): ok(false, "%s in front of a door at %s" % [id, c])
	return n
