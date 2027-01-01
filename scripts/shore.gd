class_name Shore
extends RefCounted
## 물 위로 난 길을 손봐요. 도시 구역은 사방에 길을 두르고 마을을 잇는 길은 두 번 꺾여서, 바닷가에서는
## 아무 데로도 안 가는 길이 바다 위를 떠다녔어요. 건너편에 닿는 곧은 다리만 남기고, 나머지는 물가에서 끝내요.
## 다른 것들이 자리를 다 잡은 맨 마지막에 해서, 이미 있던 곳의 자리는 달라지지 않아요 (region.gd의 _init)

const S := 64
const STEP: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0)]      # 비트 1은 아래로, 비트 2는 오른쪽으로 가는 길
const SPAN := 5                         # 이보다 긴 다리는 놓지 않아요 (구역)
const ROUND := 14                       # 뭍으로 돌아가는 길이 이보다 가까우면 긴 다리가 없어도 돼요
const WAY: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]


static func _wet(plan: Region, c: Vector2i) -> bool:
	return plan.water_at(c.x, c.y, plan.segments_near(Rect2(c, Vector2.ONE))) == 2


## k 구역의 그 변을 따라 난 길이 물에 닿는지
static func soaked(plan: Region, k: Vector2i, bit: int) -> bool:
	if not plan.has(k):
		return false
	var end: Vector2i = k + STEP[bit - 1]
	if not plan.is_wet(k):
		return plan.has(end) and plan.is_wet(end) and _drowned(plan, end)
	var segs := plan.segments_near(Rect2(k * S, Vector2(S, S)))
	for i in 16:
		for across: int in [0, 2]:
			var c := k * S + (Vector2i(across, i * 4 + 2) if bit == 1 else Vector2i(i * 4 + 2, across))
			if plan.water_at(c.x, c.y, segs) == 2:
				return true
	return _drowned(plan, end) or _drowned(plan, k)


## 모퉁이 a에서 d 쪽으로 가는 변: [구역, 비트]
static func edge(a: Vector2i, d: Vector2i) -> Array:
	if d == Vector2i(0, 1): return [a, 1]
	if d == Vector2i(1, 0): return [a, 2]
	return [a + d, 1 if d.x == 0 else 2]


static func _has(plan: Region, e: Array) -> bool:
	return plan.has(e[0]) and plan.roads_at(e[0]) & int(e[1]) != 0


## 그대로 두는 길: 항구와 공항과 동쪽 다리, 배치가 정해진 곳
static func _kept(plan: Region, k: Vector2i) -> bool:
	return plan.ports.has(k) or plan.crossing.x >= 0 and k.y == plan.crossing.y and k.x > plan.crossing.x - 12 or plan.sites.get(k, "") in ["crossing", "span"]


static func mend(plan: Region) -> void:
	# 물에 닿는 길을 모두 걷어 두고
	var out: Array = []
	for i in Region.SW * Region.SH:
		if plan.roads[i] == 0:
			continue
		var k := Vector2i(i % Region.SW, i / Region.SW)
		for bit: int in [1, 2]:
			if plan.roads[i] & bit != 0 and not _kept(plan, k) and soaked(plan, k, bit):
				out.append([k, bit])
	var lost := {}
	for e: Array in out:
		lost[e] = true
		plan.roads[e[0].y * Region.SW + e[0].x] &= ~int(e[1])
	# 뭍의 모퉁이에서 뭍의 모퉁이까지 곧게 건너는 다리를 찾아요
	var spans: Array = []
	for e: Array in out:
		var a: Vector2i = e[0]
		var d := STEP[int(e[1]) - 1]
		if _drowned(plan, a):
			continue
		var line: Array = []
		var at := a
		while line.size() < SPAN and lost.has(edge(at, d)):
			line.append(edge(at, d))
			at += d
			if not _drowned(plan, at):
				spans.append([line.size(), a, at, line])
				break
	spans.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or p[0] == q[0] and (p[1].y * 1000 + p[1].x) < (q[1].y * 1000 + q[1].x))
	for s: Array in spans:
		# 양 끝이 뭍의 길에 이어지고, 돌아가기에는 먼 데만
		if _ways(plan, s[1]) == 0 or _ways(plan, s[2]) == 0 or _near(plan, s[1], s[2], ROUND if int(s[0]) > 1 else 3):
			continue
		for e: Array in s[3]:
			_add(plan, e)
			lost.erase(e)
	_join(plan, out, lost)
	# 도시 구역의 물가에서는 뭍인 데까지만 길을 깔아요 (sector.gd의 _strip)
	for e: Array in lost:
		var k: Vector2i = e[0]
		var back: Vector2i = k - STEP[2 - int(e[1])]
		if plan.kind_at(k) != Region.WILD or plan.has(back) and plan.kind_at(back) != Region.WILD:
			plan.drowned[k] = int(plan.drowned.get(k, 0)) | int(e[1])


