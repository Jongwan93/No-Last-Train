class_name Rides
extends RefCounted
## 움직이는 놀이기구와 전구 그리기. 서 있는 부분과 움직이는 부분을 따로 구운 그림(ride.png)을 순서대로 겹쳐요
##   paint   기구 하나를 칸마다 세로 띠로 잘라 그려요 (plants.gd의 draw). 그래야 앞뒤에 선 사람이 바르게 가려져요
##   bulbs   줄줄이 달린 전구 (기구의 맨 앞 칸을 그릴 때 한 번에)
## 자리는 기구 안의 (가로 칸, 깊이 칸, 높이 픽셀). spin = 전기가 들어온 정도(0~1), turn = 돌아간 시간(초). 멈추면 그 자리에 서 있어요

const Z := 39.192                 # 높이 한 칸이 화면에서 몇 픽셀인지 (굽는 도구와 같아요)
const MOVES: Array[String] = ["gianteye", "bigwheel", "carousel", "teacup", "swing", "drop", "ship", "coaster", "megacoaster", "flume", "volcano"]
const GLOW: Array[Color] = [Color("ffd873"), Color("ff6f8a"), Color("6fc8ff"), Color("9cf08a"), Color("ffb04a"), Color("d08aff"), Color("fff4d8")]

enum {SPRITE, QUAD, LINE, CALL}


## 따로 구운 그림으로 움직이는 기구인지
static func moves(id: String) -> bool:
	return id in MOVES and Art.has("Rdrop_a/0")


# ---------------------------------------------------------------- 길: 롤러코스터와 물길 (굽는 도구도 같은 점들을 써요)

## 한 구역을 다 쓰는 롤러코스터의 점들
static func mega() -> Array:
	var loop: Array = []
	for i in range(0, 9):
		var a := -PI * 0.5 + TAU * i / 8.0
		loop.append([13.0 + cos(a) * 3.0, 9.2 - i * 0.16, 150 + sin(a) * 128])
	var spin: Array = []
	for i in range(0, 9):
		var a := PI * 0.5 - TAU * i / 7.0
		spin.append([27.2 + cos(a) * 4.0, 7.4 + sin(a) * 2.9, 58 + i * 12.0])
	return [[5, 12.7, 18], [12, 12.8, 18], [20, 12.9, 18], [28, 12.7, 20], [32.4, 11.4, 30], [33.2, 7, 48], [32.4, 2.4, 84], [28, 1.2, 190], [23.4, 1.1, 330], [20.4, 1.1, 398], [18.2, 1.1, 396], [15.6, 1.1, 250], [13.4, 1.2, 74], [11.6, 1.2, 60], [9.6, 1.2, 150], [7.4, 1.3, 224], [5.2, 1.5, 176], [2.0, 2.6, 96], [0.8, 5.2, 74], [2.2, 8.2, 48], [6, 9.4, 26]] + loop \
		+ [[17.6, 8.2, 28], [21.4, 9.6, 40]] + spin + [[30.8, 9.4, 160], [26, 11.2, 112], [20, 11.3, 60], [15, 11.1, 108], [10, 11.2, 60], [4, 11.0, 84], [1.0, 11.4, 52], [1.6, 12.5, 24]]


const CHUTE := [[13.8, 3.6, 142], [10.6, 2.6, 190], [7.8, 2.8, 262], [6.6, 4.0, 294], [6.4, 5.6, 286], [6.4, 7.0, 212], [6.4, 8.6, 104], [6.4, 10.0, 18]]


## 점들을 매끄럽게 이은 길을 n 토막으로 똑같이 나눠요
static func smooth(points: Array, n: int, closed := true) -> Array[Vector3]:
	var fine: Array[Vector3] = []
	var m := points.size()
	for i in m if closed else m - 1:
		var at := func(k: int) -> Vector3:
			var p: Array = points[posmod(k, m) if closed else clampi(k, 0, m - 1)]
			return Vector3(p[0], p[1], p[2] / Z)
		for j in 12:
			fine.append(at.call(i).cubic_interpolate(at.call(i + 1), at.call(i - 1), at.call(i + 2), j / 12.0))
	if closed:
		fine.append(fine[0])
	var total := 0.0
	for i in fine.size() - 1:
		total += fine[i].distance_to(fine[i + 1])
	var out: Array[Vector3] = []
	var gone := 0.0
	var next := 0.0
	for i in fine.size() - 1:
		var step := fine[i].distance_to(fine[i + 1])
		while next <= gone + step + 0.0001 and out.size() <= n:
			var p := fine[i].lerp(fine[i + 1], (next - gone) / maxf(step, 0.0001))
			out.append(Vector3(p.x, p.y, p.z * Z))
			next += total / n
		gone += step
	return out


