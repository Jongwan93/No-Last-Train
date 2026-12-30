class_name Grand
extends RefCounted
## 덩이로 짓는 아주 큰 건물들: 중앙역(stations.gd)처럼 여러 구역에 걸치고, 안에 걸어 들어가면 지붕이 걷히는 것들.
## 도면을 돌리고 바닥을 칠하는 틀은 공항과 같이 써요 (airport.gd): u = 도시와 나란한 쪽, v = 도시 쪽에서 안으로.
## 건물은 네모난 덩이(block)를 겹쳐서 만들어요. 나중에 적은 덩이가 앞의 것을 덮어요.
##   r = 자리(도면의 칸), z = 처마 높이, roof = 지붕의 모양, rise = 처마에서 꼭대기까지, top = 지붕의 재료, tint = 지붕 색
##   skin, tone = 벽의 생김새와 색 둘, face = 쪽마다 다른 벽 {"n": [생김새, 색들]}, solid = 속이 찬 것, over = 다른 덩이 위에 얹힌 것,
##   lift = 기둥 위에 뜬 지붕 (아래로 다녀요), open = 벽 없이 트인 쪽들 ("nsew"의 글자. n = v가 작은 쪽, w = u가 작은 쪽), gate = 트인 쪽에서 벽이 시작하는 높이
## 종류: rail 역 (stations.gd), cop·fire 본부 (civic.gd), jail 초대형 감옥 (bigjail.gd)
## book은 다른 스레드에서도 불리니 노드를 건드리면 안 돼요.

const CUT_LOW := 30.0                  # 안에 있을 때 앞쪽 벽을 남기는 높이
const CUT_BACK := 168.0                # 안에서 보이는 뒷벽
const NONE := 0
const WALL := 1                        # 칸의 갈래: 1 바깥벽, 2 칸막이, 3 기둥
const PART := 2
const POST := 3
const KEEP := 10                       # 바닥의 갈래: 도시의 길이 지나는 자리라 손대지 않아요
const KINDS := {"rail": "", "cop": "", "fire": "", "jail": "", "temple": "", "church": "", "mall": "", "elem": "", "mid": "", "high": "", "univ": "", "shell": ""}      # amenity.gd의 KIND도 모두 이 틀로 지어요

static var _books := {}
static var _sheets := {}
static var _lock := Mutex.new()


static func has(kind: String) -> bool:
	return KINDS.has(kind) or Amenity.has(kind)


## 이 자리의 덩이와 문과 간판. 한 번만 만들어요
static func book(one: Dictionary) -> Dictionary:
	var name := Airport._name(one)
	_lock.lock()
	var got: Dictionary = _books.get(name, {})
	_lock.unlock()
	if not got.is_empty():
		return got
	match one["kind"]:
		"rail": got = Stations.book(one)
		"cop", "fire": got = Civic.book(one)
		"jail": got = BigJail.book(one)
		"temple": got = Temple.book(one)
		"church": got = Faith.book(one)
		"mall": got = Malls.book(one)
		"univ": got = Campus.book(one)
		"shell": got = Shells.book(one)
		"elem", "mid", "high": got = Schools.book(one)
		_: got = Amenity.book(one)
	for key: String in ["blocks", "doors", "walls", "posts", "signs", "floors", "marks"]:
		if not got.has(key):
			got[key] = []
	_lock.lock()
	if _books.size() > 60:
		_books.clear()
	_books[name] = got
	_lock.unlock()
	return got


static func title(one: Dictionary) -> String:
	match one["kind"]:
		"rail": return Stations.title(one)
		"cop", "fire": return Civic.title(one)
		"jail": return BigJail.title(one)
		"temple": return Temple.title(one)
		"church": return Faith.title(one)
		"mall": return Malls.title(one)
		"univ": return Campus.title(one)
		"shell": return Shells.title(one)
		"elem", "mid", "high": return Schools.title(one)
	return Amenity.title(one)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary, plan: Region) -> void:
	var sh := sheet(one, s.key)
	var mask: PackedByteArray = sh["mask"]
	var floor_of: PackedByteArray = sh["floor"]
	for y in 64:
		var from := 0
		for x in 65:                         # 같은 바닥이 이어진 만큼을 한 번에 칠해요
			var what := floor_of[y * 64 + x] if x < 64 else 255
			if x > 0 and what != floor_of[y * 64 + from]:
				var was := floor_of[y * 64 + from]
				if was != Airport.GRASS and was != KEEP and not was in [Harbor.WATER, Commons.POOLW]:
					s._paint.append([Rect2i(s.ox + from, s.oy + y, x - from, 1), Sector.ASPHALT if was in [Airport.ROAD, Airport.LOT] else Sector.WALK])
				from = x
			if x == 64:
				break
			var i := y * 64 + x
			if what == KEEP:
				continue
			s.tiles[i] = "," if what == Airport.GRASS else ("~" if what in [Harbor.WATER, Commons.POOLW] else ".")
			if mask[i] == 1:
				var c := Vector2i(s.ox + x, s.oy + y)
				s.set_tile(c, "J")
				s.things[c] = {"id": "airwall", "rot": 0, "under": ".", "low": true}
	match one["kind"]:
		"rail": Stations.lay(s, rng, one, plan)
		"cop", "fire": Civic.lay(s, rng, one)
		"jail": BigJail.lay(s, rng, one)
		"temple": Temple.lay(s, rng, one, plan)
		"church": Faith.lay(s, rng, one)
		"mall": Malls.lay(s, rng, one)
		"univ": Campus.lay(s, rng, one)
		"shell": Shells.lay(s, rng, one)
		"elem", "mid", "high": Schools.lay(s, rng, one)
		_: Amenity.lay(s, rng, one)


## 구역 하나의 칸표: mask (0 바깥, 1 벽, 3 지붕 있는 안, 4 처마 밑), who = 덩이의 번호 + 1, part = 칸의 갈래, floor = 바닥의 갈래
static func sheet(one: Dictionary, key: Vector2i) -> Dictionary:
	var name := "%s:%s" % [Airport._name(one), key]
	_lock.lock()
	var got: Dictionary = _sheets.get(name, {})
	_lock.unlock()
	if not got.is_empty():
		return got
	got = _raster(one, key)
	_lock.lock()
	if _sheets.size() > 160:
		_sheets.clear()
	_sheets[name] = got
	_lock.unlock()
	return got


static func _raster(one: Dictionary, key: Vector2i) -> Dictionary:
	var b := book(one)
	var mask := PackedByteArray()
	var who := PackedByteArray()
	var part := PackedByteArray()
	mask.resize(4096)
	who.resize(4096)
	part.resize(4096)
	var box := Rect2i(key * 64, Vector2i(64, 64))
	var floor_of := PackedByteArray()
	floor_of.resize(4096)
	for e: Array in b["floors"]:
		var at := Airport.area(one, e[0]).intersection(box)
		for y in range(at.position.y, at.end.y):
			for x in range(at.position.x, at.end.x):
				floor_of[(y & 63) * 64 + (x & 63)] = e[1]
	var blocks: Array = b["blocks"]
	var empty := true
	for n in blocks.size():
		var e: Dictionary = blocks[n]
		var r: Rect2i = e["r"]
		var at := Airport.area(one, r).intersection(box)
		if not at.has_area():
			continue
		empty = false
		var open: String = e.get("open", "")
		for y in range(at.position.y, at.end.y):
			for x in range(at.position.x, at.end.x):
				var i := (y & 63) * 64 + (x & 63)
				if e.has("over"):
					who[i] = n + 1
					continue
				if e.has("lift"):
					if mask[i] == 0:
						mask[i] = 4
						who[i] = n + 1
					continue
				who[i] = n + 1
				part[i] = NONE
				if e.has("solid"):
					mask[i] = 1
					part[i] = WALL
					continue
				var p := Airport.local(one, Vector2i(x, y))
				var edge := p.y == r.position.y and not "n" in open or p.y == r.end.y - 1 and not "s" in open or p.x == r.position.x and not "w" in open or p.x == r.end.x - 1 and not "e" in open
				mask[i] = 1 if edge else 3
				part[i] = WALL if edge else NONE
	if empty:
		return {"mask": mask, "who": who, "part": part, "floor": floor_of, "empty": true}
	for e: Array in [[b["walls"], PART], [b["doors"], NONE], [b["posts"], POST]]:
		for r: Rect2i in e[0]:
			var at := Airport.area(one, r).intersection(box)
			for y in range(at.position.y, at.end.y):
				for x in range(at.position.x, at.end.x):
					var i := (y & 63) * 64 + (x & 63)
					if who[i] == 0 or blocks[who[i] - 1].has("solid") or mask[i] == 4:
						continue
					if e[1] == PART and mask[i] == 1:
						continue
					mask[i] = 3 if e[1] == NONE else 1
					part[i] = e[1]
	return {"mask": mask, "who": who, "part": part, "floor": floor_of}


## 이 도면 자리의 바닥. 나중에 적은 네모가 앞의 것을 덮어요
static func surf(one: Dictionary, u: int, v: int) -> int:
	var all: Array = book(one)["floors"]
	for i in range(all.size() - 1, -1, -1):
		if (all[i][0] as Rect2i).has_point(Vector2i(u, v)):
			return all[i][1]
	return Airport.GRASS


## 지도의 한 점
static func tint(one: Dictionary, c: Vector2i) -> Color:
	var p := Airport.local(one, c)
	for b: Dictionary in book(one)["blocks"]:
		if (b["r"] as Rect2i).has_point(p) and not b.has("lift"):
			return Color(b.get("tint", "8a9094"))
	return {Airport.GRASS: Color("7f9a5c"), Airport.ROAD: Color("8d8a80"), Airport.LOT: Color("9a978e"), Stations.BALLAST: Color("7d766b"), Harbor.WATER: Color("4f86a0"), Schools.SAND: Color("c8ae7e"), Schools.SOFT: Color("6aa06a"), Schools.TRACK: Color("b0563e"), Schools.TURF: Color("5f9048"), Shells.MUD: Color("94744e"), Fuel.TRASH: Color("8a8070"), Commons.POOL: Color("a8d4e0"), Commons.POOLW: Color("4ab8d8"), Commons.CARPET: Color("7a3038"), Commons.TILE: Color("c4d8dc"), Leisure.FAIR: Color("86ad58"), Leisure.GREEN: Color("a4cc70"), Leisure.DUST: Color("c0a070"), Leisure.DECK: Color("9a7650")}.get(surf(one, p.x, p.y), Color("c4bfb0"))


static func mask_at(one: Dictionary, c: Vector2i) -> int:
	return sheet(one, Vector2i(c.x >> 6, c.y >> 6))["mask"][(c.y & 63) * 64 + (c.x & 63)]


## 이 칸의 [mask, who, part]. 이 자리의 바깥이면 모두 0
static func _at(one: Dictionary, sh: Dictionary, key: Vector2i, c: Vector2i) -> Vector3i:
	if c.x >> 6 != key.x or c.y >> 6 != key.y:
		if not Rect2i(one["at"], one["size"]).has_point(Vector2i(c.x >> 6, c.y >> 6)):
			return Vector3i.ZERO
		sh = sheet(one, Vector2i(c.x >> 6, c.y >> 6))
	var i := (c.y & 63) * 64 + (c.x & 63)
	return Vector3i(sh["mask"][i], sh["who"][i], sh["part"][i])


## 지도의 점(칸) → 도면의 점
static func flat(one: Dictionary, p: Vector2) -> Vector2:
	var d := p - Vector2(one["at"]) * 64.0
	var far := Vector2(one["size"]) * 64.0
	return [d, Vector2(d.y, d.x), Vector2(d.x, far.y - d.y), Vector2(d.y, far.x - d.x)][one["face"]]


## 화면을 보는 두 벽(0 = +y, 1 = +x)이 도면에서 어느 쪽인지
static func side(one: Dictionary, k: int) -> String:
	return [["s", "e"], ["e", "s"], ["n", "e"], ["e", "n"]][one["face"]][k]


# ---------------------------------------------------------------- 지붕의 높이

