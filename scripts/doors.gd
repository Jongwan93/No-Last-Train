class_name Doors
extends Node
## 문에 다는 것: 빗장, 철판 문, 강철문, 움직임을 알아채고 저절로 열리는 센서문, 카드 인식기.
## 이미 서 있는 건물의 문에도, 내가 지은 문에도 달아요. world.fits에 문 칸마다 적어요:
## {"leaf": 새 문짝(LEAVES), "hp": 그 문짝이 더 버티는 만큼, "plate": 덧댄 철판, "bar": 빗장, "down": 빗장을 질렀는지, "card": 카드 인식기, "way": 집 안쪽}
## 두드리면 빗장, 철판, 새 문짝의 차례로 상하고, 그다음이 원래의 문이에요 (soak).

const NONE := Vector2i(-1, -1)
## 새 문짝. back = 떼면 건지는 것, mend = 손보는 데 드는 것
const LEAVES := {
	"iron": {"name": "철판 문", "hp": 520.0, "back": {"steel": 1, "scrap": 1}, "mend": {"scrap": 3}},
	"steel": {"name": "강철문", "hp": 1600.0, "back": {"steel": 3, "rebar": 1}, "mend": {"steel": 1}},
	"slide": {"name": "센서문", "hp": 380.0, "back": {"steel": 1, "part": 3}, "mend": {"steel": 1}},
}
const BAR := 150.0
const SECS := {"leaf": 5.0, "bar": 4.0, "iron": 9.0, "steel": 14.0, "slide": 14.0, "card": 6.0}
const TOOL := {"leaf": "hammer", "bar": "hammer", "iron": "hammer", "steel": "welder", "slide": "wrench", "card": "wrench"}
const SEES := 66.0                # 센서가 알아채는 거리
const STAY := 1.0                 # 아무도 없으면 이만큼 뒤에 닫혀요
const ALL: Array[Dictionary] = [
	{"id": "d:leaf", "name": "새 문짝", "cost": {"plank": 3, "nails": 4, "scrap": 1}, "zone": false, "desc": "부서진 문에 문짝을 다시 단다"},
	{"id": "d:bar", "name": "빗장", "cost": {"plank": 1, "scrap": 2, "nails": 4}, "zone": false, "desc": "안에 서서 단다. 안에서 문을 닫으면 저절로 질러진다. 밖에서는 못 연다"},
	{"id": "d:iron", "name": "철판 문", "cost": {"steel": 2, "scrap": 2, "nails": 6}, "zone": false, "desc": "문짝을 통째로 쇠로 바꾼다. 불에 안 탄다"},
	{"id": "d:steel", "name": "강철문", "cost": {"steel": 4, "rebar": 2, "weldrod": 3}, "zone": false, "desc": "금고 같은 문. 떼로 두드려도 밤새 버틴다"},
	{"id": "d:slide", "name": "센서문", "cost": {"steel": 2, "part": 5, "wire": 2}, "zone": false, "desc": "전기가 들어오면 다가오는 것에게 저절로 열린다. 좀비에게도 열린다"},
	{"id": "d:card", "name": "카드 인식기", "cost": {"part": 3, "wire": 1}, "zone": false, "desc": "센서문에 단다. 나와 같이 사는 사람에게만 열린다"},
]

var world: WorldMap
var player: Player
var _beat := 0.0
var _idle := {}                   # 열려 있는 센서문 → 아무도 없은 지 얼마나 됐는지


# ---------------------------------------------------------------- 묻기

static func of(w: WorldMap, cell: Vector2i) -> Dictionary:
	return w.fits.get(cell, {})


static func leaf(w: WorldMap, cell: Vector2i) -> String:
	return "" if w.fits.is_empty() else String(w.fits.get(cell, {}).get("leaf", ""))


## 두 짝짜리 회색 철문인지 (승강기처럼 좌우로 열려요)
static func twin(w: WorldMap, cell: Vector2i) -> bool:
	var id := w.building_at(cell)
	if id < 0 or leaf(w, cell) != "":
		return false
	var b: Dictionary = w.buildings[id]
	var k := Sector.leaf_of(w.edge_of(cell))
	var beyond: Vector2i = cell + WorldMap.DIRS[k] if k >= 0 else cell
	if w.building_at(beyond) != id:
		return IsoView.door_art(b.get("face", Art.facade(b["type"], Region._hash(int(b["x"]), int(b["y"]))))) == "steel"
	var looks := Interiors.looks(b, w.floors.now)
	for c: Vector2i in [cell, beyond]:
		if Wares.look(looks.get(c, "")).get("wall", "") in Rooms.STEEL_ROOMS:
			return true
	return false


