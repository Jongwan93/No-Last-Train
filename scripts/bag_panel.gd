class_name BagPanel
extends UiWindow
## 소지품 창 (I). 왼쪽은 몸에 걸친 것, 오른쪽은 가방 속.
## 가방은 칸으로 나뉘어 있고 물건마다 차지하는 모양이 달라요 (pack.gd). 물건을 누르면 할 수 있는 일이 아래에 단추로 나와요.

## 칸이 놓이는 자리 (왼쪽과 오른쪽 줄, 가운데 사람, 그 아래 두 손)
const COLUMN_L: Array[String] = ["head", "eyes", "mask", "neck", "shoulder", "body"]
const COLUMN_R: Array[String] = ["back", "wrist", "hands", "legs", "shin", "feet"]
const HANDS: Array[String] = ["right", "left"]
const SLOT := Vector2(78, 62)
const SLOT_Y := 38.0
const SLOT_GAP := 66.0
const HAND_Y := 434.0
const PERSON := Rect2(94, 38, 208, 392)
const LIST := Rect2(396, 76, 360, 288)
const CELL := 36.0
const ROWS := 8
const ACTS := Rect2(396, 370, 360, 30)     # 고른 물건으로 할 수 있는 일
const GUN := Rect2(396, 406, 360, 102)     # 손에 든 총과 거기 단 것들
const GROUPS := {"w": "무기", "a": "옷과 방어구", "x": "쓸 것", "d": "먹을 것과 마실 것", "t": "약", "o": "연장과 잡동사니", "m": "재료", "k": "만들 거리", "b": "책", "g": "탄약", "p": "부착물"}

var _scroll := 0.0
var _pick := ""                   # 누른 물건
var _buttons: Array = []          # [Rect2, Callable, 글]


func _ready() -> void:
	id = "bag"
	home = Vector2(24, 60)
	size = Vector2(770, 540)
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
	add.call("w", Gear.WEAPONS.keys().filter(func(id: String) -> bool: return id != "fists").map(func(id: String) -> String: return "w:" + id))
	add.call("g", Arsenal.AMMO.keys().map(func(id: String) -> String: return "ammo:" + id))
	add.call("p", Arsenal.MODS.keys().map(func(id: String) -> String: return "mod:" + id))
	add.call("a", Gear.ARMORS.keys().map(func(id: String) -> String: return "a:" + id))
	add.call("x", ["food", "bandage", "trap", "fuel", "feed"])
	for group: String in ["d", "t", "o"]:
		add.call(group, Items.LIST.keys().filter(func(id: String) -> bool: return Items.LIST[id]["group"] == group))
	add.call("m", ["plank", "scrap", "part", "wool"])
	add.call("k", Items.LIST.keys().filter(func(id: String) -> bool: return Items.LIST[id]["group"] == "k"))
	add.call("b", player.manual_ids().map(func(id: String) -> String: return "book:" + id))
	return out


func _actions(item: String) -> Array:
	var id := item.substr(2)
	var out: Array = []
	if item.begins_with("w:"):
		if id != Shield.ID:
			out.append(["오른손", func() -> void: player.hold(id, false)])
		if not id in Gear.TWO_HANDED:
			out.append(["왼손", func() -> void: player.hold(id, true)])
	elif item.begins_with("a:"):
		out.append(["걸치기", func() -> void: player.wear(id)])
		if Tailor.SOFT.has(id):
			out.append(["뜯기", func() -> void: player.message.emit(Tailor.strip(player, id))])
	elif item.begins_with("mod:"):
		if Arsenal.fits(player.gun_in_hand(), item.substr(4)):
			out.append(["달기", func() -> void: player.attach(item.substr(4))])
	elif item.begins_with("ammo:"):
		var bow := player.gun_in_hand()
		if bow != "" and Gear.WEAPONS[bow].get("string", false) and Gear.WEAPONS[bow]["ammo"] == Arsenal.AMMO[item.substr(5)].get("of", item.substr(5)) and (player.loaded(bow) != item.substr(5) or player.mags.get(bow, 0) <= 0):
			out.append(["메기기", func() -> void: player.nock(item.substr(5))])
	elif item == "food":
		out.append(["먹기", func() -> void: player.eat_food()])
	elif item == "bandage":
		out.append(["감기", func() -> void: player.use_bandage()])
	elif item.begins_with("book:"):
		out.append(["읽기", func() -> void: player.message.emit(player.start_reading(item.substr(5)))])
	elif Items.LIST.has(item) and Items.LIST[item].has("use"):
		out.append([Items.LIST[item]["use"], func() -> void: player.message.emit(Items.use(player, item))])
	if player.vehicle == null:
		out.append(["버리기", func() -> void: player.drop_item(item, 1)])
	return out