## 작은 롤러코스터의 레일 높이 (town_props.gd의 "coaster"와 같은 식)
static func _hill(u: float) -> float:
	var t := (u - 0.2) / 21.6
	return 30.0 + 270.0 * pow(maxf(0.0, sin(clampf(t * 2.4, 0, 1) * PI)), 1.4) + 130.0 * pow(maxf(0.0, sin(clampf((t - 0.68) / 0.32, 0, 1) * PI)), 1.2)


## 길 하나: {"at": 칸으로 잰 자리들, "to": 앞, "up": 위, "t": 거기까지 걸리는 시간, "all": 한 바퀴의 시간}
static var _ways := {}
static func way(id: String) -> Dictionary:
	if _ways.has(id):
		return _ways[id]
	var at := PackedVector3Array()
	var closed := id == "megacoaster"
	if id == "megacoaster":
		for p in smooth(mega(), 480):
			at.append(Vector3(p.x, p.y, p.z / Z))
		at.remove_at(at.size() - 1)
	elif id == "flume":
		for p in smooth(CHUTE + [[7.6, 10.0, 13], [10.0, 10.0, 13], [13.0, 10.0, 13], [16.4, 10.0, 13]], 130, false):
			at.append(Vector3(p.x, p.y, maxf(p.z, 13.0) / Z + (0.2 if p.y < 9.2 else 0.0)))
	else:
		var raw := PackedVector3Array()
		var looped := false
		for i in 220:
			var u := 0.7 + 20.8 * i / 219.0
			if u >= 12.6 and not looped:
				looped = true
				for k in range(1, 48):
					var a := TAU * k / 48.0
					raw.append(Vector3(12.6 + sin(a) * 2.35, 1.0, (112.0 - cos(a) * 2.35 * Z) / Z))
			raw.append(Vector3(u, 1.0, _hill(u) / Z))
		at = raw
	var n := at.size()
	var to := PackedVector3Array()
	var up := PackedVector3Array()
	var last := Vector3(0, 0, 1)
	for i in n:
		var a := at[posmod(i - 1, n) if closed else maxi(i - 1, 0)]
		var b := at[(i + 1) % n if closed else mini(i + 1, n - 1)]
		var f := (b - a).normalized()
		last = (last - f * last.dot(f)).normalized()
		if last.z > 0.0:      # 고리를 도는 동안만 거꾸로 서고, 나머지는 하늘을 봐요
			var sky := (Vector3(0, 0, 1) - f * f.z)
			last = last.lerp(sky.normalized(), 0.12).normalized() if sky.length() > 0.2 else last
		to.append(f)
		up.append(last)
	# 얼마나 빨리 지나가는지: 끌어 올리는 데는 느리고, 내려올수록 빨라요
	var times := PackedFloat32Array([0.0])
	var top := 0
	for i in n:
		if at[i].z > at[top].z:
			top = i
	for i in range(1, n):
		var speed := 4.5
		if id == "megacoaster":
			speed = 3.4 if i < top else clampf(sqrt(maxf(0.0, 17.0 * (at[top].z + 0.4 - at[i].z))), 3.4, 13.0)
			if i > n - 26 or i < 60:
				speed = minf(speed, 3.0)
		elif id == "flume":
			speed = 1.9 if i <= top + 2 else (clampf(sqrt(maxf(0.0, 17.0 * (at[top].z + 0.2 - at[i].z))), 1.9, 9.0) if at[i].y < 9.8 else 1.7)
		times.append(times[i - 1] + at[i].distance_to(at[i - 1]) / speed)
	_ways[id] = {"at": at, "to": to, "up": up, "t": times, "all": times[n - 1], "top": top}
	return _ways[id]


## 길에서 time초째의 자리: [자리, 앞, 위]
static func along(w: Dictionary, time: float) -> Array:
	var times: PackedFloat32Array = w["t"]
	var i := clampi(times.bsearch(time) - 1, 0, times.size() - 2)
	var k := clampf((time - times[i]) / maxf(0.0001, times[i + 1] - times[i]), 0.0, 1.0)
	return [w["at"][i].lerp(w["at"][i + 1], k), w["to"][i].lerp(w["to"][i + 1], k).normalized(), w["up"][i].lerp(w["up"][i + 1], k).normalized()]


const REST := 9.0                 # 승강장에 서 있는 시간

## 큰 롤러코스터의 첫 차가 지금 길의 몇 초째에 있는지. 맨 처음에는 꼭대기에 멈춰 있어요
static func mega_time(turn: float) -> float:
	var w := way("megacoaster")
	var halt := mega_halt()
	var t := fposmod(turn + float(w["t"][w["top"]]) - 1.0 + REST, float(w["all"]) + REST)
	return t if t < halt else maxf(halt, t - REST)


## 승강장에 서는 자리 (초)
static func mega_halt() -> float:
	var w := way("megacoaster")
	for i in w["at"].size():
		if w["at"][i].x > 11.6 and w["at"][i].y > 12.0:
			return w["t"][i]
	return 2.0


