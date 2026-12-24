class_name BagPanel
extends UiWindow
## 소지품 창 (I). 왼쪽은 몸에 걸친 것, 오른쪽은 가방 속.
## 가방 속 물건에 마우스를 올리면 할 수 있는 일(입기, 들기, 먹기, 버리기)이 단추로 나와요.

## 칸이 놓이는 자리 (왼쪽 두 줄, 가운데 몸 그림)
const COLUMN_L: Array[String] = ["head", "eyes", "mask", "neck", "shoulder", "body", "right"]
const COLUMN_R: Array[String] = ["back", "wrist", "hands", "legs", "shin", "feet", "left"]
const SLOT := Vector2(116, 44)
const SLOT_Y := 38.0
const SLOT_GAP := 49.0
const LIST := Rect2(372, 66, 344, 314)
const ROW := 24.0
const GROUPS := {"w": "무기", "a": "옷과 방어구", "x": "쓸 것", "m": "재료", "b": "책"}

var _scroll := 0.0
var _rows: Array = []             # [item, 이름, 개수, 무게] 또는 [묶음 이름]
var _buttons: Array = []          # [Rect2, Callable, 글]


func _ready() -> void:
	id = "bag"
	home = Vector2(24, 60)
	size = Vector2(728, 412)
	visible = false


## 가방 속 (걸치거나 든 것은 빼요)
func rows() -> Array:
	var out: Array = []
	var add := func(group: String, items: Array) -> void:
		var found: Array = []
		for item: String in items:
			var n := player.get_item(item)
			if n > 0 and not player.in_use(item):
				found.append([item, Gear.label(item), n, Gear.weight_of(item) * n])
		if not found.is_empty():
			out.append([GROUPS[group]])
			out.append_array(found)
	add.call("w", Gear.WEAPONS.keys().filter(func(id: String) -> bool: return id != "fists").map(func(id: String) -> String: return "w:" + id) \
		+ Gear.AMMO_NAMES.keys().map(func(id: String) -> String: return "ammo:" + id))
	add.call("a", Gear.ARMORS.keys().map(func(id: String) -> String: return "a:" + id))
	add.call("x", ["food", "bandage", "trap", "fuel"])
	add.call("m", ["plank", "scrap", "part"])
	add.call("b", player.manual_ids().map(func(id: String) -> String: return "book:" + id))
	return out


func _actions(item: String) -> Array:
	var id := item.substr(2)
	var out: Array = []
	if item.begins_with("w:"):
		out.append(["오른손", func() -> void: player.hold(id, false)])
		if not id in Gear.TWO_HANDED:
			out.append(["왼손", func() -> void: player.hold(id, true)])
	elif item.begins_with("a:"):
		out.append(["걸치기", func() -> void: player.wear(id)])
	elif item == "food":
		out.append(["먹기", func() -> void: player.eat_food()])
	elif item == "bandage":
		out.append(["감기", func() -> void: player.use_bandage()])
	elif item.begins_with("book:"):
		out.append(["읽기", func() -> void: player.message.emit(player.start_reading(item.substr(5)))])
	if player.vehicle == null:
		out.append(["버리기", func() -> void: player.drop_item(item, 1)])
	return out


func _slot_rect(id: String) -> Rect2:
	var i := COLUMN_L.find(id)
	if i >= 0:
		return Rect2(Vector2(12, SLOT_Y + i * SLOT_GAP), SLOT)
	return Rect2(Vector2(240, SLOT_Y + COLUMN_R.find(id) * SLOT_GAP), SLOT)


func _in_slot(id: String) -> String:
	if id == "right":
		return "w:" + player.equipped if player.equipped != "fists" else ""
	if id == "left":
		return "w:" + player.off_hand if player.off_hand != "" else ""
	return "a:" + player.worn[id] if player.worn.has(id) else ""


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scroll += 60.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			b[1].call()
			return
	# 걸친 것을 누르면 벗거나 내려놓아요.
	for id: String in COLUMN_L + COLUMN_R:
		if not _slot_rect(id).has_point(event.position):
			continue
		var item := _in_slot(id)
		if item == "":
			return
		if item.begins_with("w:"):
			player.hold(item.substr(2), id == "left")
		else:
			player.wear(item.substr(2))
		return


