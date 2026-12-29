class_name Railcar
extends RefCounted
## 선로 위를 달리는 것들: 수동 궤도차와, 기름으로 가는 기동차 (지상의 철길은 railway.gd).
## 수동 궤도차: 손잡이를 번갈아 눌러서 선로 위를 달리는 수레 (Vehicle의 "handcar").
##  - 선로(subway.gd의 tracks)만 따라가요. 핸들은 없고, 갈림길에서 A / D로 몸을 기울인 쪽으로 가요.
##  - 연료가 안 드는 대신 숨이 차요. 일행이 함께 저으면 더 빠르고 덜 지쳐요.
##  - 앞이 막히면(멈춘 전동차, 닫힌 문, 무너진 돌) 서요. 세워 두고 들어서 옆 선로로 옮길 수 있어요.
##  - 공학 기술 "궤도차"를 배우거나, 선로반에게 배우거나, 도면을 찾아 익혀야 만들고 고칠 수 있어요.

const TILE := 48.0
const S := 64.0
const KINDS: Array[String] = ["handcar", "railbus"]
const LONG := 1.12                    # 가운데에서 앞 끝까지 (칸)
const LEAN := 2.5                     # 기울인 쪽을 기억하는 시간(초)
const COAST := 0.16                   # 손을 떼면 줄어드는 힘 (가속의 몇 배). 쇠바퀴라 오래 굴러가요
const AHEAD := 3.0                    # 갈라지는지 이만큼(칸) 앞을 보고 정해요
const CHORE := 9.0

const DRAWING := "기름때 묻은 도면\n\n수동 궤도차. 두 사람이 마주 서서 손잡이를 번갈아 누른다.\n\n바퀴는 안쪽 턱이 레일에 걸리게. 가운데 축에 크랭크를 물리고, 크랭크는 손잡이 대에 잇는다.\n판자 여섯 장이면 바닥은 된다.\n\n구석에 연필로 적혀 있다. 혼자서도 굴러간다. 팔이 아플 뿐이다."


## 이 땅속 자리의 구역에 놓인 선로들
static func _lines(world: WorldMap, key: Vector2i) -> Array[PackedVector2Array]:
	if world.plan == null or world.test_map:
		return [] as Array[PackedVector2Array]
	if key.y >= 0:
		return Railway.tracks(world.plan, key)
	return Subway.tracks(int(world.plan.rails.get(Subway.up(key), 0)))


static func _key(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / S), floori(at.y / S))


static func length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in line.size() - 1:
		sum += line[i].distance_to(line[i + 1])
	return sum


## 선로를 s칸만큼 따라간 자리와 그 방향 [자리, 방향]
static func along(line: PackedVector2Array, s: float) -> Array:
	var left := maxf(0.0, s)
	for i in line.size() - 1:
		var d := line[i].distance_to(line[i + 1])
		if left <= d or i == line.size() - 2:
			var way := (line[i + 1] - line[i]).normalized()
			return [line[i] + way * minf(left, d), way]
		left -= d
	return [Vector2.ZERO, Vector2.RIGHT]


## 선로에서 이 자리(구역 안의 칸 좌표)와 가장 가까운 데 [떨어진 거리, 따라간 길이, 방향]
static func nearest(line: PackedVector2Array, at: Vector2) -> Array:
	var best := [INF, 0.0, Vector2.RIGHT]
	var sum := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var p := Geometry2D.get_closest_point_to_segment(at, a, b)
		var d := p.distance_to(at)
		if d < best[0]:
			best = [d, sum + a.distance_to(p), (b - a).normalized()]
		sum += a.distance_to(b)
	return best


## 이 자리(픽셀)에서 far칸 안의 가장 가까운 선로 {"key", "line", "s", "sign", "at", "way"}. 없으면 빈 사전.
## heading을 주면 그쪽을 향하는 방향을 앞으로 쳐요. skip = 이만큼보다 가까운 선로는 빼요 (옆 선로를 찾을 때)
static func find(world: WorldMap, pos: Vector2, heading: Vector2, far: float, skip := -1.0) -> Dictionary:
	var c := pos / TILE
	var key := _key(c)
	var o := Vector2(key) * S
	var best := far
	var out := {}
	var lines := _lines(world, key)
	for i in lines.size():
		var n := nearest(lines[i], c - o)
		if n[0] >= best or n[0] <= skip or absf(n[2].dot(heading)) < 0.5:
			continue
		best = n[0]
		var sg := 1.0 if n[2].dot(heading) >= 0.0 else -1.0
		out = {"key": key, "line": i, "s": n[1], "sign": sg, "at": (o + along(lines[i], n[1])[0]) * TILE, "way": n[2] * sg}
	return out


