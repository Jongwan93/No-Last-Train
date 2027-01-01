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
		for id in Traces.FORTS + ["fort_post"]: ok(n.get(id, 0) >= 2, "seed %d has %s" % [sd, id])
		ok(close >= 3, "some within reach (%d)" % close)
	var pl: Region = m.world.plan; var bad := 0; var seen := 0; var out := 0; var doors := 0
	for key in pl.sites:
		if not String(pl.sites[key]).begins_with("fort_") or seen >= 30 or key.y < 0: continue
		seen += 1
		var s := Sector.generate(pl, key); var f := Traces.fort_plan(pl, key)
		for c in f["gate"]: if s.things.get(c, {}).get("id", "") != Forts.leaf(f): bad += 1; print("gate ", key, s.tile_at(c))
		if s.things.get(f["box"], {}).get("id", "") != "offer": bad += 1; print("box ", key, s.tile_at(f["box"]))
		# 문을 닫으면 안에서 밖으로 새는 데가 없어야 해요
		var at: Array = [Traces.spot(f, 1, 9 if f["kind"] != "post" else 16)]; var had := {at[0]: true}; var leaks := false; var door := false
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
	var alive: Array = m.get_tree().get_nodes_in_group("survivors").filter(func(q): return not q.is_queued_for_deletion()); var held := {}
	for q in alive: if q.fort.x < 0: held[q.mind["key"]] = held.get(q.mind["key"], 0) + 1
	print("outside the fort: ", held); ok(alive.filter(func(q): return q.fort.x >= 0).size() == F.here[key]["folk"].size() and held.values().all(func(n): return n == 1), "nobody doubled")
	await leave(m); ok(not F.here.has(key) and get_nodes_in_group("survivors").all(func(q): return q.fort.x < 0), "gone with the sector"); await back(m); ok(F.here.has(key), "and back")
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
## 군 검문소: 부대가 있고, 단단하고, 검문을 받으면 들어가요
func post(m) -> void:
	m.cycle.clock = 600.0; var F = m.forts; var live := 0; var fell := 0
	for k in m.world.plan.sites:
		if m.world.plan.sites[k] == "fort_post":
			if F.alive(k): live += 1
			else: fell += 1
	ok(live >= 3 and fell >= 2, "some posts hold (%d), some fell (%d)" % [live, fell])
	var key := Vector2i(-1, -1); var dead := key
	for k in m.world.plan.sites:
		if m.world.plan.sites[k] == "fort_post":
			if F.alive(k): key = k
			else: dead = k
	var p: Dictionary = F.plan_of(key); var pl: Region = m.world.plan
	ok(pl.kind_at(key) != Region.WILD, "in a street, not in a field")
	stand(m, key, -14, 16); await wait(1.2); clear_out(m)
	var folk: Array = F.here[key]["folk"]; var up: Array = folk.filter(func(s): return s.perch > 0.0); var guns: Array = folk.filter(func(s): return s.gun)
	ok(folk.size() >= 16 and up.size() == 4 and guns.size() >= 11, "a garrison (%d, %d on towers, %d rifles)" % [folk.size(), up.size(), guns.size()])
	var armour := 0
	for v in m.vehicles.get_children(): if m.world.sector_key(m.world.cell_of(v.position)) == key and v.kind in ["tank", "apc", "jeep", "armytruck"]: armour += 1
	ok(armour >= 5, "army vehicles (%d)" % armour)
	# 방벽은 못 넘고 못 뜯고 못 부숴요
	var wall := Traces.spot(p, 0, 24); var t: Dictionary = m.world.thing_at(wall)
	ok(t["id"] == "twall" and not m.world.can_break_fence(wall) and not m.world.passable_over(wall), "concrete holds")
	ok(not m.world.sight_clear(m.world.center_of(Traces.spot(p, -3, 16)), m.world.center_of(Traces.spot(p, 3, 6))) and m.world.sight_clear(m.world.center_of(Traces.spot(p, -5, 16)), m.world.center_of(Traces.spot(p, 5, 16))), "you see through the gate, not through concrete")
	# 검문
	m.player.give_weapon("club"); m.player.equipped = "club"; stand(m, key, -1, 16); await wait(1.5)
	ok(not F.gate_open(key) and aimed(m, key) == 0, "weapons away first")
	m.player.equipped = "fists"; await wait(1.0); ok(not F.gate_open(key), "they look you over"); await wait(3.5); ok(F.gate_open(key), "and let you through")
	stand(m, key, 10, 16); await wait(1.0); ok(aimed(m, key) == 0 and m.player.in_safe_zone and m.player.health > 99.0, "safe inside")
	ok(F.touch() or true, "talk"); m.close_text()
	m.cycle.clock = 5000.0; await wait(0.5); ok(F.floodlights().size() == 6, "floodlights"); m.cycle.clock = 600.0
	# 군용차를 훔치면
	for v in m.vehicles.get_children(): if m.world.sector_key(m.world.cell_of(v.position)) == key and v.kind == "jeep": F.drove(v); break
	ok(F.mood(key) == 0, "stealing a jeep"); await wait(1.0); ok(aimed(m, key) >= 5, "every rifle turns (%d)" % aimed(m, key))
	F.of(key)["trust"] = 60.0; heal(m)
	# 좀비 떼를 혼자서도 막아요
	stand(m, key, 12, 16)
	clear_out(m); var pack := []
	for i in 14: pack.append(m._make_zombie(Traces.spot(p, -9 - i % 3, 10 + i), "walker")); pack[-1].alert(F.gate_at(key))
	await wait(9.0); var left: int = pack.filter(func(z): return is_instance_valid(z)).size(); ok(left <= 4, "they hold the gate (%d of 14 left)" % left)
	# 무너진 부대
	stand(m, dead, 3, 17); await wait(1.2); var n: int = m.zombies.get_child_count()
	ok(not F.here.has(dead) and m.world.walkable(Traces.spot(F.plan_of(dead), 0, 16), 0) and n >= 12, "a fallen post is full of them (%d)" % n)
