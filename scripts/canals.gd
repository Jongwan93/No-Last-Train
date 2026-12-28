class_name Canals
extends RefCounted
## 도시를 가로지르는 운하와 개울. 구역마다 따로 파지 않고 온 지도에서 한 줄기로 이어요.
## 강의 위쪽에서 갈라져 나와 도시를 지나 다시 강이나 바다로 들어가고, 도시 안의 갈래는 고리로 이어진 것만 남아요.
## 그래서 막다른 물길이 없어요. 길과 만나면 다리예요 (그리기는 맨 아래).
##   plan.canals: 구역 → {"way": 이어진 쪽들, "wide": 물의 폭 (칸)}

const U := 1
const R := 2
const D := 4
const L := 8
const WAYS := {U: Vector2i.UP, R: Vector2i.RIGHT, D: Vector2i.DOWN, L: Vector2i.LEFT}
const BACK := {U: D, R: L, D: U, L: R}
const MID := 35.0                       # 도시에서 물길의 가운데 (칸)
const HEARTS := {"리버사이드": [U, D], "시더폴스": [L, R]}      # 한복판에 물이 지나는 작은 마을 (villages.gd)
const CROSS := {"mills": [L, R]}        # 물이 지나는 명물 구역 (themes.gd)


# ---------------------------------------------------------------- 자리 잡기 (region.gd)

static func claim(plan: Region) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, Region.SW, Region.SH)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	# 곧은 줄만 긋지 않게, 들판마다 지나기 좋은 정도가 달라요
	for y in range(0, Region.SH, 9):
		for x in range(0, Region.SW, 9):
			grid.fill_weight_scale_region(Rect2i(x, y, 9, 9), 1.0 + Region._hash(x + plan.seed % 9973, y) % 100 * 0.018)
	for i in plan.kind.size():
		if plan.kind[i] != Region.WILD:
			grid.set_point_solid(Vector2i(i % Region.SW, i / Region.SW))
	for all: Dictionary in [plan.places, plan.sites, plan.stops, plan.shafts, plan.burrows, plan.venues, plan.ports]:
		for k: Vector2i in all:
			if plan.has(k):
				grid.set_point_solid(k)
	for t: Dictionary in plan.towns:
		var inner: String = Streets.look(Themes.of(t), t["name"]).get("inner", "")
		if int(t["rank"]) > 0 and inner in ["water", "brook"]:
			_city(plan, grid, t, 4 if inner == "water" else 2)
		elif HEARTS.has(t["name"]):
			_village(plan, grid, t)


## 물길이 지나도 되는 도시 구역인지
static func _free(plan: Region, k: Vector2i, t: Dictionary) -> bool:
	if not plan.has(k) or plan.kind_at(k) in [Region.WILD, Region.SETTLE, Region.START] or plan.town_at(k) != t:
		return false
	if plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.burrows.has(k) or plan.venues.has(k) or plan.ports.has(k) or k == plan.start_key:
		return false
	var place: String = plan.places.get(k, "")
	return place == "" or Places.LIST[place]["how"] in ["feature", "district"]


static func _join(plan: Region, a: Vector2i, b: Vector2i, wide: int) -> void:
	for w: int in WAYS:
		if a + WAYS[w] == b:
			for e: Array in [[a, w], [b, BACK[w]]]:
				if not plan.canals.has(e[0]):
					plan.canals[e[0]] = {"way": 0, "wide": wide}
				plan.canals[e[0]]["way"] |= e[1]


## 이 구역의 한가운데가 온 지도를 가로지르는 강이나 바다인지. 물길은 여기서만 끝나요 (호수는 지나가요)
static func _open_water(plan: Region, k: Vector2i) -> bool:
	var x := k.x * Region.S + int(MID)
	var y := k.y * Region.S + int(MID)
	if y > plan.coast_y(x) + 2.0:
		return true
	return plan._river_dist(Vector2(x, y), plan.segments_near(Rect2(x, y, 1, 1))) < Region.RIVER_HW * 0.7


## 가까운 강이나 바다의 구역들. up = 이 마을보다 위쪽, 아니면 아래쪽
static func _waters(plan: Region, from: Vector2i, up: bool) -> Array[Vector2i]:
	var seen := {}
	for p: Vector2 in plan.river:
		var k := Vector2i((p / Region.S).floor())
		if (k.y <= from.y if up else k.y >= from.y):
			seen[k] = true
	if not up:
		for x in range(2, Region.SW - 2, 3):
			seen[Vector2i(x, int(plan.coast_y(x * Region.S + MID) / Region.S) + 1)] = true
	var out: Array[Vector2i] = []
	for k: Vector2i in seen:
		if plan.has(k) and _open_water(plan, k):
			out.append(k)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var p := absi(a.x - from.x) + absi(a.y - from.y)
		var q := absi(b.x - from.x) + absi(b.y - from.y)
		return p < q or p == q and (a.x < b.x or a.x == b.x and a.y < b.y))
	return out


