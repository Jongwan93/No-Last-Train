class_name Zoo
extends Node2D
## 동물원. 누군가 우리를 다 열어 줬어요. 나온 것들은 떼(band)마다 하나뿐이고, 도시와 들을 옮겨 다녀요.
##   lay    구역 하나를 통째로 짓기 (places.gd). 정문, 우리 넷, 새장, 매점과 사무실. 문은 모두 열려 있어요
##   떼     호랑이 둘, 사자 무리, 곰 둘, 코끼리, 얼룩말, 기린. 어디쯤 있는지만 적어 두다가 (bands), 내 가까이에 오면 진짜로 풀어놔요 (wildlife.gd)
##   맹수   도시를 떠돌고 가끔 내 쪽으로 와요. 쓰러뜨리면 다시는 안 나와요. 밤에는 멀리서 사자 울음이 들려요

const FENCE := Rect2i(4, 4, 56, 56)
const GATE: Array[int] = [30, 31, 32, 33, 34, 35]
## 우리: 네모, 문이 난 칸 [x, y, 옆으로인지], 바닥, 누가 살았는지
const PENS: Array[Dictionary] = [
	{"r": Rect2i(8, 8, 20, 16), "door": Vector2i(17, 23), "floor": ",", "who": "tiger", "text": "시베리아호랑이\n\n백두와 한라, 형제입니다.\n유리를 두드리지 마세요. 다 듣고 있습니다."},
	{"r": Rect2i(34, 8, 22, 16), "door": Vector2i(44, 23), "floor": ":", "who": "lion", "text": "아프리카사자\n\n하루의 스무 시간을 잡니다.\n나머지 네 시간에 무엇을 하는지는 상상에 맡깁니다."},
	{"r": Rect2i(8, 42, 20, 14), "door": Vector2i(17, 42), "floor": ",", "who": "bear", "text": "반달가슴곰\n\n먹이를 던지지 마세요.\n던지는 사람을 기억합니다."},
	{"r": Rect2i(34, 42, 22, 14), "door": Vector2i(44, 42), "floor": ":", "who": "elephant", "text": "코끼리와 기린\n\n코끼리 순이는 1985년에 왔습니다.\n사육사의 발소리를 알아듣습니다."},
]
const DOME := Vector2(38.5, 32.5)               # 새장
const DOME_R := 4.2
const NOTES: Array[String] = [
	"사육사의 수첩\n\n9일째. 사료가 떨어졌다.\n11일째. 순이가 울타리 앞에서 하루 종일 나를 본다.\n12일째. 굶겨 죽일 수는 없어서 문을 다 열었다.\n잘한 일인지는 모르겠다. 호랑이는 나를 보고도 그냥 지나갔다.",
	"사무실 칠판\n\n호랑이 2 사자 4 곰 2 코끼리 2 기린 2 얼룩말 4\n\n숫자마다 동그라미를 치고 화살표를 그어 놓았다.\n화살표는 모두 도시 쪽을 가리킨다.",
	"아이의 그림일기\n\n오늘은 사자를 봤다. 자고 있었다.\n아빠가 사자는 우리 안에 있어서 괜찮다고 했다.",
]
## 처음에 풀려난 떼. hunt = 도시로 들어가 사람 냄새를 따라다니는지
const HERDS: Array[Dictionary] = [
	{"kind": "tiger", "n": 1, "hunt": true}, {"kind": "tiger", "n": 1, "hunt": true}, {"kind": "lion", "n": 4, "hunt": true}, {"kind": "bear", "n": 1, "hunt": true}, {"kind": "bear", "n": 1, "hunt": false},
	{"kind": "elephant", "n": 2, "hunt": false}, {"kind": "giraffe", "n": 2, "hunt": false}, {"kind": "zebra", "n": 4, "hunt": false},
]
const PACE := 34.0                              # 떼가 옮겨 다니는 빠르기 (1초에)
const NEAR := 2300.0                            # 이만큼 가까워지면 진짜로 풀어놔요
const DRAWN := 0.34                             # 새 목적지를 정할 때 내 쪽으로 올 확률
const SCENT := 14.0                             # 내 냄새를 맡는 거리 (구역)

var main: Node
var world: WorldMap
var player: Player
var bands: Array[Dictionary] = []               # {"kind", "n", "hunt", "at", "goal", "live"(풀려 있는 놈들), "rest"}
var _tick := 0.0
var _roar := 50.0


