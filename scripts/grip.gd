class_name Grip
extends RefCounted
## 붙잡기와 뿌리치기, 짓밟기.
##  - 저들은 반쯤은 그냥 할퀴지 않고 두 손으로 붙들어요. 붙들리면 발이 거의 안 떨어지고, 조금 뒤에 물려요.
##  - Space를 거푸 눌러 뿌리쳐요. 벗어나면 그놈은 뒤로 떠밀려 비틀거리거나 나자빠져요. 무기로 쳐도 손을 놓아요.
##  - 여럿이 붙들수록, 팔을 다칠수록, 숨이 찰수록 벗어나기 어려워요. 등 뒤에서는 더 잘 잡혀요.
##  - 나자빠진 놈은 겨눈 채 Space나 맨손 왼쪽 클릭으로 밟아요. 단단한 신발일수록 아파요.
## 세워 든 방패 앞에서는 못 붙들고, 방호복은 손이 미끄러져요.

const KINDS: Array[String] = ["walker", "soldier", "fat", "doctor", "patient"]
const ODDS := 0.5
const BEHIND := 0.25
const HOLD := 1.35               # 붙들고 나서 물기까지
const MOST := 3                  # 한꺼번에 붙드는 수
const CLOSE := 15.0
const TUG := 0.34                # 한 번 뿌리칠 때마다 풀리는 몫
const COST := 4.0
const HARDER := 1.3              # 못 뿌리치고 물리면 더 깊어요
const STOMP := 36.0
const STOMP_REACH := 34.0
const BOOTS := {"armyboots": 1.5, "workboots": 1.4, "fireboots": 1.4, "rubberboots": 1.1, "ironshin": 1.3}

static var odds := ODDS          # 시험에서 바꿔요


## 지금 나를 붙들고 있는 놈들
static func holders(p: Player) -> Array:
	p.held_by = p.held_by.filter(func(z: Variant) -> bool: return is_instance_valid(z) and z.grip_t >= 0.0 and not z.is_queued_for_deletion())
	return p.held_by


## 붙들린 동안의 걸음 빠르기
static func drag(p: Player) -> float:
	var n := holders(p).size()
	return 1.0 if n == 0 else 0.22 / n


## 뻗은 손이 닿았어요. 할퀴지 않고 붙들면 true
static func seize(z: Zombie) -> bool:
	var p := z.player
	if not z.kind in KINDS or p.god or p.ghost or p.dead or p.away or p.asleep or p.vehicle != null or p.is_busy() or p.sealed() or Shield.up(p) and _ahead(p, z) > Shield.FRONT:
		return false
	var held := holders(p).size()
	if held >= MOST or randf() >= odds * p.perk_f("caught", 1.0) + (BEHIND if _ahead(p, z) < -0.2 and odds > 0.0 else 0.0):
		return false
	z.grip_t = 0.0
	z.slack = 0.0
	p.held_by.append(z)
	p.reading = ""
	Sfx.play("shove", z.position, 0.0, 0.8)
	p.get_tree().call_group("fx_shake", "shake", 5.0)
	return true


static func _ahead(p: Player, z: Node2D) -> float:
	return Vector2(p.look.x + p.look.y, p.look.y - p.look.x).normalized().dot((z.position - p.position).normalized())


## 붙들고 있는 동안. 놓았으면 false
static func hold(z: Zombie, delta: float) -> bool:
	var p := z.player
	var to := p.position - z.position
	if z.stun > 0.0 or z.floored > 0.0 or p.dead or p.away or p.is_busy() or p.vehicle != null or p.level != z.level or to.length() > 44.0:
		loose(z)
		return false
	z.grip_t += delta
	z._face(to)
	var near := z.position.move_toward(p.position - to.normalized() * CLOSE, 110.0 * delta)
	if z.can_go(near):
		z.position = near
	if int(z.grip_t * 5.0) != int((z.grip_t - delta) * 5.0):
		Sfx.play("rustle", z.position, -7.0, 0.8)
		p.get_tree().call_group("fx_shake", "shake", 1.6)
	if z.grip_t < HOLD:
		return true
	loose(z)
	z._cooldown = Zombie.ATTACK_COOLDOWN * 1.3
	p.hurt(z._stats["damage"] * HARDER, ["l_arm", "r_arm", "neck", "chest"][randi() % 4], false, "zombie", z)
	p.knock(z.position, Zombie.KNOCK.get(z.kind, 0.0))
	if z.kind in Strain.KIN:
		Strain.after_bite(z)
	Sfx.play("bite", z.position, -1.0)
	return true


