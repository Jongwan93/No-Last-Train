class_name Inspection
## 초대형 군부대 정문의 검문 (자리는 garrison.gd, 사람들은 forts.gd와 survivor.gd).
##
## 앞길에 들어서면 확성기가 부르고 총구가 다 따라와요. 정지선에서 무기를 넣고, 노란 네모 안에 가만히 서면
## 검문병이 걸어 나와 몸, 체온, 가방, (곁에 차가 있으면) 차 밑을 차례로 봐요. 움직이면 처음부터 다시예요.
## 말을 안 들으면 경고, 발치에 한 발, 그다음은 진짜로 쏴요. 부대 안쪽에서 오는 사람은 아무도 안 나와 보고 탑에서 시켜요.

const HAIL := 1500.0              # 확성기가 부르는 거리 (정지선에서)
const LINE := 45                  # 정지선의 v
const HARD := 60                  # 검문을 안 받고 여기를 넘으면 안 돼요
const BOX := 3.0                  # 노란 네모에서 이만큼 안에 (칸)
const STILL := 26.0               # 이만큼 움직이면 처음부터
const PATIENCE := 2.4             # 말을 안 듣고 이만큼 지나면 발치에 한 발
const DEADLY := 5.6               # 그러고도 이만큼이면 진짜로
const DARK := 0.55                # 밤에는 참는 시간이 이만큼으로 줄어요
const FEVER := 10.0
const WITH_CAR := 620.0           # 이 안에 내 차가 있으면 차 밑도 봐요
const GUNS := 7                   # 나에게 진짜로 쏘는 사람 수


static func watch(f: Forts, key: Vector2i, dt: float) -> void:
	var h: Dictionary = f.here[key]
	var p := f.plan_of(key)
	var me := f.player
	var on_foot := me.vehicle == null
	var within := f.inside(key, me.position) and me.level == 0
	var gone := me.dead or me.away or me.flying or me.level > 0
	var at := spot(f, key)
	var lane := in_lane(at)                       # 1 앞길, -1 뒷문 앞, 0 딴 데
	var stop: Vector2 = p["stop" if at.y < Garrison.YARD.get_center().y else "stop2"] * WorldMap.TILE
	var d := stop.distance_to(me.position)
	var m := f.mood(key)
	if not h.has("pass"):
		h["pass"] = within                       # 안에서 이어 하는 사람은 벌써 들어온 사람이에요
	if d < HAIL:
		f.of(key)["met"] = true
	if gone or f._speaker(key) == null:
		h["grace"] = 0.0
		_drop(h)
		_arms(h, false, 0)
		_doors(f, key, false)
		return
	if d > HAIL * 1.3 and not within:
		h["pass"] = false
		h["sick"] = false
		h["seen"].clear()
	if within and not h["pass"]:
		_intruder(f, key, h, m, dt)
		return
	if within:
		h["was_in"] = true
		h["grace"] = 0.0
		_drop(h)
		_arms(h, f._rules(key, dt), 0)
		_doors(f, key, f.gate_at(key).distance_to(me.position) < Forts.NEAR_GATE * (1.0 if on_foot else 2.2))
		return
	if h.get("was_in", false):
		h["was_in"] = false
		_hand_back(f, key)
	var night: bool = f.cycle.is_night
	var bad := wrong(f, key, at, lane)
	if m <= 1 and lane != 0 and (lane < 0 or at.y >= LINE - 14):
		bad = ["너였나! 돌아가! 다시는 오지 마!", "경고는 없다! 물러서!"][randi() % 2]
	var hurry := DARK if night or lane < 0 or m <= 1 else 1.0      # 밤과 뒤쪽은 덜 참아요
	if bad != "":
		_drop(h)
		h["grace"] += dt
		if m >= 2:
			h["pass"] = false
		f._hush(key, bad, 2.6)
	else:
		h["grace"] = maxf(0.0, h["grace"] - dt * 0.5)
	if bad != "" and h["grace"] > PATIENCE * hurry and not h.get("shot", false):
		h["shot"] = true
		_shot_across(f, key)
	elif h["grace"] <= 0.0:
		h["shot"] = false
	var fire: bool = bad != "" and h["grace"] > DEADLY * hurry
	var aim: bool = bad != "" or lane != 0 and not h["pass"] and (lane < 0 or at.y > 8) and f.seen(key, 2300.0)
	_arms(h, aim, GUNS if fire else 0)
	if aim:
		f.player.dots = 3 if fire or bad != "" else 2
		_bark(f, key, h)
	if bad == "" and lane != 0 and not h["pass"]:
		if m >= 5 and me.equipped == "fists":
			h["pass"] = true
			f._hush(key, f.words(key, "dear"), 8.0)
		elif d < BOX * WorldMap.TILE and on_foot and me.equipped == "fists":
			_search(f, key, h, lane, dt)
		else:
			_drop(h)
			_call(f, key, h, at, lane)
	# 문: 통과한 사람에게만, 내 쪽의 문 하나만
	var gate := f.gate_at(key)
	var close := gate.distance_to(me.position) < Forts.NEAR_GATE * (1.25 if on_foot else 2.4)
	if close and on_foot:
		f.near_gate = key
	var open: bool = close and h["pass"] and bad == ""
	if open and me.get_tree().get_nodes_in_group("zombies").any(func(z: Node2D) -> bool: return z.get("level") == 0 and z.position.distance_to(gate) < 190.0):
		open = false
		f._hush(key, "문 앞에 붙었다! 치우기 전에는 못 엽니다!", 6.0)
	_doors(f, key, open)
	if on_foot and f.world.center_of(p["box"]).distance_to(me.position) < 74.0:
		f.near_box = key


