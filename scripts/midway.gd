class_name Midway
extends Node
## 꿈나라 랜드의 전기. 정문의 중앙 제어반을 올리면 성과 테마 구역들이 차례로 깨어나요 (놀이기구는 rides.gd가 그려요)
##   중앙 제어반   정문 광장. 도시 전기가 살아 있으면 그냥, 아니면 연료로 돌아요. 켠 구역이 많을수록 연료를 빨리 먹어요
##   구역 차단기   테마 구역의 대표 놀이기구 앞. 그 구역만 끄고 켜요
##   미끼          불과 음악이 멀리까지 닿아서, 둘레와 꺼진 구역에 있던 놈들이 켜진 구역으로 몰려요. 그만큼 꺼진 쪽은 비어요
##   불꽃놀이      해가 진 뒤에 성에서 쏘아 올려요. 도시 어디서나 들리는 소리라 온 동네가 성 쪽으로 돌아봐요

const BURN := 300.0               # 다 켰을 때 연료 한 통으로 도는 시간 (초). 게임 속 한 시간
const LATE := 300.0               # 시계 스위치
const LOUD := 2400.0
const REACH := 72.0               # 제어반에 손이 닿는 거리
const CROWD := 30                 # 한 구역에 이만큼 모이면 더는 안 불러와요
const WAKE := 1.1                 # 구역이 하나씩 켜지는 사이 (초)
const SHOW := 42.0                # 불꽃놀이 한 번의 길이 (초)
const SHOWS := 3                  # 남아 있던 불꽃
const HUES := {
	"": "ffd2ee", "speed": "ffc890", "fairy": "ffb4e0", "circus": "ffd080", "dino": "d8f090", "water": "90dcff", "west": "ffc078", "future": "a8d8ff", "ghost": "a8f0b8", "world": "ffe0b0", "pirate": "90f0e0",
}
const NOTE := "제어실 근무표\n\n중앙 스위치를 올리면 성부터 차례로 켜진다.\n구역 차단기는 각 구역의 대표 놀이기구 앞에 있다.\n정전이면 비상 발전기. 구역을 많이 켤수록 기름을 빨리 먹는다.\n\n맨 아래에 다른 글씨\n켜면 전부 그리로 간다. 동쪽을 켜고 서쪽으로 나가라."

var main: Node
var world: WorldMap
var player: Player
var view: IsoView
var up := false                   # 중앙 스위치
var left := 0.0                   # 남은 연료 (다 켰을 때의 초)
var wait := -1.0                  # 시계 스위치
var shows := SHOWS
var show := 0.0                   # 불꽃놀이의 남은 시간
var lands := {}                   # 구역 이름("" = 정문, 중앙 거리, 성) → {"cut"(차단기를 내렸는지), "spin"(0~1), "turn", "hold"(켜질 때까지)}
var let_off := false              # 큰 롤러코스터의 꼭대기에 묶여 있던 이들이 내렸는지
var near := ""                    # 손이 닿는 제어반: "", "main", 구역 이름
var hush := 1.0                   # 불꽃놀이 동안에는 성과 중앙 거리의 조명을 낮춰요
var glare := 0.0                  # 내가 선 구역이 얼마나 환한지
var bursts: Array = []            # 터진 불꽃 {"at"(화면 좌표), "t", "col", "kind", "seed"}
var _boxes := {}                  # 제어반의 칸 → "main" 또는 구역 이름
var _of: Region = null            # _boxes를 만든 지도
var _lit := {}                    # 구역 이름 → 지금 땅과 건물에 입힌 밝기 단계 (0~4)
var _lit_at := {}                 # 그 밝기 단계를 구역(지도 좌표)마다. 환한 구역만 (한 화면에 몇천 번 물어봐서 따로 적어 둬요)
var _by := {}                     # 구역(지도 좌표) → 그 테마의 상태
var halts := 0                    # 놀이기구가 멈춘 횟수. 멈춘 모습을 새로 만들어 두게 해요
var _live := false                # 한 군데라도 전기가 들어와 있는지
var _pools := {}                  # 올라온 구역 → 땅에 번지는 불빛 [자리(칸), 크기, 색]
var _tick := 0.0
var _call := 0.0
var _pull_t := 0.0
var _next := 0.0
var _was_top := true


func _ready() -> void:
	add_to_group("midways")
	world.sector_unloaded.connect(func(k: Vector2i) -> void: _pools.erase(k))


func cells() -> Dictionary:
	return world.plan.park.get("cells", {}) if world.plan != null else {}