# ---------------------------------------------------------------- 짓기 (다른 스레드에서 돌아요)

static func lay(s: Sector, rng: RandomNumberGenerator) -> void:
	var o := Vector2i(s.ox, s.oy)
	s.fill_rect(Rect2i(o + Vector2i(3, 3), Vector2i(58, 58)), ",")
	s._fence(Rect2i(o + FENCE.position, FENCE.size))
	for r: Rect2i in [Rect2i(3, 30, 54, 6), Rect2i(15, 24, 5, 18), Rect2i(42, 24, 5, 18), Rect2i(29, 25, 5, 16), Rect2i(33, 27, 11, 11)]:
		s.fill_rect(Rect2i(o + r.position, r.size), ".")
	Buildings.build(s, rng, Rect2i(o + Vector2i(48, 25), Vector2i(10, 5)), "kiosk", 1)
	Buildings.build(s, rng, Rect2i(o + Vector2i(48, 36), Vector2i(10, 5)), "office", 1)
	for i in PENS.size():
		_pen(s, rng, o, PENS[i])
	# 새장
	for y in range(-5, 6):
		for x in range(-5, 6):
			var c := Vector2i(DOME.floor()) + Vector2i(x, y)
			var d := (Vector2(c) + Vector2(0.5, 0.5)).distance_to(DOME)
			if d > DOME_R - 0.55 and d < DOME_R + 0.5 and not (x < -2 and absi(y) <= 1):
				Traces.put(s, o + c, "ride")
			elif d <= DOME_R - 0.55:
				s.set_tile(o + c, ",")
	for c: Vector2i in [Vector2i(5, 29), Vector2i(5, 36)]:
		s.set_tile(o + c, ".")
		Traces.put(s, o + c, "ride")
	for y in GATE:
		s.set_tile(o + Vector2i(4, y), ".")
	for i in NOTES.size():
		Traces.put(s, o + [Vector2i(20, 25), Vector2i(47, 37), Vector2i(31, 27)][i], "note", 0, {"text": NOTES[i]})
	for e: Array in [["stroller", 24, 34], ["stroller", 33, 39], ["trash", 14, 31], ["luggage", 28, 33], ["trolley", 46, 30], ["patch", 58, 33]]:
		Traces.put(s, o + Vector2i(e[1], e[2]), e[0])
	# 수의사가 쓰던 약
	for c: Vector2i in [Vector2i(50, 38), Vector2i(53, 38), Vector2i(55, 39)]:
		Traces.pile(s, o + c, {"bandage": rng.randi_range(1, 3), "disinfect": 1, "painkiller": rng.randi_range(1, 2)}, false)
	# 뜯어 먹힌 자취
	for i in 9:
		var c := o + (Vector2i(rng.randi_range(8, 46), rng.randi_range(30, 35)) if i < 6 else Vector2i(rng.randi_range(37, 53), rng.randi_range(12, 20)))
		Aftermath.body(s, rng, c, "fallen")
	for r: Rect2i in [Rect2i(29, 6, 4, 17), Rect2i(29, 43, 4, 14), Rect2i(6, 25, 8, 4), Rect2i(6, 37, 8, 4), Rect2i(21, 25, 7, 4), Rect2i(21, 37, 7, 4)]:
		Places._trees(s, rng, Rect2i(o + r.position, r.size), 0.09)
	for i in 14:
		Traces.foe(s, o + Vector2i(rng.randi_range(10, 46), rng.randi_range(28, 37)))


