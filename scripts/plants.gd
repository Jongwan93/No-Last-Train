class_name Plants
extends RefCounted
## 공장: 저마다 만드는 것이 다르고, 실제 공장처럼 원료 창고 → 생산 줄 → 포장 → 완제품 창고 → 하역장으로 흘러요.
## 큰 도시에는 여러 구역에 걸친 단지가 있어요: 정유 단지(여섯 구역), 반도체 공장(네 구역), 제철소, 자동차 공장, 발전소(두 구역).
## sector.gd가 구역을 만들 때(다른 스레드) 불러요. 화면이나 노드를 건드리면 안 돼요.
##
## 큰 기계는 여러 칸을 차지해요. 앞 모퉁이(오른쪽 아래) 칸에 종류를 적고, 나머지 칸은 "mpart"로 두고 rot에 앞 모퉁이까지의 거리를 적어요 (dx + dy * 16).
## 바깥의 기계는 things의 "mach"(높음)와 "machlow"(낮음)예요. "m" = 종류. 그림은 앞쪽 칸마다 세로로 잘라 그려서, 옆에 선 사람과 앞뒤가 맞아요.

## 이름 → [폭, 깊이, 높이(픽셀)]. tools/art/plant_props.gd의 SIZE와 같아야 해요
const SIZE := {
	"conv": [1, 1, 40], "press": [2, 2, 70], "robot": [1, 1, 64], "cnc": [2, 1, 62], "vat": [2, 2, 72], "vatb": [2, 2, 72], "oven": [3, 2, 72], "crucible": [3, 3, 84], "filler": [2, 2, 64], "packer": [2, 1, 54],
	"sewing": [1, 1, 40], "loom": [2, 1, 54], "saw": [2, 1, 40], "lumber": [2, 1, 34], "boiler": [3, 2, 72], "rackhigh": [2, 1, 70], "forklift": [2, 1, 62], "carbody": [3, 2, 54], "carbodyr": [3, 2, 54],
	"etch": [2, 2, 64], "litho": [4, 2, 66], "stocker": [3, 1, 64], "genset": [3, 2, 60],
	"column": [2, 2, 350], "columnb": [2, 2, 250], "columnc": [2, 2, 420], "bigtank": [5, 5, 116], "sphere": [3, 3, 124], "heater": [3, 2, 220], "pipes": [1, 1, 20], "piperack": [1, 1, 76], "exch": [2, 1, 46],
	"flare": [2, 2, 450], "cooler": [3, 3, 96], "hyper": [7, 7, 290], "silo": [2, 2, 170], "chimney": [2, 2, 410], "trafo": [2, 2, 74],
}

## 공장 건물의 종류 → 무엇을 만드는지.
##   lanes = 생산 줄들. "b" = 빈 컨베이어, "b:can" = 물건이 놓인 컨베이어, "r:cnc:3" = 세 칸마다 하나씩, 나머지는 기계 하나. 컨베이어가 남는 길이를 나눠 채워요
##   side = 줄 양옆에 늘어선 것, raw = 원료, loot = 완제품 창고에서 나오는 것, wall = 벽을 따라 놓는 것
const WORKS := {
	"ramenworks": {"lanes": [["vat", "b", "oven", "b:noodle", "packer", "b:box"], ["vatb", "b:noodle", "oven", "b:noodle", "packer", "b:box"]], "raw": ["sacks", "sacks", "pallet"], "loot": "food", "wall": ["ctrl", "drums", "toolbench"], "yard": ["silo", "silo", "silo"]},
	"drinkworks": {"lanes": [["vatb", "b", "filler", "b:bottle", "b:bottle", "packer", "b:box"], ["vat", "vat", "b", "filler", "b:bottle", "packer", "b:box"]], "raw": ["pallet", "sacks", "drums"], "loot": "drinks", "wall": ["ctrl", "drums"], "yard": ["silo", "sphere", "silo"]},
	"canworks": {"lanes": [["vat", "b", "filler", "b:can", "oven", "b:can", "packer", "b:box"], ["b:can", "vatb", "b:can", "packer", "b:box"]], "raw": ["pallet", "coil", "drums"], "loot": "food", "wall": ["ctrl", "toolbench"], "yard": ["silo", "cooler", "silo"]},
	"carworks": {"lanes": [["r:carbody:4"], ["press", "b:part", "press", "b:part", "press", "b:part"], ["r:carbodyr:4"]], "side": "robot", "raw": ["coil", "pallet", "coil"], "loot": "parts", "wall": ["ctrl", "toolbench", "locker"], "yard": ["cooler", "silo"]},
	"clothworks": {"lanes": [["r:sewing:2"], ["r:loom:3"], ["r:sewing:2"], ["b:cloth", "packer", "b:box"]], "raw": ["pallet", "clothesrack"], "loot": "clothes", "wall": ["ctrl", "clothesrack", "mannequin"], "yard": ["cooler"]},
	"woodworks": {"lanes": [["lumber", "b:plank", "saw", "b:plank", "cnc", "b:plank"], ["r:saw:4"], ["lumber", "b:plank", "press", "b:plank", "packer", "b:box"]], "raw": ["lumber", "lumber", "pallet"], "loot": "planks", "wall": ["toolbench", "ctrl", "drums"], "yard": ["silo", "silo"]},
	"tvworks": {"lanes": [["cnc", "b:part", "robot", "b:tv", "robot", "b:tv", "packer", "b:box"], ["r:cnc:3"]], "side": "robot", "raw": ["pallet", "coil"], "loot": "goods", "wall": ["ctrl", "toolbench", "cabinet"], "yard": ["cooler", "cooler"]},
	"steelworks": {"lanes": [["crucible", "b:steel", "press", "b:steel", "press", "b:steel"], ["crucible", "b:steel", "press", "b:steel"]], "raw": ["coil", "coil", "drums"], "loot": "parts", "wall": ["ctrl", "drums", "toolbench"], "yard": ["silo", "chimney"]},
	"pillworks": {"lanes": [["vat", "b:pill", "cnc", "b:pill", "packer", "b:box"], ["vatb", "b:pill", "filler", "b:pill", "packer", "b:box"]], "raw": ["drums", "sacks", "pallet"], "loot": "medicine", "wall": ["ctrl", "medcart", "cabinet"], "yard": ["cooler", "silo"], "clean": true},
	"partworks": {"lanes": [["r:cnc:3"], ["press", "b:part", "cnc", "b:part", "press", "b:part"], ["r:press:4"]], "raw": ["coil", "drums", "lumber"], "loot": "parts", "wall": ["toolbench", "ctrl", "rack"], "yard": ["cooler", "silo"]},
	"chipworks": {"lanes": [["r:etch:3"], ["r:stocker:4"], ["r:etch:3"]], "raw": ["drums", "drums", "pallet"], "loot": "parts", "wall": ["ctrl"], "yard": ["cooler"], "clean": true},
	"powerhall": {"lanes": [["r:genset:5"], ["r:boiler:5"]], "raw": ["drums", "coil"], "loot": "parts", "wall": ["ctrl", "drums"], "yard": []},
}
## 구역 하나짜리 공장이 고르는 것들
const SMALL: Array[String] = ["ramenworks", "clothworks", "canworks", "woodworks", "drinkworks", "tvworks", "pillworks", "partworks", "carworks", "steelworks"]
## 공장 안의 방. 나머지 방(사무실, 화장실)은 interiors.gd가 꾸며요
const OWN: Array[String] = ["linehall", "linehalf", "rawstore", "goodstore", "boilerroom", "ctrlroom", "lockerroom", "eathall", "gownroom", "cleanhall", "yellowbay", "subfab", "bigcontrol", "worklobby"]

