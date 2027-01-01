class_name Streets
extends RefCounted
## 도시마다 다른 길거리: 길바닥, 가로등, 신호등, 분리대, 안쪽 길, 길가에 놓인 것, 다니던 차.
## 건물의 겉모습은 themes.gd, 그림은 tools/art/street_props.gd와 street.py가 만들어요.

## 성격 → 길거리의 모습
##   walk, road = 인도와 차도의 무늬 (street.png. 없으면 보통 것), wt, rt = 거기에 곱하는 색, curb = 경계석
##   ave = 대로: "" 보통 | bus 버스와 자전거 차로 | bike 자전거 차로 | palm, tram, green 가운데 분리대 | cable, rail 선로 | bare 선 없음 | dirt 횡단보도도 없음
##   gap, inner = 안쪽 길의 폭과 모습: road | walk 걷는 길 | water 운하, brook 개울 (canals.gd가 정한 구역에만) | grass 풀밭 길
##   lamp, sig = 가로등과 신호등, light = 불빛, up = 등의 높이(픽셀), out = 차도 쪽으로 나온 칸 수, wide = 비추는 넓이, step = 가로등 사이
##   things = 인도의 작은 것 (s_st_…이거나 예전 것), many = 그 비율, hang = 안쪽 길 위에 걸린 것, big = 여러 칸짜리 [이름, 몇 개]
##   cars = 많아지는 차 (곱하는 수), jam = 길에 버려진 차가 얼마나 많은지, bikes = 자전거가 많은 도시, roof = 평평한 지붕의 [무늬, 색]
const LOOK := {
	"glass": {"jam": 2.5, "roof": [["roof", "6a6f78"], ["roof", "a4a8ac"], ["roof", "50545b"], ["roof", "7c7468"], ["grass", "ccd6b4"]], "walk": "walk_glass", "rt": "dfe4ee", "curb": "b9bdc2", "ave": "bus", "blocks": 3, "lamp": "glass", "sig": "glass", "light": "e4eeff", "up": 196, "out": 1.6, "wide": 2.9, "step": 6,
		"things": ["newsbox", "hydrant", "trashbags", "bikedock", "linkpost", "steam", "bin", "meter", "busstop", "barricade", "clock", "trashbags", "mailbox"], "many": 0.3,
		"big": [["shed", 2], ["newsstand", 1], ["cart", 2]], "cars": {"taxi": 5, "bus": 2, "police": 2, "ambulance": 2}},
	"harbor": {"roof": [["roof", "cdd8dc"], ["roof", "86a6b4"], ["walk_harbor", "e8e4dc"], ["roof", "6a7f8c"]], "walk": "walk_harbor", "rt": "e4ecf0", "curb": "c8c4b8", "ave": "cable", "lamp": "harbor", "sig": "post", "light": "fff0d8", "up": 134, "wide": 2.6,
		"things": ["crabpots", "viewer", "lifering", "flowerbox", "bench", "bollard", "bin", "flowerbox"], "many": 0.26, "hang": ["bulbs"], "big": [["stallf", 2], ["parasol", 1]], "cars": {"van": 2, "bus": 2, "compact": 2}},
	"magic": {"roof": [["roof", "e0a4b8"], ["roof", "9cc4dc"], ["roof", "bca8dc"], ["roof", "ead49c"]], "walk": "walk_magic", "road": "road_magic", "curb": "f0d8e4", "ave": "bare", "gap": 5, "inner": "walk", "mid": ["k", "popcorn", "k", "signpost"], "lamp": "magic", "sig": "post", "light": "ffe0f0", "up": 138, "wide": 2.6,
		"things": ["popcorn", "signpost", "standee", "flowerbox", "bench", "planter", "bin"], "many": 0.26, "hang": ["bulbs", "bunting"], "big": [["balloon", 2], ["cart", 1]], "cars": {"camper": 5, "bus": 2, "van": 2}},
	"neon": {"jam": 1.6, "roof": [["roof", "3c3450"], ["roof", "742c40"], ["roof", "b08c48"], ["roof", "2c3c54"]], "walk": "walk_neon", "rt": "c4c2d2", "curb": "a89cb4", "ave": "palm", "gap": 5, "inner": "walk", "mid": ["k", "ledpillar", "k", "martini"], "lamp": "neon", "sig": "neon", "light": "ffc4ec", "up": 172, "wide": 3.0,
		"things": ["ledpillar", "velvet", "martini", "bin", "velvet", "meter", "ledpillar"], "many": 0.26, "hang": ["bulbs"], "big": [["bigneon", 3], ["cart", 1]], "cars": {"sports": 5, "taxi": 2, "bus": 2}},
	"jazz": {"roof": [["roof", "5a907c"], ["roof", "7c5448"], ["roof", "46525e"], ["roof", "5a907c"]], "walk": "walk_jazz", "road": "road_jazz", "curb": "8f8d88", "ave": "tram", "gap": 3, "inner": "walk", "lamp": "jazz", "sig": "post", "light": "ffb860", "up": 116, "wide": 2.2, "step": 5,
		"things": ["horsepost", "ironplanter", "saxman", "piano", "ironplanter", "bench", "horsepost", "bin"], "many": 0.26, "hang": ["pennants"], "big": [["terrace", 2]], "cars": {"car": 2, "scooter": 2}},
	"campus": {"roof": [["roof", "566274"], ["roof", "7a4a3e"], ["roof", "4c5866"], ["grass", "d4dcbc"]], "walk": "walk_campus", "curb": "c4b8a8", "ave": "bike", "bike": "3f6a4a", "gap": 7, "inner": "grass", "lamp": "campus", "sig": "post", "light": "fff2da", "up": 128, "wide": 2.5,
		"things": ["bikerack", "notice", "bluephone", "bookbox", "bench", "bikerack", "bin", "bench"], "many": 0.26, "big": [["terrace", 1]], "cars": {"compact": 3, "scooter": 4, "bus": 2}, "bikes": true},
	"hanok": {"roof": [["road_spa", "a4a8b4"], ["roof", "464c54"], ["road_spa", "8c909c"]], "walk": "walk_hanok", "road": "road_hanok", "curb": "a8a294", "ave": "bare", "gap": 5, "inner": "brook", "lamp": "hanok", "sig": "side", "light": "ffc8a0", "up": 80, "wide": 2.2, "step": 5,
		"things": ["haetae", "lotus", "sotdae", "bench", "lotus", "planter"], "many": 0.2, "hang": ["silklamps"], "big": [["tilewall", 6], ["jars", 1]], "cars": {"compact": 3, "scooter": 4, "van": 2}},
	"canal": {"roof": [["walk_campus", "f0d4c4"], ["roof", "aa5c40"], ["roof", "5e5450"], ["walk_campus", "d4bcb0"]], "walk": "walk_canal", "road": "road_canal", "curb": "8a8880", "ave": "bike", "bike": "8f3a30", "gap": 8, "inner": "water", "lamp": "canal", "sig": "stripe", "light": "ffe6b0", "up": 116, "wide": 2.4, "step": 5,
		"things": ["bikerack", "tulips", "bollards", "organ", "bikerack", "tulips", "bench", "bollards"], "many": 0.34, "big": [["terrace", 1]], "cars": {"compact": 5, "scooter": 4, "van": 2}, "bikes": true},
	"rust": {"roof": [["roof", "84583e"], ["roof", "5c5a58"], ["walk_rust", "d8ccc0"], ["roof", "6c4a3a"]], "walk": "walk_rust", "road": "road_rust", "curb": "8a8478", "ave": "rail", "lamp": "rust", "sig": "rust", "light": "ffa860", "up": 126, "out": 1.2, "wide": 2.0, "step": 7,
		"things": ["barrels", "tires", "jersey", "dumpster", "scrap", "trashbags", "barrels", "hydrant"], "many": 0.26, "hang": ["pipebridge"], "big": [["container", 1]], "cars": {"truck": 5, "dump": 3, "pickup": 3, "van": 2}},
	"garden": {"roof": [["grass", "e4ecd0"], ["walk_garden", "f4f4f0"], ["grass", "ccdcb8"], ["roof", "dde2da"]], "walk": "walk_garden", "rt": "f2f4ee", "curb": "e8eae4", "ave": "green", "bike": "4f8a4a", "gap": 7, "inner": "grass", "lamp": "garden", "sig": "side", "light": "f0ffdc", "up": 158, "out": 0.7, "wide": 2.8,
		"things": ["hedge", "solartree", "mossball", "evcharger", "hedge", "bikedock", "hedge", "bench"], "many": 0.34, "hang": ["skygreen"], "every": 22, "cars": {"compact": 5, "bus": 3}, "bikes": true},
	"diner": {"roof": [["roof", "e4d2ba"], ["roof", "8accc2"], ["roof", "ecb09c"], ["roof", "e4d2ba"]], "walk": "walk_diner", "curb": "e4d8c0", "lamp": "diner", "sig": "rust", "light": "ffe0c0", "up": 150, "wide": 2.6,
		"things": ["gaspump", "payphone", "flamingo", "arrowsign", "bench", "flamingo", "mailbox"], "many": 0.24, "hang": ["bulbs"], "big": [["parasol", 2]], "cars": {"sports": 4, "camper": 5, "pickup": 2}},
	"western": {"roof": [["walk_western", "dcccbc"], ["roof", "a47c54"], ["walk_western", "b4a494"]], "walk": "walk_western", "road": "road_western", "curb": "6a4c30", "ave": "dirt", "gap": 5, "inner": "road", "lamp": "western", "sig": "stop", "light": "ffb060", "up": 66, "wide": 1.9, "step": 7,
		"things": ["hitch", "trough", "kegs", "wanted", "hitch", "kegs"], "many": 0.26, "big": [["wagon", 2]], "cars": {"pickup": 6, "tractor": 3}},
	"alpine": {"roof": [["roof", "84503c"], ["roof", "5c483c"], ["roof", "6c5c50"]], "walk": "walk_alpine", "road": "road_alpine", "curb": "9a958a", "ave": "bare", "gap": 5, "inner": "walk", "mid": ["trunkflowers", "k", "maypole", "k"], "lamp": "alpine", "sig": "stop", "light": "ffd080", "up": 90, "wide": 2.1, "step": 5,
		"things": ["trunkflowers", "woodpile", "bench", "trunkflowers", "planter", "maypole"], "many": 0.26, "hang": ["bunting"], "big": [["terrace", 1]], "cars": {"compact": 3, "van": 2}},
	"spa": {"roof": [["road_spa", "8c8c94"], ["walk_western", "8c7c70"], ["roof", "44464c"]], "walk": "walk_spa", "road": "road_spa", "curb": "7c7a74", "ave": "bare", "gap": 5, "inner": "brook", "lamp": "spa", "sig": "stop", "light": "ffdca0", "up": 82, "wide": 2.0, "step": 5,
		"things": ["stonelantern", "bamboo", "footbath", "stonelantern", "bamboo", "bench"], "many": 0.3, "hang": ["silklamps"], "cars": {"bus": 4, "van": 4}},
	"farm": {"roof": [["roof", "943c30"], ["roof", "b8b2a4"], ["roof", "586c50"]], "walk": "walk_farm", "road": "road_farm", "curb": "a89878", "ave": "dirt", "lamp": "farm", "sig": "stop", "light": "ffecc8", "up": 124, "wide": 2.2, "step": 8,
		"things": ["haybale", "milkcans", "scarecrow", "ruralbox", "haybale"], "many": 0.18, "big": [["wagon", 1]], "cars": {"tractor": 8, "pickup": 6}},
	"clap": {"roof": [["roof", "64788c"], ["roof", "8c5a50"], ["roof", "d4d2c8"]], "walk": "walk_clap", "curb": "dcd8cc", "verge": true, "lamp": "clap", "sig": "stop", "light": "ffe8c0", "up": 96, "wide": 2.2,
		"things": ["picket", "lemonade", "ruralbox", "birdbath", "picket", "bench"], "many": 0.24, "big": [["parasol", 1]], "cars": {"suv": 3, "camper": 2}},
	"log": {"roof": [["walk_western", "a89888"], ["roof", "4c5a44"]], "walk": "walk_western", "wt": "d8d0c0", "road": "road_farm", "rt": "d8d4c4", "curb": "6a5a40", "ave": "dirt", "lamp": "log", "sig": "stop", "light": "ffbc70", "up": 58, "wide": 1.8, "step": 8,
		"things": ["woodpile", "trunkflowers", "ruralbox", "kegs"], "many": 0.18, "cars": {"pickup": 5, "camper": 4}},
	"china": {"roof": [["roof", "3f7a5e"], ["roof", "a43c30"], ["roof", "b08448"]], "walk": "walk_china", "rt": "dcd6d4", "curb": "a89880", "gap": 3, "inner": "walk", "lamp": "china", "sig": "neon", "light": "ff9878", "up": 94, "wide": 2.3, "step": 5,
		"things": ["greens", "steamers", "greens", "bin", "steamers", "planter"], "many": 0.34, "cars": {"van": 4, "scooter": 5}},
}
## 성격이 같은 도시라도 길거리는 달라요: 이름 → 바꿀 것
const TOWN := {
	"하츠빌": {"roof": [["roof", "c8687c"], ["roof", "f0e4dc"], ["roof", "8c5a68"]], "wt": "f4d4d8", "rt": "e8dce0", "lamp": "magic", "things": ["flowerbox", "birdbath", "bench", "tulips", "mailbox"], "hang": ["bulbs"], "light": "ffd8e0", "up": 138},
	"던모어": {"roof": [["roof", "4c5668"], ["roof", "b8a884"], ["roof", "3f4854"]], "walk": "walk_jazz", "wt": "f4e6c8", "road": "road_spa", "rt": "f0e4cc", "ave": "bare", "inner": "walk", "gap": 5, "mid": ["k", "clock", "k", "notice"], "lamp": "canal", "things": ["bookbox", "bikerack", "clock", "ironplanter", "bench"], "light": "ffe0a8", "up": 116},
	"엘름허스트": {"roof": [["roof", "7c6448"], ["road_spa", "a8a494"], ["roof", "5c5a48"]], "walk": "walk_spa", "wt": "f0e8d8", "road": "road_western", "rt": "ece4d4", "inner": "grass", "gap": 7, "sig": "stop", "things": ["sotdae", "stonelantern", "lotus", "bamboo", "woodpile"], "big": [["tilewall", 8], ["totem", 1]], "light": "ffc890"},
	"폭스런": {"roof": [["roof", "a4542c"], ["walk_western", "c0a890"], ["roof", "6c4028"]], "walk": "walk_farm", "wt": "ecdcc8", "road": "road_farm", "rt": "e0c8a8", "lamp": "log", "things": ["woodpile", "kegs", "scarecrow", "hitch", "trunkflowers"], "gap": 3, "up": 58},
	"글렌데일": {"roof": [["roof", "3f5a50"], ["roof", "54707c"], ["grass", "c8d4b0"]], "walk": "walk_garden", "wt": "e8e8e4", "road": "road_jazz", "rt": "e4ecf4", "inner": "grass", "gap": 7, "hang": [], "lamp": "spa", "things": ["trunkflowers", "stonelantern", "hedge", "bench", "woodpile"], "light": "ffdca0", "up": 82},
	"헤이즐턴": {"roof": [["roof", "a48058"], ["walk_campus", "d8c4b4"], ["roof", "6a5a48"]], "walk": "walk_canal", "wt": "e4d8cc", "road": "road_canal", "rt": "d8ccc4", "ave": "bare", "lamp": "farm", "hang": ["bulbs"], "things": ["barrels", "dumpster", "kegs", "scrap", "hydrant", "bench"], "light": "ffe0b0", "up": 124},
}
const CLASSIC: Array[String] = ["bench", "bin", "hydrant", "vending", "mailbox", "planter", "meter", "busstop"]
const WAY: Array[Vector2i] = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]      # 그림의 번호 → 차도 쪽


