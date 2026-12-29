class_name Temple
extends RefCounted
## 제일 큰 도시의 끝에 붙은 산과 그 위의 큰 절. 산기슭은 차이나타운이에요. 높낮이는 relief.gd, 덩이로 짓는 틀은 grand.gd.
## 도면: u = 도시와 나란한 쪽 0~320, v = 도시 쪽(0)에서 산 속으로 448. 정면은 늘 화면에서 보이는 쪽(남쪽이나 동쪽)이에요.
##   산기슭  주차장, 기념품 가게, 등불을 건 길, 기둥 한 줄로 선 일주문
##   첫째 단  네 천왕이 지키는 천왕문, 종각과 고각
##   둘째 단  탑 두 기와 향로가 선 큰 마당, 이층 대웅전, 양옆의 요사채와 공양간
##   셋째 단  커다란 불상과 작은 불전 둘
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
const SIGNS := {"tm_gate": "구름마루 운해사", "tm_hall": "대웅전", "tm_kings": "천왕문"}
const NOTES: Array[String] = [
	"주지의 글\n\n산문은 닫지 않는다.\n산 사람이 오면 밥을 주고, 죽은 이가 오면 종을 쳐라.\n종소리를 따라 다시 내려갈 것이다.",
	"공양간 벽의 종이\n\n쌀 마흔 가마. 된장 아홉 독.\n피난 온 사람 이백여섯.\n\n아래에 다른 먹으로. 백아흔. 백사십. 열하나.",
	"불전함 위의 쪽지\n\n돈은 이제 넣지 마세요.\n초와 쌀을 넣어 주세요.\n기도는 그냥 하셔도 됩니다.",
	"종각 기둥에 새긴 글\n\n새벽에 스물여덟 번, 저녁에 서른세 번.\n\n칼로 긁어 덧붙였다. 밤에는 치지 말 것. 올라온다.",
	"정자 난간에 묶인 천\n\n여기서 보면 도시의 불이 다 보였다.\n오늘은 하나도 안 보인다.\n그래도 해는 저쪽에서 뜬다.",
	"행자의 일기\n\n계단을 쓸었다. 삼백마흔 단.\n쓸고 나면 또 피가 묻어 있다.\n스님은 그냥 또 쓸라고 하신다.",
]


# ---------------------------------------------------------------- 산의 높이

static func _line(v: float) -> float:
	for i in SLOPE.size() - 1:
		if v <= SLOPE[i + 1][0]:
			return lerpf(SLOPE[i][1], SLOPE[i + 1][1], smoothstep(0.0, 1.0, clampf((v - SLOPE[i][0]) / (SLOPE[i + 1][0] - SLOPE[i][0]), 0.0, 1.0)) * 0.3 + 0.7 * clampf((v - SLOPE[i][0]) / (SLOPE[i + 1][0] - SLOPE[i][0]), 0.0, 1.0))
	return 0.0


static func height(u: float, v: float) -> float:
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
	return "운해사"


# ---------------------------------------------------------------- 도면

static func _hall(r: Rect2i, z: float, rise: float, more := {}) -> Dictionary:
	return {"r": r, "z": z, "roof": "giwa", "rise": rise, "top": "giwa", "tint": "454c54", "trim": "2f7f6c", "post": "8e3a2a", "skin": "plaster", "tone": ["e8dcc4", "8e3a2a"], "inner": "e4d8c0"}.merged(more, true)


