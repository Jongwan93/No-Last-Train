class_name Funfair
extends Node2D
## 놀이공원. 큰 도시 밖에 있고, 전기를 넣으면 음악과 불이 켜져서 이 일대의 좀비가 다 모여들어요.
##   lay       구역 하나를 통째로 짓기 (places.gd). 정문, 회전목마 광장, 대관람차, 롤러코스터, 매점과 놀이 천막
##   제어반     동쪽 기계실 앞. 도시 전기가 살아 있으면 그냥, 아니면 연료 한 통에 한 시간쯤 돌아요. 시계 스위치로 늦게 켤 수도 있어요
##   미끼      켜져 있는 동안 소리가 멀리 퍼지고, 둘레 구역에 흩어져 있던 놈들이 하나씩 이쪽으로 옮겨 와요. 그만큼 그 동네는 비어요
##   막차      롤러코스터는 꼭대기에 멈춰 있어요. 전기가 들어오면 내려와서 안전바가 풀리고, 묶여 있던 이들이 내려요

const FENCE := Rect2i(4, 4, 56, 56)
const GATE: Array[int] = [29, 30, 31, 32, 33, 34]      # 서쪽 울타리가 트인 줄
const RING := Vector2(31.5, 31.5)               # 회전목마 가운데 (구역 안의 자리, 칸)
const RING_R := 3.1
const WHEEL := Vector2(47.5, 14.5)              # 대관람차 가운데
const WHEEL_R := 5.4
const HUB := 246.0
const UP := 39.0                                # 한 칸 길이가 화면에서 서 있을 때의 높이
const BOX := Vector2i(50, 33)                   # 제어반
const PATH: Array[Vector3] = [Vector3(18, 43, 18), Vector3(26, 43, 18), Vector3(33, 43, 18), Vector3(39, 43, 34), Vector3(45, 43, 132), Vector3(51, 43.6, 232), Vector3(55, 47.5, 278),
	Vector3(52, 52.5, 250), Vector3(46, 54, 92), Vector3(41, 54, 20), Vector3(36, 54, 108), Vector3(31, 54, 164), Vector3(26, 54, 92), Vector3(21, 54, 22),
	Vector3(16, 53.5, 88), Vector3(11, 51.5, 124), Vector3(8.5, 48, 96), Vector3(11, 44.2, 44)]
const STATION := Rect2i(20, 44, 14, 1)          # 타는 곳
const LAMPS: Array[Vector2i] = [Vector2i(8, 28), Vector2i(8, 35), Vector2i(15, 28), Vector2i(15, 35), Vector2i(22, 28), Vector2i(22, 35), Vector2i(41, 28), Vector2i(41, 35), Vector2i(48, 28), Vector2i(48, 35),
	Vector2i(27, 23), Vector2i(36, 23), Vector2i(27, 16), Vector2i(36, 16), Vector2i(27, 9), Vector2i(36, 9)]
const STRINGS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(2, 4), Vector2i(1, 3), Vector2i(3, 5), Vector2i(6, 8), Vector2i(7, 9), Vector2i(10, 12), Vector2i(12, 14), Vector2i(11, 13), Vector2i(13, 15), Vector2i(0, 1), Vector2i(14, 15)]
const TINTS: Array[Color] = [Color("d9483b"), Color("e9b43c"), Color("3f86c4"), Color("4aa36a"), Color("e57f34"), Color("9a62b4")]
const BULBS: Array[Color] = [Color("ffd873"), Color("ff7f6a"), Color("7fd4ff"), Color("a6f08a")]
const BURN := 300.0                             # 연료 한 통으로 도는 시간 (초). 게임 속 한 시간
const LATE := 300.0                             # 시계 스위치
const LOUD := 2700.0                            # 음악이 들리는 거리
const CROWD := 130                              # 이만큼 모이면 더는 안 불러와요
const REACH := 72.0
const NOTES: Array[String] = [
	"기계실 근무표\n\n관람차는 바람이 세면 세운다.\n정전되면 롤러코스터부터 확인할 것.\n비상 발전은 연료 한 통에 한 시간.\n\n맨 아래에 다른 글씨\n꼭대기에 사람이 있는데 전기가 안 들어온다.",
	"구겨진 안내지\n\n개장 40주년 여름 축제\n밤 열 시까지 모든 놀이기구를 운행합니다.\n\n뒷면에 크레용으로\n목마 탄 다음에 솜사탕 먹기",
	"매표소 쪽지\n\n음악을 켜니까 전부 이리로 왔다.\n문을 못 잠갔다.\n누가 또 켜려거든 시계를 맞춰 놓고 멀리 가 있어라.",
]

var main: Node
var world: WorldMap
var player: Player
var parks := {}                   # 구역 → {"on", "left"(남은 연료, 초), "wait"(시계), "spin"(0~1), "turn", "train", "ridden", "stop"}
var near := false
var near_key := Vector2i.ZERO
var _here: Array[Vector2i] = []   # 지금 올라와 있는 놀이공원
var _tick := 0.0
var _call := 0.0
var _pull_t := 0.0
static var _track: Array = []     # 레일을 잘게 나눈 자리 [Vector2, 높이, 옆 방향, 앞 방향]
static var _rows := {}            # 대각선 → 거기 그릴 레일 조각들


# ---------------------------------------------------------------- 짓기 (다른 스레드에서 돌아요)

## 레일 위 i번째 자리 (한 칸에 두 조각)
static func track() -> Array:
	if not _track.is_empty():
		return _track
	var raw: Array[Vector3] = []
	var n := PATH.size()
	for i in n:
		for k in 24:
			raw.append(_curve(PATH[(i + n - 1) % n], PATH[i], PATH[(i + 1) % n], PATH[(i + 2) % n], k / 24.0))
	# 고른 간격으로 다시 나눠요
	var even: Array[Vector3] = []
	var left := 0.0
	for i in raw.size():
		var a := raw[i]
		var b := raw[(i + 1) % raw.size()]
		var d := Vector2(b.x - a.x, b.y - a.y).length()
		while left < d:
			even.append(a.lerp(b, left / d))
			left += 0.5
		left -= d
	var out := []
	for i in even.size():
		var f := even[(i + 1) % even.size()] - even[(i + even.size() - 1) % even.size()]
		var dir := Vector2(f.x, f.y).normalized()
		out.append([Vector2(even[i].x, even[i].y), even[i].z, dir.orthogonal(), dir])
	_track = out
	return out


static func _curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var k := 0.5 * ((2.0 * b) + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)
	return Vector3(k.x, k.y, maxf(14.0, k.z))


## 레일을 받치는 기둥이 서는 조각인지
static func _post(i: int) -> bool:
	return i % 6 == 0


