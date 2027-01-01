class_name Player
extends Node2D
## 플레이어. 이동, 스태미나, 프리러닝 동작(넘기, 오르기, 내려가기, 도약)을 담당해요.
## 여기서는 규칙만 계산하고, 화면에 그리는 건 iso_view.gd가 해요.
## 숫자를 바꿔서 손맛을 조절하려면 아래 상수들을 고치면 돼요.

signal woken(why: String)          # 자다가 흔들려 깼을 때
signal message(text: String)
signal felt(icon: String, title: String, text: String)   # 몸에 붙거나 떨어진 특성. 머리 위에 떠요 (thought.gd)
signal died
## 계단으로 다른 층이나 옥상에 왔을 때
signal floor_changed

const RADIUS := 12.0
const WALK_SPEED := 150.0
const SPRINT_SPEED := 265.0
const MAX_STAMINA := 100.0
const MAX_HEALTH := 100.0
const SPRINT_DRAIN := 22.0        # 달릴 때 초당 소모
const REGEN_MOVING := 14.0        # 걸을 때 초당 회복
const REGEN_IDLE := 26.0          # 서 있을 때 초당 회복
const EXHAUST_RECOVER := 25.0     # 탈진 후 이만큼 차야 다시 달릴 수 있음

# 소리가 퍼지는 거리. 좀비가 이 안에 있으면 소리를 듣고 와요.
const NOISE_WALK := 55.0
const NOISE_SPRINT := 230.0
const NOISE_VAULT := 170.0
const NOISE_DROP := 240.0
const NOISE_BUILD := 150.0

const START_PLANKS := 4

# 파밍과 짐
const SEARCH_TIME := 1.3          # F를 누르고 있어야 하는 시간
const TRUNK_ITEMS: Array[String] = ["plank", "food", "bandage", "scrap", "part", "trap", "fuel", "feed", "wool"]   # 짐칸 창의 1~9번 키
const BUTCHER_TIME := 4.0         # 사슴만 한 짐승을 손질하는 시간
const TEAR_TIME := 2.8             # 길을 막은 더미 하나를 뜯어내는 시간
const NOISE_TEAR := 230.0
const REPAIR_TIME := 2.0          # T를 누르고 있어야 하는 시간 (탈것 수리 한 번)
const NOISE_DOOR := 70.0
const NOISE_SEARCH := 110.0
const CARRY_CAP := 20.0           # 편하게 들 수 있는 무게(kg)
const ITEM_WEIGHT := {"plank": 1.5, "food": 0.5, "bandage": 0.2, "scrap": 2.0, "part": 0.5, "trap": 1.0, "fuel": 4.0, "manual": 0.3, "feed": 1.0, "wool": 0.4, "citymap": 0.05, "nationmap": 0.05}
const ITEM_NAME := {"plank": "판자", "food": "음식", "bandage": "붕대", "scrap": "고철", "part": "부품", "trap": "덫", "fuel": "연료통", "feed": "사료", "wool": "양털", "citymap": "지도", "nationmap": "전국 지도"}
const BANDAGE_HEAL := 12.0        # 붕대를 감으면 바로 돌아오는 체력. 피가 멎고 상처가 빨리 아무는 게 더 커요
const HUNGER_TIME := 9000.0       # 배부른 상태에서 굶주릴 때까지 걸리는 시간(초). 하루가 7200초예요
const FOOD_FILLS := 30.0          # 음식 하나로 가시는 배고픔
const TIRE_TIME := 8200.0         # 개운한 상태에서 쓰러질 듯 졸릴 때까지 (초). 하루를 꼬박 새우면 거의 다 차요
const DROWSY := 55.0              # 이보다 졸리면 숨이 덜 차오르고
const SLEEPY := 90.0              # 이보다 졸리면 눈이 저절로 감겨요
const SOAK_TIME := 400.0          # 퍼붓는 비를 그냥 맞으면 흠뻑 젖기까지 (초)
const SNOW_SOAK := 0.35           # 눈은 비보다 덜 젖어요
const DRY_TIME := 800.0           # 지붕 아래에서 흠뻑 젖은 옷이 마르기까지 (초). 한데서는 두 배 걸려요
const CHILL: Array[float] = [0.3, 0.1, 0.3, 0.5]   # 흠뻑 젖었을 때 스태미나가 덜 차는 정도 (봄, 여름, 가을, 겨울)
const FULL := 15.0                 # 배고픔이 이보다 적으면 든든해서 상한 몸이 더 빨리 나아요
const NATURAL_REGEN := 0.12       # 피가 안 나고 배가 안 고프면 어디서든 조금씩 회복돼요 (1초마다)
const FOOD_BOOST_TIME := 20.0     # 음식을 먹으면 이 시간 동안 스태미나가 2배로 회복돼요
const ZONE_REGEN := 3.0           # 안전 구역 안에서 초당 체력 회복

# 전투. 왼쪽 클릭 = 몽둥이 휘두르기, 오른쪽 클릭 = 밀치기. 마우스 쪽을 향해요.
const ATTACK_COST := 9.0
const ATTACK_COOLDOWN := 0.45
const ATTACK_RANGE := 46.0
const ATTACK_DAMAGE := 34.0       # 몽둥이: 좀비 체력 100 → 세 번 맞히면 쓰러져요
const PIPE_DAMAGE := 50.0         # 쇠파이프: 두 번
const NOISE_ATTACK := 120.0
const SHOVE_COST := 12.0
const SHOVE_COOLDOWN := 0.6
const SHOVE_RANGE := 44.0
const SHOVE_PUSH := 52.0          # 밀려나는 거리
const SHOVE_STUN := 1.0           # 밀린 좀비가 비틀거리는 시간

# 프리러닝 기술. need = 필요한 프리러닝 레벨
const SKILLS: Array[Dictionary] = [
	{"id": "quick_vault", "name": "빠른 넘기", "need": 1, "desc": "울타리를 더 빨리, 더 조용히, 스태미나를 덜 쓰고 넘는다"},
	{"id": "climber", "name": "계단 뛰기", "need": 1, "desc": "계단을 훨씬 빨리 오르내린다"},
	{"id": "roll", "name": "구르기 착지", "need": 2, "desc": "낮은 옥상에서 떨어져도 다치지 않고, 더 높은 데서도 훨씬 덜 다친다"},
	{"id": "pipe", "name": "배관 타고 내려오기", "need": 3, "desc": "3층짜리 옥상까지는 끝에 서서 Space로 바깥 배관을 잡고 내려온다. 올라가지는 못한다"},
	{"id": "long_jump", "name": "긴 다리 놓기", "need": 4, "desc": "옥상 사이 5칸 틈까지 널빤지를 걸친다 (보통은 3칸)"},
	{"id": "zipline", "name": "짚라인 설치", "need": 5, "desc": "옥상에서 바라보는 쪽 옥상까지 줄을 건다. 한 번 걸면 계속 남는다"},
]
const ZIP_COST := {"part": 3, "scrap": 2}
const NOISE_ZIP := 90.0
const XP_ZIP := 8.0
const XP_VAULT := 6.0
const XP_STAIRS := 1.0
const XP_BRIDGE := 8.0
const XP_DROP := 4.0

# 지을 수 있는 것들. B키로 고르고 왼쪽 클릭이나 E키로 지어요, zone = 내 안전 구역 안에서만 지을 수 있음
const BUILDABLES: Array[Dictionary] = [
	{"id": "barricade", "name": "바리케이드", "cost": {"plank": 1}, "zone": false, "desc": "출입구를 막는다. 덩치는 부술 수 있다"},
	{"id": "trap", "name": "덫", "cost": {"trap": 1}, "zone": false, "desc": "밟은 좀비가 크게 다친다"},
	{"id": "W", "name": "작업대", "cost": {"plank": 4, "scrap": 2}, "zone": true, "desc": "물건을 만든다. 전기가 있으면 저절로 (안전 구역 안)"},
	{"id": "G", "name": "발전기", "cost": {"part": 10, "scrap": 6}, "zone": false, "desc": "기름을 부으면 둘레의 집과 시설에 전기를 보낸다. 시끄럽다. 고철로 짜 맞춘 것이라 자주 손봐야 한다"},
	{"id": "L", "name": "태양광판", "cost": {"part": 10, "plank": 2}, "zone": true, "desc": "해가 떠 있을 때 조용히 전기를 준다 (안전 구역 안)"},
	{"id": "Z", "name": "축전지", "cost": {"part": 6, "scrap": 4}, "zone": true, "desc": "낮에 태양광판의 전기를 모았다가 밤에 푼다 (안전 구역 안)"},
	{"id": "A", "name": "자동 포탑", "cost": {"part": 8, "scrap": 4}, "zone": true, "desc": "전기와 9mm 탄으로 다가오는 좀비를 쏜다 (안전 구역 안)"},
	{"id": "P", "name": "텃밭", "cost": {"plank": 3}, "zone": false, "desc": "씨를 심고 물을 주며 가꾼다. 볕이 드는 바깥에"},
	{"id": "D", "name": "침상", "cost": {"plank": 3}, "zone": true, "desc": "주민 한 명이 살 자리 (안전 구역 안)"},
	{"id": "S", "name": "가판대", "cost": {"plank": 4, "part": 2}, "zone": false, "desc": "손님에게 물건을 판다 (안전 구역의 출입구 자리)"},
	{"id": "K", "name": "먹이통", "cost": {"plank": 2}, "zone": true, "desc": "사료를 부어 두면 같은 구역의 짐승들이 아침마다 먹는다 (안전 구역 안)"},
	{"id": "C", "name": "화덕", "cost": {"scrap": 3, "plank": 1}, "zone": true, "desc": "판자를 때서 물을 끓이고 요리한다 (안전 구역 안)"},
	{"id": "V", "name": "빗물통", "cost": {"plank": 3, "scrap": 1}, "zone": true, "desc": "비가 올 때마다 물이 찬다 (안전 구역 안)"},
	{"id": "N", "name": "보관함", "cost": {"plank": 4}, "zone": true, "desc": "무엇이든 넣어 두는 큰 상자 (안전 구역 안)"},
	{"id": "E", "name": "냉장고", "cost": {"part": 4, "scrap": 4}, "zone": true, "desc": "전기가 있으면 음식이 훨씬 천천히 상한다 (안전 구역 안)"},
	{"id": "O", "name": "전축", "cost": {"part": 3, "plank": 2}, "zone": true, "desc": "전기로 돌아간다. 음반을 걸면 방 안이 달라진다 (안전 구역 안)"},
	{"id": "Y", "name": "건조대와 장독", "cost": {"plank": 3}, "zone": true, "desc": "고기와 과일을 말리고 김치와 술을 담근다 (안전 구역 안)"},
	{"id": "Q", "name": "모닥불", "cost": {"plank": 2}, "zone": false, "desc": "어디서나 몸을 녹이고 요리한다. 밤에는 불빛이 멀리서도 보인다"},
	{"id": "I", "name": "천막", "cost": {"tent": 1}, "zone": false, "desc": "치고 들어가 잔다. 걷으면 도로 들고 다닌다"},
	{"id": "f:bed", "name": "나무 침대", "cost": {"plank": 5, "bandage": 1}, "zone": true, "desc": "누워 잘 수 있다 (안전 구역 안)"},
	{"id": "f:table", "name": "식탁", "cost": {"plank": 3}, "zone": true, "desc": "밥은 상에서 먹어야 한다 (안전 구역 안)"},
	{"id": "f:desk", "name": "책상", "cost": {"plank": 3}, "zone": true, "desc": "벽에 붙여 두면 좋다 (안전 구역 안)"},
	{"id": "f:bookshelf", "name": "책장", "cost": {"plank": 4}, "zone": true, "desc": "벽을 채운다 (안전 구역 안)"},
	{"id": "f:wardrobe", "name": "옷장", "cost": {"plank": 5}, "zone": true, "desc": "방이 방다워진다 (안전 구역 안)"},
	{"id": "f:plant", "name": "화분", "cost": {"clay": 2, "compost": 1}, "zone": true, "desc": "창가에 두면 방에 생기가 돈다 (안전 구역 안)"},
	{"id": "f:roundtable", "name": "둥근 식탁", "cost": {"plank": 4, "nails": 4}, "zone": true, "desc": "여럿이 둘러앉는다 (안전 구역 안)"},
	{"id": "f:cabinet", "name": "장식장", "cost": {"plank": 4, "nails": 4}, "zone": true, "desc": "아끼는 것들을 넣어 둔다 (안전 구역 안)"},
	{"id": "f:loungesofa", "name": "긴 소파", "cost": {"plank": 4, "bandage": 4}, "zone": true, "desc": "거실 한쪽을 차지한다 (안전 구역 안)"},
	{"id": "f:sofa", "name": "소파", "cost": {"plank": 3, "bandage": 2}, "zone": true, "desc": "눕기에도 나쁘지 않다 (안전 구역 안)"},
	{"id": "f:sink", "name": "세면대", "cost": {"scrap": 3, "part": 1}, "zone": true, "desc": "가까운 물탱크에서 물이 나온다 (안전 구역 안)"},
	{"id": "f:bathtub", "name": "욕조", "cost": {"scrap": 8, "part": 1}, "zone": true, "desc": "물탱크에서 물을 받는다. 전기나 벽난로가 있으면 뜨거운 물로 (안전 구역 안)"},
	{"id": "f:toilet", "name": "변기", "cost": {"scrap": 4, "clay": 2}, "zone": true, "desc": "욕실이 욕실다워진다 (안전 구역 안)"},
	# 맨 끝에 있어야 해요: 만드는 법을 모르면 목록에서 빠져요
	{"id": "handcar", "name": "수동 궤도차", "cost": {"plank": 6, "part": 6, "scrap": 6}, "zone": false, "desc": "땅속이나 땅 위의 선로에 올린다. 손으로 저어서 달린다"},
]
# 옥상에서 지을 수 있는 것들
const ROOF_BUILDABLES: Array[Dictionary] = [
	{"id": "bridge", "name": "널빤지 다리", "cost": {"plank": 2}, "desc": "건너편 옥상까지 널빤지를 걸친다. 틈 한 칸마다 판자가 이만큼 든다"},
	{"id": "zip", "name": "짚라인", "cost": {"part": 3, "scrap": 2}, "desc": "더 멀거나 낮은 옥상까지 줄을 건다 (기술이 필요하다)"},
]
# 작업대에서 손으로 만드는 것들
const RECIPES: Array[Dictionary] = [
	{"id": "part", "name": "부품", "cost": {"scrap": 2}, "desc": "손으로 깎아 만든다. 발전기를 켜면 고철 1개로 자동 가공된다"},
	{"id": "trap", "name": "덫", "cost": {"part": 1, "plank": 1}, "desc": "바닥에 깔면 밟은 좀비에게 큰 피해. 세 번 쓰면 부서진다"},
	{"id": "w:pipe", "name": "쇠파이프", "cost": {"part": 3}, "desc": "튼튼한 근접 무기. 보통 좀비를 두 번에 쓰러뜨린다"},
	{"id": "w:hatchet", "name": "손도끼", "cost": {"part": 2, "plank": 1}, "desc": "한 손에 쥐는 가장 센 무기. 나무도 벤다"},
	{"id": "a:jacket", "name": "덧댄 재킷", "cost": {"part": 3}, "desc": "가슴과 배, 두 팔을 가려 준다"},
	{"id": "a:ironpads", "name": "철판 어깨갑옷", "cost": {"scrap": 3, "part": 1}, "desc": "팔과 목을 가려 준다. 걸을 때 철컥거린다"},
	{"id": "a:ironshin", "name": "철판 정강이갑옷", "cost": {"scrap": 3, "part": 1}, "desc": "정강이를 단단히 가려 준다. 걸을 때 철컥거린다"},
	{"id": "a:fleece", "name": "양털 외투", "cost": {"wool": 4}, "desc": "가슴과 팔을 가려 준다. 겨울에 덜 지친다"},
	{"id": "w:nailbat", "name": "못 박은 몽둥이", "cost": {"w:club": 1, "scrap": 1}, "desc": "몽둥이보다 훨씬 아프다"},
	{"id": "w:spear", "name": "식칼 창", "cost": {"w:knife": 1, "plank": 1, "bandage": 1}, "desc": "멀리서 찌른다. 물리기 전에 찌를 수 있다"},
	{"id": "w:scrapblade", "name": "고철 칼", "cost": {"scrap": 3, "part": 2}, "desc": "자동차 판스프링을 갈아 만든다"},
	{"id": "w:maul", "name": "엔진 망치", "cost": {"scrap": 5, "part": 2, "plank": 1}, "desc": "느리고 무겁지만 맞으면 못 일어난다"},
	{"id": "w:greatblade", "name": "고철 대검", "cost": {"scrap": 8, "part": 3, "ducttape": 1}, "desc": "길쭉한 철판을 갈아 두 손 자루를 달았다. 무겁고 느리지만 닿으면 끝난다"},
	{"id": "a:tirevest", "name": "타이어 갑옷", "cost": {"scrap": 3, "part": 2}, "desc": "가슴과 두 팔을 두껍게 덮는다. 뛰면 숨차다"},
	{"id": "a:platevest", "name": "표지판 흉갑", "cost": {"scrap": 6, "part": 2}, "desc": "가슴을 단단히 막는다. 걸을 때 덜컹거린다"},
	{"id": "a:potlid", "name": "용접 투구", "cost": {"scrap": 3, "part": 2}, "desc": "머리와 목을 가린다. 조준이 흔들린다"},
	{"id": "a:chainneck", "name": "사슬 목가리개", "cost": {"scrap": 1, "part": 2}, "desc": "목을 물리지 않게 막는다"},
	{"id": "a:tapeglove", "name": "테이프 감은 장갑", "cost": {"a:gloves": 1, "part": 1}, "desc": "손을 물려도 웬만하면 괜찮다"},
	{"id": "pick", "name": "철사 따개 3개", "make": 3, "cost": {"part": 1}, "desc": "자물쇠를 조용히 연다. 서툴면 부러진다"},
	{"id": "rod", "name": "낚싯대", "cost": {"plank": 1, "part": 1}, "desc": "물가에서 물고기를 낚는다"},
	{"id": "molotov", "name": "화염병", "cost": {"soju": 1, "bandage": 1}, "desc": "던지면 확 타오른다. 불은 아무거나 가리지 않고 번진다"},
	{"id": "noisemaker", "name": "깡통 소음기", "cost": {"scrap": 1, "part": 1}, "desc": "던져 두면 1분 넘게 덜그럭거리며 좀비를 부른다"},
	{"id": "hook", "name": "갈고리 의수", "cost": {"part": 2, "scrap": 1}, "desc": "잃은 손 자리에 단다"},
	{"id": "peg", "name": "나무 의족", "cost": {"plank": 1, "part": 1}, "desc": "잃은 발 자리에 단다"},
]

const VAULT_COST := 10.0
const STAIR_COST := 3.0
const STAIR_WALK := 0.5           # 계단에서 걷는 속도 배율
const STAIR_TURN := 0.55          # 계단 칸을 이만큼 지나면 다음 층으로 바뀌어요
const FALL_HURT: Array[float] = [0.0, 14.0, 42.0, 82.0, 400.0]   # 떨어진 층수마다 다치는 정도. 네 층부터는 살 수 없어요

var world: WorldMap
var level := 0                    # 0 = 땅이나 건물 안(위층이면 world.floors.now가 몇 층인지), 1부터 = 그 층수짜리 건물의 옥상
var stamina := MAX_STAMINA
var health := MAX_HEALTH
var dead := false
var planks := START_PLANKS        # 바리케이드 재료
var food := 0
var bandages := 0
var scrap := 0                    # 무겁지만 값나가는 물건
var parts := 0                    # 고철을 가공한 부품. 가볍고 비싸요
var traps := 0
var feeds := 0                    # 사료. 가축을 먹여요
var wool := 0                     # 양털. 외투를 짓거나 팔아요
var stash_ammo := 0               # 창고의 9mm 탄. 자동 포탑이 써요
var stash_traps := 0              # 작업대가 만들어 창고에 쌓아둔 덫
var stash_parts := 0              # 작업대가 만들어 창고에 쌓아둔 부품
# 무기와 방어구 (수치는 gear.gd)
var weapons := {"club": 60}       # 가진 근접 무기와 총: 이름 → 남은 내구도 (총은 0)
var equipped := "club"            # 지금 든 것. 아무것도 없으면 "fists"
var mags := {}                    # 총 이름 → 탄창에 든 탄 수
var ammo := {}                    # 탄약 이름 → 가진 수
var off_hand := ""                # 왼손에 든 무기 (한 손 무기만). 오른손은 equipped
var _left_next := false           # 양손에 근접 무기를 들면 번갈아 휘둘러요
var armors := {}                  # 가진 옷과 방어구: 이름 → true
var cloth := {}                   # 옷의 해진 정도, 덧댄 것, 물감 (tailor.gd)
var hair := 1.0                   # 머리와 수염이 자란 길이 (tailor.gd)
var beard := 0.0
var hair_dye := 0
var hair_own := 0
var mane := ""                     # 고른 머리 모양 (mane.gd). 비었으면 길이에 맞는 수수한 모양
var lady := false                 # 여자의 몸 (시작할 때 골라요)
var worn := {}                    # 걸치는 칸(gear.gd의 SLOTS) → 입은 것
## 예전 이름: 몸과 머리에 걸친 것
var body_armor: String:
	get:
		return worn.get("body", "")
	set(id):
		_put_on("body", id)
var head_armor: String:
	get:
		return worn.get("head", "")
	set(id):
		_put_on("head", id)
# 몸 상태 (body.gd)
var wounds := {}                  # 부위 → {"kind", "sev" 0~100, "bleed" 1초마다 빠지는 체력, "band" 붕대를 감았는지}
var hunger := 15.0                # 0 = 배부름, 100 = 굶주림
var tired := 10.0                 # 0 = 개운함, 100 = 쓰러질 듯 졸림. 자야 풀려요 (sleep.gd)
var asleep := false               # 자는 중 (움직이거나 싸울 수 없어요)
var lying := Vector2.ZERO         # 누워 있는 자리의 가운데 (그리기용)
var near_bed := Vector2i(-1, -1)  # 바로 옆의 누울 자리 (없으면 -1)
var wet := 0.0                    # 옷이 젖은 정도. 0 = 보송보송, 100 = 흠뻑
var locks: Locks = null            # 잠긴 문과 차 (main.gd가 넣어요)
var home: Homestead = null        # 물, 요리, 보관함 (main.gd가 넣어요)
var born := {}                    # 상하는 음식 → 생긴 때의 평균
var incoming := NAN               # 지금 받는 음식이 생긴 때 (비었으면 방금)
var gas := 0                      # 버너에 꽂은 가스로 할 수 있는 요리 수
var radio: Radio = null
var music: Music = null
var company: Company = null
var forts: Forts = null
var talk_hint := ""                    # 곁에 말을 걸 사람이 있을 때 (main.gd가 정해요)
var pack := Pack.new()            # 칸을 차지하는 가방
var habits := Habits.new()        # 살아온 대로 붙는 특성
var corpses: Corpses = null
var fire: Fire = null
var lures: Lures = null           # 소리 나는 물건들 (main.gd가 넣어요)
var axes: Hurl = null             # 던진 도끼들 (main.gd가 넣어요)
var throwing := ""                # 던지려고 손에 든 것
var _horn := 0.0
var _chore := {}                  # 가만히 서서 하는 일: {"t", "need", "done", "hp", "at", "sound"}
var vit := Vitals.new()           # 감염과 면역, 곪은 상처, 잘라 낸 팔다리 (vitals.gd)
var stuff := {}                   # 약, 연장 같은 자잘한 물건: 이름 → 개수 (items.gd)
var building := false             # 지을 것을 골라서 자리를 보는 중인지 (B로 고르고 왼쪽 클릭이나 E로 지어요)
var reload_t := 0.0               # 재장전이 남은 시간
var taken: Array[int] = []        # 열린 창이 쓰는 중이라 내가 안 받는 글쇠 (main.gd가 정해요)
var arrows_taken := false         # 화살표 글쇠로 창의 쪽을 넘기는 중
var mouse_busy := false           # 마우스가 창 위에 있어요
var admin := false                # 관리자 모드 (admin.gd). 짐이 무겁지 않아요
var god := false                  # 무적
var ghost := false                # 좀비가 못 봐요
var glide := false                # 화살표로 벽을 뚫고 다니는 중
var away := false                 # 움직이는 승강기 안에 있어요 (보이지도 맞지도 않아요)

## 예전 코드와 저장 파일을 위한 이름: 쇠파이프를 가졌는지
var has_pipe: bool:
	get:
		return weapons.has("pipe")
	set(value):
		if value:
			give_weapon("pipe")
		else:
			weapons.erase("pipe")
			if equipped == "pipe":
				equipped = "fists"
var char_name := ""               # 지금 조종하는 사람의 이름
var job := "none"                 # 직업 (jobs.gd)
var traits: Array = []            # 가진 특성 (traits.gd)
var perks := {}                   # 특성들의 효과를 합친 것
var build_index := 0              # BUILDABLES에서 지금 고른 것
var roof_index := 0               # ROOF_BUILDABLES에서 지금 고른 것
var underground: Underground = null
var rig: Rig = null
var hauling := {}                  # 두 팔에 안고 옮기는 가구 (movers.gd)
var _stair := Vector2i(-1, -1)    # 지금 밟고 있는 계단 칸
var _stair_from := Vector2.ZERO   # 그 계단에 들어선 쪽
var _stair_out := Vector2i.ZERO    # 층을 바꾼 뒤 저절로 걸어 나오는 쪽 (계단의 앞)
var _stair_done_at := Vector2i(-1, -1)
var _stair_hold := false          # 방금 나왔어요. 누르던 글쇠를 놓거나 돌아서야 다시 계단에 들어서요
var _stair_done := false          # 이 계단으로 벌써 층을 바꿨는지 (칸에서 나갔다 와야 다시 움직여요)
var _rise := 0.0                  # 계단을 밟아서 지금 층 바닥보다 얼마나 높은지
var _fall := 0.0                  # 떨어져서 다칠 정도
var _saved_floor := 0
var near_lift := false           # 승강기 문 앞에 서 있는지
var chest: Object = null # 열어 둔 보관함이나 냉장고
var near_kind := ""               # 바로 옆에 있는 것: "T" 상인, "W" 작업대, "G" 발전기, "P" 텃밭, "S" 가판대
var near_cell := Vector2i.ZERO
var near_door := Vector2i(-1, -1)        # 바로 옆의 문 칸 (없으면 -1)
var near_vehicle: Vehicle = null         # 바로 옆의 탈것
var near_animal: Animal = null           # 바로 옆의 짐승 (쓰러진 것)
var near_pet: Animal = null              # 바로 옆의 내 짐승
var near_note := Vector2i(-1, -1)      # 읽을 것이 있는 칸 (쪽지, 벽보, 팻말)
var near_stray: Animal = null            # 먹이를 건넬 만한 데에 있는, 임자 없는 개나 가축

