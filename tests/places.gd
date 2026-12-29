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
	elif part == "shops": shops()
	elif part == "loot": loot()
	elif part == "layouts": layouts()
	elif part.begins_with("themes"): themes([777, 12][int(part.trim_prefix("themes"))])
	elif part.begins_with("streets"): streets([777, 12][int(part.trim_prefix("streets"))])
	elif part.begins_with("park"): park([777, 12, 2024][int(part.trim_prefix("park"))])
	elif part.begins_with("plants"): plants([777, 12][int(part.trim_prefix("plants"))])
	elif part.begins_with("univ"): univ(int(part.trim_prefix("univ")))
	else: build(int(part.trim_prefix("build")))
	print("DONE FAILS ", fails)
	quit(fails)
func plans() -> void:
	for sd in [777, 12, 99]:
		var p := Region.new(sd); var n := {}
		for k in p.places: n[p.places[k]] = n.get(p.places[k], 0) + 1
		print(sd, " ", n)
		var missing: Array = Places.LIST.keys().filter(func(id): return not n.has(id))
		for t in p.towns:
			if t["start"]: missing.erase("hanokyard" if Themes.of(t) == "hanok" else Themes.MARK.get(Themes.of(t), ""))      # 시작하는 마을에는 명물 구역이 없어요
		for t in p.towns: if Villages.LIST.has(t["name"]) and p.ash_at(Vector2i(t["x"], t["y"])) > 0: missing.erase(Villages.id_of(t["name"]))      # 불탄 마을에는 한복판이 없어요
		ok(missing.is_empty() or missing == ["lodge"], "seed %d missing %s" % [sd, missing])
		var q := Region.new(sd); ok(q.places == p.places, "same seed same places")
		var near := {}
		for k in p.places:
			if p.town_at(k).get("start", false): near[p.places[k]] = true
		ok(near.has("school") and near.has("police") and near.has("fire"), "start town has %s" % [near.keys()])
	# 표에 빠진 것이 없는지
	for t in Buildings.TYPES:
		for r in Buildings.TYPES[t]["rooms"] + Buildings.TYPES[t].get("upper", []) + Buildings.TYPES[t].get("suite", []): if not (Buildings.ROOMS.has(r) or Interiors.FIT.has(r)): ok(false, "room " + r)
	for r in Buildings.ROOMS:
		for f in Buildings.ROOMS[r]: if not Buildings.FURNITURE.has(f): ok(false, "furniture " + f)
	for f in Buildings.FURNITURE: if not (Art.ready() and (Art.has("f_%s/0" % f) or Art.has("m_%s_0/0" % f)) or IsoView.FURN_ART.has(f) or f == "mpart"): ok(false, "art " + f)
	for t in Interiors.PLANS:
		for pl in Interiors.PLANS[t]:
			for r in [pl["hall"]] + pl["rooms"]: if not (Interiors.FIT.has(r) or Buildings.ROOMS.has(r)) or not Interiors.ROOM_LOOK.has(r): ok(false, "plan room " + r)
	for r in Interiors.FIT:
		for op in Interiors.FIT[r]:
			for a in op.slice(1):
				for f in (a if a is Array else [a]):
					if f is String and not f in ["N", "E", "S", "W"] and not Buildings.FURNITURE.has(f): ok(false, "fit furniture " + f)
	for l in Interiors.ROOM_LOOK.values() + Interiors.BASE_LOOK.values(): if not Interiors.LOOKS.has(l): ok(false, "look " + l)
	for l in Interiors.LOOKS.values(): if Art.ready() and not (Art.has(l["floor"]) and (l["wall"] == "" or Art.has("in_%s_0" % l["wall"]))): ok(false, "look art " + l["wall"])
	for t in Buildings.TENANTS:
		if t != "clinic" and not Buildings.TYPES.has(t): ok(false, "tenant " + t)
		for r in Buildings.TENANTS[t]: if not (Buildings.ROOMS.has(r) or Interiors.FIT.has(r)): ok(false, "tenant room " + r)
	ok(true, "tables checked")
