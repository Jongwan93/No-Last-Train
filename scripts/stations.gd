class_name Stations
extends RefCounted
## 큰 도시 열 곳의 중앙역과 작은 마을 열 곳의 역. 철길은 railway.gd, 큰 건물을 짓고 그리는 틀은 grand.gd예요.
## 중앙역은 도시 바깥에 있고 두 갈래예요:
##   지나가는 역(through) = 6×3 구역. 선로가 도시와 나란히(u) 지나고, 앞채를 지나면 곧 승강장이에요.
##   끝나는 역(end) = 3~5×7 구역. 선로가 도시 쪽으로(v) 들어와 완충기 앞에서 끝나고, 그 앞을 가로지르는 넓은 홀이 있어요.
## 열차 집의 지붕과 앞채는 도시마다 달라요. 실제 큰 역들처럼 열차 집은 길이가 200칸쯤이에요.
## 앞마당(fore) → 앞채(hall) → 승강장(shed) → 선로가 두 줄로 모이는 목(yard)

const BALLAST := 12                    # 땅의 갈래 (0 ~ 11은 airport.gd)
const PLATFORM := 13
const MARBLE := 14
const PLAZA := 15

const FORM := {
	"그레이하버": ["end", 5], "애쉬포드": ["end", 2], "밀브룩": ["through", 2], "아이언턴": ["through", 2], "파인릿지": ["through", 2],
	"레드필드": ["end", 3], "노스게이트": ["through", 2], "스톤크릭": ["end", 3], "메이플턴": ["end", 2], "포그헤이븐": ["through", 2],
}
const HEAD := 70                       # 앞채가 시작하는 v
const TAIL := 114                      # 앞채가 끝나고 열차 집이 시작하는 v
const BUFFER := 136                    # 끝나는 역에서 선로가 끝나는 v


# ---------------------------------------------------------------- 자리 고르기

## 역들을 앉히고, 철길로 이을 점들을 돌려줘요: {"mid" (구역), "exits": [{"key" (역 바로 바깥 구역), "way" (거기서 역 쪽)}]}
static func claim(plan: Region) -> Array:
	var nodes: Array = []
	for i in plan.towns.size():
		var name: String = plan.towns[i]["name"]
		if int(plan.towns[i]["rank"]) < 2 or not FORM.has(name):
			continue
		var end: bool = FORM[name][0] == "end"
		var long := (5 if int(FORM[name][1]) > 3 else 3) if end else 6
		var rows: Array = ["fore", "hall", "shed", "shed", "shed", "yard", "yard"] if end else ["fore", "hall", "shed"]
		var out: Array = [Vector2i(long / 2, rows.size())] if end else [Vector2i(-1, 2), Vector2i(long, 2)]
		var one := {}
		for hide: float in [7.0, 3.0]:
			one = Grand.seat(plan, i, "rail", long, rows.size(), rows, {"gap": [0, 18 if hide > 5.0 else 34], "hide": hide, "exits": out})
			if not one.is_empty():
				break
		if one.is_empty():
			push_warning("중앙역 자리가 없어요: %s" % name)
			continue
		Grand.settle(plan, one, "rs_")
		nodes.append(_node(one, out))
	var halts: Array = []
	for i: int in _pick(plan, nodes):
		var one := _halt(plan, i)
		if not one.is_empty():
			halts.append(one)
			nodes.append(_node(one, [Vector2i(-1, 0), Vector2i(1, 0)]))
	Clocks.share(halts)
	return nodes


static func _node(one: Dictionary, out: Array) -> Dictionary:
	var exits: Array = []
	for p: Vector2i in out:
		var k := Grand.beyond(one, p)
		var way := 0
		for d: int in Subway.STEP:
			if Rect2i(one["at"], one["size"]).has_point(k + Subway.STEP[d]):
				way = d
		exits.append({"key": k, "way": way})
	return {"mid": Vector2i(one["at"]) + Vector2i(one["size"]) / 2, "exits": exits}


## 역이 생길 작은 마을 열 곳: 도시와 도시를 잇는 선에서 가깝고 서로 떨어진 곳
static func _pick(plan: Region, nodes: Array) -> Array:
	var mids: Array = nodes.map(func(n: Dictionary) -> Vector2: return Vector2(n["mid"]))
	var ties: Array = []
	var linked: Array = [0]
	while linked.size() < mids.size():
		var best := INF
		var pick := [0, 0]
		for a: int in linked:
			for b in mids.size():
				if not b in linked and mids[a].distance_to(mids[b]) < best:
					best = mids[a].distance_to(mids[b])
					pick = [a, b]
		linked.append(pick[1])
		ties.append(pick)
	var list: Array = []
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var c := Vector2(t["x"], t["y"])
		if int(t["rank"]) != 0 or plan.ash_at(Vector2i(c)) > 0 or t["name"] == "윌로우크릭":      # 거기에는 벌써 증기 기차역이 있어요
			continue
		var d := INF
		for e: Array in ties:
			d = minf(d, c.distance_to(Geometry2D.get_closest_point_to_segment(c, mids[e[0]], mids[e[1]])))
		list.append([d, i, c])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	for least: float in [26.0, 14.0, 0.0]:
		for e: Array in list:
			if out.size() < Railway.HALTS and not e[1] in out and out.all(func(o: int) -> bool: return Vector2(plan.towns[o]["x"], plan.towns[o]["y"]).distance_to(e[2]) >= least):
				out.append(e[1])
	return out


## 작은 마을을 한 둘레 키우고, 그 바깥에 역을 앉혀요
static func _halt(plan: Region, town: int) -> Dictionary:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r := int(t["r"]) + 1
	var ring: Array[Vector2i] = []
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var k := Vector2i(x, y)
			var d := Vector2(k - c).length() + (float(Region._hash(x, y) & 255) / 255.0 - 0.5) * 0.9
			if d < r + 0.2 and k.x > 3 and k.y > 3 and k.x < Region.SW - 4 and k.y < Region.SH - 4 and Airport._free(plan, k) and not plan.ports.has(k) and not plan.canals.has(k):
				ring.append(k)
	t["r"] = r
	for k in ring:
		var i := k.y * Region.SW + k.x
		plan.kind[i] = Region.RES
		plan.rank[i] = 1
		plan.roads[i] |= 3
		plan.roads[i + 1] |= 1
		plan.roads[i + Region.SW] |= 2
	# 역의 자리: 마을과 맞닿고, 선로가 나갈 양쪽이 들판인 곳. 정면이 보이는 쪽을 먼저
	var best := INF
	var pick := {}
	for y in range(c.y - r - 2, c.y + r + 3):
		for x in range(c.x - r - 2, c.x + r + 3):
			var k := Vector2i(x, y)
			if not Airport._free(plan, k) or plan.ports.has(k) or plan.canals.has(k):
				continue
			for face in 4:
				var to: Vector2i = k + [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT][face]
				if plan.kind_at(to) == Region.WILD or plan.places.has(to):
					continue
				var one := {"kind": "rail", "small": true, "at": k, "size": Vector2i.ONE, "long": 1, "deep": 1, "face": face, "town": town, "name": t["name"], "rows": ["halt"], "t0": 0, "t1": 0, "mid": 0, "look": posmod(hash([plan.seed, t["name"], "halt"]), 4), "way": []}
				var fits := true
				for p: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0)]:
					var out := Grand.beyond(one, p)
					fits = fits and Airport._free(plan, out) and not plan.ports.has(out) and not plan.canals.has(out)
				var score := Vector2(k - c).length() + (1.6 if face < 2 else 0.0)
				if fits and score < best:
					best = score
					# 마을 쪽 변의 길
					if face == 0:
						one["way"] = [[k, 2]]
					elif face == 1:
						one["way"] = [[k, 1]]
					pick = one
	if pick.is_empty():
		push_warning("작은 역 자리가 없어요: %s" % t["name"])
		return pick
	Grand.settle(plan, pick, "rs_")
	plan.lines[pick["at"]] = Subway.E | Subway.W if int(pick["face"]) % 2 == 0 else Subway.N | Subway.SO
	return pick


