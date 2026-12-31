class_name Lab
extends RefCounted
## 마을 다섯 곳 밑의 지하 연구소. 좀비 바이러스가 여기서 나왔어요.
## 땅 위에는 마을에서 조금 떨어진 허름한 집(hovel) 한 채뿐이고, 그 집의 가구 밑에 뚜껑이 있어요 (labs.gd).
## 땅속의 자리는 지하철이 쓰는 줄(-340 ~ -5)과 지도 사이의 빈 네 줄 가운데 y = -3 이에요. 연구소마다 구역 셋:
##   들머리   지하실 → 철문 → 군인들의 초소 → 계단통      본동   구역 둘을 이어 붙인 128×64칸
## 본동의 방은 연구소마다 길의 모양(HALLS)이 다르고, 길 옆에 방을 채워 넣어요. 두 구역이 같은 계산을 두 번 해서 제 칸만 가져가요.
## 이 파일은 다른 스레드에서도 돌아가니까 노드를 건드리면 안 돼요.

const S := 64
const ROW := -3
const COUNT := 5
const FIRST := 80                    # 바닥의 종류 (Sector.paving)
enum { CELLAR = 80, GUARD, STAIRS, HALL_A, HALL_B, HALL_C, HALL_D, HALL_E, CLEAN, RED, DARK, GREEN, ARMS, QUARTER, CORE }
const LOOKS := [
	{"floor": "floor_bare", "tint": "6e5c48", "wall": "tunnel", "paint": "5d5043", "cap": "2a241d"},
	{"floor": "floor_bare", "tint": "8d9184", "wall": "labarmy", "paint": "7c8470", "cap": "33382c"},
	{"floor": "floor_bare", "tint": "848a86", "wall": "labarmy", "paint": "7c8470", "cap": "33382c"},
	{"floor": "floor_gloss", "tint": "cfe0d4", "wall": "labgreen", "paint": "cfded2", "cap": "4c6656"},
	{"floor": "floor_gloss", "tint": "c9c2b2", "wall": "labred", "paint": "d2c8ba", "cap": "6a4438"},
	{"floor": "floor_gloss", "tint": "dbe4ea", "wall": "labwhite", "paint": "dfe6ea", "cap": "5d7480"},
	{"floor": "floor_bare", "tint": "a5a89c", "wall": "labarmy", "paint": "8b927e", "cap": "3a4032"},
	{"floor": "floor_gloss", "tint": "8a98ac", "wall": "labdark", "paint": "54627a", "cap": "232b3a"},
	{"floor": "floor_tile", "tint": "e8eef0", "wall": "labwhite", "paint": "dfe6ea", "cap": "5d7480"},
	{"floor": "floor_tile", "tint": "d8b8ac", "wall": "labred", "paint": "d2c8ba", "cap": "6a4438"},
	{"floor": "floor_gloss", "tint": "68768c", "wall": "labdark", "paint": "54627a", "cap": "232b3a"},
	{"floor": "floor_tile", "tint": "b4ccba", "wall": "labgreen", "paint": "cfded2", "cap": "4c6656"},
	{"floor": "floor_bare", "tint": "8f927f", "wall": "labarmy", "paint": "8b927e", "cap": "3a4032"},
	{"floor": "floor_vinyl", "tint": "c8c0ae", "wall": "labwhite", "paint": "dfe6ea", "cap": "5d7480"},
	{"floor": "floor_marble", "tint": "e4ecf0", "wall": "labwhite", "paint": "e8f0f4", "cap": "3e6a7c"},
]

