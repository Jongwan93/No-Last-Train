class_name Fixture
extends RefCounted
## 집에 두고 쓰는 장치들. 시설 글자 "U" 하나에 kind로 여러 가지를 담아요: {"type": "U", "kind": "kiln", …}
## 새 장치는 KINDS에 한 줄, 그림은 tools/art/home_props.gd에 h_<이름>, 여는 창은 ask()에서 이어 줘요.
##   out = 바깥에만, zone = 안전 구역 안에서만, turns = 그림이 몇 방향인지

const NONE := Vector2i(-1, -1)
const KINDS := {
	"board": {"name": "쉘터 게시판", "cost": {"plank": 4, "nails": 4}, "cat": "fac", "turns": 4, "secs": 6.0, "desc": "쉘터에 필요한 사람을 찾는 쪽지를 붙이고, 누가 있고 얼마나 버틸지 한눈에 본다"},
	"kiln": {"name": "벽돌 가마", "cost": {"clay": 12, "scrap": 2}, "cat": "fac", "out": true, "turns": 1, "secs": 12.0, "desc": "진흙을 넣고 불을 때면 벽돌과 기와가 구워진다. 지붕 없는 곳에"},
	"fishseat": {"name": "낚시 자리", "cost": {"plank": 2, "nails": 2, "rod": 1}, "cat": "yard", "turns": 4, "secs": 5.0, "shore": true, "desc": "걸상과 받침대, 물통. 앉아서 기다리면 더 잘 낚이고 마음도 놓인다. 잔교 끝이 좋다"},
	"creel": {"name": "통발", "cost": {"wire": 2, "plank": 1, "rope": 1}, "cat": "yard", "turns": 1, "secs": 5.0, "water": true, "desc": "물에 가라앉혀 두면 저절로 고기가 든다. 상한 음식을 넣으면 더 잘 든다"},
	"flood": {"name": "투광등", "cost": {"scrap": 3, "part": 2, "wire": 2}, "cat": "yard", "out": true, "turns": 4, "secs": 8.0, "ahead": true, "desc": "앞에서 무엇이 움직이면 켜진다. 전기를 쓰고, 밝은 불은 멀리서도 보인다"},
	"yardlamp": {"name": "마당등", "cost": {"scrap": 2, "part": 1, "wire": 1}, "cat": "yard", "out": true, "turns": 1, "secs": 6.0, "desc": "어두워지면 켜져서 마당을 밝힌다. 전기를 쓰고, 불빛은 좀비도 본다"},
	"gategun": {"name": "정문 터렛", "cost": {"steel": 2, "part": 6, "wire": 3, "scrap": 4}, "cat": "guard", "out": true, "turns": 4, "secs": 16.0, "ahead": true, "desc": "문 곁에 세운 기둥 꼭대기에서 담 너머를 내려다보고 쏜다. 9mm 탄과 전기를 먹는다"},
	"yardgun": {"name": "앞마당 터렛", "cost": {"steel": 1, "part": 5, "wire": 2, "scrap": 5}, "cat": "guard", "out": true, "turns": 4, "secs": 12.0, "ahead": true, "desc": "세 발로 버티고 서서 다가오는 것을 산탄으로 날려 버린다. 좀비가 두드리면 부서진다"},
	"bell": {"name": "경보 종", "cost": {"scrap": 3, "plank": 2, "rope": 1}, "cat": "yard", "out": true, "turns": 1, "secs": 8.0, "desc": "가까운 문이나 담이 뚫리면 울려서 잠을 깨우고 사람들을 불러낸다. 좀비도 듣는다"},
	"well": {"name": "우물", "cost": {"brick": 10, "mortar": 2, "plank": 2, "rope": 1}, "cat": "fac", "out": true, "turns": 1, "secs": 26.0, "soil": true, "desc": "물이 마르지 않는다. 끓여 마시는 게 좋다"},
	"tank": {"name": "물탱크", "cost": {"plank": 6, "scrap": 6, "part": 2, "nails": 6}, "cat": "fac", "out": true, "turns": 1, "secs": 18.0, "desc": "빗물을 모아 가까운 세면대와 욕조, 조리대의 꼭지로 보낸다. 우물 곁에서 전기가 들어오면 펌프가 채운다"},
	"hearth": {"name": "벽난로", "cost": {"brick": 12, "mortar": 3}, "cat": "home", "turns": 4, "secs": 20.0, "cozy": true, "desc": "방을 데우고 밝힌다. 굴뚝 연기는 낮에 멀리서도 보인다. 내가 지은 집이나 한 층짜리 건물 안에"},
	"hatch": {"name": "지하실", "cost": {"plank": 10, "nails": 8, "rope": 1}, "cat": "home", "turns": 1, "secs": 40.0, "desc": "바닥에 뚜껑을 달고 그 밑에 방을 판다. 좀비는 사다리를 못 탄다. 안에서 삽을 들고 벽을 파면 굴이 길어진다"},
	"shaft": {"name": "비상구", "cost": {"plank": 4, "nails": 4, "rope": 1}, "cat": "home", "turns": 1, "secs": 20.0, "desc": "땅굴 끝에서 위로 내는 구멍. 밖에서는 풀로 덮여 있다"},
	"rungs": {"name": "사다리", "cost": {}, "cat": "home", "turns": 1, "secs": 1.0, "hide": true, "desc": ""},
	"lamp": {"name": "스탠드", "cost": {"part": 1, "wire": 1, "plank": 1}, "cat": "deco", "turns": 1, "secs": 4.0, "cozy": true, "desc": "전기가 들어오면 켤 수 있다"},
	"candles": {"name": "촛대", "cost": {"candle": 2, "scrap": 1}, "cat": "deco", "turns": 1, "secs": 2.0, "cozy": true, "desc": "전기가 없어도 켤 수 있다. 초가 다 타면 갈아 끼운다"},
}
## 불이 켜지는 장치: [높이, 색, 밝기, 크기]
const LAMPS := {"lamp": [44.0, "ffd9a0", 0.95, 1.8], "candles": [30.0, "ffb868", 0.7, 1.2], "flood": [10.0, "dfeaff", 1.35, 3.1], "yardlamp": [40.0, "ffdca0", 1.1, 2.4], "hearth": [18.0, "ff9a50", 1.05, 1.9]}
const HAUL := 2600.0               # 통발에 한 마리가 드는 시간. 미끼가 있으면 절반
const FULL := 5                    # 통발에 드는 마릿수
const WAX := 3600.0                # 초 한 벌이 타는 시간
const BLANK := {"type": "U", "kind": "", "rot": 0, "hp": 100.0, "on": false, "n": 0.0, "at": 0.0, "tag": "", "powered": false, "jobs": [], "items": {}, "wear": {}}
## 가마에 굽는 것: [나오는 것, 수, 진흙, 걸리는 시간]
const BAKE := [["brick", 8, 8, 900.0], ["rooftile", 12, 8, 1100.0], ["tile", 14, 8, 1000.0]]
const OVENS := 4                   # 한 번에 넣을 수 있는 무더기

