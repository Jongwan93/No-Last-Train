class_name Stadium
extends RefCounted
## 종합운동장. 대도시에 하나뿐인 네 구역짜리 큰 곳이에요. 사람들이 모여 버티던 대피소였는데 하룻밤에 무너졌어요.
## 수백 마리가 천막과 간이침대 사이에 쓰러진 채 자고 있어요 (zombie.gd의 dozing). 발소리나 큰 소리에 깨어나니까,
## 살금살금 들어가면 산더미 같은 구호물자를 꺼내 올 수 있고, 한 발만 쏘면 모두 일어나요.
## 모양은 네 구역을 합친 128칸 네모 안의 자리(u, v)로 정해요. 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const PART := {"stad_a": Vector2i(0, 0), "stad_b": Vector2i(1, 0), "stad_c": Vector2i(0, 1), "stad_d": Vector2i(1, 1)}
const PITCH := Rect2i(37, 48, 54, 36)           # 잔디밭
const CORE := Rect2i(43, 54, 42, 24)            # 모서리를 둥글리는 안쪽 네모
const EDGE := 10.0                              # CORE에서 관중석 첫 줄까지
const ROWS := 10
const MID := Vector2i(64, 66)
const SEATS := ["3f6d9c", "8f9698", "3f6d9c", "a8483c"]
const NOTES: Array[String] = [
	"게시판의 종이\n\n대피소 이용 안내\n1. 물린 사람은 스스로 말해 주십시오.\n2. 숨기면 모두가 위험합니다.\n\n아래에 누가 볼펜으로 적었다.\n말한 사람은 돌아오지 않았다.",
	"배급 장부\n\n1일째 2140명\n4일째 3015명\n6일째 3300명 넘음. 세는 것을 그만둠.\n7일째 (비어 있음)",
	"아이 글씨\n\n엄마 우리 C구역 14번 침대에 있어요\n담요가 초록색이에요\n불 꺼지면 무서우니까 빨리 와요",
	"무전 기록\n\n21:40 북문 폐쇄. 밖에서 미는 힘이 큼.\n21:52 안에서 비명. C구역.\n21:53 남문으로 몰림.\n21:55 문 열 수 없음. 다시 말한다, 열 수 없음.",
]


## (u, v)가 관중석 안쪽 끝에서 얼마나 바깥인지. 음수면 경기장 안
static func out_of(u: float, v: float) -> float:
	var p := Vector2(u + 0.5, v + 0.5)
	return p.distance_to(p.clamp(Vector2(CORE.position), Vector2(CORE.end))) - EDGE


## 관중석을 가로지르는 통로 (북 0, 동 1, 남 2, 서 3). 아니면 -1
static func way(u: int, v: int) -> int:
	if absi(u - MID.x) <= 2:
		return 0 if v < MID.y else 2
	if absi(v - MID.y) <= 2:
		return 3 if u < MID.x else 1
	return -1


## 남동쪽을 볼수록 1. 보는 사람 쪽의 관중석은 낮게 지어서 안이 보여요
static func front(u: int, v: int) -> float:
	var p := Vector2(u + 0.5, v + 0.5)
	var n := (p - p.clamp(Vector2(CORE.position), Vector2(CORE.end))).normalized()
	return smoothstep(-0.55, 0.55, n.x + n.y)


static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var part: Vector2i = PART[id]
	var o := Vector2i(s.ox, s.oy) - part * 64           # 네 구역의 왼쪽 위
	s.fill_rect(Rect2i(s.ox + (4 if part.x == 0 else 0), s.oy + (4 if part.y == 0 else 0), 60 if part.x == 0 else 62, 60 if part.y == 0 else 62), ".")
	var side: Array[Vector2i] = []                      # 자고 있는 놈이 누울 만한 칸
	for y in range(s.oy, s.oy + 64):
		for x in range(s.ox, s.ox + 64):
			var u := x - o.x
			var v := y - o.y
			var t := out_of(u, v)
			var c := Vector2i(x, y)
			if t < 0.0:
				if PITCH.has_point(Vector2i(u, v)):
					s.set_tile(c, ",")
				side.append(c)
			elif t < ROWS + 1.6:
				var w := way(u, v)
				if w >= 0:
					if t > ROWS and w in [0, 3]:
						Traces.put(s, c, "hesco", 0 if w == 0 else 1)      # 막아 버린 북문과 서문
					continue
				var f := front(u, v)
				if t >= ROWS:
					Traces.put(s, c, "swall", 0, {"up": roundf(lerpf(132.0, 62.0, f))})
				else:
					var n := int(t)
					var step := lerpf(11.0, 5.0, f)
					var d := Vector2(u - MID.x, v - MID.y).angle()
					Traces.put(s, c, "stand", _facing(u, v), {"up": roundf(8.0 + n * step), "seat": SEATS[posmod(floori(d / TAU * 24.0), 4)] if posmod(floori(d / TAU * 72.0), 6) != 0 else "",
						"low": roundf(8.0 + n * step) < 46.0})
	_camp(s, rng, o)
	_plaza(s, rng, id, o)
	_sleepers(s, rng, o, side)


