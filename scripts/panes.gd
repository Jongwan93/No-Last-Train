class_name Panes
extends RefCounted
## 1층 창문. 잠긴 집에 들어가는 시끄럽고 아픈 길이에요.
##  - 바깥벽의 창 앞에서 Space: 창을 깨요 (크게 울려요. 맨손이면 베여요). 깨진 창 앞에서 Space: 타고 넘어요.
##  - 남은 유리 조각은 넘을 때 살을 베어요. E로 치우면 괜찮아요. 판자가 있으면 E로 막을 수도 있어요.
##  - 좀비도 깨진 창으로 넘어 들어와요. 안에 있는 나를 보고 길이 막히면 창을 두드려 깨기도 해요.
## world.panes[Vector3i(건물 안쪽 칸 x, y, 바깥으로 난 쪽 0~3)] = {"s": 1 조각이 남음 / 2 치움 / 3 판자로 막음, "hp": 판자가 버티는 정도}. 없으면 멀쩡한 창이에요.

const NONE := Vector3i(0, 0, -1)
const SHARDS := 1
const CLEAR := 2
const BOARDS := 3
const NOISE := 340.0
const BOARD_HP := 130.0
const GLASS_HP := 24.0
const PLANKS := 2
## 창이 없거나 창살이 있는 건물과 벽
const HARD := ["cellblock", "prisonhall", "prisonmess", "prisonwork", "armory", "bank", "castle", "carrier", "lab"]
const BLANK := ["metal", "plant", "military", "police"]


## 이 칸에서 dir 쪽 벽에 난 창. 없으면 NONE
static func at(w: WorldMap, cell: Vector2i, dir: Vector2i) -> Vector3i:
	if w.floors.now != 0 or not w.barred(cell, dir) or w.door_on(cell, dir).x >= 0:
		return NONE
	var k := WorldMap.DIRS.find(dir)
	var a := w.building_at(cell)
	var b := w.building_at(cell + dir)
	if (a >= 0) == (b >= 0):
		return NONE
	var inner := cell if a >= 0 else cell + dir
	var key := Vector3i(inner.x, inner.y, k if a >= 0 else k ^ 1)
	if w.panes.has(key):
		return key
	var house: Dictionary = w.buildings[a if a >= 0 else b]
	if not house.get("thin", false) or house["type"] in HARD or house.get("st", false) and inner in Buildings.stairs_of(Buildings.rect_of(house), house["type"], true):
		return NONE
	var mat: String = house.get("face", Art.facade(house["type"], Region._hash(int(house["x"]), int(house["y"]))))
	if mat in BLANK or not w.walkable(cell, 0) or not w.walkable(cell + dir, 0) or boarded(inner, key.z):
		return NONE
	# 북쪽과 서쪽 벽의 창은 방 안에서 보이는 자리에만 있어요 (rooms.gd의 _build)
	if key.z in [0, 2] and Region._hash(inner.x * 3 + 1, inner.y * 5 + 2) % 3 != 0:
		return NONE
	return key


## 처음부터 널빤지로 막힌 창 (iso_view.gd의 _glass와 같은 셈)
static func boarded(inner: Vector2i, k: int) -> bool:
	return Region._hash((inner.x + (3 if k >= 2 else 0)) * 3, inner.y * 5) % 100 < 3


static func state(w: WorldMap, key: Vector3i) -> int:
	return int(w.panes[key]["s"]) if w.panes.has(key) else 0


static func key_of(w: WorldMap, cell: Vector2i, k: int) -> Vector3i:
	var key := Vector3i(cell.x, cell.y, k)
	if w.panes.has(key):
		return key
	var c := cell + WorldMap.DIRS[k]
	key = Vector3i(c.x, c.y, k ^ 1)
	return key if w.panes.has(key) else NONE


## 넘어 다닐 수 있는 깨진 창인지 (길찾기가 물어봐요)
static func open(w: WorldMap, cell: Vector2i, k: int) -> bool:
	if w.floors.now != 0:
		return false
	var s := state(w, key_of(w, cell, k))
	return s == SHARDS or s == CLEAR


static func put(w: WorldMap, key: Vector3i, s: int) -> void:
	w.panes[key] = {"s": s, "hp": BOARD_HP}
	w.touch(Vector2i(key.x, key.y))
	w._forget_paths()
	w.changed.emit()


static func middle(w: WorldMap, key: Vector3i) -> Vector2:
	return w.center_of(Vector2i(key.x, key.y)) + Vector2(WorldMap.DIRS[key.z]) * WorldMap.TILE * 0.5


static func smash(w: WorldMap, key: Vector3i) -> void:
	put(w, key, SHARDS)
	var spot := middle(w, key)
	Sfx.play("glass", spot, 2.0)
	w.make_noise(spot, NOISE)
	w.get_tree().call_group("fx_view", "burst", spot, 0.5, Color("b8d0d8"), 14)


# ---------------------------------------------------------------- 사람

static func facing(p: Player) -> Vector3i:
	return at(p.world, p.world.cell_of(p.position), p.facing) if p.level == 0 and p.vehicle == null else NONE