## from에서 큰물까지 물길을 내요. 가다가 만난 첫 강이나 바다에서 멈춰요
static func _outlet(plan: Region, grid: AStarGrid2D, from: Vector2i, up: bool, wide: int) -> bool:
	var tries := 0
	for goal: Vector2i in _waters(plan, from, up):
		if grid.is_point_solid(goal):
			continue
		tries += 1
		if tries > 6:
			break
		var path := grid.get_id_path(from, goal)
		if path.is_empty():
			continue
		for i in path.size() - 1:
			_join(plan, path[i], path[i + 1], wide)
			if _open_water(plan, path[i + 1]):
				break
		for k in path:
			grid.set_point_weight_scale(k, 9.0)      # 다음 물길은 되도록 다른 데로
		return true
	return false


## 사방이 막힌 구역인지 (길 찾기가 온 지도를 뒤지지 않게 먼저 봐요)
static func _shut(grid: AStarGrid2D, k: Vector2i) -> bool:
	for w: int in WAYS:
		var to: Vector2i = k + WAYS[w]
		if grid.is_in_boundsv(to) and not grid.is_point_solid(to):
			return false
	return true


static func _city(plan: Region, grid: AStarGrid2D, t: Dictionary, wide: int) -> void:
	var mine: Array[Vector2i] = []
	var core := {}                     # 넓은 길의 구역들. 갈래 물길은 여기에만 있어요
	var r := int(t["r"]) + 6
	for y in range(int(t["y"]) - r, int(t["y"]) + r + 1):
		for x in range(int(t["x"]) - r, int(t["x"]) + r + 1):
			var k := Vector2i(x, y)
			if not plan.has(k) or plan.town_at(k) != t or not (_free(plan, k, t) or CROSS.has(plan.places.get(k, "")) and plan.dense_at(k) > 0):
				continue
			mine.append(k)
			if plan.dense_at(k) > 0 and not plan.is_wet(k):
				core[k] = true
	if core.is_empty():
		return
	var before := plan.canals.duplicate(true)
	for k in mine:
		grid.set_point_solid(k, CROSS.has(plan.places.get(k, "")))
	# 도심의 위와 아래에서 큰물까지 길이 나는 구역을 찾아요
	var ends_at: Array[Vector2i] = []
	for up: bool in [true, false]:
		var from: Array = core.keys().filter(func(k: Vector2i) -> bool: return not CROSS.has(plan.places.get(k, "")) and not k in ends_at)
		from.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var p := (a.y if up else -a.y) + absi(a.x - int(t["x"])) * 0.6
			var q := (b.y if up else -b.y) + absi(b.x - int(t["x"])) * 0.6
			return p < q or p == q and (a.x < b.x or a.x == b.x and a.y < b.y))
		for k: Vector2i in from:
			if _shut(grid, k):
				continue
			if not ends_at.is_empty() and grid.get_id_path(ends_at[0], k).is_empty():
				continue
			if _outlet(plan, grid, k, up, wide):
				ends_at.append(k)
				break
	var out := ends_at.size() == 2
	if out:
		var main := grid.get_id_path(ends_at[0], ends_at[1])
		for i in main.size() - 1:
			_join(plan, main[i], main[i + 1], wide)
	else:
		for k: Vector2i in plan.canals.keys():      # 한쪽만 열리면 물이 갈 데가 없으니 고리만 남겨요
			if not before.has(k):
				plan.canals.erase(k)
			else:
				plan.canals[k] = before[k]
	var trunk := {}
	for k: Vector2i in plan.canals:
		trunk[k] = plan.canals[k]["way"]
	# 갈래: 남북으로는 줄마다(개울은 두 줄마다), 동서로는 몇 줄에 하나씩 이어 보고
	var every := Vector2i(1, 3) if wide == 4 else Vector2i(2, 4)
	for k: Vector2i in core:
		var ways: Array = CROSS.get(plan.places.get(k, ""), [R, D])
		for w: int in ways:
			var to: Vector2i = k + WAYS[w]
			var forced: bool = ways != [R, D]
			var other: Array = CROSS.get(plan.places.get(to, ""), [])
			if not core.has(to) or not other.is_empty() and not BACK[w] in other:
				continue
			if forced or not other.is_empty() or (posmod(k.x, every.x) == 0 if w == D else posmod(k.y, every.y) == 0):
				_join(plan, k, to, wide)
	# 막다른 갈래는 거꾸로 지워 나가요
	var ends: Array = plan.canals.keys()
	while not ends.is_empty():
		var k: Vector2i = ends.pop_back()
		if not plan.canals.has(k) or trunk.has(k) and _open_water(plan, k):
			continue
		var way: int = plan.canals[k]["way"]
		if CROSS.has(plan.places.get(k, "")) and way != R | L or way in [0, U, R, D, L]:
			plan.canals.erase(k)
			for w: int in WAYS:
				if way & w:
					var to: Vector2i = k + WAYS[w]
					plan.canals[to]["way"] &= ~int(BACK[w])
					ends.append(to)
	if out:
		_keep_joined(plan, core, trunk)
	for k in mine:
		grid.set_point_solid(k)


