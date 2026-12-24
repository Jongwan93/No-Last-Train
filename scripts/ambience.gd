class_name Ambience
extends Node
## 배경 소리: 바람, 빗소리, 밤벌레, 새, 멀리서 들리는 좀비들의 신음.
## 수치를 안 보여 주는 대신 귀로 알게 해요. 벌레와 새는 좀비가 가까이 있거나 내가 시끄럽게 굴면 뚝 그치고,
## 먼 신음은 둘레에 좀비가 많을수록 짙어져요. 소리가 나는 쪽은 좌우로 들려요.
## 파형은 게임을 켤 때 뒤에서 한 번만 만들어 두고 계속 써요.

const LOOPS: Array[String] = ["wind", "rain", "roof", "bugs", "crowd"]
## 가장 클 때의 크기 (dB)
const LOUD := {"wind": -13.0, "rain": -9.0, "roof": -9.0, "bugs": -20.0, "crowd": -17.0}
const HUSH_RANGE := 430.0         # 좀비가 이 안에 있으면 벌레와 새가 울음을 그쳐요
const CROWD_NEAR := 500.0         # 이보다 가까운 좀비는 제 목소리로 들려요
const CROWD_FAR := 2300.0
const SEASON_BUGS: Array[float] = [0.5, 1.0, 0.7, 0.0]
const SEASON_BIRDS: Array[float] = [1.0, 0.8, 0.45, 0.2]

static var _made := {}            # 이름 → 만든 소리 (장면을 다시 불러와도 그대로 써요)

var world: WorldMap
var player: Player
var sfx: Sfx
var level := {}                   # 이름 → 지금 크기 (0~1)

var _loops := {}
var _job := -1
var _look := 0.0
var _calm := 1.0                  # 벌레와 새가 마음 놓은 정도
var _crowd := 0.0                 # 멀리 있는 좀비가 많은 정도
var _voices: Array[Vector2] = []  # 그 가운데 몇 마리의 자리
var _next_moan := 8.0
var _next_bird := 5.0


func _ready() -> void:
	world.noise.connect(_on_noise)
	for id in LOOPS:
		level[id] = 0.0
	if _made.is_empty():
		_job = WorkerThreadPool.add_task(_bake)
	else:
		_begin()


func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)


func _begin() -> void:
	for id in LOOPS:
		var p := AudioStreamPlayer.new()
		p.stream = _made[id]
		add_child(p)
		_loops[id] = p
	for id: String in ["thunder", "far", "bird0", "bird1"]:
		sfx.add(id, _made[id])


## 내가 낸 큰 소리에 벌레와 새가 놀라요.
func _on_noise(pos: Vector2, radius: float) -> void:
	if radius >= 100.0 and pos.distance_to(player.position) < radius:
		_calm = 0.0


func _process(delta: float) -> void:
	if _job >= 0:
		if not WorkerThreadPool.is_task_completed(_job):
			return
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		_begin()
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_listen()
	_calm = minf(1.0, _calm + delta / 14.0)
	var want := mix(indoors(), player.in_safe_zone)
	for id in LOOPS:
		# 문을 여닫을 때는 금방, 날씨가 바뀔 때는 어차피 천천히 바뀌어요.
		level[id] = move_toward(level[id], want[id], delta * (3.0 if id == "bugs" and want[id] < level[id] else 0.9))
		var p: AudioStreamPlayer = _loops[id]
		if Sfx.muted or level[id] < 0.004:
			p.stop()
			continue
		p.volume_db = LOUD[id] + linear_to_db(level[id])
		if not p.playing:
			p.play(randf() * p.stream.get_length())
	_moans(delta)
	_birds(delta)


## 지붕 아래에 있는지
func indoors() -> bool:
	return player.vehicle == null and player.level == 0 and world.is_indoor(world.cell_of(player.position))


