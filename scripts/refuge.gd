class_name Refuge
extends Node
## 연구소에서 달아난 세 사람의 집. 로웬 박사의 할머니가 벌을 치던, 길도 없는 숲속의 집이에요.
##   로웬   바이러스를 만든 박사      하나   요람의 조수      이든   문과 전기를 보던 기사
## 셋은 할머니가 벌을 달래던 연기로 좀비가 싫어하는 기피제를 만들었고, 그 통을 사람들이 사는 곳마다 보냈어요.
## 통이 타는 동안 그 둘레에는 좀비가 다가오지 못해요 (world.gd의 kept_out). 요새의 통은 며칠이면 다 타지만(forts.gd의 smoke), 이 집은 늘 새로 피워서 꺼지지 않아요.
## 세 사람은 다치지 않아요: 이야기가 여기서 끊기면 안 되니까요. 첫 부탁을 들어준 뒤로는 통을 이틀에 두 개씩 나눠 줘요.
## 부탁을 차례로 들어주면 연구소가 있는 마을, 검은 출입증, 허름한 집, 치유약이 있는 연구소를 차례로 말로 알려 줘요. 지도에는 안 적히고 들은 말만 남아요 (trail.gd의 heard).

const NAMES: Array[String] = ["로웬", "하나", "이든"]
const COATS: Array[Color] = [Color("e6e3da"), Color("b9d2cc"), Color("5c6470")]
const PANTS: Array[Color] = [Color("4a4a52"), Color("55606a"), Color("3c3a36")]

## 부탁 [누가, 필요한 것, 부탁하는 말, 들어준 뒤의 말]. 뒤의 말은 일이 끝난 다음에 _reward가 이어 붙여요
const TASKS := [
	[0, {"antibiotic": 2, "disinfect": 2, "bandage": 4}, "하나의 팔이 곪고 있어요. 유리에 베인 상처예요. 물린 게 아니에요, 맹세해요. …약이 있어야 해요.", "…고마워요. 정말로요. 당신한테는 말해도 될 것 같네요."],
	[2, {"battery": 4, "wire": 2, "part": 4}, "여기 무전기가 죽었어요. 고치면 사람들이 사는 데마다 기피제가 떨어졌는지 물어볼 수 있는데.", "소리가 들려요? 저기 다들 살아 있네요. …자, 이건 이제 나한테 필요 없어요."],
	[1, {"tissue": 3}, "변한 살이 필요해요. 연구소에 있는 것들, 우는 것이나 네 발로 뛰는 것에서요.\n조금만 떼어서 유리관에 담아 와 줘요.", "아직 움직이네요. …네, 그럼 됐어요. 어디가 멈췄는지 보여요. 그 집이 어디인지 적어 줄게요."],
	[0, {"labdisk": 1}, "소장마다 기록 장치를 하나씩 갖고 있었어요.\n치료제를 어느 동에서 만들었는지는 거기에만 있어요. 붉은 문 안쪽에요.", "잠깐만요. …암호가 할머니 이름이네요. 내가 정한 거예요."],
]

