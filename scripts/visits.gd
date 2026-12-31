class_name Visits
extends Node
## 숨어 있는 곳으로 찾아오는 사람들. 빈집이든 내 거점이든, 막아 둔 데서 쉬고 있으면 가끔 누가 문을 두드려요.
## 문을 열기 전에는 누군지 몰라요. 문 너머로 묻고, 문틈으로 내다보고, 열지 말지 정해요. 대답을 안 하면 제풀에 가요 (다 그렇지는 않아요).
##   길에서 만나는 사람들과 같은 부류(people.gd)에 셋이 더 있어요:
##   stay 하룻밤만 재워 달라는 사람, thanks 전에 도와준 사람, errand 아는 요새에서 온 심부름꾼
## 밤에 쫓겨 와서 두드리는 사람은 따로예요 (choices.gd의 knock).

const SETTLE := 45.0              # 이만큼은 머물러야 찾아와요
const PATIENCE := [34.0, 58.0]    # 문 앞에서 기다려 주는 시간
const BEAT := 8.5                 # 두드리는 간격
const THIEF := 0.35               # 재워 준 사람이 도둑일 확률
const TURNS := 0.6                # 대답이 없을 때 강도가 손잡이를 돌려 볼 확률

const HELLO := {
	"trade": "계세요? 물건 바꾸러 다니는 사람이에요. 무거워서 그러는데, 잠깐만요.",
	"need": "저기… 안에 계시면, 잠깐만 문 좀 열어 주시면 안 될까요.",
	"tip": "불빛 보고 왔어요. 할 이야기가 있어요. 좋은 이야기예요.",
	"lie": "혼자 계시죠? 좋은 데를 알아서요. 문 열고 얘기해요.",
	"rob": "…아무도 없어요? 그냥 지나가던 사람인데. 물 한 잔만요.",
	"kids": "…저희 둘이에요. 진짜예요. 동생이 다리 아프대요.",
	"stay": "하룻밤만요. 바닥이면 돼요. 해 뜨면 바로 갈게요.",
	"thanks": "저예요. 저번에 도와주셨잖아요. 근처에 계시다는 말을 듣고 왔어요.",
	"errand": "심부름 왔어요. 문 안 열어도 돼요. 얘기만 전하면 돼요.",
}
const PEEK := {
	"rob": ["한 손이 등 뒤에 가 있다. 문이 아니라 창문을 세고 있다", "문 옆 벽에 바짝 붙어 서 있다. 숨을 참고 있다", "말하는 동안 골목 쪽으로 고갯짓을 한다"],
	"kids": ["아무도 안 보인다. …아래를 보니 둘이 손을 잡고 서 있다"],
	"thanks": ["낯익은 얼굴이다. 뭔가를 품에 안고 있다"],
	"errand": ["팔에 끈을 묶었다. 요새 사람들이 하는 표시다"],
}

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var forts: Forts
var people: People
var now := {}                     # 지금 문 앞에 와 있는 사람 {"s", "door", "out", "step", "left", "beat"} (저장 안 해요)
var known: Array = []             # 도와준 사람들 (언젠가 인사하러 와요)
var guest := {}                   # 재워 주는 사람 {"who", "bad", "day", "at"}
var _bed: Survivor = null
var _rest := 0.0                  # 여기 머문 시간
var _tick := 0.0


## 지금 있는 데가 숨어 지낼 만한 곳인지. 요새나 상인들의 거점은 아니에요
func hideout() -> bool:
	if not player.in_safe_zone or player.level != 0 or world.floors.now != 0 or player.vehicle != null or player.away:
		return false
	var z := world.zone_of(world.cell_of(player.position))
	return z >= 0 and z != WorldMap.WARD and not world.is_settlement(world.cell_of(player.position))


## 손님이 설 자리 [문 칸, 바깥 칸]. 문이 없으면 막아 둔 곳 너머에서 불러요
func doorstep() -> Array:
	var here := world.cell_of(player.position)
	var best := []
	var far := INF
	for c: Vector2i in world.zone_barricades(world.zone_of(here)):
		var d := Vector2(c - here).length() + (0.0 if world.tile_at(c) == "d" else 40.0)
		if d >= far or d > 70.0:
			continue
		for way: Vector2i in WorldMap.DIRS:
			if world.is_open(c + way) and world.zone_of(c + way) < 0 and world.zone_of(c - way) == world.zone_of(here):
				far = d
				best = [c, c + way]
				break
	return best


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := 0.25 - _tick
	_tick = 0.25
	_rest = _rest + dt if hideout() else 0.0
	if not now.is_empty():
		_wait(dt)
	if not guest.is_empty() and _bed != null and (not is_instance_valid(_bed) or _bed.is_queued_for_deletion()):
		_bed = null
		if player.position.distance_to(Vector2(guest["at"][0], guest["at"][1])) < 1500.0:
			player.vit.feel("guilt", 14.0, "하룻밤 재워 준 사람이 아침을 못 봤다")
			guest = {}


