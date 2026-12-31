class_name Shield
extends RefCounted
## 경찰 방패. 왼손에만 들어요. 만들 수는 없고 경찰서와 군 초소에서 찾아요.
##  - 오른쪽 버튼을 누르고 있으면 앞에 세워 들어요. 앞에서 오는 것을 거의 다 막지만 막을 때마다 힘이 들고 방패가 상해요.
##  - 내리고 있어도 왼쪽에서 덤비는 것은 가끔 걸려요. 등 뒤는 못 막아요.
##  - 세워 든 채 Space로 밀치면 방패로 쳐요. 한손 도검과 한손 도끼의 방패술은 skills.gd에 있어요.

const ID := "riotshield"
const FRONT := 0.1                # 앞쪽으로 치는 각도 (안쪽곱)
const SOAK := 0.85                # 세워 들었을 때 막는 몫
const BULLET := 0.6               # 총알은 이만큼만
const LUCKY := 0.35               # 내린 방패에 우연히 걸릴 확률
const RIPOSTE := 1.6              # 막고 나서 받아칠 수 있는 동안
const STACK := 5                  # 앙갚음이 쌓이는 수
const GRUDGE := 8.0               # 앙갚음이 식기까지


static func has(p: Player) -> bool:
	return p.off_hand == ID and p.vehicle == null


static func up(p: Player) -> bool:
	return has(p) and p.aiming and not p.is_busy()


## 방패로 익히는 갈래: 오른손에 든 한손 무기의 것, 아니면 근력
static func school(p: Player) -> String:
	var s := Melee.held(p)
	return Gear.tree_of(s) if s in ["blade1", "axe1"] else "might"


static func tick(p: Player, delta: float) -> void:
	p.block_t += delta
	if p.block_t > GRUDGE:
		p.grudge = 0


## 맞기 직전에 불러요. 방패를 지나온 피해를 돌려줘요. src = 때린 것, by = 무엇으로 ("bullet"이면 총알)
static func take(p: Player, amount: float, src: Node2D, by: String) -> float:
	if src == null or not has(p) or p.is_busy():
		return amount
	var to := (src.position - p.position).normalized()
	var ahead := Vector2(p.look.x + p.look.y, p.look.y - p.look.x).normalized()
	var raised := up(p)
	var stop := 0.0
	if raised:
		if to != Vector2.ZERO and ahead.dot(to) < FRONT:
			return amount             # 옆구리와 등 뒤는 비어 있어요
		stop = BULLET if by == "bullet" else (1.0 if p.arm_f("block_all", 0.0) > 0.0 else SOAK)
		if p._act_cooldown > 0.0 and p.swing_kind in ["hit", "stab"] and p.arm_f("cover", 0.0) <= 0.0:
			stop *= 0.5               # 휘두르는 동안에는 몸이 열려요
	elif to.dot(Vector2(ahead.y, -ahead.x)) > 0.5 and randf() < LUCKY:
		stop = BULLET * (0.5 if by == "bullet" else 1.0)
	if stop <= 0.0:
		return amount
	var cost := (4.0 + amount * 0.35) * p.arm_f("block_cost", 1.0)
	if p.stamina < cost:
		stop *= 0.5                   # 팔에 힘이 없으면 방패째 밀려요
	p.stamina = maxf(0.0, p.stamina - cost)
	p.block_t = 0.0
	p.grudge = mini(STACK, p.grudge + 1)
	Sfx.play("clatter", p.position, 0.0, 0.8)
	p.world.make_noise(p.position, 150.0)
	p.get_tree().call_group("fx_shake", "shake", 3.0)
	p.get_tree().call_group("fx_view", "burst", p.position + ahead * 14.0, p.lift + 0.45, Color("dfe8ee"), 4)
	p.gain_tree_xp(school(p), 4.0)
	if raised and p.arm_f("block_daze", 0.0) > 0.0 and by != "bullet" and src.has_method("push"):
		src.call("push", p.position, 16.0, p.arm_f("block_daze", 0.0))
	wear(p, maxf(1.0, amount / 10.0) * p.arm_f("block_wear", 1.0))
	return amount * (1.0 - stop)


static func wear(p: Player, n: float) -> void:
	for i in floori(n) + int(randf() < fmod(n, 1.0)):
		if p.off_hand == ID:
			p._wear_weapon(ID)


## 막은 다음의 한 방이 얼마나 세지는지
static func answer(p: Player, s: String) -> float:
	var k := p.arm_f("riposte", 1.0, s) if p.block_t < RIPOSTE else 1.0
	return k * (1.0 + p.arm_f("payback", 0.0, s) * p.grudge)


## 맞혔으면 받아친 것이고 앙갚음도 풀려요
static func spent(p: Player, s: String) -> void:
	if p.arm_f("riposte", 1.0, s) > 1.0 or p.arm_f("payback", 0.0, s) > 0.0:
		p.block_t = maxf(p.block_t, RIPOSTE)
		p.grudge = 0


## 방패로 밀쳐요 (player.gd의 shove에서)
static func bash(p: Player, dir: Vector2) -> void:
	var s := Melee.held(p)
	var charge := p.arm_f("charge", 0.0, s) > 0.0 and p.ran_t < 0.7
	var slam := p.arm_f("slam", 0.0, s)
	var hits := p._zombies_in_front(dir, Player.SHOVE_RANGE + (26.0 if charge else 6.0), 0.1 if charge else Melee.SPREAD)
	for z: Node2D in hits:
		if not Melee._up(z):
			continue
		if slam > 0.0:
			z.call("hurt", 26.0 * p.perk_f("melee_damage", 1.0) * p.arm_f("dmg", 1.0, s), p.position)
			if not Melee._up(z):
				continue
		z.call("push", p.position, Player.SHOVE_PUSH * p.perk_f("shove_push", 1.0) * (1.8 if charge else 1.35), Player.SHOVE_STUN * 1.25)
		if charge or randf() < maxf(slam, p.perk_f("shove_fell", 0.0)):
			Melee.topple(p, z, 2.0)
		p.gain_tree_xp(school(p), 3.0)
	if not hits.is_empty():
		Sfx.play("clatter", p.position, 1.0, 0.7)
		p.world.make_noise(p.position, 160.0)
		p.get_tree().call_group("fx_shake", "shake", 6.0 if charge else 3.0)
		wear(p, 0.4)
