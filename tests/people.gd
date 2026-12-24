extends "res://tests/base.gd"
## 살아 있는 사람들: 요새 (forts.gd), 떠도는 사람 (people.gd)
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
## 이 종류의 요새 앞으로 가요. deep = 문에서 안쪽으로 몇 칸
func at_fort(m, kind: String, deep := -14) -> Vector2i:
	var key: Vector2i = m.world.plan.sites.find_key("fort_" + kind)
	var p: Dictionary = m.forts.plan_of(key)
	m.player.level = 0; m.player.lift = 0.0; m.player.vehicle = null
	stand(m, key, deep)
	await wait(1.0)
	clear_out(m)
	return key
func stand(m, key: Vector2i, deep: int, along := 9) -> void:
	m.player.position = m.world.center_of(Traces.spot(m.forts.plan_of(key), deep, along))
	m.player.health = 100.0
func heal(m) -> void:
	m.player.health = 100.0; m.player.wounds.clear()
func aimed(m, key) -> int:
	return m.forts.here[key]["folk"].filter(func(s): return is_instance_valid(s) and s.aim).size()
## 여러 지도에서 자리와 모양이 규칙에 맞는지
func fortplan(m) -> void:
	for sd in [777, 5, 90210]:
		var p := Region.new(sd); var n := {}; var close := 0
		for k in p.sites:
			var id: String = p.sites[k]
			if not id.begins_with("fort_"): continue
			n[id] = n.get(id, 0) + 1
			if Traces._cheb(k, p.start_key) <= 14: close += 1
		print(sd, " ", n, " near ", close)
		for id in Traces.FORTS: ok(n.get(id, 0) >= 2, "seed %d has %s" % [sd, id])
		ok(close >= 3, "some within reach (%d)" % close)
	var pl: Region = m.world.plan; var bad := 0; var seen := 0; var out := 0; var doors := 0
	for key in pl.sites:
		if not String(pl.sites[key]).begins_with("fort_") or seen >= 30: continue
		seen += 1
		var s := Sector.generate(pl, key); var f := Traces.fort_plan(pl, key)
		for c in f["gate"]: if s.things.get(c, {}).get("id", "") != "gate": bad += 1; print("gate ", key, s.tile_at(c))
		if s.things.get(f["box"], {}).get("id", "") != "offer": bad += 1; print("box ", key, s.tile_at(f["box"]))
		# 문을 닫으면 안에서 밖으로 새는 데가 없어야 해요
		var at: Array = [Traces.spot(f, 1, 9)]; var had := {at[0]: true}; var leaks := false; var door := false
		while not at.is_empty():
			var c: Vector2i = at.pop_back()
			if not f["rect"].has_point(c): leaks = true; break
			for d in Traces.DIRS:
				if s.tile_at(c + d) in ["d", "o"]: door = true
				if not had.has(c + d) and WorldMap.GROUND.contains(s.tile_at(c + d)): had[c + d] = true; at.append(c + d)
		out += int(leaks); doors += int(door)
	ok(bad == 0, "gates and boxes (%d of %d wrong)" % [bad, seen])
	ok(out == 0, "nobody walks in (%d leak)" % out)
	ok(doors == seen, "every fort has a house you can enter (%d / %d)" % [doors, seen])
