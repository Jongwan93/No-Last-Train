class_name Fire
extends Node
## 번지는 불. 나무로 된 것, 가구, 마른 풀, 시체를 타고 옮겨붙고, 비가 오거나 소화기를 뿌리면 꺼져요.
## 타는 곳에 있던 물건과 시설, 문, 울타리는 못 쓰게 돼요. 좀비는 불을 무서워하지 않아서, 불붙은 채로 걸어 다니며 불을 옮겨요.

const MAX := 150                  # 한꺼번에 타는 칸
const BEAT := 0.5
const SPREAD_EVERY := 1.5
const WOODEN: Array[String] = ["house", "lodge", "hovel", "barn", "cabin", "church"]
const BURNT_MAX := 1600

var main: Node
var world: WorldMap
var player: Player
var burning := {}                 # Vector3i(칸, 층) → {"left": 남은 시간, "big": 불길 크기}
var burnt := {}                   # Vector3i → true. 그을린 자리
var lamps: Array[PointLight2D] = []
var hot: Array = []               # 불탄 마을에서 꺼지지 않는 불 [칸, 크기] (ashes.gd). 번지지는 않아요
var _look := 0.0
var _beat := 0.0
var _spread := 0.0
var _snd := 0.0


func _exit_tree() -> void:
	burning.clear()


## 이 칸이 얼마나 잘 타는지 (0 = 안 타요)
func flam(cell: Vector2i) -> float:
	var t := world.tile_at(cell)
	var dry := world.season == 2 or world.spell == "heat"
	match t:
		"u": return 0.45
		"f", "o": return 0.27 if _wooden(cell) else 0.025
		"d": return 0.35
		"B": return 0.5
		"J": return 0.35 if Traces.THINGS[world.thing_at(world.thing_root(cell)).get("id", "wire")].get("give", {}).has("plank") else 0.0
		"F": return 0.2 if world.can_break_fence(cell) else 0.0
		"t": return 0.03 if world.season == 3 else (0.2 if dry else 0.08)
		",": return (0.05 if dry else 0.012) * float(world.season != 3)
	return 0.4 if world.facilities.has(cell) and not t in ["G", "L", "A", "V", "U"] else 0.0


func _wooden(cell: Vector2i) -> bool:
	var b := world.building_at(cell)
	if b < 0 and world.slabs.has(cell):              # 내가 지은 집: 나무와 통나무는 잘 타요
		var s: Dictionary = world.slabs[cell]
		return ["floor", "roof"].any(func(k: String) -> bool: return s.has(k) and Carpentry.MATS[Carpentry.laid(world, cell, k)]["burn"] > 0.0)
	return b >= 0 and world.buildings.has(b) and world.buildings[b]["type"] in WOODEN


func _life(cell: Vector2i) -> float:
	match world.tile_at(cell):
		"u": return randf_range(28.0, 45.0)
		"t": return randf_range(26.0, 40.0)
		",": return randf_range(6.0, 11.0)
		"f", "o": return randf_range(11.0, 22.0)
	return randf_range(16.0, 28.0)


func _floor(cell: Vector2i) -> int:
	return world.floors.now if world.floors.now > 0 and world.floors.rect.has_point(cell) else 0


## 불을 붙여요. big = 불길 크기. 이미 다 탄 자리에는 기름을 부었을 때만 붙어요
func ignite(cell: Vector2i, big: float = 1.0, poured: bool = true) -> bool:
	var key := Vector3i(cell.x, cell.y, _floor(cell))
	if burning.has(key) or burning.size() >= MAX or world.tile_at(cell) in ["~", "w", "H", "#", " "]:
		return false
	if not poured and (burnt.has(key) or flam(cell) <= 0.0):
		return false
	burning[key] = {"left": _life(cell) if flam(cell) > 0.0 else randf_range(9.0, 14.0), "big": big, "seed": randf() * 9.0}
	return true


## 화염병이 깨진 자리: 둘레까지 확 붙어요
func splash(at: Vector2) -> void:
	var c := world.cell_of(at)
	ignite(c, 1.5)
	for d: Vector2i in WorldMap.DIRS:
		if randf() < 0.7 and world.reach_clear(at, world.center_of(c + d)):
			ignite(c + d, 1.2)
	Sfx.play("whoosh", at, 2.0)
	world.make_noise(at, 520.0)
	for z: Node2D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders"):
		if z.position.distance_to(at) < 66.0 and z.level == player.level:
			z.set_meta("aflame", 7.0)


