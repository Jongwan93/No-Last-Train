extends "res://tests/people.gd"
## 어려운 선택 열 가지 (choices.gd)와 설정
func setup(m) -> void:
	m.cycle.clock = 600.0; m.cycle.day = 6; m.forts.auto = false; m.people.auto = false; m.events.auto = false; m.choices.auto = false
	m.player.vit.reset(); clear_out(m)
func feels(m, what: String) -> float: return m.player.vit.get(what)
## 이름이 이 글로 시작하는 일을 골라요
func pick(ask, start: String) -> bool:
	var list: Array = ask.acts() if ask.has_method("acts") else ask.home.case_acts(ask)
	for e in list:
		if String(e[0]).begins_with(start): e[1].call(); return true
	print("no act ", start, " in ", list.map(func(e): return e[0])); return false
## 뒷일을 바로 불러요
func later(m, day: int) -> void:
	m.cycle.day = day; m.choices.on_day(day)
func boss(m, key: Vector2i) -> Survivor: return m.forts.here[key]["folk"][0]
func fort_ask(m, key: Vector2i, s = null) -> Forts.FortAsk:
	var a := Forts.FortAsk.new(m.forts, key, boss(m, key) if s == null else s); m.open_ask(a); return a
func kids(m, key: Vector2i) -> int: return m.forts.here[key]["folk"].filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion() and s.kid > 0).size()
func notes_near(m, key: Vector2i) -> Array:
	var out := []; var p: Dictionary = m.forts.plan_of(key)
	for d in [-2, -3, -4]: for a in range(6, 14):
		var t: Dictionary = m.world.thing_at(Traces.spot(p, d, a))
		if t.get("id", "") == "note": out.append(t["text"])
	return out

