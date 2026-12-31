class_name StartScreen
extends UiPanel
## 게임을 켜면 나오는 첫 화면, 새 사람 만들기, 도입 글. 떠 있는 동안 게임은 멈춰 있고, 뒤로 진짜 동네가 보여요.
## mode: title 첫 화면, new 사람 만들기, town 시작할 도시 고르기, set 설정, hard 어려운 선택, help 조작 안내, story 도입 글
## 저장된 이야기는 새 사람으로 정말 시작할 때만 지워요 (main.gd의 _ready가 next를 보고 지워요).

const NAME := Splash.NAME         # 게임 이름은 splash.gd에 있어요
const GOLD := Color("d8c9a4")
const SOFT := Color(0.9, 0.88, 0.82, 0.72)
const NEAR := {"title": 1.75, "new": 2.3, "town": 2.3, "set": 1.75, "hard": 1.75, "help": 1.75, "story": 1.05, "end": 1.05}   # 뒤에 보이는 동네를 얼마나 가까이 볼지

const ANY := "?"
const HAIR := [0.6, 1.2, 2.0, 2.8]      # 고를 수 있는 머리 길이 (tailor.gd의 hair_step)
const GROUPS := ["작은 마을", "도시", "큰 도시"]
const RISKS := [
	"저들이 적고 숨 돌릴 틈이 있다. 대신 주울 것도 금방 바닥난다.",
	"거리마다 저들이 서성인다. 가게도 그만큼 많다.",
	"어디를 봐도 저들이다. 무엇이든 있지만, 가지러 가는 길이 멀다.",
]

signal chosen(job: String, who: String)

static var next := {}             # 새로 시작할 사람 {"job", "name"}. 장면을 다시 불러온 뒤에 써요

var main: Node
var mode := "title"
var heir := false                 # 죽은 뒤 새 생존자를 고르는 중인지 (뒤로 가기와 난이도가 없어요)
var saved := false                # 이어 할 이야기가 있는지
var broken := false               # 저장 파일은 있는데 못 여는지
var who := ""
var job := 0
var era := 1                      # 언제 시작하는지 (Era.LIST의 몇 번째)
var maps := false                 # 모든 도시의 지도를 갖고 시작할지 (시작한 뒤에는 못 바꿔요)
var town := ""                    # 어느 도시에서 눈을 뜰지. "" 조용한 시작 마을, ANY 아무 데나
var lady := randf() < 0.5         # 여자의 몸인지
var cut := 0                      # 머리 모양: HAIR의 몇 번째
var tone := randi() % Tailor.NATURAL.size()
var line := 0                     # 글쇠로 고르고 있는 줄
var lines: Array[String] = []     # 도입 글
var ending := ""                  # 결말의 글이면 누가 며칠을 살아남았는지 (crossing.gd). 글이 끝나면 end 화면으로 가요
var stay := Callable()            # 결말 뒤에도 계속 살기로 했을 때
var _hot: Array[Array] = []       # [Rect2, 눌렀을 때]
var _own: Dictionary = {}         # 정해진 세 가지가 아닌, 내가 맞춰 둔 난이도
var _name_box: LineEdit
var _shade: GradientTexture2D
var _age := 0.0
var _leaving := -1.0              # 0부터 1까지: 화면이 걷히는 중


var _guide: Guide                 # 조작과 요령
var _me: Player                   # 가운데에 서 있는 사람. 게임에는 없는, 옷만 걸친 사람이에요

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([Color(0.03, 0.035, 0.045, 0.94), Color(0.03, 0.035, 0.045, 0.72), Color(0.03, 0.035, 0.045, 0.0)])
	_shade = GradientTexture2D.new()
	_shade.gradient = fade
	_shade.width = 256
	_shade.height = 4
	_name_box = LineEdit.new()
	_name_box.max_length = 12
	_name_box.visible = false
	_name_box.add_theme_font_override("font", font())
	_name_box.add_theme_font_size_override("font_size", 20)
	_name_box.text_changed.connect(func(t: String) -> void: who = t)
	_name_box.text_submitted.connect(func(_t: String) -> void: _name_box.release_focus())
	add_child(_name_box)
	if Difficulty.preset() < 0:
		_own = Difficulty.numbers()
	if who == "":
		who = main.world.random_name()
	cut = 2 if lady else 1
	_me = Player.new()
	_guide = Guide.new()
	add_child(_guide)
	_guide.closed.connect(open.bind("title"))
	main.hud.visible = false
	for n: Node in [main.view, main.cam]:
		n.process_mode = Node.PROCESS_MODE_ALWAYS
	if not mode in ["story", "end"]:
		main.cam.zoom = Vector2.ONE * NEAR[mode]
	open(mode)
	# 동네가 한 번 그려진 다음에 멈춰요.
	await get_tree().process_frame
	await get_tree().process_frame
	if _leaving < 0.0:
		get_tree().paused = true


