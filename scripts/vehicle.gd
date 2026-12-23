class_name Vehicle
extends Node2D
## 탈것: 자전거, 오토바이, 자동차, 보트, 헬기, 경비행기.
## 여기서는 규칙만 계산해요 (그리기는 iso_view.gd). 플레이어가 타고 있을 때만 움직여요.
##  - 땅 위 탈것은 맨땅(도로, 풀밭, 모래)만 다녀요. 도로에서 가장 빠르고 풀밭과 모래에서는 느려요.
##  - 보트는 물 위만 다녀요. 헬기와 비행기는 떠 있는 동안 무엇이든 넘어가요.
##  - 엔진 소리는 멀리 퍼져서 좀비를 불러요. 자전거와 노 젓는 보트만 조용해요.
##  - 숙련도(books.gd)가 낮으면 느리고 연료를 많이 써요. 헬기와 비행기는 교본을 읽어야 뜰 수 있어요.

## tank = 연료통 크기(가득 채우면 달릴 수 있는 초), noise = 소리가 퍼지는 거리, ram = 좀비를 칠 때의 위력,
## cover = 타고 있으면 좀비가 사람 대신 차체를 때림, trunk = 짐칸에 실을 수 있는 무게(kg)
const KINDS := {
	"bicycle": {"name": "자전거", "speed": 430.0, "accel": 520.0, "turn": 6.0, "noise": 70.0, "tank": 0.0, "hp": 60.0,
		"trunk": 5.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.0, "rough": 0.7},
	"motorcycle": {"name": "오토바이", "speed": 900.0, "accel": 640.0, "turn": 4.2, "noise": 520.0, "tank": 480.0, "hp": 120.0,
		"trunk": 10.0, "skill": "bike", "medium": "ground", "cover": false, "ram": 0.35, "rough": 0.7},
	"car": {"name": "자동차", "speed": 820.0, "accel": 420.0, "turn": 2.8, "noise": 460.0, "tank": 600.0, "hp": 320.0,
		"trunk": 80.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.0, "rough": 0.55},
	"boat": {"name": "보트", "speed": 560.0, "accel": 260.0, "turn": 2.0, "noise": 380.0, "tank": 500.0, "hp": 200.0,
		"trunk": 60.0, "skill": "sail", "medium": "water", "cover": false, "ram": 0.0, "rough": 1.0},
	"helicopter": {"name": "헬기", "speed": 1300.0, "accel": 520.0, "turn": 2.4, "noise": 1100.0, "tank": 300.0, "hp": 250.0,
		"trunk": 60.0, "skill": "heli", "medium": "air", "cover": true, "ram": 0.0, "rough": 1.0},
	"plane": {"name": "경비행기", "speed": 2100.0, "accel": 480.0, "turn": 1.3, "noise": 900.0, "tank": 360.0, "hp": 180.0,
		"trunk": 40.0, "skill": "plane", "medium": "air", "cover": true, "ram": 0.0, "rough": 1.0},
}
const REPAIR_HP := 40.0          # 수리 한 번에 돌아오는 내구도
const WRECK_PARTS := 3           # 완전히 망가진 것을 되살리는 첫 수리에 드는 부품 (그 뒤로는 1개씩)
## 세워 두면 길을 막는 큰 탈것: 가운데에서 앞뒤로 차지하는 길이. 망가진 것은 밟고 넘어 다닐 수 있어요
const BLOCK_LEN := {"car": 28.0, "helicopter": 36.0, "plane": 48.0}
const FUEL_PER_CAN := 150.0      # 연료통 하나로 채워지는 양 (달릴 수 있는 초)
const FLY_LIFT := 2.9            # 떠 있을 때의 높이 (낮은 건물 높이를 1로 쳤을 때). 높은 건물보다 높아요
const RADIUS := 15.0
const TAXI := 0.42               # 비행기가 땅에서 낼 수 있는 속도 (최고 속도 대비). 이 속도가 돼야 떠요
const CRUISE_MIN := 0.5          # 비행기는 떠 있는 동안 이보다 느려질 수 없어요

