class_name Proto
extends RefCounted
## 지하 연구소에서만 나오는 시제품 총 (표는 arsenal.gd의 "lab" 갈래, 나오는 자리는 여기의 KIT).
##   arc    방전 소총: 맞은 놈에게서 곁의 놈으로 전기가 튀고, 튄 놈은 잠깐 굳어요
##   needle 신경침: 소리 없이 재워요. 덩치도 한동안 못 움직여요
##   frost  냉각 분사기: 앞의 부채꼴을 얼려요. 얼어붙은 놈은 더 크게 깨져요. 불도 꺼요
##   coil   코일 저격포: 벽이든 사람이든 한 줄로 꿰뚫어요
##   seek   추적 소총: 총알이 겨눈 쪽의 놈을 알아서 따라가요

## 연구소마다 [그곳에만 있는 총, 방호복]
const KIT := [["arcrifle", "sealsuit"], ["needler", "sealarmy"], ["cryogun", "sealsuit"], ["coilgun", "sealarmy"], ["seekrifle", "sealsuit"]]
const GIVE := {"cell": 72, "dart": 48, "cryo": 240, "caseless": 160}
const CHAIN := 5
const JUMP := 150.0
const CONE := 0.3
const CURVE := 0.42                   # 추적탄이 휘어 갈 수 있는 각도
const NAP := 14.0
const FREEZE := 3.6
const BRITTLE := 2.4                  # 언 놈이 더 다치는 배율


static func only_lab(id: String) -> bool:
	return Arsenal.GUNS.has(id) and Arsenal.GUNS[id][1] == "lab"


static func fire(p: Player, d: Vector2, w: Dictionary) -> void:
	match String(w["proto"]):
		"arc": _arc(p, d, w)
		"needle": _needle(p, d, w)
		"frost": _frost(p, d, w)
		"coil": _coil(p, d, w)
		"seek": _seek(p, d, w)


static func _beam(p: Player, pts: Array, kind: String, secs := 0.16) -> void:
	p.get_tree().call_group("strain", "beam", PackedVector2Array(pts), kind, p.lift, secs)


static func _hit(p: Player, z: Node2D, amount: float) -> void:
	if z is Zombie and z.chill >= 1.0 and amount > 0.0:
		amount *= BRITTLE
	z.call("hurt", amount * p.perk_f("gun_damage", 1.0) * p._first_shot(z), p.position)
	p.gain_tree_xp("gun", 3.0)


## 밀쳐 내지 않고 다치게만 해요
static func _sting(p: Player, z: Zombie, amount: float) -> void:
	z.health -= amount * z.armor()
	z.shown = 1.6
	p.gain_tree_xp("gun", 1.0)
	if z.health <= 0.0:
		z.hurt(1.0, p.position)


static func _up(z: Variant) -> bool:
	return is_instance_valid(z) and not z.is_queued_for_deletion() and float(z.get("health")) > 0.0


static func titan(z: Node2D) -> bool:
	return z is Zombie and z.titan()


## 겨눈 줄에서 처음 맞는 놈 [끝난 자리, 놈 또는 null]
static func _first(p: Player, d: Vector2, w: Dictionary) -> Array:
	var end := p._bullet_end(d, w["range"])
	var hits := p._on_line(d, p.position.distance_to(end) if p.level == 0 else float(w["range"]))
	return [end, null] if hits.is_empty() else [hits[0].position, hits[0]]


static func _arc(p: Player, d: Vector2, w: Dictionary) -> void:
	var first := _first(p, d, w)
	if first[1] == null:
		_beam(p, [p.position, p.position + d * minf(260.0, p.position.distance_to(first[0]))], "arc")
		return
	var pts: Array = [p.position]
	var done: Array = []
	var now: Node2D = first[1]
	var dmg: float = w["damage"]
	var foes := p._foes()
	while now != null and done.size() <= CHAIN:
		pts.append(now.position)
		done.append(now)
		var at := now.position
		if now is Zombie:
			now.stun = maxf(now.stun, 0.9 if not now.titan() else 0.25)
		_hit(p, now, dmg)
		dmg *= 0.78
		now = null
		var best := JUMP
		for z: Node2D in foes:
			if not _up(z) or z in done or z.get("level") != p.level:
				continue
			var far := z.position.distance_to(at)
			if far < best and (p.level != 0 or p.world.sight_clear(at, z.position)):
				best = far
				now = z
	_beam(p, pts, "arc", 0.2)


