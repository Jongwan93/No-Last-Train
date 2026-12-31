class_name Decor
extends RefCounted
## 집 꾸미기: 벽을 칠하거나 도배하고, 바닥을 갈고, 양탄자를 깔고, 벽에 커튼과 액자를 걸어요.
## 칸마다 world.decor에 적어요: {"wall", "floor", "rug", "h0"~"h3": 그 쪽 벽에 건 것 (WorldMap.DIRS의 번호)}
## 내가 지은 집에도, 이미 서 있는 건물에도 돼요. 벽과 바닥은 서 있는 방 전체를 한 번에 해요 (room).
## 잘 꾸민 방(cozy)에서는 잠이 깊고, 마음이 덜 가라앉고, 주민도 오래 머물러요.

const WALLS := {
	"white": {"name": "흰 회칠", "cost": {"lime": 1}}, "cream": {"name": "살구빛 칠", "cost": {"lime": 1, "dyeyellow": 1}},
	"sky": {"name": "하늘빛 칠", "cost": {"lime": 1, "dyeblue": 1}}, "sage": {"name": "풀빛 칠", "cost": {"lime": 1, "dyegreen": 1}},
	"clay": {"name": "벽돌빛 칠", "cost": {"lime": 1, "dyered": 1}},
	"stripe": {"name": "줄무늬 벽지", "cost": {"wallpaper": 2}}, "flower": {"name": "꽃무늬 벽지", "cost": {"wallpaper": 2}}, "leaf": {"name": "잎무늬 벽지", "cost": {"wallpaper": 2}},
	"panel": {"name": "나무 널벽", "cost": {"plank": 2, "nails": 4}},
}
## floor = 그림, tint = 물들일 색
const FLOORS := {
	"oak": {"name": "원목 마루", "art": "floor_wood", "tint": "c89a68", "cost": {"plank": 2, "nails": 3}},
	"walnut": {"name": "짙은 마루", "art": "floor_wood", "tint": "7a5238", "cost": {"plank": 2, "nails": 3, "dyeblack": 1}},
	"tile": {"name": "타일", "art": "floor_tile", "tint": "e6ebea", "cost": {"tile": 4}},
	"checker": {"name": "바둑판 타일", "art": "floor_checker", "tint": "e8e4dc", "cost": {"tile": 4, "dyeblack": 1}},
	"carpet": {"name": "카펫", "art": "floor_carpet", "tint": "9a5a50", "cost": {"bandage": 3}},
	"vinyl": {"name": "장판", "art": "floor_vinyl", "tint": "e2c890", "cost": {"vinyl": 1}},
}
const RUGS := {
	"red": {"name": "붉은 양탄자", "col": "9a3a34", "rim": "e0b878", "cost": {"bandage": 1}},
	"blue": {"name": "푸른 양탄자", "col": "3c5a80", "rim": "dfe4e6", "cost": {"bandage": 1}},
	"wool": {"name": "털 깔개", "col": "d9cfbe", "rim": "c4b69f", "cost": {"fur": 1}},
}
## 벽에 거는 것. x, z = 벽의 어디에
const HANGS := {
	"curtain": {"name": "커튼", "x": 3.0, "z": 24.0, "cost": {"bandage": 2, "wire": 1}, "desc": "창에 친다. 밤에 불빛이 밖으로 안 샌다"},
	"frame": {"name": "액자", "x": 8.0, "z": 32.0, "cost": {"plank": 1, "nails": 1}, "desc": "벽을 바라보고 건다. 걸 때마다 그림이 다르다"},
	"clock": {"name": "벽시계", "x": 11.0, "z": 38.0, "cost": {"part": 1, "plank": 1}, "desc": "멎지 않는 것이 하나쯤은 있어야 한다"},
	"shelf": {"name": "벽 선반", "x": 5.0, "z": 28.0, "cost": {"plank": 1, "nails": 2}, "desc": "화분과 책 몇 권을 올려 둔다"},
	"sconce": {"name": "벽등", "x": 13.0, "z": 34.0, "cost": {"part": 1, "wire": 1}, "desc": "전기가 들어오면 밤에 저절로 켜진다"},
	"trophy": {"name": "뿔 장식", "x": 8.0, "z": 32.0, "cost": {"pelt": 1, "plank": 1, "nails": 2}, "desc": "사냥한 날을 벽에 걸어 둔다"},
}
const TONE := {"white": "ece8de", "cream": "ecd6ae", "sky": "b8ccd6", "sage": "b4c2a2", "clay": "c08a72", "stripe": "d8cdb8", "flower": "e6d8c8", "leaf": "8fa88e", "panel": "a87c50"}
const WIDE := 80                  # 한 번에 손보는 방의 칸 수
const PER_WALL := 6               # 벽 몇 토막에 재료 한 몫
const PER_FLOOR := 8

