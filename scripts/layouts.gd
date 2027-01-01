class_name Layouts
extends RefCounted
## 건물 한 층의 평면. 여기 적힌 틀(나무 모양으로 쪼갠 네모들)을 땅 크기에 맞춰 늘이고, 뒤집고, 돌려서 써요.
## 층마다, 건물마다 다른 틀을 골라서 같은 업종도 벽의 자리가 달라요.
##
## 틀을 적는 법:
##   ["x", 크기, 속, 크기, 속, ...]   가로로 쪼개기 ("y"는 세로로). 크기가 정수면 칸 수, 소수면 남은 자리를 나누는 비율
##   ["row", 한 칸의 폭, 방, 방, ...]  긴 쪽을 따라 비슷한 폭의 방을 늘어세우기
##   ["unit", 속]                     한 집 (또는 객실). 이 안의 방은 이 집으로만 드나들고, 현관문이 하나 나요
##   ["fy", 속]                       위아래를 뒤집기
##   "bedroom"    닫힌 방. 문이 하나 나요
##   "+living"    트인 방. 옆의 다른 트인 방과는 벽 없이 이어져요
##   "=dining"    문짝 없이 트인 문간으로 이어지는 방
## "@"는 그 업종의 홀, "*"는 그 업종의 방들(차례로), 0은 그 업종의 방 폭으로 바뀌어요 (interiors.gd의 PLANS)

## 살림집은 거실, 부엌, 침실, 욕실이 저마다 벽으로 나뉘어요. 거실과 부엌 사이는 문짝 없는 문간이에요
const HOUSE := [
	# 가운데 복도집: 한쪽은 거실과 부엌, 다른 쪽은 침실 둘과 그 사이의 욕실
	["x", 1.2, ["y", 1.2, "=living", 1.0, "=kitchen"], 1, "+corridor", 1.0, ["y", 1.0, "bedroom", 1, "bath", 1.0, "bedroom"]],
	# 앞은 거실과 식당, 뒤는 복도를 따라 침실, 욕실, 부엌
	["y", 1.2, ["x", 1.4, "=living", 1.0, "=dining"], 1, "+corridor", 1.0, ["x", 1.0, "bedroom", 1, "bath", 1.0, "=kitchen"]],
	# 거실이 모퉁이를 차지하고 침실이 기역자로 둘러싼 집
	["y", 1.3, ["x", 1.4, "+living", 1.0, "bedroom"], 1.0, ["x", 1.2, "=kitchen", 1, "bath", 1.0, "bedroom"]],
	# 안방에 욕실이 딸린 집
	["x", 1.3, ["y", 1.0, "=kitchen", 1.3, "+living"], 1.0, ["y", 1.0, ["x", 1.4, "bedroom", 1, "bath"], 1.0, "office"]],
	# 서재가 있는 집
	["y", 1.0, ["x", 1.0, "office", 1.5, "+living"], 1.0, ["x", 1.0, "=kitchen", 1, "+corridor", 1.2, ["y", 1, "bath", 1.0, "bedroom"]]],
	# 양쪽 날개: 침실 쪽과 살림 쪽
	["x", 1.0, ["y", 1.0, "bedroom", 1, "bath", 1.0, "kidroom"], 1.4, ["y", 1.3, "+living", 1.0, ["x", 1.5, "=kitchen", 1, "laundry"]]],
	# 현관 복도에서 갈라지는 집
	["y", 1, "+corridor", 1.0, ["x", 1.2, ["y", 1.2, "=living", 1.0, "=kitchen"], 1.0, ["y", 1, "bath", 1.0, "bedroom"]]],
]
## 작은 집. 방 넷이 저마다 제자리에 있어요
const COTTAGE := [
	["x", 1.2, ["y", 1.3, "+living", 1, "bath"], 1.0, ["y", 1.0, "bedroom", 1.0, "=kitchen"]],
	["y", 1.2, ["x", 1.2, "+living", 1.0, "=kitchen"], 1.0, ["x", 1, "bath", 1.0, "bedroom"]],
	["x", 1.1, "+living", 1.0, ["y", 1.0, "bedroom", 1, "bath", 1.0, "=kitchen"]],
	["y", 1.0, ["x", 1.0, "bedroom", 1, "bath", 1.0, "=kitchen"], 1.2, "+living"],
]
## 2층집의 아래층: 계단이 있는 벽을 따라 거실이나 복도가 나고, 침실은 위층에 있어요
const DOWNSTAIRS := [
	["y", 1.2, "+living", 1.0, ["x", 1.3, "=kitchen", 1, "bath"]],
	["y", 1, "+corridor", 1.0, ["x", 1.3, "=living", 1.0, "=kitchen", 1, "bath"]],
	["y", 1, "+corridor", 1.0, ["x", 1.2, "=living", 1.0, ["y", 1, "bath", 1.0, "=kitchen"]]],
	["y", 1.2, "+living", 1.0, ["x", 1.0, "=dining", 1.0, "=kitchen", 1, "bath"]],
]
## 2층집인데 땅이 넓으면 아래층에도 침실이 있어요
const HALLWAY := [
	["y", 1, "+corridor", 1.0, ["x", 1.2, ["y", 1.2, "=living", 1.0, "=kitchen"], 1, "+corridor", 1.0, ["y", 1.0, "=dining", 1, "bath", 1.0, "bedroom"]]],
	["y", 1, "+corridor", 1.0, ["x", 1.0, ["y", 1.0, "bedroom", 1, "laundry", 1.0, "office"], 1, "+corridor", 1.2, ["y", 1.3, "=living", 1, "bath", 1.0, "=kitchen"]]],
	["y", 1.3, "+living", 1.0, ["x", 1.0, "=kitchen", 1.0, "=dining", 1, "bath", 1.0, "bedroom"]],
]
## 저택. 식당과 세탁실, 옷방이 따로 있고 욕실도 커요
const MANSION := [
	["y", 1.2, ["x", 1.4, "=living", 1, "+corridor", 1.0, "=dining", 1.0, "=kitchen"], 1, "+corridor", 1.0, ["x", 1.2, "bedroom", 2, "bath", 1.0, "bedroom", 1.0, "office"]],
	["x", 1.2, ["y", 1.3, "=living", 1.0, "=dining", 1.0, "=kitchen"], 1, "+corridor", 1.0, ["y", 1.2, ["x", 1.5, "bedroom", 1, "dressing"], 2, "bath", 1.0, "bedroom", 1, "laundry"]],
	["x", 1.0, ["y", 1.2, ["x", 1.4, "bedroom", 2, "bath"], 1.0, "bedroom", 1.0, "kidroom"], 1, "+corridor", 1.3, ["y", 1.3, "=living", 1.0, ["x", 1.0, "=kitchen", 1.0, "=dining"], 1, ["x", 1.0, "laundry", 1, "bath"]]],
]
const UPSTAIRS := [
	["y", 1, "+corridor", 1.0, ["x", 1.0, "bedroom", 1, "bath", 1.0, "bedroom"]],
	["y", 1, "+corridor", 1.0, ["x", 1.2, "bedroom", 1.0, "kidroom"]],
	["x", 4, ["y", 1, "+corridor", 1.0, "bedroom"], 1.0, ["y", 1.0, "bedroom", 1, "bath", 1.0, "bedroom"]],
	["y", 1.0, ["x", 1.2, "+living", 1.0, "bedroom"], 1.0, ["x", 1.0, "bedroom", 1, "bath", 1.0, "office"]],
	["y", 1, "+corridor", 1.0, ["x", 1.0, "bedroom", 1, "bath"]],
	["x", 1.0, ["y", 1.0, "+living", 1, "bath"], 1.0, ["y", 1.0, "bedroom", 1.2, "bedroom"]],
	["y", 1, "+corridor", 1.0, ["x", 1.0, "office", 1.2, "bedroom"]],
	["y", 1, "+corridor", 1.0, ["x", 1.0, "bedroom", 1, "+corridor", 1.0, ["y", 1.0, "kidroom", 1, "bath"]]],
]