static var _all: Array[Dictionary] = []


## 짓기 창에 넣을 목록
static func all() -> Array[Dictionary]:
	if _all.is_empty():
		for k: String in KINDS:
			var i: Dictionary = KINDS[k]
			if i.has("hide"):
				continue
			_all.append({"id": "u:" + k, "name": i["name"], "cost": i["cost"], "zone": i.get("zone", false), "desc": i["desc"], "cat": i["cat"]})
	return _all


static func at(w: WorldMap, cell: Vector2i) -> Dictionary:
	var f: Dictionary = w.facilities.get(cell, {})
	return f if f.get("type", "") == "U" else {}


static func info(f: Dictionary) -> Dictionary:
	return KINDS[f["kind"]]


## 이 칸에 둘 수 없는 까닭. 둘 수 있으면 ""
static func why_not(p: Player, kind: String, cell: Vector2i) -> String:
	var w := p.world
	var i: Dictionary = KINDS[kind]
	if p.level > 0 or w.floors.now > 0 or cell.x < 0 or w.is_settlement(cell):
		return "여기에는 놓을 수 없다"
	if kind in ["hatch", "shaft"]:
		var dug := Cellar.why_not(p, kind, cell)
		if dug != "":
			return dug
	if i.get("water", false):
		if w.tile_at(cell) != "~" or w.barred(w.cell_of(p.position), p.facing):
			return "물 위에 놓아야 한다"
		return "이미 가까이에 하나 있다" if w.facilities.keys().any(func(c: Vector2i) -> bool: return (c - cell).length() < 3.0 and at(w, c).get("kind", "") == kind) else ""
	if kind == "hearth" and not Plumbing.flue(w, cell):
		return "굴뚝을 낼 수 있는 지붕 밑에 놓아야 한다"
	if i.get("soil", false) and not w.tile_at(cell) in [",", ":"]:
		return "흙이 드러난 땅을 파야 한다"
	if i.get("shore", false) and to_water(w, cell) < 0:
		return "물에 맞닿은 자리에 놓아야 한다"
	if not w.is_open(cell) and w.tile_at(cell) != "f" or w.things_on(cell) or w.parked.has(cell) or w.facilities.has(cell):
		return "여기에는 놓을 수 없다"
	if i.get("out", false) and (w.roof_of(cell) > 0 or cell.y < 0):
		return "지붕이 없는 바깥에 놓아야 한다"
	if i.get("zone", false) and w.zone_of(w.cell_of(p.position)) < 0:
		return "안전 구역 안에 놓아야 한다"
	return Sentry.why_not(w, kind, cell) if Sentry.GUNS.has(kind) else ""