## 이 구역의 길거리. 도시가 아니면 빈 사전
static var _known := {}

static func at(plan: Region, key: Vector2i) -> Dictionary:
	if plan == null or key.y < 0 or Park.inside(plan.places.get(key, "")):
		return {}
	return look(Themes.at(plan, key), plan.town_at(key).get("name", ""))


static func look(theme: String, name: String) -> Dictionary:
	if Villages.LIST.has(name) and theme == Villages.LIST[name]["how"]:
		var own: Dictionary = LOOK[theme].duplicate()
		own.merge(Villages.LIST[name]["look"], true)
		if own.get("road", "") == "":
			own.erase("road")
		return own
	if not LOOK.has(theme) or not TOWN.has(name) or theme != Themes.TOWN[name]:
		return LOOK.get(theme, {})
	var out: Dictionary = LOOK[theme].duplicate()
	out.merge(TOWN[name], true)
	return out


## 길모퉁이의 신호등 자리인지. 신호등이면 팔이 뻗는 쪽, 아니면 -1
static func corner(cell: Vector2i, dense: bool) -> int:
	var x := cell.x & 63
	var y := cell.y & 63
	var near := Sector.AVENUE if dense else Sector.ROAD
	if x == near and y == near:
		return 0
	if x == 63 and y == 63:
		return 2
	if dense and x == 63 and y == near:
		return 1
	if dense and x == near and y == 63:
		return 3
	return -1