## 이 사람이 바라보는 문. 없으면 NONE
static func target(p: Player) -> Vector2i:
	return p.world.door_beside(p.world.cell_of(p.position), p.facing) if p.level == 0 else NONE


## 문짝이 서는 자리
static func middle(w: WorldMap, cell: Vector2i) -> Vector2:
	var k := Sector.leaf_of(w.edge_of(cell))
	return w.center_of(cell) + (Vector2(WorldMap.DIRS[k]) * WorldMap.TILE * 0.5 if k >= 0 else Vector2.ZERO)


## 빗장이 있는 쪽(집 안)에 서 있는지
static func inside(w: WorldMap, cell: Vector2i, pos: Vector2) -> bool:
	var f := of(w, cell)
	return f.has("way") and (pos - middle(w, cell)).dot(Vector2(WorldMap.DIRS[int(f["way"])])) > 0.0


static func barred(w: WorldMap, cell: Vector2i) -> bool:
	return not w.fits.is_empty() and w.fits.get(cell, {}).get("down", false) and w.tile_at(cell) == "d"


## 이것을 달 수 없는 까닭. 달 수 있으면 ""
static func why_not(p: Player, id: String) -> String:
	var w := p.world
	var c := target(p)
	if c == NONE:
		return "문을 바라보고 해야 한다"
	if w.is_settlement(c) or w.grilles.has(c) or c.y < 0:
		return "손댈 수 있는 문이 아니다"
	if Moat.shutter(w, c):
		return "셔터에는 아무것도 못 단다"
	if p.locks != null and p.locks.locked(c):
		return "잠긴 문이다. 열고 나서 해야 한다"
	var f := of(w, c)
	var gone := w.broken_doors.has(c)
	match id:
		"leaf":
			return "" if gone else "문짝은 멀쩡하다"
		"bar":
			if gone:
				return "문짝부터 달아야 한다"
			if f.get("leaf", "") == "slide":
				return "센서문에는 빗장을 못 지른다"
			return "이미 달려 있다" if f.get("bar", 0.0) >= BAR - 0.5 else ""
		"card":
			if f.get("leaf", "") != "slide":
				return "센서문에만 달 수 있다"
			return "이미 달려 있다" if f.has("card") else ""
	if f.get("leaf", "") == id and not gone and f["hp"] >= LEAVES[id]["hp"] - 0.5:
		return "이미 달려 있다"
	if w.in_doorway(c, p.position, Player.RADIUS):
		return "문간에서 비켜서야 한다"
	return ""


## 드는 것. 같은 문짝이 상해 있으면 손보는 값
static func cost_of(p: Player, item: Dictionary) -> Dictionary:
	var id := String(item["id"]).substr(2)
	var c := target(p)
	if c != NONE and LEAVES.has(id) and leaf(p.world, c) == id and not p.world.broken_doors.has(c):
		return LEAVES[id]["mend"]
	return item["cost"]


# ---------------------------------------------------------------- 달기

static func build(p: Player, item: Dictionary) -> void:
	if p.busy_hands():
		return
	var id := String(item["id"]).substr(2)
	var c := target(p)
	var why := why_not(p, id)
	var cost := cost_of(p, item)
	if why == "" and not Bench.has_tool(p, TOOL[id]):
		why = {"hammer": "망치가 있어야 한다", "welder": "용접기가 있어야 한다", "wrench": "렌치가 있어야 한다"}[TOOL[id]]
	if why == "" and not Masonry.can(p, cost):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(cost)
	if why != "":
		p.message.emit(why)
		return
	var dir := p.facing
	p.begin_chore(SECS[id] * (0.5 if cost != item["cost"] else 1.0) * p.perk_f("build_time", 1.0), func() -> void:
		if target(p) != c or why_not(p, id) != "" or not Masonry.can(p, cost):
			p.message.emit("자리에서 벗어났다")
			return
		Masonry.pay(p, cost)
		if LEAVES.has(id) and leaf(p.world, c) not in ["", id]:
			_give(p, LEAVES[leaf(p.world, c)]["back"])
		fit(p.world, c, id, WorldMap.DIRS.find(-dir))
		if p.locks != null and LEAVES.has(id):
			p.locks.opened[c] = true
		Carpentry._noise(p, "wood" if TOOL[id] == "hammer" else "con"), {"hammer": "hammer", "welder": "crackle", "wrench": "squeak"}[TOOL[id]])


static func _give(p: Player, back: Dictionary) -> void:
	for item: String in back:
		p.add_item(item, back[item])