static func _drowned(plan: Region, v: Vector2i) -> bool:
	return _wet(plan, v * S + Vector2i.ONE)


static func _add(plan: Region, e: Array) -> void:
	plan.roads[e[0].y * Region.SW + e[0].x] |= int(e[1])


static func _ways(plan: Region, v: Vector2i) -> int:
	var n := 0
	for d in WAY:
		n += int(_has(plan, edge(v, d)))
	return n


## 지금 있는 길로 many 구역 안에 닿는지
static func _near(plan: Region, a: Vector2i, b: Vector2i, many: int) -> bool:
	var seen := {a: 0}
	var line: Array[Vector2i] = [a]
	var no := 0
	while no < line.size():
		var v := line[no]
		no += 1
		if v == b:
			return true
		if int(seen[v]) + absi(v.x - b.x) + absi(v.y - b.y) > many:
			continue
		for d in WAY:
			if not seen.has(v + d) and _has(plan, edge(v, d)):
				seen[v + d] = int(seen[v]) + 1
				line.append(v + d)
	return false


## 걷어 내느라 끊긴 길을 다시 이어요. 뭍으로 돌아가는 길을 먼저 찾고, 물은 곧게만 건너요
static func _join(plan: Region, out: Array, lost: Dictionary) -> void:
	# 모퉁이마다 어느 덩이에 이어졌는지
	var ends := {}
	for e: Array in out:
		for v: Vector2i in [e[0], e[0] + STEP[int(e[1]) - 1]]:
			if _ways(plan, v) > 0 and not _drowned(plan, v):
				ends[v] = true
	var id := {}
	var size := {}
	for v: Vector2i in ends:
		if id.has(v):
			continue
		var line: Array[Vector2i] = [v]
		id[v] = size.size()
		var no := 0
		while no < line.size():
			for d in WAY:
				var to: Vector2i = line[no] + d
				if not id.has(to) and _has(plan, edge(line[no], d)):
					id[to] = id[v]
					line.append(to)
			no += 1
		size[id[v]] = line.size()
	if size.size() < 2:
		return
	var main: int = size.keys().reduce(func(a: int, b: int) -> int: return a if size[a] >= size[b] else b)
	var done := {main: true}
	for v: Vector2i in ends:
		var mine: int = id[v]
		if done.has(mine):
			continue
		done[mine] = true
		var from: Array[Vector2i] = []
		for one: Vector2i in id:
			if id[one] == mine:
				from.append(one)
		var path := _path(plan, from, id, mine, main)
		for e: Array in path:
			_add(plan, e)
			lost.erase(e)


