class_name Upkeep
extends Node
## 낡음과 손보기. 비바람을 맞는 벽과 담, 지붕은 날마다 조금씩 상해요. 나무는 빨리, 벽돌과 콘크리트는 아주 천천히.
## 날씨만으로는 무너지지 않아요. 대신 약해지고, 지붕이 낡으면 비가 새서 방이 눅눅해져요.
## '집 손보기'(역할 3)를 맡은 주민은 보관함에서 재료를 꺼내 상한 데를 고치고, 그려 둔 설계도(blueprint.gd)대로 지어요.

const DAY := 7200.0
const EVERY := 600.0               # 이만큼 지나야 한 번 셈해요
const WEAR := {"wood": 0.02, "log": 0.012, "brick": 0.003, "con": 0.002}     # 하루에 상하는 몫
const KIND := {"mesh": 0.01, "shutter": 0.006}
const LEAST := 0.35                # 날씨로는 여기까지만
const LEAK := 0.55                 # 지붕이 이만큼 낡으면 새요
const ROOF_COST := {"plank": 1, "nails": 2}
const RANGE := 1400.0              # 주민이 침상에서 이만큼 안의 일을 해요
const TIRED := 0.75                # 이보다 성하면 주민이 안 건드려요

var world: WorldMap
var player: Player
var bonds: Bonds
var _beat := 0.0
var _drip := 0.0
var _ban := {}                     # 못 하겠던 일 → 다시 해 볼 때
var _told := {}                    # 주민 → 재료가 없다고 말한 때


func _process(delta: float) -> void:
	_beat -= delta
	if _beat <= 0.0:
		_beat = 1.0
		weather(world)
	_drip -= delta
	if _drip <= 0.0 and world.rain > 0.1 and not world.snowing() and player.level == 0:
		_drip = randf_range(0.5, 1.4)
		var c := world.cell_of(player.position) + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		if leaks(world, c):
			Sfx.play("drip", world.center_of(c), -8.0, randf_range(0.9, 1.2))


# ---------------------------------------------------------------- 낡음

## 비바람을 맞는 자리인지. 양쪽이 다 지붕 밑이면 안 맞아요
static func exposed(w: WorldMap, e: Vector3i) -> bool:
	return not Carpentry.sides(e).all(func(c: Vector2i) -> bool: return w.roof_of(c) > 0)


static func exposed_up(w: WorldMap, e: Vector3i) -> bool:
	return not Carpentry.sides(e).all(func(c: Vector2i) -> bool: return Loft.covered(w, c))


static func weather(w: WorldMap) -> void:
	var harsh := 1.0 + 2.0 * w.rain + 3.0 * w.gale + 2.0 * w.blizzard
	_age(w, w.built, exposed, harsh)
	_age(w, w.lofts, exposed_up, harsh)
	for c: Vector2i in w.slabs:
		var s: Dictionary = w.slabs[c]
		if not s.has("roof") or s.has("roof2") or not Carpentry.laid(w, c, "roof") in ["wood", "log"]:
			continue
		var gap: float = w.now - float(s.get("w", w.now))
		if s.has("w") and gap < EVERY and gap >= 0.0:
			continue
		s["w"] = floorf(w.now * 4.0) / 4.0        # 적어 두었다 읽어도 똑같게
		if gap > 0.0:
			var salt := 0.6 + 0.8 * (Region._hash(c.x, c.y) % 100) / 100.0      # 널마다 낡는 빠르기가 달라요
			s["worn"] = minf(1.0, float(s.get("worn", 0.0)) + 1.5 * salt * WEAR[Carpentry.laid(w, c, "roof")] * harsh * minf(gap / DAY, 20.0))
			w.touch(c)


