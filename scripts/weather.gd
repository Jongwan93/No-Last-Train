class_name Weather
extends Node
## 날씨: 비와 눈, 바람, 천둥번개.
## 언제 얼마나 오는지는 지도 씨앗과 날짜로 정해져서 저장할 필요가 없어요. 반나절마다 한 번씩 올지 말지를 정해요.
## 비가 오면 작은 소리가 빗소리에 묻히고(world.muffle), 좀비가 덜 멀리 보고, 밖에 있으면 옷이 젖어요(player.gd).
## 천둥이 치는 몇 초 동안은 총소리도 꽤 묻혀요. 화면에는 아무 글자도 안 띄워요.

const HALF := 3600.0              # 반나절(초). 낮 하나 또는 밤 하나
const RAMP := 150.0               # 내리기 시작해서 제 굵기가 되기까지, 그치기까지
## 반나절마다 비나 눈이 올 확률 (봄, 여름, 가을, 겨울)
const CHANCE: Array[float] = [0.26, 0.36, 0.26, 0.34]
const STORM := 0.72               # 비가 이보다 굵으면 천둥번개가 쳐요 (겨울에는 안 쳐요)
const FAR_MIN := 0.5              # 번개가 치고 천둥이 들리기까지(초)
const FAR_MAX := 4.0

var world: WorldMap
var flash := 0.0                  # 번갯불의 밝기 (0~1)
var _next_bolt := 6.0
var _boom_in := -1.0              # 천둥이 들릴 때까지 남은 시간
var _boom_far := 0.0              # 얼마나 먼 번개인지 (0 = 바로 위, 1 = 멀리)
var _rumble := 0.0                # 천둥이 울리고 있는 시간


## 그날의 이상한 날씨: "" 보통, "heat" 폭염, "cold" 한파, "typhoon" 태풍, "blizzard" 눈보라, "dust" 먼지바람. 계절마다 다르고 가끔만 와요
static func spell_of(day: int, salt: int) -> String:
	if day < 4:
		return ""
	var season := DayCycle.season_of(day)
	# 폭염과 한파는 사흘씩 이어져요.
	var long := absi(hash([day / 3, salt, "spell"])) % 100
	var one := absi(hash([day, salt, "spell"])) % 100
	match season:
		0: return "dust" if one < 9 else ""
		1: return "typhoon" if one < 9 else ("heat" if long < 30 else "")
		2: return "typhoon" if one < 7 else ""
	return "blizzard" if one < 9 else ("cold" if long < 26 else "")


## 태풍이 부는 정도 (0~1). 아침 늦게 와서 밤에 지나가요
static func storm_at(now: float, salt: int) -> float:
	if spell_of(int(now / (HALF * 2.0)) + 1, salt) != "typhoon":
		return 0.0
	var into := fmod(now, HALF * 2.0)
	return clampf(minf(into - 700.0, 6600.0 - into) / 500.0, 0.0, 1.0)


## 눈보라가 치는 정도 (0~1). 아침에 시작해서 이튿날 새벽까지
static func blizzard_at(now: float, salt: int) -> float:
	if now < 0.0 or spell_of(int(now / (HALF * 2.0)) + 1, salt) != "blizzard":
		return 0.0
	var into := fmod(now, HALF * 2.0)
	return clampf(minf((into - 900.0) / 900.0, (6900.0 - into) / 500.0), 0.0, 1.0)


## 길에 찬 물의 높이 (0~1). 태풍이 온 날 저녁부터 불어나서 밤에 가장 높고, 이틀에 걸쳐 빠져요
static func flood_at(now: float, salt: int) -> float:
	var day := int(now / (HALF * 2.0)) + 1
	var most := 0.0
	for back in 3:
		if day - back < 1 or spell_of(day - back, salt) != "typhoon":
			continue
		var t := now - (day - back - 1) * HALF * 2.0
		most = maxf(most, clampf(minf((t - 2200.0) / 3600.0, (17000.0 - t) / 7500.0), 0.0, 1.0))
	return most