func _draw() -> void:
	var mouse := get_local_mouse_position()
	_buttons.clear()
	title = "%s · %s" % [player.char_name, player.job_name()]
	frame()
	_figure(Vector2(184, 272))
	for id: String in COLUMN_L + COLUMN_R:
		_draw_slot(id, mouse)
	# 가방 속
	var load := player.load_ratio()
	var top := LIST.position - Vector2(0, 16)
	text(top, "가방 속", 14)
	text(top + Vector2(80, 0), "돈 %d원" % player.money, 12, Color("e0c878"), HORIZONTAL_ALIGNMENT_RIGHT, 120.0)
	text(top + Vector2(210, 0), "%.1f / %d kg" % [player.carried_weight(), int(player.carry_max())], 12,
		Color("e0604a") if load > 1.0 else DIM, HORIZONTAL_ALIGNMENT_RIGHT, LIST.size.x - 216.0)
	var bar := Rect2(LIST.position + Vector2(0, -9), Vector2(LIST.size.x - 6, 4))
	box(bar, Color(1, 1, 1, 0.08), 2)
	box(Rect2(bar.position, Vector2(bar.size.x * clampf(load, 0.01, 1.0), 4)), Color("b3261e") if load > 1.0 else (Color("c9a23b") if load > 0.75 else Color("7f9a6a")), 2)
	_rows = rows()
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _rows.size() * ROW - LIST.size.y))
	if _rows.is_empty():
		text(LIST.position + Vector2(0, 22), "비어 있어요", 13, DIM)
	for i in _rows.size():
		var y := LIST.position.y + i * ROW - _scroll
		if y < LIST.position.y - 1.0 or y + ROW > LIST.end.y + 2.0:
			continue
		var row: Array = _rows[i]
		if row.size() == 1:
			text(Vector2(LIST.position.x, y + 17), row[0], 12, Color("b89a6a"))
			draw_line(Vector2(LIST.position.x + 76, y + 13), Vector2(LIST.end.x - 6, y + 13), LINE, 1.0)
			continue
		var r := Rect2(LIST.position.x, y + 1, LIST.size.x - 6, ROW - 2)
		var over := r.has_point(mouse)
		box(r, Color(1, 1, 1, 0.1 if over else 0.035), 4)
		_chip(r.position + Vector2(12, r.size.y * 0.5), row[0])
		text(r.position + Vector2(25, 16), row[1] + ("  ×%d" % row[2] if row[2] > 1 else ""), 13)
		if not over:
			text(r.position + Vector2(190, 16), _note(row[0]), 12, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 82.0)
			text(r.position + Vector2(276, 16), "%.1f kg" % row[3], 12, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 56.0)
			continue
		var acts := _actions(row[0])
		var x := r.end.x - 3.0
		for k in range(acts.size() - 1, -1, -1):
			x -= 48.0
			_button(Rect2(x, r.position.y + 2, 46, r.size.y - 4), acts[k][0], acts[k][1], mouse)
	_draw_tip(mouse)


