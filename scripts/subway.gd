class_name Subway
extends RefCounted
## 도시와 마을을 전부 잇는 지하철: 터널, 역, 정비실, 비상구.
## 땅 밑은 지도 위쪽의 빈 자리(y가 음수인 구역)에 따로 있어요. 지상 구역 (x, y)의 바로 밑은 (x, y - DEEP)이에요.
## 노선은 지도를 만들 때 한 번 정하고(lay_lines), 땅속 구역은 가까이 가면 만들어요(build).
## 땅 위에는 역마다 계단 입구가 있어요(open_ways). 열차는 처음 며칠 만에 모두 멈췄어요.
## 이 파일은 다른 스레드에서도 돌아가니까 노드를 건드리면 안 돼요. 오르내리는 일은 underground.gd가 해요.

const S := 64
const GAP := 4                        # 지도와 땅속 사이의 빈 줄 (구역)
const DEEP := Region.SH + GAP         # 땅속은 지상 구역에서 이만큼 위에 있어요
enum { N = 1, E = 2, SO = 4, W = 8 }
const STEP := {N: Vector2i.UP, E: Vector2i.RIGHT, SO: Vector2i.DOWN, W: Vector2i.LEFT}
const BACK := {N: SO, SO: N, E: W, W: E}

## 바닥의 종류 (Sector.paving). 순서는 LOOKS와 같아요
enum { BED = 32, PLAT, EDGE_N, EDGE_S, HALL, OFFICE, TOILET, STORE, WORK, SHAFT, RUBBLE, TRAIN }
const LOOKS := [
	{"floor": "floor_bare", "tint": "6d6c6a", "wall": "tunnel", "paint": "5d5b57", "cap": "2a2927"},
	{"floor": "floor_tile", "tint": "c9c6bd", "wall": "metro", "paint": "cfd2cc", "cap": "4a4f50"},
	{"floor": "floor_tile", "tint": "c9c6bd", "wall": "metro", "paint": "cfd2cc", "cap": "4a4f50"},
	{"floor": "floor_tile", "tint": "c9c6bd", "wall": "metro", "paint": "cfd2cc", "cap": "4a4f50"},
	{"floor": "floor_marble", "tint": "b9b6ae", "wall": "metro", "paint": "cfd2cc", "cap": "4a4f50"},
	{"floor": "floor_vinyl", "tint": "a9aca4", "wall": "office", "paint": "b9bdb8", "cap": "4c5256"},
	{"floor": "floor_small", "tint": "a8c0c6", "wall": "bath", "paint": "b0ccd2", "cap": "4a7080"},
	{"floor": "floor_tile", "tint": "d6d6cc", "wall": "conv", "paint": "dfe2de", "cap": "5a4a7a"},
	{"floor": "floor_bare", "tint": "8b8880", "wall": "tunnel", "paint": "66635d", "cap": "2f2d2a"},
	{"floor": "floor_bare", "tint": "96938b", "wall": "tunnel", "paint": "66635d", "cap": "2f2d2a"},
	{"floor": "floor_bare", "tint": "544f49", "wall": "tunnel", "paint": "5d5b57", "cap": "2a2927"},
	{"floor": "floor_vinyl", "tint": "8d949a", "wall": "tunnel", "paint": "9aa4ab", "cap": "3b4247"},
]

## 역 이름의 뒷부분. 마을에는 역이 하나, 큰 도시에는 여럿이에요
const SUBS: Array[String] = ["역", "중앙역", "서문역", "동문역", "북문역", "남문역"]
## 도시 등급마다 역 자리 [중심에서 떨어진 구역 수, 이름]
const SPOTS := [
	[[0, 0, 0]],
	[[0, 0, 1], [-4, 1, 2]],
	[[0, 0, 1], [-6, -1, 2], [6, 1, 3]],
	[[0, 0, 1], [-10, 1, 2], [10, -1, 3], [1, -10, 4], [-1, 10, 5]],
]
const PLATFORM := [4, 5, 7, 7]             # 등급마다 승강장의 폭
const LONG := [[14, 49], [8, 55], [4, 59], [4, 59]]       # 승강장의 양 끝

const NOTES: Array[String] = [
	"구겨진 근무 일지\n\n6시 12분. 앞 역에서 신호가 안 온다.\n6시 40분. 승객들을 걸어서 내보내라는 지시.\n7시 5분. 앞쪽 터널에서 사람들이 되돌아온다. 뛰어온다.\n\n그 뒤로는 적혀 있지 않다.",
	"벽에 붙은 종이\n\n선로를 따라 걸을 사람들에게.\n전기는 끊겼으니 레일을 밟아도 된다.\n불은 하나만 켜라. 둘이면 멀리서도 보인다.\n역이 보이면 불부터 꺼라.",
	"수첩에서 찢은 장\n\n사흘째 땅 밑에 있다. 비도 안 오고 바람도 없다.\n밤이 와도 모른다. 그게 제일 좋다.\n\n어제부터 위쪽에서 발소리가 안 들린다.\n올라가 볼까 하다가 그만뒀다.",
	"정비공의 쪽지\n\n공구는 정비실에 두고 간다. 자물쇠는 안 채웠다.\n누구든 필요한 사람이 써라.\n수동 궤도차 도면은 내 서랍에 있었는데, 누가 가져갔더라.",
	"포장지 뒤에 쓴 글\n\n엄마, 다음 역까지 갔다가 안 열려 있으면 돌아올게.\n스물까지 다섯 번 세고 있어.\n\n옆에 작은 글씨로 줄이 그어져 있다. 다섯보다 훨씬 많다.",
	"안내문\n\n열차 운행이 중단되었습니다.\n승강장에서 기다리지 마시고 가까운 출구로 나가 주시기 바랍니다.\n\n아래에 누가 덧썼다. 출구에 있어요. 위에 많아요.",
]


# ---------------------------------------------------------------- 자리

## 땅속 구역인지
static func under(key: Vector2i) -> bool:
	return key.y < 0


static func down(key: Vector2i) -> Vector2i:
	return key - Vector2i(0, DEEP)


static func up(key: Vector2i) -> Vector2i:
	return key + Vector2i(0, DEEP) if key.y < 0 else key


## 땅속 칸 바로 위의 지상 칸 (이미 지상이면 그대로)
static func above(cell: Vector2i) -> Vector2i:
	return cell + Vector2i(0, DEEP * S) if cell.y < 0 else cell


static func look(code: int) -> Dictionary:
	return LOOKS[code - BED] if code >= BED and code - BED < LOOKS.size() else {}


# ---------------------------------------------------------------- 노선 (지도를 만들 때 한 번)

