class_name Choices
extends Node
## 어려운 선택 열 가지. 무엇이 옳은지 점수로 알려 주지 않아요. 며칠 뒤에 세상이 달라져 있고, 마음에 남아요 (vitals.gd의 feel).
## 설정에서 전부 또는 하나씩 켜고 꺼요 (Difficulty.hard, Difficulty.choices).
##   아침마다 하나씩 시작하는 것: winter, bitten, thief, deal, warn, dose, seats
##   그때그때 벌어지는 것: knock(밤에 문을 닫고 숨어 있을 때), surrender(약탈자가 쓰러지기 직전), siren(갇힌 사람 근처)
## state = 지금 벌어지는 일, later = 며칠 뒤에 돌아올 결과. 아이들에게 생기는 나쁜 일은 화면 밖에서만 일어나요.

## [이름표, 설정에 보이는 이름, 한 줄 설명]
const LIST: Array[Array] = [
	["winter", "보육원의 겨울", "약도 먹을 것도 모자란 아이들"],
	["bitten", "물린 아이", "큰아이가 숨기는 것"],
	["thief", "작은 도둑", "보관함에서 없어지는 통조림"],
	["knock", "문 두드리는 소리", "밤에 쫓겨 온 사람"],
	["deal", "약탈자의 거래", "뒷문 하나와 조용한 며칠"],
	["warn", "엿들은 습격", "나만 알고 있는 오늘 밤"],
	["surrender", "항복한 약탈자", "총을 버린 사람"],
	["dose", "약 한 병, 환자 둘", "동료와 의사"],
	["siren", "경보기", "좀비를 어느 거리로 돌릴지"],
	["seats", "모자란 자리", "다섯 명과 세 자리"],
]
const REST := 7                   # 같은 일이 다시 생기기까지 (날)
const FROM := 3                   # 이날부터
const DAILY := 0.55               # 아침에 하나 시작할 확률
const PATIENCE := 3               # 답을 기다려 주는 날
const FOLK: Array[Array] = [["봄이", "일곱 살. 할머니 손을 잡고 있다", "kid"], ["봄이 할머니", "무릎이 안 좋다", "old"], ["의사였던 사람", "약 이름을 다 외운다", "doc"],
	["망루 보던 사람", "총을 잘 쏜다", "gun"], ["다리를 다친 청년", "어제까지 문을 막던 사람", "hurt"]]

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var forts: Forts
var people: People
var auto := true
var state := {}
var later: Array = []              # [날, 이름, 자료]
var done := {}                     # 이름 → 마지막으로 끝난 날
var truce := 0                     # 이날까지 약탈자가 안 와요
var wrath := 0                     # 이날에는 벼르고 와요 (main.gd의 raid_count)
var cast := {}                     # 이름 → 지금 나와 있는 사람 (저장 안 해요)
var _tick := 0.0
var _r := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("choices")
	_r.randomize()


static func allowed(id: String) -> bool:
	return Difficulty.hard and bool(Difficulty.choices.get(id, true))


func rested(id: String) -> bool:
	return allowed(id) and not state.has(id) and cycle.day - int(done.get(id, -99)) >= REST


func finish(id: String) -> void:
	state.erase(id)
	done[id] = cycle.day


## 그만두게 해요: 설정에서 끄거나, 답이 너무 늦었을 때. 나와 있던 사람은 제 갈 길로 가요
func cancel(id: String) -> void:
	if id == "warn" and state[id].has("away"):
		var l := people.of(key_of(state[id], "den"))
		l["left"] = int(l["left"]) + int(state[id]["away"])
	finish(id)
	cast.erase(id)
	for s: Survivor in people.folk():
		if s.mind.get("case", "") == id and not s.mind["leave"]:
			s.sitting = false
			people.send_off(s, 110.0)


## 며칠 안에 벼르고 와요
func anger(days: int) -> void:
	truce = 0
	wrath = cycle.day + days


func after(days: int, what: String, data := {}) -> void:
	later.append([cycle.day + days, what, data])


func feel(what: String, v: float, text: String) -> void:
	player.vit.feel(what, v, text)


func tell(text: String) -> void:
	player.message.emit(text)


static func key_of(c: Dictionary, id := "key") -> Vector2i:
	return Vector2i(int(c[id][0]), int(c[id][1]))


func actor(id: String) -> Survivor:
	var s: Variant = cast.get(id)
	return s if s != null and is_instance_valid(s) and not s.is_queued_for_deletion() else null


# ---------------------------------------------------------------- 하루의 흐름

func on_day(day: int) -> void:
	var due := later.filter(func(e: Array) -> bool: return int(e[0]) <= day)
	later = later.filter(func(e: Array) -> bool: return int(e[0]) > day)
	for e: Array in due:
		if allowed(String(e[1]).split("_")[0]):
			call("_then_" + String(e[1]), e[2])
	# 답을 못 들은 일
	for id: String in state.keys():
		if day - int(state[id].get("day", day)) >= PATIENCE:
			var c: Dictionary = state[id]
			if id == "thief" and c["step"] == "nest" and actor("thief") != null:
				continue                 # 지금 마주 보고 있어요
			cancel(id)
			if id == "winter" and forts.of(key_of(c))["met"]:
				_then_winter_no(c)
	if player.vit.guilt > 45.0 and player.vit.why.has("guilt") and not player.dead:
		player.vit.stress = minf(100.0, player.vit.stress + 18.0)
		tell("꿈을 꿨다. " + String(player.vit.why["guilt"]))
	if auto and Difficulty.hard and Era.traced() and day >= FROM and _r.randf() < DAILY:
		var can: Array[String] = []
		for id: String in ["winter", "bitten", "thief", "deal", "warn", "dose", "seats"]:
			if rested(id):
				can.append(id)
		can.shuffle()
		for id in can:
			if begin(id):
				break


## 일을 하나 시작해요. 그럴 형편이 아니면 false
func begin(id: String) -> bool:
	return call("_begin_" + id)


func on_night(_day: int, _raid: int) -> void:
	if state.has("warn"):
		_raid_tonight(state["warn"])
	if auto and rested("knock") and _r.randf() < 0.32:
		state["knock"] = {"day": cycle.day, "at": world.now + _r.randf_range(200.0, 1500.0), "step": "wait"}


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := 0.25 - _tick
	_tick = 0.25
	if player.dead or not Era.traced():
		return
	for id: String in state.keys():
		if not allowed(id):
			cancel(id)
	if state.has("surrender") and actor("surrender") == null:
		finish("surrender")
		feel("guilt", 26.0, "손을 들고 있던 사람이 쓰러졌다")
	if state.has("knock"):
		_knock(state["knock"], dt)
	if state.has("bitten"):
		_whisper(state["bitten"])
	if state.has("thief"):
		_sneak(state["thief"], dt)
	if state.has("deal"):
		_envoy(state["deal"])
	if state.has("siren"):
		_alarm(state["siren"], dt)
	if state.has("seats"):
		_ride(state["seats"])


## 만났고, 아직 서 있는 요새들 (가까운 것부터)
func friends(want: Callable, reach := 30.0) -> Array:
	var here := world.sector_key(world.cell_of(player.position))
	var out: Array = forts.all_keys().filter(func(k: Vector2i) -> bool: return Vector2(k - here).length() < reach and forts.alive(k) and want.call(k, forts.of(k), String(forts.plan_of(k)["kind"])))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - here).length_squared() < (b - here).length_squared())
	return out


## 요새 문 앞에 쪽지를 남겨요 (지도에 없으면 다음에 갔을 때 있어요)
func note(key: Vector2i, text: String) -> void:
	var f := forts.of(key)
	var list: Array = f.get("notes", [])
	list.append(text)
	f["notes"] = list
	if forts.here.has(key):
		forts._dress(key)


func fewer(key: Vector2i, n: int, grave := true) -> void:
	var f := forts.of(key)
	var had := int(f.get("kids", 0))
	n = mini(n, had)
	f["kids"] = had - n
	if grave:
		f["graves"] = int(f.get("graves", 0)) + n
	else:
		f["gone"] = int(f.get("gone", 0)) + n      # 맨 앞의 아이들부터 (forts.gd의 _people)
	if forts.here.has(key):
		forts._people(key)
		forts._dress(key)


func have(id: String) -> int:
	return player.get_item(id)


# ---------------------------------------------------------------- 1. 보육원의 겨울

func _begin_winter() -> bool:
	var can := friends(func(_k: Vector2i, f: Dictionary, kind: String) -> bool: return kind == "orphan" and int(f.get("kids", 0)) >= 4 and (f["met"] or f.get("told", false)))
	if can.is_empty():
		return false
	state["winter"] = {"key": [can[0].x, can[0].y], "day": cycle.day}
	forts.of(can[0])["power"] = minf(24.0, forts.of(can[0])["power"])
	return true


