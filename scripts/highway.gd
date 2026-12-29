class_name Highway
extends RefCounted
## 큰 도시와 큰 도시를 잇는 고속도로와 고가도로. 구역의 가운데(26~38칸)를 지나고, 일반 도로와 철길과 물을 만나면 비탈을 올라 고가로 넘어가요.
##   plan.ways: 구역 → {"bits": 난 쪽들 (subway.gd의 N, E, SO, W), "ups": 떠 있는 토막들 [[a0, a1], ...] (길을 따라 잰 구역 안의 칸),
##                     "high": 굽이나 갈림길이 통째로 떠 있는지, "torn": 무너져 내린 토막, "city": 그 고가가 지나는 도시, "gate": 나들목이 가리키는 도시}
## 고가 위는 1층 옥상과 같은 층(level 1)이에요. 그래서 밑으로도 지나다닐 수 있고, 비탈을 오르면 저절로 층이 바뀌어요.
##   sector.deck: 칸마다 0 = 길이 아님, 1 = 땅에 붙은 길, 2~199 = 비탈, FLAT = 고가, TORN = 무너진 끝
## 도심까지 고가가 들어오는 도시는 CITY의 셋뿐이고, 저마다 생김새가 달라요. NODES에 없는 도시로는 고속도로가 안 가요.
## claim과 grade, finish는 다른 스레드에서도 도니 노드를 건드리면 안 돼요.

const S := Region.S
const N := Subway.N
const E := Subway.E
const SO := Subway.SO
const W := Subway.W
const MID := 32.0
const HALF := 6.0                      # 길의 폭의 반
const RAMP := 17.0                     # 땅에서 고가까지 오르는 비탈의 길이
const FLAT := 200
const TORN := 201
const LIP := 162                       # 비탈의 여기부터는 고가의 층으로도 쳐요
const FOOT := 22                       # 이보다 낮은 비탈은 옆으로 드나들 수 있어요
const LANES := [2.0, 4.4]              # 가운데에서 차로의 가운데까지
const BOOST := 1.3                     # 고속도로에서 차가 더 내는 속도

## 고속도로가 닿는 도시들. 물길의 도시 밀브룩과 기와의 도시 노스게이트, 산골 도시들로는 안 가요
const NODES := ["그레이하버", "레드필드", "아이언턴", "애쉬포드", "파인릿지", "스톤크릭", "메이플턴", "포그헤이븐", "샌디코브", "폭스런"]
## 도심까지 들어오는 고가: 기둥, 옆판의 색 둘, 난간의 색, 길바닥의 색, 가장자리의 불빛
const CITY := {
	"그레이하버": {"name": "강변 고가", "pier": "hwpiers", "side": ["4a6a58", "3c5748"], "rail": "6a8a74", "road": "a8a8a8", "glow": "ffd890"},
	"레드필드": {"name": "불야성 고가", "pier": "hwpiern", "side": ["d8dce4", "b4bac8"], "rail": "eceff4", "road": "8c8c98", "glow": "ff4ad0"},
	"아이언턴": {"name": "제철소 고가", "pier": "hwpierr", "side": ["8a5236", "6e4230"], "rail": "9a6a48", "road": "a09a90", "glow": "ffb060"},
}
const PLAIN := {"name": "고속도로", "pier": "hwpierc", "side": ["a8a498", "8e8a80"], "rail": "bcb8ac", "road": "dcd9d6", "glow": ""}


# ---------------------------------------------------------------- 자리 잡기 (region.gd가 맨 마지막에 불러요)

static func claim(plan: Region) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, Region.SW, Region.SH)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(0, Region.SH, 14):
		for x in range(0, Region.SW, 14):
			grid.fill_weight_scale_region(Rect2i(x, y, 14, 14), 4.0 + Region._hash(x + plan.seed % 6421, y + 11) % 100 * 0.02)
	for i in plan.kind.size():
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if k.x < 3 or k.y < 3 or k.x > Region.SW - 4 or k.y > Region.SH - 4 or Vector2(k - plan.start_key).length() < 6.0:
			grid.set_point_solid(k)
		elif plan.kind[i] != Region.WILD:
			if CITY.has(plan.town_at(k).get("name", "")) and plan.kind[i] in [Region.RES, Region.COM, Region.DOWN, Region.IND]:
				grid.set_point_weight_scale(k, 5.0)
			else:
				grid.set_point_solid(k)
		elif plan.wet[i] == 1:
			if k.y * S + 70 > plan.coast_y(k.x * S + 32):
				grid.set_point_solid(k)
			else:
				grid.set_point_weight_scale(k, 14.0)
		elif plan.roads[i] != 0:
			grid.set_point_weight_scale(k, 6.0)
	for all: Dictionary in [plan.places, plan.sites, plan.shafts, plan.burrows, plan.stops, plan.venues, plan.ports, plan.trains]:
		for k: Vector2i in all:
			if plan.has(k):
				grid.set_point_solid(k)
	for all: Dictionary in [plan.canals, plan.lines]:
		for k: Vector2i in all:
			if not grid.is_point_solid(k):
				grid.set_point_weight_scale(k, 12.0)
	var nodes: Array[Dictionary] = []
	for i in plan.towns.size():
		if NODES.has(plan.towns[i]["name"]):
			var at := _node(plan, grid, plan.towns[i])
			if at.x >= 0:
				nodes.append({"at": at, "town": i, "name": plan.towns[i]["name"]})
	# 가장 짧게 잇는 나무에, 가까운 두 곳을 더 이어 고리를 만들어요
	var pairs: Array = []
	for a in nodes.size():
		for b in range(a + 1, nodes.size()):
			pairs.append([Vector2(nodes[a]["at"] - nodes[b]["at"]).length(), a, b])
	pairs.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or p[0] == q[0] and p[1] * 100 + p[2] < q[1] * 100 + q[2])
	var group: Array = range(nodes.size())
	var more := 2
	for p: Array in pairs:
		var apart: bool = group[p[1]] != group[p[2]]
		if not apart and (more <= 0 or p[0] > 130.0 or plan.ways.size() < 200):
			continue
		if _join(plan, grid, nodes[p[1]]["at"], nodes[p[2]]["at"]):
			if not apart:
				more -= 1
			var from: int = group[p[2]]
			for i in group.size():
				if group[i] == from:
					group[i] = group[p[1]]
	_rise(plan)
	_tear(plan)
	for k: Vector2i in plan.ways:
		plan.ways[k]["gate"] = _gate(plan, k)
	Roadside.claim(plan)


## 이 도시에서 길이 닿을 구역. 고가가 들어오는 도시는 한복판 가까이, 나머지는 바로 바깥의 들판
static func _node(plan: Region, grid: AStarGrid2D, t: Dictionary) -> Vector2i:
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var inner: bool = CITY.has(t["name"])
	var mid := Vector2(Region.SW, Region.SH) * 0.5
	var best := INF
	var pick := Vector2i(-1, -1)
	for y in range(-r - 6, r + 7):
		for x in range(-r - 6, r + 7):
			var k := c + Vector2i(x, y)
			var d := Vector2(x, y).length()
			if not grid.is_in_boundsv(k) or grid.is_point_solid(k) or (plan.kind_at(k) == Region.WILD) == inner or plan.is_wet(k) or plan.lines.has(k) or plan.canals.has(k):
				continue
			if not inner and (d < r + 1.5 or plan.roads_at(k) == 0):
				continue
			var score := absf(d - r * 0.3) * 4.0 if inner else d + Vector2(k).distance_to(mid) * 0.02
			if score >= best:
				continue
			# 바깥으로 나갈 수 있는 자리인지
			if inner and grid.get_id_path(k, _outside(plan, grid, c, r)).is_empty():
				continue
			best = score
			pick = k
	return pick


