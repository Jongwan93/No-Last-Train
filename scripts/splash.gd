class_name Splash
extends Control
## 게임을 켜면 맨 먼저 나오는 로고들 (boot.tscn). 엔진 로고 → 회사 로고 → 첫 화면
## 로고가 나오는 동안 뒤에서 게임을 불러와요. 아무 글쇠나 누르면 다음 로고로 넘어가요.
## 이 파일에서 게임의 다른 class_name을 쓰면 게임을 다 읽고서야 로고가 뜨니, 하나도 쓰지 않아요.

const NAME := "막차 끊김"         # 게임 이름. 여기만 바꾸면 돼요
const GAME := "res://main.tscn"
const BACK := Color("0d1017")
## [그림, 화면 높이에서 차지하는 몫, 보여 주는 시간]. 회사 로고는 tools/art/logo.py로 구워요
const LOGOS: Array[Array] = [
	["res://assets/art/godot.png", 0.24, 1.7],
	["res://assets/art/studio.png", 0.5, 2.6],
]
const FADE := 0.55
const HEAVY := "res://assets/art/"   # 큰 그림들도 미리 읽어 두면 첫 화면이 빨리 떠요

var at := 0                       # 몇 번째 로고인지
var _t := 0.0
var _pics: Array[Texture2D] = []
var _asked: Array[String] = []
var _kept: Array[Resource] = []   # 게임이 쓸 때까지 쥐고 있어요
var _state := 0                   # 0 로고, 1 불러오는 중, 2 게임으로 넘어감
var _seen := 0                    # "불러오는 중"이 그려진 횟수
var _font := SystemFont.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RenderingServer.set_default_clear_color(BACK)
	_font.font_names = PackedStringArray(["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR", "sans-serif"])
	get_window().title = NAME
	if not _full():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	for l: Array in LOGOS:
		_pics.append(load(l[0]) if ResourceLoader.exists(l[0]) else null)
	_ask(GAME)
	for f: String in ResourceLoader.list_directory(HEAVY):
		if f.ends_with(".png"):
			_ask(HEAVY + f)


## 설정에서 전체 화면을 켜 뒀는지 (적는 곳은 difficulty.gd)
func _full() -> bool:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json")) if FileAccess.file_exists("user://settings.json") else null
	return typeof(d) == TYPE_DICTIONARY and bool(d.get("fullscreen", false))


func _ask(path: String) -> void:
	if ResourceLoader.load_threaded_request(path) == OK:
		_asked.append(path)


func _process(delta: float) -> void:
	# 창을 키우느라 멈칫한 시간은 안 쳐요
	_t += minf(delta, 0.05)
	if _state == 0 and (_pics[at] == null or _t >= FADE * 2.0 + float(LOGOS[at][2])):
		at += 1
		_t = 0.0
		if at >= LOGOS.size():
			_state = 1
	elif _state == 1 and _loaded() and _seen > 1:
		_enter()
	elif _state == 2:
		modulate.a = 1.0 - _t / 0.7
		if _t >= 0.7:
			get_parent().queue_free()
	queue_redraw()


func _loaded() -> bool:
	for path in _asked:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## 게임을 띄워요. 첫 화면이 준비될 때까지 이 그림이 위에 덮여 있다가 걷혀요.
func _enter() -> void:
	_state = 2
	_t = 0.0
	var game: PackedScene = null
	for path in _asked:
		var r := ResourceLoader.load_threaded_get(path)
		if path == GAME:
			game = r
		elif r != null:
			_kept.append(r)
	var tree := get_tree()
	var over := CanvasLayer.new()
	over.layer = 100
	tree.root.add_child(over)
	reparent(over)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if game != null:
		tree.change_scene_to_packed(game)
	else:
		tree.change_scene_to_file(GAME)


func _input(event: InputEvent) -> void:
	if _state == 0 and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_t = maxf(_t, FADE + float(LOGOS[at][2]))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	if _state == 0 and at < _pics.size() and _pics[at] != null:
		var whole: float = LOGOS[at][2]
		var a := smoothstep(0.0, FADE, _t) * (1.0 - smoothstep(FADE + whole, FADE * 2.0 + whole, _t))
		var pic := _pics[at]
		var tall := size.y * float(LOGOS[at][1]) * (1.0 + 0.012 * _t)      # 아주 천천히 다가와요
		var s := Vector2(tall * pic.get_width() / pic.get_height(), tall)
		draw_texture_rect(pic, Rect2((size - s) * 0.5, s), false, Color(1, 1, 1, a))
	elif _state > 0:
		_seen += 1
		draw_string(_font, Vector2(0, size.y - 64.0), "불러오는 중", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.9, 0.88, 0.82, 0.55))
