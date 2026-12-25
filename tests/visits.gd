extends "res://tests/choices.gd"
## 은신처로 찾아오는 사람들 (visits.gd)
## 문이 다 닫힌 집 안으로 들어가요
func hide(m) -> bool:
	setup(m); var w = m.world; var p = m.player; p.level = 0; p.vehicle = null; m.wildlife.auto = false
	for c in near_doors(m):
		for d in WorldMap.DIRS:
			if w.is_open(c + d) and w.zone_of(c + d) < 0 and w.zone_of(c - d) >= 0 and w.is_indoor(c - d) and w.walkable(c - d, 0) and not w.is_settlement(c - d) and w.zone_of(c - d) != WorldMap.WARD:
				p.position = w.center_of(c - d); await wait(0.6); clear_out(m)
				if m.visits.hideout() and not m.visits.doorstep().is_empty(): return true
	return false
## 이 손님을 문 앞에 세워요
func at_door(m, kind: String) -> Survivor:
	m.visits.now = {}; for s in m.people.folk(): s.free()
	clear_out(m); var s: Survivor = m.visits.call_on(kind); if s == null: return null
	s.position = m.visits.now["out"]; await wait(0.8); return s
func shut(m) -> void:
	var c: Vector2i = m.visits.doorstep()[0] if not m.visits.doorstep().is_empty() else Vector2i(-1, -1)
	if c.x < 0:
		for d in near_open(m): m.world.toggle_door(d)
	await wait(0.4)
func near_open(m) -> Array:
	var out := []; var at: Vector2i = m.world.cell_of(m.player.position)
	for y in range(-3, 4): for x in range(-3, 4): if m.world.tile_at(at + Vector2i(x, y)) == "o": out.append(at + Vector2i(x, y))
	return out

func door(m) -> void:
	ok(await hide(m), "a hideout"); var V = m.visits; var p = m.player; V._rest = 0.0; ok(not V.come(), "not as soon as I sit down"); V._rest = 99.0; V.now = {}
	var s: Survivor = V.call_on("trade"); ok(s != null and s.position.distance_to(p.position) > 400.0 and V.now["step"] == "walk", "somebody is coming"); var was := s.position; await wait(1.5); clear_out(m); ok(is_instance_valid(s) and s.position.distance_to(was) > 60.0, "on foot (%.0f)" % s.position.distance_to(was)); ok(not V.come(), "one at a time")
	s = await at_door(m, "need"); ok(V.now["step"] == "door" and V.now.get("heard", false), "knock, knock"); ok(m.people.touch() if m.forts.near == s else V.talk(s), "answer"); ok(m.ask is Visits.DoorAsk, "through the door"); var a = m.ask
	a.pressed(1, false); a.pressed(2, false); print(a.text()); ok(a.line != "" and a.seen != "", "ask, and look"); await wait(0.3); ok(m.ask == a, "still talking"); a.pressed(3, false); await wait(0.6); ok(V.now.is_empty() and not s.mind["visit"] and s.mind["said"], "open"); await wait(0.6); ok(s.position.distance_to(p.position) < 190.0 and not s.mind["leave"], "stands there")
	ok(not V.talk(s), "ordinary talk now"); m.open_ask(People.RoamAsk.new(m.people, s)); p.add_item(s.mind["need"][0], 5); ok(pick(m.ask, Gear.label(s.mind["need"][0])) and V.known.size() == 1, "helped, and remembered"); await shut(m)
	s = await at_door(m, "stay"); p.vit.reset(); V.talk(s); ok(pick(m.ask, "그냥 가라고") and feels(m, "guilt") > 4.0 and V.now.is_empty() and s.mind["leave"], "sent away")
	s = await at_door(m, "kids"); ok(V.now["step"] == "door", "two of them"); p.vit.reset(); V.now["left"] = 0.1; await wait(0.5); ok(V.now.is_empty() and feels(m, "guilt") > 9.0, "no answer")

