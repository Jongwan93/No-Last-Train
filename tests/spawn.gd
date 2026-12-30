extends "res://tests/base.gd"
## 시작할 도시 고르기 (world.gd의 _start_in, start_screen.gd의 town)
func run() -> void:
	await process_frame
	var part: String = OS.get_cmdline_user_args()[0]
	if part.begins_with("every"): await every(int(part.trim_prefix("every")))
	else: await call(part)
	print("DONE ", part, " FAILS ", fails); quit(fails)
## 모든 도시와 마을을 열둘로 나눠서: 그 도시의 주거 건물 안, 좀비 없는 방, 밖으로 나갈 수 있는 집에서 눈을 떠요
func every(n: int) -> void:
	var names: Array = []
	var plan := Region.new(777 if n % 2 == 0 else 5); for t in plan.towns: names.append(t["name"])
	ok(names.size() == 52, "%d towns" % names.size()); var kinds := {}; var beds := 0; var shut := 0; var all := 0; var slow := 0; var spots := {}
	for i in range(n, names.size(), 12):
		for again in (2 if i < 12 else 1):
			var w := WorldMap.new(); w.seed = plan.seed; w.start_town = names[i]; var t0 := Time.get_ticks_msec(); root.add_child(w); slow = maxi(slow, Time.get_ticks_msec() - t0)
			var c := w.start_cell; var b := w.building_at(c); all += 1; var kind: String = w.buildings[b]["type"] if b >= 0 else "?"
			if not (kind in Buildings.HOMES and w.plan.town_at(w.sector_key(c)).get("name", "") == names[i] and w.walkable(c, 0) and w.is_indoor(c) and w.plan.start_cell == c): ok(false, "%s: %s %s" % [names[i], kind, c])
			if not w._way_out(c): ok(false, "%s: no way out of %s %s" % [names[i], kind, c])
			for f in w.foes_of(w.sector_key(c)): if w.building_at(Vector2i(int(f[0]), int(f[1]))) == b: ok(false, names[i] + ": not alone")
			if w.plan.tier_at(c) > 0.35: ok(false, "%s: danger %.2f" % [names[i], w.plan.tier_at(c)])
			if w.plan.ash_at(w.sector_key(c)) > 0: ok(false, names[i] + ": burnt")
			if w.plan.home_town() != i: ok(false, names[i] + ": home town")
			kinds[kind] = kinds.get(kind, 0) + 1; beds += int(w.by_bed(c)); shut += int(w.zone_of(c) >= 0); spots[c] = true
			root.remove_child(w); w.free(); await process_frame
	ok(all > 4 and beds > all * 0.7, "%d starts %s, %d by a bed, %d shut in, slowest %d ms" % [all, kinds, beds, shut, slow]); ok(spots.size() == all, "never the same room twice")
## 첫 화면에서 도시를 골라 시작하고, 저장하고, 이어 하고, 죽은 뒤
func screen() -> void:
	Difficulty.use(Difficulty.PRESETS[1])
	var up := func() -> StartScreen:
		for i in 80:
			await wait(0.1)
			if current_scene == null: continue
			for n in current_scene.find_children("*", "Control", true, false):
				if n is StartScreen and paused: return n
		return null
	change_scene_to_file("res://main.tscn"); var s: StartScreen = await up.call(); s.open("new"); s.open("town"); var rows: Array = s._rows(); var many := 0
	for r in rows: many += r.size()
	ok(many == 54 and s._towns(2).size() == 10 and s._towns(1).size() == 12 and s._towns(0).size() == 30, "every town to choose: %d" % many)
	s.press(KEY_DOWN); ok(s.town == "그레이하버", "down to the biggest"); s.press(KEY_RIGHT); ok(s.town == rows[1][1], "right: " + s.town); s.press(KEY_UP); s.press(KEY_UP); ok(s.town == rows[-1][1], "wraps round: " + s.town)
	for name in s._towns(-1): if s._about(name).size() < 2: ok(false, "nothing to say about " + name)
	print(s._about("그레이하버"), s._about("샌디코브"), s._about("윈터셋")); s.press(KEY_ESCAPE); ok(s.mode == "new", "back to the person")
	s.town = "레드필드"; s.who = "가람"; s.press(KEY_ENTER); await wait(0.3); s = await up.call(); var g = current_scene; var w = g.world; var p = g.player; var here: Vector2i = w.cell_of(p.position)
	ok(s != null and s.mode == "story" and s.lines[2].contains("레드필드"), "story: " + s.lines[2]); ok(w.building_at(here) >= 0 and w.buildings[w.building_at(here)]["type"] in Buildings.HOMES and here == w.start_cell, "in a home")
	ok(g.zombies.get_children().all(func(z) -> bool: return w.building_at(w.cell_of(z.position)) != w.building_at(here)), "alone in it"); ok(g.maps.known.size() == 1 and w.plan.towns[g.maps.known.keys()[0]]["name"] == "레드필드", "knows the streets of its own town")
	ok(g.traders.size() >= 0 and g.vehicles != null, "the rest is there"); s.press(KEY_SPACE); s.press(KEY_SPACE); await wait(1.6); ok(not paused and SaveGame.exists(), "running and saved")
	var start: Vector2i = w.start_cell; g._greet_town(); ok(not g.arrived.has("레드필드"), "no greeting at home"); reload_current_scene(); await wait(0.3); s = await up.call(); g = current_scene
	ok(s.saved and g.world.start_cell == start and g.world.plan.start_cell == start and g.story_line().contains("레드필드"), "loads back: " + g.story_line())
	var street: Vector2i = g.world.street_by_start(); ok(g.world.building_at(street) < 0 and g.world.walkable(street, 0), "the next one comes in from the street")
	s.open("new"); s.town = StartScreen.ANY; s.press(KEY_ENTER); await wait(0.3); s = await up.call(); g = current_scene; ok(g.world.start_town != "" and g.world.plan.home_town() >= 0, "anywhere: " + g.world.start_town)
