class_name Hud
extends CanvasLayer
## 화면 위 정보. 평소에는 거의 아무것도 안 보여요: 수치와 조작법은 띄우지 않고, 몸과 물건으로 알게 해요.
##  - 시계를 찾아서 차면 오른쪽 위에 시계 (watch_face.gd)
##  - 숨이 차거나 피가 나면 오른쪽에 작은 그림 (moodles.gd)
##  - 탈것에 타면 아래 가운데에 계기판 (dashboard.gd)
##  - H: 몸 상태 (body_panel.gd), I: 소지품 (bag_panel.gd), J: 수첩, F1: 조작 안내

var _font := UiPanel.font()
var watch: WatchFace
var moodles: Moodles
var dash: Dashboard
var body: BodyPanel
var bag: BagPanel
var _hint: Label
var _msg: Label
var _msg_time := 0.0
var _help_bg: ColorRect
var _help: Label
var _job_bg: ColorRect
var _job_left: Label
var _job_right: Label
var _hurt: ColorRect                # 맞았을 때와 체력이 낮을 때 화면이 붉어져요

# 미니맵: 네모난 창 안에, 화면과 같은 방향이 되도록 지도를 45도 돌려서 보여 줘요. 가운데가 나예요.
const MAP_BOX := 200.0            # 창의 크기 (픽셀)
const MAP_ZOOM := Vector2(2.0, 5.0)   # 지도 한 칸이 몇 픽셀인지: 가장 멀리, 가장 가까이
var _map_px := 2.6                # 미니맵 위에서 휠을 돌리면 바뀌어요
var _map_spin: Control
var _map_world: WorldMap
var _map_root: Control
var _map_tex: TextureRect
var _map_dot: Polygon2D
const MINI := 160                 # 미리 그려 두는 범위 (가로세로 칸 수). 가장 멀리 볼 때 모서리까지 차는 크기
const WM_SCALE := 2.6             # 전체 지도에서 구역 하나의 크기 (픽셀)
var _map_size := Vector2i(MINI, MINI)
var _map_origin := Vector2i.ZERO  # 미니맵 왼쪽 위 칸
var _map_player := Vector2i.ZERO
var _map_drawn := Vector2i(-99999, -99999)
const MINI_ROWS := 8               # 한 프레임에 그리는 줄 수
var _map_dirty := false
var _map_row := -1                # 그리는 중인 줄 (-1 = 안 그리는 중)
var _map_next := Vector2i.ZERO    # 그리는 중인 그림의 왼쪽 위 칸
var _map_img: Image
var job_at := Vector2(-1, -1)     # 그 의뢰로 가야 할 칸
var _wm_job: Label
var _trade_was := ""
var _wm_root: Control
var _wm_me: ColorRect
var _wm_me_label: Label
var _trade_bg: ColorRect
var _trade: Label


func _ready() -> void:
	_hurt = ColorRect.new()
	_hurt.color = Color(0.7, 0.05, 0.05, 0.0)
	_hurt.size = Vector2(1280, 720)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt)

	watch = WatchFace.new()
	moodles = Moodles.new()
	dash = Dashboard.new()
	for part: Control in [moodles, dash, watch]:
		add_child(part)

	# 거래 창 (상인 옆에서 E)
	_trade_bg = ColorRect.new()
	_trade_bg.color = Color(0.06, 0.07, 0.09, 0.9)
	_trade_bg.position = Vector2(700, 112)
	_trade_bg.size = Vector2(560, 590)
	_trade_bg.visible = false
	add_child(_trade_bg)
	_trade = _make_label(Vector2(724, 128), Vector2(520, 560), 17)
	_trade.visible = false

	_hint = _make_label(Vector2(0, 660), Vector2(1280, 30), 17)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(1, 1, 1, 0.75)

	_msg = _make_label(Vector2(0, 536), Vector2(1280, 30), 18)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.modulate = Color("f0d9b8")

	body = BodyPanel.new()
	bag = BagPanel.new()
	add_child(body)
	add_child(bag)

	_help_bg = ColorRect.new()
	_help_bg.color = Color(0.05, 0.055, 0.065, 0.95)
	_help_bg.size = Vector2(1280, 720)
	_help_bg.visible = false
	add_child(_help_bg)
	_help = _make_label(Vector2(90, 40), Vector2(1100, 640), 16)
	_help.visible = false
	_help.text = HELP