func _exit_tree() -> void:
	if _me != null:
		_me.free()
		_me = null


## 고른 모습을 그 사람에게
static func face(p: Player, d: Dictionary) -> void:
	if d.has("lady"):
		p.lady = d["lady"]
		p.hair = d["hair"]
		p.hair_own = d["tone"]
		p.hair_dye = 0
		p.beard = 0.0


func looks() -> Dictionary:
	return {"lady": lady, "hair": HAIR[cut], "tone": tone}


func open(to: String) -> void:
	mode = to
	line = 0
	_age = 0.0
	_guide.visible = mode == "help"
	_name_box.visible = mode == "new"
	who = Lang.t(who)
	_name_box.text = who
	_name_box.release_focus()


func _process(delta: float) -> void:
	_age += delta
	var cam: Camera2D = main.cam
	if _leaving >= 0.0:
		_leaving += delta / 0.8
		cam.zoom = cam.zoom.lerp(Vector2.ONE * main.ZOOM, minf(1.0, delta * 7.0))
		cam.offset = cam.offset.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
		modulate.a = clampf(1.0 - _leaving, 0.0, 1.0)
		if _leaving >= 1.0:
			_finish()
			return
	else:
		var z: float = NEAR[mode]
		cam.zoom = cam.zoom.lerp(Vector2.ONE * z, minf(1.0, delta * 4.0))
		# 첫 화면에서는 글씨가 왼쪽에 있으니 사람이 오른쪽에 보이게 하고, 아주 천천히 흔들려요.
		var side := Vector2(-size.x * 0.17 / z, 0.0) if mode in ["title", "set", "hard", "help"] else Vector2.ZERO
		side += Vector2(sin(_age * 0.13) * 26.0, cos(_age * 0.1) * 14.0) / z
		cam.offset = cam.offset.lerp(side, minf(1.0, delta * 3.0))
	main.mood.refresh(cam, main.world.fog, main.cycle.darkness)
	queue_redraw()


## 화면을 걷고 게임으로 들어가요.
func leave() -> void:
	if _leaving < 0.0:
		_leaving = 0.0
		_hot.clear()
		_name_box.visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _finish() -> void:
	main.cam.zoom = Vector2.ONE * main.ZOOM
	main.cam.offset = Vector2.ZERO
	for n: Node in [main.view, main.cam]:
		n.process_mode = Node.PROCESS_MODE_INHERIT
	main.hud.visible = true
	get_tree().paused = false
	get_parent().queue_free()


## 고른 사람으로 시작해요.
func begin() -> void:
	if _leaving >= 0.0:
		return
	var id: String = Jobs.LIST[job]["id"]
	who = who.strip_edges()
	if who == "":
		who = Lang.t(main.world.random_name())
	Sfx.play("levelup")
	if heir:
		chosen.emit(id, who)
		face(main.player, looks())
		leave()
		return
	next = looks()
	next.merge({"job": id, "name": who, "era": Era.LIST[era]["id"], "maps": maps, "town": _towns(-1).pick_random() if town == ANY else town})
	get_tree().paused = false
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- 글쇠와 마우스

func _gui_input(event: InputEvent) -> void:
	accept_event()
	if _leaving >= 0.0 or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	_name_box.release_focus()
	if mode == "story":
		_skip()
		return
	for h: Array in _hot:
		if h[0].has_point(event.position):
			Sfx.play("ui")
			h[1].call()
			return


func _unhandled_key_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if not event.pressed or _leaving >= 0.0:
		return
	press(event.physical_keycode, event.echo)