func winter(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var key := await at_fort(m, "orphan", 6); m.forts.like(key, 60.0); stand(m, key, 6)
	ok(Q.begin("winter") and not Q.rested("winter"), "a hard winter"); ok(not Q.air().is_empty() and m.radio._local().size() > 0, "on the radio: " + str(Q.air()[0][0]))
	p.add_item("antibiotic", 1); p.add_item("can", 6); var a := fort_ask(m, key); print(a.text()); ok(a.acts().size() >= 3 and a.text().contains("열이"), "they ask")
	var w0: float = m.forts.of(key)["power"]; ok(pick(a, "항생제") and p.get_item("antibiotic") == 0 and m.forts.of(key)["power"] > w0 + 25.0 and feels(m, "proud") > 25.0, "medicine"); ok(p.moods().any(func(x): return x[0] == "proud"), "a warm moodle")
	later(m, 8); await wait(0.2); ok(notes_near(m, key).size() == 1 and notes_near(m, key)[0].contains("크레파스"), "a drawing at the gate"); ok(not Q.rested("winter"), "not again so soon")
	Q.done.clear(); m.cycle.day = 20; Q.begin("winter"); a = fort_ask(m, key); var c0: int = p.get_item("can"); ok(pick(a, "먹을 것을") and p.get_item("can") == c0 - c0 / 2, "half of it"); Q.later.clear()
	Q.done.clear(); p.vit.reset(); Q.begin("winter"); a = fort_ask(m, key); var n := kids(m, key); ok(pick(a, "나도") and feels(m, "guilt") > 5.0, "nothing to give"); later(m, 22); await wait(0.2)
	ok(kids(m, key) == n - 2 and int(m.forts.of(key)["dug"]) == 2 and feels(m, "guilt") > 35.0, "two fewer lights (%d, %d)" % [n, kids(m, key)]); ok(p.moods().any(func(x): return x[0] == "guilt" and x[1] >= 2), "a heavy moodle")
	var s0: float = p.vit.stress; p.vit.guilt = 60.0; later(m, 23); ok(p.vit.stress > s0 + 10.0, "bad dreams")

func bitten(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var key := await at_fort(m, "orphan", 6); m.forts.like(key, 60.0); stand(m, key, 6); await wait(0.3)
	Q.begin("bitten"); var s: Survivor = Q.secret(key); ok(s != null, "somebody hides something"); p.position = s.position + Vector2(50, 0); await wait(0.6); ok(Q.state["bitten"]["called"], "whispers")
	var a := fort_ask(m, key, s); ok(pick(a, "왜 혼자") and a.line.contains("이빨"), "the secret"); ok(a.acts().size() >= 4, "choices"); var n := kids(m, key)
	ok(pick(a, "아무에게도") and feels(m, "doubt") > 30.0, "keep it"); var bad := 0; var good := 0
	for i in 30:
		var f: Dictionary = m.forts.of(key); f["kids"] = 8; f["gone"] = 0; f["graves"] = 0; f["dug"] = 0; p.vit.reset(); Q._then_bitten_hid({"key": [key.x, key.y]}); if feels(m, "guilt") > 30.0 and int(f["kids"]) == 5: bad += 1
		elif feels(m, "proud") > 10.0 and int(f["kids"]) == 8: good += 1
	ok(bad > 4 and good > 4 and bad + good == 30, "either way (%d bad, %d good)" % [bad, good])
	var f: Dictionary = m.forts.of(key); f["kids"] = 8; f["gone"] = 0; m.forts._people(key); await wait(0.1); Q.later.clear(); Q.done.clear(); Q.begin("bitten"); Q.state["bitten"]["heard"] = true; s = Q.secret(key); a = fort_ask(m, key, s); n = kids(m, key); p.vit.reset()
	ok(pick(a, "선생님") and feels(m, "guilt") > 20.0, "told"); await wait(0.3); ok(kids(m, key) == n - 2 and Q.secret(key) != s and a.done, "the two are sent away (%d of %d)" % [kids(m, key), n]); ok(m.people.folk().filter(func(x): return x.kid > 0).size() == 2, "walking off"); later(m, 9); ok(feels(m, "guilt") < 24.0 or feels(m, "doubt") > 0.0, "an answer, or none")
	Q.done.clear(); Q.begin("bitten"); Q.state["bitten"]["heard"] = true; p.add_item("cure", 1); a = fort_ask(m, key, Q.secret(key)); ok(pick(a, "귀한 약") and p.get_item("cure") == 0 and feels(m, "proud") > 30.0, "the cure"); later(m, 11); ok(feels(m, "proud") > 40.0, "bottle caps")

func thief(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var w = m.world; ok(not Q.begin("thief"), "nothing to steal")
	var box := Vector2i(-1, -1)
	for c in near_doors(m):
		for d in WorldMap.DIRS:
			if w.zone_of(c + d) >= 0 and w.is_indoor(c + d): box = c + d; break
		if box.x >= 0: break
	w._claimed[w.zone_of(box)] = true; w.facilities[box] = {"type": "N", "items": {"can": 6}, "wear": {}}
	if Q.pantry().is_empty(): ok(false, "pantry"); return
	ok(Q.begin("thief") and Q.state["thief"]["took"].size() == 1, "cans missing " + str(Q.state["thief"]["took"])); var at: Vector2 = w.center_of(Vector2i(int(Q.state["thief"]["at"][0]), int(Q.state["thief"]["at"][1])))
	p.position = w._free_spot(at); Q.state["thief"]["go"] = 0.0; await wait(1.0); clear_out(m); var s: Survivor = Q.actor("thief"); ok(s != null and s.kid > 0 and Q.state["thief"]["step"] == "run", "a small shadow")
	if s == null: return
	ok(not Q.talk(s), "too busy running"); var nest := Vector2(Q.state["thief"]["nest"][0], Q.state["thief"]["nest"][1]); var was := s.position; await wait(1.5); clear_out(m); ok(s.position.distance_to(was) > 60.0, "runs (%.0f)" % s.position.distance_to(was))
	s.position = nest; p.position = w._free_spot(nest + Vector2(70, 0)); await wait(1.0); clear_out(m); ok(Q.state["thief"]["step"] == "nest" and m.people.folk().filter(func(x): return x.kid > 0).size() == 3, "three of them")
	ok(Q.talk(s) and m.ask is Choices.CaseAsk, "talk"); print(m.ask.text()); var a = m.ask; p.add_item("can", 4); var c0: int = p.get_item("can"); ok(a.home.case_acts(a).size() == 4, "four ways (%d)" % a.home.case_acts(a).size())
	ok(pick(a, "가진 것도") and p.get_item("can") == c0 - 2 and feels(m, "proud") > 20.0 and not Q.state.has("thief"), "shared"); await wait(0.2); ok(s.mind["leave"], "goes home"); later(m, 9); ok(Q.truce >= 10, "a warning in return")
	for x in m.people.folk(): x.queue_free()
	await wait(0.2)
	# 요새까지
	Q.state["thief"] = {"day": m.cycle.day, "step": "nest", "took": {"can": 2}, "n": 1}; s = m.people._make(w._free_spot(p.position + Vector2(60, 0)), "roam", "", 1); s.mind = Q._mind("thief", ""); Q.cast["thief"] = s; Q._little_ones(s); a = Choices.CaseAsk.new(Q, s); m.open_ask(a)
	var g: float = feels(m, "guilt"); ok(pick(a, m.forts.title(m.people.nearest_fort(true)) + "까지") and s.mind["kind"] == "kids" and s.mind["follow"], "come with me"); await wait(0.6); ok(is_instance_valid(s) and not Q.state.has("thief") and m.people.folk().filter(func(x): return x.kid > 0).size() == 3, "all three")
	Q.state["thief"] = {"day": m.cycle.day, "step": "nest", "took": {"can": 2}, "n": 1}; var t: Survivor = m.people._make(w._free_spot(p.position), "roam", "", 1); t.mind = Q._mind("thief", ""); Q.cast["thief"] = t; a = Choices.CaseAsk.new(Q, t); m.open_ask(a); c0 = p.get_item("can"); ok(pick(a, "도로") and p.get_item("can") == c0 + 2 and feels(m, "guilt") > g + 20.0, "took them back")

func knock(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var w = m.world; var c := {"day": 6, "at": 0.0, "step": "wait"}; await wait(0.3)
	var spot := []
	for cell in w.world_doors() if w.has_method("world_doors") else near_doors(m): 
		for d in WorldMap.DIRS:
			if w.is_open(cell + d) and w.is_indoor(cell - d) and w.walkable(cell - d, 0) and w.zone_of(cell + d) < 0: spot = [cell, cell + d]; break
		if not spot.is_empty(): break
	ok(not spot.is_empty(), "a door"); if spot.is_empty(): return
	p.position = w.center_of(spot[0] * 2 - spot[1]); m.cycle.clock = DayCycle.DAY_LEN + 400.0; m.cycle.is_night = true
	Q.state["knock"] = c; Q.knock_at(c, spot); var s: Survivor = Q.actor("knock"); ok(s != null and m.zombies.get_child_count() >= 4, "someone runs, something follows"); ok(c["step"] == "run", "running")
	clear_out(m); s.position = w.center_of(spot[1]); await wait(0.6); ok(c["step"] == "door", "knocking"); await wait(0.6)
	w.toggle_door(spot[0]); await wait(0.5); ok(w.tile_at(spot[0]) == "o" and c["step"] == "in", "open"); clear_out(m); await wait(2.5); clear_out(m); ok(not Q.state.has("knock") and feels(m, "proud") > 20.0 and s.mind.get("safe", false), "safe inside")
	ok(Q.talk(s), "talk"); print(m.ask.text()); var n: int = m.company.mates().size(); ok(pick(m.ask, "같이 지내자") and m.company.mates().size() == n + 1, "stays")
	# 안 열면
	w.toggle_door(spot[0]); Q.done.clear(); c = {"day": 6, "at": 0.0, "step": "wait"}; Q.state["knock"] = c; Q.knock_at(c, spot); s = Q.actor("knock"); clear_out(m); s.position = w.center_of(spot[1]); await wait(0.6); c["left"] = 0.2; await wait(0.8)
	ok(not Q.state.has("knock") and feels(m, "guilt") > 20.0, "it stops"); later(m, 7); ok(w.loot.keys().any(func(k): return Vector2(k.x - spot[1].x, k.y - spot[1].y).length() < 4.0 and w.loot[k]["items"].has("bandage")), "a bag by the door")
func near_doors(m) -> Array:
	var out := []; var at: Vector2i = m.world.cell_of(m.player.position)
	for r in range(1, 50): for y in range(-r, r + 1): for x in range(-r, r + 1):
		if maxi(absi(x), absi(y)) == r and m.world.tile_at(at + Vector2i(x, y)) == "d": out.append(at + Vector2i(x, y))
	return out

func deal(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var key := await at_fort(m, "farm", -12); m.forts.of(key)["met"] = true
	var den := Vector2i(-1, -1)
	for k in m.world.plan.sites: if m.people.is_lair(k): den = k; break
	Q.state["deal"] = {"key": [key.x, key.y], "den": [den.x, den.y], "day": 6, "at": 0.0}; Q.send_envoy(Q.state["deal"], m.world._free_spot(p.position + Vector2(120, 0))); var s: Survivor = Q.actor("deal"); await wait(0.6); ok(s.mind["said"], "a man with a proposal")
	Q.talk(s); print(m.ask.text()); ok(pick(m.ask, "모른다") and Q.wrath == 7 and feels(m, "proud") > 5.0 and feels(m, "doubt") > 10.0, "refused"); p.stash_scrap = 100; m.cycle.day = 7; ok(m.raid_count() > 0, "they come"); m.cycle.day = 6
	Q.state["deal"] = {"key": [key.x, key.y], "den": [den.x, den.y], "day": 6, "at": 0.0}; Q.send_envoy(Q.state["deal"], m.world._free_spot(p.position + Vector2(120, 0))); Q.talk(Q.actor("deal")); ok(pick(m.ask, "뒷문") and Q.truce == 18 and m.raid_count() == 0, "sold")
	later(m, 7); ok(float(m.forts.of(key)["siege"]) > 0.0 or not m.forts.alive(key), "smoke over there"); ok(feels(m, "guilt") > 40.0, "my doing")
	var good := 0; var bad := 0
	for i in 24:
		Q.truce = 9; p.vit.reset(); m.people.of(den)["left"] = 6; Q._then_deal_lied({"key": [key.x, key.y], "den": [den.x, den.y]})
		if int(m.people.of(den)["left"]) == 3 and feels(m, "proud") > 0.0: good += 1
		elif Q.wrath == m.cycle.day and Q.truce == 0: bad += 1
	ok(good > 3 and bad > 3 and good + bad == 24, "a lie goes either way (%d, %d)" % [good, bad])

func warn(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var key := await at_fort(m, "orphan", 6); m.forts.like(key, 60.0); stand(m, key, 6)
	var den := Vector2i(-1, -1)
	for k in m.world.plan.sites: if m.people.is_lair(k): den = k; break
	var fresh := func() -> Dictionary: return {"key": [key.x, key.y], "den": [den.x, den.y], "day": m.cycle.day, "heard": false, "told": false, "kills": 0}
	Q.state["warn"] = fresh.call(); var said: Array = m.radio.eaves._lair_talk(den, RandomNumberGenerator.new()); ok(said.size() == 6 and said[0][0].contains("보육원"), "overheard: " + str(said[0][0]))
	ok(Q.fort_acts(fort_ask(m, key)).is_empty(), "nothing to tell yet"); m.radio.eaves._learn({"key": den}, said[3][1]); ok(Q.state["warn"]["heard"] and feels(m, "doubt") > 5.0 and m.radio.eaves.dens.has(den) == false, "now I know")
	ok(pick(fort_ask(m, key), "오늘 밤 약탈자") and Q.state["warn"]["told"], "told them"); var l: Dictionary = m.people.of(den); l["left"] = 6; Q.on_night(6, 0); ok(int(l["left"]) == 1 and Q.state["warn"].has("night"), "the den is empty"); await wait(0.2)
	var men: Array = get_nodes_in_group("raiders").filter(func(r): return r.has_meta("warn")); ok(men.size() >= 3, "they come (%d)" % men.size()); for r in men: r.queue_free()
	await wait(0.2); var k0: int = kids(m, key); later(m, 7); ok(not Q.state.has("warn") and kids(m, key) == k0 and feels(m, "proud") > 30.0, "everybody is there in the morning"); ok(int(l["left"]) <= 1, "and the den stays thin (%d)" % int(l["left"]))
	var lost := 0
	for i in 12:
		p.vit.reset(); m.forts.of(key)["kids"] = 8; m.forts.of(key)["gone"] = 0; l["left"] = 1; l["held"] = []; l["cleared"] = 0; var c: Dictionary = fresh.call(); c["heard"] = true; c["night"] = 7; c["away"] = 5; c["men"] = 0; Q._then_warn(c)
		if int(m.forts.of(key)["kids"]) == 6 and feels(m, "guilt") > 30.0 and l["held"].size() == 1: lost += 1
		if int(l["left"]) != 6: ok(false, "they went home (%d)" % int(l["left"]))
	ok(lost >= 6, "I slept through it (%d of 12)" % lost)

func surrender(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var w = m.world
	var man := func() -> Raider:
		for r in get_nodes_in_group("raiders"): r.free()
		var r := Raider.new(); r.world = w; r.player = p; r.position = w._free_spot(p.position + Vector2(90, 0)); r.set_meta("lair", true); r.camp = r.position; m.raiders.add_child(r); r.set_process(false); r.health = 50.0; return r
	var r: Raider = man.call(); r.hurt(20.0, p.position); ok(not Q.state.has("surrender"), "off in tests"); Q.auto = true; var up := 0
	for i in 20:
		Q.done.clear(); Q.state.clear(); r = man.call(); r.hurt(20.0, p.position)
		if Q.state.has("surrender"): up += 1; for s in m.people.folk(): s.free()
	ok(up > 3 and up < 17, "some give up (%d of 20)" % up); Q.auto = false; Q.done.clear(); Q.state.clear(); Q.cast.clear(); p.vit.reset()
	var go := func() -> Choices.CaseAsk:
		Q.state.clear(); r = man.call(); Q.give_up(r); Q.talk(Q.actor("surrender")); return m.ask
	var a = go.call(); print(a.text()); await wait(0.5); ok(Q.actor("surrender") != null and Q.actor("surrender").sitting, "on the knees"); p.bandages = 2; ok(Q.case_acts(a).size() == 4, "four ways")
	ok(pick(a, "붕대") and p.bandages == 1 and Q.later.size() == 1 and feels(m, "proud") > 10.0, "patched up"); a = go.call(); ok(pick(a, "보내 주기") and feels(m, "doubt") > 20.0, "let go"); a = go.call(); ok(pick(a, "가진 걸") and w.loot.values().any(func(x): return x["items"].get("scrap", 0) == 2 and x["items"].has("ammo:9mm")), "left his things")
	a = go.call(); var one: Survivor = Q.actor("surrender"); ok(pick(a, "살려 보내지") and feels(m, "guilt") >= 40.0 and one.is_queued_for_deletion(), "no")
	Q.later.clear(); p.vit.reset(); Q._then_surrender({"good": 1.0, "who": "강태수"}); ok(feels(m, "proud") > 15.0 and Q.truce > m.cycle.day, "a debt paid"); Q._then_surrender({"good": 0.0, "who": "강태수"}); ok(feels(m, "doubt") > 20.0 and Q.wrath == m.cycle.day, "or friends brought along")

func dose(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; ok(not Q.begin("dose"), "nobody with me"); var key := await at_fort(m, "clinic", 6); m.forts.like(key, 90.0); stand(m, key, 6); var f: Friend = m.company.meet(p.position, false); f.bond = 50.0; await wait(0.3)
	p.stuff.erase("antibiotic"); ok(Q.begin("dose") and p.get_item("antibiotic") == 1 and Choices.key_of(Q.state["dose"]) == key and f.health <= 46.0, "one bottle"); var a := fort_ask(m, key); print(a.text()); ok(a.acts().any(func(e): return e[0].begins_with("의사에게")), "the doctor"); var t := Company.TalkAsk.new(m.company, f); m.open_ask(t)
	ok(pick(t, "항생제") and p.get_item("antibiotic") == 0, "my friend first"); p.add_item("antibiotic", 1); ok(pick(fort_ask(m, key), "의사에게"), "found another"); later(m, 8); ok(f.health > 90.0 and feels(m, "proud") > 30.0 and not Q.state.has("dose"), "both of them")
	Q.done.clear(); Q.later.clear(); p.vit.reset(); Q.begin("dose"); pick(fort_ask(m, key), "의사에게"); f.cargo = {"can": 1}; var n := 0
	Q._r.seed = 3; later(m, 10); await wait(0.2); ok(feels(m, "proud") > 10.0 and (m.company.mates().is_empty() and feels(m, "guilt") > 30.0 or is_instance_valid(f) and f.bond < 60.0), "the doctor lives; my friend pays for it")

func siren(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var w = m.world; var key := Vector2i(-1, -1)
	for k in m.people.calls(w.sector_key(w.cell_of(p.position))): key = k; break
	ok(key.x >= 0, "someone is stuck"); Q.auto = true; m.cycle.day = 4; p.position = w.center_of(key * 64 + Vector2i(32, 32)); w.focus(p.position)
	for i in 40: if not Q.state.has("siren"): await wait(0.2)
	Q.auto = false; ok(Q.state.has("siren"), "an alarm post"); if not Q.state.has("siren"): return
	var c: Dictionary = Q.state["siren"]; var post: Vector2i = Choices.key_of(c, "post"); ok(w.thing_at(post).get("id", "") == "alarm" and w.loot.has(Vector3i(int(c["pile"][0]), int(c["pile"][1]), 0)), "and supplies"); p.position = w._free_spot(w.center_of(post) + Vector2(55, 0)); p.health = 100.0; await wait(0.5); p.health = 100.0
	ok(Q.near_alarm() and m.player.talk_hint.contains("경보기"), "hint " + m.player.talk_hint); ok(Q.touch() and m.ask is Choices.AlarmAsk, "look at it"); print(m.ask.text())
	m.ask.pressed(2, false); ok(c["step"] == "ring" and not c["far"], "ring here"); await wait(0.5); c["left"] = 0.0; await wait(0.5); ok(not Q.state.has("siren") and m.people.trapped_in(key), "they are still there")
	c["step"] = "set"; Q.state["siren"] = c; Q.ring(w.center_of(Choices.key_of(c, "out")), true); await wait(0.4); p.health = 100.0; var near: int = m.zombies.get_children().filter(func(z): return z.state != Zombie.State.WANDER).size(); ok(near > 0, "the dead turn their heads (%d)" % near); clear_out(m); p.health = 100.0; c["left"] = 0.0; await wait(0.5); key = Choices.key_of(c)
	ok(not m.people.trapped_in(key) and feels(m, "guilt") > 35.0 and m.people.folk().filter(func(s): return s.duty == "trapped" and not s.is_queued_for_deletion() and s.mind.get("key") == key).is_empty(), "the knocking stops")

func seats(m) -> void:
	setup(m); var Q = m.choices; var p = m.player; var w = m.world; var key := await at_fort(m, "apt", 6); m.forts.like(key, 90.0); stand(m, key, 6); await wait(0.3)
	Q.state["seats"] = {"key": [key.x, key.y], "day": 6, "step": "ask", "took": []}; m.forts.of(key)["power"] = 9.0; var a := fort_ask(m, key); ok(a.text().contains("다섯"), "the last night"); ok(pick(a, "여기서") and m.ask is Choices.SeatsAsk, "five faces"); var t = m.ask
	for i in 4: t.pressed(i + 1, false)
	ok(t.pick.size() == 3, "three seats"); t.pressed(3, false); t.pressed(3, false); print(t.text()); var v: Vehicle = Q.car_near(); print("car ", v)
	ok(pick(t, "떠나기") and Q.state["seats"]["step"] == "ride" and feels(m, "guilt") >= 16.0, "gone"); await wait(0.4); var with_me := func() -> Array: return m.people.folk().filter(func(s): return s.duty == "roam")
	var mine: Array = with_me.call(); ok(mine.size() == 3 and mine.filter(func(s): return s.kid > 0).size() == 1, "three behind me (%d)" % mine.size())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Q.to_save())); m.people.from_save(m.people.to_save()); await wait(0.2); Q.from_save(d); await wait(0.3); ok(with_me.call().size() == 3 and Q.state["seats"]["step"] == "ride", "still there after loading (%d)" % with_me.call().size())
	p.position = w._free_spot(p.position + Vector2(200, 0)); var to: Vector2i = m.forts.pen_pal(key); var t0: float = m.forts.of(to)["trust"]; p.position = w.center_of(m.forts.plan_of(to)["box"]); for s in with_me.call(): s.position = p.position
	await wait(1.4); clear_out(m); ok(not Q.state.has("seats") and with_me.call().is_empty() and m.forts.of(to)["trust"] > t0 + 20.0 and feels(m, "proud") > 25.0, "behind another wall"); later(m, 7); ok(not m.forts.alive(key) and feels(m, "guilt") > 25.0, "the old one is gone")
	later(m, 8); ok(int(m.forts.of(to).get("care_pack", 0)) == 1 and pick(fort_ask(m, to), "약봉지") and p.get_item("antibiotic") == 1, "the doctor sends a parcel")

## 설정에서 켜고 끄기, 저장, 하루에 하나씩
func options(m) -> void:
	setup(m); var Q = m.choices; var q = m.pause; ok(Choices.LIST.size() == 10 and Choices.LIST.all(func(e): return Choices.allowed(e[0])), "ten, all on")
	q.open(); q.press(KEY_9); print(q.text()); ok(q.text().contains("보육원의 겨울: 켬"), "the page"); q.press(KEY_1); ok(not Choices.allowed("winter") and Choices.allowed("bitten") and Difficulty.choices_text() == "9가지", "one off")
	q.press(KEY_0); ok(not Choices.allowed("seats"), "the tenth"); Difficulty.choices.clear(); Difficulty.load_settings(); ok(not Choices.allowed("winter") and not Choices.allowed("seats"), "kept"); q.press(KEY_MINUS); ok(Choices.LIST.all(func(e): return not Choices.allowed(e[0])) and Difficulty.choices_text() == "끔", "all off")
	q.press(KEY_4); ok(Choices.allowed("knock") and not Choices.allowed("deal"), "only that one"); q.press(KEY_ESCAPE); ok(q.is_open and q.text().contains("잠깐 멈춤"), "back"); q.press(KEY_ESCAPE); ok(not q.is_open, "closed")
	Q.auto = true; for i in 60: ok(true, "") if false else Q.on_day(6 + i)
	ok(Q.state.is_empty() and Q.done.is_empty(), "nothing happens when off")
	# 벌어지던 일도 끄면 끝나요
	Q.auto = false; Difficulty.hard = true; Difficulty.choices.clear(); var r := Raider.new(); r.world = m.world; r.player = m.player; r.position = m.world._free_spot(m.player.position + Vector2(90, 0)); m.raiders.add_child(r); Q.give_up(r); var s: Survivor = Q.actor("surrender"); await wait(0.4); ok(not s.mind["leave"], "waits"); Difficulty.flip_choice("surrender"); await wait(0.5); ok(not Q.state.has("surrender") and s.mind["leave"] and feels(m, "guilt") == 0.0, "walks away")
	Difficulty.choices.clear(); Q.auto = true; Q.done.clear(); m.cycle.day = 5; var key: Vector2i = m.world.plan.sites.find_key("fort_orphan"); for k in m.forts.all_keys(): m.forts.of(k)["met"] = true
	m.player.add_item("radio", 1); var began := {}
	for i in 120:
		m.cycle.day = 5 + i * 9; Q.state.clear(); Q.later.clear(); Q.on_day(m.cycle.day); for id in Q.state: began[id] = int(began.get(id, 0)) + 1
		if Q.state.size() > 1: ok(false, "one at a time")
	print(began); ok(began.size() >= 3, "they turn up on their own " + str(began.keys()))
	Q.state = {"winter": {"key": [key.x, key.y], "day": 3}}; Q.later = [[9, "winter_no", {"key": [key.x, key.y]}]]; Q.truce = 4; var d: Dictionary = JSON.parse_string(JSON.stringify(Q.to_save())); Q.state = {}; Q.later = []; Q.from_save(d); ok(Choices.key_of(Q.state["winter"]) == key and Q.truce == 4 and Q.later.size() == 1, "saved")
	m.queue_free(); await wait(0.2)
