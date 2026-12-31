class_name Customer
extends Node2D
## 내 가게에 물건을 사러 오는 생존자 손님.
## 가판대 앞까지 걸어와서 사고, 왔던 곳으로 돌아가 사라져요. 좀비가 가까이 있으면 겁먹고 도망가요.

enum State { GOING, BUYING, LEAVING }

const RADIUS := 10.0
const SPEED := 105.0
const FLEE_SPEED := 190.0
const SCARE_RANGE := 140.0          # 좀비가 이 안에 들어오면 도망가요
const BUY_TIME := 1.5
const GIVE_UP_TIME := 60.0          # 이 시간 안에 못 도착하면 포기해요

var world: WorldMap
var shop_sim: ShopSim
var shop_cell := Vector2i.ZERO

var state := State.GOING
var scared := false
var health := 50.0
var hurt_flash := 0.0

# 그리기용 정보
var look := Vector2(0, 1)
var moving := false
var anim_phase := 0.0
var shirt := Color.WHITE

var _home := Vector2.ZERO
var _timer := 0.0
var _age := 0.0
var _repath := 0.0
var _waypoint := Vector2.ZERO


func _ready() -> void:
	add_to_group("customers")
	_home = position
	_waypoint = position
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	shirt = Color.from_hsv(rng.randf(), 0.45, 0.75)


func _process(delta: float) -> void:
	moving = false
	_age += delta
	hurt_flash = maxf(0.0, hurt_flash - delta)

	if state != State.LEAVING:
		# 좀비가 가까이 있으면 도망가요.
		for z: Node2D in get_tree().get_nodes_in_group("zombies"):
			if z.position.distance_to(position) < SCARE_RANGE:
				scared = true
				state = State.LEAVING
				shop_sim.scared_away()
				return
		var spot := world.shop_spot(shop_cell)
		if spot.x < 0 or _age > GIVE_UP_TIME:
			state = State.LEAVING
			return

	match state:
		State.GOING:
			var goal := world.center_of(world.shop_spot(shop_cell))
			if position.distance_to(goal) < 10.0:
				state = State.BUYING
				_timer = BUY_TIME
				_face(world.center_of(shop_cell) - position)
			else:
				_walk(delta, SPEED, goal)
		State.BUYING:
			_timer -= delta
			if _timer <= 0.0:
				shop_sim.purchase(shop_cell)
				state = State.LEAVING
		State.LEAVING:
			if position.distance_to(_home) < 14.0 or _age > GIVE_UP_TIME * 2.0:
				queue_free()
			else:
				_walk(delta, FLEE_SPEED if scared else SPEED, _home)


## 좀비에게 맞았을 때. 쓰러지면 가게 평판이 크게 떨어져요.
func hurt(amount: float) -> void:
	health -= amount
	hurt_flash = 0.2
	Sfx.play("hurt", position, -4.0)
	get_tree().call_group("fx_view", "burst", position, 0.0, Color("c0392b"), 6)
	if health <= 0.0:
		shop_sim.customer_killed()
		get_tree().call_group("fx_view", "corpse", position, look, "person")
		queue_free()
	elif state != State.LEAVING:
		scared = true
		state = State.LEAVING


func _walk(delta: float, speed: float, goal: Vector2) -> void:
	_repath -= delta
	if _repath <= 0.0:
		_waypoint = world.next_step(position, goal)
		_repath = 0.3
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = 0.0
		return
	var step := WorldMap.steer(self, to, delta) * minf(speed * delta, to.length())
	var before := position
	if world.can_stand(position + Vector2(step.x, 0), RADIUS, 0):
		position.x += step.x
	if world.can_stand(position + Vector2(0, step.y), RADIUS, 0):
		position.y += step.y
	var d := position.distance_to(before)
	if d > 0.0:
		moving = true
		anim_phase += d * 0.062
		_face(to)


func _face(world_dir: Vector2) -> void:
	look = Vector2(world_dir.x - world_dir.y, world_dir.x + world_dir.y)