var id := ""
var kind := "car"
var world: WorldMap
var heading := Vector2.RIGHT     # 향하고 있는 방향 (지도 기준)
var speed := 0.0
var fuel := 0.0
var hp := 100.0
var air := false                 # 떠 있는지
var alt := 0.0                   # 화면에 보이는 높이 (0 = 내려앉음, 1 = 다 떴음)
var level := 0                   # 내려앉은 옥상의 층수 (0 = 땅. 헬기만)
var _clear := 0.0                 # 아래 건물에 닿지 않게 더 떠오른 높이
var used := false                # 플레이어가 타거나 연료를 넣거나 고치거나 짐을 실은 적이 있는지 (그런 것만 저장해요)
var wear := {}                   # 짐칸에 실은 무기의 남은 내구도: "w:이름" → 내구도
var cargo := {}                  # 짐칸에 실은 물건: 이름 → 개수
var rider: Player = null
var spin := 0.0                  # 프로펠러 회전 (그리기용)
var tint := 0                    # 색 (그리기용)

var _noise_t := 0.0
var _sound_t := 0.0
var _dry_told := false
var _parked: Array[Vector2i] = []   # 지금 막고 있는 칸들


func _ready() -> void:
	add_to_group("vehicles")
	update_parking()


func _exit_tree() -> void:
	if not _parked.is_empty() and is_instance_valid(world) and world.is_inside_tree():
		world.unpark(self, _parked)
	_parked = []


## 세워 두면 길을 막고, 타거나 망가지면 풀어요. 바뀐 게 없으면 아무 일도 안 해요. 새 안전 구역이 생겼으면 true
func update_parking() -> bool:
	var cells: Array[Vector2i] = []
	if rider == null and not air and level == 0 and not broken() and BLOCK_LEN.has(kind):
		var reach: float = BLOCK_LEN[kind]
		for k: float in [0.0, -0.5, 0.5, -1.0, 1.0]:
			var c := world.cell_of(position + heading * reach * k)
			if not cells.has(c) and WorldMap.GROUND.contains(world.tile_at(c)):
				cells.append(c)
	if cells == _parked:
		return false
	if not _parked.is_empty():
		world.unpark(self, _parked)
	_parked = cells
	return world.park(self, cells) if not cells.is_empty() else false


## 화면에 보이는 높이 (낮은 건물 높이를 1로 쳤을 때)
func height() -> float:
	return lerpf(world.lift_of(level), FLY_LIFT + _clear, alt)


## 높은 건물 위를 지날 때는 부딪히지 않게 더 높이 떠요.
func _rise_over(delta: float) -> void:
	var need := 0.0
	for k: float in [0.0, 90.0, 190.0]:
		need = maxf(need, world.lift_of(world.roof_of(world.cell_of(position + heading * k * signf(speed + 0.01)))) + 0.7 - FLY_LIFT)
	_clear = lerpf(_clear, need, minf(1.0, delta * (4.0 if need > _clear else 1.2)))


## 여기 내려앉으면 몇 층인지. 못 내리면 -1. 헬기는 평평한 지붕에도 내려요.
func landing_level(pos: Vector2) -> int:
	var was := air
	air = false
	var ok := fits(pos)
	air = was
	if ok:
		return 0
	if kind != "helicopter":
		return -1
	var roof := world.roof_of(world.cell_of(pos))
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := world.cell_of(pos + off * RADIUS)
		if roof <= 0 or not world.walkable(c, roof):
			return -1
	return roof


func stats() -> Dictionary:
	return KINDS[kind]


func label() -> String:
	return KINDS[kind]["name"]


func broken() -> bool:
	return hp <= 0.0


func fuel_pct() -> int:
	var tank: float = KINDS[kind]["tank"]
	return 100 if tank <= 0.0 else roundi(fuel / tank * 100.0)


func skill_level() -> int:
	var skill: String = KINDS[kind]["skill"]
	if skill == "" or rider == null:
		return Books.MAX_LEVEL
	return int(rider.prof.get(skill, 0))


## 노를 젓는 중인지 (항해를 안 배웠거나 연료가 없는 보트)
func rowing() -> bool:
	return kind == "boat" and (skill_level() < 1 or fuel <= 0.0)


func _process(delta: float) -> void:
	update_parking()
	var up := air
	alt = move_toward(alt, 1.0 if up else 0.0, delta * 0.8)
	if alt > 0.0:
		_rise_over(delta)
	if rider != null and (air or absf(speed) > 10.0):
		spin += delta * (26.0 if air else 10.0)