# ---------------------------------------------------------------- 찾아오기

## 누가 올 때가 됐어요 (people.gd). 왔으면 true
func come() -> bool:
	if not now.is_empty() or _rest < SETTLE or not main.choices.cast.is_empty():
		return false
	if cycle.is_night and randf() < 0.6:
		return false                 # 밤에는 다들 숨어 있어요
	for z: Zombie in main.zombies.get_children():
		if z.state == Zombie.State.CHASE and z.position.distance_to(player.position) < 700.0:
			return false
	return call_on(_who()) != null


## 이맘때 올 만한 사람
func _who() -> String:
	var odds := {"trade": 3, "need": 3, "tip": 1, "lie": 1, "rob": 1, "kids": 1, "stay": 1}
	if cycle.is_night:
		odds = {"need": 2, "rob": 2, "stay": 4}
	elif cycle.clock > DayCycle.DAY_LEN * 0.72:
		odds["stay"] = 5
	if not known.is_empty():
		odds["thanks"] = 2
	if not cycle.is_night and _sender().x >= 0:
		odds["errand"] = 2
	if not guest.is_empty():
		odds.erase("stay")
	var all := []
	for kind: String in odds:
		for i in int(odds[kind]):
			all.append(kind)
	return all[randi() % all.size()]


## 심부름꾼을 보낼 만한 요새
func _sender() -> Vector2i:
	var here := world.sector_key(world.cell_of(player.position))
	for k: Vector2i in forts.state:
		if forts.state[k]["met"] and forts.alive(k) and forts.mood(k) >= 3 and Vector2(k - here).length() < 20.0:
			return k
	return Vector2i(-1, -1)


func call_on(kind: String) -> Survivor:
	var spot := doorstep()
	if spot.is_empty():
		return null
	var out := world.center_of(spot[1])
	var from := Vector2.INF
	for i in 80:
		var at := out + Vector2.from_angle(randf() * TAU) * randf_range(480.0, 900.0)
		if world.is_open(world.cell_of(at)) and world.zone_of(world.cell_of(at)) < 0 and at.distance_to(player.position) > 420.0:
			from = at
			break
	if not from.is_finite():
		return null
	var bad := kind == "stay" and randf() < THIEF
	var s: Survivor = people.meet(kind if kind in ["trade", "need", "tip", "lie", "rob", "kids"] else "trade", from)
	var m: Dictionary = s.mind
	m["kind"] = kind
	m["visit"] = true
	m["bad"] = bad
	m["clue"] = int(m.get("clue", randi()))
	if kind == "thanks":
		s.who = known.pop_front()
		m["name"] = false
	elif kind == "errand":
		var k := _sender()
		m["from"] = k
		m["gift"] = forts.mood(k) >= 4
	s.aim = false
	s.go = out
	s.pace = 105.0
	now = {"s": s, "door": spot[0], "out": out, "step": "walk", "left": 90.0, "beat": 0.0, "shut": world.tile_at(spot[0]) == "d"}
	return s


func visitor() -> Survivor:
	var s: Variant = now.get("s")
	return s if s != null and is_instance_valid(s) and not s.is_queued_for_deletion() else null


# ---------------------------------------------------------------- 문 앞에서

func _wait(dt: float) -> void:
	var s := visitor()
	if s == null or s.mind["leave"]:
		now = {}
		return
	var out: Vector2 = now["out"]
	now["left"] = float(now["left"]) - dt
	if out.distance_to(player.position) > 1100.0 or player.dead:
		_go(s)
		return
	if now["shut"] and world.tile_at(now["door"]) != "d":
		welcome()                     # 문이 열렸어요
		return
	if now["step"] == "walk":
		s.go = out
		if s.position.distance_to(out) < 26.0:
			now["step"] = "door"
			now["left"] = randf_range(PATIENCE[0], PATIENCE[1])
			s.go = Vector2.INF
			main.sleep.wake("")
		elif now["left"] <= 0.0:
			_go(s)                      # 길을 못 찾았어요
		return
	s.go = out if s.position.distance_to(out) > 30.0 else Vector2.INF
	s.look = people._toward(s, world.center_of(now["door"]))
	now["beat"] = float(now["beat"]) - dt
	if now["beat"] <= 0.0:
		now["beat"] = BEAT
		_rap(s)
	if now["left"] <= 0.0:
		_unanswered(s)


