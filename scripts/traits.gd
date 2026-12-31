class_name Traits
extends RefCounted
## 특성 목록. 직업마다 특성 두 개를 갖고 시작해요.
## perks = 능력에 걸리는 효과. 여러 특성의 효과는 합쳐져요 (merge).
## 특성을 고치거나 늘리려면 이 표만 바꾸면 돼요.

const LIST := {
	"sturdy": {"name": "강골", "desc": "최대 체력 +20. 덩치에게 맞아도 웬만해선 안 넘어진다", "perks": {"health_add": 20.0, "knock": 0.3}},
	"strong_arms": {"name": "팔 힘", "desc": "들 수 있는 무게 +4kg", "perks": {"carry_add": 4.0}},
	"marksman": {"name": "사격 훈련", "desc": "총 피해 +15%", "perks": {"gun_damage": 1.15}},
	"quick_reload": {"name": "빠른 장전", "desc": "재장전 시간 -30%", "perks": {"reload_time": 0.7}},
	"brawler": {"name": "근접전 훈련", "desc": "근접 피해 +15%. 넘어져도 금방 일어난다", "perks": {"melee_damage": 1.15, "knock": 0.7, "get_up": 0.6}},
	"knife_hand": {"name": "칼 다루기", "desc": "근접 피해 +10%", "perks": {"melee_damage": 1.1}},
	"endurance": {"name": "지구력", "desc": "최대 스태미나 +15", "perks": {"stamina_add": 15.0}},
	"first_aid": {"name": "응급 처치", "desc": "붕대 회복량 2배", "perks": {"bandage": 2.0}},
	"fast_healer": {"name": "빠른 회복", "desc": "안전 구역에서 회복 2.5배", "perks": {"zone_regen": 2.5}},
	"woodwork": {"name": "목공", "desc": "바리케이드 내구도 +50%", "perks": {"barricade_hp": 1.5}},
	"quiet_hands": {"name": "조용한 시공", "desc": "짓고 부술 때 나는 소리 절반", "perks": {"build_noise": 0.5}},
	"tool_care": {"name": "연장 관리", "desc": "근접 무기 내구도 2배", "perks": {"durability": 2.0}},
	"porter": {"name": "짐꾼", "desc": "들 수 있는 무게 +5kg", "perks": {"carry_add": 5.0}},
	"big_pack": {"name": "큰 배낭", "desc": "들 수 있는 무게 +10kg", "perks": {"carry_add": 10.0}},
	"scrap_eye": {"name": "고철 감별", "desc": "손으로 부품을 만들 때 고철 1개만 쓴다", "perks": {"part_cost": 1.0}},
	"machinist": {"name": "기계 손질", "desc": "작업대 자동 가공 25% 빨라짐", "perks": {"auto_craft": 0.75}},
	"quiet_engine": {"name": "조용한 기계", "desc": "발전기 소음 -40%", "perks": {"gen_noise": 0.6}},
	"wiring": {"name": "배선 요령", "desc": "발전기 전기가 3칸 더 멀리 닿는다", "perks": {"power_range": 3.0}},
	"good_cook": {"name": "손맛", "desc": "음식 효과가 2배 오래간다", "perks": {"food_boost": 2.0}},
	"green_thumb": {"name": "농사꾼 손", "desc": "텃밭 수확 +1", "perks": {"garden_bonus": 1.0}},
	"long_runner": {"name": "오래달리기", "desc": "달릴 때 스태미나 소모 -20%", "perks": {"sprint_drain": 0.8}},
	"fast_feet": {"name": "빠른 발", "desc": "달리기 속도 +10%. 달리면서 넘어도 발이 걸리지 않는다", "perks": {"sprint_speed": 1.1, "trip": 0.0}},
	"quick_hands": {"name": "빠른 손", "desc": "상자 뒤지는 시간 절반", "perks": {"search_time": 0.5}},
	"sharp_eye": {"name": "눈썰미", "desc": "상자 뒤지는 시간 -20%", "perks": {"search_time": 0.8}},
	"soft_step": {"name": "살금살금", "desc": "발소리 -40%. 발이 절반만 걸린다", "perks": {"step_noise": 0.6, "trip": 0.5}},
	"haggler": {"name": "흥정", "desc": "상인과의 거래 값이 10% 유리하다", "perks": {"haggle": 0.1}},
	"friendly": {"name": "붙임성", "desc": "내 가게 평판 +15로 시작", "perks": {"rep_add": 15.0}},
	"trapper": {"name": "덫 놓기", "desc": "덫을 두 번 더 쓸 수 있다", "perks": {"trap_uses": 2.0}},
	"bouncer": {"name": "몸싸움", "desc": "밀치기 스태미나 절반, 밀리는 거리 +50%. 떠밀려도 넘어지지 않는다", "perks": {"shove_cost": 0.5, "shove_push": 1.5, "knock": 0.0}},
	"quick_learner": {"name": "빠른 습득", "desc": "프리러닝 경험치 +40%", "perks": {"xp": 1.4}},
	# 살면서 붙는 것들 (habits.gd)
	"hardened": {"name": "굳은살", "desc": "근접 피해 +8%", "perks": {"melee_damage": 1.08}},
	"numb": {"name": "무덤덤", "desc": "쫓겨도 덜 떨린다", "perks": {"panic": 0.6}},
	"lungs": {"name": "트인 숨", "desc": "달릴 때 스태미나 소모 -12%", "perks": {"sprint_drain": 0.88}},
	"scavenger": {"name": "뒤지는 손", "desc": "뒤지는 시간 -20%", "perks": {"search_time": 0.8}},
	"scarred": {"name": "흉터투성이", "desc": "받는 피해 -7%", "perks": {"damage_taken": 0.93}},
	"iron_belly": {"name": "무쇠 위장", "desc": "배탈이 절반만 난다", "perks": {"belly": 0.5}},
	"musician": {"name": "가락", "desc": "연주가 마음을 더 풀어 준다", "perks": {"music": 1.6}},
	"drinker": {"name": "술 생각", "desc": "마음이 더 빨리 가라앉는다", "perks": {"gloom": 1.25}},
	"downcast": {"name": "의기소침", "desc": "마음이 더 빨리 가라앉는다", "perks": {"gloom": 1.3}},
	"jumpy": {"name": "겁", "desc": "쫓기면 더 떨린다", "perks": {"panic": 1.35}},
	"limber": {"name": "유연한 몸", "desc": "프리러닝 레벨 2와 기술 포인트 2로 시작. 달리면서 넘어도 발이 걸리지 않고, 넘어지면 바로 일어난다", "perks": {"trip": 0.0, "get_up": 0.5}},
}

