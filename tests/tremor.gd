extends "res://tests/base.gd"
## 맞은 것의 흔들림과 문이 여닫히는 움직임 (tremor.gd)
func boot() -> Node: return super.boot()
func frames(n: int) -> void:
	for i in n: await process_frame
func _door(w) -> Vector2i:
	for b in w.buildings.values():
		if not Buildings.thin(b["type"]): continue
		for x in range(b["x"], b["x"] + b["w"]):
			var c := Vector2i(x, b["y"] + b["h"] - 1)
			if w.tile_at(c) == "d" and Sector.leaf_of(w.edge_of(c)) == 1 and w.walkable(c + Vector2i.DOWN, 0) and w.walkable(c + Vector2i.UP, 0): return c
	return Vector2i(-1, -1)
## 문: 두드리면 덜컹거리다 멎고, 맞은 만큼 금이 가고, 여닫을 때 돌아가요
func doors(m) -> void:
	var w = m.world; var v = m.view; var t: Tremor = v.tremor; var c := _door(w); ok(c.x >= 0, "a front door %s" % c); m.player.position = w.center_of(c + Vector2i.DOWN); await frames(20)
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
	v.set_process(false); ok(t.at(c) == 0.0 and t.live.is_empty(), "still"); var bits: int = v._bits.size()
	w.jolted.emit(c, 0.42); ok(absf(t.at(c)) > 0.3 and v._bits.size() == bits, "a knock trembles, no dust"); var soft := absf(t.at(c))
	w.damage_barrier(c, 8.0); ok(absf(t.at(c)) > soft and v._bits.size() > bits, "a fist shakes it harder and dust falls"); t.tick(); ok(t.marks.has(c), "drawn over the wall"); await frames(2)
	var most := 0.0; var turned := 0; var was := t.at(c)
	for i in 30: v._time += 0.02; var now := t.at(c); turned += int(now * was < 0.0); was = now; most = maxf(most, absf(now)) if i > 8 else most
	ok(turned >= 4 and most < 0.4 and t.at(c) == 0.0, "back and forth %d times, then quiet" % turned); t.tick(); ok(t.live.is_empty() and t.scars(c) == 0, "forgotten")
	w.damage_barrier(c, 36.0); var one := t.scars(c); w.damage_barrier(c, 46.0); ok(one >= 1 and t.scars(c) > one, "cracks %d then %d" % [one, t.scars(c)]); v.queue_redraw(); await frames(2)
	m.player.position = w.center_of(c + Vector2i.UP); v.set_process(true); await frames(20); v.set_process(false); w.damage_barrier(c, 1.0); v.queue_redraw(); await frames(2); ok(v.rooms.on, "and from the inside")
	w.door_hp.erase(c); ok(w.toggle_door(c) and t.turn(c) == 0.0, "starts shut"); v._time += 0.06; ok(t.turn(c) > 0.3 and t.turn(c) < 1.0, "half way %.2f" % t.turn(c)); v.queue_redraw(); await frames(2)
	v._time += 0.2; t.tick(); ok(t.turn(c) == -1.0, "open"); w.toggle_door(c); v._time += 0.06; ok(t.turn(c) < 0.7 and t.turn(c) > 0.0, "and shut again"); v.set_process(true); await frames(20)
	var z: Zombie = m.make_zombie_at(w.center_of(c + Vector2i.DOWN), "walker"); await frames(1); z._bash = 0.0; t.live.clear(); z._bash_at(0.1, c); ok(absf(t.at(c)) > 0.5, "the dead pound on it")
## 다른 것: 바리케이드, 나무, 세워 둔 차, 내 벽, 여러 칸짜리 물건
func things(m) -> void:
	var w = m.world; var v = m.view; var t: Tremor = v.tremor; var c: Vector2i = w.cell_of(m.player.position); v.set_process(false)
	var mesh := IsoView.Mesh2.new(); mesh.pts = PackedVector2Array([Vector2(0, 100), Vector2(0, 60), Vector2(0, 20)]); t.sway(mesh, 0, 100.0, 1.0); ok(mesh.pts[0].x == 0.0 and mesh.pts[1].x > 1.0 and mesh.pts[2].x > mesh.pts[1].x, "rooted at the foot")
	w.set_tile(c + Vector2i(2, 0), "B"); w.barricade_hp[c + Vector2i(2, 0)] = WorldMap.BARRICADE_HP; w.damage_barrier(c + Vector2i(2, 0), 5.0); ok(t.at(c + Vector2i(2, 0)) != 0.0, "a barricade"); w.set_tile(c + Vector2i(0, 2), "t"); w.jolted.emit(c + Vector2i(0, 2), 0.8); ok(t.live.size() == 2, "a tree")
	var e := Vector3i(c.x, c.y, 0); w.jolted.emit(e, 1.0); ok(t.at(e) == 1.0, "a wall of mine")
	var spot: Vector2 = w.center_of(c + Vector2i(-6, 0)); var car: Vehicle = m._make_vehicle({"id": "shook", "kind": "car", "x": spot.x, "y": spot.y, "dir": 0.0, "fuel": 5.0, "hp": 80.0, "air": false, "tint": 0, "level": 0, "shells": 0, "cargo": {}, "fate": ""})
	await frames(2); car.update_parking(); ok(w.parked.values().has(car), "parked"); if w.parked.values().has(car): w.damage_barrier(w.parked.find_key(car), 5.0); ok(t.live.has(car), "a parked car rocks as a whole")
	v.queue_redraw(); await frames(3); v._time += 1.0; t.tick(); ok(t.live.is_empty(), "all quiet"); v.set_process(true); await frames(3)
