class_name Sector
extends RefCounted
## 지도의 한 구역 (가로세로 64칸). 플레이어가 가까이 오면 만들어지고, 멀어지면 치워져요.
## 구역 종류(region.gd가 정해 둔 것)에 따라 숲, 물가, 도로, 주택가, 상가, 도심, 공단이 돼요.
## 같은 씨앗과 같은 자리면 언제나 똑같이 만들어지니까, 손대지 않은 구역은 저장할 필요가 없어요.
## 플레이어나 좀비가 뭔가를 바꾼 구역(dirty)만 통째로 기억해요.
## 이 파일은 다른 스레드에서 돌아가니까, 여기서는 게임 화면이나 다른 노드를 건드리면 안 돼요.

const S := 64
const OPEN := ".,:"          # 지붕 없는 맨땅: 포장길, 풀밭, 모래
const ROAD := 3              # 구역 변을 따라 난 도로의 폭
const ALLEY := 2             # 구획 사이 길의 폭
const AVENUE := 6            # 도심 구역의 대로 폭 (인도는 따로 두 칸)

## 바닥에 칠해진 것 (paving). 그리기에만 써요
enum { ASPHALT, WALK, STALL, YELLOW_Y, YELLOW_X, YELLOW_Y0, YELLOW_X0, DASH_Y, DASH_X, ZEBRA_Y, ZEBRA_X, ASH, BUS, BIKE, RAIL_Y, RAIL_X, WATER, PIER }

## 작은 마을의 가게 거리: 낮은 가게와 집뿐이에요
const VILLAGE := {"yard": 0.06, "park": 0.1, "empty": 0.1, "high": 0.0, "tall": [2, 3], "low": [1, 2], "types": ["shop", "shop", "house", "house", "house", "grocer", "garage", "bar", "restaurant", "convenience", "chinese", "cafe"]}

## 도심식 구역의 건물 구성: 도시 등급과 구역 종류마다. low = 보통 건물의 층수, tall = 높은 건물의 층수, high = 높은 건물 비율, alley = 건물 사이에 골목이 날 확률
const CITY := {
	"metro_down": {"low": [6, 10], "tall": [13, 26], "high": 0.62, "alley": 0.16, "types": ["office", "office", "office", "office", "office", "shop", "mall", "hotel", "apt_cement"]},
	"metro_com": {"low": [3, 7], "tall": [8, 15], "high": 0.34, "alley": 0.25, "types": ["laundromat", "barber", "drugstore", "mall", "mall", "mall", "office", "office", "shop", "apt_brick", "apt_cement", "hotel", "motel", "academy", "pcbang", "karaoke", "bar", "hostess", "restaurant", "cafe", "bookstore", "convenience"]},
	"metro_res": {"low": [4, 7], "tall": [9, 16], "high": 0.2, "alley": 0.3, "types": ["apt_brick", "apt_brick", "apt_brick", "apt_brick", "apt_cement", "apt_cement", "mall", "shop", "convenience", "academy", "cafe"]},
	"big_down": {"low": [4, 7], "tall": [8, 16], "high": 0.55, "alley": 0.2, "types": ["office", "office", "office", "office", "mall", "shop", "hotel", "apt_cement"]},
	"big_com": {"low": [2, 5], "tall": [6, 9], "high": 0.25, "alley": 0.3, "types": ["mall", "mall", "mall", "shop", "office", "apt_brick", "motel", "academy", "pcbang", "karaoke", "bar", "hostess", "chinese", "bbq", "restaurant", "cafe", "bookstore", "convenience"]},
	"big_res": {"low": [3, 5], "tall": [6, 10], "high": 0.18, "alley": 0.35, "types": ["apt_brick", "apt_brick", "apt_brick", "apt_cement", "apt_cement", "mall", "convenience", "academy", "restaurant"]},
	"mid_down": {"low": [3, 5], "tall": [6, 9], "high": 0.35, "alley": 0.4, "types": ["office", "office", "office", "mall", "mall", "shop", "hotel", "apt_cement"]},
	"mid_com": {"low": [1, 4], "tall": [4, 6], "high": 0.15, "alley": 0.5, "types": ["mall", "mall", "shop", "shop", "office", "garage", "motel", "academy", "pcbang", "karaoke", "bar", "hostess", "chinese", "bbq", "grocer", "restaurant", "cafe", "bookstore", "convenience"]},
}

## 구역 종류별 건물 구성. yard = 울타리 마당, park = 공원, empty = 빈터
## high = 유난히 높은 건물 비율, tall = 그 층수 [최소, 최대], whole = 구획을 쪼개지 않고 통째로 지어요
const DISTRICTS := {
	Region.RES: {"yard": 0.04, "park": 0.08, "empty": 0.04, "high": 0.0, "tall": [2, 3], "types": ["house", "house", "house", "house", "house", "house", "house", "house", "shop", "convenience"]},
	Region.COM: {"yard": 0.03, "park": 0.05, "empty": 0.04, "high": 0.12, "tall": [4, 7], "types": ["mall", "mall", "shop", "shop", "office", "apt_brick", "garage", "motel", "academy", "pcbang", "karaoke", "bar", "hostess", "restaurant", "cafe", "bookstore", "convenience"]},
	Region.DOWN: {"yard": 0.0, "park": 0.06, "empty": 0.02, "high": 0.6, "tall": [6, 12], "types": ["office", "office", "office", "office", "mall", "shop", "hotel", "apt_cement"]},
	Region.IND: {"yard": 0.16, "park": 0.0, "empty": 0.1, "high": 0.0, "tall": [2, 3], "types": ["warehouse", "warehouse", "warehouse", "warehouse", "office", "garage"]},
}

var key := Vector2i.ZERO
var ox := 0                   # 이 구역 왼쪽 위 칸의 지도 좌표
var oy := 0
var w := S                    # 쓰는 칸 수 (자동 시험용 작은 지도만 64보다 작아요)
var h := S
var kind := 0
var town := -1                    # 속한 도시의 등급 (-1 야외, 0 마을 ~ 3 대도시. 만들 때만 써요)
var tier := 0.0
var ash := 0                      # 불탄 마을인지 (1 반쯤, 2 싹. ashes.gd). 만들 때만 써요
var whole := false                # 반쯤 탄 집의 남은 쪽을 짓는 중
var tiles := PackedStringArray()
var roof := PackedByteArray()     # 칸마다 그 자리 건물의 층수. 0 = 건물 없음
var bid := PackedInt32Array()     # 칸마다 (이 구역 안에서의) 건물 번호 + 1
var edge := PackedByteArray()     # 칸마다 둘레의 얇은 벽. 아래 네 비트 = 그 쪽이 막힘 (WorldMap.DIRS 차례), 위 네 비트 = 이 문 칸의 문짝이 달린 쪽
var paving := PackedByteArray()   # 바닥에 칠해진 것: 위의 ASPHALT, WALK... (그리기용)
var _paint: Array[Array] = []     # 다 지은 뒤에 칠할 것들 [네모, 무엇]
var buildings: Array[Dictionary] = []
var bid_base := 0                 # 지도에 올릴 때 받는 건물 번호의 시작값
var wild := {}                    # 숲에 나 있는 버섯과 풀 (woods.gd). wild_of = 어느 철의 것인지
var wild_of := -1
var furniture := {}               # 칸 → 가구
var loot := {}                    # Vector3i(x, y, 층) → 상자
var traders: Array[Vector2i] = []
var vehicles: Array[Dictionary] = []   # 처음부터 여기 서 있는 탈것들 (vehicle.gd의 to_record와 같은 모양)
var start_cell := Vector2i(-1, -1)
var dirty := false                # 만들어진 뒤로 뭔가 바뀌었는지
var stale := false                # 마지막으로 파일에 적은 뒤로 또 바뀌었는지
var theme := ""                   # 도시의 성격 (themes.gd). 만들 때만 써요
var canal := {}                   # 이 구역을 지나는 물길 (canals.gd). 만들 때만 써요
var flow := PackedByteArray()     # 그 물의 모양
var rails := {}                   # 다리 칸 → 난간을 세울 쪽 (boating.gd). 그릴 때 써요
var spans := PackedInt32Array()       # 물 위에 놓인 철교의 바닥 칸들 (railway.gd)
var rails_known := false
var rails_next := 0               # 다시 물어볼 때 (밀리초)
var rails_open: Array[Vector2i] = []   # 이웃 구역을 기다리는 칸들
var lawns: Array = []               # 주택의 마당들 (lawns.gd). 만들 때만 써요
var village := ""                 # 이 구역이 든 도시나 마을의 이름. 만들 때만 써요
var street := {}                   # 그 도시의 길거리 (streets.gd). 만들 때만 써요
var open := 0                      # 놀이동산 안쪽으로 이어진 쪽 (park.gd. 지을 때만 써요)
var how := {}                      # 놀이동산에서 이 구역의 배치
var place := ""                   # 특별한 장소 (places.gd). 없으면 빈 글자
var built := false                # 건물이나 울타리가 있는지 (없으면 안전 구역을 찾아볼 필요가 없어요)
var zoned := false                # 아래 두 가지를 미리 찾아 뒀는지
var shut: Array[Dictionary] = []  # 이 구역 안에서 완전히 닫힌 작은 땅들 = 안전 구역 {"cells", "walls", "trader", "mine"}
var loose: Array[Vector2i] = []   # 이웃 구역과 이어진 작은 땅들의 칸 하나씩 (이웃까지 봐야 닫혔는지 알 수 있어요)
var upper := {}                   # 올라가 본 위층들. Vector2i(건물 번호, 층) → 그 층의 칸과 물건 (floors.gd)
var things := {}                  # 칸 → 사람들이 남긴 것 (traces.gd)
var high: Array = []              # 아주 높은 기계와 명물 (iso_view.gd의 _find_talls)
var gauged := false
var venue := {}                    # 이 구역에 걸친 경기장과 그 모양표 (venue.gd). 처음 그릴 때 채워요
var venue_mask := PackedByteArray()
var busy: Array[PackedInt32Array] = []   # 대각선(0 ~ 126)마다 그릴 것이 있는 칸의 x (0 ~ 63). 빈 땅은 화면을 그릴 때 들여다보지 않아요 (iso_view.gd의 _draw_row)
var busy_known := false
var tops := {}                    # 칸 → 그 칸 건물의 옥상에 남긴 것
var deck := PackedByteArray()      # 칸마다 고속도로의 높이 (highway.gd). 길이 없으면 빈 표
var span := {}                     # 고가의 조각들: 줄 → [조각, ...]
var drowned := 0                   # 물 위라서 걷어 낸 변 (shore.gd). 만들 때만 써요
var strip := 0                     # 고가가 시내를 지나는 쪽들. 그 밑은 건물을 안 지어요
var foes: Array = []              # 처음 다가갔을 때 여기 있는 좀비들 [x, y, 종류]
var hold := Rect2i()              # 막은 골목이 차지한 땅 (traces.gd). 동네는 그 둘레에 지어요
var shut_hold := false            # 골목을 다 꾸몄으니 이제 거기에는 아무것도 더 놓지 않아요
var extra := {}                   # 기억해 둔 구역을 되살릴 때만: 시설, 덫, 바리케이드 같은 것들


