class_name Speedway
extends RefCounted
## 도시 밖의 자동차 경주장 두 곳. 하나는 앞쪽이 살짝 꺾인 타원 트랙, 하나는 숲속을 구불구불 도는 트랙이에요.
## 트랙은 가운데 선(way) 하나로 정해요. 점마다 "선에서 얼마나 떨어졌는지"(d, 바깥쪽이 양수)와 "선을 따라 얼마나 갔는지"(s)를 재서
## 아스팔트, 연석, 자갈밭, 벽, 관중석을 모두 그 둘로 정해요. 달리는 쪽은 시계 반대 방향이에요.
## 한 칸이 1미터예요. claim과 lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요. 한 바퀴 재기는 laps.gd가 해요.

const TEAMS: Array[String] = ["모래바람 스피드웨이", "솔바람 서킷"]
const TRACKS: Array[Dictionary] = [
	{"town": "레드필드", "size": Vector2i(9, 6), "half": 10.0, "ink": Color("b8322a"), "glow": Color("f0c23c"), "start": Vector2(288, 74),
		# 관중석: [시작점, 끝점(가운데 선에서 가까운 곳), 벽에서의 거리, 모양, 지붕]
		"stands": [[Vector2(418, 100), Vector2(296, 74), 14.0, "grand", "plate"], [Vector2(280, 74), Vector2(158, 100), 14.0, "grand", "plate"], [Vector2(176, 312), Vector2(270, 312), 14.0, "rise", ""], [Vector2(306, 312), Vector2(400, 312), 14.0, "rise", ""]],
		"walls": [[11.0, "fence", [Vector2(150, 312), Vector2(426, 312)]], [-18.0, "low", []]],
		"skin": "ribs", "tone": [Color("c9b48c"), Color("6a2a22")], "cover": "b9a684", "sign": Vector2(288, 379)},
	{"town": "파인릿지", "size": Vector2i(9, 7), "half": 7.5, "ink": Color("1f5a34"), "glow": Color("f0e6c8"), "start": Vector2(300, 78),
		"stands": [[Vector2(420, 78), Vector2(326, 78), 11.0, "mid", "timber"], [Vector2(306, 78), Vector2(212, 78), 11.0, "mid", "timber"], [Vector2(68, 124), Vector2(68, 172), 24.0, "low", "timber"], [Vector2(120, 380), Vector2(228, 356), 24.0, "bank", ""], [Vector2(410, 392), Vector2(470, 388), 24.0, "rise", ""]],
		"walls": [[-10.5, "low", []]],
		"skin": "timber", "tone": [Color("8a5f3a"), Color("2c3a34")], "lawn": "5f6a2c", "cover": "7d5b3c", "sign": Vector2(300, 440)},
]
const BENDS: Array[Vector2] = [Vector2(300, 78), Vector2(200, 78), Vector2(120, 86), Vector2(72, 122), Vector2(66, 176), Vector2(110, 206), Vector2(165, 190), Vector2(205, 160), Vector2(248, 172), Vector2(262, 215), Vector2(225, 252), Vector2(150, 262), Vector2(84, 285),
	Vector2(72, 340), Vector2(115, 380), Vector2(190, 376), Vector2(250, 340), Vector2(310, 322), Vector2(350, 350), Vector2(400, 390), Vector2(470, 388), Vector2(512, 345), Vector2(500, 290), Vector2(440, 262), Vector2(396, 232), Vector2(404, 190), Vector2(455, 172), Vector2(508, 152), Vector2(514, 104), Vector2(462, 78), Vector2(380, 78)]
const LAKE := [Vector2(288, 250), Vector2(98, 30)]            # 타원 트랙 안의 호수
enum { GRASS, TRACK, APRON, PIT, STALL, WALK, LOT, ROAD, GRAVEL, WATER, CURB }


static func has(kind: String) -> bool:
	return kind == "race"


static func plan_of(one: Dictionary) -> Dictionary:
	return TRACKS[int(one["n"])]


static func title(one: Dictionary) -> String:
	return "%s %s" % [one["name"], TEAMS[int(one["n"])]]


# ---------------------------------------------------------------- 자리 고르기

## 도시 밖의 빈 들판에. 다른 모든 곳이 자리를 잡은 뒤에 골라요. 공항처럼 길을 놓아 도시와 이어요
static func claim(plan: Region) -> void:
	for n in TRACKS.size():
		for i in plan.towns.size():
			if plan.towns[i]["name"] == TRACKS[n]["town"]:
				_seat(plan, i, n)


static func _clear(plan: Region, k: Vector2i) -> bool:
	return k.x > 2 and k.y > 2 and k.x < Region.SW - 3 and k.y < Region.SH - 3 and Airport._free(plan, k) and plan.roads_at(k) == 0 and not plan.ports.has(k) and not plan.venues.has(k) and not plan.canals.has(k) \
		and plan.town_at(k).is_empty() and Vector2(k - plan.start_key).length() > 5.0


static func _seat(plan: Region, town: int, n: int) -> void:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var size: Vector2i = TRACKS[n]["size"]
	var span := r + 32
	var wide := span * 2 + 2
	var o := c - Vector2i(span, span)
	# 막힌 구역의 누적 합 (airport.gd와 같은 방법)
	var sum := PackedInt32Array()
	sum.resize((wide + 1) * (wide + 1))
	for y in wide:
		var row := 0
		for x in wide:
			row += int(not _clear(plan, o + Vector2i(x, y)))
			sum[(y + 1) * (wide + 1) + x + 1] = sum[y * (wide + 1) + x + 1] + row
	var best := INF
	var pick := {}
	for face in 4:
		for gap in range(0, 21):
			for off in range(-r - 6, r + 7):
				var at := Vector2i.ZERO
				match face:
					0: at = Vector2i(c.x - size.x / 2 + off, c.y + r + gap)
					1: at = Vector2i(c.x + r + gap, c.y - size.y / 2 + off)
					2: at = Vector2i(c.x - size.x / 2 + off, c.y - r - gap - size.y + 1)
					3: at = Vector2i(c.x - r - gap - size.x + 1, c.y - size.y / 2 + off)
				var score := gap + absf(off) * 0.3
				var a := at - o
				var b := a + size
				if score >= best or a.x < 0 or a.y < 0 or b.x > wide or b.y > wide:
					continue
				if sum[b.y * (wide + 1) + b.x] - sum[a.y * (wide + 1) + b.x] - sum[b.y * (wide + 1) + a.x] + sum[a.y * (wide + 1) + a.x] > 0:
					continue
				var long := size.x if face % 2 == 0 else size.y
				for mid: int in [long / 2, 2, long - 2]:
					var way := Airport._way(plan, {"at": at, "size": size, "face": face, "long": long, "mid": mid}, t)
					if not way.is_empty() and score + way.size() * 0.6 < best:
						best = score + way.size() * 0.6
						pick = {"kind": "race", "n": n, "at": at, "size": size, "town": town, "name": t["name"], "face": face, "way": way, "look": 0}
	if pick.is_empty():
		push_warning("경주장 자리가 없어요: %s" % t["name"])
		return
	for i in size.x * size.y:
		var k: Vector2i = pick["at"] + Vector2i(i % size.x, i / size.x)
		plan.venues[k] = pick
		plan.places[k] = "race_1" if i > 0 else "race_0"
	for e: Array in pick["way"]:
		plan.roads[e[0].y * Region.SW + e[0].x] |= int(e[1])