## 선로 위의 한 자리에서 d칸 나아간 자리. 구역의 경계를 넘으면 이어지는 선로로 가요. 더 못 가면 빈 사전.
## lean = 기울인 쪽 (-1 왼쪽, 1 오른쪽). 갈림길에서 그쪽 선로를 골라요. 안 기울이면 가장 곧은 쪽
static func advance(world: WorldMap, on: Dictionary, d: float, lean := 0.0) -> Dictionary:
	var lines := _lines(world, on["key"])
	if on["line"] >= lines.size():
		return {}
	var line := lines[on["line"]]
	var s: float = on["s"] + d * on["sign"]
	var long := length(line)
	var o := Vector2(on["key"]) * S
	if s >= 0.0 and s <= long:
		var a := along(line, s)
		return {"key": on["key"], "line": on["line"], "s": s, "sign": on["sign"], "at": (o + a[0]) * TILE, "way": a[1] * on["sign"]}
	var rest := (s - long) if s > long else -s
	var edge := o + (line[-1] if s > long else line[0])
	# go = 움직이는 쪽. 경계 바로 너머의 구역에서 이어지는 선로를 찾아요.
	var go: Vector2 = (1.0 if s > long else -1.0) * along(line, long if s > long else 0.0)[1]
	var next := _key(edge + go * 0.5)
	if next == on["key"]:
		return {}                      # 선로의 끝
	var no := Vector2(next) * S
	var best := -INF
	var out := {}
	var all := _lines(world, next)
	for i in all.size():
		for end in 2:
			var at: Vector2 = all[i][0] if end == 0 else all[i][-1]
			if (no + at).distance_to(edge) > 0.1:
				continue
			var n := length(all[i])
			var last: Vector2 = along(all[i], n)[1] if end == 0 else -along(all[i], 0.0)[1]
			# 곧은 선로가 먼저고, 몸을 기울였으면 그쪽으로 굽는 선로가 먼저예요
			var score := go.dot(last) + lean * go.cross(last) * 3.0
			if score > best:
				best = score
				var walk := minf(rest, n)
				var ns := walk if end == 0 else n - walk
				var a := along(all[i], ns)
				var sg := (1.0 if end == 0 else -1.0) * (1.0 if d >= 0.0 else -1.0)
				out = {"key": next, "line": i, "s": ns, "sign": sg, "at": (no + a[0]) * TILE, "way": a[1] * sg}
	return out


## 지금 자리에서 갈라지는 다른 선로 가운데 기울인 쪽으로 가는 것. 없으면 그대로
static func fork(world: WorldMap, on: Dictionary, dir: float, lean: float) -> Dictionary:
	if lean == 0.0:
		return on
	var lines := _lines(world, on["key"])
	var here: Vector2 = on["at"] / TILE - Vector2(on["key"]) * S
	var go: Vector2 = on["way"] * dir
	var mine := advance(world, on, AHEAD * dir)
	var tip: Vector2 = mine["at"] / TILE if not mine.is_empty() else on["at"] / TILE + go * AHEAD
	var best := 0.2
	var out := on
	for i in lines.size():
		if i == on["line"]:
			continue
		var n := nearest(lines[i], here)
		if n[0] > 0.12 or absf(n[2].dot(on["way"])) < 0.99:
			continue
		var sg := 1.0 if n[2].dot(on["way"]) > 0.0 else -1.0
		var one := {"key": on["key"], "line": i, "s": n[1], "sign": sg, "at": on["at"], "way": on["way"]}
		var there := advance(world, one, AHEAD * dir)
		if there.is_empty():
			continue
		var side := go.cross(there["at"] / TILE - tip) * lean
		if side > best:
			best = side
			out = one
	return out


