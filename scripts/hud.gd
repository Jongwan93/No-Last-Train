class_name Hud
extends CanvasLayer
## 화면 위 정보. 평소에는 거의 아무것도 안 보여요: 수치와 조작법은 띄우지 않고, 몸과 물건으로 알게 해요.
##  - 시계를 찾아서 차면 오른쪽 위에 시계 (watch_face.gd)
##  - 숨이 차거나 피가 나면 오른쪽에 작은 그림 (moodles.gd)
##  - 탈것에 타면 아래 가운데에 계기판 (dashboard.gd)
##  - H: 몸 상태 (body_panel.gd), I: 소지품 (bag_panel.gd), J: 수첩, F1: 조작과 요령 (guide.gd)

var _font := UiPanel.font()
var watch: WatchFace
var moodles: Moodles
var dash: Dashboard
var body: BodyPanel
var bag: BagPanel
var craft: CraftPanel
var loot: LootPanel
var build: BuildPanel
var shelter: ShelterPanel
var _hint: Label
var _msg: Label
var _msg_time := 0.0
var guide: Guide                   # 조작과 요령 (F1)
var _hurt: ColorRect                # 맞았을 때와 체력이 낮을 때 화면이 붉어져요

# 미니맵: 네모난 창 안에, 화면과 같은 방향이 되도록 지도를 45도 돌려서 보여 줘요. 가운데가 나예요.
const MAP_BOX := 250.0            # 창의 크기 (픽셀)
const MAP_ZOOM := Vector2(2.0, 5.0)   # 지도 한 칸이 몇 픽셀인지: 가장 멀리, 가장 가까이
var _map_px := 2.6                # 미니맵 위에서 휠을 돌리면 바뀌어요
var _map_spin: Control
var _map_world: WorldMap
var _map_root: Control
var _map_tex: TextureRect
var _map_dot: Polygon2D
const MINI := 160                 # 미리 그려 두는 범위 (가로세로 칸 수). 가장 멀리 볼 때 모서리까지 차는 크기
var _map_size := Vector2i(MINI, MINI)
var _map_origin := Vector2i.ZERO  # 미니맵 왼쪽 위 칸
var _map_player := Vector2i.ZERO
var underground: Underground = null
var _map_drawn := Vector2i(-99999, -99999)
const MINI_ROWS := 8               # 한 프레임에 그리는 줄 수
var _map_dirty := false
var _map_row := -1                # 그리는 중인 줄 (-1 = 안 그리는 중)
var _map_next := Vector2i.ZERO    # 그리는 중인 그림의 왼쪽 위 칸
var _map_img: Image
var signs: Array = []             # 전체 지도에 적을 곳들: [칸, 글] (events.gd)
var job_at := Vector2(-1, -1)     # 그 의뢰로 가야 할 칸
var map: MapPanel                  # 전체 지도 (M)
var admin: AdminPanel              # 관리자 창 (F4)
var page: TextWindow               # 거래, 작업대, 짐칸처럼 글로 된 창
var skills: SkillPanel             # 기술 창 (Tab)
var cross: Crosshair               # 총을 겨눌 때 커서 대신 보이는 조준점
var thought: Thought               # 머리 위에 떠오르는 글


func _ready() -> void:
	_hurt = ColorRect.new()
	_hurt.color = Color(0.7, 0.05, 0.05, 0.0)
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt)

	watch = WatchFace.new()
	moodles = Moodles.new()
	dash = Dashboard.new()
	for part: Control in [moodles, dash, watch]:
		add_child(part)

	_hint = _wide_label(-64, 17)
	_hint.modulate = Color(1, 1, 1, 0.75)
	_msg = _wide_label(-210, 19)
	_msg.modulate = Color("f0d9b8")

	body = BodyPanel.new()
	bag = BagPanel.new()
	craft = CraftPanel.new()
	loot = LootPanel.new()
	build = BuildPanel.new()
	shelter = ShelterPanel.new()
	admin = AdminPanel.new()
	skills = SkillPanel.new()
	thought = Thought.new()
	add_child(thought)
	page = TextWindow.new()
	page.id = "page"
	page.home = Vector2(-84, 116)
	guide = Guide.new()
	for w: UiWindow in [body, bag, craft, loot, build, shelter, admin, skills, page, guide]:
		add_child(w)
	cross = Crosshair.new()
	cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cross)
	guide.closed.connect(close_help)


