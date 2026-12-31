class_name Plumbing
extends RefCounted
## 물과 난방: 우물, 물탱크와 거기서 가까운 꼭지로 가는 관, 벽난로와 굴뚝. 장치 자체는 fixture.gd의 KINDS에 있어요.
## 탱크의 물 = f["n"] (병), 난로에 남은 불 = f["n"] (초).

const TANK := 80.0                 # 물탱크에 차는 물 (병)
const REACH := 14.0                # 탱크에서 관이 닿는 거리 (칸)
const WELL := 8.0                  # 이 안에 우물이 있고 전기가 들어오면 펌프가 물을 올려요 (칸)
const PUMP := 0.05                 # 펌프가 1초에 올리는 물
const LOG := 1500.0                # 통나무 하나가 타는 시간
const PLANK := 500.0
const HEARTH := 6000.0             # 난로에 한 번에 넣을 수 있는 장작
const BATH := 6                    # 목욕 한 번에 드는 물

static var _runs: Array = []       # 땅 위의 관들: [칸, 다음 칸]
static var _runs_at := -9.0


## 이 꼭지에 물을 대는 탱크의 칸. 물이 든 것 가운데 가까운 것. 없으면 NONE
static func source(w: WorldMap, tap: Vector2i, dry := false) -> Vector2i:
	var best := Fixture.NONE
	var near := REACH
	if w.floors.now != 0 or w.aboard or w.deep:
		return best
	for c: Vector2i in w.facilities:
		if Fixture.at(w, c).get("kind", "") == "tank" and Vector2(c - tap).length() < near and (dry or fill(w, w.facilities[c]) >= 1.0):
			near = Vector2(c - tap).length()
			best = c
	return best


## 탱크를 지금까지 온 비로 채워요. 집을 비운 동안 온 비도 쌓여 있어요 (homestead.gd의 빗물통과 같은 셈)
static func fill(w: WorldMap, f: Dictionary) -> float:
	var from := maxf(float(f["at"]), w.now - 7200.0 * 8.0)
	if w.now - from >= 1.0:
		var step := maxf(60.0, (w.now - from) / 240.0)
		var t := from
		while t < w.now:
			f["n"] = minf(TANK, f["n"] + Weather.rain_at(t, w.seed) * Homestead.RAIN_FILL * 1.6 * minf(step, w.now - t))
			t += step
		f["at"] = w.now
	return f["n"]


static func pumped(w: WorldMap, c: Vector2i) -> bool:
	return w.power_at(c) and w.facilities.keys().any(func(o: Vector2i) -> bool: return Vector2(o - c).length() < WELL and Fixture.at(w, o).get("kind", "") == "well")


## 이 욕조의 물을 데울 수 있는지: 전기가 들어오거나 가까운 벽난로에 불이 있을 때
static func hot(w: WorldMap, cell: Vector2i) -> bool:
	return w.power_at(cell) or w.facilities.keys().any(func(c: Vector2i) -> bool: return Fixture.at(w, c).get("kind", "") == "hearth" and w.facilities[c]["n"] > 0.0 and Vector2(c - cell).length() < 9.0)


## 따뜻한 물에 몸을 담가요
static func bathe(p: Player) -> String:
	p.vit.wash()
	p.vit.dirt = 0.0
	p.vit.stress = maxf(0.0, p.vit.stress - 45.0)
	p.vit.cheer(14.0)
	p.vit.warm_up()
	p.chill = 0.0
	return "뜨거운 물에 몸을 담갔다. 뼛속까지 풀린다"


# ---------------------------------------------------------------- 벽난로

## 굴뚝을 낼 수 있는 자리인지: 내가 지은 지붕 밑이나 한 층짜리 건물 안
static func flue(w: WorldMap, cell: Vector2i) -> bool:
	var b := w.building_at(cell)
	if b >= 0:
		return w.is_indoor(cell) and int(w.buildings[b]["roof"]) == 1
	return w.slabs.get(cell, {}).has("roof")


static func stoke(p: Player, f: Dictionary) -> void:
	var fuel := "log" if Masonry.can(p, {"log": 1}) else "plank" if Masonry.can(p, {"plank": 1}) else ""
	if fuel == "":
		p.message.emit("땔감이 없다. 통나무나 판자가 있어야 한다")
		return
	if f["n"] > HEARTH - 200.0:
		p.message.emit("장작이 넉넉하다")
		return
	if p.busy_hands():
		return
	var cell := p.near_cell
	p.begin_chore(1.5, func() -> void:
		if not Masonry.can(p, {fuel: 1}):
			return
		Masonry.pay(p, {fuel: 1})
		var cold: bool = f["n"] <= 0.0
		f["n"] = minf(HEARTH, f["n"] + (LOG if fuel == "log" else PLANK))
		f["on"] = true
		Sfx.play("crackle", p.position)
		p.world.touch(cell)
		p.world.changed.emit()
		p.message.emit("불이 붙었다. 방이 천천히 데워진다" if cold else "장작을 더 넣었다"), "clack")


