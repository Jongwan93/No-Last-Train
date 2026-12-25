class_name WorldEvents
extends Node
## 세상에서 벌어지는 일들. 나와 상관없이 날마다 정해진 때에 일어나고, 가 보면 흔적이 남아 있어요.
##   heli    헬기가 지나가요. 소리를 따라 좀비가 우르르 움직여요
##   drop    보급품이 낙하산으로 떨어져요. 다른 사람들도 그걸 봤어요
##   crash   헬기가 연기를 끌며 떨어져요. 잔해에 쓸 만한 것과 불이 남아요
##   gunship 무장 헬기가 움직이는 것은 다 쏴요. 지붕 아래로 숨어야 해요
##   shots   멀리서 총소리가 이어져요. 가 보면 쓰러진 사람과 탄피가 있어요
##   wreck   어디선가 차가 들이받아요. 경적이 한참 울려요
##   camp    누가 천막을 치고 불을 피웠어요
##   horde   큰 무리가 이쪽에서 저쪽으로 지나가요. 낮에도 와요
##   call    누가 라디오로 도와 달라고 해요. 진짜일 수도, 함정일 수도 있어요
##   rescue  구조 헬기가 온다는 방송. 역시 진짜일 수도, 함정일 수도 있어요
## 언제 무엇이 일어날지는 아침에 정해 둬서(today), 라디오가 미리 알려 줄 수 있어요 (radio.gd).

## 처음 나오는 날, 나올 무게, 자취가 남는 시간(초)
const KINDS := {
	"shots": {"from": 2, "weight": 22, "stay": 7200.0},
	"wreck": {"from": 2, "weight": 15, "stay": 14400.0},
	"heli": {"from": 2, "weight": 11, "stay": 0.0},
	"camp": {"from": 3, "weight": 14, "stay": 7200.0},
	"drop": {"from": 3, "weight": 13, "stay": 10800.0},
	"horde": {"from": 4, "weight": 14, "stay": 0.0},
	"call": {"from": 4, "weight": 14, "stay": 7200.0},
	"crash": {"from": 5, "weight": 7, "stay": 36000.0},
	"gunship": {"from": 7, "weight": 6, "stay": 0.0},
}
const NEAR := 1500.0              # 일이 벌어지는 자리는 이보다 멀고
const FAR := 2450.0               # 이보다 가까워요
const STAGE := 2600.0             # 이만큼 다가가면 그 자리에 흔적을 차려요
const FLY_SPEED := {"helicopter": 430.0, "plane": 760.0}
const NOISE := {"helicopter": 1000.0, "plane": 700.0}
const GUN_TIME := 38.0            # 무장 헬기가 머무는 시간
const FALL := 7.0                 # 낙하산이 내려오는 시간
const HORDE_LIMIT := 260.0

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var radio: Radio
var auto := true                  # 시험할 때는 꺼 둬요
var live: Array = []              # 오늘 일어날 일과 아직 자취가 남은 일
var air: Array = []               # 하늘에 떠 있는 것들
var falling: Array = []           # 내려오는 낙하산
var horde: Array = []             # 지나가는 무리 (Zombie)
var horde_path: Array[Vector2] = []
var _horde_t := 0.0
var _tick := 0.0
var _beat := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _exit_tree() -> void:
	for a: Dictionary in air:
		a["car"].free()
	air.clear()


# ---------------------------------------------------------------- 날마다 정하기

