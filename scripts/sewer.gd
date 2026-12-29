class_name Sewer
extends RefCounted
## 하수도: 크고 오래된 도시 여섯 곳의 밑에만 있어요. 도시마다 벽과 물빛, 방, 맨 끝에 숨은 자리가 달라요.
##   그레이하버 옛 벽돌 하수도   아이언턴 공장 폐수로   레드필드 빗물 터널   스톤크릭 돌 지하 수로   메이플턴 증기 배관 통로   포그헤이븐 밀물 수로
## 땅속의 자리는 지하철과 같아요 (subway.gd의 DEEP). 지하철이 지나지 않는 구역에만 놓아서 서로 만나지 않아요.
## 땅 위의 맨홀 뚜껑으로 내려가고 사다리로 올라와요 (deeds.gd, underground.gd). 놈들은 사다리를 못 타요.
## 이 파일은 다른 스레드에서도 돌아가니까 노드를 건드리면 안 돼요.

const S := 64
const FIRST := 48                    # 바닥의 종류 (Sector.paving): 도시마다 셋 (둑길, 물, 방)
enum { WALK, WATER, ROOM }
## no = 도시 번호, size = 구역 수, foes = 좀비 밀도, rooms = 옆방의 종류
const CITY := {
	"그레이하버": {"no": 0, "name": "옛 벽돌 하수도", "size": 34, "foes": 0.6, "pier": "pierbrick", "rooms": ["pump", "store", "den", "nest", "pipes", "nest"]},
	"아이언턴": {"no": 1, "name": "공장 폐수로", "size": 18, "foes": 0.5, "pier": "pierconc", "rooms": ["pump", "vats", "pipes", "vats", "store", "nest"]},
	"레드필드": {"no": 2, "name": "빗물 터널", "size": 16, "foes": 0.35, "pier": "pierconc", "rooms": ["shanty", "den", "shanty", "store", "nest"]},
	"스톤크릭": {"no": 3, "name": "돌 지하 수로", "size": 16, "foes": 0.45, "pier": "pierstone", "rooms": ["cellar", "store", "cellar", "den", "nest"]},
	"메이플턴": {"no": 4, "name": "증기 배관 통로", "size": 14, "foes": 0.3, "pier": "pierconc", "rooms": ["steam", "pipes", "steam", "store", "den"]},
	"포그헤이븐": {"no": 5, "name": "밀물 수로", "size": 14, "foes": 0.45, "pier": "pierstone", "rooms": ["smuggle", "store", "nest", "smuggle", "den"]},
}
const LOOKS := [
	{"floor": "floor_small", "tint": "8a5a48", "wall": "sewbrick", "paint": "6e4538", "cap": "2e1f1a"}, {"floor": "floor_gloss", "tint": "3c4a34", "wall": "sewbrick", "paint": "4e362c", "cap": "2e1f1a"}, {"floor": "floor_bare", "tint": "8c7a6c", "wall": "sewbrick", "paint": "6e4538", "cap": "2e1f1a"},
	{"floor": "floor_bare", "tint": "7c6a58", "wall": "sewrust", "paint": "6a4a36", "cap": "2c211a"}, {"floor": "floor_gloss", "tint": "7a4620", "wall": "sewrust", "paint": "5a3a26", "cap": "2c211a"}, {"floor": "floor_bare", "tint": "8a7a6a", "wall": "sewrust", "paint": "6a4a36", "cap": "2c211a"},
	{"floor": "floor_bare", "tint": "a09a90", "wall": "sewgraf", "paint": "7c7770", "cap": "35322e"}, {"floor": "floor_gloss", "tint": "5a5a4c", "wall": "sewgraf", "paint": "605c56", "cap": "35322e"}, {"floor": "floor_bare", "tint": "aa9e90", "wall": "sewgraf", "paint": "7c7770", "cap": "35322e"},
	{"floor": "floor_tile", "tint": "8f8872", "wall": "sewstone", "paint": "6f6a58", "cap": "2f2d25"}, {"floor": "floor_gloss", "tint": "2f4a48", "wall": "sewstone", "paint": "55524a", "cap": "2f2d25"}, {"floor": "floor_wood", "tint": "9a7a58", "wall": "sewstone", "paint": "6f6a58", "cap": "2f2d25"},
	{"floor": "floor_tile", "tint": "a4aca0", "wall": "sewsteam", "paint": "8f9c8c", "cap": "38423a"}, {"floor": "floor_gloss", "tint": "4a5a56", "wall": "sewsteam", "paint": "6a766a", "cap": "38423a"}, {"floor": "floor_vinyl", "tint": "aab4a8", "wall": "sewsteam", "paint": "8f9c8c", "cap": "38423a"},
	{"floor": "floor_small", "tint": "7a8684", "wall": "sewsea", "paint": "56645f", "cap": "232b2a"}, {"floor": "floor_gloss", "tint": "24505a", "wall": "sewsea", "paint": "42524e", "cap": "232b2a"}, {"floor": "floor_bare", "tint": "838c88", "wall": "sewsea", "paint": "56645f", "cap": "232b2a"},
]
const NOTES := [
	["하수도 관리인의 수첩\n\n벽돌은 백 년도 더 됐다. 아직 한 장도 안 빠졌다.\n위에서는 아무도 우리 이름을 모른다. 물이 잘 빠지면 우리가 있다는 것도 잊는다.\n\n마지막 장: 오늘은 물이 안 내려온다. 위에 아무도 없나 보다.", "아이의 글씨\n\n하얀 악어를 봤다는 사람은 세 명이다.\n1. 준서 형\n2. 준서 형 친구\n3. 나 (사실은 못 봤다)"],
	["작업 지시서\n\n3번 통은 절대 열지 말 것.\n4번 통도.\n그냥 다 열지 말 것.", "벽에 못으로 긁은 글\n\n강물이 주황색인 이유를 물었더니 원래 그렇다고 했다.\n원래 그런 강은 없다."],
	["골판지에 쓴 규칙\n\n1. 비가 오면 짐보다 사람 먼저.\n2. 남의 천막은 두드리고 들어간다.\n3. 위에서 딴 돈은 위에서 쓴다.\n4. 여기 있는 동안은 아무도 묻지 않는다.", "카드 뒷면\n\n마지막 한 판만 하고 올게.\n천막은 네가 써."],
	["외상 장부\n\n피아노 치는 사람: 두 잔\n경찰서장: 열한 잔 (받지 말 것)\n목사님: 한 잔, 비밀", "나무 상자의 꼬리표\n\n성가대 의상. 취급 주의.\n\n흔들면 유리병 부딪는 소리가 난다."],
	["모임 회칙\n\n하나, 이 통로를 아는 사람은 졸업할 때 한 사람에게만 알려 준다.\n둘, 지도를 그리지 않는다.\n\n그 밑에 누군가 지도를 그려 놓았다.", "시험지 뒷면\n\n여기는 겨울에도 따뜻하다.\n위가 조용해질 때까지 여기서 기다리기로 했다. 다음 주에 시험이 있을까?"],
	["물때표\n\n만조 두 시간 전에는 무조건 나올 것.\n쪽배는 고리 두 개에 묶을 것.\n등대 불이 두 번 꺼지면 그날은 접는다.", "젖은 편지\n\n이번 짐은 약이다. 담배 말고 약.\n돈은 안 받기로 했다. 병원에 직접 갖다 놓고 문만 두드려."],
]