## 통로에서 방으로 들어가는 업종 (노래방, 단란주점, 학원, 병원, 상가, 사무실, 경찰서)
const CORRIDOR := [
	# 문간 홀 하나와 가운데 복도, 양옆에 방
	["x", 5, "+@", 1.0, ["y", 1.0, ["row", 0, "*"], 1, "+corridor", 1.0, ["row", 0, "*"]]],
	# 넓은 홀이 모퉁이를 차지하고 방이 기역자로 둘러싸요
	["x", 1.4, ["y", 1.2, "+@", 1.0, ["row", 0, "*"]], 1.0, ["row", 0, "*"]],
	# 복도 끝에서 꺾이는 복도
	["y", 1, "+corridor", 1.0, ["x", 1.0, ["row", 0, "*"], 1, "+corridor", 1.3, ["y", 1.0, "+@", 1.2, ["row", 0, "*"]]]],
	# 앞줄과 뒷줄, 그 사이의 좁은 길
	["y", 1, "+corridor", 1.0, ["x", 1, "+corridor", 1.0, ["y", 1.0, ["row", 0, "*"], 1, "+corridor", 1.0, ["row", 0, "*"]]]],
	# 홀을 가운데 두고 세 쪽에 방
	["y", 1, "+corridor", 1.0, ["x", 1.0, ["row", 0, "*"], 1.3, ["y", 1.2, "+@", 1.0, ["row", 0, "*"]], 1.0, ["row", 0, "*"]]],
	# 홀과 큰 방이 나란히, 아래에 작은 방들
	["y", 1.1, ["x", 1.0, "+@", 1.0, "*"], 1, "+corridor", 1.0, ["row", 0, "*"]],
	# 엇갈린 벽
	["x", 1.0, ["y", 1.0, "+@", 1.0, ["row", 0, "*"]], 1, "+corridor", 1.0, ["y", 1.3, ["row", 0, "*"], 1.0, "*"]],
	# 좁은 건물
	["y", 1, "+corridor", 1.0, ["x", 1.0, "*", 1.0, "*"]],
	["y", 1.0, ["x", 4, "+@", 1.0, "*"], 1.0, ["row", 0, "*"]],
	["y", 2, "+@", 1.0, ["row", 3, "*"]],
	["x", 4, "+@", 1.0, ["row", 3, "*"]],
	# 짧은 통로 여럿
	["y", 2, "+corridor", 1.0, ["x", 1.0, ["row", 0, "*"], 1, "+corridor", 1.0, ["row", 0, "*"], 1.0, ["row", 0, "*"], 1, "+corridor", 1.0, ["row", 0, "*"]]],
]

