class_name Melee
extends RefCounted
## 근접 무기를 휘두르는 규칙. 앞쪽에서 닿는 적은 언제나 한꺼번에 맞고, 무기 갈래(도검, 창술, 둔기, 도끼)의 기술이 거기에 얹혀요.
## 효과의 이름은 skills.gd에 "blade.dmg"처럼 적혀 있고, 그 갈래의 무기를 들었을 때만 들어요 (player.gd의 arm_f).

const BIG: Array[String] = ["brute", "fat", "giant", "heavy", "subject"]
const HARD: Array[String] = ["brute", "soldier", "giant", "heavy", "suit", "subject"]
const CHAIN_TIME := 1.8           # 이 안에 다시 맞혀야 이어 맞힌 것으로 쳐요
const STACK := 5                  # 이어 맞히기가 쌓이는 수
const SPREAD := 0.3               # 겨눈 쪽에서 이만큼 벌어진 데까지 맞아요
const PARRY_REST := 1.8           # 창벽과 쳐내기가 다시 막을 때까지


## 손에 든 근접 무기의 갈래와 손 (gear.gd의 arm). 총이나 맨손이면 빈 글
static func held(p: Player) -> String:
	for id: String in [p.equipped, p.off_hand]:
		var s := Gear.arm(id)
		if s != "":
			return s
	return ""


static func tick(p: Player, delta: float) -> void:
	p.rest_t += delta
	p.ran_t = 0.0 if p.sprinting else p.ran_t + delta
	p.parry_t = maxf(0.0, p.parry_t - delta)
	Shield.tick(p, delta)
	Venom.tick(p, delta)
	p.combo_t -= delta
	if p.combo_t <= 0.0:
		p.combo = 0


## 한 번 휘둘러요. id = 무기, weak = 왼손이거나 팔이 아플 때 힘이 빠지는 정도, pace = 그만큼 느려지는 정도
static func swing(p: Player, dir: Vector2, id: String, weak: float, pace: float) -> void:
	var w: Dictionary = Gear.WEAPONS[id]
	var s := Gear.arm(id)
	var effort: float = w["stamina"] * p.perk_f("melee_stamina", 1.0) * p.arm_f("tire", 1.0, s)
	if p.stamina < effort:
		p.message.emit("스태미나가 부족하다")
		return
	var full := p.stamina >= p.max_stamina() * 0.97
	p.stamina -= effort
	var fury := p.arm_f("fury", 1.0, s) if p.health < p.max_health() * 0.5 else 1.0
	var time: float = w["cooldown"] * pace * p.arm_f("time", 1.0, s) * (1.0 - p.arm_f("quicken", 0.0, s) * mini(p.combo, STACK))
	if fury > 1.0:
		time *= 0.6
		p.world.make_noise(p.position, p.arm_f("howl", 0.0, s))
		Sfx.play("groan", p.position, -2.0, 1.5)
	if p.chained:
		time *= p.arm_f("chain", 1.0, s)
	p.chained = false
	# 이번 한 번에 모두 곱해지는 것
	var dmg: float = w["damage"] * p.perk_f("melee_damage", 1.0) * weak * p.arm_f("dmg", 1.0, s) * fury
	dmg *= 1.0 + p.arm_f("build", 0.0, s) * mini(p.combo, STACK)
	if s == "" and id == "fists":
		dmg *= p.perk_f("fist", 1.0)
	if p.ran_t < 0.35 and p.rest_t > 1.0:
		dmg *= p.arm_f("rush", 1.0, s)
	if p.rest_t > 2.2:
		dmg *= p.arm_f("fresh", 1.0, s)
	if not p.moving:
		dmg *= p.arm_f("still", 1.0, s)
	if full:
		dmg *= p.arm_f("full", 1.0, s)
	if p.arm_f("open", 1.0, s) != 1.0 and not narrow(p):
		dmg *= p.arm_f("open", 1.0, s)
	if p.arm_f("woods", 1.0, s) != 1.0:
		var here := p.world.cell_of(p.position)
		if p.world.is_settlement(here) or p.world.is_base(here):
			dmg *= p.arm_f("town", 1.0, s)
		elif Lumber.wooded(p.world, here):
			dmg *= p.arm_f("woods", 1.0, s)
	dmg *= Shield.answer(p, s)
	p.rest_t = 0.0
	var reach: float = w["reach"] * p.arm_f("reach", 1.0, s)
	if p.arm_f("step", 0.0, s) > 0.0 and p._zombies_in_front(dir, reach * 0.55).is_empty():
		_creep(p, dir, p.arm_f("step", 0.0, s))
	var hits: Array = p._zombies_in_front(dir, reach, SPREAD - p.arm_f("wide", 0.0, s))
	if p.arm_f("skewer", 1.0, s) > 1.0 and not hits.is_empty():
		for z: Node2D in p._zombies_in_front(dir, reach * p.arm_f("skewer", 1.0, s), 0.93):
			if not z in hits:
				hits.append(z)
	p._start_swing("stab" if w.get("stab", false) else "hit", dir, time)
	Sfx.play("swing")
	if hits.is_empty():
		p.combo = 0
		if p._bash_door(dir, w, p.arm_f("door", 1.0, s)):
			_sound(p, id, w["noise"] * p.arm_f("noise", 1.0, s))
			return
		p.stamina = maxf(0.0, p.stamina - effort * (p.arm_f("miss_cost", 1.0, s) - 1.0))
		p._act_cooldown *= p.arm_f("miss_time", 1.0, s)
		return
	Shield.spent(p, s)
	var unseen := true                # 맞은 것이 모두 나를 못 본 놈이었는지
	var down := 0
	var first: Vector2 = hits[0].position
	for z: Node2D in hits:
		if not is_instance_valid(z) or z.is_queued_for_deletion():
			continue                      # 앞엣놈에게 떠밀려 벌써 쓰러졌어요
		var blind: bool = z is Zombie and z.state != Zombie.State.CHASE
		unseen = unseen and blind
		if _strike(p, z, s, dmg, dir, reach, full, blind, hits, id):
			down += 1
		elif w.has("shove") and z is Zombie:
			z.push(p.position, w["shove"], 0.5)      # 사슬에 맞으면 크게 밀려나요
		if w.get("snag", 0.0) > 0.0 and is_instance_valid(z) and z is Zombie:
			z.slow(w["snag"], 0.45)                   # 철조망에 걸리면 굼떠져요
		if s != "":
			p.gain_tree_xp(Gear.tree_of(s), 4.0)
		p.gain_tree_xp("might", 2.0 if s != "" else 4.0)
	p.combo += 1
	p.combo_t = CHAIN_TIME + time
	if down > 0:
		p.stamina = minf(p.max_stamina(), p.stamina + p.arm_f("feast", 0.0, s) * down)
		p.chained = p.arm_f("chain", 1.0, s) < 1.0
	if p.arm_f("quake", 0.0, s) > 0.0 and p.combo % int(p.arm_f("quake", 0.0, s)) == 0:
		_quake(p)
	var hush := p.perk_f("sneak_hit", 1.0) * (0.0 if p.arm_f("mute", 0.0, s) > 0.0 else 1.0) if unseen else 1.0
	_sound(p, id, w["noise"] * p.arm_f("noise", 1.0, s) * hush)
	if p.weapons.has(id) and randf() < p.arm_f("stuck", 0.0, s):
		p.world.drop_loot(p.world.cell_of(first), p.level, {"w:" + id: 1, "wear:" + id: p.weapons[id]})
		p._lose_weapon(id)
		p.message.emit("%s 박혀서 손을 떠났다" % Items.ko(w["name"], "이가"))