## Space로 할 일 (player.gd의 _find_action)
static func action(p: Player) -> Dictionary:
	var key := facing(p)
	if key == NONE:
		return {}
	match state(p.world, key):
		0:
			return {"hint": "Space: 창문 깨기" if not p.moving else "", "do": hit.bind(p, key)}
		BOARDS:
			return {}
	var sharp := state(p.world, key) == SHARDS
	return {"kind": "vault", "target": p.world.center_of(p.world.cell_of(p.position) + p.facing), "cost": Player.VAULT_COST, "time": 0.5 if p.has_skill("quick_vault") else 0.85,
		"end_level": 0, "arc": 0.35, "noise": 110.0, "xp": Player.XP_VAULT, "hint": "Space: 창문 넘기", "sharp": sharp}


static func hit(p: Player, key: Vector3i) -> void:
	if p.stamina < 4.0:
		p.message.emit("스태미나가 부족하다")
		return
	p.stamina -= 4.0
	var at_it := (middle(p.world, key) - p.position).normalized()
	p._start_swing("shove" if Gear.WEAPONS[p.equipped]["gun"] else p.equipped, at_it, 0.5)
	smash(p.world, key)
	if p.equipped == "fists" and not p.worn.has("hands"):
		p.hurt(4.0, ["l_hand", "r_hand"].pick_random())
	if p.locks != null and p.locks.on:
		p.locks.trip(Vector2i(key.x, key.y))


static func hint(p: Player) -> String:
	var key := facing(p)
	match state(p.world, key) if key != NONE else 0:
		SHARDS:
			return "E: 유리 조각 치우기"
		CLEAR:
			return "E: 판자로 막기 (판자 %d개)" % PLANKS if p.planks >= PLANKS else ""
		BOARDS:
			return "E: 판자 뜯기"
	return ""


## E로 할 일
static func use(p: Player) -> bool:
	var key := facing(p)
	var s := state(p.world, key) if key != NONE else 0
	if s == 0 or s == CLEAR and p.planks < PLANKS or p.busy_hands():
		return false
	match s:
		SHARDS:
			p.begin_chore(2.6, func() -> void:
				put(p.world, key, CLEAR)
				p.message.emit("남은 유리를 걷어 냈다"), "click")
		CLEAR:
			p.begin_chore(5.0, func() -> void:
				if p.planks >= PLANKS:
					p.planks -= PLANKS
					put(p.world, key, BOARDS)
					p.message.emit("창을 판자로 막았다"), "hammer")
		BOARDS:
			p.begin_chore(3.5, func() -> void:
				p.planks += 1
				put(p.world, key, CLEAR)
				p.message.emit("판자를 뜯어냈다. 하나는 쓸 만하다"), "hammer")
	return true


# ---------------------------------------------------------------- 좀비

## 가려는 칸 사이에 깨진 창이 있으면 타고 넘기 시작해요
static func cross(z: Zombie, goal: Vector2) -> bool:
	var w := z.world
	var here := w.cell_of(z.position)
	var dir := w.cell_of(goal) - here
	var k := WorldMap.DIRS.find(dir)
	if k < 0 or z.titan() or not w.barred(here, dir) or not open(w, here, k):
		return false
	var slow: float = {"half": 2.6, "fat": 1.7, "runner": 0.7, "climber": 0.6}.get(z.kind, 1.0)
	var to := w.center_of(here + dir)
	z.over = {"e": Vector3i(0, 0, -99), "t": 0.0, "need": 1.5 * slow, "from": z.position, "to": to.lerp(z.position, 0.15), "tried": false}
	z._face(to - z.position)
	Sfx.play("land", z.position, -8.0, 0.8)
	return true


## 쫓다가 길이 막혔을 때: 곁의 창을 두드려 깨요. 그러는 중이면 true
static func batter(z: Zombie, delta: float) -> bool:
	var w := z.world
	if z.titan() or z.level != 0 or w.floors.now != 0:
		return false
	var here := w.cell_of(z.position)
	for k in 4:
		var key := at(w, here, WorldMap.DIRS[k])
		if key == NONE or w.kept_out(Vector2i(key.x, key.y)) and not w.panes.has(key):
			continue
		var s := state(w, key)
		if s != 0 and s != BOARDS:
			continue
		z._pound(delta, middle(w, key), func() -> void:
			if state(w, key) == BOARDS:
				w.panes[key]["hp"] -= z._stats["bash"]
				if w.panes[key]["hp"] <= 0.0:
					Sfx.play("break", middle(w, key))
					put(w, key, CLEAR)
			else:
				z.pane_hurt += z._stats["bash"]
				if z.pane_hurt >= GLASS_HP:
					z.pane_hurt = 0.0
					smash(w, key))
		return true
	return false


static func to_save(w: WorldMap) -> Array:
	return w.panes.keys().map(func(k: Vector3i) -> Array: return [k.x, k.y, k.z, w.panes[k]["s"], roundi(w.panes[k]["hp"])])


static func from_save(w: WorldMap, a: Array) -> void:
	for e: Array in a:
		w.panes[Vector3i(int(e[0]), int(e[1]), int(e[2]))] = {"s": int(e[3]), "hp": float(e[4])}
