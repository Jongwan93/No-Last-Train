extends "res://tests/indoors.gd"
## 설계도와 낡음, 집 손보기를 맡은 주민 (blueprint.gd, upkeep.gd)
func finish(m) -> void:
	if m.player.working(): m.player._chore["t"] = 999.0; m.player._work_chore(0.01)
	m.player.building = false
func clearing(m) -> Vector2i:
	var w = m.world; m.cycle.set_process(false); m.weather.set_process(false); w.darkness = 0.0; w.rain = 0.0; w.gale = 0.0; for z in m.zombies.get_children(): z.free()
	var o := field(m) + Vector2i(2, 0); for y in range(-3, 12): for x in range(-4, 10): w.set_tile(o + Vector2i(x, y), ",")
	return o
func draft(m) -> void:
	var p = await gear(m); var w = m.world; var o := clearing(m); p.planks = 300; p.stuff["nails"] = 900
	for id in Blueprint.SHAPES:
		var plan := Blueprint.layout(Blueprint.SHAPES[id], o, Vector2i.DOWN); var doors := 0; for k in plan: doors += int(plan[k] in ["door", "shutter", "ygate"])
		ok(doors >= 1, "%s: %d pieces, %d doors" % [id, plan.size(), doors])
	Blueprint.mat = "brick"; make(m, "b:hut", o, Vector2i.DOWN); finish(m); ok(w.plots.size() == 3 * 3 * 2 + 12, "a hut in chalk: %d, %s" % [w.plots.size(), heard]); Blueprint.mat = "wood"
	var door := Carpentry.key(o, Vector2i.DOWN); ok(w.plots.get(Vector4i(door.x, door.y, door.z, 0), {}).get("id", "") == "door", "the door is in front of me"); ok(w.plots[Vector4i(door.x, door.y, door.z, 0)]["m"] == "brick", "in brick")
	ok(w.built.is_empty() and w.slabs.is_empty() and w.walkable(o + Vector2i(0, 1), 0), "only chalk")
	var s = w._sector_at(o); var back := Sector.from_snapshot(s.key, JSON.parse_string(JSON.stringify(w._snapshot(s)))); ok(back.extra["own"]["plots"].size() == w.plots.size(), "written down")
	make(m, "b:rub", o, Vector2i.DOWN); finish(m); ok(w.plots.is_empty(), "wiped off: " + heard)
	Blueprint.drawing = true; var planks: int = p.planks; make(m, "c:wall", o, Vector2i.RIGHT); ok(w.plots.size() == 1 and w.built.is_empty() and p.planks == planks, "one wall in chalk"); make(m, "c:wall", o, Vector2i.RIGHT); ok(w.plots.is_empty(), "and off"); make(m, "c:wall", o, Vector2i.RIGHT); Blueprint.drawing = false
	p.position = w.center_of(o); p.facing = Vector2i.RIGHT; ok(Blueprint.hint(p).contains("판자벽"), Blueprint.hint(p)); Blueprint.use(p); finish(m); ok(w.built.has(Carpentry.key(o, Vector2i.RIGHT)) and w.plots.is_empty() and p.planks < planks, "built as drawn")
	w.set_tile(o + Vector2i(0, 3), "~"); make(m, "b:hut", o, Vector2i.DOWN); ok(heard.contains("모자란다") and w.plots.is_empty(), heard)