# ---------------------------------------------------------------- 짓기 (sector.gd의 _city)

## 안쪽 길들: [가로인지 (0 = 남북으로 난 길), 서쪽 인도의 칸, 폭]
static func inners(xs: Array[Vector2i], ys: Array[Vector2i]) -> Array:
	var out := []
	for axis in 2:
		var cuts: Array[Vector2i] = ys if axis else xs
		for i in cuts.size() - 1:
			var c := cuts[i].x + cuts[i].y
			out.append([axis, c, cuts[i + 1].x - c - 2])
	return out


## 안쪽 길의 모습. 물길이 지나는 구역이면 물, 물의 도시라도 안 지나면 걷는 길이에요
static func _inner_kind(s: Sector, look: Dictionary, axis: int) -> String:
	if int(s.canal.get("way", 0)) & ((Canals.L | Canals.R) if axis else (Canals.U | Canals.D)):
		return "water"
	var kind: String = look.get("inner", "road") if axis == 0 else "road"
	return "walk" if kind in ["water", "brook"] else kind


## (안쪽 길의 a번째 칸, 길을 따라 v) → 지도의 칸
static func _on(s: Sector, axis: int, a: int, v: int) -> Vector2i:
	return Vector2i(s.ox + v, s.oy + a) if axis else Vector2i(s.ox + a, s.oy + v)


