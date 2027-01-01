class_name People
extends Node
## 요새 밖에서 만나는 사람들.
##   떠도는 사람: 길에서 마주쳐요. 바꾸자는 사람, 도와 달라는 사람, 속이는 사람, 겁먹은 사람, 총부터 꺼내는 사람, 저들을 잡으러 다니는 사냥꾼.
##     저마다 나를 찾아온 까닭대로 움직이고, 사냥꾼 말고는 저들을 피해 숨어 다녀요 (wary.gd)
##   갇힌 사람: 동네 건물 안에서 창문을 두드려요. 너무 늦으면 두드리는 소리가 멎어요
##   둘이 다니는 아이들: 겁이 많아서 숨어요. 무기를 넣고 기다리면 나와요. 가까운 요새까지 데려다줄 수 있어요
##   약탈자 소굴: 늘 그 자리에 있어요. 빼앗긴 물건과 붙잡힌 사람이 있어요
## 믿어도 되는 사람인지는 말하지 않는 것(눈, 신발, 손)으로 짐작해요.

const GAP := [300.0, 760.0]       # 다음 사람을 만나기까지 (초)
const STAY := 70.0                # 말을 붙이고 기다려 주는 시간
const TRAPPED := 8                # 동네 구역 100곳 가운데 몇 곳에 갇힌 사람이 있는지
const LAIR_REST := 9              # 비운 소굴에 다시 누가 들어오기까지 (날)

## 겉모습의 단서. 믿을 만한 사람과 속이는 사람이 섞여 있어요
const HONEST: Array[String] = ["손톱 밑이 까맣고 신발이 다 해졌다", "가방이 홀쭉하다. 며칠 굶은 얼굴이다", "말하면서 내 눈을 똑바로 본다", "손을 펴서 빈손인 걸 보여 준다"]
const FALSE: Array[String] = ["신발이 새것이다", "내 눈은 안 보고 내 가방만 본다", "말끝마다 뒤쪽을 힐끔거린다", "굶었다면서 볼이 통통하다"]

const SWAPS := [["water", 2, "food", 3], ["bandage", 2, "can", 3], ["ammo:9mm", 14, "can", 3], ["battery", 2, "water", 2], ["painkiller", 2, "bandage", 1], ["disinfect", 1, "food", 4],
	["pick", 3, "can", 1], ["fuel", 1, "can", 4], ["ammo:shell", 6, "bandage", 2], ["journal", 1, "food", 2], ["harmonica", 1, "ramen", 2], ["scrap", 5, "food", 3], ["tape_c", 1, "candle", 1], ["part", 1, "can", 3]]
const NEEDS := [["food", 2, "이틀을 굶었어요. 뭐라도 좀 있어요?"], ["water", 1, "물이요… 물 좀 있어요?"], ["bandage", 1, "피가 안 멎어요. 붕대 하나만요."], ["painkiller", 1, "이가 아파서 미치겠어요. 약 없어요?"]]

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var forts: Forts
var auto := true
var lairs := {}                   # 구역 → {"left", "held": [이름], "stash": {}, "cleared": 날}
var saved := {}                   # 갇힌 사람을 만난 구역 → true
var heard := {}                   # 라디오로 들은 갇힌 사람: 구역 → {"known"}
var crowd := {}                   # 문밖에 좀비를 이미 놓은 구역 → true
var loading := false              # 불러오는 중 (지도가 먼저 올라오고 내 기억은 나중에 와요)
var tips: Array = []              # 들은 자리 {"x", "y", "good", "day", "done"}
var sought: Array = []            # 벽보에서 본 이름
var found: Array = []             # 그 가운데 만난 이름
var _next := 240.0
var _tick := 0.0
var _knock := 0.0
var _gang := {}                   # 구역 → [Raider] 지금 나와 있는 소굴 사람들


func _ready() -> void:
	add_to_group("people")
	world.sector_loaded.connect(arrive)
	world.sector_unloaded.connect(leave)


func folk() -> Array:
	return get_tree().get_nodes_in_group("survivors").filter(func(s: Survivor) -> bool: return s.fort.x < 0 and not s.is_queued_for_deletion())


func _make(at: Vector2, duty: String, who := "", kid := 0) -> Survivor:
	var s := Survivor.new()
	s.kid = kid
	s.world = world
	s.player = player
	s.bed = Vector2i(-1, -1)
	s.duty = duty
	s.who = who if who != "" else world.random_name()
	s.coat = [Color("6a5a4a"), Color("4a5a6a"), Color("7a4a3a"), Color("5a5a62"), Color("4f6a5a")][absi(s.who.hash()) % 5]
	s.position = at
	main.residents.add_child(s)
	return s


# ---------------------------------------------------------------- 흐름

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := 0.25 - _tick
	_tick = 0.25
	if auto and Era.traced() and not player.dead and not player.asleep:
		_next -= dt
		if _next <= 0.0:
			_next = randf_range(GAP[0], GAP[1])
			if player.level == 0 and not player.away and (player.vehicle == null or absf(player.vehicle.speed) < 200.0) and world.floors.now == 0:
				# 막아 둔 데 숨어 있으면 문 앞까지 찾아와요 (visits.gd)
				if not main.visits.hideout():
					meet("")
				elif not main.visits.come():
					_next = randf_range(60.0, 150.0)
	for s: Survivor in folk():
		match s.duty:
			"roam": _roam(s, dt)
			"trapped": _tap(s)
	_knock -= dt
	for key: Vector2i in _gang.keys():
		_check_lair(key)
	for t: Dictionary in tips:
		if not t["done"]:
			var at := Vector2(t["x"], t["y"])
			if at.distance_to(player.position) < 1500.0 and world.is_loaded(world.sector_key(world.cell_of(at))):
				t["done"] = true
				_stage_tip(at, t["good"])


## 아침마다: 비운 소굴에 다시 사람이 들고, 소굴 둘레의 요새는 시달려요
func on_day(day: int) -> void:
	tips = tips.filter(func(t: Dictionary) -> bool: return day - int(t["day"]) < 6)
	if not auto:
		return
	for key: Vector2i in lairs:
		var l: Dictionary = lairs[key]
		if int(l["cleared"]) > 0 and day - int(l["cleared"]) >= LAIR_REST and not _gang.has(key) and randf() < 0.35:
			lairs.erase(key)
			of(key)
			break
	for f: Vector2i in forts.state:
		if forts.state[f]["met"] and forts.alive(f) and _lair_near(f, 9) != Vector2i(-1, -1):
			forts.state[f]["power"] -= 1.5


# ---------------------------------------------------------------- 떠도는 사람

