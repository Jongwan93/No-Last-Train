class_name Glyphs
extends RefCounted
## 기술과 특성의 그림. 하얀 아이콘 한 장(assets/art/skills.png)에서 꺼내 원하는 색으로 그려요.
## 그림은 tools/art/skill_icons.gd로 구워요. 그림이 없으면 동그라미로 대신해요.

const DIR := "res://assets/art/skills"

static var _tex: Texture2D
static var _at := {}
static var _cell := 1.0
static var _pad := 0.0
static var _cols := 1
static var _tried := false


static func has(id: String) -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(DIR + ".png") and FileAccess.file_exists(DIR + ".json"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + ".json"))
			_tex = load(DIR + ".png")
			_at = d["at"]
			_cell = d["cell"]
			_pad = d["pad"]
			_cols = int(d["cols"])
	return _at.has(id)


static func draw(ci: CanvasItem, id: String, r: Rect2, col: Color) -> void:
	if not has(id):
		ci.draw_arc(r.get_center(), r.size.x * 0.3, 0.0, TAU, 24, col, 2.0, true)
		return
	var i := int(_at[id])
	var from := Vector2(i % _cols, i / _cols) * _cell + Vector2.ONE * _pad
	ci.draw_texture_rect_region(_tex, r, Rect2(from, Vector2.ONE * (_cell - _pad * 2.0)), col)
