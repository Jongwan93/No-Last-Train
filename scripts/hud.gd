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
var _help: UiWindow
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
const WM_SCALE := 2.2             # 전체 지도에서 구역 하나의 크기 (픽셀)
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
var _wm_signs: Array[Label] = []
var job_at := Vector2(-1, -1)     # 그 의뢰로 가야 할 칸
var _wm_job: Label
var _wm_root: UiWindow
var _wm_me: ColorRect
var _wm_me_label: Label
var admin: AdminPanel              # 관리자 창 (F4)
var page: TextWindow               # 거래, 작업대, 짐칸, 기술처럼 글로 된 창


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
	admin = AdminPanel.new()
	page = TextWindow.new()
	page.id = "page"
	page.home = Vector2(-84, 116)
	_help = UiWindow.new()
	_help.id = "help"
	_help.title = "조작 안내"
	_help.home = Vector2(INF, 110)
	_help.visible = false
	for w: UiWindow in [body, bag, admin, page, _help]:
		add_child(w)
	var l := _make_label(Vector2(18, UiWindow.BAR + 10), Vector2(10, 10), 14)
	l.text = HELP.replace("\r", "")      # 윈도에서 내려받으면 줄 끝에 \r이 붙어요
	remove_child(l)
	_help.add_child(l)
	_help.size = l.get_combined_minimum_size() + Vector2(36, UiWindow.BAR + 24)
	_help.closed.connect(close_help)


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
	for part: UiPanel in [watch, moodles, dash, body, bag]:
		part.player = player
	watch.cycle = cycle