## 이 자리에 설 수 있는지: 땅 위 탈것은 맨땅, 보트는 물, 땅에 있는 비행기는 포장된 길
func fits(pos: Vector2) -> bool:
	if air:
		return world.inside(world.cell_of(pos))
	if _hits_parked(pos):
		return false
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var t := world.tile_at(world.cell_of(pos + off * RADIUS))
		match kind:
			"boat":
				if t != "~":
					return false
			"plane":
				if t != ".":
					return false
			_:
				if not WorldMap.OPEN.contains(t):
					return false
	return true


## 다른 세워 둔 탈것과 겹치는지. 이미 겹쳐 있던 칸은 빠져나올 수 있게 봐줘요.
func _hits_parked(pos: Vector2) -> bool:
	if kind == "boat":
		return false
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := world.cell_of(pos + off * RADIUS)
		if not world.parked.has(c) or world.parked[c] == self:
			continue
		var already := false
		for off2: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			if world.cell_of(position + off2 * RADIUS) == c:
				already = true
		if not already:
			return true
	return false


## 한 프레임 움직여요. 좀보이드처럼 몰아요:
##   gas = 1 (W: 앞으로), -1 (S: 브레이크, 멈춘 뒤에는 후진), 0 (손을 뗌)
##   steer = -1 (A: 왼쪽으로 꺾기), 1 (D: 오른쪽으로 꺾기)
## 후진할 때는 차 꽁무니가 꺾는 쪽으로 돌아요 (실제 차처럼 좌우가 반대로 느껴져요).
func step(delta: float, gas: float, steer: float) -> void:
	var st: Dictionary = KINDS[kind]
	var skill: String = st["skill"]
	var lvl := skill_level()
	var top: float = st["speed"] * (Books.speed_factor(skill, lvl) if skill != "" else 1.0)
	var motor: bool = st["tank"] > 0.0 and not rowing()
	if kind == "boat" and rowing():
		top = st["speed"] * 0.3
	elif st["tank"] > 0.0 and fuel <= 0.0:
		top = 0.0
		if not _dry_told and gas != 0.0:
			_dry_told = true
			rider.message.emit("연료가 떨어졌어요")
	if kind == "bicycle" and rider.exhausted:
		top *= 0.5
	if broken():
		top = 0.0
	var min_speed := 0.0
	var back := top * 0.35          # 후진 최고 속도
	if st["medium"] == "air":
		if air and kind == "plane":
			min_speed = top * CRUISE_MIN
			back = 0.0
		elif not air:
			# 헬기는 땅에서 못 굴러가고, 비행기는 도로 위를 천천히 달려요.
			top = 0.0 if kind == "helicopter" else top * TAXI
			back = 0.0 if kind == "helicopter" else top * 0.3
	else:
		# 길이 아닌 곳에서는 느려요.
		var under := world.tile_at(world.cell_of(position))
		if under == ",":
			top *= st["rough"]
		elif under == ":":
			top *= st["rough"] * 0.75
		back = top * 0.35

	# 가속, 브레이크, 후진
	var accel: float = st["accel"]
	if gas > 0.0:
		speed = move_toward(speed, maxf(top, min_speed), accel * delta * (2.2 if speed < 0.0 else 1.0))
	elif gas < 0.0:
		if speed > maxf(min_speed, 15.0):
			speed = move_toward(speed, min_speed, accel * 2.4 * delta)   # 브레이크
		else:
			speed = move_toward(speed, minf(-back, min_speed), accel * 0.7 * delta)   # 후진
	else:
		speed = move_toward(speed, min_speed, accel * 0.6 * delta)   # 손을 떼면 서서히 멈춰요
	if speed > top and gas >= 0.0 and top >= min_speed:
		speed = move_toward(speed, top, accel * 1.5 * delta)       # 풀밭에 들어서면 느려져요

	# 핸들: 달리고 있어야 꺾여요 (헬기는 제자리에서도 돌아요). 후진 중에는 반대로 돌아요.
	if steer != 0.0:
		var grip := clampf(absf(speed) / 220.0, 0.0, 1.0)
		if kind == "helicopter" and air:
			grip = 1.0
		elif kind == "bicycle":
			grip = clampf(absf(speed) / 90.0, 0.0, 1.0)
		var way := -1.0 if speed < 0.0 else 1.0
		heading = heading.rotated(steer * way * st["turn"] * grip * delta)

	if motor and top > 0.0:
		if gas != 0.0:
			fuel = maxf(0.0, fuel - delta * Books.fuel_factor(skill, lvl))
		elif air:
			fuel = maxf(0.0, fuel - delta * 0.5 * Books.fuel_factor(skill, lvl))   # 떠 있기만 해도 연료가 줄어요
	if kind == "bicycle" and gas != 0.0:
		rider.stamina = maxf(0.0, rider.stamina - 5.0 * delta)
		if rider.stamina <= 0.0:
			rider.exhausted = true

	# 움직이기: 막히면 벽을 따라 미끄러지고, 세게 박으면 탈것이 상해요.
	var move := heading * speed * delta
	if move != Vector2.ZERO:
		if fits(position + move):
			position += move
		else:
			var hit := absf(speed)
			if fits(position + Vector2(move.x, 0)):
				position.x += move.x
				speed *= 0.6
			elif fits(position + Vector2(0, move.y)):
				position.y += move.y
				speed *= 0.6
			else:
				speed = 0.0
			if hit > 320.0:
				damage((hit - 320.0) * (0.25 if kind == "plane" else 0.06))
				rider.message.emit("쿵! %s이(가) 상했어요" % label())
				Sfx.play("bash", position)
				get_tree().call_group("fx_shake", "shake", 6.0)
	if not air and st["medium"] != "water":
		_ram(st)

	# 엔진 소리: 좀비가 듣고 몰려와요.
	if absf(speed) > 30.0 or air:
		_noise_t -= delta
		if _noise_t <= 0.0:
			_noise_t = 0.6
			var loud: float = 60.0 if (rowing() or kind == "bicycle") else st["noise"]
			world.make_noise(position, loud * (0.55 + 0.45 * minf(1.0, absf(speed) / maxf(1.0, st["speed"]))))
		_sound_t -= delta
		if _sound_t <= 0.0 and motor:
			_sound_t = 0.22 if air else 0.3
			Sfx.play("rotor" if air else "engine", null, -9.0)

	# 떠 있는데 연료가 떨어지면 그 자리에 떨어져요.
	if air and fuel <= 0.0:
		_fall()