# 탈것과 숙련도 (books.gd, vehicle.gd)
var vehicle: Vehicle = null       # 지금 타고 있는 탈것
const HALT := 4.0                 # 내리려고 브레이크를 밟는 가장 긴 시간 (초)
var _halt := 0.0                   # 0보다 크면 차를 세우고 내리려는 중
var left_car: Vehicle = null       # 방금 내린 탈것 (같이 탄 이들이 거기서 내려요)
var boarding: Boarding             # 타고 내리는 몸짓
var flying := false               # 헬기나 비행기로 떠 있는지
var fuel := 0                     # 들고 있는 연료통
var manuals := {}                 # 들고 있는 교본. "drive1" → 권수
var prof := {"drive": 0, "bike": 0, "sail": 0, "heli": 0, "plane": 0}   # 탈것 숙련도 (0 ~ 3)
var reading := ""                 # 읽고 있는 교본
var read_done := {}               # 교본 → 읽은 시간(초). 읽다 말아도 이어서 읽어요
var near_furniture := Vector2i(-1, -1)   # 바로 옆의 가구 칸 (없으면 -1)
var money := 0
var carry_cap := CARRY_CAP         # 상인에게 배낭을 사면 늘어나요
var near_trader := false          # 상인 가판대 바로 옆에 있는지
var stash_scrap := 0              # 안전 구역 창고에 넣어둔 고철
var food_boost := 0.0             # 음식 효과가 남은 시간
var search_progress := 0.0        # 0~1, 상자를 뒤지는 진행도
var digging := {}                 # 창으로 들여다보는 중인 통 (rummage.gd)
var lit := {}                     # 창에서 고른 통. 주황빛으로 빛나요
var peeked := false               # F를 짧게 눌렀어요 (main.gd가 창을 열고 닫아요)
var _tap := 0.0
var repair_progress := 0.0        # 0~1, 탈것을 고치는 진행도

var fr_level := 0                 # 프리러닝 레벨
var fr_xp := 0.0
# 나머지 기술 갈래 (skills.gd의 ORDER)의 레벨, 경험치, 남은 포인트
var tree_level := {"blade": 0, "spear": 0, "blunt": 0, "axe": 0, "might": 0, "gun": 0, "stealth": 0, "engineer": 0, "trade": 0, "life": 0, "medic": 0, "mind": 0}
var tree_xp := {"blade": 0.0, "spear": 0.0, "blunt": 0.0, "axe": 0.0, "might": 0.0, "gun": 0.0, "stealth": 0.0, "engineer": 0.0, "trade": 0.0, "life": 0.0, "medic": 0.0, "mind": 0.0}
var tree_points := {"blade": 0, "spear": 0, "blunt": 0, "axe": 0, "might": 0, "gun": 0, "stealth": 0, "engineer": 0, "trade": 0, "life": 0, "medic": 0, "mind": 0}
# 근접전 (melee.gd)
var combo := 0                    # 이어 맞힌 수
var combo_t := 0.0                # 그 이어짐이 끊기기까지
var rest_t := 9.0                 # 마지막으로 휘두른 뒤 지난 시간
var ran_t := 9.0                  # 마지막으로 달린 뒤 지난 시간
var venom := {}                   # 무기 → 발라 둔 독으로 더 벨 수 있는 수 (venom.gd)
var sick: Array = []              # 지금 독이 퍼지고 있는 놈들
var parry_t := 0.0                # 창벽이 다시 막기까지
var block_t := 99.0               # 방패로 마지막으로 막은 뒤 지난 시간 (shield.gd)
var grudge := 0                   # 막으면서 쌓인 앙갚음
var chained := false              # 방금 도끼로 쓰러뜨려서 다음 도끼질이 빨라요
var notch: Array = [Vector2i(-1, -1), 0.0]      # 베다 만 나무와 얼마나 벴는지 (lumber.gd)
var _sneak_t := 0.0
var skill_points := 0
var skills := {}                  # 배운 기술 id → true

var swing_t := 0.0                # 휘두르거나 미는 동작이 남은 시간
var swing_kind := ""              # "hit" 또는 "shove"
var swing_len := 0.22             # 그 동작이 다 해서 걸리는 시간
var rooted := false               # 치는 동안 발을 디디고 서 있는지
var stoop := ""                   # 뒤지는 자세: "kneel" 무릎을 꿇고 바닥의 것을, "rummage" 서서 서랍과 선반을
var stoop_t := 0.0                # 0 = 서 있음, 1 = 다 앉음
var _stoop_w := 0.0               # 손을 놀린 시간
var _stoop_as := "rummage"
var _act_cooldown := 0.0
var in_safe_zone := false
var storms: Storms = null          # 태풍, 홍수, 눈보라 (storms.gd)
var chill := 0.0                   # 눈보라에 몸이 언 정도 0 ~ 100 (vitals.gd)
var _snow_told := false
var hurt_flash := 0.0             # 맞았을 때 잠깐 붉어지는 시간
var exhausted := false
var sprinting := false
var edging := false                # 좁은 틈을 몸을 옆으로 돌려 지나가는 중
var _edge_t := 0.0
var facing := Vector2i.DOWN
var hint := ""

var _busy := false
var _t := 0.0
var _dur := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _h_from := 0.0
var _h_to := 0.0
var _arc := 0.0
var _end_level := 0
var _end_noise := 0.0
var _end_xp := 0.0
var _step_noise := 0.0
var _step_sound := 0.0
var lift := 0.0                   # 화면에 보이는 높이 (0 = 지상, 1 = 지붕)

# 그리기용 정보 (iso_view.gd가 읽어요)
var maps: Maps = null             # 주운 지도들 (maps.gd)
var _pace := Vector2.ZERO        # 지금 걷는 속도 (지도 방향)
var look := Vector2(0, 1)         # 화면 기준으로 바라보는 방향
var aiming := false               # 오른쪽 버튼으로 조준하는 중인지
var aim_time := 0.0               # 조준한 지 얼마나 됐는지 (오래 겨눌수록 총이 정확해요)
var mods := {}                    # 안 달고 가진 부착물: 이름 → 개수
var gun_mods := {}                # 총 → {자리: 단 부착물}
var kick := 0.0                   # 반동으로 총구가 흔들리는 정도 (라디안). 쏘면 늘고, 쉬면 가라앉아요
var drift := 0.0                  # 반동으로 총구가 돌아간 쪽
var _reloading := ""              # 재장전하는 총
var _nocking := ""                # 재는 탄이나 화살의 갈래
var _trigger := false             # 방아쇠를 당기고 있는지 (연발총)
var _aim_far := INF               # 마우스가 가리킨 곳까지의 거리 (발사기가 거기를 노려요)
var _tuned := {}                  # 부착물까지 셈한 총의 수치 (다시 셈하지 않게)
const KICK_CALM := 0.3            # 1초에 가라앉는 반동
const KICK_MAX := 0.4
const EASE := 0.13               # 멈췄다가 제 속도가 나기까지 걸리는 시간 (초)
const HOLD := 1.7                 # 다 가라앉을 때까지 겨누고 있어야 하는 시간 (초, 총과 기술에 따라 달라요)
const TREMBLE := 0.2              # 손떨림: 다 가라앉아도 남는 흔들림 (총이 잘 퍼질수록 커요)
const TREMBLE_UP := 3.0           # 막 겨눴을 때는 그 몇 배인지
const TREMBLE_HIP := 5.0          # 안 겨누고 쏘면 그 몇 배인지
const CHEST := 26.0               # 총은 바닥이 아니라 이 높이(화면 픽셀)를 겨눠요
const AIM_WALK := 0.7             # 조준하면서 걸을 때의 속도 배율
var light_on := true              # 손전등 (U키). 밤에 앞을 비추지만 좀비 눈에도 잘 띄어요
var moving := false
var dots := 0                    # 나를 겨눈 붉은 조준점의 수 (inspection.gd)
var bitten_down := false          # 저들에게 물려 죽었는지
var yelled := 0.0                 # 소리를 지르는 중 (머리 위에 소리 물결이 보여요)
var turned: Zombie = null         # 죽은 뒤 일어난 내 몸 (main.gd)
var held_by: Array = []           # 나를 붙들고 있는 놈들 (grip.gd)
var anim_phase := 0.0             # 걷기/달리기 동작의 진행도
var pose := ""                    # "" = 평소, "climb" = 매달려 오르기, "air" = 공중


## 지금 불빛을 내고 있는지: 손전등을 켰거나, 시동 걸린 탈것의 전조등
func has_light() -> bool:
	return light_on and not dead and not asleep


## 졸려서 몸이 무거운 정도 (0~1)
func drowsy() -> float:
	return clampf((tired - DROWSY) / (100.0 - DROWSY), 0.0, 1.0)


func _ready() -> void:
	add_to_group("player")
	vit.p = self
	habits.p = self
	pack.p = self
	if armors.is_empty():
		_dress()


## 새로 온 사람이 입고 있는 옷
func _dress() -> void:
	for id in Gear.START_CLOTHES:
		give_armor(id)


