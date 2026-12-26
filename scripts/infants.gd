class_name Infants
extends Node
## 갓난아이 좀비. 걷지도 물지도 못해요. 대신 깨면 자지러지게 울어서 둘레의 좀비를 불러들여요.
## 만나는 곳은 셋뿐이에요: 신생아실의 인큐베이터와 아기 침대, 엄마 좀비의 품(zombie.gd의 mother), 그 엄마가 쓰러진 자리의 포대기.
## 가까이서 움직이거나 큰 소리를 내면 깨요. E로 토닥이면 한동안 조용해요. 때릴 수는 없어요.

const CRY := 560.0                # 울음이 퍼지는 거리
const WAKE := 105.0               # 이 안에서 움직이면 깨요
const CALM := 24.0                # 아무도 없으면 이만큼 울다가 그쳐요
const QUIET := 5200.0             # 토닥이면 이만큼 (게임 시간) 잠잠해요
const SHARE := 15                 # 신생아실 침대 열다섯에 하나쯤
const BEDS := {"incubator": 22.0, "crib": 22.5}      # 누워 있는 높이
const REACH := 62.0
const FAR := 900.0

var main: Node
var world: WorldMap
var player: Player
var loose: Array = []             # 포대기 {"pos", "floor", "salt"}
var hushed := {}                  # 이름표 → 이때까지 잠잠해요
var awake := {}                   # 이름표 → 남은 시간
var near := ""                    # 지금 토닥일 수 있는 아이
var _spots := {}                  # 이름표 → 자리 (지금 둘레에 있는 아이들)
var _beat := {}
var _tick := 0.0
var _mine := false                # 울음소리에 저희끼리 끝없이 깨지 않게


func _ready() -> void:
	add_to_group("infants")
	world.noise.connect(_heard)


func here() -> int:
	return world.floors.now if player.level == 0 else -9


## 이 침대에 아이가 있는지
func in_bed(c: Vector2i, floor_at: int) -> bool:
	return Difficulty.kids_turn and posmod(hash([world.seed, c.x, c.y, floor_at, "crib"]), SHARE) == 0


func bed_name(c: Vector2i, floor_at: int) -> String:
	return "b%d,%d,%d" % [c.x, c.y, floor_at]


## 엄마가 쓰러졌어요. 품에 안고 있던 것이 남아요 (zombie.gd)
func leave(z: Zombie) -> void:
	if Difficulty.kids_turn:
		loose.append({"pos": z.position + Vector2(16, 10), "floor": world.floors.now if world.floors.rect.has_point(world.cell_of(z.position)) else 0, "salt": z.salt})


func _scan() -> void:
	_spots.clear()
	if not Difficulty.kids_turn or player.dead:
		return
	var at := here()
	for l: Dictionary in loose:
		if l["floor"] == at and l["pos"].distance_to(player.position) < FAR:
			_spots["l%d" % l["salt"]] = l["pos"]
	if at < 0:
		return
	var c := world.cell_of(player.position)
	for y in range(c.y - 11, c.y + 12):
		for x in range(c.x - 11, c.x + 12):
			var cell := Vector2i(x, y)
			if BEDS.has(world.furniture.get(cell, {}).get("type", "")) and in_bed(cell, at):
				_spots[bed_name(cell, at)] = world.center_of(cell)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.kind == "mother" and z.level == 0 and z.position.distance_to(player.position) < FAR:
			_spots["m%d" % z.get_instance_id()] = z.position


func _heard(pos: Vector2, radius: float) -> void:
	for id: String in _spots:
		var d: float = _spots[id].distance_to(pos)
		if _mine:
			if d < 170.0 and d > 1.0 and randf() < 0.2:
				_wake(id)          # 옆에서 울면 따라 울어요
		elif d < minf(radius, 900.0) * 0.4:
			_wake(id)


