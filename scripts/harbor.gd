class_name Harbor
extends RefCounted
## 바닷가를 메워 지은 것들: 바다 도시 둘의 무역항(quay)과 해군기지(navy) 하나. 도시의 구역은 하나도 안 써요.
## 도면은 공항, 군부대와 같은 틀을 써요 (airport.gd): u = 해안을 따라 동쪽, v = 뭍에서 바다 쪽. 바다는 늘 남쪽이라 돌리지 않아요.
## 항구: 컨테이너 부두와 크레인, 여객선 터미널, 어항과 어촌, 방파제와 등대. 해군기지: 뭍은 군부대의 구역을 그대로 쓰고, 부두에 군함이 서요.
## 배는 뱃머리가 바다를 봐요. 항공모함만은 진짜 건물 두 채라서 안에 들어가고 비행갑판까지 올라갈 수 있어요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 14
const NAMES: Array[String] = ["그레이하버 항", "포그헤이븐 항", "그레이하버 해군기지"]
## 땅의 종류 셋 더 (0~8은 airport.gd와 garrison.gd)
const WATER := 9
const BASIN := 10                     # 물을 뺀 드라이독의 바닥
const PLANK := 11                     # 떠 있는 널판 부두

const PORT: Array[String] = [
	"TTTGWWWWpEpVVV",
	"RRRgWWWWpEpVeV",
	"CCCgCCCCSESNeI",
	"CCCgCCCCLLLNeM",
	"QQQQQQQQlllfff",
]
const NAVY: Array[String] = [
	"......e.......",
	"VVBBMQGCBBVSOO",
	"KKSYBHDHBBSSOO",
	"KKSSBHDHNSSAAA",
	"XXwwwwawwwdddA",
	"qqqqqqqqqqdddq",
]
const ZONES := {"T": "hb_trucks", "G": "hb_gate", "g": "hb_yard", "W": "hb_store", "p": "hb_park", "E": "hb_way", "V": "hb_village", "R": "hb_rail", "C": "hb_yard", "S": "hb_square", "N": "hb_nets", "e": "hb_street", "I": "hb_ice",
	"L": "hb_term", "M": "hb_market", "Q": "hb_quay", "l": "hb_ferry", "f": "hb_fish", "~": "hb_sea"}
const ZONES_NAVY := {"X": "mil_dockyard", "w": "mil_dockyard", "a": "mil_anchor", "d": "mil_drydock", "q": "mil_quay", "~": "mil_piers"}

## 물 위로 나간 땅 [네모, 바닥]
const DECK_PORT: Array[Array] = [
	[Rect2i(40, 320, 46, 150), 3], [Rect2i(150, 320, 106, 172), 3], [Rect2i(560, 320, 44, 146), 6],
	[Rect2i(884, 320, 9, 179), 3], [Rect2i(690, 488, 203, 11), 3], [Rect2i(3, 320, 9, 179), 3], [Rect2i(3, 488, 116, 11), 3],
	[Rect2i(716, 320, 3, 46), PLANK], [Rect2i(748, 320, 3, 46), PLANK], [Rect2i(780, 320, 3, 46), PLANK], [Rect2i(812, 320, 3, 46), PLANK], [Rect2i(844, 320, 3, 46), PLANK], [Rect2i(862, 402, 22, 3), PLANK], [Rect2i(862, 430, 22, 3), PLANK],
]
const DECK_NAVY: Array[Array] = [
	[Rect2i(222, 384, 26, 172), 3], [Rect2i(340, 384, 18, 156), 3], [Rect2i(470, 384, 18, 156), 3], [Rect2i(600, 384, 18, 130), 3],
	[Rect2i(884, 384, 9, 243), 3], [Rect2i(560, 616, 333, 11), 3], [Rect2i(3, 384, 9, 200), 3],
]
const DOCK := Rect2i(690, 288, 24, 92)      # 드라이독
const CARRIER := Rect2i(200, 386, 22, 126)  # 항공모함의 몸통 (건물 두 채)


# ---------------------------------------------------------------- 자리 고르기 (region.gd가 마지막에 불러요)

static func claim(plan: Region) -> void:
	for e: Array in [["그레이하버", "quay", 0], ["포그헤이븐", "quay", 1], ["그레이하버", "navy", 2]]:
		var towns := plan.towns.filter(func(t: Dictionary) -> bool: return t["name"] == e[0])
		if towns.is_empty() or not _seat(plan, towns[0], e[1], e[2]):
			push_warning("바닷가에 자리가 없어요: %s" % NAMES[e[2]])


static func _seat(plan: Region, t: Dictionary, kind: String, no: int) -> bool:
	var land := PORT.size() if kind == "quay" else NAVY.size()
	var deep := land + (3 if kind == "quay" else 4)
	var spots: Array = []
	for x in range(3, Region.SW - LONG - 3):
		# 매립지의 끝은 이 폭에서 해안이 가장 바다 쪽으로 나온 데예요. 그래서 양옆은 늘 물이나 모래톱이에요
		var low := 0.0
		for i in range(-1, LONG * 4 + 2):
			low = maxf(low, plan.coast_y(x * 64 + i * 16))
		var at := Vector2i(x, ceili(low / 64.0) - land)
		var away := maxf(0.0, maxf(float(int(t["x"]) - x - LONG + 1), float(x - int(t["x"]))))
		spots.append([away, at])
	spots.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0])
	for e: Array in spots:
		var one := {"kind": kind, "at": e[1], "size": Vector2i(LONG, deep), "long": LONG, "deep": deep, "face": 0, "town": t["name"], "name": NAMES[no], "look": no, "t0": 0, "t1": 0, "mid": 6, "rows": [], "fate": Garrison.FLIGHT, "work": 5}
		for row in deep:
			one["rows"].append("camp" if kind == "navy" and row < land - 2 else "quay")
		one["grid"] = NAVY if kind == "navy" else PORT
		if not _open(plan, one, land):
			continue
		var way := _way(plan, one)
		if way.is_empty():
			continue
		one["way"] = way
		plan.harbors.append(one)
		for y in deep:
			for x in LONG:
				var k: Vector2i = one["at"] + Vector2i(x, y)
				plan.ports[k] = one
				plan.places[k] = zone_id(one, x, y)
		for w: Array in way:
			plan.roads[w[0].y * Region.SW + w[0].x] |= int(w[1])
		return true
	return false


static func zone_id(one: Dictionary, su: int, row: int) -> String:
	var z := zone(one, su, row)
	if one["kind"] == "navy":
		return ZONES_NAVY[z] if ZONES_NAVY.has(z) else Garrison.ZONES[z]
	return ZONES[z]


static func zone(one: Dictionary, su: int, row: int) -> String:
	var grid := NAVY if one["kind"] == "navy" else PORT
	return grid[row][su] if row >= 0 and row < grid.size() and su >= 0 and su < LONG else "~"


static func _open(plan: Region, one: Dictionary, land: int) -> bool:
	var at: Vector2i = one["at"]
	if at.y + int(one["deep"]) >= Region.SH:
		return false
	for p: Vector2 in plan.river:            # 강어귀는 막지 않아요
		if p.y > at.y * 64 - 64 and p.x > at.x * 64 - 160 and p.x < (at.x + LONG) * 64 + 160:
			return false
	for y in int(one["deep"]):
		for x in LONG:
			var k := at + Vector2i(x, y)
			if plan.kind_at(k) != Region.WILD or not plan.town_at(k).is_empty() or plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.burrows.has(k) or plan.ports.has(k) or plan.venues.has(k) or plan.roads_at(k) != 0:
				return false
			if y == 0 and plan.is_wet(k) or Vector2(k - plan.start_key).length() < 4.0:
				return false
	return true


