class_name SkillPanel
extends UiWindow
## 기술 창 (Tab). 왼쪽에는 모든 갈래의 레벨을 네모 칸으로, 오른쪽에는 고른 갈래의 기술을 그림으로 보여 줘요.
## 기술은 가운데 줄기에서 뻗어 나오다가 레벨 5에서 두 길로 갈라져요. 도검과 도끼는 두 길이 한 손과 두 손이고, 길마다 줄이 둘씩이에요. 규칙은 skills.gd와 player.gd의 why_not_learn에 있어요.
## 그림에 마우스를 올리면 아래쪽에 설명이 나오고, 눌러서 고른 다음 배우기를 누르거나 두 번 눌러서 배워요.

const HUE := {
	"freerun": Color("6fb3cc"), "might": Color("d8705c"), "gun": Color("c3b49a"), "stealth": Color("a08fd0"),
	"engineer": Color("dc9348"), "trade": Color("d9c25c"), "life": Color("8cbf70"),
	"medic": Color("e594b4"), "mind": Color("7f9cec"),
	"blade": Color("a9c4d4"), "spear": Color("7fc4a8"), "blunt": Color("d19a7a"), "axe": Color("c98f4e"),
}
const LEFT := Rect2(12, 42, 252, 606)
const TREE := Rect2(276, 42, 502, 488)
const INFO := Rect2(276, 538, 502, 110)
const PIPS := 12
const ROW := 31.0                 # 왼쪽 갈래 한 줄
const STEP := 54.0                # 기술 한 줄
const COST := Color("e8935a")      # 대가가 있는 기술의 표시
const NODE := 44.0

var tab := 0                      # 보고 있는 갈래
var _pick := -1                   # 고른 기술의 번호
var _hot: Array = []              # [Rect2, 종류, 값]. 종류: tree, path, skill, car, trait, learn
var _t := 0.0


func _ready() -> void:
	id = "skills"
	title = "기술"
	home = Vector2(-84, 116)
	size = Vector2(790, 660)
	visible = false


func tree() -> String:
	return Skills.ORDER[tab]


func turn(step: int) -> void:
	show_tree(posmod(tab + step, Skills.ORDER.size()))


func show_tree(i: int) -> void:
	tab = i
	_pick = -1


func learn(i: int) -> void:
	var name: String = Skills.list(tree())[i]["id"]
	player.message.emit(player.learn_in(tree(), i))
	if player.has_skill(name):
		Sfx.play("levelup")


func _process(delta: float) -> void:
	super(delta)
	_t += delta


func _under(at: Vector2) -> Array:
	for h: Array in _hot:
		if h[0].has_point(at):
			return h
	return []


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var h := _under(event.position)
	if h.is_empty():
		return
	Sfx.play("ui")
	match h[1]:
		"tree":
			show_tree(h[2])
		"skill":
			_pick = h[2]
			if event.double_click and player.why_not_learn(tree(), _pick) == "":
				learn(_pick)
		"learn":
			learn(_pick)


# ---------------------------------------------------------------- 그리기

func _draw() -> void:
	frame()
	_hot.clear()
	_draw_left()
	_draw_tree()
	_draw_info()


func _over(r: Rect2) -> bool:
	return r.has_point(get_local_mouse_position())


## 동그란 바탕에 그림 하나
func _badge(c: Vector2, icon: String, px: float, back: Color, ink: Color) -> void:
	draw_circle(c, px * 0.5, back, true, -1.0, true)
	var s := px * 0.68
	Glyphs.draw(self, icon, Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), ink)


## 네모 칸 여러 개. 다음 칸은 지금까지 쌓인 만큼만 차올라요
func _pips(at: Vector2, n: int, full: int, part: float, px: float, col: Color, gap := 3.0) -> void:
	for i in n:
		var r := Rect2(at + Vector2(i * (px + gap), 0), Vector2(px, px))
		draw_rect(r, Color(1, 1, 1, 0.1))
		if i < full:
			draw_rect(r, col)
		elif i == full and part > 0.0:
			var h := px * part
			draw_rect(Rect2(r.position + Vector2(0, px - h), Vector2(px, h)), Color(col, 0.5))


## 배울 수 있는 기술 포인트의 수
func _count(c: Vector2, n: int, r := 11.0) -> void:
	draw_circle(c, r + 0.8 * sin(_t * 3.0), Color("f0c850"), true, -1.0, true)
	text(c + Vector2(-12, 5), str(n), 14, Color("1b1a17"), HORIZONTAL_ALIGNMENT_CENTER, 24)


