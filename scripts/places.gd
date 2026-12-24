class_name Places
extends RefCounted
## 특별한 장소들: 학교, 경찰서, 군부대, 공항, 항구...
## region.gd가 지도를 만들 때 어느 구역에 어떤 장소가 있을지 정하고(scatter), sector.gd가 그 구역을 만들 때 지어요(lay).
##   layout   구역 하나를 통째로 써요. LAYOUTS에 배치가 있어요 (항구, 해변, 산장은 지형에 맞춰야 해서 함수로 지어요)
##   feature  보통 동네의 가장 넓은 구획 하나에 그 건물이 서요
##   district 건물 구성만 다른 거리예요 (차이나타운, 코리아타운)
## 새 장소를 넣으려면 LIST에 한 줄, layout이면 LAYOUTS에 배치를 더해요. 건물 종류는 buildings.gd에 있어요.

## zombies = 좀비 밀도 (도시 한 구역 기준량에 곱해요), count = 마을 등급(0 마을 ~ 3 대도시)마다 몇 곳, on = 어떤 구역에
const LIST := {
	"school": {"name": "학교", "how": "layout", "zombies": 1.3, "count": [0, 1, 2, 3], "on": [Region.RES]},
	"police": {"name": "경찰서", "how": "feature", "type": "police", "zombies": 1.5, "count": [0, 1, 1, 2], "on": [Region.COM]},
	"fire": {"name": "소방서", "how": "feature", "type": "firehouse", "zombies": 1.0, "count": [0, 1, 1, 2], "on": [Region.COM]},
	"museum": {"name": "박물관", "how": "feature", "type": "museum", "zombies": 1.2, "count": [0, 0, 1, 1], "on": [Region.COM, Region.DOWN]},
	"hospital": {"name": "병원", "how": "layout", "zombies": 1.8, "count": [0, 1, 2, 4], "on": [Region.RES, Region.COM]},
	"department": {"name": "백화점", "how": "feature", "type": "department", "wide": true, "zombies": 1.6, "count": [0, 1, 1, 4], "on": [Region.COM, Region.DOWN]},
	"hotel": {"name": "호텔", "how": "feature", "type": "hotel", "wide": true, "zombies": 1.3, "count": [0, 0, 1, 4], "on": [Region.COM, Region.DOWN]},
	"nightlife": {"name": "유흥가", "how": "district", "zombies": 1.5, "count": [0, 1, 1, 3], "on": [Region.COM]},
	"chinatown": {"name": "차이나타운", "how": "district", "zombies": 1.3, "count": [0, 0, 1, 2], "on": [Region.COM]},
	"koreatown": {"name": "코리아타운", "how": "district", "zombies": 1.3, "count": [0, 0, 1, 2], "on": [Region.COM]},
	"park": {"name": "공원", "how": "layout", "zombies": 0.5, "count": [0, 1, 2, 3], "on": [Region.RES]},
	"airport": {"name": "공항", "how": "layout", "zombies": 1.2, "count": [0, 0, 1, 1], "on": [Region.RES]},
	"factory": {"name": "공장", "how": "layout", "zombies": 1.0, "count": [0, 1, 2, 4], "on": [Region.IND]},
	"logistics": {"name": "물류센터", "how": "layout", "zombies": 1.0, "count": [0, 0, 1, 2], "on": [Region.IND]},
	"port": {"name": "항구", "how": "layout", "zombies": 0.9},
	"beach": {"name": "해변", "how": "layout", "zombies": 0.4},
	"military": {"name": "군부대", "how": "layout", "zombies": 2.2},
	"lodge": {"name": "산장", "how": "layout", "zombies": 0.1},
	"complex": {"name": "아파트 단지", "how": "layout", "zombies": 1.5, "count": [0, 1, 3, 7], "on": [Region.RES]},
	"flats": {"name": "아파트 거리", "how": "district", "zombies": 1.2, "count": [0, 2, 6, 16], "on": [Region.RES, Region.COM]},
}