## 다른 안쪽 길과 만나는 곳인지
static func _cross(all: Array, axis: int, v: int, near := 1) -> bool:
	for e: Array in all:
		if e[0] != axis and v >= e[1] - near and v <= e[1] + e[2] + 1 + near:
			return true
	return false


## 대로의 차선과 횡단보도, 안쪽 길의 바닥
static func lines(s: Sector, look: Dictionary, xs: Array[Vector2i], ys: Array[Vector2i]) -> void:
	const A := Sector.AVENUE
	const S := Sector.S
	var ave: String = look.get("ave", "")
	var rows := {"bus": [[0, Sector.BUS], [1, Sector.BUS], [3, Sector.DASH_Y], [5, Sector.BIKE]], "bike": [[0, Sector.BIKE], [5, Sector.BIKE], [3, Sector.YELLOW_Y0]],
		"green": [[0, Sector.BIKE], [5, Sector.BIKE]], "palm": [[0, Sector.DASH_Y], [5, Sector.DASH_Y]], "tram": [], "cable": [[1, Sector.DASH_Y], [2, Sector.RAIL_Y], [3, Sector.RAIL_Y], [4, Sector.DASH_Y]],
		"rail": [[2, Sector.RAIL_Y], [3, Sector.RAIL_Y]], "bare": [], "dirt": []}.get(ave, [[1, Sector.DASH_Y], [4, Sector.DASH_Y], [3, Sector.YELLOW_Y0]]) as Array
	var flip := {Sector.DASH_Y: Sector.DASH_X, Sector.YELLOW_Y0: Sector.YELLOW_X0, Sector.RAIL_Y: Sector.RAIL_X}
	for e: Array in rows:
		var from := 0 if e[1] == Sector.RAIL_Y else A + 1
		s._mark(Rect2i(s.ox + e[0], s.oy + from, 1, S - from - (0 if from == 0 else 1)), e[1])
		s._mark(Rect2i(s.ox + from, s.oy + e[0], S - from - (0 if from == 0 else 1), 1), flip.get(e[1], e[1]))
	if ave != "dirt":
		for y: int in [A, S - 1]:
			for x in A:
				if s.paving[y * S + x] != Sector.RAIL_Y:
					s._mark(Rect2i(s.ox + x, s.oy + y, 1, 1), Sector.ZEBRA_Y)
				if s.paving[x * S + y] != Sector.RAIL_X:
					s._mark(Rect2i(s.ox + y, s.oy + x, 1, 1), Sector.ZEBRA_X)
	var all := inners(xs, ys)
	for e: Array in all:
		var c: int = e[1]
		var g: int = e[2]
		var kind := _inner_kind(s, look, e[0])
		var bare: bool = ave in ["bare", "dirt"] or look.has("road")
		for v in range(A, S):
			for a in range(1, g + 1):
				var what := Sector.ASPHALT
				if kind == "water" and (g == 6 or v == A or v == S - 1):
					s.paving[(_on(s, e[0], c + a, v).y - s.oy) * S + _on(s, e[0], c + a, v).x - s.ox] = Sector.WALK
					continue
				if kind in ["walk", "grass"] and v > A + 1 and v < S - 2 and not _cross(all, e[0], v, 0):
					what = Sector.WALK
				elif not bare and g == 3 and a == 2 and v > A and not _cross(all, e[0], v, 0):
					what = Sector.DASH_X if e[0] else Sector.DASH_Y
				if v == A and ave != "dirt" and what == Sector.ASPHALT:
					what = Sector.ZEBRA_X if e[0] else Sector.ZEBRA_Y
				var cell := _on(s, e[0], c + a, v)
				s.paving[(cell.y - s.oy) * S + cell.x - s.ox] = what