static func loose(z: Zombie) -> void:
	z.grip_t = -1.0
	z.slack = 0.0
	if z.player != null:
		z.player.held_by.erase(z)


## 몸을 비틀어 뿌리쳐요. 붙들린 것이 아니면 false
static func struggle(p: Player) -> bool:
	var held := holders(p).duplicate()
	if held.is_empty():
		return false
	var cost := COST * p.perk_f("shove_cost", 1.0)
	var power := TUG * p.perk_f("shove_push", 1.0) * (1.0 - 0.4 * p.arm_pain()) * (0.4 if p.stamina < cost else 1.0) / (1.0 + 0.3 * (held.size() - 1))
	p.stamina = maxf(0.0, p.stamina - cost)
	p.vit.loud = maxf(p.vit.loud, 2.0)
	Sfx.play("whoosh", p.position, -6.0, 1.2)
	p.get_tree().call_group("fx_shake", "shake", 2.4)
	for i in held.size():
		var z: Zombie = held[i]
		z.slack += power if i == 0 else power * 0.5
		if z.slack < 1.0:
			continue
		loose(z)
		var dir := (z.position - p.position).normalized()
		p._start_swing("shove", dir, 0.3)
		z.push(p.position, Player.SHOVE_PUSH * p.perk_f("shove_push", 1.0), Player.SHOVE_STUN * 1.3)
		z._cooldown = Zombie.ATTACK_COOLDOWN
		if randf() < 0.4 + p.perk_f("shove_fell", 0.0):
			z.fell(1.9)
		p.gain_tree_xp("might", 4.0)
		Sfx.play("shove", p.position)
	return true


## 밀쳤을 때 나자빠질 가망. 이미 비틀거리던 놈은 잘 넘어가요
static func tip(p: Player, staggered: bool) -> float:
	return maxf(p.perk_f("shove_fell", 0.0), 0.45 if staggered else 0.15)


## 발밑에 나자빠진 놈을 밟아요. 밟을 것이 없거나 선 놈이 더 급하면 false
static func stomp(p: Player, dir: Vector2) -> bool:
	if p.level != 0 and not p.world.walkable(p.world.cell_of(p.position), p.level) or not holders(p).is_empty():
		return false
	var under: Zombie = null
	for z: Node2D in p._zombies_in_front(dir, STOMP_REACH, -0.2):
		if not (z is Zombie) or not (z.floored > 0.0 or z.dozing):
			if z is Zombie and z.stun <= 0.0 and z.position.distance_to(p.position) < 26.0:
				return false
			continue
		if under == null or z.position.distance_squared_to(p.position) < under.position.distance_squared_to(p.position):
			under = z
	if under == null:
		return false
	var cost := 6.0 * p.perk_f("shove_cost", 1.0)
	if p.stamina < cost:
		p.message.emit("스태미나가 부족하다")
		return true
	p.stamina -= cost
	p._start_swing("stomp", (under.position - p.position).normalized(), 0.62)
	p.swing_len = 0.42
	p.swing_t = 0.42
	var k: float = BOOTS.get(p.worn.get("feet", ""), 1.0)
	var at := under.position
	under.floored = maxf(under.floored, 0.7)
	under.hurt(STOMP * k * p.perk_f("melee_damage", 1.0) / (1.5 if under.armor() < 0.5 else 1.0), at, true)
	if Melee._up(under):
		under.stun = 0.0
		under.floored = maxf(under.floored, 0.7)
	p.gain_tree_xp("might", 3.0)
	Sfx.play("gore", at, -3.0, 0.9)
	Sfx.play("thud", at, 0.0, 0.8)
	p.world.make_noise(at, 70.0)
	p.get_tree().call_group("fx_shake", "shake", 4.0)
	return true