func _draw_left() -> void:
	var y := LEFT.position.y
	for i in Skills.ORDER.size():
		var name := Skills.ORDER[i]
		var hue: Color = HUE[name]
		var r := Rect2(LEFT.position.x, y, LEFT.size.x, ROW - 3.0)
		box(r, Color(hue, 0.2) if i == tab else Color(1, 1, 1, 0.09 if _over(r) else 0.04), 6, Color(hue, 0.7) if i == tab else Color(0, 0, 0, 0))
		_badge(r.position + Vector2(22, 14), "tree_" + name, 25.0, Color(hue, 0.9), Color("16181b"))
		text(r.position + Vector2(46, 13), Skills.TREES[name]["name"], 14)
		var level := player.level_of(name)
		if level > PIPS:
			text(r.position + Vector2(46, 13), "%d" % level, 14, hue, HORIZONTAL_ALIGNMENT_RIGHT, 160)
		_pips(r.position + Vector2(46, 17), PIPS, level, player.xp_of(name) / (40.0 + 30.0 * level), 9.0, hue)
		if player.points_of(name) > 0:
			_count(r.position + Vector2(r.size.x - 18, 14), player.points_of(name))
		_hot.append([r, "tree", i])
		y += ROW
	y += 14.0
	text(Vector2(LEFT.position.x + 2, y), "탈것", 14, Color("d8c9a4"))
	for i in Books.ORDER.size():
		var name := Books.ORDER[i]
		var r := Rect2(LEFT.position.x + i * 51.0, y + 6.0, 48, 54)
		var lv: int = player.prof[name]
		box(r, Color(1, 1, 1, 0.09 if _over(r) else 0.04), 5)
		Glyphs.draw(self, "v_" + name, Rect2(r.position + Vector2(8, 4), Vector2(32, 32)), INK if lv > 0 else Color(1, 1, 1, 0.35))
		_pips(r.position + Vector2(7, 39), Books.MAX_LEVEL, lv, 0.0, 9.0, Color("9fc0b0"))
		_hot.append([r, "car", name])
	y += 76.0
	text(Vector2(LEFT.position.x + 2, y), "몸에 붙은 것", 14, Color("d8c9a4"))
	var n := 0
	for one: String in player.traits:
		if not Traits.LIST.has(one):
			continue
		var r := Rect2(LEFT.position.x + n % 7 * 36.4, y + 6.0 + n / 7 * 36.0, 34, 34)
		box(r, Color("5c5136") if _over(r) else Color("443d2b"), 6)
		Glyphs.draw(self, "t_" + one, r.grow(-5.0), Color("ecd9a8"))
		_hot.append([r, "trait", one])
		n += 1
	if n == 0:
		text(Vector2(LEFT.position.x + 2, y + 28.0), "아직 없다", 14, DIM)


