class_name Region
extends RefCounted
## 지도 전체의 큰 그림. 가로세로 21504칸이에요.
## 지도를 가로세로 64칸짜리 "구역"으로 나누고, 구역마다 무엇이 있는지만 미리 정해 둬요:
## 강과 바다, 숲과 바위산, 도시와 마을, 그 사이를 잇는 도로.
## 실제 칸(건물, 가구, 나무)은 플레이어가 가까이 갈 때 sector.gd가 그 구역만 만들어요.
## 같은 씨앗(seed)이면 언제나 같은 지도가 나와요.

const SW := 336            # 가로 구역 수
const SH := 336            # 세로 구역 수 (더 키우면 좌표가 100만 픽셀을 넘어서 움직임이 뭉개져요)
const S := 64              # 구역 한 변의 칸 수
const TW := SW * S         # 지도 가로 칸 수
const TH := SH * S         # 지도 세로 칸 수
const RIVER_HW := 64.0     # 강 폭의 절반 (칸)

## 구역 종류
enum { WILD, RES, COM, DOWN, IND, SETTLE, START }
const KIND_NAMES: Array[String] = ["야외", "주택가", "상가", "도심", "공단", "주택가", "주택가"]
## 구역 종류별 좀비 밀도 (도시 한 구역 기준량에 곱해요)
const DENSITY: Array[float] = [0.06, 0.8, 1.0, 1.5, 0.8, 0.6, 0.45]
const TIER_BONUS: Array[float] = [0.0, 0.0, 0.12, 0.3, 0.1, 0.0, 0.0]

const TOWN_NAMES: Array[String] = [
	"그레이하버", "애쉬포드", "밀브룩", "아이언턴", "파인릿지", "레드필드", "노스게이트", "스톤크릭",
	"메이플턴", "샌디코브", "웨스트엔드", "레이크뷰", "올드밀", "브라이어", "콜드워터", "하츠빌",
	"던모어", "엘름허스트", "폭스런", "글렌데일", "헤이즐턴", "킹스포드", "로즈힐", "윈터셋",
	"오크헤이븐", "블랙우드", "페어뷰", "실버레이크", "이스트포트", "그린밸리", "하이랜드", "선셋베이",
	"체스터필드", "버치우드", "마운트홀리", "리버사이드", "코퍼힐", "화이트록", "플레전트", "메도우브룩",
	"이글네스트", "시더폴스", "윌로우크릭", "호손", "라임스톤", "베이커스필", "스프링데일", "노스필드",
	"애플턴", "크레스트뷰", "서머셋", "월넛그로브", "다크할로우", "펜브룩", "헌팅턴", "올리브힐",
	"포그헤이븐",      # 바닷가 도시 (_add_harbor). 늘 마지막이에요
]

