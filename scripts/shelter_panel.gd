class_name ShelterPanel
extends UiWindow
## 쉘터 창. 쉘터 게시판(fixture.gd의 "board") 앞에서 열어요.
## 왼쪽은 전문가 열 사람의 그림 칸: 곁에 있으면 제 모습, 아직 못 찾았으면 그림자, 잃었으면 지워진 모습.
## 아래는 쉘터가 얼마나 버티는지를 칸 세 개짜리 막대로, 오른쪽은 고른 사람이 하는 일과 어디 있는지.

const TILE := Vector2(86, 112)
const GRID := Vector2(14, 42)
const INFO := Rect2(474, 42, 252, 404)
const STATE := {"home": "쉘터에 있다", "mate": "함께 있다", "out": "찾아야 한다", "gone": "떠났다", "dead": "죽었다"}
const TONE := {"home": Color("a8c878"), "mate": Color("d8c070"), "out": Color(1, 1, 1, 0.6), "gone": Color(1, 1, 1, 0.45), "dead": Color("f0705a")}

var experts: Experts
var cell := Vector2i(-1, -1)
var pick := "hunter"
var _buttons: Array = []
var _bars: Array = []
var _bars_at := 0.0


func _ready() -> void:
	id = "shelter"
	title = "쉘터"
	home = Vector2(24, 84)
	size = Vector2(740, 462)
	visible = false
	closed.connect(func() -> void: visible = false)


func open(at: Vector2i) -> void:
	cell = at
	visible = true
	_bars_at = 0.0
	if not experts.opened and not experts.state.is_empty():
		# 처음 여는 날에는 벌써 붙어 있던 쪽지 두 장
		experts.opened = true
		var here := experts.world.sector_key(at)
		var near: Array = Experts.ORDER.filter(func(k: String) -> bool: return experts.state[k]["is"] == "out" and not experts.state[k]["heard"] and Vector2i(experts.state[k]["key"]).x >= 0)
		near.sort_custom(func(a: String, b: String) -> bool: return Vector2(Vector2i(experts.state[a]["key"]) - here).length() < Vector2(Vector2i(experts.state[b]["key"]) - here).length())
		for k: String in near.slice(0, 2):
			experts.hear(k)
		if not near.is_empty():
			pick = near[0]


func _process(delta: float) -> void:
	if visible and (player.dead or player.vehicle != null or player.position.distance_to(player.world.center_of(cell)) > 130.0):
		visible = false
	super(delta)


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			Sfx.play("ui")
			b[1].call()
			return


# ---------------------------------------------------------------- 그림

## 사람 하나를 창 안에. shade = 그림자로만
static func person(ci: CanvasItem, who: String, foot: Vector2, k: float, shade := Color.WHITE, flat := false) -> void:
	if not Art.ready():
		return
	var look := Bonds.looks(who)
	var held := Experts.held(who)
	var body: Array = [look["body"], look["mop"]]
	if look.has("hat"):
		body.append(look["brim"])
	body.append_array(held)
	var tint := Art.tints(look["coat"], look["skin"], look["pants"], Color("33302e"), look["hair"], Color("5a5a4a"), look.get("hat", Color("6b6b66")))
	var f := Art.frame(look["body"], Vector2(0.45, 1.0), 0.0, false, false, "long" if Experts.long(who) else ("one" if not held.is_empty() else ""), 0.0, 0.0)
	for one: String in body:
		for lay: Array in Art.layers(one, f[0], f[1]):
			var e: Array = lay[1]
			var sheet := Art.sheet_of(e)
			var full: Vector2 = sheet[0].get_size()
			var col: Color = shade if flat else tint[lay[0]] * shade
			ci.draw_texture_rect_region(sheet[0], Rect2(foot - e[3] * k, e[2] * k), Rect2((e[0] - Vector2(sheet[1], 0)) * full, e[1] * full), col)


func _draw() -> void:
	frame()
	_buttons.clear()
	if experts == null or experts.state.is_empty():
		text(Vector2(20, 70), "아직 붙은 쪽지가 없다", 15, DIM)
		return
	for i in Experts.ORDER.size():
		_card(Experts.ORDER[i], Rect2(GRID + Vector2(i % 5, i / 5) * (TILE + Vector2(5, 6)), TILE))
	_defences(Rect2(14, 288, 450, 160))
	_info()


func _card(k: String, r: Rect2) -> void:
	var s: Dictionary = experts.state[k]
	var hot := r.has_point(get_local_mouse_position())
	box(r, Color("4c5a40") if k == pick else Color(1, 1, 1, 0.11 if hot else 0.05), 5, Color("d8b060") if k == pick else LINE)
	var foot := Vector2(r.get_center().x, r.position.y + 74.0)
	var here: bool = s["is"] in ["home", "mate"]
	person(self, experts.who_is(k), foot, 1.26, Color.WHITE if here else Color(0.03, 0.035, 0.04, 0.85) if s["is"] != "dead" else Color(0.45, 0.12, 0.1, 0.5), not here)
	Figure.icon(self, Experts.JOBS[k]["icon"], Rect2(r.position + Vector2(r.size.x - 29, 4), Vector2(25, 21)))
	if s["is"] == "out":
		var spot := r.position + Vector2(15, 17)
		if s["heard"]:
			draw_circle(spot, 6.0, Color("d8c070"))
			draw_colored_polygon(PackedVector2Array([spot + Vector2(-5, 3), spot + Vector2(5, 3), spot + Vector2(0, 13)]), Color("d8c070"))
			draw_circle(spot, 2.4, GLASS)
		else:
			text(spot + Vector2(-5, 6), "?", 18, Color(1, 1, 1, 0.55))
	elif s["is"] == "dead":
		for way: float in [-1.0, 1.0]:
			draw_line(r.position + Vector2(9, 17 - 6 * way), r.position + Vector2(21, 17 + 6 * way), Color("f0705a"), 2.5, true)
	if experts.seek == k:
		box(Rect2(r.position + Vector2(5, 60), Vector2(18, 20)), Color("efe6c8"), 1)
		for y in 3:
			draw_line(r.position + Vector2(8, 65 + y * 5), r.position + Vector2(20, 65 + y * 5), Color("6a6250"), 1.0)
	text(r.position + Vector2(2, 90), Experts.JOBS[k]["name"], 14, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)
	text(r.position + Vector2(2, 106), STATE[s["is"]], 12, TONE[s["is"]], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)
	_buttons.append([r, func() -> void: pick = k])