## 화면 아래쪽 가운데에 뜨는 한 줄 글. up = 화면 아래 끝에서 떨어진 거리 (음수)
func _wide_label(up: float, font_size: int) -> Label:
	var l := _make_label(Vector2.ZERO, Vector2.ZERO, font_size)
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_left = 0.0
	l.offset_right = 0.0
	l.offset_top = up
	l.offset_bottom = up + 30.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## 화면 조각들에 플레이어와 시계를 이어 줘요.
func setup(player: Player, cycle: DayCycle) -> void:
	for part: UiPanel in [watch, moodles, dash, body, bag, craft, loot, build, shelter, skills, guide, thought]:
		part.player = player
	watch.cycle = cycle
	cross.player = player


func _make_label(pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	add_child(l)
	return l


func _process(delta: float) -> void:
	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time <= 0.0:
			_msg.text = ""


func refresh(player: Player) -> void:
	var up := -210.0 if player.vehicle == null else -300.0      # 계기판 위로 비켜요
	_msg.offset_top = up
	_msg.offset_bottom = up + 30.0
	var red := player.hurt_flash / 0.3 * 0.3
	if player.health < 35.0 and not player.dead:
		# 체력이 낮으면 심장 뛰듯 붉게 깜빡여요.
		red = maxf(red, (0.12 + 0.08 * sin(Time.get_ticks_msec() / 180.0)) * (1.0 - player.health / 35.0))
	_hurt.color.a = red
	if _map_dot != null:
		# 미니맵은 내 주변만 보여 줘요. 몇 칸 움직이면 다시 그려요.
		var pc := Vector2i(player.world.on_map(player.position) / WorldMap.TILE)
		_map_player = pc
		if maxi(absi(pc.x - _map_drawn.x), absi(pc.y - _map_drawn.y)) >= 8:
			_map_dirty = true
		if _map_root.visible:
			_minimap_step()
		_map_spin.scale = Vector2.ONE * _map_px
		_map_tex.position = Vector2(_map_origin) - player.world.on_map(player.position) / WorldMap.TILE
		_map_dot.rotation = player.look.angle()
	if map != null and map.visible:
		map.signs = signs
		map.job_at = job_at
	_hint.text = Keys.say(Lang.t(player.hint)) if Difficulty.show_hints and not player.dead else ""


func setup_minimap(world: WorldMap) -> void:
	_map_world = world
	_map_size = Vector2i(mini(MINI, world.width), mini(MINI, world.height))
	_map_root = Control.new()
	_map_root.size = Vector2.ONE * MAP_BOX
	_map_root.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_map_root.modulate.a = 0.85
	_map_root.clip_contents = true
	_map_root.gui_input.connect(_minimap_wheel)
	add_child(_map_root)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.035, 0.04, 0.92)
	back.size = _map_root.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_root.add_child(back)
	_map_spin = Control.new()
	_map_spin.position = _map_root.size * 0.5
	_map_spin.rotation = PI / 4.0
	_map_spin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_root.add_child(_map_spin)
	_map_tex = TextureRect.new()
	_map_tex.size = Vector2(_map_size)
	_map_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex.modulate = Color(1, 1, 1, 0.9)
	_map_spin.add_child(_map_tex)
	# 나: 바라보는 쪽을 가리키는 세모
	_map_dot = Polygon2D.new()
	_map_dot.polygon = PackedVector2Array([Vector2(7, 0), Vector2(-5, 5), Vector2(-2, 0), Vector2(-5, -5)])
	_map_dot.color = Color("ff4d3d")
	_map_dot.position = _map_root.size * 0.5
	_map_root.add_child(_map_dot)
	var frame := ReferenceRect.new()
	frame.size = _map_root.size
	frame.border_color = Color(0.9, 0.88, 0.82, 0.35)
	frame.border_width = 2.0
	frame.editor_only = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_root.add_child(frame)
	world.changed.connect(_redraw_minimap)
	_map_root.visible = false        # 평소에는 안 보여요 (N으로 펼쳐요)
	_map_dirty = true
	_minimap_step()


