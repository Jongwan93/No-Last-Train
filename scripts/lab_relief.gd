class_name LabRelief
extends Relief
## 연구소 들머리의 깊이: 아파트 비상계단처럼 좁은 층계참마다 꺾이며 땅속 깊이 내려가는 계단통.
## 틀은 relief.gd와 같고, 자리는 lab.gd의 pad(층계참)와 leg(계단 한 줄)가 정해요.
## 들머리 구역에 들어가 있는 동안만 world.relief로 써요 (world.gd의 focus).
## 모든 계단이 보는 쪽으로 내려가서 땅이 땅을 가리지 않아요. 지도에서는 비스듬히 뻗지만 화면에서는 바로 아래로 쌓여요.

const S := 64
const SLAB := 13.0                     # 계단 판의 두께 (화면의 픽셀)
const DADO := 25.0                     # 벽 아래쪽에 다른 색을 칠한 높이
const NICHE := 72.0                    # 맨 밑 방의 벽 높이
const RISERS := 3                      # 한 칸의 디딤판
## 연구소마다 다른 칠: [벽 아래쪽, 벽 위쪽, 바닥]
const PAINT: Array[Array] = [["55806a", "c3cdbf", "8f978f"], ["93523f", "d3c8b6", "978f86"], ["6b5a86", "cfcbd6", "8f8d99"], ["a07a30", "d0cab6", "95918a"], ["3b5478", "b4c3cf", "838d98"]]

static var _near := PackedByteArray()  # 칸마다 가장 가까운 자리: 0 초소, 1~ 층계참, 101~ 계단, 200 맨 밑
static var _on := PackedByteArray()    # 그 자리의 위인지 (아니면 허공)

var o := Vector2i.ZERO
var theme := 0
var _walls: Array[IsoView.Mesh2] = []
var _parts: Array[IsoView.Mesh2] = []
var _boxes := {}                       # 조각 → 화면에서의 네모


func _init(key: Vector2i, look := 0) -> void:
	super({"at": key, "size": Vector2i.ONE})
	o = key * S
	theme = look
	top = Lab.DEPTH
	_map()


static func _map() -> void:
	if not _near.is_empty():
		return
	var near := PackedByteArray()
	var on := PackedByteArray()
	near.resize(S * S)
	on.resize(S * S)
	var spots: Array[Array] = [[200, Lab.FOYER]]
	for j in Lab.FLIGHTS + 1:
		spots.append([1 + j, Lab.pad(j)])
	for n in range(1, Lab.FLIGHTS + 1):
		spots.append([100 + n, Lab.leg(n)])
	for y in range(Lab.STAIR.y, S):
		for x in S:
			var far := INF
			for e: Array in spots:
				var r: Rect2i = e[1]
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_squared_to(p.clamp(Vector2(r.position), Vector2(r.end)))
				if d < far:
					far = d
					near[y * S + x] = e[0]
			on[y * S + x] = int(far == 0.0)
	_on = on
	_near = near


## 이 칸(구역 안)이 계단이나 층계참 위인지
static func on_path(x: int, y: int) -> bool:
	_map()
	return x >= 0 and y >= 0 and x < S and y < S and _on[y * S + x] == 1


## 자리 id의 (x, y)에서의 높이. 자리 밖이면 가장 가까운 끝의 높이
static func height(id: int, x: float, y: float) -> float:
	if id == 0:
		return Lab.DEPTH
	if id == 200:
		return 0.0
	if id < 100:
		return Lab.DEPTH - Lab.FALL * (id - 1)
	var n := id - 100
	var r := Lab.leg(n)
	var t := clampf(x - r.position.x if n & 1 else y - r.position.y, 0.0, Lab.RUN)
	return Lab.DEPTH - Lab.FALL * (n - 1 + t / Lab.RUN)


func grid() -> PackedFloat32Array:
	if not _h.is_empty():
		return _h
	_lock.lock()
	if _h.is_empty():
		var made := PackedFloat32Array()
		made.resize((S + 1) * (S + 1))
		for y in S + 1:
			for x in S + 1:
				made[y * (S + 1) + x] = _of(x, y)
		_h = made
	_lock.unlock()
	return _h


func _of(x: float, y: float) -> float:
	if y <= Lab.STAIR.y:
		return Lab.DEPTH
	return height(_near[mini(int(y), S - 1) * S + clampi(int(x), 0, S - 1)], x, y)