## 소화기: 앞쪽 부채꼴의 불을 꺼요. 좀비도 주춤해요
func spray(from: Vector2, way: Vector2) -> int:
	var n := 0
	for key: Vector3i in burning.keys():
		if key.z != world.floors.now and key.z != 0:
			continue
		var to := world.center_of(Vector2i(key.x, key.y)) - from
		if to.length() < 190.0 and (to.length() < 60.0 or absf(way.angle_to(to)) < 0.7):
			burning.erase(key)
			burnt[key] = true
			n += 1
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var to := z.position - from
		if to.length() < 130.0 and absf(way.angle_to(to)) < 0.7:
			z.push(from, 26.0, 1.2)
			z.remove_meta("aflame")
	Sfx.play("spray", from)
	world.make_noise(from, 220.0)
	get_tree().call_group("fx_view", "puff", from, way)
	return n


func _process(delta: float) -> void:
	_light(delta)
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = BEAT
	_embers()
	_hurt_all()
	if burning.is_empty():
		return
	_spread -= BEAT
	var go := _spread <= 0.0
	if go:
		_spread = SPREAD_EVERY
	var fresh := []
	for key: Vector3i in burning.keys():
		var cell := Vector2i(key.x, key.y)
		if world.tile_at(cell) == " ":
			burning.erase(key)            # 멀어져서 치워진 동네
			continue
		if key.z != _floor(cell):
			continue
		var b: Dictionary = burning[key]
		var out := key.z == 0 and not world.is_indoor(cell)
		var wet: float = world.rain if out else 0.0
		b["left"] -= BEAT * (1.0 + wet * 7.0)
		if b["left"] <= 0.0:
			burning.erase(key)
			_consume(cell, key)
			continue
		if not go:
			continue
		for d: Vector2i in WorldMap.DIRS:
			var c := cell + d
			var k := flam(c)
			if k > 0.0 and randf() < k * ((1.0 + 0.8 * world.wind) * (1.0 - wet) if out else 1.0):
				fresh.append(c)
	for c: Vector2i in fresh:
		ignite(c, 1.0, false)
	_snd -= BEAT
	if _snd <= 0.0 and not burning.is_empty():
		_snd = randf_range(0.5, 1.0)
		var at := nearest(player.position)
		Sfx.play("crackle", at, minf(3.0, burning.size() * 0.1 - 3.0))
		world.make_noise(at, clampf(180.0 + burning.size() * 9.0, 180.0, 900.0))


func nearest(pos: Vector2) -> Vector2:
	var best := Vector2.INF
	for key: Vector3i in burning:
		var at := world.center_of(Vector2i(key.x, key.y))
		if best == Vector2.INF or at.distance_squared_to(pos) < best.distance_squared_to(pos):
			best = at
	return best