func press(key: int, echo: bool = false) -> void:
	var enter := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not echo
	var step := int(key in [KEY_DOWN, KEY_S]) - int(key in [KEY_UP, KEY_W])
	var turn := int(key in [KEY_RIGHT, KEY_D]) - int(key in [KEY_LEFT, KEY_A])
	if mode == "story":
		if not echo:
			_skip()
		return
	if mode == "end":
		line = posmod(line + step + turn, 2)
		if enter and _age > 1.0:
			Sfx.play("ui")
			[_live_on, _go_title][line].call()
	elif key == KEY_ESCAPE and mode == "hard":
		open("set")
	elif key == KEY_ESCAPE and mode == "town":
		open("new")
	elif key == KEY_ESCAPE and mode != "title" and not heir:
		open("title")
	elif mode == "title":
		var items := _items()
		line = posmod(line + step, items.size())
		if enter:
			Sfx.play("ui")
			items[line][1].call()
	elif mode == "new":
		job = posmod(job + step, Jobs.LIST.size())
		if turn != 0:
			_body(not lady)
			Sfx.play("ui")
		if enter:
			begin()
	elif mode == "town":
		_walk(turn, step)
		if enter:
			open("new")
	elif mode == "set":
		line = posmod(line + step, _settings().size())
		if turn != 0 or enter:
			_change(line, turn if turn != 0 else 1)
	elif mode == "hard":
		line = posmod(line + step, Choices.LIST.size() + 1)
		if turn != 0 or enter:
			_flip(line)
	if step != 0:
		Sfx.play("ui")


func _skip() -> void:
	# 글이 다 나오기 전에 누르면 다 보여 주고, 다 나온 뒤에 누르면 시작해요.
	var full := lines.size() * 1.7
	if _age < full:
		_age = full
	elif ending != "":
		open("end")
	else:
		leave()


func _live_on() -> void:
	leave()
	stay.call()


func _go_title() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- 그리기

func _draw() -> void:
	_hot.clear()
	match mode:
		"title": _draw_title()
		"new": _draw_new()
		"town": _draw_town()
		"set": _draw_settings()
		"hard": _draw_hard()
		"help": _draw_help()
		"end": _draw_end()
		"story": _draw_story()


func _side() -> void:
	draw_texture_rect(_shade, Rect2(0, 0, minf(size.x, 1250.0), size.y), false)


func _over(r: Rect2) -> bool:
	return _leaving < 0.0 and r.has_point(get_local_mouse_position())


