class_name Fixture
extends RefCounted
## 집에 두고 쓰는 장치들. 시설 글자 "U" 하나에 kind로 여러 가지를 담아요: {"type": "U", "kind": "kiln", …}
## 새 장치는 KINDS에 한 줄, 그림은 tools/art/home_props.gd에 h_<이름>, 여는 창은 ask()에서 이어 줘요.
##   out = 바깥에만, zone = 안전 구역 안에서만, turns = 그림이 몇 방향인지

const NONE := Vector2i(-1, -1)
const KINDS := {
	"kiln": {"name": "벽돌 가마", "cost": {"clay": 12, "scrap": 2}, "cat": "fac", "out": true, "turns": 1, "secs": 12.0, "desc": "진흙을 넣고 불을 때면 벽돌과 기와가 구워진다. 지붕 없는 곳에"},
	"lamp": {"name": "스탠드", "cost": {"part": 1, "wire": 1, "plank": 1}, "cat": "deco", "turns": 1, "secs": 4.0, "cozy": true, "desc": "전기가 들어오면 켤 수 있다"},
	"candles": {"name": "촛대", "cost": {"candle": 2, "scrap": 1}, "cat": "deco", "turns": 1, "secs": 2.0, "cozy": true, "desc": "전기가 없어도 켤 수 있다. 초가 다 타면 갈아 끼운다"},
}
## 불이 켜지는 장치: [높이, 색, 밝기, 크기]
const LAMPS := {"lamp": [44.0, "ffd9a0", 0.95, 1.8], "candles": [30.0, "ffb868", 0.7, 1.2]}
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
	if not w.is_open(cell) and w.tile_at(cell) != "f" or w.things_on(cell) or w.parked.has(cell) or w.facilities.has(cell):
		return "여기에는 놓을 수 없다"
	if i.get("out", false) and w.roof_of(cell) > 0:
		return "지붕이 없는 바깥에 놓아야 한다"
	if i.get("zone", false) and w.zone_of(w.cell_of(p.position)) < 0:
		return "안전 구역 안에 놓아야 한다"
	return ""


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
	var turn := Movers.rot(p)
	p.begin_chore(KINDS[kind]["secs"] * p.perk_f("build_time", 1.0), func() -> void:
		if p.build_cell() != cell or why_not(p, kind, cell) != "" or not Masonry.can(p, item["cost"]):
			p.message.emit("자리에서 벗어났다")
			return
		if put(p.world, cell, kind, turn):
			Masonry.pay(p, item["cost"])
			Carpentry._noise(p), "hammer")


static func put(w: WorldMap, cell: Vector2i, kind: String, turn := 0) -> bool:
	if not w.place_facility(cell, "U"):
		return false
	w.facilities[cell].merge({"kind": kind, "rot": turn, "at": w.now, "n": WAX if kind == "candles" else 0.0, "on": LAMPS.has(kind)}, true)
	w.changed.emit()
	return true


## X: 뜯어서 재료를 절반 돌려받아요
static func take(p: Player, cell: Vector2i) -> void:
	var f := at(p.world, cell)
	if f.is_empty():
		return
	if not f["items"].is_empty() or not f["jobs"].is_empty():
		p.message.emit("먼저 안에 든 것을 비워야 한다")
		return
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
		"kiln": act = "E: 벽돌 굽기   "
		"lamp", "candles": act = "E: 불 끄기   " if f["on"] else ("E: 초 갈아 끼우기   " if f["kind"] == "candles" and f["n"] <= 0.0 else "E: 불 켜기   ")
	return act + "X: 철거"


## E키
static func use(main: Node, p: Player) -> void:
	var f := at(p.world, p.near_cell)
	match f.get("kind", ""):
		"kiln": main.open_ask(KilnAsk.new(p.near_cell))
		"lamp", "candles": switch(p, f)


static func switch(p: Player, f: Dictionary) -> void:
	if f["kind"] == "candles" and f["n"] <= 0.0:
		if not Masonry.can(p, {"candle": 1}):
			p.message.emit("향초가 없다")
			return
		Masonry.pay(p, {"candle": 1})
		f["n"] = WAX
		f["on"] = false
	elif f["kind"] == "lamp" and not f["on"] and not p.world.power_at(p.near_cell):
		p.message.emit("딸깍. 전기가 안 들어온다")
	f["on"] = not f["on"]
	Sfx.play("ui", p.position)
	p.world.touch(p.near_cell)
	p.world.changed.emit()


## 지금 빛이 나는지
static func lit(w: WorldMap, cell: Vector2i, f: Dictionary) -> bool:
	return LAMPS.has(f["kind"]) and f["on"] and (f["n"] > 0.0 if f["kind"] == "candles" else w.power_at(cell))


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
	var out: Array[Array] = Decor.lights(w, p.position, home)
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if f["type"] == "U" and LAMPS.has(f["kind"]) and lit(w, c, f) and shows(w, c, home):
			var l: Array = LAMPS[f["kind"]]
			var wave: float = 1.0 if f["kind"] == "lamp" else 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.007 + c.x)
			out.append([w.center_of(c), l[0], Color(String(l[1])), w.darkness * float(l[2]) * wave, l[3]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(p.position) < b[0].distance_squared_to(p.position))
	return out.slice(0, 8)


## 장치마다 시간이 가면 달라지는 것 (homestead.gd가 1초마다 불러요)
static func tick(w: WorldMap, secs: float) -> void:
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if f["type"] == "U" and f["kind"] == "candles" and f["on"] and f["n"] > 0.0:
			f["n"] = maxf(0.0, f["n"] - secs)
			if f["n"] <= 0.0:
				f["on"] = false
				w.touch(c)


## 짓기 창에 보일 그림
static func pics(kind: String) -> Array:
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
