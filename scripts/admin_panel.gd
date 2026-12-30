class_name AdminPanel
extends UiWindow
## 관리자 창 (F4). 켜고 끄기, 시간, 물건 꺼내기, 탈것 소환, 먼 곳으로 가기. 하는 일은 admin.gd에 있어요.

const BOX := Rect2(12, 168, 190, 26)      # 좌표를 적는 칸 (이동 갈래에만)
const ROW := 26.0
const COLS := 3

var LIST := Rect2(12, 168, 596, 312)
var admin: Admin
var spot: LineEdit
var tab := 0
var _scroll := 0.0
var _rows: Array = []
var _buttons: Array = []          # [Rect2, Callable]


func _ready() -> void:
	id = "admin"
	title = "관리자 모드 (F4: 창 열고 닫기)"
	home = Vector2(24, 60)
	size = Vector2(620, 520)
	visible = false
	spot = LineEdit.new()
	spot.position = BOX.position
	spot.size = BOX.size
	spot.max_length = 20
	spot.placeholder_text = Lang.t("가로, 세로")
	spot.visible = false
	spot.add_theme_font_override("font", font())
	spot.add_theme_font_size_override("font_size", 12)
	spot.add_theme_constant_override("minimum_character_width", 0)
	for look: String in ["normal", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.07)
		s.border_color = LINE if look == "normal" else Color(0.75, 0.6, 0.3, 0.8)
		s.set_border_width_all(1)
		s.set_corner_radius_all(4)
		s.content_margin_left = 8.0
		s.content_margin_top = 2.0
		s.content_margin_bottom = 2.0
		s.draw_center = look == "normal"
		spot.add_theme_stylebox_override(look, s)
	spot.text_submitted.connect(func(_t: String) -> void: _travel(admin.go_to(spot.text)))
	add_child(spot)


## 좌표를 적는 중이면 화살표는 글자 사이를 오가요
func typing() -> bool:
	return visible and spot.has_focus()


func _travel(said: String) -> void:
	spot.release_focus()
	_say(said)
	_rows = admin.rows(tab)          # 가까운 곳이 달라져요


func show_tab(n: int) -> void:
	tab = n
	spot.visible = Admin.TABS[tab] == "이동"
	LIST = Rect2(12, 202, 596, 278) if spot.visible else Rect2(12, 168, 596, 312)
	_scroll = 0.0
	_rows = admin.rows(tab)


func clicked(event: InputEventMouseButton) -> void:
	spot.release_focus()
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_scroll = clampf(_scroll + (ROW * 3.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ROW * 3.0), 0.0, _deepest())
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			b[1].call()
			return
	var i := _at(event.position)
	if i >= 0:
		_say(admin.pick(tab, _rows[i][1], event.shift_pressed))
		if Admin.TABS[tab] == "이동":
			_rows = admin.rows(tab)      # 가까운 곳이 달라져요


func _say(s: String) -> void:
	Sfx.play("ui")
	if s != "":
		admin.main.hud.show_message(s, 2.5)


func _deepest() -> float:
	return maxf(0.0, ceilf(_rows.size() / float(COLS)) * ROW - LIST.size.y)


func _cell(i: int) -> Rect2:
	var wide := LIST.size.x / COLS
	return Rect2(LIST.position + Vector2(i % COLS * wide, i / COLS * ROW - _scroll), Vector2(wide - 4.0, ROW - 3.0))


func _at(at: Vector2) -> int:
	if LIST.has_point(at):
		for i in _rows.size():
			if _cell(i).has_point(at):
				return i
	return -1


func _button(r: Rect2, label: String, act: Callable, lit := false) -> void:
	_buttons.append([r, act])
	var over := r.has_point(get_local_mouse_position())
	box(r, Color(0.75, 0.6, 0.3, 0.42) if lit else Color(1, 1, 1, 0.16 if over else 0.07), 4, LINE)
	text(r.position + Vector2(0, r.size.y * 0.5 + 5), label, 13, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _row(y: float, list: Array) -> void:
	var x := 12.0
	for b: Array in list:
		_button(Rect2(x, y, b[1], 24), b[0], b[2], b.size() > 3 and b[3])
		x += b[1] + 5.0


func _draw() -> void:
	_buttons.clear()
	frame()
	_row(36, [
		["관리자 모드: %s" % ("켬" if admin.on else "끔"), 140.0, func() -> void: Sfx.play("ui"); admin.switch(not admin.on), admin.on],
		["무적: %s" % ("켬" if admin.god else "끔"), 90.0, func() -> void: Sfx.play("ui"); admin.set_god(not admin.god), admin.god],
		["좀비가 못 봄: %s" % ("켬" if admin.ghost else "끔"), 130.0, func() -> void: Sfx.play("ui"); admin.set_ghost(not admin.ghost), admin.ghost],
		["낮", 50.0, func() -> void: _say(admin.set_time(false))],
		["밤", 50.0, func() -> void: _say(admin.set_time(true))],
		["다음 계절", 106.0, func() -> void: _say(admin.next_season())],
	])
	text(Vector2(12, 80), "화살표  벽을 뚫고 빠르게 (Shift  더 빠르게)    Page Up / Down  한 층 위, 아래    WASD  그냥 걷기", 13, DIM)
	# 갈래 (두 줄)
	for k in 2:
		var line: Array = []
		for i in 5:
			var n := k * 5 + i
			line.append([Admin.TABS[n], 115.0, func() -> void: Sfx.play("ui"); show_tab(n), n == tab])
		_row(94 + k * 28, line)
	if spot.visible:
		var me := admin.here()
		_button(Rect2(207, 169, 50, 24), "가기", func() -> void: _travel(admin.go_to(spot.text)))
		_button(Rect2(262, 169, 160, 24), "가까운 지하철역 입구", func() -> void: _travel(admin.go_gate()))
		text(Vector2(432, 185), "지금  %d, %d%s" % [me.x, me.y, "  (땅속)" if me.y < 0 else ""], 12, INK)
	var over := _at(get_local_mouse_position())
	for i in _rows.size():
		var r := _cell(i)
		# 목록 밖으로 반쯤 나간 줄은 안 그려요
		if r.position.y < LIST.position.y - 1.0 or r.end.y > LIST.end.y + 1.0:
			continue
		box(r, Color(1, 1, 1, 0.14 if i == over else 0.045), 4)
		text(r.position + Vector2(8, 16), _rows[i][0], 13, INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12)
	if _deepest() > 0.0:
		var tall := LIST.size.y * LIST.size.y / (LIST.size.y + _deepest())
		box(Rect2(LIST.end.x + 1, LIST.position.y + (LIST.size.y - tall) * _scroll / _deepest(), 4, tall), Color(1, 1, 1, 0.25), 2)
	if tab < 8:
		text(Vector2(12, 503), "누르면 하나, Shift를 누르고 누르면 열 개", 13, DIM)
		_button(Rect2(448, 487, 160, 24), "이 갈래 전부 받기", func() -> void: _say(admin.give_all(tab)))
	else:
		text(Vector2(12, 503), "누르면 가까운 빈자리에 놓인다" if tab == 8 else "누르면 바로 그곳으로 간다. 같은 곳이 여럿이면 가장 가까운 데", 13, DIM)
	_button(Rect2(330 if tab < 8 else 496, 487, 112, 24), "기술 전부 익히기", func() -> void: _say(admin.learn_all() if admin.on else "관리자 모드를 먼저 켜야 한다"))