func _winter_acts(c: Dictionary, ask: Forts.FortAsk) -> Array:
	var key := ask.key
	var out := []
	if have("antibiotic") > 0:
		out.append(["항생제 건네기", func() -> void:
			player.add_item("antibiotic", -1)
			forts.of(key)["power"] = minf(100.0, forts.of(key)["power"] + 34.0)
			forts.like(key, 24.0, true)
			feel("proud", 30.0, "약을 받고 손을 떨던 선생님이 생각난다")
			finish("winter")
			after(2, "winter_ok", c)
			ask.line = "…이걸, 정말 줘도 돼요? 당신은요? …고마워요. 고마워요."])
	var eat := have("food") / 2 + have("can") / 2
	if eat >= 2:
		out.append(["먹을 것을 반 나누기      (%d개)" % eat, func() -> void:
			player.add_item("food", -(have("food") / 2))
			player.add_item("can", -(have("can") / 2))
			forts.of(key)["power"] = minf(100.0, forts.of(key)["power"] + 8.0 + eat * 2.0)
			forts.like(key, 14.0, true)
			feel("proud", 16.0, "국 냄새에 아이들이 하나둘 나와 앉았다")
			finish("winter")
			after(3, "winter_half", c)
			ask.line = "오늘 저녁은 국이 있겠네요. 열은… 버텨 봐야죠. 먹으면 버티더라고요."])
	out.append(["나도 가진 게 없다고 하기", func() -> void:
		feel("guilt", 10.0, "가방 끈을 고쳐 메는 걸 선생님이 봤다")
		finish("winter")
		after(2, "winter_no", c)
		ask.line = "그래요. 다들 그렇죠. …들어 줘서 고마워요."])
	return out


func _then_winter_ok(c: Dictionary) -> void:
	note(key_of(c), "크레파스로 그린 그림\n\n집이 하나, 사람이 아홉. 그 옆에 가방을 멘 키 큰 사람.\n\n\"약 가져온 사람\"이라고 써 있고\n화살표가 두 개나 그려져 있다.")
	feel("proud", 10.0, "아이들 열이 다 내렸다고 한다")


func _then_winter_half(c: Dictionary) -> void:
	if _r.randf() < 0.45:
		fewer(key_of(c), 1)
		feel("guilt", 14.0, "약도 있었으면 달랐을까")
	else:
		note(key_of(c), "접은 공책 종이\n\n다들 일어났어요. 막내만 아직 기침해요.\n국 맛있었어요. 또 오세요.")


func _then_winter_no(c: Dictionary) -> void:
	fewer(key_of(c), 2)
	forts.like(key_of(c), -6.0)
	feel("guilt", 30.0, "보육원 창문 두 개에 이제 불이 안 켜진다")
	tell("멀리 보육원 창문에 불이 켜져 있다. 어제보다 두 개가 모자란다")


# ---------------------------------------------------------------- 2. 물린 아이

func _begin_bitten() -> bool:
	var can := friends(func(_k: Vector2i, f: Dictionary, kind: String) -> bool: return kind == "orphan" and int(f.get("kids", 0)) >= 4 and f["met"])
	if can.is_empty():
		return false
	state["bitten"] = {"key": [can[0].x, can[0].y], "day": cycle.day, "called": false, "heard": false}
	return true


## 비밀이 있는 아이 (요새의 셋째 사람)
func secret(key: Vector2i) -> Survivor:
	if forts.here.has(key):
		for s: Variant in forts.here[key]["folk"]:
			if is_instance_valid(s) and s.kid > 0 and int(s.get_meta("no")) in forts.kid_slots(forts.of(key)).slice(0, 1):
				return s
	return null


func _whisper(c: Dictionary) -> void:
	var s := secret(key_of(c))
	if s == null or c["called"] or s.position.distance_to(player.position) > 240.0 or forts.mood(key_of(c)) < 3:
		return
	c["called"] = true
	s.say("…저기요. 이쪽이요. 선생님한테는 말하지 마요")


func _bitten_acts(c: Dictionary, ask: Forts.FortAsk) -> Array:
	var key := ask.key
	if not c["heard"]:
		return [["왜 혼자 있는지 묻기", func() -> void:
			c["heard"] = true
			ask.line = "…동생 팔에 이빨 자국이 있어요. 오다가 그랬어요. 선생님이 알면 둘 다 나가야 돼요. 그게 규칙이에요."]]
	var out := []
	var cure := "cure" if have("cure") > 0 else ("booster" if have("booster") > 0 and have("antibiotic") > 0 else "")
	if cure != "":
		out.append(["귀한 약을 쓰기      (%s)" % ("시제품 치료제" if cure == "cure" else "면역제와 항생제"), func() -> void:
			player.add_item(cure, -1)
			if cure == "booster":
				player.add_item("antibiotic", -1)
			player.gain_tree_xp("medic", 20.0)
			feel("proud", 34.0, "약을 다 먹을 때까지 형이 동생 코를 잡아 줬다")
			finish("bitten")
			after(2, "bitten_cured", c)
			ask.line = "이거 먹으면 나아요? 진짜 나아요? …제가 다 갚을게요. 커서요."])
	out.append(["선생님에게 알리기", func() -> void:
		forts.like(key, 5.0)
		ask.s.say("말 안 한다고 했잖아요. …약속했잖아요")
		var at := world._free_spot(forts.gate_at(key) + Vector2(forts.plan_of(key)["out"]) * 80.0)
		var big := people._siblings(at)
		big.who = ask.s.who
		people.send_off(big, 70.0)
		people.send_off(big.mind["sib"], 70.0)
		fewer(key, 2, false)
		feel("guilt", 24.0, "둘이 손을 잡고 담을 따라 걸어가던 뒷모습이 안 잊힌다")
		finish("bitten")
		after(3, "bitten_told", c)
		ask.done = true])
	out.append(["아무에게도 말하지 않겠다고 하기", func() -> void:
		feel("doubt", 40.0, "소매로 가린 작은 팔이 자꾸 생각난다")
		finish("bitten")
		after(1, "bitten_hid", c)
		ask.line = "고마워요. 진짜 고마워요. 제가 밤새 옆에 있을 거예요."])
	return out


func _then_bitten_cured(c: Dictionary) -> void:
	forts.like(key_of(c), 14.0)
	note(key_of(c), "병뚜껑 열한 개가 든 양말\n\n쪽지에 이렇게 적혀 있다.\n\"동생 다 나았어요. 이거 제 보물인데 드릴게요.\"")
	feel("proud", 12.0, "병뚜껑 열한 개를 받았다")


func _then_bitten_told(c: Dictionary) -> void:
	var to := forts.pen_pal(key_of(c))
	if to.x >= 0 and _r.randf() < 0.55:
		forts.take_in(to, 2)
		player.vit.feel("guilt", -14.0)
		tell("들리는 말로는 아이 둘이 %s까지 걸어왔다고 한다. 물린 자국이 아니라 개한테 긁힌 거였다고 한다" % forts.title(to))
	else:
		feel("doubt", 18.0, "그 뒤로 둘을 봤다는 사람이 없다")


func _then_bitten_hid(c: Dictionary) -> void:
	var key := key_of(c)
	if _r.randf() < 0.5:
		player.vit.doubt = 0.0
		feel("proud", 18.0, "못에 긁힌 자국이었다고 한다. 믿어 주길 잘했다")
		note(key, "접은 공책 종이\n\n그냥 못에 긁힌 거였대요.\n동생이 미안하대요. 저는 안 미안해요. 고마워요.")
		return
	fewer(key, 2, false)
	fewer(key, 1)
	forts.of(key)["power"] = maxf(1.0, forts.of(key)["power"] - 24.0)
	forts.like(key, -16.0)
	player.vit.doubt = 0.0
	feel("guilt", 42.0, "내가 말했으면 그날 밤은 없었을 거다")
	tell("보육원 쪽에서 밤새 종소리가 났다고 한다. 안에서부터였다고 한다")


# ---------------------------------------------------------------- 3. 작은 도둑

## 거점의 보관함과 냉장고에 넣어 둔 먹을 것: [칸, 담긴 곳, 물건]
func pantry() -> Array:
	var out := []
	for cell: Vector2i in world.facilities:
		if not world.facilities[cell]["type"] in ["N", "E"] or not (world.is_my_zone(cell) or world.by_zone(cell)):      # 시설이 놓인 칸은 구역으로 안 쳐요
			continue
		var box: Dictionary = world.facilities[cell]["items"]
		for id: String in ["can", "food", "ramen", "jerky"]:
			if int(box.get(id, 0)) >= 2:
				out.append([cell, box, id])
	return out


