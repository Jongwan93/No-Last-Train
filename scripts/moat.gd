class_name Moat
extends Node
## 집 둘레를 지키는 큰 것들: 해자(파면 물이 고여요), 들어 올리는 다리, 저절로 열리는 차고 셔터.
## 해자는 못 건너는 데가 아니에요. 빠지면 허우적거리느라 아주 느려지고, 그동안 쏘기 좋아요. 차는 엔진에 물이 들어가요.
## 해자 = world.slabs[칸]["moat"], 내려와 있는 다리 = 그 칸의 "deck", 다리의 기둥 = world.built의 "draw" 조각 (way 뻗은 쪽, n 길이, up 들었는지)

const DEPTH := 0.8                 # 해자의 깊이 (world.depth_at과 같은 잣대)
const MIRE := 0.3                  # 해자 속에서의 걸음
const SPAN := 3                    # 다리가 건널 수 있는 칸
const NEAR := 210.0                # 차가 이만큼 다가오면 셔터가 열려요
const SHUT := 1.6                  # 차가 떠나고 닫히기까지

var world: WorldMap
var player: Player
var _beat := 0.0
var _own := {}                     # 저절로 연 셔터 → 비어 있던 시간

static var _turn := {}             # 다리나 셔터(변) → 지금 얼마나 움직였는지 0~1


## 이 칸이 물이 고인 해자인지 (다리가 덮은 데는 아니에요)
static func wet(w: WorldMap, c: Vector2i) -> bool:
	var s: Dictionary = w.slabs.get(c, {})
	return s.has("moat") and not s.has("deck")


# ---------------------------------------------------------------- 파고 놓기

static func why_not(p: Player, id: String) -> String:
	var w := p.world
	var here := w.cell_of(p.position)
	var c := here + p.facing
	if p.level > 0 or w.floors.now > 0 or here.y < 0 or not w.inside(c) or w.barred(here, p.facing) or w.is_settlement(c):
		return "여기에는 지을 수 없다"
	if id == "moat":
		if wet(w, c):
			return ""
		if not w.tile_at(c) in [",", ":"] or w.slabs.has(c) or w.building_at(c) >= 0:
			return "흙이 드러난 땅을 파야 한다"
		if w.things_on(c) or w.parked.has(c) or w.facilities.has(c) or w.roof_of(c) > 0:
			return "여기에는 지을 수 없다"
		return ""
	if not wet(w, c):
		return "해자를 바라보고 놓아야 한다"
	if span(w, here, p.facing) == 0:
		return "건너편까지 닿지 않는다. 세 칸까지 놓을 수 있다"
	return "이미 막혀 있다" if w.built.has(Carpentry.key(here, p.facing)) else ""


## 여기서 dir 쪽으로 건너야 하는 해자의 폭. 너무 넓으면 0
static func span(w: WorldMap, here: Vector2i, dir: Vector2i) -> int:
	for n in range(1, SPAN + 1):
		if not wet(w, here + dir * n):
			return 0
		if not wet(w, here + dir * (n + 1)):
			return n if w.walkable(here + dir * (n + 1), 0) and not w.barred(here + dir * n, dir) else 0
	return 0


static func build(p: Player, item: Dictionary, id: String) -> void:
	var w := p.world
	var why := why_not(p, id)
	var here := w.cell_of(p.position)
	var dir := p.facing
	var c := here + dir
	if id == "moat" and why == "" and not Cellar.has_tool(p):
		why = "삽이나 곡괭이가 있어야 한다"
	if id == "bridge" and why == "" and not Bench.has_tool(p, "hammer"):
		why = "망치가 있어야 한다"
	var fill := id == "moat" and wet(w, c)
	var cost: Dictionary = {"clay": 2} if fill else item["cost"]
	if why == "" and not Masonry.can(p, cost):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(cost)
	if why == "" and id == "moat" and p.stamina < 10.0:
		why = "숨이 차서 팔이 안 올라간다"
	if why != "":
		p.message.emit(why)
		return
	p.begin_chore((9.0 if id == "moat" else 22.0) * p.perk_f("build_time", 1.0), func() -> void:
		if p.facing != dir or w.cell_of(p.position) != here or why_not(p, id) != "" or not Masonry.can(p, cost):
			p.message.emit("자리에서 벗어났다")
			return
		Masonry.pay(p, cost)
		if id == "bridge":
			span_over(w, here, dir)
			Carpentry._noise(p)
			return
		p.stamina -= 10.0
		if fill:
			w.slabs.erase(c)
		else:
			w.slabs[c] = {"moat": true}
			p.add_item("clay", 2)
			p.gain_tree_xp("engineer", 2.0)
		Sfx.play("splash", p.position, -8.0)
		settle(w, c), "rustle" if id == "moat" else "hammer")