## 소리마다 지금 있어야 할 크기. shut = 문이 다 닫혀 있는지
func mix(inside: bool, shut: bool) -> Dictionary:
	var out := {}
	var open := 1.0 if not inside else (0.16 if shut else 0.4)      # 바깥 소리가 들어오는 정도
	var high := 1.5 if player.level > 0 else 1.0                     # 옥상은 바람이 세요
	var drive := 0.5 if player.vehicle != null else 1.0
	var rain := 0.0 if world.snowing() else sqrt(world.rain)
	out["wind"] = clampf(world.wind * high, 0.0, 1.0) * lerpf(open, 1.0, 0.15) * drive
	out["rain"] = rain * open * drive
	out["roof"] = rain * (0.9 if inside or (player.vehicle != null and player.sheltered()) else 0.0)
	out["bugs"] = world.darkness * SEASON_BUGS[world.season] * maxf(0.0, 1.0 - world.rain * 3.0) * smoothstep(0.35, 1.0, _calm) * lerpf(open, 1.0, 0.1) * drive
	out["crowd"] = _crowd * lerpf(open, 1.0, 0.25) * (1.0 - 0.6 * rain) * drive
	return out


## 둘레의 좀비를 살펴요.
func _listen() -> void:
	var sum := 0.0
	_voices.clear()
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if d < HUSH_RANGE and not (z.state == Zombie.State.WANDER and indoors()):
			_calm = 0.0
		if d < CROWD_NEAR or d > CROWD_FAR:
			continue
		var w := (1.0 if z.state == Zombie.State.WANDER else 2.4) * (1.0 - d / CROWD_FAR)
		sum += w
		if _voices.size() < 12 or randf() < 0.2:
			_voices.append(z.position)
	_crowd = clampf(sum / 16.0, 0.0, 1.0)


## 가끔 그중 하나의 신음이 또렷이 들려요. 많을수록 자주 들려요.
func _moans(delta: float) -> void:
	_next_moan -= delta
	if _next_moan > 0.0:
		return
	_next_moan = lerpf(26.0, 4.5, _crowd) * randf_range(0.6, 1.5)
	if _voices.is_empty():
		return
	var at: Vector2 = _voices[randi() % _voices.size()]
	var far := clampf(at.distance_to(player.position) / CROWD_FAR, 0.0, 1.0)
	var out := mix(indoors(), player.in_safe_zone)
	Sfx.play_toward("far", at, -7.0 - 13.0 * far - (7.0 if indoors() else 0.0) - 6.0 * out["rain"], randf_range(0.85, 1.1))


## 낮에는 새가 울어요. 비가 오거나 좀비가 가까우면 안 울어요.
func _birds(delta: float) -> void:
	_next_bird -= delta
	if _next_bird > 0.0:
		return
	_next_bird = randf_range(4.0, 17.0) / SEASON_BIRDS[world.season]
	if world.darkness > 0.3 or world.rain > 0.05 or _calm < 0.8 or (player.vehicle != null and player.flying):
		return
	var at := player.position + Vector2.from_angle(randf() * TAU) * 400.0
	Sfx.play_toward("bird%d" % (randi() % 2), at, randf_range(-25.0, -17.0) - (9.0 if indoors() else 0.0))


# ---------------------------------------------------------------- 파형 만들기 (뒤에서 돌아가요)