## 그날 일어날 일들. 지도 씨앗과 날짜로 정해져요: [[종류, 아침부터 흐른 시간, 주사위(0~1)]]
static func plan_of(day: int, salt: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([day, salt, "events"])
	var out := []
	if day == rescue_day(salt):
		out.append(["rescue", 2000.0, r.randf()])
	var n: int = 0 if day < 2 else [0, 1, 1, 2, 2, 3][r.randi_range(0, 5)]
	for i in n:
		var total := 0
		for k: String in KINDS:
			total += KINDS[k]["weight"] if day >= KINDS[k]["from"] else 0
		var roll := r.randi_range(0, total - 1)
		for k: String in KINDS:
			if day < KINDS[k]["from"]:
				continue
			roll -= KINDS[k]["weight"]
			if roll < 0:
				# 총소리와 헬기는 밤에도 있지만 나머지는 거의 낮에 일어나요.
				out.append([k, r.randf_range(300.0, 5600.0 if k in ["shots", "wreck", "horde"] else 3200.0), r.randf()])
				break
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


static func rescue_day(salt: int) -> int:
	return 6 + absi(hash([salt, "rescue"])) % 5


## 아침마다. 오늘 일어날 일의 자리까지 정해요
func on_day(day: int) -> void:
	live = live.filter(func(e: Dictionary) -> bool: return e["until"] > world.now)
	if not auto:
		return
	for p: Array in plan_of(day, world.seed):
		plan(p[0], (day - 1) * 7200.0 + p[1], p[2])
	# 처음 며칠은 여기저기서 총소리와 사고가 끊이지 않고, 도와 달라는 사람도 많아요.
	if Era.id == "first" and day <= 6:
		for i in 3:
			plan(["shots", "wreck", "call", "heli"][_rng.randi_range(0, 3)], (day - 1) * 7200.0 + _rng.randf_range(200.0, 6000.0), _rng.randf_range(0.3, 1.0))


## 일 하나를 정해 둬요. 자리는 지금 내 둘레에서 골라요
func plan(kind: String, at: float, roll: float) -> Dictionary:
	var cell: Vector2i = main._cell_around_player(_rng, NEAR, FAR)
	if cell.x < 0:
		return {}
	var pos := world.center_of(cell)
	var e := {"kind": kind, "at": at, "until": at + float(KINDS.get(kind, {"stay": 7200.0})["stay"]) + 400.0, "x": pos.x, "y": pos.y,
		"roll": roll, "step": 0, "known": false}
	live.append(e)
	return e


static func spot(e: Dictionary) -> Vector2:
	return Vector2(e["x"], e["y"])


# ---------------------------------------------------------------- 흐름

func _process(delta: float) -> void:
	_fly(delta)
	_fall(delta)
	_march(delta)
	_tick -= delta
	_beat -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	for i in range(live.size() - 1, -1, -1):
		var e: Dictionary = live[i]
		if world.now > e["until"]:
			live.remove_at(i)
		elif e["step"] == 0 and world.now >= e["at"]:
			e["step"] = 1
			if world.now - e["at"] < 200.0 and not main.sleep.passes_by() and not world.deep:
				start(e)
			else:
				e["step"] = 2        # 자거나 멀리 가 있는 동안 지나갔어요. 자취만 남아요
		elif e["step"] == 2:
			# 아직 안 차린 자리에 다가가면 흔적을 놓아요.
			var pos := spot(e)
			if world.is_loaded(world.sector_key(world.cell_of(pos))) and player.position.distance_to(pos) < STAGE:
				e["step"] = 3
				stage(e)
		if e["step"] in [2, 3] and e["kind"] == "wreck" and world.now < e["at"] + 26.0 and _beat <= 0.0:
			_beat = 0.42
			Sfx.play_toward("horn", spot(e), _far_db(spot(e), -12.0), 0.86)


func _far_db(at: Vector2, base: float) -> float:
	return base - 14.0 * clampf(player.position.distance_to(at) / 3200.0, 0.0, 1.2) - (6.0 if player.sheltered() else 0.0)


## 때가 됐어요
func start(e: Dictionary) -> void:
	var pos := spot(e)
	match e["kind"]:
		"heli":
			var way := Vector2.from_angle(_rng.randf() * TAU)
			var mid := player.position + way.orthogonal() * _rng.randf_range(-420.0, 420.0)
			_launch("helicopter", mid - way * 3000.0, mid + way * 3000.0, "pass", e)
		"drop":
			var way := (pos - player.position).normalized().rotated(_rng.randf_range(0.9, 2.2))
			_launch("plane", pos - way * 3200.0, pos + way * 3200.0, "drop", e)
		"rescue":
			if e["roll"] < 0.45:
				var way := Vector2.from_angle(_rng.randf() * TAU)
				_launch("helicopter", pos - way * 3000.0, pos + way * 3000.0, "drop", e)
			else:
				e["step"] = 2        # 헬기는 안 와요. 누가 기다리고 있을 뿐이에요
		"crash":
			var way := (pos - player.position).normalized().rotated(_rng.randf_range(0.7, 1.6))
			_launch("helicopter", pos - way * 2600.0, pos, "crash", e)
			player.message.emit("헬기 소리가 이상하다. 엔진이 쿨럭거린다")
		"gunship":
			_launch("helicopter", player.position + Vector2.from_angle(_rng.randf() * TAU) * 2800.0, player.position, "gun", e)
			player.message.emit("낮게 나는 헬기 소리가 이쪽으로 온다")
		"shots":
			e["step"] = 2
			_volley(pos, 14)
		"wreck":
			e["step"] = 2
			Sfx.play_toward("boom", pos, _far_db(pos, -8.0), 1.4)
			Sfx.play_toward("glass", pos, _far_db(pos, -8.0), 0.8)
			world.make_noise(pos, 900.0)
		"horde":
			march(clampi(roundi(18.0 * Difficulty.zombie_count / 200.0) + _rng.randi_range(-3, 5), 8, 34))
		_:
			e["step"] = 2


## 먼 총격전 소리. n번쯤 이어져요
func _volley(pos: Vector2, n: int) -> void:
	if n <= 0:
		return
	Sfx.play_toward("gunshot", pos, _far_db(pos, -11.0), _rng.randf_range(0.62, 0.8))
	if n % 4 == 0:
		world.make_noise(pos, 1000.0)
	var gap: float = [0.12, 0.2, 0.5, 1.3, 3.2][_rng.randi_range(0, 4)]
	get_tree().create_timer(gap).timeout.connect(func() -> void: _volley(pos, n - 1))


# ---------------------------------------------------------------- 하늘

func _launch(kind: String, from: Vector2, to: Vector2, what: String, e: Dictionary) -> Dictionary:
	var car := Vehicle.new()
	car.world = world
	car.from_record({"id": "sky", "kind": kind, "x": from.x, "y": from.y, "dir": (to - from).angle(), "fuel": 1.0, "hp": 9999.0, "air": true, "tint": 1})
	var a := {"car": car, "to": to, "do": what, "ev": e, "beat": 0.0, "call": 0.0, "left": GUN_TIME, "shoot": 3.0, "done": false, "turn": _rng.randf() * TAU}
	air.append(a)
	return a


func _fly(delta: float) -> void:
	for i in range(air.size() - 1, -1, -1):
		var a: Dictionary = air[i]
		var car: Vehicle = a["car"]
		car.spin += delta * 26.0
		var goal: Vector2 = a["to"]
		if a["do"] == "gun" and a["left"] > 0.0:
			# 내 머리 위를 크게 돌아요.
			a["turn"] += delta * 0.55
			goal = player.position + Vector2.from_angle(a["turn"]) * 330.0
			if car.position.distance_to(player.position) < 800.0:
				a["left"] -= delta
				_strafe(a, delta)
			if a["left"] <= 0.0:
				a["to"] = car.position + car.heading * 3600.0
		var speed: float = FLY_SPEED[car.kind]
		var way := goal - car.position
		if way.length() > 4.0:
			car.heading = Vector2.from_angle(lerp_angle(car.heading.angle(), way.angle(), minf(1.0, delta * 1.6)))
		if a["do"] == "crash":
			# 떨어질 자리가 가까울수록 낮아지고 빙글빙글 돌아요.
			var left := way.length()
			car.alt = clampf(left / 900.0, 0.0, 1.0)
			if left < 700.0:
				car.heading = car.heading.rotated(delta * 7.0)
			car.position += way.normalized() * minf(speed * delta, left)
		else:
			car.position += car.heading * speed * delta
		_sky_sound(a, delta)
		if a["do"] == "drop" and not a["done"] and car.position.distance_to(spot(a["ev"])) < 60.0 + speed * delta:
			a["done"] = true
			falling.append({"at": spot(a["ev"]), "left": FALL, "ev": a["ev"]})
		if a["do"] == "crash" and way.length() < 12.0:
			_crash_down(a["ev"])
			car.free()
			air.remove_at(i)
		elif a["do"] in ["pass", "drop"] and way.length() < 60.0 or a["do"] == "gun" and a["left"] <= 0.0 and car.position.distance_to(player.position) > 3000.0:
			if a["do"] == "drop" and not a["done"]:
				falling.append({"at": spot(a["ev"]), "left": FALL, "ev": a["ev"]})
			car.free()
			air.remove_at(i)


func _sky_sound(a: Dictionary, delta: float) -> void:
	var car: Vehicle = a["car"]
	a["beat"] -= delta
	if a["beat"] <= 0.0:
		var copter := car.kind == "helicopter"
		a["beat"] = 0.44 if copter else 0.9
		var d := car.position.distance_to(player.position)
		var cough: bool = a["do"] == "crash" and randf() < 0.3
		if d < 3400.0 and not cough:
			Sfx.play_toward("rotor" if copter else "drone", car.position, lerpf(-1.0, -26.0, clampf(d / 3300.0, 0.0, 1.0)) - (7.0 if player.sheltered() else 0.0), randf_range(0.97, 1.03))
	a["call"] -= delta
	if a["call"] <= 0.0:
		a["call"] = 1.0
		world.make_noise(car.position, NOISE[car.kind])


## 무장 헬기의 사격. 지붕 아래나 지붕 있는 차 안이면 못 봐요
func _strafe(a: Dictionary, delta: float) -> void:
	a["shoot"] -= delta
	if a["shoot"] > 0.0:
		return
	a["shoot"] = _rng.randf_range(1.5, 2.8)
	var car: Vehicle = a["car"]
	var mark := Vector2.INF
	var me := not player.sheltered() and not player.dead and not player.away
	if me and _rng.randf() < 0.55:
		mark = player.position
	else:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z.position.distance_to(player.position) < 700.0 and not world.is_indoor(world.cell_of(z.position)) and _rng.randf() < 0.4:
				mark = z.position
				break
	if not mark.is_finite():
		return
	world.make_noise(mark, 900.0)
	# 한 번에 여섯 발. 처음 몇 발은 늘 발치에 떨어져서 뛸 틈을 줘요. 달리면 잘 안 맞아요.
	var way := Vector2.from_angle(_rng.randf() * TAU)
	for i in 6:
		var at := mark + way * (i - 4.0) * 26.0 + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14))
		get_tree().create_timer(0.09 * i).timeout.connect(func() -> void:
			if not is_instance_valid(car):
				return
			Sfx.play("gunshot", at, -2.0, 0.6)
			get_tree().call_group("fx_view", "tracer", car.position, at, car.height())
			get_tree().call_group("fx_view", "burst", at, 0.0, Color("9a9284"), 3)
			if me and player.position.distance_to(at) < 20.0 and not player.sheltered():
				player.hurt(17.0)
			for z: Zombie in get_tree().get_nodes_in_group("zombies"):
				if z.position.distance_to(at) < 30.0 and z.level == 0:
					z.hurt(70.0, at, false))


