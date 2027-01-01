class_name Skills
extends RefCounted
## 기술 트리. 열세 갈래가 있고, 그 갈래에 해당하는 행동을 할수록 경험치가 쌓여요.
## 레벨이 오르면 그 갈래의 기술 포인트를 하나 받아서, 그 갈래의 기술을 배워요.
## 도검과 도끼는 두 길이 한 손과 두 손이고, 의술은 살리는 손과 끊는 손이에요. 길마다 줄(lanes)이 둘씩 있어서, 고른 길 안에서는 두 줄을 다 배울 수 있어요
## need = 필요한 레벨, perks = 배우면 생기는 효과 (특성과 같은 방식으로 합쳐져요)
## but = 아주 센 기술에 붙는 대가. 그 대가도 perks에 들어 있어요
## "blade.dmg"처럼 점이 있는 효과는 그 갈래의 무기를 들었을 때만 들어요 (player.gd의 arm_f, melee.gd)
## 갈래마다 밑동(skills)이 있고, 레벨 5부터 두 길(paths)로 갈라져요. 한 길에 들어서면 다른 길은 닫혀요.
## 들어선 길을 끝내고 레벨 BOTH가 되면 다른 길도 걸을 수 있어요. 길의 기술은 앞의 것부터 차례로 배워요.
## 어느 직업이든 모든 갈래를 배울 수 있어요. 직업은 시작할 때의 특성과 물건만 달라요.
## 프리러닝의 밑동은 player.gd의 SKILLS에 있어요 (동작 자체가 달라져서 효과표가 없어요). 그림은 glyphs.gd

const ORDER: Array[String] = ["freerun", "might", "stealth", "engineer", "trade", "life", "medic", "mind", "blade", "spear", "blunt", "axe", "gun"]
const ARMS: Array[String] = ["blade", "spear", "blunt", "axe"]      # 근접 무기의 갈래
const BOTH := 12                  # 다른 길까지 열리는 레벨
const HEIRS := {"might": "combat", "gun": "combat", "medic": "life"}      # 예전에 한 갈래였던 것 → 그때의 이름