## 정문 구역에서 내가 선 자리 (구역 안의 u, 도면의 v)
static func spot(f: Forts, key: Vector2i) -> Vector2i:
	return Airport.local(f.plan_of(key)["camp"], f.world.cell_of(f.player.position)) - Vector2i(Garrison.GATE * 64, 0)


static func in_lane(at: Vector2i) -> int:
	if at.x < 21 or at.x > 42 or at.y < 0:
		return 0
	return 1 if at.y < Garrison.WALL else (-1 if at.y >= Garrison.YARD.end.y and at.y < Garrison.YARD.end.y + 9 else 0)


## 지금 어기고 있는 것. 없으면 빈 글자
static func wrong(f: Forts, key: Vector2i, at: Vector2i, lane: int) -> String:
	var h: Dictionary = f.here[key]
	var me := f.player
	if lane == 0 or lane > 0 and at.y < LINE:
		return ""
	if me.equipped != "fists":
		return ["무기 집어넣어! 당장!", "총구 내리고 무기 넣어! 쏜다!", "손에 든 거 치워! 두 번 말 안 해!"][randi() % 3]
	if h.get("sick", false):
		return ["물러서! 정지선 밖으로!", "감염자다! 뒤로 가! 쏜다!"][randi() % 2]
	if h["pass"]:
		return ""
	if f.cycle.is_night and f.mood(key) < 4:
		return ["야간 통행 금지다! 돌아가!", "해 뜨기 전에는 아무도 못 지나간다! 물러서!"][randi() % 2]
	if me.vehicle != null:
		return ["차 세워! 시동 끄고 내려!", "정지선 넘었다! 차에서 내려!"][randi() % 2] if at.y > LINE + 1 or lane < 0 else ""
	if me.sprinting:
		return "뛰지 마! 걸어!"
	if lane > 0 and at.y >= HARD:
		return ["거기까지! 노란 네모 안으로 돌아가!", "검문 안 받았다! 뒤로!"][randi() % 2]
	return ""


## 멀리서 부르는 확성기
static func _call(f: Forts, key: Vector2i, h: Dictionary, at: Vector2i, lane: int) -> void:
	var text := ""
	if lane < 0:
		text = "부대 안쪽에서 사람이 온다. …거기, 노란 네모 안에 서."
	elif at.y < LINE:
		text = "여기는 군사 구역이다. 정지선까지 천천히 온다. 무기는 넣는다. 뛰면 쏜다."
		if f.cycle.is_night and f.mood(key) < 4:
			text = "야간 통행 금지. 정지선을 넘으면 경고 없이 쏜다. 돌아가라."
	else:
		text = "노란 네모 안에 서. 움직이지 말고 기다려."
	if h.get("said", "") == text and h["say"] > f.world.now - 9.0 * f.world.rush or h["say"] > f.world.now:
		return
	h["said"] = text
	h["say"] = f.world.now + 4.0 * f.world.rush
	Sfx.play("click", f.gate_at(key), -2.0, 0.6)
	f.player.message.emit("확성기: %s" % text)


