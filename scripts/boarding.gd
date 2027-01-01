class_name Boarding
extends Node
## 탈것에 타고 내리는 몸짓. 문까지 걸어가서, 문을 열고, 올라앉고, 문을 닫아요. 내릴 때는 거꾸로예요.
##  - 운전석, 조수석, 뒷자리에 저마다 문이 있어서 동료와 아이들과 개도 제 문으로 타요. 문 하나에 둘이면 차례를 기다려요.
##  - 서 있던 데서 가까운 문으로 타요. 제자리의 문이 아니면 앉은 다음에 안에서 자리를 옮겨요. 내릴 때 제 문이 막혔으면 옮겨 앉아서 다른 문으로 내려요.
##  - 탄 사람은 안에서 문을 당겨 닫고, 내린 사람은 돌아서서 밀어 닫아요. 달리던 차는 먼저 세우고 내려요 (player.gd의 _halt).
##  - 버스는 접는 문, 봉고차 뒷자리는 미는 문, 탱크는 위의 뚜껑이고, 두 바퀴와 말과 보트는 훌쩍 올라타요.
## 누가 어디 탔는지는 바로 정해지고 (player.vehicle, friend.inside) 여기서는 그 사이의 몸짓만 맡아요. 그동안은 차가 안 움직이고, 앉기 전에는 차가 몸을 못 가려 줘요.
## 문 그림은 tools/art/doors.gd가 아래의 표를 보고 구워요.

const K := 0.64                   # 1미터가 몇 칸인지 (tools/art/vehicles.gd)
const Z := 26.0                   # 높이 1미터가 몇 픽셀인지
const OPEN := 1.12                # 활짝 열린 문의 각도
const SWING := 0.27               # 문이 다 열리는 데 걸리는 시간
const STEP := 0.42                # 올라앉는 시간
const WALK := 215.0
const ROLL := 35.0                # 차가 이보다 빨리 움직이면 다 탄 것으로 쳐요