## plan.stops: 지상 구역 → 역 {"name", "town"(번호), "sub"(SUBS의 번호), "rank"}, plan.rails: 지상 구역 → 선로가 난 쪽, plan.shafts: 비상구가 있는 구역
static func lay_lines(plan: Region) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed + 86086
	var of_town: Array[Array] = []
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var mine: Array[Vector2i] = []
		for spot: Array in SPOTS[t["rank"]]:
			var key := _spot(plan, Vector2i(int(t["x"]) + spot[0], int(t["y"]) + spot[1]), t)
			if key.x < 0:
				continue
			mine.append(key)
			plan.stops[key] = {"name": String(t["name"]) + (" " if spot[2] > 0 else "") + SUBS[spot[2]], "town": i, "sub": spot[2], "rank": t["rank"]}
		of_town.append(mine)
	# 한 도시 안의 역들은 가운데 역에서 뻗어요.
	for mine in of_town:
		for i in range(1, mine.size()):
			_link(plan, mine[0], mine[i], rng)
	# 도시끼리는 가장 짧게 잇고, 가까운 이웃 몇 곳을 더 이어요.
	var linked: Array[int] = [0]
	var left: Array[int] = []
	for i in range(1, of_town.size()):
		left.append(i)
	var done := {}
	while not left.is_empty():
		var best := INF
		var pick := []
		for a in linked:
			for b in left:
				var d := _far(plan, a, b)
				if d < best:
					best = d
					pick = [a, b]
		linked.append(pick[1])
		left.erase(pick[1])
		done[Vector2i(pick[0], pick[1])] = true
	for a in of_town.size():
		var near := -1
		for b in of_town.size():
			if a != b and not done.has(Vector2i(a, b)) and not done.has(Vector2i(b, a)) and (near < 0 or _far(plan, a, b) < _far(plan, a, near)):
				near = b
		if near >= 0 and rng.randf() < 0.3:
			done[Vector2i(a, near)] = true
	for e: Vector2i in done:
		var from := Vector2i.ZERO
		var to := Vector2i.ZERO
		var best := INF
		for a: Vector2i in of_town[e.x]:
			for b: Vector2i in of_town[e.y]:
				var d := Vector2(a - b).length()
				if d < best:
					best = d
					from = a
					to = b
		if best < INF:
			_link(plan, from, to, rng)
	# 곧게 뻗은 들판 밑의 터널에는 가끔 비상구가 있어요.
	for key: Vector2i in plan.rails:
		var bits: int = plan.rails[key]
		if (bits == (E | W) or bits == (N | SO)) and not plan.stops.has(key) and posmod(hash([plan.seed, key.x, key.y, "shaft"]), 6) == 0 and _dry(plan, key):
			plan.shafts[key] = true
	_settle_folk(plan)
	_park(plan)


## 승강장을 막고 사는 사람들 (forts.gd의 KINDS). 시작한 곳에서 가까운 큰 역부터 종류를 돌아가며
const FOLK: Array[String] = ["market", "crew", "dark", "market", "dark", "crew", "market", "crew", "dark"]
const FOLK_NAME := {"market": "장터", "crew": "선로반", "dark": "불 끈 사람들"}

static func _settle_folk(plan: Region) -> void:
	var list: Array = plan.stops.keys().filter(func(k: Vector2i) -> bool: return plan.stops[k]["rank"] > 0 and int(plan.rails.get(k, 0)) & (E | W) == (E | W))
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - plan.start_key).length_squared()
		var db := (b - plan.start_key).length_squared()
		return da < db or da == db and a < b)
	var got: Array[Vector2i] = []
	for key: Vector2i in list:
		if got.size() >= FOLK.size():
			break
		if got.any(func(k: Vector2i) -> bool: return Vector2(k - key).length() < 14.0):
			continue
		plan.sites[down(key)] = "fort_" + FOLK[got.size()]
		got.append(key)


## 이 땅속 구역에 사는 사람들의 종류. 없으면 ""
static func folk(plan: Region, key: Vector2i) -> String:
	return String(plan.sites.get(key, "")).trim_prefix("fort_") if key.y < 0 and Era.traced() else ""


## 멈춰 선 막차. plan.trains: 지상 구역 → 전동차가 놓인 첫 줄 (28 = 북쪽 선로, 32 = 남쪽 선로). 세 칸짜리예요
const CAR := 18                       # 한 칸의 길이
const CARS := 3
const TRAIN_X := 4                    # 맨 앞 칸이 시작하는 칸
const TRAIN_END := TRAIN_X + (CAR + 1) * CARS - 2
const GATES: Array[int] = [3, 8, 13]  # 문이 시작하는 칸 (두 칸짜리)

static func _park(plan: Region) -> void:
	for key: Vector2i in plan.rails:
		var bits: int = plan.rails[key]
		if bits & (N | SO) or plan.shafts.has(key):
			continue
		var roll := posmod(hash([plan.seed, key.x, key.y, "train"]), 1000)
		var row := 28 if roll % 2 == 0 else 32
		if plan.sites.has(down(key)):
			plan.trains[key] = 28             # 여기 사람들은 전동차 안에서 자요
		elif plan.stops.has(key):
			if roll < [240, 480, 560, 700][plan.stops[key]["rank"]]:
				plan.trains[key] = row
		elif bits == (E | W) and roll < 110:
			plan.trains[key] = row


## 이 땅속 칸에 멈춰 선 전동차의 첫 줄(구역 안의 줄). 전동차가 없는 칸이면 -1
static func train_row(plan: Region, cell: Vector2i) -> int:
	if cell.y >= 0 or plan == null:
		return -1
	var row: int = plan.trains.get(up(Vector2i(cell.x >> 6, cell.y >> 6)), -1)
	var x := cell.x & 63
	var y := cell.y & 63
	return row if row >= 0 and y >= row and y < row + 4 and x >= TRAIN_X and x <= TRAIN_END else -1


static func _far(plan: Region, a: int, b: int) -> float:
	return Vector2(plan.towns[a]["x"] - plan.towns[b]["x"], plan.towns[a]["y"] - plan.towns[b]["y"]).length()


## 입구를 낼 만한 마른 들판인지
static func _dry(plan: Region, key: Vector2i) -> bool:
	return plan.kind_at(key) == Region.WILD and not plan.places.has(key) and not plan.sites.has(key) and not plan.is_wet(key)


## 이 자리에서 가장 가까운, 역을 지을 만한 구역
static func _spot(plan: Region, want: Vector2i, town: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := INF
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var key := want + Vector2i(dx, dy)
			var d := Vector2(dx, dy).length()
			if d >= near or not plan.has(key) or plan.stops.has(key) or plan.places.has(key) or plan.sites.has(key):
				continue
			var kind := plan.kind_at(key)
			if kind == Region.WILD or kind == Region.SETTLE or plan.town_at(key) != town or plan.is_wet(key) or plan.ash_at(key) > 0 and town["rank"] > 0:
				continue
			# 역의 양옆은 선로 자리라 다른 역이 바로 붙어 있으면 안 돼요.
			if plan.stops.has(key + Vector2i.LEFT) or plan.stops.has(key + Vector2i.RIGHT):
				continue
			near = d
			best = key
	return best


## 두 역을 이어요. 역에서는 동서로만 나가니까, 가로 - 세로 - 가로로 가고 세로로 갈 때는 다른 역을 피해요.
static func _link(plan: Region, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	if a.x > b.x:
		var c := a
		a = b
		b = c
	var mids: Array[int] = []
	for x in range(a.x + 1, b.x):
		mids.append(x)
	# 꺾는 자리는 가운데쯤에서 고르되, 안 되면 다른 데서라도
	var want := lerpf(a.x, b.x, rng.randf_range(0.3, 0.7))
	mids.sort_custom(func(p: int, q: int) -> bool: return absf(p - want) < absf(q - want))
	for k in range(1, 9):       # 위아래로 나란한 역은 옆으로 돌아서 이어요
		mids.append(b.x + k)
		mids.append(a.x - k)
	for mid in mids:
		if mid < 1 or mid > Region.SW - 2 or not _clear(plan, a.y, b.y, mid):
			continue
		_run_x(plan, a.x, mid, a.y)
		_run_y(plan, a.y, b.y, mid)
		_run_x(plan, mid, b.x, b.y)
		return


static func _clear(plan: Region, y0: int, y1: int, x: int) -> bool:
	if y0 == y1:
		return true
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		if plan.stops.has(Vector2i(x, y)):
			return false
	return true


static func _join(plan: Region, a: Vector2i, way: int) -> void:
	var b: Vector2i = a + STEP[way]
	plan.rails[a] = int(plan.rails.get(a, 0)) | way
	plan.rails[b] = int(plan.rails.get(b, 0)) | int(BACK[way])


static func _run_x(plan: Region, x0: int, x1: int, y: int) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1)):
		_join(plan, Vector2i(x, y), E)