## 대학병원: 구역 넷이 한 울타리, 건물 다섯이 안에서 이어져 있고, 신생아 병동이 커요
func univ(sd: int) -> void:
	var p := Region.new([777, 12, 99][sd]); var key: Vector2i = p.places.find_key("univ_a"); var world := {}; var all: Array = []; var slow := 0; var parts := {}
	for id in Places.CAMPUS:
		var k: Vector2i = key + Places.CAMPUS[id]; ok(p.places.get(k, "") == id and p.places.values().count(id) == 1, id + " in its place, only once"); ok(int(p.town_at(k).get("rank", -1)) == 3, "in the biggest city")
		var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, k); slow = maxi(slow, Time.get_ticks_msec() - t0); parts[id] = s
		for y in 64: for x in 64: world[Vector2i(s.ox + x, s.oy + y)] = s.tile_at(Vector2i(s.ox + x, s.oy + y))
		for b in s.buildings: all.append([b, s])
	ok(slow < 900, "each part in %d ms" % slow); var big: Array = all.filter(func(e): return String(e[0]["type"]).begins_with("uni")); ok(big.size() == 5, "five buildings: %s" % [big.map(func(e): return e[0]["type"])]); var area := 0
	for e in big: area += int(e[0]["w"]) * int(e[0]["h"]) * int(e[0]["roof"])
	ok(area > 30000, "enormous: %d cells of floor" % area)
	# 바깥으로 안 나가고 본관에서 신생아센터까지
	var inside := {}
	for e in all: var r := Buildings.rect_of(e[0]); for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if "fod^v".contains(world[Vector2i(x, y)]): inside[Vector2i(x, y)] = e[0]["type"]
	var first: Vector2i = inside.find_key("unimain"); var seen := {first: true}; var queue: Array = [first]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: if inside.has(c + d) and not seen.has(c + d): seen[c + d] = true; queue.append(c + d)
	var met := {}; for c in seen: met[inside[c]] = true
	ok(["unimain", "uniward", "unicancer", "unier", "unibirth"].all(func(t): return met.has(t)), "all joined indoors: %s" % [met.keys()]); var lost := inside.keys().filter(func(c): return inside[c] != "convenience" and not seen.has(c)); ok(lost.is_empty(), "every room can be reached (%d of %d left out)" % [lost.size(), inside.size()])
	# 안쪽에는 도로가 없어요
	var lanes := 0; var rim := 0
	for i in range(4, 60): lanes += int(parts["univ_b"].paving[i * 64 + 1] == Sector.YELLOW_Y) + int(parts["univ_c"].paving[64 + i] == Sector.YELLOW_X) + int(parts["univ_d"].paving[i * 64 + 1] == Sector.YELLOW_Y) + int(parts["univ_d"].paving[64 + i] == Sector.YELLOW_X); rim += int(parts["univ_a"].paving[i * 64 + 1] == Sector.YELLOW_Y)
	ok(lanes == 0 and rim > 40, "no road through the middle, only around it (%d, %d)" % [lanes, rim])
	# 층마다
	for e in big:
		var b: Dictionary = e[0]; var worst := 0; var beds := {}
		for k in range(1, int(b["roof"])):
			var tmp := Sector.new(e[1].key); tmp.tier = e[1].tier; var rng := RandomNumberGenerator.new(); rng.seed = k; var t0 := Time.get_ticks_msec(); var copy := b.duplicate(true); Buildings.plan_floor(tmp, rng, copy, k); worst = maxi(worst, Time.get_ticks_msec() - t0)
			for c in tmp.furniture: if Infants.BEDS.has(tmp.furniture[c]["type"]): beds[k] = beds.get(k, 0) + 1
			ok(Buildings._all_reachable(tmp, Buildings.rect_of(b)), "%s floor %d" % [b["type"], k + 1]) if k < 4 else null
		print(b["type"], " floors ", b["roof"], " slowest ", worst, "ms, beds ", beds); ok(worst < 400, "%s floors are quick enough (%d ms)" % [b["type"], worst])
		if b["type"] == "unibirth": ok(beds.get(2, 0) > 60 and beds.get(3, 0) > 60, "a big ward for newborns: %s" % beds)
		else: ok(beds.is_empty(), "no newborns here")
