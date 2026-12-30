class_name Farm
extends RefCounted
## 농사: 텃밭(시설 "P") 한 칸에 씨를 심고, 물과 거름을 주고, 벌레를 잡고, 거둬요.
## 자라는 것은 때로 셈해요. 멀리 떠나 있어도 돌아와서 보면 그동안 온 비와 지나간 철만큼 자라 있거나 말라 있어요.
## 철이 안 맞으면 더디고, 서리가 내리면 얼어 죽어요. 비닐을 덮으면 겨울에도 자라지만 비를 못 맞아요.

const DAY := 7200.0
## seasons = 제철(0 봄 ~ 3 겨울), days = 다 자라는 날수, give와 n = 거두는 것, again = 몇 번 더 열리는지, hardy = 서리를 견뎌요
const CROPS := {
	"radish": {"name": "무", "seasons": [0, 1, 2], "days": 2.0, "give": "veg", "n": 3},
	"spinach": {"name": "시금치", "seasons": [0, 2, 3], "days": 2.5, "give": "veg", "n": 3, "hardy": true},
	"carrot": {"name": "당근", "seasons": [1, 2], "days": 3.0, "give": "veg", "n": 4},
	"cabbage": {"name": "배추", "seasons": [0, 2], "days": 4.0, "give": "veg", "n": 6, "hardy": true},
	"potato": {"name": "감자", "seasons": [0, 2], "days": 4.0, "give": "potato", "n": 5},
	"tomato": {"name": "토마토", "seasons": [1], "days": 3.5, "give": "veg", "n": 4, "again": 2},
	"corn": {"name": "옥수수", "seasons": [1], "days": 5.0, "give": "corn", "n": 5},
	"strawberry": {"name": "딸기", "seasons": [0, 1], "days": 3.0, "give": "fruit", "n": 3, "again": 3},
	"pumpkin": {"name": "호박", "seasons": [1, 2], "days": 6.0, "give": "pumpkin", "n": 3},
	"wheat": {"name": "밀", "seasons": [0, 2], "days": 5.0, "give": "grain", "n": 4, "hardy": true},
}
const SEASONS: Array[String] = ["봄", "여름", "가을", "겨울"]
const BLANK := {"type": "P", "ready": 0, "crop": "", "grow": 0.0, "wet": 0.4, "feed": 0.0, "pest": 0.0, "safe": 0.0, "vigor": 1.0,
	"cuts": 0, "dead": false, "cover": false, "crow": false, "at": 0.0}
const COVER := {"plank": 2, "wire": 1, "vinyl": 1}
const CROW := {"plank": 2, "bandage": 1}
const STEP := 600.0
const LONGEST := 40.0             # 아무리 오래 비워도 이만큼(날)만 되짚어요
const REACH := 5                  # 물뿌리개를 채울 물이 이만큼(칸) 안에 있어야 해요
const BUGS := 0.2                 # 하루에 벌레가 꼬일 확률
const PECK := 0.4                 # 다 익은 것을 하루에 하나씩 새가 쪼아 갈 확률
const FEEDS: Array[String] = ["compost", "fertilizer"]


## 심을 수 있는 씨앗: "seed:무" 꼴의 물건 이름 → 작물
static func crop_of(item: String) -> String:
	return item.trim_prefix("seed_") if item.begins_with("seed_") and CROPS.has(item.trim_prefix("seed_")) else ""


static func seasons_of(crop: String) -> String:
	return ", ".join(CROPS[crop]["seasons"].map(func(s: int) -> String: return SEASONS[s]))


# ---------------------------------------------------------------- 자라기

## until까지 셈해요. hens = 가까이에 닭이 있는지 (벌레를 쪼아 먹어요)
static func grow(world: WorldMap, cell: Vector2i, f: Dictionary, until: float, hens := false) -> void:
	var at: float = f["at"]
	if at <= 0.0:
		f["at"] = until
	if at <= 0.0 or at > until:
		return
	at = maxf(at, until - LONGEST * DAY)
	while until - at >= 1.0:
		var dt := minf(STEP, until - at)
		_step(world, cell, f, at, dt, hens)
		at += dt
	f["at"] = until