## 연구소 다섯의 성격. 군인들은 이 이름으로 불렀고, 문서에도 이 이름만 나와요
const NAMES: Array[String] = ["온실", "마구간", "요람", "대장간", "서고"]
const TITLES: Array[String] = ["배양동", "사육동", "격리 병동", "병기 시험동", "기록 보관동"]
## 길과 정해진 방. lobby = 계단에서 내려서는 곳(왼쪽 벽 가운데가 계단), halls = 복도, core = 중심실, door = 그 문 칸들, big = 가운데 큰 홀
const PLANS := [
	{"lobby": Rect2i(3, 26, 11, 12), "halls": [Rect2i(14, 30, 10, 4), Rect2i(24, 12, 76, 4), Rect2i(24, 48, 76, 4), Rect2i(24, 16, 4, 32), Rect2i(96, 16, 4, 32), Rect2i(28, 30, 15, 4), Rect2i(82, 30, 14, 4)],
		"big": Rect2i(43, 23, 39, 18), "core": Rect2i(103, 21, 21, 22), "door": [Vector2i(100, 31), Vector2i(101, 31), Vector2i(102, 31), Vector2i(100, 32), Vector2i(101, 32), Vector2i(102, 32)]},
	{"lobby": Rect2i(3, 4, 11, 12), "halls": [Rect2i(14, 8, 110, 4), Rect2i(26, 12, 4, 48), Rect2i(56, 12, 4, 48), Rect2i(86, 12, 4, 48)],
		"big": Rect2i(0, 0, 0, 0), "core": Rect2i(102, 38, 22, 22), "door": [Vector2i(90, 48), Vector2i(91, 48), Vector2i(92, 48), Vector2i(90, 49), Vector2i(91, 49), Vector2i(92, 49)], "way": Rect2i(93, 47, 9, 4)},
	{"lobby": Rect2i(3, 26, 11, 12), "halls": [Rect2i(14, 30, 4, 4), Rect2i(18, 14, 90, 4), Rect2i(18, 46, 90, 4), Rect2i(18, 18, 4, 28), Rect2i(62, 18, 4, 28), Rect2i(104, 18, 4, 28)],
		"big": Rect2i(0, 0, 0, 0), "core": Rect2i(111, 22, 14, 20), "door": [Vector2i(108, 31), Vector2i(109, 31), Vector2i(110, 31), Vector2i(108, 32), Vector2i(109, 32), Vector2i(110, 32)]},
	{"lobby": Rect2i(3, 50, 11, 11), "halls": [Rect2i(14, 54, 62, 4), Rect2i(44, 4, 4, 50), Rect2i(48, 30, 74, 4)],
		"big": Rect2i(54, 6, 64, 18), "core": Rect2i(98, 41, 26, 20), "door": [Vector2i(108, 34), Vector2i(109, 34), Vector2i(108, 35), Vector2i(109, 35), Vector2i(108, 36), Vector2i(109, 36)], "way": Rect2i(106, 37, 6, 4), "join": Rect2i(84, 24, 4, 6)},
	{"lobby": Rect2i(3, 4, 11, 12), "halls": [Rect2i(14, 8, 22, 4), Rect2i(32, 12, 4, 40), Rect2i(36, 48, 32, 4), Rect2i(64, 8, 4, 40), Rect2i(68, 8, 32, 4), Rect2i(96, 12, 4, 40)],
		"big": Rect2i(0, 0, 0, 0), "core": Rect2i(106, 40, 18, 20), "door": [Vector2i(100, 48), Vector2i(101, 48), Vector2i(102, 48), Vector2i(100, 49), Vector2i(101, 49), Vector2i(102, 49)], "way": Rect2i(103, 47, 3, 4)},
]
## 방의 종류: 연구소마다 앞의 것일수록 많아요
const ROOMS := [
	["tanks", "chem", "tanks", "genome", "ward", "tanks", "cryo", "office", "store", "chem", "tanks", "bunks", "morgue"],
	["cages", "cages", "chem", "cages", "feed", "surgery", "cages", "office", "morgue", "store", "cages", "bunks", "chem"],
	["ward", "ward", "surgery", "ward", "chem", "cryo", "ward", "office", "morgue", "ward", "bunks", "store", "chem"],
	["range", "guard", "store", "surgery", "guard", "power", "cages", "store", "office", "bunks", "guard", "chem", "power"],
	["server", "archive", "server", "cryo", "office", "server", "archive", "genome", "cryo", "store", "server", "bunks", "chem"],
]
const FLOOR_OF := {"tanks": GREEN, "chem": CLEAN, "genome": CLEAN, "ward": RED, "cryo": DARK, "office": QUARTER, "store": GUARD, "bunks": QUARTER, "morgue": RED, "cages": RED, "feed": GUARD, "surgery": CLEAN,
	"range": ARMS, "guard": ARMS, "power": GUARD, "server": DARK, "archive": QUARTER, "armory": ARMS, "chief": QUARTER, "wash": CLEAN}
## 방마다 있는 것들 [흔한 놈, 둘째, 셋째]
const WHO := {"tanks": ["glass", "spitter", "doctor"], "chem": ["doctor", "suit", "spitter"], "genome": ["doctor", "glass", "suit"], "ward": ["screamer", "patient", "hunter"], "cryo": ["glass", "suit", "doctor"],
	"office": ["doctor", "doctor", "suit"], "store": ["soldier", "suit", "spitter"], "bunks": ["soldier", "doctor", "soldier"], "morgue": ["patient", "hunter", "glass"], "cages": ["hunter", "hunter", "patient"],
	"feed": ["hunter", "doctor", "spitter"], "surgery": ["patient", "doctor", "screamer"], "range": ["heavy", "soldier", "soldier"], "guard": ["soldier", "heavy", "soldier"], "power": ["suit", "spitter", "soldier"],
	"server": ["glass", "suit", "doctor"], "archive": ["doctor", "screamer", "suit"], "armory": ["heavy", "heavy", "soldier"], "chief": ["heavy", "screamer", "doctor"], "wash": ["suit", "soldier", "suit"], "core": ["heavy", "hunter", "spitter"]}

## 계단통: 아파트 비상계단처럼 좁은 층계참마다 꺾이며 내려가요 (그림과 높이는 lab_relief.gd)
const STAIR := Vector2i(18, 20)       # 맨 위 층계참의 자리 (들머리 구역 안의 칸)
const RUN := 3.0                      # 계단 한 줄의 길이 (칸)
const FLIGHTS := 14                   # 줄의 수 = 층의 수
const FALL := 60.0                    # 한 줄이 내려가는 깊이 (화면의 픽셀)
const DEPTH := FALL * FLIGHTS
const FOYER := Rect2i(53, 55, 8, 7)   # 맨 밑의 방
const HOLE := Vector2i(57, 58)        # 그 바닥에서 본동으로 내려가는 구멍
## 층계참의 구석에 놓인 것 (연구소마다 다르게)
const CORNERS: Array[Array] = [["lbtank", "lbbarrel"], ["lbbarrel", "lbcrate"], ["lbtankb", "lbcrate"], ["lbcrate", "lbbarrel"], ["lbcryo", "lbfridge"]]

static var homes: Array[Vector2i] = []      # 연구소 → 그 위의 허름한 집 (지금 지도의 것. Subway.above가 물어봐요)


# ---------------------------------------------------------------- 자리 (지도를 만들 때 한 번)

## 연구소의 왼쪽 구역 (들머리)
static func gate_key(i: int) -> Vector2i:
	return Vector2i(6 + 8 * i, ROW)


## 본동의 왼쪽 구역
static func main_key(i: int) -> Vector2i:
	return Vector2i(8 + 8 * i, ROW)


## 이 구역이 몇 번째 연구소의 것인지. 아니면 -1
static func slot_of(key: Vector2i) -> int:
	if key.y != ROW or key.x < 6 or not posmod(key.x - 6, 8) in [0, 2, 3]:
		return -1
	var i := (key.x - 6) >> 3
	return i if i < COUNT else -1