## 업종마다 제 건물이 정말로 지어지는지, 안에 그 업종다운 물건이 있는지
func shops() -> void:
	const MARK := {"hospital": "curtainbed", "school": "schooldesk", "bookstore": "bookisland", "convenience": "gondola", "academy": "schooldesk", "restaurant": "dinetable",
		"department": "bagshelf", "mall": "register", "karaoke": "singscreen", "pcbang": "gamepc", "bar": "beerbar", "hostess": "vipsofa", "motel": "hotelbed", "hotel": "hotelbed", "cafe": "coffeebar"}
	# 도시마다 상업 구역 몇 곳에서 종류를 세어 봐요.
	var p := Region.new(777); var seen := {}; var looked := 0
	for key in p.places:
		if p.places[key] in ["hospital", "department", "hotel", "nightlife", "school"] and looked < 24:
			looked += 1
			for b in Sector.generate(p, key).buildings: seen[b["type"]] = seen.get(b["type"], 0) + 1
	for i in range(p.kind.size()):
		var key := Vector2i(i % Region.SW, i / Region.SW)
		if looked >= 60: break
		if p.kind[i] != Region.COM or p.places.has(key) or i % 7 != 0: continue
		looked += 1
		for b in Sector.generate(p, key).buildings: seen[b["type"]] = seen.get(b["type"], 0) + 1
	print(seen)
	var looks := {}
	for t: String in MARK:
		ok(seen.get(t, 0) > 0, "%s is built in towns (%d)" % [t, seen.get(t, 0)])
		var look: String = Art.facade(t, 0); ok(not looks.has(look), "%s looks different (%s)" % [t, look]); looks[look] = true
		if Art.ready(): ok(Art.signs(t) > 0, t + " has a sign")
		# 혼자 세워 보고 1층과 2층에 그 물건이 있는지, 계단에서 모든 방에 갈 수 있는지 봐요.
		var hits := 0; var bad := 0
		for n in 8:
			var rng := RandomNumberGenerator.new(); rng.seed = n * 31 + 7
			var s := Sector.new(Vector2i(40, 40)); s.fill_rect(Rect2i(s.ox, s.oy, 64, 64), ".")
			var r := Rect2i(s.ox + 10, s.oy + 10, 13 + n % 3 * 4, 11 + n % 2 * 4)
			Buildings.build(s, rng, r, t, 3)
			var b: Dictionary = s.buildings[0]
			for k in 2:
				if k == 1: s.furniture.clear(); Buildings.plan_floor(s, rng, b, 1)
				if not Buildings._all_reachable(s, r): bad += 1
				for f in s.furniture.values(): if f["type"] == MARK[t]: hits += 1
		ok(hits >= 4 and bad == 0, "%s has %d %s, blocked %d" % [t, hits, MARK[t], bad])