# ---------------------------------------------------------------- 자리 (지도를 만들 때 한 번)

## plan.sewers: 지상 구역 → {"bits" (Subway의 방향), "city", "hole" (맨홀이 있는지), "kind": "" | "pool" | "hall" | "end" | "heart"}
static func claim(plan: Region) -> void:
	for t: Dictionary in plan.towns:
		if not CITY.has(t["name"]):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([plan.seed, t["name"], "sewer"])
		var free := {}
		var r := int(t["r"])
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var k := Vector2i(int(t["x"]) + x, int(t["y"]) + y)
				if plan.has(k) and Vector2(x, y).length() <= r + 0.6 and plan.kind_at(k) != Region.WILD and not plan.rails.has(k) and not plan.is_wet(k):
					free[k] = true
		var best := {}                       # 지하철에 잘리지 않고 가장 넓게 이어진 덩어리
		var seen := {}
		for k: Vector2i in free:
			if seen.has(k):
				continue
			var mine := {k: true}
			var line: Array[Vector2i] = [k]
			while not line.is_empty():
				var c: Vector2i = line.pop_back()
				for way: int in Subway.STEP:
					var n: Vector2i = c + Subway.STEP[way]
					if free.has(n) and not mine.has(n):
						mine[n] = true
						line.append(n)
			seen.merge(mine)
			if mine.size() > best.size():
				best = mine
		if best.size() < 4:
			continue
		var from := Vector2i.ZERO
		var near := INF
		for k: Vector2i in best:
			var d := Vector2(k - Vector2i(int(t["x"]), int(t["y"]))).length()
			if d < near:
				near = d
				from = k
		_grow(plan, rng, best, from, t["name"])


