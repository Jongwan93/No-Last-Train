class_name Ambience
extends Node
## 배경 소리: 바람, 빗소리, 밤벌레, 새, 멀리서 들리는 좀비들의 신음.
## 수치를 안 보여 주는 대신 귀로 알게 해요. 벌레와 새는 좀비가 가까이 있거나 내가 시끄럽게 굴면 뚝 그치고,
## 먼 신음은 둘레에 좀비가 많을수록 짙어져요. 파리가 끓으면 근처에 시체가 있는 거예요. 소리가 나는 쪽은 좌우로 들려요.
## 높은 건물 사이와 옥상에서는 바람이 울고, 빈집에서는 삐걱거려요. 다치거나 쫓기면 내 심장 소리가 들려요.

const LOOPS: Array[String] = ["wind", "howl", "rain", "roof", "bugs", "crowd", "flies", "room", "heart", "organ"]
## 가장 클 때의 크기 (dB)
const LOUD := {"wind": -12.0, "howl": -13.0, "rain": -9.0, "roof": -7.0, "bugs": -21.0, "crowd": -13.0, "flies": -15.0, "room": -15.0, "heart": -5.0, "organ": -8.0}
const HUSH_RANGE := 430.0         # 좀비가 이 안에 있으면 벌레와 새가 울음을 그쳐요
const CROWD_NEAR := 500.0         # 이보다 가까운 좀비는 제 목소리로 들려요
const CROWD_FAR := 2300.0
const SEASON_BUGS: Array[float] = [0.5, 1.0, 0.7, 0.0]
const SEASON_BIRDS: Array[float] = [1.0, 0.8, 0.45, 0.2]

var world: WorldMap
var player: Player
var sfx: Sfx
var level := {}                   # 이름 → 지금 크기 (0~1)

var _loops := {}
var _look := 0.0
var _calm := 1.0                  # 벌레와 새가 마음 놓은 정도
var _crowd := 0.0                 # 멀리 있는 좀비가 많은 정도
var _voices: Array[Vector2] = []  # 그 가운데 몇 마리의 자리
var _next_moan := 8.0
var _tall := 0.0                  # 높은 건물이 많은 정도 (바람이 우는 정도)
var _fear := 0.0
var _next_bird := 5.0
var _next_eerie := 40.0
var _next_creak := 9.0
var _breath := 0.0
var _flies := 0.0                 # 가까운 시체에 끓는 파리
var corpses: Corpses = null
var funfair: Funfair = null
var midway: Midway = null


func _ready() -> void:
	world.noise.connect(_on_noise)
	for id in LOOPS:
		level[id] = 0.0
		var p := AudioStreamPlayer.new()
		p.stream = Sfx.file(id, true)
		add_child(p)
		_loops[id] = p
	for id: String in ["bird0", "bird1"]:
		sfx.add(id, _chirp(id == "bird0"))


## 내가 낸 큰 소리에 벌레와 새가 놀라요.
func _on_noise(pos: Vector2, radius: float) -> void:
	if radius >= 100.0 and pos.distance_to(player.position) < radius:
		_calm = 0.0


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_listen()
	_calm = minf(1.0, _calm + delta / 14.0)
	var want := mix(indoors(), player.in_safe_zone)
	for id in LOOPS:
		# 문을 여닫을 때는 금방, 날씨가 바뀔 때는 어차피 천천히 바뀌어요.
		level[id] = move_toward(level[id], want[id], delta * (3.0 if id == "bugs" and want[id] < level[id] else 0.9))
		if id == "heart":
			_loops[id].pitch_scale = 1.0 + 0.55 * level[id]
		elif id == "organ" and funfair != null:
			_loops[id].pitch_scale = _organ().y      # 전기가 끊기면 늘어져요
		var p: AudioStreamPlayer = _loops[id]
		if Sfx.muted or level[id] < 0.004 or p.stream == null:
			p.stop()
			continue
		p.volume_db = LOUD[id] + linear_to_db(level[id])
		if not p.playing:
			p.play(randf() * p.stream.get_length())
	_moans(delta)
	_birds(delta)
	_eerie(delta)
	_body(delta)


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
	out["howl"] = clampf(world.wind * 1.3 - 0.15, 0.0, 1.0) * _tall * lerpf(open, 1.0, 0.3) * drive
	out["flies"] = _flies * (1.0 - rain) * drive
	out["room"] = (0.45 if shut else 1.0) * (0.55 + 0.45 * world.darkness) if inside else 0.0
	if world.deep:
		out["bugs"] = 0.0
		out["howl"] = 0.1
	out["heart"] = clampf(maxf((38.0 - player.health) / 30.0, _fear), 0.0, 1.0) if not player.dead and not player.asleep else 0.0
	out["organ"] = _organ().x * lerpf(open, 1.0, 0.2) * drive if funfair != null and not world.deep else 0.0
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
	var here := world.cell_of(player.position)
	_tall = maxf(1.0 if player.level > 1 else 0.0, {Region.DOWN: 1.0, Region.COM: 0.7, Region.IND: 0.6}.get(world.plan.kind_at(world.sector_key(here)) if world.plan != null else -1, 0.25))
	# 코앞에서 쫓아오면 심장이 뛰어요
	var fear := 0.0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.state == Zombie.State.CHASE and z.level == player.level:
			fear += maxf(0.0, 1.0 - z.position.distance_to(player.position) / 260.0) * 0.5
	_fear = clampf(fear, 0.0, 0.8)
	_swarm(here)