func _process(delta: float) -> void:
	yelled = maxf(0.0, yelled - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	food_boost = maxf(0.0, food_boost - delta)
	swing_t = maxf(0.0, swing_t - delta)
	_update_reload(delta)
	_act_cooldown = maxf(0.0, _act_cooldown - delta)
	kick = maxf(0.0, kick - KICK_CALM * delta)
	drift = move_toward(drift, 0.0, KICK_CALM * 0.8 * delta)
	_steady = maxf(0.0, _steady - delta)
	Melee.tick(self, delta)
	if dead:
		moving = false
		hint = ""
		building = false
		return
	_update_body(delta)
	if dead:
		return
	if away or asleep:
		aiming = false
		moving = false
		sprinting = false
		building = false
		hint = ""
		return
	manning = manning and vehicle != null
	if vehicle != null:
		aiming = false
		building = false
		_drive(delta)
		_work_chore(delta)
		_pick_brass()
		_pick_quills()
		return
	if boarding.busy(self):
		moving = false               # 내리는 중
		sprinting = false
		aiming = false
		repair_progress = 0.0
		hint = ""
	elif _busy:
		repair_progress = 0.0
		if down_t >= 0.0:
			_lie(delta)
		else:
			_advance_action(delta)
		hint = ""
	else:
		_move(delta)
		var zone_now := world.zone_of(world.cell_of(position)) if level == 0 or Loft.up(self) else -1      # 내 집 2층도 밑의 구역이에요
		in_safe_zone = zone_now >= 0
		if zone_now != world.player_zone:
			world.player_zone = zone_now
			world.changed.emit()
		if in_safe_zone and bleeding() <= 0.0 and health < health_cap():
			health = minf(health_cap(), health + ZONE_REGEN * perk_f("zone_regen", 1.0) * delta)
		_hold_trigger()
		var a := _find_action()
		hint = a.get("hint", "") if held_by.is_empty() else "Space: 뿌리치기 (거푸 누르기)"
		_search(delta)
		_bend(delta)
		_look_around()
		if hint == "":
			if not hauling.is_empty():
				if Lumber.hauled(self) > 0:
					hint = "E: 짐칸에 싣기" if Lumber.trunk(self) != null else "E: 통나무 내려놓기"
				else:
					hint = "E: 짐칸에 싣기" if Power.trunk(self) != null else "E: %s 내려놓기   R: 돌리기" % Movers.name(hauling)
			elif rig != null and rig.at_door():
				hint = "E: 밖으로 나가기"
			if hint == "" and level == 1:
				hint = Loft.hint(self)
			match near_kind if hint == "" else "-":
				"T": hint = "E: 거래하기"
				"W": hint = "E: 작업대 쓰기   X: 철거"
				"G": hint = "E: 발전기 살피기   X: 들기"
				"P": hint = "E: %s   X: 철거" % Farm.word(world.facilities.get(near_cell, Farm.BLANK))
				"L": hint = "태양광판 (낮에만 전기를 만든다)   X: 철거"
				"A": hint = _turret_hint()
				"S": hint = "E: 가게 관리   X: 철거"
				"D": hint = "E: 침상과 주민   X: 철거"
				"K": hint = _trough_hint()
				"C": hint = "E: 요리하기   X: 철거"
				"V": hint = "E: 물 쓰기   X: 철거"
				"N", "E": hint = "E: 열기   X: 철거"
				"Y": hint = "E: 말리고 삭히기   X: 철거"
				"Z": hint = "축전지 (%s)   X: 철거" % BaseSim.charge_word(world.facilities[near_cell])
				"O": hint = "E: 음반 고르기   X: 철거"
				"M": hint = "망루   X: 철거"
				"Q": hint = "E: %s   X: 치우기" % Woods.fire_word(world.facilities.get(near_cell, {}))
				"I": hint = "E: 들어가 눕기   X: 걷기"
				"U": hint = Fixture.hint(self)
				"":
					if near_pet != null:
						hint = get_tree().get_first_node_in_group("ranch").touch_hint(near_pet)
					elif talk_hint != "":
						hint = talk_hint
					elif near_note.x >= 0:
						hint = "E: 읽기"
					elif near_stray != null:
						hint = "E: %s에게 먹이 주기" % near_stray.info()["name"]
					elif near_vehicle != null:
						hint = _vehicle_hint(near_vehicle)
					elif bed_first():
						hint = "E: 눕기"
					elif near_door.x >= 0 and not world.broken_doors.has(near_door):
						hint = Doors.hint(self, near_door)
					else:
						hint = Lumber.hint(self) if Lumber.hint(self) != "" else Masonry.hint(self)
						if hint == "":
							hint = Cellar.hint(self) if Cellar.hint(self) != "" else Moat.hint(self)
						if hint == "":
							hint = Blueprint.hint(self) if Blueprint.hint(self) != "" else Upkeep.hint(self)
						if hint == "":
							hint = Woods.hint(self)
						if Panes.hint(self) != "":
							var up: String = a.get("hint", "")
							hint = Panes.hint(self) + ("   " + up if up != "" else "")
		if near_kind == "" and near_vehicle == null and near_pet == null and Snares.near(self) != Snares.NONE:
			hint += ("   " if hint != "" else "") + "X: %s 걷기" % Snares.KINDS[world.snares[Snares.near(self)]["k"]]["name"]
		elif near_kind == "" and near_vehicle == null and near_pet == null and not world.fits.is_empty() and Doors.top_of(Doors.of(world, Doors.target(self))) != "":
			hint += ("   " if hint != "" else "") + "X: %s 떼기" % Doors.name_of(Doors.top_of(Doors.of(world, Doors.target(self))))
		elif near_kind == "" and near_vehicle == null and near_pet == null and Carpentry.facing(self) != Carpentry.NONE:
			hint += ("   " if hint != "" else "") + "X: %s 뜯기" % Carpentry.name_of(world, Carpentry.facing(self))
		if near_vehicle == null and Movers.target(self).x >= 0:
			hint += ("   " if hint != "" else "") + "X: %s 들기" % Movers.name(world.furniture[build_cell()])
		if talk_hint != "" and near_kind == "" and near_pet == null and not hint.begins_with("E"):
			hint = talk_hint + ("   " + hint if hint != "" else "")
		if near_note.x >= 0 and near_kind == "" and near_pet == null and not hint.begins_with("E"):
			hint = "E: 읽기" + ("   " + hint if hint != "" else "")
		_repair(delta)
		_read(delta)
		vit.work(delta)
		_work_chore(delta)
		_pick_brass()
		_pick_quills()


func _unhandled_input(event: InputEvent) -> void:
	if away or asleep or boarding.busy(self) or (event is InputEventKey and Keys.job(event.physical_keycode) in taken):
		return
	var key := Keys.hit(event)       # 방금 누른 글쇠나 단추가 맡은 일
	if key == 0:
		return
	if vehicle != null:
		# 타고 있을 때는 Space(이륙과 착륙)와 C(연료 넣기)만 받아요. 내리기는 E예요.
		if not dead:
			if key == KEY_SPACE:
				var note := vehicle.toggle_flight()
				if note != "":
					message.emit(note)
			elif key == KEY_C:
				refuel()
		return
	if key == KEY_C and not dead:
		refuel()
	# 오른쪽 버튼을 누르고 있으면 조준, 왼쪽 클릭으로 공격, 조준 중 Space로 밀치기
	if key == Keys.ATTACK and not dead:
		if throwing != "" and lures != null:
			var left := get_item(throwing) - 1
			lures.throw(throwing, world.from_iso(pointer()))
			_act_cooldown = 0.5
			if left <= 0:
				throwing = ""
		elif building and not aiming:
			try_build()
		else:
			_trigger = true
			_aim_far = mark().distance_to(position)
			attack(_aim_dir())
	elif key == KEY_SPACE and not dead:
		if Grip.struggle(self):
			pass
		elif aiming:
			shove(_aim_dir())
		else:
			try_action()
	elif key == KEY_G and not dead:
		eat_food()
	elif key == KEY_Q and not dead:
		stash()
	elif key == KEY_X and not dead:
		if throwing != "":
			throwing = ""
		elif building:
			building = false
		elif not Lumber.tie(self) and not Movers.lift(self):
			dismantle()
	elif key == KEY_Z and not dead:
		cycle_weapon()
		message.emit(Gear.WEAPONS[equipped]["name"])
	elif key == KEY_R and not hauling.is_empty():
		hauling["turn"] = int(hauling["turn"]) + 1
	elif key in [KEY_R, KEY_V] and not dead:
		start_reload()


# ---------------------------------------------------------------- 탈것

func _input_dir() -> Vector2:
	var arrows := not arrows_taken
	var inp := Vector2.ZERO
	if Keys.down(KEY_A) or (arrows and Input.is_physical_key_pressed(KEY_LEFT)):
		inp.x -= 1.0
	if Keys.down(KEY_D) or (arrows and Input.is_physical_key_pressed(KEY_RIGHT)):
		inp.x += 1.0
	if Keys.down(KEY_W) or (arrows and Input.is_physical_key_pressed(KEY_UP)):
		inp.y -= 1.0
	if Keys.down(KEY_S) or (arrows and Input.is_physical_key_pressed(KEY_DOWN)):
		inp.y += 1.0
	return inp


var manning := false              # 지붕 기관총을 잡고 있는지 (roofgun.gd)

## 타고 있는 동안: 방향키로 몰고, 내 위치는 탈것을 따라가요.
func _drive(delta: float) -> void:
	# W 앞으로, S 브레이크와 후진, A / D 핸들
	var inp := _input_dir()
	var v := vehicle
	var held := boarding.holds(v)
	if held or locks != null and locks.no_key(v):
		inp = Vector2.ZERO             # 아직 타는 중이거나, 열쇠가 없어서 시동이 안 걸려요
	manning = Roofgun.tick(self, v, delta, Keys.down(Keys.AIM) and not held and (manning or not mouse_busy))
	if manning:
		inp = Vector2.ZERO             # 지붕으로 몸을 내민 동안은 핸들을 못 잡아요
	if inp.y < 0.0 or v.air:
		_halt = 0.0                    # 다시 밟으면 그냥 가요
	if _halt > 0.0:
		_halt -= delta
		inp.y = signf(v.speed)
	v.step(delta, -inp.y, inp.x)
	if vehicle == null:
		_halt = 0.0
		return   # 망가지거나 추락해서 내렸어요
	if _halt > 0.0 and (absf(v.speed) <= Boarding.ROLL or _halt <= delta):
		_halt = 0.0
		dismount()
		return
	if v.stats().has("gun") and not held:
		# 포탑은 마우스를 따라 천천히 돌고, 왼쪽 버튼으로 쏴요
		var to := world.from_iso(pointer())
		v.aim = rotate_toward(v.aim, (to - v.position).angle(), delta * 1.6)
		if Keys.down(Keys.ATTACK) and not mouse_busy and absf(angle_difference(v.aim, (to - v.position).angle())) < 0.12:
			var said := v.fire(to)
			if said != "":
				message.emit(said)
	_honk(delta, v)
	position = v.position
	flying = v.air or v.alt > 0.02
	lift = v.height()
	var floor_now := 0 if flying else v.level
	if floor_now != level:
		level = floor_now
		world.set_view_level(level)
	moving = absf(v.speed) > 20.0
	sprinting = false
	look = Vector2(v.heading.x - v.heading.y, v.heading.x + v.heading.y)
	anim_phase += absf(v.speed) * delta * 0.03
	in_safe_zone = false
	search_progress = 0.0
	repair_progress = 0.0
	near_pet = null
	near_stray = null
	if not v.kind in ["bicycle", "handcar"] or inp.y == 0.0:
		stamina = minf(max_stamina(), stamina + REGEN_IDLE * 0.6 * delta)
		if exhausted and stamina >= EXHAUST_RECOVER:
			exhausted = false
	var st: Dictionary = v.stats()
	if v.kind == "handcar":
		hint = "W, S: 젓기   A, D: 갈림길에서 기울이기   E: 내리기" + ("   L: 짐칸   X: 살펴보기" if absf(v.speed) < 5.0 else "")
	elif v.kind == "railbus":
		hint = "W, S: 앞뒤로   A, D: 갈림길에서 고르기   E: 내리기" + ("   C: 연료 넣기   L: 짐칸" if absf(v.speed) < 5.0 else "")
	elif st["medium"] == "air":
		if v.air:
			hint = "W, S: 속도   A, D: 방향   Space: 착륙 (%s)" % ("포장된 도로 위에서" if v.kind == "plane" else "빈 땅이나 지붕 위에서")
		else:
			hint = "Space: 이륙%s   E: 내리기   C: 연료 넣기" % ("  (도로를 따라 속도를 낸 뒤)" if v.kind == "plane" else "") + "   L: 짐칸"
	else:
		hint = "W: 앞으로   S: 브레이크 / 후진   A, D: 핸들   E: 내리기" + ("   C: 연료 넣기" if st["tank"] > 0.0 else "") + "   L: 짐칸"


## 차에서 F를 누르고 있으면 경적이 울려요. 온 동네가 다 들어요
func _honk(delta: float, v: Vehicle) -> void:
	_horn -= delta
	if _horn > 0.0 or v.stats()["skill"] not in ["drive", "bike"] or v.broken() or not Keys.down(KEY_F):
		return
	_horn = 0.42
	Sfx.play("horn", v.position, 4.0, 1.25 if v.stats()["skill"] == "bike" else (0.7 if v.stats()["ram"] > 1.5 else 1.0))
	world.make_noise(v.position, 1000.0)


func _vehicle_hint(v: Vehicle) -> String:
	if v.gone():
		return "%s   L: 짐칸   X: 살펴보기" % {"burnt": "다 타 버린 %s", "half": "반파된 %s", "flip": "뒤집힌 %s", "side": "옆으로 누운 %s"}[v.fate] % v.label()
	if v.broken():
		return "망가진 %s   L: 짐칸   X: 살펴보기   %s" % [v.label(), _repair_hint(v)]
	var text := "E: %s 타기" % v.label() if not v.kind in ["trailer", Rig.KIND] else ("E: 트레일러 안으로 들어가기" if v.kind == Rig.KIND else v.label())
	if v.stats()["tank"] > 0.0:
		text += " (연료 %d%%)" % v.fuel_pct()
		if fuel > 0 and v.fuel_pct() < 99:
			text += "   C: 연료 넣기"
	text += "   L: 짐칸   X: 살펴보기"
	if v.can_repair():
		text += "   내구도 %d%%   %s" % [v.hp_pct(), _repair_hint(v)]
	return text


func _repair_hint(v: Vehicle) -> String:
	var cost := v.repair_cost()
	if v.kind == "handcar" and not has_skill("railcar"):
		return "(어떻게 맞물리는지 모르겠다)"
	if parts < cost:
		return "(수리하려면 부품 %d개 필요)" % cost
	return "T: 수리 (누르고 있기, 부품 %d개)" % cost


## E키: 옆의 탈것에 타거나, 타고 있으면 내려요. 탈것과 상관없으면 false
func use_vehicle() -> bool:
	if vehicle != null:
		if absf(vehicle.speed) > Boarding.ROLL and not vehicle.air and _halt <= 0.0:
			_halt = HALT               # 달리던 중이면 세우고 나서 내려요
		else:
			_halt = 0.0
			if absf(vehicle.speed) <= Boarding.ROLL or vehicle.air:
				dismount()
		return true
	if near_vehicle == null or _busy:
		return false
	if near_vehicle.kind == Rig.KIND:
		if rig != null:
			rig.enter(near_vehicle)
		return true
	if near_vehicle.kind == "trailer":
		message.emit("차 뒤에 달아서 끄는 거다. 짐은 실을 수 있다")
		return true
	if near_vehicle.gone():
		message.emit({"burnt": "다 타서 뼈대만 남았다", "half": "반이 날아갔다. 다시 달릴 일은 없겠다", "flip": "뒤집혔다. 안에 아무도 없길 바란다", "side": "옆으로 누웠다. 혼자서는 못 일으킨다"}[near_vehicle.fate])
		return true
	if near_vehicle.broken():
		message.emit("망가졌다. 부품이 있으면 고칠 수 있을 것 같다")
		return true
	if locks != null and locks.car_locked(near_vehicle):
		locks.main.open_ask(locks.car_ask(near_vehicle))
		return true
	var from := boarding.at(boarding.acts[self].car, boarding._ground(boarding.acts[self])) if boarding.busy(self) and is_instance_valid(boarding.acts[self].car) else position
	vehicle = near_vehicle
	if forts != null:
		forts.drove(vehicle)
	vehicle.rider = self
	vehicle.used = true
	vehicle.update_parking()
	vehicle._need_told = false
	near_pet = null
	near_stray = null
	position = vehicle.position
	reading = ""
	pose = ""
	if vehicle.kind == "boat" and prof["sail"] < 1:
		message.emit("모터를 다룰 줄 모른다. 노를 저어야겠다")
	if vehicle.kind == "horse":
		Sfx.play("hoof", position)
	# 자리에 앉고 나서야 열쇠를 찾아봐요
	if not boarding.enter(self, vehicle, from, 0, _sat_down.bind(vehicle)):
		_sat_down(vehicle)
	return true


func _sat_down(v: Vehicle) -> void:
	if vehicle != v or not is_instance_valid(v) or locks == null:
		return
	var note := locks.look_in(v)
	if note != "":
		message.emit(note)
	if locks.no_key(v):
		locks.main.open_ask(locks.car_ask(v))


## 탈것에서 내려요. 떠 있을 때는 못 내리고, 보트는 뭍 가까이 대야 내릴 수 있어요.
func dismount() -> bool:
	if vehicle == null:
		return false
	if vehicle.air or vehicle.alt > 0.05:
		message.emit("떠 있을 때는 내릴 수 없다")
		return false
	if vehicle.below:
		message.emit("다리 밑에서는 못 내린다")
		return false
	var v := vehicle
	v.speed = 0.0
	v.rider = null
	var sealed := v.update_parking()   # 차가 막은 칸은 빼고 내릴 자리를 찾아요
	var here := world.cell_of(v.position)
	var spot := Vector2i(-1, -1)
	var best := INF
	var far := 2 + ceili(v.reach_of() / WorldMap.TILE)
	for dy in range(-far, far + 1):
		for dx in range(-far, far + 1):
			var c := here + Vector2i(dx, dy)
			var d := world.center_of(c).distance_squared_to(v.position)
			if world.walkable(c, v.level) and d < best and not (v.kind == "boat" and Boating.deck(world, c)):
				best = d
				spot = c
	if spot.x < 0:
		v.rider = self
		v.update_parking()
		message.emit("뭍 가까이 대야 내릴 수 있다" if v.kind == "boat" else "내릴 자리가 없다")
		return false
	vehicle = null
	left_car = v
	_halt = 0.0
	flying = false
	level = v.level
	lift = world.lift_of(level)
	world.set_view_level(level)
	moving = false
	if sealed and v.used:
		message.emit("차로 길을 막아서 안전 구역이 됐다. 좀비가 두드리면 차가 상한다")
	var out := boarding.leave(self, v, world.center_of(spot))
	if out.is_finite():
		position = out                 # 문 앞에 내려서요
	elif spot != here or not can_stand_here():
		position = world.center_of(spot)
	return true


func can_stand_here() -> bool:
	return world.can_stand(position, RADIUS, level)


## C키: 타고 있거나 옆에 있는 탈것에 연료통 하나를 넣어요.
func refuel() -> void:
	var v := vehicle if vehicle != null else near_vehicle
	if v == null or v.stats()["tank"] <= 0.0:
		return
	if fuel <= 0:
		message.emit("연료통이 없다")
		return
	if v.air:
		message.emit("떠 있을 때는 넣을 수 없다")
		return
	if not v.refuel():
		message.emit("연료가 가득 찼다")
		return
	fuel -= 1
	message.emit("%s에 연료를 넣었다" % v.label())
	Sfx.play("pickup")


## T키를 누르고 있으면 옆의 탈것을 고쳐요. 움직이거나 손을 떼면 취소돼요. 계속 누르고 있으면 이어서 고쳐요.
func _repair(delta: float) -> void:
	var v := near_vehicle
	if v == null or not v.can_repair() or v.kind == "handcar" and not has_skill("railcar") or parts < v.repair_cost() or moving \
			or search_progress > 0.0 or not Keys.down(KEY_T):
		repair_progress = 0.0
		return
	hint = "%s 고치는 중   내구도 %d%%   (남은 부품 %d)" % [v.label(), v.hp_pct(), parts]
	repair_progress += delta / REPAIR_TIME
	if repair_progress < 1.0:
		return
	repair_progress = 0.0
	parts -= v.repair_cost()
	v.repair(perk_f("car_fix", 1.0))
	world.make_noise(position, NOISE_BUILD * perk_f("build_noise", 1.0))
	Sfx.play("hammer")
	gain_tree_xp("engineer", 4.0)
	message.emit("%s을(를) 말끔히 고쳤다" % v.label() if not v.can_repair() else "%s을(를) 조금 고쳤다" % v.label())


# ---------------------------------------------------------------- 짐칸 (L키)

## 지금 짐칸을 열 수 있는 탈것: 타고 있는 것이나 옆에 있는 것. 떠 있거나 달리는 중에는 못 열어요.
func trunk_vehicle() -> Object:
	if dead or _busy:
		return null
	if chest != null:
		return chest if chest.near() else null
	if vehicle != null:
		return null if vehicle.air or vehicle.alt > 0.05 or absf(vehicle.speed) > 20.0 else vehicle
	if near_vehicle != null and locks != null and locks.car_locked(near_vehicle):
		return null
	return near_vehicle


## 짐칸 창의 쪽들. 첫 쪽은 재료, 그다음은 나나 짐칸이 가진 장비와 교본 (한 쪽에 아홉 개씩)
func trunk_pages(v: Object) -> Array:
	var gear: Array = []
	for id: String in Gear.WEAPONS:
		gear.append("w:" + id)
	for id: String in Gear.ARMORS:
		gear.append("a:" + id)
	for id: String in Arsenal.AMMO:
		gear.append("ammo:" + id)
	for id: String in Arsenal.MODS:
		gear.append("mod:" + id)
	var books := {}
	for id: String in manuals:
		books["book:" + id] = true
	gear.append_array(Items.LIST.keys())
	for item: String in v.cargo:
		if item.begins_with("book:"):
			books[item] = true
	var ids := books.keys()
	ids.sort()
	gear.append_array(ids)
	gear = gear.filter(func(item: String) -> bool: return get_item(item) > 0 or v.cargo.has(item))
	var pages: Array = [TRUNK_ITEMS]
	for i in range(0, maxi(1, gear.size()), 9):
		pages.append(gear.slice(i, i + 9))
	return pages


## 무기와 방어구를 짐칸으로 옮기거나 꺼내요. 무기의 내구도는 그대로 남고, 총에 든 탄은 빼서 내가 가져요.
func _move_single(v: Object, item: String, taking: bool) -> void:
	var id := item.substr(2)
	if taking:
		var left: int = v.wear.get(item, 0)
		v.add_cargo(item, -1)
		add_item(item, 1)
		if item.begins_with("w:"):
			weapons[id] = left
		elif left > 0:
			Tailor.put(self, id, left)
		return
	v.add_cargo(item, 1)
	if item.begins_with("w:"):
		v.wear[item] = weapons[id]
		unload(id)
		_lose_weapon(id)
		return
	if cloth.has(id):
		v.wear[item] = cloth[id]
	_lose_armor(id)


## 짐칸 창에서 번호를 눌렀을 때. taking = 꺼내는 중인지, all = 그 물건을 전부 옮길지. 0번은 그 쪽의 모든 물건.
## 전부 실을 때 손에 든 무기와 입은 방어구는 남겨요.
func trunk_key(v: Object, n: int, taking: bool, all: bool, page: int = 0) -> String:
	var pages := trunk_pages(v)
	var items: Array = pages[clampi(page, 0, pages.size() - 1)]
	if n > items.size():
		return ""
	var picked: Array = items if n == 0 else [items[n - 1]]
	var moved: Array[String] = []
	var full := false
	for item: String in picked:
		if n == 0 and not taking and in_use(item):
			continue
		if item == "genny":                # 가방에는 안 들어가요. 두 팔로 안아 내려요
			if n > 0 and taking and v.cargo.has(item):
				return Power.unload(self, v)
			continue
		var have: int = v.cargo.get(item, 0) if taking else get_item(item)
		if n > 0 and have > 0 and Gear.is_single(item):
			if taking and get_item(item) > 0:
				return "%s: 이미 갖고 있다" % Gear.label(item)
			if not taking and v.cargo.has(item):
				return "%s: 짐칸에 이미 있다" % Gear.label(item)
		var count := have if all or n == 0 else mini(1, have)
		if taking and count > 0:
			count = pack.fits(item, count)
			full = full or count <= 0
		if not taking and count > v.room_for(item):
			count = v.room_for(item)
			full = true
		if count <= 0 or (taking and Gear.is_single(item) and get_item(item) > 0):
			continue
		if Gear.is_single(item):
			_move_single(v, item, taking)
			moved.append(Gear.label(item))
			continue
		if home != null:
			home.move_age(v, item, count, taking)
		v.add_cargo(item, -count if taking else count)
		add_item(item, count if taking else -count)
		incoming = NAN
		moved.append("%s %d" % [Gear.label(item), count])
	if moved.is_empty():
		if full:
			return "가방에 자리가 없다" if taking else "짐칸에 자리가 없다"
		return "꺼낼 것이 없다" if taking else "실을 것이 없다"
	return "%s: %s%s" % ["꺼냈다" if taking else "실었다", ", ".join(moved), ("   (가방이 꽉 찼다)" if taking else "   (짐칸이 꽉 차서 나머지는 못 실었다)") if full else ""]


func trunk_menu_text(v: Object, taking: bool, page: int = 0) -> String:
	var pages := trunk_pages(v)
	page = clampi(page, 0, pages.size() - 1)
	var items: Array = pages[page]
	var lines: Array[String] = [
		"%s   %.1f / %d kg      내 짐   %.1f / %d kg" % [v.label() + (" 짐칸" if v is Vehicle else ""), v.cargo_weight(), int(v.trunk_cap()), carried_weight(), int(carry_max())],
		"◀      %s   (%d / %d쪽)      ▶" % ["재료" if page == 0 else "장비와 교본", page + 1, pages.size()],
		"", "[ 꺼내기 ]" if taking else "[ 싣기 ]",
	]
	for i in items.size():
		var item: String = items[i]
		var note := ""
		if in_use(item):
			note = "   (들고 있음)" if item.begins_with("w:") else "   (입고 있음)"
		lines.append("  %d   %s   (하나 %s kg)      짐칸 %d   |   가진 것 %d%s" % [i + 1, Gear.label(item), String.num(Gear.weight_of(item), 2), v.cargo.get(item, 0), get_item(item), note])
	if items.is_empty():
		lines.append("  장비나 교본이 없다")
	lines.append("  0   전부 %s" % ("꺼내기" if taking else "싣기"))
	lines.append("")
	lines.append("숫자: 하나씩      Shift+숫자: 그 물건 전부")
	lines.append("Q: %s로 바꾸기      E: 닫기" % ("싣기" if taking else "꺼내기"))
	return "\n".join(lines)


# ---------------------------------------------------------------- 교본 읽기

## 이 교본을 지금 읽을 수 있는지. 못 읽으면 이유를 돌려줘요 (읽을 수 있으면 빈 글).
func manual_block(id: String) -> String:
	var p := Books.parse(id)
	var have: int = prof[p[0]]
	if have >= p[1]:
		return "이미 아는 내용"
	if have < p[1] - 1:
		return "%d권을 먼저 읽어야 한다" % (have + 1)
	return ""


func start_reading(id: String) -> String:
	if manuals.get(id, 0) <= 0:
		return ""
	var why := manual_block(id)
	if why != "":
		return "%s: %s" % [Books.title(id), why]
	if vehicle != null:
		return "탈것에서 내려서 읽는다"
	reading = id
	return "%s을(를) 읽기 시작한다. 가만히 서 있어야 한다 (움직이면 멈추고, 나중에 이어서 읽는다)" % Books.title(id)


func read_pct(id: String) -> int:
	var p := Books.parse(id)
	return int(float(read_done.get(id, 0.0)) / Books.READ_TIME[p[1] - 1] * 100.0)


func _read(delta: float) -> void:
	if reading == "":
		return
	if moving or search_progress > 0.0 or repair_progress > 0.0:
		if hint == "":
			hint = "%s: 멈춰 서면 이어서 읽는다 (%d%%)" % [Books.title(reading), read_pct(reading)]
		return
	var p := Books.parse(reading)
	read_done[reading] = float(read_done.get(reading, 0.0)) + delta / perk_f("read_time", 1.0)
	hint = "읽는 중: %s  %d%%   (움직이면 멈춘다)" % [Books.title(reading), read_pct(reading)]
	if read_done[reading] < Books.READ_TIME[p[1] - 1]:
		return
	prof[p[0]] = p[1]
	gain_tree_xp("mind", 25.0 * p[1] * perk_f("book_xp", 1.0))
	manuals[reading] -= 1
	if manuals[reading] <= 0:
		manuals.erase(reading)
	read_done.erase(reading)
	message.emit("%s을(를) 다 읽었다. %s 숙련도 %d: %s" % [Books.title(reading), Books.SKILLS[p[0]]["name"], p[1], Books.SKILLS[p[0]]["levels"][p[1]]])
	Sfx.play("pickup")
	reading = ""


## K키로 여는 책 목록
func book_menu_text() -> String:
	var lines: Array[String] = ["교본      (숫자 키로 읽기 시작, K: 닫기)", ""]
	var ids: Array = manuals.keys()
	ids.sort()
	if ids.is_empty():
		lines.append("  가진 교본이 없다.")
		lines.append("  책장을 뒤지면 가끔 나온다. 헬기와 비행기 교본은 귀하다.")
	for i in ids.size():
		var id: String = ids[i]
		var state := manual_block(id)
		if state == "":
			state = "읽을 수 있음" if read_pct(id) == 0 else "읽다 만 책 (%d%%)" % read_pct(id)
		if id == reading:
			state = "읽는 중 (%d%%)" % read_pct(id)
		lines.append("  %d   %s  ×%d   [%s]" % [i + 1, Books.title(id), manuals[id], state])
	lines.append("")
	lines.append("[ 탈것 숙련도 ]")
	for skill in Books.ORDER:
		lines.append("  %s %d / %d   %s" % [Books.SKILLS[skill]["name"], prof[skill], Books.MAX_LEVEL, Books.SKILLS[skill]["levels"][prof[skill]]])
	return "\n".join(lines)


func manual_ids() -> Array:
	var ids: Array = manuals.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- 이동

func _move(delta: float) -> void:
	# 키 입력은 화면 기준이에요 (W = 화면 위쪽).
	var inp := _input_dir()

	if swinging() and _stair_out == Vector2i.ZERO and not glide:
		# 치는 동안에는 발을 디디고 서요. 걸으면서 휘두르지 않아요
		inp = Vector2.ZERO
		_pace = Vector2.ZERO
	moving = inp != Vector2.ZERO
	# 화면 방향을 지도 방향으로 바꿔요. 지도가 45도 돌아가 보이기 때문이에요.
	var dir := Vector2(inp.x + inp.y, inp.y - inp.x)
	if _stair_out != Vector2i.ZERO:
		# 계단 칸을 나와서 앞 칸에 다 설 때까지
		var here := world.cell_of(position)
		var over := here - _stair_out
		if is_stair(here) or _stair_done_at == over and (position - world.center_of(over)).dot(Vector2(_stair_out)) < WorldMap.TILE * 0.82 and _can_step(position + Vector2(_stair_out) * 2.0):
			if is_stair(here):
				_stair_done_at = here
			dir = Vector2(_stair_out)              # 다 올랐거나 내려왔어요. 계단 앞까지 걸어 나와요
			inp = Vector2(dir.x - dir.y, dir.x + dir.y).normalized()
			moving = true
		else:
			_stair_out = Vector2i.ZERO
			_stair_hold = true
	elif _stair_hold and (not moving or not _at_stair(dir)):
		_stair_hold = false
	# 오른쪽 버튼을 누르고 있으면 조준: 걷는 방향과 상관없이 마우스 쪽을 바라봐요.
	aiming = Keys.down(Keys.AIM) and (aiming or not mouse_busy) and not dead
	if not aiming:
		aim_time = 0.0
	if aiming:
		var aim := _aim_dir()
		# 오래 겨눌수록 가라앉아요. 총구를 크게 돌리면 다시 흔들려요
		aim_time = aim_time + delta if aim_time <= 0.0 else maxf(0.01, aim_time + delta - absf(_aimed.angle_to(aim)) * 0.5)
		_aimed = aim
		if gun_in_hand() != "":
			aim_time = minf(aim_time, hold_secs(gun(gun_in_hand())))
		look = Vector2(aim.x - aim.y, aim.x + aim.y).normalized()
		facing = Vector2i(signi(roundi(aim.x)), 0) if absf(aim.x) >= absf(aim.y) else Vector2i(0, signi(roundi(aim.y)))
	elif moving and not edging and swing_t <= 0.0:
		look = inp

	var load := load_ratio()
	# 짐이 한계를 넘으면 달릴 수 없고, 절반을 넘으면 달리기가 느려져요. 조준 중에는 달릴 수 없어요.
	var legs := limp()
	var mire := world.mire(position) if level == 0 and lift < 0.2 else 1.0
	if level == 0 and not world.snares.is_empty():
		mire *= Snares.drag(world, position)
	_edge_t = EDGE_HOLD if moving and level == 0 and not glide and world.pinched(position) else _edge_t - delta
	edging = moving and _edge_t > 0.0 and hauling.is_empty()
	if edging and not aiming:
		# 어깨를 틈 쪽으로 돌려요. 보던 쪽에서 덜 도는 쪽으로
		var side := Vector2(-inp.y, inp.x)
		look = side if side.dot(look) >= 0.0 else -side
	sprinting = moving and not edging and hauling.is_empty() and not aiming and not exhausted and load <= 1.0 and legs < 0.6 and mire > 0.72 and held_by.is_empty() and Keys.down(KEY_SHIFT)
	var sprint_speed := SPRINT_SPEED * perk_f("sprint_speed", 1.0) * lerpf(1.0, 0.75, clampf((load - 0.5) / 0.5, 0.0, 1.0))
	var speed := sprint_speed if sprinting else WALK_SPEED
	if not hauling.is_empty():
		speed *= Lumber.slow(self) if Lumber.hauled(self) > 0 else Movers.SLOW
	speed *= (1.0 - 0.45 * legs) * mire * (1.0 - 0.14 * maxf(world.gale, world.blizzard) * float(not sheltered()))
	if corpses != null and not corpses.dragging.is_empty():
		speed *= Corpses.DRAG_SPEED
	speed *= arm_f("walk", 1.0)
	if not held_by.is_empty():
		speed *= Grip.drag(self)
	if aiming:
		speed *= AIM_WALK * (arm_f("block_walk", 1.0) if Shield.up(self) else 1.0)
		building = false
	if world.relief != null and level == 0:
		speed *= world.relief.pace(position, dir)      # 산길의 오르막
	if edging:
		speed *= EDGE_WALK
	if _stair.x >= 0 and not _stair_done:
		speed *= 0.95 if has_skill("climber") else STAIR_WALK
	if not aiming:
		speed *= Gait.swing(self, dir)
	# 발이 바로 멈추거나 꺾이지 않게 속도를 짧게 이어 줘요 (0.1초쯤)
	_pace = _pace.move_toward(dir.normalized() * speed, maxf(speed, SPRINT_SPEED) * delta / EASE)
	if not moving and _pace.length() < 8.0:
		_pace = Vector2.ZERO
	var step := _pace * delta
	if moving:
		step += _line_up(dir, speed * delta)

	# 가로와 세로를 따로 시도해서, 벽에 비스듬히 닿아도 미끄러지듯 움직여요.
	var before := position
	var blocked_x := false
	var blocked_y := false
	if level == 0 and step != Vector2.ZERO:
		step = world.skirt(position, step, RADIUS)
	if step != Vector2.ZERO and _can_step(position + step):
		position += step
	else:
		if step.x != 0.0:
			if _can_step(position + Vector2(step.x, 0)):
				position.x += step.x
			else:
				blocked_x = true
		if step.y != 0.0:
			if _can_step(position + Vector2(0, step.y)):
				position.y += step.y
			else:
				blocked_y = true
	if moving and level == 0 and hauling.is_empty() and position.distance_to(before) < speed * delta * 0.3:
		# 똑바로는 못 들어가는 틈이에요. 몸을 모로 세우면 지나갈 수 있는지 봐요
		var slip := _slip(dir.normalized(), speed * delta * (1.0 if edging else EDGE_WALK))
		if slip != Vector2.ZERO:
			position += slip
			blocked_x = false
			blocked_y = false
	if blocked_x:
		_pace.x = 0.0
	if blocked_y:
		_pace.y = 0.0
	# 닫힌 문으로 걸어 들어가면 문이 열려요.
	if (blocked_x or blocked_y) and level == 0:
		var here := world.cell_of(position)
		var push := Vector2i(signi(int(signf(step.x))), 0) if blocked_x else Vector2i(0, signi(int(signf(step.y))))
		var door := world.door_beside(here, push) if push != Vector2i.ZERO else Vector2i(-1, -1)
		if door.x >= 0 and world.tile_at(door) == "d":
			open_door(door)
	var dist := position.distance_to(before)
	if glide:
		return                         # admin.gd가 옮기는 중이에요
	_on_stairs(before, delta)
	if level > 0 and not world.walkable(world.cell_of(position), level):
		_fall_off(step)
		return
	var moved := dist > 0.0
	if moved and level == 0 and not world.snares.is_empty():
		Snares.mine(self, before)
	anim_phase += Gait.turn(dist, Gait.RUN if sprinting else Gait.WALK, delta)
	_stumble()

	# 발소리: 달리면 멀리까지 들리고, 걸으면 바로 옆에서만 들려요.
	if moved:
		_step_sound -= delta
		if _step_sound <= 0.0:
			_step_sound = 0.24 if sprinting else 0.36
			Sfx.play(_floor_sound(), null, -1.0 if sprinting else -8.0)
		_step_noise -= delta
		if _step_noise <= 0.0:
			_step_noise = 0.4
			world.make_noise(position, (NOISE_SPRINT if sprinting else NOISE_WALK) * perk_f("step_noise", 1.0))

	if moving and not aiming:
		_update_facing(dir, blocked_x, blocked_y)
	_sneak_xp(delta, moved)

	if sprinting and moved:
		stamina -= SPRINT_DRAIN * perk_f("sprint_drain", 1.0) * delta
		if stamina <= 0.0:
			stamina = 0.0
			exhausted = true
	else:
		var regen := REGEN_MOVING if moving else REGEN_IDLE
		if food_boost > 0.0:
			regen *= 2.0
		if hunger > 70.0:
			regen *= 0.6 if hunger > 90.0 else 0.8
		var cold: float = WorldMap.SEASON_REGEN[world.season] * (0.6 if world.spell in ["cold", "blizzard", "heat"] and not sheltered() else 1.0)   # 겨울에는 쉽게 지쳐요
		regen *= lerpf(cold, 1.0, warmth()) * vit.vigor()
		regen *= (1.0 - CHILL[world.season] * wet / 100.0) * (1.0 - 0.45 * drowsy())
		stamina = minf(max_stamina(), stamina + regen * delta)
	if exhausted and stamina >= EXHAUST_RECOVER:
		exhausted = false


## 그 자리로 걸어갈 수 있는지. 계단도 밟고, 옥상 끝에서는 막히지 않고 떨어져요. 막는 것은 벽과 더 높은 건물뿐이에요.
func _can_step(pos: Vector2, girth := RADIUS) -> bool:
	if not _stair_clear(pos):
		return false
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := world.cell_of(pos + off * girth)
		if world.walkable(c, level) or level == 0 and world.beside(c, pos, girth):
			continue
		if level == 0:
			var t := world.tile_at(c)
			if t != "^" and t != "v":
				return false
		elif world.tile_at(world.cell_of(position)) == "M":
			return false                          # 망루의 난간
		elif world.roof_of(c) > level or world.tile_at(c) == " " or not world.inside(c) or level == 1 and world.parked_up.has(c):
			return false
		elif level == 1 and world.deck_at(world.cell_of(position)) in range(Highway.LIP, Highway.TORN):      # 고가의 난간
			return false
	return world._clear_of_walls(pos, girth) if level == 0 else level != 1 or Loft.clear(world, pos, girth)


const SLIM := 7.0                  # 몸을 모로 세웠을 때의 반지름
const EDGE_WALK := 0.42            # 옆걸음의 빠르기
const EDGE_HOLD := 0.14

## 몸을 모로 세우고 앞의 틈으로 밀어 넣는 한 걸음. 틈이 아니라 벽이면 ZERO
func _slip(way: Vector2, far: float) -> Vector2:
	var side := Vector2(-way.y, way.x)
	for s: float in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0]:
		var fits := true
		for k: float in [5.0, 12.0, 20.0, 28.0]:
			fits = fits and _can_step(position + side * s + way * k, SLIM)
		if not fits:
			continue
		for step: Vector2 in [way * far + side * clampf(s, -far, far), side * clampf(s, -far, far)]:
			if step != Vector2.ZERO and _can_step(position + step, SLIM):
				return step
	return Vector2.ZERO


## 이 칸이 앞이 정해진 계단이면 그 앞쪽, 아니면 ZERO
func stair_front(cell: Vector2i) -> Vector2i:
	return world.floors.front(cell, level) if is_stair(cell) else Vector2i.ZERO


## 계단은 앞으로만 들어서고 앞으로만 나와요. 난간과 벽 쪽으로는 못 지나가요
func _stair_clear(pos: Vector2) -> bool:
	var here := world.cell_of(position)
	var open := stair_front(here)
	var inside := open != Vector2i.ZERO
	var corners: Array[Vector2i] = []
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := world.cell_of(pos + off * RADIUS)
		corners.append(c)
		if open == Vector2i.ZERO:
			open = stair_front(c)
	if open == Vector2i.ZERO:
		return true
	if not inside and (_stair_hold or stair_front(here - open) != open or underground != null and underground.closed(here - open)):
		return false
	for c in corners:
		if stair_front(c) != open and stair_front(c - open) != open:
			return false
	return true


## 이쪽으로 가면 바로 앞이 계단인지
func _at_stair(dir: Vector2) -> bool:
	var here := world.cell_of(position)
	for d in WorldMap.DIRS:
		if stair_front(here + d) == -d and dir.normalized().dot(Vector2(d)) > 0.3:
			return true
	return false


## 계단 앞에서 살짝 비켜 서 있으면 가운데로 맞춰 줘요
func _line_up(dir: Vector2, reach: float) -> Vector2:
	var here := world.cell_of(position)
	for d in WorldMap.DIRS:
		if stair_front(here + d) != -d or dir.normalized().dot(Vector2(d)) < 0.6 or _stair_hold:
			continue
		var side := Vector2(absi(d.y), absi(d.x))
		var off := (world.center_of(here) - position).dot(side)
		# 나란한 계단이 옆에 있으면 그쪽으로는 넘어가도 돼요
		if absf(off) > WorldMap.TILE * 0.5 - RADIUS - 1.0 and stair_front(here + d - Vector2i(side) * int(signf(off))) != -d:
			return side * clampf(off, -reach, reach)
	return Vector2.ZERO