static func build(p: Player, item: Dictionary) -> void:
	var kind := String(item["id"]).trim_prefix("u:")
	if p.busy_hands():
		return
	var cell := p.build_cell()
	var why := why_not(p, kind, cell)
	if why == "" and not Masonry.can(p, item["cost"]):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"])
	if why != "":
		p.message.emit(why)
		return
	var turn := Movers.SIDES.find(p.facing) if KINDS[kind].get("ahead", false) else Movers.rot(p)
	p.begin_chore(KINDS[kind]["secs"] * p.perk_f("build_time", 1.0), func() -> void:
		if p.build_cell() != cell or why_not(p, kind, cell) != "" or not Masonry.can(p, item["cost"]):
			p.message.emit("자리에서 벗어났다")
			return
		if kind in ["hatch", "shaft"]:
			var why_dug := Cellar.build(p, kind, cell)
			if why_dug != "":
				p.message.emit(why_dug)
				return
			Masonry.pay(p, item["cost"])
			Carpentry._noise(p)
			p.message.emit("뚜껑을 달았다. 밑에 어두운 방이 생겼다" if kind == "hatch" else "위에서 바깥바람이 들어온다. 비상구가 생겼다")
		elif put(p.world, cell, kind, turn):
			Masonry.pay(p, item["cost"])
			Carpentry._noise(p), "hammer")


static func put(w: WorldMap, cell: Vector2i, kind: String, turn := 0) -> bool:
	if KINDS[kind].get("water", false):
		w._under[cell] = "~"
		w.set_tile(cell, "U")
		w.facilities[cell] = BLANK.duplicate(true)
		w._sector_at(cell).busy_known = false
	elif not w.place_facility(cell, "U"):
		return false
	if KINDS[kind].get("shore", false):
		turn = to_water(w, cell)
	w.facilities[cell].merge({"kind": kind, "rot": turn, "at": w.now, "n": WAX if kind == "candles" else 0.0, "on": LAMPS.has(kind) or Sentry.GUNS.has(kind), "hp": Sentry.GUNS.get(kind, {}).get("hp", 100.0)}, true)
	w.changed.emit()
	return true


## 물이 있는 쪽 (Movers.SIDES의 번호). 없으면 -1
static func to_water(w: WorldMap, cell: Vector2i) -> int:
	for k in 4:
		if w.tile_at(cell + Movers.SIDES[k]) == "~":
			return k
	return -1


