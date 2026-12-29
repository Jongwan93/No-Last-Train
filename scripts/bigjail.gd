class_name BigJail
extends RefCounted
## 제일 큰 도시의 초대형 감옥. 어느 마을에서도 멀리 떨어진 벌판에 8×7 구역을 써요. 덩이로 짓는 틀은 grand.gd, 철창과 조작반은 prison.gd.
##   바깥부터  접근로와 면회객 주차장 → 철조망 울타리 → 순찰로 → 높은 담과 망루 → 정문과 본관
##   한가운데  등뼈 같은 두 복도(SPINE)가 안으로 뻗고, 그 양옆에 3층 수용동 스물넷이 갈비처럼 늘어서요. 두 복도 사이에는 운동장, 관제탑, 예배당과 병동
##   안쪽      식당, 큰 운동장, 밭, 작업장과 발전소
## 마지막 날에 폭동이 나서 버스가 울타리와 담을 뚫고 나갔어요. 감방에는 아직 갇힌 채로 변한 것들이 있어요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 8
const DEEP := 7
const MID := 257                       # 정문 길의 한가운데 u
const FENCE := Rect2i(4, 66, 504, 378)      # 바깥 울타리
const RING := Rect2i(15, 78, 482, 356)      # 담
const SPINE: Array[int] = [193, 312]        # 두 복도의 왼쪽 끝 (폭 9)
const COLS: Array[int] = [1, 2, 5, 6]       # 수용동이 선 줄
const HOLE := Vector2i(470, 224)            # 버스가 뚫고 나간 동쪽 담의 v 근처
const CELLS_FULL := 40                      # 감방 백에 이만큼은 누가 들어 있어요
const TONE := ["a9a89e", "20272a"]
const SIGNS := {"cv_jail": "그레이하버 중앙 교도소"}
const NOTES: Array[String] = [
	"교도소장의 기록\n\n수용 정원 2,880명. 오늘 아침 점호 2,911명.\n교도관 정원 640명. 오늘 아침 출근 71명.\n\n관제탑에 올라가 셌다. 담 밖에서 오는 것이 더 많았다.",
	"관제탑 근무 일지\n\n02:00 3동에서 소란\n02:20 3동에서 조용함\n02:21 조용한 쪽이 더 무섭다고 적어 둔다",
	"면회 신청서 뭉치\n\n마지막 날 신청 418건. 처리 0건.\n맨 위 장의 관계 칸에는 이렇게 적혀 있다.\n딸. 처음 뵙겠습니다.",
	"종이 냅킨에 쓴 글\n\n버스가 담을 뚫었다. 다들 그리로 뛴다.\n나는 안 간다. 밖에서 들어오는 놈들 얼굴을 봤다.",
	"예배당 방명록\n\n오늘은 교도관과 재소자가 한 줄에 앉았다.\n기도가 끝나고도 아무도 일어나지 않았다.",
	"조리실 칠판\n\n점심 2,900\n저녁 1,200\n아침 40\n\n마지막 숫자 옆에 누가 적었다. 먹을 사람 기준.",
	"벽에서 뜯어낸 달력\n\n출소일에 동그라미가 쳐져 있다.\n어제였다.",
]


# ---------------------------------------------------------------- 자리 고르기

## 제일 큰 도시에서 너무 멀지 않으면서, 모든 마을에서 뚝 떨어진 벌판
static func claim(plan: Region) -> void:
	var t: Dictionary = plan.towns[0]
	var c := Vector2(t["x"], t["y"])
	var n := Vector2i(Region.SW, Region.SH)
	var sum := PackedInt32Array()
	sum.resize((n.x + 1) * (n.y + 1))
	for y in n.y:
		var row := 0
		for x in n.x:
			var k := Vector2i(x, y)
			row += int(x < 4 or y < 4 or x >= n.x - 4 or y >= n.y - 4 or not Grand.vacant(plan, k))
			sum[(y + 1) * (n.x + 1) + x + 1] = sum[y * (n.x + 1) + x + 1] + row
	var size := Vector2i(LONG, DEEP)
	for least: float in [10.0, 7.0, 5.0]:
		var list: Array = []
		for y in range(4, n.y - DEEP - 4):
			for x in range(4, n.x - LONG - 4):
				if sum[(y + DEEP) * (n.x + 1) + x + LONG] - sum[y * (n.x + 1) + x + LONG] - sum[(y + DEEP) * (n.x + 1) + x] + sum[y * (n.x + 1) + x] > 0:
					continue
				var mid := Vector2(x, y) + Vector2(size) * 0.5
				if mid.distance_to(Vector2(plan.start_key)) < 24.0:
					continue
				list.append([mid.distance_to(c), Vector2i(x, y)])
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
		for e: Array in list:
			if Garrison.gap(plan, Rect2i(e[1], size)) < least:
				continue
			for face: int in [2, 0]:
				var one := {"kind": "jail", "at": e[1], "size": size, "long": LONG, "deep": DEEP, "face": face, "town": 0, "name": t["name"], "rows": ["way", "gate", "cell", "cell", "cell", "yard", "work"], "t0": 0, "t1": 0, "mid": 4, "look": 0}
				var way := Garrison._way(plan, one, 44, LONG, 4)
				if way.is_empty():
					continue
				one["way"] = way
				Grand.settle(plan, one, "jl_")
				for y in size.y:
					for x in size.x:
						var k: Vector2i = one["at"] + Vector2i(x, y)
						if plan.places[k] == "jl_cell" and not x in COLS:
							plan.places[k] = "jl_hub" if x in [3, 4] else "jl_edge"
				return
	push_warning("초대형 감옥 자리가 없어요")


