class_name Prison
extends Node
## 교도소. 담이 높아서 제일 좋은 거점이 될 수 있지만, 감방마다 갇힌 채 변한 것들이 있어요.
##   lay         구역 하나를 통째로 짓기 (places.gd). 담, 철문, 망루, 수용동 둘, 식당, 작업장, 본관
##   철창        감방 문은 좀비도 나도 못 부숴요. 교도관실의 조작반으로 한꺼번에, 열쇠 뭉치가 있으면 하나씩 열어요. 철창 너머는 보이고, 창과 총도 닿아요
##   담 안       철문이 닫혀 있고 풀려난 놈이 없으면 담 안 전체가 내 안전 구역이에요 (world.gd의 homes)
##   녹슨 자물쇠  밤에 가끔 하나가 떨어져 나가요. 감방을 다 비우기 전에는 마음을 놓을 수 없어요

const RING := Rect2i(6, 6, 52, 52)              # 담이 선 네모 (구역 안의 칸)
const GATE: Array[int] = [30, 31, 32, 33]       # 서쪽 담에서 철문이 있는 줄
const FULL := 72                                # 감방 백에 이만큼은 누가 들어 있어요
const RUST := 0.4                               # 밤마다 자물쇠 하나가 떨어질 확률
const REACH := 78.0
const NO := Vector2i(-1, -1)
const COATS: Array[Color] = [Color("5d7186"), Color("64768a"), Color("566a80"), Color("6d7a86")]
const NOTES: Array[String] = [
	"근무 일지\n\n교대가 안 온다. 사흘째 넷이서 돌린다.\n3번 방이 문을 두드리다 그쳤다.\n그쳤다고 좋아할 일이 아니었다.",
	"근무 일지\n\n석방 지시가 내려왔다가 취소됐다.\n열쇠는 조작반 옆에 걸어 둔다.\n누구든 살아 있는 방만 열어 주기를.",
	"접힌 편지\n\n아버지는 잘 있다. 밥도 잘 나온다.\n밖이 시끄럽다는데 여긴 담이 높아서 괜찮다.\n담이 이렇게 고마운 건 처음이다.",
]

var main: Node
var world: WorldMap
var player: Player
var keys := {}                    # 열쇠 뭉치를 챙긴 교도소 (구역)
var emptied := {}                 # 비운 감방: Vector3i(문 칸, 층)
var near := ""                    # 지금 손 닿는 것: "panel" | "gate"
var near_key := Vector2i.ZERO
var rust := -1.0                  # 자물쇠가 떨어질 때까지 남은 시간
var _live := {}                   # Vector3i(문 칸, 층) → 그 방의 좀비
var _blocks := {}                 # 구역 → 수용동들 (지금 올라와 있는 교도소만)
var _tick := 0.0
var _told := 0.0


# ---------------------------------------------------------------- 짓기 (다른 스레드에서 돌아요)