# ---------------------------------------------------------------- 검문

## 차례로 보는 것들 [무엇, 걸리는 시간, 하는 말]
static func steps(f: Forts, lane: int) -> Array:
	if lane < 0:
		return [["body", 4.0, "소매하고 바지 걷어. 한 바퀴 천천히 돌아. …물린 데 있으면 지금 말해."], ["bag", 3.0, "가방 뒤집어. 바닥에 다 쏟아."], ["temp", 3.5, "이마 보이게 고개 들어. 열 재는 거 비춘다."]]
	var out := [["body", 3.2, "두 팔 벌리십시오. 움직이면 저 위에서 쏩니다."], ["temp", 2.6, "체온 재겠습니다. 고개 드십시오."], ["bag", 3.4, "가방 여십시오. 탁자에 전부 꺼내 보겠습니다."]]
	if car(f) != null:
		out.append(["car", 3.6, "저 차 타고 오셨습니까. 차 밑까지 보겠습니다."])
	return out


static func car(f: Forts) -> Vehicle:
	var best := WITH_CAR
	var out: Vehicle = null
	for v: Vehicle in f.main.vehicles.get_children():
		if v.used and v.position.distance_to(f.player.position) < best:
			best = v.position.distance_to(f.player.position)
			out = v
	return out


static func _search(f: Forts, key: Vector2i, h: Dictionary, lane: int, dt: float) -> void:
	var me := f.player
	if not h.has("steps"):
		h["steps"] = steps(f, lane)
		h["step"] = -1
		h["spot"] = me.position
		h["left"] = 1.0
		if lane > 0:
			h["who"] = _inspector(f, key)
		f._hush(key, "움직이지 마십시오. 검문하겠습니다." if lane > 0 else "거기 서. 움직이지 마.", 0.0)
	if me.position.distance_to(h["spot"]) > STILL:
		_drop(h)
		h["grace"] += 1.2
		h["say"] = 0.0
		f._hush(key, ["움직이지 말라고 했습니다! 처음부터 다시 합니다!", "가만히 있어! 누가 움직이래!"][randi() % 2], 3.0)
		return
	var who: Variant = h.get("who")
	if who != null and is_instance_valid(who):
		var s: Survivor = who
		var v: Vehicle = car(f) if _now(h) == "car" else null
		var to: Vector2 = me.position if v == null else v.position
		var near := 46.0 if v == null else 84.0
		s.errand = to + (s.position - to).normalized() * near
		s.face_at = to
		if s.position.distance_to(to) > near + 26.0 and h.get("walk", 0.0) < 12.0:
			h["walk"] = float(h.get("walk", 0.0)) + dt       # 걸어오는 동안은 기다려요
			return
	h["left"] -= dt
	if h["left"] > 0.0:
		return
	if h["step"] >= 0 and not _judge(f, key, h, _now(h)):
		return
	h["step"] += 1
	h["walk"] = 0.0
	if h["step"] >= h["steps"].size():
		_drop(h)
		h["pass"] = true
		h["say"] = 0.0
		f._hush(key, "이상 없음! 통과! …뛰지 말고 걸어가십시오." if lane > 0 else "…이상 없다. 문 열어.", 5.0)
		return
	var one: Array = h["steps"][h["step"]]
	h["left"] = float(one[1])
	h["say"] = 0.0
	if who != null and is_instance_valid(who):
		who.say(one[2])
	else:
		f._hush(key, one[2], 1.0)
	if one[0] == "bag":
		Sfx.play("pickup", me.position, -4.0, 0.8)


static func _now(h: Dictionary) -> String:
	return h["steps"][h["step"]][0] if h["step"] >= 0 and h["step"] < h["steps"].size() else ""