## 뒤져서 나오는 양: 하루에 음식 2.7개쯤 먹어요. 가구가 늘거나 표가 바뀌어도 너무 넉넉하거나 굶지 않게 지켜봐요
func loot() -> void:
	var p := Region.new(777)
	var count := func(kind: int, pct: int, side := 0) -> Dictionary:      # side: -1은 시작한 곳에서 가까운 구역만, 1은 먼 구역만
		Difficulty.loot_pct = pct
		var sum := {"n": 0, "full": 0}; var all := range(p.kind.size()).filter(func(i): return p.kind[i] == kind)
		var off := func(i: int) -> float: return Vector2(Vector2i(i % Region.SW, i / Region.SW) - p.start_key).length()
		if side != 0: all.sort_custom(func(a, b): return off.call(a) * side > off.call(b) * side); all = all.slice(0, 24)
		for j in 24:      # 지도 한쪽이 아니라 온 도시에서 고르게
			var i: int = all[j * all.size() / 24]
			for f in Sector.generate(p, Vector2i(i % Region.SW, i / Region.SW)).furniture.values():
				if Buildings.FURNITURE[f["type"]]["loot"] == "": continue
				sum["n"] += 1; sum["full"] += int(not f["items"].is_empty())
				for k in f["items"]: sum[k] = sum.get(k, 0) + f["items"][k]
		for k in sum: if k != "n": sum[k] = sum[k] * 100.0 / sum["n"]
		return sum
	var res: Dictionary = count.call(Region.RES, 100); var com: Dictionary = count.call(Region.COM, 100); var down: Dictionary = count.call(Region.DOWN, 100)
	for e in [["homes", res, 8.0, 24.0], ["shops", com, 10.0, 24.0], ["downtown", down, 4.0, 16.0]]:
		ok(e[1].get("food", 0.0) >= e[2] and e[1].get("food", 0.0) <= e[3], "%s: %.1f food in 100 searches" % [e[0], e[1].get("food", 0.0)])
	ok(com["money"] > 70.0 and com["money"] < 200.0 and down["money"] < 230.0, "money in 100 searches: shops %.0f, downtown %.0f" % [com["money"], down["money"]])
	ok(down.get("ammo:9mm", 0.0) < 14.0, "9mm in 100 searches downtown: %.1f" % down.get("ammo:9mm", 0.0))
	var near: Dictionary = count.call(Region.RES, 100, -1); var far: Dictionary = count.call(Region.RES, 100, 1)
	ok(near["full"] > 25.0 and far["full"] > near["full"] + 5.0, "far places are less looted (%d%% < %d%%)" % [near["full"], far["full"]])
	var poor: Dictionary = count.call(Region.COM, 50); var rich: Dictionary = count.call(Region.COM, 200)
	ok(poor["food"] < com["food"] * 0.75 and rich["food"] > com["food"] and poor["full"] < com["full"] * 0.6 and rich["full"] > com["full"] * 1.2, "loot setting works (food %.1f, %.1f, %.1f, full %d%%, %d%%, %d%%)" % [poor["food"], com["food"], rich["food"], poor["full"], com["full"], rich["full"]])
	Difficulty.loot_pct = 100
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
		var rides: int = s.things.values().filter(func(o): return o.has("m")).size()      # 놀이동산에는 건물 없이 놀이기구만 있는 구역도 있어요
		ok(not s.buildings.is_empty() or p.ports.has(key) and id != "air_term" or id.get_slice("_", 0) in ["kick", "hoop", "rink"] and s.vehicles.size() >= 6 or id.begins_with("race_") or id.begins_with("park_") and rides >= 8 or s.things.values().filter(func(o): return o["id"] == "bowl").size() > 150 or id in ["ball_4", "ball_8", "land_a", "redbridge_a", "redbridge_b", "stad_c", "stad_d", "refi_a", "refi_b", "refi_c", "refi_e", "refi_f", "refi_h"], "%s has %d buildings, %d furniture, %d vehicles" % [id, s.buildings.size(), s.furniture.size(), s.vehicles.size()])
		var bad := 0
		# 문 안쪽에 기대어 둔 더미는 뜯고 들어갈 수 있으니까 바닥으로 쳐요
		for c in s.things: if s.tile_at(c) == "J" and s.things[c]["under"] == "f": s.set_tile(c, "f")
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
## 층마다 벽이 다르고, 어디로든 갈 수 있고, 집의 방은 문으로 닫혀 있는지
func layouts() -> void:
	for type in ["house", "karaoke", "hostess", "bbq", "restaurant", "bar", "mall", "office", "hospital", "motel", "hotel", "apt_brick", "academy", "police"]:
		var same := 0; var cut := 0; var thick := 0; var open := 0; var first := {}
		for size: Vector2i in [Vector2i(11, 13), Vector2i(14, 11), Vector2i(22, 16), Vector2i(34, 13)]:
			if type == "house" and size.x > 16: continue
			for n in 3:
				var s := Sector.new(Vector2i(40 + n, 40)); s.fill_rect(Rect2i(s.ox, s.oy, 64, 64), "."); s.stamp_solid()
				var rng := RandomNumberGenerator.new(); rng.seed = size.x * 100 + size.y + n
				var r := Rect2i(s.ox + 6 + n, s.oy + 7, size.x, size.y); Buildings.build(s, rng, r, type, 2 if type == "house" else 4)
				var b: Dictionary = s.buildings[0]; var before := PackedByteArray()
				for k in int(b["roof"]):
					if k > 0: s.furniture.clear(); Buildings.plan_floor(s, rng, b, k)
					var walls := s.edge.duplicate()
					for i in walls.size(): walls[i] = walls[i] & 5
					same += int(walls == before); before = walls
					if k == 0 and n == 0: first[size] = walls
					cut += int(not Buildings._all_reachable(s, r))
					for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): thick += int(s.tile_at(Vector2i(x, y)) == "w")
					if type != "house": continue
					# 침실과 욕실에는 트인 틈이 없어요: 드나드는 자리는 모두 문이에요
					for q in b["rooms"][str(k)]:
						if not q[4] in ["bedroom", "bath"]: continue
						var room := Rect2i(q[0], q[1], q[2], q[3])
						for y in range(room.position.y, room.end.y): for x in range(room.position.x, room.end.x):
							var c := Vector2i(x, y)
							for d in 4: if not room.has_point(c + WorldMap.DIRS[d]) and r.has_point(c + WorldMap.DIRS[d]) and s.edge[(y - s.oy) * 64 + x - s.ox] & (17 << d) == 0 and s.edge[(y - s.oy + WorldMap.DIRS[d].y) * 64 + x - s.ox + WorldMap.DIRS[d].x] & (16 << (d ^ 1)) == 0: open += 1
		ok(same == 0 and cut == 0 and thick == 0 and open == 0, "%s: same as the floor below %d, cut off %d, thick walls %d, gaps %d" % [type, same, cut, thick, open])