## 이 칸이 지금 층의 계단인지 (옥상에서는 내려가는 문)
func is_stair(cell: Vector2i) -> bool:
	if level < 2 and world.floors.now == 0 and world.slabs.get(cell, {}).has("stair"):
		return true
	if level == 0:
		var t := world.tile_at(cell)
		return t == "^" or t == "v"
	var b := world.building_at(cell)
	return b >= 0 and int(world.buildings[b]["roof"]) == level and Buildings.stair_up(world.buildings[b], level - 1) == cell


## 계단은 걸어서 오르내려요. 계단 칸을 지나는 만큼 몸이 높아지거나 낮아지고, 가운데를 넘으면 다음 층이에요.
## 그동안에도 조준하고 쏠 수 있고, 도로 물러설 수도 있어요.
func _on_stairs(before: Vector2, delta: float) -> void:
	var cell := world.cell_of(position)
	var want := 0.0
	if not is_stair(cell):
		_stair = Vector2i(-1, -1)
		_stair_done = false
	else:
		var mid := world.center_of(cell)
		if _stair != cell:
			_stair = cell
			_stair_done = false
			var d := before - mid
			_stair_from = Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
			var open := stair_front(cell)
			if open != Vector2i.ZERO:
				_stair_from = Vector2(open)
		if not _stair_done:
			var k := clampf(0.5 - (position - mid).dot(_stair_from) / WorldMap.TILE, 0.0, 1.0)
			var up := level == 0 and world.tile_at(cell) == "^"
			if k >= STAIR_TURN:
				_change_floor(up)
				return
			want = _storey(up) * k * (1.0 if up else -1.0)
			if world.thing_at(cell).get("id", "") == "mhole":
				want -= Underground.LIP * (1.0 - k)
			_rise = want
	if level == 0 and want == 0.0 and world.thing_at(cell).get("id", "") == "mstep":
		want = -Underground.LIP * underground.dip(cell, position) if underground != null else 0.0
	var was := level
	var ramp := Highway.tread(world, self) if level < 2 and world.floors.now == 0 else 0.0
	if level != was:                   # 비탈 꼭대기에서 층이 바뀌어도 몸의 높이는 그대로예요
		_rise -= level - was
		world.set_view_level(level)
	_rise = move_toward(_rise, want + ramp, delta * (2.2 if ramp == 0.0 else 6.0))
	lift = world.lift_of(level) + _rise


## 지금 층에서 다음 층까지의 높이
func _storey(up: bool) -> float:
	if world.slabs.has(_stair):
		return world.lift_of(1)                 # 내가 놓은 계단
	if world.building_at(_stair) < 0:
		return Underground.HALF * 2.0        # 지하철 입구
	var at := level if level > 0 else world.floors.now
	return absf(world.lift_of(at + (1 if up else -1)) - world.lift_of(at))


## 옥상이나 널빤지 다리에서 발을 헛디뎠어요. 아래 바닥까지 떨어지고, 높을수록 크게 다쳐요.
func _fall_off(step: Vector2) -> void:
	var cell := world.cell_of(position)
	var land := Vector2i(-1, -1)
	for reach in 9:
		var near := INF
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var c := cell + Vector2i(dx, dy)
				var d := world.center_of(c).distance_squared_to(position)
				if maxi(absi(dx), absi(dy)) == reach and d < near and world.roof_of(c) < level and world.walkable(c, world.roof_of(c)):
					near = d
					land = c
		if land.x >= 0:
			break
	if land.x < 0:
		position -= step   # 발 디딜 데가 아예 없는 곳이면 안 떨어져요
		return
	var down := world.roof_of(land)
	var drop := level - down
	_busy = true
	_pace = Vector2.ZERO
	_t = 0.0
	_dur = 0.3 * sqrt((world.lift_of(level) - world.lift_of(down)))
	_from = position
	var ahead := position + step.normalized() * RADIUS
	_to = ahead if world.can_stand(ahead, RADIUS, down) else world.center_of(land)
	_h_from = lift
	_h_to = world.lift_of(down)
	_end_level = down
	_arc = 0.0
	_end_noise = 90.0 if has_skill("roll") and drop == 1 else NOISE_DROP
	_end_xp = 0.0
	_fall = FALL_HURT[mini(drop, FALL_HURT.size() - 1)] * (1.0 + 0.6 * load_ratio()) * perk_f("fall", 1.0)
	if has_skill("roll"):
		_fall *= 0.0 if drop == 1 else 0.55
	pose = "air"
	building = false
	Sfx.play("whoosh")


## 은신 경험치: 달리지 않고, 나를 쫓지 않는 좀비 가까이를 지나갈 때 쌓여요.
func _sneak_xp(delta: float, moved: bool) -> void:
	if not moved or sprinting:
		return
	_sneak_t += delta
	if _sneak_t < 1.0:
		return
	_sneak_t = 0.0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(position)
		if d < 320.0:
			if z.state == Zombie.State.CHASE:
				return   # 들켰으면 은신이 아니에요
			gain_tree_xp("stealth", 2.0)
			return


## 프리러닝 동작의 대상 방향을 정해요.
## 벽이나 울타리, 지붕 끝에 막혔으면 그 막힌 쪽을 바라보는 걸로 쳐요.
func _update_facing(dir: Vector2, blocked_x: bool, blocked_y: bool) -> void:
	var dx := signi(roundi(dir.x))
	var dy := signi(roundi(dir.y))
	if blocked_x and not blocked_y:
		facing = Vector2i(dx, 0)
	elif blocked_y and not blocked_x:
		facing = Vector2i(0, dy)
	elif dx != 0 and dy != 0:
		if facing.x == dx or facing.y == dy:
			return
		facing = Vector2i(dx, 0)
	elif dx != 0:
		facing = Vector2i(dx, 0)
	elif dy != 0:
		facing = Vector2i(0, dy)


# ---------------------------------------------------------------- 프리러닝

func try_action() -> void:
	if _busy:
		return
	if not hauling.is_empty():
		message.emit("두 팔이 차 있다")
		return
	var a := _find_action()
	if a.has("do"):
		a["do"].call()
		return
	if not a.has("kind"):
		return
	if a["kind"] == "blocked":
		message.emit(a["msg"])
		return
	# 짐이 무거울수록 동작에 스태미나가 더 들어요.
	var cost: float = a["cost"] * (1.0 + 0.6 * load_ratio())
	if stamina < cost:
		message.emit("스태미나가 부족하다")
		return
	stamina -= cost
	if stamina <= 0.0:
		exhausted = true
	_snag = a["kind"] == "vault" and sprinting and randf() < trip_chance()
	_busy = true
	_t = 0.0
	_dur = a["time"]
	_from = position
	_to = a["target"]
	_h_from = lift
	_end_level = a["end_level"]
	_h_to = world.lift_of(_end_level)
	_arc = a["arc"]
	_end_noise = a["noise"]
	_end_xp = a["xp"]
	_fall = a.get("fall", 0.0)
	pose = "climb" if a["kind"] in ["pipe", "zip", "climb"] else "air"
	if a.get("sharp", false):
		hurt(5.0, ["l_shin", "r_shin", "l_hand", "r_hand"].pick_random())   # 철조망은 그냥 못 넘어요
	Sfx.play("whoosh")
	# 동작하는 동안은 대상 쪽을 바라봐요 (지도 방향 → 화면 방향).
	look = Vector2(facing.x - facing.y, facing.x + facing.y)


## 지금 바라보는 방향에서 할 수 있는 동작을 찾아요.
## 할 게 없으면 빈 Dictionary, 안내만 있으면 "hint"만 들어 있어요.
func _find_action() -> Dictionary:
	var cell := world.cell_of(position)
	var front := cell + facing
	if level == 1 and Loft.barred(world, cell, facing):
		return {}
	var t := world.tile_at(front)
	if not world.built.is_empty() or t == "M" or level == 1:
		var own := Carpentry.action(self)
		if not own.is_empty():
			return own
	if level == 0 and world.edge_of(cell) | world.edge_of(front) != 0:
		# 얇은 벽 앞: 문만 있어요
		var leaf := world.door_beside(cell, facing)
		return {"hint": "E: 문 열기"} if leaf.x >= 0 and world.tile_at(leaf) == "d" else ({} if leaf.x >= 0 else Panes.action(self))
	var surf := world.surface_of(front)
	var heavy := {"kind": "blocked", "msg": "짐이 너무 무거워서 줄에 매달릴 수 없다", "hint": "짐이 너무 무겁다"}

	if level == 0:
		if t == "d":
			return {"hint": "E: 문 열기"}
		if world.is_indoor(cell) or t == "o":
			return {}
		if t == "F" or t == "B" or t == "S" or (t == "J" and not Traces.THINGS[world.thing_at(world.thing_root(front))["id"]].has("sheer")) or world.parked.has(front):
			var beyond := front + facing
			# 세워 둔 차는 길이만큼 (두세 칸) 넘어가요.
			var extra := 0
			while world.parked.has(beyond) and extra < 3:
				beyond += facing
				extra += 1
			if world.walkable(beyond, 0):
				var quick := has_skill("quick_vault")
				# 키보다 높은 더미는 매달려서 기어올라요
				var high: bool = t == "J" and Traces.THINGS[world.thing_at(front)["id"]].has("high")
				return {
					"kind": "vault", "target": world.center_of(beyond),
					"cost": VAULT_COST * (0.6 if quick else 1.0) * (2.2 if high else 1.0), "time": (0.18 if quick else 0.28) * (3.4 if high else 1.0) + 0.12 * extra,
					"end_level": 0, "arc": 1.5 if high else 0.6, "noise": 100.0 if quick else NOISE_VAULT, "xp": XP_VAULT,
					"hint": "Space: 차 넘기" if world.parked.has(front) else ("Space: 기어올라 넘기" if high else "Space: 넘기"), "sharp": t == "J" and world.thing_at(front)["id"] == "wire",
				}
		return {}

	# 지붕 위: 걸어 둔 짚라인이 있으면 그것부터 타요.
	var zip := world.zipline_from(cell, facing)
	if not zip.is_empty() and world.walkable(zip["to"], zip["level"]):
		if load_ratio() > 1.0:
			return heavy
		var far: int = zip["len"]
		var up: bool = zip["level"] > level   # 낮은 쪽에서는 줄에 매달려 손으로 올라가요
		return {
			"kind": "zip", "target": world.center_of(zip["to"]),
			"cost": (10.0 + 3.0 * far if up else 6.0) * perk_f("zip_cost", 1.0), "time": 0.3 + (0.22 if up else 0.09) * far,
			"end_level": zip["level"], "arc": 0.0, "noise": NOISE_ZIP, "xp": XP_ZIP,
			"hint": "Space: 줄을 잡고 올라가기   /   X: 짚라인 걷기" if up else "Space: 짚라인 타기   /   X: 짚라인 걷기",
		}
	# 앞이 같은 높이면 그냥 걸으면 되고, 낮으면 걸어 나가는 순간 떨어져요. 배관을 탈 줄 알면 붙잡고 내려올 수 있어요.
	if surf < 0 or surf >= level or world.walkable(front, level) or not has_skill("pipe") or level - surf > 3 + int(perk_f("pipe_add", 0.0)):
		return {}
	return {
		"kind": "pipe", "target": world.center_of(front),
		"cost": 0.0, "time": 0.25 + 0.7 * (level - surf),
		"end_level": surf, "arc": 0.0, "noise": 90.0, "xp": XP_DROP,
		"hint": "Space: 배관 타고 내려가기",
	}


## 계단 가운데를 넘었어요: 층을 바꾸고, 그 층의 계단 칸에서 이어서 걸어요.
func _change_floor(going_up: bool) -> void:
	var fl := world.floors
	var b := world.building_at(_stair)
	if world.slabs.has(_stair):
		_stair_done = true
		level = 1 if going_up else 0
		_rise = _storey(going_up) * (1.0 - STAIR_TURN) * (-1.0 if going_up else 1.0)
		lift = world.lift_of(level) + _rise
		world.set_view_level(level)
		stamina = maxf(0.0, stamina - STAIR_COST)
		world.make_noise(position, NOISE_WALK * perk_f("step_noise", 1.0))
		return
	if b < 0:
		_go_under(going_up)
		return
	var was := Vector2i(fl.now, level)
	var top := int(world.buildings[b]["roof"])
	var to := top - 1 if level > 0 else (fl.now + 1 if going_up else fl.now - 1)
	var half := _storey(going_up) * (1.0 - STAIR_TURN)
	_stair_done = true
	fl.pull(position, level)
	level = 0
	if to >= top:
		fl.go(b, 0)
		level = top
	else:
		fl.go(b, to)
	if fl.landing(_stair, level).x < 0:
		# 나갈 자리가 막혀 있어요 (계단 앞의 바리케이드). 그대로 돌아서요.
		fl.go(b, was.x)
		level = was.y
		_rise = 0.0
		message.emit("계단 끝이 막혀 있다")
	else:
		_rise = -half if going_up else half
	_stair_out = fl.front(_stair, level)
	lift = world.lift_of(level) + _rise
	world.set_view_level(level)
	stamina = maxf(0.0, stamina - STAIR_COST)
	world.make_noise(position, NOISE_WALK * perk_f("step_noise", 1.0))
	gain_xp(XP_STAIRS)
	floor_changed.emit()


## 지하철 입구나 비상구의 계단: 땅 위와 땅속을 오가요 (underground.gd)
func _go_under(going_up: bool) -> void:
	_stair_done = true
	if underground == null or not underground.cross(_stair):
		_stair_out = stair_front(_stair)      # 막혔어요. 돌아서 나와요
		return
	_stair = world.cell_of(position)
	_stair_out = stair_front(_stair)
	_rise = (-1.0 if going_up else 1.0) * Underground.HALF
	lift = _rise
	stamina = maxf(0.0, stamina - STAIR_COST)
	world.make_noise(position, NOISE_WALK * perk_f("step_noise", 1.0))
	gain_xp(XP_STAIRS)
	floor_changed.emit()


## 불러오거나 다시 태어난 뒤: 있던 층으로 돌아가고, 설 수 없는 자리면 가까운 빈 칸으로 옮겨요.
func settle() -> void:
	var b := world.building_at(world.cell_of(position))
	if _saved_floor > 0 and level == 0 and b >= 0 and _saved_floor < int(world.buildings[b]["roof"]) and world.buildings[b]["st"]:
		world.floors.go(b, _saved_floor)
		floor_changed.emit()
	_saved_floor = 0
	if vehicle != null or can_stand_here():
		return
	var here := world.cell_of(position)
	if level > 0 and world.walkable(here, level):
		position = world.center_of(here)
		return
	for reach in range(0, 40):
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				if maxi(absi(dx), absi(dy)) == reach and world.walkable(here + Vector2i(dx, dy), 0):
					position = world.center_of(here + Vector2i(dx, dy))
					level = 0
					lift = 0.0
					world.set_view_level(0)
					return


func _advance_action(delta: float) -> void:
	_t += delta
	var p := clampf(_t / _dur, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, p)
	position = _from.lerp(_to, e)
	lift = lerpf(_h_from, _h_to, e) + _arc * sin(PI * p)
	if p >= 1.0:
		_busy = false
		pose = ""
		level = _end_level
		lift = _h_to
		world.set_view_level(level)
		world.make_noise(position, _end_noise)
		Sfx.play("land", null, -6.0 if _end_noise < 130.0 else 0.0)
		gain_xp(_end_xp)
		if _fall > 0.0:
			# 두 다리가 나눠서 받아요. 높은 데서 떨어지면 허벅지까지 다쳐요.
			var hit := _fall
			_fall = 0.0
			Sfx.play("break")
			if hit < 30.0:
				hurt(hit, ["l_foot", "r_foot", "l_shin", "r_shin"].pick_random(), true)
			else:
				for part: String in ["l_shin", "r_shin", "l_thigh" if randf() < 0.5 else "r_thigh"]:
					hurt(hit / 3.0, part, true)
		if _snag:
			_snag = false
			topple((_to - _from).normalized(), true)


# ---------------------------------------------------------------- 넘어지기

const FALL_TIME := 0.42            # 바닥에 닿기까지
const RISE_TIME := 0.75            # 일어나는 데
const TRIP_LIE := 0.25             # 발이 걸려 엎어졌을 때 누워 있는 시간
const KNOCK_LIE := 0.6             # 떠밀려 나자빠졌을 때
const TRIP := 0.15                 # 달리다가 무언가를 넘을 때 발이 걸릴 확률 (몸 상태에 따라 늘어요)
const STEADY_TIME := 3.5           # 일어나고 나서 이만큼은 다시 안 넘어져요 (계속 못 일어나지 않게)
var down_t := -1.0                 # 0 이상이면 넘어져 있는 중
var _down_front := true            # 앞으로 엎어졌는지
var _down_way := Vector2.ZERO      # 몸이 밀려가는 쪽
var _down_lie := 0.0
var _steady := 0.0
var _snag := false                 # 지금 넘는 것에 발이 걸렸어요
var _stumble_cell := Vector2i(-1, -1)


## 달리다가 무언가를 넘을 때 발이 걸릴 확률. 지치고, 짐이 많고, 다리가 아프고, 어두우면 커져요
func trip_chance() -> float:
	var k := TRIP + 0.16 * load_ratio() + 0.3 * limp() + 0.12 * drowsy()
	if stamina < max_stamina() * 0.25:
		k += 0.12
	if world.darkness > 0.6 and not has_light():
		k += 0.1
	return clampf(k * (1.0 - 0.07 * fr_level) * (0.6 if has_skill("quick_vault") else 1.0) * perk_f("trip", 1.0), 0.0, 0.65)


## 센 놈에게 맞았을 때. chance = 버티지 못하고 나자빠질 확률. 넘어졌으면 true
func knock(from: Vector2, chance: float) -> bool:
	var k := chance * perk_f("knock", 1.0) * (1.0 + 0.3 * limp()) * (0.25 if block_t <= 0.0 else 1.0)      # 방패로 막 받아 낸 참이면 잘 버텨요
	if randf() >= k:
		return false
	return topple((position - from).normalized(), false)


## 넘어져요. way = 몸이 쏠리는 쪽 (지도 방향), front = 앞으로 엎어지는지
func topple(way: Vector2, front: bool) -> bool:
	if dead or away or asleep or god or _busy or vehicle != null or _steady > 0.0 or is_stair(world.cell_of(position)):
		return false
	_busy = true
	aiming = false
	sprinting = false
	moving = false
	throwing = ""
	_pace = Vector2.ZERO
	down_t = 0.0
	_down_front = front
	_down_way = way
	_down_lie = (TRIP_LIE if front else KNOCK_LIE) * perk_f("get_up", 1.0)
	var face := way if front else -way      # 떠밀리면 때린 쪽을 보며 뒤로 넘어가요
	if face != Vector2.ZERO:
		look = Vector2(face.x - face.y, face.x + face.y).normalized()
	pose = "trip" if front else "knock"
	Sfx.play("whoosh")
	return true


## 지금 동작이 얼마나 지났는지 (0~1, 그리기용)
func down_part() -> float:
	if down_t < FALL_TIME + _down_lie:
		return clampf(down_t / FALL_TIME, 0.0, 1.0)
	return clampf((down_t - FALL_TIME - _down_lie) / (RISE_TIME * perk_f("get_up", 1.0)), 0.0, 1.0)


func _lie(delta: float) -> void:
	var was := down_t
	down_t += delta
	if down_t < FALL_TIME * 1.2:
		# 쏠리던 대로 조금 미끄러져요
		var step := _down_way * delta * (150.0 if _down_front else 95.0) * (1.0 - down_t / (FALL_TIME * 1.2))
		for one: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if world.can_stand(position + one, RADIUS, level):
				position += one
	if was < FALL_TIME and down_t >= FALL_TIME:
		Sfx.play("land", null, 2.0)
		Sfx.play("break", null, -9.0)
		world.make_noise(position, 110.0)
		get_tree().call_group("fx_shake", "shake", 6.0)
		if _down_front:
			hurt(2.0, ["l_hand", "r_hand", "l_shin", "r_shin"].pick_random(), true)      # 까진 정도예요
	var up_at := FALL_TIME + _down_lie
	if down_t >= up_at:
		pose = "rise" if _down_front else "riseb"
	if down_t >= up_at + RISE_TIME * perk_f("get_up", 1.0):
		down_t = -1.0
		_busy = false
		pose = ""
		_steady = STEADY_TIME


## 달리다가 바닥에 누운 것에 걸려요 (corpses.gd)
func _stumble() -> void:
	var cell := world.cell_of(position)
	if not sprinting or cell == _stumble_cell:
		return
	_stumble_cell = cell
	if corpses != null and corpses.lies_at(position, level) and randf() < trip_chance() * 0.6:
		topple(Vector2(look.x + look.y, look.y - look.x).normalized(), true)


# ---------------------------------------------------------------- 전투

## 마우스가 가리키는 바닥 쪽 방향 (게임 좌표)
func _aim_dir() -> Vector2:
	var to := mark() - position
	if to.length() < 1.0:
		return Vector2(facing)
	return to.normalized()


var _aimed := Vector2.RIGHT       # 바로 앞에 겨누고 있던 쪽
var _mark := Vector2.ZERO         # mark()가 마지막으로 셈한 자리와 그때
var _mark_key := []

var lens := Vector2.INF          # 영상을 찍을 때 마우스 대신 쓰는 자리 (게임 속 화면 좌표, tools/art/film.gd)

## 마우스가 있는 자리 (게임 속 화면 좌표)
func pointer() -> Vector2:
	return lens if lens.is_finite() else get_global_mouse_position()


## 마우스가 겨눈 자리 (게임 좌표). 몸 위에 커서를 올리면 그놈이 선 자리예요.
## 아니면 커서를 가슴 높이로 쳐요. 터지는 것은 커서가 가리킨 바닥을 노려요.
func mark() -> Vector2:
	var at := pointer()
	var key := [Engine.get_process_frames(), at, position]
	if key != _mark_key:
		_mark_key = key
		_mark = mark_of(at)
	return _mark


var _mark_on: Node2D = null       # 마우스가 가리키는 몸

## 겨눈 채 치거나 쏘면 맞을 놈. 둘레에 붉은 테두리가 보여요 (iso_view.gd)
func marked() -> Node2D:
	if not aiming or dead or vehicle != null:
		return null
	if gun_in_hand() != "":
		mark()
		return _mark_on if is_instance_valid(_mark_on) else null
	var best: Node2D = null
	for z: Node2D in _zombies_in_front(_aim_dir(), float(Gear.WEAPONS[equipped]["reach"]) * arm_f("reach", 1.0)):
		if best == null or z.position.distance_squared_to(position) < best.position.distance_squared_to(position):
			best = z
	return best


func mark_of(at: Vector2) -> Vector2:
	var best := INF
	var on := Vector2.ZERO
	_mark_on = null
	for z: Node2D in _foes():
		if z.is_queued_for_deletion() or z.get("level") < 0 or absf(z.position.x - position.x) > 2400.0 or absf(z.position.y - position.y) > 2400.0:
			continue
		var foot := world.iso(z.position) - Vector2(0, float(z.get("lift")) * WorldMap.LOW_H)
		var tall := 58.0
		var wide := 15.0
		if z is Animal:
			wide = clampf(float(z.info()["body"]), 6.0, 24.0)
			tall = wide * 2.2
		elif z is Zombie:
			wide *= maxf(1.0, z.size())
			tall *= maxf(1.0, z.size())
			if z.floored > 0.0:
				tall = 20.0
				wide = 26.0
		var off := at - foot
		if absf(off.x) <= wide and off.y <= 6.0 and off.y >= -tall and absf(off.x) - foot.y * 0.01 < best:
			best = absf(off.x) - foot.y * 0.01
			on = z.position
			_mark_on = z
	if best < INF:
		return on
	var id := gun_in_hand()
	if id != "" and gun(id)["blast"] > 0.0:
		return world.from_iso(at)
	return world.from_iso(at + Vector2(0, CHEST + lift * WorldMap.LOW_H))


func _can_fight() -> bool:
	return hauling.is_empty() and not _busy and not away and _act_cooldown <= 0.0


## 겨눈 방향 앞쪽, 닿는 거리 안에 있는 좀비들
func _zombies_in_front(dir: Vector2, reach: float, spread := Melee.SPREAD) -> Array:
	var found: Array = []
	for z: Node2D in _foes():
		# 같은 높이에 있는 적만 닿아요.
		if z.is_queued_for_deletion() or z.get("level") != level or (z is Raider and z.climb_t >= 0.0):
			continue
		var to := z.position - position
		if to.length() <= reach and to.normalized().dot(dir) >= spread \
				and world.reach_clear(position, z.position, level):
			found.append(z)
	return found


## 내 무기에 맞을 수 있는 것들
func _foes() -> Array:
	# 내가 기르는 짐승은 안 때려요
	return get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders") \
		+ Animal.targets(get_tree()).filter(func(a: Animal) -> bool: return a.rec.is_empty())


## 몸을 디디고 휘두르거나 찌르거나 미는 중인지
func swinging() -> bool:
	return rooted and swing_t > 0.0


## stand = 발을 멈추고 치는 것인지. 총은 걸으면서도 쏴요
func _start_swing(kind: String, dir: Vector2, cooldown: float, stand := true) -> void:
	swing_kind = kind
	rooted = stand and kind != "shoot"
	swing_len = clampf(cooldown * 0.7, 0.26, 0.42) if rooted else 0.22
	swing_t = swing_len
	_act_cooldown = cooldown
	look = Vector2(dir.x - dir.y, dir.x + dir.y)


## 왼쪽 클릭: 든 무기로 공격해요. 근접 무기는 휘두르고, 총은 쏴요.
func attack(dir: Vector2) -> void:
	vit.loud = 5.0                     # 좀비인 척하다가도 치거나 쏘면 들통나요
	building = false
	if not _can_fight() or vit.cutting != "":
		return
	var id := _attack_hand()
	if id == "fists" and Grip.stomp(self, dir):
		return
	var w: Dictionary = Gear.WEAPONS[id]
	if w["gun"]:
		_shoot(dir, w, id)
		return
	if Hurl.ready(self, id):
		axes.toss(dir, id)
		return
	# 양손에 하나씩 들면 번갈아 휘둘러서 더 빨라요. 대신 왼손은 힘이 덜 실려요. 팔을 다치면 느려지고 약해져요.
	var both: bool = off_hand != "" and off_hand != Shield.ID and not Gear.WEAPONS[off_hand]["gun"] and not Gear.WEAPONS[equipped]["gun"] and equipped != "fists"
	_left_next = both and id != off_hand
	Melee.swing(self, dir, id, (0.7 if both and id == off_hand else 1.0) * (1.0 - 0.4 * arm_pain()), (0.72 if both else 1.0) * (1.0 + 0.4 * arm_pain()))


