extends SceneTree
## 장소 만들기 시험: 화면 없이 구역만 만들어 봐요
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c: fails += 1
func _initialize() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	if part == "plan": plans()
	elif part == "game": await game()
	else: build(int(part.trim_prefix("build")))
	print("DONE FAILS ", fails)
	quit(fails)
func plans() -> void:
	for sd in [777, 12, 99]:
		var p := Region.new(sd); var n := {}
		for k in p.places: n[p.places[k]] = n.get(p.places[k], 0) + 1
		print(sd, " ", n)
		var missing: Array = Places.LIST.keys().filter(func(id): return not n.has(id))
		ok(missing.is_empty() or missing == ["lodge"], "seed %d missing %s" % [sd, missing])
		var q := Region.new(sd); ok(q.places == p.places, "same seed same places")
		var near := {}
		for k in p.places:
			if p.town_at(k).get("start", false): near[p.places[k]] = true
		ok(near.has("school") and near.has("police") and near.has("fire"), "start town has %s" % [near.keys()])
	# 표에 빠진 것이 없는지
	for t in Buildings.TYPES:
		for r in Buildings.TYPES[t]["rooms"]: if not Buildings.ROOMS.has(r): ok(false, "room " + r)
	for r in Buildings.ROOMS:
		for f in Buildings.ROOMS[r]: if not Buildings.FURNITURE.has(f): ok(false, "furniture " + f)
	for f in Buildings.FURNITURE: if not IsoView.FURN_ART.has(f): ok(false, "art " + f)
	ok(true, "tables checked")
func build(half: int) -> void:
	var p := Region.new(777); var seen := {}; var types := {}; var slow := 0
	var ids: Array = Places.LIST.keys()
	for key in p.places:
		var id: String = p.places[key]
		if ids.find(id) % 3 != half or seen.get(id, 0) >= 2: continue
		seen[id] = seen.get(id, 0) + 1
		var t0 := Time.get_ticks_msec()
		var s := Sector.generate(p, key)
		slow = maxi(slow, Time.get_ticks_msec() - t0)
		var again := Sector.generate(p, key)
		ok(again.tiles == s.tiles and again.furniture == s.furniture, id + " same every time")
		for b in s.buildings: types[b["type"]] = true
		ok(not s.buildings.is_empty(), "%s has %d buildings, %d furniture, %d vehicles" % [id, s.buildings.size(), s.furniture.size(), s.vehicles.size()])
		var bad := 0
		for b in s.buildings:
			var r := Rect2i(b["x"], b["y"], b["w"], b["h"])
			var doors := 0
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if "do".contains(s.tile_at(Vector2i(x, y))): doors += 1
			if doors == 0 or not Buildings._all_reachable(s, r): bad += 1
		ok(bad == 0, "%s: every building can be entered" % id)
		var stuck := 0
		for v in s.vehicles:
			var t := s.tile_at(Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0)))
			if (v["kind"] == "boat") != (t == "~") or (v["kind"] != "boat" and not Sector.OPEN.contains(t)): stuck += 1
		ok(stuck == 0, "%s: vehicles on proper ground" % id)
		if id == "airport":
			var free := true
			for x in 50: free = free and s.tile_at(Vector2i(s.ox + 8 + x, s.oy + 50)) == "."
			ok(free, "runway clear")
	print(types.keys(), " slowest ", slow, "ms")
	ok(slow < 900, "generation time %d ms" % slow)
func game() -> void:
	var m: Node = load("res://scripts/main.gd").new()
	m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	await create_timer(0.4).timeout
	var i := 0
	for id in ["military", "airport", "chinatown", "school", "beach"]:
		var key: Vector2i = m.world.plan.places.find_key(id)
		m.player.position = m.world.center_of(key * 64 + Vector2i(30, 24)); m.player.health = 100.0
		await create_timer(0.6).timeout
		ok(m.world.place_name(m.player.position).contains(Places.name_of(id)), m.world.place_name(m.player.position))
		var n := 0
		for z in m.zombies.get_children(): if m.world.sector_key(m.world.cell_of(z.position)) == key: n += 1
		print(id, " zombies ", n, " target ", m._sector_target(key))