## 달리다가 좀비를 치면 좀비가 다치고 탈것도 조금 상해요. 자전거로는 부딪히면 멈출 뿐이에요.
func _ram(st: Dictionary) -> void:
	var fast := absf(speed)
	if fast < 120.0:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.level != 0 or z.position.distance_squared_to(position) > 30.0 * 30.0:
			continue
		var ram: float = st["ram"]
		if ram <= 0.0:
			speed *= 0.3
			z.push(position, 40.0, 0.3)
			return
		z.hurt(fast * 0.22 * ram, position, false)
		z.push(position, 70.0 * ram, 0.5)
		var tough := 0.5 if skill_level() >= 3 else 1.0
		damage(3.0 * tough / ram)
		speed *= 0.86 if ram >= 1.0 else 0.5
		Sfx.play("hit", position)


func damage(amount: float) -> void:
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		speed = 0.0
		if rider != null and not air:
			rider.message.emit("%s이(가) 완전히 망가졌어요" % label())
			rider.dismount()


## Space: 이륙하거나 착륙해요. 화면에 띄울 말을 돌려줘요.
func toggle_flight() -> String:
	var st: Dictionary = KINDS[kind]
	if st["medium"] != "air":
		return ""
	if not air:
		if skill_level() < 1:
			return "%s 조종법을 몰라요. '%s 1권'을 찾아서 읽어야 해요" % [label(), Books.SKILLS[st["skill"]]["book"]]
		if broken():
			return "망가져서 뜰 수 없어요"
		if fuel <= 0.0:
			return "연료가 없어요"
		if kind == "plane" and speed < st["speed"] * Books.speed_factor("plane", skill_level()) * TAXI * 0.9:
			return "속도가 모자라요. 곧게 뻗은 도로를 더 달려야 해요"
		air = true
		return "이륙!"
	# 내리기: 헬기는 빈 땅이나 평평한 지붕, 비행기는 도로 위에만 내려요.
	var floor_at := landing_level(position)
	if floor_at < 0:
		return "여기에는 내릴 수 없어요 (%s)" % ("포장된 도로 위에서만 내려요" if kind == "plane" else "빈 땅이나 평평한 지붕 위에서 내려요")
	air = false
	level = floor_at
	if kind == "helicopter":
		speed = 0.0
	return "지붕에 내려앉았어요" if level > 0 else "착륙했어요"


