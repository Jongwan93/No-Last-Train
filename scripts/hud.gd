class_name Hud
extends CanvasLayer
## 화면 위 정보: 스태미나 바, 현재 위치(지상/지붕), 조작 안내, 동작 힌트.

const BAR_W := 260.0
const BAR_H := 16.0

var _font := SystemFont.new()
var _bar_fill: ColorRect
var _hp_fill: ColorRect
var _status: Label
var _hint: Label
var _msg: Label
var _msg_time := 0.0
var _clock: Label
var _heat_fill: ColorRect
var _heat_label: Label
var _bag: Label
var _help: Label
var _build: Label
var _gear: Label
var _job_bg: ColorRect
var _job_left: Label
var _job_right: Label
var _hurt: ColorRect                # 맞았을 때와 체력이 낮을 때 화면이 붉어져요
var shop_note := ""                # 가게가 있으면 평판을 여기에 적어요 (main.gd가 채움)

# 미니맵: 화면과 같은 방향이 되도록 45도 돌려서 보여줘요.
const MAP_PX := 2.0               # 지도 한 칸을 미니맵에서 몇 픽셀로 그릴지
var _map_world: WorldMap
var _map_root: Control
var _map_tex: TextureRect
var _map_dot: ColorRect
const MINI := 64                  # 미니맵에 보이는 범위 (가로세로 칸 수)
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
var job_note := ""                # 맡은 용병 의뢰 한 줄 (main.gd가 정해요)
var job_at := Vector2(-1, -1)     # 그 의뢰로 가야 할 칸
var goal_note := ""               # 첫 목표 한 줄
var _goal: Label
var _job: Label
var _wm_job: Label
var _trade_was := ""
var _wm_root: Control
var _wm_me: ColorRect
var _wm_me_label: Label
var _trade_bg: ColorRect
var _trade: Label