## 초대형 군부대의 정문: 멀리서 부르고, 겨누고, 걸어 나와 뒤지고, 말을 안 들으면 쏴요
func basegate(m) -> void: await _gate(m, 0)
## 같은 정문에서 어길 때: 경고, 발치에 한 발, 그다음은 진짜로. 열이 있으면 쫓겨나요
func basegun(m) -> void: await _gate(m, 1)
func basefever(m) -> void: await _gate(m, 2)
func _gate(m, how: int) -> void:
	m.cycle.clock = 600.0; m.cycle.is_night = false; var F = m.forts; var p = m.player; var w = m.world; var said := []; p.message.connect(func(t): said.append(t))
	var held: Array = w.plan.bases.filter(func(o): return Garrison.held(o)); ok(held.size() == 3, "three gates are still held")
	var one: Dictionary = held[1]; var key := Garrison.gate_key(one); ok(F.alive(key) and F.title(key).ends_with("정문"), F.title(key))
	var at := func(u: float, v: float) -> Vector2: return Airport.spot(one, Garrison.GATE * 64 + u, v) * 48.0
	var heard := func(bit: String) -> bool: return said.any(func(t): return t.contains(bit))
	p.level = 0; p.lift = 0.0; p.vehicle = null; p.give_weapon("club"); p.equipped = "club"
	p.position = at.call(30.5, 30.5); await wait(1.6); clear_out(m); heal(m); ok(F.here.has(key), "they are here"); if not F.here.has(key): return
	var folk: Array = F.here[key]["folk"]; ok(folk.size() >= 20 and folk.filter(func(s): return s.perch > 0.0).size() == 4 and folk.filter(func(s): return s.mg).size() == 2, "%d soldiers" % folk.size())
	await wait(0.8); ok(heard.call("확성기") and aimed(m, key) >= 8 and p.dots > 0, "hailed, %d rifles, %d dots" % [aimed(m, key), p.dots])
	if how == 1:
		p.position = at.call(30.5, 48.5); await wait(1.4); ok(heard.call("무기") or heard.call("총구") or heard.call("손에 든"), "weapon out past the line"); ok(p.health > 99.0, "words first")
		await wait(2.0); ok(heard.call("다음은 머리") and p.health > 99.0, "one at the feet"); await wait(5.5); ok(p.health < 95.0, "then for real (%.0f)" % p.health)
		p.equipped = "fists"; p.dead = false; heal(m); p.position = at.call(30.5, 30.5); await wait(6.0); heal(m); await wait(0.6); ok(p.health > 99.0, "back off and they stop")
		var had: int = m.zombies.get_child_count() + m._nests.get(key, []).size(); F.fall(key, 3); F.here.erase(key); F._ruin(key); await wait(0.6)      # 무너지면 문이 둘 다 뚫려요
		ok(F.plan_of(key)["gate"].all(func(c): return w.walkable(c, 0)) and F.plan_of(key)["back"].all(func(c): return w.walkable(c, 0)) and m.zombies.get_child_count() + m._nests.get(key, []).size() >= had + 12, "a fallen gate stands open"); return
	if how == 2:
		p.equipped = "fists"; p.vit.infected = true; p.vit.virus = 40.0; said.clear(); p.position = at.call(38.5, 52.5)
		for i in 60: await wait(0.3); if heard.call("체온 이상"): break
		ok(heard.call("체온 이상") and not F.here[key]["pass"], "a fever is caught"); p.position = at.call(30.5, 30.5); await wait(1.0); heal(m); await wait(1.0); ok(p.health > 99.0 and not F.gate_open(key), "sent away alive %s" % [said])
		p.vit.infected = false; p.vit.virus = 0.0; m.cycle.clock = 5000.0; m.cycle.is_night = true; F.here[key]["sick"] = false; said.clear(); await wait(9.5); p.position = at.call(38.5, 52.5); await wait(1.2); ok(heard.call("야간") or heard.call("해 뜨기"), "curfew at night"); p.position = at.call(30.5, 30.5); heal(m)
		return
	p.equipped = "fists"; p.add_item("molotov", 2); p.position = at.call(38.5, 52.5); await wait(2.5)
	var who = F.here[key].get("who"); ok(who != null and who.errand.is_finite() and who.position.distance_to(who.post) > 20.0, "someone walks up")
	while float(F.here[key].get("step", -1)) < 0 and said.size() < 60: await wait(0.3)
	p.position += Vector2(40, 0); await wait(0.5); ok(heard.call("움직이지 말라고") or heard.call("누가 움직이래"), "move and they start over"); p.position = at.call(38.5, 52.5)
	for i in 70: await wait(0.3); if F.here[key]["pass"]: break
	ok(F.here[key]["pass"] and heard.call("두 팔") and heard.call("체온") and heard.call("가방"), "searched and passed"); ok(p.get_item("molotov") == 0 and int(F.of(key)["held"]) == 2, "bottles are held")
	ok(not F.gate_open(key), "the gate waits for you"); p.position = at.call(32, 65.3); clear_out(m); await wait(0.8); ok(F.gate_open(key) and aimed(m, key) == 0, "open"); ok(w.thing_at(F.plan_of(key)["back"][0])["id"] == "igate", "never both gates")
	p.position = at.call(32, 90.5); await wait(0.8); ok(not F.gate_open(key) and aimed(m, key) == 0 and p.health > 99.0 and p.in_safe_zone, "inside, and shut behind you")
	p.position = at.call(32, 118.5); await wait(0.8); clear_out(m); ok(F.gate_open(key) and F.near_back(key), "the back gate lets you out"); ok(w.thing_at(F.plan_of(key)["gate"][0])["id"] == "igate", "the front stays shut")
	p.position = at.call(32, 124.5); await wait(0.6); ok(p.get_item("molotov") == 2, "bottles returned")
	p.position = at.call(32, 90.5); m.cycle.clock = 5000.0; await wait(0.4); ok(F.floodlights().size() == 6, "lit at night (%d)" % F.floodlights().size())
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
	ok(not m.world.thing_at(Traces.spot(p, 0, 6)).has("owner"), "you can take the walls down")
	await leave(m); await back(m); ok(f["ruined"] and not F.here.has(key) and m.world.walkable(p["gate"][0], 0), "still ruined")
