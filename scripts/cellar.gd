class_name Cellar
extends RefCounted
## 내가 파는 지하실과 땅굴. 땅속은 지하철과 하수도가 지나는 그 땅속(subway.gd)이고, 판 자리는 맨흙(Subway.DIRT)으로 남아요.
## 땅 위의 뚜껑(hatch)과 그 밑의 사다리(rungs)가 한 짝이에요. 놈들은 사다리를 못 타요. 굴 끝에서 위로 내면(shaft) 풀로 덮인 비상구가 돼요.
## 지하철도 하수도도 없는 구역의 땅속은 plan.cellars에 적어 둬야 만들어져요 (region.gd의 can_make).

const EDGE := 3                    # 구역의 끝에서 이만큼 떨어져야 방을 낼 수 있어요
const DIG := 9.0                   # 한 칸 파는 데 걸리는 시간. 곡괭이면 더 짧아요
const TOOLS: Array[String] = ["shovel", "pickaxe"]


static func under(c: Vector2i) -> Vector2i:
	return c - Vector2i(0, Subway.DEEP * 64)


static func above(c: Vector2i) -> Vector2i:
	return c + Vector2i(0, Subway.DEEP * 64)


## 연구소가 아니라 지하철과 하수도가 있는 땅속인지
static func deep(c: Vector2i) -> bool:
	return c.y < -Subway.GAP * 64


static func has_tool(p: Player) -> bool:
	return TOOLS.any(func(t: String) -> bool: return p.weapons.has(t))


## 이 땅속 구역을 쓸 수 있게 열어요. 다른 스레드가 읽고 있을 수 있어서 표를 통째로 바꿔요
static func _open(w: WorldMap, key: Vector2i) -> Sector:
	if not w.plan.can_make(key) and w.plan.has(Subway.up(key)):
		w.plan.cellars = w.plan.cellars.merged({Subway.up(key): true})
	return w._ensure(key)


static func why_not(p: Player, kind: String, cell: Vector2i) -> String:
	var w := p.world
	if not has_tool(p):
		return "삽이나 곡괭이가 있어야 한다"
	if w.test_map:
		return "여기에는 놓을 수 없다"
	if kind == "hatch":
		var at := Vector2i(cell.x & 63, cell.y & 63)
		if cell.y < 0 or "~HT".contains(w.tile_at(cell)):
			return "땅 위에서 파 내려가야 한다"
		if at.x < EDGE or at.y < EDGE or at.x > 63 - EDGE or at.y > 63 - EDGE:
			return "바위가 단단해서 못 판다. 조금 옆으로 옮겨야 한다"
		return ""
	if not deep(cell):
		return "땅속에서 위로 낼 때 쓴다"
	return ""


## 뚜껑이나 비상구를 내요. 안 되면 그 까닭
static func build(p: Player, kind: String, cell: Vector2i) -> String:
	var w := p.world
	if kind == "shaft":
		var up := above(cell)
		if w._ensure(w.sector_key(up)) == null or not w.is_open(up) and w.tile_at(up) != "f" or w.things_on(up) or w.is_settlement(up) or not Fixture.put(w, up, "hatch"):
			return "위가 막혀 있다. 조금 더 파서 자리를 옮겨야 한다"
		w.facilities[up]["tag"] = "" if w.roof_of(up) > 0 else "hidden"
		Fixture.put(w, cell, "rungs")
		return ""
	var low := under(cell)
	if _open(w, w.sector_key(low)) == null:
		return "바위가 단단해서 못 판다. 조금 옆으로 옮겨야 한다"
	var old := w.tile_at(low) == "f" and w.paving_at(low.x, low.y) == Subway.DIRT      # 전에 파 둔 자리
	if not old:
		for y in range(-2, 3):
			for x in range(-2, 3):
				if w.tile_at(low + Vector2i(x, y)) != " " and not (w.tile_at(low + Vector2i(x, y)) == "w" and maxi(absi(x), absi(y)) == 2):
					return "파 내려가니 밑에서 빈 소리가 울린다. 이미 다른 굴이 지나간다"
		for y in range(-1, 2):
			for x in range(-1, 2):
				carve(w, low + Vector2i(x, y))
	Fixture.put(w, cell, "hatch")
	Fixture.put(w, low, "rungs")
	p.add_item("clay", 6)
	return ""


## 바위 한 칸을 파내고 둘레에 벽을 남겨요
static func carve(w: WorldMap, c: Vector2i) -> void:
	for y in range(-1, 2):
		for x in range(-1, 2):
			var n := c + Vector2i(x, y)
			_open(w, w.sector_key(n))
			if w.tile_at(n) == " ":
				w.set_tile(n, "w")
				w.touch(n)
	var s := w._ensure(w.sector_key(c))
	w.set_tile(c, "f")
	s.paving[(c.y & 63) * 64 + (c.x & 63)] = Subway.DIRT
	for y in range(-1, 2):
		for x in range(-1, 2):
			w.touch(c + Vector2i(x, y))
	w._rezone(c)
	w.changed.emit()


# ---------------------------------------------------------------- 굴 파기 (E)

