class_name Wary
extends RefCounted
## 길에서 만나는 사람들의 조심성 (survivor.gd의 roam, 아직 일행이 아닌 friend.gd).
## 다들 살아남는 게 먼저라, 저들과는 되도록 안 싸워요. 저마다 나를 찾아온 까닭(people.gd의 kind)대로 움직여요.
##   뒤지러 다니는 사람: 건물 벽에 붙어 다니면서 쓸 만한 걸 뒤지고, 저들이 보이면 숨을 죽이고 돌아가요
##   들켰으면: 안 보이는 데로 달아나요. 코앞까지 잡히면 밀쳐 내고 또 달아나요
##   사냥꾼(cull): 저들을 잡으러 다니는 사람. 총과 방탄조끼가 있고 몸이 단단해요. 거리를 두고 쏘고, 물러서면서 싸워요

const EYES := 430.0                # 둘레의 놈들을 살피는 거리
const WORRY := 215.0               # 이 안에 깨어 있는 놈이 보이면 숨을 죽여요
const BERTH := 125.0               # 놈들을 이만큼은 비켜 가요
const GRAB := 46.0                 # 잡힐 만큼 가까운 거리
const SNEAK := 64.0
const FLEE := 212.0
const PATIENCE := 11.0             # 길이 막히면 이만큼 숨어서 기다려 봐요
const HUNTER_HP := 240.0
const MAG := 12
const JOB := 8                     # 같이 사냥하면 이만큼 잡고 나눠요

var who: Resident
var world: WorldMap
var near: Array[Zombie] = []       # 둘레의 놈들
var hot: Array[Zombie] = []        # 나를 쫓는 놈들
var mode := ""                     # "" 평소, "hush" 숨죽임, "hide" 숨음, "flee" 달아남, "work" 뒤지는 중
var spot := Vector2.INF            # 숨거나 달아나는 자리
var chores: Array[Vector2] = []    # 나에게 오기 전에 뒤질 자리들
var kills := 0
var rounds := MAG
var _scan := 0.0
var _via := Vector2.INF
var _via_t := 0.0
var _side := 0.0                   # 돌아가는 쪽. 한번 정하면 웬만해선 안 바꿔요
var _calm := 0.0                   # 마지막으로 쫓긴 뒤 숨을 고르는 시간
var _held := 0.0                   # 길이 막혀서 기다린 시간
var _shove := 0.0
var _busy := 0.0
var _hushed := false
var _load := 0.0
var _mark: Zombie = null


func _init(n: Resident) -> void:
	who = n
	world = n.world


## 저들 때문에 말할 겨를이 없는지
func busy() -> bool:
	return mode in ["flee", "hide"]


func rummaging() -> bool:
	return mode == "work" and _busy > 0.0 and not who.moving


## 한 순간을 살아요. want = 가려는 곳 (없으면 INF), pace = 걸음, brisk = 쫓기듯 바삐 가는 사람이라 돌아가지 않아요
func live(delta: float, want: Vector2, pace: float, brisk := false) -> void:
	_scan -= delta
	_shove -= delta
	_calm -= delta
	_via_t -= delta
	if _scan <= 0.0:
		_scan = 0.3
		_look_round()
	var was := mode
	if not hot.is_empty():
		_run(delta, want, pace, brisk)
	elif _calm > 0.0 and not brisk:
		mode = "hide"
		_stay_low(delta)
	elif brisk or near.is_empty():
		mode = ""
		_held = 0.0
		if want.is_finite() and not _work(delta) and who.position.distance_to(want) > 14.0:
			who._step(delta, want, pace)
	else:
		_creep(delta, want, pace)
	who.set_meta("hush", {"hush": 0.5, "hide": 0.4, "work": 0.65, "flee": 1.2}.get(mode, 0.85))
	if mode != was:
		who._repath = 0.0
		if mode == "hide" and not _hushed and who.get("player") != null and who.position.distance_to(who.player.position) < 240.0:
			_hushed = true
			who.say(["쉿… 저기 있어요. 안 보이는 데로 와요", "목소리 낮춰요. 아직 못 봤어요", "가만히 있어요. 지나갈 거예요"][randi() % 3])


