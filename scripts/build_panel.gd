class_name BuildPanel
extends UiWindow
## 짓기 창 (B). 왼쪽은 갈래, 가운데는 그림 칸, 오른쪽은 고른 것에 드는 재료.
## 집의 조각은 위에서 재료(판자, 통나무, 벽돌, 콘크리트)를 고르고 모양을 골라요. 칸을 누르면 바로 짓기 시작하고, 창은 띄워 둔 채로도 지어요.
## 무엇을 짓는지는 carpentry.gd, snares.gd, fixture.gd, player.gd의 BUILDABLES에 있어요.

const CATS := {"home": "집", "plan": "설계도", "door": "문", "deco": "꾸미기", "yard": "담과 마당", "fac": "거점 시설", "guard": "터렛과 방책", "trap": "함정", "furn": "가구와 탈것", "up": "2층", "roof": "옥상"}
const GRID := Rect2(118, 40, 340, 420)
const TILE := Vector2(82, 100)
const PER := 4
const INFO := Rect2(472, 40, 236, 420)

var cat := "home"
var mat := "wood"
var _buttons: Array = []           # [Rect2, Callable]
var _scroll := 0


func _ready() -> void:
	id = "build"
	title = "짓기"
	home = Vector2(24, 84)
	size = Vector2(720, 472)
	visible = false


static func cat_of(b: Dictionary) -> String:
	var one: String = b["id"]
	if b.has("cat"):
		return b["cat"]
	if one.begins_with("l:"):
		return "up"
	if one.begins_with("c:"):
		return "home" if Carpentry.cut(one)[0] in ["wall", "window", "door", "shutter", "floor", "roof", "stair"] else "yard"
	if one.begins_with("d:"):
		return "door"
	if one.begins_with("i:"):
		return "deco"
	if one.begins_with("s:") or one == "trap":
		return "trap"
	if one.begins_with("f:") or one == "handcar":
		return "furn"
	if one in ["A", "barricade"]:
		return "guard"
	return "yard" if one == "M" else "fac"


func cats() -> Array:
	if player.level > 0:
		return ["up", "roof"] if Loft.up(player) else ["roof"]
	return CATS.keys().filter(func(k: String) -> bool: return not k in ["roof", "up"])


## 지금 보이는 칸들: 목록에서 몇 번째인지
func shown() -> Array[int]:
	var out: Array[int] = []
	var list := player.build_list()
	for i in list.size():
		if player.level == 0:
			if cat_of(list[i]) != cat:
				continue
			if cat == "home" and Carpentry.cut(list[i]["id"])[1] != mat and not String(list[i]["id"]).begins_with("c:stair"):
				continue
		elif (cat_of(list[i]) == "up") != (cat == "up") or cat == "up" and Loft.cut(list[i]["id"])[0] in Loft.IDS and Loft.cut(list[i]["id"])[1] != mat:
			continue
		out.append(i)
	if cat == "home" and player.level == 0:            # 재료와 상관없는 계단은 맨 뒤에
		out.sort_custom(func(a: int, b: int) -> bool:
			var x: bool = list[a]["id"] == "c:stair"
			return (list[b]["id"] == "c:stair" and not x) if x != (list[b]["id"] == "c:stair") else a < b)
	return out


func show_cat(k: String) -> void:
	cat = k
	_scroll = 0


## 화살표: 갈래를 넘겨요
func turn(way: int) -> void:
	var all := cats()
	show_cat(all[posmod(all.find(cat) + way, all.size())])


## 번호 글쇠: 보이는 칸의 n번째 (1부터, 0은 열째)
func pick(n: int) -> void:
	var all := shown()
	if n < all.size():
		player.pick_build(all[n])


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_scroll += 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			Sfx.play("ui")
			b[1].call()
			return


# ---------------------------------------------------------------- 그림

