class_name Thought
extends UiPanel
## 머리 위에 잠깐 떠오르는 글. 오래 한 일이 몸에 붙거나 떨어져 나갈 때 나와요 (habits.gd).
## 여러 개가 한꺼번에 붙으면 차례로 하나씩 떠요. 자는 동안에는 깰 때까지 기다려요.

const STAY := 5.0                 # 하나가 떠 있는 시간
const FADE := 0.5
const HEAD := 66.0                # 발에서 머리 위까지 (지도의 픽셀)

var _queue: Array = []            # [그림, 특성 이름 (떨어져 나갔으면 ""), 글]
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func say(icon: String, title: String, line: String) -> void:
	_queue.append([icon, title, line])


## 지금 떠 있는 글
func showing() -> Array:
	return _queue[0] if visible and not _queue.is_empty() else []


func _process(delta: float) -> void:
	if player == null or player.dead:
		_queue.clear()
	visible = not _queue.is_empty() and not player.asleep
	if not visible:
		return
	_t += delta
	if _t > STAY:
		_t = 0.0
		_queue.pop_front()
		return
	scale = Vector2.ONE * Difficulty.ui_pct / 100.0
	var one: Array = _queue[0]
	size = Vector2(maxf(wide(one[2], 16), wide(one[1], 15)) + 74.0, 62.0 if one[1] != "" else 50.0)
	var spot := player.world.iso(player.position) - Vector2(0, player.lift * WorldMap.LOW_H + HEAD)
	var mine := size * scale
	var at := get_viewport().get_canvas_transform() * spot - Vector2(mine.x * 0.5, mine.y + 14.0)
	at.y += 10.0 * (1.0 - minf(1.0, _t / FADE))
	position = at.clamp(Vector2.ZERO, (get_viewport_rect().size - mine).max(Vector2.ZERO)).round()
	modulate.a = minf(1.0, minf(_t, STAY - _t) / FADE)
	queue_redraw()


func _draw() -> void:
	if _queue.is_empty():
		return
	var one: Array = _queue[0]
	var gain: bool = one[1] != ""
	box(Rect2(Vector2.ZERO, size), Color(0.06, 0.065, 0.075, 0.9), 9, LINE)
	var foot := Vector2(size.x * 0.5, size.y - 1.0)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-8, 0), foot + Vector2(8, 0), foot + Vector2(0, 9)]), Color(0.06, 0.065, 0.075, 0.9))
	var c := Vector2(30, size.y * 0.5)
	draw_circle(c, 20.0, Color("d8b45a") if gain else Color(1, 1, 1, 0.16), true, -1.0, true)
	Glyphs.draw(self, one[0], Rect2(c - Vector2(14, 14), Vector2(28, 28)), Color("1b1a17") if gain else INK)
	if not gain:                  # 떨어져 나간 것은 그어 버려요
		draw_line(c + Vector2(-13, 13), c + Vector2(13, -13), Color("e07a62"), 3.0, true)
	else:
		text(Vector2(60, 25), one[1], 15, Color("e6c678"))
	text(Vector2(60, 47 if gain else 31), one[2], 16)