const DISTRICTS := {
	# 도심식 구역이면 sector.gd의 _city가 층수를 따로 정해요.
	"chinatown": {"yard": 0.0, "park": 0.02, "empty": 0.03, "high": 0.08, "tall": [3, 5], "types": ["chinese", "chinese", "chinese", "grocer", "shop", "restaurant", "karaoke", "bar"]},
	"flats": {"yard": 0.03, "park": 0.1, "empty": 0.03, "high": 0.0, "tall": [4, 6], "whole": true, "types": ["apt_brick", "apt_brick", "apt_cement", "apt_cement", "shop"]},
	"koreatown": {"yard": 0.0, "park": 0.02, "empty": 0.03, "high": 0.12, "tall": [4, 6], "types": ["bbq", "bbq", "bbq", "grocer", "pcbang", "karaoke", "bar", "mall", "cafe"]},
	"nightlife": {"yard": 0.0, "park": 0.0, "empty": 0.03, "high": 0.2, "tall": [4, 7], "types": ["motel", "motel", "bar", "bar", "hostess", "hostess", "karaoke", "karaoke", "pcbang", "bbq", "convenience"]},
}

## 구역 안 배치. 좌표는 구역 왼쪽 위에서 잰 칸이고, 도로(0~2)를 비워 4~61을 써요.
##   ["ground", x, y, 폭, 높이, 바닥]     ["fence", x, y, 폭, 높이, [[틈 x, 틈 y], ...]]   ["b", x, y, 폭, 높이, 건물 종류, 층수 (0 = 종류에 맞게)]
##   ["solid", x, y, 폭, 높이, "#" 또는 "H"]   ["trees", x, y, 폭, 높이, 비율]   ["v", 탈것, x, y, 방향, 망가졌을 확률]
const LAYOUTS := {
	"school": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[30, 60], [31, 60], [32, 60], [33, 60], [30, 5], [31, 5], [32, 5]]],
		["b", 8, 9, 21, 11, "school", 0], ["b", 34, 9, 21, 11, "school", 0], ["b", 8, 25, 15, 13, "gym", 1],
		["ground", 27, 25, 30, 30, ","], ["ground", 31, 29, 22, 22, ":"],
		["trees", 8, 42, 14, 14, 0.12],
		["v", "bicycle", 10, 22, 0.0, 0.0], ["v", "bicycle", 14, 22, 0.0, 0.0], ["v", "bus", 30, 22, 0.0, 0.3], ["v", "van", 45, 22, 0.0, 0.3], ["v", "compact", 51, 22, 0.0, 0.3],
	],
	# 본관과 병동, 응급실 앞에 구급차, 넓은 주차장
	"hospital": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 34, 13, "hospital", 0], ["b", 45, 7, 14, 18, "hospital", 4], ["b", 7, 25, 13, 11, "hospital", 2],
		["trees", 24, 24, 17, 5, 0.12], ["trees", 5, 40, 16, 20, 0.1], ["trees", 57, 30, 4, 30, 0.12],
		["v", "ambulance", 23, 33, 1.57, 0.2], ["v", "ambulance", 27, 33, 1.57, 0.4], ["v", "ambulance", 43, 27, 0.0, 0.3], ["v", "police", 33, 33, 1.57, 0.3],
		["v", "car", 26, 42, 1.57, 0.3], ["v", "suv", 30, 42, 1.57, 0.3], ["v", "compact", 34, 42, 1.57, 0.3], ["v", "taxi", 42, 42, 1.57, 0.3], ["v", "van", 46, 42, 1.57, 0.3],
		["v", "car", 28, 52, 1.57, 0.3], ["v", "compact", 36, 52, 1.57, 0.3], ["v", "bus", 48, 52, 1.57, 0.4],
	],
	"complex": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[49, 60], [50, 60], [51, 60], [49, 5], [50, 5], [51, 5], [5, 21], [5, 22], [5, 39], [5, 40]]],
		["trees", 8, 19, 39, 2, 0.2], ["trees", 8, 37, 39, 2, 0.2], ["trees", 8, 55, 39, 3, 0.16],
		["b", 7, 7, 41, 10, "apt_korea", 0], ["b", 7, 25, 41, 10, "apt_korea", 0], ["b", 7, 43, 41, 10, "apt_korea", 0],
		["ground", 52, 9, 7, 8, ":"], ["trees", 52, 19, 7, 5, 0.15], ["b", 52, 27, 7, 7, "kiosk", 1],
		["v", "suv", 56, 37, 0.0, 0.3], ["v", "car", 56, 39, 0.0, 0.3], ["v", "van", 56, 43, 0.0, 0.3], ["v", "compact", 56, 45, 0.0, 0.3], ["v", "sports", 56, 49, 0.0, 0.3], ["v", "suv", 56, 51, 0.0, 0.3], ["v", "scooter", 51, 22, 0.0, 0.1],
		["v", "bicycle", 50, 36, 0.0, 0.0], ["v", "motorcycle", 51, 24, 0.0, 0.3],
	],
	"park": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.09],
		["ground", 4, 32, 58, 2, "."], ["ground", 32, 4, 2, 58, "."],
		["ground", 11, 11, 16, 14, ":"], ["ground", 13, 13, 12, 10, "~"],
		["ground", 38, 38, 13, 12, "."], ["b", 40, 40, 9, 7, "kiosk", 1],
		["v", "bicycle", 36, 30, 0.0, 0.0],
	],
	"airport": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 22, 12, "terminal", 1], ["b", 33, 7, 13, 12, "hangar", 1], ["b", 49, 7, 13, 12, "hangar", 1],
		["b", 7, 22, 5, 5, "tower", 5], ["solid", 16, 23, 3, 3, "#"], ["solid", 21, 23, 3, 3, "#"],
		["v", "plane", 38, 25, 0.0, 0.3], ["v", "plane", 9, 50, 0.0, 0.0], ["v", "helicopter", 53, 30, 0.6, 0.2],
		["v", "taxi", 26, 32, 0.0, 0.3], ["v", "taxi", 21, 32, 0.0, 0.3], ["v", "bus", 13, 32, 0.0, 0.3], ["v", "firetruck", 44, 34, 0.0, 0.2],
	],
	"factory": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[30, 60], [31, 60], [32, 60], [33, 60], [60, 30], [60, 31], [60, 32]]],
		["b", 8, 8, 22, 14, "factory", 1], ["b", 35, 8, 20, 13, "factory", 1],
		["b", 8, 27, 14, 11, "warehouse", 1], ["b", 8, 43, 12, 9, "office", 2],
		["solid", 40, 27, 3, 3, "H"], ["solid", 46, 27, 4, 4, "#"], ["solid", 52, 27, 4, 4, "#"], ["solid", 46, 34, 4, 4, "#"], ["solid", 52, 34, 4, 4, "#"],
		["v", "dump", 28, 45, 1.57, 0.3], ["v", "truck", 40, 45, 1.57, 0.3], ["v", "dump", 32, 45, 1.57, 0.4], ["v", "pickup", 24, 56, 0.0, 0.3],
	],
	"logistics": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 22, 15, "depot", 1], ["b", 34, 7, 22, 15, "depot", 1], ["b", 44, 44, 13, 10, "office", 3],
		["solid", 8, 28, 5, 2, "#"], ["solid", 15, 28, 5, 2, "#"], ["solid", 22, 28, 5, 2, "#"],
		["solid", 8, 32, 5, 2, "#"], ["solid", 15, 32, 5, 2, "#"], ["solid", 22, 32, 5, 2, "#"],
		["solid", 8, 40, 5, 2, "#"], ["solid", 15, 40, 5, 2, "#"], ["solid", 8, 44, 5, 2, "#"], ["solid", 15, 44, 5, 2, "#"],
		["v", "truck", 12, 25, 1.57, 0.25], ["v", "truck", 20, 25, 1.57, 0.25], ["v", "van", 40, 25, 1.57, 0.25], ["v", "truck", 48, 25, 1.57, 0.25], ["v", "truck", 52, 25, 1.57, 0.3],
	],
	"military": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[30, 60], [31, 60], [32, 60], [5, 30], [5, 31], [5, 32], [60, 30], [60, 31], [60, 32], [30, 5], [31, 5], [32, 5]]],
		["solid", 7, 7, 2, 2, "H"], ["solid", 57, 7, 2, 2, "H"], ["solid", 7, 57, 2, 2, "H"], ["solid", 57, 57, 2, 2, "H"],
		["b", 11, 9, 16, 9, "barracks", 1], ["b", 11, 21, 16, 9, "barracks", 1], ["b", 11, 35, 16, 9, "barracks", 1],
		["b", 36, 9, 14, 10, "armory", 1], ["b", 36, 23, 15, 11, "office", 2], ["b", 11, 47, 14, 9, "garage", 1],
		["v", "helicopter", 48, 48, 0.8, 0.15], ["v", "jeep", 34, 44, 1.57, 0.2], ["v", "armytruck", 38, 44, 1.57, 0.25], ["v", "tank", 34, 53, 0.0, 0.3], ["v", "apc", 41, 53, 0.0, 0.3], ["v", "spg", 54, 55, 1.57, 0.4], ["v", "motorcycle", 30, 38, 0.0, 0.1],
	],
}


