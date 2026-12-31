class_name Labs
extends Node
## 지하 연구소에서 벌어지는 일 (자리와 모양은 lab.gd): 허름한 집의 옷장 밑에 숨은 뚜껑, 카드로 여는 철문, 연구소의 불빛.
## 뚜껑은 옷장을 부수거나 들어내면 드러나요. 마을에 흩어진 문서를 다 읽었으면(clues) 어디인지 알고 옷장을 밀 수도 있어요.

var main: Node
var world: WorldMap
var player: Player

var opened := {}                      # 번호 → 뚜껑이 드러났는지
var sure := {}                        # 번호 → 문서로 뚜껑 자리를 알아냈는지
var _tick := 0.0
var _near := -1                       # 지금 있는 구역의 허름한 집


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or world.plan == null or world.aboard:
		return
	_tick = 0.4
	_near = Lab.over(world.plan, world.sector_key(world.cell_of(player.position)))
	if _near >= 0 and not opened.has(_near):
		_uncover(_near)


## 뚜껑 위의 가구가 없어졌으면 뚜껑이 드러나요
func _uncover(i: int) -> bool:
	var key: Vector2i = world.plan.labs[i]["key"]
	var c: Vector2i = Lab.hovel_plan(key)["trap"]
	if not world.is_loaded(key) or world.furniture.has(c) or world.tile_at(c) == "u":
		return false
	if world.thing_at(c).get("id", "") != "labtrap" and not world.put_thing(c, {"id": "labtrap"}):
		return false
	opened[i] = true
	if world.cell_of(player.position).distance_to(c) < 12.0:
		Sfx.play("creak", world.center_of(c), -6.0, 0.8)
		player.message.emit("옷장이 있던 자리의 마룻장 색이 다르다. 쇠로 된 뚜껑이다")
	return true


## 이 옷장이 뚜껑을 가리고 있고, 나는 그걸 아는지
func loose(c: Vector2i) -> bool:
	return _near >= 0 and sure.has(_near) and Lab.hovel_plan(world.plan.labs[_near]["key"])["trap"] == c


func line(c: Vector2i, what: String) -> String:
	match what:
		"hatch":
			return "손잡이에 기름칠이 되어 있다. 틈에서 마른 바람이 올라온다."
		"shove":
			return "문서에 적힌 그 옷장이다. 바닥에 끌린 자국이 있다."
	var t := world.thing_at(c)
	return "붉은 띠가 둘린 문이다. 카드 대는 자리에 붉은 불이 들어와 있다." if t.get("need", "") == "redcard" else "손바닥만 한 두께의 철문이다. 카드 대는 자리에 붉은 불이 들어와 있다."


func acts(c: Vector2i, what: String) -> Array:
	match what:
		"hatch":
			return [["뚜껑을 들고 내려간다", func() -> void:
				main.deeds._job(3.0, "creak", 120.0, func() -> String: return climb(c)), ""]]
		"shove":
			return [["옷장을 옆으로 민다", func() -> void:
				main.deeds._job(5.0, "bash", 260.0, func() -> String:
					world.take_furniture(c)
					_uncover(_near)
					return "바닥이 긁히는 소리와 함께 뚜껑이 드러났다"), ""]]
	var need: String = world.thing_at(c).get("need", "labcard")
	if player.get_item(need) > 0:
		return [["붉은 카드를 댄다" if need == "redcard" else "출입증을 댄다", func() -> void:
			main.deeds._job(1.5, "click", 0.0, func() -> String: return unlock(c)), ""]]
	return [["힘껏 밀어 본다", func() -> void:
		main.deeds._job(3.0, "bash", 420.0, func() -> String:
			return "꿈쩍도 안 한다. 카드가 있어야 열린다"), ""]]


## 문을 열어요. 붉은 카드는 기계가 삼키는 대신 그 연구소의 붉은 문이 모두 풀려요
func unlock(c: Vector2i) -> String:
	var need: String = world.thing_at(c).get("need", "labcard")
	var i := Lab.slot_at(c)
	if i < 0 or player.get_item(need) < 1:
		return ""
	var cells: Array[Vector2i] = []
	if need == "redcard":
		player.add_item("redcard", -1)
		for half in 2:
			var s := world._ensure(Lab.main_key(i) + Vector2i(half, 0))
			for q: Vector2i in s.things:
				if s.things[q]["id"] == "labgate":
					cells.append(q)
	else:
		cells = Lab.gate_cells(i)
	for q in cells:
		var was := world.thing_at(q)
		if was.get("id", "") != "labgate":
			continue
		world.take_thing(q)
		world.put_thing(q, {"id": "labgateopen", "rot": was.get("rot", 0), "need": was.get("need", ""), "end": was.get("end", false)})
	Sfx.play("creak", world.center_of(c), -2.0, 0.7)
	world.make_noise(world.center_of(c), 380.0)
	return "기계가 카드를 삼켰다. 연구소 안쪽 어딘가에서도 쇠문이 함께 풀렸다" if need == "redcard" else "초록 불이 들어오고 철문이 벽 속으로 밀려 들어간다"