## 똑, 똑, 똑
func _rap(s: Survivor) -> void:
	var first: bool = not now.get("heard", false)
	now["heard"] = true
	s.stab_t = 0.25
	if now["shut"]:
		var at := s.position
		var door: Vector2i = now["door"]
		for i in 3:
			get_tree().create_timer(i * 0.3).timeout.connect(func() -> void:
				Sfx.play("bash", at, -13.0, 1.6)
				world.jolted.emit(door, 0.42))
	world.make_noise(s.position, 140.0)
	if first:
		player.message.emit("누가 문을 두드린다. 똑, 똑, 똑" if now["shut"] else "밖에서 누가 낮은 목소리로 부른다. \"저기요. 안에 계세요?\"")


## 대답이 없었어요
func _unanswered(s: Survivor) -> void:
	var out: Vector2 = now["out"]
	match String(s.mind["kind"]):
		"rob":
			var door: Vector2i = now["door"]
			if now["shut"] and randf() < TURNS and not main.locks.locked(door) and world.toggle_door(door):
				now = {}
				Sfx.play("door", s.position)
				player.message.emit("손잡이가 천천히 돌아간다. 빈집인 줄 알았나 보다")
				s.mind["visit"] = false
				people.turn_on(s)
				return
		"need", "stay":
			player.vit.feel("guilt", 7.0, "대답을 안 했더니 발소리가 한참 만에 멀어졌다")
		"kids":
			player.vit.feel("guilt", 11.0, "작은 발소리 둘이 계단을 내려갔다")
		"thanks", "errand":
			world.drop_loot(world.cell_of(out), 0, gift_of(s))
			player.message.emit("문 앞에 뭔가를 내려놓고 가는 소리가 난다")
	_go(s)


func _go(s: Survivor) -> void:
	s.mind["visit"] = false
	people.send_off(s, Survivor.WALK * 1.2)
	now = {}


## 문을 열어 줬어요. 여기서부터는 길에서 만난 사람과 같아요 (people.gd)
func welcome() -> void:
	var s := visitor()
	now = {}
	if s == null:
		return
	var m: Dictionary = s.mind
	m["visit"] = false
	m["wait"] = People.STAY if m["kind"] == "rob" else 110.0
	m["said"] = m["kind"] != "rob"
	s.go = Vector2.INF
	if m["kind"] == "kids":
		m["near"] = true
	if m["kind"] != "rob":
		s.say({"kids": "…들어가도 돼요?", "stay": "고마워요. 신발 벗을까요?", "thanks": "역시 여기 계셨네요.", "errand": "아, 열어 주셨네요. 보통은 안 열어 줘요."}.get(m["kind"], "문을 다 열어 주시네요. 고마워요."))


func gift_of(s: Survivor) -> Dictionary:
	if s.mind["kind"] == "errand":
		return {"can": 1, "candle": 1} if s.mind.get("gift", false) else {"candle": 1}
	return [{"can": 2, "water": 1}, {"ammo:9mm": 10}, {"bandage": 2, "painkiller": 1}, {"driedfruit": 2, "battery": 1}][absi(s.who.hash()) % 4]


## 문 너머로 말 걸기 (people.gd). 이미 문을 열었으면 false
func talk(s: Survivor) -> bool:
	if not s.mind.get("visit", false):
		return false
	if now.get("step", "") == "door" and now["shut"]:
		main.open_ask(DoorAsk.new(self, s))
	elif now.get("step", "") == "door":
		welcome()                     # 막아 둔 것 너머로 얼굴을 보며 이야기해요
		main.open_ask(People.RoamAsk.new(people, s))
	return true


# ---------------------------------------------------------------- 하룻밤 손님

func take_in(s: Survivor) -> void:
	guest = {"who": s.who, "bad": s.mind["bad"], "day": cycle.day + (1 if cycle.is_night or cycle.clock > DayCycle.DAY_LEN * 0.5 else 0), "at": [player.position.x, player.position.y], "told": false}
	_settle(s)


