class_name Railway
extends RefCounted
## 도시와 도시를 잇는 지상 철길. 큰 도시 열 곳의 중앙역과 작은 마을 열 곳의 역을 한 그물로 엮어요 (역은 stations.gd).
##   plan.lines: 구역 → 선로가 난 쪽들 (subway.gd의 N, E, SO, W)
## 어디나 두 줄이고, 구역의 30칸과 34칸 자리로 드나들어요. 굽이는 구역 하나를 다 써서 크게 돌아요.
## 길과 만나면 건널목, 강과 물길을 만나면 쇠다리예요. 궤도차와 기동차는 이 선로를 따라가요 (railcar.gd).

const S := Region.S
const N := Subway.N
const E := Subway.E
const SO := Subway.SO
const W := Subway.W
const BACK := {N: SO, E: W, SO: N, W: E}
const HALTS := 10                      # 역이 생기는 작은 마을의 수
const BED := 12                        # 이 번호부터는 역에 깔린 바닥이라 자갈을 또 안 깔아요 (stations.gd)
const GRAVEL := Color("7d766b")


# ---------------------------------------------------------------- 자리 잡기 (region.gd가 맨 마지막에 불러요)

static func claim(plan: Region) -> void:
	var nodes: Array = Stations.claim(plan)
	if nodes.size() < 2:
		return
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, Region.SW, Region.SH)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(0, Region.SH, 12):
		for x in range(0, Region.SW, 12):
			grid.fill_weight_scale_region(Rect2i(x, y, 12, 12), 4.0 + Region._hash(x + plan.seed % 7919, y + 3) % 100 * 0.02)
	for i in plan.kind.size():
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if plan.kind[i] != Region.WILD or k.x < 3 or k.y < 3 or k.x > Region.SW - 4 or k.y > Region.SH - 4:
			grid.set_point_solid(k)
		elif plan.wet[i] == 1:
			if k.y * S + 70 > plan.coast_y(k.x * S + 32):
				grid.set_point_solid(k)
			else:
				grid.set_point_weight_scale(k, 24.0)      # 다리는 되도록 짧게
		elif plan.roads[i] != 0:
			grid.set_point_weight_scale(k, 6.5)
	for all: Dictionary in [plan.places, plan.sites, plan.shafts, plan.burrows, plan.stops, plan.venues, plan.ports]:
		for k: Vector2i in all:
			if plan.has(k):
				grid.set_point_solid(k)
	for k: Vector2i in plan.canals:
		if not grid.is_point_solid(k):
			grid.set_point_weight_scale(k, 14.0)
	# 가장 짧게 잇는 나무
	var pairs: Array = []
	for a in nodes.size():
		for b in range(a + 1, nodes.size()):
			pairs.append([Vector2(nodes[a]["mid"] - nodes[b]["mid"]).length(), a, b])
	pairs.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or p[0] == q[0] and p[1] * 100 + p[2] < q[1] * 100 + q[2])
	var group: Array = range(nodes.size())
	for p: Array in pairs:
		if group[p[1]] != group[p[2]] and _join(plan, grid, nodes[p[1]], nodes[p[2]]):
			var from: int = group[p[2]]
			for i in group.size():
				if group[i] == from:
					group[i] = group[p[1]]
	# 한쪽만 이어진 역은 남은 쪽도 가까운 다른 역에 이어요. 그래서 고리가 생겨요
	for a in nodes.size():
		for out: Dictionary in nodes[a]["exits"]:
			if out.has("used"):
				continue
			for p: Array in pairs:
				if p[0] > 110.0:
					break
				if (p[1] == a or p[2] == a) and _join(plan, grid, nodes[a], nodes[p[2] if p[1] == a else p[1]], out):
					break
			if not out.has("used") and not plan.is_wet(out["key"]) and plan.roads_at(out["key"]) == 0 and Grand.vacant(plan, out["key"]):      # 끝내 못 이은 쪽은 막다른 선로
				_put(plan, out["key"], out["way"])


