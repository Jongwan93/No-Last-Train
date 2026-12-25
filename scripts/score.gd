class_name Score
extends Node
## 배경음악. 평소에는 거의 조용해요. 밤이나 낯선 집에서는 낮은 현이 밀려왔다 물러가고, 낮에는 가끔 피아노가 들려요.
## 제대로 쫓기면 그 선율이 거세져요. 길이가 같은 세 겹(주제, 달리는 현, 북과 금관)을 함께 틀어 두고, 급할수록 겹을 얹어요.
## 가까이에 있을 뿐 나를 모르는 놈은 음악이 일러바치지 않아요. 한 번 울리고 나면 한동안 쉬어요.
## 카세트나 전축을 틀어 두면 비켜 줘요. 음악은 tools/sound/music.py로 구워요.

const LAYERS: Array[String] = ["theme", "drive", "full"]
const TRACKS: Array[String] = ["a", "b"]
const LOUD := {"fight": -11.0, "dread": -9.0, "day": -9.0}   # 가장 클 때 (dB)
const RISE := {"theme": 0.8, "drive": 0.6, "full": 0.8, "dread": 0.12, "day": 0.2}      # 1초에 이만큼 커져요
const FALL := {"theme": 0.14, "drive": 0.22, "full": 0.3, "dread": 0.08, "day": 0.2}
const START := 0.45               # 이만큼 쫓기면 음악이 시작돼요 (보통 놈 하나가 화면 가운데쯤까지 왔을 때)
const LINGER := 7.0               # 따돌린 뒤에도 이만큼은 주제가 남아요
const REST := 50.0                # 끝나면 이만큼 쉬어요. 여럿에게 쫓기면(PRESSED) 쉬지 않아요
const PRESSED := 1.2

var world: WorldMap
var player: Player
var main: Node
var level := {"theme": 0.0, "drive": 0.0, "full": 0.0, "dread": 0.0, "day": 0.0}
var hunt := 0.0                   # 쫓기는 정도
var fighting := false             # 쫓기는 음악이 울리는 중
var danger := false               # 쫓기거나 가까이에 뭔가 보여요. 낮의 피아노가 물러나요
var _play: AudioStreamPlayer
var _day: AudioStreamPlayer
var _fight: AudioStreamPlayer
var _songs: Array[AudioStreamSynchronized] = []
var _song := randi() % TRACKS.size()
var _linger := 0.0
var _rest := 0.0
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
	for t in TRACKS:
		var mixed := AudioStreamSynchronized.new()
		mixed.stream_count = LAYERS.size()
		for i in LAYERS.size():
			mixed.set_sync_stream(i, Sfx.file("score_%s%d" % [t, i + 1], true))
			mixed.set_sync_stream_volume(i, -60.0)
		_songs.append(mixed)
	_fight = AudioStreamPlayer.new()
	_fight.volume_db = LOUD["fight"]
	_fight.bus = bus()
	add_child(_fight)
	player.died.connect(func() -> void: Sfx.play("death", null, -3.0))


func _process(delta: float) -> void:
	_tick -= delta
	_linger -= delta
	_rest -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_feel()
	_turns(delta)
	var want := mix()
	for id: String in level:
		var up: bool = want[id] > level[id]
		var pace: float = (RISE if up else FALL)[id]
		if fighting and not up and id in ["dread", "day"]:
			pace = 0.7                # 두 곡이 섞이지 않게 얼른 비켜요
		level[id] = move_toward(level[id], want[id], delta * pace)
	_battle()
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


## 쫓기는 음악: 시작할 때마다 다른 곡을 처음부터 틀고, 겹의 크기를 맞춰요
func _battle() -> void:
	if Sfx.muted or level["theme"] < 0.005 and not fighting:
		if _fight.playing:
			_fight.stop()
			_rest = REST
		return
	if not _fight.playing:
		_song = (_song + 1) % _songs.size()
		_fight.stream = _songs[_song]
		_fight.play()
	for i in LAYERS.size():
		_songs[_song].set_sync_stream_volume(i, linear_to_db(maxf(0.001, level[LAYERS[i]])))


## 둘레의 위험을 살펴요. 안 보이는 데 숨은 놈은 세지 않아요.
func _feel() -> void:
	danger = false
	hunt = 0.0
	if player.dead or player.away:
		fighting = false
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if z.state == Zombie.State.CHASE and d < 900.0:
			hunt += (1.0 - d / 900.0) * (2.0 if z.heavy() else 1.0) * (1.0 if z.level == player.level else 0.4)
		elif d < 370.0 and not z.lurking() and float(z.get_meta("seen", 1.0)) > 0.3:
			danger = true
	for r: Raider in get_tree().get_nodes_in_group("raiders"):
		var d := r.position.distance_to(player.position)
		if d < 700.0 and float(r.get_meta("seen", 1.0)) > 0.3:
			hunt += (1.0 - d / 700.0) * 0.9
	danger = danger or hunt > 0.0
	if hunt > START and (fighting or _rest <= 0.0 or hunt > PRESSED):
		fighting = true
	if hunt > START * 0.5:
		_linger = LINGER
	elif _linger <= 0.0:
		fighting = false


## 밀려오고 물러가는 차례
func _turns(delta: float) -> void:
	_wave -= delta
	if _wave <= 0.0:
		_wave_on = not _wave_on
		_wave = randf_range(55.0, 100.0) if _wave_on else randf_range(50.0, 130.0)
	_morning -= delta
	if _morning < 6.0 - _day.stream.get_length():      # 한 곡이 끝나 가요
		_morning = randf_range(260.0, 480.0)


## 곡마다 지금 있어야 할 크기 (0~1)
func mix() -> Dictionary:
	if player.dead:
		return {"theme": 0.0, "drive": 0.0, "full": 0.0, "dread": 0.0, "day": 0.0}
	var dark := world.darkness
	var strange := world.is_indoor(world.cell_of(player.position)) and not player.in_safe_zone
	var dread := 0.0
	if _wave_on and not fighting:
		dread = clampf(maxf(dark, 0.7 if strange else 0.0) + world.fog * 0.3, 0.0, 1.0) * (0.35 if player.in_safe_zone else 1.0)
	var day := 1.0 if _morning < 0.0 and dark < 0.35 and not danger and dread < 0.3 else 0.0
	var give := 1.0
	if world.rush > 1.5 or player.asleep:
		give = 0.25               # 자거나 시간이 빨리 갈 때
	if main != null and main.music != null and main.music.playing() and main.music.at.distance_to(player.position) < Music.EAR:
		give = 0.0                # 듣고 있는 노래가 먼저예요
	var on := give if fighting else 0.0
	return {"theme": on, "drive": smoothstep(0.65, 1.15, hunt) * on, "full": smoothstep(1.2, 2.1, hunt) * on, "dread": dread * give, "day": day * give}
