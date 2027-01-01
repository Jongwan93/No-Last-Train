class_name Signage
extends RefCounted
## 상가 건물의 간판. 층마다 줄 맞춰 다는 대신, 가게마다 크기와 높이와 모양이 다른 간판이 벽을 다투어 덮어요.
## 벽 하나에 무엇을 어디에 다는지 한 번 정해 두고(_walls), iso_view.gd의 _block_art가 칸마다 제 몫을 잘라 그려요.
## 그림은 own.png의 shop_* (tools/art/shops.py)

const STREET: Array[String] = ["convenience", "cafe", "restaurant", "shop", "clinic", "misc", "restaurant", "shop", "misc", "bar"]
const TOP := 7                          # 이보다 높은 층에는 간판이 드물어요
const SCREENS := 16                     # 번화가의 큰 화면이 몇 가지인지

static var _walls := {}                 # [건물, 면] → 칸마다 [[그림, 칸 안의 x, 높이, u0, u1, 빛나는지, 옆으로 튀어나왔는지]]
static var _all := {}                   # 업종 → 모양 → [그림 이름]


## 어느 업종의 어느 모양이 있는지 한 번만 세어 둬요
static func _count() -> void:
	for id: String in Art._at:
		if id.begins_with("shop_") and not id.begins_with("shop_ban"):
			var part := id.split("_")
			_all.get_or_add(part[1], {}).get_or_add(part[2], []).append(id)
	for kind: String in _all:
		for shape: String in _all[kind]:
			_all[kind][shape].sort()


static func ready() -> bool:
	if _all.is_empty() and Art.ready():
		_count()
	return not _all.is_empty()


## 여러 가게가 든 건물인지
static func crowded(type: String) -> bool:
	return type == "mall"


## 위층에 다른 가게들이 얹혀 있는 작은 가게 건물인지
static func shared(b: Dictionary, floors: int) -> bool:
	return floors >= 2 and not b.has("ash") and Themes.GROUP.get(b["type"], "") == "shop" and not b["type"] in ["motel", "kiosk", "beachshop", "mall"]


## 이 건물의 이 면에 단 것들, 칸마다
static func wall(b: Dictionary, right: bool, span: int, floors: int) -> Array:
	var key := [int(b["x"]), int(b["y"]), right, floors, b["type"]]
	if not _walls.has(key):
		if _walls.size() > 600:
			_walls.clear()
		_walls[key] = _plan(b, right, span, floors)
	return _walls[key]


static func _plan(b: Dictionary, right: bool, span: int, floors: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(b["x"]), int(b["y"]), right, "signs"])
	var out := []
	for i in span:
		out.append([])
	var wide := span * 32.0
	var taken: Array[Rect2] = []
	var used := {}
	var full := crowded(b["type"])
	# 차이나타운이나 바닷가처럼 동네의 간판이 따로 있으면 그것도 섞어요
	var local: String = Themes.SIGN.get(b.get("th", ""), "")
	if Art.signs(local) == 0:
		local = ""
	if full:
		# 길가의 가게들: 너비가 저마다 달라요
		var x := rng.randf_range(0.0, 8.0)
		while x < wide - 30.0:
			var room := minf(rng.randf_range(58.0, 150.0), wide - x)
			var id := _pick(rng, STREET[rng.randi() % STREET.size()], "flat", used, local, room - 2.0)
			if id != "":
				var size := _size(id)
				var z := rng.randf_range(48.0, 55.0)
				_hang(out, taken, id, x + rng.randf_range(0.0, maxf(0.0, room - size.x - 2.0)), z, true, 0.25)
			x += room
	# 위층: 빈 데를 찾아 아무렇게나. 아래층일수록 빽빽해요
	for k in range(1, mini(floors, TOP if full else 4)):
		var z := WorldMap.height_of(k)
		var tenant: String = Buildings.tenant(b, k) if full else "misc"
		var most := maxi(1, roundi(span * rng.randf_range(0.75, 1.35) * (1.0 - 0.1 * k))) if full else (1 if rng.randf() < 0.6 else 0)
		for n in most:
			var kind: String = tenant if n == 0 or rng.randf() < 0.35 else (["misc", "misc", "academy", "clinic", "shop", "restaurant"] as Array)[rng.randi() % 6]
			var shape: String = (["flat", "flat", "flat", "flat", "flat", "flat", "chan", "chan", "win"] as Array)[rng.randi() % 9]
			var id := _pick(rng, kind, shape, used, local if n > 0 else "", wide - 4.0)
			if id == "":
				continue
			var size := _size(id)
			for t in 9:
				var x := rng.randf_range(1.0, maxf(1.0, wide - size.x - 1.0))
				var up := rng.randf_range(0.0, 7.0) if rng.randf() < 0.55 else rng.randf_range(38.0, 50.0)      # 창 아래거나 창 위
				if shape == "win":
					x = 32.0 * rng.randi_range(0, maxi(0, span - int(size.x / 32.0)))
					up = 20.0
				elif rng.randf() < 0.16:
					up = rng.randf_range(0.0, 40.0)                       # 창문을 막고 단 것
				up = minf(up, WorldMap.height_of(floors) - z - size.y - 2.0)              # 지붕 위로는 안 나가요
				if _hang(out, taken, id, x, z + up, shape != "win", 0.0 if t < 7 else 0.12):
					break
	# 현수막
	var top := WorldMap.height_of(floors)
	if floors >= 2 and rng.randf() < (0.75 if full else 0.14):
		for n in rng.randi_range(1, 2) if full else 1:
			var id := "shop_ban_%d" % rng.randi_range(0, 9)
			var size := _size(id)
			if size.x < wide - 4.0:
				_hang(out, taken, id, rng.randf_range(2.0, wide - size.x - 2.0), rng.randf_range(76.0, minf(top - 22.0, 200.0)), false, 0.35)
	# 벽에서 튀어나온 세로 간판: 모퉁이에 몰아 달고, 가운데에도 한두 줄
	var rows: Array[float] = [0.0 if not right else wide]
	if full:
		for n in rng.randi_range(1, 1 + span / 4):
			rows.append(rng.randf_range(0.15, 0.85) * wide)
	elif rng.randf() < 0.55:
		rows[0] = rng.randf_range(0.0, 1.0) * wide
	for x in rows:
		var z := rng.randf_range(56.0, 84.0)
		var limit := minf(top - 4.0, WorldMap.height_of(6))
		for n in rng.randi_range(2, 5) if full else 1:
			var id := _pick(rng, (Buildings.tenant(b, 1 + n) if full else "misc") if rng.randf() < 0.6 else STREET[rng.randi() % STREET.size()], "blade", used, "", 99.0)
			if id == "":
				continue
			var size := _size(id)
			if z + size.y > limit:
				break
			# 오른쪽 면은 가까운 칸이 먼저 놓이니까 모퉁이는 마지막 칸이 맡아요
			var at := clampi(int((x - 0.5) / 32.0), 0, span - 1)
			out[at].append([id, x - at * 32.0 + rng.randf_range(-2.0, 2.0), z, 0.0, 1.0, true, true])
			z += size.y + rng.randf_range(1.0, 9.0)
	return out


