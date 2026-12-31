extends "res://tests/bonds.gd"
## 쉘터의 전문가들: 찾아서, 부탁을 들어주고, 데려와 살게 하고, 뚫리면 잃고, 다시 찾는 것 (experts.gd, shelter_panel.gd)
func known(id: String) -> bool: return Items.LIST.has(id) or Player.ITEM_NAME.has(id) or id.begins_with("ammo:") and Arsenal.AMMO.has(id.substr(5))
func settled(m, ids: Array) -> void:
	var X = m.experts; X.auto = false; await wait(1.2)
	var names := []
	for id in ids: names.append(X.who_is(id)); X.state[id]["is"] = "mate"; X.state[id]["paid"] = true
	await household(m, names); X._tick = 0.0; await wait(0.8)

## 표와 자리
func plan(m) -> void:
	setup(m); var X = m.experts; var all := {}
	for id in Experts.ORDER:
		var j: Dictionary = Experts.JOBS[id]
		for it in j["need"]: ok(known(it), "known " + it) if not known(it) else null
		for it in Experts.MAKES.get(id, {}): ok(known(it), "known " + it) if not known(it) else null
		ok(Experts.NAMES[id].size() == 5 and j["tales"].size() == 3 and (j["hold"] == "" or Gear.WEAPONS.has(j["hold"])) and Friend.GIFTS.has(j["gift"]), "%s complete" % j["name"])
		for n in Experts.NAMES[id]: ok(not all.has(n) and not n in WorldMap.NAMES and not n in Refuge.NAMES, "one %s" % n) if all.has(n) or n in WorldMap.NAMES else null; all[n] = id
		if Art.ready():
			for a in Experts.held(Experts.NAMES[id][0]): ok(Art._people.has(a), "drawn " + a)
			ok(Figure.has(j["icon"]) or j["icon"] == "w:m4", "icon " + j["icon"])
	for it in Experts.BREWS: ok(known(it), "brew " + it)
	await wait(1.2); ok(X.state.size() == 10, "ten people out there"); var used := {}
	for id in X.state:
		var k: Vector2i = X.state[id]["key"]; ok(k.x >= 0 and m.world.plan.places[k] in Experts.JOBS[id]["at"] and not used.has(k), "%s at %s: %s" % [id, k, X.rumour(id)]); used[k] = true
	ok(Experts.of("민준") == "" and Experts.of(X.who_is("cook")) == "cook" and Bonds.looks(X.who_is("cook")).has("hat"), "known by name")

## 찾아가서 데려오기
func find(m) -> void:
	setup(m); var X = m.experts; X.auto = false; var p = m.player; p.vehicle = null; await wait(1.2)
	for id in ["gunsmith", "fighter", "hunter"]:
		var key: Vector2i = X.state[id]["key"]; m.world.focus(m.world.center_of(key * 64 + Vector2i(32, 32))); p.position = m.world._free_spot(m.world.center_of(key * 64 + Vector2i(32, 32))); await wait(0.5); clear_out(m)
		var s = X._folk.get(key); ok(s != null and is_instance_valid(s) and s.who == X.who_is(id), "%s is there" % id)
		if s == null: continue
		ok(m.world.walkable(m.world.cell_of(s.position), 0), "on their feet"); p.position = s.position + Vector2(20, 0); p.level = 0; await wait(0.7); ok(X._heard.has(key), "something to hear"); s.hurt(500.0); ok(s.health > 0.0, "cannot be lost before being found")
		m.ask = null; ok(X.touch() and m.ask is Experts.MeetAsk, "talk"); var a = m.ask; print(a.text()); ok(pick(a, "쉘터에 와") and a.line == Experts.JOBS[id]["ask"], "asks for something")
		if id == "fighter":
			ok(pick(a, "까진") and not X.state[id]["paid"], "clean hands"); p.equipped = "fists"
			for i in 3: X.on_kill(p.position)
			ok(pick(a, "까진") and X.state[id]["paid"], "three with bare hands")
		else:
			for it in Experts.JOBS[id]["need"]: p.add_item(it, -p.get_item(it))
			ok(pick(a, "부탁한 것을") and not X.state[id]["paid"], "not enough")
			for it in Experts.JOBS[id]["need"]: p.add_item(it, Experts.JOBS[id]["need"][it])
			ok(pick(a, "부탁한 것을") and X.state[id]["paid"] and p.get_item(Experts.JOBS[id]["need"].keys()[0]) == 0, "paid")
		if id == "hunter": ok(pick(a, "같이 쉘터로") and X.state[id]["is"] == "out" and not a.done, "too many of us"); break
		ok(pick(a, "같이 쉘터로") and a.done and X.state[id]["is"] == "mate" and not X._folk.has(key), "comes along"); await wait(0.6)
		var f = m.company.mates().filter(func(x): return x.who == X.who_is(id)); ok(f.size() == 1 and f[0].position.distance_to(p.position) < 400.0, "beside me")
	# 총기 전문가는 멀리서 쏴요
	var g = m.company.mates().filter(func(x): return Experts.of(x.who) == "gunsmith")[0]; p.vit.guts = 0.0; var z = m.make_zombie_at(g.position + Vector2(90, 0)); z.set_process(false); var hp: float = z.health; await wait(3.0); ok(not is_instance_valid(z) or z.health < hp, "shoots")
	# 길에서 잃으면 다른 사람이 나타나요
	clear_out(m); var was: String = g.who; g.hurt(999.0); ok(X.state["gunsmith"]["is"] == "dead" and X.who_is("gunsmith") != was, "lost on the road"); var old: Vector2i = X.state["gunsmith"]["key"]
	X.on_day(m.cycle.day + 1); ok(X.state["gunsmith"]["is"] == "dead", "not yet"); m.cycle.day += 3; X.on_day(m.cycle.day); ok(X.state["gunsmith"]["is"] == "out" and X.state["gunsmith"]["key"] != old and not X.state["gunsmith"]["paid"], "somebody else, somewhere else")

