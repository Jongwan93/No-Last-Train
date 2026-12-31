class_name Vitals
extends RefCounted
## 몸속에서 벌어지는 일: 감염과 면역, 곪는 상처, 잘라 낸 팔다리.
## 수치는 어디에도 안 보여 줘요. 열이 나고 상처가 욱신거리는 것으로 짐작해야 해요.
##
## 좀비에게 다치면 가끔 물린 상처가 나고, 물린 상처는 반쯤 병을 옮겨요. 병은 하루 남짓이면 온몸에 퍼져요.
## 그동안 몸은 스스로 싸워요. 잘 먹고, 푹 자고, 안전한 데서 쉬면 이겨 낼 수도 있어요.
## 아니면 늦기 전에 물린 팔다리를 잘라 내거나, 귀한 약을 구해야 해요.

const VIRUS_TIME := 9000.0        # 아무것도 안 하면 병이 다 퍼지는 시간 (초). 하루가 7200초예요
const BODY_TIME := 11000.0        # 몸이 병을 이길 힘을 다 기르는 시간. 돌보기에 따라 달라져요
const FIGHT := 1.6                # 힘이 다 자라면 병이 퍼지는 것보다 이만큼 세게 밀어내요
const BITE := {"scratch": 0.08, "cut": 0.2, "deep": 0.3}   # 좀비에게 다쳤을 때 물린 상처일 확률
const CATCH := 0.45               # 물린 상처가 병을 옮길 확률
const CUT_LIMIT := 24.0           # 병이 이만큼 퍼지기 전이면 잘라서 막을 수 있어요
const GERM_TIME := 900.0          # 더러운 상처가 다 곪는 시간
const ANTI_TIME := 1800.0         # 항생제가 듣는 시간
const DULL_TIME := 900.0          # 진통제가 듣는 시간
const SHIELD_TIME := 3600.0       # 예방약이 듣는 시간
const THIRST_TIME := 6400.0       # 목이 안 마른 상태에서 바싹 마를 때까지 (초)
const BELLY_TIME := 1500.0        # 배탈이 가는 시간
const GLOOM_TIME := 26000.0       # 가만두면 마음이 바닥까지 가라앉는 시간
const DIRT_TIME := 24000.0        # 안 씻으면 아주 더러워지는 시간
const FILTER_TIME := 700.0        # 정화통 하나로 버티는 시간
const FRESH_TIME := 1800.0        # 푹 자고 나서 개운함이 가는 시간
const SOAKED := 800.0             # 흠뻑 젖은 채로 이만큼 있으면 감기에 걸려요 (초). 말리면 도로 풀려요
const SOAK_SEASON: Array[float] = [1.0, 0.4, 1.1, 1.8]   # 철마다 감기에 걸리기 쉬운 정도 (봄, 여름, 가을, 겨울)
const FLU_TIME := 9000.0          # 심한 감기가 떨어지는 시간. 잘 먹고 푹 쉬면 훨씬 빨라요
const SOBER_TIME := 1300.0        # 만취에서 깨는 시간

## 잘라 낼 수 있는 곳 → 같이 없어지는 곳
const CUTS := {
	"l_hand": ["l_hand"], "r_hand": ["r_hand"], "l_arm": ["l_arm", "l_hand"], "r_arm": ["r_arm", "r_hand"],
	"l_foot": ["l_foot"], "r_foot": ["r_foot"], "l_shin": ["l_shin", "l_foot"], "r_shin": ["r_shin", "r_foot"],
}
## 자르는 연장 → 걸리는 시간 (빠른 것부터)
const CUTTERS := {"hatchet": 4.0, "tomahawk": 4.0, "saw": 6.0, "knife": 11.0}