## 레벨마다 한 줄. 줄기에 붙은 기술은 좌우로 하나씩, 길의 기술은 양쪽 끝으로 갈라져서 내려가요
func _draw_tree() -> void:
	box(TREE.grow(2), Color(0, 0, 0, 0.25), 6)
	var name := tree()
	if Skills.lanes(name) > 1:
		_draw_lanes(name)
		return
	var hue: Color = HUE[name]
	var level := player.level_of(name)
	var mid := TREE.get_center().x
	var list := Skills.list(name)
	var spots := {}                # 번호 → 그림의 가운데
	var y := TREE.position.y + 36.0
	var trunk := Skills.trunk(name)
	var last := 0.0                # 줄기가 끝나는 곳
	for need in range(1, 6):
		var row: Array = range(trunk.size()).filter(func(i: int) -> bool: return trunk[i]["need"] == need)
		if row.is_empty():
			continue
		for k in row.size():
			spots[row[k]] = Vector2(mid + (0.0 if row.size() == 1 else (-46.0 if k == 0 else 46.0)), y)
		_rung(need, y, level)
		last = y
		y += STEP
	var long: int = Skills.TREES[name]["paths"][0]["skills"].size()
	var fork := last + 36.0
	for k in 2:
		for j in long:
			var at := Vector2(mid + (-60.0 if k == 0 else 60.0), fork + 56.0 + j * STEP)
			spots[trunk.size() + k * long + j] = at
			if k == 0:
				_rung(list[trunk.size() + j]["need"], at.y, level)
	# 줄기와 갈림길
	var off := Color(1, 1, 1, 0.16)
	var from := TREE.position.y + 36.0
	draw_line(Vector2(mid, from), Vector2(mid, fork), off, 3.0, true)
	for i in trunk.size():
		var at: Vector2 = spots[i]
		if absf(at.x - mid) > 1.0:
			draw_line(Vector2(mid, at.y), at, hue if player.has_skill(list[i]["id"]) else off, 3.0, true)
		if player.has_skill(list[i]["id"]):
			draw_line(Vector2(mid, from), Vector2(mid, at.y), hue, 3.0, true)
	for k in 2:
		var path: Dictionary = Skills.TREES[name]["paths"][k]
		var shut := Skills.closed(name, k, player.skills, level)
		var on := Skills.walked(name, k, player.skills) > 0
		var first: Vector2 = spots[trunk.size() + k * long]
		if on:
			draw_line(Vector2(mid, from), Vector2(mid, fork), hue, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(mid, fork), Vector2(first.x, fork + 14.0), first]), hue if on else off, 3.0, true)
		for j in range(1, long):
			var a: Vector2 = spots[trunk.size() + k * long + j - 1]
			var b: Vector2 = spots[trunk.size() + k * long + j]
			draw_line(a, b, hue if player.has_skill(list[trunk.size() + k * long + j]["id"]) else off, 3.0, true)
		# 길의 이름
		var side := -1.0 if k == 0 else 1.0
		var c := Vector2(first.x + side * 26.0, fork + 14.0)
		Glyphs.draw(self, "lock" if shut else "path_%s%d" % [name, k], Rect2(c - Vector2(11, 11), Vector2(22, 22)), Color(1, 1, 1, 0.4) if shut else hue)
		text(c + Vector2(-172.0 if k == 0 else 18.0, 5), path["name"], 14, Color(1, 1, 1, 0.45) if shut else hue.lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT if k == 0 else HORIZONTAL_ALIGNMENT_LEFT, 154)
		_hot.append([Rect2(c.x - 172.0 if k == 0 else c.x - 12.0, c.y - 12.0, 184, 24), "path", k])
	for i: int in spots:
		_node(i, list[i], spots[i], spots[i].x < mid - 1.0, hue)


