class_name Lumber
extends RefCounted
## 나무 베기. 도끼나 손도끼를 들고 나무 앞에서 E를 누르면 패기 시작하고, 넘어간 자리에 통나무 토막이 쌓여요.
##  - 토막은 가방에 한두 개쯤 들어가요. 밧줄이 있으면 X로 여럿을 묶어 등에 메요. 근력이 셀수록 많이 메요 (4 ~ 20토막).
##  - 도끼를 들고 토막 더미 앞에서 E를 누르면 그 자리에서 판자로 패요. 토막은 모닥불에도 얹어요.
##  - 패는 소리는 멀리 가요. 마을 안의 나무와 가로수는 못 베요.

const NONE := Vector2i(-1, -1)
const SECS := {"axe": 13.0, "fireaxe": 13.0, "hatchet": 21.0, "tomahawk": 22.0}      # 한 그루를 베는 시간
const SPLIT := 3.0                # 한 토막을 패는 시간 (손도끼는 더 걸려요)
const BEAT := 1.1                 # 도끼질 사이
const LOUD := 300.0
const LEAST := 4                  # 묶을 수 있는 가장 적은 토막
const MOST := 20
const LAND := 0.75                # 넘어가기 시작해서 땅에 닿기까지
const LONG := 150.0               # 쓰러진 나무의 길이


## 손에 든, 나무를 벨 수 있는 것
static func axe(p: Player) -> String:
	for id: String in [p.equipped, p.off_hand]:
		if SECS.has(Gear.base_of(id)):
			return id
	return ""


static func _free(p: Player) -> bool:
	return p.level == 0 and p.vehicle == null and p.world.floors.now == 0 and p.hauling.is_empty()


## 바로 앞의 벨 수 있는 나무
static func tree(p: Player) -> Vector2i:
	var here := p.world.cell_of(p.position)
	var c := here + p.facing
	if p.world.tile_at(here) == "t" and (p.world.center_of(here) - p.position).dot(Vector2(p.facing)) > 6.0:
		c = here                       # 나무가 선 칸 안, 줄기 바로 옆이에요
	if not _free(p) or p.world.tile_at(c) != "t" or c != here and p.world.barred(here, p.facing) or p.world.is_settlement(c):
		return NONE
	return c


static func wooded(world: WorldMap, at: Vector2i) -> bool:
	for y in range(-3, 4):
		for x in range(-3, 4):
			if world.tile_at(at + Vector2i(x, y)) == "t":
				return true
	return false


## 발밑이나 바로 앞에 쌓인 토막들
static func pile(p: Player) -> Vector2i:
	if _free(p):
		var here := p.world.cell_of(p.position)
		for c: Vector2i in [here, here + p.facing]:
			if logs_at(p.world, c) > 0 and not p.world.barred(here, c - here):
				return c
	return NONE


static func logs_at(world: WorldMap, c: Vector2i) -> int:
	return int(world.loot[Vector3i(c.x, c.y, 0)]["items"].get("log", 0)) if world.has_loot(c, 0) else 0


static func _change(world: WorldMap, c: Vector2i, item: String, n: int) -> void:
	var items: Dictionary = world.loot[Vector3i(c.x, c.y, 0)]["items"]
	items[item] = int(items.get(item, 0)) + n
	if items[item] <= 0:
		items.erase(item)
	if items.keys() == ["drop"]:
		world.take_loot(c, 0)
	world.touch(c)
	world.changed.emit()


static func hint(p: Player) -> String:
	var on := pile(p)
	if on != NONE:
		var out: Array[String] = []
		if axe(p) != "":
			out.append("E: 장작 패기")
		if logs_at(p.world, on) >= LEAST:
			out.append("X: 묶어 메기")
		if on == p.world.cell_of(p.position):
			out.append("F: 줍기 (누르고 있기)")
		return "   ".join(out)
	return "E: 나무 베기" if axe(p) != "" and tree(p) != NONE else ""


## E키. 할 일이 있었으면 true
static func use(p: Player) -> bool:
	if axe(p) == "":
		return false
	if pile(p) != NONE:
		if not p.busy_hands():
			_split(p, pile(p))
		return true
	var c := tree(p)
	if c == NONE:
		return false
	if not p.busy_hands():
		_chop(p, c)
	return true


# ---------------------------------------------------------------- 베기와 패기

static func pace(p: Player) -> float:
	return p.perk_f("chop_time", 1.0) * (1.0 + 0.4 * p.arm_pain())