var seed := 0
var kind := PackedByteArray()      # 구역 종류
var roads := PackedByteArray()     # 1 = 구역 서쪽 변에 도로, 2 = 북쪽 변에 도로
var wet := PackedByteArray()       # 1 = 강이나 바다가 걸칠 수 있는 구역 (칸마다 따져 봐야 해요)
## 도시와 마을. {"name", "x", "y"(중심 구역), "r"(반지름, 구역 수), "rank"(0 마을 ~ 3 대도시), "ind"(공단 방향)}
var towns: Array[Dictionary] = []
var rank := PackedByteArray()      # 구역이 속한 도시의 등급 + 1 (0 = 야외)
var dense := PackedByteArray()     # 1 = 넓은 대로와 틈 없는 건물의 도심식 구역 (sector.gd의 _city), 숫자가 클수록 도시 한가운데 (1~255)
var places := {}                   # 구역 → 특별한 장소 (places.gd)
var sites := {}                    # 구역 → 사람들이 남긴 큰 곳 (traces.gd의 SITES)
var river := PackedVector2Array()  # 강의 중심선 (칸 좌표)
var ashes: Array = []              # 불탄 마을 {"x", "y", "r", "how"(1 반쯤, 2 싹), "name"} (ashes.gd)
var rails := {}                    # 지하철 선로가 지나는 지상 구역 → 선로가 난 쪽 (subway.gd)
var stops := {}                    # 지하철역이 있는 지상 구역 → {"name", "town", "sub", "rank"}
var stadium := Vector2i(-1, -1)     # 종합운동장의 왼쪽 위 구역 (stadium.gd)
var relief: Relief = null           # 높낮이가 있는 산 (temple.gd). 없으면 온통 평지예요
var venues := {}                    # 구역 → 거기 걸친 경기장이나 볼링장 (venue.gd)
var airports: Array[Dictionary] = []   # 큰 도시마다 하나씩 있는 공항 (airport.gd)
var harbors: Array[Dictionary] = []    # 바닷가의 항구 둘과 해군기지 (harbor.gd)
var canals := {}                    # 구역 → 도시를 가로질러 강과 바다로 이어지는 물길 (canals.gd)
var bases: Array[Dictionary] = []      # 외딴 벌판의 초대형 군부대 다섯 곳 (garrison.gd)
var ports := {}                     # 구역 → 거기 걸친 공항이나 군부대
var grands: Array[Dictionary] = []     # 덩이로 짓는 아주 큰 건물이 선 자리: 중앙역과 마을 역 (grand.gd)
var labs: Array[Dictionary] = []   # 지하 연구소 다섯 곳 (lab.gd)
var refuge := Vector2i(-1, -1)     # 달아난 연구원들의 집 (refuge.gd)
var crossing := Vector2i(-1, -1)   # 바깥세상으로 나가는 다리 앞의 검문소 (crossing.gd)
var rim := false                   # 둘레의 강이 흐르는지 (자리를 다 잡은 뒤에 켜서, 다른 것들의 자리는 그대로예요)
var ways := {}                      # 구역 → 고속도로와 고가도로 (highway.gd)
var drowned := {}                   # 구역 → 물 위라서 걷어 낸 길의 비트. 뭍인 데까지만 깔아요 (shore.gd)
var lines := {}                     # 구역 → 지상 철길이 난 쪽들 (railway.gd)
var burrows := {}                  # 굴의 벽을 뚫고 살던 자리가 있는 지상 구역 → 종류 (burrows.gd)
var park := {}                     # 놀이동산: {"rect", "gate", "dir", "castle", "cells": 구역 → 배치} (park.gd)
var cellars := {}                  # 내가 파 놓은 지하실이 있는 지상 구역 (cellar.gd). 저장은 world.gd가 해요
var sewers := {}                   # 하수도가 지나는 지상 구역 (sewer.gd)
var shafts := {}                   # 선로에서 올라오는 비상구가 있는 구역
var trains := {}                   # 멈춰 선 막차가 있는 지상 구역 → 놓인 줄 (subway.gd의 _park)
var start_key := Vector2i.ZERO     # 시작 구역
var start_cell := Vector2i.ZERO    # 시작 칸 (시작 구역을 만든 뒤 정확한 값으로 바뀌어요)

var _forest := FastNoiseLite.new()
var _hill := FastNoiseLite.new()
var _coast := FastNoiseLite.new()
var _lake := FastNoiseLite.new()


func _init(p_seed: int) -> void:
	seed = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	kind.resize(SW * SH)
	roads.resize(SW * SH)
	wet.resize(SW * SH)
	rank.resize(SW * SH)
	dense.resize(SW * SH)
	_noise(_forest, 11, 1.0 / 1500.0, 3)
	_noise(_hill, 23, 1.0 / 1500.0, 2)
	_noise(_coast, 37, 1.0 / 2600.0, 2)
	_noise(_lake, 41, 1.0 / 1300.0, 1)
	_make_river(rng)
	_mark_wet()
	_place_towns(rng)
	_mark_towns(rng, towns)
	_make_roads(rng)
	_add_harbor()
	places = Places.scatter(self)
	sites = Traces.scatter(self)
	ashes = Ashes.pick(self)
	Ashes.clear(self)
	Subway.lay_lines(self)
	Places.beyond(self)
	Venue.claim(self)
	Airport.claim(self)
	Garrison.claim(self)
	Harbor.claim(self)
	Canals.claim(self)
	Bowls.claim(self)
	Speedway.claim(self)
	Temple.claim(self)
	Malls.claim(self)
	Railway.claim(self)
	Civic.claim(self)
	Faith.claim(self)
	BigJail.claim(self)
	Schools.claim(self)
	Campus.claim(self)
	Shells.claim(self)
	Schools.villages(self)
	Amenity.claim(self)
	Sewer.claim(self)
	Garrison._outskirts(self)      # 역이 생기며 커진 마을에 가까워진 군부대를 한 번 더 옮겨요
	Highway.claim(self)
	Lab.claim(self)
	Refuge.claim(self)
	_fence_off()
	Crossing.claim(self)
	Lab.decoys(self)
	Shore.mend(self)