static func title(one: Dictionary) -> String:
	return "%s역" % one["name"] if one.has("small") else "%s 중앙역" % one["name"]


# ---------------------------------------------------------------- 선로

## 끝나는 역의 가운데 u, 지나가는 역의 가운데 v
static func core(one: Dictionary) -> float:
	return int(one["mid"]) * 64 + 32.0 if is_end(one) else 160.0


static func is_end(one: Dictionary) -> bool:
	return FORM[one["name"]][0] == "end"


## 승강장 선로의 가운데 자리들 (선로를 가로질러 잰 값)
static func rows(one: Dictionary) -> Array[float]:
	var out: Array[float] = []
	var many: int = FORM[one["name"]][1]
	for k in range(-many, (many if is_end(one) else 1) + 1):
		out.append(core(one) + k * 16.0 - 2.0)
		out.append(core(one) + k * 16.0 + 2.0)
	return out


## 지붕 밖의 대피선들: 멀리서도 보이는 그 도시의 열차가 서 있어요 (_parade). at = 선로의 자리, a ~ b = 곧은 토막
static func sidings(one: Dictionary) -> Array:
	if one.has("small"):
		return [{"at": 42.0, "a": 1.0, "b": 43.0}]
	if is_end(one):
		return [{"at": core(one) + int(FORM[one["name"]][1]) * 16 + 19.0, "a": 122.0, "b": 302.0}]
	var wide := int(one["long"]) * 64.0
	var at := 111.0 if one["name"] == "포그헤이븐" else 114.0      # 유리 대롱이 옆까지 길어요
	return [{"at": at, "a": 42.0, "b": 88.0}, {"at": at, "a": wide - 88.0, "b": wide - 42.0}]


## 작은 역의 승강장 뒤로 갈라지는 대피선 (구역 안의 칸)
static func siding(one: Dictionary) -> PackedVector2Array:
	var t: Dictionary = sidings(one)[0]
	var out := PackedVector2Array()
	for p in _curve(Vector2(t["a"], t["at"]), Vector2(t["b"], t["at"]), Vector2(64.0, 34.0), Vector2(64.0, 34.0), true):
		out.append(Airport.spot(one, p.x, p.y) - Vector2(one["at"]) * 64.0)
	return out


## 선로마다 [온 길, 저만의 길이 시작하는 자리부터의 길들] (도면의 점들)
static func _runs(one: Dictionary) -> Array:
	var out: Array = []
	var mid := core(one)
	for at in rows(one):
		var main := mid - 2.0 if at < mid else mid + 2.0
		var off := at - main
		var own: Array = []
		var whole := PackedVector2Array()
		if is_end(one):
			var v0 := 322.0
			var long := 0.0 if off == 0.0 else 20.0 + absf(off) * 1.3
			whole = _curve(Vector2(at, BUFFER), Vector2(at, v0), Vector2(main, v0 + long), Vector2(main, int(one["deep"]) * 64.0), false)
			own.append(whole if off == 0.0 else _curve(Vector2(at, BUFFER), Vector2(at, v0), Vector2(main, v0 + long), Vector2(main, v0 + long), false))
		else:
			var u0 := 86.0
			var u1 := int(one["long"]) * 64.0 - u0
			var long := 0.0 if off == 0.0 else 22.0 + absf(off) * 1.3
			var left := _curve(Vector2(u0 + 20.0, at), Vector2(u0, at), Vector2(u0 - long, main), Vector2(0, main), true)
			var right := _curve(Vector2(u1 - 20.0, at), Vector2(u1, at), Vector2(u1 + long, main), Vector2(int(one["long"]) * 64.0, main), true)
			left.reverse()
			whole = left
			whole.append_array(right)
			if off == 0.0:
				own.append(whole)
			else:
				var l := _curve(Vector2(u0 + 20.0, at), Vector2(u0, at), Vector2(u0 - long, main), Vector2(u0 - long, main), true)
				l.reverse()
				l.append_array(_curve(Vector2(u1 - 20.0, at), Vector2(u1, at), Vector2(u1 + long, main), Vector2(u1 + long, main), true))
				own.append(l)
		out.append([whole, own])
	for t: Dictionary in sidings(one):
		var line: PackedVector2Array
		if is_end(one):
			var long: float = 20.0 + (float(t["at"]) - mid - 2.0) * 1.3
			line = _curve(Vector2(t["at"], t["a"]), Vector2(t["at"], t["b"]), Vector2(mid + 2.0, t["b"] + long), Vector2(mid + 2.0, int(one["deep"]) * 64.0), false)
			var own := _curve(Vector2(t["at"], t["a"]), Vector2(t["at"], t["b"]), Vector2(mid + 2.0, t["b"] + long), Vector2(mid + 2.0, t["b"] + long), false)
			out.append([line, [own]])
		else:
			var left: bool = t["a"] < 100.0
			var to := Vector2(0.0 if left else int(one["long"]) * 64.0, mid - 2.0)
			line = _curve(Vector2(t["b"] if left else t["a"], t["at"]), Vector2(t["a"] if left else t["b"], t["at"]), to, to, true)
			out.append([line, [line]])
	return out


## 곧게 → 매끄럽게 옆으로 → 곧게
static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, flat_u: bool) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	if b != a:
		out.append(b)
	if c.distance_to(b) > 0.1 and (c.x != b.x if not flat_u else c.y != b.y):
		for i in range(1, 33):
			var t := i / 32.0
			var k := 0.5 - 0.5 * cos(PI * t)
			out.append(Vector2(lerpf(b.x, c.x, k), lerpf(b.y, c.y, t)) if not flat_u else Vector2(lerpf(b.x, c.x, t), lerpf(b.y, c.y, k)))
	if d.distance_to(out[-1]) > 0.1:
		out.append(d)
	return out


static var _cut := {}
static var _lock := Mutex.new()


## 이 구역에 든 선로들 (구역 안의 칸). once = 겹치는 데 없이 한 번씩만 (그릴 때)
static func tracks(one: Dictionary, key: Vector2i, once: bool) -> Array[PackedVector2Array]:
	var name := Airport._name(one)
	_lock.lock()
	if not _cut.has(name):
		if _cut.size() > 40:
			_cut.clear()
		var made := {true: {}, false: {}}
		if not one.has("small"):
			for run: Array in _runs(one):
				_split(one, run[0], made[false])
				for line: PackedVector2Array in run[1]:
					_split(one, line, made[true])
		_cut[name] = made
	var got: Array[PackedVector2Array] = []
	got.assign(_cut[name][once].get(key, []))
	_lock.unlock()
	return got


## 도면의 길을 지도의 구역마다 잘라 담아요
static func _split(one: Dictionary, line: PackedVector2Array, into: Dictionary) -> void:
	var now := PackedVector2Array()
	var where := Vector2i(-1, -1)
	for i in line.size() - 1:
		var a := Airport.spot(one, line[i].x, line[i].y)
		var b := Airport.spot(one, line[i + 1].x, line[i + 1].y)
		var stops: Array[float] = [0.0, 1.0]
		for axis in 2:                       # 구역의 변을 넘는 자리마다
			var lo := minf(a[axis], b[axis])
			var hi := maxf(a[axis], b[axis])
			for n in range(floori(lo / 64.0) + 1, ceili(hi / 64.0)):
				stops.append((n * 64.0 - a[axis]) / (b[axis] - a[axis]))
		var step := 2.0 / maxf(2.0, a.distance_to(b))
		var t := step
		while t < 1.0:                       # 긴 곧은 길도 토막내요 (가까운 자리를 찾기 쉽게)
			stops.append(t)
			t += step * 4.0
		stops.sort()
		for j in stops.size() - 1:
			if stops[j + 1] - stops[j] < 0.00001:
				continue
			var p := a.lerp(b, stops[j])
			var q := a.lerp(b, stops[j + 1])
			var key := Vector2i(((p + q) * 0.5 / 64.0).floor())
			if key != where:
				if now.size() > 1:
					into.get_or_add(where, []).append(now)
				now = PackedVector2Array([p - Vector2(key) * 64.0])
				where = key
			q -= Vector2(key) * 64.0
			if now[-1].distance_to(q) < 0.15:      # 아주 짧은 토막은 방향이 엉뚱해서 합쳐요
				if now.size() > 1:
					now[-1] = q
				continue
			now.append(q)
	if now.size() > 1:
		into.get_or_add(where, []).append(now)