## 이 낚시 자리에서 기다리는 시간의 배수. 둘레에 물이 많을수록(잔교 끝) 짧아요
static func fishy(w: WorldMap, cell: Vector2i) -> float:
	var n := 0
	for y in range(-2, 3):
		for x in range(-2, 3):
			n += int(w.tile_at(cell + Vector2i(x, y)) == "~")
	return 0.8 - 0.35 * clampf(n / 18.0, 0.0, 1.0)


## 통발에 든 마릿수
static func caught(w: WorldMap, f: Dictionary) -> int:
	return mini(FULL, int((w.now - f["at"]) / (HAUL * (0.5 if f["on"] else 1.0) * (1.6 if w.season == 3 else 1.0))))


static func _haul(p: Player, f: Dictionary) -> void:
	var n := caught(p.world, f)
	var bait: bool = Masonry.can(p, {"rotten": 1})
	if n <= 0 and (f["on"] or not bait):
		p.message.emit("아직 비어 있다")
		return
	if p.busy_hands():
		return
	p.begin_chore(2.5, func() -> void:
		if n > 0:
			p.add_item("fish", n)
			p.gain_tree_xp("life", 4.0 * n)
		if bait:
			Masonry.pay(p, {"rotten": 1})
		f["on"] = bait
		f["at"] = p.world.now
		p.world.touch(p.near_cell)
		Sfx.play("splash", p.position)
		if n <= 0:
			p.message.emit("미끼를 새로 넣었다")
		elif bait:
			p.message.emit("생선 %d마리를 꺼내고 미끼를 새로 넣었다" % n)
		else:
			p.message.emit("생선 %d마리를 꺼냈다" % n), "splash")


## X: 뜯어서 재료를 절반 돌려받아요
static func take(p: Player, cell: Vector2i) -> void:
	var f := at(p.world, cell)
	if f.is_empty():
		return
	if not f["items"].is_empty() or not f["jobs"].is_empty():
		p.message.emit("먼저 안에 든 것을 비워야 한다")
		return
	if f["kind"] == "rungs":
		p.message.emit("위에서 뚜껑을 떼어야 한다")
		return
	if f["kind"] == "hatch":
		Cellar.close(p.world, cell)
	if Sentry.GUNS.has(f["kind"]):
		Sentry.unload(p, f)
	for item: String in info(f)["cost"]:
		var n: int = info(f)["cost"][item] / 2
		if n > 0:
			p.add_item(item, n)
	p.world.remove_facility(cell)
	p.world.make_noise(p.position, Player.NOISE_BUILD)


static func hint(p: Player) -> String:
	var f := at(p.world, p.near_cell)
	if f.is_empty():
		return ""
	var act := ""
	match f["kind"]:
		"board": act = "E: 게시판 보기   "
		"gategun", "yardgun": act = Sentry.hint(p, f)
		"kiln": act = "E: 벽돌 굽기   "
		"fishseat": act = "E: 앉아서 낚시하기   "
		"hatch": act = "E: 내려가기   "
		"rungs": act = "E: 올라가기   "
		"well": act = "E: 물 긷기   "
		"tank": act = "E: 물 쓰기   "
		"hearth": act = "E: 장작 넣기   " if f["n"] > 0.0 else "E: 불 피우기   "
		"flood": act = {"": "E: 늘 켜 두기   ", "on": "E: 꺼 두기   ", "off": "E: 움직일 때만 켜기   "}[f["tag"]]
		"yardlamp": act = "E: 끄기   " if f["on"] else "E: 켜기   "
		"bell": act = "E: 종 치기   "
		"creel": act = "E: 건져 올리기   "
		"lamp", "candles": act = "E: 불 끄기   " if f["on"] else ("E: 초 갈아 끼우기   " if f["kind"] == "candles" and f["n"] <= 0.0 else "E: 불 켜기   ")
	return act + ("X: 철거" if f["kind"] != "rungs" else "")