func _crash_down(e: Dictionary) -> void:
	var pos := spot(e)
	Blast.drop(player, pos, 170.0, 90.0, 0.0)
	Sfx.play_toward("boom", pos, _far_db(pos, 0.0), 0.7)
	world.make_noise(pos, 1900.0)
	if world.is_loaded(world.sector_key(world.cell_of(pos))):
		e["step"] = 3
		get_tree().create_timer(0.3).timeout.connect(func() -> void: stage(e))
	else:
		e["step"] = 2


func _fall(delta: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var f: Dictionary = falling[i]
		f["left"] -= delta
		if f["left"] > 0.0:
			continue
		falling.remove_at(i)
		Sfx.play("land", f["at"], 2.0)
		world.make_noise(f["at"], 500.0)
		f["ev"]["step"] = 3
		stage(f["ev"])


# ---------------------------------------------------------------- 떠도는 큰 무리

## n마리가 멀리서 나타나 내 근처를 스쳐 반대쪽으로 가요. 조용히 비켜 서 있으면 그냥 지나가요
func march(n: int) -> bool:
	var from := Vector2.INF
	for i in 30:
		var c: Vector2i = main._cell_around_player(_rng, main.view_reach(), main.view_reach() + 400.0)
		if c.x >= 0 and not world.is_settlement(c):
			from = world.center_of(c)
			break
	if not from.is_finite():
		return false
	var way := (player.position - from).normalized()
	var mid := player.position + way.orthogonal() * _rng.randf_range(260.0, 620.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	horde_path.assign([mid - way * 700.0, mid, mid + way * 700.0, mid + way * 1500.0])
	_horde_t = 0.0
	horde.clear()
	for i in n * 12:
		if horde.size() >= n:
			break
		var at := from + Vector2(_rng.randf_range(-200, 200), _rng.randf_range(-200, 200))
		var c := world.cell_of(at)
		if world.is_open(c) and world.zone_of(c) < 0:
			var z: Zombie = main.make_zombie_at(world.center_of(c), "walker")
			z.runs = false
			horde.append(z)
	player.message.emit("발밑이 낮게 울린다. 수많은 발이 끌리는 소리다")
	Sfx.play_toward("night", from, -10.0, 0.7)
	return horde.size() > 0


func _march(delta: float) -> void:
	if horde.is_empty():
		return
	_horde_t += delta
	if fmod(_horde_t, 2.5) >= delta:
		return
	horde = horde.filter(func(z: Variant) -> bool: return is_instance_valid(z) and not z.is_queued_for_deletion())
	if horde.is_empty():
		return
	var mid := Vector2.ZERO
	for z: Zombie in horde:
		mid += z.position
	mid /= horde.size()
	if mid.distance_to(horde_path[0]) < 260.0 or fmod(_horde_t, 60.0) < 2.5 and _horde_t > 50.0:
		horde_path.pop_front()
	if horde_path.is_empty() or _horde_t > HORDE_LIMIT:
		horde.clear()
		horde_path.clear()
		return
	for i in horde.size():
		var z: Zombie = horde[i]
		# 나를 봤거나 다른 소리에 끌린 놈은 제멋대로 가요. 나머지는 떼를 따라가요.
		if z.state == Zombie.State.CHASE:
			continue
		var off := Vector2.from_angle(i * 2.4) * (30.0 + 11.0 * i)
		z.alert(horde_path[0] + off)


# ---------------------------------------------------------------- 흔적

## 그 자리에 물건과 사람과 시체를 놓아요
func stage(e: Dictionary) -> void:
	var pos := spot(e)
	var roll: float = e["roll"]
	match e["kind"]:
		"drop", "rescue":
			if e["kind"] == "rescue" and roll >= 0.45:
				_men(pos, 4, 0.6, 60.0)
				_loot(pos, {"bandage": 1, "water": 1})
				return
			var good := {"bandage": 3, "water": 3, "can": 4, "disinfect": 1, "antibiotic": 1, "battery": 2, "ammo:9mm": 20}
			if roll < 0.3 or e["kind"] == "rescue":
				good["shield"] = 1
			if roll > 0.75:
				good["ammo:rifle"] = 25
			if fmod(roll * 10.0, 1.0) < 0.2:
				good["cure"] = 1
			_loot(pos, good)
			# 낙하산을 본 사람이 나만은 아니에요.
			if fmod(roll * 100.0, 1.0) < 0.55:
				_men(pos, 2 + int(roll * 3.0), 0.4, 850.0)
		"crash":
			main._make_vehicle({"id": "crash%d" % int(e["at"]), "kind": "helicopter", "x": pos.x, "y": pos.y, "dir": roll * TAU, "fuel": 0.0, "hp": 0.0, "tint": 1}).used = true
			_loot(pos + Vector2(90, 20), {"part": 5, "scrap": 6, "ammo:rifle": 24, "fuel": 1, "bandage": 2})
			_loot(pos + Vector2(-70, 60), {"radio": 1, "battery": 1, "painkiller": 2, "can": 2})
			for i in 2:
				_body(pos + Vector2(70 - i * 150, 66 - i * 20), "raider")
		"shots":
			var n := 2 + int(roll * 3.0)
			for i in n:
				var at := pos + Vector2.from_angle(i * 2.2 + roll * 6.0) * (30.0 + 24.0 * i)
				_body(at, "raider" if i % 2 == 0 else "person")
				if i == 0:
					_loot(at, {"ammo:9mm": 6 + int(roll * 12.0), "bandage": 1, "can": 1})
				elif i == 1:
					_loot(at, {"ammo:shell": 4, "water": 1, "food": 1})
			if roll < 0.35:
				_men(pos, 1 + int(roll * 6.0), 1.0, 60.0)
			_dead(pos, 3)
		"wreck":
			main._make_vehicle({"id": "wreck%d" % int(e["at"]), "kind": ["car", "van", "pickup", "compact"][int(roll * 3.99)], "x": pos.x, "y": pos.y, "dir": roll * TAU,
				"fuel": 60.0 + roll * 200.0, "hp": 25.0, "tint": int(roll * 9.0), "keyed": true, "looked": true}).used = true
			_body(pos + Vector2(70, 50), "person")
			_loot(pos + Vector2(70, 50), {"can": 1 + int(roll * 3.0), "water": 1, "scrap": 2, "battery": int(roll * 2.0)})
			_dead(pos, 4)
		"camp":
			_loot(pos + Vector2(60, 40), {"can": 2, "water": 2, "plank": 2, "butane": 1, "bandage": 1, "soju": int(roll * 2.0)})
			if roll < 0.45:
				_men(pos, 2 + int(roll * 4.0), 0.35, 80.0)
			elif roll < 0.75:
				_body(pos + Vector2(-60, 10), "person")
				_dead(pos, 3)
			else:
				main.company.meet(pos + Vector2(40, 60))
		"call":
			answer(e)


## 도와 달라던 자리. 진짜면 사람이 있고, 함정이면 약탈자가 기다려요
func answer(e: Dictionary) -> void:
	var pos := spot(e)
	if e["roll"] < 0.4:
		_men(pos, 3 + int(e["roll"] * 4.0), 0.6, 70.0)
		_loot(pos, {"can": 1})
	else:
		_dead(pos, 4)
		main.company.meet(pos + Vector2(40, 60))
		_loot(pos, {"water": 1, "can": 2, "bandage": 2, "battery": 1})


func _loot(at: Vector2, items: Dictionary) -> void:
	var cell := world.cell_of(at)
	for r in 5:
		for d: Vector2i in [Vector2i(r, 0), Vector2i(0, r), Vector2i(-r, 0), Vector2i(0, -r), Vector2i(r, r)]:
			if world.is_open(cell + d):
				var give := {}
				for id: String in items:
					if items[id] > 0:
						give[id] = items[id]
				world.drop_loot(cell + d, 0, give)
				return


func _body(at: Vector2, kind: String) -> void:
	get_tree().call_group("fx_view", "corpse", at, Vector2.from_angle(at.x), kind)


## 피 냄새와 소리에 모인 좀비들
func _dead(at: Vector2, n: int) -> void:
	for i in n:
		var p := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 240.0)
		if world.is_open(world.cell_of(p)) and p.distance_to(player.position) > 500.0:
			main.make_zombie_at(p)


## 그 자리에 머무는 약탈자들. away만큼 떨어진 데서 나타나 걸어와요
func _men(at: Vector2, n: int, guns: float, away: float) -> void:
	var from := at
	if away > 200.0:
		for i in 20:
			var p := at + Vector2.from_angle(_rng.randf() * TAU) * away
			if world.is_open(world.cell_of(p)) and p.distance_to(player.position) > 900.0:
				from = p
				break
	for i in n:
		var r := Raider.new()
		r.world = world
		r.player = player
		r.camp = at
		r.position = from
		for k in 20:
			var p := from + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20.0, 110.0)
			if world.can_stand(p, Raider.RADIUS, 0) and p.distance_to(player.position) > 300.0:
				r.position = p
				break
		if _rng.randf() < guns:
			r.weapon = "gun"
		elif _rng.randf() < 0.4:
			r.weapon = "blade"
		main.raiders.add_child(r)