## 본줄기와 이어지지 않은 고리는 지워요
static func _keep_joined(plan: Region, core: Dictionary, trunk: Dictionary) -> void:
	var seen := {}
	var queue: Array = trunk.keys().filter(func(k: Vector2i) -> bool: return plan.canals.has(k))
	for k: Vector2i in queue:
		seen[k] = true
	while not queue.is_empty():
		var k: Vector2i = queue.pop_back()
		for w: int in WAYS:
			if plan.canals[k]["way"] & w and not seen.has(k + WAYS[w]):
				seen[k + WAYS[w]] = true
				queue.append(k + WAYS[w])
	for k: Vector2i in core:
		if plan.canals.has(k) and not seen.has(k):
			plan.canals.erase(k)


## 작은 마을: 한복판을 곧게 가로질러요
static func _village(plan: Region, grid: AStarGrid2D, t: Dictionary) -> void:
	var id := Villages.id_of(t["name"])
	var was: Variant = plan.places.find_key(id)
	if was == null:
		return
	var ways: Array = HEARTS[t["name"]]
	var mine := {}
	var r := int(t["r"]) + 3
	for y in range(int(t["y"]) - r, int(t["y"]) + r + 1):
		for x in range(int(t["x"]) - r, int(t["x"]) + r + 1):
			var k := Vector2i(x, y)
			if k == was or _free(plan, k, t) and not plan.canals.has(k):
				mine[k] = true
				grid.set_point_solid(k, false)
	# 물길이 곧게 지날 수 있는 구역 가운데 마을 한가운데에 가까운 곳. 상징물도 그리로 옮겨요
	var spots: Array = mine.keys().filter(func(k: Vector2i) -> bool:
		return plan.kind_at(k) in [Region.COM, Region.RES] and (k == was or plan.places.get(k, "") == "") and not plan.is_wet(k) and plan.ash_at(k) == 0 \
			and ways.all(func(w: int) -> bool: return plan.has(k + WAYS[w]) and not grid.is_point_solid(k + WAYS[w])))
	var mid := Vector2i(t["x"], t["y"])
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var p := (a - mid).length_squared()
		var q := (b - mid).length_squared()
		return p < q or p == q and (a.x < b.x or a.x == b.x and a.y < b.y))
	var before := plan.canals.duplicate(true)
	for heart: Vector2i in spots.slice(0, 8):
		grid.set_point_solid(heart)
		if _outlet(plan, grid, heart + WAYS[ways[0]], true, 4) and _outlet(plan, grid, heart + WAYS[ways[1]], false, 4):
			_join(plan, heart + WAYS[ways[0]], heart, 4)
			_join(plan, heart, heart + WAYS[ways[1]], 4)
			plan.places.erase(was)
			plan.places[heart] = id
			break
		grid.set_point_solid(heart, false)
		plan.canals = before.duplicate(true)
	for k: Vector2i in mine:
		grid.set_point_solid(k)


# ---------------------------------------------------------------- 물의 모양

## 구역의 w쪽 변에서 물길의 가운데 (칸). 도시와 닿으면 늘 같은 자리, 들판끼리는 조금씩 비켜요
static func _gate(plan: Region, k: Vector2i, w: int) -> float:
	var to: Vector2i = k + WAYS[w]
	if plan.kind_at(k) != Region.WILD or plan.has(to) and plan.kind_at(to) != Region.WILD:
		return MID
	var a := Vector2i(mini(k.x, to.x), mini(k.y, to.y))
	return MID + Region._hash(a.x * 5 + (1 if w in [L, R] else 0), a.y * 3 + 7) % 27 - 13