static var _all: Array[Dictionary] = []


static func all() -> Array[Dictionary]:
	if _all.is_empty():
		for k: String in WALLS:
			_all.append({"id": "i:wall." + k, "name": WALLS[k]["name"], "cost": WALLS[k]["cost"], "zone": false, "desc": "서 있는 방의 벽을 모두 바꾼다. 방이 넓을수록 많이 든다"})
		for k: String in FLOORS:
			_all.append({"id": "i:floor." + k, "name": FLOORS[k]["name"], "cost": FLOORS[k]["cost"], "zone": false, "desc": "서 있는 방의 바닥을 모두 바꾼다. 방이 넓을수록 많이 든다"})
		for k: String in RUGS:
			_all.append({"id": "i:rug." + k, "name": RUGS[k]["name"], "cost": RUGS[k]["cost"], "zone": false, "desc": "앞 칸에 깐다. 나란히 깔면 한 장으로 이어진다"})
		for k: String in HANGS:
			_all.append({"id": "i:hang." + k, "name": HANGS[k]["name"], "cost": HANGS[k]["cost"], "zone": false, "desc": HANGS[k]["desc"]})
	return _all


static func cut(id: String) -> Array[String]:
	var a := id.substr(2).split(".")
	return [a[0], a[1]]


static func of(w: WorldMap, c: Vector2i) -> Dictionary:
	return w.decor.get(c, {})


# ---------------------------------------------------------------- 방

static var _room_key := []
static var _room: Array[Vector2i] = []

## 이 칸이 든 방의 칸들. 벽과 문에서 멈춰요. 방이 아니면 빈 배열
static func room(w: WorldMap, at: Vector2i) -> Array[Vector2i]:
	var key := [at, w.built_rev, w.floors.now, w.get_instance_id()]
	if key == _room_key:
		return _room
	_room_key = key
	_room = []
	var bid := w.building_at(at)
	if not _in_room(w, at, bid):
		return _room
	var seen := {at: true}
	_room = [at]
	var i := 0
	while i < _room.size() and _room.size() < WIDE:
		var c := _room[i]
		i += 1
		for k in 4:
			var n := c + WorldMap.DIRS[k]
			if not seen.has(n) and not walled(w, c, k) and _in_room(w, n, bid):
				seen[n] = true
				_room.append(n)
	return _room


static func _in_room(w: WorldMap, c: Vector2i, bid: int) -> bool:
	if bid >= 0:
		return w.building_at(c) == bid and not "#wH".contains(w.tile_at(c)) and not (w.tile_at(c) in ["d", "o"] and w.edge_of(c) < 16)
	var s: Dictionary = w.slabs.get(c, {})
	return s.has("floor") or s.has("roof")


## 이 칸의 k쪽이 벽이거나 문인지
static func walled(w: WorldMap, c: Vector2i, k: int) -> bool:
	return w.edge_of(c) & (1 << k) != 0 or w.door_on(c, WorldMap.DIRS[k]).x >= 0 or "#wH".contains(w.tile_at(c + WorldMap.DIRS[k]))


static func _faces(w: WorldMap, cells: Array[Vector2i]) -> int:
	var n := 0
	for c in cells:
		for k in 4:
			n += int(walled(w, c, k))
	return n


## 지금 자리에서 드는 것
static func cost_of(p: Player, item: Dictionary) -> Dictionary:
	var what := cut(item["id"])[0]
	if not what in ["wall", "floor"]:
		return item["cost"]
	var cells := room(p.world, p.world.cell_of(p.position))
	if cells.is_empty():
		return item["cost"]
	var n := maxi(1, ceili(_faces(p.world, cells) / float(PER_WALL)) if what == "wall" else ceili(cells.size() / float(PER_FLOOR)))
	var out := {}
	for one: String in item["cost"]:
		out[one] = int(item["cost"][one]) * (ceili(n / 3.0) if one.begins_with("dye") else n)
	return out


# ---------------------------------------------------------------- 손대기