func _look_round() -> void:
	near.clear()
	hot.clear()
	for z: Zombie in who.get_tree().get_nodes_in_group("zombies"):
		if z.level != 0 or z.is_queued_for_deletion():
			continue
		var d := z.position.distance_to(who.position)
		if d > EYES:
			continue
		var out := z.floored > 0.0 or z.rise > 0.0 or z.dozing
		if not out and (z._prey == who and d < 330.0 or z.state == Zombie.State.CHASE and d < 150.0 or d < GRAB + 14.0) and world.sight_clear(z.position, who.position):
			hot.append(z)
		if d < 90.0 or world.sight_clear(who.position, z.position):
			near.append(z)


static func _close(all: Array[Zombie], to: Vector2) -> Zombie:
	var out: Zombie = null
	var best := INF
	for z in all:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.position.distance_squared_to(to) < best:
			best = z.position.distance_squared_to(to)
			out = z
	return out


# ---------------------------------------------------------------- 숨죽여 다니기

## 아직 못 본 놈들 곁을 지나가요
func _creep(delta: float, want: Vector2, pace: float) -> void:
	var z := _close(near, who.position)
	var d := z.position.distance_to(who.position) if z != null else INF
	var close := d < WORRY
	if not want.is_finite() or who.position.distance_to(want) <= 14.0:
		# 서서 이야기하는 중이에요. 너무 가까우면 안 보이는 데로 물러나요
		if d < 165.0:
			mode = "hide"
			_stay_low(delta)
		else:
			mode = "hush" if close else ""
		return
	if _work(delta):
		return
	if _via_t <= 0.0 or _via != want and _via.is_finite() and who.position.distance_to(_via) < 18.0:
		_via_t = 0.9
		_via = _round(want)
	if _via == Vector2.INF:
		# 돌아갈 길도 없어요. 지나갈 때까지 숨어 있어요
		_held += delta
		if _held < PATIENCE:
			mode = "hide"
			_stay_low(delta)
			return
		_via = want
	else:
		_held = maxf(0.0, _held - delta * 0.5)
	mode = "hush" if close else ""
	who._step(delta, _via, minf(pace, SNEAK) if close else pace)


## want까지 가는 길에 놈들이 있으면 비켜 가는 자리를 골라요. 어디로도 못 가면 INF
func _round(want: Vector2) -> Vector2:
	var to := want - who.position
	var dir := to.normalized()
	var ahead := minf(340.0, to.length())
	var open := world.reach_clear(who.position, who.position + dir * ahead)
	if not open:
		# 건물을 돌아가야 해요. 길이 꺾이는 데까지만 내다봐요
		var next := world.next_step(who.position, want) - who.position
		if next.length() > 2.0:
			dir = next.normalized()
			ahead = 120.0
	if _clear(who.position + dir * ahead) >= BERTH:
		_side = 0.0
		return who.position + dir * minf(130.0, ahead) if open else want
	var best := Vector2.INF
	var top := -INF
	var side := _side
	var least := minf(BERTH * 0.85, _clear(who.position) * 0.9)
	for a: float in [0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.9, -1.9]:
		for far: float in [130.0, 70.0]:
			var p := who.position + dir.rotated(a) * far
			if not world.can_stand(p, Resident.RADIUS, 0) or not world.reach_clear(who.position, p):
				continue
			var room := _clear(p)
			if room < least:
				break
			var score := minf(room, 220.0) - absf(a) * 55.0 - (160.0 if _side * a < 0.0 else 0.0)
			if score > top:
				top = score
				best = p
				side = signf(a)
			break
	_side = side
	return best


## p까지 곧장 갈 때 가장 가까이 지나는 놈과의 거리. 잠든 놈 곁은 조금 더 붙어도 돼요
func _clear(p: Vector2) -> float:
	var out := INF
	for z in near:
		if is_instance_valid(z):
			out = minf(out, Geometry2D.get_closest_point_to_segment(z.position, who.position, p).distance_to(z.position) * (1.7 if z.dozing else 1.0))
	return out