static func book(_one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var f: Array = out["floors"]
	f.append_array([[Rect2i(62, 4, 64, 34), Airport.LOT], [Rect2i(146, 0, 28, 62), Stations.PLAZA], [Rect2i(126, 14, 22, 8), Stations.PLAZA], [Rect2i(174, 14, 34, 24), Stations.PLAZA],
		[Rect2i(153, 60, 14, 160), Stations.PLAZA], [Rect2i(106, 76, 108, 34), Stations.PLAZA], [Rect2i(102, 136, 116, 62), Stations.PLAZA], [Rect2i(120, 222, 80, 58), Stations.PLAZA], [Rect2i(151, 322, 18, 18), Stations.PLAZA]])
	for i in 12:
		out["marks"].append([66.0 + i * 5.0, 6.0, 0.16, 9.0, Airport.WHITE])
		out["marks"].append([66.0 + i * 5.0, 26.0, 0.16, 9.0, Airport.WHITE])
	# 일주문: 기둥 두 개로 버틴 무거운 지붕
	out["blocks"].append(_hall(Rect2i(145, 42, 30, 8), 196.0, 96.0, {"lift": 18.0, "stout": true, "step": Vector2i(18, 0), "post": "8e3a2a", "skin": "edge", "tone": ["2f7f6c", "8e3a2a"]}))
	out["signs"].append({"what": "word", "at": Vector2(MID, 42), "side": "n", "z": 206.0, "wide": 14.0, "art": "tm_gate", "flat": true, "board": "1f2a26"})
	# 기념품 가게와 찻집
	for e: Array in [[Rect2i(180, 16, 26, 16), 130.0], [Rect2i(128, 24, 14, 12), 120.0]]:
		out["blocks"].append(_hall(e[0], e[1], 70.0))
	out["doors"].append_array([Rect2i(180, 21, 1, 5), Rect2i(190, 16, 5, 1), Rect2i(141, 28, 1, 4), Rect2i(133, 24, 3, 1)])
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
	# 불상 옆의 작은 불전 둘
	for u: int in [122, 182]:
		out["blocks"].append(_hall(Rect2i(u, 230, 16, 14), 150.0, 84.0))
		out["doors"].append(Rect2i(u + 6, 230, 4, 1))
	# 꼭대기의 정자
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


static func _foot(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	for i in 12:
		for v: int in [10, 30]:
			if rng.randf() < 0.45:
				Airport._car(s, rng, one, "bus" if i % 6 == 5 else "any", 68.5 + i * 5.0, v, Vector2(0, -1), 0.45)
	for v: int in [6, 14, 22, 30]:         # 길 양쪽의 노점과 등불
		_set_at(s, one, "stallc" if v % 4 else "stallf", 147, v)
		_set_at(s, one, "stallf" if v % 4 else "stallc", 171, v)
	for v: int in [10, 26, 54]:
		_set_at(s, one, "stonelamp", 150, v)
		_set_at(s, one, "stonelamp", 168, v)
	for u: int in [146, 173]:
		_set_at(s, one, "lion", u, 40)
	Airport._pile(s, one, 184, 28, {"soju": 2, "water": 3, "candle": 4}, false)
	Airport._pile(s, one, 200, 20, {"food": 3, "can": 2}, false)
	Airport._drop(s, one, "table", 194, 24)
	Airport._drop(s, one, "table", 188, 20)
	Airport._drop(s, one, "table", 134, 30)
	Airport._pile(s, one, 131, 33, {"bandage": 2, "candle": 3}, false)
	_note(s, one, 163, 38, 5)


static func _first(s: Sector, _rng: RandomNumberGenerator, one: Dictionary) -> void:
	for i in 4:                            # 드나드는 길을 두고 마주 선 네 천왕
		_set_at(s, one, "king%d" % i, [146, 151, 167, 172][i], 90)
	_set_at(s, one, "bellhouse", 112, 88)
	_set_at(s, one, "drumhouse", 200, 88)
	for u: int in [130, 188]:
		_set_at(s, one, "stonelamp", u, 80)
		_set_at(s, one, "stonelamp", u, 104)
	_note(s, one, 121, 92, 3)


static func _court(s: Sector, _rng: RandomNumberGenerator, one: Dictionary) -> void:
	for u: int in [130, 184]:
		_set_at(s, one, "pagoda", u, 148)
	_set_at(s, one, "censer", 158, 148)
	for v: int in [138, 158]:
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
	for u: int in [122, 182]:
		_set_at(s, one, "goldtriad", u + 4 - int(u == 122) * 1, 237)
	Airport._pile(s, one, 162, 334, {"water": 2, "candle": 2}, true)
	_note(s, one, 157, 333, 4)
