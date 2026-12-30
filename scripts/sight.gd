class_name Sight
extends RefCounted
## 플레이어의 시야. 벽과 닫힌 문 너머, 등 뒤는 안 보여요.
## 사방으로 선을 쏴서 어디까지 보이는지 재고, iso_view.gd가 이걸로 땅을 어둡게 하고 좀비를 숨겨요.
## 지붕 위에서는 나보다 높은 건물만 시야를 막고, 날고 있을 때는 아무것도 안 막아요.

const RAYS := 360
const RANGE := 30.0           # 이만큼(칸)까지 살펴요
const NEAR := 2.6             # 등 뒤라도 이 안에 있는 것은 느껴져요 (칸)
const HALF := 1.75            # 바라보는 쪽에서 좌우로 보이는 각도 (라디안. 1.57이면 딱 앞쪽 절반)
const EDGE := 0.35            # 시야 가장자리가 흐려지는 폭 (라디안)
const G := 80                 # 벽을 적어 두는 표의 크기 (칸)
const WALLS := "#Hwd"         # 땅에서 시야를 막는 칸 (world.gd의 sight_clear와 같아요)

var on := false               # false면 전부 보여요
var eye := Vector2.ZERO       # 보는 자리 (칸 단위)
var reach := PackedFloat32Array()    # 방향마다 막히는 거리 (칸)
var back := PackedFloat32Array()     # 방향마다 등 뒤인 정도 (0 = 보임, 1 = 안 보임)

static var _dirs := PackedVector2Array()
var _wall := PackedByteArray()       # 0 = 아직 모름, 1 = 트임, 2 = 막힘. 그 위의 네 비트는 칸 둘레의 얇은 벽 (WorldMap.DIRS 차례)
var _seen := PackedInt32Array()      # 칸마다 마지막으로 보인 때
var _stamp := 0
var _corner := Vector2i(-99999, -99999)
var _level := 0
var _was := Vector3(INF, INF, INF)   # 지난번에 계산한 자리와 방향


func _init() -> void:
	if _dirs.is_empty():
		for i in RAYS:
			_dirs.append(Vector2.from_angle(TAU * i / RAYS))
	reach.resize(RAYS)
	reach.fill(RANGE)
	back.resize(RAYS)
	_wall.resize(G * G)
	_seen.resize(G * G)


## 벽이나 문이 바뀌었을 때 불러요.
func forget() -> void:
	_corner = Vector2i(-99999, -99999)
	_was.x = INF


## facing = 바라보는 쪽 (게임 좌표). 영벡터면 등 뒤도 보여요. 다시 계산했으면 true
func update(world: WorldMap, pos: Vector2, facing: Vector2, level: int) -> bool:
	var at := pos / WorldMap.TILE
	var ang := facing.angle() if facing != Vector2.ZERO else 99.0
	var now := Vector3(at.x, at.y, ang)
	if level == _level and Vector2(_was.x, _was.y).distance_squared_to(at) < 0.0009 and absf(_was.z - ang) < 0.02:
		return false
	_was = now
	eye = at
	var cell := Vector2i(floori(at.x), floori(at.y))
	# 표의 기준 자리는 여덟 칸마다 옮겨요. 옮기면 벽을 다시 물어봐요.
	var corner := Vector2i((cell.x >> 3) << 3, (cell.y >> 3) << 3) - Vector2i(G / 2 - 4, G / 2 - 4)
	if corner != _corner or level != _level:
		_corner = corner
		_level = level
		_wall.fill(0)
		_seen.fill(0)
		_stamp = 0
	_stamp += 1
	for i in RAYS:
		back[i] = 0.0 if ang == 99.0 else smoothstep(HALF - EDGE, HALF + EDGE, absf(angle_difference(ang, TAU * i / RAYS)))
		reach[i] = _cast(world, _dirs[i], cell - corner)
	return true


## 한 방향으로 칸을 하나씩 지나가면서 벽을 만날 때까지의 거리를 재요.
func _cast(world: WorldMap, d: Vector2, c: Vector2i) -> float:
	var sx := 1 if d.x > 0.0 else -1
	var sy := G if d.y > 0.0 else -G
	var dx := 1e9 if d.x == 0.0 else absf(1.0 / d.x)
	var dy := 1e9 if d.y == 0.0 else absf(1.0 / d.y)
	var fx := eye.x - floorf(eye.x)
	var fy := eye.y - floorf(eye.y)
	var tx := (1.0 - fx if d.x > 0.0 else fx) * dx
	var ty := (1.0 - fy if d.y > 0.0 else fy) * dy
	var i := c.y * G + c.x
	_seen[i] = _stamp
	var t := 0.0
	var side_x := 32 if d.x > 0.0 else 16      # 옆으로 넘어갈 때 걸리는 벽
	var side_y := 8 if d.y > 0.0 else 4
	var w := _wall[i]
	if w == 0:
		w = _learn(world, i)
	while true:
		if tx < ty:
			t = tx
			if w & side_x:
				return minf(t, RANGE)
			tx += dx
			i += sx
		else:
			t = ty
			if w & side_y:
				return minf(t, RANGE)
			ty += dy
			i += sy
		if t >= RANGE:
			return RANGE
		_seen[i] = _stamp
		w = _wall[i]
		if w == 0:
			w = _learn(world, i)
		if w & 2:
			return t
	return t


func _learn(world: WorldMap, i: int) -> int:
	var c := _corner + Vector2i(i % G, i / G)
	var w := 2 if _blocks(world, c) else 1
	if _level == 0:
		var shut := world.edge_of(c) & 15
		if shut > 0 and not world.built.is_empty():
			shut &= ~Carpentry.see_through(world, c)      # 내 울타리와 창 너머는 보여요
		w |= shut << 2
	_wall[i] = w
	return w


func _blocks(world: WorldMap, cell: Vector2i) -> bool:
	if _level > 0:
		return world.roof_of(cell) > _level
	var t := world.tile_at(cell)
	return WALLS.contains(t) and not world.grilles.has(cell) and not (t == "d" and world.edge_of(cell) > 15) or t == "J" and world.hides(cell)


## 이 칸이 지금 보이는지 (벽이면 내 쪽을 향한 면이 보이는지)
func cell_seen(cell: Vector2i) -> bool:
	if not on:
		return true
	var c := cell - _corner
	return c.x >= 0 and c.y >= 0 and c.x < G and c.y < G and _seen[c.y * G + c.x] == _stamp


## 이 자리에 있는 것이 보이는지. friend면 등 뒤에 있어도 보여요 (우리 편은 어디 있는지 아니까)
func sees(pos: Vector2, friend := false) -> bool:
	if not on:
		return true
	var v := pos / WorldMap.TILE - eye
	var d := v.length()
	if d < 0.8:
		return true
	var i := roundi(fposmod(v.angle(), TAU) / TAU * RAYS) % RAYS
	# 몸의 반쪽이라도 보이면 보이는 거예요.
	if d > maxf(reach[i], maxf(reach[(i + 1) % RAYS], reach[(i + RAYS - 1) % RAYS])) + 0.25:
		return false
	return friend or d < NEAR or back[i] < 0.6