## 층의 틀 (layouts.gd와 같은 문법). 사무실은 하역장 반대쪽이나 현관 옆에 모여요
const FLOOR := [
	["y", 1.0, ["x", 0.23, ["y", 1.6, "rawstore", 1.0, "boilerroom"], 1.0, "+linehall", 0.25, "goodstore"], 6, ["x", 0.7, "bath", 1.1, "lockerroom", 1.0, "+worklobby", 1.0, "office", 1.2, "eathall", 0.9, "ctrlroom"]],
	["x", 9, ["y", 1.0, "+worklobby", 1.0, "office", 0.7, "bath", 1.0, "lockerroom"], 1.0, ["y", 1.0, "+linehall", 10, ["x", 1.0, "rawstore", 0.5, "boilerroom", 1.3, "goodstore"]]],
	["y", 10, ["x", 1.0, "rawstore", 0.6, "ctrlroom", 1.4, "goodstore"], 1.0, "+linehall", 5, ["x", 1.0, "office", 0.6, "bath", 1.0, "+worklobby", 1.0, "lockerroom", 1.0, "eathall"]],
	["x", 1.3, ["y", 1.0, "+linehall", 7, ["x", 0.6, "boilerroom", 0.6, "ctrlroom", 1.0, "+worklobby", 0.8, "office"]], 0.9, ["y", 1.0, "linehalf", 1.2, "goodstore"], 7, ["y", 1.4, "rawstore", 1.0, "lockerroom", 0.7, "bath"]],
]
## 좁은 공장 (공단의 작은 구획)
const FLOOR_SMALL := [
	["x", 1.0, "+linehall", 0.42, ["y", 1.3, "goodstore", 1.0, "office"]],
	["y", 1.0, "+linehall", 4, ["x", 1.0, "rawstore", 0.8, "office", 1.0, "goodstore"]],
	["x", 0.35, ["y", 1.0, "rawstore", 0.8, "ctrlroom"], 1.0, "+linehall"],
	["x", 5, ["y", 1.0, "office", 0.8, "bath", 1.0, "lockerroom"], 1.0, ["y", 1.0, "+linehall", 0.6, "goodstore"]],
]
const FLOOR_STEEL := [
	["x", 0.18, ["y", 1.0, "rawstore", 0.6, "ctrlroom"], 1.0, "+linehall", 0.2, ["y", 1.0, "goodstore", 0.4, "lockerroom", 0.4, "+worklobby"]],
	["y", 7, ["x", 0.8, "+worklobby", 1.0, "ctrlroom", 0.8, "lockerroom", 1.2, "rawstore"], 1.0, "+linehall", 8, "goodstore"],
]
const FLOOR_POWER := [
	["y", 1.0, "+linehall", 9, ["x", 1.4, "bigcontrol", 0.7, "+worklobby", 0.7, "office", 0.5, "bath", 0.9, "rawstore"]],
]
## 반도체 공장. 1층은 배관과 펌프가 깔린 아래층, 2층이 청정실이에요
const FLOOR_CHIP := [
	["y", 7, ["x", 4, "+corridor", 1.0, "+worklobby", 0.9, "lockerroom", 1.0, "eathall", 0.8, "office"], 1.0, "+subfab", 9, ["x", 1.2, "rawstore", 0.8, "boilerroom", 1.0, "ctrlroom"]],
]
const FLOOR_CHIP_UP := [
	["y", 6, ["x", 4, "+corridor", 1.0, "gownroom", 1.0, "ctrlroom", 0.8, "office"], 1.0, ["x", 1.6, "+cleanhall", 1.0, "yellowbay"]],
]

## 여러 구역에 걸친 단지: 조각 → 왼쪽 위 구역에서 떨어진 거리
const REFINERY := {"refi_a": Vector2i(0, 0), "refi_b": Vector2i(1, 0), "refi_c": Vector2i(2, 0), "refi_d": Vector2i(0, 1), "refi_e": Vector2i(1, 1), "refi_f": Vector2i(2, 1)}
const CHIPS := {"chip_a": Vector2i(0, 0), "chip_b": Vector2i(1, 0), "chip_c": Vector2i(0, 1), "chip_d": Vector2i(1, 1)}
const STEEL := {"steel_a": Vector2i(0, 0), "steel_b": Vector2i(1, 0)}
const AUTO := {"auto_a": Vector2i(0, 0), "auto_b": Vector2i(1, 0)}
const POWER := {"power_a": Vector2i(0, 0), "power_b": Vector2i(1, 0)}
const HALFREF := {"refi_g": Vector2i(0, 0), "refi_h": Vector2i(1, 0)}      # 작은 정유소


static func is_works(type: String) -> bool:
	return WORKS.has(type) or type == "factory"


## 이 기계가 놓이는 칸 수. lay 1이면 가로세로를 바꿔요
static func span(id: String, lay: int) -> Vector2i:
	var s := box(id)
	return Vector2i(s[0], s[1]) if lay == 0 else Vector2i(s[1], s[0])


static func has(id: String) -> bool:
	return SIZE.has(id.get_slice("_", 0)) or Themes.SIZE.has(id)


## 이 가구를 큰 기계 그림으로 그리는지. 가구의 cooler는 가게의 음료 냉장고고, 기계의 cooler는 공장 마당의 냉각탑이에요
static func is_machine(type: String) -> bool:
	return type != "cooler" and has(type)


## [폭, 깊이, 높이]. 도시의 명물은 themes.gd에 있어요
static func box(id: String) -> Array:
	return Themes.SIZE[id] if Themes.SIZE.has(id) else SIZE.get(id.get_slice("_", 0), [1, 1, 60])      # 없어진 것이 옛 저장에 남아 있기도 해요