## 우리 하나: 쇠창살, 열린 문, 바위와 물웅덩이, 앞에 세운 안내판
static func _pen(s: Sector, rng: RandomNumberGenerator, o: Vector2i, p: Dictionary) -> void:
	var r: Rect2i = p["r"]
	var door: Vector2i = p["door"]
	s.fill_rect(Rect2i(o + r.position, r.size), p["floor"])
	# 물웅덩이와 바위 굴
	var pool := Vector2(r.position) + Vector2(r.size) * Vector2(0.72, 0.5)
	var den := Vector2(r.position) + Vector2(4.0, 4.0 if door.y > r.position.y else r.size.y - 5.0)
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in range(r.position.x + 1, r.end.x - 1):
			var at := Vector2(x + 0.5, y + 0.5)
			var d := ((at - pool) / Vector2(3.6, 2.5)).length()
			if d < 1.0:
				s.set_tile(o + Vector2i(x, y), "~")
			elif absf(at.distance_to(den) - 2.6) < 0.6 and rng.randf() < 0.75 and absi(x - door.x) > 1:
				s.set_tile(o + Vector2i(x, y), "R")
			elif p["floor"] == "," and rng.randf() < 0.035:
				s.set_tile(o + Vector2i(x, y), "t")
	for x in range(r.position.x, r.end.x):
		for y: int in [r.position.y, r.end.y - 1]:
			var c := Vector2i(x, y)
			if c == door or c == door + Vector2i(1, 0):
				s.set_tile(o + c, ".")
				if c == door:
					Traces.put(s, o + c, "zgate", 0, {"up": 1 if y == r.position.y else -1})
			else:
				Traces.put(s, o + c, "zbar", 0, {"end": x == r.position.x or x == r.end.x - 1})
	for y in range(r.position.y + 1, r.end.y - 1):
		Traces.put(s, o + Vector2i(r.position.x, y), "zbar", 1)
		Traces.put(s, o + Vector2i(r.end.x - 1, y), "zbar", 1)
	var out := 1 if door.y > r.position.y + 2 else -1
	Traces.put(s, o + door + Vector2i(3, out), "board", 0, {"text": p["text"]})


# ---------------------------------------------------------------- 떼

func home() -> Vector2i:
	return world.plan.places.find_key("zoo") if world.plan != null and world.plan.places.values().has("zoo") else Vector2i(-1, -1)


## 가장 가까운 큰 도시의 한복판 (구역)
func city() -> Vector2:
	var z := Vector2(home())
	var best := Vector2.ZERO
	var near := INF
	for t: Dictionary in world.plan.towns:
		var c := Vector2(t["x"], t["y"])
		if int(t["rank"]) >= 2 and c.distance_to(z) < near:
			near = c.distance_to(z)
			best = c
	return best


func _begin() -> void:
	var z := home()
	if z.x < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.seed, "zoo"])
	for h in HERDS:
		var b := {"kind": h["kind"], "n": h["n"], "hunt": h["hunt"], "at": Vector2.ZERO, "goal": Vector2.ZERO, "live": [], "rest": rng.randf_range(0.0, 60.0)}
		var to := city() if h["hunt"] else Vector2(z)
		b["at"] = (to + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, 5.0 if h["hunt"] else 2.0) + Vector2(0.5, 0.5)) * Region.S * WorldMap.TILE
		b["goal"] = b["at"]
		bands.append(b)


## 다음에 갈 곳. 맹수는 도시를 맴돌다가, 내 냄새가 닿으면 가끔 내 쪽으로 와요
func _aim(b: Dictionary) -> void:
	var size := Region.S * WorldMap.TILE
	var around := city() if b["hunt"] else Vector2(home())
	if b["hunt"] and main.cycle.day > 1 and randf() < DRAWN and b["at"].distance_to(player.position) < SCENT * size and not world.deep:
		b["goal"] = player.position + Vector2.from_angle(randf() * TAU) * 700.0
	else:
		b["goal"] = (around + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 6.0 if b["hunt"] else 3.0) + Vector2(0.5, 0.5)) * size
	b["goal"] = Vector2(clampf(b["goal"].x, size, (Region.SW - 1) * size), clampf(b["goal"].y, size, (Region.SH - 1) * size))


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or world.test_map or world.plan == null:
		return
	_tick = 1.0
	if bands.is_empty():
		_begin()
	for b in bands:
		if b["n"] <= 0:
			continue
		if not b["live"].is_empty():
			_watch(b)
			continue
		b["rest"] -= 1.0
		if b["rest"] <= 0.0:
			var to: Vector2 = b["goal"] - b["at"]
			if to.length() < PACE * 2.0:
				b["rest"] = randf_range(20.0, 120.0)
				_aim(b)
			else:
				b["at"] += to.normalized() * PACE
		if b["at"].distance_to(player.position) < NEAR and not world.deep and player.level == 0 and world.floors.now == 0 and main.wildlife.auto:
			appear(b)
	_call_out()