## 누를 수 있는 네모 단추
func _button(r: Rect2, label: String, on: bool, what: Callable, px: int = 17) -> void:
	var over := _over(r)
	box(r, Color(0.85, 0.72, 0.45, 0.24) if on else Color(1, 1, 1, 0.13 if over else 0.05), 5, Color(0.85, 0.75, 0.5, 0.5) if on else LINE)
	text(r.position + Vector2(0, r.size.y * 0.5 + px * 0.36), label, px, INK if on or over else SOFT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hot.append([r, what])


## 폭에 맞춰 줄을 바꿔 쓰고, 다음 글이 올 높이를 돌려줘요.
func _write(at: Vector2, s: String, wide: float, px: int, col: Color) -> float:
	s = Lang.t(s)
	draw_multiline_string(font(), at + Vector2(0, px), s, HORIZONTAL_ALIGNMENT_LEFT, wide, px, -1, col)
	return at.y + font().get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y


func _items() -> Array[Array]:
	var out: Array[Array] = []
	if saved:
		out.append(["이어하기", leave])
	out.append(["새로 시작", open.bind("new")])
	out.append(["설정", open.bind("set")])
	out.append(["조작과 요령", open.bind("help")])
	out.append(["끝내기", func() -> void: get_tree().quit()])
	return out


func _draw_title() -> void:
	_side()
	var y := size.y * 0.5 - 210.0
	text(Vector2(118, y), NAME, 78, Color("efe8d8"))
	y += 74.0
	var items := _items()
	for i in items.size():
		var r := Rect2(100, y, 420, 50)
		if _over(r) and Input.get_last_mouse_velocity() != Vector2.ZERO:
			line = i
		if line == i:
			draw_rect(Rect2(100, y + 12, 3, 26), GOLD)
		text(Vector2(122, y + 34), items[i][0], 25, INK if line == i else SOFT)
		if saved and i == 0:
			text(Vector2(145 + wide(items[i][0], 25), y + 33), main.story_line(), 15, DIM)
		_hot.append([r, items[i][1]])
		y += 54.0
	if broken:
		_write(Vector2(122, y + 24), "저장된 이야기가 있지만 예전 판이거나 망가져서 열 수 없다. 새로 시작하기 전까지는 지우지 않는다.", 420.0, 15, Color("d99a80"))


func _draw_new() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.045, 0.32))
	var top := size.y * 0.5 - 430.0
	var left := Rect2(90, top, 330, 860)
	box(left, UiWindow.GLASS, 8, LINE)
	text(left.position + Vector2(22, 36), "뒤를 이을 사람" if heir else "어떤 사람이었나?", 19, GOLD)
	for i in Jobs.LIST.size():
		var r := Rect2(left.position + Vector2(10, 54 + i * 39.5), Vector2(left.size.x - 20, 37))
		if i == job:
			box(r, Color(0.85, 0.72, 0.45, 0.2), 5)
		elif _over(r):
			box(r, Color(1, 1, 1, 0.07), 5)
		text(r.position + Vector2(14, 25), Jobs.LIST[i]["name"], 17, INK if i == job else SOFT)
		_hot.append([r, func() -> void: job = i])

	_draw_me()
	var j: Dictionary = Jobs.LIST[job]
	var card := Rect2(size.x - 90 - 480, top, 480, 860)
	box(card, UiWindow.GLASS, 8, LINE)
	var x := card.position.x + 26.0
	var wide := card.size.x - 52.0
	var y := _write(Vector2(x, top + 22), j["name"], wide, 28, INK)
	y = _write(Vector2(x, y + 4), j["desc"], wide, 16, SOFT) + 20.0
	for id: String in j["traits"]:
		text(Vector2(x, y + 16), Traits.LIST[id]["name"], 16, GOLD)
		y = _write(Vector2(x, y + 22), Traits.LIST[id]["desc"], wide, 15, SOFT) + 12.0
	y += 8.0
	text(Vector2(x, y + 16), "지닌 것", 16, GOLD)
	_write(Vector2(x, y + 22), Jobs.items_text(j), wide, 15, SOFT)

	y = card.end.y - (190.0 if heir else 566.0)
	draw_line(Vector2(x, y), Vector2(x + wide, y), LINE)
	text(Vector2(x, y + 32), "이름", 16, GOLD)
	_name_box.position = Vector2(x, y + 44)
	_name_box.size = Vector2(wide - 130, 40)
	_button(Rect2(x + wide - 118, y + 44, 118, 40), "다른 이름", false, func() -> void:
		who = Lang.t(main.world.random_name())
		_name_box.text = who, 15)
	if not heir:
		text(Vector2(x, y + 122), "언제", 16, GOLD)
		for i in Era.LIST.size():
			var w := (wide - 16.0) / 3.0
			_button(Rect2(x + i * (w + 8.0), y + 134, w, 38), Era.LIST[i]["name"], era == i, func() -> void: era = i, 15)
		_write(Vector2(x, y + 178), Era.LIST[era]["desc"], wide, 14, SOFT)
		y += 112.0
		text(Vector2(x, y + 122), "바깥세상", 16, GOLD)
		var now := Difficulty.preset()
		var count := Difficulty.PRESETS.size() + int(not _own.is_empty())
		var each := (wide - 8.0 * (count - 1)) / count
		for i in count:
			var own := i == Difficulty.PRESETS.size()
			_button(Rect2(x + i * (each + 8.0), y + 134, each, 38), "내 설정" if own else String(Difficulty.PRESETS[i]["name"]),
				now == (-1 if own else i), Difficulty.use.bind(_own if own else Difficulty.PRESETS[i]), 15)
		_write(Vector2(x, y + 180), "전에 맞춰 둔 난이도 그대로다." if now < 0 else String(Difficulty.PRESETS[now]["desc"]), wide, 14, SOFT)
		y += 116.0
		text(Vector2(x, y + 122), "지도", 16, GOLD)
		for i in 2:
			var w := (wide - 8.0 - 60.0) / 2.0
			_button(Rect2(x + 60.0 + i * (w + 8.0), y + 100, w, 34), ["찾아서 채운다", "처음부터 다 보인다"][i], maps == (i == 1), func() -> void: maps = i == 1, 15)
		y += 44.0
		text(Vector2(x, y + 122), "장소", 16, GOLD)
		_button(Rect2(x + 60.0, y + 100, wide - 60.0, 34), {"": "조용한 시작 마을", ANY: "아무 데나"}.get(town, town) + "  ▶", town != "", open.bind("town"), 15)
	var foot := card.end.y - 70.0
	if heir:
		_button(Rect2(x, foot, wide, 48), "시작", true, begin, 19)
	else:
		_button(Rect2(x, foot, 118, 48), "뒤로", false, open.bind("title"), 17)
		_button(Rect2(x + 130, foot, wide - 130, 48), "시작", true, begin, 19)
		if saved or broken:
			text(Vector2(x, foot - 12), "시작하면 저장된 이야기는 지워진다.", 14, Color("d99a80"))