## 길에서 누굴 만나요. kind를 비우면 아무나
func meet(kind: String, at := Vector2.INF) -> Survivor:
	var far := not at.is_finite()
	if far:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var cell: Vector2i = main._cell_around_player(rng, main.view_reach() * 0.75, main.view_reach())
		if cell.x < 0:
			return null
		at = world.center_of(cell)
	if kind == "":
		kind = ["trade", "trade", "trade", "need", "need", "tip", "tip", "lie", "shy", "shy", "rob", "hurt", "kids", "cull"][randi() % 14]
		if kind in ["trade", "shy"] and randf() < 0.3 and _crowd(1000.0) >= 9:
			kind = "cull"                  # 놈들이 많은 데는 사냥꾼이 찾아와요
	if kind == "hurt":
		var f: Friend = main.company.meet(at)
		f.health = 30.0
		return null
	if kind == "kids":
		return _siblings(at)
	var s := _make(at, "roam")
	s.bag = true
	s.hold = {"rob": "w_pistol", "trade": "w_club", "shy": ""}.get(kind, "w_pipe" if randi() % 2 == 0 else "")
	s.gun = kind == "rob"
	if kind == "cull":
		_arm(s)
	s.mind = {"kind": kind, "wait": STAY, "said": false, "still": 0.0, "clue": randi(), "leave": false,
		"swaps": [SWAPS[randi() % SWAPS.size()], SWAPS[randi() % SWAPS.size()]], "need": NEEDS[randi() % NEEDS.size()], "name": false}
	# 벽보에서 본 사람일 때도 있어요
	var left := sought.filter(func(n: String) -> bool: return not found.has(n))
	if kind in ["trade", "need", "tip", "shy"] and not left.is_empty() and randf() < 0.4:
		s.who = left[randi() % left.size()]
		s.mind["name"] = true
	s.go = player.position + Vector2.from_angle(randf() * TAU) * 160.0
	s.pace = 120.0
	s.nerve = Wary.new(s)
	if far and kind in ["trade", "need", "tip", "shy"] and randf() < 0.75:
		s.nerve.find_chores(s.go)      # 오는 길에 이것저것 뒤져요
	return s


## 저들을 잡으러 다니는 사람의 차림
func _arm(s: Survivor) -> void:
	s.gun = true
	s.hold = ["w_ar", "w_shotgun", "w_rifle"][randi() % 3]
	s.vest = true
	s.helmet = true
	s.coat = [Color("4b5340"), Color("3c4048"), Color("5a5140")][randi() % 3]
	s.hp = Wary.HUNTER_HP
	s.health = s.hp


func _crowd(reach: float) -> int:
	return get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.level == 0 and z.position.distance_to(player.position) < reach).size()


## 큰아이와 동생. 큰아이만 말을 해요
func _siblings(at: Vector2, alone := false) -> Survivor:
	var s := _make(at, "roam", "", 1 + randi() % 2)
	s.tall = 1.02
	s.mind = {"kind": "kids", "wait": STAY * 2.0, "said": false, "still": 0.0, "leave": false, "name": false, "fed": false}
	s.go = Vector2.INF
	if alone:
		s.mind["alone"] = true
	else:
		_little(s)
	return s


func _little(big: Survivor, who := "") -> Survivor:
	var t := _make(world._free_spot(big.position), "roam", who, 1 + randi() % 2)
	t.tall = 0.84
	t.mind = {"kind": "sib", "big": big, "leave": false, "said": true, "wait": 0.0, "name": false}
	big.mind["sib"] = t
	return t


## 물린 아이가 쓰러졌어요. 그 자리에 한동안 누워 있다가 일어나요
func turned(s: Survivor) -> void:
	var m := s.mind
	var near := s.position.distance_to(player.position) < 700.0
	if near:
		player.message.emit("%s 넘어져서 일어나지 않는다" % Items.ko(s.who, "이가"))
	if m.get("follow", false) or m.has("big"):
		player.vit.feel("guilt", 34.0, "%s 내 뒤에 있었다. 뒤를 안 돌아봤다" % Items.ko(s.who, "이가"))
	elif near:
		player.vit.feel("guilt", 18.0, "%s 왜 못 막았는지 자꾸 생각한다" % Items.ko(s.who, "을를"))
	var sib: Variant = m.get("sib")
	if sib != null and is_instance_valid(sib):
		# 혼자 남은 아이는 그래도 따라와요
		sib.mind = m.duplicate()
		sib.mind.erase("sib")
		sib.mind["alone"] = true
	if m.has("big") and is_instance_valid(m["big"]):
		m["big"].mind.erase("sib")
		m["big"].mind["alone"] = true
	if s.fort.x >= 0:
		forts.bitten(s)
	lie_down(s)


func lie_down(s: Survivor) -> Zombie:
	var z: Zombie = main.make_zombie_at(s.position, "kid")
	z.rise = randf_range(11.0, 16.0)
	z.look = s.look
	z.set_meta("look", IsoView.dead_child(s.kid, s.coat, s.pants, absi(s.who.hash())))
	var key := world.sector_key(world.cell_of(s.position))
	z.set_meta("nest", key)
	if not main._nests.has(key):
		main._nests[key] = []
	s.queue_free()
	return z


## 동생은 큰아이 곁에 붙어 있어요
func _tag_along(s: Survivor) -> void:
	var big: Variant = s.mind["big"]
	if not is_instance_valid(big) or big.is_queued_for_deletion():
		s.queue_free()
		return
	var car := player.vehicle
	var wait: float = s.mind.get("board", 0.0) + get_process_delta_time() if big.inside and not s.inside else 0.0
	s.mind["board"] = wait
	if big.inside and not s.inside and car != null:
		# 차까지 뛰어와서 타요
		if car.gap_to(s.position) < 100.0 or absf(car.speed) > Boarding.ROLL or wait > 3.0:
			_get_in(s)
		else:
			s.go = car.position
			s.pace = 235.0
			return
	elif s.inside and not big.inside:
		_get_out(s)
	s.go = big.position if big.position.distance_to(s.position) > 44.0 else Vector2.INF
	s.pace = 235.0 if big.position.distance_to(s.position) > 130.0 else maxf(big.pace, 90.0)


func _kids(s: Survivor, dt: float) -> void:
	var m: Dictionary = s.mind
	var d := s.position.distance_to(player.position)
	if m.get("follow", false):
		_escort(s, d)
		return
	var calm := player.equipped == "fists" and not player.aiming and not player.sprinting
	if d < 420.0 and not m["said"]:
		m["said"] = true
		player.message.emit("누가 작은 목소리로 \"숨어\" 하고 말했다")
	if d < 330.0 and not m.get("near", false):
		m["still"] = float(m["still"]) + dt if calm and not player.moving else 0.0
		if m["still"] > 3.5:
			m["near"] = true
			s.say(["…물린 사람 아니죠? 동생이 배고파해요.", "쏘지 마세요. 우리 둘뿐이에요.", "선생님 심부름 아니에요. 진짜 우리 둘이에요."][randi() % 3] if randi() % 3 > 0 else "쏘지 마세요. 우리 둘뿐이에요.")
		elif not calm and d < 260.0:
			s.go = s.position + (s.position - player.position).normalized() * 260.0
			s.pace = 175.0
			return
	s.go = player.position if m.get("near", false) and d > 78.0 else Vector2.INF
	s.pace = 80.0
	s.look = _toward(s, player.position)
	m["wait"] -= dt
	if m["wait"] <= 0.0:
		send_off(s, 95.0)


