class_name Aftermath
extends RefCounted
## 그날 거리에서 벌어진 일이 남긴 것들: 타 버린 차, 들이받은 차, 뒤집힌 차, 시신과 핏자국.
## 구역을 만들 때 난수를 따로 써서 놓아요 (sector.gd). 시신은 바닥에 붙은 것으로 있다가, 다가가면 뒤질 수 있는 시체가 돼요 (corpses.gd).

## 부서진 모습 → 그림이 있는 차. tools/art/vehicles.gd의 WRECKS와 같아야 해요
const WRECKS := {
	"burnt": ["car", "compact", "suv", "van", "pickup", "truck", "bus"], "crash": ["car", "compact", "suv", "van", "taxi", "police"], "half": ["car", "suv"],
	"flip": ["car", "suv"], "side": ["van", "compact"], "strip": ["car", "compact"],
}
## 뼈대만 남아서 다시는 못 고치는 것들
const GONE := ["burnt", "half", "flip", "side"]
## 벽에 남은 피 → 걸치는 칸 수
const GORE := {"gush": 3, "hands": 3, "slid": 3}
const BLOOD := Color("5f100d")
## 사람의 시신 (corpses.gd의 kind). 나머지는 좀비예요
const PEOPLE := ["person", "raider", "fallen", "fsoldier", "fburnt"]
const POSES := ["down", "back", "curl", "slump"]


static func weigh(rng: RandomNumberGenerator, list: Array) -> String:
	var total := 0
	for e: Array in list:
		total += int(e[1])
	var pick := rng.randi_range(1, total)
	for e: Array in list:
		pick -= int(e[1])
		if pick <= 0:
			return e[0]
	return list[0][0]


## 이 종류의 차에 어울리는 부서진 모습. 없으면 빈 글자
static func fate_for(rng: RandomNumberGenerator, type: String) -> String:
	var can := []
	for e: Array in [["burnt", 5], ["crash", 6], ["half", 2], ["flip", 1], ["side", 1], ["strip", 3]]:
		if WRECKS[e[0]].has(type):
			can.append(e)
	return weigh(rng, can) if not can.is_empty() else ""


## 부서진 차 한 대를 놓아요. 자리가 없으면 false
static func wreck(s: Sector, rng: RandomNumberGenerator, how: String, cell: Vector2i, dir: float, off := Vector2.ZERO) -> bool:
	var was := s.vehicles.size()
	s._add_vehicle(rng, Traces._any(rng, WRECKS[how]), cell, dir, 9.0, off)
	if s.vehicles.size() == was:
		return false
	var v: Dictionary = s.vehicles[-1]
	v["hp"] = 0.0
	v["fate"] = how if WRECKS[how].has(v["kind"]) else ""
	return true


static func streets(s: Sector, flags: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.key, "wreck"])
	# 원래 있던 망가진 차들에도 사연이 있어요
	for v in s.vehicles:
		if v["hp"] <= 0.0 and not v.has("fate"):
			v["fate"] = fate_for(rng, v["kind"])
			_litter(s, rng, Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0)), v["fate"], true)
	var want: int = {Region.WILD: 1 if flags != 0 and rng.randf() < 0.3 else 0, Region.RES: 3, Region.COM: 5, Region.DOWN: 6, Region.IND: 3, Region.SETTLE: 0, Region.START: 2}[s.kind]
	if Era.id == "first":
		want = want / 3
	var tries := 0
	while want > 0 and tries < 160:
		tries += 1
		var cell := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		if s.kind == Region.WILD:
			cell = Vector2i(s.ox + rng.randi_range(0, 3), cell.y) if flags & 1 else Vector2i(cell.x, s.oy + rng.randi_range(0, 3))
		var i := (cell.y - s.oy) * 64 + cell.x - s.ox
		if s.tiles[i] != "." or s.roof[i] != 0 or s.hold.has_point(cell) or s.paving[i] in [Sector.WALK, Sector.STALL]:
			continue
		if s._vehicle_near(cell, 5.0) or (s.start_cell.x >= 0 and Vector2(cell - s.start_cell).length() < 11.0) or _by_door(s, cell):
			continue
		# 길이 뻗은 쪽: 맨땅이 더 길게 이어지는 쪽
		var way := 0.0 if _run(s, cell, Vector2i(1, 0)) >= _run(s, cell, Vector2i(0, 1)) else PI * 0.5
		if rng.randf() < 0.5:
			way += PI
		if scene(s, rng, cell, way):
			want -= 1


static func _run(s: Sector, cell: Vector2i, step: Vector2i) -> int:
	var n := 0
	for side: int in [-1, 1]:
		for k in range(1, 12):
			if not s.is_open(cell + step * k * side) or s.paving[(cell.y + step.y * k * side - s.oy) * 64 + cell.x + step.x * k * side - s.ox] == Sector.WALK:
				break
			n += 1
	return n