static func title(one: Dictionary) -> String:
	return "%s 중앙 교도소" % one["name"]


# ---------------------------------------------------------------- 도면

static func book(_one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var f: Array = out["floors"]
	var b: Array = out["blocks"]
	# 바닥: 접근로, 주차장, 울타리 안의 순찰로, 담 안
	f.append_array([[Rect2i(0, 0, LONG * 64, 4), Airport.ROAD], [Rect2i(MID - 6, 4, 13, 90), Airport.ROAD], [Rect2i(140, 12, 96, 40), Airport.LOT], [Rect2i(280, 12, 96, 40), Airport.LOT], [Rect2i(236, 28, 44, 7), Airport.ROAD],
		[Rect2i(7, 69, 498, 6), Airport.ROAD], [Rect2i(7, 437, 498, 5), Airport.ROAD], [Rect2i(7, 69, 6, 373), Airport.ROAD], [Rect2i(499, 69, 6, 373), Airport.ROAD],
		[RING.grow(-1), Airport.GRASS], [Rect2i(MID - 6, 64, 13, 30), Airport.ROAD], [Rect2i(18, 126, 476, 4), Airport.ROAD], [Rect2i(18, 320, 476, 3), Airport.ROAD],
		[Rect2i(18, 80, 5, 350), Airport.ROAD], [Rect2i(489, 80, 5, 350), Airport.ROAD], [Rect2i(18, 381, 476, 50), Airport.LOT], [Rect2i(66, 82, 126, 42), Airport.LOT], [Rect2i(322, 82, 126, 42), Airport.LOT], [Rect2i(202, 128, 110, 196), Airport.LOT]])
	for row in 3:                             # 수용동의 콘크리트 터와 그 사이의 아스팔트 마당
		for col in COLS:
			var q := Vector2i(col, row + 2) * 64
			f.append_array([[Rect2i(q.x + 4, q.y + 4, 56, 56), Stations.PLATFORM], [Rect2i(q.x + 7, q.y + 23, 50, 16), Airport.LOT]])
	for q: Rect2i in [Rect2i(140, 12, 96, 40), Rect2i(280, 12, 96, 40)]:
		for line in 3:
			for i in 25:
				out["marks"].append([q.position.x + i * 4.0, q.position.y + 1.0 + line * 13.0, 0.16, 6.5, Airport.WHITE])
	for i in 11:
		out["marks"].append([MID + 0.3, 6.0 + i * 6.0, 0.2, 3.2, Airport.AMBER])
	# 정문: 두 탑 사이로 차가 지나가요
	for u: int in [MID - 19, MID + 7]:
		b.append({"r": Rect2i(u, 76, 13, 10), "z": 250.0, "roof": "flat", "top": "flat", "tint": "85847c", "trim": "cfcdc2", "skin": "watch", "tone": TONE, "solid": true})
	b.append({"r": Rect2i(MID - 9, 72, 19, 9), "z": 190.0, "roof": "flat", "lift": 62.0, "step": Vector2i(60, 0), "top": "flat", "tint": "85847c", "trim": "cfcdc2", "skin": "edge", "tone": TONE})
	out["signs"].append({"what": "word", "at": Vector2(MID + 0.5, 72), "side": "n", "z": 136.0, "wide": 16.0, "art": "cv_jail", "flat": true, "board": "2a3236"})
	# 본관: 둥근 지붕의 중앙 홀과 두 날개
	b.append({"r": Rect2i(196, 95, 124, 30), "z": 230.0, "roof": "hip", "rise": 60.0, "top": "slate", "tint": "565c60", "trim": "d8d4c6", "skin": "slits", "tone": ["b8b4a6", "20272a"], "inner": "b9bcb2"})
	for u: int in [196, 306]:
		b.append({"r": Rect2i(u, 93, 14, 32), "z": 270.0, "roof": "hip", "rise": 80.0, "top": "slate", "tint": "565c60", "trim": "d8d4c6", "skin": "slits", "tone": ["b8b4a6", "20272a"], "over": true})
	b.append({"r": Rect2i(MID - 15, 92, 30, 33), "z": 300.0, "roof": "gable_v", "rise": 70.0, "top": "slate", "tint": "565c60", "trim": "d8d4c6", "skin": "palace", "tone": ["c4bfae", "2c3438"], "inner": "c4c4b8"})
	b.append({"r": Rect2i(MID - 12, 98, 24, 24), "z": 410.0, "roof": "dome", "rise": 330.0, "top": "copper", "tint": "6f9a88", "trim": "d8d4c6", "skin": "arcade", "tone": ["c4bfae", "2c3438"], "over": true})
	out["signs"].append({"what": "mast", "at": Vector2(MID, 110), "z": 734.0, "long": 90.0, "flag": "3a4a6a", "late": 26})
	out["signs"].append({"what": "seal", "at": Vector2(MID, 92), "side": "n", "z": 230.0, "r": 30.0, "art": "star"})
	f.append([Rect2i(196, 92, 124, 33), Stations.MARBLE])
	f.append([Rect2i(MID - 22, 85, 44, 7), Stations.PLAZA])
	out["walls"].append_array([Rect2i(MID - 15, 96, 1, 28), Rect2i(MID + 14, 96, 1, 28), Rect2i(222, 96, 1, 28), Rect2i(292, 96, 1, 28)])
	out["doors"].append_array([Rect2i(MID - 7, 92, 4, 1), Rect2i(MID + 3, 92, 4, 1), Rect2i(MID - 4, 124, 8, 1), Rect2i(MID - 15, 108, 1, 3), Rect2i(MID + 14, 108, 1, 3), Rect2i(222, 108, 1, 3), Rect2i(292, 108, 1, 3), Rect2i(197, 124, 5, 1), Rect2i(314, 124, 5, 1)])
	# 등뼈 복도 둘과 갈비마다 덮은 길
	for u in SPINE:
		b.append({"r": Rect2i(u, 125, 9, 201), "z": 118.0, "roof": "gable_v", "rise": 40.0, "top": "tin", "tint": "7c8284", "trim": "c4c2b6", "skin": "slits", "tone": TONE, "inner": "a9aca4"})
		f.append([Rect2i(u, 125, 9, 201), Stations.PLATFORM])
		out["doors"].append_array([Rect2i(u + 1, 125, 7, 1), Rect2i(u + 2, 325, 5, 1)])
		for row in 3:
			out["doors"].append_array([Rect2i(u, 128 + row * 64 + 30, 1, 3), Rect2i(u + 8, 128 + row * 64 + 30, 1, 3)])
			for d: int in [4, 58]:                 # 복도를 막는 쇠창살 문: 열린 채 멈췄어요
				out["walls"].append(Rect2i(u + 1, 128 + row * 64 + d, 7, 1))
				out["doors"].append(Rect2i(u + 3, 128 + row * 64 + d, 3, 1))
	for row in 3:
		var v := 128 + row * 64 + 30
		b.append({"r": Rect2i(70, v, 123, 3), "z": 92.0, "roof": "flat", "lift": 10.0, "step": Vector2i(9, 0), "top": "tin", "tint": "8a8f90", "trim": "b4b2a6", "skin": "edge", "tone": ["8f9290", "4a4f50"], "post": "6a7072"})
		b.append({"r": Rect2i(321, v, 123, 3), "z": 92.0, "roof": "flat", "lift": 10.0, "step": Vector2i(9, 0), "top": "tin", "tint": "8a8f90", "trim": "b4b2a6", "skin": "edge", "tone": ["8f9290", "4a4f50"], "post": "6a7072"})
		f.append([Rect2i(66, v - 1, 382, 5), Stations.PLATFORM])
		for col in COLS:                       # 동마다의 마당
			f.append([Rect2i(col * 64 + 10, 128 + row * 64 + 34, 44, 4), Airport.GRASS])
	# 가운데 운동장: 농구 코트 둘
	for d: int in [-46, 6]:
		f.append([Rect2i(MID + d, 134, 40, 24), Stations.PLATFORM])
		_court(out, MID + d + 1, 135)
	f.append([Rect2i(204, 168, 106, 20), Airport.GRASS])
	# 관제탑: 온 감옥이 내려다보이는 높은 탑
	b.append({"r": Rect2i(MID - 16, 206, 32, 32), "z": 130.0, "roof": "flat", "top": "flat", "tint": "85847c", "trim": "cfcdc2", "skin": "slits", "tone": TONE, "inner": "a9aca4"})
	b.append({"r": Rect2i(MID - 5, 217, 10, 10), "z": 880.0, "roof": "hip", "rise": 70.0, "top": "tin", "tint": "4f565a", "trim": "cfcdc2", "skin": "watch", "tone": TONE, "over": true})
	out["signs"].append({"what": "mast", "at": Vector2(MID, 222), "z": 944.0, "long": 150.0, "late": 11})
	f.append([Rect2i(MID - 16, 206, 32, 32), Stations.PLATFORM])
	out["doors"].append_array([Rect2i(MID - 2, 206, 4, 1), Rect2i(MID - 2, 237, 4, 1), Rect2i(MID - 16, 220, 1, 4), Rect2i(MID + 15, 220, 1, 4)])
	for q: Rect2i in [Rect2i(202, 220, 39, 4), Rect2i(273, 220, 39, 4), Rect2i(MID - 2, 189, 4, 17), Rect2i(MID - 2, 238, 4, 92)]:
		f.append([q, Stations.PLAZA])
	# 예배당
	b.append({"r": Rect2i(208, 268, 24, 40), "z": 150.0, "roof": "gable_v", "rise": 120.0, "top": "slate", "tint": "5a5f64", "trim": "d8d0bc", "skin": "gothic", "tone": ["a8a294", "2b3338"], "inner": "cfc8b6"})
	b.append({"r": Rect2i(216, 264, 8, 8), "z": 330.0, "roof": "spire", "rise": 130.0, "top": "slate", "tint": "5a5f64", "trim": "d8d0bc", "skin": "tower", "tone": ["a8a294", "2b3338"]})
	out["signs"].append({"what": "cross", "at": Vector2(220, 268), "z": 454.0, "late": 8})
	f.append([Rect2i(208, 264, 24, 44), Stations.MARBLE])
	out["doors"].append_array([Rect2i(218, 264, 4, 1), Rect2i(217, 271, 6, 2), Rect2i(231, 286, 1, 3)])
	# 식당: 톱니 지붕의 커다란 홀. 두 복도가 바로 이어져요
	b.append({"r": Rect2i(190, 326, 134, 48), "z": 150.0, "roof": "saw_v", "n": 9, "rise": 54.0, "top": "tin", "tint": "7c8284", "trim": "c4c2b6", "skin": "slits", "tone": TONE, "inner": "b4b6ac"})
	f.append([Rect2i(190, 326, 134, 48), Stations.PLATFORM])
	out["walls"].append(Rect2i(191, 358, 132, 1))
	for u in SPINE:
		out["doors"].append(Rect2i(u + 2, 326, 5, 1))
	out["doors"].append_array([Rect2i(MID - 3, 326, 6, 1), Rect2i(MID - 40, 358, 5, 1), Rect2i(MID + 35, 358, 5, 1), Rect2i(MID - 3, 373, 6, 1), Rect2i(190, 344, 1, 4), Rect2i(323, 344, 1, 4)])
	for i in 8:
		out["posts"].append(Rect2i(204 + i * 15, 342, 1, 1))
	# 큰 운동장: 도는 길과 공터, 동쪽은 밭
	f.append_array([[Rect2i(30, 326, 150, 52), Airport.GRASS], [Rect2i(28, 324, 154, 4), Stations.BALLAST], [Rect2i(28, 376, 154, 4), Stations.BALLAST], [Rect2i(28, 324, 4, 56), Stations.BALLAST], [Rect2i(178, 324, 4, 56), Stations.BALLAST], [Rect2i(334, 324, 150, 54), Airport.GRASS]])
	for e: Array in [[36.0, 330.0, 138.0, 0.3], [36.0, 373.0, 138.0, 0.3], [36.0, 330.0, 0.3, 43.0], [173.8, 330.0, 0.3, 43.3], [105.0, 330.0, 0.3, 43.0]]:
		out["marks"].append(e + [Airport.WHITE])
	# 발전소의 굴뚝 둘
	for i in 2:
		b.append({"r": Rect2i(272 + i * 9, 398, 4, 4), "z": 740.0, "roof": "flat", "top": "flat", "tint": "3a3632", "trim": "d8d4c6", "skin": "brick", "tone": ["8a5a48", "5a3a30"], "solid": true})
	return out


static func _court(out: Dictionary, u: float, v: float) -> void:
	for e: Array in [[0.0, 0.0, 38.0, 0.25], [0.0, 22.0, 38.0, 0.25], [0.0, 0.0, 0.25, 22.0], [38.0, 0.0, 0.25, 22.25], [19.0, 0.0, 0.25, 22.0], [0.0, 7.0, 8.0, 0.25], [0.0, 15.0, 8.0, 0.25], [8.0, 7.0, 0.25, 8.25], [30.0, 7.0, 8.0, 0.25], [30.0, 15.0, 8.0, 0.25], [30.0, 7.0, 0.25, 8.25]]:
		out["marks"].append([u + e[0], v + e[1], e[2], e[3], Airport.WHITE])


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var p := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32))
	var su := p.x >> 6
	var row := p.y >> 6
	var o := Vector2i(su, row) * 64
	if row >= 2 and row <= 4 and su in COLS:
		for d: int in [8, 40]:                 # 3층짜리 수용동 둘
			Airport._build(s, rng, one, Rect2i(o.x + 8, o.y + d, 48, 14), "cellblock", 3)
	_ring(s, one)
	match row:
		0: _way(s, rng, one, su, o)
		1: _front(s, rng, one, su, o)
		2, 3, 4:
			if su in COLS:
				_block(s, rng, one, o)
			elif su in [3, 4]:
				_hub(s, rng, one, su, row, o)
			else:
				_edge(s, rng, one, su, row, o)
		5: _yard(s, rng, one, su, o)
		6: _works(s, rng, one, su, o)