func _body(to: bool) -> void:
	if lady != to:
		lady = to
		cut = 2 if lady else 1


## 가운데에 선 사람과, 그 밑의 몸과 머리 고르기. 고른 직업이 들고 시작하는 것을 걸치고 있어요
func _draw_me() -> void:
	var mid := (420.0 + size.x - 570.0) * 0.5
	var room := size.x - 990.0
	var foot := Vector2(mid, size.y * 0.5 + 300.0)
	if room < 330.0:
		return
	_me.lady = lady
	_me.hair = HAIR[cut]
	_me.hair_own = tone
	_me.worn = {}
	_me.equipped = "fists"
	for id: String in Gear.START_CLOTHES + Array(Jobs.LIST[job]["items"].keys()).filter(func(i: String) -> bool: return i.begins_with("a:")).map(func(i: String) -> String: return i.substr(2)):
		_me.worn[Gear.ARMORS[id]["slot"]] = id
	for item: String in Jobs.LIST[job]["items"]:
		if item.begins_with("w:") and _me.equipped == "fists":
			_me.equipped = item.substr(2)
	var k := minf(0.80, room / 480.0)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.16))
	for i in 7:
		draw_circle(Vector2.ZERO, (215.0 - i * 20.0) * k, Color(0, 0, 0, 0.075))
	draw_set_transform(Vector2.ZERO)
	Figure.person(self, _me, foot, k * (1.0 + 0.0022 * sin(_age * 1.7)))      # 숨을 쉬어요

	var y := foot.y + 42.0
	for i in 2:
		_button(Rect2(mid - 164.0 + i * 168.0, y, 160, 38), ["남자", "여자"][i], lady == (i == 1), _body.bind(i == 1), 16)
	y += 48.0
	var x := mid - (HAIR.size() * 54.0 + 18.0 + Tailor.NATURAL.size() * 34.0) * 0.5
	for i in HAIR.size():
		var r := Rect2(x + i * 54.0, y, 48, 48)
		_button(r, "", cut == i, func() -> void: cut = i)
		_mop(r.get_center(), i)
	x += HAIR.size() * 54.0 + 18.0
	for i in Tailor.NATURAL.size():
		var r := Rect2(x + i * 34.0, y + 8.0, 32, 32)
		draw_circle(r.get_center(), 13.0, Tailor.NATURAL[i].lightened(0.12), true, -1.0, true)
		draw_arc(r.get_center(), 14.5, 0.0, TAU, 28, INK if tone == i else Color(1, 1, 1, 0.45 if _over(r) else 0.16), 2.0 if tone == i else 1.2, true)
		_hot.append([r, func() -> void: tone = i])