func trouble(m) -> void:
	ok(await hide(m), "a hideout"); var V = m.visits; var p = m.player; var s: Survivor = await at_door(m, "rob"); V.talk(s); m.ask.pressed(2, false); ok(Visits.PEEK["rob"].has(m.ask.seen), "looks wrong: " + m.ask.seen); m.ask.pressed(3, false); await wait(0.8); ok(is_instance_valid(s) and s.aim, "a gun at the door")
	for r in get_nodes_in_group("raiders"): r.free()
	await shut(m); var broke := 0; var left := 0
	for i in 14:
		s = await at_door(m, "rob"); if s == null or V.now.is_empty(): continue
		p.health = 100.0; V._unanswered(s)
		if get_nodes_in_group("raiders").size() > 0:
			broke += 1; for r in get_nodes_in_group("raiders"): r.free()
			for c in near_open(m): m.world.toggle_door(c)
			await wait(0.3)
		else: left += 1
	ok(broke > 1 and left > 1, "tries the handle, or not (%d, %d)" % [broke, left]); m.visits._rest = 99.0; var z = m._make_zombie(m.world.cell_of(p.position) + Vector2i(3, 0), "walker"); z.set_process(false); z.state = Zombie.State.CHASE; ok(not V.come(), "nobody comes when the dead are at the door")

func guests(m) -> void:
	ok(await hide(m), "a hideout"); var V = m.visits; var p = m.player; var s: Survivor = await at_door(m, "stay"); s.mind["bad"] = false; s.mind["said"] = true; m.player.open_door(V.now["door"]); await wait(0.5); m.open_ask(People.RoamAsk.new(m.people, s)); print(m.ask.text()); m.cycle.clock = 3000.0
	ok(pick(m.ask, "자고 가라고") and V.guest["day"] == 7 and s.mind["kind"] == "guest", "a night on the floor"); await wait(0.4); m.open_ask(People.RoamAsk.new(m.people, s)); p.vit.gloom = 50.0; ok(pick(m.ask, "이야기") and p.vit.gloom < 45.0, "company"); await wait(1.2); ok(is_instance_valid(s) and not s.mind["leave"], "still here")
	var d: Dictionary = JSON.parse_string(JSON.stringify(V.to_save())); m.people.from_save(m.people.to_save()); V.from_save(d); await wait(0.3); ok(V._bed != null and V._bed.who == d["guest"]["who"], "remembered"); V.on_day(6); ok(not V.guest.is_empty(), "not yet"); p.vit.reset(); V.on_day(7); ok(V.guest.is_empty() and feels(m, "proud") > 10.0 and V.known.has(d["guest"]["who"]), "a folded blanket")
	p.stuff.erase("can"); p.add_item("can", 5); p.food = 0; p.vit.reset(); V.guest = {"who": "강태수", "bad": true, "day": 8, "at": [p.position.x, p.position.y], "told": false}; V.on_day(8); ok(p.get_item("can") == 3 and feels(m, "doubt") > 20.0, "gone, and the cans with them")
	V.known = ["윤슬"]; await shut(m); s = await at_door(m, "thanks"); ok(s != null and s.who == "윤슬" and V.known.is_empty(), "an old face"); if s != null: V.now["left"] = 0.1; await wait(0.5); ok(m.world.loot.size() > 0 and V.now.is_empty(), "leaves it by the door")
	var key: Vector2i = m.forts.all_keys()[0]; var here: Vector2i = m.world.sector_key(m.world.cell_of(p.position))
	for k in m.forts.all_keys(): if Vector2(k - here).length() < Vector2(key - here).length(): key = k
	m.forts.of(key)["met"] = true; m.forts.of(key)["trust"] = 70.0; print("near ", V._sender()); if V._sender().x < 0: return
	s = await at_door(m, "errand"); ok(s != null and s.mind["from"] == V._sender(), "from the " + m.forts.title(V._sender())); V.talk(s); m.ask.pressed(3, false); await wait(0.5); m.open_ask(People.RoamAsk.new(m.people, s)); print(m.ask.text()); var w: Dictionary = m.forts.of(V._sender())["wish"]; p.add_item(w["item"], int(w["n"])); ok(pick(m.ask, Gear.label(w["item"])) and w["done"], "take this back with you"); ok(m.ask.acts().size() >= 2, "and more to say")
	var seen := {}; for i in 200: seen[V._who()] = true
	ok(seen.size() >= 7, "all sorts " + str(seen.keys()))
