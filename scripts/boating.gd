class_name Boating
extends RefCounted
## 보트로 다니는 물길. 다리 밑을 지나고, 떠내려온 짐을 건지고, 다리 위의 좀비가 배로 떨어지기도 해요.
## 다리는 타일이 길(".")이지만 원래 물이 있던 칸이에요. 운하 위(canals.gd)와 강 위의 도로가 다 그래요.
## deck과 rail_map은 주 스레드에서, furnish는 구역을 지을 때 (다른 스레드) 불려요.

const SCOOP := 260.0                    # 이보다 천천히 가야 물에 뜬 짐을 건져요
const DROP := 0.4                       # 다리 밑을 지날 때 위의 좀비 하나가 몸을 던질 확률


# ---------------------------------------------------------------- 다리인지

## 아래로 배가 지나갈 수 있는 길 칸인지
static func deck(w: WorldMap, c: Vector2i) -> bool:
	if c.y < 0 or w.plan == null or w.test_map or w.tile_at(c) != ".":
		return false
	var key := Vector2i(c.x >> 6, c.y >> 6)
	if w.plan.sites.get(key, "") in ["crossing", "span"]:      # 동쪽 다리는 난간이 따로 있어요 (crossing.gd)
		return false
	if w.paving_at(c.x, c.y) == Sector.PIER:      # 부두의 널판. 쇠다리의 바닥만 밑이 비어 있어요
		return w.plan.lines.has(key)
	var x := c.x & 63
	var y := c.y & 63
	var m := w.canal_at(key)
	if not m.is_empty() and m[y * 64 + x] == 2:
		return true
	# 강을 건너는 도로는 구역의 가장자리에만 있어요
	if x > Sector.AVENUE and x < 63 and y > Sector.AVENUE and y < 63 or not w.plan.is_wet(key) or w.plan.ports.has(key):
		return false
	return w.plan.water_at(c.x, c.y, w.plan.segments_near(Rect2(c.x, c.y, 1, 1))) == 2


## 구역의 다리 칸 → 물과 닿은 쪽들 (Streets.WAY의 비트). 난간을 세울 데예요.
## 이웃 구역이 아직 없으면 잠시 뒤에 그 칸들만 다시 물어봐요
static func rail_map(w: WorldMap, s: Sector) -> Dictionary:
	var now := Time.get_ticks_msec()
	if s.rails_known or now < s.rails_next:
		return s.rails
	s.rails_next = now + 400
	if s.rails_open.is_empty():
		var m := w.canal_at(s.key)
		var wet := w.plan != null and not w.test_map and s.key.y >= 0 and w.plan.is_wet(s.key)
		if m.is_empty() and not wet:
			s.rails_known = true
			return s.rails
		for i in 4096:
			var x := i & 63
			var y := i >> 6
			if s.tiles[i] == "." and (not m.is_empty() and m[i] == 2 or wet and (x <= Sector.AVENUE or y <= Sector.AVENUE or x == 63 or y == 63)):
				var c := Vector2i(s.ox + x, s.oy + y)
				if s.paving[i] != Sector.PIER and deck(w, c):
					s.rails_open.append(c)
	var later: Array[Vector2i] = []
	for c in s.rails_open:
		var ways := 0
		var sure := true
		for d in 4:
			var t := w.tile_at(c + Streets.WAY[d])
			sure = sure and t != " "
			if t == "~":
				ways |= 1 << d
		if ways > 0:
			s.busy_known = s.busy_known and s.rails.has(c)
			s.rails[c] = ways
		if not sure:
			later.append(c)
	s.rails_open = later
	s.rails_known = later.is_empty()
	return s.rails


# ---------------------------------------------------------------- 배가 움직일 때 (vehicle.gd)

static func step(car: Vehicle) -> void:
	var w := car.world
	var was := car.below
	car.below = deck(w, w.cell_of(car.position))
	if car.rider == null:
		return
	if car.below and not was:
		_drop_on(car)
	if absf(car.speed) < SCOOP:
		_scoop(car)


