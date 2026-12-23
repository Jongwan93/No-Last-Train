class_name Dashboard
extends UiPanel
## 탈것 계기판. 타고 있는 동안만 화면 아래 가운데에 나와요. 자전거에는 없어요.
## 왼쪽 큰 바늘 = 속도, 오른쪽 작은 바늘 = 연료, 가운데 등 = 전조등, 연료 부족, 고장.
## 헬기와 비행기에는 높이 바늘이 하나 더 있어요.

const TOP_KMH := {"car": 100, "motorcycle": 100, "boat": 60, "helicopter": 140, "plane": 200}
const KMH := 0.075                # 1초에 움직이는 거리 → 시속
const START := PI * 0.8           # 바늘이 0일 때의 방향
const SPAN := PI * 1.4

var _speed := 0.0                 # 바늘은 조금 늦게 따라가요
var _fuel := 0.0
var _blink := 0.0


func _ready() -> void:
	size = Vector2(400, 132)
	position = Vector2(440, 580)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var car := player.vehicle if player != null else null
	var was := visible
	visible = car != null and car.kind != "bicycle"
	if not visible:
		return
	if not was:
		_fuel = 0.0
		_speed = 0.0
	_blink += delta
	_speed = lerpf(_speed, absf(car.speed) * KMH, minf(1.0, delta * 8.0))
	_fuel = lerpf(_fuel, car.fuel_pct() / 100.0, minf(1.0, delta * 3.0))
	queue_redraw()


func _draw() -> void:
	var car := player.vehicle
	if car == null:
		return
	box(Rect2(Vector2.ZERO, size), Color("15161a", 0.93), 22, Color("3a3c42"))
	box(Rect2(8, 8, size.x - 16, size.y - 16), Color("1d1f24"), 16)
	var top: int = TOP_KMH.get(car.kind, 100)
	_gauge(Vector2(92, 74), 54.0, _speed / top, top, "km/h")
	var flies: bool = car.stats()["medium"] == "air"
	_gauge(Vector2(314, 80), 40.0, _fuel, 0, "")
	text(Vector2(290, 96), "E", 12, Color("e0604a"))
	text(Vector2(331, 96), "F", 12, DIM)
	_pump(Vector2(314, 104))
	if flies:
		_gauge(Vector2(203, 62), 34.0, clampf(car.alt, 0.0, 1.0) * 0.8, 0, "ALT")
	var y := 108.0 if flies else 52.0
	# 등: 전조등, 연료 부족, 엔진 고장
	_lamp_head(Vector2(172, y), player.light_on)
	_lamp_fuel(Vector2(203, y), car.fuel_pct() <= 15 and (car.fuel_pct() > 5 or fmod(_blink, 1.0) < 0.6))
	var hurt := car.hp_pct()
	_lamp_engine(Vector2(234, y), Color("e0604a") if hurt <= 25 and fmod(_blink, 0.8) < 0.5 else (Color("e0a030") if hurt <= 60 else Color("34363c")))
	if not flies:
		var gear := "P" if absf(car.speed) < 8.0 else ("R" if car.speed < 0.0 else "D")
		if car.rowing():
			gear = "-"
		text(Vector2(178, 98), gear, 26, INK, HORIZONTAL_ALIGNMENT_CENTER, 50.0)


func _gauge(c: Vector2, r: float, k: float, top: int, unit: String) -> void:
	draw_circle(c, r + 3.0, Color("0c0d0f"))
	draw_circle(c, r, Color("202329"))
	var steps := top / 20 if top > 0 else 4
	for i in steps + 1:
		var way := Vector2.from_angle(START + SPAN * i / steps)
		draw_line(c + way * (r - 2.0), c + way * (r - 9.0), INK if top > 0 or i > 0 else Color("e0604a"), 2.0)
		if top > 0 and i % (1 if top <= 100 else 2) == 0:
			var at := c + way * (r - 18.0)
			text(at + Vector2(-12, 4), str(i * 20), 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, 24.0)
	if unit != "":
		text(c + Vector2(-20, r * 0.62), unit, 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	var hand := Vector2.from_angle(START + SPAN * clampf(k, 0.0, 1.0))
	draw_line(c - hand * 6.0, c + hand * (r - 11.0), Color("e8543f"), 2.5, true)
	draw_circle(c, 4.5, Color("3a3d44"))


func _pump(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-5, -6), Vector2(7, 11)), DIM)
	draw_rect(Rect2(c + Vector2(-4, -5), Vector2(5, 3)), Color("202329"))
	draw_polyline(PackedVector2Array([c + Vector2(2, -4), c + Vector2(5, -2), c + Vector2(5, 3), c + Vector2(2, 3)]), DIM, 1.2)


func _lamp_head(c: Vector2, on: bool) -> void:
	var col := Color("6fb8e8") if on else Color("34363c")
	draw_circle(c + Vector2(2, 0), 5.0, col)
	draw_rect(Rect2(c + Vector2(-3, -5), Vector2(5, 10)), Color("1d1f24"))
	for i in 3:
		draw_line(c + Vector2(-4, -4 + i * 4), c + Vector2(-9, -3 + i * 4), col, 1.5)


func _lamp_fuel(c: Vector2, on: bool) -> void:
	var col := Color("e0a030") if on else Color("34363c")
	draw_rect(Rect2(c + Vector2(-5, -6), Vector2(8, 12)), col)
	draw_rect(Rect2(c + Vector2(-3, -4), Vector2(4, 3)), Color("1d1f24"))


func _lamp_engine(c: Vector2, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7, -3), Vector2(12, 8)), col)
	draw_rect(Rect2(c + Vector2(-4, -6), Vector2(6, 3)), col)
	draw_rect(Rect2(c + Vector2(5, -1), Vector2(3, 5)), col)