static func _by_door(s: Sector, cell: Vector2i) -> bool:
	for y in range(-3, 4):
		for x in range(-3, 4):
			if "do".contains(s.tile_at(cell + Vector2i(x, y))) and s.tile_at(cell + Vector2i(x, y)) != "":
				return true
	return false


## 사고 하나
static func scene(s: Sector, rng: RandomNumberGenerator, cell: Vector2i, way: float) -> bool:
	match weigh(rng, [["burnt", 28], ["pair", 30], ["crash", 14], ["roll", 13], ["strip", 9], ["half", 6]]):
		"burnt":
			if not wreck(s, rng, "burnt", cell, way + rng.randf_range(-0.5, 0.5)):
				return false
			_litter(s, rng, cell, "burnt")
		"pair":
			# 옆구리를 들이받았어요. 둘 중 하나는 타 버리기도 했어요
			var a := way + rng.randf_range(-0.35, 0.35)
			if not wreck(s, rng, "crash", cell, a):
				return false
			var front := Vector2.from_angle(a) * rng.randf_range(2.5, 2.9)
			wreck(s, rng, weigh(rng, [["half", 4], ["burnt", 3], ["crash", 2]]), cell + Vector2i(front.round()), a + PI * 0.5 + rng.randf_range(-0.4, 0.4))
			_litter(s, rng, cell + Vector2i((front * 0.5).round()), "crash")
		"crash":
			if not wreck(s, rng, "crash", cell, way + rng.randf_range(-0.7, 0.7)):
				return false
			_litter(s, rng, cell, "crash")
		"roll":
			if not wreck(s, rng, "flip" if rng.randf() < 0.6 else "side", cell, way + rng.randf_range(-0.9, 0.9)):
				return false
			_litter(s, rng, cell, "flip")
		"strip":
			return wreck(s, rng, "strip", cell, way + rng.randf_range(-0.1, 0.1))
		"half":
			if not wreck(s, rng, "half", cell, way + rng.randf_range(-0.6, 0.6)):
				return false
			_litter(s, rng, cell, "half")
	return true


static func _around(rng: RandomNumberGenerator, cell: Vector2i, near: int, far: int) -> Vector2i:
	var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
	return cell + Vector2i(at.round())


## 부서진 차 둘레에 남은 것
static func _litter(s: Sector, rng: RandomNumberGenerator, cell: Vector2i, how: String, small := false) -> void:
	if not Era.traced() or how == "" or how == "strip":
		return
	if how == "burnt":
		Traces.put(s, cell, "scorch", 0, {"n": rng.randi_range(0, 1)})
		if rng.randf() < 0.45:
			body(s, rng, _around(rng, cell, 2, 3), "fburnt")
		return
	Traces.put(s, cell, "glass", 0, {"n": rng.randi_range(0, 1)})
	if rng.randf() < 0.5:
		Traces.put(s, _around(rng, cell, 1, 2), "oil")
	if small:
		return
	Traces.put(s, _around(rng, cell, 2, 4), "skid", rng.randi_range(0, 1))
	if rng.randf() < 0.65:
		# 차에서 나와 얼마 못 갔어요
		var at := _around(rng, cell, 2, 4)
		if body(s, rng, at, "fallen"):
			Traces.put(s, at + Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1)), "smear", rng.randi_range(0, 1), {"n": rng.randi_range(0, 1)})


## 시신 하나와 그 아래 고인 피. pose가 비어 있으면 아무 자세
static func body(s: Sector, rng: RandomNumberGenerator, cell: Vector2i, who: String, pose := "", look := 9.0) -> bool:
	if not ".,:f".contains(s.tile_at(cell)) or s.tile_at(cell) == "" or s._vehicle_near(cell, 1.4):
		return false
	if pose == "":
		pose = "down" if not PEOPLE.has(who) else ["down", "back", "back", "curl"][rng.randi_range(0, 3)]
	return Traces.put(s, cell, "dead", 0, {"who": who, "pose": pose, "look": snappedf(look if look < 9.0 else rng.randf() * TAU, 0.01), "salt": rng.randi_range(0, 9972),
		"n": rng.randi_range(0, 3) if who != "fburnt" else -1})