## 울타리와 담과 망루
static func _ring(s: Sector, one: Dictionary) -> void:
	for q: Rect2i in [Rect2i(FENCE.position, Vector2i(FENCE.size.x, 1)), Rect2i(FENCE.position.x, FENCE.end.y - 1, FENCE.size.x, 1), Rect2i(FENCE.position, Vector2i(1, FENCE.size.y)), Rect2i(FENCE.end.x - 1, FENCE.position.y, 1, FENCE.size.y)]:
		Airport._strip(s, one, q, "F")
	Airport._strip(s, one, Rect2i(MID - 6, FENCE.position.y, 13, 1), ".")
	Airport._strip(s, one, Rect2i(FENCE.end.x - 1, HOLE.y - 4, 1, 10), ".")
	for e: Array in [[Rect2i(RING.position, Vector2i(RING.size.x, 1)), 0], [Rect2i(RING.position.x, RING.end.y - 1, RING.size.x, 1), 0], [Rect2i(RING.position.x, RING.position.y + 1, 1, RING.size.y - 2), 1], [Rect2i(RING.end.x - 1, RING.position.y + 1, 1, RING.size.y - 2), 1]]:
		var box := Airport.area(one, e[0]).intersection(Rect2i(s.ox, s.oy, 64, 64))
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var c := Vector2i(x, y)
				var q := Airport.local(one, c)
				if e[1] == 0 and q.y == RING.position.y and q.x >= MID - 6 and q.x <= MID + 6:
					Traces.put(s, c, "pgateopen", 0, {"end": q.x == MID + 6})      # 밀어 둔 채로 멈춘 정문
				elif e[1] == 1 and q.x > MID and absi(q.y - HOLE.y) < 4:
					if absi(q.y - HOLE.y) == 3:
						Traces.put(s, c, "cinder", 0)
				elif s.tile_at(c) != "J" and not s.things.has(c):
					Traces.put(s, c, "pwall", e[1])
	for su: int in [0, 2, 5, 7]:
		for v: int in [80, 428]:
			Stations._set_at(s, one, "watchpost", 17 if su == 0 else 490 if su == 7 else su * 64 + 30, v)
	for row in range(2, 6):
		for u: int in [17, 490]:
			Stations._set_at(s, one, "watchpost", u, row * 64 + 50)