## 화면 조각들에 플레이어와 시계를 이어 줘요.
func setup(player: Player, cycle: DayCycle) -> void:
	for part: UiPanel in [watch, moodles, dash, body, bag]:
		part.player = player
	watch.cycle = cycle


const HELP := """조작 안내                                                                                             F1: 닫기

[ 움직이기 ]
W A S D  걷기        Shift  달리기        Space  울타리나 세워 둔 차 넘기
계단은 걸어서 오르내려요. 상가나 병원에는 승강기도 있어요 (문 앞에서 E, 문이 열리면 한 번 더 E). 옥상 끝에는 난간이 없으니 발밑을 조심하세요.
[ 싸우기 ]
오른쪽 버튼 누르고 있기  조준        왼쪽 클릭  공격        조준 중 Space  밀치기        Z  무기 바꾸기        R  재장전
[ 살피기 ]
F 누르고 있기  상자, 가구, 바닥의 짐 뒤지기        E  문, 탈것, 상인, 작업대처럼 옆에 있는 것 쓰기
H  몸 상태 (다친 곳에 붕대 감기)        I  소지품과 입은 것        G  음식 먹기        K  교본 읽기        U  손전등
Tab  기술        J  수첩 (할 일과 의뢰)        M  주변 지도 (위에서 휠로 가까이, 멀리)        N  전체 지도
[ 짓기 ]
B  무엇을 지을지 고르기        왼쪽 클릭, E  바라보는 칸에 짓기        E  바리케이드 걷기        X  옆 시설 철거, 짓기 그만두기
Q  안전 구역의 창고에 고철 넣고 만든 물건 꺼내기
옥상에서 B를 누르면 건너편 옥상까지 널빤지 다리를 놓을 수 있어요. 옥상에는 건물 안 계단으로만 올라가요.
출입구를 모두 막은 곳은 안전 구역이 돼요. 작업대나 텃밭은 그 안에만 지을 수 있어요.
[ 탈것 ]
E  타고 내리기        W  앞으로        S  브레이크와 후진        A D  핸들        C  연료 넣기        L  짐칸
T 누르고 있기  옆에서 수리 (부품)        Space  헬기와 비행기 뜨고 내리기 (비행기는 도로에서 속도를 낸 뒤)
장갑차, 탱크, 자주포는 마우스로 포를 돌리고 왼쪽 클릭으로 쏴요. 큰 차는 운전 교본을 읽어야 몰 수 있어요.
[ 그 밖에 ]
P  안전 구역에서 저장 (안전 구역에 들어갈 때와 아침에는 저절로 저장돼요)        Ctrl+N  새 게임
F2  난이도        F3  소리 켜고 끄기        Esc  창 닫기, 잠깐 멈춤"""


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
	_msg.position.y = 536.0 if player.vehicle == null else 494.0      # 계기판 위로 비켜요
	var red := player.hurt_flash / 0.3 * 0.3
	if player.health < 35.0 and not player.dead:
		# 체력이 낮으면 심장 뛰듯 붉게 깜빡여요.
		red = maxf(red, (0.12 + 0.08 * sin(Time.get_ticks_msec() / 180.0)) * (1.0 - player.health / 35.0))
	_hurt.color.a = red
	if _map_dot != null:
		# 미니맵은 내 주변만 보여 줘요. 몇 칸 움직이면 다시 그려요.
		var pc := Vector2i(player.position / WorldMap.TILE)
		_map_player = pc
		if maxi(absi(pc.x - _map_drawn.x), absi(pc.y - _map_drawn.y)) >= 8:
			_map_dirty = true
		if _map_root.visible:
			_minimap_step()
		_map_spin.scale = Vector2.ONE * _map_px
		_map_tex.position = Vector2(_map_origin) - player.position / WorldMap.TILE
		_map_dot.rotation = player.look.angle()
	if _wm_root != null and _wm_root.visible:
		var here := _wm_point(player.position / WorldMap.TILE / Region.S)
		_wm_me.position = here - Vector2(5, 5)
		_wm_me_label.position = here + Vector2(8, -10)
		_wm_job.visible = job_at.x >= 0.0
		_wm_job.position = _wm_point(job_at / Region.S) - Vector2(8, 13)
	_hint.text = player.hint if Difficulty.show_hints and not player.dead else ""