static func _grow(plan: Region, rng: RandomNumberGenerator, room: Dictionary, from: Vector2i, city: String) -> void:
	var got := {from: 0}
	var steps := {from: 0}
	var want := mini(int(CITY[city]["size"]), room.size())
	while got.size() < want:
		var pick := []
		var score := -INF
		for k: Vector2i in got:
			for way: int in Subway.STEP:
				var n: Vector2i = k + Subway.STEP[way]
				if not room.has(n) or got.has(n):
					continue
				var beside := 0
				for w: int in Subway.STEP:
					beside += int(got.has(n + Subway.STEP[w]))
				# 곧게, 서로 떨어져서 뻗어요
				var p := rng.randf() * 3.0 - beside * 2.0 + (1.2 if int(got[k]) & int(Subway.BACK[way]) else 0.0) - (1.0 if _count(got[k]) > 2 else 0.0)
				if p > score:
					score = p
					pick = [k, way, n]
		if pick.is_empty():
			break
		got[pick[0]] = int(got[pick[0]]) | int(pick[1])
		got[pick[2]] = int(Subway.BACK[pick[1]])
		steps[pick[2]] = int(steps[pick[0]]) + 1
	for k: Vector2i in got.keys():
		for way: int in [Subway.E, Subway.SO]:
			var n: Vector2i = k + Subway.STEP[way]
			if got.has(n) and int(got[k]) & way == 0 and rng.randf() < 0.12:
				got[k] = int(got[k]) | way
				got[n] = int(got[n]) | int(Subway.BACK[way])
	var heart := from
	for k: Vector2i in got:
		if _count(got[k]) == 1 and int(steps[k]) > int(steps[heart]):
			heart = k
	for k: Vector2i in got:
		var n := _count(got[k])
		var kind := "heart" if k == heart else ("end" if n == 1 else ("pool" if n > 2 else ("hall" if rng.randf() < 0.16 else "")))
		plan.sewers[k] = {"bits": got[k], "city": city, "kind": kind, "hole": k != heart and (n != 2 or posmod(k.x * 2 + k.y, 3) == 0)}


static func _count(bits: int) -> int:
	return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1) + (bits >> 3 & 1)


# ---------------------------------------------------------------- 물어보기

static func look(code: int) -> Dictionary:
	return LOOKS[code - FIRST] if code >= FIRST and code - FIRST < LOOKS.size() else {}


static func is_water(code: int) -> bool:
	return code >= FIRST and code - FIRST < LOOKS.size() and (code - FIRST) % 3 == WATER


static func place_name(plan: Region, at: Vector2i) -> String:
	var one: Dictionary = plan.sewers[at]
	return "%s · %s" % [one["city"], CITY[one["city"]]["name"]]


static func density(plan: Region, at: Vector2i) -> float:
	var one: Dictionary = plan.sewers[at]
	return float(CITY[one["city"]]["foes"]) * {"hall": 1.7, "pool": 1.2, "heart": 0.5}.get(one["kind"], 0.8)


## 이 구역의 맨홀 뚜껑이나 사다리의 칸. 없으면 (-1, -1)
static func way_of(s: Sector) -> Vector2i:
	if s != null:
		for c: Vector2i in s.things:
			if s.things[c]["id"] == "manhole" or s.things[c].get("m", "") == "ladderup":
				return c
	return Vector2i(-1, -1)


# ---------------------------------------------------------------- 땅 위의 맨홀 뚜껑

static func open_lids(s: Sector, plan: Region) -> void:
	if not plan.sewers.has(s.key) or not plan.sewers[s.key]["hole"] or way_of(s).x >= 0:
		return
	var best := INF
	var at := Vector2i(-1, -1)
	for y in range(1, S - 1):
		for x in range(1, S - 1):
			var i := y * S + x
			var t := s.tiles[i]
			if t != "." and t != ",":
				continue
			var c := Vector2i(s.ox + x, s.oy + y)
			var d := Vector2(x - 33, y - 33).length() + (0.0 if t == "." and s.paving[i] == Sector.ASPHALT else (14.0 if t == "." else 60.0))
			if d >= best or s.roof[i] > 0 or s.things.has(c) or s.sealed(c) or not s.is_open(c) or s.loot.has(Vector3i(c.x, c.y, 0)) or s._vehicle_near(c, 3.0):
				continue
			if s.start_cell.x >= 0 and Vector2(c - s.start_cell).length() < 8.0:
				continue
			best = d
			at = c
	if at.x >= 0:
		s.things[at] = {"id": "manhole", "rot": 0}