func _begin_thief() -> bool:
	if pantry().is_empty():
		return false
	state["thief"] = {"day": cycle.day, "n": 0, "took": {}, "step": "wait"}
	_pilfer(state["thief"])
	return true


func _pilfer(c: Dictionary) -> bool:
	var all := pantry()
	if all.is_empty():
		return false
	var one: Array = all[_r.randi() % all.size()]
	var n := mini(2, int(one[1][one[2]]) - 1)
	one[1][one[2]] = int(one[1][one[2]]) - n
	c["took"][one[2]] = int(c["took"].get(one[2], 0)) + n
	c["at"] = [one[0].x, one[0].y]
	c["n"] = int(c["n"]) + 1
	c["step"] = "wait"
	c["go"] = world.now + _r.randf_range(60.0, 400.0)
	world.touch(one[0])
	tell("%s 수가 안 맞는다. 먼지 위에 아주 작은 발자국이 있다" % Gear.label(one[2]))
	return true


## 담 밖으로 달아나는 아이. 뒤를 밟으면 동생들이 있는 데로 가요
func _sneak(c: Dictionary, dt: float) -> void:
	var s := actor("thief")
	match String(c["step"]):
		"wait":
			var home := world.center_of(Vector2i(int(c["at"][0]), int(c["at"][1])))
			if world.now > float(c["go"]) and not cycle.is_night and not player.asleep and player.level == 0 and player.vehicle == null and world.floors.now == 0 and player.position.distance_to(home) < 700.0:
				var from: Vector2i = main._cell_around_player(_r, 330.0, 480.0)
				var nest := _nook(world.center_of(from)) if from.x >= 0 else Vector2.INF
				if not nest.is_finite():
					c["go"] = world.now + 60.0
					return
				c["nest"] = [nest.x, nest.y]
				c["step"] = "run"
				c["lost"] = 0.0
				s = people._make(world.center_of(from), "roam", "", 1 + _r.randi() % 2)
				s.mind = _mind("thief", "")
				s.go = nest
				s.pace = 150.0
				cast["thief"] = s
				tell("작은 그림자가 통조림을 안고 뛰어간다")
		"run":
			if s == null:
				c["step"] = "wait"
				c["go"] = world.now + 300.0
				return
			var nest := Vector2(c["nest"][0], c["nest"][1])
			var d := s.position.distance_to(player.position)
			s.go = nest
			s.pace = 205.0 if d < 260.0 else (150.0 if d < 700.0 else 70.0)      # 너무 멀어지면 숨을 고르느라 느려져요
			if s.position.distance_to(nest) < 30.0:
				c["step"] = "nest"
				s.sitting = false
				_little_ones(s)
			elif d > 1500.0:
				c["lost"] = float(c["lost"]) + dt
				if c["lost"] > 12.0:
					_drop("thief")
					c["step"] = "gone"
		"nest":
			if s == null:
				c["step"] = "gone"
				return
			s.go = Vector2.INF
			if s.position.distance_to(player.position) > 1900.0:
				_drop("thief")
				c["step"] = "gone"
			elif not c.get("seen", false) and s.position.distance_to(player.position) < 230.0:
				c["seen"] = true
				s.say("…오지 마요. 얘네는 아무것도 몰라요. 제가 훔쳤어요")
		"gone":
			# 놓쳤으면 다음 날 또 와요
			if int(c["n"]) >= 4:
				finish("thief")
			elif cycle.day > int(c["day"]):
				c["day"] = cycle.day
				if not _pilfer(c):
					finish("thief")


## 아이들이 숨어 지낼 만한, 벽에 붙은 구석
func _nook(from: Vector2) -> Vector2:
	for i in 240:
		var c := world.cell_of(from + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(620.0, 1150.0))
		if not world.is_open(c) or world.zone_of(c) >= 0:
			continue
		var walls := 0
		for d: Vector2i in WorldMap.DIRS:
			walls += int(world.roof_of(c + d) > 0)
		if walls > 0:
			return world.center_of(c)
	return Vector2.INF                   # 들판에는 숨을 데가 없어요


func _little_ones(s: Survivor) -> void:
	for i in 2:
		var t := people._little(s)
		t.sitting = true
		t.tall = 0.8 + 0.04 * i
		for a in 12:
			var at := s.position + Vector2.from_angle(a * TAU / 12.0 + i * PI) * 38.0
			if world.can_stand(at, Survivor.RADIUS, 0):
				t.position = at
				break
	var c := world.cell_of(s.position)
	for e: Array in [[Vector2i(1, 0), "mattress"], [Vector2i(0, 1), "pot"], [Vector2i(1, 1), "trash"]]:
		if forts._clear_of_people(c + e[0]):
			world.put_thing(c + e[0], {"id": e[1], "rot": 0})


func _thief_acts(ask: CaseAsk) -> Array:
	var c: Dictionary = state.get("thief", {})
	if c.is_empty() or c["step"] != "nest":
		return []
	var s := ask.s
	var out := [["못 본 걸로 하기", func() -> void:
		feel("proud", 15.0, "통조림 뚜껑을 돌아가며 핥던 아이들이 생각난다")
		finish("thief")
		after(4, "thief_let", c)
		_part(s, "…진짜요? 안 때려요?")
		ask.done = true]]
	if have("food") + have("can") >= 2:
		out.append(["가진 것도 나눠 주고, 문 앞에 조금씩 내놓겠다고 하기", func() -> void:
			var left := 2
			for id: String in ["food", "can"]:
				var n := mini(left, have(id))
				player.add_item(id, -n)
				left -= n
			feel("proud", 26.0, "이제 훔치지 않아도 된다고 말해 줬다")
			finish("thief")
			after(3, "thief_friend", c)
			_part(s, "그럼 저 이제 도둑 아니에요? …잘 먹겠습니다, 해. 얼른")
			ask.done = true])
	var k := people.nearest_fort(true)
	if k.x >= 0:
		out.append(["%s까지 데려다주겠다고 하기" % forts.title(k), func() -> void:
			forts.of(k)["told"] = true
			finish("thief")
			cast.erase("thief")
			s.mind = {"kind": "kids", "wait": 200.0, "said": true, "near": true, "still": 9.0, "leave": false, "name": false, "fed": true, "follow": true, "sib": s.mind.get("sib")}
			s.say("셋 다요? …셋 다 가도 돼요?")
			ask.done = true])
	out.append(["도로 빼앗기", func() -> void:
		for id: String in c["took"]:
			player.add_item(id, int(c["took"][id]))
		feel("guilt", 28.0, "통조림을 도로 받을 때 아무도 안 울었다. 그게 더 나쁘다")
		finish("thief")
		after(2, "thief_took", c)
		_part(s, "…네. 죄송합니다")
		ask.done = true])
	return out


func _then_thief_let(_c: Dictionary) -> void:
	tell("문 앞에 뭐가 놓여 있다. 반짝이는 부품을 색깔대로 늘어놨다")
	_gift({"part": 1, "scrap": 3})


func _then_thief_friend(_c: Dictionary) -> void:
	tell("문틈에 쪽지가 끼워져 있다. \"어떤 아저씨들이 이 집 얘기 했어요. 오늘은 불 끄고 있어요\"")
	truce = maxi(truce, cycle.day + 2)
	feel("proud", 10.0, "작은 이웃이 생겼다")
	_gift({"part": 1, "battery": 1})


func _then_thief_took(_c: Dictionary) -> void:
	feel("guilt", 12.0, "그 구석에 다시 가 봤더니 매트리스만 남아 있었다")


## 내 가방 대신 발치에 놔둬요
func _gift(items: Dictionary) -> void:
	world.drop_loot(world.cell_of(world._free_spot(player.position)), 0, items)


# ---------------------------------------------------------------- 4. 문 두드리는 소리