## 그동안의 이야기 (물을 때마다 한 토막씩)
const PAST := [
	["병을 없애려고 시작했어요. 새벽 계획. 멋진 이름이죠.\n죽지 않는 세포를 만들면 아무도 안 아플 줄 알았어요.", "세포는 약속을 지켰어요. 죽지 않았어요. 사람만 죽었죠.", "문을 연 건 나예요. 안에 사람이 남아 있었거든요. 사람인 줄 알았어요. …그날이 막차가 끊긴 날이에요.", "할머니는 벌이 떠나는 집에는 이유가 있다고 했어요. 우리 연구소에는 벌이 한 마리도 안 왔어요."],
	["나는 요람에서 일했어요. 환자들한테 아침마다 이름을 불러 줬어요. 나중에는 환자들이 내 이름을 불렀고요.", "거기 우는 사람을 만나면 먼저 재워 줘요. 울면 다 깨요. …재운다는 게 무슨 뜻인지 알죠.", "유리처럼 비치는 사람들은 눈으로 찾지 말아요. 발소리를 들어요. 그 사람들도 신발은 신었어요."],
	["나는 문을 고치던 사람이에요. 그날 밤 문이 전부 열렸다고 하죠.\n아니에요. 열린 건 하나예요. 하나면 됐어요.", "검은 카드로 첫 문이 열려요. 붉은 문은 소장의 붉은 카드로만 열리고, 기계가 삼켜서 두 번은 못 써요.", "무기고에 방호복이 있어요. 물어도 안 뚫려요.\n입었으면 끝까지 벗지 말아요. 벗다가 죽은 사람을 셋 봤어요.", "불은 안 꺼져요. 땅속 전지가 이십 년은 가요. 내가 달았어요. 잘 달았죠."],
]
const MIST: Array[String] = ["할머니가 벌통에 피우던 연기예요. 쓴쑥하고 재, 그리고 우리가 조금 보탠 것.\n그것들은 이 냄새를 길로 치지 않아요.", "사람들이 사는 데마다 통을 보냈어요. 담 밑에 묻어 두라고요.\n며칠이면 다 타요. 타는 동안은 그것들이 담 앞에서 서성이다가 돌아가요. 사람은 못 막지만요.", "더 만들 수 있으면 온 도시에 뿌렸죠. 쓴쑥은 이 숲에서만 나요. 이틀에 두 통이 다예요."]

var main: Node
var world: WorldMap
var player: Player
var loading := false
var met := false                       # 이야기를 나눈 적이 있는지
var step := 0                          # 들어준 부탁의 수 (TASKS의 몇 번째 차례인지)
var told := {}                         # 누구한테 옛이야기를 몇 토막 들었는지
var fed := 0                           # 꿀을 마지막으로 얻은 날
var handed := -9                       # 기피제 통을 마지막으로 얻은 날
const HAND_DAYS := 2
const HAND_CANS := 2
var warned := false                    # 치유약을 보여 줬는지
var folk: Array[Survivor] = []
var _cans := {}                        # 구역 → [네모, 기피제 통이 있는 칸들]


func _ready() -> void:
	world.sector_loaded.connect(arrive)
	world.sector_unloaded.connect(leave)


# ---------------------------------------------------------------- 자리 (지도를 만들 때 한 번)

static func claim(plan: Region) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, "refuge"])
	for far: int in [40, 20, 6]:
		for i in 900:
			var key := Vector2i(rng.randi_range(8, Region.SW - 9), rng.randi_range(8, Region.SH - 9))
			if not Lab._free(plan, key) or not Traces._lonely(plan, key) or Vector2(key - plan.start_key).length() < far:
				continue
			var clear := true
			for t in plan.towns:
				clear = clear and Vector2(key.x - int(t["x"]), key.y - int(t["y"])).length() > int(t["r"]) + 5
			for l in plan.labs:
				clear = clear and Vector2(key - Vector2i(l["key"])).length() > 8.0
			if clear:
				plan.sites[key] = "refuge"
				plan.refuge = key
				return


static func plan_at(key: Vector2i) -> Dictionary:
	var at := key * 64 + Vector2i(17 + absi(key.x) % 7, 17 + absi(key.y) % 7)
	return {"rect": Rect2i(at, Vector2i(30, 25)), "house": Rect2i(at + Vector2i(5, 3), Vector2i(12, 9)), "shed": Rect2i(at + Vector2i(20, 4), Vector2i(7, 7)), "door": at + Vector2i(12, 15), "sign": at + Vector2i(14, 21)}