## 두 역을 이어요. 아직 안 쓴 쪽끼리, 서로 가까운 쪽끼리 먼저
static func _join(plan: Region, grid: AStarGrid2D, a: Dictionary, b: Dictionary, only := {}) -> bool:
	var ways: Array = []
	for p: Dictionary in a["exits"]:
		if not only.is_empty() and p != only:
			continue
		for q: Dictionary in b["exits"]:
			ways.append([Vector2(p["key"] - q["key"]).length() + (14.0 if p.has("used") else 0.0) + (14.0 if q.has("used") else 0.0), p, q])
	ways.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for w: Array in ways:
		var from: Dictionary = w[1]
		var to: Dictionary = w[2]
		if grid.is_point_solid(from["key"]) or grid.is_point_solid(to["key"]):
			continue
		var shut: Array[Vector2i] = []
		for tries in 14:
			var path := grid.get_id_path(from["key"], to["key"])
			if path.is_empty():
				break
			var bad := _bad(plan, path, from["way"], to["way"])
			if bad.x >= 0:
				if bad == from["key"] or bad == to["key"]:
					break
				grid.set_point_solid(bad)
				shut.append(bad)
				continue
			_put(plan, path[0], from["way"])
			_put(plan, path[-1], to["way"])
			for i in path.size() - 1:
				for d: int in Subway.STEP:
					if path[i] + Subway.STEP[d] == path[i + 1]:
						_put(plan, path[i], d)
						_put(plan, path[i + 1], BACK[d])
			for k in path:
				grid.set_point_weight_scale(k, 1.5)      # 다음 노선은 되도록 이 선로를 함께 써요
			from["used"] = true
			to["used"] = true
			for k in shut:
				grid.set_point_solid(k, false)
			return true
		for k in shut:
			grid.set_point_solid(k, false)
	return false


static func _put(plan: Region, k: Vector2i, way: int) -> void:
	plan.lines[k] = int(plan.lines.get(k, 0)) | way


## 물길을 비스듬히나 나란히 지나는 구역. 물길은 곧게 가로질러야 해요. 없으면 (-1, -1)
static func _bad(plan: Region, path: Array[Vector2i], first: int, last: int) -> Vector2i:
	for i in path.size():
		if not plan.canals.has(path[i]):
			continue
		var bits: int = int(plan.lines.get(path[i], 0))
		bits |= first if i == 0 else _toward(path[i], path[i - 1])
		bits |= last if i == path.size() - 1 else _toward(path[i], path[i + 1])
		var way: int = plan.canals[path[i]]["way"]
		if not (bits == (E | W) and way == (Canals.U | Canals.D) or bits == (N | SO) and way == (Canals.L | Canals.R)):
			return path[i]
	return Vector2i(-1, -1)


static func _toward(a: Vector2i, b: Vector2i) -> int:
	for d: int in Subway.STEP:
		if a + Subway.STEP[d] == b:
			return d
	return 0


## 이 구역에서 그쪽으로 나가면 처음 닿는 역의 이름. 갈라지면 곧은 쪽을 먼저 따라가요. 없으면 빈 글자
static func next_stop(plan: Region, key: Vector2i, way: int) -> String:
	for i in 600:
		key += Subway.STEP[way]
		if plan.ports.has(key):
			return Airport.title(plan.ports[key]) if plan.ports[key]["kind"] == "rail" else ""
		var bits: int = int(plan.lines.get(key, 0)) & ~int(BACK[way])
		if bits == 0:
			return ""
		if bits & way == 0:
			for d: int in Subway.STEP:
				if bits & d:
					way = d
					break
	return ""


# ---------------------------------------------------------------- 선로의 모양

static var _shapes := {}
static var _bands := {}
static var _lock := Mutex.new()


## 이 쪽들로 난 선로들 (구역 안의 칸 좌표)
static func curves(bits: int) -> Array[PackedVector2Array]:
	_lock.lock()
	if not _shapes.has(bits):
		var out: Array[PackedVector2Array] = []
		for v: float in [30.0, 34.0]:
			if bits & E and bits & W:
				out.append(Subway._straight(Vector2(0, v), Vector2(S, v)))
			if bits & N and bits & SO:
				out.append(Subway._straight(Vector2(v, 0), Vector2(v, S)))
		# 굽이: 구역의 모서리를 가운데로 크게 도는 원
		for e: Array in [[W, SO, Vector2(0, S), -PI * 0.5], [E, SO, Vector2(S, S), PI], [E, N, Vector2(S, 0), PI * 0.5], [W, N, Vector2(0, 0), 0.0]]:
			if bits & int(e[0]) and bits & int(e[1]):
				for r: float in [30.0, 34.0]:
					var line := PackedVector2Array()
					for i in 41:
						line.append(e[2] + Vector2.from_angle(float(e[3]) + PI * 0.5 * i / 40.0) * r)
					for i in [0, 40]:          # 끝은 옆 구역과 꼭 맞게
						line[i] = line[i].round()
					out.append(line)
		if out.is_empty():                 # 막다른 끝
			for v: float in [30.0, 34.0]:
				match bits:
					E: out.append(Subway._straight(Vector2(3, v), Vector2(S, v)))
					W: out.append(Subway._straight(Vector2(0, v), Vector2(S - 3, v)))
					N: out.append(Subway._straight(Vector2(v, 0), Vector2(v, S - 3)))
					SO: out.append(Subway._straight(Vector2(v, 3), Vector2(v, S)))
		_shapes[bits] = out
	var got: Array[PackedVector2Array] = _shapes[bits]
	_lock.unlock()
	return got