var p: Player
var infected := false
var virus := 0.0                  # 병이 퍼진 정도 0 ~ 100. 다 차면 죽고, 죽은 몸은 일어나요
var antibody := 0.0               # 몸이 싸우는 힘 0 ~ 100
var beaten := 0                   # 병을 이겨 낸 횟수. 이겨 낸 사람은 잘 안 옮아요
var shield := 0.0                 # 예방약이 남은 시간
var anti := 0.0                   # 항생제가 남은 시간
var dull := 0.0                   # 진통제가 남은 시간
var pill := 0.0                   # 진통제를 먹은 지 얼마 안 된 시간 (술로 둔해진 것과 달라요)
var fresh := 0.0                  # 푹 자고 개운한 시간
var soaked := 0.0                 # 젖은 몸이 식은 정도 0 ~ 100. 다 차면 감기에 걸려요
var flu := 0.0                    # 감기 0 ~ 100. 죽지는 않지만 숨이 차고, 재채기 소리에 놈들이 와요
var thirst := 12.0                # 0 = 안 마름, 100 = 바싹 마름
var belly := 0.0                  # 배탈이 남은 시간
var gloom := 10.0                 # 가라앉은 마음 0 ~ 100. 혼자 오래 지내고, 젖고 굶고, 볕을 못 보면 쌓여요
var stress := 0.0                 # 놀라고 쫓긴 정도 0 ~ 100. 손이 떨려요
var dirt := 10.0                  # 더러운 정도 0 ~ 100
var guts := 0.0                   # 몸에 바른 좀비의 속 0 ~ 100. 비에 씻기고 마르면 소용없어져요
var skill := 0                    # 악기를 켠 횟수
var loud := 0.0                   # 방금 때리거나 쏴서 들통난 시간
var rot := 0.0                    # 시체 썩는 냄새에 시달린 정도
var air := 0.0                    # 나쁜 공기를 마신 정도
var gassed := 0.0                 # 발전기의 배기가스를 마신 정도 0 ~ 1 (power.gd)
var filter := 0.0                 # 방독면 정화통이 남은 시간
var drunk := 0.0                  # 취한 정도 0 ~ 100
## 내가 한 일이 남기는 마음 (choices.gd). 0 ~ 100. 며칠에 걸쳐 옅어져요
var guilt := 0.0                  # 죄책감: 마음이 빨리 가라앉고, 자도 덜 나아요
var proud := 0.0                  # 뿌듯함: 마음이 덜 가라앉아요
var doubt := 0.0                  # 찜찜함: 놀란 가슴이 천천히 가라앉아요
var why := {}                     # 마음 → 떠오르는 일
var _scan := 0.0
var _chased := 0
var missing := {}                 # 잘라 낸 곳 → "" 또는 단 것 ("hook", "peg")
var cutting := ""                 # 지금 자르는 곳
var _cut_t := 0.0
var _cut_need := 1.0
var _cut_hp := 0.0
var _cough := 30.0
var _sneeze := 20.0


func reset() -> void:
	infected = false
	virus = 0.0
	antibody = 0.0
	beaten = 0
	shield = 0.0
	anti = 0.0
	dull = 0.0
	pill = 0.0
	fresh = 0.0
	soaked = 0.0
	flu = 0.0
	missing = {}
	cutting = ""
	thirst = 12.0
	belly = 0.0
	gloom = 10.0
	stress = 0.0
	guilt = 0.0
	proud = 0.0
	doubt = 0.0
	why = {}
	dirt = 10.0
	drunk = 0.0
	guts = 0.0
	loud = 0.0
	rot = 0.0
	air = 0.0
	gassed = 0.0
	filter = 0.0


## 관리자 모드의 무적: 나쁜 것만 씻어 내요
func stay_well() -> void:
	infected = false
	virus = 0.0
	missing = {}
	thirst = minf(thirst, 15.0)
	gloom = minf(gloom, 15.0)
	dirt = minf(dirt, 15.0)
	belly = 0.0
	stress = 0.0
	soaked = 0.0
	flu = 0.0
	rot = 0.0
	air = 0.0
	gassed = 0.0


# ---------------------------------------------------------------- 물리고 다치기

## 새 상처가 났을 때. by = "zombie"면 좀비에게 다친 거예요
func on_wound(w: Dictionary, by: String, spare := 0.0) -> void:
	if w["kind"] == "bruise":
		return
	if not w.has("germ") and randf() < (0.35 if by == "zombie" else 0.18) * (1.7 if dirt > 65.0 else 1.0) * p.perk_f("germ", 1.0):
		w["germ"] = 1.0
	if by != "zombie" or Difficulty.infect_pct <= 0 or randf() < spare:      # spare = 덧댄 감이 이빨을 막을 확률
		return
	if randf() < BITE[w["kind"]] * Difficulty.infect_pct / 100.0:
		bite(w, randf() < CATCH * p.perk_f("catch", 1.0) * (0.15 if shield > 0.0 else 1.0) * pow(0.4, beaten))


func bite(w: Dictionary, sick: bool) -> void:
	w["bite"] = true
	if not w.has("germ"):
		w["germ"] = 1.0
	if sick and not infected:
		infected = true
		virus = 1.0
		antibody = 0.0


## 몸을 얼마나 잘 돌보고 있는지 (0 ~ 1쯤). 면역이 이만큼 빨리 자라요
func care() -> float:
	var k := 0.1
	if p.hunger < 40.0 and thirst < 60.0:
		k += 0.2
	if p.tired < 50.0:
		k += 0.15
	if p.wet < 30.0:
		k += 0.05
	if p.in_safe_zone and not p.moving:
		k += 0.25
	if p.asleep:
		k += 0.2
	return k


