extends "res://tests/base.gd"
## 어느 도시에나 있을 법한 시설들 (amenity.gd와 갈래마다의 파일): 표대로 있는지, 도시마다 다른지, 걸어서 닿는지, 하는 일이 되는지 (deeds.gd)
func plan0(_m) -> void: await _plan([777, 5])
func plan1(_m) -> void: await _plan([12, 42])
func _plan(seeds: Array) -> void:
	for sd in seeds:
		var p := Region.new(sd); var got := {}; var bad := []
		for one in p.grands:
			if not Amenity.has(one["kind"]) or Roadside.has(one["kind"]): continue      # 요금소와 휴게소는 고속도로를 따라 서요 (highway.gd)
			if not Amenity.due(one["name"]).has(one["kind"]): bad.append([one["name"], one["kind"], "someone else's kind"])      # 군부대도 "camp"라는 갈래예요
			got.get_or_add(one["name"], {})[one["kind"]] = got.get(one["name"], {}).get(one["kind"], 0) + 1
			var k: Vector2i = one["at"]
			for y in one["size"].y: for x in one["size"].x:
				var q := k + Vector2i(x, y)
				if p.places.get(q, "") != "am_" + String(one["kind"]) or p.is_wet(q) or p.sites.has(q) or p.stops.has(q) or p.lines.has(q) or q == p.start_key: bad.append([one["name"], one["kind"], q])
			if not Amenity.OUT.has(one["kind"]) and not Villages.LIST.has(one["name"]) and p.town_at(k) != p.towns[one["town"]]: bad.append([one["name"], "outside"])
		var short := p.towns.filter(func(t): return got.get(t["name"], {}) != Amenity.due(t["name"])).map(func(t): return [t["name"], got.get(t["name"], {})])
		ok(short.is_empty() and bad.is_empty(), "seed %d: every town has just what it should %s %s" % [sd, short, bad])
		var again := Region.new(sd); ok(again.grands == p.grands and again.places == p.places, "same seed, same places")
	await process_frame
## 도시마다 있는 것과 없는 것이 달라요
func differ(_m) -> void:
	var sets := {}
	for name in Civic.LOOK: sets[str(Amenity.due(name))] = sets.get(str(Amenity.due(name)), 0) + 1
	print(sets.size(), " different sets")
	for kind in Amenity.KIND:
		if Roadside.has(kind): continue
		var n := Civic.LOOK.keys().filter(func(c): return Amenity.due(c).has(kind)).size(); ok(n >= 1 and (n < Civic.LOOK.size() or kind == "hall"), "%s: in %d of %d cities" % [kind, n, Civic.LOOK.size()])
	ok(Amenity.CITY.keys().all(func(c): return Civic.LOOK.has(c)) and Civic.LOOK.keys().all(func(c): return Amenity.CITY.has(c)) and Amenity.VILLAGE.keys().all(func(c): return Villages.LIST.has(c)), "every name is a real town")
	var looks := {}
	for name in Civic.LOOK:
		if Amenity.due(name).has("gas"): looks[Fuel.STYLE[Themes.TOWN[name]]["roof"] + str(Fuel.STYLE[Themes.TOWN[name]]["tint"])] = true
	ok(looks.size() >= 12, "%d kinds of station roof" % looks.size()); await process_frame