func _noise(n: FastNoiseLite, salt: int, freq: float, octaves: int) -> void:
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed + salt
	n.frequency = freq
	n.fractal_octaves = octaves


# ---------------------------------------------------------------- 땅 모양

## 남쪽 바다가 시작되는 y (칸). x에 따라 들쭉날쭉해요.
func coast_y(x: float) -> float:
	return TH - 1500.0 + _coast.get_noise_1d(x) * 450.0


func _make_river(rng: RandomNumberGenerator) -> void:
	var pts: Array[Vector2] = []
	var x := rng.randf_range(0.35, 0.65) * TW
	var y := -400.0
	while y < TH + 400.0:
		pts.append(Vector2(x, y))
		y += 700.0
		x = clampf(x + rng.randf_range(-560.0, 560.0), TW * 0.15, TW * 0.85)
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		for k in 5:
			river.append(pts[i].cubic_interpolate(pts[i + 1], p0, p3, k / 5.0))
	river.append(pts[pts.size() - 1])


## 이 네모(칸 좌표) 가까이를 지나는 강 토막들의 번호
func segments_near(rect: Rect2) -> PackedInt32Array:
	var out := PackedInt32Array()
	var grown := rect.grow(RIVER_HW + 8.0)
	for i in river.size() - 1:
		var a := river[i]
		var b := river[i + 1]
		if maxf(a.x, b.x) < grown.position.x or minf(a.x, b.x) > grown.end.x:
			continue
		if maxf(a.y, b.y) < grown.position.y or minf(a.y, b.y) > grown.end.y:
			continue
		out.append(i)
	return out


func _river_dist(p: Vector2, segs: PackedInt32Array) -> float:
	var best := INF
	for i in segs:
		var a := river[i]
		var ab := river[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_squared_to(a + ab * t))
	return sqrt(best)


## 이 칸이 물인지. 0 = 땅, 1 = 모래(물가), 2 = 물. segs는 segments_near로 미리 구해 둔 강 토막이에요.
func water_at(x: int, y: int, segs: PackedInt32Array) -> int:
	var bank := rim_at(x, y)
	if bank < 0.0:
		return 2
	var cy := coast_y(x)
	if y > cy:
		return 2
	var lake := _lake.get_noise_2d(x, y)
	if lake > 0.84:
		return 2
	var d := INF
	if not segs.is_empty():
		d = _river_dist(Vector2(x, y), segs)
		if d < RIVER_HW:
			return 2
	if bank < 5.0 or y > cy - 14.0 or lake > 0.81 or d < RIVER_HW + 3.0:
		return 1
	return 0


## 이 구역에 물이 걸칠 수 있는지 (걸칠 수 있으면 칸마다 water_at으로 따져요)
func is_wet(key: Vector2i) -> bool:
	if wet[key.y * SW + key.x] == 1:
		return true
	# 호수는 드물어서, 구역 안 몇 군데만 찍어 봐요.
	for j in 4:
		for i in 4:
			if _lake.get_noise_2d(key.x * S + i * 21, key.y * S + j * 21) > 0.74:
				return true
	return false


## 지도의 둘레를 에워싼 강. 남쪽은 바다라 셋이면 돼요
func _fence_off() -> void:
	rim = true
	for i in SW * SH:
		var x := i % SW
		if x < 3 or x >= SW - 3 or i < SW * 3:
			wet[i] = 1