# ---------------------------------------------------------------- 트랙의 선

static var _ways: Array = [{}, {}]
static var _lock := Mutex.new()


## 가운데 선: {"p": 점들(닫힌 고리), "s": 점마다의 거리, "long": 한 바퀴, "turn": 점마다 굽은 정도(+는 왼쪽), "start": 출발선의 s}
static func way(n: int) -> Dictionary:
	_lock.lock()
	if _ways[n].is_empty():
		_ways[n] = _trace(n)
	var out: Dictionary = _ways[n]
	_lock.unlock()
	return out


static func _trace(n: int) -> Dictionary:
	var raw: Array[Vector2] = []
	if n == 0:
		for i in 40:
			raw.append(Vector2(lerpf(288.0, 430.0, i / 40.0), 312.0))
		for i in 80:
			raw.append(Vector2(430, 206) + Vector2.from_angle(lerpf(PI * 0.5, -PI * 0.5, i / 80.0)) * 106.0)
		for i in 80:
			var x := lerpf(430.0, 146.0, i / 80.0)
			raw.append(Vector2(x, 100.0 - 13.0 * (1.0 + cos(PI * (x - 288.0) / 142.0))))
		for i in 80:
			raw.append(Vector2(146, 206) + Vector2.from_angle(lerpf(-PI * 0.5, -PI * 1.5, i / 80.0)) * 106.0)
		for i in 40:
			raw.append(Vector2(lerpf(146.0, 288.0, i / 40.0), 312.0))
	else:
		var m := BENDS.size()
		for i in m:
			for j in 12:
				raw.append(BENDS[i].cubic_interpolate(BENDS[(i + 1) % m], BENDS[(i + m - 1) % m], BENDS[(i + 2) % m], j / 12.0))
	# 3칸마다 고르게 다시 찍어요
	var total := 0.0
	for i in raw.size():
		total += raw[i].distance_to(raw[(i + 1) % raw.size()])
	var many := roundi(total / 3.0)
	var step := total / many
	var p := PackedVector2Array()
	var s := PackedFloat32Array()
	var left := 0.0
	for i in raw.size():
		var a := raw[i]
		var b := raw[(i + 1) % raw.size()]
		var d := a.distance_to(b)
		while left < d and p.size() < many:
			s.append(p.size() * step)
			p.append(a.lerp(b, left / d))
			left += step
		left -= d
	var turn := PackedFloat32Array()
	for i in p.size():
		var bend := 0.0
		for j in range(-7, 7):      # 앞뒤로 스무 칸의 평균
			var q0 := p[posmod(i + j, p.size())]
			var q1 := p[posmod(i + j + 1, p.size())]
			var q2 := p[posmod(i + j + 2, p.size())]
			bend -= (q1 - q0).angle_to(q2 - q1)
		turn.append(bend / (14.0 * step))
	var out := {"p": p, "s": s, "long": p.size() * step, "step": step, "turn": turn, "start": 0.0}
	out["start"] = near(out, TRACKS[n]["start"]).y
	return out


## 한 점에서 가장 가까운 선까지: Vector2(d, s). from과 many로 살펴볼 범위를 줄일 수 있어요
static func near(w: Dictionary, q: Vector2, from := 0, many := -1) -> Vector2:
	var p: PackedVector2Array = w["p"]
	var n := p.size()
	var best := INF
	var out := Vector2.ZERO
	for k in (n if many < 0 else many):
		var i := posmod(from + k, n)
		var a := p[i]
		var ab := p[(i + 1) % n] - a
		var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var to := q - a - ab * t
		var d := to.length_squared()
		if d < best:
			best = d
			out = Vector2(sqrt(d) * (1.0 if ab.cross(to) >= 0.0 else -1.0), (i + t) * float(w["step"]))
	return out


## 선 위의 한 자리: [자리, 달리는 쪽]. d만큼 바깥으로
static func spot(w: Dictionary, s: float, d := 0.0) -> Array:
	var p: PackedVector2Array = w["p"]
	var f := fposmod(s, float(w["long"])) / float(w["step"])
	var i := int(f) % p.size()
	var a := p[i]
	var b := p[(i + 1) % p.size()]
	var dir := (b - a).normalized()
	return [a.lerp(b, f - int(f)) + Vector2(-dir.y, dir.x) * d, dir]


static func _bend(w: Dictionary, s: float) -> float:
	return w["turn"][int(fposmod(s, float(w["long"])) / float(w["step"])) % (w["turn"] as PackedFloat32Array).size()]


## 이 언저리에서 가장 급하게 굽은 정도. 자갈밭과 타이어 벽이 토막토막 끊기지 않게 앞뒤를 함께 봐요
static func _sharp(w: Dictionary, s: float) -> float:
	var out := 0.0
	for i in range(-2, 3):
		var b := _bend(w, s + i * 9.0)
		if absf(b) > absf(out):
			out = b
	return out


## s가 a에서 b까지의 토막 안에 얼마나 들어와 있는지 (양 끝까지의 거리 가운데 짧은 것, 밖이면 음수)
static func _within(w: Dictionary, s: float, a: float, b: float) -> float:
	var long: float = w["long"]
	var span := fposmod(b - a, long)
	var at := fposmod(s - a, long)
	return minf(at, span - at) if at <= span else maxf(-(at - span), at - long)


static var _spans: Array = [[], []]


## 관중석마다 [시작 s, 끝 s]
static func spans(n: int) -> Array:
	var w := way(n)
	_lock.lock()
	if _spans[n].is_empty():
		for e: Array in TRACKS[n]["stands"]:
			_spans[n].append([near(w, e[0]).y, near(w, e[1]).y])
	var out: Array = _spans[n]
	_lock.unlock()
	return out


# ---------------------------------------------------------------- 모양

static var _made := {}
static var _shape_lock := Mutex.new()


## 구역 조각의 모양표. mask는 bowls.gd와 같고, which = 관중석 번호(0 ~), 벽은 100 ~, 빈 곳은 255
static func shape(one: Dictionary, part: Vector2i) -> Dictionary:
	var key := Vector3i(part.x, part.y, one["n"])
	_shape_lock.lock()
	if not _made.has(key):
		_made[key] = _measure(int(one["n"]), part)
	var out: Dictionary = _made[key]
	_shape_lock.unlock()
	return out