## 도시 바깥의 빈 들판 하나
static func _outside(plan: Region, grid: AStarGrid2D, c: Vector2i, r: int) -> Vector2i:
	for far in range(r + 3, r + 14):
		for i in 16:
			var k := c + Vector2i(Vector2.from_angle(i * TAU / 16.0) * far)
			if grid.is_in_boundsv(k) and not grid.is_point_solid(k) and plan.kind_at(k) == Region.WILD and plan.wet[k.y * Region.SW + k.x] == 0:
				return k
	return c


static func _join(plan: Region, grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var shut: Array[Vector2i] = []
	var done := false
	for tries in 60:
		var path := grid.get_id_path(a, b)
		if path.size() < 2:
			break
		var bad := _bad(plan, path)
		if bad.x >= 0:
			if bad == a or bad == b:
				break
			grid.set_point_solid(bad)
			shut.append(bad)
			continue
		for i in path.size() - 1:
			var way := Railway._toward(path[i], path[i + 1])
			_put(plan, path[i], way)
			_put(plan, path[i + 1], Railway.BACK[way])
		for k in path:
			grid.set_point_weight_scale(k, 1.0)          # 다음 길은 되도록 이 길을 함께 써요
		done = true
		break
	for k in shut:
		grid.set_point_solid(k, false)
	return done


static func _put(plan: Region, k: Vector2i, way: int) -> void:
	if not plan.ways.has(k):
		plan.ways[k] = {"bits": 0, "ups": [], "high": false, "city": ""}
		var city: String = plan.town_at(k).get("name", "")
		if plan.kind_at(k) != Region.WILD and CITY.has(city):
			plan.ways[k]["city"] = city
	plan.ways[k]["bits"] = int(plan.ways[k]["bits"]) | way


## 철길이나 물길을 곧게 가로지르지 못하는 구역. 없으면 (-1, -1)
static func _bad(plan: Region, path: Array[Vector2i]) -> Vector2i:
	for i in path.size():
		var k := path[i]
		if not plan.lines.has(k) and not plan.canals.has(k):
			continue
		var bits: int = int(plan.ways[k]["bits"]) if plan.ways.has(k) else 0
		if i > 0:
			bits |= Railway._toward(k, path[i - 1])
		if i < path.size() - 1:
			bits |= Railway._toward(k, path[i + 1])
		var other: int = plan.lines.get(k, 0)
		var flow: int = plan.canals[k]["way"] if plan.canals.has(k) else 0
		var ok := bits == (E | W) and other in [0, N | SO] and flow in [0, Canals.U | Canals.D] or bits == (N | SO) and other in [0, E | W] and flow in [0, Canals.L | Canals.R]
		if not ok:
			return k
	return Vector2i(-1, -1)


# ---------------------------------------------------------------- 어디가 떠 있는지

static func straight(bits: int) -> bool:
	return bits in [E | W, N | SO, E, W, N, SO]


## 길이 화면의 x를 따라가는지 (곧은 구역만)
static func flat(bits: int) -> bool:
	return bits & (E | W) != 0


## 이 구역에서 넘어가야 하는 것들 [시작, 끝] (길을 따라 잰 칸)
static func _spans(plan: Region, k: Vector2i) -> Array:
	var bits: int = plan.ways[k]["bits"]
	var along := flat(bits)
	var out: Array = []
	var end := bits in [E, W, N, SO]
	if plan.kind_at(k) != Region.WILD:
		if not end:
			return [[0.0, float(S)]]
		return [[-2.0, 9.0]] if bits in [W, N] else []        # 끝나는 구역: 들어온 쪽의 대로만 넘고 내려앉아요
	if plan.roads_at(k) & (1 if along else 2) and not bits in [E, SO]:
		out.append([-3.0, float(Sector.ROAD) + 3.0])
	if plan.lines.has(k):
		out.append([23.0, 41.0])
	if plan.canals.has(k):
		out.append([18.0, 46.0])
	if plan.wet[k.y * Region.SW + k.x] == 1 or plan.is_wet(k):
		var o := k * S
		var segs := plan.segments_near(Rect2(o, Vector2(S, S)))
		var lo := INF
		var hi := -INF
		for a in range(0, S, 2):
			for d: int in [25, 32, 39]:
				var c := o + (Vector2i(a, d) if along else Vector2i(d, a))
				if plan.water_at(c.x, c.y, segs) != 0:
					lo = minf(lo, a)
					hi = maxf(hi, a + 2.0)
		if hi > lo:
			out.append([lo - 2.0, hi + 2.0])
	return out


## 굽이나 갈림길이 무언가를 넘어야 하는지
static func _hurdle(plan: Region, k: Vector2i) -> bool:
	var bits: int = plan.ways[k]["bits"]
	if plan.kind_at(k) != Region.WILD or plan.is_wet(k):
		return true
	var flags := plan.roads_at(k)
	return flags & 1 and bits & W or flags & 2 and bits & N


static func _rise(plan: Region) -> void:
	for k: Vector2i in plan.ways:
		if not straight(plan.ways[k]["bits"]):
			plan.ways[k]["high"] = _hurdle(plan, k)
	for tries in 60:
		var again := false
		for k: Vector2i in plan.ways:              # 맞붙은 굽이는 같이 들려요
			if plan.ways[k]["high"] and not straight(plan.ways[k]["bits"]):
				for e: Array in [[E, Vector2i.RIGHT], [W, Vector2i.LEFT], [N, Vector2i.UP], [SO, Vector2i.DOWN]]:
					if int(plan.ways[k]["bits"]) & int(e[0]) and not straight(plan.ways[k + e[1]]["bits"]) and not plan.ways[k + e[1]]["high"]:
						plan.ways[k + e[1]]["high"] = true
						again = true
		for along: bool in [true, false]:
			var step := Vector2i(1, 0) if along else Vector2i(0, 1)
			var back := W if along else N
			var ahead := E if along else SO
			for k: Vector2i in plan.ways:
				var bits: int = plan.ways[k]["bits"]
				if not straight(bits) or flat(bits) != along or bits & back and straight(plan.ways[k - step]["bits"]):
					continue
				# k에서 시작하는 곧은 토막을 통째로 봐요. 자리는 지도의 칸으로 재요
				var run: Array[Vector2i] = [k]
				while int(plan.ways[run[-1]]["bits"]) & ahead and straight(plan.ways[run[-1] + step]["bits"]):
					run.append(run[-1] + step)
				var from := (k.x if along else k.y) * S
				var to := from + run.size() * S
				var before: Dictionary = plan.ways[k - step] if bits & back else {}
				var after: Dictionary = plan.ways[run[-1] + step] if int(plan.ways[run[-1]]["bits"]) & ahead else {}
				var spans: Array = []
				if before.get("high", false):
					spans.append([from - 30.0, float(from)])
				for i in run.size():
					for e: Array in _spans(plan, run[i]):
						spans.append([e[0] + from + i * S, e[1] + from + i * S])
				if after.get("high", false):
					spans.append([float(to), to + 30.0])
				spans.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
				var ups: Array = []
				for e: Array in spans:
					if not ups.is_empty() and e[0] - ups[-1][1] < 46.0:
						ups[-1][1] = maxf(ups[-1][1], e[1])
					else:
						ups.append(e.duplicate())
				# 비탈이 굽이까지 뻗으면 그 굽이도 들어 올려요
				if not ups.is_empty():
					if not before.is_empty() and not before["high"] and ups[0][0] - RAMP < from + 2.0:
						before["high"] = true
						again = true
					if not after.is_empty() and not after["high"] and ups[-1][1] + RAMP > to - 2.0:
						after["high"] = true
						again = true
				for i in run.size():
					var o := from + i * S
					plan.ways[run[i]]["ups"] = ups.filter(func(e: Array) -> bool: return e[1] > o - RAMP and e[0] < o + S + RAMP).map(func(e: Array) -> Array: return [e[0] - o, e[1] - o])
		if not again:
			return


## 제철소 고가는 도심 한가운데서 한 토막이 무너져 내렸어요
static func _tear(plan: Region) -> void:
	var list: Array[Vector2i] = []
	for k: Vector2i in plan.ways:
		var one: Dictionary = plan.ways[k]
		if one["city"] == "아이언턴" and one["bits"] in [E | W, N | SO] and one["ups"].size() == 1 and one["ups"][0][0] <= 0.0 and one["ups"][0][1] >= S:
			list.append(k)
	if not list.is_empty():
		list.sort()
		plan.ways[list[list.size() / 2]]["torn"] = [27.0, 36.0]


## 이 구역의 나들목과 표지판이 가리키는 도시의 번호. 멀면 -1
static func _gate(plan: Region, k: Vector2i) -> int:
	var best := 16.0
	var pick := -1
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var d := Vector2(t["x"] - k.x, t["y"] - k.y).length() - float(t["r"])
		if d < best:
			best = d
			pick = i
	return pick


# ---------------------------------------------------------------- 길의 모양

static var _paths := {}
static var _decks := {}
static var _lock := Mutex.new()


## 한 칸씩 끊은 곧은 줄
static func _even(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := roundi(a.distance_to(b))
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n))
	return out