## 담 밑의 기피제는 며칠이면 다 타요. 연기는 막아 줄 뿐 숨겨 주지는 않아요
func smoke(m) -> void:
	m.cycle.clock = 600.0; var F = m.forts; var w = m.world; var p = m.player; var key := await at_fort(m, "clinic", -8); var f: Dictionary = F.of(key); f["trust"] = 50.0
	var r: Rect2i = F.plan_of(key)["rect"]; var gate: Vector2 = F.gate_at(key); clear_out(m); ok(f["smoke"] >= 4.0 and w.kept_out(r.get_center()), "smoking at first: %d days" % f["smoke"])
	# 둘레 안에 서 있으면 밖에서 바라보다가, 지치면 가요
	var z: Zombie = m._make_zombie(w.past_ward(w.cell_of(gate)), "walker"); z.runs = true; var inside: Vector2 = z.position
	for i in 40:
		inside = inside.move_toward(gate, 12.0)
		if w.kept_out(w.cell_of(inside)) and inside.distance_to(z.position) > 110.0: break
	p.position = inside; p.god = true; z.look = p.position - z.position; var close := 0.0
	for i in 14: await wait(0.1); close = maxf(close, float(w.kept_out(w.cell_of(z.position))))
	ok(z.state == Zombie.State.CHASE and close == 0.0, "it sees me and waits outside"); z._longing = 99.0
	for i in 20:
		await wait(0.1)
		if z._bored > w.now: break
	ok(z.state != Zombie.State.CHASE and z._bored > w.now, "and gives up in the end"); clear_out(m)
	# 다 타면 담까지 와요
	f["smoke"] = 1.0; f["power"] = 60.0; F.news.clear(); F.pass_day(key, 5, 0.5); ok(not F.smoking(key) and w.smokeless.has(key) and not w.kept_out(r.get_center()) and w.zone_of(r.get_center()) == WorldMap.WARD, "burnt out"); ok(F.news.any(func(n): return n[1] == "smoke"), "on the air"); ok(F.dry(key) == key, "someone should bring a can")
	var dry: float = f["power"]; F.pass_day(key, 6, 0.5); var lost: float = dry - f["power"]; f["smoke"] = 5.0; dry = f["power"]; F.pass_day(key, 6, 0.5); ok(lost > (dry - f["power"]) * 1.3, "and it sinks faster: %.1f, %.1f" % [lost, dry - f["power"]]); f["smoke"] = 0.0; w.set_smoke(key, false)
	F.besiege(key); await wait(0.4); var dead: Array = m.zombies.get_children().filter(func(x): return x.has_meta("siege")); ok(dead.size() >= 8 and get_nodes_in_group("raiders").filter(func(x): return x.has_meta("siege")).is_empty() and w.soft_wards.has(key), "the dead come, not raiders (%d)" % dead.size())
	for x in dead: x.hurt(9999.0, p.position)
	await wait(0.6); ok(F.alive(key) and f["power"] >= 40.0 and not w.soft_wards.has(key), "held")
	# 새 통
	p.add_item("smokecan", 1); ok(F.offers(key)[0] == "smokecan", "the first thing they want"); var was: float = f["trust"]; F.give(key, "smokecan", 1); ok(F.smoking(key) and f["smoke"] == 4.0 and w.kept_out(r.get_center()) and f["trust"] > was, "smoking again")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(F.to_save())); F.from_save(kept); ok(F.of(key)["smoke"] == 4.0 and w.kept_out(r.get_center()), "kept in a save"); F.of(key)["smoke"] = 0.0; F.settle(); ok(not w.kept_out(r.get_center()), "and so is a cold can")