static func lay(s: Sector, rng: RandomNumberGenerator) -> void:
	var o := Vector2i(s.ox, s.oy)
	s.fill_rect(Rect2i(o + Vector2i(3, 3), Vector2i(58, 58)), ",")
	s._fence(Rect2i(o + FENCE.position, FENCE.size))
	for r: Rect2i in [Rect2i(3, 29, 50, 6), Rect2i(24, 24, 16, 16), Rect2i(28, 7, 8, 18), Rect2i(28, 39, 8, 3), Rect2i(18, 45, 18, 3), Rect2i(41, 11, 13, 8), Rect2i(36, 13, 6, 4)]:
		s.fill_rect(Rect2i(o + r.position, r.size), ".")
	Buildings.build(s, rng, Rect2i(o + Vector2i(8, 17), Vector2i(12, 9)), "restaurant", 1)
	Buildings.build(s, rng, Rect2i(o + Vector2i(8, 7), Vector2i(10, 8)), "kiosk", 1)
	Buildings.build(s, rng, Rect2i(o + Vector2i(48, 22), Vector2i(10, 6)), "garage", 1)
	# 놀이기구가 차지하는 칸
	for y in range(-4, 5):
		for x in range(-4, 5):
			var c := Vector2i(RING.floor()) + Vector2i(x, y)
			if (Vector2(c) + Vector2(0.5, 0.5)).distance_to(RING) < RING_R + 0.35:
				Traces.put(s, o + c, "ride")
	for x in range(-3, 4):
		for y in range(-1, 2):
			Traces.put(s, o + Vector2i(WHEEL.floor()) + Vector2i(x, y), "ride")
	for y in STATION.size.y:
		for x in STATION.size.x:
			Traces.put(s, o + STATION.position + Vector2i(x, y), "ride")
	var line := track()
	for i in line.size():
		var c := o + Vector2i((line[i][0] as Vector2).floor())
		if (line[i][1] < 58.0 or _post(i)) and s.has(c):
			Traces.put(s, c, "ride")
	for c: Vector2i in [Vector2i(5, 28), Vector2i(5, 35)]:
		s.set_tile(o + c, ".")
		Traces.put(s, o + c, "ride")
	for y in GATE:
		s.set_tile(o + Vector2i(4, y), ".")
	Traces.put(s, o + BOX, "fairbox")
	for c in LAMPS:
		Traces.put(s, o + c, "fairlamp")
	# 놀이 천막 줄. 인형이 걸린 채예요
	for i in 4:
		for x: int in [25, 37]:
			var at := o + Vector2i(x, 7 + i * 4)
			if Traces.put_big(s, at, "stall", 0) and rng.randf() < 0.5:
				Traces.pile(s, at + Vector2i(3 if x == 25 else -2, 1), [{"food": 1}, {"water": 1}, {"candle": 2}, {"battery": 1}][rng.randi_range(0, 3)], false)
	for i in 3:
		Traces.put_big(s, o + Vector2i(9 + i * 5, 37), "stall", 0)
	for i in NOTES.size():
		Traces.put(s, o + [Vector2i(51, 34), Vector2i(34, 38), Vector2i(8, 32)][i], "note", 0, {"text": NOTES[i]})
	for e: Array in [["stroller", 29, 26], ["stroller", 26, 33], ["stroller", 44, 18], ["trash", 23, 30], ["trash", 38, 38], ["trash", 30, 20], ["luggage", 12, 31], ["trolley", 20, 33], ["jersey", 7, 27], ["jersey", 7, 36], ["board", 34, 41]]:
		Traces.put(s, o + Vector2i(e[1], e[2]), e[0])
	for i in 5:
		Aftermath.body(s, rng, o + Vector2i(rng.randi_range(9, 50), rng.randi_range(29, 34)), "fallen")
	for r: Rect2i in [Rect2i(19, 7, 5, 9), Rect2i(41, 20, 6, 6), Rect2i(54, 8, 4, 12), Rect2i(41, 37, 16, 5), Rect2i(8, 40, 9, 3), Rect2i(14, 46, 38, 6)]:
		Places._trees(s, rng, Rect2i(o + r.position, r.size), 0.05)
	for i in 34:
		Traces.foe(s, o + Vector2i(rng.randi_range(12, 54), rng.randi_range(9, 41)))


# ---------------------------------------------------------------- 둘레 살피기

func _ready() -> void:
	add_to_group("funfairs")


func park(key: Vector2i) -> Dictionary:
	if not parks.has(key):
		parks[key] = {"on": false, "left": 0.0, "wait": -1.0, "spin": 0.0, "turn": 0.0, "train": float(top_of() - 9), "ridden": false, "stop": 0.0}
	return parks[key]


## 레일에서 제일 높은 조각
static func top_of() -> int:
	var line := track()
	var best := 0
	for i in line.size():
		if line[i][1] > line[best][1]:
			best = i
	return best


func _scan() -> void:
	_here.clear()
	near = false
	if world.test_map or world.plan == null or world.deep:
		return
	var at := world.cell_of(player.position)
	var mine := world.sector_key(at)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var key := mine + Vector2i(dx, dy)
			if world.plan.places.get(key, "") == "funfair" and world.is_loaded(key):
				_here.append(key)
				_dress(key)
	if _here.has(mine) and player.vehicle == null and not player.dead and player.level == 0 and world.floors.now == 0 \
			and player.position.distance_to(world.center_of(mine * Region.S + BOX)) < REACH:
		near = true
		near_key = mine


## 가끔 인형 탈을 쓴 채 변한 놈이 있어요. 두꺼워서 잘 안 쓰러져요
func _dress(key: Vector2i) -> void:
	for z: Zombie in main.zombies.get_children():
		if z.kind == "walker" and not z.has_meta("fair") and z.get_meta("nest", Vector2i(-1, -1)) == key:
			z.set_meta("fair", true)
			if randf() < 0.11 and Art.ready():
				var fur: Color = [Color("c88a4a"), Color("e8e2d4"), Color("d888a0"), Color("7f9fc8")][randi() % 4]
				z.health *= 1.7
				z.set_meta("mask", fur)
				z.set_meta("look", ["zombie", Art.tints(fur, fur.darkened(0.12), fur.darkened(0.05), fur.darkened(0.3), fur)])


func hint() -> String:
	return "E: 제어반" if near else ""


func touch() -> bool:
	if near and player.vehicle == null:
		main.open_ask(PanelAsk.new(self, near_key))
		return true
	return false


# ---------------------------------------------------------------- 전기

func turn_on(key: Vector2i) -> bool:
	var p := park(key)
	p["wait"] = -1.0
	if p["on"] or not (world.mains or p["left"] > 0.0):
		return false
	p["on"] = true
	Sfx.play("clack", world.center_of(key * Region.S + BOX), 4.0, 0.7)
	_call = 0.0
	return true


func turn_off(key: Vector2i) -> void:
	park(key)["on"] = false
	Sfx.play("clack", world.center_of(key * Region.S + BOX), 2.0, 0.6)


