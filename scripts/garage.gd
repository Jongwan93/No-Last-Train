class_name Garage
extends Node
## 차를 손보고, 뜯고, 그 안에서 사는 일. X로 열어요.
##  - 밖에서: 엔진·타이어·배터리를 따로 손보고, 철판을 덧대고, 폐차를 뜯어 고철과 부품을 건지고, 뒤에 트레일러나 다른 차를 달아요.
##  - 안에서: 좌석을 젖히고 자요. 캠핑카나 살림을 들인 차에서는 요리하고 씻고 커튼을 치고, 음식이 천천히 상해요.

const HITCH := 190.0              # 뒤에 달 수 있는 거리
const TANK := 40.0                # 살림차의 물통 (병)
const SOFT := {"camper": 1.0, "bus": 0.75, "ambulance": 0.85, "van": 0.7, "truck": 0.65, "armytruck": 0.65}
const HOMES: Array[String] = ["bus", "van", "truck", "ambulance", "armytruck"]
const TOOLS: Array[String] = ["crowbar", "pipe", "hatchet", "maul"]

var main: Node
var world: WorldMap
var player: Player


## 살림이 있는 차인지
static func homely(v: Vehicle) -> bool:
	return v.kind == "camper" or v.fitted


func ask(v: Vehicle) -> void:
	if v.kind == "handcar":
		main.open_ask(Railcar.CarAsk.new(v))
		return
	if v.kind == "horse" or v.stats()["medium"] != "ground":
		return
	main.open_ask(HoodAsk.new(self, v))


func cabin(v: Vehicle) -> void:
	if v.kind == "handcar":
		if absf(v.speed) > 5.0:
			player.message.emit("멈춰 세워야 한다")
		else:
			main.open_ask(Railcar.CarAsk.new(v))
		return
	if not v.stats()["cover"] or v.stats()["medium"] != "ground":
		return
	if absf(v.speed) > 5.0:
		player.message.emit("차부터 세워야 한다")
		return
	main.open_ask(CabinAsk.new(self, v))


## 살림차의 냉장고: 배터리가 있으면 짐칸의 음식이 천천히 상해요
var _tick := 0.0

func _process(delta: float) -> void:
	_tick += delta * world.rush
	if _tick < 3.0:
		return
	for v: Vehicle in main.vehicles.get_children():
		if not v.used or not homely(v) or v.part("battery") < 0.12:
			continue
		var cold := false
		for k: String in v.wear:
			if k.begins_with("born:"):
				v.wear[k] = int(v.wear[k] + _tick * 0.8)
				cold = true
		if cold and v.rider == null or cold and absf(v.speed) < 20.0:
			v.drain(_tick / 26000.0)
	_tick = 0.0


## 뒤에 달 수 있는 것: 가까이 서 있는 트레일러나 차
func trailable(v: Vehicle) -> Vehicle:
	if v.stats()["skill"] != "drive" or v.broken() or v.kind in ["trailer", Rig.KIND]:
		return null
	var tail: Vector2 = v.position - v.heading * v.stats()["len"] * 0.5 * WorldMap.TILE
	var best: Vehicle = null
	var near := HITCH
	for o: Vehicle in main.vehicles.get_children():
		if o == v or o.tow != null or o.towed_by != null or o.air or o.kind in ["horse", "tank", "spg", "apc", "bicycle", "handcar", "railbus"] or o.stats()["medium"] != "ground" or o.level != 0:
			continue
		if o.kind == Rig.KIND and v.kind != Rig.PULLER:
			continue                   # 보통 차로는 꿈쩍도 안 해요
		var d := o.gap_to(tail)
		if d < near:
			near = d
			best = o
	return best