## 갈래마다: 길에서 걸어 들어가 정해 둔 자리까지 닿고, 물건과 쪽지와 얻을 것이 있어요. {갈래: [들어오는 점, 닿아야 하는 네모들, 있어야 하는 물건들]}
const WANT := {
	"gas": [Vector2i(34, 4), [Rect2i(18, 40, 18, 3), Rect2i(30, 26, 8, 3)], []], "junk": [Vector2i(32, 5), [Rect2i(15, 9, 7, 4), Rect2i(30, 45, 5, 8)], ["wreckstack0", "crusher", "clawcrane", "tirehill"]],
	"hall": [Vector2i(35, 11), [Rect2i(30, 17, 14, 5), Rect2i(29, 37, 13, 2), Rect2i(15, 30, 10, 2), Rect2i(48, 25, 6, 2)], ["councildesk", "mapmodel", "tellerdesk"]],
	"court": [Vector2i(35, 13), [Rect2i(28, 22, 12, 2), Rect2i(31, 33, 9, 2), Rect2i(16, 34, 6, 3), Rect2i(48, 36, 7, 1)], ["courtbench", "jurybox", "scales", "holdcage"]],
	"bank": [Vector2i(30, 12), [Rect2i(22, 21, 12, 2), Rect2i(33, 29, 10, 2), Rect2i(18, 29, 10, 2)], ["vaultdoor", "depositwall", "atm", "tellerdesk"]],
	"carpark": [Vector2i(20, 4), [Rect2i(12, 27, 22, 4), Rect2i(11, 34, 20, 2)], ["paybooth", "ticketgate"]],
	"water": [Vector2i(95, 10), [Rect2i(114, 94, 30, 2), Rect2i(16, 62, 50, 2), Rect2i(112, 10, 10, 2)], ["clarifier", "chemtank", "pumpset", "valvewheel", "wallscreen"]],
	"sewage": [Vector2i(95, 10), [Rect2i(30, 52, 8, 3), Rect2i(112, 10, 10, 2), Rect2i(172, 92, 4, 3)], ["clarifierb", "digester", "screwpump", "gasvalve"]],
	"tv": [Vector2i(33, 11), [Rect2i(40, 28, 8, 3), Rect2i(46, 20, 8, 2), Rect2i(15, 36, 8, 3), Rect2i(14, 30, 6, 1)], ["tvtower", "obvan", "newsdesk", "tvcam", "mixdesk"]],
	"mast": [Vector2i(31, 10), [Rect2i(25, 30, 3, 5), Rect2i(48, 16, 4, 2)], ["bigmast", "mixdesk"]],
	"care": [Vector2i(35, 11), [Rect2i(17, 29, 3, 3), Rect2i(17, 50, 3, 3), Rect2i(51, 32, 5, 2), Rect2i(33, 33, 4, 3), Rect2i(12, 18, 8, 2)], ["carebed", "medcab", "cardtable", "wheelchair"]],
	"golf": [Vector2i(97, 5), [Rect2i(90, 17, 14, 6), Rect2i(76, 22, 10, 3), Rect2i(107, 20, 11, 1), Rect2i(90, 60, 8, 60), Rect2i(100, 184, 60, 4)], ["golfflag", "golfcart", "drivemat", "clubrack", "frontdesk"]],
	"mini": [Vector2i(20, 6), [Rect2i(12, 14, 7, 2), Rect2i(46, 8, 8, 1), Rect2i(46, 47, 10, 3)], ["golfflag", "mgdino", "mgoctopus", "clubrack"]],
	"aqua": [Vector2i(35, 9), [Rect2i(30, 17, 9, 2), Rect2i(28, 32, 5, 5), Rect2i(44, 27, 5, 5), Rect2i(37, 35, 8, 4)], ["tankring", "fishwall", "jellytube", "penguinice", "whalebone"]],
	"campsite": [Vector2i(63, 6), [Rect2i(75, 13, 5, 3), Rect2i(43, 13, 4, 2), Rect2i(74, 91, 12, 1), Rect2i(30, 70, 2, 20)], ["firering", "canoerack", "canoe", "picnic"]],
	"toll": [Vector2i(5, 32), [Rect2i(58, 27, 4, 10), Rect2i(28, 53, 6, 2), Rect2i(27, 28, 8, 3)], ["tollbooth", "frontdesk"]],
	"rest": [Vector2i(19, 1), [Rect2i(10, 29, 44, 1), Rect2i(12, 36, 8, 2), Rect2i(24, 45, 10, 2), Rect2i(50, 36, 2, 6), Rect2i(46, 57, 10, 2)], ["foodcounter", "foodtable", "fuelisle", "atm"]],
	"dump": [Vector2i(95, 9), [Rect2i(63, 60, 5, 30), Rect2i(126, 70, 5, 20), Rect2i(108, 14, 8, 4), Rect2i(90, 104, 6, 12)], ["compactor", "bintruck", "trashheap0", "ventpipe"]],
}
## 영화관과 수영장은 짜임새마다, 도서관은 큰 것과 작은 것, 놀이터와 묘지는 성격마다 달라요 (commons.gd)
static func commons(one: Dictionary) -> Array:
	var mood := Amenity.mood(one); var m := func(u: int, wide: int) -> int: return Commons._m(one, u, wide)
	match one["kind"]:
		"cinema": return {"plex": [Vector2i(35, 11), [Rect2i(13, 23, 40, 2), Rect2i(12, 30, 14, 2), Rect2i(28, 38, 14, 1), Rect2i(45, 46, 12, 4)], ["cinescreen", "projector", "seatrow", "popcorn"]], "palace": [Vector2i(34, 12), [Rect2i(20, 24, 24, 2), Rect2i(17, 45, 34, 3)], ["cinescreen", "projector", "seatrow", "showcase"]],
			"small": [Vector2i(33, 12), [Rect2i(20, 23, 24, 1), Rect2i(19, 44, 26, 2)], ["cinescreen", "projector", "seatrow", "ticketbox"]], "drive": [Vector2i(35, 7), [Rect2i(30, 17, 9, 2), Rect2i(16, 48, 36, 2)], ["driveboard", "projector", "speakerpost", "popcorn"]]}[Commons.film_of(one)]
		"books": return [Vector2i(34, 12), [Rect2i(29, 21, 5, 12), Rect2i(37, 24, 8, 2)], ["bookstack", "bookwall", "cardfile", "readtable", "bigglobe"]] if Commons.cosy(one) else [Vector2i(35, 12), [Rect2i(14, 21, 40, 2), Rect2i(13, 26, 16, 2), Rect2i(30, 37, 8, 2), Rect2i(46, 30, 10, 1)], ["bookstack", "bookwall", "cardfile", "frontdesk", "readstatue"]]
		"playpark": return [Vector2i(35, 4), [Rect2i(m.call(18, 16), 26, 16, 1), Rect2i(m.call(46, 8), 19, 8, 2), Rect2i(m.call(46, 8), 35, 8, 2)], [Commons.centre(one), "swings", "merrygo", "springhorse", "seesaw"]]
		"graves": return [Vector2i(64, 6), [Rect2i(78, 11, 4, 3), Rect2i(61, 50, 6, 40), Rect2i(20, 44, 90, 4), Rect2i(20, 84, 80, 4)], [Commons.TOMBS[mood][0][0], "filewall"]]
	match Commons.swim_of(one):
		"hall": return [Vector2i(34, 11), [Rect2i(26, 20, 18, 1), Rect2i(18, 26, 30, 1), Rect2i(53, 27, 5, 3), Rect2i(18, 48, 14, 1)], ["startblock", "lifechair", "showerwall", "chlorine", "gearrack"]]
		"park": return [Vector2i(35, 5), [Rect2i(9, 39, 26, 2), Rect2i(14, 45, 6, 3)], ["bigslide", "lifechair", "lounger", "showerwall", "chlorine"]]
		"lido": return [Vector2i(35, 5), [Rect2i(18, 32, 5, 2), Rect2i(18, 45, 14, 3), Rect2i(42, 45, 10, 3)], ["divetower", "lounger", "showerwall", "chlorine"]]
		"dry": return [Vector2i(35, 5), [Rect2i(16, 22, 22, 5), Rect2i(14, 45, 6, 3)], ["trashheap1", "lifechair", "showerwall", "chlorine"]]
	return [Vector2i(35, 5), [Rect2i(12, 40, 18, 1), Rect2i(14, 45, 6, 3)], ["lifechair", "lounger", "showerwall", "chlorine"]]