func _knock(c: Dictionary, dt: float) -> void:
	var s := actor("knock")
	match String(c["step"]):
		"wait":
			if not cycle.is_night:
				finish("knock")
			elif world.now > float(c["at"]) and player.in_safe_zone and player.level == 0 and world.floors.now == 0 and world.is_indoor(world.cell_of(player.position)):
				var spot := _doorstep()
				if spot.is_empty():
					finish("knock")
					return
				knock_at(c, spot)
		"run", "door":
			var door := Vector2i(int(c["door"][0]), int(c["door"][1]))
			if s == null:
				_silence(c, false)
				return
			if world.broken_doors.has(door):
				_silence(c, true)
				return
			if world.tile_at(door) == "o" and s.position.distance_to(player.position) < 500.0:
				# 문이 열렸어요
				c["step"] = "in"
				c["left"] = 14.0
				s.pace = 215.0
				s.say("고마워요… 닫아요, 빨리 닫아요!")
				return
			if c["step"] == "run":
				if s.position.distance_to(world.center_of(door)) < 80.0:
					c["step"] = "door"
					c["left"] = 26.0
				return
			c["left"] = float(c["left"]) - dt
			c["beat"] = float(c.get("beat", 0.0)) - dt
			if c["beat"] <= 0.0:
				c["beat"] = 3.4
				var at := s.position
				for i in 3:              # 쾅, 쾅, 쾅
					get_tree().create_timer(i * 0.24).timeout.connect(func() -> void:
						Sfx.play("bash", at, -3.0 - i * 1.5, 1.35)
						world.jolted.emit(door, 0.95))
				world.make_noise(s.position, 260.0)
				s.stab_t = 0.25
				s.say(["저기요! 안에 있죠? 문 좀 열어 줘요!", "제발요, 저 사람이에요! 물리지 않았어요!", "불빛 봤어요! 안에 있는 거 알아요! 제발!", "온다, 온다고요…"][_r.randi() % 4])
			if c["left"] <= 0.0:
				_silence(c, true)
		"in":
			if s == null:
				finish("knock")
				return
			s.go = player.position if s.position.distance_to(player.position) > 70.0 else Vector2.INF
			c["left"] = float(c["left"]) - dt
			if c["left"] <= 0.0 or s.position.distance_to(player.position) < 74.0:
				s.mind["safe"] = true
				feel("proud", 28.0, "문을 열어 줬다. 숨소리가 가라앉을 때까지 같이 앉아 있었다")
				finish("knock")
				s.say("살았다… 진짜 안 열어 줄 줄 알았어요")


## 지금 숨어 있는 곳의 문 [문, 바깥 칸]
func _doorstep() -> Array:
	var here := world.cell_of(player.position)
	for r in range(1, 16):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or world.tile_at(c) != "d":
					continue
				for d: Vector2i in WorldMap.DIRS:
					if world.is_open(c + d) and world.zone_of(c + d) < 0 and world.zone_of(c - d) == world.zone_of(here):
						return [c, c + d]
	return []


func knock_at(c: Dictionary, spot: Array) -> void:
	var out := world.center_of(spot[1])
	var from := out
	for i in 60:
		var at := out + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(420.0, 620.0)
		if world.is_open(world.cell_of(at)) and world.zone_of(world.cell_of(at)) < 0:
			from = at
			break
	var s := people._make(from, "roam")
	s.mind = _mind("knock", "")
	s.bag = true
	s.go = out
	s.pace = 190.0
	cast["knock"] = s
	c["door"] = [spot[0].x, spot[0].y]
	c["out"] = [out.x, out.y]
	c["step"] = "run"
	for i in 4:
		var at := world._free_spot(from + (from - out).normalized() * (170.0 + 40.0 * i))
		var z: Zombie = main.make_zombie_at(at, "walker")
		z.runs = i == 0
		z.alert(out)
	Sfx.play_toward("shout", from, -12.0, 1.1)
	main.sleep.wake("")
	tell("바깥에서 누가 뛰어온다. 그 뒤로 발소리가 여럿이다")


## 문을 안 열었어요
func _silence(c: Dictionary, ran: bool) -> void:
	var s := actor("knock")
	if s != null:
		people.send_off(s, 200.0)
		cast.erase("knock")
	finish("knock")
	if not c.has("out"):
		return
	tell("두드리는 소리가 뚝 그쳤다" if ran else "문밖이 조용해졌다")
	feel("guilt", 26.0, "문을 두드리던 소리가 아직도 들린다")
	after(1, "knock_morning", {"out": c["out"]})


func _then_knock_morning(c: Dictionary) -> void:
	var at := Vector2(c["out"][0], c["out"][1])
	if world.is_loaded(world.sector_key(world.cell_of(at))):
		var spot := world._free_spot(at)
		world.drop_loot(world.cell_of(spot), 0, {"can": 1, "bandage": 1})
		world.put_thing(world.cell_of(world._free_spot(spot + Vector2(48, 0))), {"id": "note", "rot": 0, "text": "문 앞에 떨어진 수첩\n\n가운데가 접혀 있다.\n\n\"불 켜진 집이 있다. 저기까지만 가면 된다.\""})
	feel("guilt", 8.0, "문 앞에 가방이 하나 놓여 있었다")


func _knock_acts(ask: CaseAsk) -> Array:
	var s := ask.s
	if not s.mind.get("safe", false):
		return []
	var out := []
	if main.company.mates().size() < Company.MOST:
		out.append(["같이 지내자고 하기", func() -> void:
			var f: Friend = main.company.meet(s.position, false)
			f.who = s.who
			f.bond = 66.0
			f.say("짐은 없어요. 대신 뭐든 할게요")
			cast.erase("knock")
			s.queue_free()
			ask.done = true])
	out.append(["아침까지만 있다 가라고 하기", func() -> void:
		_gift({"ammo:9mm": 8, "painkiller": 1})
		_part(s, "충분해요. 이거라도 받아요. 정말로요")
		ask.done = true])
	return out


# ---------------------------------------------------------------- 5. 약탈자의 거래

func _begin_deal() -> bool:
	var can := friends(func(k: Vector2i, f: Dictionary, kind: String) -> bool: return f["met"] and kind != "post" and people._lair_near(k, 14).x >= 0)
	if can.is_empty() or cycle.day < 5:
		return false
	var den := people._lair_near(can[0], 14)
	state["deal"] = {"key": [can[0].x, can[0].y], "den": [den.x, den.y], "day": cycle.day, "at": world.now + _r.randf_range(200.0, 2400.0)}
	return true


func _envoy(c: Dictionary) -> void:
	var here := actor("deal")
	if c.get("sent", false) and (here == null or here.mind["leave"]):
		finish("deal")              # 대꾸를 안 했더니 그냥 갔어요
		return
	if actor("deal") != null or c.get("sent", false) or world.now < float(c["at"]) or cycle.is_night or player.level != 0 or player.vehicle != null or world.floors.now != 0 or player.asleep:
		return
	var cell: Vector2i = main._cell_around_player(_r, main.view_reach() * 0.6, main.view_reach())
	if cell.x < 0:
		return
	send_envoy(c, world.center_of(cell))


func send_envoy(c: Dictionary, at: Vector2) -> void:
	c["sent"] = true
	var s := people._make(at, "roam")
	s.coat = Color("2c2a2e")
	s.hold = "w_pistol"
	s.gun = true
	s.bag = true
	s.mind = _mind("deal", "총은 안 꺼낼게. 얘기만 하자고. 서로 좋은 얘기")
	s.go = player.position
	s.pace = 110.0
	cast["deal"] = s


func _deal_acts(ask: CaseAsk) -> Array:
	var c: Dictionary = state.get("deal", {})
	if c.is_empty():
		return []
	var s := ask.s
	var key := key_of(c)
	return [
		["뒷문이 어디인지 말해 주기", func() -> void:
			truce = cycle.day + 12
			feel("doubt", 30.0, "너무 쉽게 말해 버렸다")
			finish("deal")
			after(1, "deal_sold", c)
			_part(s, "말이 통하네. 당신 집은 앞으로 우리 눈에 안 보여")
			ask.done = true],
		["모른다고 하기", func() -> void:
			main.shop.grudge = minf(100.0, main.shop.grudge + 25.0)
			anger(1)
			feel("proud", 9.0, "%s 사람들은 이 일을 영영 모를 거다" % forts.title(key))
			feel("doubt", 16.0, "그 사람이 내 얼굴을 오래 봤다")
			finish("deal")
			_part(s, "그래? 그럼 밤에 문 잘 잠그고 자")
			ask.done = true],
		["엉뚱한 문을 말해 주기", func() -> void:
			truce = maxi(truce, cycle.day + 2)
			feel("doubt", 34.0, "거짓말한 게 들통나는 데 며칠이나 걸릴까")
			finish("deal")
			after(2, "deal_lied", c)
			_part(s, "확실하지? …확실해야 할 거야")
			ask.done = true],
	]


func _then_deal_sold(c: Dictionary) -> void:
	var key := key_of(c)
	if not forts.alive(key):
		return
	forts.of(key)["power"] = 0.0
	if forts.here.has(key):
		forts.besiege(key)
	else:
		forts.fall(key, cycle.day)
	tell("%s 쪽 하늘에 검은 연기가 올라온다" % forts.title(key))
	feel("guilt", 48.0, "뒷문은 내가 알려 줬다")