func at(x: float, y: float) -> float:
	x -= rect.position.x
	y -= rect.position.y
	return 0.0 if x <= 0.0 or y <= 0.0 or x >= S or y >= S else _of(x, y)


## 화면의 한 점이 어느 자리 위인지 찾아서 그 높이를 돌려줘요. 허공이면 가장 가까운 자리
func under(screen: Vector2) -> float:
	var base := Vector2((o.x - o.y) * WorldMap.ISO_W * 0.5, (o.x + o.y) * WorldMap.ISO_H * 0.5)
	var u := (screen.x - base.x) / (WorldMap.ISO_W * 0.5)       # x - y
	var v := screen.y - base.y
	var best := Lab.DEPTH
	var y0 := ((v + Lab.DEPTH) / (WorldMap.ISO_H * 0.5) - u) * 0.5
	if y0 <= Lab.STAIR.y:
		return best                    # 초소의 바닥
	var far := y0 - Lab.STAIR.y
	var ids: Array[int] = [200]
	for j in Lab.FLIGHTS + 1:
		ids.append(1 + j)
		if j > 0:
			ids.append(100 + j)
	var slope := Lab.FALL / Lab.RUN
	for id in ids:
		var h := height(id, 0.0, 0.0)
		var r := Lab.FOYER if id == 200 else (Lab.pad(id - 1) if id < 100 else Lab.leg(id - 100))
		var p := Vector2.ZERO
		if id > 100 and id < 200:
			# 비탈: 높이가 자리에 따라 달라져서 한 번에 풀어요
			var from := float(r.position.x if id & 1 else r.position.y)
			var w := (v + (u if id & 1 else -u) * 16.0 + h + slope * from) / (32.0 + slope)
			h -= slope * clampf(w - from, 0.0, Lab.RUN)
			p = Vector2(w, w - u) if id & 1 else Vector2(w + u, w)
		else:
			var b := (v + h) / (WorldMap.ISO_H * 0.5)
			p = Vector2((b + u) * 0.5, (b - u) * 0.5)
		var d := p.distance_to(p.clamp(Vector2(r.position), Vector2(r.end)))
		if d < far:
			far = d
			best = h
	return best


func pace(_p: Vector2, _dir: Vector2) -> float:
	return 1.0


func sheer(_c: Vector2i) -> bool:
	return false                       # 난간이 막아요


## 계단통 안인지. 뻥 뚫려 있어서 위아래가 다 보여요 (iso_view.gd의 그늘)
func open(c: Vector2i) -> bool:
	return rect.has_point(c) and c.y - o.y >= Lab.STAIR.y


# ---------------------------------------------------------------- 그리기

func paint(_v: IsoView, _x: int, _y: int) -> void:
	pass                               # 칸마다 그리지 않고 show가 통째로 그려요


## 땅 바로 다음에: 벽을 다 그린 뒤에 계단을 위에서부터
func show(v: IsoView) -> void:
	if _parts.is_empty():
		_build(v)
	for made: IsoView.Mesh2 in _walls + _parts:
		var box: Rect2 = _boxes[made]
		if not v._view.intersects(Rect2(box.position - Vector2(v._ox, v._oy), box.size)):
			continue
		made.rebase(Vector2(v._ox, v._oy))
		v._join(made)
		v._batch.cols.append_array(made.cols)


func _open_mesh(v: IsoView) -> void:
	v._m = IsoView.Mesh2.new()
	v._m.base = Vector2(v._ox, v._oy)


func _close(v: IsoView, into: Array[IsoView.Mesh2]) -> void:
	var made := v._m
	made.pad()
	if made.pts.is_empty():
		return
	var box := Rect2(made.pts[0], Vector2.ZERO)
	for p in made.pts:
		box = box.expand(p)
	_boxes[made] = Rect2(box.position + made.base, box.size)
	into.append(made)


func _p(v: IsoView, x: float, y: float, h: float) -> Vector2:
	x += o.x
	y += o.y
	return Vector2((x - y) * WorldMap.ISO_W * 0.5 - v._ox, (x + y) * WorldMap.ISO_H * 0.5 - h - v._oy)


