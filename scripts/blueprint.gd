class_name Blueprint
extends RefCounted
## 설계도: 지을 것을 땅에 분필로 먼저 그려 두어요. 재료는 그릴 때가 아니라 지을 때 들어요.
## 집 한 채를 통째로 그릴 수도 있고(SHAPES), 짓기 창의 단추를 켜고 벽 하나씩 그릴 수도 있어요.
## 그린 데를 보고 E를 누르면 그대로 짓고, '집 손보기'를 맡은 주민은 보관함에서 재료를 날라 알아서 지어요 (upkeep.gd).
## world.plots: Vector4i(x, y, z, 겹) -> {"id", "m", "rot"}. 겹 0은 변(z는 Carpentry.key의 z), 1 마루, 2 계단, 3 지붕

const NONE := Vector4i(-1, -1, -1, -1)
const LAYERS := {"floor": 1, "stair": 2, "roof": 3}
const ORDER := [1, 0, 3, 2]        # 마루, 벽, 지붕, 계단 차례로 지어요
const CHALK := Color("dcebf5")
## 집 모양. rows는 가까운 줄부터, door는 문이 난 칸(앞줄), at은 따로 정한 변: "오른쪽 앞뒤 쪽" -> 조각. 쪽은 F 앞, B 뒤, L 왼쪽, R 오른쪽
const SHAPES := {
	"hut": {"name": "오두막 설계도", "rows": ["###", "###", "###"], "door": 1, "at": {"0 1 L": "window", "2 1 R": "window"}, "desc": "세 칸짜리 방 하나. 창이 양옆에 난다"},
	"house": {"name": "방 두 칸 집 설계도", "rows": ["#####", "#####", "#####", "#####"], "door": 2,
		"at": {"0 0 F": "window", "4 0 F": "window", "0 3 L": "window", "4 3 R": "window", "2 3 B": "window", "0 1 B": "wall", "1 1 B": "wall", "2 1 B": "wall", "3 1 B": "door", "4 1 B": "wall"}, "desc": "앞에는 거실, 뒤에는 침실"},
	"ell": {"name": "ㄱ자 집 설계도", "rows": ["###..", "###..", "#####", "#####"], "door": 1,
		"at": {"0 0 F": "window", "0 2 L": "window", "4 2 R": "window", "4 2 F": "window", "2 3 B": "window", "3 2 L": "door", "3 3 L": "wall"}, "desc": "안마당을 끼고 꺾인 집"},
	"garage": {"name": "차고 설계도", "rows": ["####", "####", "####", "####"], "door": 1, "at": {"1 0 F": "shutter", "2 0 F": "shutter", "3 2 R": "door", "0 2 L": "window"}, "desc": "셔터 두 칸으로 차가 드나든다. 옆문이 따로 있다"},
	"yard": {"name": "마당 담 설계도", "rows": ["########", "########", "########", "########", "########", "########", "########"], "door": 3, "edge": "yard", "bare": true, "at": {"3 0 F": "ygate", "4 0 F": "ygate"}, "desc": "여덟 칸 너비를 담으로 두르고 앞에 널대문을 낸다"},
}

static var drawing := false        # 짓기 창에서 '그려만 두기'를 켰는지
static var mat := "wood"           # 집 모양에 쓸 재료 (짓기 창)


static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in SHAPES:
		out.append({"id": "b:" + k, "name": SHAPES[k]["name"], "cost": {}, "zone": false, "cat": "plan", "desc": SHAPES[k]["desc"]})
	out.append({"id": "b:rub", "name": "설계도 지우기", "cost": {}, "zone": false, "cat": "plan", "desc": "바라보는 데서 이어진 분필 선을 모두 문질러 지운다"})
	return out


## 그려 둘 수 있는 것인지
static func fits(id: String) -> bool:
	return id.begins_with("c:") and (Carpentry.PIECES.has(Carpentry.cut(id)[0]) and Carpentry.cut(id)[0] != "draw" or LAYERS.has(Carpentry.cut(id)[0]))


## 이 재료로 된 조각이 없으면 판자로
static func _mat(id: String, m: String) -> String:
	return m if not Carpentry.entry(id, m).is_empty() else "wood"