## 둘레의 강물이 끝나는 데까지 몇 칸 남았는지 (0보다 작으면 물속, 멀면 INF)
func rim_at(x: int, y: int) -> float:
	if not rim or (x > 192 and x < TW - 193 and y > 192):
		return INF
	var out := INF
	for side in 3:
		var far: float = [x, TW - 1 - x, y][side]
		if far > 192.0:
			continue
		var along: float = (x if side == 2 else y) + side * 31000.0
		var wide := 134.0 + _coast.get_noise_1d(along + 90000.0) * 34.0 + sin(along * 0.037) * 5.0 + sin(along * 0.0113) * 8.0
		if side == 1 and crossing.x >= 0:           # 다리가 놓인 데는 강이 가장 넓어요
			wide = lerpf(176.0 + sin(along * 0.05) * 4.0, wide, smoothstep(80.0, 700.0, absf(y - crossing.y * S - 32.0)))
		out = minf(out, far - wide)
	return out


## 지도의 가장자리까지 몇 칸인지
static func edge(at: Vector2) -> float:
	return minf(minf(at.x, TW - at.x), minf(at.y, TH - at.y))


func _mark_wet() -> void:
	for sx in SW:
		var top := INF
		for k in 5:
			top = minf(top, coast_y(sx * S + k * 16))
		var from := clampi(floori((top - 16.0) / S), 0, SH)
		for sy in range(from, SH):
			wet[sy * SW + sx] = 1
	for i in river.size() - 1:
		var r := Rect2(river[i], Vector2.ZERO).expand(river[i + 1]).grow(RIVER_HW + 8.0)
		for sy in range(maxi(0, floori(r.position.y / S)), mini(SH, floori(r.end.y / S) + 1)):
			for sx in range(maxi(0, floori(r.position.x / S)), mini(SW, floori(r.end.x / S) + 1)):
				wet[sy * SW + sx] = 1


## 나무가 얼마나 빽빽한지 (256칸 중 몇 칸이 나무인지)
func tree_density(x: int, y: int) -> int:
	return clampi(int((_forest.get_noise_2d(x, y) + 0.12) * 70.0), 0, 36)


## 바위가 얼마나 많은지 (256칸 중 몇 칸이 바위인지). 산에서만 0보다 커요.
func rockiness(x: int, y: int) -> int:
	return clampi(int((_hill.get_noise_2d(x, y) - 0.38) * 160.0), 0, 42)


# ---------------------------------------------------------------- 도시와 마을

func _place_towns(rng: RandomNumberGenerator) -> void:
	# 대도시는 강이 바다와 만나는 곳 가까이에 있어요 (항구와 해변이 여기에 생겨요).
	var mouth := river[0]
	for p in river:
		if absf(p.y - (coast_y(p.x) - 1500.0)) < absf(mouth.y - (coast_y(mouth.x) - 1500.0)):
			mouth = p
	var names := TOWN_NAMES.duplicate()
	_add_town(names.pop_front(), Vector2i(clampi(int(mouth.x / S), 28, SW - 28), clampi(int(mouth.y / S), 28, SH - 28)), 22, 3, rng)
	# [반지름 최소, 최대, 등급, 개수]
	for spec: Array in [[10, 12, 2, 8], [7, 8, 1, 12], [2, 3, 0, 30]]:
		var made := 0
		var tries := 0
		while made < spec[3] and tries < 3000 and not names.is_empty():
			tries += 1
			var r := rng.randi_range(spec[0], spec[1])
			var c := Vector2i(rng.randi_range(r + 4, SW - r - 5), rng.randi_range(r + 4, SH - r - 5))
			var mid := c * S + Vector2i(32, 32)
			if mid.y + r * S + 400 > coast_y(mid.x):
				continue
			if water_at(mid.x, mid.y, segments_near(Rect2(mid, Vector2.ONE))) != 0:
				continue
			var ok := true
			for t in towns:
				if Vector2(c - Vector2i(t["x"], t["y"])).length() < r + int(t["r"]) + 7:
					ok = false
			if ok:
				_add_town(names.pop_front(), c, r, spec[2], rng)
				made += 1
	# 시작 마을: 대도시에서 가장 먼 중간 크기 마을. 멀리 갈수록 위험해져요.
	var metro := Vector2i(towns[0]["x"], towns[0]["y"])
	var best := -1.0
	var start: Dictionary = towns[towns.size() - 1]
	for t in towns:
		var d := Vector2(Vector2i(t["x"], t["y"]) - metro).length()
		if int(t["rank"]) == 1 and d > best:
			best = d
			start = t
	start["start"] = true
	start_key = Vector2i(start["x"], start["y"])
	start_cell = start_key * S + Vector2i(32, 32)


