class_name Loft
extends RefCounted
## 2층: 내 지붕 위에 벽을 한 겹 더 세우고 지붕을 또 덮어요. 지붕널이 위층의 바닥이 돼요.
## 벽은 world.lofts에 carpentry.gd의 world.built와 같은 모양으로(열린 문은 "open"), 위층 지붕은 world.slabs[칸]["roof2"]에, 가구는 ["put"]에 적어요.
## 위층은 player.level == 1이에요. 난간(rail)을 두르면 발코니가 되고, 두르지 않은 끝에서는 떨어져요.
## 아래층이 뚫리면 좀비가 계단을 걸어 올라와서 위층 문을 두드려요.

const NONE := Vector3i(-1, -1, -1)
const IDS := ["wall", "window", "door", "roof"]
const CLIMB := 1.9                 # 좀비가 내 계단을 오르는 시간
const PUTS := {
	"bed": {"name": "위층 침대", "art": "f_bed", "cost": {"plank": 5, "bandage": 1}, "desc": "위층에서 누워 잔다. 계단 문을 닫으면 한결 마음이 놓인다"},
	"chest": {"name": "위층 보관함", "art": "h_chest", "cost": {"plank": 6, "nails": 8}, "desc": "위층에 두는 보관함"},
	"table": {"name": "위층 탁자", "art": "f_table", "cost": {"plank": 3}, "desc": "창가에 놓기 좋다"},
	"shelf": {"name": "위층 책장", "art": "f_bookshelf", "cost": {"plank": 4}, "desc": "벽을 채운다"},
	"candles": {"name": "위층 촛불", "art": "h_candles", "cost": {"candle": 2}, "desc": "밤에 위층 창이 노랗게 빛난다"},
}
const SKY := Vector2i(0, -400000)  # 위층 보관함이 world.facilities에 잠깐 얹히는 자리


static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: String in Carpentry.MATS:
		for id: String in IDS:
			var one := Carpentry.entry(id, m).duplicate()
			one["id"] = "l:" + String(one["id"]).substr(2)
			out.append(one)
	var rail := Carpentry.entry("rail", "wood").duplicate()
	rail.merge({"id": "l:rail", "name": "발코니 난간", "desc": "지붕 끝에 두르면 떨어지지 않는다. 너머로 쏠 수 있다"}, true)
	out.append(rail)
	for k: String in PUTS:
		out.append({"id": "l:put." + k, "name": PUTS[k]["name"], "cost": PUTS[k]["cost"], "zone": false, "desc": PUTS[k]["desc"]})
	return out


## 내가 덮은 지붕 위의 칸인지
static func mine(w: WorldMap, c: Vector2i) -> bool:
	return not w.slabs.is_empty() and w.slabs.get(c, {}).has("roof")


static func covered(w: WorldMap, c: Vector2i) -> bool:
	return not w.slabs.is_empty() and w.slabs.get(c, {}).has("roof2")


## 이 사람이 내 지붕 위(위층)에 있는지
static func up(p: Player) -> bool:
	return p.level == 1 and p.vehicle == null and mine(p.world, p.world.cell_of(p.position))


# ---------------------------------------------------------------- 막힘

static func shut_piece(b: Dictionary) -> bool:
	return not b.is_empty() and not b.get("open", false)


static func barred(w: WorldMap, c: Vector2i, dir: Vector2i) -> bool:
	return not w.lofts.is_empty() and shut_piece(w.lofts.get(Carpentry.key(c, dir), {}))


## 이 칸의 막힌 네 쪽 (world.gd의 길찾기. edge_of와 같은 자리)
static func bits(w: WorldMap, c: Vector2i) -> int:
	if w.lofts.is_empty():
		return 0
	var out := 0
	for k in 4:
		if barred(w, c, WorldMap.DIRS[k]):
			out |= 1 << k
	return out


## 몸이 위층 벽에 걸치지 않는지
static func clear(w: WorldMap, pos: Vector2, r: float) -> bool:
	if w.lofts.is_empty():
		return true
	var lo := w.cell_of(pos - Vector2(r, r))
	var hi := w.cell_of(pos + Vector2(r, r))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			if x < hi.x and barred(w, c, Vector2i.RIGHT) or y < hi.y and barred(w, c, Vector2i.DOWN):
				return false
	return true