## 미니맵 위에서 휠을 돌리면 가까이, 멀리 보여요.
func _minimap_wheel(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_map_px = minf(_map_px * 1.15, MAP_ZOOM.y)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_map_px = maxf(_map_px / 1.15, MAP_ZOOM.x)


## 미니맵을 다시 그려야 한다고 표시만 해요. 실제로는 여러 프레임에 나눠서 그려요 (한 번에 그리면 화면이 끊겨요).
func _redraw_minimap() -> void:
	_map_dirty = true


func _minimap_step() -> void:
	var w := _map_world
	if _map_row < 0:
		if not _map_dirty:
			return
		_map_dirty = false
		_map_drawn = _map_player
		_map_next = _map_player - _map_size / 2
		_map_next.x = clampi(_map_next.x, 0, maxi(0, w.width - _map_size.x))
		if _map_player.y < 0:
			_map_next.y = clampi(_map_next.y, w.low, -Subway.GAP * 64 - _map_size.y)
		else:
			_map_next.y = clampi(_map_next.y, 0, maxi(0, w.height - _map_size.y))
		_map_img = Image.create(_map_size.x, _map_size.y, false, Image.FORMAT_RGBA8)
		_map_row = 0
	var until := mini(_map_size.y, _map_row + (MINI_ROWS if _map_tex.texture != null else _map_size.y))
	for y in range(_map_row, until):
		for x in _map_size.x:
			var cell := _map_next + Vector2i(x, y)
			var col := Color(0.12, 0.13, 0.15, 0.9)
			var t := w.tile_at(cell)
			var roof := w.roof_of(cell)
			if t == "d" or t == "o":
				col = Color("d9a441")   # 문
			elif roof > 0:
				col = Color("8a9099").lerp(Color("4d5478"), minf(1.0, (roof - 1) / 8.0))   # 높을수록 짙어요
			else:
				match t:
					"f": col = Color(0.34, 0.34, 0.37, 0.9)      # 땅속의 터널과 역
					"^", "v": col = Color("6fd08a")
					",": col = Color(0.2, 0.27, 0.17, 0.9)
					":": col = Color(0.55, 0.5, 0.36, 0.9)
					"~": col = Color(0.16, 0.3, 0.38, 0.9)
					"t": col = Color(0.12, 0.2, 0.11, 0.9)
					"R": col = Color(0.4, 0.38, 0.35, 0.9)
					" ": col = Color(0, 0, 0, 0.9)
					"F", "J": col = Color("a0703c")
					"B": col = Color("e8c88a")
					"T": col = Color("f2c94c")
					"W", "G", "P", "S", "D", "A", "L", "K", "C", "V", "N", "E", "Y", "Z", "O", "U": col = Color("ffffff")
			if w.zone_of(cell) >= 0:
				if w.is_settlement(cell):
					col = Color("f2c94c")
				elif w.is_my_zone(cell):
					col = Color("4fae6a")
			_map_img.set_pixel(x, y, col)
	_map_row = until
	if _map_row >= _map_size.y:
		_map_row = -1
		_map_origin = _map_next
		_map_tex.texture = ImageTexture.create_from_image(_map_img)


# ---------------------------------------------------------------- 전체 지도 (M키, map_panel.gd)

func setup_map(maps: Maps, world: WorldMap, player: Player) -> void:
	if world.plan == null:
		return
	map = MapPanel.new()
	map.maps = maps
	map.world = world
	map.player = player
	map.underground = underground
	map.closed.connect(close_world_map)
	add_child(map)


func toggle_world_map() -> void:
	if map != null:
		map.toggle()


## 전체 지도가 열려 있으면 닫고 true
func close_world_map() -> bool:
	if map == null or not map.visible:
		return false
	map.visible = false
	return true


func toggle_minimap() -> void:
	_map_root.visible = not _map_root.visible


func toggle_help() -> void:
	guide.visible = not guide.visible


## 조작 안내가 열려 있으면 닫고 true
func close_help() -> bool:
	if not guide.visible:
		return false
	toggle_help()
	return true


## 글로 된 창에 이 글을 띄워요. 빈 글이면 닫혀요
func set_trade(text: String) -> void:
	page.show_text(text)


func show_message(text: String, seconds: float = 1.8) -> void:
	_msg.text = Keys.say(Lang.t(text))
	_msg_time = seconds