static func slot_at(cell: Vector2i) -> int:
	return slot_of(Vector2i(cell.x >> 6, cell.y >> 6))


## 들머리(지하실부터 계단통까지)인지
static func is_gate(key: Vector2i) -> bool:
	return slot_of(key) >= 0 and posmod(key.x - 6, 8) == 0


static func has(plan: Region, key: Vector2i) -> bool:
	var i := slot_of(key)
	return i >= 0 and i < plan.labs.size()


static func look(code: int) -> Dictionary:
	return LOOKS[code - FIRST] if code >= FIRST and code - FIRST < LOOKS.size() else {}


## 땅속 칸 위의 허름한 집 자리
static func above(cell: Vector2i) -> Vector2i:
	var i := slot_at(cell)
	return homes[i] * S + Vector2i(32, 32) if i >= 0 and i < homes.size() else Vector2i(clampi(cell.x, 0, Region.SW * S - 1), 0)


## plan.labs: [{"town"(마을의 번호), "name", "key"(허름한 집의 구역), "theme", "cure"}]
static func claim(plan: Region) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, "labs"])
	var home := plan.home_town()
	var small: Array[int] = []
	for i in plan.towns.size():
		if int(plan.towns[i]["rank"]) == 0 and i != home:
			small.append(i)
	for i in range(small.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var was := small[i]
		small[i] = small[k]
		small[k] = was
	var themes := [0, 1, 2, 3, 4]
	for i in range(4, 0, -1):
		var k := rng.randi_range(0, i)
		var was: int = themes[i]
		themes[i] = themes[k]
		themes[k] = was
	# 서로 멀리 떨어진 마을부터. 자리가 모자라면 조금씩 가까워도 돼요
	for far: int in [80, 60, 40, 20, 0]:
		for t in small:
			if plan.labs.size() >= COUNT:
				break
			var town: Dictionary = plan.towns[t]
			var at := Vector2i(town["x"], town["y"])
			if plan.labs.any(func(l: Dictionary) -> bool: return int(l["town"]) == t or Vector2(at - Vector2i(l["key"])).length() < far):
				continue
			var key := _lot(plan, town, rng)
			if key.x < 0:
				continue
			plan.sites[key] = "hovel"
			plan.labs.append({"town": t, "name": town["name"], "key": key, "theme": themes[plan.labs.size()], "cure": false})
	if not plan.labs.is_empty():
		plan.labs[rng.randi_range(0, plan.labs.size() - 1)]["cure"] = true
	homes.assign(plan.labs.map(func(l: Dictionary) -> Vector2i: return l["key"]))


## 뚜껑이 없는 허름한 집들. 겉모습도 방 안의 옷장도 똑같아서, 낡은 집만 찾아다녀서는 어느 것이 진짜인지 몰라요.
## 연구소가 있는 마을 곁에는 다른 방향으로 둘, 나머지 작은 마을 곁에는 셋 가운데 둘꼴로 하나씩. 다른 자리를 다 잡은 뒤에 놓아서 아무것도 안 밀려나요
static func decoys(plan: Region) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, "decoys"])
	for t in plan.towns.size():
		var town: Dictionary = plan.towns[t]
		if int(town["rank"]) > 0 or plan.labs.is_empty():
			continue
		var at := Vector2i(town["x"], town["y"])
		var ways := {}
		for l in plan.labs:
			if int(l["town"]) == t:
				ways[Trail.way(at, l["key"])] = true
		for n in 2 if not ways.is_empty() else int(rng.randf() < 0.67):
			var key := _lot(plan, town, rng, ways)
			if key.x >= 0:
				plan.sites[key] = "hovel"
				ways[Trail.way(at, key)] = true


## 허름한 집을 놓을 자리: 마을 가장자리에서 한두 구역 떨어진, 길도 물도 없는 빈 땅
static func _lot(plan: Region, town: Dictionary, rng: RandomNumberGenerator, taken := {}) -> Vector2i:
	var from := Vector2i(town["x"], town["y"])
	var r := int(town["r"])
	for d in range(r + 1, r + 9):
		var some: Array[Vector2i] = []
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				var key := from + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == d and _free(plan, key) and (taken.is_empty() or not taken.has(Trail.way(from, key))):
					some.append(key)
		if not some.is_empty():
			return some[rng.randi_range(0, some.size() - 1)]
	return Vector2i(-1, -1)


static func _free(plan: Region, key: Vector2i) -> bool:
	if key.x < 3 or key.y < 3 or key.x > Region.SW - 4 or key.y > Region.SH - 4 or plan.kind_at(key) != Region.WILD or plan.is_wet(key) or plan.roads_at(key) != 0:
		return false
	for d: Dictionary in [plan.places, plan.sites, plan.ports, plan.venues, plan.lines, plan.ways, plan.canals, plan.rails, plan.sewers]:
		if d.has(key):
			return false
	for g: Dictionary in plan.grands:
		if Rect2i(g["at"], g["size"]).grow(1).has_point(key):
			return false
	if plan.relief != null and plan.relief.rect.grow(64).intersects(Rect2i(key * S, Vector2i(S, S))):
		return false
	return plan.rockiness(key.x * 64 + 32, key.y * 64 + 32) < 4 and plan.ash_at(key) == 0 and Vector2(key - plan.start_key).length() > 4.0


static func lab_at(plan: Region, key: Vector2i) -> Dictionary:
	var i := slot_of(key)
	return plan.labs[i] if i >= 0 and i < plan.labs.size() else {}


## 이 지상 구역에 허름한 집이 있으면 몇 번째 연구소의 것인지. 없으면 -1
static func over(plan: Region, key: Vector2i) -> int:
	for i in plan.labs.size():
		if plan.labs[i]["key"] == key:
			return i
	return -1


