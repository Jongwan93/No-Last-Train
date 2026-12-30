extends "res://tests/base.gd"
## 초대형 트레일러: 군부대에 서 있는지, 끌고 달리는지, 안을 집으로 꾸미는지, 물이 이어지는지 (rig.gd, movers.gd)
func calm(m) -> void:
	m.events.auto = false; m.player.ghost = true
	for z in m.zombies.get_children(): z.queue_free()
func car(m, id: String, kind: String, at: Vector2, dir := 0.0) -> Vehicle:
	var v = m._make_vehicle({"id": id, "kind": kind, "x": at.x, "y": at.y, "dir": dir, "fuel": 900.0, "hp": Vehicle.KINDS[kind]["hp"], "keyed": true}); v.used = true; return v
func work(p) -> void:
	await wait(0.05); if not p._chore.is_empty(): p._chore["need"] = 0.02
	await wait(0.25)
## 군부대마다 견인차와 이어진 채로 하나씩. 안쪽 자리에는 원래 아무것도 없어야 해요
func plan(_m) -> void:
	for sd: int in [777, 12, 99]:
		var p := Region.new(sd); var bases := 0; var pairs := 0
		for n in Rig.SLOTS:
			var k := Rig.key_of(n)
			if Rig.slot_of(k) != n or p.kind_at(k) != Region.WILD or p.places.has(k) or p.sites.has(k) or p.lines.has(k) or p.ports.has(k) or p.roads_at(k) != 0: ok(false, "seed %d slot %d is taken" % [sd, n])
		for k: Vector2i in p.places:
			if p.places[k] != "mil_motor": continue
			bases += 1; var s := Sector.generate(p, k)
			var t: Array = s.vehicles.filter(func(v): return v["kind"] == Rig.KIND); var h: Array = s.vehicles.filter(func(v): return v["kind"] == Rig.PULLER and v.get("tow", "") != "")
			pairs += int(t.size() == 1 and h.size() == 1 and h[0]["tow"] == t[0]["id"] and t[0]["hp"] > 0.0 and h[0]["hp"] > 0.0)
		ok(bases >= 5 and pairs == bases, "seed %d: %d motor pools, %d with a trailer" % [sd, bases, pairs])
		await process_frame
	var s := Sector.generate(Region.new(777), Rig.key_of(0)); var r := Rig.room(0)
	ok(r.end.x > Region.SW * 64 - 10 and r.end.y > Region.SH * 64 - 10 and r.size == Rig.SIZE, "in the far corner of the map, %s" % r)
	var floor_cells := 0
	for y in r.size.y: for x in r.size.x: floor_cells += int(s.tile_at(r.position + Vector2i(x, y)) in ["f", "d"])
	ok(floor_cells == 27 and s.buildings.size() == 1, "%d cells to furnish" % floor_cells)
	for i in 32:
		for id: String in [Rig.KIND, Rig.PULLER]: if not Art.has("v_%s/%d" % [id, i]) or not Art.has("v_%s/%ds" % [id, i]): ok(false, "no picture %s %d" % [id, i])
	ok(true, "drawn from 32 sides")