func _then_deal_lied(c: Dictionary) -> void:
	var den := key_of(c, "den")
	if _r.randf() < 0.55:
		var l := people.of(den)
		if not people._gang.has(den):
			l["left"] = maxi(1, int(l["left"]) - 3)
		player.vit.doubt = 0.0
		forts.like(key_of(c), 12.0, true)
		feel("proud", 16.0, "그 문 앞에는 죽은 자들만 있었다. 놈들 셋이 못 돌아갔다고 한다")
	else:
		anger(0)
		main.shop.grudge = minf(100.0, main.shop.grudge + 50.0)
		tell("문짝에 칼로 새긴 글씨가 있다. \"거짓말쟁이\"")
		feel("doubt", 30.0, "놈들이 우리 집을 안다")


# ---------------------------------------------------------------- 6. 엿들은 습격

func _begin_warn() -> bool:
	if have("radio") <= 0:
		return false                 # 라디오가 있어야 들을 수 있는 일이에요
	var here := world.sector_key(world.cell_of(player.position))
	var can := friends(func(k: Vector2i, _f: Dictionary, kind: String) -> bool:
		var den := people._lair_near(k, 9)
		return kind != "post" and den.x >= 0 and Traces._cheb(den, here) <= Eaves.REACH + 4, 18.0)
	if can.is_empty():
		return false
	can.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return forts.plan_of(a)["kind"] == "orphan" and forts.plan_of(b)["kind"] != "orphan")
	var den := people._lair_near(can[0], 9)
	state["warn"] = {"key": [can[0].x, can[0].y], "den": [den.x, den.y], "day": cycle.day, "heard": false, "told": false, "kills": 0}
	return true


## 소굴의 무전에서 들리는 말 (eaves.gd)
func overheard(den: Vector2i) -> Array:
	var c: Dictionary = state.get("warn", {})
	if c.is_empty() or key_of(c, "den") != den or c.has("night") or not allowed("warn"):
		return []
	var key := key_of(c)
	var kids: bool = forts.plan_of(key)["kind"] == "orphan"
	return [["오늘 밤이다. %s." % forts.title(key), {"name": "소굴", "den": den}], ["  …거긴 애들밖에 없잖아요." if kids else "  거기 담이 높던데요."], ["그러니까 쉽지." if kids else "망루에 사람이 없어. 며칠째 봤어."],
		["해 지면 다 나간다. 여기는 하나만 남아.", {"warn": true, "fort": key}], ["  애들은 어떡해요?" if kids else "  사람들은 어떡해요?"], ["…묻지 마."]]


func learn_warn() -> void:
	if state.has("warn") and not state["warn"]["heard"]:
		state["warn"]["heard"] = true
		feel("doubt", 14.0, "오늘 밤 일을 나만 알고 있다")


func _warn_acts(c: Dictionary, ask: Forts.FortAsk) -> Array:
	if not c["heard"] or c["told"] or c.has("night"):
		return []
	return [["오늘 밤 약탈자가 온다고 알리기", func() -> void:
		c["told"] = true
		forts.like(ask.key, 12.0)
		feel("proud", 12.0, "말해 주러 뛰어간 길이 하나도 안 멀었다")
		player.vit.doubt = 0.0
		ask.line = "오늘 밤이요? …얘들아, 다락으로. 문마다 책상 붙여요. 말해 줘서 고마워요. 정말로요."]]


## 밤이 되면 소굴이 비고, 요새가 지도에 있으면 놈들이 정말로 와요
func _raid_tonight(c: Dictionary) -> void:
	if c.has("night"):
		return
	c["night"] = cycle.day
	var key := key_of(c)
	var den := key_of(c, "den")
	var l := people.of(den)
	if int(l["cleared"]) > 0:
		return
	if not people._gang.has(den):
		c["away"] = maxi(0, int(l["left"]) - 1)
		l["left"] = 1
	after(1, "warn", c)
	if not forts.here.has(key):
		return
	var gate := forts.gate_at(key)
	c["men"] = 0
	for i in 200:
		if int(c["men"]) >= 5:
			break
		var at := gate + Vector2(forts.plan_of(key)["out"]).rotated(_r.randf_range(-1.1, 1.1)) * _r.randf_range(650.0, 1000.0)
		if not world.is_open(world.cell_of(at)) or world.zone_of(world.cell_of(at)) >= 0:
			continue
		var r := Raider.new()
		r.world = world
		r.player = player
		r.camp = gate + Vector2(forts.plan_of(key)["out"]) * 110.0
		r.position = at
		r.weapon = "gun" if int(c["men"]) % 3 == 0 else "blade"
		r.set_meta("lair", true)
		r.set_meta("warn", true)
		main.raiders.add_child(r)
		c["men"] = int(c["men"]) + 1
	tell("어둠 속에서 낮은 휘파람 소리가 오간다")


func _then_warn(c: Dictionary) -> void:
	finish("warn")
	var key := key_of(c)
	var den := key_of(c, "den")
	var l := people.of(den)
	var raided := int(l["cleared"]) >= int(c["night"])
	var men := get_tree().get_nodes_in_group("raiders").filter(func(r: Node) -> bool: return r.has_meta("warn"))
	var left := men.size()
	for r: Raider in men:
		r.camp = Vector2.INF            # 날이 밝으면 흩어져요
		r.state = Raider.State.FLEE
	if not raided and c.has("away") and not people._gang.has(den):
		l["left"] = int(l["left"]) + maxi(0, int(c["away"]) - (int(c.get("men", 0)) - left))
	if not forts.alive(key):
		return
	var helped: bool = int(c.get("men", 0)) > 0 and left <= 1
	var chance := 1.0 if helped else (0.86 if c["told"] else 0.2)
	if _r.randf() < chance:
		if c["told"] or helped:
			forts.like(key, 26.0 if helped else 16.0, true)
			feel("proud", 34.0 if helped else 26.0, "%s의 아침 연기가 평소처럼 올라왔다" % forts.title(key))
			note(key, "문 앞 상자에 붙은 쪽지\n\n다들 무사해요.\n말해 준 사람 거라고 한 그릇 남겨 뒀는데, 식어서 우리가 먹었어요.\n다음엔 따뜻할 때 와요.")
		return
	forts.of(key)["power"] = maxf(1.0, forts.of(key)["power"] - 30.0)
	if forts.plan_of(key)["kind"] == "orphan":
		fewer(key, 2, false)
		var r := RandomNumberGenerator.new()
		r.seed = hash([key, cycle.day])
		if not people._gang.has(den) and int(l["cleared"]) == 0:
			l["held"].append(Traces.someone(r))
	else:
		forts.of(key)["dead"] = int(forts.of(key)["dead"]) + 2
	if c["heard"]:
		feel("guilt", 38.0 if not raided else 22.0, "나는 알고 있었다. 라디오를 끄고 잤다" if not raided else "놈들이 비운 소굴에서 통조림을 세는 동안이었다")
		tell("%s 쪽이 조용하다. 아침 연기가 안 올라온다" % forts.title(key))


# ---------------------------------------------------------------- 7. 항복한 약탈자

## 약탈자가 쓰러지기 직전 (raider.gd). 손을 들면 true
func beaten(r: Raider) -> bool:
	if r.has_meta("stiff"):
		return false
	if not auto or not rested("surrender") or r.has_meta("warn") or r.position.distance_to(player.position) > 500.0 or player.level != 0 or player.vehicle != null:
		return false
	for o: Node2D in get_tree().get_nodes_in_group("raiders"):
		if o != r and not o.is_queued_for_deletion() and o.position.distance_to(r.position) < 520.0:
			return false                 # 곁에 제 편이 있으면 안 꿇어요
	if _r.randf() < 0.5:
		r.set_meta("stiff", true)         # 이놈은 끝까지 버텨요
		return false
	give_up(r)
	return true


func give_up(r: Raider) -> void:
	state["surrender"] = {"day": cycle.day}
	player.money += r.carrying_money       # 훔친 것도 내려놔요
	player.stash_parts += r.carrying_parts
	player.stash_scrap += r.carrying_scrap
	var s := people._make(r.position, "roam")
	s.coat = Color("26262b")
	s.mind = _mind("surrender", "")
	s.mind["said"] = true
	s.mind["wait"] = 150.0
	s.sitting = true
	s.go = Vector2.INF
	cast["surrender"] = s
	r.queue_free()
	s.say("그만! 졌어! …졌다고. 총 버렸어. 봐, 버렸잖아")