func _get_in(s: Survivor) -> void:
	if player.vehicle != null and player.vehicle.gap_to(s.position) < 110.0:
		player.boarding.enter(s, player.vehicle, s.position)
	s.inside = true
	s.visible = false


func _get_out(s: Survivor) -> void:
	s.inside = false
	s.visible = true
	var out := player.boarding.leave(s, player.left_car) if player.vehicle == null and player.level == 0 else Vector2.INF
	s.position = out if out.is_finite() else world._free_spot(player.position)


## 나를 따라와요. 차에 타면 같이 타요
func keep_up(s: Survivor, d: float) -> void:
	var car := player.vehicle
	var ride: bool = car != null and car.stats()["cover"]
	var wait: float = s.mind.get("board", 0.0) + get_process_delta_time() if ride and not s.inside else 0.0
	s.mind["board"] = wait
	if ride and not s.inside and d < 280.0 and (car.gap_to(s.position) < 100.0 or absf(car.speed) > Boarding.ROLL or wait > 3.0):
		_get_in(s)
	elif s.inside and not ride:
		_get_out(s)
		if is_instance_valid(s.mind.get("sib")) and s.mind["sib"].inside:
			_get_out(s.mind["sib"])
	s.go = player.position if d > 74.0 else Vector2.INF
	s.pace = 245.0 if d > 230.0 or player.sprinting else (130.0 if d > 120.0 else 90.0)


## 요새까지 데려다주는 길
func _escort(s: Survivor, d: float) -> void:
	keep_up(s, d)
	if d > 1900.0 and not s.inside:
		s.mind["follow"] = false
		s.mind["wait"] = 200.0
		player.message.emit("뒤가 조용하다. 아이들이 안 따라오고 있다")
		return
	for k: Vector2i in forts.here:
		if s.inside or not forts.alive(k) or forts.gate_at(k).distance_to(s.position) > 300.0 or player.position.distance_to(s.position) > 400.0:
			continue
		var alone: bool = s.mind.get("alone", false)
		forts.take_in(k, 1 if alone else 2)
		forts.like(k, 22.0, true)
		forts.here[k]["say"] = 0.0
		forts._hush(k, "애들이잖아… 문 열어요, 얼른! 거기 당신도 고마워요" if forts.mood(k) < 4 else "세상에, 어디서 데려왔어요? 이리 와, 얘들아", 6.0)
		player.vit.cheer(14.0)
		player.vit.feel("proud", 26.0, "아이 둘을 문 안까지 데려다줬다. 끝까지 손을 흔들었다" if not alone else "혼자 남은 아이를 문 안까지 데려다줬다. 뒤를 돌아보지 않았다")
		player.gain_tree_xp("trade", 12.0)
		s.queue_free()
		return


func _roam(s: Survivor, dt: float) -> void:
	var m: Dictionary = s.mind
	if m["kind"] == "sib":
		_tag_along(s)
		return
	var d := s.position.distance_to(player.position)
	if m["leave"]:
		if d > main.view_reach():
			s.queue_free()
		return
	if d > 2600.0:
		s.queue_free()
		return
	if player.dead or player.vehicle != null and d > 200.0 and not m.get("follow", false):
		return
	if s.nerve != null and s.nerve.busy() and m.has("wait"):
		m["wait"] += dt             # 저들을 피하느라 말할 겨를이 없어요
	var kind: String = m["kind"]
	if kind == "case" and main.choices.moves(s, dt) or main.visits.moves(s):
		return
	if kind == "kids":
		_kids(s, dt)
		return
	if kind == "guide":
		_lead(s, d, dt)
		return
	if kind == "hunt":
		_hunt(s, d, dt)
		return
	if kind == "shy":
		# 다가가면 달아나고, 무기를 넣고 가만히 있으면 제 발로 와요
		if d < 360.0:
			var calm := not player.moving and player.equipped == "fists" and not player.aiming
			m["still"] = m["still"] + dt if calm else 0.0
			if m["still"] > 5.0:
				m["kind"] = "trade"
				s.say("…해치려는 건 아니죠? 미안해요. 요즘은 아무도 못 믿어서요")
				s.go = player.position + (s.position - player.position).normalized() * 60.0
			elif d < 230.0 and not calm:
				if not m["said"]:
					m["said"] = true
					s.say(["오지 마요! 가진 거 없어요!", "제발요… 그냥 갈게요!"][randi() % 2])
				send_off(s, 215.0)
			else:
				s.go = Vector2.INF
				s.look = _toward(s, player.position)
		return
	if d < 190.0:
		s.go = Vector2.INF
		s.look = _toward(s, player.position)
		if not m["said"]:
			m["said"] = true
			_greet(s)
	elif not m["said"]:
		s.go = player.position          # 나를 보고 다가와요
		if d < 700.0 and not world.sight_clear(s.position, player.position):
			m["wait"] -= dt * 0.5
	if m["said"] or d < 700.0:
		m["wait"] -= dt
	if kind == "rob" and m["said"]:
		s.aim = true
		if d > 330.0 or m["wait"] < STAY - 26.0:
			turn_on(s)
		return
	if m["wait"] <= 0.0:
		send_off(s, Survivor.WALK)


## 같이 사냥해요. 가까운 놈들부터 찾아가고, 다 잡으면 얻은 것을 나눠요
func _hunt(s: Survivor, d: float, dt: float) -> void:
	var m: Dictionary = s.mind
	m["left"] = float(m.get("left", 260.0)) - dt
	var goal := Vector2.INF
	var best := 1300.0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.level == 0 and z.position.distance_to(s.position) < best:
			best = z.position.distance_to(s.position)
			goal = z.position
	if d > 1500.0:
		send_off(s, Survivor.WALK)
		return
	if s.nerve.kills >= Wary.JOB or m["left"] <= 0.0 or goal == Vector2.INF:
		if d > 200.0:
			s.go = player.position
			s.pace = 150.0
			return
		s.go = Vector2.INF
		var share: int = s.nerve.kills
		if share > 0:
			player.add_item("ammo:9mm", 4 + share * 2)
			player.add_item("ammo:shell", 2 + share / 2)
			player.add_item("can", 1 + share / 4)
			s.say("%d마리. 오늘은 이만하면 됐다. 자, 네 몫이다" % share)
			player.gain_tree_xp("gun", 4.0 + share)
			player.vit.cheer(6.0)
		else:
			s.say("조용하네. 이 골목은 깨끗하다. 나는 다음 골목으로 간다")
		m["kind"] = "done"
		m["wait"] = 30.0
		return
	# 너무 앞서가지 않아요
	s.go = goal if d < 420.0 else player.position
	s.pace = 118.0 if d < 300.0 else 160.0