static func high(b: Dictionary, p: Vector2) -> float:
	var r: Rect2i = b["r"]
	var z: float = b["z"]
	var up: float = b.get("rise", 0.0)
	if up == 0.0:
		return z
	var x := clampf((p.x - r.position.x) / r.size.x, 0.0, 1.0)
	var y := clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)
	match String(b["roof"]):
		"arch_u": return z + up * sqrt(maxf(0.0, 1.0 - (2.0 * y - 1.0) * (2.0 * y - 1.0)))      # 등마루가 u를 따라가는 둥근 지붕
		"arch_v": return z + up * sqrt(maxf(0.0, 1.0 - (2.0 * x - 1.0) * (2.0 * x - 1.0)))
		"vault_u", "vault_v":              # 둥근 지붕 여럿이 나란히
			var k := fposmod((y if b["roof"] == "vault_u" else x) * float(b["n"]), 1.0)
			return z + up * sqrt(maxf(0.0, 1.0 - (2.0 * k - 1.0) * (2.0 * k - 1.0)))
		"ogee_u", "ogee_v":                # 가운데가 뾰족한 아치
			var k := absf(2.0 * (y if b["roof"] == "ogee_u" else x) - 1.0)
			return z + up * (0.62 * sqrt(1.0 - k * k) + 0.38 * (1.0 - k))
		"gable_u": return z + up * (1.0 - absf(2.0 * y - 1.0))
		"gable_v": return z + up * (1.0 - absf(2.0 * x - 1.0))
		"saw_u", "saw_v":                  # 박공이 줄줄이
			var k := fposmod((y if b["roof"] == "saw_u" else x) * float(b["n"]), 1.0)
			return z + up * (1.0 - absf(2.0 * k - 1.0))
		"fly_u": return z + up * absf(2.0 * y - 1.0)      # 가운데가 낮은 나비 지붕
		"fly_v": return z + up * absf(2.0 * x - 1.0)
		"wave_u": return z + up * (0.5 + 0.5 * sin(p.x * TAU / float(b.get("n", 48))))
		"sweep_u": return z + up * (0.35 * sin(PI * x) + 0.65 * sin(PI * y) * (0.6 + 0.4 * sin(PI * x)))
		"spire": return z + up * minf(1.0 - absf(2.0 * x - 1.0), 1.0 - absf(2.0 * y - 1.0))
		"mound":                           # 쌓아 올린 산: 가장자리는 땅에 닿고 등성이가 울퉁불퉁해요
			var k := clampf((1.0 - (2.0 * x - 1.0) * (2.0 * x - 1.0)) * (1.0 - (2.0 * y - 1.0) * (2.0 * y - 1.0)) * 1.7, 0.0, 1.0)
			return z + up * pow(k, 0.8) * (0.86 + 0.09 * sin(p.x * 0.37 + p.y * 0.19) + 0.07 * sin(p.y * 0.61 - p.x * 0.23))
		"dome": return z + up * sqrt(maxf(0.0, 1.0 - (2.0 * x - 1.0) * (2.0 * x - 1.0) - (2.0 * y - 1.0) * (2.0 * y - 1.0)))
	var d := minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
	match String(b["roof"]):
		"hip": return z + up * clampf(d / (mini(r.size.x, r.size.y) * 0.5), 0.0, 1.0)
		"mansard": return z + up * clampf(d / 4.0, 0.0, 1.0)
		"giwa":                            # 처마가 들린 기와지붕
			var k := clampf(d / (mini(r.size.x, r.size.y) * 0.5), 0.0, 1.0)
			var corner := maxf(0.0, 1.0 - Vector2(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)).length() / 7.0)
			return z + up * pow(k, 1.35) + 34.0 * corner * corner
	return z


## 이 칸에 선 것의 높이 (나를 가리는지 볼 때)
static func top_at(one: Dictionary, c: Vector2i) -> float:
	if not Rect2i(one["at"], one["size"]).has_point(Vector2i(c.x >> 6, c.y >> 6)):
		return 0.0
	var n: int = sheet(one, Vector2i(c.x >> 6, c.y >> 6))["who"][(c.y & 63) * 64 + (c.x & 63)]
	return high(book(one)["blocks"][n - 1], flat(one, Vector2(c) + Vector2(0.5, 0.5))) if n > 0 else 0.0


## 0 지붕 덮음, 1 안에 들어옴, 2 뒤에 서 있어서 벽을 낮춤
static func mode(one: Dictionary, here: Vector2i) -> int:
	if Rect2i(one["at"], one["size"]).has_point(Vector2i(here.x >> 6, here.y >> 6)) and mask_at(one, here) == 3:
		return 1
	for i in range(1, 26):
		if top_at(one, here + Vector2i(i, i)) > i * 32.0 - 24.0:
			return 2
	return 0


# ---------------------------------------------------------------- 그리기

## 이 칸에 든 건물 조각 (venue.gd의 put이 여덟 칸씩 묶어 만들어 둬요)
static func cell(v: IsoView, one: Dictionary, c: Vector2i, how: int) -> void:
	var key := Vector2i(c.x >> 6, c.y >> 6)
	var sh := sheet(one, key)
	if sh.has("empty"):
		return
	var me := _at(one, sh, key, c)
	if me.y == 0:
		return
	if how != 0:
		_cut(v, one, sh, key, c, me, how)
		return
	var blocks: Array = book(one)["blocks"]
	var b: Dictionary = blocks[me.y - 1]
	var o := Vector2(c)
	var uv: Array[Vector2] = [flat(one, o), flat(one, o + Vector2(1, 0)), flat(one, o + Vector2(1, 1)), flat(one, o + Vector2(0, 1))]
	var z: Array[float] = [high(b, uv[0]), high(b, uv[1]), high(b, uv[2]), high(b, uv[3])]
	if b.has("lift"):
		_post(v, b, c, Airport.local(one, c), z[2])
	for k in 2:
		var d := Vector2i.DOWN if k == 0 else Vector2i.RIGHT
		var to := _at(one, sh, key, c + d)
		if to.y == me.y:
			continue
		var i := 3 if k == 0 else 2          # 벽의 왼쪽 끝과 오른쪽 끝 모서리
		var j := 2 if k == 0 else 1
		var low := Vector2.ZERO
		if to.y > 0 and not blocks[to.y - 1].has("lift"):
			var nb: Dictionary = blocks[to.y - 1]
			low = Vector2(high(nb, uv[i]), high(nb, uv[j]))
		if z[i] <= low.x + 0.5 and z[j] <= low.y + 0.5:
			continue
		var at := side(one, k)
		var gate := 0.0
		if b.has("lift"):
			gate = maxf(0.0, minf(z[i], z[j]) - float(b["lift"]))
		elif at in String(b.get("open", "")):
			gate = b["gate"]
		_wall(v, b, at, v._iso_t(c.x + (0 if k == 0 else 1), c.y + 1), v._iso_t(c.x + 1, c.y + (1 if k == 0 else 0)), uv[i], uv[j], Vector2(maxf(low.x, gate), maxf(low.y, gate)), Vector2(z[i], z[j]), k, me.x == 3 and me.z == NONE and gate == 0.0 and to.x in [0, 4])
	_roof(v, b, c, uv, z)
	# 지붕의 앞쪽 끝을 따라 두른 띠
	for k in 2:
		var to := _at(one, sh, key, c + (Vector2i.DOWN if k == 0 else Vector2i.RIGHT))
		if to.y != me.y:
			var i := 3 if k == 0 else 2
			var j := 2 if k == 0 else 1
			var p := v._iso_t(c.x + (0 if k == 0 else 1), c.y + 1) - Vector2(0, z[i])
			var q := v._iso_t(c.x + 1, c.y + (1 if k == 0 else 0)) - Vector2(0, z[j])
			v._m.line(p, q, Color(b.get("trim", "d8d2c2")).darkened(0.0 if k == 0 else 0.15), 4.0)


## 뜬 지붕을 받치는 기둥
static func _post(v: IsoView, b: Dictionary, c: Vector2i, p: Vector2i, z: float) -> void:
	var r: Rect2i = b["r"]
	var step: Vector2i = b.get("step", Vector2i(8, 0))
	var d := p - r.position
	var along := posmod(d.x, step.x) == step.x / 2 if r.size.x >= r.size.y else posmod(d.y, step.x) == step.x / 2
	var mid := d.y == r.size.y / 2 if r.size.x >= r.size.y else d.x == r.size.x / 2
	if step.y > 0:                       # 앞줄과 뒷줄 두 줄로
		mid = d.y in [step.y, r.size.y - 1 - step.y] if r.size.x >= r.size.y else d.x in [step.y, r.size.x - 1 - step.y]
	if not along or not mid:
		return
	var col := Color(b.get("post", "5b666c"))
	var g := v._iso_t(c.x + 0.5, c.y + 0.5)
	if b.has("stout"):                   # 절의 문을 버티는 아름드리 기둥과 돌받침
		v._m.poly(PackedVector2Array([g + Vector2(-30, 0), g + Vector2(0, 15), g + Vector2(30, 0), g + Vector2(30, -26), g + Vector2(0, -41), g + Vector2(-30, -26)]), Color("a8a294"))
		v._m.poly(PackedVector2Array([g + Vector2(-17, -20), g + Vector2(0, -13), g + Vector2(0, -z), g + Vector2(-17, -z)]), col.lightened(0.06))
		v._m.poly(PackedVector2Array([g + Vector2(0, -13), g + Vector2(17, -20), g + Vector2(17, -z), g + Vector2(0, -z)]), col.darkened(0.25))
		return
	v._m.poly(PackedVector2Array([g + Vector2(-6, 0), g + Vector2(6, 0), g + Vector2(6, -z), g + Vector2(-6, -z)]), col)
	v._m.poly(PackedVector2Array([g + Vector2(1, 0), g + Vector2(6, 0), g + Vector2(6, -z), g + Vector2(1, -z)]), col.darkened(0.25))
	for s: float in [-1.0, 1.0]:
		v._m.line(g + Vector2(0, -z + 34), g + Vector2(26 * s, -z + 4), col.darkened(0.1), 4.0)


## 안에 있거나 뒤에 섰을 때: 지붕 없이 낮은 벽만
static func _cut(v: IsoView, one: Dictionary, sh: Dictionary, key: Vector2i, c: Vector2i, me: Vector3i, how: int) -> void:
	if me.x != 1:
		return
	var b: Dictionary = book(one)["blocks"][me.y - 1]
	if b["roof"] == "mound":                # 산은 납작하게 눌러서 그려요
		var o := Vector2(c)
		var uv: Array[Vector2] = [flat(one, o), flat(one, o + Vector2(1, 0)), flat(one, o + Vector2(1, 1)), flat(one, o + Vector2(0, 1))]
		var z: Array[float] = []
		for p: Vector2 in uv:
			z.append(high(b, p) * 0.2)
		_roof(v, b, c, uv, z)
		return
	var g := v._iso_t(c.x + 0.5, c.y + 0.5)
	if me.z == POST:                      # 쇠기둥
		var col := Color(b.get("post", "56636a"))
		var tall := 150.0 if how == 1 else 40.0
		v._m.poly(PackedVector2Array([g + Vector2(-13, 0), g + Vector2(0, 7), g + Vector2(13, 0), g + Vector2(13, -14), g + Vector2(0, -20), g + Vector2(-13, -14)]), col.darkened(0.2))
		v._m.poly(PackedVector2Array([g + Vector2(-7, 0), g + Vector2(0, 3), g + Vector2(0, -tall), g + Vector2(-7, -tall)]), col.lightened(0.08))
		v._m.poly(PackedVector2Array([g + Vector2(0, 3), g + Vector2(7, 0), g + Vector2(7, -tall), g + Vector2(0, -tall)]), col.darkened(0.25))
		return
	var up := _low(one, sh, key, c, me, how)
	var top := Color(b.get("trim", "d8d2c2")) if me.z != PART else Color("c9c4b8")
	if b.has("solid"):
		top = Color(b["tone"][0]).darkened(0.45)
	var a := v._iso_t(c.x, c.y) - Vector2(0, up)
	var e := v._iso_t(c.x + 1, c.y) - Vector2(0, up)
	var s := v._iso_t(c.x + 1, c.y + 1) - Vector2(0, up)
	var w := v._iso_t(c.x, c.y + 1) - Vector2(0, up)
	var inner := Color(b.get("inner", "cfc6b4"))
	for k in 2:
		var d := c + (Vector2i.DOWN if k == 0 else Vector2i.RIGHT)
		var to := _at(one, sh, key, d)
		var low := _low(one, sh, key, d, to, how) if to.x == 1 and to.z != POST else 0.0
		if low >= up:
			continue
		var p := w if k == 0 else s
		var q := s if k == 0 else e
		var tone := (inner if to.x == 3 else Color(b["tone"][0])).darkened(0.04 if k == 0 else 0.2)
		var down := Vector2(0, up - low)
		v._m.poly(PackedVector2Array([p, q, q + down, p + down]), tone)
		if up > 100.0:                    # 안에서 보이는 뒷벽: 허리 높이의 띠와 기둥, 창
			var at := Airport.local(one, c)
			var n := at.x if side(one, k) in ["n", "s"] else at.y
			var part := func(k0: float, k1: float, z0: float, z1: float, col: Color) -> void:
				var x0 := p.lerp(q, k0) + Vector2(0, up)
				var x1 := p.lerp(q, k1) + Vector2(0, up)
				v._m.poly(PackedVector2Array([x0 - Vector2(0, z1), x1 - Vector2(0, z1), x1 - Vector2(0, z0), x0 - Vector2(0, z0)]), col)
			part.call(0.0, 1.0, 0.0, 34.0, tone.darkened(0.2))
			part.call(0.0, 1.0, 34.0, 37.0, tone.lightened(0.18))
			match posmod(n, 6):
				0: part.call(0.2, 0.8, 0.0, up, tone.lightened(0.12))
				3 when b["skin"] == "slits": part.call(0.3, 0.7, 92.0, 146.0, Color("6f8a94"))      # 감옥은 높고 좁은 창
				2, 4 when b["skin"] == "slits": pass
				2, 3, 4: part.call(0.04, 0.96, 60.0, 150.0, Color("5b7986").lerp(Color("a9c4cc"), 0.12 * posmod(n * 7 + c.y, 5)))
	v._m.poly(PackedVector2Array([a, e, s, w]), top)


## 낮춘 벽이 이 칸에서 얼마나 높은지. 안에 있을 때 저쪽 벽만 높게 남겨요
static func _low(one: Dictionary, sh: Dictionary, key: Vector2i, c: Vector2i, me: Vector3i, how: int) -> float:
	if me.x != 1:
		return 0.0
	if me.z == PART:
		return 62.0
	if how == 1 and not book(one)["blocks"][me.y - 1].has("solid"):
		for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
			if _at(one, sh, key, c + d).x == 3 and _at(one, sh, key, c - d).x in [0, 4]:
				return CUT_BACK
	return CUT_LOW


# ---------------------------------------------------------------- 바닥

