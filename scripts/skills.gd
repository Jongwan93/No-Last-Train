class_name Skills
extends RefCounted
## 기술 트리. 다섯 갈래가 있고, 그 갈래에 해당하는 행동을 할수록 경험치가 쌓여요.
## 레벨이 오르면 그 갈래의 기술 포인트를 하나 받아서, 그 갈래의 기술을 배워요.
## 프리러닝 기술은 player.gd의 SKILLS에 있고(동작 자체가 달라져서), 나머지 넷은 아래 표에 있어요.
## need = 필요한 레벨, perks = 배우면 생기는 효과 (특성과 같은 방식으로 합쳐져요)

const ORDER: Array[String] = ["freerun", "combat", "stealth", "engineer", "trade"]

const TREES := {
	"freerun": {"name": "프리러닝", "how": "울타리 넘기, 계단 뛰기, 옥상 사이 건너기를 할수록 오른다"},
	"combat": {"name": "전투", "how": "때리고, 밀치고, 쏴서 맞힐수록 오른다", "skills": [
		{"id": "heavy_blow", "name": "강타", "need": 1, "desc": "근접 피해 +20%", "perks": {"melee_damage": 1.2}},
		{"id": "tough", "name": "버티기", "need": 1, "desc": "받는 피해 -10%", "perks": {"damage_taken": 0.9}},
		{"id": "flurry", "name": "연속 공격", "need": 2, "desc": "근접 무기를 20% 더 빨리 휘두른다", "perks": {"melee_cooldown": 0.8}},
		{"id": "weak_point", "name": "급소", "need": 3, "desc": "근접 공격이 15% 확률로 두 배 피해", "perks": {"crit": 0.15}},
		{"id": "steady_aim", "name": "사격 자세", "need": 4, "desc": "총알이 덜 퍼지고 재장전이 25% 빠르다", "perks": {"gun_spread": 0.5, "reload_time": 0.75}},
	]},
	"stealth": {"name": "은신", "how": "좀비 가까이를 들키지 않고 걸어 지나가거나, 상자를 뒤질수록 오른다", "skills": [
		{"id": "soft_feet", "name": "조용한 발", "need": 1, "desc": "발소리 -30%", "perks": {"step_noise": 0.7}},
		{"id": "soft_hands", "name": "조용한 손", "need": 1, "desc": "뒤지고 짓는 소리 절반", "perks": {"search_noise": 0.5, "build_noise": 0.5}},
		{"id": "shadow", "name": "그림자", "need": 2, "desc": "좀비가 나를 알아보는 거리 -20%", "perks": {"seen_range": 0.8}},
		{"id": "backstab", "name": "뒤치기", "need": 3, "desc": "나를 못 본 좀비에게 근접 피해 3배", "perks": {"backstab": 3.0}},
		{"id": "night_eyes", "name": "밤눈", "need": 4, "desc": "밤에 보이는 범위 +50%", "perks": {"lamp": 1.5}},
	]},
	"engineer": {"name": "공학", "how": "짓고, 만들고, 작업대가 자동 가공할수록 오른다", "skills": [
		{"id": "solid_wall", "name": "튼튼한 벽", "need": 1, "desc": "바리케이드 내구도 +40%", "perks": {"barricade_hp": 1.4}},
		{"id": "trap_maker", "name": "덫 장인", "need": 1, "desc": "덫을 두 번 더 쓸 수 있다", "perks": {"trap_uses": 2.0}},
		{"id": "fast_line", "name": "빠른 가공", "need": 2, "desc": "작업대 자동 가공 25% 빨라짐", "perks": {"auto_craft": 0.75}},
		{"id": "railcar", "name": "궤도차", "need": 2, "desc": "땅속 선로를 달리는 수동 궤도차를 만들고 고칠 줄 안다", "perks": {}},
		{"id": "muffler", "name": "방음", "need": 3, "desc": "발전기 소음 -30%", "perks": {"gen_noise": 0.7}},
		{"id": "recycler", "name": "재활용 달인", "need": 4, "desc": "손 제작 때 고철 1개만 쓰고, 시설을 철거하면 판자를 전부 돌려받는다", "perks": {"part_cost": 1.0, "refund": 1.0}},
	]},
	"trade": {"name": "장사", "how": "상인에게 팔고, 의뢰를 채우고, 내 가게에서 팔릴수록 오른다", "skills": [
		{"id": "bargain", "name": "흥정", "need": 1, "desc": "상인과의 거래 값이 8% 유리하다", "perks": {"haggle": 0.08}},
		{"id": "regulars", "name": "단골", "need": 1, "desc": "내 가게에서 팔 때마다 평판 +1 더", "perks": {"rep_gain": 1.0}},
		{"id": "display", "name": "진열 솜씨", "need": 2, "desc": "손님이 한 번에 하나 더 산다", "perks": {"buy_max": 1.0}},
		{"id": "word_of_mouth", "name": "입소문", "need": 3, "desc": "손님이 25% 더 자주 온다", "perks": {"customer_rate": 0.75}},
		{"id": "strongbox", "name": "튼튼한 금고", "need": 4, "desc": "약탈자가 터는 데 두 배 걸리고, 원한이 절반만 쌓인다", "perks": {"loot_time": 2.0, "grudge": 0.5}},
	]},
}


## 그 갈래의 기술 목록
static func list(tree: String) -> Array:
	if tree == "freerun":
		return Player.SKILLS
	return TREES[tree]["skills"]


## 배운 기술들의 효과 목록 (프리러닝 기술은 효과표가 없어요)
static func perks_of(learned: Dictionary) -> Array:
	var out: Array = []
	for tree: String in TREES:
		if tree == "freerun":
			continue
		for s: Dictionary in TREES[tree]["skills"]:
			if learned.has(s["id"]):
				out.append(s["perks"])
	return out
