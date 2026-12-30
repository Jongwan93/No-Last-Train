class_name BodyPanel
extends UiWindow
## 신체 상태 창 (H). 모형에는 색만 칠하고, 부위마다 얼마나 성한지는 오른쪽에 %로 적어요. 다친 곳을 누르면 붕대를 감아요.
## 초록 = 멀쩡함, 노랑 = 긁히거나 멍듦, 빨강 = 찢어지거나 깊이 다침. 심할수록 색이 짙고 %가 낮아요.

const FOOT := Vector2(122, 446)   # 모형이 선 자리
const ZOOM := 0.43
const GREEN := Color("5db868")
const YELLOW := Color("ecc63c")
const RED := Color("d83a30")
const LIST := Vector2(244, 54)    # 글이 시작하는 자리
const WIDE := 344.0
const ROW := 22.0
const TOP := 42.0                 # LIST에서 첫 줄까지

var _over := ""
var _picked := ""                 # 고른 부위
var _sure := ""                   # 한 번 더 눌러야 자르는 부위
var _buttons: Array = []          # [Rect2, Callable]


func _ready() -> void:
	id = "body"
	title = "몸 상태"
	home = Vector2(24, 600)
	size = Vector2(602, 474)
	visible = false


func _process(delta: float) -> void:
	super(delta)
	_over = _part_at(get_local_mouse_position()) if visible else ""


func _row(i: int) -> Rect2:
	return Rect2(LIST + Vector2(-6, TOP + i * ROW), Vector2(WIDE + 6, ROW - 1))


func _part_at(at: Vector2) -> String:
	for i in Body.PARTS.size():
		if _row(i).has_point(at):
			return Body.PARTS.keys()[i]
	return Figure.part_at(at, FOOT, ZOOM)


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
	if not w.is_empty() and w["kind"] != "bruise" and player.stuff.get("disinfect", 0) + player.stuff.get("poultice", 0) > 0:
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
	box(Rect2(10, 38, 222, size.y - 48), Color(0, 0, 0, 0.28), 6)
	for part: String in Body.PARTS:
		_draw_part(part)
	text(LIST, _condition(), 17)
	text(LIST + Vector2(0, 22), _feelings(), 14, DIM, HORIZONTAL_ALIGNMENT_LEFT, WIDE)
	draw_line(LIST + Vector2(0, 34), LIST + Vector2(WIDE, 34), LINE, 1.0)
	for i in Body.PARTS.size():
		_draw_row(i, Body.PARTS.keys()[i])
	_buttons.clear()
	var mouse := get_local_mouse_position()
	var x := LIST.x
	for c: Array in _choices():
		var b := Rect2(x, size.y - 66, 110, 26)
		x += 116.0
		box(b, Color("5a6a4a") if b.has_point(mouse) else Color("3a4234"), 4)
		text(b.position + Vector2(0, 18), c[0], 14, INK, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
		_buttons.append([b, c[1]])
	text(Vector2(LIST.x, size.y - 16), "다친 곳을 누르면 붕대를 감는다" if player.bandages > 0 else "붕대가 없다", 14, DIM)
	text(Vector2(LIST.x, size.y - 16), "붕대 %d" % player.bandages, 14, INK, HORIZONTAL_ALIGNMENT_RIGHT, WIDE)


## 모형의 한 부위: 색과, 감은 붕대나 흐르는 피
func _draw_part(part: String) -> void:
	var w: Dictionary = player.wounds.get(part, {})
	var s := Figure.spot(part, FOOT, ZOOM)
	if player.vit.missing.has(part):
		# 잘라 낸 곳은 자취만, 의수와 의족은 나무색
		Figure.doll(self, part, FOOT, ZOOM, Color("a8845a") if player.vit.missing[part] != "" else Color(1, 1, 1, 0.1 if part != _over and part != _picked else 0.2))
		return
	var col := part_color(w)
	Figure.doll(self, part, FOOT, ZOOM, col.lightened(0.35) if part == _over else col)
	if w.is_empty():
		return
	if w["band"]:
		draw_set_transform(s[0], s[2])
		for dy: float in ([-6.0, 0.0, 6.0] if s[1] > 20.0 else [-3.0, 3.0]):
			box(Rect2(-s[1] - 1.0, dy - 3.5, s[1] * 2.0 + 2.0, 6.5), Color("ece6d6"), 2, Color("a8a08c"))
		draw_set_transform(Vector2.ZERO)
	elif w["bleed"] > 0.0:
		draw_circle(s[0] + Vector2(0, fmod(Time.get_ticks_msec() * 0.012, 14.0)), 3.0, Color("5a0806"))


## 오른쪽의 한 줄: 이름, 어떻게 다쳤는지, 얼마나 성한지
func _draw_row(i: int, part: String) -> void:
	var r := _row(i)
	var w: Dictionary = player.wounds.get(part, {})
	var gone: bool = player.vit.missing.has(part)
	if part == _over or part == _picked:
		box(r, Color(1, 1, 1, 0.14 if part == _over else 0.08), 4)
	var y := r.position.y + 16.0
	text(Vector2(LIST.x, y), Body.PARTS[part]["name"], 15, INK if not w.is_empty() or part == _over else DIM)
	var note: String = "" if w.is_empty() else Body.describe(w)
	if gone and note == "":
		note = Items.LIST[player.vit.missing[part]]["name"] if player.vit.missing[part] != "" else "없다"
	text(Vector2(LIST.x + 104, y), note, 14, INK if not w.is_empty() and w["bleed"] > 0.0 else DIM, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 156)
	text(Vector2(LIST.x, y), "—" if gone else "%d%%" % part_pct(w), 16, DIM if gone else part_color(w).lightened(0.2), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 4)
