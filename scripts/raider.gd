class_name Raider
extends Node2D
## 약탈자. 사람 적이에요. 내 거점에 재산이 쌓이면 낮에 무리 지어 와서 가게 금고와 창고를 털어 가요.
## 좀비와 달리 울타리와 바리케이드를 넘어와요. 쓰러뜨리면 털린 것을 되찾아요.
## 가까이 가면 덤비고, 많이 다치면 달아나요.

enum State { APPROACH, LOOT, FLEE }

const RADIUS := 10.0
const SPEED := 150.0
const FLEE_SPEED := 178.0
const MAX_HEALTH := 120.0
const DAMAGE := 15.0
const ATTACK_EVERY := 1.0
const ATTACK_RANGE := 28.0
const AGGRO_RANGE := 170.0          # 플레이어가 이 안에 오면 덤벼요
const BLADE_DAMAGE := 22.0          # 칼이나 도끼를 든 놈
const GUN_DAMAGE := 14.0            # 권총을 든 놈: 멀리서 쏴요
const GUN_RANGE := 260.0
const GUN_AGGRO := 300.0
const GUN_EVERY := 1.6
const GUN_NOISE := 520.0
const CAMP_ROAM := 130.0            # 야영지에서 서성이는 거리
const ANGRY_TIME := 10.0            # 맞으면 이동안 멀리까지 쫓아와요
const ANGRY_RANGE := 620.0
const LOOT_TIME := 4.0              # 금고를 터는 데 걸리는 시간
const FLEE_HEALTH := 40.0
const STEAL_STASH := 3              # 창고에서 한 명이 들고 가는 고철·부품 수

var world: WorldMap
var player: Player
var goal_cell := Vector2i(-1, -1)   # 털러 가는 시설 칸

var weapon := ""                    # "" 몽둥이, "blade" 칼, "gun" 권총 (내 가게가 무기를 많이 팔수록 흔해요)
var camp := Vector2.INF             # 야영지 (용병 의뢰로 나온 약탈자만. 털러 가지 않고 여기 머물러요)
var _angry := 0.0
var state := State.APPROACH
var health := MAX_HEALTH
var max_health := MAX_HEALTH
var level := 0                      # 플레이어의 공격 판정에 쓰여요 (늘 지상)
var climb_t := -1.0
var lift := 0.0
var stun := 0.0
var hurt_flash := 0.0
var swing_t := 0.0
var carrying_money := 0
var carrying_parts := 0
var carrying_scrap := 0

# 그리기용 정보
var look := Vector2(0, 1)
var moving := false
var anim_phase := 0.0

var _home := Vector2.ZERO
var _timer := 0.0
var _cool := 0.0
var _repath := 0.0
var _waypoint := Vector2.ZERO
var _trap_cd := 0.0
var _age := 0.0


func _ready() -> void:
	add_to_group("raiders")
	_home = position
	_waypoint = position


func _process(delta: float) -> void:
	moving = false
	hurt_flash = maxf(0.0, hurt_flash - delta)
	swing_t = maxf(0.0, swing_t - delta)
	_age += delta
	_angry = maxf(0.0, _angry - delta)
	# 울타리나 바리케이드 위를 지날 때는 넘는 동작으로 떠올라요.
	var on_wall := "FBS".contains(world.tile_at(world.cell_of(position)))
	lift = move_toward(lift, 0.45 if on_wall else 0.0, delta * 3.0)
	if player.dead and not camp.is_finite():
		state = State.FLEE
	if stun > 0.0:
		stun -= delta
		return
	if camp.is_finite():
		_stay(delta)
		return
	if _age > 600.0:
		queue_free()
		return

	match state:
		State.APPROACH:
			# 가까이 있는 적(나, 좀비, 주민)부터 상대하고, 없으면 털러 가요.
			var foe := _nearest_foe()
			if foe != null:
				_fight(delta, foe)
			elif goal_cell.x < 0 or not world.facilities.has(goal_cell):
				state = State.FLEE
			else:
				var goal := world.center_of(goal_cell)
				if position.distance_to(goal) < 56.0:
					state = State.LOOT
					_timer = LOOT_TIME * player.perk_f("loot_time", 1.0)
					_face(goal - position)
				else:
					_walk(delta, SPEED, goal)
		State.LOOT:
			# 털다가도 좀비가 덮치면 맞서 싸워요.
			var threat := _nearest_foe()
			if threat != null and threat is Zombie:
				_fight(delta, threat)
				return
			swing_t = 0.2
			_timer -= delta
			if _timer <= 0.0:
				_steal()
				state = State.FLEE
		State.FLEE:
			if position.distance_to(_home) < 20.0:
				if carrying_money > 0 or carrying_parts > 0 or carrying_scrap > 0:
					get_tree().call_group("fx_shake", "notify", "약탈자가 훔친 것을 들고 달아났다")
					get_tree().call_group("people", "hoard", {"money": carrying_money, "part": carrying_parts, "scrap": carrying_scrap})
				queue_free()
			else:
				_walk(delta, FLEE_SPEED, _home)