## 이 쪽들로 난 길의 가운데 줄들 (구역 안의 칸 좌표). 갈림길이면 여러 줄이에요
static func lines(bits: int) -> Array[PackedVector2Array]:
	_lock.lock()
	if not _paths.has(bits):
		var out: Array[PackedVector2Array] = []
		if bits & E and bits & W:
			out.append(_even(Vector2(0, MID), Vector2(S, MID)))
		if bits & N and bits & SO:
			out.append(_even(Vector2(MID, 0), Vector2(MID, S)))
		for e: Array in [[W, SO, Vector2(0, S), -PI * 0.5], [E, SO, Vector2(S, S), PI], [E, N, Vector2(S, 0), PI * 0.5], [W, N, Vector2(0, 0), 0.0]]:
			if bits & int(e[0]) and bits & int(e[1]):
				var line := PackedVector2Array()
				for i in 49:
					line.append(e[2] + Vector2.from_angle(float(e[3]) + PI * 0.5 * i / 48.0) * MID)
				line[0] = line[0].round()
				line[48] = line[48].round()
				out.append(line)
		if out.is_empty():
			match bits:
				E: out.append(_even(Vector2(2, MID), Vector2(S, MID)))
				W: out.append(_even(Vector2(0, MID), Vector2(S, MID)))
				N: out.append(_even(Vector2(MID, 0), Vector2(MID, S)))
				SO: out.append(_even(Vector2(MID, 2), Vector2(MID, S)))
		_paths[bits] = out
	var got: Array[PackedVector2Array] = _paths[bits]
	_lock.unlock()
	return got


## 길의 높이 0~1. p = 구역 안의 자리
static func rise(one: Dictionary, p: Vector2) -> float:
	if one["high"]:
		return 1.0
	if one["ups"].is_empty():
		return 0.0
	var a := p.x if flat(one["bits"]) else p.y
	var h := 0.0
	for e: Array in one["ups"]:
		h = maxf(h, 1.0 - maxf(e[0] - a, a - e[1]) / RAMP)
	return clampf(h, 0.0, 1.0)


## 이 자리가 길 위인지 (굽이도)
static func on(bits: int, p: Vector2, grow := 0.0) -> bool:
	for line in lines(bits):
		if absf(line[0].x - line[-1].x) < 0.01 or absf(line[0].y - line[-1].y) < 0.01:
			var along := absf(line[0].y - line[-1].y) < 0.01
			var a := p.x if along else p.y
			if absf((p.y if along else p.x) - MID) < HALF + grow and a >= (line[0].x if along else line[0].y) - 0.01:
				return true
		else:                                # 굽이의 가운데는 구역의 모서리
			var c := Vector2(line[0].x if line[0].x in [0.0, 64.0] else line[-1].x, line[0].y if line[0].y in [0.0, 64.0] else line[-1].y)
			if absf(p.distance_to(c) - MID) < HALF + grow:
				return true
	return false


## 칸마다의 높이표 (sector.deck). 길이 없는 구역이면 빈 표
static func heights(plan: Region, key: Vector2i) -> PackedByteArray:
	if plan == null or not plan.ways.has(key):
		return PackedByteArray()
	var one: Dictionary = plan.ways[key]
	var name := hash([one["bits"], one["ups"], one["high"], one.get("torn", [])])
	_lock.lock()
	var got: PackedByteArray = _decks.get(name, PackedByteArray())
	_lock.unlock()
	if not got.is_empty():
		return got
	got.resize(S * S)
	var torn: Array = one.get("torn", [])
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5, y + 0.5)
			if not on(one["bits"], p):
				continue
			var h := rise(one, p)
			var v := FLAT if h >= 0.999 else 1 + int(h * 199.0)
			if not torn.is_empty():
				var a := p.x if flat(one["bits"]) else p.y
				if a > torn[0] and a < torn[1]:
					v = 0
				elif a > torn[0] - 1.0 and a < torn[1] + 1.0:
					v = TORN
			got[y * S + x] = v
	_lock.lock()
	if _decks.size() > 160:
		_decks.clear()
	_decks[name] = got
	_lock.unlock()
	return got


static func value(plan: Region, c: Vector2i) -> int:
	var d := heights(plan, Vector2i(c.x >> 6, c.y >> 6))
	return d[(c.y & 63) * S + (c.x & 63)] if not d.is_empty() else 0


static func style(one: Dictionary) -> Dictionary:
	return CITY.get(one["city"], PLAIN)


static func title(plan: Region, key: Vector2i) -> String:
	return String(style(plan.ways[key])["name"]) if plan.ways.has(key) else ""


# ---------------------------------------------------------------- 짓기 (sector.gd)

## 고가의 굽이가 걸치는 집터는 걸치지 않는 가장 큰 네모로 줄여요
static func spare(s: Sector, blocks: Array[Rect2i]) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for b in blocks:
		var hit := func(r: Rect2i) -> bool:
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if on(s.strip, Vector2(x - s.ox + 0.5, y - s.oy + 0.5), 1.5):
						return true
			return false
		if not hit.call(b):
			out.append(b)
			continue
		var best := Rect2i()
		for corner in 4:
			for w in range(9, b.size.x + 1):
				for h in range(maxi(9, best.get_area() / w + 1), b.size.y + 1):
					var r := Rect2i(b.position + Vector2i((b.size.x - w) * (corner & 1), (b.size.y - h) * (corner >> 1)), Vector2i(w, h))
					if hit.call(r):
						break
					best = r
		if best.size.x > 0:
			out.append(best)
	return out


## 땅을 고른 바로 다음: 길이 지날 자리의 나무와 바위를 걷어요. 고가 밑의 물은 그대로 흘러요
static func grade(s: Sector, plan: Region) -> void:
	var deck := heights(plan, s.key)
	if deck.is_empty():
		return
	for i in deck.size():
		if deck[i] > 0 and deck[i] < FLAT:
			s.tiles[i] = "."
		elif deck[i] >= FLAT and s.tiles[i] in ["t", "R"]:
			s.tiles[i] = ","
	var bits: int = plan.ways[s.key]["bits"]
	for y in S:                               # 갓길 밖 한 칸도 비워 둬요
		for x in S:
			if s.tiles[y * S + x] in ["t", "R"] and on(bits, Vector2(x + 0.5, y + 0.5), 1.6):
				s.tiles[y * S + x] = ","