static func _measure(n: int, part: Vector2i) -> Dictionary:
	var w := way(n)
	var p: PackedVector2Array = w["p"]
	var o := Vector2(part) * 64.0
	var a := PackedVector4Array()
	a.resize(65 * 65)
	# 여덟 칸 묶음마다 가까운 토막들만 추려서 재요
	for by in 9:
		for bx in 9:
			var mid := o + Vector2(bx * 8 + 4, by * 8 + 4)
			var least := INF
			for q in p:
				least = minf(least, q.distance_squared_to(mid))
			var reach := sqrt(least) + 16.0
			var some: Array[int] = []
			for i in p.size():
				if p[i].distance_to(mid) <= reach:
					some.append(i)
			for y in range(by * 8, mini(by * 8 + 8, 65)):
				for x in range(bx * 8, mini(bx * 8 + 8, 65)):
					var q := o + Vector2(x, y)
					var best := INF
					var got := Vector2.ZERO
					var out := Vector2.ZERO
					for i in some:
						var ab := p[(i + 1) % p.size()] - p[i]
						var t := clampf((q - p[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
						var to := q - p[i] - ab * t
						var d := to.length_squared()
						if d < best:
							best = d
							var side := 1.0 if ab.cross(to) >= 0.0 else -1.0
							got = Vector2(sqrt(d) * side, (i + t) * float(w["step"]))
							out = Vector2(-ab.y, ab.x).normalized()
					a[y * 65 + x] = Vector4(got.x, got.y, smoothstep(-0.6, 0.6, out.x + out.y), 1.0)
	var mask := PackedByteArray()
	var which := PackedByteArray()
	var surf := PackedByteArray()
	mask.resize(4096)
	which.resize(4096)
	surf.resize(4096)
	var e: Dictionary = TRACKS[n]
	var ends := spans(n)
	var gates: Array[float] = []
	for q: Vector2 in e["walls"][0][2]:
		gates.append(near(w, q).y)
	var start: float = w["start"]
	for i in 4096:
		var j := (i >> 6) * 65 + (i & 63)
		var lo := minf(minf(a[j].x, a[j + 1].x), minf(a[j + 65].x, a[j + 66].x))
		var hi := maxf(maxf(a[j].x, a[j + 1].x), maxf(a[j + 65].x, a[j + 66].x))
		var s := a[j].y
		var at := o + Vector2((i & 63) + 0.5, (i >> 6) + 0.5)
		which[i] = 255
		surf[i] = _surface(n, w, at, (lo + hi) * 0.5, s, start)
		if hi - lo > 6.0:
			continue                     # 두 토막의 한가운데라서 값이 갑자기 바뀌는 칸
		for k in ends.size():
			var st: Dictionary = Bowls.STAND[e["stands"][k][3]]
			var t0: float = lo - float(e["stands"][k][2])
			var t1: float = hi - float(e["stands"][k][2])
			if t1 <= 0.01 or t0 >= float(st["deck"]):
				continue
			var room := _within(w, s, ends[k][0], ends[k][1])
			if room < 0.0:
				continue
			which[i] = k
			surf[i] = WALK
			var aisle := absf(fposmod(s - float(ends[k][0]), 40.0) - 20.0) < 2.0
			var edge: bool = t1 > float(st["deck"]) - 1.0 or t0 < float(st["low"]) + 1.0 or not st["under"]
			if aisle and String(e["stands"][k][3]) == "bank":
				which[i] = 255
			elif aisle and room > 6.0:
				mask[i] = 3 if edge else 2
			else:
				mask[i] = 1 if edge or room < 1.5 else 2
		for k in (e["walls"] as Array).size():
			var off: float = e["walls"][k][0]
			if not (lo <= off and hi > off):
				continue
			var open := false
			for g in gates:
				open = open or k == 0 and absf(_wrap(w, s - g)) < 6.0
			if e["walls"][k][1] == "low":      # 피트 벽은 앞쪽 곧은 길에만
				open = absf(_wrap(w, s - start)) > (122.0 if n == 0 else 96.0) or absf(absf(_wrap(w, s - start)) - 40.0) < 2.0
			if not open:
				mask[i] = 1
				which[i] = 100 + k
		if n == 1:                         # 급한 굽이의 바깥에는 타이어 벽
			var bend := _sharp(w, s)
			var side := 1.0 if bend > 0.0 else -1.0
			var off := 22.0 * side
			if absf(bend) > 1.0 / 58.0 and lo <= off + 0.47 and hi > off - 0.47 and fposmod(s, 60.0) > 3.0:
				mask[i] = 1
				which[i] = 110 if side > 0.0 else 111
				surf[i] = GRAVEL
	return {"mask": mask, "a": a, "which": which, "surf": surf}


static func _wrap(w: Dictionary, s: float) -> float:
	var long: float = w["long"]
	return fposmod(s + long * 0.5, long) - long * 0.5


static func _surface(n: int, w: Dictionary, at: Vector2, d: float, s: float, start: float) -> int:
	var half: float = TRACKS[n]["half"]
	if absf(d) <= half - 0.3:            # 가장자리의 나머지는 _paint_all이 매끈한 띠로 덮어요
		return TRACK
	var along := _wrap(w, s - start)
	if n == 0:
		if d < 0.0 and d > -15.0:
			return APRON
		if d > 0.0 and d < 14.0:
			return WALK
		if d < 0.0:
			# 피트 길: 앞쪽 곧은 길의 안쪽. 양 끝에서는 비스듬히 트랙으로 이어져요
			var out := clampf((absf(along) - 122.0) / 34.0, 0.0, 1.0)
			if d > -27.0 + 14.0 * out and absf(along) < 156.0:
				return PIT
			if absf(along) < 118.0 and d > -34.0:
				return STALL
			if Rect2(160, 108, 256, 88).has_point(at):
				return LOT
			for x: float in [180.0, 396.0]:
				if absf(at.x - x) < 5.0 and at.y > 190.0:
					return ROAD
			if (at - LAKE[0]).length() < 160.0 and ((at - (LAKE[0] as Vector2)) / (LAKE[1] as Vector2)).length() < 1.0:
				return WATER
			if Rect2(60, 176, 104, 60).has_point(at) or Rect2(412, 176, 104, 60).has_point(at):
				return ROAD if absf(at.y - 206.0) < 4.0 else GRASS
		else:
			for x: float in [150.0, 426.0]:
				if absf(at.x - x) < 6.0 and at.y > 312.0:
					return ROAD
			if at.y > 340.0 and at.y < 378.0 and at.x > 20.0 and at.x < 556.0 or at.y < 28.0 and at.y > 4.0:
				return LOT
			if d > 44.0 and d < 54.0 and at.y < 60.0:
				return WALK
		return GRASS
	var bend := _bend(w, s)
	if absf(d) <= half + 0.7 and absf(bend) > 1.0 / 95.0:
		return CURB
	bend = _sharp(w, s)
	if absf(d) <= 22.5 and absf(bend) > 1.0 / 60.0 and d * bend > 0.0:
		return GRAVEL
	if d < 0.0 and at.y < 130.0:
		var out := clampf((absf(along) - 100.0) / 30.0, 0.0, 1.0)
		if d > -19.0 + 11.0 * out and absf(along) < 130.0:
			return PIT
		if absf(along) < 98.0 and d > -27.0:
			return STALL
		if absf(along) < 118.0 and at.y < 128.0:
			return LOT
	if d > 0.0 and at.y < 40.0 and at.y > 4.0 and at.x > 90.0 and at.x < 540.0 and d > 36.0:
		return LOT
	if d > 0.0 and d < 12.0 and absf(along) < 130.0 and at.y < 78.0:
		return WALK
	return GRASS


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var n: int = one["n"]
	var w := way(n)
	var part: Vector2i = s.key - one["at"]
	var o := Vector2i(one["at"]) * 64
	var form := shape(one, part)
	var surf: PackedByteArray = form["surf"]
	var mask: PackedByteArray = form["mask"]
	var a: PackedVector4Array = form["a"]
	var last := []
	for i in 4096:
		var c := Vector2i(s.ox + (i & 63), s.oy + (i >> 6))
		var what := surf[i]
		s.set_tile(c, "~" if what == WATER else ("," if what in [GRASS, GRAVEL] else "."))
		if not what in [WATER, GRASS, GRAVEL]:
			if not last.is_empty() and (last[0] as Rect2i).end == Vector2i(c.x, c.y + 1):
				last[0].size.x += 1
				s._paint[-1][0] = last[0]
			else:
				last = [Rect2i(c, Vector2i.ONE)]
				s._paint.append([last[0], Sector.ASPHALT])
		if mask[i] == 1:
			s.set_tile(c, "J")
			s.things[c] = {"id": "bowl", "rot": 0, "under": ".", "low": form["which"][i] >= 100 or form["which"][i] < 100 and a[(i >> 6) * 65 + (i & 63)].x - float(TRACKS[n]["stands"][form["which"][i]][2]) < 2.0}
	var local := part * 64
	var box := Rect2i(local, Vector2i(64, 64))
	if n == 0:
		_oval(s, rng, o, w)
	else:
		_forest(s, rng, o, w)
	# 피트에 선 경주차들
	for i in 11:
		var at := spot(w, float(w["start"]) + (i - 5) * (20.0 if n == 0 else 16.0) + 7.0, -30.5 if n == 0 else -23.0)
		_car(s, rng, o, "racer" if n == 0 else "formula", at[0], at[1], 0.5)
		var by := spot(w, float(w["start"]) + (i - 5) * (20.0 if n == 0 else 16.0) + 13.0, -31.0 if n == 0 else -23.0)
		var c := o + Vector2i((by[0] as Vector2).floor())
		if s.has(c) and i % 3 != 1:
			Plants.put(s, c + Vector2i(0, 1), "tirestack" if i % 3 else "pitcart", 0)
		if s.has(c) and s.is_open(c) and rng.randf() < 0.8:
			Traces.pile(s, c, [{"fuel": 1}, {"part": 2}, {"scrap": 3}, {"tape": 1}, {"water": 2}][rng.randi_range(0, 4)])
	# 주차장
	for y in range(6, 60, 9):
		for x in range(3, 62, 4):
			var i := y * 64 + x
			if surf[i] == LOT and (box.position.y + y > 330 or box.position.y + y < 40) and rng.randf() < 0.42 and Venue._bare(s, Vector2i(s.ox + x, s.oy + y)):
				s._add_vehicle(rng, ["car", "suv", "pickup", "van", "compact", "pickup", "camper"][rng.randi_range(0, 6)], Vector2i(s.ox + x, s.oy + y), PI * 0.5, 0.5)
	for i in 44:
		var c := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		var what := surf[(c.y & 63) * 64 + (c.x & 63)]
		if not s.is_open(c):
			continue
		if what == WALK:
			if rng.randf() < 0.45:
				Traces.foe(s, c, "walker~" if rng.randf() < 0.5 else "walker")
			elif rng.randf() < 0.5:
				Traces.put(s, c, ["trash", "luggage"][rng.randi_range(0, 1)])
			else:
				Traces.pile(s, c, Venue._snack(rng))
		elif what in [LOT, STALL] and rng.randf() < 0.3:
			Traces.foe(s, c, "walker")


## 도면의 자리에 차 한 대
static func _car(s: Sector, rng: RandomNumberGenerator, o: Vector2i, type: String, at: Vector2, dir: Vector2, wreck: float) -> void:
	var c := o + Vector2i(at.floor())
	if s.has(c - Vector2i(3, 3)) and s.has(c + Vector2i(3, 3)):
		s._add_vehicle(rng, type, c, dir.angle(), wreck)


static func _oval(s: Sector, rng: RandomNumberGenerator, o: Vector2i, w: Dictionary) -> void:
	for r: Rect2i in [Rect2i(196, 146, 56, 14), Rect2i(260, 146, 56, 14), Rect2i(324, 146, 56, 14)]:
		Venue._build(s, rng, o, r, "garage", 1)
	Venue._build(s, rng, o, Rect2i(166, 134, 22, 16), "clubhouse", 1)
	for e: Array in [["foodstand", 170, 176, 0], ["foodstand", 402, 160, 1], ["winpodium", 250, 128, 0], ["flagstand", 292, 104, 0], ["ticketbox", 240, 32, 0], ["ticketbox", 330, 32, 0], ["foodstand", 262, 34, 0], ["foodstand", 306, 34, 0], ["armyfuel", 390, 134, 0]]:
		if s.has(o + Vector2i(e[1], e[2])):
			Plants.put(s, o + Vector2i(e[1], e[2]), e[0], e[3])
	for i in 8:                        # 경주차를 싣고 다니는 트럭들
		_car(s, rng, o, "truck", Vector2(200 + i * 24, 180), Vector2.DOWN, 0.6)
	# 첫 굽이에서 뒤엉킨 차들
	for e: Array in [[196.0, 6.0, 0.6], [204.0, 7.0, 2.0], [210.0, 4.0, -0.5]]:
		var at := spot(w, float(w["start"]) + e[0], e[1])
		_car(s, rng, o, "racer", at[0], (at[1] as Vector2).rotated(e[2]), 1.0)
	var help := spot(w, float(w["start"]) + 186.0, -8.0)
	_car(s, rng, o, "ambulance", help[0], help[1], 0.4)
	# 안쪽 풀밭의 캠핑카 마을. 서쪽은 버텨 보려던 사람들
	for y in range(182, 232, 12):
		for x in range(66, 160, 13):
			if absi(y - 206) > 6:
				_car(s, rng, o, ["camper", "camper", "van", "pickup"][rng.randi_range(0, 3)], Vector2(x, y), Vector2.RIGHT, 0.5)
				_car(s, rng, o, ["camper", "van", "suv"][rng.randi_range(0, 2)], Vector2(x + 352, y), Vector2.RIGHT, 0.6)
				if rng.randf() < 0.5:
					Venue._things(s, o, [["table", x + 2, y + 4, 0], ["barrel", x - 2, y + 4, 0], ["tent" if rng.randf() < 0.3 else "cot", x + 354, y + 4, 0]])
	Venue._things(s, o, [["note", 112, 204, 0, {"text": "캠핑카 문에 붙은 종이\n\n담이 높고 문이 둘뿐이라 다들 여기로 왔다.\n밤마다 돌아가며 트랙을 돈다. 엔진 소리로 놈들을 반대쪽에 모아 둔다.\n\n기름이 이틀 치 남았다."}],
		["note", 290, 164, 0, {"text": "정비 수첩\n\n88번 차 기름 가득. 타이어 새것.\n아무도 없으면 가져가라.\n대신 한 바퀴만 제대로 돌아 줘."}],
		["note", 268, 124, 0, {"text": "피트 벽의 낙서\n\n기록 1분 안쪽이면 맥주 한 상자.\n아직 아무도 못 받음."}], ["genset", 118, 210, 0], ["lightpost", 122, 210, 0]])
	for i in 30:
		var c := Vector2i(rng.randi_range(170, 408), rng.randi_range(112, 194))
		if s.has(o + c) and s.is_open(o + c):
			if rng.randf() < 0.4:
				Traces.foe(s, o + c, "walker")
			else:
				Traces.pile(s, o + c, [{"part": 2}, {"fuel": 1}, {"tape": 1}, {"scrap": 4}, {"can": 2}][rng.randi_range(0, 4)])
	for i in 60:
		var c := Vector2i(rng.randi_range(s.ox - o.x, s.ox - o.x + 63), rng.randi_range(s.oy - o.y, s.oy - o.y + 63))
		if c.y > 216 and c.y < 300 and s.tile_at(o + c) == "," and rng.randf() < 0.5:
			s.set_tile(o + c, "t")


static func _forest(s: Sector, rng: RandomNumberGenerator, o: Vector2i, w: Dictionary) -> void:
	for r: Rect2i in [Rect2i(200, 107, 52, 12), Rect2i(260, 107, 56, 12), Rect2i(324, 107, 56, 12)]:
		Venue._build(s, rng, o, r, "garage", 1)
	for e: Array in [["ticketbox", 296, 30, 0], ["ticketbox", 340, 30, 0], ["foodstand", 270, 32, 0], ["foodstand", 366, 32, 0], ["winpodium", 386, 107, 0], ["flagstand", 306, 88, 0], ["armyfuel", 184, 108, 0]]:
		if s.has(o + Vector2i(e[1], e[2])):
			Plants.put(s, o + Vector2i(e[1], e[2]), e[0], e[3])
	# 머리핀 굽이의 사고: 견인하러 온 트럭까지 그대로
	var at := spot(w, near(w, Vector2(72, 340)).y, 14.0)
	_car(s, rng, o, "formula", at[0], (at[1] as Vector2).rotated(1.1), 1.0)
	at = spot(w, near(w, Vector2(90, 368)).y, 16.0)
	_car(s, rng, o, "pickup", at[0], (at[1] as Vector2).rotated(-0.7), 0.7)
	at = spot(w, near(w, Vector2(512, 345)).y, 15.0)
	_car(s, rng, o, "formula", at[0], (at[1] as Vector2).rotated(2.4), 1.0)
	Venue._things(s, o, [["note", 292, 122, 0, {"text": "경기 통제실의 기록\n\n14:02 붉은 깃발. 3번 굽이에 관중이 들어옴.\n14:05 관중이 아님.\n14:06 전 차량 피트로."}],
		["note", 160, 400, 0, {"text": "잔디 언덕에 꽂힌 팻말\n\n여기가 제일 잘 보이는 자리다.\n아버지랑 해마다 왔다. 올해도 왔다."}], ["note", 228, 122, 0, {"text": "정비사의 쪽지\n\n바퀴가 드러난 차는 풀밭에 나가면 끝이다.\n굽이에 들어가기 전에 떼고, 나올 때 밟아라."}]])
	for i in 9:                         # 언덕 뒤에 친 천막들
		var c := Vector2i(rng.randi_range(96, 236), rng.randi_range(414, 436))
		Venue._things(s, o, [["tent", c.x, c.y, i % 2]])
	# 트랙 사이의 숲
	var form := shape({"n": 1}, s.key - Vector2i(o / 64))
	var a: PackedVector4Array = form["a"]
	for y in 64:
		for x in 64:
			var i := y * 65 + x
			var c := Vector2i(s.ox + x, s.oy + y)
			var far := absf(a[i].x)
			if far > 25.0 and form["surf"][y * 64 + x] == GRASS and form["which"][y * 64 + x] == 255 and s.tile_at(c) == "," and not s.things.has(c) and rng.randf() < (0.12 if far > 34.0 else 0.05):
				var stand := Vector2(c - o).distance_to(TRACKS[1]["sign"]) < 15.0      # 간판, 관중석과 그 앞에는 심지 않아요
				for e: Array in TRACKS[1]["stands"]:
					stand = stand or a[i].x > 0.0 and a[i].x < 62.0 and Vector2(c - o).distance_to(((e[0] as Vector2) + (e[1] as Vector2)) * 0.5) < 92.0
				if not stand:
					s.set_tile(c, "t")


# ---------------------------------------------------------------- 그리기

## 내가 관중석 밑이나 뒤에 있으면 그 관중석만 낮게 잘라요. Vector2i(2, 관중석 번호)
static func look(one: Dictionary, p: Vector2i) -> Vector2i:
	var part := Vector2i(p.x >> 6, p.y >> 6)
	var size: Vector2i = plan_of(one)["size"]
	if part.x < 0 or part.y < 0 or part.x >= size.x or part.y >= size.y:
		return Vector2i.ZERO
	var n: int = one["n"]
	var q: Vector4 = shape(one, part)["a"][(p.y & 63) * 65 + (p.x & 63)]
	var ends := spans(n)
	for k in ends.size():
		var e: Array = TRACKS[n]["stands"][k]
		var t := q.x - float(e[2])
		var deck := float(Bowls.STAND[e[3]]["deck"])
		if _within(way(n), q.y, ends[k][0], ends[k][1]) > -14.0 and (t > 0.0 and t < deck or q.z < 0.35 and t >= deck and t < deck + 24.0 or q.z > 0.65 and t <= 0.0 and t > -30.0 and deck > 12.0):
			return Vector2i(2, k)
	return Vector2i.ZERO


static var _bands := {}


static func _layers(n: int, k: int, mode: int) -> Array:
	var key := Vector3i(n, k, mode)
	if not _bands.has(key):
		var e: Array = TRACKS[n]["stands"][k]
		_bands[key] = Bowls.layers(e[3], e[4], TRACKS[n]["skin"], mode)
	return _bands[key]


static func cell(v: IsoView, one: Dictionary, at: Vector2i, mode: Vector2i) -> void:
	var n: int = one["n"]
	var e: Dictionary = TRACKS[n]
	var part := Vector2i(at.x >> 6, at.y >> 6) - Vector2i(one["at"])
	var size: Vector2i = e["size"]
	if part.x < 0 or part.y < 0 or part.x >= size.x or part.y >= size.y:
		return
	var form := shape(one, part)
	var x := at.x & 63
	var y := at.y & 63
	var k: int = form["which"][y * 64 + x]
	var m: int = form["mask"][y * 64 + x]
	if m == 0 or k == 255:
		return
	var i := y * 65 + x
	var a: PackedVector4Array = form["a"]
	var p := PackedVector2Array([Vector2(at), Vector2(at.x + 1, at.y), Vector2(at.x + 1, at.y + 1), Vector2(at.x, at.y + 1)])
	var q := PackedVector4Array([a[i], a[i + 1], a[i + 66], a[i + 65]])
	var ink: Color = e["ink"]
	var glow: Color = e["glow"]
	if k >= 100:
		var off: float = 22.0 if k == 110 else (-22.0 if k == 111 else float(e["walls"][k - 100][0]))
		var style: String = "tires" if k >= 110 else e["walls"][k - 100][1]
		var grad := Vector2(q[1].x + q[2].x - q[0].x - q[3].x, q[3].x + q[2].x - q[0].x - q[1].x).normalized()
		var toward := grad.x + grad.y > 0.0
		Bowls._near = false
		if style == "tires":             # 옆으로 비껴 보여도 사라지지 않게 두께를 줘요
			var cut := Bowls._clip(p, q, off - 0.45, off + 0.45)
			if cut[0].size() > 2:
				var top := PackedVector2Array()
				for w in cut[0]:
					top.append(v._iso_t(w.x, w.y) - Vector2(0, 26))
				v._m.poly(top, Color("2b2c30") if posmod(at.x + at.y, 2) else Color("232427"))
			off += 0.44 if toward else -0.45
		Bowls._wall(v, p, q, off, style, 0.0, 34.0, grad if toward else -grad, ink, glow, e, false)
		return
	var flat := mode.x == 2 and mode.y == k
	if flat and m != 1:
		return
	var base: float = e["stands"][k][2]
	for j in 4:
		q[j].x -= base
	Bowls.raise(v, e, form["mask"], _layers(n, k, 2 if flat else 0), at, m, p, q, q, ink, glow, 2 if flat else 0, false, -1.0)


static func ground(v: IsoView, x: int, y: int, one: Dictionary) -> bool:
	var form := shape(one, Vector2i(x >> 6, y >> 6) - Vector2i(one["at"]))
	var j := (y & 63) * 64 + (x & 63)
	var what: int = form["surf"][j]
	if what in [GRASS, LOT, ROAD, WATER]:
		return false
	var n: int = one["n"]
	var q: Vector4 = form["a"][(y & 63) * 65 + (x & 63)]
	var half: float = TRACKS[n]["half"]
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	var near_of := Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16)
	var blot := (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.012
	var h := Region._hash(x, y)
	match what:
		TRACK, CURB:
			var w := way(n)
			var bend := _bend(w, q.y)
			# 달리는 줄: 곧은 길에서는 넓게, 굽이에서는 안쪽으로 붙어요
			var line := clampf(-bend * 420.0, -half * 0.45, half * 0.45)
			var rub := clampf(1.0 - absf(q.x + 0.5 - line) / 4.2, 0.0, 1.0)
			var col := Color("9a9a9c").darkened(0.05 + blot + rub * 0.36)
			if n == 0 and bend > 0.004:      # 바깥이 높은 굽이: 안쪽은 그늘지고 바깥은 밝아요
				col = col.lightened(clampf(q.x / half, -1.0, 1.0) * 0.16 + 0.05) if q.x > -half * 0.3 else col.darkened(clampf(-q.x / half, 0.0, 1.0) * 0.16)
			v._m.tiled(Art.at("asphalt"), pts, from, col)
		APRON: v._m.tiled(Art.at("asphalt"), pts, from, Color("bcbab4").darkened(blot))
		PIT, STALL: v._m.tiled(Art.at("floor_bare"), pts, near_of, (Color("aeaca4") if what == PIT else Color("c4c1b6")).darkened(0.03 + blot + 0.02 * (h % 3)))
		WALK: v._m.tiled(Art.at("floor_bare"), pts, near_of, Color("bdb6a6").darkened(0.02 + blot + 0.02 * (Region._hash(x >> 2, y >> 2) % 3)))
		GRAVEL: v._m.tiled(Art.at("sand"), pts, near_of, Color("c9b891").darkened(0.03 * (h % 4)))
	if v.world.season == 3:
		v._m.tiled(Art.at("slush"), pts, from, Color.WHITE)
	elif h % 47 == 0 and what in [TRACK, PIT]:
		var c := v._iso_t(x + 0.5, y + 0.5)
		v._m.line(c + Vector2(-12, 3), c + Vector2(4, -2), Color(0, 0, 0, 0.3), 1.4)
		v._m.line(c + Vector2(4, -2), c + Vector2(14, 5), Color(0, 0, 0, 0.3), 1.2)
	if v._seen_growth > 0.02:
		v._overgrow(x, y, pts, from, h, "k")
	v._draw_shadow(x, y, pts)
	return true


static var _drawn: Array = [{}, {}]


## 구역 조각 → 바닥에 그은 줄 [시작, 끝, 굵기, 색] (경주장 왼쪽 위에서 잰 칸)
static func lines(one: Dictionary, part: Vector2i) -> Array:
	var n: int = one["n"]
	if _drawn[n].is_empty():
		var book := {Vector2i(-1, -1): []}
		var add := func(a: Vector2, b: Vector2, wide: float, col: Color) -> void:
			var lo := a.min(b) - Vector2.ONE * wide * 0.5
			var hi := a.max(b) + Vector2.ONE * wide * 0.5
			for y in range(int(lo.y) >> 6, (int(hi.y) >> 6) + 1):
				for x in range(int(lo.x) >> 6, (int(hi.x) >> 6) + 1):
					book.get_or_add(Vector2i(x, y), []).append([a, b, wide, col])
		_paint_all(n, add)
		_drawn[n] = book
	return _drawn[n].get(part, [])


static func _paint_all(n: int, add: Callable) -> void:
	var w := way(n)
	var half: float = TRACKS[n]["half"]
	var start: float = w["start"]
	var long: float = w["long"]
	var step := 1.5
	var many := roundi(long / step)
	var white := Color(0.94, 0.94, 0.91, 0.85)
	var amber := Color(0.93, 0.72, 0.16, 0.9)
	var strip := func(s0: float, s1: float, d: float, wide: float, col: Color) -> void:
		var k := maxi(1, ceili((s1 - s0) / 3.0))
		for i in k:
			add.call(spot(w, lerpf(s0, s1, float(i) / k), d)[0], spot(w, lerpf(s0, s1, float(i + 1) / k), d)[0], wide, col)
	for j in many * 2:                    # 가장자리의 띠를 다 깔고 나서 그 위에 줄을 그어요
		var pass_no := j / many
		var i := j % many
		var s := i * step
		var p0 := spot(w, s)
		var p1 := spot(w, s + step)
		var side0 := Vector2(-p0[1].y, p0[1].x)
		var side1 := Vector2(-p1[1].y, p1[1].x)
		if pass_no == 0:
			_edges(n, w, add, s, p0, p1)
			continue
		for e: Array in [[half - 0.4, white, 0.3], [-half + 0.4, white if n == 1 else amber, 0.3], [-half + 1.0, amber, 0.3 if n == 0 else 0.0]]:
			if e[2] > 0.0:
				add.call(p0[0] + side0 * e[0], p1[0] + side1 * e[0], e[2], e[1])
		var bend := _bend(w, s)
		if n == 1 and absf(bend) > 1.0 / 95.0:           # 빨갛고 하얀 연석
			for way_no: float in [-1.0, 1.0]:
				add.call(p0[0] + side0 * way_no * (half + 0.7), p1[0] + side1 * way_no * (half + 0.7), 1.5, Color("c8322c") if i % 2 else Color("eeeee8"))
		if n == 0 and i % 8 == 0 and absf(_wrap(w, s - start)) < 150.0:
			add.call(p0[0] + side0 * -16.2, p1[0] + side1 * -16.2, 0.2, white)
	# 바둑판무늬 출발선
	for i in 3:
		for j in int(half * 2.0):
			var a := spot(w, start - 1.35 + i * 0.9, -half + j + 0.5)
			var b := spot(w, start - 0.45 + i * 0.9, -half + j + 0.5)
			add.call(a[0], b[0], 1.0, Color("f2f2ee") if (i + j) % 2 else Color("141516"))
	# 출발 자리들
	for i in 14:
		var s := start - 9.0 - i * 7.0
		var d := (-half * 0.42 if i % 2 else half * 0.42)
		add.call(spot(w, s, d - 1.6)[0], spot(w, s, d + 1.6)[0], 0.22, white)
		for t: float in [-1.6, 1.6]:
			add.call(spot(w, s, d + t)[0], spot(w, s - 2.0, d + t)[0], 0.22, white)
	# 피트의 자리들
	var lane := -27.0 if n == 0 else -19.0
	var deep := 7.0
	strip.call(start - 116.0 if n == 0 else start - 96.0, start + 116.0 if n == 0 else start + 96.0, lane, 0.25, amber)
	for i in 12:
		var s := start + (i - 5.5) * (20.0 if n == 0 else 16.0) + 7.0
		add.call(spot(w, s, lane)[0], spot(w, s, lane - deep)[0], 0.25, amber)


## 네모 칸으로 깐 바닥의 가장자리가 톱니로 보이지 않게, 경계마다 매끈한 띠를 덮어요
static func _edges(n: int, w: Dictionary, add: Callable, s: float, p0: Array, p1: Array) -> void:
	var half: float = TRACKS[n]["half"]
	var along := absf(_wrap(w, s - float(w["start"])))
	var tar := Color("5c5c5e")
	var list: Array = [[half - 0.3, tar], [-half + 0.3, tar]]
	if n == 0:
		list = [[half - 0.3, tar], [-half - 0.2, Color("605f5d")], [-14.9, Color("605f5d")]]
		if along > 140.0:
			list.append([half + 3.7, Color("8d877b")])
		if along < 117.0:
			list.append([-34.0, Color("6a675f")])      # 피트와 차고 마당 사이의 물길
	elif along < 97.0:
		list.append([-27.0, Color("6a675f")])
	for e: Array in list:
		add.call(p0[0] + Vector2(-p0[1].y, p0[1].x) * float(e[0]), p1[0] + Vector2(-p1[1].y, p1[1].x) * float(e[0]), 1.5, e[1])


# ---------------------------------------------------------------- 따로 서 있는 것들

static var _extras: Array = [[], []]


static func extras(one: Dictionary) -> Array:
	var n: int = one["n"]
	if _extras[n].is_empty():
		var w := way(n)
		var half: float = TRACKS[n]["half"]
		var out: Array = []
		var a: Vector2 = spot(w, w["start"], half + (2.2 if n == 0 else 1.6))[0]
		var b: Vector2 = spot(w, w["start"], -half - (6.5 if n == 0 else 2.0))[0]
		var front := a if a.x + a.y > b.x + b.y else b
		out.append(["gantry", front, {"to": b if front == a else a}])
		out.append(["sign", TRACKS[n]["sign"], {}])
		out.append(["pylon", Vector2(288, 134) if n == 0 else Vector2(316, 128), {}])
		for i in 14 if n == 0 else 8:       # 트랙 안쪽의 조명탑
			var at := spot(w, float(w["long"]) * i / (14.0 if n == 0 else 8.0) + 24.0, -17.0 if n == 0 else -25.0)
			out.append(["lamp", at[0], {}])
		_extras[n] = out
	return _extras[n]


static func extra(v: IsoView, one: Dictionary, x: Array) -> void:
	var o := Vector2(one["at"]) * 64.0
	var p: Vector2 = o + x[1]
	var at := v._iso_t(p.x, p.y)
	var e := plan_of(one)
	var ink: Color = e["ink"]
	var glow: Color = e["glow"]
	var from := v._m.cols.size()
	var box := func(c: Vector2, wide: float, z0: float, z1: float, col: Color) -> void:
		v._m.poly(PackedVector2Array([c + Vector2(-wide, -z1), c + Vector2(0, wide * 0.5 - z1), c + Vector2(0, wide * 0.5 - z0), c + Vector2(-wide, -z0)]), col.darkened(0.08))
		v._m.poly(PackedVector2Array([c + Vector2(0, wide * 0.5 - z1), c + Vector2(wide, -z1), c + Vector2(wide, -z0), c + Vector2(0, wide * 0.5 - z0)]), col.darkened(0.32))
		v._m.poly(PackedVector2Array([c + Vector2(-wide, -z1), c + Vector2(0, -wide * 0.5 - z1), c + Vector2(wide, -z1), c + Vector2(0, wide * 0.5 - z1)]), col.lightened(0.12))
	match String(x[0]):
		"sign":
			Bowls.board(v, "vn_race_%d" % one["n"], at, ink, glow, 150.0, true)
		"gantry":                       # 출발선 위를 가로지르는 철골 다리
			var to: Vector2 = o + x[2]["to"]
			var b := v._iso_t(to.x, to.y)
			for c: Vector2 in [b, at]:
				box.call(c, 15.0, 0.0, 250.0, Color("8d979c"))
			var n := 14
			for z: float in [176.0, 246.0]:
				v._m.line(b - Vector2(0, z), at - Vector2(0, z), Color("c4cbce"), 9.0)
			for i in n:
				var l := b.lerp(at, float(i) / n)
				var r := b.lerp(at, float(i + 1) / n)
				v._m.poly(PackedVector2Array([l - Vector2(0, 240), r - Vector2(0, 240), r - Vector2(0, 182), l - Vector2(0, 182)]), ink if i % 14 in [0, 13] else Color("16181b"))
				if not i in [0, 13]:
					for j in 2:           # 바둑판무늬
						for h in 2:
							if (i * 2 + j + h) % 2:
								var c0 := l.lerp(r, j * 0.5)
								var c1 := l.lerp(r, j * 0.5 + 0.5)
								v._m.poly(PackedVector2Array([c0 - Vector2(0, 211 + h * 29), c1 - Vector2(0, 211 + h * 29), c1 - Vector2(0, 182 + h * 29), c0 - Vector2(0, 182 + h * 29)]), Color("eeeeea"))
			for i in 5:                    # 출발 신호등
				var c := b.lerp(at, 0.36 + i * 0.07) - Vector2(0, 160)
				v._m.circle(c, 9.0, Color("1b1d20"))
				v._m.circle(c, 6.0, Color(2.2, 0.3, 0.2) if v.world.mains and i < 3 else Color("5a1c18"))
		"pylon":                         # 순위를 보여 주는 높은 기둥. 맨 위에는 내가 세운 기록이 떠요
			box.call(at, 70.0, 0.0, 26.0, Color("a8a49a"))
			box.call(at, 44.0, 26.0, 860.0, Color("23272c"))
			box.call(at, 52.0, 860.0, 960.0, ink)
			var lit := Color(2.0, 1.5, 0.4) if v.world.mains else Color("6a5a2a")
			for i in 14:
				var z := 806.0 - i * 56.0
				var no: int = [88, 37, 90, 5, 12, 74, 28, 81, 16, 33, 59, 7, 42, 96][i] if one["n"] == 0 else [16, 5, 74, 33, 61, 28, 90, 12, 81, 7, 37, 59, 96, 42][i]
				for face: float in [-1.0, 1.0]:
					_number(v, at + Vector2(face * 22.0, 11.0 - z), face, no, lit.darkened(0.3 if face > 0.0 else 0.0), 1.0)
			var best: float = Laps.best.get(int(one["n"]), 0.0)
			for face: float in [-1.0, 1.0] if best > 0.0 else []:
				_number(v, at + Vector2(face * 26.0, 13.0 - 884.0), face, mini(roundi(best), 999), lit, 1.5)
		"lamp":
			v._m.line(at, at - Vector2(0, 520), Color("7f888c"), 12.0)
			v._m.line(at + Vector2(-3, 0), at + Vector2(-3, -520), Color("c8cecf"), 4.0)
			var on := 1.0 + 2.4 * v._seen_night if v.world.mains else 0.8
			for r in 2:
				v._m.poly(PackedVector2Array([at + Vector2(-58, -524 - r * 30), at + Vector2(58, -524 - r * 30), at + Vector2(58, -500 - r * 30), at + Vector2(-58, -500 - r * 30)]), Color("3a4146"))
				for i in 4:
					v._m.circle(at + Vector2(-42 + i * 28, -512 - r * 30), 9.0, Color(0.96 * on, 0.95 * on, 0.88 * on))
	if not v._see_all():
		v._dim_from(from, 1.0 - 0.7 * v._dusk())


## 기둥의 면에 붙은 숫자 (일곱 획). face = -1 왼쪽 면, 1 오른쪽 면
static func _number(v: IsoView, c: Vector2, face: float, no: int, col: Color, k: float) -> void:
	var text := str(no)
	var slope := -0.5 * face
	for i in text.length():
		var bits: int = Airport.STROKES[int(text[i])]
		var x0 := (i - text.length() * 0.5) * 17.0 * k + 2.0
		for j in 7:
			if not bits >> j & 1:
				continue
			var r: Rect2 = [Rect2(0, 0, 13, 4), Rect2(0, 0, 4, 17), Rect2(9, 0, 4, 17), Rect2(0, 15, 13, 4), Rect2(0, 17, 4, 17), Rect2(9, 17, 4, 17), Rect2(0, 30, 13, 4)][j]
			var a := Vector2(x0 + r.position.x * k, r.position.y * k - 34.0 * k)
			var b := a + r.size * k
			var on := func(q: Vector2) -> Vector2: return c + Vector2(q.x, q.y + q.x * slope)
			v._m.poly(PackedVector2Array([on.call(a), on.call(Vector2(b.x, a.y)), on.call(b), on.call(Vector2(a.x, b.y))]), col)


## 화면 아래로 벗어나 있어도 솟은 데가 보이는 자리들
static func talls(world: WorldMap, sec: Sector, one: Dictionary) -> Array:
	var form := shape(one, sec.key - one["at"])
	sec.venue = one
	sec.venue_mask = form["mask"]
	sec.busy_known = false
	var out: Array = []
	var posts := {}
	for x: Array in extras(one):
		posts[Vector2i(x[1])] = 1010.0 if x[0] == "pylon" else (600.0 if x[0] == "lamp" else 300.0)
	for i in 16:
		var from := Vector2i((i % 4) * 16, (i / 4) * 16)
		var high := 0.0
		for y in range(from.y, from.y + 16, 3):
			for x in range(from.x, from.x + 16, 3):
				if form["mask"][y * 64 + x] > 0:
					high = maxf(high, 130.0 if form["which"][y * 64 + x] >= 100 else 660.0)
		var here := Rect2i((sec.key - Vector2i(one["at"])) * 64 + from, Vector2i(16, 16))
		for c: Vector2i in posts:
			if here.has_point(c):
				high = maxf(high, posts[c])
		if high > 0.0:
			var r := Rect2i(Vector2i(sec.ox, sec.oy) + from, Vector2i(16, 16))
			out.append([r, world.iso_t(r.position.x, r.end.y).x, world.iso_t(r.end.x, r.position.y).x, world.iso_t(r.position.x, r.position.y).y, high])
	return out
