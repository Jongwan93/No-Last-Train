class_name DayCycle
extends Node
## 낮과 밤, 그리고 소음 누적.
## 낮 동안 낸 큰 소리가 "소음" 수치로 쌓이고, 밤이 되면 그 수치만큼 좀비가 몰려와요.
## 이 수치는 화면에 안 보여 줘요. 얼마나 시끄러우면 몰려오는지는 겪으면서 알게 돼요.
## (팩토리오의 오염도 같은 역할이에요. 시끄럽게 살수록 밤이 힘들어져요.)

signal night_started(day: int, raid: int)
signal day_started(day: int)
## 밤 동안 주기적으로 오는 추가 습격
signal raid_wave(count: int)
signal mains_out                  # 도시의 전기가 나갔을 때

const DAY_LEN := 3600.0           # 낮 길이(초) = 1시간
const NIGHT_LEN := 3600.0         # 밤 길이(초) = 1시간
const FADE := 90.0                # 어두워지고 밝아지는 데 걸리는 시간
const WAVE_EVERY := 420.0         # 밤에는 7분마다 좀비 무리가 또 와요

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
	delta *= world.rush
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
	world.season = season()
	world.growth = Era.growth(day)
	Era.today = day
	var mains := Era.mains(day, clock) and not Weather.cut_off((day - 1) * (DAY_LEN + NIGHT_LEN) + clock, world.seed)
	if world.mains and not mains:
		mains_out.emit()
	world.mains = mains
	world.now = (day - 1) * (DAY_LEN + NIGHT_LEN) + clock
	set_air()


## 지금 있는 자리의 어둠과 날씨. 땅속은 낮에도 캄캄하고, 비도 폭염도 닿지 않아요.
func set_air() -> void:
	if world.deep:
		var lit := world.in_lab()      # 연구소에는 아직 불이 환해요
		world.darkness = 0.1 if lit else 1.0
		world.spell = ""
		world.heat = 1.0
		world.fog = 0.0 if lit else 0.18
		world.rain = 0.0
		world.wind = 0.1
		world.flood = 0.0
		world.drift = 0.0
		world.gale = 0.0
		world.blizzard = 0.0
		return
	world.flood = Weather.flood_at(world.now, world.seed)
	world.drift = Weather.drift_at(world.now, world.seed)
	world.gale = Weather.storm_at(world.now, world.seed)
	world.blizzard = Weather.blizzard_at(world.now, world.seed)
	world.darkness = darkness
	world.spell = Weather.spell_of(day, world.seed)
	world.heat = 1.0 + (0.8 * (1.0 - 0.6 * darkness) if world.spell == "heat" else 0.0)
	world.fog = maxf(maxf(fog(), 0.85 * (1.0 - 0.5 * darkness) if world.spell == "dust" else 0.0), 0.95 * world.blizzard)
	world.rain = Weather.rain_at(world.now, world.seed)
	world.wind = Weather.wind_at(world.now, world.seed, world.rain)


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
	var d := date_of(which_day)
	var md: int = d["month"] * 100 + d["day"]
	if md >= 1110 or md < 310:
		return 3
	return 0 if md < 520 else (1 if md < 915 else 2)


static func date_of(which_day: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string(Era.start_date()) + (which_day - 1) * 86400)


## 시계에 나오는 날짜. 자정이 지나면 다음 날이에요.
func date_text() -> String:
	var d := date_of(day + (1 if _hours() >= 24.0 else 0))
	return "%d월 %d일 (%s)" % [d["month"], d["day"], ["일", "월", "화", "수", "목", "금", "토"][d["weekday"]]]


static func short_date(which_day: int) -> String:
	var d := date_of(which_day)
	return "%d월 %d일" % [d["month"], d["day"]]


## 지금 소음 수치로 밤이 되면 몰려올 좀비 수
func raid_size() -> int:
	return roundi((RAID_MIN + heat / 100.0 * (RAID_MAX - RAID_MIN)) * lerpf(0.5, 1.0, Era.crowd(day)))


## 화면에 보여줄 시각. 낮은 06시~20시, 밤은 20시~06시로 쳐요.
func clock_text() -> String:
	var hours := fmod(_hours(), 24.0)
	return "%02d:%02d" % [int(hours), int(fmod(hours, 1.0) * 60.0)]


func _hours() -> float:
	if clock >= DAY_LEN:
		return 20.0 + (clock - DAY_LEN) / NIGHT_LEN * 10.0
	return 6.0 + clock / DAY_LEN * 14.0


func to_save() -> Dictionary:
	return {"day": day, "clock": clock, "is_night": is_night, "heat": heat}


func from_save(d: Dictionary) -> void:
	day = int(d["day"])
	clock = float(d["clock"])
	is_night = bool(d["is_night"])
	_next_wave = DAY_LEN + WAVE_EVERY * (floorf(maxf(0.0, clock - DAY_LEN) / WAVE_EVERY) + 1.0)
	heat = float(d["heat"])
