class_name BodyPanel
extends UiPanel
## 신체 상태 창 (H). 부위마다 색과 %로 보여 주고, 누르면 붕대를 감아요.
## 초록 = 멀쩡함, 노랑 = 긁히거나 멍듦, 빨강 = 찢어지거나 깊이 다침. 심할수록 색이 짙고 %가 낮아요.

## 부위 그림: [가운데 x, 가운데 y, 너비, 높이] (몸 그림 안의 자리)
const SHAPE := {
	"head": [124, 34, 52, 58], "neck": [124, 74, 34, 18], "chest": [124, 118, 88, 66], "belly": [124, 178, 76, 50],
	"l_arm": [56, 140, 34, 104], "r_arm": [192, 140, 34, 104], "l_hand": [50, 212, 36, 34], "r_hand": [198, 212, 36, 34],
	"l_thigh": [102, 252, 38, 92], "r_thigh": [146, 252, 38, 92], "l_shin": [102, 342, 34, 82], "r_shin": [146, 342, 34, 82],
	"l_foot": [94, 398, 48, 24], "r_foot": [154, 398, 48, 24],
}
const FIG := Vector2(24, 56)      # 몸 그림의 왼쪽 위
const GREEN := Color("3f8f4a")
const YELLOW := Color("d9b52e")
const RED := Color("c22a22")
const LIST := Vector2(300, 96)    # 글이 시작하는 자리
const ROW := 38.0

var _over := ""


func _ready() -> void:
	size = Vector2(650, 520)
	position = Vector2(315, 90)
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


## 그 부위의 색
static func part_color(w: Dictionary) -> Color:
	if w.is_empty():
		return GREEN
	var k := clampf(w["sev"] / 60.0, 0.0, 1.0)
	return YELLOW.darkened(0.25 * k) if w["kind"] in ["scratch", "bruise"] else RED.lightened(0.12).lerp(RED.darkened(0.25), k)


## 그 부위가 얼마나 성한지 (0~100)
static func part_pct(w: Dictionary) -> int:
	return 100 if w.is_empty() else clampi(100 - ceili(w["sev"]), 0, 99)


func _percent(r: Rect2, w: Dictionary) -> void:
	var s := "%d%%" % part_pct(w)
	var at := Vector2(r.position.x - 10.0, r.get_center().y + (5.0 if w.is_empty() or not w["band"] else 20.0))
	draw_string_outline(font(), at, s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20.0, 12, 4, Color(0, 0, 0, 0.75))
	text(at, s, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20.0)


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
		var w: Dictionary = player.wounds.get(id, {})
		var col := part_color(w)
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
			draw_circle(drop, 3.0, Color("5a0806"))
		_percent(r, w)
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
		text(r.position + Vector2(10, 23), Body.PARTS[id]["name"], 15, part_color(w).lightened(0.25))
		text(r.position + Vector2(118, 23), Body.describe(w), 14, INK if w["bleed"] > 0.0 else DIM)
	var foot := "다친 곳을 누르면 붕대를 감아요" if player.bandages > 0 else "붕대가 없어요"
	text(Vector2(24, size.y - 18), "%s      가진 붕대 %d" % [foot, player.bandages], 13, DIM)
