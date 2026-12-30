class_name Lang
extends RefCounted
## 화면에 나오는 글의 언어. 게임 안의 셈과 저장은 늘 한국어로 하고, 글이 그려지는 순간에만 t()가 영어로 바꿔요.
## 번역은 lang/en*.json: 한국어 → 영어. {0} {1#}은 빈자리(#은 수)예요. tools/lang/extract.py가 게임에서 글을 뽑아 빠진 것을 찾아 줘요.
## 간판처럼 그림에 있는 글씨는 art.gd가 assets/art/sign_en.png의 그림으로 바꿔 써요 (tools/art/english.py).

const LIST := [["ko", "한국어"], ["en", "English"]]
## 낱말 뒤에 붙는 토씨. 빈자리에 "붕대가"처럼 붙어 들어오면 떼고 찾아요
const TAGS: Array[String] = ["에게서", "이랑은", "에서", "에게", "으로", "이랑", "하고", "한테", "까지", "부터", "처럼", "이나", "이다", "은", "는", "이", "가", "을", "를", "과", "와", "로", "의", "에", "도", "만", "랑", "야", "아"]
## 글을 가르는 것들. 앞의 것부터 갈라 봐요
const CUTS: Array[String] = ["← ", "♪ ", " · ", ": ", ". ", "? ", "! ", ", ", " (", ") ", "  ", " / ", " → ", " ▶", "◀ ", " + ", " | ", "\" ", " \"", "·", "/", " "]
const FULL := 8000                # 외워 둘 글의 수

static var id := "ko"
static var watch := false         # 시험에서 번역하지 못한 글을 모아 볼 때
static var missed := {}

static var _whole := {}           # 빈자리가 없는 글
static var _forms: Array[Array] = []      # 빈자리가 있는 글: [가장 긴 토막, 꼴, 영어, 빈자리 번호들, 붙박이 글자 수, 만들어 둔 RegEx]
static var _memo := {}
static var _bits := {}
static var _hangul: RegEx
static var _gaps: RegEx


## 설정에 적힌 말로 바꿔요. 처음 켜는 컴퓨터면 윈도우의 언어를 따라요
static func use(to: String) -> void:
	id = to if to == "en" else "ko"
	_memo.clear()
	if id == "en" and _whole.is_empty():
		_read()
	Art.speak(id)


static func home() -> String:
	return "ko" if OS.get_locale_language() == "ko" else "en"


static func _read() -> void:
	_hangul = RegEx.create_from_string("[가-힣]")
	_gaps = RegEx.create_from_string("\\t| {3,}")
	var gap := RegEx.create_from_string("\\{(\\d+)(#?)\\}")
	for file: String in ["en", "en_names"]:
		var book: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://lang/%s.json" % file))
		if typeof(book) != TYPE_DICTIONARY:
			continue
		for key: String in book:
			if not "{" in key:
				_whole[key] = book[key]
				continue
			var form := "^"
			var from := 0
			var solid := 0
			var best := ""
			var order: Array[int] = []
			for m in gap.search_all(key):
				var bit := key.substr(from, m.get_start() - from)
				form += _plain(bit) + ("([-+]?[\\d.,]*\\d)" if m.get_string(2) == "#" else "(.*?)")
				order.append(int(m.get_string(1)))
				solid += bit.length()
				best = bit if bit.length() > best.length() else best
				from = m.get_end()
			var last := key.substr(from)
			solid += last.length()
			best = last if last.length() > best.length() else best
			_forms.append([best, form + _plain(last) + "$", book[key], order, solid, null])
	_forms.sort_custom(func(a: Array, b: Array) -> bool: return a[4] > b[4])


static func _plain(s: String) -> String:
	var out := ""
	for c in s:
		out += "\\" + c if c in "\\^$.|?*+()[]{}" else c
	return out


## 화면에 그릴 글. 한국어로 두었으면 그대로예요
static func t(s: String) -> String:
	if id == "ko" or s == "":
		return s
	var got: Variant = _memo.get(s)
	if got != null:
		return got
	var out := s
	if _hangul.search(s) != null:
		var rows := s.split("\n")
		for i in rows.size():
			rows[i] = _row(rows[i])
		out = "\n".join(rows)
	if _memo.size() > FULL:
		_memo.clear()
	_memo[s] = out
	return out


## 칸을 띄워 늘어놓은 한 줄 (번호와 글, 이름과 설명)
static func _row(s: String) -> String:
	var out := ""
	var from := 0
	for m in _gaps.search_all(s):
		out += _cell(s.substr(from, m.get_start() - from)) + m.get_string()
		from = m.get_end()
	return out + _cell(s.substr(from))


static func _cell(s: String) -> String:
	var core := s.strip_edges()
	if core == "" or _hangul.search(core) == null:
		return s
	var got := _bit(core, false)
	if not got[1] and watch:
		missed[core] = got[0]
	return s.replace(core, _big(got[0]))


## 첫 글자를 크게
static func _big(s: String) -> String:
	for i in s.length():
		var c := s[i]
		if c.to_upper() != c.to_lower():
			return s.substr(0, i) + c.to_upper() + s.substr(i + 1)
		if not c in " \"'([*✕→▶◀·-":
			break
	return s


