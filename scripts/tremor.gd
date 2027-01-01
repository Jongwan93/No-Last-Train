class_name Tremor
extends RefCounted
## 맞거나 두드려진 것의 흔들림: 문짝이 덜컹거리고, 바리케이드와 울타리와 나무가 휘청이고, 문이 휙 열리고 닫혀요.
## 규칙은 아무것도 안 바꾸고 그림만 움직여요. 알리는 쪽은 world.jolted(무엇이, 얼마나 세게)와 world.turned(문, 열렸는지).
## 만들어 둔 모양(iso_view.gd의 Mesh2)은 그대로 두고, 흔들리는 동안만 그 위에서 옮겨 그려요.

const SPAN := 0.55                     # 흔들림이 가라앉는 시간
const SWING := 0.17                    # 문이 열리고 닫히는 시간

var v: IsoView
var live := {}                         # 칸, 내 벽의 변, 탈것 → [시작한 때, 세기]
var turns := {}                        # 문 → [시작한 때, 열리는지]
var marks := {}                        # 바깥벽에 덧그릴 문들 (흔들리거나, 움직이거나, 금이 간 것)


func _init(view: IsoView) -> void:
	v = view
	v.world.jolted.connect(hit)
	v.world.turned.connect(func(door: Vector2i, open: bool) -> void: turns[door] = [v._time, open])


## 여러 칸짜리 물건은 뿌리 칸으로, 내가 지은 문은 그 벽으로, 세워 둔 차는 차로
func key_of(what: Variant) -> Variant:
	if not what is Vector2i:
		return what
	var w := v.world
	var c: Vector2i = what
	if w.parked.has(c):
		return w.parked[c]
	match w.tile_at(c):
		"J":
			return w.thing_root(c)
		"u":
			return Plants.root(c, w.furniture[c]) if w.furniture.has(c) else c
		"d", "o":
			var e := Carpentry.door_at(w, c)
			return e if e != Carpentry.NONE else c
	return c


func hit(what: Variant, power: float) -> void:
	var key: Variant = key_of(what)
	live[key] = [v._time, maxf(power, absf(at(key)))]
	if not what is Vector2i or power < 0.45:
		return
	var w := v.world
	var c: Vector2i = what
	match w.tile_at(c):
		"d":                              # 문틀에서 먼지가 떨어져요
			v.dust(edge_of(c), Rooms.DOOR_H, Color("b4aa96"), int(2.0 + power * 4.0))
		"t":
			if w.season != 3:
				v.dust(w.center_of(c), 62.0, Color("7c8f3e") if w.season != 2 else Color("b5702c"), int(3.0 + power * 4.0), 20.0)
			elif w.drift > 0.05:
				v.dust(w.center_of(c), 62.0, Color("eef4fa"), 9, 20.0)
		"B":
			v.dust(w.center_of(c), 26.0, Color("a88256"), 3)


## 문짝이 달린 자리 (얇은 벽의 문은 칸의 가장자리)
func edge_of(c: Vector2i) -> Vector2:
	var k := Sector.leaf_of(v.world.edge_of(c))
	return v.world.center_of(c) + (Vector2(WorldMap.DIRS[k]) * WorldMap.TILE * 0.5 if k >= 0 else Vector2.ZERO)


## 지금 얼마나 밀려나 있는지 (-세기 ~ 세기). 맞은 순간에 가장 멀리 밀렸다가 떨면서 돌아와요
func at(key: Variant) -> float:
	var one: Array = live.get(key, [])
	if one.is_empty():
		return 0.0
	var age: float = v._time - one[0]
	return 0.0 if age > SPAN or age < 0.0 else float(one[1]) * exp(-age * 7.5) * cos(age * 52.0)


## 문이 얼마나 열려 있는지 (0 ~ 1). 움직이는 중이 아니면 -1
func turn(door: Vector2i) -> float:
	var one: Array = turns.get(door, [])
	if one.is_empty():
		return -1.0
	var t := clampf((v._time - float(one[0])) / SWING, 0.0, 1.0)
	t = 1.0 - (1.0 - t) * (1.0 - t)
	return t if one[1] else 1.0 - t