static func lay(s: Sector, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var o: Vector2i = p["rect"].position
	Traces._clear(s, p["rect"].grow(-1))
	Buildings.build(s, rng, p["house"], "house", 1)
	Buildings.build(s, rng, p["shed"], "house", 1)
	Traces.put(s, p["sign"], "board", 0, {"text": "나무판에 인두로 지진 글\n\n벌 조심.\n연기 조심.\n박사 조심."})
	for i in 12:
		Traces.put(s, o + Vector2i(4 + i % 4 * 2, 15 + i / 4 * 2), "hive", 0, {"n": i})
	for i in 6:
		Traces.put(s, o + Vector2i(20 + i % 3, 15 + i / 3), "patch")
	for q: Array in [["laundry", 22, 13], ["pot", 13, 17], ["table", 15, 15], ["bucket", 18, 13], ["tires", 27, 13], ["drum", 26, 19], ["drum", 27, 19], ["bucket", 11, 19]]:
		Traces.put(s, o + Vector2i(q[1], q[2]), q[0])
	for c: Vector2i in s.things:
		s.things[c]["owner"] = 1


# ---------------------------------------------------------------- 세 사람

func arrive(key: Vector2i) -> void:
	if loading or world.plan == null or world.test_map or key != world.plan.refuge or not Era.traced() or not folk.is_empty():
		return
	var p := plan_at(key)
	if world.thing_at(p["sign"]).get("id", "") != "board":
		return                          # 이 집이 생기기 전에 적어 둔 구역이에요
	world.set_ward(key, p["rect"])
	for i in 3:
		var s := Survivor.new()
		s.world = world
		s.player = player
		s.bed = Vector2i(-1, -1)
		s.duty = "refuge"
		s.who = NAMES[i]
		s.coat = COATS[i]
		s.pants = PANTS[i]
		s.position = world._free_spot(world.center_of(p["door"]) + Vector2(i * 90 - 90, 30 + i % 2 * 60))
		for k in 5:
			s.spots.append(world._free_spot(world.center_of(p["door"]) + Vector2.from_angle(k * 1.3 + i) * (90.0 + i * 40.0)))
		main.residents.add_child(s)
		folk.append(s)


func leave(key: Vector2i) -> void:
	if world.plan != null and key == world.plan.refuge:
		_send_in(key)


func _send_in(key: Vector2i) -> void:
	for s in folk:
		if is_instance_valid(s):
			s.queue_free()
	folk.clear()
	world.set_ward(key, Rect2i())


func no_bed(cell: Vector2i) -> String:
	return "할머니의 침대다. 하얀 이불이 반듯하게 개어져 있다" if not folk.is_empty() and plan_at(world.plan.refuge)["rect"].has_point(cell) else ""


func touch() -> bool:
	var s: Survivor = main.forts.near
	if s == null or not is_instance_valid(s) or s.duty != "refuge":
		return false
	main.open_ask(TalkAsk.new(self, s))
	return true


# ---------------------------------------------------------------- 부탁

## 지금 이 사람이 부탁할 것이 있는지. 없으면 {}
func need(who: int) -> Dictionary:
	return TASKS[step][1] if step < TASKS.size() and TASKS[step][0] == who else {}


func can_give(want: Dictionary) -> bool:
	for id: String in want:
		if player.get_item(id) < int(want[id]):
			return false
	return not want.is_empty()


static func words(want: Dictionary) -> String:
	var out: Array[String] = []
	for id: String in want:
		out.append("%s %d" % [Items.LIST[id]["name"] if Items.LIST.has(id) else Player.ITEM_NAME[id], want[id]])
	return ", ".join(out)


## 부탁한 것을 건네고, 그 사람이 하는 말을 돌려줘요
func give() -> String:
	var task: Array = TASKS[step]
	for id: String in task[1]:
		player.add_item(id, -int(task[1][id]))
	step += 1
	player.vit.cheer(14.0)
	player.gain_tree_xp("trade", 40.0)
	Sfx.play("levelup", player.position, -6.0)
	return task[3] + "\n" + _reward(step)


## 아직 모르는 연구소 하나. fresh = 마을도 모르는 것부터
func _pick(fresh: bool) -> int:
	var t: Trail = main.trail
	var sure: Dictionary = main.underground.labs.sure
	var best := -1
	var best_d := INF
	for i in t.labs().size():
		if sure.has(i) or fresh and t.towns.has(i) or t.labs()[i]["cure"]:
			continue
		var d := Vector2(Vector2i(t.labs()[i]["key"]) - world.sector_key(world.cell_of(player.position))).length()
		if not fresh and t.towns.has(i):
			d -= 1000.0                 # 마을을 아는 곳부터 집까지 알려 줘요
		if d < best_d:
			best = i
			best_d = d
	return best


func _reward(n: int) -> String:
	var t: Trail = main.trail
	match n:
		1:
			var i := _pick(true)
			if i < 0:
				return "마을은 벌써 다 찾아냈군요. 그럼 카드가 있어야 해요. 이든한테 물어봐요."
			t.know_town(i)
			t.heard(1, i)
			return "우리끼리 부르던 이름은 %s. %s 밑에 있어요.\n마을 사람들은 끝까지 몰랐어요. 알았던 사람은 글을 남겼을지도 모르고요." % [Lab.NAMES[t.labs()[i]["theme"]], t.labs()[i]["name"]]
		2:
			player.add_item("labcard", 1)
			var i := _pick(true)
			if i < 0:
				return "첫 문은 이 검은 카드로 열려요. 다섯 군데가 다 같아요."
			t.know_town(i)
			t.heard(2, i)
			return "첫 문은 이 검은 카드로 열려요. 다섯 군데가 다 같아요.\n그중 하나는 %s 밑이고요. 내가 전기를 끌어 준 데예요." % t.labs()[i]["name"]
		3:
			player.add_item("booster", 2)
			var i := _pick(false)
			if i < 0:
				return "벌써 다 찾아냈네요. 이 주사는 내려가기 전에 맞아요."
			t.know_house(i)
			t.heard(3, i)
			return "%s에서 %s으로 나가면 낡은 집이 있어요. 비슷한 집이 또 있으니까 방향을 잊지 말아요.\n안방 구석의 옷장을 옆으로 밀어요. 이 주사는 내려가기 전에 맞고요." % [t.labs()[i]["name"], _side(i)]
		4:
			for i in t.labs().size():
				if t.labs()[i]["cure"]:
					t.know_house(i)
					t.heard(4, i)
					return "여기 있네요. 새벽 0호. 한 병뿐이에요. %s, %s에서 %s으로 나간 낡은 집 밑이에요.\n가장 안쪽 붉은 문 너머 받침대에요. 부탁이에요. 꺼내 줘요." % [Lab.NAMES[t.labs()[i]["theme"]], t.labs()[i]["name"], _side(i)]
	return ""


## 마을에서 본 허름한 집의 방향
func _side(i: int) -> String:
	var one: Dictionary = main.trail.labs()[i]
	var t: Dictionary = world.plan.towns[one["town"]]
	return Trail.way(Vector2i(t["x"], t["y"]), one["key"])


## 들은 말을 적어 둔 쪽지 (오려 둔 글에서 넘겨 봐요)
func recall(n: int, i: int) -> String:
	var name: String = main.trail.labs()[i]["name"]
	match n:
		1: return "로웬에게 들은 말\n\n%s 밑에 연구소가 있다. 마을 사람이 남긴 글을 찾아볼 것." % name
		2: return "이든에게 들은 말\n\n%s 밑에도 하나 있다. 첫 문은 검은 카드로 열린다." % name
		3: return "하나에게 들은 말\n\n%s에서 %s으로 나간 낡은 집. 안방 구석의 옷장." % [name, _side(i)]
	return "로웬에게 들은 말\n\n새벽 0호. 한 병뿐이다.\n%s에서 %s으로 나간 낡은 집. 옷장 밑. 가장 안쪽 붉은 문 너머." % [name, _side(i)]


## 라디오에 섞여 드는 말 (radio.gd)
func call_out() -> String:
	if world.plan == null or not Era.traced() or met or main.trail.pages() < 4:
		return ""
	var c: Dictionary = main.trail.city_by(world.plan.refuge, 0)
	return "…새벽은 실패했습니다. …아직 사람이면 %s에서 %s으로 오세요. …벌통이 있는 숲입니다. 연기 냄새를 따라…" % [c["name"], Trail.way(Vector2i(c["x"], c["y"]), world.plan.refuge)]


class TalkAsk extends Ask:
	var home: Refuge
	var s: Survivor
	var who := 0
	var line := ""
	var asked := false                 # 부탁을 들었는지

	func _init(h: Refuge, one: Survivor) -> void:
		home = h
		s = one
		who = maxi(0, NAMES.find(one.who))
		if not h.met:
			line = ["연구소에서 보낸 사람은 아니네요. 그 사람들은 문을 두드리지 않으니까. …로웬이에요. 앉아요.", "물리지 않았죠? 미안해요, 버릇이에요. 나는 하나예요. 로웬 박사님하고 먼저 이야기해 봐요.", "거기 서요. …됐어요, 벌이 가만히 있네. 벌이 사람을 더 잘 봐요. 이든이라고 해요."][who]
			h.met = true
		elif not h.need(who).is_empty():
			line = TASKS[h.step][2]
			asked = true
		elif h.step >= TASKS.size() and h.player.get_item("dawn") > 0:
			line = ["…그거군요. 손이 떨려서 못 만지겠어요. 가지고 있어 줘요.", "작네요. 저렇게 작은 거였어요. 환자들이 그걸 기다리다가…", "됐어. 됐다고요. 이제 그걸 들고 나가기만 하면 돼요."][who]
		else:
			line = [["또 왔네요. 물 끓일게요.", "벌이 오늘은 순해요. 좋은 날이에요.", "잠을 못 자면 벌통 소리를 들어요. 살아 있는 소리니까."],
				["왔어요? 다친 데 없죠? 보여 줘 봐요.", "박사님이 어젯밤에는 두 시간 잤어요. 많이 잔 거예요.", "이름을 불러 주는 사람이 있으면 사람으로 남는대요. 그러니까 이름 좀 불러 줘요."],
				["문 소리만 들어도 누군지 알아요. 당신은 살살 닫죠.", "기피제 통은 멀쩡해요. 아침에 한 바퀴 돌았어요.", "여기 전기는 태양광 두 장이 다예요. 땅속에는 이십 년 치가 남아돌고요. 웃기죠."]][who][randi() % 3]

	func acts() -> Array:
		var out := []
		var want := home.need(who)
		if not want.is_empty() and not asked:
			out.append(["도울 일이 있는지 묻는다", func() -> void:
				asked = true
				line = TASKS[home.step][2]])
		elif not want.is_empty():
			out.append(["부탁한 것을 건넨다", func() -> void:
				if home.can_give(home.need(who)):
					line = home.give()
				else:
					line = "아직 모자라요. 서두르지는 말아요. 살아서 오는 게 먼저예요.", Refuge.words(want)])
		elif home.step < TASKS.size():
			out.append(["도울 일이 있는지 묻는다", func() -> void:
				line = "%s한테 가 봐요. 말은 안 해도 급한 게 있어요." % NAMES[TASKS[home.step][0]]])
		else:
			out.append(["치유약 이야기를 한다", func() -> void: line = home.about_cure(who)])
		var n := int(home.told.get(who, 0))
		out.append(["그날 이야기를 묻는다", func() -> void:
			line = PAST[who][n % PAST[who].size()]
			home.told[who] = n + 1])
		out.append(["둘레에 피운 연기는 무엇인지 묻는다", func() -> void: line = MIST[who]])
		if home.step > 0 and home.fed != home.main.cycle.day:
			out.append(["꿀차를 얻어 마신다", func() -> void:
				home.fed = home.main.cycle.day
				player.vit.thirst = maxf(0.0, player.vit.thirst - 40.0)
				player.hunger = maxf(0.0, player.hunger - 14.0)
				player.vit.cheer(12.0)
				player.add_item("honey", 1)
				line = "천천히 마셔요. 한 병은 가져가고요. 할머니는 손님을 빈손으로 안 보냈어요."])
		if home.step > 0 and home.main.cycle.day - home.handed >= HAND_DAYS:
			out.append(["사람들에게 가져다줄 기피제 통을 얻는다", func() -> void: line = home.hand_over()])
		return out

	func text() -> String:
		var out: Array[String] = ["%s  ·  벌통이 있는 집" % s.who, ""]
		for row in line.split("\n"):
			out.append("\"%s\"" % row)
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


## 통을 내주고, 무전기를 고친 뒤라면 어디가 급한지도 알려 줘요
func hand_over() -> String:
	handed = main.cycle.day
	player.add_item("smokecan", HAND_CANS)
	Sfx.play("pickup", player.position, -4.0)
	var out := "두 통이에요. 이틀에 이만큼밖에 못 만들어요. 한 통이면 나흘은 타요."
	var key: Vector2i = main.forts.dry(world.sector_key(world.cell_of(player.position)))
	if step >= 2 and key.x >= 0:
		main.forts.of(key)["told"] = true
		out += "\n무전으로 들었는데, %s 쪽이 꺼졌대요. 지도에 표시해 줄게요." % main.forts.title(key)
	return out


func about_cure(who: int) -> String:
	if main.crossing.ended:
		return ["라디오에서 들었어요. …할머니한테 꿀을 드리러 갈 거예요. 무덤에 놓을 거지만요.", "저쪽 사람들이 이름을 다 받아 적었대요. 고마워요. 정말로요.", "다리의 문이 열리는 소리를 여기서도 들은 것 같아요. 경첩이 녹슬었을 텐데."][who]
	if who == 2 and player.get_item("dawn") > 0:
		main.crossing.known = true
	if player.get_item("dawn") < 1:
		return ["받침대는 유리 너머에 있어요. 거기까지 간 사람은 아직 없고요.", "혼자 내려가지 말라고 하고 싶은데, 같이 갈 사람이 없네요. …꼭 올라와요.", "붉은 문을 열 카드는 한 장에 한 번이에요. 무기고하고 중심실이 같이 풀려요."][who]
	return ["바깥은 아직 멀쩡해요. 우리가 막았으니까. 전부 막고, 전부 가뒀어요. 그 약을 바깥에 전해 줘요.", "나는 여기 남을래요. 이름을 불러 줄 사람들이 아직 있어서요. 대신 전해 줘요. 다들 이름이 있었다고.", "동쪽 끝에 다리가 하나 남아 있어요. 군인들이 끊지 못한 다리.\n그 약이 있으면 저쪽에서도 문을 열 거예요."][who]


# ---------------------------------------------------------------- 그림

## 기피제 통: 사람들이 사는 곳의 담을 따라 여덟 칸쯤마다 하나
func draw_on(v: IsoView) -> void:
	if world.wards.is_empty() or player.level > 0:
		return
	for key: Vector2i in world.wards:
		var r: Rect2i = world.wards[key]
		if not _cans.has(key) or _cans[key][0] != r:
			_cans[key] = [r, _ring(r)]
		for c: Vector2i in _cans[key][1]:
			var at: Vector2 = v._iso(world.center_of(c))
			if v._view.grow(80.0).has_point(at):
				_can(v, at, absi(c.x * 7 + c.y * 13), 0 if world.smokeless.has(key) else (2 if float(main.forts.state.get(key, {}).get("smoke", 9.0)) <= Forts.SMOKE_LOW else 4))


func _ring(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var around := r.grow(1)
	var last := Vector2i(-99, -99)
	var walk: Array[Vector2i] = []
	for x in range(around.position.x, around.end.x):
		walk.append(Vector2i(x, around.position.y))
	for y in range(around.position.y, around.end.y):
		walk.append(Vector2i(around.end.x, y))
	for x in range(around.end.x, around.position.x, -1):
		walk.append(Vector2i(x, around.end.y))
	for y in range(around.end.y, around.position.y, -1):
		walk.append(Vector2i(around.position.x, y))
	for c in walk:
		if Vector2(c - last).length() >= 8.0 and world.is_open(c) and world.walkable(c, 0) and world.building_at(c) < 0 and not world.tile_at(c) in ["=", "#"]:
			out.append(c)
			last = c
	return out


## puffs = 오르는 연기의 수. 거의 다 탔으면 가늘고, 꺼졌으면 없어요
static func _can(v: IsoView, at: Vector2, salt: int, puffs := 4) -> void:
	v._m.poly(v._ellipse(at + Vector2(3, 1), 11.0, 5.0), Color(0, 0, 0, 0.3))
	v._m.poly(PackedVector2Array([at + Vector2(-7, -15), at + Vector2(7, -15), at + Vector2(7, 0), at + Vector2(-7, 0)]), Color("77807c"))
	v._m.poly(PackedVector2Array([at + Vector2(1, -15), at + Vector2(7, -15), at + Vector2(7, 0), at + Vector2(1, 0)]), Color("5c6562"))
	v._m.poly(v._ellipse(at, 7.0, 3.4), Color("5c6562"))
	v._m.poly(PackedVector2Array([at + Vector2(-7, -10), at + Vector2(7, -10), at + Vector2(7, -6), at + Vector2(-7, -6)]), Color("d9b23c"))
	v._m.poly(v._ellipse(at + Vector2(0, -15), 7.0, 3.4), Color("98a19c"))
	v._m.poly(v._ellipse(at + Vector2(0, -15), 3.0, 1.5), Color("2c302e"))
	var many := puffs * 4                      # 가늘게 오르는 연기: 옅은 송이를 촘촘히 겹쳐서 한 줄기로 보여요
	for i in many:
		var t := fposmod(v._time * 0.16 + float(i) / many + salt * 0.137, 1.0)
		var way := sin(t * 5.0 - v._time * 0.9 + salt) * 9.0 * t
		v._m.poly(v._ellipse(at + Vector2(way, -17 - 88.0 * t), 2.6 + 10.0 * t, 4.0 + 7.0 * t), Color(0.88, 0.9, 0.8, (0.2 if puffs > 2 else 0.13) * (1.0 - t) * minf(1.0, t * 14.0)))


## 벌통 하나 (iso_view.gd가 불러요). 칠이 다 달라요
static func draw_hive(v: IsoView, c: Vector2i, t: Dictionary, alpha: float) -> void:
	var n := int(t.get("n", 0))
	var tone: Color = [Color("e8e2cc"), Color("d9b85a"), Color("9fb8b0"), Color("c98f6a")][n % 4]
	tone.a = alpha
	var tall := 18.0 + 9.0 * (n % 3)
	for q: Array in [[0.2, 0.2, 0.0, 6.0], [0.8, 0.2, 0.0, 6.0], [0.2, 0.8, 0.0, 6.0], [0.8, 0.8, 0.0, 6.0]]:
		v._slab(c.x + q[0] - 0.05, c.y + q[1] - 0.05, c.x + q[0] + 0.05, c.y + q[1] + 0.05, q[2], q[3], Color(0.35, 0.28, 0.2, alpha))
	var z := 6.0
	while z < 6.0 + tall - 1.0:
		v._slab(c.x + 0.17, c.y + 0.17, c.x + 0.83, c.y + 0.83, z, z + 8.0, tone)
		v._slab(c.x + 0.15, c.y + 0.15, c.x + 0.85, c.y + 0.85, z + 8.0, z + 9.0, tone.darkened(0.25))
		z += 9.0
	v._slab(c.x + 0.1, c.y + 0.1, c.x + 0.9, c.y + 0.9, z, z + 3.0, Color(0.62, 0.65, 0.66, alpha))
	var mouth: Vector2 = v._iso_t(c.x + 0.5, c.y + 0.83) - Vector2(0, 9)
	v._m.poly(v._ellipse(mouth, 5.0, 2.0), Color(0.12, 0.09, 0.06, alpha))
	if v.world.darkness < 0.5 and v.world.rain < 0.2 and v.world.season != 3:
		for i in 3:                            # 드나드는 벌
			var a := v._time * (2.0 + i * 0.7) + n * 1.7 + i * 2.1
			v._m.poly(v._ellipse(mouth + Vector2(cos(a) * (9.0 + i * 6.0), -8.0 + sin(a * 1.7) * 9.0), 1.5, 1.1), Color(0.75, 0.55, 0.1, alpha))


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"met": met, "step": step, "told": told, "fed": fed, "handed": handed}


func from_save(d: Dictionary) -> void:
	loading = false
	met = bool(d.get("met", false))
	step = int(d.get("step", 0))
	fed = int(d.get("fed", 0))
	handed = int(d.get("handed", -9))
	told = {}
	for k: String in d.get("told", {}):
		told[int(k)] = int(d["told"][k])
	if world.plan != null:
		_send_in(world.plan.refuge)
	for key: Vector2i in world.loaded_keys():
		arrive(key)