## 수영장: 하늘빛 타일과 짙은 레인 줄. 북쪽과 서쪽 가장자리에는 안쪽 벽이 보여요. 물이 있으면 그 위에 맑은 물과 어른거리는 빛
static func _pool(v: IsoView, x: int, y: int, one: Dictionary, p: Vector2i, pts: PackedVector2Array, near: Vector2, full: bool, h: int) -> void:
	var base := Color("a4dcea") if full else Color("bcdce2")
	var how: String = Commons.swim_of(one)
	if how == "sea":                         # 바위를 막아 가둔 바닷물
		base = Color("5f9a94")
	elif p.y % 4 == 1 and how != "park":
		base = base.lerp(Color("2f6f9a"), 0.5)
	v._m.tiled(Art.at("floor_small"), pts, near, base.darkened(0.015 * (h % 3)))
	if not full and h % 5 == 0:                 # 마른 바닥의 물때와 낙엽
		v._m.poly(v._ellipse(v._iso_t(x + 0.5, y + 0.5), 14.0 + h % 9, 6.0 + h % 4), Color(0.35, 0.34, 0.2, 0.2))
	var deep := 15.0 if not full else 7.0
	for k in 2:
		var c := Vector2i(x, y) + (Vector2i.UP if k == 0 else Vector2i.LEFT)
		if surf(one, Airport.local(one, c).x, Airport.local(one, c).y) in [Commons.POOL, Commons.POOLW]:
			continue
		var a := pts[0]
		var b := pts[1] if k == 0 else pts[3]
		v._m.poly(PackedVector2Array([a, b, b + Vector2(0, deep), a + Vector2(0, deep)]), Color("7fb4c4") if k == 0 else Color("94c6d4"))
		v._m.line(a, b, Color("eef8fa"), 2.6)
		v._m.line(a + Vector2(0, deep), b + Vector2(0, deep), Color(0.1, 0.3, 0.4, 0.35), 1.6)
	if full:
		v._m.poly(pts, Color(0.1, 0.55, 0.72, 0.34 + 0.05 * sin(v._time * 0.7 + x * 0.6 + y * 0.5)))
		if h % 3 == 0:                       # 어른거리는 빛의 그물
			var g := v._iso_t(x + 0.5, y + 0.5) + Vector2(sin(v._time * 0.8 + x) * 5.0, cos(v._time * 0.6 + y) * 2.0)
			v._m.line(g + Vector2(-11, 1), g + Vector2(-1, -3), Color(1, 1, 1, 0.26), 1.3)
			v._m.line(g + Vector2(-1, -3), g + Vector2(10, 2), Color(1, 1, 1, 0.2), 1.3)