## a에서 b로 곧게 갈 때 위층 벽에 막히는 자리의 몫 0~1. 안 막히면 1. see = 창과 난간은 지나가요 (총알)
static func stop(w: WorldMap, a: Vector2, b: Vector2, see: bool) -> float:
	if w.lofts.is_empty():
		return 1.0
	var steps := maxi(1, ceili(a.distance_to(b) / 8.0))
	var last := w.cell_of(a)
	for i in range(1, steps + 1):
		var c := w.cell_of(a.lerp(b, float(i) / steps))
		if c == last:
			continue
		if not mine(w, last) and not mine(w, c):
			last = c
			if a.distance_to(b) * i / steps > 700.0:
				break
			continue
		var ways: Array = [[Vector2i(c.x - last.x, 0), Vector2i(0, c.y - last.y)], [Vector2i(0, c.y - last.y), Vector2i(c.x - last.x, 0)]] if c.x != last.x and c.y != last.y else [[c - last]]
		var free := false
		for way: Array in ways:
			var at := last
			var ok := true
			for d: Vector2i in way:
				var e: Dictionary = w.lofts.get(Carpentry.key(at, d.sign()), {})
				ok = ok and (not shut_piece(e) or see and Carpentry.PIECES[e["id"]].has("see"))
				at += d
			free = free or ok
		if not free:
			return float(i - 1) / steps
		last = c
	return 1.0


# ---------------------------------------------------------------- 짓기

static func cut(id: String) -> Array[String]:
	var a := id.substr(2).split(".")
	return [a[0], a[1] if a.size() > 1 else "wood"]


## 위층 지붕을 여기까지 이으면 벽이 받쳐 주는지
static func _held(w: WorldMap, cell: Vector2i) -> bool:
	var ring: Array[Vector2i] = [cell]
	var seen := {cell: true}
	for step in Carpentry.SPAN:
		var next: Array[Vector2i] = []
		for c in ring:
			for dir in WorldMap.DIRS:
				var b: Dictionary = w.lofts.get(Carpentry.key(c, dir), {})
				if not b.is_empty() and not Carpentry.PIECES[b["id"]].has("low"):
					return true
			for dir in WorldMap.DIRS:
				if not seen.has(c + dir) and covered(w, c + dir):
					seen[c + dir] = true
					next.append(c + dir)
		ring = next
	return false


static func why_not(p: Player, id: String) -> String:
	var w := p.world
	var here := w.cell_of(p.position)
	var front := here + p.facing
	var e := Carpentry.key(here, p.facing)
	if not up(p):
		return "내가 덮은 지붕 위에서만 지을 수 있다"
	var kind := cut(id)[0]
	if Carpentry.PIECES.has(kind):
		if w.lofts.has(e):
			return "이미 막혀 있다"
		if w.slabs[here].has("stair") or w.slabs.get(front, {}).has("stair") and kind != "door" and p.facing == -WorldMap.DIRS[int(w.slabs[front]["stair"])]:
			return "계단을 막게 된다"
		if w.roof_of(front) > 1:
			return "여기에는 지을 수 없다"
		for z: Node2D in p.get_tree().get_nodes_in_group("zombies"):
			if z.level == 1 and Carpentry.touching(e, z.position, 13.0):
				return "누가 서 있어서 지을 수 없다"
		return ""
	if barred(w, here, p.facing) or not mine(w, front):
		return "바닥이 없는 데다"
	if kind == "roof":
		if covered(w, front):
			return "이미 지붕이 덮여 있다"
		return "" if _held(w, front) else "받쳐 줄 벽이 너무 멀다"
	return "이미 무언가 놓여 있다" if w.slabs[front].has("put") or w.slabs[front].has("stair") else ""


