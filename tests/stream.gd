extends SceneTree
## 지도를 끊김 없이 올리는 일과 좀비 떼의 길찾기 시험
##   --headless --path . -s res://tests/stream.gd -- zones|crowd|spread|rocks|rows
var bad := 0
func ok(cond: bool, text: String) -> void:
	print(("PASS " if cond else "FAIL ") + text)
	if not cond: bad += 1
func _initialize() -> void:
	await process_frame
	await call("part_" + OS.get_cmdline_user_args()[0])
	quit(1 if bad > 0 else 0)
func make_world(pos_key: Vector2i = Vector2i(-1, -1)) -> WorldMap:
	var w := WorldMap.new(); w.seed = 777; root.add_child(w); w.set_process(false)
	if pos_key.x >= 0: w.focus(w.center_of(pos_key * 64 + Vector2i(32, 32)))
	return w

## 지금 있는 안전 구역들을 비교할 수 있는 글자로
func zones_text(w: WorldMap) -> String:
	var out: Array = []
	for id: int in w._zones:
		var z: Dictionary = w._zones[id]
		var c: Array = z["cells"].duplicate(); c.sort()
		var b: Array = z["walls"].duplicate(); b.sort()
		out.append("%s|%s|%s|%s" % [c, b, z["trader"], z["mine"]])
	out.sort()
	return "\n".join(out)

## 다른 스레드에서 미리 찾은 안전 구역이, 지도 위에서 처음부터 훑은 결과와 같아야 해요.
func part_zones() -> void:
	var w := make_world()
	var spots: Array = [w.plan.start_key]
	for k: Vector2i in w.plan.places:
		if spots.size() < 7: spots.append(k)
	var total := 0; var traders := 0
	for spot: Vector2i in spots:
		w.focus(w.center_of(spot * 64 + Vector2i(32, 32)))
		while not w._far.is_empty(): w._evict(w._far.pop_back())
		var fast := zones_text(w)
		for id: int in w._zones.keys(): w._drop_zone(id)
		for key: Vector2i in w._sectors:
			w._sectors[key].zoned = false
			if w._sectors[key].built: w._zone_pass(w._sectors[key])
		var slow := zones_text(w)
		total += w._zones.size(); traders += w._settlements.size()
		if fast != slow: ok(false, "안전 구역이 달라요: %s" % spot)
	ok(total > 100, "안전 구역 %d개를 비교했고 모두 같아요 (상인 거점 %d개)" % [total, traders])
	# 바리케이드로 막은 곳은 기억해 뒀다가 다시 올려도 내 거점이에요.
	var home := w.center_of(w.start_cell); w.focus(home)
	var cell := Vector2i(-1, -1)
	for id: int in w._zones:
		var z: Dictionary = w._zones[id]
		for d: Vector2i in z["walls"]:
			if w.tile_at(d) == "d" and not z["trader"] and w.sector_key(d) == w.plan.start_key: cell = d
	w.toggle_door(cell); ok(w.place_barricade(cell), "문 자리에 바리케이드를 놓았어요")
	var before := zones_text(w)
	var key := w.sector_key(cell)
	w._evict(key); ok(w.tile_at(cell) == " ", "구역을 치웠어요")
	w._center = Vector2i(-9999, -9999); w.focus(home)
	ok(w.tile_at(cell) == "B" and w._sectors[key].zoned, "바리케이드가 있는 채로 다시 올라왔어요")
	ok(zones_text(w) == before, "안전 구역도 그대로예요")

