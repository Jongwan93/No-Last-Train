class_name Rooms
extends RefCounted
## 들어가 있는 건물의 방과 얇은 벽을 그려요.
## 벽은 칸과 칸 사이의 선이에요 (sector.gd의 edge). 내가 있는 방의 북쪽과 서쪽 벽은 높이 그대로 서서 그 너머를 다 가리고,
## 앞을 가리는 남쪽과 동쪽 벽은 낮게 잘라요. 안 보이는 방은 새까맣고, 한 번 본 방은 어두운 모습만 기억나요.

const THICK := 0.07               # 벽 두께의 절반 (칸)
const STUB := 14.0                # 앞을 가리는 벽을 남기는 높이
const DOOR_H := 44.0
const KEEP := 0.8                 # 본 적 있는 데를 덮는 어둠
const REACH := 17                 # 나에게서 이만큼(칸) 안의 어둠만 고쳐요
const SHADE := Color(0.012, 0.014, 0.02)
const STEEL_ROOMS: Array[String] = ["store", "jail", "kitchen"]

var v: IsoView
var world: WorldMap
var on := false
var rect := Rect2i()
var here := -1                    # 내가 있는 방의 번호

var _at := Vector3i(-1, -1, -1)   # (건물, 층, 그림의 판)
var _room := PackedInt32Array()   # 칸마다 방 번호
var _fog := PackedFloat32Array()  # 칸마다 지금 덮인 어둠. 음수면 아직 안 정했어요
var _known: PackedByteArray       # 본 적 있는 칸
var _memory := {}                 # Vector3i(건물 x, y, 층) → _known
var _key := Vector3i.ZERO
var _rows := {}                   # 대각선 → 거기 선 벽들 [칸, 쪽(0 북, 2 서), 문 칸]
var _made := {}                   # Vector3i(칸, 쪽) → 만들어 둔 모양
var _veil: IsoView.Mesh2 = null   # 어둠의 모양
var _stale := true


func _init(p_view: IsoView, p_world: WorldMap) -> void:
	v = p_view
	world = p_world


func forget_all() -> void:
	_memory.clear()
	_at = Vector3i(-1, -1, -1)
	on = false


func has(cell: Vector2i) -> bool:
	return on and rect.has_point(cell)


func _i(cell: Vector2i) -> int:
	return (cell.y - rect.position.y) * rect.size.x + cell.x - rect.position.x


func room_of(cell: Vector2i) -> int:
	return _room[_i(cell)] if rect.has_point(cell) else -1


## 이 칸의 것을 얼마나 밝게 그릴지 0 ~ 1
func light(cell: Vector2i) -> float:
	var i := _i(cell)
	var f := _fog[i]
	if f < 0.0:
		f = KEEP if _known[i] > 0 else 1.0
	return clampf(roundf((1.0 - f * (1.0 if _known[i] == 0 else 0.92)) * 10.0) / 10.0, 0.0, 1.0)


## 매 프레임: 어느 방에 있는지, 어디가 보이는지
func update(delta: float) -> void:
	var p := v.player
	var b := world.floors.bid if world.floors.now > 0 else v._open
	on = b >= 0 and p.level == 0 and world.buildings.has(b) and world.buildings[b].get("thin", false)
	if not on:
		_at.x = -1
		return
	var now := Vector3i(b, world.floors.now, v._rev)
	if now.x != _at.x or now.y != _at.y:
		rect = Buildings.rect_of(world.buildings[b])
		var n := rect.get_area()
		_key = Vector3i(rect.position.x, rect.position.y, now.y)
		if not _memory.has(_key):
			var blank := PackedByteArray()
			blank.resize(n)
			_memory[_key] = blank
		_known = _memory[_key]
		_fog.resize(n)
		_fog.fill(-1.0)
		_made.clear()
	if now != _at:
		_at = now
		_map_rooms()
	var me := world.cell_of(p.position)
	here = room_of(me)
	var see := v.sight
	for y in range(maxi(rect.position.y, me.y - REACH), mini(rect.end.y, me.y + REACH + 1)):
		var i := (y - rect.position.y) * rect.size.x + maxi(rect.position.x, me.x - REACH) - rect.position.x
		for x in range(maxi(rect.position.x, me.x - REACH), mini(rect.end.x, me.x + REACH + 1)):
			var want := 1.0
			if see.cell_seen(Vector2i(x, y)):
				_known[i] = 1
				want = 0.0
			elif _known[i] > 0:
				want = KEEP
			var f := _fog[i]
			if f != want:
				_fog[i] = want if f < 0.0 else move_toward(f, want, delta * (6.0 if want < f else 2.6))
				_stale = true
			i += 1
	_memory[_key] = _known