func hitch(v: Vehicle, o: Vehicle) -> String:
	var was := [o.position, o.heading]
	v.tow = o
	v.tow_id = o.id
	o.towed_by = v
	o.used = true
	v.used = true
	v.pull()
	if not o._ground_ok(world.cell_of(o.position)) or o.kind == Rig.KIND and not o.fits(o.position):
		o.position = was[0]
		o.heading = was[1]
		unhitch(v)
		return "뒤에 자리가 없다. 차를 조금 옮겨 보자"
	o.update_parking()
	Sfx.play("bash", v.position, -6.0)
	return "%s 뒤에 달았다" % Items.ko(o.label(), "을를")


func unhitch(v: Vehicle) -> void:
	if v.tow != null and is_instance_valid(v.tow):
		v.tow.towed_by = null
		v.tow.update_parking()
	v.tow = null
	v.tow_id = ""


## 뜯어내요. 다 뜯으면 차가 사라져요
func strip(v: Vehicle) -> void:
	player.begin_chore(7.0, func() -> void:
		var n := randi_range(2, 4)
		player.scrap += n
		var m := randi_range(1, 2)
		player.parts += m
		var extra := ""
		if v.stripped == 0 and v.part("battery") > 0.4 and randf() < 0.7:
			player.add_item("carbattery", 1)
			extra = ", 자동차 배터리"
		elif v.stripped == 1 and v.part("tires") > 0.4 and randf() < 0.7:
			player.add_item("tire", 1)
			extra = ", 타이어"
		v.stripped += 1
		v.used = true
		player.gain_tree_xp("engineer", 5.0)
		world.make_noise(player.position, 420.0)
		player.message.emit("고철 %d, 부품 %d%s" % [n, m, extra])
		if v.stripped >= layers(v):
			main.scrap_vehicle(v)
			player.message.emit("쓸 만한 건 다 뜯었다"), "hammer")


static func layers(v: Vehicle) -> int:
	return maxi(1, roundi(float(v.stats()["len"])))


static func word(k: float) -> String:
	return "멀쩡하다" if k > 0.8 else ("쓸 만하다" if k > 0.5 else ("시원찮다" if k > 0.2 else ("거의 다 됐다" if k > 0.05 else "못 쓴다")))