## 이 자리에 이 방향으로 놓을 수 있는지: 수레가 덮는 칸들이 비어 있어야 해요
static func clear(world: WorldMap, v: Vehicle, at: Vector2, way: Vector2) -> bool:
	var far := _long(v) - 0.17
	var n := maxi(2, ceili(far / 0.5))
	for i in range(-n, n + 1):
		if not _open(world, v, at + way * far * i / n * TILE, way):
			return false
	return true


## 가운데에서 앞 끝까지 (칸)
static func _long(v: Vehicle) -> float:
	return LONG if v == null or v.kind == "handcar" else float(v.stats()["len"]) * 0.5 + 0.15


static func _open(world: WorldMap, v: Vehicle, at: Vector2, way: Vector2) -> bool:
	var side := Vector2(-way.y, way.x) * (0.36 if v == null or v.kind == "handcar" else 0.8) * TILE
	for k: float in [-1.0, 0.0, 1.0]:
		var c := world.cell_of(at + side * k)
		if not WorldMap.GROUND.contains(world.tile_at(c)) or world.parked.has(c) and world.parked[c] != v:
			return false
	return true


## 한 프레임. gas = 1 (W), -1 (S), 0. steer = -1 (A), 1 (D). 멈춘 뒤에 S를 누르면 뒤로도 똑같이 달려요
static func step(v: Vehicle, delta: float, gas: float, steer: float) -> void:
	var world := v.world
	var st: Dictionary = v.stats()
	var on := v.rail
	if on.is_empty() or on["at"].distance_to(v.position) > 2.0:
		on = find(world, v.position, v.heading, 1.6)
		if on.is_empty():
			v.speed = 0.0
			if gas != 0.0 and not v._need_told:
				v._need_told = true
				v.rider.message.emit("바퀴가 선로에서 벗어나 있다")
			return
	if steer != 0.0:
		v.lean = steer
		v.lean_t = LEAN
	v.lean_t = maxf(0.0, v.lean_t - delta)
	var lean := v.lean if v.lean_t > 0.0 else 0.0

	# 젓기: 혼자면 숨이 차고, 함께 저으면 빨라져요. 지치면 반도 못 내요
	var engine := v.kind == "railbus"
	var hands := 1 + mini(1, v.crew())
	var top: float = st["speed"] * (1.0 if hands == 1 else 1.22)
	if engine:
		top = v.thrust(gas)
	elif v.rider.exhausted:
		top *= 0.5
	if v.broken():
		top = 0.0
	top *= clampf(1.0 - v.cargo_weight() / (st["trunk"] * 4.0), 0.75, 1.0)
	var accel: float = st["accel"] * (1.0 if hands == 1 else 1.4)
	if gas != 0.0 and v.speed * gas < -15.0:
		v.speed = move_toward(v.speed, 0.0, accel * 3.2 * delta)      # 발 브레이크
	elif gas != 0.0 and absf(v.speed) <= top:
		v.speed = move_toward(v.speed, top * gas, accel * delta)
		if engine:
			if top > 0.0:
				v.fuel = maxf(0.0, v.fuel - delta * Books.fuel_factor(st["skill"], v.skill_level()))
		else:
			v.rider.stamina = maxf(0.0, v.rider.stamina - st["pump"] * delta / hands)
			if v.rider.stamina <= 0.0:
				v.rider.exhausted = true
	else:
		v.speed = move_toward(v.speed, 0.0, accel * COAST * delta * (4.0 if absf(v.speed) > top else 1.0))

	if v.speed == 0.0:
		v.rail = on
		return
	var dir := signf(v.speed)
	var left := absf(v.speed) * delta / TILE
	var was := v.position
	while left > 0.0001:
		var part := minf(left, 0.25)
		left -= part
		on = fork(world, on, dir, lean)
		var next := advance(world, on, part * dir, lean)
		var tip := advance(world, next, _long(v) * dir, lean) if not next.is_empty() else {}
		if next.is_empty() or tip.is_empty() or not _open(world, v, tip["at"], tip["way"]):
			_bump(v, tip)
			break
		on = next
	v.rail = on
	v.position = on["at"]
	v.heading = on["way"]
	var gone := was.distance_to(v.position)
	v.spin += gone / TILE * 1.25 * dir    # 손잡이는 바퀴에 물려 있어서 굴러가는 만큼 오르내려요
	v.trip += gone * Vehicle.KM
	v.meter = v.odometer() + gone * Vehicle.KM
	v._ram(st)
	_clack(v, gone, delta)
	_warn(v, on, dir)


