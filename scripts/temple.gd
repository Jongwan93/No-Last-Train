class_name Temple
extends RefCounted
## 제일 큰 도시의 끝에 붙은 산과 그 위의 큰 절. 산기슭은 차이나타운이에요. 높낮이는 relief.gd, 덩이로 짓는 틀은 grand.gd.
## 도면: u = 도시와 나란한 쪽 0~320, v = 도시 쪽(0)에서 산 속으로 448. 정면은 늘 화면에서 보이는 쪽(남쪽이나 동쪽)이에요.
##   산기슭  찻집과 향 가게, 해태 한 쌍, 기와 담장과 일주문, 다섯 연못이 개울로 이어진 물, 그 위의 무지개다리와 정자 둘
##   첫째 단  삼층석탑 한 쌍, 네 천왕이 지키는 천왕문, 종각과 고각
##   둘째 단  큰 돌탑 한 쌍과 향로가 선 마당, 이층 대웅전, 양옆의 요사채와 공양간
##   셋째 단  커다란 불상과 작은 불전 둘, 화려한 돌탑과 오층석탑
##   꼭대기  도시가 내려다보이는 정자
## 단과 단 사이는 돌계단이고, 그 옆은 축대라 못 올라가요. 양옆의 숲비탈로 돌아 올라갈 수도 있어요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 5
const DEEP := 7
const MID := 160.0
const HALF := 62.0                     # 단의 폭의 절반
const STEP := 7.0                      # 계단 폭의 절반
const TERRACE := [[-9.0, 60.0, 0.0], [74.0, 118.0, 240.0], [134.0, 204.0, 520.0], [218.0, 286.0, 780.0]]      # [앞, 뒤, 높이]
const SLOPE := [[56.0, 0.0], [96.0, 240.0], [169.0, 520.0], [250.0, 780.0], [328.0, 1050.0], [444.0, 0.0]]     # 단이 없는 데의 산등성이
const PEAK := Vector2(160, 331)
const SIGNS := {"tm_gate": "雲海寺", "tm_hall": "大雄寶殿", "tm_kings": "天王門", "tm_pava": "洗心亭", "tm_pavb": "映月樓", "tm_peak": "觀海亭", "tm_tea": "茶", "tm_shop": "香燭", "tm_dorm": "尋劍堂", "tm_rice": "香積殿", "tm_sida": "觀音殿", "tm_sidb": "地藏殿"}
## 연못: [가운데 u, v, 반폭 u, v]. 개울이 산 쪽 끝에서 맞은편까지 다섯을 하나로 이어요
const POND := [[28.0, 36.0, 18.0, 13.0], [88.0, 34.0, 28.0, 15.0], [138.0, 32.0, 16.0, 11.0], [182.0, 32.0, 16.0, 11.0], [238.0, 35.0, 28.0, 16.0], [292.0, 34.0, 18.0, 13.0]]
const ARCH := [152.0, 168.0, 24.0, 40.0, 46.0]      # 무지개다리: [u0, u1, v0, v1, 높이]
const YARD := [["pgsk", 108, 47], ["pgjn", 208, 47], ["pgsk", 272, 48], ["turtlestele", 178, 47], ["turtlestele", 134, 47], ["pgjn", 62, 48], ["lamptower", 180, 58], ["lamptower", 136, 58]]      # 물가의 돌탑과 비석, 등탑: [물건, u, v]
const SPANS := [51, 117, 202, 268]     # 개울을 건너는 작은 돌다리들의 u (폭 4, v 28 ~ 40)
const NOTES: Array[String] = [
	"山門不閉\n산문은 닫지 않는다 (주지의 글)\n\n산 사람이 오면 밥을 주고, 죽은 이가 오면 종을 쳐라.\n종소리를 따라 다시 내려갈 것이다.",
	"一粒米\n쌀 한 톨 (공양간 벽의 종이)\n\n쌀 마흔 가마. 된장 아홉 독.\n피난 온 사람 이백여섯.\n\n아래에 다른 먹으로. 백아흔. 백사십. 열하나.",
	"布施\n보시 (불전함 위의 쪽지)\n\n돈은 이제 넣지 마세요.\n초와 쌀을 넣어 주세요.\n기도는 그냥 하셔도 됩니다.",
	"夜勿鳴鐘\n밤에는 종을 울리지 말 것 (종각 기둥에 새긴 글)\n\n새벽에 스물여덟 번, 저녁에 서른세 번.\n\n칼로 긁어 덧붙였다. 밤에는 치지 말 것. 올라온다.",
	"觀海亭\n바다를 보는 정자 (난간에 묶인 천)\n\n여기서 보면 도시의 불이 다 보였다.\n오늘은 하나도 안 보인다.\n그래도 해는 저쪽에서 뜬다.",
	"掃地\n마당 쓸기 (행자의 일기)\n\n계단을 쓸었다. 삼백마흔 단.\n쓸고 나면 또 피가 묻어 있다.\n스님은 그냥 또 쓸라고 하신다.",
	"燃燈\n등을 밝히다 (등 밑에 꽂힌 종이)\n\n등마다 볕을 먹는 작은 판을 달아 두었다.\n전기가 끊겨도 밤이면 저 혼자 켜진다.\n누가 물었다. 이제 누가 본다고.\n길 잃은 사람이 본다.",
]