## 가구 f가 큰 기계의 일부면 앞 모퉁이 칸
static func root(cell: Vector2i, f: Dictionary) -> Vector2i:
	return cell + Vector2i(int(f["rot"]) & 15, int(f["rot"]) >> 4) if f.get("type", "") == "mpart" else cell


# ---------------------------------------------------------------- 어디에 있는지 (region.gd → places.gd의 beyond)

## 큰 단지들의 자리: 대도시에 정유 단지와 반도체 공장, 그다음 도시마다 하나씩 돌아가며
static func scatter(plan: Region) -> void:
	_site(plan, plan.towns[0], REFINERY, 0.0)
	_site(plan, plan.towns[0], CHIPS, 0.9)
	_site(plan, plan.towns[0], POWER, -0.8)
	var n := 0
	for i in range(1, plan.towns.size()):
		if int(plan.towns[i].get("rank", 0)) == 2:
			_site(plan, plan.towns[i], [STEEL, AUTO, POWER, HALFREF][n % 4], 0.0)
			n += 1


## 도시의 공단 쪽 (turn만큼 돌아간 쪽) 가장자리에서 조각들이 다 들어가는 자리
static func _site(plan: Region, t: Dictionary, parts: Dictionary, turn: float) -> void:
	var c := Vector2(t["x"], t["y"])
	var r: int = t["r"]
	var goal := c + Vector2.from_angle(float(t["ind"]) + turn) * r * 0.8
	var best := INF
	var pick := Vector2i(-1, -1)
	for sy in range(int(c.y) - r - 4, int(c.y) + r + 5):
		for sx in range(int(c.x) - r - 4, int(c.x) + r + 5):
			var key := Vector2i(sx, sy)
			var d := (Vector2(key) + Vector2(parts.values()[-1]) * 0.5).distance_to(goal)
			if d >= best:
				continue
			var fits := true
			var street := false
			for id: String in parts:
				var k: Vector2i = key + parts[id]
				if k.x < 3 or k.y < 3 or k.x > Region.SW - 4 or k.y > Region.SH - 4 or plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.ash_at(k) > 0 \
						or not plan.kind_at(k) in [Region.IND, Region.WILD, Region.RES, Region.COM] or plan.is_wet(k) or plan.dense_at(k) > 0:
					fits = false
					break
				street = street or plan.roads_at(k) != 0
			if fits and street:
				best = d
				pick = key
	if pick.x < 0:
		return
	for id: String in parts:
		var k: Vector2i = pick + parts[id]
		plan.places[k] = id
		plan.roads[k.y * Region.SW + k.x] &= ~int(Places.CUT.get(id, 0))


# ---------------------------------------------------------------- 구역 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	match id:
		"factory": _one(s, rng)
		"chip_a", "chip_b", "chip_c", "chip_d": _chips(s, rng, id)
		"steel_a", "steel_b", "auto_a", "auto_b": _twin(s, rng, id)
		"power_a", "power_b": _power(s, rng, id)
		_: _refinery(s, rng, id)


static func _at(s: Sector, x: int, y: int) -> Vector2i:
	return Vector2i(s.ox + x, s.oy + y)


## 울타리. open = 이웃 조각과 이어져서 비워 두는 쪽 (1 서, 2 북, 4 동, 8 남), gates = 문을 낼 쪽
static func _yard(s: Sector, open: int, gates: int) -> void:
	var x0 := 0 if open & 1 else 4
	var y0 := 0 if open & 2 else 4
	var x1 := 64 if open & 4 else 62
	var y1 := 64 if open & 8 else 62
	s.fill_rect(Rect2i(s.ox + x0, s.oy + y0, x1 - x0, y1 - y0), ".")
	for i in range(5, 61) if not open & 3 else range(0, 64):
		for e: Array in [[1, 5, i], [2, i, 5], [4, 60, i], [8, i, 60]]:
			var c := Vector2i(e[1], e[2])
			if open & e[0] or c.x < (0 if open & 1 else 5) or c.x > (63 if open & 4 else 60) or c.y < (0 if open & 2 else 5) or c.y > (63 if open & 8 else 60):
				continue
			if gates & e[0] and i >= 30 and i <= 33:
				continue
			s.set_tile(_at(s, c.x, c.y), "F")


## 구역 하나짜리 공장: 아주 넓은 한 채, 하역장, 마당의 탱크와 굴뚝
static func _one(s: Sector, rng: RandomNumberGenerator) -> void:
	var type := SMALL[posmod(s.key.x * 3 + s.key.y * 7 + rng.randi_range(0, 1), SMALL.size())]
	_yard(s, 0, 15)
	var work: Dictionary = WORKS[type]
	var low := rng.randf() < 0.5                   # 건물이 아래쪽에 있는지
	var size := Vector2i(rng.randi_range(42, 50), rng.randi_range(29, 34))
	var x := 7 if rng.randf() < 0.5 else 59 - size.x
	var at := Vector2i(x, 58 - size.y if low else 8)
	Buildings.build(s, rng, Rect2i(_at(s, at.x, at.y), size), type, 1)
	# 하역장: 트럭이 건물에 뒤를 대고 서요
	var y := at.y - 4 if low else at.y + size.y + 3
	for i in 5:
		var kind: String = ["truck", "truck", "van", "dump", "truck"][(i + s.key.x) % 5]
		if rng.randf() < 0.7:
			s._add_vehicle(rng, kind, _at(s, x + 5 + i * 5, y), PI * 0.5, 0.35)
	# 마당 끝에 줄지어 선 것들
	var far := 7 if low else 57
	var from := 40 if x < 20 else 9
	for id: String in work["yard"]:
		var size2 := span(id, 0)
		put(s, _at(s, from, far if low else far - size2.y + 1), id, 0)
		from += size2.x + 1
	for i in rng.randi_range(2, 4):
		put(s, _at(s, rng.randi_range(8, 54), (12 if low else 50) + rng.randi_range(0, 4)), "forklift", rng.randi_range(0, 1))
	put(s, _at(s, 57, 9 if low else 47), "trafo", 0)
	for i in 4:
		s._add_vehicle(rng, "any", _at(s, 12 + i * 4, 17 if low else 53), PI * 0.5, 0.3)


