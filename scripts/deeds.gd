class_name Deeds
extends Node
## 도시의 시설에서 하는 일 (시설은 amenity.gd). 정해 둔 물건(AT) 옆에서 E를 누르면 고를 수 있어요
##   주유기      땅속 탱크에 남은 기름을 통에 받거나 곁에 세운 차에 넣어요. 전기가 끊기면 손잡이를 돌려야 해서 느리고 시끄러워요
##   쌓인 폐차   연장으로 부품을 떼요. 시끄럽고, 가끔 위의 차가 미끄러져 내려요
##   압착기      기름을 넣고 돌려 고철을 뽑아요. 온 동네가 다 들어요
##   쓰레기      뒤져요. 별게 다 나오지만 더러워지고 탈이 날 수 있어요

const REACH := 1.7                # 물건의 가장자리에서 손이 닿는 거리 (칸)
const DAY := 7200.0
const HOSE := 5.5                 # 주유 호스가 닿는 거리 (칸)
## 물건 → [하는 일의 갈래, 창의 제목]
const AT := {
	"fuelisle": ["pump", "주유기"], "fuelretro": ["pump", "주유기"], "fuelold": ["pump", "손잡이 주유기"],
	"wreckstack0": ["strip", "쌓인 폐차"], "wreckstack1": ["strip", "쌓인 폐차"], "wreckstack2": ["strip", "쌓인 폐차"],
	"crusher": ["press", "압착기"], "trashheap0": ["rummage", "쓰레기 더미"], "trashheap1": ["rummage", "쓰레기 더미"],
}
## 쓰레기 더미에서 나오는 것: [물건, 무게, 가장 많이 몇 개]
const JUNK := [["glassbottle", 9, 3], ["bottle", 9, 3], ["scrap", 14, 4], ["plank", 8, 3], ["rotten", 8, 2], ["can", 5, 2], ["part", 6, 2], ["tire", 3, 1], ["battery", 4, 2], ["alarmclock", 2, 1], ["journal", 3, 1], ["lighter", 3, 1], ["boombox", 1, 1], ["harmonica", 1, 1], ["tape_c", 1, 1], ["soap", 2, 1], ["radio", 1, 1]]

var main: Node
var world: WorldMap
var player: Player
var near := Vector2i(-1, -1)      # 손이 닿는 물건의 본래 칸
var what := ""                    # 그 물건의 이름
var log := {}                     # "x,y/일" → 때나 횟수
var tanks := {}                   # 주유소의 구역 "x,y" → 땅속 탱크에 남은 기름 (연료통)
var _tick := 0.0


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_scan()


func _scan() -> void:
	near = Vector2i(-1, -1)
	what = ""
	if world.away or world.plan == null or player.vehicle != null or player.near_vehicle != null or player.dead or player.level != 0 or world.floors.now != 0:
		return
	var at := player.position / WorldMap.TILE
	var c := world.cell_of(player.position)
	var least := REACH
	for y in range(-2, 3):
		for x in range(-2, 3):
			var q := c + Vector2i(x, y)
			var t := world.thing_at(q)
			if t.is_empty():
				continue
			var o := Vector2i(int(t["of"][0]), int(t["of"][1])) if t.has("of") else q
			var id: String = world.thing_at(o).get("m", "") if t.has("of") else t.get("m", "")
			var d := at.distance_to(at.clamp(Vector2(q), Vector2(q + Vector2i.ONE)))
			if AT.has(id) and d < least:
				least = d
				near = o
				what = id


func hint() -> String:
	return "" if what == "" else "E: " + String(AT[what][1])


func touch() -> bool:
	if what == "" or player.vehicle != null:
		return false
	main.open_ask(DeedAsk.new(self, near, what))
	return true


## 이 칸이 든 큰 자리 (grand.gd)
func site(c: Vector2i) -> Dictionary:
	var k := world.sector_key(c)
	for one: Dictionary in world.plan.grands:
		if Rect2i(one["at"], one["size"]).has_point(k):
			return one
	return {}


func mark(c: Vector2i, id: String) -> float:
	return float(log.get("%d,%d/%s" % [c.x, c.y, id], 0.0))


func note(c: Vector2i, id: String, v: float) -> void:
	log["%d,%d/%s" % [c.x, c.y, id]] = v