## 1초마다 빠지는 체력을 돌려줘요
func update(delta: float) -> float:
	shield = maxf(0.0, shield - delta)
	anti = maxf(0.0, anti - delta)
	dull = maxf(0.0, dull - delta)
	pill = maxf(0.0, pill - delta)
	fresh = maxf(0.0, fresh - delta)
	_catch_cold(delta)
	var lost := _daily(delta)
	for part: String in p.wounds:
		var w: Dictionary = p.wounds[part]
		if not w.has("germ"):
			continue
		if anti > 0.0:
			w["germ"] -= 100.0 / 700.0 * delta
			if w["germ"] <= 0.0:
				w.erase("germ")
				continue
		else:
			w["germ"] = minf(100.0, w["germ"] + 100.0 / GERM_TIME * (0.6 if w["band"] else 1.0) * p.perk_f("germ", 1.0) * delta)
		if w["germ"] > 25.0:
			# 곪은 상처는 아물지 않고 도리어 번져요.
			w["sev"] = maxf(w["sev"], minf(60.0, w["germ"] * 0.45))
		if w["germ"] > 60.0:
			lost += 0.02 * delta
	if p.health < 10.0 and thirst < 99.0:
		lost = 0.0
	if infected:
		antibody = minf(100.0, antibody + 100.0 / BODY_TIME * care() * p.perk_f("antibody", 1.0) * delta)
		virus += 100.0 / VIRUS_TIME * (1.0 - FIGHT * antibody / 100.0) * delta
		if virus <= 0.0:
			infected = false
			virus = 0.0
			beaten += 1
			p.message.emit("식은땀을 흠뻑 흘리고 나니 열이 가셨다. 살았다")
		elif virus >= 100.0:
			return 9999.0
		elif virus > 35.0:
			_cough -= delta / p.world.rush
			if _cough <= 0.0:
				_cough = randf_range(25.0, 60.0)
				Sfx.play("cough", p.position)
				p.world.make_noise(p.position, 110.0)
	return lost


## 감기. 젖은 채로 오래 있으면 걸리고, 계속 젖어 있거나 못 자면 심해지고, 쉬면 떨어져요
func _catch_cold(delta: float) -> void:
	var freezing: bool = p.world.spell in ["cold", "blizzard"] and not p.sheltered()
	if flu <= 0.0:
		if p.wet > 50.0:
			soaked += 100.0 / SOAKED * (p.wet - 30.0) / 70.0 * SOAK_SEASON[p.world.season] * p.perk_f("cold", 1.0) * (1.6 if freezing else 1.0) * delta
		else:
			soaked = maxf(0.0, soaked - 100.0 / 2400.0 * delta)
		if soaked >= 100.0:
			soaked = 0.0
			flu = 36.0
			_sneeze = 6.0
			p.message.emit("코끝이 시큰하고 몸이 으스스하다")
		return
	if p.wet > 50.0 or p.tired > 85.0 or freezing:
		flu = minf(100.0, flu + 100.0 / 2600.0 * delta)
	else:
		flu -= 100.0 / FLU_TIME * (0.5 + 1.6 * care()) * delta
		if flu <= 0.0:
			flu = 0.0
			p.message.emit("막혔던 코가 뚫렸다. 감기가 다 나았다")
			return
	if p.asleep:
		return
	# 재채기: 심할수록 잦아요. 입을 가리면 덜 들리고, 진통제를 먹으면 덜 나와요.
	_sneeze -= delta * (0.5 if pill > 0.0 else 1.0)
	if _sneeze <= 0.0:
		_sneeze = randf_range(0.7, 1.3) * lerpf(110.0, 35.0, flu / 100.0)
		var hush := 0.5 if p.masked() else 1.0
		Sfx.play("sneeze", p.position, -3.0 if hush == 1.0 else -10.0)
		p.world.make_noise(p.position, lerpf(120.0, 210.0, flu / 100.0) * hush)


## 뜨끈한 것을 먹었을 때: 식은 몸이 풀리고 감기도 조금 나아요
func warm_up() -> void:
	soaked = 0.0
	if flu > 0.0:
		flu = maxf(1.0, flu - 12.0)


## 푹 자고 일어났을 때
func rested() -> void:
	if p.wet < 40.0:
		fresh = FRESH_TIME


## 자르는 중. 움직이거나 맞으면 멈춰요 (자는 동안 시간이 빨라지는 것과는 상관없어요)
func work(delta: float) -> void:
	if cutting == "":
		return
	if p.moving or p.is_busy() or p.vehicle != null or p.health < _cut_hp - 1.0:
		cutting = ""
		p.message.emit("손을 멈췄다")
		return
	_cut_hp = minf(_cut_hp, p.health)
	_cut_t += delta
	if _cut_t >= _cut_need:
		var part := cutting
		cutting = ""
		cut_off(part)


func cut_progress() -> float:
	return clampf(_cut_t / _cut_need, 0.0, 1.0) if cutting != "" else 0.0


# ---------------------------------------------------------------- 목마름과 마음

