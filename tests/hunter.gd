extends "res://tests/builder.gd"
## 활과 석궁, 설치하는 함정 (arsenal.gd, player.gd의 화살, snares.gd)
const BOWS := ["bowself", "bowrecurve", "bowcompound", "xbowscrap", "xbowhunt", "xbowrepeat"]
func corpse_of(m, at: Vector2, state := Zombie.State.WANDER) -> Zombie:
	var z := Zombie.new(); z.world = m.world; z.player = m.player; z.position = at; m.zombies.add_child(z); z.state = state; z.target = m.player.position; return z
func shoot(p, at: Vector2) -> void:
	p.aiming = true; p.aim_time = 9.0; p.moving = false; p.kick = 0.0; p.drift = 0.0; p._act_cooldown = 0.0; p.reload_t = 0.0; p.mags[p.equipped] = maxi(1, p.mags.get(p.equipped, 0)); p.stamina = 100.0; p._aim_far = p.position.distance_to(at); p.attack((at - p.position).normalized())
## 표, 만들기
func bows(m) -> void:
	var p = await bare(m)
	for id in BOWS:
		var w: Dictionary = Gear.WEAPONS[id]; ok(w["gun"] and w["string"] and w["noise"] <= 110.0 and id in Gear.TWO_HANDED, "%s is quiet, two hands" % w["name"]); print(preload("res://scripts/bag_panel.gd").describe("w:" + id))
		if Art.ready(): for a in Gear.held_art(id): ok(Art._people.has(a) and Art._people[a].has("aiml") and Art._people[a].has("gwalk"), "drawn " + a)
	for a in ["arrow", "bolt"]: ok(Gear.label("ammo:" + a) != "" and (Figure.has("ammo:" + a) or not Art.ready()), a)
	ok(Arsenal.fits("xbowhunt", "scope4") and not Arsenal.fits("bowself", "scope4") and not Arsenal.fits("xbowhunt", "suppressor"), "a scope on a crossbow only")
	p.planks = 9; p.stuff = {"rope": 1, "nails": 20, "spike": 2, "steel": 1, "wire": 1}; p.parts = 2; p.scrap = 3; p.bandages = 2; ok((await do(p, "arm", "w:bowself")) != "", "needs a blade"); p.weapons["knife"] = 90; p.weapons["hammer"] = 90
	ok((await do(p, "arm", "w:bowself")) == "" and p.weapons.has("bowself") and not p.stuff.has("rope"), "carved a bow"); ok((await do(p, "arm", "w:xbowscrap", "", "", true)) == "" and p.weapons.has("xbowscrap"), "a leaf spring crossbow")
	ok((await do(p, "ammo", "ammo:arrow")) == "" and p.ammo["arrow"] == 6, "six arrows"); ok((await do(p, "ammo", "ammo:bolt")) == "" and p.ammo["bolt"] == 6, "six bolts")
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var seen := {}
	for i in 900: var got := {}; Arsenal.put(got, rng, ["home", "crate"][i % 2]); for k in got: seen[k] = seen.get(k, 0) + 1
	ok(seen.has("w:bowrecurve") and seen.has("w:bowcompound") and seen.has("w:xbowhunt") and seen.has("ammo:arrow") and seen.has("ammo:bolt"), "found in houses and crates")
