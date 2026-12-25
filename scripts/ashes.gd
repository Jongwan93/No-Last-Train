class_name Ashes
extends RefCounted
## 불탄 마을 둘. 하나는 집이 모두 뼈대만 남았고(2), 하나는 집마다 한쪽만 타다 말았어요(1).
## 군대가 감염을 막겠다고 불을 질렀고, 땅 밑의 가스관은 아직도 타고 있어요. 길은 갈라지고 꺼졌고, 차는 다 탔고, 재가 날려요.
## region.gd가 지도를 만들 때 마을을 고르고(pick), sector.gd가 구역을 지을 때 집 대신 폐허를 지어요(build, finish).
## 다른 스레드에서 돌아가니까 노드를 건드리면 안 돼요. 그림은 tools/art/ruins.py가 만들어요.

const WOOD := ["house", "lodge", "barn", "cabin", "church", "beachshop"]
const HOT := {"blaze": 1.0, "fissure": 1.5}     # 아직 타는 것 → 불길 크기 (fire.gd)
const NOTES: Array[String] = [
	"그을린 군 문서\n\n제3구역 소각 명령\n주민 대피 확인: (빈칸)\n집행 시각 04:00\n\n빈칸 옆에 볼펜으로 \"확인할 시간 없음\"이라고 적혀 있어요.",
	"반쯤 탄 일기장\n\n새벽에 트럭이 왔다. 다들 데리러 온 줄 알고 나갔다.\n호스에서 나온 건 물이 아니었다.",
	"벽돌 밑에 눌린 쪽지\n\n여보, 지하수 관 옆에 숨었어.\n땅이 뜨거워. 밑에서 뭐가 타나 봐.\n불 꺼지면 큰길로 나갈게.",
	"소방서 근무 일지, 마지막 장\n\n군이 소화전을 잠갔다. 열어 달라고 하니 총을 들었다.\n가스관에 옮겨붙었다. 저건 몇 년은 탄다.",
	"철통에 든 편지\n\n불이 이 집 앞에서 멈췄어. 바람이 바뀌었대.\n옆집은 다 탔는데 우리 집 부엌은 멀쩡해.\n운이 좋았다고 말하기가 미안해.",
]


## 태울 마을 둘을 골라요. 이야기가 지나가는 마을과 특별한 건물이 있는 마을은 말고, 시작한 곳에서 가까운 것부터예요.
## 그 안에 있던 요새나 소굴은 없어져요
static func pick(plan: Region) -> Array:
	var chain := Traces.chain(plan)
	var can: Array = []
	for t in plan.towns:
		if int(t["rank"]) != 0 or t["start"]:
			continue
		var c := Vector2i(t["x"], t["y"])
		var r: int = int(t["r"]) + 2
		var ok := true
		for k: Vector2i in chain + plan.places.keys():
			ok = ok and Traces._cheb(k, c) > r
		if ok:
			can.append(t)
	can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := Vector2(a["x"] - plan.start_key.x, a["y"] - plan.start_key.y).length_squared()
		var db := Vector2(b["x"] - plan.start_key.x, b["y"] - plan.start_key.y).length_squared()
		return da < db if da != db else a["x"] < b["x"])
	var out := []
	for i in mini(2, can.size()):
		var t: Dictionary = can[i]
		out.append({"x": t["x"], "y": t["y"], "r": t["r"], "how": 1 if i == 0 else 2, "name": t["name"]})
	return out


## 고른 마을 안의 요새, 소굴, 검문소를 지워요
static func clear(plan: Region) -> void:
	for key: Vector2i in plan.sites.keys():
		if plan.ash_at(key) > 0:
			plan.sites.erase(key)


# ---------------------------------------------------------------- 집