## 뭍 쪽 변을 따라 난 길과, 거기서 가장 가까운 길까지. 구역의 모퉁이를 하나씩 짚어 가며 찾아요. 못 이으면 빈 목록
static func _way(plan: Region, one: Dictionary) -> Array:
	var at: Vector2i = one["at"]
	var out: Array = []
	for i in LONG:
		out.append([at + Vector2i(i, 0), 2])
	var from := {}
	var queue: Array[Vector2i] = []
	for i in LONG + 1:
		var v := at + Vector2i(posmod(i + 6, LONG + 1), 0)
		from[v] = null
		queue.append(v)
	var no := 0
	while no < queue.size() and no < 6000:
		var v := queue[no]
		no += 1
		# 모퉁이에 닿은 길이 이미 있으면 끝
		var met := false
		for e: Array in [[v, 2], [v + Vector2i.LEFT, 2], [v, 1], [v + Vector2i.UP, 1]]:
			met = met or plan.roads_at(e[0]) & int(e[1]) != 0
		if met:
			var k := v
			if plan.kind_at(v) == Region.WILD and plan.roads_at(v) == 0 and not plan.ports.has(v) and not plan.is_wet(v):
				out.append([v, 1])           # 꺾이는 모퉁이가 비지 않게
			while from[k] != null:
				out.append(from[k][1])
				k = from[k][0]
			return out
		for e: Array in [[Vector2i.UP, v + Vector2i.UP, 1], [Vector2i.LEFT, v + Vector2i.LEFT, 2], [Vector2i.RIGHT, v, 2], [Vector2i.DOWN, v, 1]]:
			var to: Vector2i = v + e[0]
			var k: Vector2i = e[1]
			if from.has(to) or not plan.has(k) or not plan.has(to) or plan.ports.has(k) or not Airport._free(plan, k) or absi(to.x - at.x) > 60 or at.y - to.y > 40:
				continue
			from[to] = [v, [k, e[2]]]
			queue.append(to)
	return []


# ---------------------------------------------------------------- 도면

static func quay(one: Dictionary) -> int:
	return (PORT.size() if one["kind"] == "quay" else NAVY.size()) * 64


static func surf(one: Dictionary, u: int, v: int) -> int:
	var line := quay(one)
	var navy: bool = one["kind"] == "navy"
	if v >= line:
		if navy and CARRIER.has_point(Vector2i(u, v)):
			return Airport.APRON
		for e: Array in DECK_NAVY if navy else DECK_PORT:
			if (e[0] as Rect2i).has_point(Vector2i(u, v)):
				return e[1]
		return WATER
	var su := u >> 6
	var row := v >> 6
	var lu := u & 63
	var w := v & 63
	var z := zone(one, su, row)
	if navy:
		if DOCK.has_point(Vector2i(u, v)):
			return BASIN
		if row < 4:
			return Garrison.surf(one, u, v)
		if z == "a" and row == 4:
			return Airport.KERB if Vector2(lu - 32, w - 34).length() < 20.0 or lu >= 26 and lu < 38 else (Airport.ROAD if w < 7 else Airport.GRASS)
		if row == 4 and w < 7:
			return Airport.ROAD
		return Airport.GRASS if u < 5 or u >= LONG * 64 - 5 else Airport.APRON
	if v < 4:
		return Airport.ROAD
	if u < 4 or u >= LONG * 64 - 4:
		return Airport.GRASS
	if su < 8:
		if su == 3 and lu >= 22 and lu < 42 and row < 4 or row > 0 and w < 7 or lu < 7 and su > 0:
			return Airport.ROAD
		return Airport.GRASS if v < 10 else Airport.APRON
	match z:
		"E":
			if row == 2 and w > 30:
				return Airport.KERB
			return Airport.ROAD if lu >= 22 and lu < 42 or row == 2 and w < 7 else (Airport.KERB if lu >= 14 and lu < 50 else Airport.GRASS)
		"p":
			return Airport.LOT if lu >= 8 and lu < 58 and w >= 8 and w < 60 else (Airport.ROAD if w >= 28 and w < 36 else Airport.GRASS)
		"S", "L", "l":
			return Airport.KERB if row > 2 or w >= 8 else Airport.GRASS
		"V":
			return Airport.ROAD if w >= 30 and w < 34 or row == 0 and su == 12 and lu >= 28 and lu < 36 else Airport.GRASS
		"e":
			return Airport.ROAD if lu >= 28 and lu < 36 else (Airport.KERB if lu >= 24 and lu < 40 else Airport.GRASS)
		"N":
			return Garrison.DIRT if lu > 5 and lu < 60 else Airport.GRASS
	return Airport.APRON


## 바닥의 줄: 철길, 차로, 야적장의 칸, 부두 끝의 노란 띠
static func lines(one: Dictionary, add: Callable) -> void:
	var line := quay(one)
	if one["kind"] == "navy":
		# 부두 쪽(넷째 줄 아래)은 마당이라 차선이 없어요
		Garrison.lines(one, func(u: float, v: float, w: float, h: float, col: Color) -> void:
			if v < 4 * 64 + 7.0:
				add.call(u, v, w, h, col))
	else:
		for t: float in [15.0, 27.0, 39.0, 51.0]:           # 화물 철길 넷
			_rail(add, 8.0, 64.0 + t, 182.0)
		for su: int in [0, 1, 2, 4, 5, 6, 7]:
			for row in [2, 3]:
				for i in 3:
					for k in 5:
						add.call(su * 64 + 8 + k * 11.0, row * 64 + 11.6 + i * 17.0, 8.0, 0.2, Airport.WHITE)
		for i in 26:
			add.call(3 * 64 + 31.8, 8 + i * 10.0, 0.4, 5.0, Airport.AMBER)
			add.call(9 * 64 + 31.8, 8 + mini(i, 13) * 10.0, 0.4, 5.0, Airport.WHITE)
		for su: int in [8, 10]:
			for i in 12:
				for w: float in [9.0, 40.0, 73.0, 104.0]:
					add.call(su * 64 + 9 + i * 4.0, w, 0.16, 7.0, Airport.WHITE)
	var decks: Array = [[Rect2i(4, line - 320 + 316, LONG * 64 - 8, 4), 3]] + (DECK_NAVY if one["kind"] == "navy" else DECK_PORT)
	for i in decks.size():                       # 물가의 노란 띠와 방현재의 그늘
		var r: Rect2i = decks[i][0]
		if decks[i][1] == PLANK:
			continue
		var c := Airport.AMBER
		if i == 0:
			add.call(r.position.x, r.end.y - 0.7, r.size.x, 0.35, c)
		else:
			add.call(r.position.x + 0.4, r.position.y, 0.35, r.size.y - 0.4, c)
			add.call(r.end.x - 0.7, r.position.y, 0.35, r.size.y - 0.4, c)
			add.call(r.position.x + 0.4, r.end.y - 0.7, r.size.x - 0.8, 0.35, c)
	for r: Array in ([[152.0, 172.0], [167.0, 172.0], [42.0, 150.0], [57.0, 150.0]] if one["kind"] == "quay" else []):      # 크레인이 다니는 레일
		add.call(r[0], 320.0, 0.5, r[1] - 2.0, Color(0.16, 0.15, 0.14, 0.85))
		add.call(r[0] + 0.2, 320.0, 0.1, r[1] - 2.0, Color(0.7, 0.7, 0.7, 0.8))