func _surrender_acts(ask: CaseAsk) -> Array:
	if not state.has("surrender"):
		return []
	var s := ask.s
	var end := func(days: int, good: float, said: String) -> void:
		finish("surrender")
		after(days, "surrender", {"good": good, "who": s.who})
		_part(s, said)
		ask.done = true
	var out := [["보내 주기", func() -> void:
		feel("doubt", 24.0, "보내 준 사람이 어느 쪽으로 갔는지 자꾸 보게 된다")
		end.call(3, 0.5, "…진짜 가도 돼? 뒤에서 쏘는 거 아니지?")]]
	if player.bandages > 0:
		out.append(["붕대를 감아 주고 보내기", func() -> void:
			player.bandages -= 1
			player.gain_tree_xp("medic", 8.0)
			feel("proud", 14.0, "손이 떨려서 매듭은 내가 묶어 줬다")
			feel("doubt", 10.0, "보내 준 사람이 어느 쪽으로 갔는지 자꾸 보게 된다")
			end.call(3, 0.85, "왜 이렇게까지 해? …이름이 뭐야. 아니, 됐어. 얼굴 봤으니까")])
	out.append(["가진 걸 두고 가게 하기", func() -> void:
		_gift({"ammo:9mm": 9, "can": 2, "scrap": 2})
		feel("doubt", 18.0, "주머니까지 다 털린 사람의 눈이 생각난다")
		end.call(3, 0.3, "다 가져가. 신발은 남겨 줘. …고맙다고는 안 해")])
	out.append(["살려 보내지 않기", func() -> void:
		finish("surrender")
		cast.erase("surrender")
		Sfx.play("hit", s.position)
		get_tree().call_group("fx_view", "corpse", s.position, s.look, "raider")
		world.drop_loot(world.cell_of(s.position), 0, {"ammo:9mm": 9, "can": 2, "scrap": 2})
		s.queue_free()
		player.vit.stress = minf(100.0, player.vit.stress + 35.0)
		feel("guilt", 40.0, "손을 들고 있던 사람이었다")
		ask.done = true])
	return out


func _then_surrender(c: Dictionary) -> void:
	player.vit.doubt = 0.0
	if _r.randf() < float(c["good"]):
		if people.add_tip(true):
			tell("문틈에 약도가 끼워져 있다. \"빚 갚았다. %s\"" % c["who"])
		else:
			tell("문 앞에 상자가 놓여 있다. \"빚 갚았다. %s\"" % c["who"])
			_gift({"ammo:9mm": 14, "can": 3, "part": 1})
		truce = maxi(truce, cycle.day + 3)
		feel("proud", 20.0, "살려 보낸 사람이 빚을 갚았다")
	else:
		main.shop.grudge = minf(100.0, main.shop.grudge + 40.0)
		anger(0)
		tell("담 너머에서 아는 목소리가 들린다. \"저 집이야. 내가 봤어\"")
		feel("doubt", 26.0, "보내 준 사람이 친구들을 데려왔다")


# ---------------------------------------------------------------- 8. 약 한 병, 환자 둘

func _begin_dose() -> bool:
	var mates: Array = main.company.mates()
	if mates.is_empty():
		return false
	var can := friends(func(_k: Vector2i, f: Dictionary, kind: String) -> bool: return f["met"] and kind != "post", 18.0)
	if can.is_empty():
		return false
	can.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return forts.plan_of(a)["kind"] == "clinic" and forts.plan_of(b)["kind"] != "clinic")
	var f: Friend = mates[0]
	state["dose"] = {"key": [can[0].x, can[0].y], "who": f.who, "day": cycle.day, "mate": false, "doc": false}
	f.health = minf(f.health, 45.0)
	f.say("좀 추워서요. 아니에요, 괜찮아요. 걸을 수 있어요")
	player.add_item("antibiotic", 1)
	tell("%s 이마가 불덩이다. 라디오에서는 %s 의사도 못 일어난다고 한다. 가방 바닥에 항생제가 딱 한 병 있다" % [f.who, forts.title(can[0])])
	forts.of(can[0])["told"] = true
	after(2, "dose", state["dose"])
	return true


func _dose_fort(c: Dictionary, ask: Forts.FortAsk) -> Array:
	if c["doc"]:
		return []
	if have("antibiotic") <= 0:
		return [["의사가 어떤지 묻기", func() -> void: ask.line = "어제부터 물도 못 삼켜요. 약이 있는 사람은 다들 자기 쓸 것밖에 없대요."]]
	return [["의사에게 항생제 주기", func() -> void:
		player.add_item("antibiotic", -1)
		c["doc"] = true
		forts.like(ask.key, 22.0, true)
		feed_fort(ask.key, 20.0)
		ask.line = "이걸 우리한테요? …당신 일행도 아프다고 들었는데."]]


func feed_fort(key: Vector2i, v: float) -> void:
	forts.of(key)["power"] = clampf(forts.of(key)["power"] + v, 1.0, 100.0)


## 동료에게 하는 일 (company.gd)
func friend_acts(f: Friend) -> Array:
	var c: Dictionary = state.get("dose", {})
	if c.is_empty() or c["who"] != f.who or c["mate"] or have("antibiotic") <= 0:
		return []
	return [["항생제 먹이기", func() -> void:
		player.add_item("antibiotic", -1)
		c["mate"] = true
		f.bond = minf(100.0, f.bond + 22.0)
		f.say("이거… 하나뿐이라고 했잖아요")]]


func _then_dose(c: Dictionary) -> void:
	if state.has("dose"):
		c = state["dose"]
	finish("dose")
	var key := key_of(c)
	var f: Friend = null
	for one: Friend in main.company.mates():
		if one.who == c["who"]:
			f = one
	if c["mate"] and c["doc"]:
		if f != null:
			f.health = Friend.FULL
		feel("proud", 38.0, "한 병을 더 찾아냈다. 둘 다 일어났다")
		return
	if c["mate"]:
		if f != null:
			f.health = Friend.FULL
		feed_fort(key, -34.0)
		feel("proud", 8.0, "%s 다시 웃는다" % Items.ko(String(c["who"]), "이가"))
		feel("guilt", 18.0, "%s 의사는 새벽에 갔다고 한다" % forts.title(key))
		return
	if c["doc"]:
		note(key, "처방전 뒷면에 쓴 글\n\n덕분에 일어났습니다.\n그날 이후로 열한 명을 봤어요.\n당신 일행 이야기를 나중에 들었습니다. 뭐라고 해야 할지 모르겠습니다.")
		feel("proud", 14.0, "그 의사가 살아서 다른 사람들을 살린다")
	else:
		feed_fort(key, -34.0)
		feel("guilt", 22.0, "약은 가방에 그대로 있었다" if have("antibiotic") > 0 else "둘 다 못 살렸다")
	if f != null and _r.randf() < 0.65:
		tell("새벽에 %s의 숨소리가 멎었다. 담요를 끝까지 덮어 줬다" % c["who"])
		if not f.cargo.is_empty():
			world.drop_loot(world.cell_of(f.position), 0, f.cargo)
		f.give_back()
		main.company.gone(f)
		f.queue_free()
		feel("guilt", 34.0, "%s 마지막까지 괜찮다고 했다" % Items.ko(String(c["who"]), "은는"))
	elif f != null:
		f.health = 55.0
		f.bond = maxf(8.0, f.bond - 25.0)
		f.say("…살아 있네요. 약은, 됐어요. 말 안 해도 돼요")


# ---------------------------------------------------------------- 9. 경보기

## 갇힌 사람의 창가를 차릴 때 (people.gd)
func by_window(key: Vector2i, out: Vector2i) -> void:
	if auto and rested("siren") and cycle.day >= FROM:
		for i in 6:
			if set_siren(key, out):
				return


## 창문에서 조금 떨어진 길에 경보기, 그 건너에 좀비가 둘러싼 보급품
func set_siren(key: Vector2i, out: Vector2i) -> bool:
	var spot := func(from: Vector2i, near: int, far: int, off: Vector2i) -> Vector2i:
		for i in 160:
			var c := from + Vector2i(_r.randi_range(-far, far), _r.randi_range(-far, far))
			if Traces._cheb(c, from) >= near and world.sector_key(c) == key and world.is_open(c) and world.is_open(c + Vector2i(1, 0)) and world.zone_of(c) < 0 and (off.x < 0 or Traces._cheb(c, off) >= near + 6):
				return c
		return Vector2i(-1, -1)
	var post: Vector2i = spot.call(out, 9, 18, Vector2i(-1, -1))
	if post.x < 0:
		return false
	var pile: Vector2i = spot.call(post, 7, 20, out)
	if pile.x < 0 or not world.put_thing(post, {"id": "alarm", "rot": 0}):
		return false
	world.put_thing(pile + Vector2i(1, 0), {"id": "heap_cart", "rot": 0})
	world.drop_loot(pile, 0, {"can": 5, "water": 3, "ammo:9mm": 12, "antibiotic": 1, "part": 2})
	state["siren"] = {"key": [key.x, key.y], "day": cycle.day, "post": [post.x, post.y], "pile": [pile.x, pile.y], "out": [out.x, out.y], "step": "set"}
	for i in 9:
		var c := pile + Vector2i(_r.randi_range(-3, 3), _r.randi_range(-3, 3))
		if world.is_open(c):
			main.add_nest(key, c, "walker")
	return true


