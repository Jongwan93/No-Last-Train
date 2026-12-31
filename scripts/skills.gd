class_name Skills
extends RefCounted
## 기술 트리. 아홉 갈래가 있고, 그 갈래에 해당하는 행동을 할수록 경험치가 쌓여요.
## 레벨이 오르면 그 갈래의 기술 포인트를 하나 받아서, 그 갈래의 기술을 배워요.
## need = 필요한 레벨, perks = 배우면 생기는 효과 (특성과 같은 방식으로 합쳐져요)
## 갈래마다 밑동(skills)이 있고, 레벨 5부터 두 길(paths)로 갈라져요. 한 길에 들어서면 다른 길은 닫혀요.
## 들어선 길을 끝내고 레벨 BOTH가 되면 다른 길도 걸을 수 있어요. 길의 기술은 앞의 것부터 차례로 배워요.
## 어느 직업이든 모든 갈래를 배울 수 있어요. 직업은 시작할 때의 특성과 물건만 달라요.
## 프리러닝의 밑동은 player.gd의 SKILLS에 있어요 (동작 자체가 달라져서 효과표가 없어요). 그림은 glyphs.gd

const ORDER: Array[String] = ["freerun", "might", "gun", "stealth", "engineer", "trade", "life", "medic", "mind"]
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
	"might": {"name": "근력", "how": "때리고, 밀치고, 힘쓰는 일을 할수록 오른다", "skills": [
		{"id": "heavy_blow", "name": "강타", "need": 1, "desc": "근접 피해 +20%", "perks": {"melee_damage": 1.2}},
		{"id": "tough", "name": "버티기", "need": 1, "desc": "받는 피해 -10%", "perks": {"damage_taken": 0.9}},
		{"id": "flurry", "name": "연속 공격", "need": 2, "desc": "근접 무기를 20% 더 빨리 휘두른다", "perks": {"melee_cooldown": 0.8}},
		{"id": "weak_point", "name": "급소", "need": 3, "desc": "근접 공격이 15% 확률로 두 배 피해", "perks": {"crit": 0.15}},
		{"id": "strong_back", "name": "짐 지는 등", "need": 4, "desc": "들 수 있는 무게 +5kg", "perks": {"carry_add": 5.0}},
	], "paths": [
		{"name": "몸으로 버티는 길", "note": "코앞에서 맞붙어 이긴다", "skills": [
			{"id": "thick_skin", "name": "맷집", "need": 5, "desc": "받는 피해 -12%, 떠밀려도 절반만 넘어진다", "perks": {"damage_taken": 0.88, "knock": 0.5}},
			{"id": "arm_in_hand", "name": "손에 익은 연장", "need": 7, "desc": "새로 얻거나 손보는 근접 무기가 50% 더 오래간다", "perks": {"durability": 1.5}},
			{"id": "finisher", "name": "마지막 일격", "need": 9, "desc": "근접 피해 +15%, 두 배 피해가 날 확률 +15%", "perks": {"melee_damage": 1.15, "crit": 0.15}},
		]},
		{"name": "밀어붙이는 길", "note": "여럿이 몰려와도 물러서지 않는다", "skills": [
			{"id": "push_off", "name": "밀어내기", "need": 5, "desc": "밀치기 스태미나 -40%, 밀리는 거리 +40%", "perks": {"shove_cost": 0.6, "shove_push": 1.4}},
			{"id": "iron_arm", "name": "지치지 않는 팔", "need": 7, "desc": "근접 무기를 휘두를 때 스태미나 소모 -35%", "perks": {"melee_stamina": 0.65}},
			{"id": "quake", "name": "휘청이게 하는 힘", "need": 9, "desc": "근접 무기에 맞은 놈이 뒤로 밀리며 비틀거린다", "perks": {"stagger": 1.0}},
		]},
	]},
	"gun": {"name": "사격", "how": "총과 활로 맞힐수록 오른다", "skills": [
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
	"medic": {"name": "의술", "how": "붕대를 감고, 소독하고, 약을 쓰고, 남을 돌볼수록 오른다", "skills": [
		{"id": "clean_dress", "name": "깨끗한 매듭", "need": 1, "desc": "붕대가 30% 더 잘 듣는다", "perks": {"bandage": 1.3}},
		{"id": "stanch", "name": "지혈", "need": 1, "desc": "피가 40% 덜 난다", "perks": {"bleed": 0.6}},
		{"id": "saver", "name": "약 아끼기", "need": 2, "desc": "소독약과 먹는 약이 셋에 한 번은 줄지 않는다", "perks": {"med_save": 0.33}},
		{"id": "dosage", "name": "약 쓰는 법", "need": 3, "desc": "항생제, 진통제, 예방약이 50% 더 오래 듣는다", "perks": {"dose": 1.5}},
		{"id": "mend", "name": "새살", "need": 4, "desc": "상처가 30% 더 빨리 아문다", "perks": {"heal_speed": 1.3}},
	], "paths": [
		{"name": "상처를 꿰매는 길", "note": "찢어진 몸을 다시 붙인다", "skills": [
			{"id": "field_medic", "name": "약손", "need": 5, "desc": "붕대가 40% 더 잘 듣고, 상처가 절반만 덧난다", "perks": {"bandage": 1.4, "germ": 0.5}},
			{"id": "steady_knife", "name": "흔들림 없는 칼", "need": 7, "desc": "팔다리를 잘라 낼 때 절반만 다치고, 상처가 20% 더 빨리 아문다", "perks": {"surgery": 0.5, "heal_speed": 1.2}},
			{"id": "life_hand", "name": "살리는 손", "need": 9, "desc": "크게 다쳐도 체력이 더 높이 돌아오고, 상처가 40% 더 빨리 아문다", "perks": {"wound_cap": 0.6, "heal_speed": 1.4}},
		]},
		{"name": "병을 다스리는 길", "note": "눈에 안 보이는 것과 싸운다", "skills": [
			{"id": "immune", "name": "싸우는 피", "need": 5, "desc": "물린 뒤에 병과 싸우는 힘이 40% 더 빨리 자란다", "perks": {"antibody": 1.4}},
			{"id": "herbal", "name": "약초 처방", "need": 7, "desc": "찧은 약초가 소독약만큼 잘 듣고, 배탈이 절반만 난다", "perks": {"herbal": 1.0, "belly": 0.5}},
			{"id": "last_cure", "name": "병을 막는 몸", "need": 9, "desc": "물려도 병이 절반만 옮고, 감기에 절반만 걸린다", "perks": {"catch": 0.5, "cold": 0.5}},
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