## 야영지에 머물기: 가까이 온 적과 싸우고, 없으면 모닥불 둘레를 서성여요.
func _stay(delta: float) -> void:
	var foe := _nearest_foe()
	if foe != null:
		_fight(delta, foe)
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(2.0, 6.0)
		_home = camp + Vector2.from_angle(randf() * TAU) * randf_range(45.0, CAMP_ROAM)
		if not world.can_stand(_home, RADIUS, 0):
			_home = position
	if position.distance_to(_home) > 12.0:
		_walk(delta, SPEED * (0.4 if position.distance_to(camp) < CAMP_ROAM * 1.5 else 0.8), _home)


## 덤빌 상대: 가까운 순서로 플레이어, 좀비, 주민. 없으면 null
func _nearest_foe() -> Node2D:
	var best := GUN_AGGRO if weapon == "gun" else AGGRO_RANGE
	if camp.is_finite():
		best = ANGRY_RANGE if _angry > 0.0 else 260.0
	var foe: Node2D = null
	if player.level == 0 and not player.dead and not player.away and position.distance_to(player.position) < best:
		best = position.distance_to(player.position)
		foe = player
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(position)
		if z.get("level") == 0 and d < minf(best, 90.0):
			best = d
			foe = z
	for res: Node2D in get_tree().get_nodes_in_group("residents"):
		var d := res.position.distance_to(position)
		if d < minf(best, 110.0):
			best = d
			foe = res
	return foe


func _fight(delta: float, foe: Node2D) -> void:
	var dist := position.distance_to(foe.position)
	_cool -= delta
	if weapon == "gun" and dist > ATTACK_RANGE and dist < GUN_RANGE and world.sight_clear(position, foe.position):
		_face(foe.position - position)
		if _cool <= 0.0:
			_shoot(foe, dist)
		return
	if swing_t > 0.0 and weapon != "gun":
		return                         # 휘두르는 동안에는 발을 디디고 서요
	if dist > ATTACK_RANGE - 4.0:
		_walk(delta, SPEED, foe.position)
	else:
		_face(foe.position - position)
	if dist <= ATTACK_RANGE and _cool <= 0.0:
		_cool = ATTACK_EVERY
		swing_t = 0.25
		_face(foe.position - position)
		Sfx.play("hit", position, -5.0)
		if foe is Zombie:
			foe.hurt(DAMAGE * 2.0, position, false)   # 약탈자는 무기를 들어서 좀비에게 세요
		elif foe == player:
			player.hurt(BLADE_DAMAGE if weapon == "blade" else DAMAGE, "", false, "", self)
		else:
			foe.call("hurt", BLADE_DAMAGE if weapon == "blade" else DAMAGE)


## 총을 쏴요. 멀수록, 상대가 달리고 있을수록 잘 빗나가요. 총소리는 좀비도 불러요.
func _shoot(foe: Node2D, dist: float) -> void:
	_cool = GUN_EVERY
	swing_t = 0.25
	Sfx.play("gunshot", position, -4.0)
	world.make_noise(position, GUN_NOISE)
	var chance := lerpf(0.8, 0.35, dist / GUN_RANGE)
	if foe == player and player.sprinting:
		chance -= 0.15
	var hit := randf() < chance
	var at := foe.position if hit else foe.position + Vector2.from_angle(randf() * TAU) * 40.0
	get_tree().call_group("fx_view", "tracer", position, at, 0.0)
	if not hit:
		return
	if foe is Zombie:
		foe.hurt(GUN_DAMAGE * 3.0, position, false)
	elif foe == player:
		player.hurt(GUN_DAMAGE, "", false, "bullet", self)
	else:
		foe.call("hurt", GUN_DAMAGE)


