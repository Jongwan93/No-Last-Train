class_name Strain
extends Node
## 지하 연구소의 좀비들 (수치는 zombie.gd의 KINDS, 자리는 lab.gd의 WHO).
##   doctor   흰 가운. 손에 쥔 주사기에 찔리면 눈꺼풀이 무거워져요.
##   suit     방호복을 입은 채 변한 놈. 잘 안 다치고, 쓰러지면 옷에서 가스가 새요.
##   spitter  목이 부푼 놈. 내가 서 있던 자리로 산을 뱉어요. 비키면 피할 수 있지만 바닥에 웅덩이가 남아요.
##   screamer 입이 찢어진 놈. 나를 보면 비명을 질러서 둘레를 다 깨우고, 겨눈 총이 흔들려요.
##   glass    살이 비치는 놈. 가까이 오거나 다치기 전에는 거의 안 보여요. 발소리는 나요.
##   patient  환자복. 한 번 쓰러뜨려도 다시 일어나요.
##   hunter   웅크렸다가 몸을 날려요. 피하면 잠깐 틈이 생겨요.
##   heavy    철판을 두른 군인. 총알이 잘 안 들어가요.
##   subject  거대한 실험체. 달려들고, 산을 사방으로 뿌리고, 반쯤 다치면 비명을 질러요.
## 여기 노드는 날아가는 산, 바닥의 웅덩이, 가스, 시제품 총의 빛줄기를 갖고 있어요.

const KIN: Array[String] = ["doctor", "suit", "spitter", "screamer", "glass", "patient", "hunter", "heavy", "subject"]
const FAR := 330.0                    # 산이 닿는 거리
const NEAR := 110.0                   # 이보다 가까우면 뱉지 않고 물어요
const FLY := 400.0                    # 산이 날아가는 빠르기
const SPLASH := 30.0                  # 산이 튀는 폭
const POOL_SECS := 6.5
const LEAP := 620.0
const SCREAM := 700.0
const WIND := {"spitter": 0.5, "screamer": 0.45, "hunter": 0.42, "subject": 0.55}      # 하기 전에 몸을 움츠리는 시간

var world: WorldMap
var player: Player
var globs: Array[Dictionary] = []     # 날아가는 산 {"a", "b", "t", "secs"}
var pools: Array[Dictionary] = []     # 웅덩이 {"at", "r", "t", "seed"}
var clouds: Array[Dictionary] = []    # 가스 {"at", "r", "t", "secs"}
var beams: Array[Dictionary] = []     # 총의 빛줄기 {"pts"(지도 자리), "t", "secs", "kind", "lift"}
var _bite := 0.0
var _floor := 0


func _ready() -> void:
	add_to_group("strain")


# ---------------------------------------------------------------- 좀비가 하는 일 (zombie.gd가 불러요)

## 여기서 다 했으면 true. sees = 지금 나를 보고 있는지
static func act(z: Zombie, delta: float, dist: float, sees: bool) -> bool:
	z.knack -= delta
	if z.leap_t > 0.0:
		_leap(z, delta)
		return true
	if z.wind >= 0.0:
		z.wind += delta
		z._face(z.player.position - z.position)
		if z.wind >= float(WIND[z.kind]):
			z.wind = -1.0
			_do(z)
		return true
	if not sees or z.knack > 0.0 or z.attack_t >= 0.0 or z.level != z.player.level:
		return false
	match z.kind:
		"spitter":
			if dist > NEAR and dist < FAR:
				return _ready_up(z, z._rng.randf_range(3.2, 4.8), "gurgle", 1.15)
		"screamer":
			return _ready_up(z, z._rng.randf_range(13.0, 18.0), "", 1.0)
		"hunter":
			if dist > 90.0 and dist < 250.0:
				return _ready_up(z, z._rng.randf_range(3.4, 5.0), "pounce", 1.0)
		"subject":
			if dist < 300.0 and z.rush_t <= 0.0 and z.roar_t < 0.0:
				return _ready_up(z, z._rng.randf_range(5.0, 7.5), "gurgle", 0.6)
	return false