## 프레임마다 한 번: 가라앉은 것을 치우고, 바깥벽에 덧그릴 문을 모아요
func tick() -> void:
	for key: Variant in live.keys():
		if v._time - float(live[key][0]) > SPAN or typeof(key) == TYPE_OBJECT and not is_instance_valid(key):
			live.erase(key)
	for door: Vector2i in turns.keys():
		if v._time - float(turns[door][0]) > SWING:
			turns.erase(door)
	marks.clear()
	if v.world.floors.now > 0:
		return
	for key: Variant in live:
		if key is Vector2i and v.world.tile_at(key) == "d":
			marks[key] = true
	marks.merge(turns)
	for door: Vector2i in v.world.door_hp:
		if scars(door) > 0:
			marks[door] = true
	for door: Vector2i in v.world.fits:
		if not v.world.broken_doors.has(door):
			marks[door] = true


## 문이 얼마나 상했는지: 0 멀쩡함 ~ 3 곧 부서짐
func scars(door: Vector2i) -> int:
	if not v.world.door_hp.has(door):
		return 0
	return clampi(ceili((1.0 - float(v.world.door_hp[door]) / WorldMap.DOOR_HP) * 3.6) - 1, 0, 3)


## from부터 그린 것을 휘청이게 해요. 발치(foot)는 붙어 있고 위로 갈수록 많이 움직여요
func sway(m: IsoView.Mesh2, from: int, foot: float, much: float) -> void:
	for i in range(from, m.pts.size()):
		m.pts[i].x += much * clampf((foot - m.pts[i].y) / 40.0, 0.0, 2.2) * 2.3


# ---------------------------------------------------------------- 벽면에 붙은 문짝

## 문짝 그림 한 장. x = 벽의 왼쪽 끝에서 경첩까지, shake = 밀려난 정도, open = 열린 정도 (경첩 쪽은 붙어 있어요)
static func leaf(m: IsoView.Mesh2, e: Array, foot: Vector2, slope: float, x: float, shake: float, open: float, tint: Color) -> void:
	var size: Vector2 = e[2]
	var a := foot + Vector2(x, x * slope)
	var far := size.x * lerpf(1.0, 0.16, clampf(open, 0.0, 1.0))
	var b := a + Vector2(far, far * slope) + Vector2(-absf(shake) * 0.7, shake * 2.1 - maxf(open, 0.0) * 5.0)
	a += Vector2(0, shake * 0.35)
	var up := Vector2(0, size.y)
	m.quad(e, PackedVector2Array([a - up, b - up, b, a]), PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), tint)


## 두 짝짜리 회색 철문: 승강기처럼 가운데서 갈라져 양옆 벽 속으로 들어가요. hollow = 너머가 어두운지 (밖에서 볼 때)
static func part(m: IsoView.Mesh2, foot: Vector2, slope: float, x: float, shake: float, open: float, tint: Color, hollow := true) -> void:
	var e := Art.at("door_steel")
	var size: Vector2 = e[2]
	var at := func(u: float, z: float) -> Vector2: return foot + Vector2(x + u, (x + u) * slope - z + shake * 1.2)
	var a := 1.6 / 20.0 * size.x
	var b := 18.4 / 20.0 * size.x
	var mid := (a + b) * 0.5
	var top := size.y * 0.95
	if hollow:
		m.face(e, foot, slope, x, 0.0, tint)            # 문틀
	m.poly(PackedVector2Array([at.call(a, top), at.call(b, top), at.call(b, 0.0), at.call(a, 0.0)]), Color(0.03, 0.03, 0.04, tint.a if hollow else tint.a * 0.3))
	var gone := clampf(open, 0.0, 1.0) * (mid - a) * 0.86
	for right: bool in [false, true]:
		var from := mid + gone if right else a          # 화면에서 문짝이 보이는 자리
		var to := b if right else mid - gone
		var u0 := mid if right else a + gone            # 그림에서는 안쪽 모서리 쪽이 보여요
		var u1 := b - gone if right else mid
		m.quad(e, PackedVector2Array([at.call(from, top), at.call(to, top), at.call(to, 0.0), at.call(from, 0.0)]),
			PackedVector2Array([Vector2(u0, size.y - top), Vector2(u1, size.y - top), Vector2(u1, size.y), Vector2(u0, size.y)]), tint)
		var lip := from if right else to
		m.line(at.call(lip, top), at.call(lip, 0.0), Color(0.16, 0.18, 0.2, tint.a), 0.9)


