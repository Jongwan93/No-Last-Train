class_name Sunshine
extends Node
## 해와 그림자. 해는 아침부터 저녁까지 하늘을 돌아서, 그림자가 아침저녁에는 길게 눕고 한낮에는 짧아져요.
## 건물, 나무, 담, 가로등의 그림자는 절반 크기의 그림(SubViewport) 하나에 새까맣게 모아 그린 다음 한꺼번에 옅게 얹어요.
## 그래야 그림자끼리 겹친 데가 더 까매지지 않고 가장자리도 부드러워요. 사람의 그림자는 iso_view.gd가 몸 모양 그대로 눕혀서 그려요.
## 밤에는 가까운 등불이 해를 대신해서, 사람의 그림자가 등불의 반대쪽으로 뻗어요.

const UP := 39.2                  # 화면에서 이만큼 솟은 것이 한 칸 높이예요 (45도로 놓고 30도로 내려다보는 그림)
const LOWEST := 0.36              # 해가 뜨고 질 때의 높이 (라디안)
const HIGHEST := 1.05             # 한낮의 높이
const FARTHEST := 8.0             # 건물 그림자가 닿는 가장 먼 거리 (칸). 도심이 온종일 그늘에 잠기지 않게
const EVERY := 60.0               # 해가 이만큼 움직일 때마다 그림자를 다시 만들어요 (초)

var view: IsoView
var world: WorldMap
var clock := 0.0                  # 그날 아침부터 흐른 시간 (main.gd가 넣어요)
var force := 0.0                  # 그림자의 짙기 (0 = 없음)
var way := Vector2(1, 0)          # 한 칸 높이의 것이 드리우는 그림자 (칸)
var lean := Vector2(1, 0)         # 화면에서 1픽셀 솟은 것의 그림자가 가는 자리 (픽셀)
var lamps: Array[Array] = []      # 지금 켜져 있는 등불: [화면 좌표, 닿는 거리(픽셀), 세기] (main.gd가 넣어요)

var _mask: SubViewport
var _root: Node2D
var _cut: Node2D
var _cast := {}                   # 구역 → 그림자 모양
var _step := -1


## 구역 하나의 그림자들
class Cast extends Node2D:
	var mesh := IsoView.Mesh2.new()
	var base := Vector2.ZERO
	var step := -1
	var rev := -1
	var set_up := -1                # 그때 세워 둔 장애물과 시설의 수
	var row := 0                    # 나무와 담은 몇째 줄까지 만들었는지
	var next: IsoView.Mesh2 = null
	func _draw() -> void:
		mesh.draw_on(get_canvas_item())


func _ready() -> void:
	_mask = SubViewport.new()
	_mask.transparent_bg = true
	_mask.disable_3d = true
	_mask.size = Vector2i(960, 540)
	_mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mask)
	_root = Node2D.new()
	_root.material = view.material
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mask.add_child(_root)
	_cut = Node2D.new()                # 들어가 있는 건물의 바닥은 도려내요
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; render_mode unshaded, blend_disabled; void fragment() { COLOR = vec4(0.0); }"
	_cut.material = ShaderMaterial.new()
	_cut.material.shader = sh
	_cut.z_index = 1
	_mask.add_child(_cut)
	world.sector_unloaded.connect(_drop)


func _drop(key: Vector2i) -> void:
	if _cast.has(key):
		_cast[key].queue_free()
		_cast.erase(key)


## 해가 하늘을 얼마나 돌았는지: 0 = 아침, 1 = 저녁
func turn() -> float:
	return clampf(clock / DayCycle.DAY_LEN, 0.0, 1.0)


## 아침저녁의 금빛 (0 ~ 1). 화면의 색을 맞추는 데 써요 (mood.gd)
func gold() -> float:
	var u := turn()
	return maxf(1.0 - smoothstep(0.0, 0.2, u), smoothstep(0.72, 1.0, u)) * (1.0 - 0.8 * world.rain)


func update(now: float) -> void:
	clock = now
	var u := turn()
	var high := lerpf(LOWEST, HIGHEST, sin(u * PI))
	var far := minf(1.0 / tan(high), 2.7)
	# 그림에는 왼쪽에서 비치는 빛이 구워져 있어요. 그래서 그림자는 늘 오른쪽으로 눕고, 아침에는 앞으로 저녁에는 뒤로 돌아요
	way = Vector2.from_angle(lerpf(0.12, -1.0, u)) * far
	lean = Vector2((way.x - way.y) * WorldMap.ISO_W * 0.5, (way.x + way.y) * WorldMap.ISO_H * 0.5) / UP
	force = 0.0 if world.deep or world.aboard else (1.0 - world.darkness) * lerpf(1.0, 0.22, clampf(world.rain * 1.6 + world.fog * 0.8, 0.0, 1.0))
	_step = int(clock / EVERY)