## 앞장서서 말하던 곳까지 데려가요. 뒤처지면 멈춰서 기다리고, 차에 타면 같이 타요.
## 거짓말이었으면 가다가 털어놓기도 하고(mind["nerve"]), 아니면 다 와서 가면을 벗어요
func _lead(s: Survivor, d: float, dt: float) -> void:
	var m: Dictionary = s.mind
	var tip: Dictionary = m["tip"]
	var at := Vector2(tip["x"], tip["y"])
	var left := s.position.distance_to(at)
	var ride: bool = player.vehicle != null and player.vehicle.stats()["cover"]
	if s.inside or ride and d < 280.0:
		keep_up(s, d)
	elif d > 240.0:
		s.go = Vector2.INF
		s.look = _toward(s, player.position)
		m["lost"] = float(m.get("lost", 0.0)) + dt
		if d > 1500.0 or m["lost"] > 150.0:
			s.say("됐어요. 혼자 갈게요")
			send_off(s, Survivor.WALK * 1.3)
		return
	else:
		s.go = at
		s.pace = 150.0 if player.sprinting or d < 80.0 else 118.0
	m["lost"] = 0.0
	m["chat"] = float(m.get("chat", 14.0)) - dt
	if m["chat"] <= 0.0 and left > 300.0 and not s.inside:
		m["chat"] = randf_range(16.0, 28.0)
		s.say(["거의 다 왔어요", "이쪽이에요. 큰길 말고요", "혼자 다닐 때보다는 덜 무섭네요", "소리 내지 마요. 저 건물에 몇 있어요", "다리 아프면 말해요. 저도 아프거든요"][randi() % 5] if tip["good"] else ["…다 왔어요. 아마도요", "총은 넣어 두는 게 좋지 않아요?", "혼자 온 거 맞죠? 확실하죠?", "뒤는 안 봐도 돼요. 앞만 봐요"][randi() % 4])
	if not tip["good"] and m["nerve"] and left < 900.0:
		tips.erase(tip)
		s.say("…가지 마요. 거기 사람들이 기다려요. 데려오라고 했어요. 미안해요")
		player.message.emit("%s 걸음을 멈추고 고개를 떨군다" % Items.ko(s.who, "이가"))
		player.vit.cheer(3.0)
		send_off(s, 170.0)
	elif left < 110.0:
		if s.inside:
			return                         # 차에서 내려야 이야기를 해요
		if tip["good"]:
			s.say("여기예요. 반은 가져가요. 둘이 들면 되는 걸 석 달을 못 들었네")
			player.vit.cheer(9.0)
			main.visits.known.append(s.who)
			m["kind"] = "done"
			m["wait"] = 45.0
		elif randf() < 0.6:
			turn_on(s)
		else:
			s.say("왔어요! 데려왔다고요! 이제 내 동생 돌려줘요!")
			send_off(s, 215.0)


func _greet(s: Survivor) -> void:
	var line := ""
	match s.mind["kind"]:
		"case": line = s.mind["hello"]
		"trade": line = ["사람 맞죠? 바꿀 거 있어요?", "쏘지 마요. 그냥 지나가는 사람이에요. 물건 좀 볼래요?"][randi() % 2]
		"need": line = s.mind["need"][2]
		"tip", "lie": line = ["저기요! 혼자예요? 좋은 데를 아는데…", "잠깐만요. 할 이야기가 있어요."][randi() % 2]
		"rob": line = "움직이지 마. 가방 내려놔."
		"cull": line = ["거기, 안 물렸지? 이 골목 놈들을 치우는 중이다", "뒤로 물러서 있어. 총소리에 더 몰려온다", "사람이네. 쏠 뻔했다. 혼자 다니나?"][randi() % 3]
	s.say(line)
	if s.mind["kind"] == "rob":
		Sfx.play("reload", s.position)


func _toward(s: Survivor, at: Vector2) -> Vector2:
	var v := at - s.position
	return Vector2(v.x - v.y, v.x + v.y)


## 제 갈 길로 보내요
func send_off(s: Survivor, pace: float) -> void:
	s.mind["leave"] = true
	s.aim = false
	s.pace = pace
	s.go = s.position + (s.position - player.position).normalized().rotated(randf_range(-0.6, 0.6)) * 2400.0


## 가면을 벗어요: 약탈자가 돼요
func turn_on(s: Survivor) -> void:
	s.say("그러게 말로 할 때 내놨어야지!")
	var r := Raider.new()
	r.world = world
	r.player = player
	r.camp = s.position
	r.position = s.position
	r.weapon = "gun"
	r.set_meta("lair", true)
	main.raiders.add_child(r)
	r._angry = 20.0
	s.queue_free()


## 벽보를 읽으면 그 이름을 기억해요 (main.gd)
func read(text: String) -> void:
	if not text.begins_with("찾습니다"):
		return
	var who := text.split("\n")[2].split(",")[0]
	if not sought.has(who):
		sought.append(who)


## 들은 자리를 지도에 적어요
func add_tip(good: bool) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cell: Vector2i = main._cell_around_player(rng, 1500.0, 2450.0)
	if cell.x < 0:
		return false
	var at := world.center_of(cell)
	tips.append({"x": at.x, "y": at.y, "good": good, "day": cycle.day, "done": false})
	return true


func _stage_tip(at: Vector2, good: bool) -> void:
	var c := world.cell_of(at)
	world.put_thing(c + Vector2i(1, 0), {"id": "table", "rot": 0})
	world.put_thing(c + Vector2i(2, 0), {"id": "heap_cart", "rot": 0})
	if good:
		main.events._loot(at, {"can": 3 + randi() % 4, "water": 2, "bandage": 2, "ammo:9mm": 10, ["battery", "disinfect", "part", "fuel"][randi() % 4]: 1})
	else:
		main.events._loot(at, {"can": 1})
		main.events._men(at, 3, 0.5, 90.0)


# ---------------------------------------------------------------- 갇힌 사람

func trapped_in(key: Vector2i) -> bool:
	if world.plan == null or not Era.traced() or saved.has(key) or world.plan.sites.has(key) or world.plan.kind_at(key) == Region.WILD or world.plan.ash_at(key) > 0:
		return false
	return absi(hash([key.x, key.y, world.seed, "trapped"])) % 100 < TRAPPED and key != world.sector_key(world.start_cell)