static func _age(w: WorldMap, walls: Dictionary, open: Callable, harsh: float) -> void:
	for e: Vector3i in walls:
		var b: Dictionary = walls[e]
		var gap: float = w.now - float(b.get("w", w.now))
		if b.has("w") and gap < EVERY and gap >= 0.0:
			continue
		b["w"] = floorf(w.now * 4.0) / 4.0        # 적어 두었다 읽어도 똑같게
		if gap <= 0.0 or not open.call(w, e):
			continue
		var top := Carpentry.max_hp(b)
		var rate: float = KIND.get(b["id"], WEAR[Carpentry.mat_of(b)])
		b["hp"] = maxf(minf(b["hp"], top * LEAST), b["hp"] - top * rate * harsh * minf(gap / DAY, 20.0))
		w.touch(Vector2i(e.x, e.y))


static func leaks(w: WorldMap, c: Vector2i) -> bool:
	return float(w.slabs.get(c, {}).get("worn", 0.0)) > LEAK


## 이 방의 칸 가운데 비가 새는 몫 (decor.gd의 아늑함)
static func damp(w: WorldMap, cells: Array) -> float:
	var n := 0
	for c: Vector2i in cells:
		n += int(leaks(w, c))
	return n / maxf(1.0, cells.size())


## 지붕을 새로 이었거나 뜯었어요
static func fresh(w: WorldMap, c: Vector2i) -> void:
	if w.slabs.has(c):
		w.slabs[c].erase("worn")
		w.slabs[c].erase("w")


# ---------------------------------------------------------------- 내가 손보기

static func _wall(p: Player) -> Vector3i:
	var e := Carpentry.facing(p)
	return e if e != Carpentry.NONE and p.world.built[e]["hp"] < Carpentry.max_hp(p.world.built[e]) * 0.85 else Carpentry.NONE


static func hint(p: Player) -> String:
	if p.level != 0 or p.vehicle != null or p.world.floors.now > 0 or not Bench.has_tool(p, "hammer"):
		return ""
	var e := _wall(p)
	if e != Carpentry.NONE:
		return "E: %s 손보기" % Carpentry.name_of(p.world, e)
	return "E: 새는 지붕 손보기" if leaks(p.world, p.world.cell_of(p.position)) else ""


static func use(p: Player) -> bool:
	if hint(p) == "":
		return false
	if p.busy_hands():
		return true
	var e := _wall(p)
	if e != Carpentry.NONE:
		Carpentry._mend(p, e)
	else:
		mend_roof(p, p.world.cell_of(p.position))
	return true


static func mend_roof(p: Player, c: Vector2i) -> void:
	if not Masonry.can(p, ROOF_COST):
		p.message.emit("손보려면 %s이(가) 있어야 한다" % p.cost_text(ROOF_COST))
		return
	p.begin_chore(3.0, func() -> void:
		if not p.world.slabs.get(c, {}).has("roof") or not Masonry.can(p, ROOF_COST):
			return
		Masonry.pay(p, ROOF_COST)
		fresh(p.world, c)
		p.world.touch(c)
		Carpentry._noise(p), "hammer")


# ---------------------------------------------------------------- 주민이 손보기

## 침상 둘레의 보관함과 더미들 (masonry.gd의 _stores와 같은 모양)
func stores(home: Vector2) -> Array:
	var out := []
	for c: Vector2i in world.facilities:
		if world.facilities[c]["type"] == "N" and world.center_of(c).distance_to(home) < RANGE:
			out.append([world.facilities[c]["items"], c, "box"])
	for k: Vector3i in world.loot:
		if k.z == 0 and world.loot[k]["items"].has("drop") and world.center_of(Vector2i(k.x, k.y)).distance_to(home) < RANGE:
			out.append([world.loot[k]["items"], Vector2i(k.x, k.y), "pile"])
	return out


static func enough(cost: Dictionary, from: Array) -> bool:
	for item: String in cost:
		var n := 0
		for s: Array in from:
			n += int(s[0].get(item, 0))
		if n < cost[item]:
			return false
	return true