## 더해서 합치는 효과들. 나머지는 곱해요 (part_cost는 더 작은 쪽).
const ADDITIVE: Array[String] = ["health_add", "stamina_add", "carry_add", "rep_add", "haggle", "garden_bonus",
	"power_range", "trap_uses", "rep_gain", "buy_max", "refund", "pipe_add", "pick", "meat_add", "forage",
	"gun_pierce", "med_save", "herbal", "map_rim", "map_extra", "scout", "learn_echo", "point_luck",
	"log_add", "plank_add", "bundle_add"]


## 여러 특성의 효과를 하나로 합쳐요. extra = 배운 기술들의 효과 (skills.gd)
static func merge(ids: Array, extra: Array = []) -> Dictionary:
	var all: Array = []
	for id: String in ids:
		if LIST.has(id):
			all.append(LIST[id]["perks"])
	all.append_array(extra)
	var out := {}
	for perks: Dictionary in all:
		for key: String in perks:
			var v: float = perks[key]
			if not out.has(key):
				out[key] = v
			elif key in ADDITIVE:
				out[key] += v
			elif key == "part_cost":
				out[key] = minf(out[key], v)
			else:
				out[key] *= v
	return out


## "이름: 설명" 줄들
static func describe(ids: Array) -> Array[String]:
	var lines: Array[String] = []
	for id: String in ids:
		if LIST.has(id):
			lines.append("· %s: %s" % [LIST[id]["name"], LIST[id]["desc"]])
	return lines
