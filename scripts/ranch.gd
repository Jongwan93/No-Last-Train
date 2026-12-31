class_name Ranch
extends Node
## 내가 기르는 짐승들의 장부: 닭, 돼지, 양, 소, 말, 그리고 개.
##  - 들에서 만난 놈에게 먹이를 나눠 주면 따라와요. 막힌 안전 구역까지 데려가면 거기 자리를 잡아요. 거점의 상인에게 사기도 해요.
##  - 아침마다 먹어요. 풀밭이 있는 구역이면 풀을 뜯고 (겨울에는 못 뜯어요) 모자라면 먹이통의 사료를 먹어요.
##  - 잘 먹은 놈은 달걀, 젖, 털을 내고 새끼를 쳐요. 굶으면 아무것도 안 내다가 며칠 뒤에 죽어요. 개는 떠나 버려요.
##  - 다 자란 말은 타요. 타는 동안은 탈것(vehicle.gd의 "horse")이 되고, 내리면 다시 짐승이 돼요.
## 짐승마다 기록(Dictionary)이 하나씩 있고, 가까운 구역에 있는 것만 화면의 Animal이 돼요. 멀리 있는 동안 지난 날은 돌아왔을 때 따라잡아요.

signal notice(text: String)

## eat = 하루에 먹는 사료, graze = 풀로 때울 수 있는 비율, give = 내는 것, days = 며칠마다, most = 쌓이는 수,
## grow = 다 자라는 날수, breed = 두 마리가 하루에 새끼를 칠 확률, cap = 이만큼 있으면 새끼를 안 쳐요, trust = 몇 번 먹여야 따라오는지,
## price / rep = 상인이 파는 값과 필요한 평판, call = 울음소리, loud = 울음이 퍼지는 거리
const FARM := {
	"chicken": {"eat": 0.25, "graze": 0.5, "give": "egg", "days": 1, "most": 3, "grow": 3, "breed": 0.35, "cap": 8, "trust": 1, "price": 45, "rep": 0, "call": "cluck", "loud": 95.0},
	"pig": {"eat": 1.5, "graze": 0.0, "give": "", "days": 0, "most": 0, "grow": 4, "breed": 0.3, "cap": 5, "trust": 1, "price": 120, "rep": 10, "call": "oink", "loud": 150.0},
	"sheep": {"eat": 1.0, "graze": 1.0, "give": "wool", "days": 4, "most": 1, "grow": 4, "breed": 0.18, "cap": 5, "trust": 1, "price": 110, "rep": 10, "call": "baa", "loud": 170.0},
	"cow": {"eat": 2.0, "graze": 1.0, "give": "milk", "days": 1, "most": 2, "grow": 6, "breed": 0.12, "cap": 4, "trust": 2, "price": 280, "rep": 25, "call": "moo", "loud": 260.0},
	"horse": {"eat": 2.0, "graze": 1.0, "give": "", "days": 0, "most": 0, "grow": 7, "breed": 0.08, "cap": 4, "trust": 3, "price": 450, "rep": 35, "call": "neigh", "loud": 200.0},
	"dog": {"eat": 0.5, "graze": 0.0, "give": "", "days": 0, "most": 0, "grow": 0, "breed": 0.0, "cap": 0, "trust": 3, "price": 0, "rep": 0, "call": "bark", "loud": 260.0},
}
## 거두는 것: item 물건, n 하나에 몇 개
const GIVES := {
	"egg": {"name": "달걀", "item": "egg", "n": 1, "hint": "달걀 꺼내기"},
	"milk": {"name": "우유", "item": "milk", "n": 2, "hint": "젖 짜기"},
	"wool": {"name": "양털", "item": "wool", "n": 2, "hint": "털 깎기"},
}
const DOG_NAMES: Array[String] = ["누렁이", "초코", "보리", "콩이", "바둑이", "두부", "호두", "감자", "뭉치", "복실이", "만두", "깜이"]
const HORSE_NAMES: Array[String] = ["흑풍", "번개", "구름", "밤톨", "노을", "여울", "바람", "별이"]

