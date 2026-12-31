extends SceneTree
## film.gd가 찍은 그림들을 영상 한 편으로. 처음과 끝은 어둡게 이어져서 되풀이돼도 덜 튀어요.
##   godot --path . --resolution 960x540 --fixed-fps 24 --write-movie 이름.ogv -s tools/art/reel.gd -- <그림 폴더>
const FADE := 5
var _files: Array[String] = []
var _i := -1
var _rect: TextureRect

func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".jpg"): _files.append(dir + "/" + f)
	_files.sort()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color.BLACK)
	_rect = TextureRect.new(); _rect.set_anchors_preset(Control.PRESET_FULL_RECT); _rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(_rect)

func _process(_delta: float) -> bool:
	_i += 1
	if _i >= _files.size(): return true
	_rect.texture = ImageTexture.create_from_image(Image.load_from_file(_files[_i]))
	_rect.modulate = Color.WHITE * clampf(minf(_i + 1.0, _files.size() - _i) / FADE, 0.0, 1.0)
	return false