# ---------------------------------------------------------------- 층 쌓기

## 화면에서의 자리. o = 기구의 뒤쪽 모퉁이
static func _p(o: Vector2, u: float, v: float, z: float) -> Vector2:
	return o + Vector2((u - v) * 32.0, (u + v) * 16.0 - z)


static func _pic(out: Array, id: String, at: Vector2, tone := Color.WHITE) -> void:
	var e := Art.at(id)
	var x: float = at.x - e[3].x
	out.append([SPRITE, x, x + e[2].x, e, at, tone])


## 가로로 선 면에서 hub를 가운데로 ang만큼 돌린 그림. mid = 구울 때의 기준점이 놓일 자리
static func _spin(out: Array, id: String, mid: Vector2, hub: Vector2, ang: float) -> void:
	var e := Art.at(id)
	var a: Vector2 = mid - e[3] - hub
	var pts := PackedVector2Array([a, a + Vector2(e[2].x, 0), a + e[2], a + Vector2(0, e[2].y)])
	var c := cos(ang)
	var s := sin(ang)
	var lo := INF
	var hi := -INF
	for i in 4:
		var u := pts[i].x / 32.0
		var w := (pts[i].x * 0.5 - pts[i].y) / Z
		var x := (u * c - w * s) * 32.0
		pts[i] = hub + Vector2(x, x * 0.5 - (u * s + w * c) * Z)
		lo = minf(lo, pts[i].x)
		hi = maxf(hi, pts[i].x)
	out.append([QUAD, lo, hi, e, pts])


