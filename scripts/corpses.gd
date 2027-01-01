class_name Corpses
extends Node
## 남는 시체. 쓰러진 것은 사라지지 않고 그 자리에서 썩어요.
## 뒤지고, 끌어 옮기고, 묻고, 태울 수 있어요. 좀비의 속을 몸에 바르면 좀비가 못 알아봐요 (비에 씻겨요).
## 썩은 시체가 여럿 있는 데서 오래 지내면 속이 뒤집혀요.

const MAX := 260                  # 이보다 많으면 오래된 것부터 흙이 돼요
const GONE := 50000.0             # 저절로 사라지기까지 (이레쯤)
const ROTTEN := 5400.0            # 이만큼 지나면 냄새가 나요
const STINK := 190.0              # 냄새가 닿는 거리
const REACH := 44.0
const DRAG_SPEED := 0.5

var main: Node
var world: WorldMap
var player: Player
var list: Array = []              # {"pos", "look", "kind", "floor", "at", "searched", "opened"}
var near := {}                    # 바로 옆의 시체
var dragging := {}
var _tick := 0.0


func add(pos: Vector2, look: Vector2, kind: String, floor_at: int, salt := -1) -> void:
	list.append({"pos": pos, "look": look, "kind": kind, "floor": floor_at, "at": world.now, "searched": false, "opened": false, "salt": salt if salt >= 0 else int(absf(pos.x * 3.0 + pos.y)) % 9973})
	if list.size() > MAX:
		list.pop_front()


## 석회를 뿌려요: 손 닿는 둘레의 시체들이 다시는 썩지도 일어나지도 않고 사라져 가요. 몇 구였는지 돌려줘요
func lime(pos: Vector2) -> int:
	var here := world.floors.now if player.level == 0 else -9
	var old := list.size()
	list = list.filter(func(c: Dictionary) -> bool: return c["floor"] != here or c["pos"].distance_to(pos) > STINK or c == dragging)
	near = {}
	return old - list.size()


## 발밑에 누운 시체가 있는지
func lies_at(pos: Vector2, level: int) -> bool:
	var here := world.floors.now if level == 0 else -9
	for c: Dictionary in list:
		if c["floor"] == here and c["pos"].distance_squared_to(pos) < 484.0:
			return true
	return false


## 곁에 누운 몸의 자리. 없으면 INF
func nearest(pos: Vector2, level: int) -> Vector2:
	var here := world.floors.now if level == 0 else -9
	var best := Vector2.INF
	for c: Dictionary in list:
		if c["floor"] == here and c["pos"].distance_squared_to(pos) < minf(3600.0, best.distance_squared_to(pos)):
			best = c["pos"]
	return best


func _process(delta: float) -> void:
	if not dragging.is_empty():
		_drag()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	near = {}
	if player.level == 0 and world.floors.now == 0:
		_wake_old()
	var best := REACH
	var here := world.floors.now if player.level == 0 else -9
	var bad := 0
	for i in range(list.size() - 1, -1, -1):
		var c: Dictionary = list[i]
		var old: float = world.now - c["at"]
		if old > GONE:
			list.remove_at(i)
			continue
		if c["floor"] != here:
			continue
		var d: float = c["pos"].distance_to(player.position)
		if d < best:
			best = d
			near = c
		if d < STINK and old > ROTTEN:
			bad += 1
	player.vit.stink(bad, 0.25 * world.rush)


## 처음부터 누워 있던 시신에 다가가면, 뒤지고 옮기고 묻을 수 있는 시체가 돼요
func _wake_old() -> void:
	var c := world.cell_of(player.position)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var at := c + Vector2i(x, y)
			var t := world.thing_at(at)
			var d := Aftermath.dead_in(t)
			if d.is_empty():
				continue
			d = d.duplicate()
			if t.has("dead"):
				t.erase("dead")
				world.touch(at)
				world.things_moved(at)
				world.changed.emit()
			else:
				world.take_thing(at)
			var man: bool = Aftermath.PEOPLE.has(d["who"])
			list.append({"pos": world.center_of(at), "look": Vector2.from_angle(float(d["look"])), "kind": d["who"], "floor": 0, "at": world.now - 9000.0 - int(d["salt"]) * 0.8,
				"searched": int(d["salt"]) % 9 < (4 if man else 6), "opened": false, "salt": int(d["salt"]), "pose": d["pose"], "n": int(d["n"])})