## 랜드마크는 도시마다 달라요 (icons.gd)
const ICON := {
	"그레이하버": [Vector2i(35, 6), [Rect2i(18, 14, 24, 3), Rect2i(30, 25, 9, 2), Rect2i(27, 29, 16, 2)], ["mkneedle", "infodesk", "queue"]],
	"밀브룩": [Vector2i(32, 3), [Rect2i(48, 23, 10, 9), Rect2i(50, 35, 8, 3), Rect2i(43, 29, 4, 3)], ["mkmill", "cornrow", "wagon"]],
	"아이언턴": [Vector2i(27, 5), [Rect2i(20, 16, 20, 5), Rect2i(30, 29, 14, 4)], ["mkfurnace", "crucible", "press"]],
	"파인릿지": [Vector2i(35, 5), [Rect2i(31, 20, 8, 10), Rect2i(12, 34, 5, 6), Rect2i(54, 38, 5, 6)], ["supertree", "rosebed"]],
	"레드필드": [Vector2i(34, 4), [Rect2i(28, 20, 8, 2), Rect2i(22, 26, 24, 3)], ["mkwheel", "queue", "showcase"]],
	"노스게이트": [Vector2i(35, 5), [Rect2i(28, 22, 14, 12), Rect2i(31, 42, 8, 8)], ["haetae", "stonelamp", "jars", "pavilion"]],
	"스톤크릭": [Vector2i(35, 6), [Rect2i(22, 21, 24, 2), Rect2i(32, 27, 6, 12), Rect2i(12, 45, 6, 5), Rect2i(52, 45, 5, 5)], ["mklyre", "seatrow", "organ", "piano"]],
	"메이플턴": [Vector2i(43, 5), [Rect2i(18, 32, 8, 7), Rect2i(14, 21, 6, 2), Rect2i(34, 22, 18, 2)], ["mkdome", "bookstack", "labbench"]],
	"포그헤이븐": [Vector2i(40, 5), [Rect2i(12, 24, 11, 3), Rect2i(12, 29, 9, 3), Rect2i(25, 24, 12, 3)], ["mklight", "foodtable"]],
	"샌디코브": [Vector2i(35, 5), [Rect2i(51, 27, 7, 7), Rect2i(24, 39, 20, 2)], ["mkshell", "seatrow", "piano", "parasol"]],
	"웨스트엔드": [Vector2i(34, 4), [Rect2i(17, 19, 9, 3), Rect2i(44, 18, 8, 3), Rect2i(28, 37, 14, 3)], ["mkboot", "totem", "windpump", "frontdesk"]],
	"레이크뷰": [Vector2i(35, 5), [Rect2i(34, 28, 14, 14), Rect2i(12, 26, 10, 1)], ["mkswan", "piano", "foodtable"]],
	"올드밀": [Vector2i(34, 5), [Rect2i(33, 32, 6, 5), Rect2i(40, 29, 6, 3), Rect2i(26, 39, 14, 2)], ["mkwater", "hopper", "oven"]],
	"브라이어": [Vector2i(34, 4), [Rect2i(44, 15, 11, 5), Rect2i(24, 44, 20, 3)], ["mksilos", "cornrow", "hopper"]],
	"콜드워터": [Vector2i(35, 5), [Rect2i(22, 17, 7, 6), Rect2i(42, 17, 7, 6), Rect2i(24, 32, 20, 2)], ["mkpools", "clothrack", "stonelamp"]],
	"하츠빌": [Vector2i(35, 5), [Rect2i(49, 12, 10, 3), Rect2i(27, 24, 14, 2)], ["mkbell", "rosebed", "foodcounter"]],
	"던모어": [Vector2i(35, 5), [Rect2i(27, 21, 16, 2), Rect2i(27, 40, 16, 2)], ["mkstair", "bookstack", "readtable"]],
	"엘름허스트": [Vector2i(35, 5), [Rect2i(30, 24, 11, 9), Rect2i(33, 45, 6, 2)], ["mkstair", "altar", "stonelamp"]],
	"폭스런": [Vector2i(19, 4), [Rect2i(13, 14, 11, 2), Rect2i(27, 15, 8, 2), Rect2i(33, 25, 10, 3)], ["mkdish", "wallscreen", "mixdesk", "labbench"]],
	"글렌데일": [Vector2i(36, 4), [Rect2i(45, 18, 9, 3), Rect2i(50, 23, 8, 2), Rect2i(20, 36, 20, 2)], ["mkjump", "foodcounter", "foodtable"]],
	"헤이즐턴": [Vector2i(34, 5), [Rect2i(29, 12, 8, 13), Rect2i(28, 28, 8, 12)], ["mkcool", "mkcoolb", "pumpset", "pipebank"]],
}
func inside0(_m) -> void: await _inside(0)
func inside1(_m) -> void: await _inside(1)
func inside2(_m) -> void: await _inside(2)
func inside3(_m) -> void: await _inside(3)
func inside4(_m) -> void: await _inside(4)
func inside5(_m) -> void: await _inside(5)
func _inside(part: int) -> void:
	var p := Region.new(777); var i := 0; var hits := {}
	for one in p.grands:
		if not Amenity.has(one["kind"]): continue
		i += 1
		if i % 6 != part: continue
		var want: Array = (ICON[one["name"]] if one["kind"] == "icon" else commons(one) if Amenity.KIND[one["kind"]][2] == "commons" else WANT[one["kind"]]).duplicate(); var tiles := {}; var n := {}; var loot := 0; var notes := 0; var odd := 0; var slow := 0; var foes := 0
		if one["kind"] == "gas" and Fuel.small(one): want = [Vector2i(20, 4), [Rect2i(24, 28, 12, 5)], ["fuelold", "gasglobe"]]
		for y in one["size"].y: for x in one["size"].x:
			var t0 := Time.get_ticks_msec(); var s := Sector.generate(p, one["at"] + Vector2i(x, y)); slow = maxi(slow, Time.get_ticks_msec() - t0); loot += s.loot.size(); foes += s.foes.size() if "foes" in s else 0
			for yy in 64: for xx in 64: tiles[Vector2i(s.ox + xx, s.oy + yy)] = s.tile_at(Vector2i(s.ox + xx, s.oy + yy))
			for c in s.things:
				n[s.things[c].get("m", "")] = n.get(s.things[c].get("m", ""), 0) + 1; notes += int(s.things[c].has("text")); odd += int(Traces.THINGS[s.things[c]["id"]].get("solid", false) != (s.tile_at(c) == "J"))
		var at := func(u: int, v: int) -> Vector2i: return Airport.area(one, Rect2i(u, v, 1, 1)).position
		var start: Vector2i = at.call(want[0].x, want[0].y); var seen := {start: true}; var queue := [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in WorldMap.DIRS:
				if not seen.has(c + d) and ".,:fod^v=".contains(tiles.get(c + d, "#")): seen[c + d] = true; queue.append(c + d)
		var miss := []
		for r in want[1]:
			var hit := 0
			for y in r.size.y: for x in r.size.x: hit += int(seen.has(at.call(r.position.x + x, r.position.y + y)))
			if hit < r.get_area() * 0.4: miss.append([r, hit])
		var lack: Array = want[2].filter(func(id): return n.get(id, 0) == 0); hits[one["kind"]] = hits.get(one["kind"], 0) + 1
		if one["kind"] == "gas" and n.get("fuelisle", 0) + n.get("fuelretro", 0) + n.get("fuelold", 0) < 2: lack.append("pumps")
		ok(miss.is_empty() and lack.is_empty() and odd == 0 and loot >= 3 and notes >= 1 and slow < 900, "%s %s: far %s, lacks %s, odd %d, loot %d, notes %d, %d ms" % [one["name"], one["kind"], miss, lack, odd, loot, notes, slow])
	print(hits); await process_frame
func calm(m) -> void:
	m.events.auto = false; m.player.ghost = true; m.player.set_process(true)
	for z in m.zombies.get_children(): z.queue_free()
## 물건 옆에 서요. 돌려주는 것은 그 물건의 본래 칸
func by(m, kind: String, ids: Array, name := "") -> Vector2i:
	var w = m.world
	for one in w.plan.grands:
		if one["kind"] != kind or name != "" and one["name"] != name: continue
		m.player.position = w.center_of(Vector2i(Airport.spot(one, 32, 5))); w.focus(m.player.position)
		for i in 60:
			await wait(0.1)
			if w._jobs.is_empty() and w._want.is_empty(): break
		calm(m)
		for y in one["size"].y: for x in one["size"].x:
			var s = w._sectors.get(one["at"] + Vector2i(x, y))
			if s == null: continue
			for c in s.things:
				if not ids.has(s.things[c].get("m", "")): continue
				for r in range(1, 9): for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -r), Vector2i(-r, 0)]:
					if w.is_open(c + d) and w.tile_at(c + d) != "J":
						m.player.position = w.center_of(c + d); m.player.near_vehicle = null; m.deeds._scan()
						if m.deeds.what in ids: return m.deeds.near
	return Vector2i(-1, -1)
