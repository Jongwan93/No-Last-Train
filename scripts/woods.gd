class_name Woods
extends Node
## 숲 생활: 짐승의 발자국과 핏자국, 숲에서 나는 것들, 모닥불과 천막.
##  - 들짐승은 무른 땅에 발자국을 남겨요. 다친 놈은 피를 흘리고, 많이 달리면 끝내 쓰러져요. 따라가면 찾을 수 있어요.
##  - 버섯, 산나물, 약초, 산딸기, 도토리는 철마다 다르게 나요. 어디에 무엇이 나는지는 씨앗과 철로 정해져서 저장할 필요가 없고, 딴 자리만 적어 둬요 (world.picked).
##  - 모닥불(Q)과 천막(I)은 어디에나 놓는 시설이에요. 불은 저절로 타 들어가고, 짐승은 쫓지만 밤에는 불빛이 죽은 것들을 불러요.
## 발자국은 world.tracks에 있어요: [자리, 간 쪽, 짐승, 찍힌 때, 무리, 왼발인지 오른발인지, 피]

const NONE := Vector2i(-1, -1)
const MOST := 520                 # 남겨 두는 발자국의 수
const LAST := 4200.0              # 발자국이 지워지기까지 (게임 안의 초)
const REGROW := 7200.0 * 4.0      # 딴 자리에 다시 나기까지
const BURN := 150.0               # 장작 한 토막(요리 한 번 치)이 타는 시간
const FULL := 16                  # 모닥불에 쌓을 수 있는 만큼
const WARM := 120.0               # 불기운이 닿는 거리
const TENT := 0.8                 # 천막 바닥의 잠자리

## 손질하면 나오는 것: 짐승마다 [물건, 수]
const HIDES := {
	"deer": ["rawhide", 2], "doe": ["rawhide", 2], "gorani": ["pelt", 1], "boar": ["rawhide", 2], "stray": ["pelt", 1], "pig": ["rawhide", 2], "sheep": ["rawhide", 1],
	"cow": ["rawhide", 4], "horse": ["rawhide", 4], "zebra": ["rawhide", 3], "giraffe": ["rawhide", 4], "elephant": ["rawhide", 6],
	"bear": ["pelt", 3], "tiger": ["pelt", 3], "lion": ["pelt", 3], "lioness": ["pelt", 2], "pigeon": ["feather", 3], "crow": ["feather", 3], "chicken": ["feather", 4],
}
const HOOFED: Array[String] = ["deer", "doe", "gorani", "boar", "pig", "sheep", "cow", "horse", "zebra", "giraffe"]

## 철마다 나는 것 [나무 밑, 트인 풀밭]: 물건 -> 흔한 정도
const GROWS := [
	[{"greens": 10, "mushroom": 2, "ginseng": 0.25}, {"greens": 8, "herb": 6}],
	[{"mushroom": 7, "badcap": 5, "berry": 4, "ginseng": 0.25}, {"herb": 7, "berry": 7}],
	[{"mushroom": 8, "badcap": 6, "acorn": 12, "ginseng": 0.25}, {"berry": 4, "herb": 4}],
	[{"acorn": 3}, {}],
]
const RARE := [110, 110, 90, 260]      # 이만큼에 한 칸
const PICK := {"greens": [2, "뜯기"], "mushroom": [2, "따기"], "badcap": [2, "따기"], "herb": [1, "캐기"], "berry": [3, "따기"], "acorn": [4, "줍기"], "ginseng": [1, "캐기"]}

var world: WorldMap
var player: Player
var _tick := 0.0
var _told := {}                   # 무리 -> 마지막으로 알아본 때


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	var secs := _tick
	_tick = 0.0
	tick(secs)