## 문에 달아요. way = 집 안쪽의 방향 (WorldMap.DIRS의 번호)
static func fit(w: WorldMap, c: Vector2i, id: String, way: int) -> void:
	var f: Dictionary = w.fits.get_or_add(c, {})
	if id == "leaf" or LEAVES.has(id):
		w.broken_doors.erase(c)
		w.door_hp.erase(c)
		var e := Carpentry.door_at(w, c)
		if e != Carpentry.NONE:
			w.built[e]["hp"] = Carpentry.max_hp(w.built[e])
	if not f.has("way") or id == "bar":
		f["way"] = way
	match id:
		"bar":
			f["bar"] = BAR
			f["down"] = false
		"card":
			f["card"] = true
		"iron", "steel", "slide":
			f["leaf"] = id
			f["hp"] = float(LEAVES[id]["hp"])
			f.erase("plate")
			if id == "slide":
				f.erase("bar")
				f.erase("down")
			else:
				f.erase("card")
		"plate":
			f["plate"] = Carpentry.PLATE
	_changed(w, c)


static func _changed(w: WorldMap, c: Vector2i) -> void:
	w.built_rev += 1
	w.touch(c)
	w.changed.emit()


## 문에 단 것을 하나 떼요 (X). 뗄 것이 있었으면 true
static func take(p: Player) -> bool:
	var c := target(p)
	if c == NONE or not p.world.fits.has(c) or p.world.is_settlement(c):
		return false
	var f: Dictionary = p.world.fits[c]
	var what := top_of(f)
	if what == "" or p.busy_hands():
		return what != ""
	p.begin_chore(4.0, func() -> void:
		if p.world.fits.get(c, {}) != f or top_of(f) != what:
			return
		match what:
			"card":
				f.erase("card")
				_give(p, {"part": 2})
			"bar":
				f.erase("bar")
				f.erase("down")
				_give(p, {"plank": 1, "scrap": 1})
			"plate":
				f.erase("plate")
				_give(p, {"steel": 1})
			_:
				f.erase("leaf")
				f.erase("hp")
				_give(p, LEAVES[what]["back"])
		if top_of(f) == "":
			p.world.fits.erase(c)
		_changed(p.world, c)
		Carpentry._noise(p, "con"), "squeak")
	return true


## 맨 나중에 단 것: 뗄 때는 이 차례예요
static func top_of(f: Dictionary) -> String:
	for k in ["card", "bar", "plate"]:
		if f.has(k):
			return k
	return f.get("leaf", "")


static func name_of(what: String) -> String:
	return {"card": "카드 인식기", "bar": "빗장", "plate": "철판"}.get(what, LEAVES[what]["name"] if LEAVES.has(what) else "")


# ---------------------------------------------------------------- 맞기

## 문이 맞은 만큼에서 단 것들이 받아 낸 나머지
static func soak(w: WorldMap, c: Vector2i, amount: float) -> float:
	var f := of(w, c)
	if f.is_empty():
		return amount
	if f.get("down", false):
		var bar: float = f["bar"]
		f["bar"] = bar - amount
		amount = maxf(0.0, amount - bar)
		if f["bar"] <= 0.0:                    # 빗장이 부러졌어요
			f.erase("bar")
			f.erase("down")
			Sfx.play("snap", middle(w, c), 3.0)
			_changed(w, c)
	for k in ["plate", "hp"]:
		if amount > 0.0 and f.get(k, 0.0) > 0.0:
			var had: float = f[k]
			f[k] = maxf(0.0, had - amount)
			amount = maxf(0.0, amount - had)
			if f[k] <= 0.0:
				Sfx.play("clang", middle(w, c), 3.0)
				if k == "plate":
					f.erase(k)
			if f.get(k, 0.0) <= 0.0 or int(had / 130.0) != int(f[k] / 130.0):
				_changed(w, c)
	return amount


## 얼마나 상했는지 (0 멀쩡함 ~ 3 곧 떨어짐)
static func dents(f: Dictionary) -> int:
	if not f.has("leaf"):
		return 0
	return clampi(ceili((1.0 - float(f["hp"]) / float(LEAVES[f["leaf"]]["hp"])) * 3.6) - 1, 0, 3)


# ---------------------------------------------------------------- 여닫기