## n째 계단이 붙은 벽의 한 점: t = 계단이 시작되는 데서 잰 칸, z = 그 자리 바닥에서의 높이
func _q(v: IsoView, n: int, t: float, z: float) -> Vector2:
	var r := Lab.leg(n)
	var h := Lab.DEPTH - Lab.FALL * (n - 1 + minf(t, Lab.RUN) / Lab.RUN) + z
	if n > Lab.FLIGHTS:
		h = z
	return _p(v, r.position.x + t, r.position.y, h) if n & 1 else _p(v, r.position.x, r.position.y + t, h)


## 그 자리에서 바로 위를 지나는 계단 판까지의 높이
static func _gap(n: int, t: float) -> float:
	var rise := Lab.FALL * minf(t, Lab.RUN) / Lab.RUN
	if n == 1:
		return rise
	if n > Lab.FLIGHTS:
		return maxf(t * 32.0 + rise - SLAB, 0.0) if t <= Lab.RUN + 2.0 else NICHE
	return maxf(t * 32.0 + rise * 2.0 - SLAB, 0.0)


func _build(v: IsoView) -> void:
	var keep := v._m
	var ox := v._ox
	var oy := v._oy
	v._ox = roundf((o.x - o.y) * WorldMap.ISO_W * 0.5)
	v._oy = roundf((o.x + o.y) * WorldMap.ISO_H * 0.5)
	_open_mesh(v)
	_shaft(v)
	_close(v, _walls)
	for n in range(1, Lab.FLIGHTS + 2):
		_open_mesh(v)
		_wall(v, n)
		_close(v, _walls)
	for j in Lab.FLIGHTS + 1:
		_open_mesh(v)
		if j > 0:
			_steps(v, j)
		if j < Lab.FLIGHTS:
			_pad(v, j)
		_close(v, _parts)
	_open_mesh(v)
	_foyer(v)
	_close(v, _parts)
	v._ox = ox
	v._oy = oy
	v._m = keep


## 계단통을 세로로 자른 자리: 양옆의 두꺼운 콘크리트와 그 너머의 바위
func _shaft(v: IsoView) -> void:
	var a := Lab.pad(0)
	var low := Lab.pad(Lab.FLIGHTS)
	var left := _p(v, a.position.x, a.end.y, Lab.DEPTH)
	var right := _p(v, Lab.pad(1).end.x, a.position.y, Lab.DEPTH)
	var foot := _p(v, low.position.x, low.end.y, 0.0).y
	for side: float in [-1.0, 1.0]:
		var x := left.x if side < 0.0 else right.x
		var y0 := left.y if side < 0.0 else right.y
		var y1 := foot + 10.0 if side < 0.0 else _p(v, low.end.x + 4, low.position.y, NICHE).y
		var out := x + side * 15.0
		var far := out + side * 90.0
		v._m.poly_c(PackedVector2Array([Vector2(out, y0), Vector2(far, y0), Vector2(far, y1), Vector2(out, y1)]),
			PackedColorArray([Color("2c2824"), Color("2c282400"), Color("2c282400"), Color("2c2824")]))
		var y := y0
		var i := 0
		while y < y1:                     # 이어 부은 자리마다 금이 가고 색이 조금씩 달라요
			var e := minf(y + 46.0, y1)
			var tone := Color("8d8f8a").darkened(0.05 * (Region._hash(i, int(side) + 3) % 4) + 0.12 * (y - y0) / (y1 - y0))
			v._m.grain(Art.at("rust"), Vector2(minf(x, out), y), Vector2(maxf(x, out), y), Vector2(maxf(x, out), e), Vector2(minf(x, out), e), tone, i * 7)
			v._m.line(Vector2(x, y), Vector2(out, y), Color(0, 0, 0, 0.3), 1.2)
			y = e
			i += 1
		v._m.line(Vector2(x, y0), Vector2(x, y1), Color("c2c6be"), 2.0)
		v._m.line(Vector2(out, y0), Vector2(out, y1), Color(0, 0, 0, 0.55), 2.0)
		for k in 2:                       # 콘크리트에 박힌 전선관
			var at := lerpf(x, out, 0.35 + 0.3 * k)
			v._m.line(Vector2(at, y0), Vector2(at, y1), Color("5b6064") if k else Color("7a5b46"), 2.4)


## 벽에 난 네모
func _pane(v: IsoView, n: int, t0: float, t1: float, z0: float, z1: float, c: Color) -> void:
	v._m.poly(PackedVector2Array([_q(v, n, t0, z1), _q(v, n, t1, z1), _q(v, n, t1, z0), _q(v, n, t0, z0)]), c)