static func _run_y(plan: Region, y0: int, y1: int, x: int) -> void:
	for y in range(mini(y0, y1), maxi(y0, y1)):
		_join(plan, Vector2i(x, y), SO)


## 이 구역에서 그 방향으로 선로를 따라가면 처음 나오는 역들 [역 구역, 몇 구역 떨어졌는지]. 가까운 것부터
static func next_stops(plan: Region, key: Vector2i, way: int) -> Array[Array]:
	var out: Array[Array] = []
	if int(plan.rails.get(key, 0)) & way == 0:
		return out
	var queue: Array[Array] = [[key + STEP[way], 1]]
	var seen := {key: true}
	while not queue.is_empty() and out.size() < 3:
		var at: Array = queue.pop_front()
		if seen.has(at[0]):
			continue
		seen[at[0]] = true
		if plan.stops.has(at[0]):
			out.append(at)
			continue
		for d: int in STEP:
			if int(plan.rails.get(at[0], 0)) & d:
				queue.append([at[0] + STEP[d], at[1] + 1])
	return out


## 승강장에 붙은 노선도의 글
static func map_text(plan: Region, key: Vector2i) -> String:
	var out := "노선도\n\n이 역: %s\n" % plan.stops[key]["name"]
	for way: int in [W, E]:
		var next := next_stops(plan, key, way)
		out += "\n%s 선로  " % ("서쪽" if way == W else "동쪽")
		if next.is_empty():
			out += "여기가 끝이다"
		else:
			var names: PackedStringArray = []
			for one in next:
				names.append(plan.stops[one[0]]["name"])
			out += ", ".join(names)
	return out + "\n\n선로는 모든 마을로 이어져 있다."


# ---------------------------------------------------------------- 선로와 출구의 자리

const MID := 32.0

## 이 방향들로 뻗은 선로의 가운데 줄들 (구역 안의 칸 좌표). 선로는 두 줄이고 간격이 네 칸이에요
static func tracks(bits: int) -> Array[PackedVector2Array]:
	if _tracks.has(bits):
		return _tracks[bits]
	var out: Array[PackedVector2Array] = []
	if bits & E and bits & W:
		for v: float in [30.0, 34.0]:
			out.append(_straight(Vector2(0, v), Vector2(S, v)))
	if bits & N and bits & SO:
		for v: float in [30.0, 34.0]:
			out.append(_straight(Vector2(v, 0), Vector2(v, S)))
	for pair: Array in [[E, SO, Vector2(42, 42), PI], [W, SO, Vector2(22, 42), -PI * 0.5], [W, N, Vector2(22, 22), 0.0], [E, N, Vector2(42, 22), PI * 0.5]]:
		if not (bits & int(pair[0]) and bits & int(pair[1])):
			continue
		var c: Vector2 = pair[2]
		for r: float in [8.0, 12.0]:
			var line := PackedVector2Array()
			var from: float = pair[3]
			var a := c + Vector2.from_angle(from) * r
			var b := c + Vector2.from_angle(from + PI * 0.5) * r
			line.append_array(_straight(_rim(a), a))
			for i in range(1, 24):
				line.append(c + Vector2.from_angle(from + PI * 0.5 * i / 24.0) * r)
			line.append_array(_straight(b, _rim(b)))
			out.append(line)
	if out.is_empty():
		# 끝 역: 한쪽으로만 나가요.
		for v: float in [30.0, 34.0]:
			if bits & E:
				out.append(_straight(Vector2(3, v), Vector2(S, v)))
			elif bits & W:
				out.append(_straight(Vector2(0, v), Vector2(S - 3, v)))
			elif bits & N:
				out.append(_straight(Vector2(v, 0), Vector2(v, S - 3)))
			elif bits & SO:
				out.append(_straight(Vector2(v, 3), Vector2(v, S)))
	_tracks[bits] = out
	return out


static var _tracks := {}


static func _straight(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(1, ceili(a.distance_to(b) / 2.0))
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n))
	return out


## 굽이의 끝에서 곧게 나가 구역의 가장자리에 닿는 자리. 굽이의 끝은 언제나 가로나 세로로 30이나 34에 있어요
static func _rim(p: Vector2) -> Vector2:
	if is_equal_approx(p.x, 30.0) or is_equal_approx(p.x, 34.0):
		return Vector2(p.x, 0.0 if p.y < MID else float(S))
	return Vector2(0.0 if p.x < MID else float(S), p.y)


## 이 땅속 구역의 출구 계단 칸들 [칸, 몇 번 출구, 오르는 쪽(0 북, 1 남)]. 땅 위의 v 칸과 짝이에요
static func exits(plan: Region, surface: Vector2i) -> Array[Array]:
	var o := down(surface) * S
	var out: Array[Array] = []
	if plan.stops.has(surface):
		var rank: int = plan.stops[surface]["rank"]
		var wide: int = PLATFORM[rank]
		var top := 27 - wide - (0 if rank == 0 else 11)
		for x in 2:
			out.append([o + Vector2i(31 + x, top), 0, 0])
		if rank > 0:
			for x in 2:
				out.append([o + Vector2i(31 + x, 36 + wide), 1, 1])
	elif plan.shafts.has(surface):
		var a := shaft_at(plan, surface)
		out.append([o + (Vector2i(a + 1, 23) if int(plan.rails[surface]) == (E | W) else Vector2i(25, a - 1)), 0, 0])
	return out


static func shaft_at(plan: Region, surface: Vector2i) -> int:
	return 14 + posmod(hash([plan.seed, surface.x, surface.y, "at"]), 34)


# ---------------------------------------------------------------- 땅속 구역 짓기

static func build(plan: Region, key: Vector2i) -> Sector:
	var s := Sector.new(key)
	s.tiles.fill(" ")
	s.kind = Region.WILD
	s.town = -1
	s.built = true
	var over := up(key)
	s.tier = plan.tier_at(Vector2i(s.ox + 32, s.oy + 32))
	var rng := RandomNumberGenerator.new()
	rng.seed = Region._hash(over.x * 6007 + plan.seed, over.y * 90001 + 77)
	var bits: int = plan.rails.get(over, 0)
	_bore(s, bits)
	var kind := folk(plan, key)
	if plan.stops.has(over):
		_station(s, rng, plan, over, bits, kind)
	else:
		_tunnel(s, rng, plan, over, bits)
	if plan.trains.has(over):
		_train(s, rng, plan.trains[over], plan.stops[over]["rank"] if plan.stops.has(over) else -1, kind)
	if kind != "":
		_camp_in(s, rng, fort_plan(plan, key))
	_clear_rails(s, bits)
	_shell(s)
	return s


## 선로 위에 저절로 떨어진 큰 물건은 치워 둬요. 사람이 쌓은 더미와 선로의 끝은 그대로예요
static func _clear_rails(s: Sector, bits: int) -> void:
	var cells := {}
	for line in tracks(bits):
		for p in line:
			for d: Vector2 in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4)]:
				cells[Vector2i(s.ox + clampi(floori(p.x + d.x), 0, 63), s.oy + clampi(floori(p.y + d.y), 0, 63))] = true
	for y in S:
		for x in S:
			var c := Vector2i(s.ox + x, s.oy + y)
			if s.things.has(c) and cells.has(c) and s.things[c]["id"] in ["drum", "cot", "luggage", "stroller", "mpillar"] and s.paving[y * S + x] == BED:
				if s.tiles[y * S + x] == "J":
					s.tiles[y * S + x] = "f"
				s.things.erase(c)


static func _fill(s: Sector, x0: int, y0: int, x1: int, y1: int, code: int) -> void:
	for y in range(maxi(0, y0), mini(S - 1, y1) + 1):
		for x in range(maxi(0, x0), mini(S - 1, x1) + 1):
			s.tiles[y * S + x] = "f"
			s.paving[y * S + x] = code