static func _line(out: Array, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	out.append([LINE, minf(a.x, b.x) - w, maxf(a.x, b.x) + w, a, b, col, w])


static var _done := {}
static var _done_at := -1

## 이번 화면에서 이 띠를 처음 그리는지. 띠의 첫 칸이 화면 밖이면 그다음 칸이 대신 그려요
static func first(main: Vector2i, face: int, i: int) -> bool:
	if _done_at != Engine.get_process_frames():
		_done_at = Engine.get_process_frames()
		_done.clear()
	var key := Vector4i(main.x, main.y, face, i)
	if _done.has(key):
		return false
	_done[key] = true
	return true


static var _kept := {}             # 앞 모퉁이 칸 → [몇 번째 화면, 층들]. 띠마다 다시 셈하지 않게

static func layers(v: IsoView, id: String, main: Vector2i, o: Vector2, mid: Vector2, spin: float, turn: float) -> Array:
	var frame := Engine.get_process_frames()
	var was: Array = _kept.get(main, [])
	if not was.is_empty() and was[0] == frame and was[1] == o:
		return was[2]
	if _kept.size() > 90:
		_kept.clear()
	var out: Array = []
	match id:
		"gianteye": _wheel(out, "gianteye", o, mid, Vector3(10, 2.4, 392), 8.6, [1.8, 3.0], 26, "eye", 5, turn * 0.09)
		"bigwheel": _wheel(out, "bigwheel", o, mid, Vector3(6, 1.5, 246), 5.35, [1.15, 1.85], 16, "cabin", 4, turn * 0.15)
		"carousel": _carousel(out, o, mid, turn)
		"teacup":
			_pic(out, "Rteacup_a/0", mid)
			for front in 2:
				for i in 7:
					var a := TAU * i / 7.0 + 0.3 + turn * 0.55
					if int(cos(a) + sin(a) > 0.0) == front:
						_pic(out, "Rcup%d/%d" % [i, posmod(roundi((a + turn * (1.7 if i % 2 else -1.3)) / TAU * 32.0), 32)], _p(o, 3 + cos(a) * 1.95, 3 + sin(a) * 1.95, 7.4))
				if front == 0:
					_pic(out, "Rteacup_m/0", mid)
		"swing": _swing(out, o, mid, spin, turn)
		"drop":
			_pic(out, "Rdrop_a/0", mid)
			_pic(out, "Rdrop_b/0", mid - Vector2(0, lift(turn)))
		"ship":
			var ang := sin(turn * 1.55) * 0.86 * smoothstep(0.0, 1.0, spin)
			_pic(out, "Rship_a/0", mid)
			for k in 8:
				_spin(out, "Rship_%d/0" % k, mid, _p(o, 3.0, 0.8875 + 0.175 * k, 176), ang)
			_pic(out, "Rship_b/0", mid)
		"coaster":
			_pic(out, "m_coaster_0/0", mid)
			var w := way("coaster")
			var ride: float = w["all"]
			var t := (0.5 - 0.5 * cos(turn * 0.42)) * (ride - 1.0) + 0.7
			for k in 4:
				_car(out, o, along(w, t - 0.1 - k * 0.19), [0.42, 0.24, 0.42], Color("ffc832") if k == 0 else Color("2f6ea8"))
		"megacoaster":
			_pic(out, "Rmegacoaster_a/0", mid)
			var w := way("megacoaster")
			var t := mega_time(turn)
			var cars: Array = []
			for k in 6:
				# 빠르면 시간으로는 벌어지니까, 길이로 재서 붙여요
				cars.append([_behind(w, t, k * 0.98), k])
			cars.sort_custom(func(a: Array, b: Array) -> bool: return a[0][0].x + a[0][0].y < b[0][0].x + b[0][0].y)
			for c: Array in cars:
				_car(out, o, c[0], [0.45, 0.34, 0.5], Color("ffc832") if c[1] == 0 else Color("d8242a"))
			_pic(out, "Rmegacoaster_b/0", mid)
		"flume":
			_pic(out, "Rflume_a/0", mid)
			var w := way("flume")
			var ride: float = w["all"]
			for k in 3:
				var t := fposmod(turn + 3.0 + k * ride / 3.0, ride)
				_car(out, o, along(w, t), [0.78, 0.32, 0.4], Color("8a5a34"), minf(1.0, (ride - t) * 1.2) * minf(1.0, t * 2.0))
				var splash := t - float(w["t"][_landing(w)])
				if spin > 0.05 and splash > 0.0 and splash < 0.9:
					out.append([CALL, _p(o, 6.4, 10, 0).x - 70.0, _p(o, 6.4, 10, 0).x + 70.0, _spray.bind(_p(o, 6.5, 10.1, 14), splash / 0.9)])
		"volcano":
			_pic(out, "m_volcano_0/0", mid)
			if spin > 0.05:
				var top := _p(o, 8, 8, 398)
				out.append([CALL, top.x - 260.0, top.x + 260.0, _lava.bind(top, spin, turn)])
	_kept[main] = [frame, o, out]
	return out


static func _wheel(out: Array, id: String, o: Vector2, mid: Vector2, hub: Vector3, r: float, sides: Array, n: int, cab: String, cols: int, ang: float) -> void:
	_pic(out, "R%s_a/0" % id, mid)
	for i in 2:
		var by := Vector2(-32.0, 16.0) * (float(sides[i]) - hub.y)
		_spin(out, "R%s_r/0" % id, mid + by, _p(o, hub.x, hub.y, hub.z) + by, ang)
		if i == 0:
			for k in n:
				var a := TAU * k / n + 0.08 + ang
				_pic(out, "R%s%d/0" % [cab, k % cols], _p(o, hub.x + cos(a) * r, hub.y, hub.z + sin(a) * r * Z))
	_pic(out, "R%s_b/0" % id, mid)


static func _carousel(out: Array, o: Vector2, mid: Vector2, turn: float) -> void:
	var ang := turn * 0.5
	_pic(out, "Rcarousel_a/0", mid)
	var ponies: Array = []
	for i in 12:
		var a := TAU * i / 12.0 + 0.12 + ang
		var r := 3.3 if i % 2 else 2.6
		ponies.append([(cos(a) + sin(a)) * r, a, r, i])
	ponies.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var drum := false
	var shade := Color(0.8, 0.78, 0.82)      # 지붕 밑의 그늘
	for q: Array in ponies:
		if q[0] > 0.0 and not drum:
			drum = true
			_pic(out, "Rcarousel_m/0", mid, shade)
		var u: float = 4.5 + cos(q[1]) * q[2]
		var w: float = 4.5 + sin(q[1]) * q[2]
		_line(out, _p(o, u, w, 12), _p(o, u, w, 128), Color(0.72, 0.56, 0.24), 2.4)
		_pic(out, "Rpony%d/%d" % [q[3] % 4, posmod(roundi((q[1] + PI * 0.5) / TAU * 16.0), 16)], _p(o, u, w, 34.0 + 11.0 * sin(q[3] * 2.1 + turn * 1.9)), shade)
	_pic(out, "Rcarousel_%d/0" % (int(fposmod(ang, TAU / 10.0) / (TAU / 10.0) * 6.0) % 6), mid)


static func _swing(out: Array, o: Vector2, mid: Vector2, spin: float, turn: float) -> void:
	var fly := smoothstep(0.0, 1.0, spin)
	var r := 1.95 + 1.35 * fly
	var z := 38.0 + 40.0 * fly
	for front in 2:
		if front == 1:
			_pic(out, "Rswing_a/0", mid)
		for i in 16:
			var a := TAU * i / 16.0 + turn * 1.05
			var c := cos(a)
			var s := sin(a)
			if int(c + s > 0.0) != front:
				continue
			var seat := _p(o, 3 + c * r, 3 + s * r, z)
			_line(out, _p(o, 3 + c * 1.95, 3 + s * 1.95, 148), seat - Vector2(0, 12), Color(0.55, 0.57, 0.58), 1.2)
			_pic(out, "Rchair%d/%d" % [i % 2, posmod(roundi((a + PI * 0.5) / TAU * 32.0), 32)], seat)


## 낙하탑의 의자가 지금 얼마나 올라가 있는지 (픽셀)
static func lift(turn: float) -> float:
	var t := fposmod(turn, 17.0)
	if t < 2.0:
		return 0.0
	if t < 10.0:
		return 356.0 * smoothstep(2.0, 10.0, t)
	if t < 12.0:
		return 356.0
	if t < 12.95:
		return lerpf(356.0, 84.0, pow((t - 12.0) / 0.95, 2.0))
	return 84.0 * (1.0 - smoothstep(12.95, 14.6, t))


## 길에서 time초째 자리보다 back칸만큼 뒤
static func _behind(w: Dictionary, time: float, back: float) -> Array:
	var times: PackedFloat32Array = w["t"]
	var at: PackedVector3Array = w["at"]
	var i := clampi(times.bsearch(time) - 1, 0, times.size() - 2)
	var from: Vector3 = along(w, time)[0]
	var left := back
	var n := at.size()
	for k in 60:
		var j := posmod(i - k, n)
		var d := from.distance_to(at[j])
		if d >= left:
			return [from.lerp(at[j], left / maxf(d, 0.0001)), w["to"][j], w["up"][j]]
		left -= d
		from = at[j]
	return [from, w["to"][i], w["up"][i]]


static var _land_at := -1
static func _landing(w: Dictionary) -> int:
	if _land_at < 0:
		for i in w["at"].size():
			if w["at"][i].y > 9.75:
				_land_at = i
				break
	return _land_at


## 레일 위의 차 한 칸. half = 길이, 폭, 높이의 절반(칸). 어느 쪽으로 기울어도, 거꾸로 서도 보이는 면만 그려요
static func _car(out: Array, o: Vector2, where: Array, half: Array, col: Color, alpha := 1.0) -> void:
	var c: Vector3 = where[0]
	var at := _p(o, c.x, c.y, c.z * Z)
	out.append([CALL, at.x - 54.0, at.x + 54.0, _draw_car.bind(o, where, half, Color(col, alpha))])


const EYE := Vector3(0.612, 0.612, 0.5)
const SUN := Vector3(-0.35, 0.45, 0.82)

static func _draw_car(v: IsoView, tone: Color, o: Vector2, where: Array, half: Array, col: Color) -> void:
	var f: Vector3 = where[1]
	var up: Vector3 = where[2]
	var c: Vector3 = where[0] + up * float(half[2]) * 0.55
	var r := f.cross(up).normalized()
	var l: float = half[0]
	var w: float = half[1]
	var h: float = half[2]
	var parts := [[c, l, w, h * 0.5, col], [c + up * h * 0.62 - f * l * 0.5, l * 0.14, w * 0.8, h * 0.5, Color(0.13, 0.13, 0.15, col.a)], [c + up * h * 0.62 + f * l * 0.32, l * 0.14, w * 0.8, h * 0.5, Color(0.13, 0.13, 0.15, col.a)]]
	parts.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).dot(EYE) < (b[0] as Vector3).dot(EYE))
	for q: Array in parts:
		var axes := [[f, q[1], r, q[2], up, q[3]], [r, q[2], f, q[1], up, q[3]], [up, q[3], f, q[1], r, q[2]]]
		for x: Array in axes:
			var n: Vector3 = x[0]
			if n.dot(EYE) < 0.0:
				n = -n
			var mid: Vector3 = q[0] + n * float(x[1])
			var a: Vector3 = x[2] * float(x[3])
			var b: Vector3 = x[4] * float(x[5])
			var lit := 0.52 + 0.62 * maxf(0.0, n.dot(SUN))
			var k: Color = q[4] * Color(lit, lit, lit) * tone
			var pts := PackedVector2Array()
			for s: Vector3 in [mid - a - b, mid + a - b, mid + a + b, mid - a + b]:
				pts.append(_p(o, s.x, s.y, s.z * Z))
			v._m.poly(pts, k)