# ---------------------------------------------------------------- 산의 높이

static func _line(v: float) -> float:
	for i in SLOPE.size() - 1:
		if v <= SLOPE[i + 1][0]:
			return lerpf(SLOPE[i][1], SLOPE[i + 1][1], smoothstep(0.0, 1.0, clampf((v - SLOPE[i][0]) / (SLOPE[i + 1][0] - SLOPE[i][0]), 0.0, 1.0)) * 0.3 + 0.7 * clampf((v - SLOPE[i][0]) / (SLOPE[i + 1][0] - SLOPE[i][0]), 0.0, 1.0))
	return 0.0


## 연못과 개울의 물이 있는 자리
static func wet(u: float, v: float) -> bool:
	if v < 17.0 or v > 53.0:
		return false
	for e: Array in POND:
		var d := Vector2((u - e[0]) / e[2], (v - e[1]) / e[3])
		if d.length() < 1.0 + 0.06 * sin(d.angle() * 5.0 + e[0]):
			return true
	return u > 28.0 and u < 292.0 and absf(v - 33.0 - 2.4 * sin(u * 0.09)) < 3.2 or u > 138.0 and u < 182.0 and absf(v - 32.0) < 7.6


## 다리의 봉긋한 등
static func hump(u: float, v: float) -> float:
	if v <= ARCH[2] or v >= 41.0:
		return 0.0
	if u > ARCH[0] - 1.0 and u <= ARCH[1]:
		return ARCH[4] * sin(PI * clampf((v - ARCH[2]) / (ARCH[3] - ARCH[2]), 0.0, 1.0)) * clampf((u - ARCH[0] + 1.0) * 0.5, 0.0, 1.0)
	for at: int in SPANS:
		if u >= at and u <= at + 4.0:
			return 13.0 * maxf(0.0, sin(PI * (v - 28.0) / 12.0))
	return 0.0


static func height(u: float, v: float) -> float:
	if v < 42.0:
		return hump(u, v)
	var e := minf(u, LONG * 64.0 - u)
	var w := smoothstep(0.0, 1.0, clampf((e - 5.0) / 95.0, 0.0, 1.0))
	var n := _line(v) * w
	n += (sin(u * 0.071 + v * 0.043) * 16.0 + sin(v * 0.097 - u * 0.052) * 12.0) * w * clampf((v - 60.0) / 50.0, 0.0, 1.0) * clampf((430.0 - v) / 60.0, 0.0, 1.0)
	n = lerpf(n, 1040.0, smoothstep(0.0, 1.0, clampf(1.0 - (Vector2(u, v).distance_to(PEAK) - 12.0) / 16.0, 0.0, 1.0)))      # 꼭대기의 평평한 자리
	var side := absf(u - MID)
	var out := clampf((side - HALF) / 14.0, 0.0, 1.0)
	if out >= 1.0 or v >= 300.0:
		return maxf(n, 0.0)
	var f: float = TERRACE[3][2]
	for i in range(1, 4):
		if v < TERRACE[i][0]:
			f = TERRACE[i - 1][2]
			if u <= MID + STEP and v > TERRACE[i - 1][1]:
				# u가 작은 쪽은 화면에서 등을 돌린 면이라, 곧은 벽 대신 비스듬한 바위 비탈로 이어요 (땅이 땅을 가리면 안 돼요)
				var up := lerpf(f, TERRACE[i][2], (v - TERRACE[i - 1][1]) / (TERRACE[i][0] - TERRACE[i - 1][1]))
				f = maxf(f, up - maxf(0.0, MID - STEP - u) * 19.0)
			break
	if v > TERRACE[3][1]:
		out = maxf(out, (v - TERRACE[3][1]) / 14.0)
	return maxf(lerpf(f, n, out), 0.0)