## 차마다 half = 폭의 반, floor = 바닥의 높이 (미터),
## doors = [이름, 쪽 (-1 왼쪽, 1 오른쪽), 경첩의 앞뒤 자리, 문의 길이, 여는 법, 문짝 그림, (폭이 거기만 다르면) 폭의 반]
## 여는 법: swing 앞 경첩, slide 뒤로 미는 문, fold 가운데서 접히는 문, climb 문 없이 기어드는 자리, hatch 위의 뚜껑
const DOORS := {
	"car": {"half": 0.93, "floor": 0.28, "doors": [["fl", -1, 1.0, 1.36, "swing", "car_f"], ["fr", 1, 1.0, 1.36, "swing", "car_f"], ["rl", -1, -0.44, 0.7, "swing", "car_r"], ["rr", 1, -0.44, 0.7, "swing", "car_r"]]},
	"taxi": {"half": 0.93, "floor": 0.28, "doors": [["fl", -1, 1.0, 1.36, "swing", "taxi_f"], ["fr", 1, 1.0, 1.36, "swing", "taxi_f"], ["rl", -1, -0.44, 0.7, "swing", "taxi_r"], ["rr", 1, -0.44, 0.7, "swing", "taxi_r"]]},
	"police": {"half": 0.93, "floor": 0.28, "doors": [["fl", -1, 1.0, 1.36, "swing", "police_f"], ["fr", 1, 1.0, 1.36, "swing", "police_f"], ["rl", -1, -0.44, 0.7, "swing", "police_r"], ["rr", 1, -0.44, 0.7, "swing", "police_r"]]},
	"compact": {"half": 0.84, "floor": 0.28, "doors": [["fl", -1, 0.82, 0.98, "swing", "compact_f"], ["fr", 1, 0.82, 0.98, "swing", "compact_f"], ["rl", -1, -0.24, 0.62, "swing", "compact_r"], ["rr", 1, -0.24, 0.62, "swing", "compact_r"]]},
	"suv": {"half": 0.965, "floor": 0.38, "doors": [["fl", -1, 0.96, 1.21, "swing", "suv_f"], ["fr", 1, 0.96, 1.21, "swing", "suv_f"], ["rl", -1, -0.34, 0.7, "swing", "suv_r"], ["rr", 1, -0.34, 0.7, "swing", "suv_r"]]},
	"pickup": {"half": 0.99, "floor": 0.46, "doors": [["fl", -1, 1.22, 1.17, "swing", "pickup_f"], ["fr", 1, 1.22, 1.17, "swing", "pickup_f"], ["rl", -1, -0.04, 0.74, "swing", "pickup_r"], ["rr", 1, -0.04, 0.74, "swing", "pickup_r"]]},
	"van": {"half": 0.99, "floor": 0.36, "doors": [["fl", -1, 1.22, 0.96, "swing", "van_f"], ["fr", 1, 1.22, 0.96, "swing", "van_f"], ["rr", 1, 0.18, 0.96, "slide", "van_r"]]},
	"sports": {"half": 0.98, "floor": 0.2, "doors": [["fl", -1, 0.9, 1.4, "swing", "sports_f"], ["fr", 1, 0.9, 1.4, "swing", "sports_f"]]},
	"racer": {"half": 1.01, "floor": 0.25, "doors": [["fl", -1, 0.5, 0.8, "climb", ""], ["fr", 1, 0.5, 0.8, "climb", ""]]},
	"formula": {"half": 0.75, "floor": 0.4, "doors": [["fl", -1, 0.5, 0.8, "climb", ""], ["fr", 1, 0.5, 0.8, "climb", ""]]},
	"ambulance": {"half": 1.0, "floor": 0.8, "doors": [["fl", -1, 2.72, 0.8, "swing", "ambulance_f"], ["fr", 1, 2.72, 0.8, "swing", "ambulance_f"]]},
	"camper": {"half": 1.0, "floor": 0.8, "doors": [["fl", -1, 2.76, 0.8, "swing", "camper_f"], ["fr", 1, 2.76, 0.8, "swing", "camper_f"], ["h", 1, -0.29, 0.68, "swing", "camper_h", 1.13]]},
	"truck": {"half": 1.1, "floor": 0.95, "doors": [["fl", -1, 3.06, 0.86, "swing", "truck_f"], ["fr", 1, 3.06, 0.86, "swing", "truck_f"]]},
	"dump": {"half": 1.18, "floor": 1.08, "doors": [["fl", -1, 3.3, 0.9, "swing", "dump_f"], ["fr", 1, 3.3, 0.9, "swing", "dump_f"]]},
	"firetruck": {"half": 1.2, "floor": 1.08, "doors": [["fl", -1, 3.66, 0.9, "swing", "firetruck_f"], ["fr", 1, 3.66, 0.9, "swing", "firetruck_f"], ["rl", -1, 2.7, 0.86, "swing", "firetruck_r"], ["rr", 1, 2.7, 0.86, "swing", "firetruck_r"]]},
	"bus": {"half": 1.22, "floor": 0.5, "doors": [["fr", 1, 3.95, 1.0, "fold", "bus_f"], ["rr", 1, 0.45, 1.0, "fold", "bus_f"]]},
	"jeep": {"half": 1.05, "floor": 0.6, "doors": [["fl", -1, 0.62, 0.92, "swing", "jeep_f"], ["fr", 1, 0.62, 0.92, "swing", "jeep_f"], ["rl", -1, -0.34, 0.72, "swing", "jeep_r"], ["rr", 1, -0.34, 0.72, "swing", "jeep_r"]]},
	"armytruck": {"half": 1.18, "floor": 1.1, "doors": [["fl", -1, 3.2, 0.88, "swing", "armytruck_f"], ["fr", 1, 3.2, 0.88, "swing", "armytruck_f"]]},
	"hauler": {"half": 1.38, "floor": 1.35, "doors": [["fl", -1, 4.46, 0.95, "swing", "hauler_f"], ["fr", 1, 4.46, 0.95, "swing", "hauler_f"], ["rl", -1, 2.0, 0.76, "swing", "hauler_r", 1.34], ["rr", 1, 2.0, 0.76, "swing", "hauler_r", 1.34]]},
	"railbus": {"half": 1.425, "floor": 1.0, "doors": [["fl", -1, 6.17, 0.84, "slide", "railbus_f"], ["fr", 1, 6.17, 0.84, "slide", "railbus_f"], ["rl", -1, -5.33, 0.84, "slide", "railbus_f"], ["rr", 1, -5.33, 0.84, "slide", "railbus_f"]]},
	"tractor": {"half": 0.8, "floor": 1.0, "doors": [["fl", -1, 0.5, 0.8, "climb", ""], ["fr", 1, 0.5, 0.8, "climb", ""]]},
	"apc": {"half": 1.36, "floor": 2.12, "doors": [["fl", -1, 0.3, 0.8, "hatch", "hatch"], ["fr", 1, 0.3, 0.8, "hatch", "hatch"]]},
	"tank": {"half": 1.8, "floor": 1.38, "doors": [["fl", -1, 0.3, 0.8, "hatch", "hatch"], ["fr", 1, 0.3, 0.8, "hatch", "hatch"]]},
	"spg": {"half": 1.72, "floor": 1.45, "doors": [["fl", -1, 0.3, 0.8, "hatch", "hatch"], ["fr", 1, 0.3, 0.8, "hatch", "hatch"]]},
	"helicopter": {"half": 0.6, "floor": 0.35, "doors": [["fl", -1, 0.4, 0.84, "swing", "helicopter_f"], ["fr", 1, 0.4, 0.84, "swing", "helicopter_f"]]},
	"plane": {"half": 0.28, "floor": 0.4, "doors": [["fl", -1, 0.72, 0.66, "swing", "plane_f"], ["fr", 1, 0.72, 0.66, "swing", "plane_f"]]},
}
## 탱크와 장갑차의 뚜껑: 포탑에서 [앞뒤, 옆] (미터, 포탑을 따라 돌아요), 높이 (미터)
const HATCH := {"apc": [-0.28, -0.2, 2.66], "tank": [-0.55, 0.6, 2.28], "spg": [-0.25, 0.85, 3.0]}
## 문이 없는 것: [발 디딜 옆자리 (칸), 앉는 자리의 높이 (픽셀), 앉은 자세]
const HOPS := {
	"bicycle": [0.42, 0.0, "cycle"], "motorcycle": [0.46, 0.0, "ride"], "scooter": [0.46, 0.0, "scoot"], "horse": [0.6, 0.0, "horse"],
	"handcar": [0.95, 14.5, ""], "boat": [0.8, 8.6, "sit"],
}
## 자리마다 쓰는 문과, 그리로 돌아갈 때 더 치는 거리 (픽셀)
const SEATS := [{"fl": 0.0, "fr": 30.0, "rl": 45.0, "rr": 45.0, "h": 70.0}, {"fr": 0.0, "rr": 140.0, "fl": 260.0}, {"rl": 0.0, "rr": 0.0, "h": 0.0, "fr": 150.0, "fl": 330.0}]
const OVER := {"fl": 0.0, "fr": 0.45, "rl": 0.75, "rr": 0.8, "h": 1.3}   # 그 문에서 운전석까지 건너가는 시간 (초). 다른 자리끼리는 SHIFT
const SHIFT := 0.55
const COATS := {"taxi": Color("f0b21c"), "police": Color("eceff2"), "ambulance": Color("f2f4f4"), "camper": Color("e9e6dc"), "firetruck": Color("c4261d"), "bus": Color("e9ebec"),
	"jeep": Color("5d6441"), "armytruck": Color("5d6441"), "hauler": Color("5d6441"), "railbus": Color("b9b29c")}