static func lay(s: Sector, rng: RandomNumberGenerator) -> void:
	var o := Vector2i(s.ox, s.oy)
	s.fill_rect(Rect2i(o + Vector2i(3, 3), Vector2i(58, 58)), ",")
	s.fill_rect(Rect2i(o + RING.position, RING.size), ".")
	s.fill_rect(Rect2i(o + Vector2i(3, 29), Vector2i(3, 6)), ".")
	s.fill_rect(Rect2i(o + Vector2i(18, 26), Vector2i(23, 12)), ",")      # 운동장
	s.fill_rect(Rect2i(o + Vector2i(23, 28), Vector2i(13, 8)), ".")
	Buildings.build(s, rng, Rect2i(o + Vector2i(10, 10), Vector2i(31, 14)), "cellblock", 2)
	Buildings.build(s, rng, Rect2i(o + Vector2i(10, 40), Vector2i(31, 14)), "cellblock", 2)
	Buildings.build(s, rng, Rect2i(o + Vector2i(44, 10), Vector2i(11, 13)), "prisonmess", 1)
	Buildings.build(s, rng, Rect2i(o + Vector2i(43, 27), Vector2i(12, 10)), "prisonhall", 2)
	Buildings.build(s, rng, Rect2i(o + Vector2i(44, 41), Vector2i(11, 13)), "prisonwork", 1)
	# 담: 네 모서리에는 망루, 서쪽에는 누가 열어 놓고 간 철문
	for i in range(1, RING.size.x - 1):
		for at: Array in [[Vector2i(i, 0), 0], [Vector2i(i, RING.size.y - 1), 0], [Vector2i(0, i), 1], [Vector2i(RING.size.x - 1, i), 1]]:
			var c: Vector2i = RING.position + at[0]
			if at[1] == 1 and at[0].x == 0 and c.y in GATE:
				Traces.put(s, o + c, "pgateopen", 1, {"end": c.y == GATE[-1]})
			else:
				Traces.put(s, o + c, "pwall", at[1])
	for c: Vector2i in [RING.position, Vector2i(RING.end.x - 1, RING.position.y), Vector2i(RING.position.x, RING.end.y - 1), RING.end - Vector2i.ONE]:
		Traces.put(s, o + c, "ptower")
	for v: Array in [["police", 10, 36, 0.0, 0.3], ["bus", 13, 28, 0.0, 0.4], ["van", 49, 25, 0.0, 0.3], ["truck", 48, 39, 0.0, 0.4]]:
		s._add_vehicle(rng, v[0], o + Vector2i(v[1], v[2]), v[3], v[4])
	for x in range(20, 29, 4):
		Traces.put(s, o + Vector2i(x, 27), "laundry", 0)
	Aftermath.body(s, rng, o + Vector2i(8, 31), "fsoldier")
	Aftermath.body(s, rng, o + Vector2i(9, 35), "fallen")
	# 교도관실에 남은 글과, 담 안을 떠도는 놈들
	var n := 0
	for b in s.buildings:
		if b["type"] == "cellblock":
			for y in range(b["y"] + 10, b["y"] + 3, -1):
				if s.tile_at(Vector2i(b["x"] + 3, y)) == "f" and Traces.put(s, Vector2i(b["x"] + 3, y), "note", 0, {"text": NOTES[(rng.randi() % 2) if n == 0 else 2]}):
					break
			n += 1
	for i in 16:
		Traces.foe(s, o + Vector2i(rng.randi_range(17, 41), rng.randi_range(25, 38)))


## 수용동 b의 감방들: 문 칸 → 방의 네모 (interiors.gd의 cells와 같은 자리예요. 층마다 같아요)
static func cells_of(b: Dictionary) -> Dictionary:
	var out := {}
	var room := Buildings.rect_of(b).grow(-1)
	for i in (room.size.x - 5) / 4:
		var x := room.position.x + 6 + i * 4
		out[Vector2i(x + 1, room.position.y + 4)] = Rect2i(x, room.position.y, 3, 4)
		out[Vector2i(x + 1, room.position.y + 7)] = Rect2i(x, room.position.y + 8, 3, 4)
	return out


# ---------------------------------------------------------------- 둘레 살피기

func _ready() -> void:
	add_to_group("prisons")


