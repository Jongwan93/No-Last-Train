class_name Garrison
extends RefCounted
## 마을과 도시에서 멀리 떨어진 벌판의 초대형 군부대 다섯 곳. 하나가 14×11 구역이라 중간 도시만 해요.
## 도면을 돌리고 바닥을 칠하는 일은 공항과 같은 틀을 써요 (airport.gd): u = 정문 담을 따라, v = 정문 쪽에서 안으로.
## 정문 쪽부터 접근로 → 막사와 사령부와 연병장 → 전차와 차량 → 보급창 → 헬기장과 활주로 → 훈련장, 사격장, 멀찍이 떨어진 탄약고예요.
## 부대마다 맡은 일(work)이 달라서 구역이 조금씩 바뀌고, 마지막 날에 벌어진 일(fate)도 다 달라요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 14
const DEEP := 11
const GATE := 6                       # 정문이 있는 줄
const DIRT := 8                       # 땅의 종류 하나 더 (0~7은 airport.gd)
const WALL := 67                      # 정문 쪽 콘크리트 담의 v

const NAMES: Array[String] = ["캠프 아이언사이드", "캠프 호크스필", "캠프 선더릿지", "캠프 스톤게이트", "캠프 와일드우드"]
const WORK: Array[String] = ["기갑 부대", "항공 부대", "포병 부대", "군수 부대", "훈련 부대"]
const GRID: Array[String] = [
	"......e.......",
	"VVBBMQGCBBMBFF",
	"TTBBBHDHBBBYFF",
	"VVSSBBDBBMVVTT",
	"OSSSNYIYSVVTTT",
	"hhhhKKKKKKhhhO",
	"XXXXXXXXXXXXXX",
	"RRRRRRRRRRRRRR",
	"PPUUPPPPPAAAAA",
	"LLUUPPNPPAAAAA",
	"LLPPPPPPPAAAAA",
]
## 부대마다 달라지는 구역: [글자, 네모(구역)]
const SWAPS: Array[Array] = [
	[["T", Rect2i(9, 3, 5, 1)], ["T", Rect2i(0, 1, 2, 3)], ["T", Rect2i(4, 8, 4, 1)]],
	[["K", Rect2i(2, 5, 9, 1)], ["K", Rect2i(4, 8, 5, 1)], ["h", Rect2i(4, 9, 2, 1)], ["h", Rect2i(7, 9, 2, 1)]],
	[["J", Rect2i(4, 8, 5, 1)], ["J", Rect2i(4, 10, 5, 1)], ["J", Rect2i(11, 3, 3, 1)]],
	[["S", Rect2i(8, 2, 3, 1)], ["S", Rect2i(1, 3, 3, 1)], ["S", Rect2i(4, 8, 5, 1)], ["V", Rect2i(0, 2, 2, 1)]],
	[["U", Rect2i(2, 8, 4, 2)], ["P", Rect2i(4, 10, 5, 1)], ["L", Rect2i(0, 9, 2, 2)]],
]
const ZONES := {".": "mil_out", "e": "mil_way", "G": "mil_gate", "Q": "mil_visit", "H": "mil_hq", "D": "mil_parade", "I": "mil_parade", "B": "mil_barracks", "M": "mil_mess", "Y": "mil_px", "C": "mil_clinic", "F": "mil_homes",
	"V": "mil_motor", "T": "mil_tanks", "J": "mil_guns", "S": "mil_store", "O": "mil_fuel", "K": "mil_pads", "h": "mil_hangar", "X": "mil_taxi", "R": "mil_run", "A": "mil_ammo", "L": "mil_range", "U": "mil_town", "P": "mil_field", "N": "mil_radio"}
enum { INSIDE, LEFT, SIEGE, FLIGHT, BLAST }      # 마지막 날: 안에서 번짐, 떠남, 포위, 마지막 헬기, 탄약고 폭발


# ---------------------------------------------------------------- 자리 고르기 (region.gd가 공항 다음에 불러요)

static func claim(plan: Region) -> void:
	_outskirts(plan)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, "garrison"])
	var fates: Array = [INSIDE, LEFT, SIEGE, FLIGHT, BLAST]
	Places._shuffle(rng, fates)
	for no in NAMES.size():
		var pick := {}
		# [마을 끝에서 떨어질 거리, 다른 부대와의 거리, 이을 길의 길이]. 못 찾으면 조금씩 봐줘요
		for want: Array in [[14.0, 80.0, 24], [12.0, 60.0, 32], [10.0, 45.0, 40], [7.0, 24.0, 50]]:
			for i in 5000:
				var face := rng.randi_range(0, 3)
				var size := Vector2i(LONG, DEEP) if face % 2 == 0 else Vector2i(DEEP, LONG)
				var at := Vector2i(rng.randi_range(4, Region.SW - size.x - 5), rng.randi_range(4, Region.SH - size.y - 5))
				if gap(plan, Rect2i(at, size)) < want[0] or not _apart(plan, Rect2i(at, size), want[1]) or not _empty(plan, Rect2i(at, size)):
					continue
				var one := {"kind": "camp", "at": at, "size": size, "long": LONG, "deep": DEEP, "face": face, "work": no, "fate": fates[no], "look": no, "name": NAMES[no], "t0": 0, "t1": 0, "mid": GATE,
					"rows": ["camp", "camp", "camp", "camp", "camp", "camp", "taxi", "run", "camp", "camp", "camp"]}
				var way := _way(plan, one, want[2])
				if way.is_empty():
					continue
				one["way"] = way
				pick = one
				break
			if not pick.is_empty():
				break
		if pick.is_empty():
			push_warning("군부대 자리가 없어요: %s" % NAMES[no])
			continue
		plan.bases.append(pick)
		for y in pick["size"].y:
			for x in pick["size"].x:
				var k: Vector2i = pick["at"] + Vector2i(x, y)
				var p := Airport.local(pick, k * 64 + Vector2i(32, 32))
				plan.ports[k] = pick
				plan.places[k] = ZONES[zone(pick, p.x >> 6, p.y >> 6)]
		for e: Array in pick["way"]:
			plan.roads[e[0].y * Region.SW + e[0].x] |= int(e[1])