## 이 구역에 놓인 선로들 (구역 안의 칸 좌표). 달리는 길이라 겹치는 데도 있어요
static func tracks(plan: Region, key: Vector2i) -> Array[PackedVector2Array]:
	if plan == null:
		return [] as Array[PackedVector2Array]
	var one: Dictionary = plan.ports.get(key, {})
	if plan.lines.has(key):
		var got := curves(plan.lines[key])
		if one.get("kind", "") == "rail" and one.has("small"):      # 작은 역의 대피선
			got = got.duplicate()
			got.append(Stations.siding(one))
		return got
	if one.get("kind", "") == "rail":
		return Stations.tracks(one, key, false)
	return [] as Array[PackedVector2Array]


## 칸마다 선로에서 얼마나 가까운지: 2 = 기차가 지나는 자리, 1 = 자갈 둑
static func band(plan: Region, key: Vector2i) -> PackedByteArray:
	var bits: int = plan.lines.get(key, 0)
	var one: Dictionary = plan.ports.get(key, {})
	if bits == 0 and one.get("kind", "") != "rail":
		return PackedByteArray()
	var name: Variant = bits if bits != 0 and one.is_empty() else "%s:%s" % [Airport._name(one), key]
	_lock.lock()
	var got: PackedByteArray = _bands.get(name, PackedByteArray())
	_lock.unlock()
	if not got.is_empty():
		return got
	got.resize(S * S)
	for line in tracks(plan, key):
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			for y in range(maxi(0, floori(minf(a.y, b.y) - 5)), mini(S, ceili(maxf(a.y, b.y) + 5))):
				for x in range(maxi(0, floori(minf(a.x, b.x) - 5)), mini(S, ceili(maxf(a.x, b.x) + 5))):
					var p := Vector2(x + 0.5, y + 0.5)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					if d < 1.9:
						got[y * S + x] = 2
					elif d < 3.6:
						got[y * S + x] = maxi(1, got[y * S + x])
	_lock.lock()
	if _bands.size() > 90:
		_bands.clear()
	_bands[name] = got
	_lock.unlock()
	return got


# ---------------------------------------------------------------- 짓기 (sector.gd)

## 땅을 고른 바로 다음: 선로 둘레의 나무와 바위를 걷고, 물 위에는 다리를 놓아요
static func grade(s: Sector, plan: Region) -> void:
	var near := band(plan, s.key)
	for i in near.size():
		if near[i] == 0:
			continue
		if s.tiles[i] == "~" or s.paving[i] == Sector.PIER:
			s.tiles[i] = "."
			s.paving[i] = Sector.PIER
			s.spans.append(i)
		elif s.tiles[i] in ["t", "R", ":"]:
			s.tiles[i] = ","


## 다 지은 다음: 선로를 막는 것들을 치우고, 철길의 것들을 세워요
static func finish(s: Sector, plan: Region) -> void:
	var near := band(plan, s.key)
	if near.is_empty():
		return
	for i in s.spans:                        # 길을 포장하면서 지워진 다리 바닥을 되살려요
		if s.tiles[i] == ".":
			s.paving[i] = Sector.PIER
	for k: Vector3i in s.loot.keys():
		var i := (k.y - s.oy) * S + k.x - s.ox
		if i >= 0 and i < near.size() and near[i] == 2:
			s.loot.erase(k)
	if plan.ports.has(s.key):                # 역은 저마다 차려 놓은 그대로 (stations.gd)
		return
	var o := Vector2i(s.ox, s.oy)
	var gone := {}
	for c: Vector2i in s.things.keys():
		var i := (c.y - s.oy) * S + c.x - s.ox
		if i >= 0 and i < near.size() and near[i] == 2:
			var f: Dictionary = s.things[c]
			gone[Vector2i(f["of"][0], f["of"][1]) if f.has("of") else c] = true
	for c: Vector2i in s.things.keys():
		var f: Dictionary = s.things[c]
		if gone.has(c) or f.has("of") and gone.has(Vector2i(f["of"][0], f["of"][1])):
			s.set_tile(c, f.get("under", s.tile_at(c)))
			s.things.erase(c)
	for n in range(s.vehicles.size() - 1, -1, -1):
		var v: Dictionary = s.vehicles[n]
		if Vehicle.KINDS[v["kind"]].get("turn", 1.0) == 0.0:
			continue
		var p := Vector2(v["x"], v["y"]) / 48.0 - Vector2(o)
		var half: float = float(Vehicle.KINDS[v["kind"]]["len"]) * 0.5
		for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var q := Vector2i((p + Vector2.from_angle(v["dir"]) * half * k).floor())
			if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S and near[q.y * S + q.x] == 2:
				s.vehicles.remove_at(n)
				break
	for i in near.size():
		if near[i] == 2 and s.tiles[i] in ["t", "R", "k", "l", "x"]:
			s.tiles[i] = ","
	_wayside(s, plan, int(plan.lines.get(s.key, 0)))


