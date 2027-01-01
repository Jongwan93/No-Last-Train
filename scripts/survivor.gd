class_name Survivor
extends Resident
## 나와 상관없이 살아가는 사람. 요새를 지키거나(guard), 그 안에서 살거나(folk), 길을 떠돌아요(roam, people.gd).
## 요새 사람이 나를 어떻게 대할지는 forts.gd가 정해서 aim(총을 겨눔)과 fire(쏨)로 알려 줘요.

const SIGHT := 430.0               # 총을 든 사람이 좀비를 쏘는 거리
const GUN_EVERY := 1.5
const GUN_DAMAGE := 46.0
const GUN_NOISE := 300.0           # 담 안에서 한 발씩 아껴 쏴요
const HURT_ME := 15.0
const HP := 100.0
const WALK := 78.0
const KID_COATS: Array[Color] = [Color("c8553d"), Color("d9a441"), Color("4f8a8b"), Color("7b9e5f"), Color("8a6aa0"), Color("c97b84"), Color("5b7db1")]

var player: Player
var forts: Forts = null
var fort := Vector2i(-1, -1)        # 속한 요새의 구역
var who := ""
var duty := "folk"
var gun := false
var hold := ""                     # 그림으로 보이는, 손에 든 것
var coat := Color("6a6a5a")
var pants := Color("4a4a56")
var bag := false
var helmet := false
var vest := false
var perch := 0.0                   # 감시탑 위에 서 있는 높이 (픽셀). 좀비의 손이 안 닿아요
var mg := false                    # 기관총을 잡고 있는지
var _burst := 0
var aim := false                   # 나를 겨누고 있는지
var fire := false                  # 나에게 쏘는지
var spots: Array[Vector2] = []     # 서성이는 자리들
var post := Vector2.INF            # 보초를 서는 자리
var errand := Vector2.INF          # 검문하러 걸어 나가는 자리 (inspection.gd)
var face_at := Vector2.ZERO
var mind := {}                     # 요새 밖의 사람이 품은 생각 (people.gd)
var go := Vector2.INF              # 지금 가는 곳 (떠도는 사람)
var pace := WALK
var _foe: Node2D = null
var _think := 0.0
var _idle := 0.0
var _goal := Vector2.INF
var _warned := false               # 첫 발은 발치에 쏴요
## 아이 (0 어른, 1 짧은 머리, 2 긴 머리). 사람은 아무도 아이를 노리지 않고, 다치게 할 수도 없어요. 좀비를 보면 어른 뒤로 달아나요.
## 좀비한테 자꾸 물리면 쓰러졌다가 아이 좀비가 되어 일어나요 (bite)
var kid := 0
var tall := 1.0
var inside := false                # 내 차에 타고 있어요 (choices.gd, people.gd)
var nerve: Wary = null             # 길을 떠도는 사람의 조심성 (wary.gd)
var hp := HP


func _ready() -> void:
	health = hp
	add_to_group("kids" if kid > 0 else "residents")
	add_to_group("survivors")
	if kid > 0:
		gun = false
		hold = ""
		tall = 0.88 + 0.03 * (absi(who.hash()) % 6)
		coat = KID_COATS[absi(who.hash()) % KID_COATS.size()]
		pants = [Color("4a5568"), Color("5a4a42"), Color("55604a")][absi(who.hash()) / 7 % 3]
	_home = position
	_waypoint = position
	_think = randf() * 0.3
	_idle = randf_range(0.5, 6.0)


## 검문소의 자리: "tower" 감시탑의 저격수, "mg" 기관총 사수
func set_role(id: String, out: Vector2) -> void:
	perch = 64.0 if id == "tower" else 0.0
	mg = id == "mg"
	if id != "":
		gun = true
		hold = "w_sniper" if id == "tower" else "w_mg"
	look = out


func sight() -> float:
	return 720.0 if perch > 0.0 else (560.0 if mg else SIGHT)


## 보초는 더미 틈과 망루에서 내다봐서, 사람 키보다 높은 담 너머도 봐요
func over() -> bool:
	return perch > 0.0 or duty == "guard"


## 앞에 선 사람을 두 손으로 뒤지는 중 (inspection.gd)
func frisking() -> bool:
	return errand.is_finite() and not fire and position.distance_to(errand) < 14.0


func resident_name() -> String:
	return who


