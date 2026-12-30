extends "res://tests/amenity.gd"
## 영화관, 도서관, 놀이터, 공동묘지, 수영장, 약국과 한약방에서 하는 일 (commons.gd, deeds.gd)
func act(m, c: Vector2i, n := 0) -> void:
	m.deeds.acts(c, m.deeds.what)[n][1].call(); await work(m.player)
func set_to(p, id: String, n: int) -> void: p.add_item(id, n - p.get_item(id))
## 영화를 틀고, 소리를 미끼로 쓰고, 책을 찾아요
func film(m) -> void:
	calm(m); m.cycle.set_process(false); var w = m.world; var p = m.player; var d = m.deeds; var c: Vector2i = await by(m, "cinema", ["projector"]); ok(c.x >= 0 and d.hint().contains("영사기"), "at a projector"); if c.x < 0: return
	w.mains = false; w.grid.clear(); set_to(p, "fuel", 0); var g0 := 80.0; p.vit.gloom = g0; await act(m, c); ok(p.vit.gloom > 75.0 and not d.log.has("film"), "no power, no fuel, no film")
	set_to(p, "fuel", 1); p.vit.stress = 50.0; await act(m, c); ok(p.vit.gloom < 55.0 and p.vit.stress < 20.0 and p.get_item("fuel") == 0, "one film on one can: gloom %.0f" % p.vit.gloom)
	w.mains = true; var g1: float = p.vit.gloom; await act(m, c); ok(absf(p.vit.gloom - g1) < 2.0, "one a day (%.0f, %.0f)" % [g1, p.vit.gloom])
	await act(m, c, 1); ok(d.songs.size() == 1 and d.songs[0]["loud"] == 1700.0 and d.songs[0]["n"] == 4, "a lure is set"); d.songs[0]["at"] = w.now - 1.0; d._play(); ok(d.songs[0]["n"] == 3, "and it plays")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.to_save())); d.from_save(saved); ok(d.songs.size() == 1 and d.log.has("film"), "saved")
	c = await by(m, "books", ["cardfile"]); ok(c.x >= 0, "at the cards"); await act(m, c); ok(d.acts(c, "cardfile").is_empty(), "looked up once")
	seed(4); var books := 0; var tried := 0; var one: Dictionary = d.site(c)
	for q in w._sectors[one["at"]].things.keys():
		if not w._sectors[one["at"]].things[q].get("m", "") in ["bookstack", "bookwall"]: continue
		tried += 1; var had: int = p.manuals.values().reduce(func(a, b): return a + b, 0)
		d.acts(q, "bookstack")[0][1].call(); await work(p); books += int(p.manuals.values().reduce(func(a, b): return a + b, 0) > had)
		ok(d.acts(q, "bookstack").is_empty(), "each shelf once") if tried == 1 else null
	ok(tried >= 8 and books >= 1 and books < tried, "%d books in %d shelves" % [books, tried])
## 놀이터에서 하루에 한 번 웃고, 무덤을 돌보거나 파헤쳐요
func yard2(m) -> void:
	calm(m); m.cycle.set_process(false); var w = m.world; var p = m.player; var d = m.deeds; var c: Vector2i = await by(m, "playpark", ["swings"]); ok(c.x >= 0, "at the swings"); if c.x < 0: return
	p.vit.gloom = 60.0; await act(m, c); ok(p.vit.gloom < 48.0, "a swing helps"); var g: float = p.vit.gloom
	for id in ["merrygo", "springhorse"]: c = await by(m, "playpark", [id]); ok(c.x >= 0, "at " + id); await act(m, c)
	ok(absf(p.vit.gloom - g) < 2.0, "but only once a day"); c = await by(m, "playpark", ["highswing"], "노스게이트"); ok(c.x >= 0, "the tall swing of 노스게이트")
	c = await by(m, "playpark", ["pgtune"], "스톤크릭"); ok(c.x >= 0, "the pipes of 스톤크릭"); await act(m, c)
	seed(9); c = await by(m, "graves", ["gvwhite"], "그레이하버"); ok(c.x >= 0 and d.acts(c, "gvwhite").size() == 2, "at a stone"); p.vit.guilt = 50.0; set_to(p, "water", 1); await act(m, c); ok(p.vit.guilt < 45.0 and p.get_item("water") == 0, "tended: guilt %.0f" % p.vit.guilt)
	var guilt: float = p.vit.guilt; var rose := 0; var one: Dictionary = d.site(c); var dug := 0; var foe: int = m.zombies.get_child_count(); var had: int = p.get_item("silver") + p.get_item("money") + p.get_item("harmonica")
	for q in w._sectors[w.sector_key(c)].things.keys():
		if dug >= 14 or w._sectors[w.sector_key(c)].things[q].get("m", "") != "gvwhite": continue
		dug += 1; p.vit.guilt = 0.0; d.acts(q, "gvwhite")[1][1].call(); await work(p); ok(p.vit.guilt > 10.0 and d.acts(q, "gvwhite").size() == 1, "digging weighs on you, and once is all") if dug == 1 else null
	rose = m.zombies.get_child_count() - foe; ok(dug == 14 and rose >= 1 and rose < 12 and p.get_item("silver") + p.get_item("money") + p.get_item("harmonica") > had, "%d dug, %d got up" % [dug, rose])
	c = await by(m, "graves", ["gvtag"], "파인릿지"); ok(c.x >= 0 and d.acts(c, "gvtag").size() == 1, "nothing to dig under the trees")
