class_name Rig
extends Node
## 초대형 트레일러: 군부대의 견인차(hauler)가 끌고, 그 안은 집으로 꾸며요.
## 안쪽은 지도의 맨 오른쪽 아래 구석에 따로 있어요. 트레일러마다 구역 하나(slot)를 쓰고, 방은 트레일러만 한 크기(SIZE)예요.
## 그 구역은 보통 건물과 똑같이 저장돼서 놓아둔 가구와 물건이 그대로 남아요. 밖의 트레일러가 어디로 가든 안은 그대로예요.
## 물: 밖에서 X로 호스를 잇거나(집 수도, 강물, 빗물통), 홈통을 달거나, 들고 온 물을 부어요. 안의 세면대와 욕조, 변기가 그 물을 써요.

const KIND := "bigtrailer"
const PULLER := "hauler"
const SLOTS := 12
const SIZE := Vector2i(11, 3)         # 안쪽의 크기 (칸). 바깥은 길이 10.5, 폭 2.3칸
const AT := Vector2i(46, 54)          # 구역 안에서 방이 있는 자리
const BATH := 2                       # 왼쪽 끝 두 칸은 화장실
const DOOR := Vector2i(6, 0)          # 옆문이 있는 칸 (방의 왼쪽 위에서)
const TANK := 120.0                   # 물탱크 (병)
const HOSE := 9                       # 호스가 닿는 거리 (칸)
const FLOW := 0.2                     # 호스로 1초에 차는 물
const PORT := Vector2(-2.1, 1.15)     # 트레일러 가운데에서 물 꽂는 데까지 (앞, 옆. 칸)
const FIFTH := 1.6                    # 견인차 가운데에서 트레일러를 얹는 판까지 (칸)
const PIN := 4.29                     # 트레일러 가운데에서 앞쪽 핀까지

var main: Node
var world: WorldMap
var player: Player
var homes := {}                       # 트레일러 id → {"slot", "x", "y", "dir", "water", "raw", "hose", "gutter", "at"}
var siege := 0                        # 안에 있는 동안 밖에 몰려든 좀비
var _tick := 0.0
var _thud := 0.0


# ---------------------------------------------------------------- 안쪽의 자리

static func key_of(slot: int) -> Vector2i:
	return Vector2i(Region.SW - 1 - slot, Region.SH - 1)


## 이 구역이 몇 번째 트레일러의 안쪽인지. 아니면 -1
static func slot_of(key: Vector2i) -> int:
	return Region.SW - 1 - key.x if key.y == Region.SH - 1 and key.x < Region.SW and key.x >= Region.SW - SLOTS else -1


static func room(slot: int) -> Rect2i:
	return Rect2i(key_of(slot) * 64 + AT, SIZE)