## 할 수 없는 까닭. 할 수 있으면 ""
static func why_not(p: Player, what: String, kind: String) -> String:
	var w := p.world
	var here := w.cell_of(p.position)
	if p.level > 0 or w.is_settlement(here) or here.y < 0:
		return "여기에서는 꾸밀 수 없다"
	match what:
		"wall", "floor":
			var cells := room(w, here)
			if cells.is_empty():
				return "방 안에 들어가서 해야 한다"
			if cells.all(func(c: Vector2i) -> bool: return of(w, c).get(what, "") == kind):
				return "벌써 그렇게 되어 있다"
		"rug":
			var c := here + p.facing
			if w.barred(here, p.facing) or not _in_room(w, c, w.building_at(c)) or not w.walkable(c, 0):
				return "방 안의 빈 바닥에 깔아야 한다"
		"hang":
			var k := WorldMap.DIRS.find(p.facing)
			if not _in_room(w, here, w.building_at(here)) or not walled(w, here, k) or w.door_on(here, p.facing).x >= 0:
				return "방 안에서 벽을 바라보고 해야 한다"
			var b: Dictionary = w.built.get(Carpentry.key(here, p.facing), {})
			if not b.is_empty():
				if Carpentry.PIECES[b["id"]].has("low") or Carpentry.PIECES[b["id"]].has("mid"):
					return "방 안에서 벽을 바라보고 해야 한다"
				if (b["id"] == "window") != (kind == "curtain"):
					return "커튼은 창에 친다" if kind == "curtain" else "창에는 못 건다"
			elif kind == "curtain" and w.building_at(here + p.facing) == w.building_at(here):
				return "커튼은 바깥쪽 벽에 친다"
	return ""


static func build(p: Player, item: Dictionary) -> void:
	if p.busy_hands():
		return
	var w := p.world
	var what := cut(item["id"])[0]
	var kind := cut(item["id"])[1]
	var here := w.cell_of(p.position)
	var dir := p.facing
	var why := why_not(p, what, kind)
	if why == "":
		# 같은 것을 다시 짚으면 걷어요
		if what == "rug" and of(w, here + dir).get("rug", "") == kind or what == "hang" and hung(w, here, dir).get("id", "") == kind:
			p.begin_chore(1.5, func() -> void:
				if put(w, here + dir if what == "rug" else here, what if what == "rug" else "h%d" % WorldMap.DIRS.find(dir), ""):
					for one: String in item["cost"]:
						if not one in ["nails", "wire"]:
							p.add_item(one, item["cost"][one])
					Sfx.play("step", p.position), "")
			return
		if (what == "hang" or kind == "panel" or kind in ["oak", "walnut"]) and not Bench.has_tool(p, "hammer"):
			why = "망치가 있어야 한다"
	var cost := cost_of(p, item)
	if why == "" and not Masonry.can(p, cost):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(cost)
	if why != "":
		p.message.emit(why)
		return
	var cells: Array[Vector2i] = room(w, here).duplicate() if what in ["wall", "floor"] else ([here] as Array[Vector2i])
	var was := cozy(w, here)
	p.begin_chore((2.0 + cells.size() * 0.22 if what in ["wall", "floor"] else 2.0) * p.perk_f("build_time", 1.0), func() -> void:
		if why_not(p, what, kind) != "" or not Masonry.can(p, cost) or w.cell_of(p.position) != here:
			p.message.emit("자리에서 벗어났다")
			return
		Masonry.pay(p, cost)
		match what:
			"wall", "floor":
				for c in cells:
					put(w, c, what, kind)
			"rug": put(w, here + dir, "rug", kind)
			"hang": put(w, here, "h%d" % WorldMap.DIRS.find(dir), kind + (str(randi() % 4) if kind == "frame" else ""))
		_cozy_at = NOWHERE
		if was < 0.5 and cozy(w, here) >= 0.5:
			p.message.emit("이제 집 같다. 여기서는 잠이 잘 오겠다")
		p.vit.cheer(2.0)
		Sfx.play({"wall": "splash", "floor": "clack", "rug": "step"}.get(what, "hammer"), p.position)
		p.gain_tree_xp("engineer", 4.0), {"wall": "splash", "floor": "squeak"}.get(what, "step"))


## 한 칸에 적어요. "" = 지우기
static func put(w: WorldMap, c: Vector2i, key: String, kind: String) -> bool:
	var d: Dictionary = w.decor.get_or_add(c, {})
	if kind == "":
		d.erase(key)
	else:
		d[key] = kind
	if d.is_empty():
		w.decor.erase(c)
	w.touch(c)
	w.changed.emit()
	return true