## 머리 모양 단추의 작은 옆얼굴 없는 두상: 길이만 달라요
func _mop(at: Vector2, i: int) -> void:
	var col := Tailor.NATURAL[tone].lightened(0.30)
	var long: float = [0.0, 0.0, 9.0, 18.0][i]
	at.y -= [0.0, 0.0, 3.0, 6.0][i]
	if long > 0.0:
		var wide := 12.5 if i == 2 else 13.5
		draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -3), at + Vector2(12, -3), at + Vector2(wide, long + 3.0), at + Vector2(wide - 3.0, long + 6.0), at + Vector2(3.0 - wide, long + 6.0), at + Vector2(-wide, long + 3.0)]), col)
	draw_circle(at + Vector2(0, -3), 12.0 if i > 0 else 11.0, col, true, -1.0, true)
	if i == 1:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-11, -8), at + Vector2(-5, -17), at + Vector2(9, -15), at + Vector2(12, -5)]), col)
	draw_set_transform(at + Vector2(0, 3), 0.0, Vector2(0.80, 1.0))
	draw_circle(Vector2.ZERO, 10.5, Color("d9ad90"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## 이 크기의 도시 이름들. rank -1이면 전부
func _towns(rank: int) -> Array[String]:
	var out: Array[String] = []
	if main.world.plan != null:
		for t: Dictionary in main.world.plan.towns:
			if rank < 0 or mini(int(t["rank"]), 2) == rank:
				out.append(t["name"])
	return out


## 고르는 차례대로: 줄마다 [이름들]. 글쇠로 오갈 때와 그릴 때 같이 써요
func _rows() -> Array[Array]:
	var out: Array[Array] = [["", ANY]]
	var per := _per_row()
	for rank in [2, 1, 0]:
		var names := _towns(rank)
		for i in range(0, names.size(), per):
			out.append(names.slice(i, i + per))
	return out


func _per_row() -> int:
	return clampi(floori((size.x - 236.0) / 168.0), 4, 10)


func _walk(turn: int, step: int) -> void:
	var rows := _rows()
	var r := 0
	var c := 0
	for i in rows.size():
		if rows[i].has(town):
			r = i
			c = rows[i].find(town)
	if step != 0:
		r = posmod(r + step, rows.size())
		c = mini(c, rows[r].size() - 1)
	elif turn != 0:
		c = posmod(c + turn, rows[r].size())
		Sfx.play("ui")
	town = rows[r][c]


## 어느 도시에서 시작할지. 어느 집인지는 고르지 않아요: 그 도시의 아무 주거 건물에서 눈을 떠요
func _draw_town() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.045, 0.84))
	var rows := _rows()
	var y := maxf(56.0, size.y * 0.5 - (rows.size() * 44.0 + 420.0) * 0.5)
	text(Vector2(118, y + 20), "어디에서 눈을 뜰까?", 34, Color("efe8d8"))
	text(Vector2(120, y + 52), "고른 도시의 어느 집에서 시작한다. 어느 집인지는 눈을 떠 봐야 안다.", 16, SOFT)
	y += 76.0
	var each := (size.x - 236.0 + 8.0) / _per_row()
	var over := town
	var last := -2
	for row: Array in rows:
		var rank := -1
		for t: Dictionary in main.world.plan.towns if main.world.plan != null else []:
			if t["name"] == row[0]:
				rank = mini(int(t["rank"]), 2)
		if rank != last and rank >= 0:
			y += 34.0
			text(Vector2(118, y - 8), GROUPS[rank], 16, GOLD)
		last = rank
		for i in row.size():
			var name: String = row[i]
			var wide := 200.0 if rank < 0 else each - 8.0
			var r := Rect2(118 + i * (208.0 if rank < 0 else each), y, wide, 36)
			if _over(r):
				over = name
			_button(r, {"": "조용한 시작 마을", ANY: "아무 데나"}.get(name, name), town == name, func() -> void: town = name, 16)
		y += 44.0
	y += 16.0
	draw_line(Vector2(118, y), Vector2(size.x - 118, y), LINE)
	var told := _about(over)
	text(Vector2(118, y + 36), told[0], 22, INK)
	for i in range(1, told.size()):
		text(Vector2(118, y + 38 + i * 26.0), told[i], 16, SOFT)
	_button(Rect2(size.x - 118 - 220, y + 22, 220, 48), "여기로 정한다", true, open.bind("new"), 18)


## 그 도시를 두고 떠도는 말 몇 줄
func _about(name: String) -> Array[String]:
	if name == "":
		return ["조용한 시작 마을", "큰 도시에서 가장 먼 동네다. 가까이에 생존자 거점이 있어서 처음 살아남기에 좋다."]
	if name == ANY:
		return ["아무 데나", "눈을 떠 봐야 안다. 큰 도시 한복판일 수도, 외딴 마을일 수도 있다."]
	var rank := 0
	for t: Dictionary in main.world.plan.towns:
		if t["name"] == name:
			rank = mini(int(t["rank"]), 2)
	var out: Array[String] = ["%s  ·  %s" % [name, GROUPS[rank]]]
	var line: String = Villages.LIST[name]["line"] if Villages.LIST.has(name) else Themes.LINES.get(Themes.TOWN.get(name, ""), "")
	var see := "애쉬포드의 " + Park.NAME if name == "애쉬포드" else String(Icons.LIST[name][0]) if Icons.LIST.has(name) else ""
	if see != "":
		line += ("" if line == "" else ". ") + "명소는 " + see
	if line != "":
		out.append(line + ".")
	var had: Array[String] = []
	var due := Amenity.due(name)
	for kind: String in due:
		if kind != "icon":
			had.append(Amenity.KIND[kind][0])
	if not had.is_empty():
		out.append("있는 곳: " + ", ".join(had))
	out.append(RISKS[rank])
	return out