## 무엇에 부딪혔어요. 살살 대면 그냥 서고, 세게 박으면 수레가 상해요
static func _bump(v: Vehicle, tip: Dictionary) -> void:
	var hit := absf(v.speed)
	v.speed = 0.0
	if hit < 90.0:
		return
	Sfx.play("bash", v.position)
	v.world.make_noise(v.position, 420.0)
	if hit > 240.0:
		v.damage((hit - 240.0) * 0.12)
		v.get_tree().call_group("fx_shake", "shake", 5.0)
		if v.rider != null:
			v.rider.message.emit("쿵! 앞이 막혀 있다" if not tip.is_empty() else "쿵! 선로가 끝났다")


## 레일 이음매를 지날 때마다 덜컹. 터널이 울려서 제법 멀리 들려요
static func _clack(v: Vehicle, gone: float, delta: float) -> void:
	v._sound_t -= gone / TILE
	if v._sound_t <= 0.0:
		v._sound_t = 5.0
		Sfx.play("clack", v.position, -7.0 + 5.0 * minf(1.0, absf(v.speed) / 400.0), randf_range(0.94, 1.06))
	v._noise_t -= delta
	if v._noise_t <= 0.0 and absf(v.speed) > 60.0:
		v._noise_t = 0.6
		v.world.make_noise(v.position, float(v.stats()["noise"]) * (0.5 + 0.5 * minf(1.0, absf(v.speed) / float(v.stats()["speed"]))))


## 앞에 갈림길이 보이면 한 번 말해 줘요. 노선도를 외웠으면 어느 쪽이 어디인지도 알아요
static func _warn(v: Vehicle, on: Dictionary, dir: float) -> void:
	if v.told == on["key"] or absf(v.speed) < 60.0 or v.world.plan.ports.has(on["key"]):
		return
	var ways := choices(v.world, on, dir)
	if ways.size() < 2:
		return
	v.told = on["key"]
	var text := "앞에서 선로가 갈라진다"
	if on["key"].y >= 0:
		var said: PackedStringArray = []
		for w: Array in ways:
			var to := Railway.next_stop(v.world.plan, on["key"], w[1])
			said.append("%s %s" % [["왼쪽은", "곧장 가면", "오른쪽은"][int(w[0]) + 1], to if to != "" else "막다른 길"])
		text += ". " + ", ".join(said)
	elif v.rider.underground != null and v.rider.underground.known:
		var said: PackedStringArray = []
		for w: Array in ways:
			var stops := Subway.next_stops(v.world.plan, Subway.up(on["key"]), w[1])
			said.append("%s %s" % [["왼쪽은", "곧장 가면", "오른쪽은"][int(w[0]) + 1], v.world.plan.stops[stops[0][0]]["name"] if not stops.is_empty() else "막다른 길"])
		text += ". " + ", ".join(said)
	v.rider.message.emit(text)


## 이 구역에 막 들어선 자리에서 갈 수 있는 쪽들 [[-1 왼쪽 / 0 곧장 / 1 오른쪽, 나가는 쪽(Subway의 N, E, SO, W)]]
static func choices(world: WorldMap, on: Dictionary, dir: float) -> Array:
	var out: Array = []
	var here: Vector2 = on["at"] / TILE - Vector2(on["key"]) * S
	var go: Vector2 = on["way"] * dir
	for line in _lines(world, on["key"]):
		var n := nearest(line, here)
		if n[0] > 0.12 or absf(n[2].dot(go)) < 0.99:
			continue
		var fwd: bool = n[2].dot(go) > 0.0
		var last: Vector2 = along(line, length(line))[1] if fwd else -along(line, 0.0)[1]
		var turn := go.cross(last)
		var side := 0 if absf(turn) < 0.5 else (1 if turn > 0.0 else -1)
		var exit: int = Subway.E if last.x > 0.5 else (Subway.W if last.x < -0.5 else (Subway.SO if last.y > 0.5 else Subway.N))
		if not out.any(func(o: Array) -> bool: return o[1] == exit):
			out.append([side, exit])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


