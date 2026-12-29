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
	"VVSSWWDWWMVVTT",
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
	[["U", Rect2i(2, 8, 4, 2)], ["P", Rect2i(4, 10, 5, 1)], ["L", Rect2i(0, 9, 2, 2)], ["W", Rect2i(6, 8, 2, 1)]],
]
const ZONES := {".": "mil_out", "e": "mil_way", "G": "mil_gate", "Q": "mil_visit", "H": "mil_hq", "D": "mil_parade", "I": "mil_parade", "B": "mil_barracks", "W": "mil_tents", "M": "mil_mess", "Y": "mil_px", "C": "mil_clinic", "F": "mil_homes",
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
		if held(pick):
			plan.sites[gate_key(pick)] = "fort_base"


## 마을에 붙은 작은 군부대는 여덟 구역 넘게 떨어진 길가로 옮겨요. 요새와 다른 장소가 다 정해진 뒤에 하니까 그것들의 자리는 그대로예요
static func _outskirts(plan: Region) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([plan.seed, "outskirts"])
	for old: Vector2i in plan.places.keys().filter(func(k: Vector2i) -> bool: return plan.places[k] == "military" and gap(plan, Rect2i(k, Vector2i.ONE)) < 8.0):
		for i in 20000:
			var key := Vector2i(dice.randi_range(3, Region.SW - 4), dice.randi_range(3, Region.SH - 4))
			if plan.roads_at(key) == 0 or plan.ports.has(key) or plan.lines.has(key) or not Airport._free(plan, key) or Vector2(key - plan.start_key).length() <= 45.0 or gap(plan, Rect2i(key, Vector2i.ONE)) < 8.0:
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
static func _way(plan: Region, one: Dictionary, most: int, long := LONG, gate := GATE) -> Array:
	var out: Array = []
	var at: Vector2i = one["at"]
	var size: Vector2i = one["size"]
	var face: int = one["face"]
	var side := 2 if face % 2 == 0 else 1
	var along := Vector2i.RIGHT if side == 2 else Vector2i.DOWN
	var from: Vector2i = [at, at, at + Vector2i(0, size.y), at + Vector2i(size.x, 0)][face]
	for i in long:
		var k := from + along * i
		if face >= 2 and (not Airport._free(plan, k) or plan.roads_at(k) != 0):
			return []
		out.append([k, side])
	var step: Vector2i = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT][face]
	var k := from + along * gate
	if face < 2:
		k += step
	for i in most:
		if not plan.has(k):
			return []
		if plan.roads_at(k) != 0:
			if face < 2:
				out.append([k, 3 - side])      # 큰길은 구역의 위쪽이나 왼쪽 변에 있어서 거기까지 닿게 해요
			return out if plan.kind_at(k) == Region.WILD and not plan.is_wet(k) else []
		if not Airport._free(plan, k) or plan.ports.has(k) or plan.lines.has(k):
			return []
		out.append([k, 3 - side])
		k += step
	return []


static func title(one: Dictionary) -> String:
	return one["name"]


# ---------------------------------------------------------------- 정문을 지키는 사람들 (forts.gd)

## 정문 안쪽의 검문 구역: 담으로 둘러싸인 네모. x는 구역 안의 u, y는 v
const YARD := Rect2i(9, WALL, 46, 54)
const DOOR := 29                      # 쇠문 여섯 칸이 시작하는 u


## 아직 정문을 지키는 부대인지. 마지막 헬기가 떠난 곳과 탄약고가 터진 곳은 아무도 없어요
static func held(one: Dictionary) -> bool:
	return one["fate"] in [INSIDE, LEFT, SIEGE]


static func gate_key(one: Dictionary) -> Vector2i:
	return Vector2i(Airport.spot(one, GATE * 64 + 32, 96).floor()) / 64


## 정문의 자리에서 deep = 담에서 안쪽으로, along = 구역 안의 u
static func cell(one: Dictionary, deep: int, along: int) -> Vector2i:
	return Airport.area(one, Rect2i(GATE * 64 + along, WALL + deep, 1, 1)).position