## 놀이동산의 성: 네 성문으로 들어와 본성에 들어가고, 옥상을 거닐 수 있고, 옥좌가 있는지
func keep(s: Sector) -> void:
	var b: Dictionary = s.buildings.filter(func(x): return x["type"] == "castle")[0]; var r := Buildings.rect_of(b); var o := Vector2i(s.ox, s.oy)
	ok(r.get_area() > 700 and int(b["roof"]) == 5 and int(b.get("cap", 0)) > 600, "a huge castle: %d cells, %d floors, %d px more on top" % [r.get_area(), b["roof"], b.get("cap", 0)])
	var seen := {o + Vector2i(32, 0): true}; var q: Array = seen.keys()
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in WorldMap.DIRS: if not seen.has(c + d) and ".,:o".contains(s.tile_at(c + d)) and s.tile_at(c + d) != "": seen[c + d] = true; q.append(c + d)
	ok([Vector2i(32, 63), Vector2i(0, 32), Vector2i(63, 32)].all(func(e): return seen.has(o + e)), "in at one gate and out at every other")
	ok([Vector2i(16, 21), Vector2i(17, 21), Vector2i(0, 10), Vector2i(33, 10)].all(func(e): return seen.has(r.position + e)), "every door can be walked up to")
	var on := {}; q = [Buildings.stair_up(b, 4)]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		if on.has(c) or not r.has_point(c) or s.tops.get(c, {}).get("id", "") in ["mach", "part"]: continue
		on[c] = true
		for d in WorldMap.DIRS: q.append(c + d)
	var free := r.get_area() - s.tops.values().filter(func(t): return t["id"] in ["mach", "part"]).size()
	ok(on.size() == free and free > 150, "all of the open roof is one terrace: %d of %d cells" % [on.size(), free])
	ok(s.loot.keys().all(func(k): return k.z != 5 or not r.has_point(Vector2i(k.x, k.y)) or on.has(Vector2i(k.x, k.y))), "no crate under a spire")
	ok(s.furniture.values().any(func(f): return f["type"] == "throne"), "a throne inside")


## 도시의 성격: 큰 도시마다 다르고, 명물이 다 서 있고, 벽 그림이 있고, 걸어 다닐 수 있는지
func themes(sd: int) -> void:
	Art.ready(); var p := Region.new(sd); var seen := {}; var big := 0
	for t in p.towns:
		if int(t["rank"]) >= 2: big += 1; seen[Themes.of(t)] = true
	ok(seen.size() == big and big >= 9, "big cities %d, all different %d" % [big, seen.size()])
	ok(p.towns[-1]["name"] == "포그헤이븐" and p.places.values().has("redbridge_a"), "harbor city with its bridge")
	for id in Park.LANDS: ok(p.places.values().has("park_" + id), "park land " + id)
	var faces := {}; var spots := {}
	for k in p.places:
		var id: String = p.places[k]
		if Themes.LAYOUTS.has(id) or id.begins_with("redbridge") or id == "chinatown" or id in Themes.ROW.values():
			var s := Sector.generate(p, k); var want := 0; var got := 0; var cut := 0; var over := 0
			for op in Themes.LAYOUTS.get(id, []): want += int(op[0] in ["m", "over"])
			for c in s.things:
				if s.things[c].has("m"): got += 1; if not Themes.TURN.has(s.things[c]["m"]) and int(s.things[c]["rot"]) == 1 or not Art.has("m_%s_0/0" % s.things[c]["m"]): ok(false, "no art " + s.things[c]["m"])
				if s.things[c]["id"] == "machover":
					over += 1
					if s.tile_at(c) == "J" or not s.things[c].has("m") and s.things.get(Vector2i(s.things[c]["of"][0], s.things[c]["of"][1]), {}).get("m", "") == "": cut += 1; print("broken ", c, s.things[c])
			for b in s.buildings:
				var piled := false      # 안에서 문을 가구로 막은 "마지막 집"은 본디 막혀 있어요 (traces.gd)
				for y in b["h"]: for x in b["w"]: piled = piled or s.tile_at(Vector2i(b["x"] + x, b["y"] + y)) == "J"
				if not piled and not Buildings._all_reachable(s, Buildings.rect_of(b)): cut += 1; print("cut off ", b["type"], " ", Buildings.rect_of(b))
				faces[b.get("face", "")] = true
			if id == "chinatown": want = 8; got = over / 4
			ok(got >= want and cut == 0, "%s %s: landmarks %d of %d, blocked %d" % [id, k, got, want, cut])
			if id == "land_e": keep(s)
			# 저장했다가 불러와도 같은 겉모습
			if id in ["fortress", "strip", "land_e"]:
				var rows: Array = []
				for y in 64: rows.append("".join(s.tiles.slice(y * 64, y * 64 + 64)))
				for c in s.things: s.things[c]["x"] = c.x; s.things[c]["y"] = c.y
				var q := Sector.from_snapshot(k, JSON.parse_string(JSON.stringify({"kind": s.kind, "tier": s.tier, "rows": rows, "buildings": s.buildings, "furniture": [], "loot": [], "facilities": [], "traps": [], "bhp": [], "under": [], "broken": [], "things": s.things.values()})))
				ok(q.buildings.map(func(b): return [b.get("face", ""), b.get("th", ""), b.get("pit", false), b.get("st", false)]) == s.buildings.map(func(b): return [b.get("face", ""), b.get("th", ""), b.get("pit", false), b.get("st", false)]) and q.things.size() == s.things.size(), id + " keeps its looks")
	for f in Themes.FACE.values(): for all in f.values(): for one in all: if one != "" and not Art.has("fac_%s_u_0_0" % one): ok(false, "no wall art " + one)
	for one in Themes.SIGN.values(): ok(Art.signs(one) > 0, "signs " + one)
	for i in Region.TOWN_NAMES.size(): if not Art.has("welcome_%d" % i): ok(false, "no board %d" % i)
	# 이웃한 도시 구역의 길이 막히지 않았는지: 성문과 패루 밑으로 지나갈 수 있어요
	for k in p.places: if p.places[k] == "fortress":
		var s := Sector.generate(p, k); var free := 0
		for x in range(27, 27 + Themes.SIZE["citygate"][0]): free += int(s.tile_at(Vector2i(s.ox + x, s.oy + 34)) != "J")
		ok(free == 3, "gate is open %d" % free); break