# ---------------------------------------------------------------- 그리기

## 땅에 놓인 것들: 낙하산 천, 천막과 모닥불
func draw_on(v: IsoView) -> void:
	if world.floors.now != 0:
		return
	for e: Dictionary in live:
		if e["step"] < 3:
			continue
		var at: Vector2 = v._iso(spot(e))
		if not v._view.grow(160.0).has_point(at):
			continue
		match e["kind"]:
			"drop", "rescue":
				if e["kind"] == "rescue" and e["roll"] >= 0.45:
					continue
				for i in 5:
					v._m.poly(v._ellipse(at + Vector2(-46 + i * 17, 14 + sin(i * 2.0) * 7.0), 17.0, 7.0), Color("d8703a") if i % 2 == 0 else Color("e6dccb"))
				v._m.line(at + Vector2(-30, 12), at, Color(0.9, 0.9, 0.86, 0.6), 1.0)
				v._m.line(at + Vector2(-8, 18), at, Color(0.9, 0.9, 0.86, 0.6), 1.0)
			"camp", "call":
				_tent(v, at + Vector2(-64, -14), Color("4f6a58"))
				if e["roll"] > 0.5:
					_tent(v, at + Vector2(58, -30), Color("7a5a42"))
				v._prop_art("s_fire/0", at)
				if world.now < e["at"] + 5000.0:
					flame(v, at, 0.8)
			"crash":
				if world.now < e["at"] + 3000.0:
					flame(v, at + Vector2(20, -8), 1.6)
					flame(v, at + Vector2(-26, 4), 1.1)


