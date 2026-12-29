class_name Airport
extends RefCounted
## 큰 도시마다 바깥에 하나씩 있는 국제공항. 넓이가 그 도시의 4분의 1이고, 도시의 구역은 하나도 안 써요.
## 자리는 (u, v)로 재요: u는 활주로와 나란한 쪽, v는 도시 쪽 끝에서 안으로 들어간 거리(칸). 어느 쪽에 지어지든(face) 같은 도면을 돌려서 써요.
## 도시 쪽부터 주차장(land) → 터미널(term) → 주기장(apron) → 유도로(taxi) → 활주로(run) → 풀밭(edge) 줄이에요. 한 줄이 한 구역이에요.
## 여객기와 탑승교는 구역 경계를 넘으니까, 화면에서 세로로 자른 띠마다 앞뒤를 따져 그려요 (strips).
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const ROWS := {
	6: ["land", "term", "apron", "taxi", "run", "edge"],
	7: ["land", "land", "term", "apron", "taxi", "run", "edge"],
	8: ["land", "land", "term", "apron", "taxi", "run", "edge", "edge"],
	13: ["land", "land", "term", "apron", "taxi", "run", "taxi", "mid", "apron", "taxi", "run", "edge", "edge"],
}
const NAMES := {"land": "주차장", "term": "터미널", "apron": "주기장", "taxi": "유도로", "run": "활주로", "mid": "화물 구역", "edge": "비행장 풀밭"}
## 땅의 종류
enum { GRASS, RUNWAY, TAXI, APRON, HALL, ROAD, KERB, LOT }
const FRONT := 14                     # 터미널 앞벽 (줄 안의 v)
const BACK := 55                      # 주기장 쪽 벽
const HIGH := 318.0                   # 지붕의 높이 (픽셀)
const WAVE := 34.0                    # 물결의 높이
const PITCH := 42                     # 탑승구 사이


# ---------------------------------------------------------------- 자리 고르기 (region.gd가 마지막에 불러요)

static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		if int(plan.towns[i]["rank"]) >= 2:
			_seat(plan, i)


## 도시가 차지한 구역의 수
static func town_size(plan: Region, t: Dictionary) -> int:
	var n := 0
	var r := int(t["r"]) + 1
	for y in range(int(t["y"]) - r, int(t["y"]) + r + 1):
		for x in range(int(t["x"]) - r, int(t["x"]) + r + 1):
			if Vector2(x - int(t["x"]), y - int(t["y"])).length() <= int(t["r"]) + 0.6 and plan.kind_at(Vector2i(x, y)) != Region.WILD:
				n += 1
	return n


static func _free(plan: Region, k: Vector2i) -> bool:
	return plan.kind_at(k) == Region.WILD and not (plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.burrows.has(k) or plan.is_wet(k))


static func _seat(plan: Region, town: int) -> void:
	var t: Dictionary = plan.towns[town]
	var want := town_size(plan, t) / 4.0
	var deep := 13 if want > 200.0 else clampi(roundi(sqrt(want / 1.9)), 6, 8)
	var full_long := maxi(10, roundi(want / deep))
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	# 빈 구역의 누적 합: 네모 하나가 다 비었는지 한 번에 알 수 있어요
	var span := r + 20 + maxi(deep, full_long)
	var o := c - Vector2i(span, span)
	var n := span * 2 + 2
	var sum := PackedInt32Array()
	sum.resize((n + 1) * (n + 1))
	for y in n:
		var row := 0
		for x in n:
			var k := o + Vector2i(x, y)
			if k.x < 3 or k.y < 3 or k.x >= Region.SW - 3 or k.y >= Region.SH - 3 or plan.roads_at(k) != 0 or Vector2(k - plan.start_key).length() < 4.0 or not _free(plan, k):
				row += 1
			sum[(y + 1) * (n + 1) + x + 1] = sum[y * (n + 1) + x + 1] + row
	var full := func(q: Rect2i) -> bool:
		var a := q.position - o
		var b := q.end - o
		if a.x < 0 or a.y < 0 or b.x > n or b.y > n:
			return true
		return sum[b.y * (n + 1) + b.x] - sum[a.y * (n + 1) + b.x] - sum[b.y * (n + 1) + a.x] + sum[a.y * (n + 1) + a.x] > 0
	var best := INF
	var pick := {}
	for less: int in [0, 1, 2, 4, 6, 8]:            # 자리가 모자라면 활주로를 조금씩 줄여요
		if not pick.is_empty():
			break
		var long := full_long - less
		for face in 4:
			for gap in range(0, 19):
				for off in range(-r, r + 1):
					var size := Vector2i(long, deep) if face % 2 == 0 else Vector2i(deep, long)
					var at := Vector2i.ZERO
					match face:
						0: at = Vector2i(c.x - long / 2 + off, c.y + r + gap)
						1: at = Vector2i(c.x + r + gap, c.y - long / 2 + off)
						2: at = Vector2i(c.x - long / 2 + off, c.y - r - gap - deep + 1)
						3: at = Vector2i(c.x - r - gap - deep + 1, c.y - long / 2 + off)
					var score := gap + absf(off) * 0.3
					if score >= best or full.call(Rect2i(at, size)):
						continue
					var one := {"kind": "port", "at": at, "size": size, "long": long, "deep": deep, "face": face, "town": town, "name": t["name"], "rows": ROWS[deep]}
					var wide := maxi(5, roundi(long * 0.5))
					one["t0"] = (long - wide) / 2
					one["t1"] = one["t0"] + wide
					one["mid"] = (one["t0"] + one["t1"]) / 2
					var way := _way(plan, one, t)
					if way.is_empty() or score + way.size() * 0.6 >= best:
						continue
					best = score + way.size() * 0.6
					one["way"] = way
					pick = one
	if pick.is_empty():
		push_warning("공항 자리가 없어요: %s" % t["name"])
		return
	pick["look"] = posmod(hash([plan.seed, t["name"], "airport"]), 4)
	plan.airports.append(pick)
	for y in pick["size"].y:
		for x in pick["size"].x:
			var k: Vector2i = pick["at"] + Vector2i(x, y)
			plan.ports[k] = pick
			plan.places[k] = "air_" + String(pick["rows"][_row(pick, k)])
	for e: Array in pick["way"]:
		plan.roads[e[0].y * Region.SW + e[0].x] |= int(e[1])


## 구역이 도시 쪽에서 몇째 줄인지
static func _row(one: Dictionary, k: Vector2i) -> int:
	var d: Vector2i = k - one["at"]
	return [d.y, d.x, one["size"].y - 1 - d.y, one["size"].x - 1 - d.x][one["face"]]


## 공항 앞을 지나는 길과, 거기서 도시까지 곧게 이어지는 길: [구역, 길이 난 변]의 목록. 못 이으면 빈 목록
static func _way(plan: Region, one: Dictionary, t: Dictionary) -> Array:
	var out: Array = []
	var at: Vector2i = one["at"]
	var size: Vector2i = one["size"]
	var face: int = one["face"]
	var side := 2 if face % 2 == 0 else 1
	var along := Vector2i.RIGHT if side == 2 else Vector2i.DOWN
	var from: Vector2i = [at, at, at + Vector2i(0, size.y), at + Vector2i(size.x, 0)][face]
	for i in int(one["long"]):
		var k := from + along * i
		if face >= 2 and not _free(plan, k):
			return []                    # 이쪽에서는 길이 공항 바로 바깥 구역에 놓여요
		out.append([k, side])
	var step: Vector2i = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT][face]
	var k := from + along * int(one["mid"])
	if face < 2:
		k += step
	for i in 22:
		var beside := k - along
		if plan.kind_at(k) != Region.WILD or plan.kind_at(beside) != Region.WILD:
			return out if Vector2(k.x - int(t["x"]), k.y - int(t["y"])).length() <= int(t["r"]) + 2.5 else []
		if not _free(plan, k):
			return []
		out.append([k, 3 - side])
		k += step
	return []


static func title(one: Dictionary) -> String:
	if Grand.has(one["kind"]):
		return Grand.title(one)
	if one["kind"] != "port":
		return one["name"]
	return "%s 국제공항" % one["name"]


# ---------------------------------------------------------------- 도면을 돌리기

## 도면의 점 → 지도의 점 (칸)
static func spot(one: Dictionary, u: float, v: float) -> Vector2:
	var o := Vector2(one["at"]) * 64.0
	var far := Vector2(one["size"]) * 64.0
	return o + ([Vector2(u, v), Vector2(v, u), Vector2(u, far.y - v), Vector2(far.x - v, u)][one["face"]] as Vector2)


static func area(one: Dictionary, r: Rect2i) -> Rect2i:
	var a := spot(one, r.position.x, r.position.y)
	var b := spot(one, r.end.x, r.end.y)
	return Rect2i(Vector2i(a.min(b)), Vector2i((a - b).abs()))


## 지도의 칸 → 도면의 칸
static func local(one: Dictionary, c: Vector2i) -> Vector2i:
	var d: Vector2i = c - one["at"] * 64
	return [d, Vector2i(d.y, d.x), Vector2i(d.x, one["size"].y * 64 - 1 - d.y), Vector2i(d.y, one["size"].x * 64 - 1 - d.x)][one["face"]]


## 도면의 방향 → 지도의 방향
static func turn(one: Dictionary, d: Vector2) -> Vector2:
	return [d, Vector2(d.y, d.x), Vector2(d.x, -d.y), Vector2(-d.y, d.x)][one["face"]]


## 네 방향의 번호: 0 +x, 1 +y, 2 -x, 3 -y
static func quarter(d: Vector2) -> int:
	return posmod(roundi(d.angle() / (PI * 0.5)), 4)


# ---------------------------------------------------------------- 도면