static func _spray(v: IsoView, tone: Color, at: Vector2, k: float) -> void:
	for i in 14:
		var a := PI * i / 13.0
		var q := at + Vector2(cos(a) * 52.0 * k, -sin(a) * 60.0 * sin(k * PI) + 10.0 * k)
		v._m.circle(q, 6.0 * (1.0 - k * 0.6), Color(0.86, 0.95, 1.0, 0.7 * (1.0 - k)) * tone)


## 화산이 뿜는 불똥과 연기
static func _lava(v: IsoView, tone: Color, top: Vector2, spin: float, turn: float) -> void:
	var hot := _hot(v)
	for i in 7:
		var k := fposmod(turn * 0.16 + i / 7.0, 1.0)
		v._m.circle(top + Vector2(sin(i * 2.0 + turn * 0.4) * 16.0 + 50.0 * k * k, -170.0 * k - 10.0), 16.0 + 40.0 * k, Color(0.34, 0.3, 0.3, 0.3 * spin * sin(k * PI)) * tone)
	v._m.sprite(Art.at("pool"), top - Vector2(0, 14), Color(hot.r, 0.42 * hot.g, 0.12 * hot.b, 0.8 * spin * tone.a), 3.0 + 0.2 * sin(turn * 7.0))
	for i in 40:
		var k := fposmod(turn * (0.42 + 0.05 * (i % 4)) + i * 0.381, 1.0)
		var a := i * 2.399
		var q := top + Vector2(cos(a) * (20.0 + 150.0 * k) * (0.5 + 0.1 * (i % 6)), -(430.0 + 30.0 * (i % 5)) * k + 620.0 * k * k)
		v._m.sprite(Art.at("bulb"), q, Color(hot.r, lerpf(0.75, 0.25, k) * hot.g, 0.15 * hot.b, spin * tone.a * (1.0 - k * k)), 2.4 - 1.2 * k)