func work(p) -> void:
	await wait(0.05)
	if not p._chore.is_empty(): p._chore["need"] = 0.02
	await wait(0.25)
func pump(m) -> void:
	calm(m); var w = m.world; var p = m.player; var c: Vector2i = await by(m, "gas", ["fuelisle"]); var one: Dictionary = m.deeds.site(c)
	ok(c.x >= 0 and one["kind"] == "gas" and m.deeds.hint().contains("주유기"), "at a pump of %s" % one.get("name", "?")); if c.x < 0: return
	for v in m.vehicles.get_children(): v.free()
	var key := "%d,%d" % [one["at"].x, one["at"].y]; m.deeds.tanks[key] = 3; w.mains = false; p.fuel = 0
	ok(m.deeds.touch() and m.ask != null if "ask" in m else true, "E opens the window"); var acts: Array = m.deeds.acts(c, "fuelisle"); ok(acts.size() == 2 and acts[0][2] != "", "no power: the hand crank")
	acts[0][1].call(); ok(is_equal_approx(p._chore["need"], 12.0), "twelve seconds a can"); await work(p); ok(p.fuel == 1 and m.deeds.left(one) == 2, "one can, two left")
	w.mains = true; var v = m._make_vehicle({"id": "g1", "kind": "car", "x": p.position.x + 120, "y": p.position.y, "dir": 0.0, "fuel": 0.0, "hp": Vehicle.KINDS["car"]["hp"], "keyed": true})
	acts = m.deeds.acts(c, "fuelisle"); ok(acts.size() == 3 and acts[0][2] == "", "with power and a car beside"); acts[1][1].call(); await work(p)
	ok(is_equal_approx(v.fuel, minf(float(Vehicle.KINDS["car"]["tank"]), 2 * Vehicle.FUEL_PER_CAN)) and m.deeds.left(one) == 0, "the rest goes into the car (%.0f)" % v.fuel)
	m.deeds.acts(c, "fuelisle")[0][1].call(); await work(p); ok(p.fuel == 1, "a dry tank gives nothing")
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.deeds.to_save())); m.deeds.tanks = {}; m.deeds.from_save(d); ok(m.deeds.left(one) == 0, "and stays dry after loading")
	# 도시의 전기가 끊겨도 발전기를 곁에 두면 주유기가 돌아요
	m.cycle.set_process(false); w.mains = false; var g0 := Vector2i(-1, -1)
	for i in range(2, 16): for q: Vector2i in [c + Vector2i(i, 0), c - Vector2i(i, 0), c + Vector2i(0, i), c - Vector2i(0, i)]: if g0.x < 0 and w.is_open(q): g0 = q
	ok(w.place_facility(g0, "G"), "a generator by the pump"); w.facilities[g0].merge({"on": true, "gas": 3.0}, true); await wait(0.2); ok(m.deeds.acts(c, "fuelisle")[0][2] == "" and m.deeds.line(c, "fuelisle").contains("불이 들어와"), "it runs the pump")
	var dry := 0; var sum := 0; var n := 0
	for g in w.plan.grands:
		if g["kind"] == "gas": n += 1; sum += Deeds.stock(g); dry += int(Deeds.stock(g) == 0)
	ok(n >= 40 and sum > n * 2 and sum < n * 12, "%d stations, %d cans in all, %d dry" % [n, sum, dry])
