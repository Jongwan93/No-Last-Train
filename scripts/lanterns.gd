class_name Lanterns
extends RefCounted
## 밤에 빛나는 등: 절의 연등과 석등, 역 광장의 등, 경찰서 앞의 파란 등. 등마다 볕을 먹는 판이 달려 있어서 전기가 끊겨도 켜지고, 역과 경찰서의 등만 도시의 전기를 써요.
## 빛은 셋으로 나눠요: 가까운 몇 개는 진짜 불빛(main.gd), 나머지는 땅에 번지는 빛(glow)과 등갓의 빛(shine).

## 물건 → [불빛의 색, 높이, 불빛의 크기, 땅에 번지는 반지름(칸)]
const KINDS := {
	"lampline": ["ffb070", 100.0, 3.6, 7.0], "lamptower": ["ffa868", 120.0, 4.2, 6.5], "silklamp": ["ff9240", 120.0, 3.2, 5.0], "lotusglow": ["ff8ab8", 14.0, 1.8, 2.6], "stonelamp": ["ffc070", 78.0, 2.0, 3.2], "pzlamp": ["ffe2a8", 170.0, 3.0, 4.6],
	"coplamp": ["6a9cff", 128.0, 2.6, 4.0],
}
const PAPER: Array[String] = ["ff5a78", "ffb430", "60d060", "50a0ff", "ff8030", "c868e0", "fff4e0"]

static var glare := 0.0           # 내 둘레가 등불로 얼마나 환한지. 환하면 밤의 그늘이 옅어요
static var _found := {}
static var _spots := {}


static func on(world: WorldMap, id: String) -> bool:
	return not id in ["pzlamp", "coplamp"] or world.mains


## 구역에 든 등들: [가운데(칸), 물건]
static func _in(world: WorldMap, key: Vector2i) -> Array:
	var name := "%d:%s" % [world.plan.seed, key]
	if not _found.has(name):
		var row: Array = []
		var s: Sector = world._sectors[key]
		for c: Vector2i in s.things:
			var id: String = s.things[c].get("m", "")
			if KINDS.has(id):
				row.append([Vector2(c + Vector2i.ONE) - Vector2(Plants.span(id, int(s.things[c]["rot"]) & 1)) * 0.5, id])
		if _found.size() > 300:
			_found.clear()
		_found[name] = row
	return _found[name]