static func _step(world: WorldMap, cell: Vector2i, f: Dictionary, at: float, dt: float, hens: bool) -> void:
	var day := floori(at / DAY) + 1
	var season := DayCycle.season_of(day)
	var days := dt / DAY
	f["wet"] = maxf(0.0, f["wet"] - days * [0.6, 0.95, 0.6, 0.35][season] * (0.7 if f["cover"] else 1.0))
	if not f["cover"]:
		f["wet"] = minf(1.0, f["wet"] + Weather.rain_at(at, world.seed) * dt / 500.0)
	var crop: String = f["crop"]
	if crop == "" or f["dead"]:
		return
	var c: Dictionary = CROPS[crop]
	var fits: bool = season in c["seasons"]
	var frost: bool = season == 3 and not f["cover"] and not c.get("hardy", false)
	# 벌레. 겨울에는 없고, 닭이 돌아다니면 못 꼬여요
	var h := Region._hash(day * 71 + cell.x * 13, cell.y * 29 + world.seed % 9973) % 1000
	if hens:
		f["pest"] = maxf(0.0, f["pest"] - days * 3.0)
	elif f["pest"] > 0.0:
		f["pest"] = 0.0 if season == 3 else minf(1.0, f["pest"] + days * 0.8)
	elif season != 3 and at > f["safe"] and h < BUGS * 1000.0 and fmod(at, DAY) < STEP:
		f["pest"] = 0.15
	# 기운: 마르거나 얼거나 벌레가 끓으면 빠지고, 잘 지내면 돌아와요
	var harm: float = (1.0 / 1.5 if f["wet"] <= 0.0 else 0.0) + (2.0 if frost else 0.0) + f["pest"] * 0.3
	f["vigor"] = clampf(f["vigor"] + days * (0.4 if harm <= 0.0 else -harm), 0.0, 1.0)
	if f["vigor"] <= 0.0:
		f["dead"] = true
		f["ready"] = 0
		return
	if f["grow"] >= 1.0:
		# 다 익었어요. 새가 하나씩 물어 가요
		if not f["crow"] and not f["cover"] and season != 3 and int(f["ready"]) > 0 and fmod(at, DAY) < STEP and (h * 7) % 1000 < PECK * 1000.0:
			f["ready"] -= 1
			if f["ready"] <= 0:
				spent(f)
		return
	if f["wet"] <= 0.0 or frost:
		return
	var k: float = (1.0 if fits else (0.8 if f["cover"] else 0.4)) * (0.65 if season == 3 else 1.0) * (1.0 - 0.6 * f["pest"])
	if f["feed"] > 0.0:
		k *= 1.35
		f["feed"] = maxf(0.0, f["feed"] - days / 4.0)
	f["grow"] = minf(1.0, f["grow"] + days / c["days"] * k)
	if f["grow"] >= 1.0:
		f["ready"] = mini(int(f["ready"]) + maxi(1, roundi(c["n"] * (0.4 + 0.6 * f["vigor"]) * (1.25 if f["feed"] > 0.0 else 1.0))), 9)


## 다 거뒀어요. 또 열리는 것은 줄기가 남고, 아니면 빈 밭이 돼요. 자라는 중이면 주민이 거둬 둔 것만 가져간 거예요
static func spent(f: Dictionary) -> void:
	f["ready"] = 0
	if f["crop"] != "" and f["grow"] < 1.0:
		return
	var c: Dictionary = CROPS.get(f["crop"], {})
	if int(f["cuts"]) < c.get("again", 0):
		f["cuts"] += 1
		f["grow"] = 0.6
	else:
		clear(f)


static func clear(f: Dictionary) -> void:
	f.merge({"crop": "", "grow": 0.0, "ready": 0, "cuts": 0, "dead": false, "pest": 0.0, "vigor": 1.0}, true)


static func sow(f: Dictionary, crop: String, kept := 0) -> void:
	clear(f)
	f["ready"] = kept
	f["crop"] = crop