static func _rail(add: Callable, u: float, v: float, long: float) -> void:
	add.call(u, v - 1.3, long, 2.6, Color(0.36, 0.32, 0.28, 0.75))
	for i in int(long / 1.2):
		add.call(u + i * 1.2, v - 1.1, 0.4, 2.2, Color(0.24, 0.17, 0.12, 0.9))
	for d: float in [-0.75, 0.65]:
		add.call(u, v + d, long, 0.12, Color(0.72, 0.72, 0.72, 0.9))


# ---------------------------------------------------------------- 배와 크레인 (airport.gd의 여객기처럼 그려요)

static func pieces(one: Dictionary) -> Array:
	var out: Array = []
	if one["kind"] == "navy":
		out = Garrison.pieces(one)
		out += [_ship(one, "carrierbow", 199, 512), _ship(one, "destroyer", 329, 390), _ship(one, "destroyer", 329, 462), _ship(one, "destroyer", 459, 462), _ship(one, "mercyship", 585, 388), _ship(one, "destroyer", 697, 300, true)]
		for e: Array in [["subm", 250, 394], ["subm", 250, 452], ["subm", 360, 400], ["trawlerb", 490, 392], ["tugboat", 490, 410], ["tugboat", 490, 426]]:
			out.append(_ship(one, e[0], e[1], e[2]))
		out.append(_ship(one, "carferry", 455, 392))
		return out
	for e: Array in [[129, 326, "abbridge"], [19, 326, "cb"]]:
		var kinds: Array = ["boxshipb", "boxbridge", "boxshipa", "boxshipb", "boxshipa", "boxshipc", "boxshipb", "boxshipa"] if e[0] == 129 else ["boxshipc", "boxbridge", "boxshipc", "boxshipb", "boxshipc", "boxshipa"]
		for i in kinds.size():
			out.append(_ship(one, kinds[i], e[0], e[1] + i * 16))
		out.append(_ship(one, "boxbow", e[0], e[1] + kinds.size() * 16))
	var kinds := ["cruisec", "cruiseb", "cruised", "cruisea", "cruisec", "cruised"]
	for i in kinds.size():
		out.append(_ship(one, kinds[i], 537, 324 + i * 16))
	out.append(_ship(one, "cruisebow", 537, 324 + kinds.size() * 16))
	out.append(_ship(one, "carferry", 606, 330))
	for e: Array in [[257, 338], [257, 354], [87, 332]]:
		out.append(_ship(one, "tugboat", e[0], e[1]))
	for i in 5:                            # 어선들. 널판 부두마다 양옆에
		var u := 716 + i * 32
		for k in 2:
			var h := posmod(hash([one["at"], i, k]), 10)
			if h < 8:
				out.append(_ship(one, "trawler" if (h + i) % 2 else "trawlerb", u - 5, 324 + k * 20))
			if h % 5 != 1:
				out.append(_ship(one, "yacht" if i > 2 else ("trawlerb" if h % 2 else "trawler"), u + 4, 326 + k * 19))
	for v: int in [346, 392, 436]:
		out.append(_crane(one, 126, v))
	out.append(_crane(one, 16, 380))
	return out


## u, v에 왼쪽 위를 맞춘 배 하나. dry = 물이 아니라 땅에 올라앉아 있어요
static func _ship(one: Dictionary, id: String, u: int, v: int, dry := false) -> Dictionary:
	var size: Array = Themes.SIZE[id]
	var r := Airport.area(one, Rect2i(u, v, size[0], size[1]))
	var far := {}
	var near := {}
	var solid: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := x - y
			far[k] = mini(int(far.get(k, 99999999)), x + y)
			near[k] = maxi(int(near.get(k, -99999999)), x + y)
			if x < r.position.x + 1 or y < r.position.y + 1 or x >= r.end.x - 1 or y >= r.end.y - 1 or dry:
				solid.append(Vector2i(x, y))
	return {"id": id, "c": Vector2(r.position) + Vector2(r.size) * 0.5, "rect": r, "solid": solid, "as": "hull", "far": far, "high": float(size[2]), "looks": [["m_%s_0/0" % id, near]]}


## 안벽 크레인. 다리 넷은 부두에 서고 팔은 배 위로 뻗어요. 팔은 밑의 배보다 나중에 그려야 해서, 배의 앞 모서리(u + 24)에 앞뒤를 맞춰요
static func _crane(one: Dictionary, u: int, v: int) -> Dictionary:
	var size: Array = Themes.SIZE["stscrane"]
	var r := Airport.area(one, Rect2i(u, v, size[0], size[1]))
	var near := {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := x - y
			var d := x + y
			if x < r.position.x + 24:
				d = (r.position.x + 24) * 2 - k
			near[k] = maxi(int(near.get(k, -99999999)), d)
	var solid: Array[Vector2i] = []
	for lu: int in [25, 26, 27, 40, 41, 42]:
		for lv: int in [0, 1, 10, 11]:
			solid.append(r.position + Vector2i(lu, lv))
	return {"id": "stscrane", "c": Vector2(r.position) + Vector2(r.size) * 0.5, "rect": r, "solid": solid, "as": "hull", "clear": true, "high": float(size[2]), "looks": [["m_stscrane_0/0", near]]}


## 지붕에 붙은 이름. [시작점, 끝점, 대각선, 그림, 높이, 틀 없이]
static func sign_of(one: Dictionary) -> Array:
	var out: Array = [Vector2(6 * 64 + 26.0, 64 + 24.1), Vector2(6 * 64 + 38.0, 64 + 24.1), 0, "hb_2", 161.0, true]
	if one["kind"] == "quay":                # 여객 터미널의 남쪽 처마
		out = [Vector2(9 * 64 + 18.0, 3 * 64 + 40.1), Vector2(9 * 64 + 46.0, 3 * 64 + 40.1), 0, "hb_%d" % one["look"], WorldMap.height_of(2) + 6.0]
	var o := Vector2(one["at"]) * 64.0
	out[0] += o
	out[1] += o
	out[2] = ceili(maxf(out[0].x + out[0].y, out[1].x + out[1].y)) + 2
	return out


# ---------------------------------------------------------------- 짓기

const NOTES: Array[String] = [
	"출항 허가서\n\n목적지 칸이 세 번 지워졌다.\n마지막에는 그냥 '바다'라고 적혀 있다.",
	"크레인 기사의 쪽지\n\n위에서는 다 보인다.\n배에서 내린 사람이 부두 끝까지 뛰어간다.\n뒤에서 따라오는 것도 뛴다.\n나는 사흘째 안 내려가고 있다.",
	"여객 터미널 안내문\n\n오늘 배는 모두 결항이다.\n그 밑에 누군가 연필로 썼다.\n어제도 그랬다.\n그 밑에 다른 사람이 썼다.\n내일도.",
	"승선 명단\n\n이름이 이천 명쯤 된다.\n붉은 줄이 그어진 이름이 하루마다 두 배로 늘어난다.\n마지막 장에는 줄만 있다.",
	"어촌계 칠판\n\n오늘 나간 배 열하나.\n들어온 배 둘.\n그물에 걸린 것은 바다에 도로 넣을 것. 움직여도 넣을 것.",
	"등대지기의 일지\n\n불을 켜 두면 배가 온다.\n배가 오면 사람이 내린다.\n내린 사람이 다 사람은 아니었다.\n오늘부터 불을 끈다.",
	"함장의 명령서\n\n항공모함은 출항하지 않는다.\n환자는 아래 갑판에 두고 문을 잠근다.\n비행갑판의 사람들은 식량이 떨어질 때까지 내려오지 않는다.\n\n날짜가 여섯 주 전이다.",
	"수병의 편지\n\n배에 있으면 안전하다고 했다.\n물이 사방을 막아 주니까.\n안에서 시작되면 물이 사방을 막는다는 뜻이기도 하다.",
	"잠수함 당직 기록\n\n두 척은 떠났다. 갈 곳은 아무도 모른다.\n우리 배는 해치가 안에서 잠겨 있다.\n두드리면 대답한다. 말로는 안 한다.",
	"조선소 작업 지시\n\n선체 밑의 구멍을 때울 것.\n구멍은 밖에서 뚫린 게 아님.\n야간 작업 금지.",
	"병원선 간판에 붙은 종이\n\n더 못 태웁니다.\n약도 침대도 없습니다.\n아이만이라도 태워 달라고 하지 마세요. 다들 그 말을 합니다.",
]


static func _note(s: Sector, one: Dictionary, u: int, v: int, no: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[no]})