static func surf(one: Dictionary, u: int, v: int) -> int:
	if Grand.has(one["kind"]):
		return Grand.surf(one, u, v)
	if one["kind"] in ["quay", "navy"]:
		return Harbor.surf(one, u, v)
	var end := int(one["long"]) * 64
	var w := v & 63
	var su := u >> 6
	var lu := u & 63
	var t0: int = one["t0"]
	var t1: int = one["t1"]
	var row := v >> 6
	var link := lu >= 22 and lu < 42 and (su % 3 == 1 or su == 0 or su == int(one["long"]) - 1) and u > 24 and u < end - 24
	match String(one["rows"][row]):
		"camp":
			return Garrison.surf(one, u, v)
		"land":
			if v < 4:
				return ROAD
			if su == int(one["mid"]):
				if lu >= 21 and lu < 43:
					return GRASS if lu >= 29 and lu < 35 and w > 5 and w < 58 else ROAD
				if lu >= 17 and lu < 47:
					return KERB
				return GRASS
			var use := lot(one, su, row)
			if lu >= 29 and lu < 35 and (w < 8 or w > 55) and use != "green":
				return ROAD
			if lu < 4 or lu > 59 or w < 7 or w > 56:
				return GRASS
			return {"cars": LOT, "green": GRASS}.get(use, KERB)
		"term":
			if w < 2:
				return ROAD if lu >= 21 and lu < 43 and su == int(one["mid"]) or lu >= 29 and lu < 35 else GRASS
			if w < 10:
				return ROAD
			if u >= t0 * 64 and u < t1 * 64:
				if w >= FRONT and w <= BACK and u >= t0 * 64 + 2 and u < t1 * 64 - 2:
					return HALL
				return KERB if w < FRONT else APRON
			return APRON if u >= 4 and u < end - 4 and w >= 13 else GRASS
		"apron":
			return APRON if u >= 4 and u < end - 4 else GRASS
		"mid":
			return APRON if w >= 6 and u >= 24 and u < end - 24 or link else GRASS
		"taxi":
			return TAXI if link or w >= 18 and w < 40 and u >= 20 and u < end - 20 else GRASS
		"run":
			if w >= 10 and w < 54:
				if u >= 40 and u < end - 40:
					return RUNWAY
				if u >= 22 and u < end - 22:
					return TAXI
			if link and (w < 10 or row + 1 < one["rows"].size() and one["rows"][row + 1] == "taxi"):
				return TAXI
			return GRASS
		"edge":
			if row == one["rows"].size() - 1 and w >= 50 and w < 54 and u >= 6 and u < end - 6:
				return ROAD
	return GRASS


## 도시 쪽 구역마다의 쓰임새
static func lot(one: Dictionary, su: int, row: int) -> String:
	if row > 0 and (su == int(one["mid"]) - 1 or su == int(one["mid"]) + 1):
		return "green" if su > int(one["mid"]) else "cars"
	return ["cars", "hotel", "cars", "green", "cars", "food", "bus", "cars", "rental"][posmod(su * 5 + row * 3 + int(one["look"]), 9)]


## 활주로 쪽에서 터미널의 양옆 구역마다 서 있는 것
static func side(one: Dictionary, su: int) -> String:
	if su == int(one["t1"]):
		return "atc"
	if su == int(one["t0"]) - 1:
		return "fire"
	return ["hangar", "cargo", "hangar", "fuel"][posmod(su + int(one["look"]), 4)]


## 벽에 문이 난 자리인지
static func door(one: Dictionary, u: int, w: int) -> bool:
	var lu := u & 63
	if w == FRONT:
		return lu >= 12 and lu < 16 or lu >= 44 and lu < 48
	if w == BACK:
		return lu >= 30 and lu < 33
	return w >= 33 and w < 37


## 터미널의 모양표: 0 바깥, 1 벽, 3 지붕 있는 안, 4 처마 밑
static func form(one: Dictionary, u: int, v: int) -> int:
	if String(one["rows"][v >> 6]) != "term":
		return 0
	var w := v & 63
	var a := int(one["t0"]) * 64 + 2
	var b := int(one["t1"]) * 64 - 2
	if u < a - 2 or u >= b + 2 or w < FRONT - 4 or w > BACK + 3:
		return 0
	if u < a or u >= b or w < FRONT or w > BACK:
		return 4
	if u == a or u == b - 1 or w == FRONT or w == BACK:
		return 3 if door(one, u, w) else 1
	return 3


static var _made := {}
static var _lock := Mutex.new()


static func _name(one: Dictionary) -> String:
	return "%s:%s:%d:%d" % [one["at"], one["size"], one["face"], one["look"]]


static func mask(one: Dictionary, key: Vector2i) -> PackedByteArray:
	if Grand.has(one["kind"]):
		return Grand.sheet(one, key)["mask"]
	var name := "%s:%s" % [_name(one), key]
	_lock.lock()
	if not _made.has(name):
		if _made.size() > 120:
			_made.clear()
		var out := PackedByteArray()
		out.resize(4096)
		for i in 4096:
			var p := local(one, key * 64 + Vector2i(i & 63, i >> 6))
			out[i] = form(one, p.x, p.y)
		_made[name] = out
	var got: PackedByteArray = _made[name]
	_lock.unlock()
	return got


static func mask_at(world: WorldMap, cell: Vector2i) -> int:
	if world.plan == null or cell.y < 0:
		return 0
	var one: Dictionary = world.plan.ports.get(Vector2i(cell.x >> 6, cell.y >> 6), {})
	if one.is_empty():
		return 0
	if Grand.has(one["kind"]):
		return Grand.mask_at(one, cell)
	var p := local(one, cell)
	return form(one, p.x, p.y)


# ---------------------------------------------------------------- 여객기와 탑승교

static var _pieces := {}


## 공항 하나에 선 큰 것들: {"id", "c"(지도에서의 가운데), "solid"(막힌 칸들), "looks": [[그림, 줄마다의 앞뒤, 첫 줄]]}
static func pieces(one: Dictionary) -> Array:
	if Grand.has(one["kind"]):
		return []
	var name := _name(one)
	_lock.lock()
	if not _pieces.has(name):
		if _pieces.size() > 24:
			_pieces.clear()
		_pieces[name] = _set_out(one)
	var got: Array = _pieces[name]
	_lock.unlock()
	return got


static func _set_out(one: Dictionary) -> Array:
	if one["kind"] in ["quay", "navy"]:
		return Harbor.pieces(one)
	if one["kind"] == "camp":
		return Garrison.pieces(one)
	var out: Array = []
	var rows: Array = one["rows"]
	var term := rows.find("term") * 64
	var a := int(one["t0"]) * 64
	var b := int(one["t1"]) * 64
	var mark := "linera"
	var nose := quarter(turn(one, Vector2(0, -1)))
	var jet := func(id: String, u: float, v: float, way: int) -> void:
		if id == "cargojet":
			way &= 1
		out.append(_piece(one, "%s%d" % [id, way], spot(one, u, v)))
	var gates := (b - a - 24) / PITCH
	var from := a + 12 + ((b - a - 24) - gates * PITCH) / 2 + PITCH / 2
	for i in gates:
		var u := from + i * PITCH
		var h := posmod(hash([name_of(one), i]), 100)
		mark = "linera" if h % 5 < 3 else "linerb"
		if h < 74:
			jet.call(mark, u, term + 76.1, nose)
		out.append(_piece(one, "bridge%d" % quarter(turn(one, Vector2(0, 1))), spot(one, u + 4.0 * [1, -1, -1, 1][one["face"]], term + 61.5)))
	# 끝내 못 뜬 비행기들: 유도로에 줄지어 서 있어요
	var taxi := rows.find("taxi") * 64
	var queue: int = [3, 1, 4, 2][one["look"]]
	var forth := quarter(turn(one, Vector2(1, 0)))
	for i in queue:
		jet.call("linerb" if i % 2 else "linera", int(one["long"]) * 64 - 120 - i * 52, taxi + 29, forth)
	# 화물기: 터미널 옆 화물 창고 앞과 가운데 화물 구역 앞
	for su in int(one["long"]):
		if (su < int(one["t0"]) - 1 or su > int(one["t1"])) and side(one, su) == "cargo":
			jet.call("cargojet", su * 64 + 32, term + 64 + 28, nose)
		if rows.has("mid") and su % 3 != 1 and su > 0 and su < int(one["long"]) - 1:
			if su % 3 == 2:
				jet.call("cargojet", su * 64 + 32, rows.find("mid") * 64 + 64 + 24, nose)
			else:
				jet.call("linera" if su % 2 else "linerb", su * 64 + 32, rows.find("mid") * 64 + 64 + 24, nose)
	if int(one["look"]) != 1:            # 활주로를 벗어나 두 동강 난 비행기
		out.append(_piece(one, "jetwreck", spot(one, int(one["long"]) * 64 * 0.36, rows.find("edge") * 64 + 24)))
	return out


static func name_of(one: Dictionary) -> String:
	return "%s%s" % [one["at"], one["look"]]