static func stairs(u: float, v: float) -> bool:
	if v > ARCH[2] and v < ARCH[3] and u > ARCH[0] and u < ARCH[1]:
		return true
	if absf(u - MID) > STEP:
		return false
	for i in 3:
		if v > TERRACE[i][1] and v < TERRACE[i + 1][0]:
			return true
	return false


## 계단 왼쪽을 받치는 바위 비탈 (화면에서 등을 돌린 쪽)
static func bank(u: float, v: float) -> bool:
	if u >= MID - STEP or u < MID - STEP - 15.0:
		return false
	for i in 3:
		if v > TERRACE[i][1] and v < TERRACE[i + 1][0]:
			var up: float = (TERRACE[i + 1][2] - TERRACE[i][2]) * (v - TERRACE[i][1]) / (TERRACE[i + 1][0] - TERRACE[i][1])
			return up - (MID - STEP - u) * 19.0 > -8.0
	return false


## 돌로 쌓은 축대가 있는 데 (나머지 벼랑은 맨 바위)
static func walled(u: float, v: float) -> bool:
	if absf(u - MID) >= HALF + 9.0 or v > 226.0:
		return false
	return true


# ---------------------------------------------------------------- 자리 고르기

static func claim(plan: Region) -> void:
	var rows: Array = []
	for v in DEEP:
		rows.append(["foot", "gate", "hall", "buddha", "buddha", "peak", "peak"][v])
	var one := {}
	for gap: Array in [[-5, 3], [4, 12]]:
		one = Grand.seat(plan, 0, "temple", LONG, DEEP, rows, {"gap": gap, "hide": 9000.0})
		if not one.is_empty() and one["face"] >= 2:
			break
		one = {}
	if one.is_empty():
		push_warning("절을 지을 산자리가 없어요")
		return
	Grand.settle(plan, one, "tm_")
	plan.relief = Relief.new(one)
	# 가까운 차이나타운을 산기슭으로 옮겨요
	var foot := (Airport.spot(one, MID, -40.0) / 64.0).floor()
	var t: Dictionary = plan.towns[0]
	var near: Array = []
	for y in range(-18, 19):
		for x in range(-18, 19):
			var k := Vector2i(foot) + Vector2i(x, y)
			if plan.has(k) and plan.town_at(k) == t and Civic.fit(plan, k, [Region.RES, Region.COM, Region.IND]):      # 공장 터밖에 없는 가장자리면 거기를 상가로 바꿔요
				near.append([Vector2(k).distance_to(foot) + (4.0 if plan.kind_at(k) == Region.IND else 0.0), k])
	if near.is_empty():
		return
	near.sort()
	for k: Vector2i in plan.places.keys():
		if plan.places[k] == "chinatown" and plan.town_at(k) == t:
			plan.places.erase(k)
	for i in mini(5, near.size()):
		var k: Vector2i = near[i][1]
		plan.places[k] = "chinatown"
		plan.kind[k.y * Region.SW + k.x] = Region.COM
		plan.dense[k.y * Region.SW + k.x] = maxi(plan.dense_at(k), 70)      # 패루와 홍등은 빽빽한 거리에만 걸려요