## 썩은 것 곁에는 파리가 끓어요. 추운 겨울에는 없고, 밤에는 뜸해요
func _swarm(here: Vector2i) -> void:
	var best := 330.0
	if corpses != null:
		for c: Dictionary in corpses.list:
			if c["floor"] == 0 and world.now - c["at"] > 1800.0:
				best = minf(best, c["pos"].distance_to(player.position))
	if world.floors.now == 0:
		for y in range(-6, 7):
			for x in range(-6, 7):
				var at := here + Vector2i(x, y)
				if not Aftermath.dead_in(world.thing_at(at)).is_empty():
					best = minf(best, world.center_of(at).distance_to(player.position))
	_flies = pow(1.0 - best / 330.0, 1.4) * [0.8, 1.0, 0.7, 0.0][world.season] * (1.0 - 0.6 * world.darkness)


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
	if world.darkness > 0.3 or world.rain > 0.05 or _calm < 0.8 or world.ash_near(world.cell_of(player.position)) > 0.2 or (player.vehicle != null and player.flying):
		return
	var at := player.position + Vector2.from_angle(randf() * TAU) * 400.0
	Sfx.play_toward("bird%d" % (randi() % 2), at, randf_range(-25.0, -17.0) - (9.0 if indoors() else 0.0))


## 아무도 없는 줄 알았는데: 멀리서 들리는 비명, 총소리, 개, 꺼져 가는 경보. 빈집은 삐걱거려요
func _eerie(delta: float) -> void:
	var inside := indoors()
	_next_creak -= delta
	if _next_creak <= 0.0:
		_next_creak = randf_range(9.0, 34.0)
		if inside and world.rush < 1.5:
			Sfx.play_toward("creak", player.position + Vector2.from_angle(randf() * TAU) * 300.0, randf_range(-24.0, -15.0) - (6.0 if player.in_safe_zone else 0.0), randf_range(0.7, 1.05))
	_next_eerie -= delta
	if _next_eerie > 0.0:
		return
	_next_eerie = randf_range(45.0, 150.0) * lerpf(1.5, 0.8, world.darkness)
	if world.rush > 1.5 or player.dead or (player.vehicle != null and absf(player.vehicle.speed) > 60.0):
		return
	var town := _tall > 0.3
	var pick := ["far_dog", "far_metal", "far_door"] if town else ["far_dog", "far_dog", "far"]
	if world.darkness > 0.5:
		pick.append_array(["far_scream", "far_scream", "far"])
	else:
		pick.append_array(["far_shots", "far_metal"])
	if town:
		pick.append_array(["far_shots", "far_siren"])
	Sfx.play_toward(pick[randi() % pick.size()], player.position + Vector2.from_angle(randf() * TAU) * 520.0,
		randf_range(-17.0, -10.0) - (8.0 if inside else 0.0) - 5.0 * world.rain, randf_range(0.92, 1.06))


## 숨이 차면 숨소리가 들려요
func _body(delta: float) -> void:
	_breath -= delta
	if _breath > 0.0 or player.dead or player.asleep or player.vehicle != null:
		return
	var tired := 1.0 - player.stamina / player.max_stamina()
	if player.exhausted:
		tired = 1.0
	if tired < 0.6:
		return
	_breath = lerpf(1.7, 1.0, (tired - 0.6) / 0.4)
	Sfx.play("pant", null, lerpf(-19.0, -8.0, (tired - 0.6) / 0.4))


# ---------------------------------------------------------------- 파형 만들기

func _chirp(high: bool) -> AudioStreamWAV:
	if high:
		return _once(22050, 0.5, func(t: float, _s: Array) -> float:
			var u := fposmod(t, 0.17) / 0.17
			return sin(TAU * (3300.0 * t + 14.0 * sin(TAU * 6.0 * t))) * pow(maxf(0.0, sin(PI * u)), 2.0) * 0.5)
	return _once(22050, 0.7, func(t: float, _s: Array) -> float:
		var u := fposmod(t, 0.35) / 0.35
		return sin(TAU * (2500.0 * t - 420.0 * t * t)) * pow(maxf(0.0, sin(PI * minf(1.0, u * 1.6))), 1.5) * 0.45)


static func _once(rate: int, secs: float, wave: Callable) -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	raw.resize(int(rate * secs))
	var state := [0.0, 0.0, 0.0]
	for i in raw.size():
		raw[i] = wave.call(float(i) / rate, state) * minf(1.0, float(raw.size() - i) / (rate * 0.05))
	return Sfx.pack(raw, 0.8, rate, false)


## 놀이공원과 큰 놀이동산 가운데 더 크게 들리는 쪽의 오르간 [크기, 빠르기]
func _organ() -> Vector2:
	var a := funfair.music()
	var b := midway.music() if midway != null else Vector2(0, 1)
	return a if a.x >= b.x else b