## 다 지은 다음: 길을 막는 것을 치우고, 비탈의 옆을 막고, 기둥과 차와 표지판을 세워요
static func finish(s: Sector, plan: Region) -> void:
	var deck := heights(plan, s.key)
	if deck.is_empty():
		return
	var one: Dictionary = plan.ways[s.key]
	var town: bool = plan.kind_at(s.key) != Region.WILD
	var yard: bool = plan.ports.has(s.key)
	if not yard:
		_clear(s, deck, town)
	_bar(s, plan, deck)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, s.key, "way"])
	if not yard:
		_piers(s, plan, one, deck)
		_slips(s, plan, one, deck)
	_traffic(s, plan, one, deck, rng)
	if not yard:
		_signs(s, plan, one, deck)


static func _clear(s: Sector, deck: PackedByteArray, town: bool) -> void:
	for k: Vector3i in s.loot.keys():
		var i := (k.y - s.oy) * S + k.x - s.ox
		if k.z == 0 and deck[i] > 0:
			s.loot.erase(k)
	var gone := {}
	for c: Vector2i in s.things.keys():
		if deck[(c.y - s.oy) * S + c.x - s.ox] > 0:
			var f: Dictionary = s.things[c]
			gone[Vector2i(f["of"][0], f["of"][1]) if f.has("of") else c] = true
	for c: Vector2i in s.things.keys():
		var f: Dictionary = s.things[c]
		if gone.has(c) or f.has("of") and gone.has(Vector2i(f["of"][0], f["of"][1])):
			s.set_tile(c, f.get("under", s.tile_at(c)))
			s.things.erase(c)
	for n in range(s.vehicles.size() - 1, -1, -1):
		var v: Dictionary = s.vehicles[n]
		var half: float = float(Vehicle.KINDS[v["kind"]]["len"]) * 0.5
		for k: float in [-1.0, 0.0, 1.0]:
			var q := Vector2i((Vector2(v["x"], v["y"]) / 48.0 - Vector2(s.ox, s.oy) + Vector2.from_angle(v["dir"]) * half * k).floor())
			if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S and deck[q.y * S + q.x] > 0:
				s.vehicles.remove_at(n)
				break
	for i in deck.size():
		if deck[i] == 0 or s.roof[i] > 0:
			continue
		if deck[i] < FLAT:
			s.tiles[i] = "."
			s.paving[i] = Sector.ASPHALT
		elif s.tiles[i] in ["t", "R", "k", "l", "x", "F", "B"] or town and s.tiles[i] != "~":
			s.tiles[i] = "." if town else ","
			if town:
				s.paving[i] = Sector.ASPHALT


## 비탈의 옆과 고가 밑의 벽은 걸어서 못 지나가요 (칸과 칸 사이의 얇은 벽으로)
static func _bar(s: Sector, plan: Region, deck: PackedByteArray) -> void:
	for y in S:
		for x in S:
			var v := deck[y * S + x]
			if v <= FOOT or v >= FLAT:
				continue
			for k in 4:
				var d := WorldMap.DIRS[k]
				var q := Vector2i(x, y) + d
				var to := deck[q.y * S + q.x] if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S else value(plan, Vector2i(s.ox, s.oy) + q)
				if to != 0 and to < FLAT:
					continue
				s.edge[y * S + x] |= 1 << k
				if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S:
					s.edge[q.y * S + q.x] |= 1 << (k ^ 1)


## 길을 따라 a, 옆으로 d인 칸
static func _cell(s: Sector, one: Dictionary, a: int, d: int) -> Vector2i:
	return Vector2i(s.ox, s.oy) + (Vector2i(a, d) if flat(one["bits"]) else Vector2i(d, a))


static func _piers(s: Sector, plan: Region, one: Dictionary, deck: PackedByteArray) -> void:
	var id: String = style(one)["pier"]
	if not straight(one["bits"]):
		if one["high"]:                        # 굽이는 가운데 줄을 따라
			for line in lines(one["bits"]):
				for i in range(6, line.size() - 1, 12):
					var c := Vector2i(line[i].floor())
					Plants.put(s, Vector2i(s.ox, s.oy) + c, id, 0)
		return
	var rails := Railway.band(plan, s.key) if plan.lines.has(s.key) else PackedByteArray()
	for a: int in ([5, 16, 23, 39, 49, 60] if not rails.is_empty() else range(5, S - 2, 11)):      # 선로에는 안 세워요
		for d: int in [27, 35]:
			var c := _cell(s, one, a, d) - Vector2i(s.ox, s.oy)
			if not rails.is_empty() and (rails[c.y * S + c.x] == 2 or rails[(c.y + 1) * S + c.x + 1] == 2):
				continue
			if deck[c.y * S + c.x] == FLAT and deck[(c.y + 1) * S + c.x + 1] == FLAT:
				Plants.put(s, _cell(s, one, a, d), id, 0)


## 나들목: 고가로 넘는 길까지 땅으로 이어지는 둥근 길. 비탈이 시작하기 전의 갓길에서 갈라져요
static func slips(plan: Region, key: Vector2i) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var one: Dictionary = plan.ways[key]
	var bits: int = one["bits"]
	if one.has("rest"):                       # 휴게소로 들어가고 나오는 길
		var down: bool = one["rest"] > 0
		for e: Array in [[2.0, 20.0], [62.0, 46.0]]:
			var line := PackedVector2Array()
			for i in 21:
				var q := Vector2(e[0], 36.6 if down else 27.4).bezier_interpolate(Vector2(lerpf(e[0], e[1], 0.7), 38.0 if down else 26.0), Vector2(e[1], 50 if down else 14), Vector2(e[1], 64 if down else 0), i / 20.0)
				line.append(q if flat(bits) else Vector2(q.y, q.x))
			out.append(line)
		return out
	if not straight(bits) or one["ups"].size() != 1 or plan.kind_at(key) != Region.WILD or plan.ports.has(key):
		return out
	if plan.roads_at(key) & (1 if flat(bits) else 2) == 0 or one["ups"][0][0] > 0.0 or one["ups"][0][1] > 12.0 or plan.lines.has(key) or plan.is_wet(key):
		return out
	for far: float in [58.0, 6.0]:
		var line := PackedVector2Array()
		var p0 := Vector2(46, 36.6 if far > 32.0 else 27.4)
		for i in 21:
			var t := i / 20.0
			var q := p0.bezier_interpolate(Vector2(30, 38.0 if far > 32.0 else 26.0), Vector2(20, far), Vector2(1.5, far), t)
			line.append(q if flat(bits) else Vector2(q.y, q.x))
		out.append(line)
	return out


static func _slips(s: Sector, plan: Region, _one: Dictionary, deck: PackedByteArray) -> void:
	for line in slips(plan, s.key):
		for i in line.size() - 1:
			for y in range(maxi(0, floori(minf(line[i].y, line[i + 1].y) - 2)), mini(S, ceili(maxf(line[i].y, line[i + 1].y) + 2))):
				for x in range(maxi(0, floori(minf(line[i].x, line[i + 1].x) - 2)), mini(S, ceili(maxf(line[i].x, line[i + 1].x) + 2))):
					var p := Vector2(x + 0.5, y + 0.5)
					var j := y * S + x
					if deck[j] == 0 and s.roof[j] == 0 and s.tiles[j] in [",", ":", "t", "R", "."] and p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) < 1.7:
						s.tiles[j] = "."
						s.paving[j] = Sector.ASPHALT