## buildings.gd의 build 대신. 폐허를 짓거나, 반만 지어요
static func build(s: Sector, rng: RandomNumberGenerator, r: Rect2i, type: String, floors: int) -> bool:
	if s.ash == 0:
		return false
	var wood := type in WOOD
	if s.ash == 2:
		ruin(s, rng, r, wood)
		return true
	var wide := r.size.x >= r.size.y
	var long := r.size.x if wide else r.size.y
	var near := rng.randf() < 0.5            # 서쪽이나 북쪽 끝이 탔는지
	var gone := clampi(roundi(long * rng.randf_range(0.38, 0.55)), 3, maxi(3, long - 5))
	var home := r
	if long - gone >= 5:
		var burnt := r
		if wide:
			burnt.size.x = gone
			home.size.x -= gone
			if near: home.position.x += gone
			else: burnt.position.x = home.end.x
		else:
			burnt.size.y = gone
			home.size.y -= gone
			if near: home.position.y += gone
			else: burnt.position.y = home.end.y
		ruin(s, rng, burnt, wood, (2 if near else 1) if wide else (4 if near else 3))
	s.whole = true
	Buildings.build(s, rng, home, type, floors)
	s.whole = false
	s.buildings[-1]["ash"] = (1 if near else 2) if wide else (3 if near else 4)
	# 불과 물에 상해서 쓸 만한 게 얼마 없어요
	for c: Vector2i in s.furniture:
		if home.has_point(c) and rng.randf() < 0.3 + 0.6 * burn(s.buildings[-1], c.x, c.y) and s.furniture[c].has("items"):
			s.furniture[c]["items"] = {}
	return true


## 폐허 하나: 끊긴 벽, 잿더미, 무너진 지붕, 굴뚝, 안 타고 남은 살림.
## open = 벽을 세우지 않는 변 (1 서, 2 동, 3 북, 4 남): 남은 집과 맞닿은 쪽
static func ruin(s: Sector, rng: RandomNumberGenerator, r: Rect2i, wood: bool, open := 0) -> void:
	s.fill_rect(r, ".")
	s._paint.append([r, Sector.ASH])
	var edge: Array[Vector2i] = []
	var phase := rng.randf() * 9.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			var ns := y == r.position.y or y == r.end.y - 1
			var we := x == r.position.x or x == r.end.x - 1
			if not ns and not we:
				continue
			if open == 1 and x == r.position.x or open == 2 and x == r.end.x - 1 or open == 3 and y == r.position.y or open == 4 and y == r.end.y - 1:
				if not (ns and we):
					continue
			edge.append(c)
			if ns and we:
				if rng.randf() < 0.85:
					Traces.put(s, c, "studpier" if wood else "brickpier", 0, {"n": rng.randi_range(0, 1)})
				continue
			# 불에 먼저 무너진 데는 낮고, 군데군데 통째로 비어요
			var tall := 0.5 + 0.34 * sin((x + y) * 0.9 + phase) + rng.randf_range(-0.25, 0.25)
			if rng.randf() < (0.2 if wood else 0.13):
				continue
			var rot := 0 if ns else 1
			if wood:
				Traces.put(s, c, "stud", rot, {"n": [3, 2, 1, 4, 0][clampi(int(tall * 5.0), 0, 4)]})
			elif tall < 0.42:
				Traces.put(s, c, "bricklow", rot, {"n": 0 if tall > 0.25 else 1})
			else:
				Traces.put(s, c, "brick", rot, {"n": 2 if (x + y) % 3 == 0 else (0 if tall > 0.68 else 1)})
	# 언제나 두 군데는 드나들 수 있어요
	var gaps := 0
	for c in edge:
		gaps += int(s.is_open(c))
	while gaps < 2 and not edge.is_empty():
		var c: Vector2i = edge.pop_at(rng.randi_range(0, edge.size() - 1))
		if s.things.has(c):
			s.things.erase(c)
			s.set_tile(c, ".")
			gaps += 1
	var room := r.grow(-1)
	if room.size.x < 1 or room.size.y < 1:
		return
	var any := func() -> Vector2i: return room.position + Vector2i(rng.randi_range(0, room.size.x - 1), rng.randi_range(0, room.size.y - 1))
	if wood and rng.randf() < 0.75:
		Traces.put(s, Vector2i(room.get_center().x, room.position.y) if room.size.x >= room.size.y else Vector2i(room.position.x, room.get_center().y), "chimney", rng.randi_range(0, 1))
	var turn := 0 if room.size.x >= room.size.y else 1
	var span := Traces.span("rafters", turn)
	if room.size.x >= span.x + 1 and room.size.y >= span.y + 1 and rng.randf() < 0.8:
		Traces.put_big(s, room.position + Vector2i(rng.randi_range(0, room.size.x - span.x), rng.randi_range(0, room.size.y - span.y)), "rafters", turn)
	for i in rng.randi_range(1, 3):
		Traces.put(s, any.call(), Traces._any(rng, ["bath", "stove", "fridge", "bedframe", "boiler"]), rng.randi_range(0, 1))
	for i in maxi(1, room.get_area() / 9):
		Traces.put(s, any.call(), "cinder", 0, {"n": rng.randi_range(0, 3)})
	if rng.randf() < 0.3:
		Aftermath.body(s, rng, any.call(), "fburnt")
	if rng.randf() < 0.22:
		# 불에 안 타는 상자에 넣어 둔 것
		Traces.pile(s, any.call(), Traces._any(rng, [{"can": 3, "water": 1}, {"scrap": 5, "part": 1}, {"ammo:9mm": 12, "bandage": 1}, {"battery": 2, "can": 1}, {"painkiller": 2, "disinfect": 1}]))
	if rng.randf() < 0.14 and Era.id != "later":
		Traces.put(s, any.call(), "blaze")