## 문을 열려는데 막는 것이 있으면 true (player.gd의 open_door). by_key = E를 눌렀어요
static func stops(p: Player, c: Vector2i, by_key: bool) -> bool:
	var w := p.world
	var f := of(w, c)
	if f.is_empty() or w.broken_doors.has(c):
		return false
	if barred(w, c):
		if not inside(w, c, p.position):
			_say(p, c, "안에서 빗장이 질러져 있다")
			return true
		if not by_key:
			return true                       # 그냥 걸어가서는 안 풀려요
		f["down"] = false
		Sfx.play("clack", p.position)
		_changed(w, c)
		return false
	if f.get("leaf", "") == "slide":
		if w.power_at(c) or not by_key:
			return true                       # 저절로 열려요 (_process)
		p.begin_chore(2.0, func() -> void:
			if w.toggle_door(c):
				Sfx.play("carslide", p.position, 0.0, 0.8)
				w.make_noise(p.position, 90.0), "creak")
		return true
	return false


static var _told := -9.0

static func _say(p: Player, c: Vector2i, what: String) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if t - _told > 1.6:
		_told = t
		Sfx.play("rattle", p.position)
		p.world.jolted.emit(c, 0.4)
		p.message.emit(what)


## 안에서 문을 닫으면 빗장이 질러져요
static func shut(p: Player, c: Vector2i) -> void:
	var f := of(p.world, c)
	if f.has("bar") and inside(p.world, c, p.position):
		f["down"] = true
		Sfx.play("clack", p.position, 0.0, 0.8)
		_changed(p.world, c)


## 곁에 선 문의 안내
static func hint(p: Player, c: Vector2i) -> String:
	var w := p.world
	var f := of(w, c)
	var open := w.tile_at(c) == "o"
	if f.get("leaf", "") == "slide":
		return "" if w.power_at(c) else ("E: 손으로 밀어 닫기" if open else "E: 손으로 밀어 열기")
	if f.has("bar") and inside(w, c, p.position):
		return "E: 닫고 빗장 지르기" if open else ("E: 빗장 풀고 열기" if f.get("down", false) else "E: 문 열기")
	return "E: 문 닫기" if open else "E: 문 열기"


func _process(delta: float) -> void:
	if world.fits.is_empty():
		return
	_beat -= delta
	if _beat > 0.0:
		return
	var step := 0.12 - _beat
	_beat = 0.12
	for c: Vector2i in world.fits.keys():
		if world.fits.has(c) and world.fits[c].get("leaf", "") == "slide" and not world.broken_doors.has(c):
			_watch(c, step)


## 센서문 하나: 다가온 것이 있으면 열고, 없으면 닫아요. 전기가 없으면 멈춰 있어요
func _watch(c: Vector2i, step: float) -> void:
	var f: Dictionary = world.fits[c]
	var on := world.power_at(c)
	if on != f.get("on", false):
		f["on"] = on
		world.touch(c)
		world.changed.emit()
	if not on:
		return
	var at := middle(world, c)
	var open := world.tile_at(c) == "o"
	if someone(c, at, SEES, f.has("card")):
		_idle.erase(c)
		if not open and world.toggle_door(c):
			_slide(at)
	elif open:
		_idle[c] = _idle.get(c, 0.0) + step
		if _idle[c] > STAY and not someone(c, at, 0.0, false):
			_idle.erase(c)
			if world.toggle_door(c):
				_slide(at)


func _slide(at: Vector2) -> void:
	Sfx.play("carslide", at, -5.0, 1.25)
	world.make_noise(at, 45.0)