## 이 칸의 이쪽 벽에 건 것: {"id", "n"}. 없으면 빈 사전
static func hung(w: WorldMap, c: Vector2i, dir: Vector2i) -> Dictionary:
	var s: String = of(w, c).get("h%d" % WorldMap.DIRS.find(dir), "")
	if s == "":
		return {}
	return {"id": "frame", "n": int(s.right(1))} if s.begins_with("frame") else {"id": s, "n": 0}


# ---------------------------------------------------------------- 아늑함

const NOWHERE := Vector2i(-99999, -99999)
const HOMELY: Array[String] = ["bed", "hotelbed", "table", "dinetable", "roundtable", "sofa", "loungesofa", "bookshelf", "wardrobe", "plant", "tv", "desk", "cabinet", "shelf", "bathtub", "sink"]
static var _cozy_at := NOWHERE
static var _cozy_t := -9.0
static var _cozy := 0.0

## 이 칸이 든 방이 얼마나 아늑한지 0 ~ 1
static func cozy(w: WorldMap, at: Vector2i) -> float:
	var t := Time.get_ticks_msec() / 1000.0
	if at == _cozy_at and t - _cozy_t < 2.0:
		return _cozy
	_cozy_at = at
	_cozy_t = t
	_cozy = 0.0
	var cells := room(w, at)
	if cells.is_empty():
		return 0.0
	var wall := 0
	var floor_ := 0
	var rug := 0
	var kinds := {}
	var lamp := false
	for c in cells:
		var d := of(w, c)
		wall += int(d.has("wall"))
		floor_ += int(d.has("floor"))
		rug += int(d.has("rug"))
		for k in 4:
			if d.has("h%d" % k):
				kinds[String(d["h%d" % k]).trim_suffix("0")] = true
				lamp = lamp or d["h%d" % k] == "sconce" and w.power_at(c)
		if w.furniture.get(c, {}).get("type", "") in HOMELY:
			kinds[w.furniture[c]["type"]] = true
		var f: Dictionary = w.facilities.get(c, {})
		if f.get("type", "") == "D":
			kinds["bed"] = true
		elif f.get("type", "") == "U":
			lamp = lamp or Fixture.lit(w, c, f)
			if Fixture.info(f).has("cozy"):
				kinds[f["kind"]] = true
	var n := float(cells.size())
	_cozy = clampf(0.2 * wall / n + 0.16 * floor_ / n + 0.12 * minf(1.0, rug / 3.0) + 0.075 * kinds.size() + (0.12 if lamp else 0.0) - (0.7 if w.rain > 0.1 else 0.3) * Upkeep.damp(w, cells), 0.0, 1.0)
	return _cozy


# ---------------------------------------------------------------- 불빛

## 벽등들: Fixture.lights와 같은 모양 [자리, 높이, 색, 밝기, 크기]
static func lights(w: WorldMap, at: Vector2, home: int) -> Array[Array]:
	var out: Array[Array] = []
	for c: Vector2i in w.decor:
		var pos := w.center_of(c)
		if pos.distance_squared_to(at) > 1100.0 * 1100.0:
			continue
		for k in 4:
			if w.decor[c].get("h%d" % k, "") == "sconce" and w.power_at(c) and Fixture.shows(w, c, home):
				out.append([pos + Vector2(WorldMap.DIRS[k]) * 18.0, 40.0, Color("ffd9a0"), w.darkness * 0.85, 1.5])
	return out


# ---------------------------------------------------------------- 그리기

## 이 칸의 벽에 바른 것. 없으면 빈 배열
static func skin(w: WorldMap, c: Vector2i) -> Array:
	if w.decor.is_empty():
		return []
	var k: String = of(w, c).get("wall", "")
	var name := "own_skin_" + k
	return Art.at(name) if k != "" and Art.has(name) else []


