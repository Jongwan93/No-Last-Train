class_name Difficulty
extends RefCounted
## 난이도 설정. 게임 안에서 F2로 열어 숫자를 바꿔요.
## 저장 파일과 따로 user://settings.json에 적혀서, 새 게임을 시작해도 유지돼요.

const PATH := "user://settings.json"

static var zombie_count := 70     # 좀비 밀도. 도시 구역(64칸) 하나에 이 수의 5분의 1쯤이 있어요 (도심은 더 많고 야외는 거의 없어요)
static var runner_pct := 40       # 보통 좀비 중 뛰는 놈의 비율(%). 나머지는 걷는 것보다 느리게 어슬렁거려요
static var special_pct := 15      # 특수 좀비(기는 놈, 덩치)의 비율(%)
static var raid_pct := 100        # 밤 습격 규모(%). 100이 기본
static var loot_pct := 100        # 물자 양(%). 가구에 물건이 남아 있을 비율에 곱해요. 아직 안 가 본 곳부터 바뀌어요

static var infect_pct := 100      # 물려서 병이 옮을 위험(%). 0이면 아무도 안 옮아요

static var volume := 80           # 소리 크기(%). Esc 창에서 바꿔요
static var bgm := 70              # 배경음악 크기(%)
static var fullscreen := false
static var lang := ""             # 화면의 언어 (lang.gd). 비었으면 컴퓨터의 언어를 따라요
static var ui_pct := 100          # 보조창 크기(%). Esc 창에서 바꿔요
static var windows := {}          # 보조창 이름 → 끌어다 놓은 자리 [x, y]
static var show_goals := true     # 수첩에 첫 목표를 적어 둘지
static var hard := true           # 어려운 선택이 생기는지 (choices.gd)
static var choices := {}          # 그 가운데 꺼 둔 것: 이름표 → false
static var kids_turn := true      # 아이도 물리면 변하는지, 아이와 갓난아이 좀비가 나오는지
static var show_hints := false    # 할 수 있는 일을 화면 아래에 글로 알려 줄지 (처음 배울 때만 켜세요)


## 새로 시작할 때 고르는 세 가지. 숫자를 하나씩 바꾸려면 게임 안에서 F2
const PRESETS: Array[Dictionary] = [
	{"name": "느긋하게", "desc": "좀비가 적고 대부분 느리다. 뒤지면 물건도 잘 나온다.", "set": [40, 10, 5, 50, 150, 50]},
	{"name": "보통", "desc": "뛰는 좀비가 섞여 있고, 시끄럽게 굴면 밤이 힘들다.", "set": [70, 40, 15, 100, 100, 100]},
	{"name": "험하게", "desc": "좀비가 많고 거의 다 뛴다. 먹을 것도 드물다.", "set": [120, 70, 25, 150, 75, 150]},
]


static func numbers() -> Dictionary:
	return {"set": [zombie_count, runner_pct, special_pct, raid_pct, loot_pct, infect_pct]}


## 지금 숫자가 위의 몇 번째와 같은지. 따로 맞춘 것이면 -1
static func preset() -> int:
	for i in PRESETS.size():
		if PRESETS[i]["set"] == numbers()["set"]:
			return i
	return -1


static func use(p: Dictionary) -> void:
	var n: Array = p["set"]
	zombie_count = n[0]
	runner_pct = n[1]
	special_pct = n[2]
	raid_pct = n[3]
	loot_pct = n[4]
	infect_pct = n[5]
	save_settings()


static func load_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return
	zombie_count = clampi(int(d.get("zombie_count", zombie_count)), 10, 300)
	runner_pct = clampi(int(d.get("runner_pct", runner_pct)), 0, 100)
	special_pct = clampi(int(d.get("special_pct", special_pct)), 0, 60)
	raid_pct = clampi(int(d.get("raid_pct", raid_pct)), 0, 400)
	loot_pct = clampi(int(d.get("loot_pct", loot_pct)), 25, 200)
	infect_pct = clampi(int(d.get("infect_pct", infect_pct)), 0, 200)
	volume = clampi(int(d.get("volume", volume)), 0, 100)
	bgm = clampi(int(d.get("bgm", bgm)), 0, 100)
	fullscreen = bool(d.get("fullscreen", fullscreen))
	lang = String(d.get("lang", lang))
	ui_pct = clampi(int(d.get("ui_pct", ui_pct)), 80, 160)
	var spots: Variant = d.get("windows", {})
	windows.clear()
	if typeof(spots) == TYPE_DICTIONARY:
		for id: String in spots:
			if typeof(spots[id]) == TYPE_ARRAY and spots[id].size() == 2:
				windows[id] = [float(spots[id][0]), float(spots[id][1])]
	Keys.restore(d.get("keys", {}))
	show_goals = bool(d.get("show_goals", show_goals))
	show_hints = bool(d.get("show_hints", show_hints))
	hard = bool(d.get("hard", hard))
	kids_turn = bool(d.get("kids_turn", kids_turn))
	var off: Variant = d.get("choices", {})
	choices.clear()
	if typeof(off) == TYPE_DICTIONARY:
		for id: String in off:
			choices[id] = bool(off[id])