const GRASS_FEED := 0.04          # 풀밭 한 칸이 하루에 대는 먹이
const TROUGH_MAX := 24            # 먹이통에 들어가는 사료
const STARVE := 4                 # 이만큼 내리 굶으면 가축은 죽고
const DOG_LEAVES := 3             # 개는 떠나요
const PEN_MOST := 14              # 한 울타리에 이만큼 있으면 새끼를 안 쳐요
const AWAY_LOSS := 0.07           # 집을 비운 하루 동안 뭔가가 한 마리 물어 갈 확률. 개가 지키면 훨씬 줄어요
const AWAY_LOSS_DOG := 0.012
const STRAY_LOSS := 0.35          # 울타리 밖에 두고 간 놈이 하루 만에 사라질 확률
const MAX_DAYS := 20
const WARN_ASLEEP := 640.0        # 자는 동안 개가 이만큼 떨어진 좀비를 알아채고 깨워요

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var wildlife: Wildlife
var rng := RandomNumberGenerator.new()

var pets := {}                    # 번호 → 기록
var _live := {}                   # 번호 → 화면에 나와 있는 Animal
var _next := 1
var _ridden: Vehicle = null       # 지금 타고 있는 말
var _tick := 0.0


func _ready() -> void:
	rng.randomize()
	add_to_group("ranch")
	cycle.day_started.connect(_on_day)
	player.died.connect(_on_died)


# ---------------------------------------------------------------- 기록

func _new_rec(kind: String, pos: Vector2, age: int) -> Dictionary:
	var names: Array[String] = DOG_NAMES if kind == "dog" else HORSE_NAMES
	var r := {"id": _next, "kind": kind, "x": pos.x, "y": pos.y, "hx": pos.x, "hy": pos.y,
		"coat": rng.randi() % 60, "name": names[rng.randi() % names.size()] if kind in ["dog", "horse"] else "",
		"hp": 1.0, "age": age, "hunger": 0, "ready": 0, "step": 0, "fat": 0, "heel": false, "out": false, "day": cycle.day,
		"car": false, "ride": false, "bag": {}, "wear": {}}
	_next += 1
	pets[r["id"]] = r
	return r


static func young(r: Dictionary) -> bool:
	return int(r["age"]) < int(FARM[r["kind"]]["grow"])


## 부르는 이름: 개와 말은 지어 준 이름, 나머지는 종류
static func title(r: Dictionary) -> String:
	if r["name"] != "":
		return r["name"]
	var kind: String = r["kind"]
	if young(r):
		return {"chicken": "병아리", "cow": "송아지", "sheep": "새끼 양", "pig": "새끼 돼지"}.get(kind, "새끼")
	return Animal.KINDS[kind]["name"]


func _cell(r: Dictionary) -> Vector2i:
	return world.cell_of(Vector2(r["x"], r["y"]))


## 이 자리가 짐승을 가둬 둘 수 있는 내 안전 구역이면 그 번호, 아니면 -1
func pen_of(cell: Vector2i) -> int:
	return world.zone_of(cell) if world.is_base(cell) and not world.is_settlement(cell) else -1


## 화면에 나와 있는 그 짐승 (없으면 null)
func body(id: int) -> Animal:
	var a: Variant = _live.get(id)
	return a if a != null and is_instance_valid(a) and not a.is_queued_for_deletion() else null


## 살아 있는 것들 가운데 이 종류의 수 (비우면 전부)
func count(kind := "") -> int:
	return pets.values().filter(func(r: Dictionary) -> bool: return kind == "" or r["kind"] == kind).size()


# ---------------------------------------------------------------- 나오고 들어가기

func _process(delta: float) -> void:
	if _ridden != null:
		if not is_instance_valid(_ridden):
			_ridden = null
		elif _ridden.rider == null:
			_unsaddle()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.35
	_ride_along()
	for r: Dictionary in pets.values():
		if r["ride"] or r["car"]:
			r["x"] = player.position.x
			r["y"] = player.position.y
			continue
		var a := body(r["id"])
		if a != null:
			_note(a)
			if not world.is_loaded(world.sector_key(_cell(r))):
				_put_away(a)
		elif world.is_loaded(world.sector_key(_cell(r))):
			_bring_out(r)
	_catch_up()
	if player.asleep:
		_watch_over()


func _note(a: Animal) -> void:
	var r := a.rec
	r["x"] = a.position.x
	r["y"] = a.position.y
	r["hx"] = a.home.x
	r["hy"] = a.home.y
	r["hp"] = a.health / a.max_health