## 안 보이는 데를 찾아가서 웅크려요
func _stay_low(delta: float) -> void:
	if not spot.is_finite() or _seen_at(spot) and _via_t <= 0.0:
		_via_t = 0.8
		spot = _shelter()
	if spot.is_finite() and who.position.distance_to(spot) > 10.0:
		who._step(delta, spot, SNEAK * 1.25)
		return
	var z := _close(near, who.position)
	if z != null:
		who._face(z.position - who.position)


func _seen_at(p: Vector2) -> bool:
	return near.any(func(z: Variant) -> bool: return is_instance_valid(z) and world.sight_clear(z.position, p))


## 둘레에서 아무 놈한테도 안 보이는 가장 가까운 자리
func _shelter() -> Vector2:
	var best := who.position if not _seen_at(who.position) else Vector2.INF
	if best.is_finite():
		return best
	var top := -INF
	for far: float in [55.0, 100.0, 160.0]:
		for i in 12:
			var p := who.position + Vector2.from_angle(i * TAU / 12.0 + far) * far
			if not world.can_stand(p, Resident.RADIUS, 0) or not world.reach_clear(who.position, p):
				continue
			var score := minf(_clear(p), 200.0) - far * 0.6 + (0.0 if _seen_at(p) else 160.0)
			if score > top:
				top = score
				best = p
	return best


# ---------------------------------------------------------------- 들켰을 때

func _run(delta: float, want: Vector2, pace: float, brisk: bool) -> void:
	mode = "flee"
	_calm = randf_range(2.5, 4.5)
	_hushed = true
	var z := _close(hot, who.position)
	if z == null:
		return
	var d := z.position.distance_to(who.position)
	if d < GRAB and _shove <= 0.0 and world.reach_clear(who.position, z.position):
		# 잡혔어요. 밀쳐 내고 틈을 만들어요
		_shove = 1.5
		who.stab_t = 0.25
		who._face(z.position - who.position)
		Sfx.play("hit", who.position, -7.0)
		_hit(z, 12.0)
		if is_instance_valid(z):
			z.push(who.position, 54.0, 1.1)
		return
	if brisk and want.is_finite():
		who._step(delta, want, pace)
		return
	if not spot.is_finite() or _via_t <= 0.0 or who.position.distance_to(spot) < 16.0:
		_via_t = 0.6
		spot = _away()
	if spot.is_finite():
		who._step(delta, spot, FLEE)
	elif who is Survivor and who.gun and who._cool <= 0.0:
		who._face(z.position - who.position)
		who._shoot(z)                    # 구석에 몰렸어요


func _hit(z: Zombie, amount: float) -> void:
	z.set_meta("by_fort", true)          # 내가 잡은 것으로 안 쳐요
	z.hurt(amount, who.position, false)
	if is_instance_valid(z) and not z.is_queued_for_deletion():
		z.remove_meta("by_fort")


## 쫓아오는 놈들에게서 멀어지는 자리. 모퉁이 뒤처럼 안 보이는 데를 더 좋아해요
func _away() -> Vector2:
	var best := Vector2.INF
	var top := -INF
	var z := _close(hot, who.position)
	for i in 16:
		var dir := Vector2.from_angle(i * TAU / 16.0)
		for far: float in [230.0, 130.0, 60.0]:
			var p := who.position + dir * far
			if not world.can_stand(p, Resident.RADIUS, 0) or not world.reach_clear(who.position, p):
				continue
			var room := 400.0
			for o in near + hot:
				if is_instance_valid(o):
					room = minf(room, o.position.distance_to(p))
			var score := room + far * 0.3 + (90.0 if not world.sight_clear(z.position, p) else 0.0) + 40.0 * dir.dot((who.position - z.position).normalized())
			if score > top and room > z.position.distance_to(who.position) * 0.9:
				top = score
				best = p
			break
	return best


# ---------------------------------------------------------------- 뒤지고 다니기