static func place_name(plan: Region, key: Vector2i) -> String:
	var one := lab_at(plan, key)
	if one.is_empty():
		return ""
	return "지하 초소" if is_gate(key) else "지하 연구소 · %s" % NAMES[one["theme"]]


# ---------------------------------------------------------------- 오르내리는 곳

## 지하실의 사다리와 계단통 밑의 계단, 본동 로비의 계단
static func ladder_cell(i: int) -> Vector2i:
	return gate_key(i) * S + Vector2i(29, 2)


static func holes(i: int) -> Array[Vector2i]:
	var o := gate_key(i) * S
	return [o + HOLE, o + HOLE + Vector2i.RIGHT]


static func ups(plan: Region, i: int) -> Array[Vector2i]:
	var r: Rect2i = PLANS[plan.labs[i]["theme"]]["lobby"]
	var o := main_key(i) * S + r.position + Vector2i(r.size.x / 2 - 1, 0)
	return [o, o + Vector2i(1, 0)]


## 철문의 두 칸
static func gate_cells(i: int) -> Array[Vector2i]:
	var o := gate_key(i) * S
	return [o + Vector2i(31, 7), o + Vector2i(32, 7)]


## 계단통 밑과 로비를 잇는 계단의 건너편. 아니면 (-1, -1)
static func partner(plan: Region, stair: Vector2i) -> Vector2i:
	var i := slot_at(stair)
	if i < 0 or i >= plan.labs.size():
		return Vector2i(-1, -1)
	var a := holes(i)
	var b := ups(plan, i)
	if stair in a:
		return b[a.find(stair)]
	return a[b.find(stair)] if stair in b else Vector2i(-1, -1)


# ---------------------------------------------------------------- 계단통의 모양

## j째 층계참 (0 = 초소와 같은 높이, FLIGHTS = 맨 밑)
static func pad(j: int) -> Rect2i:
	var step := int(RUN) + 2
	return Rect2i(STAIR + Vector2i.ONE * step * (j / 2) + Vector2i(step * (j & 1), 0), Vector2i(2, 2))


## n째 계단 (1부터). 홀수는 +x로, 짝수는 +y로 내려가요
static func leg(n: int) -> Rect2i:
	var from := pad(n - 1).position
	return Rect2i(from + Vector2i(2, 0), Vector2i(int(RUN), 2)) if n & 1 else Rect2i(from + Vector2i(0, 2), Vector2i(2, int(RUN)))


# ---------------------------------------------------------------- 들머리

static func build(plan: Region, key: Vector2i) -> Sector:
	var i := slot_of(key)
	var one: Dictionary = plan.labs[i]
	var s := Sector.new(key)
	s.tiles.fill(" ")
	s.kind = Region.WILD
	s.town = -1
	s.built = true
	s.tier = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, i, key.x, "lab"])
	if is_gate(key):
		_gatehouse(s, rng, one, i)
	else:
		_main(s, plan, one, i, key.x - main_key(i).x)
	return s


static func _fill(s: Sector, r: Rect2i, code: int) -> void:
	Subway._fill(s, r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, code)