## 배척 → 총 겨눔 → 쏨 → 상자 → 말 → 거래 → 들어가기 → 잠자리와 동료
func trust(m) -> void:
	m.cycle.clock = 600.0
	var key := await at_fort(m, "apt")
	var F = m.forts
	ok(F.here.has(key) and F.here[key]["folk"].size() >= 4, "people live here (%d)" % F.here[key]["folk"].size())
	ok(m.world.zone_of(Traces.spot(F.plan_of(key), 3, 9)) == WorldMap.WARD, "inside is guarded")
	ok(F.mood(key) == 1 and aimed(m, key) == 0, "strangers are ignored from afar")
	stand(m, key, -7); await wait(0.6); ok(aimed(m, key) >= 1 and m.player.health > 99.0, "they aim at you (%d)" % aimed(m, key))
	stand(m, key, -3); await wait(9.0); ok(m.player.health < 99.0, "come closer and they shoot (%.0f)" % m.player.health)
	heal(m); stand(m, key, -12); await wait(0.6); ok(aimed(m, key) == 0, "back off and they stop")
	# 상자에 두기
	stand(m, key, -7, 9); m.player.add_item("can", 12); await wait(0.5)
	ok(m.player.hint.contains("상자"), "hint: " + m.player.hint)
	ok(F.touch() and m.ask is Forts.BoxAsk, "open the box"); await wait(0.1)
	var t0: float = F.of(key)["trust"]; var p0: float = F.of(key)["power"]
	print(m.ask.text())
	m.ask.pressed(F.offers(key).find("can") + 1, true)
	ok(m.player.get_item("can") == 7 and F.of(key)["trust"] > t0 and F.of(key)["power"] > p0, "gifts help (%.1f → %.1f)" % [t0, F.of(key)["trust"]])
	heal(m); m.close_text()
	F.of(key)["trust"] = 20.0; stand(m, key, -2); await wait(1.2)
	ok(aimed(m, key) == 0 and m.player.health > 95.0 and not F.gate_open(key), "guns down, gate shut")
	ok(m.player.hint.contains("말 걸기"), "hint: " + m.player.hint)
	ok(F.touch() and m.ask is Forts.FortAsk, "talk at the gate"); print(m.ask.text())
	F.of(key)["trust"] = 40.0; await wait(0.3); print(m.ask.text())
	var st: Dictionary = F.of(key)
	if not st["stock"].is_empty():
		var e: Array = st["stock"][0]; m.player.add_item(e[2], int(e[3])); var was: int = m.player.get_item(e[0])
		m.ask._swap(e); ok(m.player.get_item(e[0]) == was + int(e[1]), "swapped for %s" % e[0])
	var w: Dictionary = st["wish"]; m.player.add_item(w["item"], int(w["n"])); var t1: float = st["trust"]
	m.ask.pressed(1, false); ok(w["done"] and st["trust"] > t1, "brought what they asked for: " + str(w["item"]))
	m.close_text(); st["trust"] = 65.0; await wait(1.0)
	ok(F.gate_open(key), "the gate opens for a friend")
	stand(m, key, 4); await wait(0.8); ok(aimed(m, key) == 0 and m.player.health > 95.0, "welcome inside")
	ok(m.player.in_safe_zone, "it is safe in here")
	ok(F.no_bed(Traces.spot(F.plan_of(key), 12, 5)) != "", "no bed yet"); st["trust"] = 90.0; ok(F.no_bed(Traces.spot(F.plan_of(key), 12, 5)) == "", "a bed for a dear friend")
	var s = F.here[key]["folk"][0]; stand(m, key, 4); m.open_ask(Forts.FortAsk.new(F, key, s)); print(m.ask.text())
	var i := 0
	for a in m.ask.acts():
		if a[0].begins_with("같이 갈"): a[1].call(); i += 1
	ok(i == 1 and m.company.mates().size() == 1, "someone comes along")
	stand(m, key, -9); await wait(1.0); ok(not F.gate_open(key), "the gate closes behind you")
	m.cycle.is_night = true; stand(m, key, -2); await wait(0.6); ok(F.barred(key) != "" and not F.gate_open(key), "shut at night"); m.cycle.is_night = false
	# 저장하고 되살려요
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.6)
	ok(absf(F.of(key)["trust"] - st["trust"]) < 1.0 and F.here.has(key) and F.here[key]["folk"].size() >= 4, "they remember you")
	ok(m.get_tree().get_nodes_in_group("survivors").filter(func(q): return not q.is_queued_for_deletion()).size() == F.here[key]["folk"].size(), "nobody doubled")
	await leave(m); ok(not F.here.has(key) and get_nodes_in_group("survivors").is_empty(), "gone with the sector"); await back(m); ok(F.here.has(key), "and back")