## 한 가지를 다 봤어요. 걸리면 false
static func _judge(f: Forts, key: Vector2i, h: Dictionary, what: String) -> bool:
	var me := f.player
	match what:
		"temp":
			if me.vit.infected and me.vit.virus > FEVER:
				var who: Variant = h.get("who")
				_drop(h)
				h["sick"] = true
				h["say"] = 0.0
				if who != null and is_instance_valid(who):
					who.say("체온 이상! 전원 조준!")
				f._hush(key, "감염자다! …정지선 밖으로 물러서. 지금.", 3.5)
				return false
		"bag":
			var n := me.get_item("molotov")
			if n > 0:
				me.add_item("molotov", -n)
				f.of(key)["held"] = int(f.of(key).get("held", 0)) + n
				f._hush(key, "화염병은 맡아 둡니다. 나가실 때 돌려드립니다.", 3.0)
	return true


## 나갈 때 맡긴 것을 돌려줘요
static func _hand_back(f: Forts, key: Vector2i) -> void:
	var n := int(f.of(key).get("held", 0))
	if n > 0:
		f.of(key)["held"] = 0
		f.player.add_item("molotov", n)
		f._hush(key, "맡아 둔 것 여기 있습니다. 문 앞에서는 꺼내지 마십시오.", 4.0)


## 검문을 그만둬요. 걸어 나온 사람은 제자리로 돌아가요
static func _drop(h: Dictionary) -> void:
	var who: Variant = h.get("who")
	if who != null and is_instance_valid(who):
		who.errand = Vector2.INF
	for k: String in ["steps", "step", "left", "spot", "who", "walk"]:
		h.erase(k)


## 문 앞의 검문병 가운데 가까운 사람
static func _inspector(f: Forts, key: Vector2i) -> Survivor:
	var best := 900.0
	var out: Survivor = null
	for s: Variant in f.here[key]["folk"]:
		if is_instance_valid(s) and not s.is_queued_for_deletion() and int(s.get_meta("no")) in [1, 2]:
			var d: float = s.position.distance_to(f.player.position)
			if d < best:
				best = d
				out = s
	return out


# ---------------------------------------------------------------- 총과 문

static func _arms(h: Dictionary, aim: bool, shots: int) -> void:
	var n := 0
	for s: Variant in h["folk"]:
		if is_instance_valid(s):
			s.aim = aim and (s.gun or s.duty == "guard")
			s.fire = s.gun and n < shots and s.world.sight_clear(s.position, s.player.position, s.over())
			n += int(s.fire)


## 발치에 한 발
static func _shot_across(f: Forts, key: Vector2i) -> void:
	var best := INF
	var out: Survivor = null
	for s: Variant in f.here[key]["folk"]:
		if is_instance_valid(s) and s.gun and f.world.sight_clear(s.position, f.player.position, s.over()):
			var d: float = s.position.distance_to(f.player.position)
			if d < best:
				best = d
				out = s
	if out != null:
		out.shoot_past(f.player.position)
		f.here[key]["say"] = 0.0
		f._hush(key, "다음은 머리다!", 1.6)


static func _intruder(f: Forts, key: Vector2i, h: Dictionary, m: int, dt: float) -> void:
	h["grace"] += dt
	_arms(h, true, GUNS if h["grace"] > (Forts.GRACE if m >= 2 else 0.6) else 0)
	f.player.dots = 3
	f._hush(key, ["담 넘었다! 안에 있어!", "침입자! 엎드려!"][randi() % 2], 4.0)
	if not h["seen"].has("wall"):
		h["seen"]["wall"] = true
		f.like(key, -18.0)
	_doors(f, key, f.gate_at(key).distance_to(f.player.position) < Forts.NEAR_GATE)      # 나가는 사람은 안 막아요


## 내 쪽의 문만 여닫고, 먼 쪽은 늘 닫아 둬요
static func _doors(f: Forts, key: Vector2i, open: bool) -> void:
	var p := f.plan_of(key)
	var back := f.near_back(key)
	f.swing(key, p["back" if back else "gate"], open)
	f.swing(key, p["gate" if back else "back"], false)


## 우리에서 군견이 짖어요
static func _bark(f: Forts, key: Vector2i, h: Dictionary) -> void:
	if float(h.get("dog", 0.0)) > f.world.now:
		return
	h["dog"] = f.world.now + randf_range(2.0, 7.0) * f.world.rush
	Sfx.play("bark", f.world.center_of(Traces.spot(f.plan_of(key), 16, 14)), -3.0, randf_range(0.75, 0.9))