## 건물이 선 다음, 가로등보다 먼저 놓는 것들: 신호등, 분리대, 안쪽 길, 큰 것들
static func furnish(s: Sector, look: Dictionary, rng: RandomNumberGenerator, xs: Array[Vector2i], ys: Array[Vector2i]) -> void:
	const A := Sector.AVENUE
	const S := Sector.S
	for c: Vector2i in [Vector2i(A, A), Vector2i(S - 1, A), Vector2i(S - 1, S - 1), Vector2i(A, S - 1)]:
		if s.tiles[c.y * S + c.x] == ".":
			s.tiles[c.y * S + c.x] = "l"
	var all := inners(xs, ys)
	_median(s, look, rng, all)
	for e: Array in all:
		_inner(s, look, rng, all, e)
	for e: Array in look.get("big", []):
		for i in int(e[1]):
			for tries in 8:
				if _curb(s, rng, e[0]):
					break
	if look.get("verge", false):
		# 인도의 차도 쪽 줄이 잔디예요
		for v in range(A + 2, S - 2):
			for c: Vector2i in [Vector2i(A, v), Vector2i(v, A)]:
				if s.tiles[c.y * S + c.x] == "." and s.paving[c.y * S + c.x] == Sector.WALK and not _cross(all, 0 if c.x == A else 1, v, 0) and not s.things.has(Vector2i(s.ox, s.oy) + c):
					s.tiles[c.y * S + c.x] = ","


## 대로 한가운데의 분리대와 선로 위의 것
static func _median(s: Sector, look: Dictionary, rng: RandomNumberGenerator, all: Array) -> void:
	var ave: String = look.get("ave", "")
	for axis in 2:
		var spots: Array[int] = []           # 큰 것이 놓이는 자리 (길을 따라)
		var id: String = {"palm": "bigneon", "tram": "streetcar", "rail": "boxcar"}.get(ave, "")
		if id != "" and rng.randf() < (0.85 if ave == "palm" else 0.3):
			for tries in 12:
				var v := rng.randi_range(14, 48)
				var long: int = Themes.SIZE[id][0]
				if not _cross(all, 1 - axis, v) and not _cross(all, 1 - axis, v + long) and not _cross(all, 1 - axis, v + long / 2) and Plants.put(s, _on(s, axis, 2, v), id, 1 - axis):
					break
		if ave == "cable" and rng.randf() < 0.3:
			Plants.put(s, _on(s, axis, 2, rng.randi_range(14, 48)), "tram", 1 - axis)
		if not ave in ["palm", "tram", "green"]:
			continue
		for v in range(Sector.AVENUE + 3, Sector.S - 3):
			if _cross(all, 1 - axis, v):
				continue
			for a: int in [2, 3]:
				var c := _on(s, axis, a, v)
				var i := (c.y - s.oy) * Sector.S + c.x - s.ox
				if s.tiles[i] == "J":
					if ave != "palm":
						s.things[c]["under"] = ","
					else:
						s.paving[i] = Sector.WALK
					continue
				if s.tiles[i] != ".":
					continue
				if ave == "palm":
					s.paving[i] = Sector.WALK
					if a == 2 + (v / 5) % 2 and v % 5 == 0:
						s.tiles[i] = "k"
					elif a == 3 and v % 10 == 2:
						s.tiles[i] = "x"
				else:
					s.tiles[i] = ","
					if ave == "tram":
						s.paving[i] = Sector.RAIL_X if axis else Sector.RAIL_Y
					elif v % 4 == a - 2:
						s.tiles[i] = "t"


## 길을 따라 v번째 칸에 물이 흐르는지 (물길은 가운데에서 꺾이기도 해요)
static func _flows(s: Sector, axis: int, v: int) -> bool:
	var way: int = s.canal["way"]
	var half := int(s.canal["wide"]) / 2
	return v < int(Canals.MID) + half and way & (Canals.L if axis else Canals.U) != 0 or v >= int(Canals.MID) - half and way & (Canals.R if axis else Canals.D) != 0


