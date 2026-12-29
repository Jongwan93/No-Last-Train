class_name Relief
extends RefCounted
## 높낮이가 있는 땅: 절이 있는 산 (faith.gd). 게임의 규칙은 그대로 평평한 지도 위에서 돌고, 화면에 옮길 때만 땅의 높이만큼 들어 올려요.
## 높이는 화면의 픽셀이에요 (1미터 = 26). world.gd의 iso와 from_iso, iso_view.gd의 _iso_t가 여기를 거쳐요.
## 보는 쪽으로 올라오는 비탈은 한 칸(대각선)에 32픽셀보다 완만해야 해요. 그래야 땅이 땅을 가리지 않아서, 그리는 차례를 안 바꿔도 돼요.
## 보는 쪽으로 내려가는 비탈은 얼마든지 가팔라도 돼요 (돌담과 벼랑).

const STEEP := 30.0                    # 한 칸 안에서 이보다 높이가 벌어지면 못 올라가요
const FAR := 240                       # 산에서 이만큼 떨어지면 높이를 안 따져요 (칸)

var rect := Rect2i()                   # 산의 자리 (지도의 칸)
var top := 0.0
var one := {}
var _h := PackedFloat32Array()         # 칸 모서리의 높이
var _w := 0
var _lock := Mutex.new()


func _init(site: Dictionary) -> void:
	one = site
	rect = Rect2i(site["at"] * 64, site["size"] * 64)
	_w = rect.size.x + 1


## 모서리의 높이표. 처음 쓸 때 한 번 만들어요 (다른 스레드에서도 불려요)
func grid() -> PackedFloat32Array:
	if not _h.is_empty():
		return _h
	_lock.lock()
	if _h.is_empty():
		var made := PackedFloat32Array()
		made.resize(_w * (rect.size.y + 1))
		var high := 0.0
		for y in rect.size.y + 1:
			for x in _w:
				var p := Grand.flat(one, Vector2(rect.position) + Vector2(x, y))
				var z := Temple.height(p.x, p.y)
				made[y * _w + x] = z
				high = maxf(high, z)
		top = high
		_h = made
	_lock.unlock()
	return _h


## 땅의 높이. 칸 사이는 부드럽게 이어요
func at(x: float, y: float) -> float:
	x -= rect.position.x
	y -= rect.position.y
	if x <= 0.0 or y <= 0.0 or x >= _w - 1 or y >= rect.size.y:
		return 0.0
	if _h.is_empty():
		grid()
	var i := int(x)
	var j := int(y)
	var k := j * _w + i
	x -= i
	y -= j
	return lerpf(lerpf(_h[k], _h[k + 1], x), lerpf(_h[k + _w], _h[k + _w + 1], x), y)


func has(c: Vector2i) -> bool:
	return rect.has_point(c)


## 이 칸 안에서 높이가 벌어진 만큼
func gap(c: Vector2i) -> float:
	if not rect.has_point(c):
		return 0.0
	var h := grid()
	var k := (c.y - rect.position.y) * _w + c.x - rect.position.x
	var lo := minf(minf(h[k], h[k + 1]), minf(h[k + _w], h[k + _w + 1]))
	return maxf(maxf(h[k], h[k + 1]), maxf(h[k + _w], h[k + _w + 1])) - lo


func sheer(c: Vector2i) -> bool:
	return gap(c) > STEEP


## 화면의 한 점 아래에 있는 땅의 높이. flat = 높이가 없을 때의 자리(칸)를 돌려주는 셈: 화면에서 h만큼 내려간 점
func under(screen: Vector2) -> float:
	var lo := 0.0
	grid()
	var hi := top
	for i in 14:
		var mid := (lo + hi) * 0.5
		var a := screen.x / (WorldMap.ISO_W * 0.5)
		var b := (screen.y + mid) / (WorldMap.ISO_H * 0.5)
		if at((a + b) * 0.5, (b - a) * 0.5) > mid:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


## 이쪽으로 걸을 때 느려지는 배수. 오르막은 느리고, 내리막은 조금 조심스러워요
func pace(p: Vector2, dir: Vector2) -> float:
	if dir == Vector2.ZERO:
		return 1.0
	var c := p / WorldMap.TILE
	var d := dir.normalized() * 0.6
	var up := (at(c.x + d.x, c.y + d.y) - at(c.x - d.x, c.y - d.y)) / 1.2
	return 1.0 / (1.0 + maxf(up, 0.0) * 0.022 + maxf(-up, 0.0) * 0.006)


# ---------------------------------------------------------------- 그리기

const LIGHT := Vector2(0.34, 0.94)     # 해가 드는 쪽 (지도의 방향): +y를 보는 면이 밝고 +x를 보는 면이 어두워요