func land(id: String) -> Dictionary:
	if not lands.has(id):
		lands[id] = {"cut": false, "spin": 0.0, "turn": 0.0, "hold": 0.0}
	return lands[id]


## 이 칸이 놀이동산 안이면 어느 구역의 전기를 쓰는지. 밖이면 "-"
func circuit(cell: Vector2i) -> String:
	var one: Dictionary = cells().get(Vector2i(cell.x >> 6, cell.y >> 6), {}) if cell.y >= 0 else {}
	return one["land"] if not one.is_empty() else "-"


## 그 구역에 지금 전기가 들어온 정도 (0~1)
func spin(cell: Vector2i) -> float:
	if not _live:
		return 0.0
	var l: Variant = _by.get(Vector2i(cell.x >> 6, cell.y >> 6))
	return l["spin"] if l != null else 0.0


## 기구 하나의 [전기, 돌아간 시간]. 기구마다 다른 데서 멈춰 있어요
func phase(cell: Vector2i, ride := "") -> Vector2:
	if ride == "megacoaster":
		return train_phase(cell)
	var id := circuit(cell)
	var salt := float(posmod(cell.x * 7 + cell.y * 13, 97)) * 0.4
	if not lands.has(id):
		return Vector2(0.0, salt)
	return Vector2(lands[id]["spin"], lands[id]["turn"] + salt)


## 큰 롤러코스터는 하나뿐이라, 처음에 꼭대기에서 시작하게 따로 셈해요
func train_phase(cell: Vector2i) -> Vector2:
	var p := phase(cell)
	return Vector2(p.x, lands[circuit(cell)]["turn"] if lands.has(circuit(cell)) else 0.0)


## 땅과 건물과 서 있는 것에 입히는 밝기 단계 (0~4). 켜고 끌 때만 바뀌어서 그림을 미리 만들어 둘 수 있어요
func level(cell: Vector2i) -> int:
	return _lit_at.get(Vector2i(cell.x >> 6, cell.y >> 6), 0) if not _lit_at.is_empty() else 0


## 조명을 받은 색. 밤에는 화면 전체에 어두운 색이 곱해지니까, 그만큼 1보다 밝은 색을 곱해 둬요
func tone(cell: Vector2i, k := -1.0) -> Color:
	var id := circuit(cell)
	if id == "-" or _lit.is_empty() and k < 0.0:
		return Color.WHITE
	var much: float = k if k >= 0.0 else float(_lit.get(id, 0)) / 4.0
	return Color.WHITE.lerp(Color(HUES[id]) * Color(3.7, 2.95, 2.1), much)


## 땅에 곱하는 색. 켜지고 꺼지는 동안 서서히 바뀌어요
func ground(cell: Vector2i) -> Color:
	var s := spin(cell)
	return tone(cell, s * world.darkness * 0.8 * (hush if circuit(cell) == "" else 1.0)) if s > 0.0 else Color.WHITE


## 성의 탑과 지붕을 비추는 빛. 색이 천천히 바뀌어요
func flood(cell: Vector2i) -> Color:
	var k: float = land("")["spin"] * world.darkness * hush
	if k <= 0.01 or circuit(cell) != "":
		return Color.WHITE
	var t := Time.get_ticks_msec() / 1000.0 * 0.22 + cell.x * 0.045
	var cols: Array[Color] = [Color("ff9fdc"), Color("a8b8ff"), Color("ffd890"), Color("9fe8ff")]
	var i := int(floorf(t))
	return Color.WHITE.lerp(cols[posmod(i, 4)].lerp(cols[posmod(i + 1, 4)], smoothstep(0.5, 1.0, t - floorf(t))) * Color(4.2, 3.5, 2.6), k)


# ---------------------------------------------------------------- 켜고 끄기

func alive() -> int:
	var n := 0
	for id: String in Park.RING:
		n += int(not land(id)["cut"])
	return n


## 연료가 줄어드는 빠르기. 성과 중앙 거리만이면 1/4, 열 구역을 다 켜면 1
func thirst() -> float:
	return 0.25 + 0.075 * alive()


func powered() -> bool:
	return up and (world.mains or left > 0.0)


func turn_on() -> bool:
	wait = -1.0
	if up or not (world.mains or left > 0.0):
		return false
	up = true
	_call = 0.0
	# 정문과 성이 먼저, 그다음 테마 구역이 한 바퀴를 돌며 하나씩
	land("")["hold"] = 0.4
	for i in Park.RING.size():
		land(Park.RING[i])["hold"] = 2.2 + WAKE * i
	Sfx.play("clack", _box_at("main"), 4.0, 0.7)
	return true