## 도검과 도끼: 줄기 아래에서 한 손과 두 손으로 갈라지고, 고른 쪽 안에 줄이 둘씩 있어요. 이름은 그림 아래에
func _draw_lanes(name: String) -> void:
	var hue: Color = HUE[name]
	var level := player.level_of(name)
	var mid := TREE.position.x + 264.0
	var list := Skills.list(name)
	var trunk := Skills.trunk(name)
	var off := Color(1, 1, 1, 0.16)
	var top := TREE.position.y + 25.0
	var spots := {}
	for i in trunk.size():
		var row: Array = trunk.filter(func(s: Dictionary) -> bool: return s["need"] == trunk[i]["need"])
		spots[i] = Vector2(mid + (0.0 if row.size() == 1 else (-46.0 if row[0] == trunk[i] else 46.0)), top + (int(trunk[i]["need"]) - 1) * 46.0)
	var fork: float = top + 3 * 46.0 + 26.0
	draw_line(Vector2(mid, top), Vector2(mid, fork), off, 3.0, true)
	for i in trunk.size():
		var have := player.has_skill(list[i]["id"])
		if absf(spots[i].x - mid) > 1.0:
			draw_line(Vector2(mid, spots[i].y), spots[i], hue if have else off, 3.0, true)
		if have:
			draw_line(Vector2(mid, top), Vector2(mid, spots[i].y), hue, 3.0, true)
	for i in trunk.size():
		_rung(trunk[i]["need"], spots[i].y, level)
	var first := fork + 82.0
	for k in 2:
		var path: Dictionary = Skills.TREES[name]["paths"][k]
		var from: int = trunk.size() + k * path["skills"].size()
		var shut := Skills.closed(name, k, player.skills, level)
		var on := Skills.walked(name, k, player.skills) > 0
		var side := Rect2(TREE.position.x + 33.0 + k * 234.0, fork + 4.0, 230, TREE.end.y - fork - 6.0)
		box(side, Color(hue, 0.13) if on else Color(1, 1, 1, 0.02 if shut else 0.05), 8, Color(hue, 0.55) if on else Color(1, 1, 1, 0.1))
		draw_polyline(PackedVector2Array([Vector2(mid, fork - 6.0), Vector2(mid, fork), Vector2(side.get_center().x, fork), Vector2(side.get_center().x, fork + 5.0)]), hue if on else off, 3.0, true)
		if on:
			draw_line(Vector2(mid, top), Vector2(mid, fork), hue, 3.0, true)
		# 고르는 쪽의 이름표
		var tag := Rect2(side.position + Vector2(4, 4), Vector2(side.size.x - 8.0, 26))
		if not on and not shut and _over(tag):
			box(tag, Color(1, 1, 1, 0.07), 5)
		var say: String = Lang.t(path["name"])
		var wide := font().get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var x := tag.get_center().x - (wide + 28.0) * 0.5
		Glyphs.draw(self, "lock" if shut else "path_%s%d" % [name, k], Rect2(x, tag.position.y + 2.0, 22, 22), Color(1, 1, 1, 0.4) if shut else hue)
		text(Vector2(x + 28.0, tag.position.y + 18.0), path["name"], 15, Color(1, 1, 1, 0.45) if shut else hue.lightened(0.25))
		_hot.append([tag, "path", k])
		var long: int = path["skills"].size() / 2
		for u in 2:
			var cx := side.position.x + 58.0 + u * 114.0
			text(Vector2(cx - 57.0, fork + 49.0), path["lanes"][u], 14, Color(1, 1, 1, 0.3) if shut else Color(hue.lightened(0.1), 0.9), HORIZONTAL_ALIGNMENT_CENTER, 114)
			for j in long:
				var i := from + u * long + j
				spots[i] = Vector2(cx, first + j * 58.0)
				if j > 0:
					draw_line(spots[i - 1] + Vector2(0, 37), spots[i], hue if player.has_skill(list[i]["id"]) else off, 3.0, true)
				if k == 0 and u == 0:
					_rung(list[i]["need"], spots[i].y, level)
	for i: int in spots:
		_node(i, list[i], spots[i], spots[i].x < mid - 1.0, hue, i >= trunk.size())


## 그 줄에 필요한 레벨
func _rung(need: int, y: float, level: int) -> void:
	text(Vector2(TREE.position.x + 8, y + 5), str(need), 15, INK if level >= need else Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 22)


## under = 이름을 그림 아래에 (줄이 많아서 옆자리가 없을 때)
func _node(i: int, s: Dictionary, c: Vector2, to_left: bool, hue: Color, under := false) -> void:
	var px := 38.0 if under else (40.0 if Skills.lanes(tree()) > 1 else NODE)
	var r := Rect2(c - Vector2.ONE * px * 0.5, Vector2.ONE * px)
	var have := player.has_skill(s["id"])
	var able := not have and player.why_not_learn(tree(), i) == ""
	var full := Rect2(r.position.x - 150.0 if to_left else r.position.x, r.position.y, px + 150.0, px)
	if under:
		full = Rect2(c.x - 56.0, r.position.y, 112, px + 18.0)
	var over := _over(full)
	var back := Color("22252a")
	var ink := Color(1, 1, 1, 0.34)
	var edge := Color(1, 1, 1, 0.16)
	if have:
		back = hue
		ink = Color("16181b")
		edge = hue.lightened(0.3)
	elif able:
		back = Color("3a3524")
		ink = Color("f6dc8e")
		edge = Color("f0c850").lerp(Color("8a7434"), 0.5 + 0.5 * sin(_t * 3.0))
	var st := StyleBoxFlat.new()
	st.bg_color = back.lightened(0.12) if over else back
	st.set_corner_radius_all(10)
	st.set_border_width_all(2)
	st.border_color = INK if i == _pick else edge
	draw_style_box(st, r)
	Glyphs.draw(self, s["id"], r.grow(-6.0), ink)
	if s.has("but"):                  # 대가가 있는 기술: 모서리의 작은 세모
		var tip := r.position + Vector2(r.size.x - 3.0, 3.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-13, 0), tip + Vector2(0, 13)]), COST if have or able else Color(COST, 0.55))
	if under:
		text(Vector2(c.x - 57.0, r.end.y + 14.0), s["name"], 14, INK if have or able else Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 114)
		_hot.append([full, "skill", i])
		return
	text(Vector2(r.position.x - 156.0 if to_left else r.end.x + 8.0, c.y + 5), s["name"], 14, INK if have or able else Color(1, 1, 1, 0.5),
		HORIZONTAL_ALIGNMENT_RIGHT if to_left else HORIZONTAL_ALIGNMENT_LEFT, 148)
	_hot.append([full, "skill", i])


