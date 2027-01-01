extends "res://tests/doorway.gd"
## 꾸미기: 벽지, 바닥, 양탄자, 벽에 거는 것, 등, 아늑함 (decor.gd, fixture.gd)
func lodge(w, o: Vector2i, n: int, mat := "wood") -> void:
	for y in n: for x in n: Carpentry.lay(w, o + Vector2i(x, y), "floor")
	for i in n:
		Carpentry.raise(w, o + Vector2i(i, 0), Vector2i.UP, "window" if i == 1 else "wall", mat); Carpentry.raise(w, o + Vector2i(0, i), Vector2i.LEFT, "wall", mat); Carpentry.raise(w, o + Vector2i(n - 1, i), Vector2i.RIGHT, "wall", mat); Carpentry.raise(w, o + Vector2i(i, n - 1), Vector2i.DOWN, "door" if i == 1 else "wall", mat)
	for y in n: for x in n: Carpentry.lay(w, o + Vector2i(x, y), "roof")
func trim(m) -> void:
	var p = await gear(m); p.stuff.merge({"lime": 30, "wallpaper": 30, "tile": 60, "vinyl": 9, "fur": 9, "pelt": 9, "candle": 9, "dyered": 3, "dyeblue": 3, "dyegreen": 3, "dyeyellow": 3, "dyeblack": 9}, true); p.bandages = 60; p.planks = 90
	var w = m.world; m.cycle.set_process(false); w.mains = false; var o := field(m) + Vector2i(1, 1)
	make(m, "i:wall.sky", o, Vector2i.UP); ok(heard.contains("방 안"), "outdoors has no walls: " + heard); lodge(w, o, 4); ok(Decor.room(w, o).size() == 16, "a room of %d" % Decor.room(w, o).size())
	for b in Decor.all():
		for n in BuildPanel.pics(b["id"]): if Art.ready() and not Art.has(n): ok(false, "no picture " + n)
		for k in b["cost"]: if not (k in ["plank", "scrap", "part", "bandage"] or Items.LIST.has(k) and Figure.has(k)): ok(false, "%s needs %s" % [b["id"], k])
	ok(Decor.cozy(w, o) < 0.05, "bare: %s" % Decor.cozy(w, o)); var lime: int = p.stuff["lime"]; make(m, "i:wall.sky", o, Vector2i.UP); ok(w.decor.size() == 16 and w.decor[o]["wall"] == "sky" and p.stuff["lime"] == lime - 3, "the whole room at once: %s, lime %d" % [heard, lime - p.stuff["lime"]])
	make(m, "i:wall.sky", o, Vector2i.UP); ok(heard.contains("벌써"), heard); make(m, "i:floor.checker", o, Vector2i.UP); ok(w.decor[o + Vector2i(3, 3)]["floor"] == "checker", "tiled: " + heard)
	for i in 3: make(m, "i:rug.red", o + Vector2i(i, 1), Vector2i.DOWN)
	ok(w.decor[o + Vector2i(1, 2)].get("rug", "") == "red", "a rug: " + heard); make(m, "i:hang.frame", o + Vector2i(1, 0), Vector2i.UP); ok(heard.contains("창에는"), heard); make(m, "i:hang.curtain", o + Vector2i(1, 0), Vector2i.UP); ok(w.decor[o + Vector2i(1, 0)].get("h0", "") == "curtain", "drawn: " + heard)
	make(m, "i:hang.frame", o, Vector2i.UP); make(m, "i:hang.clock", o, Vector2i.LEFT); make(m, "i:hang.sconce", o + Vector2i(2, 0), Vector2i.UP); ok(String(w.decor[o].get("h0", "")).begins_with("frame") and w.decor[o]["h2"] == "clock", "on two walls: %s" % w.decor[o])
	make(m, "u:candles", o + Vector2i(2, 1), Vector2i.RIGHT); var c := o + Vector2i(3, 1); ok(Fixture.at(w, c).get("on", false) and Fixture.lit(w, c, w.facilities[c]), "candles burn: " + heard); Decor._cozy_at = Decor.NOWHERE; var snug := Decor.cozy(w, o); ok(snug > 0.6, "snug %.2f" % snug)
	w.darkness = 1.0; p.position = w.center_of(o); ok(Fixture.lights(w, p).size() == 1, "one light seen"); p.position = w.center_of(o + Vector2i(1, 6)); ok(Fixture.lights(w, p).is_empty(), "none leaks through the roof"); w.mains = true; p.position = w.center_of(o); ok(Fixture.lights(w, p).size() == 2, "with power the wall lamp too")
	Fixture.tick(w, Fixture.WAX + 1.0); ok(not w.facilities[c]["on"], "burnt down"); p.near_kind = "U"; p.near_cell = c; p.position = w.center_of(o + Vector2i(2, 1)); var had: int = p.stuff["candle"]; Fixture.use(m, p); ok(w.facilities[c]["on"] and p.stuff["candle"] == had - 1, "a new candle")
	make(m, "i:hang.clock", o, Vector2i.LEFT); ok(not w.decor[o].has("h2"), "taken down again")
	var s = w._sector_at(o); var snap: Dictionary = JSON.parse_string(JSON.stringify(w._snapshot(s))); var kept := {}; for q in w.decor: if s.has(q): kept[q] = w.decor[q]
	ok(Sector.from_snapshot(s.key, snap).extra["decor"] == kept, "written down")