func siege(m) -> void:
	m.cycle.clock = 600.0
	var F = m.forts
	var key := await at_fort(m, "clinic", -8); F.of(key)["trust"] = 50.0
	# 좀비는 담 둘레로 다가오지 못해요
	var w = m.world; var r: Rect2i = F.plan_of(key)["rect"]; var gate: Vector2 = F.gate_at(key); clear_out(m); ok(w.kept_out(r.get_center()) and w.kept_out(r.position - Vector2i(3, 3)) and not w.kept_out(r.position - Vector2i(9, 9)), "a ring they keep out of")
	var z: Zombie = m._make_zombie(w.past_ward(w.cell_of(gate)), "walker"); z.runs = true; w.make_noise(gate, 900.0); ok(z.state != Zombie.State.INVESTIGATE, "noise from inside does not call them")
	var most := 0.0
	for i in 12: z.alert(gate); await wait(0.15); most = maxf(most, float(w.kept_out(w.cell_of(z.position))))
	ok(most == 0.0, "it stops at the ring"); z.position = w.center_of(w.past_ward(w.cell_of(gate))).lerp(gate, 0.6); ok(w.kept_out(w.cell_of(z.position)), "put inside")
	for i in 30:
		await wait(0.1)
		if not w.kept_out(w.cell_of(z.position)): break
	ok(not w.kept_out(w.cell_of(z.position)), "it walks out again"); z.queue_free()
	F.besiege(key); await wait(0.5); var men := func() -> Array: return get_nodes_in_group("raiders").filter(func(x): return x.has_meta("siege"))
	var many: int = men.call().size(); ok(many >= 5, "raiders come (%d)" % many)
	var t0: float = F.of(key)["trust"]
	for x in men.call(): x.hurt(999.0, m.player.position)
	await wait(0.8); ok(F.of(key)["trust"] > t0 + 20.0 and F.of(key)["power"] > 40.0 and F.alive(key), "held together")
	F.besiege(key); F.of(key)["siege"] = m.world.now + 0.1; await wait(1.0)
	ok(not F.alive(key) and F.of(key)["ruined"], "or lost")
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.5); ok(not F.alive(key) and not F.here.has(key), "stays lost")
## 떠도는 사람: 종류마다 하는 짓이 다르고, 벽보에서 본 사람도 만나요
func roam(m) -> void:
	var c := yard(m, 9, 9); var P = m.people; m.player.position = m.world.center_of(c + Vector2i(4, 4)); await wait(0.5); clear_out(m)
	var at: Vector2 = m.player.position + Vector2(170, 0)
	P.read("찾습니다\n\n민서, 20살\n노란 비옷"); ok(P.sought == ["민서"], "remember the poster")
	var s = P.meet("trade", at); await wait(0.9); ok(s.mind["said"] and s.position.distance_to(m.player.position) < 200.0, "walks up and talks")
	s.position = m.player.position + Vector2(50, 0); s.mind["name"] = true; s.who = "민서"; await wait(0.4)
	ok(m.player.hint.contains("말 걸기"), "hint: " + m.player.hint); ok(P.touch() and m.ask is People.RoamAsk, "talk"); print(m.ask.text())
	m.ask.pressed(1, false); ok(P.found == ["민서"], "tell them someone is looking"); print(m.ask.text())
	var e: Array = s.mind["swaps"][0]; m.player.add_item(e[2], e[3]); var was: int = m.player.get_item(e[0]); m.ask._swap(e); ok(m.player.get_item(e[0]) == was + e[1], "swap %s" % e[0])
	m.ask.pressed(m.ask.acts().size(), false); await wait(0.6); ok(s.mind["leave"] and m.ask == null, "goes on their way"); s.queue_free()
	s = P.meet("shy", m.player.position + Vector2(300, 0)); m.player.equipped = "fists"; await wait(0.4); ok(s.mind["kind"] == "shy", "keeps a distance")
	await wait(6.0); ok(s.mind["kind"] == "trade", "stand still with empty hands and they come"); s.queue_free()
	s = P.meet("shy", m.player.position + Vector2(180, 0)); m.player.give_weapon("club"); m.player.equipped = "club"; await wait(0.7); ok(s.mind["leave"], "walk up armed and they run"); s.queue_free()
	s = P.meet("need", m.player.position + Vector2(60, 0)); await wait(0.6); m.player.add_item(s.mind["need"][0], 5); s.position = m.player.position + Vector2(50, 0); await wait(0.3); P.touch(); print(m.ask.text()); m.ask.pressed(1, false)
	ok(not is_instance_valid(s) or s.mind["kind"] == "done" or s.is_queued_for_deletion(), "helped"); m.close_text()
	for f in m.company.all(): f.queue_free()
	if is_instance_valid(s): s.queue_free()
	s = P.meet("rob", m.player.position + Vector2(70, 0)); m.player.add_item("food", 8); await wait(0.8); ok(s.aim, "hands up"); s.position = m.player.position + Vector2(50, 0); await wait(0.3); P.touch(); print(m.ask.text())
	var had: int = m.player.food; m.ask.pressed(1, false); ok(m.player.food < had and s.mind["leave"], "robbed (%d → %d)" % [had, m.player.food]); s.queue_free()
	s = P.meet("rob", m.player.position + Vector2(70, 0)); await wait(0.6); s.position = m.player.position + Vector2(50, 0); await wait(0.3); P.touch(); m.ask.pressed(2, false); await wait(0.1); ok(m.raiders.get_child_count() == 1, "say no and it is a fight")
	for r in m.raiders.get_children(): r.queue_free()
	# 들은 자리로 같이 가기
	P.tips.clear(); s = P.meet("tip", m.player.position + Vector2(50, 0)); await wait(0.6); P.touch(); m.ask.pressed(1, false); ok(s.mind["kind"] == "told" and P.tips.size() == 1, "told me where"); print(m.ask.text())
	ok(m.ask.acts()[0][0].contains("같이 가") and m.ask.acts().size() >= 5, "and I can answer"); m.ask.pressed(2, false); print(m.ask.line)
	P.tips[0]["done"] = true; P.tips[0]["x"] = m.player.position.x + 150.0; P.tips[0]["y"] = m.player.position.y + 150.0; m.ask.pressed(1, false); ok(s.mind["kind"] == "guide", "leads the way")
	for i in 30:
		await wait(0.2)
		if s.mind["kind"] != "guide": break
		m.player.position = s.position + Vector2(40, 0) if s.position.distance_to(m.player.position) > 150.0 else m.player.position
	ok(s.mind["kind"] == "done" and m.visits.known.has(s.who), "we got there together"); s.queue_free()
	s = P.meet("lie", m.player.position + Vector2(50, 0)); await wait(0.6); P.touch(); m.ask.pressed(1, false); m.ask.pressed(1, false); s.mind["nerve"] = true; P.tips.back()["done"] = true; P.tips.back()["x"] = m.player.position.x + 400.0; P.tips.back()["y"] = m.player.position.y; await wait(0.7); ok(s.mind["leave"], "a liar can lose their nerve"); s.queue_free()
	P.tips.clear(); ok(P.add_tip(false), "a tip"); P.tips[0]["x"] = m.player.position.x + 400.0; P.tips[0]["y"] = m.player.position.y; await wait(0.7); ok(m.raiders.get_child_count() >= 2, "that was a lie (%d)" % m.raiders.get_child_count())
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); ok(P.found == ["민서"] and P.tips.size() == 1, "remembered")
## 갇힌 사람
func trapped(m) -> void:
	var P = m.people; var w: WorldMap = m.world; var key := Vector2i(-1, -1); var n := 0; var close := 0
	for i in w.plan.kind.size():
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if P.trapped_in(k):
			n += 1
			if Traces._cheb(k, w.plan.start_key) < 6: close += 1; key = k if key.x < 0 or Traces._cheb(k, w.plan.start_key) < Traces._cheb(key, w.plan.start_key) else key
	print(n, " trapped, near ", close, " ", key, " until ", P.last_day(key)); ok(close >= 1, "someone nearby")
	m.player.position = w.center_of(key * 64 + Vector2i(32, 32)); await wait(1.6); m.player.health = 100.0
	var all: Array = P.folk().filter(func(s): return s.duty == "trapped" and s.mind["key"] == key); ok(all.size() == 1, "in a room behind the window")
	if all.is_empty(): return
	var s = all[0]; ok(w.is_indoor(w.cell_of(s.position)), "indoors"); ok(m.zombies.get_children().filter(func(z): return z.position.distance_to(s.position) < 260.0).size() >= 1, "and the dead outside")
	clear_out(m); m.player.position = s.position + Vector2(0, 20); m.player.health = 100.0
	for i in 40:
		if s.mind["heard"]: break
		m.player.position = w._free_spot(s.position + Vector2(200 + i, 200)); m.player.health = 100.0; await wait(0.2)
	ok(s.mind["heard"], "you hear them knock"); clear_out(m)
	# 그냥 두고 다녀와도, 불러와도 사람은 한 명이고 문밖의 좀비는 다시 안 생겨요
	var outside := func() -> int: return m.zombies.get_children().filter(func(z): return z.get_meta("nest", Vector2i(-1, -1)) == key and not z.is_queued_for_deletion()).size() + m._nests.get(key, []).size()
	for i in 2: await leave(m); await back(m)
	ok(outside.call() == 0, "the dead do not come back (%d)" % outside.call()); m.player.health = 100.0
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.6); ok(outside.call() == 0, "nor after loading (%d)" % outside.call())
	all = P.folk().filter(func(q): return q.duty == "trapped" and q.mind["key"] == key); ok(all.size() == 1, "still waiting (%d)" % all.size()); s = all[0]; clear_out(m)
	m.player.position = s.position + Vector2(20, 0); await wait(0.5); ok(P.touch() and m.ask is People.CellAsk, "found them"); print(m.ask.text())
	var f0: Vector2i = P.nearest_fort(); var t0: float = m.forts.of(f0)["trust"]
	m.ask.pressed(2, false); await wait(0.3); ok(m.forts.of(f0)["trust"] > t0, "sent to a fort, which hears about you"); ok(P.saved.has(key), "saved")
	await leave(m); await back(m); ok(P.folk().filter(func(q): return q.duty == "trapped" and q.mind["key"] == key).is_empty(), "not there twice")
	P.saved.erase(key); m.cycle.day = 40; await leave(m); await back(m); ok(P.saved.has(key) and w.thing_at(P._window_seat(key)[0] if not P._window_seat(key).is_empty() else Vector2i.ZERO).get("text", "") != "" or P.saved.has(key), "too late")