func _wall(v: IsoView, n: int) -> void:
	var m := v._m
	var paint: Array = PAINT[theme]
	var dark := 0.0 if n & 1 else 0.17                 # 동쪽을 보는 벽은 그늘이에요
	var deep := 0.16 * n / Lab.FLIGHTS
	var low := Color(String(paint[0])).darkened(dark + deep)
	var high := Color(String(paint[1])).darkened(dark + deep)
	var wide := 6.0 if n > Lab.FLIGHTS else Lab.RUN + 2.0
	var k := 0.0
	while k < wide:
		var e := k + 0.5
		var g0 := _gap(n, k)
		var g1 := _gap(n, e)
		if k >= Lab.RUN + 2.0:
			g0 = NICHE                    # 계단통 밖으로 나온 낮은 방의 벽
		var tint := high.darkened(0.02 * (Region._hash(n, int(k)) % 3))
		m.grain(Art.at("rust"), _q(v, n, k, g0), _q(v, n, e, g1), _q(v, n, e, 0.0), _q(v, n, k, 0.0), tint.lightened(0.12), n * 5 + int(k * 2.0))
		m.poly(PackedVector2Array([_q(v, n, k, minf(g0, DADO)), _q(v, n, e, minf(g1, DADO)), _q(v, n, e, 0.0), _q(v, n, k, 0.0)]), Color(low, 0.88))
		if g0 > DADO:
			m.line(_q(v, n, k, DADO), _q(v, n, e, DADO), low.darkened(0.35), 1.6)
		# 위 계단 밑의 그늘과 벽 밑의 때
		m.poly_c(PackedVector2Array([_q(v, n, k, g0), _q(v, n, e, g1), _q(v, n, e, maxf(g1 - 58.0, 0.0)), _q(v, n, k, maxf(g0 - 58.0, 0.0))]),
			PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		m.poly_c(PackedVector2Array([_q(v, n, k, minf(9.0, g0)), _q(v, n, e, minf(9.0, g1)), _q(v, n, e, 0.0), _q(v, n, k, 0.0)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.03, 0.02, 0.4), Color(0.03, 0.03, 0.02, 0.4)]))
		# 반듯하게 이어 부은 자리: 계단이 기울어도 이 금은 늘 수평이라 곧게 선 벽으로 보여요
		var base := -Lab.FALL * minf(k, Lab.RUN) / Lab.RUN
		var next := -Lab.FALL * minf(e, Lab.RUN) / Lab.RUN
		for i in range(-2, 9):
			var z := i * 40.0
			if z - base > DADO + 2.0 and z - next > DADO + 2.0 and z - base < g0 and z - next < g1:
				m.line(_q(v, n, k, z - base), _q(v, n, e, z - next), Color(0, 0, 0, 0.2), 1.2)
		k = e
	if n > Lab.FLIGHTS:
		for t: float in [5.0]:
			m.line(_q(v, n, t, 0.0), _q(v, n, t, _gap(n, t)), Color(0, 0, 0, 0.2), 1.2)
		m.poly(PackedVector2Array([_q(v, n, 5.0, NICHE + 9.0), _q(v, n, 6.0, NICHE + 9.0), _q(v, n, 6.0, NICHE), _q(v, n, 5.0, NICHE)]), Color("8d8f8a").darkened(0.15))
		return
	_dress(v, n, dark)