func _doable(job: Dictionary) -> bool:
	match job["do"]:
		"wall":
			return world.built.has(job["k"]) and world.built[job["k"]]["hp"] < Carpentry.max_hp(world.built[job["k"]]) * 0.9
		"roof":
			return world.slabs.get(job["k"], {}).has("worn")
	return world.plots.has(job["k"]) and (not job.has("dir") or Carpentry.refuse(world, job["here"], job["dir"], world.plots[job["k"]]["id"], false, null) == "")


func _spots(job: Dictionary) -> Array:
	match job["do"]:
		"wall": return Blueprint.stands(world, Vector4i(job["k"].x, job["k"].y, job["k"].z, 0))
		"roof": return [[job["k"], Vector2i.UP]] if world.walkable(job["k"], 0) else Blueprint.stands(world, Vector4i(job["k"].x, job["k"].y, 0, 3))
	return Blueprint.stands(world, job["k"])


## 이 주민이 할 만한 일들, 급한 것부터
func chores(home: Vector2) -> Array:
	var out := []
	for e: Vector3i in world.built:
		var b: Dictionary = world.built[e]
		var k: float = b["hp"] / Carpentry.max_hp(b)
		if k < TIRED and Carpentry.middle(e).distance_to(home) < RANGE:
			out.append({"do": "wall", "k": e, "rank": k, "secs": 6.0, "cost": Carpentry.PIECES[b["id"]].get("mend", Carpentry.MATS[Carpentry.mat_of(b)]["mend"])})
	for c: Vector2i in world.slabs:
		if leaks(world, c) and world.center_of(c).distance_to(home) < RANGE:
			out.append({"do": "roof", "k": c, "rank": 0.7, "secs": 6.0, "cost": ROOF_COST})
	for k: Vector4i in world.plots:
		var at := world.center_of(Vector2i(k.x, k.y))
		if at.distance_to(home) < RANGE:
			var one: Dictionary = world.plots[k]
			out.append({"do": "plan", "k": k, "rank": 1.0 + Blueprint.ORDER.find(k.w) + at.distance_to(home) * 0.0001, "secs": 1.6 * Carpentry.SECS[one["id"]] * Carpentry.MATS[one["m"]]["secs"], "cost": Blueprint.cost(world, k)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rank"] < b["rank"])
	return out


func pick(r: Resident) -> Dictionary:
	var all := chores(r._home)
	if all.is_empty():
		return {}
	var from := stores(r._home)
	var taken := {}
	for o: Resident in get_tree().get_nodes_in_group("residents"):
		if o != r and not o.job.is_empty():
			taken[o.job["k"]] = true
	var short := false
	var tried := 0
	for job: Dictionary in all:
		if taken.has(job["k"]) or float(_ban.get(job["k"], 0.0)) > world.now:
			continue
		if not enough(job["cost"], from):
			short = true
			continue
		tried += 1
		if tried > 12:
			break
		var here := world.cell_of(r.position)
		for spot: Array in _spots(job):
			job["here"] = spot[0]
			job["dir"] = spot[1]
			if not _doable(job):
				continue
			var way := world._search(here, spot[0], 0)
			if here == spot[0] or way[1] == spot[0] or world._search(spot[0], here, 0)[1] == here:
				job["step"] = "fetch"
				break
			if not job.has("step") and world.door_toward(r.position, world.center_of(spot[0])).x >= 0:
				job["step"] = "fetch"      # 닫힌 문은 열고 나가요
				break
		if job.has("step"):
			job["t"] = 0.0
			job["left"] = job["secs"]
			for s: Array in from:
				if job["cost"].keys().any(func(i: String) -> bool: return int(s[0].get(i, 0)) > 0):
					job["box"] = s[1]
					break
			return job
		_ban[job["k"]] = world.now + 60.0
	if short and world.now - float(_told.get(r.resident_name(), -DAY)) > DAY * 0.5:
		_told[r.resident_name()] = world.now
		if bonds != null and r.position.distance_to(player.position) < 500.0:
			bonds.say(r.resident_name(), "손볼 데는 많은데 재료가 없어요. 보관함에 좀 넣어 주세요.")
	return {}


func work(r: Resident, delta: float) -> void:
	_shut(r, delta)
	if world.darkness > 0.65 or world.gale > 0.5 or world.blizzard > 0.5:
		_drop(r)
		r._go(delta, r._home)
		return
	if r.job.is_empty():
		r.idle -= delta
		if r.idle <= 0.0:
			r.idle = 2.5
			r.job = pick(r)
		if r.job.is_empty():
			r._go(delta, r._home)
		return
	var job := r.job
	job["t"] += delta
	if not _doable(job) or job["t"] > 70.0:
		_ban[job["k"]] = world.now + 90.0
		_drop(r)
		return
	match job["step"]:
		"fetch":
			var box := world.center_of(job["box"])
			if r.position.distance_to(box) > 62.0:
				_walk(r, delta, _beside(r, job["box"]))
				return
			var from := stores(r._home)
			if not enough(job["cost"], from):
				r.job = {}
				return
			Masonry.draw(world, job["cost"], from)
			job["paid"] = true
			job["step"] = "go"
			job["t"] = 0.0
			Sfx.play("clack", r.position, -10.0)
		"go":
			var at := world.center_of(job["here"])
			if r.position.distance_to(at) > 12.0:
				_walk(r, delta, at)
				return
			job["step"] = "hit"
			job["t"] = 0.0
		"hit":
			r._face(Vector2(job["dir"]))
			job["left"] -= delta
			if r.stab_t <= 0.0:
				r.stab_t = 0.62
				var soft: bool = job["do"] == "plan" and world.plots[job["k"]]["m"] in ["brick", "con"]
				Sfx.play("clack" if soft else "hammer", r.position, -7.0, randf_range(0.92, 1.08))
				world.make_noise(r.position, 90.0)
			if job["left"] <= 0.0 and not _blocked(job):
				_finish(job)
				job.erase("paid")
				r.job = {}
				r.idle = 0.4


## 벽이 설 자리에 누가 걸쳐 있으면 비킬 때까지 기다려요
func _blocked(job: Dictionary) -> bool:
	if job["do"] != "plan" or job["k"].w != 0:
		return false
	var e := Vector3i(job["k"].x, job["k"].y, job["k"].z)
	return Carpentry._in_the_way(self, e) or Carpentry.touching(e, player.position, Player.RADIUS + 1.0)


func _finish(job: Dictionary) -> void:
	match job["do"]:
		"wall":
			var b: Dictionary = world.built[job["k"]]
			b["hp"] = minf(Carpentry.max_hp(b), b["hp"] + Carpentry.max_hp(b) * 0.6)
			world.touch(Vector2i(job["k"].x, job["k"].y))
		"roof":
			fresh(world, job["k"])
			world.touch(job["k"])
		"plan":
			var one: Dictionary = world.plots[job["k"]]
			if job["k"].w == 0:
				Carpentry.raise(world, job["here"], job["dir"], one["id"], one["m"])
			else:
				Carpentry.lay(world, Vector2i(job["k"].x, job["k"].y), one["id"], one["rot"], one["m"])
	world.changed.emit()


## 하던 일을 놓아요. 꺼낸 재료는 보관함에 도로 넣어요
func _drop(r: Resident) -> void:
	if r.job.get("paid", false):
		var box: Dictionary = world.facilities.get(r.job["box"], {})
		if box.get("type", "") == "N":
			for item: String in r.job["cost"]:
				box["items"][item] = int(box["items"].get(item, 0)) + r.job["cost"][item]
			world.touch(r.job["box"])
		elif world.loot.has(Vector3i(r.job["box"].x, r.job["box"].y, 0)):
			for item: String in r.job["cost"]:
				Lumber._change(world, r.job["box"], item, r.job["cost"][item])
	r.job = {}


func _beside(r: Resident, c: Vector2i) -> Vector2:
	var best := world.center_of(c)
	var near := INF
	for dir: Vector2i in WorldMap.DIRS:
		if world.walkable(c + dir, 0) and not world.barred(c, dir):
			var d := world.center_of(c + dir).distance_squared_to(r.position)
			if d < near:
				near = d
				best = world.center_of(c + dir)
	return best


## 가는 길을 닫힌 문이 막고 있으면 열고 지나가요
func _walk(r: Resident, delta: float, to: Vector2) -> void:
	r.gate -= delta
	if r.gate <= 0.0:
		r.gate = 0.5
		var here := world.cell_of(r.position)
		var goal := world.cell_of(to)
		if here != goal and world._search(here, goal, 0)[1] != goal:
			var door := world.door_toward(r.position, to)
			if door.x >= 0:
				var at := world.center_of(door)
				if r.position.distance_to(at) < 78.0:
					if world.toggle_door(door):
						r.left_open = [door, 1.6]
						Sfx.play("door", at, -6.0)
				else:
					r.detour = _beside_door(r, door)
			else:
				r.detour = Vector2.INF
		else:
			r.detour = Vector2.INF
	r._go(delta, r.detour if r.detour.is_finite() else to)


func _beside_door(r: Resident, door: Vector2i) -> Vector2:
	var best := world.center_of(door)
	var near := INF
	for dir: Vector2i in WorldMap.DIRS:
		if world.walkable(door + dir, 0):
			var d := world.center_of(door + dir).distance_squared_to(r.position)
			if d < near:
				near = d
				best = world.center_of(door + dir)
	return best


## 열고 지나온 문을 도로 닫아요
func _shut(r: Resident, delta: float) -> void:
	if r.left_open.is_empty():
		return
	var at := world.center_of(r.left_open[0])
	if r.position.distance_to(at) < 50.0:
		r.left_open[1] = 1.0
		return
	r.left_open[1] -= delta
	if r.left_open[1] <= 0.0:
		if world.tile_at(r.left_open[0]) == "o" and player.position.distance_to(at) > 40.0:
			world.toggle_door(r.left_open[0])
			Sfx.play("door", at, -8.0, 0.9)
		r.left_open = []


# ---------------------------------------------------------------- 그림

## 새는 지붕 밑의 웅덩이와 떨어지는 물방울
static func draw(v: IsoView) -> void:
	var w := v.world
	if w.rain < 0.05 or w.snowing() or w.floors.now > 0:
		return
	for c: Vector2i in v.built.under:
		if not leaks(w, c):
			continue
		var h := Region._hash(c.x * 5, c.y * 11)
		var at := v._iso_t(c.x + 0.3 + (h & 7) * 0.05, c.y + 0.3 + (h >> 3 & 7) * 0.05)
		var t := fposmod(Time.get_ticks_msec() / 1000.0 * 0.8 + (h & 63) / 64.0, 1.0)
		_ripple(v, at, 1.0, Color(0.35, 0.5, 0.58, 0.42), true)
		if t < 0.45:
			var z := 60.0 * (1.0 - (t / 0.45) * (t / 0.45))
			v._m.line(at - Vector2(0, z + 5.0), at - Vector2(0, z), Color(0.75, 0.88, 0.95, 0.8), 1.3)
		else:
			var k := (t - 0.45) / 0.55
			_ripple(v, at, k, Color(0.8, 0.92, 0.98, 0.5 * (1.0 - k)), false)


static func _ripple(v: IsoView, at: Vector2, k: float, col: Color, full: bool) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(at + Vector2.from_angle(TAU * i / 12.0) * Vector2(9, 4.5) * k)
	if full:
		v._m.poly(pts, col)
		return
	for i in 12:
		v._m.line(pts[i], pts[(i + 1) % 12], col, 1.0)