static func build(p: Player, item: Dictionary) -> void:
	var id: String = item["id"]
	var kind := cut(id)[0]
	var m := cut(id)[1]
	var w := p.world
	if p.busy_hands():
		return
	var here := w.cell_of(p.position)
	var dir := p.facing
	var front := here + dir
	var e := Carpentry.key(here, dir)
	if w.lofts.has(e) and w.lofts[e]["id"] == kind and up(p):
		_mend(p, e)
		return
	if up(p) and not barred(w, here, dir) and (kind == "roof" and covered(w, front) or kind == "put" and w.slabs.get(front, {}).get("put", {}).get("id", "") == m):
		_pry(p, front, "roof2" if kind == "roof" else "put")
		return
	var tool := "trowel" if kind != "put" and m in ["brick", "con"] else "hammer"
	var why := why_not(p, id)
	if why == "" and not Bench.has_tool(p, tool):
		why = "망치가 있어야 한다" if tool == "hammer" else "흙손이 있어야 한다"
	if why == "" and not Masonry.can(p, item["cost"]):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"])
	if why != "":
		p.message.emit(why)
		return
	var secs: float = 5.0 if kind == "put" else Carpentry.SECS[kind] * Carpentry.MATS[m]["secs"] * 1.2
	p.begin_chore(secs * p.perk_f("build_time", 1.0), func() -> void:
		if p.facing != dir or w.cell_of(p.position) != here or why_not(p, id) != "" or not Masonry.can(p, item["cost"]):
			p.message.emit("자리에서 벗어났다")
			return
		Masonry.pay(p, item["cost"])
		match kind:
			"put": place(w, front, m, Movers.rot(p))
			"roof": cover(w, front, m)
			_: raise(w, e, kind, m)
		Carpentry._step_back(p, e) if Carpentry.PIECES.has(kind) else null
		Carpentry._noise(p, m if kind != "put" else "wood"), "squeak" if tool == "trowel" else "hammer")


static func raise(w: WorldMap, e: Vector3i, id: String, m := "wood") -> void:
	var b := {"id": id, "hp": float(Carpentry.PIECES[id]["hp"]) * float(Carpentry.MATS[m]["hp"]), "plate": 0.0}
	if m != "wood":
		b["m"] = m
	w.lofts[e] = b
	changed(w, e)


static func cover(w: WorldMap, c: Vector2i, m := "wood") -> void:
	w.slabs[c]["roof2"] = true if m == "wood" else m
	changed(w, Vector3i(c.x, c.y, 0))


static func place(w: WorldMap, c: Vector2i, k: String, rot: int) -> void:
	w.slabs[c]["put"] = {"id": k, "rot": rot, "items": {}, "on": k == "candles"}
	hold(w, c)
	changed(w, Vector3i(c.x, c.y, 0))


## 가구가 놓인 칸은 못 지나가요. 보관함은 살림이 찾을 수 있게 얹어 둬요 (구역이 올라올 때도 불러요)
static func hold(w: WorldMap, c: Vector2i) -> void:
	var put: Dictionary = w.slabs[c].get("put", {})
	if put.is_empty():
		return
	w._tops_block[c] = true
	if put["id"] == "chest":
		w.facilities[c + SKY] = {"type": "N", "items": put["items"], "wear": put.get_or_add("wear", {})}


static func loosen(w: WorldMap, c: Vector2i) -> void:
	if w.slabs.get(c, {}).has("put"):
		w._tops_block.erase(c)
		w.facilities.erase(c + SKY)


static func changed(w: WorldMap, e: Vector3i) -> void:
	w.built_rev += 1
	w._forget_paths()
	for c in Carpentry.sides(e):
		w.touch(c)
	w.changed.emit()


static func _mend(p: Player, e: Vector3i) -> void:
	var b: Dictionary = p.world.lofts[e]
	if b["hp"] >= Carpentry.max_hp(b) - 0.5:
		p.message.emit("%s은(는) 멀쩡하다" % name_of(b))
		return
	var cost: Dictionary = Carpentry.MATS[Carpentry.mat_of(b)]["mend"]
	if not Masonry.can(p, cost):
		p.message.emit("손보려면 %s이(가) 있어야 한다" % p.cost_text(cost))
		return
	p.begin_chore(3.0, func() -> void:
		if p.world.lofts.get(e, {}) != b or not Masonry.can(p, cost):
			return
		Masonry.pay(p, cost)
		b["hp"] = minf(Carpentry.max_hp(b), b["hp"] + Carpentry.max_hp(b) * 0.6)
		changed(p.world, e)
		Carpentry._noise(p, Carpentry.mat_of(b)), "hammer")


