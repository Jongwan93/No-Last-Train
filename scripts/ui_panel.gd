class_name UiPanel
extends Control
## 코드로 그리는 화면 조각들(계기판, 시계, 몸 상태, 소지품)이 같이 쓰는 그리기 도구.

const INK := Color("f4efe2")
const DIM := Color(0.9, 0.88, 0.82, 0.8)
const PAPER := Color(0.07, 0.075, 0.085, 0.94)
const LINE := Color(0.9, 0.88, 0.82, 0.16)

static var _font: SystemFont

var player: Player


## 한글이 깨지지 않도록 시스템의 한글 글꼴을 써요.
static func font() -> SystemFont:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray([
			"Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR", "sans-serif",
		])
		_font.font_weight = 600      # 작은 글씨도 또렷하게
	return _font


func text(at: Vector2, s: String, size_px: int = 16, col: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	s = Keys.say(Lang.t(s))
	# 글자를 화면의 점에 딱 맞춰요. 창 크기나 화면 크기를 바꿔도 번지지 않아요
	var to := get_screen_transform()
	draw_string(font(), to.affine_inverse() * (to * at).round(), s, align, width, size_px, col, 3, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, to.get_scale().y)


## 이 글이 화면에서 차지할 너비
static func wide(s: String, px: int) -> float:
	return font().get_string_size(Lang.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## 긴 글을 낱말마다 끊어서 여러 줄로. 끝난 자리의 y를 돌려줘요
func para(at: Vector2, s: String, room: float, col := DIM) -> float:
	var line := ""
	for word: String in Lang.t(s).split(" "):
		var more := word if line == "" else line + " " + word
		if line != "" and font().get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > room:
			text(at, line, 14, col)
			at.y += 20.0
			line = word
		else:
			line = more
	if line != "":
		text(at, line, 14, col)
		at.y += 20.0
	return at.y


## 모서리가 둥근 상자
func box(r: Rect2, col: Color, round_px: int = 6, edge: Color = Color(0, 0, 0, 0)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(round_px)
	if edge.a > 0.0:
		s.border_color = edge
		s.set_border_width_all(1)
	draw_style_box(s, r)
