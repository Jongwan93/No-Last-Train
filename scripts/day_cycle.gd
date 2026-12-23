class_name DayCycle
extends Node
## 낮과 밤, 그리고 소음 누적.
## 낮 동안 낸 큰 소리가 "소음" 수치로 쌓이고, 밤이 되면 그 수치만큼 좀비가 몰려와요.
## (팩토리오의 오염도 같은 역할이에요. 시끄럽게 살수록 밤이 힘들어져요.)

signal night_started(day: int, raid: int)
signal day_started(day: int)
## 밤 동안 주기적으로 오는 추가 습격
signal raid_wave(count: int)

const DAY_LEN := 3600.0           # 낮 길이(초) = 1시간
const NIGHT_LEN := 3600.0         # 밤 길이(초) = 1시간
const FADE := 90.0                # 어두워지고 밝아지는 데 걸리는 시간
const WAVE_EVERY := 420.0         # 밤에는 7분마다 좀비 무리가 또 와요

const SEASON_DAYS := 3            # 한 계절의 길이(일)
const SEASON_NAMES: Array[String] = ["봄", "여름", "가을", "겨울"]
const SEASON_NOTES: Array[String] = [
	"봄이 왔어요. 평온한 계절이에요",
	"여름이 왔어요. 좀비가 빨라지고 텃밭이 두 배로 열려요",
	"가을이 왔어요. 멀리 있는 빈 상자가 두 배로 잘 채워져요",
	"겨울이 왔어요. 텃밭이 자라지 않고 쉽게 지쳐요. 대신 좀비가 굼떠요",
]

const HEAT_MIN_RADIUS := 100.0    # 이보다 작은 소리(걷는 소리)는 소음으로 안 쌓여요
const HEAT_PER_RADIUS := 0.0004   # 소리 크기 → 소음 수치 (계속 달리면 7분쯤에 가득 차요)
const HEAT_DECAY := 0.02          # 조용히 있으면 초당 이만큼 줄어요 (가득 찬 게 다 빠지는 데 80분쯤)
const HEAT_KEEP_AT_DAWN := 0.3    # 아침에 남는 비율

const RAID_MIN := 2               # 아무리 조용해도 오는 수
const RAID_MAX := 16              # 소음이 가득 찼을 때 오는 수

var world: WorldMap
var day := 1
var clock := 0.0                  # 그날 아침부터 흐른 시간(초)
var is_night := false
var heat := 0.0                   # 소음 수치 0~100
var darkness := 0.0               # 0 = 한낮, 1 = 한밤

var _next_wave := 0.0


func _ready() -> void:
	world.noise.connect(_on_noise)


func _on_noise(_pos: Vector2, radius: float) -> void:
	if radius >= HEAT_MIN_RADIUS:
		heat = minf(100.0, heat + radius * HEAT_PER_RADIUS)


func _process(delta: float) -> void:
	clock += delta
	heat = maxf(0.0, heat - HEAT_DECAY * delta)

	if not is_night and clock >= DAY_LEN:
		is_night = true
		_next_wave = DAY_LEN + WAVE_EVERY
		night_started.emit(day, raid_size())
	elif is_night and clock >= DAY_LEN + NIGHT_LEN:
		is_night = false
		clock = 0.0
		day += 1
		heat *= HEAT_KEEP_AT_DAWN
		day_started.emit(day)

	# 밤이 길어서 한 번에 다 오지 않고 여러 번에 나눠 와요. 뒤의 무리는 그때의 소음 수치를 따라요.
	if is_night and clock >= _next_wave and clock < DAY_LEN + NIGHT_LEN - WAVE_EVERY * 0.5:
		_next_wave += WAVE_EVERY
		raid_wave.emit(maxi(1, raid_size() / 2))

	var total := DAY_LEN + NIGHT_LEN
	if clock < DAY_LEN - FADE:
		darkness = 0.0
	elif clock < DAY_LEN:
		darkness = (clock - (DAY_LEN - FADE)) / FADE
	elif clock < total - FADE:
		darkness = 1.0
	else:
		darkness = (total - clock) / FADE
	world.darkness = darkness
	world.season = season()
	world.fog = fog()
	world.now = (day - 1) * (DAY_LEN + NIGHT_LEN) + clock


## 0 = 봄, 1 = 여름, 2 = 가을, 3 = 겨울
func season() -> int:
	return season_of(day)


## 안개 (0 = 맑음, 1 = 자욱함). 날마다 정도가 다르고, 새벽에 가장 짙다가 낮에 걷히고 밤에 다시 껴요.
## 날짜로 정해지니까 저장할 필요가 없어요.
func fog() -> float:
	return fog_of(day) * maxf(maxf(0.2, 1.0 - clock / 1200.0), darkness * 0.6)


static func fog_of(which_day: int) -> float:
	if which_day <= 1:
		return 0.25
	var h := Region._hash(which_day * 31, 977) % 100
	var often := 50 if season_of(which_day) == 2 else 30   # 가을에는 안개가 잦아요
	return 0.6 + h * 0.4 / often if h < often else 0.15


static func season_of(which_day: int) -> int:
	return ((which_day - 1) / SEASON_DAYS) % 4


func season_name() -> String:
	return SEASON_NAMES[season()]


func season_note() -> String:
	return SEASON_NOTES[season()]


## 지금 소음 수치로 밤이 되면 몰려올 좀비 수
func raid_size() -> int:
	return RAID_MIN + roundi(heat / 100.0 * (RAID_MAX - RAID_MIN))


## 화면에 보여줄 시각. 낮은 06시~20시, 밤은 20시~06시로 쳐요.
func clock_text() -> String:
	var hours := 6.0 + clock / DAY_LEN * 14.0
	if clock >= DAY_LEN:
		hours = 20.0 + (clock - DAY_LEN) / NIGHT_LEN * 10.0
	hours = fmod(hours, 24.0)
	return "%02d:%02d" % [int(hours), int(fmod(hours, 1.0) * 60.0) / 10 * 10]


func to_save() -> Dictionary:
	return {"day": day, "clock": clock, "is_night": is_night, "heat": heat}


func from_save(d: Dictionary) -> void:
	day = int(d["day"])
	clock = float(d["clock"])
	is_night = bool(d["is_night"])
	_next_wave = DAY_LEN + WAVE_EVERY * (floorf(maxf(0.0, clock - DAY_LEN) / WAVE_EVERY) + 1.0)
	heat = float(d["heat"])