func _wake(id: String) -> void:
	if float(hushed.get(id, -1.0)) > world.now:
		return
	if not awake.has(id):
		_beat[id] = randf_range(0.0, 0.7)
	awake[id] = CALM


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_scan()
		near = ""
		var best := REACH
		for id: String in _spots:
			var d: float = _spots[id].distance_to(player.position)
			if d < WAKE and (player.moving or d < 40.0) and player.vehicle == null and world.sight_clear(_spots[id], player.position):
				_wake(id)
			if d < best and awake.has(id) and not id.begins_with("m"):
				best = d
				near = id
	for id: String in awake.keys():
		if not _spots.has(id):
			awake.erase(id)
			continue
		awake[id] -= delta
		if awake[id] <= 0.0:
			awake.erase(id)
			continue
		_beat[id] -= delta
		if _beat[id] <= 0.0:
			_beat[id] = randf_range(3.0, 4.2)
			var at: Vector2 = _spots[id]
			Sfx.play("cry", at, 1.0, 0.94 + 0.03 * (absi(id.hash()) % 5), absi(id.hash()) % 3)
			_mine = true
			world.make_noise(at, CRY)
			_mine = false
		if _spots[id].distance_to(player.position) < 380.0:
			player.vit.stress = minf(100.0, player.vit.stress + 0.9 * delta)


## E로 토닥이기. 할 아이가 없으면 false
func touch() -> bool:
	if near == "" or player.vehicle != null:
		return false
	var id := near
	player.begin_chore(2.6, func() -> void:
		awake.erase(id)
		hushed[id] = world.now + QUIET
		player.vit.feel("doubt", 5.0, "토닥였더니 울음을 그쳤다. 이도 없는 입이 내 손가락을 찾았다")
		player.message.emit("담요를 여며 주고 가만히 토닥였다. 울음이 잦아든다"), "")
	return true


func hint() -> String:
	return "E: 토닥이기" if near != "" else ""


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

const WRAPS: Array[Color] = [Color("d8dcd4"), Color("d9c3c4"), Color("bccad4"), Color("d6cfae")]

func _paint(v: IsoView, id: String, salt: int, at: Vector2, bed: bool) -> void:
	var crying := awake.has(id)
	var way := Vector2.from_angle(salt % 16 * PI / 8.0)
	var n := Art.layers("infant", "cry", 0).size()
	if n == 0:
		return
	var tint := Art.tints(WRAPS[salt % 4], Color("a3a392"), WRAPS[salt % 4], WRAPS[salt % 4], Color("4a4038"), WRAPS[salt % 4].lightened(0.15))
	var covered := float(hushed.get(id, -1.0)) > world.now
	for lay: Array in Art.layers("infant", "hush" if covered else "cry", Art.turned("infant", "hush", way) if covered else Art.turned("infant", "cry", way, 4, int(v._time * 7.0) % 4 if crying else 0)):
		v._m.sprite(lay[1], at, tint[lay[0]], 1.3 if bed else 1.85)


## 바닥에 놓인 포대기
func draw_on(v: IsoView) -> void:
	for l: Dictionary in loose:
		if l["floor"] != world.floors.now:
			continue
		var at: Vector2 = v._iso(l["pos"])
		if v._view.has_point(at) and Difficulty.kids_turn:
			v._m.poly(v._ellipse(at, 11.0, 5.5), Color(0, 0, 0, 0.35))
			_paint(v, "l%d" % l["salt"], int(l["salt"]), at, false)


## 침대에 누운 아이
func draw_in(v: IsoView, cell: Vector2i, type: String) -> void:
	if in_bed(cell, world.floors.now):
		_paint(v, bed_name(cell, world.floors.now), absi(hash(cell)) % 97, v._iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, BEDS[type]), true)


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"loose": loose.map(func(l: Dictionary) -> Array: return [roundi(l["pos"].x), roundi(l["pos"].y), l["floor"], l["salt"]]),
		"hushed": hushed.keys().filter(func(k: String) -> bool: return hushed[k] > world.now).map(func(k: String) -> Array: return [k, int(hushed[k])])}


func from_save(d: Dictionary) -> void:
	awake.clear()
	hushed.clear()
	loose = d.get("loose", []).map(func(l: Array) -> Dictionary: return {"pos": Vector2(float(l[0]), float(l[1])), "floor": int(l[2]), "salt": int(l[3])})
	for e: Array in d.get("hushed", []):
		hushed[String(e[0])] = float(e[1])