## 배가 다리 밑으로 들어설 때, 위에 있던 놈들이 난간을 넘어요. 배에 떨어지면 물리고, 빗나가면 물에 빠져요
static func _drop_on(car: Vehicle) -> void:
	var p := car.rider
	if p.ghost or p.dead:
		return
	for z: Zombie in car.get_tree().get_nodes_in_group("zombies"):
		if z.level != 0 or z.dozing or z.tied or (z.titan() or z.kind == "half") or z.position.distance_to(car.position) > 150.0 or not deck(car.world, car.world.cell_of(z.position)):
			continue
		if z.state != Zombie.State.CHASE and randf() < 0.5 or randf() > DROP:
			continue
		fall(z, car, randf() < 0.45)


static func fall(z: Zombie, car: Vehicle, hit: bool) -> void:
	var p := car.rider
	z.set_process(false)
	z.remove_from_group("zombies")
	var to := car.position + car.heading * 20.0 if hit else z.position + (car.position - z.position).limit_length(60.0) + Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
	Sfx.play("lunge", z.position, 0.0, z.throat())
	var t := z.create_tween()
	t.tween_property(z, "position", to, 0.34)
	t.parallel().tween_property(z, "lift", 0.35, 0.12)
	t.parallel().tween_property(z, "lift", 0.0, 0.22).set_delay(0.12)
	t.tween_callback(func() -> void:
		if hit and is_instance_valid(car) and car.rider == p and p != null and not p.dead:
			p.hurt(float(z._stats["damage"]) * 1.2, "", false, "zombie")
			car.damage(14.0)
			car.speed *= 0.35
			p.message.emit("다리 위에서 하나가 배로 떨어졌다. 걷어차서 물에 빠뜨렸다")
			z.get_tree().call_group("fx_shake", "shake", 6.0)
			Sfx.play("bash", z.position)
		Sfx.play("splash", z.position, 2.0, 0.7)
		z.get_tree().call_group("fx_view", "burst", z.position, 0.0, Color("9cc4d0"), 12)
		z.world.make_noise(z.position, 160.0)
		z.queue_free())


## 뱃전에 닿은 짐을 건져 올려요. 못 싣는 만큼은 그대로 떠 있어요
static func _scoop(car: Vehicle) -> void:
	var w := car.world
	var here := w.cell_of(car.position)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := here + Vector2i(dx, dy)
			var key := Vector3i(c.x, c.y, 0)
			if w.tile_at(c) != "~" or not w.has_loot(c, 0) or w.loot[key].get("full", false):
				continue
			var got: Array[String] = []
			var left := {}
			var items: Dictionary = w.loot[key]["items"]
			for item: String in items:
				if item == "drop":
					continue
				var n := mini(int(items[item]), car.room_for(item))
				if n > 0:
					car.add_cargo(item, n)
					got.append("%s %d" % [Gear.label(item), n])
				if n < int(items[item]):
					left[item] = int(items[item]) - n
			w.loot.erase(key)
			var s := w._sector_at(c)
			if s != null:
				s.loot.erase(key)
			if not left.is_empty():
				w.drop_loot(c, 0, left)
				w.loot[key]["full"] = true          # 배가 꽉 차서 두고 가는 것. 자꾸 말하지 않게
			if got.is_empty():
				car.rider.message.emit("짐칸이 꽉 차서 물에 뜬 짐을 못 싣는다")
			else:
				Sfx.play("splash", car.position, -6.0)
				car.rider.message.emit("물에 떠내려온 짐을 건졌다. %s" % ", ".join(got))


# ---------------------------------------------------------------- 물가에 놓기 (sector.gd)

## 도시의 물가에는 선착장과 매어 둔 배, 물길 한가운데에는 떠내려온 짐. 따로 정한 난수라 다른 것의 자리는 그대로예요
static func furnish(s: Sector, plan: Region) -> void:
	if s.flow.is_empty():
		return
	const S := Region.S
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, s.key, "boating"])
	var way: int = s.canal["way"]
	var wide: int = s.canal["wide"]
	if s.kind != Region.WILD and rng.randf() < (0.45 if wide == 4 else 0.3):
		var turn := way & (Canals.U | Canals.D) == 0
		for i in 14:
			if _pier(s, rng, turn, rng.randi_range(9, 56), wide):
				break
	if rng.randf() < 0.3:
		var wet: Array[int] = []
		for i in S * S:
			var x := i % S
			var y := i / S
			if s.flow[i] == 2 and s.tiles[i] == "~" and x > 2 and y > 2 and x < 61 and y < 61 and s.tiles[i - 1] == "~" and s.tiles[i - S] == "~":
				wet.append(i)
		if not wet.is_empty():
			var i := wet[rng.randi_range(0, wet.size() - 1)]
			var c := Vector2i(s.ox + i % S, s.oy + i / S)
			if not s._vehicle_near(c, 2.5):
				s.loot[Vector3i(c.x, c.y, 0)] = {"items": Sector.roll_items(rng, 1, s.tier), "searched": false}