## 대리석, 광장의 돌, 승강장, 자갈. 길과 풀밭은 여느 땅처럼 그려요
static func ground(v: IsoView, x: int, y: int, one: Dictionary) -> bool:
	var what: int = sheet(one, Vector2i(x >> 6, y >> 6))["floor"][(y & 63) * 64 + (x & 63)]
	if what < 12 or v.world.building_at(Vector2i(x, y)) >= 0 and v._open >= 0:
		return false
	var p := Airport.local(one, Vector2i(x, y))
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	var near := Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16)
	var blot := (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.015
	var h := Region._hash(x, y)
	var roofed := mask_at(one, Vector2i(x, y)) in [1, 3]
	match what:
		Stations.BALLAST:
			v._m.tiled(Art.at("sand"), pts, near, Railway.GRAVEL.lightened(0.22).darkened(0.05 + blot * 2.0 + 0.03 * (h % 4)))
			for i in 3:
				var g := v._iso_t(x + (h >> i * 3) % 8 / 8.0, y + (h >> (i * 3 + 9)) % 8 / 8.0)
				v._m.poly(PackedVector2Array([g + Vector2(-2.6, 0), g + Vector2(0, -1.7), g + Vector2(2.6, 0), g + Vector2(0, 1.7)]), Railway.GRAVEL.darkened(0.2) if i else Railway.GRAVEL.lightened(0.24))
		Stations.MARBLE:                 # 큰 판을 엇갈려 깐 돌바닥에 짙은 띠와 별
			var a := p.x % 12
			var b := p.y % 12
			var col := Color("cfc8b8") if (p.x / 2 + p.y / 2) % 2 else Color("c4bcaa")
			if a == 0 or b == 0:
				col = Color("7a6f62")
			elif absi(a - 6) + absi(b - 6) < 3:
				col = Color("8f5a48") if (a + b) % 2 else Color("a88a5e")
			v._m.tiled(Art.at("floor_tile"), pts, near, col.darkened(blot + 0.02 * (h % 3)))
		Stations.PLAZA:                  # 광장: 짙은 돌로 나눈 네모마다 한가운데에 무늬
			if one["kind"] == "rail":      # 역마다 다른 무늬 (clocks.gd)
				var pave: Array = Clocks.paving(one, p)
				v._m.tiled(Art.at(pave[1]), pts, near, Color(pave[0]).darkened(blot + 0.025 * (h % 4)))
				return _late(v, x, y, pts, from, h, roofed)
			var a := posmod(p.x - int(one["long"]) * 32, 12)
			var b := posmod(p.y, 12)
			var col := Color("a8a296")
			if a == 0 or b == 0:
				col = Color("847c70")
			elif a in [5, 6, 7] and b in [5, 6, 7]:
				col = Color("94806e")
			v._m.tiled(Art.at("floor_tile"), pts, near, col.darkened(blot + 0.03 * (h % 4)))
		Schools.SAND:                    # 운동장의 다진 흙
			v._m.tiled(Art.at("sand"), pts, near, Color("d8bf90").darkened(0.02 + blot * 2.0 + 0.02 * (h % 3)))
		Shells.MUD:                      # 파헤쳐 놓은 흙과 바퀴 자국
			v._m.tiled(Art.at("sand"), pts, near, Color("a88660").darkened(blot * 3.0 + 0.03 * (h % 3)))
			if posmod(p.x + p.y / 9, 23) in [4, 7] and h % 5:
				v._m.line((pts[0] + pts[1]) * 0.5, (pts[2] + pts[3]) * 0.5, Color(0.25, 0.17, 0.1, 0.32), 9.0)
		Fuel.TRASH:                      # 쓰레기가 밟혀 다져진 흙
			v._m.tiled(Art.at("sand"), pts, near, Color("9c8f78").darkened(0.04 + blot * 3.0 + 0.03 * (h % 4)))
			for i in h % 3:
				var g := v._iso_t(x + (h >> i * 3) % 8 / 8.0, y + (h >> (i * 3 + 9)) % 8 / 8.0)
				v._m.poly(PackedVector2Array([g + Vector2(-5, 0), g + Vector2(-1, -3), g + Vector2(5, -1), g + Vector2(1, 2.5)]), [Color("d8d4c8"), Color("3c3e42"), Color("8a6a4a"), Color("6a86a0")][(h >> 4 + i) % 4])
		Leisure.FAIR:                    # 골프장: 엇갈려 깎은 줄무늬
			v._m.tiled(Art.at("floor_bare"), pts, near, (Color("86b45a") if (p.x / 5 + p.y / 5) % 2 else Color("7aa850")).darkened(blot * 1.6 + 0.02 * (h % 3)))
			if h % 9 == 0:
				var g := v._iso_t(x + (h >> 3) % 8 / 8.0, y + (h >> 6) % 8 / 8.0)
				v._m.line(g, g + Vector2(2, -7), Color("5f8a3e", 0.8), 1.4)
				v._m.line(g, g + Vector2(-3, -6), Color("6f9a48", 0.8), 1.4)
		Commons.POOL, Commons.POOLW:
			_pool(v, x, y, one, p, pts, near, what == Commons.POOLW, h)
			return true
		Commons.TILE:                    # 수영장 둘레의 작은 타일
			v._m.tiled(Art.at("floor_small"), pts, near, Color("d2e6ea").darkened(blot + 0.02 * (h % 3)))
		Commons.CARPET:                  # 영화관은 붉은 무늬, 도서관은 초록
			v._m.tiled(Art.at("floor_pattern" if one["kind"] == "cinema" else "floor_carpet"), pts, near, Color("a8383e" if one["kind"] == "cinema" else "6f9a7c").darkened(blot + 0.02 * (h % 3)))
		Leisure.GREEN:
			v._m.tiled(Art.at("floor_bare"), pts, near, (Color("a8d474") if p.x / 2 % 2 else Color("a0cc6c")).darkened(blot + 0.01 * (h % 3)))
		Leisure.DUST:
			v._m.tiled(Art.at("sand"), pts, near, Color("cfae7c").darkened(0.02 + blot * 2.4 + 0.02 * (h % 3)))
			if h % 7 == 0:
				var g := v._iso_t(x + (h >> 3) % 8 / 8.0, y + (h >> 6) % 8 / 8.0)
				v._m.poly(PackedVector2Array([g + Vector2(-4, 0), g + Vector2(-1, -3), g + Vector2(4, -1), g + Vector2(1, 2)]), Color("a88a5e") if h % 2 else Color("7f8a4e"))
		Leisure.DECK:                    # 널빤지
			v._m.tiled(Art.at("floor_bare"), pts, near, Color("a8845a").darkened(blot * 2.0 + 0.05 * (posmod(p.x, 5) % 3)))
			v._m.line(pts[0], pts[3], Color(0.2, 0.13, 0.07, 0.5), 1.6)
			v._m.line((pts[0] + pts[1]) * 0.5, (pts[3] + pts[2]) * 0.5, Color(0.2, 0.13, 0.07, 0.35), 1.2)
		Schools.SOFT:                    # 놀이터와 농구장의 고무 바닥: 색색의 둥근 무늬
			var d := Vector2(posmod(p.x + 3, 9) - 4, posmod(p.y + 2, 9) - 4).length()
			var tone: Color = [Color("e8b848"), Color("e07a58"), Color("4a86c8")][(p.x + 3) / 9 % 3] if d < 3.2 and one["kind"] == "elem" else (Color("7ab08e") if one["kind"] == "elem" else Color("4a7a9a"))
			v._m.tiled(Art.at("floor_bare"), pts, near, tone.lightened(0.12).darkened(blot + 0.015 * (h % 3)))
		Schools.TRACK:
			v._m.tiled(Art.at("floor_bare"), pts, near, Color("c8664a").darkened(blot * 1.5 + 0.02 * (h % 3)))
		Schools.TURF:                    # 줄지어 깎은 인조 잔디
			v._m.tiled(Art.at("floor_bare"), pts, near, (Color("6faa50") if p.x / 4 % 2 else Color("649c48")).darkened(blot * 1.5 + 0.02 * (h % 3)))
		_:
			v._m.tiled(Art.at("floor_bare"), pts, near, Color("bdb9ae").darkened(0.02 + blot + 0.02 * (h % 3)))
			if (p.x if absi(p.y) % 2 else p.y) % 4 == 0:
				v._m.line(pts[0], pts[1], Color(0.2, 0.2, 0.18, 0.28), 1.2)
	# 승강장의 턱: 앞쪽이 자갈이면 옆면이 보여요
	if what == Stations.PLATFORM:
		for k in 2:
			var c := Vector2i(x, y) + (Vector2i.DOWN if k == 0 else Vector2i.RIGHT)
			var q := Airport.local(one, c)
			if surf(one, q.x, q.y) == Stations.BALLAST:
				var a := pts[3] if k == 0 else pts[2]
				var b := pts[2] if k == 0 else pts[1]
				v._m.poly(PackedVector2Array([a - Vector2(0, 1), b - Vector2(0, 1), b + Vector2(0, 11), a + Vector2(0, 11)]), Color("77736a") if k == 0 else Color("5c5952"))
	return _late(v, x, y, pts, from, h, roofed)


## 바닥 위의 눈과 금, 풀과 그늘
static func _late(v: IsoView, x: int, y: int, pts: PackedVector2Array, from: Vector2, h: int, roofed: bool) -> bool:
	if v.world.season == 3 and not roofed:
		v._m.tiled(Art.at("slush"), pts, from, Color.WHITE)
	elif h % 41 == 0:
		var c := v._iso_t(x + 0.5, y + 0.5)
		v._m.line(c + Vector2(-12, 3), c + Vector2(4, -2), Color(0, 0, 0, 0.3), 1.4)
		v._m.line(c + Vector2(4, -2), c + Vector2(14, 5), Color(0, 0, 0, 0.3), 1.2)
	if v._seen_growth > 0.02 and not roofed:
		v._overgrow(x, y, pts, from, h, "k")
	v._draw_shadow(x, y, pts)
	return true


# ---------------------------------------------------------------- 지붕의 재료

static func _roof(v: IsoView, b: Dictionary, c: Vector2i, uv: Array[Vector2], z: Array[float]) -> void:
	var pts := PackedVector2Array([v._iso_t(c.x, c.y) - Vector2(0, z[0]), v._iso_t(c.x + 1, c.y) - Vector2(0, z[1]), v._iso_t(c.x + 1, c.y + 1) - Vector2(0, z[2]), v._iso_t(c.x, c.y + 1) - Vector2(0, z[3])])
	# 해는 화면의 왼쪽 앞에 있어요: +y로 기운 면이 밝고 +x로 기운 면이 어두워요
	var sy := (z[3] + z[2] - z[0] - z[1]) * 0.5
	var sx := (z[1] + z[2] - z[0] - z[3]) * 0.5
	var lit := clampf((-sy * 0.5 + sx * 0.42) / 60.0, -0.32, 0.16)
	var col := Color(b.get("tint", "8a9094"))
	var h := Region._hash(c.x, c.y)
	var top: String = b.get("top", "lead")
	var u := floori(minf(uv[0].x, uv[2].x))
	var w := floori(minf(uv[0].y, uv[2].y))
	var ridge_u: bool = String(b["roof"]).ends_with("_u")
	var across_x := absf(uv[1].x - uv[0].x) > 0.5      # 화면의 x가 도면의 u인지
	var n := u if ridge_u else w                        # 등마루를 따라 센 칸
	if top == "glass":
		col = col.lerp(Color("d2e6ec"), 0.05 * (h % 5))
		var spot := Region._hash(c.x / 7 + 31, c.y / 7) % 9      # 깨져 나간 자리는 몰려 있어요
		if h % (7 if spot == 0 else 110) == 0:
			col = Color("20292e")
		elif h % 29 == 0:
			col = col.darkened(0.22)
	elif top == "green":
		col = col.darkened(0.05 * (h % 4))
	elif top in ["flat", "tin"]:
		col = col.darkened(0.012 * (h % 4) + 0.03 * ((c.x / 6 + c.y / 6) % 2))
	else:
		col = col.darkened(0.025 * (h % 3))
	col = col.lightened(lit) if lit > 0.0 else col.darkened(-lit)
	if v.world.season == 3 and top != "glass" and absf(sx) + absf(sy) < 60.0:
		col = col.lerp(Color("eef3f8"), 0.5 + 0.4 * v._snowed)
	v._m.poly(pts, col)
	# 등마루를 따라가는 줄(level)과 비탈을 내려가는 줄(slope)
	var level: Array = [pts[0], pts[1]] if across_x == ridge_u else [pts[0], pts[3]]
	var slope: Array = [pts[0], pts[3]] if across_x == ridge_u else [pts[0], pts[1]]
	var far: Array = [pts[1], pts[2]] if across_x == ridge_u else [pts[3], pts[2]]
	match top:
		"glass":
			v._m.line(level[0], level[1], Color(b.get("bone", "e4e9e8")).darkened(0.18), 1.2)
			v._m.line(slope[0], slope[1], Color(b.get("bone", "e4e9e8")), 5.0 if posmod(n, 8) == 0 else 1.2)
		"lead", "copper", "tin", "gold":
			if posmod(n, 2) == 0:
				v._m.line(slope[0], slope[1], col.darkened(0.2), 1.4)
			if posmod(n, 12) == 0:
				v._m.line(slope[0], slope[1], col.lightened(0.16), 2.4)
		"slate":
			v._m.line(level[0], level[1], col.darkened(0.22), 1.3)
			v._m.line((pts[0] + pts[1]) * 0.5, (pts[2] + pts[3]) * 0.5, col.darkened(0.1), 0.8)
		"giwa":
			_tiles(v, b, uv, pts, col, across_x)
		"rebar":                         # 다음 층을 올리려고 빼 둔 철근
			if posmod(u, 4) == 1 and posmod(w, 4) == 1:
				var g := (pts[0] + pts[2]) * 0.5
				for d: Vector2 in [Vector2(-9, 0), Vector2(0, -5), Vector2(9, 0), Vector2(0, 5)]:
					v._m.line(g + d, g + d - Vector2(d.x * -0.15, 34 + h % 9), Color("7a4428"), 2.4)
				v._m.line(g + Vector2(-9, -20), g + Vector2(9, -20), Color("6a3a22"), 1.6)
			elif h % 41 == 0:
				v._m.line(pts[3].lerp(pts[0], 0.4), pts[2].lerp(pts[1], 0.6), Color("c8a468"), 6.0)
		"trash":                         # 다져 쌓은 쓰레기: 봉지와 상자와 천 조각, 가끔 큰 것
			for i in 5:
				var n0 := Region._hash(c.x * 5 + i, c.y * 3 + i * 7)
				var g := pts[0].lerp(pts[1], (n0 % 17) / 17.0).lerp(pts[3].lerp(pts[2], (n0 % 17) / 17.0), (n0 / 17 % 13) / 13.0)
				var w0 := 4.0 + n0 % 9
				var bit: Color = [Color("e6e2d8"), Color("2c2e33"), Color("4a7aa8"), Color("b8503a"), Color("c8a45c"), Color("6a8a5a"), Color("8a8f94"), Color("3a3c42"), Color("d8c8a8")][n0 / 221 % 9]
				v._m.poly(PackedVector2Array([g + Vector2(-w0, 1), g + Vector2(-w0 * 0.3, -w0 * 0.7), g + Vector2(w0, -w0 * 0.3), g + Vector2(w0 * 0.5, w0 * 0.5)]), bit.darkened(clampf(-lit, 0.0, 0.3) + 0.06))
				if i == 0 and n0 % 23 == 0:      # 비죽 솟은 냉장고나 매트리스
					v._m.poly(PackedVector2Array([g + Vector2(-12, 4), g + Vector2(4, 10), g + Vector2(10, -22), g + Vector2(-6, -28)]), bit.lightened(0.12))
					v._m.poly(PackedVector2Array([g + Vector2(4, 10), g + Vector2(14, 4), g + Vector2(20, -26), g + Vector2(10, -22)]), bit.darkened(0.25))
		"sludge":                        # 하수처리장의 갈색 물: 거품과 물결
			v._m.line(pts[0].lerp(pts[3], 0.3), pts[1].lerp(pts[2], 0.3), col.lightened(0.09), 2.0)
			for i in h % 4:
				var g := pts[0].lerp(pts[2], (h >> i * 2) % 9 / 9.0) + Vector2((h >> i * 3) % 31 - 15, 0)
				v._m.circle(g, 2.0 + (h >> i) % 3, Color("b8a888", 0.8))
			if h % 37 == 0:
				v._m.poly(PackedVector2Array([pts[0].lerp(pts[2], 0.2), pts[1].lerp(pts[3], 0.3), pts[2].lerp(pts[0], 0.25), pts[3].lerp(pts[1], 0.3)]), Color("cfc4a8", 0.7))
		"sod":                           # 흙을 덮고 씨를 뿌린 산
			for i in 2:
				var n0 := Region._hash(c.x * 3 + i, c.y * 5 + i)
				var g := pts[0].lerp(pts[2], (n0 % 11) / 11.0) + Vector2(n0 % 23 - 11, 0)
				v._m.line(g, g + Vector2(-2, -7), col.lightened(0.16), 2.0)
				v._m.line(g + Vector2(3, 1), g + Vector2(5, -6), col.darkened(0.2), 2.0)
		"rafters":                       # 덮지 않은 서까래와 도리
			v._m.line(slope[0], slope[1], Color("d8b078") if b["skin"] == "studs" else Color("b8502e"), 8.0)
			if h % 3:
				v._m.line(level[0], level[1], Color("c09860") if b["skin"] == "studs" else Color("8a3a22"), 3.0)
		"tile":
			for i in 3:
				var k := (i + 0.5) / 3.0
				v._m.line((level[0] as Vector2).lerp(level[1], k), (slope[1] as Vector2).lerp(far[1], k), col.darkened(0.3) if i % 2 else col.lightened(0.12), 2.2)
		"decks":                         # 주차 빌딩의 옥상: 흰 줄과 두고 간 차 몇 대
			if posmod(u, 4) == 0 and posmod(w, 16) in [1, 2, 3, 4, 5, 11, 12, 13, 14, 15]:
				v._m.line(pts[0], pts[3] if across_x else pts[1], Color("dfe0da", 0.75), 2.4)
			if posmod(u, 4) == 2 and posmod(w, 16) in [3, 13] and Region._hash(u, w) % 3 == 0:
				var g := pts[0]
				var paint: Color = [Color("b8bcc0"), Color("8a2f2a"), Color("2f4a6a"), Color("e8e6de"), Color("3a3c40")][Region._hash(u, w) / 3 % 5]
				var s := Vector2(1, 1) if not across_x else Vector2(-1, 1)      # 차의 앞뒤가 화면에서 가는 쪽
				var f := Vector2(32, 16) * s * 1.9
				var side := Vector2(32, 16) * Vector2(-s.x, 1) * 0.82
				v._m.poly(PackedVector2Array([g - f - side, g + f - side, g + f + side, g - f + side]), Color(0, 0, 0, 0.3))
				for e: Array in [[1.0, 1.0, 4.0, 24.0, paint], [0.52, 0.86, 24.0, 42.0, Color("22303a")]]:
					var q := PackedVector2Array([g - f * e[0] - side * e[1], g + f * e[0] - side * e[1], g + f * e[0] + side * e[1], g - f * e[0] + side * e[1]])
					for i in 4:
						var a := q[i]
						var b0 := q[(i + 1) % 4]
						if (a + b0).y * 0.5 > g.y:
							v._m.poly(PackedVector2Array([a - Vector2(0, e[2]), b0 - Vector2(0, e[2]), b0 - Vector2(0, e[3]), a - Vector2(0, e[3])]), (e[4] as Color).darkened(0.1 if a.x + b0.x < g.x * 2.0 else 0.28))
					for i in 4:
						q[i] -= Vector2(0, e[3])
					v._m.poly(q, (e[4] as Color).lightened(0.12) if e[1] == 1.0 else paint)
		"flat":
			if h % 97 == 0:                  # 환기통
				var g := (pts[0] + pts[2]) * 0.5
				v._m.poly(PackedVector2Array([g + Vector2(-13, 0), g + Vector2(0, 7), g + Vector2(0, -14), g + Vector2(-13, -21)]), Color("a7adae"))
				v._m.poly(PackedVector2Array([g + Vector2(0, 7), g + Vector2(13, 0), g + Vector2(13, -21), g + Vector2(0, -14)]), Color("7f8688"))
				v._m.poly(PackedVector2Array([g + Vector2(-13, -21), g + Vector2(0, -14), g + Vector2(13, -21), g + Vector2(0, -28)]), Color("c5cacb"))


## 기와 한 칸: 골을 따라 볼록한 수키와 세 줄, 겹친 이음매, 처마 끝의 막새, 회를 바른 굵은 용마루와 귀마루
static func _tiles(v: IsoView, b: Dictionary, uv: Array[Vector2], pts: PackedVector2Array, col: Color, across_x: bool) -> void:
	var r: Rect2i = b["r"]
	var at := (uv[0] + uv[2]) * 0.5
	var du := minf(at.x - r.position.x, r.end.x - at.x)
	var dv := minf(at.y - r.position.y, r.end.y - at.y)
	var down_y := (dv < du) == across_x      # 골이 화면의 y를 따라 내려가는지
	var a: Array = [pts[0], pts[1], pts[3], pts[2]] if down_y else [pts[0], pts[3], pts[1], pts[2]]
	for i in 3:
		var k := i / 3.0
		v._m.line((a[0] as Vector2).lerp(a[1], k), (a[2] as Vector2).lerp(a[3], k), col.darkened(0.42), 3.2)
		k += 1.0 / 6.0
		var p: Vector2 = (a[0] as Vector2).lerp(a[1], k)
		var q: Vector2 = (a[2] as Vector2).lerp(a[3], k)
		v._m.line(p, q, col.lightened(0.1), 5.0)
		v._m.line(p + Vector2(0, -1.2), q + Vector2(0, -1.2), col.lightened(0.3), 1.5)
	for i in 2:
		var k := i * 0.5
		v._m.line((a[0] as Vector2).lerp(a[2], k), (a[1] as Vector2).lerp(a[3], k), Color(0.05, 0.06, 0.08, 0.34), 1.3)
	var d := minf(du, dv)
	if d < 1.0:                          # 막새: 처마의 끝에 늘어선 둥근 기와
		var u_side := du < dv
		var low := (at.x - r.position.x < 1.0) if u_side else (at.y - r.position.y < 1.0)
		var rim: Array[int] = []
		for i in 4:
			var far := (uv[i].x if u_side else uv[i].y) - float((r.position.x if low else r.end.x) if u_side else (r.position.y if low else r.end.y))
			if absf(far) < 0.1:
				rim.append(i)
		if rim.size() == 2:
			for i in 3:
				var e := pts[rim[0]].lerp(pts[rim[1]], (i + 0.5) / 3.0)
				v._m.circle(e + Vector2(0, 1), 4.0, col.darkened(0.35))
				v._m.circle(e + Vector2(0, 1), 2.7, Color("b4bab8"))
	var bone := col.lightened(0.16)
	var lime := Color("e6e2d4")
	var half := mini(r.size.x, r.size.y) * 0.5
	if absf(du - dv) < 0.1:              # 귀마루: 귀에서 용마루까지
		var out := 0
		for i in 4:
			var near := minf(uv[i].x - r.position.x, r.end.x - uv[i].x) + minf(uv[i].y - r.position.y, r.end.y - uv[i].y)
			if near < minf(uv[out].x - r.position.x, r.end.x - uv[out].x) + minf(uv[out].y - r.position.y, r.end.y - uv[out].y):
				out = i
		var p := pts[out] - Vector2(0, 3)
		var q := pts[(out + 2) % 4] - Vector2(0, 3)
		v._m.line(p + Vector2(0, 5), q + Vector2(0, 5), col.darkened(0.45), 9.0)
		v._m.line(p, q, bone, 8.0)
		v._m.line(p + Vector2(0, 2), q + Vector2(0, 2), lime, 2.0)
		if d < 1.0:                      # 귀 끝에 앉은 잡상
			for i in 3:
				var g := p.lerp(q, 0.12 + i * 0.36) - Vector2(0, 4)
				v._m.poly(PackedVector2Array([g + Vector2(-3, 0), g + Vector2(-2, -9), g + Vector2(2, -10), g + Vector2(3, 0)]), col.darkened(0.2))
	if d > half - 1.0:                   # 용마루
		var top: Array[int] = []
		var flat_u := r.size.x >= r.size.y
		for i in 4:
			if absf((uv[i].y - r.position.y if flat_u else uv[i].x - r.position.x) - half) < 0.1:
				top.append(i)
		if top.size() == 2:
			var p := pts[top[0]] - Vector2(0, 7)
			var q := pts[top[1]] - Vector2(0, 7)
			v._m.line(p + Vector2(0, 7), q + Vector2(0, 7), col.darkened(0.45), 8.0)
			v._m.line(p, q, bone, 12.0)
			v._m.line(p + Vector2(0, 3), q + Vector2(0, 3), lime, 2.4)
			v._m.line(p - Vector2(0, 5), q - Vector2(0, 5), col.lightened(0.34), 2.0)
			for i in 2:                  # 끝에 세운 망새
				var g := uv[top[i]]
				var end := minf(g.x - r.position.x, r.end.x - g.x) if flat_u else minf(g.y - r.position.y, r.end.y - g.y)
				if absf(end - half) < 0.1:
					var e := pts[top[i]] - Vector2(0, 8)
					var away := (e - (pts[top[1 - i]] - Vector2(0, 8))).normalized()
					v._m.poly(PackedVector2Array([e - away * 12.0 + Vector2(0, 4), e + away * 5.0 + Vector2(0, 6), e + away * 12.0 - Vector2(0, 15), e + away * 3.0 - Vector2(0, 25), e - away * 6.0 - Vector2(0, 9)]), bone)
					v._m.line(e + away * 10.0 - Vector2(0, 14), e - Vector2(0, 2), lime, 2.0)


# ---------------------------------------------------------------- 벽의 생김새

## 벽 한 칸. at = 도면에서의 쪽, p, q = 화면에서 왼쪽 아래와 오른쪽 아래, low, up = 왼쪽과 오른쪽 끝의 아래와 위 높이
static func _wall(v: IsoView, b: Dictionary, at: String, p: Vector2, q: Vector2, a: Vector2, e: Vector2, low: Vector2, up: Vector2, k: int, door: bool) -> void:
	var r: Rect2i = b["r"]
	var flat_side := at in ["n", "s"]
	var s0 := (a.x - r.position.x) if flat_side else (a.y - r.position.y)
	var s1 := (e.x - r.position.x) if flat_side else (e.y - r.position.y)
	var long := float(r.size.x if flat_side else r.size.y)
	var how: Array = b.get("face", {}).get(at, [])
	var style: String = how[0] if not how.is_empty() else (b["skin"] if gate_of(b, at) == 0.0 else "fan")
	var tone: Array = how[1] if how.size() > 1 else b["tone"]
	var dim := 0.0 if k == 0 else 0.17
	var quad := func(k0: float, k1: float, z0: float, z1: float, col: Color) -> void:
		var t0 := lerpf(up.x, up.y, k0)
		var t1 := lerpf(up.x, up.y, k1)
		var l0 := lerpf(low.x, low.y, k0)
		var l1 := lerpf(low.x, low.y, k1)
		if z0 >= maxf(t0, t1) or z1 <= minf(l0, l1):
			return
		var x0 := p.lerp(q, k0)
		var x1 := p.lerp(q, k1)
		v._m.poly(PackedVector2Array([x0 - Vector2(0, clampf(z1, l0, t0)), x1 - Vector2(0, clampf(z1, l1, t1)), x1 - Vector2(0, clampf(z0, l1, t1)), x0 - Vector2(0, clampf(z0, l0, t0))]), col.darkened(dim))
	var z: float = b["z"] if gate_of(b, at) == 0.0 else maxf(up.x, up.y)
	skin(style, quad, s0, s1, long, gate_of(b, at), z, maxf(up.x, up.y), Color(tone[0]), Color(tone[1]), Color(b.get("glow", "e8c878")))
	if door:                              # 열린 채 멈춘 문
		var tall := 126.0 if style == "bays" else 96.0
		quad.call(0.0, 1.0, 0.0, tall, Color("141a1e"))
		quad.call(0.0, 1.0, tall, tall + 12.0, Color(tone[0]).lightened(0.2))


static func gate_of(b: Dictionary, at: String) -> float:
	return float(b["gate"]) if at in String(b.get("open", "")) else 0.0


## 아치 창이 늘어선 벽. bay = 창 사이, wide = 창의 폭의 절반, foot = 창턱, spring = 아치가 시작하는 높이, rise = 아치의 높이
static func arches(quad: Callable, s0: float, s1: float, long: float, bay: float, wide: float, foot: float, spring: float, rise: float, sharp: bool, frame: Color, pane: Color) -> void:
	var n := maxf(1.0, floorf(long / bay))
	var step := long / n                  # 창이 벽의 가운데에 맞게
	Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:
		var x := fposmod((i + 0.5) * 0.25, step) - step * 0.5
		var no := floori((i + 0.5) * 0.25 / step)
		var g := absf(x) / (wide + 0.45)
		if g < 1.0:
			var up := rise * (1.0 - pow(g, 1.5)) * 1.25 if sharp else rise * sqrt(1.0 - g * g)
			quad.call(x0, x1, foot - 8.0, spring + up + 8.0, frame)
		g = absf(x) / wide
		if g >= 1.0:
			return
		var up := rise * (1.0 - pow(g, 1.5)) * 1.25 if sharp else rise * sqrt(1.0 - g * g)
		quad.call(x0, x1, foot, spring + up, pane.lerp(Color("a9c6cf"), 0.05 * posmod(no * 5 + i / 3, 6)))
		if posmod(i, 4) == 0 and wide > 1.2:
			quad.call(x0, lerpf(x0, x1, 0.4), foot, spring + up, frame.darkened(0.25))
		var z := foot + 44.0
		while z < spring + up - 10.0:
			quad.call(x0, x1, z, z + 3.0, frame.darkened(0.25))
			z += 44.0)