## 한 사람이 타거나 내리는 중
class Act:
	var who: Node2D
	var car: Vehicle
	var seat := 0
	var door := -1                # DOORS의 몇 번째 문인지. -1 = 문 없이 올라타요
	var out := false
	var step := "walk"            # 타기: walk → open → climb → shut → over,  내리기: over → open → climb → shut → walk
	var over := 0.0               # 안에서 자리를 옮기는 데 남은 시간
	var t := 0.0
	var path := PackedVector2Array()   # 걸어갈 길 (차 기준, 칸)
	var gone := 0.0               # 그 길에서 걸은 거리 (칸)
	var spot := Vector2.ZERO      # 문 앞에 서는 자리 (차 기준, 칸)
	var ph := 0.0
	var done := Callable()


var world: WorldMap
var player: Player
var acts := {}                    # 누구 → Act
var ajar := {}                    # 차 → {문: 열린 정도 0 ~ 1}


# ---------------------------------------------------------------- 묻기

## 이 사람이 지금 타거나 내리는 중인지
func busy(who: Node2D) -> bool:
	return acts.has(who)


## 아직 문 밖이라 차가 몸을 가려 주지 못하는지
func exposed(who: Node2D) -> bool:
	return acts.has(who) and not acts[who].out and not acts[who].step in ["shut", "over"]


## 내가 다 앉고 내 문이 닫힐 때까지는 차를 못 몰아요
func holds(car: Vehicle) -> bool:
	return acts.has(player) and acts[player].car == car


func swing_of(car: Vehicle, door: int) -> float:
	return ajar[car].get(door, 0.0) if ajar.has(car) else 0.0


static func doors_of(car: Vehicle) -> Array:
	return DOORS[car.kind]["doors"] if DOORS.has(car.kind) else []


## 차 기준의 자리(칸)를 지도 자리(픽셀)로
static func at(car: Vehicle, p: Vector2) -> Vector2:
	return car.position + (car.heading * p.x + Vector2(-car.heading.y, car.heading.x) * p.y) * WorldMap.TILE


static func to_car(car: Vehicle, pos: Vector2) -> Vector2:
	var d := (pos - car.position) / WorldMap.TILE
	return Vector2(d.dot(car.heading), d.dot(Vector2(-car.heading.y, car.heading.x)))


static func half_of(car: Vehicle, d: Array) -> float:
	return (d[6] if d.size() > 6 else DOORS[car.kind]["half"]) * K


## 문 앞에 서는 자리 (차 기준, 칸)
static func stand(car: Vehicle, d: Array) -> Vector2:
	return Vector2((d[2] - d[3] * 0.62) * K, d[1] * (half_of(car, d) + 0.34))


## 그 문으로 들어가 앉는 자리
static func seat_at(car: Vehicle, d: Array) -> Vector2:
	return Vector2((d[2] - d[3] * 0.72) * K, d[1] * half_of(car, d) * 0.5)


