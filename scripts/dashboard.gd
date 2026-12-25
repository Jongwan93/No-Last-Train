class_name Dashboard
extends UiPanel
## 탈것 계기판. 타고 있는 동안만 화면 아래 가운데에 나와요. 자전거와 말에는 없어요.
## 왼쪽 = 엔진 회전수와 연료, 가운데 = 속도와 달린 거리, 오른쪽 = 기어와 배터리 (포가 달린 차는 남은 포탄).
## 두 바퀴는 가운데 하나만 있고, 헬기와 비행기는 왼쪽이 높이예요.

const KMH := Vehicle.KM * 3600.0  # 1초에 움직이는 거리 → 시속
const START := PI * 0.78          # 바늘이 0일 때의 방향
const SPAN := PI * 1.44
const FACE := Color("07080b")
const BLUE := Color("2f7dff")
const LIT := Color("eef2f6")
const ORANGE := Color("ff6a2a")
const GEARS: Array[float] = [0.0, 18.0, 38.0, 62.0, 90.0, 125.0, 170.0, 400.0]

var _speed := 0.0                 # 바늘은 조금 늦게 따라가요
var _fuel := 0.0
var _rpm := 0.0
var _push := 0.0                  # 밟는 정도: + 가속, - 충전(브레이크)
var _blink := 0.0
var _was_speed := 0.0
var _turn := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var car := player.vehicle if player != null else null
	var was := visible
	visible = car != null and not car.kind in ["bicycle", "horse", "handcar"]
	if not visible:
		return
	var one := _single(car)
	size = Vector2(236, 218) if one else Vector2(664, 218)
	scale = Vector2.ONE * 1.1
	var room := get_viewport_rect().size
	position = Vector2((room.x - size.x * scale.x) * 0.5, room.y - 8.0 - size.y * scale.y)
	if not was:
		# 시동을 걸면 바늘이 바닥에서 올라와요
		_fuel = 0.0
		_speed = 0.0
		_rpm = 0.0
	_blink += delta
	var now := absf(car.speed) * KMH
	_speed = lerpf(_speed, now, minf(1.0, delta * 8.0))
	_fuel = lerpf(_fuel, car.fuel_pct() / 100.0, minf(1.0, delta * 3.0))
	var inp := player._input_dir()
	var gas := -inp.y if car.speed >= -5.0 else absf(inp.y)
	_turn = signi(roundi(inp.x))
	_push = lerpf(_push, clampf(gas, -1.0, 1.0) if now > 1.0 or gas > 0.0 else 0.0, minf(1.0, delta * 5.0))
	_rpm = lerpf(_rpm, _engine(car, now, maxf(0.0, gas)), minf(1.0, delta * 7.0))
	queue_redraw()


func _single(car: Vehicle) -> bool:
	return car.kind in ["motorcycle", "scooter"]


## 엔진 회전수(천 번): 기어가 바뀔 때마다 떨어졌다가 다시 올라요
func _engine(car: Vehicle, now: float, gas: float) -> float:
	if car.stats()["tank"] > 0.0 and (car.fuel <= 0.0 or car.rowing()):
		return 0.0
	if now < 2.0:
		return 0.8 + gas * 0.6
	for i in GEARS.size() - 1:
		if now < GEARS[i + 1]:
			var k := (now - GEARS[i]) / (minf(GEARS[i + 1], 230.0) - GEARS[i])
			return lerpf(1.2 if i == 0 else 1.9, 4.2, k) + gas * 0.8
	return 4.0


func _draw() -> void:
	var car := player.vehicle
	if car == null:
		return
	var one := _single(car)
	var mid := Vector2(size.x * 0.5, 112)
	# 검은 몸체와 위쪽 챙
	box(Rect2(0, 14, size.x, size.y - 14), Color("0d0e11", 0.96), 58, Color("2a2c31"))
	box(Rect2(5, 19, size.x - 10, size.y - 24), Color("131418"), 54)
	if not one:
		if car.stats()["medium"] == "air":
			_height(Vector2(114, 120), 86.0, car)
		else:
			_tach(Vector2(114, 120), 86.0)
		_power(Vector2(size.x - 114, 120), 86.0, car)
	_speedo(mid, 104.0, car, one)
	_lamps(mid, car, one)


# ---------------------------------------------------------------- 그리는 조각