func turn_off() -> void:
	up = false
	show = 0.0
	Sfx.play("clack", _box_at("main"), 2.0, 0.6)


## 구역 차단기
func throw(id: String, cut: bool) -> void:
	land(id)["cut"] = cut
	land(id)["hold"] = 0.3
	Sfx.play("clack", _box_at(id), 3.0, 0.6 if cut else 0.75)


func pour() -> bool:
	if player.fuel <= 0:
		return false
	player.add_item("fuel", -1)
	left += BURN
	return true


func begin_show() -> bool:
	if shows <= 0 or show > 0.0 or not powered() or land("")["spin"] < 0.5:
		return false
	shows -= 1
	show = SHOW
	_next = 1.5
	return true


func _process(delta: float) -> void:
	if world.plan == null or cells().is_empty() or world.test_map:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		_scan()
	if wait > 0.0:
		wait -= delta
		if wait <= 0.0:
			turn_on()
	if up and not world.mains:
		left = maxf(0.0, left - delta * thirst())
		if left <= 0.0:
			up = false
	for id: String in lands:
		var l: Dictionary = lands[id]
		l["hold"] = maxf(0.0, l["hold"] - delta)
		var on: bool = up and not l["cut"]
		if on and l["hold"] > 0.0:
			continue
		var was: float = l["spin"]
		l["spin"] = move_toward(was, 1.0 if on else 0.0, delta * (0.2 if on else 0.13))
		halts += int(was > 0.0 and l["spin"] <= 0.0)
		l["turn"] += delta * float(l["spin"])
	hush = move_toward(hush, 0.25 if show > 0.0 else 1.0, delta * 0.5)
	_relight()
	_come_down()
	_fire(delta)
	var here := circuit(world.cell_of(player.position))
	glare = move_toward(glare, float(lands[here]["spin"]) if lands.has(here) else 0.0, delta * 0.8)
	_call -= delta
	_pull_t -= delta
	if not up:
		return
	if _call <= 0.0:
		_call = 4.0
		var spots := _bright(2)
		if not spots.is_empty():
			world.make_noise(_middle(spots.pick_random()), LOUD)
	if _pull_t <= 0.0:
		_pull_t = 0.8
		_pull()


## 켜져 있는 테마 구역들. far 구역 안에 있는 것만 (0이면 전부)
func _bright(far := 0) -> Array:
	var here := world.sector_key(world.cell_of(player.position))
	return cells().keys().filter(func(k: Vector2i) -> bool:
		var id: String = cells()[k]["land"]
		return id != "" and lands.has(id) and lands[id]["spin"] > 0.5 and (far == 0 or Traces._cheb(k, here) <= far))


## 구역마다 밝기 단계가 바뀌면 그 땅과 건물을 다시 그려요
func _relight() -> void:
	var dusk := roundi(world.darkness * 4.0)
	_live = false
	for id: String in lands:
		_live = _live or lands[id]["spin"] > 0.0
	if _live and _by.is_empty():
		for k: Vector2i in cells():
			_by[k] = land(cells()[k]["land"])
	for id: String in lands:
		var want := (dusk if hush > 0.6 or id != "" else mini(dusk, 1)) if lands[id]["spin"] > 0.35 else 0
		if _lit.get(id, 0) == want:
			continue
		_lit[id] = want
		for k: Vector2i in cells():
			if cells()[k]["land"] != id:
				continue
			if want > 0:
				_lit_at[k] = want
			else:
				_lit_at.erase(k)
			if view != null and world.is_loaded(k):
				view.relight(k)


## 꼭대기에 멈춰 있던 열차가 처음으로 승강장에 돌아오면, 묶여 있던 이들이 내려요
func _come_down() -> void:
	if let_off or not lands.has("speed") or lands["speed"]["turn"] <= 0.0:
		return
	if Rides.mega_time(lands["speed"]["turn"]) >= Rides.mega_halt() or _was_top and lands["speed"]["turn"] < 5.0:
		return
	_was_top = false
	if Rides.mega_time(lands["speed"]["turn"]) < Rides.mega_halt() - 0.15:
		return
	let_off = true
	for k: Vector2i in cells():
		if cells()[k]["land"] == "speed" and cells()[k].has("grand") and main._zactive.has(k):
			var o := k * Region.S + Vector2i(15, 15) + Vector2i(4, 15)
			Sfx.play("clack", world.center_of(o), 3.0)
			for i in 9:
				var c := o + Vector2i(i, 0)
				if world.walkable(c, 0):
					var z: Zombie = main.make_zombie_at(world.center_of(c))
					z.set_meta("nest", k)
					z.alert(player.position if player.position.distance_to(z.position) < 600.0 else world.center_of(k * 64 + Vector2i(32, 52)))


