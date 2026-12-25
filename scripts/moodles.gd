class_name Moodles
extends UiPanel
## 몸 상태 그림. 피가 나거나 숨이 차거나 배고플 때만 화면 오른쪽에 작은 그림으로 떠요 (수치는 안 보여요).
## 마우스를 올리면 무슨 뜻인지 한마디가 나와요.

const STEP := 46.0
const GOOD := Color("4c7a58")      # 좋은 마음
const TINT: Array[Color] = [Color("8f7a3a"), Color("b0642c"), Color("a8332c")]

var _list: Array = []


func _ready() -> void:
	size = Vector2(40, 330)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	_list = player.moods() if player != null and not player.dead else []
	position = Vector2(get_viewport_rect().size.x - 40.0 - 20.0, 116.0)
	queue_redraw()


func _draw() -> void:
	var mouse := get_local_mouse_position()
	# 많으면 왼쪽으로 줄을 바꿔요
	var tall := maxi(4, int((get_viewport_rect().size.y - position.y - 40.0) / STEP))
	var wide := floorf((_list.size() - 1.0) / tall) * STEP
	for i in _list.size():
		var m: Array = _list[i]
		var lv: int = m[1]
		var shake := sin(Time.get_ticks_msec() * 0.02) * 1.5 if lv == 3 else 0.0
		var r := Rect2(shake - i / tall * STEP, i % tall * STEP, 40, 40)
		box(r, Color(TINT[lv - 1] if lv > 0 else GOOD, 0.92), 8, Color(0, 0, 0, 0.6))
		_icon(m[0], r.get_center())
		if r.has_point(mouse):
			var long := font().get_string_size(m[2], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
			var at := Vector2(-wide - long - 18.0, r.position.y + 26.0)
			box(Rect2(at + Vector2(-8, -19), Vector2(long + 16.0, 27)), PAPER, 6)
			text(at, m[2], 15)


func _icon(id: String, c: Vector2) -> void:
	var w := Color("f0e8d8")
	match id:
		"blood":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(7, 1), c + Vector2(-7, 1)]), w)
			draw_circle(c + Vector2(0, 4), 7.6, w)
		"pain":
			draw_rect(Rect2(c + Vector2(-3.5, -11), Vector2(7, 22)), w)
			draw_rect(Rect2(c + Vector2(-11, -3.5), Vector2(22, 7)), w)
		"leg":
			draw_line(c + Vector2(-3, -12), c + Vector2(1, 0), w, 6.0)
			draw_line(c + Vector2(1, 0), c + Vector2(-3, 10), w, 5.0)
			draw_line(c + Vector2(-4, 10), c + Vector2(7, 11), w, 5.0)
		"breath":
			for k in 3:
				var y := -7.0 + k * 7.0
				draw_arc(c + Vector2(-5, y), 5.0, PI, TAU, 8, w, 2.5)
				draw_arc(c + Vector2(5, y), 5.0, 0.0, PI, 8, w, 2.5)
		"hunger":
			draw_line(c + Vector2(-6, 12), c + Vector2(-6, -11), w, 3.0)
			for k in 3:
				draw_line(c + Vector2(-10 + k * 4, -12), c + Vector2(-10 + k * 4, -4), w, 2.0)
			draw_line(c + Vector2(7, 12), c + Vector2(7, -12), w, 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(7, -12), c + Vector2(12, -5), c + Vector2(12, 2), c + Vector2(7, 3)]), w)
		"tired":
			# 감긴 눈
			draw_arc(c + Vector2(0, -5), 11.0, 0.35, PI - 0.35, 14, w, 3.0)
			for k in 3:
				var a := PI * (0.27 + 0.23 * k)
				draw_line(c + Vector2(0, -5) + Vector2.from_angle(a) * 12.0, c + Vector2(0, -5) + Vector2.from_angle(a) * 17.0, w, 2.2)
		"wet":
			for k in 3:
				var at := c + Vector2(-8 + k * 8, 3 if k == 1 else -4)
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -9), at + Vector2(3.6, 1), at + Vector2(-3.6, 1)]), w)
				draw_circle(at + Vector2(0, 2.4), 3.9, w)
		"guts":
			# 손바닥 자국
			draw_circle(c + Vector2(0, 4), 6.0, w)
			for k in 4:
				draw_line(c + Vector2(-6 + k * 4, 1), c + Vector2(-9 + k * 6, -10 - (2 if k in [1, 2] else 0)), w, 2.8)
			draw_line(c + Vector2(5, 5), c + Vector2(12, 0), w, 2.8)
		"heat":
			# 이글거리는 해
			draw_circle(c, 6.0, w)
			for k in 8:
				var out := Vector2.from_angle(TAU * k / 8.0)
				draw_line(c + out * 9.0, c + out * 14.0, w, 2.8)
		"cold":
			# 눈송이
			for k in 6:
				var out := Vector2.from_angle(TAU * k / 6.0 + PI / 6.0)
				draw_line(c, c + out * 14.0, w, 2.4)
				for side: float in [-0.75, 0.75]:
					draw_line(c + out * 8.0, c + out * 8.0 + out.rotated(side) * 5.0, w, 2.0)
		"air":
			# 해골
			draw_circle(c + Vector2(0, -3), 10.0, w)
			draw_circle(c + Vector2(0, 8), 6.0, w)
			for x: float in [-4.4, 4.4]:
				draw_circle(c + Vector2(x, -4), 3.2, Color("2a2622"))
			for x: float in [-2.6, 0.0, 2.6]:
				draw_line(c + Vector2(x, 6), c + Vector2(x, 11), Color("2a2622"), 1.4)
		"stench":
			# 썩은 것에서 피어오르는 김
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 13), c + Vector2(-9, 7), c + Vector2(-2, 5), c + Vector2(5, 6), c + Vector2(11, 8), c + Vector2(13, 13)]), w)
			for k in 3:
				var line := PackedVector2Array()
				for j in 9:
					line.append(c + Vector2(-8 + k * 8 + sin(j * 0.95) * 2.4, 2.0 - j * 1.8 - (2.0 if k == 1 else 0.0)))
				draw_polyline(line, w, 2.3)
		"thirst":
			# 반쯤 빈 컵
			draw_polyline(PackedVector2Array([c + Vector2(-8, -11), c + Vector2(-6, 11), c + Vector2(6, 11), c + Vector2(8, -11)]), w, 2.6)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6.6, 5), c + Vector2(6.6, 5), c + Vector2(5.6, 10), c + Vector2(-5.6, 10)]), w)
		"belly":
			for k in 3:
				draw_arc(c + Vector2(0, 1), 3.0 + k * 4.0, k * 1.7, k * 1.7 + 4.4, 14, w, 2.3)
		"panic":
			# 뛰는 심장
			draw_polyline(PackedVector2Array([c + Vector2(-14, 1), c + Vector2(-7, 1), c + Vector2(-3, -11), c + Vector2(2, 11), c + Vector2(6, -3), c + Vector2(9, 1), c + Vector2(14, 1)]), w, 2.6)
		"gloom":
			# 비구름
			for at: Vector2 in [Vector2(-6, -3), Vector2(0, -7), Vector2(6, -3)]:
				draw_circle(c + at, 5.4, w)
			for k in 3:
				draw_line(c + Vector2(-7 + k * 7, 5), c + Vector2(-9 + k * 7, 12), w, 2.0)
		"guilt":
			# 고개를 떨군 사람
			draw_circle(c + Vector2(5, -3), 5.0, w)
			draw_polyline(PackedVector2Array([c + Vector2(2, -1), c + Vector2(-5, 0), c + Vector2(-9, 11)]), w, 5.0)
			draw_line(c + Vector2(-4, 2), c + Vector2(3, 11), w, 3.4)
		"proud":
			# 두 손으로 감싼 심장
			draw_circle(c + Vector2(-3.6, -4), 4.6, w)
			draw_circle(c + Vector2(3.6, -4), 4.6, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7.8, -2), c + Vector2(7.8, -2), c + Vector2(0, 7)]), w)
			draw_arc(c + Vector2(0, 0), 13.0, 0.35, PI - 0.35, 14, w, 2.6)
		"doubt":
			# 뒤를 보는 눈
			draw_arc(c + Vector2(0, 7), 14.0, PI + 0.6, TAU - 0.6, 14, w, 2.6)
			draw_arc(c + Vector2(0, -7), 14.0, 0.6, PI - 0.6, 14, w, 2.6)
			draw_circle(c + Vector2(5, 0), 4.2, w)
		"drunk":
			draw_rect(Rect2(c + Vector2(-5, -3), Vector2(10, 15)), w)
			draw_rect(Rect2(c + Vector2(-2, -13), Vector2(4, 11)), w)
		"dirt":
			for k in 3:
				draw_polyline(PackedVector2Array([c + Vector2(-8 + k * 8, 11), c + Vector2(-11 + k * 8, 4), c + Vector2(-6 + k * 8, -3), c + Vector2(-9 + k * 8, -11)]), w, 2.2)
		"germ":
			# 곪은 상처: 붉게 부은 자리에서 번지는 줄
			draw_circle(c, 5.5, w)
			for k in 8:
				var out := Vector2.from_angle(TAU * k / 8.0 + 0.2)
				draw_line(c + out * 8.0, c + out * (13.0 if k % 2 == 0 else 10.5), w, 2.2)
		"flu":
			# 재채기하는 옆얼굴
			draw_circle(c + Vector2(-6, -3), 8.0, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 0), c + Vector2(0, 1)]), w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(-2, 2), c + Vector2(-3, 13), c + Vector2(-13, 13)]), w)
			for k in 3:
				var out := Vector2.from_angle(0.15 + k * 0.42)
				draw_line(c + Vector2(1, 2) + out * 4.0, c + Vector2(1, 2) + out * 7.5, w, 2.2)
				draw_circle(c + Vector2(1, 2) + out * 11.5, 1.5, w)
		"full":
			# 수저가 꽂힌 밥그릇
			draw_line(c + Vector2(2, 0), c + Vector2(9, -14), w, 2.2)
			draw_line(c + Vector2(6, 0), c + Vector2(13, -12), w, 2.2)
			for at: Vector2 in [Vector2(-6, -2), Vector2(-1, -4), Vector2(4, -2)]:
				draw_circle(c + at, 4.0, w)
			draw_rect(Rect2(c + Vector2(-14, -1.5), Vector2(28, 2.0)), GOOD)
			var bowl := PackedVector2Array()
			for k in 13:
				bowl.append(c + Vector2(0, 1) + Vector2.from_angle(PI * k / 12.0) * Vector2(13, 10))
			draw_colored_polygon(bowl, w)
			draw_rect(Rect2(c + Vector2(-5, 10), Vector2(10, 3)), w)
		"rested":
			# 초승달과 별
			draw_circle(c + Vector2(-1, 1), 11.0, w)
			draw_circle(c + Vector2(4, -3), 9.6, GOOD)
			for out: Vector2 in [Vector2(0, 5), Vector2(5, 0)]:
				draw_line(c + Vector2(7, -5) - out, c + Vector2(7, -5) + out, w, 2.4)
		"meds":
			# 알약
			var way := Vector2(0.72, -0.69)
			draw_line(c - way * 7.0, c + way * 7.0, w, 12.0)
			draw_circle(c - way * 7.0, 6.0, w)
			draw_circle(c + way * 7.0, 6.0, w)
			draw_line(c + way * 1.5, c + way * 7.0, GOOD, 7.0)
			draw_circle(c + way * 7.0, 3.5, GOOD)
		"fever":
			# 체온계
			draw_line(c + Vector2(4, -12), c + Vector2(-3, 4), w, 7.0)
			draw_circle(c + Vector2(-5, 8), 6.4, w)
			draw_line(c + Vector2(3, -8), c + Vector2(-4, 7), Color("a8332c"), 2.4)
			draw_circle(c + Vector2(-5, 8), 3.4, Color("a8332c"))
		"load":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -5), c + Vector2(7, -5), c + Vector2(12, 11), c + Vector2(-12, 11)]), w)
			draw_arc(c + Vector2(0, -7), 4.0, 0.0, TAU, 12, w, 2.5)