static func _pry(p: Player, c: Vector2i, what: String) -> void:
	if what == "put" and not p.world.slabs[c]["put"]["items"].is_empty():
		p.message.emit("안에 든 것부터 꺼내야 한다")
		return
	p.begin_chore(2.5, func() -> void:
		var s: Dictionary = p.world.slabs.get(c, {})
		if not s.has(what):
			return
		if what == "put":
			for item: String in PUTS[s["put"]["id"]]["cost"]:
				p.add_item(item, maxi(1, int(PUTS[s["put"]["id"]]["cost"][item]) / 2))
			loosen(p.world, c)
		else:
			p.add_item({"brick": "rooftile", "con": "rebar"}.get(s["roof2"] if s["roof2"] is String else "wood", "plank"), 1)
		s.erase(what)
		changed(p.world, Vector3i(c.x, c.y, 0))
		Carpentry._noise(p), "creak")


static func name_of(b: Dictionary) -> String:
	return "발코니 난간" if b["id"] == "rail" else Carpentry.entry(b["id"], Carpentry.mat_of(b))["name"]


# ---------------------------------------------------------------- 무너짐

static func pull(w: WorldMap, e: Vector3i) -> void:
	if not w.lofts.erase(e):
		return
	changed(w, e)
	_sag(w)


## 받쳐 주는 벽이 없는 위층 지붕은 내려앉아요
static func _sag(w: WorldMap) -> void:
	for c: Vector2i in w.slabs:
		if w.slabs[c].has("roof2") and not _held(w, c):
			w.slabs[c].erase("roof2")
			w.touch(c)
			w.get_tree().call_group("fx_view", "burst", w.center_of(c), 1.0, Carpentry.WOOD, 5)


## 발밑의 지붕이 없어진 칸들: 그 위에 세운 것도 같이 무너져요 (carpentry.gd)
static func fall(w: WorldMap, cells: Array) -> void:
	var any := false
	for c: Vector2i in cells:
		if w.slabs.has(c):
			loosen(w, c)
			any = w.slabs[c].erase("put") or any
			any = w.slabs[c].erase("roof2") or any
		for dir: Vector2i in WorldMap.DIRS:
			var e := Carpentry.key(c, dir)
			if w.lofts.has(e) and not mine(w, c) and not mine(w, c + dir):
				w.lofts.erase(e)
				any = true
	if any:
		_sag(w)
		w.built_rev += 1


## 위에 무언가 세워 둔 칸인지
static func loaded(w: WorldMap, c: Vector2i) -> bool:
	return w.slabs.get(c, {}).has("roof2") or w.slabs.get(c, {}).has("put") or WorldMap.DIRS.any(func(d: Vector2i) -> bool: return w.lofts.has(Carpentry.key(c, d)))


static func hit(w: WorldMap, e: Vector3i, amount: float) -> void:
	var b: Dictionary = w.lofts.get(e, {})
	if b.is_empty():
		return
	w.jolted.emit(e + Vector3i(0, 0, 8), clampf(0.5 + amount / 30.0, 0.5, 2.0))
	b["hp"] -= amount
	w.touch(Vector2i(e.x, e.y))
	if b["hp"] <= 0.0:
		w.get_tree().call_group("fx_view", "burst", Carpentry.middle(e), 1.3, Carpentry.MATS[Carpentry.mat_of(b)]["col"], 12)
		Sfx.play("break", Carpentry.middle(e))
		pull(w, e)


# ---------------------------------------------------------------- 손으로 하는 일

static func _faced(p: Player) -> Vector3i:
	var e := Carpentry.key(p.world.cell_of(p.position), p.facing)
	return e if up(p) and p.world.lofts.has(e) else NONE