## 갈라진 금. p(u, z)는 문짝 위의 자리(0 ~ 1, 높이 0 ~ 1)를 화면으로 옮겨요
static func cracks(m: IsoView.Mesh2, many: int, salt: int, p: Callable) -> void:
	for i in many * 3:
		var h := Region._hash(salt + i * 5, i * 11 + 3)
		var u := 0.2 + float(h % 53) / 90.0
		var z := 0.3 + float((h >> 6) % 47) / 90.0
		var q: Vector2 = p.call(u, z)
		for k in 3:
			u = clampf(u + (float((h >> k * 3) % 9) - 4.0) * 0.035, 0.06, 0.94)
			z = clampf(z + (0.1 if i & 1 else -0.1), 0.05, 0.95)
			var to: Vector2 = p.call(u, z)
			m.line(q + Vector2(0.8, 0.6), to + Vector2(0.8, 0.6), Color(1.0, 0.9, 0.74, 0.28), 0.9)
			m.line(q, to, Color(0.09, 0.06, 0.04, 0.72), 1.1)
			q = to
	if many >= 3:                         # 곧 부서질 문에는 구멍이 나요
		m.poly(PackedVector2Array([p.call(0.42, 0.74), p.call(0.6, 0.79), p.call(0.72, 0.62), p.call(0.55, 0.52), p.call(0.36, 0.6)]), Color(0.03, 0.03, 0.04, 0.95))


## 지붕이 덮인 건물의 바깥벽: 만들어 둔 문 위에 지금의 문을 덧그려요. k = 안 보이는 벽의 밝기
func over(c: Vector2i, b: Dictionary, k: float) -> void:
	var w := v.world
	if b.is_empty() or b["type"] == "carrier" or b.has("ash") or not Art.ready():
		return
	var t := w.tile_at(c)
	var fit := Doors.of(w, c)
	var slides: bool = fit.get("leaf", "") == "slide"
	if t != "d" and not turns.has(c) and not slides:
		return
	var kind := IsoView.door_art(b.get("face", Art.facade(b["type"], Region._hash(int(b["x"]), int(b["y"])))))
	var own := w.block_key(c)
	var shake := at(c)
	var open := turn(c)
	var hurt := scars(c) if t == "d" else 0
	for right: bool in [false, true]:
		var beside := c + (Vector2i.RIGHT if right else Vector2i.DOWN)
		if w.block_key(beside) == own or w.roof_of(beside) > 0:
			continue
		var slope := -0.5 if right else 0.5
		var foot := v._iso_t(c.x + 1, c.y + 1) if right else v._iso_t(c.x, c.y + 1)
		var lit := 1.0 if k >= 1.0 or v.sight.cell_seen(beside) else k
		var tint := Color.WHITE.darkened(0.22 if right else 0.0) * Color(lit, lit, lit, 1.0)
		var e := Art.at("door_" + kind)
		if fit.has("leaf"):
			var big: Vector2 = e[2]
			if slides or shake != 0.0:
				v._m.face(e, foot, slope, 6.0, 0.0, Color(0.03, 0.03, 0.04))
			elif open >= 0.0:
				v._m.face(Art.at("door_" + kind + "_open"), foot, slope, 6.0, 0.0, tint)
			Doors.panel(v._m, Doors.art(w, c), foot, slope, 6.0, big, shake, open if open >= 0.0 else float(t != "d"), slides, tint)
			Doors.extras(v._m, fit, foot, slope, 6.0, big, shake, t == "d", tint)
			continue
		if open >= 0.0 and kind == "steel":
			part(v._m, foot, slope, 6.0, shake, open, tint)       # 두 짝짜리 철문은 좌우로 미끄러져요
			continue
		if open >= 0.0:
			v._m.face(Art.at("door_" + kind + "_open"), foot, slope, 6.0, 0.0, tint)
		elif shake != 0.0:
			v._m.face(e, foot, slope, 6.0, 0.0, Color(0.03, 0.03, 0.04))      # 문짝이 뜬 틈으로 보이는 어둠
		if open >= 0.0 or shake != 0.0:
			leaf(v._m, e, foot, slope, 6.0, shake, open, tint)
		if hurt > 0 and open < 0.0:
			var size: Vector2 = e[2]
			cracks(v._m, hurt, c.x * 7 + c.y, func(u: float, z: float) -> Vector2:
				return foot + Vector2(6.0 + u * size.x, (6.0 + u * size.x) * slope - z * size.y + shake * 2.1 * u))
		if fit.has("plate") and t == "d":
			Doors.extras(v._m, fit, foot, slope, 6.0, e[2], shake, true, tint)
	v._m.pad()