func near_alarm() -> bool:
	var c: Dictionary = state.get("siren", {})
	return not c.is_empty() and c["step"] == "set" and player.level == 0 and player.vehicle == null and world.center_of(key_of(c, "post")).distance_to(player.position) < 82.0


## 울리는 동안 둘레의 좀비가 그리로 몰려요
func ring(to: Vector2, far: bool) -> void:
	var c: Dictionary = state["siren"]
	c["step"] = "ring"
	c["left"] = 22.0
	c["to"] = [to.x, to.y]
	c["far"] = far


func _alarm(c: Dictionary, dt: float) -> void:
	if c["step"] != "ring":
		return
	var to := Vector2(c["to"][0], c["to"][1])
	c["left"] = float(c["left"]) - dt
	c["beat"] = float(c.get("beat", 0.0)) - dt
	if c["beat"] <= 0.0:
		c["beat"] = 1.6
		Sfx.play("siren", to, 0.0)
		for z: Zombie in main.zombies.get_children():
			if z.position.distance_to(world.center_of(key_of(c, "post"))) < 1700.0 and z.level == 0:
				z.state = Zombie.State.INVESTIGATE if z.state != Zombie.State.CHASE else z.state
				z.alert(to + Vector2.from_angle(_r.randf() * TAU) * 60.0)
	if c["left"] > 0.0:
		return
	var key := key_of(c)
	finish("siren")
	if not c["far"]:
		return
	# 창문을 두드리던 사람
	for s: Survivor in people.folk():
		if s.duty == "trapped" and s.mind.get("key") == key:
			s.queue_free()
	if people.trapped_in(key):
		people.saved[key] = true
		tell("경보가 멎었다. 창문을 두드리던 소리도 같이 멎었다")
		feel("guilt", 40.0, "세 번씩 두드리던 소리가 멎었다")


# ---------------------------------------------------------------- 10. 모자란 자리

func _begin_seats() -> bool:
	var can := friends(func(k: Vector2i, f: Dictionary, kind: String) -> bool: return f["met"] and not kind in ["post", "orphan"] and forts.mood(k) >= 2 and f["power"] < 45.0 and forts.pen_pal(k).x >= 0)
	if can.is_empty():
		return false
	forts.of(can[0])["power"] = 9.0
	state["seats"] = {"key": [can[0].x, can[0].y], "day": cycle.day, "step": "ask", "took": []}
	return true


func _seats_acts(c: Dictionary, ask: Forts.FortAsk) -> Array:
	if c["step"] != "ask":
		return []
	return [["여기서 같이 나가자고 하기", func() -> void:
		main.open_ask(SeatsAsk.new(self, c))]]


## 몇 명까지 되는지. 차가 있으면 셋, 짐칸을 비우면 넷. 걸어서도 셋이에요
func car_near() -> Vehicle:
	for v: Vehicle in main.vehicles.get_children():
		if v.stats()["cover"] and not v.broken() and v.position.distance_to(player.position) < 900.0 and (v.used or v.fuel > 0.0):
			return v
	return null


func depart(c: Dictionary, who: Array) -> void:
	c["took"] = who
	c["step"] = "ride"
	var key := key_of(c)
	var lead: Survivor = null
	for i: int in who:
		var s := people._make(world._free_spot(player.position), "roam", FOLK[i][0], 2 if FOLK[i][2] == "kid" else 0)
		s.mind = _mind("seats", "")
		s.mind["said"] = true
		s.mind["follow"] = true
		s.mind["lead"] = lead == null
		if lead == null:
			lead = s
	cast["seats"] = lead
	var left := 5 - who.size()
	feel("guilt", 8.0 * left, "남은 사람들이 문을 안에서 닫아 줬다")
	if who.has(0) != who.has(1):
		feel("guilt", 14.0, "봄이가 자꾸 뒤를 돌아본다" if who.has(0) else "할머니가 봄이 신발 한 짝을 쥐고 있다")
	after(1, "seats", {"key": [key.x, key.y], "left": left})


## 다른 요새 문 앞까지 데려가면 돼요
func _ride(c: Dictionary) -> void:
	if c["step"] != "ride":
		return
	c["day"] = cycle.day
	var all := people.folk().filter(func(s: Survivor) -> bool: return s.mind.get("case", "") == "seats")
	if all.is_empty():
		if c.get("out", false):
			finish("seats")
		return
	c["out"] = true
	for k: Vector2i in forts.here:
		if k == key_of(c) or not forts.alive(k) or forts.gate_at(k).distance_to(player.position) > 330.0:
			continue
		for s: Survivor in all:
			if s.kid > 0:
				forts.take_in(k, 1)
			s.queue_free()
		forts.like(k, 10.0 + 6.0 * all.size(), true)
		feed_fort(k, 5.0 * all.size())
		forts.here[k]["say"] = 0.0
		forts._hush(k, "다친 사람부터 안으로! 자리는 만들면 돼요", 6.0)
		feel("proud", 11.0 * all.size(), "%d명이 새 담 안에서 잠들었다" % all.size())
		if 2 in c["took"].map(func(x: Variant) -> int: return int(x)):
			after(2, "seats_doc", {"key": [k.x, k.y]})
		finish("seats")
		return


func _then_seats(c: Dictionary) -> void:
	var key := key_of(c)
	if forts.alive(key):
		forts.of(key)["power"] = 0.0
		if forts.here.has(key):
			forts.besiege(key)
		else:
			forts.fall(key, cycle.day)
	if int(c["left"]) > 0:
		feel("guilt", 7.0 * int(c["left"]), "두고 온 %d명의 이름을 외우고 있다" % int(c["left"]))


func _then_seats_doc(c: Dictionary) -> void:
	note(key_of(c), "약봉지에 쓴 글\n\n살려 줬으니 살려야죠.\n하나는 당신 몫입니다.")
	forts.of(key_of(c))["care_pack"] = 1


# ---------------------------------------------------------------- 사람들에게 말 걸기

## 약속한 자리에 선 사람의 마음 (people.gd의 떠도는 사람과 같은 꼴)
func _mind(id: String, hello: String) -> Dictionary:
	return {"kind": "case", "case": id, "hello": hello, "wait": 120.0, "said": hello == "", "still": 0.0, "leave": false, "name": false}


## 한마디하고 제 갈 길로
func _part(s: Survivor, text: String) -> void:
	s.say(text)
	for id: String in cast.keys():
		if cast[id] is Object and is_instance_valid(cast[id]) and cast[id] == s:
			cast.erase(id)
	s.sitting = false
	people.send_off(s, 120.0)


func _drop(id: String) -> void:
	var s := actor(id)
	if s != null:
		s.queue_free()
	cast.erase(id)


## 떠도는 사람의 흐름에 끼어들 일 (people.gd). 제가 움직이면 true
func moves(s: Survivor, dt: float) -> bool:
	match String(s.mind.get("case", "")):
		"seats":
			if not s.mind["leave"]:
				people.keep_up(s, s.position.distance_to(player.position))
			return true
		"thief", "knock":
			return not s.mind["leave"]
		"surrender":
			if s.mind["leave"]:
				return false
			s.mind["wait"] = float(s.mind["wait"]) - dt
			s.sitting = true
			s.look = people._toward(s, player.position)
			if s.mind["wait"] <= 0.0 or s.position.distance_to(player.position) > 1200.0:
				finish("surrender")
				after(3, "surrender", {"good": 0.4, "who": s.who})
				_part(s, "…간다. 간다고")
			return true
	return false


func case_acts(ask: CaseAsk) -> Array:
	match String(ask.s.mind["case"]):
		"thief": return _thief_acts(ask)
		"knock": return _knock_acts(ask)
		"deal": return _deal_acts(ask)
		"surrender": return _surrender_acts(ask)
	return []


## 요새 사람에게 할 수 있는 일을 더해요 (forts.gd)
func fort_acts(ask: Forts.FortAsk) -> Array:
	var out := []
	for id: String in ["winter", "bitten", "warn", "dose", "seats"]:
		if not state.has(id) or not allowed(id) or key_of(state[id]) != ask.key:
			continue
		var c: Dictionary = state[id]
		if ask.s.kid > 0:
			if id == "bitten" and ask.s == secret(ask.key):
				out.append_array(_bitten_acts(c, ask))
			continue
		match id:
			"winter": out.append_array(_winter_acts(c, ask))
			"warn": out.append_array(_warn_acts(c, ask))
			"dose": out.append_array(_dose_fort(c, ask))
			"seats": out.append_array(_seats_acts(c, ask))
	var f := forts.of(ask.key)
	if int(f.get("care_pack", 0)) > 0 and ask.s.kid == 0:
		out.append(["약봉지 받기", func() -> void:
			f["care_pack"] = 0
			player.add_item("antibiotic", 1)
			player.add_item("painkiller", 2)
			ask.line = "그 의사 양반이 꼭 전해 달랬어요."])
	return out