## 목록의 것 -> 겹쳐 그릴 그림들
static func pics(one: String) -> Array:
	var p := Carpentry.cut(one)
	var pre := "own_" if p[1] == "wood" else "own_%s_" % p[1]
	if one.begins_with("l:put."):
		return [Loft.PUTS[one.substr(6)]["art"] + "/0"]
	if one.begins_with("l:"):
		return pics("c:" + one.substr(2))
	if one.begins_with("c:"):
		match p[0]:
			"door": return [pre + "wall_0", "own_leaf"]
			"wall", "window", "rail", "floor", "roof", "plate": return [pre + p[0] + "_0"]
			"pier": return ["own_floor_1"]
			"shutter": return ["own_leaf_slide"]
			"moat": return ["h_moat/0"]
			"bridge": return ["h_bridge/0"]
			"gate": return ["own_gate"]
			"mesh", "ygate": return ["own_" + p[0]]
			"yard": return [pre + "yard_0"]
			"wire": return ["own_yard_0", "own_coil"]
			"glass": return ["own_brick_yard_0", "own_shards"]
			"stair": return ["o_stair/0"]
	if one.begins_with("i:"):
		var a := Decor.cut(one)
		match a[0]:
			"wall": return ["own_skin_" + a[1]]
			"floor": return [Decor.FLOORS[a[1]]["art"]]
			"rug": return ["own_rug_" + a[1]]
			_: return ["own_hang_" + a[1] + ("0" if a[1] == "frame" else "")]
	if one.begins_with("d:"):
		return {"d:leaf": ["own_wall_0", "own_leaf"], "d:bar": ["own_wall_0", "own_leaf", "own_bar"], "d:card": ["own_wall_0", "own_leaf_slide", "own_eye", "own_card"], "d:slide": ["own_wall_0", "own_leaf_slide", "own_eye"]}.get(one, ["own_wall_0", "own_leaf_" + one.substr(2)])
	if one.begins_with("s:"):
		return [String(Snares.KINDS[one.substr(2)].get("art", "o_" + one.substr(2))) + "/0"]
	if one.begins_with("u:"):
		return Fixture.pics(one.substr(2))
	if one.begins_with("f:"):
		return ["f_%s/0" % one.substr(2)]
	return {"M": ["o_tower0/0", "o_towerrail0/0"], "K": ["h_trough/0"], "C": ["h_stove/0"], "V": ["h_barrel/0"], "N": ["h_chest/0"], "E": ["h_fridge/0"], "Z": ["h_bank/0"], "O": ["h_phono/0"], "Y": ["h_rack/0"],
		"Q": ["o_fire1/0"], "I": ["o_tent/0"], "trap": ["s_trap/0"], "P": ["s_P/0"], "handcar": ["v_handcar/1", "v_handcar/1p"]}.get(one, ["s_%s/0" % one])


## 물건 그림으로 대신하는 것
const STAND := {"barricade": "plank", "bridge": "plank", "zip": "rope"}

func _picture(one: String, r: Rect2, col := Color.WHITE) -> void:
	if one.begins_with("b:"):
		Blueprint.sketch(self, one, r, col.a)
		return
	if STAND.has(one):
		Figure.icon(self, STAND[one], r)
		return
	var ids := pics(one).filter(func(k: String) -> bool: return Art.ready() and Art.has(k))
	if ids.is_empty():
		return
	var body: Array = Art.at(ids[0])
	if one.begins_with("i:floor") or one.begins_with("i:wall") or one.begins_with("i:rug") or one == "c:pier":       # 무늬는 한 토막만
		var sheet := Art.sheet_of(body)
		var full: Vector2 = sheet[0].get_size()
		var k := r.size.x / r.size.y
		var part := Vector2(1.0, body[2].x / body[2].y / k) if body[2].x / body[2].y < k else Vector2(body[2].y * k / body[2].x, 1.0)
		if one.begins_with("i:floor"):
			part *= 0.45
			col *= Color(String(Decor.FLOORS[Decor.cut(one)[1]]["tint"]))
		draw_texture_rect_region(sheet[0], r, Rect2((body[0] + (Vector2.ONE - part) * body[1] * 0.5 - Vector2(sheet[1], 0)) * full, part * body[1] * full), col)
		return
	if ids.has("own_coil") or ids.has("own_shards"):          # 위에 얹는 것까지 칸 안에
		r = Rect2(r.position + Vector2(0, r.size.y * 0.2), r.size * Vector2(1.0, 0.8))
	if one in ["u:gategun", "u:yardgun"]:                     # 받침 위의 총머리까지 칸 안에
		var up := 0.2 if one == "u:gategun" else 0.48
		r = Rect2(r.position + Vector2(0, r.size.y * up), r.size * Vector2(1.0, 1.0 - up))
	var k := minf(r.size.x / body[2].x, r.size.y / body[2].y)
	var from: Vector2 = r.get_center() - body[2] * k * 0.5
	for i in ids.size():
		var e: Array = Art.at(ids[i])
		var sheet := Art.sheet_of(e)
		var full: Vector2 = sheet[0].get_size()
		var at: Vector2 = from + (body[3] - e[3]) * k
		if ids[i].begins_with("own_leaf"):       # 문틀 한가운데 아래에
			at = from + Vector2((body[2].x - e[2].x) * 0.5, body[2].y - e[2].y) * k
		elif i > 0 and ids[i] in ["own_bar", "own_eye", "own_card"]:
			at = from + {"own_bar": Vector2(3, 38), "own_eye": Vector2(12, 6), "own_card": Vector2(27, 36)}[ids[i]] * k
		elif ids[i].begins_with("h_gunhead") or ids[i].begins_with("h_shothead"):      # 받침 위에
			at -= Vector2(0, Sentry.GUNS[one.substr(2)]["up"]) * k
		elif ids[i] in ["own_coil", "own_shards"]:
			at = from - Vector2(0, e[2].y - 2.0) * k
		draw_texture_rect_region(sheet[0], Rect2(at, e[2] * k), Rect2((e[0] - Vector2(sheet[1], 0)) * full, e[1] * full), col)