## 반쯤 탄 집에서 이 칸이 얼마나 탔는지 0 ~ 1
static func burn(b: Dictionary, x: int, y: int) -> float:
	var side := int(b.get("ash", 0))
	if side == 0:
		return 0.0
	var far: int = [x - int(b["x"]), int(b["x"]) + int(b["w"]) - 1 - x, y - int(b["y"]), int(b["y"]) + int(b["h"]) - 1 - y][side - 1]
	var span: int = b["w"] if side < 3 else b["h"]
	return clampf(1.12 - float(far) / (span * 0.72) + 0.16 * sin(x * 1.7 + y * 2.3), 0.1, 1.0)


# ---------------------------------------------------------------- 거리

## 집과 차를 다 놓은 뒤에: 차를 태우고, 길을 부수고, 불씨를 남겨요
static func finish(s: Sector) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.key, "ashes"])
	var hot := Era.id != "later"
	for i in Sector.S * Sector.S:
		var c := Vector2i(s.ox + i % Sector.S, s.oy + i / Sector.S)
		if s.tiles[i] == "#":
			s.tiles[i] = "."
			s.roof[i] = 0
			s.paving[i] = Sector.ASH
			if rng.randf() < 0.4:
				Traces.put(s, c, "cinder", 0, {"n": rng.randi_range(0, 3)})
		elif s.tiles[i] == "F" and rng.randf() < (0.92 if s.ash == 2 else 0.4):
			s.tiles[i] = ","
	var keep: Array[Dictionary] = []
	for v in s.vehicles:
		if not v["kind"] in Aftermath.WRECKS["burnt"]:
			if Vehicle.KINDS[v["kind"]]["len"] < 2.6 or v["kind"] == "trailer":
				continue             # 자전거와 오토바이는 흔적도 안 남았어요
			v["kind"] = "car"
		v["hp"] = 0.0
		v["fuel"] = 0.0
		v["fate"] = "burnt" if s.ash == 2 or rng.randf() < 0.8 else Aftermath.fate_for(rng, v["kind"])
		keep.append(v)
	s.vehicles = keep
	var road: Array[Vector2i] = []
	for y in range(s.oy + 2, s.oy + 62):
		for x in range(s.ox + 2, s.ox + 62):
			var i := (y - s.oy) * 64 + x - s.ox
			if s.tiles[i] == "." and s.roof[i] == 0 and not s.paving[i] in [Sector.WALK, Sector.ASH]:
				road.append(Vector2i(x, y))
	if road.is_empty():
		return
	# 버리고 달아난 차들
	for i in 40:
		if s.vehicles.size() >= 9:
			break
		var c: Vector2i = Traces._any(rng, road)
		if not s._vehicle_near(c, 4.5) and not Aftermath._by_door(s, c):
			Aftermath.wreck(s, rng, "burnt", c, rng.randf() * TAU)
	for v in s.vehicles:
		var c := Vector2i(int(v["x"] / 48.0), int(v["y"] / 48.0))
		if s.things.has(c) and not Traces.THINGS[s.things[c]["id"]].has("solid"):
			s.things.erase(c)
		if hot and v["fate"] == "burnt" and rng.randf() < 0.36:
			Traces.put(s, c, "blaze")
		else:
			Traces.put(s, c, "scorch", 0, {"n": rng.randi_range(0, 1)})
	var used: Array[Vector2i] = []
	for e: Array in [["fissure", 2 if s.ash == 2 else 1, 9.0], ["crater", 5 if s.ash == 2 else 3, 6.0], ["crack", 20 if s.ash == 2 else 13, 3.5], ["slab", 7 if s.ash == 2 else 4, 2.5], ["scorch", 14, 2.0]]:
		var left: int = e[1]
		for i in 160:
			if left <= 0:
				break
			var c: Vector2i = Traces._any(rng, road)
			if s._vehicle_near(c, 2.6 if e[0] in ["fissure", "crater", "slab"] else 1.0) or used.any(func(u: Vector2i) -> bool: return Vector2(u - c).length() < e[2]):
				continue
			if e[0] in ["fissure", "crater"] and not _wide(s, c) or e[0] == "slab" and Aftermath._by_door(s, c):
				continue
			if Traces.put(s, c, e[0], rng.randi_range(0, 1), {"n": rng.randi_range(0, 3)}):
				left -= 1
				used.append(c)
	for i in rng.randi_range(5, 9):
		Aftermath.body(s, rng, Traces._any(rng, road), "fburnt")
	for i in 20:
		if rng.randf() < 0.6 and Traces.put(s, Traces._any(rng, road) + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2)), "note", 0, {"text": NOTES[rng.randi_range(0, NOTES.size() - 1)]}):
			break
	if s.ash == 1:
		Traces._writing(s, rng, 3)
	_open_up(s)