## 밟고 있는 바닥에 맞는 발소리
func _floor_sound() -> String:
	var t := world.tile_at(world.cell_of(position))
	if world.floors.now > 0 or t in ["f", "o"]:
		return "step_wood"
	if level > 0:
		return "step"
	if world.depth_at(position) > 0.08:
		return "wade"
	if world.snowing() and world.rain > 0.0 or world.drift > 0.25 and not sheltered():
		return "step_snow"
	return "step_grass" if t in [",", ":"] else "step"


## 앞에 적이 없고 닫힌 문이 있으면 문을 때려요. 바리케이드나 울타리는 못 부숴요
func _bash_door(dir: Vector2, w: Dictionary, k := 1.0) -> bool:
	if level != 0 or equipped == "fists":
		return false
	var cell := world.cell_of(position + dir * 40.0)
	if world.tile_at(cell) != "d" or (world.is_base(cell) and not (locks != null and locks.locked(cell))):
		return false
	world.damage_barrier(cell, w["damage"] * 0.22 * k)
	world.make_noise(position, 260.0)
	return true


## 이번에 쓸 손의 무기. 한 손에만 총이 있으면 조준할 때는 총, 아닐 때는 다른 손을 써요.
func _attack_hand() -> String:
	if off_hand in ["", Shield.ID] or not weapons.has(off_hand):
		return equipped
	var gun_r: bool = Gear.WEAPONS[equipped]["gun"]
	var gun_l: bool = Gear.WEAPONS[off_hand]["gun"]
	if gun_r != gun_l:
		return equipped if gun_r == aiming else off_hand
	if equipped == "fists":
		return off_hand
	return off_hand if _left_next else equipped


## 손에 든 총 (없으면 빈 글)
func gun_in_hand() -> String:
	if Gear.WEAPONS[equipped]["gun"]:
		return equipped
	return off_hand if off_hand != "" and Gear.WEAPONS[off_hand]["gun"] else ""


## 근접 무기는 맞힐 때마다 닳고, 다 닳으면 부서져요.
func _wear_weapon(id: String) -> void:
	if not weapons.has(id) or Gear.WEAPONS[id]["durability"] <= 0:
		return
	weapons[id] -= 1
	if weapons[id] <= 0:
		message.emit("%s이(가) 부서졌다" % Gear.WEAPONS[id]["name"])
		Sfx.play("break")
		var was_right := equipped == id
		_lose_weapon(id)
		if was_right:
			cycle_weapon()


## 무기가 없어졌을 때 (부서지거나, 싣거나, 버리거나)
func _lose_weapon(id: String) -> void:
	weapons.erase(id)
	if off_hand == id:
		off_hand = ""
	if equipped == id:
		equipped = "fists"
		reload_t = 0.0


## 옷이나 방어구가 없어졌을 때. 몸과 머리는 남은 것 중 가장 좋은 것으로 갈아입어요.
func _lose_armor(id: String) -> void:
	armors.erase(id)
	cloth.erase(id)
	var slot: String = Gear.ARMORS[id]["slot"]
	if worn.get(slot, "") != id:
		return
	_put_on(slot, "")
	if slot == "body" or slot == "head":
		for other: String in armors:
			if Gear.ARMORS[other]["slot"] == slot:
				give_armor(other)


## 쓰는 중인 물건인지 (손에 들었거나 입고 있는 것)
func in_use(item: String) -> bool:
	var id := item.substr(2)
	if item.begins_with("w:"):
		return id == equipped or id == off_hand
	return item.begins_with("a:") and worn.get(Gear.ARMORS[id]["slot"], "") == id


func _put_on(slot: String, id: String) -> void:
	if id == "":
		worn.erase(slot)
	else:
		worn[slot] = id
	refresh_perks()


## 소지품 창: 옷이나 방어구를 입거나 벗어요.
func wear(id: String) -> void:
	var slot: String = Gear.ARMORS[id]["slot"]
	_put_on(slot, "" if worn.get(slot, "") == id else id)
	Sfx.play("ui")


## 소지품 창: 무기를 한 손에 들거나 내려놔요. left = 왼손. 방패는 언제나 왼손이에요
func hold(id: String, left: bool) -> void:
	left = left or id == Shield.ID
	reload_t = 0.0
	Sfx.play("ui")
	if not can_hold(id, left):
		message.emit("남은 손으로는 들 수 없다")
		return
	if left:
		if off_hand == id:
			off_hand = ""
			return
		if id in Gear.TWO_HANDED:
			message.emit("두 손으로 들어야 한다")
			return
		if equipped == id or equipped in Gear.TWO_HANDED:
			equipped = "fists"
		off_hand = id
		return
	if equipped == id:
		equipped = "fists"
		return
	_take_right(id)


## 손을 잃으면 하나만 들 수 있어요. 갈고리를 달면 두 손 무기도 받칠 수 있고, 두 손을 다 잃으면 아무것도 못 들어요
func can_hold(id: String, left: bool = false) -> bool:
	var lost := vit.hands_lost()
	if lost == 0 or id == "fists":
		return true
	return not left and (lost < 2 or vit.hooked()) and (not id in Gear.TWO_HANDED or vit.hooked())


## 손을 잃었을 때: 더는 못 드는 것을 놓아요
func drop_unholdable() -> void:
	if off_hand != "" and not can_hold(off_hand, true):
		off_hand = ""
	if not can_hold(equipped):
		equipped = "fists"
	reload_t = 0.0


func _take_right(id: String) -> void:
	if not can_hold(id):
		return
	equipped = id
	if off_hand == id or id in Gear.TWO_HANDED:
		off_hand = ""


## 부착물과 사격 기술까지 셈한 그 무기의 수치
func gun(id: String) -> Dictionary:
	if not _tuned.has(id):
		var w: Dictionary = Arsenal.tuned(Gear.WEAPONS[id], gun_mods.get(id, {})).duplicate()
		if w["gun"]:
			w["range"] *= perk_f("gun_range", 1.0)
			w["aim_t"] *= perk_f("aim_time", 1.0)
			w["recoil"] *= perk_f("recoil", 1.0)
			w["sway"] = lerpf(1.0, w["sway"], perk_f("sway", 1.0))
			w["pierce"] += int(perk_f("gun_pierce", 0.0))
		_tuned[id] = w
	return _tuned[id]


## 가방 속 부착물을 손에 든 총에 달아요. 그 자리에 있던 것은 가방으로 돌아와요
func attach(mod: String) -> void:
	var id := gun_in_hand()
	if id == "":
		message.emit("부착물을 달 총을 먼저 들어야 한다")
		return
	if mods.get(mod, 0) <= 0 or not Arsenal.fits(id, mod):
		message.emit("%s에는 안 맞는다" % Gear.WEAPONS[id]["name"])
		return
	var slot: String = Arsenal.MODS[mod]["slot"]
	detach(id, slot)
	add_item("mod:" + mod, -1)
	if not gun_mods.has(id):
		gun_mods[id] = {}
	gun_mods[id][slot] = mod
	_tuned.erase(id)
	reload_t = 0.0
	Sfx.play("reload")


func detach(id: String, slot: String) -> void:
	if not gun_mods.get(id, {}).has(slot):
		return
	add_item("mod:" + gun_mods[id][slot], 1)
	gun_mods[id].erase(slot)
	if gun_mods[id].is_empty():
		gun_mods.erase(id)
	_tuned.erase(id)
	reload_t = 0.0
	# 작은 탄창으로 돌아오면 넘치는 탄은 가방에 넣어요
	var over: int = mags.get(id, 0) - gun(id)["mag"]
	if over > 0:
		mags[id] -= over
		add_item("ammo:" + Gear.WEAPONS[id]["ammo"], over)
	Sfx.play("reload")


## 총을 내놓기 전에: 든 탄과 단 부착물을 빼서 내가 가져요
func unload(id: String) -> void:
	for slot: String in gun_mods.get(id, {}).keys():
		detach(id, slot)
	if mags.get(id, 0) > 0:
		add_item("ammo:" + loaded(id), mags[id])
	mags.erase(id)
	tips.erase(id)


## 활에 독화살을 메겼으면 여기 적혀 있어요. 무기 → 화살의 갈래
var tips := {}
var tipped := true                # 독화살이 있으면 그것부터 메기는지 (R키나 소지품 창에서 바꿔요)

## 지금 재어 둔 탄이나 화살의 갈래
func loaded(id: String) -> String:
	return tips.get(id, Gear.WEAPONS[id]["ammo"])


## 이 무기에 쓸 수 있는데 가방에 남아 있는 갈래들. 먼저 쓸 것부터
func spare_ammo(id: String) -> Array:
	var plain: String = Gear.WEAPONS[id]["ammo"]
	var all: Array = [plain + "_v", plain] if tipped else [plain, plain + "_v"]
	return all.filter(func(k: String) -> bool: return ammo.get(k, 0) > 0)


## 활에서 화살을 빼서 이 갈래로 다시 메겨요
func nock(kind: String) -> void:
	var id := gun_in_hand()
	if id == "":
		return
	tipped = kind != Gear.WEAPONS[id]["ammo"]
	if mags.get(id, 0) > 0:
		add_item("ammo:" + loaded(id), mags[id])
		mags[id] = 0
	reload_t = 0.0
	start_reload()


## 사격 레벨이 오를수록 손이 덜 떨려요 (1 = 처음 잡아 본 사람)
func gun_hand() -> float:
	return lerpf(1.0, 0.45, clampf(level_of("gun") / 10.0, 0.0, 1.0))


## 이 총이 다 가라앉을 때까지 겨누고 있어야 하는 시간
func hold_secs(w: Dictionary) -> float:
	return HOLD * float(w["aim_t"]) * lerpf(1.0, 0.6, clampf(level_of("gun") / 10.0, 0.0, 1.0))


## 지금 쏘면 얼마나 빗나갈 수 있는지 (라디안)
func gun_spread(w: Dictionary) -> float:
	return _gun_spread(w) * vit.shake_of()


func _gun_spread(w: Dictionary) -> float:
	# 총이 퍼지는 것에 손떨림이 더해져요. 각도라서 멀수록 크게 빗나가요. 처음에 빨리, 갈수록 천천히 가라앉아요
	var held := 1.0 - pow(1.0 - clampf(aim_time / hold_secs(w), 0.0, 1.0), 2.0)
	var calm := lerpf(1.0, 0.45 * float(w["aimed"]), held) if aiming else 1.8 * float(w["hip"])
	# 정밀한 총도 막 겨눴거나 안 겨누고 쏘면 소용없어요
	var fine := sqrt(minf(float(w["spread"]), 0.0625))
	var rough := maxf(fine, 0.14)
	var hand := lerpf(TREMBLE_UP * rough, float(w["aimed"]) * fine, held) if aiming else TREMBLE_HIP * float(w["hip"]) * rough
	hand *= TREMBLE * gun_hand()
	var walk: float = w["sway"] if moving else 1.0
	return ((w["spread"] * calm + hand) * walk + kick) * (1.4 if two_guns() else 1.0) * perk_f("gun_spread", 1.0) * (1.0 + arm_pain()) * (1.3 if off_hand == Shield.ID else 1.0)      # 방패를 들면 한 손으로 쏴요


## 양손에 총을 하나씩 들었는지
func two_guns() -> bool:
	return off_hand != "" and Gear.WEAPONS[off_hand]["gun"] and Gear.WEAPONS[equipped]["gun"]


## 조준경으로 앞을 얼마나 더 내다보는지 (0 = 그대로). main.gd가 화면을 그만큼 옮겨요
func look_ahead() -> float:
	var id := gun_in_hand()
	return float(gun(id)["lead"]) if aiming and id != "" and vehicle == null else 0.0


## 겨눈 총에 조명이 달려 있는지
func lamp_on_gun() -> bool:
	return aiming and gun_in_hand() != "" and gun(gun_in_hand())["lamp"]


## 연발총은 왼쪽 버튼을 누르고 있는 동안 이어서 나가요
func _hold_trigger() -> void:
	if not _trigger:
		return
	if not Keys.down(Keys.ATTACK):
		_trigger = false
		return
	var id := _attack_hand()
	if Gear.WEAPONS[id].get("auto", false) and _can_fight() and reload_t <= 0.0 and mags.get(id, 0) > 0:
		attack(_aim_dir())


## 총을 쏴요. 겨눈 방향으로 곧게 날아가 처음 맞는 적을 맞혀요. 소리가 아주 멀리 퍼져요.
## 쏠 때마다 반동이 쌓여서 다음 발이 더 빗나가요. 조준하고, 멈춰 서고, 끊어서 쏘면 덜해요.
func _shoot(dir: Vector2, _base: Dictionary, id: String) -> void:
	if reload_t > 0.0:
		return
	if mags.get(id, 0) <= 0:
		Sfx.play("empty")
		start_reload()
		return
	var w := gun(id)
	mags[id] -= 1
	# 양손에 권총을 들면 번갈아 쏴서 빠르지만 잘 안 맞아요
	var both := two_guns()
	_left_next = both and id != off_hand
	_start_swing("shoot", dir, w["cooldown"] * (0.55 if both else 1.0))
	Sfx.play("quiet" if w["quiet"] else w["sound"], null, w["db"], w["pitch"])
	world.make_noise(position, w["noise"])
	var spread := gun_spread(w)
	var way := dir.rotated(drift)
	var jolt: float = w["recoil"] * (1.0 if aiming else 1.35) * (float(w["still"]) if aiming and not moving else 1.0) * lerpf(1.0, perk_f("gun_spread", 1.0), 0.5) * (1.0 + arm_pain())
	kick = minf(KICK_MAX, kick + jolt)
	if aiming:
		aim_time = maxf(0.01, minf(aim_time, hold_secs(w)) - jolt * 9.0)      # 쏠 때마다 겨눔이 흐트러져서, 막 쏘면 안 맞아요
	drift = clampf(drift + randf_range(-0.6, 0.6) * jolt, -0.3, 0.3)
	if w["string"]:
		_loose(way.rotated(randf_range(-spread, spread)), w, loaded(id))
		return
	get_tree().call_group("fx_shake", "shake", clampf(jolt * 34.0, 0.8, 11.0))
	if w["proto"] != "":
		Proto.fire(self, way.rotated(randf_range(-spread, spread)), w)
		return
	if w["blast"] <= 0.0 and w["ammo"] != "caseless" and randf() < 0.7:
		_drop_brass(way)
	if w["blast"] > 0.0:
		_launch(way.rotated(randf_range(-spread, spread) * 0.5), w)
		return
	var pellets: int = w["pellets"]
	for i in pellets:
		var d: Vector2 = way.rotated(randf_range(-spread, spread))
		var end := _bullet_end(d, w["range"])
		var hits := _on_line(d, position.distance_to(end) if level == 0 else float(w["range"]))
		var pierce: int = w["pierce"]
		for k in mini(hits.size(), pierce):
			var z: Node2D = hits[k]
			if k == pierce - 1:
				end = z.position
			# 꿰뚫고 나간 탄은 힘이 조금씩 빠져요
			z.call("hurt", w["damage"] * perk_f("gun_damage", 1.0) * _first_shot(z) * pow(0.8, k), position)
			gain_tree_xp("gun", 3.0)
		get_tree().call_group("fx_view", "tracer", position, end, lift)


## 나를 못 본 놈에게 쏜 첫 발 (기술 "첫 발")
func _first_shot(z: Node2D) -> float:
	return perk_f("gun_unseen", 1.0) if z is Zombie and z.state != Zombie.State.CHASE else 1.0


## 쏜 화살: 맞은 몸에 박혔다가 쓰러지면 그 자리에, 빗나가면 땅에 남아요. 지나가면서 도로 주워요.
## [자리, 층, 높이, 갈래, 꽂힌 방향]
var quills: Array = []
const QUILLS_MAX := 80
const UNSEEN := 1.7               # 나를 못 본 놈에게는 이만큼 깊이 박혀요

## 시위를 놓아요. 겨눈 곳을 조금 지나서 떨어져요
func _loose(d: Vector2, w: Dictionary, kind: String) -> void:
	stamina = maxf(0.0, stamina - w["pull"] * (1.0 + arm_pain()))
	var reach := minf(w["range"], (_aim_far if _aim_far < INF else float(w["range"])) + randf_range(60.0, 190.0))
	var end := _bullet_end(d, reach)
	var wall := level == 0 and end.distance_to(position) < reach - 6.0
	var hits := _on_line(d, position.distance_to(end) if level == 0 else reach).slice(0, w["pierce"])
	var ways := Vector2(d.x - d.y, d.x + d.y).angle()
	var spent := false
	for k in hits.size():
		var z: Node2D = hits[k]
		var dmg: float = w["damage"] * perk_f("gun_damage", 1.0) * _first_shot(z) * pow(0.75, k)
		var blind: bool = z is Zombie and (z.dozing or z.state != Zombie.State.CHASE)
		if blind and not z.heavy():
			dmg *= UNSEEN
		Sfx.play("thud", z.position)
		if k == int(w["pierce"]) - 1 or k == hits.size() - 1 and randf() < 0.65:      # 센 활은 뚫고 나가기도 해요
			end = z.position
			spent = true
			if randf() > 0.22:
				_stick(z, kind, ways)
		z.call("hurt", dmg, position)
		if kind != w["ammo"] and Melee._up(z):
			Venom.infect(self, z, blind)
		if z is Animal:
			_spill(z)              # 짐승은 쓰러져도 그 자리에 남아 있어요
		gain_tree_xp("gun", 3.0)
	get_tree().call_group("fx_view", "shaft", position, end, lift, kind)
	if not spent and not (wall and randf() < 0.5):
		if wall:
			Sfx.play("thud", end, -6.0)
			end -= d * 10.0
		_drop_quill(end, kind, ways)
	if not spare_ammo(_attack_hand()).is_empty() and mags.get(_attack_hand(), 0) <= 0:
		start_reload()


## 몸에 박힌 화살. 그놈이 쓰러질 때 그 자리에 떨어져요
func _stick(z: Node2D, kind: String, ways: float) -> void:
	if not z.has_meta("quills"):
		z.set_meta("quills", [])
		z.tree_exiting.connect(func() -> void: _spill(z))
	z.get_meta("quills").append([kind, ways - (z.get_meta("yaw") if z.has_meta("yaw") else (z.get("look") as Vector2).angle() if z.get("look") is Vector2 else 0.0)])


func _spill(z: Node2D) -> void:
	if not is_instance_valid(self) or not is_inside_tree() or not z.has_meta("quills") or z.get("health") > 0.0:
		return
	for q: Array in z.get_meta("quills"):
		_drop_quill(z.position + Vector2(randf_range(-9, 9), randf_range(-9, 9)), q[0], randf() * TAU)
	z.remove_meta("quills")


func _drop_quill(at: Vector2, kind: String, ways: float) -> void:
	var on := level if level > 0 and world.can_stand(at, 2.0, level) else 0
	if on == 0 and (world.depth_at(at) > 0.1 or not world.can_stand(at, 2.0, 0)):
		return
	quills.append([at, world.floors.now if on == 0 else 0, on, kind, ways])
	if quills.size() > QUILLS_MAX:
		quills.pop_front()


func _pick_quills() -> void:
	if quills.is_empty() or sprinting or vehicle != null or dead or away:
		return
	for i in range(quills.size() - 1, -1, -1):
		var q: Array = quills[i]
		if q[2] == level and q[1] == (world.floors.now if level == 0 else 0) and position.distance_squared_to(q[0]) < 30.0 * 30.0:
			quills.remove_at(i)
			add_item("ammo:" + q[3], 1)
			Sfx.play("pickup", position, -10.0)


## 빈 탄피는 오른쪽으로 튀어서 바닥에 구르고, 걸어서 지나가면 주워요. 물에 빠진 것은 못 찾아요. [자리, 층, 높이]
var brass: Array = []
const BRASS_MAX := 160

func _drop_brass(way: Vector2) -> void:
	var at := position + way.rotated(PI * 0.5) * randf_range(14.0, 34.0) - way * randf_range(0.0, 12.0)
	if world.depth_at(at) > 0.1 or not world.can_stand(at, 2.0, level):
		return
	brass.append([at, world.floors.now if level == 0 else 0, level])
	if brass.size() > BRASS_MAX:
		brass.pop_front()


func _pick_brass() -> void:
	if brass.is_empty() or sprinting or vehicle != null or dead or away:
		return
	var n := 0
	for i in range(brass.size() - 1, -1, -1):
		var b: Array = brass[i]
		if b[2] == level and b[1] == (world.floors.now if level == 0 else 0) and position.distance_squared_to(b[0]) < 30.0 * 30.0:
			brass.remove_at(i)
			n += 1
	if n > 0:
		add_item("casing", n)
		Sfx.play("pickup", position, -10.0)


## 이 방향으로 쏘면 어디까지 날아가는지. 땅에서는 벽에 막히고, 지붕 위에서는 내려다보고 쏠 수 있어요
func _bullet_end(d: Vector2, reach: float) -> Vector2:
	var far := position + d * reach
	if level == 1 and not world.lofts.is_empty():
		return position + d * reach * Loft.stop(world, position, far, true)
	if level != 0 or world.sight_clear(position, far):
		return far
	var ok := 0.0
	var no := reach
	for i in 7:
		var mid := (ok + no) * 0.5
		if world.sight_clear(position, position + d * mid):
			ok = mid
		else:
			no = mid
	return position + d * ok


## 이 방향, 이 거리 안의 줄 위에 있는 적을 가까운 순서로
func _on_line(d: Vector2, reach: float) -> Array:
	var found: Array = []
	for z: Node2D in _foes():
		var to := z.position - position
		var along := to.dot(d)
		# level < 0 = 같은 건물의 다른 층에 있어요. 작은 짐승은 맞히기 어려워요
		var wide := 15.0 if not z is Animal else clampf(float(z.info()["body"]), 5.0, 15.0)
		if z is Zombie:
			wide *= maxf(1.0, z.size())
		if along > 0.0 and along <= reach + 12.0 and absf(to.cross(d)) <= wide and z.get("level") >= 0:
			found.append([along, z])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(e: Array) -> Node2D: return e[1])


## 로켓이나 유탄: 겨눈 곳까지 날아가고, 그 전에 벽이나 적에 닿으면 거기서 터져요. 가까이서 쏘면 나도 다쳐요!
func _launch(d: Vector2, w: Dictionary) -> void:
	var spot := _bullet_end(d, minf(w["range"], _aim_far))
	var first := _on_line(d, position.distance_to(spot))
	if not first.is_empty():
		spot = first[0].position
	var secs: float = position.distance_to(spot) / float(w["fly"])
	get_tree().call_group("fx_view", "rocket", position, spot, secs, lift, w["ammo"] == "40mm")
	Blast.drop(self, spot, w["blast"], w["damage"] * perk_f("gun_damage", 1.0), secs)


## R키: 재장전. 탄창이 비면 저절로 시작해요.
func start_reload() -> void:
	if vehicle != null:
		if not vehicle.mg.is_empty():
			Roofgun.reload(self, vehicle)
		elif Sentry.on(vehicle) and Sentry.rounds(vehicle) < Sentry.GUNS["autogun"]["cap"]:
			var n := Sentry.load_car(self, vehicle)
			message.emit("%s %d발을 채웠다" % [Arsenal.AMMO["556"]["name"], n] if n > 0 else "5.56mm 탄이 없다")
		return
	var id := gun_in_hand()
	if id == "" or reload_t > 0.0:
		return
	# 양손에 총이 있으면 빈 쪽부터
	if off_hand != "" and Gear.WEAPONS[off_hand]["gun"] and mags.get(off_hand, 0) < mags.get(id, 0):
		id = off_hand
	var w := gun(id)
	var spare := spare_ammo(id)
	var kind := loaded(id)
	if mags.get(id, 0) <= 0:
		kind = spare[0] if not spare.is_empty() else kind
	elif mags[id] >= w["mag"] or not kind in spare:
		# 더 메길 것이 없으면 다른 화살로 바꿔 메겨요
		spare.erase(kind)
		if spare.is_empty() and mags[id] >= w["mag"]:
			return
		if not spare.is_empty():
			kind = spare[0]
			tipped = kind != w["ammo"]
	if ammo.get(kind, 0) <= 0:
		message.emit("%s이(가) 없다" % Arsenal.AMMO[w["ammo"]]["name"])
		return
	_reloading = id
	_nocking = kind
	reload_t = w["reload"] * perk_f("reload_time", 1.0) * (1.0 + 0.5 * arm_pain()) * (1.0 + 0.7 * vit.hands_lost())
	Sfx.play("nock" if w["string"] else "reload")


## 가만히 서서 하는 일을 시작해요 (문 젖히기, 배선 잇기, 시체 옮기기 등). 움직이거나 맞으면 그만둬요.
## 다 되면 done을 불러요. sound = 하는 동안 되풀이할 소리
## strike = 소리 대신 박자마다 부를 것 (도끼질)
func begin_chore(seconds: float, done: Callable, sound: String = "", strike := Callable()) -> void:
	_chore = {"t": 0.0, "need": maxf(0.05, seconds), "done": done, "hp": health, "sound": sound, "beat": 0.0, "strike": strike}


func working() -> bool:
	return not _chore.is_empty()


## 손으로 하는 일을 시작할 수 없는지
func busy_hands() -> bool:
	return dead or asleep or away or _busy or working() or not hauling.is_empty() or (vehicle != null and absf(vehicle.speed) > 5.0)


## 만들다가 조금 다쳐요. 이걸로 죽지는 않아요
func hurt_softly(amount: float, said: String) -> void:
	if not god:
		health = maxf(1.0, health - amount)
		hurt_flash = 0.2
	message.emit(said)


func _work_chore(delta: float) -> void:
	if _chore.is_empty():
		return
	var rolling := vehicle != null and absf(vehicle.speed) > 20.0
	if (moving and vehicle == null) or rolling or _busy or health < _chore["hp"] - 1.0:
		_chore = {}
		message.emit("하던 일을 멈췄다")
		return
	_chore["hp"] = minf(_chore["hp"], health)
	_chore["t"] += delta
	_chore["beat"] -= delta
	if _chore["beat"] <= 0.0:
		_chore["beat"] = 1.1
		if _chore["sound"] != "":
			Sfx.play(_chore["sound"], position, -5.0)
		if _chore["strike"].is_valid():
			_chore["strike"].call()
			if _chore.is_empty():
				return
	if _chore["t"] >= _chore["need"]:
		var done: Callable = _chore["done"]
		_chore = {}
		done.call()