static func _gatehouse(s: Sector, rng: RandomNumberGenerator, one: Dictionary, i: int) -> void:
	_fill(s, Rect2i(29, 2, 6, 5), CELLAR)
	_fill(s, Rect2i(31, 7, 2, 1), GUARD)
	_fill(s, Rect2i(30, 8, 4, 3), GUARD)
	_fill(s, Rect2i(14, 11, 36, 8), GUARD)
	_fill(s, Rect2i(3, 4, 10, 8), QUARTER)          # 막사
	_fill(s, Rect2i(3, 13, 10, 7), ARMS)            # 무기 손질하는 방
	_fill(s, Rect2i(51, 4, 10, 8), QUARTER)         # 초소장의 방
	_fill(s, Rect2i(51, 13, 10, 7), GUARD)          # 창고
	for c: Vector2i in [Vector2i(13, 11), Vector2i(13, 16), Vector2i(50, 11), Vector2i(50, 16)]:
		s.tiles[c.y * S + c.x] = "d"
		s.paving[c.y * S + c.x] = GUARD
	_fill(s, Rect2i(STAIR.x, STAIR.y - 1, 2, 1), GUARD)
	for j in FLIGHTS + 1:
		_fill(s, pad(j), STAIRS)
		if j > 0:
			_fill(s, leg(j), STAIRS)
	_fill(s, FOYER, STAIRS)
	# 계단의 바깥 끝에는 난간. 벽 쪽은 허공이 아니라 벽이에요
	for y in range(STAIR.y, S):
		for x in S:
			if not LabRelief.on_path(x, y) and (LabRelief.on_path(x, y - 1) and not FOYER.has_point(Vector2i(x, y - 1)) or LabRelief.on_path(x - 1, y) and not FOYER.has_point(Vector2i(x - 1, y))):
				s.tiles[y * S + x] = "f"
				s.paving[y * S + x] = STAIRS
				Traces.put(s, Vector2i(s.ox + x, s.oy + y), "labrail")
	# 지하실
	Plants.put(s, ladder_cell(i), "ladderup")
	_furn(s, rng, 34, 2, "crates")
	_furn(s, rng, 34, 3, "rack", 1)
	_put(s, 29, 5, "tires")
	_put(s, 29, 6, "trash")
	_put(s, 34, 5, "bucket")
	for c in gate_cells(i):
		s.things[c] = {"id": "labgate", "rot": 0, "under": "f", "need": "labcard", "end": c.x & 1 == 0}
		s.set_tile(c, "J")
	# 초소: 모래주머니를 두른 길목과 기관총
	for x: int in [22, 23, 24, 25, 26, 37, 38, 39, 40, 41]:
		_put(s, x, 14, "sand", 0)
	for q: Vector2i in [Vector2i(27, 13), Vector2i(36, 13)]:
		_put(s, q.x, q.y, "nest", 0)
	for q: Vector2i in [Vector2i(16, 12), Vector2i(17, 12), Vector2i(47, 12), Vector2i(46, 12)]:
		_put(s, q.x, q.y, "crates", 0)
	_big(s, 22, 17, "lbconsole")
	_big(s, 44, 17, "lbconsole")
	_big(s, 15, 17, "lbcrate")
	_big(s, 48, 17, "lbcrate")
	_big(s, 28, 17, "lbturret")
	_big(s, 35, 17, "lbturret")
	for x: int in [3, 6, 9]:
		_big(s, x, 4, "lbbunk")
		_furn(s, rng, x, 10, "locker")
	_furn(s, rng, 11, 10, "firstaid")
	for x: int in [3, 6]:
		_big(s, x, 13, "lbrack")
	_furn(s, rng, 9, 13, "gunrack")
	_furn(s, rng, 11, 13, "armyrack")
	_big(s, 5, 17, "lbtable")
	_furn(s, rng, 54, 4, "desk")
	_furn(s, rng, 56, 4, "cabinet")
	_furn(s, rng, 60, 5, "bed", 1)
	_big(s, 58, 10, "lbboard")
	for q: Vector2i in [Vector2i(52, 14), Vector2i(54, 14), Vector2i(56, 14), Vector2i(59, 14), Vector2i(59, 17), Vector2i(57, 18)]:
		_big(s, q.x, q.y, "lbcrate" if (q.x + q.y) % 3 else "lbbarrel")
	_furn(s, rng, 52, 18, "pallet")
	# 층계참의 바깥 구석에 쌓아 둔 것 (지나갈 자리는 남아요)
	for j in range(1, FLIGHTS):
		if Region._hash(j * 5 + one["theme"], i * 3 + 1) % 3 == 0:
			var q := pad(j).position + (Vector2i(1, 0) if j & 1 else Vector2i(0, 1))
			_big(s, q.x, q.y, CORNERS[one["theme"]][j % 2])
	for q: Vector2i in [Vector2i(54, 60), Vector2i(60, 56), Vector2i(60, 60)]:
		_big(s, q.x, q.y, "lbcrate" if q.y == 60 else "lbbarrel")
	# 계단통 밑: 본동으로 내려가는 계단
	for c in holes(i):
		s.set_tile(c, "v")
		s.things[c] = {"id": "mhole", "rot": 0, "n": 0}
		s.things.erase(c + Vector2i.DOWN)
		s.things[c + Vector2i.DOWN] = {"id": "mstep", "rot": 0}
	for q: Vector2i in [Vector2i(20, 16), Vector2i(33, 16), Vector2i(42, 12), pad(3).position, leg(6).position, pad(9).position, pad(12).position + Vector2i.RIGHT, Vector2i(56, 61)]:
		Subway._dead(s, rng, q.x, q.y)
	_note(s, 56, 7, GATE_NOTES[one["theme"]])
	_note(s, 7, 8, BUNK_NOTES[i % BUNK_NOTES.size()])
	# 군인들도 다 변했어요. 아래로 갈수록 많아요
	for q: Array in [[18, 14], [24, 17], [33, 13], [40, 16], [45, 14], [30, 17], [6, 8], [9, 7], [8, 16], [55, 8], [55, 16]]:
		_foe(s, q[0], q[1], "soldier")
	_foe(s, 32, 17, "heavy")
	_foe(s, 58, 8, "heavy")
	for n in range(2, FLIGHTS + 1):                   # 계단마다 하나씩
		var at := leg(n).position + (Vector2i(1, n % 3 / 2) if n & 1 else Vector2i(n % 3 / 2, 1))
		_foe(s, at.x, at.y, "heavy" if n % 5 == 1 else "soldier")
	_foe(s, 58, 60, "soldier")
	Subway._shell(s)
	# 계단통은 위아래가 다 뚫려 있어서 칸마다 벽을 세우지 않아요. 벽은 통째로 그려요 (lab_relief.gd)
	for y in range(STAIR.y, S):
		for x in S:
			if s.tiles[y * S + x] == "w" and (y > STAIR.y or x > 13 and x < 50):
				s.tiles[y * S + x] = " "


## 나선 계단이던 때에 저장한 들머리인지 (world.gd의 _cook이 새로 지어요)
static func stale(s: Sector, key: Vector2i) -> bool:
	return is_gate(key) and s.tiles[STAIR.y * S + STAIR.x] != "f"


static func _put(s: Sector, x: int, y: int, id: String, rot := 0) -> void:
	Traces.put(s, Vector2i(s.ox + x, s.oy + y), id, rot)


static func _big(s: Sector, x: int, y: int, id: String, lay := 0) -> bool:
	return Plants.put(s, Vector2i(s.ox + x, s.oy + y), id, lay)


static func _furn(s: Sector, rng: RandomNumberGenerator, x: int, y: int, id: String, rot := 0) -> void:
	Subway._furn(s, rng, x, y, id, rot)


static func _note(s: Sector, x: int, y: int, text: String) -> void:
	Traces.put(s, Vector2i(s.ox + x, s.oy + y), "note", 0, {"text": text})


## 넷째 값이 있으면 무작위로 빠지지 않고 꼭 나와요 (main.gd의 _activate)
static func _foe(s: Sector, x: int, y: int, kind: String) -> void:
	var c := Vector2i(s.ox + x, s.oy + y)
	if s.has(c) and s.tile_at(c) == "f":
		s.foes.append([c.x, c.y, kind if Zombie.KINDS.has(kind) else "soldier", 1])


# ---------------------------------------------------------------- 본동의 배치 (128×64칸)