## 은빛 테두리, 검은 판, 파랗게 빛나는 안쪽
func _dial(c: Vector2, r: float, glow: float) -> void:
	draw_circle(c, r + 2.0, Color("050507"))
	for i in 48:
		# 위쪽은 하늘이 비쳐 밝고 아래로 갈수록 어두워요
		var a := TAU * i / 48.0
		var lit := 0.5 - 0.5 * sin(a) + 0.18 * cos(a * 3.0 + 0.6)
		draw_arc(c, r - 1.5, a - 0.01, a + TAU / 48.0 + 0.01, 4, Color("4b4f55").lerp(Color("eef1f4"), clampf(lit, 0.0, 1.0)), 5.0, true)
	draw_arc(c, r - 4.6, 0, TAU, 72, Color("1a1c20"), 1.6, true)
	draw_circle(c, r - 5.4, FACE)
	for i in 7:
		draw_circle(c, glow * (1.0 + (6 - i) * 0.085), Color(0.1, 0.36, 0.95, 0.05 + i * 0.012))
	for i in 5:
		draw_circle(c, glow * (0.94 - i * 0.17), Color(0.03 + i * 0.012, 0.11 + i * 0.035, 0.32 + i * 0.075, 0.55))
	draw_arc(c, glow, 0, TAU, 64, Color(0.35, 0.66, 1.0, 0.85), 1.6, true)


func _ticks(c: Vector2, r: float, n: int, fine: int, red_from := 999) -> void:
	for i in n * fine + 1:
		var way := Vector2.from_angle(START + SPAN * i / (n * fine))
		var big := i % fine == 0
		var col := Color("ff3b30") if i >= red_from * fine else LIT
		draw_line(c + way * (r - 7.0), c + way * (r - (15.0 if big else 11.0)), col if big else Color(col, 0.65), 2.2 if big else 1.1, true)


func _number(at: Vector2, s: String, px: int, col := LIT) -> void:
	text(at + Vector2(-30, px * 0.36), s, px, col, HORIZONTAL_ALIGNMENT_CENTER, 60.0)


## 끝으로 갈수록 가늘어지는 주황 바늘
func _needle(c: Vector2, k: float, from: float, to: float) -> void:
	var way := Vector2.from_angle(START + SPAN * clampf(k, 0.0, 1.0))
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + way * from + side * 2.8, c + way * to + side * 0.7, c + way * to - side * 0.7, c + way * from - side * 2.8]), ORANGE)
	draw_line(c + way * from, c + way * to, Color(1.0, 0.72, 0.5, 0.8), 0.9, true)


## 아래쪽에 가로로 휜 막대 눈금 (연료, 배터리, 포탄). k = 채운 정도
func _bar(c: Vector2, r: float, k: float, left: String, right: String, col: Color, n := 10) -> void:
	for i in n:
		var a := lerpf(PI * 0.69, PI * 0.31, (i + 0.08) / n)
		var b := lerpf(PI * 0.69, PI * 0.31, (i + 0.86) / n)
		draw_arc(c, r - 13.0, b, a, 5, col if (i + 0.5) / n <= k else Color("24272d"), 6.0, true)
	_number(c + Vector2.from_angle(PI * 0.735) * (r - 14.0), left, 11, Color("ff5a48") if k < 0.15 else DIM)
	_number(c + Vector2.from_angle(PI * 0.265) * (r - 14.0), right, 11, DIM)


func _tach(c: Vector2, r: float) -> void:
	_dial(c, r, 34.0)
	draw_arc(c, r - 9.0, START + SPAN * 6.0 / 7.0, START + SPAN, 12, Color("d92b22"), 4.0, true)
	_ticks(c, r, 7, 4, 6)
	for i in 8:
		_number(c + Vector2.from_angle(START + SPAN * i / 7.0) * (r - 25.0), str(i), 15, Color("ff5a4e") if i >= 6 else LIT)
	_needle(c, _rpm / 7.0, 36.0, r - 12.0)
	_number(c + Vector2(0, -5), "x1000", 11, LIT)
	_number(c + Vector2(0, 8), "rpm", 11, DIM)
	_bar(c, r, _fuel, "E", "F", ORANGE if _fuel < 0.15 else LIT)
	_pump(c + Vector2(0, r - 27.0), Color("ffb020") if _fuel < 0.15 else DIM)