# ---------------------------------------------------------------- 띠로 잘라 그리기

## 화면의 가로 lo~hi 사이만. 맨 가장자리 띠는 밖으로 나간 것까지 (lo = -INF, hi = INF)
static func paint(v: IsoView, list: Array, lo: float, hi: float, tone: Color) -> void:
	for it: Array in list:
		if it[2] <= lo or it[1] >= hi:
			continue
		var whole: bool = it[1] >= lo and it[2] <= hi
		match int(it[0]):
			SPRITE:
				var e: Array = it[3]
				var col: Color = tone * it[5]
				if whole:
					v._m.sprite(e, it[4], col)
				else:
					var w: float = e[2].x
					var k0 := maxf(0.0, (lo - float(it[1])) / w)
					var k1 := minf(1.0, (hi - float(it[1])) / w)
					v._m.sprite([e[0] + Vector2(e[1].x * k0, 0), Vector2(e[1].x * (k1 - k0), e[1].y), Vector2(w * (k1 - k0), e[2].y), Vector2(0, e[3].y)], Vector2(float(it[1]) + w * k0, it[4].y), col)
				continue
			QUAD:
				v._m.pad()
				var from := v._m.pts.size()
				var e: Array = it[3]
				v._m.quad(e, it[4], PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), tone)
				if not whole:
					_trim(v, from, lo, hi)
			LINE:
				v._m.pad()
				var from := v._m.pts.size()
				v._m.line(it[3], it[4], tone * it[5], it[6])
				if not whole:
					_trim(v, from, lo, hi)
			CALL:
				v._m.pad()
				var from := v._m.pts.size()
				(it[3] as Callable).call(v, tone)
				if not whole:
					_trim(v, from, lo, hi)


static func _trim(v: IsoView, from: int, lo: float, hi: float) -> void:
	if lo > -INF:
		v._m.cut(from, Vector2(lo, 0), Vector2.LEFT)
	if hi < INF:
		v._m.cut(from, Vector2(hi, 0), Vector2.RIGHT)


# ---------------------------------------------------------------- 전구

## 밤에는 화면 전체에 어두운 색이 곱해져서, 그만큼 1보다 밝게 그려야 빛나 보여요. 푸른 밤빛에 물들지 않게 색마다 따로 되돌려요
static func _hot(v: IsoView) -> Color:
	return Color.WHITE.lerp(Color(7.2, 6.1, 3.8), v.world.darkness)


static var _strings := {}