## from의 어느 모퉁이에서든 main 덩이까지 가장 싼 길. 새 길은 빈 들로만 나고, 물 위에서는 못 꺾어요
static func _path(plan: Region, from: Array[Vector2i], id: Dictionary, mine: int, main: int) -> Array:
	var cost := {}
	var came := {}
	var clear := {}                        # 구역 → 새 길을 내도 되는지 (한 번만 따져요)
	var fees := {}                         # 변 → 물을 건너는지
	var built := {}
	for g: Dictionary in plan.grands:
		for y in int(g["size"].y):
			for x in int(g["size"].x):
				built[g["at"] + Vector2i(x, y)] = true
	# 다른 덩이까지 적어도 몇 구역인지. 가까운 쪽부터 찾으면 온 땅을 뒤지지 않아도 돼요
	var far := PackedInt32Array()
	far.resize(Region.SW * Region.SH)
	far.fill(9999)
	for v: Vector2i in id:
		if id[v] != mine and plan.has(v):
			far[v.y * Region.SW + v.x] = 0
	for no in far.size():
		if no % Region.SW > 0: far[no] = mini(far[no], far[no - 1] + 1)
		if no >= Region.SW: far[no] = mini(far[no], far[no - Region.SW] + 1)
	for no in range(far.size() - 1, -1, -1):
		if no % Region.SW < Region.SW - 1: far[no] = mini(far[no], far[no + 1] + 1)
		if no < far.size() - Region.SW: far[no] = mini(far[no], far[no + Region.SW] + 1)
	var buckets := {}                      # 값 더하기 남은 거리 → 아직 안 본 [모퉁이, 오던 쪽, 값]
	for v in from:
		if plan.has(v):
			cost[[v, -1]] = 0
			buckets.get_or_add(2 * far[v.y * Region.SW + v.x], []).append([v, -1, 0])
	var sum := 0
	while sum < 260:
		if not buckets.has(sum):
			sum += 1
			continue
		var s: Array = buckets[sum].pop_back()
		if buckets[sum].is_empty():
			buckets.erase(sum)
		var now: int = s.pop_back()
		if cost[s] < now:
			continue
		var v: Vector2i = s[0]
		if id.get(v, -1) == main:
			var path: Array = []
			while came.has(s):
				path.append(came[s][1])
				s = came[s][0]
			return path
		var deep := plan.has(v) and plan.is_wet(v) and _drowned(plan, v)
		for i in 4:
			if deep and int(s[1]) >= 0 and i != int(s[1]):
				continue
			if id.get(v + WAY[i], -1) == mine:
				continue                       # 제 덩이 안은 걸을 까닭이 없어요
			var e := edge(v, WAY[i])
			if not plan.has(e[0]) or not plan.has(v + WAY[i]):
				continue
			var fee := 0
			if not _has(plan, e):
				if not clear.has(e[0]):
					clear[e[0]] = not built.has(e[0]) and _open(plan, e[0])
				if not clear[e[0]]:
					continue
				if not fees.has(e):
					fees[e] = 9 if soaked(plan, e[0], e[1]) else 2
				fee = int(fees[e]) + (1 if int(s[1]) >= 0 and i != int(s[1]) else 0)
			var to := [v + WAY[i], i]
			if cost.get(to, 9999) > now + fee:
				cost[to] = now + fee
				came[to] = [s, e]
				var left := now + fee + 2 * far[to[0].y * Region.SW + to[0].x]
				buckets.get_or_add(maxi(left, sum), []).append([to[0], i, now + fee])
	return []


## 새 길을 내도 되는 변인지. 길은 이 구역의 변에 붙어 나고, 도시 구역끼리의 변은 원래 길이에요
static func _open(plan: Region, k: Vector2i) -> bool:
	if k.x < 4 or k.y < 4 or k.x > Region.SW - 6 or k.y > Region.SH - 3:
		return false
	for d: Dictionary in [plan.places, plan.sites, plan.ports, plan.venues, plan.lines, plan.ways, plan.canals, plan.shafts, plan.stops, plan.burrows]:
		if d.has(k):
			return false
	return plan.kind_at(k) == Region.WILD and (plan.relief == null or not plan.relief.rect.intersects(Rect2i(k * S, Vector2i(S, S))))


## 길이 왼쪽에서 와서 위로 꺾이는 모퉁이인지. 그 모퉁이 칸은 이 구역에 있는데 이 구역에는 길이 없어서 비어 버려요
static func corner(plan: Region, k: Vector2i) -> bool:
	return plan.roads_at(k) & 3 == 0 and plan.roads_at(k + Vector2i.LEFT) & 2 != 0 and plan.roads_at(k + Vector2i.UP) & 1 != 0