## 문 앞에 누가 있는지. mine = 카드가 있는 사람(나와 같이 사는 사람)만. far = 0이면 문간에 걸친 몸만
func someone(c: Vector2i, at: Vector2, far: float, mine: bool) -> bool:
	for group: String in ["residents", "kids"] if mine else ["residents", "kids", "customers", "raiders", "animals", "zombies"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if _by(c, at, n.position, far) and int(n.get("level") if n.get("level") != null else 0) == 0:
				return true
	return player.level == 0 and _by(c, at, player.position, far)


func _by(c: Vector2i, at: Vector2, pos: Vector2, far: float) -> bool:
	return pos.distance_squared_to(at) < far * far if far > 0.0 else absf(pos.x - at.x) < 80.0 and absf(pos.y - at.y) < 80.0 and world.in_doorway(c, pos, 13.0)


# ---------------------------------------------------------------- 저장

static func write(w: WorldMap, s: Sector) -> Array:
	var out: Array = []
	for c: Vector2i in w.fits:
		if s.has(c):
			out.append([c.x, c.y, w.fits[c]])
	return out


static func parse(d: Dictionary) -> Dictionary:
	var f := {}
	for k: String in d:
		match k:
			"hp", "plate", "bar": f[k] = float(d[k])
			"way": f[k] = int(d[k])
			_: f[k] = d[k]
	return f


static func read(list: Array) -> Dictionary:
	var out := {}
	for one: Array in list:
		out[Vector2i(int(one[0]), int(one[1]))] = parse(one[2])
	return out


# ---------------------------------------------------------------- 그리기

## 새 문짝의 그림. 원래의 문이면 빈 배열
static func art(w: WorldMap, c: Vector2i) -> Array:
	var k := leaf(w, c)
	return Art.at("own_leaf_" + k) if k != "" and Art.has("own_leaf_" + k) else []


## 화면에 보이는 면(남쪽이나 동쪽)이 집 안쪽인지
static func seen_inside(f: Dictionary) -> bool:
	return int(f.get("way", -1)) in [WorldMap.DIRS.find(Vector2i.DOWN), WorldMap.DIRS.find(Vector2i.RIGHT)]


## 문짝 한 장을 그 자리의 크기(size)로. open은 0 ~ 1이고, 센서문이면 옆으로 밀려 들어가요
static func panel(m: IsoView.Mesh2, e: Array, foot: Vector2, slope: float, x: float, size: Vector2, shake: float, open: float, slides: bool, tint: Color) -> void:
	var uv: Vector2 = e[2]
	var a := foot + Vector2(x, x * slope)
	var from := 0.0
	var far := size.x
	var lean := Vector2.ZERO
	if slides:
		from = clampf(open, 0.0, 0.9) * uv.x
		far = size.x * (1.0 - clampf(open, 0.0, 0.9))
	elif open > 0.0:
		far *= lerpf(1.0, 0.16, clampf(open, 0.0, 1.0))
		lean = Vector2(0, -open * 5.0)
	var b := a + Vector2(far, far * slope) + lean + Vector2(-absf(shake) * 0.4, shake * 1.4)
	var up := Vector2(0, size.y)
	m.quad(e, PackedVector2Array([a - up, b - up, b, a]), PackedVector2Array([Vector2(from, 0), Vector2(uv.x, 0), uv, Vector2(from, uv.y)]), tint)


## 문짝 위에 덧그리는 것들: 덧댄 철판, 질러 둔 빗장, 센서와 카드 인식기
static func extras(m: IsoView.Mesh2, f: Dictionary, foot: Vector2, slope: float, x: float, size: Vector2, shake: float, closed: bool, tint: Color) -> void:
	if closed and f.has("plate"):
		panel(m, Art.at("own_leafplate"), foot, slope, x, size, shake, 0.0, false, tint)
	if f.has("bar") and seen_inside(f):
		var down: bool = f.get("down", false) and closed
		m.face(Art.at("own_bar" if down else "own_barhook"), foot, slope, x - 2.5, 26.0 + shake * 0.8, tint)
	if f.get("leaf", "") == "slide":
		var on: bool = f.get("on", false)
		var lamp := foot + Vector2(x + size.x * 0.5, (x + size.x * 0.5) * slope - size.y - 3.2)
		m.face(Art.at("own_eye"), foot, slope, x + size.x * 0.5 - 4.0, size.y + 0.6, tint)
		m.circle(lamp + Vector2(2.4, 0), 0.8, Color("7be07a") if on else Color("5a2a26"))
		if f.has("card"):
			var u := x + size.x + 1.2
			m.face(Art.at("own_card"), foot, slope, u, 27.0, tint)
			m.circle(foot + Vector2(u + 2.2, (u + 2.2) * slope - 35.0), 0.7, Color("7be07a") if on else Color("5a2a26"))


## 어디에 다는지: 바라보는 문의 테두리
static func draw_ghost(v: IsoView, item: Dictionary) -> bool:
	var id: String = item["id"]
	if not id.begins_with("d:"):
		return false
	var p := v.player
	var c := target(p)
	if c == NONE:
		return true
	var k := Sector.leaf_of(v.world.edge_of(c))
	var e := Carpentry.key(c, WorldMap.DIRS[k] if k >= 0 else -p.facing)
	var fine := why_not(p, id.substr(2)) == "" and Masonry.can(p, cost_of(p, item))
	var col := Color("dff2df") if fine else Color(1.0, 0.45, 0.4)
	var a := Carpentry._p(v, e, 0.16, 0.0)
	var b := Carpentry._p(v, e, 0.84, 0.0)
	var up := Vector2(0, -62)
	var pts := PackedVector2Array([a + up, b + up, b, a])
	v._m.poly(pts, Color(col, 0.2))
	for i in 4:
		v._m.line(pts[i], pts[(i + 1) % 4], Color(col, 0.7), 2.0)
	return true