## 무쇠 뚜껑: 도시마다 무늬가 달라요
static func lid(v: IsoView, c: Vector2i) -> void:
	var at := v._iso_t(c.x + 0.5, c.y + 0.5)
	var no := int(CITY.get(v.world.plan.sewers.get(v.world.sector_key(c), {}).get("city", ""), {}).get("no", 0))
	v._m.poly(v._ellipse(at + Vector2(0, 1.5), 21.0, 10.5), Color(0, 0, 0, 0.45))
	v._m.poly(v._ellipse(at, 20.0, 10.0), Color("6d6a64"))
	v._m.poly(v._ellipse(at, 17.6, 8.8), Color(["4a4744", "6a4a36", "4c4a50", "45484a", "4a4c46", "44504e"][no]))
	v._m.poly(v._ellipse(at - Vector2(0, 0.7), 16.0, 8.0), Color(["585450", "7a5640", "5a5860", "525658", "585c54", "50605e"][no]))
	var dark := Color(0.08, 0.08, 0.08, 0.7)
	match no % 3:
		0:
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0 + 0.2) * Vector2(14.0, 7.0)
				v._m.line(at + d * 0.35, at + d, dark, 1.6)
		1:
			for i in range(-3, 4):
				var w := sqrt(16.0 - i * i) * 3.2
				v._m.line(at + Vector2(-w + i * 1.5, i * 2.0), at + Vector2(w + i * 1.5, i * 2.0), dark, 1.4)
		2:
			for k: float in [5.0, 10.0]:
				var ring := v._ellipse(at, k, k * 0.5)
				for i in ring.size():
					v._m.line(ring[i], ring[(i + 1) % ring.size()], dark, 1.3)
	for x: float in [-9.0, 9.0]:                 # 지렛대를 넣는 구멍
		v._m.poly(v._ellipse(at + Vector2(x, 0), 2.0, 1.1), Color(0.02, 0.02, 0.02))


# ---------------------------------------------------------------- 물길 그리기