## 지금 비어 있는 다음 자리: 1 = 조수석, 2부터 뒷자리
func _next_seat(car: Vehicle) -> int:
	var n := 1
	for who: Variant in _seated.keys():
		if not is_instance_valid(who) or _seated[who][0] != car:
			_seated.erase(who)
	while _seated.values().any(func(e: Array) -> bool: return e[1] == n):
		n += 1
	return n


var _seated := {}                 # 누구 → [차, 자리]. 내릴 때 같은 문을 써요


# ---------------------------------------------------------------- 타기와 내리기

## from에 서 있던 who가 car에 타기 시작해요. done = 자리에 앉은 다음에 부를 것. 몸짓을 할 수 없으면 false (done도 안 불러요)
func enter(who: Node2D, car: Vehicle, from: Vector2, seat := -1, done := Callable()) -> bool:
	acts.erase(who)
	if not is_instance_valid(car) or absf(car.speed) > ROLL or car.alt > 0.05:
		return false
	if seat < 0:
		seat = _next_seat(car)
	_seated[who] = [car, seat]
	var a := Act.new()
	a.who = who
	a.car = car
	a.seat = seat
	a.done = done
	var here := to_car(car, from)
	if not _choose(a, here):
		return false
	a.path = _around(car, here, a.spot) if a.door >= 0 or a.spot != here else PackedVector2Array([here])
	acts[who] = a
	return true


## who가 car에서 내려요. 내려설 자리를 돌려줘요. 문 앞이 다 막혔으면 INF
func leave(who: Node2D, car: Vehicle, to := Vector2.INF) -> Vector2:
	var was: Act = acts.get(who)
	acts.erase(who)
	var seat: int = _seated[who][1] if _seated.has(who) and _seated[who][0] == car else (0 if who == player else _next_seat(car))
	_seated.erase(who)
	if not is_instance_valid(car):
		return Vector2.INF
	if was != null and was.car == car and not was.out and was.step in ["walk", "open"]:
		# 아직 안 탔으면 그 자리에서 그만둬요
		var p := at(car, _ground(was))
		if not _free(p, car.level):
			return Vector2.INF
		if was.door >= 0 and swing_of(car, was.door) > 0.12:
			was.out = true             # 열던 문은 도로 닫아요
			was.step = "shut"
			was.path = PackedVector2Array([was.spot, was.spot])
			was.done = Callable()
			_seated.erase(who)
			acts[who] = was
		return p
	var a := Act.new()
	a.who = who
	a.car = car
	a.seat = seat
	a.out = true
	var front: float = car.stats()["len"] * 0.4 if car.kind in ["bus", "railbus"] and seat < 2 else 0.3      # 운전석은 맨 앞이에요
	if not _choose(a, Vector2(front, -0.3 if seat == 0 else 0.3), to):
		return Vector2.INF
	a.step = ("over" if a.over > 0.0 else "open") if a.door >= 0 else "climb"
	var goal := at(car, a.spot)
	# 차에 바짝 붙은 자리는 세워 둔 차가 막은 칸일 수 있어서, 설 수 있는 데까지 물러서요
	if not _free(goal, car.level):
		var side := Vector2(-car.heading.y, car.heading.x) * signf(a.spot.y)
		for i in range(1, 9):
			if _free(goal + side * i * 6.0, car.level):
				goal += side * i * 6.0
				break
	a.path = PackedVector2Array([a.spot, to_car(car, goal)])
	acts[who] = a
	return goal


func _free(p: Vector2, level: int) -> bool:
	return world.can_stand(p, 11.0, level)


## 앉을 자리에 맞는 문 가운데 가까운 것. 벽이나 다른 차에 막힌 문은 빼요
func _choose(a: Act, here: Vector2, to := Vector2.INF) -> bool:
	var car := a.car
	var list := doors_of(car)
	if list.is_empty():
		if not HOPS.has(car.kind):
			return false
		var wide: float = HOPS[car.kind][0]
		if to.is_finite() and car.kind == "boat":
			a.spot = to_car(car, to)      # 물 위에서는 뭍의 그 자리로 바로 뛰어요
			return true
		if car.kind == "boat":
			a.spot = here
			return true
		for s: float in [-1.0, 1.0] if here.y < 0.25 else [1.0, -1.0]:
			a.spot = Vector2(0.0, s * wide)
			if _roomy(car, a.spot):
				return true
		return false
	var want: Dictionary = SEATS[mini(a.seat, 2)]
	var best := INF
	for i in list.size():
		var d: Array = list[i]
		var more: float = want.get(d[0], 900.0)
		var spot := stand(car, d)
		var far := here.distance_to(spot) * WorldMap.TILE if a.out else _length(_around(car, here, spot)) * WorldMap.TILE
		if car.kind in ["bus", "railbus"] or d[4] == "hatch":
			more = 0.0
		if far + more < best and _roomy(car, spot):
			best = far + more
			a.door = i
			a.spot = spot
	if a.door >= 0:
		var name: String = list[a.door][0]
		var own: bool = want.get(name, 0.0) == 0.0 or car.kind in ["bus", "railbus"] or list[a.door][4] == "hatch"
		a.over = 0.0 if own else (OVER.get(name, SHIFT) if a.seat == 0 else SHIFT)
	return a.door >= 0