## 마을에 붙은 작은 군부대는 여덟 구역 넘게 떨어진 길가로 옮겨요. 요새와 다른 장소가 다 정해진 뒤에 하니까 그것들의 자리는 그대로예요
static func _outskirts(plan: Region) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([plan.seed, "outskirts"])
	for old: Vector2i in plan.places.keys().filter(func(k: Vector2i) -> bool: return plan.places[k] == "military" and gap(plan, Rect2i(k, Vector2i.ONE)) < 8.0):
		for i in 20000:
			var key := Vector2i(dice.randi_range(3, Region.SW - 4), dice.randi_range(3, Region.SH - 4))
			if plan.roads_at(key) == 0 or plan.ports.has(key) or not Airport._free(plan, key) or Vector2(key - plan.start_key).length() <= 45.0 or gap(plan, Rect2i(key, Vector2i.ONE)) < 8.0:
				continue
			plan.places.erase(old)
			plan.places[key] = "military"
			break


## 이 네모가 가장 가까운 마을의 끝에서 몇 구역 떨어졌는지
static func gap(plan: Region, r: Rect2i) -> float:
	var out := INF
	for t in plan.towns:
		var c := Vector2(t["x"], t["y"])
		out = minf(out, c.distance_to(c.clamp(Vector2(r.position), Vector2(r.end - Vector2i.ONE))) - float(t["r"]))
	return out


static func _apart(plan: Region, r: Rect2i, least: float) -> bool:
	var c := Vector2(r.get_center())
	if c.distance_to(Vector2(plan.start_key)) < 40.0:
		return false
	return plan.bases.all(func(o: Dictionary) -> bool: return c.distance_to(Vector2(o["at"]) + Vector2(o["size"]) * 0.5) >= least)


static func _empty(plan: Region, r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := Vector2i(x, y)
			if plan.roads_at(k) != 0 or plan.ports.has(k) or not Airport._free(plan, k):
				return false
	return true


## 정문 앞을 지나는 길과, 거기서 가장 가까운 큰길까지 곧게 난 길. 못 이으면 빈 목록
static func _way(plan: Region, one: Dictionary, most: int) -> Array:
	var out: Array = []
	var at: Vector2i = one["at"]
	var size: Vector2i = one["size"]
	var face: int = one["face"]
	var side := 2 if face % 2 == 0 else 1
	var along := Vector2i.RIGHT if side == 2 else Vector2i.DOWN
	var from: Vector2i = [at, at, at + Vector2i(0, size.y), at + Vector2i(size.x, 0)][face]
	for i in LONG:
		var k := from + along * i
		if face >= 2 and (not Airport._free(plan, k) or plan.roads_at(k) != 0):
			return []
		out.append([k, side])
	var step: Vector2i = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT][face]
	var k := from + along * GATE
	if face < 2:
		k += step
	for i in most:
		if not plan.has(k):
			return []
		if plan.roads_at(k) != 0:
			if face < 2:
				out.append([k, 3 - side])      # 큰길은 구역의 위쪽이나 왼쪽 변에 있어서 거기까지 닿게 해요
			return out if plan.kind_at(k) == Region.WILD and not plan.is_wet(k) else []
		if not Airport._free(plan, k) or plan.ports.has(k):
			return []
		out.append([k, 3 - side])
		k += step
	return []


static func title(one: Dictionary) -> String:
	return one["name"]


# ---------------------------------------------------------------- 도면

static func zone(one: Dictionary, su: int, row: int) -> String:
	if row < 0 or su < 0 or row >= DEEP or su >= LONG:
		return "."
	for e: Array in SWAPS[one["work"]]:
		if (e[1] as Rect2i).has_point(Vector2i(su, row)):
			return e[0]
	return GRID[row][su]


static func surf(one: Dictionary, u: int, v: int) -> int:
	var su := u >> 6
	var row := v >> 6
	var lu := u & 63
	var w := v & 63
	var end := LONG * 64
	var what := zone(one, su, row)
	var avenue := su == GATE and lu >= 22 and lu < 42
	if row == 0:
		if v < 4 or avenue:
			return Airport.ROAD
		return Airport.KERB if su == GATE and lu >= 18 and lu < 46 else Airport.GRASS
	if row <= 4:
		if v < WALL + 2 and not avenue:
			return Airport.GRASS
		if avenue and row < 2:
			return Airport.ROAD
		if w < 7 and row > 1 or row == 1 and w >= 5 and w < 11 or lu < 7 and su > 0 and not (what == "D" and su == GATE) or u >= 7 and u < 12:
			return Airport.ROAD
		if u < 5 or u >= end - 5:
			return Airport.GRASS
	match what:
		"G": return Airport.KERB if lu >= 12 and lu < 56 and w < 46 else Airport.GRASS
		"D": return DIRT if lu >= 4 and lu < 60 else Airport.GRASS
		"I":
			var far := Vector2(lu - 33.5, w - 35.5).length()
			return Airport.GRASS if far < 11.0 else (Airport.ROAD if far < 22.0 else Airport.GRASS)
		"T", "V":
			return Airport.APRON if lu >= 9 and lu < 62 and w >= 9 and w < 61 else Airport.GRASS
		"S", "O":
			return Airport.APRON if lu >= 8 and lu < 62 and w >= 8 and w < 62 else Airport.GRASS
		"K", "h":
			if row == 5:
				return Airport.APRON if u >= 8 and u < end - 8 else Airport.GRASS
			return Airport.APRON if lu >= 2 and lu < 62 and w >= 6 else (DIRT if w < 5 else Airport.GRASS)
		"B":                                 # 막사 사이의 보도
			return Airport.KERB if lu >= 33 and lu < 37 or w >= 33 and w < 36 and lu >= 9 else Airport.GRASS
		"H", "Y", "C", "M", "Q":
			return Airport.LOT if w >= 44 and lu >= 9 and lu < 61 and w < 62 else (Airport.KERB if w >= 10 and lu >= 10 and lu < 60 else Airport.GRASS)
		"F":
			return Airport.ROAD if w >= 34 and w < 38 and lu >= 7 else Airport.GRASS
		"N":
			return Airport.APRON if lu >= 9 and lu < 60 and w >= 9 and w < 60 else Airport.GRASS
	if what == "A" and one["fate"] == BLAST:      # 탄약고가 터지며 뒤집힌 땅
		var far := Vector2(u - 11.5 * 64, v - 9.5 * 64)
		if far.length() < 78.0 + 9.0 * sin(far.angle() * 5.0) + 5.0 * sin(far.angle() * 11.0):
			return DIRT
	if row >= 8:
		if u >= 7 and u < 11 or u >= end - 11 and u < end - 7 or v >= DEEP * 64 - 11 and v < DEEP * 64 - 7:
			return DIRT                       # 울타리 안쪽의 순찰로
		if what != "L" and (w < 5 or lu < 5 and su > 0):
			return Airport.ROAD if what in ["A", "U"] else DIRT
		match what:
			"U": return Airport.ROAD if lu >= 30 and lu < 36 or w >= 30 and w < 35 else (Airport.KERB if absi(lu - 32) < 6 or absi(w - 32) < 5 else DIRT)
			"J": return DIRT if posmod(lu, 21) < 14 and w >= 12 and w < 52 else Airport.GRASS
			"P":
				var worn := sin(u * 0.07) + sin(v * 0.09 + u * 0.02)
				return DIRT if worn > 0.75 else Airport.GRASS
			"L": return DIRT if v - 9 * 64 < 14 or sin(u * 0.21) > 0.93 else Airport.GRASS
	return Airport.GRASS