func pour(key: Vector2i) -> bool:
	if player.fuel <= 0:
		return false
	player.add_item("fuel", -1)
	park(key)["left"] += BURN
	return true


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		_scan()
	_call -= delta
	_pull_t -= delta
	for key: Vector2i in parks:
		var p: Dictionary = parks[key]
		if p["wait"] > 0.0:
			p["wait"] -= delta
			if p["wait"] <= 0.0:
				turn_on(key)
		if p["on"] and not world.mains:
			p["left"] = maxf(0.0, p["left"] - delta)
			if p["left"] <= 0.0:
				p["on"] = false
		p["spin"] = move_toward(p["spin"], 1.0 if p["on"] else 0.0, delta * (0.22 if p["on"] else 0.14))
		p["turn"] += delta * p["spin"]
		if p["spin"] > 0.0:
			_run_train(key, p, delta)
		if p["on"]:
			if _call <= 0.0:
				var at := _middle(key)
				world.make_noise(at, LOUD)
			if _pull_t <= 0.0:
				_pull(key)
	if _call <= 0.0:
		_call = 4.0
	if _pull_t <= 0.0:
		_pull_t = 3.0


## 소리가 나는 곳. 놀이기구를 번갈아 가며 몰려들어요
func _middle(key: Vector2i) -> Vector2:
	var at: Vector2 = [RING + Vector2(0, 5), WHEEL + Vector2(0, 3.5), Vector2(27, 46.5), RING + Vector2(5.5, 0)][randi() % 4]
	return (Vector2(key * Region.S) + at) * WorldMap.TILE


## 둘레 네 구역 안에 흩어져 있던 놈 하나를 이리로 옮겨요. 그 동네는 그만큼 비어요
func _pull(key: Vector2i) -> bool:
	if not main._nests.has(key) and not world.is_loaded(key):
		return false
	var active: bool = main._zactive.has(key)
	var n := 0
	if active:
		for z: Zombie in main.zombies.get_children():
			n += int(world.sector_key(world.cell_of(z.position)) == key)
	else:
		n = main._nests.get(key, []).size()
	if n >= CROWD:
		return false
	var day: int = main.cycle.day
	for i in 12:
		var from := key + Vector2i(randi_range(-4, 4), randi_range(-4, 4))
		if from == key or main._zactive.has(from) or from.x < 0 or from.y < 0 or from.x >= Region.SW or from.y >= Region.SH:
			continue
		var left: int = int(main._zpop[from][0]) if main._zpop.has(from) else main._sector_target(from)
		if left <= 0:
			continue
		main._zpop[from] = [left - 1, day]
		var o := key * Region.S
		# 정문으로 들어와요. 내 눈앞이면 이번에는 건너뛰어요
		var cell := o + Vector2i(randi_range(1, 7), GATE[randi() % GATE.size()]) if active else o + Vector2i(randi_range(20, 44), [randi_range(25, 27), randi_range(36, 39)][randi() % 2])
		if active and world.center_of(cell).distance_to(player.position) < main.view_reach():
			cell = o + Vector2i([1, 62][randi() % 2], randi_range(2, 62)) if player.position.x < world.center_of(o).x + 900.0 else cell
			if not world.walkable(cell, 0) or world.center_of(cell).distance_to(player.position) < main.view_reach():
				return false
		if active and not world.walkable(cell, 0):
			return false
		main.add_nest(key, cell, "walker")
		if active:
			main.zombies.get_child(-1).alert(_middle(key))
		return true
	return false


## 음악이 얼마나 크게 들리는지 (0~1)와 빠르기 (ambience.gd)
func music() -> Vector2:
	var best := Vector2(0.0, 1.0)
	for key: Vector2i in parks:
		var spin: float = parks[key]["spin"]
		if spin <= 0.02:
			continue
		var d := player.position.distance_to((Vector2(key * Region.S) + RING) * WorldMap.TILE)
		var k := clampf(1.0 - (d - 260.0) / (LOUD * 1.1), 0.0, 1.0)
		if k * k > best.x:
			best = Vector2(k * k * minf(1.0, spin * 2.0), 0.55 + 0.45 * spin)
	return best