func _hurt_all() -> void:
	# 불 속의 사람과 짐승
	for group in ["zombies", "raiders", "residents", "customers", "animals"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			var lv: int = n.get("level") if n.get("level") != null else 0
			var hot := lv == 0 and not burning.is_empty() and burning.has(_key_of(n.position))
			var left: float = n.get_meta("aflame", 0.0)
			if hot and n is Zombie:
				left = 5.0
			if left <= 0.0 and not hot:
				continue
			if left > 0.0:
				n.set_meta("aflame", left - BEAT)
				if randf() < 0.05 and lv == 0:
					ignite(world.cell_of(n.position), 0.8, false)
			if n is Zombie:
				n.hurt(11.0, n.position + Vector2(1, 0), false)
			elif n is Raider or n is Animal:
				n.hurt(9.0, n.position + Vector2(1, 0))
			else:
				n.call("hurt", 7.0)
	if burning.is_empty() or player.dead or player.away or player.level != 0:
		return
	if burning.has(_key_of(player.position)):
		player.hurt(6.0, "", false, "fire")
	# 집 안의 연기
	if player.sheltered() and player.vehicle == null and not (player.worn.get("mask", "") == "gasmask") and not player.sealed():
		var b := world.building_at(world.cell_of(player.position))
		var n := 0
		for key: Vector3i in burning:
			if world.building_at(Vector2i(key.x, key.y)) == b:
				n += 1
		if n >= 3:
			if randf() < 0.3:
				Sfx.play("cough", player.position, -4.0)
			player.vit.choke(minf(1.4, n * 0.12) * BEAT)
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if burning.has(_key_of(v.position)) and not v.broken():
			v.damage(9.0)


func _key_of(pos: Vector2) -> Vector3i:
	var c := world.cell_of(pos)
	return Vector3i(c.x, c.y, _floor(c))


## 다 탔을 때: 그 칸에 있던 것들이 못 쓰게 돼요
func _consume(cell: Vector2i, key: Vector3i) -> void:
	burnt[key] = true
	if key.z == 0 and not (world.built.is_empty() and world.slabs.is_empty()):
		Carpentry.burn(world, cell)
	if burnt.size() > BURNT_MAX:
		burnt.erase(burnt.keys()[0])
	match world.tile_at(cell):
		"u":
			if world.furniture.has(cell):
				world.furniture[cell]["items"] = {}
				world.furniture[cell]["searched"] = true
		"J":
			world.take_thing(cell)
		"d", "B", "F":
			if Doors.leaf(world, cell) == "":      # 쇠문은 안 타요
				world.damage_barrier(cell, 999.0)
		_:
			if world.facilities.has(cell):
				if world.facilities[cell]["type"] == "D" and world.facilities[cell].get("resident", "") != "":
					main.bonds.died(world.facilities[cell]["resident"])
					world.set_resident(cell, "")
				world.remove_facility(cell)
	if world.loot.has(key):
		world.take_loot(cell, key.z)
	var at := world.center_of(cell)
	for i in range(main.corpses.list.size() - 1, -1, -1):
		var c: Dictionary = main.corpses.list[i]
		if c["floor"] == key.z and c["pos"].distance_to(at) < 40.0:
			main.corpses.list.remove_at(i)
	world.touch(cell)


## 내 둘레의 꺼지지 않는 불을 찾아 둬요
func _embers() -> void:
	_look -= BEAT
	if _look <= 0.0:
		_look = 1.5
		hot.clear()
		var here := world.cell_of(player.position)
		if world.ash_near(here) > 0.0 and world.floors.now == 0:
			for key: Vector2i in world.loaded_keys():
				if Traces._cheb(key, world.sector_key(here)) > 1:
					continue
				var s := world._sector_at(key * 64)
				for cell: Vector2i in s.things:
					var id: String = s.things[cell]["id"]
					if Ashes.HOT.has(id) and Traces._cheb(cell, here) < 34:
						hot.append([cell, Ashes.HOT[id]])
			hot.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] - here).length_squared() < (b[0] - here).length_squared())
	if hot.is_empty() or player.dead or player.away or player.level != 0:
		return
	var at := world.center_of(hot[0][0])
	if at.distance_to(player.position) < 30.0 and player.vehicle == null:
		player.hurt(5.0, "", false, "fire")
	_snd -= BEAT
	if _snd <= 0.0 and burning.is_empty():
		_snd = randf_range(0.6, 1.3)
		Sfx.play("crackle", at, -5.0)


## 가까운 불 몇 군데에 빛을 둬요
func _light(_delta: float) -> void:
	var keys := burning.keys()
	if keys.is_empty():
		keys = hot.slice(0, 4).map(func(e: Array) -> Vector3i: return Vector3i(e[0].x, e[0].y, 0))
	if lamps.is_empty() and not keys.is_empty() and main.fire_lamp != null:
		for i in 4:
			var l: PointLight2D = main.fire_lamp.duplicate()
			main.add_child(l)
			lamps.append(l)
	if lamps.is_empty():
		return
	var step := maxi(1, keys.size() / 4)
	for i in 4:
		var on := i * step < keys.size() and world.darkness > 0.05
		lamps[i].enabled = on
		if on:
			var k: Vector3i = keys[i * step]
			lamps[i].position = world.iso(world.center_of(Vector2i(k.x, k.y))) - Vector2(0, 14)
			lamps[i].texture_scale = clampf(1.6 + keys.size() * 0.03, 1.6, 4.0)
			lamps[i].energy = world.darkness * (1.0 + 0.2 * sin(Time.get_ticks_msec() / 80.0 + i))


