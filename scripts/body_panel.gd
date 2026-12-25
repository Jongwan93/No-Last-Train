class_name BodyPanel
extends UiWindow
## 신체 상태 창 (H). 부위마다 색과 %로 보여 주고, 누르면 붕대를 감아요.
## 초록 = 멀쩡함, 노랑 = 긁히거나 멍듦, 빨강 = 찢어지거나 깊이 다침. 심할수록 색이 짙고 %가 낮아요.

## 부위 그림: [가운데 x, 가운데 y, 너비, 높이] (몸 그림 안의 자리, 그릴 때 ZOOM만큼 줄여요)
const SHAPE := {
	"head": [124, 34, 52, 58], "neck": [124, 74, 34, 18], "chest": [124, 118, 88, 66], "belly": [124, 178, 76, 50],
	"l_arm": [56, 140, 34, 104], "r_arm": [192, 140, 34, 104], "l_hand": [50, 212, 36, 34], "r_hand": [198, 212, 36, 34],
	"l_thigh": [102, 252, 38, 92], "r_thigh": [146, 252, 38, 92], "l_shin": [102, 342, 34, 82], "r_shin": [146, 342, 34, 82],
	"l_foot": [94, 398, 48, 24], "r_foot": [154, 398, 48, 24],
}
const FIG := Vector2(-6, 36)      # 몸 그림의 왼쪽 위
const ZOOM := 0.84
const GREEN := Color("3f8f4a")
const YELLOW := Color("d9b52e")
const RED := Color("c22a22")
const LIST := Vector2(202, 54)    # 글이 시작하는 자리
const WIDE := 254.0
const ROW := 27.0
const MOST := 7

var _over := ""
var _picked := ""                 # 고른 부위
var _sure := ""                   # 한 번 더 눌러야 자르는 부위
var _buttons: Array = []          # [Rect2, Callable]


func _ready() -> void:
	id = "body"
	title = "몸 상태"
	home = Vector2(24, 520)
	size = Vector2(468, 412)
	visible = false


func _process(delta: float) -> void:
	super(delta)
	_over = _part_at(get_local_mouse_position()) if visible else ""


func _hurt_parts() -> Array:
	var ids: Array = player.wounds.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return player.wounds[a]["bleed"] * 200.0 + player.wounds[a]["sev"] > player.wounds[b]["bleed"] * 200.0 + player.wounds[b]["sev"])
	return ids


func _part_at(at: Vector2) -> String:
	for part: String in SHAPE:
		if _rect(part).has_point(at):
			return part
	var ids := _hurt_parts()
	for i in mini(ids.size(), MOST):
		if Rect2(LIST + Vector2(0, 46 + i * ROW), Vector2(WIDE, ROW - 3)).has_point(at):
			return ids[i]
	return ""


func _rect(id: String) -> Rect2:
	var s: Array = SHAPE[id]
	return Rect2(FIG + Vector2(s[0] - s[2] * 0.5, s[1] - s[3] * 0.5) * ZOOM, Vector2(s[2], s[3]) * ZOOM)


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			b[1].call()
			return
	var part := _part_at(event.position)
	_sure = ""
	_picked = part
	if part != "" and player.wounds.has(part) and not player.wounds[part]["band"] and player.wounds[part]["kind"] != "bruise":
		player.use_bandage(part)