static func _size(id: String) -> Vector2:
	return Art.at(id)[2]


## 이 업종의 이 모양 가운데 이 벽에 아직 안 단 것 하나
static func _pick(rng: RandomNumberGenerator, kind: String, shape: String, used: Dictionary, local: String, room: float) -> String:
	if local != "" and shape == "flat" and rng.randf() < 0.55 and room >= 96.0:
		var own := "sign_%s_%d" % [local, rng.randi() % Art.signs(local)]
		if not used.has(own):
			used[own] = true
			return own
	var list: Array = _all.get(kind, _all["misc"]).get(shape, [])
	for t in 6:
		if list.is_empty():
			break
		var id: String = list[rng.randi() % list.size()]
		var shop := id.get_slice("_", 1) + "/" + str(int(id.get_slice("_", 3)) / (2 if shape == "flat" else 1))      # 같은 가게는 한 벽에 한 번
		if used.has(shop) or _size(id).x > room or shape == "flat" and int(id.get_slice("_", 3)) % 2 == 1 and rng.randf() < 0.55:      # 큰 판(짝수)을 더 자주
			continue
		used[shop] = true
		return id
	return ""


## 자리가 비었으면 달아요. 겹쳐도 되는 몫이 over
static func _hang(out: Array, taken: Array[Rect2], id: String, x: float, z: float, shines: bool, over: float) -> bool:
	var size := _size(id)
	var box := Rect2(x, z, size.x, size.y)
	for r in taken:
		if r.grow(1.0).intersection(box).get_area() > over * minf(box.get_area(), r.get_area()):
			return false
	taken.append(box)
	for at in range(maxi(0, int(x / 32.0)), mini(out.size(), int((x + size.x - 0.01) / 32.0) + 1)):
		var a := maxf(x, at * 32.0)
		var c := minf(x + size.x, at * 32.0 + 32.0)
		if c - a > 0.05:
			out[at].append([id, a - at * 32.0, z, (a - x) / size.x, (c - x) / size.x, shines, false])
	return true


## 한 칸의 몫을 그려요. low = 이웃 건물에 가려진 높이, h = 지금 보이는 벽의 높이
static func draw(v: IsoView, b: Dictionary, right: bool, foot: Vector2, slope: float, at: int, span: int, floors: int, low: float, h: float, tint: Color) -> void:
	var list: Array = wall(b, right, span, floors)
	if at < 0 or at >= list.size():
		return
	var lit := Color(1, 1, 1, tint.a).darkened(0.2 if right else 0.0)
	var power := v.world.power_at(Vector2i(int(b["x"]) + int(b["w"]) / 2, int(b["y"]) + int(b["h"]) / 2))
	for e: Array in list[at]:
		var art := Art.at(e[0])
		if e[2] < low or e[2] + art[2].y > h:
			continue
		var hot := Streets.neon(v, String(b.get("th", "")), hash(e[0]) + int(e[2]), power) if e[5] else 1.0
		if e[6]:
			# 벽에서 길 쪽으로 튀어나온 것. 왼쪽 벽의 것은 왼쪽 아래로, 오른쪽 벽의 것은 오른쪽 아래로
			var p := foot + Vector2(e[1], e[1] * slope)
			var w: float = art[2].x
			var col := Color(1, 1, 1, tint.a).darkened(0.0 if right else 0.14)
			v._m.face(art, p if right else p + Vector2(-w, w * 0.5), 0.5 if right else -0.5, 0.0, e[2], Color(col.r * hot, col.g * hot, col.b * hot, tint.a))
			continue
		v._m.face(art, foot, slope, e[1], e[2], Color(lit.r * hot, lit.g * hot, lit.b * hot, tint.a), e[3], e[4])


## 이 면의 큰 화면에 나오는 광고. 이웃한 건물끼리도, 한 건물의 두 면끼리도 달라요
static func screen(b: Dictionary, right: bool) -> int:
	return posmod(Region._hash(int(b["x"]), int(b["y"])) / 3 + (7 if right else 0), SCREENS)