static func flame(v: IsoView, at: Vector2, big: float) -> void:
	v._m.poly(v._ellipse(at, 44.0 * big, 22.0 * big), Color(1.0, 0.55, 0.2, 0.09))
	# 혀처럼 날름거리는 불길 셋을 겹쳐 그려요. 자리마다 박자가 달라요.
	var salt := fmod(absf(at.x * 0.37 + at.y * 0.91), 40.0)
	for i in 3:
		var t := v._time * (7.0 + i * 2.3) + salt + i * 1.7
		var foot := at + Vector2((i - 1) * 9.0 * big + sin(salt + i) * 3.0, (i % 2) * 3.0)
		var tall := (30.0 - absi(i - 1) * 10.0) * big * (0.8 + 0.25 * sin(t))
		var lean := sin(t * 0.7) * 5.0 * big
		for lay: Array in [[1.0, Color(0.93, 0.34, 0.1, 0.8)], [0.68, Color(1.0, 0.62, 0.15, 0.9)], [0.36, Color(1.0, 0.9, 0.55, 0.95)]]:
			var w: float = 9.0 * big * lay[0]
			var h: float = tall * lay[0]
			v._m.poly(PackedVector2Array([foot + Vector2(-w * 0.55, 1), foot + Vector2(-w, -h * 0.28), foot + Vector2(-w * 0.45 + lean * 0.3, -h * 0.62), foot + Vector2(lean, -h),
				foot + Vector2(w * 0.55 + lean * 0.3, -h * 0.55), foot + Vector2(w, -h * 0.22), foot + Vector2(w * 0.5, 1)]), lay[1])
	for i in 2:
		var k := fmod(v._time * 0.9 + salt + i * 0.5, 1.0)
		v._m.circle(at + Vector2(sin(salt * 3.0 + i * 2.0 + k * 5.0) * 12.0 * big, -20.0 * big - k * 40.0 * big), 1.5, Color(1.0, 0.7, 0.3, 1.0 - k))