static func settle(w: WorldMap, c: Vector2i) -> void:
	for y in range(-1, 2):
		for x in range(-1, 2):
			w.touch(c + Vector2i(x, y))
	var s := w._sector_at(c)
	if s != null:
		s.dirty = true
		s.stale = true
	w.changed.emit()


## 다리를 놓아요. 처음에는 내려와 있어요
static func span_over(w: WorldMap, here: Vector2i, dir: Vector2i) -> void:
	var n := span(w, here, dir)
	Carpentry.raise(w, here, dir, "draw")
	var e := Carpentry.key(here, dir)
	w.built[e].merge({"way": WorldMap.DIRS.find(dir), "n": n, "up": true}, true)
	_turn[e] = 1.0
	swing(w, e, false)


# ---------------------------------------------------------------- 도개교

## 다리의 기둥이 선 칸
static func bank(e: Vector3i, b: Dictionary) -> Vector2i:
	var pair := Carpentry.sides(e)
	return pair[0] if pair[0] + WorldMap.DIRS[int(b["way"])] == pair[1] else pair[1]


static func decks(e: Vector3i, b: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in int(b["n"]):
		out.append(bank(e, b) + WorldMap.DIRS[int(b["way"])] * (i + 1))
	return out


## 들어 올리거나(up) 내려요
static func swing(w: WorldMap, e: Vector3i, up: bool) -> void:
	var b: Dictionary = w.built[e]
	b["up"] = up
	for c in decks(e, b):
		if w.slabs.has(c):
			if up:
				w.slabs[c].erase("deck")
			else:
				w.slabs[c]["deck"] = true
			settle(w, c)
	w.bar(bank(e, b), int(b["way"]), up)
	Carpentry._changed(w, e)


## 다리가 부서지거나 뜯겼어요 (carpentry.gd의 pull)
static func drop(w: WorldMap, e: Vector3i, b: Dictionary) -> void:
	_turn.erase(e)
	for c in decks(e, b):
		if w.slabs.has(c):
			w.slabs[c].erase("deck")
			settle(w, c)


## 기둥 곁에서 바라보는 다리
static func at_hand(p: Player) -> Vector3i:
	var w := p.world
	if p.level != 0 or w.floors.now != 0 or w.built.is_empty() or p.vehicle != null:
		return Carpentry.NONE
	var here := w.cell_of(p.position)
	var e := Carpentry.key(here, p.facing)
	var b: Dictionary = w.built.get(e, {})
	return e if b.get("id", "") == "draw" and bank(e, b) == here else Carpentry.NONE


static func hint(p: Player) -> String:
	var e := at_hand(p)
	return "" if e == Carpentry.NONE else ("E: 다리 내리기" if p.world.built[e]["up"] else "E: 다리 들어 올리기")


static func use(p: Player) -> bool:
	var e := at_hand(p)
	if e == Carpentry.NONE:
		return false
	if p.busy_hands():
		return true
	p.begin_chore(2.4, func() -> void:
		if at_hand(p) != e:
			return
		var w := p.world
		var up: bool = not w.built[e]["up"]
		swing(w, e, up)
		Sfx.play("creak", p.position, 2.0, 0.65)
		w.make_noise(p.position, 260.0)
		p.message.emit("다리가 삐걱거리며 일어선다" if up else "다리가 건너편에 쿵 하고 닿는다"), "creak")
	return true


# ---------------------------------------------------------------- 차고 셔터와 움직임

## 이 문 칸에 달린 것이 셔터인지
static func shutter(w: WorldMap, c: Vector2i) -> bool:
	return WorldMap.DIRS.any(func(d: Vector2i) -> bool:
		var b: Dictionary = w.built.get(Carpentry.key(c, d), {})
		return b.get("id", "") == "shutter" and b.get("at", Vector2i(-1, -1)) == c)


## 차가 올라설 수 있는, 내가 깐 바닥이나 열린 셔터 밑인지 (vehicle.gd)
static func garage(w: WorldMap, c: Vector2i, t: String) -> bool:
	if t == "o" and shutter(w, c):
		return true
	var s: Dictionary = w.slabs.get(c, {})
	return t in ["f", "o"] and s.has("floor") and not s.has("pier") and not s.has("stair") and not w.facilities.has(c)


func _process(delta: float) -> void:
	for e: Vector3i in _turn.keys():
		var b: Dictionary = world.built.get(e, {})
		if b.is_empty() or not b["id"] in ["draw", "shutter"]:
			_turn.erase(e)
			continue
		var goal := float(b["up"]) if b["id"] == "draw" else float(world.tile_at(b["at"]) == "o")
		_turn[e] = move_toward(_turn[e], goal, delta / (1.3 if b["id"] == "draw" else 0.9))
	_beat -= delta
	if _beat > 0.0 or world.built.is_empty():
		return
	_beat = 0.2
	for e: Vector3i in world.built.keys():
		if world.built.has(e) and world.built[e]["id"] == "shutter":
			_mind(e, world.built[e])


## 전기가 들어오면 내가 모는 차를 알아보고 열었다가, 지나가면 닫아요
func _mind(e: Vector3i, b: Dictionary) -> void:
	var at: Vector2i = b["at"]
	if not _turn.has(e):
		_turn[e] = float(world.tile_at(at) == "o")
	if not world.power_at(at) or world.broken_doors.has(at):
		return
	var mid := Carpentry.middle(e)
	var car := player.vehicle != null and player.level == 0 and player.position.distance_to(mid) < NEAR
	if world.tile_at(at) == "d":
		if car and world.toggle_door(at):
			_own[e] = 0.0
			Sfx.play("carslide", mid, -2.0, 0.7)
			world.make_noise(mid, 180.0)
	elif _own.has(e):
		_own[e] = 0.0 if car or _under(e) else _own[e] + 0.2
		if _own[e] > SHUT and world.toggle_door(at):
			_own.erase(e)
			Sfx.play("carslide", mid, -2.0, 0.6)


## 셔터 밑에 무엇이 걸려 있는지
func _under(e: Vector3i) -> bool:
	for group: String in ["zombies", "residents", "customers", "raiders", "kids", "animals"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if Carpentry.touching(e, n.position, 16.0):
				return true
	return Carpentry.touching(e, player.position, 16.0) or world.parked.has(Carpentry.sides(e)[0]) or world.parked.has(Carpentry.sides(e)[1])


# ---------------------------------------------------------------- 그림

## 해자의 물 위에 덧그려요: 뒤쪽 두 면의 흙벽, 다리 널
static func draw(v: IsoView, x: int, y: int) -> void:
	var c := Vector2i(x, y)
	var w := v.world
	for k in 2:
		var n := c + (Vector2i.UP if k == 0 else Vector2i.LEFT)
		if w.slabs.get(n, {}).has("moat") or w.tile_at(n) == "~":
			continue
		var a := v._iso_t(x, y) if k == 0 else v._iso_t(x, y + 1)
		var b := v._iso_t(x + 1, y) if k == 0 else v._iso_t(x, y)
		var mud := Color("6b4f34").darkened(0.1 + 0.18 * k)
		v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 11), a + Vector2(0, 11)]), mud)
		v._m.poly(PackedVector2Array([a + Vector2(0, 8), b + Vector2(0, 8), b + Vector2(0, 12), a + Vector2(0, 12)]), Color(0.1, 0.08, 0.05, 0.45))
		for i in 4:
			var h := Region._hash(x * 7 + i, y * 13 + k)
			var q := a.lerp(b, ((h & 31) + 0.5) / 32.0)
			v._m.line(q, q + Vector2(((h >> 5) & 3) - 1.5, 3.0 + ((h >> 7) & 3)), mud.lightened(0.16) if i % 2 else Color("5d7034"), 1.4)
	for k in 2:                            # 앞쪽 기슭의 풀
		var n := c + (Vector2i.DOWN if k == 0 else Vector2i.RIGHT)
		if not w.slabs.get(n, {}).has("moat"):
			var a := v._iso_t(x, y + 1) if k == 0 else v._iso_t(x + 1, y + 1)
			var b := v._iso_t(x + 1, y + 1) if k == 0 else v._iso_t(x + 1, y)
			v._m.line(a, b, Color(0.32, 0.36, 0.17, 0.8), 2.4)
	if w.slabs[c].has("deck"):
		var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
		var ns := false
		for e: Vector3i in w.built:
			if w.built[e]["id"] == "draw" and c in decks(e, w.built[e]):
				ns = int(w.built[e]["way"]) < 2
		_boards(v, pts[0].lerp(pts[1], 0.06) if ns else pts[0].lerp(pts[3], 0.06), pts[1].lerp(pts[0], 0.06) if ns else pts[3].lerp(pts[0], 0.06), pts[2].lerp(pts[3], 0.06) if ns else pts[2].lerp(pts[1], 0.06), pts[3].lerp(pts[2], 0.06) if ns else pts[1].lerp(pts[2], 0.06), 5, 1.0)