func _add_town(name: String, c: Vector2i, r: int, rank: int, rng: RandomNumberGenerator) -> void:
	towns.append({"name": name, "x": c.x, "y": c.y, "r": r, "rank": rank, "ind": rng.randf() * TAU, "start": false})


func _mark_towns(rng: RandomNumberGenerator, list: Array[Dictionary]) -> void:
	for t in list:
		var r: int = t["r"]
		var grade: int = t["rank"]
		var c := Vector2i(t["x"], t["y"])
		for sy in range(c.y - r - 1, c.y + r + 2):
			for sx in range(c.x - r - 1, c.x + r + 2):
				if sx < 1 or sy < 1 or sx >= SW - 1 or sy >= SH - 1:
					continue
				var off := Vector2(sx - c.x, sy - c.y)
				var d := off.length() + (float(_hash(sx, sy) & 255) / 255.0 - 0.5) * 1.2
				if d >= r and off != Vector2.ZERO:
					continue
				var mid := Vector2i(sx, sy) * S + Vector2i(32, 32)
				if water_at(mid.x, mid.y, segments_near(Rect2(mid, Vector2.ONE))) == 2:
					continue
				var ratio := d / r
				var k := RES
				if grade > 0 and ratio < [0.0, 0.16, 0.38, 0.42][grade]:
					k = DOWN
				elif (grade >= 1 and ratio < [0.0, 0.5, 0.66, 0.68][grade]) or (grade == 0 and off.length() < 0.9):
					k = COM
				if grade >= 1 and ratio > 0.55 and absf(angle_difference(off.angle(), t["ind"])) < 0.55:
					k = IND
				var i := sy * SW + sx
				kind[i] = k
				rank[i] = grade + 1
				# 도심과 상가는 빽빽하게. 큰 도시는 주택가도 안쪽은 아파트가 늘어선 거리예요.
				if (grade >= 1 and (k == DOWN or k == COM)) or (grade >= 2 and k == RES and _hash(sx * 3, sy * 5) % 100 < [0, 0, 35, 60][grade]):
					dense[i] = clampi(int(255.0 * (1.0 - ratio)), 1, 255)
		# 생존자 거점: 마을 바깥쪽 주택가 한 구역 (큰 도시일수록 여러 곳)
		var want: int = [0, 1, 2, 3][grade]
		var tries := 0
		while want > 0 and tries < 40:
			tries += 1
			var a := rng.randf() * TAU
			var p := c + Vector2i(Vector2.from_angle(a) * r * 0.7)
			if p != c and kind[p.y * SW + p.x] == RES:
				kind[p.y * SW + p.x] = SETTLE
				dense[p.y * SW + p.x] = 0
				want -= 1
		if t["start"]:
			kind[c.y * SW + c.x] = START
			dense[c.y * SW + c.x] = 0