## 구역의 칸마다 0 = 땅, 1 = 물가, 2 = 물. 물길이 없는 구역이면 빈 배열
static func mask(plan: Region, k: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	if not plan.canals.has(k):
		return out
	const S := Region.S
	out.resize(S * S)
	var way: int = plan.canals[k]["way"]
	var wide: int = plan.canals[k]["wide"]
	var lo := int(MID) - wide / 2
	var hi := lo + wide - 1
	if plan.kind_at(k) != Region.WILD:
		for v in S:
			for a in range(lo, hi + 1):
				if v <= hi and way & U or v >= lo and way & D:
					out[v * S + a] = 2
				if v <= hi and way & L or v >= lo and way & R:
					out[a * S + v] = 2
		return out
	var gates: Array[Vector2] = []
	var inward: Array[Vector2] = []
	for w: int in WAYS:
		if way & w:
			var g := _gate(plan, k, w)
			gates.append({U: Vector2(g, 0), D: Vector2(g, S), L: Vector2(0, g), R: Vector2(S, g)}[w])
			inward.append(-Vector2(WAYS[w]))
	var lines: Array = []              # [시작, 손잡이, 손잡이, 끝]
	if gates.size() == 2:
		lines.append([gates[0], gates[0] + inward[0] * 26.0, gates[1] + inward[1] * 26.0, gates[1]])
	else:
		var mid := Vector2(MID, MID)
		for i in gates.size():
			lines.append([gates[i], gates[i] + inward[i] * 20.0, mid - inward[i] * 6.0, mid])
	for e: Array in lines:
		for i in 81:
			var t := i / 80.0
			var p: Vector2 = e[0].bezier_interpolate(e[1], e[2], e[3], t)
			var half := wide * 0.5 + 0.8 * sin(PI * t)
			for y in range(maxi(0, floori(p.y - half - 2)), mini(S, ceili(p.y + half + 2))):
				for x in range(maxi(0, floori(p.x - half - 2)), mini(S, ceili(p.x + half + 2))):
					var d := Vector2(x + 0.5, y + 0.5).distance_to(p)
					if d < half:
						out[y * S + x] = 2
					elif d < half + 1.5:
						out[y * S + x] = maxi(out[y * S + x], 1)
	return out


# ---------------------------------------------------------------- 짓기 (sector.gd)

## 땅에 물을 대요. 넓은 길의 도심은 streets.gd가 해요. 보통 동네는 구역 변의 길과 인도 자리를 다리로 남겨요
static func fill(s: Sector, m: PackedByteArray) -> void:
	const S := Region.S
	var urban := s.kind != Region.WILD
	for i in m.size():
		if m[i] == 0:
			continue
		var x := i % S
		var y := i / S
		if urban and (x <= Sector.ROAD or y <= Sector.ROAD or x == S - 1 or y == S - 1):
			continue
		if m[i] == 2:
			if s.roof[i] == 0 and not s.things.has(Vector2i(s.ox + x, s.oy + y)):
				s.tiles[i] = "~"
		elif not urban and s.tiles[i] != "~":
			s.tiles[i] = ":"


## 들판의 물길에 드문드문 놓인 널다리
static func footbridge(s: Sector, m: PackedByteArray) -> void:
	const S := Region.S
	if Region._hash(s.key.x * 3 + 1, s.key.y * 7 + 2) % 2 == 0:
		return
	var way: int = s.canal["way"]
	var along := way & (U | D) != 0 and way & (L | R) == 0      # 물이 남북으로 흐르면 다리는 동서로
	if not along and way & (U | D) != 0:
		return
	for a in S:
		for b in range(31, 34):
			var i := b * S + a if along else a * S + b
			if m[i] > 0:
				s.tiles[i] = "."
				s.paving[i] = Sector.WALK


## 보통 동네의 물가: 두 칸 폭의 산책길과 가로등, 나무
static func bank(s: Sector, m: PackedByteArray) -> void:
	const S := Region.S
	for y in range(Sector.ROAD + 1, S - 1):
		for x in range(Sector.ROAD + 1, S - 1):
			var i := y * S + x
			if m[i] == 2 or s.tiles[i] != "." or s.roof[i] != 0:
				continue
			var near := 9
			for n in [1, 2]:
				for d: Vector2i in WorldMap.DIRS:
					if m[clampi(y + d.y * n, 0, S - 1) * S + clampi(x + d.x * n, 0, S - 1)] == 2:
						near = mini(near, n)
			if near > 2:
				continue
			s._paint.append([Rect2i(s.ox + x, s.oy + y, 1, 1), Sector.WALK])
			var v := x + y
			if near == 1 and v % 5 == 0 and not s.things.has(Vector2i(s.ox + x, s.oy + y)):
				s.tiles[i] = "l" if v % 10 == 0 else "k"


## 다리 위에는 나무도 가로등도 없고, 다리 앞 두 칸에는 걸리적거리는 물건이 없어요
static func clear_decks(s: Sector, m: PackedByteArray) -> void:
	const S := Region.S
	for i in m.size():
		if m[i] != 2 or s.tiles[i] == "~" or s.tiles[i] == "J":
			continue
		if s.tiles[i] in ["k", "l", "x", "t"]:
			s.tiles[i] = "."
		var x := i % S
		var y := i / S
		for d: Vector2i in WorldMap.DIRS:
			for n in [1, 2]:
				var c: Vector2i = Vector2i(x, y) + d * n
				if c.x >= 0 and c.y >= 0 and c.x < S and c.y < S and s.tiles[c.y * S + c.x] in ["k", "x", "t"]:
					s.tiles[c.y * S + c.x] = "."


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

const STONE := Color("77736a")
const PLANK := Color("7d6348")

## 물이 길보다 낮아 보이게: 물 건너 북쪽과 서쪽의 돌벽, 다리 밑이면 어두운 아치
static func shade(v: IsoView, x: int, y: int, soft: bool) -> void:
	for i in 2:
		var c := Vector2i(x, y - 1) if i == 0 else Vector2i(x - 1, y)
		var tile := v.world.tile_at(c)
		if tile in ["~", " "]:
			continue
		var deck := Boating.deck(v.world, c)
		if soft and not deck:
			continue
		var a := v._iso_t(x, y)
		var b := v._iso_t(x + 1, y) if i == 0 else v._iso_t(x, y + 1)
		var tone := STONE.darkened(0.12 if i == 0 else 0.3)
		var down := Vector2(0, 17.0 if deck else 10.0)
		v._m.poly(PackedVector2Array([a, b, b + down, a + down]), Color("0c1418") if deck else tone)
		if deck:
			v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 4), a + Vector2(0, 4)]), PLANK.darkened(0.2) if soft else tone)
		else:
			v._m.line(a + down * 0.5, b + down * 0.5, tone.darkened(0.25), 1.0)