# ---------------------------------------------------------------- 둘레 살피기

## 제어반이 있는 칸들
func boxes() -> Dictionary:
	if _of != world.plan:
		_of = world.plan
		_boxes = Park.boxes(world.plan)
	return _boxes


func _box_at(id: String) -> Vector2:
	var c: Variant = boxes().find_key(id)
	return world.center_of(c) if c != null else player.position


func _scan() -> void:
	near = ""
	if world.deep:
		return
	for c: Vector2i in boxes():
		if not world.is_loaded(world.sector_key(c)):
			continue
		if world.thing_at(c).is_empty():      # 예전에 저장한 놀이동산에도 세워요
			world.put_thing(c, {"id": "parkbox" if boxes()[c] == "main" else "fairbox", "rot": 0})
		if player.vehicle == null and not player.dead and player.level == 0 and world.floors.now == 0 and player.position.distance_to(world.center_of(c)) < REACH:
			near = boxes()[c]


func hint() -> String:
	return "" if near == "" else ("E: 중앙 제어반" if near == "main" else "E: 구역 차단기")


func touch() -> bool:
	if near == "" or player.vehicle != null:
		return false
	main.open_ask(PanelAsk.new(self, near))
	return true


## 이 구역에서 소리가 나는 곳
func _middle(key: Vector2i) -> Vector2:
	return world.center_of(key * Region.S + ([Vector2i(32, 20), Vector2i(20, 32), Vector2i(44, 32), Vector2i(32, 46)][randi() % 4] as Vector2i))


## 놀이동산 둘레와 꺼진 구역에 있던 놈 하나를 켜진 구역으로 옮겨요. 그 동네는 그만큼 비어요
func _pull(want := Vector2i(-1, -1)) -> bool:
	var to := want
	if to.x < 0:
		var all := _bright()
		if all.is_empty():
			return false
		var close := _bright(2)
		to = (close if not close.is_empty() and randf() < 0.6 else all).pick_random()
	var day: int = main.cycle.day
	var active: bool = main._zactive.has(to)
	var known: bool = main._nests.has(to)
	var n := 0
	if active:
		for z: Zombie in main.zombies.get_children():
			n += int(world.sector_key(world.cell_of(z.position)) == to)
	elif known:
		n = main._nests[to].size()
	else:
		n = _count(to)
	if n >= CROWD:
		return false
	for i in 14:
		var from := to + Vector2i(randi_range(-5, 5), randi_range(-5, 5))
		if from == to or main._zactive.has(from) or main._nests.has(from) or from.x < 0 or from.y < 0 or from.x >= Region.SW or from.y >= Region.SH:
			continue
		var id: String = cells()[from]["land"] if cells().has(from) else "-"
		if lands.has(id) and lands[id]["spin"] > 0.5:
			continue
		var there := _count(from)
		if there <= 0:
			continue
		if active or known:
			var cell := _way_in(to, active)
			if cell.x < 0:
				return false
			main._zpop[from] = [there - 1, day]
			main.add_nest(to, cell, "walker")
			if active:
				main.zombies.get_child(-1).alert(_middle(to))
		else:
			main._zpop[from] = [there - 1, day]
			main._zpop[to] = [n + 1, day]
		return true
	return false


## 멀리 있는 구역에 지금 몇이나 있는지
func _count(key: Vector2i) -> int:
	return int(main._zpop[key][0]) if main._zpop.has(key) else main._sector_target(key)


## 길을 따라 걸어 들어오는 자리. 보고 있는 구역이면 내 눈에 안 띄는 데로만
func _way_in(key: Vector2i, careful: bool) -> Vector2i:
	for i in 10:
		var far: int = [randi_range(4, 9), randi_range(54, 59)][randi() % 2]
		var side := randi_range(30, 33)
		var c := key * Region.S + (Vector2i(far, side) if randi() % 2 else Vector2i(side, far))
		if not careful:
			return c
		if world.walkable(c, 0) and world.center_of(c).distance_to(player.position) >= main.view_reach():
			return c
	return Vector2i(-1, -1)