## 들판의 철길가: 전신주, 신호기, 건널목의 차단기, 쇠다리의 옆, 그리고 끝내 못 간 기차들
static func _wayside(s: Sector, plan: Region, bits: int) -> void:
	var o := Vector2i(s.ox, s.oy)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, s.key, "rail"])
	var straight := bits in [E | W, N | SO]
	var flat := bits & (E | W) != 0        # 선로가 화면의 x를 따라가는지
	var spot := func(a: int, d: int) -> Vector2i: return o + (Vector2i(a, d) if flat else Vector2i(d, a))
	if not straight:
		if bits in [E, W, N, SO]:            # 막다른 선로의 끝에는 완충기
			var far := bits in [W, N]
			for d: int in [29, 33]:
				Plants.put(s, o + (Vector2i(61 if far else 1, d) if bits & (E | W) else Vector2i(d, 61 if far else 1)), "buffer", 1 if bits & (E | W) else 0)
			return
		Plants.put(s, o + Vector2i(44, 12), "railsignal", 0)
		return
	var deck := false
	for a in range(0, S - 11, 12):         # 물 위면 양옆에 쇠다리의 뼈대
		var over := 0
		for i in mini(12, S - a):
			var c: Vector2i = spot.call(a + i, 32) - o
			over += int(s.paving[c.y * S + c.x] == Sector.PIER)
		if over >= 4:
			deck = true
			for d: int in [27, 36]:
				Plants.put(s, spot.call(a, d), "truss", 0 if flat else 1)
	for a: int in [9, 30, 51]:
		Plants.put(s, spot.call(a, 40), "telegraph", 0 if flat else 1)
	if deck:
		return
	# 구역의 변을 따라 난 길과 만나는 건널목
	if plan.roads_at(s.key) & (1 if flat else 2):
		Plants.put(s, spot.call(Sector.ROAD + 1, 27), "levelgate", 0 if flat else 1)
		Plants.put(s, spot.call(Sector.ROAD + 1, 37), "levelgate", 0 if flat else 1)
	elif rng.randf() < 0.3:
		Plants.put(s, spot.call(rng.randi_range(12, 50), 27), "railsignal", 0)
	var pick := rng.randf()
	if pick < 0.085:                       # 들판 한가운데 멈춰 선 기차. 옆 선로로는 지나갈 수 있어요
		var side: int = [29, 33][rng.randi_range(0, 1)]
		var rake: Array = [["coacha", "coacha", "coacha"], ["coachb", "coachb", "coachb"], ["tankcar", "tankcar", "hopper", "tankcar", "freightbox"], ["freightbox", "freightbox", "hopper", "freightbox", "tankcar"], ["locoa", "coachc", "coachc"]][rng.randi_range(0, 4)]
		var a := 4
		for id: String in rake:
			var long: int = Themes.SIZE[id][0]
			if a + long > 60:
				break
			Plants.put(s, spot.call(a, side), id, 0 if flat else 1)
			a += long + 1
		for i in 5:
			var c: Vector2i = spot.call(rng.randi_range(6, 56), side + (4 if side == 33 else -5) + rng.randi_range(0, 2))
			if rng.randf() < 0.6:
				Traces.put(s, c, ["luggage", "trash", "blood"][rng.randi_range(0, 2)], 0, {"n": rng.randi_range(0, 3)})
			else:
				Traces.foe(s, c, "walker")
		Traces.pile(s, spot.call(30, side + (5 if side == 33 else -5)), Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)])
	elif pick < 0.14:                      # 선로를 따라 걷던 사람들
		for i in rng.randi_range(2, 5):
			Traces.foe(s, spot.call(rng.randi_range(4, 60), rng.randi_range(28, 36)), "walker")