func _slot_rect(id: String) -> Rect2:
	var i := HANDS.find(id)
	if i >= 0:
		return Rect2(12 + i * 188, HAND_Y, 184, 74)
	i = COLUMN_L.find(id)
	if i >= 0:
		return Rect2(Vector2(12, SLOT_Y + i * SLOT_GAP), SLOT)
	return Rect2(Vector2(306, SLOT_Y + COLUMN_R.find(id) * SLOT_GAP), SLOT)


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
	if LIST.has_point(event.position):
		var hit := _at(event.position)
		if hit != "" and event.double_click:
			var acts := _actions(hit)
			if acts.size() > 1:
				acts[0][1].call()
		_pick = hit
		return
	# 걸친 것을 누르면 벗거나 내려놓아요.
	for id: String in COLUMN_L + COLUMN_R + HANDS:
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
	box(PERSON, Color(0, 0, 0, 0.28), 6)
	Figure.person(self, player, Vector2(PERSON.get_center().x, PERSON.end.y - 10), 0.39)
	for id: String in COLUMN_L + COLUMN_R + HANDS:
		_draw_slot(id, mouse)
	# 가방 속
	var load := player.load_ratio()
	var top := LIST.position - Vector2(0, 18)
	text(top, "가방 속", 16)
	text(top + Vector2(80, 0), "돈 %d원" % player.money, 15, Color("ecd080"), HORIZONTAL_ALIGNMENT_RIGHT, 120.0)
	text(top + Vector2(210, 0), "%.1f / %d kg" % [player.carried_weight(), int(player.carry_max())], 15,
		Color("f0705a") if load > 1.0 else INK, HORIZONTAL_ALIGNMENT_RIGHT, LIST.size.x - 210.0)
	var bar := Rect2(LIST.position + Vector2(0, -10), Vector2(LIST.size.x, 5))
	box(bar, Color(1, 1, 1, 0.1), 2)
	box(Rect2(bar.position, Vector2(bar.size.x * clampf(load, 0.01, 1.0), 5)), Color("c22e25") if load > 1.0 else (Color("d6ac3e") if load > 0.75 else Color("86a870")), 2)
	_draw_grid(mouse)
	_draw_gun(mouse)
	_draw_tip(mouse)