## 병원의 넓은 층. 병동은 가운데 간호사실을 한 바퀴 도는 복도, 수술실은 안쪽 깊은 데, 외래는 넓은 대기실 둘레에 있어요
const MEDICAL := [
	["y", 1.0, ["x", 9, "+@", 1.0, ["row", 0, "*"]], 2, "+corridor", 3, ["x", 1.0, ["row", 4, "staffroom", "storage", "clinic", "bath"], 2, "+corridor", 1.0, ["row", 4, "clinic", "staffroom", "storage", "bath"]], 2, "+corridor", 1.0, ["row", 0, "*"]],
	["y", 2, "+corridor", 1.0, ["x", 1.0, ["y", 3, "=@", 1.0, ["row", 0, "*"]], 2, "+corridor", 1.4, ["y", 1.0, ["row", 0, "*"], 2, "+corridor", 1.0, ["row", 0, "*"]], 2, "+corridor", 1.0, ["y", 1.0, ["row", 0, "*"], 3, "=@"]]],
	["x", 11, ["y", 1.4, "+@", 1.0, ["row", 0, "*"]], 1.0, ["y", 1.0, ["row", 0, "*"], 2, "+corridor", 1.0, ["row", 0, "*"]], 2, "+corridor", 6, ["row", 0, "*"]],
	["y", 2, "+corridor", 1.0, ["x", 5, ["row", 0, "*"], 2, "+corridor", 1.0, ["y", 1.0, ["row", 0, "*"], 3, "+@", 1.0, ["row", 0, "*"]], 2, "+corridor", 5, ["row", 0, "*"]]],
	["y", 1.0, ["x", 1.0, "+@", 1.2, ["row", 0, "*"], 3, "bath"], 2, "+corridor", 1.0, ["x", 1.0, ["row", 0, "*"], 7, "=@", 1.0, ["row", 0, "*"]]],
	["y", 2, "+corridor", 1.0, ["x", 1.0, ["y", 1.3, "*", 1.0, ["row", 4, "staffroom", "storage"]], 2, "+corridor", 1.0, ["y", 1.0, ["row", 4, "storage", "staffroom"], 1.3, "*"], 2, "+corridor", 1.0, ["y", 1.3, "*", 1.0, ["row", 4, "clinic", "bath"]]]],
	["x", 1.0, ["y", 5, "+@", 1.0, ["row", 0, "*"]], 2, "+corridor", 1.0, ["row", 0, "*"], 1.0, ["row", 0, "*"], 2, "+corridor", 1.0, ["y", 1.0, ["row", 0, "*"], 5, "+@"]],
]

## 넓은 홀 하나가 주인인 업종 (식당, 고깃집, 술집, 카페, 피씨방, 가게)
const HALL := [
	# 뒤쪽 벽을 따라 주방과 창고
	["y", 1.0, "+@", 2, ["x", 1.6, "*", 1.0, "*"]],
	# 홀이 기역자로 주방을 감싸요
	["x", 1.3, "+@", 1.0, ["y", 1.0, "*", 1.4, "+@"]],
	# 트인 문간으로 이어진 두 홀
	["x", 1.2, "+@", 1.0, ["y", 1.4, "=@", 2, ["x", 1.5, "*", 1.0, "*"]]],
	# 입구가 좁고 안이 넓은 가게
	["y", 1.0, ["x", 1.4, "+@", 1.0, "*"], 1.3, "+@"],
	# 한쪽에 주방, 다른 쪽에 창고
	["x", 2, "*", 1.0, "+@", 2, "*"],
	["y", 1.4, "+@", 1.0, ["x", 1.0, "*", 1.4, "=@"]],
	["y", 1.0, "+@", 1, "*"],
	["y", 1.3, "+@", 1.0, ["x", 1.0, "*", 1.0, "*"]],
]
## 방이 따로 있는 밥집과 술집: 고깃집과 중국집의 룸
const PARLOUR := [
	["y", 1.2, "+@", 1.0, ["x", 3, "*", 1.0, ["row", 3, "@"]]],
	["x", 1.3, ["y", 1.0, "+@", 2, "*"], 1, "+corridor", 1.0, ["row", 3, "@"]],
	["x", 3, ["row", 3, "@"], 1.0, ["y", 1.0, "+@", 2, ["x", 1.5, "*", 1.0, "*"]]],
	["y", 3, ["x", 1.0, "+@", 1.0, ["row", 3, "@"]], 1.0, ["x", 1.6, "+@", 1.0, "*"]],
]