## 쏘고, 박히고, 도로 줍기
func arrows(m) -> void:
	var p = await bare(m); var w = m.world; p.god = true; p.weapons["bowcompound"] = 1; p.equipped = "bowcompound"; p.ammo = {"arrow": 20}; p.mags["bowcompound"] = 1; seed(4)
	var o: Vector2 = p.position; var rang := [0.0]; w.noise.connect(func(_a, r): rang[0] = maxf(rang[0], r))
	shoot(p, o + Vector2(120, 0)); ok(p.quills.size() + p.brass.size() <= 1 and p.brass.is_empty(), "no casing"); ok(p.mags["bowcompound"] == 0 and p.reload_t > 0.0, "reaches for the next arrow by itself"); p._update_reload(9.0); ok(p.mags["bowcompound"] == 1 and p.ammo["arrow"] == 19, "nocked"); ok(rang[0] < 90.0, "hardly a sound: %.0f" % rang[0])
	p.quills = []; for i in 12: shoot(p, o + Vector2(90, 0))
	ok(p.quills.size() >= 5, "misses stick in the ground: %d" % p.quills.size()); var far := 0.0; for q in p.quills: far = maxf(far, q[0].distance_to(o))
	ok(far < 300.0, "just past where I aimed %.0f" % far); var n: int = p.quills.size(); var had: int = p.ammo["arrow"]
	for q in p.quills.duplicate(): p.position = q[0]; p._pick_quills()
	ok(p.quills.is_empty() and p.ammo["arrow"] == had + n, "picked them all up"); p.position = o
	# 못 본 놈은 한 발, 쫓아오는 놈에게는 덜
	var z := corpse_of(m, o + Vector2(100, 0)); z.dozing = true; var hp := z.health; shoot(p, z.position); await wait(0.1); ok(not is_instance_valid(z) or z.health <= 0.0, "one arrow for one that has not seen me (%.0f)" % hp)
	p.weapons["bowself"] = 1; p.equipped = "bowself"; var stuck := 0; var back := 0
	for i in 8:
		p.quills = []; z = corpse_of(m, o + Vector2(90, 0), Zombie.State.CHASE); z.health = 150.0; z.position = o + Vector2(90, 0); shoot(p, z.position)
		if z.has_meta("quills"): stuck += 1; ok(z.health > 0.0 and p.quills.is_empty(), "stays in it")
		z.hurt(999.0, o); await wait(0.08); back += p.quills.size()
	ok(stuck >= 4 and back == stuck, "%d stuck, %d fell with the body" % [stuck, back])
	z = corpse_of(m, o + Vector2(90, 0)); z.health = 300.0; shoot(p, z.position); p.quills = []; z.free(); ok(p.quills.is_empty(), "nothing from one that only left")
	p.quills = [[o + Vector2(200, 0), 0, 0, "bolt", 1.0], [o + Vector2(210, 0), 0, 0, "arrow", 2.0]]; p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m), "saved"); ok(p.quills.size() == 2 and p.quills[0][3] == "bolt" and p.quills[0][0] is Vector2 and p.weapons.has("bowself"), "kept %s" % [p.quills])
	p.position = o; p.weapons["xbowrepeat"] = 1; p.equipped = "xbowrepeat"; p.ammo["bolt"] = 9; p.mags["xbowrepeat"] = 0; p.reload_t = 0.0; p.start_reload(); p._update_reload(9.0); ok(p.mags["xbowrepeat"] == 6 and p.ammo["bolt"] == 3, "six in the box")
## 화살의 생김새와 박히는 쪽, 총마다 따로 된 그림 (iso_view.gd의 quill, arsenal.gd의 그림)
func shapes(m) -> void:
	for kind in ["arrow", "bolt", "arrow_v", "bolt_v"]:
		for way in [Vector2.RIGHT, Vector2(-0.6, 0.3), Vector2(0.1, -0.55)]:
			var tip := Vector2(50, 40); var head := -INF; var back := INF; var wide := 0.0
			for q: Array in IsoView.quill(tip, way, kind):
				ok(not Geometry2D.triangulate_polygon(q[0]).is_empty(), "a shape that can be filled")
				for v: Vector2 in q[0]:
					var on: float = (v - tip).dot(way.normalized()); head = maxf(head, on); back = minf(back, on)
					if on > -way.length() * 8.0: wide = maxf(wide, absf((v - tip).dot(way.orthogonal().normalized())))
			ok(head >= 0.0 and head < 2.0 and back < -IsoView.QUILL[int(kind.begins_with("bolt"))] * way.length() * 0.9 and wide >= 2.0, "%s: head in front, broad enough to see, feathers behind (%.1f %.1f %.1f)" % [kind, head, back, wide])
	var p = await bare(m); var o: Vector2 = p.position; p.god = true; seed(4); p.weapons = {"bowself": 1}; p.equipped = "bowself"; p.off_hand = ""; p.ammo = {"arrow": 99}
	# 어느 쪽에서 쏘아도, 어디를 보고 있던 놈이어도 깃은 쏜 사람 쪽으로 나와요
	for i in 8:
		var way := Vector2.from_angle(i * PI / 4.0); var z := corpse_of(m, o + way * 80.0, Zombie.State.CHASE); z.set_process(false); z.set_physics_process(false); z.set_meta("yaw", i * 1.3)
		for k in 9:
			z.health = 900.0; z.position = o + way * 80.0
			if not z.has_meta("quills"): shoot(p, z.position)
		ok(z.has_meta("quills"), "one stuck")
		if z.has_meta("quills"):
			var seen := Vector2(way.x - way.y, way.x + way.y).normalized(); var fly := Vector2.from_angle(z.get_meta("quills")[0][1] + i * 1.3); ok(fly.dot(seen) > 0.95, "on the screen it flew away from me (%.2f)" % fly.dot(seen))
			var tail := Vector2.ZERO; var got: Array = IsoView.quill(Vector2.ZERO, fly, "arrow", true)
			for v: Vector2 in got[-1][0]: tail += v
			ok(tail.normalized().dot(seen) < -0.9, "feathers on my side")
		z.free()
	if not Art.ready(): return
	ok(Arsenal.drawn(), "the sheet is there"); var size: Vector2 = Arsenal._sheet.get_size(); var where := {}
	for id in Arsenal.GUNS:
		if not Arsenal._book.has(id): ok(false, "no picture of " + id); continue
		var mods := {}
		for slot in Arsenal.SLOTS:
			for mod in Arsenal.MODS:
				if Arsenal.MODS[mod]["slot"] == slot and Arsenal.fits(id, mod): mods[slot] = mod
		var bare_one: Array = Arsenal._layers(id, {}); var full: Array = Arsenal._layers(id, mods)
		ok(not bare_one.is_empty() and full.all(func(l): return Rect2(Vector2.ZERO, size).encloses(l[0]) and l[1].has_area()), "%s with %s" % [id, mods.values()]); where[str(bare_one[0][0])] = id
	ok(where.size() == Arsenal.GUNS.size(), "no two guns share a picture (%d)" % where.size())