## 도끼질 한 번: 몸짓, 소리, 힘, 튀는 나뭇조각. 지쳤으면 false
static func _hack(p: Player, at: Vector2, cost: float) -> bool:
	var id := axe(p)
	if id == "" or p.stamina < cost:
		p._chore = {}
		p.message.emit("숨이 차서 도끼를 내려놨다" if id != "" else "도끼가 손에 없다")
		return false
	p.stamina -= cost
	p._start_swing("hit", (at - p.position).normalized(), 0.3)
	Sfx.play("hammer", at, 1.0, 0.62)
	p.world.jolted.emit(p.world.cell_of(at), 0.8)
	p.world.make_noise(at, LOUD * p.perk_f("chop_noise", 1.0))
	p.get_tree().call_group("fx_view", "burst", at, 0.35, Color("c9a26a"), 5)
	if randf() < 0.2 * p.perk_f("chop_wear", 1.0):
		p._wear_weapon(id)
	return true


static func _chop(p: Player, c: Vector2i) -> void:
	var need: float = SECS[Gear.base_of(axe(p))] * pace(p)
	if p.notch[0] != c:
		p.notch = [c, 0.0]            # 베다 만 나무는 이어서 베요
	p.begin_chore(need * (1.0 - p.notch[1]), func() -> void:
		if p.world.tile_at(c) == "t":
			_fall(p, c), "", func() -> void:
		if _hack(p, p.world.center_of(c), 5.0):
			p.notch[1] = minf(0.95, p.notch[1] + BEAT / need))


## 나무가 내 반대쪽으로 넘어가요
static func _fall(p: Player, c: Vector2i) -> void:
	var w := p.world
	var way := c - w.cell_of(p.position)
	if way == Vector2i.ZERO:
		way = p.facing
	var root := w.center_of(c)
	var spot := c + way if w.walkable(c + way, 0) and not w.barred(c, way) else c
	p.notch = [NONE, 0.0]
	p.get_tree().call_group("fx_view", "timber", c, way, spot)      # 나무 칸이 비기 전에 모습을 넘겨요
	w.set_tile(c, ",")
	var n := 4 + absi(hash(c)) % 3 + int(p.perk_f("log_add", 0.0))
	w.drop_loot(spot, 0, {"log": n})
	w.changed.emit()
	p.gain_tree_xp("axe", 12.0)
	p.gain_tree_xp("might", 4.0)
	Sfx.play("creak", root, 3.0, 0.7)
	await p.get_tree().create_timer(LAND, false).timeout
	if not is_instance_valid(p):
		return
	Sfx.play("bash", root, 4.0, 0.7)
	w.make_noise(root, 460.0 * p.perk_f("chop_noise", 1.0))
	p.get_tree().call_group("fx_shake", "shake", 6.0)
	for z: Node2D in p._foes():
		var to := z.position - root
		var along := to.dot(Vector2(way))
		if z.get("level") != 0 or along < 8.0 or along > LONG or absf(to.cross(Vector2(way))) > 26.0:
			continue
		if p.perk_f("tree_crush", 0.0) > 0.0:
			z.call("hurt", 420.0, root)
		if Melee._up(z):
			z.call("push", root, 16.0, 0.8)


## 토막을 하나씩, 그만둘 때까지 계속 패요
static func _split(p: Player, c: Vector2i) -> void:
	var need := SPLIT * pace(p) * (1.5 if Gear.arm(axe(p)) == "axe1" else 1.0)
	p.begin_chore(need, func() -> void:
		if logs_at(p.world, c) <= 0:
			return
		_change(p.world, c, "plank", planks(p))
		_change(p.world, c, "log", -1)
		p.gain_tree_xp("axe", 2.0)
		if logs_at(p.world, c) > 0 and axe(p) != "" and pile(p) == c:
			_split(p, c)
		else:
			p.message.emit("다 팼다"), "", func() -> void: _hack(p, p.world.center_of(c), 3.0))


## 토막 하나에서 나오는 판자
static func planks(p: Player) -> int:
	return 1 + int(p.perk_f("plank_add", 0.0))


# ---------------------------------------------------------------- 묶어서 메기

## 한 번에 멜 수 있는 토막 수
static func most(p: Player) -> int:
	return clampi(LEAST + floori(p.level_of("might") * (MOST - LEAST) / 12.0) + int(p.perk_f("bundle_add", 0.0)), LEAST, MOST)


