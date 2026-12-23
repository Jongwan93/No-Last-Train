class_name BodyPanel
extends UiPanel
## 신체 상태 창 (H). 부위마다 다친 정도를 색으로 보여 주고, 누르면 붕대를 감아요.
## 정확한 수치는 안 보여 줘요. 몸으로 느끼는 만큼만 말로 알려 줘요.

## 부위 그림: [가운데 x, 가운데 y, 너비, 높이] (몸 그림 안의 자리)
const SHAPE := {
	"head": [110, 48, 44, 50], "neck": [110, 80, 20, 14], "chest": [110, 118, 74, 58], "belly": [110, 172, 64, 48],
	"l_arm": [56, 140, 24, 92], "r_arm": [164, 140, 24, 92], "l_hand": [52, 202, 24, 28], "r_hand": [168, 202, 24, 28],
	"l_thigh": [92, 238, 30, 80], "r_thigh": [128, 238, 30, 80], "l_shin": [92, 318, 25, 74], "r_shin": [128, 318, 25, 74],
	"l_foot": [88, 368, 34, 20], "r_foot": [132, 368, 34, 20],
}
const FIG := Vector2(24, 56)      # 몸 그림의 왼쪽 위
const LIST := Vector2(270, 96)    # 글이 시작하는 자리
const ROW := 38.0

var _over := ""


func _ready() -> void:
	size = Vector2(620, 480)
	position = Vector2(330, 110)
	visible = false


func _process(_delta: float) -> void:
	if visible:
		_over = _part_at(get_local_mouse_position())
		queue_redraw()


func _hurt_parts() -> Array:
	var ids: Array = player.wounds.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return player.wounds[a]["bleed"] * 200.0 + player.wounds[a]["sev"] > player.wounds[b]["bleed"] * 200.0 + player.wounds[b]["sev"])
	return ids


func _part_at(at: Vector2) -> String:
	for id: String in SHAPE:
		if _rect(id).has_point(at):
			return id
	var ids := _hurt_parts()
	for i in mini(ids.size(), 7):
		if Rect2(LIST + Vector2(0, 74 + i * ROW), Vector2(326, ROW - 4)).has_point(at):
			return ids[i]
	return ""


func _rect(id: String) -> Rect2:
	var s: Array = SHAPE[id]
	return Rect2(FIG + Vector2(s[0] - s[2] * 0.5, s[1] - s[3] * 0.5), Vector2(s[2], s[3]))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		accept_event()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var id := _part_at(event.position)
			if id != "" and player.wounds.has(id):
				player.use_bandage(id)


func _condition() -> String:
	var k := player.health / player.max_health()
	if k > 0.92:
		return "몸은 멀쩡해요"
	if k > 0.7:
		return "조금 다쳤지만 괜찮아요"
	if k > 0.45:
		return "꽤 다쳤어요"
	return "많이 다쳤어요. 쉬어야 해요" if k > 0.2 else "당장 쓰러질 것 같아요"


func _feelings() -> String:
	var out: Array[String] = []
	for m: Array in player.moods():
		if m[0] in ["breath", "hunger", "load", "leg"]:
			out.append(m[2])
	return " · ".join(out) if not out.is_empty() else "숨도 고르고 배도 안 고파요"


func _draw() -> void:
	box(Rect2(Vector2.ZERO, size), PAPER, 10, LINE)
	text(Vector2(24, 36), "몸 상태", 20)
	for id: String in SHAPE:
		var r := _rect(id)
		var col := Color("6d7480")
		var w: Dictionary = player.wounds.get(id, {})
		if not w.is_empty():
			var k := clampf(w["sev"] / 45.0, 0.25, 1.0)
			col = Color("a8863f").lerp(Color("b3261e"), k) if w["kind"] != "bruise" else Color("5f5a86")
		if id == _over:
			col = col.lightened(0.18)
		box(r, col, int(minf(r.size.x, r.size.y) * 0.45))
		if not w.is_empty() and w["band"]:
			var mid := r.get_center()
			for dy: float in [-5.0, 1.0]:
				draw_rect(Rect2(mid.x - r.size.x * 0.5, mid.y + dy, r.size.x, 5.0), Color("e8e2d2"))
			draw_line(mid + Vector2(-r.size.x * 0.5, 1), mid + Vector2(r.size.x * 0.5, 1), Color("b9b09a"), 1.0)
		elif not w.is_empty() and w["bleed"] > 0.0:
			var drop := r.get_center() + Vector2(0, r.size.y * 0.2 + fmod(Time.get_ticks_msec() * 0.012, 14.0))
			draw_circle(drop, 3.0, Color("6a0f0c"))
	text(LIST, _condition(), 18)
	text(LIST + Vector2(0, 28), _feelings(), 14, DIM, HORIZONTAL_ALIGNMENT_LEFT, 326.0)
	draw_line(LIST + Vector2(0, 50), LIST + Vector2(326, 50), LINE, 1.0)
	var ids := _hurt_parts()
	if ids.is_empty():
		text(LIST + Vector2(0, 92), "다친 곳이 없어요", 15, DIM)
	for i in mini(ids.size(), 7):
		var id: String = ids[i]
		var w: Dictionary = player.wounds[id]
		var r := Rect2(LIST + Vector2(0, 74 + i * ROW), Vector2(326, ROW - 4))
		box(r, Color(1, 1, 1, 0.09 if id == _over else 0.04), 6)
		text(r.position + Vector2(10, 23), Body.PARTS[id]["name"], 15, Color("e8b89a"))
		text(r.position + Vector2(118, 23), Body.describe(w), 14, INK if w["bleed"] > 0.0 else DIM)
	var foot := "다친 곳을 누르면 붕대를 감아요" if player.bandages > 0 else "붕대가 없어요"
	text(Vector2(24, size.y - 18), "%s      가진 붕대 %d" % [foot, player.bandages], 13, DIM)