## 전구들의 자리: [Vector3(가로, 깊이, 높이), 색 번호]. 움직이는 것에 달린 전구는 _live가 따로 놓아요
static func strings(id: String) -> Array:
	if _strings.has(id):
		return _strings[id]
	var out: Array = []
	var row := func(a: Vector3, b: Vector3, n: int, col: int, step := 0) -> void:
		for i in n:
			out.append([a.lerp(b, (i + 0.5) / n), (col + i * step) % GLOW.size()])
	var ring := func(u: float, v: float, r: float, z: float, n: int, col: int, step := 0) -> void:
		for i in n:      # 앞에서 보이는 반쪽만
			var a := -PI * 0.25 + PI * (i + 0.5) / n
			out.append([Vector3(u + cos(a) * r, v + sin(a) * r, z), (col + i * step) % GLOW.size()])
	match id:
		"carousel": ring.call(4.5, 4.5, 4.34, 147.0, 15, 6); ring.call(4.5, 4.5, 4.34, 128.0, 15, 0)
		"teacup": ring.call(3.0, 3.0, 2.92, 5.0, 14, 1, 1)
		"swing": ring.call(3.0, 3.0, 2.14, 154.0, 12, 0, 1)
		"drop":
			row.call(Vector3(1.84, 1.84, 80), Vector3(1.84, 1.84, 436), 18, 5)
			row.call(Vector3(1.18, 1.84, 80), Vector3(1.18, 1.84, 436), 18, 2)
			ring.call(1.5, 1.5, 0.64, 444.0, 6, 0)
		"ship":
			row.call(Vector3(1.2, 2.62, 10), Vector3(3.0, 2.62, 172), 9, 0)
			row.call(Vector3(4.8, 2.62, 10), Vector3(3.0, 2.62, 172), 9, 0)
			row.call(Vector3(0.2, 2.8, 7), Vector3(5.8, 2.8, 7), 9, 2)
		"coaster":
			for i in 26:
				out.append([Vector3(0.8 + i * 0.82, 1.34, _hill(0.8 + i * 0.82) + 2.0), 6 if i % 2 else 1])
			for i in 12:
				out.append([Vector3(12.6 + cos(TAU * i / 12.0) * 2.35, 1.34, 112.0 + sin(TAU * i / 12.0) * 2.35 * Z), 0])
		"megacoaster":
			var at: PackedVector3Array = way("megacoaster")["at"]
			for i in range(0, at.size(), 5):
				out.append([Vector3(at[i].x, at[i].y, at[i].z * Z - 3.0), 0 if i % 2 else 4])
			row.call(Vector3(3.9, 13.95, 62), Vector3(13.1, 13.95, 62), 16, 2)
		"gianteye":
			row.call(Vector3(4.0, 4.24, 10), Vector3(10, 3.84, 372), 16, 6)
			row.call(Vector3(16.0, 4.24, 10), Vector3(10, 3.84, 372), 16, 6)
			row.call(Vector3(6.0, 5.02, 47), Vector3(14.0, 5.02, 47), 18, 0)
		"bigwheel":
			row.call(Vector3(3.0, 2.6, 10), Vector3(6, 2.6, 232), 9, 6)
			row.call(Vector3(9.0, 2.6, 10), Vector3(6, 2.6, 232), 9, 6)
		"bigtop":
			for k in 5:
				var a := -0.5 + k * 0.64
				row.call(Vector3(4.5 + cos(a) * 4.4, 4.5 + sin(a) * 4.4, 78), Vector3(4.5 + cos(a) * 0.6, 4.5 + sin(a) * 0.6, 188), 8, k)
			ring.call(4.5, 4.5, 4.44, 74.0, 16, 0)
		"parkgate":
			row.call(Vector3(5.0, 2.9, 126), Vector3(16.0, 2.9, 126), 20, 6)
			row.call(Vector3(5.0, 2.9, 199), Vector3(16.0, 2.9, 199), 20, 6)
			for u: float in [2.0, 19.0]:
				ring.call(u, 2.0, 1.86, 232.0, 7, 1)
			for u: float in [4.3, 16.7]:
				ring.call(u, 2.1, 0.8, 168.0, 5, 0)
		"bastion": ring.call(2.5, 2.5, 2.75, 436.0, 9, 0)
		"guard": ring.call(2.5, 2.5, 2.4, 226.0, 8, 0)
		"gatehouse":
			row.call(Vector3(4.0, 4.05, 150), Vector3(11.0, 4.05, 150), 12, 0)
		"curtainwall": row.call(Vector3(0, 2.02, 88), Vector3(5, 2.02, 88), 6, 6)
		"flume":
			for p: Vector3 in smooth(CHUTE, 14, false):
				out.append([p + Vector3(0.62, 0.3, 14), 2])
			row.call(Vector3(0.3, 11.8, 13), Vector3(17.7, 11.8, 13), 18, 2)
		"goldhill": row.call(Vector3(1.0, 11.9, 60), Vector3(19.0, 11.9, 60), 14, 4)
		"rocket": ring.call(2.5, 2.5, 1.0, 330.0, 5, 2); ring.call(2.5, 2.5, 1.5, 60.0, 6, 4)
		"robot": out.append([Vector3(1.3, 1.62, 138), 2]); out.append([Vector3(0.9, 1.62, 138), 2])
		"supertree":
			for k in 3:
				ring.call(2.0, 2.0, 1.0 + k * 0.45, 250.0 + k * 34.0, 5 + k * 2, 5 if k % 2 else 2)
		"geodome": ring.call(7, 7, 6.6, 120.0, 14, 2); ring.call(7, 7, 5.7, 300.0, 12, 5); ring.call(7, 7, 3.2, 420.0, 8, 2)
		"biodome": row.call(Vector3(0.2, 7.9, 12), Vector3(9.8, 7.9, 12), 12, 3); row.call(Vector3(9.9, 0.2, 12), Vector3(9.9, 7.8, 12), 9, 3)
		"galleon":
			row.call(Vector3(1.0, 4.4, 96), Vector3(7.5, 2.6, 380), 14, 0)
			row.call(Vector3(14.0, 4.4, 86), Vector3(7.5, 2.6, 380), 14, 0)
		"pyramid":
			row.call(Vector3(0.4, 13.6, 12), Vector3(7, 7.1, 312), 18, 0)
			row.call(Vector3(13.6, 13.6, 12), Vector3(7.1, 7.1, 312), 18, 0)
			row.call(Vector3(13.6, 0.4, 12), Vector3(7.1, 7, 312), 18, 0)
		"pagoda":
			for k in 5:
				row.call(Vector3(0.6 + k * 0.26, 5.6 - k * 0.26, 47 + k * 61), Vector3(5.6 - k * 0.26, 5.6 - k * 0.26, 47 + k * 61), 5, 1)
		"redtower":
			for u: float in [0.7, 8.3]:
				row.call(Vector3(u, 1.7, 40), Vector3(u, 1.4, 430), 14, 1)
		"stallc", "stallf": row.call(Vector3(0.05, 1.02, 45), Vector3(1.95, 1.02, 45), 4, 0 if id == "stallc" else 2)
		"lollipop": out.append([Vector3(0.6, 0.6, 98), 1])
		"hotair": out.append([Vector3(2.5, 2.5, 116), 4])
		"mushroom": out.append([Vector3(2.9, 3.1, 30), 0]); out.append([Vector3(3.1, 2.7, 30), 0])
		"fountain": ring.call(3, 3, 2.75, 16.0, 12, 2)
		"bandstand": ring.call(2.5, 2.5, 2.3, 92.0, 10, 0)
		"pavilion": row.call(Vector3(0.1, 3.95, 70), Vector3(3.95, 3.95, 70), 6, 0); row.call(Vector3(3.95, 0.1, 70), Vector3(3.95, 3.95, 70), 6, 0)
		"donut": ring.call(1.0, 0.86, 0.1, 94.0, 1, 1)
		"cone": out.append([Vector3(0.5, 0.5, 116), 6])
		"mill": out.append([Vector3(2.5, 4.4, 120), 0])
		"lighthouse": out.append([Vector3(1.5, 1.5, 240), 6])
	_strings[id] = out
	return out