func scrap(m) -> void:
	calm(m); var w = m.world; var p = m.player; var c: Vector2i = await by(m, "junk", ["wreckstack0", "wreckstack1", "wreckstack2"]); ok(c.x >= 0, "by a stack of wrecks"); if c.x < 0: return
	var id: String = m.deeds.what; var had: int = p.get_item("scrap")
	for i in 3: m.deeds.acts(c, id)[0][1].call(); await work(p)
	ok(p.get_item("scrap") >= had + 6 and m.deeds.acts(c, id).is_empty(), "three rounds of parts, then nothing"); p.health = 100.0
	c = await by(m, "junk", ["crusher"]); ok(c.x >= 0, "by the crusher"); p.fuel = 2; had = p.get_item("scrap"); m.deeds.acts(c, "crusher")[0][1].call(); await work(p); ok(p.get_item("scrap") >= had + 9 and p.fuel == 1, "a can for a heap of scrap")
	m.deeds.acts(c, "crusher")[0][1].call(); ok(p._chore.is_empty() and p.fuel == 1, "not again so soon")
	c = await by(m, "dump", ["trashheap0", "trashheap1"]); ok(c.x >= 0, "by a trash heap"); id = m.deeds.what; p.vit.dirt = 0.0
	for i in 3: m.deeds.acts(c, id)[0][1].call(); await work(p)
	ok(p.vit.dirt >= 30.0 and m.deeds.acts(c, id).is_empty(), "dirty hands, and no more to find")