const TREES := {
	"freerun": {"name": "프리러닝", "how": "울타리 넘기, 계단 뛰기, 옥상 사이 건너기를 할수록 오른다", "paths": [
		{"name": "내달리는 길", "note": "멈추지 않고 달리는 사람이 된다", "skills": [
			{"id": "swift", "name": "가벼운 발", "need": 5, "desc": "달리기 속도 +8%", "perks": {"sprint_speed": 1.08}},
			{"id": "deep_breath", "name": "깊은 숨", "need": 7, "desc": "달릴 때 스태미나 소모 -25%", "perks": {"sprint_drain": 0.75}},
			{"id": "unstoppable", "name": "멈추지 않는 발", "need": 9, "desc": "달리면서 넘어도 발이 걸리지 않고, 최대 스태미나 +20", "perks": {"trip": 0.0, "stamina_add": 20.0}},
		]},
		{"name": "지붕 위의 길", "note": "땅보다 옥상이 편한 사람이 된다", "skills": [
			{"id": "cat_land", "name": "고양이 착지", "need": 5, "desc": "높은 데서 떨어져도 40% 덜 다친다", "perks": {"fall": 0.6}},
			{"id": "high_pipe", "name": "높은 배관", "need": 7, "desc": "5층짜리 옥상에서도 배관을 타고 내려온다", "perks": {"pipe_add": 2.0}},
			{"id": "rigger", "name": "줄 다루기", "need": 9, "desc": "짚라인을 부품 1개와 고철 1개로 걸고, 줄을 탈 때 스태미나를 절반만 쓴다", "perks": {"zip_cost": 0.5}},
		]},
	]},
	"might": {"name": "근력", "how": "맨손으로 치고, 밀치고, 무기로 맞힐수록 오른다. 근력이 셀수록 통나무를 많이 멘다", "skills": [
		{"id": "tough", "name": "버티기", "need": 1, "desc": "받는 피해 -10%", "perks": {"damage_taken": 0.9}},
		{"id": "strong_back", "name": "짐 지는 등", "need": 1, "desc": "들 수 있는 무게 +5kg", "perks": {"carry_add": 5.0}},
		{"id": "stout_legs", "name": "두꺼운 허벅지", "need": 2, "desc": "최대 스태미나 +15", "perks": {"stamina_add": 15.0}},
		{"id": "bare_fist", "name": "맨주먹", "need": 3, "desc": "맨손 피해가 두 배 반이 된다", "perks": {"fist": 2.5}},
		{"id": "sure_feet", "name": "무너지지 않는 다리", "need": 4, "desc": "넘어져도 두 배 빨리 일어난다", "perks": {"get_up": 0.5}},
	], "paths": [
		{"name": "몸으로 버티는 길", "note": "코앞에서 맞붙어 이긴다", "skills": [
			{"id": "thick_skin", "name": "맷집", "need": 5, "desc": "받는 피해 -12%, 떠밀려도 절반만 넘어진다", "perks": {"damage_taken": 0.88, "knock": 0.5}},
			{"id": "iron_body", "name": "무쇠 몸", "need": 7, "desc": "최대 체력 +20", "perks": {"health_add": 20.0}},
			{"id": "last_stand", "name": "쓰러지지 않는 몸", "need": 9, "desc": "체력이 30% 아래로 떨어지면 받는 피해가 절반이 된다", "perks": {"last_stand": 0.5}},
		]},
		{"name": "밀어붙이는 길", "note": "여럿이 몰려와도 물러서지 않는다", "skills": [
			{"id": "push_off", "name": "밀어내기", "need": 5, "desc": "밀치기 스태미나 -40%, 밀리는 거리 +40%", "perks": {"shove_cost": 0.6, "shove_push": 1.4}},
			{"id": "iron_arm", "name": "지치지 않는 팔", "need": 7, "desc": "어떤 근접 무기를 휘두르든 스태미나 소모 -35%", "perks": {"melee_stamina": 0.65}},
			{"id": "ram", "name": "들이받기", "need": 9, "desc": "밀쳐진 놈이 둘에 한 번은 나자빠진다", "perks": {"shove_fell": 0.5}},
		]},
	]},
	"gun": {"name": "사격", "how": "총과 활로 맞힐수록 오르고, 오를수록 손이 덜 떨린다", "skills": [
		{"id": "steady_aim", "name": "사격 자세", "need": 1, "desc": "총알과 화살이 30% 덜 퍼진다", "perks": {"gun_spread": 0.7}},
		{"id": "fast_mag", "name": "빠른 탄창", "need": 1, "desc": "재장전이 20% 빠르다", "perks": {"reload_time": 0.8}},
		{"id": "ammo_eye", "name": "탄약 찾는 눈", "need": 2, "desc": "뒤져서 찾는 총알이 30% 더 많다", "perks": {"ammo_find": 1.3}},
		{"id": "steady_wrist", "name": "단단한 손목", "need": 3, "desc": "쏠 때 튀는 힘 -25%", "perks": {"recoil": 0.75}},
		{"id": "walk_shot", "name": "걸으며 쏘기", "need": 4, "desc": "움직이면서 쏴도 절반만 흔들린다", "perks": {"sway": 0.5}},
	], "paths": [
		{"name": "총잡이의 길", "note": "한 발도 허투루 쏘지 않는다", "skills": [
			{"id": "snap_shot", "name": "빠른 손", "need": 5, "desc": "재장전이 20% 빠르고 총알이 덜 퍼진다", "perks": {"reload_time": 0.8, "gun_spread": 0.85}},
			{"id": "hard_hit", "name": "묵직한 한 발", "need": 7, "desc": "총 피해 +20%", "perks": {"gun_damage": 1.2}},
			{"id": "cold_hand", "name": "차가운 손", "need": 9, "desc": "총 피해 +15%, 쫓겨도 덜 떨리고 총알이 훨씬 덜 퍼진다", "perks": {"gun_damage": 1.15, "panic": 0.6, "gun_spread": 0.7}},
		]},
		{"name": "명사수의 길", "note": "멀리서, 들키기 전에 맞힌다", "skills": [
			{"id": "far_eye", "name": "먼 데를 보는 눈", "need": 5, "desc": "총과 활이 25% 더 멀리 닿고, 조준이 25% 빨리 잡힌다", "perks": {"gun_range": 1.25, "aim_time": 0.75}},
			{"id": "punch_through", "name": "꿰뚫기", "need": 7, "desc": "총알과 화살이 하나를 더 꿰뚫는다", "perks": {"gun_pierce": 1.0}},
			{"id": "first_round", "name": "첫 발", "need": 9, "desc": "나를 못 본 놈에게 총과 활 피해 +60%", "perks": {"gun_unseen": 1.6}},
		]},
	]},
	"stealth": {"name": "은신", "how": "좀비 가까이를 들키지 않고 걸어 지나가거나, 상자를 뒤질수록 오른다", "skills": [
		{"id": "soft_feet", "name": "조용한 발", "need": 1, "desc": "발소리 -30%", "perks": {"step_noise": 0.7}},
		{"id": "soft_hands", "name": "조용한 손", "need": 1, "desc": "뒤지고 짓는 소리 절반", "perks": {"search_noise": 0.5, "build_noise": 0.5}},
		{"id": "shadow", "name": "그림자", "need": 2, "desc": "좀비가 나를 알아보는 거리 -20%", "perks": {"seen_range": 0.8}},
		{"id": "backstab", "name": "뒤치기", "need": 3, "desc": "나를 못 본 좀비에게 근접 피해 3배", "perks": {"backstab": 3.0}},
		{"id": "night_eyes", "name": "밤눈", "need": 4, "desc": "밤에 보이는 범위 +50%", "perks": {"lamp": 1.5}},
	], "paths": [
		{"name": "없는 사람의 길", "note": "아무도 내가 다녀간 줄 모른다", "skills": [
			{"id": "fade", "name": "스며들기", "need": 5, "desc": "좀비와 짐승이 나를 알아보는 거리 -15%", "perks": {"seen_range": 0.85}},
			{"id": "feather", "name": "깃털 걸음", "need": 7, "desc": "발소리 -40%", "perks": {"step_noise": 0.6}},
			{"id": "nimble", "name": "날랜 손끝", "need": 9, "desc": "뒤지는 시간 -30%, 잠긴 것을 딸 때 손끝이 훨씬 너그럽다", "perks": {"search_time": 0.7, "pick": 2.5}},
		]},
		{"name": "숨은 사냥꾼의 길", "note": "들키기 전에 끝낸다", "skills": [
			{"id": "far_throw", "name": "멀리 던지기", "need": 5, "desc": "소리 나는 것과 불붙는 것을 40% 더 멀리 던진다", "perks": {"throw": 1.4}},
			{"id": "choke", "name": "숨통 끊기", "need": 7, "desc": "나를 못 본 놈을 때리는 소리가 거의 안 난다", "perks": {"sneak_hit": 0.25}},
			{"id": "night_lord", "name": "밤의 주인", "need": 9, "desc": "뒤치기 피해 +40%, 밤에 보이는 범위 +30%", "perks": {"backstab": 1.4, "lamp": 1.3}},
		]},
	]},
	"engineer": {"name": "공학", "how": "짓고, 만들고, 작업대가 자동 가공할수록 오른다", "skills": [
		{"id": "solid_wall", "name": "튼튼한 벽", "need": 1, "desc": "바리케이드 내구도 +40%", "perks": {"barricade_hp": 1.4}},
		{"id": "trap_maker", "name": "덫 장인", "need": 1, "desc": "덫을 두 번 더 쓸 수 있다", "perks": {"trap_uses": 2.0}},
		{"id": "fast_line", "name": "빠른 가공", "need": 2, "desc": "작업대 자동 가공 25% 빨라짐", "perks": {"auto_craft": 0.75}},
		{"id": "railcar", "name": "궤도차", "need": 2, "desc": "땅속 선로를 달리는 수동 궤도차를 만들고 고칠 줄 안다", "perks": {}},
		{"id": "muffler", "name": "방음", "need": 3, "desc": "발전기 소음 -30%", "perks": {"gen_noise": 0.7}},
		{"id": "recycler", "name": "재활용 달인", "need": 4, "desc": "손 제작 때 고철 1개만 쓰고, 시설을 철거하면 판자를 전부 돌려받는다", "perks": {"part_cost": 1.0, "refund": 1.0}},
	], "paths": [
		{"name": "성벽을 쌓는 길", "note": "무너지지 않는 집을 짓는다", "skills": [
			{"id": "fast_build", "name": "빠른 손놀림", "need": 5, "desc": "벽과 함정을 40% 빨리 세운다", "perks": {"build_time": 0.6}},
			{"id": "double_wall", "name": "겹벽", "need": 7, "desc": "바리케이드 내구도 +50%", "perks": {"barricade_hp": 1.5}},
			{"id": "endless_trap", "name": "질긴 덫", "need": 9, "desc": "덫을 네 번 더 쓸 수 있다", "perks": {"trap_uses": 4.0}},
		]},
		{"name": "기계를 부리는 길", "note": "기계가 대신 일하게 한다", "skills": [
			{"id": "long_wire", "name": "긴 배선", "need": 5, "desc": "발전기 전기가 4칸 더 멀리 닿는다", "perks": {"power_range": 4.0}},
			{"id": "night_shift", "name": "쉬지 않는 작업대", "need": 7, "desc": "작업대 자동 가공 30% 빨라짐, 발전기 소음 -20%", "perks": {"auto_craft": 0.7, "gen_noise": 0.8}},
			{"id": "car_doctor", "name": "차 의사", "need": 9, "desc": "탈것을 고칠 때 부품 하나로 두 배를 고친다", "perks": {"car_fix": 2.0}},
		]},
	]},
	"trade": {"name": "장사", "how": "상인에게 팔고, 의뢰를 채우고, 내 가게에서 팔릴수록 오른다", "skills": [
		{"id": "bargain", "name": "흥정", "need": 1, "desc": "상인과의 거래 값이 8% 유리하다", "perks": {"haggle": 0.08}},
		{"id": "regulars", "name": "단골", "need": 1, "desc": "내 가게에서 팔 때마다 평판 +1 더", "perks": {"rep_gain": 1.0}},
		{"id": "display", "name": "진열 솜씨", "need": 2, "desc": "손님이 한 번에 하나 더 산다", "perks": {"buy_max": 1.0}},
		{"id": "word_of_mouth", "name": "입소문", "need": 3, "desc": "손님이 25% 더 자주 온다", "perks": {"customer_rate": 0.75}},
		{"id": "strongbox", "name": "튼튼한 금고", "need": 4, "desc": "약탈자가 터는 데 두 배 걸리고, 원한이 절반만 쌓인다", "perks": {"loot_time": 2.0, "grudge": 0.5}},
	], "paths": [
		{"name": "발로 뛰는 길", "note": "거점을 돌며 이문을 남긴다", "skills": [
			{"id": "smooth_talk", "name": "매끄러운 말", "need": 5, "desc": "상인과의 거래 값이 7% 유리하다", "perks": {"haggle": 0.07}},
			{"id": "top_pay", "name": "이름값", "need": 7, "desc": "의뢰 보수 +30%", "perks": {"bounty": 1.3}},
			{"id": "broker", "name": "큰손", "need": 9, "desc": "상인과의 거래 값이 10% 더 유리하다", "perks": {"haggle": 0.1}},
		]},
		{"name": "가게를 키우는 길", "note": "앉아서 손님을 부른다", "skills": [
			{"id": "big_spender", "name": "덤 얹기", "need": 5, "desc": "손님이 한 번에 하나 더 산다", "perks": {"buy_max": 1.0}},
			{"id": "famous", "name": "소문난 집", "need": 7, "desc": "손님이 25% 더 자주 온다", "perks": {"customer_rate": 0.75}},
			{"id": "old_shop", "name": "오래된 가게", "need": 9, "desc": "팔 때마다 평판 +1 더, 약탈자가 터는 데 두 배 걸린다", "perks": {"rep_gain": 1.0, "loot_time": 2.0}},
		]},
	]},
	"life": {"name": "생활", "how": "요리하고, 밭을 가꾸고, 짐승과 물고기를 잡을수록 오른다", "skills": [
		{"id": "warm_meal", "name": "따뜻한 밥", "need": 1, "desc": "음식이 30% 더 든든하고 오래간다", "perks": {"food_boost": 1.3}},
		{"id": "thrifty", "name": "적게 먹는 몸", "need": 1, "desc": "배가 20% 천천히 고프다", "perks": {"hunger": 0.8}},
		{"id": "soil", "name": "흙 보는 눈", "need": 2, "desc": "텃밭 수확 +1", "perks": {"garden_bonus": 1.0}},
		{"id": "carver", "name": "발라내기", "need": 3, "desc": "짐승을 손질할 때 고기가 하나 더 나온다", "perks": {"meat_add": 1.0}},
		{"id": "forager", "name": "나물꾼", "need": 4, "desc": "버섯과 나물, 약초를 하나 더 캔다", "perks": {"forage": 1.0}},
	], "paths": [
		{"name": "살림의 길", "note": "오래 머물 집을 가꾼다", "skills": [
			{"id": "big_harvest", "name": "풍년", "need": 5, "desc": "텃밭 수확 +2", "perks": {"garden_bonus": 2.0}},
			{"id": "feast", "name": "한 상 차림", "need": 7, "desc": "음식이 30% 더 든든하고, 배탈이 절반만 난다", "perks": {"food_boost": 1.3, "belly": 0.5}},
			{"id": "home_rest", "name": "집의 온기", "need": 9, "desc": "안전 구역에서 80% 더 빨리 낫고, 마음이 천천히 가라앉는다", "perks": {"zone_regen": 1.8, "gloom": 0.7}},
		]},
		{"name": "들사람의 길", "note": "집 없이도 살아남는다", "skills": [
			{"id": "dry_throat", "name": "물 아끼기", "need": 5, "desc": "목이 25% 천천히 마른다", "perks": {"thirst": 0.75}},
			{"id": "tracker", "name": "사냥꾼의 발", "need": 7, "desc": "짐승에게 30% 더 가까이 가도 들키지 않고, 고기를 하나 더 발라낸다", "perks": {"wary": 0.7, "meat_add": 1.0}},
			{"id": "hale", "name": "다부진 몸", "need": 9, "desc": "최대 체력 +20, 비에 30% 덜 젖는다", "perks": {"health_add": 20.0, "soak": 0.7}},
		]},
	]},
	"medic": {"name": "의술", "how": "붕대를 감고, 소독하고, 약을 쓰고, 남을 돌볼수록 오른다. 독을 달이고 급소를 노려도 오른다", "skills": [
		{"id": "clean_dress", "name": "깨끗한 매듭", "need": 1, "desc": "붕대가 30% 더 잘 듣는다", "perks": {"bandage": 1.3}},
		{"id": "stanch", "name": "지혈", "need": 1, "desc": "피가 40% 덜 난다", "perks": {"bleed": 0.6}},
		{"id": "saver", "name": "약 아끼기", "need": 2, "desc": "소독약과 먹는 약이 셋에 한 번은 줄지 않는다", "perks": {"med_save": 0.33}},
		{"id": "dosage", "name": "약 쓰는 법", "need": 3, "desc": "항생제, 진통제, 예방약이 50% 더 오래 듣는다", "perks": {"dose": 1.5}},
		{"id": "mend", "name": "새살", "need": 4, "desc": "상처가 30% 더 빨리 아문다", "perks": {"heal_speed": 1.3}},
	], "paths": [
		{"name": "살리는 손", "note": "찢어진 몸을 다시 붙이고 병과 싸운다", "lanes": ["봉합", "병"], "skills": [
			{"id": "field_medic", "name": "약손", "need": 5, "desc": "붕대가 40% 더 잘 듣고, 상처가 절반만 덧난다", "perks": {"bandage": 1.4, "germ": 0.5}},
			{"id": "steady_knife", "name": "흔들림 없는 칼", "need": 7, "desc": "팔다리를 잘라 낼 때 절반만 다치고, 상처가 20% 더 빨리 아문다", "perks": {"surgery": 0.5, "heal_speed": 1.2}},
			{"id": "life_hand", "name": "되살리는 손", "need": 9, "desc": "크게 다쳐도 체력이 더 높이 돌아오고, 상처가 40% 더 빨리 아문다", "perks": {"wound_cap": 0.6, "heal_speed": 1.4}},
			{"id": "immune", "name": "싸우는 피", "need": 5, "desc": "물린 뒤에 병과 싸우는 힘이 40% 더 빨리 자란다", "perks": {"antibody": 1.4}},
			{"id": "herbal", "name": "약초 처방", "need": 7, "desc": "찧은 약초가 소독약만큼 잘 듣고, 배탈이 절반만 난다", "perks": {"herbal": 1.0, "belly": 0.5}},
			{"id": "last_cure", "name": "병을 막는 몸", "need": 9, "desc": "물려도 병이 절반만 옮고, 감기에 절반만 걸린다", "perks": {"catch": 0.5, "cold": 0.5}},
		]},
		{"name": "끊는 손", "note": "몸을 아는 사람은 어디를 끊을지도 안다", "lanes": ["급소", "독"], "skills": [
			{"id": "vital_spot", "name": "급소 읽기", "need": 5, "desc": "나를 못 본 놈을 치면 50% 더 깊이 들어간다", "perks": {"backstab": 1.5}},
			{"id": "nerve_cut", "name": "신경 끊기", "need": 7, "desc": "나를 못 본 놈은 맞고 버텨도 4초 동안 굳는다. 거인에게는 안 듣는다", "perks": {"paralyze": 4.0}},
			{"id": "quiet_end", "name": "조용한 끝", "need": 9, "desc": "쓰러진 놈을 한 번에 끝낸다. 덩치와 거인은 버틴다", "but": "한 놈에 스태미나를 10씩 더 쓴다", "perks": {"mercy": 10.0}},
			{"id": "herb_poison", "name": "독 달이기", "need": 5, "desc": "독버섯이나 약초로 독약을 달인다. 날붙이나 화살에 바르면 맞은 놈이 8초 동안 앓는다", "perks": {"brew": 1.0}},
			{"id": "numbing", "name": "마비시키는 약", "need": 7, "desc": "독이 퍼진 좀비는 절반 빠르기로 걷는다", "perks": {"venom_slow": 0.5}},
			{"id": "heart_stop", "name": "심장 멎는 약", "need": 9, "desc": "나를 못 본 놈은 독이 퍼지면 3초 뒤에 쓰러진다. 덩치와 거인은 버틴다", "but": "독 한 병으로 절반만 바른다", "perks": {"heart_stop": 1.0, "venom_hits": 0.5}},
		]},
	]},
	"mind": {"name": "지능", "how": "책과 교본을 읽고, 쪽지와 지도를 줍고, 낯선 땅을 밟을수록 오른다", "skills": [
		{"id": "quick_study", "name": "빠른 이해", "need": 1, "desc": "모든 갈래의 경험치 +10%", "perks": {"learn": 1.1}},
		{"id": "map_sense", "name": "지도 읽기", "need": 1, "desc": "가진 지도마다 도시 둘레의 땅이 더 넓게 그려진다", "perks": {"map_rim": 6.0}},
		{"id": "fast_reader", "name": "빨리 읽기", "need": 2, "desc": "교본을 40% 빨리 읽는다", "perks": {"read_time": 0.6}},
		{"id": "book_sense", "name": "밑줄 긋기", "need": 3, "desc": "책에서 얻는 경험치 +50%", "perks": {"book_xp": 1.5}},
		{"id": "memory", "name": "좋은 기억력", "need": 4, "desc": "모든 갈래의 경험치 +10%", "perks": {"learn": 1.1}},
	], "paths": [
		{"name": "배우는 사람의 길", "note": "겪은 일을 모두 제 것으로 만든다", "skills": [
			{"id": "digest", "name": "곱씹기", "need": 5, "desc": "모든 갈래의 경험치 +15%", "perks": {"learn": 1.15}},
			{"id": "side_look", "name": "어깨너머", "need": 7, "desc": "다른 갈래에서 얻은 경험치의 15%만큼 지능도 오른다", "perks": {"learn_echo": 0.15}},
			{"id": "epiphany", "name": "깨달음", "need": 9, "desc": "레벨이 오를 때 넷에 한 번은 기술 포인트를 하나 더 얻는다", "perks": {"point_luck": 0.25}},
		]},
		{"name": "땅을 읽는 길", "note": "가 보지 않은 땅도 머릿속에 그린다", "skills": [
			{"id": "neighbor", "name": "이웃 고을", "need": 5, "desc": "지도를 주우면 가까운 도시 하나의 지도도 함께 그린다", "perks": {"map_extra": 1.0}},
			{"id": "far_sight", "name": "멀리 보는 눈", "need": 7, "desc": "걸어서 밝히는 땅이 훨씬 넓어진다", "perks": {"scout": 2.0}},
			{"id": "head_atlas", "name": "머릿속의 지도", "need": 9, "desc": "지도를 주우면 가까운 도시가 하나 더 그려지고, 가진 지도마다 둘레가 더 넓어진다", "perks": {"map_extra": 1.0, "map_rim": 8.0}},
		]},
	]},
	"blade": {"name": "도검", "how": "식칼, 마체테, 일본도 같은 칼로 베거나, 그 칼을 들고 방패로 막을수록 오른다", "skills": [
		{"id": "clean_cut", "name": "깨끗한 베기", "need": 1, "desc": "도검 피해 +20%", "perks": {"blade.dmg": 1.2}},
		{"id": "light_wrist", "name": "가벼운 손목", "need": 1, "desc": "도검을 15% 더 빨리 휘두른다", "perks": {"blade.time": 0.85}},
		{"id": "tendon", "name": "힘줄 끊기", "need": 2, "desc": "베인 놈이 3초 동안 30% 굼뜨다", "perks": {"blade.slow": 0.7}},
		{"id": "hush_blade", "name": "소리 없는 날", "need": 2, "desc": "도검으로 베는 소리가 절반만 난다", "perks": {"blade.noise": 0.5}},
		{"id": "whetting", "name": "날 세우는 버릇", "need": 3, "desc": "도검이 60% 더 오래간다", "perks": {"blade.wear": 0.625}},
		{"id": "fine_carving", "name": "칼잡이의 손질", "need": 4, "desc": "짐승을 손질할 때 고기가 하나 더 나온다", "perks": {"meat_add": 1.0}},
		{"id": "quick_draw", "name": "뽑아 베기", "need": 4, "desc": "달려들며 휘두른 첫 칼은 피해 +50%", "perks": {"blade.rush": 1.5}},
	], "paths": [
		{"name": "한손 도검", "note": "왼손이 남는다. 경찰 방패로 막고 베거나, 들키기 전에 끝낸다", "lanes": ["방패술", "암살"], "skills": [
			{"id": "gap_cut", "name": "방패 너머로 베기", "need": 5, "desc": "칼을 휘두르는 동안에도 든 방패가 그대로 앞을 막는다", "perks": {"blade1.cover": 1.0}},
			{"id": "deflect", "name": "흘려 막기", "need": 7, "desc": "방패로 막을 때 스태미나를 절반만 쓰고, 방패도 절반만 상한다", "perks": {"blade1.block_cost": 0.5, "blade1.block_wear": 0.5}},
			{"id": "riposte", "name": "받아치기", "need": 9, "desc": "막자마자 휘두른 칼은 피해가 두 배 반", "perks": {"blade1.riposte": 2.5}},
			{"id": "iron_curtain", "name": "철벽", "need": 11, "desc": "방패를 들고 있으면 앞에서 덤비는 것에 하나도 안 다친다", "but": "방패를 든 채로는 걸음 -30%", "perks": {"blade1.block_all": 1.0, "blade1.block_walk": 0.7}},
			{"id": "throat_cut", "name": "목 긋기", "need": 5, "desc": "나를 못 본 놈에게 한손 도검 피해 +80%", "perks": {"blade1.unseen": 1.8}},
			{"id": "stalk", "name": "스며드는 걸음", "need": 7, "desc": "한손 도검을 든 동안 좀비와 짐승이 나를 알아보는 거리 -15%", "perks": {"blade1.seen": 0.85}},
			{"id": "one_breath", "name": "한 호흡", "need": 9, "desc": "나를 못 본 놈을 한손 도검으로 베면 아무 소리도 안 난다", "perks": {"blade1.mute": 1.0}},
			{"id": "one_point", "name": "급소 하나", "need": 11, "desc": "나를 못 본 놈은 단칼에 쓰러진다. 덩치와 거인은 버틴다", "but": "나를 본 놈에게는 한손 도검 피해 -20%", "perks": {"blade1.assassin": 1.0, "blade1.seen_dmg": 0.8}},
		]},
		{"name": "두손 도검", "note": "일본도, 장검, 고철 대검. 쉬지 않고 몰아치거나, 한칼에 끝낸다", "lanes": ["연격", "일격"], "skills": [
			{"id": "cut_storm", "name": "몰아치기", "need": 5, "desc": "이어 맞힐수록 칼이 5%씩 빨라진다. 다섯 번까지 쌓인다", "perks": {"blade2.quicken": 0.05}},
			{"id": "blood_scent", "name": "피 냄새", "need": 7, "desc": "칼로 하나를 쓰러뜨릴 때마다 스태미나 +20", "perks": {"blade2.feast": 20.0}},
			{"id": "blade_dance", "name": "칼춤", "need": 9, "desc": "두손 도검을 30% 더 빨리 휘두르고 피해 +20%", "but": "두손 도검을 든 동안 받는 피해 +20%", "perks": {"blade2.time": 0.7, "blade2.dmg": 1.2, "blade2.taken": 1.2}},
			{"id": "thousand_cuts", "name": "천 번의 칼질", "need": 11, "desc": "이어 맞힐수록 피해가 8%씩 커진다. 다섯 번까지 쌓인다", "but": "헛치면 스태미나가 두 배로 든다", "perks": {"blade2.build": 0.08, "blade2.miss_cost": 2.0}},
			{"id": "deep_cut", "name": "깊이 베기", "need": 5, "desc": "덩치, 부푼 놈, 거인에게 두손 도검 피해 +40%", "perks": {"blade2.big": 1.4}},
			{"id": "cut_in_two", "name": "두 동강", "need": 7, "desc": "체력이 4분의 1 아래로 떨어진 놈은 그대로 끝난다. 거인은 버틴다", "perks": {"blade2.finish": 0.25}},
			{"id": "turn_aside", "name": "쳐내기", "need": 9, "desc": "마주 보고 있으면, 덤비는 놈을 먼저 베어 막아 낸다", "perks": {"blade2.wall": 1.0}},
			{"id": "one_stroke", "name": "일도양단", "need": 11, "desc": "두손 도검 피해가 두 배", "but": "35% 느리게 휘두른다", "perks": {"blade2.dmg": 2.0, "blade2.time": 1.35}},
		]},
	]},
	"spear": {"name": "창술", "how": "나무 창, 식칼 창, 마체테 창으로 찌를수록 오른다", "skills": [
		{"id": "long_thrust", "name": "긴 찌르기", "need": 1, "desc": "창이 15% 더 멀리 닿는다", "perks": {"spear.reach": 1.15}},
		{"id": "firm_stance", "name": "단단한 자세", "need": 1, "desc": "창 피해 +20%", "perks": {"spear.dmg": 1.2}},
		{"id": "oiled_shaft", "name": "자루 다듬기", "need": 2, "desc": "창이 60% 더 오래간다", "perks": {"spear.wear": 0.625}},
		{"id": "measure", "name": "간격 재기", "need": 2, "desc": "창끝이 겨우 닿는 거리에서 찌르면 피해 +30%", "perks": {"spear.tip": 1.3}},
		{"id": "pin_foot", "name": "발 묶기", "need": 3, "desc": "찔린 놈이 3초 동안 35% 굼뜨다", "perks": {"spear.slow": 0.65}},
		{"id": "light_thrust", "name": "힘 빼고 찌르기", "need": 4, "desc": "창을 찌를 때 스태미나 소모 -30%", "perks": {"spear.tire": 0.7}},
		{"id": "boar_spear", "name": "사냥 창", "need": 4, "desc": "짐승에게 창 피해 +60%", "perks": {"spear.beast": 1.6}},
	], "paths": [
		{"name": "꿰뚫는 길", "note": "한 번에 여럿을, 깊숙이", "skills": [
			{"id": "skewer", "name": "꼬챙이", "need": 5, "desc": "맞은 놈 바로 뒤에 선 놈까지 꿰뚫는다", "perks": {"spear.skewer": 1.5}},
			{"id": "deep_flesh", "name": "살 깊이", "need": 7, "desc": "덩치, 부푼 놈, 거인에게 창 피해 +40%", "perks": {"spear.big": 1.4}},
			{"id": "lunge", "name": "내지르기", "need": 9, "desc": "팔을 끝까지 뻗어 멀리 찌른다. 창 피해 +35%", "but": "창을 찌를 때 스태미나 소모 +40%", "perks": {"spear.dmg": 1.35, "spear.reach": 1.18, "spear.tire": 1.4}},
			{"id": "run_through", "name": "깊이 박기", "need": 11, "desc": "창 피해 +80%", "but": "열에 한 번은 창이 몸에 박혀 손을 떠난다. 다시 주워야 한다", "perks": {"spear.dmg": 1.8, "spear.stuck": 0.1}},
		]},
		{"name": "문지기의 길", "note": "아무도 이 앞을 지나지 못한다", "skills": [
			{"id": "brace", "name": "버티고 서기", "need": 5, "desc": "가만히 서서 찌르면 창 피해 +30%", "perks": {"spear.still": 1.3}},
			{"id": "tip_push", "name": "밀어내는 창끝", "need": 7, "desc": "찔린 놈이 뒤로 크게 밀려난다", "perks": {"spear.push": 28.0}},
			{"id": "doorman", "name": "문지기", "need": 9, "desc": "양옆이 막힌 좁은 데서 창을 들면 받는 피해 -40%", "but": "탁 트인 데서는 창 피해 -10%", "perks": {"spear.narrow": 0.6, "spear.open": 0.9}},
			{"id": "spear_wall", "name": "창벽", "need": 11, "desc": "창을 들고 마주 보고 있으면, 덤비는 놈을 먼저 찔러 막아 낸다", "but": "창을 든 동안 걸음 -12%", "perks": {"spear.wall": 1.0, "spear.walk": 0.88}},
		]},
	]},
	"blunt": {"name": "둔기", "how": "몽둥이, 방망이, 쇠파이프, 망치로 때릴수록 오른다", "skills": [
		{"id": "full_weight", "name": "무게 싣기", "need": 1, "desc": "둔기 피해 +20%", "perks": {"blunt.dmg": 1.2}},
		{"id": "firm_grip", "name": "단단히 쥐기", "need": 1, "desc": "둔기를 휘두를 때 스태미나 소모 -20%", "perks": {"blunt.tire": 0.8}},
		{"id": "ring_head", "name": "머리 울리기", "need": 2, "desc": "맞은 놈이 1초쯤 비틀거린다", "perks": {"blunt.daze": 1.0}},
		{"id": "tough_haft", "name": "안 부러지는 자루", "need": 2, "desc": "둔기가 60% 더 오래간다", "perks": {"blunt.wear": 0.625}},
		{"id": "knee_break", "name": "무릎 치기", "need": 3, "desc": "맞은 놈이 넷에 한 번은 나자빠진다", "perks": {"blunt.fell": 0.25}},
		{"id": "dent", "name": "우그러뜨리기", "need": 4, "desc": "방탄조끼와 철모가 둔기를 못 막는다", "perks": {"blunt.dent": 1.0}},
		{"id": "smith_hand", "name": "대장장이 손", "need": 4, "desc": "벽과 함정을 25% 빨리 세운다", "perks": {"build_time": 0.75}},
	], "paths": [
		{"name": "뼈 부수는 길", "note": "한 놈을 확실하게", "skills": [
			{"id": "bone_break", "name": "뼈 부수기", "need": 5, "desc": "덩치, 군인, 거인에게 둔기 피해 +40%", "perks": {"blunt.big": 1.4}},
			{"id": "home_run", "name": "장외 홈런", "need": 7, "desc": "숨이 가득 찼을 때 때리면 피해 +50%, 맞은 놈이 멀리 날아간다", "perks": {"blunt.full": 1.5}},
			{"id": "crown", "name": "정수리", "need": 9, "desc": "나자빠진 놈에게 둔기 피해 두 배", "perks": {"blunt.down": 2.0}},
			{"id": "wrecker", "name": "철거반", "need": 11, "desc": "둔기 피해 +60%, 문을 세 배 빨리 부순다", "but": "25% 느리게 휘두르고 소리가 두 배로 크다", "perks": {"blunt.dmg": 1.6, "blunt.door": 3.0, "blunt.time": 1.25, "blunt.noise": 2.0}},
		]},
		{"name": "휩쓰는 길", "note": "몰려드는 놈들을 한꺼번에", "skills": [
			{"id": "wide_swing", "name": "크게 휘두르기", "need": 5, "desc": "둔기가 옆에 선 놈까지 닿는다", "perks": {"blunt.wide": 0.5}},
			{"id": "domino", "name": "도미노", "need": 7, "desc": "맞은 놈이 뒤엣놈에게 부딪혀 함께 다치고 밀려난다", "perks": {"blunt.domino": 0.4}},
			{"id": "earthshake", "name": "땅울림", "need": 9, "desc": "세 번 이어 맞히면 땅을 울려, 둘레의 놈들이 나자빠진다", "perks": {"blunt.quake": 3.0}},
			{"id": "berserk", "name": "눈 돌아가기", "need": 11, "desc": "체력이 절반 아래면 둔기가 40% 빠르고 피해 +40%", "but": "그동안 휘두를 때마다 악을 써서 놈들을 부른다", "perks": {"blunt.fury": 1.4, "blunt.howl": 440.0}},
		]},
	]},
	"axe": {"name": "도끼", "how": "도끼로 찍거나 나무를 베거나, 한손 도끼를 들고 방패로 막을수록 오른다", "skills": [
		{"id": "split_blow", "name": "쪼개기", "need": 1, "desc": "도끼 피해 +20%", "perks": {"axe.dmg": 1.2}},
		{"id": "lumber_arm", "name": "나무꾼의 팔", "need": 1, "desc": "나무를 40% 빨리 벤다", "perks": {"chop_time": 0.6}},
		{"id": "shoulder_log", "name": "어깨에 메기", "need": 2, "desc": "통나무와 판자가 절반만 무겁고 가방에 두 배로 쌓인다. 묶어 멜 때 네 토막을 더 멘다", "perks": {"wood_weight": 0.5, "wood_stack": 2.0, "bundle_add": 4.0}},
		{"id": "spare_edge", "name": "날 아끼기", "need": 2, "desc": "도끼가 50% 더 오래가고, 나무를 벨 때는 닳지 않는다", "perks": {"axe.wear": 0.67, "chop_wear": 0.0}},
		{"id": "door_axe", "name": "문 따는 도끼", "need": 3, "desc": "도끼로 문을 세 배 빨리 부순다", "perks": {"axe.door": 3.0}},
		{"id": "read_grain", "name": "결 읽기", "need": 4, "desc": "나무 한 그루에서 통나무가 하나 더 나온다", "perks": {"log_add": 1.0}},
		{"id": "topple_chop", "name": "찍어 넘기기", "need": 4, "desc": "맞은 놈이 다섯에 한 번은 나자빠진다", "perks": {"axe.fell": 0.2}},
	], "paths": [
		{"name": "한손 도끼", "note": "손도끼, 전술 도끼. 방패를 들고 밀고 들어가거나, 도끼를 던진다", "lanes": ["방패술", "던지기"], "skills": [
			{"id": "shield_slam", "name": "방패로 치기", "need": 5, "desc": "방패로 밀친 놈이 다치고, 둘에 한 번은 나자빠진다", "perks": {"axe1.slam": 0.5}},
			{"id": "steady_wall", "name": "버티는 벽", "need": 7, "desc": "막을 때 스태미나를 절반만 쓰고, 덤빈 놈이 되레 비틀거린다", "perks": {"axe1.block_cost": 0.5, "axe1.block_daze": 1.3}},
			{"id": "shield_charge", "name": "방패 돌진", "need": 9, "desc": "달리다가 방패로 밀치면 앞에 선 놈들이 모두 나자빠진다", "perks": {"axe1.charge": 1.0}},
			{"id": "payback", "name": "앙갚음", "need": 11, "desc": "막을 때마다 다음 도끼질 피해가 20%씩 쌓인다. 다섯 번까지 쌓인다", "but": "방패가 두 배로 빨리 상한다", "perks": {"axe1.payback": 0.2, "axe1.block_wear": 2.0}},
			{"id": "hurl", "name": "도끼 던지기", "need": 5, "desc": "겨눈 채 휘두르면 한손 도끼를 던진다. 떨어진 데서 다시 주워야 한다", "perks": {"axe1.hurl": 1.0}},
			{"id": "true_flight", "name": "곧게 나는 도끼", "need": 7, "desc": "던진 도끼가 40% 멀리 날아가고, 나를 못 본 놈에게는 피해가 두 배", "perks": {"axe1.hurl_far": 1.4, "axe1.hurl_unseen": 2.0}},
			{"id": "snatch_up", "name": "낚아채기", "need": 9, "desc": "던진 도끼 곁을 지나가면 저절로 집어 든다", "perks": {"axe1.hurl_back": 1.0}},
			{"id": "through_axe", "name": "뚫고 나는 도끼", "need": 11, "desc": "던진 도끼가 셋까지 꿰뚫고 피해 +50%", "but": "던질 때마다 도끼가 세 배로 상한다", "perks": {"axe1.hurl_pierce": 2.0, "axe1.hurl_dmg": 1.5, "axe1.hurl_wear": 3.0}},
		]},
		{"name": "두손 도끼", "note": "도끼, 소방 도끼, 곡괭이, 삽. 적을 찍거나, 숲을 벤다", "lanes": ["처형", "벌목"], "skills": [
			{"id": "coup", "name": "마무리 도끼질", "need": 5, "desc": "체력이 3분의 1 아래로 떨어진 놈은 그대로 끝난다. 거인은 버틴다", "perks": {"axe2.finish": 0.33}},
			{"id": "first_chop", "name": "내려찍기", "need": 7, "desc": "숨을 고른 뒤의 첫 도끼질은 피해가 두 배", "perks": {"axe2.fresh": 2.0}},
			{"id": "returning", "name": "돌아가는 날", "need": 9, "desc": "하나를 쓰러뜨리면 다음 도끼질이 절반 만에 나간다", "perks": {"axe2.chain": 0.5}},
			{"id": "headsman", "name": "망나니", "need": 11, "desc": "두손 도끼 피해 +70%", "but": "헛치면 다음 도끼질까지 두 배로 걸린다", "perks": {"axe2.dmg": 1.7, "axe2.miss_time": 2.0}},
			{"id": "timber", "name": "넘어간다!", "need": 5, "desc": "베인 나무가 쓰러지며 그 자리의 놈들을 깔아뭉갠다", "perks": {"tree_crush": 1.0}},
			{"id": "log_master", "name": "장작 장인", "need": 7, "desc": "통나무 하나에서 판자가 하나 더 나온다", "perks": {"plank_add": 1.0}},
			{"id": "ox_back", "name": "황소 등짝", "need": 9, "desc": "들 수 있는 무게 +12kg", "but": "달리기 속도 -6%", "perks": {"carry_add": 12.0, "sprint_speed": 0.94}},
			{"id": "forest_lord", "name": "숲의 주인", "need": 11, "desc": "나무를 두 배 빨리, 절반만 시끄럽게 벤다. 나무 곁에서는 두손 도끼 피해 +30%", "but": "마을과 거점 안에서는 두손 도끼 피해 -15%", "perks": {"chop_time": 0.5, "chop_noise": 0.5, "axe2.woods": 1.3, "axe2.town": 0.85}},
		]},
	]},
}