static func cost(world: WorldMap, k: Vector4i) -> Dictionary:
	var one: Dictionary = world.plots[k]
	return Carpentry.entry(one["id"], one["m"]).get("cost", {})


static func title(world: WorldMap, k: Vector4i) -> String:
	var one: Dictionary = world.plots[k]
	return Carpentry.entry(one["id"], one["m"]).get("name", "")


# ---------------------------------------------------------------- 그려 두기

static func _put(world: WorldMap, k: Vector4i, id: String, m: String, rot := 0) -> void:
	world.plots[k] = {"id": id, "m": _mat(id, m), "rot": rot}
	world.touch(Vector2i(k.x, k.y))


static func rub(world: WorldMap, k: Vector4i) -> void:
	if world.plots.erase(k):
		world.touch(Vector2i(k.x, k.y))


## 바라보는 데에 조각 하나를 그려요. 같은 것을 다시 짚으면 지워요
static func mark(p: Player, item: Dictionary) -> void:
	var w := p.world
	var id := Carpentry.cut(item["id"])[0]
	var m := Carpentry.cut(item["id"])[1]
	var here := w.cell_of(p.position)
	var front := here + p.facing
	var e := Carpentry.key(here, p.facing)
	var k := Vector4i(front.x, front.y, 0, LAYERS[id]) if LAYERS.has(id) else Vector4i(e.x, e.y, e.z, 0)
	if w.plots.get(k, {}).get("id", "") == id and w.plots[k]["m"] == m:
		rub(w, k)
		Sfx.play("rustle", p.position, -6.0)
		return
	var why := _no_room(p, front)
	if k.w == 0 and w.built.has(e) or k.w > 0 and w.slabs.get(front, {}).has(id):
		why = "이미 막혀 있다" if k.w == 0 else "여기에는 지을 수 없다"
	if why != "":
		p.message.emit(why)
		return
	_put(w, k, id, m, WorldMap.DIRS.find(p.facing))
	Sfx.play("rustle", p.position, -6.0)


static func _no_room(p: Player, c: Vector2i) -> String:
	var w := p.world
	if p.level > 0 or w.floors.now > 0 or c.y < 0 or not w.inside(c) or w.building_at(c) >= 0:
		return "여기에는 지을 수 없다"
	if w.is_settlement(c):
		return "남의 터에는 지을 수 없다"
	return "" if ".,:fdo^".contains(w.tile_at(c)) or w.facilities.has(c) else "여기에는 지을 수 없다"


## 집 모양의 (오른쪽 u, 앞으로 v) 칸
static func _cell(shape: Dictionary, here: Vector2i, f: Vector2i, u: int, v: int) -> Vector2i:
	return here + f * (v + 1) + Vector2i(-f.y, f.x) * (u - int(shape["door"]))


static func has(shape: Dictionary, u: int, v: int) -> bool:
	return v >= 0 and v < shape["rows"].size() and u >= 0 and u < String(shape["rows"][v]).length() and shape["rows"][v][u] == "#"


## 이 집 모양을 여기서 dir 쪽으로 놓았을 때의 조각들: Vector4i -> 조각 이름
static func layout(shape: Dictionary, here: Vector2i, f: Vector2i) -> Dictionary:
	var out := {}
	var right := Vector2i(-f.y, f.x)
	var ways := {"F": [0, -1, -f], "B": [0, 1, f], "L": [-1, 0, -right], "R": [1, 0, right]}
	for v in shape["rows"].size():
		for u in String(shape["rows"][v]).length():
			if not has(shape, u, v):
				continue
			var c := _cell(shape, here, f, u, v)
			if not shape.has("bare"):
				out[Vector4i(c.x, c.y, 0, 1)] = "floor"
				out[Vector4i(c.x, c.y, 0, 3)] = "roof"
			for s: String in ways:
				var id: String = shape["at"].get("%d %d %s" % [u, v, s], "")
				if id == "" and not has(shape, u + ways[s][0], v + ways[s][1]):
					id = "door" if s == "F" and v == 0 and u == shape["door"] else shape.get("edge", "wall")
				if id != "":
					var e := Carpentry.key(c, ways[s][2])
					out[Vector4i(e.x, e.y, e.z, 0)] = id
	return out