static func _ready_up(z: Zombie, rest: float, sound: String, pitch: float) -> bool:
	z.knack = rest
	z.wind = 0.0
	z._face(z.player.position - z.position)
	if sound != "":
		Sfx.play(sound, z.position, 0.0, pitch)
	return true


static func _do(z: Zombie) -> void:
	var tree := z.get_tree()
	var to := z.player.position
	match z.kind:
		"spitter":
			Sfx.play("spit", z.position)
			tree.call_group("strain", "spit", z.position, to)
		"subject":
			Sfx.play("spit", z.position, 4.0, 0.7)
			tree.call_group("fx_shake", "shake", 3.0)
			tree.call_group("strain", "spit", z.position, to)
			for i in 6:
				tree.call_group("strain", "spit", z.position, z.position + Vector2.from_angle((to - z.position).angle() + (i + 1) * TAU / 7.0) * z._rng.randf_range(80.0, 190.0))
		"screamer":
			scream(z)
		"hunter":
			var way := to - z.position
			z.leap_t = way.length() / LEAP + 0.07
			z.leap_all = z.leap_t
			z.leap_way = way.normalized()


static func scream(z: Zombie) -> void:
	Sfx.play("screech", z.position, 3.0, 1.0 if z.kind == "screamer" else 0.6)
	z.world.make_noise(z.position, SCREAM)
	z.get_tree().call_group("fx_shake", "shake", 5.0)
	if z.position.distance_to(z.player.position) < 300.0:
		z.player.kick = Player.KICK_MAX       # 귀를 찢는 소리에 손이 떨려요
		z.player.aim_time = 0.0


## 몸을 날려요. 방향을 못 바꿔서 옆으로 비키면 지나쳐요
static func _leap(z: Zombie, delta: float) -> void:
	z.leap_t -= delta
	z.moving = true
	z._face(z.leap_way)
	var p := z.player
	var next := z.position + z.leap_way * LEAP * delta
	if p.level == z.level and p.position.distance_to(next) < 27.0 and absf(p.lift - z.lift) < 0.3:
		z.leap_t = 0.0
		z._cooldown = 1.0
		p.hurt(z._stats["damage"] * 1.1, "", false, "zombie")
		if not p.sealed():
			p.knock(z.position, 0.8)
		Sfx.play("bite", z.position)
		return
	if z.world.can_stand(next, Zombie.RADIUS, z.level) and z.world.reach_clear(z.position, next, z.level):
		z.position = next
	else:
		z.leap_t = 0.0
	if z.leap_t <= 0.0:
		z.stun = 0.65                         # 허공을 덮치고 잠깐 휘청거려요
		Sfx.play("land", z.position, -4.0)


## 몸을 날리는 동안 떠 있는 높이 (층의 몫)
static func hop(z: Zombie) -> float:
	return 0.34 * sin(PI * clampf(z.leap_t / z.leap_all, 0.0, 1.0)) if z.leap_t > 0.0 else 0.0


## 물고 나서 남는 것
static func after_bite(z: Zombie) -> void:
	if z.kind == "doctor" and not z.player.sealed() and z._rng.randf() < 0.6:
		var was := z.player.tired
		z.player.tired = minf(100.0, z.player.tired + 6.0)
		if was < 60.0 and z.player.tired >= 60.0 or z._rng.randf() < 0.15:
			z.player.message.emit("목덜미가 따끔하다. 눈꺼풀이 무겁다")


## 체력이 다했을 때. 아직 안 끝났으면 true
static func not_yet(z: Zombie) -> bool:
	if z.kind != "patient" or z.twice:
		return false
	z.twice = true
	z.health = z.max_health * 0.7
	z.rise = z._rng.randf_range(2.2, 4.6)
	z.attack_t = -1.0
	Sfx.play("zdie", z.position, -3.0, z.throat())
	return true