func setup_minimap(world: WorldMap) -> void:
	_map_world = world
	_map_size = Vector2i(mini(MINI, world.width), mini(MINI, world.height))
	_map_root = Control.new()
	_map_root.size = Vector2.ONE * MAP_BOX
	_map_root.position = Vector2(1268.0, 708.0) - _map_root.size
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
	_map_root.visible = false        # 평소에는 안 보여요 (M으로 펼쳐요)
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
					",": col = Color(0.2, 0.27, 0.17, 0.9)
					":": col = Color(0.55, 0.5, 0.36, 0.9)
					"~": col = Color(0.16, 0.3, 0.38, 0.9)
					"t": col = Color(0.12, 0.2, 0.11, 0.9)
					"R": col = Color(0.4, 0.38, 0.35, 0.9)
					" ": col = Color(0, 0, 0, 0.9)
					"F": col = Color("a0703c")
					"B": col = Color("e8c88a")
					"T": col = Color("f2c94c")
					"W", "G", "P", "S", "D", "A", "L": col = Color("ffffff")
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


# ---------------------------------------------------------------- 전체 지도 (N키)

## 구역 좌표(소수도 됨)를 전체 지도 화면에서의 위치로 바꿔요. 게임 화면처럼 45도 돌려서 보여 줘요.
func _wm_point(s: Vector2) -> Vector2:
	var d := s - Vector2(Region.SW, Region.SH) * 0.5
	return Vector2(640.0 + (d.x - d.y) * WM_SCALE * 0.7071, 376.0 + (d.x + d.y) * WM_SCALE * 0.7071 * 0.5)


## 전체 지도가 열려 있으면 닫고 true
func close_world_map() -> bool:
	if _wm_root == null or not _wm_root.visible:
		return false
	_wm_root.visible = false
	return true