## 요새의 모양 (traces.gd의 fort_plan). 검문소와 같은 갈래인데, 검문이 훨씬 까다로워요
static func fort(one: Dictionary) -> Dictionary:
	var f := {"camp": one, "kind": "post", "name": "%s 정문" % one["name"], "rect": Airport.area(one, Rect2i(GATE * 64 + YARD.position.x, YARD.position.y, YARD.size.x, YARD.size.y)), "west": int(one["face"]) % 2 == 1,
		"deep": YARD.size.y, "wide": 44, "first": 0, "leaf": "igate", "mend": "twall", "yard": [14, 12, 38, 40], "crew": [22, 25, 28], "gate": [], "back": [], "posts": [], "lamps": [], "weak": []}
	f["hold"] = f["rect"]
	f["out"] = Vector2i(Airport.turn(one, Vector2(0, -1)).round())
	for i in 6:
		f["gate"].append(cell(one, 0, DOOR + i))
		f["back"].append(cell(one, YARD.size.y - 1, DOOR + i))
	f["box"] = cell(one, -2, 31)
	f["note"] = cell(one, 12, 30)
	f["stop"] = Airport.spot(one, GATE * 64 + 38.5, 52.5)                    # 노란 네모 (칸)
	f["stop2"] = Airport.spot(one, GATE * 64 + 38.0, 64 + 59.5)
	for a: int in [14, 15, 16]:
		f["weak"].append(cell(one, 0, a))
	for e: Array in [[-23, 17], [-33, 45], [11, 15], [11, 48], [38, 15], [38, 48]]:
		f["lamps"].append(cell(one, e[0], e[1]))
	# 검문병 둘, 기관총 사수 둘, 감시탑의 저격수 넷, 문 안쪽과 뒷문의 보초
	for e: Array in [[-3, 36, "", 1], [-3, 40, "", 1], [-1, 25, "mg", 1], [-1, 38, "mg", 1], [3, 20, "tower", 1], [3, 43, "tower", 1], [49, 12, "tower", -1], [49, 51, "tower", -1],
			[2, 28, "", 1], [2, 35, "", 1], [22, 24, "", 1], [25, 39, "", 1], [48, 27, "", -1], [48, 36, "", -1], [33, 23, "", 1], [33, 40, "", 1]]:
		f["posts"].append([cell(one, e[0], e[1]), e[2], Vector2(f["out"]) * float(e[3])])
	return f


# ---------------------------------------------------------------- 도면

## 전차 주차장의 담이 서는 u (왼쪽, 오른쪽). 바깥 울타리와 순찰로는 비켜요
static func _park(su: int) -> Vector2i:
	return Vector2i(su * 64 + (13 if su == 0 else 8), su * 64 + (55 if su == LONG - 1 else 61))


## 막사 단지의 머리 건물이 정문 쪽에 있는지
static func _head(su: int, row: int) -> bool:
	return (su + row) % 2 == 0


static func zone(one: Dictionary, su: int, row: int) -> String:
	if row < 0 or su < 0 or row >= DEEP or su >= LONG:
		return "."
	if one.has("grid"):                  # 해군기지의 뭍 (harbor.gd)
		return one["grid"][row][su] if row < one["grid"].size() else "."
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
	if what == "G" and not avenue:             # 정문 안쪽의 검문 구역은 담까지 온통 콘크리트
		return Airport.KERB if lu >= YARD.position.x and lu < YARD.end.x and v >= WALL and v < YARD.end.y else (Airport.ROAD if w >= 57 and lu < 7 else Airport.GRASS)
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
		"D": return DIRT if lu >= 4 and lu < 60 else Airport.GRASS
		"I":
			var far := Vector2(lu - 33.5, w - 35.5).length()
			return Airport.GRASS if far < 11.0 else (Airport.ROAD if far < 22.0 else Airport.GRASS)
		"T":
			var span := _park(su)
			if u < span.x or u > span.y or w < 8 or w > 61:
				return Airport.GRASS
			return DIRT if (w < 21 or w > 48) and lu > (span.x & 63) and u < span.y else Airport.APRON
		"V":
			return Airport.APRON if lu >= 9 and lu < 62 and w >= 9 and w < 61 else Airport.GRASS
		"W":                                 # 자갈 위에 널빤지 길
			if lu < 9 or lu > 61 or w < 9 or w > 61:
				return Airport.GRASS
			return Airport.KERB if lu >= 34 and lu < 37 or w >= 34 and w < 37 else DIRT
		"S", "O":
			return Airport.APRON if lu >= 8 and lu < 62 and w >= 8 and w < 62 else Airport.GRASS
		"K", "h":
			if row == 5:
				return Airport.APRON if u >= 8 and u < end - 8 else Airport.GRASS
			return Airport.APRON if lu >= 2 and lu < 62 and w >= 6 else (DIRT if w < 5 else Airport.GRASS)
		"B":                                 # 막사 사이의 보도
			var in_ := w if _head(su, row) else 71 - w      # 머리 건물 쪽에서 잰 깊이
			if lu >= 27 and lu < 44 and in_ >= 38 and in_ < 52:
				return Airport.LOT           # 점호를 받던 마당
			return Airport.KERB if lu >= 9 and lu < 62 and in_ >= 23 and in_ < 26 or lu >= 34 and lu < 37 and in_ >= 23 or lu in [24, 25, 45, 46] and in_ >= 23 else Airport.GRASS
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
				"T":
					var span := _park(su)
					for i in (span.y - span.x - 3) / 7:          # 호 바닥의 그늘과 궤도 자국
						for w: float in [12.0, 49.0]:
							add.call(span.x + 3 + i * 7.0, v + w, 5.0, 9.0, Color(0.1, 0.07, 0.03, 0.3))
							for k: float in [1.0, 3.2]:
								add.call(span.x + 3 + i * 7.0 + k, v + (w if w < 30.0 else 40.0), 0.75, 18.0, Color(0.12, 0.09, 0.05, 0.38))
				"W":
					for i in 18:
						add.call(u + 34, v + 9.4 + i * 3.0, 3.0, 0.14, Color(0.25, 0.18, 0.1, 0.5))
				"V":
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
					if row == 0:                 # 정지선과, 걸어온 사람이 서는 노란 네모
						add.call(u + 22, v + 45, 20.0, 1.1, Airport.WHITE)
						for e: Array in [[36.0, 50.0, 5.0, 0.3], [36.0, 54.7, 5.0, 0.3], [36.0, 50.0, 0.3, 5.0], [40.7, 50.0, 0.3, 5.0], [37.6, 51.6, 0.6, 1.4], [38.8, 51.6, 0.6, 1.4]]:
							add.call(u + e[0], v + e[1], e[2], e[3], Airport.AMBER)
						for i in 7:
							add.call(u + 22.5 + i * 1.6, v + 58, 0.8, 3.4, Airport.AMBER)
					else:
						for e: Array in [[36.0, 57.6, 4.0, 0.3], [36.0, 61.0, 4.0, 0.3], [36.0, 57.6, 0.3, 3.7], [39.7, 57.6, 0.3, 3.7]]:      # 안쪽 문 앞의 네모
							add.call(u + e[0], v + e[1], e[2], e[3], Airport.AMBER)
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
	if one["fate"] != LEFT and not one.has("grid"):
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
	fill(s, rng, one)


