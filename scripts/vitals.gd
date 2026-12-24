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

## 잘라 낼 수 있는 곳 → 같이 없어지는 곳
const CUTS := {
	"l_hand": ["l_hand"], "r_hand": ["r_hand"], "l_arm": ["l_arm", "l_hand"], "r_arm": ["r_arm", "r_hand"],
	"l_foot": ["l_foot"], "r_foot": ["r_foot"], "l_shin": ["l_shin", "l_foot"], "r_shin": ["r_shin", "r_foot"],
}
## 자르는 연장 → 걸리는 시간 (빠른 것부터)
const CUTTERS := {"hatchet": 4.0, "saw": 6.0, "knife": 11.0}

var p: Player
var infected := false
var virus := 0.0                  # 병이 퍼진 정도 0 ~ 100. 다 차면 죽고, 죽은 몸은 일어나요
var antibody := 0.0               # 몸이 싸우는 힘 0 ~ 100
var beaten := 0                   # 병을 이겨 낸 횟수. 이겨 낸 사람은 잘 안 옮아요
var shield := 0.0                 # 예방약이 남은 시간
var anti := 0.0                   # 항생제가 남은 시간
var dull := 0.0                   # 진통제가 남은 시간
var missing := {}                 # 잘라 낸 곳 → "" 또는 단 것 ("hook", "peg")
var cutting := ""                 # 지금 자르는 곳
var _cut_t := 0.0
var _cut_need := 1.0
var _cut_hp := 0.0
var _cough := 30.0


func reset() -> void:
	infected = false
	virus = 0.0
	antibody = 0.0
	beaten = 0
	shield = 0.0
	anti = 0.0
	dull = 0.0
	missing = {}
	cutting = ""


# ---------------------------------------------------------------- 물리고 다치기

## 새 상처가 났을 때. by = "zombie"면 좀비에게 다친 거예요
func on_wound(w: Dictionary, by: String) -> void:
	if w["kind"] == "bruise":
		return
	if not w.has("germ") and randf() < (0.35 if by == "zombie" else 0.18):
		w["germ"] = 1.0
	if by != "zombie" or Difficulty.infect_pct <= 0:
		return
	if randf() < BITE[w["kind"]] * Difficulty.infect_pct / 100.0:
		bite(w, randf() < CATCH * (0.15 if shield > 0.0 else 1.0) * pow(0.4, beaten))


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
	if p.hunger < 40.0:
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
	var lost := 0.0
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
			w["germ"] = minf(100.0, w["germ"] + 100.0 / GERM_TIME * (0.6 if w["band"] else 1.0) * delta)
		if w["germ"] > 25.0:
			# 곪은 상처는 아물지 않고 도리어 번져요.
			w["sev"] = maxf(w["sev"], minf(60.0, w["germ"] * 0.45))
		if w["germ"] > 60.0:
			lost += 0.02 * delta
	if p.health < 10.0:
		lost = 0.0
	if infected:
		antibody = minf(100.0, antibody + 100.0 / BODY_TIME * care() * delta)
		virus += 100.0 / VIRUS_TIME * (1.0 - FIGHT * antibody / 100.0) * delta
		if virus <= 0.0:
			infected = false
			virus = 0.0
			beaten += 1
			p.message.emit("식은땀을 흠뻑 흘리고 나니 열이 가셨어요. 살았어요")
		elif virus >= 100.0:
			return 9999.0
		elif virus > 35.0:
			_cough -= delta / p.world.rush
			if _cough <= 0.0:
				_cough = randf_range(25.0, 60.0)
				Sfx.play("cough", p.position)
				p.world.make_noise(p.position, 110.0)
	return lost


## 자르는 중. 움직이거나 맞으면 멈춰요 (자는 동안 시간이 빨라지는 것과는 상관없어요)
func work(delta: float) -> void:
	if cutting == "":
		return
	if p.moving or p.is_busy() or p.vehicle != null or p.health < _cut_hp - 1.0:
		cutting = ""
		p.message.emit("손을 멈췄어요")
		return
	_cut_hp = minf(_cut_hp, p.health)
	_cut_t += delta
	if _cut_t >= _cut_need:
		var part := cutting
		cutting = ""
		cut_off(part)


func cut_progress() -> float:
	return clampf(_cut_t / _cut_need, 0.0, 1.0) if cutting != "" else 0.0


# ---------------------------------------------------------------- 자르기

func cut_tool() -> String:
	for id: String in CUTTERS:
		if p.weapons.has(id) or p.stuff.get(id, 0) > 0:
			return id
	return ""


## 그 자리를 자를 수 있는지. 안 되면 까닭, 되면 빈 글
func cut_block(part: String) -> String:
	if not CUTS.has(part) or missing.has(part):
		return "여기는 자를 수 없어요"
	if cut_tool() == "":
		return "자를 날붙이가 없어요"
	if p.bandages < 2:
		return "피를 막을 붕대가 두 개는 있어야 해요"
	if p.vehicle != null or p.level != 0 or p.is_busy():
		return "여기서는 할 수 없어요"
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
	p.message.emit("이를 악물고 %s에 날을 대요" % Body.PARTS[part]["name"])


