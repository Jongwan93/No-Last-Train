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

## 구역 종류별 건물 구성. yard = 울타리 마당, park = 공원, empty = 빈터, high = 높은 건물 비율
const DISTRICTS := {
	Region.RES: {"yard": 0.16, "park": 0.08, "empty": 0.05, "high": 0.02, "types": ["house", "house", "house", "house", "shop"]},
	Region.COM: {"yard": 0.05, "park": 0.05, "empty": 0.04, "high": 0.14, "types": ["shop", "shop", "shop", "shop", "office", "office", "house", "garage", "pcbang", "karaoke", "bar"]},
	Region.DOWN: {"yard": 0.0, "park": 0.06, "empty": 0.02, "high": 0.55, "types": ["office", "office", "office", "shop"]},
	Region.IND: {"yard": 0.2, "park": 0.0, "empty": 0.1, "high": 0.05, "types": ["warehouse", "warehouse", "warehouse", "warehouse", "office", "garage"]},
}

var key := Vector2i.ZERO
var ox := 0                   # 이 구역 왼쪽 위 칸의 지도 좌표
var oy := 0
var w := S                    # 쓰는 칸 수 (자동 시험용 작은 지도만 64보다 작아요)
var h := S
var kind := 0
var tier := 0.0
var tiles := PackedStringArray()
var roof := PackedByteArray()     # 칸마다 지붕 높이: 0 = 없음, 1 = 낮은 건물, 2 = 높은 건물
var bid := PackedInt32Array()     # 칸마다 (이 구역 안에서의) 건물 번호 + 1
var paving := PackedByteArray()   # 1 = 건물 옆 인도 (그리기용)
var buildings: Array[Dictionary] = []
var bid_base := 0                 # 지도에 올릴 때 받는 건물 번호의 시작값
var furniture := {}               # 칸 → 가구
var loot := {}                    # Vector3i(x, y, 층) → 상자
var traders: Array[Vector2i] = []
var vehicles: Array[Dictionary] = []   # 처음부터 여기 서 있는 탈것들 (vehicle.gd의 to_record와 같은 모양)
var start_cell := Vector2i(-1, -1)
var dirty := false                # 만들어진 뒤로 뭔가 바뀌었는지
var stale := false                # 마지막으로 파일에 적은 뒤로 또 바뀌었는지
var place := ""                   # 특별한 장소 (places.gd). 없으면 빈 글자
var built := false                # 건물이나 울타리가 있는지 (없으면 안전 구역을 찾아볼 필요가 없어요)
var zoned := false                # 아래 두 가지를 미리 찾아 뒀는지
var shut: Array[Dictionary] = []  # 이 구역 안에서 완전히 닫힌 작은 땅들 = 안전 구역 {"cells", "walls", "trader", "mine"}
var loose: Array[Vector2i] = []   # 이웃 구역과 이어진 작은 땅들의 칸 하나씩 (이웃까지 봐야 닫혔는지 알 수 있어요)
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


func has(cell: Vector2i) -> bool:
	return cell.x >= ox and cell.y >= oy and cell.x < ox + w and cell.y < oy + h


func tile_at(cell: Vector2i) -> String:
	if not has(cell):
		return " "
	return tiles[(cell.y - oy) * S + cell.x - ox]


func set_tile(cell: Vector2i, t: String) -> void:
	tiles[(cell.y - oy) * S + cell.x - ox] = t


func is_open(cell: Vector2i) -> bool:
	return has(cell) and OPEN.contains(tiles[(cell.y - oy) * S + cell.x - ox])


func roof_of(cell: Vector2i) -> int:
	if not has(cell):
		return 0
	return roof[(cell.y - oy) * S + cell.x - ox]


func fill_rect(r: Rect2i, t: String) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tiles[(y - oy) * S + x - ox] = t