## 내 가까이에 온 떼를 진짜로 풀어놔요. 화면 밖에서요
func appear(b: Dictionary) -> bool:
	var at: Vector2 = main.wildlife._spot("stray", [1150.0, 1600.0])
	if not at.is_finite():
		return false
	for a: Animal in main.wildlife.release(b["kind"], at, b["n"]):
		a.hungry = b["hunt"] and randf() < 0.75
		b["live"].append(a)
	# 맹수가 지나간 자리에는 먹다 남긴 것이 있어요
	if b["hunt"] and randf() < 0.5:
		var left: Animal = main.wildlife.make("doe", world.center_of(world.cell_of(at)) + Vector2(20, 0), -9, {})
		left.meat = 1
		left.leave_dead()
	return true


## 풀려 있는 떼: 몇이 남았는지 세고, 다 멀어졌으면 다시 적어 두기만 해요
func _watch(b: Dictionary) -> void:
	var sum := Vector2.ZERO
	var up := 0
	var gone := false
	for a: Variant in b["live"]:
		if not is_instance_valid(a) or a.is_queued_for_deletion():
			gone = true
		elif not a.dead():
			up += 1
			sum += a.position
	if up > 0:
		b["at"] = sum / up
		b["left"] = up
		if not gone:
			b["n"] = up
	else:
		if not gone:
			b["n"] = 0                    # 다 쓰러졌어요
		b["live"].clear()
		b["rest"] = 90.0


## 밤이면 멀리서 사자가 울어요
func _call_out() -> void:
	_roar -= 1.0
	if _roar > 0.0 or world.darkness < 0.4 or world.deep:
		return
	_roar = randf_range(60.0, 170.0)
	for b in bands:
		var d: float = b["at"].distance_to(player.position)
		if b["kind"] == "lion" and b["n"] > 0 and d < 9.0 * Region.S * WorldMap.TILE and d > 900.0:
			Sfx.play_toward("lion", b["at"], -7.0 - d / 2400.0, randf_range(0.92, 1.05))


# ---------------------------------------------------------------- 그리기

func line_up(v: IsoView, out: Array[Dictionary]) -> void:
	if world.plan == null or world.deep:
		return
	var key := home()
	if key.x < 0 or not world.is_loaded(key):
		return
	var o := Vector2(key * Region.S)
	var see := v._view.grow(120.0)
	var c := o + DOME
	if see.grow_individual(220, 100, 220, 320).has_point(v._iso_t(c.x, c.y)):
		out.append({"depth": c.x + c.y - DOME_R, "node": self, "bit": _draw_dome.bind(v, c, false)})
		out.append({"depth": c.x + c.y + DOME_R, "node": self, "bit": _draw_dome.bind(v, c, true)})
	c = o + Vector2(4.6, 36.0)
	if see.grow_individual(280, 200, 280, 200).has_point(v._iso_t(c.x, c.y)):
		out.append({"depth": c.x + c.y + 1.0, "node": self, "bit": _draw_gate.bind(v, o)})


## 그물로 덮은 둥근 새장. 앞쪽 살은 따로 나중에 그려요. 한쪽이 찢어져 있어요
func _draw_dome(v: IsoView, c: Vector2, front: bool) -> void:
	var tall := 196.0
	var iron := Color("3f6b58") if front else Color("2f4f42")
	var at := func(ang: float, up: float) -> Vector2:
		return Funfair._p(v, c.x + cos(ang) * DOME_R * cos(up), c.y + sin(ang) * DOME_R * cos(up), sin(up) * tall)
	for i in 16:
		var a := TAU * i / 16.0
		var near := cos(a) + sin(a) > 0.0
		if near != front:
			continue
		var last: Vector2 = at.call(a, 0.0)
		for k in range(1, 9):
			var q: Vector2 = at.call(a, PI * 0.5 * k / 8.0)
			v._m.line(last, q, iron, 5.6 if i % 4 == 0 else 3.4)
			if front:
				v._m.line(last + Vector2(-1, -1), q + Vector2(-1, -1), Color(iron.lightened(0.35), 0.7), 1.6)
			last = q
	for k in range(1, 8):
		var up := PI * 0.5 * k / 8.0
		for i in 32:
			var a := TAU * i / 32.0
			var b := TAU * (i + 1) / 32.0
			if (cos((a + b) * 0.5) + sin((a + b) * 0.5) > 0.0) != front:
				continue
			if i in [4, 5, 6] and k in [3, 4, 5]:
				continue                  # 찢어진 자리
			v._m.line(at.call(a, up), at.call(b, up), Color(iron, 0.95), 4.0 if k % 3 == 1 else 2.0)
	if front:
		v._m.circle(Funfair._p(v, c.x, c.y, tall + 4.0), 5.0, iron)