## 끌고 갈 때: 내 뒤를 따라와요
func _drag() -> void:
	if player.dead or player.vehicle != null or player.level != 0 or player.sprinting or not list.has(dragging):
		dragging = {}
		return
	var to: Vector2 = player.position - dragging["pos"]
	if to.length() > 26.0:
		dragging["pos"] = player.position - to.normalized() * 26.0
		dragging["look"] = Vector2(-to.x + to.y, -to.x - to.y)
		dragging["floor"] = world.floors.now
		if randf() < 0.02:
			get_tree().call_group("fx_view", "stain", dragging["pos"], randf_range(3.0, 7.0))


## 시체 곁에서 E를 눌렀을 때
func touch() -> bool:
	if not dragging.is_empty():
		dragging = {}
		return true
	if near.is_empty():
		return false
	main.open_ask(BodyAsk.new(self, near))
	return true


## 주머니에서 나온 것. 좀비가 되기 전에 살던 사람이 갖고 있던 것들이에요
func fill(c: Dictionary) -> void:
	if c["searched"] or c.has("items"):
		return
	var got := {}
	var man: bool = Aftermath.PEOPLE.has(c["kind"])
	for e: Array in [["battery", 0.05], ["water", 0.07], ["can", 0.05], ["painkiller", 0.05], ["bandage", 0.09], ["ammo:9mm", 0.1], ["pick", 0.03], ["firecracker", 0.02],
			["soju", 0.03], ["juice", 0.04], ["tape", 0.02], ["alarmclock", 0.015], ["lighter", 0.05]]:
		if randf() < e[1] * (2.5 if man else 1.0) and (e[0] in Player.ITEM_NAME or e[0].begins_with("ammo:") or Items.LIST.has(e[0])):
			got[e[0]] = randi_range(2, 7) if e[0].begins_with("ammo:") else 1
	if c["kind"] in ["soldier", "fsoldier"] and randf() < 0.6:
		got["ammo:556" if randf() < 0.7 else "ammo:9mm"] = randi_range(5, 18)
	if c["kind"] in Strain.KIN:
		var more: Dictionary = {"doctor": {"painkiller": 0.3, "antibiotic": 0.2, "booster": 0.1}, "suit": {"filter": 0.35}, "heavy": {"ammo:556": 0.7, "ammo:caseless": 0.3}}.get(c["kind"], {})
		for id: String in more:
			if randf() < more[id]:
				got[id] = randi_range(10, 28) if id.begins_with("ammo:") else 1
		# 변한 살은 유리관에 담아 갈 만해요 (연구원들이 찾아요)
		if c["kind"] == "subject" or not c["kind"] in ["doctor", "suit", "heavy"] and randf() < 0.4:
			got["tissue"] = 3 if c["kind"] == "subject" else 1
	if randf() < 0.3:
		got["money"] = randi_range(1, 14)
	if randf() < 0.45:
		got[Trinkets.POCKET.pick_random()] = 1
	c["items"] = got


## 약탈자는 적어 둔 쪽지를 갖고 있기도 해요
func note_on(c: Dictionary) -> String:
	return main.radio.eaves.scrap_of_paper() if c["kind"] == "raider" and randf() < 0.6 else ""


## 뒤지기 창으로 들여다봤을 때
func peeked(c: Dictionary) -> void:
	var paper := note_on(c)
	if paper != "":
		player.message.emit("주머니에서 나왔다: " + paper)


## 쓸 만한 것을 다 챙겨요. 잡동사니는 놔둬요
func pockets(c: Dictionary) -> String:
	fill(c)
	c["searched"] = true
	var got: Dictionary = c.get("items", {})
	c["items"] = Trinkets.sift(got)
	var out: Array[String] = []
	for id: String in got:
		player.add_item(id, got[id])
		out.append("%d원" % got[id] if id == "money" else (Gear.label(id) if got[id] == 1 else "%s %d" % [Gear.label(id), got[id]]))
	var paper := "" if c.get("seen", false) else note_on(c)
	if paper != "":
		out.append(paper)
	return "주머니에 아무것도 없다" if out.is_empty() else "주머니에서 나왔다: " + ", ".join(out)