static func _sound(p: Player, id: String, loud: float) -> void:
	if loud > 0.0:
		p.world.make_noise(p.position, loud)
	Sfx.play("hit", null, 0.0 if loud > 30.0 else -9.0)
	p.get_tree().call_group("fx_shake", "shake", 2.5)
	if randf() < p.arm_f("wear", 1.0, Gear.arm(id)):
		p._wear_weapon(id)


## 한 놈에게 들어가는 한 방. 쓰러졌으면 true
static func _strike(p: Player, z: Node2D, s: String, dmg: float, dir: Vector2, reach: float, full: bool, blind: bool, hits: Array, id := "") -> bool:
	var kind: String = z.kind if z is Zombie else ""
	if blind:
		dmg *= p.perk_f("backstab", 1.0) * p.arm_f("unseen", 1.0, s)
		if p.has_skill("vital_spot"):
			p.gain_tree_xp("medic", 3.0)
	else:
		dmg *= p.arm_f("seen_dmg", 1.0, s)
	if z.position.distance_to(p.position) > reach * 0.66:
		dmg *= p.arm_f("tip", 1.0, s)
	if z is Animal:
		dmg *= p.arm_f("beast", 1.0, s)
	if kind in (HARD if s == "blunt" else BIG):
		dmg *= p.arm_f("big", 1.0, s)
	if z is Zombie:
		if z.floored > 0.0:
			dmg *= p.arm_f("down", 1.0, s)
		if p.arm_f("dent", 0.0, s) > 0.0:
			dmg /= z.armor()                          # 방탄조끼 위로 우그러뜨려요
		if blind and p.arm_f("assassin", 0.0, s) > 0.0 and not kind in ["brute", "giant", "heavy", "subject"]:
			dmg = maxf(dmg, z.health / z.armor() + 1.0)
		var toll := p.perk_f("mercy", 0.0)
		if toll > 0.0 and z.floored > 0.0 and p.stamina >= toll and not kind in Venom.TOUGH:
			dmg = maxf(dmg, z.health / z.armor() + 1.0)      # 조용한 끝: 누운 놈의 목덜미를 끊어요
			p.stamina -= toll
			p.gain_tree_xp("medic", 3.0)
	z.call("hurt", dmg, p.position)
	if not _up(z):
		return true
	if z is Zombie:
		if not z.titan() and z.health < z.max_health * p.arm_f("finish", 0.0, s):
			z.hurt(z.health / z.armor() + 1.0, p.position)
			return true
		if p.arm_f("slow", 1.0, s) < 1.0:
			z.slow(3.0, p.arm_f("slow", 1.0, s))
		if p.arm_f("daze", 0.0, s) > 0.0 and not z.titan():
			z.stun = maxf(z.stun, p.arm_f("daze", 0.0, s))
		if blind and p.perk_f("paralyze", 0.0) > 0.0 and kind != "giant":
			z.stun = maxf(z.stun, p.perk_f("paralyze", 0.0))      # 신경 끊기
	Venom.touch(p, z, id, blind)
	var far := p.arm_f("push", 0.0, s) + (75.0 if full and p.arm_f("full", 1.0, s) > 1.0 else 0.0)
	if far > 0.0:
		z.call("push", p.position, far, 0.6)
	if randf() < p.arm_f("fell", 0.0, s):
		topple(p, z, 1.8)
	var part := p.arm_f("domino", 0.0, s)
	if part > 0.0:
		for other: Node2D in p._foes():
			var to := other.position - z.position
			if other != z and not other in hits and other.get("level") == p.level and to.length() < 44.0 and to.dot(dir) > 0.0:
				other.call("hurt", dmg * part, z.position)
				if _up(other):
					other.call("push", p.position, 22.0, 0.6)
	return false


