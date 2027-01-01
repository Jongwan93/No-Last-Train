extends "res://tests/base.gd"
## 글쇠 바꾸기와 조작과 요령 창 (keys.gd, guide.gd)
func frames(n: int) -> void:
	for i in n: await process_frame
func tap(k: int) -> void:
	finger(k, true); await frames(2); finger(k, false); await frames(2)
func finger(k: int, on: bool) -> void:
	if k > 0: hold(k, on); return
	var e := InputEventMouseButton.new(); e.button_index = -k; e.pressed = on; Input.parse_input_event(e)
## 맞바꾸기, 못 바꾸는 글쇠, 적어 두고 읽기, 글 속의 글쇠 이름
func table(_m) -> void:
	Keys.reset(); ok(Keys.job(KEY_E) == KEY_E and Keys.key(KEY_E) == KEY_E and not Keys.changed(), "nothing moved at first")
	ok(Keys.say("E: 문 열기") == "E: 문 열기", "words stay")
	ok(Keys.swap(KEY_E, KEY_G) and Keys.job(KEY_G) == KEY_E and Keys.job(KEY_E) == KEY_G and Keys.key(KEY_E) == KEY_G, "E and G trade")
	ok(Keys.swap(KEY_E, KEY_Y) and Keys.job(KEY_Y) == KEY_G and Keys.job(KEY_E) == KEY_Y and Keys.job(KEY_G) == KEY_E, "and what sits on E goes on to Y")
	var all := {}
	for k in Guide.JOBS: all[Keys.key(k)] = true
	ok(all.size() == Guide.JOBS.size(), "no two jobs on one key")
	for k in [KEY_ESCAPE, KEY_F1, KEY_1, KEY_LEFT, Keys.WHEEL, 0]: ok(not Keys.swap(KEY_E, k) and not Keys.swap(k, KEY_E), "%s stays put" % Keys.name(k))
	ok(Keys.swap(Keys.ATTACK, KEY_CTRL) and Keys.key(Keys.ATTACK) == KEY_CTRL and Keys.job(Keys.ATTACK) == KEY_CTRL, "a mouse button to a key")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Keys.saved())); Keys.reset(); ok(not Keys.changed(), "back to the first"); Keys.restore(kept); ok(Keys.job(KEY_G) == KEY_E and Keys.key(Keys.ATTACK) == KEY_CTRL, "read back from a file")
	for bad in [{"69": 71}, {"69": 71, "71": 71}, {"49": 69, "69": 49}, {"x": 3}, [], null, 5]: Keys.restore(bad); ok(not Keys.changed(), "a broken file is thrown away %s" % [bad])
	Keys.swap(KEY_E, KEY_G); Keys.swap(KEY_X, KEY_F8); Keys.swap(Keys.ATTACK, Keys.AIM)
	var want := {"E: 문 열기": "G: 문 열기", "E: 올라타기   X: 돌보기": "G: 올라타기   F8: 돌보기", "X를 누르면 내린다": "F8를 누르면 내린다", "왼쪽 클릭으로 던진다": "오른쪽 클릭으로 던진다", "Press E to open": "Press G to open", "TEX: 그대로": "TEX: 그대로", "Esc: 닫기": "Esc: 닫기"}
	for s: String in want: ok(Keys.say(s) == want[s], "%s → %s" % [s, Keys.say(s)])
	Keys.reset()