## 같이 살기
func live(m) -> void:
	setup(m); await settled(m, ["cook", "surgeon", "farmer", "carpenter", "mechanic", "madsci", "gunsmith", "signal"]); var X = m.experts; var p = m.player; X._count()
	ok(X.here.size() == 6 or X.here.size() == 8, "at home: %s" % [X.here]); for id in ["cook", "surgeon", "farmer", "carpenter"]: ok(Experts.has(id), id + " at work")
	X.on_day(m.cycle.day); X.on_day(m.cycle.day); for i in 6: X.on_day(m.cycle.day)
	ok(int(X.state["cook"]["goods"]["soup"]) == 6, "no more than three days' worth"); var had: int = p.get_item("soup"); X.collect("cook"); ok(p.get_item("soup") == had + 6 and X.state["cook"]["goods"].is_empty(), "handed over")
	var who: String = X.who_is("surgeon"); p.wounds = {"l_shin": {"kind": "cut", "sev": 60.0, "bleed": 1.0, "band": false}}; p.health = 40.0
	var a := Bonds.TalkAsk.new(m.bonds, m.bonds.body(who)); m.open_ask(a); ok(a.text().contains("외과 의사"), "by trade"); ok(pick(a, "상처를") and p.wounds["l_shin"]["bleed"] == 0.0 and p.health > 70.0, "stitched up: " + a.line); ok(not a.acts().any(func(e): return e[0].begins_with("상처를")), "once a day")
	p.hunger = 90.0; X.serve("cook"); ok(p.hunger < 30.0, "a bowl"); for id in ["farmer", "carpenter", "mechanic", "madsci", "signal", "gunsmith"]: ok(X.serve(id) != "", id + " helps")
	ok(X.state.values().any(func(s): return s["is"] == "out" and s["heard"]) and X.marks().size() == 1, "a rumour on the map")
	# 요리사가 있으면 하나로 둘이 먹어요
	var box := spoon(m, 3); m.bonds.auto = false
	for c in m.world.facilities: if m.world.facilities[c]["type"] == "P": m.world.facilities[c]["ready"] = 0
	var r := {"hungry": 0, "food": 0}; m.base._grow_and_eat(m.world.facilities.keys(), 1, r, m.world.now) if "base" in m else m.sim._grow_and_eat(m.world.facilities.keys(), 1, r, m.world.now); ok(box.get("can", 0) == 0 and r["hungry"] <= 2, "three tins feed six: %s left hungry" % r["hungry"])
	for b in m.world.occupied_beds(): m.world.facilities[b]["hungry"] = false
	# 목수
	var w = m.world; X.auto = false
	# 게시판과 창
	var at := o + Vector2i(5, 5); ok(Fixture.put(w, at, "board"), "a board"); p.position = w.center_of(at + Vector2i(0, 1)); X.opened = false; for id in X.state: X.state[id]["heard"] = false
	m.hud.shelter.open(at); ok(m.hud.shelter.visible and X.state.values().filter(func(s): return s["heard"]).size() == 2, "two notes on it already"); await wait(0.5); ok(m.hud.shelter._buttons.size() >= 10, "ten cards")
	for id in Experts.ORDER: m.hud.shelter.pick = id; await process_frame
	ok(X.defences(at).size() == 6 and X.defences(at).all(func(b): return b[2] >= 0 and b[2] <= 3), "what holds: %s" % [X.defences(at)]); p.position += Vector2(400, 0); await wait(0.3); ok(not m.hud.shelter.visible, "closes behind me"); p.position = w.center_of(at + Vector2i(0, 1))
	# 찾는 쪽지
	var out: Array = Experts.ORDER.filter(func(k): return X.state[k]["is"] == "out" and not X.state[k]["heard"]); if out.is_empty(): X.state["hunter"]["is"] = "out"; X.state["hunter"]["heard"] = false; out = ["hunter"]
	X.seek = out[0]; for i in 12: X.on_day(m.cycle.day)
	ok(X.state[out[0]]["heard"] and X.seek == "" and X.news.size() > 0, "an answer to the note: %s" % [X.news])
	var keep: Dictionary = X.to_save().duplicate(true); ok(SaveGame.write(m), "save"); X.state = {}; ok(SaveGame.read(m), "load"); ok(X.state.size() == keep["state"].size() and X.state["cook"]["is"] == "home" and X.state["cook"]["key"] is Vector2i, "remembered"); await wait(1.0); ok(X.here.has("cook"), "still here")