## 켜져 있는 불빛들: [자리, 높이(픽셀), 색, 세기, 크기]. 가까운 것부터 (main.gd가 비춰요)
func lights() -> Array[Array]:
	var out: Array[Array] = []
	for key in _here:
		var p := park(key)
		var k: float = p["spin"]
		if k <= 0.02:
			continue
		var o := Vector2(key * Region.S)
		var t: float = Time.get_ticks_msec() / 1000.0
		for e: Array in [[RING, 70.0, 0, 2.6], [WHEEL, HUB, 2, 3.0], [WHEEL + Vector2(0, 2), 30.0, 1, 1.9], [Vector2(27, 46), 40.0, 3, 1.9], [Vector2(6.5, 32), 90.0, 0, 2.2], [Vector2(32, 14), 60.0, 1, 2.3], [Vector2(46, 52), 90.0, 2, 2.0]]:
			var i := int(e[2]) + int(t * 0.7)
			var col := BULBS[i % 4].lerp(BULBS[(i + 1) % 4], smoothstep(0.7, 1.0, fposmod(t * 0.7, 1.0)))
			out.append([(o + e[0]) * WorldMap.TILE, e[1], col, k * world.darkness * (0.55 + 0.25 * absf(sin(t * 3.0 + i))), e[3]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(player.position) < b[0].distance_squared_to(player.position))
	return out


# ---------------------------------------------------------------- 롤러코스터

const CAR_GAP := 3.2             # 조각
const LEAVE := 8                 # 타는 곳에 서는 첫 차의 조각 (PATH[1] 근처)

func _run_train(key: Vector2i, p: Dictionary, delta: float) -> void:
	if p["stop"] > 0.0:
		p["stop"] -= delta
		return
	var line := track()
	var top := top_of()
	var n := line.size()
	var i := int(p["train"]) % n
	var z: float = line[i][1]
	var speed := 2.4                     # 끌어 올리는 사슬
	if i > top or i < 14:
		speed = clampf(sqrt(maxf(0.0, 0.44 * (288.0 - z))), 2.4, 12.0)
	if i > n - 24 or i < 26:
		speed = minf(speed, 3.0)
	var was: float = p["train"]
	p["train"] = fposmod(was + speed * 2.0 * delta * p["spin"], float(n))
	var stop := float(station_stop())
	if was < stop and p["train"] >= stop:
		p["stop"] = 7.0
		if not p["ridden"]:
			_let_off(key, p)


## 첫 차가 멈추는 조각
static func station_stop() -> int:
	var line := track()
	for i in line.size():
		if line[i][0].x >= 32.0 and line[i][0].y < 44.0:
			return i
	return 20


## 안전바가 풀렸어요. 꼭대기에 묶여 있던 이들이 내려요
func _let_off(key: Vector2i, p: Dictionary) -> void:
	p["ridden"] = true
	var o := key * Region.S
	if not main._zactive.has(key):
		return
	Sfx.play("clack", world.center_of(o + Vector2i(28, 45)), 3.0)
	for i in 8:
		var c := o + Vector2i(24 + i, 45)
		if world.walkable(c, 0):
			var z: Zombie = main.make_zombie_at(world.center_of(c))
			z.set_meta("nest", key)
			z.alert(player.position if player.position.distance_to(z.position) < 500.0 else _middle(key))


# ---------------------------------------------------------------- 그리기 (iso_view.gd가 뒤에서 앞으로 세워 그려요)

## 화면에 보일 조각들을 줄에 끼워요
func line_up(v: IsoView, out: Array[Dictionary]) -> void:
	for key in _here:
		var p := park(key)
		var o := Vector2(key * Region.S)
		var see := v._view.grow(90.0)
		var c := o + WHEEL
		if see.grow_individual(230, 0, 230, 480).has_point(v._iso_t(c.x, c.y)):
			var bits := _wheel_bits(o, p)
			for x: int in bits:
				out.append({"depth": x + 0.5 + c.y, "node": self, "bit": _draw_bits.bind(v, bits[x], _dim(v, c, 3))})
		c = o + RING
		if see.grow_individual(160, 100, 160, 170).has_point(v._iso_t(c.x, c.y)):
			out.append({"depth": c.x + c.y + 0.8, "node": self, "bit": _draw_ring.bind(v, c, p, _dim(v, c, 4))})
		c = o + Vector2(4.6, 35.0)
		if see.grow_individual(280, 200, 280, 200).has_point(v._iso_t(c.x, c.y)):
			out.append({"depth": c.x + c.y + 1.0, "node": self, "bit": _draw_gate.bind(v, o, p)})
		var line := track()
		if _rows.is_empty():
			for i in line.size():
				var d := floori(line[i][0].x + line[i][0].y)
				if not _rows.has(d):
					_rows[d] = PackedInt32Array()
				_rows[d].append(i)
		for d: int in _rows:
			var show := false
			for i: int in _rows[d]:
				var at: Vector2 = o + line[i][0]
				if see.grow_individual(0, 0, 0, 300).has_point(v._iso_t(at.x, at.y)):
					show = true
					break
			if show:
				out.append({"depth": o.x + o.y + d + 0.7, "node": self, "bit": _draw_rails.bind(v, o, _rows[d])})
		c = o + Vector2(STATION.get_center())
		if see.grow(240).has_point(v._iso_t(c.x, c.y)):
			out.append({"depth": o.x + o.y + STATION.end.x + STATION.end.y - 7.0, "node": self, "bit": _draw_station.bind(v, o)})
		for k in 4:
			var at := fposmod(p["train"] - k * CAR_GAP, float(line.size()))
			var i := int(at)
			var q: Vector2 = o + (line[i][0] as Vector2).lerp(line[(i + 1) % line.size()][0], at - i)
			if see.grow_individual(0, 0, 0, 300).has_point(v._iso_t(q.x, q.y)):
				out.append({"depth": q.x + q.y + 1.3, "node": self, "bit": _draw_car.bind(v, o, at, k, not p["ridden"])})
		for e in STRINGS:
			var a := o + Vector2(LAMPS[e.x]) + Vector2(0.5, 0.5)
			var b := o + Vector2(LAMPS[e.y]) + Vector2(0.5, 0.5)
			if see.grow_individual(120, 0, 120, 120).has_point(v._iso_t((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)):
				out.append({"depth": maxf(a.x + a.y, b.x + b.y) + 0.2, "node": self, "bit": _draw_string.bind(v, a, b, p, e.x)})


## 시야 밖이면 어둡게 (둘레 네 칸 가운데 하나라도 보이면 밝게)
func _dim(v: IsoView, c: Vector2, r: int) -> float:
	if v._see_all():
		return 1.0
	for d: Vector2i in WorldMap.DIRS:
		if v.sight.cell_seen(Vector2i(c.floor()) + d * (r + 1)):
			return 1.0
	return 0.62


static func _p(v: IsoView, x: float, y: float, z: float) -> Vector2:
	return v._iso_t(x, y) - Vector2(0, z)


## 밑변이 네 점인 덩어리. lo, hi = 점마다 아래와 위의 높이. 보이는 옆면 둘과 윗면을 그려요
static func hull(v: IsoView, at: Array[Vector2], lo: Array, hi: Array, col: Color) -> void:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 4:
		var q := v._iso_t(at[i].x, at[i].y)
		a.append(q - Vector2(0, lo[i]))
		b.append(q - Vector2(0, hi[i]))
	var mid := (v._iso_t(at[0].x, at[0].y) + v._iso_t(at[2].x, at[2].y)) * 0.5
	for i in 4:
		var j := (i + 1) % 4
		var out := (v._iso_t(at[i].x, at[i].y) + v._iso_t(at[j].x, at[j].y)) * 0.5 - mid
		if out.y <= 0.01:
			continue
		var c := col.darkened(0.16 + 0.16 * clampf(out.normalized().x * 0.5 + 0.5, 0.0, 1.0))
		v._m.poly_c(PackedVector2Array([b[i], b[j], a[j], a[i]]), PackedColorArray([c, c, c.darkened(0.18), c.darkened(0.18)]))
	v._m.poly_c(b, PackedColorArray([col.lightened(0.1), col, col.darkened(0.05), col]))


static func box(v: IsoView, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, col: Color) -> void:
	hull(v, [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], [z0, z0, z0, z0], [z1, z1, z1, z1], col)


## 전구 하나. 켜져 있으면 번쩍여요
func _bulb(v: IsoView, at: Vector2, i: int, spin: float, r := 2.2) -> void:
	if spin <= 0.05:
		v._m.circle(at, r * 0.8, Color("8b8577"))
		return
	var lit := posmod(i - int(v._time * 5.0), 3) != 0
	var col := BULBS[posmod(i, 4)]
	if lit:
		v._m.circle(at, r * 2.6, Color(col, 0.2 * spin))
	v._m.circle(at, r, Color("8b8577").lerp(col.lightened(0.45), spin) if lit else col.darkened(0.45))


## 대관람차를 세로로 잘라 담아요: 칸 x → [종류, ...] 목록. 뒤에서 앞 순서
func _wheel_bits(o: Vector2, p: Dictionary) -> Dictionary:
	var c := o + WHEEL
	var turn: float = p["turn"] * 0.16 + 0.12
	var out := {}
	var add := func(x: float, bit: Array) -> void:
		var i := floori(x)
		if not out.has(i):
			out[i] = []
		out[i].append(bit)
	var spot := func(ang: float, r: float) -> Vector2: return Vector2(c.x + cos(ang) * r, HUB + sin(ang) * r * UP)
	for side: float in [-0.5, 0.5]:
		if side < 0.0:
			_legs(add, c, -1.15)
		var tone := Color("c9ced2") if side > 0.0 else Color("8f979d")
		for i in 48:
			var a := turn + TAU * i / 48.0
			var b := turn + TAU * (i + 1) / 48.0
			for r: float in [WHEEL_R, WHEEL_R - 0.55]:
				var q: Vector2 = spot.call(a, r)
				add.call(q.x, ["l", q, spot.call(b, r), c.y + side, tone, 3.4 if r == WHEEL_R else 2.0])
			var q2: Vector2 = spot.call(a, WHEEL_R)
			add.call(q2.x, ["l", q2, spot.call(b, WHEEL_R - 0.55), c.y + side, tone.darkened(0.1), 1.4])
			if side > 0.0 and i % 2 == 0:
				add.call(q2.x, ["b", q2, c.y + side, i / 2, p["spin"]])
		for i in 12:
			var a := turn + TAU * i / 12.0
			for k in 5:
				var q: Vector2 = spot.call(a, WHEEL_R * k / 5.0)
				add.call((q.x + spot.call(a, WHEEL_R * (k + 1) / 5.0).x) * 0.5, ["l", q, spot.call(a, WHEEL_R * (k + 1) / 5.0), c.y + side, tone.darkened(0.12), 1.8])
				if side > 0.0 and k > 0:
					add.call(q.x, ["b", q, c.y + side, k + i, p["spin"]])
		if side < 0.0:
			for i in 12:
				var q: Vector2 = spot.call(turn + TAU * i / 12.0, WHEEL_R)
				add.call(q.x, ["g", q, c.y, i])
	_legs(add, c, 1.15)
	return out


func _legs(add: Callable, c: Vector2, side: float) -> void:
	for foot: float in [-2.9, 2.9]:
		for k in 6:
			var a := Vector2(lerpf(c.x + foot, c.x, k / 6.0 - 0.012), HUB * (k / 6.0 - 0.012))      # 이음매가 안 보이게 조금 겹쳐요
			var b := Vector2(lerpf(c.x + foot, c.x, (k + 1) / 6.0), HUB * (k + 1) / 6.0)
			add.call((a.x + b.x) * 0.5, ["l", a, b, c.y + signf(side) * 0.8, Color("dfe3e6") if side > 0.0 else Color("a3abb1"), 8.0])
	if side > 0.0:
		add.call(c.x, ["h", Vector2(c.x, HUB), c.y + 0.7])


func _draw_bits(v: IsoView, bits: Array, dim: float) -> void:
	var from := v._m.cols.size()
	for b: Array in bits:
		match b[0]:
			"l": v._m.line(_p(v, b[1].x, b[3], b[1].y), _p(v, b[2].x, b[3], b[2].y), b[4], b[5])
			"b": _bulb(v, _p(v, b[1].x, b[2], b[1].y), b[3], b[4], 2.0)
			"h":
				v._m.circle(_p(v, b[1].x, b[2], b[1].y), 15.0, Color("b13f35"))
				v._m.circle(_p(v, b[1].x, b[2], b[1].y), 8.0, Color("eec25a"))
			"g":
				var col := TINTS[int(b[3]) % TINTS.size()].lerp(Color("8f8a80"), 0.15)
				var x: float = b[1].x
				var z: float = b[1].y
				v._m.line(_p(v, x, b[2], z), _p(v, x, b[2], z - 14.0), Color("70777c"), 3.0)
				box(v, x - 0.42, b[2] - 0.42, x + 0.42, b[2] + 0.42, z - 52.0, z - 34.0, col)
				box(v, x - 0.38, b[2] - 0.38, x + 0.38, b[2] + 0.38, z - 34.0, z - 18.0, Color("33434d"))
				if int(b[3]) % 5 == 2:
					v._m.circle(_p(v, x + 0.1, b[2] + 0.38, z - 29.0), 4.2, Color("161a1c"))      # 유리에 기댄 머리
				box(v, x - 0.48, b[2] - 0.48, x + 0.48, b[2] + 0.48, z - 18.0, z - 12.0, col.lightened(0.12))
	v._dim_from(from, dim)


# ---------------------------------------------------------------- 회전목마

static func _circle(v: IsoView, c: Vector2, r: float, z: float, n := 40, from := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(_p(v, c.x + cos(from + TAU * i / n) * r, c.y + sin(from + TAU * i / n) * r, z))
	return out


## 둥근 띠의 앞쪽 절반
static func _band(v: IsoView, c: Vector2, r: float, z0: float, z1: float, a: Color, b: Color, n := 40, from := 0.0) -> void:
	var lo := _circle(v, c, r, z0, n, from)
	var hi := _circle(v, c, r, z1, n, from)
	var mid := v._iso_t(c.x, c.y).y
	for i in n:
		var j := (i + 1) % n
		if (lo[i].y + lo[j].y) * 0.5 + z0 < mid:
			continue
		var side := clampf(((lo[i].x + lo[j].x) * 0.5 - v._iso_t(c.x, c.y).x) / (r * 45.0) * 0.5 + 0.5, 0.0, 1.0)
		var col := (a if i % 2 == 0 else b).darkened(0.06 + 0.3 * side)
		v._m.poly(PackedVector2Array([hi[i], hi[j], lo[j], lo[i]]), col)


func _draw_ring(v: IsoView, c: Vector2, p: Dictionary, dim: float) -> void:
	var from := v._m.cols.size()
	var turn: float = p["turn"] * 0.55
	var at := v._iso_t(c.x, c.y)
	v._m.poly(v._ellipse(at + Vector2(6, 4), RING_R * 49.0, RING_R * 24.5), Color(0, 0, 0, 0.3))
	_band(v, c, RING_R, 0.0, 14.0, Color("b5483d"), Color("e6dcc4"))
	v._m.poly(_circle(v, c, RING_R, 14.0), Color("a98a5e"))
	v._m.poly(_circle(v, c, RING_R * 0.93, 14.0), Color("8d7049"))
	for i in 20:
		var a := turn + TAU * i / 20.0
		v._m.line(_p(v, c.x + cos(a) * 1.0, c.y + sin(a) * 1.0, 14.0), _p(v, c.x + cos(a) * RING_R * 0.92, c.y + sin(a) * RING_R * 0.92, 14.0), Color(0, 0, 0, 0.16), 1.4)
	var mid := func() -> void:
		_band(v, c, 0.95, 14.0, 112.0, Color("d8b45c"), Color("c4d8d6"), 16, turn)
	var horses: Array = []
	for i in 10:
		var a := turn + TAU * i / 10.0
		var r := 2.45 if i % 2 == 0 else 1.75
		horses.append([sin(a) * r + cos(a) * r, a, r, i])
	horses.sort_custom(func(q: Array, w: Array) -> bool: return q[0] < w[0])
	var done := false
	for h: Array in horses:
		if h[0] > 0.0 and not done:
			done = true
			mid.call()
		var x: float = c.x + cos(h[1]) * h[2]
		var y: float = c.y + sin(h[1]) * h[2]
		var z := 27.0 + sin(p["turn"] * 1.7 + h[3] * 2.1) * 8.0
		v._m.line(_p(v, x, y, 14.0), _p(v, x, y, 112.0), Color("d9b85e"), 2.6)
		if Art.ready() and Art.beasts != null:
			var f := Art.beast("horse", Vector2.from_angle(h[1] + PI * 0.5), "idle", 0.0, 0.0, float(h[3]))
			var coat: Array = [[Color("ece6d8"), Color("c9a24a")], [Color("d9b0a8"), Color("8a4038")], [Color("a9c4cc"), Color("3f6470")], [Color("4c4744"), Color("d9b85e")]][int(h[3]) % 4]
			for lay: Array in Art.layers("horse", f[0], f[1]):
				v._m.sprite(lay[1], _p(v, x, y, z - 14.0), coat[lay[0]] if int(lay[0]) < 2 else Color.WHITE, 0.62)
		v._m.line(_p(v, x, y, z + 26.0), _p(v, x, y, 112.0), Color("e6cb7c"), 2.6)
	if not done:
		mid.call()
	# 지붕: 붉은 줄과 흰 줄이 번갈아 돌아요
	var fade := 1.0
	var me := v._iso(player.position)
	if player.position.x / 48.0 + player.position.y / 48.0 < c.x + c.y and absf(me.x - at.x) < 170.0 and me.y > at.y - 190.0 and me.y < at.y + 20.0:
		fade = 0.35
	var up := v._m.cols.size()
	var rim := _circle(v, c, RING_R + 0.2, 112.0, 24, turn)
	var tip := _p(v, c.x, c.y, 164.0)
	var order := range(24)
	order.sort_custom(func(i: int, j: int) -> bool: return rim[i].y + rim[(i + 1) % 24].y < rim[j].y + rim[(j + 1) % 24].y)
	for i: int in order:
		var col := Color("c5473c") if i % 2 == 0 else Color("ece3cd")
		var side := clampf(((rim[i].x + rim[(i + 1) % 24].x) * 0.5 - at.x) / 160.0 * 0.5 + 0.5, 0.0, 1.0)
		col = col.darkened(0.02 + 0.24 * side)
		v._m.poly_c(PackedVector2Array([tip, rim[i], rim[(i + 1) % 24]]), PackedColorArray([col.lightened(0.08), col, col]))
	_band(v, c, RING_R + 0.2, 98.0, 113.0, Color("d8a93f"), Color("b5483d"), 24, turn)
	for i in 24:
		if rim[i].y > at.y - 112.0 - 8.0:
			_bulb(v, rim[i] + Vector2(0, 7), i, p["spin"])
	v._m.circle(tip, 5.0, Color("e6c25e"))
	v._m.line(tip, tip - Vector2(0, 20), Color("d9b85e"), 2.0)
	v._m.poly(PackedVector2Array([tip - Vector2(0, 20), tip + Vector2(15, -15), tip - Vector2(0, 10)]), Color("c5473c"))
	if fade < 1.0:
		for i in range(up, v._m.cols.size()):
			v._m.cols[i].a *= fade
	v._dim_from(from, dim)


# ---------------------------------------------------------------- 롤러코스터와 정문

func _draw_rails(v: IsoView, o: Vector2, list: PackedInt32Array) -> void:
	var line := track()
	var n := line.size()
	for i in list:
		var a: Array = line[i]
		var b: Array = line[(i + 1) % n]
		var p: Vector2 = o + a[0]
		var q: Vector2 = o + b[0]
		var seen := v._see_all() or v.sight.cell_seen(Vector2i(p.floor()))
		var from := v._m.cols.size()
		if _post(i):
			# 기둥: 높을수록 다리가 벌어져요
			for side: float in [-1.0, 1.0]:
				var foot: Vector2 = p + a[2] * side * (0.35 + a[1] * 0.0035)
				v._m.line(_p(v, foot.x, foot.y, 0.0), _p(v, p.x + a[2].x * side * 0.3, p.y + a[2].y * side * 0.3, a[1] - 5.0), Color("d8dad6") if side > 0.0 else Color("b4b8b6"), 4.6)
			if a[1] > 70.0:
				var w: Vector2 = a[2] * (0.35 + a[1] * 0.0018)
				v._m.line(_p(v, p.x - w.x, p.y - w.y, a[1] * 0.45), _p(v, p.x + w.x, p.y + w.y, a[1] * 0.45), Color("b4b8b6"), 2.6)
		v._m.line(_p(v, p.x, p.y, a[1] - 7.0), _p(v, q.x, q.y, b[1] - 7.0), Color("8c2f2a"), 6.0)
		v._m.line(_p(v, p.x - a[2].x * 0.34, p.y - a[2].y * 0.34, a[1]), _p(v, p.x + a[2].x * 0.34, p.y + a[2].y * 0.34, a[1]), Color("7d8488"), 2.6)
		for side: float in [-0.34, 0.34]:
			v._m.line(_p(v, p.x + a[2].x * side, p.y + a[2].y * side, a[1] + 1.0), _p(v, q.x + b[2].x * side, q.y + b[2].y * side, b[1] + 1.0), Color("d2513f") if side > 0.0 else Color("b8443a"), 3.2)
		if not seen:
			v._dim_from(from, 0.62)


func _draw_station(v: IsoView, o: Vector2) -> void:
	var r := Rect2(o + Vector2(STATION.position), Vector2(STATION.size))
	box(v, r.position.x, r.position.y, r.end.x, r.end.y, 0.0, 16.0, Color("9c9890"))
	for i in 5:
		var x := r.position.x + 0.8 + i * 3.0
		box(v, x, r.position.y + 0.78, x + 0.1, r.position.y + 0.88, 16.0, 40.0, Color("d9b85e"))
		if i < 4:
			v._m.line(_p(v, x, r.position.y + 0.83, 38.0), _p(v, x + 3.0, r.position.y + 0.83, 38.0), Color("d9b85e"), 2.4)


func _draw_car(v: IsoView, o: Vector2, at: float, k: int, full: bool) -> void:
	var line := track()
	var n := line.size()
	var i := int(at)
	var a: Array = line[i]
	var b: Array = line[(i + 1) % n]
	var t := at - i
	var c: Vector2 = o + (a[0] as Vector2).lerp(b[0], t)
	var z := lerpf(a[1], b[1], t) + 5.0
	var f: Vector2 = (a[3] as Vector2).lerp(b[3], t).normalized()
	var r := f.orthogonal()
	var slope: float = (line[(i + 2) % n][1] - line[(i + n - 1) % n][1]) / 1.5
	var col: Color = [Color("e2b13a"), Color("2f6ea8"), Color("2f6ea8"), Color("2f6ea8")][k]
	var part := func(f0: float, f1: float, s0: float, s1: float, z0: float, z1: float, tone: Color) -> void:
		hull(v, [c + f * f0 + r * s0, c + f * f1 + r * s0, c + f * f1 + r * s1, c + f * f0 + r * s1] as Array[Vector2],
			[z + slope * f0 + z0, z + slope * f1 + z0, z + slope * f1 + z0, z + slope * f0 + z0], [z + slope * f0 + z1, z + slope * f1 + z1, z + slope * f1 + z1, z + slope * f0 + z1], tone)
	part.call(-0.72, 0.72, -0.4, 0.4, 0.0, 9.0, col.darkened(0.25))
	var south := f.x + f.y > 0.0
	for g: float in ([-0.3, 0.38] if south else [0.38, -0.3]):
		var back := func() -> void: part.call(g - 0.3, g - 0.18, -0.36, 0.36, 9.0, 36.0, Color("26292c"))
		if south:
			back.call()
		if full and Art.ready():
			for s: float in ([-0.18, 0.18] if r.x + r.y > 0.0 else [0.18, -0.18]):
				var id := k * 4 + int(g > 0.0) * 2 + int(s > 0.0)
				var q := c + f * (g - 0.04) + r * s
				var who := IsoView._zombie_tint("walker", id * 7 + 3)
				v._person_art([["zombie", "zombie2"][id % 2]], who[1], q * 48.0, (z + slope * g + 1.0) / WorldMap.LOW_H, f, 0.0, false, false, "sit", 0.0, 0.0, 1.0, 0.8)
		if not south:
			back.call()
	for s: float in ([-0.4, 0.34] if r.x + r.y > 0.0 else [0.34, -0.4]):
		part.call(-0.72, 0.72, s, s + 0.06, 9.0, 22.0, col)
	part.call(0.62, 0.8, -0.38, 0.38, 2.0, 24.0, col.lightened(0.08))


func _draw_gate(v: IsoView, o: Vector2, p: Dictionary) -> void:
	for y: float in [28.0, 35.0]:
		box(v, o.x + 5.1, o.y + y + 0.1, o.x + 5.9, o.y + y + 0.9, 0.0, 128.0, Color("3f7fae") if y < 30.0 else Color("3a76a3"))
		box(v, o.x + 5.0, o.y + y, o.x + 6.0, o.y + y + 1.0, 128.0, 136.0, Color("e6c25e"))
	box(v, o.x + 5.3, o.y + 28.0, o.x + 5.7, o.y + 36.0, 136.0, 176.0, Color("c5473c"))
	# 길에서 들어오며 보는 쪽은 뒷면이라, 안쪽에서 보이는 면에 전구와 달과 별이 있어요
	var x := o.x + 5.72
	for i in 17:
		for z: float in [140.0, 172.0]:
			_bulb(v, _p(v, x, o.y + 28.2 + i * 0.475, z), i + int(z), p["spin"], 2.0)
	var moon := _p(v, x, o.y + 32.0, 156.0)
	v._m.circle(moon, 11.0, Color("f0d27a"))
	v._m.circle(moon + Vector2(4.5, -2.5), 9.0, Color("a93d34"))
	for y: float in [29.4, 30.5, 33.5, 34.6]:
		var c := _p(v, x, o.y + y, 156.0)
		var star := PackedVector2Array()
		for i in 10:
			star.append(c + Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * (7.5 if i % 2 == 0 else 3.2))
		for i in 10:
			v._m.poly(PackedVector2Array([c, star[i], star[(i + 1) % 10]]), Color("f4e3b0"))


## 등 사이에 늘어진 줄과 삼각 깃발
func _draw_string(v: IsoView, a: Vector2, b: Vector2, p: Dictionary, salt: int) -> void:
	var from := _p(v, a.x, a.y, 88.0)
	var to := _p(v, b.x, b.y, 88.0)
	var n := 12
	var last := from
	for i in range(1, n + 1):
		var t := float(i) / n
		var q := from.lerp(to, t) + Vector2(sin(v._time * 1.3 + i + salt) * 1.2, sin(t * PI) * 17.0)
		v._m.line(last, q, Color("4b4640"), 1.3)
		if i < n:
			if i % 3 == 0:
				_bulb(v, q + Vector2(0, 3), i + salt, p["spin"], 1.9)
			elif (salt + i) % 7 != 0:
				var col := TINTS[(i + salt) % TINTS.size()].lerp(Color("9a948a"), 0.25)
				v._m.poly(PackedVector2Array([q - Vector2(5, 0), q + Vector2(5, 0), q + Vector2(sin(v._time * 2.0 + i) * 1.5, 11)]), col)
		last = q


# 칸에 놓인 것들 (iso_view.gd의 _draw_thing)

static func draw_lamp(v: IsoView, cell: Vector2i, alpha: float) -> void:
	var x := cell.x + 0.5
	var y := cell.y + 0.5
	v._m.poly(v._ellipse(v._iso_t(x, y), 10.0, 5.0), Color(0, 0, 0, 0.28 * alpha))
	box(v, x - 0.16, y - 0.16, x + 0.16, y + 0.16, 0.0, 9.0, Color(Color("2f4a45"), alpha))
	v._m.line(_p(v, x, y, 8.0), _p(v, x, y, 88.0), Color(Color("35544e"), alpha), 4.0)
	v._m.circle(_p(v, x, y, 95.0), 8.0, Color(Color("ddd8c6"), alpha))
	v._m.circle(_p(v, x, y, 95.0) - Vector2(2, 2), 4.5, Color(Color("f3efe2"), alpha))


## 놀이 천막 두 칸 네모. cell = 오른쪽 아래 칸
static func draw_stall(v: IsoView, cell: Vector2i, alpha: float) -> void:
	var x := float(cell.x - 1)
	var y := float(cell.y - 1)
	var col := Color(TINTS[posmod(cell.x / 3 + cell.y / 4, TINTS.size())].lerp(Color("8f8a80"), 0.12), alpha)
	var wood := Color(Color("a98a5e"), alpha)
	v._m.poly(PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 2.15, y), v._iso_t(x + 2.15, y + 2.15), v._iso_t(x, y + 2.15)]), Color(0, 0, 0, 0.22 * alpha))
	box(v, x + 0.1, y + 0.1, x + 1.9, y + 0.2, 0.0, 74.0, Color(col.darkened(0.35), alpha))
	box(v, x + 0.1, y + 0.1, x + 0.2, y + 1.9, 0.0, 74.0, Color(col.darkened(0.42), alpha))
	# 뒷벽에 걸린 인형들
	for i in 8:
		if (cell.x * 3 + cell.y + i) % 4 == 3:
			continue
		var fur := Color(TINTS[(i * 5 + cell.y) % TINTS.size()].lerp(Color("e8e0d0"), 0.45), alpha)
		var at := _p(v, x + 0.35 + (i % 4) * 0.42, y + 0.24, 46.0 + 17.0 * (i / 4))
		v._m.circle(at + Vector2(0, 5), 5.0, fur.darkened(0.12))
		v._m.circle(at, 4.0, fur)
		v._m.circle(at + Vector2(-3, -3), 1.7, fur)
		v._m.circle(at + Vector2(3, -3), 1.7, fur)
	box(v, x + 0.1, y + 1.55, x + 1.9, y + 1.9, 0.0, 30.0, wood)
	box(v, x + 1.55, y + 0.1, x + 1.9, y + 1.55, 0.0, 30.0, wood)
	for i in 3:
		v._m.circle(_p(v, x + 0.5 + i * 0.4, y + 1.7, 34.0), 3.4, Color(Color("d9d2c0"), alpha))
	box(v, x + 1.8, y + 1.8, x + 1.9, y + 1.9, 30.0, 74.0, wood)
	box(v, x + 1.8, y + 0.1, x + 1.9, y + 0.2, 30.0, 74.0, wood)
	box(v, x + 0.1, y + 1.8, x + 0.2, y + 1.9, 30.0, 74.0, wood)
	# 줄무늬 지붕
	var tip := _p(v, x + 1.0, y + 1.0, 112.0)
	var ring := [Vector2(x - 0.15, y - 0.15), Vector2(x + 2.15, y - 0.15), Vector2(x + 2.15, y + 2.15), Vector2(x - 0.15, y + 2.15)]
	var white := Color(Color("ece4d0"), alpha)
	for side: int in [0, 3, 1, 2]:
		var a: Vector2 = ring[side]
		var b: Vector2 = ring[(side + 1) % 4]
		for i in 6:
			var c := (col if i % 2 == 0 else white).darkened([0.0, 0.2, 0.08, 0.02][side])
			var p := a.lerp(b, i / 6.0)
			var q := a.lerp(b, (i + 1) / 6.0)
			v._m.poly(PackedVector2Array([tip, _p(v, p.x, p.y, 74.0), _p(v, q.x, q.y, 74.0)]), c)
			if side in [1, 2]:
				v._m.poly(PackedVector2Array([_p(v, p.x, p.y, 74.0), _p(v, q.x, q.y, 74.0), _p(v, (p.x + q.x) * 0.5, (p.y + q.y) * 0.5, 62.0)]), c.darkened(0.1))