func _button(r: Rect2, label: String, act: Callable, on := false) -> void:
	var over := r.has_point(get_local_mouse_position())
	box(r, Color("5a6a4a") if on else (Color(1, 1, 1, 0.13) if over else Color(1, 1, 1, 0.06)), 4, LINE)
	text(r.position + Vector2(0, r.size.y * 0.5 + 5), label, 14, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_buttons.append([r, act])


func _draw() -> void:
	_buttons.clear()
	frame()
	if not cat in cats():
		show_cat(cats()[0])
	var y := 40.0
	for k: String in cats():
		_button(Rect2(10, y, 98, 34), CATS[k], show_cat.bind(k), k == cat)
		y += 39.0
	var area := GRID
	if cat in ["home", "plan", "up"]:
		var i := 0
		for m: String in Carpentry.MATS:             # 재료 고르기: 그 재료로 쌓은 벽의 한 조각
			var r := Rect2(GRID.position.x + i * 86.0, GRID.position.y, 80, 52)
			box(r, Color("5a6a4a") if m == mat else Color(1, 1, 1, 0.13 if r.has_point(get_local_mouse_position()) else 0.06), 5, LINE)
			_swatch("own_wall_1" if m == "wood" else "own_%s_wall_1" % m, Rect2(r.position + Vector2(5, 5), Vector2(70, 26)))
			text(r.position + Vector2(0, 47), Carpentry.MATS[m]["name"], 13, INK, HORIZONTAL_ALIGNMENT_CENTER, 80)
			_buttons.append([r, func() -> void:
				mat = m
				Blueprint.mat = m
				_scroll = 0])
			i += 1
		area = Rect2(GRID.position + Vector2(0, 62), GRID.size - Vector2(0, 62))
	var over := _tiles(area)
	_info(over)
	if player.level == 0 and over >= 0 and Blueprint.fits(player.build_list()[over]["id"]):
		_button(Rect2(INFO.position.x, INFO.end.y - 32, INFO.size.x, 32), "설계도로 그려만 두기", func() -> void: Blueprint.drawing = not Blueprint.drawing, Blueprint.drawing)


## 벽 그림의 가운데 한 토막
func _swatch(name: String, r: Rect2) -> void:
	if not Art.ready() or not Art.has(name):
		return
	var e: Array = Art.at(name)
	var sheet := Art.sheet_of(e)
	var full: Vector2 = sheet[0].get_size()
	var part: Vector2 = Vector2(1.0, r.size.y / r.size.x * e[2].x / e[2].y) * e[1]
	draw_texture_rect_region(sheet[0], r, Rect2((e[0] + Vector2(0, e[1].y * 0.45) - Vector2(sheet[1], 0)) * full, part * full))


## 그림 칸들. 마우스가 올라간 것(없으면 고른 것)의 번호를 돌려줘요
func _tiles(area: Rect2) -> int:
	var list := player.build_list()
	var all := shown()
	var now := -1 if not player.building else (player.roof_index if player.level > 0 else player.build_index)
	var tall := int(area.size.y / (TILE.y + 4.0))
	var rows := ceili(all.size() / float(PER))
	_scroll = clampi(_scroll, 0, maxi(0, rows - tall))
	var mouse := get_local_mouse_position()
	var over := now if all.has(now) else (-1 if all.is_empty() else all[0])
	for i in range(_scroll * PER, mini(all.size(), (_scroll + tall) * PER)):
		var b := list[all[i]]
		var r := Rect2(area.position + Vector2(i % PER, i / PER - _scroll) * (TILE + Vector2(3, 4)), TILE)
		var hot := r.has_point(mouse)
		if hot:
			over = all[i]
		var able := Masonry.can(player, price(b))
		box(r, Color("4c5a40") if all[i] == now else Color(1, 1, 1, 0.11 if hot else 0.05), 5, Color("d8b060") if all[i] == now else LINE)
		_picture(b["id"], Rect2(r.position + Vector2(8, 5), TILE - Vector2(16, 40)), Color.WHITE if able else Color(1, 1, 1, 0.4))
		_label(r, b["name"], INK if able else Color(1, 1, 1, 0.45))
		_buttons.append([r, player.pick_build.bind(all[i])])
	if rows > tall:
		var h := area.size.y * tall / rows
		box(Rect2(area.end.x + 2, area.position.y + (area.size.y - h) * _scroll / (rows - tall), 4, h), Color(1, 1, 1, 0.35), 2)
	return over


## 칸 아래의 이름. 길면 두 줄로
func _label(r: Rect2, name: String, col: Color) -> void:
	var said := Lang.t(name)
	if UiPanel.wide(name, 12) <= r.size.x - 6.0 or not said.contains(" "):
		text(r.position + Vector2(2, r.size.y - 12), said, 12, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)
		return
	var cut := said.find(" ", said.length() / 2 - 1)
	if cut < 0:
		cut = said.rfind(" ")
	text(r.position + Vector2(2, r.size.y - 20), said.left(cut), 12, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)
	text(r.position + Vector2(2, r.size.y - 6), said.substr(cut + 1), 12, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)


func _info(i: int) -> void:
	if i < 0:
		return
	var b := player.build_list()[i]
	var at := INFO.position
	box(Rect2(at, Vector2(INFO.size.x, 128)), Color(1, 1, 1, 0.05), 5, LINE)
	_picture(b["id"], Rect2(at + Vector2(14, 8), Vector2(INFO.size.x - 28, 112)))
	text(at + Vector2(2, 152), b["name"], 16, Color("f0dfb4"), HORIZONTAL_ALIGNMENT_LEFT, INFO.size.x)
	var y := para(at + Vector2(2, 176), b["desc"], INFO.size.x - 4) + 8.0
	var cost := price(b)
	for item: String in cost:
		var have := Masonry.have(player, item)
		var need: int = cost[item]
		Figure.icon(self, item, Rect2(at.x, y - 4, 32, 26))
		text(Vector2(at.x + 40, y + 14), Gear.label(item), 14, INK, HORIZONTAL_ALIGNMENT_LEFT, 116)
		text(Vector2(at.x + 150, y + 14), "%d / %d" % [have, need], 14, Color("a8c878") if have >= need else Color("f0705a"), HORIZONTAL_ALIGNMENT_RIGHT, 80)
		y += 29.0
	for t: String in tools(b["id"]):
		var ok := Bench.has_tool(player, t)
		Figure.icon(self, {"hammer": "w:hammer", "shovel": "w:shovel"}.get(t, t), Rect2(at.x, y - 4, 32, 26))
		text(Vector2(at.x + 40, y + 14), Bench.TOOLS[t]["name"], 14, INK, HORIZONTAL_ALIGNMENT_LEFT, 116)
		text(Vector2(at.x + 150, y + 14), "있다" if ok else "없다", 14, Color("a8c878") if ok else Color("f0705a"), HORIZONTAL_ALIGNMENT_RIGHT, 80)
		y += 29.0


## 지금 자리에서 드는 것 (방의 넓이나 문의 상태에 따라 달라져요)
func price(b: Dictionary) -> Dictionary:
	if String(b["id"]).begins_with("i:"):
		return Decor.cost_of(player, b)
	return Doors.cost_of(player, b) if String(b["id"]).begins_with("d:") else b["cost"]


## 이것을 짓는 데 있어야 하는 연장
static func tools(one: String) -> Array:
	if one.begins_with("d:"):
		return [Doors.TOOL[one.substr(2)]]
	if one.begins_with("i:"):
		return ["hammer"] if one.begins_with("i:hang") or one in ["i:wall.panel", "i:floor.oak", "i:floor.walnut"] else []
	if one.begins_with("b:"):
		return []
	if one.begins_with("l:"):
		return tools("c:" + one.substr(2)) if not one.begins_with("l:put") else ["hammer"]
	if one in ["s:pit", "u:hatch", "u:shaft", "c:moat"]:
		return ["shovel"]
	if one.begins_with("c:") or one == "M":
		return ["trowel"] if Carpentry.cut(one)[1] in ["brick", "con"] or one == "c:glass" else ["hammer"]
	return []
