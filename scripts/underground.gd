class_name Underground
extends Node
## 땅속을 오르내리는 일: 지하철 입구와 비상구의 계단, 뒤따라오는 좀비와 동행, 땅속의 불빛.
## 땅속의 모양은 subway.gd가 만들어요. 땅속에는 비도 바람도 없고, 낮에도 캄캄해요.

const FOLLOW := 420.0                 # 이 안에서 쫓던 좀비는 계단으로 따라와요
const NEAR_STAIR := 13                # 계단에서 이만큼(칸) 안이면 건너편을 미리 만들어 둬요
const LIP := 0.16                     # 땅 위 계단의 얕은 칸 끝에서 이만큼 내려가요
const HALF := 0.5                     # 계단 한가운데에서의 높이 (건물 한 층 = 1)

var main: Node
var labs: Labs                        # 지하 연구소의 뚜껑과 문 (labs.gd)
var world: WorldMap
var player: Player

var known := false                    # 노선도를 읽었는지. 읽으면 전체 지도에 노선이 나와요
var been := {}                        # 내려가 본 역 (지상 구역)
var pipes := {}                       # 도면을 읽은 하수도의 도시 이름 → true. 전체 지도에 물길이 나와요
var _wade_said := -9999.0
var _was := Vector2.ZERO              # 조금 전에 있던 자리
var _coming: Array[Dictionary] = []   # 계단을 오르내리는 중인 좀비 {"z", "t", "at"}
var _tick := 0.0
var _black := false
var _said := 0.0
var _thump := 0.0
var _spots: Array[Array] = []         # 지금 켜져 있는 불빛 [어디, 색, 세기, 크기]


func _ready() -> void:
	labs = Labs.new()
	labs.main = main
	labs.world = world
	labs.player = player
	add_child(labs)


func _process(delta: float) -> void:
	world.deep = player.position.y < 0.0
	if world.away != _black:
		# 땅속의 빈 데는 바위라서 새까매요.
		_black = world.away
		RenderingServer.set_default_clear_color(Color(0.012, 0.012, 0.016) if _black else Color("17181b"))
	for i in range(_coming.size() - 1, -1, -1):
		var c := _coming[i]
		if not is_instance_valid(c["z"]) or c["z"].is_queued_for_deletion():
			_coming.remove_at(i)
			continue
		c["t"] -= delta
		if c["t"] <= 0.0:
			var z: Zombie = c["z"]
			z.position = world._free_spot(c["at"])
			world.floors._show(z, true)
			z.alert(player.position)
			_coming.remove_at(i)
	_tick -= delta
	if _tick > 0.0 or world.plan == null:
		return
	_tick = 0.5
	_ready_twin()
	_light_up()
	_stir()
	_wade()


## 닫힌 전동차에 갇힌 것들. 곁을 지나가면 안에서 두드리는 소리가 나요
func _stir() -> void:
	if not world.deep or world.now < _thump:
		return
	var best := 420.0
	var who: Zombie = null
	for z: Zombie in main.zombies.get_children():
		var d := z.position.distance_to(player.position)
		if d < best and randf() < 0.5 and Subway.train_row(world.plan, world.cell_of(z.position)) >= 0 and not world.sight_clear(z.position, player.position):
			best = d
			who = z
	_thump = world.now + randf_range(1.2, 5.0) * world.rush
	if who != null:
		Sfx.play("bash", who.position, -9.0, randf_range(0.6, 0.85))


## 이 칸이 땅속과 땅 위를 잇는 계단이면, 건너편 계단 칸. 아니면 (-1, -1)
func partner(stair: Vector2i) -> Vector2i:
	var t := world.thing_at(stair)
	if world.plan == null or not t.get("id", "") in ["mhole", "mup"]:
		return Vector2i(-1, -1)
	var n := int(t["n"])
	var key := world.sector_key(stair)
	if Lab.has(world.plan, key):
		return Lab.partner(world.plan, stair)
	var here := _side(key, n)
	var there := _side(Subway.up(key) if key.y < 0 else Subway.down(key), n)
	if there.is_empty():
		return Vector2i(-1, -1)
	return there[clampi(here.find(stair), 0, there.size() - 1)]