## 가방 칸. 가진 줄은 밝게, 삐져나온 것은 붉게
func _draw_grid(mouse: Vector2) -> void:
	var pack := player.pack
	pack.refresh()
	var have := pack.rows()
	var all := maxi(have, pack.deep)
	_scroll = clampf(_scroll, 0.0, maxf(0.0, all * CELL - LIST.size.y))
	_scroll = snappedf(_scroll, CELL)
	for y in range(int(_scroll / CELL), mini(all, int(_scroll / CELL) + ROWS)):
		for x in Pack.WIDE:
			box(Rect2(LIST.position + Vector2(x * CELL, y * CELL - _scroll) + Vector2.ONE, Vector2.ONE * (CELL - 2)), Color(1, 1, 1, 0.055) if y < have else Color(0.7, 0.15, 0.12, 0.2), 3)
	if pack.slots.is_empty():
		text(LIST.position + Vector2(10, 24), "비어 있다", 15, DIM)
	var over := _at(mouse) if LIST.has_point(mouse) else ""
	for s: Array in pack.slots:
		var g: Rect2i = s[2]
		var whole := Rect2(LIST.position + Vector2(g.position) * CELL - Vector2(0, _scroll) + Vector2.ONE, Vector2(g.size) * CELL - Vector2(2, 2))
		var r := whole.intersection(LIST)
		if r.size.x < 4.0 or r.size.y < 4.0:
			continue
		var item: String = s[0]
		var col := _tone(item)
		var on := item == _pick
		box(r, Color("3a4047").lerp(col, 0.14) if g.end.y <= have else Color("5a2420"), 4, Color("f0e0a8") if on else (col.lightened(0.3) if item == over else Color(1, 1, 1, 0.2)))
		Figure.icon(self, item, whole.grow(-2), player.gun_mods.get(item.substr(2), {}), r, _dye(item))
		if s[1] > 1:
			_count(r, s[1])
	if all > ROWS:
		var h := LIST.size.y * ROWS / all
		box(Rect2(LIST.end.x + 3, LIST.position.y + (LIST.size.y - h) * _scroll / maxf(1.0, all * CELL - LIST.size.y), 4, h), Color(1, 1, 1, 0.35), 2)
	# 고른 물건
	if _pick == "" or player.get_item(_pick) <= 0 or player.in_use(_pick):
		_pick = ""
		return
	box(ACTS, Color(1, 1, 1, 0.07), 4)
	var n := player.get_item(_pick)
	var note := _note(_pick)
	var acts := _actions(_pick)
	text(ACTS.position + Vector2(8, 20), "%s%s%s" % [Gear.label(_pick), "  ×%d" % n if n > 1 else "", "   " + note if note != "" else ""], 15, INK, HORIZONTAL_ALIGNMENT_LEFT, ACTS.size.x - 14.0 - acts.size() * 58.0)
	var x := ACTS.end.x - 2.0
	for k in range(acts.size() - 1, -1, -1):
		x -= 58.0
		_button(Rect2(x, ACTS.position.y + 2, 56, ACTS.size.y - 4), acts[k][0], acts[k][1], mouse)


## 겹친 수: 그림 위에서도 보이게 검은 테두리를 둘러요
func _count(r: Rect2, n: int) -> void:
	var at := Vector2(r.position.x, r.end.y - 3).round()
	draw_string_outline(font(), at, str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 14, 5, Color(0, 0, 0, 0.85))
	draw_string(font(), at, str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 14, Color("fff4cc"))


func _at(at: Vector2) -> String:
	var c := Vector2i(floori((at.x - LIST.position.x) / CELL), floori((at.y - LIST.position.y + _scroll) / CELL))
	for s: Array in player.pack.slots:
		if s[2].has_point(c):
			return s[0]
	return ""


## 손에 든 총: 옆모습과 부착물 자리. 단 것을 누르면 떼어요
func _draw_gun(mouse: Vector2) -> void:
	var id := player.gun_in_hand()
	if id == "":
		return
	var on: Dictionary = player.gun_mods.get(id, {})
	box(GUN, Color(1, 1, 1, 0.045), 5, LINE)
	text(GUN.position + Vector2(8, 19), Gear.WEAPONS[id]["name"], 15, Color("ecd9a8"), HORIZONTAL_ALIGNMENT_LEFT, 140)
	Arsenal.draw(self, id, Rect2(GUN.position + Vector2(6, 28), Vector2(138, 62)), on)
	var i := 0
	for slot: String in Arsenal.SLOTS:
		var r := Rect2(GUN.position + Vector2(150 + (i % 2) * 104, 6 + (i / 2) * 31), Vector2(101, 28))
		i += 1
		var able := Arsenal.MODS.keys().any(func(m: String) -> bool: return Arsenal.MODS[m]["slot"] == slot and Arsenal.fits(id, m))
		if on.has(slot):
			box(r, Color("5a6a4a") if r.has_point(mouse) else Color("3a4234"), 4)
			text(r.position + Vector2(6, 19), "떼기" if r.has_point(mouse) else Arsenal.MODS[on[slot]]["name"], 14, INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8)
			_buttons.append([r, func() -> void: player.detach(id, slot), "떼기"])
		else:
			box(r, Color(1, 1, 1, 0.03), 4, LINE)
			text(r.position + Vector2(6, 19), Arsenal.SLOTS[slot] if able else "—", 14, Color(1, 1, 1, 0.5 if able else 0.2))