static func _needle(p: Player, d: Vector2, w: Dictionary) -> void:
	var first := _first(p, d, w)
	p.get_tree().call_group("fx_view", "shaft", p.position, first[0], p.lift, "bolt")
	var z: Node2D = first[1]
	if z == null:
		return
	if z is Zombie:
		if z.titan():
			z.stun = maxf(z.stun, NAP * 0.4)
			z.rush_t = 0.0
			z.roar_t = -1.0
		else:
			z.fell(NAP * (2.0 if z.kind in ["brute", "fat"] else 1.0))
		z.wind = -1.0
		z.leap_t = 0.0
		_sting(p, z, w["damage"])                 # 주삿바늘이라 놀라서 깨지도, 누가 쐈는지 알지도 못해요
	else:
		_hit(p, z, w["damage"])


static func _frost(p: Player, d: Vector2, w: Dictionary) -> void:
	var reach: float = w["range"]
	_beam(p, [p.position, p.position + d * reach], "frost", 0.3)
	for z: Node2D in p._foes():
		var to := z.position - p.position
		if to.length() > reach or z.get("level") != p.level or to.length() > 30.0 and absf(d.angle_to(to)) > CONE:
			continue
		if p.level == 0 and not p.world.sight_clear(p.position, z.position):
			continue
		if z is Zombie:
			z.slow(3.0, 0.3)
			var was: float = z.chill
			z.chill = minf(1.3, z.chill + (0.13 if not z.titan() else 0.035))
			if was < 1.0 and z.chill >= 1.0:
				z.stun = maxf(z.stun, FREEZE)
				Sfx.play("frost", z.position, 2.0, 0.5)
			_sting(p, z, float(w["damage"]) * (BRITTLE if z.chill >= 1.0 else 1.0) * p.perk_f("gun_damage", 1.0))
			z.hurt_flash = 0.1
			if z.stun <= 0.0 and z.state != Zombie.State.CHASE:
				z.alert(p.position)
		else:
			_hit(p, z, w["damage"])
	if p.fire != null and randf() < 0.3:
		p.fire.spray(p.position, d)


static func _coil(p: Player, d: Vector2, w: Dictionary) -> void:
	var reach: float = w["range"]
	var k := 1.0
	for z: Node2D in p._on_line(d, reach):
		_hit(p, z, float(w["damage"]) * k)
		k *= 0.93
	_beam(p, [p.position, p.position + d * reach], "coil", 0.5)


static func _seek(p: Player, d: Vector2, w: Dictionary) -> void:
	var best: Node2D = null
	var score := INF
	for z: Node2D in p._foes():
		var to := z.position - p.position
		var off := absf(d.angle_to(to))
		if off > CURVE or to.length() > float(w["range"]) or int(z.get("level")) < 0:
			continue
		var s := off * 420.0 + to.length() * 0.35
		if s < score and (p.level != 0 or p.world.sight_clear(p.position, z.position)):
			score = s
			best = z
	if best == null:
		_beam(p, [p.position, p._bullet_end(d, w["range"])], "seek", 0.12)
		return
	var far := p.position.distance_to(best.position)
	var pts: Array = []
	for i in 9:                                # 겨눈 쪽으로 나갔다가 놈에게 휘어 들어가요
		var t := i / 8.0
		pts.append(p.position.lerp(p.position + d * far * 0.6, t).lerp((p.position + d * far * 0.6).lerp(best.position, t), t))
	_beam(p, pts, "seek", 0.14)
	_hit(p, best, w["damage"])


# ---------------------------------------------------------------- 무기고에 두는 것 (lab.gd의 arm)