func tick(secs: float) -> void:
	while not world.tracks.is_empty() and world.now - world.tracks[0][3] > LAST:
		world.tracks.pop_front()
	if world.rain > 0.3 and not world.snowing() and not world.tracks.is_empty() and randf() < world.rain * secs:
		world.tracks.pop_front()              # 비가 씻어 내요
	world.fireside = false
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "U" and f["kind"] == "hearth" and Plumbing.warms(world, cell, f, player):
			world.fireside = true
		if f["type"] != "Q":
			continue
		burn(world, cell, f)
		if int(f["heat"]) > 0:
			_glow(cell, secs)
	var said := read(player)
	if said != "":
		player.message.emit(said)


## 불 하나가 둘레에 하는 일
func _glow(cell: Vector2i, secs: float) -> void:
	var at := world.center_of(cell)
	if player.level == 0 and world.floors.now == 0 and player.position.distance_to(at) < WARM:
		world.fireside = true
	for a: Animal in get_tree().get_nodes_in_group("animals"):
		if a.rec.is_empty() and not a.dead() and a.mind() in ["boar", "pack", "stalker", "shy"] and a.position.distance_to(at) < 260.0:
			a.startle(at)
	if world.darkness > 0.6 and world.roof_of(cell) == 0 and randf() < secs / 45.0:
		world.make_noise(at, 420.0)


# ---------------------------------------------------------------- 발자국

## 들짐승이 d만큼 걸었을 때 (animal.gd)
static func step(a: Animal, way: Vector2, d: float) -> void:
	var r := float(a.info()["r"])
	if r < 8.0 or not a.rec.is_empty():
		return
	a.trod += d
	if a.trod < r * 2.0:
		return
	a.trod = 0.0
	var hurt := a.health < a.max_health * 0.6
	if not _soft(a.world, a.position) and not hurt:
		return
	_print(a.world, [a.position, way, a.kind, a.world.now, a.herd, a.world.tracks.size() % 2, hurt])
	# 피를 흘리면서 달리면 점점 힘이 빠져요
	if hurt and a.mind() in ["shy", "boar"] and not a.info().has("heavy"):
		a.bleed(a.max_health * 0.0012)


static func _soft(w: WorldMap, at: Vector2) -> bool:
	var c := w.cell_of(at)
	return w.roof_of(c) == 0 and (",:".contains(w.tile_at(c)) or w.drift > 0.2)


static func _print(w: WorldMap, one: Array) -> void:
	w.tracks.append(one)
	if w.tracks.size() > MOST:
		w.tracks.pop_front()


## 새 무리가 나타나면, 내 가까이를 지나 거기까지 간 자취를 깔아요
static func trail(w: WorldMap, from: Vector2, herd: Array[Animal]) -> void:
	if herd.is_empty() or float(herd[0].info()["r"]) < 8.0:
		return
	var goal := herd[0].position
	var start := from + (goal - from).normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(180.0, 340.0)
	var bend := randf_range(-0.22, 0.22)
	var n := int(start.distance_to(goal) / 26.0)
	for a: Animal in herd.slice(0, 2):
		var aside := Vector2.from_angle(randf() * TAU) * 16.0
		var last := start + aside
		for i in range(1, n + 1):
			var k := float(i) / n
			var at := start.lerp(goal, k) + (goal - start).orthogonal() * bend * sin(k * PI) + aside * (1.0 + 0.5 * sin(i * 0.4))
			if _soft(w, at):
				_print(w, [at, (at - last).normalized(), a.kind, w.now - 900.0 * (1.0 - k), a.herd, i % 2, false])
			last = at
	w.tracks.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])


## 발밑의 자취를 알아봐요. 같은 무리는 한참 뒤에야 다시 말해요
func read(p: Player) -> String:
	if p.level > 0 or p.vehicle != null or p.dead or p.asleep or world.floors.now > 0 or world.tracks.is_empty():
		return ""
	for i in range(world.tracks.size() - 1, -1, -1):
		var t: Array = world.tracks[i]
		if p.position.distance_squared_to(t[0]) > 1100.0 or world.now - float(_told.get(t[4], -999.0)) < 150.0:
			continue
		_told[t[4]] = world.now
		return tell(world, t)
	return ""