func _init(p_key: Vector2i) -> void:
	key = p_key
	ox = key.x * S
	oy = key.y * S
	tiles.resize(S * S)
	tiles.fill(",")
	roof.resize(S * S)
	bid.resize(S * S)
	paving.resize(S * S)
	edge.resize(S * S)


func has(cell: Vector2i) -> bool:
	return cell.x >= ox and cell.y >= oy and cell.x < ox + w and cell.y < oy + h


func tile_at(cell: Vector2i) -> String:
	if not has(cell):
		return " "
	return tiles[(cell.y - oy) * S + cell.x - ox]


func set_tile(cell: Vector2i, t: String) -> void:
	var i := (cell.y - oy) * S + cell.x - ox
	tiles[i] = t
	if edge[i] > 15:
		bar(cell, leaf_of(edge[i]), t == "d")      # 얇은 벽의 문은 문짝만 길을 막아요


## 이 칸의 k쪽(WorldMap.DIRS 차례)을 막거나 터요. 맞은편 칸에도 적어요
func bar(cell: Vector2i, k: int, on: bool) -> void:
	for side in 2:
		var c: Vector2i = cell if side == 0 else cell + WorldMap.DIRS[k]
		if has(c):
			var i := (c.y - oy) * S + c.x - ox
			var bit := 1 << (k if side == 0 else k ^ 1)
			edge[i] = edge[i] | bit if on else edge[i] & ~bit


## 이 문 칸의 문짝이 달린 쪽. 문짝이 없으면 -1
static func leaf_of(mask: int) -> int:
	for k in 4:
		if mask & 16 << k:
			return k
	return -1


## 이 칸의 k쪽이 벽인지. 문짝은 닫혀 있어도 벽으로 안 쳐요 (건물을 지을 때 써요)
func walled(cell: Vector2i, k: int) -> bool:
	if not has(cell):
		return false
	var m := edge[(cell.y - oy) * S + cell.x - ox]
	if m & 1 << k == 0:
		return false
	var c := cell + WorldMap.DIRS[k]
	return m & 16 << k == 0 and not (has(c) and edge[(c.y - oy) * S + c.x - ox] & 16 << (k ^ 1) != 0)