## 끝내 못 빠져나간 차들. 도시에 가까울수록 빽빽하고, 도시에서 나가는 쪽 차로가 더 막혀요
static func _traffic(s: Sector, plan: Region, one: Dictionary, deck: PackedByteArray, rng: RandomNumberGenerator) -> void:
	var bits: int = one["bits"]
	if not straight(bits):
		return
	var along := flat(bits)
	var near := 1.0
	var away := 1.0
	if int(one["gate"]) >= 0:
		var t: Dictionary = plan.towns[one["gate"]]
		var to := Vector2(t["x"] - s.key.x, t["y"] - s.key.y)
		near = clampf(to.length() / (float(t["r"]) + 12.0), 0.0, 1.0)
		away = -signf(to.x if along else to.y)
	var thick := lerpf(0.62, 0.09, near)
	var toll: bool = plan.ports.has(s.key)
	for side: float in [-1.0, 1.0]:            # 오른쪽으로 달려요: +x는 y가 큰 쪽, +y는 x가 작은 쪽
		var ahead := side if along else -side
		var much := thick * (1.25 if ahead == away else 0.5)
		for lane: float in LANES:
			var a := rng.randf_range(2.0, 7.0)
			while a < S - 3.0:
				if rng.randf() < much and not (toll and a > 16.0 and a < 48.0):
					var p := Vector2(a, MID + side * lane)
					if not along:
						p = Vector2(p.y, p.x)
					_wreck(s, one, deck, rng, p, (0.0 if ahead > 0.0 else PI) if along else (PI * 0.5 if ahead > 0.0 else -PI * 0.5))
				a += rng.randf_range(4.6, 6.2)
	for i in rng.randi_range(1, 3) + int(thick * 14.0):
		var c := _cell(s, one, rng.randi_range(2, S - 3), rng.randi_range(27, 36))
		var j := (c.y - s.oy) * S + c.x - s.ox
		if deck[j] >= FLAT:
			s.foes.append([c.x, c.y, "walker^"])
		elif deck[j] > 0 and s.tiles[j] == ".":
			Traces.foe(s, c, "walker")
	# 차 사이에 흘리고 간 짐
	for i in 1 + int(thick * 5.0):
		var c := _cell(s, one, rng.randi_range(3, S - 4), [27, 31, 32, 36][rng.randi_range(0, 3)])
		var j := (c.y - s.oy) * S + c.x - s.ox
		var bag: Dictionary = Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)]
		if deck[j] == FLAT:
			s.loot[Vector3i(c.x, c.y, 1)] = {"searched": false, "items": bag.duplicate()}
		elif deck[j] > 0 and deck[j] < FLAT and not s._vehicle_near(c, 2.0):
			if rng.randf() < 0.5:
				Traces.pile(s, c, bag)
			else:
				Traces.put(s, c, ["luggage", "trash", "blood"][rng.randi_range(0, 2)], 0, {"n": rng.randi_range(0, 3)})


static func _wreck(s: Sector, one: Dictionary, deck: PackedByteArray, rng: RandomNumberGenerator, p: Vector2, dir: float) -> void:
	var c := Vector2i(p.floor())
	if c.x < 0 or c.y < 0 or c.x >= S or c.y >= S:
		return
	var v := deck[c.y * S + c.x]
	var roll := rng.randf()
	var type: String = "any" if roll < 0.7 else ["truck", "bus", "van", "camper", "ambulance"][rng.randi_range(0, 4)]
	var skew := dir + rng.randf_range(-0.09, 0.09) + (rng.randf_range(-0.5, 0.5) if rng.randf() < 0.12 else 0.0)
	if v == 0 or v > 1 and v < FLAT or v == TORN:
		return                                   # 비탈에는 안 세워요
	if v == 1:
		s._add_vehicle(rng, type, Vector2i(s.ox, s.oy) + c, skew, 0.45, p - Vector2(c) - Vector2(0.5, 0.5))
		return
	if type == "any":
		type = s._pick_car(rng)
	var st: Dictionary = Vehicle.KINDS[type]
	for k: float in [-0.5, 0.5]:                 # 앞뒤 끝까지 고가 위여야 해요
		var q := Vector2i((p + Vector2.from_angle(skew) * float(st["len"]) * k).floor())
		if q.x < 0 or q.y < 0 or q.x >= S or q.y >= S or deck[q.y * S + q.x] != FLAT:
			return
	for o in s.vehicles:
		if (Vector2(o["x"], o["y"]) / 48.0 - Vector2(s.ox, s.oy)).distance_to(p) < (float(st["len"]) + float(Vehicle.KINDS[o["kind"]]["len"])) * 0.5 and int(o.get("level", 0)) == 1 \
				and absf((Vector2(o["x"], o["y"]) / 48.0 - Vector2(s.ox, s.oy) - p).cross(Vector2.from_angle(dir))) < 1.6:
			return
	s.vehicles.append({"id": "%d,%d,h%d" % [s.key.x, s.key.y, s.vehicles.size()], "kind": type, "x": (s.ox + p.x) * 48.0, "y": (s.oy + p.y) * 48.0, "dir": skew, "level": 1,
		"fuel": float(st["tank"]) * rng.randf_range(0.05, 0.5), "hp": 0.0 if rng.randf() < 0.4 else float(st["hp"]) * rng.randf_range(0.4, 1.0), "air": false, "tint": rng.randi_range(0, 11), "shells": 0})


## 도시 가까이의 큰 초록 표지판. 글씨는 그 도시의 이름이에요
static func _signs(s: Sector, plan: Region, one: Dictionary, deck: PackedByteArray) -> void:
	if int(one["gate"]) < 0 or not one["bits"] in [E | W, N | SO] or not (one["ups"] as Array).is_empty() or posmod(s.key.x + s.key.y, 3) != 0:
		return
	var turn := 1 if flat(one["bits"]) else 0
	var c := _cell(s, one, 12, 24)
	for d in 16:                               # 길 위로 걸친 문형 표지판. 양 끝의 기둥만 막혀요
		var q := _cell(s, one, 12, 24 + d)
		if s.things.has(q):
			s.set_tile(q, s.things[q].get("under", "."))
			s.things.erase(q)
	if Themes.over(s, c, "gantry", turn, 1, 14):
		var main := c + Plants.span("gantry", turn) - Vector2i.ONE
		s.things[main]["sign"] = Region.TOWN_NAMES.find(plan.towns[one["gate"]]["name"])


# ---------------------------------------------------------------- 오르내리기

## 이 자리의 길의 높이 0~1 (고가가 아니면 0)
static func height_at(w: WorldMap, pos: Vector2) -> float:
	var key := Vector2i(floori(pos.x / 3072.0), floori(pos.y / 3072.0))
	if w.plan == null or not w.plan.ways.has(key):
		return 0.0
	return rise(w.plan.ways[key], pos / 48.0 - Vector2(key * S))


## 비탈을 오르내리며 층을 바꿔요. 돌려주는 값 = 지금 층의 높이에 더할 만큼 (비탈이 아니면 0)
static func tread(w: WorldMap, who: Node2D) -> float:
	var v := w.deck_at(w.cell_of(who.position))
	if v <= 1 or v >= FLAT:
		return 0.0
	var h := height_at(w, who.position)
	if who.level == 0 and h > 0.92:
		who.level = 1
	elif who.level == 1 and h < 0.87:
		who.level = 0
	return h - who.level