## 거기 사람이 설 틈이 있는지. 세워 둔 이 차가 막은 칸은 봐줘요
func _roomy(car: Vehicle, spot: Vector2) -> bool:
	for more: float in [0.0, 0.25, 0.5, 0.75]:
		if _free(at(car, spot + Vector2(0, signf(spot.y) * more)), car.level):
			return true
	return false


## 차를 돌아서 가는 길
static func _around(car: Vehicle, from: Vector2, to: Vector2) -> PackedVector2Array:
	var hl: float = car.stats()["len"] * 0.5
	var hw: float = car.stats()["wide"] * 0.5
	var out := PackedVector2Array([from])
	var s := signf(to.y)
	if from.y * s < hw * 0.8:
		var best := PackedVector2Array()
		for e: float in [1.0, -1.0]:
			var way := PackedVector2Array([from])
			if absf(from.x) < hl:
				way.append(Vector2(e * (hl + 0.25), (signf(from.y) if from.y != 0.0 else -s) * (hw + 0.2)))
			way.append(Vector2(e * (hl + 0.25), s * (hw + 0.2)))
			way.append(to)
			if best.is_empty() or _length(way) < _length(best):
				best = way
		return best
	out.append(to)
	return out


static func _length(path: PackedVector2Array) -> float:
	var far := 0.0
	for i in range(1, path.size()):
		far += path[i].distance_to(path[i - 1])
	return far


## 길을 따라 far만큼 간 자리
static func _along(path: PackedVector2Array, far: float) -> Vector2:
	for i in range(1, path.size()):
		var d := path[i].distance_to(path[i - 1])
		if far <= d:
			return path[i - 1].lerp(path[i], far / maxf(d, 0.001))
		far -= d
	return path[path.size() - 1]


# ---------------------------------------------------------------- 흘러가기

func _process(delta: float) -> void:
	for who: Variant in acts.keys():
		if not is_instance_valid(who) or who.is_queued_for_deletion() or not is_instance_valid(acts[who].car) or acts[who].car.is_queued_for_deletion():
			acts.erase(who)
			continue
		_step(acts[who], delta)
	if player != null and player.dead:
		acts.erase(player)
	_doors(delta)


func _step(a: Act, delta: float) -> void:
	if absf(a.car.speed) > ROLL or a.car.air or a.car.alt > 0.05:
		_finish(a)
		return
	var hatch: bool = a.door >= 0 and doors_of(a.car)[a.door][4] == "hatch"
	match a.step:
		"walk":
			var far := _length(a.path)
			var pace := maxf(WALK / WorldMap.TILE, far / 0.85) * delta      # 긴 차를 돌아갈 때는 뛰어요
			a.gone += pace
			a.ph += Gait.turn(pace * WorldMap.TILE, Gait.WALK, maxf(delta, 0.008))
			if a.gone >= far:
				if a.out:
					_finish(a)
				else:
					a.step = "open" if a.door >= 0 else "climb"
		"open":
			if (_leafless(a) or swing_of(a.car, a.door) > 0.8) and not _taken(a):
				a.step = "climb"
		"climb":
			a.t += delta / (1.05 if hatch else STEP * (1.35 if a.door >= 0 and DOORS[a.car.kind]["floor"] > 0.7 else 1.0))
			if a.t >= 1.0:
				a.t = 1.0
				a.step = "shut"
				if a.door < 0:
					a.step = "walk"
					if not a.out:
						_finish(a)
		"shut":
			if _leafless(a) or swing_of(a.car, a.door) < 0.12 or _wanted(a.car, a.door):
				if a.out:
					a.step = "walk"
				elif a.over > 0.0:
					a.step = "over"
				else:
					_finish(a)
		"over":
			a.over -= delta
			if a.over <= 0.0:
				if a.out:
					a.step = "open"
				else:
					_finish(a)


func _finish(a: Act) -> void:
	acts.erase(a.who)
	if a.done.is_valid():
		a.done.call()


func _leafless(a: Act) -> bool:
	return doors_of(a.car)[a.door][5] == ""


## 같은 문으로 먼저 드나드는 사람이 있는지
func _taken(a: Act) -> bool:
	return acts.values().any(func(b: Act) -> bool: return b != a and b.car == a.car and b.door == a.door and b.step == "climb")


func _wanted(car: Vehicle, door: int) -> bool:
	return acts.values().any(func(b: Act) -> bool: return b.car == car and b.door == door and b.step in ["open", "climb"])