static func name_of(id: String) -> String:
	return LIST[id]["name"] if LIST.has(id) else ""


# ---------------------------------------------------------------- 어디에 둘지 (지도를 만들 때 한 번)

## 구역 → 장소. 지도의 다른 부분이 달라지지 않게 난수를 따로 써요.
static func scatter(plan: Region) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed + 90210
	var out := {}
	for t in plan.towns:
		var c := Vector2i(t["x"], t["y"])
		var r: int = t["r"]
		var spots: Array[Vector2i] = []
		var shore: Array[Vector2i] = []
		for sy in range(c.y - r - 1, c.y + r + 2):
			for sx in range(c.x - r - 1, c.x + r + 2):
				var key := Vector2i(sx, sy)
				var k := plan.kind_at(key)
				if k == Region.WILD or k == Region.SETTLE or k == Region.START:
					continue
				if not plan.is_wet(key):
					spots.append(key)
				elif k != Region.DOWN and _half_water(plan, key):
					shore.append(key)
		_shuffle(rng, spots)
		_shuffle(rng, shore)
		for i in mini(shore.size(), [1, 1, 2, 3][t["rank"]]):
			out[shore[i]] = "port"
		for id: String in LIST:
			var info: Dictionary = LIST[id]
			if not info.has("count"):
				continue
			var want: int = info["count"][t["rank"]]
			for key in spots:
				if want <= 0:
					break
				if out.has(key) or not plan.kind_at(key) in info["on"]:
					continue
				# 공항은 도시 가장자리에 있어요.
				if id == "airport" and Vector2(key - c).length() < r * 0.65:
					continue
				out[key] = id
				want -= 1
	# 해변 가게: 대도시에서 가까운 바닷가
	var metro: Dictionary = plan.towns[0]
	var made := 0
	for i in 200:
		if made >= 5:
			break
		var sx := clampi(int(metro["x"]) + rng.randi_range(-34, 34), 2, Region.SW - 3)
		var coast := plan.coast_y(sx * Region.S + 32)
		var key := Vector2i(sx, floori(coast / Region.S))
		var inner := coast - key.y * Region.S
		if inner < 36.0 or inner > 58.0 or out.has(key) or plan.kind_at(key) != Region.WILD:
			continue
		out[key] = "beach"
		made += 1
	# 군부대는 야외 도로변에, 시작한 곳에서 멀리. 산장은 바위산에.
	var bases := 0
	var lodges := 0
	for i in 20000:
		if bases >= 4 and lodges >= 8:
			break
		var key := Vector2i(rng.randi_range(3, Region.SW - 4), rng.randi_range(3, Region.SH - 4))
		if out.has(key) or plan.kind_at(key) != Region.WILD or plan.is_wet(key):
			continue
		var road := plan.roads_at(key) != 0
		if bases < 4 and road and Vector2(key - plan.start_key).length() > 45.0:
			out[key] = "military"
			bases += 1
		elif lodges < 8 and not road and plan.rockiness(key.x * Region.S + 32, key.y * Region.S + 32) >= 6:
			out[key] = "lodge"
			lodges += 1
	return out