## 바닥 한 칸 위에 비탈의 그늘과 계단, 돌담, 바위벽을 덧그려요. 평평한 칸이면 아무것도 안 해요
func paint(v: IsoView, x: int, y: int) -> void:
	if not rect.has_point(Vector2i(x, y)):
		return
	var h := grid()
	var k := (y - rect.position.y) * _w + x - rect.position.x
	var a := h[k]
	var b := h[k + 1]
	var c := h[k + _w + 1]
	var d := h[k + _w]
	var gx := (b + c - a - d) * 0.5      # +x로 갈 때 올라가는 만큼
	var gy := (c + d - a - b) * 0.5
	if absf(gx) + absf(gy) < 0.5:
		return
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var most := maxf(maxf(a, b), maxf(c, d)) - minf(minf(a, b), minf(c, d))
	var lit := (-gy * LIGHT.y - gx * LIGHT.x * 0.4 - maxf(-gx, 0.0) * 0.9 - maxf(gx, 0.0) * 0.35) / 30.0
	var p := Grand.flat(one, Vector2(x + 0.5, y + 0.5))
	if most > STEEP or Temple.bank(p.x, p.y):
		_cliff(v, x, y, pts, gx, gy, most, Temple.walled(p.x, p.y) and not Temple.bank(p.x, p.y))
		return
	if Temple.stairs(p.x, p.y) and most > 6.0:
		var along := absf(gy) >= absf(gx)
		var e := [pts[0], pts[1], pts[3], pts[2]] if along else [pts[0], pts[3], pts[1], pts[2]]
		v._m.poly(pts, Color("a7a296").darkened(0.04 * (Region._hash(x, y) % 3)))
		for i in 3:                      # 한 칸에 디딤돌 셋: 밝은 디딤면과 어두운 앞면
			var t0 := i / 3.0
			var t1 := t0 + 0.13
			v._m.poly(PackedVector2Array([e[0].lerp(e[2], t0), e[1].lerp(e[3], t0), e[1].lerp(e[3], t1), e[0].lerp(e[2], t1)]), Color(0.12, 0.11, 0.1, 0.5))
			v._m.line(e[0].lerp(e[2], t1), e[1].lerp(e[3], t1), Color(1, 1, 0.94, 0.34), 1.2)
		return
	if lit < 0.0:
		v._m.poly(pts, Color(0.03, 0.05, 0.08, minf(0.42, -lit * 0.62)))
	else:
		v._m.poly(pts, Color(1.0, 0.95, 0.78, minf(0.2, lit * 0.24)))


## 못 올라가는 가파른 칸: 다듬은 돌을 쌓은 축대나 맨 바위
func _cliff(v: IsoView, x: int, y: int, p: PackedVector2Array, gx: float, gy: float, most: float, built: bool) -> void:
	var south := absf(gy) >= absf(gx)
	# e0-e1 = 위 끝, e2-e3 = 아래 끝
	var e := [p[0], p[1], p[3], p[2]] if south else [p[0], p[3], p[1], p[2]]
	if (gy if south else gx) > 0.0:
		e = [e[2], e[3], e[0], e[1]]
	var dark := 0.0 if south else 0.26
	var cell := x if south else y
	var rows := maxi(1, roundi(most / (21.0 if built else 34.0)))
	if built:
		v._m.poly(p, Color("6f6b62").darkened(dark))
		for r in rows:
			var t0 := r / float(rows)
			var t1 := (r + 0.9) / rows
			var off := 0.0 if r % 2 else 0.5
			for q: Vector2 in [Vector2(0.03, 0.48), Vector2(0.53, 0.98)] if off == 0.0 else [Vector2(0.0, 0.22), Vector2(0.27, 0.73), Vector2(0.78, 1.0)]:
				var shade := Color("a39e92").lerp(Color("8b8a78"), float(Region._hash(cell * 7 + int(q.x * 9), r * 13 + (y if south else x)) % 9) / 9.0).darkened(dark + 0.1 * t0)
				v._m.poly(PackedVector2Array([e[0].lerp(e[1], q.x).lerp(e[2].lerp(e[3], q.x), t0), e[0].lerp(e[1], q.y).lerp(e[2].lerp(e[3], q.y), t0),
					e[0].lerp(e[1], q.y).lerp(e[2].lerp(e[3], q.y), t1), e[0].lerp(e[1], q.x).lerp(e[2].lerp(e[3], q.x), t1)]), shade)
		var up := Vector2(0, 11)          # 축대 위에 얹은 갓돌
		v._m.poly(PackedVector2Array([e[0] - up, e[1] - up, e[1], e[0]]), Color("c4bfb0").darkened(dark * 0.8))
		return
	# 맨 바위: 얼룩덜룩한 면에 비스듬한 금
	var tone := Color("8a8474").darkened(dark + 0.035 * (Region._hash(x, y) % 5) + 0.05 * sin(x * 0.9 + y * 0.6))
	if Art.has("sand"):
		v._m.tiled(Art.at("sand"), p, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), tone)
	else:
		v._m.poly(p, tone)
	if Region._hash(x, y) % 3 == 0:
		v._m.line(p[0].lerp(p[2], 0.2), p[1].lerp(p[3], 0.7), Color(0.12, 0.11, 0.09, 0.45), 1.6)