## 안쪽 길 하나를 꾸며요
static func _inner(s: Sector, look: Dictionary, rng: RandomNumberGenerator, all: Array, e: Array) -> void:
	var axis: int = e[0]
	var c: int = e[1]
	var g: int = e[2]
	var kind := _inner_kind(s, look, axis)
	var mid := c + (g + 1) / 2
	var hang: Array = look.get("hang", [])
	var every: int = look.get("every", 7)
	if kind == "water":
		# 물 위의 집배. 물을 대기 전에 띄워요
		for i in (2 if g == 8 else 0):
			for tries in 6:
				var v := rng.randi_range(Sector.AVENUE + 4, Sector.S - 14)
				if _flows(s, axis, v) and _flows(s, axis, v + 8) and not _cross(all, axis, v) and not _cross(all, axis, v + 8) and not _cross(all, axis, v + 4) and Plants.put(s, _on(s, axis, c + (3 if rng.randf() < 0.5 else 5), v), "houseboat", 1 - axis):
					break
		var roads := all.filter(func(o: Array) -> bool: return o[0] == axis or _inner_kind(s, look, o[0]) != "water")
		for v in range(Sector.AVENUE + 1, Sector.S - 1):
			if not _flows(s, axis, v) or _cross(roads, axis, v, 0):
				continue                       # 길과 만나는 데는 다리예요
			for a in range(c + 3, c + g - 1):
				var cell := _on(s, axis, a, v)
				var i := (cell.y - s.oy) * Sector.S + cell.x - s.ox
				s.paving[i] = Sector.WATER
				if s.tiles[i] == ".":
					s.tiles[i] = "~"
	for v in range(Sector.AVENUE + 3, Sector.S - 3):
		if _cross(all, axis, v):
			continue
		if not hang.is_empty() and v % every == 3 and (axis == 0 or kind == look.get("inner", "road") or kind == "water"):
			var id: String = hang[(v / every + axis) % hang.size()]
			var size: Array = Themes.SIZE[id]
			if v + int(size[1]) < Sector.S - 3 and not _cross(all, axis, v + int(size[1])):
				Themes.over(s, _on(s, axis, c + (g + 2 - int(size[0])) / 2, v), id, axis, 0, 9)
		for a in range(c, c + g + 2):
			var cell := _on(s, axis, a, v)
			var i := (cell.y - s.oy) * Sector.S + cell.x - s.ox
			var n := a - c
			if s.tiles[i] != "." or s.things.has(cell):
				continue
			elif kind == "water" and (n == 1 or n == g):
				# 물가: 가로등과 나무, 자전거
				s.tiles[i] = "l" if v % 10 == 0 else ("k" if v % 10 == 5 else ("x" if rng.randf() < 0.3 else "."))
			elif kind == "water" and not _flows(s, axis, v) and n == g / 2 and v % 5 == 2:
				s.tiles[i] = "k"               # 물길이 꺾여 나간 뒤의 가로수길
			elif kind == "grass" and n > 1 and n < g and a != mid:
				s.tiles[i] = "t" if rng.randf() < 0.13 else ","
			elif kind == "grass" and (n == 1 or n == g) and v % 10 == 5:
				s.tiles[i] = "l"
			elif kind == "walk" and g >= 5 and a == mid and v % 5 == 2:
				var ids: Array = look.get("mid", ["k"])
				var id: String = ids[(v / 5) % ids.size()]
				s.tiles[i] = "k" if id == "k" else "x"


## 대로 옆 인도의 차도 쪽 줄에 큰 것 하나. 문 앞은 비워 둬요
static func _curb(s: Sector, rng: RandomNumberGenerator, id: String) -> bool:
	var axis := rng.randi_range(0, 1)
	var size: Array = Themes.SIZE[id]
	var turned: bool = id in Themes.TURN
	var lay := 1 - axis if turned else 0
	var cell := _on(s, axis, Sector.AVENUE, rng.randi_range(12, 52))
	var span := Plants.span(id, lay)
	if id == "shed":
		return Themes.over(s, cell, id, lay, 0, 99)
	var deep := span.y if axis else span.x
	if deep > 1:
		for y in range(-1, span.y + 1):
			for x in range(-1, span.x + 1):
				if s.tile_at(cell + Vector2i(x, y)) in ["d", "o"]:
					return false
		# 인도를 다 차지하는 것은 골목 어귀를 피해요
		for i in (span.x if axis else span.y):
			if ".,:".contains(s.tile_at(cell + (Vector2i(i, span.y) if axis else Vector2i(span.x, i)))):
				return false
	return Plants.put(s, cell, id, lay)


## 보통 동네의 폭 세 칸짜리 길: 한쪽에 좁은 인도와 가로등, 모퉁이에 멈춤 표지
static func hood(s: Sector, look: Dictionary) -> void:
	const R := Sector.ROAD
	const S := Sector.S
	var step: int = look.get("step", 6) * 2
	for v in range(R, S):
		for c: Vector2i in [Vector2i(R, v), Vector2i(v, R), Vector2i(S - 1, v), Vector2i(v, S - 1)]:
			var i := c.y * S + c.x
			var cell := Vector2i(s.ox, s.oy) + c
			if s.tiles[i] != "." or s.roof[i] != 0 or s.paving[i] in [Sector.STALL, Sector.ZEBRA_X, Sector.ZEBRA_Y] or s.hold.has_point(cell):
				continue
			s.paving[i] = Sector.WALK
			var far := c.x == S - 1 or c.y == S - 1
			var lamp := v % step == (0 if far else step / 2) and v > R + 3 and v < S - 4
			if not (lamp or corner(cell, false) >= 0 or v % step == (step / 4 + (step / 2 if far else 0)) and v > R + 3 and v < S - 4 and Region._hash(cell.x, cell.y) % 3 == 0):
				continue
			if s.things.has(cell) or s.loot.has(Vector3i(cell.x, cell.y, 0)) or s._vehicle_near(cell, 2.0) or s.start_cell.x >= 0 and Vector2(cell - s.start_cell).length() < 5.0 or s.traders.has(cell):
				continue
			var shut := false
			for y in range(-1, 2):
				for x in range(-1, 2):
					shut = shut or not s.tile_at(cell + Vector2i(x, y)) in [".", ",", "#", "", "t", "F", "k"]
			if not shut:
				s.tiles[i] = "l" if lamp or corner(cell, false) >= 0 else "x"


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

