class_name Keys
extends RefCounted
## 글쇠와 마우스 단추가 맡은 일. 게임은 늘 처음 글쇠(E, F, 왼쪽 클릭 ...)로 일을 부르고, 손으로 누른 것을 여기서 그 일로 바꿔요.
## 바꿀 때는 두 글쇠의 일을 맞바꿔요. 그래서 겹치거나 사라지는 일이 없어요. 바꾼 것은 user://settings.json에 적혀요.
## 마우스 단추는 음수예요 (-1 왼쪽, -2 오른쪽, -3 휠 누르기, -8과 -9 옆 단추).

const ATTACK := -MOUSE_BUTTON_LEFT
const AIM := -MOUSE_BUTTON_RIGHT
const WHEEL := -MOUSE_BUTTON_WHEEL_UP
## 못 바꾸는 것: 창에서 고르는 숫자와 화살표, 창을 닫는 Esc, 이 창을 여는 F1, 휠
const FIXED: Array[int] = [KEY_ESCAPE, KEY_F1, KEY_ENTER, KEY_KP_ENTER, KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_META, WHEEL, -MOUSE_BUTTON_WHEEL_DOWN, -MOUSE_BUTTON_WHEEL_LEFT, -MOUSE_BUTTON_WHEEL_RIGHT, 0]
const NAMES := {
	KEY_QUOTELEFT: "`", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
	KEY_ESCAPE: "Esc", KEY_BACKSPACE: "Back", KEY_CAPSLOCK: "Caps", KEY_META: "Win", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
	ATTACK: "왼쪽 클릭", AIM: "오른쪽 클릭", -MOUSE_BUTTON_MIDDLE: "휠 누르기", -MOUSE_BUTTON_XBUTTON1: "옆 단추 1", -MOUSE_BUTTON_XBUTTON2: "옆 단추 2", WHEEL: "휠",
}

static var _job := {}             # 누르는 글쇠 → 맡은 일. 처음 그대로인 것은 안 적혀 있어요
static var _key := {}             # 맡은 일 → 누르는 글쇠
static var _said := {}
static var _finds: Array[RegEx] = []


## 이 글쇠가 맡은 일
static func job(key: int) -> int:
	return _job.get(key, key)


## 이 일을 하려면 누를 글쇠
static func key(what: int) -> int:
	return _key.get(what, what)


## 손으로 누르는 글쇠의 번호 (글쇠도 단추도 아니면 0)
static func raw(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0


## 방금 누른 것이 맡은 일. 누르고 있어서 되풀이되는 것과 떼는 것은 0
static func hit(event: InputEvent) -> int:
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed or event.is_echo():
		return 0
	return job(raw(event))


## 그 일을 맡은 글쇠를 누르고 있는지
static func down(what: int) -> bool:
	var k := key(what)
	return Input.is_physical_key_pressed(k) if k > 0 else Input.is_mouse_button_pressed(-k)


## 그 일을 맡은 글쇠를 누른 것과 똑같은 신호 (글로 된 창의 줄을 눌렀을 때)
static func press(what: int, shift := false) -> InputEvent:
	var k := key(what)
	var e: InputEvent
	if k > 0:
		e = InputEventKey.new()
		e.physical_keycode = k
	else:
		e = InputEventMouseButton.new()
		e.button_index = -k
	e.pressed = true
	e.shift_pressed = shift
	return e


static func fixed(k: int) -> bool:
	return k in FIXED


## 두 글쇠의 일을 맞바꿔요. 못 바꾸는 글쇠면 false
static func swap(a: int, b: int) -> bool:
	if a == b or fixed(a) or fixed(b):
		return false
	var ja := job(a)
	var jb := job(b)
	_put(a, jb)
	_put(b, ja)
	_said.clear()
	return true


static func _put(k: int, what: int) -> void:
	if k == what:
		_job.erase(k)
		_key.erase(what)
	else:
		_job[k] = what
		_key[what] = k


static func reset() -> void:
	_job.clear()
	_key.clear()
	_said.clear()


static func changed() -> bool:
	return not _job.is_empty()


## 설정 파일에 적을 것: 누르는 글쇠 → 맡은 일
static func saved() -> Dictionary:
	var out := {}
	for k: int in _job:
		out[str(k)] = _job[k]
	return out


## 설정 파일에서 읽어요. 짝이 안 맞으면(손으로 고친 파일) 처음대로 두어요
static func restore(d: Variant) -> void:
	reset()
	if typeof(d) != TYPE_DICTIONARY:
		return
	for k: String in d:
		_put(int(k), int(d[k]))
	for k: int in _job.keys():
		if fixed(k) or fixed(_job[k]) or _key.get(_job[k], 0) != k or not _job.has(_job[k]):
			reset()
			return


static func name(k: int) -> String:
	if NAMES.has(k):
		return NAMES[k]
	return OS.get_keycode_string(k)


## 글 속의 글쇠 이름을 지금 글쇠로: "E: 문 열기" → "G: 문 열기". 안 바꿨으면 그대로예요
static func say(s: String) -> String:
	if _job.is_empty() or s == "":
		return s
	if _said.has(s):
		return _said[s]
	if _finds.is_empty():
		var one := "(Tab|Shift|Space|F[2346]|[A-Z])"
		_finds = [
			RegEx.create_from_string("(?<![A-Za-z0-9가-힣_'])" + one + "(?=: |, [A-Z]: |를|을|로 |로$|나 | {2,}|\\)|\\+)"),
			RegEx.create_from_string("(?:(?<=[Pp]ress )|(?<=[Hh]old )|(?<=[Ww]ith )|(?<=[Uu]se ))" + one + "(?![A-Za-z0-9'])(?=[ .,:;)]|$)"),
			RegEx.create_from_string("(왼쪽 클릭|오른쪽 클릭|오른쪽 버튼|왼쪽 버튼|[Ll]eft[- ]click|[Rr]ight[- ]click)"),
		]
	var spots := {}
	for find in _finds:
		for m in find.search_all(s):
			spots[m.get_start(1)] = m.get_string(1)
	var order := spots.keys()
	order.sort()
	var out := ""
	var from := 0
	for at: int in order:
		var was: String = spots[at]
		if at < from:
			continue
		out += s.substr(from, at - from)
		from = at + was.length()
		var what := _code(was)
		out += was if key(what) == what else Lang.t(name(key(what)))
	out += s.substr(from)
	if _said.size() > 4000:
		_said.clear()
	_said[s] = out
	return out


static func _code(word: String) -> int:
	match word:
		"Tab": return KEY_TAB
		"Shift": return KEY_SHIFT
		"Space": return KEY_SPACE
	if word.length() == 1:
		return word.unicode_at(0)
	if word.begins_with("F") and word.length() == 2:
		return KEY_F1 + int(word[1]) - 1
	return ATTACK if word.begins_with("왼쪽") or word.to_lower().begins_with("left") else AIM
