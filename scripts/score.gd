class_name Score
extends Node
## 배경음악. 밤이나 낯선 집에서는 으스스한 음악이 밀려왔다 물러가고, 낮에는 거의 조용하다가 가끔 먼 피아노가 들려요.
## 좀비를 만나거나 쫓긴다고 음악이 나오지는 않아요. 그건 좀비 소리와 심장 소리(ambience.gd)가 알려 줘요.
## 카세트나 전축을 틀어 두면 비켜 줘요. 음악은 tools/sound/bake.py로 구워요.

const LOUD := {"dread": -9.0, "day": -13.0}   # 가장 클 때 (dB)
const RISE := {"dread": 0.12, "day": 0.2}     # 1초에 이만큼 커져요
const FALL := {"dread": 0.08, "day": 0.12}

var world: WorldMap
var player: Player
var main: Node
var level := {"dread": 0.0, "day": 0.0}
var danger := false               # 쫓기거나 가까이에 뭔가 보여요. 낮의 피아노가 물러나요
var _play: AudioStreamPlayer
var _day: AudioStreamPlayer
var _tick := 0.0
var _wave := 25.0                 # 으스스한 음악이 밀려오거나 물러가기까지
var _wave_on := false
var _morning := 90.0              # 낮의 피아노가 다시 들리기까지


static func bus() -> StringName:
	if AudioServer.get_bus_index("music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "music")
	return &"music"


func _ready() -> void:
	_play = AudioStreamPlayer.new()
	_play.stream = Sfx.file("score_dread", true)
	_play.bus = bus()
	add_child(_play)
	_day = AudioStreamPlayer.new()
	_day.stream = Sfx.file("score_day", false)
	_day.bus = bus()
	add_child(_day)
	player.died.connect(func() -> void: Sfx.play("death", null, -3.0))


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_feel()
	_turns(delta)
	var want := mix()
	for id: String in level:
		var up: bool = want[id] > level[id]
		level[id] = move_toward(level[id], want[id], delta * float((RISE if up else FALL)[id]))
	if Sfx.muted or level["dread"] < 0.005:
		_play.stop()
	else:
		_play.volume_db = LOUD["dread"] + linear_to_db(level["dread"])
		if not _play.playing:
			_play.play(randi_range(0, 3) * 16.0)
	if Sfx.muted or level["day"] < 0.005:
		_day.stop()
	else:
		_day.volume_db = LOUD["day"] + linear_to_db(level["day"])
		if not _day.playing:
			_day.play()


## 둘레에 위험이 있는지 살펴요. 안 보이는 데 숨은 놈은 세지 않아요.
func _feel() -> void:
	danger = false
	if player.dead or player.away:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if d < 900.0 and z.state == Zombie.State.CHASE or d < 370.0 and not z.lurking() and float(z.get_meta("seen", 1.0)) > 0.3:
			danger = true
			return
	for r: Raider in get_tree().get_nodes_in_group("raiders"):
		if r.position.distance_to(player.position) < 700.0 and float(r.get_meta("seen", 1.0)) > 0.3:
			danger = true
			return


## 밀려오고 물러가는 차례
func _turns(delta: float) -> void:
	_wave -= delta
	if _wave <= 0.0:
		_wave_on = not _wave_on
		_wave = randf_range(55.0, 100.0) if _wave_on else randf_range(50.0, 130.0)
	_morning -= delta
	if _morning < -62.0:          # 한 곡이 끝났어요
		_morning = randf_range(260.0, 480.0)


## 곡마다 지금 있어야 할 크기 (0~1)
func mix() -> Dictionary:
	if player.dead:
		return {"dread": 0.0, "day": 0.0}
	var dark := world.darkness
	var strange := world.is_indoor(world.cell_of(player.position)) and not player.in_safe_zone
	var dread := 0.0
	if _wave_on:
		dread = clampf(maxf(dark, 0.7 if strange else 0.0) + world.fog * 0.3, 0.0, 1.0) * (0.35 if player.in_safe_zone else 1.0)
	var day := 1.0 if _morning < 0.0 and dark < 0.35 and not danger and dread < 0.3 else 0.0
	var give := 1.0
	if world.rush > 1.5 or player.asleep:
		give = 0.25               # 자거나 시간이 빨리 갈 때
	if main != null and main.music != null and main.music.playing() and main.music.at.distance_to(player.position) < Music.EAR:
		give = 0.0                # 듣고 있는 노래가 먼저예요
	return {"dread": dread * give, "day": day * give}