## 밑동의 기술
static func trunk(tree: String) -> Array:
	return Player.SKILLS if tree == "freerun" else TREES[tree]["skills"]


## 그 갈래의 기술 목록: 밑동, 첫째 길, 둘째 길 차례
static func list(tree: String) -> Array:
	return trunk(tree) + TREES[tree]["paths"][0]["skills"] + TREES[tree]["paths"][1]["skills"]


## 이 기술이 있는 길 (0이나 1). 밑동이면 -1
static func path_of(tree: String, id: String) -> int:
	for k in 2:
		for s: Dictionary in TREES[tree]["paths"][k]["skills"]:
			if s["id"] == id:
				return k
	return -1


## 그 길에서 배운 기술의 수
static func walked(tree: String, path: int, learned: Dictionary) -> int:
	return TREES[tree]["paths"][path]["skills"].filter(func(s: Dictionary) -> bool: return learned.has(s["id"])).size()


## 그 길에 난 줄의 수. 도검과 도끼만 두 줄이에요
static func lanes(tree: String) -> int:
	return maxi(1, TREES[tree]["paths"][0].get("lanes", []).size())


## 길에서 이 기술보다 먼저 배워야 하는 것들 (같은 줄의 앞엣것)
static func before(tree: String, path: int, id: String) -> Array:
	var all: Array = TREES[tree]["paths"][path]["skills"]
	var i := all.find_custom(func(s: Dictionary) -> bool: return s["id"] == id)
	var long := all.size() / lanes(tree)
	return all.slice(i - i % long, i)


