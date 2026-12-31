extends "res://tests/base.gd"
## 둘레의 강과 동쪽 다리, 치유약과 결말 (crossing.gd)
func boot() -> Node: return super.boot()
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
func deck(m, x: int, y := 32) -> Vector2: return m.world.center_of(Vector2i(x, m.world.plan.crossing.y * 64 + y))
func to(m, x: int, y := 32) -> void:
	m.world.focus(deck(m, x, y)); m.player.position = deck(m, x, y); m.player.level = 0; await wait(0.3); clear_out(m)

## 강은 끊긴 데 없이 지도를 두르고, 먼저 있던 것은 하나도 안 잠겨요. 다리로 이어지는 도로가 있어요
func plan(m) -> void:
	for sd in [777, 5, 4242]:
		var p := Region.new(sd); var none := PackedInt32Array(); var dry := 0; var wide := 9999; var drowned := 0
		for i in range(0, Region.TW, 24):
			for side in 3:
				var n := 0; var c := Vector2i(i, 0)
				while n < 260:
					c = [Vector2i(n, i), Vector2i(Region.TW - 1 - n, i), Vector2i(i, n)][side]
					if p.water_at(c.x, c.y, none) != 2: break
					n += 1
				if n < 60: dry += 1
				wide = mini(wide, n)
		for k in p.sites: if not p.sites[k] in ["crossing", "span"] and p.wet[k.y * Region.SW + k.x] == 1 and p.rim_at(k.x * 64 + 32, k.y * 64 + 32) < 40.0: drowned += 1
		for y in Region.SH:
			for x in Region.SW: if Region.edge(Vector2(x, y) * 64.0 + Vector2(32, 32)) < 190.0 and p.kind_at(Vector2i(x, y)) != Region.WILD: drowned += 1
		ok(dry == 0 and wide >= 80, "seed %d: water all around, %d wide at the least" % [sd, wide]); ok(drowned == 0, "nothing of the old land is under it")
		var g := p.crossing; var mid := Vector2(Region.SW, Region.SH) * 0.5; ok(g.x == Region.SW - 4 and p.sites[g] == "crossing" and Trail.way(Vector2i(mid), g) == "동쪽", "the bridge is in the east %s" % g)
		var x := g.x - 1; var road := 0
		while x > 0 and p.roads_at(Vector2i(x, g.y)) == 2: x -= 1; road += 1
		ok(road > 0 and (p.roads_at(Vector2i(x, g.y)) != 0 or p.roads_at(Vector2i(x + 1, g.y - 1)) & 1 or p.roads_at(Vector2i(x + 1, g.y)) != 2), "a road of %d blocks leads to it" % road)
		var im := p.map_image(); ok(im.get_pixel(1, 100).is_equal_approx(im.get_pixel(Region.SW - 2, 200)) and im.get_pixel(150, 1).b > im.get_pixel(150, 1).r, "the map shows the river")

## 걸어서 끝까지 이어지고 옆으로는 못 새요. 옛 저장의 빈 땅은 새로 만들어요
func walk(m) -> void:
	var w = m.world; var g: Vector2i = w.plan.crossing; var y0 := g.y * 64
	for i in 4: w.focus(w.center_of((g + Vector2i(i, 0)) * 64 + Vector2i(32, 32))); await wait(0.2)
	clear_out(m); var blocked := 0; var leaks := 0; var wet := 0
	w.focus(w.center_of(g * 64 + Vector2i(32, 32)))          # 끝까지 갔다가 돌아왔으니 첫 구역을 다시 불러와요
	for x in range(g.x * 64 + 44, Region.TW):
		w.focus(w.center_of(Vector2i(x, y0 + 32))) if x % 64 == 0 else null
		var free := 0
		for y in range(y0 + 27, y0 + 37): if w.walkable(Vector2i(x, y), 0): free += 1
		if free < 3 and x != Crossing.GATE: blocked += 1
		for y in [y0 + 26, y0 + 37]: if w.walkable(Vector2i(x, y), 0): leaks += 1
		if w.tile_at(Vector2i(x, y0 + 45)) == "~": wet += 1
	ok(blocked == 0 and leaks == 0, "the deck is open all the way, railed on both sides (%d, %d)" % [blocked, leaks]); ok(wet > 90, "over %d cells of water" % wet)
	var shut := 0
	for y in range(y0 + 26, y0 + 38): if not w.walkable(Vector2i(Crossing.GATE, y), 0): shut += 1
	ok(shut == 12, "the far gate is shut from rail to rail"); ok(not w.walkable(Vector2i(Region.TW - 40, y0 - 20), 0), "and nobody swims")
	var s := Sector.generate(w.plan, g + Vector2i(1, 0)); ok(not Crossing.stale(s, "span") and s.foes.size() > 3 and s.vehicles.size() > 1, "abandoned cars and the dead on the bridge"); s.tiles.fill(","); ok(Crossing.stale(s, "span") and not Crossing.stale(s, "hovel"), "an old empty field is made again")
	s = Sector.generate(w.plan, g); ok(s.foes.filter(func(f) -> bool: return f[2] == "soldier").size() > 8 and s.buildings.size() == 1, "the post is held by dead soldiers")