## 바라보는(없으면 곁의) 가구의 칸
static func _put_near(p: Player) -> Vector2i:
	var here := p.world.cell_of(p.position)
	for dir: Vector2i in [p.facing, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if p.world.slabs.get(here + dir, {}).has("put") and not barred(p.world, here, dir):
			return here + dir
	return Vector2i(-1, -1)


static func hint(p: Player) -> String:
	if not up(p):
		return ""
	var e := _faced(p)
	if e != NONE:
		var door: bool = p.world.lofts[e]["id"] == "door"
		return ("E: 문 닫기   " if p.world.lofts[e].get("open", false) else "E: 문 열기   ") + "X: %s 뜯기" % name_of(p.world.lofts[e]) if door else "X: %s 뜯기" % name_of(p.world.lofts[e])
	var c := _put_near(p)
	if c.x < 0:
		return ""
	return {"bed": "E: 눕기", "chest": "E: 열기", "candles": "E: 촛불"}.get(p.world.slabs[c]["put"]["id"], "")


static func use(m: Node, p: Player) -> bool:
	if not up(p):
		return false
	var w := p.world
	var e := _faced(p)
	if e != NONE and w.lofts[e]["id"] == "door":
		var b: Dictionary = w.lofts[e]
		if b.get("open", false) and Carpentry.touching(e, p.position, Player.RADIUS + 1.0):
			p.message.emit("문간에서 비켜서야 한다")
			return true
		b["open"] = not b.get("open", false)
		Sfx.play("door", p.position, -4.0)
		w.make_noise(p.position, 60.0)
		changed(w, e)
		return true
	var c := _put_near(p)
	if c.x < 0:
		return false
	var put: Dictionary = w.slabs[c]["put"]
	match put["id"]:
		"bed":
			var why: String = m.sleep.lie_down(c)
			if why != "":
				p.message.emit(why)
		"candles":
			put["on"] = not put["on"]
			Sfx.play("tick", p.position)
			w.touch(c)
		_:
			return false
	return true


## X: 바라보는 위층 벽을 뜯어요
static func tear(p: Player) -> bool:
	var e := _faced(p)
	if e == NONE:
		return false
	if p.busy_hands():
		return true
	p.begin_chore(3.0 * Carpentry.MATS[Carpentry.mat_of(p.world.lofts[e])]["secs"], func() -> void:
		if not p.world.lofts.has(e):
			return
		Carpentry._salvage(p, p.world.lofts[e])
		pull(p.world, e)
		Carpentry._noise(p), "creak")
	return true


# ---------------------------------------------------------------- 좀비

## 사람과 다른 층에 있는 좀비가 갈 자리: 내 계단의 앞(아래층)이나 계단 구멍(위층). 없으면 Vector2.INF
static func way_to(w: WorldMap, z: Zombie, p: Player) -> Vector2:
	if w.slabs.is_empty() or z.level == p.level or z.level > 1 or p.level > 1 or w.floors.now > 0 or z.level < 0:
		return Vector2.INF
	var top := w.cell_of(p.position if p.level == 1 else z.position)
	if not mine(w, top):
		return Vector2.INF
	var best := Vector2.INF
	var near := INF
	for c: Vector2i in _house(w, top):
		if not w.slabs[c].has("stair"):
			continue
		var dir: Vector2i = WorldMap.DIRS[int(w.slabs[c]["stair"])]
		var at := w.center_of(c - dir if z.level == 0 else c)
		if z.level == 0 and not w.walkable(c - dir, 0):
			continue
		var d := at.distance_squared_to(z.position)
		if d < near:
			near = d
			best = at
	return best


## 위층 바깥의 이 칸에 선 사람을 가리는 위층 방들
static func hiding(w: WorldMap, at: Vector2i) -> Dictionary:
	var out := {}
	for j in range(1, 4):
		for off: Vector2i in [Vector2i(j, j), Vector2i(j, j - 1), Vector2i(j - 1, j)]:
			if covered(w, at + off) and not out.has(at + off):
				out.merge(_house(w, at + off, true))
	return out


## 이어진 내 지붕의 칸들. room = 위층 지붕까지 덮은 데만
static func _house(w: WorldMap, at: Vector2i, room := false) -> Dictionary:
	var out := {at: true}
	var queue: Array[Vector2i] = [at]
	while not queue.is_empty() and out.size() < 400:
		var c: Vector2i = queue.pop_back()
		for dir in WorldMap.DIRS:
			if not out.has(c + dir) and (covered(w, c + dir) if room else mine(w, c + dir)):
				out[c + dir] = true
				queue.append(c + dir)
	return out


## 계단을 오르내리기 시작해요 (zombie.gd의 over를 빌려 써요)
static func climb(z: Zombie) -> void:
	var w := z.world
	var here := w.cell_of(z.position)
	for dir: Vector2i in WorldMap.DIRS + [Vector2i.ZERO]:
		var c := here + dir
		var s: Dictionary = w.slabs.get(c, {})
		if not s.has("stair"):
			continue
		var way: Vector2i = WorldMap.DIRS[int(s["stair"])]
		if z.level == 0 and here == c - way or z.level == 1 and here == c:
			var on := c + way if w.walkable(c + way, 1) and not barred(w, c, way) else c
			z.over = {"loft": 1 - z.level, "t": 0.0, "need": CLIMB, "from": z.position, "to": w.center_of(on if z.level == 0 else c - way), "tried": true, "e": NONE}
			z._face(z.over["to"] - z.position)
			return


static func cross(z: Zombie, delta: float) -> void:
	var o := z.over
	o["t"] += delta
	z.moving = true
	z.anim_phase += delta * 4.0
	var k := clampf(o["t"] / o["need"], 0.0, 1.0)
	z.position = (o["from"] as Vector2).lerp(o["to"], k)
	z.lift = lerpf(z.world.lift_of(z.level), z.world.lift_of(o["loft"]), k)
	if k >= 1.0:
		z.level = o["loft"]
		z.lift = z.world.lift_of(z.level)
		z.over = {}
		z._repath = 0.0
		z._blocked = false
		Sfx.play("land", z.position, -7.0, 0.8)


## 길이 막힌 위층의 좀비가 두드릴 벽: 바로 곁에서 사람 쪽에 있는 것 (문이 먼저)
static func to_bash(z: Zombie, p: Player) -> Vector3i:
	var w := z.world
	var here := w.cell_of(z.position)
	var best := NONE
	var score := INF
	for dir: Vector2i in WorldMap.DIRS:
		var e := Carpentry.key(here, dir)
		if barred(w, here, dir):
			var s := Carpentry.middle(e).distance_to(p.position) - (60.0 if w.lofts[e]["id"] == "door" else 0.0)
			if s < score:
				score = s
				best = e
	return best


# ---------------------------------------------------------------- 저장

static func write(w: WorldMap, s: Sector) -> Array:
	var out := []
	for e: Vector3i in w.lofts:
		if s.has(Vector2i(e.x, e.y)):
			out.append([e.x, e.y, e.z, w.lofts[e]])
	return out


static func read(a: Array) -> Dictionary:
	var out := {}
	for one: Array in a:
		var b: Dictionary = one[3].duplicate()
		b["hp"] = float(b["hp"])
		out[Vector3i(int(one[0]), int(one[1]), int(one[2]))] = b
	return out


# ---------------------------------------------------------------- 불빛과 그림

static func lights(w: WorldMap, at: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	for c: Vector2i in w.slabs:
		var put: Dictionary = w.slabs[c].get("put", {})
		if put.get("id", "") == "candles" and put["on"] and w.center_of(c).distance_squared_to(at) < 1.2e6:
			out.append([w.center_of(c), 30.0 + Carpentry.HIGH, Color("ffc980"), w.darkness * 0.8 * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.007 + c.x)), 1.4])
	return out


