class_name UiWindow
extends UiPanel
## 게임을 하면서 띄워 두는 작은 보조창. 창이 떠 있어도 게임은 그대로 흘러가고, 창 바깥에서는 싸우고 움직일 수 있어요.
## 제목줄을 끌면 옮겨지고(옮긴 자리는 기억해요), 오른쪽 위의 ✕로 닫아요. 크기는 Esc 창에서 바꿔요.

const BAR := 30.0                 # 제목줄 높이
const GLASS := Color(0.06, 0.065, 0.075, 0.95)

signal closed

var id := ""                      # 옮긴 자리를 적어 둘 이름
var title := ""
var home := Vector2(30, 60)       # 처음 뜨는 자리. 음수면 화면 오른쪽이나 아래쪽 끝에서 잰 거리, INF면 가운데
var _grab := Vector2.INF


func _enter_tree() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## 새로 열린 창이 위로 와요
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		move_to_front.call_deferred()


## 자리를 잡아요. 화면 크기가 바뀌어도 창이 밖으로 나가지 않아요
func place() -> void:
	scale = Vector2.ONE * Difficulty.ui_pct / 100.0
	var room := get_viewport_rect().size
	var mine := size * scale
	var at := home
	if Difficulty.windows.has(id):
		at = Vector2(Difficulty.windows[id][0], Difficulty.windows[id][1])
	else:
		for k in 2:
			if at[k] == INF:
				at[k] = (room[k] - mine[k]) * 0.5
			elif at[k] < 0.0:
				at[k] += room[k] - mine[k]
	position = at.clamp(Vector2.ZERO, (room - mine).max(Vector2.ZERO)).round()


func _process(_delta: float) -> void:
	if visible:
		place()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouseMotion and _grab.is_finite():
		var at: Vector2 = position + (event.position - _grab) * scale
		Difficulty.windows[id] = [at.x, at.y]
		place()
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _grab.is_finite():
			_grab = Vector2.INF
			if Difficulty.windows.has(id):
				Difficulty.windows[id] = [position.x, position.y]
				Difficulty.save_settings()
		return
	if not event.pressed:
		return
	move_to_front()
	if event.button_index == MOUSE_BUTTON_LEFT and event.position.y < BAR:
		if event.position.x > size.x - BAR:
			Sfx.play("ui")
			closed.emit()
		else:
			_grab = event.position
		return
	clicked(event)


## 제목줄 아래를 눌렀을 때 (창마다 달라요)
func clicked(_event: InputEventMouseButton) -> void:
	pass


func frame() -> void:
	box(Rect2(Vector2.ZERO, size), GLASS, 7, LINE)
	box(Rect2(1, 1, size.x - 2, BAR - 2), Color(1, 1, 1, 0.055), 6)
	text(Vector2(12, 21), title, 15, Color("d8c9a4"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44)
	var c := Vector2(size.x - BAR * 0.5, BAR * 0.5)
	var over := Rect2(size.x - BAR, 0, BAR, BAR).has_point(get_local_mouse_position())
	for k: float in [-1.0, 1.0]:
		draw_line(c + Vector2(-4, -4 * k), c + Vector2(4, 4 * k), INK if over else DIM, 1.6, true)


func _draw() -> void:
	frame()