## 독화살: 묻히고, 바꿔 메기고, 도로 주워도 독이 남아요 (venom.gd)
func dipped(m) -> void:
	var p = await bare(m); var o: Vector2 = p.position; p.god = true; seed(4); p.weapons = {"bowself": 1}; p.equipped = "bowself"; p.off_hand = ""; p.mags = {"bowself": 1}; p.ammo = {"arrow": 9}; p.stuff = {"venom": 2}; p.reload_t = 0.0
	ok(Items.use(p, "venom").contains("6") and p.ammo["arrow_v"] == 6 and p.ammo["arrow"] == 4 and p.stuff["venom"] == 1, "six dipped, the nocked one put back: %s" % [p.ammo]); p._update_reload(9.0); ok(p.loaded("bowself") == "arrow_v" and p.mags["bowself"] == 1 and p.ammo["arrow_v"] == 5, "a poisoned one nocked")
	p.start_reload(); p._update_reload(9.0); ok(p.loaded("bowself") == "arrow" and p.ammo["arrow_v"] == 6 and p.ammo["arrow"] == 3, "R swaps it for a plain one"); p.start_reload(); p._update_reload(9.0); ok(p.loaded("bowself") == "arrow_v" and p.ammo["arrow"] == 4, "and back")
	# 맞으면 앓고, 화살은 독이 묻은 채로 남아요
	var back := 0; var stuck := 0; var sick := 0
	for i in 8:
		p.quills = []; p.sick.clear(); var z := corpse_of(m, o + Vector2(90, 0), Zombie.State.CHASE); z.set_process(false); z.set_physics_process(false); z.health = 400.0; p.tips["bowself"] = "arrow_v"; shoot(p, z.position); sick += p.sick.size()
		if p.sick.size() == 1 and i == 0:
			var hp := z.health; for k in 90: Venom.tick(p, 0.1)
			ok(absf(hp - z.health - 60.0) < 0.6 and p.sick.is_empty(), "eight seconds of it: %.0f" % (hp - z.health))
		if z.has_meta("quills"): stuck += 1
		z.hurt(9999.0, o); await wait(0.08); for q in p.quills: back += int(q[3] == "arrow_v")
	ok(sick >= 6 and stuck >= 4 and back >= stuck, "%d poisoned, %d stuck, %d fell still wet" % [sick, stuck, back])
	p.quills = [[o, 0, 0, "arrow_v", 1.0]]; p.position = o; var had: int = p.ammo.get("arrow_v", 0); p._pick_quills(); ok(p.ammo["arrow_v"] == had + 1, "picked up, poison and all")
	# 보통 화살로는 안 앓아요. 다 쓰면 남은 갈래로
	p.sick.clear(); p.tips = {}; var y := corpse_of(m, o + Vector2(90, 0), Zombie.State.CHASE); y.set_process(false); y.set_physics_process(false); y.health = 400.0; shoot(p, y.position); ok(p.sick.is_empty(), "a plain one is only an arrow"); y.free()
	p.ammo = {"arrow": 2, "arrow_v": 1}; p.mags["bowself"] = 0; p.tipped = true; p.reload_t = 0.0; p.start_reload(); p._update_reload(9.0); p.mags["bowself"] = 0; p.start_reload(); p._update_reload(9.0); ok(p.loaded("bowself") == "arrow" and p.ammo["arrow"] == 1, "out of poison, on with the plain")
	# 연발 석궁은 한 통에 한 갈래만, 만들기 창에서도, 저장
	p.weapons["xbowrepeat"] = 1; p.equipped = "xbowrepeat"; p.ammo = {"bolt": 9, "bolt_v": 2}; p.mags["xbowrepeat"] = 0; p.start_reload(); p._update_reload(9.0); ok(p.mags["xbowrepeat"] == 2 and p.loaded("xbowrepeat") == "bolt_v", "two in the box"); p.start_reload(); p._update_reload(9.0); ok(p.mags["xbowrepeat"] == 6 and p.ammo["bolt_v"] == 2 and p.ammo["bolt"] == 3, "never mixed: %s" % [p.ammo])
	p.ammo["bolt"] = 6; ok((await do(p, "ammo", "ammo:bolt_v")) == "" and p.ammo["bolt_v"] == 8 and p.ammo["bolt"] == 0 and p.stuff.get("venom", 0) == 0, "dipped at the bench window: %s" % [p.ammo])
	p.nock("bolt_v"); p._update_reload(9.0); p.in_safe_zone = true; ok(SaveGame.write(m) and SaveGame.read(m) and p.loaded("xbowrepeat") == "bolt_v" and p.mags["xbowrepeat"] == 6 and p.ammo["bolt_v"] == 2, "kept in a save"); p.unload("xbowrepeat"); ok(p.ammo["bolt_v"] == 8 and p.tips.get("xbowrepeat", "") == "", "comes out as it went in")
	p.ammo = {}; p.stuff = {"venom": 1}; p.mags = {}; ok(Items.use(p, "venom").contains("없다") and p.stuff["venom"] == 1, "nothing to dip")
	ok(Gear.label("ammo:arrow_v") == "독화살" and (Figure.has("ammo:arrow_v") and Figure.has("ammo:bolt_v") or not Art.ready()), "drawn")