## 크기표대로 물건 하나. turned = 돌려서
static func _p(s: Sector, one: Dictionary, id: String, u: int, v: int, turned := false) -> bool:
	return Airport._put_as(s, one, id, u, v, Plants.span(id, int(turned)))


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var p := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32))
	var su := p.x >> 6
	var row := p.y >> 6
	var u := su * 64
	var v := row * 64
	var navy: bool = one["kind"] == "navy"
	_fence(s, one)
	if p.y >= quay(one):
		_afloat(s, rng, one, u, v)
	elif navy and (row < 4 or zone(one, su, row) == "A"):
		Garrison.fill(s, rng, one)
	elif navy:
		_dockyard(s, rng, one, su, row, u, v)
	else:
		_port(s, rng, one, su, row, u, v)
	if not navy or row >= 4:
		_edges(s, one)


## 물가의 말뚝과 방파제의 콘크리트 덩어리, 등대
static func _edges(s: Sector, one: Dictionary) -> void:
	var navy: bool = one["kind"] == "navy"
	var line := quay(one)
	var here := Rect2i(Vector2i(s.ox, s.oy) - one["at"] * 64, Vector2i(64, 64))
	var box := here.intersection(Rect2i(8, line - 2, LONG * 64 - 16, 1))
	for u in range(box.position.x, box.end.x):
		if box.has_area() and u % 12 == 5:
			_p(s, one, "bollard", u, line - 2)
	for e: Array in DECK_NAVY if navy else DECK_PORT:
		var r: Rect2i = e[0]
		if e[1] == PLANK or not r.intersects(here):
			continue
		if r.size.x == 9 or r.size.y == 11:          # 방파제
			var along := r.size.y == 11
			for i in range(0, (r.size.x if along else r.size.y) - 2, 3):
				var at := Vector2i(r.position.x + i, r.end.y - 3) if along else Vector2i(r.position.x if r.position.x < 400 else r.end.x - 3, r.position.y + i)
				_p(s, one, "tetra", at.x, at.y)
			continue
		for v in range(maxi(r.position.y + 4, here.position.y), mini(r.end.y - 2, here.end.y)):
			if v % 12 == 5:
				_p(s, one, "bollard", r.position.x + 1, v)
				_p(s, one, "bollard", r.end.x - 2, v)
	for at: Vector2i in ([Vector2i(562, 618)] if navy else [Vector2i(692, 490), Vector2i(114, 490)]):
		_p(s, one, "lighthouse", at.x, at.y)


static func _fence(s: Sector, one: Dictionary) -> void:
	if one["kind"] == "navy":
		Garrison.front(s, one)
		for r: Rect2i in [Rect2i(3, Garrison.WALL + 1, 1, 384 - Garrison.WALL - 1), Rect2i(LONG * 64 - 4, Garrison.WALL + 1, 1, 384 - Garrison.WALL - 1)]:
			Airport._strip(s, one, r, "F")
		for row in range(2, 6, 2):
			for u: int in [5, LONG * 64 - 8]:
				Garrison._stand(s, one, "guardtower", u, row * 64 + 40)
		return
	# 컨테이너 부두만 보세 구역이라 울타리로 막혀 있어요
	var end := 8 * 64 + 2
	for r: Rect2i in [Rect2i(5, 9, end - 5, 1), Rect2i(5, 9, 1, 309), Rect2i(end, 9, 1, 309)]:
		Airport._strip(s, one, r, "F")
	Airport._strip(s, one, Rect2i(3 * 64 + 22, 9, 20, 1), ".")
	for r: Rect2i in [Rect2i(end, 200, 1, 4), Rect2i(end, 290, 1, 6), Rect2i(100, 9, 3, 1), Rect2i(410, 9, 4, 1), Rect2i(5, 150, 1, 3)]:
		Airport._strip(s, one, r, ".")