## 쌓인 눈의 깊이 (0~1). 눈보라가 치는 동안 쌓이고, 사흘에 걸쳐 녹아요
static func drift_at(now: float, salt: int) -> float:
	var day := int(now / (HALF * 2.0)) + 1
	var most := 0.0
	for back in 4:
		if day - back < 1 or spell_of(day - back, salt) != "blizzard":
			continue
		var t := now - (day - back - 1) * HALF * 2.0
		most = maxf(most, clampf(minf((t - 1300.0) / 3200.0, (25500.0 - t) / 11000.0), 0.0, 1.0))
	return most


## 태풍이나 눈보라에 전깃줄이 끊겼는지. 몰아치기 시작하면 끊기고, 이튿날 낮에 돌아와요
static func cut_off(now: float, salt: int) -> bool:
	var day := int(now / (HALF * 2.0)) + 1
	for back in 2:
		if day - back >= 1 and spell_of(day - back, salt) in ["typhoon", "blizzard"]:
			var t := now - (day - back - 1) * HALF * 2.0
			if t > 1900.0 and t < 9400.0:
				return true
	return false


## 지금 내리는 정도 (0 = 안 옴, 1 = 퍼부음). now = 첫날 아침부터 흐른 시간(초)
static func rain_at(now: float, salt: int) -> float:
	var slot := floori(now / HALF)
	return maxf(maxf(_spell(now, slot, salt), _spell(now, slot - 1, salt)), maxf(storm_at(now, salt), blizzard_at(now, salt)) * (0.9 + 0.1 * sin(now / 41.0)))


static func _spell(now: float, slot: int, salt: int) -> float:
	# 첫날 낮에는 맑아요. 처음 하는 사람이 바깥을 익힐 수 있게요.
	if slot < 1:
		return 0.0
	var h := Region._hash(slot * 53 + 7, salt % 99991 + 4241)
	var season := DayCycle.season_of(slot / 2 + 1)
	if float(h % 1000) / 1000.0 >= CHANCE[season]:
		return 0.0
	var from := slot * HALF + float((h >> 4) % 1000) / 1000.0 * HALF * 0.7
	var long := 700.0 + float((h >> 9) % 1000) / 1000.0 * 2300.0
	var into := now - from
	if into <= 0.0 or into >= long:
		return 0.0
	var most := 0.3 + 0.7 * float((h >> 14) % 1000) / 1000.0
	# 오는 동안에도 굵어졌다 가늘어졌다 해요.
	var swell := 0.86 + 0.14 * sin(into / 97.0 + float(h % 7))
	return most * swell * minf(1.0, minf(into, long - into) / RAMP)


## 바람 (0~1). 천천히 바뀌고, 비가 오면 세져요.
static func wind_at(now: float, salt: int, rain: float) -> float:
	var t := now + float(salt % 5000)
	var calm := 0.5 + 0.5 * sin(t / 613.0) * sin(t / 251.0 + 1.3)
	return clampf(0.12 + 0.4 * calm + 0.45 * rain + 0.5 * maxf(storm_at(now, salt), blizzard_at(now, salt)) + (0.4 if spell_of(int(now / (HALF * 2.0)) + 1, salt) == "dust" else 0.0), 0.0, 1.0)


## 소리가 얼마나 묻히는지에 쓰는 시끄러움 (0~1): 비는 꽤, 눈은 조금, 천둥은 크게
static func din_of(rain: float, snowing: bool, thunder: float) -> float:
	return maxf(rain * (0.18 if snowing else 0.5), thunder * 0.8)


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 3.2)
	_rumble = maxf(0.0, _rumble - delta)
	var storm := not world.snowing() and world.rain > STORM
	if storm:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			strike(randf())
	if _boom_in >= 0.0:
		_boom_in -= delta
		if _boom_in < 0.0:
			_rumble = 3.0 - 1.2 * _boom_far
			Sfx.play("thunder", null, -1.0 - 11.0 * _boom_far, 1.05 - 0.2 * _boom_far)
	world.din = din_of(world.rain, world.snowing(), minf(1.0, _rumble) * (1.0 - 0.6 * _boom_far))


## 번개가 쳐요. far = 얼마나 먼지 (0~1). 번쩍인 뒤 먼 만큼 늦게 천둥이 울려요.
func strike(far: float) -> void:
	flash = 1.0 - 0.6 * far
	_boom_far = far
	_boom_in = lerpf(FAR_MIN, FAR_MAX, far)
	_next_bolt = _boom_in + randf_range(7.0, 40.0)