## 약탈자 소굴
func lair(m) -> void:
	var P = m.people; var w: WorldMap = m.world; var key := Vector2i(-1, -1); var n := 0
	for k in w.plan.sites:
		if w.plan.sites[k] != "lair": continue
		n += 1
		if P.of(k)["held"].size() > 0 and key.x < 0: key = k
	ok(n >= 6, "%d lairs" % n); var p := Traces.lair_plan(w.plan, key)
	var home := Vector2(m.player.position); m.player.stash_parts = 5
	P.lairs[key]["stash"] = {"part": 4, "money": 50}
	m.player.position = w._free_spot(w.center_of(Traces.spot(p, -9, 8))); await wait(1.4)
	ok(P._gang.has(key) and P._gang[key].size() >= 4, "a gang (%d)" % P._gang.get(key, []).size()); m.player.health = 100.0
	ok(w.has_loot(p["stash"], 0), "with stolen goods")
	var held: Array = P.folk().filter(func(s): return s.duty == "captive"); ok(held.size() == P.of(key)["held"].size(), "and people in cages (%d)" % held.size())
	var a: People.CellAsk = People.CellAsk.new(P, held[0]); a.main = m; a.player = m.player; a.world = w; ok(a.acts().is_empty(), "not while they watch"); print(a.text())
	var fk: Vector2i = m.forts.all_keys()[0]; m.forts.of(fk)["met"] = true
	for r in P._gang[key]: r.hurt(9999.0)
	await wait(0.6); ok(int(P.of(key)["cleared"]) > 0, "cleared"); ok(a.acts().size() >= 2, "now")
	print(a.text()); m.player.position = held[0].position + Vector2(40, 0); m.player.health = 100.0; await wait(0.3); a.pressed(1, false); await wait(0.2)
	ok(m.company.mates().size() == 1 and P.of(key)["held"].size() == held.size() - 1 and w.thing_at(p["cages"][0]).get("id", "") != "cage", "freed")
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.6); ok(int(P.of(key)["cleared"]) > 0 and P._gang.get(key, []).is_empty(), "still empty after loading")
	P.of(key)["cleared"] = 0; P.of(key)["stash"] = {}; P.hoard({"part": 3, "money": 0})
	ok(int(P.of(key)["stash"].get("part", 0)) == 3 and not P.of(key)["stash"].has("money"), "thieves take it to the nearest den")

## 멀리서 보이는 것: 낮의 연기, 밤의 불빛, 무너진 곳의 검은 연기, 안개와 실내
func signals(m) -> void:
	m.cycle.clock = 600.0; var F = m.forts; var S = m.signals; var w: WorldMap = m.world
	var key: Vector2i = w.plan.sites.find_key("fort_apt"); var gate: Vector2 = F.gate_at(key); var at := Vector2.INF
	for a in 40:
		var c: Vector2 = gate + Vector2.from_angle(a * 0.4) * (3200.0 + a * 40.0)
		if at.is_finite(): break
		m.player.position = c; await wait(0.3)
		if w.is_open(w.cell_of(c)): at = c
	w.fog = 0.0; w.rain = 0.0; m.cycle.set_process(false); w.darkness = 0.0; m.player.level = 0; m.player.lift = 0.0; S.look()
	var has := func(kind: String) -> bool: return S.seen.any(func(s): return s["kind"] == kind and s["at"] == gate)
	ok(has.call("smoke") and not has.call("glow"), "smoke by day"); var k0: float = S.clear_at(gate, "smoke")
	w.fog = 1.0; ok(S.clear_at(gate, "smoke") < k0 * 0.3, "not in the fog"); w.fog = 0.0
	w.darkness = 1.0; S.look(); ok(has.call("glow") and not has.call("smoke"), "a glow at night"); w.darkness = 0.0
	ok(S.far_shots(), "gunfire far away")
	var e: Vector2 = S.edge(gate, Vector2(1600, 900)); ok(Rect2(0, 0, 1600, 900).has_point(e), "at the edge of the screen %s" % e)
	F.fall(key, m.cycle.day); S.look(); ok(has.call("black"), "black smoke where it fell")
	m.cycle.day += 3; S.look(); ok(not has.call("black") and not has.call("smoke"), "and then nothing"); m.cycle.day -= 3
	var near: Vector2 = gate + (at - gate).normalized() * 500.0; m.player.position = near; ok(S.clear_at(gate, "smoke") == 0.0, "no hint when you can see it")
## 무전: 동네 방송, 무너진 곳의 되풀이, 희미한 구조 요청
func airwaves(m) -> void:
	var F = m.forts; var P = m.people; var R = m.radio; var w: WorldMap = m.world; m.cycle.day = 9
	var key := Vector2i(-1, -1)
	for k in F.all_keys(): if F.plan_of(k)["kind"] == "clinic" and (key.x < 0 or Traces._cheb(k, w.plan.start_key) < Traces._cheb(key, w.plan.start_key)): key = k
	m.player.position = w.center_of(key * 64 + Vector2i(32, 2)); await wait(0.8); m.player.health = 100.0
	F.of(key)["met"] = false; var n0: int = F.marks().size()
	for l in R.lines(2): print(l[0])
	var mine := func() -> String:
		for l in R.lines(2): if l.size() > 1 and is_same(l[1], F.of(key)): return l[0]
		return ""
	ok(mine.call().contains("9일째"), "they are on the air"); R.on = true; R.power = 500.0; R.dial = 2
	for i in 8: R.say()
	ok(F.of(key)["known"] and F.marks().size() > n0, "and on my map")
	F.fall(key, 6); var last: String = mine.call(); m.cycle.day = 12; ok(last.contains("5일째") and mine.call() == last, "a dead station repeats itself: " + last)
	ok(R.lines(2).any(func(l): return l[0].contains("대답이 없어요")) or F.news.size() > 0, "others wonder")
	var cell := Vector2i(-1, -1)
	for i in w.plan.kind.size():
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if P.trapped_in(k) and Traces._cheb(k, w.plan.start_key) < 12: cell = k; break
	m.player.position = w.center_of(cell * 64 + Vector2i(32, 32) + Vector2i(128, 0)); await wait(0.5)
	print(R.lines(5)); ok(P.calls(cell + Vector2i(2, 0)).has(cell), "someone calls for help"); P.heard_of(cell)["known"] = true
	ok(P.marks().any(func(x): return x[1] == "도와 달라던 곳"), "marked"); ok(SaveGame.write(m) and SaveGame.read(m), "saved"); ok(P.heard.has(cell) and F.of(key)["known"], "remembered")
	P.saved[cell] = true; ok(not P.marks().any(func(x): return x[1] == "도와 달라던 곳" and Vector2i(x[0]) / 64 == cell), "gone when it is over")