## 층계참의 벽에 붙은 것: 잠긴 문과 층수, 등, 배관, 소화전, 얼룩
func _dress(v: IsoView, n: int, dark: float) -> void:
	var m := v._m
	var h := Region._hash(n * 31 + theme * 7, theme * 13 + 5)
	var glow: Color = Labs.GLOW[theme]
	# 위아래 층을 꿰뚫고 내려가는 배관
	for q: Array in [[Lab.RUN + 1.8, 3.4, "6f7479"], [Lab.RUN + 1.62, 2.4, "8a5a42"]]:
		var g := _gap(n, q[0])
		m.line(_q(v, n, q[0], 0.0) + Vector2(1.4, 0), _q(v, n, q[0], g) + Vector2(1.4, 0), Color(0, 0, 0, 0.35), float(q[1]) + 1.6)
		m.line(_q(v, n, q[0], 0.0), _q(v, n, q[0], g), Color(String(q[2])).darkened(dark), float(q[1]))
		for z in range(20, int(g) - 6, 48):
			m.line(_q(v, n, q[0] - 0.07, z), _q(v, n, q[0] + 0.07, z), Color("3a3d40"), 3.0)
	if n == 1:
		return
	var a := Lab.RUN + 0.42               # 문의 왼쪽
	var low := Color(String(PAINT[theme][0])).darkened(dark + 0.3)
	var steel := Color(["5d6d66", "7a6358", "686080", "7a7058", "566479"][theme]).darkened(dark + 0.06 * (h % 3))
	_pane(v, n, a - 0.07, a + 0.87, 0.0, 53.0, Color("35383a").darkened(dark))
	_pane(v, n, a, a + 0.8, 0.0, 49.0, steel)
	_pane(v, n, a + 0.08, a + 0.72, 5.0, 21.0, steel.darkened(0.14))
	_pane(v, n, a + 0.24, a + 0.56, 30.0, 41.0, Color("1c2226") if h % 4 else glow.lightened(0.2))
	m.line(_q(v, n, a, 49.0), _q(v, n, a + 0.8, 49.0), steel.lightened(0.3), 1.4)
	_pane(v, n, a + 0.66, a + 0.74, 23.0, 26.0, Color("c9ccc6"))
	match h % 5:
		1:                                # 안에서 널빤지로 막았어요
			for z: float in [12.0, 30.0]:
				m.line(_q(v, n, a - 0.12, z), _q(v, n, a + 0.92, z + 9.0), Color("7b5b3b").darkened(dark), 6.0)
		2:                                # 출입 금지 띠
			for z: float in [18.0, 31.0]:
				m.line(_q(v, n, a - 0.12, z + 4.0), _q(v, n, a + 0.92, z), Color("d9ad2a").darkened(dark), 3.4)
				for i in 5:
					m.line(_q(v, n, a - 0.06 + i * 0.2, z + 3.6 - i * 0.8), _q(v, n, a + 0.02 + i * 0.2, z + 3.2 - i * 0.8), Color("25272a"), 3.4)
		3:                                # 문을 긁은 핏자국
			for i in 5:
				m.line(_q(v, n, a + 0.2 + i * 0.08, 34.0 - i * 2.0), _q(v, n, a + 0.26 + i * 0.09, 10.0 + i * 2.5), Color(0.32, 0.04, 0.03, 0.8), 2.0)
	# 층수
	_number(v, n, a - 0.42, 57.0, n, low)
	# 등: 갓과 환한 빛
	var on := (h >> 3) % 6 != 0
	_pane(v, n, a + 0.02, a + 0.98, 77.0, 84.0, Color("4a4e50"))
	_pane(v, n, a + 0.06, a + 0.94, 77.5, 82.0, (glow.lightened(0.55) * 1.25) if on else Color("6d7270"))
	if on:
		m.poly_c(PackedVector2Array([_q(v, n, a, 77.0), _q(v, n, a + 1.0, 77.0), _q(v, n, a + 1.5, 6.0), _q(v, n, a - 0.8, 6.0)]),
			PackedColorArray([Color(glow, 0.34), Color(glow, 0.34), Color(glow, 0.0), Color(glow, 0.0)]))
	# 계단 옆 벽: 소화전, 붙인 종이, 금, 손자국
	match (h >> 5) % 4:
		0:
			_pane(v, n, 1.9, 2.42, 26.0, 50.0, Color("a63428").darkened(dark))
			_pane(v, n, 1.97, 2.35, 29.0, 47.0, Color("c5c9c4").darkened(dark + 0.1))
			_pane(v, n, 2.02, 2.3, 32.0, 44.0, Color("7a2a20"))
		1:
			for i in 3:
				_pane(v, n, 1.7 + i * 0.34, 1.95 + i * 0.34, 30.0 + (i * 7 + h) % 6, 44.0 + (i * 5 + h) % 5, Color("d8d3c0").darkened(dark + 0.08 * i))
		2:
			var p := _q(v, n, 2.7, 64.0)
			for i in 6:
				var q := p + Vector2(-9.0 + float(Region._hash(i, h) % 14), 9.0 + i * 1.6)
				m.line(p, q, Color(0.08, 0.08, 0.07, 0.6), 1.6)
				p = q
		_:
			for i in 9:
				var at := _q(v, n, 1.4 + float(Region._hash(i, n) % 12) * 0.12, 26.0 + float(Region._hash(n, i) % 22))
				m.poly(v._ellipse(at, 1.6 + i % 3, 2.4 + i % 4), Color(0.3, 0.05, 0.04, 0.7))
	if (h >> 7) % 3 == 0:
		_pane(v, n, 2.2, 2.32, DADO, minf(_gap(n, 2.2), 96.0), Color(0.16, 0.13, 0.08, 0.35))    # 물이 흘러내린 자국