func gate_of(key: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in GATE:
		out.append(key * Region.S + Vector2i(RING.position.x, y))
	return out


func gate_shut(key: Vector2i) -> bool:
	return gate_of(key).all(func(c: Vector2i) -> bool: return world.thing_at(c).get("id", "") == "pgate")


func inside_of(key: Vector2i) -> Rect2i:
	return Rect2i(key * Region.S + RING.position, RING.size).grow(-1)


func _floor() -> int:
	return world.floors.now


## 지금 화면에 있는 층의 감방들인지
func _shown(b: Dictionary) -> int:
	return world.floors.now if world.floors.now > 0 and world.floors.rect == Buildings.rect_of(b) else 0


func held(id: Vector3i) -> bool:
	return not emptied.has(id) and posmod(hash([world.seed, id, "cell"]), 100) < (BigJail.CELLS_FULL if world.plan.places.get(world.sector_key(Vector2i(id.x, id.y)), "") == "jl_cell" else FULL)


func _scan() -> void:
	if world.test_map or world.plan == null:
		return
	var here := world.sector_key(world.cell_of(player.position))
	for key: Vector2i in _blocks.keys():
		if not world.is_loaded(key):
			_forget(key)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var key := here + Vector2i(dx, dy)
			var place: String = world.plan.places.get(key, "")
			if place in ["prison", "jl_cell"] and world.is_loaded(key):
				if not _blocks.has(key):
					_learn(key)
				_fill(key)
				if place == "prison":
					_hold(key)


## 구역이 올라왔어요. 철창 자리를 적어 둬요
func _learn(key: Vector2i) -> void:
	var list: Array = []
	var land := Rect2i(key * Region.S, Vector2i(Region.S, Region.S))
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		if b["type"] == "cellblock" and land.has_point(Vector2i(b["x"], b["y"])):
			list.append(b)
			var cells := cells_of(b)
			for door: Vector2i in cells:
				var r: Rect2i = cells[door]
				for x in range(-1, 2):
					world.grilles[door + Vector2i(x, 0)] = true
				for y in r.size.y:
					for x in r.size.x:
						world.pens[r.position + Vector2i(x, y)] = door
	_blocks[key] = list
	world.changed.emit()


func _forget(key: Vector2i) -> void:
	for b: Dictionary in _blocks[key]:
		var cells := cells_of(b)
		for door: Vector2i in cells:
			for x in range(-1, 2):
				world.grilles.erase(door + Vector2i(x, 0))
			var r: Rect2i = cells[door]
			for y in r.size.y:
				for x in r.size.x:
					world.pens.erase(r.position + Vector2i(x, y))
	_blocks.erase(key)


## 갇힌 놈들을 제자리에 세워요
func _fill(key: Vector2i) -> void:
	var here := world.cell_of(player.position)
	for b: Dictionary in _blocks[key]:
		if not Buildings.rect_of(b).grow(34).has_point(here):
			continue                       # 초대형 감옥에서는 가까운 동만 (bigjail.gd)
		var k := _shown(b)
		var cells := cells_of(b)
		for door: Vector2i in cells:
			var id := Vector3i(door.x, door.y, k)
			if not held(id) or is_instance_valid(_live.get(id)) or world.tile_at(door) != "d":
				continue
			var r: Rect2i = cells[door]
			for i in 12:
				var c := r.position + Vector2i(posmod(hash([id, i]), 3), posmod(hash([i, id]), 4))
				if world.tile_at(c) == "f":
					var z: Zombie = main.make_zombie_at(world.center_of(c), "walker" if hash(id) % 9 else "fat")
					z.floor_at = k
					z.set_meta("cell", id)
					if z.kind == "walker" and Art.ready():
						var coat: Color = COATS[absi(hash(id)) % COATS.size()]
						z.set_meta("look", [IsoView.BODIES[z.salt % (IsoView.BODIES.size() - 1)], Art.tints(coat, Color("93998a"), coat.darkened(0.12), Color("2f2c2a"), IsoView.HAIR[z.salt % IsoView.HAIR.size()])])
					_live[id] = z
					break


## 담 안에 풀려 있는 놈들
func loose(key: Vector2i) -> int:
	var r := inside_of(key)
	var n := 0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var c := world.cell_of(z.position)
		if r.has_point(c) and not z.is_queued_for_deletion() and not z.has_meta("cell"):
			n += 1
	return n


## 철문이 닫혀 있고 풀려난 놈이 없으면 담 안이 다 내 집이에요
func _hold(key: Vector2i) -> void:
	var mine := gate_shut(key) and loose(key) == 0
	if mine == world.homes.has(key):
		return
	world.set_home(key, inside_of(key) if mine else Rect2i())
	if mine:
		world.zone_formed.emit()
	elif gate_shut(key) and inside_of(key).has_point(world.cell_of(player.position)):
		player.message.emit("담 안에서 발소리가 난다. 내 것이 아니다")


# ---------------------------------------------------------------- 매 순간

func _process(delta: float) -> void:
	_told = maxf(0.0, _told - delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		_scan()
		_look()
	if rust > 0.0:
		rust -= delta
		if rust <= 0.0:
			break_one()


func _look() -> void:
	near = ""
	if _blocks.is_empty() or player.vehicle != null or player.dead or player.level != 0:
		return
	var c := world.cell_of(player.position)
	near_key = world.sector_key(c)
	if not _blocks.has(near_key):
		return
	for d: Vector2i in WorldMap.DIRS:
		if world.furniture.get(c + d, {}).get("type", "") == "cellpanel":
			near = "panel"
			return
	if _floor() == 0 and world.plan.places.get(near_key, "") == "prison":
		for g in gate_of(near_key):
			if world.center_of(g).distance_to(player.position) < REACH:
				near = "gate"


func hint() -> String:
	return {"panel": "E: 철창 조작반", "gate": "E: 철문 밀기"}.get(near, "")


func touch() -> bool:
	_look()
	if near == "" or player.vehicle != null:
		return false
	if near == "panel":
		main.open_ask(PanelAsk.new(self, near_key, _block_here()))
	elif not player.is_busy():
		var key := near_key
		player.begin_chore(1.8, func() -> void: push_gate(key), "")
		Sfx.play("creak", player.position, 4.0, 0.55)
	return true


func _block_here() -> Dictionary:
	var i := world.building_at(world.cell_of(player.position))
	return world.buildings.get(i, {})


## 철문을 여닫아요. 문간에 차나 누가 있으면 못 닫아요
func push_gate(key: Vector2i) -> bool:
	var line := gate_of(key)
	var shut := gate_shut(key)
	if not shut:
		for c in line:
			if world.parked.has(c) or _standing(c):
				player.message.emit("문간에 걸리는 것이 있어서 닫히지 않는다")
				return false
	for c in line:
		world.take_thing(c)
		world.put_thing(c, {"id": "pgateopen" if shut else "pgate", "rot": 1, "end": c == line[-1]})
	Sfx.play("clack", world.center_of(line[1]), 5.0, 0.6)
	world.make_noise(world.center_of(line[1]), 420.0)
	if not shut:
		_scan()
		player.message.emit("빗장이 걸렸다" if loose(key) == 0 else "빗장이 걸렸다. 담 안에서 아직 신음 소리가 들린다")
	return true


func _standing(c: Vector2i) -> bool:
	if world.cell_of(player.position) == c:
		return true
	for group in ["zombies", "residents", "kids", "customers", "raiders"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if n.visible and world.cell_of(n.position) == c:
				return true
	return false


# ---------------------------------------------------------------- 철창

## 걸어가다 철창에 부딪혔을 때
func rattle(cell: Vector2i) -> void:
	if _told > 0.0 or world.tile_at(cell) != "d":
		return
	_told = 1.8
	Sfx.play("rattle", player.position)
	world.jolted.emit(cell, 0.8)
	world.make_noise(player.position, 90.0)


## E로 철창 하나를 여닫아요
func bar(cell: Vector2i) -> void:
	var key := world.sector_key(cell)
	if world.tile_at(cell) == "o":
		if world.broken_doors.has(cell):
			player.message.emit("자물쇠가 떨어져 나갔다")
		elif _standing(cell):
			player.message.emit("문간에 누가 있어서 닫을 수 없다")
		elif world.pens.get(world.cell_of(player.position), NO) == cell and not keys.has(key):
			player.message.emit("안에서 닫으면 다시 열 방법이 없다")
		else:
			shut_cell(cell)
	elif keys.has(key):
		open_cell(cell)
	else:
		_told = 0.0
		rattle(cell)
		player.message.emit("철창이 잠겨 있다. 교도관실에 열쇠가 있을 것이다")


func open_cell(cell: Vector2i) -> void:
	if world.tile_at(cell) != "d":
		return
	world.toggle_door(cell, true)
	Sfx.play("clack", world.center_of(cell), 3.0)
	Sfx.play("creak", world.center_of(cell), 0.0, 0.8)
	world.make_noise(world.center_of(cell), 170.0)
	let_out(Vector3i(cell.x, cell.y, _floor()))


## 이 방의 놈은 이제 보통 놈이에요
func let_out(id: Vector3i) -> void:
	var z: Variant = _live.get(id)
	emptied[id] = true
	_live.erase(id)
	if is_instance_valid(z):
		z.remove_meta("cell")
		z.alert(player.position)


## 철창을 닫아요. 안에 들어가 있던 놈은 다시 갇혀요
func shut_cell(cell: Vector2i) -> void:
	if world.tile_at(cell) != "o" or world.broken_doors.has(cell) or not world.toggle_door(cell, true):
		return
	Sfx.play("clack", world.center_of(cell), 3.0, 0.8)
	world.make_noise(world.center_of(cell), 170.0)
	var id := Vector3i(cell.x, cell.y, _floor())
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.visible and z.level == 0 and not z.has_meta("cell") and world.pens.get(world.cell_of(z.position), NO) == cell:
			z.set_meta("cell", id)
			_live[id] = z
			emptied.erase(id)


## 조작반으로 이 층의 철창을 한꺼번에
func pull_all(b: Dictionary, open: bool) -> void:
	for door: Vector2i in cells_of(b):
		if open:
			open_cell(door)
		elif world.tile_at(door) == "o" and not _standing(door):
			shut_cell(door)
	world.make_noise(player.position, 700.0)


## 갇힌 놈이 쓰러졌어요 (zombie.gd)
func on_down(z: Zombie) -> void:
	emptied[z.get_meta("cell")] = true
	_live.erase(z.get_meta("cell"))


func on_night(_day: int, _raid: int) -> void:
	var key := world.sector_key(world.cell_of(player.position))
	if _blocks.has(key) and randf() < RUST:
		rust = randf_range(20.0, 100.0)


## 아직 누가 갇혀 있는 방들
func still_in(key: Vector2i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for b: Dictionary in _blocks.get(key, []):
		for door: Vector2i in cells_of(b):
			for k in int(b["roof"]):
				if held(Vector3i(door.x, door.y, k)):
					out.append(Vector3i(door.x, door.y, k))
	return out


## 녹슨 자물쇠 하나가 떨어져요. 위층 놈은 계단을 내려와요
func break_one() -> bool:
	var key := world.sector_key(world.cell_of(player.position))
	var all := still_in(key)
	if all.is_empty():
		return false
	var id: Vector3i = all.pick_random()
	for b: Dictionary in _blocks[key]:
		if not cells_of(b).has(Vector2i(id.x, id.y)):
			continue
		var cell := Vector2i(id.x, id.y)
		Sfx.play("break", world.center_of(cell), 3.0, 0.7)
		player.message.emit("어디선가 쇠가 뜯기는 소리가 났다")
		if _shown(b) == id.z and world.tile_at(cell) == "d":
			world.toggle_door(cell, true)
			world.broken_doors[cell] = true
			let_out(id)
			return true
		emptied[id] = true
		if is_instance_valid(_live.get(id)):
			_live[id].queue_free()
		_live.erase(id)
		var stair := Buildings.stair_up(b, 0)
		var at := world.floors.landing(stair, 0) if _shown(b) == 0 else Floors.NO
		if at.x >= 0:
			main.make_zombie_at(world.center_of(at)).alert(player.position)
		return true
	return false


class PanelAsk extends Ask:
	var prison: Prison
	var key: Vector2i
	var block: Dictionary

	func _init(p: Prison, k: Vector2i, b: Dictionary) -> void:
		prison = p
		key = k
		block = b

	func _count(t: String) -> int:
		var n := 0
		for door: Vector2i in Prison.cells_of(block):
			n += int(prison.world.tile_at(door) == t)
		return n

	func _acts() -> Array:
		var out: Array = []
		if not prison.keys.has(key):
			out.append(["열쇠 뭉치 챙기기", func() -> String:
				prison.keys[key] = true
				Sfx.play("rattle", player.position)
				return "번호가 닳은 열쇠가 스물네 개다", "철창을 하나씩 열 수 있다"])
		if _count("d") > 0:
			out.append(["이 층의 철창 모두 열기", func() -> String:
				done = true
				prison.pull_all(block, true)
				return "쇠가 한꺼번에 밀리는 소리가 났다", "안에 든 것도 모두 나온다"])
		if _count("o") > 0:
			out.append(["이 층의 철창 모두 닫기", func() -> String:
				done = true
				prison.pull_all(block, false)
				return "철창이 차례로 닫혔다", ""])
		return out

	func text() -> String:
		var lines: Array[String] = ["철창 조작반", "", "번호마다 손잡이가 하나씩 달려 있다."]
		lines.append_array(Ask.list(_acts()))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := _acts()
		return acts[n - 1][1].call() if n >= 1 and n <= acts.size() else ""

	func alive() -> bool:
		prison._look()
		return prison.near == "panel" and not block.is_empty()


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"keys": keys.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y]), "emptied": emptied.keys().map(func(c: Vector3i) -> Array: return [c.x, c.y, c.z]),
		"homes": world.homes.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y])}


func from_save(d: Dictionary) -> void:
	keys.clear()
	emptied.clear()
	_live.clear()
	rust = -1.0
	for key: Vector2i in _blocks.keys():
		_forget(key)
	for k: Array in d.get("keys", []):
		keys[Vector2i(int(k[0]), int(k[1]))] = true
	for c: Array in d.get("emptied", []):
		emptied[Vector3i(int(c[0]), int(c[1]), int(c[2]))] = true
	for k: Vector2i in world.homes.keys():
		world.set_home(k, Rect2i())
	for k: Array in d.get("homes", []):
		var key := Vector2i(int(k[0]), int(k[1]))
		world.set_home(key, inside_of(key))