static func title(_one: Dictionary) -> String:
	return "雲海寺 (운해사)"


# ---------------------------------------------------------------- 도면

static func _hall(r: Rect2i, z: float, rise: float, more := {}) -> Dictionary:
	return {"r": r, "z": z, "roof": "giwa", "rise": rise, "top": "giwa", "tint": "454c54", "trim": "2f7f6c", "post": "8e3a2a", "skin": "plaster", "tone": ["e8dcc4", "8e3a2a"], "inner": "e4d8c0"}.merged(more, true)


static func book(_one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var f: Array = out["floors"]
	f.append_array([[Rect2i(62, 2, 64, 12), Airport.LOT], [Rect2i(208, 2, 46, 12), Airport.LOT], [Rect2i(126, 0, 82, 15), Stations.PLAZA], [Rect2i(146, 15, 28, 47), Stations.PLAZA]])
	for v in range(17, 54):              # 물은 한 줄씩
		var from := -1
		for u in range(4, 318):
			var on := wet(u + 0.5, v + 0.5)
			if on and from < 0:
				from = u
			elif not on and from >= 0:
				f.append([Rect2i(from, v, u - from, 1), Harbor.WATER])
				from = -1
	f.append_array([[Rect2i(152, 22, 16, 20), Stations.PLAZA], [Rect2i(82, 28, 12, 12), Stations.PLAZA], [Rect2i(86, 40, 4, 15), Stations.PLAZA], [Rect2i(232, 29, 12, 12), Stations.PLAZA], [Rect2i(236, 41, 4, 14), Stations.PLAZA], [Rect2i(51, 54, 221, 3), Stations.PLAZA], [Rect2i(51, 19, 95, 3), Stations.PLAZA], [Rect2i(174, 19, 98, 3), Stations.PLAZA]])
	for u: int in SPANS:
		f.append([Rect2i(u, 19, 4, 38), Stations.PLAZA])
	for e: Array in YARD:                # 돌을 깐 자리 위에
		f.append([Rect2i(e[1] - 1, e[2] - 1, Themes.SIZE[e[0]][0] + 2, Themes.SIZE[e[0]][1] + 2), Stations.PLAZA])
	f.append_array([[Rect2i(153, 60, 14, 160), Stations.PLAZA], [Rect2i(106, 76, 108, 38), Stations.PLAZA], [Rect2i(102, 136, 116, 62), Stations.PLAZA], [Rect2i(120, 222, 80, 58), Stations.PLAZA], [Rect2i(151, 322, 18, 18), Stations.PLAZA]])
	for i in 12:
		out["marks"].append([66.0 + i * 5.0, 5.0, 0.16, 8.0, Airport.WHITE])
	for i in 9:
		out["marks"].append([211.0 + i * 5.0, 5.0, 0.16, 8.0, Airport.WHITE])
	# 일주문: 한 줄로 선 기둥이 버티는 두 겹의 무거운 지붕
	out["blocks"].append(_hall(Rect2i(145, 12, 30, 8), 196.0, 84.0, {"lift": 18.0, "stout": true, "step": Vector2i(18, 0), "post": "8e3a2a", "skin": "edge", "tone": ["2f7f6c", "8e3a2a"]}))
	out["signs"].append({"what": "word", "at": Vector2(MID, 12), "side": "n", "z": 200.0, "wide": 9.0, "art": "tm_gate", "flat": true, "board": "1f2a26"})
	# 찻집과 향 가게
	for e: Array in [[Rect2i(180, 3, 26, 11), "tm_tea", 193.0, 2.4], [Rect2i(128, 3, 13, 11), "tm_shop", 134.5, 4.4]]:
		out["blocks"].append(_hall(e[0], 126.0, 70.0))
		out["signs"].append({"what": "word", "at": Vector2(e[2], 3), "side": "n", "z": 104.0, "wide": e[3], "art": e[1], "flat": true, "board": "3a1a16"})
	out["doors"].append_array([Rect2i(180, 7, 1, 4), Rect2i(186, 3, 4, 1), Rect2i(140, 7, 1, 4), Rect2i(133, 3, 3, 1)])
	# 물 위의 정자 둘
	for e: Array in [[Rect2i(82, 28, 12, 12), "tm_pava", 88.0], [Rect2i(232, 29, 12, 12), "tm_pavb", 238.0]]:
		out["blocks"].append(_hall(e[0], 146.0, 96.0, {"lift": 18.0, "stout": true, "step": Vector2i(10, 10), "post": "8e3a2a", "skin": "edge", "tone": ["2f7f6c", "8e3a2a"]}))
		out["signs"].append({"what": "word", "at": Vector2(e[2], (e[0] as Rect2i).position.y), "side": "n", "z": 134.0, "wide": 5.0, "art": e[1], "flat": true, "board": "1f2a26"})
	# 천왕문
	out["blocks"].append(_hall(Rect2i(142, 84, 36, 16), 168.0, 104.0))
	out["doors"].append_array([Rect2i(156, 84, 8, 1), Rect2i(156, 99, 8, 1)])
	out["signs"].append({"what": "word", "at": Vector2(MID, 84), "side": "n", "z": 142.0, "wide": 7.0, "art": "tm_kings", "flat": true, "board": "1f2a26"})
	# 대웅전: 두 겹 지붕
	out["blocks"].append(_hall(Rect2i(134, 166, 52, 32), 190.0, 96.0))
	out["blocks"].append(_hall(Rect2i(140, 171, 40, 22), 330.0, 150.0, {"over": true}))
	out["doors"].append_array([Rect2i(155, 166, 10, 1), Rect2i(141, 166, 5, 1), Rect2i(174, 166, 5, 1), Rect2i(134, 180, 1, 4), Rect2i(185, 180, 1, 4), Rect2i(158, 197, 4, 1)])
	out["signs"].append({"what": "word", "at": Vector2(MID, 171), "side": "n", "z": 292.0, "wide": 10.0, "art": "tm_hall", "flat": true, "board": "1f2a26"})
	for u: int in [142, 150, 168, 176]:
		for v: int in [173, 182]:
			out["posts"].append(Rect2i(u, v, 1, 1))
	# 요사채와 공양간
	out["blocks"].append(_hall(Rect2i(104, 142, 18, 46), 140.0, 84.0))
	out["blocks"].append(_hall(Rect2i(198, 142, 18, 46), 140.0, 84.0))
	out["walls"].append_array([Rect2i(105, 157, 16, 1), Rect2i(105, 172, 16, 1), Rect2i(199, 164, 16, 1)])
	out["doors"].append_array([Rect2i(121, 148, 1, 4), Rect2i(121, 163, 1, 4), Rect2i(121, 178, 1, 4), Rect2i(111, 157, 3, 1), Rect2i(111, 172, 3, 1), Rect2i(198, 150, 1, 4), Rect2i(198, 174, 1, 4), Rect2i(205, 164, 3, 1)])
	for e: Array in [["tm_dorm", Vector2(122, 157), "e"], ["tm_rice", Vector2(207, 142), "n"]]:
		out["signs"].append({"what": "word", "at": e[1], "side": e[2], "z": 116.0, "wide": 6.0, "art": e[0], "flat": true, "board": "1f2a26"})
	# 불상 옆의 작은 불전 둘
	for u: int in [122, 182]:
		out["signs"].append({"what": "word", "at": Vector2(u + 8, 230), "side": "n", "z": 122.0, "wide": 6.0, "art": "tm_sida" if u == 122 else "tm_sidb", "flat": true, "board": "1f2a26"})
		out["blocks"].append(_hall(Rect2i(u, 230, 16, 14), 150.0, 84.0))
		out["doors"].append(Rect2i(u + 6, 230, 4, 1))
	# 꼭대기의 정자
	out["signs"].append({"what": "word", "at": Vector2(MID, 325), "side": "n", "z": 138.0, "wide": 5.0, "art": "tm_peak", "flat": true, "board": "1f2a26"})
	out["blocks"].append(_hall(Rect2i(153, 325, 14, 12), 150.0, 92.0, {"lift": 18.0, "stout": true, "step": Vector2i(10, 1), "post": "8e3a2a", "skin": "edge", "tone": ["2f7f6c", "8e3a2a"]}))
	return out


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary, plan: Region) -> void:
	var land: Relief = plan.relief
	var sh := Grand.sheet(one, s.key)
	var floor_of: PackedByteArray = sh["floor"]
	var h := land.grid()
	for i in 4096:
		var c := Vector2i(s.ox + (i & 63), s.oy + (i >> 6))
		if sh["mask"][i] != 0:
			continue
		var p := Airport.local(one, c)
		if land.sheer(c) or bank(p.x + 0.5, p.y + 0.5):
			s.set_tile(c, "J")
			s.things[c] = {"id": "cliff", "rot": 0, "under": ",", "low": true}
			continue
		if floor_of[i] != Airport.GRASS or s.things.has(c):
			continue
		if p.y < 57 and (wet(p.x + 1.5, p.y + 0.5) or wet(p.x - 0.5, p.y + 0.5) or wet(p.x + 0.5, p.y + 1.5) or wet(p.x + 0.5, p.y - 0.5)):
			if rng.randf() < 0.42:           # 물가를 두른 바위
				s.set_tile(c, "R")
			continue
		# 숲: 산비탈은 빽빽하고, 산기슭과 단 위는 드문드문
		var on := absf(p.x + 0.5 - MID) < HALF + 6.0 and p.y < 290
		var thick := 0.05 if on else (0.03 if p.y < 58 else 0.15 + 0.08 * sin(p.x * 0.11) * cos(p.y * 0.09))
		if absf(p.x + 0.5 - MID) < 10.0 and p.y < 330:
			thick = 0.0
		var k := rng.randf()
		if k < thick:
			s.set_tile(c, "t")
		elif k > 0.992 and not on:
			s.set_tile(c, "R")
	_foot(s, rng, one)
	_first(s, rng, one)
	_court(s, rng, one)
	_top(s, rng, one)
	var box := Rect2i(Airport.local(one, Vector2i(s.ox, s.oy)), Vector2i.ONE).merge(Rect2i(Airport.local(one, Vector2i(s.ox + 63, s.oy + 63)), Vector2i.ONE))
	for i in 7 if box.position.y < 300 else 2:
		Airport._foe(s, one, rng.randi_range(box.position.x + 1, box.end.x - 2), rng.randi_range(box.position.y + 1, box.end.y - 2), "walker~" if rng.randf() < 0.3 else "walker")
	for i in 4 if box.position.y < 300 else 0:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], rng.randi_range(box.position.x + 1, box.end.x - 2), rng.randi_range(box.position.y + 1, box.end.y - 2), {"n": rng.randi_range(0, 3)})