## 바닥의 흰 줄: 헬기 자리, 주차 칸, 연병장
static func lines(one: Dictionary, add: Callable) -> void:
	for row in DEEP:
		for su in LONG:
			var u := su * 64.0
			var v := row * 64.0
			match zone(one, su, row):
				"K":
					for c: Vector2 in pads(row):
						for e: Array in [[-9.0, -9.0, 18.0, 0.5], [-9.0, 8.5, 18.0, 0.5], [-9.0, -9.0, 0.5, 18.0], [8.5, -9.0, 0.5, 18.0], [-3.4, -4.5, 1.0, 9.0], [2.4, -4.5, 1.0, 9.0], [-2.4, -0.5, 4.8, 1.0]]:
							add.call(u + c.x + e[0], v + c.y + e[1], e[2], e[3], Airport.WHITE if absf(e[0]) > 5.0 else Airport.AMBER)
				"T", "V":
					for i in 9:
						for w: float in [13.0, 37.0]:
							add.call(u + 11 + i * 6.0, v + w, 0.2, 10.0, Airport.WHITE)
				"D":
					for i in 6:
						for w: float in [18.0, 30.0, 42.0]:
							add.call(u + 9 + i * 8.6, v + w, 0.3, 1.8, Airport.WHITE)
				"e", "G":
					for i in 6:
						add.call(u + 31.7, v + 5 + i * 10, 0.35, 6.0, Airport.AMBER)
				"H", "Y", "C", "M", "Q":
					for i in 13:
						add.call(u + 10 + i * 4, v + 49, 0.16, 6.5, Airport.WHITE)
			if row >= 1 and row <= 4 and su > 0 and not zone(one, su, row) in ["D", "G"]:
				for i in 4:
					add.call(u + 3.2, v + 10 + i * 14, 0.25, 6.0, Airport.WHITE)
			if row >= 2 and row <= 4:
				for i in 4:
					add.call(u + 9 + i * 14, v + 3.2, 6.0, 0.25, Airport.WHITE)


## 구역 하나의 헬기 자리들
static func pads(row: int) -> Array[Vector2]:
	var a := 19 if row == 5 else 21
	return [Vector2(18, a), Vector2(46, a), Vector2(18, a + 28), Vector2(46, a + 28)]


## 땅에 선 수송 헬기와 수송기 (airport.gd의 여객기처럼 그려요)
static func pieces(one: Dictionary) -> Array:
	var out: Array = [_canopy(one)]
	for row in DEEP:
		for su in LONG:
			if zone(one, su, row) != "K":
				continue
			var at := pads(row)
			for i in 4:
				var h := posmod(hash([one["at"], su, row, i]), 100)
				if h >= (22 if one["fate"] in [LEFT, FLIGHT] else 46):
					continue
				out.append(_lifter(one, Airport.spot(one, su * 64 + at[i].x, row * 64 + at[i].y), h % 4))
	if one["fate"] != LEFT:
		var way := Airport.quarter(Airport.turn(one, Vector2(1, 0))) & 1
		out.append(Airport._piece(one, "cargojet%d" % way, Airport.spot(one, 9.5 * 64, 6 * 64 + 29)))
		if one["work"] in [1, 3]:
			out.append(Airport._piece(one, "cargojet%d" % way, Airport.spot(one, 3.6 * 64, 6 * 64 + 29)))
	return out