## 창의 첫 설명
func line(c: Vector2i, id: String) -> String:
	match String(AT[id][0]):
		"pump":
			return "화면에 불이 들어와 있다." if world.mains else "화면이 꺼져 있다. 옆구리에 비상 손잡이가 접혀 있다."
		"strip":
			return "세 대가 포개져 있다. 맨 위의 것이 조금 기울었다." if mark(c, "strip") < 3.0 else "쓸 만한 것은 다 떼어 냈다."
		"press":
			return "유압 기름 냄새가 난다. 틀 안에 반쯤 눌린 차가 끼어 있다."
		"rummage":
			return "파리가 새까맣게 앉았다 날아오른다." if mark(c, "rummage") < 3.0 else "더 뒤질 것이 없다."
	return ""


## 할 수 있는 일들: [[글, 하는 일, 덧붙이는 말], ...]
func acts(c: Vector2i, id: String) -> Array:
	match String(AT[id][0]):
		"pump": return _pump(c)
		"strip": return _strip(c)
		"press": return _press(c)
		"rummage": return _rummage(c)
	return []


# ---------------------------------------------------------------- 주유소

static func stock(one: Dictionary) -> int:
	var h := absi(hash([one["at"], one["name"], "tank"]))
	if one["kind"] != "gas":
		return h % 4
	if Fuel.small(one):
		return h % 6
	return 0 if h % 5 == 0 else (8 + h / 5 % 13 if Fuel.trucks(one) else 3 + h / 5 % 10)


func left(one: Dictionary) -> int:
	return int(tanks.get("%d,%d" % [one["at"].x, one["at"].y], stock(one)))


func draw_off(one: Dictionary, n: int) -> void:
	tanks["%d,%d" % [one["at"].x, one["at"].y]] = maxi(0, left(one) - n)


## 호스가 닿는 자리에 세워 둔 차
func parked() -> Vehicle:
	var best: Vehicle = null
	var least := HOSE * WorldMap.TILE
	for v: Vehicle in main.vehicles.get_children():
		var d := v.position.distance_to(player.position)
		if d < least and v.hp > 0.0 and float(Vehicle.KINDS[v.kind]["tank"]) > 0.0:
			least = d
			best = v
	return best


func _pump(c: Vector2i) -> Array:
	var one := site(c)
	if one.is_empty():
		return []
	var slow := 5.0 if world.mains else 12.0
	var loud := 170.0 if world.mains else 380.0
	var sound := "splash" if world.mains else "squeak"
	var out: Array = [["기름을 통 하나에 받는다", func() -> void:
		_job(slow, sound, loud, func() -> String:
			if left(one) <= 0:
				return "헛바람 소리만 난다. 탱크가 비었다"
			draw_off(one, 1)
			player.add_item("fuel", 1)
			return "기름 한 통을 받았다"), "" if world.mains else "전기가 끊겨 손잡이를 돌려야 한다. 삐걱거리는 소리가 멀리 간다"]]
	var v := parked()
	if v != null:
		var room := ceili((float(Vehicle.KINDS[v.kind]["tank"]) - v.fuel) / Vehicle.FUEL_PER_CAN - 0.1)
		if room > 0:
			out.append(["%s에 가득 넣는다" % Vehicle.KINDS[v.kind]["name"], func() -> void:
				_job(slow * mini(room, maxi(1, left(one))) * 0.8, sound, loud, func() -> String:
					var n := 0
					while is_instance_valid(v) and left(one) > 0 and v.refuel():
						draw_off(one, 1)
						n += 1
					return "헛바람 소리만 난다. 탱크가 비었다" if n == 0 else "기름이 찰랑거린다" if left(one) > 0 else "넣다가 소리가 헛돈다. 탱크가 바닥났다")])
	out.append(["탱크에 자를 넣어 본다", func() -> void:
		_job(4.0, "clack", 0.0, func() -> String:
			var n := left(one)
			return "자가 마른 채로 올라온다. 텅 비었다" if n == 0 else "끝만 젖었다. %d통쯤 남았다" % n if n < 4 else "기름이 한참 올라와 있다. %d통쯤 된다" % n)])
	return out


# ---------------------------------------------------------------- 폐차장과 매립지