static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


static func _note(s: Sector, one: Dictionary, u: int, v: int, n: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[n]})


## 물건을 앞뒤 안 가리고 그 자리에 세워요 (물 위와 다리 옆). 물 위의 것은 water = true
static func _float(s: Sector, one: Dictionary, id: String, u: int, v: int, size := Vector2i.ZERO, water := true) -> void:
	if size == Vector2i.ZERO:
		size = Vector2i(Themes.SIZE[id][0], Themes.SIZE[id][1])
		if int(one["face"]) % 2 == 1:
			size = Vector2i(size.y, size.x)
	var r := Airport.area(one, Rect2i(u, v, size.x, size.y))
	if not s.has(r.position) or not s.has(r.end - Vector2i.ONE):
		return
	var main := r.end - Vector2i.ONE
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := s.tile_at(Vector2i(x, y))
			if water and (t != "~" or s.things.has(Vector2i(x, y))):
				return
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			var under := s.tile_at(c)
			if not under in ["~", ",", "."]:
				under = "~" if wet(Airport.local(one, c).x + 0.5, Airport.local(one, c).y + 0.5) else ","
			s.set_tile(c, "J")
			s.things[c] = {"id": "machlow", "rot": 0 if Plants.span(id, 0) == r.size else 1, "under": under, "m": id} if c == main else {"id": "part", "rot": 0, "under": under, "of": [main.x, main.y]}