func _put_away(a: Animal) -> void:
	_note(a)
	_live.erase(a.rec["id"])
	a.get_parent().remove_child(a)
	a.queue_free()


func _bring_out(r: Dictionary) -> Animal:
	var kind: String = r["kind"]
	var pos := spot_near(Vector2(r["x"], r["y"]), Animal.KINDS[kind]["r"])
	var a := wildlife.make(kind, pos, -int(r["id"]), r)
	a.home = Vector2(r["hx"], r["hy"])
	_live[r["id"]] = a
	return a


## 그 자리나 가장 가까운, 설 수 있는 자리
func spot_near(pos: Vector2, r: float) -> Vector2:
	if world.can_stand(pos, r, 0):
		return pos
	var here := world.cell_of(pos)
	for reach in range(1, 8):
		var best := INF
		var found := Vector2.INF
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var c := here + Vector2i(dx, dy)
				var d := world.center_of(c).distance_squared_to(pos)
				if maxi(absi(dx), absi(dy)) == reach and d < best and world.can_stand(world.center_of(c), r, 0):
					best = d
					found = world.center_of(c)
		if found.is_finite():
			return found
	return pos


## 차에 타면 곁에 있던 개도 뛰어올라요. 내리면 같이 내려요
func _ride_along() -> void:
	var v := player.vehicle
	var room: bool = v != null and (v.stats()["cover"] or v.kind == "boat")
	for r: Dictionary in pets.values():
		if r["kind"] != "dog":
			continue
		if r["car"]:
			if not room and player.level == 0:
				r["car"] = false
				r["x"] = player.position.x
				r["y"] = player.position.y
				var out := _bring_out(r)
				var at := player.boarding.leave(out, player.left_car)
				if at.is_finite():
					out.position = at
			continue
		var a := body(r["id"])
		if a != null and player.boarding.busy(a):
			continue
		if room and r["heel"] and a != null and absf(v.speed) < 90.0 and v.gap_to(a.position) < 150.0:
			if not player.boarding.enter(a, v, a.position, -1, _hopped_in.bind(r)):
				_hopped_in(r)


func _hopped_in(r: Dictionary) -> void:
	var a := body(r["id"])
	if a != null and player.vehicle != null:
		_put_away(a)
		r["car"] = true


## 자는 동안: 곁의 개가 다가오는 놈을 먼저 알아채요
func _watch_over() -> void:
	var guard := false
	for r: Dictionary in pets.values():
		if r["kind"] == "dog" and Vector2(r["x"], r["y"]).distance_to(player.position) < 480.0:
			guard = true
	if not guard:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.level == 0 and z.state != Zombie.State.WANDER and z.position.distance_to(player.position) < WARN_ASLEEP:
			Sfx.play("growl")
			main.sleep.wake("개가 으르렁거린다")
			return


func _on_died() -> void:
	for r: Dictionary in pets.values():
		r["heel"] = false
		var a := body(r["id"])
		if a != null:
			a.home = a.position


# ---------------------------------------------------------------- 하루하루

func _on_day(_day: int) -> void:
	for r: Dictionary in pets.values():
		var a := body(r["id"])
		if r["kind"] == "chicken" and not young(r) and a != null:
			# 닭은 해가 뜨면 울어요. 온 동네가 들어요
			Sfx.play("rooster", a.position)
			world.make_noise(a.position, 340.0)
			break
	_catch_up()


## 지난 날들을 따라잡아요. 울타리가 구역 경계에 걸쳐 있을 수 있어서, 이웃 구역까지 다 올라온 곳부터 해요.
func _catch_up() -> void:
	var groups := {}
	for r: Dictionary in pets.values():
		if int(r["day"]) >= cycle.day:
			continue
		var pen := -1
		if not (r["ride"] or r["car"]):
			if not _settled_around(world.sector_key(_cell(r))):
				continue
			pen = pen_of(_cell(r))
		groups.get_or_add(pen if pen >= 0 else -1 - int(r["id"]), []).append(r)
	for pen: int in groups:
		_live_through(groups[pen], pen)