## 쉘터가 얼마나 버티는지: 그림 하나에 칸 셋
func _defences(r: Rect2) -> void:
	_bars_at -= get_process_delta_time()
	if _bars_at <= 0.0:
		_bars_at = 1.0
		_bars = experts.defences(cell)
	text(r.position + Vector2(2, 16), "쉘터의 버티는 힘", 15, Color("d8c9a4"))
	for i in _bars.size():
		var b: Array = _bars[i]
		var at := r.position + Vector2(i % 3 * 151.0, 26.0 + i / 3 * 66.0)
		box(Rect2(at, Vector2(147, 60)), Color(1, 1, 1, 0.05), 5, LINE)
		Figure.icon(self, b[0], Rect2(at + Vector2(6, 9), Vector2(44, 40)))
		text(at + Vector2(56, 24), b[1], 14, INK, HORIZONTAL_ALIGNMENT_LEFT, 88)
		for n in 3:
			var on: bool = n < int(b[2])
			box(Rect2(at + Vector2(56 + n * 28, 34), Vector2(25, 12)), ([Color("d8604a"), Color("d8b060"), Color("94b868")][int(b[2]) - 1]) if on else Color(1, 1, 1, 0.1), 3)


func _info() -> void:
	var at := INFO.position
	var s: Dictionary = experts.state[pick]
	var j: Dictionary = Experts.JOBS[pick]
	var here: bool = s["is"] in ["home", "mate"]
	box(Rect2(at, Vector2(INFO.size.x, 132)), Color(1, 1, 1, 0.05), 5, LINE)
	person(self, experts.who_is(pick), at + Vector2(66, 122), 2.2, Color.WHITE if here else Color(0.03, 0.035, 0.04, 0.85), not here)
	Figure.icon(self, j["icon"], Rect2(at + Vector2(134, 14), Vector2(104, 70)))
	text(at + Vector2(128, 104), j["name"], 17, Color("f0dfb4"), HORIZONTAL_ALIGNMENT_CENTER, 118)
	text(at + Vector2(128, 123), experts.who_is(pick) if here or s["met"] else STATE[s["is"]], 14, TONE[s["is"]], HORIZONTAL_ALIGNMENT_CENTER, 118)
	var y := para(at + Vector2(2, 154), j["does"], INFO.size.x - 6) + 6.0
	match String(s["is"]):
		"out":
			if s["heard"]:
				y = para(Vector2(at.x + 2, y), experts.rumour(pick), INFO.size.x - 6, Color("d8c070")) + 4.0
				if not s["paid"]:
					for item: String in j["need"]:
						Figure.icon(self, item, Rect2(at.x + 2, y - 8, 30, 24))
						text(Vector2(at.x + 38, y + 10), Gear.label(item), 14, INK, HORIZONTAL_ALIGNMENT_LEFT, 130)
						var have := player.get_item(item)
						text(Vector2(at.x + 150, y + 10), "%d / %d" % [have, j["need"][item]], 14, Color("a8c878") if have >= int(j["need"][item]) else Color("f0705a"), HORIZONTAL_ALIGNMENT_RIGHT, 92)
						y += 27.0
					if j.has("bare"):
						Figure.icon(self, "w:woodspear", Rect2(at.x + 2, y - 8, 30, 24))
						text(Vector2(at.x + 38, y + 10), "맨손 싸움", 14)
			else:
				var r := Rect2(at.x, y, INFO.size.x, 32)
				var on: bool = experts.seek == pick
				box(r, Color("5a6a4a") if on else Color(1, 1, 1, 0.13 if r.has_point(get_local_mouse_position()) else 0.06), 4, LINE)
				text(r.position + Vector2(0, 21), "찾는 쪽지가 붙어 있다" if on else "찾는다고 쪽지를 붙인다", 14, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
				_buttons.append([r, func() -> void: experts.seek = "" if on else pick])
				y += 44.0
				para(Vector2(at.x + 2, y + 10), "며칠 안에 누가 소식을 적어 놓는다", INFO.size.x - 6)
		"dead", "gone":
			para(Vector2(at.x + 2, y), "며칠 지나면 같은 일을 하는 사람이 어딘가에 나타난다. 또 찾아가야 한다" if s["is"] == "dead" else "다른 데로 떠났다. 다시 찾아가면 만날 수 있다", INFO.size.x - 6)
		"home":
			if not s["goods"].is_empty():
				text(Vector2(at.x + 2, y + 6), "만들어 둔 것", 14, DIM)
				var x := at.x + 2.0
				for item: String in s["goods"]:
					Figure.icon(self, item, Rect2(x, y + 14, 40, 32))
					text(Vector2(x, y + 60), str(s["goods"][item]), 14, INK, HORIZONTAL_ALIGNMENT_CENTER, 40)
					x += 48.0
	if not experts.news.is_empty():
		text(Vector2(at.x + 2, INFO.end.y - 62), "새 소식", 14, Color("d8c9a4"))
		para(Vector2(at.x + 2, INFO.end.y - 42), experts.news[0], INFO.size.x - 6)