## 땅을 다 그린 다음, 서 있는 것들을 그리기 전에 얹어요
func draw(v: IsoView) -> void:
	if force < 0.02 or not Art.ready():
		_mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var want := Vector2i(v.get_viewport_rect().size * 0.5)
	if want != _mask.size and want.x > 8 and want.y > 8:
		_mask.size = want
	var see := v._view
	var k := Vector2(_mask.size) / see.size
	_mask.canvas_transform = Transform2D(Vector2(k.x, 0), Vector2(0, k.y), -see.position * k)
	_mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	var at := Vector2(v._ox, v._oy)
	var until := Time.get_ticks_usec() + 1500
	var real := Rect2(see.position + at, see.size)
	for key: Vector2i in world._sectors:
		var box := Rect2((key.x - key.y - 1) * 2048.0, (key.x + key.y) * 1024.0, 4096.0, 2048.0)
		var c: Cast = _cast.get(key)
		if key.y < 0 or not real.grow(520.0).intersects(box):
			if c != null:
				c.visible = false
			continue
		if c == null:
			c = Cast.new()
			c.use_parent_material = true
			c.base = Vector2((key.x - key.y) * 2048.0, (key.x + key.y) * 1024.0)
			_root.add_child(c)
			_cast[key] = c
			_make(v, key, c, 0)
		elif c.next != null or c.step != _step or c.rev != v._rev or c.set_up != _set_up():
			if Time.get_ticks_usec() < until:
				_make(v, key, c, until)
		c.visible = true
		c.position = c.base - at
	RenderingServer.canvas_item_clear(_cut.get_canvas_item())
	if v._open >= 0 and world.floors.now == 0 and world.buildings.has(v._open):
		var r := Buildings.rect_of(world.buildings[v._open])
		RenderingServer.canvas_item_add_polygon(_cut.get_canvas_item(), PackedVector2Array([v._iso_t(r.position.x, r.position.y), v._iso_t(r.end.x, r.position.y), v._iso_t(r.end.x, r.end.y), v._iso_t(r.position.x, r.end.y)]), PackedColorArray([Color.BLACK]))
	# 네 번 조금씩 비켜 얹어서 가장자리를 흐려요
	var dim := Color(0.05, 0.07, 0.16, 1.0 - pow(1.0 - 0.5 * force, 0.25))
	for by: Vector2 in [Vector2(-1.4, -0.7), Vector2(1.4, -0.7), Vector2(-1.4, 0.7), Vector2(1.4, 0.7)]:
		v.draw_texture_rect(_mask.get_texture(), Rect2(see.position + by, see.size), false, dim)


## 구역 하나의 그림자를 만들어요. until이 지나면 멈췄다가 다음 프레임에 이어서 해요
func _make(v: IsoView, key: Vector2i, c: Cast, until: int) -> void:
	var ox := v._ox
	var oy := v._oy
	v._ox = c.base.x
	v._oy = c.base.y
	var sec: Sector = world._sectors[key]
	if c.next == null:
		c.next = IsoView.Mesh2.new()
		c.row = 0
		c.step = _step
		c.rev = v._rev
		c.set_up = _set_up()
		for id: int in world.buildings:
			var b: Dictionary = world.buildings[id]
			if int(b["x"]) >> 6 == key.x and int(b["y"]) >> 6 == key.y:
				_block(v, c.next, Buildings.rect_of(b))
		_mine(v, c.next, key)
	if not sec.busy_known:
		sec.find_busy()
	while c.row < sec.busy.size():
		var d := c.row
		c.row += 1
		for x in sec.busy[d]:
			_stand(v, c.next, key * 64 + Vector2i(x, d - x))
		if until > 0 and Time.get_ticks_usec() > until:
			v._ox = ox
			v._oy = oy
			return
	v._ox = ox
	v._oy = oy
	c.mesh = c.next
	c.next = null
	c.queue_redraw()


## 네모난 건물의 그림자: 땅에 놓인 자리와 지붕이 눕는 자리를 함께 감싸요
func _block(v: IsoView, m: IsoView.Mesh2, r: Rect2i) -> void:
	var floors := world.roof_of(r.position + r.size / 2)
	if floors <= 0 or floors >= 200:
		return
	var s := (way * WorldMap.height_of(floors) / UP).limit_length(FARTHEST)
	_hull(v, m, Rect2(r), s)