## 바닷가의 큰 도시 하나. 난수를 따로 쓰고 맨 마지막에 넣어서, 다른 도시와 길의 자리가 달라지지 않아요
func _add_harbor() -> void:
	const R := 10
	var best := -INF
	var pick := Vector2i(-1, -1)
	for x in range(R + 4, SW - R - 4):
		var c := Vector2i(x, floori(coast_y(x * S + 32) / S) - 5)
		var mid := c * S + Vector2i(32, 32)
		if c.y > SH - 9 or water_at(mid.x, mid.y, segments_near(Rect2(mid, Vector2.ONE))) != 0:
			continue
		var gap := INF
		for t in towns:
			gap = minf(gap, Vector2(c - Vector2i(t["x"], t["y"])).length() - float(t["r"]) - R)
		if gap < 3.0 or Vector2(c - start_key).length() < 34.0:
			continue
		# 이웃 도시와 너무 붙지도, 너무 외지지도 않은 곳
		var score := minf(gap, 14.0) - Vector2(c - start_key).length() * 0.02
		if score > best:
			best = score
			pick = c
	if pick.x < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 71071
	var near: Array = range(towns.size())
	near.sort_custom(func(a: int, b: int) -> bool: return Vector2(pick.x - towns[a]["x"], pick.y - towns[a]["y"]).length() < Vector2(pick.x - towns[b]["x"], pick.y - towns[b]["y"]).length())
	_add_town("포그헤이븐", pick, R, 2, rng)
	towns[-1]["late"] = true
	_mark_towns(rng, [towns[-1]])
	_edge_roads()
	for i: int in near.slice(0, 2):
		_lay(pick, Vector2i(towns[i]["x"], towns[i]["y"]), rng)


func _make_roads(rng: RandomNumberGenerator) -> void:
	_edge_roads()
	# 마을들을 가장 짧게 잇는 길(최소 신장 트리)에, 가까운 이웃끼리 몇 개를 더 이어요.
	var linked := {0: true}
	var edges := {}
	while linked.size() < towns.size():
		var best := INF
		var pick := Vector2i.ZERO
		for a: int in linked:
			for b in towns.size():
				if linked.has(b):
					continue
				var d := _town_dist(a, b)
				if d < best:
					best = d
					pick = Vector2i(a, b)
		linked[pick.y] = true
		edges[pick] = true
	for a in towns.size():
		var near := -1
		for b in towns.size():
			if a != b and not edges.has(Vector2i(a, b)) and not edges.has(Vector2i(b, a)) \
					and (near < 0 or _town_dist(a, b) < _town_dist(a, near)):
				near = b
		if near >= 0 and rng.randf() < 0.4:
			edges[Vector2i(a, near)] = true
	for e: Vector2i in edges:
		_lay(Vector2i(towns[e.x]["x"], towns[e.x]["y"]), Vector2i(towns[e.y]["x"], towns[e.y]["y"]), rng)


## 도시 구역은 사방이 도로예요. 동쪽과 남쪽 도로는 옆 구역의 서쪽, 북쪽 변이에요.
func _edge_roads() -> void:
	for sy in SH - 1:
		for sx in SW - 1:
			if kind[sy * SW + sx] != WILD:
				roads[sy * SW + sx] |= 3
				roads[sy * SW + sx + 1] |= 1
				roads[(sy + 1) * SW + sx] |= 2


func _town_dist(a: int, b: int) -> float:
	return Vector2(towns[a]["x"] - towns[b]["x"], towns[a]["y"] - towns[b]["y"]).length()