## 건물 한 채를 등록하고, 그 자리에 지붕 높이와 건물 번호를 적어요.
func add_building(r: Rect2i, type: String, p_roof: int) -> int:
	buildings.append({"x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y, "type": type, "roof": p_roof})
	_stamp(buildings.size() - 1)
	return buildings.size() - 1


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
			roof[i] = 2


## 안전 구역을 미리 찾아 둬요. world.gd의 _flood_zone과 같은 규칙이고, 다른 스레드에서 돌아서 화면이 안 끊겨요.
func find_zones() -> void:
	zoned = true
	var done := PackedByteArray()   # 1 = 훑은 칸
	done.resize(S * S)
	var step: Array[int] = [1, -1, S, -S]
	for start in S * S:
		if done[start] == 1 or not WorldMap.GROUND.contains(tiles[start]):
			continue
		var at := PackedInt32Array([start])
		var mine_at := {start: true}
		var walls := {}
		var trader := false
		var mine := false
		var open := false
		var edge := false
		var head := 0
		done[start] = 1
		while head < at.size() and not open:
			var i := at[head]
			head += 1
			var x := i & 63
			var y := i >> 6
			if ox + x <= 0 or oy + y <= 0 or ox + x >= Region.TW - 1 or oy + y >= Region.TH - 1:
				open = true   # 지도 끝
				break
			for d in 4:
				if (d == 0 and x == S - 1) or (d == 1 and x == 0) or (d == 2 and y == S - 1) or (d == 3 and y == 0):
					edge = true
					continue
				var nb := i + step[d]
				if mine_at.has(nb):
					continue
				var t := tiles[nb]
				if WorldMap.GROUND.contains(t):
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
		if edge:
			loose.append(_cell(start))
			continue
		var cells: Array[Vector2i] = []
		for i in at:
			cells.append(_cell(i))
		shut.append({"cells": cells, "walls": walls.keys(), "trader": trader, "mine": mine})


func _cell(i: int) -> Vector2i:
	return Vector2i(ox + (i & 63), oy + (i >> 6))


# ---------------------------------------------------------------- 만들기

static func generate(plan: Region, p_key: Vector2i) -> Sector:
	var s := Sector.new(p_key)
	var rng := RandomNumberGenerator.new()
	rng.seed = Region._hash(p_key.x * 7919 + plan.seed, p_key.y * 104729 - plan.seed)
	s.kind = plan.kind_at(p_key)
	s.tier = plan.tier_at(Vector2i(s.ox + 32, s.oy + 32))
	s._terrain(plan)
	s.place = plan.places.get(p_key, "")
	var whole: bool = s.place != "" and Places.LIST[s.place]["how"] == "layout"
	var flags := plan.roads_at(p_key)
	if whole:
		s._roads(flags if s.kind == Region.WILD else flags | 3)
		Places.lay(s, rng, s.place)
		s.built = true
	elif s.kind == Region.WILD:
		s._roads(flags)
		if flags != 0 and rng.randf() < 0.28:
			s._roadside(rng, flags)
	else:
		s._roads(flags | 3)
		s._town(rng)
		s.built = true
	s.stamp_solid()
	var busy := s.kind != Region.WILD or s.place == "military"
	s._crates(rng, 11 if busy else 2, 12 if busy else 1, 4)
	s._pave()
	if whole:
		s._shore_boat(rng)   # 세워 둘 차는 배치에 이미 들어 있어요
	else:
		s._park(rng, flags)
	return s


# ---------------------------------------------------------------- 탈것

func _add_vehicle(rng: RandomNumberGenerator, type: String, cell: Vector2i, dir: float, wreck: float) -> void:
	var st: Dictionary = Vehicle.KINDS[type]
	var hp: float = st["hp"] * rng.randf_range(0.45, 1.0)
	if rng.randf() < wreck:
		hp = 0.0   # 망가진 채 버려진 것
	vehicles.append({"id": "%d,%d,%d" % [key.x, key.y, vehicles.size()], "kind": type,
		"x": (cell.x + 0.5) * 48.0, "y": (cell.y + 0.5) * 48.0, "dir": dir,
		"fuel": st["tank"] * rng.randf_range(0.05, 0.6), "hp": hp, "air": false, "tint": rng.randi_range(0, 5)})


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
		var want: int = {Region.RES: 3, Region.COM: 4, Region.DOWN: 4, Region.IND: 3, Region.SETTLE: 3, Region.START: 2}[kind]
		var tries := 0
		while want > 0 and tries < 200:
			tries += 1
			var lx := rng.randi_range(0, S - 1)
			var ly := rng.randi_range(0, S - 1)
			var i := ly * S + lx
			if tiles[i] != "." or roof[i] != 0 or paving[i] != 0:
				continue
			var cell := Vector2i(ox + lx, oy + ly)
			if _vehicle_near(cell, 4.0) or (start_cell.x >= 0 and Vector2(cell - start_cell).length() < 6.0):
				continue
			var roll := rng.randf()
			var type := "car"
			if roll > (0.45 if kind == Region.RES else 0.6):
				type = "bicycle" if roll < 0.85 else "motorcycle"
			var dir := PI * 0.5 if lx < ROAD else (0.0 if ly < ROAD else (PI * 0.5 if rng.randf() < 0.5 else 0.0))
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
			_add_vehicle(rng, "car" if rng.randf() < 0.75 else "motorcycle", road_cell, along, 0.4)
	_shore_boat(rng)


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
						if hh < rock:
							t = "R"
						elif hh < rock + dens:
							t = "t"
					tiles[ly * S + lx] = t


## 구역의 서쪽 변(1)과 북쪽 변(2)을 따라 도로를 깔아요. 물 위에서는 다리가 돼요.
func _roads(flags: int) -> void:
	if flags & 1:
		fill_rect(Rect2i(ox, oy, ROAD, S), ".")
	if flags & 2:
		fill_rect(Rect2i(ox, oy, S, ROAD), ".")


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
	Buildings.build(self, rng, r, types[rng.randi_range(0, types.size() - 1)], 1)


func _town(rng: RandomNumberGenerator) -> void:
	var xs := _cuts(rng)
	var ys := _cuts(rng)
	var blocks: Array[Rect2i] = []
	for bx: Vector2i in xs:
		for by: Vector2i in ys:
			var b := Rect2i(ox + bx.x, oy + by.x, bx.y, by.y)
			if _all_paved(b):
				blocks.append(b)
	var special := kind == Region.START or kind == Region.SETTLE
	if special:
		var mid := Vector2(ox + 32, oy + 32)
		blocks.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
			return Vector2(a.get_center()).distance_squared_to(mid) < Vector2(b.get_center()).distance_squared_to(mid))
	var d: Dictionary = DISTRICTS[Region.RES if special else kind]
	if Places.DISTRICTS.has(place):
		d = Places.DISTRICTS[place]
	# 경찰서 같은 건물은 가장 넓은 구획에 서요.
	var main_block := -1
	if place != "" and Places.LIST[place]["how"] == "feature":
		for i in blocks.size():
			if main_block < 0 or blocks[i].get_area() > blocks[main_block].get_area():
				main_block = i
	for i in blocks.size():
		if kind == Region.START and i == 0:
			start_cell = blocks[i].get_center()   # 빈 광장: 여기서 시작해요
		elif special and i == (1 if kind == Region.START else 0):
			_make_settlement(blocks[i])
		elif i == main_block:
			Buildings.build(self, rng, blocks[i], Places.LIST[place]["type"], 1)
		else:
			_fill_block(rng, blocks[i], d)


## 구역 안쪽을 구획으로 자른 결과: (시작 칸, 길이) 목록
func _cuts(rng: RandomNumberGenerator) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var pos := ROAD + 1
	while pos + 5 <= S - 1:
		var size := mini(rng.randi_range(9, 15), S - 1 - pos)
		if size < 5:
			break
		out.append(Vector2i(pos, size))
		pos += size + ALLEY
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
		_split(rng, b, 0, d)


## 구획을 골목(1~2칸)으로 쪼개서 건물 여러 채로 만들어요. 좁은 골목은 지붕 사이를 뛰어넘는 길이 돼요.
func _split(rng: RandomNumberGenerator, r: Rect2i, depth: int, d: Dictionary) -> void:
	var along_x := r.size.x >= r.size.y
	var length := r.size.x if along_x else r.size.y
	if depth < 2 and length >= 12 and rng.randf() < 0.9:
		var alley := rng.randi_range(1, 2)
		var cut := rng.randi_range(5, length - 5 - alley)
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
	var high: bool = rng.randf() < d["high"] + tier * 0.1
	# 너무 작은 건 속이 찬 창고로 두고, 나머지는 안에 들어갈 수 있는 건물로 지어요.
	if r.size.x < 4 or r.size.y < 4:
		fill_rect(r, "H" if high else "#")
		return
	var types: Array = d["types"]
	var type: String = types[rng.randi_range(0, types.size() - 1)]
	if high and type == "house":
		type = "office"
	Buildings.build(self, rng, r, type, 2 if high else 1)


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
			if top == 1:
				roofs.append(cell)
			elif top == 2:
				highs.append(cell)
			elif OPEN.contains(tiles[ly * S + lx]) and (start_cell.x < 0 or Vector2(cell - start_cell).length() >= 4.0):
				for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if roof_of(cell + dir) > 0:
						ground.append(cell)
						break
	_place_crates(rng, ground, n_ground, 0)
	_place_crates(rng, roofs, n_roof, 1)
	_place_crates(rng, highs, n_high, 2)


func _place_crates(rng: RandomNumberGenerator, cells: Array[Vector2i], count: int, level: int) -> void:
	var placed: Array[Vector2i] = []
	var tries := 0
	while placed.size() < count and tries < count * 60 and not cells.is_empty():
		tries += 1
		var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var too_close := false
		for other in placed:
			if (other - cell).length() < (2.0 if level == 2 else 3.0):
				too_close = true
		if too_close:
			continue
		placed.append(cell)
		loot[Vector3i(cell.x, cell.y, level)] = {"items": roll_items(rng, level, tier), "searched": false}


## 상자에 들어 있을 물건. far = 얼마나 먼(위험한) 곳인지 0~1
static func roll_items(rng: RandomNumberGenerator, level: int, far: float) -> Dictionary:
	# 지상 상자는 판자 위주, 지붕 상자는 붕대와 고철이 더 잘 나와요.
	var table := ["plank", "plank", "plank", "plank", "food", "food", "food", "bandage", "scrap", "scrap"]
	var count := rng.randi_range(1, 3)
	if level == 1:
		table = ["plank", "plank", "food", "food", "bandage", "bandage", "bandage", "scrap", "scrap", "scrap"]
		count = rng.randi_range(3, 4)
	if level == 2:
		# 높은 건물 옥상은 가장 좋은 보급품이에요.
		table = ["bandage", "bandage", "bandage", "scrap", "scrap", "scrap", "scrap", "food", "food", "plank"]
		count = rng.randi_range(5, 6)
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
	return items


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
						paving[ny * S + nx] = 1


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
			"fuel": float(v["fuel"]), "hp": float(v["hp"]), "air": false, "tint": int(v["tint"])})
	for b: Dictionary in d["buildings"]:
		s.add_building(Rect2i(int(b["x"]), int(b["y"]), int(b["w"]), int(b["h"])), String(b["type"]), int(b["roof"]))
	for f: Array in d["furniture"]:
		s.furniture[Vector2i(int(f[0]), int(f[1]))] = {"type": String(f[2]), "rot": int(f[3]), "searched": bool(f[4]), "items": _items(f[5])}
	for c: Array in d["loot"]:
		s.loot[Vector3i(int(c[0]), int(c[1]), int(c[2]))] = {"searched": bool(c[3]), "items": _items(c[4])}
	var fac := {}
	for f: Dictionary in d["facilities"]:
		var cell := Vector2i(int(f["x"]), int(f["y"]))
		match String(f["type"]):
			"W": fac[cell] = {"type": "W", "progress": float(f["progress"]), "powered": false, "make": String(f.get("make", "part"))}
			"L": fac[cell] = {"type": "L"}
			"A": fac[cell] = {"type": "A", "powered": false, "cool": 0.0, "aim": float(f.get("aim", 0.8))}
			"G": fac[cell] = {"type": "G", "on": bool(f["on"]), "timer": 0.0}
			"P": fac[cell] = {"type": "P", "ready": int(f["ready"])}
			"S": fac[cell] = {"type": "S", "stock": _items(f["stock"]), "wear": _items(f.get("wear", {})), "till": int(f["till"]), "price": int(f["price"])}
			"D": fac[cell] = {"type": "D", "resident": String(f["resident"]), "role": int(f["role"]), "hungry": bool(f["hungry"])}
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
	s.extra = {"facilities": fac, "traps": traps, "bhp": bhp, "under": under, "broken": broken, "left": float(d.get("left", -1.0))}
	s._pave()
	return s


static func _items(src: Dictionary) -> Dictionary:
	var items := {}
	for name: String in src:
		items[name] = int(src[name])
	return items