## 놓고, 걸리고, 걷기
func snares(m) -> void:
	var p = await stock(m); var w = m.world; p.stuff = {"wire": 9, "barbwire": 9, "spike": 30}; p.planks = 9; var o := field(m) + Vector2i(1, 1); var c := func(i: int) -> Vector2i: return o + Vector2i(i, 3)
	var soft: String = w.tile_at(o); for i in 8: for j in 5: w.set_tile(o + Vector2i(i, j), ",")
	make(m, "s:cans", c.call(0) + Vector2i.UP, Vector2i.DOWN); ok(w.snares.get(c.call(0), {}).get("k", "") == "cans" and p.stuff["wire"] == 8, "a line of cans")
	make(m, "s:wire", c.call(2) + Vector2i.UP, Vector2i.DOWN); ok(w.snares.get(c.call(2), {}).get("k", "") == "wire" and p.stuff["barbwire"] == 7, "barbed wire")
	make(m, "s:pit", c.call(4) + Vector2i.UP, Vector2i.DOWN); ok(not w.snares.has(c.call(4)) and heard.contains("삽"), "no shovel, no pit"); p.weapons["shovel"] = 90
	make(m, "s:pit", c.call(4) + Vector2i.UP, Vector2i.DOWN); ok(w.snares.get(c.call(4), {}).get("k", "") == "pit" and p.stuff["spike"] == 26, "a pit of spikes"); w.set_tile(c.call(6), "."); make(m, "s:pit", c.call(6) + Vector2i.UP, Vector2i.DOWN); ok(not w.snares.has(c.call(6)), "not through a road")
	for page in p.build_pages(): if "함정" in p.build_menu_text(page): print(p.build_menu_text(page))
	p.position = w.center_of(o + Vector2i(0, 1)); var z := corpse_of(m, w.center_of(c.call(0))); var rang := [0]; w.rattled.connect(func(_c): rang[0] += 1); Snares.tread(w, z, z.position + Vector2(0, 60)); ok(rang[0] == 1, "the cans ring"); Snares.tread(w, z, z.position + Vector2(0, 60)); ok(rang[0] == 1, "once for one")
	z.position = w.center_of(c.call(2)); var hp := z.health; Snares.tread(w, z, z.position); ok(z.health < hp and z.snag_t > 0.5 and Snares.drag(w, z.position) < 0.5, "torn and slowed"); var left: float = w.snares[c.call(2)]["hp"]; ok(left < 90.0, "the wire gives %.0f" % left)
	z.health = 100.0; z.position = w.center_of(c.call(4)); Snares.tread(w, z, z.position); ok(z.health < 20.0 and z.stun > 2.0 and w.snares[c.call(4)]["hp"] == 3.0, "into the pit: %.0f" % z.health); hp = z.health; Snares.tread(w, z, z.position); ok(z.health == hp, "only falls once"); z.free()
	for i in 3: z = corpse_of(m, w.center_of(c.call(4))); Snares.tread(w, z, z.position); z.free()
	ok(w.snares[c.call(4)]["hp"] == 0.0, "filled up"); z = corpse_of(m, w.center_of(c.call(4))); Snares.tread(w, z, z.position); ok(z.health == 100.0, "walks over the bodies"); z.free(); make(m, "s:pit", c.call(4) + Vector2i.UP, Vector2i.DOWN); ok(w.snares[c.call(4)]["hp"] == 4.0, "dug out again")
	# 저장
	var s = w._sector_at(c.call(0)); var back = Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["own"]["snares"].size() == 3 and back.extra["own"]["snares"][c.call(2)]["k"] == "wire", "written down")
	# 나와 차
	p.god = false; p.health = 100.0; p.position = w.center_of(c.call(2)); Snares.mine(p, p.position); ok(p.health < 100.0, "it tears me too"); p.health = 100.0; p.position = w.center_of(c.call(4)); Snares.mine(p, p.position); ok(p.health < 90.0, "my own pit %.0f" % p.health); p.god = true; p.health = 100.0
	var v = car_at(m, "car", w.center_of(c.call(2))); v.speed = 200.0; var t: float = v.part("tires"); Snares.crush(v); ok(v.part("tires") < t and not w.snares.has(c.call(2)), "a car goes through, on worse tyres"); v.position = w.center_of(c.call(4)); hp = v.hp; Snares.crush(v); ok(v.hp < hp and v.speed < 100.0, "a wheel in the pit"); v.free()
	p.position = w.center_of(c.call(0) + Vector2i.UP); p.facing = Vector2i.DOWN; p._look_around(); ok(Snares.near(p) == c.call(0), "within reach"); var had: int = p.stuff["wire"]; p.dismantle(); ok(p.working(), "taking it up"); p._chore["t"] = 99.0; p._work_chore(0.01); ok(not w.snares.has(c.call(0)) and p.stuff["wire"] == had + 1, "some wire back")
	Snares.put(w, c.call(1), "cans", 0); Snares.blow(w, w.center_of(c.call(1)), 90.0); ok(not w.snares.has(c.call(1)), "blown away")