## 길가의 것 하나: 가로등, 신호등, 물건
static func draw_thing(v: IsoView, cell: Vector2i, t: String, look: Dictionary) -> void:
	var foot := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	var way := -1                       # 차도가 있는 쪽
	for i in 4:
		var c := cell + WAY[i]
		if v.world.tile_at(c) == "." and not v.world.is_sidewalk(c.x, c.y):
			way = i
			break
	var id := ""
	if t == "l":
		var arm := corner(cell, v.world.plan.dense_at(v.world.sector_key(cell)) > 0)
		if arm >= 0:
			id = "s_sig_%s/%d" % [look["sig"] if v.world.plan.dense_at(v.world.sector_key(cell)) > 0 else "stop", arm]
		else:
			id = "s_lamp_%s/%d" % [look["lamp"], maxi(0, way)]
	else:
		var all: Array = look["things"]
		if way < 0 and look.has("mid"):
			all = look["mid"].filter(func(e: String) -> bool: return e != "k")
		var name: String = all[Region._hash(cell.x * 5 + 1, cell.y * 3) % all.size()]
		if name in CLASSIC:
			v._prop_art("s_%s%d/0" % [name, way & 1 if way >= 0 else 0], foot)
			return
		id = "s_st_%s/%d" % [name, 2 + (way & 1 if way >= 0 else Region._hash(cell.x, cell.y) & 1)]      # 앞쪽이 보이게
	v._prop_art(id, foot)
	glow(v, id, foot)


## 등이 달린 자리 (화면 좌표). 빛무리를 여기에 띄워요 (glare.gd)
static func head(w: WorldMap, cell: Vector2i, look: Dictionary) -> Vector2:
	var out := Vector2.ZERO
	for d in WAY:
		var c := cell + d
		if w.tile_at(c) == "." and not w.is_sidewalk(c.x, c.y):
			out = Vector2(d) * float(look.get("out", 0.0))
			break
	return w.iso(w.center_of(cell) + out * WorldMap.TILE) - Vector2(0, float(look.get("up", 84.0)))


## 빛나는 곳: 도시에 전기가 있으면 밤에 환하고, 끊기면 꺼져 있어요
static func glow(v: IsoView, id: String, at: Vector2, alpha := 1.0) -> void:
	var on := shine(v)
	if on.a > 0.0 and Art.has(id + "g"):
		v._m.sprite(Art.at(id + "g"), at, Color(on, on.a * alpha))


## 빛나는 곳에 덧칠할 색. 낮에는 그대로 둬요
static func shine(v: IsoView) -> Color:
	if not v.world.mains:
		return Color(0.42, 0.44, 0.48, 0.62)
	var k := v._seen_night
	return Color(1.0 + 4.6 * k, 1.0 + 4.0 * k, 1.0 + 2.4 * k, 1.0 if k > 0.0 else 0.0)


## 밤에 켜진 가게 간판의 밝기. 환락가는 거의 다 번쩍이고, 산골과 농촌은 드문드문 희미해요 [밝기, 열에 몇 집]
const NEON := {"neon": [4.2, 10], "china": [3.6, 9], "glass": [3.2, 8], "magic": [3.0, 8], "jazz": [2.8, 7], "diner": [3.4, 9], "harbor": [2.4, 7], "western": [1.0, 4], "alpine": [1.2, 4], "farm": [1.0, 3], "log": [0.9, 3], "rust": [1.4, 3], "hanok": [1.6, 5]}

static func neon(v: IsoView, theme: String, mix: int, lit: bool) -> float:
	if not lit or v._seen_night <= 0.0:
		return 1.0
	var e: Array = NEON.get(theme, [2.0, 6])
	return 1.0 + float(e[0]) * v._seen_night if absi(mix) % 10 < int(e[1]) else 1.0


## 켜진 신호등: 신호마다 색이 바뀌어요. 전기가 끊기면 깜깜해요
const HEADS := {"glass": [[-1.9, 0.5, 106], [0.5, 0.7, 72]], "neon": [[-1.9, 0.5, 106]], "post": [[0.5, 0.35, 66], [0.5, 0.65, 66]], "stripe": [[0.5, 0.5, 74]], "rust": [[-1.7, 0.5, 92]]}
const HEAD := 0.55            # 신호등 머리의 크기 (street_props.gd의 HEAD)
static func bulbs(sig: String, arm: int, lit: int) -> Array:
	var out := []
	for e: Array in HEADS.get(sig, []):
		var p := Vector2(e[0] - 0.5, e[1] - 0.5) + Vector2(0.14 if arm in [0, 1] else -0.14, 0) * HEAD       # 보이는 쪽 면
		out.append([p.rotated(arm * PI * 0.5), e[2] + (5.6 + lit * 11.0) * HEAD])
	if sig == "side":
		out.append([Vector2(-1.83 + (2 - lit) * 0.205 - 0.5, -0.07 if arm in [1, 2] else 0.07).rotated(arm * PI * 0.5), 118.0])
	return out