static func _piece(one: Dictionary, id: String, c: Vector2) -> Dictionary:
	c = c.round() if not id.begins_with("bridge") else c
	var solid: Array[Vector2i] = []
	var body := {}
	var wing := {}
	var way := 0.0 if id == "jetwreck" else int(id.right(1)) * PI * 0.5
	var near: float = [1.0, -1.0, -1.0, 1.0][int(id.right(1))] if id != "jetwreck" else 0.0
	var note := func(to: Dictionary, k: Vector2i) -> void: to[k.x - k.y] = maxi(int(to.get(k.x - k.y, -999999)), k.x + k.y)
	for y in range(-19, 20):
		for x in range(-19, 20):
			var k := Vector2i(c.floor()) + Vector2i(x, y)
			var p := (Vector2(k) + Vector2(0.5, 0.5) - c).rotated(-way)
			if id.begins_with("bridge"):
				if absf(p.x) < 5.6 and absf(p.y) < 1.7:
					note.call(body, k)
				if Vector2(p.x + 4.2, p.y).length() < 0.72 or p.x > 1.7 and p.x < 3.1 and absf(p.y) < 2.0:
					solid.append(k)
			elif id == "jetwreck":
				var f := (p - Vector2(4.0, 3.0)).rotated(-0.42)
				var g := (p - Vector2(-1.5, -4.0)).rotated(0.12)
				if f.x > -0.4 and f.x < 17.0 and absf(f.y) < 2.0 or g.x > -13.0 and g.x < 1.2 and absf(g.y) < 2.0 or g.x > -1.2 and g.x < 4.6 and absf(g.y + 5.9) < 1.1:
					note.call(body, k)
					solid.append(k)
			else:
				var s := p.y * near
				if p.x > -11.0 and p.x < 16.4 and absf(p.y) < 1.8:
					note.call(body, k)
					solid.append(k)
				elif p.x > -1.2 and p.x < 4.5 and absf(absf(p.y) - 5.9) < 1.05:
					solid.append(k)
					if s > 0.0:
						note.call(wing, k)
				var lead := 1.5 - 0.474 * (s - 1.2)
				if s > 1.6 and s < 17.2 and p.x < lead + 1.6 and p.x > lead - 5.2 + s * 0.14:
					note.call(wing, k)
	var out := {"id": id, "c": c, "solid": solid, "looks": [["m_%s_0/0" % id, body]]}
	if not wing.is_empty():
		out["looks"].append(["m_%sw_0/0" % id, wing])
	return out


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, plan: Region) -> void:
	var one: Dictionary = plan.ports[s.key]
	if Grand.has(one["kind"]):
		Grand.lay(s, rng, one, plan)
		return
	var form_of := mask(one, s.key)
	var runs := {}
	for i in 4096:
		var c := Vector2i(s.ox + (i & 63), s.oy + (i >> 6))
		var p := local(one, c)
		var what := surf(one, p.x, p.y)
		s.tiles[i] = "," if what == GRASS else ("~" if what == Harbor.WATER else ".")
		if form_of[i] == 1:
			s.set_tile(c, "J")
			s.things[c] = {"id": "airwall", "rot": 0, "under": ".", "low": true}
		if what != GRASS and what != Harbor.WATER:                # 같은 바닥이 이어진 만큼을 한 번에 칠해요
			var paint := Sector.WALK if what == KERB else Sector.ASPHALT
			var was: Array = runs.get(0, [])
			if not was.is_empty() and was[1] == paint and was[0].end == Vector2i(c.x, c.y + 1):
				was[0].size.x += 1
				s._paint[-1][0] = was[0]
			else:
				runs[0] = [Rect2i(c, Vector2i.ONE), paint]
				s._paint.append([Rect2i(c, Vector2i.ONE), paint])
	for e: Dictionary in pieces(one):
		if Rect2(s.ox - 20, s.oy - 20, 104, 104).has_point(e["c"]) or e.has("rect") and (e["rect"] as Rect2i).intersects(Rect2i(s.ox, s.oy, 64, 64)):
			for c: Vector2i in e["solid"]:
				if s.has(c) and s.tile_at(c) != "J":
					var under := s.tile_at(c)
					s.set_tile(c, "J")
					s.things[c] = {"id": e.get("as", "airjet"), "rot": 0, "under": under if under in [",", "~"] else ".", "low": true}
	if one["kind"] in ["quay", "navy"]:
		Harbor.lay(s, rng, one)
		return
	if one["kind"] == "camp":
		Garrison.lay(s, rng, one)
		return
	_fences(s, one)
	var mid := local(one, Vector2i(s.ox + 32, s.oy + 32))
	var su := mid.x >> 6
	var row := mid.y >> 6
	var o := Vector2i(su, row) * 64
	match String(one["rows"][row]):
		"land": _landside(s, rng, one, su, row, o)
		"term":
			if su >= int(one["t0"]) and su < int(one["t1"]):
				_terminal(s, rng, one, su, o)
			else:
				_beside(s, rng, one, su, o)
		"apron": _apron(s, rng, one, su, row, o)
		"taxi", "run", "edge": _field(s, rng, one, su, row, o)
		"mid": _midfield(s, rng, one, su, o)


static func _strip(s: Sector, one: Dictionary, r: Rect2i, t: String) -> void:
	var w := area(one, r).intersection(Rect2i(s.ox, s.oy, 64, 64))
	for y in range(w.position.y, w.end.y):
		for x in range(w.position.x, w.end.x):
			if not s.things.has(Vector2i(x, y)):
				s.set_tile(Vector2i(x, y), t)


## 비행장 울타리: 터미널 옆으로 해서 세 면을 둘러요. 군데군데 누군가 넘어뜨린 틈이 있어요
static func _fences(s: Sector, one: Dictionary) -> void:
	var end := int(one["long"]) * 64
	var term: int = one["rows"].find("term") * 64 + 11
	var last := int(one["deep"]) * 64 - 5
	var a := int(one["t0"]) * 64
	var b := int(one["t1"]) * 64
	for r: Rect2i in [Rect2i(2, term, 1, last - term), Rect2i(end - 3, term, 1, last - term), Rect2i(2, last, end - 4, 1), Rect2i(2, term, a - 2, 1), Rect2i(b, term, end - b - 2, 1)]:
		_strip(s, one, r, "F")
	for su in int(one["long"]):
		var gap := posmod(hash([name_of(one), su, "gap"]), 40) + 10
		_strip(s, one, Rect2i(su * 64 + gap, last, 3 if su % 2 else 0, 1), ",")
		if su < int(one["t0"]) or su >= int(one["t1"]):
			_strip(s, one, Rect2i(su * 64 + 28, term, 8, 1), ".")      # 차가 드나드는 문