static func tell(w: WorldMap, t: Array) -> String:
	var old: float = w.now - t[3]
	var way := Snares.toward(Vector2.ZERO, t[1])
	return "%s 발자국이다. %s. %s%s 갔다" % [Animal.KINDS[t[2]]["name"], "핏방울이 이어진다" if t[6] else ("방금 찍힌 것 같다" if old < 120.0 else ("아직 눅눅하다" if old < 900.0 else "가장자리가 말라 부스러진다")),
		way, "로" if way.ends_with("래") or way.ends_with("위") else "으로"]


static func draw_tracks(v: IsoView) -> void:
	var w := v.world
	if w.tracks.is_empty() or w.floors.now > 0:
		return
	var snow := w.drift > 0.2
	for t: Array in w.tracks:
		var at := v._iso(t[0])
		if not v._view.has_point(at) or not v.sight.sees(t[0]) and not v._see_all():
			continue
		var fade := clampf(1.3 - (w.now - float(t[3])) / LAST, 0.0, 1.0)
		var way: Vector2 = t[1]
		var out := way.orthogonal() * (1.0 if t[5] else -1.0)
		var size := float(Animal.KINDS[t[2]]["r"]) * 0.23
		var mid: Vector2 = t[0] + out * size * 1.9
		var col := Color(0.36, 0.42, 0.53, 0.6 * fade) if snow else Color(0.13, 0.09, 0.05, 0.46 * fade)
		if t[2] in HOOFED:
			for s: float in [-1.0, 1.0]:             # 갈라진 굽 두 쪽
				_mark(v, mid + out * s * size * 0.42, way.rotated(s * 0.16), size * 1.05, size * 0.36, col)
		else:
			_mark(v, mid, way, size * 0.62, size * 0.7, col)
			for k in 4:                              # 발바닥과 발가락 넷
				_mark(v, mid + way.rotated((k - 1.5) * 0.52) * size * 1.25, way, size * 0.3, size * 0.24, col)
		if t[6]:
			var h := hash(t[0])
			for k in 1 + h % 3:
				var d := Vector2.from_angle(float(h >> (k * 4) & 15) * 0.4) * (3.0 + float(h >> k & 7))
				v._m.poly(v._ellipse(v._iso(t[0] + d), 2.4 - k * 0.5, 1.3 - k * 0.25), Color(0.42, 0.05, 0.04, 0.75 * fade))


static func _mark(v: IsoView, at: Vector2, way: Vector2, long: float, wide: float, col: Color) -> void:
	var side := way.orthogonal() * wide
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0
		pts.append(v._iso(at + way * cos(a) * long + side * sin(a)))
	v._m.poly(pts, col)


# ---------------------------------------------------------------- 가죽

## 손질한 짐승에게서 [물건, 수]. 가죽은 날붙이가 있어야 벗겨요
static func skin(kind: String, blade: bool) -> Array:
	var got: Array = HIDES.get(kind, ["", 0])
	return got if blade or got[0] == "feather" else ["", 0]


# ---------------------------------------------------------------- 숲에서 나는 것

## 이 구역에 나 있는 것들: 칸 -> 물건. 철이 바뀌면 다시 셈해요
static func grown(w: WorldMap, s: Sector) -> Dictionary:
	if s.wild_of == w.season:
		return s.wild
	s.wild_of = w.season
	s.wild = {}
	if s.kind != Region.WILD or w.test_map:
		return s.wild
	for y in Sector.S:
		for x in Sector.S:
			if s.tiles[y * Sector.S + x] != "," or s.roof[y * Sector.S + x] > 0:
				continue
			var c := Vector2i(s.ox + x, s.oy + y)
			var h := absi(hash(Vector4i(c.x, c.y, w.seed, w.season)))
			if h % int(RARE[w.season]) != 0 or s.things.has(c):
				continue
			var id := _which(GROWS[w.season][0 if _under_tree(s, x, y) else 1], float(h / 1000 % 1000) / 1000.0)
			if id != "":
				s.wild[c] = id
	return s.wild