## 대각선 d에 선 위층 벽들. 아래층 벽을 그린 뒤에 불려요
static func draw_row(v: IsoView, look: Carpentry.Look, d: int) -> void:
	for e: Vector3i in look.high.get(d, []):
		var c := Vector2i(e.x, e.y)
		var a: Vector2i = c + WorldMap.DIRS[e.z]
		if look.under.has(c) or look.under.has(a) or not v.world.lofts.has(e):
			continue
		var at := v._iso_t(c.x + 0.5, c.y + 0.5)
		if at.x < v._view.position.x - 80.0 or at.x > v._view.end.x + 80.0 or at.y < v._view.position.y - 60.0 or at.y > v._view.end.y + 180.0:
			continue
		var tall := not look.up.has(a)
		var me := look._me
		if tall and v.player.level == 1:
			for j in 3:
				if me == a - Vector2i(j, j) or j > 0 and (me == a - Vector2i(j - 1, j) or me == a - Vector2i(j, j - 1)):
					tall = false
		var from := v._m.cols.size()
		var first := v._m.pts.size()
		var inside: bool = look.up.has(c) or covered(v.world, c) and not covered(v.world, a)
		Carpentry.draw_piece(v, e, v.world.lofts[e], tall, inside, 0.35 if look.faint.has(c) or look.faint.has(a) or look.veil.has(a) else 1.0)
		if v.tremor.live.has(e + Vector3i(0, 0, 8)):
			v.tremor.sway(v._m, first, at.y, v.tremor.at(e + Vector3i(0, 0, 8)))
		v._m.shift(first, Vector2(0, -Carpentry.HIGH))
		if not v._see_all() and not v.sight.cell_seen(c) and not v.sight.cell_seen(a) and not v._floodlit(c):
			v._dim_from(from, 1.0 - 0.7 * v._dusk())