## 목마름, 배탈, 마음, 때. 1초마다 빠지는 체력을 돌려줘요
func _daily(delta: float) -> float:
	belly = maxf(0.0, belly - delta)
	drunk = maxf(0.0, drunk - 100.0 / SOBER_TIME * delta)
	var hot := 1.35 if p.world.season == 1 and not p.sheltered() else 1.0
	thirst = minf(100.0, thirst + 100.0 / THIRST_TIME * p.perk_f("thirst", 1.0) * (0.5 if p.asleep else 1.0) * (1.5 if p.sprinting else 1.0) * (1.6 if belly > 0.0 else 1.0) * hot * p.world.heat * delta)
	# 이상한 날씨: 폭염에는 땡볕에서, 한파에는 젖은 채로 밖에 있으면 몸이 상해요. 먼지바람에는 기침이 나요.
	var out_hp := 0.0
	if not p.sheltered() and p.level <= 0:
		if p.world.spell == "heat" and p.world.darkness < 0.3 and thirst > 75.0:
			out_hp = 0.05
		elif p.world.spell in ["cold", "blizzard"] and p.wet > 35.0:
			out_hp = 0.07
		elif p.world.spell == "dust" and p.world.darkness < 0.5 and not p.masked() and randf() < delta / 22.0:
			Sfx.play("cough", p.position, -5.0)
			p.world.make_noise(p.position, 150.0)
	# 눈보라 속에서는 몸이 얼어요. 바람을 막으면 천천히, 불 옆이나 땅속에서는 금방 녹아요
	var icy: float = p.world.blizzard if not p.sheltered() and not p.world.away else 0.0
	if p.world.fireside:
		p.chill = maxf(0.0, p.chill - 100.0 / 110.0 * delta)
		p.wet = maxf(0.0, p.wet - 100.0 / 150.0 * delta)
	elif icy > 0.05:
		p.chill = minf(100.0, p.chill + 100.0 / 430.0 * icy * (1.0 + p.wet / 100.0) * (0.7 if p.worn.has("body") else 1.0) * (1.0 - 0.5 * p.warmth()) * delta)
	else:
		p.chill = maxf(0.0, p.chill - 100.0 / (150.0 if p.world.away or p.in_safe_zone else 320.0) * delta)
	if p.chill > 78.0:
		out_hp = maxf(out_hp, 0.1 if p.chill < 97.0 else 0.32)
	# 때는 날마다 끼고, 비를 맞으면 조금 씻겨요.
	dirt = clampf(dirt + 100.0 / DIRT_TIME * delta - (p.world.rain * 0.06 * delta if not p.sheltered() and not p.world.snowing() else 0.0), 0.0, 100.0)
	# 바른 것은 스무 분쯤이면 말라 떨어지고, 비를 맞으면 금방 씻겨요.
	loud = maxf(0.0, loud - delta)
	if guts > 0.0:
		guts = maxf(0.0, guts - (100.0 / 1700.0 + (p.world.rain * 1.1 if not p.sheltered() and not p.world.snowing() else 0.0)) * delta)
		if guts <= 0.0:
			p.message.emit("몸에 바른 것이 다 씻겨 나갔다")
	_breathe(delta)
	_exhaust(delta)
	# 마음은 천천히 가라앉아요. 곁에 누가 있거나 볕 좋은 날에는 덜해요.
	var sink := 1.0 + (0.6 if p.hunger > 70.0 or thirst > 70.0 else 0.0) + (0.4 if p.wet > 50.0 else 0.0) + (0.4 if dirt > 70.0 else 0.0) + (0.5 if infected and virus > 30.0 else 0.0)
	if _friends():
		sink -= 1.3
	var snug := Decor.cozy(p.world, p.world.cell_of(p.position)) if p.vehicle == null and p.level == 0 and p.in_safe_zone else 0.0
	sink -= 1.1 * snug
	if p.asleep:
		sink = -0.6 - 0.8 * snug
	sink += 1.1 * guilt / 100.0 - 0.9 * proud / 100.0
	guilt = maxf(0.0, guilt - delta / 430.0)          # 하루에 17쯤
	proud = maxf(0.0, proud - delta / 260.0)
	doubt = maxf(0.0, doubt - delta / 220.0)
	gloom = clampf(gloom + 100.0 / GLOOM_TIME * sink * p.perk_f("gloom", 1.0) * delta, 0.0, 100.0)
	if p.sprinting:
		p.habits.add("sprint", delta)
	if stress > 80.0:
		p.habits.add("fear", delta)
	if gloom > 80.0:
		p.habits.add("sad", delta)
	elif gloom < 18.0:
		p.habits.add("glad", delta)
	p.habits.add("dry", delta)
	# 쫓기면 손이 떨리고, 안전한 데서 숨을 고르면 가라앉아요.
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.4 * p.world.rush
		_chased = 0
		for z: Zombie in p.get_tree().get_nodes_in_group("zombies"):
			if z.state == Zombie.State.CHASE and z.position.distance_squared_to(p.position) < 90000.0:
				_chased += 1
	if _chased > 0:
		stress = minf(100.0, stress + (3.0 + 2.2 * _chased) * p.perk_f("panic", 1.0) * (0.5 if drunk > 25.0 else 1.0) * delta)
	else:
		stress = maxf(0.0, stress - (5.0 if p.in_safe_zone else 2.2) * (1.0 - 0.55 * doubt / 100.0) * (1.4 if fresh > 0.0 else 1.0) * (1.0 + Decor.cozy(p.world, p.world.cell_of(p.position)) if p.level == 0 and p.in_safe_zone else 1.0) * delta)
	return (0.05 if thirst >= 99.0 and p.health > 4.0 else 0.0) * delta + (out_hp * delta if p.health > 15.0 else 0.0)


## 좀비 눈에 얼마나 띄는지 (1 = 그대로). 속을 바르고 천천히 움직이면 코앞에서야 들켜요
func hidden() -> float:
	if guts <= 0.0 or p.sprinting or loud > 0.0 or p.vehicle != null:
		return 1.0
	return lerpf(1.0, 0.13, minf(1.0, guts / 25.0))