## 폐허마다 걸어 들어갈 수 있게: 길에서 못 가는 자리가 있으면 가장 가까운 데까지 잔해를 치워요
static func _open_up(s: Sector) -> void:
	var seen := {}
	var todo: Array[Vector2i] = []
	for i in Sector.S * Sector.S:
		if s.tiles[i] == "." and s.paving[i] != Sector.ASH and s.roof[i] == 0:
			var c := Vector2i(s.ox + i % Sector.S, s.oy + i / Sector.S)
			seen[c] = true
			todo.append(c)
	_spread(s, seen, todo)
	for i in Sector.S * Sector.S:
		var at := Vector2i(s.ox + i % Sector.S, s.oy + i / Sector.S)
		if s.paving[i] != Sector.ASH or seen.has(at) or not s.is_open(at):
			continue
		var from := {at: at}
		var line: Array[Vector2i] = [at]
		var k := 0
		while k < line.size():
			var c := line[k]
			k += 1
			if seen.has(c):
				while c != at:
					if s.things.has(c) and s.tile_at(c) == "J":
						s.set_tile(c, s.things[c]["under"])
						s.things.erase(c)
					seen[c] = true
					todo.append(c)
					c = from[c]
				todo.append(at)
				seen[at] = true
				break
			for d: Vector2i in WorldMap.DIRS:
				var n := c + d
				if s.has(n) and not from.has(n) and (s.is_open(n) or s.tile_at(n) == "J" and s.things.has(n) and not s.things[n]["id"] in ["rafters", "part"]):
					from[n] = c
					line.append(n)
		_spread(s, seen, todo)


static func _spread(s: Sector, seen: Dictionary, todo: Array[Vector2i]) -> void:
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in WorldMap.DIRS:
			var n := c + d
			if s.has(n) and not seen.has(n) and s.is_open(n):
				seen[n] = true
				todo.append(n)


## 둘레도 길이라서 큰 구덩이가 집에 안 걸리는지
static func _wide(s: Sector, c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		if not s.is_open(c + d) or s.things.has(c + d):
			return false
	return true