## 아파트의 집들. 현관은 복도 쪽(위)이에요
const FLATS := [
	["x", 1.2, ["y", 1.2, "+living", 1.0, "=kitchen"], 1.0, ["y", 1, "bath", 1.0, "bedroom"]],
	["y", 1.0, ["x", 1.0, "=kitchen", 1.4, "+living"], 1.0, ["x", 1.0, "bedroom", 1, "bath"]],
	["y", 1, ["x", 1, "bath", 1.0, "+corridor"], 1.0, ["x", 1.2, ["y", 1.2, "=living", 1.0, "=kitchen"], 1.0, "bedroom"]],
	["x", 1.0, ["y", 1.2, "bedroom", 1.0, "bedroom"], 1.2, ["y", 1.3, "+living", 1.0, ["x", 1.0, "=kitchen", 1, "bath"]]],
	["x", 1.0, ["y", 1, "bath", 1.0, "bedroom"], 1.2, ["y", 1.0, "+living", 1.0, "=kitchen"]],
	["y", 1.2, ["x", 1.2, "+living", 1.0, "bedroom"], 1.0, ["x", 1.2, "=kitchen", 1, "bath"]],
]
const LODGINGS := {
	"hotel": [["y", 1, ["x", 1, "suitebath", 1.0, "+hotelroom"], 1.0, "+hotelroom"], ["x", 1, ["y", 1, "suitebath", 1.0, "storage"], 1.0, "+hotelroom"], ["y", 1.0, "+hotellounge", 1.0, ["x", 1.4, "hotelroom", 1, "suitebath"]]],
	"motel": [["y", 1, ["x", 1, "suitebath", 1.0, "+motelroom"], 1.0, "+motelroom"], ["x", 1.0, "+motelroom", 1, ["y", 1.0, "suitebath", 1.0, "storage"]], ["y", 1.0, "+motelroom", 1, "suitebath"], ["y", 1.0, "+motellounge", 1.0, ["x", 1.4, "motelroom", 1, "suitebath"]]],
}

## 이보다 좁으면 그 방 구실을 못 해요 (벽을 얇게 하면 한 칸씩 더 넓어져요). 없으면 2 x 2
const LEAST := {
	"corridor": Vector2i(1, 1), "bath": Vector2i(1, 2), "suitebath": Vector2i(1, 1), "storage": Vector2i(1, 1), "dressing": Vector2i(1, 1), "ward": Vector2i(3, 3), "surgery": Vector2i(3, 3), "scanroom": Vector2i(3, 3),
	"erbay": Vector2i(3, 3), "icu": Vector2i(3, 3), "nicu": Vector2i(3, 3), "classroom": Vector2i(3, 4), "living": Vector2i(3, 3), "studio": Vector2i(2, 3), "cubiclehall": Vector2i(3, 3), "waiting": Vector2i(2, 3), "nurse": Vector2i(2, 3),
}
## 살림집의 방은 조금 좁아도 돼요
const SNUG := {"living": Vector2i(2, 2), "bedroom": Vector2i(1, 2), "kidroom": Vector2i(1, 2), "kitchen": Vector2i(1, 2), "dining": Vector2i(1, 2), "office": Vector2i(1, 2),
	"bath": Vector2i(1, 1), "corridor": Vector2i(1, 1), "laundry": Vector2i(1, 1), "dressing": Vector2i(1, 1), "storage": Vector2i(1, 1)}
## 욕실을 줄이고 남은 자리에 두는 작은 방
const CLOSETS: Array[String] = ["laundry", "storage", "dressing"]
## 이보다 넓으면 이상한 방 (칸 수)
const MOST := {"bedroom": 24, "kidroom": 24, "laundry": 12, "dressing": 12, "dining": 30, "booth": 24, "viproom": 36, "office": 40, "cookroom": 44, "clinic": 50, "staffroom": 50, "meeting": 50, "storage": 60, "studio": 50, "oneroom": 40, "kitchen": 30,
	"linehall": 4000, "linehalf": 2000, "cleanhall": 4000, "yellowbay": 2000, "subfab": 4000, "goodstore": 1200, "rawstore": 1200}