## E키
static func use(main: Node, p: Player) -> void:
	var f := at(p.world, p.near_cell)
	match f.get("kind", ""):
		"board":
			main.hud.shelter.open(p.near_cell)
			Sfx.play("ui")
		"gategun", "yardgun": Sentry.use(p, f)
		"kiln": main.open_ask(KilnAsk.new(p.near_cell))
		"lamp", "candles", "yardlamp": switch(p, f)
		"hatch", "rungs":
			if not p.busy_hands():
				var spot := p.near_cell
				p.begin_chore(2.2, func() -> void:
					var said := Cellar.climb(main, p, spot)
					if said != "":
						p.message.emit(said), "creak")
		"well", "tank": main.open_ask(main.home.water_ask())
		"hearth": Plumbing.stoke(p, f)
		"flood":
			f["tag"] = {"": "on", "on": "off", "off": ""}[f["tag"]]
			f["n"] = 0.0
			Sfx.play("ui", p.position)
			p.message.emit({"": "앞에서 무엇이 움직이면 켜진다", "on": "늘 켜 둔다", "off": "꺼 둔다"}[f["tag"]] if f["tag"] == "off" or p.world.power_at(p.near_cell) else "딸깍. 전기가 안 들어온다")
		"bell":
			main.watch.ring(p.near_cell)
		"creel": _haul(p, f)
		"fishseat":
			if not p.busy_hands():
				var way: Vector2i = Movers.SIDES[int(f["rot"])]
				p.position = p.world.center_of(p.near_cell - way) + Vector2(way) * 14.0 if p.world.walkable(p.near_cell - way, 0) and not p.world.barred(p.near_cell, -way) else p.position
				p.facing = way
				main.home._cast(p.near_cell)
				p.message.emit("자리에 앉아 찌를 바라본다")


static func switch(p: Player, f: Dictionary) -> void:
	if f["kind"] == "candles" and f["n"] <= 0.0:
		if not Masonry.can(p, {"candle": 1}):
			p.message.emit("향초가 없다")
			return
		Masonry.pay(p, {"candle": 1})
		f["n"] = WAX
		f["on"] = false
	elif f["kind"] != "candles" and not f["on"] and not p.world.power_at(p.near_cell):
		p.message.emit("딸깍. 전기가 안 들어온다")
	f["on"] = not f["on"]
	Sfx.play("ui", p.position)
	p.world.touch(p.near_cell)
	p.world.changed.emit()


## 지금 빛이 나는지
static func lit(w: WorldMap, cell: Vector2i, f: Dictionary) -> bool:
	return LAMPS.has(f["kind"]) and f["on"] and (f["n"] > 0.0 if f["kind"] in ["candles", "hearth"] else w.power_at(cell)) and (f["kind"] != "yardlamp" or w.darkness > 0.15)


## 이 칸의 빛이 지금 화면에 보이는지. home = 내가 든 건물. 지붕에 덮인 남의 방 불빛은 안 새요
static func shows(w: WorldMap, cell: Vector2i, home: int) -> bool:
	if w.building_at(cell) >= 0:
		return w.building_at(cell) == home
	return not w.slabs.get(cell, {}).has("roof") or home == -2