## 거점의 주민이 아침마다 밭을 돌봐요: 물을 주고, 벌레를 잡고, 놀리는 밭에 씨를 뿌려요. 겨울에는 덮어 둔 밭만
static func tend(f: Dictionary, season: int) -> void:
	f["wet"] = 1.0
	f["pest"] = 0.0
	if f["dead"]:
		clear(f)
	elif f["crop"] in ["radish", "spinach"] and f["grow"] >= 1.0:
		var kept: int = f["ready"]                  # 거둬서 밭머리에 쌓아 두고 다시 심어요
		clear(f)
		f["ready"] = kept
	if f["crop"] == "" and (season != 3 or f["cover"]):
		sow(f, "spinach" if season == 3 else "radish", int(f["ready"]))


## 큰물에 잠기거나 무언가가 짓밟았을 때
static func drown(f: Dictionary) -> bool:
	if f["crop"] == "" or f["dead"]:
		var had: bool = int(f["ready"]) > 0
		f["ready"] = 0
		return had
	f["dead"] = true
	f["ready"] = 0
	return true


# ---------------------------------------------------------------- 물

## 밭에서 가까운 물: 빗물통의 칸, 물가면 (-1, -1), 없으면 null
static func water_by(home: Homestead, cell: Vector2i) -> Variant:
	var world := home.world
	for r in range(0, REACH + 1):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var c := cell + Vector2i(x, y)
				if world.tile_at(c) == "~":
					return Vector2i(-1, -1)
				if world.facilities.get(c, {}).get("type", "") == "V" and home.barrel(world.facilities[c]) >= 1.0:
					return c
	return null


## 물뿌리개가 있으면 가까운 물을 길어 둘레의 밭까지 적시고, 없으면 병에 든 물을 한 병 부어요. 뿌린 밭의 수
static func water(home: Homestead, cell: Vector2i) -> int:
	var p := home.player
	var world := home.world
	var from: Variant = water_by(home, cell) if p.get_item("wateringcan") > 0 else null
	if from != null:
		var n := 0
		for y in range(-1, 2):
			for x in range(-1, 2):
				var c := cell + Vector2i(x, y)
				var f: Dictionary = world.facilities.get(c, {})
				if f.get("type", "") != "P" or f["wet"] > 0.92:
					continue
				if from.x >= 0:
					if world.facilities[from]["water"] < 1.0:
						break
					home._draw_water("V", from, 1)
				f["wet"] = 1.0
				world.touch(c)
				n += 1
		return n
	for id: String in ["rawwater", "water"]:
		if p.get_item(id) > 0:
			p.add_item(id, -1)
			p.add_item("bottle", 1)
			world.facilities[cell]["wet"] = 1.0
			world.touch(cell)
			return 1
	return 0


# ---------------------------------------------------------------- 보이는 것

## 다가섰을 때 한마디
static func word(f: Dictionary) -> String:
	var crop: String = f["crop"]
	if crop == "":
		return "텃밭 (거둘 것이 있다)" if int(f["ready"]) > 0 else "빈 텃밭"
	var name: String = CROPS[crop]["name"]
	if f["dead"]:
		return "말라 죽은 %s" % name
	return "%s밭%s" % [name, " (다 익었다)" if f["grow"] >= 1.0 else ""]


static func state(f: Dictionary, season: int) -> Array[String]:
	var out: Array[String] = []
	var crop: String = f["crop"]
	if crop == "":
		out.append("흙을 고르게 골라 놓았다")
	elif f["dead"]:
		out.append("잎이 다 말라 바스러진다. 뽑아내야 한다")
	else:
		var g: float = f["grow"]
		out.append(CROPS[crop]["name"] + (": 다 익었다" if g >= 1.0 else (": 꽃이 졌다. 머지않았다" if g > 0.75 else (": 잎이 무성하다" if g > 0.4 else (": 싹이 올라왔다" if g > 0.1 else ": 아직 흙뿐이다")))))
		if g < 1.0 and not season in CROPS[crop]["seasons"]:
			out.append("찬 기운에 얼어 간다" if season == 3 and not f["cover"] and not CROPS[crop].get("hardy", false) else "제철이 아니라 더디 자란다")
		if f["pest"] > 0.0:
			out.append("잎마다 벌레가 들끓는다" if f["pest"] > 0.5 else "잎에 벌레 먹은 구멍이 보인다")
		if f["vigor"] < 0.55:
			out.append("줄기가 축 처졌다")
	out.append("흙이 갈라졌다" if f["wet"] <= 0.0 else ("흙이 푸석하다" if f["wet"] < 0.3 else ("흙이 촉촉하다" if f["wet"] < 0.8 else "흙이 흠뻑 젖었다")))
	if f["feed"] > 0.0:
		out.append("거름 냄새가 난다")
	return out