## 지도에 그을 선들 (구역 좌표)
static func sketch(one: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for run: Array in _runs(one):
		for line: PackedVector2Array in run[1]:
			var p := PackedVector2Array()
			for i in line.size():
				if i % 4 == 0 or i == line.size() - 1:
					p.append(Airport.spot(one, line[i].x, line[i].y) / 64.0)
			out.append(p)
	return out


# ---------------------------------------------------------------- 도면

static func book(one: Dictionary) -> Dictionary:
	if one.has("small"):
		return _halt_book(one)
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var end := is_end(one)
	var u0 := 0
	var wide := int(one["long"]) * 64
	var mid := core(one) if end else wide * 0.5
	var f: Array = out["floors"]
	var c := int(mid)
	# 앞마당: 앞길 → 정문까지 트인 광장(clocks.gd)과 그 양옆의 택시 길 → 주차장
	f.append([Rect2i(u0, 0, wide, 4), Airport.ROAD])
	f.append([Rect2i(c - 64, 4, 128, 66), PLAZA])
	for u: int in [c - 62, c + 55]:
		f.append([Rect2i(u, 4, 7, 53), Airport.ROAD])
		for i in 12:
			out["marks"].append([u + 3.4, 6.0 + i * 4.2, 0.2, 2.2, Airport.WHITE])
	if one["name"] == "메이플턴":
		for r: Rect2i in Clocks.GREEN:
			f.append([Rect2i(r.position + Vector2i(c, 0), r.size), Airport.GRASS])
	for r: Rect2i in _lots(one):
		f.append([r, Airport.LOT])
		var rows_n := r.size.y / 13
		for line in rows_n:
			for i in r.size.x / 4 + 1:
				out["marks"].append([r.position.x + i * 4.0, r.position.y + 1.0 + line * 13.0, 0.16, 6.5, Airport.WHITE])
	if end:
		var many: int = FORM[one["name"]][1]
		var half := many * 16 + 10
		f.append([Rect2i(c - half, TAIL, half * 2, BUFFER - TAIL + 186), PLATFORM])
		for k in range(-many, many + 1):
			f.append([Rect2i(c + k * 16 - 4, BUFFER - 1, 8, 200), BALLAST])
			for s: float in [-4.7, 4.4]:
				out["marks"].append([c + k * 16 + s, BUFFER + 1.0, 0.3, 184.0, Airport.AMBER])
	else:
		f.append([Rect2i(60, TAIL + 2, wide - 120, 74), PLATFORM])
		for k in range(-2, 2):
			f.append([Rect2i(60, 160 + k * 16 - 4, wide - 120, 8), BALLAST])
			for s: float in [-4.7, 4.4]:
				out["marks"].append([62.0, 160 + k * 16 + s, wide - 124.0, 0.3, Airport.AMBER])
	match String(one["name"]):
		"그레이하버": _city_grey(one, out, c)
		"애쉬포드": _city_ash(one, out, c)
		"밀브룩": _city_mill(one, out, c)
		"아이언턴": _city_iron(one, out, c)
		"파인릿지": _city_pine(one, out, c)
		"레드필드": _city_red(one, out, c)
		"노스게이트": _city_north(one, out, c)
		"스톤크릭": _city_stone(one, out, c)
		"메이플턴": _city_maple(one, out, c)
		"포그헤이븐": _city_fog(one, out, c)
	for t: Dictionary in sidings(one):     # 대피선 옆의 지붕 없는 승강장
		var a := int(t["a"])
		var long := int(t["b"]) - a
		var at := int(t["at"])
		f.append([Rect2i(at - 8, a, 5, long) if end else Rect2i(a, at - 7, long, 4), PLATFORM])
		out["marks"].append([at - 3.5, a + 1.0, 0.3, long - 2.0, Airport.AMBER] if end else [a + 1.0, at - 3.5, long - 2.0, 0.3, Airport.AMBER])
	var foot := Rect2i(c, HEAD, 1, 1)       # 앞채 둘레의 디딤돌
	for b: Dictionary in out["blocks"]:
		var r: Rect2i = b["r"]
		if r.position.y < TAIL and not b.has("lift"):
			foot = foot.merge(Rect2i(r.position, Vector2i(r.size.x, mini(r.end.y, TAIL) - r.position.y)))
	f.append([Rect2i(foot.position.x - 3, 57, foot.size.x + 6, TAIL + 2 - 57), PLAZA])
	for b: Dictionary in out["blocks"]:
		if not b.has("over") and not b.has("lift") and (b["r"] as Rect2i).position.y < TAIL:
			var r: Rect2i = b["r"]
			f.append([Rect2i(r.position, Vector2i(r.size.x, mini(r.end.y, TAIL) - r.position.y)), MARBLE])
	return out


## 주차장이 되는 네모들
static func _lots(one: Dictionary) -> Array[Rect2i]:
	var wide := int(one["long"]) * 64
	if is_end(one):
		return [Rect2i(6, 8, 52, 52), Rect2i(wide - 58, 8, 52, 52)] if wide > 200 else [] as Array[Rect2i]
	return [Rect2i(70, 8, 52, 52), Rect2i(wide - 122, 8, 52, 52)]


## 앞채의 앞문들과, 앞채에서 승강장으로 트인 자리
static func _gates(out: Dictionary, c: int, front: Array, back: Array, v := HEAD) -> void:
	for d: int in front:
		out["doors"].append(Rect2i(c + d - 2, v, 4, 1))
	for d: Array in back:
		out["doors"].append(Rect2i(c + int(d[0]), TAIL - 1, int(d[1]), 2))


static func _word(one: Dictionary, out: Dictionary, u: float, v: float, z: float, wide: float, at := "n", flat := false, board := "") -> void:
	var e := {"what": "word", "at": Vector2(u, v), "side": at, "z": z, "wide": wide, "art": "rs_%d" % FORM.keys().find(one["name"])}
	if flat or board != "":
		e["flat"] = true
	if board != "":
		e["board"] = board
	out["signs"].append(e)


## 탑 하나: 네모 기둥, 뾰족지붕, 네 면의 시계
static func _tower(out: Dictionary, r: Rect2i, z: float, rise: float, skin: String, tone: Array, top: String, tint: String, clock := 0.0, roof := "spire", time := 0.0) -> void:
	out["blocks"].append({"r": r, "z": z, "roof": roof, "rise": rise, "top": top, "tint": tint, "skin": skin, "tone": tone, "solid": true, "trim": Color(tone[0]).lightened(0.25).to_html(false)})
	var m := Vector2(r.position) + Vector2(r.size) * 0.5
	if clock > 0.0:
		for e: Array in [["n", Vector2(m.x, r.position.y)], ["s", Vector2(m.x, r.end.y)], ["e", Vector2(r.end.x, m.y)]]:
			out["signs"].append({"what": "clock", "at": e[1], "side": e[0], "z": z - 60.0, "r": clock, "time": time})
	if roof == "spire":
		out["signs"].append({"what": "mast", "at": m, "z": z + rise - 6.0, "long": 44.0, "late": r.size.x / 2 + r.size.y / 2})


## 그레이하버: 돌로 지은 궁전 같은 앞채에 커다란 둥근 창, 둥근 유리 지붕 셋이 나란한 열차 집
static func _city_grey(one: Dictionary, out: Dictionary, c: int) -> void:
	var stone: Array = ["cfc4aa", "2c3a42"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(c - 90, TAIL, 180, 208), "z": 120.0, "roof": "vault_v", "n": 3, "rise": 330.0, "top": "glass", "tint": "7fa0ac", "skin": "arcade", "tone": stone, "open": "s", "gate": 118.0, "face": {"s": ["fan", ["3d474c", "2f434c"]]}, "inner": "b9ae96"})
	b.append({"r": Rect2i(c - 90, HEAD, 50, 44), "z": 250.0, "roof": "mansard", "rise": 84.0, "top": "slate", "tint": "56626a", "skin": "palace", "tone": stone})
	b.append({"r": Rect2i(c + 40, HEAD, 50, 44), "z": 250.0, "roof": "mansard", "rise": 84.0, "top": "slate", "tint": "56626a", "skin": "palace", "tone": stone})
	b.append({"r": Rect2i(c - 40, HEAD - 4, 80, 48), "z": 250.0, "roof": "arch_v", "rise": 290.0, "top": "copper", "tint": "6f9a86", "skin": "palace", "tone": stone, "face": {"n": ["great", stone]}})
	_gates(out, c, [-24, -12, 0, 12, 24], [[-34, 14], [-7, 14], [20, 14]], HEAD - 4)
	out["doors"].append_array([Rect2i(c - 67, HEAD, 4, 1), Rect2i(c + 63, HEAD, 4, 1), Rect2i(c - 42, 86, 4, 12), Rect2i(c + 38, 86, 4, 12), Rect2i(c - 72, TAIL - 1, 14, 2), Rect2i(c + 58, TAIL - 1, 14, 2)])
	for i in 7:
		for d: int in [-24, 24]:
			out["posts"].append(Rect2i(c + d, 142 + i * 28, 1, 1))
	_word(one, out, c, HEAD - 4, 150.0, 26.0, "n", true, "2c3a42")