## 가로로 댄 널 한 판. a-b가 가까운 끝, d-c가 먼 끝
static func _boards(v: IsoView, a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int, alpha: float) -> void:
	v._m.poly(PackedVector2Array([a + Vector2(0, 4), b + Vector2(0, 4), c + Vector2(0, 4), d + Vector2(0, 4)]), Color(0.16, 0.11, 0.07, alpha))
	for i in n:
		var k0 := float(i) / n
		var k1 := (i + 0.9) / n
		v._m.poly(PackedVector2Array([a.lerp(d, k0), b.lerp(c, k0), b.lerp(c, k1), a.lerp(d, k1)]), Color(Color("9b7447").darkened(0.05 * float((i * 7) % 4)), alpha))
	for k: float in [0.1, 0.9]:
		v._m.line(a.lerp(b, k), d.lerp(c, k), Color(0.27, 0.28, 0.29, alpha), 2.6)


## 다리의 기둥과 줄, 들려 있거나 움직이는 널
static func draw_gate(v: IsoView, e: Vector3i, b: Dictionary, alpha: float) -> void:
	var k: float = _turn.get(e, float(b.get("up", false)))
	var dir := WorldMap.DIRS[int(b.get("way", 0))]
	var n: float = b.get("n", 2)
	var lean := k * PI * 0.5
	var ends: Array[Vector2] = []
	for u: float in [0.06, 0.94]:
		var foot := Vector2(e.x + u, e.y) if e.z == 0 else Vector2(e.x, e.y + u)
		var far := foot + Vector2(dir) * n * cos(lean)
		ends.append(v._iso_t(foot.x, foot.y))
		ends.append(v._iso_t(far.x, far.y) - Vector2(0, n * 36.0 * sin(lean)))
	if k > 0.02:
		_boards(v, ends[0], ends[2], ends[3], ends[1], int(n * 5), alpha)
	for i in 2:
		var u := 0.0 if i == 0 else 1.0
		var top := (v._iso_t(e.x + u, e.y) if e.z == 0 else v._iso_t(e.x, e.y + u)) - Vector2(0, 66)
		v._m.line(top + Vector2(0, 4), ends[i * 2 + 1], Color(0.72, 0.6, 0.42, 0.9 * alpha), 1.6)
	for u: float in [-0.05, 0.95]:
		if e.z == 0:
			v._slab(e.x + u, e.y - 0.06, e.x + u + 0.1, e.y + 0.06, 0.0, 68.0, Color(Color("80592f"), alpha))
		else:
			v._slab(e.x - 0.06, e.y + u, e.x + 0.06, e.y + u + 0.1, 0.0, 68.0, Color(Color("80592f").darkened(0.12), alpha))
	var p0 := v._iso_t(e.x, e.y) - Vector2(0, 66)
	var p1 := (v._iso_t(e.x + 1, e.y) if e.z == 0 else v._iso_t(e.x, e.y + 1)) - Vector2(0, 66)
	v._m.line(p0, p1, Color(Color("6d4a28"), alpha), 5.0)
	v._m.line(p0 + Vector2(0, -2), p1 + Vector2(0, -2), Color(Color("a27a4c"), alpha), 1.6)