static func _litter(s: Sector, rng: RandomNumberGenerator, one: Dictionary, o: Vector2i, ids: Array, n: int) -> void:
	for i in n:
		Airport._drop(s, one, ids[rng.randi_range(0, ids.size() - 1)], o.x + rng.randi_range(2, 61), o.y + rng.randi_range(2, 61), {"n": rng.randi_range(0, 3)})


static func _crowd(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, n: int) -> void:
	for i in n:
		Airport._foe(s, one, rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), "walker")


static func _note(s: Sector, one: Dictionary, u: int, v: int, no: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[no]})


## 접근로와 면회객 주차장
static func _way(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	for q: Rect2i in [Rect2i(140, 12, 96, 40), Rect2i(280, 12, 96, 40)]:
		for line in 3:
			for i in 24:
				if rng.randf() < 0.3:
					Airport._car(s, rng, one, "any", q.position.x + 2 + i * 4, q.position.y + 4 + line * 13, Vector2(0, 1), 0.6)
	match su:
		1: Airport._build(s, rng, one, Rect2i(90, 16, 34, 18), "prisonhall", 1)      # 면회객 대합실
		6: Airport._build(s, rng, one, Rect2i(392, 14, 40, 22), "apt_cement", 4)      # 교도관 숙소
		7: Airport._build(s, rng, one, Rect2i(456, 14, 40, 22), "apt_cement", 4)
		3, 4:
			for i in 4:
				Airport._car(s, rng, one, ["bus", "police", "van", "car", "ambulance"][rng.randi_range(0, 4)], (MID - 4 if i % 2 else MID + 3), 8 + i * 15, Vector2(0.1 * (i - 2), 1 if i % 2 else -1), 0.6)
			for i in 5:
				Airport._drop(s, one, "jersey", MID - 12 + i * 2, 58)
	if su in [0, 1, 6, 7]:
		Airport._trees(s, rng, one, Rect2i(o.x + 4, 38, 54, 22), 0.05)
	if su == 2:
		_note(s, one, 160, 54, 2)
	_litter(s, rng, one, o, ["trash", "luggage", "blood", "cone"], 7)
	_crowd(s, rng, one, Rect2i(o + Vector2i(2, 6), Vector2i(60, 56)), 7)


## 정문 안쪽: 본관의 접견실과 입소 심사대, 무기고. 양옆은 교도관들의 건물과 버스 차고
static func _front(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	match su:
		1: Airport._build(s, rng, one, Rect2i(74, 94, 40, 22), "prisonhall", 2)
		2: Airport._build(s, rng, one, Rect2i(140, 94, 40, 22), "armory", 1)
		5: Airport._build(s, rng, one, Rect2i(334, 94, 40, 22), "prisonhall", 2)
		6:
			for i in 4:
				Airport._car(s, rng, one, "bus", 396 + i * 9, 104, Vector2(0, -1), 0.6)
	if su in [3, 4]:
		_furnish_main(s, rng, one)
		_crowd(s, rng, one, Rect2i(o.x + 4, 93, 56, 30), 12)
		for i in 3:
			Aftermath.body(s, rng, Airport.area(one, Rect2i(o.x + rng.randi_range(6, 56), rng.randi_range(86, 122), 1, 1)).position, ["fsoldier", "fallen"][i % 2])
	for i in 4:
		Airport._drop(s, one, "lightpost", o.x + 6 + i * 16, 88)
	_litter(s, rng, one, o + Vector2i(0, 22), ["blood", "trash", "cone", "tires"], 6)
	_crowd(s, rng, one, Rect2i(o.x + 2, 82, 60, 44), 6)


static func _furnish_main(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Stations._set_at(s, one, "frontdesk", MID - 11, 104)      # 구역의 경계(u 256)를 비켜서
	for u: int in [246, 259, 265]:
		Airport._put_as(s, one, "gateseat", u, 98, Vector2i(6, 2))
	for v: int in [100, 106, 112, 118]:                     # 접견실: 유리를 사이에 둔 자리들
		Stations._set_at(s, one, "visitbooth", 226, v)
	for v: int in [99, 105, 111, 117]:                      # 압수품 창고와 무기고
		Stations._set_at(s, one, "policerack", 200, v)
		Stations._set_at(s, one, "policerack", 208, v)
	for i in 3:
		Airport._pile(s, one, 215, 100 + i * 7, [{"w:m870": 1, "ammo:shell": 9}, {"w:g17": 1, "ammo:9mm": 34}, {"a:gasmask": 1, "battery": 2}][i], false)
	Stations._set_at(s, one, "holdcage", 274, 98)
	Stations._set_at(s, one, "holdcage", 282, 98)
	Stations._set_at(s, one, "holdcage", 274, 114)
	Stations._set_at(s, one, "holdcage", 282, 114)
	for v: int in [100, 108, 116]:
		Stations._set_at(s, one, "dispatch", 297, v)
	_note(s, one, 262, 106, 0)
	_note(s, one, 240, 110, 2)
	if rng.randf() < 0.9:
		Airport._pile(s, one, 312, 118, {"can": 6, "water": 5}, false)


## 수용동 둘 사이의 마당
static func _block(s: Sector, rng: RandomNumberGenerator, one: Dictionary, o: Vector2i) -> void:
	for i in 4:
		Airport._drop(s, one, "laundry", o.x + 14 + i * 11, o.y + 26)
	for u: int in [16, 40]:
		Airport._put_as(s, one, "pullup", o.x + u, o.y + 35, Plants.span("pullup", 0))
	_litter(s, rng, one, o, ["mattress", "blood", "trash", "barrel", "tires"], 8)
	for i in 2:
		Aftermath.body(s, rng, Airport.area(one, Rect2i(o.x + rng.randi_range(8, 56), o.y + rng.randi_range(23, 38), 1, 1)).position, ["fallen", "fallen", "fsoldier"][rng.randi_range(0, 2)])
	_crowd(s, rng, one, Rect2i(o + Vector2i(6, 23), Vector2i(52, 16)), 6)
	if posmod(hash([o, "note"]), 4) == 0:
		_note(s, one, o.x + 30, o.y + 36, [1, 3, 6][posmod(hash(o), 3)])
	_spine(s, rng, one, o)


## 복도에 흩어진 것들
static func _spine(s: Sector, rng: RandomNumberGenerator, one: Dictionary, o: Vector2i) -> void:
	for u in SPINE:
		for i in 5:
			var v := o.y + rng.randi_range(2, 61)
			if rng.randf() < 0.5:
				Airport._drop(s, one, ["mattress", "blood", "trash"][rng.randi_range(0, 2)], u + rng.randi_range(1, 7), v, {"n": rng.randi_range(0, 3)})
			else:
				Airport._foe(s, one, u + rng.randi_range(1, 7), v, "walker")


static func _hub(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, o: Vector2i) -> void:
	_spine(s, rng, one, o)
	match row:
		2:
			for d: int in [-46, 6]:
				Stations._set_at(s, one, "hoopa", MID + d + 1, 136)
				Stations._set_at(s, one, "hoopb", MID + d + 34, 136)
			for u: int in [206, 226, 272, 292]:
				Airport._put_as(s, one, "pullup", u, 176, Plants.span("pullup", 0))
			_crowd(s, rng, one, Rect2i(o + Vector2i(10, 4), Vector2i(46, 56)), 12)
		3:
			# 관제실: 벽을 채운 화면들
			Stations._set_at(s, one, "wallscreen", MID - 14, 236)
			Stations._set_at(s, one, "wallscreen", MID + 3, 236)
			Stations._set_at(s, one, "dispatch", MID - 13, 230)
			Stations._set_at(s, one, "dispatch", MID + 4, 230)
			Stations._set_at(s, one, "dispatch", MID - 13, 210)
			Stations._set_at(s, one, "policerack", MID + 4, 208)
			_note(s, one, MID + 2, 214, 1)
			Airport._pile(s, one, MID + 6, 211, {"w:m24": 1, "ammo:rifle": 12}, false)
			for i in 6:
				Airport._drop(s, one, "lightpost", 208 + i * 20, 200 if i % 2 else 246)
			_crowd(s, rng, one, Rect2i(o + Vector2i(10, 4), Vector2i(46, 56)), 10)
		4:
			if su == 4:
				Airport._build(s, rng, one, Rect2i(264, 268, 44, 24), "hospital", 2)
				Airport._car(s, rng, one, "ambulance", 284, 300, Vector2(1, 0), 0.4)
			else:                                  # 예배당의 긴 의자들
				for v in range(276, 296, 4):
					Stations._set_at(s, one, "pew", 210, v)
					Stations._set_at(s, one, "pew", 223, v)
				Stations._set_at(s, one, "altar", 216, 301)
				Stations._set_at(s, one, "pulpit", 211, 300)
				_note(s, one, 220, 298, 4)
			_crowd(s, rng, one, Rect2i(o + Vector2i(10, 4), Vector2i(46, 56)), 9)
	_litter(s, rng, one, o, ["trash", "blood", "barrel", "mattress"], 6)


static func _edge(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, row: int, o: Vector2i) -> void:
	for v: int in [10, 40]:
		Airport._drop(s, one, "lightpost", o.x + (40 if su == 0 else 24), o.y + v)
	if su == 7 and row == 3:                  # 담을 뚫고 나간 호송 버스와, 그 뒤를 따라 나가다 쓰러진 사람들
		Airport._car(s, rng, one, "bus", FENCE.end.x - 10, HOLE.y, Vector2(1, 0.12), 1.0)
		for i in 9:
			Aftermath.body(s, rng, Airport.area(one, Rect2i(476 + i * 3, HOLE.y + rng.randi_range(-8, 8), 1, 1)).position, "fallen")
		_note(s, one, 482, HOLE.y + 6, 3)
	else:                                  # 하루에 한 시간씩 혼자 나와 걷던 우리들
		var a := o.x + (28 if su == 0 else 6)
		for r in 4:
			Airport._strip(s, one, Rect2i(a, o.y + 8 + r * 15, 29, 1), "F")
		for k in 3:
			Airport._strip(s, one, Rect2i(a + k * 14, o.y + 8, 1, 46), "F")
		for r in 3:
			for k in 2:
				Airport._strip(s, one, Rect2i(a + 5 + k * 14, o.y + 8 + r * 15, 3, 1), ",")      # 뜯겨 나간 문
				if (r + k + row) % 2:
					Airport._put_as(s, one, "pullup", a + 4 + k * 14, o.y + 16 + r * 15, Plants.span("pullup", 0))
		if rng.randf() < 0.6:
			Airport._car(s, rng, one, ["police", "van", "truck"][rng.randi_range(0, 2)], 10 if su == 0 else 502, o.y + 20, Vector2(0, 1), 0.6)
	_litter(s, rng, one, o, ["trash", "blood", "tires", "cone"], 5)
	_crowd(s, rng, one, Rect2i(o + Vector2i(4, 4), Vector2i(56, 56)), 5)


static func _yard(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	match su:
		3, 4, 2, 5:
			for i in 14:                         # 식당의 긴 탁자들
				for v: int in [331, 336, 346, 351]:
					if posmod(hash([i, v]), 7) > 0:
						Stations._set_at(s, one, "messrow", 193 + i * 9, v)
			for u: int in [194, 206, 218, 268, 280, 292, 304]:
				Stations._set_at(s, one, "foodcounter", u, 362)
			for i in 4:
				Airport._pile(s, one, o.x + 8 + i * 14, 370, [{"can": 5}, {"food": 4, "water": 4}, {"ramen": 5}, {"water": 6}][i], false)
			_note(s, one, 262, 361, 5)
			_crowd(s, rng, one, Rect2i(o.x + 2, 328, 60, 44), 14)
	if su in [5, 6, 7]:                       # 밭
		for y in 4:
			for x in 14:
				Airport._drop(s, one, "patch", o.x + 5 + x * 4, 332 + y * 11)
	else:
		for u: int in [44, 150]:
			Airport._put_as(s, one, "pullup", u, 340, Plants.span("pullup", 0))
	_litter(s, rng, one, o, ["trash", "blood", "barrel"], 6)
	_crowd(s, rng, one, Rect2i(o + Vector2i(4, 2), Vector2i(56, 58)), 9)


static func _works(s: Sector, rng: RandomNumberGenerator, one: Dictionary, su: int, o: Vector2i) -> void:
	match su:
		1, 2, 5: Airport._build(s, rng, one, Rect2i(o.x + 8, 392, 46, 26), "prisonwork", 1)
		3: Airport._build(s, rng, one, Rect2i(o.x + 8, 392, 46, 26), "warehouse", 1)
		4:
			Airport._build(s, rng, one, Rect2i(296, 392, 20, 26), "prisonwork", 1)
			Airport._drop(s, one, "genset", 262, 410)
		6:
			Stations._set_at(s, one, "railtank", 392, 396)
			Stations._set_at(s, one, "railtank", 404, 396)
			for i in 5:
				Airport._put_as(s, one, "airboxes", 420 + (i % 3) * 6, 394 + (i / 3) * 6, Vector2i(4, 3))
	for i in 3:
		if rng.randf() < 0.6:
			Airport._car(s, rng, one, ["truck", "van", "pickup"][rng.randi_range(0, 2)], o.x + 12 + i * 17, 424, Vector2(1, 0), 0.6)
	_litter(s, rng, one, Vector2i(o.x, 384 - 14), ["trash", "tires", "drum", "blood"], 8)
	_crowd(s, rng, one, Rect2i(o + Vector2i(4, 2), Vector2i(56, 44)), 8)