## 떠 있다가 연료가 떨어졌을 때: 아래가 내릴 수 있는 곳이면 거칠게 내려앉고, 아니면 추락해요.
func _fall() -> void:
	var floor_at := landing_level(position)
	air = false
	level = maxi(0, floor_at)
	if floor_at >= 0:
		speed *= 0.5
		hp = maxf(1.0, hp - 40.0)
		rider.message.emit("연료가 떨어져서 거칠게 내려앉았어요")
		rider.hurt(12.0, "", true)
		return
	# 가까운 빈 땅을 찾아 거기에 처박혀요.
	var here := world.cell_of(position)
	var spot := here
	var best := INF
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			var c := here + Vector2i(dx, dy)
			if world.is_open(c) and Vector2(dx, dy).length_squared() < best:
				best = Vector2(dx, dy).length_squared()
				spot = c
	position = world.center_of(spot)
	speed = 0.0
	hp = 0.0
	alt = 0.0
	var who := rider
	who.message.emit("연료가 떨어져서 추락했어요!")
	get_tree().call_group("fx_shake", "shake", 14.0)
	Sfx.play("break", position)
	who.dismount()
	who.hurt(70.0, "", true)


## 연료통 하나를 넣어요. 넣었으면 true
func refuel() -> bool:
	var tank: float = KINDS[kind]["tank"]
	if tank <= 0.0 or fuel >= tank - 1.0:
		return false
	fuel = minf(tank, fuel + FUEL_PER_CAN)
	_dry_told = false
	used = true
	return true


func hp_pct() -> int:
	return ceili(hp / float(KINDS[kind]["hp"]) * 100.0)


func can_repair() -> bool:
	return hp < float(KINDS[kind]["hp"])


## 다음 수리 한 번에 드는 부품 수
func repair_cost() -> int:
	return WRECK_PARTS if broken() else 1


## 한 번 고쳐요. 부품은 부르는 쪽(player.gd)에서 내요.
func repair() -> void:
	hp = minf(KINDS[kind]["hp"], hp + REPAIR_HP)
	used = true


# ---------------------------------------------------------------- 짐칸

func trunk_cap() -> float:
	return KINDS[kind]["trunk"]


func cargo_weight() -> float:
	var total := 0.0
	for item: String in cargo:
		total += cargo[item] * Gear.weight_of(item)
	return total


## 이 물건이 몇 개까지 더 들어가는지
func room_for(item: String) -> int:
	if Gear.is_single(item) and cargo.has(item):
		return 0
	return maxi(0, floori((trunk_cap() - cargo_weight()) / Gear.weight_of(item) + 0.001))


## 짐칸의 물건 수를 n만큼 바꿔요 (빼려면 음수).
func add_cargo(item: String, n: int) -> void:
	cargo[item] = int(cargo.get(item, 0)) + n
	if cargo[item] <= 0:
		cargo.erase(item)
		wear.erase(item)
	used = true


func to_record() -> Dictionary:
	return {"id": id, "kind": kind, "x": position.x, "y": position.y, "dir": heading.angle(),
		"fuel": fuel, "hp": hp, "air": air, "tint": tint, "cargo": cargo.duplicate(), "wear": wear.duplicate(), "level": level}


func from_record(d: Dictionary) -> void:
	id = String(d["id"])
	kind = String(d["kind"])
	position = Vector2(float(d["x"]), float(d["y"]))
	heading = Vector2.from_angle(float(d["dir"]))
	fuel = float(d["fuel"])
	hp = float(d["hp"])
	air = bool(d.get("air", false))
	alt = 1.0 if air else 0.0
	tint = int(d.get("tint", 0))
	level = int(d.get("level", 0))
	cargo = {}
	for item: String in d.get("cargo", {}):
		cargo[item] = int(d["cargo"][item])
	wear = {}
	for item: String in d.get("wear", {}):
		wear[item] = int(d["wear"][item])
