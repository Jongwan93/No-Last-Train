class_name Moodles
extends UiPanel
## 몸 상태 그림. 피가 나거나 숨이 차거나 배고플 때만 화면 오른쪽에 작은 그림으로 떠요 (수치는 안 보여요).
## 마우스를 올리면 무슨 뜻인지 한마디가 나와요.

const STEP := 46.0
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
	for i in _list.size():
		var m: Array = _list[i]
		var lv: int = m[1]
		var shake := sin(Time.get_ticks_msec() * 0.02) * 1.5 if lv == 3 else 0.0
		var r := Rect2(shake, i * STEP, 40, 40)
		box(r, Color(TINT[lv - 1], 0.92), 8, Color(0, 0, 0, 0.6))
		_icon(m[0], r.get_center())
		if r.has_point(mouse):
			text(Vector2(-208, i * STEP + 26), m[2], 15, INK, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)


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
		"load":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -5), c + Vector2(7, -5), c + Vector2(12, 11), c + Vector2(-12, 11)]), w)
			draw_arc(c + Vector2(0, -7), 4.0, 0.0, TAU, 12, w, 2.5)
