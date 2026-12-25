class_name Items
extends RefCounted
## 자잘한 물건들의 표. 음식, 약, 연장처럼 "몇 개" 가지고 다니는 것은 모두 여기에 있어요.
## 판자, 고철처럼 예전부터 있던 것과 무기, 옷은 player.gd와 gear.gd에 따로 있고, 나머지는 player.stuff에 담겨요.
##   group = 소지품 창의 묶음 (bag_panel.gd의 GROUPS), use = 쓰기 단추의 글 (없으면 재료),
##   price = 거점에서 파는 값 (없으면 안 팔아요), rep = 그 값에 필요한 평판

const LIST := {
	# 약
	"disinfect": {"name": "소독약", "weight": 0.2, "color": "b8d4c8", "group": "t", "use": "소독", "price": 18, "rep": 0, "note": "더러워진 상처를 씻어요. 곪기 전에 쓰는 게 좋아요"},
	"antibiotic": {"name": "항생제", "weight": 0.05, "color": "e8c860", "group": "t", "use": "먹기", "price": 55, "rep": 15, "note": "곪은 상처를 가라앉혀요. 하루의 4분의 1쯤 들어요"},
	"painkiller": {"name": "진통제", "weight": 0.05, "color": "d86a5a", "group": "t", "use": "먹기", "price": 14, "rep": 0, "note": "한동안 아픈 줄 모르고 움직여요"},
	"booster": {"name": "면역제", "weight": 0.05, "color": "7ab0d8", "group": "t", "use": "먹기", "price": 90, "rep": 25, "note": "몸이 병과 싸우는 힘을 북돋워요"},
	"shield": {"name": "예방약", "weight": 0.05, "color": "9a86c8", "group": "t", "use": "먹기", "price": 120, "rep": 35, "note": "물리기 전에 먹어 두면 옮을 위험이 크게 줄어요. 반나절쯤 들어요"},
	"cure": {"name": "시제품 치료제", "weight": 0.1, "color": "f0f0ff", "group": "t", "use": "맞기", "note": "임상 시험 딱지가 붙은 주사기. 정말 듣는지는 아무도 몰라요"},
	"thermometer": {"name": "체온계", "weight": 0.05, "color": "e0e4e8", "group": "t", "use": "재기", "price": 12, "rep": 0, "note": "열이 있는지 재요"},
	"saw": {"name": "뼈톱", "weight": 0.6, "color": "a8b0b8", "group": "o", "price": 40, "rep": 10, "note": "병원에서 쓰던 톱. 이걸 쓸 일이 없기를"},
	"pick": {"name": "철사 따개", "weight": 0.02, "color": "aab4bc", "group": "o", "price": 9, "rep": 0, "note": "자물쇠를 조용히 열 때 써요. 서툴면 부러져요"},
	# 물과 음식 (homestead.gd). eat = [배고픔, 목마름, 기분]이 가시는 정도, keep = 이만큼(초) 지나면 상해요, risk = 탈이 날 확률, left = 먹고 남는 것
	"water": {"name": "생수", "weight": 0.5, "color": "8fc4e8", "group": "d", "use": "마시기", "eat": [0, 40, 0], "left": "bottle", "price": 7, "rep": 0, "say": "물을 마셨어요", "note": "마셔도 되는 물"},
	"rawwater": {"name": "받은 물", "weight": 0.5, "color": "9ab0a8", "group": "d", "use": "마시기", "eat": [0, 38, -1], "risk": 0.32, "left": "bottle", "say": "물을 마셨어요. 흙내가 나요", "note": "빗물이나 강물. 끓여 마시는 게 좋아요"},
	"bottle": {"name": "빈 병", "weight": 0.05, "color": "c8dce4", "group": "d", "note": "물을 담을 수 있어요"},
	"juice": {"name": "캔 음료", "weight": 0.35, "color": "e08a3a", "group": "d", "use": "마시기", "eat": [6, 26, 3], "price": 6, "rep": 0, "say": "단맛이 돌아요", "note": "미지근하지만 달아요"},
	"can": {"name": "통조림", "weight": 0.4, "color": "b8a060", "group": "d", "use": "먹기", "eat": [26, 0, 1], "price": 9, "rep": 0, "note": "언제 먹어도 괜찮아요"},
	"ramen": {"name": "라면", "weight": 0.12, "color": "d85a3a", "group": "d", "use": "먹기", "eat": [16, -8, 1], "price": 6, "rep": 0, "say": "생라면을 부숴 먹었어요. 목이 말라요", "note": "끓이면 훨씬 든든해요"},
	"hotramen": {"name": "끓인 라면", "weight": 0.6, "color": "e0482a", "group": "d", "use": "먹기", "eat": [40, 14, 12], "keep": 3600.0, "say": "뜨끈한 국물이 온몸에 퍼져요", "note": "식기 전에 드세요"},
	"meat": {"name": "생고기", "weight": 0.5, "color": "c2453a", "group": "d", "use": "먹기", "eat": [18, 0, -6], "risk": 0.5, "keep": 9000.0, "price": 10, "rep": 0, "note": "익혀 먹어야 해요. 하루 남짓이면 상해요"},
	"fish": {"name": "생선", "weight": 0.4, "color": "8a9ab0", "group": "d", "use": "먹기", "eat": [14, 2, -4], "risk": 0.35, "keep": 7000.0, "price": 9, "rep": 0, "note": "금세 상해요"},
	"egg": {"name": "달걀", "weight": 0.06, "color": "f0dcc0", "group": "d", "use": "먹기", "eat": [9, 0, -1], "risk": 0.08, "keep": 50000.0, "price": 5, "rep": 0, "note": "일주일은 가요"},
	"milk": {"name": "우유", "weight": 0.4, "color": "f4f4ee", "group": "d", "use": "마시기", "eat": [16, 24, 2], "keep": 9500.0, "price": 9, "rep": 0, "say": "우유를 마셨어요", "note": "하루가 지나면 시큼해져요"},
	"veg": {"name": "채소", "weight": 0.3, "color": "6aa84a", "group": "d", "use": "먹기", "eat": [14, 6, 1], "keep": 28000.0, "price": 6, "rep": 0, "note": "국을 끓이거나 김치를 담가요"},
	"fruit": {"name": "과일", "weight": 0.3, "color": "d86a7a", "group": "d", "use": "먹기", "eat": [13, 12, 5], "keep": 26000.0, "price": 8, "rep": 0, "note": "달고 물이 많아요"},
	"roast": {"name": "구운 고기", "weight": 0.4, "color": "8a5230", "group": "d", "use": "먹기", "eat": [36, 0, 9], "keep": 14000.0, "say": "육즙이 흘러요. 이게 얼마 만이에요", "note": "이틀쯤은 가요"},
	"roastfish": {"name": "구운 생선", "weight": 0.35, "color": "a08050", "group": "d", "use": "먹기", "eat": [30, 0, 7], "keep": 12000.0, "note": "하루 남짓 가요"},
	"soup": {"name": "뜨끈한 국", "weight": 0.6, "color": "b86a3a", "group": "d", "use": "먹기", "eat": [38, 24, 14], "keep": 12000.0, "say": "속이 확 풀려요", "note": "배도 부르고 목도 축여요"},
	"omelet": {"name": "달걀부침", "weight": 0.15, "color": "f0c040", "group": "d", "use": "먹기", "eat": [24, 0, 7], "keep": 9000.0, "note": "고소해요"},
	"stirfry": {"name": "통조림 볶음", "weight": 0.4, "color": "c07a40", "group": "d", "use": "먹기", "eat": [30, 2, 8], "keep": 12000.0, "note": "통조림도 볶으면 요리예요"},
	"smoked": {"name": "훈제 고기", "weight": 0.35, "color": "6a3a24", "group": "d", "use": "먹기", "eat": [32, -4, 6], "keep": 90000.0, "note": "열흘 넘게 가요"},
	"jerky": {"name": "육포", "weight": 0.15, "color": "5a2c20", "group": "d", "use": "먹기", "eat": [26, -6, 3], "price": 14, "rep": 10, "note": "가볍고 안 상해요"},
	"driedfish": {"name": "말린 생선", "weight": 0.15, "color": "9a8a70", "group": "d", "use": "먹기", "eat": [22, -6, 1], "note": "가볍고 안 상해요"},
	"driedfruit": {"name": "말린 과일", "weight": 0.1, "color": "9a4a30", "group": "d", "use": "먹기", "eat": [15, -2, 5], "note": "달고 안 상해요"},
	"kimchi": {"name": "김치", "weight": 0.3, "color": "c8341e", "group": "d", "use": "먹기", "eat": [16, 2, 8], "keep": 160000.0, "price": 10, "rep": 5, "say": "아삭하고 매콤해요. 집 생각이 나요", "note": "오래 두고 먹어요"},
	"fruitwine": {"name": "과일주", "weight": 0.5, "color": "8a2a4a", "group": "d", "use": "마시기", "eat": [2, 8, 14], "drunk": 26.0, "left": "bottle", "price": 26, "rep": 10, "say": "달큰하게 취기가 올라요", "note": "마음은 풀리지만 손이 흔들려요"},
	"soju": {"name": "소주", "weight": 0.4, "color": "7ab88a", "group": "d", "use": "마시기", "eat": [0, 4, 12], "drunk": 34.0, "left": "glassbottle", "price": 12, "rep": 0, "say": "캬, 목이 뜨거워요", "note": "마음은 풀리지만 손이 흔들려요. 상처를 씻는 데도 써요"},
	"rotten": {"name": "상한 음식", "weight": 0.4, "color": "5a6a3a", "group": "d", "note": "못 먹어요. 돼지 먹이나 낚시 미끼로는 써요"},
	"burner": {"name": "휴대용 버너", "weight": 1.6, "color": "3a5a8a", "group": "o", "use": "켜기", "price": 35, "rep": 0, "note": "부탄가스를 꽂으면 어디서든 요리해요"},
	"butane": {"name": "부탄가스", "weight": 0.3, "color": "d8c840", "group": "o", "price": 10, "rep": 0, "note": "버너에 꽂아요. 한 통으로 네 번쯤 요리해요"},
	"rod": {"name": "낚싯대", "weight": 0.6, "color": "8a7a5a", "group": "o", "use": "낚시", "price": 25, "rep": 0, "note": "물가에서 써요. 상한 음식을 미끼로 쓰면 잘 물어요"},
	"soap": {"name": "비누", "weight": 0.1, "color": "f0d8e0", "group": "o", "price": 6, "rep": 0, "note": "물가에서 씻을 때 써요"},
	# 마음 (music.gd, company.gd)
	"boombox": {"name": "카세트", "weight": 1.8, "color": "4a4e58", "group": "o", "use": "틀기", "price": 40, "rep": 0, "note": "건전지로 돌아가요. 틀어 둔 채 두고 가면 좀비가 모여요"},
	"tape_a": {"name": "테이프 '막차'", "weight": 0.05, "color": "c8a050", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 들어요"},
	"tape_b": {"name": "테이프 '빗소리 블루스'", "weight": 0.05, "color": "5a7aa0", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 들어요"},
	"tape_c": {"name": "테이프 '여름밤'", "weight": 0.05, "color": "7aa86a", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 들어요"},
	"tape_d": {"name": "테이프 '골목길'", "weight": 0.05, "color": "a86a7a", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 들어요"},
	"lp_a": {"name": "LP '막차'", "weight": 0.2, "color": "c8a050", "group": "o", "price": 20, "rep": 5, "note": "전축에 걸어요"},
	"lp_b": {"name": "LP '빗소리 블루스'", "weight": 0.2, "color": "5a7aa0", "group": "o", "price": 20, "rep": 5, "note": "전축에 걸어요"},
	"lp_c": {"name": "LP '여름밤'", "weight": 0.2, "color": "7aa86a", "group": "o", "price": 20, "rep": 5, "note": "전축에 걸어요"},
	"lp_d": {"name": "LP '골목길'", "weight": 0.2, "color": "a86a7a", "group": "o", "price": 20, "rep": 5, "note": "전축에 걸어요"},
	"guitar": {"name": "통기타", "weight": 2.0, "color": "b07a3a", "group": "o", "use": "연주", "price": 45, "rep": 0, "note": "줄이 하나 끊어졌지만 켤 만해요"},
	"harmonica": {"name": "하모니카", "weight": 0.1, "color": "b8c0c8", "group": "o", "use": "연주", "price": 15, "rep": 0, "note": "기타보다 조용해요"},
	"candle": {"name": "향초", "weight": 0.2, "color": "e8d8b0", "group": "o", "use": "피우기", "price": 9, "rep": 0, "note": "켜 놓고 숨을 고르면 마음이 가라앉아요"},
	"journal": {"name": "빈 공책", "weight": 0.2, "color": "8a6a4a", "group": "o", "price": 8, "rep": 0, "note": "거점의 침상 맡에서 배운 것을 적어 둘 수 있어요"},
	# 차 부속 (garage.gd)
	"tire": {"name": "타이어", "weight": 7.0, "color": "26282c", "group": "o", "price": 45, "rep": 0, "note": "차 옆에서 살펴볼 때 갈아 끼워요"},
	"carbattery": {"name": "자동차 배터리", "weight": 5.0, "color": "3a5a8a", "group": "o", "price": 60, "rep": 5, "note": "차 옆에서 살펴볼 때 갈아요"},
	# 불과 공기 (fire.gd, world.gd의 foul)
	"lighter": {"name": "라이터", "weight": 0.05, "color": "d8503a", "group": "o", "price": 6, "rep": 0, "note": "불을 붙여요"},
	"molotov": {"name": "화염병", "weight": 0.5, "color": "d87a2a", "group": "o", "use": "던지기", "price": 30, "rep": 20, "note": "깨진 자리에서 불이 번져요. 집 안에서는 절대로"},
	"extinguisher": {"name": "소화기", "weight": 4.0, "color": "c83028", "group": "o", "use": "뿌리기", "price": 35, "rep": 0, "note": "앞쪽의 불을 꺼요. 너덧 번 쓰면 비어요"},
	"filter": {"name": "정화통", "weight": 0.2, "color": "5a6a50", "group": "o", "use": "끼우기", "price": 28, "rep": 10, "note": "방독면에 끼워요. 십여 분은 버텨요"},
	# 라디오 (radio.gd)
	"radio": {"name": "휴대용 라디오", "weight": 0.5, "color": "6a5a48", "group": "o", "use": "켜기", "price": 30, "rep": 0, "note": "건전지로 돌아가요. 아직 방송하는 데가 있을지도 몰라요. 작은 손잡이를 돌리면 남의 무전도 잡혀요"},
	"battery": {"name": "건전지", "weight": 0.1, "color": "c89a3a", "group": "o", "price": 9, "rep": 0, "note": "라디오에 넣어요"},
	# 소리 (lures.gd)
	"alarmclock": {"name": "자명종", "weight": 0.3, "color": "d8473c", "group": "o", "use": "던지기", "price": 16, "rep": 0, "note": "태엽을 감아 던지면 몇 초 뒤에 한참 울려요"},
	"firecracker": {"name": "폭죽", "weight": 0.1, "color": "c23b2a", "group": "o", "use": "던지기", "price": 12, "rep": 0, "note": "불을 붙여 던지면 요란하게 터져요. 멀리 있는 좀비까지 불러요"},
	"noisemaker": {"name": "깡통 소음기", "weight": 0.8, "color": "8f8a5a", "group": "o", "use": "던지기", "note": "깡통과 태엽으로 만든 것. 1분 넘게 덜그럭거려요"},
	"glassbottle": {"name": "빈 유리병", "weight": 0.3, "color": "5f8a6a", "group": "o", "use": "던지기", "note": "던져서 깨뜨리면 소리 난 쪽을 돌아봐요"},
	"airhorn": {"name": "에어혼", "weight": 0.3, "color": "e0b040", "group": "o", "use": "울리기", "price": 22, "rep": 0, "note": "그 자리에서 귀가 찢어지게 울려요. 몰려오게 만들 때만 쓰세요"},
	"hook": {"name": "갈고리 의수", "weight": 0.7, "color": "9098a0", "group": "o", "use": "달기", "note": "잃은 손 자리에 묶어요. 두 손으로 드는 무기를 다시 받칠 수 있어요"},
	"peg": {"name": "나무 의족", "weight": 1.0, "color": "a07848", "group": "o", "use": "달기", "note": "잃은 발 자리에 묶어요. 절뚝거리지만 뛸 수는 있어요"},
}

## 뒤지는 곳마다 더 나오는 것들: [물건, 나올 비율, 가장 많이 몇 개]. far = 멀고 위험한 곳에서만 나오는 것들
const LOOT := {
	"medicine": [["soap", 0.12, 1], ["disinfect", 0.32, 2], ["painkiller", 0.32, 2], ["antibiotic", 0.12, 1], ["booster", 0.07, 1], ["shield", 0.05, 1], ["thermometer", 0.08, 1], ["saw", 0.03, 1]],
	"kitchen": [["lighter", 0.07, 1], ["extinguisher", 0.03, 1], ["painkiller", 0.03, 1], ["glassbottle", 0.14, 2], ["can", 0.14, 2], ["ramen", 0.14, 2], ["water", 0.16, 2], ["bottle", 0.15, 2], ["butane", 0.06, 2], ["burner", 0.025, 1], ["soju", 0.08, 1]],
	"snack": [["glassbottle", 0.1, 2], ["juice", 0.32, 3], ["water", 0.3, 3], ["soju", 0.08, 2]],
	"food": [["glassbottle", 0.08, 1], ["water", 0.2, 2], ["juice", 0.12, 2], ["kimchi", 0.07, 1], ["rotten", 0.24, 2]],
	"desk": [["journal", 0.06, 1], ["tape_a", 0.012, 1], ["tape_c", 0.012, 1], ["lighter", 0.06, 1], ["painkiller", 0.05, 1], ["pick", 0.05, 2]],
	"parts": [["tire", 0.09, 1], ["carbattery", 0.08, 1], ["pick", 0.12, 3], ["w:crowbar", 0.09, 1]],
	"planks": [["w:crowbar", 0.05, 1]],
	"fire": [["w:crowbar", 0.15, 1], ["extinguisher", 0.35, 1], ["filter", 0.2, 2]],
	"guns": [["pick", 0.08, 3]],
	"clothes": [["alarmclock", 0.08, 1], ["harmonica", 0.02, 1], ["guitar", 0.02, 1], ["boombox", 0.02, 1]],
	"books": [["journal", 0.1, 1], ["tape_a", 0.025, 1], ["tape_b", 0.025, 1], ["tape_c", 0.025, 1], ["tape_d", 0.025, 1], ["lp_a", 0.018, 1], ["lp_b", 0.018, 1], ["lp_c", 0.018, 1], ["lp_d", 0.018, 1]],
	"drinks": [["soju", 0.3, 2], ["glassbottle", 0.3, 3]],
	"locker": [["lighter", 0.05, 1], ["filter", 0.02, 1], ["radio", 0.03, 1], ["battery", 0.05, 2], ["water", 0.09, 1], ["juice", 0.07, 1], ["soap", 0.05, 1], ["disinfect", 0.06, 1], ["painkiller", 0.06, 1]],
	"goods": [["candle", 0.05, 2], ["boombox", 0.015, 1], ["tape_b", 0.012, 1], ["tape_d", 0.012, 1], ["lighter", 0.08, 2], ["extinguisher", 0.02, 1], ["radio", 0.03, 1], ["battery", 0.08, 2], ["can", 0.13, 2], ["ramen", 0.14, 3], ["water", 0.13, 2], ["butane", 0.07, 2], ["burner", 0.03, 1], ["rod", 0.025, 1], ["soap", 0.07, 2], ["disinfect", 0.05, 1], ["painkiller", 0.06, 1], ["firecracker", 0.09, 3], ["alarmclock", 0.05, 1], ["airhorn", 0.03, 1]],
	"arms": [["filter", 0.15, 2], ["booster", 0.05, 1], ["shield", 0.05, 1], ["antibiotic", 0.05, 1]],
}
const LOOT_FAR := {
	"medicine": [["cure", 0.02, 1], ["antibiotic", 0.08, 1], ["booster", 0.05, 1]],
	"arms": [["cure", 0.012, 1]],
}


## 가구나 상자를 뒤졌을 때 여기 있는 것들을 더해요.
## rng는 읽기만 해요: 난수를 더 뽑으면 그 뒤에 놓이는 가구가 달라져서 옛 저장과 안 맞아요.
static func add_loot(items: Dictionary, rng: RandomNumberGenerator, kind: String, far: float) -> Dictionary:
	if not LOOT.has(kind):
		return items
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, kind, "items"])
	_put(items, own, LOOT[kind])
	if far > 0.45:
		_put(items, own, LOOT_FAR.get(kind, []))
	return items


static func _put(items: Dictionary, own: RandomNumberGenerator, table: Array) -> void:
	for e: Array in table:
		if own.randf() < e[1]:
			items[e[0]] = 1 if Gear.is_single(e[0]) else items.get(e[0], 0) + own.randi_range(1, e[2])


const SHELF_MORE := {"w:crowbar": [60, 5]}   # 표 밖의 것 중 같이 파는 것: [값, 평판]


## 거점에서 내 물건을 넘길 때 받는 값 (파는 값의 4할. 안 파는 것은 아주 싸요)
static func worth(id: String) -> int:
	return maxi(1, roundi(LIST[id].get("price", 4) * 0.4))


## 거점에서 그날 파는 것들 (아침마다 달라요)
static func shelf(seed_of: int, count: int) -> Array:
	var pick := RandomNumberGenerator.new()
	pick.seed = seed_of
	var ids: Array = LIST.keys().filter(func(id: String) -> bool: return LIST[id].has("price")) + SHELF_MORE.keys()
	var out: Array = []
	while out.size() < count and not ids.is_empty():
		var id: String = ids.pop_at(pick.randi_range(0, ids.size() - 1))
		var cost: Array = SHELF_MORE[id] if SHELF_MORE.has(id) else [LIST[id]["price"], LIST[id].get("rep", 0)]
		out.append({"item": id, "count": 1, "price": cost[0], "rep": cost[1]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["price"] < b["price"])
	return out


## 소지품 창의 쓰기 단추. 보여 줄 말을 돌려줘요
static func use(p: Player, id: String) -> String:
	if p.stuff.get(id, 0) <= 0:
		return "%s 없어요" % ko(LIST[id]["name"], "이가")
	if LIST[id].has("eat"):
		return p.home.eat(id) if p.home != null else ""
	match LIST[id]["use"]:
		"켜기" when id == "radio":
			p.radio.main.open_ask(Radio.RadioAsk.new(p.radio))
			if not p.radio.on:
				return p.radio.flip()
			return ""
		"켜기":
			p.home.main.open_ask(p.home.cook_ask(Vector2i(-1, -1)))
			return ""
		"낚시":
			return p.home.fish()
		"던지기":
			p.throwing = "" if p.throwing == id else id
			return "던질 곳을 왼쪽 클릭하세요. X를 누르면 도로 넣어요" if p.throwing != "" else "도로 넣었어요"
		"틀기":
			if p.stuff.get("boombox", 0) <= 0 and (p.vehicle == null or not p.vehicle.stats()["cover"]):
				return "카세트나 차가 있어야 들어요"
			p.music.main.open_ask(Music.TapeAsk.new(p.music))
			return ""
		"연주":
			return p.music.strum(id)
		"피우기":
			return p.vit.meditate()
		"뿌리기":
			var n := p.fire.spray(p.position, p._aim_dir())
			if randf() < 0.22:
				p.add_item(id, -1)
				return "푸시식, 소화기가 비었어요"
			return "불을 껐어요" if n > 0 else "흰 가루가 뿌옇게 날려요"
		"울리기":
			return p.lures.honk() if p.lures != null else ""
	return p.vit.use(id)


## 낱말 뒤에 받침에 맞는 토씨를 붙여요: ko("붕대", "을를") → "붕대를". pair는 [받침 있을 때][없을 때] 두 글자
static func ko(word: String, pair: String) -> String:
	var c := word.unicode_at(word.length() - 1) - 0xAC00
	var closed := c >= 0 and c < 11172 and c % 28 != 0
	return word + pair[0 if closed else 1]