## 뚫리면
func breach(m) -> void:
	setup(m); await settled(m, ["cook", "farmer", "fighter"]); var X = m.experts; var p = m.player; var w = m.world; p.god = true
	ok(Experts.power(X.who_is("fighter")) > 3.0 and Experts.power("민준") > 1.3, "drilled")
	# 담 한 칸을 바리케이드로
	var gate := o + Vector2i(5, 0); w.set_tile(gate, "."); w.place_barricade(gate) if w.has_method("place_barricade") else null; w._rezone(gate); X._count()
	ok(X._walls.has(gate), "the wall that matters: %d" % X._walls.size()); w.damage_barricade(gate, 999.0); ok(X.breach > 0.0, "broken into")
	p.position = w.center_of(o + Vector2i(5, 30)); p.ghost = true; var cook = m.bonds.body(X.who_is("cook")); cook.health = 30.0
	for i in 7: m.make_zombie_at(w._free_spot(w.center_of(gate + Vector2i(i - 3, -2)))).runs = true
	var t := 0.0
	while t < 40.0 and not X.state.values().any(func(s): return s["is"] == "dead"): await wait(0.5); t += 0.5
	ok(X.state.values().any(func(s): return s["is"] == "dead"), "somebody died after %.0fs: %s" % [t, X.state.keys().map(func(k): return X.state[k]["is"])]); clear_out(m)
	# 외과 의사가 살려요
	for id in ["cook", "surgeon", "fighter"]: X.state[id]["is"] = "home"
	X.here = {"surgeon": "세영"}; Experts.here = X.here; var saved := 0
	for i in 60: saved += int(X.saves("민준"))
	ok(saved > 15 and saved < 46, "half are saved: %d" % saved); ok(not X.saves("세영"), "but not the surgeon")

## 밤에 몰려오는 무리
func raid(m) -> void:
	setup(m); await settled(m, ["hunter", "signal", "farmer"]); var X = m.experts; var p = m.player; var w = m.world; p.god = true; p.stuff["radio"] = 1
	var home: Vector2i = X._biggest()[0]; X.plan_raid(home, 8, 300.0); X._watch_raid(); ok(X.raid["told"], "warned over the radio"); ok(X.marks().any(func(k): return k[1] == "쉘터로 가는 무리"), "on the map")
	p.position = w.center_of(o + Vector2i(5, 24)); p.ghost = true; X.raid["at"] = w.now - 5.0; X._watch_raid(); ok(X.raid.is_empty() and m.zombies.get_children().filter(func(z): return z.camp != Zombie.NO_CELL).size() >= 3, "they come")
	for z in m.zombies.get_children(): z.position = w._free_spot(w.center_of(o + Vector2i(5, -3)))
	var gate := o + Vector2i(5, 0); w.set_tile(gate, "."); if w.has_method("place_barricade"): w.place_barricade(gate)
	w._rezone(gate); var hp0: float = w.barricade_hp.get(gate, 100.0); for r in m.residents.get_children(): r.health = 9999.0
	var t := 0.0
	while t < 14.0 and w.barricade_hp.get(gate, 0.0) >= hp0: await wait(0.5); t += 0.5
	ok(w.barricade_hp.get(gate, 0.0) < hp0, "they pound the wall with nobody but the residents inside (%.0fs)" % t); clear_out(m)
	# 내가 멀리 있을 때
	var n0: int = w.occupied_beds().size(); ok(X.strength(w.occupied_beds()) > 4.0, "strength %.1f" % X.strength(w.occupied_beds())); ok(X.aftermath(home, 3, 0.3).is_empty() and w.occupied_beds().size() == n0, "held")
	var lost := 0
	for i in 12:
		if w.occupied_beds().is_empty(): break
		lost += X.aftermath(home, 40, 1.3).size()
	ok(lost == n0 and X.state["hunter"]["is"] == "dead" and w.occupied_beds().is_empty(), "overrun: %d gone" % lost)
	X.owed = [{"home": home, "n": 5}]; X._tick = 0.0; await wait(0.7); ok(X.owed.is_empty(), "settled when I see it"); X.on_night(9, 5); ok(true, "nights without a shelter")