## 이미 서 있는 건물의 방, 그리고 위층은 따로
func tenant(m) -> void:
	var p = await gear(m); p.stuff.merge({"wallpaper": 60, "vinyl": 40}, true); var w = m.world; var at := Vector2i(-1, -1)
	for id in w.buildings:
		var r := Buildings.rect_of(w.buildings[id])
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
			var q := Vector2i(x, y); if at.x < 0 and w.tile_at(q) == "f" and w.is_indoor(q) and not w.is_settlement(q) and Decor.room(w, q).size() > 5: at = q
	ok(at.x >= 0, "a room at %s: %d cells" % [at, Decor.room(w, at).size()]); if at.x < 0: return
	var bid: int = w.building_at(at); ok(Decor.room(w, at).all(func(q: Vector2i) -> bool: return w.building_at(q) == bid), "stays in the house"); make(m, "i:wall.flower", at, Vector2i.UP); ok(w.decor.get(at, {}).get("wall", "") == "flower", "papered: " + heard); make(m, "i:floor.vinyl", at, Vector2i.UP); ok(w.decor.get(at, {}).get("floor", "") == "vinyl", "floored: " + heard)
	var n: int = w.decor.size(); if int(w.buildings[bid]["roof"]) > 1: w.floors.enter(bid, 1) if w.floors.has_method("enter") else null
	ok(n > 5, "%d cells done" % n)
## 같은 가구의 다른 모습과 방마다 다른 배색 (wares.gd)
func wares(m) -> void:
	var p = await gear(m); var w = m.world; var gaps := []
	for id in Wares.COUNT:
		ok(Buildings.FURNITURE.has(id), "known " + id) if not Buildings.FURNITURE.has(id) else null
		for i in range(1, Wares.COUNT[id] + 1): for k in 4: if Art.ready() and not Art.has("f_%s_%d/%d" % [id, i, k]): gaps.append("%s_%d/%d" % [id, i, k])
	for id in Wares.POOL: for t in Wares.POOL[id]: for i in Wares.POOL[id][t]: if i > Wares.COUNT[id]: gaps.append("%s %s %d" % [id, t, i])
	for id in Wares.COATS: for i in Wares.COATS[id].size():
		var l := Wares.look("%s#%d" % [id, i]); var e := Wares.wall(l, 5) if Art.ready() else []
		if not Interiors.LOOKS.has(id) or Art.ready() and (not Art.has(l["floor"]) or e[0].is_empty() or String(l["wall"]).begins_with("@") and not Art.has("own_skin_" + String(l["wall"]).substr(1))): gaps.append("%s#%d" % [id, i])
	ok(gaps.is_empty(), "every look is drawn: %s" % [gaps.slice(0, 6)]); var seen := {}; var coats := {}; var twins := 0; var pairs := 0
	for c in w.furniture:
		var f: Dictionary = w.furniture[c]; var n := Wares.of(w, c, f); seen.get_or_add(f["type"], {})[n] = true; var g: Dictionary = w.furniture.get(c + Vector2i.RIGHT, {})
		if f["type"] in ["rack", "crates"] and g.get("type", "") == f["type"] and w.building_at(c) == w.building_at(c + Vector2i.RIGHT): pairs += 1; twins += int(Wares.of(w, c + Vector2i.RIGHT, g) == n)
	for id in w.buildings: for v in Interiors.looks(w.buildings[id], 0).values(): coats[v] = true
	ok(seen.size() > 12 and seen.values().filter(func(d): return d.size() > 2).size() > 6, "varied: %s" % [seen.keys().map(func(k): return "%s %d" % [k, seen[k].size()])]); ok(coats.size() > 12, "%d coats nearby" % coats.size()); ok(pairs < 5 or twins * 4 < pairs, "side by side the same: %d of %d" % [twins, pairs])
	var o := field(m) + Vector2i(1, 1); w.set_furniture(o + Vector2i.RIGHT, {"type": "sofa", "rot": 0, "searched": true, "items": {}, "skin": 3}); p.position = w.center_of(o); p.facing = Vector2i.RIGHT; p.look = Vector2.RIGHT
	ok(Movers.lift(p), "lifting"); for i in 400: if p.hauling.is_empty(): await process_frame
	ok(int(p.hauling.get("skin", -1)) == 3, "the same sofa in the arms: %s" % p.hauling); Movers.put(p); var at := Vector2i(-1, -1); for c in w.furniture: if w.furniture[c]["type"] == "sofa" and int(w.furniture[c].get("skin", -1)) == 3: at = c
	ok(at.x >= 0, "put down at %s" % at); if at.x < 0: return
	var s = w._sector_at(at); var snap: Dictionary = JSON.parse_string(JSON.stringify(w._snapshot(s))); ok(int(Sector.from_snapshot(s.key, snap).furniture[at].get("skin", -1)) == 3, "written down")
	w.furniture[at] = {"type": "gondola", "rot": 0, "searched": true, "items": {}}; ok(Wares.of(w, at, w.furniture[at]) == Wares.BARE["gondola"], "emptied shelves look empty")