func _tent(v: IsoView, at: Vector2, col: Color) -> void:
	v._m.poly(v._ellipse(at + Vector2(4, 4), 40.0, 17.0), Color(0, 0, 0, 0.3))
	v._m.poly(PackedVector2Array([at + Vector2(-34, -2), at + Vector2(-10, -40), at + Vector2(6, 12)]), col.darkened(0.3))
	v._m.poly(PackedVector2Array([at + Vector2(6, 12), at + Vector2(-10, -40), at + Vector2(22, -50), at + Vector2(40, -6)]), col)
	v._m.poly(PackedVector2Array([at + Vector2(-16, 4), at + Vector2(-11, -26), at + Vector2(-4, 8)]), Color("15171a"))


## 연기 기둥. 지붕 너머로도 보여서 길잡이가 돼요
static func smoke(v: IsoView, at: Vector2, col: Color, high: float, lean: float) -> void:
	for i in 44:
		var k := fmod(v._time * 0.06 + i / 44.0, 1.0)
		var p := at + Vector2(lean * 230.0 * k * k + sin(i * 1.9 + v._time * 0.4) * (4.0 + 22.0 * k), -k * high)
		var r := 7.0 + 40.0 * k
		var a := col.a * 0.34 * minf(1.0, k * 10.0) * (1.0 - k)
		v._m.circle(p, r, Color(col, a))
		v._m.circle(p + Vector2(r * 0.2, -r * 0.15), r * 0.62, Color(col.lightened(0.08), a))