## 그을린 바닥
func draw_on(v: IsoView) -> void:
	for key: Vector3i in burnt:
		var cell := Vector2i(key.x, key.y)
		if key.z != _floor(cell):
			continue
		var at: Vector2 = v._iso(world.center_of(cell))
		if v._view.has_point(at):
			v._m.poly(v._ellipse(at, 34.0, 17.0), Color(0.05, 0.045, 0.04, 0.42))
			v._m.poly(v._ellipse(at + Vector2(6, -3), 20.0, 10.0), Color(0.03, 0.03, 0.03, 0.35))


## 불길은 벽과 가구보다 나중에 그려요. 많이 타면 연기 기둥이 올라가요
func draw_over(v: IsoView) -> void:
	if player.level == 0 and world.foul_at(player.position):
		# 오염된 건물: 뿌연 포자가 떠다녀요
		var c: Vector2 = v._iso(player.position)
		for i in 46:
			var a := i * 2.399 + v._time * 0.05 * (1.0 + i % 3)
			var r := 30.0 + i * 8.0
			var p := c + Vector2(cos(a) * r, sin(a) * r * 0.5 - 20.0 + sin(v._time * 0.6 + i) * 12.0)
			v._m.circle(p, 2.0 + i % 3, Color(0.72, 0.78, 0.5, 0.2 + 0.1 * sin(v._time + i)))
	for e: Array in hot:
		var at: Vector2 = v._iso(world.center_of(e[0]))
		if not v._view.grow(60.0).has_point(at):
			continue
		var front: Vector2i = e[0] + Vector2i.ONE
		if world.roof_of(front) == 0 or world.building_at(front) == v._open or v._cut.has(world.building_at(front)):
			WorldEvents.flame(v, at + Vector2(0, 4), e[1])
		if (e[0].x + e[0].y) % 2 == 0:
			WorldEvents.smoke(v, at - Vector2(0, 24), Color(0.1, 0.095, 0.09, 0.42), 460.0, world.wind + 0.15)
	var i := 0
	for key: Vector3i in burning:
		var cell := Vector2i(key.x, key.y)
		if key.z != _floor(cell):
			continue
		# 지붕이 덮인 건물 안의 불은 안 보이고 연기만 새어 나와요.
		var at: Vector2 = v._iso(world.center_of(cell))
		if not v._view.grow(60.0).has_point(at):
			continue
		var inside := world.is_indoor(cell) and world.building_at(cell) != v._open
		# 앞에 선 건물에 가려지는 자리면 불빛만 새요.
		var front := cell + Vector2i.ONE
		var cover := world.roof_of(front) > 0 and world.building_at(front) != v._open and not v._cut.has(world.building_at(front)) and world.roof_of(cell) == 0
		if not inside and not cover:
			WorldEvents.flame(v, at + Vector2(sin(burning[key]["seed"]) * 8.0, 0), burning[key]["big"])
		i += 1
		if i % (3 if inside else 8) == 1:
			WorldEvents.smoke(v, at - Vector2(0, 90.0 if inside else 16.0), Color(0.13, 0.13, 0.14, 0.4), 420.0, world.wind)
	for z: Node2D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders"):
		if z.get_meta("aflame", 0.0) > 0.0 and z.visible:
			WorldEvents.flame(v, v._iso(z.position) - Vector2(0, 16), 0.7)


func to_save() -> Dictionary:
	var b := burnt.keys().map(func(k: Vector3i) -> Array: return [k.x, k.y, k.z])
	return {"burnt": b, "burning": burning.keys().map(func(k: Vector3i) -> Array: return [k.x, k.y, k.z, burning[k]["left"], burning[k]["big"]])}


func from_save(d: Dictionary) -> void:
	burning.clear()
	burnt.clear()
	for k: Array in d.get("burnt", []):
		burnt[Vector3i(int(k[0]), int(k[1]), int(k[2]))] = true
	for k: Array in d.get("burning", []):
		burning[Vector3i(int(k[0]), int(k[1]), int(k[2]))] = {"left": float(k[3]), "big": float(k[4]), "seed": randf() * 9.0}
