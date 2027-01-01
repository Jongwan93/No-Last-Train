class_name Floors
extends RefCounted
## 건물의 위층과 계단.
## 지도에는 칸마다 한 층만 있어요. 플레이어가 계단을 오르면 그 건물 자리의 칸, 가구, 문을 위층 것으로 갈아 끼우고,
## 땅 층의 것은 잠시 치워 둬요. 그래서 걷기, 뒤지기, 바리케이드, 길찾기가 위층에서도 똑같이 돼요.
## 위층은 처음 올라갈 때 만들고(늘 같은 모양), sector.gd의 upper에 층마다 담아 둬요.
## 쫓아오던 좀비가 계단으로 따라오는 것도 여기서 맡아요.

const NO := Vector2i(-1, -1)
const STEP_TIME := 2.2            # 좀비가 한 층을 오르는 시간
const TABLES: Array[String] = ["bhp", "under", "broken", "traps", "doors", "fits", "decor"]

var world: WorldMap
var now := 0                      # 지금 보고 있는 층 (0 = 땅)
var bid := -1                     # 그 건물 번호 (now가 0이면 -1)
var rect := Rect2i()              # 그 건물 자리
var fresh := {}                   # 이번에 켠 뒤로 좀비를 풀어 둔 층들. Vector3i(건물 x, y, 층) → true

var _s: Sector
var _index := -1                  # 구역 안에서의 건물 번호
var _zone_ids: Array[int] = []    # 위층의 안전 구역들
var _zone_of := {}
var _rev := 0                     # 올라올 때의 world._zone_rev
var _coming: Array[Dictionary] = []   # 계단을 오르내리는 좀비 {"z", "t"}
var _ways: Array[Vector2i] = []   # 땅 층 바깥문의 바로 바깥 칸들


func _init(p_world: WorldMap) -> void:
	world = p_world


func reset() -> void:
	now = 0
	bid = -1
	rect = Rect2i()
	_s = null
	_index = -1
	_zone_ids.clear()
	_zone_of.clear()
	_coming.clear()
	fresh.clear()


## 이 칸이 지금 위층으로 갈아 끼운 자리인지
func has(cell: Vector2i) -> bool:
	return now > 0 and rect.has_point(cell)


## 지금 층이 땅에서 얼마나 높은지 (픽셀)
func height() -> float:
	return world.height_of(now)


func zone_of(cell: Vector2i) -> int:
	return _zone_of.get(cell, -1)


# ---------------------------------------------------------------- 층 바꾸기

## 건물 b의 k층으로 가요. k = 0이면 땅 층으로 돌아와요.
func go(b: int, k: int) -> void:
	if now > 0 and (b != bid or k <= 0):
		_back()
	if k <= 0 or k == now or not world.buildings.has(b):
		return
	if now == 0:
		var d: Dictionary = world.buildings[b]
		bid = b
		rect = Buildings.rect_of(d)
		_s = world._sector_at(rect.position)
		_index = b - _s.bid_base
		_rev = world._zone_rev
		_find_ways()
	_s.upper[Vector2i(_index, now)] = _take()
	now = k
	var id := Vector2i(_index, k)
	if not _s.upper.has(id):
		_s.upper[id] = _make(k)
	_lay(_s.upper[id])
	world._forget_paths()
	rezone()
	_sort_people()


func _back() -> void:
	_s.upper[Vector2i(_index, now)] = _take()
	_lay(_s.upper[Vector2i(_index, 0)])
	_s.upper.erase(Vector2i(_index, 0))
	_drop_zones()
	now = 0
	world._forget_paths()
	_sort_people()
	if world._zone_rev != _rev:
		# 위에 있는 동안 바깥이 바뀌었어요. 이 건물 안의 안전 구역을 다시 따져요.
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var c := Vector2i(x, y)
				if world.tile_at(c) == "f" and world.zone_of(c) < 0:
					world._rezone(c)
	bid = -1
	_s = null