## 애쉬포드: 붉은 벽돌의 뾰족한 성 같은 앞채와, 한 번에 덮은 커다란 유리 아치 하나
static func _city_ash(one: Dictionary, out: Dictionary, c: int) -> void:
	var brick: Array = ["9a4434", "2b3338"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(c - 42, TAIL, 84, 208), "z": 70.0, "roof": "ogee_v", "rise": 500.0, "top": "glass", "tint": "86a7b4", "bone": "6f9fc0", "skin": "arcade", "tone": brick, "open": "s", "gate": 116.0, "face": {"s": ["fan", ["5f8fb4", "33464f"]]}, "inner": "b06a56"})
	b.append({"r": Rect2i(c - 78, HEAD + 4, 156, 40), "z": 360.0, "roof": "gable_u", "rise": 170.0, "top": "slate", "tint": "4a525c", "skin": "gothic", "tone": brick, "inner": "cbb79a"})
	for d: int in [-50, -18, 14, 46]:     # 앞으로 튀어나온 박공들
		b.append({"r": Rect2i(c + d, HEAD, 10, 14), "z": 400.0, "roof": "gable_v", "rise": 110.0, "top": "slate", "tint": "4a525c", "skin": "gothic", "tone": brick, "over": true})
	_tower(out, Rect2i(c - 81, HEAD, 13, 13), 500.0, 230.0, "tower", brick, "slate", "4a525c", 0.0)
	_gates(out, c, [-26, -4, 4, 26], [[-34, 18], [-9, 18], [16, 18]], HEAD + 4)
	out["doors"].append_array([Rect2i(c - 62, HEAD + 4, 4, 1), Rect2i(c + 52, HEAD + 4, 4, 1)])
	_word(one, out, c + 3, HEAD + 4, 300.0, 18.0, "n", true, "3a1a16")


## 밀브룩: 물가의 붉은 벽돌 궁전. 둥근 유리 지붕 둘
static func _city_mill(one: Dictionary, out: Dictionary, c: int) -> void:
	var brick: Array = ["a4513c", "2f3a40"]
	var b: Array = out["blocks"]
	for i in 2:
		b.append({"r": Rect2i(92, TAIL + i * 38, 200, 38), "z": 110.0, "roof": "arch_u", "rise": 250.0, "top": "glass", "tint": "88a6ac", "bone": "dfe4e0", "skin": "arcade", "tone": brick, "open": "we" + ("s" if i == 0 else "n"), "gate": 112.0, "face": {"w": ["fan", ["d9dcd4", "33474f"]], "e": ["fan", ["d9dcd4", "33474f"]]}, "inner": "b9765f"})
	b.append({"r": Rect2i(c - 100, HEAD + 6, 200, 38), "z": 230.0, "roof": "mansard", "rise": 90.0, "top": "slate", "tint": "5a6066", "skin": "gothic", "tone": brick})
	b.append({"r": Rect2i(c - 26, HEAD, 52, 44), "z": 330.0, "roof": "gable_v", "rise": 170.0, "top": "slate", "tint": "5a6066", "skin": "gothic", "tone": brick, "face": {"n": ["great", brick]}})
	for d: int in [-100, 82]:
		b.append({"r": Rect2i(c + d, HEAD + 2, 18, 42), "z": 280.0, "roof": "hip", "rise": 170.0, "top": "slate", "tint": "5a6066", "skin": "gothic", "tone": brick, "over": true})
	_gates(out, c, [-16, 0, 16], [[-20, 14], [6, 14], [-70, 12], [58, 12]])
	out["doors"].append_array([Rect2i(c - 27, 86, 2, 12), Rect2i(c + 25, 86, 2, 12), Rect2i(c - 62, HEAD + 6, 4, 1), Rect2i(c + 58, HEAD + 6, 4, 1)])
	for i in 7:
		out["posts"].append(Rect2i(104 + i * 29, 152, 1, 1))
	_word(one, out, c, HEAD, 150.0, 24.0, "n", true)


## 아이언턴: 쇠와 유리로 된 하나의 거대한 둥근 지붕. 앞채는 갈색 벽돌과 돌
static func _city_iron(one: Dictionary, out: Dictionary, c: int) -> void:
	var brick: Array = ["8a6a50", "2a3236"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(92, TAIL, 200, 76), "z": 120.0, "roof": "arch_u", "rise": 430.0, "top": "glass", "tint": "7d959c", "bone": "4d3a30", "skin": "arcade", "tone": brick, "open": "we", "gate": 120.0, "face": {"w": ["fan", ["4a3a32", "33434a"]], "e": ["fan", ["4a3a32", "33434a"]]}, "inner": "9c7d64"})
	b.append({"r": Rect2i(c - 74, HEAD + 4, 148, 40), "z": 240.0, "roof": "gable_u", "rise": 110.0, "top": "tin", "tint": "6f7274", "skin": "arcade", "tone": brick})
	b.append({"r": Rect2i(c - 30, HEAD, 60, 44), "z": 260.0, "roof": "arch_v", "rise": 210.0, "top": "tin", "tint": "7a7d7e", "skin": "palace", "tone": ["a8977c", "2a3236"], "face": {"n": ["great", ["a8977c", "2a3236"]]}})
	_gates(out, c, [-18, -6, 6, 18], [[-24, 16], [8, 16], [-62, 12], [50, 12]])
	out["doors"].append_array([Rect2i(c - 31, 86, 2, 12), Rect2i(c + 29, 86, 2, 12), Rect2i(c - 58, HEAD + 4, 4, 1), Rect2i(c + 54, HEAD + 4, 4, 1)])
	_word(one, out, c, HEAD, 150.0, 26.0, "n", true)