## 나와 가까운 등들: [자리, 높이, 색, 밝기, 크기]
static func lights(world: WorldMap, at: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	for key: Vector2i in world.loaded_keys():
		for e: Array in _in(world, key):
			var p: Vector2 = e[0] * WorldMap.TILE
			if p.distance_squared_to(at) < 1300.0 * 1300.0 and on(world, e[1]):
				var k: Array = KINDS[e[1]]
				out.append([p, k[1], Color(k[0]), world.darkness * 0.8, k[2]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(at) < b[0].distance_squared_to(at))
	return out


## 땅에 번지는 빛
static func glow(v: IsoView) -> void:
	var world := v.world
	if world.darkness < 0.05 or not Art.has("pool"):
		glare = 0.0
		return
	var e := Art.at("pool")
	var hot := Rides._hot(v)
	var me := v._iso_t(v.sight.eye.x, v.sight.eye.y)
	var near := 0.0
	v._m = v._batch
	for key: Vector2i in world.loaded_keys():
		for one: Array in _in(world, key):
			var k: Array = KINDS[one[1]]
			var r: float = float(k[3]) * 32.0
			var at := v._iso_t(one[0].x, one[0].y)
			if not on(world, one[1]) or not v._view.grow(r).has_point(at):
				continue
			near += maxf(0.0, 1.0 - at.distance_to(me) / 900.0) * r / 640.0
			var col := Color(k[0])
			v._m.quad(e, PackedVector2Array([at + Vector2(-r, -r * 0.5), at + Vector2(r, -r * 0.5), at + Vector2(r, r * 0.5), at + Vector2(-r, r * 0.5)]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), Color(col.r * hot.r, col.g * hot.g, col.b * hot.b, 0.5 * world.darkness))
	glare = lerpf(glare, clampf(near, 0.0, 0.8), 0.05)


## 등갓마다의 자리: [가로, 깊이, 높이, 색, 크기]. sight_props.gd에서 빚은 자리와 같아요
static func _bulbs(id: String) -> Array:
	if _spots.has(id):
		return _spots[id]
	var out: Array = []
	match id:
		"lampline":
			for k in 2:
				for i in 12 - k:
					var t := (i + 0.5) / 12.0
					out.append([0.2 + (i / 12.0 + (0.5 + k * 0.5) / 12.0) * 11.6, 0.5, 115.0 - k * 34.0 - sin(PI * t) * 12.0, PAPER[(i * 3 + k * 2) % 7], 1.0])
		"lamptower":
			for i in 7:
				var many := maxi(4, 14 - i * 2)
				for j in many:
					var a := TAU * j / many + i * 0.3
					if cos(a) + sin(a) > -0.4:
						out.append([2 + cos(a) * (1.7 - i * 0.22), 2 + sin(a) * (1.7 - i * 0.22), 42.0 + i * 31.0, PAPER[(j + i * 2) % 7], 0.9])
			out.append([2.0, 2.0, 264.0, "ff9ac0", 1.6])
		"silklamp":
			for d: Vector2 in [Vector2(0.72, 0), Vector2(-0.72, 0), Vector2(0, 0.72), Vector2(0, -0.72)]:
				out.append([1 + d.x, 1 + d.y, 121.0, "ff8a38", 1.5])
		"lotusglow":
			out.append([1.0, 1.0, 14.0, "ff80b0", 1.5])
		"stonelamp":
			out.append([1.2, 1.2, 78.0, "ffb858", 1.3])
		"coplamp":
			out.append([1.0, 1.0, 128.0, "5a90ff", 2.4])
		"pzlamp":
			out.append([1.0, 1.0, 186.0, "ffe8b8", 1.3])
			for d: Vector2 in [Vector2(0.72, 0), Vector2(-0.72, 0), Vector2(0, 0.72), Vector2(0, -0.72)]:
				out.append([1 + d.x, 1 + d.y, 155.0, "ffe8b8", 1.1])
	_spots[id] = out
	return out


## 등갓의 빛. 매 프레임 물건을 그린 바로 뒤에 (iso_view.gd의 _draw_mach)
static func shine(v: IsoView, main: Vector2i, id: String, rot: int) -> void:
	if v.world.darkness < 0.05 or not Art.has("bulb") or not on(v.world, id):
		return
	var lay := rot & 1
	var half := Vector2(Plants.span(id, lay)) * 0.5
	var mid := Vector2(main + Vector2i.ONE) - half
	var foot := v._iso_t(mid.x, mid.y)
	var hot := Color.WHITE.lerp(Color(7.0, 7.0, 7.0), v.world.darkness)      # 이보다 크면 색이 넘쳐 하얗게 바래요
	var e := Art.at("pool")
	var core := Art.at("bulb")
	var flick := 0.94 + 0.06 * sin(v._time * 3.1 + main.x)
	for p: Array in _bulbs(id):
		var d := Vector2(p[1] if lay else p[0], p[0] if lay else p[1]) - half
		var at := foot + Vector2((d.x - d.y) * 32.0, (d.x + d.y) * 16.0 - float(p[2]))
		var col := Color(p[3])
		v._m.sprite(e, at, Color(col.r * col.r * hot.r, col.g * col.g * hot.g, col.b * col.b * hot.b, 0.8 * flick * v.world.darkness), float(p[4]) * 0.58)
		v._m.sprite(core, at, Color(lerpf(col.r, 1.0, 0.4) * hot.r, lerpf(col.g, 1.0, 0.4) * hot.g, lerpf(col.b, 1.0, 0.3) * hot.b, 0.45 * flick * v.world.darkness), float(p[4]) * 0.9)