## 그리기 바로 전에: 그 사이에 층이나 건물이 바뀌었으면 이번에는 안 그려요
func check() -> void:
	on = on and _at.x == (world.floors.bid if world.floors.now > 0 else v._open) and _at.y == world.floors.now and world.buildings.has(_at.x)


## 벽과 문을 경계로 방을 나누고, 벽을 대각선마다 모아요
func _map_rooms() -> void:
	var n := rect.get_area()
	_room.resize(n)
	_room.fill(-1)
	_rows.clear()
	_stale = true
	var id := 0
	for y in range(rect.position.y, rect.end.y + 1):
		for x in range(rect.position.x, rect.end.x + 1):
			var c := Vector2i(x, y)
			for k: int in [0, 2]:
				var a := c + WorldMap.DIRS[k]
				if not rect.has_point(c) and not rect.has_point(a):
					continue
				var door := world.door_on(c, WorldMap.DIRS[k])
				if door.x >= 0 or world.edge_of(c) & 1 << k:
					if not _rows.has(x + y):
						_rows[x + y] = []
					_rows[x + y].append([c, k, door])
			if not rect.has_point(c) or _room[_i(c)] >= 0:
				continue
			var queue: Array[Vector2i] = [c]
			_room[_i(c)] = id
			var head := 0
			while head < queue.size():
				var q := queue[head]
				head += 1
				var m := world.edge_of(q)
				for k in 4:
					var nb := q + WorldMap.DIRS[k]
					if m & 1 << k or not rect.has_point(nb) or _room[_i(nb)] >= 0 or world.door_on(q, WorldMap.DIRS[k]).x >= 0:
						continue
					_room[_i(nb)] = id
					queue.append(nb)
			id += 1


## 벽 가까이에 선 몸의 그리는 차례를 살짝 옮겨요: 등 뒤의 벽보다 나중에, 앞의 벽보다 먼저
func nudge(pos: Vector2) -> float:
	var c := world.cell_of(pos)
	if not has(c):
		return 0.0
	var m := world.edge_of(c)
	if m & 15 == 0:
		return 0.0
	var f := pos / WorldMap.TILE - Vector2(c)
	if m & 1 and f.y < 0.5 or m & 4 and f.x < 0.5:
		return 0.4
	return -0.4 if m & 2 and f.y > 0.5 or m & 8 and f.x > 0.5 else 0.0


# ---------------------------------------------------------------- 어둠