## 컨테이너 더미. 안쪽에 더 높이 쌓여 있어요
static func _stack(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> bool:
	return _p(s, one, ["boxstacka", "boxstackb", "boxstacka", "boxstackc", "boxstackd"][rng.randi_range(0, 4)], u, v)


static func _port(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	var foes := 6
	match zone(one, su, row):
		"T":
			for i in 11:
				if rng.randf() < 0.7:
					Airport._car(s, rng, one, "truck", u + 12 + i * 4.6, v + 20, Vector2(0, 1), 0.6)
				if rng.randf() < 0.6:
					Airport._car(s, rng, one, "truck", u + 12 + i * 4.6, v + 46, Vector2(0, -1), 0.6)
			Airport._drop(s, one, "lightpost", u + 34, v + 33)
			Garrison._scatter(s, rng, one, u, v, ["tires", "trash", "drum"], 6)
		"G":
			Airport._build(s, rng, one, Rect2i(u + 48, v + 14, 14, 18), "office", 2)
			for e: int in [18, 44]:
				_p(s, one, "sentrybox", u + e, v + 12)
			_p(s, one, "boomgate", u + 24, v + 13)
			for i in 5:
				Airport._car(s, rng, one, "truck", u + 26 + i % 2 * 8, v + 20 + i * 8, Vector2(0, 1 if i % 2 == 0 else -1), 0.75)
			_p(s, one, "xray", u + 10, v + 22)
			for i in 8:
				Airport._drop(s, one, "jersey", u + 10 + i, v + 40)
			Airport._drop(s, one, "barrel", u + 46, v + 40)
			_note(s, one, u + 47, v + 36, 0)
			foes = 10
		"g":
			for i in 3:
				Airport._car(s, rng, one, "truck", u + 26 + i % 2 * 9, v + 12 + i * 18, Vector2(0.05, 1 if i % 2 == 0 else -1), 0.8)
			for w: int in [10, 28, 46]:
				if row > 1:
					_stack(s, rng, one, u + 46, v + w)
			Garrison._stand(s, one, "towerlamp", u + 12, v + 30)
			if row == 2:
				_p(s, one, "reacher", u + 14, v + 40)
		"W":
			Airport._build(s, rng, one, Rect2i(u + 10, v + (14 if row == 0 else 10), 48, 24), "warehouse" if (su + row) % 2 else "depot", 1)
			for i in 4:
				Airport._car(s, rng, one, ["truck", "van", "truck", "pickup"][i], u + 15 + i * 12, v + 50, Vector2(0, -1), 0.6)
			for i in 5:
				Airport._drop(s, one, "crates", u + 12 + i * 11, v + 42)
			Airport._pile(s, one, u + 20, v + 42, [{"can": 5}, {"part": 3, "scrap": 4}, {"water": 4, "ramen": 4}, {"battery": 3}][(su + row) % 4], false)
			Airport._pile(s, one, u + 42, v + 43, {"food": 3, "water": 2}, false)
		"R":
			for t: int in [14, 26, 38, 50]:
				var x := 4 + rng.randi_range(0, 12)
				while x < 52:
					if rng.randf() < 0.8:
						_p(s, one, "boxcar", u + x, v + t)
					x += 10
			for i in 3:
				Airport._drop(s, one, "drum", u + 10 + i * 20, v + 33)
			if su == 1:
				_p(s, one, "rtg", u + 20, v + 56)
			foes = 5
		"C":
			for i in 3:
				for k in 3:
					if rng.randf() < 0.9:
						_stack(s, rng, one, u + 8 + k * 18, v + 12 + i * 17)
			if (su + row) % 2 == 0:            # 문 열린 컨테이너에서 살던 사람들
				var at := Vector2i(u + 24, v + 23)
				for e: Array in [["mattress", 0, 0], ["barrel", 1, 2], ["pot", 0, 3], ["trash", -1, 2]]:
					Airport._drop(s, one, e[0], at.x + e[1] - 1, at.y + e[2] - 1)
				Airport._pile(s, one, at.x, at.y + 5, {"can": 3, "water": 2}, true)
			else:
				Garrison._stand(s, one, "towerlamp", u + 58, v + 9)
			foes = 5
		"p":
			for k: int in [12, 43]:
				for i in 11:
					if rng.randf() < 0.62:
						Airport._car(s, rng, one, "any", u + 10.5 + i * 4.0, v + k, Vector2(0, 1), 0.55)
			for i in 4:
				Airport._drop(s, one, "lightpost", u + 12 + i * 13, v + 32)
			Garrison._scatter(s, rng, one, u, v, ["trolley", "luggage", "trash"], 6)
		"E":
			for w in range(4, 60, 7):
				_p(s, one, "palm", u + 18, v + w)
				_p(s, one, "palm", u + 45, v + w)
			for i in 6:
				Airport._car(s, rng, one, ["taxi", "bus", "any", "van"][rng.randi_range(0, 3)], u + (27 if i % 2 else 36), v + 6 + i * 9, Vector2(0, 1), 0.7)
			foes = 10
		"S":
			Airport._build(s, rng, one, Rect2i(u + 8, v + 14, 20, 18), "seafood" if Buildings.TYPES.has("seafood") else "restaurant", 2)
			Airport._build(s, rng, one, Rect2i(u + 34, v + 14, 22, 18), "hotel" if su == 8 else "shop", 5 if su == 8 else 2)
			for i in 5:
				_p(s, one, "terrace", u + 8 + i * 10, v + 38)
				_p(s, one, "airplanter", u + 8 + i * 10, v + 46)
		"V":
			var no := 0
			for w: int in [8, 38]:
				for x: int in [6, 25, 44]:
					if row == 0 and su == 12 and w == 8 and x == 25:
						continue               # 큰길로 나가는 골목
					no += 1
					Airport._build(s, rng, one, Rect2i(u + x, v + w, 14, 13), "house", 1 + (no + su) % 2)
					_p(s, one, ["netheap", "potstack", "buoys", "fishbins"][(no + su + row) % 4], u + x + 3, v + w + 15)
			for i in 5:
				Airport._drop(s, one, ["laundry", "bucket", "trash"][i % 3], u + 8 + i * 11, v + 35)
			Airport._car(s, rng, one, "pickup", u + 32, v + 31, Vector2(1, 0), 0.5)
			foes = 5
		"e":
			for i in 3:
				Airport._drop(s, one, "lightpost", u + (25 if i % 2 else 38), v + 8 + i * 20)
			for x: int in [6, 44]:
				Airport._build(s, rng, one, Rect2i(u + x, v + 8, 14, 16), ["restaurant", "bar", "shop"][(row + x) % 3], 2)
				Airport._build(s, rng, one, Rect2i(u + x, v + 34, 14, 16), ["house", "restaurant", "garage"][(row + x / 6) % 3], 1)
			Airport._car(s, rng, one, "any", u + 31, v + 28, Vector2(0, 1), 0.7)
		"N":
			for i in 5:
				for k in 6:
					if rng.randf() < 0.85:
						_p(s, one, "netrack", u + 8 + k * 9 - (2 if k > 4 else 0), v + 8 + i * 6)
			for i in 7:
				_p(s, one, ["netheap", "buoys", "potstack"][i % 3], u + 8 + i * 7, v + 42)
				_p(s, one, ["buoys", "netheap", "netheap"][i % 3], u + 9 + i * 7, v + 50)
		"I":
			Airport._build(s, rng, one, Rect2i(u + 8, v + 10, 30, 20), "warehouse", 1)
			_p(s, one, "icetower", u + 44, v + 12)
			for i in 4:
				_p(s, one, "slipboat", u + 8 + i * 12, v + 38)
			Airport._pile(s, one, u + 41, v + 22, {"part": 3, "rope": 1} if Items.LIST.has("rope") else {"part": 3}, false)
		"M":
			Airport._build(s, rng, one, Rect2i(u + 8, v + 9, 44, 20), "grocer", 1)
			for i in 14:                      # 좌판과 생선 상자
				_p(s, one, ["fishbins", "stallf", "fishbins"][i % 3], u + 8 + (i % 7) * 7, v + 34 + (i / 7) * 7)
			for i in 6:
				_p(s, one, "parasol", u + 11 + i * 8, v + 50)
			Airport._car(s, rng, one, "truck", u + 56, v + 40, Vector2(0, 1), 0.5)
			_note(s, one, u + 30, v + 32, 4)
			Airport._pile(s, one, u + 36, v + 32, {"food": 4}, false)
			foes = 9
		"L":
			if su == 9:
				Airport._build(s, rng, one, Rect2i(u + 4, v + 14, 56, 26), "terminal", 2)
			else:
				_p(s, one, "ticketbox", u + 20, v + 20)
				_p(s, one, "newsstand", u + 36, v + 20)
				for i in 6:
					_p(s, one, "palm", u + 8 + i * 9, v + 10)
				Airport._drop(s, one, "tent", u + 14, v + 32)
				Airport._drop(s, one, "tent", u + 24, v + 33)
				Airport._drop(s, one, "barrel", u + 19, v + 36)
			for i in 4:                       # 배를 기다리던 줄
				_p(s, one, "queue", u + 10 + i * 12, v + 45)
			for i in 26:
				Airport._drop(s, one, ["luggage", "luggage", "stroller", "trash", "blood"][i % 5], u + rng.randi_range(5, 58), v + rng.randi_range(43, 61), {"n": i % 3})
			if su == 9:
				_note(s, one, u + 30, v + 43, 2)
			foes = 18
		"Q":
			for i in 3:
				if rng.randf() < 0.75:
					_stack(s, rng, one, u + 8 + i * 18, v + 12)
			if su in [1, 5]:
				_p(s, one, "rtg", u + 20, v + 26)
			if su == 6:
				_p(s, one, "reacher", u + 30, v + 40)
			Airport._car(s, rng, one, "truck", u + 40, v + 48, Vector2(1, 0), 0.7)
			_p(s, one, "conex", u + 12, v + 44)
			Airport._drop(s, one, "genset", u + 22, v + 45)
		"l":
			for i in 7:
				_p(s, one, "palm", u + 6 + i * 8, v + 12)
				if i % 2:
					_p(s, one, "airplanter", u + 5 + i * 8, v + 20)
			for i in 24:
				Airport._drop(s, one, ["luggage", "stroller", "trash", "blood", "luggage"][i % 5], u + rng.randi_range(4, 59), v + rng.randi_range(24, 60), {"n": i % 3})
			for i in 5:
				Airport._pile(s, one, u + 8 + i * 11, v + 40, Airport.BAGS[(i + su) % Airport.BAGS.size()])
			foes = 20
		"f":
			for i in 6:
				_p(s, one, ["fishbins", "potstack", "netheap", "buoys", "netrack", "fishbins"][(i + su) % 6], u + 6 + i * 9, v + 16)
				_p(s, one, ["netheap", "fishbins", "buoys"][(i + su) % 3], u + 7 + i * 9, v + 36)
			_p(s, one, "slipboat", u + 48, v + 42)
			Airport._pile(s, one, u + 30, v + 28, {"food": 3, "water": 1}, false)
	for i in foes:
		Airport._foe(s, one, u + rng.randi_range(6, 58), v + rng.randi_range(10, 60), "walker" + ("~" if rng.randf() < 0.35 else ""))
	Airport._pile(s, one, u + rng.randi_range(10, 54), v + rng.randi_range(12, 58), Airport.BAGS[rng.randi_range(0, Airport.BAGS.size() - 1)])


## 해군기지의 조선소와 부두, 드라이독
static func _dockyard(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, u: int, v: int) -> void:
	match zone(one, su, row):
		"X":
			_p(s, one, "hardshelter", u + 10, v + 12)
			_p(s, one, "hardshelter", u + 36, v + 12)
			Airport._car(s, rng, one, "helicopter", u + 32, v + 42, Vector2(0, 1), 0.7)
		"w":
			Airport._build(s, rng, one, Rect2i(u + 9, v + 11, 46, 22), "depot" if su % 2 else "hangar", 1)
			_p(s, one, "airboxes", u + 10, v + 40)
			_p(s, one, "shellrack", u + 18, v + 41)
			_p(s, one, "conex", u + 28, v + 40)
			for i in 4:
				Airport._drop(s, one, "crates" if i % 2 else "drum", u + 42 + i * 3, v + 41)
			Airport._car(s, rng, one, "armytruck", u + 24, v + 53, Vector2(1, 0), 0.6)
			Garrison._pile(s, rng, one, u + 40, v + 46)
		"a":
			_p(s, one, "anchormark", u + 29, v + 30)
			for e: Vector2i in [Vector2i(16, 18), Vector2i(47, 18), Vector2i(16, 50), Vector2i(47, 50)]:
				Airport._drop(s, one, "lightpost", u + e.x, v + e.y)
			_p(s, one, "flagpole", u + 31, v + 12)
			for i in 10:
				Airport._drop(s, one, "bodybag", u + 14 + i * 4, v + 56)
		"d":
			if su == 10:
				_p(s, one, "portalcrane", u + 34, v + (24 if row == 4 else 20))
				for i in 4:
					_p(s, one, "airboxes", u + 8, v + 12 + i * 10)
				if row == 5:
					_note(s, one, u + 44, v + 38, 9)
			elif su == 11:
				_p(s, one, "portalcrane", u + 14, v + (36 if row == 4 else 30))
				Airport._build(s, rng, one, Rect2i(u + 34, v + 12, 24, 20), "garage" if row == 4 else "office", 1)
				for i in 5:
					Airport._drop(s, one, "drum" if i % 2 else "crates", u + 36 + i * 4, v + 40)
			else:
				Airport._build(s, rng, one, Rect2i(u + 8, v + 12, 44, 22), "steelyard" if Buildings.TYPES.has("steelyard") else "warehouse", 1)
				for i in 5:
					_p(s, one, "shellrack", u + 8 + i * 9, v + 42)
			Garrison._scatter(s, rng, one, u, v, ["drum", "trash", "tires"], 5)
		"q":
			_p(s, one, "airboxes", u + 10, v + 14)
			_p(s, one, "airboxes", u + 18, v + 14)
			_p(s, one, "conex", u + 28, v + 14)
			_p(s, one, "armyfuel", u + 44, v + 15)
			for i in 6:
				Airport._drop(s, one, "sand", u + 24 + i, v + 34)
			Airport._drop(s, one, "nest", u + 27, v + 36)
			Garrison._stand(s, one, "towerlamp", u + 12, v + 34)
			Airport._car(s, rng, one, ["armytruck", "jeep", "ambulance", "apc"][su % 4], u + 46, v + 40, Vector2(0.2, 1), 0.7)
			Airport._car(s, rng, one, ["bus", "armytruck"][su % 2], u + 18, v + 50, Vector2(1, 0.1), 0.8)
			for i in 9:
				Airport._drop(s, one, ["luggage", "blood", "stroller"][i % 3], u + rng.randi_range(8, 56), v + rng.randi_range(24, 60), {"n": i % 3})
			if su == 9:
				_note(s, one, u + 40, v + 52, 10)
			Garrison._pile(s, rng, one, u + 34, v + 24)
	for i in 9:
		Airport._foe(s, one, u + rng.randi_range(8, 57), v + rng.randi_range(9, 58), ("soldier" if rng.randf() < 0.7 else "walker") + ("~" if rng.randf() < 0.35 else ""))


## 물 위: 부두에 놓인 것들과 항공모함, 노 젓는 배
static func _afloat(s: Sector, rng: RandomNumberGenerator, one: Dictionary, u: int, v: int) -> void:
	var here := Rect2i(u, v, 64, 64)
	var navy: bool = one["kind"] == "navy"
	if navy and here.intersects(CARRIER) and here.intersection(CARRIER).size.y > 40:
		_carrier(s, rng, one, here.intersection(CARRIER))
	var decks: Array = DECK_NAVY if navy else DECK_PORT
	for no in decks.size():
		var r: Rect2i = (decks[no][0] as Rect2i).intersection(here)
		if not r.has_area() or decks[no][1] == PLANK:
			continue
		var wide: int = decks[no][0].size.x
		if wide == 9 or decks[no][0].size.y == 11:
			for i in 2:
				Airport._foe(s, one, rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), "walker")
			continue
		if navy:
			for y in range(r.position.y + 6, r.end.y - 8, 15):
				var kind := (y / 15 + no) % 4
				if kind == 0:
					_p(s, one, "airboxes", r.position.x + 7, y)
				elif kind == 1:
					_p(s, one, "shellrack", r.position.x + 6, y)
					Airport._drop(s, one, "crates", r.position.x + 12, y)
				elif kind == 2:
					Airport._car(s, rng, one, "jeep" if no else "armytruck", r.position.x + wide * 0.5, y + 3, Vector2(0, 1), 0.7)
				else:
					Airport._drop(s, one, "lightpost", r.position.x + 5, y)
					Garrison._pile(s, rng, one, r.position.x + 8, y + 2)
			for i in 8:
				Airport._foe(s, one, rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y, r.end.y - 1), "soldier" if i % 4 else "walker~")
			if no == 1 and v == 384 + 64:
				_note(s, one, r.end.x - 5, v + 20, 8)
		elif no == 2:                          # 크루즈선과 여객선 사이의 승선장
			for y in range(r.position.y + 5, r.end.y - 6, 12):
				_p(s, one, "queue", r.position.x + 8, y)
				_p(s, one, "airplanter", r.position.x + 20, y)
				Airport._drop(s, one, "tent" if y % 24 < 12 else "barrel", r.position.x + 30, y)
			for i in 40:
				Airport._drop(s, one, ["luggage", "luggage", "stroller", "blood", "trash"][i % 5], rng.randi_range(r.position.x + 2, r.end.x - 3), rng.randi_range(r.position.y, r.end.y - 1), {"n": i % 3})
			for i in 22:
				Airport._foe(s, one, rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y, r.end.y - 1), "walker" + ("~" if i % 3 == 0 else ""))
			for i in 5:
				Airport._pile(s, one, r.position.x + 5 + i * 7, r.position.y + 10, Airport.BAGS[i])
			if v == 320:
				_note(s, one, r.position.x + 18, v + 16, 3)
		else:                                  # 컨테이너 부두
			var from := r.position.x + (28 if no == 1 and r.position.x == 150 else (3 if no == 1 else 22))
			for y in range(r.position.y + 6, r.end.y - 14, 16):
				for x in range(from, r.end.x - 14, 18):
					if rng.randf() < 0.85 and (x + 14) >> 6 == x >> 6:
						_stack(s, rng, one, x, y)
			if no == 1 and r.position.x > 150:
				_p(s, one, "reacher", r.position.x + 30, r.end.y - 11)
			if no == 1 and v == 384 and r.position.x == 150:
				_note(s, one, 174, v + 20, 1)
			for i in 6:
				Airport._foe(s, one, rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y, r.end.y - 1), "walker")
			Airport._car(s, rng, one, "truck", r.position.x + 22, r.position.y + 30, Vector2(0, 1), 0.6)
	if not navy and here.has_point(Vector2i(700, 496)):
		_note(s, one, 696, 491, 5)
	# 아직 뜨는 작은 배들
	for e: Vector2i in ([Vector2i(500, 398), Vector2i(620, 392)] if navy else [Vector2i(735, 340), Vector2i(768, 352), Vector2i(858, 404), Vector2i(630, 326)]):
		if here.grow(-4).has_point(e):
			s._add_vehicle(rng, "boat", Vector2i(one["at"]) * 64 + e, PI * 0.5, 0.15)