## 두 구역 모서리를 잇는 도로: 가로 - 세로 - 가로 (또는 세로 - 가로 - 세로)로 두 번 꺾여요.
func _lay(a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.5:
		var mid := a.x + roundi((b.x - a.x) * rng.randf_range(0.3, 0.7))
		_lay_x(a.x, mid, a.y)
		_lay_y(a.y, b.y, mid)
		_lay_x(mid, b.x, b.y)
	else:
		var mid := a.y + roundi((b.y - a.y) * rng.randf_range(0.3, 0.7))
		_lay_y(a.y, mid, a.x)
		_lay_x(a.x, b.x, mid)
		_lay_y(mid, b.y, b.x)


func _lay_x(x0: int, x1: int, y: int) -> void:
	for sx in range(mini(x0, x1), maxi(x0, x1)):
		roads[y * SW + sx] |= 2


func _lay_y(y0: int, y1: int, x: int) -> void:
	for sy in range(mini(y0, y1), maxi(y0, y1)):
		roads[sy * SW + x] |= 1


# ---------------------------------------------------------------- 물어보기

func has(key: Vector2i) -> bool:
	return key.x >= 0 and key.y >= 0 and key.x < SW and key.y < SH


## 지상이든 땅속이든, 만들 수 있는 구역인지
func can_make(key: Vector2i) -> bool:
	return has(key) or (key.y < 0 and (rails.has(Subway.up(key)) or sewers.has(Subway.up(key)) or cellars.has(Subway.up(key)) or Lab.has(self, key)))


func kind_at(key: Vector2i) -> int:
	return kind[key.y * SW + key.x] if has(key) else WILD


## 이 구역의 도심다움 (0 = 보통 동네, 1~255 = 빽빽한 구역. 클수록 한가운데)
func dense_at(key: Vector2i) -> int:
	return dense[key.y * SW + key.x] if has(key) else 0


## 이 구역이 속한 도시의 등급 (-1 야외, 0 마을, 1 중소도시, 2 큰 도시, 3 가장 큰 도시)
func rank_at(key: Vector2i) -> int:
	return int(rank[key.y * SW + key.x]) - 1 if has(key) else -1


## 이 구역이 불탄 마을인지: 0 아님, 1 반쯤 탐, 2 싹 탐
func ash_at(key: Vector2i) -> int:
	for a: Dictionary in ashes:
		if Vector2(key.x - a["x"], key.y - a["y"]).length() < a["r"] + 1.7 and kind_at(key) != WILD:
			return a["how"]
	return 0


## 이 칸 둘레가 얼마나 재에 덮였는지 0 ~ 1. 마을 밖으로 한 구역쯤 가면서 옅어져요
func ash_near(cell: Vector2i) -> float:
	var out := 0.0
	if cell.y < 0:
		return out
	for a: Dictionary in ashes:
		var d: float = (Vector2(cell) / S - Vector2(a["x"] + 0.5, a["y"] + 0.5)).length() - a["r"]
		out = maxf(out, clampf(1.7 - d, 0.0, 1.0) * (1.0 if a["how"] == 2 else 0.75))
	return out


## 평소 좀비 밀도. 특별한 장소는 저마다 달라요.
func density_at(key: Vector2i) -> float:
	if key.y < 0:
		return Subway.density(self, key)
	if places.has(key):
		if places[key] in ["mil_gate", "mil_way"] and Era.traced() and Garrison.held(ports[key]):
			return 0.0                   # 산 사람들이 지키는 정문
		return Places.LIST[places[key]]["zombies"]
	if sites.has(key) and Era.traced():
		return Traces.SITES[sites[key]]["zombies"]
	if Era.traced() and ash_at(key) > 0:
		return 0.42
	return DENSITY[kind_at(key)]


func roads_at(key: Vector2i) -> int:
	return roads[key.y * SW + key.x] if has(key) else 0


## 얼마나 위험하고 보급품이 좋은 곳인지 (0 ~ 1). 시작 마을에서 멀수록, 도심일수록 높아요.
func tier_at(cell: Vector2i) -> float:
	cell = Subway.above(cell)
	var key := Vector2i(cell.x >> 6, cell.y >> 6)
	var d := Vector2(cell - start_cell).length() / (S * 45.0)
	return clampf(d * 0.75 + TIER_BONUS[kind_at(key)], 0.0, 1.0)


## 이 구역이 속한 마을. 없으면 빈 Dictionary
func town_at(key: Vector2i) -> Dictionary:
	for t in towns:
		if Vector2(key.x - int(t["x"]), key.y - int(t["y"])).length() <= int(t["r"]) + 0.6:
			return t
	return {}


## 이야기를 시작한 마을이 towns의 몇 번째인지. 고른 도시에서 시작했으면 그 도시예요. 없으면 -1
func home_town() -> int:
	var t := town_at(Vector2i(start_cell.x >> 6, start_cell.y >> 6))
	return towns.find(t) if not t.is_empty() else -1


## 이야기를 시작한 마을은 불타지 않아요 (불탄 마을로 뽑혀 있었으면 빼요). 새로 시작할 때와 불러올 때 똑같이 불러요
func spare(name: String) -> void:
	ashes = ashes.filter(func(a: Dictionary) -> bool: return a["name"] != name)


## 이 도시에서 눈을 뜰 만한 구역들: 집이 늘어선 평범한 동네. 섞어서 돌려줘요
func home_keys(name: String, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var good: Array[Vector2i] = []
	var rest: Array[Vector2i] = []
	for t in towns:
		if t["name"] != name:
			continue
		var r := int(t["r"]) + 1
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := Vector2i(int(t["x"]) + dx, int(t["y"]) + dy)
				if not has(k) or town_at(k) != t or not kind_at(k) in [RES, SETTLE, COM, START] or ash_at(k) > 0 or ports.has(k) or venues.has(k):
					continue
				if places.has(k) or sites.has(k) or canals.has(k) or kind_at(k) == COM:
					rest.append(k)
				else:
					good.append(k)
	for list: Array[Vector2i] in [good, rest]:
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep := list[i]
			list[i] = list[j]
			list[j] = keep
	good.append_array(rest)
	return good


## 화면에 보여 줄 지금 위치 이름: "애쉬포드 · 주택가", 마을 밖이면 "야외"
func place_name(key: Vector2i) -> String:
	if key.y < 0:
		return Subway.place_name(self, key)
	if Rig.slot_of(key) >= 0:
		return "트레일러 안"
	var k := kind_at(key)
	var spot := Venue.title(venues[key]) if venues.has(key) else Places.name_of(places.get(key, ""))
	if k == WILD:
		if ports.has(key):
			return "%s · %s" % [Airport.title(ports[key]), spot]
		if spot != "":
			return spot
		if sites.has(key) and Era.traced():
			return Traces.SITES[sites[key]]["name"]
		return "고속도로" if ways.has(key) else "철길" if lines.has(key) else "도로" if roads_at(key) != 0 else "야외"
	var t := town_at(key)
	if t.is_empty() and Park.inside(places.get(key, "")):
		return spot
	if spot == "" and sites.has(key) and Era.traced():
		spot = Traces.SITES[sites[key]]["name"]
	if spot == "" and Era.traced() and ash_at(key) > 0:
		spot = "잿더미" if ash_at(key) == 2 else "타다 만 거리"
	return "%s · %s" % [t.get("name", "?"), spot if spot != "" else KIND_NAMES[k]]


static func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7fffffff


## 전체 지도 그림 (구역 하나가 한 점). M키로 보는 지도에 써요 (map_panel.gd).
func map_image() -> Image:
	var img := Image.create(SW, SH, false, Image.FORMAT_RGB8)
	var urban: Array[Color] = [Color.BLACK, Color("8c8676"), Color("a39a82"), Color("c9c2b0"), Color("7f7468"), Color("d9b44a"), Color("d9b44a")]
	for sy in SH:
		for sx in SW:
			var x := sx * S + 32
			var y := sy * S + 32
			var col := Color("5f7a4a")
			var segs := PackedInt32Array()
			if wet[sy * SW + sx] == 1:
				segs = segments_near(Rect2(x, y, 1, 1))
			var w := water_at(x, y, segs)
			if ports.has(Vector2i(sx, sy)):
				col = Airport.tint(ports[Vector2i(sx, sy)], Vector2i(x, y))
			elif w == 2:
				col = Color("2f5f73")
			elif w == 1:
				col = Color("c8b98a")
			else:
				var k := kind[sy * SW + sx]
				if k != WILD:
					col = Park.tint(self, Vector2i(sx, sy)) if Park.inside(places.get(Vector2i(sx, sy), "")) else urban[k] if not Era.traced() or ash_at(Vector2i(sx, sy)) == 0 else Color("38332f")
				else:
					col = Color("7d8f5a").lerp(Color("3f5a37"), tree_density(x, y) / 36.0)
					var rock := rockiness(x, y)
					if rock > 0:
						col = col.lerp(Color("8a8378"), minf(1.0, rock / 30.0))
					if roads[sy * SW + sx] != 0:
						col = col.lerp(Color("d8d2c0"), 0.55)
			if canals.has(Vector2i(sx, sy)) and w != 2:
				col = col.lerp(Color("2f6f8c"), 0.75 if kind[sy * SW + sx] == WILD else 0.4)
			img.set_pixel(sx, sy, col)
	return img
