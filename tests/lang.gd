extends "res://tests/survival.gd"
## 영어로 보기 (lang.gd, lang/*.json, tools/art/english.py)
func run() -> void:
	await process_frame
	call(OS.get_cmdline_user_args()[0])
func hangul(s: String) -> bool:
	for c in s: if c.unicode_at(0) >= 0xAC00 and c.unicode_at(0) <= 0xD7A3: return true
	return false
## 묶음 속의 글을 모두 옮겨 봐요 (못 옮긴 것은 Lang.missed에 쌓여요)
func read_all(what: Variant) -> void:
	if what is Dictionary: read_all(what.values())
	elif what is Array: for one in what: read_all(one)
	elif what is String and hangul(what): Lang.t(what)
## 옮긴 글: 이어 붙인 이름, 수, 토씨, 사전에 없는 이름
func words() -> void:
	ok(Lang.id == "ko" and Lang.t("붕대") == "붕대", "korean stays as it is")
	Lang.use("en"); Lang.watch = true
	var want := {"붕대": "Bandage", "못 박은 야구방망이": "Nailed baseball bat", "통조림이 없다": "No canned food.", "Esc   이어서 하기": "Esc   Resume", "애쉬포드 야구장": "Ashford ballpark", "3 / 5": "3 / 5"}
	for k: String in want: ok(Lang.t(k) == want[k], "%s → %s" % [k, Lang.t(k)])
	Lang.watch = false; ok(Lang.t("홍길동") == "Honggildong", "a name made up by the player"); Lang.watch = true
	for k in ["못 박은 야구방망이가 됐다", "야구방망이 (테이프)", "고철 3", "가죽 재킷이 넝마가 됐다"]: ok(not hangul(Lang.t(k)) and Lang.missed.is_empty(), "%s → %s" % [k, Lang.t(k)])
	var bad := []; var n := 0
	for list: Dictionary in [Gear.WEAPONS, Items.LIST, Gear.ARMORS]: for id in list: n += 1; Lang.t(list[id]["name"])
	bad = Lang.missed.keys(); ok(n > 200 and bad.is_empty(), "%d names of things %s" % [n, bad.slice(0, 8)])
	for row in StartScreen.NAME.split("\n"): ok(not hangul(Lang.t(row)), "title: " + Lang.t(row))
	for part in [Guide.JOBS.values(), Guide.LESSONS, Guide.TINTS, Guide.MODES]: read_all(part)
	for k in Keys.NAMES: Lang.t(Keys.NAMES[k])
	ok(Lang.missed.is_empty(), "the help text %s" % [Lang.missed.keys().slice(0, 3)])
	var t := Time.get_ticks_usec(); for i in 200: Lang.t("처음 보는 글 %d번" % i)
	ok(Time.get_ticks_usec() - t < 400000, "a new line takes %.2f ms" % ((Time.get_ticks_usec() - t) / 200000.0))
	Lang.use("ko"); ok(Lang.t("붕대") == "붕대", "and back to korean"); print("DONE words FAILS ", fails); quit(fails)
## 간판 그림도 바뀌고, 되돌리면 그대로인지
func signs() -> void:
	if not Art.ready() or Art._english.is_empty(): print("PASS no art here\nDONE signs FAILS 0"); quit(0); return
	var before: Dictionary = Art._at.duplicate(); Lang.use("en"); var n := 0
	for id in Art._english: if Art._at.has(id) and Art._at[id][0].x >= 30.0: n += 1
	ok(n > 900 and n == Art._english.size(), "%d english signs" % n); ok(Art.sheet_of(Art._at[Art._english.keys()[0]])[0] == Art.words, "on their own sheet")
	Lang.use("ko"); ok(Art._at == before, "korean signs come back"); print("DONE signs FAILS ", fails); quit(fails)
## 설정과 멈춤 창에서 바꾸고, 다시 켜도 남는지
func setting() -> void:
	var m = boot(); await wait(0.5); Difficulty.next_lang(); m.speak(); ok(Lang.id == "en" and Lang.t(m.hud.guide.title) == "Controls and tips", "the window of keys turns to english")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json")); ok(d["lang"] == "en", "written down"); Difficulty.lang = ""; Difficulty.load_settings(); ok(Difficulty.lang == "en", "and read again")
	Difficulty.next_lang(); m.speak(); ok(Lang.id == "ko" and Lang.t(m.hud.guide.title) == m.hud.guide.title, "and back"); print("DONE setting FAILS ", fails); quit(fails)