## 선로가 지나는 굴
static func _bore(s: Sector, bits: int) -> void:
	if bits & E and bits & W:
		_fill(s, 0, 28, 63, 35, BED)
	elif bits == E:
		_fill(s, 2, 28, 63, 35, BED)
	elif bits == W:
		_fill(s, 0, 28, 61, 35, BED)
	if bits & N and bits & SO:
		_fill(s, 28, 0, 35, 63, BED)
	elif bits == N:
		_fill(s, 28, 0, 35, 61, BED)
	elif bits == SO:
		_fill(s, 28, 2, 35, 63, BED)
	for pair: Array in [[E, SO, Vector2(42, 42), 28, 28], [W, SO, Vector2(22, 42), 22, 28], [W, N, Vector2(22, 22), 22, 22], [E, N, Vector2(42, 22), 28, 22]]:
		if not (bits & int(pair[0]) and bits & int(pair[1])):
			continue
		for y in range(pair[4], int(pair[4]) + 14):
			for x in range(pair[3], int(pair[3]) + 14):
				var d := Vector2(x + 0.5, y + 0.5).distance_to(pair[2])
				if d > 5.7 and d < 14.2:
					_fill(s, x, y, x, y, BED)
		if pair[0] == E:
			_fill(s, 42, 28, 63, 35, BED)
		else:
			_fill(s, 0, 28, 21, 35, BED)
		if pair[1] == SO:
			_fill(s, 28, 42, 35, 63, BED)
		else:
			_fill(s, 28, 0, 35, 21, BED)
	# 갈림길 한가운데에 남은 자투리 바위를 치워요.
	for i in 3:
		for y in range(20, 44):
			for x in range(20, 44):
				if s.tiles[y * S + x] == " " and int(s.tiles[y * S + x - 1] == "f") + int(s.tiles[y * S + x + 1] == "f") + int(s.tiles[(y - 1) * S + x] == "f") + int(s.tiles[(y + 1) * S + x] == "f") >= 3:
					_fill(s, x, y, x, y, BED)


## 바닥 둘레의 바위를 벽으로
static func _shell(s: Sector) -> void:
	for y in S:
		for x in S:
			var t := s.tiles[y * S + x]
			if t == " " or t == "w":
				continue
			for dy in range(maxi(0, y - 1), mini(S - 1, y + 1) + 1):
				for dx in range(maxi(0, x - 1), mini(S - 1, x + 1) + 1):
					if s.tiles[dy * S + dx] == " ":
						s.tiles[dy * S + dx] = "w"


static func _put(s: Sector, x: int, y: int, id: String, rot := 0, more := {}) -> bool:
	return Traces.put(s, Vector2i(s.ox + x, s.oy + y), id, rot, more)


static func _wall(s: Sector, x: int, y: int, id: String, art: String, wide: int, z: float, more := {}) -> void:
	var one := {"id": id, "art": art, "wide": wide, "side": 0, "z": z}
	one.merge(more)
	s.things[Vector2i(s.ox + x, s.oy + y)] = one


## 가구 하나. rot = 등을 댄 쪽 (0 북, 1 동, 2 남, 3 서)
static func _furn(s: Sector, rng: RandomNumberGenerator, x: int, y: int, id: String, rot := 0) -> void:
	var c := Vector2i(s.ox + x, s.oy + y)
	if s.tile_at(c) != "f" or s.things.has(c):
		return
	s.set_tile(c, "u")
	var kind: String = Buildings.FURNITURE[id]["loot"]
	s.furniture[c] = {"type": id, "rot": rot, "items": Buildings.roll(rng, kind, s.tier) if rng.randf() < Buildings.left_over(s.tier) else {}, "searched": kind == ""}


static func _bag(s: Sector, rng: RandomNumberGenerator, x: int, y: int) -> void:
	var items := Buildings.roll(rng, ["seat", "clothes", "snack", "desk", "cash", "medicine"][rng.randi_range(0, 5)], s.tier)
	if not items.is_empty():
		Traces.pile(s, Vector2i(s.ox + x, s.oy + y), items)


static func _dead(s: Sector, rng: RandomNumberGenerator, x: int, y: int) -> void:
	_put(s, x, y, "blood", 0, {"n": rng.randi_range(0, 3)})


static func _station(s: Sector, rng: RandomNumberGenerator, plan: Region, over: Vector2i, bits: int, kind := "") -> void:
	var stop: Dictionary = plan.stops[over]
	var rank: int = stop["rank"]
	var wide: int = PLATFORM[rank]
	var x0: int = LONG[rank][0]
	var x1: int = LONG[rank][1]
	var north := 27 - wide          # 북쪽 승강장 뒷벽의 줄
	var south := 36 + wide
	_fill(s, x0, north + 1, x1, 26, PLAT)
	_fill(s, x0, 27, x1, 27, EDGE_N)
	_fill(s, x0, 36, x1, 36, EDGE_S)
	_fill(s, x0, 37, x1, south - 1, PLAT)
	for e: Array in exits(plan, over):
		var c: Vector2i = e[0]
		s.set_tile(c, "^")
		s.paving[(c.y - s.oy) * S + c.x - s.ox] = PLAT
		s.things[c] = {"id": "mup", "rot": e[2], "n": e[1]}
	# 선로가 끝나는 쪽의 막음대
	for v in [29, 33]:
		if bits & W == 0:
			_put(s, 3, v, "mstop", 1)
			_put(s, 3, v + 1, "mstop", 1)
		if bits & E == 0:
			_put(s, 60, v, "mstop", 1)
			_put(s, 60, v + 1, "mstop", 1)
	# 기둥
	for x in range(x0 + 4, x1 - 2, 6):
		if absi(x - 31) < 3:
			continue
		_put(s, x, 27 - mini(3, wide - 2), "mpillar")
		_put(s, x, 36 + mini(3, wide - 2), "mpillar")
	# 역 이름과 노선도 (보이는 벽은 북쪽 벽뿐이에요)
	var plate := func(x: int, y: int, low := false) -> void:
		# 앞이 보이게 낮게 자른 벽에는 작게 붙여요.
		var how := {"k": 0.74} if low else {}
		_wall(s, x, y, "plate", "plate_%d" % Region.TOWN_NAMES.find(plan.towns[stop["town"]]["name"]), 2, 8 if low else 44, how)
		_wall(s, x + 2, y, "plate", "platesub_%d" % int(stop["sub"]), 2, 8 if low else 44, how)
	var text := map_text(plan, over)
	if rank == 0:
		plate.call(22, north + 1)
		plate.call(39, north + 1)
		_wall(s, 28, north + 1, "mmap", "metromap", 2, 38, {"text": text})
		_wall(s, 34, north + 1, "msignexit", "exitsign", 1, 54)
	else:
		_hall(s, rng, plan, over, north, rank, plate, text, kind != "")
		for x in range(x0 + 5, x1 - 4, 14):
			if not (x >= 17 and x <= 27 or x >= 34 and x <= 43):
				plate.call(x, north + 1, true)
		plate.call(30, north + 1, true)
	# 기다리던 자리
	for x in range(x0 + 2, x1 - 1, 5):
		if rng.randf() < 0.55 and not (x >= 20 and x <= 43):
			_furn(s, rng, x, north + 1, "bench", 0)
		if rng.randf() < 0.5 and absi(x - 31) > 3:
			_furn(s, rng, x + 1, south - 1, ["bench", "bench", "drinkmachine", "plant"][rng.randi_range(0, 3)], 2)
	if rank > 0:
		_furn(s, rng, x0 + 1, north + 1, "drinkmachine", 0)
		_furn(s, rng, x1 - 1, north + 1, "drinkmachine", 0)
	if kind != "":
		return
	# 떠난 사람들의 자취
	for i in 5 + rank * 3:
		var x := rng.randi_range(x0, x1)
		var y := rng.randi_range(north + 2, 26) if rng.randf() < 0.5 else rng.randi_range(37, south - 2)
		if absi(x - 31) < 3:
			continue
		match rng.randi_range(0, 6):
			0, 1: _put(s, x, y, "luggage")
			2: _put(s, x, y, "trash")
			3: _put(s, x, y, "stroller")
			4: _dead(s, rng, x, y)
			_: _bag(s, rng, x, y)
	if rng.randf() < 0.6:
		_put(s, rng.randi_range(x0 + 1, x1 - 1), rng.randi_range(north + 2, 25), "note", 0, {"text": NOTES[rng.randi_range(0, NOTES.size() - 1)]})