## 아래층 지붕(위층 바닥) 위에 놓인 것과 위층 지붕 (carpentry.gd의 draw_cell)
static func draw_cell(v: IsoView, look: Carpentry.Look, c: Vector2i, s: Dictionary) -> void:
	var alpha := 0.35 if look.faint.has(c) or look.veil.has(c) else 1.0
	if s.has("put") and (not s.has("roof2") or look.up.has(c) or alpha < 1.0):
		var put: Dictionary = s["put"]
		var name: String = PUTS[put["id"]]["art"]
		var turn := "%s/%d" % [name, int(put["rot"])]
		var at := v._iso_t(c.x + 0.5, c.y + 0.5) - Vector2(0, Carpentry.HIGH)
		v._prop_art(turn if Art.has(turn) else name + "/0", at, Color(1, 1, 1, alpha))
		if put["id"] == "candles" and put["on"]:
			v._m.circle(at - Vector2(0, 14), 9.0, Color(1.0, 0.75, 0.35, 0.22 * alpha))
	if not s.has("roof2") or look.up.has(c):
		return
	var lift := Vector2(0, -2.0 * Carpentry.HIGH)
	var pts := PackedVector2Array([v._iso_t(c.x, c.y) + lift, v._iso_t(c.x + 1, c.y) + lift, v._iso_t(c.x + 1, c.y + 1) + lift, v._iso_t(c.x, c.y + 1) + lift])
	var mat: String = s["roof2"] if s["roof2"] is String else "wood"
	var lip := Color((Carpentry.MATS[mat]["col"] as Color).darkened(0.3), alpha)
	var slate := ("own_roof_%d" if mat == "wood" else "own_%s_roof_%%d" % mat) % (Region._hash(c.x, c.y) % 3)
	if Art.ready() and Art.has(slate):
		Carpentry._lay_art(v._m, slate, pts, Color(Color.WHITE.lerp(Color("eef3f8"), v.world.drift * 0.8), alpha))
		if v.world.drift > 0.1:
			v._m.poly(pts, Color(0.93, 0.96, 1.0, minf(0.85, v.world.drift) * alpha))
	else:
		v._m.poly(pts, lip.lightened(0.2))
	if not covered(v.world, c + Vector2i.DOWN):
		v._m.poly(PackedVector2Array([pts[3], pts[2], pts[2] + Vector2(0, 5), pts[3] + Vector2(0, 5)]), lip)
	if not covered(v.world, c + Vector2i.RIGHT):
		v._m.poly(PackedVector2Array([pts[2], pts[1], pts[1] + Vector2(0, 5), pts[2] + Vector2(0, 5)]), Color(lip.darkened(0.25), alpha))


static func draw_ghost(v: IsoView, item: Dictionary) -> bool:
	var id: String = item["id"]
	if not id.begins_with("l:") or not up(v.player):
		return false
	var p := v.player
	var here := v.world.cell_of(p.position)
	var front := here + p.facing
	var e := Carpentry.key(here, p.facing)
	var kind := cut(id)[0]
	var ok := Masonry.can(p, item["cost"]) and why_not(p, id) == ""
	var col := Color("dff2df") if ok else Color(1.0, 0.45, 0.4)
	var first := v._m.pts.size()
	if Carpentry.PIECES.has(kind):
		var m := cut(id)[1]
		Carpentry.draw_piece(v, e, {"id": kind, "hp": Carpentry.PIECES[kind]["hp"] * Carpentry.MATS[m]["hp"], "plate": 0.0, "m": m}, true, false, 0.45, col)
	else:
		var top := Vector2(0, -Carpentry.HIGH if kind == "roof" else 0.0)
		var pts := PackedVector2Array([v._iso_t(front.x, front.y) + top, v._iso_t(front.x + 1, front.y) + top, v._iso_t(front.x + 1, front.y + 1) + top, v._iso_t(front.x, front.y + 1) + top])
		v._m.poly(pts, Color(col, 0.16))
		for i in 4:
			v._m.line(pts[i], pts[(i + 1) % 4], Color(col, 0.6), 2.0)
	v._m.shift(first, Vector2(0, -Carpentry.HIGH))
	return true