static func _under_tree(s: Sector, x: int, y: int) -> bool:
	for v in range(maxi(0, y - 1), mini(Sector.S, y + 2)):
		for u in range(maxi(0, x - 1), mini(Sector.S, x + 2)):
			if s.tiles[v * Sector.S + u] == "t":
				return true
	return false


static func _which(table: Dictionary, k: float) -> String:
	var sum := 0.0
	for id: String in table:
		sum += table[id]
	k *= sum
	for id: String in table:
		k -= table[id]
		if k <= 0.0:
			return id
	return ""


## 이 칸에 나 있는 것. 없거나 벌써 땄으면 ""
static func at(w: WorldMap, c: Vector2i) -> String:
	var s := w._sector_at(c)
	if s == null or s.wild_of != w.season or not s.wild.has(c) or w.now - float(w.picked.get(c, -REGROW)) < REGROW or w.tile_at(c) != ",":
		return ""
	return s.wild[c]


static func near(p: Player) -> Vector2i:
	if p.level > 0 or p.vehicle != null or p.world.floors.now > 0:
		return NONE
	var here := p.world.cell_of(p.position)
	for c: Vector2i in [here + p.facing, here]:
		if at(p.world, c) != "" and not p.world.barred(here, c - here):
			return c
	return NONE


static func hint(p: Player) -> String:
	var id := at(p.world, near(p))
	return "E: %s %s" % [Items.LIST[id]["name"], PICK[id][1]] if id != "" else ""


## E키
static func pick(p: Player) -> bool:
	var c := near(p)
	if c == NONE:
		return false
	if p.busy_hands():
		return true
	var id := at(p.world, c)
	p.begin_chore(5.0 if PICK[id][1] == "캐기" else 2.5, func() -> void:
		if at(p.world, c) != id:
			return
		p.world.picked[c] = p.world.now
		var n: int = maxi(1, PICK[id][0] - absi(hash(c)) % 2) + int(p.perk_f("forage", 0.0))
		p.gain_tree_xp("life", 5.0)
		p.add_item(id, n)
		p.message.emit("산삼이다. 손이 떨린다" if id == "ginseng" else "%s %d" % [Items.LIST[id]["name"], n]), "rustle")
	return true


static func draw_wild(v: IsoView, c: Vector2i, id: String) -> void:
	if not Art.ready():
		return
	var h := absi(hash(c))
	v._prop_art("o_%s/%d" % [id, h % 2], v._iso_t(c.x + 0.36 + float(h >> 3 & 7) * 0.04, c.y + 0.36 + float(h >> 6 & 7) * 0.04))


static func save_picked(w: WorldMap) -> Array:
	var out: Array = []
	for c: Vector2i in w.picked:
		if w.now - w.picked[c] < REGROW:
			out.append([c.x, c.y, w.picked[c]])
	return out


static func load_picked(w: WorldMap, a: Array) -> void:
	w.picked = {}
	for one: Array in a:
		w.picked[Vector2i(int(one[0]), int(one[1]))] = float(one[2])


# ---------------------------------------------------------------- 모닥불과 천막

## 지금까지 탄 만큼 덜어 내요
static func burn(w: WorldMap, cell: Vector2i, f: Dictionary) -> void:
	if int(f["heat"]) <= 0 or f["at"] <= 0.0:
		f["at"] = w.now
		return
	var one := BURN / (1.0 + 2.5 * (w.rain if w.roof_of(cell) == 0 else 0.0))
	var n := int((w.now - float(f["at"])) / one)
	if n > 0:
		f["heat"] = maxi(0, int(f["heat"]) - n)
		f["at"] += n * one
		w.touch(cell)


