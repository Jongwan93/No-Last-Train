class_name Items
extends RefCounted
## 자잘한 물건들의 표. 음식, 약, 연장처럼 "몇 개" 가지고 다니는 것은 모두 여기에 있어요.
## 판자, 고철처럼 예전부터 있던 것과 무기, 옷은 player.gd와 gear.gd에 따로 있고, 나머지는 player.stuff에 담겨요.
##   group = 소지품 창의 묶음 (bag_panel.gd의 GROUPS. k = 만드는 데 쓰는 것), use = 쓰기 단추의 글 (없으면 재료),
##   price = 거점에서 파는 값 (없으면 안 팔아요), rep = 그 값에 필요한 평판

const SILVER := 60               # 은덩이 하나의 값
const LIST := {
	# 약
	"disinfect": {"name": "소독약", "weight": 0.2, "color": "b8d4c8", "group": "t", "use": "소독", "price": 18, "rep": 0, "note": "더러워진 상처를 씻는다. 곪기 전에 쓰는 게 좋다"},
	"antibiotic": {"name": "항생제", "weight": 0.05, "color": "e8c860", "group": "t", "use": "먹기", "price": 55, "rep": 15, "note": "곪은 상처를 가라앉힌다. 하루의 4분의 1쯤 든다"},
	"painkiller": {"name": "진통제", "weight": 0.05, "color": "d86a5a", "group": "t", "use": "먹기", "price": 14, "rep": 0, "note": "한동안 아픈 줄 모르고 움직인다"},
	"booster": {"name": "면역제", "weight": 0.05, "color": "7ab0d8", "group": "t", "use": "먹기", "price": 90, "rep": 25, "note": "몸이 병과 싸우는 힘을 북돋운다"},
	"shield": {"name": "예방약", "weight": 0.05, "color": "9a86c8", "group": "t", "use": "먹기", "price": 120, "rep": 35, "note": "물리기 전에 먹어 두면 옮을 위험이 크게 줄어든다. 반나절쯤 든다"},
	"cure": {"name": "시제품 치료제", "weight": 0.1, "color": "f0f0ff", "group": "t", "use": "맞기", "note": "임상 시험 딱지가 붙은 주사기. 정말 듣는지는 아무도 모른다"},
	"thermometer": {"name": "체온계", "weight": 0.05, "color": "e0e4e8", "group": "t", "use": "재기", "price": 12, "rep": 0, "note": "열이 있는지 잰다"},
	"saw": {"name": "뼈톱", "weight": 0.6, "color": "a8b0b8", "group": "o", "price": 40, "rep": 10, "note": "병원에서 쓰던 톱. 이걸 쓸 일이 없기를"},
	"pick": {"name": "철사 따개", "weight": 0.02, "color": "aab4bc", "group": "o", "price": 9, "rep": 0, "note": "자물쇠를 조용히 열 때 쓴다. 서툴면 부러진다"},
	# 물과 음식 (homestead.gd). eat = [배고픔, 목마름, 기분]이 가시는 정도, keep = 이만큼(초) 지나면 상해요, risk = 탈이 날 확률, left = 먹고 남는 것
	"water": {"name": "생수", "weight": 0.5, "color": "8fc4e8", "group": "d", "use": "마시기", "eat": [0, 40, 0], "left": "bottle", "price": 7, "rep": 0, "say": "물을 마셨다", "note": "마셔도 되는 물"},
	"rawwater": {"name": "받은 물", "weight": 0.5, "color": "9ab0a8", "group": "d", "use": "마시기", "eat": [0, 38, -1], "risk": 0.32, "left": "bottle", "say": "물을 마셨다. 흙내가 난다", "note": "빗물이나 강물. 끓여 마시는 게 좋다"},
	"bottle": {"name": "빈 병", "weight": 0.05, "color": "c8dce4", "group": "d", "note": "물을 담을 수 있다"},
	"juice": {"name": "캔 음료", "weight": 0.35, "color": "e08a3a", "group": "d", "use": "마시기", "eat": [6, 26, 3], "price": 6, "rep": 0, "say": "단맛이 돈다", "note": "미지근하지만 달다"},
	"can": {"name": "통조림", "weight": 0.4, "color": "b8a060", "group": "d", "use": "먹기", "eat": [26, 0, 1], "price": 9, "rep": 0, "note": "언제 먹어도 괜찮다"},
	"ramen": {"name": "라면", "weight": 0.12, "color": "d85a3a", "group": "d", "use": "먹기", "eat": [16, -8, 1], "price": 6, "rep": 0, "say": "생라면을 부숴 먹었다. 목이 마르다", "note": "끓이면 훨씬 든든하다"},
	"hotramen": {"name": "끓인 라면", "weight": 0.6, "color": "e0482a", "group": "d", "use": "먹기", "eat": [40, 14, 12], "keep": 3600.0, "say": "뜨끈한 국물이 온몸에 퍼진다", "note": "식기 전에 먹는 게 좋다"},
	"meat": {"name": "생고기", "weight": 0.5, "color": "c2453a", "group": "d", "use": "먹기", "eat": [18, 0, -6], "risk": 0.5, "keep": 9000.0, "price": 10, "rep": 0, "note": "익혀 먹어야 한다. 하루 남짓이면 상한다"},
	"fish": {"name": "생선", "weight": 0.4, "color": "8a9ab0", "group": "d", "use": "먹기", "eat": [14, 2, -4], "risk": 0.35, "keep": 7000.0, "price": 9, "rep": 0, "note": "금세 상한다"},
	"egg": {"name": "달걀", "weight": 0.06, "color": "f0dcc0", "group": "d", "use": "먹기", "eat": [9, 0, -1], "risk": 0.08, "keep": 50000.0, "price": 5, "rep": 0, "note": "일주일은 간다"},
	"milk": {"name": "우유", "weight": 0.4, "color": "f4f4ee", "group": "d", "use": "마시기", "eat": [16, 24, 2], "keep": 9500.0, "price": 9, "rep": 0, "say": "우유를 마셨다", "note": "하루가 지나면 시큼해진다"},
	"veg": {"name": "채소", "weight": 0.3, "color": "6aa84a", "group": "d", "use": "먹기", "eat": [14, 6, 1], "keep": 28000.0, "price": 6, "rep": 0, "note": "국을 끓이거나 김치를 담근다"},
	"fruit": {"name": "과일", "weight": 0.3, "color": "d86a7a", "group": "d", "use": "먹기", "eat": [13, 12, 5], "keep": 26000.0, "price": 8, "rep": 0, "note": "달고 물이 많다"},
	"roast": {"name": "구운 고기", "weight": 0.4, "color": "8a5230", "group": "d", "use": "먹기", "eat": [36, 0, 9], "keep": 14000.0, "say": "육즙이 흐른다. 이게 얼마 만이냐", "note": "이틀쯤은 간다"},
	"roastfish": {"name": "구운 생선", "weight": 0.35, "color": "a08050", "group": "d", "use": "먹기", "eat": [30, 0, 7], "keep": 12000.0, "note": "하루 남짓 간다"},
	"soup": {"name": "뜨끈한 국", "weight": 0.6, "color": "b86a3a", "group": "d", "use": "먹기", "eat": [38, 24, 14], "keep": 12000.0, "say": "속이 확 풀린다", "note": "배도 부르고 목도 축인다"},
	"omelet": {"name": "달걀부침", "weight": 0.15, "color": "f0c040", "group": "d", "use": "먹기", "eat": [24, 0, 7], "keep": 9000.0, "note": "고소하다"},
	"stirfry": {"name": "통조림 볶음", "weight": 0.4, "color": "c07a40", "group": "d", "use": "먹기", "eat": [30, 2, 8], "keep": 12000.0, "note": "통조림도 볶으면 요리다"},
	"smoked": {"name": "훈제 고기", "weight": 0.35, "color": "6a3a24", "group": "d", "use": "먹기", "eat": [32, -4, 6], "keep": 90000.0, "note": "열흘 넘게 간다"},
	"jerky": {"name": "육포", "weight": 0.15, "color": "5a2c20", "group": "d", "use": "먹기", "eat": [26, -6, 3], "price": 14, "rep": 10, "note": "가볍고 안 상한다"},
	"driedfish": {"name": "말린 생선", "weight": 0.15, "color": "9a8a70", "group": "d", "use": "먹기", "eat": [22, -6, 1], "note": "가볍고 안 상한다"},
	"driedfruit": {"name": "말린 과일", "weight": 0.1, "color": "9a4a30", "group": "d", "use": "먹기", "eat": [15, -2, 5], "note": "달고 안 상한다"},
	"kimchi": {"name": "김치", "weight": 0.3, "color": "c8341e", "group": "d", "use": "먹기", "eat": [16, 2, 8], "keep": 160000.0, "price": 10, "rep": 5, "say": "아삭하고 매콤하다. 집 생각이 난다", "note": "오래 두고 먹는다"},
	# 밭에서 나는 것들 (farm.gd)
	"potato": {"name": "감자", "weight": 0.25, "color": "b8905a", "group": "d", "use": "먹기", "eat": [8, 0, -3], "risk": 0.15, "keep": 130000.0, "price": 5, "rep": 0, "note": "보름 넘게 간다. 구워 먹는 게 낫다"},
	"corn": {"name": "옥수수", "weight": 0.25, "color": "e8c040", "group": "d", "use": "먹기", "eat": [10, 2, 1], "keep": 45000.0, "price": 6, "rep": 0, "note": "삶으면 더 달다"},
	"pumpkin": {"name": "호박", "weight": 1.4, "color": "d87a28", "group": "d", "use": "먹기", "eat": [12, 4, -2], "keep": 200000.0, "price": 11, "rep": 0, "note": "겨우내 두고 먹는다. 죽을 쑤면 둘이 먹는다"},
	"bakedpotato": {"name": "구운 감자", "weight": 0.25, "color": "8a6238", "group": "d", "use": "먹기", "eat": [28, -2, 7], "keep": 14000.0, "say": "껍질째 먹었다. 속이 포슬포슬하다", "note": "이틀쯤은 간다"},
	"boiledcorn": {"name": "삶은 옥수수", "weight": 0.25, "color": "f0cc50", "group": "d", "use": "먹기", "eat": [26, 2, 8], "keep": 14000.0, "say": "알알이 달다", "note": "이틀쯤은 간다"},
	"porridge": {"name": "호박죽", "weight": 0.6, "color": "e89838", "group": "d", "use": "먹기", "eat": [36, 18, 12], "keep": 14000.0, "say": "달고 걸쭉하다. 몸이 녹는다", "note": "이틀쯤은 간다"},
	"wateringcan": {"name": "물뿌리개", "weight": 0.8, "color": "5a8a6a", "group": "o", "price": 16, "rep": 0, "note": "빗물통이나 물가 가까이의 밭이면 병 없이 둘레까지 적신다"},
	"compost": {"name": "퇴비", "weight": 0.8, "color": "4a3826", "group": "k", "price": 6, "rep": 0, "note": "밭에 섞으면 빨리, 많이 자란다"},
	"fertilizer": {"name": "비료", "weight": 0.8, "color": "d8dcd0", "group": "k", "price": 14, "rep": 0, "note": "밭에 섞으면 빨리, 많이 자란다"},
	"wallpaper": {"name": "도배지", "weight": 0.5, "color": "d8c8a8", "group": "k", "price": 10, "rep": 0, "note": "풀 먹인 종이 두루마리. 방 하나에 몇 개씩 든다"},
	"tile": {"name": "타일", "weight": 0.4, "color": "dfe6e4", "group": "k", "price": 4, "rep": 0, "note": "가마에 구운 네모난 타일. 바닥에 붙인다"},
	"vinyl": {"name": "비닐", "weight": 0.6, "color": "c8dce0", "group": "k", "price": 12, "rep": 0, "note": "두껍고 투명하다. 밭에 씌우면 겨울에도 자란다"},
	"seed_radish": {"name": "무 씨앗", "weight": 0.02, "color": "e8e4dc", "group": "k", "price": 4, "rep": 0, "note": "봄부터 가을까지에 심는다"},
	"seed_spinach": {"name": "시금치 씨앗", "weight": 0.02, "color": "3f7a3a", "group": "k", "price": 5, "rep": 0, "note": "가을과 봄, 추운 겨울에 심는다"},
	"seed_carrot": {"name": "당근 씨앗", "weight": 0.02, "color": "e07a2c", "group": "k", "price": 5, "rep": 0, "note": "여름과 가을에 심는다"},
	"seed_cabbage": {"name": "배추 씨앗", "weight": 0.02, "color": "9ac068", "group": "k", "price": 6, "rep": 0, "note": "봄과 가을에 심는다"},
	"seed_potato": {"name": "감자 씨앗", "weight": 0.02, "color": "b8905a", "group": "k", "price": 6, "rep": 0, "note": "봄과 가을에 심는다"},
	"seed_tomato": {"name": "토마토 씨앗", "weight": 0.02, "color": "d0402c", "group": "k", "price": 8, "rep": 0, "note": "여름에 심는다"},
	"seed_corn": {"name": "옥수수 씨앗", "weight": 0.02, "color": "e8c040", "group": "k", "price": 7, "rep": 0, "note": "여름에 심는다"},
	"seed_strawberry": {"name": "딸기 씨앗", "weight": 0.02, "color": "d83048", "group": "k", "price": 10, "rep": 0, "note": "봄과 여름에 심는다"},
	"seed_pumpkin": {"name": "호박 씨앗", "weight": 0.02, "color": "d87a28", "group": "k", "price": 8, "rep": 0, "note": "여름과 가을에 심는다"},
	"seed_wheat": {"name": "밀 씨앗", "weight": 0.02, "color": "d8b45a", "group": "k", "price": 6, "rep": 0, "note": "봄과 가을에 심는다"},
	# 작은 마을에서 만드는 것들 (crafts.gd)
	"grain": {"name": "곡식 자루", "weight": 0.8, "color": "d8b45a", "group": "d", "note": "빻으면 가루가 된다. 물레방아가 있는 마을이 있다던데"},
	"flour": {"name": "밀가루", "weight": 0.6, "color": "f0ead8", "group": "d", "note": "물과 화덕이 있으면 빵이 된다"},
	"bread": {"name": "빵", "weight": 0.3, "color": "c88a48", "group": "d", "use": "먹기", "eat": [34, -4, 10], "keep": 40000.0, "price": 14, "rep": 5, "say": "겉은 바삭하고 속은 부드럽다", "note": "닷새쯤은 간다"},
	"honey": {"name": "꿀", "weight": 0.3, "color": "e0a020", "group": "d", "use": "먹기", "eat": [16, 2, 14], "price": 18, "rep": 5, "say": "혀끝이 녹는다", "note": "영영 안 상한다"},
	"cheese": {"name": "치즈", "weight": 0.4, "color": "f0c850", "group": "d", "use": "먹기", "eat": [28, -2, 8], "keep": 130000.0, "price": 16, "rep": 5, "say": "짭짤하고 고소하다", "note": "보름은 간다"},
	"cider": {"name": "사과즙", "weight": 0.5, "color": "d89a3a", "group": "d", "use": "마시기", "eat": [8, 36, 9], "keep": 60000.0, "left": "bottle", "price": 12, "rep": 0, "say": "새콤하고 시원하다", "note": "갓 짠 것"},
	"venom": {"name": "독약", "weight": 0.3, "color": "5f7a3a", "group": "o", "use": "바르기", "note": "버섯이나 약초를 졸인 끈적한 물. 도검, 창, 도끼의 날이나 화살촉에 바른다"},
	"rosewater": {"name": "장미수", "weight": 0.3, "color": "f0a8b8", "group": "o", "use": "바르기", "price": 20, "rep": 5, "note": "땀내와 피 냄새를 덮는다"},
	"lime": {"name": "석회 자루", "weight": 1.2, "color": "ecece4", "group": "o", "use": "뿌리기", "price": 15, "rep": 0, "note": "둘레에 누운 시체에 뿌리면 썩은 내가 사라진다"},
	"silver": {"name": "은덩이", "weight": 0.4, "color": "c8d0d8", "group": "o", "use": "팔기", "note": "상인 곁에서 판다"},
	"fruitwine": {"name": "과일주", "weight": 0.5, "color": "8a2a4a", "group": "d", "use": "마시기", "eat": [2, 8, 14], "drunk": 26.0, "left": "bottle", "price": 26, "rep": 10, "say": "달큰하게 취기가 오른다", "note": "마음은 풀리지만 손이 흔들린다"},
	"soju": {"name": "소주", "weight": 0.4, "color": "7ab88a", "group": "d", "use": "마시기", "eat": [0, 4, 12], "drunk": 34.0, "left": "glassbottle", "price": 12, "rep": 0, "say": "캬, 목이 뜨겁다", "note": "마음은 풀리지만 손이 흔들린다. 상처를 씻는 데도 쓴다"},
	"rotten": {"name": "상한 음식", "weight": 0.4, "color": "5a6a3a", "group": "d", "note": "못 먹는다. 돼지 먹이나 낚시 미끼로는 쓴다"},
	"burner": {"name": "휴대용 버너", "weight": 1.6, "color": "3a5a8a", "group": "o", "use": "켜기", "price": 35, "rep": 0, "note": "부탄가스를 꽂으면 어디서든 요리한다"},
	"butane": {"name": "부탄가스", "weight": 0.3, "color": "d8c840", "group": "o", "price": 10, "rep": 0, "note": "버너에 꽂는다. 한 통으로 네 번쯤 요리한다"},
	"rod": {"name": "낚싯대", "weight": 0.6, "color": "8a7a5a", "group": "o", "use": "낚시", "price": 25, "rep": 0, "note": "물가에서 쓴다. 상한 음식을 미끼로 쓰면 잘 문다"},
	"soap": {"name": "비누", "weight": 0.1, "color": "f0d8e0", "group": "o", "price": 6, "rep": 0, "note": "물가에서 씻을 때 쓴다"},
	# 마음 (music.gd, company.gd)
	"boombox": {"name": "카세트", "weight": 1.8, "color": "4a4e58", "group": "o", "use": "틀기", "price": 40, "rep": 0, "note": "건전지로 돌아간다. 틀어 둔 채 두고 가면 좀비가 모인다"},
	"tape_a": {"name": "테이프 '막차'", "weight": 0.05, "color": "c8a050", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 듣는다"},
	"tape_b": {"name": "테이프 '빗소리 블루스'", "weight": 0.05, "color": "5a7aa0", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 듣는다"},
	"tape_c": {"name": "테이프 '여름밤'", "weight": 0.05, "color": "7aa86a", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 듣는다"},
	"tape_d": {"name": "테이프 '골목길'", "weight": 0.05, "color": "a86a7a", "group": "o", "use": "틀기", "price": 12, "rep": 0, "note": "카세트나 차에서 듣는다"},
	"lp_a": {"name": "LP '막차'", "weight": 0.2, "color": "c8a050", "group": "o", "price": 20, "rep": 5, "note": "전축에 건다"},
	"lp_b": {"name": "LP '빗소리 블루스'", "weight": 0.2, "color": "5a7aa0", "group": "o", "price": 20, "rep": 5, "note": "전축에 건다"},
	"lp_c": {"name": "LP '여름밤'", "weight": 0.2, "color": "7aa86a", "group": "o", "price": 20, "rep": 5, "note": "전축에 건다"},
	"lp_d": {"name": "LP '골목길'", "weight": 0.2, "color": "a86a7a", "group": "o", "price": 20, "rep": 5, "note": "전축에 건다"},
	"guitar": {"name": "통기타", "weight": 2.0, "color": "b07a3a", "group": "o", "use": "연주", "price": 45, "rep": 0, "note": "줄이 하나 끊어졌지만 켤 만하다"},
	"harmonica": {"name": "하모니카", "weight": 0.1, "color": "b8c0c8", "group": "o", "use": "연주", "price": 15, "rep": 0, "note": "기타보다 조용하다"},
	"candle": {"name": "향초", "weight": 0.2, "color": "e8d8b0", "group": "o", "use": "피우기", "price": 9, "rep": 0, "note": "켜 놓고 숨을 고르면 마음이 가라앉는다"},
	"journal": {"name": "빈 공책", "weight": 0.2, "color": "8a6a4a", "group": "o", "price": 8, "rep": 0, "note": "거점의 침상 맡에서 배운 것을 적어 둘 수 있다"},
	# 차 부속 (garage.gd)
	"tire": {"name": "타이어", "weight": 7.0, "color": "26282c", "group": "o", "price": 45, "rep": 0, "note": "차 옆에서 살펴볼 때 갈아 끼운다"},
	"genny": {"name": "휴대용 발전기", "weight": 24.0, "color": "c4281e", "group": "o", "note": "두 팔로 안아야 옮긴다. 기름을 부어 돌리면 둘레의 집에 전기가 들어온다"},
	"carbattery": {"name": "자동차 배터리", "weight": 5.0, "color": "3a5a8a", "group": "o", "price": 60, "rep": 5, "note": "차 옆에서 살펴볼 때 갈아 넣는다"},
	# 불과 공기 (fire.gd, world.gd의 foul)
	"lighter": {"name": "라이터", "weight": 0.05, "color": "d8503a", "group": "o", "price": 6, "rep": 0, "note": "불을 붙인다"},
	"molotov": {"name": "화염병", "weight": 0.5, "color": "d87a2a", "group": "o", "use": "던지기", "price": 30, "rep": 20, "note": "깨진 자리에서 불이 번진다. 집 안에서는 절대로"},
	"extinguisher": {"name": "소화기", "weight": 4.0, "color": "c83028", "group": "o", "use": "뿌리기", "price": 35, "rep": 0, "note": "앞쪽의 불을 끈다. 너덧 번 쓰면 빈다"},
	"filter": {"name": "정화통", "weight": 0.2, "color": "5a6a50", "group": "o", "use": "끼우기", "price": 28, "rep": 10, "note": "방독면에 끼운다. 십여 분은 버틴다"},
	# 라디오 (radio.gd)
	"radio": {"name": "휴대용 라디오", "weight": 0.5, "color": "6a5a48", "group": "o", "use": "켜기", "price": 30, "rep": 0, "note": "건전지로 돌아간다. 아직 방송하는 데가 있을지도 모른다. 작은 손잡이를 돌리면 남의 무전도 잡힌다"},
	"battery": {"name": "건전지", "weight": 0.1, "color": "c89a3a", "group": "o", "price": 9, "rep": 0, "note": "라디오에 넣는다"},
	# 소리 (lures.gd)
	"alarmclock": {"name": "자명종", "weight": 0.3, "color": "d8473c", "group": "o", "use": "던지기", "price": 16, "rep": 0, "note": "태엽을 감아 던지면 몇 초 뒤에 한참 울린다"},
	"firecracker": {"name": "폭죽", "weight": 0.1, "color": "c23b2a", "group": "o", "use": "던지기", "price": 12, "rep": 0, "note": "불을 붙여 던지면 요란하게 터진다. 멀리 있는 좀비까지 부른다"},
	"noisemaker": {"name": "깡통 소음기", "weight": 0.8, "color": "8f8a5a", "group": "o", "use": "던지기", "note": "깡통과 태엽으로 만든 것. 1분 넘게 덜그럭거린다"},
	"glassbottle": {"name": "빈 유리병", "weight": 0.3, "color": "5f8a6a", "group": "o", "use": "던지기", "note": "던져서 깨뜨리면 소리 난 쪽을 돌아본다"},
	"airhorn": {"name": "에어혼", "weight": 0.3, "color": "e0b040", "group": "o", "use": "울리기", "price": 22, "rep": 0, "note": "그 자리에서 귀가 찢어지게 울린다. 몰려오게 만들 때만 쓰자"},
	"hook": {"name": "갈고리 의수", "weight": 0.7, "color": "9098a0", "group": "o", "use": "달기", "note": "잃은 손 자리에 묶는다. 두 손으로 드는 무기를 다시 받칠 수 있다"},
	# 만들고 고치는 데 쓰는 것 (bench.gd, plating.gd)
	"nails": {"name": "못", "weight": 0.01, "color": "a8b0b6", "group": "k", "price": 1, "rep": 0, "note": "몽둥이에 박거나 철판을 댈 때 쓴다"},
	"spike": {"name": "대못", "weight": 0.12, "color": "8f979d", "group": "k", "price": 4, "rep": 0, "note": "한 뼘이 넘는다. 차 범퍼에 박기 좋다"},
	"wire": {"name": "철사", "weight": 0.2, "color": "b0a090", "group": "k", "price": 8, "rep": 0, "note": "버려진 차의 배선을 뜯어도 나온다"},
	"barbwire": {"name": "철조망", "weight": 0.7, "color": "8a7a68", "group": "k", "price": 18, "rep": 5, "note": "장갑 없이 만지면 손을 긁힌다"},
	"ducttape": {"name": "덕트 테이프", "weight": 0.15, "color": "9aa0a6", "group": "k", "price": 14, "rep": 0, "note": "무엇이든 묶는다. 빨리 되지만 오래는 못 간다"},
	"glue": {"name": "강력 본드", "weight": 0.1, "color": "d8b83a", "group": "k", "price": 18, "rep": 0, "note": "마르는 데 시간이 걸리지만 테이프보다 단단하다"},
	"clay": {"name": "진흙", "weight": 0.8, "color": "8a6248", "group": "k", "price": 1, "rep": 0, "note": "물가에서 삽으로 판다. 가마에 구우면 벽돌이 된다"},
	"sand": {"name": "모래", "weight": 0.8, "color": "d8c08c", "group": "k", "price": 1, "rep": 0, "note": "시멘트와 섞으면 회반죽이 된다"},
	"brick": {"name": "벽돌", "weight": 0.6, "color": "a4584a", "group": "k", "price": 4, "rep": 0, "note": "불에 안 타는 벽을 쌓는다"},
	"rooftile": {"name": "기와", "weight": 0.5, "color": "565c62", "group": "k", "price": 4, "rep": 0, "note": "널 위에 겹쳐 얹어 지붕을 인다"},
	"cement": {"name": "시멘트 포대", "weight": 2.0, "color": "c9c2b2", "group": "k", "price": 16, "rep": 0, "note": "공사판에 쌓여 있다. 모래와 물을 섞어 갠다"},
	"mortar": {"name": "회반죽", "weight": 1.0, "color": "a8a7a0", "group": "k", "price": 7, "rep": 0, "note": "벽돌 사이에 바르고, 거푸집에 부으면 콘크리트가 된다"},
	"rebar": {"name": "철근", "weight": 1.2, "color": "7a6458", "group": "k", "price": 9, "rep": 0, "note": "콘크리트 속에 세우는 쇠막대"},
	"trowel": {"name": "흙손", "weight": 0.3, "color": "aeb6bb", "group": "k", "price": 14, "rep": 0, "note": "벽돌을 쌓고 벽을 바를 때 쓴다"},
	"log": {"name": "통나무", "weight": 3.0, "color": "8a6238", "group": "k", "price": 6, "rep": 0, "note": "도끼로 패면 판자가 되고, 모닥불에 얹으면 오래 탄다. 여럿은 밧줄로 묶어 멘다"},
	"rope": {"name": "밧줄", "weight": 0.5, "color": "b89a62", "group": "k", "price": 12, "rep": 0, "note": "창끝을 묶거나 통나무를 묶어 멘다"},
	"chain": {"name": "쇠사슬", "weight": 0.9, "color": "8c949a", "group": "k", "price": 20, "rep": 0, "note": "몽둥이나 도끼 자루에 감는다"},
	"sawblade": {"name": "둥근 톱날", "weight": 0.6, "color": "c2c9ce", "group": "k", "price": 34, "rep": 10, "note": "목공소에서 쓰던 것. 방망이에 박으면 무섭다"},
	"labcard": {"name": "검은 출입증", "weight": 0.02, "color": "2c3036", "group": "o", "note": "마그네틱 띠가 달린 카드다. 이름 대신 해 뜨는 그림이 찍혀 있다"},
	"dawn": {"name": "새벽 0호", "weight": 0.3, "color": "f0c85a", "group": "o", "note": "서리 낀 통 속에서 금빛 약이 천천히 돈다. 뚜껑에 '균주 전체에 유효'라고 새겨져 있다"},
	"tissue": {"name": "조직 표본", "weight": 0.05, "color": "9a4a5a", "group": "o", "note": "유리관에 담은 살점. 아직도 조금씩 움직인다"},
	"labdisk": {"name": "소장의 기록 장치", "weight": 0.1, "color": "3a4650", "group": "o", "note": "해 뜨는 그림이 찍힌 저장 장치. 읽을 줄 아는 사람이 있다면"},
	"smokecan": {"name": "기피제 통", "weight": 2.4, "color": "77807c", "group": "o", "note": "노란 띠를 두른 양철통. 쓴쑥과 재 냄새가 난다. 담 밑에 여러 개를 둘러 묻어야 듣는다"},
	# 잡동사니 (trinkets.gd). junk = 쓸모없지만 누가 살던 데면 있는 것
	"deck": {"name": "트럼프 한 벌", "weight": 0.1, "color": "c8453a", "group": "o", "junk": true, "use": "놀기", "price": 6, "rep": 0, "note": "혼자서도 할 수 있는 놀이가 있다"},
	"magazine": {"name": "낡은 잡지", "weight": 0.2, "color": "b87a5a", "group": "o", "junk": true, "use": "읽기", "price": 4, "rep": 0, "note": "지난해 여름호. 읽고 나면 종이로 쓴다"},
	"photo": {"name": "남의 가족사진", "weight": 0.01, "color": "d8c8a0", "group": "o", "junk": true, "use": "보기", "note": "모르는 얼굴들이 웃고 있다"},
	"flyer": {"name": "전단지", "weight": 0.01, "color": "d8d0a8", "group": "o", "junk": true, "use": "읽기", "note": "구겨진 종이 한 장"},
	"wallet": {"name": "남의 지갑", "weight": 0.1, "color": "6a4630", "group": "o", "junk": true, "use": "열기", "note": "불룩하지만 영수증일지도 모른다"},
	"teddy": {"name": "곰 인형", "weight": 0.25, "color": "a87a4a", "group": "o", "junk": true, "use": "안기", "price": 7, "rep": 0, "note": "누가 오래 안고 잔 티가 난다"},
	"paper": {"name": "종이 뭉치", "weight": 0.03, "color": "e0d8c4", "group": "o", "junk": true, "note": "엮으면 공책이 된다"},
	"comb": {"name": "빗", "weight": 0.03, "color": "3a3438", "group": "o", "junk": true, "note": "이가 두 개 빠졌다"},
	"thimble": {"name": "골무", "weight": 0.01, "color": "b8bcc0", "group": "o", "junk": true, "note": "손가락 하나는 지켜 준다"},
	"pencil": {"name": "몽당연필", "weight": 0.01, "color": "e0b040", "group": "o", "junk": true, "note": "끝을 씹은 자국이 있다"},
	"spoon": {"name": "숟가락", "weight": 0.05, "color": "c0c8cc", "group": "o", "junk": true, "note": "손잡이가 조금 휘었다"},
	"toothbrush": {"name": "칫솔", "weight": 0.02, "color": "6ab0c8", "group": "o", "junk": true, "note": "쓰던 것이다"},
	"keyring": {"name": "남의 열쇠 꾸러미", "weight": 0.08, "color": "b8a060", "group": "o", "junk": true, "note": "어느 집 것인지 알 수 없다"},
	"marbles": {"name": "유리구슬", "weight": 0.05, "color": "6a9ac8", "group": "o", "junk": true, "note": "주머니 속에서 잘그락거린다"},
	"mug": {"name": "이 빠진 머그잔", "weight": 0.3, "color": "d8d4c8", "group": "o", "junk": true, "note": "'세계 최고의 사원'이라고 적혀 있다"},
	"scraps": {"name": "오려 둔 글", "weight": 0.05, "color": "d8cfb4", "group": "o", "use": "펼치기", "note": "신문과 잡지와 남의 쪽지를 오려 모은 것"},
	"redcard": {"name": "붉은 카드", "weight": 0.02, "color": "c8382c", "group": "o", "note": "귀퉁이에 '1회 사용'이라고 적혀 있다"},
	"steel": {"name": "철판", "weight": 4.0, "color": "7d848a", "group": "k", "price": 26, "rep": 0, "note": "버려진 차의 문짝과 보닛에서 떼어 낸다. 차에 덧댄다"},
	"fork": {"name": "큰 포크", "weight": 0.2, "color": "c4ccd2", "group": "k", "price": 6, "rep": 0, "note": "고기를 찍어 굽던 것. 창끝에 묶을 만하다"},
	"whetstone": {"name": "숫돌", "weight": 0.5, "color": "8d8578", "group": "k", "price": 24, "rep": 0, "note": "날을 세운다. 닳지 않는다"},
	"wrench": {"name": "렌치", "weight": 0.9, "color": "a4abb0", "group": "k", "price": 28, "rep": 0, "note": "버려진 차에서 부속을 빨리 뗀다"},
	"welder": {"name": "휴대용 용접기", "weight": 3.2, "color": "d8702a", "group": "k", "price": 140, "rep": 15, "note": "쇠와 쇠를 붙인다. 용접봉이 든다. 맨눈으로 하면 눈이 상한다"},
	"weldrod": {"name": "용접봉", "weight": 0.05, "color": "b9a58a", "group": "k", "price": 5, "rep": 0, "note": "용접기에 물린다"},
	"press": {"name": "탄약 틀", "weight": 2.4, "color": "4f6a56", "group": "k", "price": 120, "rep": 20, "note": "작업대에서 탄피에 화약과 납을 눌러 담는다"},
	"casing": {"name": "빈 탄피", "weight": 0.008, "color": "d0a540", "group": "k", "note": "총을 쏜 자리에 떨어진다. 다시 채워 쓴다"},
	"powder": {"name": "화약", "weight": 0.1, "color": "4a4a46", "group": "k", "price": 16, "rep": 10, "note": "폭죽을 뜯어도 조금 나온다"},
	"lead": {"name": "납", "weight": 0.25, "color": "7a7f88", "group": "k", "price": 9, "rep": 0, "note": "녹여서 탄알을 만든다. 자동차 배터리 속에도 있다"},
	# 숲에서 나는 것과 가죽 (woods.gd)
	"mushroom": {"name": "밤색 버섯", "weight": 0.1, "color": "9a6a3c", "group": "d", "use": "먹기", "eat": [6, 2, -1], "risk": 0.12, "keep": 12000.0, "price": 9, "rep": 0, "note": "갓이 밤색이고 냄새가 구수하다. 구우면 맛있다"},
	"badcap": {"name": "푸르스름한 버섯", "weight": 0.1, "color": "8a9a78", "group": "d", "use": "먹기", "eat": [5, 2, -8], "risk": 1.0, "keep": 12000.0, "note": "대에 고리가 있고 갓이 푸르스름하다. 영 꺼림칙하다"},
	"greens": {"name": "산나물", "weight": 0.1, "color": "5f9a48", "group": "d", "use": "먹기", "eat": [6, 3, 0], "keep": 14000.0, "price": 6, "rep": 0, "note": "무치거나 국에 넣는다"},
	"herb": {"name": "약초", "weight": 0.05, "color": "7aa86a", "group": "k", "price": 12, "rep": 0, "note": "달여 마시거나 찧어서 상처에 붙인다"},
	"berry": {"name": "산딸기", "weight": 0.05, "color": "b02a48", "group": "d", "use": "먹기", "eat": [5, 5, 4], "keep": 9000.0, "price": 6, "rep": 0, "note": "새콤하다"},
	"acorn": {"name": "도토리", "weight": 0.03, "color": "9a6c34", "group": "k", "price": 3, "rep": 0, "note": "떫어서 그냥은 못 먹는다. 묵을 쑨다"},
	"ginseng": {"name": "산삼", "weight": 0.05, "color": "d8c08a", "group": "t", "use": "먹기", "eat": [6, 0, 16], "price": 260, "rep": 0, "say": "쓴맛이 온몸으로 퍼진다. 눈이 번쩍 뜨인다", "note": "평생 한 번 볼까 말까 한 것"},
	"roastmush": {"name": "구운 버섯", "weight": 0.15, "color": "8a5a30", "group": "d", "use": "먹기", "eat": [20, 0, 6], "keep": 12000.0, "note": "소금만 있으면 더 바랄 게 없다"},
	"namul": {"name": "나물 무침", "weight": 0.2, "color": "4f8a3c", "group": "d", "use": "먹기", "eat": [18, 4, 6], "keep": 12000.0, "note": "향긋하다"},
	"acornjelly": {"name": "도토리묵", "weight": 0.3, "color": "8a6a4a", "group": "d", "use": "먹기", "eat": [24, 8, 6], "keep": 16000.0, "note": "탱글탱글하다"},
	"herbtea": {"name": "약초 달인 물", "weight": 0.4, "color": "7a6a30", "group": "t", "use": "마시기", "eat": [2, 30, 4], "left": "bottle", "say": "쓰다. 몸속이 데워진다", "note": "감기와 언 몸에 듣는다"},
	"poultice": {"name": "약초 찜질", "weight": 0.1, "color": "8ab07a", "group": "t", "use": "붙이기", "price": 14, "rep": 0, "note": "곪은 상처를 가라앉힌다. 소독약만은 못하다"},
	"rawhide": {"name": "날가죽", "weight": 0.9, "color": "c09a82", "group": "k", "keep": 14400.0, "price": 10, "rep": 0, "note": "이틀 안에 건조대에 걸지 않으면 썩는다"},
	"pelt": {"name": "날 털가죽", "weight": 0.9, "color": "8a6a4c", "group": "k", "keep": 14400.0, "price": 16, "rep": 0, "note": "이틀 안에 건조대에 걸지 않으면 썩는다"},
	"leather": {"name": "가죽", "weight": 0.5, "color": "8a5c34", "group": "k", "price": 22, "rep": 0, "note": "반짇고리가 있으면 옷을 짓는다"},
	"fur": {"name": "털가죽", "weight": 0.6, "color": "7a5c40", "group": "k", "price": 34, "rep": 0, "note": "겨울옷을 짓는다"},
	"feather": {"name": "깃털", "weight": 0.01, "color": "a8acb4", "group": "k", "note": "화살에 단다"},
	"sewkit": {"name": "반짇고리", "weight": 0.2, "color": "b84a5a", "group": "k", "price": 24, "rep": 0, "note": "바늘과 실, 골무. 옷을 짓고 깁는다"},
	# 옷 수선과 머리 (tailor.gd)
	"denim": {"name": "데님 조각", "weight": 0.1, "color": "3f5578", "group": "k", "price": 8, "rep": 0, "note": "무릎이나 허벅지에 덧댄다. 찢어진 데를 깁기도 한다"},
	"scissors": {"name": "가위", "weight": 0.15, "color": "b8c0c6", "group": "o", "use": "자르기", "price": 14, "rep": 0, "note": "머리를 자르고 옷을 뜯는다. 거울 앞에서 쓰는 게 낫다"},
	"razor": {"name": "면도기", "weight": 0.05, "color": "8fa8b8", "group": "o", "use": "자르기", "price": 10, "rep": 0, "note": "수염과 머리를 민다"},
	"dyered": {"name": "빨간 물감", "weight": 0.1, "color": "b8392f", "group": "k", "use": "물들이기", "price": 12, "rep": 0, "note": "옷이나 머리를 물들인다. 물이 한 병 든다"},
	"dyeyellow": {"name": "노란 물감", "weight": 0.1, "color": "d6a93a", "group": "k", "use": "물들이기", "price": 12, "rep": 0, "note": "옷이나 머리를 물들인다. 물이 한 병 든다"},
	"dyegreen": {"name": "초록 물감", "weight": 0.1, "color": "4f7f45", "group": "k", "use": "물들이기", "price": 12, "rep": 0, "note": "옷이나 머리를 물들인다. 물이 한 병 든다"},
	"dyeblue": {"name": "파란 물감", "weight": 0.1, "color": "3d62a4", "group": "k", "use": "물들이기", "price": 14, "rep": 0, "note": "옷이나 머리를 물들인다. 물이 한 병 든다"},
	"dyeblack": {"name": "검은 물감", "weight": 0.1, "color": "37383f", "group": "k", "use": "물들이기", "price": 12, "rep": 0, "note": "옷이나 머리를 물들인다. 물이 한 병 든다"},
	"bleach": {"name": "탈색제", "weight": 0.15, "color": "e4dfd2", "group": "k", "use": "물들이기", "price": 12, "rep": 0, "note": "옷이나 머리의 색을 뺀다. 물이 한 병 든다"},
	"sprayred": {"name": "빨간 스프레이", "weight": 0.35, "color": "b9302a", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"sprayorange": {"name": "주황 스프레이", "weight": 0.35, "color": "dd7426", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"sprayyellow": {"name": "노란 스프레이", "weight": 0.35, "color": "e6b92f", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"spraygreen": {"name": "초록 스프레이", "weight": 0.35, "color": "4c7d4a", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"sprayblue": {"name": "파란 스프레이", "weight": 0.35, "color": "2f5fae", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"spraypink": {"name": "분홍 스프레이", "weight": 0.35, "color": "dd8fa6", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"sprayblack": {"name": "검은 스프레이", "weight": 0.35, "color": "26272b", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"spraywhite": {"name": "하얀 스프레이", "weight": 0.35, "color": "eceae4", "group": "k", "use": "", "price": 14, "rep": 0, "note": "차를 칠한다. 승용차 한 대에 세 통이 든다"},
	"tent": {"name": "천막", "weight": 4.2, "color": "5a7a52", "group": "o", "price": 90, "rep": 0, "note": "짓기 창(B)에서 골라 친다"},
	"peg": {"name": "나무 의족", "weight": 1.0, "color": "a07848", "group": "o", "use": "달기", "note": "잃은 발 자리에 묶는다. 절뚝거리지만 뛸 수는 있다"},
}

## 뒤지는 곳마다 더 나오는 것들: [물건, 나올 비율, 가장 많이 몇 개]. far = 멀고 위험한 곳에서만 나오는 것들
const LOOT := {
	"medicine": [["soap", 0.12, 1], ["disinfect", 0.32, 2], ["painkiller", 0.32, 2], ["antibiotic", 0.12, 1], ["booster", 0.07, 1], ["shield", 0.05, 1], ["thermometer", 0.08, 1], ["saw", 0.03, 1]],
	"herbs": [["painkiller", 0.34, 2], ["disinfect", 0.12, 1], ["antibiotic", 0.05, 1], ["booster", 0.05, 1], ["soap", 0.12, 1], ["soju", 0.1, 1]],
	"kitchen": [["lighter", 0.07, 1], ["extinguisher", 0.03, 1], ["painkiller", 0.03, 1], ["glassbottle", 0.14, 2], ["can", 0.14, 2], ["ramen", 0.14, 2], ["water", 0.16, 2], ["bottle", 0.15, 2], ["butane", 0.06, 2], ["burner", 0.025, 1], ["soju", 0.08, 1], ["fork", 0.12, 1], ["ducttape", 0.04, 1], ["glue", 0.02, 1]],
	"snack": [["glassbottle", 0.1, 2], ["juice", 0.32, 3], ["water", 0.3, 3], ["soju", 0.08, 2]],
	"food": [["glassbottle", 0.08, 1], ["water", 0.2, 2], ["juice", 0.12, 2], ["kimchi", 0.07, 1], ["rotten", 0.24, 2]],
	"desk": [["journal", 0.06, 1], ["tape_a", 0.012, 1], ["tape_c", 0.012, 1], ["lighter", 0.06, 1], ["painkiller", 0.05, 1], ["pick", 0.05, 2], ["ducttape", 0.05, 1], ["glue", 0.05, 1]],
	"parts": [["tire", 0.09, 1], ["carbattery", 0.08, 1], ["pick", 0.12, 3], ["w:crowbar", 0.09, 1], ["nails", 0.26, 14], ["wire", 0.2, 2], ["ducttape", 0.18, 1], ["glue", 0.12, 1], ["w:hammer", 0.1, 1], ["wrench", 0.1, 1], ["steel", 0.1, 1], ["weldrod", 0.09, 5], ["spike", 0.08, 6], ["chain", 0.07, 1], ["barbwire", 0.07, 1], ["sawblade", 0.05, 1], ["whetstone", 0.05, 1], ["lead", 0.06, 3], ["rope", 0.06, 1], ["w:shovel", 0.05, 1], ["w:axe", 0.035, 1], ["w:pickaxe", 0.035, 1], ["w:sledge", 0.025, 1], ["w:machete", 0.02, 1], ["welder", 0.02, 1], ["press", 0.01, 1]],
	"planks": [["w:crowbar", 0.05, 1], ["nails", 0.3, 18], ["w:hammer", 0.1, 1], ["rope", 0.08, 1], ["sawblade", 0.05, 1], ["glue", 0.06, 1], ["w:axe", 0.04, 1]],
	"fire": [["w:crowbar", 0.15, 1], ["extinguisher", 0.35, 1], ["filter", 0.2, 2], ["w:fireaxe", 0.22, 1], ["rope", 0.2, 1]],
	"guns": [["pick", 0.08, 3], ["casing", 0.2, 20], ["powder", 0.16, 2], ["lead", 0.12, 4], ["press", 0.05, 1], ["w:riotshield", 0.09, 1], ["w:tomahawk", 0.04, 1]],
	"clothes": [["alarmclock", 0.08, 1], ["harmonica", 0.02, 1], ["guitar", 0.02, 1], ["boombox", 0.02, 1], ["w:bat", 0.025, 1], ["w:metalbat", 0.01, 1], ["w:katana", 0.008, 1], ["w:longsword", 0.008, 1]],
	"books": [["journal", 0.1, 1], ["tape_a", 0.025, 1], ["tape_b", 0.025, 1], ["tape_c", 0.025, 1], ["tape_d", 0.025, 1], ["lp_a", 0.018, 1], ["lp_b", 0.018, 1], ["lp_c", 0.018, 1], ["lp_d", 0.018, 1]],
	"drinks": [["soju", 0.3, 2], ["glassbottle", 0.3, 3]],
	"locker": [["lighter", 0.05, 1], ["filter", 0.02, 1], ["radio", 0.03, 1], ["battery", 0.05, 2], ["water", 0.09, 1], ["juice", 0.07, 1], ["soap", 0.05, 1], ["disinfect", 0.06, 1], ["painkiller", 0.06, 1], ["ducttape", 0.05, 1], ["w:bat", 0.02, 1]],
	"goods": [["candle", 0.05, 2], ["boombox", 0.015, 1], ["tape_b", 0.012, 1], ["tape_d", 0.012, 1], ["lighter", 0.08, 2], ["extinguisher", 0.02, 1], ["radio", 0.03, 1], ["battery", 0.08, 2], ["can", 0.13, 2], ["ramen", 0.14, 3], ["water", 0.13, 2], ["butane", 0.07, 2], ["burner", 0.03, 1], ["rod", 0.025, 1], ["soap", 0.07, 2], ["disinfect", 0.05, 1], ["painkiller", 0.06, 1], ["firecracker", 0.09, 3], ["alarmclock", 0.05, 1], ["airhorn", 0.03, 1], ["ducttape", 0.07, 1], ["glue", 0.05, 1], ["nails", 0.06, 12], ["rope", 0.04, 1]],
	"arms": [["filter", 0.15, 2], ["booster", 0.05, 1], ["shield", 0.05, 1], ["antibiotic", 0.05, 1], ["casing", 0.2, 30], ["powder", 0.14, 3], ["press", 0.04, 1], ["w:machete", 0.05, 1], ["w:tomahawk", 0.07, 1], ["w:riotshield", 0.03, 1]],
}
## 씨앗이 나오는 곳: 씨앗마다 이 비율로 (farm.gd)
const SEEDS := {"goods": 0.02, "planks": 0.05, "kitchen": 0.011, "food": 0.012, "locker": 0.006, "herbs": 0.02}
const GROWING := {"guns": [["nationmap", 0.04, 1]], "arms": [["nationmap", 0.05, 1]], "planks": [["sprayred", 0.045, 2], ["spraywhite", 0.05, 2], ["sprayblack", 0.05, 2], ["spraygreen", 0.045, 2], ["sprayblue", 0.04, 2], ["sprayyellow", 0.04, 2], ["wateringcan", 0.1, 1], ["fertilizer", 0.14, 2], ["vinyl", 0.14, 2], ["cement", 0.16, 2], ["trowel", 0.12, 1], ["rebar", 0.08, 3], ["wallpaper", 0.16, 3], ["tile", 0.1, 8]], "goods": [["scissors", 0.03, 1], ["dyeblue", 0.015, 1], ["dyegreen", 0.015, 1], ["tent", 0.012, 1], ["sewkit", 0.02, 1], ["wateringcan", 0.02, 1], ["fertilizer", 0.03, 1], ["vinyl", 0.04, 1]], "parts": [["vinyl", 0.07, 1], ["sprayblack", 0.05, 2], ["spraywhite", 0.05, 2], ["sprayred", 0.04, 2], ["sprayyellow", 0.035, 2], ["sprayorange", 0.04, 2], ["spraypink", 0.03, 2], ["sprayblue", 0.035, 2], ["spraygreen", 0.035, 2], ["rebar", 0.08, 4], ["cement", 0.05, 1], ["trowel", 0.05, 1]], "clothes": [["sewkit", 0.09, 1], ["denim", 0.12, 2], ["dyeblue", 0.03, 1], ["dyered", 0.02, 1]], "desk": [["sewkit", 0.03, 1], ["scissors", 0.06, 1]],
	"medicine": [["razor", 0.1, 1], ["scissors", 0.06, 1], ["dyeblack", 0.04, 1], ["bleach", 0.04, 1], ["dyeyellow", 0.02, 1]], "locker": [["razor", 0.03, 1]]}
const LOOT_FAR := {
	"medicine": [["cure", 0.02, 1], ["antibiotic", 0.08, 1], ["booster", 0.05, 1]],
	"arms": [["cure", 0.012, 1]],
}


## 가구나 상자를 뒤졌을 때 여기 있는 것들을 더해요.
## rng는 읽기만 해요: 난수를 더 뽑으면 그 뒤에 놓이는 가구가 달라져서 옛 저장과 안 맞아요.
static func add_loot(items: Dictionary, rng: RandomNumberGenerator, kind: String, far: float) -> Dictionary:
	Trinkets.add(items, rng, kind)
	if not LOOT.has(kind):
		return items
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, kind, "items"])
	_put(items, own, LOOT[kind])
	if far > 0.45:
		_put(items, own, LOOT_FAR.get(kind, []))
	_put(items, own, GROWING.get(kind, []))
	if SEEDS.has(kind):
		_put(items, own, Farm.CROPS.keys().map(func(c: String) -> Array: return ["seed_" + c, SEEDS[kind], 2]))
	return items


static func _put(items: Dictionary, own: RandomNumberGenerator, table: Array) -> void:
	for e: Array in table:
		if own.randf() < e[1]:
			items[e[0]] = 1 if Gear.is_single(e[0]) else items.get(e[0], 0) + own.randi_range(1, e[2])


const SHELF_MORE := {"w:crowbar": [60, 5], "w:hammer": [32, 0], "w:bat": [40, 0], "w:machete": [95, 10], "w:shovel": [45, 0], "w:axe": [110, 10], "w:tomahawk": [130, 25], "w:longsword": [120, 15]}   # 표 밖의 것 중 같이 파는 것: [값, 평판]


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
		return "%s 없다" % ko(LIST[id]["name"], "이가")
	if LIST[id].has("eat"):
		return p.home.eat(id) if p.home != null else ""
	if LIST[id].get("junk", false):
		return Trinkets.use(p, id)
	match LIST[id]["use"]:
		"켜기" when id == "radio":
			p.radio.main.open_ask(Radio.RadioAsk.new(p.radio))
			if not p.radio.on:
				return p.radio.flip()
			return ""
		"펼치기":
			p.home.main.open_ask(Trail.ScrapAsk.new(p.home.main.trail))
			return ""
		"켜기":
			p.home.main.open_ask(p.home.cook_ask(Vector2i(-1, -1)))
			return ""
		"낚시":
			return p.home.fish()
		"던지기":
			p.throwing = "" if p.throwing == id else id
			return "던질 곳을 왼쪽 클릭으로 정한다. X를 누르면 도로 넣는다" if p.throwing != "" else "도로 넣었다"
		"틀기":
			if p.stuff.get("boombox", 0) <= 0 and (p.vehicle == null or not p.vehicle.stats()["cover"]):
				return "카세트나 차가 있어야 듣는다"
			p.music.main.open_ask(Music.TapeAsk.new(p.music))
			return ""
		"연주":
			return p.music.strum(id)
		"피우기":
			return p.vit.meditate()
		"바르기" when id == "venom":
			return Venom.coat(p)
		"바르기":
			p.add_item(id, -1)
			p.vit.dirt = maxf(0.0, p.vit.dirt - 45.0)
			p.vit.guts = 0.0
			p.vit.cheer(10.0)
			return "장미 냄새가 난다. 잠깐 다른 세상 같다"
		"팔기":
			if not p.near_trader:
				return "사 줄 사람이 곁에 없다"
			p.add_item(id, -1)
			p.money += SILVER
			Sfx.play("coin", p.position)
			return "은덩이를 %d원에 넘겼다" % SILVER
		"뿌리기" when id == "lime":
			var n := p.corpses.lime(p.position) if p.corpses != null else 0
			if n == 0:
				return "뿌릴 시체가 곁에 없다"
			p.add_item(id, -1)
			Sfx.play("spray", p.position, -6.0)
			return "하얀 가루를 덮었다. 냄새가 가라앉는다"
		"뿌리기":
			var n := p.fire.spray(p.position, p._aim_dir())
			if randf() < 0.22:
				p.add_item(id, -1)
				return "푸시식, 소화기가 비었다"
			return "불을 껐다" if n > 0 else "흰 가루가 뿌옇게 날린다"
		"자르기", "물들이기":
			p.home.main.open_salon(false)
			return ""
		"울리기":
			return p.lures.honk() if p.lures != null else ""
	return p.vit.use(id)


## 낱말 뒤에 받침에 맞는 토씨를 붙여요: ko("붕대", "을를") → "붕대를". pair는 [받침 있을 때][없을 때] 두 글자
static func ko(word: String, pair: String) -> String:
	var c := word.unicode_at(word.length() - 1) - 0xAC00
	var closed := c >= 0 and c < 11172 and c % 28 != 0
	return word + pair[0 if closed else 1]