## 동네 곳곳의 죽음
static func deaths(s: Sector, rng: RandomNumberGenerator) -> void:
	var want: int = {Region.RES: 5, Region.COM: 8, Region.DOWN: 9, Region.IND: 5, Region.SETTLE: 1, Region.START: 3}.get(s.kind, 0)
	var walls := Traces.walls(s)
	for i in want * 7:
		if want <= 0:
			break
		var c := Vector2i(s.ox + rng.randi_range(3, 60), s.oy + rng.randi_range(3, 60))
		if not s.is_open(c) or s.roof_of(c) > 0 or s.hold.has_point(c) or (s.start_cell.x >= 0 and Vector2(c - s.start_cell).length() < 7.0):
			continue
		want -= 1
		match weigh(rng, [["one", 34], ["wall", 26], ["trail", 14], ["last", 9], ["pack", 11], ["heap", 6]]):
			"one":
				body(s, rng, c, "fallen")
			"wall":
				_against_wall(s, rng, walls)
			"trail":
				# 어디선가부터 기어 온 자국
				for k in 3:
					Traces.put(s, c + Vector2i(k * 3, 0) if s.salt_of(c) % 2 == 0 else c + Vector2i(0, k * 3), "smear", s.salt_of(c) % 2, {"n": k % 2})
				body(s, rng, c, "fallen", "down")
			"last":
				# 군인이 마지막까지 버틴 자리
				body(s, rng, c, "fsoldier")
				Traces.mess(s, rng, c, 2, 5)
				for k in rng.randi_range(2, 4):
					body(s, rng, _around(rng, c, 2, 5), "walker")
			"pack":
				for k in rng.randi_range(3, 5):
					body(s, rng, _around(rng, c, 0, 4), "fallen")
				Traces.put(s, _around(rng, c, 1, 3), "steps", rng.randi_range(0, 1))
			"heap":
				# 한데 모아 태운 자리
				Traces.put(s, c, "scorch", 0, {"n": rng.randi_range(0, 1)})
				for k in rng.randi_range(4, 6):
					body(s, rng, _around(rng, c, 1, 2), "fburnt")
	# 벽에만 남은 것
	for i in {Region.COM: 4, Region.DOWN: 5}.get(s.kind, 2):
		if not walls.is_empty():
			var e: Array = Traces._any(rng, walls)
			_on_wall(s, e, ["gush", "hands"][rng.randi_range(0, 1)])
	# 집 안에서 끝난 사람들
	for b in s.buildings:
		if rng.randf() > 0.16 or b["type"] == "tent":
			continue
		for i in 12:
			var c := Vector2i(int(b["x"]) + rng.randi_range(1, maxi(1, int(b["w"]) - 2)), int(b["y"]) + rng.randi_range(1, maxi(1, int(b["h"]) - 2)))
			if s.tile_at(c) == "f" and body(s, rng, c, "fallen"):
				Traces.put(s, _around(rng, c, 1, 2), "smear", rng.randi_range(0, 1), {"n": rng.randi_range(0, 1)})
				break


## 벽에 기대앉은 채로
static func _against_wall(s: Sector, rng: RandomNumberGenerator, walls: Array) -> void:
	for i in 12:
		if walls.is_empty():
			return
		var e: Array = Traces._any(rng, walls)
		var c: Vector2i = e[0]
		if s.things.has(c) or s._vehicle_near(c, 2.0) or s.sealed(c) or (s.start_cell.x >= 0 and Vector2(c - s.start_cell).length() < 7.0):
			continue
		if not _on_wall(s, e, "slid" if rng.randf() < 0.6 else "gush"):
			continue
		# 글씨 칸과 시신이 같은 칸을 못 쓰니까, 피는 한 칸 앞에 적어 두고 몸은 벽 바로 앞에 앉혀요
		var one: Dictionary = s.things[c]
		one["dead"] = {"who": "fallen" if rng.randf() < 0.8 else "fsoldier", "pose": "slump", "look": snappedf((PI * 0.75 if e[1] == 0 else PI * 0.25) + rng.randf_range(-0.3, 0.3), 0.01), "salt": rng.randi_range(0, 9972), "n": rng.randi_range(0, 3)}
		return


static func _on_wall(s: Sector, e: Array, what: String) -> bool:
	return Traces.on_wall(s, e[0], e[1], "word", GORE[what], {"word": what, "tint": 0, "z": {"gush": 26, "hands": 24, "slid": 19}[what]})


## 이 칸에 있는 시신 (벽의 피와 한 칸을 같이 쓰기도 해요). 없으면 빈 것
static func dead_in(t: Dictionary) -> Dictionary:
	return t if t.get("id", "") == "dead" else t.get("dead", {})


const CLOTHES: Array[Array] = [["5f7f9f", "4a4f5c"], ["b9b4a6", "3a3d46"], ["8c3f3a", "3f4a60"], ["3f4a55", "2f3034"], ["c7a35a", "4e4538"], ["6f8a62", "4a4a46"], ["d9d5cc", "5a5248"], ["7a5a78", "34363c"], ["45606b", "6b6252"], ["a8623e", "3b4152"]]

## 사람 시신의 [그림 이름, 재질 색들]
static func look_of(kind: String, salt: int, hairs: Array[Color]) -> Array:
	if kind == "fsoldier":
		return ["vsold", Art.tints(Color("5f6349"), Color("b39a86"), Color("55583f"), Color("2f2a22"), hairs[0], Color("555b3e"), Color("575d42"))]
	var c: Array = CLOTHES[salt % CLOTHES.size()]
	return ["vburn" if kind == "fburnt" else ["victim", "victim2"][salt / 11 % 2],
		Art.tints(Color(String(c[0])), Color("c2a592").lerp(Color("94867a"), float(salt / 5 % 4) * 0.25), Color(String(c[1])), Color("2f2b28"), hairs[salt / 3 % hairs.size()])]