## 좀비가 고가 위의 사람에게(또는 고가에서 땅의 사람에게) 가려면 지나야 하는 비탈의 꼭대기. 없으면 INF
static func way_to(w: WorldMap, z: Node2D, p: Node2D) -> Vector2:
	if z.level == p.level or w.plan == null or z.level > 1 or p.level > 1:
		return Vector2.INF
	var up: Node2D = p if p.level == 1 else z
	if w.deck_at(w.cell_of(up.position)) <= LIP:
		return Vector2.INF
	var home := Vector2i(floori(up.position.x / 3072.0), floori(up.position.y / 3072.0))
	var best := 5200.0
	var pick := Vector2.INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := home + Vector2i(dx, dy)
			var one: Dictionary = w.plan.ways.get(k, {})
			if one.is_empty() or one["high"]:
				continue
			for e: Array in one["ups"]:
				for a: float in [e[0] - 1.2, e[1] + 1.2]:
					if a < 0.5 or a > 63.5:
						continue
					var at := (Vector2(k * S) + (Vector2(a, MID) if flat(one["bits"]) else Vector2(MID, a))) * 48.0
					var d := at.distance_to(z.position) + at.distance_to(p.position)
					if d < best:
						best = d
						pick = at
	return pick


# ---------------------------------------------------------------- 그리기

## 땅에 붙은 길과 나들목, 고가의 그림자. 땅 덩어리를 만들 때 같이 그려 둬요 (iso_view.gd)
static func paint(v: IsoView, key: Vector2i) -> void:
	var plan := v.world.plan
	if plan == null or v.world.test_map or key.y < 0:
		return
	var sector := Vector2i((key.x * IsoView.CHUNK) >> 6, (key.y * IsoView.CHUNK) >> 6)
	if not plan.ways.has(sector) or not v.world.is_loaded(sector):
		return
	var one: Dictionary = plan.ways[sector]
	var o := Vector2(sector * S)
	var rect := Rect2(Vector2(key * IsoView.CHUNK) - o, Vector2.ONE * IsoView.CHUNK)
	var box := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var snow: float = 0.4 if v.world.season == 3 else 0.0
	var road := Color("4c4d50").lerp(Color("dfe6ec"), snow)
	var white := Color("d8d8d0", 0.86)
	for line in slips(plan, sector):
		for e: Array in [[1.75, road.darkened(0.25)], [1.55, road]]:
			for q in Railway._ribbon(line, -float(e[0]), float(e[0])):
				Railway._lay(v, o, box, rect, q, e[1])
		for s: float in [-1.3, 1.3]:
			for q in Railway._ribbon(line, s - 0.05, s + 0.05):
				Railway._lay(v, o, box, rect, q, white)
	var bits: int = one["bits"]
	var far: bool = one["high"]
	if far or not (one["ups"] as Array).is_empty():      # 고가의 그림자
		for line in lines(bits):
			var quads := Railway._ribbon(line, -HALF, HALF)
			for i in quads.size():
				if rise(one, (line[i] + line[i + 1]) * 0.5) > 0.9:
					var moved := PackedVector2Array()
					for p in quads[i]:
						moved.append((p + Vector2(0.7, 0.2)).clamp(Vector2.ZERO, Vector2(S, S)))
					Railway._lay(v, o, box, rect, moved, Color(0, 0, 0, 0.42))
	if far:
		return
	var all := lines(bits)
	var low := func(q: Vector2) -> bool: return rise(one, q) < 0.004
	for turn in (all.size() * 3 if all.size() > 1 else 1):      # 갈림길이면 길바닥을 다 깐 다음에 줄을 그어요
		var line := all[turn % all.size()]
		var lays: Array = [[-HALF - 0.25, HALF + 0.25, Color("5e5a50").lerp(Color("dfe6ec"), snow), 0], [-HALF, HALF, road, 0], [-0.55, 0.55, road.darkened(0.16), 0]]
		for s: float in [-1.0, 1.0]:
			lays.append([s * 5.55 - 0.07, s * 5.55 + 0.07, white, 0])
			lays.append([s * 0.75 - 0.06, s * 0.75 + 0.06, Color("d8a83a", 0.9), 0])
			lays.append([s * 3.2 - 0.06, s * 3.2 + 0.06, white, 1])
		if all.size() > 1:
			lays = [lays.slice(0, 1), lays.slice(1, 2), lays.slice(3)][turn / all.size()]
		for e: Array in lays:
			var quads := Railway._ribbon(line, e[0], e[1])
			var walked := 0.0
			for i in quads.size():
				var mid := (line[i] + line[i + 1]) * 0.5
				var long := line[i].distance_to(line[i + 1])
				walked += long
				if not rect.grow(8.0).has_point(mid) or not low.call(mid):
					continue
				if e[3] == 1 and fposmod(walked, 5.0) > 2.4:
					continue
				if turn >= all.size() * 2 and _shared(all, turn % all.size(), (quads[i][0] + quads[i][2]) * 0.5):
					continue
				Railway._lay(v, o, box, rect, quads[i], e[2])
	# 갈라진 틈과 땜질한 자국
	var deck := v.world.deck_of(sector)
	for i in 26:
		var h := Region._hash(int(key.x) * 311 + i, key.y * 5 + i * 7)
		var p := rect.position + Vector2(h % 997 / 997.0, (h / 997) % 991 / 991.0) * IsoView.CHUNK
		if deck.is_empty() or deck[clampi(int(p.y), 0, 63) * S + clampi(int(p.x), 0, 63)] != 1:
			continue
		var g := v._iso_t(o.x + p.x, o.y + p.y)
		if h % 3 == 0:
			v._m.poly(v._ellipse(g, 7.0 + h % 9, 3.0 + h % 4), Color(0, 0, 0, 0.13))
		else:
			var to := g + Vector2(8.0 + h % 14, float(h % 9) - 4.0)
			v._m.line(g, to, Color(0, 0, 0, 0.26), 1.4)
			v._m.line(to, to + Vector2(6.0, 4.0 - h % 8), Color(0, 0, 0, 0.22), 1.1)


## 고가와 비탈을 이루는 조각들: 줄(대각선) → [가로(x - y)의 처음, 끝, 조각들]. 조각 = [[가운데, 네 귀 p, 높이 넷, 옆자리 s0, 걸어온 길이, 바깥 면들], ...]. 구역마다 한 번만 만들어요
static func pieces(plan: Region, key: Vector2i) -> Dictionary:
	var one: Dictionary = plan.ways[key]
	var out := {}
	var all := lines(one["bits"])
	var torn: Array = one.get("torn", [])
	for n in all.size():
		var line := all[n]
		var walked := 0.0
		for i in line.size() - 1:
			var mid := (line[i] + line[i + 1]) * 0.5
			var long := line[i].distance_to(line[i + 1])
			walked += long
			var a0 := line[i].x if flat(one["bits"]) else line[i].y
			if not torn.is_empty() and a0 + 0.5 > torn[0] and a0 + 0.5 < torn[1]:
				continue
			if rise(one, line[i]) <= 0.004 and rise(one, line[i + 1]) <= 0.004:
				continue
			var ends: int = 0
			if not torn.is_empty():
				ends = 1 if absf(a0 + 1.0 - torn[0]) < 0.6 else (2 if absf(a0 - torn[1]) < 0.6 else 0)
			var h0 := rise(one, line[i])
			var h1 := rise(one, line[i + 1])
			for j in 12:
				var strip: PackedVector2Array = Railway._ribbon(line.slice(maxi(0, i - 1), mini(line.size(), i + 3)), j - 6.0, j - 5.0)[1 if i > 0 else 0]
				var c := (strip[0] + strip[2]) * 0.5
				var edge := 0                      # 이 조각의 바깥 면: 1 = 왼쪽(-), 2 = 오른쪽(+)
				if j == 0 or j == 11:
					edge = 1 if j == 0 else 2
					if _shared(all, n, c + (c - mid).normalized() * 0.4):      # 갈림길에서 다른 길과 겹치는 데는 난간이 없어요
						edge = 0
				var d := floori(c.x + c.y - 0.499)
				if not out.has(d):
					out[d] = [INF, -INF, []]
				out[d][0] = minf(out[d][0], c.x - c.y)
				out[d][1] = maxf(out[d][1], c.x - c.y)
				out[d][2].append([c, strip, h0, h1, j, walked, edge, ends, all.size() > 1 and _shared(all, n, c)])
	return out