func _steal() -> void:
	var f: Dictionary = world.facilities.get(goal_cell, {})
	if f.get("type", "") == "S":
		carrying_money = f["till"]
		f["till"] = 0
	carrying_parts = mini(STEAL_STASH, player.stash_parts)
	player.stash_parts -= carrying_parts
	carrying_scrap = mini(STEAL_STASH, player.stash_scrap)
	player.stash_scrap -= carrying_scrap
	if carrying_money > 0 or carrying_parts > 0 or carrying_scrap > 0:
		get_tree().call_group("fx_shake", "notify",
			"약탈자가 털어 갔다: 돈 %d원, 부품 %d, 고철 %d. 쓰러뜨리면 되찾는다" % [carrying_money, carrying_parts, carrying_scrap])
		Sfx.play("break", position, -6.0)


func hurt(amount: float, from_pos: Vector2 = Vector2.INF, _alert: bool = true) -> void:
	health -= amount
	hurt_flash = 0.2
	get_tree().call_group("fx_view", "burst", position, lift, Color("c0392b"), 7)
	if health <= 0.0:
		# 훔친 것을 그 자리에서 되찾아요.
		if carrying_money > 0 or carrying_parts > 0 or carrying_scrap > 0:
			player.money += carrying_money
			player.stash_parts += carrying_parts
			player.stash_scrap += carrying_scrap
			get_tree().call_group("fx_shake", "notify", "약탈자를 쓰러뜨리고 훔쳐 간 것을 되찾았다")
		if weapon == "gun":
			var shots := randi_range(3, 8)
			player.add_item("ammo:9mm", shots)
			var found := "9mm 탄 %d발" % shots
			if not player.weapons.has("pistol"):
				player.add_item("w:pistol", 1)
				found = "권총과 " + found
			get_tree().call_group("fx_shake", "notify", "약탈자가 떨어뜨린 %s을 주웠다" % found)
		if camp.is_finite() and not has_meta("lair"):
			get_tree().call_group("bounty", "on_camp_kill")
		Sfx.play("hurt", position)
		if has_meta("siege"):
			get_tree().call_group("forts", "raider_down", self)
		get_tree().call_group("fx_view", "corpse", position, look, "raider")
		queue_free()
		return
	if from_pos.is_finite():
		push(from_pos, 12.0, 0.3)
		if _alert and health < FLEE_HEALTH:
			for c: Choices in get_tree().get_nodes_in_group("choices"):
				if c.beaten(self):
					return
	if camp.is_finite():
		if not from_pos.is_finite():
			return               # 좀비나 짐승에게 물린 거예요. 멀리 있는 나에게 화낼 일이 아니에요
		# 한 명을 건드리면 곁에 있던 놈들도 같이 덤벼요.
		for r: Raider in get_tree().get_nodes_in_group("raiders"):
			if r.camp == camp and r.position.distance_to(position) < 400.0:
				r._angry = ANGRY_TIME
	elif health < FLEE_HEALTH:
		state = State.FLEE


func push(from_pos: Vector2, distance: float, seconds: float) -> void:
	stun = maxf(stun, seconds)
	var away := (position - from_pos).normalized()
	for i in 6:
		var next := position + away * distance / 6.0
		if not world.can_stand(next, RADIUS, 0):
			break
		position = next


func _walk(delta: float, speed: float, goal: Vector2) -> void:
	_repath -= delta
	if _repath <= 0.0:
		_waypoint = world.next_step_over(position, goal)
		_repath = 0.3
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = 0.0
		return
	if not world.snares.is_empty():
		speed *= Snares.drag(world, position)
	var step := WorldMap.steer(self, to, delta) * minf(speed * world.mire(position) * delta, to.length())
	var before := position
	if world.can_pass_over(position + Vector2(step.x, 0), RADIUS):
		position.x += step.x
	if world.can_pass_over(position + Vector2(0, step.y), RADIUS):
		position.y += step.y
	_trap_cd -= delta
	if _trap_cd <= 0.0 and world.traps.has(world.cell_of(position)):
		_trap_cd = 1.0
		Sfx.play("trap", position)
		hurt(world.trigger_trap(world.cell_of(position)), position)
		stun = 0.6
	if not world.snares.is_empty():
		Snares.tread(world, self, before)
	var d := position.distance_to(before)
	if d > 0.0:
		moving = true
		anim_phase += d * 0.062
		_face(to)


func _face(world_dir: Vector2) -> void:
	look = Vector2(world_dir.x - world_dir.y, world_dir.x + world_dir.y)