func _height(c: Vector2, r: float, car: Vehicle) -> void:
	_dial(c, r, 34.0)
	_ticks(c, r, 5, 5)
	for i in 6:
		_number(c + Vector2.from_angle(START + SPAN * i / 5.0) * (r - 25.0), str(i), 15)
	_needle(c, clampf(car.alt, 0.0, 1.0) * 0.72, 36.0, r - 12.0)
	_number(c + Vector2(0, -5), "ALT", 12)
	_number(c + Vector2(0, 8), "x100m", 10, DIM)
	_bar(c, r, _fuel, "E", "F", ORANGE if _fuel < 0.15 else LIT)
	_pump(c + Vector2(0, r - 27.0), Color("ffb020") if _fuel < 0.15 else DIM)


func _speedo(c: Vector2, r: float, car: Vehicle, one: bool) -> void:
	var top: int = 360 if car.kind == "plane" else 220
	var step := 40 if top > 220 else 20
	var n := top / step
	_dial(c, r, 56.0)
	_ticks(c, r, n, 4)
	for i in n + 1:
		_number(c + Vector2.from_angle(START + SPAN * i / n) * (r - 25.0), str(i * step), 13 if step > 20 or i % 2 == 0 else 12)
	_needle(c, _speed / top, 58.0, r - 12.0)
	# 가운데 화면
	var km := car.trip
	if one:
		_number(c + Vector2(0, -26), _gear(car), 24)
		_number(c + Vector2(0, -2), "A %.1f km" % km, 11)
		_number(c + Vector2(0, 13), "ODO %d" % int(car.odometer()), 11, DIM)
		_bar(c, r, _fuel, "E", "F", ORANGE if _fuel < 0.15 else LIT)
		_pump(c + Vector2(0, r - 30.0), Color("ffb020") if _fuel < 0.15 else DIM)
	else:
		_number(c + Vector2(0, -26), "주행거리", 11, Color("9cc4ff"))
		_number(c + Vector2(-34, -7), "A", 12, Color("9cc4ff"))
		text(c + Vector2(-46, -2), "%.1f km" % km, 14, LIT, HORIZONTAL_ALIGNMENT_RIGHT, 88.0)
		draw_line(c + Vector2(-42, 6), c + Vector2(42, 6), Color(0.5, 0.72, 1.0, 0.45), 1.0)
		text(c + Vector2(-44, 21), "ODO", 10, Color("9cc4ff"))
		text(c + Vector2(-46, 22), "%d km" % int(car.odometer()), 12, LIT, HORIZONTAL_ALIGNMENT_RIGHT, 90.0)
	_number(c + Vector2(0, r - 14.0) if not one else c + Vector2(0, 30), "km/h", 10, DIM)


func _gear(car: Vehicle) -> String:
	if car.rowing():
		return "N"
	return "P" if absf(car.speed) < 8.0 else ("R" if car.speed < 0.0 else "D")


## 오른쪽: 위쪽 띠는 밟으면 파랗게(ASSIST), 브레이크를 밟으면 초록(CHARGE)으로 차올라요
func _power(c: Vector2, r: float, car: Vehicle) -> void:
	_dial(c, r, 34.0)
	var n := 11
	for side: float in [-1.0, 1.0]:
		var full := maxf(0.0, _push * side) * n
		for i in n:
			var a := -PI * 0.5 + side * (0.12 + i * 0.165)
			var on := i + 0.4 < full
			var col := (Color("3f9bff") if side > 0.0 else Color("37d67a")) if on else Color("2a2e35")
			draw_line(c + Vector2.from_angle(a) * (r - 9.0), c + Vector2.from_angle(a) * (r - 19.0), col, 5.0, true)
	_number(c + Vector2(-27, -r + 37.0), "CHARGE", 9, Color("37d67a"))
	_number(c + Vector2(27, -r + 37.0), "ASSIST", 9, Color("5aa9ff"))
	_number(c + Vector2(0, -1), _gear(car), 38)
	if car.stats().has("gun"):
		var most: int = Vehicle.GUNS[car.stats()["gun"]]["rounds"]
		_bar(c, r, float(car.shells) / most, "0", str(most), Color("ffb020") if car.reload > 0.3 else LIT, 14 if most > 20 else most)
		_number(c + Vector2(0, r - 29.0), str(car.shells), 12)
	else:
		_bar(c, r, 0.25 + 0.6 * clampf(_fuel * 1.4, 0.0, 1.0), "L", "H", Color("5aa9ff"))
		_battery(c + Vector2(0, r - 28.0))