## 음악이 얼마나 크게 들리는지 (0~1)와 빠르기 (ambience.gd)
func music() -> Vector2:
	if not _live:
		return Vector2(0.0, 1.0)
	if _heard_at != Engine.get_process_frames():
		_heard_at = Engine.get_process_frames()
		_heard = _listen()
	return _heard


var _heard := Vector2(0.0, 1.0)
var _heard_at := -1

func _listen() -> Vector2:
	var best := Vector2(0.0, 1.0)
	var here := player.position / WorldMap.TILE / 64.0
	for k: Vector2i in cells():
		var l: Dictionary = lands.get(cells()[k]["land"], {})
		if l.is_empty() or l["spin"] <= 0.02:
			continue
		var d := Vector2(maxf(0.0, absf(here.x - k.x - 0.5) - 0.5), maxf(0.0, absf(here.y - k.y - 0.5) - 0.5)).length() * 64.0 * WorldMap.TILE
		var loud := pow(clampf(1.0 - d / (LOUD * 1.5), 0.0, 1.0), 2.0) * minf(1.0, float(l["spin"]) * 2.0) * 0.85
		if loud > best.x:
			best = Vector2(loud, 0.55 + 0.45 * float(l["spin"]))
	return best


# ---------------------------------------------------------------- 불꽃놀이

func _castle() -> Vector2:
	return world.center_of(world.plan.park["castle"] * Region.S + Vector2i(32, 20))


## 멀리서 보이는 불빛의 자리 (signals.gd)
func beacon() -> Vector2:
	return _castle()


func _fire(delta: float) -> void:
	for b: Dictionary in bursts:
		b["t"] += delta
	bursts = bursts.filter(func(b: Dictionary) -> bool: return b["t"] < 4.2)
	if show <= 0.0:
		return
	show -= delta
	_next -= delta
	if _next > 0.0 or show < 1.0:
		return
	var last := show < 9.0                  # 끝에는 한꺼번에
	_next = randf_range(0.16, 0.4) if last else randf_range(0.7, 1.5)
	var at := world.iso(_castle() + Vector2(0, 18 * WorldMap.TILE)) + Vector2(randf_range(-820.0, 420.0), -randf_range(130.0, 430.0))      # 앞마당에서 올려다보여요
	bursts.append({"at": at, "t": -1.1, "col": randi() % Rides.GLOW.size(), "kind": randi() % 4, "seed": randi() & 1023})
	Sfx.play_toward("boom", _castle(), clampf(-3.0 - player.position.distance_to(_castle()) / 700.0, -30.0, -3.0), randf_range(1.5, 2.1))
	world.make_noise(_castle() + Vector2(0, 14 * WorldMap.TILE), LOUD * 2.6)


## 하늘의 불꽃. 건물보다 나중에 그려요 (iso_view.gd의 over)
func draw_over(v: IsoView) -> void:
	if bursts.is_empty() or world.floors.now > 0:
		return
	var off := v._iso(Vector2.ZERO) - world.iso(Vector2.ZERO)
	var bulb := Art.at("bulb") if Art.has("bulb") else []
	if bulb.is_empty():
		return
	var hot := Rides._hot(v)
	for b: Dictionary in bursts:
		var at: Vector2 = b["at"] + off
		var t: float = b["t"]
		if not v._view.grow(420.0).has_point(at):
			continue
		if t < 0.0:      # 꼬리를 끌며 올라가요
			var k := 1.0 + t / 1.1
			for i in 7:
				var q := at + Vector2(sin(k * 9.0 - i) * 3.0, 620.0 * pow(1.0 - k, 1.6) + i * 9.0)
				v._m.sprite(bulb, q, Color(hot.r, hot.g * 0.8, hot.b * 0.45, 0.8 - i * 0.11), 0.8 - i * 0.07)
			continue
		var col := Rides.GLOW[b["col"]] * Rides.GLOW[b["col"]] * 1.5
		var two := Rides.GLOW[(int(b["col"]) + 2) % Rides.GLOW.size()] * Rides.GLOW[(int(b["col"]) + 2) % Rides.GLOW.size()] * 1.5
		var life := 1.0 - t / 4.2
		if t < 0.25:
			v._m.sprite(Art.at("pool"), at, Color(col.r * hot.r, col.g * hot.g, col.b * hot.b, 0.8 * (1.0 - t * 4.0)), 6.0)
		var big := 230.0 + float(int(b["seed"]) % 90)
		var n := 80
		for i in n:
			# 공처럼 고르게 퍼지는 방향
			var h := 1.0 - 2.0 * (i + 0.5) / n
			var a := i * 2.39996 + float(b["seed"])
			var d := Vector2(cos(a) * sqrt(1.0 - h * h), h)
			var r := big * (1.0 - exp(-t * 2.6))
			match int(b["kind"]):
				1: d = Vector2(cos(a), sin(a) * 0.35).rotated(0.4) if i % 3 == 0 else d * 0.55      # 고리를 두른 별
				2: r *= 1.0 if i % 2 else 0.5
				3: r *= 1.15 if i % 4 == 0 else 0.85
			var drop := (90.0 if int(b["kind"]) == 3 else 34.0) * t * t
			var q := at + d * r + Vector2(0, drop)
			var c := (two if i % 2 and int(b["kind"]) == 2 else col).lerp(Color(1.0, 0.75, 0.4), clampf(t - 1.6, 0.0, 0.7))
			var shine := life * (1.0 if t < 1.8 or (i + int(t * 14.0)) % 3 else 0.25)
			v._m.sprite(bulb, q, Color(c.r * hot.r, c.g * hot.g, c.b * hot.b, shine), 2.3 * (0.35 + 0.65 * life))
			if t < 1.8 and i % 2 == 0:
				v._m.line(q, at + d * r * 0.86 + Vector2(0, drop * 0.7), Color(c.r * hot.r * 0.6, c.g * hot.g * 0.6, c.b * hot.b * 0.6, shine * 0.5), 2.4)