## 켜진 불들: [자리, 높이, 색, 밝기, 크기]. 가까운 것부터
static func lights(w: WorldMap, p: Player) -> Array[Array]:
	var here := w.cell_of(p.position)
	var home := w.building_at(here)
	if home < 0 and w.slabs.get(here, {}).has("roof"):
		home = -2                              # 내가 지은 집 안
	var out: Array[Array] = Decor.lights(w, p.position, home) + Loft.lights(w, p.position)
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if f["type"] == "U" and LAMPS.has(f["kind"]) and lit(w, c, f) and shows(w, c, home):
			var l: Array = LAMPS[f["kind"]]
			var wave: float = 1.0 if not f["kind"] in ["candles", "hearth"] else 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.007 + c.x)
			out.append([w.center_of(c) + (Vector2(Movers.SIDES[int(f["rot"])]) * 150.0 if f["kind"] == "flood" else Vector2.ZERO), l[0], Color(String(l[1])), w.darkness * float(l[2]) * wave, l[3]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(p.position) < b[0].distance_squared_to(p.position))
	return out.slice(0, 8)


## 장치마다 시간이 가면 달라지는 것 (homestead.gd가 1초마다 불러요)
static func tick(w: WorldMap, secs: float) -> void:
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if f["type"] == "U" and f["kind"] == "tank":
			if Plumbing.fill(w, f) < Plumbing.TANK and Plumbing.pumped(w, c):
				f["n"] = minf(Plumbing.TANK, f["n"] + Plumbing.PUMP * secs)
		if f["type"] == "U" and f["kind"] in ["candles", "hearth"] and f["on"] and f["n"] > 0.0:
			f["n"] = maxf(0.0, f["n"] - secs)
			if f["n"] <= 0.0:
				f["on"] = false
				w.touch(c)


## 짓기 창에 보일 그림
static func pics(kind: String) -> Array:
	if kind == "shaft":
		return ["h_rungs/0"]
	if kind == "bell":
		return ["h_bell0/0"]
	if Sentry.GUNS.has(kind):
		return ["h_%s/0" % kind, Sentry.GUNS[kind]["head"] + "/1"]
	return ["h_kiln0/0"] if kind == "kiln" else ["h_%s/0" % kind]


static func burning(w: WorldMap, f: Dictionary) -> bool:
	return f["jobs"].any(func(j: Array) -> bool: return j[2] > w.now)


static func draw(v: IsoView, cell: Vector2i, f: Dictionary) -> void:
	var top := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	var turn: int = int(f["rot"]) % maxi(1, info(f)["turns"])
	match f["kind"]:
		"kiln":
			var hot := burning(v.world, f)
			v._prop_art("h_kiln%d/0" % int(hot), top)
			if hot:
				v._m.circle(top + Vector2(0, -8), 15.0 + sin(v._time * 7.0), Color(1.0, 0.45, 0.12, 0.13))
				smoke(v, top + Vector2(0, -58), 1.0)
		"creel":
			var bob := sin(v._time * 1.6 + cell.x) * 1.2
			v._m.circle(top + Vector2(0, 2), 15.0 + bob, Color(0.75, 0.88, 0.92, 0.07))
			v._prop_art("h_creel/0", top + Vector2(0, bob * 0.6))
		"hatch":
			v._prop_art("h_hatchgrass/0" if f["tag"] == "hidden" else "h_hatch/0", top)
		"hearth":
			v._prop_art("h_hearth/%d" % turn, top)
			if f["n"] > 0.0 and turn in [0, 3]:
				Plumbing.flames(v, v._iso_t(cell.x + 0.5, cell.y + 0.5) + (Vector2(-7, 1) if turn == 0 else Vector2(7, 1)), f["n"])
		"gategun", "yardgun":
			Sentry.draw(v, cell, f, top)
		"bell":
			v._prop_art("h_bell%d/0" % v.get_tree().get_first_node_in_group("nightwatch").swing(cell, v._time), top)
		"flood":
			v._prop_art("h_flood/%d" % turn, top)
			if lit(v.world, cell, f):
				var way := Vector2(Movers.SIDES[turn])
				var side := Vector2(-way.y, way.x)
				var c := Vector2(cell) + Vector2(0.5, 0.5)
				var head := v._iso_t(c.x + way.x * 0.25, c.y + way.y * 0.25) + Vector2(0, -60)
				var far := c + way * 6.0
				var near := c + way * 1.6
				var a := v._iso_t(near.x + side.x, near.y + side.y)
				var b := v._iso_t(near.x - side.x, near.y - side.y)
				var d := v._iso_t(far.x + side.x * 2.6, far.y + side.y * 2.6)
				var e := v._iso_t(far.x - side.x * 2.6, far.y - side.y * 2.6)
				for tri: Array in [[head, a, d], [head, d, e], [head, e, b]]:
					v._m.poly(PackedVector2Array(tri), Color(0.88, 0.94, 1.0, 0.045 * v.world.darkness))
				for i in 3:
					v._m.circle(head, 5.0 + i * 5.0, Color(0.92, 0.97, 1.0, 0.5 - i * 0.16))
		"yardlamp":
			v._prop_art("h_yardlamp/0", top)
			if lit(v.world, cell, f):
				for i in 3:
					v._m.circle(top + Vector2(0, -61), 5.0 + i * 6.0, Color(1.0, 0.88, 0.62, 0.42 - i * 0.13))
		"lamp", "candles":
			v._prop_art("h_%s/0" % f["kind"], top)
			if lit(v.world, cell, f):
				var up := Vector2(0, -float(LAMPS[f["kind"]][0]) - 4.0)
				v._m.circle(top + up, 13.0 + sin(v._time * 5.0 + cell.x), Color(1.0, 0.82, 0.5, 0.12 + 0.14 * v.world.darkness))
				if f["kind"] == "candles":
					for x: float in [-6.0, 0.0, 6.0]:
						v._m.circle(top + Vector2(x, -31.0 - (3.0 if x == 0.0 else 0.0)), 1.5, Color(1.0, 0.86, 0.5))
		_:
			v._prop_art("h_%s/%d" % [f["kind"], turn], top)


## 굴뚝에서 오르는 연기
static func smoke(v: IsoView, from: Vector2, thick: float) -> void:
	for i in 6:
		var k := fmod(v._time * 0.16 + i / 6.0, 1.0)
		v._m.circle(from + Vector2(sin(v._time * 0.7 + i * 2.1) * 4.0 + k * 34.0, -k * 78.0), 3.5 + 12.0 * k, Color(0.56, 0.55, 0.54, 0.3 * thick * (1.0 - k)))


# ---------------------------------------------------------------- 가마

class KilnAsk extends Ask:
	var cell: Vector2i

	func _init(c: Vector2i) -> void:
		cell = c

	func jobs() -> Array:
		return world.facilities.get(cell, {}).get("jobs", [])

	func text() -> String:
		var lines: Array[String] = ["벽돌 가마", ""]
		for j: Array in jobs():
			lines.append("%s %d      %s" % [Gear.label(j[0]), j[1], "다 구워졌다" if j[2] <= world.now else "벌겋게 타고 있다"])
		if not jobs().is_empty():
			lines.append("  9   식은 것 꺼내기")
			lines.append("")
		for i in Fixture.BAKE.size():
			var b: Array = Fixture.BAKE[i]
			lines.append("  %d   %s %d 굽기   ← 진흙 %d, 통나무 1이나 판자 2" % [i + 1, Gear.label(b[0]), b[1], b[2]])
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		if n == 9:
			var got := {}
			for j: Array in jobs().duplicate():
				if j[2] <= world.now:
					player.add_item(j[0], j[1])
					got[j[0]] = int(got.get(j[0], 0)) + int(j[1])
					jobs().erase(j)
			world.touch(cell)
			Sfx.play("clack", world.center_of(cell))
			return "꺼냈다: " + player.cost_text(got) if not got.is_empty() else "아직 뜨거워서 못 꺼낸다"
		if n < 1 or n > Fixture.BAKE.size():
			return ""
		var b: Array = Fixture.BAKE[n - 1]
		if jobs().size() >= Fixture.OVENS:
			return "가마가 꽉 찼다"
		var fuel := {"log": 1} if Masonry.can(player, {"log": 1}) else {"plank": 2}
		var cost: Dictionary = {"clay": b[2]}.merged(fuel)
		if not Masonry.can(player, cost):
			return "재료가 모자란다 (%s 필요)" % player.cost_text(cost)
		Masonry.pay(player, cost)
		jobs().append([b[0], b[1], world.now + b[3]])
		world.touch(cell)
		world.changed.emit()
		Sfx.play("crackle", world.center_of(cell))
		return "불이 붙었다. 이제 기다리면 된다"

	func alive() -> bool:
		return player.near_kind == "U" and player.near_cell == cell