## 문들이 열리고 닫혀요
func _doors(delta: float) -> void:
	for a: Act in acts.values():
		if a.door >= 0 and a.step in ["open", "climb"] and not _leafless(a):
			var mine: Dictionary = ajar.get_or_add(a.car, {})
			if not mine.has(a.door):
				mine[a.door] = 0.0
				var how: String = doors_of(a.car)[a.door][4]
				Sfx.play("carslide" if how in ["slide", "fold"] else "carlatch", a.car.position, -5.0, 0.75 if how == "hatch" else 1.0)
	for car: Variant in ajar.keys():
		if not is_instance_valid(car) or car.is_queued_for_deletion():
			ajar.erase(car)
			continue
		var mine: Dictionary = ajar[car]
		for door: int in mine.keys():
			var on := _wanted(car, door)
			mine[door] = move_toward(mine[door], 1.0 if on else 0.0, delta / SWING * (3.0 if absf(car.speed) > ROLL else 1.0))
			if mine[door] <= 0.0 and not on:
				mine.erase(door)
				Sfx.play("cardoor", car.position, -3.0, 0.72 if float(car.stats()["ram"]) > 1.5 else (1.12 if car.kind in ["compact", "plane", "helicopter"] else 1.0))
				world.make_noise(car.position, 110.0)
		if mine.is_empty():
			ajar.erase(car)


# ---------------------------------------------------------------- 그리기 (iso_view.gd가 불러요)

## 지금 발을 디딘 자리 (차 기준, 칸)
func _ground(a: Act) -> Vector2:
	if a.step == "walk":
		return _along(a.path, a.gone)
	return a.spot


## 열린 문 안쪽의 그림들. 차체 바로 위에 겹쳐요
func holes(car: Vehicle) -> Array:
	var out := []
	if not ajar.has(car):
		return out
	for i: int in ajar[car]:
		if ajar[car][i] > 0.03:
			var id := _hole(car, i, "v_in_")
			if Art.has(id) or Art.has(id + "p"):
				out.append(id)
	return out


static func _hole(car: Vehicle, i: int, what: String) -> String:
	var n := 16 if car.kind in ["helicopter", "plane"] else 32
	return "%s%s_%s/%d" % [what, car.kind, doors_of(car)[i][0], posmod(roundi(car.heading.angle() / TAU * n), n)]


static func coat(car: Vehicle) -> Color:
	return COATS[car.kind] if COATS.has(car.kind) and car.paint == "" else Paintwork.color(car)


## 타고 내리는 사람과 열린 문짝을 줄에 세워요. deep = 그 차 조각들의 가장 먼 깊이와 가까운 깊이
func line_up(v: IsoView, actors: Array[Dictionary], deep: Callable) -> void:
	for a: Act in acts.values():
		if not is_instance_valid(a.who) or not is_instance_valid(a.car) or a.step == "over":
			continue
		var pose := _pose(a)
		var d: float = v._depth(pose["pos"], 0.0) + (1.5 if a.car.level > 0 else 0.0)
		if pose["close"]:
			d = _rank(v, a.car, pose["pos"], signf(a.spot.y), deep)
			if a.door < 0 and (1.0 - a.t if a.out else a.t) > 0.45:
				d = deep.call(a.car)[1] + 0.05      # 안장 위로 올라섰어요
		actors.append({"depth": d, "node": a.who, "bit": _draw.bind(v, a, pose)})
	for car: Variant in ajar:
		if not is_instance_valid(car):
			continue
		for i: int in ajar[car]:
			var door: Array = doors_of(car)[i]
			if door[4] == "hatch":
				var spot := _hatch(car)
				actors.append({"depth": deep.call(car)[1] + 0.045, "node": car, "bit": _draw_hatch.bind(v, car, spot, ajar[car][i])})
				continue
			for leaf: Array in _leaves(car, door, ajar[car][i]):
				actors.append({"depth": _rank(v, car, leaf[2], door[1], deep), "node": car, "bit": _draw_leaf.bind(v, car, leaf)})


## 차 옆에 붙은 것의 깊이: 화면 앞쪽 옆구리면 차체보다 나중에, 뒤쪽이면 먼저. 붙은 것끼리는 제 자리 순서대로
static func _rank(v: IsoView, car: Vehicle, pos: Vector2, side: float, deep: Callable) -> float:
	var own := v._depth(pos, 0.0) - v._depth(car.position, 0.0)
	var span: Array = deep.call(car)
	var near := (car.heading.x - car.heading.y) * side > 0.0
	return (span[1] + 0.05 if near else span[0] - 0.05) + clampf(own, -4.0, 4.0) * 0.01