## s0, s1 = 벽을 따라 잰 자리, long = 벽의 길이, z0 = 벽이 시작하는 높이, z = 처마, top = 이 칸의 꼭대기. a, b = 색 둘
static func skin(style: String, quad: Callable, s0: float, s1: float, long: float, z0: float, z: float, top: float, a: Color, b: Color, glow: Color) -> void:
	match style:
		"fan":                          # 둥근 지붕의 끝을 막은 유리: 쇠살이 부챗살처럼
			quad.call(0.0, 1.0, z0, top, b)
			Venue._each(s0, s1, 1.0, 0.92, func(x0: float, x1: float, i: int) -> void:
				var y := z0 + 6.0
				var r := 0
				while y < top:
					if Region._hash(i, r) % 19:
						quad.call(x0, x1, y, y + 33.0, b.lerp(Color("b4ced6"), 0.18 + 0.09 * posmod(i * 5 + r * 3, 6)))
					y += 36.0
					r += 1)
			Venue._each(s0, s1, 6.0, 0.4, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a))
			quad.call(0.0, 1.0, top - 16.0, top, a.lightened(0.12))
			quad.call(0.0, 1.0, z0, z0 + 16.0, a)
			quad.call(0.0, 1.0, z0 + 16.0, z0 + 19.0, a.lightened(0.3))
			quad.call(0.0, 1.0, z0 + (z - z0) * 0.45, z0 + (z - z0) * 0.45 + 8.0, a)
		"palace":                       # 잘 다듬은 돌: 높은 아치 창과 납작기둥, 굵은 처마
			quad.call(0.0, 1.0, z0, top, a)
			for r in 4:
				quad.call(0.0, 1.0, z0 + 20.0 + r * 18.0, z0 + 22.0 + r * 18.0, a.darkened(0.18))
			quad.call(0.0, 1.0, z0, z0 + 14.0, a.darkened(0.25))
			arches(quad, s0, s1, long, 9.0, 2.7, z0 + 96.0, z * 0.6, z * 0.12, false, a.lightened(0.16), b)
			var n := maxf(1.0, floorf(long / 9.0))
			var step := long / n
			Venue._each(s0, s1, step, 0.55, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 84.0, z - 44.0, a.lightened(0.12)))
			Venue._each(s0 + 0.55, s1 + 0.55, step, 0.55, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 84.0, z - 44.0, a.darkened(0.1)))
			quad.call(0.0, 1.0, z0 + 82.0, z0 + 90.0, a.lightened(0.2))
			quad.call(0.0, 1.0, z - 44.0, z - 34.0, a.lightened(0.2))
			Venue._each(s0, s1, 1.0, 0.55, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z - 20.0, z - 11.0, a.darkened(0.3)))
			quad.call(0.0, 1.0, z - 11.0, z, a.lightened(0.24))
			if top > z:                     # 처마 위의 박공
				quad.call(0.0, 1.0, top - 14.0, top, a.lightened(0.24))
		"great":                        # 정면 한가운데의 커다란 창: 지붕의 곡선을 그대로 따라가요
			quad.call(0.0, 1.0, z0, top, a)
			quad.call(0.0, 1.0, z0, z0 + 14.0, a.darkened(0.25))
			for r in 5:
				quad.call(0.0, 1.0, z0 + 20.0 + r * 24.0, z0 + 22.0 + r * 24.0, a.darkened(0.16))
			arches(quad, s0, s1, long, 6.0, 2.0, z0 + 20.0, z0 + 84.0, 26.0, false, a.lightened(0.2), b)
			quad.call(0.0, 1.0, z0 + 128.0, z0 + 138.0, a.lightened(0.22))
			quad.call(0.0, 1.0, z0 + 138.0, z0 + 141.0, a.darkened(0.25))
			Venue._each(s0, s1, 0.5, 0.5, func(x0: float, x1: float, i: int) -> void:
				var x := absf((i + 0.5) * 0.5 - long * 0.5) / long
				if x > 0.36:
					return
				quad.call(x0, x1, z0 + 236.0, top - 40.0, a.lightened(0.24))
				if x > 0.335:
					return
				quad.call(x0, x1, z0 + 246.0, top - 54.0, b)
				var y := z0 + 250.0
				var r := 0
				while y < top - 60.0:
					quad.call(x0, x1, y, minf(y + 27.0, top - 56.0), b.lerp(Color("b4ced6"), 0.16 + 0.08 * posmod((i / 3) * 5 + r * 3, 6)))
					y += 31.0
					r += 1
				if posmod(i, 3) == 0:
					quad.call(x0, lerpf(x0, x1, 0.45), z0 + 246.0, top - 54.0, a.darkened(0.45))
				if posmod(i, 18) == 0:
					quad.call(x0, x1, z0 + 240.0, top - 48.0, a.lightened(0.12)))
			for d: float in [0.04, 0.4, 0.565, 0.925]:      # 창 양옆의 굵은 기둥
				if d > 0.36 and d < 0.6:
					continue
				Venue._each(s0 - d * long, s1 - d * long, long * 4.0, 1.4, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 141.0, top - 22.0, a.lightened(0.14)))
			quad.call(0.0, 1.0, top - 22.0, top - 14.0, a.darkened(0.2))
			quad.call(0.0, 1.0, top - 14.0, top, a.lightened(0.26))
		"gothic":                       # 붉은 벽돌에 하얀 돌띠, 뾰족한 창이 층마다
			quad.call(0.0, 1.0, z0, top, a)
			for r in int(z / 16.0) + 1:
				quad.call(0.0, 1.0, z0 + r * 16.0, z0 + r * 16.0 + 1.2, a.darkened(0.14))
			quad.call(0.0, 1.0, z0, z0 + 16.0, b.lightened(0.1))
			arches(quad, s0, s1, long, 6.0, 1.7, z0 + 22.0, z0 + 84.0, 34.0, true, Color("d8c8a4"), b)
			var rows := maxi(1, int((z - 150.0) / 92.0))
			for r in rows:
				var y := z0 + 150.0 + r * 92.0
				quad.call(0.0, 1.0, y - 14.0, y - 8.0, Color("d8c8a4"))
				arches(quad, s0, s1, long, 3.0, 0.8, y, y + 42.0, 20.0, true, Color("d8c8a4"), b)
			quad.call(0.0, 1.0, z - 22.0, z - 16.0, Color("d8c8a4"))
			Venue._each(s0, s1, 0.8, 0.4, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z - 12.0, z - 4.0, a.darkened(0.35)))
			quad.call(0.0, 1.0, z - 4.0, z, Color("e2d6b8"))
		"arcade":                       # 벽돌 기둥 사이의 넓은 아치 (열차 집의 옆벽)
			quad.call(0.0, 1.0, z0, top, a)
			for r in int(z / 16.0) + 1:
				quad.call(0.0, 1.0, z0 + r * 16.0, z0 + r * 16.0 + 1.2, a.darkened(0.14))
			arches(quad, s0, s1, long, 8.0, 3.0, z0 + 30.0, z * 0.6, z * 0.22, false, a.lightened(0.22), b)
			quad.call(0.0, 1.0, z - 14.0, z, a.lightened(0.28))
		"tower":                        # 탑: 모서리의 굵은 돌과 좁고 긴 창
			quad.call(0.0, 1.0, z0, top, a)
			var y := z0
			var r := 0
			while y < z:
				Venue._each(s0, s1, long, 1.0 if r % 2 else 0.6, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, y, y + 20.0, a.lightened(0.2)))
				Venue._each(s0 + (1.0 if r % 2 else 0.6), s1 + (1.0 if r % 2 else 0.6), long, 1.0 if r % 2 else 0.6, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, y, y + 20.0, a.lightened(0.2)))
				y += 24.0
				r += 1
			for i in int((z - 90.0) / 120.0):
				arches(quad, s0, s1, long, long * 0.5, 0.5, z0 + 40.0 + i * 120.0, z0 + 96.0 + i * 120.0, 14.0, true, a.lightened(0.24), b)
			arches(quad, s0, s1, long, long * 0.5, long * 0.16, z - 86.0, z - 40.0, 18.0, true, a.lightened(0.24), Color("14181a"))
			quad.call(0.0, 1.0, z - 104.0, z - 96.0, a.lightened(0.24))
			quad.call(0.0, 1.0, z - 9.0, z, a.lightened(0.3))
		"deco":                         # 곧은 줄이 치솟는 돌과 좁은 유리
			quad.call(0.0, 1.0, z0, top, a)
			var n := maxf(1.0, roundf(long / 4.0))
			var step := long / n
			Venue._each(s0, s1, step, step * 0.42, func(x0: float, x1: float, i: int) -> void:
				quad.call(x0, x1, z0 + 24.0, top - 46.0, b)
				var y := z0 + 30.0
				while y < top - 56.0:
					quad.call(x0, x1, y, y + 30.0, b.lerp(glow, 0.1 + 0.07 * posmod(i * 3 + int(y / 38.0), 4)))
					y += 38.0)
			Venue._each(s0 + step * 0.34, s1 + step * 0.34, step, 0.3, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a.lightened(0.2)))
			for i in 3:
				quad.call(0.0, 1.0, top - 34.0 + i * 11.0, top - 28.0 + i * 11.0, glow.darkened(0.15))
		"plaster":                      # 흰 회벽과 나무 기둥, 살창
			quad.call(0.0, 1.0, z0, top, a)
			quad.call(0.0, 1.0, z0, z0 + 22.0, Color("9a968c"))
			Venue._each(s0, s1, 5.0, 0.5, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, z, b))
			Venue._each(s0 - 1.1, s1 - 1.1, 5.0, 3.3, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 40.0, z - 44.0, Color("e8dcc0")))
			Venue._each(s0 - 1.1, s1 - 1.1, 0.55, 0.1, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 40.0, z - 44.0, b.darkened(0.1)))
			for i in 4:
				quad.call(0.0, 1.0, z0 + 40.0 + (z - 84.0 - z0) * i / 3.0, z0 + 44.0 + (z - 84.0 - z0) * i / 3.0, b)
			quad.call(0.0, 1.0, z - 34.0, z - 22.0, b)
			Venue._each(s0, s1, 1.6, 0.8, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, z - 22.0, z - 4.0, [Color("2f7f6c"), Color("c04a34"), Color("d8a83c")][posmod(i, 3)]))
			quad.call(0.0, 1.0, z - 5.0, z, b.darkened(0.2))
		"grid":                         # 유리와 얇은 쇠틀의 반듯한 격자 (요즘 역)
			quad.call(0.0, 1.0, z0, top, b)
			Venue._each(s0, s1, 2.0, 1.88, func(x0: float, x1: float, i: int) -> void:
				var y := z0 + 6.0
				var r := 0
				while y < top:
					quad.call(x0, x1, y, y + 41.0, b.lerp(Color("bcd6de"), 0.12 + 0.08 * posmod(i * 5 + r * 3, 7)))
					y += 44.0
					r += 1)
			Venue._each(s0, s1, 12.0, 0.5, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a))
			quad.call(0.0, 1.0, z0, z0 + 10.0, a.darkened(0.2))
			quad.call(0.0, 1.0, top - 12.0, top, a)
		"bays":                         # 차고: 벽돌 기둥 사이의 말아 올리는 문. b = 문의 색
			quad.call(0.0, 1.0, z0, top, a)
			Venue._each(s0 - 1.0, s1 - 1.0, 6.0, 4.0, func(x0: float, x1: float, _i: int) -> void:
				quad.call(x0, x1, z0, 126.0, b)
				for i in 6:
					quad.call(x0, x1, 20.0 * i, 20.0 * i + 2.0, b.darkened(0.3))
				quad.call(x0, x1, 126.0, 134.0, a.lightened(0.25)))
			Venue._each(s0 - 1.4, s1 - 1.4, 6.0, 3.2, func(x0: float, x1: float, _i: int) -> void:
				quad.call(x0, x1, 64.0, 78.0, b.lerp(Color("bcd6de"), 0.6)))
			quad.call(0.0, 1.0, top - 12.0, top, a.lightened(0.24))
		"burnt":                        # 불을 질러 연습하던 콘크리트 탑: 그을음이 번진 창구멍
			quad.call(0.0, 1.0, z0, top, a)
			Venue._each(s0 - 0.8, s1 - 0.8, 3.0, 1.6, func(x0: float, x1: float, i: int) -> void:
				var y := z0 + 26.0
				while y < top - 50.0:
					quad.call(x0, x1, y + 40.0, y + 74.0 + 12.0 * posmod(i * 7 + int(y), 3), a.darkened(0.45))
					quad.call(x0, x1, y, y + 46.0, b)
					y += 100.0)
			Venue._each(s0, s1, 0.5, 0.5, func(x0: float, x1: float, i: int) -> void:
				if Region._hash(i, int(z)) % 5 < 2:
					quad.call(x0, x1, z0, z0 + 20.0 + Region._hash(i, 3) % 50, a.darkened(0.25)))
			quad.call(0.0, 1.0, top - 8.0, top, a.lightened(0.15))
		"brutal":                       # 거푸집 자국이 남은 콘크리트와 깊이 박힌 가로창
			quad.call(0.0, 1.0, z0, top, a)
			var y := z0 + 34.0
			while y < top - 60.0:
				quad.call(0.0, 1.0, y - 5.0, y, a.darkened(0.3))
				Venue._each(s0, s1, 4.0, 3.5, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, y, y + 46.0, b.lerp(Color("9fb8c0"), 0.06 + 0.07 * posmod(i * 5 + int(y / 90.0) * 3, 5))))
				quad.call(0.0, 1.0, y + 46.0, y + 52.0, a.lightened(0.14))
				y += 92.0
			Venue._each(s0, s1, 4.0, 0.12, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a.darkened(0.14)))
			quad.call(0.0, 1.0, top - 26.0, top, a.lightened(0.08))
		"park", "parkv":                # 주차 빌딩: 층마다 낮은 난간과 뚫린 틈, 그 안에 선 차들의 지붕
			quad.call(0.0, 1.0, z0, top, Color("1d2023"))
			var y := z0
			var n := 0
			while y < top - 8.0:
				var no := n
				Venue._each(s0, s1, 3.4, 2.9, func(x0: float, x1: float, i: int) -> void:
					var h := Region._hash(i * 7 + no, no * 13 + int(long))
					if h % 5 < 3:
						var c: Color = [Color("b8bcc0"), Color("8a2f2a"), Color("2f4a6a"), Color("d8d6ce"), Color("4a4c50"), Color("6a7a5a")][h / 5 % 6]
						quad.call(x0, x1, y + 34.0, y + 52.0, c.darkened(0.3))
						quad.call(lerpf(x0, x1, 0.18), lerpf(x0, x1, 0.82), y + 52.0, y + 64.0, Color("3a4a54")))
				quad.call(0.0, 1.0, y + 82.0, y + 92.0, a.darkened(0.22))
				quad.call(0.0, 1.0, y, y + 34.0, a)
				quad.call(0.0, 1.0, y + 27.0, y + 34.0, b)
				y += 92.0
				n += 1
			Venue._each(s0, s1, 7.0, 0.7, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a.lightened(0.05)))
			quad.call(0.0, 1.0, top - 30.0, top, a)
			quad.call(0.0, 1.0, top - 8.0, top, b)
			if style == "parkv":                # 난간마다 늘어뜨린 덩굴
				Venue._each(s0, s1, 0.5, 0.44, func(x0: float, x1: float, i: int) -> void:
					var h := Region._hash(i, int(long))
					for f in int((top - z0) / 92.0) + 1:
						var up := z0 + f * 92.0 + 34.0
						if (h >> f) % 4 != 0:
							quad.call(x0, x1, up - 18.0 - (h >> f + 3) % 44, up + 4.0, [Color("4f7a34"), Color("5f8f3c"), Color("3f6a2c")][(h >> f) % 3]))
		"helix":                        # 빙빙 돌아 오르는 진입로를 두른 탑
			quad.call(0.0, 1.0, z0, top, Color("24272a"))
			var y := z0 - 92.0
			while y < top:
				for i in 4:
					var u0 := i / 4.0
					var lift := lerpf(s0, s1, u0 + 0.125) / maxf(1.0, long) * 46.0
					quad.call(u0, u0 + 0.25, y + lift, y + lift + 40.0, a.lightened(0.06))
					quad.call(u0, u0 + 0.25, y + lift + 32.0, y + lift + 40.0, b)
				y += 92.0
			quad.call(0.0, 1.0, top - 26.0, top, a)
		"planks":                       # 가로로 댄 널빤지와 흰 창틀
			quad.call(0.0, 1.0, z0, top, a)
			var y := z0
			while y < top:
				quad.call(0.0, 1.0, y, y + 1.4, a.darkened(0.16))
				y += 9.0
			var rows := maxi(1, int((z - 20.0) / 96.0))
			for r in rows:
				arches(quad, s0, s1, long, 4.0, 0.9, z0 + 36.0 + r * 96.0, z0 + 84.0 + r * 96.0, 2.0, false, Color("f4f0e4"), b)
			quad.call(0.0, 1.0, z0, z0 + 14.0, a.darkened(0.35))
			quad.call(0.0, 1.0, top - 9.0, top, Color("f4f0e4"))
		"timberframe":                  # 흰 벽에 짙은 나무를 엇갈려 댄 집
			quad.call(0.0, 1.0, z0, top, a)
			quad.call(0.0, 1.0, z0, z0 + 26.0, Color("8c857a"))
			var rows := maxi(1, int(z / 100.0))
			for r in rows:
				arches(quad, s0, s1, long, 4.0, 0.8, z0 + 40.0 + r * 100.0, z0 + 80.0 + r * 100.0, 2.0, false, b, Color("2f3a40"))
				quad.call(0.0, 1.0, z0 + 100.0 + r * 100.0, z0 + 109.0 + r * 100.0, b)
			Venue._each(s0, s1, 2.0, 0.3, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 26.0, top, b))
			Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:
				var x := posmod(i, 32)
				if x < 8:
					for r in rows + 1:
						quad.call(x0, x1, z0 + 28.0 + r * 100.0 + x * 8.4, z0 + 40.0 + r * 100.0 + x * 8.4, b))
			quad.call(0.0, 1.0, top - 8.0, top, b)
		"plaster2":                     # 바닷가의 파스텔 회벽: 둥근 모서리의 긴 창과 색 띠
			quad.call(0.0, 1.0, z0, top, a)
			var y := z0 + 44.0
			while y < top - 40.0:
				Venue._each(s0 - 0.6, s1 - 0.6, 5.0, 3.8, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, y, y + 40.0, b.lerp(Color("bfe0e4"), 0.2 + 0.1 * posmod(i, 4))))
				quad.call(0.0, 1.0, y + 50.0, y + 57.0, glow)
				y += 96.0
			quad.call(0.0, 1.0, z0, z0 + 18.0, b)
			quad.call(0.0, 1.0, top - 12.0, top, Color("fff6ea"))
		"ribs2":                        # 세로로 내리그은 판
			quad.call(0.0, 1.0, z0, top, a)
			Venue._each(s0, s1, 1.2, 0.5, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top - 14.0, b))
			quad.call(0.0, 1.0, top - 14.0, top, a.lightened(0.2))
		"slits":                        # 감옥: 콘크리트에 좁고 긴 창살 창
			quad.call(0.0, 1.0, z0, top, a)
			Venue._each(s0, s1, 8.0, 0.16, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, top, a.darkened(0.2)))
			var y := z0 + 40.0
			while y < z - 40.0:
				Venue._each(s0 - 0.8, s1 - 0.8, 2.0, 0.5, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, y - 3.0, y + 45.0, a.lightened(0.14))
					quad.call(x0, x1, y, y + 42.0, b)
					quad.call(lerpf(x0, x1, 0.4), lerpf(x0, x1, 0.6), y, y + 42.0, Color("7d8586")))
				quad.call(0.0, 1.0, y + 60.0, y + 64.0, a.darkened(0.14))
				y += 92.0
			quad.call(0.0, 1.0, z0, z0 + 16.0, a.darkened(0.25))
			quad.call(0.0, 1.0, top - 9.0, top, a.lightened(0.16))
		"watch":                        # 망루: 통짜 콘크리트 위에 빙 두른 유리와 난간
			quad.call(0.0, 1.0, z0, top, a)
			var y := z0 + 36.0
			while y < z:
				quad.call(0.0, 1.0, y, y + 2.0, a.darkened(0.14))
				y += 36.0
			Venue._each(s0 - long * 0.5 + 0.35, s1 - long * 0.5 + 0.35, 200.0, 0.7, func(x0: float, x1: float, _i: int) -> void:
				var k := z0 + 50.0
				while k < z - 170.0:
					quad.call(x0, x1, k, k + 40.0, b)
					k += 110.0)
			quad.call(0.0, 1.0, z - 104.0, z - 92.0, a.lightened(0.2))
			quad.call(0.0, 1.0, z - 92.0, z - 18.0, b)
			Venue._each(s0, s1, 2.0, 1.86, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, z - 88.0, z - 22.0, b.lerp(Color("bcd6de"), 0.3 + 0.08 * posmod(i * 3, 5))))
			quad.call(0.0, 1.0, z - 72.0, z - 68.0, Color("4a5054"))
			quad.call(0.0, 1.0, z - 18.0, top, a.lightened(0.12))
		"frame", "frameold":            # 짓다 만 콘크리트 뼈대: 층마다 슬래브와 기둥, 군데군데 벽돌, 비계와 그물. frameold는 이끼와 낙서
			quad.call(0.0, 1.0, z0, top, Color("35322d"))
			var old := style == "frameold"
			var many := maxi(1, roundi(z / 88.0))
			var tall := z / many
			for i in many:
				var y := i * tall
				quad.call(0.0, 1.0, y, y + tall * 0.3, Color("4c473f"))            # 안쪽 바닥에 드는 빛
				quad.call(0.0, 1.0, y + tall * 0.3, y + tall * 0.52, Color("413d36"))
				Venue._each(s0, s1, 4.0, 3.9, func(x0: float, x1: float, no: int) -> void:
					var pick := Region._hash(no * 7 + i * 13, int(long) + i * 3) % 10
					if pick < (5 if old else 3) - i / 3:
						var up := tall if pick < 2 else tall * 0.42
						quad.call(x0, x1, y, y + up, b)
						for j in 4:
							quad.call(x0, x1, y + (j + 0.5) * up * 0.25, y + (j + 0.5) * up * 0.25 + 1.6, b.darkened(0.22))
						if old and i == 0 and pick < 3:
							quad.call(lerpf(x0, x1, 0.15), lerpf(x0, x1, 0.85), 18.0, 46.0, [Color("c84a6a"), Color("3a8ab0"), Color("d8a03a")][no % 3 if no >= 0 else 0]))
				Venue._each(s0, s1, 4.0, 0.62, func(x0: float, x1: float, _no: int) -> void: quad.call(x0, x1, y, y + tall, a.darkened(0.06)))
				quad.call(0.0, 1.0, y + tall - 12.0, y + tall, a.lightened(0.08))
				quad.call(0.0, 1.0, y + tall - 14.0, y + tall - 12.0, Color("2a2722"))
			if old:                            # 빗물 자국과 타고 오르는 덩굴
				Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, no: int) -> void:
					var spot := floori(no / 26.0)
					if Region._hash(spot + 3, int(long)) % 5 > 2:
						return
					var off := absf(posmod(no, 26) - 13.0) / 13.0
					var up := (80.0 + Region._hash(spot, 11) % 190) * sqrt(maxf(0.0, 1.0 - off * off)) + Region._hash(no, 5) % 46 - 20.0
					if up > 4.0:
						quad.call(x0, x1, z0, up, Color("48623a").darkened(0.07 * (Region._hash(no, 9) % 4)))
						quad.call(x0, x1, up * 0.55, up * 0.55 + 9.0, Color("6a8648")))
			elif long > 18.0:                   # 비계와 푸른 그물은 벽의 한쪽에만
				var edge := long * 0.36
				Venue._each(s0, s1, 0.5, 0.5, func(x0: float, x1: float, no: int) -> void:
					if no * 0.5 < edge and Region._hash(no / 7, 2) % 6:
						quad.call(x0, x1, z0 + tall * 2.0, top - tall * 0.5 - Region._hash(no / 6, 8) % 60, Color("3f8a62").darkened(0.06 * (no % 2)).lerp(a, 0.12)))
				Venue._each(s0, s1, 2.0, 0.12, func(x0: float, x1: float, no: int) -> void:
					if no * 2.0 < edge:
						quad.call(x0, x1, z0, top, Color("c8ccca")))
				for i in int(top / 44.0):
					Venue._each(s0, s1, edge, edge, func(x0: float, x1: float, no: int) -> void:
						if no == 0:
							quad.call(x0, x1, i * 44.0, i * 44.0 + 3.0, Color("c8ccca")))
		"studs":                        # 나무 뼈대만 선 집: 샛기둥과 가로대, 군데군데 합판
			quad.call(0.0, 1.0, z0, top, Color("4a3826"))
			Venue._each(s0, s1, 4.0, 4.0, func(x0: float, x1: float, no: int) -> void:
				if Region._hash(no, int(long * 3.0 + z)) % 3 == 0:
					quad.call(x0, x1, z0, minf(z, 104.0), b.darkened(0.06)))
			Venue._each(s0, s1, 0.8, 0.2, func(x0: float, x1: float, _no: int) -> void: quad.call(x0, x1, z0, top, a))
			for y: float in [0.0, 50.0, 98.0, 146.0, 196.0]:
				if y < z:
					quad.call(0.0, 1.0, y, y + (9.0 if y in [0.0, 98.0, 196.0] else 5.0), a.lightened(0.1))
			quad.call(0.0, 1.0, z - 9.0, z, a.lightened(0.12))
		"girder":                       # 타워크레인의 기둥: 네 귀의 쇠기둥과 엇댄 살
			quad.call(0.0, 1.0, z0, top, Color(b, 0.55))
			var y := z0
			var n := 0
			while y < top:
				for j in 6:
					var t := j / 6.0
					var k := t if n % 2 == 0 else 1.0 - t
					quad.call(clampf((k * long - s0) / (s1 - s0), 0.0, 1.0), clampf(((k + 0.17) * long - s0) / (s1 - s0), 0.0, 1.0), y + t * 60.0, y + t * 60.0 + 15.0, a.darkened(0.12))
				quad.call(0.0, 1.0, y, y + 6.0, a)
				y += 60.0
				n += 1
			for e: float in [0.0, long - 0.35]:
				var x0 := clampf((e - s0) / (s1 - s0), 0.0, 1.0)
				var x1 := clampf((e + 0.35 - s0) / (s1 - s0), 0.0, 1.0)
				if absf(x1 - x0) > 0.01:
					quad.call(minf(x0, x1), maxf(x0, x1), z0, top, a.lightened(0.08))
		"hall", "hallg":                # 대학: 아치가 늘어선 아래층, 돌테를 두른 창이 층층이. hallg는 뾰족한 창과 버팀벽
			quad.call(0.0, 1.0, z0, top, a)
			var sharp := style == "hallg"
			var many := maxi(1, roundi((z - 100.0) / 84.0)) if z > 150.0 else 0
			var foot := z if many == 0 else 100.0
			var tall := (z - foot) / maxi(1, many)
			var bay := long / maxf(1.0, roundf(long / 4.0))
			var stone := a.lerp(Color("efe6d2"), 0.62)
			arches(quad, s0, s1, long, bay, 1.15, z0 + 8.0, z0 + foot * 0.52, foot * (0.34 if sharp else 0.24), sharp, stone, b)
			quad.call(0.0, 1.0, z0 + foot - 7.0, z0 + foot, stone)
			for i in many:
				var y := z0 + foot + i * tall
				Venue._each(s0 - bay * 0.2, s1 - bay * 0.2, bay, bay * 0.6, func(x0: float, x1: float, no: int) -> void:
					quad.call(x0, x1, y + tall * 0.18, y + tall * 0.84, stone)
					var lit := b.lerp(glow if posmod(no * 5 + i * 3, 13) == 0 else Color("a8c4cc"), 0.1 + 0.07 * posmod(no * 7 + i * 5, 4))
					var w := (x1 - x0) * 0.1
					quad.call(x0 + w, (x0 + x1) * 0.5 - w * 0.4, y + tall * 0.24, y + tall * 0.78, lit)
					quad.call((x0 + x1) * 0.5 + w * 0.4, x1 - w, y + tall * 0.24, y + tall * 0.78, lit))
			if sharp:
				Venue._each(s0 + bay * 0.08, s1 + bay * 0.08, bay * 2.0, bay * 0.16, func(x0: float, x1: float, _no: int) -> void: quad.call(x0, x1, z0, top - 12.0, a.lightened(0.16)))
			quad.call(0.0, 1.0, top - 12.0, top, stone)
		"classes", "rainbow":           # 학교: 층마다 길게 이어진 교실 창과 그 밑의 벽. rainbow는 칸마다 색이 달라요
			quad.call(0.0, 1.0, z0, top, a)
			var floors := maxi(1, roundi(z / 88.0))
			var tall := z / floors
			var n := maxf(1.0, roundf(long / 4.0))
			var bay := long / n
			for i in floors:
				var y := z0 + i * tall
				if style == "rainbow":
					Venue._each(s0, s1, bay, bay, func(x0: float, x1: float, no: int) -> void: quad.call(x0, x1, y + 4.0, y + tall * 0.34, Color(Schools.PASTEL[posmod(no + i * 2, 5)])))
				else:
					quad.call(0.0, 1.0, y + tall * 0.26, y + tall * 0.33, a.lightened(0.22))
				Venue._each(s0 - bay * 0.09, s1 - bay * 0.09, bay, bay * 0.82, func(x0: float, x1: float, no: int) -> void:
					quad.call(x0, x1, y + tall * 0.36, y + tall * 0.84, b.lerp(glow if posmod(no * 5 + i * 3, 11) == 0 else Color("bcd6de"), 0.16 + 0.07 * posmod(no * 7 + i * 5, 4)))
					quad.call(x0, x1, y + tall * 0.68, y + tall * 0.7, Color("f2efe6")))
				Venue._each(s0 - bay * 0.09, s1 - bay * 0.09, bay * 0.41 if bay > 0.0 else 1.0, 0.09, func(x0: float, x1: float, _no: int) -> void: quad.call(x0, x1, y + tall * 0.36, y + tall * 0.84, Color("f2efe6")))
			quad.call(0.0, 1.0, top - 10.0, top, a.lightened(0.28))
		"edge":                         # 뜬 지붕의 얇은 옆면
			quad.call(0.0, 1.0, z0, top, a)
			quad.call(0.0, 1.0, z0, z0 + 4.0, a.darkened(0.35))
		_:
			Bowls.skin(style, quad, s0, s1, z0, z, a, b, glow)