## 텃밭 그림. at = 칸의 가운데
static func draw(v: IsoView, f: Dictionary, cx: float, cy: float, at: Vector2) -> void:
	v._prop_art("s_P/0", at)
	var wet: float = f.get("wet", 0.4)
	var soil := PackedVector2Array()
	for d: Vector2 in [Vector2(-0.37, -0.37), Vector2(0.37, -0.37), Vector2(0.37, 0.37), Vector2(-0.37, 0.37)]:
		soil.append(v._iso_t(cx + d.x, cy + d.y) - Vector2(0, 5.5))
	v._m.poly(soil, Color(0.05, 0.035, 0.03, 0.42 * wet) if wet > 0.25 else Color(0.62, 0.5, 0.36, 0.3 * (1.0 - wet * 4.0)))
	if f.get("crow", false):
		v._prop_art("o_crow/0", at)
	var crop: String = f.get("crop", "")
	if crop != "":
		var g: float = f["grow"]
		var tint := Color.WHITE.lerp(Color(0.86, 0.72, 0.4), clampf((0.75 - f["vigor"]) * 1.2, 0.0, 0.8))
		if f["dead"]:
			tint = Color(0.62, 0.46, 0.3)
		var id := "o_crop_sprout/0" if g < 0.3 else ("o_crop_%s%d/0" % [crop, 0 if g < 0.7 else (1 if g < 1.0 or int(f["ready"]) <= 0 else 2)])
		if g > 0.08 or f["dead"]:
			v._prop_art(id, at, tint)
		if f["pest"] > 0.0 and not f["dead"]:
			# 잎 위를 기는 벌레들
			for i in 2 + int(f["pest"] * 6.0):
				var a := i * 2.4 + sin(v._time * 0.7 + i) * 0.5
				var p := at + Vector2(cos(a) * (6.0 + i * 1.9), sin(a) * (3.0 + i * 0.9) - 11.0 - (i % 3) * 3.0)
				v._m.circle(p, 1.1, Color("2c2a18"))
				v._m.circle(p + Vector2(0.4, -0.4), 0.45, Color("a8b04a"))
	if f.get("cover", false):
		v._prop_art("o_hoops/0", at)
		var last := PackedVector2Array()
		for i in 9:                               # 활대 위에 씌운 비닐
			var a := PI * i / 8.0
			var x := cx - cos(a) * 0.42
			var z := 6.0 + sin(a) * 27.0
			var edge := PackedVector2Array([v._iso_t(x, cy - 0.44) - Vector2(0, z), v._iso_t(x, cy + 0.44) - Vector2(0, z)])
			if i > 0:
				v._m.poly(PackedVector2Array([last[0], edge[0], edge[1], last[1]]), Color(0.86, 0.93, 0.95, [0.1, 0.13, 0.2, 0.3, 0.26, 0.18, 0.14, 0.12][i - 1]))
			last = edge


# ---------------------------------------------------------------- 돌보는 창

static func ask(home: Homestead, cell: Vector2i) -> Ask:
	return PlotAsk.new(home, cell)