const SEGS := {"0": 0b1110111, "1": 0b0010010, "2": 0b1011101, "3": 0b1011011, "4": 0b0111010, "5": 0b1101011, "6": 0b1101111, "7": 0b1010010, "8": 0b1111111, "9": 0b1111011, "B": 0b1111111}

## 벽에 찍은 층수 (B1, B2 …)
func _number(v: IsoView, n: int, t: float, z: float, floor_no: int, c: Color) -> void:
	var way := 1.0 if n & 1 else -1.0      # 서쪽 벽은 화면에서 거꾸로 나아가요
	if way < 0.0:
		t += 0.86
	for ch in "B%d" % floor_no:
		var bits: int = SEGS[ch]
		var w := 0.17
		var lines := [[0.0, 14.0, w, 14.0], [0.0, 14.0, 0.0, 7.0], [w, 14.0, w, 7.0], [0.0, 7.0, w, 7.0], [0.0, 7.0, 0.0, 0.0], [w, 7.0, w, 0.0], [0.0, 0.0, w, 0.0]]
		for i in 7:
			if bits & 64 >> i:
				var l: Array = lines[i]
				var from: float = l[0] - (0.04 if ch == "B" and i in [0, 3, 6] else 0.0)
				v._m.line(_q(v, n, t + from * way, z + l[1]), _q(v, n, t + l[2] * way, z + l[3]), c, 2.6)
		t += 0.3 * way


func _steps(v: IsoView, n: int) -> void:
	var m := v._m
	var r := Lab.leg(n)
	var tone := Color(String(PAINT[theme][2])).darkened(0.12 * n / Lab.FLIGHTS)
	var along := n & 1 == 1
	var total := int(Lab.RUN) * RISERS
	var h0 := Lab.DEPTH - Lab.FALL * (n - 1)
	var q := func(t: float, side: float, h: float) -> Vector2:
		return _p(v, r.position.x + t, r.position.y + side, h) if along else _p(v, r.position.x + side, r.position.y + t, h)
	var was := h0
	for i in total:
		var t0 := i / float(RISERS)
		var t1 := (i + 1.0) / RISERS
		var h := h0 - Lab.FALL * (i + 0.5) / total
		var salt := Region._hash(n * 17 + i, theme + 3)
		# 앞턱(위 디딤판에서 떨어지는 면), 디딤판, 옆면
		m.poly(PackedVector2Array([q.call(t0, 0.0, was), q.call(t0, 2.0, was), q.call(t0, 2.0, h), q.call(t0, 0.0, h)]), tone.darkened(0.5 if along else 0.36))
		var pts := PackedVector2Array([q.call(t0, 0.0, h), q.call(t1, 0.0, h), q.call(t1, 2.0, h), q.call(t0, 2.0, h)])
		m.poly(pts, tone.lightened(0.05).darkened(0.03 * (salt % 3)))
		m.poly_c(pts, PackedColorArray([Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.34), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))      # 벽 밑의 그늘
		m.line(q.call(t1 - 0.05, 0.0, h), q.call(t1 - 0.05, 2.0, h), Color("d7b13a") if i == total - 1 else tone.lightened(0.34), 1.8)     # 디딤코
		var lo0 := h0 - Lab.FALL * t0 / Lab.RUN - SLAB
		var lo1 := h0 - Lab.FALL * t1 / Lab.RUN - SLAB
		m.poly(PackedVector2Array([q.call(t0, 2.0, h), q.call(t1, 2.0, h), q.call(t1, 2.0, lo1), q.call(t0, 2.0, lo0)]), tone.darkened(0.3 if along else 0.46))
		m.line(q.call(t0, 2.0, lo0), q.call(t1, 2.0, lo1), Color(0, 0, 0, 0.5), 1.6)
		if salt % 11 == 0:                # 디딤판에 밟혀 번진 피
			var c: Vector2 = q.call((t0 + t1) * 0.5, 0.5 + (salt % 7) * 0.16, h)
			m.poly(v._ellipse(c, 6.0, 2.4), Color(0.28, 0.04, 0.03, 0.62))
		was = h
	# 벽을 따라 붙은 손잡이
	for i in 3:
		m.line(_q(v, n, i, 21.0) + Vector2(0, 1), _q(v, n, i + 1.0, 21.0) + Vector2(0, 1), Color(0, 0, 0, 0.4), 3.4)
		m.line(_q(v, n, i, 22.0), _q(v, n, i + 1.0, 22.0), Color("b9bdb8"), 2.2)