# ---------------------------------------------------------------- 항공모함

## 격납고 위 두 층의 선실. [서쪽, 동쪽], 뒤쪽 절반과 앞쪽 절반. 숫자는 몇 칸을 합친 방인지
const CABINS: Array[Array] = [
	[[["dorm", 1], ["dorm", 1], ["bath", 1], ["dorm", 1], ["lockerroom", 1], ["dorm", 1]], [["messhall", 2], ["cookroom", 1], ["infirmary", 2], ["dorm", 1]]],
	[[["dorm", 1], ["dorm", 1], ["bath", 1], ["dorm", 1], ["dorm", 1], ["storage", 1]], [["infirmary", 2], ["dorm", 1], ["dorm", 1], ["staffroom", 1], ["armsroom", 1]]],
	[[["meeting", 2], ["office", 1], ["bedroom", 1], ["bedroom", 1], ["bath", 1]], [["office", 1], ["armsroom", 1], ["staffroom", 1], ["infirmary", 1], ["bedroom", 1], ["bedroom", 1]]],
	[[["office", 1], ["office", 1], ["bedroom", 1], ["bath", 1], ["dorm", 1], ["dorm", 1]], [["meeting", 2], ["armsroom", 1], ["dorm", 1], ["dorm", 1], ["storage", 1]]],
]


