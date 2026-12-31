class_name TextWindow
extends UiWindow
## 글로 된 보조창 (거래, 작업대, 짐칸, 기술, 짓기, 수첩 등). 번호가 붙은 줄은 숫자 키로도, 눌러서도 골라요.

signal key_clicked(key: int, shift: bool)

const FONT := 15
const LINE_H := 21.0
const GAP := 9.0                  # 빈 줄의 높이
const KEYS := {"C": KEY_C, "E": KEY_E, "J": KEY_J, "K": KEY_K, "L": KEY_L, "Q": KEY_Q, "V": KEY_V, "Y": KEY_Y, "Tab": KEY_TAB, "F1": KEY_F1, "F2": KEY_F2, "F4": KEY_F4, "Esc": KEY_ESCAPE}

var _text := ""
var _lines: Array = []            # [글, y]
var _hot: Array = []              # [Rect2, 키]
var _numbered := RegEx.create_from_string("^ {2}(\\d|[A-Z]|Esc|F1) {3}")
var _pair := RegEx.create_from_string("^ {2}(\\d) ◀.*▶ (\\d)$")
var _foot := RegEx.create_from_string("^(Q|E|J|K|Tab|F2|F4): ")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # 멈춤 창에서도 눌러져요
	visible = false


func show_text(s: String) -> void:
	visible = s != ""
	if Lang.id + s == _text or s == "":
		return
	_text = Lang.id + s
	_lines.clear()
	_hot.clear()
	var rows := s.split("\n")
	for i in rows.size():
		rows[i] = Lang.t(rows[i])
	title = rows[0].strip_edges()
	var wide := font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 60.0
	for i in range(1, rows.size()):
		wide = maxf(wide, font().get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x + 28.0)
	wide = maxf(wide, 260.0)
	var y := BAR + 8.0
	for i in range(1, rows.size()):
		var row := rows[i]
		if row.strip_edges() == "":
			# 제목 바로 아래와 연달은 빈 줄은 넘겨요
			if i > 1:
				y += GAP
			continue
		_lines.append([row, y])
		_find_hot(row, y, wide)
		y += LINE_H
	size = Vector2(wide, y + 8.0)
	place()


func _find_hot(row: String, y: float, wide: float) -> void:
	var all := Rect2(6, y, wide - 12, LINE_H)
	var left := Rect2(6, y, wide * 0.5 - 6, LINE_H)
	var right := Rect2(wide * 0.5, y, wide * 0.5 - 6, LINE_H)
	var m := _pair.search(row)
	if m != null:
		_hot.append([left, KEY_0 + int(m.get_string(1))])
		_hot.append([right, KEY_0 + int(m.get_string(2))])
		return
	if row.begins_with("◀") and row.ends_with("▶"):
		_hot.append([left, KEY_LEFT])
		_hot.append([right, KEY_RIGHT])
		return
	m = _numbered.search(row)
	if m != null:
		var k := m.get_string(1)
		if k.is_valid_int() or KEYS.has(k):
			_hot.append([all, KEY_0 + int(k) if k.is_valid_int() else KEYS[k]])
		return
	var x := 14.0
	for part in row.split("      "):
		var w := font().get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x
		m = _foot.search(part)
		if m != null:
			_hot.append([Rect2(x - 5, y, w + 10, LINE_H), KEYS[m.get_string(1)]])
		x += w + font().get_string_size("      ", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for h: Array in _hot:
		if h[0].has_point(event.position):
			key_clicked.emit(h[1], event.shift_pressed)
			return


func _draw() -> void:
	frame()
	var mouse := get_local_mouse_position()
	for h: Array in _hot:
		box(h[0], Color(1, 1, 1, 0.13 if h[0].has_point(mouse) else 0.028), 4)
	for l: Array in _lines:
		var row: String = l[0]
		var col := INK
		if row.begins_with("[ "):
			col = Color("c9a66a")
		elif row.begins_with("        "):
			col = DIM
		text(Vector2(14, l[1] + 15.0), row, FONT, col)