## 길거리: 도시마다 길의 모습이 다르고, 그림이 다 있고, 가로등과 신호등이 서 있고, 길거리의 물건이 문을 막지 않는지
func streets(sd: int) -> void:
	Art.ready(); var p := Region.new(sd); var looks := {}; var towns := 0; var gone := {}
	for id in Streets.LOOK.keys().map(func(k): return [k, ""]) + Streets.TOWN.keys().map(func(n): return [Themes.TOWN[n], n]):
		var l := Streets.look(id[0], id[1]); var want: Array = [l["walk"]]
		if l.get("road", "") != "": want.append(l["road"])
		for r in l["roof"]: want.append(r[0])
		for d in 4: want.append("s_lamp_%s/%d" % [l["lamp"], d]); want.append("s_sig_stop/%d" % d); if l.has("sig"): want.append("s_sig_%s/%d" % [l["sig"], d])
		for one in l["things"] + l.get("mid", []).filter(func(e): return e != "k"):
			for d in ([0, 1] if one in Streets.CLASSIC else [2, 3]): want.append(("s_%s%d/0" if one in Streets.CLASSIC else "s_st_%s/%d") % [one, d])
		for one in l.get("hang", []) + l.get("big", []).map(func(e): return e[0]): want.append("m_%s_0/0" % one)
		for w in want: if not Art.has(w): gone[w] = true
	ok(gone.is_empty(), "every picture exists %s" % [gone.keys()])
	for t in p.towns:
		if int(t["rank"]) < 1: continue
		towns += 1; var l := Streets.look(Themes.of(t), t["name"]); var c := Vector2i(int(t["x"]), int(t["y"])); var n := 0; var lamps := 0; var sigs := 0; var shut := 0; var all := 0; var things := 0
		looks[str([l["walk"], l.get("road", ""), l.get("wt", ""), l.get("rt", ""), l["lamp"], l.get("ave", ""), l.get("inner", ""), l["roof"]])] = t["name"]
		var spots: Array = []
		for y in range(-8, 9): for x in range(-8, 9): if not p.places.has(c + Vector2i(x, y)) and p.dense_at(c + Vector2i(x, y)) > 0 and p.town_at(c + Vector2i(x, y)) == t and not p.is_wet(c + Vector2i(x, y)) and p.ash_at(c + Vector2i(x, y)) == 0: spots.append(c + Vector2i(x, y))
		for i in mini(8, spots.size()):
			var s := Sector.generate(p, spots[i * spots.size() / mini(8, spots.size())]); var o := Vector2i(s.ox, s.oy); n += 1
			# 두 번 걸어 봐요: 있는 그대로, 그리고 길거리의 물건이 없다고 치고. 물건 때문에만 못 가는 문이 있으면 안 돼요 (바리케이드는 원래 막는 것)
			var reach: Array[Dictionary] = [{}, {}]
			for free in 2:
				var on := reach[free]; var q: Array[Vector2i] = [o + Vector2i(1, 1)]
				while not q.is_empty():
					var a: Vector2i = q.pop_back()
					if on.has(a) or not Rect2i(o, Vector2i(64, 64)).has_point(a): continue
					var tile := s.tile_at(a); var mine: bool = "lkxt~".contains(tile) or tile == "J" and (s.things.get(a, {}).has("m") or s.things.get(a, {}).get("id", "") == "part")
					if not ".,:".contains(tile) and not (free == 1 and mine): continue
					on[a] = true
					for d in WorldMap.DIRS: q.append(a + d)
			for j in s.tiles.size():
				var a := o + Vector2i(j & 63, j >> 6)
				if s.tiles[j] == "l": lamps += 1; sigs += int(Streets.corner(a, true) >= 0)
				things += int(s.tiles[j] == "x")
			for b in s.buildings:
				var way := [false, false]; var doors := false
				for y in b["h"]: for x in b["w"]:
					var a := Vector2i(b["x"] + x, b["y"] + y)
					if not s.tile_at(a) in ["d", "o"]: continue
					doors = true
					for d in WorldMap.DIRS: for free in 2: way[free] = way[free] or reach[free].has(a + d)
				all += int(doors); shut += int(doors and way[1] and not way[0])
		ok(n > 0 and lamps >= n * 10 and sigs >= n * 3 and things > n * 4 and shut == 0, "%s: %d blocks, lamps %d, signals %d, things %d, shut doors %d of %d" % [t["name"], n, lamps, sigs, things, shut, all])
	ok(looks.size() == towns, "every town has its own streets: %d of %d" % [looks.size(), towns])