## 뚜껑으로 내려가거나 지하실의 사다리로 올라와요. 놈들은 사다리를 못 타요
func climb(c: Vector2i) -> String:
	var up := c.y < 0
	var i := Lab.slot_at(c) if up else Lab.over(world.plan, world.sector_key(c))
	if i < 0 or i >= world.plan.labs.size():
		return ""
	var from := player.position
	var to: Vector2i = Lab.hovel_plan(world.plan.labs[i]["key"])["trap"] if up else Lab.ladder_cell(i)
	world.focus(world.center_of(to))
	var out := Vector2i(-1, -1)
	if up:
		if world.tile_at(to) == "u":
			world.take_furniture(to)
			opened.erase(i)
		_uncover(i)
		out = to
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i(1, 1), Vector2i(-1, 1)]:
		if out.x < 0 and world.walkable(to + d, 0):
			out = to + d
	if out.x < 0 or not world.walkable(out, 0):
		world.focus(from)
		return "막혀서 더 갈 수 없다"
	main.underground._bring(from, world.center_of(out))
	player.position = world.center_of(out)
	world.deep = not up
	if main.weather != null:
		main.cycle.set_air()
	main.underground._tick = 0.0
	return "뚜껑을 밀어 올리고 낡은 집으로 나왔다" if up else "사다리를 다 내려왔다. 흙벽 사이에 새 전선이 지나간다"


## 곧 넘어갈 건너편 구역 (미리 만들어 둬요). 없으면 (-1, -1)
func twin_of(here: Vector2i) -> Vector2i:
	var i := Lab.slot_at(here)
	if i < 0:
		return Lab.gate_key(_near) if _near >= 0 and opened.has(_near) else Vector2i(-1, -1)
	if i >= world.plan.labs.size():
		return Vector2i(-1, -1)
	if not Lab.is_gate(world.sector_key(here)):
		return Lab.gate_key(i)
	return world.plan.labs[i]["key"] if here.y < Lab.ROW * 64 + 12 else Lab.main_key(i)


# ---------------------------------------------------------------- 불빛

const GLOW: Array[Color] = [Color(0.62, 1.0, 0.74), Color(1.0, 0.86, 0.7), Color(0.86, 0.95, 1.0), Color(1.0, 0.93, 0.78), Color(0.6, 0.78, 1.0)]

func lights(out: Array[Array]) -> void:
	var at := world.cell_of(player.position)
	var key := world.sector_key(at)
	var i := Lab.slot_of(key)
	if i < 0 or i >= world.plan.labs.size():
		return
	var col: Color = GLOW[world.plan.labs[i]["theme"]]
	if Lab.is_gate(key):
		var o := key * 64
		out.append([world.center_of(o + Vector2i(31, 4)), Color(1.0, 0.72, 0.42), 0.5, 1.0])
		for c: Vector2i in [Vector2i(20, 13), Vector2i(31, 13), Vector2i(43, 13), Vector2i(8, 8), Vector2i(56, 8)]:
			out.append([world.center_of(o + c), Color(1.0, 0.95, 0.82), 0.4, 1.4])
		for j in range(1, Lab.FLIGHTS):
			out.append([(Vector2(o) + Vector2(Lab.pad(j).get_center())) * WorldMap.TILE, col.lerp(Color.WHITE, 0.4), 0.42, 1.0])
		out.append([(Vector2(o) + Vector2(Lab.FOYER.get_center())) * WorldMap.TILE, col, 0.7, 1.4])
	else:
		# 여덟 칸마다 천장등 하나. 가끔 하나는 껌벅거려요
		var g := Vector2i(floori(at.x / 9.0), floori(at.y / 9.0))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c := (g + Vector2i(dx, dy)) * 9 + Vector2i(4, 4)
				if world.tile_at(c) in ["f", "J"]:
					var h := Region._hash(c.x, c.y) % 11
					var e := 0.38 if h > 0 else (0.5 if randf() < 0.6 else 0.05)
					out.append([world.center_of(c), col, e, 1.5])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(player.position) < b[0].distance_squared_to(player.position))


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"opened": opened.keys(), "sure": sure.keys()}


func from_save(d: Dictionary) -> void:
	opened.clear()
	sure.clear()
	for i: Variant in d.get("opened", []):
		opened[int(i)] = true
	for i: Variant in d.get("sure", []):
		sure[int(i)] = true
	_settle.call_deferred()


## 나선 계단이던 때에 계단에서 저장했으면 지금은 허공이에요. 맨 위 층계참으로 옮겨요
func _settle() -> void:
	var key := world.sector_key(world.cell_of(player.position))
	if not Lab.is_gate(key):
		return
	world.focus(player.position)
	if not world.walkable(world.cell_of(player.position), 0):
		player.position = world.center_of(key * 64 + Lab.STAIR)