## 이 둘레에서 무전으로 도와 달라는 구역들, 가까운 것부터 셋. 말하던 사람이 아직 살아 있는지는 가 봐야 알아요
func calls(here: Vector2i) -> Array:
	var out := []
	for d in range(1, 8):
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				var k := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == d and world.plan.has(k) and trapped_in(k):
					out.append(k)
					if out.size() >= 3:
						return out
	return out


func heard_of(key: Vector2i) -> Dictionary:
	if not heard.has(key):
		heard[key] = {"known": false}
	return heard[key]


## 언제까지 버티는지
func last_day(key: Vector2i) -> int:
	return 5 + absi(hash([key.x, key.y, world.seed, "until"])) % 22


## 창문 안쪽의 자리 [안쪽 칸, 창문 칸]
func _window_seat(key: Vector2i) -> Array:
	var s: Sector = world._sectors[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key.x, key.y, "seat"])
	var spots := []
	for b in s.buildings:
		if int(b["roof"]) > 6 or b["type"] in ["warehouse", "hangar", "factory"]:
			continue
		var r := Buildings.rect_of(b)
		for x in range(r.position.x + 1, r.end.x - 1):
			var c := Vector2i(x, r.end.y - 1)
			if world.tile_at(c) == "f" and world.barred(c, Vector2i.DOWN) and world.is_open(c + Vector2i(0, 1)):
				spots.append([c, c + Vector2i(0, 1)])
		for y in range(r.position.y + 1, r.end.y - 1):
			var c := Vector2i(r.end.x - 1, y)
			if world.tile_at(c) == "f" and world.barred(c, Vector2i.RIGHT) and world.is_open(c + Vector2i(1, 0)):
				spots.append([c, c + Vector2i(1, 0)])
	return spots[rng.randi_range(0, spots.size() - 1)] if not spots.is_empty() else []


func _tap(s: Survivor) -> void:
	var d := s.position.distance_to(player.position)
	if _knock > 0.0 or d > 950.0 or d < 80.0 or s.mind.get("open", false):
		return
	_knock = randf_range(4.0, 8.0)
	s.stab_t = 0.25
	for i in 3:
		get_tree().create_timer(i * 0.24).timeout.connect(func() -> void:
			if is_instance_valid(s):
				Sfx.play_toward("bash", s.position, -10.0 - 14.0 * d / 950.0, 1.7))
	world.make_noise(s.position, 170.0)
	if not s.mind.get("heard", false):
		s.mind["heard"] = true
		player.message.emit("어디선가 유리창을 두드리는 소리가 난다. 세 번씩, 끊어서")


# ---------------------------------------------------------------- 약탈자 소굴

func of(key: Vector2i) -> Dictionary:
	if not lairs.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = hash([key.x, key.y, world.seed, "lair", cycle.day / 10])
		var held := []
		for i in [0, 1, 1, 2][r.randi_range(0, 3)]:
			held.append(Traces.someone(r))
		lairs[key] = {"left": r.randi_range(4, 7), "held": held, "stash": {}, "cleared": 0}
	return lairs[key]


func is_lair(key: Vector2i) -> bool:
	return world.plan != null and Era.traced() and world.plan.sites.get(key, "") == "lair"


func _lair_near(key: Vector2i, reach: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var far := reach + 1
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var k := key + Vector2i(x, y)
			var d := maxi(absi(x), absi(y))
			if d < far and is_lair(k) and int(of(k)["cleared"]) == 0:
				far = d
				best = k
	return best


func arrive(key: Vector2i) -> void:
	if loading or world.plan == null or not Era.traced():
		return
	if is_lair(key) and not _gang.has(key):
		_open_lair(key)
	elif trapped_in(key):
		_open_room(key)


func leave(key: Vector2i) -> void:
	if _gang.has(key):
		_count(key)
		for r: Variant in _gang[key]:
			if is_instance_valid(r):
				r.queue_free()
		_gang.erase(key)
	for s: Survivor in folk():
		if s.duty in ["trapped", "captive"] and world.sector_key(world.cell_of(s.position)) == key:
			s.queue_free()


func _open_room(key: Vector2i) -> void:
	var seat := _window_seat(key)
	if seat.is_empty():
		return
	if cycle.day > last_day(key):
		# 너무 늦었어요
		saved[key] = true
		world.put_thing(seat[0], {"id": "note", "rot": 0, "text": "창틀 밑에 놓인 종이\n\n두드리면 누가 올 줄 알았다.\n손이 아파서 이제 못 하겠다.\n물은 어제 다 마셨다."})
		main.add_nest(key, seat[0] - (seat[1] - seat[0]), "walker")
		return
	var s := _make(world.center_of(seat[0]), "trapped")
	s.mind = {"key": key, "heard": false, "open": false}
	s.look = _toward(s, world.center_of(seat[1]))
	s.post = s.position
	if crowd.has(key):
		return
	crowd[key] = true
	var out: Vector2i = seat[1] + (seat[1] - seat[0])
	for i in 4:
		var c: Vector2i = out + [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 2), Vector2i(-1, 2)][i]
		if world.is_open(c):
			main.add_nest(key, c, "walker")
	if main.choices != null:
		main.choices.by_window(key, out)


func _open_lair(key: Vector2i) -> void:
	var p := Traces.lair_plan(world.plan, key)
	if world.thing_at(p["mid"]).get("id", "") != "barrel":
		return                    # 소굴이 생기기 전에 적어 둔 구역이에요
	var l := of(key)
	_gang[key] = []
	if not l["stash"].is_empty():
		world.drop_loot(p["stash"], 0, l["stash"])
		l["stash"] = {}
	var r := RandomNumberGenerator.new()
	r.randomize()
	var mid := world.center_of(p["mid"])
	for i in int(l["left"]):
		var one := Raider.new()
		one.world = world
		one.player = player
		one.camp = mid
		one.set_meta("lair", true)
		one.weapon = "gun" if i % 3 == 0 else ("blade" if i % 3 == 1 else "")
		one.position = mid
		for k in 20:
			var at := mid + Vector2.from_angle(r.randf() * TAU) * r.randf_range(50.0, 130.0)
			if world.can_stand(at, Raider.RADIUS, 0) and world.reach_clear(mid, at):
				one.position = at
				break
		if not world.can_stand(one.position, Raider.RADIUS, 0):
			one.position = world._free_spot(mid)
		main.raiders.add_child(one)
		_gang[key].append(one)
	for i in l["held"].size():
		if i < p["cages"].size() and world.thing_at(p["cages"][i]).get("id", "") == "cage":
			var s := _make(world.center_of(p["cages"][i]), "captive", l["held"][i])
			s.mind = {"key": key, "cage": p["cages"][i]}
			s.coat = Color("6a6054")
			s.post = s.position