## 산기슭: 담장과 해태, 이어진 연못, 다리의 난간, 연꽃과 등
static func _foot(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	for i in 12:
		if rng.randf() < 0.45:
			Airport._car(s, rng, one, "bus" if i % 6 == 5 else "any", 68.5 + i * 5.0, 9, Vector2(0, -1), 0.45)
	for i in 8:
		if rng.randf() < 0.4:
			Airport._car(s, rng, one, "any", 213.5 + i * 5.0, 9, Vector2(0, -1), 0.45)
	for i in range(1, 39):                 # 기와 담장: 일주문과 작은 문 둘만 비워요
		var u := i * 8
		if u + 8 <= 144 or u >= 176:
			if not u in [48, 264]:
				Airport._put_as(s, one, "giwawall", u, 16, Vector2i(8, 1))
	for u: int in [142, 174]:
		_float(s, one, "haetae", u, 6, Vector2i(4, 4), false)
	for u: int in [147, 171]:
		for v: int in [22, 43]:
			_set_at(s, one, "stonelamp", u, v)
	_float(s, one, "bridgeside0", 168, 24, Vector2i(2, 16), false)
	_float(s, one, "bridgeside1", 150, 24, Vector2i(2, 16), false)
	for u: int in SPANS:
		for v: int in [28, 32, 36]:
			_float(s, one, "stonerail", u - 1, v, Vector2i(1, 4), false)
			_float(s, one, "stonerail", u + 4, v, Vector2i(1, 4), false)
	for e: Array in [[85, 41], [90, 41], [235, 42], [240, 42]]:      # 정자로 건너가는 돌다리
		for k in 2:
			_float(s, one, "stonerail", e[0], e[1] + k * 4, Vector2i(1, 4))
	for i in 110:                          # 연꽃밭과 물에 띄운 등
		var u := 12 + int(fposmod(i * 0.7549, 1.0) * 296.0)
		var v := 20 + int(fposmod(i * 0.5698, 1.0) * 30.0)
		_float(s, one, "lotusbed%d" % (i % 2), u, v)
	for i in 150:
		_float(s, one, "lotusglow", 12 + int(fposmod(i * 0.618 + 0.3, 1.0) * 296.0), 19 + int(fposmod(i * 0.4142, 1.0) * 32.0))
	for e: Array in [[148, 43], [171, 43]]:
		Airport._put_as(s, one, "lampline", e[0], e[1] + 3, Vector2i(1, 12))
	for u: int in [60, 76, 100, 126, 184, 212, 222, 246, 258]:
		_set_at(s, one, "silklamp", u, 57)
	for u: int in [66, 104, 134, 186, 222, 250]:
		_set_at(s, one, "silklamp", u, 17)
	for e: Array in YARD:
		_set_at(s, one, e[0], e[1], e[2])
	for i in 26:
		var u := 14 + int(fposmod(i * 0.7549 + 0.2, 1.0) * 290.0)
		if absi(u - 160) > 24:
			_set_at(s, one, "cairn", u, [18, 49, 51, 58][i % 4])
	for u: int in [110, 116, 122, 190, 196]:
		_set_at(s, one, "stallc" if u % 4 else "stallf", u, 58)
	Airport._pile(s, one, 188, 10, {"soju": 2, "water": 3, "candle": 4}, false)
	Airport._pile(s, one, 200, 8, {"food": 3, "can": 2}, false)
	Airport._drop(s, one, "table", 194, 8)
	Airport._drop(s, one, "table", 198, 6)
	Airport._drop(s, one, "table", 134, 8)
	Airport._pile(s, one, 130, 10, {"bandage": 2, "candle": 3}, false)
	_note(s, one, 163, 58, 5)
	_note(s, one, 88, 36, 6)


static func _first(s: Sector, _rng: RandomNumberGenerator, one: Dictionary) -> void:
	for i in 4:                            # 드나드는 길을 두고 마주 선 네 천왕
		_set_at(s, one, "king%d" % i, [146, 151, 167, 172][i], 90)
	_set_at(s, one, "bellhouse", 112, 88)
	_set_at(s, one, "drumhouse", 200, 88)
	for u: int in [130, 184]:
		_set_at(s, one, "pgsk", u, 104)
	for u: int in [140, 168]:
		Airport._put_as(s, one, "lampline", u, 79, Vector2i(12, 1))
		Airport._put_as(s, one, "lampline", u, 113, Vector2i(12, 1))
	for u: int in [124, 194]:
		_set_at(s, one, "silklamp", u, 80)
		_set_at(s, one, "silklamp", u, 108)
	for u: int in [148, 168]:
		_set_at(s, one, "lamptower", u, 104)
	_note(s, one, 121, 92, 3)


static func _court(s: Sector, _rng: RandomNumberGenerator, one: Dictionary) -> void:
	for u: int in [130, 180]:
		_set_at(s, one, "pgmir", u, 143)
	for u: int in [141, 167]:
		Airport._put_as(s, one, "lampline", u, 138, Vector2i(12, 1))
		Airport._put_as(s, one, "lampline", u, 160, Vector2i(12, 1))
	for u: int in [124, 194]:
		for v: int in [140, 158, 190]:
			_set_at(s, one, "silklamp", u, v)
	_set_at(s, one, "censer", 158, 148)
	for v: int in [142, 154]:
		_set_at(s, one, "stonelamp", 149, v)
		_set_at(s, one, "stonelamp", 169, v)
	# 대웅전 안: 삼존불, 초, 방석
	_set_at(s, one, "goldtriad", 155, 185)
	_set_at(s, one, "candlestand", 147, 187)
	_set_at(s, one, "candlestand", 169, 187)
	for u in range(146, 175, 2):
		for v: int in [176, 179]:
			if absi(u - 160) > 1:
				_set_at(s, one, "prayermat", u, v)
	_note(s, one, 166, 184, 2)
	Airport._pile(s, one, 152, 188, {"candle": 6, "water": 2}, false)
	# 요사채: 피난 온 사람들의 잠자리
	for v: int in [145, 149, 153, 160, 164, 168, 176, 180, 184]:
		Airport._drop(s, one, "cot", 106, v)
		Airport._drop(s, one, "cot", 114, v)
	Airport._pile(s, one, 118, 146, {"bandage": 3, "disinfect": 2}, false)
	_note(s, one, 118, 170, 0)
	# 공양간: 큰 밥상과 곳간
	for v: int in [146, 150, 154, 158]:
		Airport._drop(s, one, "table", 202, v)
		Airport._drop(s, one, "table", 208, v)
	Airport._pile(s, one, 212, 168, {"food": 5, "can": 4}, false)
	Airport._pile(s, one, 212, 176, {"water": 6, "soju": 1}, false)
	Airport._pile(s, one, 204, 184, {"food": 3, "candle": 3}, false)
	_note(s, one, 210, 166, 1)


static func _top(s: Sector, _rng: RandomNumberGenerator, one: Dictionary) -> void:
	_set_at(s, one, "bigbuddha", 148, 257)
	_set_at(s, one, "candlestand", 153, 250)
	_set_at(s, one, "candlestand", 163, 250)
	_set_at(s, one, "censer", 158, 243)
	for u: int in [146, 172]:
		for v: int in [224, 234, 244]:
			_set_at(s, one, "stonelamp", u, v)
	for u in range(150, 171, 2):
		for v: int in [238, 241]:
			if absi(u - 160) > 1:
				_set_at(s, one, "prayermat", u, v)
	for u: int in [130, 183]:
		_set_at(s, one, "pgda", u, 258)
	for u: int in [122, 193]:
		_set_at(s, one, "pgjn", u, 249)
	for u: int in [138, 178]:
		_set_at(s, one, "lamptower", u, 248)
		_set_at(s, one, "silklamp", u + 1, 224)
	for u: int in [122, 182]:
		_set_at(s, one, "goldtriad", u + 4 - int(u == 122) * 1, 237)
	Airport._pile(s, one, 162, 334, {"water": 2, "candle": 2}, true)
	_note(s, one, 157, 333, 4)
