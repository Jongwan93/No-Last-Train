class_name Friend
extends Resident
## 같이 다니는 사람. 길에서 구하거나, 거점의 주민에게 같이 나가자고 해서 데려와요.
## 나를 따라오고, 가까이 온 좀비와 싸우고, 짐을 나눠 들고, 다친 나를 돌봐요. 배고프고 아프면 마음이 상해서 떠나기도 해요.

const WALK := 152.0
const RUN := 262.0
const NEAR := 74.0
const FULL := 100.0
const GIFTS := {
	"fighter": "싸움에 익숙하다", "nurse": "사람을 돌볼 줄 안다", "porter": "짐을 잘 진다", "scout": "눈과 귀가 밝다",
}

var player: Player
var company: Company
var who := ""
var gift := "fighter"
var bond := 30.0                  # 정이 든 정도 0 ~ 100
var stay := false                 # 여기서 기다리라고 했는지
var wild := false                 # 아직 같이 다니기로 하지 않은 사람
var nerve: Wary = null
var fed := true                   # 오늘 먹었는지
var weapon := ""                  # 준 근접 무기
var grip := 0                     # 그 무기에 남은 내구도
var cargo := {}
var wear := {}
var inside := false               # 내 차에 탔거나 다른 층에 있어서 안 보임
var _speak := 14.0
var _care := 0.0
var _late := 0.0
var _seen_floor := 0
var _scared := false
var _late_t := 0.0                # 차를 두고 못 타고 있은 시간


func _ready() -> void:
	health = FULL
	add_to_group("residents")
	_home = position
	_waypoint = position
	look = Vector2(0, 1)


func resident_name() -> String:
	return who