## 파인릿지: 풀이 자라는 물결 지붕을 굵은 나무가 받치는 역
static func _city_pine(one: Dictionary, out: Dictionary, c: int) -> void:
	var wood: Array = ["8a6038", "2f4038"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(92, TAIL, 200, 76), "z": 170.0, "roof": "sweep_u", "rise": 190.0, "top": "green", "tint": "6f9048", "trim": "b98a58", "skin": "timber", "tone": wood, "open": "we", "gate": 150.0, "face": {"w": ["grid", wood], "e": ["grid", wood]}, "inner": "a98256"})
	for i in 3:                           # 풀 지붕에 뚫린 유리 등
		b.append({"r": Rect2i(116 + i * 56, TAIL + 18, 40, 40), "z": 330.0, "roof": "dome", "rise": 60.0, "top": "glass", "tint": "8fb0b4", "skin": "grid", "tone": ["b98a58", "33505a"], "over": true})
	b.append({"r": Rect2i(c - 64, HEAD, 128, 44), "z": 210.0, "roof": "wave_u", "n": 64, "rise": 80.0, "top": "green", "tint": "7d9c50", "trim": "b98a58", "skin": "grid", "tone": ["b98a58", "35525a"], "inner": "c49a6c"})
	b.append({"r": Rect2i(c - 72, HEAD - 8, 144, 12), "z": 176.0, "roof": "flat", "lift": 18.0, "step": Vector2i(12, 3), "post": "8a6038", "top": "green", "tint": "88a55c", "skin": "edge", "tone": ["b98a58", "8a6038"], "trim": "c9a070"})
	_gates(out, c, [-44, -20, 0, 20, 44], [[-54, 14], [-24, 14], [10, 14], [40, 14]])
	_word(one, out, c, HEAD - 8, 196.0, 26.0, "n", true, "4a3420")


## 레드필드: 금빛 톱니 지붕과 검은 유리, 층층이 좁아지는 네온 탑
static func _city_red(one: Dictionary, out: Dictionary, c: int) -> void:
	var black: Array = ["1d1c22", "d8a840"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(c - 58, TAIL, 116, 208), "z": 170.0, "roof": "saw_v", "n": 7, "rise": 90.0, "top": "gold", "tint": "c39a4c", "trim": "e8c46a", "skin": "black", "tone": black, "open": "s", "gate": 150.0, "face": {"s": ["fan", ["c39a4c", "2a2830"]]}, "inner": "4a4450"})
	b.append({"r": Rect2i(c - 86, HEAD, 172, 44), "z": 270.0, "roof": "flat", "top": "flat", "tint": "4b4950", "trim": "e8c46a", "skin": "black", "tone": black, "inner": "6a5a66"})
	b.append({"r": Rect2i(c - 30, HEAD - 2, 60, 46), "z": 330.0, "roof": "flat", "top": "flat", "tint": "4b4950", "trim": "e8c46a", "skin": "deco", "tone": ["b88a3c", "1a1820"], "glow": "ffcf6a", "over": true})
	for e: Array in [[20, 470.0], [14, 640.0], [8, 800.0]]:
		b.append({"r": Rect2i(c - e[0], HEAD + 22 - int(e[0]) / 2 - 6, int(e[0]) * 2, int(e[0]) + 12), "z": e[1], "roof": "flat", "top": "flat", "tint": "4b4950", "trim": "e8c46a", "skin": "deco", "tone": ["8f2c3a" if e[0] == 14 else "b88a3c", "1a1820"], "glow": "ff9a5a", "over": true})
	out["signs"].append({"what": "mast", "at": Vector2(c, HEAD + 22), "z": 796.0, "long": 130.0, "late": 12, "flag": "c8242c"})
	_gates(out, c, [-22, -8, 8, 22, -60, 60], [[-46, 16], [-22, 14], [8, 14], [30, 16]])
	_word(one, out, c, HEAD - 2, 356.0, 32.0, "n", true, "16141a")


## 노스게이트: 기와지붕을 겹겹이 얹은 앞채와, 그 뒤로 낮게 휘어진 쇠 지붕
static func _city_north(one: Dictionary, out: Dictionary, c: int) -> void:
	var wood: Array = ["efe8d8", "8e3a2a"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(92, TAIL, 200, 76), "z": 150.0, "roof": "sweep_u", "rise": 200.0, "top": "tin", "tint": "8f989c", "skin": "grid", "tone": ["d9dcda", "3a5560"], "open": "we", "gate": 140.0, "face": {"w": ["fan", ["d9dcda", "35505c"]], "e": ["fan", ["d9dcda", "35505c"]]}, "inner": "d9d0bc"})
	b.append({"r": Rect2i(104, TAIL + 24, 176, 28), "z": 330.0, "roof": "gable_u", "rise": 56.0, "top": "glass", "tint": "8fb0b4", "trim": "8e3a2a", "skin": "grid", "tone": ["8e3a2a", "33505a"], "over": true})
	for d: int in [-96, 44]:
		b.append({"r": Rect2i(c + d, HEAD + 6, 52, 38), "z": 190.0, "roof": "giwa", "rise": 130.0, "top": "giwa", "tint": "454b52", "trim": "8e3a2a", "skin": "plaster", "tone": wood, "inner": "e4d8bc"})
	b.append({"r": Rect2i(c - 46, HEAD, 92, 44), "z": 250.0, "roof": "giwa", "rise": 60.0, "top": "giwa", "tint": "454b52", "trim": "8e3a2a", "skin": "plaster", "tone": wood, "inner": "e4d8bc"})
	b.append({"r": Rect2i(c - 34, HEAD + 6, 68, 32), "z": 360.0, "roof": "giwa", "rise": 150.0, "top": "giwa", "tint": "454b52", "trim": "8e3a2a", "skin": "plaster", "tone": wood, "over": true})
	_gates(out, c, [-30, -10, 10, 30], [[-36, 14], [-7, 14], [22, 14]])
	out["doors"].append_array([Rect2i(c - 47, 86, 4, 12), Rect2i(c + 43, 86, 4, 12), Rect2i(c - 72, HEAD + 6, 4, 1), Rect2i(c + 68, HEAD + 6, 4, 1), Rect2i(c - 78, TAIL - 1, 14, 2), Rect2i(c + 64, TAIL - 1, 14, 2)])
	_word(one, out, c, HEAD + 6, 296.0, 16.0, "n", true, "2c1c16")


## 스톤크릭: 반원 층계처럼 물러나는 돌 앞채. 열차 집 대신 승강장마다 나비 지붕
static func _city_stone(one: Dictionary, out: Dictionary, c: int) -> void:
	var stone: Array = ["d2bf98", "3a3f46"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(c - 58, TAIL, 116, 20), "z": 180.0, "roof": "flat", "top": "flat", "tint": "9a968a", "skin": "deco", "tone": stone, "open": "s", "gate": 130.0, "face": {"s": ["edge", stone]}, "inner": "d8c8a4"})
	b.append({"r": Rect2i(c - 88, HEAD + 8, 176, 36), "z": 200.0, "roof": "flat", "top": "flat", "tint": "9a968a", "skin": "deco", "tone": stone, "inner": "d8c8a4"})
	for e: Array in [[56, 8, 210.0, 90.0], [48, 5, 230.0, 160.0], [40, 2, 250.0, 230.0]]:
		b.append({"r": Rect2i(c - e[0], HEAD + e[1], int(e[0]) * 2, 44 - int(e[1])), "z": e[2], "roof": "arch_v", "rise": e[3], "top": "lead", "tint": "b8ac90", "skin": "deco", "tone": stone, "glow": "f0c060"}.merged({"over": true} if e[0] != 56 else {}))
	b[-1]["face"] = {"n": ["great", stone]}
	for k in range(-3, 4):                # 승강장의 나비 지붕
		if k < 3:
			b.append({"r": Rect2i(c + k * 16 + 5, 138, 6, 170), "z": 118.0, "rise": 26.0, "roof": "fly_v", "lift": 12.0, "step": Vector2i(14, 0), "post": "4a5a58", "top": "tin", "tint": "c4b898", "skin": "edge", "tone": ["e4d6b4", "7a6a4a"], "trim": "f0e4c4"})
	out["signs"].append({"what": "clock", "at": Vector2(c, HEAD + 2), "side": "n", "z": 420.0, "r": 46.0, "time": 2.6})
	_gates(out, c, [-24, -8, 8, 24], [[-44, 18], [-9, 18], [26, 18]], HEAD + 8)
	out["doors"].append(Rect2i(c - 72, HEAD + 8, 4, 1))
	_word(one, out, c, HEAD + 2, 150.0, 28.0, "n", true, "3a3026")