# ---------------------------------------------------------------- 간판, 시계, 꼭대기 장식

## 덩이의 벽을 다 그린 다음 줄에서 그려요. e: {"what", "at" (도면의 점), "side", "z", ...}
static func badges(one: Dictionary) -> Array:
	var out: Array = []
	for e: Dictionary in book(one)["signs"]:
		for k in 2:
			if e.has("side") and side(one, k) != e["side"]:
				continue
			if not e.has("side") and k == 1:
				continue
			var at := Airport.spot(one, e["at"].x, e["at"].y)
			var wide: float = e.get("wide", 0.0) * 0.5
			var way := Vector2(1, 0) if k == 0 else Vector2(0, -1)      # 화면에서 왼쪽 → 오른쪽
			var a := at - way * wide
			var b := at + way * wide
			out.append({"e": e, "k": k, "a": a, "b": b, "at": at, "row": ceili(maxf(a.x + a.y, maxf(b.x + b.y, at.x + at.y))) + int(e.get("late", 1))})
	return out


static func badge(v: IsoView, s: Dictionary) -> void:
	var e: Dictionary = s["e"]
	var z: float = e["z"]
	var slope := 0.5 if s["k"] == 0 else -0.5
	var at: Vector2 = v._iso_t(s["at"].x, s["at"].y) - Vector2(0, z)
	match String(e["what"]):
		"word":
			if e.has("board"):                  # 글씨 뒤의 판
				var a := v._iso_t(s["a"].x, s["a"].y) - Vector2(0, z)
				var b := v._iso_t(s["b"].x, s["b"].y) - Vector2(0, z)
				var high: float = a.distance_to(b) * Art.at(e["art"])[2].y / Art.at(e["art"])[2].x if Art.has(e["art"]) else 60.0
				var pad := (b - a).normalized() * 26.0
				for k: Array in [[8.0, Color(e["board"]).lightened(0.3)], [0.0, Color(e["board"])]]:
					var up := Vector2(0, 16.0 + float(k[0]))
					var out := pad.normalized() * float(k[0])
					v._m.poly(PackedVector2Array([a - pad - out + up, b + pad + out + up, b + pad + out - up - Vector2(0, high), a - pad - out - up - Vector2(0, high)]), k[1])
			Airport._draw_sign(v, [s["a"], s["b"], 0, e["art"], z] + ([1] if e.has("flat") else []))
		"stripe":                        # 벽을 두르는 띠: 경찰은 파란 띠 밑의 바둑무늬, 소방은 흰 줄을 낀 빨간 띠
			var a := v._iso_t(s["a"].x, s["a"].y) - Vector2(0, z)
			var b := v._iso_t(s["b"].x, s["b"].y) - Vector2(0, z)
			var bar := func(t0: float, t1: float, z0: float, z1: float, col: Color) -> void:
				var p := a.lerp(b, t0)
				var q := a.lerp(b, t1)
				v._m.poly(PackedVector2Array([p - Vector2(0, z0), q - Vector2(0, z0), q - Vector2(0, z1), p - Vector2(0, z1)]), col)
			var dim := 1.0 if s["k"] == 0 else 0.82
			var shade := func(hex: String) -> Color: return Color(hex) * Color(dim, dim, dim)
			if e["style"] == "cop":
				bar.call(0.0, 1.0, 0.0, 26.0, shade.call("f2f5f8"))
				bar.call(0.0, 1.0, 14.0, 26.0, shade.call("2458a8"))
				var n := maxi(2, roundi(a.distance_to(b) / 22.0))
				for i in n:
					bar.call(float(i) / n, (i + 1.0) / n, 0.0 if i % 2 else 7.0, 7.0 if i % 2 else 14.0, shade.call("2458a8"))
			else:
				bar.call(0.0, 1.0, -2.0, 18.0, shade.call("f6f0e6"))
				bar.call(0.0, 1.0, 1.0, 15.0, shade.call("cc2a1e"))
		"jib":                           # 타워크레인의 팔: 조종실, 무게추, 도르래와 매달린 짐
			var a := v._iso_t(s["a"].x, s["a"].y) - Vector2(0, z + 34.0)
			var b := v._iso_t(s["b"].x, s["b"].y) - Vector2(0, z + 34.0)
			var gold := Color("e8b030")
			var up := Vector2(0, -30)
			var mid := a.lerp(b, 0.5)
			var peak := mid - Vector2(0, 170)
			var from := 0.24
			v._m.poly(PackedVector2Array([mid + Vector2(-26, 40), mid + Vector2(26, 40), mid + Vector2(16, -30), mid + Vector2(-16, -30)]), gold.darkened(0.25))
			for d: Vector2 in [Vector2(-18, -20), Vector2(18, -20)]:
				v._m.line(mid + d, peak, gold, 6.0)
			for i in 4:
				v._m.line(mid + Vector2(-16 + i * 4, -50 - i * 32), mid + Vector2(16 - i * 4, -66 - i * 32), gold.darkened(0.15), 3.0)
			for t: float in [0.28, 0.72, 0.92]:
				v._m.line(peak, a.lerp(b, t) + up, Color("3c4043"), 2.6)
			var many := 26
			for i in many:
				var p := a.lerp(b, lerpf(from, 1.0, float(i) / many))
				var q := a.lerp(b, lerpf(from, 1.0, (i + 1.0) / many))
				v._m.line(p, q + up, gold.darkened(0.22), 2.6)
				v._m.line(p, p + up, gold.darkened(0.12), 2.6)
				v._m.line(p, q, gold, 6.0)
				v._m.line(p + up, q + up, gold.lightened(0.12), 5.0)
			var w := a.lerp(b, from + 0.02)
			v._m.poly(PackedVector2Array([w + Vector2(-22, -8), w + Vector2(34, 20), w + Vector2(34, 78), w + Vector2(-22, 50)]), Color("9a968a"))
			var cab := mid + Vector2(24, 18)
			v._m.poly(PackedVector2Array([cab, cab + Vector2(44, 22), cab + Vector2(44, 74), cab + Vector2(0, 52)]), Color("e8e4d8"))
			v._m.poly(PackedVector2Array([cab + Vector2(5, 9), cab + Vector2(39, 26), cab + Vector2(39, 52), cab + Vector2(5, 35)]), Color("3a5a68"))
			var hook := a.lerp(b, 0.86)
			for d: float in [-5.0, 5.0]:
				v._m.line(hook + Vector2(d, 0), hook + Vector2(d, 330), Color("2c2f31"), 2.0)
			v._m.poly(PackedVector2Array([hook + Vector2(-10, 326), hook + Vector2(10, 326), hook + Vector2(7, 350), hook + Vector2(-7, 350)]), Color("c8402a"))
			for d: float in [-52.0, 52.0]:
				v._m.line(hook + Vector2(0, 350), hook + Vector2(d, 396 + d * 0.5), Color("2c2f31"), 2.0)
			for i in 4:
				v._m.line(hook + Vector2(-70, 362 + i * 6), hook + Vector2(70, 432 + i * 6), Color("8a4c2e").lightened(0.06 * (i % 2)), 5.0)
		"beacon":                        # 지붕 끝에 얹은 경광등
			var a := v._iso_t(s["a"].x, s["a"].y) - Vector2(0, z)
			var b := v._iso_t(s["b"].x, s["b"].y) - Vector2(0, z)
			var deep := Vector2(26.0, -13.0) if s["k"] == 0 else Vector2(-26.0, -13.0)
			var up := Vector2(0, -26)
			v._m.poly(PackedVector2Array([a, b, b + deep, a + deep]), Color("2a2e33"))
			for i in 5:
				var p := a.lerp(b, i / 5.0)
				var q := a.lerp(b, (i + 1) / 5.0)
				var col := Color("e8eef2") if i == 2 else Color(e["cols"][0 if i < 2 else 1])
				v._m.poly(PackedVector2Array([p, q, q + up, p + up]), col.darkened(0.08))
				v._m.poly(PackedVector2Array([p + up, q + up, q + up + deep, p + up + deep]), col.lightened(0.3))
				v._m.line(p + up * 0.62, q + up * 0.62, col.lightened(0.45), 2.0)
				v._m.line(p, p + up, Color("2a2e33"), 1.6)
			v._m.poly(PackedVector2Array([b, b + deep, b + deep + up, b + up]) if s["k"] == 0 else PackedVector2Array([a, a + deep, a + deep + up, a + up]), Color(e["cols"][1 if s["k"] == 0 else 0]).darkened(0.3))
		"clock":
			var r: float = e["r"]
			var disc := func(k: float, col: Color) -> void:
				var p := PackedVector2Array()
				for i in 20:
					var q := Vector2.from_angle(TAU * i / 20.0) * r * k
					p.append(at + Vector2(q.x * 0.9, q.y + q.x * 0.9 * slope))
				v._m.poly(p, col)
			disc.call(1.18, Color(e.get("rim", "3a3f42")))
			disc.call(1.0, Color("f2eedf"))
			for i in 12:
				var q := Vector2.from_angle(TAU * i / 12.0)
				var p0 := at + Vector2(q.x * 0.9, q.y + q.x * 0.9 * slope) * r * 0.78
				var p1 := at + Vector2(q.x * 0.9, q.y + q.x * 0.9 * slope) * r * 0.94
				v._m.line(p0, p1, Color("2a2c2e"), 2.0)
			for h: Array in [[-2.2, 0.52, 4.0], [0.7, 0.8, 2.6]]:      # 저마다 다른 때에 멈춘 바늘
				var q := Vector2.from_angle(float(h[0]) + float(e.get("time", 0.0)) * (1.0 if h[1] < 0.6 else 5.0)) * r * float(h[1])
				v._m.line(at, at + Vector2(q.x * 0.9, q.y + q.x * 0.9 * slope), Color("1c1e20"), h[2])
		"seal":                          # 둥근 문장: 별(경찰)이나 도끼를 엇건 십자(소방)
			var r: float = e["r"]
			var to := func(q: Vector2) -> Vector2: return at + Vector2(q.x * 0.9, q.y + q.x * 0.9 * slope)
			var ring := func(k: float, col: Color) -> void:
				var p := PackedVector2Array()
				for i in 24:
					p.append(to.call(Vector2.from_angle(TAU * i / 24.0) * r * k))
				v._m.poly(p, col)
			var star: bool = e["art"] == "star"
			ring.call(1.14, Color("8a6a24"))
			ring.call(1.05, Color("e0b84a"))
			ring.call(0.88, Color("1f3a6a") if star else Color("a8221c"))
			if star:
				for i in 5:
					var a := TAU * i / 5.0 - PI * 0.5
					v._m.poly(PackedVector2Array([to.call(Vector2.ZERO), to.call(Vector2.from_angle(a - TAU * 0.1) * r * 0.3), to.call(Vector2.from_angle(a) * r * 0.76), to.call(Vector2.from_angle(a + TAU * 0.1) * r * 0.3)]), Color("f0cc62"))
			else:
				for i in 4:
					var a := TAU * i / 4.0
					v._m.poly(PackedVector2Array([to.call(Vector2.from_angle(a - 0.25) * r * 0.2), to.call(Vector2.from_angle(a - 0.42) * r * 0.78), to.call(Vector2.from_angle(a + 0.42) * r * 0.78), to.call(Vector2.from_angle(a + 0.25) * r * 0.2)]), Color("f0cc62"))
				ring.call(0.3, Color("a8221c"))
		"cross":                         # 지붕 끝의 십자가
			var h: float = e.get("h", 46.0)
			var col := Color(e.get("col", "d8b45a"))
			v._m.line(at, at - Vector2(0, h), col, h * 0.13)
			v._m.line(at + Vector2(-h * 0.27, -h * 0.66 - h * 0.13), at + Vector2(h * 0.27, -h * 0.66 + h * 0.13), col, h * 0.13)
		"mast":                          # 뾰족탑 끝의 쇠막대와 깃발
			v._m.line(at, at - Vector2(0, float(e["long"])), Color("4c5357"), 4.0)
			v._m.circle(at - Vector2(0, float(e["long"])), 5.0, Color("d8b45a"))
			if e.has("flag"):
				var t := at - Vector2(0, float(e["long"]) - 4.0)
				v._m.poly(PackedVector2Array([t, t + Vector2(44, 9), t + Vector2(40, 34), t + Vector2(0, 26)]), Color(e["flag"]))