func _button(r: Rect2, label: String, act: Callable, mouse: Vector2) -> void:
	box(r, Color("5a6a4a") if r.has_point(mouse) else Color("3a4234"), 4)
	text(r.position + Vector2(0, r.size.y * 0.5 + 5), label, 14, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_buttons.append([r, act, label])


func _draw_slot(id: String, mouse: Vector2) -> void:
	var r := _slot_rect(id)
	var item := _in_slot(id)
	var hand := id in HANDS
	var title_of: String = {"right": "오른손", "left": "왼손"}.get(id, Gear.SLOTS.get(id, ""))
	box(r, Color(1, 1, 1, 0.05) if item == "" else Color("3a4047").lerp(_tone(item), 0.3 if r.has_point(mouse) else 0.12), 5, LINE if item == "" else Color(1, 1, 1, 0.26))
	if item != "" and not hand:
		Figure.icon(self, item, Rect2(r.position + Vector2(4, 17), r.size - Vector2(8, 20)), {}, Rect2(), _dye(item))
	text(r.position + Vector2(6, 15), title_of, 13, Color("d8b888") if item != "" else Color(0.85, 0.75, 0.6, 0.6))
	if not hand:
		return
	if item == "":
		if id == "left" and player.equipped in Gear.TWO_HANDED:
			text(r.position + Vector2(8, 44), "두 손으로 들었다", 14, DIM)
		return
	Figure.icon(self, item, Rect2(r.position + Vector2(56, 5), Vector2(122, 46)), player.gun_mods.get(item.substr(2), {}))
	text(r.position + Vector2(6, 67), Gear.label(item), 14, INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 76)
	text(r.position + Vector2(6, 67), _note(item), 13, DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12)


## 물건의 상태를 짧은 말로
func _note(item: String) -> String:
	if player.home != null and Items.LIST.has(item) and Items.LIST[item].has("keep"):
		return Homestead.fresh_word(player.home.freshness(item, player.born.get(item, player.world.now)))
	if item.begins_with("a:"):
		return Tailor.word(player, item.substr(2))
	if not item.begins_with("w:"):
		return ""
	var id := item.substr(2)
	var w: Dictionary = Gear.WEAPONS[id]
	if w["gun"]:
		return "%d / %d발" % [player.mags.get(id, 0), player.gun(id)["mag"]]
	if w["durability"] <= 0:
		return ""
	if player.venom.has(id):
		return "독 바름"
	var k: float = float(player.weapons.get(id, 0)) / w["durability"]
	return "새것 같음" if k > 0.8 else ("쓸 만함" if k > 0.5 else ("많이 닳음" if k > 0.2 else "곧 부서짐"))


func _dye(item: String) -> Color:
	return Tailor.tint(player, item.substr(2)) if item.begins_with("a:") else Color(0, 0, 0, 0)


func _tone(item: String) -> Color:
	var col := Color("8a7a5a")
	if item.begins_with("a:"):
		col = Tailor.color(player, item.substr(2))
	elif item.begins_with("w:"):
		col = Color("7f8790") if Gear.WEAPONS[item.substr(2)]["gun"] else Color("8a6238")
	elif item.begins_with("mod:"):
		col = Color("5f86a8")
	elif Items.LIST.has(item):
		col = Color(String(Items.LIST[item]["color"]))
	else:
		col = {"food": Color("b0793a"), "bandage": Color("e4e0d4"), "plank": Color("b5814a"), "scrap": Color("7d848a"), "part": Color("9aa8b0"),
			"trap": Color("5a5f66"), "fuel": Color("b0413a"), "feed": Color("c2a04e"), "wool": Color("e9e2d2")}.get(item, Color("4f6fa0") if item.begins_with("book:") else Color("c9a23b"))
	return col


## 마우스를 올린 것의 이름은 그 곁에, 설명은 맨 아래에
func _draw_tip(mouse: Vector2) -> void:
	var item := ""
	for id: String in COLUMN_L + COLUMN_R + HANDS:
		if _slot_rect(id).has_point(mouse):
			item = _in_slot(id)
	if LIST.has_point(mouse):
		item = _at(mouse)
	if item == "":
		return
	var tip := describe(item)
	if item.begins_with("a:") and Tailor.note(player, item.substr(2)) != "":
		tip += "   ·   " + Tailor.note(player, item.substr(2))
	text(Vector2(14, size.y - 11), tip if tip != "" else Gear.label(item), 14, INK, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28)
	var name := Gear.label(item)
	var wide := UiPanel.wide(name, 14) + 14.0
	var r := Rect2(Vector2(clampf(mouse.x + 12, 4, size.x - wide - 4), maxf(mouse.y - 28, BAR)), Vector2(wide, 23))
	box(r, Color(0.03, 0.035, 0.04, 0.96), 4, Color(1, 1, 1, 0.3))
	text(r.position + Vector2(7, 16), name, 14)


static func describe(item: String) -> String:
	if item.begins_with("a:"):
		var a: Dictionary = Gear.ARMORS[item.substr(2)]
		var out: Array[String] = [a["name"]]
		if a["block"] > 0.0:
			var where := {"head": "머리", "neck": "목", "torso": "몸통", "arms": "팔", "hands": "손", "thighs": "허벅지", "shins": "정강이", "feet": "발"}
			var names: Array[String] = []
			for g: String in a["covers"]:
				names.append(where[g])
			out.append("%s을(를) %s 가려 준다" % ["·".join(names), "조금" if a["block"] < 0.25 else ("제법" if a["block"] < 0.5 else "단단히")])
		if a.has("carry"):
			out.append("%d kg 더 들 수 있다" % int(a["carry"]))
		if a.has("note"):
			out.append(a["note"])
		return "   ·   ".join(out)
	if item.begins_with("w:"):
		var w: Dictionary = Gear.WEAPONS[item.substr(2)]
		if w["gun"]:
			var kick := "반동 거의 없음" if w["recoil"] < 0.03 else ("반동 약함" if w["recoil"] < 0.06 else ("반동 있음" if w["recoil"] < 0.11 else ("반동 큼" if w["recoil"] < 0.2 else "반동 아주 큼")))
			var how := "누르고 있으면 이어서 나간다" if w["auto"] else ("맞은 자리에서 터진다. 가까이 쏘면 나도 다친다" if w["blast"] > 0.0 else "한 발씩 나간다")
			if w["string"]:
				kick = "소리가 거의 없다"
				how = "쏜 화살은 맞은 자리에서 도로 줍는다"
			return "%s   ·   %s   ·   %s   ·   %s   ·   %s" % [w["name"], Arsenal.KINDS[w["kind"]]["label"], Arsenal.AMMO[w["ammo"]]["name"], kick, how]
		var more := ""
		for up: String in Gear.UPS:
			if (w.get("on", "") == up or up == "grip" and item.ends_with("+grip")) and Gear.UPS[up].has("note"):
				more += "   ·   " + Gear.UPS[up]["note"]
		if w.has("shield"):
			return "%s   ·   %s" % [w["name"], "왼손에 든다. 조준하듯 세워 들면 앞에서 오는 것을 거의 막는다. 그대로 밀치면 방패로 친다"]
		if w.get("hands", 1) == 2:
			return "%s   ·   %s%s" % [w["name"], "두 손으로 멀리서 내질러 여럿을 꿴다" if w.get("stab", false) else "두 손 무기. 앞에 있는 적을 한꺼번에 때린다", more]
		return "%s   ·   %s%s" % [w["name"], "한 손 무기. 앞에 있는 적을 한꺼번에 때린다. 양손에 하나씩 들면 번갈아 휘두른다", more]
	if item.begins_with("mod:"):
		var m: Dictionary = Arsenal.MODS[item.substr(4)]
		var names: Array = m["kinds"].map(func(k: String) -> String: return Arsenal.KINDS[k]["label"])
		return "%s   ·   %s   ·   %s" % [m["name"], m["note"], ", ".join(names)]
	if item.begins_with("ammo:") and Arsenal.AMMO[item.substr(5)].has("of"):
		return "%s   ·   %s" % [Arsenal.AMMO[item.substr(5)]["name"], "맞은 놈의 몸에 독이 퍼진다. 도로 주워 써도 독은 남는다"]
	if Items.LIST.has(item):
		return "%s   ·   %s" % [Items.LIST[item]["name"], Items.LIST[item]["note"]]
	return ""