## 기구 하나의 전구를 켜요. lay = 1이면 가로세로를 바꿔 놓은 것
static func bulbs(v: IsoView, id: String, lay: int, o: Vector2, col: Color, spin: float, turn: float, salt: int) -> void:
	var e := Art.at("bulb")
	var hot := _hot(v)
	var beat := int(v._time * 4.0) + salt
	var list := strings(id)
	for i in list.size():
		var p: Vector3 = list[i][0]
		_bulb(v, e, _p(o, p.y if lay else p.x, p.x if lay else p.y, p.z), GLOW[list[i][1]], hot, posmod(i - beat, 4) != 0, spin * col.a)
	if spin <= 0.02:
		return
	# 움직이는 것에 달린 전구
	match id:
		"gianteye", "bigwheel":
			var big := id == "gianteye"
			var hub := Vector3(10, 3.06, 392) if big else Vector3(6, 1.9, 246)
			var r := 8.6 if big else 5.35
			var ang := turn * (0.09 if big else 0.15)
			var n := 52 if big else 32
			for i in n:
				var a := ang + TAU * i / n
				_bulb(v, e, _p(o, hub.x + cos(a) * r, hub.y, hub.z + sin(a) * r * Z), GLOW[(i / 4 + beat / 6) % 4], hot, posmod(i - beat, 4) != 0, spin * col.a)
			for i in 12:
				var a := ang + TAU * i / 12.0
				for k in range(2, 6):
					var q := r * k / 6.0
					_bulb(v, e, _p(o, hub.x + cos(a) * q, hub.y, hub.z + sin(a) * q * Z), GLOW[(k + beat / 6) % GLOW.size()], hot, posmod(k - beat, 5) != 0, spin * col.a, 0.8)
		"carousel":
			for i in 10:
				var a := TAU * i / 10.0 + turn * 0.5
				if cos(a) + sin(a) > -0.7:
					for k in 5:
						var r := lerpf(4.1, 1.5, k / 4.0)
						_bulb(v, e, _p(o, 4.5 + cos(a) * r, 4.5 + sin(a) * r, lerpf(156, 210, k / 4.0)), GLOW[(i + k) % 4], hot, posmod(k - beat, 5) != 0, spin * col.a, 0.8)


static func _bulb(v: IsoView, e: Array, at: Vector2, col: Color, hot: Color, on: bool, alpha: float, k := 1.0) -> void:
	if alpha <= 0.03 or not v._view.has_point(at):
		return
	# 꺼지는 차례의 전구는 어둡고 작아요
	var b := 1.0 if on else 0.4
	v._m.sprite(e, at, Color(col.r * col.r * hot.r * b, col.g * col.g * hot.g * b, col.b * col.b * hot.b * b, alpha), k * (1.6 if on else 1.0))