## 나에게 오기 전에 둘레를 뒤져요: 벽이나 차, 쓰레기통처럼 몸을 붙일 수 있는 데 한두 군데
func find_chores(toward: Vector2) -> void:
	for i in 40:
		var p := who.position.lerp(toward, randf_range(0.15, 0.6)) + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 260.0)
		var c := world.cell_of(p)
		if world.walkable(c, 0) and not world.is_indoor(c) and _against(c) != Vector2.ZERO and p.distance_to(toward) > 230.0:
			chores.append(world.center_of(c))
			if chores.size() >= 1 + randi() % 2:
				break


func _against(c: Vector2i) -> Vector2:
	for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		if not world.walkable(c + d, 0):
			return Vector2(d)
	return Vector2.ZERO


func _work(delta: float) -> bool:
	if chores.is_empty():
		return false
	mode = "work"
	if who.position.distance_to(chores[0]) > 16.0:
		_held += delta * 0.3
		who._step(delta, chores[0], 92.0)
		if _held > PATIENCE:
			_held = 0.0
			chores.pop_front()           # 못 가는 데예요
		return true
	if _busy <= 0.0:
		_busy = randf_range(3.5, 7.0)
		if who.position.distance_to(who.player.position) < 420.0:
			Sfx.play("pickup", who.position, -10.0)
	_busy -= delta
	who._face(_against(world.cell_of(chores[0])))
	if _busy <= 0.0:
		_held = 0.0
		chores.pop_front()
	return true


# ---------------------------------------------------------------- 사냥꾼

## 저들을 잡으러 다니는 사람. 멀리서 쏘고, 붙으면 물러서고, 잡히면 도끼로 찍어요
func hunt(delta: float, want: Vector2, pace: float) -> void:
	_scan -= delta
	_shove -= delta
	_via_t -= delta
	_load -= delta
	mode = ""
	who.set_meta("hush", 1.0)
	if _scan <= 0.0:
		_scan = 0.3
		_look_round()
		_mark = _close(near, who.position)
	if _load > 0.0 and _load - delta <= 0.0:
		rounds = MAG
	if _mark == null or not is_instance_valid(_mark) or _mark.is_queued_for_deletion():
		_mark = null
		if want.is_finite() and who.position.distance_to(want) > 14.0:
			who._step(delta, want, pace)
		if rounds < MAG and _load <= 0.0:
			_reload()
		return
	var d := _mark.position.distance_to(who.position)
	mode = "hunt"
	if d < 54.0 and world.reach_clear(who.position, _mark.position):
		who._face(_mark.position - who.position)
		if _shove <= 0.0:
			_shove = 0.75
			who.stab_t = 0.25
			Sfx.play("hit", who.position, -3.0)
			var z := _mark
			_hit(z, 92.0)
			_count(z)
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z.push(who.position, 40.0, 0.8)
		return
	var crowd := hot.filter(func(z: Variant) -> bool: return is_instance_valid(z) and z.position.distance_to(who.position) < 165.0).size()
	if d < 125.0 or crowd >= 3 or _load > 0.0 and d < 260.0:
		# 등을 안 보이고 물러서면서 쏴요
		if not spot.is_finite() or _via_t <= 0.0 or who.position.distance_to(spot) < 16.0:
			_via_t = 0.6
			if hot.is_empty():
				hot.append(_mark)
			spot = _away()
		if spot.is_finite():
			who._step(delta, spot, FLEE * 0.85 if crowd >= 3 or d < 90.0 else 110.0)
	elif d > 330.0:
		who._step(delta, _mark.position, pace)
		return
	else:
		who._face(_mark.position - who.position)
	if _load <= 0.0 and who._cool <= 0.0 and d < 360.0 and world.sight_clear(who.position, _mark.position):
		if rounds <= 0:
			_reload()
			return
		rounds -= 1
		var z := _mark
		who._face(z.position - who.position)
		who._shoot(z)
		who._cool = randf_range(0.5, 0.85)
		_count(z)


func _count(z: Variant) -> void:
	if not is_instance_valid(z) or z.is_queued_for_deletion() or z.health <= 0.0:
		kills += 1
		_mark = null


func _reload() -> void:
	_load = 2.3
	Sfx.play("reload", who.position, -4.0)