func _count(key: Vector2i) -> void:
	_gang[key] = _gang[key].filter(func(r: Variant) -> bool: return is_instance_valid(r) and not r.is_queued_for_deletion())
	of(key)["left"] = _gang[key].size()


func _check_lair(key: Vector2i) -> void:
	var l := of(key)
	if int(l["cleared"]) > 0:
		return
	_count(key)
	if int(l["left"]) > 0:
		return
	l["cleared"] = maxi(1, cycle.day)
	player.message.emit("소굴이 조용해졌다" + ("" if l["held"].is_empty() else ". 누가 철창을 흔들고 있다"))
	# 시달리던 요새들이 소식을 들어요
	for f: Vector2i in forts.state:
		if forts.alive(f) and Traces._cheb(f, key) <= 12:
			forts.like(f, 14.0)
			forts.state[f]["power"] = minf(100.0, forts.state[f]["power"] + 8.0)


## 내 거점을 털어 달아난 놈은 가까운 소굴에 물건을 갖다 놔요 (raider.gd)
func hoard(items: Dictionary) -> void:
	if world.plan == null or not Era.traced():
		return
	var key := _lair_near(world.sector_key(world.cell_of(player.position)), 14)
	if key.x < 0:
		return
	var l := of(key)
	for id: String in items:
		if int(items[id]) > 0:
			l["stash"][id] = int(l["stash"].get(id, 0)) + int(items[id])


## 구한 사람을 어디로 보낼지. 가까운 요새가 있으면 거기로
func nearest_fort(kids := false) -> Vector2i:
	var here := world.sector_key(world.cell_of(player.position))
	var best := Vector2i(-1, -1)
	var far := 30.0
	for k: Vector2i in forts.all_keys():
		var d := Vector2(k - here).length()
		if kids and forts.plan_of(k)["kind"] in ["army", "post"]:
			continue
		if kids and forts.plan_of(k)["kind"] == "orphan":
			d *= 0.6                  # 되도록 아이들이 있는 데로
		if d < far and forts.alive(k):
			far = d
			best = k
	return best


# ---------------------------------------------------------------- 말 걸기

func touch() -> bool:
	var s := forts.near
	if s == null or not is_instance_valid(s) or s.fort.x >= 0 or s.mind.get("leave", false):
		return false
	if s.mind.get("kind", "") == "case":
		return main.choices.talk(s)
	if main.visits.talk(s):
		return true
	main.open_ask(RoamAsk.new(self, s) if s.duty == "roam" else CellAsk.new(self, s))
	return true


func marks() -> Array:
	var out := []
	for t: Dictionary in tips:
		out.append([Vector2(world.cell_of(Vector2(t["x"], t["y"]))), t.get("note", "들은 곳")])
	for key: Vector2i in heard:
		if heard[key]["known"] and trapped_in(key):
			out.append([Vector2(key * 64 + Vector2i(32, 32)), "도와 달라던 곳"])
	return out