## 집 한 채를 통째로 그릴 수 없는 까닭
static func why_not(p: Player, id: String) -> String:
	if id == "rub":
		return "" if near(p) != NONE else "지울 설계도가 없다"
	var here := p.world.cell_of(p.position)
	for k: Vector4i in layout(SHAPES[id], here, p.facing):
		if k.w != 0 or SHAPES[id].has("bare"):
			var why := _no_room(p, Vector2i(k.x, k.y))
			if why != "":
				return "집이 들어설 자리가 모자란다"
	return ""


## B로 고른 집 모양을 앞에 그려요
static func build(p: Player, item: Dictionary) -> void:
	var id := String(item["id"]).substr(2)
	var w := p.world
	if p.busy_hands():
		return
	var why := why_not(p, id)
	if why != "":
		p.message.emit(why)
		return
	var here := w.cell_of(p.position)
	var dir := p.facing
	p.begin_chore(1.5 if id == "rub" else 5.0, func() -> void:
		if id == "rub":
			for k: Vector4i in joined(w, near(p)):
				rub(w, k)
			p.message.emit("분필 선을 문질러 지웠다")
			return
		if w.cell_of(p.position) != here or p.facing != dir or why_not(p, id) != "":
			p.message.emit("자리에서 벗어났다")
			return
		var plan := layout(SHAPES[id], here, dir)
		for k: Vector4i in plan:
			var c := Vector2i(k.x, k.y)
			if k.w == 0 and w.built.has(Vector3i(k.x, k.y, k.z)) or k.w > 0 and w.slabs.get(c, {}).has(plan[k]):
				continue
			_put(w, k, plan[k], mat)
		p.gain_tree_xp("engineer", 4.0)
		p.message.emit("땅에 집 모양을 그려 두었다. 이제 재료를 날라 지으면 된다"), "rustle")


## 바라보는 칸이나 선 칸에 그려 둔 것 하나
static func near(p: Player) -> Vector4i:
	var w := p.world
	if w.plots.is_empty():
		return NONE
	var here := w.cell_of(p.position)
	for c: Vector2i in [here + p.facing, here]:
		for l: int in ORDER:
			if l > 0 and w.plots.has(Vector4i(c.x, c.y, 0, l)):
				return Vector4i(c.x, c.y, 0, l)
		for dir: Vector2i in WorldMap.DIRS:
			var e := Carpentry.key(c, dir)
			if w.plots.has(Vector4i(e.x, e.y, e.z, 0)):
				return Vector4i(e.x, e.y, e.z, 0)
	return NONE


## 맞닿아 이어진 설계도 전부
static func joined(world: WorldMap, k: Vector4i) -> Array:
	var seen := {k: true}
	var queue: Array[Vector4i] = [k]
	while not queue.is_empty():
		var q: Vector4i = queue.pop_back()
		for y in range(-1, 2):
			for x in range(-1, 2):
				for l in 5:
					var n := Vector4i(q.x + x, q.y + y, 2 if l == 4 else 0, l & 3)
					if world.plots.has(n) and not seen.has(n):
						seen[n] = true
						queue.append(n)
	return seen.keys() if k != NONE else []


# ---------------------------------------------------------------- 그린 대로 짓기

## 이 조각을 지을 때 설 수 있는 칸과 바라볼 쪽: [[칸, 쪽], …]
static func stands(world: WorldMap, k: Vector4i) -> Array:
	var out := []
	var c := Vector2i(k.x, k.y)
	if k.w == 0:
		var dir: Vector2i = WorldMap.DIRS[k.z]
		out = [[c, dir], [c + dir, -dir]]
	else:
		for dir: Vector2i in WorldMap.DIRS:
			if not world.barred(c, dir):
				out.append([c + dir, -dir])
	return out.filter(func(a: Array) -> bool: return world.walkable(a[0], 0))


## 바라보는 데에 그려 둔 것 가운데 지금 지을 차례인 것
static func at_hand(p: Player) -> Vector4i:
	var w := p.world
	if w.plots.is_empty() or p.level != 0 or w.floors.now != 0 or p.vehicle != null:
		return NONE
	var here := w.cell_of(p.position)
	var front := here + p.facing
	var e := Carpentry.key(here, p.facing)
	for l: int in ORDER:
		var k := Vector4i(e.x, e.y, e.z, 0) if l == 0 else Vector4i(front.x, front.y, 0, l)
		if w.plots.has(k) and Carpentry.why_not(p, w.plots[k]["id"]) == "":
			return k
	return NONE