## 노란 선: 처음 둘은 빗나가고 그다음은 맞아요. 돌아서면 그쳐요. 좀비도 못 넘어요
func shots(m) -> void:
	var c: Crossing = m.crossing; var p = m.player; p.god = false; p.health = 100.0
	await to(m, Crossing.LINE - 4, 34); await wait(0.6); ok(c._hailed and c._shots == 0 and p.health >= 99.0, "hailed, not shot")
	await to(m, Crossing.LINE + 6, 34); await wait(3.4); ok(c._shots == 2 and p.health > 97.0, "two warnings (%d, %.0f)" % [c._shots, p.health])
	await wait(2.0); ok(c._shots == 3 and p.health < 97.0, "the third one hits (%.0f)" % p.health)
	await to(m, Crossing.LINE - 4, 34); await wait(3.5); var hp: float = p.health; await wait(1.5); ok(c._over == 0.0 and c._shots == 0 and p.health > hp - 3.0, "silence behind the line")
	p.god = true; var z: Zombie = m.make_zombie_at(deck(m, Crossing.LINE + 8, 30), "walker"); z.set_process(false); await wait(1.0); ok(not is_instance_valid(z) or z.health <= 0.0, "they do not get across either")

## 받침대에서 약을 꺼내는 것은 한 연구소에서 한 번만
func cure(m) -> void:
	var c: Crossing = m.crossing; var w = m.world; var pods := 0; var full := 0; m.player.god = true
	for i in 5:
		var one: Dictionary = w.plan.labs[i]; var o := Lab.main_key(i) * 64; var r: Rect2i = Lab.layout(one["theme"], hash([w.plan.seed, i]))["core"]; var at := Vector2i(-1, -1)
		w.focus(w.center_of(o + r.get_center())); w.deep = true; m.player.position = w.center_of(o + r.get_center() + Vector2i(1, 1)); await wait(0.5); clear_out(m)
		for y in range(-3, 4): for x in range(-3, 4): if w.thing_at(o + r.get_center() + Vector2i(x, y)).get("m", "") == "lbpod": at = o + r.get_center() + Vector2i(x, y)
		if at.y >= 0 or at.x < 0: continue
		pods += 1; m.deeds._scan(); ok(m.deeds.what == "lbpod", "within reach in lab %d" % i)
		if c.acts(at, "pod").size() > 0: full += 1; ok(one["cure"], "the cure is where it should be"); print(c.line(at, "pod")); print(c.lift_out()); ok(m.player.get_item("dawn") == 1 and c.acts(at, "pod").is_empty() and c.lift_out() == "" and m.player.get_item("dawn") == 1, "only one bottle"); w.deep = false
	ok(pods == 5 and full == 1, "five pods, one full")