## r 자리에 "w"로 그려 둔 칸 두께의 벽을, 칸과 칸 사이의 얇은 벽으로 바꿔요. 벽이 있던 칸은 방이 돼요.
## 벽은 그 칸의 북쪽이나 서쪽 끝에 서고, 건물의 남쪽과 동쪽 끝에서만 바깥쪽 끝에 서요.
func thin_walls(r: Rect2i) -> void:
	var solid := {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if tile_at(Vector2i(x, y)) in ["w", "d", "o"]:
				solid[Vector2i(x, y)] = true
	for c: Vector2i in solid:
		var joins: Array = []                      # 위, 아래, 왼쪽, 오른쪽에 벽이 이어지는지
		for d in WorldMap.DIRS:
			joins.append(solid.has(c + d))
		var up := 1 if c.y == r.end.y - 1 else 0   # 가로 벽이 서는 쪽
		var side := 3 if c.x == r.end.x - 1 else 2 # 세로 벽이 서는 쪽
		var t := tile_at(c)
		if t != "w":
			var flat: bool = joins[2] or joins[3]
			if joins[0] and joins[1] or c.x == r.position.x or c.x == r.end.x - 1:
				flat = false
			if c.y == r.position.y or c.y == r.end.y - 1:
				flat = true
			var i := (c.y - oy) * S + c.x - ox
			edge[i] = edge[i] & 15 | 16 << (up if flat else side)
			set_tile(c, t)
			continue
		set_tile(c, "f")
		if int(joins[0]) + int(joins[1]) + int(joins[2]) + int(joins[3]) == 1:
			# 벽의 끝: 이어진 쪽으로 곧게
			bar(c, up if joins[2] or joins[3] else side, true)
			continue
		if joins[3] or joins[2] and side == 3:
			bar(c, up, true)
		if joins[1] or joins[0] and up == 1:
			bar(c, side, true)


func is_open(cell: Vector2i) -> bool:
	var t := tiles[(cell.y - oy) * S + cell.x - ox] if has(cell) else " "
	return OPEN.contains(t) or key.y < 0 and t == "f"          # 땅속의 맨바닥은 "f"예요


## 막은 골목 안이라 더 손대면 안 되는 칸인지
func sealed(cell: Vector2i) -> bool:
	return shut_hold and hold.has_point(cell)


func roof_of(cell: Vector2i) -> int:
	if not has(cell):
		return 0
	return roof[(cell.y - oy) * S + cell.x - ox]


func fill_rect(r: Rect2i, t: String) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tiles[(y - oy) * S + x - ox] = t


## 건물 한 채를 등록하고, 그 자리에 지붕 높이와 건물 번호를 적어요.
## st = 안에 계단이 있는지
func add_building(r: Rect2i, type: String, p_roof: int, st: bool = false) -> int:
	buildings.append({"x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y, "type": type, "roof": p_roof, "st": st})
	_stamp(buildings.size() - 1)
	return buildings.size() - 1


## 땅 위로 솟은 것이 있는 칸을 대각선마다 모아요. 칸이 바뀌면 busy_known을 꺼서 다시 모으게 해요
const TALL := "tRwdouFB^vklxJTWGPSDALK"
func find_busy() -> void:
	busy_known = true
	busy.resize(S * 2 - 1)
	var rows: Array[PackedInt32Array] = []
	rows.resize(S * 2 - 1)
	var masked := not venue.is_empty() and not venue_mask.is_empty()
	var odd := {}
	for c: Vector2i in things:
		if not IsoView.SCENES.has(things[c]["id"]):
			odd[(c.y & 63) * S + (c.x & 63)] = true
	for c: Vector2i in rails:
		odd[(c.y & 63) * S + (c.x & 63)] = true
	for x in S:                       # 한 대각선 안에서는 x가 커지는 차례로 그려요
		var i := x
		for y in S:
			var t := tiles[i]
			if roof[i] > 0 or TALL.contains(t) or paving[i] == PIER or odd.has(i) or (masked and venue_mask[i] > 0) or Homestead.BLANK.has(t):
				rows[x + y].append(x)
			i += S
	busy = rows


## 이 글자의 칸에 그릴 것이 있는지
static func tall(t: String) -> bool:
	return TALL.contains(t) or Homestead.BLANK.has(t)


func _stamp(index: int) -> void:
	var b: Dictionary = buildings[index]
	for y in range(b["y"], b["y"] + b["h"]):
		for x in range(b["x"], b["x"] + b["w"]):
			var i: int = (y - oy) * S + x - ox
			roof[i] = b["roof"]
			bid[i] = index + 1


## 속이 찬 건물(#, H)의 지붕 높이를 글자에서 다시 계산해요.
func stamp_solid() -> void:
	for i in S * S:
		if tiles[i] == "#":
			roof[i] = 1
		elif tiles[i] == "H":
			roof[i] = 3


## 안전 구역을 미리 찾아 둬요. world.gd의 _flood_zone과 같은 규칙이고, 다른 스레드에서 돌아서 화면이 안 끊겨요.
func find_zones() -> void:
	zoned = true
	var done := PackedByteArray()   # 1 = 훑은 칸
	done.resize(S * S)
	var step: Array[int] = [1, -1, S, -S]
	const SIDE: Array[int] = [3, 2, 1, 0]       # WorldMap.DIRS로 치면 몇 번째인지
	for start in S * S:
		if done[start] == 1 or not (WorldMap.GROUND.contains(tiles[start]) or tiles[start] == "d" and edge[start] > 15):
			continue
		var at := PackedInt32Array([start])
		var mine_at := {start: true}
		var walls := {}
		var trader := false
		var mine := false
		var open := false
		var spills := false
		var head := 0
		done[start] = 1
		while head < at.size() and not open:
			var i := at[head]
			head += 1
			var x := i & 63
			var y := i >> 6
			if ox + x <= 0 or oy + y == 0 or ox + x >= Region.TW - 1 or oy + y >= Region.TH - 1:
				open = true   # 지도 끝
				break
			for d in 4:
				if (d == 0 and x == S - 1) or (d == 1 and x == 0) or (d == 2 and y == S - 1) or (d == 3 and y == 0):
					spills = true
					continue
				var nb := i + step[d]
				if edge[i] & 1 << SIDE[d]:
					# 얇은 벽이나 닫힌 문짝
					for c: int in [i, nb]:
						if tiles[c] == "d" and edge[c] & 16 << (SIDE[d] if c == i else SIDE[d] ^ 1):
							walls[_cell(c)] = true
					continue
				if mine_at.has(nb):
					continue
				var t := tiles[nb]
				if WorldMap.GROUND.contains(t) or WorldMap.WEAVE.contains(t) or t == "d" and edge[nb] > 15:
					if done[nb] == 1 or at.size() >= WorldMap.ZONE_MAX_CELLS:
						open = true
						break
					done[nb] = 1
					mine_at[nb] = true
					at.append(nb)
				elif t == "T":
					trader = true
				elif t == "B":
					walls[_cell(nb)] = true
					mine = true
				elif t == "d":
					walls[_cell(nb)] = true
		if open:
			continue
		if spills:
			loose.append(_cell(start))
			continue
		var cells: Array[Vector2i] = []
		for i in at:
			if not WorldMap.WEAVE.contains(tiles[i]):
				cells.append(_cell(i))
		shut.append({"cells": cells, "walls": walls.keys(), "trader": trader, "mine": mine})


func _cell(i: int) -> Vector2i:
	return Vector2i(ox + (i & 63), oy + (i >> 6))


# ---------------------------------------------------------------- 만들기

static func generate(plan: Region, p_key: Vector2i) -> Sector:
	if p_key.y < 0:
		return Subway.build(plan, p_key)
	if Rig.slot_of(p_key) >= 0:
		return Rig.build(plan, p_key)      # 트레일러의 안쪽
	var s := Sector.new(p_key)
	var rng := RandomNumberGenerator.new()
	rng.seed = Region._hash(p_key.x * 7919 + plan.seed, p_key.y * 104729 - plan.seed)
	s.kind = plan.kind_at(p_key)
	s.town = plan.rank_at(p_key)
	s.tier = plan.tier_at(Vector2i(s.ox + 32, s.oy + 32))
	s.ash = plan.ash_at(p_key) if Era.traced() else 0
	s.drowned = int(plan.drowned.get(p_key, 0))
	s._terrain(plan)
	s.canal = plan.canals.get(p_key, {})
	var flow := Canals.mask(plan, p_key)
	s.flow = flow
	if plan.dense_at(p_key) == 0 or plan.places.get(p_key, "") in Canals.CROSS:
		Canals.fill(s, flow)
	Railway.grade(s, plan)
	Highway.grade(s, plan)
	if s.kind != Region.WILD and plan.ways.has(p_key):
		s.strip = plan.ways[p_key]["bits"]
	s.place = plan.places.get(p_key, "")
	s.theme = Themes.at(plan, p_key)
	s.street = Streets.at(plan, p_key)
	if s.kind != Region.WILD:
		s.village = plan.town_at(p_key).get("name", "")
	var core := plan.dense_at(p_key)
	var whole: bool = s.place != "" and Places.LIST[s.place]["how"] == "layout"
	var flags := plan.roads_at(p_key)
	if Park.inside(s.place):
		s.open = Park.open(plan, p_key)
		s.how = plan.park["cells"][p_key].duplicate()
		s.how["dir"] = plan.park["dir"]
	var cut := ~(int(Places.CUT.get(s.place, 0)) | s.open & 3)      # 대학병원 안쪽에는 구역을 가르는 도로가 없어요
	var traced := Era.traced()
	var site: String = plan.sites.get(p_key, "") if traced else ""
	var own := RandomNumberGenerator.new()      # 흔적은 난수를 따로 써서 건물 배치가 그대로예요
	own.seed = rng.seed ^ 0x5a5a5a
	if whole:
		s._roads(flags if s.kind == Region.WILD else (flags | 3) & cut)
		Places.lay(s, rng, s.place, plan)
		s.built = true
	elif s.kind == Region.WILD:
		s._roads(flags)
		if Shore.corner(plan, p_key) and not plan.ports.has(p_key):
			s.fill_rect(Rect2i(s.ox, s.oy, ROAD, ROAD), ".")
			s._paint.append([Rect2i(s.ox, s.oy, ROAD, ROAD), ASPHALT])
		if not flow.is_empty() and flags == 0 and not plan.lines.has(p_key) and not plan.is_wet(p_key) and not int(s.canal["way"]) in Canals.WAYS:
			Canals.footbridge(s, flow)
		if site == "haven":
			Traces.lay_haven(s, own, Traces.haven_plan(p_key))
			s.built = true
		elif site == "hovel":
			Lab.lay_hovel(s, own)
			s.built = true
		elif site == "refuge":
			Refuge.lay(s, own, Refuge.plan_at(p_key))
			s.built = true
		elif site in ["crossing", "span"]:
			Crossing.lay(s, own, plan)
			s.built = true
		elif site != "":
			Traces.lay(s, own, site, flags)
			s.built = true
		elif flags != 0 and not plan.lines.has(p_key) and not plan.ways.has(p_key) and rng.randf() < 0.28:
			s._roadside(rng, flags)
		if s.place == "" and site == "" and not plan.lines.has(p_key):
			Themes.welcome(s, plan, flags)
	elif core > 0:
		s._city(rng, plan.rank_at(p_key), core / 255.0)
		Canals.clear_decks(s, flow)
		s.built = true
	else:
		s._roads(flags | 3)
		if site.begins_with("fort_"):
			Traces.lay_fort(s, own, Traces.fort_plan(plan, p_key))
		elif site == "lair":
			Traces.lay_lair(s, own, Traces.lair_plan(plan, p_key))
		elif site == "village":
			Traces.lay_village(s, own, Traces.village_plan(plan, p_key))
		s.shut_hold = s.hold.has_area()
		s._town(rng)
		s.built = true
		if not flow.is_empty():
			Canals.bank(s, flow)
		if site == "" and s.ash == 0:
			Themes.lawn(s, own)
	s.stamp_solid()
	var busy := s.kind != Region.WILD or s.place == "military" or s.place.begins_with("mil_") and s.place != "mil_piers"
	s._crates(rng, 11 if busy else 2, 12 if busy else 1, 4)
	if core == 0 or whole:
		s._pave()
		s._lanes(flags if s.kind == Region.WILD else (flags | 3) & cut)
		if not s.street.is_empty() and s.kind != Region.WILD and not whole and s.ash == 0:
			Streets.hood(s, s.street)
	for one in s._paint:
		s._mark(one[0], one[1])
	if whole:
		s._shore_boat(rng)   # 세워 둘 차는 배치에 이미 들어 있어요
	else:
		s._park(rng, flags)
	if not plan.venues.has(p_key) and not plan.ports.has(p_key):
		Aftermath.streets(s, flags)
	if s.ash > 0:
		Ashes.finish(s)
	elif traced:
		Traces.sprinkle(s, own, site)
		if not site in ["refuge", "crossing", "span"] and (site == "" or not whole):
			own.seed = hash([p_key, plan.seed, "deaths"])
			Aftermath.deaths(s, own)
	Boating.furnish(s, plan)
	Railway.finish(s, plan)
	Highway.finish(s, plan)
	if s.ash == 0:
		Lawns.dress(s, s.lawns)
	s.find_busy()
	return s


## 이 칸만의 숫자
func salt_of(cell: Vector2i) -> int:
	return absi(hash([key, cell]))


# ---------------------------------------------------------------- 탈것

## off = 칸 가운데에서 비켜 세울 거리(칸). 긴 차는 앞뒤가 비어 있지 않으면 승용차로 바꾸고, 그것도 안 되면 안 세워요.
func _add_vehicle(rng: RandomNumberGenerator, type: String, cell: Vector2i, dir: float, wreck: float, off := Vector2.ZERO) -> void:
	if type == "any":
		type = _pick_car(rng)
	if not _room_for(type, cell, dir):
		if type == "trailer" or Vehicle.KINDS[type]["len"] <= 3.2 or not _room_for("car", cell, dir):
			return
		type = "car"
	var st: Dictionary = Vehicle.KINDS[type]
	var hp: float = st["hp"] * rng.randf_range(0.45, 1.0)
	# 10년이 지났으면 거의 다 녹슬었고, 첫날에는 거의 멀쩡해요. (난수는 늘 한 번만 뽑아요)
	var ground: bool = st["medium"] == "ground" and st["tank"] > 0.0
	var luck := rng.randf()
	if luck < (maxf(wreck, 0.8) if Era.id == "later" and ground else (wreck * 0.25 if Era.id == "first" else wreck)):
		hp = 0.0   # 망가진 채 버려진 것
	var rounds := int(Vehicle.GUNS[st["gun"]]["rounds"] * rng.randf_range(0.2, 1.0)) if st.has("gun") else 0
	vehicles.append({"id": "%d,%d,%d" % [key.x, key.y, vehicles.size()], "kind": type,
		"x": (cell.x + 0.5 + off.x) * 48.0, "y": (cell.y + 0.5 + off.y) * 48.0, "dir": dir,
		"fuel": st["tank"] * rng.randf_range(0.05, 0.6) * (0.2 if Era.id == "later" else 1.0), "hp": hp, "air": false, "tint": rng.randi_range(0, 11), "shells": rounds})


## 차가 서는 줄이 맨땅이고 옆 차와 겹치지 않는지
func _room_for(type: String, cell: Vector2i, dir: float) -> bool:
	var long: float = Vehicle.KINDS[type]["len"]
	var at := Vector2(cell) + Vector2(0.5, 0.5)
	var way := Vector2.from_angle(dir)
	if long > 1.8 and Vehicle.KINDS[type]["medium"] == "ground":
		var n := ceili(long)
		for i in n + 1:
			var c := Vector2i((at + way * long * 0.46 * (2.0 * i / n - 1.0)).floor())
			if not is_open(c) or roof_of(c) != 0:
				return false
	for v in vehicles:
		var to := Vector2(v["x"], v["y"]) / 48.0 - at
		var other: Dictionary = Vehicle.KINDS[v["kind"]]
		var turned := absf(way.dot(Vector2.from_angle(v["dir"])))      # 1 = 나란히, 0 = 직각
		var ahead := (long + lerpf(other["wide"], other["len"], turned)) * 0.5
		var beside := (float(Vehicle.KINDS[type]["wide"]) + lerpf(other["len"], other["wide"], turned)) * 0.5
		if absf(to.dot(way)) < ahead + 0.1 and absf(to.cross(way)) < beside + 0.1:
			return false
	return true


## 동네마다 흔한 차가 달라요 (숫자가 클수록 흔해요)
const CARS := {
	"home": {"car": 28, "compact": 16, "suv": 22, "pickup": 10, "van": 9, "sports": 4, "taxi": 2, "camper": 4, "scooter": 5},
	"shop": {"car": 24, "compact": 16, "suv": 14, "van": 14, "taxi": 12, "truck": 7, "pickup": 5, "sports": 4, "bus": 4, "scooter": 8, "police": 3, "ambulance": 2},
	"down": {"taxi": 30, "car": 20, "suv": 15, "van": 8, "sports": 7, "bus": 7, "compact": 6, "truck": 6, "police": 5, "ambulance": 3, "scooter": 5, "firetruck": 1},
	"work": {"truck": 30, "dump": 18, "pickup": 18, "van": 16, "car": 12, "compact": 4, "tractor": 2},
	"camp": {"pickup": 28, "suv": 18, "van": 18, "car": 14, "camper": 12, "truck": 6, "tractor": 4},
	"wild": {"car": 20, "suv": 16, "pickup": 16, "camper": 9, "tractor": 10, "truck": 9, "van": 7, "jeep": 4, "armytruck": 4, "motorcycle": 14, "sports": 2, "bus": 3, "dump": 4, "tank": 1, "apc": 1},
	"army": {"jeep": 40, "armytruck": 30, "apc": 14, "tank": 10, "spg": 6, "hauler": 5},
}
const CARS_AT := {Region.RES: "home", Region.START: "home", Region.COM: "shop", Region.DOWN: "down", Region.IND: "work", Region.SETTLE: "camp", Region.WILD: "wild"}


func _pick_car(rng: RandomNumberGenerator, from := "") -> String:
	var all: Dictionary = CARS[from if from != "" else CARS_AT[kind]]
	var more: Dictionary = street.get("cars", {}) if from == "" else {}      # 도시마다 많이 다니던 차
	var total := 0
	for id: String in all:
		total += all[id] * int(more.get(id, 1))
	var pick := rng.randi_range(1, total)
	for id: String in all:
		pick -= all[id] * int(more.get(id, 1))
		if pick <= 0:
			return id
	return "car"


func _vehicle_near(cell: Vector2i, dist: float) -> bool:
	for v in vehicles:
		if Vector2(v["x"] / 48.0 - cell.x, v["y"] / 48.0 - cell.y).length() < dist:
			return true
	return false


## 길가에 세워진 차와 자전거, 물가의 보트, 야외 도로에 버려진 차와 간이 비행장
func _park(rng: RandomNumberGenerator, flags: int) -> void:
	if kind != Region.WILD:
		if kind == Region.START and start_cell.x >= 0:
			# 시작 광장에는 자전거와 자동차가 한 대씩 있어요.
			_add_vehicle(rng, "bicycle", start_cell + Vector2i(3, 0), 0.0, 0.0)
			_add_vehicle(rng, "car", start_cell + Vector2i(-3, 2), PI * 0.5, 0.0)
		var want: int = {Region.RES: 3, Region.COM: 5, Region.DOWN: 6, Region.IND: 3, Region.SETTLE: 3, Region.START: 2}[kind]
		want = roundi(want * float(street.get("jam", 1.0)))
		var tries := 0
		while want > 0 and tries < 200:
			tries += 1
			var lx := rng.randi_range(0, S - 1)
			var ly := rng.randi_range(0, S - 1)
			var i := ly * S + lx
			if tiles[i] != "." or roof[i] != 0 or hold.has_point(Vector2i(ox + lx, oy + ly)) or paving[i] in [WALK, STALL, ZEBRA_X, ZEBRA_Y]:
				continue
			var cell := Vector2i(ox + lx, oy + ly)
			if _vehicle_near(cell, 4.0) or (start_cell.x >= 0 and Vector2(cell - start_cell).length() < 6.0):
				continue
			var roll := rng.randf()
			var type := "any"
			if roll > (0.3 if street.has("bikes") else (0.6 if kind == Region.RES else 0.72)):
				type = "bicycle" if roll < 0.9 else "motorcycle"
			var wide := AVENUE if paving[S * 20 + AVENUE] == WALK else ROAD
			var dir := PI * 0.5 if lx < wide else (0.0 if ly < wide else (PI * 0.5 if rng.randf() < 0.5 else 0.0))
			_add_vehicle(rng, type, cell, dir, 0.3 if type != "bicycle" else 0.0)
			want -= 1
	elif flags != 0:
		var by_west := (flags & 1) != 0
		var road_cell := Vector2i(ox + 1, oy + rng.randi_range(8, S - 8)) if by_west else Vector2i(ox + rng.randi_range(8, S - 8), oy + 1)
		var along := PI * 0.5 if by_west else 0.0
		var r := rng.randf()
		if r < 0.012 and tile_at(road_cell) == ".":
			_add_vehicle(rng, "plane", road_cell, along, 0.0)   # 도로를 활주로로 쓰는 간이 비행장
		elif r < 0.13 and tile_at(road_cell) == ".":
			_add_vehicle(rng, "any", road_cell, along, 0.4)
	_shore_boat(rng)
	_precinct()
	_trailers()


## 동네의 경찰서와 소방서 앞에는 순찰차와 소방차가 서 있어요. 난수를 따로 써요
func _precinct() -> void:
	if not place in ["police", "fire"]:
		return
	var own := RandomNumberGenerator.new()
	own.seed = hash([key, "precinct"])
	var kinds: Array = ["police", "police", "police", "police"] if place == "police" else ["firetruck", "firetruck", "ambulance"]
	for b in buildings:
		if b["type"] != Places.LIST[place]["type"]:
			continue
		var r := Buildings.rect_of(b)
		var spots: Array = []            # 길가에 나란히. 화면에서 보이는 남쪽과 동쪽 벽 앞이 먼저예요
		for off in range(2, 6):
			for x in range(r.position.x - 1, r.end.x + 2):
				spots.append([off, Vector2i(x, r.end.y + off - 1), 0.0])
				spots.append([off + 5, Vector2i(x, r.position.y - off), 0.0])
			for y in range(r.position.y - 1, r.end.y + 2):
				spots.append([off, Vector2i(r.end.x + off - 1, y), PI * 0.5])
				spots.append([off + 5, Vector2i(r.position.x - off, y), PI * 0.5])
		spots.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		for e: Array in spots:
			if kinds.is_empty():
				return
			var c: Vector2i = e[1]
			if not has(c - Vector2i(3, 3)) or not has(c + Vector2i(3, 3)) or tile_at(c) != "." or _vehicle_near(c, 5.4 if place == "fire" else 3.8) or not _room_for(kinds[0], c, e[2]):
				continue
			_add_vehicle(own, kinds.pop_front(), c, e[2] + (PI if own.randf() < 0.5 else 0.0), 0.12)
		return


## 가끔 짐차 뒤에 트레일러가 서 있어요. 난수를 따로 써서 다른 것들의 자리는 그대로예요
func _trailers() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = hash([key, "trailer"])
	for v in vehicles.duplicate():
		if v["kind"] in ["pickup", "suv", "van", "truck"] and own.randf() < 0.22:
			var back := Vector2(v["x"], v["y"]) / 48.0 - Vector2.from_angle(v["dir"]) * (float(Vehicle.KINDS[v["kind"]]["len"]) * 0.5 + 1.75)
			_add_vehicle(own, "trailer", Vector2i(back.floor()), v["dir"], 0.0)
			return


func _shore_boat(rng: RandomNumberGenerator) -> void:
	# 물가의 보트: 모래와 맞닿은 물 위에 떠 있어요.
	var shore: Array[Vector2i] = []
	for ly in range(2, S - 2, 3):
		for lx in range(2, S - 2, 3):
			if tiles[ly * S + lx] == "~" and (tiles[ly * S + lx - 1] == ":" or tiles[ly * S + lx + 1] == ":" or tiles[(ly - 1) * S + lx] == ":" or tiles[(ly + 1) * S + lx] == ":"):
				shore.append(Vector2i(ox + lx, oy + ly))
	if not shore.is_empty() and rng.randf() < (0.7 if kind != Region.WILD else 0.3):
		_add_vehicle(rng, "boat", shore[rng.randi_range(0, shore.size() - 1)], rng.randf() * TAU, 0.1)


func _terrain(plan: Region) -> void:
	var segs := plan.segments_near(Rect2(ox, oy, S, S))
	var wet := plan.is_wet(key)
	var urban := kind != Region.WILD
	var base := "." if urban else ","
	var crags := {} if urban else _outcrops(plan)
	for by in 16:
		for bx in 16:
			var dens := 0
			var rock := 0
			if not urban:
				dens = plan.tree_density(ox + bx * 4 + 2, oy + by * 4 + 2)
				rock = plan.rockiness(ox + bx * 4 + 2, oy + by * 4 + 2)
			for ly in range(by * 4, by * 4 + 4):
				for lx in range(bx * 4, bx * 4 + 4):
					var t := base
					if wet:
						var level := plan.water_at(ox + lx, oy + ly, segs)
						if level == 2:
							t = "~"
						elif level == 1:
							t = ":"
					if t == ",":
						var hh := Region._hash(ox + lx, oy + ly) & 255
						if crags.has(ly * S + lx):
							t = "R"
						elif hh >= rock and hh < rock + dens:
							t = "t"
					tiles[ly * S + lx] = t


## 바위는 들판에 고르게 흩어지지 않고, 땅속 바위가 드러난 자리마다 한 무리씩 솟아 있어요.
## 큰 무리 둘레에는 굴러떨어진 돌이 몇 개 있고, 동네 가까이에서는 치워져서 드물어요. 구역의 경계를 넘어 이어져요.
func _outcrops(plan: Region) -> Dictionary:
	var out := {}
	const G := 16
	for gy in range(oy / G - 2, oy / G + S / G + 2):
		for gx in range(ox / G - 2, ox / G + S / G + 2):
			var a := Region._hash(gx * 7 + 3, gy * 11 + 5)
			var b := Region._hash(gx * 13 + 1, gy * 5 + 9)
			var mid := Vector2(gx * G + 3 + a % 11, gy * G + 3 + (a >> 8) % 11)
			var rock := plan.rockiness(int(mid.x), int(mid.y)) * _far_from_town(plan, mid)
			if (a >> 16) % 256 >= rock * 7.0:
				continue
			var big := (1.1 + (b % 100) / 100.0 * 2.6) * (0.6 + rock / 60.0)
			var thin := 1.0 + ((b >> 8) % 100) / 90.0
			var along := Vector2.from_angle(0.7 + 0.6 * sin(gx * 0.21 + gy * 0.13))      # 이웃한 무리끼리는 비슷한 쪽으로 누워요
			var far := ceili(big * thin * 1.9)
			for y in range(maxi(int(mid.y) - far, oy), mini(int(mid.y) + far + 1, oy + S)):
				for x in range(maxi(int(mid.x) - far, ox), mini(int(mid.x) + far + 1, ox + S)):
					var to := Vector2(x, y) - mid
					var d := Vector2(to.dot(along) / (big * thin), to.dot(along.orthogonal()) / big).length()
					var r := Region._hash(x * 3 + 1, y * 3 + 2) % 100
					if d < 0.75 + r * 0.004 or (d < 1.9 and r < 6):
						out[(y - oy) * S + x - ox] = true
	return out


## 동네와 맞닿은 데서 0, 마흔 칸 넘게 떨어지면 1
func _far_from_town(plan: Region, at: Vector2) -> float:
	var here := Vector2i((at / S).floor())
	var near := 40.0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := here + Vector2i(dx, dy)
			if plan.kind_at(k) != Region.WILD:
				near = minf(near, at.distance_to(at.clamp(Vector2(k * S), Vector2(k * S + Vector2i(S, S)))))
	return near / 40.0


## 구역의 서쪽 변(1)과 북쪽 변(2)을 따라 도로를 깔아요. 물 위에서는 다리가 돼요.
func _roads(flags: int) -> void:
	_strips(flags, ROAD)


## 물에 잠기는 변은 뭍인 데까지만 깔아요 (shore.gd)
func _strips(flags: int, wide: int) -> void:
	for bit: int in [1, 2]:
		var r := Rect2i(ox, oy, wide, S) if bit == 1 else Rect2i(ox, oy, S, wide)
		if drowned & bit != 0:
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var i := (y - oy) * S + x - ox
					if not tiles[i] in ["~", ":"]:
						tiles[i] = "."
		elif flags & bit != 0:
			fill_rect(r, ".")


## 야외 도로변의 외딴 건물: 농가, 길가 가게, 헛간
func _roadside(rng: RandomNumberGenerator, flags: int) -> void:
	var bw := rng.randi_range(7, 11)
	var bh := rng.randi_range(6, 10)
	var by_west := (flags & 1) != 0 and ((flags & 2) == 0 or rng.randf() < 0.5)
	var r := Rect2i(ox + ROAD + 2, oy + rng.randi_range(8, S - bh - 8), bw, bh)
	if not by_west:
		r = Rect2i(ox + rng.randi_range(8, S - bw - 8), oy + ROAD + 2, bw, bh)
	var lot := r.grow(2)
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			if "~:".contains(tile_at(Vector2i(x, y))):
				return
	fill_rect(lot, ".")
	built = true
	var types: Array[String] = ["house", "house", "shop", "warehouse"]
	Buildings.build(self, rng, r, types[rng.randi_range(0, types.size() - 1)], 0)


func _town(rng: RandomNumberGenerator) -> void:
	var way: int = canal.get("way", 0)
	var xs := _cuts(rng, way & (Canals.U | Canals.D) != 0)
	var ys := _cuts(rng, way & (Canals.L | Canals.R) != 0)
	var beside: Array[Vector2i] = [Vector2i(4, 10), Vector2i(15, 9), Vector2i(40, 11), Vector2i(52, 11)]
	if strip & (Highway.N | Highway.SO):
		xs = beside
	if strip & (Highway.E | Highway.W):
		ys = beside
	var blocks: Array[Rect2i] = []
	for bx: Vector2i in xs:
		for by: Vector2i in ys:
			var b := Rect2i(ox + bx.x, oy + by.x, bx.y, by.y)
			for part in _beside(b):
				if _all_paved(part):
					blocks.append(part)
	if strip != 0:
		blocks = Highway.spare(self, blocks)
	var special := kind == Region.START or kind == Region.SETTLE
	if special:
		var mid := Vector2(ox + 32, oy + 32)
		blocks.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
			return Vector2(a.get_center()).distance_squared_to(mid) < Vector2(b.get_center()).distance_squared_to(mid))
	var d: Dictionary = DISTRICTS[Region.RES if special else kind]
	if Places.DISTRICTS.has(place):
		d = Places.DISTRICTS[place]
	elif town == 0 and kind == Region.COM:
		d = VILLAGE
		if Villages.LIST.has(village):
			d = d.duplicate()
			d["types"] = Villages.LIST[village]["shops"]
	# 경찰서 같은 건물은 가장 넓은 구획에 서요.
	var main_block := -1
	if place != "" and Places.LIST[place]["how"] == "feature":
		for i in blocks.size():
			if main_block < 0 or blocks[i].get_area() > blocks[main_block].get_area():
				main_block = i
	for i in blocks.size():
		if kind == Region.START and i == 0:
			start_cell = blocks[i].get_center()   # 빈 광장: 여기서 시작해요
			_paint.append([blocks[i], WALK])
		elif special and i == (1 if kind == Region.START else 0):
			_make_settlement(blocks[i])
		elif i == main_block:
			Buildings.build(self, rng, blocks[i], Places.LIST[place]["type"], 0)
		elif (special or kind == Region.RES) and not Places.DISTRICTS.has(place):
			_home_lot(rng, blocks[i], d)
		else:
			_fill_block(rng, blocks[i], d)


# ---------------------------------------------------------------- 도심: 넓은 대로, 넓은 인도, 벽을 맞댄 건물들

## grade = 도시 등급, core = 한가운데일수록 1에 가까워요
func _city(rng: RandomNumberGenerator, grade: int, core: float) -> void:
	var d: Dictionary = CITY[["", "mid_", "big_", "metro_"][grade] + {Region.DOWN: "down", Region.COM: "com", Region.RES: "res"}.get(kind, "com")]
	if Places.DISTRICTS.has(place):
		d = Places.DISTRICTS[place].duplicate()
		if not d.has("low"):
			d["low"] = [2, 4 + grade]
		d["alley"] = 0.35
		if place == "flats":
			d["low"] = [4, 7]
	d = d.duplicate()
	if not Places.DISTRICTS.has(place):
		Themes.city(self, d)
	if kind == Region.DOWN:
		# 한가운데로 갈수록 높아져요.
		var up := clampf((core - 0.55) / 0.4, 0.0, 1.0)
		d["tall"] = [d["tall"][0], int(lerpf(d["tall"][0] + 3, d["tall"][1], up))]
	# 대로를 뺀 포장된 땅은 모두 인도예요.
	for ly in S:
		for lx in S:
			if lx >= AVENUE and ly >= AVENUE and tiles[ly * S + lx] == ".":
				paving[ly * S + lx] = WALK
	_strips(3, AVENUE)
	var gap: int = street.get("gap", 3)
	var way: int = canal.get("way", 0)
	if street.get("inner", "") in ["water", "brook"]:
		gap = 5
	var xs := _spans(rng, street.has("inner"), gap)
	var ys := _spans(rng)
	if strip & (Highway.N | Highway.SO):
		xs = [Vector2i(8, 16), Vector2i(40, 20)]
	if strip & (Highway.E | Highway.W):
		ys = [Vector2i(8, 16), Vector2i(40, 20)]
	if way & (Canals.U | Canals.D):
		xs = _quays()
	if way & (Canals.L | Canals.R):
		ys = _quays()
	elif strip == 0 and xs.size() == 1 and ys.size() == 1:
		ys = [Vector2i(8, 24), Vector2i(37, 25)]
	if int(street.get("blocks", 2)) == 3 and place == "" and way == 0 and strip == 0:
		ys = [Vector2i(8, 14), Vector2i(27, 15), Vector2i(47, 15)]      # 짧고 긴 구획들
	Streets.lines(self, street, xs, ys)
	var blocks: Array[Rect2i] = []
	for bx in xs:
		for by in ys:
			blocks.append(Rect2i(ox + bx.x, oy + by.x, bx.y, by.y))
	if strip != 0:
		blocks = Highway.spare(self, blocks)
	var feature: bool = place != "" and Places.LIST[place]["how"] == "feature"
	for b in blocks:
		if not _all_paved(b):
			_green(rng, b)      # 물가의 공원
			continue
		if feature:
			feature = false
			if Places.LIST[place].get("wide", false):
				_landmark(rng, b, d, Places.LIST[place]["type"])
			else:
				_lots(rng, b, d, Places.LIST[place]["type"])
			continue
		var roll := rng.randf()
		if roll < 0.06:
			_green(rng, b)
		elif roll < 0.09 and grade < 3:
			_parking(rng, b)
		else:
			_lots(rng, b, d, "")
	var own := RandomNumberGenerator.new()
	own.seed = hash([key, "dress"])
	if theme != "":
		Themes.dress(self, own, xs, ys)
	if not street.is_empty():
		Streets.furnish(self, street, own, xs, ys)
	_street_things(rng, grade)


## 가운데로 물길과 양쪽 물가의 길이 지나는 구획
func _quays() -> Array[Vector2i]:
	var gap: int = int(canal["wide"]) + 4
	var c := int(Canals.MID) - gap / 2 - 1
	return [Vector2i(8, c - 8), Vector2i(c + gap + 2, S - 4 - c - gap)]


## 구획의 (시작, 길이). 가운데에 길이 하나 나거나, 길게 통째로
func _spans(rng: RandomNumberGenerator, split := false, gap := 3) -> Array[Vector2i]:
	if rng.randf() < 0.28 and not split:
		return [Vector2i(8, S - 10)]
	var c := rng.randi_range(31, 37) - (gap - 3) / 2       # 안쪽 길의 첫 칸 (양옆 인도 1칸씩)
	return [Vector2i(8, c - 9), Vector2i(c + gap + 1, S - 3 - c - gap)]


## 구획 하나를 벽을 맞댄 건물들로 채워요. first = 가장 먼저 지을 특별한 건물 (없으면 빈 글자)
## 구획 한쪽을 크게 차지하는 건물 (백화점, 큰 호텔)
func _landmark(rng: RandomNumberGenerator, b: Rect2i, d: Dictionary, type: String) -> void:
	var r := Rect2i(b.position, Vector2i(mini(b.size.x, 24), mini(b.size.y, 20)))
	# 옆에 남은 땅은 보통 건물들이 서고, 너무 좁으면 광장으로 남겨 둬요.
	fill_rect(r, "#")
	var side := Rect2i(r.end.x + 2, b.position.y, b.end.x - r.end.x - 2, b.size.y)
	var below := Rect2i(b.position.x, r.end.y + 2, r.size.x, b.end.y - r.end.y - 2)
	for rest: Rect2i in [side, below]:
		if mini(rest.size.x, rest.size.y) >= 6:
			_lots(rng, rest, d, "")
	Buildings.build(self, rng, r, type, 0)


func _lots(rng: RandomNumberGenerator, b: Rect2i, d: Dictionary, first: String) -> void:
	var lots: Array[Rect2i] = []
	_cut_lots(rng, b, d.get("alley", 0.3), lots)
	# 아직 안 지은 이웃 자리로 문이 나지 않게 먼저 막아 둬요.
	for r in lots:
		fill_rect(r, "#")
	if first != "":
		lots.sort_custom(func(p: Rect2i, q: Rect2i) -> bool: return p.get_area() > q.get_area())
	for i in lots.size():
		if i == 0 and first != "":
			Buildings.build(self, rng, lots[i], first, 0)
		else:
			_raise(rng, lots[i], d)


func _cut_lots(rng: RandomNumberGenerator, r: Rect2i, alley: float, out: Array[Rect2i]) -> void:
	var along_x := r.size.x >= r.size.y
	var length := maxi(r.size.x, r.size.y)
	if length <= rng.randi_range(13, 17):
		out.append(r)
		return
	var gap := 0 if rng.randf() >= alley else (1 if rng.randf() < 0.55 else 2)
	# 짧은 쪽은 반으로 나눠서 모든 건물이 길에 닿게 해요.
	var cut := length / 2 + rng.randi_range(-2, 2) if length < 30 else rng.randi_range(10, 15)
	if along_x:
		_cut_lots(rng, Rect2i(r.position, Vector2i(cut, r.size.y)), alley, out)
		_cut_lots(rng, Rect2i(r.position + Vector2i(cut + gap, 0), Vector2i(length - cut - gap, r.size.y)), alley, out)
	else:
		_cut_lots(rng, Rect2i(r.position, Vector2i(r.size.x, cut)), alley, out)
		_cut_lots(rng, Rect2i(r.position + Vector2i(0, cut + gap), Vector2i(r.size.x, length - cut - gap)), alley, out)


## 도심의 작은 공원: 가운데로 산책로가 나고 나무와 벤치가 있어요.
func _green(rng: RandomNumberGenerator, b: Rect2i) -> void:
	var mid := b.get_center()
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			var cell := Vector2i(x, y)
			if tile_at(cell) != ".":
				continue
			if absi(x - mid.x) <= 1 or absi(y - mid.y) <= 1:
				if (absi(x - mid.x) == 1 and y % 6 == 0) or (absi(y - mid.y) == 1 and x % 6 == 0):
					set_tile(cell, "x")
				continue
			set_tile(cell, "t" if rng.randf() < 0.12 else ",")


## 주차장: 두 줄씩 칸을 그리고 차를 세워요.
func _parking(rng: RandomNumberGenerator, b: Rect2i) -> void:
	_paint.append([b, ASPHALT])
	var y := b.position.y + 1
	# 한 자리는 가로 두 칸, 세로 세 칸. 선은 짝수 칸마다 그려요 (iso_view.gd)
	var x0 := b.position.x + 1 + (b.position.x + 1 & 1)
	var n := (b.end.x - 1 - x0) / 2
	while y + 3 < b.end.y and n > 0:
		_paint.append([Rect2i(x0, y, n * 2, 3), STALL])
		for i in n:
			if rng.randf() < 0.3:
				_add_vehicle(rng, "any", Vector2i(x0 + i * 2, y + 1), PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5, 0.35, Vector2(0.5, 0.0))
		y += 6


## 대로 옆 인도의 차도 쪽 줄에 가로등, 가로수, 벤치 같은 것들을 놓아요.
func _street_things(rng: RandomNumberGenerator, grade: int) -> void:
	var step: int = street.get("step", 5 if grade >= 2 else 6)
	var many: float = street.get("many", 0.1)
	for i in range(AVENUE + 3, S - 3):
		for at: Vector2i in [Vector2i(AVENUE, i), Vector2i(i, AVENUE), Vector2i(S - 1, i), Vector2i(i, S - 1)]:
			var j := at.y * S + at.x
			if tiles[j] != "." and tiles[j] != "," or paving[j] != WALK or things.has(at + Vector2i(ox, oy)):
				continue
			# 길모퉁이와 안쪽 길 앞은 비워 둬요.
			var side := Vector2i(0, 1) if at.y == i else Vector2i(1, 0)
			if paving[(at.y - side.y) * S + at.x - side.x] != WALK or paving[(at.y + side.y) * S + at.x + side.x] != WALK:
				continue
			if i % (step * 2) == 0:
				tiles[j] = "l"
			elif i % (step * 2) == step:
				tiles[j] = "k"
			elif rng.randf() < many:
				tiles[j] = "x"


func _mark(r: Rect2i, what: int) -> void:
	for y in range(maxi(r.position.y, oy), mini(r.end.y, oy + S)):
		for x in range(maxi(r.position.x, ox), mini(r.end.x, ox + S)):
			var i := (y - oy) * S + x - ox
			if tiles[i] == "." or tiles[i] == "J" and (what == ASH or what == WALK and things.get(Vector2i(x, y), {}).get("under", "") == "."):
				paving[i] = what


## 보통 도로(폭 3)의 중앙선과 횡단보도
func _lanes(flags: int) -> void:
	if kind != Region.WILD and street.get("ave", "") in ["bare", "dirt"]:
		return                         # 돌길과 흙길에는 선이 없어요
	if flags & 1:
		_mark(Rect2i(ox, oy, ROAD, S), ASPHALT)
		_mark(Rect2i(ox + 1, oy + ROAD + 1, 1, S - ROAD - 1), YELLOW_Y)
	if flags & 2:
		_mark(Rect2i(ox, oy, S, ROAD), ASPHALT)
		_mark(Rect2i(ox + ROAD + 1, oy + 1, S - ROAD - 1, 1), YELLOW_X)
	if flags & 3 == 3 and kind != Region.WILD:
		_mark(Rect2i(ox, oy + ROAD, ROAD, 1), ZEBRA_Y)
		_mark(Rect2i(ox + ROAD, oy, 1, ROAD), ZEBRA_X)


## 구역 안쪽을 구획으로 자른 결과: (시작 칸, 길이) 목록
## flow = 물길이 이쪽으로 지나요. 물가의 산책길까지 비워 둬요
func _cuts(rng: RandomNumberGenerator, flow := false) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var pos := ROAD + 1
	if flow:
		for e: Vector2i in [Vector2i(ROAD + 1, 13), Vector2i(ROAD + 1 + 14, 12), Vector2i(39, 11), Vector2i(51, 11)]:
			out.append(e)
		return out
	while pos + 5 <= S - 1:
		var size := mini(rng.randi_range(9, 15), S - 1 - pos)
		if size < 5:
			break
		out.append(Vector2i(pos, size))
		pos += size + ALLEY
	return out


## 막은 골목과 겹치는 구획은 겹치지 않는 조각들로 잘라요
func _beside(b: Rect2i) -> Array[Rect2i]:
	var h := hold.grow(1)
	if not hold.has_area() or not b.intersects(h):
		return [b]
	var out: Array[Rect2i] = []
	var top := maxi(b.position.y, h.position.y)
	var low := mini(b.end.y, h.end.y)
	for r: Rect2i in [Rect2i(b.position.x, b.position.y, b.size.x, top - b.position.y), Rect2i(b.position.x, low, b.size.x, b.end.y - low),
			Rect2i(b.position.x, top, h.position.x - b.position.x, low - top), Rect2i(h.end.x, top, b.end.x - h.end.x, low - top)]:
		if mini(r.size.x, r.size.y) >= 5:
			out.append(r)
		elif r.has_area() and mini(r.size.x, r.size.y) >= 2 and _all_paved(r):
			fill_rect(r, ",")      # 집 짓기에 좁은 자투리땅
	return out


func _all_paved(b: Rect2i) -> bool:
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			if tiles[(y - oy) * S + x - ox] != ".":
				return false
	return true


func _fill_block(rng: RandomNumberGenerator, b: Rect2i, d: Dictionary) -> void:
	var roll := rng.randf()
	if roll < d["yard"]:
		_make_yard(rng, b)
	elif roll < d["yard"] + d["park"]:
		# 공원: 풀밭에 나무가 드문드문
		for y in range(b.position.y, b.end.y):
			for x in range(b.position.x, b.end.x):
				set_tile(Vector2i(x, y), "t" if rng.randf() < 0.1 else ",")
	elif roll < d["yard"] + d["park"] + d["empty"]:
		if (kind == Region.DOWN or kind == Region.IND) and rng.randf() < 0.1:
			# 헬기장: 빈터 한가운데에 헬기가 서 있어요.
			_add_vehicle(rng, "helicopter", b.get_center(), rng.randf() * TAU, 0.15)
		elif rng.randf() < 0.5:
			fill_rect(b, ",")   # 풀이 자란 빈터
		else:
			_parking(rng, b)
	elif kind == Region.IND and mini(b.size.x, b.size.y) >= 9 and rng.randf() < 0.55:
		# 공장 한 채와 굴뚝. 구획을 통째로 써요
		Buildings.build(self, rng, b.grow_side(SIDE_RIGHT, -3), Plants.SMALL[rng.randi_range(0, 7)] if b.get_area() >= 200 else "factory", 1)
		fill_rect(Rect2i(b.end.x - 2, b.position.y + rng.randi_range(1, b.size.y - 4), 2, 2), "H")
	elif d.get("whole", false):
		_raise(rng, b, d)
	else:
		_split(rng, b, 0, d)


## 단독 주택 한 채: 잔디밭 가운데에 집, 옆으로 차 대는 길, 뒷마당 울타리와 나무
func _home_lot(rng: RandomNumberGenerator, b: Rect2i, d: Dictionary) -> void:
	if mini(b.size.x, b.size.y) < 9 or rng.randf() < 0.16:
		_fill_block(rng, b, d)
		return
	fill_rect(b, ",")
	var fenced := rng.randf() < 0.4
	if fenced:
		_fence(b)
	var size := Vector2i(mini(b.size.x - 4, rng.randi_range(8, 11)), mini(b.size.y - 3, rng.randi_range(7, 10)))
	var left := rng.randf() < 0.5    # 차 대는 길이 왼쪽인지
	var home := Rect2i(Vector2i(b.end.x - size.x - 1 if left else b.position.x + 1, b.position.y + rng.randi_range(1, b.size.y - size.y - 1)), size)
	if fenced:
		home.position.x = clampi(home.position.x + (-1 if left else 1), b.position.x + 2, b.end.x - size.x - 2)
		home.position.y = clampi(home.position.y, b.position.y + 2, b.end.y - size.y - 2)
	var drive := Rect2i(b.position.x if left else b.end.x - 2, home.position.y + 1, 2, b.end.y - home.position.y - 1)
	if fenced:
		drive.position.x += 1 if left else -1
	fill_rect(drive, ".")
	Buildings.build(self, rng, home, "house", 0)
	lawns.append([b, home, drive, fenced])
	if rng.randf() < 0.3 and drive.size.y >= 4:
		_add_vehicle(rng, "any", drive.position + Vector2i(0, drive.size.y / 2), PI * 0.5, 0.35, Vector2(0.5, 0.0))
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			if tiles[(y - oy) * S + x - ox] == "," and rng.randf() < 0.07 and not home.grow(1).has_point(Vector2i(x, y)):
				set_tile(Vector2i(x, y), "t")


## 구획을 골목(1~2칸)으로 쪼개서 건물 여러 채로 만들어요. 좁은 골목은 옥상끼리 널빤지를 걸치기 좋아요.
func _split(rng: RandomNumberGenerator, r: Rect2i, depth: int, d: Dictionary) -> void:
	var along_x := r.size.x >= r.size.y
	var length := r.size.x if along_x else r.size.y
	if depth < 2 and length >= 14 and rng.randf() < 0.9:
		var alley := rng.randi_range(1, 2)
		var cut := rng.randi_range(6, length - 6 - alley)
		if along_x:
			_split(rng, Rect2i(r.position.x, r.position.y, cut, r.size.y), depth + 1, d)
			_split(rng, Rect2i(r.position.x + cut + alley, r.position.y, r.size.x - cut - alley, r.size.y), depth + 1, d)
		else:
			_split(rng, Rect2i(r.position.x, r.position.y, r.size.x, cut), depth + 1, d)
			_split(rng, Rect2i(r.position.x, r.position.y + cut + alley, r.size.x, r.size.y - cut - alley), depth + 1, d)
		return
	if rng.randf() < 0.07:
		return   # 건물 사이 빈터
	# 건물을 구획 가장자리에서 가끔 한 칸 들여 지어서 모양이 단조롭지 않게 해요.
	if r.size.x >= 6 and rng.randf() < 0.3:
		r = r.grow_side(SIDE_LEFT if rng.randf() < 0.5 else SIDE_RIGHT, -1)
	if r.size.y >= 6 and rng.randf() < 0.3:
		r = r.grow_side(SIDE_TOP if rng.randf() < 0.5 else SIDE_BOTTOM, -1)
	# 너무 작은 건 속이 찬 창고로 두고, 나머지는 안에 들어갈 수 있는 건물로 지어요.
	if r.size.x < 4 or r.size.y < 4:
		fill_rect(r, "#")
		return
	_raise(rng, r, d)


## 이 자리에 동네에 맞는 건물 한 채를 지어요.
func _raise(rng: RandomNumberGenerator, r: Rect2i, d: Dictionary) -> void:
	var high: bool = d["high"] > 0.0 and rng.randf() < d["high"] + tier * 0.1
	var types: Array = d["types"]
	var type: String = types[rng.randi_range(0, types.size() - 1)]
	if r.size.x < 5 or r.size.y < 5:
		return        # 너무 좁으면 속이 찬 건물로 남겨 둬요
	if type.begins_with("apt") and mini(r.size.x, r.size.y) < 9:
		type = "office" if high else "shop"   # 아파트를 지을 만큼 넓지 않아요
	var floors := rng.randi_range(d["tall"][0], d["tall"][1]) if high else 0
	if floors == 0 and d.has("low"):
		floors = rng.randi_range(d["low"][0], d["low"][1])
	# 편의점이나 정비소는 도심에서도 낮아요.
	floors = mini(floors, Buildings.TYPES[type].get("most", 99))
	Buildings.build(self, rng, r, type, floors)


## 울타리로 둘러싸인 마당. 틈이 한두 군데 있어서, 막으면 내 거점이 돼요.
func _make_yard(rng: RandomNumberGenerator, b: Rect2i) -> void:
	_fence(b)
	for i in rng.randi_range(1, 2):
		if rng.randf() < 0.5:
			var x := rng.randi_range(b.position.x + 1, b.end.x - 2)
			set_tile(Vector2i(x, b.position.y if rng.randf() < 0.5 else b.end.y - 1), ".")
		else:
			var y := rng.randi_range(b.position.y + 1, b.end.y - 2)
			set_tile(Vector2i(b.position.x if rng.randf() < 0.5 else b.end.x - 1, y), ".")
	# 마당 구석의 작은 창고
	if b.size.x >= 7 and b.size.y >= 7 and rng.randf() < 0.6:
		fill_rect(Rect2i(b.position.x + 2, b.position.y + 2, 2, 2), "#")


## 생존자 거점: 틈 없는 울타리 안에 상인이 있어요. 넘어서 들어가요.
func _make_settlement(b: Rect2i) -> void:
	var r := Rect2i(b.position, Vector2i(mini(b.size.x, 7), mini(b.size.y, 6)))
	r.position += (b.size - r.size) / 2
	_fence(r)
	var cell := r.position + Vector2i(1, 1)
	set_tile(cell, "T")
	traders.append(cell)


func _fence(r: Rect2i) -> void:
	for x in range(r.position.x, r.end.x):
		set_tile(Vector2i(x, r.position.y), "F")
		set_tile(Vector2i(x, r.end.y - 1), "F")
	for y in range(r.position.y, r.end.y):
		set_tile(Vector2i(r.position.x, y), "F")
		set_tile(Vector2i(r.end.x - 1, y), "F")


# ---------------------------------------------------------------- 상자

func _crates(rng: RandomNumberGenerator, n_ground: int, n_roof: int, n_high: int) -> void:
	var ground: Array[Vector2i] = []
	var roofs: Array[Vector2i] = []
	var highs: Array[Vector2i] = []
	for ly in h:
		for lx in w:
			var cell := Vector2i(ox + lx, oy + ly)
			var top := roof[ly * S + lx]
			if top > 0:
				if _roof_open(ly * S + lx, cell):
					(roofs if grade(top) == 1 else highs).append(cell)
			elif OPEN.contains(tiles[ly * S + lx]) and not hold.has_point(cell) and (start_cell.x < 0 or Vector2(cell - start_cell).length() >= 4.0):
				for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if roof_of(cell + dir) > 0:
						ground.append(cell)
						break
	_place_crates(rng, ground, n_ground)
	_place_crates(rng, roofs, n_roof)
	_place_crates(rng, highs, n_high)


## 사람이 계단으로 나갈 수 있는 옥상인지 (계단 자리는 빼고)
func _roof_open(i: int, cell: Vector2i) -> bool:
	if bid[i] == 0:
		return false
	var b: Dictionary = buildings[bid[i] - 1]
	var hatch := Buildings.stair_up(b, int(b["roof"]) - 1)
	return hatch.x >= 0 and hatch != cell and not tops.has(cell)


## 층수 → 상자의 등급. 0 = 땅, 1 = 낮은 옥상, 2 = 높은 옥상
static func grade(level: int) -> int:
	return 0 if level <= 0 else (1 if level < 4 else 2)


func _place_crates(rng: RandomNumberGenerator, cells: Array[Vector2i], count: int) -> void:
	var placed: Array[Vector2i] = []
	var tries := 0
	while placed.size() < count and tries < count * 60 and not cells.is_empty():
		tries += 1
		var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var level := roof_of(cell)
		var too_close := false
		for other in placed:
			if (other - cell).length() < (2.0 if grade(level) == 2 else 3.0):
				too_close = true
		if too_close:
			continue
		placed.append(cell)
		loot[Vector3i(cell.x, cell.y, level)] = {"items": roll_items(rng, grade(level), tier), "searched": false}


## 상자에 들어 있을 물건. level = 상자의 등급 (grade), far = 얼마나 먼(위험한) 곳인지 0~1
static func roll_items(rng: RandomNumberGenerator, level: int, far: float) -> Dictionary:
	# 지상 상자는 판자 위주, 지붕 상자는 붕대와 고철이 더 잘 나와요.
	var table := ["plank", "plank", "plank", "plank", "food", "food", "bandage", "scrap", "scrap"]
	var count := rng.randi_range(1, 2)
	if level == 1:
		table = ["plank", "plank", "food", "food", "bandage", "bandage", "bandage", "scrap", "scrap", "scrap"]
		count = rng.randi_range(2, 3)
	if level == 2:
		# 높은 건물 옥상은 가장 좋은 보급품이에요.
		table = ["bandage", "bandage", "bandage", "scrap", "scrap", "scrap", "scrap", "food", "food", "plank"]
		count = rng.randi_range(4, 5)
	# 먼 곳의 상자는 하나 더 들어 있어요.
	if far > 0.55:
		count += 1
	var items := {}
	for i in count:
		var name: String = table[rng.randi_range(0, table.size() - 1)]
		items[name] = items.get(name, 0) + 1
	# 가끔 무기, 방어구, 탄약이 같이 들어 있어요. 높은 곳과 먼 곳의 상자일수록 좋은 게 나와요.
	var chance: float = [0.07, 0.16, 0.5][level] + far * 0.12
	if rng.randf() < chance:
		var pool: Array = [["w:knife", 1], ["ammo:9mm", 4]]
		if level >= 1:
			pool = [["w:knife", 1], ["w:hatchet", 1], ["a:jacket", 1], ["a:helmet", 1], ["ammo:9mm", 6], ["ammo:shell", 3], ["w:pistol", 1]]
		if level == 2:
			pool = [["w:pistol", 1], ["w:shotgun", 1], ["a:vest", 1], ["ammo:9mm", 10], ["ammo:shell", 5], ["ammo:rifle", 4], ["w:rifle", 1], ["a:riot", 1]]
		var pick: Array = pool[rng.randi_range(0, pool.size() - 1)]
		items[pick[0]] = pick[1]
	return Arsenal.add_loot(items, rng, "crate%d" % level)


## 건물에 붙은 칸은 인도로 쳐요. 그리기만 달라져요.
func _pave() -> void:
	paving.fill(0)
	for ly in h:
		for lx in w:
			if roof[ly * S + lx] == 0:
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := lx + dx
					var ny := ly + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						paving[ny * S + nx] = WALK


# ---------------------------------------------------------------- 기억해 둔 구역 되살리기

## 손그림 지도(자동 시험용)로 구역 하나를 만들어요.
static func from_layout(layout: Array[String], rng: RandomNumberGenerator) -> Sector:
	var s := Sector.new(Vector2i.ZERO)
	s.w = 0
	for row in layout:
		s.w = maxi(s.w, row.length())
	s.h = layout.size()
	s.tiles.fill("H")
	for y in s.h:
		var padded := layout[y].rpad(s.w, ".")
		for x in s.w:
			s.tiles[y * S + x] = padded[x]
			if padded[x] == "T":
				s.traders.append(Vector2i(x, y))
	s.stamp_solid()
	s.built = true
	s.start_cell = Vector2i.ZERO
	s._crates(rng, 14, 8, 3)
	s._pave()
	return s


## 저장해 둔 내용(world.gd의 _snapshot이 만든 것)으로 구역을 되살려요.
static func from_snapshot(p_key: Vector2i, d: Dictionary) -> Sector:
	var s := Sector.new(p_key)
	s.kind = int(d["kind"])
	s.tier = float(d["tier"])
	s.dirty = true
	s.built = true
	s.w = int(d.get("w", S))
	s.h = int(d.get("h", S))
	var rows: Array = d["rows"]
	for y in S:
		var row: String = rows[y]
		for x in S:
			s.tiles[y * S + x] = row[x]
			if row[x] == "T":
				s.traders.append(Vector2i(s.ox + x, s.oy + y))
	s.stamp_solid()
	for v: Dictionary in d.get("vehicles", []):
		s.vehicles.append({"id": String(v["id"]), "kind": String(v["kind"]), "x": float(v["x"]), "y": float(v["y"]), "dir": float(v["dir"]),
			"fuel": float(v["fuel"]), "hp": float(v["hp"]), "air": false, "tint": int(v["tint"]), "level": int(v.get("level", 0)), "shells": int(v.get("shells", 0)), "cargo": _items(v.get("cargo", {})), "fate": String(v.get("fate", ""))})
	for b: Dictionary in d["buildings"]:
		s.add_building(Rect2i(int(b["x"]), int(b["y"]), int(b["w"]), int(b["h"])), String(b["type"]), int(b["roof"]), bool(b.get("st", false)))
		if b.has("ash"):
			s.buildings[-1]["ash"] = int(b["ash"])
		for id: String in ["face", "th", "top", "paint"]:
			if b.has(id):
				s.buildings[-1][id] = String(b[id])
		if b.get("pit", false):
			s.buildings[-1]["pit"] = true
		if b.has("scr"):
			s.buildings[-1]["scr"] = int(b["scr"])
		if b.get("thin", false):
			s.buildings[-1]["thin"] = true
		var rooms := {}
		for k: String in b.get("rooms", {}):
			rooms[k] = b["rooms"][k].map(func(r: Array) -> Array: return [int(r[0]), int(r[1]), int(r[2]), int(r[3]), String(r[4])])
		s.buildings[s.buildings.size() - 1]["rooms"] = rooms
	for f: Array in d["furniture"]:
		s.furniture[Vector2i(int(f[0]), int(f[1]))] = {"type": String(f[2]), "rot": int(f[3]), "searched": bool(f[4]), "items": _items(f[5])}.merged({"skin": int(f[6])} if f.size() > 6 else {})
	for c: Array in d["loot"]:
		s.loot[Vector3i(int(c[0]), int(c[1]), int(c[2]))] = {"searched": bool(c[3]), "items": _items(c[4])}
	for one: Dictionary in d.get("things", []):
		s.things[Vector2i(int(one["x"]), int(one["y"]))] = one
	for one: Dictionary in d.get("tops", []):
		s.tops[Vector2i(int(one["x"]), int(one["y"]))] = one
	s.foes = d.get("foes", [])
	s.upper = Floors.unpack(d.get("upper", []))
	if d.has("edge"):
		s.edge = Marshalls.base64_to_raw(String(d["edge"])).decompress(S * S, FileAccess.COMPRESSION_DEFLATE)
	else:
		# 벽이 한 칸 두께이던 때에 적은 구역: 이제 얇게 바꿔요
		for b in s.buildings:
			if Buildings.thin(b["type"]):
				s.thin_walls(Buildings.rect_of(b))
				for k: String in b["rooms"]:
					b["rooms"][k] = b["rooms"][k].map(func(q: Array) -> Array:
						var wide := Buildings._widen(Rect2i(q[0], q[1], q[2], q[3]), Buildings.rect_of(b))
						return [wide.position.x, wide.position.y, wide.size.x, wide.size.y, q[4]])
	for id: Vector2i in s.upper:
		if not s.upper[id].has("edge"):
			Floors.thin_record(s, s.upper[id], s.buildings[id.x])
	var fac := {}
	for f: Dictionary in d["facilities"]:
		var cell := Vector2i(int(f["x"]), int(f["y"]))
		match String(f["type"]):
			"W": fac[cell] = {"type": "W", "progress": float(f["progress"]), "powered": false, "make": String(f.get("make", "part"))}
			"L": fac[cell] = {"type": "L"}
			"A": fac[cell] = {"type": "A", "powered": false, "cool": 0.0, "aim": float(f.get("aim", 0.8))}
			"G": fac[cell] = {"type": "G", "on": bool(f["on"]), "timer": 0.0, "gas": float(f.get("gas", 2.0)), "wear": float(f.get("wear", 0.8)), "rot": int(f.get("rot", 0))}
			"S": fac[cell] = {"type": "S", "stock": _items(f["stock"]), "wear": _items(f.get("wear", {})), "till": int(f["till"]), "price": int(f["price"])}
			"D": fac[cell] = {"type": "D", "resident": String(f["resident"]), "role": int(f["role"]), "hungry": bool(f["hungry"])}
			"K": fac[cell] = {"type": "K", "feed": float(f["feed"])}
			_:
				if Homestead.BLANK.has(String(f["type"])):
					fac[cell] = Homestead.parse(f)
	var traps := {}
	for t: Array in d["traps"]:
		traps[Vector2i(int(t[0]), int(t[1]))] = int(t[2])
	var bhp := {}
	for t: Array in d["bhp"]:
		bhp[Vector2i(int(t[0]), int(t[1]))] = float(t[2])
	var under := {}
	for t: Array in d["under"]:
		under[Vector2i(int(t[0]), int(t[1]))] = String(t[2])
	var broken := {}
	for t: Array in d["broken"]:
		broken[Vector2i(int(t[0]), int(t[1]))] = true
	s.extra = {"facilities": fac, "traps": traps, "bhp": bhp, "under": under, "broken": broken, "fits": Doors.read(d.get("fits", [])), "decor": Doors.read(d.get("decor", [])), "left": float(d.get("left", -1.0))}
	if not d.get("own", {}).is_empty():
		s.extra["own"] = Carpentry.read(d["own"])
	s._pave()
	if d.has("pave"):
		var raw := Marshalls.base64_to_raw(String(d["pave"])).decompress(S * S, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == S * S:
			s.paving = raw
	return s


static func _items(src: Dictionary) -> Dictionary:
	var items := {}
	for name: String in src:
		items[name] = int(src[name])
	return items