## 개찰구가 있는 맞이방과 그 양옆의 방들
static func _hall(s: Sector, rng: RandomNumberGenerator, plan: Region, over: Vector2i, north: int, rank: int, plate: Callable, text: String, lived := false) -> void:
	var y0 := north - 10
	var y1 := north - 1
	_fill(s, 16, y0, 47, y1, HALL)
	# 승강장으로 나가는 개찰구: 기계 사이로 한 사람씩 지나가요
	for gate: int in [20, 37]:
		_fill(s, gate, north, gate + 6, north, HALL)
		for i in range(0, 7, 2):
			_put(s, gate + i, north, "mgate")
	for x: int in [17, 43]:
		plate.call(x, y0)
	_wall(s, 28, y0, "mmap", "metromap", 2, 38, {"text": text})
	_wall(s, 34, y0, "msignexit", "exitsign", 1, 54)
	for x: int in [23, 24, 25, 38, 39]:
		if rng.randf() < 0.85:
			_put(s, x, y0, "mticket")
	for x: int in [22, 41]:
		_put(s, x, y0 + 5, "mpillar")
		_put(s, x + (6 if x == 22 else -6), y0 + 5, "mpillar")
	for i in 3:
		_furn(s, rng, 29 + i * 2, y0 + 6, "bench", 0)
	# 역무실과 화장실
	_fill(s, 5, y0, 14, y0 + 4, OFFICE)
	_fill(s, 5, y0 + 6, 14, y1, TOILET)
	_door(s, rng, 15, y0 + 2)
	_door(s, rng, 15, y0 + 7)
	for one: Array in [[5, 0, "desk", 0], [7, 0, "cabinet", 0], [9, 0, "locker", 0], [10, 0, "locker", 0], [12, 0, "firstaid", 0], [5, 3, "sofa", 3], [8, 4, "desk", 2]]:
		_furn(s, rng, one[0], y0 + int(one[1]), one[2], one[3])
	for i in 4:
		_furn(s, rng, 6 + i * 2, y0 + 6, "toilet", 0)
	for i in 3:
		_furn(s, rng, 6 + i * 2, y1, "sink", 2)
	# 편의점과 기계실
	_fill(s, 49, y0, 58, y0 + 4, STORE)
	_door(s, rng, 48, y0 + 2)
	for one: Array in [[50, 0, "gondola", 0], [51, 0, "gondola", 0], [53, 0, "opencase", 0], [54, 0, "opencase", 0], [56, 0, "magazines", 0], [51, 4, "register", 2], [54, 2, "shelf", 0], [55, 2, "shelf", 0], [58, 3, "icebox", 1]]:
		_furn(s, rng, one[0], y0 + int(one[1]), one[2], one[3])
	_fill(s, 49, y0 + 6, 58, y1, WORK)
	_door(s, rng, 48, y0 + 8)
	for one: Array in [[50, 0, "toolbench", 0], [52, 0, "rack", 0], [53, 0, "rack", 0], [56, 0, "machine", 0], [58, 2, "crates", 1]]:
		_furn(s, rng, one[0], y0 + 6 + int(one[1]), one[2], one[3])
	for at: Vector2i in [Vector2i(9, 2), Vector2i(53, 3), Vector2i(10, 8), Vector2i(54, 8)]:
		if not lived and rng.randf() < 0.4 + 0.1 * rank:
			s.foes.append([s.ox + at.x, s.oy + y0 + at.y, "walker"])


static func _door(s: Sector, rng: RandomNumberGenerator, x: int, y: int) -> void:
	s.tiles[y * S + x] = "o" if rng.randf() < 0.3 else "d"
	s.paving[y * S + x] = HALL


# ---------------------------------------------------------------- 터널

static func _tunnel(s: Sector, rng: RandomNumberGenerator, plan: Region, over: Vector2i, bits: int) -> void:
	var wide := bits == (E | W)
	if not wide and bits != (N | SO):
		_litter(s, rng, 5)
		return
	# at(a, b): a = 선로를 따라, b = 선로를 가로질러
	if plan.shafts.has(over):
		var a := shaft_at(plan, over)
		if wide:
			_fill(s, a, 24, a + 2, 26, SHAFT)
			_fill(s, a + 1, 27, a + 1, 27, SHAFT)
		else:
			_fill(s, 24, a, 26, a + 2, SHAFT)
			_fill(s, 27, a + 1, 27, a + 1, SHAFT)
		for e: Array in exits(plan, over):
			var c: Vector2i = e[0]
			s.set_tile(c, "^")
			s.paving[(c.y - s.oy) * S + c.x - s.ox] = SHAFT
			s.things[c] = {"id": "mup", "rot": 0, "n": 0}
			_wall(s, c.x - s.ox - 1, c.y - s.oy + 1, "msignexit", "exitsign", 1, 50)
		_litter(s, rng, 3)
		return
	if plan.trains.has(over):
		_litter(s, rng, 5)
		return
	var roll := rng.randf()
	if roll < 0.24:
		_workroom(s, rng, wide)
		_litter(s, rng, 3)
	elif roll < 0.38:
		_collapse(s, rng, wide)
	elif roll < 0.5:
		_camp(s, rng, wide)
	else:
		_litter(s, rng, rng.randi_range(2, 7))


static func _litter(s: Sector, rng: RandomNumberGenerator, n: int) -> void:
	for i in n * 6:
		if n <= 0:
			return
		var x := rng.randi_range(1, 62)
		var y := rng.randi_range(1, 62)
		if s.tiles[y * S + x] != "f":
			continue
		n -= 1
		match rng.randi_range(0, 9):
			0, 1: _put(s, x, y, "trash")
			2, 3: _put(s, x, y, "luggage")
			4: _put(s, x, y, "cone")
			5: _dead(s, rng, x, y)
			6: _put(s, x, y, "note", 0, {"text": NOTES[rng.randi_range(0, NOTES.size() - 1)]})
			7: _put(s, x, y, "drum")
			_: _bag(s, rng, x, y)


## 정비실. 문이 하나뿐이라 닫으면 숨을 돌릴 수 있어요
static func _workroom(s: Sector, rng: RandomNumberGenerator, wide: bool) -> void:
	var a := rng.randi_range(10, 44)
	var set_of: Array = [["toolbench", 0], ["rack", 1], ["locker", 3], ["locker", 4], ["cabinet", 6], ["firstaid", 7]]
	if wide:
		_fill(s, a, 21, a + 8, 25, WORK)
		_fill(s, a + 4, 26, a + 4, 26, WORK)
		_door(s, rng, a + 4, 27)
		for one: Array in set_of:
			_furn(s, rng, a + int(one[1]), 21, one[0], 0)
		_furn(s, rng, a, 24, "bed" if rng.randf() < 0.4 else "crates", 3)
		_furn(s, rng, a + 8, 24, "desk", 1)
		s.foes.append([s.ox + a + 3, s.oy + 23, "walker"])
		_put(s, a + 5, 23, "note", 0, {"text": _work_note(rng)})
		if rng.randf() < 0.4:
			_wreck(s, a + 2, 30, 0.0)
	else:
		_fill(s, 19, a, 25, a + 6, WORK)
		_fill(s, 26, a + 3, 26, a + 3, WORK)
		_door(s, rng, 27, a + 3)
		for one: Array in set_of:
			if int(one[1]) < 7:
				_furn(s, rng, 19 + int(one[1]), a, one[0], 0)
		_furn(s, rng, 19, a + 5, "bed" if rng.randf() < 0.4 else "crates", 3)
		_furn(s, rng, 21, a + 6, "desk", 2)
		s.foes.append([s.ox + 22, s.oy + a + 3, "walker"])
		_put(s, 23, a + 4, "note", 0, {"text": _work_note(rng)})
		if rng.randf() < 0.4:
			_wreck(s, 30, a + 1, PI * 0.5)