## {"code": 칸마다 바닥(0 = 바위), "door": 칸들, "gates": [[칸들, 돌린 방향]], "rooms": [{"r", "kind", "door"(문 칸), "in"(안쪽 방향)}]}
static func layout(theme: int, salt: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([salt, theme, "rooms"])
	var p: Dictionary = PLANS[theme]
	var code := PackedByteArray()
	code.resize(128 * S)
	var hall := HALL_A + theme
	var cut := func(r: Rect2i, c: int) -> void:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				code[y * 128 + x] = c
	cut.call(p["lobby"], hall)
	for r: Rect2i in p["halls"]:
		cut.call(r, hall)
	for id: String in ["way", "join"]:
		if p.has(id):
			cut.call(p[id], hall)
	var big: Rect2i = p["big"]
	if big.has_area():
		cut.call(big, [GREEN, RED, RED, ARMS, DARK][theme])
	cut.call(p["core"], CORE)
	var doors := {}
	var rooms: Array[Dictionary] = []
	var free := func(r: Rect2i) -> bool:
		if r.position.x < 2 or r.position.y < 2 or r.end.x > 126 or r.end.y > 62:
			return false
		for y in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				if code[y * 128 + x] != 0:
					return false
		return true
	for h: Rect2i in p["halls"] + ([p["way"]] if p.has("way") else []):
		var flat := h.size.x > h.size.y
		for side in 2:
			var at := (h.position.x if flat else h.position.y) + rng.randi_range(0, 2)
			var stop := h.end.x if flat else h.end.y
			while at < stop - 4:
				var made := false
				var wide := rng.randi_range(8, 14)
				for w: int in [wide, 11, 8, 6]:
					for deep: int in [12, 10, 9, 7, 5]:
						if made:
							break
						# 문은 방의 한가운데쯤, 복도와 맞닿은 데에
						var r := Rect2i(at, h.position.y - 1 - deep if side == 0 else h.end.y + 1, w, deep) if flat else Rect2i(h.position.x - 1 - deep if side == 0 else h.end.x + 1, at, deep, w)
						var mid := at + w / 2
						if mid >= stop - 1 or deep > rng.randi_range(8, 13) or not free.call(r):
							continue
						var door := Vector2i(mid, h.position.y - 1 if side == 0 else h.end.y) if flat else Vector2i(h.position.x - 1 if side == 0 else h.end.x, mid)
						rooms.append({"r": r, "door": door, "in": (Vector2i.UP if side == 0 else Vector2i.DOWN) if flat else (Vector2i.LEFT if side == 0 else Vector2i.RIGHT), "kind": ""})
						for y in range(r.position.y, r.end.y):
							for x in range(r.position.x, r.end.x):
								code[y * 128 + x] = 1
						made = true
						at += w + 1
				if not made:
					at += 1
	# 로비 옆은 소독실, 가장 먼 방은 무기고, 가운데쯤의 방은 소장실이에요
	var from := Vector2(p["lobby"].get_center())
	var order := range(rooms.size())
	order.sort_custom(func(a: int, b: int) -> bool: return from.distance_squared_to(rooms[a]["r"].get_center()) < from.distance_squared_to(rooms[b]["r"].get_center()))
	if order.size() > 8:
		rooms[order[0]]["kind"] = "wash"
		var pick := func(lo: int, hi: int, kind: String) -> void:
			var best := -1
			for q in range(lo, hi):
				if rooms[order[q]]["kind"] == "" and (best < 0 or rooms[order[q]]["r"].get_area() > rooms[order[best]]["r"].get_area()):
					best = q
			rooms[order[best]]["kind"] = kind
		pick.call(order.size() * 3 / 4, order.size(), "armory")
		pick.call(order.size() / 2, order.size() * 3 / 4, "chief")
	var n := 0
	for q in rooms.size():
		var one := rooms[q]
		if one["kind"] == "":
			one["kind"] = ROOMS[theme][n % ROOMS[theme].size()]
			n += 1
		var r: Rect2i = one["r"]
		cut.call(r, int(FLOOR_OF[one["kind"]]))
		code[one["door"].y * 128 + one["door"].x] = hall
		if one["kind"] != "armory":
			doors[one["door"]] = true
	var gates := []
	var locked: Array[Vector2i] = []
	locked.assign(p["door"])
	for c in locked:
		code[c.y * 128 + c.x] = hall
	var along: bool = locked[0].y == locked[1].y and locked[1].x == locked[2].x - 1       # 문 앞길이 옆으로 난 곳
	gates.append([[locked[1], locked[4]] if along else [locked[2], locked[3]], 1 if along else 0])
	for one in rooms:
		if one["kind"] == "armory":
			gates.append([[one["door"]], 1 if one["in"].y == 0 else 0])
	return {"code": code, "doors": doors, "gates": gates, "rooms": rooms, "core": p["core"], "big": big, "lobby": p["lobby"], "hall": hall}


## 한 연구소를 통째로 그려 두고 제 구역의 칸만 가져가요
static func _main(s: Sector, plan: Region, one: Dictionary, i: int, half: int) -> void:
	var theme: int = one["theme"]
	var p := layout(theme, hash([plan.seed, i]))
	var code: PackedByteArray = p["code"]
	for y in S:
		for x in S:
			var c := code[y * 128 + x + half * S]
			if c > 0:
				s.tiles[y * S + x] = "d" if p["doors"].has(Vector2i(x + half * S, y)) else "f"
				s.paving[y * S + x] = c
				continue
			for dy in range(maxi(0, y - 1), mini(S - 1, y + 1) + 1):
				for dx in range(maxi(0, x + half * S - 1), mini(127, x + half * S + 1) + 1):
					if code[dy * 128 + dx] > 0:
						s.tiles[y * S + x] = "w"
	for g: Array in p["gates"]:
		for c: Vector2i in g[0]:
			var at := Vector2i(s.ox - half * S + c.x, s.oy + c.y)
			if s.has(at):
				s.set_tile(at, "J")
				s.things[at] = {"id": "labgate", "rot": g[1], "under": "f", "need": "redcard", "end": c == g[0][-1]}
	if half == 0:
		for c in ups(plan, i):
			s.set_tile(c, "^")
			s.things[c] = {"id": "mup", "rot": 0, "n": 0}
	var f := LabFit.new(s, half * S, p, theme, hash([plan.seed, i, "fit"]))
	f.fill(one)


# ---------------------------------------------------------------- 허름한 집 (땅 위)

static func hovel_plan(key: Vector2i) -> Dictionary:
	var at := key * S + Vector2i(22 + absi(key.x) % 9, 22 + absi(key.y) % 9)
	return {"rect": Rect2i(at, Vector2i(22, 19)), "house": Rect2i(at + Vector2i(6, 4), Vector2i(9, 7)), "trap": at + Vector2i(6, 4)}


## 다 쓰러져 가는 외딴집. 뚜껑은 구석의 옷장 밑에 있어요 (labs.gd가 옷장이 치워졌는지 봐요)
static func lay_hovel(s: Sector, rng: RandomNumberGenerator) -> void:
	var p := hovel_plan(s.key)
	var o: Vector2i = p["rect"].position
	var r: Rect2i = p["house"]
	Traces._clear(s, p["rect"].grow(-1))
	Buildings.build(s, rng, r, "hovel", 1)
	var b: Dictionary = s.buildings[-1]
	b.merge({"face": "clapboard", "paint": "857963", "top": "3f372e"}, true)
	for k: String in b["rooms"]:                     # 칠이 다 벗겨진 방
		for q: Array in b["rooms"][k]:
			q[4] = "shack"
	hide(s, p["trap"])
	var yard := [["bath", 3, 5], ["tires", 17, 5], ["bucket", 5, 12], ["laundry", 17, 9], ["studpier", 2, 14], ["stud", 3, 14], ["stud", 4, 14], ["stud", 16, 14], ["studpier", 18, 14], ["trash", 7, 13], ["trash", 15, 12],
		["slab", 18, 12], ["patch", 3, 9], ["patch", 3, 10], ["drum", 16, 3], ["fridge", 4, 3], ["cinder", 12, 15], ["cross", 19, 3]]
	for q: Array in yard:
		var more := {"n": rng.randi_range(0, Traces.THINGS[q[0]]["var"] - 1)} if Traces.THINGS[q[0]].has("var") else {}
		Traces.put(s, o + Vector2i(q[1], q[2]), q[0], 0, more)
	Traces.put(s, o + Vector2i(10, 16), "board", 0, {"text": HOVEL_SIGNS[posmod(hash([s.key.x, s.key.y, "sign"]), HOVEL_SIGNS.size())]})
	s._add_vehicle(rng, "pickup", o + Vector2i(19, 16), 0.3, 1.0)


## 구석 칸에 옷장을 세우고, 그 앞이 막혀 있으면 틔워요
static func hide(s: Sector, c: Vector2i) -> void:
	s.set_tile(c, "u")
	s.furniture[c] = {"type": "wardrobe", "rot": 0, "items": {}, "searched": false}
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i(1, 1)]:
		if s.tile_at(c + d) == "u":
			s.furniture.erase(c + d)
			s.set_tile(c + d, "f")