func cut_off(part: String) -> void:
	p.bandages -= 2
	for id: String in CUTS[part]:
		p.wounds.erase(id)
		missing[id] = ""
	p.wounds[part] = {"kind": "deep", "sev": 70.0, "bleed": 0.12, "band": true, "stump": true}
	if randf() < 0.3:
		p.wounds[part]["germ"] = 1.0
	p.health = maxf(6.0, p.health - (20.0 if dull > 0.0 else 38.0))
	p.stamina = 0.0
	p.exhausted = true
	p.hurt_flash = 0.3
	Sfx.play("hurt", p.position)
	p.world.make_noise(p.position, 130.0 if dull > 0.0 else 380.0)
	p.get_tree().call_group("fx_shake", "shake", 9.0)
	p.get_tree().call_group("fx_view", "burst", p.position, p.lift, Color("8a1410"), 16)
	p.drop_unholdable()
	# 병이 아직 거기에만 있었으면 같이 떨어져 나가요.
	var note := "잘라 냈어요. 다 끝났어요"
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
				return "상처가 더 아물어야 달 수 있어요"
			missing[part] = id
			p.add_item(id, -1)
			return "%s 단단히 묶었어요" % Items.ko(Items.LIST[id]["name"], "을를")
	return "달 자리가 없어요"


# ---------------------------------------------------------------- 약

func use(id: String) -> String:
	match id:
		"disinfect":
			return clean("")
		"hook", "peg":
			return attach(id)
		"thermometer":
			return _temperature()
		"antibiotic":
			anti = ANTI_TIME
		"painkiller":
			dull = DULL_TIME
		"booster":
			if infected:
				antibody = minf(100.0, antibody + 14.0)
			shield = maxf(shield, 600.0)
		"shield":
			shield = SHIELD_TIME
		"cure":
			if infected:
				virus = maxf(1.0, virus - 60.0)
				antibody = minf(100.0, antibody + 45.0)
			else:
				shield = SHIELD_TIME * 2.0
		_:
			return ""
	p.add_item(id, -1)
	Sfx.play("pickup")
	return {"antibiotic": "항생제를 삼켰어요", "painkiller": "아픈 데가 멀어지는 것 같아요", "booster": "쓴 약을 삼켰어요",
		"shield": "예방약을 먹었어요", "cure": "주사기를 허벅지에 꽂았어요. 온몸이 불에 덴 듯 뜨거워요"}[id]


## 상처를 소독해요. part가 비어 있으면 가장 많이 곪은 곳부터
func clean(part: String) -> String:
	if part == "":
		var worst := 0.0
		for id: String in p.wounds:
			if p.wounds[id].get("germ", 0.0) > worst:
				worst = p.wounds[id]["germ"]
				part = id
	if not p.wounds.has(part) or p.wounds[part]["kind"] == "bruise":
		return "소독할 상처가 없어요"
	if p.stuff.get("disinfect", 0) <= 0:
		return "소독약이 없어요"
	p.add_item("disinfect", -1)
	p.wounds[part].erase("germ")
	Sfx.play("pickup")
	return "%s 소독했어요. 눈물이 핑 돌아요" % Items.ko(Body.PARTS[part]["name"], "을를")


func _temperature() -> String:
	var t := 36.5 + (virus / 100.0 * 4.4 if infected else 0.0) + minf(1.4, festering() / 70.0)
	return "%d도 %d부. %s" % [int(t), int(fmod(t, 1.0) * 10.0), "열은 없어요" if t < 37.2 else ("미열이 있어요" if t < 38.0 else ("열이 높아요" if t < 39.5 else "펄펄 끓어요"))]


## 가장 많이 곪은 상처의 정도 0 ~ 100
func festering() -> float:
	var worst := 0.0
	for id: String in p.wounds:
		worst = maxf(worst, p.wounds[id].get("germ", 0.0))
	return worst


## 스태미나가 도는 정도 (1 = 멀쩡함)
func vigor() -> float:
	return 1.0 - (0.45 * virus / 100.0 if infected else 0.0) - 0.15 * clampf((festering() - 40.0) / 60.0, 0.0, 1.0)


func moods(out: Array) -> void:
	var g := festering()
	if g > 30.0:
		out.append(["germ", 1 if g < 60.0 else 2, "상처가 욱신거려요" if g < 60.0 else "상처가 곪아서 열이 나요"])
	if infected and virus > 10.0:
		out.append(["fever", 1 if virus < 35.0 else (2 if virus < 70.0 else 3),
			"몸이 으슬으슬해요" if virus < 35.0 else ("열이 오르고 기침이 나요" if virus < 70.0 else "정신이 흐릿해요. 배가 고픈데 음식 생각은 없어요")])


func to_save() -> Dictionary:
	return {"infected": infected, "virus": virus, "antibody": antibody, "beaten": beaten,
		"shield": shield, "anti": anti, "dull": dull, "missing": missing}


func from_save(d: Dictionary) -> void:
	reset()
	infected = bool(d.get("infected", false))
	virus = float(d.get("virus", 0.0))
	antibody = float(d.get("antibody", 0.0))
	beaten = int(d.get("beaten", 0))
	shield = float(d.get("shield", 0.0))
	anti = float(d.get("anti", 0.0))
	dull = float(d.get("dull", 0.0))
	for part: String in d.get("missing", {}):
		if Body.PARTS.has(part):
			missing[part] = String(d["missing"][part])