func draw_fog() -> void:
	if not on or v._see_all():
		return
	if _veil == null or _stale:
		_stale = false
		_veil = IsoView.Mesh2.new()
		_veil.base = Vector2(v._ox, v._oy)
		var wide := rect.size.x
		var high := rect.size.y
		var dark := PackedFloat32Array()
		dark.resize(_fog.size())
		for i in dark.size():
			dark[i] = _fog[i] if _fog[i] >= 0.0 else (KEEP if _known[i] > 0 else 1.0)
		var i := -1
		for y in high:
			for x in wide:
				i += 1
				var f := dark[i]
				var p := PackedVector2Array([v._iso_t(rect.position.x + x, rect.position.y + y), v._iso_t(rect.position.x + x + 1, rect.position.y + y),
					v._iso_t(rect.position.x + x + 1, rect.position.y + y + 1), v._iso_t(rect.position.x + x, rect.position.y + y + 1)])
				# 같은 방의 옆 칸과 어둠이 다르면 모서리마다 섞어서 부드럽게 이어요
				var id := _room[i]
				var even := true
				for q: int in [i - 1 if x > 0 else i, i + 1 if x < wide - 1 else i, i - wide if y > 0 else i, i + wide if y < high - 1 else i]:
					even = even and (dark[q] == f or _room[q] != id)
				if even:
					if f > 0.02:
						_veil.poly(p, Color(SHADE, f))
					continue
				var cols := PackedColorArray()
				for n in 4:
					var sx: int = [-1, 1, 1, -1][n]
					var sy: int = [-1, -1, 1, 1][n]
					var sum := f
					var many := 1.0
					for o: Vector2i in [Vector2i(sx, 0), Vector2i(0, sy), Vector2i(sx, sy)]:
						if x + o.x >= 0 and x + o.x < wide and y + o.y >= 0 and y + o.y < high and _room[i + o.x + o.y * wide] == id:
							sum += dark[i + o.x + o.y * wide]
							many += 1.0
					cols.append(Color(SHADE, sum / many))
				_veil.poly_c(p, cols)
	else:
		_veil.rebase(Vector2(v._ox, v._oy))
	v._join(_veil)
	v._batch.cols.append_array(_veil.cols)


# ---------------------------------------------------------------- 벽

## 대각선 d에 선 벽과 문
func draw_row(d: int) -> void:
	if not on or not _rows.has(d):
		return
	for e: Array in _rows[d]:
		var c: Vector2i = e[0]
		var a: Vector2i = c + WorldMap.DIRS[e[1]]
		var front := rect.has_point(c)
		var behind := rect.has_point(a)
		# 앞쪽(남동)과 뒤쪽(북서)을 얼마나 알고 있는지
		var lit := maxf(light(c) if front else 0.0, light(a) if behind else 0.0)
		var knows: bool = front and _known[_i(c)] > 0
		if lit < 0.06 and behind and front:
			continue                     # 한 번도 못 본 벽은 있는 줄도 몰라요
		var tall: bool = front and (not behind or knows) and not (behind and room_of(a) == here)
		if tall and room_of(c) != here:
			for j in 3:
				if room_of(a - Vector2i(j, j)) == here and here >= 0:
					tall = false
		_put(c, e[1], e[2], tall, maxf(lit, 0.13))


## 지금 만드는 문의 흔들림, 열린 정도(-1이면 가만히 있음), 상한 정도 (tremor.gd)
var _shake := 0.0
var _turn := -1.0
var _hurt := 0

func _put(c: Vector2i, k: int, door: Vector2i, tall: bool, lit: float) -> void:
	var key := Vector3i(c.x, c.y, k)
	var shut: bool = door.x >= 0 and world.tile_at(door) == "d"
	_shake = v.tremor.at(door) if door.x >= 0 and not v.tremor.live.is_empty() else 0.0
	_turn = v.tremor.turn(door) if door.x >= 0 and not v.tremor.turns.is_empty() else -1.0
	_hurt = v.tremor.scars(door) if shut else 0
	var rev := (32 * _hurt + int(tall) + 2 * int(shut) + 4 * int(door.x >= 0) + 8 * int(v.lift_open == c) + 16 * int(world.broken_doors.has(door))) * 65536 + v._rev
	var made: IsoView.Mesh2 = _made.get(key)
	var moving := _shake != 0.0 or _turn >= 0.0      # 흔들리거나 여닫히는 동안은 프레임마다 새로 만들어요
	if made == null or made.rev != rev or moving:
		made = IsoView.Mesh2.new()
		made.rev = rev if not moving else -1
		made.base = Vector2(v._ox, v._oy)
		v._m = made
		_build(c, k, door, shut, tall)
		v._m = v._batch
		_made[key] = made
	else:
		made.rebase(Vector2(v._ox, v._oy))
	v._join(made)
	v._batch.cols.append_array(made.cols if lit >= 1.0 else made.dimmed(lit))


## 벽 한 토막의 점: u = 벽을 따라 0 ~ 1, w = 벽에서 앞(+)이나 뒤(-)로 나온 정도
func _p(c: Vector2i, k: int, u: float, w: float) -> Vector2:
	return v._iso_t(c.x + u, c.y + w) if k == 0 else v._iso_t(c.x + w, c.y + u)