func _battery(c: Vector2) -> void:
	var DIM := ORANGE if player.vehicle != null and player.vehicle.motor() and player.vehicle.part("battery") < 0.2 else Dashboard.DIM
	draw_rect(Rect2(c + Vector2(-7, -4), Vector2(14, 9)), DIM, false, 1.2)
	draw_rect(Rect2(c + Vector2(-5, -6), Vector2(3, 2)), DIM)
	draw_rect(Rect2(c + Vector2(2, -6), Vector2(3, 2)), DIM)


func _pump(c: Vector2, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-5, -6), Vector2(7, 11)), col)
	draw_rect(Rect2(c + Vector2(-4, -5), Vector2(5, 3)), FACE)
	draw_polyline(PackedVector2Array([c + Vector2(2, -4), c + Vector2(5, -2), c + Vector2(5, 3), c + Vector2(2, 3)]), col, 1.2, true)


## 켜진 등은 둘레가 은은하게 번져요. 꺼진 등은 거의 안 보여요.
func _glow(at: Vector2, on: bool, col: Color) -> Color:
	if on:
		draw_circle(at, 13.0, Color(col, 0.10))
		draw_circle(at, 9.0, Color(col, 0.12))
	return col if on else Color("24262b")


func _lamps(mid: Vector2, car: Vehicle, one: bool) -> void:
	var tick := fmod(_blink, 0.7) < 0.38
	var far := 74.0 if one else 122.0
	for side: float in [-1.0, 1.0]:
		var at := Vector2(mid.x + side * far, 30.0)
		var c := _glow(at, tick and _turn == int(side) and absf(car.speed) > 8.0, Color("35e06a"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(9 * side, 0), at + Vector2(0, -8), at + Vector2(0, -3.4), at + Vector2(-8 * side, -3.4), at + Vector2(-8 * side, 3.4), at + Vector2(0, 3.4), at + Vector2(0, 8)]), c)
	var hurt := car.hp_pct()
	var low: bool = car.fuel_pct() <= 15 and car.stats()["tank"] > 0.0
	var y := 196.0
	var xs: Array = [-60.0, 60.0, -76.0, 76.0] if one else [-122.0, -104.0, 104.0, 122.0]
	if one:
		y = 178.0
	# 전조등 (초록)
	var at := Vector2(mid.x + xs[0], y)
	var col := _glow(at, player.light_on, Color("35e06a"))
	draw_arc(at + Vector2(1, 0), 4.6, -PI * 0.5, PI * 0.5, 10, col, 2.0, true)
	draw_line(at + Vector2(1, -4.6), at + Vector2(1, 4.6), col, 1.6)
	for i in 3:
		draw_line(at + Vector2(-2, -3.4 + i * 3.4), at + Vector2(-8, -2.0 + i * 3.4), col, 1.3, true)
	# 연료 부족 (노랑)
	at = Vector2(mid.x + xs[1], y if one else y + 6.0)
	_pump(at, _glow(at, low and (car.fuel_pct() > 5 or tick), Color("ffc021")))
	# 엔진 고장 (노랑 → 깜박이는 빨강)
	at = Vector2(mid.x + xs[2], y - (16.0 if one else -6.0))
	col = _glow(at, hurt <= 60 and (hurt > 25 or tick), Color("ff3b30") if hurt <= 25 else Color("ffb020"))
	draw_rect(Rect2(at + Vector2(-7, -3), Vector2(12, 8)), col)
	draw_rect(Rect2(at + Vector2(-4, -6), Vector2(6, 3)), col)
	draw_rect(Rect2(at + Vector2(5, -1), Vector2(3, 5)), col)
	# 멈춰 있을 때의 주차 브레이크 (빨강)
	at = Vector2(mid.x + xs[3], y - (16.0 if one else 0.0))
	col = _glow(at, absf(car.speed) < 8.0, Color("ff3b30"))
	draw_arc(at, 5.4, 0, TAU, 20, col, 1.5, true)
	_number(at, "P", 9, col)