## 수영장과 거리의 약국
func swim(m) -> void:
	calm(m); m.cycle.set_process(false); var w = m.world; var p = m.player; var d = m.deeds; var c: Vector2i = await by(m, "swim", ["chlorine"]); ok(c.x >= 0, "at the drum"); if c.x < 0: return
	var had: int = p.get_item("disinfect"); await act(m, c); ok(p.get_item("disinfect") >= had + 2 and d.acts(c, "chlorine").is_empty(), "disinfectant, once")
	c = await by(m, "swim", ["showerwall"]); ok(c.x >= 0, "at the shower"); w.mains = false; w.grid.clear(); set_to(p, "water", 0); p.vit.dirt = 80.0; await act(m, c); ok(p.vit.dirt > 70.0, "dry pipes")
	set_to(p, "water", 2); await act(m, c); ok(p.vit.dirt < 40.0 and p.get_item("water") == 0, "two bottles"); w.mains = true; p.vit.dirt = 80.0; await act(m, c); ok(p.vit.dirt < 40.0, "hot water")
	c = await by(m, "swim", ["divetower"], "스톤크릭"); ok(c.x >= 0, "under the tower"); p.stamina = 100.0; await act(m, c); ok(p.stamina < 90.0, "climbed it")
	c = await by(m, "swim", ["lifechair"]); ok(c.x >= 0 and Sfx.has("whistle"), "at the chair with a whistle"); await act(m, c)
	var wet := 0; var one: Dictionary = d.site(c); for y in 64: for x in 64: wet += int(w.tile_at(one["at"] * 64 + Vector2i(x, y)) == "~")
	ok(wet > 200, "%d cells of water you cannot walk on" % wet)
func drugs(m) -> void:
	calm(m); m.cycle.set_process(false); var w = m.world; var p = m.player; var d = m.deeds; var plan = w.plan; var seen := {}; var where := {}
	for t in plan.towns:
		if not Themes.TOWN.has(t["name"]): continue
		var n := {"drugstore": 0, "herbshop": 0}; var left := 16
		for y in range(-t["r"], t["r"] + 1): for x in range(-t["r"], t["r"] + 1):
			var k := Vector2i(t["x"] + x, t["y"] + y)
			if left <= 0 or not plan.has(k) or plan.kind_at(k) != Region.COM or plan.places.has(k) or absi(hash(k)) % 3: continue
			left -= 1
			for b in Sector.generate(plan, k).buildings: if n.has(b["type"]): n[b["type"]] += 1; where[b["type"]] = where.get(b["type"], k)
		seen[t["name"]] = n
	print(seen); ok(where.size() == 2 and seen["노스게이트"]["herbshop"] > 0 and seen["노스게이트"]["drugstore"] == 0, "herbs in the old quarter, pharmacies elsewhere")
	for no in ["웨스트엔드", "브라이어", "글렌데일"]: ok(seen.get(no, {"drugstore": 0})["drugstore"] == 0, "none in %s" % no)
	if where.size() < 2: return
	p.position = w.center_of(where["herbshop"] * 64 + Vector2i(32, 32)); w.focus(p.position)
	for i in 60:
		await wait(0.1)
		if w._jobs.is_empty() and w._want.is_empty(): break
	calm(m); var at := Vector2i(-1, -1)
	for c in w.furniture:
		if at.x >= 0 or w.furniture[c].get("type", "") != "herbtable": continue
		for q in WorldMap.DIRS:
			if w.is_open(c + q): p.position = w.center_of(c + q); p.near_vehicle = null; d._scan(); if d.what == "herbtable": at = d.near
	ok(at.x >= 0, "beside the pot"); if at.x < 0: return
	set_to(p, "water", 4); set_to(p, "plank", 2); var had: int = p.get_item("painkiller"); d.acts(at, "herbtable")[0][1].call(); await work(p); d.acts(at, "herbtable")[0][1].call(); await work(p); ok(p.get_item("painkiller") == had + 2 and p.get_item("water") == 2 and p.get_item("plank") == 1, "one brew a day")
	var rng := RandomNumberGenerator.new(); rng.seed = 1; var n := range(200).filter(func(_i): return not Buildings.roll(rng, "herbs", 0.3).is_empty()).size(); ok(n > 80 and n < 150, "herb drawers: %d of 200" % n)