## 정문에서 차 두 줄을 덮는 지붕. 밑으로 지나가고, 양 끝의 기둥만 막혀요
static func _canopy(one: Dictionary) -> Dictionary:
	var r := Airport.area(one, Rect2i(GATE * 64 + 21, 64 + 16, 22, 8))
	var solid: Array[Vector2i] = []
	var body := {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			body[x - y] = maxi(int(body.get(x - y, -999999)), x + y)
			var k := x - r.position.x if r.size.x > r.size.y else y - r.position.y
			if k < 2 or k > 19:
				solid.append(Vector2i(x, y))
	return {"id": "basegate", "c": Vector2(r.position) + Vector2(r.size) * 0.5, "solid": solid, "as": "gatepost", "looks": [["m_basegate_%d/0" % (0 if r.size.x > r.size.y else 1), body]]}


static func _lifter(_one: Dictionary, c: Vector2, way: int) -> Dictionary:
	c = c.round()
	var solid: Array[Vector2i] = []
	var body := {}
	for y in range(-12, 13):
		for x in range(-12, 13):
			var k := Vector2i(c) + Vector2i(x, y)
			var p := (Vector2(k) + Vector2(0.5, 0.5) - c).rotated(-way * PI * 0.5)
			if p.x > -11.4 and p.x < 7.2 and absf(p.y) < (1.5 if p.x > -4.0 else 0.9):
				solid.append(k)
				body[k.x - k.y] = maxi(int(body.get(k.x - k.y, -999999)), k.x + k.y)
	return {"id": "lifter%d" % way, "c": c, "solid": solid, "looks": [["m_lifter%d_0/0" % way, body]]}


## 정문 지붕에 붙은 부대 이름. [시작점, 끝점, 대각선, 그림, 높이, 틀 없이]
static func sign_of(one: Dictionary) -> Array:
	var face: int = one["face"]
	var w := 64 + (24.1 if face < 2 else 15.9)
	var a := Airport.spot(one, GATE * 64 + 27.0, w)
	var b := Airport.spot(one, GATE * 64 + 37.0, w)
	if face % 2:
		var c := a
		a = b
		b = c
	return [a, b, ceili(maxf(a.x + a.y, b.x + b.y)) + 2, "bs_%d" % one["work"], 161.0, true]


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_fences(s, one)
	var mid := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32))
	var su := mid.x >> 6
	var row := mid.y >> 6
	var u := su * 64
	var v := row * 64
	match zone(one, su, row):
		".": _outside(s, rng, one, su, u)
		"e": _approach(s, rng, one, u)
		"G": _gate(s, rng, one, u, v)
		"Q":
			_house(s, rng, one, Rect2i(u + 14, v + 14, 26, 16), "armyhall", 1)
			_house(s, rng, one, Rect2i(u + 46, v + 14, 12, 11), "convenience", 1)
			_lot(s, rng, one, u, v, ["car", "suv", "compact", "van", "taxi"], 0.6)
			_scatter(s, rng, one, u, v, ["luggage", "stroller", "trash"], 7)
			_note(s, one, u + 28, v + 34, 0)
		"H":
			_house(s, rng, one, Rect2i(u + 11, v + 13, 46, 20), "armyhq", 4)
			Airport._put_as(s, one, "flagpole", u + 32, v + 36, Vector2i(2, 2))
			_lot(s, rng, one, u, v, ["jeep", "suv", "car", "police"], 0.4)
			_note(s, one, u + 26, v + 36, 1 if su < GATE else 2)
			_pile(s, rng, one, u + 40, v + 36)
		"D": _parade(s, rng, one, row, u, v)
		"I":
			Airport._put_as(s, one, "oldtank", u + 29, v + 33, Vector2i(9, 5) if int(one["face"]) % 2 == 0 else Vector2i(5, 9))
			for e: Array in [[14, 12], [50, 12], [14, 54], [50, 54]]:
				Airport._drop(s, one, "lightpost", u + e[0], v + e[1])
		"B": _barracks(s, rng, one, su, u, v)
		"M":
			_house(s, rng, one, Rect2i(u + 11, v + 13, 40, 22), "messhall", 1)
			for i in 4:
				Airport._drop(s, one, "crates", u + 54 + i % 2, v + 16 + i * 4)
			_lot(s, rng, one, u, v, ["truck", "armytruck", "van"], 0.3)
			for i in 4:
				Airport._pile(s, one, u + 14 + i * 9, v + 38, [{"can": 4}, {"food": 4, "water": 3}, {"water": 5}, {"can": 2, "ramen": 4}][i], false)
		"Y":
			_house(s, rng, one, Rect2i(u + 11, v + 13, 24, 20), "gym", 1)
			_house(s, rng, one, Rect2i(u + 40, v + 13, 18, 18), "armypx", 1)
			_lot(s, rng, one, u, v, ["car", "suv", "jeep", "motorcycle"], 0.4)
		"C":
			_house(s, rng, one, Rect2i(u + 11, v + 13, 44, 22), "hospital", 3)
			_lot(s, rng, one, u, v, ["ambulance", "ambulance", "armytruck", "car"], 0.45)
			for i in 9:
				Airport._drop(s, one, "bodybag", u + 13 + i * 4, v + 39)
			_scatter(s, rng, one, u, v, ["cot", "blood", "trash"], 6)
		"F": _homes(s, rng, one, u, v)
		"V": _motor(s, rng, one, u, v)
		"T": _tanks(s, rng, one, u, v)
		"J": _guns(s, rng, one, row, u, v)
		"S": _store(s, rng, one, u, v)
		"O": _fuel(s, rng, one, u, v)
		"N":
			_stand(s, one, "radome", u + 14, v + 14)
			_stand(s, one, "uplink", u + 32, v + 14)
			_stand(s, one, "uplink", u + 46, v + 14)
			_stand(s, one, "basetank", u + 48, v + 32)
			_house(s, rng, one, Rect2i(u + 14, v + 34, 26, 16), "office", 2)
			for i in 3:
				Airport._drop(s, one, "genset", u + 14 + i * 5, v + 55)
			_note(s, one, u + 42, v + 40, 3)
		"K": _pads(s, rng, one, su, u, v)
		"h":
			if su % 2:
				for e: int in [4, 24, 44]:
					Airport._put_as(s, one, "hardshelter", u + e, v + 12, Vector2i(16, 14))
			else:
				_house(s, rng, one, Rect2i(u + 8, v + 11, 48, 28), "hangar", 1)
			Airport._put_as(s, one, "fueltruck", u + 12, v + 50, Vector2i(8, 2))
			Airport._put_as(s, one, "bagtrain", u + 36, v + 54, Vector2i(10, 2))
			_car(s, rng, one, "helicopter", u + 30, v + 48, Vector2(0, 1), 0.65)
		"X", "R":
			if su == 1 and row == 6:
				_stand(s, one, "windsock", u + 50, v + 50)
			if one["fate"] == BLAST and su > 7 and row == 6:      # 활주로는 비워 둬요
				_craters(s, rng, one, u, v, 2)
		"A": _ammo(s, rng, one, su, row, u, v)
		"L": _range(s, rng, one, row, u, v)
		"U": _village(s, rng, one, su, row, u, v)
		_: _field(s, rng, one, su, row, u, v)
	_people(s, rng, one, su, row, u, v)


static func _house(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, type: String, floors: int) -> void:
	Airport._build(s, rng, one, r, type, floors)