static func is_deck(v: IsoView, c: Vector2i) -> bool:
	if v.world.tile_at(c) != "." or v.world.paving_at(c.x, c.y) == Sector.PIER:
		return false
	var m := v.world.canal_at(Vector2i(c.x >> 6, c.y >> 6))
	return not m.is_empty() and m[(c.y & 63) * 64 + (c.x & 63)] == 2


## 다리의 난간. 물과 닿은 변에만 서요 (ways = 그 변들)
static func rails(v: IsoView, c: Vector2i, ways: int) -> void:
	var wild: bool = v.world.plan.kind_at(Vector2i(c.x >> 6, c.y >> 6)) == Region.WILD
	var col := PLANK if wild else Color("a59d8b")
	for i in 4:
		if ways & 1 << i == 0:
			continue
		var x := float(c.x)
		var y := float(c.y)
		var r: Rect2 = [Rect2(x, y, 0.16, 1.0), Rect2(x, y, 1.0, 0.16), Rect2(x + 0.84, y, 0.16, 1.0), Rect2(x, y + 0.84, 1.0, 0.16)][i]
		if wild:
			v._slab(r.position.x, r.position.y, r.end.x, r.end.y, 15.0, 19.0, col)
			v._slab(r.position.x, r.position.y, r.position.x + 0.1, r.position.y + 0.1, 0.0, 22.0, col.darkened(0.2))
		else:
			v._slab(r.position.x, r.position.y, r.end.x, r.end.y, 0.0, 17.0, col)
			v._slab(r.position.x - 0.03, r.position.y - 0.03, r.end.x + 0.03, r.end.y + 0.03, 17.0, 21.0, col.lightened(0.18))
			# 다리 끝의 기둥
			var along := Vector2i(0, 1) if i % 2 == 0 else Vector2i(1, 0)
			for e: int in [-1, 1]:
				if v.world.tile_at(c + Streets.WAY[i] + along * e) != "~":
					var at := r.get_center() + Vector2(along) * 0.42 * e
					v._slab(at.x - 0.15, at.y - 0.15, at.x + 0.15, at.y + 0.15, 0.0, 31.0, col.lightened(0.1))