func _box(c: Vector2i, k: int, u0: float, u1: float, w0: float, w1: float, z0: float, z1: float, col: Color) -> void:
	if k == 0:
		v._slab(c.x + u0, c.y + w0, c.x + u1, c.y + w1, z0, z1, col)
	else:
		v._slab(c.x + w0, c.y + u0, c.x + w1, c.y + u1, z0, z1, col)


func _build(c: Vector2i, k: int, door: Vector2i, shut: bool, tall: bool) -> void:
	var b: Dictionary = world.buildings[v._open]
	var inner: Vector2i = c if rect.has_point(c) else c + WorldMap.DIRS[k]
	var look: Dictionary = v._look_at(inner)
	var plain := v._faded(Buildings.TYPES[b["type"]]["wall"], 0.3, 1.0).lerp(Color("ece8e0"), 0.6)
	var paint := plain if look.is_empty() else Color(String(look["paint"]))
	var cap := (plain if look.is_empty() else Color(String(look["cap"])).lerp(paint, 0.25)).darkened(0.35 if look.is_empty() else 0.0)
	var dim := 0.0 if k == 0 else 0.24        # 동쪽을 보는 면은 그늘이에요
	var h: float = Art.at("inner_0")[2].y if tall else STUB
	var up := Vector2(0, -h)
	var foot := _p(c, k, 0.0 if k == 0 else 1.0, THICK)         # 앞면의 왼쪽 아래
	var slope := 0.5 if k == 0 else -0.5
	var salt := Region._hash(c.x * 3 + 1, c.y * 5 + 2)
	var bare: bool = look.is_empty() or look["wall"] == ""
	var made := [Art.at("inner_%d" % (salt & 3)), paint] if look.is_empty() else Wares.wall(look, salt)
	var art: Array = made[0]
	var tint: Color = made[1].darkened(dim)
	var m := v._m
	var skin: Array = Decor.skin(world, c) if rect.has_point(c) else []
	if not skin.is_empty():
		art = skin
		tint = Color.WHITE.darkened(dim)
		paint = Color(String(Decor.TONE[Decor.of(world, c)["wall"]]))
		cap = paint.darkened(0.4)
	if door.x < 0:
		if tall and c == Interiors.lift_of(b) and (k == 0) == (Interiors.lift_way(b) == Vector2i.DOWN):
			m.face(Art.at("lift_open" if c == v.lift_open else "lift_shut"), foot, slope, 0.0, 0.0, Color.WHITE.darkened(dim + (0.0 if Interiors.lift_works(b) else 0.35)))
		elif tall:
			m.face(art, foot, slope, 0.0, 0.0, tint)
			# 바깥벽에는 안에서도 창문이 보여요
			var pane := Panes.state(world, Vector3i(c.x, c.y, k)) if _at.y == 0 and not world.panes.is_empty() else 0
			if pane > 0 or bare and not rect.has_point(c + WorldMap.DIRS[k]) and salt % 3 == 0:
				m.face(Art.at("inwin_%d" % ([0, 1, 2, 5][salt >> 4 & 3] if pane == 0 else (5 if pane == 3 else (0 if pane == 2 else 4)))), foot, slope, 7.0, 24.0, Color.WHITE.darkened(dim))
				if pane == 2:      # 유리도 창살도 없이 뚫려서 바깥이 그대로 보여요
					var l := foot + Vector2(9.5, 9.5 * slope - 26.5)
					var r := foot + Vector2(22.5, 22.5 * slope - 26.5)
					var sky := Color("a7b0aa").darkened(dim)
					var far := Color("5c5f55").darkened(dim)
					m.poly_c(PackedVector2Array([l - Vector2(0, 25), r - Vector2(0, 25), r - Vector2(0, 9), l - Vector2(0, 9)]), PackedColorArray([sky, sky, far, far]))
					m.poly(PackedVector2Array([l - Vector2(0, 9), r - Vector2(0, 9), r, l]), Color("3d4036").darkened(dim))
			if rect.has_point(c) and not world.decor.is_empty():
				Decor.draw_hung(v, c, k, foot, slope, Color.WHITE.darkened(dim))
		else:
			var end := _p(c, k, 1.0 if k == 0 else 0.0, THICK)
			m.grain(Art.at("rust"), foot + up, end + up, end, foot, paint.darkened(dim + 0.12), c.x * 5 + c.y)
	else:
		_door(c, k, door, shut, tall, foot, slope, art, tint, paint.darkened(dim), look)
	if door.x < 0 or tall:
		# 벽 끝의 좁은 면과 윗면
		var q0 := _p(c, k, 1.0, -THICK)
		var q1 := _p(c, k, 1.0, THICK)
		m.poly(PackedVector2Array([q1 + up, q0 + up, q0, q1]), paint.darkened(0.3 if k == 0 else 0.12))
		m.poly(PackedVector2Array([_p(c, k, -THICK, -THICK) + up, _p(c, k, 1.0 + THICK, -THICK) + up, _p(c, k, 1.0 + THICK, THICK) + up, _p(c, k, -THICK, THICK) + up]), cap)
		if look.has("trim"):
			var glow := Color(String(look["trim"]))
			m.line(_p(c, k, 0.0, THICK) + up, _p(c, k, 1.0, THICK) + up, Color(glow, 0.3), 4.0)
			m.line(_p(c, k, 0.0, THICK) + up, _p(c, k, 1.0, THICK) + up, glow.lightened(0.25), 1.4)


