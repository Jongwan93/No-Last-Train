class_name Score
extends Node
## 배경음악. 길이가 같은 세 겹(으스스함, 긴장, 추격)을 함께 틀어 두고, 돌아가는 형편에 따라 겹의 크기만 바꿔요.
## 늘 나오지는 않아요. 낮에는 거의 조용하고, 밤이나 낯선 집에서는 밀려왔다 물러가요. 쫓기면 북이 들어와요.
## 카세트나 전축을 틀어 두면 비켜 줘요. 음악은 tools/sound/bake.py로 구워요.

const LAYERS: Array[String] = ["dread", "tense", "chase"]
const LOUD := {"dread": -9.0, "tense": -9.0, "chase": -6.5, "day": -13.0}   # 가장 클 때 (dB)
const RISE := {"dread": 0.12, "tense": 0.45, "chase": 1.3, "day": 0.2}      # 1초에 이만큼 커져요
const FALL := {"dread": 0.08, "tense": 0.12, "chase": 0.14, "day": 0.12}
const STING_REST := 45.0          # 깜짝 소리는 이만큼 쉬었다 다시 나요

var world: WorldMap
var player: Player
var main: Node
var level := {"dread": 0.0, "tense": 0.0, "chase": 0.0, "day": 0.0}
var hunt := 0.0                   # 쫓기는 정도
var near := 0.0                   # 가까이에 있는데 아직 나를 모르는 놈들
var _play: AudioStreamPlayer
var _mix: AudioStreamSynchronized
var _day: AudioStreamPlayer
var _tick := 0.0
var _sting := 10.0
var _wave := 25.0                 # 으스스한 음악이 밀려오거나 물러가기까지
var _wave_on := false
var _morning := 90.0              # 낮의 피아노가 다시 들리기까지
var _was_hunted := 0.0            # 마지막으로 쫓긴 뒤로 지난 시간


static func bus() -> StringName:
	if AudioServer.get_bus_index("music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "music")
	return &"music"


func _ready() -> void:
	add_to_group("score")
	_mix = AudioStreamSynchronized.new()
	_mix.stream_count = LAYERS.size()
	for i in LAYERS.size():
		_mix.set_sync_stream(i, Sfx.file("score_" + LAYERS[i], true))
		_mix.set_sync_stream_volume(i, -60.0)
	_play = AudioStreamPlayer.new()
	_play.stream = _mix
	_play.bus = bus()
	add_child(_play)
	_day = AudioStreamPlayer.new()
	_day.stream = Sfx.file("score_day", false)
	_day.bus = bus()
	add_child(_day)
	player.died.connect(func() -> void: Sfx.play("death", null, -3.0))


func _process(delta: float) -> void:
	_tick -= delta
	_sting -= delta
	_was_hunted += delta
	if _tick <= 0.0:
		_tick = 0.25
		_feel()
	_turns(delta)
	var want := mix()
	for id: String in level:
		var up: bool = want[id] > level[id]
		level[id] = move_toward(level[id], want[id], delta * float((RISE if up else FALL)[id]))
	var loud := 0.0
	for i in LAYERS.size():
		var k: float = level[LAYERS[i]]
		loud = maxf(loud, k)
		_mix.set_sync_stream_volume(i, LOUD[LAYERS[i]] + linear_to_db(maxf(0.001, k)))
	if Sfx.muted or loud < 0.005:
		_play.stop()
	elif not _play.playing:
		_play.play(randi_range(0, 3) * 16.0)
	if Sfx.muted or level["day"] < 0.005:
		_day.stop()
	else:
		_day.volume_db = LOUD["day"] + linear_to_db(level["day"])
		if not _day.playing:
			_day.play()


## 둘레의 위험을 살펴요. 안 보이는 데 숨은 놈은 음악이 일러바치지 않아요.
func _feel() -> void:
	hunt = 0.0
	near = 0.0
	if player.dead or player.away:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if d > 900.0:
			continue
		var big := 2.0 if z.heavy() else 1.0
		if z.state == Zombie.State.CHASE:
			hunt += (1.0 - d / 900.0) * big * (1.0 if z.level == player.level else 0.4)
		elif d < 460.0 and not z.lurking() and float(z.get_meta("seen", 1.0)) > 0.3:
			near += (1.0 - d / 460.0) * big
	for r: Raider in get_tree().get_nodes_in_group("raiders"):
		var d := r.position.distance_to(player.position)
		if d < 700.0 and float(r.get_meta("seen", 1.0)) > 0.3:
			hunt += (1.0 - d / 700.0) * 0.9
	if hunt > 0.25:
		_was_hunted = 0.0


## 밀려오고 물러가는 차례
func _turns(delta: float) -> void:
	_wave -= delta
	if _wave <= 0.0:
		_wave_on = not _wave_on
		_wave = randf_range(55.0, 100.0) if _wave_on else randf_range(50.0, 130.0)
	_morning -= delta
	if _morning < -62.0:          # 한 곡이 끝났어요
		_morning = randf_range(260.0, 480.0)


## 겹마다 지금 있어야 할 크기 (0~1)
func mix() -> Dictionary:
	if player.dead:
		return {"dread": 0.0, "tense": 0.0, "chase": 0.0, "day": 0.0}
	var dark := world.darkness
	var strange := world.is_indoor(world.cell_of(player.position)) and not player.in_safe_zone
	var chase := smoothstep(0.35, 1.9, hunt)
	var tense := clampf(near * (0.35 + 0.4 * dark) + (0.55 if hunt > 0.12 else 0.0), 0.0, 1.0) * (1.0 - 0.6 * chase)
	var dread := 0.0
	if _wave_on or _was_hunted < 25.0:
		dread = clampf(maxf(dark, 0.7 if strange else 0.0) + world.fog * 0.3, 0.0, 1.0) * (0.35 if player.in_safe_zone else 1.0)
	var day := 1.0 if _morning < 0.0 and dark < 0.35 and hunt <= 0.0 and near < 0.2 and dread < 0.3 else 0.0
	var give := 1.0
	if world.rush > 1.5 or player.asleep:
		give = 0.25               # 자거나 시간이 빨리 갈 때
	if main != null and main.music != null and main.music.playing() and main.music.at.distance_to(player.position) < Music.EAR:
		give = 0.0                # 듣고 있는 노래가 먼저예요
	return {"dread": dread * give, "tense": tense * lerpf(give, 1.0, 0.5), "chase": chase * lerpf(give, 1.0, 0.6), "day": day * give}


## 어떤 놈이 나를 알아챘을 때 (zombie.gd). 오래 조용하다가 코앞에서 들키면 줄이 비명을 질러요
func spotted(pos: Vector2) -> bool:
	if _sting > 0.0 or player.dead or _was_hunted < 12.0 or pos.distance_to(player.position) > 330.0:
		return false
	_sting = STING_REST
	Sfx.play("sting", null, -5.0)
	return true