## 장작을 얹어요. 꺼진 불은 라이터로 붙이거나, 없으면 한참 비벼서 붙여요
static func feed(p: Player, cell: Vector2i) -> String:
	var w := p.world
	var f: Dictionary = w.facilities[cell]
	var wood := p.get_item("log") > 0            # 통나무부터 얹어요. 판자의 두 배쯤 타요
	if not wood and p.planks <= 0:
		return "땔 나무가 없다"
	if int(f["heat"]) >= FULL - 2:
		return "불길이 벌써 높다"
	var light := func() -> void:
		if not w.facilities.has(cell) or p.get_item("log" if wood else "plank") <= 0:
			return
		p.add_item("log" if wood else "plank", -1)
		if int(f["heat"]) <= 0:
			f["at"] = w.now
		f["heat"] = mini(FULL, int(f["heat"]) + (8 if wood else 4))
		w.touch(cell)
		Sfx.play("crackle", w.center_of(cell))
		p.message.emit("불길이 살아났다")
	if int(f["heat"]) > 0:
		light.call()
	elif p.stuff.get("lighter", 0) > 0:
		p.begin_chore(3.0, light, "step")
	elif w.rain > 0.2 and w.roof_of(cell) == 0:
		return "다 젖어서 비벼 봐야 불이 안 붙는다"
	else:
		p.begin_chore(18.0, light, "squeak")
		return "라이터가 없다. 나무를 비빈다"
	return ""


static func fire_word(f: Dictionary) -> String:
	var n := int(f.get("heat", 0))
	return "꺼진 모닥불" if n <= 0 else ("잉걸만 남은 모닥불" if n < 3 else "모닥불")


## 천막 안에서 자는 중인지
static func tented(p: Player) -> bool:
	return p.asleep and p.vehicle == null and p.world.facilities.get(p.world.cell_of(p.lying), {}).get("type", "") == "I"


static func draw_camp(v: IsoView, cell: Vector2i, f: Dictionary) -> void:
	var top := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	if f.get("type", "") == "I":
		v._prop_art("o_tent/%d" % (int(f.get("rot", 0)) % 4), top)
		return
	var n := int(f.get("heat", 0))
	v._prop_art("o_fire1/0" if n > 0 else "o_fire0/0", top)
	if n <= 0:
		return
	var big := 0.55 + 0.45 * minf(1.0, n / 8.0)
	v._m.poly(v._ellipse(top, 40.0 * big, 20.0 * big), Color(1.0, 0.5, 0.15, 0.10 + 0.02 * sin(v._time * 9.0)))
	for i in 7:                                  # 날름거리는 불꽃: 바깥은 붉고 속은 노래요
		var side := (i - 3) * 2.7 * big
		var tall := (30.0 - absf(i - 3) * 5.5 + 5.0 * sin(v._time * (7.0 + i) + i * 2.0)) * big
		var tip := top + Vector2(side * 0.5 + 3.0 * sin(v._time * 5.0 + i * 1.3), -4.0 - tall)
		for lay: Array in [[4.6, 1.0, Color(0.96, 0.36, 0.08, 0.5)], [3.0, 0.68, Color(1.0, 0.66, 0.16, 0.7)], [1.6, 0.4, Color(1.0, 0.93, 0.62, 0.85)]]:
			var foot := top + Vector2(side, -4.0)
			var up := foot.lerp(tip, lay[1])
			var w: float = lay[0] * big
			v._m.poly(PackedVector2Array([foot + Vector2(-w, 0), foot.lerp(up, 0.35) + Vector2(-w * 1.05, 0), up, foot.lerp(up, 0.35) + Vector2(w * 1.05, 0), foot + Vector2(w, 0), foot + Vector2(0, w * 0.6)]), lay[2])
	for i in 5:                                  # 튀는 불티
		var k := fmod(v._time * 0.8 + i * 0.21, 1.0)
		v._m.circle(top + Vector2(sin(i * 3.7 + k * 5.0) * 11.0, -14.0 - k * 46.0) * Vector2(big, 1.0), 1.0, Color(1.0, 0.72, 0.3, 1.0 - k))
	for i in 3:
		var k := fmod(v._time * 0.35 + i * 0.33, 1.0)
		v._m.circle(top + Vector2(sin(v._time + i * 2.0) * 5.0 + k * 14.0, -34.0 - k * 60.0), 5.0 + 9.0 * k, Color(0.5, 0.5, 0.5, 0.13 * (1.0 - k)))