## 자다가 깨기, 걸어오는 좀비
func alarm(m) -> void:
	var p = await stock(m); var w = m.world; p.god = true; var o := field(m) + Vector2i(1, 1); Snares.put(w, o + Vector2i(2, 4), "cans", 0); Snares.put(w, o + Vector2i(3, 4), "wire", 0); p.position = w.center_of(o + Vector2i(2, 1))
	ok(Snares.toward(Vector2.ZERO, Vector2(100, 100)) == "아래쪽" and Snares.toward(Vector2.ZERO, Vector2(100, -100)) == "오른쪽" and Snares.toward(Vector2.ZERO, Vector2(-100, -100)) == "위쪽", "which way")
	p.asleep = true; w.rattled.emit(o + Vector2i(2, 4)); ok(not p.asleep, "wakes me"); await wait(0.2)
	var z := corpse_of(m, w.center_of(o + Vector2i(3, 6)), Zombie.State.CHASE); var hp := z.health; var slow := false
	for i in 70:
		if not is_instance_valid(z): break
		z.state = Zombie.State.CHASE; z._lost = 0.0; z.target = p.position; await wait(0.05); if is_instance_valid(z) and z.snag_t > 0.0: slow = true
	ok(slow or w.snares.get(o + Vector2i(2, 4), {}).get("rang", 0) > 0, "walked into one of them on its own")
	if is_instance_valid(z): z.queue_free()
	var a := Vector2(4000, 4000); w._reset(); ok(w.snares.is_empty() and w.built.is_empty() and w.slabs.is_empty(), "a new world has none of it")