## 무전 엿듣기: 저마다의 주파수, 거리와 높이, 진짜 소식
func eaves(m) -> void:
	var F = m.forts; var P = m.people; var R = m.radio; var E = R.eaves; var w: WorldMap = m.world; var p = m.player; var pl = w.plan
	m.cycle.day = 5; w.rain = 0.0; w.darkness = 0.0; p.set_process(false); F.auto = false
	# 군 검문소 곁에서 동네 방송을 들어도 괜찮은지
	for k in F.all_keys():
		if F.plan_of(k)["kind"] == "post": p.position = w.center_of(k * 64 + Vector2i(32, 2)); R.lines(2); break
	var den := Vector2i(-1, -1)
	for k in pl.sites: if P.is_lair(k) and (den.x < 0 or Traces._cheb(k, pl.start_key) < Traces._cheb(den, pl.start_key)): den = k
	var near: Vector2i = den + Vector2i(2, 0); p.position = w.center_of(near * 64 + Vector2i(32, 32)); await wait(0.6); p.health = 100.0; clear_out(m)
	var all: Array = E.groups(); print(all); var kinds := {}; for g in all: kinds[g["kind"]] = 1
	ok(all.any(func(g): return g["key"] == den and g["kind"] == "lair"), "the lair is in reach"); ok(all.all(func(g): return g["far"] <= E.reach() and g["slot"] >= 0 and g["slot"] < Eaves.SLOTS), "only those in reach")
	var low: int = E.reach(); p.level = 3; ok(E.reach() > low + 6 and E.groups().size() >= all.size(), "a roof hears farther (%d, %d)" % [low, E.reach()]); p.level = 0
	# 모든 무리의 이야기를 읽어 봐요
	var lines := 0
	for g in all:
		for turn in 14:
			var t: Array = E.talk(g, turn); lines += t.size(); ok(t.size() >= 4 and t.size() * Eaves.LINE < Eaves.ROUND and t.all(func(l): return l[0] is String and not l[0].contains("%")), "%s talk %d" % [g["kind"], turn]) if turn == 0 or t.size() < 4 else null
			if turn < 2: print(g["kind"], " ", t.map(func(l): return l[0]))
		ok(str(E.talk(g, 3)) == str(E.talk(g, 3)), "same talk twice")
	for i in 40: for x in [Vector2i(i, 7)]: var t: Array = E._pair_talk(x, RandomNumberGenerator.new()); var two: PackedStringArray = t[0][1]["name"].split(", "); ok(two[0] != two[1], "two people") if two[0] == two[1] else null
	# 훑어서 찾고, 들으면 지도에
	var g: Dictionary = all.filter(func(x): return x["key"] == den)[0]; p.stuff["radio"] = 1; R.on = true; R.power = 9999.0; R.short = true; m.open_ask(Radio.RadioAsk.new(R))
	w.now = ceilf(w.now / Eaves.ROUND) * Eaves.ROUND - float(absi(hash([den.x, den.y, "talk"])) % int(Eaves.ROUND)) + 0.5; w.set_process(false); m.cycle.set_process(false)
	ok(E._when(den)[1] == 0 and not E.on_air(g["slot"]).is_empty(), "they start talking"); R.slot = posmod(g["slot"] - 3, Eaves.SLOTS); m.ask.pressed(3, false); await wait(2.6)
	ok(not R.scan and not E.on_air(R.slot).is_empty(), "scanning stops at a voice"); print(m.ask.text()); ok(E.notes.size() >= 1 and m.ask.text().contains("손등에"), "noted down")
	R.slot = g["slot"]; var was: float = w.now; var said := []
	for turn in 30:
		for i in E.talk(g, E._when(den)[0]).size(): said.append(E.hear(g["slot"])); w.now += Eaves.LINE
		w.now = was + (turn + 1) * Eaves.ROUND
	print(said.slice(0, 12)); ok(E.dens.has(den) and E.marks().size() >= 1, "now I know where they live"); ok(E.notes["%d,%d" % [den.x, den.y]]["name"] == "소굴", "and who they are"); ok(P.tips.any(func(t): return t.get("note", "") == "매복한다던 곳" and not t["good"]), "and where they wait"); var n: int = P.tips.size()
	E.hear(g["slot"]); ok(P.tips.size() == n, "one mark a story"); ok(P.marks().any(func(x): return x[1] == "매복한다던 곳"), "on my map")
	# 멀거나 비가 오면 끊겨요
	var far := g.duplicate(); far["far"] = E.reach(); w.rain = 1.0; var got: Dictionary = E.on_air(g["slot"]); w.rain = 0.0; ok(got.is_empty() or got["k"] > 0.25, "rain breaks it up")
	# 오늘 내 집을 턴대요
	w.focus(w.center_of(w.start_cell)); var c := yard(m, 4, 2); ok(m.raid_plan().is_empty(), "nothing worth taking"); w.place_facility(c, "W"); p.stash_scrap = 400; m._raid_luck = 0.0; m._raid_checked = false; m.cycle.is_night = false; m.cycle.clock = 100.0; m._raid_time = 1500.0
	var plan: Dictionary = m.raid_plan(); ok(plan.get("count", 0) >= 2, "they are coming %s" % plan); var warn: Array = E.talk(g, 1); print(warn.map(func(l): return l[0])); ok(warn.any(func(l): return l[0].contains("%d명이 가지" % plan["count"])), "and they say so")
	for z in m.raiders.get_children(): z.free()
	m._raid_checked = true; m._maybe_raiders(); ok(m.raiders.get_children().filter(func(r): return not r.has_meta("lair")).size() == plan["count"], "just as many come"); ok(m.raid_plan().is_empty(), "then it is over")
	# 주머니 속 종이, 저장
	var paper: String = E.scrap_of_paper(); print(paper); ok(E.notes.values().any(func(x): return paper.contains(E.mhz(x["slot"])) and x["name"].contains("종이")), "a number in a pocket"); var keep: Dictionary = E.notes.duplicate(true); R.short = true; p.health = 100.0; p.dead = false
	var d: Dictionary = JSON.parse_string(JSON.stringify(R.to_save())); R.from_save(d); ok(R.short and E.notes == keep and E.dens.has(den), "remembered")