## 지금 파 들어갈 수 있는 칸. 없으면 NONE
static func face(p: Player) -> Vector2i:
	var w := p.world
	var here := w.cell_of(p.position)
	if not w.deep or not deep(here) or w.floors.now != 0 or p.vehicle != null or w.paving_at(here.x, here.y) != Subway.DIRT:
		return Fixture.NONE
	if not TOOLS.has(Gear.base_of(p.equipped)) and not TOOLS.has(Gear.base_of(p.off_hand)):
		return Fixture.NONE
	var c := here + p.facing
	if not w.tile_at(c) in [" ", "w"] or not w.plan.has(Subway.up(w.sector_key(c + p.facing))) or Subway.train_row(w.plan, c) >= 0:
		return Fixture.NONE
	return c


static func hint(p: Player) -> String:
	return "E: 굴 파기" if face(p) != Fixture.NONE else ""


static func dig(p: Player) -> bool:
	var c := face(p)
	if c == Fixture.NONE:
		return false
	if p.busy_hands():
		return true
	if not Masonry.can(p, {"plank": 1}):
		p.message.emit("천장을 받칠 판자가 있어야 한다")
		return true
	if p.stamina < 12.0:
		p.message.emit("숨이 차서 팔이 안 올라간다")
		return true
	p.begin_chore(DIG * (0.65 if Gear.base_of(p.equipped) == "pickaxe" or Gear.base_of(p.off_hand) == "pickaxe" else 1.0), func() -> void:
		if face(p) != c or not Masonry.can(p, {"plank": 1}):
			return
		var w := p.world
		Masonry.pay(p, {"plank": 1})
		p.stamina = maxf(0.0, p.stamina - 12.0)
		var through := WorldMap.DIRS.any(func(d: Vector2i) -> bool: return c + d != w.cell_of(p.position) and w.walkable(c + d, 0) and w.paving_at(c.x + d.x, c.y + d.y) != Subway.DIRT)
		carve(w, c)
		p.add_item("clay", 1)
		p.gain_tree_xp("engineer", 3.0)
		w.make_noise(p.position, 240.0 if through else 130.0)
		if through:
			Sfx.play("break", p.position, -2.0, 0.8)
			p.message.emit("흙벽이 무너지며 다른 굴이 나왔다"), "hammer")
	return true


# ---------------------------------------------------------------- 오르내리기

## 뚜껑으로 내려가거나 사다리로 올라와요. 돌려주는 것은 알림
static func climb(main: Node, p: Player, cell: Vector2i) -> String:
	var w := p.world
	var up := cell.y < 0
	var to := above(cell) if up else under(cell)
	var from := p.position
	if not up:
		_open(w, w.sector_key(to))
	w.focus(w.center_of(to))
	if Fixture.at(w, to).is_empty():
		w.focus(from)
		return "위에서 막혀 버렸다" if up else "안쪽이 무너져 막혔다"
	var out := Fixture.NONE
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if out == Fixture.NONE and w.walkable(to + d, 0) and (d.x != 0 and d.y != 0 or not w.barred(to, d)):
			out = to + d
	if out == Fixture.NONE:
		w.focus(from)
		return "뚜껑 둘레가 꽉 막혀 나갈 수 없다"
	main.underground._bring(from, w.center_of(out))
	p.position = w.center_of(out)
	w.deep = not up
	if main.weather != null:
		main.cycle.set_air()
	main.underground._tick = 0.0
	return ""


## 뚜껑을 뜯으면 밑의 사다리도 없어져요. 판 자리는 남아요
static func close(w: WorldMap, cell: Vector2i) -> void:
	var low := under(cell)
	if _open(w, w.sector_key(low)) != null and Fixture.at(w, low).get("kind", "") == "rungs":
		w.remove_facility(low)


## 곁에 뚜껑이나 사다리가 있으면 건너편 구역 (미리 만들어 둬요). 지하실에 있는 동안은 위의 집이 계속 살아 있게 늘 붙들어요
static func twin_of(w: WorldMap, here: Vector2i) -> Vector2i:
	if deep(here):
		return Subway.up(w.sector_key(here)) if w.paving_at(here.x, here.y) == Subway.DIRT and w.plan.cellars.has(Subway.up(w.sector_key(here))) else Vector2i(-1, -1)
	if here.y >= 0:
		for c: Vector2i in w.facilities:
			if Fixture.at(w, c).get("kind", "") == "hatch" and Vector2(c - here).length() < 14.0:
				return Subway.down(w.sector_key(c))
	return Vector2i(-1, -1)


## 땅속에 켜 둔 등과, 바깥 뚜껑 틈으로 새는 햇빛 (underground.gd의 lamps)
static func lights(w: WorldMap, spots: Array[Array], day: float) -> void:
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if not deep(c) or f["type"] != "U":
			continue
		if Fixture.LAMPS.has(f["kind"]) and Fixture.lit(w, c, f):
			var l: Array = Fixture.LAMPS[f["kind"]]
			spots.append([w.center_of(c), Color(String(l[1])), float(l[2]), l[3]])
		elif f["kind"] == "rungs":
			spots.append([w.center_of(c), Color(0.75, 0.86, 1.0), 0.14 + (0.4 * day if w.roof_of(above(c)) == 0 else 0.1 * day), 0.9])