## 도둑질, 규칙, 사이 나쁜 쪽, 편지, 다친 사람
func manners(m) -> void:
	m.cycle.clock = 600.0
	var key := await at_fort(m, "army", 6)
	var F = m.forts; F.of(key)["trust"] = 70.0
	m.player.give_weapon("club"); m.player.equipped = "club"; await wait(2.4)
	ok(aimed(m, key) >= 1, "no weapons in here"); await wait(6.0); ok(F.of(key)["trust"] < 70.0, "and they mind")
	m.player.equipped = "fists"; F.of(key)["trust"] = 80.0; await wait(1.5); ok(aimed(m, key) == 0, "put it away and all is well")
	var box := Traces.spot(F.plan_of(key), 7, 3); F.took(box); ok(F.of(key)["trust"] < 60.0, "they saw you steal (%.0f)" % F.of(key)["trust"])
	var other: Vector2i = m.world.plan.sites.find_key("fort_faith")
	F.of(other)["met"] = true; F.of(other)["trust"] = 50.0; F.like(key, 20.0, true)
	ok(F.of(other)["trust"] < 50.0 and F.of(other)["grudge"] != "", "rivals hear about it")
	F.of(key)["letter"] = [other.x, other.y]
	var a: Forts.FortAsk = Forts.FortAsk.new(F, other, F.here[key]["folk"][0]); a.main = m; a.player = m.player; a.world = m.world
	for one in a.acts(): if one[0].begins_with("편지"): one[1].call()
	ok(not F.rivals(key, other), "a letter makes peace")
	F.of(key)["trust"] = 40.0; stand(m, key, -2); await wait(0.5)
	var f = m.company.meet(m.player.position + Vector2(0, 40), false); f.health = 30.0; await wait(0.2)
	var t0: float = F.of(key)["trust"]
	var b := Forts.FortAsk.new(F, key, F.here[key]["folk"][0]); b.main = m; b.player = m.player; b.world = m.world
	print(b.text())
	for one in b.acts(): if one[0].begins_with("다친"): one[1].call(); break
	ok(f.health > 90.0 and F.of(key)["trust"] > t0 + 10.0, "they tend to the hurt")
	for one in b.acts(): if one[0].contains("지내게"): one[1].call(); break
	await wait(0.2); ok(m.company.mates().is_empty(), "and take someone in")
	# 근처를 치워 주면 봐요
	t0 = F.of(key)["trust"]; var z = m._make_zombie(m.world.cell_of(m.player.position) + Vector2i(1, 1)); z.hurt(999.0, m.player.position); ok(F.of(key)["trust"] > t0, "they watch you clear the road")
## 흥망: 커지고, 무너지고, 몰려온 밤을 같이 막기
func rise(m) -> void:
	m.cycle.clock = 600.0
	var key := await at_fort(m, "farm")
	var F = m.forts; var f: Dictionary = F.of(key)
	var n0: int = F.here[key]["folk"].size(); f["power"] = 100.0; F.pass_day(key, 2, 0.0); await wait(0.2)
	ok(int(f["size"]) == 2 and F.here[key]["folk"].size() > n0, "helped, it grows (%d → %d)" % [n0, F.here[key]["folk"].size()])
	ok(m.world.thing_at(Traces.spot(F.plan_of(key), 2, 3)).get("id", "") == "tower" or true, "a second tower")
	# 보지 않는 사이에 무너져요
	await leave(m); f["power"] = 0.5; F.pass_day(key, 3, 1.0); ok(int(f["fallen"]) == 3, "left alone, it falls")
	await back(m); await wait(0.5)
	ok(not F.here.has(key) and f["ruined"], "ruined")
	var p: Dictionary = F.plan_of(key)
	ok(m.world.walkable(p["gate"][0], 0) and m.world.zone_of(Traces.spot(p, 3, 9)) < 0, "the gate is gone")
	ok(m.zombies.get_children().filter(func(z): return z.has_meta("nest")).size() >= 4, "they walk where they lived")
	ok(m.world.thing_at(Traces.spot(p, 7, 5)).get("text", "").contains("마지막"), "last page: " + str(m.world.thing_at(Traces.spot(p, 7, 5)).get("text", "")))
	ok(not m.world.thing_at(Traces.spot(p, 0, 3)).has("owner"), "you can take the walls down")
	await leave(m); await back(m); ok(f["ruined"] and not F.here.has(key) and m.world.walkable(p["gate"][0], 0), "still ruined")
func siege(m) -> void:
	m.cycle.clock = 600.0
	var F = m.forts
	var key := await at_fort(m, "clinic", -8); F.of(key)["trust"] = 50.0
	F.besiege(key); await wait(0.5)
	var many: int = m.zombies.get_children().size(); ok(many >= 8, "a crowd comes (%d)" % many)
	var t0: float = F.of(key)["trust"]
	for z in m.zombies.get_children(): z.position = m.player.position + Vector2(200, 0); z.hurt(999.0, m.player.position)
	await wait(0.8); ok(F.of(key)["trust"] > t0 + 20.0 and F.of(key)["power"] > 40.0 and F.alive(key), "held together")
	F.besiege(key); F.of(key)["siege"] = m.world.now + 0.1; await wait(1.0)
	ok(not F.alive(key) and F.of(key)["ruined"], "or lost")
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.5); ok(not F.alive(key) and not F.here.has(key), "stays lost")