## 비바람에 상하고, 새고, 손보기
func weathered(m) -> void:
	var p = await gear(m); var w = m.world; var o := clearing(m); m.upkeep.set_process(false); lodge(w, o, 3); var e := Carpentry.key(o, Vector2i.UP); Upkeep.weather(w); ok(w.built[e]["hp"] == Carpentry.max_hp(w.built[e]), "new")
	Carpentry.raise(w, o + Vector2i(1, 1), Vector2i.RIGHT, "wall"); Carpentry.raise(w, o + Vector2i(5, 0), Vector2i.UP, "wall", "brick"); Upkeep.weather(w); w.now += 7200.0 * 10.0; Upkeep.weather(w); var k: float = w.built[e]["hp"] / 240.0; ok(k > 0.75 and k < 0.85, "ten days: %.2f" % k)
	var f := Carpentry.key(o + Vector2i(5, 0), Vector2i.UP); ok(w.built[f]["hp"] / Carpentry.max_hp(w.built[f]) > 0.95, "brick keeps"); ok(w.built[Carpentry.key(o + Vector2i(1, 1), Vector2i.RIGHT)]["hp"] == 240.0, "inner walls stay dry")
	w.rain = 1.0; for i in 6: w.now += 7200.0 * 15.0; Upkeep.weather(w)
	ok(absf(w.built[e]["hp"] / 240.0 - Upkeep.LEAST) < 0.01, "weather alone never fells it"); ok(Upkeep.leaks(w, o), "the roof leaks"); ok(Upkeep.damp(w, Decor.room(w, o)) == 1.0, "a damp room")
	p.planks = 30; p.stuff["nails"] = 60; p.position = w.center_of(o); p.facing = Vector2i.UP; ok(Upkeep.hint(p).contains("손보기"), Upkeep.hint(p)); Upkeep.use(p); finish(m); ok(w.built[e]["hp"] / 240.0 > 0.9, "mended the wall")
	ok(Upkeep.hint(p).contains("지붕"), Upkeep.hint(p)); Upkeep.use(p); finish(m); ok(not Upkeep.leaks(w, o) and w.slabs[o].has("roof"), "and the roof"); Carpentry.strip(w, o, "roof"); ok(not w.slabs[o].has("w") and not w.slabs[o].has("worn"), "nothing left behind")
## 주민이 보관함에서 재료를 날라 고치고 지어요
func helper(m) -> void:
	var p = await gear(m); var w = m.world; var o := clearing(m); lodge(w, o, 4); var home: Vector2i = o + Vector2i(0, 0); w.place_facility(home, "D"); w.place_facility(o + Vector2i(3, 0), "N"); w.set_resident(home, "준호"); await rest(20)
	var who = null; for r in m.residents.get_children(): if r.bed == home: who = r
	ok(who != null, "lives here"); if who == null: return
	p.position = w.center_of(o + Vector2i(1, 3)); var said: String = m._bed_key(7, home); ok(who.role() == 3, said); var box: Dictionary = w.facilities[o + Vector2i(3, 0)]["items"]; box["plank"] = 60; box["nails"] = 200; box["scrap"] = 9
	var e := Carpentry.key(o + Vector2i(2, 0), Vector2i.UP); w.built[e]["hp"] = 60.0; Engine.time_scale = 4.0
	for i in 40:
		await rest(30); if w.built[e]["hp"] > 150.0: break
	ok(w.built[e]["hp"] > 150.0 and box["plank"] == 59, "mended by hand: %d, %d planks, %s" % [w.built[e]["hp"], box["plank"], who.job.get("step", "-")])
	for x in 2: Blueprint._put(w, Vector4i(o.x + x, o.y + 7, 0, 1), "floor", "wood"); Blueprint._put(w, Vector4i(o.x + x, o.y + 7, 0, 0), "wall", "wood")
	for i in 150:
		await rest(30); if w.plots.is_empty(): break
	Engine.time_scale = 1.0; ok(w.plots.is_empty() and w.tile_at(o + Vector2i(0, 7)) == "f" and w.built.has(Vector3i(o.x + 1, o.y + 7, 0)), "went out and built it: %s left, %s, at %s, ban %s, door %s" % [w.plots, who.job, w.cell_of(who.position) - o, m.upkeep._ban, w.now])
	ok(box.get("plank", 0) < 59, "out of the box: %d" % box.get("plank", 0)); box.clear(); ok(m.upkeep.pick(who).is_empty(), "nothing to do")