## 벽 앞면에 건 것. k = 0 북쪽 벽, 2 서쪽 벽
static func draw_hung(v: IsoView, c: Vector2i, k: int, foot: Vector2, slope: float, tint: Color) -> void:
	var one := hung(v.world, c, WorldMap.DIRS[k])
	if one.is_empty():
		return
	var id: String = one["id"]
	var name := "own_hang_" + id + (str(one["n"]) if id == "frame" else "")
	if not Art.has(name):
		return
	var h: Dictionary = HANGS[id]
	if id == "sconce" and v.world.power_at(c) and v.world.darkness > 0.05:
		v._m.circle(foot + Vector2(16, 16 * slope - 44.0), 11.0, Color(1.0, 0.8, 0.45, 0.16))
	v._m.face(Art.at(name), foot, slope, h["x"], h["z"], tint)
	if id == "clock":
		var at := foot + Vector2(16, 16 * slope - 44.0)
		var hour := fmod(6.0 + v.world.now / 300.0, 12.0)
		for e: Array in [[hour * TAU / 12.0, 2.2, 0.9], [fmod(hour, 1.0) * TAU, 3.3, 0.7]]:
			var d := Vector2(sin(e[0]), -cos(e[0])) * float(e[1])
			v._m.line(at, at + Vector2(d.x, d.y + d.x * slope), Color(0.12, 0.1, 0.1, tint.a), e[2])


static func draw_rug(v: IsoView, c: Vector2i) -> void:
	var id: String = of(v.world, c).get("rug", "")
	if id == "":
		return
	var r: Dictionary = RUGS[id]
	var lo := Vector2(0.0, 0.0)
	var hi := Vector2(1.0, 1.0)
	var same := func(d: Vector2i) -> bool: return of(v.world, c + d).get("rug", "") == id
	if not same.call(Vector2i.LEFT): lo.x = 0.07
	if not same.call(Vector2i.UP): lo.y = 0.07
	if not same.call(Vector2i.RIGHT): hi.x = 0.93
	if not same.call(Vector2i.DOWN): hi.y = 0.93
	var q := func(x: float, y: float) -> Vector2: return v._iso_t(c.x + x, c.y + y)
	v._m.poly(PackedVector2Array([q.call(lo.x, lo.y), q.call(hi.x, lo.y), q.call(hi.x, hi.y), q.call(lo.x, hi.y)]), Color(String(r["col"])))
	var name := "own_rug_" + id
	if Art.has(name):
		v._m.quad(Art.at(name), PackedVector2Array([q.call(lo.x, lo.y), q.call(hi.x, lo.y), q.call(hi.x, hi.y), q.call(lo.x, hi.y)]),
			PackedVector2Array([lo * 48.0, Vector2(hi.x, lo.y) * 48.0, hi * 48.0, Vector2(lo.x, hi.y) * 48.0]), Color.WHITE)
	var rim := Color(String(r["rim"]))
	for e: Array in [[Vector2i.UP, 0.0, lo.y, 1.0, lo.y, 1.0], [Vector2i.DOWN, 0.0, hi.y, 1.0, hi.y, -1.0]]:
		if not same.call(e[0]):
			for j: Array in [[0.05, 1.6], [0.12, 0.8]]:
				v._m.line(q.call(lo.x, e[2] + e[5] * j[0]), q.call(hi.x, e[2] + e[5] * j[0]), rim, j[1])
	for e: Array in [[Vector2i.LEFT, lo.x, 1.0], [Vector2i.RIGHT, hi.x, -1.0]]:
		if not same.call(e[0]):
			for j: Array in [[0.05, 1.6], [0.12, 0.8]]:
				v._m.line(q.call(e[1] + e[2] * j[0], lo.y), q.call(e[1] + e[2] * j[0], hi.y), rim, j[1])


static func draw_ghost(v: IsoView, item: Dictionary) -> bool:
	if not String(item["id"]).begins_with("i:"):
		return false
	var p := v.player
	var w := v.world
	var a := cut(item["id"])
	var here := w.cell_of(p.position)
	var ok := why_not(p, a[0], a[1]) == "" and Masonry.can(p, cost_of(p, item))
	var col := Color("dff2df") if ok else Color(1.0, 0.45, 0.4)
	if a[0] == "hang":
		var e := Carpentry.key(here, p.facing)
		var x := Carpentry._p(v, e, 0.2, 0.0)
		var y := Carpentry._p(v, e, 0.8, 0.0)
		v._m.poly(PackedVector2Array([x - Vector2(0, 58), y - Vector2(0, 58), y - Vector2(0, 26), x - Vector2(0, 26)]), Color(col, 0.28))
		return true
	for c: Vector2i in ([here + p.facing] if a[0] == "rug" else room(w, here)):
		v._m.poly(PackedVector2Array([v._iso_t(c.x, c.y), v._iso_t(c.x + 1, c.y), v._iso_t(c.x + 1, c.y + 1), v._iso_t(c.x, c.y + 1)]), Color(col, 0.13))
	return true