## 썩은 시체 n구가 가까이 있을 때
func stink(n: int, delta: float) -> void:
	var was := rot
	if n >= 2 and not p.masked():
		rot = minf(100.0, rot + minf(n, 8) * 0.085 * delta)
	else:
		rot = maxf(0.0, rot - 0.5 * delta)
	if rot >= 100.0 and was < 100.0:
		rot = 35.0
		upset()
		cheer(-4.0)


## 연기
func choke(v: float) -> void:
	p.health = maxf(1.0, p.health - v)
	p.stamina = maxf(0.0, p.stamina - v * 6.0)


## 집 안에서 돌린 발전기의 배기가스. 냄새가 옅어서 머리가 아플 때쯤에야 알아채고, 자다가도 깨요. 방독면으로는 못 막아요
func _exhaust(delta: float) -> void:
	var let := Power.fumes(p.world, p)
	var was := gassed
	gassed = clampf(gassed + (delta * let / 90.0 if let > 0.0 else -delta / 60.0), 0.0, 1.0)
	if gassed >= 0.3 and was < 0.3:
		p.message.emit("머리가 지끈거리고 속이 메스껍다. 발전기의 배기가스다")
		if p.asleep and p.home != null:
			p.home.main.sleep.wake("")
	if gassed >= 0.6:
		if was < 0.6:
			p.message.emit("눈앞이 흐리다. 여기서 나가야 한다")
		choke(delta * 1.6 * let)


## 오염된 건물의 공기. 방독면에 정화통이 있어야 온전히 막아요
func _breathe(delta: float) -> void:
	if not p.world.foul_at(p.position) or p.vehicle != null or p.level != 0:
		air = maxf(0.0, air - 1.2 * delta)
		return
	var let := 1.0
	var mask: String = p.worn.get("mask", "")
	if p.sealed():
		let = 0.0
	elif mask == "gasmask":
		if filter > 0.0:
			filter = maxf(0.0, filter - delta)
			let = 0.0
			if filter <= 0.0:
				p.message.emit("숨쉬기가 뻑뻑하다. 정화통이 다 됐다")
		else:
			let = 0.55
	elif mask != "":
		let = 0.6
	var was := air
	air = minf(100.0, air + 1.5 * let * delta)
	if air >= 3.0 and was < 3.0:
		p.message.emit("공기가 뿌옇고 매캐하다" if let > 0.0 else "")
	if air > 25.0 and randf() < delta / 7.0:
		Sfx.play("cough", p.position, -5.0)
		p.world.make_noise(p.position, 170.0)
	if air >= 100.0 and was < 100.0 and let > 0.0 and not infected and shield <= 0.0 and Difficulty.infect_pct > 0:
		infected = true
		virus = maxf(virus, 6.0)
		p.message.emit("가슴이 타는 것 같다. 이 공기를 너무 오래 마셨다")


func _friends() -> bool:
	for group in ["residents", "customers"]:
		for n: Node2D in p.get_tree().get_nodes_in_group(group):
			if n.position.distance_squared_to(p.position) < 160000.0:
				return true
	return p.near_pet != null


## 기운이 나는 일 (v가 음수면 울적해져요)
## 내가 한 일 때문에 드는 마음. what = "guilt", "proud", "doubt"
func feel(what: String, v: float, text := "") -> void:
	set(what, clampf(float(get(what)) + v, 0.0, 100.0))
	if text != "" and v > 0.0:
		why[what] = text


func cheer(v: float) -> void:
	gloom = clampf(gloom - v, 0.0, 100.0)


## 음악을 듣거나 켤 때
func soothe(delta: float, k: float) -> void:
	k *= p.perk_f("music", 1.0)
	gloom = maxf(0.0, gloom - 0.016 * k * delta)
	stress = maxf(0.0, stress - 0.25 * k * delta)


## 향초를 켜고 숨을 고르기
func meditate() -> String:
	if _chased > 0:
		return "지금은 그럴 때가 아니다"
	p.begin_chore(16.0, func() -> void:
		p.add_item("candle", -1)
		stress = 0.0
		cheer(14.0)
		p.message.emit("숨소리만 남았다. 머릿속이 맑아졌다"), "")
	return "눈을 감고 숨을 센다"


## 술: 마음은 풀리지만 손이 흔들려요. 진통제처럼 아픈 것도 잠깐 잊어요
func drink(v: float) -> void:
	p.habits.add("drink")
	drunk = minf(100.0, drunk + v)
	stress = maxf(0.0, stress - v)
	dull = maxf(dull, 200.0)


func upset() -> void:
	p.habits.add("belly")
	belly = BELLY_TIME
	p.message.emit("배 속이 꾸르륵거린다. 뭔가 잘못 먹었나 보다")


## 물 두 병쯤으로 몸을 씻어요. 비누가 있으면 말끔해져요
func wash() -> String:
	var soap: bool = p.stuff.get("soap", 0) > 0
	if soap and randf() < 0.3:
		p.add_item("soap", -1)
	dirt = 0.0 if soap else maxf(0.0, dirt - 55.0)
	guts = 0.0
	for id: String in p.wounds:
		if p.wounds[id].get("germ", 0.0) < 15.0 and soap:
			p.wounds[id].erase("germ")
	cheer(8.0 if soap else 4.0)
	Sfx.play("splash", p.position, -4.0)
	return "비누로 말끔히 씻었다. 사람이 된 것 같다" if soap else "물로 대충 씻었다"