# ---------------------------------------------------------------- 그리기

## 선로를 따라 좌우로 a에서 b까지의 띠를 토막마다 네모로
static func _ribbon(line: PackedVector2Array, a: float, b: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var last := line.size() - 1
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in line.size():
		var way := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-way.y, way.x)
		l.append(line[i] + side * a)
		r.append(line[i] + side * b)
	for i in last:
		out.append(PackedVector2Array([l[i], l[i + 1], r[i + 1], r[i]]))
	return out


## 칸 좌표의 도형을 이 덩어리만큼 잘라 그려요
static func _lay(v: IsoView, o: Vector2, box: PackedVector2Array, rect: Rect2, p: PackedVector2Array, col: Color, up := 0.0) -> void:
	var inside := 0
	var lo := p[0]
	var hi := p[0]
	for e in p:
		lo = lo.min(e)
		hi = hi.max(e)
	if hi.x <= rect.position.x or hi.y <= rect.position.y or lo.x >= rect.end.x or lo.y >= rect.end.y:
		return
	var all: Array[PackedVector2Array] = [p]
	if lo.x < rect.position.x or lo.y < rect.position.y or hi.x > rect.end.x or hi.y > rect.end.y:
		all = Geometry2D.intersect_polygons(p, box)
	for q in all:
		var to := PackedVector2Array()
		for e in q:
			to.append(v._iso_t(o.x + e.x, o.y + e.y) - Vector2(0, up))
		v._m.poly(to, col)


## 길 위 (건널목)인지. at = 구역 안의 자리
static func _on_road(plan: Region, key: Vector2i, at: Vector2) -> bool:
	var flags := plan.roads_at(key)
	return flags & 1 and at.x < Sector.ROAD or flags & 2 and at.y < Sector.ROAD