## 메이플턴: 노란 벽돌 담에 아치 둘. 그대로 뒤의 유리 지붕 둘로 이어져요
static func _city_maple(one: Dictionary, out: Dictionary, c: int) -> void:
	var brick: Array = ["c4a05e", "2c3840"]
	var b: Array = out["blocks"]
	for i in 2:
		b.append({"r": Rect2i(c - 42 + i * 42, TAIL, 42, 208), "z": 120.0, "roof": "arch_v", "rise": 250.0, "top": "glass", "tint": "8aa8ae", "bone": "4a5a50", "skin": "arcade", "tone": brick, "open": "s" + ("e" if i == 0 else "w"), "gate": 116.0, "face": {"s": ["fan", ["4a5a50", "33474f"]]}, "inner": "c9ac72"})
	for i in 2:
		b.append({"r": Rect2i(c - 46 + i * 46, HEAD + 6, 46, 38), "z": 150.0, "roof": "arch_v", "rise": 290.0, "top": "slate", "tint": "68707a", "skin": "arcade", "tone": brick, "open": "e" if i == 0 else "w", "gate": 0.0, "face": {"n": ["great", brick]}})
	b.append({"r": Rect2i(c - 86, HEAD + 14, 40, 30), "z": 190.0, "roof": "hip", "rise": 90.0, "top": "slate", "tint": "68707a", "skin": "palace", "tone": brick})
	b.append({"r": Rect2i(c + 46, HEAD + 14, 40, 30), "z": 190.0, "roof": "hip", "rise": 90.0, "top": "slate", "tint": "68707a", "skin": "palace", "tone": brick})
	b.append({"r": Rect2i(c - 60, HEAD - 6, 120, 9), "z": 128.0, "roof": "flat", "lift": 16.0, "step": Vector2i(12, 2), "post": "3a4a42", "top": "glass", "tint": "9ab6ba", "skin": "edge", "tone": ["3a4a42", "2a3430"], "trim": "4a5a50"})
	_gates(out, c, [-32, -18, 18, 32], [[-36, 26], [10, 26]], HEAD + 6)
	out["doors"].append_array([Rect2i(c - 47, 92, 2, 10), Rect2i(c + 45, 92, 2, 10), Rect2i(c - 68, HEAD + 14, 4, 1), Rect2i(c + 64, HEAD + 14, 4, 1)])
	for i in 7:
		out["posts"].append(Rect2i(c + 8, 142 + i * 28, 1, 1))
	_word(one, out, c - 25, HEAD + 6, 150.0, 25.0, "n", true, "2c3a5a")


## 포그헤이븐: 온통 유리로 된 긴 대롱을 유리 홀이 가로지르고, 그 위를 두 채의 긴 건물이 걸터앉은 역
static func _city_fog(one: Dictionary, out: Dictionary, c: int) -> void:
	var glass: Array = ["c9d0d2", "3a5866"]
	var b: Array = out["blocks"]
	b.append({"r": Rect2i(66, TAIL, 252, 76), "z": 60.0, "roof": "arch_u", "rise": 330.0, "top": "glass", "tint": "8fb2be", "skin": "grid", "tone": glass, "open": "we", "gate": 112.0, "face": {"w": ["fan", glass], "e": ["fan", glass]}, "inner": "b4c4c8"})
	b.append({"r": Rect2i(c - 28, HEAD, 56, 44), "z": 120.0, "roof": "arch_v", "rise": 400.0, "top": "glass", "tint": "9abac4", "skin": "grid", "tone": glass, "face": {"n": ["fan", glass]}, "inner": "b4c4c8"})
	b.append({"r": Rect2i(c - 28, TAIL, 56, 76), "z": 120.0, "roof": "arch_v", "rise": 400.0, "top": "glass", "tint": "9abac4", "skin": "grid", "tone": glass, "over": true, "face": {"s": ["fan", glass]}})
	for d: int in [-50, 28]:
		b.append({"r": Rect2i(c + d, HEAD, 22, 44), "z": 600.0, "roof": "flat", "top": "flat", "tint": "a9b0b2", "skin": "grid", "tone": ["dfe3e2", "2f4854"], "trim": "e8ecea", "inner": "c4d0d2"})
		b.append({"r": Rect2i(c + d, TAIL, 22, 76), "z": 600.0, "roof": "flat", "top": "flat", "tint": "a9b0b2", "skin": "grid", "tone": ["dfe3e2", "2f4854"], "trim": "e8ecea", "over": true})
	_gates(out, c, [-18, -6, 6, 18, -39, 39], [[-24, 18], [6, 18], [-46, 14], [32, 14]])
	out["doors"].append_array([Rect2i(c - 29, 86, 2, 14), Rect2i(c + 27, 86, 2, 14)])
	_word(one, out, c, HEAD, 150.0, 26.0, "n", true, "22323a")


static func _halt_book(one: Dictionary) -> Dictionary:
	return {"floors": [[Rect2i(0, 0, 64, 4), Airport.ROAD], [Rect2i(2, 4, 60, 19), PLAZA], [Rect2i(5, 22, 54, 5), PLATFORM], [Rect2i(5, 37, 38, 3), PLATFORM], [Rect2i(4, 26, 2, 12), PLAZA]],
		"blocks": [
			{"r": Rect2i(12, 23, 40, 4), "z": 92.0, "rise": 16.0, "roof": "gable_u", "lift": 10.0, "step": Vector2i(7, 0), "post": "4d5d52", "top": "tin", "tint": "7f8a80", "skin": "edge", "tone": ["d8d0b8", "6a6a5a"]},
			{"r": Rect2i(12, 37, 22, 3), "z": 92.0, "rise": 16.0, "roof": "gable_u", "lift": 10.0, "step": Vector2i(7, 0), "post": "4d5d52", "top": "tin", "tint": "7f8a80", "skin": "edge", "tone": ["d8d0b8", "6a6a5a"]}],
		"marks": [[5.0, 26.6, 54.0, 0.3, Airport.AMBER], [5.0, 37.1, 38.0, 0.3, Airport.AMBER], [5.0, 39.6, 38.0, 0.3, Airport.AMBER]]}


# ---------------------------------------------------------------- 짓기

const NOTES: Array[String] = [
	"역무원의 근무 일지\n\n들어오는 열차는 있는데 나가는 열차가 없다.\n승강장마다 사람이 차오른다.\n방송으로 거짓말을 했다. 곧 출발합니다.",
	"접힌 기차표\n\n편도. 창가 자리.\n뒷면에 연필로 적혀 있다.\n종점까지 가 보고, 괜찮으면 부를게.",
	"안내 창구에 붙은 종이\n\n분실물은 돌려드리지 않습니다.\n찾는 사람도 분실물로 받지 않습니다.\n\n마지막 줄은 누가 지우려다 말았다.",
	"기관사의 수첩\n\n기동차는 기름만 있으면 간다.\n신호가 죽었으니 눈으로 보고 몰 것.\n굽이에서는 늦출 것. 건널목에서는 울리지 말 것. 다 모인다.",
	"보관함 열쇠에 묶인 쪽지\n\n417번.\n네가 이걸 읽으면 나는 못 간 거다.\n아기 신발은 안 신겼어. 아직 크더라.",
	"역 청소부의 메모\n\n시계 셋이 저마다 다른 때에 멈췄다.\n맞는 걸 고르라면 제일 늦은 걸로 하겠다.",
	"확성기 옆의 방송 원고\n\n이번 열차는 이 역에서 모두 내려 주시기 바랍니다.\n\n그 밑에 다른 글씨로. 내리지 마세요.",
]


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary, plan: Region) -> void:
	if one.has("small"):
		_lay_halt(s, rng, one)
		return
	var p := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32))
	var o := Vector2i(p.x >> 6, p.y >> 6) * 64
	var end := is_end(one)
	var wide := int(one["long"]) * 64
	var c := int(core(one)) if end else wide / 2
	var here := Rect2i(o, Vector2i(64, 64))
	_parade(s, one, FORM.keys().find(one["name"]))      # 흩어진 짐보다 먼저
	match String(one["rows"][o.y >> 6]):
		"fore": _fore(s, rng, one, c, wide, o)
		"hall": _hall(s, rng, one, c, o)
	if o.y >= 64:
		_trains(s, rng, one, plan)
	# 완충기
	if end and here.has_point(Vector2i(here.position.x, BUFFER)):
		for at in rows(one):
			Airport._put_as(s, one, "buffer", int(at) - 1, BUFFER - 2, Vector2i(2, 1))
	_platforms(s, rng, one, here)