## 다른 길을 걷는 중이라 이 길이 닫혀 있는지
static func closed(tree: String, path: int, learned: Dictionary, level: int) -> bool:
	if walked(tree, path, learned) > 0:
		return false
	var other := walked(tree, 1 - path, learned)
	return other > 0 and (level < BOTH or other < TREES[tree]["paths"][1 - path]["skills"].size())


## 예전 저장과 일지에는 전투가 한 갈래였고, 의술이 생활에 들어 있었어요. 새 갈래는 그 값을 물려받아요
static func inherit(values: Dictionary) -> void:
	for tree: String in HEIRS:
		if not values.has(tree) and values.has(HEIRS[tree]):
			values[tree] = values[HEIRS[tree]]
	values.erase("combat")
	# 무기 갈래가 따로 없던 때에는 다 근력이었어요. 절반쯤 익힌 것으로 쳐요
	for tree in ARMS:
		if not values.has(tree) and values.has("might"):
			values[tree] = int(values["might"]) / 2


## 지금도 있는 기술인지 (예전 저장에는 없어진 기술이 적혀 있기도 해요)
static func known(id: String) -> bool:
	return ORDER.any(func(tree: String) -> bool: return list(tree).any(func(s: Dictionary) -> bool: return s["id"] == id))


## 그 갈래에서 배운 기술의 수
static func spent(tree: String, learned: Dictionary) -> int:
	return list(tree).filter(func(s: Dictionary) -> bool: return learned.has(s["id"])).size()


## 배운 기술들의 효과 목록
static func perks_of(learned: Dictionary) -> Array:
	var out: Array = []
	for tree in ORDER:
		for s: Dictionary in list(tree):
			if learned.has(s["id"]) and s.has("perks"):
				out.append(s["perks"])
	return out