## 이 덩어리를 지나는 지상 선로: 자갈, 침목, 두 줄의 레일
static func paint(v: IsoView, key: Vector2i) -> void:
	var plan := v.world.plan
	if plan == null or v.world.test_map or key.y < 0:
		return
	var sector := Vector2i((key.x * IsoView.CHUNK) >> 6, (key.y * IsoView.CHUNK) >> 6)
	var one: Dictionary = plan.ports.get(sector, {})
	var yard: bool = one.get("kind", "") == "rail"
	if not plan.lines.has(sector) and not yard or not v.world.is_loaded(sector):
		return
	var o := Vector2(sector * S)
	var rect := Rect2(Vector2(key * IsoView.CHUNK) - o, Vector2.ONE * IsoView.CHUNK)
	var box := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var lines: Array[PackedVector2Array] = tracks(plan, sector) if plan.lines.has(sector) else Stations.tracks(one, sector, true)
	if yard:                               # 비스듬히 넘어온 옆 구역의 선로도 이쪽에 걸친 만큼 그려요
		lines = lines.duplicate()
		var reach := rect.grow(4.0)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var by := sector + Vector2i(dx, dy)
				if by == sector or plan.ports.get(by, {}).get("kind", "") != "rail" or Airport._name(plan.ports[by]) != Airport._name(one):
					continue
				var off := Vector2(dx, dy) * S
				for line in Stations.tracks(one, by, true):
					var lo := line[0]
					var hi := line[0]
					for q in line:
						lo = lo.min(q)
						hi = hi.max(q)
					if Rect2(lo + off, hi - lo).grow(0.01).intersects(reach):
						lines.append(Transform2D(0.0, off) * line)
	var snow: float = 0.45 if v.world.season == 3 else 0.0
	var gravel := GRAVEL.lerp(Color("dfe6ec"), snow)
	for e: Array in [[3.3, gravel.darkened(0.28)], [2.7, gravel]]:
		for line in lines:
			var quads := _ribbon(line, -float(e[0]), float(e[0]))
			for i in quads.size():
				var mid := (line[i] + line[i + 1]) * 0.5
				if not rect.grow(8.0).has_point(mid):
					continue
				var at := Vector2i((o + mid).floor())
				var home := Vector2i(at.x >> 6, at.y >> 6)
				if yard and plan.ports.get(home, {}).get("kind", "") == "rail" and Grand.sheet(one, home)["floor"][(at.y & 63) * S + (at.x & 63)] >= BED or not yard and (v.world.paving_at(at.x, at.y) == Sector.PIER or _on_road(plan, sector, mid)):
					continue
				_lay(v, o, box, rect, quads[i], e[1])
	if plan.lines.has(sector):
		# 자갈 알갱이
		for i in 760:
			var h := Region._hash(int(key.x) * 401 + i, key.y * 7 + i * 3)
			var p := rect.position + Vector2(h % 997 / 997.0, (h / 997) % 991 / 991.0) * IsoView.CHUNK
			var near := band(plan, sector)
			if near[clampi(int(p.y), 0, 63) * S + clampi(int(p.x), 0, 63)] == 2:
				var g := v._iso_t(o.x + p.x, o.y + p.y)
				v._m.poly(PackedVector2Array([g + Vector2(-2.2 - h % 2, 0), g + Vector2(0, -1.7), g + Vector2(2.2 + h % 2, 0), g + Vector2(0, 1.7)]), gravel.darkened(0.12 + 0.05 * (h % 5)) if h % 3 else gravel.lightened(0.2))
	var worn: float = 0.0 if not Era.traced() else 0.12
	for line in lines:                     # 침목은 일정한 간격으로
		var walked := 0.0
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var long := a.distance_to(b)
			var dir := (b - a) / maxf(long, 0.001)
			var side := Vector2(-dir.y, dir.x)
			var at := fposmod(-walked, 0.75)
			while at < long:
				var c := a + dir * at
				if rect.grow(2.0).has_point(c):
					var h := Region._hash(int(o.x + c.x * 4.0), int(o.y + c.y * 4.0))
					var tint := Color("5a4a3c").lerp(Color("6f6a5e"), 0.12 * (h % 5) + worn).lerp(Color("dfe6ec"), snow * 0.7)
					_lay(v, o, box, rect, PackedVector2Array([c - side * 1.22 - dir * 0.15, c + side * 1.22 - dir * 0.15, c + side * 1.22 + dir * 0.15, c - side * 1.22 + dir * 0.15]), tint)
				at += 0.75
			walked += long
	for line in lines:
		for s: float in [-0.72, 0.72]:
			for q in _ribbon(line, s - 0.09, s + 0.09):
				_lay(v, o, box, rect, q, Color(0, 0, 0, 0.35))
			for q in _ribbon(line, s - 0.075, s + 0.075):
				_lay(v, o, box, rect, q, Color("6b4a38"), 2.0)
			for q in _ribbon(line, s - 0.035, s + 0.035):
				_lay(v, o, box, rect, q, Color("a89a8c"), 3.0)
	# 건널목의 널판: 길 위에서는 레일 사이가 평평해요
	if plan.lines.has(sector):
		var bits: int = plan.lines[sector]
		for e: Array in [[1, E | W, true], [2, N | SO, false]]:
			if plan.roads_at(sector) & int(e[0]) == 0 or bits & int(e[1]) == 0:
				continue
			if bits & (W if e[2] else N) == 0:
				continue
			for d: float in [30.0, 34.0]:
				for part: Array in [[-1.6, -0.86], [-0.6, 0.6], [0.86, 1.6]]:
					var q := PackedVector2Array([Vector2(0, d + part[0]), Vector2(Sector.ROAD, d + part[0]), Vector2(Sector.ROAD, d + part[1]), Vector2(0, d + part[1])])
					if not e[2]:
						for i in 4:
							q[i] = Vector2(q[i].y, q[i].x)
					_lay(v, o, box, rect, q, Color("4c4a47"), 2.0)


# ---------------------------------------------------------------- 지도 (map_panel.gd)

## 지도에 그을 선들 (구역 좌표). 길게 이어진 토막마다 하나
static func sketch(plan: Region) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for k: Vector2i in plan.lines:
		var lines := curves(plan.lines[k])
		for line in lines:
			var from := line[0]
			if absf(from.x - 30.0) > 0.1 and absf(from.y - 30.0) > 0.1:
				continue                     # 두 줄 가운데 하나만
			var p := PackedVector2Array()
			var many := 1 if line[0].x == line[-1].x or line[0].y == line[-1].y else 8
			for j in many + 1:
				p.append(Vector2(k) + (line[(line.size() - 1) * j / many] + Vector2(2, 2)) / S)
			out.append(p)
	for one in plan.grands:
		if one["kind"] == "rail" and not one.has("small"):
			for line in Stations.sketch(one):
				out.append(line)
	return out