## 하고 있는 일이 얼마나 됐는지 0 ~ 1
func chore_progress() -> float:
	return clampf(_chore["t"] / _chore["need"], 0.0, 1.0) if not _chore.is_empty() else 0.0


func _update_reload(delta: float) -> void:
	if reload_t <= 0.0:
		return
	reload_t -= delta
	if reload_t > 0.0:
		return
	var id := _reloading
	if not weapons.has(id) or (id != equipped and id != off_hand):
		return
	var w := gun(id)
	var kind := _nocking
	if kind != loaded(id):
		if ammo.get(kind, 0) <= 0:
			return
		if mags.get(id, 0) > 0:           # 메겨 둔 것은 가방으로
			add_item("ammo:" + loaded(id), mags[id])
			mags[id] = 0
	if kind == w["ammo"]:
		tips.erase(id)
	else:
		tips[id] = kind
	var need: int = w["mag"] - mags.get(id, 0)
	var take: int = mini(need, ammo.get(kind, 0))
	ammo[kind] = ammo.get(kind, 0) - take
	mags[id] = mags.get(id, 0) + take
	Sfx.play("nock" if w["string"] else "reload")


## Z키: 가진 무기를 차례로 바꿔 들어요.
func cycle_weapon() -> void:
	var order: Array = weapons.keys().filter(func(id: String) -> bool: return can_hold(id) and id != Shield.ID)
	order.append("fists")
	var i := order.find(equipped)
	_take_right(order[(i + 1) % order.size()])
	reload_t = 0.0


func give_weapon(id: String) -> void:
	weapons[id] = roundi(Gear.WEAPONS[id]["durability"] * perk_f("durability", 1.0))
	if Gear.WEAPONS[id]["gun"] and not mags.has(id):
		mags[id] = 0
	if id == Shield.ID:               # 방패는 빈 왼손에만
		if off_hand == "" and not equipped in Gear.TWO_HANDED and can_hold(id, true):
			off_hand = id
		return
	# 맨손이거나 더 센 근접 무기면 바로 들어요.
	if equipped == "fists" or (not Gear.WEAPONS[id]["gun"] and not Gear.WEAPONS[equipped]["gun"] \
			and Gear.WEAPONS[id]["damage"] > Gear.WEAPONS[equipped]["damage"]):
		_take_right(id)


## 옷이나 방어구를 얻으면, 빈 칸이거나 지금 입은 것보다 나을 때 바로 갈아입어요.
func give_armor(id: String) -> void:
	armors[id] = true
	var slot: String = Gear.ARMORS[id]["slot"]
	var now: String = worn.get(slot, "")
	if now == "" or not armors.has(now) or Gear.rank(now) < Gear.rank(id):
		_put_on(slot, id)


## 그 부위를 맞았을 때 막아 주는 피해 비율 (0~1)
func block_at(part: String) -> float:
	var through := 1.0
	for slot: String in worn:
		through *= Tailor.through(self, worn[slot], Body.PARTS[part]["group"])
	return minf(0.85, 1.0 - through)


## 온몸을 통틀어 막아 주는 비율 (맞기 쉬운 부위일수록 크게 쳐요)
func armor_block() -> float:
	var total := 0.0
	var sum := 0.0
	for part: String in Body.PARTS:
		var k: float = Body.PARTS[part]["chance"]
		total += block_at(part) * k
		sum += k
	return total / sum


func weapon_text() -> String:
	var w: Dictionary = Gear.WEAPONS[equipped]
	var text: String = w["name"]
	if w["gun"]:
		text += " %d/%d (남은 탄 %d)" % [mags.get(equipped, 0), gun(equipped)["mag"], ammo.get(w["ammo"], 0) + ammo.get(w["ammo"] + "_v", 0)]
		if reload_t > 0.0:
			text += " 재장전 중"
	elif w["durability"] > 0:
		text += " (내구도 %d)" % weapons.get(equipped, 0)
	return text


func armor_text() -> String:
	var names: Array[String] = []
	for slot: String in Gear.SLOTS:
		if worn.has(slot) and Gear.ARMORS[worn[slot]]["block"] > 0.2:
			names.append(Gear.ARMORS[worn[slot]]["name"])
	return "없음" if names.is_empty() else ", ".join(names)


## 오른쪽 클릭: 밀쳐서 거리를 벌려요. 피해는 없지만 좀비가 잠깐 비틀거려요.
func shove(dir: Vector2) -> void:
	if not _can_fight() or Grip.stomp(self, dir):
		return
	var shove_cost: float = SHOVE_COST * perk_f("shove_cost", 1.0)
	if stamina < shove_cost:
		message.emit("스태미나가 부족하다")
		return
	stamina -= shove_cost
	_start_swing("shove", dir, SHOVE_COOLDOWN)
	Sfx.play("swing")
	if Shield.has(self):
		Shield.bash(self, dir)
		return
	for z: Node2D in _zombies_in_front(dir, SHOVE_RANGE):
		var swayed: bool = z is Zombie and z.stun > 0.0
		z.call("push", position, SHOVE_PUSH * perk_f("shove_push", 1.0), SHOVE_STUN)
		if z is Zombie and randf() < Grip.tip(self, swayed):
			z.fell(2.2)
		gain_tree_xp("might", 2.0)
		Sfx.play("shove")


# ---------------------------------------------------------------- 프리러닝 성장

func has_skill(id: String) -> bool:
	return skills.has(id)


func xp_needed() -> float:
	return 40.0 + 30.0 * fr_level


## 넘고 오르고 뛸 때마다 경험치가 쌓이고, 레벨이 오르면 기술 포인트를 하나 받아요.
func gain_xp(amount: float) -> void:
	fr_xp += amount * perk_f("xp", 1.0) * perk_f("learn", 1.0)
	_echo("freerun", amount)
	while fr_xp >= xp_needed():
		fr_xp -= xp_needed()
		fr_level += 1
		skill_points += _new_points()
		message.emit("몸이 가벼워졌다. 새 기술을 배울 수 있다")
		Sfx.play("levelup")


## 다른 갈래에서 배운 것의 일부가 지능에도 쌓여요 (기술 "어깨너머")
func _echo(tree: String, amount: float) -> void:
	var part := perk_f("learn_echo", 0.0)
	if tree != "mind" and part > 0.0:
		gain_tree_xp("mind", amount * part)


## 레벨이 오를 때 받는 포인트. 가끔 하나 더 (기술 "깨달음")
func _new_points() -> int:
	return 2 if randf() < perk_f("point_luck", 0.0) else 1


## 프리러닝 기술을 번호로 배워요 (예전 방식. learn_in("freerun", index)와 같아요).
func learn(index: int) -> String:
	return learn_in("freerun", index)


func level_of(tree: String) -> int:
	return fr_level if tree == "freerun" else int(tree_level[tree])


func xp_of(tree: String) -> float:
	return fr_xp if tree == "freerun" else float(tree_xp[tree])


func points_of(tree: String) -> int:
	return skill_points if tree == "freerun" else int(tree_points[tree])


## 갈래별 경험치. 프리러닝이면 gain_xp로 넘겨요.
func gain_tree_xp(tree: String, amount: float) -> void:
	if tree == "freerun":
		gain_xp(amount)
		return
	tree_xp[tree] += amount * perk_f("learn", 1.0)
	_echo(tree, amount)
	while tree_xp[tree] >= 40.0 + 30.0 * tree_level[tree]:
		tree_xp[tree] -= 40.0 + 30.0 * tree_level[tree]
		tree_level[tree] += 1
		tree_points[tree] += _new_points()
		message.emit("%s 솜씨가 늘었다. 새 기술을 배울 수 있다" % Skills.TREES[tree]["name"])
		Sfx.play("levelup")


## 지금 배울 수 없으면 그 까닭, 배울 수 있으면 ""
func why_not_learn(tree: String, index: int) -> String:
	var s: Dictionary = Skills.list(tree)[index]
	if has_skill(s["id"]):
		return "이미 배운 기술이다"
	var path := Skills.path_of(tree, s["id"])
	if path >= 0 and Skills.closed(tree, path, skills, level_of(tree)):
		return "다른 길을 걷는 중이다. 그 길을 끝내고 레벨 %d가 되면 이 길도 열린다" % Skills.BOTH
	if level_of(tree) < s["need"]:
		return "%s 레벨 %d부터 배울 수 있다" % [Skills.TREES[tree]["name"], s["need"]]
	if path >= 0:
		for one: Dictionary in Skills.before(tree, path, s["id"]):
			if not has_skill(one["id"]):
				return "'%s'부터 배워야 한다" % one["name"]
	return "" if points_of(tree) > 0 else "%s 기술 포인트가 없다" % Skills.TREES[tree]["name"]


## 기술 창에서 배우기를 눌렀을 때. 결과 안내 문장을 돌려줘요.
func learn_in(tree: String, index: int) -> String:
	var list := Skills.list(tree)
	if index < 0 or index >= list.size():
		return ""
	var no := why_not_learn(tree, index)
	if no != "":
		return no
	if tree == "freerun":
		skill_points -= 1
	else:
		tree_points[tree] -= 1
	skills[list[index]["id"]] = true
	refresh_perks()
	if maps != null:
		maps.widen()
	return "'%s'을(를) 배웠다" % list[index]["name"]


## 특성과 배운 기술의 효과를 다시 합쳐요. 기술을 배우거나 불러온 뒤에 불러요.
func refresh_perks() -> void:
	var extra := Skills.perks_of(skills)
	for slot: String in worn:
		extra.append(Gear.ARMORS[worn[slot]].get("perks", {}))
	perks = Traits.merge(traits, extra)
	_tuned.clear()
	Pack.wood = int(perk_f("wood_stack", 1.0))
	carry_cap = maxf(carry_cap, CARRY_CAP + perk_f("carry_add", 0.0))


## 들 수 있는 무게: 몸 힘에 가방을 더해요.
func carry_max() -> float:
	var total := carry_cap
	for slot: String in worn:
		total += float(Gear.ARMORS[worn[slot]].get("carry", 0.0))
	return total


# ---------------------------------------------------------------- 건설과 제작

## E키: 가구를 안고 있을 때. 트레일러나 문 앞이면 드나들고, 아니면 앞에 내려놓아요
func unload_arms() -> void:
	if rig != null and rig.at_door() and not Movers.can_put(self):
		rig.leave()
	elif near_vehicle != null and near_vehicle.kind == Rig.KIND and vehicle == null:
		use_vehicle()
	elif Power.trunk(self) != null:
		Power.load_up(self, Power.trunk(self))
	elif Lumber.trunk(self) != null:
		Lumber.load_up(self, Lumber.trunk(self))
	elif near_door.x >= 0 and world.door_beside(world.cell_of(position), facing) == near_door:
		if rig == null or not rig.at_door():
			use_door()
		else:
			rig.leave()
	else:
		Movers.put(self)


## 짓거나 걷는 칸 (바라보는 방향의 바로 앞 칸)
func build_cell() -> Vector2i:
	var cell := world.cell_of(position)
	return cell + facing if level > 0 or not world.barred(cell, facing) else Vector2i(-1, -1)      # 벽 너머에는 못 지어요


func _has_cost(cost: Dictionary) -> bool:
	for item: String in cost:
		if get_item(item) < cost[item]:
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for item: String in cost:
		if item.begins_with("w:"):
			unload(item.substr(2))
			_lose_weapon(item.substr(2))
		elif item.begins_with("a:"):
			_lose_armor(item.substr(2))
		else:
			add_item(item, -cost[item])


func cost_text(cost: Dictionary) -> String:
	var parts_list: Array[String] = []
	for item: String in cost:
		parts_list.append("%s %d" % [Gear.label(item), cost[item]])
	return ", ".join(parts_list)


## 걷을 수 있는 바리케이드를 바라보고 있는지
func facing_barricade() -> bool:
	return level == 0 and world.tile_at(build_cell()) == "B"


## 지금 서 있는 곳에서 지을 수 있는 것들
func build_list() -> Array[Dictionary]:
	if level > 0:
		if _roof_all.is_empty():
			_roof_all.assign(ROOF_BUILDABLES + Loft.all())
		return _roof_all if Loft.up(self) else ROOF_BUILDABLES
	# 시설 다음에 집 짓기 (carpentry.gd), 그다음이 가구예요
	if _build_all.is_empty():
		var n := BUILDABLES.find_custom(func(b: Dictionary) -> bool: return String(b["id"]).begins_with("f:"))
		_build_all.assign(BUILDABLES.slice(0, n) + Fixture.all() + Blueprint.all() + Carpentry.ALL + Doors.ALL + Decor.all() + Snares.ALL + BUILDABLES.slice(n))
	return _build_all if has_skill("railcar") else _build_all.slice(0, -1)


static var _build_all: Array[Dictionary] = []
static var _roof_all: Array[Dictionary] = []

func pick_build(index: int) -> void:
	if level > 0:
		roof_index = index
	else:
		build_index = index
	building = true
	var b := build_list()[index]
	message.emit("%s (%s)" % [b["name"], cost_text(b["cost"])] if not b["cost"].is_empty() else b["name"])


## 고른 것을 앞 칸에 지어요. 앞 칸이 바리케이드면 해체해요.
func try_build() -> void:
	if _busy:
		return
	if level > 0:
		roof_index = mini(roof_index, build_list().size() - 1)
		if roof_index >= ROOF_BUILDABLES.size():
			Loft.build(self, build_list()[roof_index])
		elif roof_index == 0:
			_build_bridge()
		else:
			_build_zipline()
		return
	var b := build_list()[build_index]
	if String(b["id"]).begins_with("b:"):
		Blueprint.build(self, b)
		return
	if Blueprint.drawing and Blueprint.fits(b["id"]):
		Blueprint.mark(self, b)
		return
	if String(b["id"]).begins_with("c:") or b["id"] == "M":
		Carpentry.build(self, b)
		return
	if String(b["id"]).begins_with("d:"):
		Doors.build(self, b)
		return
	if String(b["id"]).begins_with("i:"):
		Decor.build(self, b)
		return
	if String(b["id"]).begins_with("s:"):
		Snares.build(self, b)
		return
	if String(b["id"]).begins_with("u:"):
		Fixture.build(self, b)
		return
	var cell := build_cell()
	var t := world.tile_at(cell)
	if t == "B" and world.snares.has(cell):
		Snares.take(self)
		return
	if t == "B":
		world.remove_barricade(cell)
		planks += 1
		world.make_noise(position, NOISE_BUILD)
		return
	if not world.is_open(cell) and t != "f":
		return
	if not Masonry.can(self, b["cost"]):
		message.emit("재료가 모자란다 (%s 필요)" % cost_text(b["cost"]))
		return
	if b["id"] == "handcar":
		_build_handcar(cell, b["cost"])
		return
	if world.floors.now > 0 and not b["id"] in ["barricade", "trap"]:
		message.emit("너무 무거워서 위층에는 못 놓는다. 맨 아래층에 지어야 한다")
		return
	if b["id"] == "P" and world.roof_of(cell) > 0:
		message.emit("볕이 안 드는 곳에서는 아무것도 안 자란다")
		return
	if String(b["id"]).begins_with("f:") and t != "f":
		message.emit("가구는 방 안에 놓아야 한다")
		return
	if b["zone"]:
		var zone := world.zone_of(world.cell_of(position))
		if zone < 0 or world.is_settlement(world.cell_of(position)):
			message.emit("%s은(는) 내 안전 구역 안에서만 지을 수 있다" % b["name"])
			return
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if world.cell_of(z.position) == cell:
			message.emit("좀비가 있어서 지을 수 없다")
			return
	var ok := false
	match b["id"]:
		"barricade":
			ok = world.place_barricade(cell)
			if ok:
				world.barricade_hp[cell] *= perk_f("barricade_hp", 1.0)
		"trap": ok = world.place_trap(cell)
		_ when String(b["id"]).begins_with("f:"):
			ok = not world.things_on(cell)
			if ok:
				hauling = {"type": String(b["id"]).substr(2), "searched": true, "items": {}}
				world.set_furniture(cell, {"type": hauling["type"], "rot": Movers.rot(self), "searched": true, "items": {}, "skin": 0})
				hauling = {}
		_:
			ok = world.place_facility(cell, b["id"])
			if ok and b["id"] == "I":
				world.facilities[cell]["rot"] = Movers.rot(self)
			if ok and b["id"] == "G":
				world.facilities[cell].merge({"wear": 0.6, "rot": Movers.rot(self)}, true)
	if not ok:
		message.emit("여기에는 지을 수 없다")
		return
	# 가판대는 안전 구역의 경계에 놓아야 해요. 아니면 도로 치워요.
	if b["id"] == "S" and world.shop_spot(cell).x < 0:
		world.remove_facility(cell)
		message.emit("가판대는 내 안전 구역의 출입구 자리에 놓아야 한다 (안쪽은 나, 바깥쪽은 손님)")
		return
	Masonry.pay(self, b["cost"])
	if b["id"] == "trap":
		world.traps[cell] += int(perk_f("trap_uses", 0.0))
	world.make_noise(position, NOISE_BUILD * perk_f("build_noise", 1.0))
	Sfx.play("hammer")
	gain_tree_xp("engineer", 6.0)


## 궤도차는 바라보는 칸의 선로 위에서 한참 짜 맞춰요
func _build_handcar(cell: Vector2i, cost: Dictionary) -> void:
	var look_at := Vector2(facing)
	var spot := Railcar.site(world, cell, look_at)
	if spot.has("why"):
		message.emit(spot["why"])
		return
	building = false
	message.emit("선로 위에서 짜 맞추기 시작했다")
	begin_chore(16.0, func() -> void:
		var on := Railcar.site(world, cell, look_at)
		if on.has("why") or not _has_cost(cost):
			message.emit(on.get("why", "재료가 모자란다"))
			return
		_pay(cost)
		locks.main.place_handcar(on)
		world.make_noise(position, NOISE_BUILD)
		gain_tree_xp("engineer", 24.0)
		if not can_stand_here():
			position = world._free_spot(position)
		message.emit("바퀴가 레일에 걸렸다. 밀어 보니 구른다"), "hammer")


## 곁에 있는 일행의 수
func mates_near() -> int:
	return company.mates().filter(func(f: Friend) -> bool: return f.inside or f.position.distance_to(position) < 220.0).size() if company != null else 0


## 한 번에 걸칠 수 있는 널빤지 길이 (칸)
func bridge_reach() -> int:
	return 5 if has_skill("long_jump") else 3


## 옥상 끝에서 건너편 옥상까지 널빤지를 걸쳐요.
func _build_bridge() -> void:
	var cells := world.bridge_spot(world.cell_of(position), facing, level, bridge_reach())
	if cells.is_empty():
		message.emit("널빤지가 닿을 만한 같은 높이의 옥상이 앞에 없다")
		return
	var cost := {"plank": int(ROOF_BUILDABLES[0]["cost"]["plank"]) * cells.size()}
	if not _has_cost(cost):
		message.emit("재료가 모자란다 (%s 필요)" % cost_text(cost))
		return
	_pay(cost)
	world.place_bridge(cells, facing, level)
	world.make_noise(position, NOISE_BUILD * perk_f("build_noise", 1.0))
	Sfx.play("hammer")
	gain_xp(XP_BRIDGE * cells.size())
	building = false


## 짚라인 하나에 드는 것
func zip_need() -> Dictionary:
	return {"part": 1, "scrap": 1} if has_skill("rigger") else ZIP_COST


## 지붕에서: 바라보는 쪽 지붕까지 짚라인을 걸어요.
func _build_zipline() -> void:
	if not has_skill("zipline"):
		message.emit("줄을 안전하게 거는 법을 모른다")
		return
	var cell := world.cell_of(position)
	if not world.zipline_from(cell, facing).is_empty():
		message.emit("여기에는 이미 짚라인이 있다")
		return
	var spot := world.zipline_spot(cell, facing, level)
	if spot.is_empty():
		message.emit("줄을 걸 지붕이 안 보인다 (지붕 끝에서, %d칸 안의 같은 높이나 낮은 지붕)" % WorldMap.ZIP_MAX)
		return
	if not _has_cost(zip_need()):
		message.emit("재료가 모자란다 (%s 필요)" % cost_text(zip_need()))
		return
	_pay(zip_need())
	world.ziplines.append({"a": cell, "la": level, "b": spot["to"], "lb": spot["level"]})
	world.make_noise(position, NOISE_BUILD * perk_f("build_noise", 1.0))
	Sfx.play("hammer")
	gain_xp(XP_ZIP)
	message.emit("짚라인을 걸었다. 양쪽에서 탈 수 있다")


## X키: 바로 옆 시설을 철거해요. 판자만 절반 돌려받아요.
func dismantle() -> void:
	if level > 0 and not _busy and vehicle == null:
		if world.roof_of(world.cell_of(position)) == level:
			var n := world.remove_bridge(world.cell_of(position), facing, level)
			if n > 0:
				planks += n * int(ROOF_BUILDABLES[0]["cost"]["plank"])
				world.make_noise(position, NOISE_BUILD)
				for z: Zombie in get_tree().get_nodes_in_group("zombies"):
					if z.level == level and not world.walkable(world.cell_of(z.position), level):
						z.level = 0   # 다리와 함께 떨어져요
						z.lift = 0.0
						z.hurt(45.0 * level, position)
				message.emit("널빤지를 걷었다")
				return
		var zip := world.zipline_from(world.cell_of(position), facing)
		if not zip.is_empty():
			world.ziplines.erase(zip["line"])
			for item: String in zip_need():
				add_item(item, zip_need()[item])
			message.emit("짚라인을 걷었다")
		return
	if level == 1 and Loft.up(self) and (Loft.tear(self) or near_kind == "N"):
		return
	if near_kind == "" and not can_tear() and level == 0 and (Snares.take(self) or Doors.take(self) or Carpentry.tear(self)):
		return
	if near_kind == "" or near_kind == "T" or can_tear():
		return
	var id := near_kind
	# 가판대를 철거하면 진열한 물건과 금고의 돈을 돌려받아요.
	var f: Dictionary = world.facilities.get(near_cell, {})
	if id == "S":
		ShopSim.take_back(f, self, true)
		money += f["till"]
	elif id == "K":
		feeds += int(f["feed"])
	elif Homestead.HOLDS.has(id):
		if not f["items"].is_empty():
			message.emit("먼저 안에 든 것을 비워야 한다")
			return
	elif id == "O":
		for song: String in f["items"]:
			add_item("lp_" + song, 1)
	elif id == "I":
		add_item("tent", 1)
	elif id == "U":
		Fixture.take(self, near_cell)
		return
	world.remove_facility(near_cell)
	for b in build_list():
		if b["id"] == id:
			# 재활용 달인은 판자를 전부 돌려받아요.
			var back: int = int(b["cost"].get("plank", 0))
			planks += back if perk_f("refund", 0.0) > 0.0 else back / 2
	world.make_noise(position, NOISE_BUILD)
	message.emit({"I": "천막을 걷었다", "Q": "불을 밟아 껐다"}.get(id, "철거했다"))


func open_door(cell: Vector2i, by_key := false) -> void:
	if world.grilles.has(cell):
		get_tree().call_group("prisons", "rattle", cell)
		return
	if locks != null and locks.stops(cell):
		return
	if storms != null and storms.snowed_in(cell):
		if not _snow_told:
			_snow_told = true
			message.emit("문이 눈에 막혀서 꿈쩍도 안 한다")
		return
	if not world.fits.is_empty() and Doors.stops(self, cell, by_key):
		return
	if world.toggle_door(cell):
		if world.fits.has(cell) and world.tile_at(cell) == "d":
			Doors.shut(self, cell)
		if Doors.twin(world, cell):
			Sfx.play("carslide", position, -3.0, 0.72)
		else:
			Sfx.play("door", position)
		world.make_noise(position, NOISE_DOOR * perk_f("step_noise", 1.0))


## E가 문보다 침대를 먼저 쓰는지: 침대를 바라보고 있거나, 옆에 문이 없을 때
func bed_first() -> bool:
	return near_bed.x >= 0 and level == 0 and (near_door.x < 0 or near_bed == world.cell_of(position) + facing)


## E키: 옆의 문을 열거나 닫아요. 문이 없으면 false
func use_door() -> bool:
	if near_door.x < 0 or level != 0:
		return false
	if storms != null and storms.snowed_in(near_door):
		if _chore.is_empty():
			storms.dig(near_door)
		return true
	if world.grilles.has(near_door):
		get_tree().call_group("prisons", "bar", near_door)
		return true
	if world.broken_doors.has(near_door):
		message.emit("문이 부서져서 닫을 수 없다")
		return true
	# 문간에 누가 서 있으면 못 닫아요.
	if world.tile_at(near_door) == "o":
		if world.in_doorway(near_door, position, RADIUS):
			return true
		for group in ["zombies", "residents", "kids", "customers", "raiders"]:
			for n: Node2D in get_tree().get_nodes_in_group(group):
				if world.in_doorway(near_door, n.position, RADIUS):
					message.emit("문간에 누가 있어서 닫을 수 없다")
					return true
	if locks != null and locks.locked(near_door) and not locks.from_inside(near_door):
		locks.stops(near_door)
		locks.main.open_ask(locks.door_ask(near_door))
		return true
	open_door(near_door, true)
	return true