## 공장: 큰 단지가 빠짐없이 있고, 어디든 걸어서 닿고, 기계와 벨트와 지게차와 창고가 있는지
func plants(sd: int) -> void:
	var p := Region.new(sd); var kinds := {}; var belts := 0; var lifts := 0
	for parts: Dictionary in [Plants.REFINERY, Plants.CHIPS, Plants.STEEL, Plants.AUTO, Plants.POWER]:
		var ids: Array = parts.keys(); var first = p.places.find_key(ids[0]); var gone := 0; var cut := 0; var big := 0
		for id: String in ids:
			if first == null or p.places.get(first + parts[id], "") != id: gone += 1; continue
			var s := Sector.generate(p, first + parts[id])
			for b in s.buildings: cut += int(not Buildings._all_reachable(s, Buildings.rect_of(b)))
			for c in s.things: big += int(s.things[c].has("m"))
			for c in s.furniture: big += int(Plants.has(s.furniture[c]["type"]))
		ok(gone == 0 and cut == 0 and big >= 20, "%s: parts missing %d, cut off %d, big machines %d" % [ids[0], gone, cut, big])
	var spots: Array = p.places.keys().filter(func(k): return p.places[k] == "factory"); var bad := 0; var plain := 0
	for i in mini(spots.size(), 24):
		var s := Sector.generate(p, spots[i]); var b: Dictionary = {}
		for one in s.buildings:
			bad += int(not Buildings._all_reachable(s, Buildings.rect_of(one)))
			if Plants.WORKS.has(one["type"]) and (b.is_empty() or one["w"] * one["h"] > b["w"] * b["h"]): b = one
		if b.is_empty(): plain += 1; continue
		kinds[b["type"]] = kinds.get(b["type"], 0) + 1
		var rooms: Array = b["rooms"]["0"].map(func(r): return r[4]); var mach := 0
		for c in s.furniture:
			var f: Dictionary = s.furniture[c]; var root := Plants.root(c, f)
			if f["type"] == "mpart" and not Plants.has(s.furniture.get(root, {}).get("type", "")): bad += 1
			mach += int(Plants.has(f["type"])); belts += int(String(f["type"]).begins_with("conv")); lifts += int(String(f["type"]).begins_with("forklift"))
		plain += int(not ("linehall" in rooms and "goodstore" in rooms and mach >= 10))
	ok(bad == 0, "cut off or broken machines %d" % bad)
	ok(plain == 0, "factories without a hall, a store and machines: %d" % plain)
	ok(kinds.size() >= 6 and belts > 40 and lifts > 10, "%d kinds %s, belts %d, forklifts %d" % [kinds.size(), kinds, belts, lifts])


