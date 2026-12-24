class_name WatchFace
extends UiPanel
## 손목시계. 시계를 찾아서 차고 있을 때만 화면 오른쪽 위에 날짜와 시각이 보여요.

var cycle: DayCycle


func _ready() -> void:
	size = Vector2(156, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = player != null and not player.dead and player.worn.get("wrist", "") == "watch"
	if visible:
		position = Vector2(get_viewport_rect().size.x - size.x - 20.0, 18.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(size.x * 0.5 - 30, -16, 60, size.y + 32), Color("1a1b1e"))   # 시곗줄
	box(Rect2(Vector2.ZERO, size), Color("26282d"), 12, Color("4a4d55"))
	box(Rect2(9, 8, size.x - 18, size.y - 16), Color("9aa88c"), 5)
	var ink := Color("1c2418")
	text(Vector2(9, 28), cycle.date_text(), 14, ink, HORIZONTAL_ALIGNMENT_CENTER, size.x - 18)
	text(Vector2(9, 60), cycle.clock_text(), 30, ink, HORIZONTAL_ALIGNMENT_CENTER, size.x - 18)