func _strip(c: Vector2i) -> Array:
	if mark(c, "strip") >= 3.0:
		return []
	var tool := player.weapons.has("crowbar")
	return [["부품을 떼어 낸다", func() -> void:
		_job(11.0 if tool else 19.0, "clatter", 420.0, func() -> String:
			note(c, "strip", mark(c, "strip") + 1.0)
			player.gain_tree_xp("engineer", 5.0)
			var got := {"scrap": randi_range(2, 4), "part": randi_range(1, 2)}
			if randf() < 0.22:
				got["tire"] = 1
			elif randf() < 0.18:
				got["carbattery"] = 1
			elif randf() < 0.2:
				got["fuel"] = 1
			_take(got)
			if randf() < 0.12:
				world.make_noise(player.position, 1100.0)
				Sfx.play("clatter", player.position, 4.0, 0.6)
				player.hurt(randf_range(5.0, 12.0), "", true, "미끄러진 차")
				return "맨 위의 차가 미끄러져 내렸다. 소리가 사방으로 퍼진다"
			return "떼어 낸 것: " + told(got)), "" if tool else "쇠지렛대가 있으면 빠르다"]]


func _press(c: Vector2i) -> Array:
	return [["압착기를 돌려 고철을 뽑는다   ← 연료통 1", func() -> void:
		if mark(c, "press") > 0.0 and world.now - mark(c, "press") < DAY * 0.5:
			player.message.emit("유압이 아직 덜 찼다. 반나절은 있어야 한다")
		elif player.get_item("fuel") < 1:
			player.message.emit("연료통이 없다")
		else:
			_job(16.0, "engine", 1300.0, func() -> String:
				if player.get_item("fuel") < 1:
					return "연료통이 없다"
				player.add_item("fuel", -1)
				note(c, "press", world.now)
				var got := {"scrap": randi_range(9, 13), "part": randi_range(1, 3)}
				_take(got)
				return "차 한 대가 책상만 해졌다. 나온 것: " + told(got)), "아주 멀리까지 들린다"]]


func _rummage(c: Vector2i) -> Array:
	if mark(c, "rummage") >= 3.0:
		return []
	var safe: bool = player.worn.get("mask", "") != "" or player.worn.get("hands", "") != ""
	return [["뒤진다", func() -> void:
		_job(10.0, "step", 120.0, func() -> String:
			note(c, "rummage", mark(c, "rummage") + 1.0)
			player.vit.dirt = minf(100.0, player.vit.dirt + 12.0)
			var got := {}
			for i in randi_range(1, 3):
				var e := _draw(JUNK)
				got[e[0]] = got.get(e[0], 0) + randi_range(1, e[2])
			_take(got)
			if randf() < (0.05 if safe else 0.14):
				player.vit.belly = maxf(player.vit.belly, 700.0)
				return "나온 것: %s. 속이 뒤집힌다" % told(got)
			return "나온 것: " + told(got)), "" if safe else "맨손과 맨얼굴이다. 탈이 날지도 모른다"]]


# ---------------------------------------------------------------- 도우미

func _job(secs: float, sound: String, loud: float, done: Callable) -> void:
	if loud > 0.0:
		world.make_noise(player.position, loud * 0.5)
	player.begin_chore(secs, func() -> void:
		if loud > 0.0:
			world.make_noise(player.position, loud)
		player.message.emit(done.call()), sound)


func _take(got: Dictionary) -> void:
	for id: String in got:
		player.add_item(id, got[id])
	Sfx.play("pickup", player.position, -6.0)


static func _draw(list: Array) -> Array:
	var sum := 0
	for e: Array in list:
		sum += e[1]
	var n := randi() % sum
	for e: Array in list:
		n -= e[1]
		if n < 0:
			return e
	return list[0]


static func told(got: Dictionary) -> String:
	var out: Array[String] = []
	for id: String in got:
		out.append("%s %d" % [Gear.label(id), got[id]])
	return ", ".join(out)


func to_save() -> Dictionary:
	return {"log": log, "tanks": tanks}


func from_save(d: Dictionary) -> void:
	log = {}
	tanks = {}
	for k: String in d.get("log", {}):
		log[k] = float(d["log"][k])
	for k: String in d.get("tanks", {}):
		tanks[k] = int(d["tanks"][k])


class DeedAsk extends Ask:
	var way: Deeds
	var at: Vector2i
	var id: String

	func _init(d: Deeds, cell: Vector2i, thing: String) -> void:
		way = d
		at = cell
		id = thing

	func text() -> String:
		var lines: Array[String] = [Deeds.AT[id][1], "", way.line(at, id), ""]
		lines.append_array(Ask.list(way.acts(at, id)))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var all := way.acts(at, id)
		if n < 1 or n > all.size():
			return ""
		done = true
		all[n - 1][1].call()
		return ""

	func alive() -> bool:
		return way.near == at