## 죽어도 약은 사라지지 않아요
func fallen(m) -> void:
	var c: Crossing = m.crossing; m.player.add_item("dawn", 1); ok(c.drop() and c.lost.x >= 0 and m.world.thing_at(c.lost)["id"] == "dawncase", "left where they fell"); ok(c.marks().size() == 1 and c.marks()[0][1].contains("떨어뜨린"), "and on the map")
	m.player.stuff.erase("dawn"); var at := c.lost; var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_save())); c.lost = Vector2i(-1, -1); c.from_save(d); ok(c.lost == at, "remembered"); c.acts(at, "case")[0][1].call(); ok(m.player.get_item("dawn") == 1 and c.lost.x < 0 and c.marks().is_empty(), "picked up again")

## 인터폰, 문, 결말, 그 뒤
func ending(m) -> void:
	var c: Crossing = m.crossing; var p = m.player; var w = m.world; var phone := Vector2i(Crossing.LINE - 2, w.plan.crossing.y * 64 + 36); p.god = true
	await to(m, Crossing.LINE - 3, 35); m.deeds._scan(); ok(m.deeds.what == "spanphone" and m.deeds.touch(), "the phone"); var n: int = c.acts(phone, "span").size(); m.ask.pressed(2, false); await wait(0.2); ok(m.ask != null and m.ask.text().contains("새벽"), "they say what would open it"); print(m.ask.text()); m.close_text()
	c.open_up(); ok(not c.open, "nothing to show, nothing opens"); p.add_item("dawn", 1); ok(c.acts(phone, "span").size() == n + 1, "something to show"); await to(m, Crossing.LINE + 5); await wait(4.0); ok(c._shots == 0, "nobody shoots at the bottle")
	c.open_up(); ok(c.open and w.walkable(Vector2i(Crossing.GATE, w.plan.crossing.y * 64 + 32), 0), "the gate opens"); await to(m, Crossing.OUT - 3); ok(not c.ended, "not yet"); m.refuge.met = true
	m.player.position = deck(m, Crossing.OUT + 1); await wait(0.5); ok(c.ended and p.get_item("dawn") == 0 and not c.open and not w.walkable(Vector2i(Crossing.GATE, w.plan.crossing.y * 64 + 32), 0), "over, and shut behind"); ok(p.position.x < deck(m, Crossing.LINE).x, "back on this side")
	var s: StartScreen = null
	for l in m.get_children(): if l is CanvasLayer: for k in l.get_children(): if k is StartScreen: s = k
	ok(s != null and s.lines.size() == 6 and s.lines[-1].contains("첫차") and s.lines[2].contains("로웬"), "the last words"); print("\n".join(s.lines)); print(s.ending)
	s._skip(); s._skip(); ok(s.mode == "end", "sunrise"); s._age = 3.0; s.press(KEY_RIGHT); ok(s.line == 1, "choose"); s.press(KEY_LEFT); s.press(KEY_ENTER); await create_timer(1.6, true, false, true).timeout; ok(not paused and not is_instance_valid(s), "and live on")
	ok(c.acts(phone, "span").size() == 2, "news and a parcel"); c.acts(phone, "span")[1][1].call(); m.close_text(); ok(p.get_item("antibiotic") >= 2 and c.acts(phone, "span").size() == 1, "one parcel at a time"); await to(m, Crossing.LINE + 5); await wait(3.0); ok(c._shots == 0, "no more guns"); ok(m.refuge.about_cure(1).contains("이름"), "the three have heard")

## 물살이 배를 밀어내요
func stream(m) -> void:
	var w = m.world; var at := Vector2i(12, 6400); m.player.position = w.center_of(at); w.focus(w.center_of(at)); await wait(0.3); ok(w.tile_at(at) == "~", "deep water at the edge [%s] %s %s %s" % [w.tile_at(at), w.sector_key(at), w.is_loaded(w.sector_key(at)), w.plan.water_at(12, 6400, PackedInt32Array())]); var v = m._spawn_vehicle("boat", w.center_of(at)) if m.has_method("_spawn_vehicle") else null
	if v == null: v = Vehicle.new(); v.world = w; v.kind = "boat"; v.position = w.center_of(at); m.add_child(v)
	m.player.vehicle = v; m.player.position = v.position; var x: float = v.position.x
	for i in 40: m.crossing._stream(0.05)
	ok(v.position.x > x + 300.0, "pushed back %.0f" % ((v.position.x - x) / 48.0)); m.player.vehicle = null