static func down(z: Zombie) -> void:
	match z.kind:
		"suit":
			Sfx.play("sizzle", z.position, 0.0, 0.8)
			z.get_tree().call_group("strain", "leak", z.position)
		"spitter":
			z.get_tree().call_group("strain", "puddle", z.position, 30.0)
		"subject":
			Sfx.play("stomp", z.position, 6.0, 0.7)
			z.get_tree().call_group("fx_shake", "shake", 10.0)
			z.get_tree().call_group("strain", "puddle", z.position, 58.0)


## 다쳤을 때: 거대한 실험체는 반쯤 다치면 비명을 질러요
static func on_hurt(z: Zombie) -> void:
	z.shown = 1.6
	if z.kind == "subject" and not z.twice and z.health < z.max_health * 0.5:
		z.twice = true
		scream(z)


## 얼마나 또렷이 보이는지. 살이 비치는 놈만 옅어요
static func fade(z: Zombie) -> float:
	if z.kind != "glass" or z.rise > 0.0 or z.floored > 0.0:
		return 1.0
	if z.attack_t >= 0.0 or z.shown > 0.0:
		return 0.9
	return lerpf(0.62, 0.13, clampf((z.position.distance_to(z.player.position) - 50.0) / 130.0, 0.0, 1.0))


## 얼어붙은 놈의 색
static func ice(z: Zombie, tint: PackedColorArray) -> PackedColorArray:
	if z.chill <= 0.02:
		return tint
	var out := tint.duplicate()
	for i in out.size():
		out[i] = out[i].lerp(Color("bfe6f8"), minf(0.75, z.chill * 0.75))
	return out


# ---------------------------------------------------------------- 날아가고 고이는 것

func spit(from: Vector2, to: Vector2) -> void:
	var way := to - from
	# 벽에 막히면 거기까지만 날아가요
	var end := to
	if player.level == 0 and not world.sight_clear(from, to):
		for i in range(9, 0, -1):
			end = from + way * i / 10.0
			if world.sight_clear(from, end):
				break
	globs.append({"a": from, "b": end, "t": 0.0, "secs": maxf(0.22, from.distance_to(end) / FLY)})


func puddle(at: Vector2, r: float) -> void:
	pools.append({"at": at, "r": r, "t": 0.0, "seed": randi() & 255})
	Sfx.play("sizzle", at, -3.0)
	if pools.size() > 40:
		pools.pop_front()


func leak(at: Vector2) -> void:
	clouds.append({"at": at, "r": 74.0, "t": 0.0, "secs": 9.0})


func beam(pts: PackedVector2Array, kind: String, lift: float, secs := 0.16) -> void:
	beams.append({"pts": pts, "t": 0.0, "secs": secs, "kind": kind, "lift": lift, "seed": randi() & 255})


func _process(delta: float) -> void:
	if world.floors.now != _floor:
		_floor = world.floors.now
		globs.clear()
		pools.clear()
		clouds.clear()
	for b in beams:
		b["t"] += delta
	beams = beams.filter(func(b: Dictionary) -> bool: return b["t"] < b["secs"])
	if globs.is_empty() and pools.is_empty() and clouds.is_empty():
		return
	for g in globs:
		g["t"] += delta
		if g["t"] >= g["secs"]:
			_land(g["b"])
	globs = globs.filter(func(g: Dictionary) -> bool: return g["t"] < g["secs"])
	for p in pools:
		p["t"] += delta
	pools = pools.filter(func(p: Dictionary) -> bool: return p["t"] < POOL_SECS)
	for c in clouds:
		c["t"] += delta
	clouds = clouds.filter(func(c: Dictionary) -> bool: return c["t"] < c["secs"])
	_bite -= delta
	if _bite > 0.0 or player.dead or player.away or player.level != 0 or player.vehicle != null or player.sealed():
		return
	_bite = 0.5
	for p in pools:
		if p["at"].distance_to(player.position) < p["r"] and player.lift < 0.2:
			player.hurt(3.5, ["l_foot", "r_foot"][randi() % 2], false, "acid")
			break
	for c in clouds:
		if c["at"].distance_to(player.position) < c["r"]:
			_gas()
			break