## 밖에서 차를 살펴보는 창
class HoodAsk extends Ask:
	var yard: Garage
	var v: Vehicle

	func _init(g: Garage, car: Vehicle) -> void:
		yard = g
		v = car

	func _fix(what: String, cost: Dictionary, to: float, add: float, word_done: String) -> void:
		if not player._has_cost(cost):
			player.message.emit("%s 있어야 한다" % Items.ko(player.cost_text(cost), "이가"))
			return
		player.begin_chore(6.0, func() -> void:
			if not player._has_cost(cost):
				return
			player._pay(cost)
			v.cond[what] = clampf(v.part(what) + add, 0.0, to)
			v.used = true
			player.gain_tree_xp("engineer", 5.0)
			world.make_noise(player.position, Player.NOISE_BUILD)
			player.message.emit(word_done), "hammer")

	func acts() -> Array:
		var out: Array = []
		var motor: bool = v.stats()["skill"] in ["drive", "bike"]
		if motor and not v.broken():
			if v.part("engine") < 0.95:
				out.append(["엔진 손보기   ← 부품 2", func() -> void: _fix("engine", {"part": 2}, 1.0, 0.4, "엔진 소리가 한결 나아졌다")])
			if v.part("tires") < 0.95:
				if player.stuff.get("tire", 0) > 0:
					out.append(["타이어 갈아 끼우기   ← 타이어 1", func() -> void: _fix("tires", {"tire": 1}, 1.0, 0.6, "새 타이어를 끼웠다")])
				elif v.part("tires") < 0.5:
					out.append(["타이어 때우기   ← 부품 1", func() -> void: _fix("tires", {"part": 1}, 0.5, 0.25, "당분간은 버티겠다")])
			if v.part("battery") < 0.9 and player.stuff.get("carbattery", 0) > 0:
				out.append(["배터리 갈기   ← 자동차 배터리 1", func() -> void: _fix("battery", {"carbattery": 1}, 1.0, 1.0, "배터리를 갈았다")])
			if v.part("battery") < 0.08:
				out.append(["밀어서 시동 걸기", func() -> void:
					player.begin_chore(5.0, func() -> void:
						v.cond["battery"] = 0.12
						v.used = true
						player.stamina = maxf(0.0, player.stamina - 45.0)
						world.make_noise(player.position, 380.0)
						Sfx.play("engine", player.position)
						player.message.emit("부르릉! 걸렸다. 꺼뜨리지 말아야 한다"), "step")])
			if v.stats()["cover"] and not v.stats().has("armor") and v.plate < 3:
				var cost := {"scrap": 5 + v.plate * 2, "part": 2}
				out.append(["%s   ← %s" % [["앞에 쇠범퍼 달기", "옆구리에 철판 대기", "창문에 쇠창살 달기"][v.plate], player.cost_text(cost)], func() -> void:
					if not player._has_cost(cost):
						player.message.emit("재료가 모자란다")
						return
					player.begin_chore(9.0, func() -> void:
						if not player._has_cost(cost):
							return
						player._pay(cost)
						v.plate += 1
						v.used = true
						player.gain_tree_xp("engineer", 10.0)
						world.make_noise(player.position, 420.0)
						player.message.emit("단단해졌다. 그만큼 무거워졌고"), "hammer")])
			if v.kind in Garage.HOMES and not v.fitted:
				out.append(["안에 살림 들이기   ← 판자 5, 부품 3", func() -> void:
					if not player._has_cost({"plank": 5, "part": 3}):
						player.message.emit("재료가 모자란다")
						return
					player.begin_chore(12.0, func() -> void:
						if not player._has_cost({"plank": 5, "part": 3}):
							return
						player._pay({"plank": 5, "part": 3})
						v.fitted = true
						v.used = true
						player.vit.cheer(14.0)
						player.message.emit("침대와 버너, 물통을 놓았다. 이제 바퀴 달린 집이다"), "hammer")])
		if v.kind == Rig.KIND and world.plan != null:
			out.append_array(yard.main.rig.acts(v))
		if v.tow != null:
			out.append(["뒤에 단 %s 떼기" % v.tow.label(), func() -> void:
				yard.unhitch(v)
				player.message.emit("떼어 놓았다")])
		else:
			var o := yard.trailable(v)
			if o != null and not yard.main.locks.car_locked(o):
				out.append(["뒤에 %s 달기" % o.label(), func() -> void: player.message.emit(yard.hitch(v, o))])
		if v.towed_by != null:
			out.append(["앞차에서 떼기", func() -> void:
				yard.unhitch(v.towed_by)
				player.message.emit("떼어 놓았다")])
		if v.broken():
			out.append(["뜯어내기", func() -> void:
				if not Garage.TOOLS.any(func(t: String) -> bool: return player.weapons.has(t)):
					player.message.emit("지렛대나 쇠파이프 같은 게 있어야 뜯는다")
					return
				yard.strip(v)])
			if v.kind in ["pickup", "van", "truck"] and v.stripped == 0:
				out.append(["바퀴와 짐받이만 남겨 트레일러로   ← 고철 2, 부품 4", func() -> void:
					var cost := {"scrap": 2, "part": 4}
					if not player._has_cost(cost):
						player.message.emit("재료가 모자란다")
						return
					player.begin_chore(12.0, func() -> void:
						if not player._has_cost(cost):
							return
						player._pay(cost)
						v.kind = "trailer"
						v.hp = v.stats()["hp"]
						v.used = true
						v.update_parking()
						player.message.emit("그럴듯한 트레일러가 됐다"), "hammer")])
		return out

	func text() -> String:
		var out: Array[String] = [v.label(), ""]
		if v.broken():
			out.append("[ 완전히 망가졌다 ]")
			if v.stripped > 0:
				out.append("%d군데쯤 더 뜯을 수 있겠다" % (Garage.layers(v) - v.stripped))
		elif v.stats()["skill"] in ["drive", "bike"]:
			out.append("엔진   " + Garage.word(v.part("engine")))
			out.append("타이어   " + Garage.word(v.part("tires")))
			out.append("배터리   " + Garage.word(v.part("battery")))
			out.append("차체   " + Garage.word(v.hp / v.stats()["hp"]))
			if v.plate > 0:
				out.append(["", "쇠범퍼를 달았다", "철판을 둘렀다", "철판과 쇠창살로 덮었다"][v.plate])
		elif v.kind == Rig.KIND:
			var h: Dictionary = yard.main.rig.homes.get(v.id, {})
			out.append("바퀴가 마흔 개다. 견인차만 끌 수 있다")
			out.append("물탱크   %s%s" % [Rig.level(h.get("water", 0.0)), "" if h.get("hose", {}).is_empty() else " (호스를 이어 뒀다)"])
		else:
			out.append("[ 살펴볼 만한 건 없다 ]" if v.kind != "trailer" else "[ 차 뒤에 달아서 끌고 다닌다 ]")
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 물러서기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(v) and not v.is_queued_for_deletion() and player.vehicle == null and v.gap_to(player.position) < 130.0