## 겨눈 총구가 더 흔들리는 정도 (1 = 그대로)
func shake_of() -> float:
	return 1.0 + 0.5 * clampf((stress - 25.0) / 75.0, 0.0, 1.0) + 0.7 * drunk / 100.0 + 0.6 * p.chill / 100.0


# ---------------------------------------------------------------- 자르기

func cut_tool() -> String:
	for id: String in CUTTERS:
		if p.weapons.has(id) or p.stuff.get(id, 0) > 0:
			return id
	return ""


## 그 자리를 자를 수 있는지. 안 되면 까닭, 되면 빈 글
func cut_block(part: String) -> String:
	if not CUTS.has(part) or missing.has(part):
		return "여기는 자를 수 없다"
	if cut_tool() == "":
		return "자를 날붙이가 없다"
	if p.bandages < 2:
		return "피를 막을 붕대가 두 개는 있어야 한다"
	if p.vehicle != null or p.level != 0 or p.is_busy():
		return "여기서는 할 수 없다"
	return ""


func start_cut(part: String) -> void:
	var why := cut_block(part)
	if why != "":
		p.message.emit(why)
		return
	cutting = part
	_cut_t = 0.0
	_cut_hp = p.health
	_cut_need = CUTTERS[cut_tool()]
	p.message.emit("이를 악물고 %s에 날을 댄다" % Body.PARTS[part]["name"])


func cut_off(part: String) -> void:
	p.bandages -= 2
	for id: String in CUTS[part]:
		p.wounds.erase(id)
		missing[id] = ""
	p.wounds[part] = {"kind": "deep", "sev": 70.0, "bleed": 0.12, "band": true, "stump": true}
	var skill_k := p.perk_f("surgery", 1.0)
	if randf() < 0.3 * skill_k:
		p.wounds[part]["germ"] = 1.0
	p.gain_tree_xp("medic", 25.0)
	p.health = maxf(6.0, p.health - (20.0 if dull > 0.0 else 38.0) * skill_k)
	p.stamina = 0.0
	p.exhausted = true
	p.hurt_flash = 0.3
	Sfx.play("hurt", p.position)
	p.world.make_noise(p.position, 130.0 if dull > 0.0 else 380.0)
	p.get_tree().call_group("fx_shake", "shake", 9.0)
	p.get_tree().call_group("fx_view", "burst", p.position, p.lift, Color("8a1410"), 16)
	p.drop_unholdable()
	# 병이 아직 거기에만 있었으면 같이 떨어져 나가요.
	var note := "잘라 냈다. 다 끝났다"
	if infected and virus <= CUT_LIMIT and not _bitten():
		infected = false
		virus = 0.0
		antibody = 0.0
	p.message.emit(note)


func _bitten() -> bool:
	for id: String in p.wounds:
		if p.wounds[id].get("bite", false):
			return true
	return false


## 못 쓰게 된 손의 수. 갈고리를 달면 반쯤은 써요
func hands_lost() -> int:
	return int(missing.has("l_hand")) + int(missing.has("r_hand"))


func hooked() -> bool:
	return missing.get("l_hand", "") == "hook" or missing.get("r_hand", "") == "hook"


func feet_lost() -> int:
	return int(missing.has("l_foot")) + int(missing.has("r_foot"))


## 발이 없어서 저는 정도
func lame() -> float:
	var k := 0.0
	for id: String in ["l_foot", "r_foot"]:
		if missing.has(id):
			k += 0.35 if missing[id] == "peg" else 0.7
	return minf(1.0, k)


func attach(id: String) -> String:
	var places: Array = ["r_hand", "l_hand"] if id == "hook" else ["r_foot", "l_foot"]
	for part: String in places:
		if missing.get(part, "x") == "":
			var stump: String = part if p.wounds.has(part) else part.replace("hand", "arm").replace("foot", "shin")
			if p.wounds.has(stump) and p.wounds[stump].get("stump", false) and p.wounds[stump]["sev"] > 25.0:
				return "상처가 더 아물어야 달 수 있다"
			missing[part] = id
			p.add_item(id, -1)
			return "%s 단단히 묶었다" % Items.ko(Items.LIST[id]["name"], "을를")
	return "달 자리가 없다"


# ---------------------------------------------------------------- 약