static func hint(p: Player) -> String:
	var k := at_hand(p)
	return "" if k == NONE else "E: %s 짓기" % title(p.world, k)


static func use(p: Player) -> bool:
	var k := at_hand(p)
	if k == NONE:
		return false
	var one: Dictionary = p.world.plots[k]
	Carpentry.build(p, Carpentry.entry(one["id"], one["m"]))
	return true


## 조각이 섰으니 그 자리의 선을 지워요 (carpentry.gd의 raise와 lay)
static func done(world: WorldMap, x: int, y: int, z: int, layer: int) -> void:
	if not world.plots.is_empty():
		world.plots.erase(Vector4i(x, y, z, layer))


# ---------------------------------------------------------------- 저장

static func write(world: WorldMap, s: Sector) -> Array:
	var out := []
	for k: Vector4i in world.plots:
		if s.has(Vector2i(k.x, k.y)):
			var one: Dictionary = world.plots[k]
			out.append([k.x, k.y, k.z, k.w, one["id"], one["m"], one["rot"]])
	return out


static func read(a: Array) -> Dictionary:
	var out := {}
	for one: Array in a:
		out[Vector4i(int(one[0]), int(one[1]), int(one[2]), int(one[3]))] = {"id": String(one[4]), "m": String(one[5]), "rot": int(one[6])}
	return out


# ---------------------------------------------------------------- 그림

## 땅에 그은 분필 선. 도면처럼 벽은 두 줄, 창은 세 줄, 문은 열리는 쪽의 반원으로 보여 줘요
static func draw(v: IsoView) -> void:
	if v.world.plots.is_empty() or v.world.floors.now > 0:
		return
	for k: Vector4i in v.world.plots:
		var at := v._iso_t(k.x + 0.5, k.y + 0.5)
		if v._view.grow(80.0).has_point(at):
			_line(v, k, v.world.plots[k]["id"], Color(CHALK, 0.8))


static func _line(v: IsoView, k: Vector4i, id: String, col: Color) -> void:
	var m := v._m
	if k.w > 0:
		var p := PackedVector2Array([v._iso_t(k.x, k.y), v._iso_t(k.x + 1, k.y), v._iso_t(k.x + 1, k.y + 1), v._iso_t(k.x, k.y + 1)])
		match k.w:
			1:
				m.poly(p, Color(col, 0.07 * col.a))
				for i in 3:
					m.line(p[0].lerp(p[3], (i + 0.5) / 3.0).lerp(p[1].lerp(p[2], (i + 0.5) / 3.0), 0.1), p[1].lerp(p[2], (i + 0.5) / 3.0).lerp(p[0].lerp(p[3], (i + 0.5) / 3.0), 0.1), Color(col, 0.16 * col.a), 1.0)
			2:
				for i in 4:
					m.line(p[0].lerp(p[3], (i + 0.5) / 4.0), p[1].lerp(p[2], (i + 0.5) / 4.0), Color(col, 0.7 * col.a), 1.4)
			3:                             # 지붕이 덮일 칸은 모서리에 작은 엇각
				for i in 4:
					var mid := (p[0] + p[2]) * 0.5
					m.line(p[i].lerp(mid, 0.18), p[i].lerp(mid, 0.4), Color(col, 0.45 * col.a), 1.2)
		return
	var at := func(u: float, w: float) -> Vector2:
		return v._iso_t(k.x + u, k.y + w) if k.z == 0 else v._iso_t(k.x + w, k.y + u)
	var from := 0.0
	var to := 1.0
	if Carpentry.PIECES[id].has("leaf"):
		from = 0.14
		to = 0.86
		for u: Array in [[0.0, from], [to, 1.0]]:
			for w: float in [-0.06, 0.06]:
				m.line(at.call(u[0], w), at.call(u[1], w), col, 1.6)
		if id == "shutter":
			for i in 5:
				m.line(at.call(lerpf(from, to, i / 5.0), 0.0), at.call(lerpf(from, to, (i + 0.55) / 5.0), 0.0), col, 1.8)
			return
		var last: Vector2 = at.call(to, 0.0)
		for i in range(1, 9):
			var a := PI * 0.5 * i / 8.0
			var next: Vector2 = at.call(from + cos(a) * (to - from), -sin(a) * (to - from))
			m.line(last, next, Color(col, 0.6 * col.a), 1.2)
			last = next
		m.line(last, at.call(from, 0.0), col, 1.6)
		return
	for w: float in ([-0.07, 0.0, 0.07] if id == "window" else ([0.0] if Carpentry.PIECES[id].has("low") or Carpentry.PIECES[id].has("mid") else [-0.06, 0.06])):
		m.line(at.call(from, w), at.call(to, w), col, 1.8)
	if Carpentry.PIECES[id].has("low") or Carpentry.PIECES[id].has("mid"):
		for u: float in [0.0, 0.5, 1.0]:
			m.line(at.call(u, -0.07), at.call(u, 0.07), col, 1.6)


