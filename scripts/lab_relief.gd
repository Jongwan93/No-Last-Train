class_name LabRelief
extends Relief
## 연구소 들머리의 깊이: 나선 계단이 소용돌이처럼 돌며 내려가요. 틀은 relief.gd와 같고, 모양은 lab.gd의 turn_at이 정해요.
## 들머리 구역에 들어가 있는 동안만 world.relief로 써요 (underground.gd). 계단은 칸이 아니라 부채꼴 조각으로 그려서 둥글어요.

const STEPS := 84                      # 한 바퀴의 디딤판
const R_OUT := Lab.R0 + 0.72

static var _cells := {}                # 들머리 안의 칸 → 그 칸이 맡은 조각들 (모든 연구소가 같아요)
static var _table := PackedFloat32Array()

var o := Vector2i.ZERO


func _init(key: Vector2i) -> void:
	super({"at": key, "size": Vector2i.ONE})
	o = key * 64


func grid() -> PackedFloat32Array:
	if not _h.is_empty():
		return _h
	_lock.lock()
	if _table.is_empty():
		var made := PackedFloat32Array()
		made.resize(65 * 65)
		for y in 65:
			for x in 65:
				made[y * 65 + x] = Lab.height(x - Lab.EYE.x, y - Lab.EYE.y)
		_table = made
	top = Lab.DEPTH
	_h = _table
	_lock.unlock()
	return _h


func pace(_p: Vector2, _dir: Vector2) -> float:
	return 1.0


func sheer(_c: Vector2i) -> bool:
	return false                       # 난간이 막아요


# ---------------------------------------------------------------- 그리기

static func _ray(f: float, r: float) -> Vector2:
	return Lab.EYE + Vector2(sin(f * TAU), -cos(f * TAU)) * r


## 고리의 바깥 끝: t바퀴째에서 가운데까지의 거리
static func _rim(t: float) -> float:
	return Lab.R0 - Lab.PITCH * t


## 조각들을 만들어 칸마다 나눠 둬요: [종류, 네 점, 네 높이, 바퀴]
static func _cut() -> void:
	if not _cells.is_empty():
		return
	var made := {}
	var add := func(kind: int, pts: Array, hs: Array, t: float) -> void:
		var mid: Vector2 = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
		made.get_or_add(Vector2i(mid.floor()), []).append([kind, pts, hs, t])
	var low := Lab.DEPTH
	for i in STEPS:                                  # 맨 위의 테라스
		var a := i / float(STEPS)
		var b := (i + 1.0) / STEPS
		add.call(0, [_ray(a, R_OUT), _ray(b, R_OUT), _ray(b, _rim(b)), _ray(a, _rim(a))], [low, low, low, low], 0.0)
	var n := int(Lab.TURNS * STEPS)
	for i in n + STEPS:
		var t := i / float(STEPS)
		var t2 := (i + 1.0) / STEPS
		var cur := low - Lab.DROP * minf(t, Lab.TURNS)
		var cur2 := low - Lab.DROP * minf(t2, Lab.TURNS)
		var was := low - Lab.DROP * clampf(t - 1.0, 0.0, Lab.TURNS)
		var was2 := low - Lab.DROP * clampf(t2 - 1.0, 0.0, Lab.TURNS)
		var out := _rim(t)
		var out2 := _rim(t2)
		if out2 <= 0.4:
			break
		var lip := maxf(out - Lab.PITCH * Lab.LIP, 0.0)
		var lip2 := maxf(out2 - Lab.PITCH * Lab.LIP, 0.0)
		if was - cur > 1.0:
			add.call(1, [_ray(t, out), _ray(t2, out2), _ray(t2, lip2), _ray(t, lip)], [was, was2, cur2, cur], t)
		else:
			add.call(3, [_ray(t, out), _ray(t2, out2), _ray(t2, lip2), _ray(t, lip)], [cur, cur2, cur2, cur], t)
		var inn := maxf(out - Lab.PITCH, 0.0)
		var inn2 := maxf(out2 - Lab.PITCH, 0.0)
		var half := (lip + inn) * 0.5
		var half2 := (lip2 + inn2) * 0.5
		var kind := 2 if t < Lab.TURNS else 3
		add.call(kind, [_ray(t, lip), _ray(t2, lip2), _ray(t2, half2), _ray(t, half)], [cur, cur2, cur2, cur], t)
		add.call(kind + 4, [_ray(t, half), _ray(t2, half2), _ray(t2, inn2), _ray(t, inn)], [cur, cur2, cur2, cur], t)
	for i in 24:                                     # 바닥 한가운데
		var a := i / 24.0
		var b := (i + 1.0) / 24.0
		add.call(3, [_ray(a, 3.2), _ray(b, 3.2), _ray(b, 0.0), _ray(a, 0.0)], [0.0, 0.0, 0.0, 0.0], 9.0)
	_cells = made