func bank(m) -> void:
	calm(m); var w = m.world; var p = m.player; w.mains = false; var c: Vector2i = await by(m, "bank", ["vaultdoor"]); ok(c.x >= 0, "by the vault"); if c.x < 0: return
	var cash: int = p.money; p.fuel = 1; seed(4); m.deeds.acts(c, "vaultdoor")[1][1].call(); ok(not p._chore.is_empty(), "cutting"); await work(p)
	ok(p.money >= cash + 180 and p.get_item("silver") >= 2 and p.fuel == 0 and m.deeds.acts(c, "vaultdoor").is_empty(), "the vault is open")
	m.deeds.log.clear(); var tries := 0
	while not m.deeds.acts(c, "vaultdoor").is_empty() and tries < 40: tries += 1; m.deeds.acts(c, "vaultdoor")[0][1].call(); await work(p)
	ok(tries < 40, "or by ear, after %d tries" % tries)
	c = await by(m, "bank", ["depositwall"]); ok(c.x >= 0, "by the deposit boxes"); for i in 6: m.deeds.acts(c, "depositwall")[0][1].call(); await work(p)
	ok(m.deeds.acts(c, "depositwall").is_empty(), "six boxes and no more")
	c = await by(m, "bank", ["atm"]); cash = p.money; m.deeds.acts(c, "atm")[0][1].call(); await work(p); ok(p.money >= cash + 30, "the cash machine")
	c = await by(m, "bank", ["tellerdesk"]); ok(c.x >= 0 and m.deeds.acts(c, "tellerdesk").size() == 1, "the counter")
func town(m) -> void:
	calm(m); var p = m.player; var c: Vector2i = await by(m, "hall", ["mapmodel"]); ok(c.x >= 0, "by the city model"); if c.x < 0: return
	var n: int = m.maps.walked.size(); m.deeds.acts(c, "mapmodel")[0][1].call(); await work(p); ok(m.maps.walked.size() > n + 40, "the whole town on my map (+%d)" % (m.maps.walked.size() - n))
	c = await by(m, "court", ["courtbench"]); ok(c.x >= 0, "at the judge's bench"); p.vit.guilt = 60.0; m.deeds.acts(c, "courtbench")[0][1].call(); await work(p); ok(p.vit.guilt < 45.0, "lighter (%.0f)" % p.vit.guilt)
	m.deeds.acts(c, "courtbench")[0][1].call(); ok(p._chore.is_empty(), "once a day")
## 정수장의 밸브, 하수처리장의 가스, 요양원의 약장
func works(m) -> void:
	calm(m); var w = m.world; var p = m.player; w.mains = false; var c: Vector2i = await by(m, "water", ["valvewheel"]); ok(c.x >= 0, "by the big valve"); if c.x < 0: return
	p.add_item("bottle", 20 - p.get_item("bottle")); var had: int = p.get_item("water"); m.deeds.acts(c, "valvewheel")[0][1].call(); await work(p)
	ok(p.get_item("water") == had + 16 and p.get_item("bottle") == 4, "sixteen bottles of clean water")
	p.vit.dirt = 80.0; m.deeds.acts(c, "valvewheel")[1][1].call(); await work(p); ok(p.vit.dirt < 1.0 and p.wet >= 69.0, "washed and soaked")
	c = await by(m, "sewage", ["gasvalve"]); ok(c.x >= 0, "by the gas valve"); had = p.get_item("butane"); m.deeds.acts(c, "gasvalve")[0][1].call(); await work(p); ok(p.get_item("butane") > had, "bottled gas")
	m.deeds.acts(c, "gasvalve")[0][1].call(); ok(p._chore.is_empty(), "the pressure has to come back")
	c = await by(m, "care", ["medcab"]); ok(c.x >= 0, "by the medicine"); had = p.get_item("painkiller"); m.deeds.acts(c, "medcab")[0][1].call(); await work(p); ok(p.get_item("painkiller") > had and m.deeds.acts(c, "medcab").is_empty(), "took it, once")