static func piles(theme: int) -> Array[Dictionary]:
	var gun: String = KIT[theme][0]
	var feed: String = Arsenal.GUNS[gun][2]
	return [{"w:" + gun: 1, "ammo:" + feed: GIVE[feed]}, {"a:" + KIT[theme][1]: 1, "filter": 2}, {"w:dawnrifle": 1, "ammo:caseless": GIVE["caseless"]}, {"ammo:" + feed: GIVE[feed] / 2, "ammo:556": 60}]


# ---------------------------------------------------------------- 빛줄기

static func draw_beam(v: IsoView, b: Dictionary) -> void:
	var k: float = 1.0 - b["t"] / b["secs"]
	var up := Vector2(0, float(b["lift"]) * WorldMap.LOW_H + 30.0)
	var pts: PackedVector2Array = b["pts"]
	var on := func(i: int) -> Vector2: return v._iso(pts[i]) - (up if i == 0 else Vector2(0, 26.0))
	match String(b["kind"]):
		"arc":
			for i in pts.size() - 1:
				var from: Vector2 = on.call(i)
				var to: Vector2 = on.call(i + 1)
				var side := (to - from).orthogonal().normalized()
				var n := maxi(3, int(from.distance_to(to) / 14.0))
				for strand in 2:
					var line := PackedVector2Array([from])
					for j in range(1, n):
						line.append(from.lerp(to, float(j) / n) + side * randf_range(-9.0, 9.0))
					line.append(to)
					if strand == 0:
						v.draw_polyline(line, Color(0.35, 0.65, 1.0, 0.35 * k), 6.0)
					v.draw_polyline(line, Color(0.82, 0.94, 1.0, 0.95 * k), 1.7 - strand * 0.7)
				v._puff(to, 26.0, Color(0.55, 0.8, 1.0, 0.5 * k))
			v._puff(on.call(0), 16.0, Color(0.7, 0.9, 1.0, 0.7 * k))
		"coil":
			var from: Vector2 = on.call(0)
			var to: Vector2 = on.call(1)
			v.draw_line(from, to, Color(0.45, 0.75, 1.0, 0.28 * k), 12.0 * k + 2.0)
			v.draw_line(from, to, Color(0.95, 0.99, 1.0, 0.9 * k), 2.6 * k + 0.6)
			var side := (to - from).normalized().orthogonal()
			for i in 26:                      # 지나간 자리에 남아 벌어지는 고리
				var at := from.lerp(to, i / 26.0)
				v.draw_line(at - side * (3.0 + 15.0 * (1.0 - k)), at + side * (3.0 + 15.0 * (1.0 - k)), Color(0.7, 0.88, 1.0, 0.4 * k), 1.2)
			v._puff(from, 44.0 * k + 8.0, Color(0.8, 0.93, 1.0, 0.8 * k))
		"frost":
			var from: Vector2 = on.call(0)
			var to: Vector2 = on.call(1)
			for i in 11:
				var h := Region._hash(int(b["seed"]) + i, i * 5) % 100 / 100.0
				var t := clampf(i / 11.0 * (1.35 - k * 0.5), 0.05, 1.0)
				var side := (to - from).orthogonal() * (h - 0.5) * 0.55 * t
				v._puff(from.lerp(to, t) + side, 7.0 + 25.0 * t, Color(0.5, 0.78, 0.95, 0.42 * k * (1.1 - t * 0.6)))
				v._puff(from.lerp(to, t) + side * 0.7 - Vector2(0, 3), 4.0 + 13.0 * t, Color(0.93, 0.98, 1.0, 0.6 * k * (1.1 - t * 0.6)))
		"seek":
			var line := PackedVector2Array()
			for i in pts.size():
				line.append(v._iso(pts[i]) - Vector2(0, lerpf(up.y, 26.0, float(i) / maxi(1, pts.size() - 1))))
			if line.size() > 1:
				v.draw_polyline(line, Color(1.0, 0.45, 0.2, 0.3 * k), 4.5, true)
				v.draw_polyline(line, Color(1.0, 0.85, 0.6, 0.9 * k), 1.5, true)