static func _up(z: Node2D) -> bool:
	return is_instance_valid(z) and not z.is_queued_for_deletion() and float(z.get("health")) > 0.0


## 나자빠뜨려요. 넘어지는 몸짓이 없는 것들은 크게 비틀거려요
static func topple(p: Player, z: Node2D, secs: float) -> void:
	if z is Zombie:
		z.fell(secs)
	else:
		z.call("push", p.position, 12.0, 1.0)


## 땅울림: 둘레의 놈들이 한꺼번에 나자빠져요
static func _quake(p: Player) -> void:
	for z: Node2D in p._foes():
		if z.get("level") == p.level and z.position.distance_to(p.position) < 92.0 and _up(z):
			topple(p, z, 2.2)
	Sfx.play("stomp", p.position, 0.0, 1.1)
	p.world.make_noise(p.position, 320.0)
	p.get_tree().call_group("fx_shake", "shake", 8.0)


## 한 걸음 파고들어요. 발 디딜 데가 없으면 그 앞에서 멈춰요
static func _creep(p: Player, dir: Vector2, far: float) -> void:
	for i in 5:
		var next := p.position + dir * far / 5.0
		if not p.world.can_stand(next, Player.RADIUS, p.level):
			return
		p.position = next


## 양옆이 막힌 좁은 데 (문간, 복도, 골목, 계단)
static func narrow(p: Player) -> bool:
	var c := p.world.cell_of(p.position)
	if p.is_stair(c) or p.world.tile_at(c) == "o":
		return true
	var shut := func(d: Vector2i) -> bool: return p.world.barred(c, d) or not p.world.walkable(c + d, p.level)
	return shut.call(Vector2i.LEFT) and shut.call(Vector2i.RIGHT) or shut.call(Vector2i.UP) and shut.call(Vector2i.DOWN)


## 든 무기 때문에 받는 피해가 달라지는 정도
static func guard(p: Player) -> float:
	var k := p.arm_f("taken", 1.0)
	if p.arm_f("narrow", 1.0) < 1.0 and narrow(p):
		k *= p.arm_f("narrow", 1.0)
	if p.health < p.max_health() * 0.3:
		k *= p.perk_f("last_stand", 1.0)
	return k


## 창벽과 쳐내기: 덤비는 놈을 먼저 찌르거나 베어요. 막았으면 true
static func parry(p: Player, z: Zombie) -> bool:
	if p.arm_f("wall", 0.0) <= 0.0 or p.parry_t > 0.0 or p.stamina < 5.0 or p.vehicle != null or p.is_busy() or p.building or p.working():
		return false
	var to := (z.position - p.position).normalized()
	if Vector2(p.look.x + p.look.y, p.look.y - p.look.x).normalized().dot(to) < 0.2:
		return false                      # 등 뒤는 못 막아요
	var s := held(p)
	var id := p.equipped if Gear.arm(p.equipped) == s else p.off_hand
	p.parry_t = PARRY_REST
	p.stamina -= 5.0
	p._start_swing("stab" if Gear.WEAPONS[id].get("stab", false) else "hit", to, 0.2)
	z.hurt(Gear.WEAPONS[id]["damage"] * p.arm_f("dmg", 1.0) * 0.6, p.position)
	if _up(z):
		z.push(p.position, 34.0, 0.8)
	p.gain_tree_xp(Gear.tree_of(s), 2.0)
	_sound(p, id, Gear.WEAPONS[id]["noise"])
	return true