## 길 지도로 간 걸음 수가, 하나씩 따로 찾은 길과 같아야 해요.
func part_crowd() -> void:
	var w := make_world(); w.focus(w.center_of(w.start_cell))
	w._kept.clear()          # 상인의 거점을 돌아가는 것은 people:siege에서 따로 봐요
	var goal := w.center_of(w.start_cell)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var tried := 0; var same := 0; var waits := 0; var most := 0
	while tried < 25:
		var from := w.start_cell + Vector2i(rng.randi_range(-18, 18), rng.randi_range(-18, 18))
		if not w.walkable(from, 0) or from == w.start_cell: continue
		tried += 1
		var a := await walk(w, w.center_of(from), goal, false)
		var b := await walk(w, w.center_of(from), goal, true)
		waits += b.y
		if a.x == b.x: same += 1
		most = maxi(most, w._spent)
	ok(same == tried, "길이가 같은 길 %d/%d (기다린 횟수 %d)" % [same, tried, waits])
	ok(w._flows.size() <= 12, "길 지도가 끝없이 쌓이지 않아요 (%d개)" % w._flows.size())
	# 한 프레임에 찾는 양에 한도가 있어요: 아주 많은 좀비가 한꺼번에 물어봐도
	await process_frame
	w._forget_paths()
	var later := 0
	for i in 300:
		var c := w.start_cell + Vector2i(rng.randi_range(-25, 25), rng.randi_range(-25, 25))
		if w.walkable(c, 0) and w.crowd_step(w.center_of(c), goal + Vector2(48 * (i % 9), 0), 0, true) == WorldMap.LATER: later += 1
	ok(w._spent <= WorldMap.PATH_BUDGET + 2100, "한 프레임에 살펴본 칸 %d개 (미룬 좀비 %d마리)" % [w._spent, later])
	# 길이 막히면 바로 새 길을 찾아요 (옛 길 지도를 계속 쓰면 안 돼요)
	await process_frame
	var spot := w.start_cell + Vector2i(1, 0)
	if w.walkable(spot, 0) and w.walkable(spot + Vector2i(1, 0), 0):
		w.crowd_step(w.center_of(spot + Vector2i(1, 0)), goal, 0, true)
		w.place_barricade(spot)
		await process_frame
		var step := w.crowd_step(w.center_of(spot + Vector2i(1, 0)), goal, 0, true)
		ok(step != WorldMap.LATER and w.cell_of(step) != spot, "막은 칸으로는 안 가요")

func walk(w: WorldMap, pos: Vector2, goal: Vector2, crowd: bool) -> Vector2i:
	var n := 0; var waits := 0
	while w.cell_of(pos) != w.cell_of(goal) and n < 300:
		var to := w.crowd_step(pos, goal, 0, true) if crowd else w.next_step(pos, goal)
		if to == WorldMap.LATER:
			waits += 1
			await process_frame
			if waits > 200: return Vector2i(-1, waits)
			continue
		if to.distance_to(pos) < 1.0: break
		pos = to; n += 1
	return Vector2i(n, waits)

## 먼 구역은 한 프레임에 하나씩만 치우고, 결국 다 치워요.
func part_spread() -> void:
	var w := make_world(); w.focus(w.center_of(w.start_cell)); w.set_process(true)
	for i in 400:
		await process_frame
		if w._want.is_empty() and w._jobs.is_empty(): break
	ok(w._sectors.size() >= 20, "둘레 구역이 미리 올라와요 (%d개)" % w._sectors.size())
	w.focus(w.center_of((w.plan.start_key + Vector2i(5, 0)) * 64 + Vector2i(32, 32)))
	var most := 0; var was := w._sectors.size()
	for i in 600:
		await process_frame
		most = maxi(most, absi(w._sectors.size() - was)); was = w._sectors.size()
		if w._want.is_empty() and w._jobs.is_empty() and w._far.is_empty(): break
	ok(most <= 1, "한 프레임에 하나씩만 올리거나 치워요 (%d)" % most)
	var far := w._sectors.keys().filter(func(k: Vector2i) -> bool: return not w._near(k))
	ok(far.is_empty(), "먼 구역은 다 치웠어요")
	ok(w.tile_at(w.start_cell) == " ", "처음 자리도 치워졌어요")