static func _car(s: Sector, rng: RandomNumberGenerator, one: Dictionary, type: String, u: float, v: float, d: Vector2, wreck: float) -> void:
	Airport._car(s, rng, one, type, u, v, d, wreck)


## 방향이 하나뿐인 네모난 것. 어느 쪽으로 지어지든 그 자리를 다 채워요
static func _stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	var r := Airport.area(one, Rect2i(u, v, Plants.span(id, 0).x, Plants.span(id, 0).y))
	return s.has(r.position) and s.has(r.end - Vector2i.ONE) and Plants.put(s, r.position, id, 0)


static func _scatter(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int, ids: Array, n: int) -> void:
	for i in n:
		Airport._drop(s, one, ids[rng.randi_range(0, ids.size() - 1)], u + rng.randi_range(8, 57), v + rng.randi_range(9, 58), {"n": rng.randi_range(0, 3)})


static func _supply(rng: RandomNumberGenerator) -> Dictionary:
	match rng.randi_range(0, 8):
		0: return {"ammo:rifle": rng.randi_range(14, 34)}
		1: return {"ammo:556": rng.randi_range(20, 60)}
		2: return {"ammo:9mm": rng.randi_range(16, 40)}
		3: return {"can": rng.randi_range(3, 6), "water": 3}
		4: return {"bandage": rng.randi_range(2, 5), "disinfect": 2}
		5: return {"a:armyhelmet": 1}
		6: return {"a:armyboots": 1, "battery": 2}
		7: return {"a:gasmask": 1, "water": 1}
	return {"part": 2, "scrap": 4}


static func _pile(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	Airport._pile(s, one, u, v, _supply(rng))


const NOTES: Array[String] = [
	"면회 신청서\n\n관계: 어머니\n면회 사유: 아들이 사흘째 전화를 안 받음\n\n아래에 다른 글씨로 적혀 있다.\n면회 불가. 이유는 말씀드릴 수 없습니다. 죄송합니다.",
	"작전 명령 제41호\n\n도시에서 손을 뗀다.\n모든 검문소는 부대로 복귀한다.\n\n복귀한 검문소 이름 옆에 동그라미가 쳐져 있다.\n스물셋 가운데 넷.",
	"상황실 근무 일지\n\n02:10 사령부와 교신 끊김\n02:40 이웃 부대와 교신 끊김\n03:00 누구든 응답하라고 부름\n03:00 다음 줄부터는 시각만 적혀 있다.",
	"통신병의 메모\n\n아무도 안 듣는 줄 알면서 매시 정각에 부른다.\n어제는 누가 대답했다.\n우리 부대 호출 부호였다. 어제 묻은 상병 목소리로.",
	"탄약고 출입 대장\n\n마지막 줄.\n들어간 사람 여덟. 나온 사람 칸이 비어 있다.\n문은 밖에서 잠겼다.",
	"조종사가 남긴 쪽지\n\n열두 명 태울 수 있다.\n줄 선 사람은 이백 명쯤 된다.\n가위바위보를 시키라는 명령을 받았다.",
	"훈련장 안내\n\n이 마을은 가짜입니다.\n안에 있는 사람도 가짜입니다.\n\n누가 붉은 분필로 덧붙였다.\n이제 아님.",
	"훈련병의 편지\n\n엄마, 여기는 밥이 잘 나와.\n어제부터 실탄으로 바꿔 줬어.\n표적이 걸어온다는 말은 안 하더라.",
]


static func _note(s: Sector, one: Dictionary, u: int, v: int, no: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[no]})


## 울타리 바깥. 살겠다고 몰려온 사람들의 차와 천막
static func _outside(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int) -> void:
	Airport._trees(s, rng, one, Rect2i(u + 2, 8, 60, 42), 0.05 if absi(su - GATE) > 2 else 0.01)
	if absi(su - GATE) > 2:
		return
	for i in 5:
		_car(s, rng, one, "any", u + 8 + i * 11, 2 + (i % 2) * 6, Vector2(1, rng.randf_range(-0.2, 0.2)), 0.75)
	for i in 7:
		Airport._drop(s, one, "tent", u + 8 + (i % 4) * 13, 22 + (i / 4) * 14)
	_scatter(s, rng, one, u, 4, ["luggage", "trash", "stroller", "pot", "mattress"], 14)


## 정문 앞: 차가 곧장 못 달려오게 방호벽을 엇갈려 놓은 길
static func _approach(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int) -> void:
	for i in 5:
		var from := 22 if i % 2 == 0 else 32
		for x in 10:
			Airport._drop(s, one, "jersey", u + from + x, 12 + i * 10)
	for i in 6:
		_car(s, rng, one, ["car", "van", "suv", "bus", "armytruck", "pickup"][i], u + (26 if i % 2 else 37), 7 + i * 10, Vector2(0, 1), 0.8)
	for e: Array in [[19, 50], [44, 50], [19, 30], [44, 30]]:
		Airport._drop(s, one, "lightpost", u + e[0], e[1])
	_scatter(s, rng, one, u, 0, ["luggage", "luggage", "blood", "trash"], 12)
	for i in 5:
		Airport._drop(s, one, "shells", u + 24 + i * 4, 56 + i % 3)