func _pad(v: IsoView, j: int) -> void:
	var m := v._m
	var r := Lab.pad(j)
	var h := Lab.DEPTH - Lab.FALL * j
	var tone := Color(String(PAINT[theme][2])).darkened(0.12 * j / Lab.FLIGHTS)
	var a := Vector2(r.position)
	var b := Vector2(r.end)
	var pts := PackedVector2Array([_p(v, a.x, a.y, h), _p(v, b.x, a.y, h), _p(v, b.x, b.y, h), _p(v, a.x, b.y, h)])
	var low := Vector2(0, SLAB)
	m.poly(PackedVector2Array([pts[3], pts[2], pts[2] + low, pts[3] + low]), tone.darkened(0.3))
	m.poly(PackedVector2Array([pts[2], pts[1], pts[1] + low, pts[2] + low]), tone.darkened(0.46))
	m.line(pts[3] + low, pts[2] + low, Color(0, 0, 0, 0.5), 1.6)
	m.line(pts[2] + low, pts[1] + low, Color(0, 0, 0, 0.5), 1.6)
	for y in 2:
		for x in 2:
			var c := a + Vector2(x, y)
			m.grain(Art.at("rust"), _p(v, c.x, c.y, h), _p(v, c.x + 1, c.y, h), _p(v, c.x + 1, c.y + 1, h), _p(v, c.x, c.y + 1, h), tone.lightened(0.22 if (x + y) & 1 else 0.16), j * 4 + x + y * 2)
			m.poly(PackedVector2Array([_p(v, c.x, c.y, h), _p(v, c.x + 1, c.y, h), _p(v, c.x + 1, c.y + 1, h), _p(v, c.x, c.y + 1, h)]), Color(tone.lightened(0.06 if (x + y) & 1 else 0.0), 0.72))
	# 벽 밑의 그늘: 홀수 층계참은 북쪽, 짝수 층계참은 서쪽이 벽이에요
	var e := [pts[0], pts[1], pts[2], pts[3]] if j & 1 else [pts[0], pts[3], pts[2], pts[1]]
	m.poly_c(PackedVector2Array([e[0], e[1], (e[1] as Vector2).lerp(e[2], 0.4), (e[0] as Vector2).lerp(e[3], 0.4)]), PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	# 내려가는 쪽의 노란 줄
	var s0: Vector2 = pts[3] if j & 1 else pts[1]
	m.line(s0.lerp(pts[0 if j & 1 else 0], 0.04), pts[2].lerp(pts[1] if j & 1 else pts[3], 0.04), Color("d7b13a"), 2.6)
	var salt := Region._hash(j * 9 + 1, theme * 5 + 2)
	if j > 0 and salt % 3 != 0:
		var at := _p(v, a.x + 0.7 + (salt % 5) * 0.14, a.y + 0.8 + (salt % 4) * 0.12, h)
		m.poly(v._ellipse(at, 13.0 + salt % 9, 6.0 + salt % 4), Color(0.24, 0.035, 0.03, 0.6) if salt & 4 else Color(0.05, 0.05, 0.045, 0.32))


## 맨 밑: 본동으로 내려가는 구멍이 있는 낮은 방
func _foyer(v: IsoView) -> void:
	var m := v._m
	var r := Lab.FOYER
	var a := Vector2(r.position)
	var b := Vector2(r.end)
	var tone := Color(String(PAINT[theme][2])).darkened(0.1)
	var paint: Array = PAINT[theme]
	# 서쪽 벽 (층계참의 벽에 이어져요)
	for k in range(2, r.size.y):
		var y := a.y + k
		var up := Vector2(0, -NICHE)
		var p := _p(v, a.x, y + 1.0, 0.0)
		var q := _p(v, a.x, y, 0.0)
		m.grain(Art.at("rust"), p + up, q + up, q, p, Color(String(paint[1])).darkened(0.22), k)
		m.poly(PackedVector2Array([p - Vector2(0, DADO), q - Vector2(0, DADO), q, p]), Color(Color(String(paint[0])).darkened(0.28), 0.88))
		m.line(p - Vector2(0, DADO), q - Vector2(0, DADO), Color(0, 0, 0, 0.4), 1.6)
		m.line(p, p + up, Color(0, 0, 0, 0.2), 1.2)
		m.poly(PackedVector2Array([p + up * 1.12, q + up * 1.12, q + up, p + up]), Color("8d8f8a").darkened(0.28))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var pts := PackedVector2Array([_p(v, x, y, 0.0), _p(v, x + 1, y, 0.0), _p(v, x + 1, y + 1, 0.0), _p(v, x, y + 1, 0.0)])
			m.grain(Art.at("rust"), pts[0], pts[1], pts[2], pts[3], tone.lightened(0.2), x * 3 + y)
			m.poly(pts, Color(tone.lightened(0.05 if (x + y) & 1 else 0.0), 0.74))
	var low := Vector2(0, SLAB)
	var s := _p(v, b.x, b.y, 0.0)
	var w := _p(v, a.x, b.y, 0.0)
	var e := _p(v, b.x, a.y, 0.0)
	m.poly(PackedVector2Array([w, s, s + low, w + low]), tone.darkened(0.4))
	m.poly(PackedVector2Array([s, e, e + low, s + low]), tone.darkened(0.55))
	for one: Array in [[_p(v, a.x, a.y, 0.0), e, Vector2(0, 1)], [_p(v, a.x, a.y, 0.0), w, Vector2(1, 0)]]:
		var way: Vector2 = one[2] * 0.7
		var off := Vector2((way.x - way.y) * 32.0, (way.x + way.y) * 16.0)
		m.poly_c(PackedVector2Array([one[0], one[1], one[1] + off, one[0] + off]), PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	# 구멍을 두른 위험 띠
	var c := Vector2(Lab.HOLE)
	var ring := [c + Vector2(-0.35, -0.35), c + Vector2(2.35, -0.35), c + Vector2(2.35, 2.2), c + Vector2(-0.35, 2.2)]
	for i in 4:
		if i == 2:
			continue                      # 들어서는 쪽
		for k in 8:
			var p: Vector2 = (ring[i] as Vector2).lerp(ring[(i + 1) % 4], k / 8.0)
			var q: Vector2 = (ring[i] as Vector2).lerp(ring[(i + 1) % 4], (k + 1) / 8.0)
			m.line(_p(v, p.x, p.y, 0.0), _p(v, q.x, q.y, 0.0), Color("d8a820") if k & 1 else Color("26282a"), 6.0)


## 난간 한 칸: 계단의 바깥 끝을 따라 선 기둥과 가로대. 칸은 그 바로 바깥의 허공이에요
static func draw_rail(v: IsoView, c: Vector2i, alpha: float) -> void:
	_map()
	var at := Vector2i(c.x & 63, c.y & 63)
	var iron := Color(Color("a9afac"), alpha)
	for side: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
		var on := at + side
		if not on_path(on.x, on.y):
			continue
		var id: int = _near[on.y * S + on.x]
		var a := Vector2(at)
		var b := a + (Vector2.RIGHT if side == Vector2i.UP else Vector2.DOWN)
		var ends: Array[Vector2] = []
		for q: Vector2 in [a, b]:
			var x := q.x + c.x - at.x
			var y := q.y + c.y - at.y
			ends.append(Vector2((x - y) * WorldMap.ISO_W * 0.5 - v._ox, (x + y) * WorldMap.ISO_H * 0.5 - height(id, q.x, q.y) - v._oy))
		for k in 2:                       # 가는 살
			var foot := ends[0].lerp(ends[1], k * 0.5)
			v._m.line(foot, foot - Vector2(0, 25), iron.darkened(0.34), 2.6 if k == 0 else 1.6)
		v._m.line(ends[1], ends[1] - Vector2(0, 25), iron.darkened(0.34), 2.6)
		v._m.line(ends[0] - Vector2(0, 12), ends[1] - Vector2(0, 12), iron.darkened(0.26), 1.6)
		v._m.line(ends[0] - Vector2(0, 25), ends[1] - Vector2(0, 25), iron, 3.2)