# ---------------------------------------------------------------- 글

const HOVEL_SIGNS: Array[String] = [
	"삐뚤빼뚤한 글씨\n\n개 조심.\n\n개집은 어디에도 없다.",
	"비에 번진 팻말\n\n팝니다. 아무 때나 아무 값에나.\n\n전화번호가 있던 자리만 깨끗하게 긁어 냈다.",
	"못으로 박은 나무판\n\n돌아가시오. 여긴 볼 게 없소.",
	"페인트로 쓴 글씨\n\n우물 물 마시지 말 것.\n\n마당에는 우물이 없다.",
	"작은 팻말\n\n사유지. 들어오면 쏜다.\n\n글씨가 지나치게 반듯하다.",
]
const GATE_NOTES: Array[String] = [
	"초소 근무 일지\n\n3일째. 아래에서 올라오는 유리 깨지는 소리가 멎지 않는다.\n식물 냄새가 난다. 여긴 지하 구십 미터다.\n\n5일째. 온실에서 올라온 사람은 아무도 들이지 말라는 명령.\n올라온 사람이 문 앞에서 내 이름을 불렀다.",
	"초소 근무 일지\n\n마구간의 사육사 넷이 교대 시간에 안 올라왔다.\n빈 우리의 수를 셌다. 어제는 셋, 오늘은 열하나.\n\n밑에서 뛰는 소리가 난다. 네 발로 뛴다.",
	"초소 근무 일지\n\n요람의 환자들이 밤마다 같은 시각에 한꺼번에 운다.\n의사 말로는 우는 게 아니라 부르는 거란다.\n누구를 부르냐고 물었더니 대답을 안 했다.",
	"초소 근무 일지\n\n대장간에서 새 방호복이 올라왔다. 물려도 안 뚫린다고 한다.\n시험에 쓴 사람은 어디 갔느냐고 묻자 그건 네 등급이 아니란다.\n\n내일은 우리 차례다.",
	"초소 근무 일지\n\n서고의 서버는 끄지 말 것. 불도 끄지 말 것.\n전기는 앞으로 이십 년은 나온다고 했다. 사람이 이십 년을 버틸 거라고는 안 했다.\n\n안에서 누가 문을 두드린다. 박자가 정확하다.",
]
const BUNK_NOTES: Array[String] = [
	"침대 밑의 편지\n\n여보, 나는 잘 있어. 창고를 지키는 일이라 심심할 만큼 편해.\n창고 이름은 말 못 해. 마을 사람들도 여기 뭐가 있는지 몰라.\n\n부치지 않은 편지가 열두 통 더 있다.",
	"카드 뒷면에 쓴 점수\n\n김 상병 +40, 데이브 -15, 나 -25.\n\n마지막 판에는 점수 대신 이렇게 적혀 있다. 데이브가 카드를 먹었다.",
	"접힌 메모\n\n출입증 잃어버린 놈은 자수해라. 마을 술집에 갔던 거 다 안다.\n그걸 누가 줍기라도 하면 우린 전부 군법 회의다.",
]