## 주변 네 칸에서 상인이나 시설을 찾아요. 바라보는 쪽이 먼저예요.
func _look_around() -> void:
	near_kind = ""
	near_lift = false
	near_trader = false
	near_door = Vector2i(-1, -1)
	near_bed = Vector2i(-1, -1)
	near_furniture = Vector2i(-1, -1)
	near_vehicle = null
	near_animal = null
	near_pet = null
	near_stray = null
	near_note = Vector2i(-1, -1)
	var reach := 80.0
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if absf(v.position.x - position.x) > 300.0 or absf(v.position.y - position.y) > 300.0:
			continue
		# 보트는 물 위에 떠 있어서 조금 멀어도 탈 수 있어요.
		var d := v.gap_to(position) - (48.0 if v.kind == "boat" else 0.0)
		if d < reach and v.rider == null and v.level == level and world.floors.now == 0:
			reach = d
			near_vehicle = v
	var cell := world.cell_of(position)
	if level != 0:
		if world.top_at(cell).has("text"):
			near_note = cell
		if Loft.up(self) and Loft._faced(self) == Loft.NONE:
			var c := Loft._put_near(self)
			if c.x >= 0 and world.slabs[c]["put"]["id"] == "chest":
				near_kind = "N"
				near_cell = c + Loft.SKY
		return
	var close := 46.0
	var pet_gap := 34.0
	var stray_gap := 82.0            # 겁 많은 놈에게는 조금 떨어져서 던져 줘요
	for a: Animal in get_tree().get_nodes_in_group("animals"):
		var gap := a.position.distance_to(position) - float(a.info()["r"])
		if gap < close and a.dead() and a.meat > 0 and world.floors.now == 0:
			close = gap
			near_animal = a
		if a.dead() or not a.visible or not a.mind() in ["farm", "dog"]:
			continue
		if not a.rec.is_empty() and gap < pet_gap:
			pet_gap = gap
			near_pet = a
		elif a.rec.is_empty() and gap < stray_gap and a.state != Animal.State.FLEE:
			stray_gap = gap
			near_stray = a
	for c: Vector2i in [cell, build_cell()]:
		if near_note.x < 0 and world.floors.now == 0 and world.thing_at(c).has("text"):
			near_note = c
	var b := world.building_at(cell)
	near_lift = b >= 0 and Interiors.lift_front(world.buildings[b]) == cell
	for dir: Vector2i in [facing, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if near_door.x < 0:
			near_door = world.door_beside(cell, dir)
		if world.barred(cell, dir):
			continue
		var t := world.tile_at(cell + dir)
		if near_furniture.x < 0 and t == "u":
			near_furniture = Plants.root(cell + dir, world.furniture.get(cell + dir, {}))
		if near_bed.x < 0 and t == "u" and Sleep.BEDS.has(world.furniture.get(cell + dir, {}).get("type", "")):
			near_bed = cell + dir
	for dir: Vector2i in [facing, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if world.barred(cell, dir):
			continue
		var t := world.tile_at(cell + dir)
		if t == "T" or t == "W" or t == "G" or t == "P" or t == "S" or t == "D" or t == "A" or t == "L" or t == "K" or Homestead.BLANK.has(t):
			near_kind = t
			near_cell = cell + dir
			near_trader = t == "T"
			return


func recipe_cost(index: int) -> Dictionary:
	return {"scrap": int(perk_f("part_cost", 2.0))} if RECIPES[index]["id"] == "part" else RECIPES[index]["cost"]   # 정비공은 고철 하나로 부품을 만들어요


## RECIPES의 하나를 만들어요 (bench.gd가 불러요)
func craft(index: int) -> String:
	if index < 0 or index >= RECIPES.size():
		return ""
	var r := RECIPES[index]
	var cost := recipe_cost(index)
	if not _has_cost(cost):
		return "재료가 모자란다 (%s 필요)" % cost_text(cost)
	_pay(cost)
	match r["id"]:
		"part": parts += 1
		"trap": traps += 1
		_: add_item(r["id"], r.get("make", 1))
	gain_tree_xp("engineer", 6.0)
	return "%s 만들었다" % Items.ko(r["name"], "을를")


## 작업대가 자동으로 만들 것을 차례로 바꿔요.
func next_make() -> String:
	var f: Dictionary = world.facilities.get(near_cell, {})
	if f.get("type", "") != "W":
		return ""
	var ids: Array = BaseSim.MAKES.keys()
	f["make"] = ids[(ids.find(f.get("make", "part")) + 1) % ids.size()]
	f["progress"] = 0.0
	return "자동 가공: " + BaseSim.make_text(f["make"])


func take_stash_ammo() -> String:
	if stash_ammo <= 0:
		return "창고에 9mm 탄이 없다"
	var n := stash_ammo
	add_item("ammo:9mm", n)
	stash_ammo = 0
	return "9mm 탄 %d발을 꺼냈다" % n


## 포탑 옆에서 E: 가진 9mm 탄을 창고에 넣어요. 모든 포탑이 창고의 탄을 같이 써요.
func load_turret() -> String:
	var n: int = ammo.get("9mm", 0)
	if n <= 0:
		return "넣을 9mm 탄이 없다 (창고에 %d발)" % stash_ammo
	ammo["9mm"] = 0
	stash_ammo += n
	return "9mm 탄 %d발을 넣었다 (창고에 %d발)" % [n, stash_ammo]


func _turret_hint() -> String:
	var f: Dictionary = world.facilities.get(near_cell, {})
	var state := "전기 없음" if not f.get("powered", false) else ("탄 없음" if stash_ammo <= 0 else "지키는 중")
	return "포탑: %s, 탄 %d발   E: 9mm 탄 넣기   X: 철거" % [state, stash_ammo]


## E키: 가진 사료를 먹이통에 부어요
func fill_trough() -> String:
	var f: Dictionary = world.facilities.get(near_cell, {})
	if f.get("type", "") != "K":
		return ""
	var n := mini(feeds, floori(Ranch.TROUGH_MAX - float(f["feed"])))
	if feeds <= 0:
		return "부을 사료가 없다. 거점의 상인이 판다"
	if n <= 0:
		return "먹이통이 가득 찼다"
	feeds -= n
	f["feed"] += n
	world.touch(near_cell)
	world.changed.emit()
	Sfx.play("pickup")
	return "사료 %d포를 부었다" % n


func _trough_hint() -> String:
	var left: float = world.facilities.get(near_cell, {}).get("feed", 0.0)
	return "E: 사료 붓기 (%s)   X: 철거" % ("비었음" if left < 0.5 else ("바닥이 보임" if left < 6.0 else "넉넉함"))


# ---------------------------------------------------------------- 파밍과 짐

func carried_weight() -> float:
	return planks * ITEM_WEIGHT["plank"] * perk_f("wood_weight", 1.0) + food * ITEM_WEIGHT["food"] \
		+ bandages * ITEM_WEIGHT["bandage"] + scrap * ITEM_WEIGHT["scrap"] \
		+ parts * ITEM_WEIGHT["part"] + traps * ITEM_WEIGHT["trap"] + _gear_weight() \
		+ fuel * ITEM_WEIGHT["fuel"] + feeds * ITEM_WEIGHT["feed"] + wool * ITEM_WEIGHT["wool"] + _manual_count() * ITEM_WEIGHT["manual"] + _stuff_weight()


func _stuff_weight() -> float:
	var total := 0.0
	for id: String in stuff:
		total += stuff[id] * Items.LIST[id]["weight"] * (perk_f("wood_weight", 1.0) if id == "log" else 1.0)
	return total


func _manual_count() -> int:
	var n := 0
	for id: String in manuals:
		n += manuals[id]
	return n


func get_item(item: String) -> int:
	match item:
		"plank": return planks
		"food": return food
		"bandage": return bandages
		"scrap": return scrap
		"part": return parts
		"trap": return traps
		"fuel": return fuel
		"feed": return feeds
		"wool": return wool
	if item.begins_with("w:"):
		return 1 if weapons.has(item.substr(2)) else 0
	if item.begins_with("a:"):
		return 1 if armors.has(item.substr(2)) else 0
	if item.begins_with("ammo:"):
		return ammo.get(item.substr(5), 0)
	if item.begins_with("mod:"):
		return mods.get(item.substr(4), 0)
	if item.begins_with("book:"):
		return manuals.get(item.substr(5), 0)
	return stuff.get(item, 0)


func add_item(item: String, n: int) -> void:
	if item.begins_with("w:"):
		give_weapon(item.substr(2))
		return
	if item.begins_with("a:"):
		give_armor(item.substr(2))
		return
	if item.begins_with("ammo:"):
		ammo[item.substr(5)] = ammo.get(item.substr(5), 0) + n
		return
	if item.begins_with("mod:"):
		var mod := item.substr(4)
		mods[mod] = mods.get(mod, 0) + n
		if mods[mod] <= 0:
			mods.erase(mod)
		return
	if item.begins_with("book:"):
		var id := item.substr(5)
		manuals[id] = manuals.get(id, 0) + n
		if manuals[id] <= 0:
			manuals.erase(id)
			if reading == id:
				reading = ""
		return
	match item:
		"fuel": fuel += n
		"feed": feeds += n
		"wool": wool += n
		"money": money += n
		"plank": planks += n
		"food": food += n
		"bandage": bandages += n
		"scrap": scrap += n
		"part": parts += n
		"trap": traps += n
		"genny":
			if n > 0 and hauling.is_empty():
				hauling = Power.armful(Power.TANK, 1.0)
				building = false
		_:
			if Items.LIST.has(item):
				if n > 0 and Items.LIST[item].has("keep"):
					var had: int = stuff.get(item, 0)
					born[item] = (float(born.get(item, world.now)) * had + (world.now if is_nan(incoming) else incoming) * n) / (had + n)
				stuff[item] = stuff.get(item, 0) + n
				if stuff[item] <= 0:
					stuff.erase(item)
					born.erase(item)


func _gear_weight() -> float:
	var total := 0.0
	for id: String in weapons:
		total += gun(id)["weight"] if gun_mods.has(id) else Gear.WEAPONS[id]["weight"]
	for kind: String in ammo:
		total += ammo[kind] * Arsenal.AMMO[kind]["weight"]
	for mod: String in mods:
		total += mods[mod] * Arsenal.MODS[mod]["weight"]
	for id: String in armors:
		total += Gear.ARMORS[id]["weight"] * (Gear.WORN_WEIGHT if in_use("a:" + id) else 1.0)
	return total


## 0 = 빈손, 1 = 한계 무게. 1을 넘을 수도 있어요.
func load_ratio() -> float:
	if admin:
		return 0.0
	# 칸이 넘치면 두 팔에 안고 있는 셈이라 달릴 수 없어요.
	pack.refresh()
	return maxf(carried_weight() / carry_max(), 0.0 if pack.spill <= 0 else 1.02 + pack.spill * 0.01)


## 상자가 있는 칸에 서서 F를 누르고 있으면 뒤져요. 움직이면 취소돼요.
## 앞에 뜯어낼 수 있는 더미가 있는지
func can_tear() -> bool:
	return level == 0 and vehicle == null and world.tile_at(build_cell()) == "J"


## 앞을 막은 더미를 X를 눌러서 뜯어내요. 시끄럽고 시간이 걸려요. 뜯는 중이면 true
func _tear(delta: float) -> bool:
	if not can_tear():
		return false
	var cell := build_cell()
	var t := world.thing_at(world.thing_root(cell))
	if t.is_empty() or t.has("owner") or Traces.THINGS[t["id"]].has("fixed"):
		return false
	var info: Dictionary = Traces.THINGS[t["id"]]
	if hint == "" or hint.begins_with("Space: 넘기") or hint.begins_with("Space: 기어올라") or hint.begins_with("E: 문"):
		hint = (hint + "   " if hint.begins_with("Space") else "") + "X: %s 뜯어내기 (누르고 있기)" % info["name"]
	if moving or building or not Keys.down(KEY_X):
		return false
	_stoop_as = "rummage"
	var was := search_progress
	search_progress += delta / TEAR_TIME
	if int(was * 3.0) != int(search_progress * 3.0):
		world.make_noise(position, NOISE_TEAR)
		Sfx.play("hammer", position, -4.0)
	if search_progress < 1.0:
		return true
	search_progress = 0.0
	world.take_thing(cell)
	Sfx.play("break", position, -6.0)
	stamina = maxf(0.0, stamina - 12.0)
	gain_tree_xp("engineer", 4.0)
	var parts: Array[String] = []
	for item: String in info.get("give", {}):
		var n: int = info["give"][item]
		if item == "plank" and n > 1 and perk_f("refund", 0.0) <= 0.0 and randf() < 0.4:
			n -= 1            # 낡은 것은 부러져요
		add_item(item, n)
		parts.append("%s %d" % [Gear.label(item), n])
	message.emit("뜯어냈다" + (": " + ", ".join(parts) if not parts.is_empty() else ""))
	return true


## 뒤지는 동안 몸을 굽혀요. 바닥의 것은 한쪽 무릎을 꿇고, 서랍과 선반은 서서 뒤져요
func _bend(delta: float) -> void:
	if moving or swing_t > 0.0 or aiming:
		stoop_t = 0.0
	elif search_progress > 0.0:
		if stoop != _stoop_as:
			stoop = _stoop_as
			stoop_t = 0.0
		if stoop_t <= 0.0:
			_stoop_w = 0.0
		stoop_t = minf(1.0, stoop_t + delta / 0.3)
		_stoop_w += delta
	else:
		stoop_t = maxf(0.0, stoop_t - delta / 0.25)
	if stoop_t <= 0.0:
		stoop = ""


## 그 자세의 진행도 (Art.frame의 t). 앉는 세 장 뒤로 일곱 장이 되풀이돼요
func stoop_part() -> float:
	if stoop == "rummage":
		return fposmod(_stoop_w / 0.95, 1.0)
	return (float(int(stoop_t * 2.99)) if stoop_t < 1.0 else 3.0 + int(_stoop_w / 0.13) % 7) / 10.0 + 0.01


## 통 안을 들여다봐요. 움직이거나 때리면 처음부터예요
func _dig(delta: float) -> void:
	if moving or swing_t > 0.0 or aiming or not held_by.is_empty():
		search_progress = 0.0
		return
	_stoop_as = "rummage" if digging["kind"] == "furn" else "kneel"
	if search_progress == 0.0:
		var to := Rummage.spot(self, digging) - position
		if to.length() > 5.0:
			look = Vector2(to.x - to.y, to.x + to.y).normalized()
		Sfx.play("rustle", position, -5.0)
	if digging["kind"] == "furn" and fmod(search_progress, 0.45) < delta / SEARCH_TIME:
		world.jolted.emit(digging["cell"], 0.22)
	search_progress += delta / (SEARCH_TIME * perk_f("search_time", 1.0) * (1.0 + 0.5 * vit.hands_lost()))
	if search_progress >= 1.0:
		search_progress = 0.0
		Rummage.found(self, digging)
		digging = {}


## F를 짧게 눌렀다 뗐는지
func _tapped(delta: float) -> void:
	if Keys.down(KEY_F):
		_tap += delta
	else:
		if _tap > 0.0 and _tap < 0.3 and (not lit.is_empty() or not Rummage.spots(self).is_empty()):
			peeked = true
		_tap = 0.0


func _search(delta: float) -> void:
	_tapped(delta)
	if _tear(delta):
		return
	if not digging.is_empty() and not Keys.down(KEY_F):
		_dig(delta)
		return
	var cell := world.cell_of(position)
	var crate := world.has_loot(cell, level)
	# 상자가 없으면 바로 옆의 가구를 뒤져요.
	var furn: Dictionary = {}
	if not crate and level == 0 and near_furniture.x >= 0:
		furn = world.furniture.get(near_furniture, {})
		if furn.is_empty() or furn["searched"]:
			furn = {}
	if not crate and furn.is_empty():
		_butcher(delta)
		return
	var body := corpses.nearest(position, level) if crate and corpses != null else Vector2.INF
	_stoop_as = "kneel" if crate else "rummage"
	if hint == "" or hint.begins_with("E: 문"):
		if crate:
			hint = "F: 주머니 뒤지기 (누르고 있으면 다 챙기기)" if body.is_finite() else "F: 상자 뒤지기 (누르고 있으면 다 챙기기)"
		else:
			hint = "F: %s 뒤지기 (누르고 있으면 다 챙기기)" % Buildings.FURNITURE[furn["type"]]["name"]
	if moving or not Keys.down(KEY_F):
		search_progress = 0.0
		return
	if search_progress == 0.0:
		var to := (body if body.is_finite() else world.center_of(cell if crate else near_furniture)) - position
		if to.length() > 5.0:
			look = Vector2(to.x - to.y, to.x + to.y).normalized()
		if crate:
			Sfx.play("rustle", position, -5.0)
	if not crate and fmod(search_progress, 0.45) < delta / SEARCH_TIME:
		world.jolted.emit(near_furniture, 0.22)      # 서랍을 여닫느라 조금씩 흔들려요
	search_progress += delta / (SEARCH_TIME * perk_f("search_time", 1.0) * (1.0 + 0.5 * vit.hands_lost()))
	if search_progress < 1.0:
		return
	search_progress = 0.0
	world.make_noise(position, NOISE_SEARCH * perk_f("search_noise", 1.0))
	get_tree().call_group.call_deferred("bounty", "on_search", position)   # 찾은 물건 안내보다 나중에 보이게
	var items: Dictionary
	if crate:
		items = world.take_loot(cell, level)
	else:
		items = furn["items"]
		furn["items"] = {}
		furn["searched"] = true
		world.touch(near_furniture)
		world.changed.emit()
	items = items.duplicate()
	var box: Dictionary = furn if not crate else {}
	var dropped: bool = items.has("drop") or box.get("seen", false)
	if not dropped:      # 내려놓은 것을 다시 줍는 건 뒤지는 게 아니에요
		gain_tree_xp("stealth", 4.0)
		habits.add("search")
		if forts != null:
			forts.took(cell)
	if not crate:                 # 잡동사니는 통에 남겨 둬요
		furn["items"] = Trinkets.sift(items)
	var rest := stow(items, dropped)
	if not rest.is_empty():
		world.drop_loot(cell, level, rest)


## 꺼낸 것을 가방에 넣고, 무엇을 얻었는지 알려요. 안 들어가는 것을 돌려줘요. keep = 이미 있는 무기와 옷은 통에 그대로 둬요
func stow(items: Dictionary, dropped: bool, keep := false) -> Dictionary:
	var rest := {}                 # 가방에 안 들어가서 두고 가는 것
	var wear_left := {}               # 버렸던 무기를 다시 주우면 닳은 만큼 그대로예요
	for name: String in items.keys():
		if name == "drop" or name.begins_with("wear:") or name.begins_with("born:"):
			if name.begins_with("born:"):
				wear_left[name] = items[name]
			elif name != "drop":
				wear_left[name.substr(5)] = items[name]
			items.erase(name)
	var parts: Array[String] = []
	for name: String in items:
		var n: int = items[name]
		if name.begins_with("ammo:") and not dropped:
			n = roundi(n * perk_f("ammo_find", 1.0))
		if name == "book":
			# 책을 읽으면 아무 기술 갈래나 경험치가 올라요.
			var trees: Array = Skills.TREES.keys()
			var tree: String = trees[randi() % trees.size()]
			gain_tree_xp(tree, 40.0 * perk_f("book_xp", 1.0))
			gain_tree_xp("mind", 15.0 * perk_f("book_xp", 1.0))
			parts.append("책 (%s 경험치)" % Skills.TREES[tree]["name"])
			continue
		if name in ["citymap", "nationmap"]:
			# 지도는 짐이 되지 않아요. 바로 전체 지도(M)에 옮겨 그려요
			var got := "" if maps == null else maps.found(position) if name == "citymap" else maps.found_nation(position)
			if got != "":
				parts.append(got)
				Sfx.play("page")
			continue
		if keep and Gear.is_single(name) and get_item(name) > 0:
			rest[name] = n
			for tag: String in ["born:" + name, name if name.begins_with("a:") else name.substr(2)]:
				if wear_left.has(tag):
					rest[tag if tag.begins_with("born:") else "wear:" + tag] = wear_left[tag]
			continue
		if Gear.is_single(name) and get_item(name) > 0:
			# 이미 있는 옷은 찢어서 붕대로 써요. 나머지는 두고 가요.
			if name.begins_with("a:") and Gear.ARMORS[name.substr(2)].get("rip", false):
				var got := Tailor.scraps(name.substr(2))
				add_item(got[0], 1)
				parts.append("%s → 찢어서 %s 1" % [Gear.label(name), got[2]])
			continue
		var room := pack.fits(name, n)
		if room < n:
			rest[name] = n - room
			for tag: String in ["born:" + name, name if name.begins_with("a:") else name.substr(2)]:
				if wear_left.has(tag):
					rest[tag if tag.begins_with("born:") else "wear:" + tag] = wear_left[tag]
			n = room
			if n <= 0:
				continue
		incoming = float(wear_left["born:" + name]) if wear_left.has("born:" + name) else NAN
		add_item(name, n)
		incoming = NAN
		if name.begins_with("a:"):
			if wear_left.has(name):
				Tailor.put(self, name.substr(2), int(wear_left[name]))
			elif not dropped:
				Tailor.found(self, name.substr(2))
		elif wear_left.has(name.substr(2)):
			weapons[name.substr(2)] = wear_left[name.substr(2)]
		parts.append(Gear.label(name) if n == 1 else "%s %d" % [Gear.label(name), n])
	if parts.is_empty():
		message.emit("비어 있다" if rest.is_empty() else "가방에 자리가 없다")
	else:
		message.emit("찾았다: " + ", ".join(parts) + ("" if rest.is_empty() else "   (나머지는 가방에 안 들어간다)"))
		Sfx.play("pickup")
	return rest


## 쓰러진 짐승 곁에서 F를 누르고 있으면 고기를 발라내요. 날붙이가 없으면 절반은 못 건져요.
func _butcher(delta: float) -> void:
	if near_animal == null or not is_instance_valid(near_animal) or not near_animal.dead():
		search_progress = 0.0
		return
	var a := near_animal
	if hint == "" or hint.begins_with("E: 문"):
		hint = "F: %s 손질하기 (누르고 있기)" % a.info()["name"]
	_stoop_as = "kneel"
	if moving or not Keys.down(KEY_F):
		search_progress = 0.0
		return
	search_progress += delta / (BUTCHER_TIME * clampf(float(a.info()["body"]) / 14.0, 0.3, 1.2))
	if search_progress < 1.0:
		return
	search_progress = 0.0
	carve(a)


func carve(a: Animal) -> void:
	var blade := Gear.sharp(weapons)
	var n := a.butcher(blade)
	if n > 0:
		n += int(perk_f("meat_add", 0.0))
		gain_tree_xp("life", 8.0)
	add_item("meat", n)
	var hide: Array = Woods.skin(a.kind, blade)
	if hide[1] > 0:
		add_item(hide[0], hide[1])
	world.make_noise(position, NOISE_SEARCH * 0.6)
	Sfx.play("pickup")
	message.emit("고기 %d개%s를 얻었다%s" % [n, ", %s %d개" % [Items.LIST[hide[0]]["name"], hide[1]] if hide[1] > 0 else "", "" if blade or n <= 1 else ". 날붙이가 있었으면 가죽까지 건졌을 거다"])


## 붕대를 감아요. part가 비어 있으면 가장 급한 상처부터
func use_bandage(part: String = "") -> void:
	if part == "":
		var worst := 0.0
		for id: String in wounds:
			var w: Dictionary = wounds[id]
			var need: float = w["bleed"] * 100.0 + w["sev"] * 0.1
			if not w["band"] and w["kind"] != "bruise" and need > worst:
				worst = need
				part = id
	if not wounds.has(part) or wounds[part]["band"] or wounds[part]["kind"] == "bruise":
		message.emit("붕대를 감을 상처가 없다")
	elif bandages <= 0:
		message.emit("붕대가 없다")
	else:
		bandages -= 1
		wounds[part]["band"] = true
		wounds[part]["bleed"] = 0.0
		wounds[part]["sev"] *= 0.8 / perk_f("bandage", 1.0)
		health = minf(health_cap(), health + BANDAGE_HEAL * perk_f("bandage", 1.0))
		gain_tree_xp("medic", 5.0)
		Sfx.play("pickup")
		message.emit("%s에 붕대를 감았다" % Body.PARTS[part]["name"])


# ---------------------------------------------------------------- 몸 상태

## 피가 빠지는 양 (1초마다)
func bleeding() -> float:
	var total := 0.0
	for id: String in wounds:
		total += wounds[id]["bleed"]
	return total * perk_f("bleed", 1.0)


## 상처가 아물기 전에는 체력이 여기까지만 돌아와요.
func health_cap() -> float:
	var sum := 0.0
	for id: String in wounds:
		sum += wounds[id]["sev"]
	return maxf(max_health() * 0.4, max_health() - sum * 0.5 * perk_f("wound_cap", 1.0))


func _pain(ids: Array[String]) -> float:
	var worst := 0.0
	for id in ids:
		if wounds.has(id):
			worst = maxf(worst, wounds[id]["sev"] * (0.5 if wounds[id]["band"] else 1.0))
	return clampf(worst / 50.0, 0.0, 1.0) * (0.3 if vit.dull > 0.0 else 1.0)


## 다리를 다친 정도 (0~1). 절뚝거리고, 심하면 못 뛰어요.
func limp() -> float:
	return clampf(maxf(_pain(Body.LEGS), vit.lame()), 0.0, 1.0)


## 팔을 다친 정도 (0~1). 휘두르는 힘과 조준이 나빠져요.
func arm_pain() -> float:
	return clampf(_pain(Body.ARMS) + 0.25 * vit.hands_lost(), 0.0, 1.0)


## 내 지붕이나 망루가 내려앉았어요. 위에 있었으면 떨어지고, 밑에 있었으면 맞아요
func roof_down(cells: Array) -> void:
	var here := world.cell_of(position)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.level == 0 and world.cell_of(z.position) in cells:
			z.hurt(40.0, z.position)
		elif z.level == 1 and world.cell_of(z.position) in cells:
			z.level = 0
			z.lift = 0.0
			z.over = {}
			z.hurt(30.0, z.position)
	if not here in cells or dead:
		return
	if level > 0:
		if vehicle == null and world.roof_of(here) == 0:
			_fall_off(Vector2.ZERO)
		message.emit("발밑이 무너졌다!")
	elif world.floors.now == 0 and vehicle == null:
		hurt(12.0, ["head", "chest", "l_arm", "r_arm"].pick_random(), true)
		message.emit("지붕이 내려앉았다!")


## 비를 안 맞는 곳에 있는지: 지붕 아래나, 지붕 있는 차 안
## 걸친 것이 얼마나 따뜻한지 0 ~ 1
func warmth() -> float:
	var k := 0.0
	for slot: String in worn:
		k += float(Gear.ARMORS[worn[slot]].get("warm", 0.0)) * (0.4 + 0.6 * Tailor.hp(Tailor.code(self, worn[slot])) / 100.0)
	return minf(1.0, k + Tailor.shag(self))


func sheltered() -> bool:
	if Woods.tented(self):
		return true
	if vehicle != null:
		return vehicle.stats()["cover"]
	return level == 1 and Loft.covered(world, world.cell_of(position)) or level == 0 and (world.is_indoor(world.cell_of(position)) or world.floors.now == 0 and Venue.covers(world, world.cell_of(position)))


## 좀비가 쓰러졌을 때 (zombie.gd가 불러요)
func on_zombie_down(at: Vector2) -> void:
	var d := at.distance_to(position)
	if d < 90.0:
		habits.add("melee")
	if d < 700.0:
		habits.add("kills")


## 불을 붙일 수 있으면 태울 것의 이름, 아니면 ""
func fire_starter() -> String:
	if stuff.get("lighter", 0) <= 0:
		return ""
	return "soju" if stuff.get("soju", 0) > 0 else ("fuel" if fuel > 0 else "")


## 터진 자리에 불이 붙기도 해요
func ignite_near(at: Vector2) -> void:
	if fire != null and randf() < 0.5:
		fire.splash(at)


func burn_fuel() -> void:
	var with := fire_starter()
	if with != "":
		add_item(with, -1)
		Sfx.play("whoosh", position, -4.0)


## 입과 코를 가리는 것을 쓰고 있는지
func masked() -> bool:
	return worn.has("mask") or sealed()


## 머리부터 발끝까지 막힌 방호복을 입고 있는지. 좀비의 이빨도, 산도, 가스도 안 통해요
func sealed() -> bool:
	return Gear.ARMORS.get(worn.get("body", ""), {}).get("seal", false)


func _update_wet(delta: float) -> void:
	if not sheltered() and world.rain > 0.02:
		# 가랑비에는 어느 정도까지만 젖어요.
		var most := minf(100.0, world.rain * 160.0)
		if wet < most:
			wet = minf(most, wet + 100.0 / SOAK_TIME * world.rain * (SNOW_SOAK if world.snowing() else 1.0) * perk_f("soak", 1.0) * delta)
	else:
		wet = maxf(0.0, wet - 100.0 / DRY_TIME * (1.0 if sheltered() else 0.5) * delta)


func _update_body(delta: float) -> void:
	delta *= world.rush                # 자는 동안에는 몸의 시간도 같이 빨리 흘러요
	if god:
		_stay_well(delta)
		return
	hunger = minf(100.0, hunger + 100.0 / HUNGER_TIME * perk_f("hunger", 1.0) * (0.5 if asleep else 1.0) * delta)
	if not asleep:
		tired = minf(100.0, tired + 100.0 / TIRE_TIME * delta)
	_update_wet(delta)
	Tailor.grow(self, delta)
	var lost := vit.update(delta)
	var resting := 3.0 if in_safe_zone and not moving else 1.0
	for id: String in wounds.keys():
		var w: Dictionary = wounds[id]
		lost += w["bleed"] * perk_f("bleed", 1.0) * delta
		w["bleed"] = maxf(0.0, w["bleed"] - Body.BLEED_STOP * delta)
		if w.get("germ", 0.0) > 25.0:
			continue                   # 곪은 상처는 소독하기 전에는 안 아물어요
		w["sev"] -= (Body.HEAL_BANDAGED if w["band"] or w["kind"] == "bruise" else Body.HEAL) * resting * perk_f("heal_speed", 1.0) * delta
		if w["sev"] <= 0.0:
			wounds.erase(id)
	if hunger >= 99.0 and health > 10.0:
		lost += 0.03 * delta
	if lost > 0.0:
		health -= lost
		if health <= 0.0:
			_die()
	elif hunger < 70.0 and vit.thirst < 80.0 and health < health_cap():
		health = minf(health_cap(), health + NATURAL_REGEN * (1.4 if hunger < FULL else 1.0) * delta)


## 무적일 때: 늘 말끔해요. 취기나 약 기운처럼 써 본 물건의 효과는 그대로 돌아가요
func _stay_well(delta: float) -> void:
	wounds.clear()
	hunger = minf(hunger, 20.0)
	tired = minf(tired, 15.0)
	wet = 0.0
	chill = 0.0
	exhausted = false
	vit.stay_well()
	Tailor.grow(self, delta)
	vit.update(delta)
	health = max_health()
	stamina = max_stamina()


## 화면 오른쪽에 뜨는 몸 상태 그림들 (moodles.gd). [이름, 세기 1~3, 설명]
func moods() -> Array:
	var out: Array = []
	var blood := bleeding()
	if blood > 0.0:
		out.append(["blood", 1 if blood < 0.15 else (2 if blood < 0.5 else 3), "피가 난다"])
	var hp := health / max_health()
	if hp < 0.75:
		out.append(["pain", 1 if hp > 0.5 else (2 if hp > 0.25 else 3), "아프다" if hp > 0.25 else "쓰러질 것 같다"])
	if limp() > 0.3:
		out.append(["leg", 2 if limp() > 0.6 else 1, "다리를 전다"])
	if exhausted or stamina < max_stamina() * 0.3:
		out.append(["breath", 3 if exhausted else 1, "숨이 턱까지 찼다" if exhausted else "숨이 찬다"])
	if hunger > 45.0:
		out.append(["hunger", 1 if hunger < 70.0 else (2 if hunger < 90.0 else 3), "출출하다" if hunger < 70.0 else ("배고프다" if hunger < 90.0 else "굶주렸다")])
	vit.moods(out)
	if tired > DROWSY:
		out.append(["tired", 1 if tired < 75.0 else (2 if tired < SLEEPY else 3), "졸리다" if tired < 75.0 else ("피곤해서 몸이 무겁다" if tired < SLEEPY else "눈이 저절로 감긴다")])
	if wet > 30.0:
		var icy: bool = world.season == 3
		out.append(["wet", 1 if wet < 65.0 else (3 if icy else 2), "옷이 젖었다" if wet < 65.0 else ("젖은 몸이 얼어붙을 것 같다" if icy else "흠뻑 젖어서 으슬으슬하다")])
	var load := load_ratio()
	if load > 0.75:
		out.append(["load", 1 if load <= 1.0 else (2 if load < 1.3 else 3), "짐이 묵직하다" if load <= 1.0 else ("짐이 너무 무겁다" if pack.spill <= 0 else "가방이 넘쳐서 두 팔에 안고 있다")])
	if hunger < FULL or food_boost > 0.0:
		out.append(["full", 0, "배가 든든하다" if hunger < FULL else "먹고 나니 기운이 돈다"])
	vit.boons(out)
	return out


## 물건을 발밑에 내려놓아요. 다시 뒤져서 주울 수 있어요.
func drop_item(item: String, n: int) -> void:
	n = mini(n, get_item(item))
	if n <= 0 or vehicle != null or _busy or item == "money":
		return
	var pile := {item: n}
	if item.begins_with("w:"):
		var id := item.substr(2)
		if weapons[id] > 0:
			pile["wear:" + id] = weapons[id]
		unload(id)
		_lose_weapon(id)
	elif item.begins_with("a:"):
		if cloth.has(item.substr(2)):
			pile["wear:" + item] = cloth[item.substr(2)]
		_lose_armor(item.substr(2))
	else:
		if born.has(item):
			pile["born:" + item] = int(born[item])
		add_item(item, -n)
	world.drop_loot(world.cell_of(position), level, pile)
	Sfx.play("land", null, -8.0)


func eat_food() -> void:
	if home != null and home.snack():
		return
	if food <= 0:
		message.emit("음식이 없다")
		return
	food -= 1
	hunger = maxf(0.0, hunger - FOOD_FILLS * perk_f("food_boost", 1.0))
	stamina = max_stamina()
	exhausted = false
	Sfx.play("pickup")
	food_boost = FOOD_BOOST_TIME * perk_f("food_boost", 1.0)


## 안전 구역 안에서 무거운 고철을 창고에 넣고, 작업대가 만들어 둔 부품을 꺼내요.
func stash() -> void:
	if not in_safe_zone:
		message.emit("안전 구역 안에서만 창고를 쓸 수 있다")
		return
	if scrap <= 0 and stash_parts <= 0 and stash_traps <= 0:
		message.emit("넣을 고철도, 꺼낼 부품이나 덫도 없다")
		return
	var notes: Array[String] = []
	if scrap > 0:
		notes.append("고철 %d개를 넣었다" % scrap)
		stash_scrap += scrap
		scrap = 0
	if stash_parts > 0:
		notes.append("부품 %d개를 꺼냈다" % stash_parts)
		parts += stash_parts
		stash_parts = 0
	if stash_traps > 0:
		notes.append("덫 %d개를 꺼냈다" % stash_traps)
		traps += stash_traps
		stash_traps = 0
	message.emit(". ".join(notes))


# ---------------------------------------------------------------- 직업

## 직업 효과 하나를 읽어요. 그 직업에 없는 효과면 기본값을 돌려줘요.
func perk(key: String, default: Variant) -> Variant:
	return perks.get(key, default)


## 숫자로 된 효과를 읽을 때 써요.
func perk_f(key: String, default: float) -> float:
	return float(perks.get(key, default))


## 근접 무기의 갈래에만 듣는 효과. school을 비우면 지금 손에 든 것 (skills.gd의 "blade.dmg" 같은 것)
## 도검과 도끼는 갈래 모두에 듣는 것("axe.dmg")에 그 손에만 듣는 것("axe2.dmg")이 곱해져요
func arm_f(key: String, default: float, school := "?") -> float:
	var s := Melee.held(self) if school == "?" else school
	if s == "":
		return default
	var own := s + "." + key
	var all := Gear.tree_of(s) + "." + key
	if own != all and perks.has(own):
		return float(perks[own]) * perk_f(all, 1.0)
	return perk_f(all, default)


func max_health() -> float:
	return MAX_HEALTH + perk_f("health_add", 0.0)


func max_stamina() -> float:
	return (MAX_STAMINA + perk_f("stamina_add", 0.0)) * (1.0 - 0.25 * drowsy())


func job_name() -> String:
	return Jobs.find(job)["name"]


## 직업을 정해요. with_items가 true면 그 직업의 시작 물건도 받아요.
func apply_job(id: String, with_items: bool) -> void:
	var j := Jobs.find(id)
	job = j["id"]
	traits = j["traits"].duplicate()
	for cloth_: String in Gear.START_CLOTHES:      # 하던 일의 옷차림 그대로예요
		_lose_armor(cloth_)
	for cloth_: String in j["wear"]:
		armors[cloth_] = true
		_put_on(Gear.ARMORS[cloth_]["slot"], cloth_)
	refresh_perks()
	carry_cap = CARRY_CAP + perk_f("carry_add", 0.0)
	health = max_health()
	stamina = max_stamina()
	if not with_items:
		return
	for item: String in j["items"]:
		add_item(item, j["items"][item])
	money += int(j.get("money", 0))
	if j.has("fr_level"):
		fr_level = j["fr_level"]
		skill_points += j["fr_level"]
	# 총을 들고 시작하면 탄창을 채워 둬요.
	for id2: String in weapons:
		if Gear.WEAPONS[id2]["gun"]:
			var kind: String = Gear.WEAPONS[id2]["ammo"]
			var take: int = mini(Gear.WEAPONS[id2]["mag"], ammo.get(kind, 0))
			mags[id2] = take
			ammo[kind] = ammo.get(kind, 0) - take


# ---------------------------------------------------------------- 후계자

## 죽으면 다른 사람이 뒤를 이어요. 새 사람이라 몸에 지녔던 물건과 돈, 익힌 기술은 전부 사라지고,
## 거점과 창고, 가게 금고는 그대로 남아요.
func become(new_name: String, pos: Vector2) -> void:
	char_name = new_name
	turned = null
	if vehicle != null:
		vehicle.rider = null
		vehicle.speed = 0.0
		vehicle.air = false
	vehicle = null
	flying = false
	fuel = 0
	feeds = 0
	wool = 0
	stuff = {}
	hauling = {}
	born = {}
	gas = 0
	vit.reset()
	habits.n = {}
	manuals = {}
	reading = ""
	read_done = {}
	for skill: String in prof:
		prof[skill] = 0
	position = pos
	_stair = Vector2i(-1, -1)
	_stair_done = false
	_rise = 0.0
	_saved_floor = 0
	world.floors.go(world.floors.bid, 0)
	level = 0
	lift = 0.0
	pose = ""
	_busy = false
	down_t = -1.0
	_snag = false
	_chore = {}
	throwing = ""
	dead = false
	job = "none"
	traits = []
	perks = {}
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	exhausted = false
	food_boost = 0.0
	hurt_flash = 0.0
	planks = 0
	food = 0
	bandages = 0
	scrap = 0
	parts = 0
	traps = 0
	money = 0
	brass = []
	quills = []
	venom = {}
	sick = []
	tips = {}
	tipped = true
	mods = {}
	gun_mods = {}
	_tuned = {}
	weapons = {}
	equipped = "fists"
	off_hand = ""
	mags = {}
	ammo = {}
	armors = {}
	cloth = {}
	Tailor.fresh_face(self)
	worn = {}
	wounds = {}
	hunger = 15.0
	tired = 15.0
	asleep = false
	wet = 0.0
	building = false
	reload_t = 0.0
	carry_cap = CARRY_CAP
	fr_level = 0
	fr_xp = 0.0
	skill_points = 0
	for tree: String in tree_level:
		tree_level[tree] = 0
		tree_xp[tree] = 0.0
		tree_points[tree] = 0
	skills.clear()
	_dress()
	world.set_view_level(0)


# ---------------------------------------------------------------- 피해

var _slid := false                # 방호복에 이빨이 미끄러진 것을 알아챘는지
var _grabbed := false             # 깨진 차창으로 들어온 손에 맞는 중

## part = 맞은 부위 (비우면 아무 데나), blunt = 부딪히거나 떨어져서 다쳤는지, by = 누구한테 ("zombie"면 물릴 수 있어요. "bullet"은 총알)
## src = 때린 것 (방패가 그쪽을 향해 있으면 막아요)
func hurt(amount: float, part: String = "", blunt: bool = false, by: String = "", src: Node2D = null) -> void:
	if dead or away or god:
		return
	if vehicle != null and vehicle.stats()["cover"] and not vehicle.broken() and amount < 50.0 and not _grabbed and not boarding.exposed(self) and not (manning and randf() < Roofgun.BARED):
		# 차 안에 있으면 좀비는 차체를 두드려요. 차가 많이 상하면 유리가 깨져서, 창을 막지 않은 느린 차에는 팔이 들어와요
		vehicle.damage(amount * 0.6, "side")
		if by == "zombie":
			Plating.prick(vehicle)
			if not vehicle.stats().has("armor") and vehicle.hp < vehicle.stats()["hp"] * 0.4 and absf(vehicle.speed) < 160.0 and randf() < 0.3 * Plating.gap(vehicle):
				message.emit("깨진 창으로 손이 들어온다!")
				_grabbed = true
				hurt(amount * 0.6, ["l_arm", "r_arm", "head"][randi() % 3], false, by)
				_grabbed = false
				return
		if asleep:
			woken.emit("차가 흔들린다!")
		hurt_flash = 0.12
		Sfx.play("bash", position)
		return
	if vehicle != null and vehicle.kind in Plating.BIKES and not blunt:
		var plate := Plating.shelter(vehicle)
		if plate != "":
			vehicle.damage(amount * 0.4, plate)      # 다리나 가슴 앞의 철판이 대신 맞아요
			Sfx.play("clatter", position, -4.0)
			return
	if vehicle != null and vehicle.kind == "horse" and randf() < 0.45:
		# 말 위에 있으면 반쯤은 말이 대신 맞아요
		vehicle.damage(amount)
		Sfx.play("neigh", position)
		return
	amount = Shield.take(self, amount, src, by)
	if amount <= 0.0:
		return
	if by in ["zombie", "acid"] and sealed():
		hurt_flash = 0.06
		Sfx.play("thud", position, -5.0, 1.2)
		if by == "zombie" and not _slid:
			_slid = true
			message.emit("이빨이 겉감에서 미끄러진다. 안까지 닿지 않는다")
		return
	if part == "":
		part = Body.random_part()
		while vit.missing.has(part):
			part = Body.random_part()
	if asleep:
		amount *= 1.4                  # 자다가 맞으면 막을 새가 없어요
	if by == "zombie" and Tailor.grabbed(self, part):
		amount *= 1.25
		message.emit("긴 머리채를 잡혔다!")
	var got := amount * (1.0 - block_at(part)) * perk_f("damage_taken", 1.0) * (1.0 if blunt else Melee.guard(self))
	var spare := Tailor.guard(self, part)
	Tailor.tear(self, part, amount, blunt)
	health = maxf(0.0, health - got)
	habits.add("hurt", got)
	# 옷과 방어구가 거의 다 막았으면 상처까지는 안 나요.
	if got > 2.5:
		var kind := Body.kind_of(got, blunt)
		var old: Dictionary = wounds.get(part, {"kind": kind, "sev": 0.0, "bleed": 0.0, "band": false})
		var bleed: float = Body.WOUNDS[kind]["bleed"]
		wounds[part] = {"kind": Body.worse(old["kind"], kind), "sev": minf(100.0, old["sev"] + got * 1.6),
			"bleed": maxf(old["bleed"], bleed), "band": old["band"] and bleed <= 0.0}
		for more: String in ["germ", "bite", "stump"]:
			if old.has(more):
				wounds[part][more] = old[more]
		vit.on_wound(wounds[part], by, spare)
	hurt_flash = 0.3
	Sfx.play("hurt")
	get_tree().call_group("fx_shake", "shake", 7.0)
	get_tree().call_group("fx_view", "burst", position, lift, Color("c0392b"), 5)
	if health <= 0.0:
		bitten_down = by == "zombie"
		_die()


func _die() -> void:
	if not dead and not god:
		health = 0.0
		dead = true
		if vehicle != null:
			vehicle.rider = null
			vehicle.speed = 0.0
			vehicle.air = false
			vehicle = null
			flying = false
			lift = 0.0
		died.emit()


# ---------------------------------------------------------------- 저장

## 넘거나 오르는 동작 중인지 (이때는 저장을 미뤄요)
func is_busy() -> bool:
	return _busy or away or asleep


func to_save() -> Dictionary:
	return {
		"x": position.x, "y": position.y, "level": level, "floor": world.floors.now,
		"quills": quills.map(func(q: Array) -> Array: return [snappedf(q[0].x, 0.1), snappedf(q[0].y, 0.1), q[1], q[2], q[3], snappedf(q[4], 0.01)]),
		"brass": brass.map(func(b: Array) -> Array: return [snappedf(b[0].x, 0.1), snappedf(b[0].y, 0.1), b[1], b[2]]),
		"health": health, "stamina": stamina, "food_boost": food_boost,
		"planks": planks, "food": food, "bandages": bandages, "scrap": scrap,
		"hauling": hauling.duplicate(true), "stash_scrap": stash_scrap, "money": money, "carry_cap": carry_cap,
		"parts": parts, "traps": traps, "stash_parts": stash_parts, "stash_ammo": stash_ammo, "stash_traps": stash_traps, "has_pipe": has_pipe,
		"char_name": char_name, "job": job, "traits": traits,
		"weapons": weapons, "equipped": equipped, "mags": mags, "ammo": ammo, "mods": mods, "gun_mods": gun_mods,
		"armors": armors.keys(), "cloth": cloth, "hair": [hair, beard, hair_dye, hair_own, mane], "lady": lady, "worn": worn, "off_hand": off_hand, "wounds": wounds, "hunger": hunger, "wet": wet, "tired": tired,
		"fr_level": fr_level, "fr_xp": fr_xp, "skill_points": skill_points, "skills": skills.keys(),
		"hands": true, "tree_level": tree_level, "tree_xp": tree_xp, "tree_points": tree_points,
		"light_on": light_on, "fuel": fuel, "feeds": feeds, "wool": wool, "manuals": manuals, "prof": prof, "reading": reading, "read_done": read_done,
		"riding": vehicle.id if vehicle != null else "", "stuff": stuff, "born": born, "gas": gas, "vit": vit.to_save(), "habits": habits.n, "venom": venom, "tips": tips, "tipped": tipped,
	}


func from_save(d: Dictionary) -> void:
	position = Vector2(d["x"], d["y"])
	level = int(d["level"])
	_saved_floor = int(d.get("floor", 0))
	lift = world.lift_of(level)
	world.set_view_level(level)
	health = float(d["health"])
	stamina = float(d["stamina"])
	food_boost = float(d["food_boost"])
	planks = int(d["planks"])
	hauling = d.get("hauling", {}).duplicate(true)
	if not hauling.is_empty():
		hauling["items"] = Sector._items(hauling.get("items", {}))
	food = int(d["food"])
	bandages = int(d["bandages"])
	scrap = int(d["scrap"])
	stash_scrap = int(d["stash_scrap"])
	money = int(d["money"])
	carry_cap = float(d["carry_cap"])
	parts = int(d.get("parts", 0))
	fuel = int(d.get("fuel", 0))
	feeds = int(d.get("feeds", 0))
	wool = int(d.get("wool", 0))
	light_on = bool(d.get("light_on", true))
	manuals = {}
	for id: String in d.get("manuals", {}):
		manuals[id] = int(d["manuals"][id])
	for skill: String in prof:
		prof[skill] = int(d.get("prof", {}).get(skill, 0))
	reading = String(d.get("reading", ""))
	read_done = {}
	for id: String in d.get("read_done", {}):
		read_done[id] = float(d["read_done"][id])
	traps = int(d.get("traps", 0))
	stash_parts = int(d.get("stash_parts", 0))
	stash_ammo = int(d.get("stash_ammo", 0))
	stash_traps = int(d.get("stash_traps", 0))
	if d.has("weapons"):
		weapons = {}
		for id: String in d["weapons"]:
			if Gear.WEAPONS.has(id):
				weapons[id] = int(d["weapons"][id])
		brass = d.get("brass", []).map(func(b: Array) -> Array: return [Vector2(b[0], b[1]), int(b[2]), int(b[3])])
		quills = d.get("quills", []).filter(func(q: Array) -> bool: return Arsenal.AMMO.has(q[4])).map(func(q: Array) -> Array: return [Vector2(q[0], q[1]), int(q[2]), int(q[3]), String(q[4]), float(q[5])])
		mods = {}
		for id: String in d.get("mods", {}):
			if Arsenal.MODS.has(id):
				mods[id] = int(d["mods"][id])
		gun_mods = {}
		_tuned = {}
		for id: String in d.get("gun_mods", {}):
			for slot: String in d["gun_mods"][id]:
				if weapons.has(id) and Arsenal.MODS.has(d["gun_mods"][id][slot]):
					gun_mods.get_or_add(id, {})[slot] = String(d["gun_mods"][id][slot])
		equipped = String(d.get("equipped", "fists"))
		mags = {}
		for id: String in d.get("mags", {}):
			mags[id] = int(d["mags"][id])
		ammo = {}
		for kind: String in d.get("ammo", {}):
			ammo[kind] = int(d["ammo"][kind])
		armors = {}
		for id: String in d.get("armors", []):
			if Gear.ARMORS.has(id):
				armors[id] = true
		cloth = {}
		for id: String in d.get("cloth", {}):
			if armors.has(id):
				cloth[id] = int(d["cloth"][id])
		worn = {}
		if d.has("worn"):
			for slot: String in d["worn"]:
				if armors.has(String(d["worn"][slot])):
					worn[slot] = String(d["worn"][slot])
		else:
			# 예전 저장: 몸과 머리만 있었어요.
			for id: String in armors:
				give_armor(id)
			_dress()
		off_hand = String(d.get("off_hand", "")) if not equipped in Gear.TWO_HANDED else ""
	elif bool(d.get("has_pipe", false)):
		has_pipe = true   # 예전 저장
	var mop: Array = d.get("hair", [1.0, 0.0, 0, 0])
	lady = bool(d.get("lady", false))
	hair = float(mop[0])
	beard = float(mop[1])
	hair_dye = int(mop[2])
	hair_own = int(mop[3])
	mane = String(mop[4]) if mop.size() > 4 else ""
	wounds = Body.from_save(d.get("wounds", {}))
	vit.from_save(d.get("vit", {}))
	stuff = {}
	for id: String in d.get("stuff", {}):
		if Items.LIST.has(id):
			stuff[id] = int(d["stuff"][id])
	born = {}
	for id: String in d.get("born", {}):
		born[id] = float(d["born"][id])
	tipped = bool(d.get("tipped", true))
	tips = {}
	for id: String in d.get("tips", {}):
		if weapons.has(id) and Arsenal.AMMO.has(d["tips"][id]):
			tips[id] = String(d["tips"][id])
	venom = {}
	sick = []
	for id: String in d.get("venom", {}):
		if weapons.has(id):
			venom[id] = int(d["venom"][id])
	gas = int(d.get("gas", 0))
	habits.from_save(d.get("habits", {}))
	hunger = float(d.get("hunger", 15.0))
	wet = float(d.get("wet", 0.0))
	tired = float(d.get("tired", 20.0))
	asleep = false
	char_name = String(d.get("char_name", char_name))
	job = String(d.get("job", "none"))
	traits = d.get("traits", Jobs.find(job)["traits"]).duplicate()
	fr_level = int(d.get("fr_level", 0))
	fr_xp = float(d.get("fr_xp", 0.0))
	skill_points = int(d.get("skill_points", 0))
	skills.clear()
	for id: String in d.get("skills", []):
		if Skills.known(id):
			skills[id] = true
	var had: Dictionary = d.get("tree_level", {})
	var old: Array = (Skills.HEIRS.keys() + Skills.ARMS).filter(func(t: String) -> bool: return not had.has(t))
	for key: String in ["tree_level", "tree_xp", "tree_points"]:
		Skills.inherit(d.get(key, {}))
	for tree: String in tree_level:
		tree_level[tree] = int(d.get("tree_level", {}).get(tree, 0))
		tree_xp[tree] = float(d.get("tree_xp", {}).get(tree, 0.0))
		tree_points[tree] = int(d.get("tree_points", {}).get(tree, 0))
	# 갈래가 나뉘기 전의 저장: 레벨은 그대로 물려받고, 아직 안 배운 만큼 포인트로 돌려받아요
	for tree: String in old:
		tree_points[tree] = maxi(0, tree_level[tree] - Skills.spent(tree, skills))
	if "blade" in old:                # 근력의 무기 기술이 따로 나갔어요
		tree_points["might"] = maxi(0, tree_level["might"] - Skills.spent("might", skills))
	if not d.get("hands", false):     # 도검과 도끼의 길이 한 손과 두 손으로 바뀌었어요. 길에서 배운 것은 돌려받고 다시 골라요
		for tree: String in ["blade", "axe"]:
			for s: Dictionary in Skills.TREES[tree]["paths"][0]["skills"] + Skills.TREES[tree]["paths"][1]["skills"]:
				tree_points[tree] += int(skills.erase(s["id"]))
	if "medic" in old:
		tree_points["life"] = maxi(tree_points["life"], tree_level["life"] - Skills.spent("life", skills))
	refresh_perks()