func _bake() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var out := {}
	# 바람: 아주 낮게 거른 잡음이 부풀었다 가라앉아요.
	out["wind"] = _loop(5000, 9.0, func(_i: int, t: float, s: Array) -> float:
		s[0] += (rng.randf_range(-1.0, 1.0) - s[0]) * (0.05 + 0.03 * sin(t * 1.9))
		s[1] += (s[0] - s[1]) * 0.2
		return s[1] * 5.0 * (0.72 + 0.28 * sin(t * 0.7) * sin(t * 1.7 + 1.0)))
	# 비: 고른 잡음 위로 가까운 빗방울이 톡톡 튀어요.
	out["rain"] = _loop(22050, 2.6, func(_i: int, _t: float, s: Array) -> float:
		s[0] += (rng.randf_range(-1.0, 1.0) - s[0]) * 0.55
		s[1] += (s[0] - s[1]) * 0.06
		if rng.randf() < 0.004:
			s[2] = rng.randf_range(0.2, 0.75)
		s[2] *= 0.94
		return (s[0] - s[1]) * 0.42 + rng.randf_range(-1.0, 1.0) * s[2] * 0.5)
	# 지붕을 두드리는 비: 안에서 들으면 둔하고 낮아요.
	out["roof"] = _loop(9000, 3.4, func(_i: int, _t: float, s: Array) -> float:
		s[0] += (rng.randf_range(-1.0, 1.0) - s[0]) * 0.22
		if rng.randf() < 0.006:
			s[2] = rng.randf_range(0.3, 1.0)
		s[2] *= 0.965
		s[1] += (rng.randf_range(-1.0, 1.0) * s[2] - s[1]) * 0.3
		return s[0] * 0.55 + s[1] * 0.9)
	# 밤벌레: 높은 음이 잘게 떨리며 이어졌다 쉬어요. 두 마리가 어긋나게 울어요.
	out["bugs"] = _loop(22050, 2.4, func(_i: int, t: float, _s: Array) -> float:
		var a := sin(TAU * 4150.0 * t) * maxf(0.0, sin(TAU * 27.5 * t)) * smoothstep(0.0, 0.1, sin(TAU * t / 0.8))
		var b := sin(TAU * 3580.0 * t) * maxf(0.0, sin(TAU * 20.0 * t)) * smoothstep(0.2, 0.4, sin(TAU * t / 1.2 + 2.0))
		return a * 0.5 + b * 0.35)
	# 멀리 있는 무리: 여러 목소리가 뭉개져서 웅웅거려요.
	var tones: Array[Array] = []
	for k in 7:
		tones.append([rng.randf_range(62.0, 128.0), rng.randf_range(0.25, 0.9), rng.randf() * TAU])
	out["crowd"] = _loop(4500, 9.0, func(_i: int, t: float, s: Array) -> float:
		var y := 0.0
		for v: Array in tones:
			var up := maxf(0.0, sin(t * v[1] * 2.0 + v[2]))
			y += (fposmod(t * v[0] * (1.0 + 0.04 * sin(t * v[1] * 3.0)), 1.0) * 2.0 - 1.0) * up * up
		s[0] += (y + rng.randf_range(-1.0, 1.0) * 0.6 - s[0]) * 0.16
		return s[0] * 0.55)
	out["thunder"] = _once(7000, 4.2, func(t: float, s: Array) -> float:
		s[0] += (rng.randf_range(-1.0, 1.0) - s[0]) * (0.32 * exp(-t * 2.4) + 0.045)
		var roll := exp(-t * 1.1) * (1.0 + 0.7 * sin(t * 9.0) * sin(t * 3.7))
		return s[0] * roll * 5.0 * minf(1.0, t * 30.0))
	out["far"] = _once(6000, 1.9, func(t: float, s: Array) -> float:
		var k := t / 1.9
		s[1] += (74.0 + 26.0 * sin(PI * k)) * (1.0 + 0.02 * sin(t * 31.0)) / 6000.0
		s[0] += (fposmod(s[1], 1.0) * 2.0 - 1.0 + rng.randf_range(-0.7, 0.7) - s[0]) * 0.14
		return s[0] * sin(PI * k) * 1.5)
	out["bird0"] = _once(22050, 0.5, func(t: float, _s: Array) -> float:
		var u := fposmod(t, 0.17) / 0.17
		return sin(TAU * (3300.0 * t + 14.0 * sin(TAU * 6.0 * t))) * pow(maxf(0.0, sin(PI * u)), 2.0) * 0.5)
	out["bird1"] = _once(22050, 0.7, func(t: float, _s: Array) -> float:
		var u := fposmod(t, 0.35) / 0.35
		return sin(TAU * (2500.0 * t - 420.0 * t * t)) * pow(maxf(0.0, sin(PI * minf(1.0, u * 1.6))), 1.5) * 0.45)
	_made = out


## 이어 붙여도 티가 안 나게, 끝을 처음과 겹쳐 섞어요.
static func _loop(rate: int, secs: float, wave: Callable) -> AudioStreamWAV:
	var n := int(rate * secs)
	var over := n / 8
	var raw := PackedFloat32Array()
	raw.resize(n + over)
	var state := [0.0, 0.0, 0.0]
	for i in n + over:
		raw[i] = wave.call(i, float(i) / rate, state)
	for i in over:
		var k := float(i) / over
		raw[i] = raw[i] * sqrt(k) + raw[n + i] * sqrt(1.0 - k)
	raw.resize(n)
	return Sfx.pack(raw, 0.8, rate, true)


static func _once(rate: int, secs: float, wave: Callable) -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	raw.resize(int(rate * secs))
	var state := [0.0, 0.0, 0.0]
	for i in raw.size():
		raw[i] = wave.call(float(i) / rate, state) * minf(1.0, float(raw.size() - i) / (rate * 0.05))
	return Sfx.pack(raw, 0.8, rate, false)