func _process(delta: float) -> void:
	moving = false
	stab_t = maxf(0.0, stab_t - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	health = minf(FULL, health + (0.35 if fed else 0.05) * delta * world.rush)
	if player.dead:
		return
	_follow_inside(delta)
	if inside or player.boarding.busy(self):
		return
	_cool -= delta
	_talk(delta)
	if wild:
		# 아직 혼자예요. 숨어서 기다리고, 들키면 달아나요 (wary.gd)
		if nerve == null:
			nerve = Wary.new(self)
		nerve.live(delta, Vector2.INF, WALK)
		return
	if nerve != null:
		nerve = null
		remove_meta("hush")
	_look_after(delta)
	var far := position.distance_to(player.position)
	_scared = health < 28.0
	# 내가 숨어 지나가는 중이면 먼저 덤비지 않아요.
	var hush := player.vit.guts > 0.0 and player.vit.loud <= 0.0
	if not _scared and not hush and far < 420.0 and Experts.fire(self, delta):
		return
	if not _scared and far < 420.0 and _fight(delta, 60.0 if hush else (150.0 if gift == "fighter" else 115.0)):
		return
	if stay:
		if position.distance_to(_home) > 14.0:
			_step(delta, _home, WALK)
		return
	if far > NEAR:
		_step(delta, player.position, RUN if far > 190.0 or player.sprinting else WALK)


## 차에 태우고, 계단을 따라 오르내려요
func _follow_inside(delta: float) -> void:
	var car := player.vehicle
	var ride: bool = not wild and not stay and car != null and (car.stats()["cover"] or car.kind == "handcar")
	_late_t = _late_t + delta if ride and not inside else 0.0
	if ride and not inside and position.distance_to(player.position) < 260.0:
		# 차 옆까지 와서 제 문으로 타요. 차가 떠나거나 길이 막혔으면 얼른 올라타요
		if absf(car.speed) > Boarding.ROLL or _late_t > 3.0:
			_hide(true)
		elif car.gap_to(position) < 96.0:
			player.boarding.enter(self, car, position)
			_hide(true)
	elif inside and (car == null or not ride):
		_hide(false)
		var out := player.boarding.leave(self, player.left_car) if car == null and player.level == 0 else Vector2.INF
		position = out if out.is_finite() else _beside()
		_waypoint = position
	if inside:
		position = player.position
		return
	var fl := world.floors.now
	if fl != _seen_floor:
		_late += delta
		if _late > 1.1:
			_late = 0.0
			_seen_floor = fl
			if not wild and not stay and position.distance_to(player.position) < 420.0 and player.level == 0:
				position = _beside()
				_waypoint = position


func _hide(on: bool) -> void:
	inside = on
	visible = not on
	if on:
		remove_from_group("residents")
	else:
		add_to_group("residents")


func _beside() -> Vector2:
	var c := world.cell_of(player.position)
	for r in range(1, 4):
		for d: Vector2i in [Vector2i(-r, 0), Vector2i(r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			if world.walkable(c + d, 0) and world.reach_clear(player.position, world.center_of(c + d)):
				return world.center_of(c + d)
	return player.position


func _fight(delta: float, reach: float) -> bool:
	var foe: Node2D = null
	var best := reach
	for group in ["zombies", "raiders"]:
		for z: Node2D in get_tree().get_nodes_in_group(group):
			if z.get("level") != 0:
				continue
			var d := z.position.distance_to(position)
			# 나를 덮친 놈은 조금 멀어도 달려와서 떼어 내요.
			if z is Zombie and z.state == Zombie.State.CHASE and z.position.distance_to(player.position) < 60.0 and not wild:
				d *= 0.4
			if d < best and world.sight_clear(position, z.position):
				best = d
				foe = z
	if foe == null:
		return false
	var dist := position.distance_to(foe.position)
	if dist > 38.0:
		_step(delta, foe.position, WALK * 1.15)
	else:
		_face(foe.position - position)
	if dist <= 46.0 and _cool <= 0.0:
		_cool = 0.95
		stab_t = 0.25
		var hit: float = Gear.WEAPONS[weapon]["damage"] if weapon != "" else 22.0
		Sfx.play("hit", position, -4.0)
		world.make_noise(position, 90.0)
		foe.hurt(hit * (1.35 if gift == "fighter" else 0.9) * Experts.power(who), position, false)
	return true


func _step(delta: float, goal: Vector2, speed: float) -> void:
	_repath -= delta
	if _repath <= 0.0:
		_waypoint = world.next_step(position, goal)
		_repath = 0.25
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = 0.0
		return
	var step := WorldMap.steer(self, to, delta) * minf(speed * (0.6 if health < 28.0 else 1.0) * delta, to.length())
	var before := position
	if world.can_stand(position + Vector2(step.x, 0), RADIUS, 0):
		position.x += step.x
	if world.can_stand(position + Vector2(0, step.y), RADIUS, 0):
		position.y += step.y
	if position != before:
		Gait.step(self, position - before, delta)
	elif position.distance_to(player.position) > 900.0 and not stay:
		position = _beside() if world.zone_of(world.cell_of(player.position)) < 0 else position


## 피가 나거나 상처가 곪으면 내 붕대와 약으로 돌봐 줘요
func _look_after(delta: float) -> void:
	_care -= delta
	if _care > 0.0 or position.distance_to(player.position) > 110.0:
		return
	_care = 3.0
	if gift != "nurse":
		return
	if player.bleeding() > 0.0 and player.bandages > 0:
		var worst := ""
		for id: String in player.wounds:
			if not player.wounds[id]["band"] and player.wounds[id]["bleed"] > 0.0 and (worst == "" or player.wounds[id]["bleed"] > player.wounds[worst]["bleed"]):
				worst = id
		if worst != "":
			player.wounds[worst]["band"] = true
			player.bandages -= 1
			say(["가만히 있어 봐요. 됐어요", "피부터 막을게요"][randi() % 2])
	elif player.vit.festering() and player.stuff.get("disinfect", 0) > 0:
		player.vit.clean("")
		say("이거 덧나요. 좀 따가울 거예요")


func say(text: String) -> void:
	player.message.emit("%s: %s" % [who, text])


func _talk(delta: float) -> void:
	_speak -= delta
	if _speak > 0.0:
		return
	_speak = randf_range(38.0, 90.0)
	if position.distance_to(player.position) > 340.0:
		return
	if wild:
		if nerve != null and not nerve.near.is_empty():
			_speak = 3.0              # 저들이 들을까 봐 숨을 죽여요
			return
		say(["저기요! 여기요…", "좀비 아니죠? 말 좀 해 봐요", "가지 마세요…"][randi() % 3])
		_speak = 16.0
		return
	if health < 35.0:
		say("잠깐만요… 숨 좀 고를게요")
	elif not fed:
		say(["배가 고파서 어지러워요", "뭐라도 먹을 거 없어요?"][randi() % 2])
	elif gift == "scout" and _spot():
		_speak = 20.0
	elif randf() < 0.4:
		var lines: Array = ["원래 이 시간이면 퇴근길이었는데.", "조용하니까 더 무섭네요.", "여기 와 본 적 있어요. 그땐 사람이 많았죠."]
		if world.rain > 0.2 and not player.sheltered():
			lines = ["비 좀 피하면 안 돼요?", "빗소리 때문에 아무것도 안 들려요."]
		elif world.darkness > 0.6:
			lines = ["밤에는 어디 들어가 있는 게 좋겠어요.", "불 좀 꺼요. 다 보이겠어요."]
		elif player.vit.gloom > 60.0:
			lines = ["얼굴이 안 좋아요. 좀 쉬어요.", "우리, 여기까지 왔잖아요."]
		elif bond > 70.0:
			lines = ["당신 아니었으면 벌써 죽었을 거예요.", "이 일이 다 끝나면 뭐 하고 싶어요?"]
		say(lines[randi() % lines.size()])
		player.vit.cheer(2.0)


## 눈 밝은 사람은 다가오는 것을 먼저 알아채요
func _spot() -> bool:
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var to := z.position - player.position
		if to.length() < 620.0 and to.length() > 200.0 and z.state != Zombie.State.WANDER:
			var turn := posmod(roundi(Vector2(to.x - to.y, (to.x + to.y) * 0.5).angle() / (PI / 2.0)), 4)
			say("쉿. %s에서 와요" % ["오른쪽", "아래쪽", "왼쪽", "위쪽"][turn])
			return true
	return false


func hurt(amount: float) -> void:
	health -= amount * (0.7 if wild else 1.0)
	hurt_flash = 0.2
	Sfx.play("hurt", position, -4.0)
	get_tree().call_group("fx_view", "burst", position, 0.0, Color("c0392b"), 6)
	if health > 0.0:
		return
	get_tree().call_group("fx_view", "corpse", position, look, "person")
	if not cargo.is_empty():
		var pile := cargo.duplicate()
		for k: String in wear:
			pile[k if k.begins_with("born:") else "wear:" + k.trim_prefix("w:")] = wear[k]
		world.drop_loot(world.cell_of(position), 0, pile)
	if not wild:
		company.main.bonds.died(who)
		player.message.emit("%s 쓰러졌다" % Items.ko(who, "이가"))
		player.vit.cheer(-30.0)
	company.gone(self)
	queue_free()


# ---- 짐칸 창이 그대로 쓰는 것들 (player.gd의 짐칸)

func label() -> String:
	return who + "의 가방"


func trunk_cap() -> float:
	return 28.0 if gift == "porter" else 13.0


func cargo_weight() -> float:
	var total := 0.0
	for item: String in cargo:
		total += cargo[item] * Gear.weight_of(item)
	return total


func room_for(item: String) -> int:
	if Gear.is_single(item) and cargo.has(item):
		return 0
	return maxi(0, floori((trunk_cap() - cargo_weight()) / Gear.weight_of(item) + 0.001))


func add_cargo(item: String, n: int) -> void:
	cargo[item] = int(cargo.get(item, 0)) + n
	if cargo[item] <= 0:
		cargo.erase(item)
		wear.erase(item)


func near() -> bool:
	return not inside and position.distance_to(player.position) < 120.0


## 쥐여 준 무기를 돌려받아요
func give_back() -> void:
	if weapon != "" and not player.weapons.has(weapon):
		player.add_item("w:" + weapon, 1)
		player.weapons[weapon] = maxi(1, grip)
	weapon = ""


func to_save() -> Dictionary:
	return {"who": who, "gift": gift, "bond": bond, "stay": stay, "wild": wild, "fed": fed, "weapon": weapon, "grip": grip, "cargo": cargo, "wear": wear,
		"x": position.x, "y": position.y, "hp": health}


func from_save(d: Dictionary) -> void:
	who = String(d["who"])
	gift = String(d["gift"])
	bond = float(d["bond"])
	stay = bool(d["stay"])
	wild = bool(d["wild"])
	fed = bool(d["fed"])
	weapon = String(d["weapon"])
	grip = int(d.get("grip", 0))
	health = float(d.get("hp", FULL))
	cargo = Sector._items(d["cargo"])
	wear = Sector._items(d["wear"])
	position = Vector2(float(d["x"]), float(d["y"]))
	_home = position
	_waypoint = position