## 항공모함의 방. 맨 아래는 통째로 격납고, 그 위로는 가운데 복도 양쪽에 선실이 늘어서요 (buildings.gd)
static func rooms(w: Sector, rng: RandomNumberGenerator, room: Rect2i, k: int, named: Array[Array], gaps: Dictionary, public: Array[Rect2i]) -> void:
	var p := room.position
	var long := room.size.y
	var first := long < 62
	if k == 0:
		var hall := room
		if not first:                          # 뱃머리 쪽 끝의 무기고와 창고
			hall.size.y -= 11
			for x in room.size.x:
				w.set_tile(p + Vector2i(x, hall.size.y), "w")
			for y in range(hall.size.y + 1, long):
				w.set_tile(p + Vector2i(9, y), "w")
			named.append([Rect2i(p + Vector2i(0, hall.size.y + 1), Vector2i(9, 10)), "armsroom"])
			named.append([Rect2i(p + Vector2i(10, hall.size.y + 1), Vector2i(room.size.x - 10, 10)), "storage"])
			for x: int in [4, 14]:
				Interiors._door(w, rng, p + Vector2i(x, hall.size.y), gaps)
		named.push_front([hall, "hangarhall"])
		public.append(hall)
		return
	for x in room.size.x:                      # 계단 앞은 넓게
		if x < 9 or x > 10:
			w.set_tile(p + Vector2i(x, 4), "w")
	for y in range(5, long):
		w.set_tile(p + Vector2i(8, y), "w")
		w.set_tile(p + Vector2i(11, y), "w")
	named.append([Rect2i(p, Vector2i(room.size.x, 4)), "corridor"])
	named.append([Rect2i(p + Vector2i(9, 4), Vector2i(2, long - 4)), "corridor"])
	var doors_: Array[Vector2i] = []
	for side in 2:
		var x := 12 if side else 0
		var at := 0
		for e: Array in CABINS[(k - 1) % 2 * 2 + int(not first)][side]:
			var y0 := 5 + (long - 4) * at / 6
			at += e[1]
			var y1 := 5 + (long - 4) * at / 6 - 1
			if at < 6:
				for i in 8:
					w.set_tile(p + Vector2i(x + i, y1), "w")
			named.append([Rect2i(p + Vector2i(x, y0), Vector2i(8, (y1 if at < 6 else long) - y0)), e[0]])
			doors_.append(p + Vector2i(11 if side else 8, (y0 + y1) / 2))
	for c in doors_:                           # 벽을 다 세운 다음에 문을 내요
		Interiors._door(w, rng, c, gaps)


## 격납고: 날개를 접은 전투기와 끌차, 포탄과 상자
static func hangar(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary) -> void:
	for y in range(5, room.size.y - 12, 14):
		Plants._set_one(w, rng, home, gaps, room.position + Vector2i(2, y), "deckjet", 0)
	var no := 0
	for y in range(2, room.size.y - 4, 5):
		var id: String = ["shellrack", "airboxes", "decktug", "shellrack", "airboxes"][no % 5]
		Plants._set_one(w, rng, home, gaps, room.position + Vector2i(room.size.x - 6, y), id, 0)
		no += 1
	Buildings._furnish(w, rng, home, room, "hangarhall", gaps)


static func _carrier(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i) -> void:
	var w := Airport.area(one, r)
	Buildings.build(s, rng, w, "carrier", 3)
	var b: Dictionary = s.buildings[-1]
	if b["type"] != "carrier" or int(b["roof"]) != 3:
		return
	var first := r.position.y == CARRIER.position.y
	var high := 0
	# 뒤쪽 절반에는 함교, 앞쪽 절반에는 뱃머리에서 떨어지지 않게 친 그물
	var things: Array = [["carrierisle", 0, 34], ["deckjet", 1, 8], ["decktug", 12, 10], ["decktug", 9, 52]] if first else [["deckjet", 0, 4], ["deckjet", 0, 18], ["deckjet", 0, 32], ["deckjet", 11, 44], ["decktug", 11, 8], ["decknet", 0, 63], ["decknet", 6, 63], ["decknet", 12, 63], ["bollard", 18, 63], ["bollard", 19, 63], ["bollard", 20, 63], ["bollard", 21, 63]]
	for e: Array in things:
		var size: Array = Themes.SIZE[e[0]]
		var main := w.position + Vector2i(e[1] + size[0] - 1, e[2] + size[1] - 1)
		for y in int(size[1]):
			for x in int(size[0]):
				s.tops[main - Vector2i(x, y)] = {"id": "part", "of": [main.x, main.y]}
		s.tops[main] = {"id": "mach", "rot": 0, "m": e[0]}
		high = maxi(high, size[2])
	b["cap"] = high
	s.tops[w.position + Vector2i(14, 40 if first else 34)] = {"id": "note", "text": NOTES[6 if first else 7]}


## 부두 쪽(동쪽) 옆면의 문 셋과, 두 건물을 잇는 격납고의 트인 자리 (buildings.gd)
static func doors(w: Sector, r: Rect2i, gaps: Dictionary) -> void:
	for y: int in [9, 10, 30, 31, 32, 52, 53]:
		var c := r.position + Vector2i(r.size.x - 1, y)
		w.set_tile(c, "o")
		gaps[c] = true
	var join := r.end.y - 1 if r.size.y < 64 else r.position.y
	for x in range(8, 14):
		w.set_tile(Vector2i(r.position.x + x, join), "o")
		gaps[Vector2i(r.position.x + x, join)] = true