func _ready() -> void:
	# 한글이 깨지지 않도록 시스템의 한글 글꼴을 써요.
	_font.font_names = PackedStringArray([
		"Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR", "sans-serif",
	])

	_hurt = ColorRect.new()
	_hurt.color = Color(0.7, 0.05, 0.05, 0.0)
	_hurt.size = Vector2(1280, 720)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt)

	_hp_fill = _make_bar(20.0, Color("d9534f"))
	_bar_fill = _make_bar(44.0, Color("6fcf6f"))

	_status = _make_label(Vector2(20, 70), Vector2(1100, 28), 18)
	_bag = _make_label(Vector2(20, 98), Vector2(1100, 26), 16)
	_build = _make_label(Vector2(20, 124), Vector2(900, 26), 16)
	_build.modulate = Color("9fd0ff")
	_gear = _make_label(Vector2(20, 150), Vector2(1100, 26), 16)
	_gear.modulate = Color("ffd9a0")
	var help := _make_label(Vector2(20, 182), Vector2(700, 520), 14)
	help.modulate = Color(1, 1, 1, 0.7)
	_help = help
	help.text = "WASD / 방향키: 이동 (화면 방향 기준)\n오른쪽 버튼 누르고 있기: 조준 (걷는 방향과 상관없이 마우스 쪽을 봐요)   왼쪽 클릭: 공격   조준 중 Space: 밀치기\nZ: 무기 바꾸기   V: 재장전   (총소리는 아주 멀리 퍼져요)\nTab: 기술 (프리러닝·전투·은신·공학·장사, A D로 갈래 바꾸기)\nShift: 달리기 (소리가 멀리 퍼져요)\nSpace: 넘기 · 오르기 · 내려가기\nShift+Space: 지붕 사이 도약\nE: 표시된 칸에 짓기 (B로 종류 고르기)   X: 옆 시설 철거\n출입구를 다 막으면 안전 구역. 작업대·발전기·태양광판·포탑·텃밭은 그 안에만 지어요\nF: 상자와 가구 뒤지기 (누르고 있기)   H: 붕대   G: 음식\n건물: 노란 차양이 문이에요. R로 문을 열고 닫아요 (걸어가서 밀어도 열려요). 문을 다 닫으면 임시 거점\nQ: 안전 구역 창고 (고철 넣기, 부품 꺼내기)\nR: 상인과 거래 / 작업대 / 발전기 켜고 끄기 / 텃밭 수확 / 내 가게 관리 / 침상과 주민\nP: 안전 구역에서 저장 (안전 구역에 들어갈 때와 아침에 자동 저장)   Ctrl+N: 새 게임\nM: 미니맵 숨기기 / 보이기 (노랑 = 생존자 거점, 초록 = 내 안전 구역, 빨간 점 = 나)   N: 전체 지도\n좀비: 회색 = 보통, 보라 = 지붕에 기어오름, 큰 붉은 놈 = 울타리를 부숨\n탈것: 옆에서 R로 타고 내려요. W 앞으로, S 브레이크와 후진, A / D 핸들. C로 연료통을 넣어요. 부품이 있으면 옆에서 T를 눌러 고쳐요. L로 짐칸을 열어요. 세워 둔 차는 길을 막아서 출입구를 막는 데 써요 (Space로 넘기). 헬기와 비행기는 Space로 뜨고 내려요\nK: 교본 읽기 (탈것 숙련도는 책장에서 찾은 교본을 읽어서 올려요)\nU: 손전등 켜기 / 끄기 (밤에 켜면 앞이 보이지만 좀비 눈에도 잘 띄어요. 안개가 끼면 서로 잘 안 보여요)\nF2: 난이도 조절 (좀비 수, 뛰는 좀비, 특수 좀비, 밤 습격)\nF3: 소리 켜기 / 끄기\nEsc: 열린 창 닫기 / 잠깐 멈추기 (소리 크기, 전체 화면, 첫 목표 안내, 끝내기)\nF1: 이 도움말 숨기기 / 보이기"

	# 오른쪽 위: 날짜와 시각, 소음 수치
	_clock = _make_label(Vector2(880, 16), Vector2(380, 30), 20)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_heat_fill = _make_bar(52.0, Color("e0a030"))
	_heat_fill.position.x = 1260.0 - BAR_W - 2.0
	_heat_fill.get_parent().get_child(_heat_fill.get_index() - 1).position.x = 1260.0 - BAR_W - 4.0
	_heat_label = _make_label(Vector2(780, 76), Vector2(480, 26), 15)
	_heat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_job = _make_label(Vector2(560, 124), Vector2(700, 26), 15)
	_job.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_job.modulate = Color("ffd36e")
	_goal = _make_label(Vector2(560, 150), Vector2(700, 26), 15)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal.modulate = Color("b8e6a0")

	# 거래 창 (상인 옆에서 R)
	_trade_bg = ColorRect.new()
	_trade_bg.color = Color(0.06, 0.07, 0.09, 0.9)
	_trade_bg.position = Vector2(700, 112)
	_trade_bg.size = Vector2(560, 590)
	_trade_bg.visible = false
	add_child(_trade_bg)
	_trade = _make_label(Vector2(724, 128), Vector2(520, 560), 17)
	_trade.visible = false

	_hint = _make_label(Vector2(0, 610), Vector2(1280, 36), 22)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_msg = _make_label(Vector2(0, 560), Vector2(1280, 36), 20)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.modulate = Color("ff8a7a")