class PlotAsk extends Ask:
	var home: Homestead
	var cell: Vector2i
	var sowing := false               # 씨앗을 고르는 중
	var acts: Array = []

	func _init(h: Homestead, c: Vector2i) -> void:
		home = h
		cell = c

	func plot() -> Dictionary:
		return world.facilities.get(cell, {})

	func seeds() -> Array:
		return Farm.CROPS.keys().filter(func(c: String) -> bool: return player.get_item("seed_" + c) > 0)

	func text() -> String:
		var f := plot()
		if f.get("type", "") != "P":
			return ""
		acts = []
		if sowing:
			for c: String in seeds():
				acts.append(["%s      (씨앗 %d)" % [Farm.CROPS[c]["name"], player.get_item("seed_" + c)], _sow.bind(c),
					"%s에 심는다%s" % [Farm.seasons_of(c), "" if world.season in Farm.CROPS[c]["seasons"] else ". 지금은 철이 아니다"]])
			return "\n".join(["무엇을 심을까", ""] + Ask.list(acts.slice(0, 9)) + ["  0   그만두기", "", "E: 물러서기"])
		if int(f["ready"]) > 0:
			acts.append(["거두기", _reap])
		if f["crop"] == "" and int(f["ready"]) <= 0:
			acts.append(["씨 뿌리기", _choose, "" if not seeds().is_empty() else "씨앗이 없다. 살림집과 가게, 농기구가 있던 곳을 뒤져 본다"])
		if not f["dead"]:
			if f["wet"] < 0.92:
				acts.append(["물 주기", _water, "물뿌리개를 채워 둘레까지 적신다" if player.get_item("wateringcan") > 0 and Farm.water_by(home, cell) != null else "물 1병      (가진 것 %d)" % (player.get_item("rawwater") + player.get_item("water"))])
			if f["feed"] <= 0.2:
				acts.append(["거름 주기", _feed, "퇴비나 비료 1      (가진 것 %d)" % (player.get_item("compost") + player.get_item("fertilizer"))])
		if f["pest"] > 0.0 and not f["dead"]:
			acts.append(["벌레 잡기", _pick, "비눗물을 뿌리면 며칠은 안 꼬인다" if player.get_item("soap") > 0 else "손으로 하나씩 잡는다"])
		if f["crop"] != "":
			acts.append(["뽑아내기", _pull])
		if not f["cover"]:
			acts.append(["비닐 덮기", _cover, player.cost_text(Farm.COVER)])
		else:
			acts.append(["비닐 걷기", _cover])
		if not f["crow"]:
			acts.append(["허수아비 세우기", _crow, player.cost_text(Farm.CROW)])
		return "\n".join(["텃밭", "", "[ %s ]" % ". ".join(Farm.state(f, world.season)), ""] + Ask.list(acts) + ["", "E: 물러서기"])

	func pressed(n: int, _shift: bool) -> String:
		if sowing and n == 0:
			sowing = false
			return ""
		if n < 1 or n > acts.size() or player.working():
			return ""
		return acts[n - 1][1].call()

	## 한참 걸리는 일. 끝났을 때 밭이 그대로 있어야 해요
	func _do(secs: float, sound: String, end: Callable) -> void:
		player.begin_chore(secs, func() -> void:
			if plot().get("type", "") != "P":
				return
			var said: String = end.call()
			world.touch(cell)
			world.changed.emit()
			if said != "":
				player.message.emit(said), sound)

	func _choose() -> String:
		if seeds().is_empty():
			return "심을 씨앗이 없다"
		sowing = true
		return ""

	func _sow(crop: String) -> String:
		sowing = false
		_do(5.0, "rustle", func() -> String:
			if player.get_item("seed_" + crop) <= 0 or plot()["crop"] != "":
				return ""
			player.add_item("seed_" + crop, -1)
			Farm.sow(plot(), crop)
			player.habits.add("farm")
			player.gain_tree_xp("life", 4.0)
			return "%s 심었다%s" % [Items.ko(Farm.CROPS[crop]["name"], "을를"), ". 물을 줘야 싹이 튼다" if plot()["wet"] < 0.3 else ""])
		return ""

	func _reap() -> String:
		_do(4.0, "rustle", func() -> String: return Farm.reap(player, plot()))
		return ""

	func _water() -> String:
		if player.get_item("rawwater") + player.get_item("water") <= 0 and (player.get_item("wateringcan") <= 0 or Farm.water_by(home, cell) == null):
			return "부을 물이 없다" if player.get_item("wateringcan") <= 0 else "물뿌리개를 채울 물이 가까이에 없다"
		_do(3.0, "splash", func() -> String:
			var n := Farm.water(home, cell)
			player.habits.add("farm", 0.3)
			if n > 0:
				player.gain_tree_xp("life", 1.5)
			return "" if n <= 0 else ("흙이 물을 빨아들인다" if n == 1 else "둘레의 밭 %d칸을 적셨다" % n))
		return ""

	func _feed() -> String:
		for id in Farm.FEEDS:
			if player.get_item(id) > 0:
				_do(4.0, "rustle", func() -> String:
					if player.get_item(id) <= 0:
						return ""
					player.add_item(id, -1)
					plot()["feed"] = 1.0
					return "거름을 흙에 섞었다")
				return ""
		return "거름이 없다. 장독에 상한 음식을 삭히면 퇴비가 된다"

	func _pick() -> String:
		var soapy := player.get_item("soap") > 0
		_do(4.0 if soapy else 9.0, "rustle", func() -> String:
			plot()["pest"] = 0.0
			plot()["safe"] = world.now + Farm.DAY * (3.0 if soapy else 0.8)
			return "비눗물을 잎 뒤까지 뿌렸다" if soapy else "눈에 띄는 벌레를 다 잡았다")
		return ""

	func _pull() -> String:
		_do(3.0, "rustle", func() -> String:
			Farm.clear(plot())
			return "뿌리째 뽑아냈다")
		return ""

	func _cover() -> String:
		if plot()["cover"]:
			_do(4.0, "rustle", func() -> String:
				plot()["cover"] = false
				player.add_item("vinyl", 1)
				player.planks += 1
				return "비닐을 걷어 접었다")
			return ""
		if not player._has_cost(Farm.COVER):
			return "재료가 모자란다 (%s)" % player.cost_text(Farm.COVER)
		_do(7.0, "rustle", func() -> String:
			if not player._has_cost(Farm.COVER):
				return ""
			player._pay(Farm.COVER)
			plot()["cover"] = true
			return "활대를 꽂고 비닐을 씌웠다. 안이 금세 훈훈해진다")
		return ""

	func _crow() -> String:
		if not player._has_cost(Farm.CROW):
			return "재료가 모자란다 (%s)" % player.cost_text(Farm.CROW)
		_do(6.0, "hammer", func() -> String:
			if not player._has_cost(Farm.CROW):
				return ""
			player._pay(Farm.CROW)
			plot()["crow"] = true
			return "허수아비를 세웠다. 밤에 보면 나도 놀라겠다")
		return ""

	func alive() -> bool:
		return player.near_kind == "P" and player.near_cell == cell


## 거둬요. 씨앗도 조금 받아 둬요
static func reap(p: Player, f: Dictionary) -> String:
	var n := int(f["ready"])
	if n <= 0:
		return "아직 거둘 것이 없다"
	var crop: String = f["crop"] if f["grow"] >= 1.0 else ""
	var give: String = CROPS[crop]["give"] if crop != "" else "veg"
	n += int(p.perk_f("garden_bonus", 0.0))
	p.add_item(give, n)
	p.habits.add("farm")
	p.gain_tree_xp("life", 8.0)
	var said := "%s %d개를 거뒀다" % [CROPS[crop]["name"] if crop != "" and give == "veg" else Gear.label(give), n]
	if crop != "" and (CROPS[crop].get("again", 0) <= int(f["cuts"])):
		var kept := 1 + (1 if randf() < 0.45 else 0)
		if randf() < 0.85:
			p.add_item("seed_" + crop, kept)
			said += ". 씨앗도 조금 받아 두었다"
	spent(f)
	if p.get_tree().get_first_node_in_group("ranch").count() > 0:
		p.feeds += 1
		said += ". 줄기와 잎은 사료로 묶었다"
	return said