func _p(v: IsoView, q: Vector2, h: float) -> Vector2:
	var x := q.x + o.x
	var y := q.y + o.y
	return Vector2((x - y) * WorldMap.ISO_W * 0.5, (x + y) * WorldMap.ISO_H * 0.5 - h) + v._iso_t(0, 0)


func paint(v: IsoView, x: int, y: int) -> void:
	if not rect.has_point(Vector2i(x, y)):
		return
	if _cells.is_empty():
		_lock.lock()
		_cut()
		_lock.unlock()
	for one: Array in _cells.get(Vector2i(x - o.x, y - o.y), []):
		var q: Array = one[1]
		var h: Array = one[2]
		var t: float = one[3]
		var pts := PackedVector2Array([_p(v, q[0], h[0]), _p(v, q[1], h[1]), _p(v, q[2], h[2]), _p(v, q[3], h[3])])
		var deep := clampf(t / Lab.TURNS, 0.0, 1.0)
		var tone := Color("989d95").lerp(Color("6f8288"), deep)
		var i := int(round(t * STEPS))
		match int(one[0]):
			0:
				v._m.poly(pts, tone.darkened(0.05 if i % 2 else 0.08))
			1:                                          # 콘크리트 면: 보는 쪽을 향할수록 밝아요
				var mid: Vector2 = (q[0] + q[1]) * 0.5 - Lab.EYE
				var lit := clampf((-mid.normalized().y + -mid.normalized().x * 0.35) * 0.5 + 0.5, 0.0, 1.0)
				var wall := Color("5d6862").lerp(Color("3f5058"), deep).lerp(Color("aab2a8"), lit * 0.35)
				v._m.poly_c(pts, PackedColorArray([wall, wall, wall.darkened(0.42), wall.darkened(0.42)]))
				v._m.poly(PackedVector2Array([pts[0], pts[1], pts[1].lerp(pts[2], 0.16), pts[0].lerp(pts[3], 0.16)]), Color("d8a820") if i % 4 < 2 else Color("24262a"))
				if i % 7 == 3:                           # 벽에 박힌 등
					v._m.poly(PackedVector2Array([pts[0].lerp(pts[3], 0.36), pts[1].lerp(pts[2], 0.36), pts[1].lerp(pts[2], 0.56), pts[0].lerp(pts[3], 0.56)]), Color("e8fbff"))
			2, 6:                                       # 디딤판: 밝은 윗면과 어두운 앞턱
				v._m.poly(pts, tone.darkened(0.03 + 0.05 * float(i % 3)))
				v._m.poly(PackedVector2Array([pts[0], pts[0].lerp(pts[1], 0.3), pts[3].lerp(pts[2], 0.3), pts[3]]), Color(0.05, 0.07, 0.08, 0.42))
				v._m.line(pts[0].lerp(pts[1], 0.32), pts[3].lerp(pts[2], 0.32), Color(1, 1, 1, 0.3), 1.2)
				if int(one[0]) == 2:                      # 벽 밑의 그늘
					v._m.poly_c(pts, PackedColorArray([Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
			_:
				v._m.poly(pts, tone.darkened(0.05 if i % 2 else 0.08))
				if t > 8.0:                              # 내려가는 구멍을 두른 위험 띠
					v._m.poly(PackedVector2Array([pts[0], pts[1], pts[1].lerp(pts[2], 0.14), pts[0].lerp(pts[3], 0.14)]), Color("d8a820") if x % 2 else Color("26282a"))


## 난간 한 칸: 윗단의 끝을 따라 선 기둥과 가로대. 칸이 아니라 둥근 선을 따라가요
static func draw_rail(v: IsoView, c: Vector2i, alpha: float) -> void:
	var at := Vector2i(c.x & 63, c.y & 63)
	var base := c - at
	var mid := Vector2(at) + Vector2(0.5, 0.5) - Lab.EYE
	var f := fposmod(atan2(mid.x, -mid.y) / TAU, 1.0)
	var k := floorf((Lab.R0 - mid.length()) / Lab.PITCH - f)
	var half := 0.62 / maxf(mid.length(), 1.0) / TAU * 1.15
	var ends: Array[Vector2] = []
	for g: float in [f - half, f + half]:
		var t := k + g
		var q := _ray(g, _rim(t) - 0.1)
		var h := Lab.DEPTH - Lab.DROP * clampf(t - 1.0, 0.0, Lab.TURNS)
		ends.append(Vector2((q.x + base.x - q.y - base.y) * WorldMap.ISO_W * 0.5, (q.x + base.x + q.y + base.y) * WorldMap.ISO_H * 0.5 - h) + v._iso_t(0, 0))
	var iron := Color(Color("c8ccc4"), alpha)
	v._m.line(ends[0], ends[0] - Vector2(0, 25), iron.darkened(0.35), 2.6)
	for z: float in [9.0, 17.0]:
		v._m.line(ends[0] - Vector2(0, z), ends[1] - Vector2(0, z), iron.darkened(0.28), 1.6)
	v._m.line(ends[0] - Vector2(0, 25), ends[1] - Vector2(0, 25), Color(Color("e0b028"), alpha), 3.0)