## 이 자리가 갈림길의 다른 길 위이기도 한지
static func _shared(all: Array[PackedVector2Array], n: int, p: Vector2) -> bool:
	for m in all.size():
		if m != n and _beside(all[m], p):
			return true
	return false


static func _beside(line: PackedVector2Array, p: Vector2) -> bool:
	for i in range(0, line.size() - 1, 3):
		var b := line[mini(i + 3, line.size() - 1)]
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], b)) < HALF - 0.1:
			return true
	return false


## 조각 하나: 옆판, 길바닥과 차선, 난간. k = 비쳐 보이는 정도
static func piece(v: IsoView, key: Vector2i, one: Dictionary, e: Array, k: float) -> void:
	var o := Vector2(key * S)
	var st := style(one)
	var p: PackedVector2Array = e[1]
	var z0: float = e[2] * WorldMap.LOW_H
	var z1: float = e[3] * WorldMap.LOW_H
	var g: Array[Vector2] = []
	for i in 4:
		g.append(v._iso_t(o.x + p[i].x, o.y + p[i].y))
	var up := [Vector2(0, z0), Vector2(0, z1), Vector2(0, z1), Vector2(0, z0)]
	var t: Array[Vector2] = []
	for i in 4:
		t.append(g[i] - up[i])
	var h := Region._hash(int(o.x + e[0].x * 3.0), int(o.y + e[0].y * 3.0))
	var thick := 13.0
	var floating: bool = e[2] > 0.999 and e[3] > 0.999
	var side: Array = st["side"]
	# 무너진 끝의 단면과 튀어나온 철근
	if e[7] != 0:
		var i := 1 if e[7] == 1 else 0
		var j := 2 if e[7] == 1 else 3
		if e[7] == 1:
			v._m.poly(PackedVector2Array([t[i], t[j], t[j] + Vector2(0, 14 + h % 8), t[i] + Vector2(0, 12 + h % 5)]), Color(Color("6a645a"), k))
			for m in 3:
				var q := t[i].lerp(t[j], 0.2 + m * 0.3) + Vector2(0, 6)
				v._m.line(q, q + (t[1] - t[0]).normalized() * (9.0 + (h >> m) % 9) + Vector2(0, 5 + m * 2), Color(Color("8a4a2c"), k), 1.6)
	var road := Color(String(st["road"])).darkened(0.5 + 0.02 * (h % 4))
	if v.world.season == 3:
		road = road.lerp(Color("dfe6ec"), 0.4)
	var top := PackedVector2Array(t)
	if Art.ready():
		# 아스팔트 그림은 8 × 8칸짜리 마름모예요. 땅과 같은 자리의 결을 써요
		var c := Vector2(fposmod(o.x + e[0].x, 8.0), fposmod(o.y + e[0].y, 8.0)).clamp(Vector2.ONE * 0.6, Vector2.ONE * 7.4)
		var q := PackedVector2Array()
		for i in 4:
			var u: Vector2 = c + p[i] - e[0]
			q.append(Vector2(256.0 + (u.x - u.y) * 32.0, (u.x + u.y) * 16.0))
		v._m.quad(Art.at("asphalt"), top, q, Color(road.lightened(0.42), k))
	else:
		v._m.poly(top, Color(road, k))
	# 차선
	var s0: float = e[4] - 6.0
	var stripe := func(at: float, w: float, col: Color) -> void:
		var a := at - s0
		if a < 0.0 or a >= 1.0:
			return
		var f0 := clampf(a - w, 0.0, 1.0)
		var f1 := clampf(a + w, 0.0, 1.0)
		v._m.poly(PackedVector2Array([t[0].lerp(t[3], f0), t[1].lerp(t[2], f0), t[1].lerp(t[2], f1), t[0].lerp(t[3], f1)]), Color(col, col.a * k))
	for s: float in ([] if e[8] else [-1.0, 1.0]):
		stripe.call(s * 5.35, 0.07, Color("d8d8d0", 0.86))
		stripe.call(s * 0.6, 0.07, Color("d8a83a", 0.9))
		if fposmod(e[5], 5.0) <= 2.4:
			stripe.call(s * 3.2, 0.07, Color("d8d8d0", 0.86))
	if int(e[5]) % 11 == 0 and floating:       # 상판이 이어지는 쇠 이음매
		v._m.line(t[0], t[3], Color(0.1, 0.1, 0.1, 0.55 * k), 2.0)
	if e[6] == 0:
		return
	# 바깥 면. 앞을 보는 쪽이면 옆판까지, 뒤쪽이면 난간의 안쪽만 보여요
	var i := 0 if e[6] == 1 else 3
	var j := 1 if e[6] == 1 else 2
	var mid := (p[0] + p[2]) * 0.5
	var out: Vector2 = ((p[i] + p[j]) * 0.5 - mid).normalized()
	var front := out.x + out.y > 0.02
	var lit := 0.0 if out.y > out.x else 0.14
	var a := t[i]
	var b := t[j]
	if front:
		var lo_a := a + Vector2(0, thick if floating else z0)
		var lo_b := b + Vector2(0, thick if floating else z1)
		if floating and int(e[5]) % 16 in [6, 7, 8] and v.world.tile_at(Vector2i((o + e[0]).floor())) == "~":      # 물에 박은 굵은 교각
			var stone := Color("8d897e").darkened(lit + 0.12)
			v._m.poly(PackedVector2Array([lo_a, lo_b, g[j] + Vector2(0, 7), g[i] + Vector2(0, 7)]), Color(stone, k))
			v._m.poly(PackedVector2Array([g[i] - Vector2(0, 7), g[j] - Vector2(0, 7), g[j] + Vector2(0, 7), g[i] + Vector2(0, 7)]), Color(Color("2c3a34"), 0.55 * k))
			v._m.line(g[i] + Vector2(0, 7), g[j] + Vector2(0, 7), Color(0.8, 0.9, 0.92, 0.4 * k), 2.0)
			if int(e[5]) % 16 == (8 if e[6] == 2 else 6):
				v._m.line(lo_a if e[6] == 1 else lo_b, (g[i] if e[6] == 1 else g[j]) + Vector2(0, 7), Color(stone.lightened(0.2), k), 2.0)
		v._m.poly(PackedVector2Array([a, b, lo_b, lo_a]), Color(Color(String(side[h % 5 / 4])).darkened(lit + (0.0 if floating else 0.1)), k))
		if floating:
			v._m.line(a + Vector2(0, 9), b + Vector2(0, 9), Color(Color(String(side[1])).darkened(lit + 0.2), k), 2.0)
			if int(e[5]) % 3 == 0:                  # 옆판의 세로 이음새와 물 흐른 자국
				v._m.line(a, a + Vector2(0, thick), Color(0, 0, 0, 0.3 * k), 1.6)
			if h % 9 == 0:
				v._m.poly(PackedVector2Array([a.lerp(b, 0.3), a.lerp(b, 0.42), a.lerp(b, 0.4) + Vector2(0, 11), a.lerp(b, 0.34) + Vector2(0, 11)]), Color(0.2, 0.1, 0.05, 0.3 * k))
		elif h % 4 == 0:
			v._m.line(a + Vector2(0, z0 * 0.5), b + Vector2(0, z1 * 0.5), Color(0, 0, 0, 0.14 * k), 1.4)
	var tall := 15.0
	var rail := Color(String(st["rail"]))
	var up_r := Vector2(0, tall * minf(1.0, maxf(e[2], e[3]) * 5.0))
	v._m.poly(PackedVector2Array([a - up_r, b - up_r, b, a]), Color(rail.darkened(lit + (0.0 if front else 0.28)), k))
	v._m.line(a - up_r, b - up_r, Color(rail.lightened(0.22), k), 3.0)
	if one["city"] == "그레이하버" and int(e[5]) % 2 == 0:       # 쇠살 난간의 틈
		v._m.poly(PackedVector2Array([a.lerp(b, 0.2) - up_r * 0.75, a.lerp(b, 0.8) - up_r * 0.75, a.lerp(b, 0.8) - up_r * 0.25, a.lerp(b, 0.2) - up_r * 0.25]), Color(0.08, 0.1, 0.09, 0.55 * k))
	var glow: String = st["glow"]
	if glow != "" and v.world.mains:
		if one["city"] == "레드필드" and front:             # 옆판을 따라 이어진 네온
			var hue := Color(glow) if int(e[5]) / 16 % 2 == 0 else Color("4ad8ff")
			var on := Streets.shine(v)
			v._m.line(a + Vector2(0, 4), b + Vector2(0, 4), Color(hue.r * on.r, hue.g * on.g, hue.b * on.b, k), 2.6)
			if v.world.darkness > 0.2:
				v._m.line(a + Vector2(0, 4), b + Vector2(0, 4), Color(hue.r * on.r, hue.g * on.g, hue.b * on.b, 0.2 * k), 10.0)
	if int(e[5]) % 14 == 7 and floating:        # 가로등
		_lamp(v, a - up_r, (t[3 - i] - a if e[6] == 1 else t[1] - a), glow, k, one["city"])