## 놓을 자리를 비쳐 보여 줘요. 그렸으면 true
static func draw_ghost(v: IsoView, item: Dictionary) -> bool:
	var p := v.player
	var one: String = item["id"]
	if p.level > 0 or v.world.floors.now > 0:
		return false
	var here := v.world.cell_of(p.position)
	if one == "b:rub":
		for k: Vector4i in joined(v.world, near(p)):
			_line(v, k, v.world.plots[k]["id"], Color(1.0, 0.5, 0.4))
		return true
	if one.begins_with("b:"):
		var col := Color("a8e0ff") if why_not(p, one.substr(2)) == "" else Color(1.0, 0.45, 0.4)
		var plan := layout(SHAPES[one.substr(2)], here, p.facing)
		for k: Vector4i in plan:
			_line(v, k, plan[k], col)
		return true
	if not drawing or not fits(one):
		return false
	var id := Carpentry.cut(one)[0]
	var front := here + p.facing
	var e := Carpentry.key(here, p.facing)
	_line(v, Vector4i(front.x, front.y, 0, LAYERS[id]) if LAYERS.has(id) else Vector4i(e.x, e.y, e.z, 0), id, Color("a8e0ff") if _no_room(p, front) == "" else Color(1.0, 0.45, 0.4))
	return true


## 짓기 창의 칸: 파란 종이에 그린 작은 도면
static func sketch(c: UiPanel, one: String, r: Rect2, dim := 1.0) -> void:
	var side := minf(r.size.x, r.size.y)
	var box := Rect2(r.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	c.draw_rect(box, Color(Color("2c4f7c"), dim))
	for i in range(1, 6):
		c.draw_line(box.position + Vector2(side * i / 6.0, 0), box.position + Vector2(side * i / 6.0, side), Color(1, 1, 1, 0.07 * dim), 1.0)
		c.draw_line(box.position + Vector2(0, side * i / 6.0), box.position + Vector2(side, side * i / 6.0), Color(1, 1, 1, 0.07 * dim), 1.0)
	var col := Color(CHALK, dim)
	if not SHAPES.has(one.substr(2)):
		c.draw_line(box.position + box.size * 0.25, box.position + box.size * 0.75, col, 2.0)
		c.draw_line(box.position + Vector2(side * 0.75, side * 0.25), box.position + Vector2(side * 0.25, side * 0.75), col, 2.0)
		return
	var shape: Dictionary = SHAPES[one.substr(2)]
	var plan := layout(shape, Vector2i(int(shape["door"]), 0), Vector2i.UP)
	var wide: int = String(shape["rows"][0]).length()
	var high: int = shape["rows"].size()
	var t := side * 0.8 / maxi(wide, high)
	var o := box.get_center() + Vector2(-wide * t * 0.5, high * t * 0.5)
	for k: Vector4i in plan:
		if k.w != 0:
			continue
		var a := o + Vector2(k.x, k.y) * t
		var along := Vector2(t, 0) if k.z == 0 else Vector2(0, t)
		if Carpentry.PIECES[plan[k]].has("leaf"):
			c.draw_arc(a, t * 0.9, 0.0 if k.z == 0 else PI * 0.5, -PI * 0.5 if k.z == 0 else 0.0, 8, Color(col, 0.6 * dim), 1.0)
			continue
		c.draw_line(a, a + along, Color(col, (0.45 if plan[k] == "window" else 1.0) * dim), 2.0)