## 바위는 산에서 무리 지어 솟고, 구역의 경계에서 끊기지 않고, 동네 옆에는 거의 없어요.
func part_rocks() -> void:
	var plan := make_world().plan
	var hills: Array[Vector2i] = []; var edge: Array[Vector2i] = []
	for y in range(2, 330): for x in range(2, 330):
		var k := Vector2i(x, y)
		if plan.kind_at(k) != Region.WILD or plan.is_wet(k) or plan.rockiness(x * 64 + 32, y * 64 + 32) < 20: continue
		var town := false
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: town = town or plan.kind_at(k + d) != Region.WILD
		if town: edge.append(k)
		else: hills.append(k)
	ok(hills.size() >= 20, "바위산이 있어요 (구역 %d개, 동네 옆 %d개)" % [hills.size(), edge.size()])
	var n := 0; var pals := 0; var most := 0
	for i in 20:
		var s := Sector.generate(plan, hills[i * hills.size() / 20]); var here := 0
		for y in range(1, 63): for x in range(1, 63):
			if s.tiles[y * 64 + x] != "R": continue
			here += 1
			for d: int in [-1, 1, -64, 64]: pals += int(s.tiles[y * 64 + x + d] == "R")
		n += here; most = maxi(most, here)
	ok(n > 20 * 30, "산에는 바위가 있어요 (구역마다 평균 %d칸)" % (n / 20))
	ok(most < 62 * 62 / 3, "그래도 걸어 다닐 데가 넉넉해요 (가장 많은 곳 %d칸)" % most)
	ok(pals > n * 1.6, "바위는 무리 지어 있어요 (바위 하나 옆에 평균 %.1f개)" % (float(pals) / n))
	var close := 0; var by_town := 0
	for i in mini(20, edge.size()):
		var k := edge[i * edge.size() / mini(20, edge.size())]; var s := Sector.generate(plan, k)
		for y in 64: for x in 64:
			if s._far_from_town(plan, Vector2(k * 64 + Vector2i(x, y))) < 0.08: by_town += 1; close += int(s.tiles[y * 64 + x] == "R")
	ok(edge.is_empty() or close * 100 < by_town, "동네와 맞닿은 데에는 바위가 거의 없어요 (%d칸 가운데 %d칸)" % [by_town, close])
	# 경계를 넘는 무리: 양쪽에서 따로 만들어도 이어져요
	var cross := 0; var line := 0; var cross_in := 0; var line_in := 0
	for i in 60:
		var k := hills[i * hills.size() / 60]
		if plan.kind_at(k + Vector2i.RIGHT) != Region.WILD: continue
		var a := Sector.new(k)._outcrops(plan); var b := Sector.new(k + Vector2i.RIGHT)._outcrops(plan)
		for y in 64:
			if a.has(y * 64 + 63):
				line += 1; cross += int(b.has(y * 64))
			if a.has(y * 64 + 31):
				line_in += 1; cross_in += int(a.has(y * 64 + 32))
	var at_edge := float(cross) / maxi(line, 1); var inside := float(cross_in) / maxi(line_in, 1)
	ok(line > 200 and at_edge > inside - 0.1, "무리가 구역의 경계에서 끊기지 않아요 (이어진 비율: 경계 %.2f, 한가운데 %.2f, %d칸)" % [at_edge, inside, line])

## 화면은 "그릴 것이 있는 칸"의 목록만 보고 그려요. 지도가 바뀌어도 빠뜨리는 칸이 없어야 해요.
func missing(w: WorldMap) -> Array:
	var out := []
	for key: Vector2i in w._sectors:
		var s: Sector = w._sectors[key]
		if not s.rails_known: Boating.rail_map(w, s)
		if not s.busy_known: s.find_busy()
		var has := {}
		for d in s.busy.size():
			var last := -1
			for x in s.busy[d]:
				if x <= last: out.append("차례 %s" % key)
				last = x; has[(d - x) * 64 + x] = true
		for i in 4096:
			var c := key * 64 + Vector2i(i & 63, i >> 6)
			var want: bool = s.roof[i] > 0 or IsoView.PROPS.contains(s.tiles[i]) or "TWGPSDAKL".contains(s.tiles[i]) or Homestead.BLANK.has(s.tiles[i]) or s.rails.has(c) or s.paving[i] == Sector.PIER
			if want and not has.has(i): out.append("%s %s" % [c, s.tiles[i]])
	return out
func part_rows() -> void:
	var w := make_world(); w.focus(w.center_of(w.start_cell))
	var gone := missing(w); ok(gone.is_empty(), "처음부터 빠진 칸이 없어요 %s" % [gone.slice(0, 5)])
	var spot := Vector2i(-1, -1)
	for r in 400:
		var c: Vector2i = w.start_cell + Vector2i(r % 20 - 10, r / 20 - 10)
		if w.tile_at(c) == "." and w.walkable(c, 0) and w.thing_at(c).is_empty(): spot = c; break
	ok(spot.x >= 0 and w.place_barricade(spot), "빈 땅에 바리케이드를 놓았어요")
	ok(missing(w).is_empty(), "놓은 것도 바로 목록에 있어요")
	for i in 20: w.damage_barrier(spot, 100.0)
	ok(w.tile_at(spot) != "B", "부서졌어요")
	ok(w.put_thing(spot, {"id": "heap_boards", "rot": 0}) and missing(w).is_empty(), "새로 놓은 물건도 목록에 있어요")
	var key := w.sector_key(spot)
	w._evict(key); w._center = Vector2i(-9999, -9999); w.focus(w.center_of(w.start_cell))
	ok(w._sectors.has(key) and missing(w).is_empty(), "치웠다 다시 올린 구역도 맞아요")
	# 떠나는 구역의 차는 안전 구역을 다시 따지지 않아요. 남는 구역의 안전 구역은 그대로예요
	ok(w._leaving == WorldMap.NOWHERE, "치우는 중이라는 표시가 남지 않아요")