func toggle_world_map() -> void:
	if _map_world == null or _map_world.plan == null:
		return
	if _wm_root != null:
		_wm_root.visible = not _wm_root.visible
		return
	var plan := _map_world.plan
	_wm_root = Control.new()
	add_child(_wm_root)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.06, 0.93)
	bg.size = Vector2(1280, 720)
	_wm_root.add_child(bg)
	# 그림을 45도 돌리고 위아래로 눌러서, 게임 화면과 같은 방향으로 보이게 해요.
	var squash := Control.new()
	squash.position = Vector2(640, 376)
	squash.scale = Vector2(1.0, 0.5)
	_wm_root.add_child(squash)
	var spin := Control.new()
	spin.rotation = PI / 4.0
	squash.add_child(spin)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(plan.map_image())
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.size = Vector2(Region.SW, Region.SH) * WM_SCALE
	tex.position = -tex.size * 0.5
	spin.add_child(tex)
	for t: Dictionary in plan.towns:
		var rank: int = t["rank"]
		var l := _make_label(_wm_point(Vector2(t["x"], t["y"])) + Vector2(6, -22 if rank >= 2 else -16), Vector2(220, 24), [11, 13, 15, 19][rank])
		l.text = t["name"] + ("  ← 시작한 곳" if t["start"] else "")
		l.modulate = Color("ffd9a0") if t["start"] else Color(1, 1, 1, 0.92)
		remove_child(l)
		_wm_root.add_child(l)
	# 큰 장소는 점으로 표시해요.
	for key: Vector2i in plan.places:
		var mark: Variant = {"military": Color("d8523f"), "airport": Color("6fd0f0"), "port": Color("4a78e0"), "beach": Color("f0a04a")}.get(plan.places[key])
		if mark == null:
			continue
		var dot := ColorRect.new()
		dot.color = mark
		dot.size = Vector2(6, 6)
		dot.position = _wm_point(Vector2(key) + Vector2(0.5, 0.5)) - Vector2(3, 3)
		_wm_root.add_child(dot)
	_wm_job = _make_label(Vector2.ZERO, Vector2(120, 22), 18)
	_wm_job.text = "★ 의뢰"
	_wm_job.modulate = Color("ffd36e")
	remove_child(_wm_job)
	_wm_root.add_child(_wm_job)
	_wm_me = ColorRect.new()
	_wm_me.color = Color("ff4d3d")
	_wm_me.size = Vector2(10, 10)
	_wm_root.add_child(_wm_me)
	_wm_me_label = _make_label(Vector2.ZERO, Vector2(120, 22), 14)
	_wm_me_label.text = "나"
	_wm_me_label.modulate = Color("ff8a7a")
	remove_child(_wm_me_label)
	_wm_root.add_child(_wm_me_label)
	var title := _make_label(Vector2(24, 16), Vector2(1200, 84), 16)
	title.text = "전체 지도   가로 %d칸 × 세로 %d칸   ·   N: 닫기\n파랑 = 강과 바다,  짙은 초록 = 숲,  회색 = 바위산,  밝은 회색 = 도시,  흰 선 = 도로,  노랑 = 생존자 거점\n점: 빨강 = 군부대,  하늘 = 공항,  파랑 = 항구,  주황 = 해변 가게" % [Region.TW, Region.TH]
	remove_child(title)
	_wm_root.add_child(title)


func toggle_minimap() -> void:
	_map_root.visible = not _map_root.visible


## 직업 고르는 화면. 두 글이 모두 비면 닫혀요.
func show_jobs(left: String, right: String) -> void:
	if _job_bg == null:
		_job_bg = ColorRect.new()
		_job_bg.color = Color(0.05, 0.06, 0.08, 0.96)
		_job_bg.size = Vector2(1280, 720)
		add_child(_job_bg)
		_job_left = _make_label(Vector2(120, 24), Vector2(420, 690), 17)
		_job_right = _make_label(Vector2(560, 130), Vector2(660, 460), 21)
		_job_right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var on := left != "" or right != ""
	_job_bg.visible = on
	_job_left.visible = on
	_job_right.visible = on
	_job_left.text = left
	_job_right.text = right


func toggle_help() -> void:
	_help.visible = not _help.visible
	_help_bg.visible = _help.visible


## 조작 안내가 열려 있으면 닫고 true
func close_help() -> bool:
	if not _help.visible:
		return false
	toggle_help()
	return true


func set_trade(text: String) -> void:
	_trade_bg.visible = text != ""
	_trade.visible = text != ""
	_trade.text = text
	_map_root.modulate.a = 0.0 if text != "" else 0.85   # 창과 겹치지 않게
	if text == "" or text == _trade_was:
		return
	_trade_was = text
	# 글이 길면 글자와 줄 간격을 줄이고, 그래도 모자라면 창을 위로 늘려요.
	var rows := text.count("\n") + 1
	var font_size := 17
	while font_size > 13 and rows * (_font.get_height(font_size) + 1.0) > 660.0:
		font_size -= 1
	var gap := clampf(560.0 / rows - _font.get_height(font_size), 0.0, 3.0)
	_trade.add_theme_font_size_override("font_size", font_size)
	_trade.add_theme_constant_override("line_spacing", int(gap))
	var tall := maxf(560.0, rows * (_font.get_height(font_size) + int(gap)))
	_trade_bg.position.y = 672.0 - tall
	_trade_bg.size.y = tall + 30.0
	_trade.position.y = _trade_bg.position.y + 16.0
	_trade.size.y = tall


func show_message(text: String, seconds: float = 1.8) -> void:
	_msg.text = text
	_msg_time = seconds