## 고른 부위에 할 수 있는 일: [글, 하는 일]
func _choices() -> Array:
	var out: Array = []
	if _picked == "":
		return out
	var w: Dictionary = player.wounds.get(_picked, {})
	if not w.is_empty() and w["kind"] != "bruise" and player.stuff.get("disinfect", 0) > 0:
		out.append(["소독하기", func() -> void: player.message.emit(player.vit.clean(_picked))])
	if (w.get("bite", false) or w.get("germ", 0.0) > 30.0) and Vitals.CUTS.has(_picked) and not player.vit.missing.has(_picked):
		out.append(["정말 잘라 내기" if _sure == _picked else "잘라 내기", func() -> void:
			if _sure != _picked:
				_sure = _picked
			else:
				_sure = ""
				player.vit.start_cut(_picked)])
	for id: String in ["hook", "peg"]:
		if player.vit.missing.get(_picked, "x") == "" and player.stuff.get(id, 0) > 0 and _picked.contains("hand" if id == "hook" else "foot"):
			out.append(["%s 달기" % Items.LIST[id]["name"], func() -> void: player.message.emit(player.vit.attach(id))])
	return out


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
	var at := Vector2(r.position.x - 10.0, r.get_center().y + (4.0 if w.is_empty() or not w["band"] else 17.0))
	draw_string_outline(font(), at, s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20.0, 11, 4, Color(0, 0, 0, 0.75))
	text(at, s, 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20.0)


func _condition() -> String:
	var k := player.health / player.max_health()
	if k > 0.92:
		return "몸은 멀쩡하다"
	if k > 0.7:
		return "조금 다쳤지만 괜찮다"
	if k > 0.45:
		return "꽤 다쳤다"
	return "많이 다쳤다. 쉬어야 한다" if k > 0.2 else "당장 쓰러질 것 같다"


func _feelings() -> String:
	var out: Array[String] = []
	for m: Array in player.moods():
		if m[0] in ["breath", "hunger", "load", "leg", "wet", "tired", "germ", "flu", "guts", "fever", "thirst", "heat", "cold", "air", "stench", "belly", "panic", "gloom", "drunk", "dirt", "guilt", "doubt", "proud", "full", "rested", "meds"]:
			out.append(m[2])
	return " · ".join(out) if not out.is_empty() else "숨도 고르고 배도 안 고프다"


func _draw() -> void:
	frame()
	for part: String in SHAPE:
		var r := _rect(part)
		var w: Dictionary = player.wounds.get(part, {})
		if player.vit.missing.has(part):
			var fake: String = player.vit.missing[part]
			box(r, Color("8a7048") if fake != "" else Color(1, 1, 1, 0.06), 6, LINE)
			if fake != "" or part != _picked:
				continue
		var col := part_color(w)
		if player.vit.missing.has(part):
			continue
		if part == _over:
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
	text(LIST, _condition(), 14)
	text(LIST + Vector2(0, 20), _feelings(), 12, DIM, HORIZONTAL_ALIGNMENT_LEFT, WIDE)
	draw_line(LIST + Vector2(0, 32), LIST + Vector2(WIDE, 32), LINE, 1.0)
	var ids := _hurt_parts()
	if ids.is_empty():
		text(LIST + Vector2(0, 62), "다친 곳이 없다", 13, DIM)
	for i in mini(ids.size(), MOST):
		var part: String = ids[i]
		var w: Dictionary = player.wounds[part]
		var r := Rect2(LIST + Vector2(0, 46 + i * ROW), Vector2(WIDE, ROW - 3))
		box(r, Color(1, 1, 1, 0.09 if part == _over else 0.04), 5)
		text(r.position + Vector2(8, 17), Body.PARTS[part]["name"], 13, part_color(w).lightened(0.25))
		text(r.position + Vector2(94, 17), Body.describe(w), 12, INK if w["bleed"] > 0.0 else DIM, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 98)
	_buttons.clear()
	var mouse := get_local_mouse_position()
	var x := LIST.x
	for c: Array in _choices():
		var b := Rect2(x, size.y - 78, 108, 24)
		x += 114.0
		box(b, Color("5a6a4a") if b.has_point(mouse) else Color("3a4234"), 4)
		text(b.position + Vector2(0, 16), c[0], 12, INK, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
		_buttons.append([b, c[1]])
	text(Vector2(LIST.x, size.y - 32), "다친 곳을 누르면 붕대를 감는다" if player.bandages > 0 else "붕대가 없다", 12, DIM)
	text(Vector2(LIST.x, size.y - 14), "가진 붕대 %d" % player.bandages, 12, DIM)