## 넓은 도로를 끌고 달려요
func haul(m) -> void:
	calm(m); var w = m.world; var p = m.player; p.set_process(false); p.set_physics_process(false); var k: Vector2i = w.plan.places.find_key("mil_motor"); p.position = w.center_of(k * 64 + Vector2i(32, 32)); w.focus(p.position); await wait(1.5); w.focus(p.position); calm(m)
	var v: Vehicle = null; var o: Vehicle = null
	for c in m.vehicles.get_children():
		if c.kind == Rig.PULLER and c.tow_id != "" and w.sector_key(w.cell_of(c.position)) == k: v = c
	ok(v != null, "a hauler in the motor pool"); if v == null: return
	await wait(0.3); o = v.tow; ok(o != null and o.kind == Rig.KIND and not o._parked.is_empty(), "with the trailer on"); if o == null: return
	m.garage.unhitch(v); ok(v.tow == null and m.garage.trailable(v) == o, "it comes off")
	var truck := car(m, "t1", "truck", v.position + Vector2(0, 5000)); truck.position = v.position; ok(m.garage.trailable(truck) != o, "an ordinary truck cannot take it"); truck.free()
	var said: String = m.garage.hitch(v, o); ok(v.tow == o and o.towed_by == v, "and back on: " + said)
	# 빈 들판에서 몰아 봐요
	for c in m.vehicles.get_children(): if c != v and c != o: c.free()
	for q in w._sectors.values():      # 둘레를 모두 빈 아스팔트로
		q.tiles.fill("."); q.edge.fill(0); q.roof.fill(0); q.things.clear()
	var way := v.heading; p.near_vehicle = v; v.keyed = true; p.prof["drive"] = 3; v.cond = {"engine": 1.0, "tires": 1.0, "battery": 1.0}; v.fuel = 900.0; p.vehicle = v; v.rider = p; v.update_parking(); await wait(0.1)
	var from := v.position; var worst := 0.0; var bend := 0.0
	for i in 480:
		v.step(1.0 / 60.0, 1.0, 0.35 if i > 200 else 0.0)
		var pin := o.position + o.heading * Rig.PIN * 48.0; worst = maxf(worst, pin.distance_to(v.position - v.heading * Rig.FIFTH * 48.0)); bend = maxf(bend, absf(v.heading.angle_to(o.heading)))
	print("ran %.0f, pin off by %.2f, bend %.2f, turned %.2f" % [v.position.distance_to(from), worst, bend, absf(way.angle_to(v.heading))])
	ok(v.position.distance_to(from) > 700.0 and worst < 1.0 and bend > 0.1 and bend < 1.2, "it pulls away and stays on the pin")
	var top := 0.0
	for i in 240: v.step(1.0 / 60.0, -1.0, 0.0); top = minf(top, v.speed)
	ok(top < -20.0, "it backs up (%.0f)" % top)
	# 앞은 지나가도 꼬리가 벽에 걸리면 못 가요
	v.heading = Vector2.RIGHT; o.heading = Vector2.RIGHT; v.speed = 0.0; o.position = v.position - Vector2.RIGHT * (Rig.FIFTH + Rig.PIN) * 48.0; v.pull(); var tail: Vector2i = w.cell_of(o.position + Vector2(-4.6, 0.8) * 48.0) + Vector2i(1, 0)
	w.set_tile(tail, "#"); from = v.position; for i in 200: v.step(1.0 / 60.0, 1.0, 0.0)
	ok(v.position.distance_to(from) < 60.0, "a wall holds the tail (%.0f)" % v.position.distance_to(from)); await process_frame