## 매 프레임 바뀌는 것: 켜진 신호등과 맨홀에서 오르는 김
static func live(v: IsoView, cell: Vector2i, t: String, look: Dictionary) -> void:
	if t == "l":
		if not v.world.mains or not Art.has("bulb"):
			return
		var arm := corner(cell, v.world.plan.dense_at(v.world.sector_key(cell)) > 0)
		if arm < 0 or v.world.plan.dense_at(v.world.sector_key(cell)) == 0:
			return
		# 남북과 동서가 번갈아 초록 → 노랑 → 빨강. 네거리마다 때가 조금씩 달라요
		var turn := fposmod(v._time + float(Region._hash(cell.x + 8 >> 6, cell.y + 8 >> 6) % 24) + (12.0 if arm & 1 else 0.0), 24.0)
		var lit := 0 if turn < 10.0 else (1 if turn < 12.0 else 2)
		var hot := Rides._hot(v)
		var col: Color = [Color(0.3, 1.0, 0.55), Color(1.0, 0.78, 0.2), Color(1.0, 0.24, 0.16)][lit]
		for e: Array in bulbs(look["sig"], arm, lit):
			v._m.sprite(Art.at("bulb"), v._iso_t(cell.x + 0.5 + e[0].x, cell.y + 0.5 + e[0].y) - Vector2(0, e[1]), Color(col.r * hot.r, col.g * hot.g, col.b * hot.b, 1.0), 1.5 * HEAD)
	elif look["things"].has("steam"):
		var all: Array = look["things"]
		if all[Region._hash(cell.x * 5 + 1, cell.y * 3) % all.size()] == "steam":
			var at := v._iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, 80)
			for i in 7:
				var k := fposmod(v._time * 0.16 + i / 7.0, 1.0)
				v._m.circle(at + Vector2(sin(i * 2.3 + v._time * 0.7) * (2.0 + 9.0 * k) + 16.0 * k * k, -62.0 * k), 4.0 + 15.0 * k, Color(0.93, 0.94, 0.95, 0.2 * (1.0 - k) * minf(1.0, k * 6.0)))


## 평평한 지붕의 [무늬, 색]. mix = 건물마다 다른 수
static func roof(look: Dictionary, mix: int) -> Array:
	var all: Array = look.get("roof", [])
	return all[mix % all.size()] if not all.is_empty() else []


## 차도의 색칠: 버스와 자전거 차로, 선로
static func paint(v: IsoView, x: int, y: int, pts: PackedVector2Array, code: int, look: Dictionary) -> void:
	match code:
		Sector.BUS:
			v._m.poly(pts, Color(0.5, 0.14, 0.11, 0.62))
			var row := y if x & 63 < Sector.AVENUE else x
			if x & 63 < Sector.AVENUE and x & 63 == 1:
				v._m.line(v._iso_t(x + 0.94, y), v._iso_t(x + 0.94, y + 1), Color(0.95, 0.95, 0.93, 0.75), 2.0)
			elif y & 63 == 1:
				v._m.line(v._iso_t(x, y + 0.94), v._iso_t(x + 1, y + 0.94), Color(0.95, 0.95, 0.93, 0.75), 2.0)
			if row & 1 == 0 and row % 16 == 4:
				v._m.poly(_flat(v, x + 0.2, y + 0.2, 0.6, 0.6), Color(0.95, 0.95, 0.93, 0.8))
		Sector.BIKE:
			v._m.poly(pts, Color(Color(String(look.get("bike", "3f8a5a"))), 0.72))
			var along_y := x & 63 < Sector.AVENUE and y & 63 >= Sector.AVENUE
			var edge := 0.96 if (x if along_y else y) & 63 == 0 else 0.04
			if along_y:
				v._m.line(v._iso_t(x + edge, y), v._iso_t(x + edge, y + 1), Color(0.95, 0.95, 0.93, 0.8), 2.0)
			else:
				v._m.line(v._iso_t(x, y + edge), v._iso_t(x + 1, y + edge), Color(0.95, 0.95, 0.93, 0.8), 2.0)
			var step := y if along_y else x
			if step % 12 == 5:                 # 자전거 그림: 바퀴 둘과 몸통
				var a := v._iso_t(x + 0.5, y + 0.26) if along_y else v._iso_t(x + 0.26, y + 0.5)
				var b := v._iso_t(x + 0.5, y + 0.74) if along_y else v._iso_t(x + 0.74, y + 0.5)
				for c: Vector2 in [a, b]:
					v._m.poly(v._ellipse(c, 5.0, 2.8), Color(0.96, 0.96, 0.94, 0.85))
					v._m.poly(v._ellipse(c, 3.0, 1.6), Color(Color(String(look.get("bike", "3f8a5a"))).lerp(Color("70747a"), 0.3), 0.95))
				v._m.line(a, b, Color(0.96, 0.96, 0.94, 0.85), 1.6)
		Sector.RAIL_Y, Sector.RAIL_X:
			var up := code == Sector.RAIL_Y
			if look.get("ave", "") == "rail":
				for k: float in [0.1, 0.6]:      # 침목
					v._m.poly(_flat(v, x, y + k, 1.0, 0.24) if up else _flat(v, x + k, y, 0.24, 1.0), Color(0.24, 0.18, 0.13, 0.85))
			for k: Array in [[2.6, Color(0.1, 0.1, 0.11, 0.7), 0.0], [1.5, Color(0.72, 0.72, 0.74, 0.95), -0.5]]:
				var d := Vector2(0, k[2])
				v._m.line((v._iso_t(x + 0.5, y) if up else v._iso_t(x, y + 0.5)) + d, (v._iso_t(x + 0.5, y + 1) if up else v._iso_t(x + 1, y + 0.5)) + d, k[1], k[0])


static func _flat(v: IsoView, x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([v._iso_t(x, y), v._iso_t(x + w, y), v._iso_t(x + w, y + h), v._iso_t(x, y + h)])