## 열린 정도에 따른 문짝들: [그림, 경첩 (지도 픽셀), 깊이를 잴 자리]
static func _leaves(car: Vehicle, d: Array, k: float) -> Array:
	var s: float = d[1]
	var half := half_of(car, d)
	var head := car.heading.angle()
	var name: String = "v_door_%s_%s/" % [d[5], "l" if s < 0.0 else "r"]
	var hinge := Vector2(d[2] * K, s * half)
	var e := smoothstep(0.0, 1.0, k)
	if d[4] == "slide":
		hinge += Vector2(-d[3] * K * 0.96 * maxf(0.0, e - 0.12) / 0.88, s * 0.06 * minf(1.0, e / 0.12))
		return [[name + str(_way(head)), at(car, hinge), at(car, hinge - Vector2(d[3] * K * 0.5, 0))]]
	if d[4] == "fold":
		# 두 짝이 앞뒤 기둥 쪽으로 접혀요. 뒤쪽 짝은 반대편 문짝을 돌려서 써요
		var turn := e * 1.45
		var back := Vector2((d[2] - d[3]) * K, s * half)
		var other: String = "v_door_%s_%s/" % [d[5], "r" if s < 0.0 else "l"]
		var arm: Vector2 = Vector2(-cos(turn), s * sin(turn)) * d[3] * K * 0.25
		return [[name + str(_way(head - s * turn)), at(car, hinge), at(car, hinge + arm)],
			[other + str(_way(head + PI + s * turn)), at(car, back), at(car, back + Vector2(-arm.x, arm.y))]]
	var open := e * OPEN
	return [[name + str(_way(head - s * open)), at(car, hinge), at(car, hinge + Vector2(-cos(open), s * sin(open)) * d[3] * K * 0.5)]]


static func _way(angle: float) -> int:
	return posmod(roundi(angle / TAU * 64.0), 64)


static func _rise(v: IsoView, car: Vehicle) -> Vector2:
	return Vector2(0, car.height() * WorldMap.LOW_H)


static func _draw_leaf(v: IsoView, car: Vehicle, leaf: Array) -> void:
	v._prop_art(leaf[0], v._iso(leaf[1]) - _rise(v, car), Color.WHITE, IsoView._faded(coat(car), 0.06, 1.12), 1.0, false)


## 포탑 위의 뚜껑 자리 [지도 자리, 높이 (픽셀)]
static func _hatch(car: Vehicle) -> Array:
	var h: Array = HATCH[car.kind]
	var f := Vector2.from_angle(car.aim)
	var mid := car.position + car.heading * float(car.stats()["mount"]) * WorldMap.TILE
	return [mid + (f * h[0] + Vector2(-f.y, f.x) * h[1]) * K * WorldMap.TILE, h[2] * Z]


static func _draw_hatch(v: IsoView, car: Vehicle, spot: Array, k: float) -> void:
	var c := v._iso(spot[0]) - _rise(v, car) - Vector2(0, spot[1])
	v._m.poly(v._ellipse(c, 11.0, 5.5), Color(0.05, 0.05, 0.05, minf(1.0, k * 4.0)))
	var back: Vector2 = spot[0] - Vector2.from_angle(car.aim) * 0.34 * K * WorldMap.TILE
	v._prop_art("v_door_hatch_l/%d" % _way(car.aim), v._iso(back) - _rise(v, car) - Vector2(0, spot[1]), Color.WHITE, Color.WHITE, lerpf(0.35, 1.0, smoothstep(0.0, 1.0, k)), false)


## 지금 어떤 모습인지: pos 지도 자리, up 높이 (픽셀), look 보는 쪽 (화면), pose, t, big 크기, walk 걷는지, close 차에 붙어 있는지, seated 문 안에 앉았는지, cut 가려진 아랫몸 (픽셀)
func _pose(a: Act) -> Dictionary:
	var car := a.car
	var ahead := _screen(car.heading)
	var side := Vector2(-car.heading.y, car.heading.x) * signf(a.spot.y)
	var o := {"pos": at(car, a.spot), "up": 0.0, "look": _screen(-side), "pose": "", "t": 0.5, "big": 1.0, "walk": false, "close": true, "seated": false, "cut": 0.0}
	if a.step == "walk":
		var p := _ground(a)
		var next := _along(a.path, a.gone + 0.05)
		o["pos"] = at(car, p)
		o["walk"] = true
		o["close"] = false
		if p.distance_to(next) > 0.001:
			o["look"] = _screen(at(car, next) - at(car, p))
		return o
	if a.step == "open":
		if a.out:
			o["k"] = 1.0
			return _sitting(a, o, 1.0, ahead)
		o["pose"] = "lunge"           # 손잡이를 잡고 당겨요
		return o
	if a.step == "shut" and a.out:
		o["pose"] = "lunge"           # 돌아서서 문을 밀어 닫아요
		return o
	var k := 1.0 - a.t if a.out else a.t
	if a.step == "shut":
		k = 1.0
	return _sitting(a, o, k, ahead)