## 난로의 온기가 이 사람에게 닿는지: 같은 집 안에서 가까이
static func warms(w: WorldMap, cell: Vector2i, f: Dictionary, p: Player) -> bool:
	if f["n"] <= 0.0 or p.level != 0 or w.floors.now != 0 or p.position.distance_to(w.center_of(cell)) > 330.0:
		return false
	var here := w.cell_of(p.position)
	var b := w.building_at(cell)
	return w.building_at(here) == b if b >= 0 else w.slabs.get(here, {}).has("roof")


# ---------------------------------------------------------------- 그림

## 굴뚝과 연기. up = 지붕의 높이
static func chimney(v: IsoView, cell: Vector2i, up: float, alpha := 1.0) -> void:
	var top := v._iso_t(cell.x + 0.5, cell.y + 0.5) + Vector2(0, -up)
	v._prop_art("h_chimney/0", top, Color(1, 1, 1, alpha))
	if v.world.facilities[cell]["n"] <= 0.0:
		return
	var bend := 20.0 + 60.0 * v.world.wind
	for i in 9:
		var k := fmod(v._time * 0.11 + i / 9.0, 1.0)
		v._m.circle(top + Vector2(sin(v._time * 0.6 + i * 1.7) * 4.0 + k * k * bend, -40.0 - k * 150.0), 4.0 + 17.0 * k, Color(0.62, 0.61, 0.6, 0.44 * alpha * (1.0 - k)))


## 이미 서 있는 건물의 굴뚝은 맨 뒤에 덧그려요 (iso_view.gd)
static func draw_over(v: IsoView) -> void:
	for c: Vector2i in v.world.facilities:
		if Fixture.at(v.world, c).get("kind", "") == "hearth":
			var b := v.world.building_at(c)
			if b >= 0 and b != v.world.building_at(v.world.cell_of(v.player.position)):
				chimney(v, c, WorldMap.height_of(int(v.world.buildings[b]["roof"])))


## 난로 안의 불
static func flames(v: IsoView, at: Vector2, n: float) -> void:
	var big := 0.4 + 0.25 * minf(1.0, n / 2000.0)
	for i in 5:
		var side := (i - 2) * 3.4 * big
		var tall := (24.0 - absf(i - 2) * 5.0 + 5.0 * sin(v._time * (7.0 + i) + i * 2.0)) * big
		for lay: Array in [[4.6, 1.0, Color(0.96, 0.36, 0.08, 0.6)], [3.0, 0.68, Color(1.0, 0.66, 0.16, 0.75)], [1.6, 0.4, Color(1.0, 0.93, 0.62, 0.9)]]:
			var foot := at + Vector2(side, 0)
			var tip := foot + Vector2(1.5 * sin(v._time * 5.0 + i * 1.3), -tall * float(lay[1]))
			var w: float = lay[0] * big
			v._m.poly(PackedVector2Array([foot + Vector2(-w, 0), foot.lerp(tip, 0.35) + Vector2(-w, 0), tip, foot.lerp(tip, 0.35) + Vector2(w, 0), foot + Vector2(w, 0)]), lay[2])


## 탱크에서 꼭지까지 땅 위로 가는 관. 지붕 밑은 안 그려요
static func draw_pipes(v: IsoView) -> void:
	var w := v.world
	if v._time - _runs_at > 1.0 or v._time < _runs_at:
		_runs_at = v._time
		_runs = []
		var ends := {}
		for c: Vector2i in w.furniture if w.facilities.values().any(func(f: Dictionary) -> bool: return f["type"] == "U" and f["kind"] == "tank") else {}:
			if Homestead.TAPS.has(w.furniture[c]["type"]):
				var from := source(w, c, true)
				if from != Fixture.NONE:
					ends[c] = from
		for c: Vector2i in ends:
			var at: Vector2i = ends[c]
			while at != c:
				var to := at + (Vector2i(signi(c.x - at.x), 0) if at.x != c.x else Vector2i(0, signi(c.y - at.y)))
				if w.roof_of(at) == 0 and w.building_at(at) < 0 and not w.slabs.get(at, {}).has("roof") and not [at, to] in _runs:
					_runs.append([at, to])
				at = to
	if _runs.is_empty() or w.floors.now != 0:
		return
	v._m = v._batch
	for r: Array in _runs:
		var a := v._iso_t(r[0].x + 0.5, r[0].y + 0.72)
		var b := v._iso_t(r[1].x + 0.5, r[1].y + 0.72)
		v._m.line(a + Vector2(0, 2), b + Vector2(0, 2), Color(0, 0, 0, 0.3), 5.0)
		v._m.line(a, b, Color("6d7478"), 4.0)
		v._m.line(a + Vector2(0, -1), b + Vector2(0, -1), Color("a9b1b5"), 1.4)
		v._m.circle(a, 3.2, Color("7d5a34"))