## 바꾼 글쇠로 진짜로 움직이는지
func play(m) -> void:
	Keys.reset(); var p = m.player; p.god = true
	await tap(KEY_I); ok(m.bag_open, "I opens the bag"); await tap(KEY_I); ok(not m.bag_open, "and shuts it")
	Keys.swap(KEY_I, KEY_Y); await tap(KEY_I); ok(not m.bag_open, "I does nothing now"); await tap(KEY_Y); ok(m.bag_open, "Y does it"); await tap(KEY_Y); ok(not m.bag_open, "and shuts it")
	Keys.swap(KEY_D, KEY_SEMICOLON); Keys.swap(KEY_SHIFT, KEY_ALT); var from: Vector2 = p.position
	finger(KEY_D, true); await wait(0.4); finger(KEY_D, false); await frames(2); ok(p.position.distance_to(from) < 2.0, "D no longer walks")
	finger(KEY_SEMICOLON, true); await wait(0.4); var slow: float = p.position.distance_to(from); ok(slow > 8.0, "the new key walks %.0f" % slow)
	finger(KEY_ALT, true); await wait(0.3); ok(p.sprinting, "and the new key runs"); finger(KEY_ALT, false); finger(KEY_SEMICOLON, false); await frames(3)
	Keys.swap(Keys.AIM, KEY_CTRL); finger(KEY_CTRL, true); await wait(0.2); ok(p.aiming, "aiming on a key"); finger(KEY_CTRL, false); await wait(0.1); ok(not p.aiming, "until I let go")
	finger(Keys.AIM, true); await wait(0.1); ok(not p.aiming, "the right button is free now"); finger(Keys.AIM, false)
	p.weapons = {"bat": 90}; p.equipped = "bat"; p._act_cooldown = 0.0; p.stamina = 100.0; Keys.swap(Keys.ATTACK, KEY_COMMA); finger(KEY_COMMA, true); await frames(3); ok(p._act_cooldown > 0.0, "striking on a key"); finger(KEY_COMMA, false)
	Keys.reset()
## 창에서 눌러 바꾸고, 다시 켜도 남고, 영상과 그림과 글이 다 있는지
func window(m) -> void:
	Keys.reset(); Lang.use("ko"); var g: Guide = m.hud.guide; await tap(KEY_F1); ok(g.is_visible_in_tree(), "F1 opens it"); await frames(2)
	ok(g._caps.size() > 60, "%d keys drawn" % g._caps.size()); var shown := {}
	for c in g._caps: shown[c[1]] = true
	for k in Guide.JOBS: ok(shown.has(k), "%s is on the board" % Keys.name(k))
	for k in Guide.JOBS: for at in Guide.JOBS[k][2]: ok(Guide.JOBS[k][2][at].size() == 2 and Glyphs.has(Guide.JOBS[k][1]), "%s has a picture and words" % Keys.name(k))
	g.press_cap(KEY_ESCAPE); ok(g.picked == 0, "Esc cannot be picked"); g.press_cap(KEY_F5); ok(g.picked == 0, "nor an empty key"); g.press_cap(KEY_G); ok(g.catching(), "G is picked"); await tap(KEY_ESCAPE); ok(g.picked == 0 and g.visible and not m.pause.is_open and not Keys.changed(), "Esc only lets go of it")
	g.press_cap(KEY_G); await tap(KEY_1); ok(g.catching() and not Keys.changed(), "a number is refused"); await tap(KEY_Y); ok(not g.catching() and Keys.key(KEY_G) == KEY_Y, "a key pressed takes it")
	g.press_cap(KEY_F); g.press_cap(KEY_H); ok(Keys.key(KEY_F) == KEY_H and Keys.key(KEY_H) == KEY_F and not m.body_open, "a key clicked takes it")
	Keys.reset(); Difficulty.load_settings(); ok(Keys.key(KEY_G) == KEY_Y and Keys.key(KEY_F) == KEY_H, "remembered after a restart"); g.back_to_first(); Difficulty.load_settings(); ok(not Keys.changed(), "and put back")
	for one in ["ride", "build", "foot"]: g.show_mode(one); await frames(2); ok(g._caps.size() > 60, one)
	g.show_tab("how"); var n := 0; var films := Art.ready() and DirAccess.dir_exists_absolute("res://assets/film")
	for part: Array in Guide.LESSONS:
		for l: Array in part[1]:
			n += 1; g.show_lesson(l[0]); await frames(1); ok(Glyphs.has(l[2]) and l[4].size() > 0 and l[3].all(func(k): return Guide.JOBS.has(k)), "%s: %s" % [l[0], l[1]])
			if films: ok(g._film.visible and g._film.stream != null and g._film.loop, "its film runs")
	ok(n == 40, "%d lessons" % n); g.show_tab("home"); ok(Guide._pages("home").size() == 3 and Guide._pages("home")[0][1].any(func(l): return l[0] == g.lesson) or g.lesson == "pier", "the house page opens on its own lesson: " + g.lesson); await tap(KEY_F1); ok(not g.visible and not g._film.is_playing(), "F1 shuts it and the film stops")