static func _gate(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	for e: Array in [[18, 26], [44, 26], [18, 8], [44, 8]]:
		Airport._put_as(s, one, "sentrybox", u + e[0], v + e[1], Vector2i(2, 2))
	Airport._put_as(s, one, "boomgate", u + 23, v + 27, Vector2i(8, 1))
	Airport._put_as(s, one, "pillbox", u + 12, v + 8, Vector2i(6, 5) if int(one["face"]) % 2 == 0 else Vector2i(5, 6))
	Airport._put_as(s, one, "pillbox", u + 47, v + 8, Vector2i(6, 5) if int(one["face"]) % 2 == 0 else Vector2i(5, 6))
	_house(s, rng, one, Rect2i(u + 8, v + 34, 12, 11), "armyhall", 1)
	_house(s, rng, one, Rect2i(u + 46, v + 34, 12, 11), "armyhall", 1)
	for i in 8:
		Airport._drop(s, one, "sand", u + (20 + i if i < 4 else 36 + i), v + 32)
	for x: int in [21, 42]:
		Airport._drop(s, one, "nest", u + x, v + 30)
	_car(s, rng, one, "apc", u + 26, v + 40, Vector2(0, -1), 0.8)
	_car(s, rng, one, "tank", u + 37, v + 42, Vector2(0, -1), 0.9)
	for i in 8:
		Airport._drop(s, one, "shells", u + rng.randi_range(22, 41), v + rng.randi_range(28, 36))
	_pile(s, rng, one, u + 23, v + 34)
	_pile(s, rng, one, u + 40, v + 34)


static func _lot(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int, kinds: Array, full: float) -> void:
	for i in 12:
		if rng.randf() < full:
			_car(s, rng, one, kinds[rng.randi_range(0, kinds.size() - 1)], u + 12 + i * 4, v + 52, Vector2(0, 1), 0.6)


static func _parade(s: Sector, rng: RandomNumberGenerator, one: Dictionary, row: int, u: int, v: int) -> void:
	if row == 3:
		Airport._put_as(s, one, "podium", u + 26, v + 48, Vector2i(12, 6))
		for x: int in [20, 42]:
			Airport._put_as(s, one, "flagpole", u + x, v + 50, Vector2i(2, 2))
	if one["fate"] == INSIDE or one["fate"] == SIEGE:
		# 연병장에 친 격리 천막
		for i in 12:
			Airport._drop(s, one, "btent", u + 8 + (i % 4) * 13, v + 8 + (i / 4) * 12)
		for i in 14:
			Airport._drop(s, one, "bodybag", u + 8 + i * 3, v + 44)
		for i in 4:
			Airport._pile(s, one, u + 12 + i * 12, v + 40, Stadium._relief(rng))
	elif one["fate"] == LEFT:
		for i in 18:                       # 떠나며 버린 군장이 줄을 맞춰 남았어요
			Airport._drop(s, one, "luggage", u + 9 + (i % 6) * 8, v + 18 + (i / 6) * 12)
	else:
		for i in 5:
			_car(s, rng, one, ["armytruck", "apc", "jeep"][i % 3], u + 12 + i * 9, v + 26, Vector2(0, 1), 0.75)


static func _barracks(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int, v: int) -> void:
	for e: Array in [[10, 13], [39, 13], [10, 39], [39, 39]]:
		_house(s, rng, one, Rect2i(u + e[0], v + e[1], 21, 17), "barracks", 2 + posmod(su + e[1], 2))
	for i in 4:
		Airport._drop(s, one, "laundry", u + 12 + i * 5, v + 32)
	Airport._drop(s, one, "bucket", u + 38, v + 34)
	_scatter(s, rng, one, u, v, ["trash", "luggage", "blood"], 4)
	for i in 2:
		_pile(s, rng, one, u + rng.randi_range(33, 36), v + rng.randi_range(12, 58))


## 가족이 살던 관사. 집집마다 마당이 있어요
static func _homes(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	for i in 3:
		_house(s, rng, one, Rect2i(u + 10 + i * 18, v + 18, 13, 12), "house", 2)
		_house(s, rng, one, Rect2i(u + 10 + i * 18, v + 43, 13, 12), "house", 2)
		if rng.randf() < 0.7:
			_car(s, rng, one, ["car", "suv", "camper"][i], u + 14 + i * 18, v + 36, Vector2(1, 0), 0.5)
	for i in 4:
		Airport._drop(s, one, "laundry" if i % 2 else "patch", u + 12 + i * 12, v + 58)
	Airport._trees(s, rng, one, Rect2i(u + 9, v + 56, 50, 6), 0.05)


static func _motor(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	_house(s, rng, one, Rect2i(u + 11, v + 48, 26, 12), "garage", 1)
	var full := 0.25 if one["fate"] == LEFT else 0.72
	for i in 8:
		if rng.randf() < full:
			_car(s, rng, one, ["armytruck", "armytruck", "jeep"][rng.randi_range(0, 2)], u + 14 + i * 6, v + 18, Vector2(0, 1), 0.7)
		if rng.randf() < full:
			_car(s, rng, one, ["jeep", "armytruck", "apc", "ambulance"][rng.randi_range(0, 3)], u + 14 + i * 6, v + 42 - 1, Vector2(0, 1), 0.7)
	for i in 5:
		Airport._drop(s, one, "tires" if i % 2 else "drum", u + 40 + i * 3, v + 53)
	Airport._pile(s, one, u + 42, v + 56, {"part": 3, "scrap": 5}, false)
	Airport._pile(s, one, u + 48, v + 56, {"fuel": 2}, false)


static func _tanks(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	var full := 0.3 if one["fate"] == LEFT else 0.82
	for i in 8:
		for w: int in [18, 42]:
			if rng.randf() < full:
				var odd := rng.randf()
				_car(s, rng, one, "tank" if odd < 0.62 else ("apc" if odd < 0.86 else "spg"), u + 14 + i * 6, v + w, Vector2(0, 1), 0.88)
	Airport._put_as(s, one, "shellrack", u + 12, v + 54, Vector2i(4, 2))
	Airport._put_as(s, one, "shellrack", u + 20, v + 54, Vector2i(4, 2))
	Airport._put_as(s, one, "fueltruck", u + 40, v + 54, Vector2i(8, 2))
	_pile(s, rng, one, u + 30, v + 55)


## 포 진지: 모래주머니와 흙둑 사이에 견인포와 발사차
static func _guns(s: Sector, rng: RandomNumberGenerator, one: Dictionary, row: int, u: int, v: int) -> void:
	for i in 3:
		var at := u + 7 + i * 19 + (1 if i else 0)
		if row == 10:
			Airport._put_as(s, one, "rocketrig", at + 5, v + 22, Vector2i(3, 9))
			Airport._put_as(s, one, "rocketrig", at + 5, v + 38, Vector2i(3, 9))
		else:
			Airport._put_as(s, one, "howitzer", at + 5, v + 18, Vector2i(3, 8))
			Airport._put_as(s, one, "howitzer", at + 5, v + 36, Vector2i(3, 8))
		Airport._put_as(s, one, "shellrack", at + 10, v + 30, Vector2i(2, 4))
		for x in 12:
			Airport._drop(s, one, "hesco", at + x, v + 12)
	for i in 3:
		_pile(s, rng, one, u + 16 + i * 14, v + 48)
	_car(s, rng, one, "armytruck", u + 46, v + 56, Vector2(1, 0), 0.6)


static func _store(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	_house(s, rng, one, Rect2i(u + 10, v + 10, 50, 20), "depot" if rng.randf() < 0.7 else "armory", 1)
	for i in 5:
		Airport._put_as(s, one, "airboxes", u + 11 + i * 10, v + 36, Vector2i(4, 3))
		Airport._put_as(s, one, "airboxes", u + 11 + i * 10, v + 42, Vector2i(4, 3))
		Airport._drop(s, one, "crates", u + 17 + i * 10, v + 38)
	for i in 3:
		_car(s, rng, one, ["truck", "armytruck", "armytruck"][i], u + 16 + i * 16, v + 54, Vector2(0, 1), 0.65)
	for i in 5:
		_pile(s, rng, one, u + 12 + i * 11, v + 48)


static func _fuel(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	for e: Array in [[12, 12], [24, 12], [36, 12], [48, 12], [12, 24], [24, 24]]:
		_stand(s, one, "bigtank", u + e[0], v + e[1])
	for i in 3:
		Airport._put_as(s, one, "fueltruck", u + 12 + i * 12, v + 42, Vector2i(8, 2))
	for i in 10:
		Airport._drop(s, one, "drum", u + 38 + (i % 5) * 3, v + 25 + (i / 5) * 3)
	for i in 4:
		Airport._pile(s, one, u + 14 + i * 9, v + 48, {"fuel": 2}, false)
	_car(s, rng, one, "armytruck", u + 46, v + 54, Vector2(1, 0), 0.5)


static func _pads(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int, v: int) -> void:
	var at := pads(v >> 6)
	if su % 2:
		_car(s, rng, one, "helicopter", u + at[3].x - 0.5, v + at[3].y - 0.5, Vector2(1, 1), 0.7)      # 빈자리에만 서요
	Airport._put_as(s, one, "fueltruck", u + 28, v + 32, Vector2i(8, 2))
	for i in 2:
		Airport._drop(s, one, "lightpost", u + 32, v + 10 + i * 44)
	if one["fate"] == FLIGHT and su in [5, 6, 7]:
		# 마지막 헬기에 매달리던 사람들
		_scatter(s, rng, one, u, v, ["luggage", "luggage", "blood", "stroller", "trash"], 26)
		if su == GATE:
			_note(s, one, u + 32, v + 38, 5)
		for i in 14:
			Airport._foe(s, one, u + rng.randi_range(8, 56), v + rng.randi_range(8, 56), "walker" if i % 3 else "soldier")


## 탄약고: 불이 옮지 않게 띄엄띄엄, 흙으로 덮어서
static func _ammo(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	var blown: bool = one["fate"] == BLAST and Vector2(su - 11, row - 9).length() < 1.6
	for e: Array in [[12, 10], [40, 10], [12, 36], [40, 36]]:
		if blown and rng.randf() < 0.75:
			_craters(s, rng, one, u + e[0] - 8, v + e[1] - 8, 3)
			continue
		var d := Vector2i(10, 14)
		if Airport._put_as(s, one, "igloo", u + e[0], v + e[1], d) and rng.randf() < 0.5:
			Airport._drop(s, one, "crates", u + e[0] + 12, v + e[1] + 5)
			_pile(s, rng, one, u + e[0] + 12, v + e[1] + 8)
	if su == 9 and row == 8:
		_note(s, one, u + 32, v + 30, 4)
		Airport._put_as(s, one, "shellrack", u + 27, v + 28, Vector2i(4, 2))
		_car(s, rng, one, "armytruck", u + 32, v + 52, Vector2(0, 1), 0.6)


static func _craters(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int, n: int) -> void:
	for i in n:
		Airport._drop(s, one, "crater", u + rng.randi_range(9, 24), v + rng.randi_range(9, 28), {"n": rng.randi_range(0, 1)})
		Airport._drop(s, one, "scorch", u + rng.randi_range(9, 24), v + rng.randi_range(9, 28), {"n": rng.randi_range(0, 1)})
		Airport._drop(s, one, "bricklow", u + rng.randi_range(9, 24), v + rng.randi_range(9, 28), {"n": rng.randi_range(0, 1)})


## 사격장: 앞 구역에서 쏘고 뒤 구역에 표적과 흙둑
static func _range(s: Sector, rng: RandomNumberGenerator, one: Dictionary, row: int, u: int, v: int) -> void:
	if row == 9:
		for i in 3:
			var r := Airport.area(one, Rect2i(u + 12 + i * 17, v + 6, 16, 4))
			Themes.over(s, r.position, "firingline", int(one["face"]) % 2, 1, 14)
			for k in 3:
				Airport._drop(s, one, "sand", u + 15 + i * 17 + k * 4, v + 11)
				Airport._drop(s, one, "shells", u + 14 + i * 17 + k * 4, v + 9)
		for i in 7:
			Airport._put_as(s, one, "targets", u + 14 + i * 7, v + 46, Vector2i(2, 1))
		_note(s, one, u + 28, v + 4, 7)
		_pile(s, rng, one, u + 22, v + 13)
		_pile(s, rng, one, u + 46, v + 13)
	else:
		for i in 7:
			Airport._put_as(s, one, "targets", u + 13 + i * 7, v + 18, Vector2i(2, 1))
			Airport._put_as(s, one, "targets", u + 13 + i * 7, v + 40, Vector2i(2, 1))
		for i in 3:
			Airport._put_as(s, one, "berm", u + 12 + i * 16, v + 45, Vector2i(16, 4))


## 시가지 훈련장: 싸움을 연습하려고 지은 가짜 마을
static func _village(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	var kinds: Array = [["house", 2], ["shop", 2], ["office", 3], ["house", 1], ["convenience", 1], ["apt_cement", 3]]
	for i in 4:
		var e: Array = kinds[posmod(su * 3 + row * 2 + i, kinds.size())]
		_house(s, rng, one, Rect2i(u + 9 + (i % 2) * 30, v + 9 + (i / 2) * 29, 16, 15), e[0], e[1])
	for i in 4:
		_car(s, rng, one, ["car", "bus", "van", "taxi"][i], u + 33, v + 12 + i * 13, Vector2(0.4 * (i % 3 - 1), 1), 1.0)
	for i in 5:
		Airport._put_as(s, one, "targets", u + 28 + (i % 2) * 9, v + 10 + i * 11, Vector2i(2, 1))
	if row == 8 and su == 2:
		_note(s, one, u + 28, v + 27, 6)


static func _field(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	match posmod(su * 2 + row, 4):
		0:                                  # 유격장
			for e: Array in [["climbtower", 12, 12, 6, 3], ["logbars", 26, 14, 7, 2], ["ropenet", 40, 14, 5, 1], ["logbars", 12, 30, 7, 2], ["ropenet", 28, 32, 5, 1], ["climbtower", 42, 28, 6, 3]]:
				Airport._put_as(s, one, e[0], u + e[1], v + e[2], Vector2i(e[3], e[4]))
			for i in 9:
				Airport._drop(s, one, "tires", u + 14 + i * 3, v + 46 + i % 2)
		1:                                  # 진지 파기와 전차 언덕
			for e: Array in [[10, 14], [36, 24], [14, 44]]:
				Airport._put_as(s, one, "berm", u + e[0], v + e[1], Vector2i(16, 4))
			_car(s, rng, one, "tank", u + 34, v + 38, Vector2.from_angle(rng.randf() * TAU), 0.95)
			_car(s, rng, one, "apc", u + 50, v + 50, Vector2.from_angle(rng.randf() * TAU), 0.95)
		2:                                  # 야영지
			for i in 8:
				Airport._drop(s, one, "btent", u + 11 + (i % 4) * 12, v + 14 + (i / 4) * 12)
			for i in 3:
				Airport._drop(s, one, "barrel", u + 16 + i * 14, v + 40)
			_pile(s, rng, one, u + 20, v + 42)
			_pile(s, rng, one, u + 40, v + 42)
		_:
			Airport._put_as(s, one, "pillbox", u + 24, v + 24, Vector2i(6, 5) if int(one["face"]) % 2 == 0 else Vector2i(5, 6))
			for i in 9:
				Airport._drop(s, one, ["hedgehog", "wire"][i % 2], u + 14 + i * 4, v + 16 + (i % 3) * 2)
	Airport._trees(s, rng, one, Rect2i(u + 8, v + 48, 48, 10), 0.03)


## 어디에 누가 얼마나 남았는지. 마지막 날에 벌어진 일을 따라가요
static func _people(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	var fate: int = one["fate"]
	var n := 7 if row > 0 and row < 6 else 3
	if fate == LEFT:
		n = 2
	elif fate == INSIDE and zone(one, su, row) in ["B", "D", "C", "M"]:
		n = 14
	elif fate == SIEGE and row <= 1 and absi(su - GATE) <= 3:
		n = 26
	elif fate == BLAST and zone(one, su, row) == "A":
		n = 8
	for i in n:
		var kind := "walker" if row == 0 or rng.randf() < 0.25 else "soldier"
		Airport._foe(s, one, u + rng.randi_range(8, 58), v + rng.randi_range(9, 58), kind + ("~" if rng.randf() < 0.4 else ""))
	for i in 2 if row < 6 else 0:
		var c := Airport.area(one, Rect2i(u + rng.randi_range(9, 57), v + rng.randi_range(10, 57), 1, 1)).position
		if s.is_open(c) and not s.things.has(c):
			Aftermath.body(s, rng, c, "fsoldier" if row > 0 else "fallen")


## 정문 쪽은 콘크리트 담, 나머지 세 면은 철망 울타리. 모퉁이와 두 구역마다 감시탑이 서고, 군데군데 뚫린 틈이 있어요
static func _fences(s: Sector, one: Dictionary) -> void:
	var end := LONG * 64
	var last := DEEP * 64 - 5
	for su in LONG:
		if su % 2 == 0 and su != GATE or su == LONG - 1:
			for v: int in [WALL + 2, last - 4]:
				_stand(s, one, "guardtower", su * 64 + (14 if su < LONG - 1 else 54), v)
	for row in range(2, DEEP, 2):
		for u: int in [4, end - 7]:
			_stand(s, one, "guardtower", u, row * 64 + 40)
	var wall := Airport.area(one, Rect2i(3, WALL, end - 6, 1)).intersection(Rect2i(s.ox, s.oy, 64, 64))
	for y in range(wall.position.y, wall.end.y):
		for x in range(wall.position.x, wall.end.x):
			var c := Vector2i(x, y)
			var u := Airport.local(one, c).x
			if u >= GATE * 64 + 22 and u < GATE * 64 + 42 or one["fate"] == SIEGE and (u >> 6) in [4, 8] and (u & 63) in [30, 31, 32, 33]:
				continue
			if not s.things.has(c):
				Traces.put(s, c, "twall", int(one["face"]) % 2)
	for r: Rect2i in [Rect2i(3, WALL + 1, 1, last - WALL), Rect2i(end - 4, WALL + 1, 1, last - WALL), Rect2i(3, last, end - 6, 1)]:
		Airport._strip(s, one, r, "F")
	for su in LONG:
		if posmod(hash([one["at"], su, "gap"]), 3) == 0:
			Airport._strip(s, one, Rect2i(su * 64 + 24, last, 3, 1), ",")
	# 탄약고를 두른 안쪽 울타리
	var a := 9 * 64 + 6
	var b := end - 13
	var top := 8 * 64 + 6
	var low := DEEP * 64 - 13
	for r: Rect2i in [Rect2i(a, top, b - a, 1), Rect2i(a, low, b - a, 1), Rect2i(a, top, 1, low - top), Rect2i(b, top, 1, low - top + 1)]:
		Airport._strip(s, one, r, "F")
	for su: int in [10, 12]:
		Airport._strip(s, one, Rect2i(su * 64 + 28, top, 6, 1), ".")
	if one["fate"] == BLAST:
		Airport._strip(s, one, Rect2i(11 * 64 + 10, low, 30, 1), ",")