# ---------------------------------------------------------------- 만들기와 옮기기

static func can_make(p: Player) -> bool:
	return p.has_skill("railcar")


## 만드는 법을 익혀요. 이미 알면 false
static func teach(p: Player) -> bool:
	if can_make(p):
		return false
	p.skills["railcar"] = true
	p.refresh_perks()
	return true


## 바라보는 칸의 선로에 놓을 수 있으면 {"at", "way"}, 아니면 {"why": 까닭}
static func site(world: WorldMap, cell: Vector2i, look: Vector2) -> Dictionary:
	var pos := world.center_of(cell)
	for way: Vector2 in [look, Vector2(-look.y, look.x)]:
		var on := find(world, pos, way, 1.6)
		if on.is_empty():
			continue
		if not clear(world, null, on["at"], on["way"]):
			return {"why": "선로 위에 걸리는 게 있다"}
		return on
	return {"why": "선로 위에 놓아야 한다"}


## 옆 선로의 빈자리. 없으면 빈 사전
static func beside(v: Vehicle) -> Dictionary:
	var on := find(v.world, v.position, v.heading, 5.0, 2.0)
	if on.is_empty():
		return {}
	for d: float in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0]:
		var at := advance(v.world, on, d)
		if not at.is_empty() and clear(v.world, v, at["at"], at["way"]):
			return at
	return {}


## 수레를 살펴보는 창 (X)
class CarAsk extends Ask:
	var v: Vehicle

	func _init(car: Vehicle) -> void:
		v = car

	func acts() -> Array:
		var out: Array = []
		var to := Railcar.beside(v)
		if not to.is_empty():
			out.append(["들어서 옆 선로로 옮기기", func() -> void:
				if player.stamina < 35.0:
					player.message.emit("팔에 힘이 안 들어간다. 숨부터 골라야겠다")
					return
				if not v.cargo.is_empty() and v.cargo_weight() > 60.0:
					player.message.emit("짐이 무거워서 안 들린다. 좀 내려야겠다")
					return
				player.begin_chore(Railcar.CHORE * (0.55 if player.mates_near() > 0 else 1.0), func() -> void:
					var spot := Railcar.beside(v)
					if not is_instance_valid(v) or spot.is_empty():
						player.message.emit("그새 옆 선로가 막혔다")
						return
					v.speed = 0.0
					v.position = spot["at"]
					v.heading = spot["way"]
					v.rail = {}
					v.used = true
					v.update_parking()
					if v.rider == null and player.position.distance_to(v.position) < 40.0:
						player.position = world._free_spot(player.position)
					player.stamina = maxf(0.0, player.stamina - 35.0)
					world.make_noise(v.position, 320.0)
					Sfx.play("bash", v.position, -4.0, 0.8)
					player.message.emit("한쪽씩 들어서 옆 선로에 올렸다"), "step")])
		if v.rider == null:
			out.append(["뜯어내기", func() -> void:
				player.begin_chore(8.0, func() -> void:
					if not is_instance_valid(v):
						return
					var sound: bool = not v.broken()
					player.planks += 4 if sound else 1
					player.scrap += 5 if sound else 3
					player.parts += 3 if sound else 1
					world.make_noise(player.position, 380.0)
					main.scrap_vehicle(v)
					player.message.emit("뜯어서 쓸 것만 챙겼다"), "hammer")])
		return out

	func text() -> String:
		var out: Array[String] = [v.label(), ""]
		if v.broken():
			out.append("[ 축이 어긋나 있다. 고칠 줄 알면 다시 굴러갈 것 같다 ]")
		else:
			out.append("뼈대   " + Garage.word(v.hp / v.stats()["hp"]))
			if Railcar.beside(v).is_empty():
				out.append("[ 옆 선로에는 놓을 자리가 없다 ]")
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 물러서기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n < 1 or n > list.size():
			return ""
		done = true
		list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(v) and absf(v.speed) < 5.0 and (player.vehicle == v or player.vehicle == null and v.gap_to(player.position) < 90.0)