## 아래쪽 설명: 마우스가 올라간 것, 없으면 고른 기술, 그것도 없으면 이 갈래를 키우는 법
func _draw_info() -> void:
	box(INFO, Color(1, 1, 1, 0.05), 6, LINE)
	var h := _under(get_local_mouse_position())
	var kind: String = h[1] if not h.is_empty() else ""
	var what: Variant = h[2] if not h.is_empty() else null
	if kind == "":
		kind = "skill" if _pick >= 0 else "tree"
		what = _pick if _pick >= 0 else tab
	var icon := ""
	var name := ""
	var line := ""
	var note := ""
	var cost := ""                 # 센 기술의 대가
	var tint: Color = HUE[tree()]
	match kind:
		"tree":
			var t := Skills.ORDER[what]
			tint = HUE[t]
			icon = "tree_" + t
			name = Skills.TREES[t]["name"]
			line = Skills.TREES[t]["how"]
			note = "기술 포인트 %d" % player.points_of(t) if player.points_of(t) > 0 else ""
			if t == "might":
				cost = "지금은 통나무를 %d토막까지 묶어 멘다" % Lumber.most(player)
		"skill":
			var s: Dictionary = Skills.list(tree())[what]
			icon = s["id"]
			name = s["name"]
			line = s["desc"]
			cost = "대신 " + s["but"] if s.has("but") else ""
			note = player.why_not_learn(tree(), what)
			var path := Skills.path_of(tree(), s["id"])
			if note == "" and path >= 0 and Skills.walked(tree(), path, player.skills) == 0 and Skills.walked(tree(), 1 - path, player.skills) == 0:
				note = "이 길에 들어서면 '%s'은 닫힌다" % Skills.TREES[tree()]["paths"][1 - path]["name"]
		"path":
			icon = "path_%s%d" % [tree(), what]
			name = Skills.TREES[tree()]["paths"][what]["name"]
			line = Skills.TREES[tree()]["paths"][what]["note"]
			if Skills.closed(tree(), what, player.skills, player.level_of(tree())):
				note = "들어선 길을 끝내고 레벨 %d가 되면 이 길도 열린다" % Skills.BOTH
			elif Skills.walked(tree(), 0, player.skills) + Skills.walked(tree(), 1, player.skills) == 0:
				note = "두 길 가운데 하나를 고른다"
		"car":
			tint = Color("9fc0b0")
			icon = "v_" + what
			name = Books.SKILLS[what]["name"]
			line = Books.SKILLS[what]["levels"][player.prof[what]]
			note = "교본을 읽어서 올린다 (K)" if player.prof[what] < Books.MAX_LEVEL else ""
		"trait":
			tint = Color("e6c678")
			icon = "t_" + what
			name = Traits.LIST[what]["name"]
			line = Traits.LIST[what]["desc"]
	Glyphs.draw(self, icon, Rect2(INFO.position + Vector2(14, 27), Vector2(52, 52)), tint)
	var can: bool = kind == "skill" and what == _pick and player.why_not_learn(tree(), _pick) == ""
	var room := INFO.size.x - 90.0 - (112.0 if can else 0.0)
	text(INFO.position + Vector2(80, 23), name, 16, tint.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT, room)
	var y := para(INFO.position + Vector2(80, 44), line, room, INK)
	if cost != "":
		y = para(Vector2(INFO.position.x + 80, y + 1.0), cost, room, COST if kind == "skill" else INK)
	if note != "" and y < INFO.end.y:
		para(Vector2(INFO.position.x + 80, y + 1.0), note, room, Color("e0b070") if kind == "skill" else DIM)
	if can:
		var r := Rect2(INFO.end.x - 110, INFO.position.y + 36, 98, 36)
		box(r, Color("f0c850") if _over(r) else Color("cfa93e"), 6)
		text(r.position + Vector2(0, 24), "배우기", 16, Color("1b1a17"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_hot.insert(0, [r, "learn", _pick])