## 도면의 네모에 물건 하나. 네모의 모양을 보고 어느 쪽으로 놓을지 정해요
static func _put(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	var size := Plants.span(id, 0)
	var long_u := size.x >= size.y
	return _put_as(s, one, id, u, v, size if long_u else Vector2i(size.y, size.x))


## du × dv 칸으로 놓아요 (도면에서 잰 크기)
static func _put_as(s: Sector, one: Dictionary, id: String, u: int, v: int, d: Vector2i) -> bool:
	var r := area(one, Rect2i(u, v, d.x, d.y))
	if not s.has(r.position) or not s.has(r.end - Vector2i.ONE):
		return false
	var lay_no := 0 if Plants.span(id, 0) == r.size else 1
	return Plants.span(id, lay_no) == r.size and Plants.put(s, r.position, id, lay_no)


static func _drop(s: Sector, one: Dictionary, id: String, u: int, v: int, more := {}) -> void:
	var c := area(one, Rect2i(u, v, 1, 1)).position
	if not s.has(c) or not s.is_open(c) or s.things.has(c):
		return
	if Traces.THINGS[id].has("big"):
		var size := Traces.span(id, int(one["face"]) % 2)
		if s.has(c + size - Vector2i.ONE):
			Traces.put_big(s, c, id, int(one["face"]) % 2)
	else:
		Traces.put(s, c, id, int(one["face"]) % 2, more)


static func _pile(s: Sector, one: Dictionary, u: int, v: int, items: Dictionary, bag := true) -> void:
	var c := area(one, Rect2i(u, v, 1, 1)).position
	if s.has(c) and s.is_open(c) and not s.things.has(c):
		Traces.pile(s, c, items, bag)


static func _foe(s: Sector, one: Dictionary, u: int, v: int, kind: String) -> void:
	var c := area(one, Rect2i(u, v, 1, 1)).position
	if s.has(c) and s.is_open(c) and not s.things.has(c):
		Traces.foe(s, c, kind)


static func _build(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, type: String, floors: int) -> void:
	Buildings.build(s, rng, area(one, r), type, floors)


## d = 도면에서 앞머리가 보는 쪽
static func _car(s: Sector, rng: RandomNumberGenerator, one: Dictionary, type: String, u: float, v: float, d: Vector2, wreck: float) -> void:
	var c := Vector2i(spot(one, u + 0.5, v + 0.5).floor())
	if type == "any":
		type = s._pick_car(rng, "home")      # 들판에 버려진 차가 아니라 여행객들의 차
	if s.has(c - Vector2i(4, 4)) and s.has(c + Vector2i(4, 4)):
		s._add_vehicle(rng, type, c, turn(one, d).angle(), wreck)


const BAGS: Array[Dictionary] = [{"food": 2, "water": 1}, {"bandage": 2}, {"soju": 2}, {"battery": 2}, {"water": 2}, {"can": 2}, {"food": 1, "candle": 1}]
const NOTES_HALL: Array[String] = [
	"탑승권\n\n좌석 14A, 창가.\n탑승 시각 옆에 볼펜으로 적혀 있다.\n지연. 지연. 지연. 창가면 뭐 하나.",
	"항공사 직원의 근무 일지\n\n마지막 편은 정원의 두 배를 태웠다.\n조종사가 물었다. 어디로 갑니까.\n아무도 목적지를 정하지 않았다는 걸 그때 알았다.",
	"안내 방송 원고\n\n모든 항공편이 결항되었습니다.\n승객 여러분께서는 게이트에서 떨어져 주시기 바랍니다.\n\n아래에 다른 글씨로 적혀 있다. 출구에서도 떨어져.",
	"여권 사이에 끼워진 쪽지\n\n먼저 가 있을게. 도착하면 전화할게.\n\n전화번호는 이 도시의 번호다.",
	"보안 검색대에 붙은 종이\n\n열이 나는 사람은 오른쪽 줄.\n\n오른쪽 줄에는 신발이 아주 많이 남아 있다.",
	"아이가 그린 비행기\n\n날개가 넷이고 창문마다 얼굴이 있다.\n뒤집으면 이렇게 적혀 있다.\n우리 가족 자리, 아직 비어 있음.",
]
const NOTES_FIELD: Array[String] = [
	"관제사의 메모\n\n06:10 이륙 요청 넷. 허가 넷.\n06:14 착륙 요청 하나. 응답하지 않음.\n06:15 활주로 끝에 연기.\n06:20 이제 아무도 묻지 않고 뜬다.",
	"정비사의 장갑 속 쪽지\n\n남은 경비행기 한 대는 멀쩡하다.\n기름만 있으면 뜬다.\n뜨고 나면 내릴 데가 있을까. 활주로는 여기뿐인데.",
	"조종사 수첩의 마지막 장\n\n유도로에서 여섯 시간째.\n앞 비행기도 앞 비행기를 기다린다.\n맨 앞에는 아무도 없다고 한다.",
]


static func _note(s: Sector, one: Dictionary, u: int, v: int, texts: Array[String], salt: int) -> void:
	_drop(s, one, "note", u, v, {"text": texts[posmod(hash([name_of(one), salt]), texts.size())]})


# ---- 도시 쪽

static func _landside(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	if su == int(one["mid"]):
		for i in 5:
			_put_as(s, one, "airplanter", u + 31, v + 9 + i * 10, Vector2i(2, 4))
		for i in 4:
			for e: Array in [[25, Vector2(0, 1)], [39, Vector2(0, -1)]]:
				if rng.randf() < 0.75:
					_car(s, rng, one, ["taxi", "car", "suv", "bus", "van", "police"][rng.randi_range(0, 5)], u + e[0], v + 9 + i * 14, e[1], 0.55)
		_trees(s, rng, one, Rect2i(u + 2, v + 7, 12, 50), 0.07)
		_trees(s, rng, one, Rect2i(u + 50, v + 7, 12, 50), 0.07)
		return
	match lot(one, su, row):
		"green":
			_trees(s, rng, one, Rect2i(u + 4, v + 8, 56, 48), 0.09)
		"hotel":
			_build(s, rng, one, Rect2i(u + 10, v + 14, 42, 22), "hotel", 7 + su % 4)
			for i in 6:
				_car(s, rng, one, "any" if i % 3 else "taxi", u + 12 + i * 7, v + 46, Vector2(0, 1), 0.5)
		"food":
			_build(s, rng, one, Rect2i(u + 8, v + 12, 20, 16), "restaurant", 1)
			_build(s, rng, one, Rect2i(u + 36, v + 12, 18, 14), "convenience", 1)
			_build(s, rng, one, Rect2i(u + 8, v + 38, 16, 14), "cafe", 1)
			for i in 4:
				_car(s, rng, one, "any", u + 32 + i * 6, v + 44, Vector2(0, 1), 0.5)
		"rental":
			_build(s, rng, one, Rect2i(u + 8, v + 10, 24, 14), "office", 2)
			_build(s, rng, one, Rect2i(u + 40, v + 10, 18, 16), "garage", 1)
			for i in 14:
				_car(s, rng, one, ["compact", "car", "suv", "sports"][i % 4], u + 9 + (i % 7) * 7, v + (36 if i < 7 else 48), Vector2(0, 1), 0.3)
		"bus":
			for i in 5:
				_car(s, rng, one, "bus", u + 12 + i * 9, v + 22, Vector2(0, 1), 0.5)
			for i in 4:
				_put_as(s, one, "gateseat", u + 9 + i * 12, v + 42, Vector2i(6, 2))
			for i in 5:
				_drop(s, one, "luggage", u + rng.randi_range(8, 54), v + rng.randi_range(34, 50))
		_:
			for line in 4:
				for i in 13:
					if rng.randf() < 0.44:
						_car(s, rng, one, "any" if i % 4 else ["suv", "van", "compact", "camper"][rng.randi_range(0, 3)], u + 7 + i * 4, v + 11 + line * 12, Vector2(0, 1), 0.55)
	for i in 3:
		if rng.randf() < 0.6:
			_drop(s, one, ["luggage", "trash", "trolley"][rng.randi_range(0, 2)], u + rng.randi_range(6, 57), v + rng.randi_range(8, 55))


static func _trees(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, ratio: float) -> void:
	var here := area(one, r).intersection(Rect2i(s.ox, s.oy, 64, 64))      # 여러 구역에 걸친 것은 이 구역의 몫만
	if here.has_area():
		Places._trees(s, rng, here, ratio)


# ---- 터미널 안

static func _terminal(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	var n := su - int(one["t0"])
	var many := int(one["t1"]) - int(one["t0"])
	var ends := 2 if many > 8 else 1
	# 터미널 앞 도로에 엉킨 차들
	for i in 4:
		if rng.randf() < 0.7:
			_car(s, rng, one, ["taxi", "bus", "car", "van", "ambulance", "taxi"][rng.randi_range(0, 5)], u + 7 + i * 15, v + (4 if i % 2 else 8), Vector2(1, 0), 0.6)
	if n < ends or n >= many - ends:
		# 도착층: 수하물 찾는 곳
		for e: Array in [[8, 21], [36, 21], [8, 34], [36, 34]]:
			_put_as(s, one, "bagbelt", u + e[0], v + e[1], Vector2i(11, 6))
		_put_as(s, one, "gatedesk", u + 24, v + 18, Vector2i(4, 2))
		for e: Array in [[7, 46], [15, 46], [38, 46], [48, 46]]:
			_put_as(s, one, "gateseat", u + e[0], v + e[1], Vector2i(6, 2))
		_put_as(s, one, "airplanter", u + 26, v + 28, Vector2i(4, 2))
		_put_as(s, one, "flightboard", u + 26, v + 46, Vector2i(8, 1))
		for i in 9:
			_pile(s, one, u + rng.randi_range(6, 56), v + rng.randi_range(18, 50), BAGS[rng.randi_range(0, BAGS.size() - 1)])
		for i in 8:
			_drop(s, one, "luggage", u + rng.randi_range(6, 56), v + rng.randi_range(18, 50))
	else:
		# 출발층: 섬처럼 선 체크인 창구 → 보안 검색대 → 탑승구 앞 의자들
		for e: int in [5, 21, 39, 53]:
			_put_as(s, one, "checkin", u + e, v + 19, Vector2i(4, 12))
		if n == many / 2:
			_put(s, one, "paperplanes", u + 30, v + 20)
		else:
			_put_as(s, one, "flightboard", u + 28, v + 18, Vector2i(8, 1))
			_put_as(s, one, "selfkiosk", u + 30, v + 25, Vector2i(4, 1))
		for e: int in [12, 47]:
			_put_as(s, one, "queue", u + e, v + 23, Vector2i(3, 6))
		for i in 7:
			if i != 3:
				_put_as(s, one, "xray", u + 5 + i * 8, v + 34, Vector2i(4, 6))
		for e: Array in [[5, 43], [5, 47], [5, 51], [13, 43], [13, 47], [47, 47], [47, 51], [55, 47], [55, 51]]:
			_put_as(s, one, "gateseat", u + e[0], v + e[1], Vector2i(6, 2))
		_put_as(s, one, "gatedesk", u + 24, v + 51, Vector2i(4, 2))
		if _put_as(s, one, "dutyfree", u + 36, v + 43, Vector2i(7, 3)):
			_pile(s, one, u + 38, v + 47, {"soju": 3, "food": 3}, false)
			_pile(s, one, u + 41, v + 42, {"food": 4, "water": 2}, false)
		_put_as(s, one, "airplanter", u + 14, v + 51, Vector2i(4, 2))
		for i in 5:
			_pile(s, one, u + rng.randi_range(5, 57), v + rng.randi_range(17, 53), BAGS[rng.randi_range(0, BAGS.size() - 1)])
		for i in 9:
			_drop(s, one, ["luggage", "luggage", "trash", "stroller"][rng.randi_range(0, 3)], u + rng.randi_range(5, 57), v + rng.randi_range(17, 53))
	for i in 2:
		_note(s, one, u + rng.randi_range(18, 44), v + rng.randi_range(40, 53), NOTES_HALL, n * 2 + i)
	for i in 14:
		_foe(s, one, u + rng.randi_range(4, 59), v + rng.randi_range(16, 53), "walker~" if rng.randf() < 0.6 else "walker")
	for i in 4:
		_drop(s, one, "blood", u + rng.randi_range(5, 57), v + rng.randi_range(17, 53), {"n": rng.randi_range(0, 3)})


# ---- 터미널 옆: 격납고, 화물 창고, 소방대, 관제탑

static func _beside(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	match side(one, su):
		"atc":
			_put(s, one, "atc", u + 26, v + 30)
			_build(s, rng, one, Rect2i(u + 38, v + 20, 20, 14), "tower", 2)
			_build(s, rng, one, Rect2i(u + 6, v + 20, 16, 12), "office", 3)
			_note(s, one, u + 30, v + 42, NOTES_FIELD, 0)
			_car(s, rng, one, "van", u + 14, v + 44, Vector2(1, 0), 0.4)
			_car(s, rng, one, "helicopter", u + 48, v + 50, Vector2(1, 0), 0.0)
		"fire":
			_build(s, rng, one, Rect2i(u + 12, v + 18, 38, 20), "firehouse", 2)
			for i in 3:
				_car(s, rng, one, "firetruck", u + 18 + i * 11, v + 47, Vector2(0, 1), 0.35)
			_car(s, rng, one, "ambulance", u + 54, v + 47, Vector2(0, 1), 0.3)
		"cargo":
			_build(s, rng, one, Rect2i(u + 6, v + 17, 52, 26), "depot", 1)
			for i in 6:
				_put_as(s, one, "airboxes", u + 7 + i * 9, v + 48 + (i % 2) * 5, Vector2i(4, 3))
			_put_as(s, one, "bagtrain", u + 24, v + 58, Vector2i(10, 2))
		"fuel":
			for e: Array in [[8, 22], [24, 22], [40, 22], [8, 30], [40, 30]]:
				_put_as(s, one, "fueltruck", u + e[0], v + e[1], Vector2i(8, 2))
			for i in 8:
				_drop(s, one, "barrel", u + 10 + i * 5, v + 42)
			for i in 3:
				_pile(s, one, u + 12 + i * 12, v + 45, {"fuel": 2}, false)
			_build(s, rng, one, Rect2i(u + 40, v + 46, 16, 11), "garage", 1)
		_:
			_build(s, rng, one, Rect2i(u + 8, v + 17, 48, 28), "hangar", 1)
			_car(s, rng, one, "plane", u + 32, v + 54, Vector2(0, 1), 0.0)      # 아직 멀쩡한 경비행기
			_note(s, one, u + 26, v + 50, NOTES_FIELD, 1)
			_pile(s, one, u + 40, v + 50, {"fuel": 1, "part": 2}, false)


# ---- 주기장

static func _apron(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	var kit: Array = [["bagtrain", 10, 2], ["fueltruck", 8, 2], ["beltloader", 5, 2], ["airstairs", 6, 2], ["airboxes", 4, 3], ["bagtrain", 10, 2]]
	var near: Array = pieces(one).filter(func(p: Dictionary) -> bool: return not String(p["id"]).begins_with("bridge")).map(func(p: Dictionary) -> Vector2i: return local(one, Vector2i(p["c"].floor())))
	for i in 11:
		var e: Array = kit[rng.randi_range(0, kit.size() - 1)]
		var at := Vector2i(u + rng.randi_range(5, 50), v + rng.randi_range(2, 36))
		if e[0] in ["airstairs", "fueltruck"] and near.any(func(p: Vector2i) -> bool: return absi(p.x - at.x - 3) < 24 and absi(p.y - at.y) < 22):
			continue                     # 날개보다 높은 것은 날개 밑에 못 들어가요
		if rng.randf() < 0.5:
			_put_as(s, one, e[0], at.x, at.y, Vector2i(e[1], e[2]))
		else:
			_put_as(s, one, e[0], at.x, at.y, Vector2i(e[2], e[1]))
	var look: int = one["look"]
	if row == one["rows"].find("apron") and su == int(one["mid"]) - 1 and look % 2 == 0:
		_quarantine(s, rng, one, u, v)
	elif su == int(one["mid"]) and look != 2:
		_last_flight(s, rng, one, u, v)
	else:
		for i in 2:
			_car(s, rng, one, ["bus", "van", "police", "truck", "pickup"][rng.randi_range(0, 4)], u + rng.randi_range(8, 55), v + rng.randi_range(38, 56), Vector2.from_angle(rng.randf() * TAU), 0.6)
	for i in 5:
		_drop(s, one, ["luggage", "trash", "blood"][rng.randi_range(0, 2)], u + rng.randi_range(5, 58), v + rng.randi_range(2, 60))
	for i in 5:
		_foe(s, one, u + rng.randi_range(5, 58), v + rng.randi_range(2, 60), "walker~" if rng.randf() < 0.3 else "walker")


## 열나는 사람들을 따로 두던 천막들
static func _quarantine(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	for i in 10:
		_drop(s, one, "btent" if i % 3 else "tent", u + 8 + (i % 5) * 10, v + 36 + (i / 5) * 9)
	for i in 12:
		_drop(s, one, "bodybag", u + 8 + i * 4, v + 57)
	for e: Array in [["genset", 6, 34], ["lightpost", 30, 34], ["lightpost", 56, 34], ["table", 28, 54], ["table", 29, 54], ["bucket", 34, 54]]:
		_drop(s, one, e[0], u + e[1], v + e[2])
	_drop(s, one, "board", u + 32, v + 55, {"text": "격리 구역 안내\n\n열이 내리면 탑승 순서를 드립니다.\n순서표는 1번부터 412번까지.\n\n부른 번호에 줄을 그어 놓았다. 7번까지."})
	for i in 5:
		_pile(s, one, u + rng.randi_range(8, 55), v + rng.randi_range(34, 56), Stadium._relief(rng))


## 마지막 비행기로 몰려든 사람들
static func _last_flight(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	for i in 3:
		_car(s, rng, one, ["bus", "armytruck", "jeep"][i], u + 12 + i * 18, v + 52, Vector2(1, 0.2 * (i - 1)), 0.5)
	for i in 34:
		var at := Vector2i(u + rng.randi_range(6, 57), v + rng.randi_range(30, 48))
		var pick := rng.randf()
		if pick < 0.45:
			_drop(s, one, ["luggage", "luggage", "stroller", "trash"][rng.randi_range(0, 3)], at.x, at.y)
		elif pick < 0.6:
			_drop(s, one, "blood", at.x, at.y, {"n": rng.randi_range(0, 3)})
		else:
			_foe(s, one, at.x, at.y, "walker" if rng.randf() < 0.6 else "walker~")
	_note(s, one, u + 30, v + 45, NOTES_HALL, 1)


# ---- 유도로와 활주로와 풀밭

static func _field(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	var last := int(one["long"]) - 1
	match String(one["rows"][row]):
		"run":
			if su == 0:
				_put_as(s, one, "ilsmast", u + 10, v + 26, Vector2i(1, 12))
			elif su == last:
				_put_as(s, one, "ilsmast", u + 53, v + 26, Vector2i(1, 12))
			if su == 1 or su == last - 1:
				_put_as(s, one, "papi", u + 46, v + 5, Vector2i(4, 1))
		"taxi":
			if su % 3 == 0:
				_put(s, one, "windsock", u + 50, v + 50)
		"edge":
			var first: bool = row == one["rows"].find("edge")
			if first and su == int(one["mid"]):
				_put(s, one, "radar", u + 30, v + 20)
				_note(s, one, u + 28, v + 28, NOTES_FIELD, 2)
			elif first and su == last - 1:
				_put(s, one, "windsock", u + 20, v + 12)
			if su % 4 == 2:
				_trees(s, rng, one, Rect2i(u + 6, v + 30, 50, 18), 0.02)
			if first and su == int(int(one["long"]) * 0.36) and int(one["look"]) != 1:
				for i in 16:
					_drop(s, one, ["luggage", "blood", "bodybag", "trash"][rng.randi_range(0, 3)], u + rng.randi_range(4, 59), v + rng.randi_range(6, 46), {"n": rng.randi_range(0, 3)})
				_car(s, rng, one, "firetruck", u + 8, v + 40, Vector2(1, -0.3), 0.8)
				_car(s, rng, one, "ambulance", u + 54, v + 42, Vector2(-1, -0.4), 0.7)
	for i in 2:
		_foe(s, one, u + rng.randi_range(5, 58), v + rng.randi_range(4, 58), "walker")


static func _midfield(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	var u := o.x
	var v := o.y
	if su == 0 or su == int(one["long"]) - 1 or su % 3 == 1:
		return
	_build(s, rng, one, Rect2i(u + 6, v + 12, 52, 28), "depot" if su % 3 == 2 else "hangar", 1)
	for i in 7:
		_put_as(s, one, "airboxes", u + 6 + i * 8, v + 45 + (i % 3) * 5, Vector2i(4, 3))
	_car(s, rng, one, "truck", u + 30, v + 58, Vector2(1, 0), 0.5)


# ---------------------------------------------------------------- 바닥 그리기

static func ground(v: IsoView, x: int, y: int, tile: String, one: Dictionary) -> bool:
	if not Art.ready():
		return false
	if Grand.has(one["kind"]):
		return Grand.ground(v, x, y, one)
	var p := local(one, Vector2i(x, y))
	var what := surf(one, p.x, p.y)
	if what in [GRASS, ROAD, KERB, LOT, Harbor.WATER] or v.world.building_at(Vector2i(x, y)) >= 0 and v._open >= 0:
		return false
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	var near := Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16)
	var blot := (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.015
	if what == HALL:
		# 윤이 나는 돌바닥. 네 칸마다 짙은 줄, 안내선은 노란 띠
		var w := p.y & 63
		var col := Color("c4c2ba") if (p.x / 4 + w / 4) % 2 else Color("bab8b0")
		if w >= 41:
			col = Color("6f8296") if (p.x + w) % 2 else Color("6a7c90")      # 탑승구 앞의 양탄자
			v._m.tiled(Art.at("floor_carpet") if Art.has("floor_carpet") else Art.at("floor_tile"), pts, near, col)
		else:
			v._m.tiled(Art.at("floor_tile"), pts, near, col)
		return true
	match what:
		Garrison.DIRT:
			v._m.tiled(Art.at("sand"), pts, near, Color("a08a66" if Garrison.zone(one, p.x >> 6, p.y >> 6) != "A" or one["fate"] != Garrison.BLAST else "5e5146").darkened(0.06 + blot * 2.0 + 0.03 * (Region._hash(x >> 2, y >> 2) % 3)))
		Harbor.PLANK:                    # 널판
			v._m.tiled(Art.at("floor_wood"), pts, near, Color("b9b2a4").darkened(0.06 * (Region._hash(y, 3) % 3)))
			v._m.line(pts[0], pts[1], Color(0, 0, 0, 0.35), 1.4)
		Harbor.BASIN:                    # 계단처럼 내려가는 벽과 젖은 바닥
			var d := Harbor.DOCK
			var rim := mini(mini(p.x - d.position.x, d.end.x - 1 - p.x), mini(p.y - d.position.y, d.end.y - 1 - p.y))
			v._m.tiled(Art.at("floor_bare"), pts, near, Color("a8a59b").darkened(0.06 + blot + 0.14 * mini(rim, 4)))
			for i in 4 if rim < 4 else 0:
				var q: Vector2i = p + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
				if mini(mini(q.x - d.position.x, d.end.x - 1 - q.x), mini(q.y - d.position.y, d.end.y - 1 - q.y)) < rim:
					v._m.line(pts[i], pts[(i + 1) % 4], Color(0.05, 0.05, 0.05, 0.6), 3.0)
		APRON:
			v._m.tiled(Art.at("floor_bare"), pts, near, Color("b3b1a8").darkened(0.03 + blot + 0.02 * (Region._hash(x >> 3, y >> 3) % 4)))
			for e: Array in [[x & 7, 0, 3], [y & 7, 0, 1]]:      # 콘크리트 판 사이의 이음매
				if e[0] == 0:
					v._m.line(pts[0], pts[e[2]], Color(0.16, 0.16, 0.15, 0.5), 1.6)
		TAXI:
			v._m.tiled(Art.at("asphalt"), pts, from, Color("c9c8c4").darkened(0.02 + blot))
		RUNWAY:
			var w := (p.y & 63) - 32
			var far := mini(p.x - 40, int(one["long"]) * 64 - 40 - p.x)
			var rub := clampf(1.0 - absf(far - 110) / 70.0, 0.0, 1.0) * clampf(1.0 - absf(absf(w + 0.5) - 3.5) / 5.0, 0.0, 1.0)      # 바퀴 자국
			v._m.tiled(Art.at("asphalt"), pts, from, Color("8f9092").darkened(0.02 + blot + rub * 0.42))
	var h := Region._hash(x, y)
	if v.world.season == 3:
		v._m.tiled(Art.at("slush"), pts, from, Color.WHITE)
	elif h % 41 == 0:
		var c := v._iso_t(x + 0.5, y + 0.5)
		v._m.line(c + Vector2(-12, 3), c + Vector2(4, -2), Color(0, 0, 0, 0.3), 1.4)
		v._m.line(c + Vector2(4, -2), c + Vector2(14, 5), Color(0, 0, 0, 0.3), 1.2)
	if v._seen_growth > 0.02:
		v._overgrow(x, y, pts, from, h, "k")
	v._draw_shadow(x, y, pts)
	return true


static var _drawn := {}                # 공항 → 구역 → [네모, 색]


## 활주로와 유도로의 줄, 주차 칸, 횡단보도. 넓은 네모로 적어 두고, 그리는 덩어리만큼 잘라서 칠해요
static func paint(v: IsoView, key: Vector2i) -> void:
	var c0 := key * IsoView.CHUNK
	if v.world.plan == null or v.world.test_map or c0.y < 0:
		return
	var sector := Vector2i(c0.x >> 6, c0.y >> 6)
	var one: Dictionary = v.world.plan.ports.get(sector, {})
	if one.is_empty():
		return
	var name := _name(one)
	if not _drawn.has(name):
		if _drawn.size() > 8:
			_drawn.clear()
		_drawn[name] = _lines(one)
	var box := Rect2(Vector2(c0), Vector2.ONE * IsoView.CHUNK)
	var worn := 0.45 if v.world.season == 3 else 1.0
	for e: Array in _drawn[name].get(sector, []):
		var r: Rect2 = e[0].intersection(box)
		if r.has_area():
			var a := r.position
			var b := r.end
			v._m.poly(PackedVector2Array([v._iso_t(a.x, a.y), v._iso_t(b.x, a.y), v._iso_t(b.x, b.y), v._iso_t(a.x, b.y)]), Color(e[1], e[1].a * worn))


const WHITE := Color(0.93, 0.93, 0.9, 0.8)
const AMBER := Color(0.92, 0.71, 0.16, 0.85)
## 일곱 획으로 쓴 숫자: 위, 왼쪽 위, 오른쪽 위, 가운데, 왼쪽 아래, 오른쪽 아래, 아래
const STROKES: Array[int] = [0b1110111, 0b0100100, 0b1011101, 0b1101101, 0b0101110, 0b1101011, 0b1111011, 0b0100101, 0b1111111, 0b1101111]


static func _lines(one: Dictionary) -> Dictionary:
	var out := {}
	var add := func(u: float, v: float, w: float, h: float, col: Color) -> void:
		var a := spot(one, u, v)
		var b := spot(one, u + w, v + h)
		var r := Rect2(a.min(b), (a - b).abs())
		for y in range(floori(r.position.y / 64.0), ceili(r.end.y / 64.0)):
			for x in range(floori(r.position.x / 64.0), ceili(r.end.x / 64.0)):
				out.get_or_add(Vector2i(x, y), []).append([r, col])
	if Grand.has(one["kind"]):
		for e: Array in Grand.book(one)["marks"]:
			add.call(e[0], e[1], e[2], e[3], e[4])
		return out
	if one["kind"] in ["quay", "navy"]:
		Harbor.lines(one, add)
		return out
	if one["kind"] == "camp":
		Garrison.lines(one, add)
	var end := int(one["long"]) * 64
	var rows: Array = one["rows"]
	for row in rows.size():
		var v := row * 64
		match String(rows[row]):
			"run":
				for w: float in [11.0, 52.0]:
					add.call(40, v + w, end - 80, 1.0, WHITE)
				var u := 110.0
				while u < end - 122:
					add.call(u, v + 31.6, 12, 0.8, WHITE)
					u += 20.0
				for far: bool in [false, true]:
					var bar := func(d: float, w: float, long: float, thick: float) -> void:
						add.call(end - 40 - d - long if far else 40 + d, v + w, long, thick, WHITE)
					for i in 6:                   # 활주로 끝의 얼룩말 줄: 45미터 폭이면 열두 줄이에요
						bar.call(4.0, 13.2 + i * 2.9, 22.0, 1.6)
						bar.call(4.0, 49.2 - i * 2.9, 22.0, 1.6)
					for i in 2:
						_digit(add, one, end, far, 32.0, v + (26.2 if (i == 0) != ((int(one["face"]) in [1, 2]) != far) else 33.4), (([2, 7] if far else [0, 9]) as Array)[i])
					for s: float in [22.0, 38.0]:
						bar.call(100.0, s - 0.5, 20.0, 4.0)      # 겨냥점
						for e: Array in [[62.0, 3], [150.0, 2], [185.0, 1]]:
							for i in int(e[1]):
								bar.call(e[0], (s - i * 2.4 if s < 32.0 else s + 2.0 + i * 2.4), 12.0, 1.2)
				for su in int(one["long"]):         # 활주로 앞에서 멈추는 줄
					if surf(one, su * 64 + 32, v + 4) == TAXI:
						for k in 4:
							add.call(su * 64 + 22, v + 3 + k * 0.9, 20, 0.4, AMBER)
			"taxi":
				add.call(22, v + 28.8, end - 44, 0.45, AMBER)
				for w: float in [18.6, 19.3, 38.4, 39.1]:
					add.call(20, v + w, end - 40, 0.3, AMBER)
			"apron":
				add.call(6, v + 45.8, end - 12, 0.4, AMBER)
				for w: float in [35.0, 57.0]:
					add.call(6, v + w, end - 12, 0.25, Color(0.85, 0.85, 0.82, 0.6))
			"land":
				for su in int(one["long"]):
					if su != int(one["mid"]) and lot(one, su, row) in ["cars", "rental"]:
						for line in 4:
							for i in 14:
								add.call(su * 64 + 5 + i * 4, v + 8 + line * 12, 0.16, 6.5, WHITE)
				for k in 5:
					add.call(int(one["mid"]) * 64 + 25, v + 7 + k * 11, 0.25, 5, WHITE)
					add.call(int(one["mid"]) * 64 + 38.7, v + 7 + k * 11, 0.25, 5, WHITE)
			"term":
				for i in end / 12:
					add.call(i * 12 + 2, v + 5.9, 6, 0.25, WHITE)
				for su in range(one["t0"], one["t1"]):
					for d: int in [12, 44]:          # 문 앞 횡단보도
						for k in 4:
							add.call(su * 64 + d - 1, v + 2.4 + k * 2.0, 6, 1.0, WHITE)
					for d: int in [11, 43]:          # 안내선
						add.call(su * 64 + d + 3, v + 15, 0.35, 25, Color(AMBER, 0.7))
		if row + 1 < rows.size():
			for su in int(one["long"]):
				var u := su * 64 + 32
				if surf(one, u, v + 63) in [TAXI, APRON] and surf(one, u, v + 65) in [TAXI, APRON] and (rows[row] == "taxi" or rows[row + 1] == "taxi"):
					add.call(u - 0.2, v + (40 if rows[row] in ["taxi", "run"] else 46), 0.45, 64 - (40 if rows[row] in ["taxi", "run"] else 46), AMBER)
					add.call(u - 0.2, v + 64, 0.45, 29 if rows[row + 1] == "taxi" else (46 if rows[row + 1] == "apron" else 4), AMBER)
	# 탑승구마다의 들어오는 줄과 번호
	var term := rows.find("term") * 64
	var no := 1
	for e: Dictionary in pieces(one):
		if String(e["id"]).begins_with("bridge"):
			var p := Vector2(local(one, Vector2i(e["c"].floor())))
			var u: float = p.x + 0.5 - 4.0 * [1, -1, -1, 1][one["face"]]
			add.call(u - 0.2, term + 62, 0.45, 48, AMBER)
			add.call(u - 2, term + 66, 4, 0.4, AMBER)
			for s: float in [-19.0, 18.7]:
				add.call(u + s, term + 60, 0.3, 36, Color(0.8, 0.2, 0.15, 0.7))
			no += 1
	return out


static func _digit(add: Callable, one: Dictionary, end: int, far: bool, d: float, v: float, n: int) -> void:
	# 착륙하러 오는 쪽에서 바로 읽히게, 위쪽이 활주로 안쪽을 봐요. 뒤집힌 방향이면 좌우도 바꿔요
	var flip: bool = (int(one["face"]) in [1, 2]) != far
	for i in 7:
		if not STROKES[n] >> i & 1:
			continue
		var r: Rect2 = [Rect2(0, 0, 4.4, 1.2), Rect2(0, 0, 1.2, 5.6), Rect2(3.2, 0, 1.2, 5.6), Rect2(0, 4.9, 4.4, 1.2), Rect2(0, 5.4, 1.2, 5.6), Rect2(3.2, 5.4, 1.2, 5.6), Rect2(0, 9.8, 4.4, 1.2)][i]
		var side_v := r.position.x if not flip else 4.4 - r.end.x
		var up := 11.0 - r.end.y
		add.call(end - 40 - d - up - r.size.y if far else 40 + d + up, v + side_v, r.size.y, r.size.x, WHITE)


# ---------------------------------------------------------------- 터미널 그리기

## 지금 있는 자리에서 가까운 공항마다 어떻게 보여 줄지: 0 지붕 덮음, 1 안에 들어옴, 2 뒤에 서 있음 (벽을 낮춰요)
static func looks(v: IsoView) -> void:
	v.air_rows.clear()
	v.air_shown.clear()
	var plan := v.world.plan
	if plan == null or v.world.test_map:
		return
	var here := v.world.cell_of(v.player.position)
	var up: bool = v.player.level > 0 or v.player.flying or v.world.floors.now > 0 or here.y < 0
	for one: Dictionary in plan.airports + plan.bases + plan.harbors + plan.grands:
		var r := Rect2i(one["at"] * 64, one["size"] * 64)
		if not r.grow(140).has_point(here):
			continue
		var mode := 0
		if Grand.has(one["kind"]):
			mode = 0 if up else Grand.mode(one, here)
		elif not up:
			if mask_at(v.world, here) == 3:
				mode = 1
			else:
				for i in range(1, 12):
					if mask_at(v.world, here + Vector2i(i, i)) in [1, 3]:
						mode = 2
						break
		v.venue_mode[one["at"]] = Vector2i(mode, 0)
		_gather(v, one, mode)


## 이 칸에 든 터미널 조각 (venue.gd의 put이 여덟 칸씩 묶어 만들어 둬요)
static func cell(v: IsoView, one: Dictionary, c: Vector2i, mode: int) -> void:
	if Grand.has(one["kind"]):
		Grand.cell(v, one, c, mode)
		return
	var m := mask_at(v.world, c)
	if m == 0:
		return
	var p := local(one, c)
	var w := p.y & 63
	var a := int(one["t0"]) * 64 + 2
	var b := int(one["t1"]) * 64 - 2
	var edge := m != 4 and (p.x == a or p.x == b - 1 or w == FRONT or w == BACK)
	if edge:
		var open := m == 3
		for side_no in 2:                 # 화면을 보는 두 면: 0 +y, 1 +x
			var d := Vector2i.DOWN if side_no == 0 else Vector2i.RIGHT
			var out := mask_at(v.world, c + d)
			var back := mask_at(v.world, c - d)
			var front_face := out in [0, 4]             # 바깥이 보는 사람 쪽
			var back_face := back in [0, 4]             # 바깥이 저쪽: 안에서 보이는 벽
			if not front_face and not back_face:
				continue
			var top := 0.0
			if mode == 0:
				if not front_face:
					continue
				top = _roof(one, p.x, w)
			else:
				top = 168.0 if back_face and mode == 1 else 30.0
			var thick := 0.36
			var q0 := Vector2(c.x, c.y + 1) if side_no == 0 else Vector2(c.x + 1, c.y + 1)
			var q1 := Vector2(c.x + 1, c.y + 1) if side_no == 0 else Vector2(c.x + 1, c.y)
			if back_face:
				q0 -= Vector2(d) * (1.0 - thick)
				q1 -= Vector2(d) * (1.0 - thick)
			if open and mode != 0 and top < 120.0:
				continue
			_glass(v, q0, q1, 104.0 if open else 0.0, top, p.x if (side_no == 0) == (int(one["face"]) % 2 == 0) else w, open)
			if mode != 0:
				var lift := Vector2(0, top)
				var in_d := Vector2(d) * thick
				v._m.poly(PackedVector2Array([v._iso_t(q0.x - in_d.x, q0.y - in_d.y) - lift, v._iso_t(q1.x - in_d.x, q1.y - in_d.y) - lift, v._iso_t(q1.x, q1.y) - lift, v._iso_t(q0.x, q0.y) - lift]), Color("e6e8e6"))
	if mode != 0:
		return
	# 물결 지붕
	var pts := PackedVector2Array()
	for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var q := _corner(one, c + e)
		pts.append(v._iso_t(c.x + e.x, c.y + e.y) - Vector2(0, _roof(one, q.x, q.y)))
	var slope := cos(p.x * TAU / 32.0)
	var lit := -slope if int(one["face"]) % 2 == 0 else slope
	var col := Color("dfe2e2").darkened(0.1 - 0.1 * lit)
	var crest := posmod(p.x, 32)
	if crest >= 5 and crest < 11 and w > FRONT + 3 and w < BACK - 3 and posmod(w, 10) != 0:
		col = Color("4a6472").lerp(Color("8fb0bd"), 0.12 * (Region._hash(p.x, w) % 5))      # 햇빛이 드는 창
	if v.world.season == 3:
		col = col.lerp(Color("eef3f8"), 0.5 + 0.4 * v._snowed)
	v._m.poly(pts, col)
	if p.x % 4 == 0:
		v._m.line(pts[0], pts[3 if int(one["face"]) % 2 == 0 else 1], col.darkened(0.16), 1.3)
	for side_no in 2:
		var d := Vector2i.DOWN if side_no == 0 else Vector2i.RIGHT
		if mask_at(v.world, c + d) == 0:      # 처마 끝의 흰 띠
			var x0 := pts[3] if side_no == 0 else pts[2]
			var x1 := pts[2] if side_no == 0 else pts[1]
			v._m.poly(PackedVector2Array([x0, x1, x1 + Vector2(0, 17), x0 + Vector2(0, 17)]), Color("f1f2ef") if side_no == 0 else Color("cdd0ce"))
			v._m.line(x0 + Vector2(0, 17), x1 + Vector2(0, 17), Color("5a6468"), 2.0)


## 지도 칸의 모서리 → 도면의 (u, 줄 안의 v)
static func _corner(one: Dictionary, c: Vector2i) -> Vector2:
	var d: Vector2i = c - one["at"] * 64
	var q: Vector2i = [d, Vector2i(d.y, d.x), Vector2i(d.x, one["size"].y * 64 - d.y), Vector2i(d.y, one["size"].x * 64 - d.x)][one["face"]]
	return Vector2(q.x, q.y - one["rows"].find("term") * 64)


static func _roof(_one: Dictionary, u: float, w: float) -> float:
	return HIGH + WAVE * sin(u * TAU / 32.0) + (w - 34.0) * 0.9


## 유리벽 한 칸. s = 벽을 따라 잰 자리 (무늬가 이어지게)
static func _glass(v: IsoView, a: Vector2, b: Vector2, z0: float, z1: float, s: int, open: bool) -> void:
	var p := v._iso_t(a.x, a.y)
	var q := v._iso_t(b.x, b.y)
	var quad := func(k0: float, k1: float, h0: float, h1: float, col: Color) -> void:
		var x0 := p.lerp(q, k0)
		var x1 := p.lerp(q, k1)
		v._m.poly(PackedVector2Array([x0 - Vector2(0, h1), x1 - Vector2(0, h1), x1 - Vector2(0, h0), x0 - Vector2(0, h0)]), col)
	var dim := 0.0 if a.y == b.y else 0.14
	if z0 > 0.0:                         # 열린 채 멈춘 자동문
		if z1 > 200.0:
			quad.call(0.0, 1.0, 0.0, z0, Color("172026"))
		quad.call(0.0, 1.0, z0 - 8.0, z0 + 6.0, Color("e8a63a").darkened(dim))
	quad.call(0.0, 1.0, z0 + (6.0 if open else 0.0), z1, Color("2f4a58").darkened(dim))
	var r := 0
	var z := z0 + (8.0 if open else 12.0)
	while z < z1 - 4.0:
		for k in 2:
			var h := posmod(Region._hash(s * 2 + k, r * 7), 9)
			quad.call(k * 0.5 + 0.03, k * 0.5 + 0.47, z, minf(z + 41.0, z1 - 2.0), Color("35566a").lerp(Color("a9c8d2"), 0.05 * r + 0.045 * h).darkened(dim))
		z += 44.0
		r += 1
	if not open:
		quad.call(0.0, 1.0, 0.0, 10.0, Color("8a8c88").darkened(dim))
	if posmod(s, 8) == 0:
		quad.call(0.0, 0.16, z0, z1, Color("eceeec").darkened(dim))      # 굵은 기둥


# ---- 비행기와 탑승교, 지붕 글씨: 화면에서 32픽셀 폭으로 자른 띠마다 앞뒤를 따져요

static var _strips := {}               # 공항 → 대각선 → [[그림, 가운데, 띠의 자리, 큰 것의 번호]]


static func strips(one: Dictionary) -> Dictionary:
	var name := _name(one)
	if _strips.has(name):
		return _strips[name]
	if _strips.size() > 8:
		_strips.clear()
	var out := {}
	var all := pieces(one)
	for no in all.size():
		var c: Vector2 = all[no]["c"]
		for look: Array in all[no]["looks"]:
			if not Art.has(look[0]):
				continue
			var e := Art.at(look[0])
			var depth: Dictionary = look[1]
			var lo: int = depth.keys().min()
			var hi: int = depth.keys().max()
			var left: float = (c.x - c.y) * 32.0 - e[3].x
			for k in range(floori(left / 32.0 + 0.5), ceili((left + e[2].x) / 32.0 + 0.5)):
				var at := clampi(k, lo, hi)
				while not depth.has(at):
					at -= 1
				out.get_or_add(int(depth[at]), []).append([look[0], c, k, no])
	_strips[name] = out
	return out


## 보이는 공항의 띠들을 이번 화면에 걸어 두고, 나를 가리는 것은 비쳐 보이게 해요
static func _gather(v: IsoView, one: Dictionary, mode: int) -> void:
	if Grand.has(one["kind"]):
		if mode == 0:
			Grand.hang(v, one)
		return
	var see := Rect2(v._view.position + Vector2(v._ox, v._oy), v._view.size)
	var all := pieces(one)
	var body := v._iso(v.player.position) + Vector2(v._ox, v._oy)
	var here := v.world.cell_of(v.player.position)
	var shown := {}
	for no in all.size():
		var c: Vector2 = all[no]["c"]
		var mid := Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0)
		var small := String(all[no]["id"]).begins_with("bridge")
		var box := Rect2(mid - (Vector2(190, 330) if small else Vector2(640, 760)), Vector2(380, 480) if small else Vector2(1280, 1130))
		if all[no].has("rect") and Art.has(all[no]["looks"][0][0]):
			var e := Art.at(all[no]["looks"][0][0])
			box = Rect2(mid - e[3], e[2]).grow(30.0)
		if not box.intersects(see):
			continue
		var alpha := 1.0
		if v.player.level == 0 and not v.player.flying:
			for look: Array in all[no]["looks"]:
				var d: int = look[1].get(here.x - here.y, -1)
				if d > here.x + here.y and Art.has(look[0]):
					var e := Art.at(look[0])
					if all[no].has("rect"):      # 큰 배: 바로 이 자리에서 나를 가릴 때만
						if not all[no].has("clear") and body.y > all[no]["far"][here.x - here.y] * 16.0 - all[no]["high"]:
							alpha = 0.4
						continue
					if body.y > mid.y - e[3].y and body.y - 60.0 < mid.y - e[3].y + e[2].y:
						alpha = 0.45
		var lit := 1.0
		if not v._see_all():
			var seen := false
			for i in 8:
				var q := Vector2i((c + Vector2.from_angle(i * PI * 0.25) * (3.5 if small else 9.0)).floor())
				seen = seen or v.sight.cell_seen(q)
			if all[no].has("rect"):
				var r: Rect2i = (all[no]["rect"] as Rect2i).grow(1)
				for i in 9:
					var k := i / 8.0
					for q: Vector2 in [Vector2(r.position).lerp(Vector2(r.end.x - 1, r.position.y), k), Vector2(r.position).lerp(Vector2(r.position.x, r.end.y - 1), k), Vector2(r.end - Vector2i.ONE).lerp(Vector2(r.end.x - 1, r.position.y), k), Vector2(r.end - Vector2i.ONE).lerp(Vector2(r.position.x, r.end.y - 1), k)]:
						seen = seen or v.sight.cell_seen(Vector2i(q))
			lit = 1.0 if seen else 1.0 - 0.7 * v._dusk()
		shown[no] = Color(lit, lit, lit, alpha)
	var rows := strips(one)
	if not shown.is_empty():
		var top := floori(see.position.y / 16.0) - 60
		for d in range(top, ceili(see.end.y / 16.0) + 60):
			for e: Array in rows.get(d, []):
				if shown.has(e[3]) and (e[2] + 0.5) * 32.0 > see.position.x and (e[2] - 0.5) * 32.0 < see.end.x:
					v.air_rows.get_or_add(d, []).append([e[0], e[1], e[2], shown[e[3]]])
	if mode == 0:
		var s := sign_of(one)
		v.air_rows.get_or_add(s[2], []).append([s])
	for no: int in shown:
		v.air_shown.append(all[no])


## 땅에 드리운 그림자. 바닥을 다 그린 뒤, 사람들보다 먼저
static func shade(v: IsoView) -> void:
	if v.world.floors.now != 0 or v.air_rows.is_empty():
		return
	var was: IsoView.Mesh2 = v._m
	v._m = v._batch
	for e: Dictionary in v.air_shown:
		var c: Vector2 = e["c"]
		for look: Array in e["looks"]:
			if Art.has(look[0] + "s"):
				v._m.sprite(Art.at(look[0] + "s"), v._iso_t(c.x, c.y), Color(0, 0, 0, 0.9))
	v._flush()
	v._m = was


static func draw_row(v: IsoView, d: int) -> void:
	for e: Array in v.air_rows.get(d, []):
		if e.size() == 1:
			if e[0] is Dictionary:
				Grand.badge(v, e[0])
				continue
			_draw_sign(v, e[0])
			continue
		var art := Art.at(e[0])
		var mid := v._iso_t(e[1].x, e[1].y)
		var left: float = mid.x - art[3].x
		var x: float = e[2] * 32.0 - v._ox
		var k0 := clampf((x - 16.0 - left) / art[2].x, 0.0, 1.0)
		var k1 := clampf((x + 16.0 - left) / art[2].x, 0.0, 1.0)
		if k1 > k0:
			Plants._slice(v, art, left, mid.y, k0, k1, e[3])


## 지붕 위의 큰 글씨: 보는 사람 쪽의 긴 처마 한가운데. [시작점, 끝점, 대각선, 그림, 높이]
static func sign_of(one: Dictionary) -> Array:
	if one["kind"] in ["quay", "navy"]:
		return Harbor.sign_of(one)
	if one["kind"] == "camp":
		return Garrison.sign_of(one)
	var face: int = one["face"]
	var term: int = one["rows"].find("term") * 64
	var mid := (int(one["t0"]) + int(one["t1"])) * 32.0
	var w := BACK + 2.0 if face < 2 else FRONT - 2.0
	var a := spot(one, mid - 15.0, term + w)
	var b := spot(one, mid + 15.0, term + w)
	if face % 2:                         # 오른쪽 면에서는 아래에서 위로 읽어요
		var c := a
		a = b
		b = c
	return [a, b, ceili(maxf(a.x + a.y, b.x + b.y)) + 1, "ap_%d" % Venue.TEAMS.keys().find(one["name"]), HIGH + WAVE + 14.0]


static func _draw_sign(v: IsoView, s: Array) -> void:
	if not Art.has(s[3]):
		return
	var e := Art.at(s[3])
	var a := v._iso_t(s[0].x, s[0].y) - Vector2(0, s[4])
	var b := v._iso_t(s[1].x, s[1].y) - Vector2(0, s[4])
	var high: float = a.distance_to(b) * e[2].y / e[2].x
	for i in 9 if s.size() == 5 else 0:      # 글씨를 받치는 쇠틀
		var p := a.lerp(b, i / 8.0)
		v._m.line(p + Vector2(0, 40), p - Vector2(0, high + 4), Color("4a5358"), 3.0)
	for z: float in [0.0, high] if s.size() == 5 else []:
		v._m.line(a - Vector2(0, z), b - Vector2(0, z), Color("4a5358"), 2.5)
	var size: Vector2 = e[2]
	for k in 2:
		var off := Vector2(3, 3) * (1 - k)
		if s.size() == 6 and k == 0:
			continue
		v._m.quad(e, PackedVector2Array([a + off - Vector2(0, high), b + off - Vector2(0, high), b + off, a + off]),
			PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), Color("f4f4ee") if k == 0 else Color("e8dfb8") if s.size() == 6 else (Color("1d4a7c") if v._dusk() < 0.5 else Color("12304f")))


## 화면 아래로 벗어나 있어도 솟은 데가 보이는 자리들 (iso_view.gd의 _find_talls)
static func talls(world: WorldMap, sec: Sector) -> Array:
	var one: Dictionary = world.plan.ports.get(sec.key, {}) if world.plan != null else {}
	var out: Array = []
	if one.is_empty():
		return out
	if Grand.has(one["kind"]):
		return Grand.talls(world, sec, one)
	var note := func(r: Rect2i, high: float) -> void:
		out.append([r, world.iso_t(r.position.x, r.end.y).x, world.iso_t(r.end.x, r.position.y).x, world.iso_t(r.position.x, r.position.y).y, high])
	if sec.place == "air_term":
		var form_of := mask(one, sec.key)
		sec.venue = one
		sec.venue_mask = form_of
		sec.busy_known = false
		for i in 16:
			var from := Vector2i((i % 4) * 16, (i / 4) * 16)
			var any := false
			for y in range(from.y, from.y + 16, 3):
				for x in range(from.x, from.x + 16, 3):
					any = any or form_of[y * 64 + x] != 0
			if any:
				note.call(Rect2i(Vector2i(sec.ox, sec.oy) + from, Vector2i(16, 16)), HIGH + 150.0)
	for e: Dictionary in pieces(one):
		var c := Vector2i(e["c"].floor())
		if Vector2i(c.x >> 6, c.y >> 6) == sec.key:
			var half := 7 if String(e["id"]).begins_with("bridge") else 20
			note.call(e["rect"] if e.has("rect") else Rect2i(c - Vector2i(half, half), Vector2i(half, half) * 2), e["high"] if e.has("rect") else 230.0 if half == 7 else 430.0)
	return out


# ---------------------------------------------------------------- 지도

## 지도의 한 점 (칸 좌표)
static func tint(one: Dictionary, c: Vector2i) -> Color:
	if Grand.has(one["kind"]):
		return Grand.tint(one, c)
	var p := local(one, c)
	return [Color("7f9a5c"), Color("4c4f54"), Color("83868a"), Color("b4b2a9"), Color("e9ecee"), Color("d6cfb8"), Color("c4bfb0"), Color("9a978e"), Color("a8946e"), Color("2f5f73"), Color("77746c"), Color("a08a66")][surf(one, p.x, p.y)]