func _process(delta: float) -> void:
	moving = false
	if inside:
		position = player.position
		return
	if player.boarding.busy(self):
		return
	stab_t = maxf(0.0, stab_t - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	health = minf(hp, health + 0.8 * delta)
	_cool -= delta
	if duty == "roam" and kid == 0 and not errand.is_finite():
		_wander(delta)
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.28
		_foe = _threat() if kid > 0 else _nearest() if not duty in ["trapped", "captive"] else null
	if not fire:
		_warned = false
	if _foe != null and is_instance_valid(_foe) and not _foe.is_queued_for_deletion():
		if kid > 0:
			_run_away(delta)
		else:
			_fight(delta)
	elif errand.is_finite() and not fire:
		if position.distance_to(errand) > 9.0:
			_step(delta, errand, WALK)
		else:
			_face(face_at - position)
	elif fire and gun:
		_face(player.position - position)
		if _cool <= 0.0 and world.sight_clear(position, player.position, over()):
			_shoot(player)
	elif aim or fire:
		_face(player.position - position)
	else:
		_live(delta)


## 길을 떠도는 사람. 저들을 피해 다니다가 나를 찾아와요. 사냥꾼만 저들을 잡으러 다녀요
func _wander(delta: float) -> void:
	if nerve == null:
		nerve = Wary.new(self)
	if aim or fire:
		_face(player.position - position)
	if mind.get("kind", "") in ["cull", "hunt"]:
		nerve.hunt(delta, go, pace)
	else:
		nerve.live(delta, go, pace, mind.get("kind", "") == "case" or mind.get("leave", false) and pace > 160.0)


## 가까운 좀비나 약탈자. 총이 있으면 멀리까지, 없으면 창이 닿는 데까지만 봐요
func _nearest() -> Node2D:
	var best := sight() if gun else STAB_RANGE + 24.0
	var out: Node2D = null
	for group: String in ["zombies", "raiders"]:
		for z: Node2D in get_tree().get_nodes_in_group(group):
			if z.get("level") != 0:
				continue
			var d := z.position.distance_to(position)
			if d < best and world.sight_clear(position, z.position, over()):
				best = d
				out = z
	return out


## 아이가 무서워하는 것: 가까이 보이는 좀비
func _threat() -> Node2D:
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.get("level") == 0 and z.position.distance_to(position) < 240.0 and world.sight_clear(position, z.position):
			return z
	return null


## 요새 안이면 제자리로, 길에서면 내 뒤로 숨어요
func _run_away(delta: float) -> void:
	sitting = false
	var to := _home
	if fort.x < 0:
		to = player.position + (player.position - _foe.position).normalized() * 34.0
	if position.distance_to(to) > 16.0:
		_step(delta, to, WALK * 2.1)
	else:
		_face(_foe.position - position)


func _fight(delta: float) -> void:
	var d := position.distance_to(_foe.position)
	_face(_foe.position - position)
	if d <= STAB_RANGE and perch <= 0.0:
		if _cool <= 0.0:
			_cool = STAB_EVERY
			stab_t = 0.25
			Sfx.play("hit", position, -5.0)
			_strike(_foe, STAB_DAMAGE * 1.3)
	elif gun and _cool <= 0.0:
		_shoot(_foe)
	elif not gun and duty != "guard" and fort.x >= 0:
		_step(delta, _home, WALK * 1.8)


func _strike(foe: Node2D, amount: float) -> void:
	foe.set_meta("by_fort", true)      # 내가 잡은 것으로 안 쳐요
	foe.call("hurt", amount, position, false)
	if is_instance_valid(foe) and not foe.is_queued_for_deletion():
		foe.remove_meta("by_fort")


## 총을 쏴요. 나에게 쏠 때 첫 발은 일부러 발치에 쏴서 물러설 틈을 줘요
func _shoot(foe: Node2D) -> void:
	_cool = GUN_EVERY * randf_range(0.9, 1.4)
	if mg:
		# 다섯 발씩 끊어 쏴요
		_burst = (_burst + 1) % 5
		_cool = randf_range(0.6, 1.2) if _burst == 0 else 0.11
	stab_t = 0.25
	Sfx.play("gunshot", position, -7.0 if mg else -5.0, 0.86 if mg else 1.1)
	world.make_noise(position, GUN_NOISE)
	var d := position.distance_to(foe.position)
	var hit := randf() < lerpf(0.85, 0.4, d / sight()) + (0.12 if nerve != null else 0.0)
	if foe == player:
		hit = hit or randf() < 0.25        # 멀리 선 나도 맞혀요 (군부대 정문)
		if not _warned:
			_warned = true
			hit = false
			_cool = 1.7
		elif player.sprinting:
			hit = hit and randf() < 0.6
	var at := foe.position if hit else foe.position + Vector2.from_angle(randf() * TAU) * randf_range(26.0, 44.0)
	get_tree().call_group("fx_view", "tracer", position, at, 0.0 if perch <= 0.0 else 1.4)
	if not hit:
		get_tree().call_group("fx_view", "burst", at, 0.0, Color("9a9284"), 3)
	elif foe == player:
		player.hurt(HURT_ME * (0.5 if mg else 1.0), "", false, "bullet", self)
	else:
		_strike(foe, GUN_DAMAGE * (0.85 if mg else (1.7 if perch > 0.0 or hp > HP else 1.0)))


## 맞히려는 게 아니라 발치에 한 발 (inspection.gd)
func shoot_past(at: Vector2) -> void:
	_cool = 1.7
	stab_t = 0.25
	_face(at - position)
	at += Vector2.from_angle(randf() * TAU) * randf_range(26.0, 40.0)
	Sfx.play("gunshot", position, -4.0)
	world.make_noise(position, GUN_NOISE)
	get_tree().call_group("fx_view", "tracer", position, at, 0.0 if perch <= 0.0 else 1.4)
	get_tree().call_group("fx_view", "burst", at, 0.0, Color("9a9284"), 5)


## 할 일이 없을 때: 보초는 자리를 지키고, 나머지는 마당을 오가요
func _live(delta: float) -> void:
	sitting = sitting and not moving
	if duty == "roam":                 # 아이들. 어른은 _wander에서 조심조심 다녀요
		if go.is_finite() and position.distance_to(go) > 14.0:
			_step(delta, go, pace)
		return
	if post.is_finite():
		if perch > 0.0 or mg:
			if randf() < delta * 0.12:
				look = look.rotated(randf_range(-0.5, 0.5))
		elif position.distance_to(post) > 10.0:
			_step(delta, post, WALK)
		elif randf() < delta * 0.15:
			look = look.rotated(randf_range(-0.8, 0.8))
		return
	_idle -= delta
	if _idle <= 0.0:
		_idle = randf_range(5.0, 16.0) if kid == 0 else randf_range(1.5, 9.0)
		sitting = kid > 0 and randf() < 0.3
		if sitting:
			_goal = Vector2.INF
			return
		if not spots.is_empty():
			_goal = spots[randi() % spots.size()]
	if _goal.is_finite():
		if position.distance_to(_goal) > 12.0:
			_step(delta, _goal, WALK * (1.0 if kid == 0 or absi(who.hash() + int(_goal.x)) % 3 == 0 else 1.9))
		else:
			_goal = Vector2.INF


func _step(delta: float, goal: Vector2, speed: float) -> void:
	_repath -= delta
	if _repath <= 0.0:
		_waypoint = world.next_step(position, goal)
		_repath = 0.4
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = minf(_repath, 0.1)
		return
	var step := WorldMap.steer(self, to, delta) * minf(speed * world.mire(position) * delta, to.length())
	var before := position
	if world.can_stand(position + Vector2(step.x, 0), RADIUS, 0):
		position.x += step.x
	if world.can_stand(position + Vector2(0, step.y), RADIUS, 0):
		position.y += step.y
	var d := position.distance_to(before)
	if d > 0.0:
		sitting = false
		Gait.step(self, position - before, delta, 1.0 if kid == 0 else 0.61)


func say(text: String) -> void:
	player.message.emit("%s: %s" % [who, text])


## 좀비가 노리는 아이인지: 보육원과 요새의 아이, 나를 따라오는 아이. 지나가던 아이는 알아서 잘 숨어요
func at_risk() -> bool:
	if inside or not Difficulty.kids_turn:
		return false
	var big: Variant = mind.get("big")
	return fort.x >= 0 or mind.get("follow", false) or big != null and is_instance_valid(big) and big.mind.get("follow", false)


## 아이가 물렸어요. 서너 번이면 못 버텨요
func bite(amount: float) -> void:
	if kid == 0 or inside or is_queued_for_deletion():
		return
	health -= amount * 2.4
	hurt_flash = 0.2
	Sfx.play("hurt", position, -5.0, 1.5)
	if health > 0.0:
		if health < 60.0 and not _warned and position.distance_to(player.position) < 700.0:
			_warned = true
			player.message.emit("아이가 소리를 지른다" if mind.is_empty() else "뒤에서 %s 내 이름을 부른다" % Items.ko(who, "이가"))
		return
	get_tree().call_group("people", "turned", self)


func hurt(amount: float) -> void:
	if kid > 0 or inside:
		return
	if duty in ["captive", "refuge", "expert"]:
		return                     # 철창 안이라 손이 안 닿아요. 연구원들은 이야기를 이어 가야 해요
	health -= amount * (0.45 if vest else 0.7)
	hurt_flash = 0.2
	Sfx.play("hurt", position, -4.0)
	get_tree().call_group("fx_view", "burst", position, 0.0, Color("c0392b"), 6)
	if health > 0.0:
		return
	get_tree().call_group("fx_view", "corpse", position, look, "person")
	if forts != null:
		forts.lost(self)
	remove_from_group("residents")
	queue_free()