static func draw_panel(v: IsoView, cell: Vector2i, alpha: float) -> void:
	var x := float(cell.x)
	var y := float(cell.y)
	box(v, x + 0.12, y + 0.3, x + 0.88, y + 0.74, 0.0, 52.0, Color(Color("5f7a6d"), alpha))
	v._m.poly(PackedVector2Array([_p(v, x + 0.2, y + 0.75, 46.0), _p(v, x + 0.8, y + 0.75, 46.0), _p(v, x + 0.8, y + 0.75, 24.0), _p(v, x + 0.2, y + 0.75, 24.0)]), Color(Color("2b3431"), alpha))
	for i in 3:
		v._m.circle(_p(v, x + 0.32 + i * 0.18, y + 0.76, 38.0), 2.2, Color([Color("d9483b"), Color("e9b43c"), Color("4aa36a")][i], alpha))
	v._m.line(_p(v, x + 0.5, y + 0.76, 26.0), _p(v, x + 0.5, y + 0.76, 33.0), Color(Color("c9ced2"), alpha), 3.0)


## 인형 탈의 머리. at = 정수리께, look = 보는 방향
static func draw_mask(v: IsoView, at: Vector2, look: Vector2, fur: Color, alpha: float) -> void:
	var d := Vector2(look.x - look.y, (look.x + look.y) * 0.5).normalized()
	var dark := Color(fur.darkened(0.22), alpha)
	for s: float in [-1.0, 1.0]:
		v._m.circle(at + Vector2(9.0 * s - d.x * 2.0, -10.0), 5.0, dark)
	v._m.circle(at + Vector2(0, 1), 12.6, dark)
	v._m.circle(at + Vector2(-1, -0.5), 11.4, Color(fur, alpha))
	if d.y > -0.3:
		var m := at + Vector2(d.x * 6.0, 3.0)
		v._m.circle(m, 5.2, Color(fur.lightened(0.35), alpha))
		v._m.circle(m + Vector2(d.x, -2.0), 1.9, Color(0.12, 0.1, 0.1, alpha))
		for s: float in [-1.0, 1.0]:
			v._m.circle(at + Vector2(d.x * 5.0 + 4.6 * s, -3.5), 1.9, Color(0.1, 0.09, 0.09, alpha))
		v._m.poly(PackedVector2Array([m + Vector2(-3, 3), m + Vector2(4, 2), m + Vector2(3, 9), m + Vector2(0, 7), m + Vector2(-2, 11)]), Color(0.36, 0.07, 0.06, 0.85 * alpha))