## 내가 지은 것의 그림자: 지붕은 칸마다, 벽과 담은 변마다
func _mine(v: IsoView, m: IsoView.Mesh2, key: Vector2i) -> void:
	var tall := (way * WorldMap.LOW_H / UP).limit_length(FARTHEST)
	for cell: Vector2i in world.slabs:
		if cell.x >> 6 == key.x and cell.y >> 6 == key.y and world.slabs[cell].has("roof"):
			_hull(v, m, Rect2(cell, Vector2.ONE), tall)
	for e: Vector3i in world.built:
		if e.x >> 6 != key.x or e.y >> 6 != key.y:
			continue
		var id: String = world.built[e]["id"]
		if id in ["mesh", "gate", "draw"]:
			continue                      # 그물과 살문은 그림자가 거의 없어요
		var up := lean * (WorldMap.LOW_H if id in ["wall", "window", "door", "shutter"] else 34.0)
		var a := v._iso_t(e.x, e.y)
		var b := v._iso_t(e.x + 1, e.y) if e.z == 0 else v._iso_t(e.x, e.y + 1)
		m.poly(PackedVector2Array([a, b, b + up, a + up]), Color.BLACK)
	for cell: Vector2i in world.snares:
		if cell.x >> 6 == key.x and cell.y >> 6 == key.y:
			Snares.cast(v, m, cell, lean)
	for cell: Vector2i in world.facilities:
		if cell.x >> 6 == key.x and cell.y >> 6 == key.y:
			Sentry.cast(v, m, cell, world.facilities[cell], lean)


func _set_up() -> int:
	return world.snares.size() * 4096 + world.facilities.size()


## 네모를 s만큼 끌고 간 자리 (s.x는 늘 0보다 커요)
func _hull(v: IsoView, m: IsoView.Mesh2, r: Rect2, s: Vector2) -> void:
	var a := r.position
	var b := r.end
	var p: Array[Vector2]
	if s.y >= 0.0:
		p = [a, Vector2(b.x, a.y), Vector2(b.x, a.y) + s, b + s, Vector2(a.x, b.y) + s, Vector2(a.x, b.y)]
	else:
		p = [a, a + s, Vector2(b.x, a.y) + s, b + s, b, Vector2(a.x, b.y)]
	var out := PackedVector2Array()
	for q in p:
		out.append(v._iso_t(q.x, q.y))
	m.poly(out, Color.BLACK)


## 나무, 담, 가로등
func _stand(v: IsoView, m: IsoView.Mesh2, cell: Vector2i) -> void:
	var t := world.tile_at(cell)
	var foot := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	match t:
		"t", "k":
			var look := v._tree_look(cell)
			if not look.is_empty():
				lay(m, look[0], foot, lean, Color.BLACK, look[2])
		"F":
			var high := 66.0 if world.plan != null and world.plan.ports.has(Vector2i(cell.x >> 6, cell.y >> 6)) else 29.0
			if high > 60.0:
				return                    # 쇠그물은 그림자가 거의 없어요
			for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				if "FBJ".contains(world.tile_at(cell + d)):
					var e := v._iso_t(cell.x + 0.5 + d.x * 0.5, cell.y + 0.5 + d.y * 0.5)
					m.poly(PackedVector2Array([foot, e, e + lean * high, foot + lean * high]), Color.BLACK)
		"l":
			var up := float(v.street_look(cell).get("up", 84.0))
			m.line(foot, foot + lean * up, Color.BLACK, 3.0)
			m.poly(v._ellipse(foot + lean * up, 7.0, 4.0), Color.BLACK)


## 서 있는 그림을 땅에 눕혀요. by = 1픽셀 솟은 것이 가는 자리. 몸의 너비는 그림자가 눕는 쪽과 직각으로 놓여요
static func lay(m: IsoView.Mesh2, e: Array, foot: Vector2, by: Vector2, col: Color, k := 1.0) -> void:
	m.pad()
	var way := Vector2(by.x / 32.0 + by.y / 16.0, by.y / 16.0 - by.x / 32.0).normalized()      # 칸 좌표에서 눕는 쪽
	var wide := Vector2((-way.y - way.x) * 32.0, (way.x - way.y) * 16.0) / 45.25
	if wide.x < 0.0 or absf(wide.x) < 0.02 and wide.y < 0.0:
		wide = -wide
	var x0: float = -e[3].x * k
	var x1: float = x0 + e[2].x * k
	var top: float = e[3].y * k                  # 발에서 머리까지
	var low: float = top - e[2].y * k            # 발보다 아래로 내려온 만큼 (0보다 작아요)
	var a := foot + wide * x0 + by * top
	var b := foot + wide * x1 + by * top
	var c := foot + wide * x1 + by * low
	var d := foot + wide * x0 + by * low
	var u: Vector2 = e[0]
	var w: Vector2 = u + e[1]
	m.pts.append_array([a, b, c, a, c, d])
	m.uvs.append_array([u, Vector2(w.x, u.y), w, u, w, Vector2(u.x, w.y)])
	m.cols.append_array([col, col, col, col, col, col])