static func _work_note(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	return NOTES[3] if roll < 0.45 else (Railcar.DRAWING if roll < 0.7 else NOTES[2])


## 정비실 앞 선로에 버려진, 축이 어긋난 궤도차. 고칠 줄 알면 다시 굴러가요
static func _wreck(s: Sector, x: int, y: int, dir: float) -> void:
	s.vehicles.append({"id": "%d,%d,%d" % [s.key.x, s.key.y, s.vehicles.size()], "kind": "handcar", "x": (s.ox + x) * 48.0, "y": (s.oy + y) * 48.0,
		"dir": dir, "fuel": 0.0, "hp": 0.0, "air": false, "tint": 0})


## 천장이 내려앉은 자리. 한쪽 선로는 살아 있어요
static func _collapse(s: Sector, rng: RandomNumberGenerator, wide: bool) -> void:
	var a := rng.randi_range(18, 46)
	var side := rng.randi_range(0, 1)
	for k in range(-6, 7):
		var deep := 4.7 - absf(k) * 0.42 + rng.randf_range(-0.9, 0.3)
		for b in 8:
			if b > deep + 0.6:
				continue
			var across := 28 + (b if side == 0 else 7 - b)
			var x := a + k if wide else across
			var y := across if wide else a + k
			s.paving[y * S + x] = RUBBLE
			if b < deep - 1.2 or (b < deep and rng.randf() < 0.6):
				s.tiles[y * S + x] = "R"
	_litter(s, rng, 3)


## 땅 밑에서 버티던 사람들의 자리. 앞뒤로 굴을 막았는데, 한쪽이 뚫렸어요
static func _camp(s: Sector, rng: RandomNumberGenerator, wide: bool) -> void:
	var a := rng.randi_range(16, 36)
	var at := func(along: int, across: int) -> Vector2i:
		return Vector2i(along, across) if wide else Vector2i(across, along)
	var broken := rng.randi_range(0, 1)
	var hole: int = [30, 33][rng.randi_range(0, 1)]      # 한쪽 선로는 뚫려 있어요
	for end in 2:
		for b in range(28, 36):
			if end == broken and absi(b - hole) < 2:
				continue
			if end != broken and b == hole:
				continue                 # 드나들던 틈
			var c: Vector2i = at.call(a + end * 12, b)
			_put(s, c.x, c.y, Traces.HEAPS[rng.randi_range(0, Traces.HEAPS.size() - 1)], 1 if wide else 0)
	for i in 3:
		var c: Vector2i = at.call(a + 3 + i * 3, 28)
		_put(s, c.x, c.y, "cot", 0 if wide else 1)
		c = at.call(a + 3 + i * 3, 35)
		if rng.randf() < 0.6:
			_put(s, c.x, c.y, "mattress", 0 if wide else 1)
	var mid: Vector2i = at.call(a + 6, 32)
	_put(s, mid.x, mid.y, "drum")
	for i in 2:
		var c: Vector2i = at.call(a + 4 + i * 4, 31 + i)
		Traces.pile(s, Vector2i(s.ox + c.x, s.oy + c.y), Buildings.roll(rng, ["food", "medicine", "tools", "parts"][rng.randi_range(0, 3)], s.tier))
		var d: Vector2i = at.call(a + 5 + i * 3, 33 - i * 3)
		_dead(s, rng, d.x, d.y)
		s.foes.append([s.ox + d.x, s.oy + d.y, "walker"])
	var n: Vector2i = at.call(a + 8, 30)
	_put(s, n.x, n.y, "note", 0, {"text": NOTES[[1, 2, 4][rng.randi_range(0, 2)]]})


# ---------------------------------------------------------------- 멈춰 선 막차

const TRAIN_NOTES: Array[String] = [
	"기관사의 수첩\n\n0시 31분. 마지막 역 발차.\n0시 38분. 3호차에서 비상벨. 승객 한 명이 쓰러졌다고 한다.\n0시 41분. 3호차와 연락이 안 된다. 2호차 벨도 울린다.\n0시 44분. 정지. 문은 열지 않았다.\n\n열어 달라고 두드린다. 어느 쪽에서 두드리는지 모르겠다.",
	"구겨진 영수증 뒤\n\n문 열지 마세요.\n저 물렸어요. 옆 사람도요.\n밖에 있는 분, 정말로 열지 마세요.",
	"휴대폰 메모를 옮겨 적은 종이\n\n막차 탔어. 자리 있어. 금방 가.\n앞 칸에서 누가 소리를 질러.\n불 꺼졌다. 다들 조용해졌어.\n조용한 게 더 무서워.",
]

## 전동차 세 칸. 벽은 "w", 문은 "d"와 "o"이고 바닥의 종류는 모두 TRAIN이에요. 문은 바깥이 바닥인 데에만 있어요.
## 닫힌 칸에는 막차를 탄 사람들이 그대로 있어요. kind = 여기서 사는 사람들이 있으면 그 종류
static func _train(s: Sector, rng: RandomNumberGenerator, row: int, rank: int, kind: String) -> void:
	for x in range(TRAIN_X, TRAIN_END + 1):
		for b in 4:
			var c := Vector2i(s.ox + x, s.oy + row + b)
			if s.things.has(c):
				s.things.erase(c)
			s.loot.erase(Vector3i(c.x, c.y, 0))
			s.tiles[(row + b) * S + x] = "w" if b == 0 or b == 3 else "f"
			s.paving[(row + b) * S + x] = TRAIN
	var pried := rng.randi_range(0, CARS - 1) if kind == "" and rng.randf() < 0.45 else -1      # 누가 벌써 억지로 연 칸
	for car in CARS:
		var x0 := TRAIN_X + car * (CAR + 1)
		for x: int in [x0, x0 + CAR - 1]:
			for b in [1, 2]:
				s.tiles[(row + b) * S + x] = "w"
			if car > 0 and x == x0 or car < CARS - 1 and x > x0:
				s.tiles[(row + 2) * S + x] = "o" if kind != "" or rng.randf() < 0.5 else "d"
		for g in GATES:
			for out: Array in [[0, -1], [3, 1]]:
				var y: int = row + out[0]
				var open: bool = kind != "" and out[0] == 0 or car == pried and rng.randf() < 0.45
				for i in 2:
					if s.tiles[(y + out[1]) * S + x0 + g + i] in ["f", "J"] and not s.things.has(Vector2i(s.ox + x0 + g + i, s.oy + y + out[1])):
						s.tiles[y * S + x0 + g + i] = "o" if open else "d"
		if car == CARS - 1:
			# 운전실
			s.tiles[(row + 1) * S + x0 + 15] = "w"
			s.tiles[(row + 2) * S + x0 + 15] = "d"
			if kind == "":
				_put(s, x0 + 16, row + 1, "note", 0, {"text": TRAIN_NOTES[0]})
				s.foes.append([s.ox + x0 + 16, s.oy + row + 2, "walker"])
		if kind != "":
			for x in range(x0 + 2, x0 + 14, 4):
				if rng.randf() < 0.8:
					_put(s, x, row + 2, "mattress", 0)
			continue
		for i in rng.randi_range(2, 4):
			_bag(s, rng, x0 + rng.randi_range(1, 14), row + rng.randi_range(1, 2))
		for i in rng.randi_range(1, 3):
			_put(s, x0 + rng.randi_range(1, 14), row + rng.randi_range(1, 2), ["luggage", "blood", "blood", "stroller"][rng.randi_range(0, 3)], 0, {"n": rng.randi_range(0, 3)})
		if car < CARS - 1 and rng.randf() < 0.3:
			_put(s, x0 + rng.randi_range(5, 12), row + 1, "note", 0, {"text": TRAIN_NOTES[rng.randi_range(1, 2)]})
		var many: int = rng.randi_range(6, 10) + maxi(0, rank)
		if car == pried:
			many = rng.randi_range(1, 3)
		for i in many:
			var who := "walker"
			var luck := rng.randf()
			if luck < 0.06:
				who = "half"
			elif luck < 0.13:
				who = "kid"
			s.foes.append([s.ox + x0 + rng.randi_range(1, 14), s.oy + row + rng.randi_range(1, 2), who])


# ---------------------------------------------------------------- 승강장 사람들

## 역 하나를 통째로 막고 사는 사람들의 자리. forts.gd가 traces.gd의 fort_plan과 똑같이 써요.
## 선로의 양 끝을 막고 문을 냈어요: "gate"(서쪽), "back"(동쪽). spot(deep, along)의 deep은 서쪽 벽에서, along은 맨 윗줄에서 세요
static func fort_plan(plan: Region, key: Vector2i) -> Dictionary:
	var kind := folk(plan, key)
	var over := up(key)
	if kind == "" or not plan.stops.has(over):
		return {}
	var wide: int = PLATFORM[plan.stops[over]["rank"]]
	var top := 27 - wide - 11
	var south := 36 + wide
	var o := key * S
	var rect := Rect2i(o + Vector2i(3, top), Vector2i(58, south - top + 1))
	return {"kind": kind, "rect": rect, "hold": rect, "out": Vector2i.LEFT, "west": true, "deep": 58, "wide": rect.size.y - 4, "first": 0, "under": true, "top": top, "south": south,
		"gate": [o + Vector2i(3, 33), o + Vector2i(3, 34)], "back": [o + Vector2i(60, 33), o + Vector2i(60, 34)], "box": o + Vector2i(1, 30), "box2": o + Vector2i(62, 30),
		"mend": "heap_metal", "yard": [6, 28 - wide - top, 46, south - 29 + wide], "weak": [o + Vector2i(3, 32), o + Vector2i(3, 35), o + Vector2i(60, 32)], "note": o + Vector2i(31, 38),
		"posts": [[o + Vector2i(5, 32), "", Vector2.LEFT], [o + Vector2i(58, 32), "", Vector2.RIGHT], [o + Vector2i(5, 35), "", Vector2.LEFT], [o + Vector2i(58, 35), "", Vector2.RIGHT]]}


static func _camp_in(s: Sector, rng: RandomNumberGenerator, f: Dictionary) -> void:
	var kind: String = f["kind"]
	var south: int = f["south"]
	var north: int = int(f["top"]) + 11
	var walls: Array = {"market": ["heap_cart", "heap_fridge", "heap_metal", "heap_sofa"], "crew": ["heap_metal", "heap_metal", "heap_boards"], "dark": ["tall_doors", "tall_junk", "tall_closet", "tall_metal"]}[kind]
	for x: int in [3, 60]:
		for y in range(28, 36):
			var c := Vector2i(s.ox + x, s.oy + y)
			s.things.erase(c)
			s.tiles[y * S + x] = "f"
			_put(s, x, y, "gate" if c in f["gate"] or c in f["back"] else walls[rng.randi_range(0, walls.size() - 1)], 1)
	for one: Array in [[1, 1], [62, -1]]:
		_put(s, one[0], 30, "offer")
		_put(s, one[0] + one[1], 35, "board", 1, {"word": {"market": "look", "crew": "check", "dark": "keepout"}[kind], "text": {
			"market": "골판지에 쓴 글\n\n%s\n\n물건 바꿉니다. 사람은 안 바꿉니다.\n무기는 넣고 오세요. 외상 없음.",
			"crew": "안전모에 테이프로 붙인 글\n\n%s\n\n선로 작업 중. 천천히 걸어올 것.\n레일을 뜯어 가는 사람은 다리를 뜯어 간다.",
			"dark": "까맣게 칠한 판자에 긁은 글\n\n%s\n\n불을 꺼라.\n불을 끄면 사람으로 치고, 켜면 그것들로 친다."}[kind] % FOLK_LINE[kind]})
	# 양쪽 승강장의 살림. 벽에서 한두 칸 떨어진 데에 놓고, 가운데 길은 비워 둬요
	var goods: Array = {
		"market": ["table", "table", "laundry", "table", "bucket", "tent"],
		"crew": ["drum", "table", "tires", "bucket", "table"],
		"dark": ["mattress", "cot", "tall_closet", "mattress", "shrine", "cot"]}[kind]
	for x in range(8, 57, 4):
		if x >= 27 and x <= 35:
			continue
		_put(s, x, north + 2, goods[rng.randi_range(0, goods.size() - 1)], 0)
		_put(s, x + 1, south - 2, goods[rng.randi_range(0, goods.size() - 1)], 0)
	# 맞이방: 장터는 좌판이 줄지어 있고, 선로반은 일터, 불 끈 사람들은 잠자리를 칸칸이 막아 뒀어요
	var hall: Array = {
		"market": ["table", "gondola", "table", "laundry", "shelf", "table", "crates", "opencase"],
		"crew": ["toolbench", "table", "rack", "tires", "machine", "drum"],
		"dark": ["tall_closet", "mattress", "cot", "tall_doors", "mattress"]}[kind]
	for y: int in [int(f["top"]) + 4, int(f["top"]) + 8]:
		for x in range(18, 47, 2 if kind == "market" else 3):
			if x >= 29 and x <= 34 or rng.randf() < 0.2:
				continue
			var id: String = hall[(x + y + rng.randi_range(0, 2)) % hall.size()]
			if Traces.THINGS.has(id) and id != "crates":
				_put(s, x, y, id, 0)
			else:
				_furn(s, rng, x, y, id, 0)
	for x: int in [24, 39]:
		if kind != "dark":
			_put(s, x, int(f["top"]) + 6, "barrel")
	var shelves: Array = {
		"market": ["gondola", "shelf", "opencase", "register", "crates", "icebox"],
		"crew": ["toolbench", "rack", "machine", "crates", "locker"],
		"dark": ["cabinet", "crates", "sofa"]}[kind]
	for x in range(6, 58, 4):
		if (x < 28 or x > 35) and rng.randf() < (0.85 if kind != "dark" else 0.4):
			_furn(s, rng, x, south - 1, shelves[rng.randi_range(0, shelves.size() - 1)], 2)
	if kind != "dark":
		for x: int in [14, 48]:
			_put(s, x, 38, "barrel")
			_put(s, x + 1, 38, "pot")
	for c: Vector2i in s.things:
		if (f["rect"].has_point(c) or c == f["box"] or c == f["box2"]) and not Traces.THINGS[s.things[c]["id"]].get("wall", false):
			s.things[c]["owner"] = 1


const FOLK_LINE := {"market": "여기부터 장터", "crew": "여기부터 선로반", "dark": "여기부터 우리 어둠"}


# ---------------------------------------------------------------- 땅 위의 입구

## 이 지상 구역에 아직 없는 입구를 내요. 새로 만든 구역에도, 예전에 저장한 구역에도 불러요.
static func open_ways(s: Sector, plan: Region) -> void:
	if not (plan.stops.has(s.key) or plan.shafts.has(s.key)):
		return
	var have := {}
	for c: Vector2i in s.things:
		if s.things[c]["id"] == "mhole":
			have[int(s.things[c]["n"])] = true
	var want := {}
	for e: Array in exits(plan, s.key):
		want[int(e[1])] = want.get(int(e[1]), 0) + 1
	for n: int in want:
		if not have.has(n):
			_entrance(s, plan, n, want[n])


## n번 출구. 북쪽 출구(0)는 북쪽으로, 남쪽 출구(1)는 남쪽으로 열려 있어요. wide = 계단의 폭
## 계단을 다 내려가면 걷던 쪽 그대로 승강장에 나와요.
static func _entrance(s: Sector, plan: Region, n: int, wide: int) -> void:
	var stop: bool = plan.stops.has(s.key)
	var south := n == 1 or not stop          # 비상구는 남쪽으로 열려요
	var w := wide + 2
	var cols := PackedInt32Array()           # 칸마다 그 위쪽까지의 막힌 칸 수 (넓은 네모를 빨리 살펴보려고)
	cols.resize((S + 1) * (S + 1))
	var road := cols.duplicate()
	var walk := cols.duplicate()
	var cross := cols.duplicate()
	var gates := cols.duplicate()
	for y in S:
		for x in S:
			var c := Vector2i(s.ox + x, s.oy + y)
			var bad := not s.is_open(c) or s.roof[y * S + x] > 0 or s.things.has(c) or s.loot.has(Vector3i(c.x, c.y, 0)) or s.sealed(c)
			if s.start_cell.x >= 0 and Vector2(c - s.start_cell).length() < 8.0:
				bad = true
			var i := (y + 1) * (S + 1) + x + 1
			cols[i] = cols[i - 1] + cols[i - S - 1] - cols[i - S - 2] + int(bad)
			var p := s.paving[y * S + x]
			var paved := s.tiles[y * S + x] == "."
			road[i] = road[i - 1] + road[i - S - 1] - road[i - S - 2] + int(paved and p != Sector.WALK and p != Sector.STALL)
			walk[i] = walk[i - 1] + walk[i - S - 1] - walk[i - S - 2] + int(paved and p == Sector.WALK or s.tiles[y * S + x] in ["k", "l", "x"])
			gates[i] = gates[i - 1] + gates[i - S - 1] - gates[i - S - 2] + int(s.tiles[y * S + x] in ["d", "o"])
			cross[i] = cross[i - 1] + cross[i - S - 1] - cross[i - S - 2] + int(paved and p in [Sector.ZEBRA_X, Sector.ZEBRA_Y])
	var count := func(sum: PackedInt32Array, x0: int, y0: int, x1: int, y1: int) -> int:
		return sum[y1 * (S + 1) + x1] - sum[y0 * (S + 1) + x1] - sum[y1 * (S + 1) + x0] + sum[y0 * (S + 1) + x0]
	var aim := Vector2(32, 18 if n == 0 else 44)
	var best := INF
	var at := Vector2i(-1, -1)
	for loose in 2:                          # 둘레가 다 트인 자리가 없으면 좁은 데라도
		for y in range(2, S - 6):
			for x in range(2, S - w - 2):
				var top := y - (1 if south else 2)
				if count.call(cols, x, y, x + w, y + 3) > 0 or count.call(cols, x, y - 2 if not south else y + 3, x + w, y if not south else y + 5) > 0:
					continue
				# 한쪽이 건물 벽에 붙는 것은 괜찮지만, 문 앞이나 좁은 틈은 막지 않아요.
				if loose == 0 and (count.call(cols, x - 1, top, x + w + 1, top + 6) > 6 or count.call(gates, maxi(0, x - 2), maxi(0, y - 3), mini(S, x + w + 2), mini(S, y + 6)) > 0):
					continue
				# 인도나 풀밭에 붙어야 해요. 차도만 있는 한복판이나 건널목은 피해요.
				var on_road: int = count.call(road, x, y, x + w, y + 3)
				var beside: int = count.call(walk, x - 1, y - 1, x + w + 1, y + 4)
				var score: float = Vector2(x + w * 0.5, y + 1.5).distance_to(aim) + on_road * 7.0 - mini(beside, 8) * 2.5 + (90.0 if on_road >= w * 3 - 2 else 0.0) + (40.0 if count.call(cross, maxi(0, x - 4), maxi(0, y - 4), mini(S, x + w + 4), mini(S, y + 7)) > 0 else 0.0)
				if score < best and not _car_near(s, x, y, w):
					best = score
					at = Vector2i(x, y)
		if at.x >= 0:
			break
	if at.x < 0:
		return
	var o := Vector2i(s.ox + at.x, s.oy + at.y)
	# 차도에 걸친 자리는 인도로 넓혀요.
	for y in range(-1, 4):
		for x in range(-1, w + 1):
			var i := (at.y + y) * S + at.x + x
			if s.tiles[i] == ".":
				s.paving[i] = Sector.WALK
	var rows := [0, 1, 2] if south else [2, 1, 0]      # 뒷난간, 깊은 칸, 얕은 칸
	for x in w:
		_fence(s, o + Vector2i(x, rows[0]), 0 if south else 3)
	for r: int in [rows[1], rows[2]]:
		_fence(s, o + Vector2i(0, r), 1)
		_fence(s, o + Vector2i(w - 1, r), 2)
	for x in range(1, w - 1):
		s.things[o + Vector2i(x, rows[1])] = {"id": "mhole", "rot": 0 if south else 1, "n": n}
		s.set_tile(o + Vector2i(x, rows[1]), "v")
		s.things[o + Vector2i(x, rows[2])] = {"id": "mstep", "rot": 0 if south else 1}
	# 팻말은 옆 난간의 끝에
	var post := o + Vector2i(0 if south else w - 1, rows[2])
	s.things[post]["id"] = "msign"
	if stop:
		s.things[post]["text"] = "%s\n\n%s\n지하철 %d번 출구. 계단이 캄캄한 땅 밑으로 이어진다." % [plan.stops[s.key]["name"], "-".repeat(18), n + 1]
	else:
		s.things[post]["text"] = "지하 선로 비상구\n\n관계자 외 출입 금지. 비상시에는 누구나 이용할 수 있습니다."


static func _fence(s: Sector, c: Vector2i, rot: int) -> void:
	s.things[c] = {"id": "mrail", "rot": rot, "under": s.tile_at(c)}
	s.set_tile(c, "J")


static func _car_near(s: Sector, x: int, y: int, w: int) -> bool:
	for dy in [0, 2, 4]:
		for dx in [0, w - 1]:
			if s._vehicle_near(Vector2i(s.ox + x + dx, s.oy + y + dy), 4.0):
				return true
	return false


# ---------------------------------------------------------------- 물어보기

static func place_name(plan: Region, key: Vector2i) -> String:
	var at := up(key)
	if plan.stops.has(at):
		return plan.stops[at]["name"] + ("" if folk(plan, key) == "" else " " + FOLK_NAME[folk(plan, key)])
	return "지하철 선로"


## 땅속의 좀비 밀도. 역에는 막차를 기다리던 사람이 많았고, 터널에는 드문드문 있어요
static func density(plan: Region, key: Vector2i) -> float:
	var at := up(key)
	if folk(plan, key) != "":
		return 0.0
	if plan.stops.has(at):
		return [0.4, 0.75, 1.1, 1.5][plan.stops[at]["rank"]]
	if not plan.rails.has(at):
		return 0.0
	return 0.3 if plan.kind_at(at) != Region.WILD else 0.14