## 그 구역에 있는 n번 출구의 계단 칸들. 왼쪽부터
func _side(key: Vector2i, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if key.y < 0:
		for e: Array in Subway.exits(world.plan, Subway.up(key)):
			if e[1] == n:
				out.append(e[0])
	else:
		var s := world._ensure(key)
		if s != null:
			for c: Vector2i in s.things:
				if s.things[c]["id"] == "mhole" and int(s.things[c]["n"]) == n:
					out.append(c)
	out.sort()
	return out


## 계단 앞의 설 수 있는 칸
func foot(stair: Vector2i) -> Vector2i:
	return world.floors.landing(stair, 0)


## 계단 한가운데를 지났어요. 건너편으로 옮겨요. 막혀 있으면 false
func cross(stair: Vector2i) -> bool:
	var to := partner(stair)
	if to.x < 0:
		player.message.emit("통로가 무너져서 더 갈 수 없다")
		return false
	if _barred(world.sector_key(to)):
		return false
	var from := player.position
	world.focus(world.center_of(to))
	var out := foot(to)
	if out.x < 0:
		world.focus(from)
		player.message.emit("계단 끝이 막혀 있다")
		return false
	var at := world.center_of(out)
	for z: Zombie in main.zombies.get_children():
		if z.level == 0 and z.visible and z.state == Zombie.State.CHASE and z.position.distance_to(from) < FOLLOW:
			var wait := 1.0 + z.position.distance_to(from) / z.chase_speed()
			world.floors._show(z, false)
			z.position = at
			_coming.append({"z": z, "t": wait, "at": at})
	_bring(from, at)
	player.position = world.center_of(to)
	world.deep = player.position.y < 0.0
	if main.weather != null:
		main.cycle.set_air()
	var key := Subway.up(world.sector_key(to))
	if world.deep and world.plan.stops.has(key):
		been[key] = true
	_tick = 0.0
	return true


## 맨홀 뚜껑(땅 위)이나 사다리(땅속)로 오르내려요. 놈들은 사다리를 못 타서 따라오지 못해요. 돌려주는 것은 알림
func climb(cell: Vector2i) -> String:
	var key := world.sector_key(cell)
	if Lab.slot_of(key) >= 0 or world.thing_at(cell).get("id", "") == "labtrap":
		return labs.climb(cell)
	var up := key.y < 0
	var there := Subway.up(key) if up else Subway.down(key)
	var to := Sewer.way_of(world._ensure(there))
	if to.x < 0:
		return "뚜껑 위에 무언가 얹혀 있어 꿈쩍하지 않는다" if up else "안쪽이 무너져 막혔다"
	var from := player.position
	world.focus(world.center_of(to))
	var out := to
	if not up:
		out = Vector2i(-1, -1)
		for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if out.x < 0 and world.tile_at(to + d) == "f":
				out = to + d
	if out.x < 0:
		world.focus(from)
		return "사다리 끝이 막혀 있다"
	_bring(from, world.center_of(out))
	player.position = world.center_of(out)
	world.deep = player.position.y < 0.0
	if main.weather != null:
		main.cycle.set_air()
	_tick = 0.0
	return "뚜껑을 밀어 올리고 밖으로 나왔다" if up else "사다리를 다 내려왔다. 발밑에서 물소리가 난다"


## 하수도의 물에 들어가면 젖고 더러워져요. 위에 비가 많이 오면 둑길까지 물이 올라와요
func _wade() -> void:
	if not world.deep or player.dead:
		return
	var code := world.paving_at(world.cell_of(player.position).x, world.cell_of(player.position).y)
	if code < Sewer.FIRST or code >= Lab.FIRST:
		return
	var flood := Weather.rain_at(world.now, world.seed) > 0.55
	if flood and world.now - _wade_said > 400.0:
		_wade_said = world.now
		player.message.emit("위에서 비가 쏟아지나 보다. 물이 둑길까지 차오른다")
	if Sewer.is_water(code) or flood and (code - Sewer.FIRST) % 3 == Sewer.WALK:
		player.wet = minf(85.0, player.wet + (3.0 if Sewer.is_water(code) else 1.0))
		player.vit.dirt = minf(100.0, player.vit.dirt + 0.35)
		if _was.distance_to(player.position) > 10.0 and randf() < 0.6:
			Sfx.play("splash", player.position, -15.0, randf_range(0.85, 1.15))
			world.make_noise(player.position, 130.0)
	_was = player.position


## 얕은 계단 칸에서 얼마나 내려왔는지 0~1. 철판으로 덮었으면 0
func dip(step: Vector2i, pos: Vector2) -> float:
	if shut(Subway.down(world.sector_key(step))):
		return 0.0
	var way := -1.0 if int(world.thing_at(step).get("rot", 0)) == 0 else 1.0
	return clampf(0.5 + (pos.y - world.center_of(step).y) * way / WorldMap.TILE, 0.0, 1.0)


## 철판으로 덮은 입구라서 들어설 수 없는지. 다가서면 안에서 한마디 해요
func closed(stair: Vector2i) -> bool:
	return world.thing_at(stair).get("id", "") == "mhole" and _barred(Subway.down(world.sector_key(stair)))


## 계단 밑이 막힌 승강장인지
func shut(key: Vector2i) -> bool:
	return key.y < 0 and Subway.folk(world.plan, key) != "" and main.forts.alive(key) and main.forts.mood(key) < 3


## 아래 승강장에 사람들이 살면 계단 밑을 막아 뒀어요. 얼굴을 익힌 뒤에는 열어 줘요. 안에서 나가는 사람은 안 막아요
func _barred(key: Vector2i) -> bool:
	if not shut(key):
		return false
	var kind := Subway.folk(world.plan, key)
	if world.now >= _said:
		_said = world.now + 5.0 * world.rush
		Sfx.play("bash", player.position, -14.0, 1.2)
		player.message.emit("계단 밑을 철판으로 막아 놨다. 안쪽에서 목소리가 난다. \"%s\"" % {"market": "위쪽은 안 열어요! 살 거 있으면 선로로 돌아와요!",
			"crew": "여긴 막혔어. 선로로 걸어와.", "dark": "위에서 빛이 샌다. 닫아. 닫으라고."}[kind])
	return true


## 같이 다니는 아이들과 개, 짐승도 함께 가요.
func _bring(from: Vector2, at: Vector2) -> void:
	for s: Node in get_tree().get_nodes_in_group("survivors"):
		if s is Survivor and s.mind.get("follow", false) and s.position.distance_to(from) < 420.0:
			s.position = world._free_spot(at)
	for a: Animal in get_tree().get_nodes_in_group("animals"):
		if not a.rec.is_empty() and a.rec["heel"] and a.position.distance_to(from) < 420.0:
			a.position = world._free_spot(at)
			a.home = a.position


## 계단 가까이에 있으면 건너편을 미리 만들어 둬요. 오르내릴 때 화면이 안 멈춰요.
func _ready_twin() -> void:
	if world.aboard:
		return                       # 트레일러가 선 구역을 남겨 둬요 (rig.gd)
	var here := world.cell_of(player.position)
	var key := world.sector_key(here)
	var lab := labs.twin_of(here)
	if lab.x < 0:
		lab = Cellar.twin_of(world, here)
	if lab.x >= 0:
		world.twin(lab)
		return
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := key + Vector2i(dx, dy)
			var up := Subway.up(k)
			if world.is_loaded(k) and world.plan.sewers.get(up, {}).get("hole", false):
				var way := Sewer.way_of(world._sectors[k])
				if way.x >= 0 and Traces._cheb(way, here) <= NEAR_STAIR:
					world.twin(up if k.y < 0 else Subway.down(k))
					return
			if not world.is_loaded(k) or not (world.plan.stops.has(up) or world.plan.shafts.has(up)):
				continue
			for n in 2:
				var side := _side(k, n)
				if not side.is_empty() and Traces._cheb(side[0], here) <= NEAR_STAIR:
					world.twin(up if k.y < 0 else Subway.down(k))
					return
	world.twin(Vector2i(-9999, -9999))


# ---------------------------------------------------------------- 불빛

## 땅속에서 켜져 있는 불빛들: 전기가 살아 있으면 역의 등, 아니면 출구 표시등과 계단으로 새어 드는 햇빛
func lamps() -> Array[Array]:
	return _spots if world.deep else ([] as Array[Array])


func _light_up() -> void:
	_spots.clear()
	if not world.deep:
		return
	var here := world.cell_of(player.position)
	var key := world.sector_key(here)
	if Lab.slot_of(key) >= 0:
		labs.lights(_spots)
		return
	var day: float = 1.0 - main.cycle.darkness
	Cellar.lights(world, _spots, day)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := key + Vector2i(dx, dy)
			var up := Subway.up(k)
			if world.plan.sewers.has(up):
				_pipe_lights(k, world.plan.sewers[up], day)
				continue
			var stop := world.plan.stops.has(up)
			if not stop and not world.plan.shafts.has(up):
				continue
			var done := {}
			for e: Array in Subway.exits(world.plan, up):
				if done.has(e[1]):
					continue
				done[e[1]] = true
				var mid := world.center_of(e[0]) + Vector2(WorldMap.TILE * 0.5, WorldMap.TILE * (1.2 if e[2] == 0 else -0.2))
				_spots.append([mid, Color(0.75, 0.86, 1.0).lerp(Color(0.35, 0.95, 0.55), 1.0 - day), 0.35 + 0.75 * day, 1.1 + 0.9 * day])
			var kind := Subway.folk(world.plan, k)
			if kind != "" and main.forts.alive(k):
				# 사는 사람들이 켜 둔 등. 불 끈 사람들은 전기가 와도 안 켜요
				if kind != "dark":
					for x in range(9, 58, 8):
						for y: int in [23, 39]:
							_spots.append([world.center_of(k * 64 + Vector2i(x, y)), Color(1.0, 0.8, 0.52), 0.62 + 0.1 * float(posmod(x * 7 + y, 4)), 1.5])
				continue
			if stop and world.mains:
				var rank: int = world.plan.stops[up]["rank"]
				var o := k * 64
				for x in range(int(Subway.LONG[rank][0]) + 4, int(Subway.LONG[rank][1]), 9):
					for y in ([24, 39] if rank > 0 else [25, 38]) + ([27 - int(Subway.PLATFORM[rank]) - 6] if rank > 0 and x > 14 and x < 50 else []):
						if posmod(hash([x, y, up.x]), 5) > 0:
							_spots.append([world.center_of(o + Vector2i(x, y)), Color(0.86, 0.95, 1.0), 0.85, 1.9])
	_spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(player.position) < b[0].distance_squared_to(player.position))