func use(id: String) -> String:
	var dose := p.perk_f("dose", 1.0)
	match id:
		"disinfect", "poultice":
			return clean("", id)
		"hook", "peg":
			return attach(id)
		"thermometer":
			return _temperature()
		"filter":
			if p.worn.get("mask", "") != "gasmask":
				return "방독면을 써야 끼울 수 있다"
			filter = FILTER_TIME
		"antibiotic":
			anti = ANTI_TIME * dose
		"painkiller":
			dull = DULL_TIME * dose
			pill = dull
		"booster":
			if infected:
				antibody = minf(100.0, antibody + 14.0)
			shield = maxf(shield, 600.0)
		"shield":
			shield = SHIELD_TIME * dose
		"cure":
			if infected:
				virus = maxf(1.0, virus - 60.0)
				antibody = minf(100.0, antibody + 45.0)
			else:
				shield = SHIELD_TIME * 2.0
		_:
			return ""
	if id in ["filter", "cure"]:
		p.add_item(id, -1)
	else:
		_spend(id)
	if id != "filter":
		p.gain_tree_xp("medic", 4.0)
	Sfx.play("pickup")
	return {"filter": "정화통을 돌려 끼웠다. 숨소리가 크게 들린다", "antibiotic": "항생제를 삼켰다", "painkiller": "아픈 데가 멀어지는 것 같다", "booster": "쓴 약을 삼켰다",
		"shield": "예방약을 먹었다", "cure": "주사기를 허벅지에 꽂았다. 온몸이 불에 덴 듯 뜨겁다"}[id]


## 약을 하나 써요. 손에 익으면 가끔 남아요 (기술 "약 아끼기")
func _spend(id: String) -> void:
	if randf() >= p.perk_f("med_save", 0.0):
		p.add_item(id, -1)


## 상처를 소독해요. part가 비어 있으면 가장 많이 곪은 곳부터
func clean(part: String, with := "") -> String:
	if with == "":
		with = "disinfect" if p.stuff.get("disinfect", 0) > 0 or p.stuff.get("poultice", 0) <= 0 else "poultice"
	if part == "":
		var worst := 0.0
		for id: String in p.wounds:
			if p.wounds[id].get("germ", 0.0) > worst:
				worst = p.wounds[id]["germ"]
				part = id
	if not p.wounds.has(part) or p.wounds[part]["kind"] == "bruise":
		return "소독할 상처가 없다"
	if p.stuff.get(with, 0) <= 0:
		return "소독약이 없다"
	_spend(with)
	p.gain_tree_xp("medic", 5.0)
	Sfx.play("pickup")
	if with == "poultice":                # 약초는 덜 듣지만 상처도 조금 아물려요
		p.wounds[part]["germ"] = maxf(0.0, p.wounds[part].get("germ", 0.0) - 45.0)
		if p.perk_f("herbal", 0.0) > 0.0:
			p.wounds[part].erase("germ")
		p.wounds[part]["sev"] *= 0.92
		return "%s 찧은 약초를 붙였다. 시원하다" % (Body.PARTS[part]["name"] + "에")
	p.wounds[part].erase("germ")
	return "%s 소독했다. 눈물이 핑 돈다" % Items.ko(Body.PARTS[part]["name"], "을를")


func _temperature() -> String:
	var t := 36.5 + (virus / 100.0 * 4.4 if infected else 0.0) + minf(1.4, festering() / 70.0) + maxf(0.0, flu - 40.0) / 45.0
	return "%d도 %d부. %s" % [int(t), int(fmod(t, 1.0) * 10.0), "열은 없다" if t < 37.2 else ("미열이 있다" if t < 38.0 else ("열이 높다" if t < 39.5 else "펄펄 끓는다"))]


## 가장 많이 곪은 상처의 정도 0 ~ 100
func festering() -> float:
	var worst := 0.0
	for id: String in p.wounds:
		worst = maxf(worst, p.wounds[id].get("germ", 0.0))
	return worst


## 스태미나가 도는 정도 (1 = 멀쩡함)
func vigor() -> float:
	var dry := clampf((thirst - 60.0) / 40.0, 0.0, 1.0)
	return (1.0 - 0.35 * dry) * (0.75 if belly > 0.0 else 1.0) * (0.85 if gloom > 75.0 else 1.0) - (0.45 * virus / 100.0 if infected else 0.0) - 0.15 * clampf((festering() - 40.0) / 60.0, 0.0, 1.0) - 0.22 * flu / 100.0 + (0.15 if fresh > 0.0 else 0.0)