func _settings() -> Array[Array]:
	return [
		["소리 크기", "%d%%" % Difficulty.volume],
		["배경음악", "%d%%" % Difficulty.bgm],
		["전체 화면", "켬" if Difficulty.fullscreen else "끔"],
		["보조창 크기", "%d%%" % Difficulty.ui_pct],
		["수첩에 할 만한 일 적기", "켬" if Difficulty.show_goals else "끔"],
		["화면 아래에 조작 힌트", "켬" if Difficulty.show_hints else "끔"],
		["어려운 선택", Difficulty.choices_text()],
		["언어 (Language)", Lang.LIST[int(Lang.id == "en")][1]],
	]


func _change(i: int, by: int) -> void:
	match i:
		0: Difficulty.volume = clampi(Difficulty.volume + by * 10, 0, 100)
		1: Difficulty.bgm = clampi(Difficulty.bgm + by * 10, 0, 100)
		2: Difficulty.fullscreen = not Difficulty.fullscreen
		3: Difficulty.ui_pct = clampi(Difficulty.ui_pct + by * 10, 80, 160)
		4: Difficulty.show_goals = not Difficulty.show_goals
		5: Difficulty.show_hints = not Difficulty.show_hints
		6:
			Sfx.play("ui")
			open("hard")
			return
		7:
			Difficulty.next_lang()
			main.speak()
	Difficulty.save_settings()
	PauseMenu.apply()
	Sfx.play("ui")


func _draw_settings() -> void:
	_side()
	var y := size.y * 0.5 - 210.0
	text(Vector2(118, y), "설정", 40, Color("efe8d8"))
	y += 60.0
	var rows := _settings()
	for i in rows.size():
		if _over(Rect2(100, y, 620, 48)) and Input.get_last_mouse_velocity() != Vector2.ZERO:
			line = i
		if line == i:
			draw_rect(Rect2(100, y + 11, 3, 26), GOLD)
		text(Vector2(122, y + 32), rows[i][0], 20, INK if line == i else SOFT)
		_button(Rect2(470, y + 5, 44, 38), "◀", false, _change.bind(i, -1), 14)
		text(Vector2(514, y + 32), rows[i][1], 19, INK, HORIZONTAL_ALIGNMENT_CENTER, 110)
		_button(Rect2(624, y + 5, 44, 38), "▶", false, _change.bind(i, 1), 14)
		y += 54.0
	_button(Rect2(122, y + 24, 130, 44), "뒤로", false, open.bind("title"))


func _flip(i: int) -> void:
	Difficulty.flip_choice("" if i == 0 else Choices.LIST[i - 1][0])
	Sfx.play("ui")


## 마주치기 싫은 일은 하나씩 꺼 둘 수 있어요
func _draw_hard() -> void:
	_side()
	var y := size.y * 0.5 - 340.0
	text(Vector2(118, y), "어려운 선택", 40, Color("efe8d8"))
	text(Vector2(120, y + 34.0), "어느 쪽을 골라도 마음에 남는 일들이다. 며칠 뒤에 결과를 보게 된다.", 16, SOFT)
	y += 60.0
	var side := 0.0                     # 이름이 긴 언어에서는 설명을 그만큼 밀어요
	for c: Array in Choices.LIST:
		side = maxf(side, wide(c[1], 19) - 164.0)
	for i in Choices.LIST.size() + 1:
		var row: Array = ["", "전부", ""] if i == 0 else Choices.LIST[i - 1]
		var on := Difficulty.hard if i == 0 else Choices.allowed(row[0])
		if _over(Rect2(100, y, 620 + side, 44)) and Input.get_last_mouse_velocity() != Vector2.ZERO:
			line = i
		if line == i:
			draw_rect(Rect2(100, y + 9, 3, 26), GOLD)
		text(Vector2(122, y + 29), row[1], 19, INK if line == i else SOFT)
		text(Vector2(300 + side, y + 29), row[2], 15, SOFT)
		_button(Rect2(600 + side, y + 3, 72, 36), "켬" if on else "끔", on, _flip.bind(i), 16)
		y += 50.0 if i == 0 else 46.0
	_button(Rect2(122, y + 18, 130, 44), "뒤로", false, open.bind("set"))