## 하수도의 불빛: 뚜껑 구멍으로 새는 햇빛, 전기가 살아 있으면 관리등, 빗물 터널 마을의 건전지 꼬마등
func _pipe_lights(k: Vector2i, one: Dictionary, day: float) -> void:
	if not world.is_loaded(k):
		return
	if one["hole"]:
		var way := Sewer.way_of(world._sectors[k])
		if way.x >= 0:
			_spots.append([world.center_of(way) + Vector2(0, WorldMap.TILE * 0.7), Color(0.75, 0.86, 1.0), 0.22 + 0.7 * day, 1.0 + 0.7 * day])
	if one["kind"] == "heart":
		for p: Vector2i in [Vector2i(24, 25), Vector2i(39, 25), Vector2i(31, 37)]:
			if world.mains or one["city"] == "레드필드":
				_spots.append([world.center_of(k * 64 + p), Color(1.0, 0.78, 0.5), 0.7, 1.7])
	elif world.mains:
		for p: Vector2i in [Vector2i(14, 31), Vector2i(49, 31), Vector2i(31, 14), Vector2i(31, 49)]:
			if world.tile_at(k * 64 + p) == "f":
				_spots.append([world.center_of(k * 64 + p), Color(1.0, 0.86, 0.62), 0.5, 1.5])


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"known": known, "pipes": pipes.keys(), "labs": labs.to_save(), "been": been.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y])}


func from_save(d: Dictionary) -> void:
	known = d.get("known", false)
	labs.from_save(d.get("labs", {}))
	pipes.clear()
	for name: String in d.get("pipes", []):
		pipes[name] = true
	been.clear()
	for k: Array in d.get("been", []):
		been[Vector2i(int(k[0]), int(k[1]))] = true
	world.deep = player.position.y < 0.0