## 차고 셔터 한 칸. foot, slope는 carpentry.gd의 draw_piece와 같아요
static func draw_shutter(v: IsoView, e: Vector3i, b: Dictionary, foot: Vector2, slope: float, tall: bool, alpha: float, dim: float) -> void:
	var m := v._m
	var gone: float = _turn.get(e, 1.0 if b.has("at") and v.world.tile_at(b["at"]) == "o" else 0.0)
	var side := Vector2(32.0, 32.0 * slope)
	var iron := Color(Color("7f878c").darkened(dim), alpha)
	if not tall:
		m.poly(PackedVector2Array([foot + Vector2(0, -14), foot + side + Vector2(0, -14), foot + side, foot]), iron if gone < 0.5 else Color(iron, 0.12 * alpha))
		return
	if gone > 0.05:
		m.poly(PackedVector2Array([foot + Vector2(0, -62), foot + side + Vector2(0, -62), foot + side, foot]), Color(0.05, 0.045, 0.04, 0.35 * alpha))
	var low := gone * 56.0             # 말려 올라간 만큼
	var z := low
	var i := 0
	while z < 62.0:
		var h := minf(4.4, 62.0 - z)
		var a := foot + Vector2(1.2, 1.2 * slope - z)
		var c := foot + side * 0.965 + Vector2(0, -z)
		m.poly(PackedVector2Array([a + Vector2(0, -h), c + Vector2(0, -h), c, a]), Color(Color("a7b0b4").darkened(dim + (0.05 if i % 2 else 0.0)), alpha))
		m.line(a, c, Color(0.2, 0.23, 0.25, 0.55 * alpha), 1.0)
		m.line(a + Vector2(0, -h + 1.0), c + Vector2(0, -h + 1.0), Color(1, 1, 1, 0.14 * alpha), 0.8)
		z += h
		i += 1
	if gone < 0.9:                     # 손잡이와 경고 띠
		var h := foot + side * 0.5 + Vector2(0, -low - 7.0)
		m.line(h - side * 0.09, h + side * 0.09, Color(0.15, 0.16, 0.17, alpha), 2.4)
		m.line(foot + side * 0.05 + Vector2(0, -low - 1.4), foot + side * 0.95 + Vector2(0, -low - 1.4), Color(0.86, 0.68, 0.16, alpha), 2.0)
	m.poly(PackedVector2Array([foot + Vector2(0, -72), foot + side + Vector2(0, -72), foot + side + Vector2(0, -60), foot + Vector2(0, -60)]), Color(iron.darkened(0.12), alpha))
	m.line(foot + Vector2(0, -60), foot + side + Vector2(0, -60), Color(0.15, 0.17, 0.18, 0.7 * alpha), 1.2)
	for k: float in [0.0, 0.965]:
		var q := foot + side * k
		m.poly(PackedVector2Array([q + Vector2(0, -72), q + side * 0.035 + Vector2(0, -72), q + side * 0.035, q]), iron.darkened(0.25))
	var lamp := foot + side * 0.5 + Vector2(0, -66)
	m.circle(lamp, 1.7, Color(0.3, 0.95, 0.45, alpha) if v.world.power_at(b.get("at", Vector2i(e.x, e.y))) else Color(0.25, 0.1, 0.1, alpha))