# ---------------------------------------------------------------- 불빛

## 켜져 있는 불빛들: [자리, 높이(픽셀), 색, 세기, 크기]. 가까운 것부터 (main.gd가 비춰요)
func lights() -> Array[Array]:
	var out: Array[Array] = []
	if lands.is_empty():
		return out
	for b: Dictionary in bursts:
		if b["t"] >= 0.0 and b["t"] < 0.9 and out.size() < 2 and _castle().distance_to(player.position) < 2600.0:
			out.append([_castle(), 500.0, Rides.GLOW[b["col"]], (1.0 - float(b["t"]) / 0.9) * world.darkness * 0.45, 9.0])
	var first := out.size()
	var t := Time.get_ticks_msec() / 1000.0
	for k: Vector2i in _pools:
		var s := spin(k * 64)
		if s <= 0.02:
			continue
		for e: Array in _pools[k]:
			if e[3] and (e[0] * WorldMap.TILE).distance_squared_to(player.position) < 1500.0 * 1500.0:
				var i := int(e[2]) + int(t * 0.6)
				var col := Rides.GLOW[i % 6].lerp(Rides.GLOW[(i + 1) % 6], smoothstep(0.6, 1.0, fposmod(t * 0.6, 1.0)))
				out.append([e[0] * WorldMap.TILE, 60.0, col, s * world.darkness * 0.32, e[1]])
	var rest := out.slice(first)
	rest.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(player.position) < b[0].distance_squared_to(player.position))
	return out.slice(0, first) + rest


## 땅에 번지는 불빛 (iso_view.gd의 under). 가로등 밑과 기구 둘레
func draw_on(v: IsoView) -> void:
	if world.darkness < 0.05 or not Art.has("pool") or world.floors.now > 0 or lands.is_empty():
		return
	var e := Art.at("pool")
	var hot := Rides._hot(v) * 0.6
	var t := v._time * 0.6
	v._m = v._batch
	for k in world.loaded_keys():
		var s := spin(k * 64) if cells().has(k) else 0.0
		if s <= 0.02:
			continue
		if not _pools.has(k):
			_pools[k] = _find_pools(k)
		for p: Array in _pools[k]:
			var at := v._iso_t(p[0].x, p[0].y)
			var r: float = 70.0 * p[1]
			if not v._view.grow(r).has_point(at):
				continue
			var i := int(p[2]) + int(t)
			var col := Rides.GLOW[0] if not p[3] else Rides.GLOW[i % 6].lerp(Rides.GLOW[(i + 1) % 6], smoothstep(0.6, 1.0, t - floorf(t)))
			var c := Color(col.r * hot.r, col.g * hot.g, col.b * hot.b, 0.3 * s * world.darkness)
			v._m.quad(e, PackedVector2Array([at + Vector2(-r, -r * 0.5), at + Vector2(r, -r * 0.5), at + Vector2(r, r * 0.5), at + Vector2(-r, r * 0.5)]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), c)


