class_name Sfx
extends Node
## 효과음. 소리 파일 없이, 게임을 켤 때 코드로 파형을 만들어서 써요.
## 어디서든 Sfx.play("이름", 위치)로 틀어요. 위치를 주면 플레이어에게서 멀수록 작게 들려요.
## 나중에 진짜 녹음 파일로 바꾸려면 _build()에서 그 이름에 파일을 넣어주면 돼요.

const RATE := 22050
const HEAR_RANGE := 760.0         # 이보다 먼 소리는 안 들려요
const PANS: Array[float] = [-0.75, -0.4, 0.0, 0.4, 0.75]   # 소리가 나는 쪽 (왼쪽 ~ 오른쪽)

static var _inst: Sfx = null
static var muted := false

var listener := Vector2.ZERO      # 듣는 위치 (main.gd가 매 프레임 플레이어 위치로 맞춰요)

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _loop: AudioStreamPlayer
var _last := {}
var _rng := RandomNumberGenerator.new()


static func play(sound: String, pos: Variant = null, db: float = 0.0, pitch: float = 1.0) -> void:
	if _inst != null and is_instance_valid(_inst) and not muted:
		_inst._play(sound, pos, db, pitch)


## 아주 먼 곳의 소리: 거리로 작아지지 않고, 나는 쪽만 좌우로 들려요 (크기는 db로 정해요).
static func play_toward(sound: String, from: Vector2, db: float, pitch: float = 1.0) -> void:
	if _inst != null and is_instance_valid(_inst) and not muted:
		_inst._start(sound, db, pitch, _inst._side(from))


## 발전기처럼 계속 나는 소리의 크기를 정해요. 거리(dist)가 멀면 꺼져요.
static func hum(dist: float) -> void:
	if _inst != null and is_instance_valid(_inst):
		_inst._hum(dist)


func _ready() -> void:
	_inst = self
	_rng.seed = 20261216
	for i in PANS.size():
		if AudioServer.get_bus_index("pan%d" % i) < 0:
			var at := AudioServer.bus_count
			AudioServer.add_bus(at)
			AudioServer.set_bus_name(at, "pan%d" % i)
			var fx := AudioEffectPanner.new()
			fx.pan = PANS[i]
			AudioServer.add_bus_effect(at, fx)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_loop = AudioStreamPlayer.new()
	add_child(_loop)
	_build()
	_loop.stream = _streams["generator"]


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


func _play(sound: String, pos: Variant, db: float, pitch: float) -> void:
	if not _streams.has(sound):
		return
	# 같은 소리가 한순간에 겹쳐 터지지 않게 해요.
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -1000)) < 45:
		return
	_last[sound] = now
	if pos != null:
		var d: float = listener.distance_to(pos)
		if d > HEAR_RANGE:
			return
		db -= d / HEAR_RANGE * 26.0
	_start(sound, db, pitch, _side(pos) if pos != null else 2)


## 이 자리가 화면에서 어느 쪽인지 (PANS의 번호)
func _side(pos: Vector2) -> int:
	var d := pos - listener
	return clampi(roundi((d.x - d.y) / 260.0) + 2, 0, PANS.size() - 1)


func _start(sound: String, db: float, pitch: float, side: int) -> void:
	if not _streams.has(sound):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.volume_db = db
	p.bus = "pan%d" % side
	p.pitch_scale = _rng.randf_range(0.92, 1.08) * pitch
	p.play()


func _hum(dist: float) -> void:
	if muted or dist > 520.0:
		if _loop.playing:
			_loop.stop()
		return
	_loop.volume_db = -8.0 - dist / 520.0 * 24.0
	if not _loop.playing:
		_loop.play()


# ---------------------------------------------------------------- 파형 만들기