## 물과 땅이 알맞게 섞인 구역인지 (항구 자리)
static func _half_water(plan: Region, key: Vector2i) -> bool:
	var segs := plan.segments_near(Rect2(key.x * Region.S, key.y * Region.S, Region.S, Region.S))
	var water := 0
	for j in 5:
		for i in 5:
			if plan.water_at(key.x * Region.S + 6 + i * 13, key.y * Region.S + 6 + j * 13, segs) == 2:
				water += 1
	return water >= 4 and water <= 13


static func _shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ---------------------------------------------------------------- 짓기 (구역을 만들 때)

static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	match id:
		"port": _port(s, rng)
		"beach": _beach(s, rng)
		"lodge": _lodge(s, rng)
		_:
			for op: Array in LAYOUTS[id]:
				_do(s, rng, op)


static func _do(s: Sector, rng: RandomNumberGenerator, op: Array) -> void:
	if op[0] == "v":
		s._add_vehicle(rng, op[1], Vector2i(s.ox + op[2], s.oy + op[3]), op[4], op[5])
		return
	var r := Rect2i(s.ox + op[1], s.oy + op[2], op[3], op[4])
	match op[0]:
		"ground", "solid": s.fill_rect(r, op[5])
		"b": Buildings.build(s, rng, r, op[5], op[6])
		"trees": _trees(s, rng, r, op[5])
		"fence":
			s._fence(r)
			for g: Array in op[5]:
				s.set_tile(Vector2i(s.ox + g[0], s.oy + g[1]), ".")