## 지붕이 덮여 있을 때 줄마다 걸어 두는 장식들 (airport.gd의 _gather)
static func hang(v: IsoView, one: Dictionary) -> void:
	for s: Dictionary in badges(one):
		v.air_rows.get_or_add(s["row"], []).append([s])


## 화면 아래로 벗어나 있어도 솟은 데가 보이는 자리들
static func talls(world: WorldMap, sec: Sector, one: Dictionary) -> Array:
	var sh := sheet(one, sec.key)
	var out: Array = []
	if sh.has("empty"):
		return out
	sec.venue = one
	var shown: PackedByteArray = sh["mask"].duplicate()
	for i in 4096:
		if shown[i] == 0 and sh["who"][i] > 0:
			shown[i] = 4
	sec.venue_mask = shown
	sec.busy_known = false
	for i in 16:
		var from := Vector2i((i % 4) * 16, (i / 4) * 16)
		var most := 0.0
		for y in range(from.y, from.y + 16, 3):
			for x in range(from.x, from.x + 16, 3):
				if sh["who"][y * 64 + x] > 0:
					most = maxf(most, top_at(one, sec.key * 64 + Vector2i(x, y)))
		if most > 0.0:
			var r := Rect2i(Vector2i(sec.ox, sec.oy) + from, Vector2i(16, 16))
			out.append([r, world.iso_t(r.position.x, r.end.y).x, world.iso_t(r.end.x, r.position.y).x, world.iso_t(r.position.x, r.position.y).y, most + 150.0])
	return out