## 창으로 비껴 든 햇살: 바깥벽의 창마다 바닥에 창살 무늬의 볕이 놓이고, 창에서 바닥까지 옅은 빛줄기가 서요
func beams(v: IsoView, r: Rect2i, id: int) -> void:
	if force < 0.08 or not Art.ready() or not world.buildings.has(id):
		return
	var warm := Color(1.0, 0.9, 0.68).lerp(Color(1.0, 0.72, 0.4), gold())
	var walls := [[Vector2i(-1, 0), way.x], [Vector2i(0, -1), way.y], [Vector2i(0, 1), -way.y]]
	for w: Array in walls:
		if w[1] < 0.12:
			continue
		var out: Vector2i = w[0]
		var n := r.size.y if out.x != 0 else r.size.x
		for i in n:
			var c := Vector2i(r.position.x, r.position.y + i) if out.x != 0 else Vector2i(r.position.x + i, r.position.y if out.y < 0 else r.end.y - 1)
			# 안에서 창문이 보이는 자리와 같은 셈이에요 (rooms.gd의 _build)
			if Region._hash(c.x * 3 + 1, c.y * 5 + 2) % 3 != 0 or world.tile_at(c) == "w" or world.floors.now == 0 and world.roof_of(c + out) > 0:
				continue
			var along := Vector2(absi(out.y), absi(out.x))
			var from := Vector2(c) + Vector2(maxi(0, out.x), maxi(0, out.y)) + along * 0.22
			var near := way.limit_length(1.7) * 0.4
			var far := way.limit_length(1.7) * 1.9
			var land := Vector2i((from + along * 0.28 + (near + far) * 0.5).floor())
			if not r.has_point(land) or world.tile_at(land) == "w" or world.tile_at(Vector2i((from + along * 0.28 + near * 0.6).floor())) == "w":
				continue
			var a := 0.62 * force
			for px in 2:
				for py in 2:
					var u := along * (0.02 + px * 0.29)
					var z0 := near.lerp(far, 0.03 + py * 0.5)
					var z1 := near.lerp(far, 0.47 + py * 0.5)
					var p := from + u
					var q := from + u + along * 0.25
					var hot := Color(warm, a * (1.0 - 0.45 * py))
					var cool := Color(warm, a * (0.62 - 0.5 * py))
					v._m.poly_c(PackedVector2Array([v._iso_t2(p + z0), v._iso_t2(q + z0), v._iso_t2(q + z1), v._iso_t2(p + z1)]), PackedColorArray([hot, hot, cool, cool]))
			var sill := Vector2(0, -24.0)
			var top := Vector2(0, -54.0)
			var s0 := v._iso_t2(from)
			var s1 := v._iso_t2(from + along * 0.56)
			var g := Color(warm, 0.13 * force)
			var o := Color(warm, 0.02 * force)
			v._m.poly_c(PackedVector2Array([s0 + top, s1 + top, v._iso_t2(from + along * 0.56 + far), v._iso_t2(from + far)]), PackedColorArray([g, g, o, o]))
			v._m.poly_c(PackedVector2Array([s0 + sill, s0 + top, v._iso_t2(from + far), v._iso_t2(from + near)]), PackedColorArray([g, g, o, o]))


## 이 자리가 건물 그늘에 든 정도 (0 ~ 1). pos = 게임 좌표
func shade_at(pos: Vector2) -> float:
	if force < 0.02:
		return 0.0
	var at := pos / WorldMap.TILE
	var far := way.length()
	var dir := way / far
	for i in range(1, 11):
		var d := 0.5 + 0.75 * i
		if d > FARTHEST:
			break
		var n := world.roof_of(Vector2i((at - dir * d).floor()))
		if n > 0 and n < 200 and WorldMap.height_of(n) / UP * far > d:
			return force
	return 0.0


## 그 자리에 서 있는 사람의 그림자들: [눕는 쪽(픽셀), 짙기]
func casts(pos: Vector2, shade: float) -> Array[Array]:
	var out: Array[Array] = []
	if force > 0.02:
		var a := 0.42 * force * (1.0 - shade)
		if a > 0.03:
			out.append([lean, a])
	if world.darkness < 0.05 and not world.deep:
		return out
	# 밤: 가장 세게 비치는 등불 둘
	var here := world.iso(pos)
	var best: Array[Array] = []
	for l: Array in lamps:
		var gap: Vector2 = (here - l[0]) * Vector2(1.0, 1.7)
		var d := gap.length()
		if d > l[1] or d < 8.0:
			continue
		var a: float = 0.55 * l[2] * (1.0 - d / l[1]) * smoothstep(8.0, 40.0, d)
		best.append([a, gap.normalized() * clampf(d / 95.0, 0.25, 2.0) * Vector2(1.0, 0.55)])
	best.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	for i in mini(2, best.size()):
		if best[i][0] > 0.04:
			out.append([best[i][1], minf(0.5, best[i][0])])
	return out