## 길에서 만난 사람
class RoamAsk extends Ask:
	var home: People
	var s: Survivor
	var line := ""

	func _init(h: People, one: Survivor) -> void:
		home = h
		s = one

	func acts() -> Array:
		var m: Dictionary = s.mind
		var out := []
		if m["name"]:
			out.append(["벽보에서 이름을 봤다고 말하기", func() -> void:
				m["name"] = false
				home.found.append(s.who)
				player.vit.cheer(16.0)
				var gift: String = ["antibiotic", "shield", "ammo:rifle", "fuel", "part"][randi() % 5]
				player.add_item(gift, 8 if gift.begins_with("ammo") else 1)
				m["wait"] = 60.0
				line = "…누가요? 저를 아직 찾는다고요? (한참 말이 없다) 이거 받아요. %s. 그 벽보, 어디 있었는지 알려 줘요." % Gear.label(gift)])
		match m["kind"]:
			"sib":
				return [["손 흔들어 주기", func() -> void: line = "(말없이 옷자락만 더 꼭 쥔다)"]]
			"kids":
				return _kid_acts(m)
			"stay", "guest":
				return home.main.visits.acts(self)
			"thanks", "errand":
				out.append_array(home.main.visits.acts(self))
			"trade":
				for e: Array in m["swaps"]:
					out.append(["%s %d  →  %s %d" % [Gear.label(e[2]), e[3], Gear.label(e[0]), e[1]], _swap.bind(e), "가진 것 %d" % player.get_item(e[2])])
			"need":
				var n: Array = m["need"]
				out.append(["%s %d 건네기      (가진 것 %d)" % [Gear.label(n[0]), n[1], player.get_item(n[0])], _help])
			"tip", "lie":
				out.append(["무슨 이야기인지 듣기", _listen])
			"told":
				out.append_array(_about(m))
			"guide":
				out.append(["여기서 헤어지자고 하기", func() -> void:
					s.say("…그래요. 자리는 알려 줬으니까요")
					home.send_off(s, Survivor.WALK)
					done = true])
				return out
			"cull":
				out.append(["같이 잡으러 가자고 하기", func() -> void:
					m["kind"] = "hunt"
					s.nerve.kills = 0
					s.say("좋다. 앞은 내가 본다. 너는 옆을 봐. 잡은 만큼 나눈다")
					done = true])
				out.append(["어떻게 싸우는지 묻기", func() -> void:
					if m.get("taught", false):
						line = "말로 배우는 건 여기까지다. 나머지는 몸으로 배워."
						return
					m["taught"] = true
					player.gain_tree_xp("gun", 9.0)
					line = ["거리부터 벌려. 팔이 닿기 전에 두 걸음 물러나고, 멈춰서 쏴. 뛰면서 쏘면 탄만 버린다.", "한 번 쏘면 이 동네가 다 듣는다. 그러니까 쏠 거면 나갈 길을 먼저 봐 둬."][randi() % 2]])
			"hunt":
				return [["여기까지만 하자고 하기", func() -> void:
					m["left"] = 0.0
					done = true]]
			"rob":
				out.append(["가방을 열어 보이기", _yield])
				out.append(["싫다고 말하기", func() -> void:
					home.turn_on(s)
					done = true])
				return out
		out.append(["조심해서 가라고 하기", func() -> void:
			s.say(["그쪽도요", "살아서 또 봐요", "밤에는 큰길로 다니지 마요"][randi() % 3])
			home.send_off(s, Survivor.WALK)
			done = true])
		return out

	func _kid_acts(m: Dictionary) -> Array:
		var out := []
		if not m["fed"]:
			var eat := ""
			for id: String in ["can", "food", "ramen", "driedfruit"]:
				if eat == "" and player.get_item(id) >= 2:
					eat = id
			out.append(["%s 둘 나눠 주기" % Gear.label(eat) if eat != "" else "가방을 뒤져 보기", func() -> void:
				if eat == "":
					line = "없으면 괜찮아요. 우리 어제도 안 먹었어요."
					return
				player.add_item(eat, -2)
				m["fed"] = true
				m["wait"] = 120.0
				player.vit.cheer(9.0)
				player.vit.feel("proud", 7.0, "동생부터 먹이던 아이가 생각난다")
				line = "너 먼저 먹어. 천천히. …고맙습니다."])
		if not m.get("follow", false):
			var k := home.nearest_fort(true)
			if k.x >= 0:
				out.append(["%s까지 데려다주기" % home.forts.title(k), func() -> void:
					home.forts.of(k)["told"] = true
					m["follow"] = true
					line = "진짜 거기 사람 있어요? …동생이 느려요. 천천히 가 주세요." if not m.get("alone", false) else "…네."])
			out.append(["혼자 가야 한다고 하기", func() -> void:
				s.say("…네. 우리도 갈 데 있어요")
				if not m["fed"]:
					player.vit.feel("guilt", 9.0, "길에 두고 온 아이 둘이 자꾸 생각난다" if not m.get("alone", false) else "혼자 남은 아이를 길에 두고 왔다")
				home.send_off(s, 85.0)
				done = true])
		else:
			out.append(["여기서 기다리라고 하기", func() -> void:
				m["follow"] = false
				m["wait"] = 300.0
				line = "빨리 와야 돼요. 꼭이요."])
		return out

	func _swap(e: Array) -> void:
		if player.get_item(e[2]) < e[3]:
			line = "그건 좀 모자라네요."
			return
		player.add_item(e[2], -e[3])
		player.add_item(e[0], e[1])
		player.gain_tree_xp("trade", 5.0)
		s.mind["swaps"].erase(e)
		Sfx.play("pickup", player.position, -4.0)
		line = "됐어요. 오늘은 운이 좋네요."

	func _help() -> void:
		var n: Array = s.mind["need"]
		if player.get_item(n[0]) < n[1]:
			line = "…없으면 할 수 없죠. 물어본 게 어디예요."
			return
		player.add_item(n[0], -n[1])
		player.vit.cheer(12.0)
		home.main.visits.known.append(s.who)
		match randi() % 4:
			0:
				if home.add_tip(true):
					line = "고마워요. 저도 드릴 게 하나 있어요. 숨겨 둔 데가 있는데, 저는 이제 못 돌아가요. 가져가요."
				else:
					line = "고마워요. 안 잊을게요."
			1:
				var k := home.nearest_fort()
				if k.x >= 0:
					home.forts.like(k, 9.0)
					home.forts.of(k)["told"] = true
					line = "저 %s 사람이에요. 거기 가면 제 이름을 대요. 이야기해 둘게요." % home.forts.title(k)
				else:
					line = "고마워요. 안 잊을게요."
			2:
				var f: Friend = home.main.company.meet(s.position)
				f.who = s.who
				f.bond = 45.0
				s.duty = "gone"
				s.queue_free()
				done = true
				f.say("혼자 다니는 거죠? …괜찮으면 같이 가도 돼요?")
				return
			_:
				player.add_item("candle", 1)
				line = "이거라도 받아요. 어두울 때 켜면 좀 나아요."
		s.mind["kind"] = "done"
		s.mind["wait"] = 40.0

	## 들은 자리를 두고 할 수 있는 말들
	func _about(m: Dictionary) -> Array:
		var tip: Dictionary = m["tip"]
		return [["같이 가 보자고 하기", func() -> void:
				m["kind"] = "guide"
				m["nerve"] = randf() < 0.45
				s.say("좋아요. 제가 앞장설게요. 너무 떨어지지 마요" if tip["good"] else "…같이요? 그래요. 같이 가요. 이쪽이에요")
				done = true],
			["어디쯤인지 더 묻기", func() -> void:
				var v := Vector2(tip["x"], tip["y"]) - player.position
				var side: String = ["동", "남동", "남", "남서", "서", "북서", "북", "북동"][posmod(roundi(v.angle() / (PI / 4.0)), 8)]
				line = "여기서 %s쪽으로 걸어서 %d분쯤이요. %s" % [side, maxi(2, roundi(v.length() / 480.0)), "수레 옆에 탁자를 세워 놨어요. 보면 알아요." if tip["good"] else "가면… 보여요. 그냥 가면 돼요."]],
			["왜 직접 안 가져갔는지 묻기", func() -> void:
				if tip["good"]:
					line = ["수레 바퀴가 나갔어요. 등에 지고는 두 번도 못 왔다 갔다 하겠더라고요.", "허리를 다쳤어요. 봐요, 숙이지도 못해요."][randi() % 2]
				else:
					m["shaky"] = true
					line = ["아니, 그게… 무거워서요. 무거운 건 아닌데, 많아서요.", "(대답이 한 박자 늦다) 저는 이미 많이 먹어서요."][randi() % 2]],
			["거짓말 같다고 하기", func() -> void:
				if tip["good"]:
					line = "믿기 싫으면 마요. 저라도 안 믿었겠네."
				elif m.get("shaky", false) or randf() < 0.5:
					home.tips.erase(tip)
					player.message.emit("눈을 피하더니 뒷걸음질을 친다. 거짓말이었다")
					home.send_off(s, 200.0)
					done = true
				else:
					line = "거짓말 아니에요! …왜 사람을 그렇게 봐요."
				m["shaky"] = true]]

	func _listen() -> void:
		var good: bool = s.mind["kind"] == "tip"
		if home.add_tip(good):
			s.mind["kind"] = "told"
			s.mind["tip"] = home.tips.back()
			s.mind["wait"] = 60.0
			line = ["저쪽에 물건을 쌓아 둔 데가 있어요. 혼자서는 못 옮겨서 두고 왔어요. 지도에 찍어 줄게요.", "통조림이 한가득이에요. 거짓말 아니에요. 가 보면 알아요."][randi() % 2]
		else:
			line = "음, 여기서는 설명하기가 어렵네요."
			s.mind["kind"] = "done"
			s.mind["wait"] = 40.0

	func _yield() -> void:
		var lost: Array[String] = []
		for id: String in ["food", "can", "water", "bandage", "ammo:9mm"]:
			var n := ceili(player.get_item(id) * 0.5)
			if n > 0:
				player.add_item(id, -n)
				lost.append(Gear.label(id))
		player.money -= player.money / 3
		s.say("착하네. 따라오지 마")
		player.message.emit("빼앗겼다: %s" % ", ".join(lost) if not lost.is_empty() else "가져갈 것도 없다며 혀를 찬다")
		player.vit.cheer(-10.0)
		home.send_off(s, 190.0)
		done = true

	func text() -> String:
		var m: Dictionary = s.mind
		var clue: Array[String] = People.FALSE if m["kind"] == "lie" else People.HONEST
		if not m["kind"] in ["tip", "lie", "need"]:
			clue = []
		if m["kind"] != "done" and not clue.is_empty():
			m["look"] = clue[m["clue"] % clue.size()]
		if m["kind"] in ["cull", "hunt"] or s.hp > Survivor.HP:
			m["look"] = "총구는 땅을 보고, 손가락은 방아쇠 밖에 있다"
		if m["kind"] in ["kids", "sib"]:
			m["look"] = "동생 손을 놓지 않는다. 둘 다 신발이 짝짝이다" if m["kind"] == "kids" else "내 가방만 빤히 본다"
			if m.get("alone", false):
				m["look"] = "아무 말도 안 한다. 양손으로 제 옷자락을 쥐고 있다"
		var out: Array[String] = ["%s  ·  %s" % ["떠도는 사람" if s.kid == 0 else ("아이" if m.get("alone", false) else "아이 둘"), s.who], "", "[ %s ]" % (m.get("look", "가방끈을 꼭 쥐고 있다") if m["kind"] != "rob" else "총구가 내 가슴을 보고 있다")]
		if line != "":
			out.append_array(["", "\"%s\"" % line])
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			s.mind["wait"] = maxf(s.mind["wait"], 25.0)
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(s) and not s.is_queued_for_deletion() and not s.mind["leave"] and s.position.distance_to(player.position) < (240.0 if s.mind["kind"] == "rob" else 130.0)