## [가운데(칸), 크기, 색 번호, 기구인지]
func _find_pools(key: Vector2i) -> Array:
	var out: Array = []
	var s: Sector = world._sectors[key]
	for i in s.tiles.size():
		if s.tiles[i] == "l":
			out.append([Vector2(s.ox + i % 64 + 0.5, s.oy + i / 64 + 0.5), 1.7, 0, false])
	for c: Vector2i in s.things:
		var id: String = s.things[c].get("m", "")
		if id == "" or Rides.strings(id).is_empty() or id in ["lollipop", "cone", "curtainwall"]:
			continue
		var size := Plants.span(id, int(s.things[c].get("rot", 0)) & 1)
		out.append([Vector2(c + Vector2i.ONE) - Vector2(size) * 0.5, clampf(maxi(size.x, size.y) * 0.62, 1.4, 7.0), (c.x + c.y) % 6, maxi(size.x, size.y) >= 5])
	return out


# ---------------------------------------------------------------- 제어반

class PanelAsk extends Ask:
	var way: Midway
	var id: String

	func _init(m: Midway, box: String) -> void:
		way = m
		id = box

	func _acts() -> Array:
		var out: Array = []
		var mains: bool = way.world.mains
		if id != "main":
			if way.land(id)["cut"]:
				out.append(["차단기를 올린다", func() -> String:
					done = true
					way.throw(id, false)
					return "%s에 불이 들어온다" % Park.LANDS[id][0] if way.powered() else "아무 일도 없다. 중앙 스위치가 내려가 있다", ""])
			else:
				out.append(["차단기를 내린다", func() -> String:
					done = true
					way.throw(id, true)
					return "%s의 불이 꺼져 간다" % Park.LANDS[id][0] if way.powered() else "차단기를 내려 두었다", "이 구역만 끈다"])
			return out
		if way.up:
			out.append(["중앙 스위치를 내린다", func() -> String:
				done = true
				way.turn_off()
				return "불이 꺼지고 음악이 늘어지다가 멎는다", ""])
			if way.world.darkness > 0.5 and way.show <= 0.0 and way.shows > 0:
				out.append(["불꽃놀이를 시작한다", func() -> String:
					if not way.begin_show():
						return "아직 성에 불이 다 들어오지 않았다"
					done = true
					return "성 쪽에서 첫 발이 올라간다", "온 도시에 들린다"])
		elif mains or way.left > 0.0:
			out.append(["중앙 스위치를 올린다", func() -> String:
				done = true
				way.turn_on()
				return "성부터 차례로 불이 들어온다", "불빛과 음악이 멀리까지 닿는다"])
			if way.wait <= 0.0:
				out.append(["시계 스위치를 돌린다", func() -> String:
					done = true
					way.wait = LATE
					Sfx.play("clack", way.player.position, -4.0, 1.4)
					return "스위치가 째깍거리기 시작했다", "한 시간 뒤에 저절로 켜진다"])
			else:
				out.append(["시계 스위치를 되돌린다", func() -> String:
					way.wait = -1.0
					return "째깍거리는 소리가 멎었다", ""])
		if not mains and way.player.fuel > 0:
			out.append(["발전기에 연료를 붓는다", func() -> String:
				way.pour()
				Sfx.play("pickup")
				return "연료 한 통을 부었다", "다 켜면 한 시간쯤, 적게 켜면 더 오래 간다"])
		if way.alive() > 0:
			out.append(["구역 차단기를 모두 내린다", func() -> String:
				for k in Park.RING:
					way.land(k)["cut"] = true
				Sfx.play("clack", way.player.position, 2.0, 0.6)
				return "열 구역의 차단기를 모두 내렸다", "성과 중앙 거리만 남는다"])
		if way.alive() < Park.RING.size():
			out.append(["구역 차단기를 모두 올린다", func() -> String:
				for i in Park.RING.size():
					way.land(Park.RING[i])["cut"] = false
					way.land(Park.RING[i])["hold"] = 0.3 + WAKE * i
				Sfx.play("clack", way.player.position, 2.0, 0.75)
				return "열 구역의 차단기를 모두 올렸다", ""])
		return out

	func text() -> String:
		var lines: Array[String] = []
		if id != "main":
			lines = [Park.LANDS[id][0] + " 차단기", ""]
			lines.append("바늘이 떨리고 발밑이 웅웅거린다." if way.powered() and not way.land(id)["cut"] else ("차단기가 내려가 있다." if way.land(id)["cut"] else "바늘이 바닥에 누워 있다. 정문의 중앙 스위치가 꺼져 있다."))
		else:
			lines = [Park.NAME + " 중앙 제어반", ""]
			if way.up:
				lines.append("바늘이 모두 떨리고 발밑이 웅웅거린다.")
			elif way.world.mains:
				lines.append("아직 도시의 전기가 들어온다. 손잡이만 올리면 된다.")
			elif way.left > 0.0:
				lines.append("비상 발전기에 연료가 차 있다.")
			else:
				lines.append("전기가 끊겼다. 비상 발전기의 연료통은 비어 있다.")
			var off: Array = Array(Park.RING).filter(func(k: String) -> bool: return way.land(k)["cut"]).map(func(k: String) -> String: return Park.LANDS[k][0])
			if not off.is_empty():
				lines.append("차단기가 내려간 곳: " + (", ".join(off) if off.size() < Park.RING.size() else "모든 구역"))
			if way.wait > 0.0:
				lines.append("시계 스위치가 째깍거린다.")
		lines.append_array(Ask.list(_acts()))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := _acts()
		return acts[n - 1][1].call() if n >= 1 and n <= acts.size() else ""

	func alive() -> bool:
		return way.near == id


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"up": up, "left": left, "wait": wait, "shows": shows, "let_off": let_off,
		"lands": lands.keys().map(func(id: String) -> Array: return [id, lands[id]["cut"], lands[id]["turn"]])}