func smear(c: Dictionary) -> void:
	c["opened"] = true
	player.vit.guts = 100.0
	player.vit.dirt = 100.0
	player.vit.cheer(-9.0 * player.perk_f("gloom", 1.0))
	get_tree().call_group("fx_view", "burst", player.position, player.lift, Color("6a1c1c"), 12)
	player.message.emit("역겨운 것을 온몸에 발랐다. 천천히 움직이면 저들은 나를 못 알아본다")
	# 열린 상처에 닿으면 곪아요.
	for id: String in player.wounds:
		if player.wounds[id]["kind"] != "bruise" and not player.wounds[id].has("germ") and randf() < 0.6:
			player.wounds[id]["germ"] = 1.0


class BodyAsk extends Ask:
	var home: Corpses
	var c: Dictionary

	func _init(h: Corpses, body: Dictionary) -> void:
		home = h
		c = body

	func child() -> bool:
		return c["kind"] == "kid"

	func dead_one() -> bool:
		return not Aftermath.PEOPLE.has(c["kind"])

	func acts() -> Array:
		var out := []
		if not c["searched"] and not child():
			out.append(["주머니 뒤지기", func() -> void: player.begin_chore(2.4, func() -> void: player.message.emit(home.pockets(c)), "")])
		out.append(["끌어 옮기기", func() -> void:
			home.dragging = c
			done = true
			player.message.emit("두 발을 잡았다. E를 누르면 내려놓는다")])
		if dead_one() and not c["opened"] and not child():
			out.append(["속을 꺼내 몸에 바르기", func() -> void:
				if not Gear.sharp(player.weapons):
					player.message.emit("날붙이가 있어야 한다")
					return
				player.begin_chore(6.0, func() -> void: home.smear(c), "splash")])
		out.append(["묻기", func() -> void:
			if world.tile_at(world.cell_of(c["pos"])) != "," and world.tile_at(world.cell_of(c["pos"])) != ":":
				player.message.emit("흙이 있는 데로 옮겨야 한다")
				return
			player.begin_chore(9.0, func() -> void:
				home.list.erase(c)
				player.vit.cheer(5.0 if not dead_one() else 1.0)
				if child():
					player.vit.guilt = maxf(0.0, player.vit.guilt - 6.0)
				player.message.emit("흙을 덮었다" if not child() else "흙을 덮고, 신발을 나란히 놓았다"), "land")])
		if child():
			return out
		out.append(["태우기", func() -> void:
			if player.fire_starter() == "":
				player.message.emit("불을 붙일 것이 없다 (라이터와 소주나 연료통)")
				return
			player.burn_fuel()
			home.main.fire.ignite(world.cell_of(c["pos"]), 1.6)])
		return out

	func text() -> String:
		var old: float = world.now - c["at"]
		var state := "아직 따뜻하다" if old < 900.0 else ("뻣뻣하다" if old < Corpses.ROTTEN else ("썩는 냄새가 난다" if old < 22000.0 else "형체만 남았다"))
		var out: Array[String] = ["시체" if not child() else "작은 시체", "", "[ %s ]" % state]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 물러서기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var all := acts()
		if n >= 1 and n <= all.size():
			all[n - 1][1].call()
		return ""

	func alive() -> bool:
		return home.list.has(c) and c["pos"].distance_to(player.position) < Corpses.REACH + 14.0 and player.vehicle == null


func to_save() -> Array:
	return list.map(func(c: Dictionary) -> Array:
		return [roundi(c["pos"].x), roundi(c["pos"].y), snappedf(c["look"].angle(), 0.01), c["kind"], c["floor"], int(c["at"]), int(c["searched"]), int(c["opened"]), c["salt"], c.get("pose", ""), c.get("n", -1), c.get("items", 0), int(c.get("seen", false)), int(c.get("flat", false))])


func from_save(a: Array) -> void:
	near = {}
	dragging = {}
	list = a.map(func(c: Array) -> Dictionary:
		var one := {"pos": Vector2(float(c[0]), float(c[1])), "look": Vector2.from_angle(float(c[2])), "kind": String(c[3]), "floor": int(c[4]), "at": float(c[5]), "searched": int(c[6]) > 0, "opened": int(c[7]) > 0, "salt": int(c[8]) if c.size() > 8 else int(absf(float(c[0]) * 3.0 + float(c[1]))) % 9973}
		if c.size() > 9 and String(c[9]) != "":
			one["pose"] = String(c[9])
			one["n"] = int(c[10])
		if c.size() > 11 and c[11] is Dictionary:
			one["items"] = Sector._items(c[11])
			one["seen"] = int(c[12]) > 0
		if c.size() > 13 and int(c[13]) > 0:
			one["flat"] = true
		return one)