## 선착장: 물가 한 줄과 (넓은 운하면) 물 위 한 줄에 널을 깔고 배를 매어 둬요. turn = 물이 동서로 흘러요
static func _pier(s: Sector, rng: RandomNumberGenerator, turn: bool, v: int, wide: int) -> bool:
	const S := Region.S
	var lo := int(Canals.MID) - wide / 2
	var at := func(a: int, b: int) -> int: return a * S + b if turn else b * S + a
	for b in range(v - 1, v + 5):
		if b > 61 or s.tiles[at.call(lo - 1, b)] != "." and b >= v and b < v + 4:
			return false
		for a in wide:
			if s.tiles[at.call(lo + a, b)] != "~":
				return false
	for b in range(v, v + 4):
		s.paving[at.call(lo - 1, b)] = Sector.PIER
		if wide == 4:
			s.tiles[at.call(lo, b)] = "."
			s.paving[at.call(lo, b)] = Sector.PIER
	var spot := Vector2i(lo + (2 if wide == 4 else 1), v + 2)
	if turn:
		spot = Vector2i(spot.y, spot.x)
	s._add_vehicle(rng, "boat", Vector2i(s.ox, s.oy) + spot, 0.0 if turn else PI * 0.5, 0.15)
	return true


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

## 이 배가 다리에 걸쳐 있으면 그 둘레의 다리 칸들
static func over(w: WorldMap, car: Vehicle) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if car.kind != "boat" or car.level != 0:
		return out
	var here := w.cell_of(car.position)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if deck(w, here + Vector2i(dx, dy)):
				out.append(here + Vector2i(dx, dy))
	return out


## 다리에 걸친 배는 다른 것들보다 먼저 그리고, 그 위에 다리 바닥을 다시 덮어요. 내 배는 다리 밑에서도 비쳐 보여요
static func draw(v: IsoView) -> void:
	v._tucked.clear()
	if v.vehicles == null or v.world.plan == null or v.world.test_map or v.world.floors.now != 0:
		return
	for car: Vehicle in v.vehicles.get_children():
		if car.kind != "boat" or not v._view.grow(120.0).has_point(v._iso(car.position)):
			continue
		var cells := over(v.world, car)
		if cells.is_empty():
			continue
		v._tucked[car] = true
		v._draw_actor(car, {})
		var from := v._m.cols.size()
		for c in cells:
			v._ground_cell(c.x, c.y)
		if car.rider != null:
			for i in range(from, v._m.cols.size()):
				v._m.cols[i].a *= 0.62
	v._flush()


## 선착장의 널과 물 쪽 말뚝
static func planks(v: IsoView, x: int, y: int, pts: PackedVector2Array) -> void:
	var iron: bool = v.world.plan != null and v.world.plan.lines.has(Vector2i(x >> 6, y >> 6))   # 철교: 쇠 바닥에 짙은 널
	v._m.poly(pts, Color("3c4448") if iron else Color("6e5a42"))
	for i in 4:
		var k := i * 0.25
		v._m.poly(PackedVector2Array([v._iso_t(x, y + k + 0.02), v._iso_t(x + 1, y + k + 0.02), v._iso_t(x + 1, y + k + 0.23), v._iso_t(x, y + k + 0.23)]), (Color("5c5a54") if iron else Color("8a7355")).darkened(0.05 * ((x * 3 + y * 5 + i) % 4)))


static func posts(v: IsoView, c: Vector2i) -> void:
	for i in 4:
		if v.world.tile_at(c + Streets.WAY[i]) == "~" and (c.x + c.y) % 2 == 0:
			var at := Vector2(c) + Vector2(0.5, 0.5) + Vector2(Streets.WAY[i]) * 0.44
			v._slab(at.x - 0.07, at.y - 0.07, at.x + 0.07, at.y + 0.07, -6.0, 15.0, Color("4d3d2c"))