## 방송국에서 노래를 틀고, 송신탑에 올라 둘러봐요
func onair(m) -> void:
	calm(m); var w = m.world; var p = m.player; w.mains = false; var c: Vector2i = await by(m, "tv", ["mixdesk"]); ok(c.x >= 0, "at the desk"); if c.x < 0: return
	p.add_item("fuel", 1 - p.get_item("fuel")); m.deeds.acts(c, "mixdesk")[0][1].call(); await work(p); ok(m.deeds.songs.size() == 1 and p.get_item("fuel") == 0, "the song is set")
	var kept: Dictionary = m.deeds.to_save(); w.now += 60.0; m.deeds._play(); ok(m.deeds.songs[0]["n"] == 6, "not yet"); w.now += 61.0; m.deeds._play(); ok(m.deeds.songs[0]["n"] == 5, "it plays")
	for i in 9: w.now += 21.0; m.deeds._play()
	ok(m.deeds.songs.is_empty(), "and ends"); m.deeds.from_save(JSON.parse_string(JSON.stringify(kept))); ok(m.deeds.songs.size() == 1, "kept in the save"); m.deeds.songs.clear()
	c = await by(m, "mast", ["bigmast"]); ok(c.x >= 0, "under the mast"); var n: int = m.maps.walked.size(); p.stamina = 100.0; w.rain = 0.0; m.deeds.acts(c, "bigmast")[0][1].call(); await work(p); ok(m.maps.walked.size() > n + 20, "saw far (+%d)" % (m.maps.walked.size() - n))
	c = await by(m, "mast", ["mixdesk"]); ok(c.x >= 0 and m.deeds.acts(c, "mixdesk").size() == 1, "the receiver")
## 골프장, 수족관, 캠핑장에서 하는 일
func play(m) -> void:
	calm(m); var w = m.world; var p = m.player; var c: Vector2i = await by(m, "golf", ["golfflag"]); ok(c.x >= 0, "at the hole"); if c.x < 0: return
	var tries := 0; seed(3)
	while m.deeds.mark(c, "putt") == 0.0 and tries < 20: tries += 1; m.deeds.acts(c, "golfflag")[0][1].call(); await work(p)
	ok(tries < 20, "holed after %d" % tries)
	c = await by(m, "golf", ["drivemat"]); ok(c.x >= 0, "on the range"); var said: Array = []; p.message.connect(func(t: String) -> void: said.append(t)); p.stamina = 100.0; m.deeds.acts(c, "drivemat")[0][1].call(); await work(p); ok(said.any(func(t: String) -> bool: return "철망" in t or "빗맞" in t), "a long drive: %s" % [said])
	c = await by(m, "aqua", ["tankring"]); ok(c.x >= 0, "by the tank"); var had: int = p.get_item("fish"); for i in 3: m.deeds.acts(c, "tankring")[0][1].call(); await work(p)
	ok(p.get_item("fish") > had and m.deeds.acts(c, "tankring").is_empty(), "%d fish, then none" % (p.get_item("fish") - had))
	c = await by(m, "aqua", ["jellytube"]); ok(c.x >= 0 and m.deeds.acts(c, "jellytube").size() == 1, "by the jellyfish"); m.deeds.acts(c, "jellytube")[0][1].call(); await work(p); ok(m.deeds.log.has("gaze"), "watched them")
	c = await by(m, "campsite", ["firering"]); ok(c.x >= 0, "by the fire ring"); p.add_item("plank", 2 - p.get_item("plank")); p.wet = 60.0; m.deeds.acts(c, "firering")[0][1].call(); await work(p); ok(p.wet == 0.0 and p.get_item("plank") == 0, "dry and warm")
	c = await by(m, "campsite", ["bigtent", "domepod", "aframe", "tipi", "pyeongsang"]); ok(c.x >= 0, "by a tent"); m.deeds.acts(c, m.deeds.what)[0][1].call(); await work(p); ok(m.deeds.acts(c, m.deeds.what).is_empty() or m.deeds.mark(c, "tent") == 1.0, "searched once")