func _make_bar(y: float, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = Vector2(20, y)
	bg.size = Vector2(BAR_W + 4, BAR_H + 4)
	add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(22, y + 2)
	fill.size = Vector2(BAR_W, BAR_H)
	add_child(fill)
	return fill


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


func refresh(player: Player, cycle: DayCycle) -> void:
	_job.text = "" if _trade_bg.visible else job_note
	_goal.text = "" if _trade_bg.visible else goal_note
	_clock.text = "%s · %d일차  %s  %s" % [cycle.season_name(), cycle.day, "밤" if cycle.is_night else "낮", cycle.clock_text()]
	_heat_fill.size.x = BAR_W * cycle.heat / 100.0
	if cycle.is_night:
		_heat_label.text = "소음 %d%%  ·  아침까지 버티세요" % int(cycle.heat)
	else:
		_heat_label.text = "소음 %d%%  ·  밤 첫 습격 예상 %d마리" % [int(cycle.heat), cycle.raid_size()]
	_hp_fill.size.x = BAR_W * minf(1.0, player.health / player.max_health())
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
		_minimap_step()
		_map_dot.position = (player.position / WorldMap.TILE - Vector2(_map_origin)) * MAP_PX - Vector2(3, 3)
	if _wm_root != null and _wm_root.visible:
		var here := _wm_point(player.position / WorldMap.TILE / Region.S)
		_wm_me.position = here - Vector2(5, 5)
		_wm_me_label.position = here + Vector2(8, -10)
		_wm_job.visible = job_at.x >= 0.0
		_wm_job.position = _wm_point(job_at / Region.S) - Vector2(8, 13)
	var ratio := minf(1.0, player.stamina / player.max_stamina())
	_bar_fill.size.x = BAR_W * ratio
	_bar_fill.color = Color("c0504a") if player.exhausted else Color("6fcf6f")
	var where: String = ["지상", "지붕", "높은 옥상"][player.level]
	if player.vehicle != null:
		var car := player.vehicle
		where = "%s %s" % [car.label(), "비행 중" if car.air else "탑승"]
	if player.in_safe_zone:
		where += " · 안전 구역"
	var place := _map_world.place_name(player.position) if _map_world != null else ""
	if place != "":
		where = place + " · " + where
	_status.text = "%s (%s)   |   체력 %d   |   스태미나 %d   |   위치: %s   |   프리러닝 Lv %d (%d/%d)" % [
		player.char_name, player.job_name(), int(player.health), int(player.stamina), where, player.fr_level, int(player.fr_xp), int(player.xp_needed())]
	var points := player.skill_points
	for tree: String in player.tree_points:
		points += player.tree_points[tree]
	if points > 0:
		_status.text += "   기술 포인트 %d (Tab)" % points
	var load := player.load_ratio()
	_bag.text = "돈 %d원   |   판자 %d   음식 %d   붕대 %d   고철 %d   부품 %d   덫 %d   연료통 %d   |   짐 %.1f / %d kg   |   창고: 고철 %d, 부품 %d, 탄 %d" % [
		player.money, player.planks, player.food, player.bandages, player.scrap, player.parts, player.traps, player.fuel,
		player.carried_weight(), int(player.carry_cap), player.stash_scrap, player.stash_parts, player.stash_ammo]
	var b: Dictionary = Player.BUILDABLES[player.build_index]
	_build.text = "건설(E): %s  ← %s     B: 다른 것 고르기" % [b["name"], player.cost_text(b["cost"])]
	if player.level > 0:
		_build.text = "지붕에서는 짚라인만 걸 수 있어요 (E)  ← %s" % player.cost_text(Player.ZIP_COST) if player.has_skill("zipline") else ""
	_gear.text = "무기: %s     방어구: %s     Z: 무기 바꾸기   V: 재장전" % [player.weapon_text(), player.armor_text()]
	if player.vehicle != null:
		var car := player.vehicle
		_gear.text = "%s     속도 %d km/h     %s     내구도 %d / %d" % [
			car.label(), int(car.speed * 0.075),
			("연료 %d%%" % car.fuel_pct()) if car.stats()["tank"] > 0.0 else "연료 필요 없음",
			int(car.hp), int(car.stats()["hp"])]
		if car.rowing():
			_gear.text += "     (노 젓는 중)"
	if shop_note != "":
		_build.text += "     " + shop_note
	if player.food_boost > 0.0:
		_bag.text += "   |   든든함 %d초" % int(player.food_boost)
	# 짐이 무거워질수록 노랑 → 빨강
	_bag.modulate = Color.WHITE
	if load > 1.0:
		_bag.modulate = Color("ff6b5e")
	elif load > Player.FAR_JUMP_MAX_LOAD:
		_bag.modulate = Color("f2c94c")
	if player.exhausted:
		_status.text += "   |   탈진!"
	_hint.text = player.hint


func setup_minimap(world: WorldMap) -> void:
	_map_world = world
	_map_size = Vector2i(mini(MINI, world.width), mini(MINI, world.height))
	_map_root = Control.new()
	_map_root.size = Vector2(_map_size) * MAP_PX
	_map_root.pivot_offset = _map_root.size * 0.5
	_map_root.rotation = PI / 4.0
	# 돌리면 대각선 길이만큼 넓어지니까, 그 마름모가 화면 오른쪽 아래에 딱 붙게 놓아요.
	var diag := maxf(_map_root.size.x, _map_root.size.y) * 1.42
	_map_root.position = Vector2(1272.0, 712.0) - Vector2(diag, diag) * 0.5 - _map_root.size * 0.5
	_map_root.modulate = Color(1, 1, 1, 0.85)
	add_child(_map_root)
	_map_tex = TextureRect.new()
	_map_tex.size = _map_root.size
	_map_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_root.add_child(_map_tex)
	_map_dot = ColorRect.new()
	_map_dot.color = Color("ff4d3d")
	_map_dot.size = Vector2(6, 6)
	_map_root.add_child(_map_dot)
	world.changed.connect(_redraw_minimap)
	_map_dirty = true
	_minimap_step()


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
			elif roof == 1:
				col = Color("7d848f")
			elif roof == 2:
				col = Color("5d6388")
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