func moods(out: Array) -> void:
	if thirst > 45.0:
		out.append(["thirst", 1 if thirst < 70.0 else (2 if thirst < 90.0 else 3), "목이 마르다" if thirst < 70.0 else ("목이 탄다" if thirst < 90.0 else "입안이 바싹 말라서 어지럽다")])
	if p.world.spell == "heat" and p.world.darkness < 0.3 and not p.sheltered():
		out.append(["heat", 1 if thirst < 75.0 else 3, "햇볕이 살을 태운다. 그늘로 가야 한다"])
	elif p.chill > 22.0:
		out.append(["cold", 1 if p.chill < 50.0 else (2 if p.chill < 78.0 else 3), "손끝에 감각이 없다" if p.chill < 50.0 else ("이가 딱딱 부딪친다. 바람을 피해야 한다" if p.chill < 78.0 else "이상하게 졸리고 따뜻하다. 눕고 싶다")])
	elif p.world.spell in ["cold", "blizzard"] and not p.sheltered():
		out.append(["cold", 1 if p.wet < 35.0 else 3, "숨이 얼어붙는다" if p.wet < 35.0 else "젖은 옷이 얼어붙고 있다"])
	if belly > 0.0:
		out.append(["belly", 2, "배탈이 났다"])
	if guts > 0.0:
		out.append(["guts", 1 if guts > 25.0 else 2, "죽은 자의 냄새가 난다" if guts > 25.0 else "바른 것이 거의 말라 떨어졌다"])
	if rot > 40.0:
		out.append(["stench", 1 if rot < 75.0 else 2, "썩는 냄새에 속이 울렁거린다"])
	if air > 20.0:
		out.append(["air", 1 if air < 60.0 else 3, "공기가 이상하다. 목이 따갑다" if air < 60.0 else "가슴이 조여 온다. 여기서 나가야 한다"])
	if stress > 35.0:
		out.append(["panic", 1 if stress < 60.0 else (2 if stress < 85.0 else 3), "가슴이 두근거린다" if stress < 60.0 else ("손이 떨린다" if stress < 85.0 else "머릿속이 하얗다")])
	if gloom > 50.0:
		out.append(["gloom", 1 if gloom < 75.0 else 2, "마음이 가라앉는다" if gloom < 75.0 else "아무것도 하고 싶지 않다"])
	if guilt > 12.0:
		out.append(["guilt", 1 if guilt < 35.0 else (2 if guilt < 65.0 else 3), why.get("guilt", "내가 한 일이 자꾸 생각난다")])
	if doubt > 15.0:
		out.append(["doubt", 1 if doubt < 55.0 else 2, why.get("doubt", "뭔가 찜찜하다")])
	if drunk > 25.0:
		out.append(["drunk", 1 if drunk < 60.0 else 2, "알딸딸하다" if drunk < 60.0 else "세상이 빙빙 돈다"])
	if dirt > 75.0:
		out.append(["dirt", 1, "온몸이 끈적거리고 냄새가 난다"])
	var g := festering()
	if g > 30.0:
		out.append(["germ", 1 if g < 60.0 else 2, "상처가 욱신거린다" if g < 60.0 else "상처가 곪아서 열이 난다"])
	if flu > 0.0:
		out.append(["flu", 1 if flu < 40.0 else (2 if flu < 75.0 else 3), "콧물이 난다" if flu < 40.0 else ("재채기가 자꾸 나온다" if flu < 75.0 else "머리가 지끈거리고 온몸이 쑤신다")])
	if infected and virus > 10.0:
		out.append(["fever", 1 if virus < 35.0 else (2 if virus < 70.0 else 3),
			"몸이 으슬으슬하다" if virus < 35.0 else ("열이 오르고 기침이 난다" if virus < 70.0 else "정신이 흐릿하다. 배가 고픈데 음식 생각은 없다")])



## 좋은 상태들. 초록 그림으로 맨 아래에 떠요 (세기 0)
func boons(out: Array) -> void:
	if proud > 12.0:
		out.append(["proud", 0, why.get("proud", "잘한 일 같다")])
	if fresh > 0.0:
		out.append(["rested", 0, "푹 자서 몸이 가볍다"])
	if pill > 0.0 or anti > 0.0 or shield > 0.0:
		out.append(["meds", 0, "약 덕분에 아픈 데가 멀다" if pill > 0.0 else ("항생제가 듣고 있다" if anti > 0.0 else "약 기운이 남아 있다")])


func to_save() -> Dictionary:
	return {"infected": infected, "virus": virus, "antibody": antibody, "beaten": beaten,
		"shield": shield, "anti": anti, "dull": dull, "missing": missing,
		"thirst": thirst, "belly": belly, "gloom": gloom, "stress": stress, "dirt": dirt, "drunk": drunk,
		"guilt": guilt, "proud": proud, "doubt": doubt, "why": why,
		"guts": guts, "rot": rot, "air": air, "filter": filter,
		"pill": pill, "fresh": fresh, "soaked": soaked, "flu": flu, "chill": p.chill}


func from_save(d: Dictionary) -> void:
	reset()
	infected = bool(d.get("infected", false))
	p.chill = float(d.get("chill", 0.0))
	virus = float(d.get("virus", 0.0))
	antibody = float(d.get("antibody", 0.0))
	beaten = int(d.get("beaten", 0))
	shield = float(d.get("shield", 0.0))
	anti = float(d.get("anti", 0.0))
	dull = float(d.get("dull", 0.0))
	thirst = float(d.get("thirst", 12.0))
	belly = float(d.get("belly", 0.0))
	gloom = float(d.get("gloom", 10.0))
	stress = float(d.get("stress", 0.0))
	guilt = float(d.get("guilt", 0.0))
	proud = float(d.get("proud", 0.0))
	doubt = float(d.get("doubt", 0.0))
	why = d.get("why", {})
	dirt = float(d.get("dirt", 10.0))
	drunk = float(d.get("drunk", 0.0))
	guts = float(d.get("guts", 0.0))
	rot = float(d.get("rot", 0.0))
	air = float(d.get("air", 0.0))
	filter = float(d.get("filter", 0.0))
	pill = float(d.get("pill", 0.0))
	fresh = float(d.get("fresh", 0.0))
	soaked = float(d.get("soaked", 0.0))
	flu = float(d.get("flu", 0.0))
	for part: String in d.get("missing", {}):
		if Body.PARTS.has(part):
			missing[part] = String(d["missing"][part])