## 세탁소와 이발소: 어울리는 도시에만 있고, 안에 들어가 쓸 수 있어요
func shops(m) -> void:
	calm(m); var w = m.world; var p = m.player; var seen := {}; var where := {}; var plan = w.plan
	for t in plan.towns:
		if not Themes.TOWN.has(t["name"]): continue
		var n := {"laundromat": 0, "barber": 0}; var left := 14
		for y in range(-t["r"], t["r"] + 1): for x in range(-t["r"], t["r"] + 1):
			var k := Vector2i(t["x"] + x, t["y"] + y)
			if left <= 0 or not plan.has(k) or plan.kind_at(k) != Region.COM or plan.places.has(k) or absi(hash(k)) % 3: continue
			left -= 1
			for b in Sector.generate(plan, k).buildings: if n.has(b["type"]): n[b["type"]] += 1; where[b["type"]] = where.get(b["type"], k)
		seen[t["name"]] = n
	print(seen); ok(where.size() == 2, "both kinds exist")
	for no in ["밀브룩", "올드밀", "글렌데일"]: ok(seen[no]["laundromat"] == 0 and seen[no]["barber"] == 0, "none in %s" % no)
	for pair in [["laundromat", "washer"], ["barber", "barberchair"]]:
		p.position = w.center_of(where[pair[0]] * 64 + Vector2i(32, 32)); w.focus(p.position)
		for i in 60:
			await wait(0.1)
			if w._jobs.is_empty() and w._want.is_empty(): break
		calm(m); var at := Vector2i(-1, -1)
		for c in w.furniture:
			if w.furniture[c].get("type", "") != pair[1]: continue
			for d in WorldMap.DIRS:
				if w.is_open(c + d): p.position = w.center_of(c + d); p.near_vehicle = null; m.deeds._scan(); if m.deeds.what == pair[1]: at = m.deeds.near
			if at.x >= 0: break
		ok(at.x >= 0, "beside the %s" % pair[1]); if at.x < 0: continue
		p.vit.dirt = 90.0; p.wet = 40.0; w.mains = pair[0] == "laundromat"; m.deeds.acts(at, pair[1])[0][1].call(); await work(p); ok(p.vit.dirt < 80.0, "%s: cleaner (%.0f)" % [pair[0], p.vit.dirt])
## 랜드마크의 꼭대기: 전기가 있으면 승강기, 없으면 걸어서. 멀리까지 지도에 옮기고, 남은 짐은 한 번뿐이에요
func icons(m) -> void:
	calm(m); var w = m.world; var p = m.player; var names := {}
	for one in w.plan.grands:
		if one["kind"] == "icon": names[Icons.title(one)] = one["name"]
	ok(names.size() == Icons.LIST.size() and names.size() == 21 and names.values().all(func(n): return Icons.LIST.has(n)), "%d landmarks, no two alike" % names.size())
	for name in Icons.LIST:
		var prop: String = Icons.LIST[name][1]
		if prop == "": continue
		ok((Icons.LIST[name][3] > 0) == Deeds.AT.has(prop) and Icons.LIST[name][4 + 1].is_empty() == not Deeds.AT.has(prop) and Themes.SIZE.has(prop) and Art.has("m_%s_0/0" % prop), "%s has its own picture and deed" % name)
	var c: Vector2i = await by(m, "icon", ["mkneedle"], "그레이하버"); ok(c.x >= 0, "at the foot of the needle"); if c.x < 0: return
	w.mains = true; var acts: Array = m.deeds.acts(c, "mkneedle"); ok(acts.size() == 1 and acts[0][0].contains("승강기"), "a lift while there is power")
	w.mains = false; acts = m.deeds.acts(c, "mkneedle"); ok(acts[0][0].contains("계단"), "stairs when it is dark")
	p.stamina = 10.0; acts[0][1].call(); ok(p._chore.is_empty(), "too tired to climb")
	p.stamina = 100.0; var seen: int = m.maps.walked.size(); var had: int = p.get_item("water")
	acts[0][1].call(); ok(is_equal_approx(p._chore["need"], 30.0), "half a minute of stairs"); await work(p)
	ok(p.stamina <= 72.0 and p.get_item("water") == had + 2, "out of breath, and somebody's pack at the top (%.0f)" % p.stamina)
	ok(m.maps.walked.size() > seen + 300, "the map opens far around (+%d)" % (m.maps.walked.size() - seen))
	p.stamina = 100.0; m.deeds.acts(c, "mkneedle")[0][1].call(); await work(p); ok(p.get_item("water") == had + 2, "the pack is there only once")
	c = await by(m, "icon", ["mkbell"], "하츠빌"); ok(c.x >= 0, "under the bell"); if c.x < 0: return
	acts = m.deeds.acts(c, "mkbell"); ok(acts.size() == 2, "climb it or ring it"); acts[1][1].call(); await work(p); ok(p._chore.is_empty(), "the bell rang")
	c = await by(m, "icon", ["mkstair"], "엘름허스트"); ok(c.x >= 0, "on the stairs of the pagoda"); if c.x < 0: return
	p.stamina = 100.0; seen = m.maps.walked.size(); m.deeds.acts(c, "mkstair")[0][1].call(); await work(p); ok(m.maps.walked.size() > seen + 100, "nine floors up (+%d)" % (m.maps.walked.size() - seen))