## 구역 하나를 글자에 맞게 채워요
static func fill(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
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
		"B": _barracks(s, rng, one, su, row, u, v)
		"W": _tents(s, rng, one, su, u, v)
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
		"T": _tanks(s, rng, one, su, u, v)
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
			Airport._put_as(s, one, "armyfuel", u + 12, v + 50, Vector2i(8, 2))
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


## 울타리 바깥. 살겠다고 몰려온 사람들의 차와, 불통 둘레에 모여 친 천막
static func _outside(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int) -> void:
	Airport._trees(s, rng, one, Rect2i(u + 2, 8, 60, 42), 0.05 if absi(su - GATE) > 2 else 0.01)
	if absi(su - GATE) > 2:
		return
	for i in 5:
		_car(s, rng, one, "any", u + 8 + i * 11, 2 + (i % 2) * 6, Vector2(1, rng.randf_range(-0.2, 0.2)), 0.75)
	for e: Array in [[14, 26], [34, 38], [50, 22]]:
		var at := Vector2i(u + e[0] + rng.randi_range(-2, 2), e[1] + rng.randi_range(-2, 2))
		Airport._drop(s, one, "barrel", at.x, at.y)
		for k: Vector2i in [Vector2i(-6, -1), Vector2i(4, -3), Vector2i(-1, 5), Vector2i(1, -7)]:
			if rng.randf() < 0.8:
				Airport._drop(s, one, "tent", at.x + k.x, at.y + k.y)
		for k in 5:
			Airport._drop(s, one, ["luggage", "trash", "stroller", "pot", "mattress"][k], at.x + rng.randi_range(-4, 4), at.y + rng.randi_range(-3, 4))


## 정문 앞: 엇갈린 방호벽 사이로 천천히 꺾어 들어와, 높은 담 사이에 갇힌 채로 정지선에 서요
static func _approach(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int) -> void:
	for lu: int in [20, 43]:
		_razor(s, one, Rect2i(u + lu, 24, 1, 40))
		for v in range(8, 24, 2):
			Airport._drop(s, one, "hedgehog", u + lu, v)
	for i in 3:
		for x in 11:
			Airport._drop(s, one, "jersey", u + (22 if i % 2 == 0 else 31) + x, 11 + i * 10)
	for v in range(47, 60):              # 차가 서는 줄과 사람이 걷는 줄을 갈라요
		Airport._drop(s, one, "jersey", u + 34, v)
	for v: int in [48, 56]:
		for lu: int in [41, 42]:
			Airport._drop(s, one, "wire", u + lu, v)
	for e: Array in [["board", 23, 7, "shoot"], ["board", 40, 7, "check"], ["board", 35, 46, "check"], ["board", 22, 46, "shoot"]]:
		Airport._drop(s, one, e[0], u + e[1], e[2], {"word": e[3], "text": SIGNS[0 if e[3] == "check" else 1]})
	Airport._put_as(s, one, "searchtable", u + 36, 57, Vector2i(4, 1))
	Themes.over(s, Airport.area(one, Rect2i(u + 39, 60, 3, 1)).position, "detector", int(one["face"]) % 2, 1, 1)
	_stand(s, one, "towerlamp", u + 17, 44)
	_stand(s, one, "towerlamp", u + 45, 34)
	# 담 바깥: 빼앗은 차를 세워 둔 곳과, 못 들어간 사람들
	for i in 10:
		_car(s, rng, one, ["car", "van", "suv", "compact", "pickup"][i % 5], u + 48 + (i % 5) * 3, 36 + (i / 5) * 12, Vector2(0, 1), 0.7)
	for lu in range(46, 62):
		if lu % 5 != 0:
			Airport._drop(s, one, "wire", u + lu, 30)
	for i in 12:
		Airport._drop(s, one, "bodybag", u + 5 + (i % 6) * 2, 36 + (i / 6) * 4)
	for i in 5:
		Airport._drop(s, one, "cross", u + 5 + i * 3, 48)
	for i in 3:
		Airport._drop(s, one, "crater", u + 7 + i * 4, 54, {"n": i % 2})
	# 멈추지 않은 차. 유리와 탄피가 그대로예요
	_car(s, rng, one, "pickup", u + 27, 38, Vector2(0.25, 1), 1.0)
	_car(s, rng, one, "bus" if not held(one) else "car", u + 37, 16, Vector2(-0.12, 1), 1.0)
	_car(s, rng, one, "van", u + 26, 5, Vector2(0.1, 1), 0.8)
	for i in 9:
		Airport._drop(s, one, ["shells", "blood", "glass"][i % 3], u + 25 + rng.randi_range(-2, 5), 35 + rng.randi_range(0, 7), {"n": i % 2})
	_scatter(s, rng, one, u, 0, ["luggage", "blood", "trash"], 8)


const SIGNS: Array[String] = [
	"흰 글씨로 쓴 커다란 표지판\n\n정지선에서 멈출 것. 시동을 끄고 내릴 것.\n무기는 집어넣고, 노란 네모 안에 한 사람씩 설 것.\n\n검문 중에 움직이면 쏨.\n물린 자국을 숨기면 쏨.\n차 밑까지 봄.",
	"붉은 글씨로 쓴 커다란 표지판\n\n여기부터 군사 구역.\n허락 없이 정지선을 넘으면 사살함.\n\n경고 사격은 한 번.\n밤에는 그것도 없음.",
]


## 콘크리트 담 위에 둥글게 감은 철조망. r을 따라 한 칸씩
static func _razor(s: Sector, one: Dictionary, r: Rect2i, skip: Array = []) -> void:
	var w := Airport.area(one, r)
	var turned := 0 if w.size.x > w.size.y else 1
	var box := w.intersection(Rect2i(s.ox, s.oy, 64, 64))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var p := Airport.local(one, Vector2i(x, y))
			if not (p.x if r.size.x > r.size.y else p.y) in skip:
				Plants.put(s, Vector2i(x, y), "rwall", turned)


## 정문: 담과 쇠문 뒤에 또 담으로 막은 마당. 문을 지나도 뒷문까지는 못 나가요
static func _gate(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	var flat := int(one["face"]) % 2
	var live := held(one) and Era.traced()
	var y0 := YARD.position.y
	var y1 := YARD.end.y - 1
	var x0 := u + YARD.position.x
	var x1 := u + YARD.end.x - 1
	# 안쪽 담. 앞쪽 담은 _fences가 세워요
	var door := range(u + DOOR, u + DOOR + 6)
	_razor(s, one, Rect2i(x0, y0 + 1, 1, y1 - y0))
	_razor(s, one, Rect2i(x1, y0 + 1, 1, y1 - y0))
	_razor(s, one, Rect2i(x0 + 1, y1, x1 - x0 - 1, 1), door if live else door + range(u + 38, u + 43))
	for lu: int in [20, 43]:
		_razor(s, one, Rect2i(u + lu, 64, 1, WALL - 64))
	if live:
		for i in 6:
			for v2: int in [y0, y1]:
				Traces.put(s, Airport.area(one, Rect2i(u + DOOR + i, v2, 1, 1)).position, "igate", flat, {"owner": 1})
	# 문 앞의 기관총 자리와 문을 낀 콘크리트 탑
	for lu: int in [25, 38]:
		Airport._drop(s, one, "nest", u + lu, WALL - 2)
		for d: int in [-1, 1]:
			Airport._drop(s, one, "hesco", u + lu + d, WALL - 2)
			Airport._drop(s, one, "hesco", u + lu + d, WALL - 1)
	Airport._drop(s, one, "offer", u + 31, WALL - 2)
	_stand(s, one, "gatetower", u + 23, WALL + 2)
	_stand(s, one, "gatetower", u + 37, WALL + 2)
	for e: Array in [[20, 3], [43, 3], [12, 49], [51, 49]]:
		Airport._drop(s, one, "mtower", u + e[0], WALL + e[1])
	for lu: int in [12, 47]:
		Airport._put_as(s, one, "pillbox", u + lu, v + 8, Vector2i(6, 5) if flat == 0 else Vector2i(5, 6))
	for e: Array in [[18, 26], [44, 26]]:
		Airport._put_as(s, one, "sentrybox", u + e[0], v + e[1], Vector2i(2, 2))
	Airport._put_as(s, one, "wedge", u + 35, v + 12, Vector2i(8, 2))
	Airport._put_as(s, one, "boomgate", u + 23, v + 27, Vector2i(8, 1))
	Airport._put_as(s, one, "kennel", u + 11, v + 17, Vector2i(6, 3))
	Airport._put_as(s, one, "conex", u + 45, v + 17, Vector2i(7, 3))
	# 차를 세워 놓고 뒤지는 지붕, 짐을 쏟는 탁자
	Themes.over(s, Airport.area(one, Rect2i(u + 26, v + 31, 12, 8)).position, "searchroof", flat, 1, 10)
	Airport._put_as(s, one, "searchtable", u + 40, v + 33, Vector2i(4, 1))
	for e: Array in [["cone", 25, 30], ["cone", 38, 30], ["cone", 25, 39], ["cone", 38, 39], ["genset", 50, 23], ["crates", 48, 23], ["crates", 47, 24], ["drum", 11, 22], ["drum", 12, 22], ["lightpost", 21, 14], ["lightpost", 42, 14], ["bodybag", 11, 25], ["bodybag", 13, 25]]:
		Airport._drop(s, one, e[0], u + e[1], v + e[2])
	for p: Vector2i in [Vector2i(14, 14), Vector2i(47, 14), Vector2i(14, 41), Vector2i(47, 41)]:
		_stand(s, one, "towerlamp", u + p.x, v + p.y)
	_house(s, rng, one, Rect2i(u + 11, v + 29, 10, 10), "armyhall", 1)
	_house(s, rng, one, Rect2i(u + 45, v + 29, 8, 10), "armyhall", 1)
	Airport._put_as(s, one, "domegreen", u + 13, v + 44, Vector2i(6, 11))
	Airport._put_as(s, one, "domegreen", u + 45, v + 44, Vector2i(6, 11))
	for i in 5:
		Airport._drop(s, one, "sand", u + 23 + i, v + 45)
		Airport._drop(s, one, "sand", u + 36 + i, v + 45)
	_car(s, rng, one, "tank", u + 25, v + 50, Vector2(0, -1), 0.3 if live else 0.9)
	_car(s, rng, one, "apc", u + 38, v + 50, Vector2(0, -1), 0.3 if live else 0.8)
	for i in 8:
		Airport._drop(s, one, "shells", u + rng.randi_range(22, 41), WALL - 1 + rng.randi_range(-2, 8))
	_pile(s, rng, one, u + 22, v + 42)
	_pile(s, rng, one, u + 42, v + 42)
	if live:                             # 지키는 사람이 있는 곳의 것들은 임자가 있어요
		for c: Vector2i in s.things:
			if not Traces.THINGS[s.things[c]["id"]].has("flat"):
				s.things[c]["owner"] = 1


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
		# 연병장에 친 격리 구역: 철조망 안에 큰 천막이 두 줄, 어귀에 씻는 컨테이너
		for i in 8:
			Airport._put_as(s, one, "dometent", u + 8 + (i % 4) * 13, v + 12 + (i / 4) * 12, Vector2i(11, 6))
		for x in range(6, 60):
			if absi(x - 32) > 2:
				Airport._drop(s, one, "wire", u + x, v + 9)
				Airport._drop(s, one, "wire", u + x, v + 34)
		Airport._put_as(s, one, "washbox", u + 8, v + 36, Vector2i(6, 3))
		_stand(s, one, "towerlamp", u + 18, v + 36)
		for i in 6:
			Airport._drop(s, one, "cot", u + 24 + i * 3, v + 20)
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


## 막사 단지: 머리 건물 하나와 마주 보는 긴 건물 둘이 점호장을 둘러싸요. 옆 단지와는 앞뒤가 바뀌어요
static func _barracks(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	var near := _head(su, row)
	var at := func(w: int, deep: int) -> int: return v + (w if near else 72 - w - deep)      # 머리 건물 쪽에서 잰 자리
	_house(s, rng, one, Rect2i(u + 9, at.call(10, 13), 52, 13), "barracks", 3)
	_house(s, rng, one, Rect2i(u + 9, at.call(27, 34), 14, 34), "barracks", 3 + su % 2)
	_house(s, rng, one, Rect2i(u + 47, at.call(27, 34), 14, 34), "barracks", 4 - su % 2)
	_stand(s, one, "gazebo", u + 27, at.call(29, 5))
	for i in 2:
		Airport._put_as(s, one, "pullup", u + 38, at.call(29 + i * 3, 1), Vector2i(6, 1))
	Airport._put_as(s, one, "flagpole", u + 32, at.call(53, 2), Vector2i(2, 2))
	for e: Array in [["lightpost", 26, 36], ["lightpost", 44, 36], ["lightpost", 26, 54], ["lightpost", 44, 54], ["laundry", 28, 57], ["laundry", 29, 57], ["laundry", 41, 57], ["laundry", 42, 57], ["bucket", 43, 58]]:
		Airport._drop(s, one, e[0], u + e[1], at.call(e[2], 1))
	for i in 9:                          # 마지막 점호. 군장이 줄을 맞춰 남았어요
		if rng.randf() < 0.7:
			Airport._drop(s, one, "luggage", u + 29 + (i % 3) * 5, at.call(41 + (i / 3) * 4, 1))
	_car(s, rng, one, "jeep", u + 35, at.call(59, 1), Vector2(1, 0), 0.7)
	_scatter(s, rng, one, u, v, ["trash", "luggage", "blood"], 5)
	for i in 2:
		_pile(s, rng, one, u + rng.randi_range(33, 37), v + rng.randi_range(26, 45))


## 천막 막사: 소대마다 천막 한 무리, 그 사이의 흙 방벽과 대피호, 씻는 곳, 널빤지 길, 조명탑. 철조망으로 둘렀어요
static func _tents(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int, v: int) -> void:
	for lu in range(9, 62):              # 둘레의 철조망. 널빤지 길로 드나들어요
		if absi(lu - 35) > 3:
			for w: int in [8, 62]:
				Airport._drop(s, one, "wire", u + lu, v + w)
	var tan_ := "dometent"
	for q in 4:
		var x := u + (10 if q % 2 == 0 else 38)
		var y := v + (10 if q < 2 else 38)
		var kind: String = [tan_, "domegreen", "domegreen", tan_][(q + su) % 4]
		if (q + su) % 2 == 0:
			# 세로로 나란히 선 천막 셋과, 그 뒤의 살림
			for i in 3:
				Airport._put_as(s, one, kind, x + i * 8, y, Vector2i(6, 11))
				if i < 2:
					for k in 7:
						Airport._drop(s, one, "sand", x + 6 + i * 8, y + 2 + k)
			Airport._put_as(s, one, "duckbunker", x, y + 14, Vector2i(6, 3))
			Airport._put_as(s, one, "washbox", x + 8, y + 14, Vector2i(6, 3))
			Airport._put_as(s, one, "watercart", x + 16, y + 14, Vector2i(3, 2))
			for i in 4:
				Airport._drop(s, one, "laundry", x + 1 + i, y + 20)
			for i in 3:
				Airport._drop(s, one, "bucket" if i == 1 else "crates", x + 9 + i * 3, y + 20)
		else:
			# 마주 보는 천막 넷 가운데의 마당. 한 채는 밥 먹는 큰 천막
			Airport._put_as(s, one, kind, x, y, Vector2i(11, 6))
			Airport._put_as(s, one, kind, x + 12, y, Vector2i(11, 6))
			Airport._put_as(s, one, kind, x, y + 15, Vector2i(11, 6))
			Airport._put_as(s, one, "peaktent", x + 12, y + 15, Vector2i(10, 6))
			for e: Array in [["barrel", 10, 10], ["table", 13, 10], ["table", 14, 10], ["pot", 12, 9], ["crates", 7, 11], ["genset", 1, 9], ["cot", 17, 10], ["lightpost", 21, 10]]:
				Airport._drop(s, one, e[0], x + e[1], y + e[2])
			_pile(s, rng, one, x + 15, y + 12)
	for i in 21:                         # 무리와 무리 사이의 흙 방벽
		if i != 10:
			Airport._drop(s, one, "hesco", u + 11 + i, v + 33)
			Airport._drop(s, one, "hesco", u + 39 + i, v + 37)
	for p: Vector2i in [Vector2i(32, 31), Vector2i(37, 38)]:
		_stand(s, one, "towerlamp", u + p.x, v + p.y)
	_scatter(s, rng, one, u, v, ["trash", "luggage", "blood", "bodybag"], 8)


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
	Rig.stand(s, rng, Airport.spot(one, u + 45.0, v + 29.5), Vector2(Airport.turn(one, Vector2(1, 0))))      # 초대형 트레일러와 견인차
	var full := 0.25 if one["fate"] == LEFT else 0.72
	for i in 8:
		if rng.randf() < full:
			_car(s, rng, one, ["armytruck", "armytruck", "jeep"][rng.randi_range(0, 2)], u + 14 + i * 6, v + 18, Vector2(0, 1), 0.7)
		if rng.randf() < full:
			_car(s, rng, one, ["jeep", "armytruck", "apc", "ambulance"][rng.randi_range(0, 3)], u + 14 + i * 6, v + 42 - 1, Vector2(0, 1), 0.7)
	Airport._put_as(s, one, "conex", u + 52, v + 28, Vector2i(7, 3))
	_stand(s, one, "towerlamp", u + 11, v + 28)
	for i in 5:
		Airport._drop(s, one, "tires" if i % 2 else "drum", u + 40 + i * 3, v + 53)
	Airport._pile(s, one, u + 42, v + 56, {"part": 3, "scrap": 5}, false)
	Airport._pile(s, one, u + 48, v + 56, {"fuel": 2}, false)


## 전차 주차장: 철조망을 얹은 담 안에, 흙둑으로 두른 호가 두 줄로 마주 봐요. 몇 개에는 위장망을 쳤어요
static func _tanks(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int, v: int) -> void:
	var span := _park(su)
	var door := range(v + 31, v + 39)
	_razor(s, one, Rect2i(span.x, v + 8, span.y - span.x + 1, 1))
	_razor(s, one, Rect2i(span.x, v + 61, span.y - span.x + 1, 1))
	_razor(s, one, Rect2i(span.x, v + 9, 1, 52), door)
	_razor(s, one, Rect2i(span.y, v + 9, 1, 52), door if su < LONG - 1 else [])
	var full := 0.35 if one["fate"] == LEFT else 0.86
	var n := (span.y - span.x - 3) / 7
	for side in 2:
		var w := 12 if side == 0 else 49
		for i in n + 1:
			var x := span.x + 1 + i * 7
			Airport._put_as(s, one, "pitberm", x, v + w, Vector2i(2, 9))
			if i == n:
				continue
			Airport._put_as(s, one, "pitback", x + 1, v + (10 if side == 0 else 58), Vector2i(7, 2))
			if (i + side * 2 + su) % 4 == 1:
				var r := Airport.area(one, Rect2i(x + 2, v + w, 5, 9))
				Themes.over(s, r.position, "camonet", 0 if r.size.x > r.size.y else 1, 0, 9)
			if rng.randf() < full:
				var odd := rng.randf()
				_car(s, rng, one, "tank" if odd < 0.68 else ("apc" if odd < 0.88 else "spg"), x + 4, v + w + 4, Vector2(0, 1 if side == 0 else -1), 0.88)
	# 가운데 마당: 급유차, 포탄, 정비 자재
	var mid := (span.x + span.y) / 2
	Airport._put_as(s, one, "armyfuel", mid - 12, v + 26, Vector2i(8, 2))
	Airport._put_as(s, one, "shellrack", mid - 2, v + 26, Vector2i(4, 2))
	Airport._put_as(s, one, "shellrack", mid + 4, v + 26, Vector2i(4, 2))
	Airport._put_as(s, one, "conex", mid + 10, v + 26, Vector2i(7, 3))
	Airport._put_as(s, one, "sentrybox", span.x + 2, v + 40, Vector2i(2, 2))
	Airport._put_as(s, one, "sentrybox", span.x + 2, v + 28, Vector2i(2, 2))
	for i in 4:
		Airport._drop(s, one, "jersey", span.x + 6, v + 28 + i)
	for p: int in [span.x + 4, span.y - 5]:
		for w: int in [23, 45]:
			_stand(s, one, "towerlamp", p, v + w)
	for i in 5:
		Airport._drop(s, one, ["tires", "drum", "crates"][i % 3], mid - 8 + i * 4, v + 43)
	_pile(s, rng, one, mid, v + 30)
	_pile(s, rng, one, mid + 6, v + 41)


## 포 진지: 흙둑으로 뒤와 옆을 두른 호마다 견인포나 발사차 한 문
static func _guns(s: Sector, rng: RandomNumberGenerator, one: Dictionary, row: int, u: int, v: int) -> void:
	for i in 3:
		var at := u + 7 + i * 19 + (1 if i else 0)
		for w: int in [14, 36]:
			var long := Vector2i(3, 9) if row == 10 else Vector2i(3, 8)
			Airport._put_as(s, one, "pitberm", at + 1, v + w, Vector2i(2, 9))
			Airport._put_as(s, one, "pitberm", at + 10, v + w, Vector2i(2, 9))
			Airport._put_as(s, one, "pitback", at + 3, v + w - 2, Vector2i(7, 2))
			Airport._put_as(s, one, "rocketrig" if row == 10 else "howitzer", at + 5, v + w, long)
		Airport._put_as(s, one, "shellrack", at + 13, v + 30, Vector2i(2, 4))
		for x in 3:
			Airport._drop(s, one, "crates", at + 13 + x, v + 20)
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
		Airport._put_as(s, one, "armyfuel", u + 12 + i * 12, v + 42, Vector2i(8, 2))
	for i in 10:
		Airport._drop(s, one, "drum", u + 38 + (i % 5) * 3, v + 25 + (i / 5) * 3)
	for i in 4:
		Airport._pile(s, one, u + 14 + i * 9, v + 48, {"fuel": 2}, false)
	_car(s, rng, one, "armytruck", u + 46, v + 54, Vector2(1, 0), 0.5)


static func _pads(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, u: int, v: int) -> void:
	var at := pads(v >> 6)
	if su % 2:
		_car(s, rng, one, "helicopter", u + at[3].x - 0.5, v + at[3].y - 0.5, Vector2(1, 1), 0.7)      # 빈자리에만 서요
	Airport._put_as(s, one, "armyfuel", u + 28, v + 32, Vector2i(8, 2))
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
			for e: Array in [["domegreen", 11, 13, 11, 6], ["domegreen", 11, 23, 11, 6], ["peaktent", 26, 12, 10, 6], ["domegreen", 41, 13, 6, 11], ["domegreen", 50, 13, 6, 11], ["duckbunker", 26, 32, 6, 3], ["watercart", 36, 32, 3, 2]]:
				Airport._put_as(s, one, e[0], u + e[1], v + e[2], Vector2i(e[3], e[4]))
			for i in 3:
				Airport._drop(s, one, ["barrel", "table", "pot"][i], u + 29 + i, v + 24 + i % 2)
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
	if su == GATE and row <= 1 and held(one) and Era.traced():      # 정문은 산 사람들이 지켜요. 앞길에는 그들이 쏜 것들만
		for i in 9 if row == 0 else 0:
			var at := Airport.area(one, Rect2i(u + rng.randi_range(22, 42), rng.randi_range(4, 40), 1, 1)).position
			if s.is_open(at) and not s.things.has(at):
				Aftermath.body(s, rng, at, "fallen")
		return
	if fate == LEFT:
		n = 2
	elif fate == INSIDE and zone(one, su, row) in ["B", "D", "C", "M"]:
		n = 14
	elif fate == SIEGE and row <= 1 and absi(su - GATE) in [2, 3]:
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
	front(s, one)
	_sides(s, one)


## 정문 쪽의 콘크리트 담
static func front(s: Sector, one: Dictionary) -> void:
	var end := LONG * 64
	var wall := Airport.area(one, Rect2i(3, WALL, end - 6, 1)).intersection(Rect2i(s.ox, s.oy, 64, 64))
	for y in range(wall.position.y, wall.end.y):
		for x in range(wall.position.x, wall.end.x):
			var c := Vector2i(x, y)
			var u := Airport.local(one, c).x
			if u >= GATE * 64 + DOOR and u < GATE * 64 + DOOR + 6 or one["fate"] == SIEGE and (u >> 6) in [4, 8] and (u & 63) in [30, 31, 32, 33]:
				continue
			if not s.things.has(c):
				Plants.put(s, c, "rwall", int(one["face"]) % 2)


static func _sides(s: Sector, one: Dictionary) -> void:
	var end := LONG * 64
	var last := DEEP * 64 - 5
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