## 이 도면 자리에 물건 하나. 이 구역에 안 들면 그냥 넘어가요
static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][0], Themes.SIZE[id][1])) if Themes.SIZE.has(id) else Airport._put(s, one, id, u, v)


static func _fore(s: Sector, rng: RandomNumberGenerator, one: Dictionary, c: int, wide: int, o: Vector2i) -> void:
	# 시계탑과 광장, 양옆의 택시와 버스
	Clocks.plaza(s, rng, one, c)
	for e: Array in [[-59, 1], [58, -1]]:
		for i in 5:
			if rng.randf() < 0.75:
				Airport._car(s, rng, one, ["taxi", "taxi", "bus", "car", "van", "ambulance"][rng.randi_range(0, 5)], c + int(e[0]), 9 + i * 10, Vector2(0, e[1]), 0.6)
	for r in _lots(one):
		for line in r.size.y / 13:
			for i in r.size.x / 4:
				if rng.randf() < 0.42:
					Airport._car(s, rng, one, "any", r.position.x + 2 + i * 4, r.position.y + 4 + line * 13, Vector2(0, 1), 0.55)
	# 앞마당 바깥쪽: 우체국과 여관, 나무
	var side: Array = [[Rect2i(12, 14, 40, 26), "hotel", 6], [Rect2i(wide - 54, 14, 40, 26), "office", 4]] if not is_end(one) else []
	for e: Array in side:
		var r: Rect2i = e[0]
		if Rect2i(o, Vector2i(64, 64)).encloses(r):
			Airport._build(s, rng, one, r, e[1], e[2])
	for r: Rect2i in ([Rect2i(4, 44, 54, 18), Rect2i(wide - 58, 44, 54, 18)] if side.size() > 0 else [Rect2i(4, 6, 24, 56), Rect2i(wide - 28, 6, 24, 56)] if wide < 200 else [Rect2i(60, 6, 34, 40), Rect2i(wide - 94, 6, 34, 40)]):
		if Rect2i(o, Vector2i(64, 64)).encloses(r):
			Airport._trees(s, rng, one, r, 0.06)
	for i in 9:
		Airport._drop(s, one, ["luggage", "trash", "blood", "stroller"][rng.randi_range(0, 3)], o.x + rng.randi_range(3, 60), o.y + rng.randi_range(6, 60), {"n": rng.randi_range(0, 3)})
	for i in 9:
		Airport._foe(s, one, o.x + rng.randi_range(3, 60), o.y + rng.randi_range(6, 62), "walker")


## 앞채 안: 매표창구, 커다란 출발 안내판, 가게와 의자, 두고 간 짐
static func _hall(s: Sector, rng: RandomNumberGenerator, one: Dictionary, c: int, o: Vector2i) -> void:
	for d: int in [-24, 12]:
		_set_at(s, one, "bigboard", c + d, 104)
	for d: int in [-23, 15]:
		_set_at(s, one, "ticketwall", c + d, 80)
	var info := c - 3 if c & 63 else c + 1
	_set_at(s, one, "infodesk", info, 90)
	if hash([one["name"], one["at"]]) % 3 == 0:      # 셋에 하나쯤은 안내소 앞에 전국 지도가 한 장 남아 있어요
		for d in 6:
			var spot := Airport.area(one, Rect2i(info + d, 96, 1, 1)).position
			if s.has(spot) and Traces.pile(s, spot, {"nationmap": 1}, false):
				break
	for e: Array in [["railshopa", -48, 82], ["railshopb", 42, 82], ["railshopc", -68, 82], ["railshopa", 60, 82], ["railshopb", -48, 96], ["railshopc", 42, 96]]:
		if _set_at(s, one, e[0], c + int(e[1]), e[2]):
			Airport._pile(s, one, c + int(e[1]) + 2, int(e[2]) + 5, [{"food": 3, "water": 2}, {"soju": 2, "food": 2}, {"candle": 2, "battery": 1}][rng.randi_range(0, 2)], false)
	for d: int in [-20, -12, 6, 14, -60, 54]:
		Airport._put_as(s, one, "gateseat", c + d, 99, Vector2i(6, 2))
	for d: int in [-36, -33, 32, 35]:
		Airport._put_as(s, one, "selfkiosk", c + d, 88, Vector2i(1, 4))
	for i in 7:
		Airport._pile(s, one, o.x + rng.randi_range(4, 60), rng.randi_range(80, 110), Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)])
	for i in 11:
		Airport._drop(s, one, ["luggage", "luggage", "trash", "stroller", "blood"][rng.randi_range(0, 4)], o.x + rng.randi_range(3, 60), rng.randi_range(77, 112), {"n": rng.randi_range(0, 3)})
	for i in 2:
		_note(s, one, o.x + rng.randi_range(6, 58), rng.randi_range(80, 110), i + (o.x >> 6) * 2)
	for i in 14:
		Airport._foe(s, one, o.x + rng.randi_range(3, 60), rng.randi_range(77, 112), "walker~" if rng.randf() < 0.5 else "walker")


static func _note(s: Sector, one: Dictionary, u: int, v: int, salt: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[posmod(hash([Airport.name_of(one), "rail", salt]), NOTES.size())]})


## 승강장마다의 의자와 시계와 번호판, 두고 간 짐
static func _platforms(s: Sector, rng: RandomNumberGenerator, one: Dictionary, here: Rect2i) -> void:
	var end := is_end(one)
	var many: int = FORM[one["name"]][1]
	var from := 138 if end else 96
	var to := 318 if end else int(one["long"]) * 64 - 96
	for k in range(-many - (0 if end else 1), many if end else 2):
		var mid := int(core(one)) + k * 16 + 8        # 승강장의 한가운데
		if not end and k == -many - 1:
			mid += 2
		var a := from
		var i := 0
		while a < to:
			var id: String = ["platbench", "platsign", "platbench", "platclock"][posmod(i + k, 4)]
			var size := Vector2i(Themes.SIZE[id][0], Themes.SIZE[id][1])
			var u := mid - 1 if end else a
			var v := a if end else mid - 1
			if here.has_point(Vector2i(u, v)):
				Airport._put_as(s, one, id, u, v, Vector2i(size.y, size.x) if end else size)
				for n in 2:
					var p := Vector2i(mid + rng.randi_range(-3, 3), a + rng.randi_range(3, 11)) if end else Vector2i(a + rng.randi_range(3, 11), mid + rng.randi_range(-3, 3))
					if here.has_point(p):
						if rng.randf() < 0.55:
							Airport._drop(s, one, ["luggage", "luggage", "trash", "stroller", "blood"][rng.randi_range(0, 4)], p.x, p.y, {"n": rng.randi_range(0, 3)})
						elif rng.randf() < 0.3:
							Airport._pile(s, one, p.x, p.y, Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)])
						else:
							Airport._foe(s, one, p.x, p.y, "walker")
			a += 13
			i += 1


## 이 선로에 선 열차의 종류. 빈 글자면 비어 있어요. 지나가는 역의 두 본선은 늘 비어 있어요
static func rake(one: Dictionary, no: int) -> String:
	var all := rows(one)
	if absf(all[no] - core(one)) < 3.0:
		return ""
	if no == free_track(one):
		return ""
	var h := posmod(hash([one["name"], one["at"], "rake", no]), 100)
	return "" if h < 42 else ["coacha", "coachb", "coachc", "express", "coacha"][h % 5]


