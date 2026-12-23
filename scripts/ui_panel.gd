class_name UiPanel
extends Control
## 코드로 그리는 화면 조각들(계기판, 시계, 몸 상태, 소지품)이 같이 쓰는 그리기 도구.

const INK := Color("e6e0d0")
const DIM := Color(0.9, 0.88, 0.82, 0.55)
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
	return _font


func text(at: Vector2, s: String, size_px: int = 16, col: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font(), at, s, align, width, size_px, col)


## 모서리가 둥근 상자
func box(r: Rect2, col: Color, round_px: int = 6, edge: Color = Color(0, 0, 0, 0)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(round_px)
	if edge.a > 0.0:
		s.border_color = edge
		s.set_border_width_all(1)
	draw_style_box(s, r)