func _gas() -> void:
	if player.worn.get("mask", "") == "gasmask" and player.vit.filter > 0.0:
		player.vit.filter = maxf(0.0, player.vit.filter - 0.5)
		return
	player.vit.choke(3.0)
	if randf() < 0.4:
		Sfx.play("cough", player.position, -4.0)
		world.make_noise(player.position, 170.0)


func _land(at: Vector2) -> void:
	puddle(at, SPLASH)
	get_tree().call_group("fx_view", "burst", at, 0.0, Color("b4d23c"), 10)
	if player.level == 0 and player.vehicle == null and not player.dead and at.distance_to(player.position) < SPLASH:
		player.hurt(13.0, "", false, "acid")


# ---------------------------------------------------------------- 그림 (iso_view.gd의 under와 over)

func draw_on(v: IsoView) -> void:
	for p in pools:
		var at := v._iso(p["at"])
		if not v._view.grow(60.0).has_point(at):
			continue
		var grow := minf(1.0, p["t"] * 5.0)
		var a := clampf((POOL_SECS - p["t"]) / 2.0, 0.0, 1.0)
		var r: float = p["r"] * grow
		for i in 5:                            # 가장자리가 들쭉날쭉한 웅덩이
			var h := Region._hash(int(p["seed"]) + i, i * 7) % 100 / 100.0
			var off := Vector2.from_angle(i * 1.257 + h) * r * 0.42
			v._m.poly(v._ellipse(at + Vector2(off.x, off.y * 0.5), r * (0.5 + 0.2 * h), r * (0.25 + 0.1 * h)), Color(0.42, 0.5, 0.08, 0.42 * a))
		v._m.poly(v._ellipse(at, r * 0.62, r * 0.31), Color(0.72, 0.86, 0.2, 0.5 * a))
		for i in 4:
			var k := fposmod(p["t"] * 1.3 + i * 0.27, 1.0)
			var off := Vector2.from_angle(i * 2.4 + p["seed"]) * r * 0.45
			v._m.circle(at + Vector2(off.x, off.y * 0.5 - k * 5.0), 1.2 + 1.6 * k, Color(0.92, 1.0, 0.6, 0.6 * (1.0 - k) * a))


func draw_over(v: IsoView) -> void:
	for g in globs:
		var k: float = g["t"] / g["secs"]
		for i in 5:                            # 뒤로 늘어지는 침
			var t := maxf(0.0, k - i * 0.035)
			var at := v._iso(g["a"].lerp(g["b"], t)) - Vector2(0, lerpf(38.0, 4.0, t) + sin(t * PI) * 34.0)
			v.draw_circle(at, 5.6 - i * 0.9, Color(0.66, 0.8, 0.18, 0.95 - i * 0.17))
		var head := v._iso(g["a"].lerp(g["b"], k)) - Vector2(1.5, lerpf(38.0, 4.0, k) + sin(k * PI) * 34.0 + 1.5)
		v.draw_circle(head, 2.0, Color(0.95, 1.0, 0.7, 0.9))
	for c in clouds:
		var at := v._iso(c["at"])
		if not v._view.grow(120.0).has_point(at):
			continue
		var a := minf(1.0, c["t"] * 1.5) * clampf((c["secs"] - c["t"]) / 2.5, 0.0, 1.0)
		for i in 9:
			var way := i * 2.399 + v._time * 0.16 * (1.0 if i % 2 == 0 else -1.0)
			var r: float = c["r"] * (0.25 + 0.6 * sqrt(i / 9.0)) * minf(1.0, 0.35 + c["t"] * 0.6)
			v._puff(at + Vector2(cos(way) * r, sin(way) * r * 0.5 - 14.0 - (i % 3) * 7.0), 34.0 + (i % 4) * 6.0, Color(0.74, 0.76, 0.34, 0.26 * a))
	for b in beams:
		Proto.draw_beam(v, b)
