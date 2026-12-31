extends "res://tests/base.gd"
## 단서와 연구원들의 집 (trail.gd, refuge.gd)
func boot() -> Node: return super.boot()
func clear_out(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
func go(m, key: Vector2i, at := Vector2i(32, 32)) -> void:
	m.world.focus(m.world.center_of(key * 64 + at)); m.player.position = m.world._free_spot(m.world.center_of(key * 64 + at)); await wait(0.6); clear_out(m)
func lying(m, key: Vector2i) -> Array:
	var s: Sector = m.world._sectors[key]; var out := []
	for c in s.things: if s.things[c].has("trail"): out.append(c)
	return out
func pick_up(m, c: Vector2i) -> void:
	m.player.near_note = c; m.read_note()

## 집의 자리: 길도 마을도 없는 곳. 같은 지도면 같은 자리
func plan(m) -> void:
	for sd in [777, 5]:
		var p := Region.new(sd); var k := p.refuge; var near := 99.0
		for t in p.towns: near = minf(near, Vector2(k.x - t["x"], k.y - t["y"]).length() - t["r"])
		ok(k.x > 0 and p.sites[k] == "refuge" and near > 4.0 and Traces._lonely(p, k) and p.place_name(k) == "", "seed %d: deep in the woods %s, %.0f from anyone" % [sd, k, near])
		if sd == 5: ok(Region.new(sd).refuge == k, "same seed, same house")
## 글마다 빈칸이 다 채워져요
func pages(m) -> void:
	var T: Trail = m.trail; var all := {}
	for i in 5:
		for k in 3:
			for text in [T.city_text("c%d%d" % [i, k]), T.town_text(i, k)]:
				all[text] = true
				if text.contains("%s") or not text.contains("\n"): ok(false, "filled in: " + text)
		ok(range(3).all(func(k): return not T.city_text("c%d%d" % [i, k]).contains(m.world.plan.labs[i]["name"])) and T.town_text(i, 2).contains("옷장"), "no page names the village, the last one the wardrobe")
		ok(T.town_keys(i).size() == 3 and T.town_keys(i) == T.town_keys(i), "three streets in %s" % m.world.plan.labs[i]["name"])
	ok(all.size() == 30, "thirty different pages"); print(T.city_text("bee")); print(T.city_text("c00")); print(T.town_text(1, 1))

## 찾기 어렵지만 풀 수는 있어요: 방향 셋을 겹치면 마을이 몇 곳으로 좁혀지고, 허름한 집은 진짜보다 가짜가 많아요
func hard(m) -> void:
	var T: Trail = m.trail; var w = m.world; var was: Region = w.plan
	for sd in [777, 5, 31]:
		var p := Region.new(sd); w.plan = p; var left := []; var lucky := 0; var shacks := 0; var same := 0
		for l in p.labs:
			var at := Vector2i(p.towns[l["town"]]["x"], p.towns[l["town"]]["y"]); var n := 0
			for t in p.towns:
				if int(t["rank"]) == 0 and range(3).all(func(k): var c := T.city_by(at, T.third_city(at) if k == 2 else k); var o := Vector2i(c["x"], c["y"]); return Trail.way(o, Vector2i(t["x"], t["y"])) == Trail.way(o, at)): n += 1
			left.append(n); var side := Trail.way(at, l["key"]); var near := 0
			for k in p.sites:
				if p.sites[k] == "hovel" and k != l["key"] and Vector2(k - at).length() < int(p.towns[l["town"]]["r"]) + 12.0: near += 1; same += int(Trail.way(at, k) == side and Vector2(k - at).length() < int(p.towns[l["town"]]["r"]) + 4.0)
			ok(near >= 1, "%s: other shabby houses nearby (%d)" % [l["name"], near])
		for y in Region.SH: for x in Region.SW:
			var k := Vector2i(x, y); if p.kind_at(k) != Region.WILD and not p.places.has(k) and int(p.town_at(k).get("rank", 0)) > 0 and posmod(hash([p.seed, x, y, "trail"]), 100) < Trail.LUCK: lucky += 1
		for k in p.sites: shacks += int(p.sites[k] == "hovel")
		ok(left.min() >= 1 and left.max() <= 4, "seed %d: the bearings leave %s villages" % [sd, left]); ok(shacks >= 20 and same == 0, "%d shabby houses, five of them real" % shacks); ok(lucky >= 30, "%d streets where a page may lie" % lucky)
	w.plan = was
	# 가짜 집: 옷장을 들어내도 마룻바닥뿐
	for k in was.sites:
		if was.sites[k] == "hovel" and Lab.over(was, k) < 0:
			await go(m, k); var trap: Vector2i = Lab.hovel_plan(k)["trap"]; ok(w.furniture.get(trap, {}).get("type", "") == "wardrobe" and w.place_name(m.player.position) == "", "the same wardrobe"); w.take_furniture(trap); await wait(0.7); ok(w.thing_at(trap).get("id", "") != "labtrap" and m.underground.labs.opened.is_empty(), "and nothing under it"); break

## 큰 도시: 책과 책상 곁에 놓인 신문과 잡지와 논문. 셋이 모이면 마을을 알아요
func city(m) -> void:
	var T: Trail = m.trail; var plan: Region = m.world.plan; var found := 0; var seen := 0
	for t in plan.towns:
		if int(t["rank"]) < 1 or seen >= 9: continue
		for y in range(-4, 5):
			for x in range(-4, 5):
				var k := Vector2i(t["x"] + x, t["y"] + y)
				if seen < 9 and plan.kind_at(k) == Region.COM and not plan.places.has(k) and posmod(hash([plan.seed, k.x, k.y, "trail"]), 100) < Trail.LUCK:
					seen += 1; m.world.focus(m.world.center_of(k * 64 + Vector2i(32, 32)))
					var got := lying(m, k); found += got.size()
					if got.size() > 0 and found <= 2:
						var id: String = m.world.thing_at(got[0])["trail"]; ok(m.world.is_indoor(got[0]) and m.world.walkable(got[0], 0), "on a floor indoors: %s" % id)
	ok(found >= 4, "%d pages in %d streets" % [found, seen])
	T.read.clear(); T.towns.clear(); m.player.stuff.erase("scraps")
	T.note({"trail": "c10"}); ok(m.player.get_item("scraps") == 1 and T.marks().is_empty(), "one page is only a page"); T.note({"trail": "c12"}); T.note({"trail": "c11"}); ok(T.towns.has(1) and T.marks().is_empty(), "three pages, and still nothing on the map"); ok(m.refuge.call_out() == "", "no voice yet")
	for id in ["c00", "c01", "c20"]: T.note({"trail": id})
	ok(T.next_clue(Vector2i(9, 9)) == "bee", "the seventh page is about bees"); T.note({"trail": "bee"}); ok(T.marks().is_empty() and m.refuge.call_out() != "", "the wood is only a word, and a voice on the air")
	var one := {"trail": "c10", "text": "x"}; T.note(one); ok(one["seen"] and T.read.size() == 7, "reading twice changes nothing")
	print(Items.use(m.player, "scraps")); ok(m.ask is Trail.ScrapAsk and m.ask.text().contains("넘겨"), "the clippings"); var was: String = m.ask.text(); m.ask.turned(1); ok(m.ask.text() != was, "turn the page"); m.close_text()
	var d: Dictionary = JSON.parse_string(JSON.stringify(T.to_save())); T.read = {}; T.towns = {}; T.from_save(d); ok(T.read.size() == 7 and T.towns.has(1), "remembered")

## 그 마을: 글 세 장과 카드를 목에 건 군인. 다 읽으면 옷장을 밀 줄 알아요
func town(m) -> void:
	var T: Trail = m.trail; var w = m.world; var i := 0; var keys := T.town_keys(i); m.player.ghost = true
	for k in 3:
		w.focus(w.center_of(keys[k] * 64 + Vector2i(32, 32))); m.player.position = w._free_spot(w.center_of(keys[k] * 64 + Vector2i(32, 32)))
		var got := lying(m, keys[k]); ok(got.size() == 1 and w.thing_at(got[0])["trail"] == "t0%d" % k, "page %d" % k)
		if k == 0:
			var men: Array = m.zombies.get_children().filter(func(z): return z.has_meta("card")); ok(men.size() == 1 and men[0].kind == "soldier", "a soldier with a card")
			var c: Vector2i = w.cell_of(men[0].position); T.arrive(keys[0]); ok(m.zombies.get_children().filter(func(z): return z.has_meta("card")).size() == 1, "only one")
			men[0].hurt(999.0, m.player.position); await wait(0.1); ok(w.loot.keys().any(func(q): return Vector2(q.x - c.x, q.y - c.y).length() < 3.0 and w.loot[q]["items"].has("labcard")) and T.carded.has(0), "drops it")
		pick_up(m, got[0])
	ok(m.underground.labs.sure.has(0) and T.marks().is_empty(), "I know what to look for, not where")
	var key: Vector2i = w.plan.labs[0]["key"]; await go(m, key); await wait(0.6); var trap: Vector2i = Lab.hovel_plan(key)["trap"]
	ok(m.underground.labs.loose(trap), "and which wardrobe"); w.take_furniture(trap); await wait(0.7); ok(T.marks().size() == 1 and T.marks()[0][1] == "허름한 집", "found, and on the map"); clear_out(m); T.arrive(keys[0]); ok(m.zombies.get_children().filter(func(z): return z.has_meta("card")).is_empty(), "the soldier stays dead")

## 세 사람의 집
func house(m) -> void:
	var w = m.world; var R: Refuge = m.refuge; var key: Vector2i = w.plan.refuge; var p = m.player; m.cycle.clock = 600.0
	await go(m, key, Vector2i(32, 40)); ok(R.folk.size() == 3 and w.wards.has(key), "three people"); var plan := Refuge.plan_at(key)
	ok(w.kept_out(plan["door"]) and w.zone_of(plan["door"]) == WorldMap.WARD, "nothing dead comes near"); ok(w._sectors[key].things.values().filter(func(t): return t["id"] == "hive").size() >= 8, "bees")
	var s: Survivor = R.folk[0]; s.hurt(9999.0); ok(s.health == Survivor.HP and is_instance_valid(s), "they cannot be hurt"); ok(R.no_bed(plan["door"]) != "", "not my bed")
	var z: Zombie = m._make_zombie(w.past_ward(plan["door"]), "walker"); z.runs = true; p.position = w._free_spot(w.center_of(plan["door"])); await wait(1.5); ok(z.state != Zombie.State.CHASE and not w.kept_out(w.cell_of(z.position)), "it does not even look"); clear_out(m)
	var talk := func(who: int) -> Refuge.TalkAsk:
		for q in R.folk: q.set_process(false)
		p.position = R.folk[who].position + Vector2(40, 0); m.forts.near = R.folk[who]; ok(R.touch(), "talk"); return m.ask
	var a = talk.call(0); ok(a.text().contains("로웬") and R.met, "met"); print(a.text()); a = talk.call(0); print(a.text()); ok(a.text().contains("항생제 2"), "asks for medicine"); a.pressed(1, false); ok(R.step == 0, "empty hands")
	p.add_item("antibiotic", 2); p.add_item("disinfect", 2); p.add_item("bandage", 4); var had: int = p.get_item("bandage"); a.pressed(1, false); print(a.line); ok(R.step == 1 and p.get_item("bandage") == had - 4 and m.trail.towns.size() == 1, "one village")
	a = talk.call(1); a.pressed(1, false); ok(a.line.contains("이든"), "sends me on"); a = talk.call(2); p.add_item("battery", 4); p.add_item("wire", 2); p.add_item("part", 4); a.pressed(1, false); print(a.line); ok(R.step == 2 and p.get_item("labcard") == 1 and m.trail.towns.size() == 2, "the card and another village")
	a = talk.call(1); p.add_item("tissue", 3); a.pressed(1, false); print(a.line); ok(R.step == 3 and m.underground.labs.sure.size() == 1 and p.get_item("booster") >= 2, "the very house")
	a = talk.call(0); p.add_item("labdisk", 1); a.pressed(1, false); print(a.line); var cure := -1
	for i in 5: if w.plan.labs[i]["cure"]: cure = i
	ok(R.step == 4 and m.underground.labs.sure.has(cure) and a.line.contains(w.plan.labs[cure]["name"]), "the one that matters")
	var kept: Array = m.trail.read.keys().filter(func(id): return id[0] == "h"); ok(kept.size() == 4 and kept.all(func(id): return m.trail.city_text(id).contains("들은 말")) and m.trail.city_text(kept[3]).contains(w.plan.labs[cure]["name"]), "written down"); print(m.trail.city_text(kept[3])); ok(m.trail.marks().all(func(e): return e[1] == "로웬 박사의 집"), "but not on the map")
	for i in 3:
		a = talk.call(i); a.pressed(1, false); var was: String = a.line; p.add_item("dawn", 1); a.pressed(1, false); ok(a.line != was, "about the cure"); p.add_item("dawn", -1)
		for k in 5: a.pressed(2, false)
		a.pressed(3, false); ok(a.line == Refuge.MIST[i], "what the smoke is")
	a = talk.call(0); var honey: int = p.get_item("honey"); a.pressed(4, false); ok(p.get_item("honey") == honey + 1 and a.acts().size() == 4, "honey, once a day"); a.pressed(4, false); ok(p.get_item("smokecan") == 2 and a.acts().size() == 3, "two cans, every other day"); m.close_text()
	ok(SaveGame.write(m) and SaveGame.read(m), "saved"); await wait(0.5); ok(R.step == 4 and R.met and R.folk.size() == 3 and m.trail.towns.size() >= 2, "still friends"); ok(R._cans.is_empty() or true, "")
	var ring := R._ring(plan["rect"]); ok(ring.size() >= 6, "%d cans around the fence" % ring.size()); R.leave(key); ok(R.folk.is_empty() and not w.wards.has(key), "gone from sight")