## 요새 사람이 먼저 꺼내는 말. 없으면 빈 글자
func opening(key: Vector2i, s: Survivor) -> String:
	if s.kid > 0:
		return "…쉿. 여기 앉아요. 아무도 안 볼 때요." if state.has("bitten") and key_of(state["bitten"]) == key and s == secret(key) else ""
	for id: String in ["seats", "winter", "dose"]:
		if state.has(id) and allowed(id) and key_of(state[id]) == key:
			match id:
				"winter": return "애들 셋이 열이 안 내려요. 약은커녕 어제부터 끼니도 못 챙겼어요. 부탁하는 거 염치없는 거 알아요. …그래도 부탁할게요."
				"dose": return "의사 선생이 쓰러졌어요. 남 고치다가 옮았어요. 항생제 한 병이면 되는데, 그 한 병이 없네요."
				"seats":
					if state["seats"]["step"] == "ask":
						return "오늘 밤이 마지막이에요. 담 두 군데가 벌어졌어요. 남은 사람은 다섯. 다 데려가 달라고는 못 하겠어요."
	return ""


## 라디오로 새어 나오는 사정 (radio.gd)
func air() -> Array:
	var out := []
	for e: Array in [["winter", "%s이에요. 아이들 셋이 열이 나요. 해열제든 항생제든, 아니면 먹을 거라도… 있는 분은 상자에 두고 가 주세요."], ["dose", "%s입니다. 우리 의사가 쓰러졌습니다. 항생제가 있는 분을 찾습니다."],
			["seats", "%s, 오늘 밤을 못 넘길 것 같습니다. 차가 있는 분, 듣고 계시면 와 주세요. 다섯 명입니다."]]:
		if state.has(e[0]) and allowed(e[0]) and state[e[0]].get("step", "ask") == "ask":
			var key := key_of(state[e[0]])
			out.append([String(e[1]) % forts.title(key), forts.of(key)])
	return out


# ---------------------------------------------------------------- 옆에 있는 것

## 일이 있는 사람에게 말 걸기 (people.gd)
func talk(s: Survivor) -> bool:
	if s.mind["case"] == "thief" and state.get("thief", {}).get("step", "") != "nest":
		return false                 # 뛰느라 안 들어요
	main.open_ask(CaseAsk.new(self, s))
	return true


func hint() -> String:
	return "E: 경보기 살펴보기" if near_alarm() else ""


func touch() -> bool:
	if near_alarm():
		main.open_ask(AlarmAsk.new(self))
		return true
	return false


class CaseAsk extends Ask:
	var home: Choices
	var s: Survivor

	func _init(h: Choices, one: Survivor) -> void:
		home = h
		s = one

	const LOOKS := {
		"thief": "무릎에 흙이 묻었다. 뒤에 숨은 둘은 훨씬 더 작다",
		"knock": "숨을 고르느라 말을 잘 못 한다",
		"deal": "웃고 있다. 오른손은 주머니에서 안 나온다",
		"surrender": "무릎을 꿇고 두 손을 들었다. 생각보다 어리다",
		"seats": "가방을 끌어안고 바짝 붙어 온다",
	}
	const SAYS := {
		"deal": "%s 알지? 뒷문이 하나 있다던데. 어디야? 말해 주면 당신 집은 안 건드려.",
		"surrender": "나도 하기 싫었어. 안 하면 내가 굶으니까. …어떻게 할 거야?",
		"thief": "일부러 조금만 가져갔어요. 티 안 나게요. 얘네가 며칠을 굶어서…",
	}

	func text() -> String:
		var id: String = s.mind["case"]
		var out: Array[String] = ["%s  ·  %s" % [{"thief": "작은 도둑", "deal": "낯선 사람", "surrender": "약탈자", "seats": "같이 나온 사람"}.get(id, "쫓겨 온 사람"), s.who], "", "[ %s ]" % LOOKS.get(id, "")]
		if SAYS.has(id):
			var line: String = SAYS[id]
			out.append_array(["", "\"%s\"" % (line % home.forts.title(Choices.key_of(home.state["deal"])) if id == "deal" and home.state.has("deal") else line)])
		out.append("")
		out.append_array(Ask.list(home.case_acts(self)))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := home.case_acts(self)
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(s) and not s.is_queued_for_deletion() and not s.mind["leave"] and s.position.distance_to(player.position) < 150.0


class AlarmAsk extends Ask:
	var home: Choices

	func _init(h: Choices) -> void:
		home = h

	func acts() -> Array:
		var c: Dictionary = home.state["siren"]
		return [
			["창문 쪽 거리의 스피커를 울리기", func() -> void:
				home.ring(home.world.center_of(Choices.key_of(c, "out")), true)
				done = true, "보급품을 둘러싼 놈들이 저쪽으로 갈 거다. 거기에는 창문을 두드리는 사람이 있다"],
			["여기서 울리기", func() -> void:
				home.ring(home.world.center_of(Choices.key_of(c, "post")), false)
				home.feel("proud", 18.0, "놈들을 다 내 쪽으로 불렀다. 창가의 사람은 숨을 돌렸을 거다")
				done = true, "창문 밑에 있던 놈들까지 전부 나한테 올 거다"],
		]

	func text() -> String:
		var out: Array[String] = ["비상 경보기", "", "[ 태양광 판이 아직 살아 있다. 거리마다 스피커가 달려 있다 ]", ""]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그대로 두기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return home.near_alarm()


class SeatsAsk extends Ask:
	var home: Choices
	var c: Dictionary
	var pick: Array = []
	var bare := false               # 짐칸을 비웠는지

	func _init(h: Choices, one: Dictionary) -> void:
		home = h
		c = one

	func room() -> int:
		return 4 if bare else 3

	func acts() -> Array:
		var out := []
		for i in Choices.FOLK.size():
			out.append(["[%s] %s" % ["O" if pick.has(i) else "  ", Choices.FOLK[i][0]], func() -> void:
				if pick.has(i):
					pick.erase(i)
				elif pick.size() < room():
					pick.append(i), Choices.FOLK[i][1]])
		var car := home.car_near()
		if car != null and not bare and not car.cargo.is_empty():
			out.append(["짐칸을 비우고 한 자리 더 만들기", func() -> void:
				world.drop_loot(world.cell_of(world._free_spot(car.position)), 0, car.cargo)
				car.cargo = {}
				bare = true])
		if not pick.is_empty():
			out.append(["떠나기      (%d명)" % pick.size(), func() -> void:
				home.depart(c, pick)
				done = true])
		return out

	func text() -> String:
		var car := home.car_near()
		var out: Array[String] = ["모자란 자리", "", "[ %s ]" % ("차에는 %d명까지 탈 수 있다" % room() if car != null else "들키지 않고 걸어서 나가려면 셋이 끝이다"), "", "다섯 사람이 나를 본다. 아무도 먼저 말하지 않는다.", ""]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 아직 못 정하겠다고 하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return c["step"] == "ask" and home.forts.gate_at(Choices.key_of(c)).distance_to(player.position) < 1400.0


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"state": state, "later": later, "done": done, "truce": truce, "wrath": wrath}


func from_save(d: Dictionary) -> void:
	state = d.get("state", {})
	later = d.get("later", [])
	done = d.get("done", {})
	truce = int(d.get("truce", 0))
	wrath = int(d.get("wrath", 0))
	cast.clear()
	# 사람이 나와 있던 일은 다시 불러와도 이어지지 않아요. 처음부터 다시 만나거나, 그냥 지나가요
	for id: String in ["knock", "surrender"]:
		if state.has(id):
			finish(id)
	if state.has("thief") and not state["thief"]["step"] in ["wait", "gone"]:
		state["thief"]["step"] = "wait"
		state["thief"]["go"] = 0.0
	if state.has("deal"):
		state["deal"].erase("sent")
	if state.has("siren") and state["siren"]["step"] == "ring":
		finish("siren")
	if state.has("seats") and state["seats"]["step"] == "ride":
		var c: Dictionary = state["seats"]
		var i := 0
		for n: Variant in c["took"]:
			var s := people._make(world._free_spot(player.position), "roam", FOLK[int(n)][0], 2 if FOLK[int(n)][2] == "kid" else 0)
			s.mind = _mind("seats", "")
			s.mind["said"] = true
			s.mind["follow"] = true
			s.mind["lead"] = i == 0
			i += 1