## 놀이동산: 도시의 4분의 1이고, 정문에서 어디든 걸어갈 수 있고, 적어 둔 놀이기구가 다 서 있는지
func park(sd: int) -> void:
	Art.ready(); var p := Region.new(sd); var cells: Dictionary = p.park["cells"]; var secs := {}; var all := 0
	var t: Dictionary = p.towns.filter(func(x): return x["name"] == "애쉬포드")[0]
	for y in Region.SH: for x in Region.SW:
		var k := Vector2i(x, y); all += int(cells.has(k) or p.kind_at(k) != Region.WILD and p.town_at(k) == t)
	var share := float(cells.size()) / all
	ok(share > 0.21 and share < 0.28, "park is a quarter of the city: %d of %d = %.1f%%" % [cells.size(), all, share * 100.0])
	ok(p.place_name(p.park["gate"]).contains(Park.NAME) and cells.keys().all(func(k): return p.place_name(k).contains(Park.NAME)), "every part is named after the park")
	var lost := []; var blocked := []; var bare := []
	for k: Vector2i in cells:
		var s := Sector.generate(p, k); secs[k] = s; var one: Dictionary = cells[k]; var got := {}; var want := {}; var lists := []
		for c in s.things: if s.things[c].has("m"):
			var id: String = s.things[c]["m"]; got[id] = got.get(id, 0) + 1
			if not Art.has("m_%s_%d/0" % [id, int(s.things[c]["rot"]) if Themes.TURN.has(id) else 0]): bare.append(id)
		if one.has("grand"): lists = [Park.GRAND[one["land"]]]
		elif one.has("shape") and one["shape"] == 2 and one["id"].begins_with("park_"): lists = [Park.LARGE[one["n"]]]
		elif one.has("q") and one["id"].begins_with("park_"):
			for n: int in one["q"]: lists.append(Park.COMMON[n - 100] if n >= 100 else Park.SPOTS[one["land"]][n])
		for l: Array in lists: for op: Array in l: if op[0] in ["m", "row"]: want[op[1]] = want.get(op[1], 0) + (1 if op[0] == "m" else int(op[4]))
		for id: String in want: if got.get(id, 0) < want[id]: lost.append("%s %s %d/%d" % [k, id, got.get(id, 0), want[id]])
		if k == p.park["gate"] and got.get("parkgate", 0) != 1: lost.append("gate")
		for b in s.buildings:
			var piled := false
			for y in b["h"]: for x in b["w"]: piled = piled or s.tile_at(Vector2i(b["x"] + x, b["y"] + y)) == "J"
			if not piled and not Buildings._all_reachable(s, Buildings.rect_of(b)): blocked.append("%s %s" % [k, b["type"]])
	ok(lost.is_empty(), "every ride stands %s" % [lost.slice(0, 6)]); ok(bare.is_empty(), "every ride has art %s" % [bare.slice(0, 6)]); ok(blocked.is_empty(), "every room can be reached %s" % [blocked.slice(0, 6)])
	var start: Vector2i = p.park["gate"] * 64 + Vector2i(32, 40); var seen := {start: true}; var q := [start]; var hit := {}; var open := 0
	while not q.is_empty():
		var c: Vector2i = q.pop_back(); hit[Vector2i(c.x >> 6, c.y >> 6)] = true
		for d in WorldMap.DIRS:
			var n: Vector2i = c + d; var k := Vector2i(n.x >> 6, n.y >> 6)
			if secs.has(k) and not seen.has(n) and secs[k].tile_at(n) in [".", ",", ":"] and not secs[k].things.has(n): seen[n] = true; q.append(n)
	for k in secs: for i in 4096: open += int(secs[k].tiles[i] in [".", ",", ":"] and secs[k].roof[i] == 0 and not secs[k].things.has(Vector2i(k.x * 64 + i % 64, k.y * 64 + i / 64)))
	ok(hit.size() == cells.size(), "walked from the gate to %d of %d sectors" % [hit.size(), cells.size()])
	ok(seen.size() > open * 0.97, "open ground reached %.1f%%" % (100.0 * seen.size() / open))