## 항공모함의 한 칸: 회색 철판의 옆면과, 줄이 그려진 비행갑판
static func block(v: IsoView, cell: Vector2i, h: float, alpha: float, t: String) -> void:
	var m := v._m
	var x := cell.x
	var y := cell.y
	var one: Dictionary = v.world.plan.ports.get(Vector2i(x >> 6, y >> 6), {}) if v.world.plan != null else {}
	var p := (Airport.local(one, cell) - CARRIER.position) if not one.is_empty() and one["kind"] == "navy" else Vector2i(cell.x & 63, cell.y & 63)
	var key := v.world.block_key(cell)
	var west := v._iso_t(x, y + 1)
	var south := v._iso_t(x + 1, y + 1)
	for right: bool in [false, true]:
		if right:
			m.right_from = m.cols.size()
		var beside := cell + (Vector2i(1, 0) if right else Vector2i(0, 1))
		if v.world.block_key(beside) == key:
			continue
		var near := v.world.building_at(beside)
		if near >= 0 and v.world.buildings[near]["type"] == "carrier" and h > 100.0:
			continue
		var foot := south if right else west
		var rise := Vector2(32, -16 if right else 16)
		var at := p.y if right else p.x
		var quad := func(z0: float, z1: float, k0: float, k1: float, col: Color) -> void:
			z1 = minf(z1, h)
			if z1 > z0:
				var a := foot + rise * k0
				var c := foot + rise * k1
				m.poly(PackedVector2Array([a - Vector2(0, z1), c - Vector2(0, z1), c - Vector2(0, z0), a - Vector2(0, z0)]), Color(col, alpha))
		var steel := Color("5e686f") if right else Color("7d8890")
		steel = steel.darkened(0.04 * (Region._hash(at >> 2, 7) % 3))
		quad.call(0.0, h, 0.0, 1.0, steel)
		quad.call(0.0, 15.0, 0.0, 1.0, Color("3a2420") if right else Color("4a2c26"))
		for z: float in [58.0, 112.0]:
			quad.call(z, z + 1.6, 0.0, 1.0, steel.darkened(0.22))
		if posmod(at, 5) == 0:
			quad.call(15.0, h, 0.0, 0.045, steel.darkened(0.2))
		if posmod(at, 3) == 1:
			for z: float in [82.0, 134.0]:
				quad.call(z, z + 12.0, 0.36, 0.7, Color("1b2730"))
				quad.call(z + 9.0, z + 12.0, 0.36, 0.7, steel.lightened(0.18))
		if Region._hash(at, 3) % 9 == 0:             # 닻 구멍에서 흘러내린 녹
			quad.call(20.0, 96.0, 0.3, 0.42, Color(steel.lerp(Color("7a4a30"), 0.55)))
		if t == "o" or t == "d":
			quad.call(0.0, 56.0, 0.0, 1.0, Color("14181b"))
			quad.call(53.0, 58.0, 0.0, 1.0, Color("d8a62a"))
		# 옆으로 튀어나온 갑판의 처마와 그 밑의 그늘
		if h > 100.0:
			var a := foot - Vector2(0, h)
			var lip := Vector2(14, 7) if right else Vector2(-14, 7)
			m.poly_c(PackedVector2Array([a + Vector2(0, 6), a + rise + Vector2(0, 6), a + rise + Vector2(0, 44), a + Vector2(0, 44)]), PackedColorArray([Color(0, 0, 0, 0.6 * alpha), Color(0, 0, 0, 0.6 * alpha), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
			m.poly(PackedVector2Array([a, a + rise, a + rise + lip, a + lip]), Color(Color("3f4447"), alpha))
			m.poly(PackedVector2Array([a + lip, a + rise + lip, a + rise + lip + Vector2(0, 9), a + lip + Vector2(0, 9)]), Color(Color("565e63") if right else Color("757f86"), alpha))
			m.line(a + lip, a + rise + lip, Color(0.85, 0.85, 0.8, 0.7 * alpha), 1.6)
		else:
			quad.call(h - 9.0, h, 0.0, 1.0, Color("33383b") if right else Color("454b4f"))
		v._ivy(cell, right, foot, -0.5 if right else 0.5, h, 3, alpha)
	m.roof_from = m.cols.size()
	var up := Vector2(0, -h)
	var pts := PackedVector2Array([v._iso_t(x, y) + up, v._iso_t(x + 1, y) + up, south + up, west + up])
	var cloth := Color("6e7478") if v.world.season != 3 else Color("6e7478").lerp(Color("eef3f8"), 0.5 + 0.4 * v._snowed)
	cloth = cloth.darkened(0.03 * (Region._hash(x >> 2, y >> 2) % 3))
	m.tiled(Art.at("asphalt"), pts, Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16), Color(cloth, alpha))
	if h < 100.0:
		return
	# 갑판의 줄: 비스듬한 착륙대, 사출기의 홈, 승강기, 제동 줄. a = 칸 안에서 가로, 줄은 세로로 이어져요
	var stripe := func(a0: float, a1: float, wide: float, col: Color) -> void:
		var lo := floori(minf(a0, a1))
		if lo == p.x and a1 < p.x + 1.4:
			m.line(v._iso_t(x + a0 - p.x, y) + up, v._iso_t(x + a1 - p.x, y + 1) + up, Color(col, col.a * alpha), wide)
	var white := Color(0.9, 0.9, 0.86, 0.8)
	var mid := 10.0 + p.y * 0.055
	stripe.call(mid - 4.2, mid - 4.145, 3.2, white)
	stripe.call(mid + 4.2, mid + 4.255, 3.2, white)
	if p.y % 6 < 3:
		stripe.call(mid, mid + 0.055, 3.6, Color(0.92, 0.74, 0.2, 0.85))
	if p.x == 0 or p.x == 21:
		stripe.call(p.x + (0.25 if p.x == 0 else 0.75), p.x + (0.25 if p.x == 0 else 0.75), 2.2, white)
	if p.y > 70:
		for a: float in [4.0, 12.5]:
			stripe.call(a, a, 5.0, Color(0.1, 0.11, 0.12, 0.8))
	if p.y in [16, 22, 28, 34] and p.x > mid - 4.5 and p.x < mid + 4.0:
		m.line(pts[0].lerp(pts[3], 0.5), pts[1].lerp(pts[2], 0.5), Color(0.08, 0.08, 0.08, 0.85 * alpha), 2.2)
	for e: Rect2i in [Rect2i(14, 48, 8, 11), Rect2i(14, 84, 8, 11)]:      # 비행기를 올리는 승강기
		if e.has_point(p):
			for i: int in [0, 1, 2, 3]:
				if [p.y == e.position.y, p.x == e.end.x - 1, p.y == e.end.y - 1, p.x == e.position.x][i]:
					m.line(pts[i], pts[(i + 1) % 4], Color(0.9, 0.72, 0.2, 0.9 * alpha) if (p.x + p.y) % 2 else Color(0.1, 0.1, 0.1, 0.9 * alpha), 3.0)
	if v.world.floors != null and p.x == 0 and p.y % 2 == 0:
		m.line(pts[0], pts[0] - Vector2(0, 13), Color(0.75, 0.76, 0.74, alpha), 1.6)
	if Buildings.stair_up(v.world.buildings[v.world.building_at(cell)], 2) == cell:
		v._draw_hatch(cell, h, Color("7d8890"), alpha)