# ---------------------------------------------------------------- 제어반

class PanelAsk extends Ask:
	var fair: Funfair
	var key: Vector2i

	func _init(f: Funfair, k: Vector2i) -> void:
		fair = f
		key = k

	func _acts() -> Array:
		var p := fair.park(key)
		var out: Array = []
		var mains: bool = fair.world.mains
		if p["on"]:
			out.append(["전원을 내린다", func() -> String:
				done = true
				fair.turn_off(key)
				return "음악이 늘어지다가 멎는다", ""])
		elif mains or p["left"] > 0.0:
			out.append(["전원을 올린다", func() -> String:
				done = true
				fair.turn_on(key)
				return "전구가 하나씩 들어오고 음악이 살아난다", "음악이 멀리까지 들린다"])
			if p["wait"] <= 0.0:
				out.append(["시계 스위치를 돌린다", func() -> String:
					done = true
					p["wait"] = LATE
					Sfx.play("clack", fair.player.position, -4.0, 1.4)
					return "스위치가 째깍거리기 시작했다", "한 시간 뒤에 저절로 켜진다"])
			else:
				out.append(["시계 스위치를 되돌린다", func() -> String:
					p["wait"] = -1.0
					return "째깍거리는 소리가 멎었다", ""])
		if not mains and fair.player.fuel > 0:
			out.append(["발전기에 연료를 붓는다", func() -> String:
				fair.pour(key)
				Sfx.play("pickup")
				return "연료 한 통을 부었다", "한 통이면 한 시간쯤 돈다"])
		return out

	func text() -> String:
		var p := fair.park(key)
		var lines: Array[String] = ["놀이공원 제어반", ""]
		if p["on"]:
			lines.append("바늘이 떨리고 발밑이 웅웅거린다.")
		elif fair.world.mains:
			lines.append("아직 도시의 전기가 들어온다. 손잡이만 올리면 된다.")
		elif p["left"] > 0.0:
			lines.append("비상 발전기에 연료가 차 있다.")
		else:
			lines.append("전기가 끊겼다. 비상 발전기의 연료통은 비어 있다.")
		if p["wait"] > 0.0:
			lines.append("시계 스위치가 째깍거린다.")
		lines.append_array(Ask.list(_acts()))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := _acts()
		return acts[n - 1][1].call() if n >= 1 and n <= acts.size() else ""

	func alive() -> bool:
		return fair.near and fair.near_key == key


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"parks": parks.keys().map(func(k: Vector2i) -> Array:
		var p: Dictionary = parks[k]
		return [k.x, k.y, p["on"], p["left"], p["wait"], p["train"], p["ridden"]])}


func from_save(d: Dictionary) -> void:
	parks.clear()
	for e: Array in d.get("parks", []):
		var p := park(Vector2i(int(e[0]), int(e[1])))
		p["on"] = bool(e[2])
		p["left"] = float(e[3])
		p["wait"] = float(e[4])
		p["train"] = float(e[5])
		p["ridden"] = bool(e[6])
		p["spin"] = 1.0 if p["on"] else 0.0