## 글 한 토막 → [영어, 모두 옮겼는지]. inner = 빈자리에 들어온 글
static func _bit(s: String, inner: bool, deep := 0) -> Array:
	if _whole.has(s):
		return [_whole[s], true]
	if _hangul.search(s) == null:
		return [s, true]
	if _whole.has(s + "."):
		return [String(_whole[s + "."]).trim_suffix("."), true]
	var key := s + ("\u0001" if inner else "")
	if _bits.has(key):
		return _bits[key]
	if _bits.size() > FULL:
		_bits.clear()
	var out := _find(s, inner, deep)
	_bits[key] = out
	return out


static func _find(s: String, inner: bool, deep: int) -> Array:
	if deep > 6:
		return [_sound(s), false]
	if inner:
		var bare := _untag(s)
		if bare != "" and _whole.has(bare):
			return [_whole[bare], true]
	var near: Array = []
	for f: Array in _forms:
		if f[4] >= s.length() + 1 or f[0] != "" and not f[0] in s:
			continue
		if f[5] == null:
			f[5] = RegEx.create_from_string(f[1])
		var m: RegExMatch = f[5].search(s)
		if m == null:
			continue
		var all := true
		var said: String = f[2]
		var fill := {}
		for i in f[3].size():
			var part := m.get_string(i + 1)
			var got := _bit(part.strip_edges(), true, deep + 1) if part.strip_edges() != "" else ["", true]
			all = all and got[1]
			fill[str(f[3][i])] = got[0]
		said = said.format(fill).replace("  ", " ").strip_edges()
		if all:
			return [said, true]
		if near.is_empty() and f[4] >= 3:
			near = [said, false]
	if " " in s:                                 # 아는 말 둘을 이어 부른 이름 ("못 박은" + "야구방망이", "고철" + 3)
		var gap := s.rfind(" ")
		while gap > 0:
			var front := s.left(gap)
			var back := s.substr(gap + 1)
			if _whole.has(front) and _whole[front] != "":
				var got := _bit(back, inner, deep + 1)
				if got[1]:
					return [_whole[front] + " " + got[0], true]
			elif _whole.has(back):               # "가죽 재킷이" + "넝마가 됐다"
				var got := _bit(_untag(front), true, deep + 1)
				if got[1]:
					return [got[0] + " " + _whole[back], true]
			gap = s.rfind(" ", gap - 1)
	for cut: String in CUTS:                     # 여러 토막을 이어 붙인 글
		if not cut in s:
			continue
		var parts := s.split(cut)
		var all := true
		for i in parts.size():
			if parts[i] == "":
				continue
			var got := _bit(parts[i], inner or cut in [", ", " ", "·", "/"], deep + 1)
			all = all and got[1]
			parts[i] = _big(got[0]) if cut in [". ", "? ", "! ", "  "] else got[0]
		if all and (inner or cut != " "):
			return [cut.join(parts), true]
		if near.is_empty() and (all or cut != " "):
			near = [cut.join(parts), false]
	if s.ends_with(".") or s.ends_with("!") or s.ends_with("?") or s.ends_with("…") or s.ends_with(","):
		var got := _bit(s.left(-1), inner, deep + 1)
		if got[1]:
			return [got[0] + s.right(1), true]
	for pair: String in ["\"\"", "()", "''", "[]", "“”", "‘’"]:
		if s.length() > 2 and s.begins_with(pair[0]) and s.ends_with(pair[1]):
			var core := s.substr(1, s.length() - 2)
			var trim := core.strip_edges()
			var got := _bit(trim, inner, deep + 1)
			return [pair[0] + core.replace(trim, got[0] if pair == "()" else _big(got[0])) + pair[1], got[1]]
	if inner:
		var bare := _untag(s)
		if bare != "" and bare != s:
			var got := _bit(bare, true, deep + 1)
			if got[1]:
				return got
	return near if not near.is_empty() else [_sound(s), false]


## 뒤에 붙은 토씨를 떼요
static func _untag(s: String) -> String:
	for tag in TAGS:
		if s.length() > tag.length() and s.ends_with(tag):
			var bare := s.left(-tag.length())
			if _whole.has(bare):
				return bare
	for tag in TAGS:
		if s.length() > tag.length() + 1 and s.ends_with(tag):
			return s.left(-tag.length())
	return s


const HEAD: Array[String] = ["g", "kk", "n", "d", "tt", "r", "m", "b", "pp", "s", "ss", "", "j", "jj", "ch", "k", "t", "p", "h"]
const BODY: Array[String] = ["a", "ae", "ya", "yae", "eo", "e", "yeo", "ye", "o", "wa", "wae", "oe", "yo", "u", "wo", "we", "wi", "yu", "eu", "ui", "i"]
const TAIL: Array[String] = ["", "k", "k", "k", "n", "n", "n", "t", "l", "k", "m", "l", "l", "l", "p", "l", "m", "p", "p", "t", "t", "ng", "t", "t", "k", "t", "p", "t"]

## 사전에 없는 이름은 소리 나는 대로 (직접 지은 한글 이름)
static func _sound(s: String) -> String:
	var out := ""
	for c in s:
		var n := c.unicode_at(0) - 0xAC00
		out += c if n < 0 or n >= 11172 else HEAD[n / 588] + BODY[n % 588 / 28] + TAIL[n % 28]
	return _big(out)
