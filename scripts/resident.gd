class_name Resident
extends Node2D
## 내 거점에 사는 주민. 침상(D) 하나에 한 명이 살아요.
## 맡은 일(role): 0 = 쉬기, 1 = 경비, 2 = 가게 보기, 3 = 집 손보기 (upkeep.gd)
##   경비: 거점 근처에 온 좀비를 울타리 너머로 창으로 찔러요.
##   가게 보기: 가판대 옆에 서서, 창고의 부품을 진열대에 채워요 (채우는 일은 base_sim.gd가 해요).
## 아침에 텃밭 열매를 못 먹으면 그날은 배고파서 일을 안 해요.

const RADIUS := 10.0
const SPEED := 110.0
const GUARD_RANGE := 230.0          # 침상에서 이 거리 안에 온 좀비를 상대해요
const STAB_RANGE := 106.0           # 창이 닿는 거리. 울타리 한 칸 너머의 좀비까지 닿아요
const STAB_DAMAGE := 22.0
const STAB_EVERY := 1.2
const MAX_HEALTH := 80.0

var world: WorldMap
var bed := Vector2i.ZERO

# 그리기용 정보
var look := Vector2(0, 1)
var moving := false
var anim_phase := 0.0
var running := false                # 뛰는 걸음으로 그려요 (gait.gd)
var stab_t := 0.0                   # 찌르는 동작이 남은 시간
var health := MAX_HEALTH
var hurt_flash := 0.0

var bonds: Bonds = null             # 다른 주민과의 사이 (bonds.gd)
var sitting := false
var upkeep: Upkeep = null
var job := {}                       # 손보거나 짓고 있는 것 (upkeep.gd)
var idle := 0.0
var gate := 0.0
var detour := Vector2.INF
var left_open: Array = []           # 열고 지나온 문 [칸, 닫을 때까지]
var shot_cool := 0.0                # 활이나 총을 다시 쏠 때까지 (experts.gd)
var scan_t := 0.0
var mark: Node2D = null
var _rally := 0.0                   # 친한 사람이 맞고 있어서 달려드는 시간
var _home := Vector2.ZERO
var _cool := 0.0
var _repath := 0.0
var _waypoint := Vector2.ZERO


func _ready() -> void:
	add_to_group("residents")
	_home = world.center_of(bed)
	for dir: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		if world.walkable(bed + dir, 0):
			_home = world.center_of(bed + dir)
			break
	position = _home
	_waypoint = position


func info() -> Dictionary:
	return world.facilities.get(bed, {})


func resident_name() -> String:
	return info().get("resident", "")


func role() -> int:
	return info().get("role", 0)


func hungry() -> bool:
	return info().get("hungry", false)


func _process(delta: float) -> void:
	moving = false
	stab_t = maxf(0.0, stab_t - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	# 안 맞고 있으면 천천히 회복해요.
	health = minf(MAX_HEALTH, health + 1.5 * delta)
	# 침상이 없어지거나 비면 떠나요.
	if resident_name() == "":
		queue_free()
		return
	sitting = false
	if Experts.fire(self, delta):
		return
	if _rally > 0.0:
		_rally -= delta
		_guard(delta)
		return
	var at := bonds.place(self) if bonds != null else Vector2.INF
	if at.is_finite():
		_go(delta, at)
		if not moving:
			sitting = bonds.sits(self)
			var to := bonds.faces(self)
			if to.is_finite():
				_face(to - position)
		return
	if hungry():
		_go(delta, _home)
		return
	match 1 if role() == 0 and Experts.of(resident_name()) in Experts.BRAVE else role():
		1:
			_guard(delta)
		2:
			_go(delta, _shop_post())
		3:
			upkeep.work(self, delta)
		_:
			_go(delta, _home)


func _guard(delta: float) -> void:
	# 좀비와 약탈자를 가리지 않고, 침상에서 가장 가까운 적을 상대해요.
	var target: Node2D = null
	var best := GUARD_RANGE
	for group in ["zombies", "raiders"]:
		for z: Node2D in get_tree().get_nodes_in_group(group):
			if z.get("level") != 0:
				continue
			var d := z.position.distance_to(_home)
			if d < best:
				best = d
				target = z
	if target == null:
		_go(delta, _home)
		return
	var dist := position.distance_to(target.position)
	if dist > STAB_RANGE - 12.0:
		_walk(delta, target.position)
	else:
		_face(target.position - position)
	_cool -= delta
	if dist <= STAB_RANGE and _cool <= 0.0:
		_cool = STAB_EVERY
		stab_t = 0.25
		_face(target.position - position)
		Sfx.play("hit", position, -5.0)
		target.call("hurt", STAB_DAMAGE * Experts.power(resident_name()), position, false)


## 좀비에게 맞았을 때. 쓰러지면 침상이 비어요.
func hurt(amount: float) -> void:
	health -= amount
	hurt_flash = 0.2
	Sfx.play("hurt", position, -4.0)
	get_tree().call_group("fx_view", "burst", position, 0.0, Color("c0392b"), 6)
	if bonds != null and health > 0.0:
		for b: String in bonds.circle(resident_name()) if bonds.of.has(resident_name()) else []:
			var o := bonds.body(b)
			if o != null and bonds.tie(resident_name(), b) >= Bonds.FRIENDS and o.position.distance_to(position) < 420.0:
				o._rally = 9.0
	if health <= 0.0 and bonds != null and bonds.main.experts.saves(resident_name()):
		health = MAX_HEALTH * 0.6
		position = _home
		return
	if health <= 0.0:
		var who := resident_name()
		if bonds != null:
			bonds.died(who)
		get_tree().call_group("fx_view", "corpse", position, look, "person")
		get_tree().call_group("fx_shake", "notify", "주민 %s이(가) 당했다" % who)
		world.set_resident(bed, "")
		queue_free()


## 좀비의 이에 닿았을지도 몰라요 (zombie.gd)
func nipped() -> void:
	if bonds != null:
		bonds.nip(self)


## 가게 보는 주민이 설 자리: 가장 가까운 가판대의 안쪽 칸
func _shop_post() -> Vector2:
	var best := _home
	var best_d := INF
	for cell: Vector2i in world.facilities:
		if world.facilities[cell]["type"] != "S":
			continue
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var nb := cell + dir
			if world.walkable(nb, 0) and world.zone_of(nb) >= 0:
				var d := world.center_of(nb).distance_squared_to(_home)
				if d < best_d:
					best_d = d
					best = world.center_of(nb)
	return best


func _go(delta: float, goal: Vector2) -> void:
	if position.distance_to(goal) > 8.0:
		_walk(delta, goal)


func _walk(delta: float, goal: Vector2) -> void:
	_repath -= delta
	if _repath <= 0.0:
		_waypoint = world.next_step(position, goal)
		_repath = 0.3
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = 0.0
		return
	var step := WorldMap.steer(self, to, delta) * minf(SPEED * world.mire(position) * delta, to.length())
	var before := position
	if world.can_stand(position + Vector2(step.x, 0), RADIUS, 0):
		position.x += step.x
	if world.can_stand(position + Vector2(0, step.y), RADIUS, 0):
		position.y += step.y
	Gait.step(self, position - before, delta)


## 걸음의 빠르기를 정해서 가요 (survivor.gd와 friend.gd)
func _step(delta: float, goal: Vector2, _speed: float) -> void:
	_walk(delta, goal)


func _face(world_dir: Vector2) -> void:
	look = Vector2(world_dir.x - world_dir.y, world_dir.x + world_dir.y)