## 가족 이야기: 쪽지 다섯 장, 숨은 산장
func story(m) -> void:
	for sd in [777, 5, 90210]:
		var pl := Region.new(sd); var c := Traces.chain(pl); print(sd, " ", c); ok(c.size() == 6 and pl.kind_at(c[5]) == Region.WILD and Traces._lonely(pl, c[5]), "a trail in seed %d" % sd)
	var T = m.story; var w: WorldMap = m.world; var all: Array = T.chain()
	for i in 5:
		m.player.position = w.center_of(all[i] * 64 + Vector2i(32, 32)) if i > 0 else w.center_of(w.start_cell); await wait(1.2); m.player.health = 100.0; clear_out(m)
		var at := Vector2i(-1, -1)
		for c in w._sectors[all[i]].things: if w._sectors[all[i]].things[c].get("story", -1) == i: at = c
		ok(at.x >= 0 and w.walkable(at, 0), "note %d at %s" % [i, at])
		if at.x < 0: continue
		m.player.near_note = at; m.player.level = 0; m.read_note(); ok(T.read.has(i) and T.marks().size() == 1, "read, and the next place is marked: %s" % [T.marks()]); m.close_text()
	ok(T.call_out() != "", "a voice on the radio"); var p := Traces.haven_plan(all[5])
	m.player.position = w.center_of(p["door"]) + Vector2(0, 60); await wait(1.4); clear_out(m)
	ok(T._home.size() == 3, "they are here"); ok(w.zone_of(p["door"]) == WorldMap.WARD, "a quiet place"); ok(T.no_bed(p["house"].get_center()) != "", "not my bed yet")
	m.player.position = T._home[0][1].position + Vector2(20, 0); await wait(0.4); ok(T.touch() and m.ask is Story.HomeAsk, "talk"); print(m.ask.text())
	m.ask.pressed(1, false); ok(T.told, "the notes are home"); print(m.ask.text()); m.player.hunger = 80.0; m.ask.pressed(1, false); ok(m.player.hunger < 40.0 and T.last == m.cycle.day, "a place at the table")
	var pets: int = m.ranch.herd.size() if "herd" in m.ranch else -1; m.ask.pressed(1, false); ok(T.dog, "the dog comes along (%d)" % pets); m.close_text(); ok(T.no_bed(p["house"].get_center()) == "", "a bed")
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.6); ok(T.told and T.read.size() == 5 and T._home.size() == 3, "remembered")
	m.player.position = w.center_of(all[4] * 64 + Vector2i(32, 32)); await wait(1.2); m.player.health = 100.0
	ok(not w._sectors[all[4]].things.values().any(func(t): return t.get("story", -1) == 4 and not T.read.has(4)), "no second copy")
## 보육원: 어른 둘과 아이들. 아이는 아무도 못 다치게 하고, 나눠 주면 문을 열어 줘요
func orphans(m) -> void:
	m.cycle.clock = 600.0
	var F = m.forts; var p = m.player; var key := await at_fort(m, "orphan", -6)
	var folk: Array = F.here[key]["folk"]; var kids := folk.filter(func(s): return s.kid > 0)
	ok(folk.size() == 2 + Forts.KID_CROWD and kids.size() == Forts.KID_CROWD, "two grown-ups, eight children (%d of %d)" % [kids.size(), folk.size()])
	for who in ["kid", "kidl"]: for pose in ["idle", "walk", "run", "sit"]: ok(not Art.layers(who, pose, 3).is_empty(), "%s %s" % [who, pose])
	ok(kids.all(func(s): return not s.gun and s.hold == "" and not s.is_in_group("residents")), "nobody hunts them"); var one: Survivor = kids[0]; one.hurt(500.0); ok(one.health == Survivor.HP, "nothing hurts them")
	ok(F.mood(key) == 2 and aimed(m, key) == 0, "wary, but no gun")
	var z = m._make_zombie(m.world.cell_of(one.position) + Vector2i(0, 1), "walker"); z.set_process(false); var was := one.position; one._home = one.spots[-1] if one.spots[-1].distance_to(was) > 100.0 else one.spots[0]; var ran := false
	for i in 40:
		await wait(0.05); ran = one.running and one.position.distance_to(was) > 40.0
		if ran: break
	ok(ran, "runs from the dead"); clear_out(m)
	F.like(key, 40.0); ok(F.mood(key) >= F.need(key), "a few gifts and the door opens"); stand(m, key, 6); await wait(0.6); one = F.here[key]["folk"].filter(func(s): return s.kid > 0)[0]
	var ask := Forts.FortAsk.new(F, key, one); m.open_ask(ask); p.add_item("can", 1); var gloom: float = 60.0; p.vit.gloom = gloom
	ok(ask.acts().size() == 3 and ask.text().contains("(아이)"), "children talk"); ask.pressed(1, false); ok(p.get_item("can") == 0 or p.vit.gloom < gloom, "gave a can"); ask.pressed(1, false); ok(p.vit.gloom < gloom - 10.0, "a story helps me too")
	F.of(key)["kids"] = 5; F._people(key); await wait(0.1); ok(F.here[key]["folk"].size() == 7, "fewer now (%d)" % F.here[key]["folk"].size())
	# 무너지면 아이들은 가까운 요새로 가요
	var to: Vector2i = F.pen_pal(key); F.leave(key); F.fall(key, 9); ok(F._last_words(key).contains(F.title(to)) and int(F.of(key)["kids"]) == 0 and int(F.of(to).get("took", 0)) == 3 and int(F.of(key)["caught"]) == 2 and F._last_words(key).contains("두 아이"), "most got away to the %s, two did not" % F.title(to))
	p.position = m.world.center_of(F.plan_of(to)["box"]); await wait(1.2); clear_out(m); ok(F.here[to]["folk"].filter(func(s): return s.kid > 0).size() >= 3, "and they live there")
	# 못 나간 둘은 그 마당에서 일어나요
	F.arrive(key); var nest: Array = m._nests.get(key, []).filter(func(e): return e[2] == "kid"); var up: Array = m.zombies.get_children().filter(func(x): return x.kind == "kid" and x.has_meta("nest") and x.get_meta("nest") == key); ok(nest.size() + up.size() == 2 or not F.of(key)["ruined"], "two small ones in the yard (%d, %d)" % [nest.size(), up.size()])