## 지금 이 자리에 놓인 것을 전부 거둬들여요.
func _take() -> Dictionary:
	var rec := {"tiles": PackedStringArray(), "edge": PackedByteArray(), "furniture": {}, "loot": {}}
	var from := _tables()
	for name in TABLES:
		rec[name] = {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := Vector2i(x, y)
			rec["tiles"].append(_s.tile_at(c))
			rec["edge"].append(world.edge_of(c))
			for i in TABLES.size():
				if from[i].has(c):
					rec[TABLES[i]][c] = from[i][c]
					from[i].erase(c)
			if world.furniture.has(c):
				rec["furniture"][c] = world.furniture[c]
				world.furniture.erase(c)
				_s.furniture.erase(c)
			var key := Vector3i(x, y, 0)
			if world.loot.has(key):
				rec["loot"][key] = world.loot[key]
				world.loot.erase(key)
				_s.loot.erase(key)
	return rec


func _lay(rec: Dictionary) -> void:
	var into := _tables()
	var i := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var at := (y - _s.oy) * 64 + x - _s.ox
			_s.tiles[at] = rec["tiles"][i]
			_s.edge[at] = rec["edge"][i]
			i += 1
	# 바깥 칸에서 본 벽도 이 층의 것으로 (땅 층의 문이 있던 데가 위층에서는 벽이에요)
	for y in range(rect.position.y, rect.end.y):
		for k: int in [2, 3]:
			var c := Vector2i(rect.position.x if k == 2 else rect.end.x - 1, y)
			world.bar(c, k, world.edge_of(c) & 1 << k != 0)
	for x in range(rect.position.x, rect.end.x):
		for k: int in [0, 1]:
			var c := Vector2i(x, rect.position.y if k == 0 else rect.end.y - 1)
			world.bar(c, k, world.edge_of(c) & 1 << k != 0)
	for n in TABLES.size():
		into[n].merge(rec[TABLES[n]], true)
	world.furniture.merge(rec["furniture"], true)
	_s.furniture.merge(rec["furniture"], true)
	world.loot.merge(rec["loot"], true)
	_s.loot.merge(rec["loot"], true)


func _tables() -> Array[Dictionary]:
	return [world.barricade_hp, world._under, world.broken_doors, world.traps, world.door_hp, world.fits, world.decor]


## 처음 올라가 보는 층을 만들어요. 같은 지도의 같은 층은 언제나 똑같아요.
func _make(k: int) -> Dictionary:
	var tmp := Sector.new(_s.key)
	tmp.tier = clampf(_s.tier + 0.03 * k, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = Region._hash(rect.position.x * 31 + k, rect.position.y * 17 + world.seed)
	Buildings.plan_floor(tmp, rng, world.buildings[bid], k)
	var rec := {"tiles": PackedStringArray(), "edge": PackedByteArray(), "furniture": tmp.furniture, "loot": {}}
	for name in TABLES:
		rec[name] = {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			rec["tiles"].append(tmp.tile_at(Vector2i(x, y)))
			rec["edge"].append(tmp.edge[(y - tmp.oy) * 64 + x - tmp.ox])
	return rec


## 벽이 한 칸 두께이던 때에 적은 위층을 얇은 벽으로 바꿔요
static func thin_record(s: Sector, rec: Dictionary, b: Dictionary) -> void:
	var r := Buildings.rect_of(b)
	var tmp := Sector.new(s.key)
	var i := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tmp.set_tile(Vector2i(x, y), rec["tiles"][i])
			i += 1
	if Buildings.thin(b["type"]):
		tmp.thin_walls(r)
	rec["edge"] = PackedByteArray()
	i = 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			rec["tiles"][i] = tmp.tile_at(Vector2i(x, y))
			rec["edge"].append(tmp.edge[(y - s.oy) * 64 + x - s.ox])
			i += 1


## 구역을 적는 동안만 땅 층으로 되돌려 놓아요.
func on_ground(s: Sector, job: Callable) -> Variant:
	if now == 0 or s != _s:
		return job.call()
	var ground := Vector2i(_index, 0)
	_s.upper[Vector2i(_index, now)] = _take()
	_lay(_s.upper[ground])
	_s.upper.erase(ground)
	var out: Variant = job.call()
	_s.upper[ground] = _take()
	_lay(_s.upper[Vector2i(_index, now)])
	return out


# ---------------------------------------------------------------- 저장

static func pack(upper: Dictionary) -> Array:
	var out: Array = []
	for id: Vector2i in upper:
		var rec: Dictionary = upper[id]
		var furn: Array = []
		for c: Vector2i in rec["furniture"]:
			var f: Dictionary = rec["furniture"][c]
			furn.append([c.x, c.y, f["type"], f["rot"], f["searched"], f["items"]] + ([f["skin"]] if f.has("skin") else []))
		var piles: Array = []
		for c: Vector3i in rec["loot"]:
			piles.append([c.x, c.y, rec["loot"][c]["searched"], rec["loot"][c]["items"]])
		var d := {"i": id.x, "k": id.y, "tiles": "".join(rec["tiles"]), "edge": rec["edge"].hex_encode(), "furniture": furn, "loot": piles}
		for name in TABLES:
			var list: Array = []
			for c: Vector2i in rec[name]:
				list.append([c.x, c.y, rec[name][c]])
			d[name] = list
		out.append(d)
	return out


static func unpack(list: Array) -> Dictionary:
	var out := {}
	for d: Dictionary in list:
		var rec := {"tiles": PackedStringArray(), "furniture": {}, "loot": {}}
		for t: String in String(d["tiles"]):
			rec["tiles"].append(t)
		if d.has("edge"):
			rec["edge"] = String(d["edge"]).hex_decode()
		for f: Array in d["furniture"]:
			rec["furniture"][Vector2i(int(f[0]), int(f[1]))] = {"type": String(f[2]), "rot": int(f[3]), "searched": bool(f[4]), "items": Sector._items(f[5])}.merged({"skin": int(f[6])} if f.size() > 6 else {})
		for c: Array in d["loot"]:
			rec["loot"][Vector3i(int(c[0]), int(c[1]), 0)] = {"searched": bool(c[2]), "items": Sector._items(c[3])}
		for name in TABLES:
			rec[name] = {}
			for c: Array in d.get(name, []):
				var v: Variant = c[2]
				match name:
					"bhp", "doors": v = float(v)
					"fits": v = Doors.parse(v)
					"under": v = String(v)
					"traps": v = int(v)
				rec[name][Vector2i(int(c[0]), int(c[1]))] = v
		out[Vector2i(int(d["i"]), int(d["k"]))] = rec
	return out


# ---------------------------------------------------------------- 위층의 안전 구역
# 계단으로 이어진 곳은 열린 곳이에요. 문을 다 닫은 방이나, 계단 앞을 바리케이드로 막은 층이 안전 구역이 돼요.

## 새 안전 구역이 생겼으면 true
func rezone() -> bool:
	var had := _zone_ids.size()
	_drop_zones()
	var seen := {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var start := Vector2i(x, y)
			if seen.has(start) or not _floor(start):
				continue
			seen[start] = true
			var cells: Array[Vector2i] = [start]
			var walls := {}
			var open := false
			var mine := false
			var head := 0
			while head < cells.size():
				var c := cells[head]
				head += 1
				for dir in WorldMap.DIRS:
					var nb := c + dir
					var t := world.tile_at(nb)
					if world.barred(c, dir):
						var leaf := world.door_on(c, dir)
						if leaf.x >= 0:
							walls[leaf] = true
					elif t == "^" or t == "v":
						open = true
					elif t == "B" or t == "d" and not _floor(nb):
						walls[nb] = true
						mine = mine or t == "B"
					elif rect.has_point(nb) and not seen.has(nb) and _floor(nb):
						seen[nb] = true
						cells.append(nb)
			if open:
				continue
			var id := world._next_zone
			world._next_zone += 1
			world._zones[id] = {"cells": cells, "walls": walls.keys(), "trader": false, "mine": mine}
			if mine:
				world._claimed[id] = true
			_zone_ids.append(id)
			for c in cells:
				_zone_of[c] = id
	return _zone_ids.size() > had


## 발 디딜 데인지 (얇은 문짝이 달린 칸은 닫혀 있어도 그래요)
func _floor(c: Vector2i) -> bool:
	return WorldMap.GROUND.contains(world.tile_at(c)) or world.tile_at(c) == "d" and world.edge_of(c) > 15


func _drop_zones() -> void:
	for id in _zone_ids:
		world._zones.erase(id)
		world._claimed.erase(id)
	_zone_ids.clear()
	_zone_of.clear()


# ---------------------------------------------------------------- 사람과 좀비

## 지금 보는 층에 있는 이만 움직이고 보이게 해요. 다른 층의 이는 그 자리에 멈춰 둬요.
func _sort_people() -> void:
	var tree := world.get_tree()
	for z: Zombie in tree.get_nodes_in_group("zombies"):
		if z.level > 0 or _climbing(z):
			continue
		if rect.has_point(world.cell_of(z.position)):
			_show(z, z.floor_at == now)
		else:
			z.floor_at = 0
	for group in ["raiders", "residents", "customers", "animals"]:
		for n: Node2D in tree.get_nodes_in_group(group):
			if rect.has_point(world.cell_of(n.position)) or not n.visible:
				_show(n, now == 0)


func _show(n: Node2D, on: bool) -> void:
	n.visible = on
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if n is Zombie:
		n.level = 0 if on else -1   # 다른 층에 있으면 때리지도 맞지도 않아요


func _climbing(z: Zombie) -> bool:
	for c in _coming:
		if is_same(c["z"], z):
			return true
	return false


## 플레이어가 계단을 떠날 때: 바로 뒤에서 쫓아오던 좀비들이 잠시 뒤 따라와요. more = 더 걸리는 시간 (승강기를 놓치고 계단으로 올 때)
func pull(from: Vector2, level: int, more := 0.0) -> void:
	for z: Zombie in world.get_tree().get_nodes_in_group("zombies"):
		if z.level == level and z.visible and z.state == Zombie.State.CHASE:
			var d := z.position.distance_to(from)
			if d < 420.0:
				climb(z, 0.8 + more + d / z.chase_speed())


## 이 좀비가 계단에 들어섰어요. seconds 뒤에 플레이어가 있는 층에 나타나요.
func climb(z: Zombie, seconds: float) -> void:
	if _climbing(z):
		return
	_show(z, false)
	_coming.append({"z": z, "t": seconds})


## 플레이어에게 가려면 어느 계단이나 문으로 가야 하는지. 그냥 걸어가면 되면 Vector2.INF
func way_to(z: Zombie, p: Player) -> Vector2:
	var zcell := world.cell_of(z.position)
	if now > 0:
		# 플레이어가 위층에 있어요. 바깥의 좀비는 땅 층 문으로 들어와요.
		if z.level > 0 or rect.has_point(zcell) or z.target.distance_to(p.position) > 260.0:
			return Vector2.INF
		var best := Vector2.INF
		for c in _ways:
			if best == Vector2.INF or world.center_of(c).distance_squared_to(z.position) < best.distance_squared_to(z.position):
				best = world.center_of(c)
		return best
	if z.level == p.level or p.flying:
		return Vector2.INF
	# 옥상과 땅 사이: 옥상 쪽 사람이나 좀비가 서 있는 건물의 계단
	var b := world.building_at(world.cell_of(p.position) if p.level > 0 else zcell)
	if b < 0:
		return Vector2.INF
	var info: Dictionary = world.buildings[b]
	var top := int(info["roof"]) - 1
	var stair := Buildings.stair_up(info, 0 if p.level > 0 else top)
	if stair.x < 0 or Buildings.stair_up(info, top).x < 0 or (p.level > 0 and z.level > 0):
		return Vector2.INF
	var at := landing(stair, z.level)
	return world.center_of(at) if at.x >= 0 else Vector2.INF


## way_to가 알려 준 곳에 닿았을 때 걸리는 시간
func climb_time(z: Zombie, p: Player) -> float:
	var n := now if now > 0 else maxi(p.level, z.level)
	return 1.0 + STEP_TIME * n * (0.45 if z.kind == "climber" else 1.0) + (6.0 if now > 0 and not _door_open() else 0.0)


## 계단의 앞. 여기로만 오르내리고, 뒤와 옆은 벽과 난간이에요. 집에 놓은 널계단처럼 앞이 따로 없으면 ZERO
func front(stair: Vector2i, level: int) -> Vector2i:
	var t := world.thing_at(stair)
	if t.get("id", "") in ["mhole", "mup"]:
		return Vector2i.UP if int(t.get("rot", 0)) == 1 else Vector2i.DOWN
	var b := world.building_at(stair)
	if b < 0 or world.slabs.has(stair):
		return Vector2i.ZERO
	var info: Dictionary = world.buildings[b]
	var order: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]
	if level > 0:
		for dir in order:
			if world.roof_of(stair + dir) == level:
				return dir
		return Vector2i.ZERO
	var two := Buildings.stairs_of(Buildings.rect_of(info), info["type"], info.get("thin", false))
	if two.size() == 2 and two[1].y > two[0].y:
		order = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	for kinds: String in ["fodB", "u"]:
		for dir in order:
			if kinds.contains(world.tile_at(stair + dir)) and not world.barred(stair, dir):
				return dir
	return Vector2i.ZERO


## 계단 옆에 내려설 칸. 없으면 (-1, -1)
func landing(stair: Vector2i, level: int) -> Vector2i:
	var open := front(stair, level)
	if open != Vector2i.ZERO:
		return stair + open if world.walkable(stair + open, level) and (level > 0 or not world.barred(stair, open)) else NO
	for dir: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		if world.walkable(stair + dir, level) and (level > 0 or not world.barred(stair, dir)):
			return stair + dir
	return NO


func tick(delta: float, p: Player) -> void:
	# 다시 태어나거나 해서 건물 밖으로 옮겨졌으면 땅 층으로 돌아와요.
	if now > 0 and not rect.has_point(world.cell_of(p.position)):
		go(bid, 0)
	for i in range(_coming.size() - 1, -1, -1):
		var c := _coming[i]
		if not is_instance_valid(c["z"]) or c["z"].is_queued_for_deletion():
			_coming.remove_at(i)
			continue
		c["t"] -= delta
		if c["t"] <= 0.0 and _arrive(c["z"], p):
			_coming.remove_at(i)
		elif c["t"] <= 0.0:
			c["t"] = 1.2


## 계단을 다 오른 좀비를 플레이어가 있는 층에 내려놓아요. 나올 자리가 막혀 있으면 막은 것을 두드리고 false
func _arrive(z: Zombie, p: Player) -> bool:
	var b := bid if now > 0 else world.building_at(world.cell_of(p.position))
	var home := world.building_at(world.cell_of(z.position))
	if home >= 0 and home != b and (now > 0 or p.level == 0):
		b = home   # 플레이어는 벌써 건물 밖이에요. 땅 층으로 나와서 찾아요
	if b < 0 or not world.buildings.has(b) or (now > 0 and b != bid):
		z.floor_at = 0
		_show(z, not has(world.cell_of(z.position)))
		return true
	var info: Dictionary = world.buildings[b]
	var up_top := p.level > 0 and p.level == int(info["roof"]) and b == world.building_at(world.cell_of(p.position))
	var level: int = info["roof"] if up_top else 0
	var stairs: Array[Vector2i] = []
	if up_top:
		stairs = [Buildings.stair_up(info, level - 1)]
	elif now > 0:
		stairs = [Buildings.stair_down(info, now), Buildings.stair_up(info, now)]
		if z.floor_at > now:
			stairs.reverse()
	else:
		stairs = [Buildings.stair_up(info, 0)]
	for stair in stairs:
		if stair.x < 0:
			continue
		var at := landing(stair, level)
		if at.x >= 0:
			z.position = world.center_of(at)
			z.floor_at = now if level == 0 else 0
			_show(z, true)
			z.level = level
			z.lift = world.lift_of(level)
			z.alert(p.position)
			return true
	for stair in stairs:
		for dir in WorldMap.DIRS:
			if stair.x >= 0 and world.tile_at(stair + dir) == "B" and not world.barred(stair, dir):
				Sfx.play("bash", world.center_of(stair))
				world.damage_barrier(stair + dir, 18.0)
				return false
	return false


## 땅 층 바깥문의 바깥 칸들을 적어 둬요 (위층으로 갈아 끼우면 안 보이니까).
func _find_ways() -> void:
	_ways.clear()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := Vector2i(x, y)
			if not "do".contains(world.tile_at(c)):
				continue
			for dir in WorldMap.DIRS:
				if not rect.has_point(c + dir) and world.walkable(c + dir, 0) and world.door_beside(c + dir, -dir) == c:
					_ways.append(c + dir)


## 땅 층에 열린 바깥문이 있는지. 없으면 좀비가 하나를 부수고 들어온 것으로 쳐요.
func _door_open() -> bool:
	var rec: Dictionary = _s.upper[Vector2i(_index, 0)]
	var shut := NO
	for y in rect.size.y:
		for x in rect.size.x:
			if x > 0 and y > 0 and x < rect.size.x - 1 and y < rect.size.y - 1:
				continue
			var t: String = rec["tiles"][y * rect.size.x + x]
			var k := Sector.leaf_of(rec["edge"][y * rect.size.x + x])
			if k >= 0 and Rect2i(Vector2i.ZERO, rect.size).has_point(Vector2i(x, y) + WorldMap.DIRS[k]):
				continue                       # 바깥벽 가까이에 있는 방문
			if t == "o":
				return true
			if t == "d":
				shut = Vector2i(x, y)
	if shut != NO:
		var i := shut.y * rect.size.x + shut.x
		rec["tiles"][i] = "o"
		if rec["edge"][i] > 15:
			rec["edge"][i] &= ~(1 << Sector.leaf_of(rec["edge"][i]))
		rec["broken"][rect.position + shut] = true
		world.touch(rect.position)
		_rev = -1   # 내려갈 때 안전 구역을 다시 따져요
	return false