## 조작과 요령: 게임 안에서 F1로 여는 것과 같은 창
func _draw_help() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.045, 0.6))


func _draw_story() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0c0f"))
	var y := size.y * 0.5 - lines.size() * 24.0
	for i in lines.size():
		var a := clampf((_age - 0.4 - i * 1.7) / 1.1, 0.0, 1.0)
		text(Vector2(0, y + i * 52.0), lines[i], 23, Color(0.9, 0.88, 0.82, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if _age > lines.size() * 1.7:
		text(Vector2(0, y + lines.size() * 52.0 + 30.0), "▼", 15, Color(0.9, 0.88, 0.82, 0.3 + 0.2 * sin(_age * 2.5)), HORIZONTAL_ALIGNMENT_CENTER, size.x)


## 결말: 동트는 강과 다리, 그 위로 지나가는 첫차
func _draw_end() -> void:
	var a := clampf(_age / 2.2, 0.0, 1.0)
	var far := size.y * 0.62
	for e: Array in [[0.0, 0.3, "141a2b", "1d2136"], [0.3, 0.72, "1d2136", "74505a"], [0.72, 1.0, "74505a", "f0a860"]]:
		draw_polygon(PackedVector2Array([Vector2(0, far * e[0]), Vector2(size.x, far * e[0]), Vector2(size.x, far * e[1]), Vector2(0, far * e[1])]), PackedColorArray([Color(e[2]), Color(e[2]), Color(e[3]), Color(e[3])]))
	var sun := Vector2(size.x * 0.5, far + 14.0 - 30.0 * minf(1.0, _age / 9.0))
	for i in 40:
		draw_circle(sun, 48.0 + i * 8.0, Color(1.0, 0.78, 0.45, 0.016))
	draw_circle(sun, 46.0, Color("ffe2a8"))
	draw_rect(Rect2(0, far, size.x, size.y - far), Color("1b2230"))
	for i in 34:                                      # 물에 비친 해
		var y := far + 4.0 + i * i * 0.22
		var w := 34.0 + i * 5.0 + 14.0 * sin(_age * 1.3 + i * 1.9)
		draw_rect(Rect2(sun.x - w * 0.5 + 8.0 * sin(_age * 0.7 + i), y, w, 1.6 + i * 0.05), Color(1.0, 0.74, 0.42, 0.5 - i * 0.013))
	var deck := far - 34.0
	var dark := Color("12141d")
	draw_rect(Rect2(0, deck, size.x, 8.0), dark)
	for k: float in [0.22, 0.78]:
		var x := size.x * k
		draw_rect(Rect2(x - 7, deck - 150.0, 14, 200.0), dark)
		for i in range(1, 12):
			for way: float in [-1.0, 1.0]:
				draw_line(Vector2(x, deck - 146.0 + i * 3.0), Vector2(x + way * i * size.x * 0.0235, deck), Color(dark, 0.9), 1.6)
	var head := fposmod(_age * 62.0, size.x + 900.0) - 60.0      # 첫차
	for i in 6:
		var x := head - i * 74.0
		draw_rect(Rect2(x - 70.0, deck - 21.0, 70.0, 21.0), Color("1d2130"))
		for w in 5:
			draw_rect(Rect2(x - 64.0 + w * 13.0, deck - 16.0, 8.0, 7.0), Color("ffdf9c"))
	draw_circle(Vector2(head + 1.0, deck - 8.0), 3.0, Color("fff4d0"))
	draw_circle(Vector2(head + 5.0, deck - 8.0), 12.0, Color(1.0, 0.93, 0.7, 0.2))
	text(Vector2(0, size.y * 0.2), "첫차", 54, Color(0.98, 0.93, 0.82, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	text(Vector2(0, size.y * 0.2 + 42.0), ending, 18, Color(0.95, 0.88, 0.78, a * 0.85), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if _age > 1.0:
		_button(Rect2(size.x * 0.5 - 226, size.y * 0.84, 216, 46), "계속 살아간다", line == 0, _live_on)
		_button(Rect2(size.x * 0.5 + 10, size.y * 0.84, 216, 46), "처음 화면으로", line == 1, _go_title)