static func water(v: IsoView, x: int, y: int, pts: PackedVector2Array, code: int) -> void:
	var tint := Color(String(look(code)["tint"]))
	var h := Region._hash(x, y)
	v._m.poly(pts, tint.darkened(0.3 + 0.08 * sin(x * 0.5 + y * 0.37)))
	# 둑의 앞면과 그 밑의 그늘 (북쪽과 서쪽)
	var down := Vector2(0, 9)
	for i in 2:
		var beside := v.world.paving_at(x - i, y - 1 + i)
		if is_water(beside) or v.world.tile_at(Vector2i(x - i, y - 1 + i)) in ["w", " "]:
			continue
		var a := pts[0]
		var b := pts[1] if i == 0 else pts[3]
		v._m.poly(PackedVector2Array([a, b, b + down, a + down]), Color(String(look(beside)["paint"])).darkened(0.3 + 0.12 * i) if not look(beside).is_empty() else Color("3a3632"))
		v._m.line(a + Vector2(0, 1), b + Vector2(0, 1), Color(1, 1, 1, 0.2), 1.6)
		v._m.poly_c(PackedVector2Array([a + down, b + down, b + down * 2.0, a + down * 2.0]), PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	# 물결과 떠다니는 것
	for i in 2:
		var p := v._iso_t(x + 0.25 + float(h >> i * 4 & 7) * 0.07, y + 0.45 + i * 0.3)
		v._m.line(p - Vector2(9, 0), p + Vector2(7.0 + (h >> 3 & 7), 0.6), tint.lightened(0.28 + 0.06 * i), 1.1)
	if h % 9 == 0:
		v._m.poly(v._ellipse(v._iso_t(x + 0.5, y + 0.6), 5.0 + h % 6, 2.4 + h % 3), tint.lightened(0.18))


# ---------------------------------------------------------------- 짓기

static func build(plan: Region, key: Vector2i) -> Sector:
	var s := Sector.new(key)
	s.tiles.fill(" ")
	s.kind = Region.WILD
	s.town = -1
	s.built = true
	var over := Subway.up(key)
	var way: Dictionary = plan.sewers[over]
	var city: Dictionary = CITY[way["city"]]
	s.tier = plan.tier_at(Vector2i(s.ox + 32, s.oy + 32))
	var rng := RandomNumberGenerator.new()
	rng.seed = Region._hash(over.x * 5003 + plan.seed, over.y * 80021 + 41)
	var one := {"at": key, "size": Vector2i.ONE, "face": 0, "look": city["no"], "name": way["city"]}
	var base := FIRST + int(city["no"]) * 3
	var bits: int = way["bits"]
	var kind: String = way["kind"]
	_channel(s, rng, bits, base, kind)
	if kind == "hall":
		_hall(s, one, city)
	elif kind in ["pool", "end"]:
		_round(s, one, city, 13 if kind == "pool" else 9, base)
	var taken: Array[Rect2i] = []
	if way["hole"]:
		_ladder(s, one, bits, kind, base)
	if kind == "heart":
		_heart(s, rng, one, bits, base)
	elif kind != "hall":
		_rooms(s, rng, one, city, bits, kind, base)
	_float(s, rng, one, city, base)
	Subway._shell(s)
	return s


static func _fill(s: Sector, r: Rect2i, code: int) -> void:
	Subway._fill(s, r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, code)


## 양쪽에 둑길이 있는 물길. 군데군데 건너는 발판
static func _channel(s: Sector, rng: RandomNumberGenerator, bits: int, base: int, kind: String) -> void:
	var arms := {Subway.N: Rect2i(28, 0, 8, 36), Subway.SO: Rect2i(28, 28, 8, 36), Subway.W: Rect2i(0, 28, 36, 8), Subway.E: Rect2i(28, 28, 36, 8)}
	var wets := {Subway.N: Rect2i(30, 0, 4, 34), Subway.SO: Rect2i(30, 30, 4, 34), Subway.W: Rect2i(0, 30, 34, 4), Subway.E: Rect2i(30, 30, 34, 4)}
	for way: int in arms:
		if bits & way:
			_fill(s, arms[way], base + WALK)
	for way: int in wets:
		if bits & way:
			_fill(s, wets[way], base + WATER)
	for way: int in wets:
		if bits & way:
			var a := rng.randi_range(6, 14) if way in [Subway.N, Subway.W] else rng.randi_range(48, 56)
			_fill(s, Rect2i(30, a, 4, 2) if way in [Subway.N, Subway.SO] else Rect2i(a, 30, 2, 4), base + WALK)


## 물길이 만나는 둥근 못
static func _round(s: Sector, one: Dictionary, city: Dictionary, r: int, base: int) -> void:
	for y in range(32 - r, 32 + r):
		for x in range(32 - r, 32 + r):
			var d := Vector2(x + 0.5 - 32.0, y + 0.5 - 32.0).length()
			if d < r:
				var cross := x in [31, 32] or y in [31, 32]
				Subway._fill(s, x, y, x, y, base + (WATER if d < r - 2.6 and not cross else WALK))
	if r > 10:
		for p: Vector2i in [Vector2i(26, 26), Vector2i(36, 26), Vector2i(26, 36), Vector2i(36, 36)]:
			Amenity.put(s, one, city["pier"], p.x, p.y)


## 기둥이 늘어선 큰 저류조
static func _hall(s: Sector, one: Dictionary, city: Dictionary) -> void:
	var base := FIRST + int(city["no"]) * 3
	_fill(s, Rect2i(10, 10, 44, 44), base + WALK)
	_fill(s, Rect2i(13, 13, 38, 38), base + WATER)
	for a: int in [22, 40]:
		_fill(s, Rect2i(a, 13, 2, 38), base + WALK)
		_fill(s, Rect2i(13, a, 38, 2), base + WALK)
	_fill(s, Rect2i(31, 13, 2, 38), base + WALK)
	for y: int in [17, 26, 36, 45]:
		for x: int in [17, 26, 36, 45]:
			Amenity.put(s, one, city["pier"], x, y)


static func _ladder(s: Sector, one: Dictionary, bits: int, kind: String, base: int) -> void:
	var at := Vector2i(31, 31)
	if kind == "":
		at = Vector2i(31, 27) if bits & Subway.N == 0 else (Vector2i(27, 31) if bits & Subway.W == 0 else (Vector2i(36, 31) if bits & Subway.E == 0 else Vector2i(31, 36)))
		Subway._fill(s, at.x, at.y, at.x, at.y, base + ROOM)
	Amenity.put(s, one, "ladderup", at.x, at.y)


# ---------------------------------------------------------------- 옆방

## 구역의 네 귀퉁이에 방을 내요. 물길 옆의 벽에 문이나 트인 입구가 있어요
static func _rooms(s: Sector, rng: RandomNumberGenerator, one: Dictionary, city: Dictionary, bits: int, kind: String, base: int) -> void:
	var tight := kind != ""
	var list: Array = city["rooms"]
	var n := rng.randi_range(0, list.size() - 1)
	for q in 4:
		var east := q % 2 == 1
		var south := q >= 2
		if rng.randf() < 0.3:
			continue
		var side: int = Subway.E if east else Subway.W
		var way: int = Subway.SO if south else Subway.N
		var w := rng.randi_range(9, 11) if tight else rng.randi_range(11, 16)
		var h := rng.randi_range(7, 9) + (2 if south and bits & side else 0)
		var r := Rect2i()
		var gate := Rect2i()
		if bits & side:
			var u := rng.randi_range(3, 15 - w if tight else 24 - w)
			r = Rect2i(62 - u - w if east else u, 37 if south else 27 - h, w, h)
			gate = Rect2i(r.position.x + w / 2, 36 if south else 27, 2, 1)
		elif bits & way:
			var v := rng.randi_range(3, 15 - h if tight else 24 - h)
			r = Rect2i(37 if east else 27 - w, 62 - v - h if south else v, w, h)
			gate = Rect2i(36 if east else 27, r.position.y + h / 2, 1, 2)
		else:
			continue
		_fill(s, r, base + ROOM)
		_fill(s, gate, base + ROOM)
		if south and bits & side:            # 북쪽 벽의 입구 앞은 비워 둬요
			r = r.grow_side(SIDE_TOP, -2)
		_furnish(s, rng, one, r, list[n % list.size()])
		n += 1


## 방 하나. r의 북쪽 벽이 잘 보이니까 큰 것은 북쪽에 세워요
static func _furnish(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, what: String) -> void:
	var u := r.position.x
	var v := r.position.y
	var w := r.size.x
	var h := r.size.y
	var mid := r.get_center()
	match what:
		"pump":
			Amenity.put(s, one, "pumpset", u + 1, v + 1)
			Amenity.put(s, one, "drainmap", u + w - 3, v)
			_bag(s, one, u + 1, v + h - 2, [{"part": 2, "scrap": 3}, {"battery": 2, "part": 1}, {"butane": 1, "part": 1}], rng)
		"pipes":
			Amenity.put(s, one, "pipebank", u + (w - 10) / 2, v)
			Amenity.put(s, one, "sluice", u + 1, v + 4)
			_bag(s, one, u + w - 2, v + h - 2, [{"scrap": 4}, {"part": 2}, {"disinfect": 1, "bandage": 1}], rng)
		"store":
			for i in range(0, w - 1, 2):
				Subway._furn(s, rng, u + i, v, ["shelf", "rack", "crates", "locker"][rng.randi_range(0, 3)], 0)
			Subway._furn(s, rng, u, v + h - 2, "toolbench", 3)
			_note(s, rng, one, mid.x, mid.y)
		"den":
			for i in 2:
				Subway._furn(s, rng, u + i * 3, v, ["cot", "mattress"][rng.randi_range(0, 1)], 0) if Buildings.FURNITURE.has("cot") else Subway._put(s, u + i * 3, v, "cot")
			Subway._put(s, u + w - 2, v + 1, "pot")
			Subway._put(s, mid.x, v + 2, "trash")
			_bag(s, one, u + 2, v + h - 2, [{"can": 3, "candle": 2}, {"ramen": 2, "water": 2}, {"lighter": 1, "soju": 1}, {"bandage": 2, "can": 1}], rng)
			_note(s, rng, one, mid.x + 1, v + h - 2)
		"nest":
			for i in 4:
				Subway._dead(s, rng, rng.randi_range(u + 1, u + w - 2), rng.randi_range(v + 1, v + h - 2))
			Subway._put(s, u + 1, v + 1, "luggage")
			Subway._put(s, u + w - 2, v + 1, "luggage")
			for i in rng.randi_range(2, 4):
				Airport._foe(s, one, rng.randi_range(u + 1, u + w - 2), rng.randi_range(v + 2, v + h - 2), "walker")
			_bag(s, one, u + w - 2, v + h - 2, [{"painkiller": 2, "money": 30}, {"filter": 1, "bandage": 3}, {"money": 60}, {"battery": 3, "can": 3}], rng)
		"vats":
			Amenity.put(s, one, "chemvat", u + 1, v + 1)
			Amenity.put(s, one, "chemvat", u + w - 5, v + 1)
			for i in 3:
				Subway._put(s, u + 1 + i * 2, v + h - 1, "drum")
			_bag(s, one, mid.x, v + h - 2, [{"disinfect": 2}, {"butane": 2, "scrap": 2}, {"part": 3}], rng)
		"shanty":
			Amenity.put(s, one, "shanty", u + 1, v + 1)
			if w >= 14:
				Amenity.put(s, one, "shanty", u + 8, v + 1)
			_bag(s, one, u + w - 2, v + h - 2, [{"can": 2, "money": 25}, {"candle": 2, "lighter": 1}, {"soju": 2}], rng)
			_note(s, rng, one, mid.x, v + h - 2)
		"cellar":
			Amenity.put(s, one, "winebarrels", u, v)
			Amenity.put(s, one, "winebarrels", u + 5, v)
			if w >= 14 or h >= 8:
				Amenity.put(s, one, "moonstill", u + w - 6, v + 3)
			_bag(s, one, u + 1, v + h - 2, [{"soju": 3}, {"glassbottle": 4, "soju": 1}, {"soju": 2, "money": 20}], rng)
		"steam":
			Amenity.put(s, one, "steampipes", u + (w - 9) / 2, v)
			Subway._furn(s, rng, u + w - 1, v + h - 2, "sofa", 1)
			_bag(s, one, u + 1, v + h - 2, [{"juice": 2, "ramen": 1}, {"journal": 1, "battery": 1}, {"can": 2}], rng)
			_note(s, rng, one, mid.x, mid.y + 1)
		"smuggle":
			Amenity.put(s, one, "smugcrates", u + 1, v)
			Amenity.put(s, one, "smugcrates", u + 6, v)
			Amenity.put(s, one, "dinghy", u + 2, v + h - 4)
			_bag(s, one, u + w - 2, v + h - 2, [{"painkiller": 2}, {"money": 70}, {"hook": 1, "can": 2}, {"antibiotic": 1}], rng)


static func _bag(s: Sector, one: Dictionary, u: int, v: int, list: Array, rng: RandomNumberGenerator) -> void:
	var got: Dictionary = list[rng.randi_range(0, list.size() - 1)]
	Airport._pile(s, one, u, v, got)


static func _note(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	if rng.randf() < 0.45:
		Airport._drop(s, one, "note", u, v, {"text": NOTES[one["look"]][rng.randi_range(0, 1)]})


# ---------------------------------------------------------------- 맨 끝에 숨은 자리: 도시마다 하나

static func _heart(s: Sector, rng: RandomNumberGenerator, one: Dictionary, bits: int, base: int) -> void:
	# 물길의 끝을 막고 큰 방을 내요 (28×26칸)
	var r := Rect2i(18, 19, 28, 26)
	_fill(s, r, base + ROOM)
	if bits & (Subway.W | Subway.E):
		_fill(s, Rect2i(18, 30, 5, 4) if bits & Subway.W else Rect2i(41, 30, 5, 4), base + WATER)
	else:
		_fill(s, Rect2i(30, 19, 4, 4) if bits & Subway.N else Rect2i(30, 41, 4, 4), base + WATER)
	var put := func(list: Array) -> void:
		for e: Array in list:                    # 북쪽에서 물길이 들어오면 그 앞은 비켜서
			var in_way: bool = bits & Subway.N != 0 and Rect2i(28, 19, 8, 4).intersects(Rect2i(e[1], e[2], Themes.SIZE[e[0]][0], Themes.SIZE[e[0]][1]))
			Amenity.put(s, one, e[0], e[1], int(e[2]) + (5 if in_way else 0))
	var furn := func(list: Array) -> void:
		for e: Array in list:
			Subway._furn(s, rng, e[1], e[2], e[0], e[3])
	match int(one["look"]):
		0:                                       # 하얀 악어를 기다린 아이들의 본부와 관리인의 방
			put.call([["pierbrick", 23, 24], ["pierbrick", 39, 24], ["pierbrick", 23, 37], ["pierbrick", 39, 37], ["gatorplush", 31, 31], ["gatorplush", 27, 35], ["drainmap", 36, 19], ["pumpset", 19, 38]])
			furn.call([["desk", 19, 19, 0], ["cabinet", 21, 19, 0], ["cabinet", 22, 19, 0], ["locker", 44, 19, 0], ["locker", 45, 19, 0], ["sofa", 44, 40, 1]])
			Amenity.piles(s, one, [[33, 34, {"candle": 4, "lighter": 1}], [43, 21, {"battery": 4, "part": 3}], [20, 21, {"money": 120, "painkiller": 2}], [36, 42, {"can": 4, "juice": 3}]])
		1:                                       # 버린 통들과 장부
			put.call([["chemvat", 19, 20], ["chemvat", 24, 20], ["chemvat", 36, 20], ["chemvat", 41, 20], ["chemvat", 19, 39], ["chemvat", 41, 39], ["drainmap", 30, 19]])
			for i in 9:
				Subway._put(s, 26 + i * 2, 43, "drum")
			furn.call([["desk", 32, 27, 0], ["toolbench", 34, 27, 0], ["rack", 36, 27, 0]])
			Amenity.piles(s, one, [[27, 36, {"scrap": 8, "part": 4}], [38, 35, {"butane": 4}], [33, 30, {"money": 90, "disinfect": 3}], [45, 30, {"filter": 2}]])
		2:                                       # 빗물 터널의 마을
			put.call([["shanty", 19, 20], ["shanty", 26, 20], ["shanty", 38, 20], ["shanty", 19, 39], ["shanty", 38, 39], ["firering", 31, 36], ["pyeongsang", 26, 27]])
			for p: Vector2i in [Vector2i(29, 34), Vector2i(35, 38), Vector2i(29, 39)]:
				Subway._put(s, p.x, p.y, "luggage")
			Amenity.piles(s, one, [[36, 34, {"money": 150}], [25, 35, {"can": 4, "water": 3}], [44, 28, {"soju": 3, "harmonica": 1}], [35, 24, {"bandage": 3, "candle": 3}]])
		3:                                       # 벽 뒤의 술집
			put.call([["moonstill", 19, 19], ["moonstill", 25, 19], ["winebarrels", 31, 19], ["winebarrels", 36, 19], ["winebarrels", 41, 19], ["winebarrels", 41, 40], ["piano", 20, 40]])
			furn.call([["loungesofa", 44, 28, 1], ["loungesofa", 44, 31, 1], ["cafetable", 28, 29, 0], ["cafetable", 33, 32, 0], ["cafetable", 28, 35, 0], ["cafetable", 37, 28, 0], ["cafetable", 37, 36, 0]])
			Amenity.piles(s, one, [[24, 25, {"soju": 6}], [40, 24, {"glassbottle": 5, "candle": 3}], [43, 36, {"money": 140}], [22, 38, {"harmonica": 1, "candle": 3}]])
		4:                                       # 졸업생들의 비밀 모임방
			put.call([["steampipes", 19, 19], ["steampipes", 36, 19], ["bookstack", 28, 19], ["bookstack", 19, 41]])
			furn.call([["sofa", 25, 28, 0], ["sofa", 27, 28, 0], ["loungesofa", 38, 30, 1], ["desk", 44, 40, 1], ["desk", 44, 37, 1], ["bookshelf", 45, 26, 1], ["bookshelf", 45, 28, 1], ["cafetable", 32, 33, 0]])
			Amenity.piles(s, one, [[33, 36, {"juice": 4, "ramen": 3}], [27, 32, {"journal": 2, "battery": 3}], [42, 42, {"candle": 5, "lighter": 1}], [22, 36, {"painkiller": 2, "bandage": 2}]])
		5:                                       # 밀수꾼의 선착장
			_fill(s, Rect2i(24, 33, 16, 8), base + WATER)
			_fill(s, Rect2i(31, 33, 2, 8), base + WALK)
			put.call([["smugcrates", 19, 19], ["smugcrates", 24, 19], ["smugcrates", 35, 19], ["smugcrates", 41, 19], ["smugcrates", 19, 41], ["dinghy", 25, 29], ["dinghy", 34, 42], ["drainmap", 30, 19]])
			furn.call([["desk", 44, 25, 1], ["crates", 44, 28, 1], ["crates", 44, 36, 1], ["cabinet", 44, 38, 1]])
			Amenity.piles(s, one, [[27, 26, {"painkiller": 5}], [38, 25, {"antibiotic": 2, "bandage": 4}], [42, 32, {"money": 160}], [21, 38, {"can": 6}]])
	for i in 2:
		var at := Vector2i(30 + i * 4, 24 + i * 3)
		for d in 8:                              # 자리가 막혔으면 옆 칸에
			var c := Vector2i(s.ox + at.x + d % 4, s.oy + at.y + d / 4)
			if s.is_open(c) and not s.things.has(c) and not s.loot.has(Vector3i(c.x, c.y, 0)) and Traces.put(s, c, "note", 0, {"text": NOTES[one["look"]][i]}):
				break


## 물길에 떠내려온 것과 쓰러진 사람들
static func _float(s: Sector, rng: RandomNumberGenerator, one: Dictionary, city: Dictionary, base: int) -> void:
	var left := rng.randi_range(3, 7)
	for i in 60:
		if left <= 0:
			return
		var x := rng.randi_range(1, 62)
		var y := rng.randi_range(1, 62)
		var code := s.paving[y * S + x]
		if s.tiles[y * S + x] != "f" or code != base + WALK or s.things.has(Vector2i(s.ox + x, s.oy + y)):
			continue
		left -= 1
		match rng.randi_range(0, 7):
			0, 1, 2: Subway._put(s, x, y, "trash")
			3: Subway._dead(s, rng, x, y)
			4: Subway._put(s, x, y, "luggage")
			5: Airport._drop(s, one, "note", x, y, {"text": NOTES[one["look"]][rng.randi_range(0, 1)]}) if rng.randf() < 0.3 else null
			_: Subway._bag(s, rng, x, y)