func from_save(d: Dictionary) -> void:
	lands.clear()
	_lit.clear()
	_lit_at.clear()
	_by.clear()
	_live = false
	_pools.clear()
	bursts.clear()
	show = 0.0
	up = bool(d.get("up", false))
	left = float(d.get("left", 0.0))
	wait = float(d.get("wait", -1.0))
	shows = int(d.get("shows", SHOWS))
	let_off = bool(d.get("let_off", false))
	for e: Array in d.get("lands", []):
		var l := land(String(e[0]))
		l["cut"] = bool(e[1])
		l["turn"] = float(e[2])
		l["spin"] = 1.0 if up and not l["cut"] else 0.0
	_was_top = float(land("speed")["turn"]) < 5.0


## 중앙 제어반: 지붕을 얹은 커다란 배전함. 문짝에 계기와 손잡이가 줄지어 있어요
static func draw_panel(v: IsoView, cell: Vector2i, alpha: float) -> void:
	var x := float(cell.x)
	var y := float(cell.y)
	var on: bool = v.midway != null and v.midway.powered()
	Funfair.box(v, x + 0.02, y + 0.2, x + 0.98, y + 0.8, 0.0, 66.0, Color(Color("8a5a78"), alpha))
	Funfair.box(v, x - 0.06, y + 0.12, x + 1.06, y + 0.88, 66.0, 71.0, Color(Color("e8c25a"), alpha))
	var p := func(u: float, z: float) -> Vector2: return v._iso_t(x + u, y + 0.81) - Vector2(0, z)
	v._m.poly(PackedVector2Array([p.call(0.1, 61.0), p.call(0.9, 61.0), p.call(0.9, 12.0), p.call(0.1, 12.0)]), Color(0.16, 0.17, 0.2, alpha))
	for i in 3:
		v._m.circle(p.call(0.24 + i * 0.26, 53.0), 3.6, Color(0.93, 0.9, 0.8, alpha))
		v._m.line(p.call(0.24 + i * 0.26, 52.0), p.call(0.24 + i * 0.26 + (0.05 if on else -0.06), 55.0), Color(0.7, 0.12, 0.1, alpha), 1.2)
	for i in 10:
		var at: Vector2 = p.call(0.18 + (i % 5) * 0.16, 41.0 - (i / 5) * 9.0)
		var lit: bool = on and not v.midway.land(Park.RING[i])["cut"]
		v._m.circle(at, 2.0, Color(0.4, 1.0, 0.45, alpha) if lit else Color(0.42, 0.2, 0.18, alpha))
	v._m.line(p.call(0.5, 20.0), p.call(0.5, 28.0 if on else 13.0), Color(0.85, 0.24, 0.18, alpha), 4.0)


## 켜진 가로등의 머리. 나중에 조명 색이 곱해지니까 그만큼 나눠 둬요
func lamp_head(v: IsoView, at: Vector2, turn: int, cell: Vector2i) -> void:
	var k := tone(cell)
	var hot := Rides._hot(v)
	var col := Color(hot.r / k.r, hot.g * 0.88 / k.g, hot.b * 0.6 / k.b, 1.0)
	for s: float in [-1.0, 1.0]:
		v._m.sprite(Art.at("bulb"), at + Vector2(s * 15.0, s * (7.5 if turn == 0 else -7.5) - 76.0), col, 1.5)