static func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"zombie_count": zombie_count, "runner_pct": runner_pct,
		"special_pct": special_pct, "raid_pct": raid_pct, "loot_pct": loot_pct, "infect_pct": infect_pct,
		"volume": volume, "bgm": bgm, "fullscreen": fullscreen, "lang": lang, "ui_pct": ui_pct, "windows": windows, "keys": Keys.saved(), "show_goals": show_goals, "show_hints": show_hints, "hard": hard, "kids_turn": kids_turn, "choices": choices,
	}))
	f.close()


## 화면의 언어를 다음 것으로
static func next_lang() -> void:
	lang = "ko" if Lang.id == "en" else "en"
	Lang.use(lang)
	save_settings()


## 어려운 선택을 켜고 꺼요. id를 비우면 전부. 하나를 켜면 전체도 켜져요
static func flip_choice(id := "") -> void:
	if id == "":
		hard = not hard
	else:
		choices[id] = not (hard and bool(choices.get(id, true)))
		if choices[id] and not hard:
			hard = true
			for e: Array in Choices.LIST:
				choices[e[0]] = e[0] == id
	save_settings()


static func choices_text() -> String:
	var on := Choices.LIST.filter(func(e: Array) -> bool: return Choices.allowed(e[0])).size()
	return "끔" if on == 0 else ("켬" if on == Choices.LIST.size() else "%d가지" % on)


## 난이도 창에서 번호를 눌렀을 때. 홀수 번호는 줄이고 짝수 번호는 늘려요.
static func handle_key(n: int) -> bool:
	match n:
		1: zombie_count = maxi(10, zombie_count - 10)
		2: zombie_count = mini(300, zombie_count + 10)
		3: runner_pct = maxi(0, runner_pct - 10)
		4: runner_pct = mini(100, runner_pct + 10)
		5: special_pct = maxi(0, special_pct - 5)
		6: special_pct = mini(60, special_pct + 5)
		7: raid_pct = maxi(0, raid_pct - 25)
		8: raid_pct = mini(400, raid_pct + 25)
		9: loot_pct = maxi(25, loot_pct - 25)
		0: loot_pct = mini(200, loot_pct + 25)
		_: return false
	save_settings()
	return true


## C키: 감염 위험을 차례로 바꿔요
static func next_infect() -> void:
	var steps: Array[int] = [0, 50, 100, 150, 200]
	infect_pct = steps[(steps.find(infect_pct) + 1) % steps.size()]
	save_settings()


static func menu_text() -> String:
	return "\n".join([
		"난이도      (바꾸면 바로 적용되고 저장된다)", "",
		"  1 ◀  좀비 수  %d마리  ▶ 2" % zombie_count,
		"        좀비 밀도 (10 ~ 300). 도시 구역 하나에 이 수의 5분의 1쯤.",
		"        도심은 더 많고, 숲과 들에는 거의 없다", "",
		"  3 ◀  뛰는 좀비  %d%%  ▶ 4" % runner_pct,
		"        보통 좀비 중 달려오는 놈의 비율.",
		"        나머지는 내가 걷는 것보다 느리다", "",
		"  5 ◀  특수 좀비  %d%%  ▶ 6" % special_pct,
		"        기는 놈과 덩치. 시작 지점에서 멀수록 많고,",
		"        밤 습격에는 이 비율의 세 배가 섞인다", "",
		"  7 ◀  밤 습격 규모  %d%%  ▶ 8" % raid_pct,
		"        0%로 두면 밤에 습격이 없다", "",
		"  9 ◀  물자 양  %d%%  ▶ 0" % loot_pct,
		"        뒤졌을 때 물건이 남아 있을 비율. 이미 뒤진 동네는 그대로고,",
		"        처음 가는 곳부터 바뀐다", "",
		"  C   감염 위험  %d%%" % infect_pct,
		"        좀비에게 물렸을 때 병이 옮을 위험. 0%로 두면 아무도 안 옮는다", "",
		"F2: 닫기",
	])