# ---------------------------------------------------------------- 자리 고르기

static func vacant(plan: Region, k: Vector2i) -> bool:
	return Airport._free(plan, k) and plan.roads_at(k) == 0 and not plan.ports.has(k) and not plan.venues.has(k) and not plan.canals.has(k) and not plan.lines.has(k) and Vector2(k - plan.start_key).length() > 4.0


## 도시 바깥에 long × deep 구역의 빈자리. want: "gap" [도시 끝에서 떨어질 거리의 최소, 최대], "hide" = 정면이 안 보이는 쪽의 벌점,
## "exits" = 도면에서 꼭 비어 있어야 하는 바깥 구역들 (기찻길이 나갈 자리). 못 찾으면 빈 사전
static func seat(plan: Region, town: int, kind: String, long: int, deep: int, rows: Array, want := {}) -> Dictionary:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var gaps: Array = want.get("gap", [0, 16])
	var span: int = r + int(gaps[1]) + maxi(deep, long) + 3
	var o := c - Vector2i(span, span)
	var n := span * 2 + 2
	var sum := PackedInt32Array()
	sum.resize((n + 1) * (n + 1))
	for y in n:
		var row := 0
		for x in n:
			var k := o + Vector2i(x, y)
			if k.x < 4 or k.y < 4 or k.x >= Region.SW - 4 or k.y >= Region.SH - 4 or not vacant(plan, k):
				row += 1
			sum[(y + 1) * (n + 1) + x + 1] = sum[y * (n + 1) + x + 1] + row
	var full := func(q: Rect2i) -> bool:
		var a := q.position - o
		var b := q.end - o
		if a.x < 0 or a.y < 0 or b.x > n or b.y > n:
			return true
		return sum[b.y * (n + 1) + b.x] - sum[a.y * (n + 1) + b.x] - sum[b.y * (n + 1) + a.x] + sum[a.y * (n + 1) + a.x] > 0
	var best := INF
	var pick := {}
	for face in 4:
		var hide: float = float(want.get("hide", 5.0)) if face < 2 else 0.0
		var size := Vector2i(long, deep) if face % 2 == 0 else Vector2i(deep, long)
		for gap in range(gaps[0], int(gaps[1]) + 1):
			for off in range(-r, r + 1):
				var at := Vector2i.ZERO
				match face:
					0: at = Vector2i(c.x - long / 2 + off, c.y + r + gap)
					1: at = Vector2i(c.x + r + gap, c.y - long / 2 + off)
					2: at = Vector2i(c.x - long / 2 + off, c.y - r - gap - deep + 1)
					3: at = Vector2i(c.x - r - gap - deep + 1, c.y - long / 2 + off)
				var score: float = gap + absf(off) * 0.3 + hide
				if score >= best or full.call(Rect2i(at, size)):
					continue
				var one := {"kind": kind, "at": at, "size": size, "long": long, "deep": deep, "face": face, "town": town, "name": t["name"], "rows": rows, "t0": 0, "t1": 0, "mid": long / 2, "look": 0}
				if want.has("exits") and not (want["exits"] as Array).all(func(p: Vector2i) -> bool: return vacant(plan, beyond(one, p))):
					continue
				var way := Airport._way(plan, one, t)
				if way.is_empty() or score + way.size() * 0.5 >= best:
					continue
				best = score + way.size() * 0.5
				one["way"] = way
				pick = one
	return pick


## 도면의 구역 → 지도의 구역 (자리 바깥이어도 돼요)
static func beyond(one: Dictionary, p: Vector2i) -> Vector2i:
	return Vector2i((Airport.spot(one, p.x * 64.0 + 32.0, p.y * 64.0 + 32.0) / 64.0).floor())


## 고른 자리를 지도에 적어요
static func settle(plan: Region, one: Dictionary, prefix: String) -> void:
	plan.grands.append(one)
	for y in one["size"].y:
		for x in one["size"].x:
			var k: Vector2i = one["at"] + Vector2i(x, y)
			plan.ports[k] = one
			plan.places[k] = prefix + String(one["rows"][Airport._row(one, k)])
	for e: Array in one["way"]:
		plan.roads[e[0].y * Region.SW + e[0].x] |= int(e[1])