## 들어가서 꾸미고, 저장하고, 나와요
func home(m) -> void:
	calm(m); var w = m.world; var p = m.player; p.set_process(false); w.focus(p.position); await wait(0.5); calm(m)
	var v := car(m, "big1", Rig.KIND, p.position + Vector2(0, 90)); await wait(0.1); p.near_vehicle = v; var out: Vector2 = p.position
	ok(p.use_vehicle() and w.aboard and m.rig.inside() == "big1", "E goes inside"); var r := Rig.room(0)
	ok(r.has_point(w.cell_of(p.position)), "to the corner of the map %s" % w.cell_of(p.position)); await wait(0.6); p._look_around()
	ok(w.zone_of(w.cell_of(p.position)) >= 0 and w.is_indoor(w.cell_of(p.position)) and p.sheltered(), "closed, roofed and safe")
	ok(w.on_map(p.position).distance_to(v.position) < 1.0 and w.place_name(p.position) == "트레일러 안", "the map still points at the trailer"); ok(w.is_loaded(w.sector_key(w.cell_of(v.position))), "whose place stays loaded")
	ok(m.rig.at_door(), "standing at the door")
	# 있던 가구를 들어 옮기기
	var c := r.position + Vector2i(10, 0); p.position = w.center_of(c + Vector2i.DOWN); p.facing = Vector2i.UP; p._look_around(); ok(Movers.target(p) == c, "the locker can be lifted"); ok(Movers.lift(p), "X lifts"); p.set_process(true); await work(p); p.set_process(false)
	ok(p.hauling.get("type", "") == "locker" and w.tile_at(c) == "f" and not w.furniture.has(c) and int(p.hauling["items"].get("bandage", 0)) == 2, "in my arms with what was in it"); ok(not p._can_fight(), "no fighting like this")
	p.facing = Vector2i.LEFT; var to := c + Vector2i(-1, 1); ok(Movers.can_put(p), "room for it"); p.unload_arms(); ok(p.hauling.is_empty() and w.furniture[to]["type"] == "locker" and w.tile_at(to) == "u", "and down again")
	# 짜 맞추기
	p.position = w.center_of(r.position + Vector2i(4, 1)); p.facing = Vector2i.DOWN; p.planks = 40; p.bandages = 5; p.parts = 9; p.scrap = 9
	for i in p.build_list().size(): if p.build_list()[i]["id"] == "f:bed": p.build_index = i
	p.try_build(); var bed := r.position + Vector2i(4, 2); ok(w.furniture.get(bed, {}).get("type", "") == "bed" and int(w.furniture[bed]["rot"]) == 2 and p.planks == 35, "a bed against the wall"); p._look_around(); ok(p.near_bed == bed, "to sleep in")
	p.facing = Vector2i.UP; for i in p.build_list().size(): if p.build_list()[i]["id"] == "N": p.build_index = i
	p.try_build(); ok(w.tile_at(r.position + Vector2i(4, 0)) == "N", "and a storage box")
	# 밖에 버린 좀비 떼
	m._spawn_raid(10, "x"); ok(m.rig.siege > 0 and m.zombies.get_children().filter(func(z): return r.grow(9).has_point(w.cell_of(z.position))).is_empty(), "raids stay outside")
	# 저장했다가 다시
	ok(SaveGame.write(m), "saved inside"); p.position = out; ok(SaveGame.read(m), "loaded"); await wait(0.8); w = m.world
	ok(w.aboard and m.rig.inside() == "big1" and w.furniture.get(bed, {}).get("type", "") == "bed" and w.furniture.get(to, {}).get("type", "") == "locker" and w.tile_at(c) == "f", "everything where I left it")
	p.position = w.center_of(r.position + Rig.DOOR); p._look_around(); m.rig.siege = 4; ok(m.rig.touch(), "E goes out"); await wait(0.2)
	ok(not w.aboard and p.position.distance_to(out) < 700.0 and w.can_stand(p.position, 10.0, 0), "beside the trailer (%.0f away)" % p.position.distance_to(out)); await wait(0.7); v = null
	for x in m.vehicles.get_children(): if x.id == "big1": v = x
	ok(v != null and v.gap_to(p.position) < 150.0, "which is still there"); if v == null: return
	# 다른 데 세워도 그 옆으로 나와요. 두 번째 트레일러는 다른 방이에요
	v.position += Vector2(2400, 0); p.position = v.position + Vector2(0, 90); w.focus(p.position); await wait(0.6); m.rig.enter(v); await wait(0.5); ok(w.furniture.get(bed, {}).get("type", "") == "bed", "the same room after a move"); m.rig.leave(); ok(p.position.distance_to(v.position) < 700.0, "and out at the new spot")
	var two := car(m, "big2", Rig.KIND, p.position + Vector2(0, 400)); m.rig.enter(two); await wait(0.5); ok(m.rig.inside() == "big2" and int(m.rig.homes["big2"]["slot"]) == 1 and w.tile_at(Rig.room(1).position + Vector2i(4, 2)) == "f", "another trailer, another room"); m.rig.leave()