## 몰 수 있는 기동차가 선 선로: 본선 바로 옆
static func free_track(one: Dictionary) -> int:
	var all := rows(one)
	var mid := core(one)
	for i in all.size():
		if absf(all[i] - (mid - 14.0)) < 0.5:
			return i
	return 0


static func _trains(s: Sector, rng: RandomNumberGenerator, one: Dictionary, plan: Region) -> void:
	var end := is_end(one)
	var p := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32))
	var o := Vector2i(p.x >> 6, p.y >> 6) * 64
	var all := rows(one)
	var lo := BUFFER + 1 if end else 98
	var hi := 316 if end else int(one["long"]) * 64 - 98
	for no in all.size():
		var at := int(all[no]) - 1
		if at < (o.x if end else o.y) or at >= (o.x if end else o.y) + 64:
			continue
		var kind := rake(one, no)
		if kind == "":
			continue
		var cars := 4 + posmod(hash([one["name"], no]), 6)      # 앞쪽부터 몇 칸이 서 있는지
		var base := o.y if end else o.x
		var n := 0
		for sector in range((lo >> 6), (hi >> 6) + 1):
			for i in 3:                    # 한 구역에 세 칸씩: 구역의 경계에 걸치지 않게
				var a := sector * 64 + 3 + i * 20
				if a < lo or a + 18 > hi:
					continue
				n += 1
				if n > cars or a < base or a >= base + 64:
					continue
				var id := kind
				if kind == "express":
					var far := Airport.turn(one, Vector2(0, 1) if end else Vector2(1, 0))
					var up := far.x + far.y > 0.0      # 뾰족한 머리는 늘 열차의 바깥쪽 끝에
					id = "expresscar" if n > 1 and n < cars else ("expressnose" if (n == cars) == up else "expresstail")
				elif n == 1 and not end or n == cars and end:
					id = "locoa" if kind != "coachb" else "locob"
				var d := Vector2i(Themes.SIZE[id][0], Themes.SIZE[id][1])
				Airport._put_as(s, one, id, at if end else a, a if end else at, Vector2i(d.y, d.x) if end else d)
	# 기름만 있으면 달리는 기동차 한 대
	var free := all[free_track(one)]
	var spot := Vector2(free, 180.0) if end else Vector2(int(one["long"]) * 32.0 + 20.0, free)
	if Rect2(o, Vector2(64, 64)).has_point(spot):
		_railbus(s, rng, one, spot, Vector2(0, 1) if end else Vector2(1, 0), 0.75)
	# 목에 모인 선로 옆의 신호소와 급수탑
	if String(one["rows"][o.y >> 6]) == "yard" or not end and o.y == 128 and (o.x == 0 or o.x == int(one["long"]) * 64 - 64):
		var near := Railway.band(plan, s.key)
		var want: Array = [["signalbox", 8, 44], ["railsignal", 20, 24], ["railsignal", 44, 40], ["railtank", 46, 50], ["freightbox", 6, 8], ["telegraph", 54, 6]]
		for e: Array in want:
			var c := Vector2i(s.ox + int(e[1]), s.oy + int(e[2]))
			var size := Plants.span(e[0], 0)
			var clear := true
			for y in range(-1, size.y + 1):
				for x in range(-1, size.x + 1):
					var q := Vector2i(clampi(int(e[1]) + x, 0, 63), clampi(int(e[2]) + y, 0, 63))
					clear = clear and near[q.y * 64 + q.x] == 0
			if clear:
				Plants.put(s, c, e[0], 0)


## 대피선에 선 그 도시만의 열차 ("cth" 머리와 "ctc" 객차, 모두 20칸). 타지는 못해요.
## 머리는 늘 화면에서 앞모습이 보이는 쪽 끝에. 한 구역에 세 칸씩이라 구역의 경계에 걸치지 않아요
static func _parade(s: Sector, one: Dictionary, no: int) -> void:
	var end := not one.has("small") and is_end(one)
	var far := Airport.turn(one, Vector2(0, 1) if end else Vector2(1, 0))
	var up := far.x + far.y > 0.0
	for t: Dictionary in sidings(one):
		var spots: Array[int] = []
		for n in range(int(t["a"]) / 64, int(t["b"]) / 64 + 1):
			for i in 3:
				var a := n * 64 + 1 + i * 21
				if a >= int(t["a"]) and a + 20 <= int(t["b"]):
					spots.append(a)
		var at := int(t["at"]) - 1
		if end:                            # 막힌 끝의 완충기
			Airport._put_as(s, one, "buffer", at, int(t["a"]), Vector2i(2, 1))
		for i in spots.size():
			var id := "%s%d" % ["cth" if i == (spots.size() - 1 if up else 0) else "ctc", no]
			var p := Vector2i(at, spots[i]) if end else Vector2i(spots[i], at)
			Airport._put_as(s, one, id, p.x, p.y, Vector2i(2, 20) if end else Vector2i(20, 2))
		if end:
			for v in range(int(t["a"]) + 8, int(t["b"]) - 8, 15):
				Airport._put_as(s, one, "platbench", at - 6, v, Vector2i(2, 5))


## 기동차 한 대를 선로에 세워요. fuel = 남은 기름 (0 ~ 1)의 윗값
static func _railbus(s: Sector, rng: RandomNumberGenerator, one: Dictionary, at: Vector2, way: Vector2, hp: float) -> void:
	var c := Airport.spot(one, at.x, at.y)
	if not s.has(Vector2i(c.floor())):
		return
	var st: Dictionary = Vehicle.KINDS["railbus"]
	s.vehicles.append({"id": "%d,%d,%d" % [s.key.x, s.key.y, s.vehicles.size()], "kind": "railbus", "x": c.x * 48.0, "y": c.y * 48.0, "dir": Airport.turn(one, way).angle(),
		"fuel": float(st["tank"]) * rng.randf_range(0.06, 0.3), "hp": float(st["hp"]) * hp, "air": false, "tint": rng.randi_range(0, 11), "shells": 0})


## 작은 마을의 역: 마을과 같은 모양의 역사, 그 옆의 광장과 시계탑, 지붕 있는 승강장 둘, 신호소, 급수탑
static func _lay_halt(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var look: int = one["look"]
	Airport._build(s, rng, one, Rect2i(4, 8, 21, 13), "railhouse", 1 + look % 2)
	_set_at(s, one, "haltsign", 42, 24)
	_set_at(s, one, "railtank" if look != 1 else "signalbox", 8, 48)
	_set_at(s, one, "signalbox" if look != 1 else "railtank", 52, 48)
	for u: int in [16, 30, 44]:
		_set_at(s, one, "platbench", u, 24)
	_set_at(s, one, "platclock", 14, 24)
	_set_at(s, one, "platbench", 24, 38)
	_set_at(s, one, "railsignal", 60, 26)
	_set_at(s, one, "railsignal", 3, 38)
	_parade(s, one, (int(one.get("tower", 0)) * 3 + 1) % 10)
	for i in 3:
		if rng.randf() < 0.6:
			Airport._car(s, rng, one, "any", 30 + i * 11, 2, Vector2(1, 0), 0.5)
	_note(s, one, 24, 25, look)
	for i in 3:
		Airport._pile(s, one, rng.randi_range(8, 56), 25 if i else 37, Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)])
	for i in 6:
		Airport._drop(s, one, ["luggage", "trash", "blood"][rng.randi_range(0, 2)], rng.randi_range(6, 57), [23, 26, 37, 39][rng.randi_range(0, 3)], {"n": rng.randi_range(0, 3)})
	for i in 5:
		Airport._foe(s, one, rng.randi_range(5, 58), rng.randi_range(5, 45), "walker")
	Airport._trees(s, rng, one, Rect2i(14, 49, 36, 12), 0.08)
	Clocks.yard(s, rng, one)
	if look % 2 == 0:                      # 몰 수 있는 기동차는 본선에
		_railbus(s, rng, one, Vector2(30, 34), Vector2(1, 0), 0.6)