# ---------------------------------------------------------------- 그림 (iso_view.gd가 불러요)

## 마룻바닥의 쇠뚜껑
static func lid(v: IsoView, c: Vector2i) -> void:
	var q := func(x: float, y: float) -> Vector2: return v._iso_t(c.x + x, c.y + y)
	v._m.poly(PackedVector2Array([q.call(0.08, 0.08), q.call(0.92, 0.08), q.call(0.92, 0.92), q.call(0.08, 0.92)]), Color("2a2a28"))
	v._m.poly(PackedVector2Array([q.call(0.14, 0.14), q.call(0.86, 0.14), q.call(0.86, 0.86), q.call(0.14, 0.86)]), Color("6b716e"))
	for i in 4:
		var t := 0.24 + i * 0.17
		v._m.line(q.call(0.2, t), q.call(0.8, t), Color("858c88"), 1.6)
	v._m.line(q.call(0.62, 0.5), q.call(0.78, 0.5), Color("d0a02c"), 3.0)
	v._m.line(q.call(0.14, 0.86), q.call(0.86, 0.86), Color(0, 0, 0, 0.45), 1.6)


const GATE_UP := 88.0

## 두꺼운 쇠문. 열리면 문틀만 남아요
static func draw_gate(v: IsoView, c: Vector2i, t: Dictionary, a: float) -> void:
	var turn := int(t.get("rot", 0)) == 1
	var red: bool = t.get("need", "") == "redcard"
	var shut: bool = t["id"] in ["labgate", "spangate"]
	var from := v._m.cols.size()
	var box := func(a0: float, b0: float, a1: float, b1: float, z0: float, z1: float, col: Color) -> void:
		if turn:
			v._slab(c.x + b0, c.y + a0, c.x + b1, c.y + a1, z0, z1, col)
		else:
			v._slab(c.x + a0, c.y + b0, c.x + a1, c.y + b1, z0, z1, col)
	var steel := Color("5e6a70") if red else Color("666c5e")
	if shut:
		box.call(0.0, 0.34, 1.0, 0.66, 0.0, GATE_UP, steel)
		var face := func(k: float, z: float) -> Vector2:
			return (v._iso_t(c.x + 0.66, c.y + k) if turn else v._iso_t(c.x + k, c.y + 0.66)) - Vector2(0, z)
		var tone := Color.WHITE.darkened(0.22 if turn else 0.0)
		for z: float in [10.0, 66.0]:              # 위아래의 위험 띠
			v._m.poly(PackedVector2Array([face.call(0.0, z + 11), face.call(1.0, z + 11), face.call(1.0, z), face.call(0.0, z)]), Color("26282a") * tone)
			for i in 4:
				var k := i * 0.25
				v._m.poly(PackedVector2Array([face.call(k + 0.1, z + 11), face.call(minf(k + 0.22, 1.0), z + 11), face.call(k + 0.12, z), face.call(k, z)]), (Color("c8382c") if red else Color("d8a820")) * tone)
		v._m.poly(PackedVector2Array([face.call(0.08, 60), face.call(0.92, 60), face.call(0.92, 26), face.call(0.08, 26)]), steel.lightened(0.12) * tone)
		v._m.line(face.call(0.08, 60), face.call(0.92, 60), steel.lightened(0.4), 1.4)
		if t.get("end", false):
			v._m.poly(PackedVector2Array([face.call(0.62, 52), face.call(0.82, 52), face.call(0.82, 34), face.call(0.62, 34)]), Color("1c2022"))
			v._m.poly(PackedVector2Array([face.call(0.65, 50), face.call(0.79, 50), face.call(0.79, 46), face.call(0.65, 46)]), Color("ff4a38"))
		else:
			v._m.circle(face.call(0.5, 43), 8.0, Color("30363a"))
			v._m.circle(face.call(0.5, 43), 5.5, steel.lightened(0.25))
	else:
		box.call(0.0, 0.3, 0.12, 0.7, 0.0, GATE_UP, steel)
	if t.get("end", false):
		box.call(0.9, 0.26, 1.0, 0.74, 0.0, GATE_UP + 5, steel.darkened(0.15))
	if a < 1.0:
		for i in range(from, v._m.cols.size()):
			v._m.cols[i].a *= a


# ---------------------------------------------------------------- 무기고

## 무기고의 바닥에 늘어놓는 것. 연구소마다 다른 총이 나와요
static func arm(f: LabFit, r: Rect2i, c: Vector2i, theme: int) -> void:
	var at: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(0, 1), Vector2i(-2, 0), Vector2i(2, 1), Vector2i(0, -1), Vector2i(-1, 2), Vector2i(1, 2), Vector2i(-2, 2), Vector2i(2, -1), Vector2i(-2, -2), Vector2i(3, 0), Vector2i(-3, 1), Vector2i(0, 3)]:
		if r.has_point(c + d) and f._open(c.x + d.x, c.y + d.y):
			at.append(c + d)
	var all := Proto.piles(theme)
	for i in mini(all.size(), at.size()):
		f.drop(at[i].x, at[i].y, all[i], i > 0)