## 물: 호스, 탱크, 세면대와 욕조와 변기
func water(m) -> void:
	calm(m); var w = m.world; var p = m.player; p.set_process(false); Era.id = "now"; w.focus(p.position); await wait(0.5); calm(m); var g = m.rig
	var v := car(m, "big1", Rig.KIND, p.position); await wait(0.1); g.enter(v); await wait(0.4); var r := Rig.room(0)
	p.position = w.center_of(r.position + Vector2i(1, 1)); p.facing = Vector2i.UP; p._look_around(); ok(m.home.water_near() == "tap" and m.home.tap_left(p.near_furniture) == 0, "a dry sink")
	p.position = w.center_of(r.position + Vector2i(0, 1)); p._look_around(); ok(g.touch() and p._chore.is_empty(), "a dry toilet"); g.leave(); await wait(0.3)
	# 강가에 세우기 (가까운 집의 수도는 치우고)
	for c in w.furniture.keys(): if Homestead.TAPS.has(w.furniture[c]["type"]) and w.center_of(c).distance_to(v.position) < 1400.0: w.take_furniture(c)
	var river := Vector2i(-1, -1); var here: Vector2i = w.cell_of(v.position); w.set_tile(here + Vector2i(0, 4), "~"); river = here + Vector2i(0, 4); ok(g.source(v).get("kind", "") == "river", "water within reach"); print(g.connect_hose(v)); ok(g.homes["big1"]["hose"]["kind"] == "river", "hose in the river")
	g.homes["big1"]["at"] = w.now - 200.0; g._fill(g.homes["big1"]); ok(g.homes["big1"]["water"] > 30.0 and g.homes["big1"]["raw"], "the tank fills (%.0f)" % g.homes["big1"]["water"])
	g.enter(v); await wait(0.4); p.position = w.center_of(r.position + Vector2i(1, 1)); p.facing = Vector2i.UP; p._look_around(); var a = m.home.water_ask(); m.open_ask(a); ok(a.left() > 30 and a.kind() == "rawwater", "murky water from the tap: " + a.text().split("\n")[2])
	p.stuff["bottle"] = 3; var had: int = g.left(); a.pressed(2, false); ok(p.stuff.get("rawwater", 0) == 3 and g.left() <= had - 2, "bottled"); p.vit.dirt = 80.0; a.pressed(3, false); ok(p.vit.dirt < 60.0, "washed"); m.ask = null
	p.position = w.center_of(r.position + Vector2i(0, 1)); p.facing = Vector2i.UP; p._look_around(); had = g.left(); p.set_process(true); ok(g.touch(), "the toilet"); await work(p); p.set_process(false); ok(g.left() < had, "flushes"); g.leave(); await wait(0.2)
	# 움직이면 빠져요
	v.position += Vector2(200, 0); await wait(0.6); ok(g.homes["big1"]["hose"].is_empty(), "driving off pulls the hose")
	# 부어 넣기, 홈통, 살아 있는 수도
	p.stuff["water"] = 5; p.stuff.erase("rawwater"); p.position = v.position; had = int(g.homes["big1"]["water"])
	for x in g.acts(v): if String(x[0]).begins_with("가진 물"): x[1].call()
	ok(int(g.homes["big1"]["water"]) == had + 5, "poured by hand"); g.homes["big1"]["gutter"] = true; var t0: float = w.now; var before: float = g.homes["big1"]["water"]
	var wet := t0
	while Weather.rain_at(wet, w.seed) < 0.4 and wet < t0 + 400000.0: wet += 200.0
	w.now = wet + 600.0; g.homes["big1"]["at"] = wet; g._fill(g.homes["big1"]); ok(g.homes["big1"]["water"] > before, "rain runs in (%.1f)" % (g.homes["big1"]["water"] - before)); w.now = t0
	Era.id = "first"; w.set_tile(here + Vector2i(4, 4), "f"); w.set_furniture(here + Vector2i(4, 4), {"type": "sink", "rot": 0, "searched": true, "items": {}}); w.set_tile(river, "."); ok(g.source(v).get("kind", "") == "main", "a living tap"); g.homes["big1"]["water"] = 0.0; g.homes["big1"]["raw"] = false; g.connect_hose(v); g.homes["big1"]["at"] = w.now - 900.0; g._fill(g.homes["big1"]); ok(g.homes["big1"]["water"] >= Rig.TANK - 0.1 and not g.homes["big1"]["raw"], "fills it clean"); Era.id = "now"