## 음높이가 f0에서 f1로 변하는 소리. shape 0 = 부드러운 음, 1 = 거친 음. noise = 잡음 섞는 정도
func _tone(dur: float, f0: float, f1: float, decay: float, noise: float = 0.0, shape: int = 0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / RATE
		var s := sin(TAU * phase)
		if shape == 1:
			s = fmod(phase, 1.0) * 2.0 - 1.0
		var env := pow(1.0 - t, decay) * minf(1.0, i / (0.004 * RATE))
		out[i] = (s * (1.0 - noise) + _rng.randf_range(-1.0, 1.0) * noise) * env
	return out


## 잡음. smooth가 작을수록 둔탁하고(먹먹한 쿵), 클수록 날카로워요(쉭).
func _noise(dur: float, decay: float, smooth: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		y += (_rng.randf_range(-1.0, 1.0) - y) * smooth
		out[i] = y * pow(1.0 - t, decay) * minf(1.0, i / (0.003 * RATE))
	return out


## 가운데가 부푸는 잡음 (휘두르는 바람 소리)
func _whoosh(dur: float, smooth: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		y += (_rng.randf_range(-1.0, 1.0) - y) * smooth * (0.4 + t)
		out[i] = y * sin(PI * t) * 1.6
	return out


## 좀비 신음: 낮고 거친 음이 떨리면서 이어져요.
func _groan(dur: float, f0: float, f1: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t) + 7.0 * sin(TAU * 5.5 * t * dur)
		phase += f / RATE
		var s := fmod(phase, 1.0) * 2.0 - 1.0 + 0.5 * sin(TAU * phase * 2.5)
		s += _rng.randf_range(-0.4, 0.4)
		y += (s - y) * 0.22
		out[i] = y * sin(PI * t) * (0.75 + 0.25 * sin(TAU * 11.0 * t * dur)) * 1.3
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array, gain: float = 1.0) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var short := b if a.size() >= b.size() else a
	var g_long := 1.0 if a.size() >= b.size() else gain
	var g_short := gain if a.size() >= b.size() else 1.0
	for i in out.size():
		out[i] *= g_long
	for i in short.size():
		out[i] += short[i] * g_short
	return out


func _join(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate()
	out.append_array(b)
	return out


## 다른 곳에서 만든 소리를 이름을 붙여 넣어요 (ambience.gd).
func add(sound: String, stream: AudioStreamWAV) -> void:
	_streams[sound] = stream


func _stream(samples: PackedFloat32Array, volume: float, loop: bool = false) -> AudioStreamWAV:
	return pack(samples, volume, RATE, loop)


static func pack(samples: PackedFloat32Array, volume: float, rate: int, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, clampi(int(samples[i] * volume * 32767.0), -32768, 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


func _build() -> void:
	Sounds.build(self)
	_streams["step"] = _stream(_noise(0.06, 2.5, 0.25), 0.5)
	_streams["whoosh"] = _stream(_whoosh(0.2, 0.5), 0.3)
	_streams["climb"] = _stream(_mix(_noise(0.3, 1.0, 0.12), _tone(0.12, 180.0, 120.0, 2.0), 0.4), 0.35)
	_streams["land"] = _stream(_mix(_tone(0.16, 95.0, 45.0, 2.0), _noise(0.08, 3.0, 0.3), 0.5), 0.6)
	_streams["swing"] = _stream(_whoosh(0.13, 0.7), 0.3)
	_streams["hit"] = _stream(_mix(_tone(0.14, 150.0, 55.0, 2.5), _noise(0.07, 3.0, 0.6), 0.8), 0.58)
	_streams["shove"] = _stream(_mix(_tone(0.12, 110.0, 60.0, 2.0), _noise(0.1, 2.0, 0.15), 0.7), 0.55)
	_streams["hurt"] = _stream(_mix(_tone(0.22, 240.0, 110.0, 1.5, 0.15), _noise(0.06, 3.0, 0.5), 0.6), 0.6)
	_streams["groan"] = _stream(_groan(0.8, 82.0, 66.0), 0.4)
	_streams["alert"] = _stream(_groan(0.45, 105.0, 150.0), 0.45)
	_streams["zdie"] = _stream(_groan(0.7, 120.0, 48.0), 0.45)
	_streams["hammer"] = _stream(_join(_mix(_tone(0.07, 320.0, 240.0, 3.0), _noise(0.03, 4.0, 0.8), 0.9),
		_mix(_tone(0.09, 300.0, 220.0, 3.0), _noise(0.03, 4.0, 0.8), 0.9)), 0.5)
	_streams["door"] = _stream(_mix(_tone(0.1, 210.0, 150.0, 2.5), _noise(0.12, 2.0, 0.2), 0.6), 0.4)
	_streams["engine"] = _stream(_mix(_tone(0.3, 70.0, 64.0, 0.6, 0.05), _noise(0.3, 0.8, 0.1), 0.5), 0.3)
	_streams["rotor"] = _stream(_mix(_tone(0.22, 46.0, 40.0, 1.2, 0.02), _noise(0.2, 1.5, 0.18), 0.8), 0.4)
	_streams["bash"] = _stream(_mix(_tone(0.16, 120.0, 70.0, 2.0, 0.1), _noise(0.09, 2.5, 0.35), 0.8), 0.7)
	_streams["break"] = _stream(_mix(_noise(0.4, 1.5, 0.5), _tone(0.25, 140.0, 50.0, 1.5), 0.6), 0.75)
	_streams["pickup"] = _stream(_join(_tone(0.06, 660.0, 660.0, 1.0), _tone(0.1, 990.0, 990.0, 2.0)), 0.25)
	_streams["coin"] = _stream(_join(_tone(0.05, 1250.0, 1250.0, 1.0), _tone(0.16, 1660.0, 1660.0, 2.5)), 0.22)
	_streams["bell"] = _stream(_mix(_tone(0.5, 880.0, 880.0, 2.5), _tone(0.5, 1320.0, 1320.0, 3.5), 0.5), 0.25)
	_streams["ding"] = _stream(_join(_tone(0.35, 1318.0, 1318.0, 3.0), _tone(0.7, 1046.0, 1046.0, 3.2)), 0.3)
	_streams["liftdoor"] = _stream(_mix(_noise(0.7, 0.8, 0.06), _tone(0.7, 90.0, 74.0, 1.0), 0.5), 0.3)
	_streams["ui"] = _stream(_tone(0.04, 520.0, 520.0, 1.5), 0.2)
	_streams["levelup"] = _stream(_join(_join(_tone(0.09, 523.0, 523.0, 1.0), _tone(0.09, 659.0, 659.0, 1.0)),
		_tone(0.25, 784.0, 784.0, 2.0)), 0.28)
	_streams["night"] = _stream(_mix(_tone(1.4, 70.0, 52.0, 1.2, 0.05, 1), _groan(1.2, 60.0, 50.0), 0.6), 0.5)
	_streams["trap"] = _stream(_mix(_tone(0.08, 900.0, 300.0, 2.0), _noise(0.12, 2.0, 0.7), 0.9), 0.55)
	_streams["gunshot"] = _stream(_mix(_noise(0.22, 3.0, 0.75), _tone(0.16, 190.0, 50.0, 2.0), 0.9), 0.85)
	_streams["shotgun"] = _stream(_mix(_noise(0.4, 2.2, 0.5), _tone(0.3, 120.0, 35.0, 1.6), 1.0), 0.9)
	_streams["rifle"] = _stream(_mix(_noise(0.3, 2.6, 0.85), _tone(0.22, 240.0, 45.0, 1.8), 0.9), 0.9)
	_streams["quiet"] = _stream(_mix(_noise(0.09, 3.0, 0.4), _tone(0.05, 900.0, 300.0, 3.0), 0.5), 0.35)
	_streams["launch"] = _stream(_mix(_noise(0.7, 1.6, 0.3), _tone(0.3, 150.0, 60.0, 1.5), 0.8), 0.9)
	_streams["cannon"] = _stream(_mix(_noise(0.7, 1.4, 0.35), _tone(0.6, 95.0, 24.0, 1.2), 1.1), 1.0)
	_streams["boom"] = _stream(_mix(_noise(1.3, 1.0, 0.25), _tone(1.0, 70.0, 20.0, 1.0), 1.0), 1.0)
	_streams["reload"] = _stream(_join(_mix(_tone(0.04, 700.0, 500.0, 3.0), _noise(0.03, 4.0, 0.9), 1.0), _noise(0.05, 3.0, 0.6)), 0.4)
	_streams["empty"] = _stream(_mix(_tone(0.03, 900.0, 700.0, 3.0), _noise(0.02, 4.0, 0.9), 1.0), 0.3)
	# 발전기: 낮게 웅웅거리며 덜덜 떨리는 소리가 끊김 없이 이어져요.
	var n := RATE
	var gen := PackedFloat32Array()
	gen.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		var s := fmod(t * 55.0, 1.0) * 2.0 - 1.0 + 0.5 * sin(TAU * 110.0 * t)
		s *= 0.7 + 0.3 * sin(TAU * 12.0 * t)
		y += (s + _rng.randf_range(-0.3, 0.3) - y) * 0.3
		gen[i] = y
	_streams["generator"] = _stream(gen, 0.35, true)