func _settled_around(key: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := key + Vector2i(dx, dy)
			if world.plan != null and world.plan.has(k) and not world.is_loaded(k):
				return false
	return true


## 한 울타리의 짐승들이 오늘까지 지낸 날들
func _live_through(group: Array, pen: int) -> void:
	var from: int = cycle.day
	for r: Dictionary in group:
		r["day"] = maxi(int(r["day"]), cycle.day - MAX_DAYS)
		from = mini(from, r["day"])
	var news: Array[String] = []
	var away := from < cycle.day - 1
	for day in range(from + 1, cycle.day + 1):
		_dawn(group.filter(func(r: Dictionary) -> bool: return pets.has(r["id"]) and int(r["day"]) < day), pen, day, away and day < cycle.day, news)
	if not news.is_empty():
		notice.emit(("비운 사이 " if away else "") + ", ".join(news))


func _dawn(group: Array, pen: int, day: int, away: bool, news: Array[String]) -> void:
	var winter := DayCycle.season_of(day) == 3
	var troughs: Array[Dictionary] = _troughs(pen)
	var grass := 0.0
	if pen >= 0 and not winter:
		for c: Vector2i in world.zone_cells(pen):
			if world.tile_at(c) == ",":
				grass += GRASS_FEED
	var guarded := group.any(func(r: Dictionary) -> bool: return r["kind"] == "dog")
	for r: Dictionary in group:
		var k: Dictionary = FARM[r["kind"]]
		r["day"] = day
		r["age"] = int(r["age"]) + 1
		var need: float = k["eat"] * (0.5 if young(r) else 1.0)
		if pen < 0 and not winter:
			need *= 1.0 - float(k["graze"])      # 들판에서는 풀이 모자라지 않아요
		else:
			var bite := minf(grass, need * float(k["graze"]))
			grass -= bite
			need -= bite
		for t in troughs:
			var bite := minf(t["feed"], need)
			t["feed"] -= bite
			need -= bite
		if need > 0.01:
			r["hunger"] = int(r["hunger"]) + 1
		else:
			r["hunger"] = 0
		_grow(r, k)
		_after_day(r, k, news)
		if pets.has(r["id"]) and pen < 0 and away and not r["ride"] and not r["car"] and rng.randf() < STRAY_LOSS:
			news.append("%s 사라짐" % title(r))
			_forget(r)
	var left := group.filter(func(r: Dictionary) -> bool: return pets.has(r["id"]))
	if pen < 0:
		return
	_breed(left, winter, news)
	if away and not left.is_empty() and rng.randf() < (AWAY_LOSS_DOG if guarded else AWAY_LOSS):
		var small := left.filter(func(r: Dictionary) -> bool: return r["kind"] in ["chicken", "sheep"] or young(r) and r["kind"] != "dog")
		if not small.is_empty():
			var r: Dictionary = small[rng.randi() % small.size()]
			news.append("뭔가가 %s 물어 감" % title(r))
			_forget(r)


func _grow(r: Dictionary, k: Dictionary) -> void:
	var a := body(r["id"])
	if int(r["hunger"]) == 0:
		r["hp"] = minf(1.0, float(r["hp"]) + 0.3)
		if a != null:
			a.health = minf(a.max_health, a.health + a.max_health * 0.3)
		if not young(r):
			r["fat"] = mini(6, int(r["fat"]) + 1)
			if k["give"] != "":
				r["step"] = int(r["step"]) + 1
				if int(r["step"]) >= int(k["days"]):
					r["step"] = 0
					r["ready"] = mini(k["most"], int(r["ready"]) + 1)
	if a != null:
		a.refresh()


func _after_day(r: Dictionary, k: Dictionary, news: Array[String]) -> void:
	if r["kind"] == "dog":
		if int(r["hunger"]) >= DOG_LEAVES:
			news.append("%s 배를 곯다가 떠남" % title(r))
			var a := body(r["id"])
			_forget(r, true)
			if a != null:
				a.startle(player.position)
	elif int(r["hunger"]) >= STARVE:
		news.append("%s 굶어 죽음" % title(r))
		var a := body(r["id"])
		_forget(r, true)
		if a != null:
			a.meat = mini(a.meat, 1)
			a.hurt(9999.0)


func _breed(group: Array, winter: bool, news: Array[String]) -> void:
	var born := {}
	for kind: String in FARM:
		var k: Dictionary = FARM[kind]
		var same := group.filter(func(r: Dictionary) -> bool: return r["kind"] == kind)
		var ready := same.filter(func(r: Dictionary) -> bool: return not young(r) and int(r["hunger"]) == 0)
		if ready.size() < 2 or same.size() >= int(k["cap"]) or group.size() >= PEN_MOST or rng.randf() > float(k["breed"]) * (0.3 if winter else 1.0):
			continue
		var mother: Dictionary = ready[rng.randi() % ready.size()]
		var baby := _new_rec(kind, Vector2(mother["x"], mother["y"]) + Vector2(14, 10), 0)
		baby["hx"] = mother["hx"]
		baby["hy"] = mother["hy"]
		baby["coat"] = mother["coat"]
		baby["day"] = mother["day"]
		born[kind] = baby
	for kind: String in born:
		news.append("%s 태어남" % {"horse": "망아지", "chicken": "병아리"}.get(kind, title(born[kind])))


## 이 구역에 닿아 있는 먹이통들
func _troughs(pen: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if pen < 0:
		return out
	for c: Vector2i in world.facilities:
		if world.facilities[c]["type"] == "K" and WorldMap.DIRS.any(func(d: Vector2i) -> bool: return world.zone_of(c + d) == pen):
			out.append(world.facilities[c])
	return out


## 장부에서 지워요. keep = 화면의 짐승은 임자 없는 놈으로 남겨 둬요
func _forget(r: Dictionary, keep := false) -> void:
	pets.erase(r["id"])
	var a := body(r["id"])
	_live.erase(r["id"])
	if a == null:
		return
	a.rec = {}
	if not keep:
		a.get_parent().remove_child(a)
		a.queue_free()


## 기르던 놈이 쓰러졌을 때 (animal.gd가 알려 줘요)
func fell(a: Animal) -> void:
	var r := a.rec
	if r.is_empty() or not pets.has(r["id"]):
		return
	notice.emit("%s%s" % [title(r), "이(가) 죽었다" if r["name"] != "" else "을(를) 잃었다"])
	_forget(r, true)


# ---------------------------------------------------------------- 길들이기

## 먹이를 한 번 줘요. 들짐승은 몇 번 받아먹으면 따라와요
func feed(a: Animal) -> String:
	if a.dead():
		return ""
	var dog := a.kind == "dog"
	var item := "feed" if not dog and player.feeds > 0 else "food"
	if player.get_item(item) <= 0:
		for other: String in (["meat", "fish", "roast", "smoked", "jerky", "driedfish"] if dog else (["rotten", "veg", "potato", "corn", "pumpkin", "fruit"] if a.kind == "pig" else ["veg", "corn", "fruit"])):
			if player.get_item(other) > 0:
				item = other
				break
	if player.get_item(item) <= 0:
		return "나눠 줄 음식이 없다" if dog else "줄 사료나 음식이 없다"
	if a.fed > 0.0:
		return ""
	player.add_item(item, -1)
	a.take_food(player.position)
	Sfx.play("pickup", null, -8.0)
	if not a.rec.is_empty():
		a.rec["hunger"] = 0
		a.health = minf(a.max_health, a.health + a.max_health * 0.25)
		return "%s 잘 받아먹는다" % _topic(title(a.rec))
	a.trust += 1
	if a.trust < int(FARM[a.kind]["trust"]):
		return "%s 조심스럽게 받아먹는다. 아직 눈치를 본다" % _topic(a.info()["name"])
	adopt(a)
	main.goals.finish("pet")
	return "%s 따라온다. 이름은 %s" % [_topic(a.info()["name"]), a.rec["name"]] if a.rec["name"] != "" else "%s 따라온다" % _topic(a.info()["name"])


static func _topic(word: String) -> String:
	var code := word.unicode_at(word.length() - 1) - 0xAC00
	return word + ("이" if code >= 0 and code < 11172 and code % 28 != 0 else "가")


## 이 짐승은 이제 내 것이에요
func adopt(a: Animal) -> Dictionary:
	var r := _new_rec(a.kind, a.position, int(FARM[a.kind]["grow"]))
	r["coat"] = a.coat
	r["hp"] = a.health / a.max_health
	r["heel"] = true
	a.rec = r
	a.herd = -int(r["id"])
	a.calm()
	_live[r["id"]] = a
	return r


## 상인에게 산 짐승이 곁으로 와요
func arrive(kind: String) -> void:
	var pos := spot_near(player.position + Vector2(40, 0), Animal.KINDS[kind]["r"])
	var r := _new_rec(kind, pos, int(FARM[kind]["grow"]))
	r["heel"] = true
	_bring_out(r)
	main.goals.finish("pet")


# ---------------------------------------------------------------- 시키기

## E를 눌렀을 때 바로 되는 일을 해요. 할 일이 없으면 "menu"를 돌려줘서 창을 띄워요
func touch(a: Animal) -> String:
	var r := a.rec
	if int(r["ready"]) > 0 and not young(r):
		return collect(a)
	if r["kind"] == "horse" and not young(r):
		return mount(a)
	return "menu"


func touch_hint(a: Animal) -> String:
	var r := a.rec
	if int(r["ready"]) > 0 and not young(r):
		return "E: %s" % GIVES[FARM[r["kind"]]["give"]]["hint"]
	return "E: 올라타기   X: %s 돌보기" % title(r) if r["kind"] == "horse" and not young(r) else "E: %s 돌보기" % title(r)


func collect(a: Animal) -> String:
	var r := a.rec
	var g: Dictionary = GIVES[FARM[r["kind"]]["give"]]
	if g["item"] == "wool" and not (player.weapons.has("knife") or player.weapons.has("hatchet")):
		return "털을 깎으려면 날붙이가 있어야 한다"
	var n: int = int(r["ready"]) * int(g["n"])
	r["ready"] = 0
	player.add_item(g["item"], n)
	if n > 0:
		player.gain_tree_xp("life", 2.0)
	a.refresh()
	Sfx.play("pickup")
	if g["name"] == "우유":
		return "우유를 %d병 짰다" % n
	return "%s %d개를 얻었다" % [g["name"], n]


func call_or_leave(a: Animal) -> String:
	var r := a.rec
	r["heel"] = not r["heel"]
	r["out"] = r["heel"] and pen_of(world.cell_of(a.position)) >= 0      # 울타리 안에서 부르면, 나갔다 들어올 때까지는 다시 눌러앉지 않아요
	a.home = a.position
	a.calm()
	return "%s 따라온다" % _topic(title(r)) if r["heel"] else "%s 여기 남는다" % _topic(title(r))


## 울타리 안에 들어온 가축은 알아서 자리를 잡아요 (animal.gd가 물어봐요)
func settles(a: Animal) -> bool:
	var r := a.rec
	if r["kind"] == "dog":
		return false
	if pen_of(world.cell_of(a.position)) < 0:
		r["out"] = false
		return false
	if r["out"]:
		return false
	r["heel"] = false
	a.home = a.position
	return true


## 따라오다가 너무 멀어진 가축은 그 자리에 남아요
func strayed(a: Animal) -> void:
	a.rec["heel"] = false
	a.home = a.position
	notice.emit("따라오던 %s 안 보인다" % _topic(title(a.rec)))


func sale_price(r: Dictionary) -> int:
	return roundi(int(FARM[r["kind"]]["price"]) * (0.25 if young(r) else 0.55) * (0.5 if int(r["hunger"]) > 0 else 1.0))


func menu_text(a: Animal) -> String:
	if a == null or a.rec.is_empty():
		return ""
	var r := a.rec
	var lines: Array[String] = [title(r), ""]
	if int(r["hunger"]) >= 2:
		lines.append("갈비뼈가 드러났다. 며칠째 굶었다")
	elif int(r["hunger"]) == 1:
		lines.append("배가 고픈지 자꾸 쳐다본다")
	elif a.health < a.max_health * 0.5:
		lines.append("다쳐서 움츠리고 있다")
	else:
		lines.append("아직 어리다" if young(r) else "잘 지내고 있다")
	lines.append("")
	lines.append("  1   %s" % ("여기 두기" if r["heel"] else "따라오게 하기"))
	lines.append("  2   먹이 주기      (%s)" % ("음식 %d" % player.food if r["kind"] == "dog" else "사료 %d, 음식 %d" % [player.feeds, player.food]))
	if r["kind"] == "horse" and not young(r):
		lines.append("  3   올라타기")
	if r["kind"] != "dog":
		lines.append("  4   잡기")
		if world.is_settlement(world.cell_of(player.position)):
			lines.append("  5   이 거점에 넘기기   +%d원" % sale_price(r))
	lines.append("  9   놓아주기")
	lines.append("")
	lines.append("E: 닫기")
	return "\n".join(lines)


func menu_key(n: int, a: Animal) -> String:
	if a == null or a.rec.is_empty():
		return ""
	var r := a.rec
	match n:
		1: return call_or_leave(a)
		2: return feed(a)
		3:
			if r["kind"] == "horse" and not young(r):
				return mount(a)
		4:
			if r["kind"] != "dog":
				_forget(r, true)
				a.hurt(9999.0, player.position)
				return ""
		5:
			if r["kind"] != "dog" and world.is_settlement(world.cell_of(player.position)):
				var got := sale_price(r)
				player.money += got
				_forget(r)
				return "%d원을 받고 넘겼다" % got
		9:
			var who := title(r)
			_forget(r, true)
			a.home = a.position
			return "%s 놓아줬다" % (who + ("을" if _topic(who).ends_with("이") else "를"))
	return ""


# ---------------------------------------------------------------- 말 타기

func mount(a: Animal) -> String:
	var r := a.rec
	if player.vehicle != null or player.level != 0 or player.is_busy():
		return ""
	if int(r["hunger"]) >= 2:
		return "%s 굶어서 태울 힘이 없다" % _topic(title(r))
	if not world.is_open(world.cell_of(a.position)):
		return "여기서는 탈 수 없다. 밖으로 데리고 나가야 한다"
	_note(a)
	var dir := Vector2(a.look.x + a.look.y, a.look.y - a.look.x)
	var v: Vehicle = main._make_vehicle({"id": "horse,%d" % r["id"], "kind": "horse", "x": a.position.x, "y": a.position.y, "dir": dir.angle(),
		"fuel": 0.0, "hp": float(r["hp"]) * float(Vehicle.KINDS["horse"]["hp"]), "tint": a.coat, "cargo": r["bag"], "wear": r["wear"]})
	_put_away(a)
	r["ride"] = true
	r["heel"] = false
	_ridden = v
	player.near_pet = null
	player.near_vehicle = v
	player.use_vehicle()
	return ""


func _unsaddle() -> void:
	var v := _ridden
	_ridden = null
	var id := int(v.id.get_slice(",", 1))
	var r: Dictionary = pets.get(id, {})
	if not r.is_empty():
		r["ride"] = false
		r["x"] = v.position.x
		r["y"] = v.position.y
		r["hx"] = v.position.x
		r["hy"] = v.position.y
		r["hp"] = clampf(v.hp / float(Vehicle.KINDS["horse"]["hp"]), 0.02, 1.0)
		r["bag"] = v.cargo.duplicate()
		r["wear"] = v.wear.duplicate()
		var a := _bring_out(r)
		a.look = Vector2(v.heading.x - v.heading.y, v.heading.x + v.heading.y)
		if v.broken():
			if not v.cargo.is_empty():
				world.drop_loot(world.cell_of(v.position), 0, v.cargo.duplicate())
			a.hurt(9999.0)
	v.get_parent().remove_child(v)
	v.queue_free()


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	for id: int in _live:
		var a := body(id)
		if a != null and not a.rec.is_empty():
			_note(a)
	return {"next": _next, "pets": pets.values().map(func(r: Dictionary) -> Dictionary: return r.duplicate(true))}


## 구역과 탈것, 시계를 되살린 다음에 불러요
func from_save(d: Dictionary) -> void:
	for id: int in _live.keys():
		var a := body(id)
		if a != null:
			a.get_parent().remove_child(a)
			a.queue_free()
	_live.clear()
	pets.clear()
	_ridden = null
	_next = int(d.get("next", 1))
	for one: Dictionary in d.get("pets", []):
		if not FARM.has(String(one["kind"])):
			continue
		var r := one.duplicate(true)
		for key in ["id", "coat", "age", "hunger", "ready", "step", "fat", "day"]:
			r[key] = int(r[key])
		for key in ["bag", "wear"]:
			for item: String in r[key]:
				r[key][item] = int(r[key][item])
		pets[r["id"]] = r
		if r["ride"]:
			if player.vehicle != null and player.vehicle.id == "horse,%d" % r["id"]:
				_ridden = player.vehicle
			else:
				r["ride"] = false