## 갇힌 사람과 붙잡힌 사람
class CellAsk extends Ask:
	var home: People
	var s: Survivor

	func _init(h: People, one: Survivor) -> void:
		home = h
		s = one
		s.mind["open"] = true

	func watched() -> bool:
		for r: Node2D in s.get_tree().get_nodes_in_group("raiders"):
			if r.position.distance_to(s.position) < 420.0:
				return true
		return false

	func acts() -> Array:
		if s.duty == "captive" and watched():
			return []
		var out := [["같이 나가자고 하기", func() -> void:
			if home.main.company.mates().size() >= Company.MOST:
				player.message.emit("셋이 넘으면 눈에 띈다")
				return
			var f: Friend = home.main.company.meet(s.position, false)
			f.who = s.who
			f.bond = 58.0
			f.health = 62.0
			f.say(["살았다… 정말 살았다", "며칠을 두드렸는지 몰라요. 고마워요"][randi() % 2])
			_done()]]
		var k := home.nearest_fort()
		if k.x >= 0:
			out.append(["%s 가 보라고 하기" % (home.forts.title(k) + "에"), func() -> void:
				home.forts.like(k, 13.0, true)
				home.forts.of(k)["told"] = true
				home.forts.of(k)["dead"] = int(home.forts.of(k)["dead"]) - 1
				s.say("거기까지는 갈 수 있어요. 가서 당신 이야기를 할게요")
				_send()])
		out.append(["먹을 것을 나눠 주고 보내기", func() -> void:
			if player.food > 0:
				player.food -= 1
			elif player.get_item("can") > 0:
				player.add_item("can", -1)
			else:
				player.message.emit("나눠 줄 것이 없다")
				return
			s.say("이 은혜는 꼭 갚을게요. 가족이 있는 데로 가 볼게요")
			player.vit.cheer(8.0)
			_send()])
		return out

	func _done() -> void:
		player.vit.cheer(14.0)
		player.gain_tree_xp("stealth", 10.0)
		var key: Vector2i = s.mind["key"]
		if s.duty == "captive":
			home.of(key)["held"].erase(s.who)
			home.world.take_thing(s.mind["cage"])
			Sfx.play("break", s.position, -8.0)
		else:
			home.saved[key] = true
		s.queue_free()
		done = true

	## 제 발로 떠나는 사람
	func _send() -> void:
		var at := s.position
		var who := s.who
		_done()
		var one := home._make(home.world._free_spot(at), "roam", who)
		one.mind = {"kind": "done", "leave": true, "wait": 0.0, "said": true, "name": false}
		home.send_off(one, 130.0)

	func text() -> String:
		var out: Array[String] = [("붙잡힌 사람" if s.duty == "captive" else "갇힌 사람") + "  ·  " + s.who, ""]
		if s.duty == "captive" and watched():
			out.append("\"쉿… 아직 있어요. 저놈들부터요.\"")
		elif s.duty == "captive":
			out.append("\"열쇠는 필요 없어요. 경첩이 삭았어요. 당겨 봐요!\"")
		else:
			out.append("\"문밖에 그것들이 있어서 못 나갔어요. 정말 사람이죠?\"")
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(s) and not s.is_queued_for_deletion() and s.position.distance_to(player.position) < 130.0


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	for key: Vector2i in _gang:
		if int(of(key)["cleared"]) == 0:
			_count(key)
	return {"lairs": lairs.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y, lairs[k]]), "saved": saved.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y]),
		"heard": heard.keys().filter(func(k: Vector2i) -> bool: return heard[k]["known"]).map(func(k: Vector2i) -> Array: return [k.x, k.y]),
		"crowd": crowd.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y]),
		"kids": folk().filter(func(s: Survivor) -> bool: return s.mind.get("follow", false) and s.mind["kind"] == "kids").map(func(s: Survivor) -> Array: return [s.who, s.kid, s.mind["sib"].who if is_instance_valid(s.mind.get("sib")) else ""]),
		"tips": tips, "sought": sought, "found": found, "next": _next}


func from_save(d: Dictionary) -> void:
	for s: Survivor in folk():
		s.get_parent().remove_child(s)
		s.queue_free()
	for key: Vector2i in _gang:
		for r: Variant in _gang[key]:
			if is_instance_valid(r):
				r.get_parent().remove_child(r)
				r.queue_free()
	_gang.clear()
	loading = false
	lairs.clear()
	saved.clear()
	heard.clear()
	for e: Array in d.get("heard", []):
		heard[Vector2i(int(e[0]), int(e[1]))] = {"known": true}
	crowd.clear()
	for e: Array in d.get("crowd", []):
		crowd[Vector2i(int(e[0]), int(e[1]))] = true
	for e: Array in d.get("lairs", []):
		var l: Dictionary = e[2]
		l["stash"] = Sector._items(l["stash"])
		lairs[Vector2i(int(e[0]), int(e[1]))] = l
	for e: Array in d.get("saved", []):
		saved[Vector2i(int(e[0]), int(e[1]))] = true
	tips = d.get("tips", [])
	sought = d.get("sought", [])
	found = d.get("found", [])
	_next = float(d.get("next", 240.0))
	for e: Array in d.get("kids", []):
		# 데려다주던 아이들
		var s := _siblings(world._free_spot(player.position), String(e[2]) == "")
		s.who = e[0]
		if String(e[2]) != "":
			s.mind["sib"].who = e[2]
		s.mind["said"] = true
		s.mind["follow"] = true
	for key: Vector2i in world.loaded_keys():
		arrive(key)