var _rects: Array[Rect2i] = []
var _kinds: Array[String] = []
var _open: Array[int] = []               # 0 닫힌 방, 1 트인 방, 2 문간으로 이어진 방
var _unit: Array[int] = []               # 몇 번째 집인지 (0이면 건물이 같이 쓰는 데)
var _units := 0
var _hall := ""
var _pool: Array = []
var _next := 0
var _wide := 5
var _home := false                       # 사람이 사는 층인지
var _roomy := 0                          # 욕실의 크기: 0 보통, 1 저택이나 큰 건물


# ---------------------------------------------------------------- 고르기

## 건물 b의 k층을 나눠요. 방들은 named에 [네모, 방 종류]로 담겨요. 맞는 틀이 없으면 false (예전 방식으로 나눠요)
static func plan(w: Sector, rng: RandomNumberGenerator, b: Dictionary, k: int, spec: Dictionary, named: Array[Array], gaps: Dictionary, public: Array[Rect2i]) -> bool:
	if spec.is_empty() and k > 0 and Interiors.SHOP_FLOORS.has(b["type"]) and not "oneroom" in Buildings.TYPES[b["type"]].get("upper", []):
		spec = Interiors.PLANS["office"][0]      # 가게 위층의 작은 사무실
	var pool := _pool_of(b, k, spec)
	if pool.is_empty() or not b.get("thin", false):
		return false
	var room := Buildings.rect_of(b).grow(-1)
	var me := Region._hash(int(b["x"]) * 3 + 1, int(b["y"]) * 5 + 2)
	# 늘 트여 있어야 하는 칸: 계단과 승강기 앞
	var keep: Array[Vector2i] = []
	if b["st"]:
		var turn := Buildings.stairs_of(Buildings.rect_of(b), b["type"])[1].y > int(b["y"])
		for i in 4:
			keep.append(room.position + (Vector2i(0, i) if turn else Vector2i(i, 0)))
	var lift := Interiors.lift_of(b)
	if lift.x >= 0:
		keep.append(lift + Interiors.lift_way(b))
	var ways := [0, 1, 2, 3, 4, 5, 6, 7]
	for i in range(7, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = ways[i]
		ways[i] = ways[j]
		ways[j] = tmp
	var one := Layouts.new()
	one._hall = spec.get("hall", "corridor")
	one._pool = spec.get("rooms", ["storage"])
	one._wide = int(spec.get("bw", 5))
	one._home = lives(b, k)
	one._roomy = int(grand(b) or room.get_area() >= 260 or b["type"] == "castle")
	var shop: bool = spec.get("core", false)
	# 층이 하나 오를 때마다 다음 틀로 넘어가요. 틀마다 뒤집고 돌려 보면서 맞는 것을 찾아요
	for loose: int in 3:
		for n in pool.size():
			var node = pool[(me / 7 + k * 2 + k / pool.size() + n) % pool.size()]
			if shop:
				node = ["y", 1, "+corridor", 1.0, ["unit", node]]
			for way: int in ways:
				if not one._lay(node, room, way, me + k * 3, loose) or not one._keeps(keep):
					continue
				if one._build(w, rng, room, gaps, shop, keep, loose):
					for i in one._rects.size():
						named.append([one._rects[i], one._kinds[i]])
						if one._open[i] > 0 and one._unit[i] == 0:
							public.append(one._rects[i])
					return true
	return false


## 사람이 사는 층인지: 주택과 아파트, 가게 위의 살림집
static func lives(b: Dictionary, k: int) -> bool:
	var type: String = b["type"]
	return type in ["house", "lodge", "hovel"] or Buildings.TYPES[type].get("plan", "") == "flats" or k > 0 and Interiors.SHOP_FLOORS.has(type) and "oneroom" in Buildings.TYPES[type].get("upper", [])


## 저택인지. 욕실이 넓은 집은 드물어요
static func grand(b: Dictionary) -> bool:
	return b["type"] in ["house", "lodge"] and int(b["w"]) * int(b["h"]) >= 130


static func _pool_of(b: Dictionary, k: int, spec: Dictionary) -> Array:
	var type: String = b["type"]
	var size := Vector2i(b["w"], b["h"]) - Vector2i(2, 2)
	var small := mini(size.x, size.y)
	var works := Plants.pool(b, k)
	if not works.is_empty():
		return works
	if type in ["house", "lodge", "hovel"]:
		if k > 0:
			return UPSTAIRS
		if grand(b):
			return HALLWAY if int(b["roof"]) > 1 else MANSION
		if int(b["roof"]) > 1:
			return DOWNSTAIRS + (HALLWAY + HOUSE.slice(6) if small >= 7 else [])
		return HOUSE + COTTAGE if size.x * size.y >= 48 else COTTAGE + HOUSE.slice(6)
	var way: String = Buildings.TYPES[type].get("plan", "")
	if way == "flats" or way == "hall" and k > 0:
		return _lodgings(type, size)
	if spec.is_empty():
		# 가게 위층의 살림집
		return (HOUSE if small >= 7 else []) + COTTAGE + DOWNSTAIRS if lives(b, k) else []
	if spec["shape"] == "spine":
		var big := maxi(size.x, size.y) >= 28 and small >= 10
		return MEDICAL if big and spec["hall"] in ["waiting", "nurse"] else CORRIDOR
	if spec["shape"] == "open":
		return HALL + PARLOUR if spec["hall"] in ["grillroom", "chinaroom", "eatroom"] else HALL
	return []


## 복도와 집들: 복도 한쪽에만 집이 있거나, 가운데 복도 양쪽에 집이 있어요
static func _lodgings(type: String, size: Vector2i) -> Array:
	var kinds: Array = LODGINGS.get(type, FLATS)
	var out: Array = []
	var wide := 4 if LODGINGS.has(type) else 7
	for i in kinds.size():
		var a := ["unit", kinds[i]]
		var c := ["unit", kinds[(i + 1) % kinds.size()]]
		var d := ["unit", kinds[(i + 2) % kinds.size()]]
		if mini(size.x, size.y) >= 10:
			out.append(["x", 2, "+corridor", 1.0, ["y", 1.0, ["row", wide, ["fy", a], ["fy", c]], 1, "+corridor", 1.0, ["row", wide, d, a]]])
			out.append(["y", 1.0, ["x", 5, "+corridor", 1.0, ["row", wide, ["fy", a], ["fy", d]]], 1, "+corridor", 1.0, ["row", wide, c, a, d]])
		out.append(["y", 1, "+corridor", 1.0, ["row", wide + i % 2, a, c, d]])
		out.append(["y", 1, "+corridor", 1.0, ["x", 1.0, a, 1.4, c] if mini(size.x, size.y) < 10 else ["x", 1.0, a, 1.3, c, 1.0, d]])
	return out


# ---------------------------------------------------------------- 펼치기

## 틀을 room에 맞춰 펼쳐요. way의 비트: 1 좌우 뒤집기, 2 위아래 뒤집기, 4 가로세로 바꾸기
func _lay(node: Variant, room: Rect2i, way: int, first: int, loose: int) -> bool:
	_rects.clear()
	_kinds.clear()
	_open.clear()
	_unit.clear()
	_units = 0
	_next = first
	var size := Vector2i(room.size.y, room.size.x) if way & 4 else room.size
	if not _cut(node, Rect2i(Vector2i.ZERO, size), 0, false):
		return false
	for i in _rects.size():
		var q := _rects[i]
		if way & 1:
			q.position.x = size.x - q.end.x
		if way & 2:
			q.position.y = size.y - q.end.y
		if way & 4:
			q = Rect2i(q.position.y, q.position.x, q.size.y, q.size.x)
		_rects[i] = Rect2i(room.position + q.position, q.size)
		var least: Vector2i = LEAST.get(_kinds[i], Vector2i(2, 2))
		if _home:
			least = SNUG.get(_kinds[i], least) if loose < 2 else Vector2i.ONE
		if mini(q.size.x, q.size.y) < least.x or maxi(q.size.x, q.size.y) < least.y:
			return false
		if loose == 0 and (q.get_area() > int(MOST.get(_kinds[i], 400)) or maxi(q.size.x, q.size.y) > 4 * mini(q.size.x, q.size.y) + 3 and _open[i] == 0):
			return false
	return true


func _cut(node: Variant, r: Rect2i, unit: int, flip: bool) -> bool:
	if r.size.x < 1 or r.size.y < 1:
		return false
	if node is String:
		var id: String = node
		var how := 0
		if id.begins_with("+") or id.begins_with("="):
			how = 1 if id[0] == "+" else 2
			id = id.substr(1)
		if id == "@":
			id = _hall
		elif id == "*":
			id = _pool[_next % _pool.size()]
			_next += 1
		if id in ["bath", "suitebath"] and not _fits(r):
			_trim(id, r, unit)
			return true
		_leaf(id, r, unit, how)
		return true
	match node[0]:
		"unit":
			_units += 1
			return _cut(node[1], r, _units, flip)
		"fy":
			return _cut(node[1], r, unit, not flip)
		"row":
			var across := r.size.x >= r.size.y
			var long := r.size.x if across else r.size.y
			var wide: int = node[1] if node[1] > 0 else _wide
			var n := maxi(1, roundi(float(long + 1) / (wide + 1) - 0.1))
			var from := 0
			for i in n:
				var to := (long + 1) * (i + 1) / n - 1
				var q := Rect2i(r.position.x + from, r.position.y, to - from, r.size.y) if across else Rect2i(r.position.x, r.position.y + from, r.size.x, to - from)
				if not _cut(node[2 + i % (node.size() - 2)], q, unit, flip):
					return false
				from = to + 1
			return true
	var x: bool = node[0] == "x"
	var count: int = (node.size() - 1) / 2
	var left := (r.size.x if x else r.size.y) - (count - 1)
	var share := 0.0
	for i in count:
		if node[1 + i * 2] is int:
			left -= node[1 + i * 2]
		else:
			share += node[1 + i * 2]
	if left < 0:
		return false
	var at := r.position.x if x else r.position.y
	var used := 0.0
	var spent := 0
	for n in count:
		var i := count - 1 - n if flip and not x else n
		var many: int
		if node[1 + i * 2] is int:
			many = node[1 + i * 2]
		else:
			used += node[1 + i * 2]
			many = roundi(left * used / share) - spent
			spent += many
		if not _cut(node[2 + i * 2], Rect2i(at, r.position.y, many, r.size.y) if x else Rect2i(r.position.x, at, r.size.x, many), unit, flip):
			return false
		at += many + 1
	return true


func _leaf(id: String, r: Rect2i, unit: int, how := 0) -> void:
	_rects.append(r)
	_kinds.append(id)
	_open.append(how)
	_unit.append(unit)


## 욕실로 알맞은 넓이인지 (벽을 얇게 하면 가로세로 한 칸씩 더 넓어져요)
func _fits(r: Rect2i) -> bool:
	var s := mini(r.size.x, r.size.y)
	var l := maxi(r.size.x, r.size.y)
	if _roomy > 0:
		return s <= 2 and l <= 4 or s == 3 and l == 3
	return s == 1 and l <= 2 or s == 2 and l == 2


## 너무 넓은 욕실은 한쪽만 쓰고, 나머지는 벽을 세워 세탁실이나 창고로 써요
func _trim(id: String, r: Rect2i, unit: int) -> void:
	var x := r.size.x >= r.size.y
	var long := maxi(r.size.x, r.size.y)
	var most := (2 if mini(r.size.x, r.size.y) == 1 else 1) + _roomy
	var use := mini(most, long - 2)
	var rest := long - use - 1
	var far := (_next + _rects.size()) % 2 == 1          # 욕실이 끝 쪽인지
	var at := rest + 1 if far else 0
	var other := 0 if far else use + 1
	var mine := Rect2i(r.position + Vector2i(at, 0), Vector2i(use, r.size.y)) if x else Rect2i(r.position + Vector2i(0, at), Vector2i(r.size.x, use))
	var left := Rect2i(r.position + Vector2i(other, 0), Vector2i(rest, r.size.y)) if x else Rect2i(r.position + Vector2i(0, other), Vector2i(r.size.x, rest))
	if _fits(mine):
		_leaf(id, mine, unit)
	else:
		_trim(id, mine, unit)
	var big := mini(left.size.x, left.size.y) >= 2 and left.get_area() >= 6
	if _home:
		_leaf("office" if big else CLOSETS[(_next + _rects.size()) % 3], left, unit)
	else:
		_leaf("dressing" if id == "suitebath" else ("staffroom" if big and left.get_area() >= 9 else "storage"), left, unit)


func _keeps(keep: Array[Vector2i]) -> bool:
	for c in keep:
		var ok := false
		for i in _rects.size():
			ok = ok or _open[i] == 1 and _unit[i] == 0 and _rects[i].has_point(c)
		if not ok:
			return false
	return true


# ---------------------------------------------------------------- 벽과 문

## 방마다 닿을 수 있게 문을 내고, 되면 벽을 세워요
func _build(w: Sector, rng: RandomNumberGenerator, room: Rect2i, gaps: Dictionary, shop: bool, keep: Array[Vector2i], loose := 0) -> bool:
	var wide := room.size.x
	var own := PackedInt32Array()            # 칸마다 방 번호. -1 벽, -2 트인 방 사이의 헐린 벽
	own.resize(room.get_area())
	own.fill(-1)
	for i in _rects.size():
		var q := _rects[i]
		for y in range(q.position.y - room.position.y, q.end.y - room.position.y):
			for x in range(q.position.x - room.position.x, q.end.x - room.position.x):
				own[y * wide + x] = i
	# 나란히 붙은 트인 방 사이의 벽을 헐어요
	var bare := {}
	var again := true
	while again:
		again = false
		for y in room.size.y:
			for x in wide:
				var c := y * wide + x
				if own[c] != -1:
					continue
				var a := _group(own, bare, c - 1 if x > 0 else -1)
				var b := _group(own, bare, c + 1 if x < wide - 1 else -1)
				if a < 0 or a != b:
					a = _group(own, bare, c - wide if y > 0 else -1)
					b = _group(own, bare, c + wide if y < room.size.y - 1 else -1)
				if a >= 0 and a == b:
					bare[c] = a
					own[c] = -2
					again = true
	# 두 방이 맞댄 벽의 자리들
	var walls := {}                          # Vector2i(작은 번호, 큰 번호) → 벽 칸들
	for y in room.size.y:
		for x in wide:
			var c := y * wide + x
			if own[c] != -1:
				continue
			for step: int in [1, wide]:
				if step == 1 and (x == 0 or x == wide - 1) or step == wide and (y == 0 or y == room.size.y - 1):
					continue
				var a := own[c - step]
				var b := own[c + step]
				if a < 0 or b < 0 or a == b:
					continue
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not walls.has(key):
					walls[key] = []
				walls[key].append(room.position + Vector2i(x, y))
	# 트인 방끼리 한 덩어리로 묶어요
	var lump: Array[int] = []
	for i in _rects.size():
		lump.append(i)
	for c: int in bare:
		var near: Array[int] = []
		for step: int in [-1, 1, -wide, wide]:
			var n := c + step
			if n >= 0 and n < own.size() and (absi(step) > 1 or n / wide == c / wide) and own[n] >= 0 and _open[own[n]] == 1 and _unit[own[n]] == bare[c]:
				near.append(lump[own[n]])
		for a in near:
			for i in lump.size():
				if lump[i] == a:
					lump[i] = near[0]
	# 헐린 벽 두 줄이 만나는 데로 이어진 방들도 같은 덩어리예요
	for i in _rects.size():
		for j in i:
			if lump[i] != lump[j] and _open[i] == 1 and _open[j] == 1 and _unit[i] == _unit[j] and _rects[i].grow(1).intersects(_rects[j].grow(1)) and _touch(own, bare, room, i, j):
				var from := lump[i]
				for n in lump.size():
					if lump[n] == from:
						lump[n] = lump[j]
	var root := -1
	for i in _rects.size():
		if root < 0 and _open[i] == 1 and _unit[i] == 0 and (keep.is_empty() or _rects[i].has_point(keep[0])):
			root = lump[i]
	if root < 0:
		return false
	var joined := {}
	for i in lump.size():
		if lump[i] == root:
			joined[i] = true
	# 한 방씩 이어 가요. 복도나 거실에서 바로 들어가는 문이 먼저고, 그럴 수 없으면 옆방을 거쳐요
	var doors: Array[Array] = []             # [칸, 문짝이 없는지]
	while joined.size() < _rects.size():
		var best := Vector2i(-1, -1)
		var worth := 99
		for key: Vector2i in walls:
			if joined.has(key.x) == joined.has(key.y):
				continue
			var from := key.x if joined.has(key.x) else key.y
			var to := key.y if from == key.x else key.x
			var cost := 0 if _open[from] > 0 else 4
			if _unit[from] != _unit[to]:
				if _unit[from] != 0 or _open[to] == 0:
					continue             # 남의 집이나 침실로는 못 들어가요
				cost = 1
			if _open[to] > 0:
				cost -= 1
			if _kinds[from] in ["bath", "suitebath"] or _kinds[to] == "bath" and _kinds[from] == "kitchen":
				cost += 6
			if _kinds[from] in CLOSETS:
				cost += 5
			if cost < worth:
				worth = cost
				best = Vector2i(from, to)
		if best.x < 0 or loose == 0 and _home and worth >= 6:
			return false                 # 욕실을 거쳐야 하거나, 부엌에서 바로 욕실로 들어가는 집
		var spots: Array = walls[Vector2i(mini(best.x, best.y), maxi(best.x, best.y))]
		spots = spots.filter(func(c: Vector2i) -> bool:
			for k in keep:
				if absi(k.x - c.x) + absi(k.y - c.y) <= 1 and spots.size() > 4:
					return false
			return true)
		if spots.is_empty():
			return false
		var home: bool = _unit[best.x] != _unit[best.y] and not shop
		var free: bool = _open[best.x] > 0 and _open[best.y] > 0 and not home
		var at: Vector2i = spots[spots.size() / 2 if free else rng.randi_range(0, spots.size() - 1)]
		doors.append([at, free])
		if free and spots.size() >= 4:
			doors.append([spots[spots.size() / 2 - 1], true])
		var grew := lump[best.y]
		for i in lump.size():
			if lump[i] == grew:
				joined[i] = true
	for y in room.size.y:
		for x in wide:
			if own[y * wide + x] == -1:
				w.set_tile(room.position + Vector2i(x, y), "w")
	for d in doors:
		Interiors._door(w, rng, d[0], gaps, d[1])
	return true


## 이 칸이 어느 집의 트인 방인지. 트인 방이 아니면 -1
func _group(own: PackedInt32Array, bare: Dictionary, c: int) -> int:
	if c < 0:
		return -1
	if own[c] == -2:
		return bare[c]
	return _unit[own[c]] if own[c] >= 0 and _open[own[c]] == 1 else -1


func _touch(own: PackedInt32Array, bare: Dictionary, room: Rect2i, i: int, j: int) -> bool:
	var both := _rects[i].grow(1).intersection(_rects[j].grow(1)).intersection(room)
	for y in range(both.position.y - room.position.y, both.end.y - room.position.y):
		for x in range(both.position.x - room.position.x, both.end.x - room.position.x):
			if own[y * room.size.x + x] == -2:
				return true
	return false