## X키: 더미의 토막을 밧줄로 묶어 메요. 옆 차의 짐칸에 실린 것도요. 할 일이 있었으면 true
static func tie(p: Player) -> bool:
	if p.near_kind != "" or not _free(p):
		return false
	var on := pile(p)
	var car := p.trunk_vehicle() as Vehicle if on == NONE else null
	var have := logs_at(p.world, on) if on != NONE else (int(car.cargo.get("log", 0)) if car != null else 0)
	if have <= 0 or on == NONE and have < LEAST:
		return false
	if p.busy_hands():
		return true
	if have < LEAST:
		p.message.emit("토막이 넷은 있어야 묶는다")
		return true
	var tied: bool = on != NONE and int(p.world.loot[Vector3i(on.x, on.y, 0)]["items"].get("rope", 0)) > 0
	if not tied and p.get_item("rope") <= 0:
		p.message.emit("묶을 밧줄이 없다")
		return true
	var n := mini(have, most(p))
	p.begin_chore(1.6 + n * 0.12, func() -> void:
		if on != NONE:
			if logs_at(p.world, on) < n:
				return
			if tied:
				_change(p.world, on, "rope", -1)
			_change(p.world, on, "log", -n)
		else:
			if not is_instance_valid(car) or int(car.cargo.get("log", 0)) < n:
				return
			car.add_cargo("log", -n)
		if not tied:
			p.add_item("rope", -1)
		p.hauling = {"type": "logs", "n": n, "turn": 0}
		p.building = false
		p.stamina = maxf(0.0, p.stamina - 6.0 - n * 0.6)
		p.message.emit("통나무 %d토막을 묶어 멨다" % n + ("" if n == have else ". 더는 못 멘다")), "squeak")
	return true


static func hauled(p: Player) -> int:
	return int(p.hauling.get("n", 0)) if p.hauling.get("type", "") == "logs" else 0


## 메고 걷는 빠르기. 힘에 부칠수록 느려요
static func slow(p: Player) -> float:
	return lerpf(0.9, 0.58, clampf(float(hauled(p)) / most(p), 0.0, 1.0))


## E키: 내려놓기. 밧줄도 같이 놓여서, 그대로 다시 멜 수 있어요
static func put(p: Player) -> void:
	var c := p.build_cell() if Movers.can_put(p) else p.world.cell_of(p.position)
	p.world.drop_loot(c, p.level, {"log": hauled(p), "rope": 1})
	p.hauling = {}
	p.world.changed.emit()
	p.world.make_noise(p.position, 200.0)
	Sfx.play("bash", p.position, -8.0, 0.8)


## 메고 있는 것을 실을 수 있는 차. 몇 토막 안 들어가는 오토바이는 빼요
static func trunk(p: Player) -> Vehicle:
	if hauled(p) <= 0 or p.vehicle != null or p.world.floors.now > 0:
		return null
	var v := p.trunk_vehicle() as Vehicle
	return v if v != null and v.room_for("log") >= mini(LEAST, hauled(p)) else null


static func load_up(p: Player, v: Vehicle) -> void:
	var n := mini(hauled(p), v.room_for("log"))
	v.add_cargo("log", n)
	p.hauling["n"] = hauled(p) - n
	if hauled(p) <= 0:
		p.hauling = {}
		p.add_item("rope", 1)
	Sfx.play("bash", p.position, -10.0, 0.9)
	p.message.emit("통나무 %d토막을 실었다" % n)


# ---------------------------------------------------------------- 그리기

static func _art(n: int) -> String:
	return "o_logs%d" % (4 if n < 6 else (8 if n < 11 else (14 if n < 17 else 20)))


static func draw_pile(v: IsoView, at: Vector2, cell: Vector2i, items: Dictionary, alpha: float) -> void:
	v._prop_art("%s/%d" % [_art(int(items["log"])) + ("" if items.has("rope") else "b"), absi(hash(cell)) % 4], at, Color(1, 1, 1, alpha))


## 등에 멘 묶음. 몸과 직각으로 가로놓여요
static func draw_load(v: IsoView, p: Player) -> void:
	var back := v._iso(p.position - Vector2(p.facing) * 9.0) - Vector2(0, p.lift * WorldMap.LOW_H + 23.0)
	v._prop_art("%s/%d" % [_art(hauled(p)), 1 if p.facing.x == 0 else 0], back, Color.WHITE, Color.WHITE, 0.94, false)