static func _trees(s: Sector, rng: RandomNumberGenerator, r: Rect2i, ratio: float) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if rng.randf() < ratio:
				s.set_tile(Vector2i(x, y), "t")
			elif s.tile_at(Vector2i(x, y)) == ".":
				s.set_tile(Vector2i(x, y), ",")


## 물이 한 칸도 없는 네모인지
static func _dry(s: Sector, r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not ".,tR".contains(s.tile_at(Vector2i(x, y))):
				return false
	return true


## 항구: 땅인 자리에만 창고와 컨테이너를 놓고, 물가에 배를 띄워요.
static func _port(s: Sector, rng: RandomNumberGenerator) -> void:
	var first := true
	for gy in 4:
		for gx in 4:
			var at := Vector2i(s.ox + 5 + gx * 14, s.oy + 5 + gy * 14)
			var lot := Rect2i(at, Vector2i(12, 11))
			if not _dry(s, lot):
				continue
			if first or rng.randf() < 0.3:
				Buildings.build(s, rng, Rect2i(at, Vector2i(12, 9)), "depot" if first else "warehouse", 1)
				first = false
				continue
			for row in 3:
				for col in 2:
					if rng.randf() < 0.75:
						s.fill_rect(Rect2i(at + Vector2i(col * 6, row * 3), Vector2i(5, 2)), "#")
	var boats := 3
	for i in 400:
		if boats <= 0:
			break
		var c := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		if s.tile_at(c) != "~" or s._vehicle_near(c, 5.0):
			continue
		for dir: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			if ".:".contains(s.tile_at(c + dir)):
				s._add_vehicle(rng, "boat", c, rng.randf() * TAU, 0.15)
				boats -= 1
				break


## 해변: 모래밭 바로 위에 가게들이 늘어서요.
static func _beach(s: Sector, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var x := s.ox + 6 + i * 14
		var y := s.oy + 4
		while y < s.oy + 62 and _dry(s, Rect2i(x - 1, y, 13, 1)):
			y += 1        # 비스듬한 해안에서도 모래에 걸리지 않게, 가게 폭 전체가 땅인 데까지만
		var r := Rect2i(x, y - 10, 11, 8)
		if r.position.y < s.oy + 5 or not _dry(s, r.grow(1)):
			continue
		s.fill_rect(r.grow(1), ".")
		Buildings.build(s, rng, r, "beachshop" if i % 3 != 2 else "bar", 1)


## 산장: 바위산 한가운데의 외딴집
static func _lodge(s: Sector, rng: RandomNumberGenerator) -> void:
	var r := Rect2i(s.ox + rng.randi_range(14, 38), s.oy + rng.randi_range(14, 38), 11, 9)
	s.fill_rect(r.grow(2), ",")
	Buildings.build(s, rng, r, "lodge", 0)