## 차 안에서 할 수 있는 일
class CabinAsk extends Ask:
	var yard: Garage
	var v: Vehicle

	func _init(g: Garage, car: Vehicle) -> void:
		yard = g
		v = car

	func acts() -> Array:
		var home := Garage.homely(v)
		var out := [["침대에 눕기" if home else "좌석을 젖히고 눕기", func() -> void:
			done = true
			var said: String = yard.main.sleep.lie_down(Vector2i(-1, -1), Garage.SOFT.get(v.kind, 0.55) if not v.fitted else 0.95)
			if said != "":
				player.message.emit(said)]]
		if home:
			out.append(["요리하기", func() -> void: yard.main.open_ask.call_deferred(yard.main.home.cook_ask(Vector2i(-1, -1)))])
			if v.water >= 1.0:
				out.append(["물통에서 한 잔 마시기", func() -> void:
					v.water -= 1.0
					player.vit.thirst = maxf(0.0, player.vit.thirst - 40.0)
					Sfx.play("pickup")])
			if v.water >= 4.0 and player.vit.dirt > 10.0:
				out.append(["몸 씻기", func() -> void:
					v.water -= 4.0
					player.message.emit(player.vit.wash())])
			var had: int = player.stuff.get("water", 0) + player.stuff.get("rawwater", 0)
			if had > 0 and v.water < Garage.TANK:
				out.append(["가진 물을 물통에 붓기", func() -> void:
					for id: String in ["rawwater", "water"]:
						var n := mini(player.stuff.get(id, 0), int(Garage.TANK - v.water))
						if n > 0:
							player.add_item(id, -n)
							player.add_item("bottle", n)
							v.water += n
					player.message.emit("걸러서 물통에 담았다")])
			out.append(["커튼 걷기" if v.curtain else "커튼 치기", func() -> void:
				v.curtain = not v.curtain
				v.used = true
				Sfx.play("step", null, -8.0)])
		if Music.SONGS.keys().any(func(id: String) -> bool: return player.stuff.get("tape_" + id, 0) > 0):
			out.append(["테이프 틀기", func() -> void: yard.main.open_ask.call_deferred(Music.TapeAsk.new(yard.main.music))])
		return out

	func text() -> String:
		var out: Array[String] = [v.label() + " 안", ""]
		if Garage.homely(v):
			out.append("[ 물통: %s · 냉장고: %s ]" % ["비었다" if v.water < 1.0 else ("조금 있다" if v.water < Garage.TANK * 0.4 else "넉넉하다"), "차갑다" if v.part("battery") >= 0.12 else "꺼졌다"])
		elif v.stats()["cover"]:
			out.append("[ 좁지만 문은 잠긴다 ]")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "L: 짐칸      E: 그만두기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(v) and player.vehicle == v and absf(v.speed) < 5.0