static func build(plan: Region, key: Vector2i) -> Sector:
	var s := Sector.new(key)
	s.tiles.fill(" ")
	s.kind = Region.WILD
	s.town = -1
	s.built = true
	s.tier = plan.tier_at(Vector2i(s.ox + 32, s.oy + 32))
	var r := room(slot_of(key))
	s.fill_rect(r, "f")
	s.add_building(r, "trailer", 1)
	var o := r.position
	s.buildings[-1]["thin"] = true
	s.buildings[-1]["rooms"] = {"0": [[o.x, o.y, BATH, r.size.y, "trailerbath"], [o.x + BATH, o.y, r.size.x - BATH, r.size.y, "trailerroom"]]}
	for x in r.size.x:
		s.bar(o + Vector2i(x, 0), 0, true)
		s.bar(o + Vector2i(x, r.size.y - 1), 1, true)
	for y in r.size.y:
		s.bar(o + Vector2i(0, y), 2, true)
		s.bar(o + Vector2i(r.size.x - 1, y), 3, true)
		s.bar(o + Vector2i(BATH, y), 2, true)
	_door(s, o + DOOR, 0)
	_door(s, o + Vector2i(BATH, 1), 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([plan.seed, key, "rig"])
	for e: Array in [["toilet", 0, 0, 0], ["sink", 1, 0, 0], ["bathtub", 0, 2, 2], ["locker", 10, 0, 0], ["crates", 10, 2, 2], ["crates", 9, 2, 2]]:
		var c := o + Vector2i(e[1], e[2])
		s.set_tile(c, "u")
		s.furniture[c] = {"type": e[0], "rot": e[3], "searched": Buildings.FURNITURE[e[0]]["loot"] == "", "items": {}}
	s.furniture[o + Vector2i(10, 0)]["items"] = {"bandage": 2, "soap": 1, "food": rng.randi_range(1, 3)}
	s.furniture[o + Vector2i(10, 2)]["items"] = {"plank": rng.randi_range(5, 8)}
	s.furniture[o + Vector2i(9, 2)]["items"] = {"part": rng.randi_range(2, 4), "scrap": rng.randi_range(3, 6)}
	s.find_busy()
	return s


static func _door(s: Sector, c: Vector2i, side: int) -> void:
	var i := (c.y - s.oy) * 64 + c.x - s.ox
	s.edge[i] = s.edge[i] & 15 | 16 << side
	s.set_tile(c, "d")


## 견인차와 트레일러를 이어진 채로 세워 둬요. at = 견인차의 자리 (칸), dir = 앞쪽
static func stand(s: Sector, rng: RandomNumberGenerator, at: Vector2, dir: Vector2) -> bool:
	var back := at - dir * (FIFTH + PIN)
	for one: Array in [[at, 3.0], [back, 5.3]]:
		for i in 13:
			for side: float in [-1.0, 0.0, 1.0]:
				var c := Vector2i((one[0] + dir * float(one[1]) * (i / 6.0 - 1.0) + dir.orthogonal() * side).floor())
				if not s.has(c) or not s.is_open(c) or s.roof_of(c) != 0:
					return false
	for v: Dictionary in s.vehicles:
		var to := Vector2(v["x"], v["y"]) / 48.0 - (at + back) * 0.5
		if absf(to.dot(dir)) < 10.5 and absf(to.cross(dir)) < 3.6:
			return false
	var name := "%d,%d,rig" % [s.key.x, s.key.y]
	var st: Dictionary = Vehicle.KINDS[PULLER]
	s.vehicles.append({"id": name, "kind": KIND, "x": back.x * 48.0, "y": back.y * 48.0, "dir": dir.angle(), "fuel": 0.0, "hp": Vehicle.KINDS[KIND]["hp"], "air": false, "tint": 0, "shells": 0})
	s.vehicles.append({"id": name + "p", "kind": PULLER, "x": at.x * 48.0, "y": at.y * 48.0, "dir": dir.angle(), "fuel": st["tank"] * rng.randf_range(0.3, 0.6), "hp": st["hp"] * rng.randf_range(0.7, 1.0), "air": false, "tint": 0, "shells": 0, "tow": name})
	return true


# ---------------------------------------------------------------- 드나들기

## 지금 들어가 있는 트레일러의 id. 밖이면 ""
func inside() -> String:
	var n := slot_of(world.sector_key(world.cell_of(player.position))) if world.plan != null else -1
	if n >= 0:
		for id: String in homes:
			if int(homes[id]["slot"]) == n:
				return id
	return ""


func _home(v: Vehicle) -> Dictionary:
	if not homes.has(v.id):
		var taken := homes.values().map(func(h: Dictionary) -> int: return int(h["slot"]))
		var slot := range(SLOTS).filter(func(i: int) -> bool: return not taken.has(i))
		if slot.is_empty():
			return {}
		homes[v.id] = {"slot": slot[0], "water": 0.0, "raw": false, "hose": {}, "gutter": false, "at": world.now}
	var h: Dictionary = homes[v.id]
	h["x"] = v.position.x
	h["y"] = v.position.y
	h["dir"] = v.heading.angle()
	return h


func enter(v: Vehicle) -> void:
	if world.plan == null or player.vehicle != null:
		return
	if v.broken():
		player.message.emit("문틀이 휘어서 안 열린다")
		return
	var h := _home(v)
	if h.is_empty():
		player.message.emit("문이 안에서 용접돼 있다")
		return
	v.used = true
	_forget_far(v)
	siege = 0
	var from := player.position
	var c := room(h["slot"]).position + DOOR
	world.focus(world.center_of(c))
	main.underground._bring(from, world.center_of(c + Vector2i.DOWN))
	player.position = world.center_of(c)
	_sync()
	world.twin(world.sector_key(world.cell_of(from)))
	Sfx.play("door", player.position)


## 견인차도 구역이 치워질 때 자리를 기억하게 해요
func _forget_far(v: Vehicle) -> void:
	if v.towed_by != null and is_instance_valid(v.towed_by):
		v.towed_by.used = true


func leave() -> bool:
	var id := inside()
	if id == "":
		return false
	var from := player.position
	var h: Dictionary = homes[id]
	var mid := Vector2(h["x"], h["y"])
	var way := Vector2.from_angle(float(h["dir"]))
	world.focus(mid)
	var spot := Vector2.INF
	for side: float in [1.0, -1.0]:
		for along: float in [1.0, 0.0, 2.0, -2.0, 3.5, -4.0]:
			var p := mid + (way * along + way.orthogonal() * side * 2.0) * WorldMap.TILE
			if spot == Vector2.INF and world.can_stand(p, Player.RADIUS, 0) and not world.parked.has(world.cell_of(p)):
				spot = p
	if spot == Vector2.INF:
		spot = world._free_spot(mid + way.orthogonal() * WorldMap.TILE * 2.0)
	player.position = spot
	main.underground._bring(from, spot)
	_sync()
	Sfx.play("door", spot)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in mini(siege, 14):
		var c: Vector2i = main._cell_around_player(rng, 380.0, 760.0)
		if c.x >= 0:
			main._make_zombie(c).alert(spot)
	for z: Zombie in main.zombies.get_children():
		if z.position.distance_to(spot) < 300.0:
			z.alert(spot)
	siege = 0
	return true


## 어디에 있는지를 세상에 알려요 (지도의 점, 소리가 나는 자리, 바깥 날씨)
func _sync() -> void:
	var id := inside()
	world.aboard = id != "" or world.plan != null and slot_of(world.sector_key(world.cell_of(player.position))) >= 0
	world.berth = Vector2(homes[id]["x"], homes[id]["y"]) if id != "" else Vector2.INF


## 바로 앞에 있는 게 나가는 문인지
func at_door() -> bool:
	if not world.aboard or player.near_door.x < 0:
		return false
	var n := slot_of(world.sector_key(player.near_door))
	return n >= 0 and player.near_door == room(n).position + DOOR


## E키: 나가는 문, 변기. 한 일이 있으면 true
func touch() -> bool:
	if at_door():
		return leave()
	if not world.aboard or player.near_door.x >= 0:
		return false
	if world.furniture.get(player.near_furniture, {}).get("type", "") == "toilet":
		flush()
		return true
	return false


## 습격이 왔는데 내가 트레일러 안에 있어요
func besiege(n: int) -> void:
	siege += ceili(n * 0.5)
	player.message.emit("밖에서 수많은 발이 땅을 끈다. 얇은 벽 하나를 두고")
	_thud = world.now + 4.0


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or world.plan == null:
		return
	_tick = 0.4
	_sync()
	if world.aboard and world.berth != Vector2.INF:
		world.twin(world.sector_key(world.cell_of(world.berth)))
	if siege > 0 and world.aboard and world.now > _thud:
		_thud = world.now + randf_range(1.5, 6.0) * world.rush
		Sfx.play("bash", player.position, -10.0, randf_range(0.55, 0.8))
		if randf() < 0.05:
			siege = maxi(0, siege - 2)          # 지치면 흩어져요
	for id: String in homes:
		_fill(homes[id])
	for v: Vehicle in main.vehicles.get_children():
		if v.kind == KIND and homes.has(v.id):
			var h: Dictionary = homes[v.id]
			if not h["hose"].is_empty() and v.position.distance_to(Vector2(h["x"], h["y"])) > 20.0:
				h["hose"] = {}
				player.message.emit("이어 둔 호스가 빠졌다")
			h["x"] = v.position.x
			h["y"] = v.position.y
			h["dir"] = v.heading.angle()


# ---------------------------------------------------------------- 물

## 지난번부터 지금까지 들어온 물. 호스는 이어 둔 데에 따라, 홈통은 온 비만큼
func _fill(h: Dictionary) -> void:
	var from := maxf(float(h["at"]), world.now - 7200.0 * 4.0)
	if world.now - from < 1.0:
		return
	h["at"] = world.now
	if h["hose"].get("kind", "") == "river" or h["hose"].get("kind", "") == "main" and Era.taps(main.cycle.day):
		_pour(h, FLOW * (world.now - from), h["hose"]["kind"] == "river")
	if h["gutter"] and h["water"] < TANK:
		var step := maxf(1.0, (world.now - from) / 60.0)
		var t := from
		while t < world.now:
			_pour(h, Weather.rain_at(t, world.seed) * Homestead.RAIN_FILL * 3.0 * minf(step, world.now - t), true)
			t += step


func _pour(h: Dictionary, n: float, raw: bool) -> float:
	var more := clampf(n, 0.0, TANK - h["water"])
	h["water"] += more
	if raw and more > 0.0:
		h["raw"] = true
	return more


## 안에서 쓰는 물
func left() -> int:
	return int(homes.get(inside(), {}).get("water", 0.0))


func raw() -> bool:
	return homes.get(inside(), {}).get("raw", false)


func use(n: float) -> void:
	var h: Dictionary = homes.get(inside(), {})
	if not h.is_empty():
		h["water"] = maxf(0.0, h["water"] - n)
		if h["water"] < 1.0:
			h["raw"] = false


func flush() -> void:
	if left() < 1:
		player.message.emit("레버가 헛돈다. 물이 있어야 쓴다")
		return
	player.begin_chore(4.0, func() -> void:
		use(1.0)
		player.vit.cheer(3.0)
		Sfx.play("gulp", player.position, -4.0, 0.6)
		player.message.emit("물이 내려간다. 문명의 소리다"), "")


static func level(water: float) -> String:
	return "비었다" if water < 1.0 else ("바닥에 조금 있다" if water < TANK * 0.2 else ("반쯤 찼다" if water < TANK * 0.7 else "가득하다"))


## 호스가 닿는 물: {"kind": "main" 살아 있는 수도 | "tap" 집에 남은 물 | "barrel" 빗물통 | "river" 강물, "cell"}. 없으면 빈 사전
func source(v: Vehicle) -> Dictionary:
	var best := {}
	var near := INF
	var here := world.cell_of(v.position)
	var far := HOSE + 5
	for dy in range(-far, far + 1):
		for dx in range(-far, far + 1):
			var c := here + Vector2i(dx, dy)
			var t := world.tile_at(c)
			var kind := ""
			if t == "~":
				kind = "river"
			elif t == "V":
				kind = "barrel" if world.facilities.has(c) and main.home.barrel(world.facilities[c]) >= 1.0 else ""
			elif t == "u" and Homestead.TAPS.has(world.furniture.get(c, {}).get("type", "")):
				kind = "main" if Era.taps(main.cycle.day) else ("tap" if main.home.tap_left(c) > 0 else "")
			if kind == "":
				continue
			var d := v.gap_to(world.center_of(c)) / WorldMap.TILE
			# 깨끗한 물이 닿으면 그쪽부터
			if d <= HOSE and d + (20.0 if kind == "river" else 0.0) < near:
				near = d + (20.0 if kind == "river" else 0.0)
				best = {"kind": kind, "cell": c}
	return best


func connect_hose(v: Vehicle) -> String:
	var h := _home(v)
	var from := source(v)
	if h.is_empty() or from.is_empty():
		return "호스가 닿는 데에 물이 없다"
	var c: Vector2i = from["cell"]
	h["hose"] = {"kind": from["kind"], "x": c.x, "y": c.y}
	h["at"] = world.now
	v.used = true
	Sfx.play("splash", player.position, -6.0)
	match from["kind"]:
		"tap":
			var n := _pour(h, main.home.tap_left(c), false)
			main.home._draw_water("tap", c, ceili(n))
			return "집에 남아 있던 물이 쿨럭거리며 넘어왔다"
		"barrel":
			var n := _pour(h, main.home.barrel(world.facilities[c]), true)
			main.home._draw_water("V", c, ceili(n))
			return "빗물통의 물을 옮겨 담았다"
		"river":
			return "호스를 강물에 담갔다. 손펌프가 천천히 물을 끌어 올린다"
	return "수도를 이었다. 물이 차오르는 소리가 난다"


## 밖에서 X로 살펴볼 때의 일들 (garage.gd의 HoodAsk)
func acts(v: Vehicle) -> Array:
	var h: Dictionary = homes.get(v.id, {})
	var out: Array = [["안으로 들어가기", func() -> void: enter(v)]]
	if not h.get("hose", {}).is_empty():
		out.append(["호스 걷기", func() -> void:
			h["hose"] = {}
			player.message.emit("호스를 말아 걸었다")])
	else:
		out.append(["수도 호스 잇기", func() -> void:
			player.begin_chore(4.0, func() -> void: player.message.emit(connect_hose(v)), "step")])
	var had: int = player.stuff.get("water", 0) + player.stuff.get("rawwater", 0)
	if had > 0 and h.get("water", 0.0) < TANK - 1.0:
		out.append(["가진 물을 탱크에 붓기", func() -> void:
			var to := _home(v)
			for id: String in ["water", "rawwater"]:
				var n := mini(player.stuff.get(id, 0), int(TANK - to["water"]))
				if n > 0:
					player.add_item(id, -n)
					player.add_item("bottle", n)
					_pour(to, n, id == "rawwater")
			v.used = true
			player.message.emit("탱크에 물을 부었다")])
	if not h.get("gutter", false):
		out.append(["지붕에 빗물 홈통 달기   ← 고철 3, 부품 1", func() -> void:
			var cost := {"scrap": 3, "part": 1}
			if not player._has_cost(cost):
				player.message.emit("재료가 모자란다")
				return
			player.begin_chore(8.0, func() -> void:
				if player._has_cost(cost):
					player._pay(cost)
					_home(v)["gutter"] = true
					v.used = true
					player.message.emit("이제 비가 오면 탱크에 물이 고인다"), "hammer")])
	return out


## 이어 둔 호스를 땅에 그려요
func draw(v: IsoView) -> void:
	for car: Vehicle in main.vehicles.get_children():
		if car.kind != KIND or not homes.has(car.id) or homes[car.id]["hose"].is_empty():
			continue
		var hose: Dictionary = homes[car.id]["hose"]
		var to := Vector2(int(hose["x"]) + 0.5, int(hose["y"]) + 0.5)
		var side := signf((to * WorldMap.TILE - car.position).dot(car.heading.orthogonal()))
		var from := car.position / WorldMap.TILE + car.heading * PORT.x + car.heading.orthogonal() * PORT.y * (side if side != 0.0 else 1.0)
		var bend := (to - from).orthogonal() * 0.22
		var last := v._iso_t(from.x, from.y)
		v._m.line(last - Vector2(0, 34), last, Color("2c6a48"), 3.4)
		for i in range(1, 25):
			var k := i / 24.0
			var p := from.lerp(to, k) + bend * sin(k * TAU) * (1.0 - k * 0.4)
			var at := v._iso_t(p.x, p.y)
			v._m.line(last + Vector2(1, 2), at + Vector2(1, 2), Color(0, 0, 0, 0.3), 3.6)
			v._m.line(last, at, Color("3a8a5c"), 3.4)
			last = at


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"homes": homes.duplicate(true), "siege": siege}


func from_save(d: Dictionary) -> void:
	homes.clear()
	siege = int(d.get("siege", 0))
	for id: String in d.get("homes", {}):
		var h: Dictionary = d["homes"][id].duplicate(true)
		h["slot"] = int(h["slot"])
		homes[id] = h
	_sync()