## 정문: 돌기둥 둘과 발자국이 찍힌 초록 간판
func _draw_gate(v: IsoView, o: Vector2) -> void:
	for y: float in [29.0, 36.0]:
		Funfair.box(v, o.x + 5.05, o.y + y + 0.05, o.x + 5.95, o.y + y + 0.95, 0.0, 108.0, Color("8f8a7c"))
		Funfair.box(v, o.x + 4.95, o.y + y - 0.05, o.x + 6.05, o.y + y + 1.05, 108.0, 118.0, Color("a9a392"))
	Funfair.box(v, o.x + 5.3, o.y + 29.0, o.x + 5.7, o.y + 37.0, 118.0, 154.0, Color("3c6a4c"))
	for i in 5:
		var at := Funfair._p(v, o.x + 5.72, o.y + 30.2 + i * 1.4, 134.0)
		var col := Color("e8dfc4")
		v._m.circle(at + Vector2(0, 3), 6.0, col)
		for k in 4:
			v._m.circle(at + Vector2.from_angle(-PI * 0.5 + (k - 1.5) * 0.55) * 9.5 + Vector2(0, 2), 2.5, col)


## 쇠창살 한 칸 (rot 0 = x를 따라, 1 = y를 따라)
static func draw_bar(v: IsoView, cell: Vector2i, t: Dictionary, alpha: float) -> void:
	var along := Vector2(1, 0) if int(t.get("rot", 0)) == 0 else Vector2(0, 1)
	var a := Vector2(cell) + Vector2(0.5, 0.5) - along * 0.5
	var iron := Color(Color("4d5654"), alpha)
	v._m.line(v._iso_t(a.x, a.y), v._iso_t(a.x + along.x, a.y + along.y), Color(0, 0, 0, 0.3 * alpha), 7.0)
	Funfair.box(v, a.x - 0.07 if along.x == 0 else a.x, a.y - 0.07 if along.y == 0 else a.y, a.x + (1.0 if along.x > 0 else 0.07), a.y + (1.0 if along.y > 0 else 0.07), 0.0, 9.0, Color(Color("8d897e"), alpha))
	for i in 6:
		var p := a + along * (i / 6.0)
		v._m.line(Funfair._p(v, p.x, p.y, 8.0), Funfair._p(v, p.x, p.y, 74.0 if i == 0 else 70.0), iron if i > 0 else iron.darkened(0.2), 4.4 if i == 0 else 2.0)
	for z: float in [22.0, 66.0]:
		v._m.line(Funfair._p(v, a.x, a.y, z), Funfair._p(v, a.x + along.x, a.y + along.y, z), iron.lightened(0.08), 3.0)


## 활짝 열린 문짝
static func draw_leaf(v: IsoView, cell: Vector2i, t: Dictionary, alpha: float) -> void:
	var a := Vector2(cell) + Vector2(0.02, 0.5)
	var way := Vector2(-0.35, -1.6 * float(t.get("up", 1)))
	var iron := Color(Color("6a5a44"), alpha)
	for i in 9:
		var p := a + way * (i / 8.0)
		v._m.line(Funfair._p(v, p.x, p.y, 4.0), Funfair._p(v, p.x, p.y, 70.0), iron, 4.0 if i in [0, 8] else 2.0)
	for z: float in [6.0, 36.0, 68.0]:
		v._m.line(Funfair._p(v, a.x, a.y, z), Funfair._p(v, a.x + way.x, a.y + way.y, z), iron.lightened(0.06), 3.0)


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"bands": bands.map(func(b: Dictionary) -> Array: return [b["kind"], b["n"], b["hunt"], b["at"].x, b["at"].y])}


func from_save(d: Dictionary) -> void:
	bands.clear()
	for e: Array in d.get("bands", []):
		var at := Vector2(float(e[3]), float(e[4]))
		bands.append({"kind": String(e[0]), "n": int(e[1]), "hunt": bool(e[2]), "at": at, "goal": at, "live": [], "rest": 30.0})