static func _lamp(v: IsoView, at: Vector2, inward: Vector2, glow: String, k: float, city: String) -> void:
	var col := Color("5a6064") if city != "그레이하버" else Color("3c5748")
	var head := at + Vector2(0, -96) + inward.normalized() * 22.0
	v._m.line(at, at + Vector2(0, -92), Color(col, k), 3.6)
	v._m.line(at + Vector2(0, -92), head, Color(col, k), 3.0)
	v._m.line(head - Vector2(7, 0), head + Vector2(7, 3), Color(col.darkened(0.2), k), 5.0)
	if v.world.mains and v.world.darkness > 0.25:
		var on := Streets.shine(v)
		var hue := Color(glow if glow != "" else "ffe8c0") * Color(on.r, on.g, on.b)
		v._m.circle(head + Vector2(0, 3), 4.0, Color(hue, k))
		v._m.circle(head + Vector2(0, 3), 15.0, Color(hue, 0.18 * k * v.world.darkness))


## 이 줄에 걸친 고가의 조각들. 밑에 있는 나를 가리면 둥글게 비쳐 보여요
static func draw_row(v: IsoView, d: int) -> void:
	for sec: Sector in v.decks:
		var row := d - sec.ox - sec.oy
		if not sec.span.has(row):
			continue
		var line: Array = sec.span[row]
		var skew := (sec.ox - sec.oy) * 32.0 - v._ox
		var left: float = skew + line[0] * 32.0
		var right: float = skew + line[1] * 32.0
		if right < v._view.position.x - 80.0 or left > v._view.end.x + 80.0:
			continue
		var hide: bool = v.player.lift < 0.3 and v.world.floors.now == 0
		var one: Dictionary = v.world.plan.ways[sec.key]
		var body := v._iso(v.player.position) - Vector2(0, 24)
		var o := Vector2(sec.ox, sec.oy)
		var dusk := v._dusk()
		var lift := Vector2(0, WorldMap.LOW_H)
		var near := false
		hide = hide and left < body.x + 200.0 and right > body.x - 200.0 and absf(v._iso_t(o.x + line[2][0][0].x, o.y + line[2][0][0].y).y - 36.0 - body.y) < 240.0
		for e: Array in (line[2] if hide else []):
			var c: Vector2 = v._iso_t(o.x + e[0].x, o.y + e[0].y) - lift * float(e[2])
			if absf(c.x - body.x) < 200.0 and absf(c.y - body.y) < 200.0:
				near = true
				break
		var look := v.world.season + int(v.world.mains) * 4 + roundi(dusk * 4.0) * 8
		if not near:
			_stick(v, Vector4i(sec.key.x, sec.key.y, row, -1), look, sec.key, one, line[2], 1.0)
			continue
		for n in line[2].size():               # 가리는 줄은 조각마다 여섯 단계로 비쳐요
			var e: Array = line[2][n]
			var c: Vector2 = v._iso_t(o.x + e[0].x, o.y + e[0].y) - lift * float(e[2])
			var step := roundi(smoothstep(85.0, 185.0, Vector2(c.x - body.x, (c.y - body.y) * 1.5).length()) * 5.0)
			_stick(v, Vector4i(sec.key.x, sec.key.y, row, n * 6 + step), look, sec.key, one, [e], lerpf(0.16, 1.0, step / 5.0))


## 만들어 둔 모양이 있으면 그대로 붙이고, 없거나 낡았으면 새로 만들어요
static func _stick(v: IsoView, name: Vector4i, look: int, key: Vector2i, one: Dictionary, row: Array, k: float) -> void:
	var made: IsoView.Mesh2 = v.deck_rows.get(name)
	if made == null or made.rev != look:
		var was := v._m
		made = IsoView.Mesh2.new()
		made.rev = look
		made.base = Vector2(v._ox, v._oy)
		v._m = made
		for e: Array in row:
			piece(v, key, one, e, k)
		made.pad()
		v._m = was
		if v.deck_rows.size() > 5000:
			v.deck_rows.clear()
		v.deck_rows[name] = made
	else:
		made.rebase(Vector2(v._ox, v._oy))
	v._join(made)
	v._m.cols.append_array(made.cols)


# ---------------------------------------------------------------- 지도 (map_panel.gd)

static func sketch(plan: Region) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for k: Vector2i in plan.ways:
		for line in lines(plan.ways[k]["bits"]):
			var p := PackedVector2Array()
			var many := 1 if line[0].x == line[-1].x or line[0].y == line[-1].y else 8
			for j in many + 1:
				p.append(Vector2(k) + line[(line.size() - 1) * j / many] / S)
			out.append(p)
	return out


## 문형 표지판의 글씨: 도시의 이름과 나가는 화살표
static func board(v: IsoView, from: Vector2i, main: Vector2i, lay: int, town: int, col: Color) -> void:
	var name := "hwy_%d" % town
	if not Art.has(name):
		return
	var e: Array = Art.at(name)
	var k := 27.0 / float(e[2].y)
	var wide: float = e[2].x * k
	var face := v._iso_t(from.x + 8.0, main.y + 0.62) if lay == 0 else v._iso_t(main.x + 0.62, main.y + 1 - 8.0)
	var slope := 0.5 if lay == 0 else -0.5
	for part: float in [-112.0, 112.0]:
		var a := face + Vector2(part - wide * 0.5, (part - wide * 0.5) * slope - 138.0)
		var b := a + Vector2(wide, wide * slope)
		v._m.quad(e, PackedVector2Array([a - Vector2(0, 27), b - Vector2(0, 27), b, a]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), Color("f4f6f0", col.a) * Color(col.r, col.g, col.b))