## 벽에 난 문: 문틀, 문짝(닫힘, 열려서 안으로 젖혀짐, 부서짐), 문 위의 벽
func _door(c: Vector2i, k: int, door: Vector2i, shut: bool, tall: bool, foot: Vector2, slope: float, art: Array, tint: Color, paint: Color, look: Dictionary) -> void:
	var m := v._m
	var frame := Color("4a3a2a") if look.is_empty() else Color(String(look["cap"])).lerp(Color("5a4a3a"), 0.4)
	var fit := Doors.of(world, door)
	var kind: String = fit.get("leaf", "")
	var slides := kind == "slide"
	var leaf := Color("767d84") if kind != "" else Color("9a6a3a") if look.is_empty() else Color(String(look.get("trim", look["paint"]))).lerp(Color("7a5a3e"), 0.6)
	var broken := world.broken_doors.has(door)
	var twin: bool = kind == "" and look.get("wall", "") in STEEL_ROOMS      # 두 짝짜리 철문
	if broken:
		leaf = leaf.lerp(Color("4a3a2a"), 0.6)
	var hinge := 0.18
	if tall:
		m.face(art, foot, slope, 0.0, 0.0, tint, 0.0, hinge)
		m.face(art, foot, slope, 32.0 * (1.0 - hinge), 0.0, tint, 1.0 - hinge, 1.0)
		var over := Vector2(0, -DOOR_H)
		var end := foot + Vector2(32, 32.0 * slope)
		m.poly(PackedVector2Array([foot - Vector2(0, art[2].y), end - Vector2(0, art[2].y), end + over, foot + over]), paint)
		m.line(foot + over, end + over, frame, 2.0)
	else:
		_box(c, k, 0.0, hinge, -THICK, THICK, 0.0, STUB, paint)
	if slides and tall and not broken and (not shut or _turn >= 0.0):
		var at := foot + Vector2(6, 6.0 * slope)
		var to := foot + Vector2(26, 26.0 * slope)
		m.poly(PackedVector2Array([at - Vector2(0, DOOR_H), to - Vector2(0, DOOR_H), to, at]), Color(0.05, 0.045, 0.04, 0.3))
		Doors.panel(m, Doors.art(world, door), foot, slope, 6.0, Vector2(20, DOOR_H - 1.0), 0.0, _turn if _turn >= 0.0 else 1.0, true, Color.WHITE.darkened(0.0 if k == 0 else 0.2))
	elif slides and not shut:
		pass
	elif twin and not broken and (_turn >= 0.0 or not shut):
		var open := _turn if _turn >= 0.0 else 1.0
		if tall:
			Tremor.part(m, foot, slope, 6.0, 0.0, open, Color.WHITE.darkened(0.0 if k == 0 else 0.2), false)
		else:
			var wing := (0.5 - hinge) * (1.0 - open * 0.86)
			_box(c, k, hinge, hinge + wing, -0.035, 0.035, 0.0, DOOR_H - 6.0, Color("7a8388"))
			_box(c, k, 1.0 - hinge - wing, 1.0 - hinge, -0.035, 0.035, 0.0, DOOR_H - 6.0, Color("7a8388"))
	elif _turn >= 0.0 and not broken and not slides:
		_swing(c, k, hinge, tall, leaf, look, kind)
	elif shut:
		var face := Color.WHITE.darkened(0.0 if k == 0 else 0.2)
		if tall:
			var e := Art.at("door_" + ("steel" if look.get("wall", "") in STEEL_ROOMS else "home"))
			if kind != "":
				if _shake != 0.0:
					m.face(e, foot, slope, 6.0, 0.0, Color(0.03, 0.03, 0.04))
				Doors.panel(m, Doors.art(world, door), foot, slope, 6.0, e[2], _shake, 0.0, false, face)
			elif _shake != 0.0:
				m.face(e, foot, slope, 6.0, 0.0, Color(0.03, 0.03, 0.04))
				Tremor.leaf(m, e, foot, slope, 6.0, _shake, 0.0, face)
			else:
				m.face(e, foot, slope, 6.0, 0.0, face)
			if _hurt > 0:
				var size: Vector2 = e[2]
				var shake := _shake
				Tremor.cracks(m, _hurt, door.x * 7 + door.y, func(u: float, z: float) -> Vector2:
					return foot + Vector2(6.0 + u * size.x, (6.0 + u * size.x) * slope - z * size.y + shake * 2.1 * u))
		else:
			var push := _shake * 0.045
			_box(c, k, hinge, 1.0 - hinge, -0.035 + push, 0.035 + push, 0.0, DOOR_H - 6.0, leaf)
			if _hurt > 0:
				Tremor.cracks(m, _hurt, door.x * 7 + door.y, func(u: float, z: float) -> Vector2:
					return _p(c, k, lerpf(hinge, 1.0 - hinge, u), 0.035 + push) - Vector2(0, z * (DOOR_H - 6.0)))
	elif not broken:
		_box(c, k, hinge, hinge + 0.07, 0.0, 0.62, 0.0, DOOR_H if tall else DOOR_H - 6.0, leaf)
	if tall and not fit.is_empty() and not broken:
		Doors.extras(m, fit, foot, slope, 6.0, Art.at("door_home")[2], _shake, shut, Color.WHITE.darkened(0.0 if k == 0 else 0.2))
	if not tall:
		_box(c, k, 1.0 - hinge, 1.0, -THICK, THICK, 0.0, STUB, paint)


## 열리거나 닫히는 중인 문짝: 경첩을 축으로 돌아요
func _swing(c: Vector2i, k: int, hinge: float, tall: bool, tone: Color, look: Dictionary, kind := "") -> void:
	var a := _turn * PI * 0.5
	var u := hinge + 0.64 * cos(a)
	var w := 0.62 * sin(a)
	var up := Vector2(0, -(DOOR_H if tall else DOOR_H - 6.0))
	var p := _p(c, k, hinge, 0.0)
	var q := _p(c, k, u, w)
	var shade := 0.2 * sin(a) + (0.0 if k == 0 else 0.12)
	if tall:
		var e := Art.at("own_leaf_" + kind if kind != "" else "door_" + ("steel" if look.get("wall", "") in STEEL_ROOMS else "home"))
		var size: Vector2 = e[2]
		v._m.quad(e, PackedVector2Array([p + up, q + up, q, p]), PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), Color.WHITE.darkened(shade))
	else:
		v._m.poly(PackedVector2Array([p + up, q + up, q, p]), tone.darkened(shade))
	v._m.line(q + up, q, tone.darkened(0.45), 2.2)
	v._m.line(p + up, q + up, tone.lightened(0.15), 1.8)
