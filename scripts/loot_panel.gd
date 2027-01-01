class_name LootPanel
extends UiWindow
## 둘레 뒤지기 창 (F를 짧게). 왼쪽은 손 닿는 통들, 오른쪽은 고른 통 안의 물건들. 칸을 누르면 꺼내고, 아래 단추로 다 챙겨요.
## 고른 통은 세상에서도 주황빛으로 빛나요 (iso_view.gd). 규칙은 rummage.gd.

const CELL := 50.0
const COLS := 5
const ROWS := 4
const TABS := Rect2(8, 38, 58, 246)
const GRID := Rect2(76, 60, CELL * COLS, CELL * ROWS)

var spots: Array = []
var at := {}                      # 고른 통
var _chosen := false              # 손으로 골랐는지 (아니면 가까운 것을 따라가요)
var _buttons: Array = []          # [Rect2, Callable]
var _tip := ""


func _ready() -> void:
	id = "loot"
	title = "뒤지기"
	home = Vector2(-60, 130)
	size = Vector2(76 + CELL * COLS + 12, 312)
	visible = false


func open() -> void:
	_chosen = false
	at = {}
	refresh()


func refresh() -> void:
	spots = Rummage.spots(player)
	var still := spots.filter(func(s: Dictionary) -> bool: return Rummage.same(s, at))
	if not still.is_empty() and (_chosen or not Rummage.empty(still[0])):
		at = still[0]
	else:
		_chosen = false
		at = {} if spots.is_empty() else spots[0]
	player.digging = at if not at.is_empty() and not Rummage.known(at) else {}
	player.lit = at


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	if not visible:
		if not player.lit.is_empty():
			player.digging = {}
			player.lit = {}
		return
	refresh()


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			b[1].call()
			return


func pick(s: Dictionary) -> void:
	Sfx.play("ui")
	at = s
	_chosen = true
	var to := Rummage.spot(player, s) - player.position
	if to.length() > 8.0:
		player.look = Vector2(to.x - to.y, to.x + to.y).normalized()


func all() -> void:
	if not at.is_empty() and Rummage.known(at):
		Rummage.take(player, at)


func _draw() -> void:
	_buttons.clear()
	title = "뒤지기" if at.is_empty() else Rummage.name_of(at)
	frame()
	var mouse := get_local_mouse_position()
	_tip = ""
	box(TABS, Color(0, 0, 0, 0.25), 5)
	for i in mini(spots.size(), 5):
		var s: Dictionary = spots[i]
		var r := Rect2(TABS.position + Vector2(4, 4 + i * 48.0), Vector2(50, 45))
		var on := Rummage.same(s, at)
		box(r, Color("6a4a22") if on else Color(1, 1, 1, 0.14 if r.has_point(mouse) else 0.06), 4, Color("f0a040") if on else LINE)
		_thing(s, r.grow(-4), 0.4 if Rummage.empty(s) else 1.0)
		if not Rummage.known(s):
			draw_circle(r.position + Vector2(r.size.x - 7, 7), 3.0, Color("ffe08a"))
		if r.has_point(mouse):
			_tip = Rummage.name_of(s)
		_buttons.append([r, pick.bind(s)])
	for y in ROWS:
		for x in COLS:
			box(Rect2(GRID.position + Vector2(x, y) * CELL + Vector2.ONE, Vector2.ONE * (CELL - 2)), Color(1, 1, 1, 0.05), 3)
	if at.is_empty():
		text(GRID.position + Vector2(0, GRID.size.y * 0.5), "손 닿는 데에 아무것도 없다", 15, DIM, HORIZONTAL_ALIGNMENT_CENTER, GRID.size.x)
		return
	var list := Rummage.things(at)
	var known := Rummage.known(at)
	var shown := list.size() if known else int(player.search_progress * (list.size() + 1))
	if known and list.is_empty():
		text(GRID.position + Vector2(0, GRID.size.y * 0.5), "비어 있다", 15, DIM, HORIZONTAL_ALIGNMENT_CENTER, GRID.size.x)
	for i in mini(shown, COLS * ROWS):
		var r := Rect2(GRID.position + Vector2(i % COLS, i / COLS) * CELL + Vector2.ONE, Vector2.ONE * (CELL - 2))
		var over := r.has_point(mouse)
		box(r, Color("4a5058") if over else Color("343a41"), 4, Color("f0e0a8") if over else Color(1, 1, 1, 0.2))
		Figure.icon(self, list[i][0], r.grow(-3))
		if list[i][1] > 1:
			var foot := Vector2(r.position.x, r.end.y - 3).round()
			draw_string_outline(font(), foot, str(list[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 14, 5, Color(0, 0, 0, 0.85))
			draw_string(font(), foot, str(list[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 14, Color("fff4cc"))
		if over:
			_tip = Gear.label(list[i][0])
		if known:
			_buttons.append([r, Rummage.take.bind(player, at, list[i][0])])
	if not known:
		# 들여다보는 동안 돋보기가 칸 위를 훑어요
		var t := Time.get_ticks_msec() / 1000.0
		var c := GRID.get_center() + Vector2(cos(t * 2.1) * 70.0, sin(t * 3.3) * 44.0)
		draw_arc(c, 13.0, 0.0, TAU, 24, INK, 3.0, true)
		draw_line(c + Vector2(9, 9), c + Vector2(20, 20), INK, 4.0, true)
	text(Vector2(GRID.position.x, 52), _tip, 15, Color("ecd9a8"), HORIZONTAL_ALIGNMENT_LEFT, GRID.size.x)
	if known and not list.is_empty():
		var r := Rect2(GRID.position.x, GRID.end.y + 8, GRID.size.x, 32)
		box(r, Color("5a6a4a") if r.has_point(mouse) else Color("454f3c"), 4, LINE)
		text(r.position + Vector2(0, 21), "다 챙기기", 15, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_buttons.append([r, all])


## 통의 그림: 가구는 세상에 놓인 그대로 작게
func _thing(s: Dictionary, r: Rect2, alpha: float) -> void:
	var v := player.get_tree().get_first_node_in_group("fx_view")
	var pic := ""
	if s["kind"] == "furn" and v != null and Art.ready():
		pic = Wares.art(player.world, s["cell"], s["box"], int(s["box"]["rot"])) if not Plants.is_machine(s["type"]) else ""
	if pic == "" or not Art.has(pic):
		Figure.icon(self, {"crate": "o_crate", "body": "o_body"}.get(s["type"], "o_pile"), r)
		return
	var e: Array = Art.at(pic)
	var sheet := Art.sheet_of(e)
	var full: Vector2 = sheet[0].get_size()
	var k := minf(r.size.x / e[2].x, r.size.y / e[2].y)
	draw_texture_rect_region(sheet[0], Rect2(r.get_center() - e[2] * k * 0.5, e[2] * k), Rect2((e[0] - Vector2(sheet[1], 0)) * full, e[1] * full), Color(1, 1, 1, alpha))