func _button(r: Rect2, label: String, act: Callable, mouse: Vector2) -> void:
	box(r, Color("5a6a4a") if r.has_point(mouse) else Color("3a4234"), 4)
	text(r.position + Vector2(0, r.size.y * 0.5 + 4), label, 12, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_buttons.append([r, act, label])


func _draw_slot(id: String, mouse: Vector2) -> void:
	var r := _slot_rect(id)
	var item := _in_slot(id)
	var title_of: String = "오른손" if id == "right" else ("왼손" if id == "left" else Gear.SLOTS[id])
	box(r, Color(1, 1, 1, 0.12 if r.has_point(mouse) and item != "" else 0.05), 5, LINE)
	text(r.position + Vector2(7, 15), title_of, 11, Color("b89a6a"))
	if item == "":
		if id == "left" and player.equipped in Gear.TWO_HANDED:
			text(r.position + Vector2(7, 34), "(두 손으로 들었어요)", 11, DIM)
		else:
			text(r.position + Vector2(7, 34), "—", 13, Color(1, 1, 1, 0.2))
		return
	_chip(r.position + Vector2(r.size.x - 12, 12), item)
	text(r.position + Vector2(7, 34), Gear.label(item), 13, INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10)
	if item.begins_with("w:"):
		text(r.position + Vector2(7, 15), _note(item), 11, DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 30)


## 물건의 상태를 짧은 말로
func _note(item: String) -> String:
	if not item.begins_with("w:"):
		return ""
	var id := item.substr(2)
	var w: Dictionary = Gear.WEAPONS[id]
	if w["gun"]:
		return "%d / %d발" % [player.mags.get(id, 0), w["mag"]]
	if w["durability"] <= 0:
		return ""
	var k: float = float(player.weapons.get(id, 0)) / w["durability"]
	return "새것 같음" if k > 0.8 else ("쓸 만함" if k > 0.5 else ("많이 닳음" if k > 0.2 else "곧 부서짐"))


func _chip(c: Vector2, item: String) -> void:
	var col := Color("8a7a5a")
	if item.begins_with("a:"):
		col = Color(String(Gear.ARMORS[item.substr(2)]["color"]))
	elif item.begins_with("w:"):
		col = Color("7f8790") if Gear.WEAPONS[item.substr(2)]["gun"] else Color("8a6238")
	else:
		col = {"food": Color("b0793a"), "bandage": Color("e4e0d4"), "plank": Color("b5814a"), "scrap": Color("7d848a"), "part": Color("9aa8b0"),
			"trap": Color("5a5f66"), "fuel": Color("b0413a")}.get(item, Color("4f6fa0") if item.begins_with("book:") else Color("c9a23b"))
	draw_circle(c, 5.5, Color(0, 0, 0, 0.5))
	draw_circle(c, 4.2, col)


## 마우스를 올린 옷이나 무기의 설명
func _draw_tip(mouse: Vector2) -> void:
	var item := ""
	for id: String in COLUMN_L + COLUMN_R:
		if _slot_rect(id).has_point(mouse):
			item = _in_slot(id)
	for i in _rows.size():
		var y := LIST.position.y + i * ROW - _scroll
		if _rows[i].size() > 1 and Rect2(LIST.position.x, y, LIST.size.x, ROW).has_point(mouse) and LIST.has_point(mouse):
			item = _rows[i][0]
	var tip := describe(item)
	if tip != "":
		text(Vector2(14, size.y - 10), tip, 12, DIM, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28)


static func describe(item: String) -> String:
	if item.begins_with("a:"):
		var a: Dictionary = Gear.ARMORS[item.substr(2)]
		var out: Array[String] = [a["name"]]
		if a["block"] > 0.0:
			var where := {"head": "머리", "neck": "목", "torso": "몸통", "arms": "팔", "hands": "손", "thighs": "허벅지", "shins": "정강이", "feet": "발"}
			var names: Array[String] = []
			for g: String in a["covers"]:
				names.append(where[g])
			out.append("%s을(를) %s 가려 줘요" % ["·".join(names), "조금" if a["block"] < 0.25 else ("제법" if a["block"] < 0.5 else "단단히")])
		if a.has("carry"):
			out.append("%d kg 더 들 수 있어요" % int(a["carry"]))
		if a.has("note"):
			out.append(a["note"])
		return "   ·   ".join(out)
	if item.begins_with("w:"):
		var w: Dictionary = Gear.WEAPONS[item.substr(2)]
		if w["gun"]:
			return "%s   ·   %s을(를) 써요. 소리가 아주 커요" % [w["name"], Gear.AMMO_NAMES[w["ammo"]]]
		return "%s   ·   %s" % [w["name"], "한 손 무기. 양손에 하나씩 들면 번갈아 휘둘러요"]
	return ""


## 가운데의 몸 그림. 걸친 것의 색이 비쳐요.
func _figure(foot: Vector2) -> void:
	var skin := Color("c9a184")
	var col := func(slot: String, bare: Color) -> Color:
		return Color(String(Gear.ARMORS[player.worn[slot]]["color"])) if player.worn.has(slot) else bare
	draw_set_transform(foot, 0.0, Vector2.ONE * 0.78)
	var c := Vector2(0, -60)
	if player.worn.has("back"):
		box(Rect2(c.x - 40, c.y - 70, 80, 96), col.call("back", skin).darkened(0.25), 14)
	var pants: Color = col.call("legs", skin)
	for k: float in [-1.0, 1.0]:
		box(Rect2(c.x + k * 15 - 12, c.y + 40, 24, 116), pants, 9)
		if player.worn.has("shin"):
			box(Rect2(c.x + k * 15 - 12, c.y + 98, 24, 46), col.call("shin", skin), 6)
		box(Rect2(c.x + k * 18 - 15, c.y + 148, 30, 16), col.call("feet", skin), 7)
		box(Rect2(c.x + k * 42 - 10, c.y - 58, 20, 88), col.call("body", Color("8a4a40")).lightened(0.05), 9)
		box(Rect2(c.x + k * 43 - 10, c.y + 26, 20, 22), col.call("hands", skin), 8)
		if player.worn.has("shoulder"):
			box(Rect2(c.x + k * 41 - 15, c.y - 64, 30, 28), col.call("shoulder", skin), 10)
	box(Rect2(c.x - 32, c.y - 62, 64, 108), col.call("body", Color("8a4a40")), 12)
	draw_circle(c + Vector2(0, -92), 23.0, skin)
	if player.worn.has("neck"):
		box(Rect2(c.x - 20, c.y - 74, 40, 15), col.call("neck", skin), 7)
	if player.worn.has("mask"):
		box(Rect2(c.x - 15, c.y - 90, 30, 18), col.call("mask", skin), 7)
	if player.worn.has("eyes"):
		for k: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(k * 9, -97), 6.5, col.call("eyes", skin))
		draw_line(c + Vector2(-20, -98), c + Vector2(20, -98), col.call("eyes", skin), 2.0)
	if player.worn.has("head"):
		draw_circle(c + Vector2(0, -101), 25.0, col.call("head", skin))
		if not player.worn.has("eyes") and not player.worn.has("mask"):
			box(Rect2(c.x - 17, c.y - 102, 34, 26), skin, 9)
	else:
		draw_arc(c + Vector2(0, -95), 21.0, PI, TAU, 16, Color("2a1d14"), 9.0)
	if player.worn.has("wrist"):
		box(Rect2(c.x - 54, c.y + 20, 22, 8), Color("1c1d20"), 3)
	draw_set_transform(Vector2.ZERO)