## 두 구역에 걸친 제철소와 자동차 공장: 구역마다 아주 긴 건물이 있고 경계에서 이어져요
static func _twin(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var left := id.ends_with("_a")
	_yard(s, 4 if left else 1, 11 if left else 14)
	var type := "steelworks" if id.begins_with("steel") else "carworks"
	Buildings.build(s, rng, Rect2i(_at(s, 8 if left else 0, 8), Vector2i(56, 36)), type, 1)
	_through(s, _at(s, 63 if left else 0, 26), Vector2i.RIGHT if left else Vector2i.LEFT)
	_through(s, _at(s, 63 if left else 0, 27), Vector2i.RIGHT if left else Vector2i.LEFT)
	var row: Array = ["chimney", "silo", "silo", "chimney", "cooler", "silo"] if type == "steelworks" else ["cooler", "silo", "cooler"]
	var x := 10 if left else 6
	for m: String in row:
		put(s, _at(s, x, 57 - span(m, 0).y), m, 0)
		x += span(m, 0).x + 2
	if type == "carworks":
		# 다 만든 차들이 줄지어 서 있는 마당
		for j in 2:
			for i in 9:
				if rng.randf() < 0.75:
					s._add_vehicle(rng, ["compact", "car", "suv"][(i + j) % 3], _at(s, 27 + i * 3, 49 + j * 6), PI * 0.5, 0.12)
	else:
		for i in 14:
			put(s, _at(s, 34 + (i % 7) * 3, 49 + i / 7 * 3), "pipes", i & 1)
		for i in 3:
			s._add_vehicle(rng, "dump", _at(s, 14 + i * 6, 48), 0.0, 0.3)
	for i in 3:
		put(s, _at(s, rng.randi_range(8, 54), 46 + rng.randi_range(0, 2)), "forklift", rng.randi_range(0, 1))


## 화력발전소: 터빈 건물과 굴뚝, 옆 구역에는 냉각탑과 변전소
static func _power(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var left := id.ends_with("_a")
	_yard(s, 4 if left else 1, 11 if left else 14)
	if left:
		Buildings.build(s, rng, Rect2i(_at(s, 8, 9), Vector2i(48, 30)), "powerhall", 1)
		for i in 3:
			put(s, _at(s, 12 + i * 14, 43), "chimney", 0)
			put(s, _at(s, 17 + i * 14, 43), "heater", 0)
		for i in 4:
			put(s, _at(s, 10 + i * 4, 55), "silo", 0)
		_run(s, "piperack", 0, 63, 49)
		for i in 3:
			s._add_vehicle(rng, ["dump", "truck", "pickup"][i], _at(s, 36 + i * 7, 55), 0.0, 0.3)
	else:
		put(s, _at(s, 8, 9), "hyper", 0)
		put(s, _at(s, 22, 9), "hyper", 0)
		put(s, _at(s, 8, 24), "hyper", 0)
		put(s, _at(s, 22, 24), "hyper", 0)
		_run(s, "piperack", 0, 34, 49)
		for i in 15:
			put(s, _at(s, 38 + i % 5 * 4, 12 + i / 5 * 6), "trafo", (i / 5) & 1)
		put(s, _at(s, 40, 36), "bigtank", 0)
		put(s, _at(s, 48, 36), "bigtank", 0)
		for i in 5:
			put(s, _at(s, 8 + i * 5, 54), "exch", 0)
		Buildings.build(s, rng, Rect2i(_at(s, 42, 47), Vector2i(12, 9)), "office", 2)


## 반도체 공장: 청정실 건물 두 채가 이어지고, 앞쪽에 연구동과 설비 마당
static func _chips(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	match id:
		"chip_a", "chip_b":
			var left := id == "chip_a"
			_yard(s, 12 if left else 9, 3 if left else 6)
			Buildings.build(s, rng, Rect2i(_at(s, 8 if left else 0, 9), Vector2i(56, 42)), "chipworks", 2)
			for y: int in [32, 33]:
				_through(s, _at(s, 63 if left else 0, y), Vector2i.RIGHT if left else Vector2i.LEFT)
			for i in 6:
				put(s, _at(s, 10 + i * 8, 55), "silo" if i % 2 else "cooler", 0)
			_run(s, "piperack", 8 if left else 0, 63 if left else 55, 53)
		"chip_c":
			_yard(s, 6, 9)
			Buildings.build(s, rng, Rect2i(_at(s, 9, 8), Vector2i(30, 18)), "chipoffice", 5)
			for i in 18:
				if rng.randf() < 0.6:
					s._add_vehicle(rng, "any", _at(s, 11 + (i % 9) * 5, 38 + i / 9 * 10), PI * 0.5, 0.25)
			Places._trees(s, rng, Rect2i(_at(s, 44, 8), Vector2i(14, 20)), 0.2)
		_:
			_yard(s, 3, 12)
			for i in 8:
				put(s, _at(s, 8 + i % 4 * 5, 8 + i / 4 * 5), "cooler", 0)
			for i in 3:
				put(s, _at(s, 32 + i * 5, 8), "sphere", 0)
				put(s, _at(s, 32 + i * 5, 14), "vat", 0)
			for i in 6:
				put(s, _at(s, 8 + i * 3, 21), "trafo", 0)
			Buildings.build(s, rng, Rect2i(_at(s, 8, 30), Vector2i(34, 22)), "depot", 1)
			for i in 4:
				s._add_vehicle(rng, "truck", _at(s, 46, 32 + i * 5), 0.0, 0.3)


## 정유 단지의 한 구역
static func _refinery(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var part := id[-1]
	var open: int = {"a": 12, "b": 13, "c": 9, "d": 6, "e": 7, "f": 3, "g": 4, "h": 1}[part]
	var gates: int = 15 & ~open
	_yard(s, open, gates)
	var x0 := 0 if open & 1 else 8
	var x1 := 63 if open & 4 else 56
	match part:
		"a", "b", "h":
			# 증류탑과 가열로가 배관 다리를 따라 늘어선 공정 구역
			_run(s, "piperack", x0, x1, 21)
			_run(s, "piperack", x0, x1, 43)
			_down(s, 31, 22, 42)
			for y: int in [11, 26, 48]:
				var x := maxi(x0 + 1, 3)
				while x < x1 - 9:
					_unit(s, rng, x, y, rng.randi_range(0, 5))
					x += 11
					if x > 26 and x < 35:
						x = 35              # 가운데 길
		"c":
			put(s, _at(s, 48, 10), "flare", 0)
			put(s, _at(s, 40, 16), "flare", 0)
			for i in 6:
				put(s, _at(s, 6 + i % 3 * 7, 9 + i / 3 * 7), "sphere", 0)
			_run(s, "piperack", 0, 50, 24)
			_run(s, "pipes", 0, 46, 27)
			for i in 6:
				put(s, _at(s, 6 + i % 3 * 5, 32 + i / 3 * 6), "cooler", 0)
			for i in 6:
				put(s, _at(s, 30 + i % 3 * 8, 34 + i / 3 * 9), "bigtank", 0)
			_run(s, "pipes", 0, 26, 50)
		"d", "g":
			Buildings.build(s, rng, Rect2i(_at(s, 9, 40), Vector2i(20, 15)), "refinery", 3)
			_run(s, "piperack", 8, x1, 9)
			# 기름을 싣는 곳: 배관 밑에 트럭이 늘어서요
			for i in 4:
				_down(s, 12 + i * 7, 14, 24)
				if rng.randf() < 0.8:
					s._add_vehicle(rng, "truck", _at(s, 15 + i * 7, 19), PI * 0.5, 0.35)
			for i in 6:
				put(s, _at(s, 40 + i % 3 * 7, 14 + i / 3 * 8), "bigtank", 0)
			for i in 4:
				put(s, _at(s, 36 + i * 5, 34), ["heater", "column", "columnb", "heater"][i], 0)
			_run(s, "pipes", 34, x1, 38)
			for i in 6:
				s._add_vehicle(rng, "any", _at(s, 34 + i * 4, 53), PI * 0.5, 0.3)
		_:
			# 저장 탱크가 바둑판으로 늘어선 구역. 줄 사이로 배관이 지나가요
			for j in 6:
				for i in 7:
					var c := Vector2i(x0 + 3 + i * 8, 6 + j * 9)
					if c.x + 5 < x1 and c.y + 5 < 60 and (i != 3 or part == "f") and rng.randf() < 0.94:
						put(s, _at(s, c.x, c.y), "bigtank", 0)
			for j in 3:
				_run(s, "pipes", x0, x1, 12 + j * 18)


## 공정 하나 (10 x 9칸 안)
static func _unit(s: Sector, rng: RandomNumberGenerator, x: int, y: int, kind: int) -> void:
	var list: Array = [
		[["columnc", 0, 0], ["column", 4, 0], ["exch", 0, 4], ["exch", 3, 4], ["vat", 7, 0], ["exch", 0, 6]],
		[["heater", 0, 0], ["columnb", 5, 0], ["exch", 5, 4], ["exch", 0, 4], ["vatb", 8, 4]],
		[["cooler", 0, 0], ["cooler", 4, 0], ["pipes", 0, 5], ["pipes", 1, 5], ["pipes", 2, 5], ["exch", 4, 5], ["exch", 7, 5]],
		[["columnb", 0, 0], ["columnb", 3, 0], ["columnc", 6, 1], ["vat", 0, 4], ["vat", 3, 4], ["exch", 6, 5]],
		[["sphere", 0, 0], ["column", 5, 0], ["exch", 0, 5], ["exch", 3, 5], ["exch", 6, 5], ["exch", 6, 3]],
		[["heater", 0, 0], ["heater", 4, 0], ["column", 8, 0], ["vatb", 0, 4], ["exch", 3, 4], ["exch", 6, 4], ["exch", 3, 6]],
	][kind]
	for e: Array in list:
		put(s, _at(s, x + e[1], y + e[2]), e[0], 0)


## 배관을 가로로 길게. 여섯 칸마다 두 칸은 밑으로 지나갈 수 있어요
static func _run(s: Sector, id: String, from: int, to: int, y: int) -> void:
	for x in range(from, to + 1):
		var c := _at(s, x, y)
		if id == "piperack" and x % 8 in [6, 7] or id == "pipes" and x % 12 in [10, 11]:
			if id == "piperack" and s.is_open(c) and not s.things.has(c):
				s.things[c] = {"id": "machover", "rot": 0, "m": id}
			continue
		put(s, c, id, 0)


static func _down(s: Sector, x: int, from: int, to: int) -> void:
	for y in range(from, to + 1):
		var c := _at(s, x, y)
		if y % 8 in [6, 7]:
			if s.is_open(c) and not s.things.has(c):
				s.things[c] = {"id": "machover", "rot": 1, "m": "piperack"}
			continue
		put(s, c, "piperack", 1)


## 바깥에 기계 하나. cell = 왼쪽 위 칸. 자리가 없으면 안 놓아요
static func put(s: Sector, cell: Vector2i, id: String, lay := 0) -> bool:
	var size := span(id, lay)
	for y in size.y:
		for x in size.x:
			var c := cell + Vector2i(x, y)
			if not s.is_open(c) or s.things.has(c) or s.loot.has(Vector3i(c.x, c.y, 0)) or s._vehicle_near(c, 2.0) or s.sealed(c):
				return false
	var main := cell + size - Vector2i.ONE
	if not Traces.put(s, main, "mach" if int(box(id)[2]) > 60 else "machlow", lay, {"m": id}):
		return false
	for y in size.y:
		for x in size.x:
			if cell + Vector2i(x, y) != main:
				Traces.put(s, cell + Vector2i(x, y), "part", 0, {"of": [main.x, main.y]})
	return true


# ---------------------------------------------------------------- 건물 안

## 이 층의 틀들 (layouts.gd). 공장이 아니면 빈 목록
static func pool(b: Dictionary, k: int) -> Array:
	match b["type"]:
		"chipworks": return FLOOR_CHIP if k == 0 else FLOOR_CHIP_UP
		"steelworks", "carworks": return FLOOR_STEEL if int(b["w"]) > 50 else (FLOOR if mini(b["w"], b["h"]) >= 24 else FLOOR_SMALL)
		"powerhall": return FLOOR_POWER
		"castle": return [Themes.CASTLE[mini(k, Themes.CASTLE.size() - 1)]]
	if not is_works(b["type"]):
		return []
	return FLOOR if mini(b["w"], b["h"]) >= 24 else FLOOR_SMALL


## 방 하나를 꾸며요. 공장의 방이 아니면 false
static func fill(w: Sector, rng: RandomNumberGenerator, b: Dictionary, room: Rect2i, kind: String, gaps: Dictionary) -> bool:
	if not kind in OWN:
		return false
	var work: Dictionary = WORKS.get(b["type"], WORKS["partworks"])
	var home := Buildings.rect_of(b)
	match kind:
		"linehall", "linehalf":
			_lines(w, rng, home, room, gaps, work["lanes"], work.get("side", ""), 1 if kind == "linehalf" else 0)
			_wall(w, rng, home, room, gaps, work["wall"], 9)
			_scatter(w, rng, home, room, gaps, "forklift", room.get_area() / 260)
		"cleanhall":
			_lines(w, rng, home, room, gaps, work["lanes"], "", 0)
			_wall(w, rng, home, room, gaps, ["ctrl"], 7)
		"yellowbay":
			_lines(w, rng, home, room, gaps, [["r:litho:6"], ["r:stocker:5"]], "", 0)
			_wall(w, rng, home, room, gaps, ["ctrl"], 6)
		"subfab":
			_lines(w, rng, home, room, gaps, [["r:vatb:4"], ["r:genset:5"], ["r:cnc:4"], ["r:vat:4"]], "", 0)
			_wall(w, rng, home, room, gaps, ["drums", "ctrl", "toolbench"], 5)
		"goodstore": _store(w, rng, home, room, gaps, work["loot"], [])
		"rawstore": _store(w, rng, home, room, gaps, "", work["raw"])
		"boilerroom":
			_lines(w, rng, home, room, gaps, [["r:boiler:5"], ["r:genset:5"]], "", 0)
			_wall(w, rng, home, room, gaps, ["ctrl", "drums"], 4)
		"ctrlroom", "bigcontrol":
			Interiors._line(w, rng, home, room, gaps, "N", ["ctrl"], 0)
			Interiors._line(w, rng, home, room, gaps, "W", ["ctrl"] if kind == "bigcontrol" else ["cabinet", "ctrl"], 0)
			Interiors._pairs(w, rng, home, room, gaps, "cubicle")
		"worklobby":
			Interiors._line(w, rng, home, room, gaps, "N", ["loungesofa", "loungesofa", "plant"], 3)
			Interiors._by_door(w, rng, home, room, gaps, "reception", 2)
			Interiors._line(w, rng, home, room, gaps, "E", ["drinkmachine", "cabinet", "plant"], 3)
		"lockerroom":
			for side: String in ["N", "W", "E"]:
				Interiors._line(w, rng, home, room, gaps, side, ["locker"], 8)
			Interiors._rows(w, rng, home, room, gaps, ["bench"], 3)
		"gownroom":
			for side: String in ["N", "W", "E"]:
				Interiors._line(w, rng, home, room, gaps, side, ["gowns"], 0)
			Interiors._rows(w, rng, home, room, gaps, ["bench"], 3)
		"eathall":
			Interiors._line(w, rng, home, room, gaps, "N", ["counter", "drinkmachine", "stove", "counter", "sink"], 6)
			Interiors._grid(w, rng, home, room, gaps, ["dinetable"], 2, 2, 1, 0, 2)
	return true


## 큰 기계를 놓을 칸들이 다 비었는지. 문 앞도 비워 둬요
static func _free(w: Sector, c: Vector2i, size: Vector2i, gaps: Dictionary) -> bool:
	for y in size.y:
		for x in size.x:
			var at := c + Vector2i(x, y)
			if w.tile_at(at) != "f" or gaps.has(at):
				return false
			for d in WorldMap.DIRS:
				if gaps.has(at + d):
					return false
			# 얇은 벽이 가로지르면 안 돼요
			if x > 0 and w.walled(at, WorldMap.DIRS.find(Vector2i.LEFT)) or y > 0 and w.walled(at, WorldMap.DIRS.find(Vector2i.UP)):
				return false
	return true


## 기계 하나를 가구로 놓아요 (길이 막히는지는 안 봐요). 놓은 칸들을 돌려줘요
static func _drop(w: Sector, rng: RandomNumberGenerator, c: Vector2i, id: String, lay: int, loot := "") -> Array[Vector2i]:
	var size := span(id, lay)
	var main := c + size - Vector2i.ONE
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var at := c + Vector2i(x, y)
			out.append(at)
			w.set_tile(at, "u")
			w.furniture[at] = {"type": "mpart", "rot": main.x - at.x + (main.y - at.y) * 16, "items": {}, "searched": true}
	var kind: String = loot if loot != "" else Buildings.FURNITURE[id]["loot"]
	w.furniture[main] = {"type": id, "rot": lay, "items": Buildings.roll(rng, kind, w.tier) if kind != "" and rng.randf() < Buildings.left_over(w.tier) * 0.6 else {}, "searched": kind == ""}
	return out


static func _undo(w: Sector, cells: Array[Vector2i]) -> void:
	for c in cells:
		w.set_tile(c, "f")
		w.furniture.erase(c)


## 옆 구역의 건물로 이어지는 문. 문에서 빈 바닥이 나올 때까지 앞을 가린 것을 (기계면 통째로) 치워요
static func _through(s: Sector, c: Vector2i, out: Vector2i) -> void:
	for k in 8:
		var at := c - out * k
		var one: Dictionary = s.furniture.get(at, {})
		if one.is_empty():
			if k > 0:
				break
			continue
		var main := root(at, one)
		var size := span(s.furniture[main]["type"], int(s.furniture[main]["rot"])) if has(s.furniture[main]["type"]) else Vector2i.ONE
		for y in size.y:
			for x in size.x:
				s.set_tile(main - Vector2i(x, y), "f")
				s.furniture.erase(main - Vector2i(x, y))
	Places._open_wall(s, c, out)


## 방금 놓은 칸들 때문에 길이 끊기지 않았는지. 가까운 데만 돌아서 다 이어지면 건물 전체를 볼 것도 없어요
static func _joined(w: Sector, home: Rect2i, cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return true
	var box := Rect2i(cells[0], Vector2i.ONE)
	for c in cells:
		box = box.merge(Rect2i(c, Vector2i.ONE))
	box = box.grow(3).intersection(home)
	var touch := {}
	for c in cells:
		for k in 4:
			var nb: Vector2i = c + WorldMap.DIRS[k]
			if box.has_point(nb) and "fod".contains(w.tile_at(nb)) and not w.walled(c, k):
				touch[nb] = true
	if touch.is_empty():
		return true
	var queue: Array[Vector2i] = [touch.keys()[0]]
	var seen := {queue[0]: true}
	var left := touch.size() - 1
	var head := 0
	while head < queue.size() and left > 0:
		var c := queue[head]
		head += 1
		for k in 4:
			var nb: Vector2i = c + WorldMap.DIRS[k]
			if not seen.has(nb) and box.has_point(nb) and "fod".contains(w.tile_at(nb)) and not w.walled(c, k):
				seen[nb] = true
				queue.append(nb)
				left -= int(touch.has(nb))
	return left == 0 or Buildings._all_reachable(w, home)


static func _set_one(w: Sector, rng: RandomNumberGenerator, home: Rect2i, gaps: Dictionary, c: Vector2i, id: String, lay: int, loot := "") -> bool:
	var size := span(id, lay)
	if not _free(w, c, size, gaps):
		return false
	var cells := _drop(w, rng, c, id, lay, loot)
	if not _joined(w, home, cells):
		_undo(w, cells)
		return false
	return true


## 생산 줄들. 긴 쪽을 따라 나란히 깔고 사이에 통로를 둬요
static func _lines(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary, lanes: Array, side: String, first: int) -> void:
	var turn := room.size.y > room.size.x
	var long := maxi(room.size.x, room.size.y)
	var deep := mini(room.size.x, room.size.y)
	var v := 2 if deep >= 7 else 1
	var n := first + rng.randi_range(0, lanes.size() - 1)
	var flip := rng.randf() < 0.5
	while v < deep - 1:
		var lane: Array = lanes[n % lanes.size()]
		n += 1
		var arms := side != "" and lane.size() > 0 and String(lane[0]).begins_with("r:car")
		var thick := 1
		for e: String in lane:
			if not e.begins_with("b"):
				thick = maxi(thick, span(e.get_slice(":", 1) if e.begins_with("r:") else e, 0).y)
		if v + thick + (2 if arms else 0) > deep - 1:
			if thick == 1:
				return
			n += 1
			lane = ["b", "b:box"] if lanes[0].size() > 1 else [lanes[0][0]] if span(String(lanes[0][0]).get_slice(":", 1), 0).y == 1 else []
			thick = 1
			arms = false
			if lane.is_empty() or v + 1 > deep - 1:
				return
		_lane(w, rng, home, room, gaps, lane, v, thick, side if arms else "", turn, long, flip)
		v += thick + (2 if arms else 0) + 2


static func _lane(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary, lane: Array, v: int, thick: int, side: String, turn: bool, long: int, flip: bool) -> void:
	var lay := 1 if turn else 0
	var fixed := 0
	var soft := 0
	for e: String in lane:
		if e.begins_with("b") or e.begins_with("r:"):
			soft += 1
		else:
			fixed += span(e, 0).x
	var from := 2
	var room_left := long - 4 - fixed
	if soft == 0 or room_left < soft:
		room_left = maxi(room_left, 0)
	var cells: Array[Vector2i] = []
	var drops: Array[Array] = []                # [u, v, 이름]
	var u := from
	var cross := long / 2 + rng.randi_range(-2, 2)       # 가운데쯤 건너가는 길
	var made := 0
	for i in lane.size():
		var e: String = lane[i]
		if e.begins_with("b") or e.begins_with("r:"):
			var share := room_left / maxi(soft - made, 1)
			made += 1
			room_left -= share
			if e.begins_with("r:"):
				var id := e.get_slice(":", 1)
				var step := maxi(int(e.get_slice(":", 2)), span(id, 0).x)
				var x := 0
				while x + span(id, 0).x <= share:
					drops.append([u + x, v + (1 if side != "" else 0), id])
					if side != "":
						drops.append([u + x + 1, v, side])
						drops.append([u + x + 1, v + thick + 1, side])
					x += step
			else:
				var id := "conv" if e == "b" else "conv_" + e.get_slice(":", 1)
				for x in share:
					if long > 16 and u + x in [cross, cross + 1]:
						continue
					# 물건은 띄엄띄엄 남아 있어요
					drops.append([u + x, v + (thick - 1) / 2, id if rng.randf() < 0.72 else "conv"])
			u += share
		else:
			drops.append([u, v + (thick - span(e, 0).y) / 2, e])
			u += span(e, 0).x
	for d in drops:
		var id: String = d[2]
		var size := span(id, 0)
		var at_u: int = long - int(d[0]) - size.x if flip else int(d[0])
		var c := room.position + (Vector2i(d[1], at_u) if turn else Vector2i(at_u, d[1]))
		if room.encloses(Rect2i(c, span(id, lay))) and _free(w, c, span(id, lay), gaps):
			cells.append_array(_drop(w, rng, c, id, lay))
	if not _joined(w, home, cells):
		_undo(w, cells)


## 창고: 높은 선반이 등을 맞대고 줄지어 서고, 사이로 지게차가 다녀요. raw가 있으면 바닥에 쌓은 원료가 섞여요
static func _store(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary, loot: String, raw: Array) -> void:
	var turn := room.size.y > room.size.x
	var long := maxi(room.size.x, room.size.y)
	var deep := mini(room.size.x, room.size.y)
	var lay := 1 if turn else 0
	var v := 0
	var row := 0
	while v < deep:
		var cells: Array[Vector2i] = []
		var u := 1
		while u + 2 <= long - 1:
			if u % 11 >= 9:
				u += 1
				continue                    # 가로지르는 통로
			var pile: bool = not raw.is_empty() and row % 3 != 0
			if pile:
				var id: String = raw[(row + u / 4) % raw.size()]
				var wide := span(id, 0).x if has(id) else 1
				var c := room.position + (Vector2i(v, u) if turn else Vector2i(u, v))
				if rng.randf() < 0.8 and _free(w, c, span(id, lay) if has(id) else Vector2i.ONE, gaps):
					if has(id):
						cells.append_array(_drop(w, rng, c, id, lay))
					else:
						w.set_tile(c, "u")
						var kind: String = Buildings.FURNITURE[id]["loot"]
						w.furniture[c] = {"type": id, "rot": (1 if turn else 0), "items": Buildings.roll(rng, kind, w.tier) if kind != "" and rng.randf() < Buildings.left_over(w.tier) * 0.5 else {}, "searched": kind == ""}
						cells.append(c)
				u += wide
				continue
			var c2 := room.position + (Vector2i(v, u) if turn else Vector2i(u, v))
			if rng.randf() < 0.93 and _free(w, c2, span("rackhigh", lay), gaps):
				cells.append_array(_drop(w, rng, c2, "rackhigh", lay, loot))
			u += 2
		if not _joined(w, home, cells):
			_undo(w, cells)
		# 벽에 붙은 한 줄, 통로, 등을 맞댄 두 줄, 통로
		v += 3 if row % 2 == 0 else 1
		row += 1
	_scatter(w, rng, home, room, gaps, "forklift", 1 + room.get_area() / 150)


## 빈 곳 아무 데나 몇 개
static func _scatter(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary, id: String, count: int) -> void:
	for i in count * 8:
		if count <= 0:
			return
		var lay := rng.randi_range(0, 1)
		var size := span(id, lay)
		if room.size.x < size.x + 2 or room.size.y < size.y + 2:
			return
		var c := room.position + Vector2i(rng.randi_range(1, room.size.x - size.x - 1), rng.randi_range(1, room.size.y - size.y - 1))
		if _set_one(w, rng, home, gaps, c, id, lay):
			count -= 1


## 뒤쪽 두 벽을 따라 드문드문
static func _wall(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary, ids: Array, step: int) -> void:
	var n := rng.randi_range(0, ids.size() - 1)
	for side: String in ["N", "W"]:
		var all := Interiors._side(w, room, side)
		for i in range(1, all.size(), step):
			for j in 2:
				if i + j < all.size() and Interiors._try(w, rng, home, gaps, all[i + j], ids[(n + j / 2) % ids.size()], Interiors.ROT[side]):
					pass
			n += 1


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

## 앞 모퉁이가 main인 기계에서 cell 앞을 지나는 세로 띠만 그려요. at = 큰 그림의 가운데 바닥
static func draw(v: IsoView, cell: Vector2i, main: Vector2i, id: String, lay: int, col: Color, more := {}, up := 0.0) -> void:
	lay &= 1                         # 남쪽과 서쪽 벽에 기댄 것도 두 그림을 나눠 써요
	var name := "m_%s_%d/0" % [id, lay]
	var size := span(id, lay)
	var x := cell.x
	var y := cell.y
	var south := y == main.y
	var east := x == main.x
	if not Art.ready() or not Art.has(name):
		v._draw_box(cell.x + 0.5, cell.y + 0.5, 0.46, minf(float(box(id)[2]), 60.0), Color("7d8488"))
		return
	var from := main - size + Vector2i.ONE
	var mid := v._iso_t((from.x + main.x + 1) * 0.5, (from.y + main.y + 1) * 0.5) - Vector2(0, up)
	if cell == from and Art.has(name + "s"):
		v._m.sprite(Art.at(name + "s"), mid, Color(0, 0, 0, col.a))      # 그림자는 맨 뒤 칸을 그릴 때 한 번
	if not south and not east:
		return
	# 이 칸이 맡은 화면의 가로 자리 (칸 하나가 32픽셀씩)
	var half := WorldMap.ISO_W * 0.5
	var lo := v._iso_t(x, y + 1).x if south else v._iso_t(x + 1, y + 1).x
	var hi := v._iso_t(x + 1, y).x if east else v._iso_t(x + 1, y + 1).x
	if Rides.moves(id) and up == 0.0:
		# 매 프레임 다시 그리니까 띠를 크게 묶어요. 기구의 두께의 두 배까지는 한 띠여도 뒤에 선 것과 앞뒤가 안 바뀌어요
		var p := v.midway.phase(main, id) if v.midway != null else Vector2(0.0, 3.0)
		for face in 2:
			var i := x - from.x if face == 0 else y - from.y
			var wide := 2 * (size.y if face == 0 else size.x) - 1 if p.x > 0.0 else 1      # 멈춰 있으면 칸마다 만들어 두고 써요
			if not (south if face == 0 else east) or p.x > 0.0 and not Rides.first(main, face, i / wide):
				continue
			i -= i % wide
			var a := -INF
			var b := INF
			if face == 0:
				a = -INF if i == 0 else v._iso_t(from.x + i, y + 1).x
				b = v._iso_t(mini(from.x + i + wide, main.x + 1), y + 1).x
			else:
				a = v._iso_t(x + 1, mini(from.y + i + wide, main.y + 1)).x
				b = INF if i == 0 else v._iso_t(x + 1, from.y + i).x
			if a < v._view.end.x and b > v._view.position.x:
				Rides.paint(v, Rides.layers(v, id, main, v._iso_t(from.x, from.y), mid, p.x, p.y), a, b, col)
		if cell == main:
			Rides.bulbs(v, id, lay, v._iso_t(from.x, from.y), Color(1, 1, 1, col.a), p.x, p.y, main.x + main.y)
		return
	var e := Art.at(name)
	var left: float = mid.x - e[3].x
	var k0 := 0.0 if south and x == from.x else clampf((lo - left) / e[2].x, 0.0, 1.0)
	var k1 := 1.0 if east and y == from.y else clampf((hi - left) / e[2].x, 0.0, 1.0)
	if k1 <= k0 or half <= 0.0:
		return
	_slice(v, e, left, mid.y, k0, k1, col)
	if Art.has(name + "g") and up == 0.0:
		# 네온과 등: 전기가 있으면 밤에 빛나고, 끊기면 꺼져 있어요
		var g := Art.at(name + "g")
		var from_x: float = mid.x - g[3].x
		var g0 := 0.0 if south and x == from.x else clampf((lo - from_x) / g[2].x, 0.0, 1.0)
		var g1 := 1.0 if east and y == from.y else clampf((hi - from_x) / g[2].x, 0.0, 1.0)
		var on := Streets.shine(v)
		if g1 > g0 and on.a > 0.0:
			_slice(v, g, from_x, mid.y, g0, g1, Color(on.r * col.r, on.g * col.g, on.b * col.b, on.a * col.a))
	if cell == main and v.midway != null and v.midway.spin(main) > 0.0:
		Rides.bulbs(v, id, lay, v._iso_t(from.x, from.y) - Vector2(0, up), Color(1, 1, 1, col.a), v.midway.spin(main), 0.0, main.x + main.y)
	if more.has("town") and cell == main:
		v.welcome(from, int(more["town"]), col)      # 글씨는 맨 앞 칸을 그릴 때 한 번에
	if more.has("sign") and cell == main:
		Highway.board(v, from, main, lay, int(more["sign"]), col)


static func _slice(v: IsoView, e: Array, left: float, y: float, k0: float, k1: float, col: Color) -> void:
	v._m.sprite([e[0] + Vector2(e[1].x * k0, 0), Vector2(e[1].x * (k1 - k0), e[1].y), Vector2(e[2].x * (k1 - k0), e[2].y), Vector2(0, e[3].y)], Vector2(left + e[2].x * k0, y), col)


## 이 기계가 뒤에 선 point(화면 좌표)를 가리는지
static func hides(v: IsoView, main: Vector2i, id: String, lay: int, point: Vector2, up := 0.0) -> bool:
	var size := span(id, lay)
	var from := main - size + Vector2i.ONE
	var mid := v._iso_t((from.x + main.x + 1) * 0.5, (from.y + main.y + 1) * 0.5) - Vector2(0, up)
	var wide := (size.x + size.y) * 16.0
	return absf(point.x - mid.x) < wide * 0.8 + 6.0 and point.y > mid.y - float(box(id)[2]) - 10.0 and point.y < mid.y + wide * 0.25


## 굴뚝에서 타는 불꽃. 정유소의 불은 몇 달이 지나도 안 꺼져요
static func draw_flame(v: IsoView, main: Vector2i, time: float) -> void:
	var top := v._iso_t(main.x, main.y) - Vector2(0, 440)
	WorldEvents.flame(v, top + Vector2(sin(time * 2.1) * 2.0, 0), 1.5)