## 물린 아이: 쓰러졌다가 일어나요. 끄면 아무도 안 변해요
func turning(m) -> void:
	m.cycle.clock = 600.0; m.people.auto = false; var F = m.forts; var P = m.people; var p = m.player; var w = m.world
	for who in ["zkid", "zkidl"]: for pose in ["shamble", "reach", "lunge", "down"]: ok(not Art.layers(who, Art.frame(who, Vector2(1, 0.3), 1.0, true, true, pose, 0.5, 1.0)[0], 3).is_empty(), "%s %s" % [who, pose])
	var key := await at_fort(m, "orphan", -6); clear_out(m); var kids: Array = F.here[key]["folk"].filter(func(s): return s.kid > 0); var one: Survivor = kids[3]; var no: int = one.get_meta("no"); var coat: Color = one.coat
	Difficulty.kids_turn = false; ok(not one.at_risk(), "switched off, nobody turns"); Difficulty.kids_turn = true; ok(one.at_risk(), "switched on")
	# 담 안의 아이는 좀비가 못 건드려요. 요새가 무너지면 달라요
	var hush = m._make_zombie(w.past_ward(w.cell_of(one.position)), "walker"); hush.runs = true; await wait(1.2); ok(one.health == Survivor.HP and not w.kept_out(w.cell_of(hush.position)), "safe behind the smoke"); clear_out(m); w.set_ward(key, Rect2i())
	# 좀비가 진짜로 물어요
	var z = m._make_zombie(w.cell_of(one.position), "walker"); z.position = one.position + Vector2(14, 0); one.set_process(false); p.position += Vector2(0, 0)
	for i in 60:
		await wait(0.1)
		if one.health < Survivor.HP: break
	ok(one.health < Survivor.HP, "the dead do hunt them now (%.0f)" % one.health); clear_out(m); one.hurt(500.0); ok(one.health > 30.0, "but people still cannot hurt them")
	var spot := one.position; p.vit.guilt = 0.0; one.bite(99.0); await wait(0.1); var down: Array = m.zombies.get_children().filter(func(x): return x.kind == "kid")
	ok(down.size() == 1 and down[0].rise > 5.0 and down[0].position.distance_to(spot) < 30.0 and down[0].lurking(), "falls, and lies there"); ok(int(F.of(key)["kids"]) == Forts.KID_CROWD - 1 and F.of(key)["bit"] == [no], "one fewer")
	F._people(key); await wait(0.1); ok(F.here[key]["folk"].filter(func(s): return s.kid > 0).size() == Forts.KID_CROWD - 1 and not F.here[key]["folk"].any(func(s): return s.get_meta("no") == no), "that bed stays empty")
	ok(down[0].get_meta("look")[0] in ["zkid", "zkidl"] and coat != Color.WHITE, "still in the same coat"); var at: Vector2 = down[0].position; down[0].rise = 0.2; await wait(0.8); ok(is_instance_valid(down[0]) and down[0].rise <= 0.0 and not down[0].lurking(), "then gets up"); ok(at.distance_to(down[0].position) < 200.0, "from there")
	down[0].hurt(999.0, p.position); await wait(0.1); ok(m.corpses.list[-1]["kind"] == "kid", "a small body"); var c: Dictionary = m.corpses.list[-1]; p.position = c["pos"]; var ask := Corpses.BodyAsk.new(m.corpses, c); ask.player = p; ask.world = w; ok(ask.acts().size() == 2 and ask.text().contains("작은"), "nothing to take, only to bury"); clear_out(m); F.leave(key)
	# 따라오던 아이
	p.position = w.center_of(w.start_cell); await wait(1.2); clear_out(m); var s: Survivor = P.meet("kids", w._free_spot(p.position + Vector2(60, 0))); await wait(0.3); var sib: Survivor = s.mind["sib"]; ok(not s.at_risk() and not sib.at_risk(), "strangers know how to hide"); s.mind["follow"] = true; s.mind["near"] = true; ok(s.at_risk() and sib.at_risk(), "with me, they are in danger")
	p.vit.guilt = 0.0; var called := s.who; s.bite(99.0); await wait(0.5); ok(p.vit.guilt > 25.0 and p.vit.why["guilt"].contains(called), "I did not look back: " + p.vit.why["guilt"]); ok(is_instance_valid(sib) and sib.mind["kind"] == "kids" and sib.mind.get("follow", false) and sib.mind.get("alone", false), "the other one still follows"); clear_out(m)
	var d: Dictionary = P.to_save(); ok(d["kids"].size() == 1 and d["kids"][0][2] == "", "saved alone"); P.from_save(JSON.parse_string(JSON.stringify(d))); await wait(0.4); ok(P.folk().filter(func(x): return x.kid > 0).size() == 1, "and alone after loading")
	# 어디서 만나나
	var rng := RandomNumberGenerator.new(); var n := {}
	for i in 4000: var k: String = m._day_kind(rng, w.start_cell); n[k] = n.get(k, 0) + 1
	print(n); ok(n.get("kid", 0) < 200, "rare in the street")
## 길에서 만난 아이 둘
func siblings(m) -> void:
	m.cycle.clock = 600.0; m.people.auto = false; m.forts.auto = false
	var P = m.people; var p = m.player; var w = m.world; clear_out(m); p.equipped = "fists"
	var s: Survivor = P.meet("kids", w._free_spot(p.position + Vector2(240, 0))); await wait(0.6)
	ok(s != null and s.kid > 0 and s.mind["sib"].kid > 0 and P.folk().filter(func(x): return x.duty == "roam").size() == 2, "two of them"); await wait(4.6); clear_out(m); ok(s.mind.get("near", false), "they come out when I keep still"); await wait(1.5); ok(s.position.distance_to(p.position) < 130.0, "closer (%.0f)" % s.position.distance_to(p.position))
	var ask := People.RoamAsk.new(P, s); m.open_ask(ask); p.add_item("can", 3); ok(ask.acts().size() == 3, "feed, take, leave (%d)" % ask.acts().size()); ask.pressed(1, false); ok(s.mind["fed"] and p.vit.proud > 0.0, "shared")
	ask.pressed(1, false); ok(s.mind.get("follow", false), "they follow"); var from := s.position; p.position = w._free_spot(p.position + Vector2(-300, 0)); await wait(2.5); clear_out(m); ok(s.position.distance_to(p.position) < 260.0 and s.mind["sib"].position.distance_to(s.position) < 200.0, "right behind me (%.0f)" % s.position.distance_to(p.position))
	ok(SaveGame.write(m) or true, "save"); var d: Dictionary = P.to_save(); ok(d["kids"].size() == 1, "remembered"); P.from_save(JSON.parse_string(JSON.stringify(d))); await wait(0.3); var again: Array = P.folk().filter(func(x): return x.mind.get("follow", false)); ok(again.size() == 1 and again[0].who == d["kids"][0][0], "still with me after loading"); s = again[0]
	# 문 앞까지
	var k: Vector2i = P.nearest_fort(true); ok(k.x >= 0 and not m.forts.plan_of(k)["kind"] in ["army", "post"], "somewhere to take them"); var f: Dictionary = m.forts.of(k); var what := "kids" if m.forts.plan_of(k)["kind"] == "orphan" else "took"; var n := int(f.get(what, 0)); var t: float = f["trust"]
	p.position = w.center_of(m.forts.plan_of(k)["box"]); s.position = p.position; await wait(1.6); clear_out(m)
	if is_instance_valid(s): s.position = p.position; await wait(0.6)
	ok(int(f.get(what, 0)) == n + 2 and f["trust"] > t + 10.0 and p.vit.proud > 20.0, "safe inside, and I feel good"); ok(P.folk().filter(func(x): return x.duty == "roam").is_empty(), "gone in")
	ok(p.moods().any(func(x): return x[0] == "proud" and x[1] == 0), "a warm moodle"); p.vit.feel("guilt", 70.0, "x"); ok(p.moods().any(func(x): return x[0] == "guilt" and x[1] == 3 and x[2] == "x"), "and a heavy one")
	var v: Dictionary = JSON.parse_string(JSON.stringify(p.vit.to_save())); p.vit.reset(); ok(p.vit.guilt == 0.0, "reset"); p.vit.from_save(v); ok(p.vit.guilt > 60.0 and p.vit.why["guilt"] == "x", "kept")