## 의자가 바라보는 쪽 (0 남, 1 서, 2 북, 3 동)
static func _facing(u: int, v: int) -> int:
	var dx := u - clampi(u, CORE.position.x, CORE.end.x)
	var dy := v - clampi(v, CORE.position.y, CORE.end.y)
	if absi(dy) >= absi(dx):
		return 0 if dy < 0 else 2
	return 3 if dx < 0 else 1


## 잔디밭 위의 대피소: 천막 줄, 간이침대 줄, 배급소, 쓰러진 조명
static func _camp(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	var here := Rect2i(s.ox + 1, s.oy + 1, 62, 62)
	# 가운데 십자 길은 비워 둬요
	for bx in 5:
		for by in [0, 1, 2, 4, 5, 6]:
			var at := o + Vector2i(40 + bx * 5 + (3 if bx > 1 else 0), 50 + by * 5 - (2 if by > 3 else 0))
			if not here.has_point(at) or not here.has_point(at + Vector2i(4, 3)):
				continue
			var pick := posmod(hash([bx, by, s.key.x - s.key.y]), 10)
			if pick < 4:
				Traces.put_big(s, at, "tent", pick % 2)
			elif pick < 9:
				for i in 3:
					Traces.put(s, at + Vector2i(i + (1 if i > 1 else 0), 0), "cot", 1)
					Traces.put(s, at + Vector2i(i + (1 if i > 1 else 0), 2), "cot", 1)
	for bx in 3:
		for by in 7:
			var at := o + Vector2i(72 + bx * 5, 49 + by * 5)
			if here.has_point(at) and here.has_point(at + Vector2i(2, 1)) and absi(at.y - o.y - MID.y) > 3:
				Traces.put(s, at, "cot", 0)
				Traces.put(s, at + Vector2i(0, 2), "cot", 0)
				Traces.put(s, at + Vector2i(2, 0), "cot" if (bx + by) % 3 else "bodybag", 0)
	for e: Array in [["btent", 86, 50, 1], ["btent", 86, 76, 1]]:
		var at := o + Vector2i(e[1], e[2])
		if here.encloses(Rect2i(at, Vector2i(4, 4))):
			Traces.put_big(s, at, e[0], e[3])
	for e: Array in [["genset", 58, 45, 0], ["lightpost", 38, 45, 0], ["lightpost", 90, 45, 0], ["lightpost", 38, 87, 0], ["lightpost", 90, 86, 0], ["table", 60, 49, 0], ["table", 68, 49, 0], ["barrel", 57, 60, 0], ["barrel", 71, 72, 0],
			["board", 59, 86, 0], ["board", 69, 86, 0], ["drum", 55, 45, 0], ["drum", 56, 45, 0], ["mast", 31, 40, 0], ["mast", 97, 40, 0]]:
		var at := o + Vector2i(e[1], e[2])
		if s.has(at):
			Traces.put(s, at, e[0], e[3], {"text": NOTES[0]} if e[0] == "board" and e[1] == 59 else {})
	# 구호물자: 다들 쓸 틈도 없이 무너져서 아직 그대로예요
	for i in 26:
		var at := o + Vector2i(posmod(hash([i, "x", s.key.x >> 1]), 50) + 39, posmod(hash([i, "y", s.key.y >> 1]), 32) + 50)
		if s.has(at):
			Traces.pile(s, at, _relief(rng), i % 3 != 0)
	for i in NOTES.size() - 1:
		var at: Vector2i = o + [Vector2i(62, 47), Vector2i(55, 62), Vector2i(66, 86)][i]
		if s.has(at):
			Traces.put(s, at, "note", 0, {"text": NOTES[i + 1]})
	for i in 9:
		var at := o + Vector2i(38 + i * 3, 46)
		if s.has(at):
			Traces.put(s, at, "bodybag", 1)


static func _relief(rng: RandomNumberGenerator) -> Dictionary:
	return [{"can": rng.randi_range(2, 5), "water": 2}, {"bandage": rng.randi_range(2, 5), "disinfect": 1}, {"water": rng.randi_range(2, 4), "food": 2}, {"can": 3, "candle": 2},
		{"ammo:rifle": rng.randi_range(6, 16), "ammo:9mm": rng.randi_range(6, 14)}, {"bandage": 3, "food": 3}, {"fuel": 1, "part": 1}][rng.randi_range(0, 6)]


## 담 밖의 광장: 보조 체육관과 물자 창고, 군용차, 줄 서던 자리
static func _plaza(s: Sector, rng: RandomNumberGenerator, id: String, o: Vector2i) -> void:
	match id:
		"stad_a":
			Buildings.build(s, rng, Rect2i(o + Vector2i(9, 7), Vector2i(24, 15)), "gym", 1)
			Buildings.build(s, rng, Rect2i(o + Vector2i(40, 8), Vector2i(16, 11)), "convenience", 1)
			Places._trees(s, rng, Rect2i(o + Vector2i(5, 28), Vector2i(12, 32)), 0.1)
		"stad_b":
			Buildings.build(s, rng, Rect2i(o + Vector2i(72, 7), Vector2i(26, 15)), "depot", 1)
			Buildings.build(s, rng, Rect2i(o + Vector2i(106, 8), Vector2i(14, 11)), "office", 3)
			Places._trees(s, rng, Rect2i(o + Vector2i(113, 28), Vector2i(11, 32)), 0.1)
		"stad_c":
			Places._trees(s, rng, Rect2i(o + Vector2i(5, 70), Vector2i(12, 30)), 0.1)
			for v: Array in [["bus", 12, 112, 1.57], ["bus", 17, 112, 1.57], ["bus", 22, 112, 1.57], ["ambulance", 34, 108, 0.0], ["ambulance", 41, 108, 0.0], ["armytruck", 50, 114, 0.0], ["car", 30, 118, 1.57], ["suv", 35, 118, 1.57], ["van", 40, 118, 1.57]]:
				s._add_vehicle(rng, v[0], o + Vector2i(v[1], v[2]), v[3], 0.35)
		"stad_d":
			Places._trees(s, rng, Rect2i(o + Vector2i(113, 70), Vector2i(11, 30)), 0.1)
			for v: Array in [["armytruck", 78, 112, 0.0], ["apc", 86, 112, 0.0], ["jeep", 74, 118, 0.0], ["police", 96, 108, 1.57], ["car", 100, 118, 1.57], ["compact", 105, 118, 1.57], ["taxi", 110, 118, 1.57], ["bus", 118, 108, 1.57]]:
				s._add_vehicle(rng, v[0], o + Vector2i(v[1], v[2]), v[3], 0.35)
	# 남문 앞의 검문 줄과, 막힌 문 밖에 쌓인 짐
	for i in 12:
		for e: Array in [["jersey", 58, 104 + i, 1], ["jersey", 70, 104 + i, 1]]:
			if i % 4 != 3 and s.has(o + Vector2i(e[1], e[2])):
				Traces.put(s, o + Vector2i(e[1], e[2]), e[0], e[3])
	for e: Array in [["nest", 56, 105, 0], ["sand", 72, 105, 0], ["sand", 73, 105, 0], ["crates", 75, 106, 0], ["luggage", 60, 108, 0], ["stroller", 67, 110, 0], ["luggage", 66, 113, 0], ["trolley", 61, 116, 0],
			["luggage", 62, 29, 0], ["luggage", 65, 28, 0], ["stroller", 63, 27, 0], ["wire", 108, 62, 1], ["wire", 108, 70, 1], ["sand", 110, 63, 1], ["sand", 110, 69, 1]]:
		if s.has(o + Vector2i(e[1], e[2])):
			Traces.put(s, o + Vector2i(e[1], e[2]), e[0], e[3])


## 쓰러져 자는 놈들. 막힌 북문과 서문 쪽에 유난히 겹겹이 쌓여 있어요. 남문과 동문 바로 안쪽은 비어 있어요
static func _sleepers(s: Sector, rng: RandomNumberGenerator, o: Vector2i, side: Array[Vector2i]) -> void:
	for c in side:
		var p := c - o
		var crush := maxf(1.0 - Vector2(p - Vector2i(64, 42)).length() / 11.0, 1.0 - Vector2(p - Vector2i(33, 66)).length() / 10.0)
		var calm := minf(Vector2(p - Vector2i(64, 90)).length(), Vector2(p - Vector2i(96, 66)).length())
		if ".,".contains(s.tile_at(c)) and rng.randf() < (0.17 + maxf(0.0, crush) * 0.55) * smoothstep(4.0, 9.0, calm):
			Traces.foe(s, c, "%s~" % ["walker", "walker", "walker", "walker", "walker", "fat", "soldier", "half"][rng.randi_range(0, 7)] if rng.randf() < 0.75 else "walker~")
	for i in 5:
		Traces.foe(s, Vector2i(s.ox + rng.randi_range(8, 56), s.oy + rng.randi_range(8, 56)))


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

## 관중석 한 칸
static func draw_stand(v: IsoView, cell: Vector2i, t: Dictionary, alpha: float) -> void:
	var up: float = t["up"]
	var x := float(cell.x)
	var y := float(cell.y)
	var old := Region._hash(cell.x, cell.y) % 9
	v._slab(x, y, x + 1.0, y + 1.0, 0.0, up, Color(Color("8f8f88").darkened(0.02 * (old % 4)), alpha))
	if t["seat"] == "":
		return
	var col := Color(Color(String(t["seat"])).lerp(Color("8a877c"), 0.25 + 0.04 * old), alpha)
	for i in 2:
		if (old + i * 4) % 9 == 1:
			continue                    # 뜯겨 나간 의자
		var a := 0.08 + 0.48 * i
		var r: Array = [[a, 0.12, a + 0.36, 0.5], [0.5, a, 0.88, a + 0.36], [a, 0.5, a + 0.36, 0.88], [0.12, a, 0.5, a + 0.36]][t["rot"]]
		var b: Array = [[a, 0.06, a + 0.36, 0.14], [0.86, a, 0.94, a + 0.36], [a, 0.86, a + 0.36, 0.94], [0.06, a, 0.14, a + 0.36]][t["rot"]]
		if int(t["rot"]) in [0, 3]:
			v._slab(x + b[0], y + b[1], x + b[2], y + b[3], up, up + 12.0, col.darkened(0.12))
		v._slab(x + r[0], y + r[1], x + r[2], y + r[3], up, up + 5.0, col)
		if int(t["rot"]) in [1, 2]:
			v._slab(x + b[0], y + b[1], x + b[2], y + b[3], up, up + 12.0, col.darkened(0.12))


## 바깥벽 한 칸: 콘크리트 기둥과 유리 띠
static func draw_wall(v: IsoView, cell: Vector2i, t: Dictionary, alpha: float) -> void:
	var up: float = t["up"]
	var x := float(cell.x)
	var y := float(cell.y)
	var band := (cell.x + cell.y) % 6
	v._slab(x, y, x + 1.0, y + 1.0, 0.0, up - 22.0, Color(Color("a9aaa4") if band < 4 else Color("8b8d88"), alpha))
	v._slab(x, y, x + 1.0, y + 1.0, up - 22.0, up - 8.0, Color(Color("2f4552"), alpha))
	v._slab(x, y, x + 1.0, y + 1.0, up - 8.0, up, Color(Color("c4c6c0"), alpha))


## 잔디 위의 하얀 줄
static func draw_lines(v: IsoView) -> void:
	var w := v.world
	if w.plan == null or w.test_map or w.floors.now > 0:
		return
	var home: Vector2i = w.plan.stadium
	if home.x < 0:
		return
	var o := Vector2(home * 64)
	var mid := o + Vector2(PITCH.get_center())
	if (v.player.position / 48.0).distance_to(mid) > 75.0:
		return
	var r := Rect2(o + Vector2(PITCH.position) + Vector2(2, 2), Vector2(PITCH.size) - Vector2(4, 4))
	var c := r.get_center()
	var col := Color(0.92, 0.93, 0.88, 0.5)
	var loops: Array[PackedVector2Array] = [PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), PackedVector2Array([Vector2(c.x, r.position.y), Vector2(c.x, r.end.y)])]
	var ring := PackedVector2Array()
	for i in 33:
		ring.append(c + Vector2.from_angle(TAU * i / 32.0) * 5.5)
	loops.append(ring)
	for e: Array in [[r.position.x, 1.0], [r.end.x, -1.0]]:
		for b: Vector2 in [Vector2(8.0, 10.0), Vector2(3.0, 5.0)]:
			loops.append(PackedVector2Array([Vector2(e[0], c.y - b.y), Vector2(e[0] + e[1] * b.x, c.y - b.y), Vector2(e[0] + e[1] * b.x, c.y + b.y), Vector2(e[0], c.y + b.y)]))
	for l in loops:
		for i in l.size() - 1:
			# 닳아서 군데군데 끊겨요
			var n := maxi(1, ceili(l[i].distance_to(l[i + 1]) / 3.0))
			for k in n:
				var a := l[i].lerp(l[i + 1], float(k) / n)
				var b := l[i].lerp(l[i + 1], (k + 0.92) / n)
				v._m.line(v._iso_t(a.x, a.y), v._iso_t(b.x, b.y), Color(col, col.a * (0.55 + 0.45 * float(Region._hash(int(a.x), int(a.y)) % 5) / 4.0)), 3.0)