func _settle(s: Survivor) -> void:
	_bed = s
	s.mind["kind"] = "guest"
	s.mind["leave"] = false
	s.go = world._free_spot(Vector2(guest["at"][0], guest["at"][1]))
	s.pace = 80.0


## 떠도는 사람의 흐름에 끼어들 일 (people.gd). 제가 움직이면 true
func moves(s: Survivor) -> bool:
	if s.mind.get("visit", false):
		return true
	if s.mind["kind"] == "guest":
		if s.go.is_finite() and s.position.distance_to(s.go) < 20.0:
			s.go = Vector2.INF
		return true
	return false


## 해가 뜨면 손님은 가고, 뭔가가 남거나 없어져요
func on_day(day: int) -> void:
	if guest.is_empty() or day <= int(guest["day"]) - 1:
		return
	var g := guest
	var at := Vector2(g["at"][0], g["at"][1])
	var near := player.position.distance_to(at) < 1500.0
	guest = {}
	var s := _bed
	_bed = null
	if s != null and is_instance_valid(s):
		s.queue_free()
	if g["bad"]:
		var lost := _steal(near)
		if lost != "":
			player.message.emit("%s 없다. %s도 같이" % [Items.ko(String(g["who"]), "이가"), lost])
			player.vit.feel("doubt", 26.0, "재워 준 사람이 새벽에 물건을 들고 나갔다")
		else:
			player.message.emit("%s 인사도 없이 나갔다" % Items.ko(String(g["who"]), "이가"))
		return
	player.vit.feel("proud", 16.0, "이불이 반듯하게 개어져 있었다")
	known.append(g["who"])
	if near and randf() < 0.3 and main.company.mates().size() < Company.MOST:
		var f: Friend = main.company.meet(world._free_spot(at))
		f.who = g["who"]
		f.bond = 45.0
		f.say("갈 데가 없어서요. …조금만 더 같이 있으면 안 돼요?")
		return
	if world.is_loaded(world.sector_key(world.cell_of(at))):
		world.drop_loot(world.cell_of(world._free_spot(at)), 0, [{"can": 2}, {"part": 1}, {"candle": 2, "battery": 1}, {"painkiller": 2}][randi() % 4])
	player.message.emit("%s 새벽에 떠났다. 이불을 개어 놓고, 그 위에 뭔가를 두고 갔다" % Items.ko(String(g["who"]), "이가"))


## 훔쳐 간 것의 이름. 보관함이 먼저, 없으면 내 가방에서
func _steal(near: bool) -> String:
	var all: Array = main.choices.pantry()
	if not all.is_empty():
		var one: Array = all[randi() % all.size()]
		var n := maxi(1, int(one[1][one[2]]) / 2)
		one[1][one[2]] = int(one[1][one[2]]) - n
		world.touch(one[0])
		return "%s %d개" % [Gear.label(one[2]), n]
	if near:
		for id: String in ["can", "food", "water", "bandage", "ammo:9mm"]:
			var n := mini(player.get_item(id), 10 if id.begins_with("ammo") else 2)
			if n > 0:
				player.add_item(id, -n)
				return "%s %d개" % [Gear.label(id), n]
	return ""