## 하늘에 있는 것들과 연기. 건물보다 나중에 그려요
func draw_over(v: IsoView) -> void:
	if world.floors.now != 0 and player.sheltered():
		return
	for e: Dictionary in live:
		if e["step"] < 3:
			continue
		var at: Vector2 = v._iso(spot(e))
		if not v._view.grow(700.0).has_point(at):
			continue
		var old: float = world.now - e["at"]
		if e["kind"] == "crash" and old < 6000.0:
			smoke(v, at + Vector2(0, -20), Color(0.1, 0.1, 0.11, 0.5), 620.0, world.wind)
		elif e["kind"] in ["drop", "rescue"] and old < 1500.0 and (e["kind"] == "drop" or e["roll"] < 0.45):
			smoke(v, at + Vector2(16, -6), Color(0.85, 0.32, 0.14, 0.42), 460.0, world.wind)
		elif e["kind"] == "camp" and old < 5000.0:
			smoke(v, at + Vector2(0, -20), Color(0.62, 0.62, 0.64, 0.22), 380.0, world.wind)
	for f: Dictionary in falling:
		var k: float = f["left"] / FALL
		var at: Vector2 = v._iso(f["at"])
		v._m.poly(v._ellipse(at, 26.0 * (1.2 - k), 12.0 * (1.2 - k)), Color(0, 0, 0, 0.28))
		var c := at - Vector2(sin(v._time * 1.4) * 12.0, k * 620.0 + 10.0)
		v._m.poly(PackedVector2Array([c + Vector2(-9, -9), c + Vector2(0, -14), c + Vector2(9, -9), c + Vector2(9, 5), c + Vector2(0, 10), c + Vector2(-9, 5)]), Color("6b6a48"))
		for x: float in [-36.0, -13.0, 13.0, 36.0]:
			v._m.line(c + Vector2(0, -12), c + Vector2(x, -66), Color(0.9, 0.9, 0.86, 0.7), 1.0)
		for i in 6:
			var a0 := PI + PI * i / 6.0
			var a1 := PI + PI * (i + 1) / 6.0
			v._m.poly(PackedVector2Array([c + Vector2(0, -104), c + Vector2(cos(a0) * 42.0, -66 + sin(a0) * 34.0), c + Vector2(cos(a1) * 42.0, -66 + sin(a1) * 34.0), c + Vector2(0, -66)]),
				Color("d8703a") if i % 2 == 0 else Color("e6dccb"))
	for a: Dictionary in air:
		var car: Vehicle = a["car"]
		var at: Vector2 = v._iso(car.position)
		if v._view.grow(420.0).has_point(at):
			v._draw_vehicle(car)
			if a["do"] == "crash":
				var tail: Vector2 = at - Vector2(0, car.height() * WorldMap.LOW_H + 24.0)
				for i in 7:
					v._m.circle(tail - (Vector2(car.heading.x - car.heading.y, (car.heading.x + car.heading.y) * 0.5) * 20.0 * i) - Vector2(0, i * 5.0), 9.0 + i * 3.5, Color(0.1, 0.1, 0.11, 0.55 - i * 0.07))


# ---------------------------------------------------------------- 지도 표시, 저장

## 라디오에서 들은 자리들 (전체 지도에 적어 둬요): [칸, 글]
func marks() -> Array:
	var out := []
	for e: Dictionary in live:
		if e["known"]:
			out.append([Vector2(world.cell_of(spot(e))), {"drop": "보급품?", "call": "조난 신호", "rescue": "구조?", "horde": "큰 무리"}.get(e["kind"], "?")])
	return out


func to_save() -> Dictionary:
	return {"live": live}


func from_save(d: Dictionary) -> void:
	for a: Dictionary in air:
		a["car"].free()
	air.clear()
	falling.clear()
	horde.clear()
	horde_path.clear()
	live = []
	for e: Dictionary in d.get("live", []):
		var step := int(e["step"])
		live.append({"kind": String(e["kind"]), "at": float(e["at"]), "until": float(e["until"]), "x": float(e["x"]), "y": float(e["y"]),
			"roll": float(e["roll"]), "step": 2 if step == 1 else step, "known": bool(e["known"])})