const HELP := """[ 움직이기 ]
W A S D  걷기        Shift  달리기        Space  울타리나 세워 둔 차 넘기
계단은 걸어서 오르내린다. 상가나 병원에는 승강기도 있다 (문 앞에서 E, 문이 열리면 한 번 더 E). 옥상 끝에는 난간이 없으니 발밑을 조심하자.
[ 싸우기 ]
오른쪽 버튼 누르고 있기  조준        왼쪽 클릭  공격        조준 중 Space  밀치기        Z  무기 바꾸기        R  재장전
근접 무기는 앞에 있는 적을 한꺼번에 때린다. 연발총은 왼쪽 버튼을 누르고 있으면 이어서 나간다. 이어 쏠수록 총구가 들려서 빗나가니 끊어 쏘자.
부착물은 총을 들고 소지품 창에서 단다. 조준경을 달면 조준할 때 마우스 쪽으로 더 멀리 보인다. 로켓은 가까이 쏘면 나도 다친다.
소리 나는 것과 불붙는 것은 소지품 창에서 손에 들고, 왼쪽 클릭으로 던진다. X를 누르면 도로 넣는다.
물린 상처는 병을 옮긴다. H 창에서 살펴보고 빨리 손써야 한다. 잘 먹고 잘 쉬면 몸이 이겨 내기도 한다.
[ 살피기 ]
F 누르고 있기  상자, 가구, 바닥의 짐 뒤지기        E  문, 탈것, 상인, 작업대처럼 옆에 있는 것 쓰기
침대나 소파를 바라보고 E를 누르면 잠을 잔다. 문을 닫고, 낮에 조용히 지냈을수록 편히 잔다. 자다가 아무 글쇠나 누르면 일어난다.
잠긴 문과 차, 쓰러진 시체, 물가, 화덕, 전축, 길에서 만난 사람 옆에서도 E를 눌러 보자. 할 수 있는 일이 나온다.
가방에는 칸이 있다. 자리가 없으면 줍지 못하고, 억지로 안고 가면 느려진다. 라디오, 테이프, 물통은 소지품 창에서 눌러서 쓴다.
비가 오면 발소리가 묻히지만 옷이 젖는다. 벌레와 새가 울음을 그치면 가까이에 뭔가 있는 거다.
새 떼가 날아오르면 그 소리에 좀비가 돌아본다. 들개는 등을 보이고 달리면 쫓아온다. 쓰러진 짐승 곁에서 F를 누르고 있으면 고기를 발라낸다.
길 잃은 개나 가축에게 다가가 E를 누르면 먹이를 나눠 준다. 몇 번 받아먹으면 따라온다. 걸어서 다가가고, 막힌 안전 구역까지 데려가야 한다.
내 짐승 곁에서 E  달걀, 젖, 털 거두기나 말에 올라타기        X  돌보기 (따라오게 하기, 먹이 주기, 잡기)
H  몸 상태 (다친 곳에 붕대 감기)        I  소지품과 입은 것        G  먹고 마시기        K  교본 읽기        U  손전등
Tab  기술        J  수첩 (할 일과 의뢰)        M  주변 지도 (위에서 휠로 가까이, 멀리)        N  전체 지도
[ 짓기 ]
B  무엇을 지을지 고르기        왼쪽 클릭, E  바라보는 칸에 짓기        E  바리케이드 걷기        X  옆 시설 철거, 짓기 그만두기
Q  안전 구역의 창고에 고철 넣고 만든 물건 꺼내기
옥상에서 B를 누르면 건너편 옥상까지 널빤지 다리를 놓을 수 있다. 옥상에는 건물 안 계단으로만 올라간다.
출입구를 모두 막은 곳은 안전 구역이 된다. 작업대나 텃밭은 그 안에만 지을 수 있다.
[ 탈것 ]
E  타고 내리기        W  앞으로        S  브레이크와 후진        A D  핸들        C  연료 넣기        L  짐칸        F  경적
X  차 옆에서 살펴보기 (부품 갈기, 철판 덧대기, 뜯기, 견인)이나 멈춘 차 안에서 지내기 (자기, 요리, 물, 커튼)
T 누르고 있기  옆에서 수리 (부품)        Space  헬기와 비행기 뜨고 내리기 (비행기는 도로에서 속도를 낸 뒤)
장갑차, 탱크, 자주포는 마우스로 포를 돌리고 왼쪽 클릭으로 쏜다. 큰 차는 운전 교본을 읽어야 몰 수 있다.
[ 그 밖에 ]
창은 게임을 멈추지 않는다. 제목줄을 끌어 옮기고, 번호가 붙은 줄은 눌러서도 고른다. 창 크기는 Esc 창에서 바꾼다.
P  안전 구역에서 저장 (안전 구역에 들어갈 때와 아침에는 저절로 저장된다)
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
		var here := _wm_point((player.position / WorldMap.TILE + (Vector2(0, Subway.DEEP * 64) if player.position.y < 0.0 else Vector2.ZERO)) / Region.S)
		_wm_me.position = here - Vector2(5, 5)
		_wm_me_label.position = here + Vector2(8, -10)
		_wm_job.visible = job_at.x >= 0.0
		_wm_job.position = _wm_point(job_at / Region.S) - Vector2(8, 13)
		while _wm_signs.size() < signs.size():
			var l := _make_label(Vector2.ZERO, Vector2(160, 22), 16)
			l.modulate = Color("9fd6ff")
			remove_child(l)
			_wm_root.add_child(l)
			_wm_signs.append(l)
		for i in _wm_signs.size():
			_wm_signs[i].visible = i < signs.size()
			if i < signs.size():
				_wm_signs[i].text = "◆ " + signs[i][1]
				_wm_signs[i].position = _wm_point(signs[i][0] / Region.S) - Vector2(8, 12)
	_hint.text = player.hint if Difficulty.show_hints and not player.dead else ""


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
					"W", "G", "P", "S", "D", "A", "L", "K", "C", "V", "N", "E", "Y", "Z", "O": col = Color("ffffff")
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

const WM_MID := Vector2(550, 322)  # 창 안에서 지도의 한가운데

## 구역 좌표(소수도 됨)를 전체 지도 화면에서의 위치로 바꿔요. 게임 화면처럼 45도 돌려서 보여 줘요.
func _wm_point(s: Vector2) -> Vector2:
	var d := s - Vector2(Region.SW, Region.SH) * 0.5
	return WM_MID + Vector2((d.x - d.y) * WM_SCALE * 0.7071, (d.x + d.y) * WM_SCALE * 0.7071 * 0.5)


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
	_wm_root = UiWindow.new()
	_wm_root.id = "map"
	_wm_root.title = "전체 지도"
	_wm_root.home = Vector2(INF, 110)
	_wm_root.size = Vector2(1100, 610)
	_wm_root.closed.connect(close_world_map)
	add_child(_wm_root)
	# 그림을 45도 돌리고 위아래로 눌러서, 게임 화면과 같은 방향으로 보이게 해요.
	var squash := Control.new()
	squash.position = WM_MID
	squash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squash.scale = Vector2(1.0, 0.5)
	_wm_root.add_child(squash)
	var spin := Control.new()
	spin.rotation = PI / 4.0
	spin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squash.add_child(spin)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(plan.map_image())
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.size = Vector2(Region.SW, Region.SH) * WM_SCALE
	tex.position = -tex.size * 0.5
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spin.add_child(tex)
	if underground != null and underground.known:
		var lines := TextureRect.new()
		lines.texture = ImageTexture.create_from_image(_metro_image(plan))
		lines.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lines.stretch_mode = TextureRect.STRETCH_SCALE
		lines.size = tex.size
		lines.position = tex.position
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spin.add_child(lines)
	for t: Dictionary in plan.towns:
		var rank: int = t["rank"]
		var l := _make_label(_wm_point(Vector2(t["x"], t["y"])) + Vector2(6, -22 if rank >= 2 else -16), Vector2(220, 24), [11, 13, 15, 19][rank])
		l.text = t["name"] + ("  ← 시작한 곳" if t["start"] else "")
		l.modulate = Color("ffd9a0") if t["start"] else Color(1, 1, 1, 0.92)
		remove_child(l)
		_wm_root.add_child(l)
	# 큰 장소는 점으로 표시해요.
	for key: Vector2i in plan.places:
		var mark: Variant = {"military": Color("d8523f"), "airport": Color("6fd0f0"), "port": Color("4a78e0"), "beach": Color("f0a04a"), "prison": Color("c9b27a"), "funfair": Color("e88ad0"), "zoo": Color("8fc97a"), "stad_a": Color("d88fb0")}.get(plan.places[key])
		if mark == null:
			continue
		var dot := ColorRect.new()
		dot.color = mark
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_wm_me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wm_me.size = Vector2(10, 10)
	_wm_root.add_child(_wm_me)
	_wm_me_label = _make_label(Vector2.ZERO, Vector2(120, 22), 14)
	_wm_me_label.text = "나"
	_wm_me_label.modulate = Color("ff8a7a")
	remove_child(_wm_me_label)
	_wm_root.add_child(_wm_me_label)
	var title := _make_label(Vector2(16, UiWindow.BAR + 8), Vector2(300, 100), 12)
	title.text = "파랑 = 강과 바다,  짙은 초록 = 숲\n회색 = 바위산,  밝은 회색 = 도시\n흰 선 = 도로,  노랑 = 생존자 거점\n점: 빨강 = 군부대,  하늘 = 공항\n파랑 = 항구,  주황 = 해변 가게"
	if underground != null and underground.known:
		title.text += "\n주황 선 = 지하철"
	remove_child(title)
	_wm_root.add_child(title)


## 지하철 노선만 그린 그림. 구역 하나가 두 점이에요
func _metro_image(plan: Region) -> Image:
	var img := Image.create(Region.SW * 2, Region.SH * 2, false, Image.FORMAT_RGBA8)
	for key: Vector2i in plan.rails:
		img.set_pixelv(key * 2, Color("ff8a2a"))
		for way: int in [Subway.E, Subway.SO]:
			if int(plan.rails[key]) & way:
				img.set_pixelv(key * 2 + Subway.STEP[way], Color("ff8a2a"))
	for key: Vector2i in plan.stops:
		img.fill_rect(Rect2i(key * 2 - Vector2i.ONE, Vector2i(3, 3)), Color("2a2320"))
		img.set_pixelv(key * 2, Color.WHITE)
	return img


## 노선을 새로 알았을 때: 전체 지도를 다음에 열 때 다시 만들어요
func forget_world_map() -> void:
	if _wm_root != null:
		_wm_root.queue_free()
		_wm_root = null
		_wm_signs.clear()


func toggle_minimap() -> void:
	_map_root.visible = not _map_root.visible


func toggle_help() -> void:
	_help.visible = not _help.visible


## 조작 안내가 열려 있으면 닫고 true
func close_help() -> bool:
	if not _help.visible:
		return false
	toggle_help()
	return true


## 글로 된 창에 이 글을 띄워요. 빈 글이면 닫혀요
func set_trade(text: String) -> void:
	page.show_text(text)


func show_message(text: String, seconds: float = 1.8) -> void:
	_msg.text = text
	_msg_time = seconds