## 부른 뒤 할 수 있는 일들 (people.gd의 RoamAsk). 모르는 부류면 빈 목록
func acts(ask: People.RoamAsk) -> Array:
	var s := ask.s
	var out := []
	match String(s.mind["kind"]):
		"stay":
			out.append(["자고 가라고 하기", func() -> void:
				take_in(s)
				s.say("구석이면 돼요. 코는 안 골아요")
				ask.done = true])
			out.append(["여기는 안 된다고 하기", func() -> void:
				player.vit.feel("guilt", 6.0, "해가 지는데 돌려보냈다")
				s.say("…알겠어요. 물어본 게 어디예요")
				people.send_off(s, Survivor.WALK)
				ask.done = true])
		"guest":
			if not guest.is_empty() and not guest["told"]:
				out.append(["이야기 나누기", func() -> void:
					guest["told"] = true
					player.vit.cheer(12.0)
					ask.line = ["막차 놓치고 걸어가던 날이요. 그날 걸어서 살았어요.", "전에는 빵집을 했어요. 새벽 네 시면 지금도 눈이 떠져요.", "…이렇게 문 닫힌 데서 앉아 있는 거, 얼마 만인지 모르겠어요."][randi() % 3]])
			out.append(["이제 나가 달라고 하기", func() -> void:
				guest = {}
				_bed = null
				s.say("…그래요. 짐이랄 것도 없어요")
				people.send_off(s, Survivor.WALK)
				ask.done = true])
		"thanks":
			out.append(["들고 온 것 받기", func() -> void:
				_hand(s)
				player.vit.feel("proud", 12.0, "도와준 사람이 살아서 찾아왔다")
				ask.line = "별거 아니에요. 그날 이후로 매일 생각했어요. 갚아야지, 갚아야지."
				s.mind["kind"] = "done"
				s.mind["wait"] = 40.0])
		"errand":
			var k: Vector2i = s.mind["from"]
			var w: Dictionary = forts.of(k)["wish"]
			if s.mind.get("gift", false):
				out.append(["보낸 것 받기", func() -> void:
					_hand(s)
					s.mind["gift"] = false
					ask.line = "%s에서 보냈어요. 다들 안부 전해 달래요." % forts.title(k)])
			if not w.is_empty() and not w["done"]:
				var n := int(w["n"])
				var thing := "%s %d" % [Gear.label(w["item"]), n]
				if player.get_item(w["item"]) >= n:
					out.append(["%s 들려 보내기" % thing, func() -> void:
						player.add_item(w["item"], -n)
						w["done"] = true
						forts.give(k, w["item"], n)
						forts.like(k, 7.0, true)
						player.vit.feel("proud", 8.0, "먼 길을 온 사람을 빈손으로 안 보냈다")
						ask.line = "잘 전할게요. 뛰어가야겠네요."])
				else:
					out.append(["뭐가 필요한지 묻기", func() -> void: ask.line = "%s요. 혹시 생기면 들러 주세요. 급해요, 좀." % thing])
	return out


func _hand(s: Survivor) -> void:
	var gift := gift_of(s)
	for id: String in gift:
		player.add_item(id, gift[id])
	Sfx.play("pickup", player.position, -4.0)
	player.message.emit("받은 것: " + ", ".join(gift.keys().map(func(id: String) -> String: return "%s %d" % [Gear.label(id), gift[id]])))


## 닫힌 문을 사이에 두고
class DoorAsk extends Ask:
	var home: Visits
	var s: Survivor
	var line := ""
	var seen := ""

	func _init(h: Visits, one: Survivor) -> void:
		home = h
		s = one

	func acts() -> Array:
		var kind: String = s.mind["kind"]
		return [
			["누구냐고 묻기", func() -> void:
				line = Visits.HELLO[kind]
				home.now["left"] = maxf(home.now["left"], 25.0)],
			["문틈으로 내다보기", func() -> void:
				var list: Array = Visits.PEEK.get(kind, People.FALSE if kind == "lie" or s.mind["bad"] else People.HONEST)
				seen = list[absi(int(s.mind["clue"])) % list.size()]],
			["문 열어 주기", func() -> void:
				player.open_door(home.now["door"])
				done = true],
			["그냥 가라고 하기", func() -> void:
				if kind in ["need", "stay", "kids"]:
					player.vit.feel("guilt", 10.0 if kind == "kids" else 6.0, "문을 안 열어 주고 돌려보냈다")
				s.say({"rob": "…그래. 문 튼튼하네", "kids": "…네"}.get(kind, "알겠어요. 놀라게 했으면 미안해요"))
				home._go(s)
				done = true],
		]

	func text() -> String:
		var out: Array[String] = ["문밖의 사람", ""]
		if seen != "":
			out.append_array(["[ %s ]" % seen, ""])
		out.append_array(["\"%s\"" % line if line != "" else "문 너머에서 숨소리가 난다.", ""])
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 대답하지 않기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return home.visitor() == s and home.now.get("step", "") == "door" and s.position.distance_to(player.position) < 170.0


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"known": known, "guest": guest}


func from_save(d: Dictionary) -> void:
	now = {}
	_bed = null
	known = d.get("known", [])
	guest = d.get("guest", {})
	if guest.is_empty():
		return
	var at := Vector2(guest["at"][0], guest["at"][1])
	if world.is_loaded(world.sector_key(world.cell_of(at))):
		var s := people._make(world._free_spot(at), "roam", guest["who"])
		s.mind = {"kind": "guest", "wait": 0.0, "said": true, "still": 0.0, "clue": 0, "leave": false, "name": false, "bad": guest["bad"]}
		_settle(s)