## k = 0 문 앞에 섰음, 1 다 앉았음
func _sitting(a: Act, o: Dictionary, k: float, ahead: Vector2) -> Dictionary:
	var car := a.car
	if a.door < 0:
		var hop: Array = HOPS[car.kind]
		var e := smoothstep(0.0, 1.0, k)
		o["pos"] = at(car, a.spot * (1.0 - e))
		o["up"] = hop[1] * e + sin(k * PI) * (12.0 if car.kind in ["horse", "boat"] else 5.0)
		o["look"] = ahead if k > 0.35 else o["look"]
		o["pose"] = hop[2] if k > 0.72 else ("air" if k > 0.12 else "")
		return o
	var d: Array = doors_of(car)[a.door]
	var floor_z: float = DOORS[car.kind]["floor"] * Z
	if d[4] == "hatch":
		var top := _hatch(car)
		if k < 0.6:
			var e := k / 0.6
			o["pos"] = at(car, a.spot).lerp(top[0], smoothstep(0.35, 1.0, e))
			o["up"] = lerpf(0.0, top[1], smoothstep(0.0, 0.75, e))
			o["pose"] = "climb" if e < 0.75 else ""
			return o
		o["pos"] = top[0]
		o["cut"] = (k - 0.6) / 0.4 * 56.0      # 뚜껑 속으로 내려가요
		o["up"] = top[1] - o["cut"]
		o["look"] = _screen(Vector2.from_angle(car.aim))
		return o
	var half := half_of(car, d)
	var sill := Vector2(a.spot.x, signf(a.spot.y) * (half + 0.1))
	var seat := seat_at(car, d)
	if k < 0.4:
		var e := k / 0.4
		o["pos"] = at(car, a.spot.lerp(sill, e))
		o["up"] = floor_z * 0.6 * e if floor_z > 16.0 else 0.0
		o["pose"] = "climb" if floor_z > 16.0 else ("" if d[4] != "climb" else "air")
		o["walk"] = o["pose"] == ""
		return o
	var e := smoothstep(0.0, 1.0, (k - 0.4) / 0.6)
	o["pos"] = at(car, sill.lerp(seat, e))
	o["up"] = lerpf(floor_z * 0.6 if floor_z > 16.0 else 0.0, floor_z - 5.0, e)
	o["look"] = ahead
	o["pose"] = "sit" if not car.kind in ["bus", "railbus"] and d[0] != "h" else ""
	o["big"] = lerpf(1.0, 0.84, e)
	o["seated"] = k > 0.55 and d[5] != ""
	if d[5] == "":
		o["cut"] = 20.0 * e             # 창이나 조종석 속으로 다리부터 들어가요
	return o


## 지도의 방향을 화면에서 보는 쪽으로
static func _screen(d: Vector2) -> Vector2:
	return Vector2(d.x - d.y, d.x + d.y)


func _draw(v: IsoView, a: Act, o: Dictionary) -> void:
	var who := a.who
	var lift: float = a.car.height() + o["up"] / WorldMap.LOW_H
	var inner: bool = o["up"] > 1.0 or o["seated"]
	v._aboard = inner
	v._waist = o["cut"]
	if who == player:
		var from := v._m.pts.size()
		v._player_art(o["pos"], lift, o["look"], o["pose"], o["t"], o["walk"], true, a.ph)
		if o["big"] != 1.0:
			v._m.grow(from, v._iso(o["pos"]) - Vector2(0, lift * WorldMap.LOW_H), o["big"])
	elif who is Friend:
		var from := v._m.pts.size()
		v._mate_art(who, o["pos"], lift, o["look"], o["pose"], o["t"], o["walk"], a.ph)
		if o["big"] != 1.0:
			v._m.grow(from, v._iso(o["pos"]) - Vector2(0, lift * WorldMap.LOW_H), o["big"])
	else:
		_draw_other(v, who, o, lift, a.ph)
	v._waist = 0.0
	v._aboard = false
	if o["seated"]:
		# 문 둘레의 차체가 앉은 사람의 머리와 다리를 가려요
		var id := _hole(a.car, a.door, "v_jamb_")
		if a.car.paint == "" or not COATS.has(a.car.kind):
			v._prop_art(id, v._iso(a.car.position) - _rise(v, a.car), Color.WHITE, IsoView._faded(v._car_color(a.car), 0.06, 1.12), 1.0, false)


## 아이들과 개: 잠깐 그 자리에 세워서 제 그림대로 그리고 들어 올려요
func _draw_other(v: IsoView, who: Node2D, o: Dictionary, lift: float, ph: float) -> void:
	var was := {}
	for key: String in ["position", "look", "moving", "anim_phase", "inside", "sitting", "lift"]:
		if key in who:
			was[key] = who.get(key)
	who.position = o["pos"]
	who.look = o["look"]
	who.moving = o["walk"]
	who.anim_phase = ph
	if "inside" in who:
		who.inside = false
	if "sitting" in who:
		who.sitting = o["pose"] == "sit"
	if "lift" in who:
		who.lift = 0.0
	v._waist = 0.0
	var from := v._m.pts.size()
	v._draw_actor_full(who)
	var feet := v._iso(o["pos"])
	var up := Transform2D(0.0, -Vector2(0, lift * WorldMap.LOW_H))
	var tail := up * v._m.pts.slice(from)
	v._m.pts.resize(from)
	v._m.pts.append_array(tail)
	if o["big"] != 1.0:
		v._m.grow(from, feet - Vector2(0, lift * WorldMap.LOW_H), o["big"])
	for key: String in was:
		who.set(key, was[key])
