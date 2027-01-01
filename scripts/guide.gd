class_name Guide
extends UiWindow
## 조작과 요령 창 (F1). 세 쪽이에요.
##   조작: 키보드와 마우스 그림. 글쇠마다 맡은 일이 보이고, 눌러서 다른 글쇠로 옮겨요 (keys.gd)
##   요령: 하는 일마다 실제 게임을 찍은 짧은 영상이 되풀이돼요 (assets/film, tools/art/film.gd로 찍어요)
##   집: 집 짓고 꾸미는 일의 요령. 요령과 같은 모양이에요 (tools/art/film_home.gd)

const BIG := Vector2(1330, 780)
const GOLD := Color("d8b46a")
const FILMS := "res://assets/film/%s.ogv"

const U := 63.0                   # 글쇠 한 칸의 너비
const ROW := 66.0                 # 글쇠 한 줄의 높이
const BOARD := Vector2(22, 112)

## 글쇠 무리의 색: 움직이기, 싸우기, 손으로 하는 일, 창, 그 밖
const TINT := {"move": Color("6f9bc4"), "fight": Color("c96a57"), "hand": Color("82ad68"), "win": Color("c4a05a"), "etc": Color("8d8a95")}
const TINTS := [["move", "움직이기"], ["fight", "싸우기"], ["hand", "손으로 하는 일"], ["win", "창"], ["etc", "그 밖"]]
const MODES := [["foot", "걸을 때"], ["ride", "탈것에서"], ["build", "지을 때"]]

## 맡은 일마다: [무리, 그림, {어디서: [글쇠에 적을 짧은 이름, 풀이]}]. all = 어디서나
const JOBS := {
	KEY_W: ["move", "walk_shot", {"foot": ["앞으로", "화면 위쪽으로 걷는다"], "ride": ["앞으로", "앞으로 달린다"]}],
	KEY_S: ["move", "walk_shot", {"foot": ["뒤로", "화면 아래쪽으로 걷는다"], "ride": ["멈춤", "브레이크를 밟는다. 멈춘 뒤에는 뒤로 간다"]}],
	KEY_A: ["move", "walk_shot", {"foot": ["왼쪽으로", "화면 왼쪽으로 걷는다"], "ride": ["핸들", "왼쪽으로 꺾는다"]}],
	KEY_D: ["move", "walk_shot", {"foot": ["오른쪽으로", "화면 오른쪽으로 걷는다"], "ride": ["핸들", "오른쪽으로 꺾는다"]}],
	KEY_SHIFT: ["move", "path_freerun0", {"foot": ["달리기", "누르고 있는 동안 달린다. 숨이 차고 발소리가 크다"]}],
	KEY_SPACE: ["move", "quick_vault", {"foot": ["뛰어넘기", "울타리, 세워 둔 차, 창문을 넘는다. 겨눈 채 누르면 밀치고, 붙잡혔을 때는 거푸 눌러 뿌리친다"], "ride": ["뜨고 내리기", "헬기와 비행기를 띄우고 내린다"]}],
	Keys.ATTACK: ["fight", "bare_fist", {"foot": ["공격", "때리거나 쏜다. 던질 것을 들었으면 던진다"], "ride": ["쏘기", "지붕 기관총이나 포를 쏜다"], "build": ["짓기", "바라보는 칸에 짓는다"]}],
	Keys.AIM: ["fight", "path_gun1", {"foot": ["조준", "누르고 있는 동안 겨눈다. 방패를 들었으면 앞을 막는다"], "ride": ["지붕 총", "누르고 있는 동안 지붕으로 몸을 내민다"]}],
	KEY_R: ["fight", "snap_shot", {"foot": ["재장전", "탄창을 간다"], "build": ["돌리기", "안아 든 가구를 돌린다"]}],
	KEY_V: ["fight", "fast_mag", {"foot": ["재장전", "탄창을 간다"]}],
	KEY_Z: ["fight", "tree_axe", {"foot": ["무기", "들고 있는 무기를 바꾼다"]}],
	KEY_E: ["hand", "soft_hands", {"foot": ["쓰기", "문, 탈것, 상인, 작업대, 침대처럼 옆에 있는 것을 쓴다. 바리케이드도 걷는다"], "ride": ["내리기", "탈것에서 내린다"], "build": ["짓기", "바라보는 칸에 짓는다"]}],
	KEY_F: ["hand", "t_scavenger", {"foot": ["뒤지기", "짧게 누르면 둘레의 통을 들여다보고, 누르고 있으면 다 챙긴다. 쓰러진 짐승도 손질한다"], "ride": ["경적", "누르고 있는 동안 울린다. 온 동네가 듣는다"]}],
	KEY_X: ["hand", "fast_build", {"foot": ["들기, 뜯기", "가구를 들고, 시설과 버려진 차를 뜯고, 차와 짐승을 살펴본다"], "ride": ["살피기", "멈춘 차 안에서 자고 요리하고 물을 쓴다"], "build": ["그만", "짓기를 그만둔다"]}],
	KEY_G: ["hand", "thrifty", {"foot": ["먹기", "가진 것 가운데서 먹고 마신다"]}],
	KEY_C: ["hand", "t_machinist", {"foot": ["연료", "옆에 있는 탈것에 연료를 넣는다"], "ride": ["연료", "탈것에 연료를 넣는다"]}],
	KEY_T: ["hand", "tree_engineer", {"foot": ["수리", "누르고 있으면 옆에 있는 탈것을 부품으로 고친다"]}],
	KEY_Q: ["hand", "strongbox", {"foot": ["창고", "안전 구역에서 고철을 넣고 만들어진 물건을 꺼낸다"]}],
	KEY_L: ["hand", "old_shop", {"foot": ["짐칸", "옆에 있는 탈것의 짐칸을 연다"], "ride": ["짐칸", "멈춰 서서 짐칸을 연다"]}],
	KEY_Y: ["hand", "word_of_mouth", {"foot": ["소리 지르기", "크게 외쳐 놈들을 이쪽으로 부른다"]}],
	KEY_U: ["hand", "quick_study", {"all": ["손전등", "손전등을 켜고 끈다"]}],
	KEY_TAB: ["win", "epiphany", {"all": ["기술", "기술을 보고 고른다"]}],
	KEY_I: ["win", "strong_back", {"all": ["소지품", "가방과 입은 것. 물건을 눌러 쓰고, 총에 부착물을 단다"]}],
	KEY_H: ["win", "tree_medic", {"all": ["몸", "다친 곳을 살피고 붕대를 감는다"]}],
	KEY_O: ["win", "path_engineer0", {"all": ["만들기", "맨손으로 할 수 있는 것을 만든다"]}],
	KEY_B: ["win", "solid_wall", {"foot": ["짓기", "지을 것을 고른다"], "build": ["짓기", "지을 것을 다시 고른다"]}],
	KEY_J: ["win", "memory", {"all": ["수첩", "할 일과 의뢰"]}],
	KEY_K: ["win", "fast_reader", {"all": ["교본", "가진 책을 읽는다"]}],
	KEY_M: ["win", "map_sense", {"all": ["지도", "주운 지도로 채워지는 큰 지도"]}],
	KEY_N: ["win", "path_mind1", {"all": ["주변 지도", "화면 구석의 작은 지도를 켜고 끈다"]}],
	KEY_P: ["etc", "path_life0", {"all": ["저장", "안전 구역에서 저장한다. 들어갈 때와 아침에는 저절로 된다"]}],
	KEY_F1: ["etc", "digest", {"all": ["이 창", "이 창을 열고 닫는다"]}],
	KEY_F2: ["etc", "crown", {"all": ["난이도", "좀비 수, 습격, 물자 양을 바꾼다"]}],
	KEY_F3: ["etc", "muffler", {"all": ["소리", "소리를 켜고 끈다"]}],
	KEY_F4: ["etc", "famous", {"all": ["치트", "관리자 창을 연다"]}],
	KEY_ESCAPE: ["etc", "doorman", {"all": ["닫기", "열린 창을 닫는다. 열린 창이 없으면 게임을 멈춘다"]}],
	Keys.WHEEL: ["move", "far_eye", {"all": ["시야", "가까이, 멀리 본다. 주변 지도 위에서는 지도를 키운다"]}],
}

const N := KEY_0
## 키보드 그림: 줄마다 [글쇠, 너비]. 0 = 빈자리
const BOARDS := [
	[[KEY_ESCAPE, 1.0], [0, 1.0], [KEY_F1, 1.0], [KEY_F2, 1.0], [KEY_F3, 1.0], [KEY_F4, 1.0], [0, 0.5], [KEY_F5, 1.0], [KEY_F6, 1.0], [KEY_F7, 1.0], [KEY_F8, 1.0], [0, 0.5], [KEY_F9, 1.0], [KEY_F10, 1.0], [KEY_F11, 1.0], [KEY_F12, 1.0]],
	[[KEY_QUOTELEFT, 1.0], [KEY_1, 1.0], [KEY_2, 1.0], [KEY_3, 1.0], [KEY_4, 1.0], [KEY_5, 1.0], [KEY_6, 1.0], [KEY_7, 1.0], [KEY_8, 1.0], [KEY_9, 1.0], [KEY_0, 1.0], [KEY_MINUS, 1.0], [KEY_EQUAL, 1.0], [KEY_BACKSPACE, 2.0]],
	[[KEY_TAB, 1.5], [KEY_Q, 1.0], [KEY_W, 1.0], [KEY_E, 1.0], [KEY_R, 1.0], [KEY_T, 1.0], [KEY_Y, 1.0], [KEY_U, 1.0], [KEY_I, 1.0], [KEY_O, 1.0], [KEY_P, 1.0], [KEY_BRACKETLEFT, 1.0], [KEY_BRACKETRIGHT, 1.0], [KEY_BACKSLASH, 1.5]],
	[[KEY_CAPSLOCK, 1.75], [KEY_A, 1.0], [KEY_S, 1.0], [KEY_D, 1.0], [KEY_F, 1.0], [KEY_G, 1.0], [KEY_H, 1.0], [KEY_J, 1.0], [KEY_K, 1.0], [KEY_L, 1.0], [KEY_SEMICOLON, 1.0], [KEY_APOSTROPHE, 1.0], [KEY_ENTER, 2.25]],
	[[KEY_SHIFT, 2.25], [KEY_Z, 1.0], [KEY_X, 1.0], [KEY_C, 1.0], [KEY_V, 1.0], [KEY_B, 1.0], [KEY_N, 1.0], [KEY_M, 1.0], [KEY_COMMA, 1.0], [KEY_PERIOD, 1.0], [KEY_SLASH, 1.0], [KEY_SHIFT, 2.75]],
	[[KEY_CTRL, 1.5], [KEY_ALT, 1.5], [KEY_SPACE, 7.0], [0, 1.0], [KEY_LEFT, 1.0], [KEY_UP, 1.0], [KEY_DOWN, 1.0], [KEY_RIGHT, 1.0]],
]

## 요령: [갈래, 할 일들, 쪽(없으면 "how")]. 할 일은 [이름표(영상 파일), 이름, 그림, 같이 보여 줄 글쇠의 일, 풀이 한두 줄]
const LESSONS := [
	["움직이기", [
		["walk", "걷고 달리기", "path_freerun0", [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT], ["달리면 빠르지만 숨이 차고, 발소리에 놈들이 돌아본다.", "짐이 무거우면 느려진다."]],
		["vault", "뛰어넘기", "quick_vault", [KEY_SPACE], ["울타리나 세워 둔 차 앞에서 누른다. 쫓길 때 시간을 번다."]],
		["stairs", "계단과 옥상", "climber", [KEY_W, KEY_A, KEY_S, KEY_D], ["계단은 걸어서 오르내린다. 승강기는 문 앞에서 부른다.", "옥상 끝에는 난간이 없으니 발밑을 조심한다."]],
	]],
	["싸우기", [
		["melee", "때리기", "tree_blunt", [Keys.ATTACK, KEY_Z], ["앞에 있는 놈을 한꺼번에 때린다. 휘두를수록 지친다."]],
		["shove", "밀치기", "push_off", [Keys.AIM, KEY_SPACE], ["겨눈 채로 누르면 밀쳐 낸다. 둘러싸이기 전에 틈을 만든다."]],
		["loose", "붙잡혔을 때", "iron_arm", [KEY_SPACE], ["놈이 두 손으로 붙들면 발이 묶인다. 물리기 전에 거푸 눌러 뿌리친다.", "여럿에게 붙들리면 늦는다. 둘러싸이지 않는 것이 먼저다."]],
		["stomp", "밟기", "stout_legs", [Keys.ATTACK], ["쓰러진 놈 앞에서 맨손으로 때리면 밟는다. 두꺼운 신발일수록 세다.", "비틀거리는 놈을 밀치면 잘 넘어진다."]],
		["yell", "소리 지르기", "word_of_mouth", [KEY_Y], ["먼 데까지 들린다. 놈들을 한쪽으로 몰아 놓고 다른 길로 돌아간다."]],
		["gun", "총 쏘기", "path_gun1", [Keys.AIM, Keys.ATTACK, KEY_R], ["가까울수록, 멈춰서 오래 겨눌수록 잘 맞는다. 조준점이 몸보다 좁아지면 쏜다.", "막 쏘면 빗나가고, 총소리는 아주 멀리까지 들린다."]],
		["bow", "활과 석궁", "first_round", [Keys.AIM, Keys.ATTACK], ["소리가 거의 안 나고, 나를 못 본 놈에게는 더 깊이 박힌다.", "쏜 화살은 지나가면서 도로 줍는다."]],
		["throw", "던지기", "far_throw", [KEY_I, Keys.ATTACK, KEY_X], ["소지품 창에서 손에 들고 던진다.", "소리 나는 것은 놈들을 꾀고, 불붙는 것은 무리를 태운다."]],
	]],
	["살아남기", [
		["search", "뒤지기", "t_scavenger", [KEY_F], ["짧게 누르면 둘레의 통 안이 보인다. 눌러서 하나씩 꺼낸다. 누르고 있으면 쓸 만한 것을 다 챙긴다.", "가방에 자리가 없으면 안고 갈 수는 있지만 느려진다."]],
		["door", "문과 잠금", "nimble", [KEY_E], ["문을 여닫는다. 잠긴 문이나 차 앞에서 누르면 할 수 있는 일이 나온다.", "좀비는 두드려서 문을 부순다."]],
		["window", "창문", "snatch_up", [KEY_SPACE, KEY_E], ["깨고 넘어 들어간다. 소리가 크고, 맨손이나 남은 유리에 베인다.", "유리를 걷어 내면 안전하고, 판자로 막으면 놈들이 한참 두드려야 한다."]],
		["wound", "상처 돌보기", "tree_medic", [KEY_H], ["물린 상처는 병을 옮긴다. 살펴보고 빨리 손써야 한다.", "잘 먹고 잘 쉬면 몸이 이겨 내기도 한다."]],
		["sleep", "잠", "home_rest", [KEY_E], ["침대나 소파를 바라보고 누른다. 문을 닫고 조용히 지낸 날일수록 편히 잔다.", "자다가 아무 키나 누르면 일어난다."]],
		["craft", "만들기", "smith_hand", [KEY_O, KEY_E], ["맨손으로 되는 일은 어디서나, 연장이 필요한 일은 작업대에서 한다.", "못과 톱날은 방망이와 도끼에, 식칼은 나무 창끝에 붙인다."]],
		["wear", "옷과 머리", "clean_dress", [KEY_I, KEY_O], ["맞을 때마다 옷이 해진다. 깁고 가죽을 덧대면 물려도 덜 다친다.", "긴 머리는 잡히기 쉽다. 묶거나, 거울 앞에서 가위로 자른다."]],
	]],
	["터 잡기", [
		["wall", "막고 지키기", "solid_wall", [KEY_B, Keys.ATTACK, KEY_P], ["출입구를 모두 막은 곳은 안전 구역이 된다.", "저장하고, 작업대와 침상을 놓는 것은 그 안에서만 된다."]],
		["trap", "함정", "trap_maker", [KEY_B, Keys.ATTACK], ["깡통 줄은 소리로 알려 주고, 철조망과 대못 구덩이는 발을 붙잡는다.", "내가 친 줄에 나도 걸린다. 겨눈 채 천천히 걸으면 안 건드린다."]],
		["farm", "농사", "soil", [KEY_E], ["씨앗을 심고 흙이 마르기 전에 물을 준다. 제철이 아니면 더디게 자란다.", "다 익으면 새가 물어 가니 허수아비를 세운다."]],
		["hunt", "사냥", "boar_spear", [KEY_F], ["다친 짐승은 피를 흘리며 달아난다. 쓰러진 곁에서 누르고 있으면 고기를 발라낸다.", "가죽은 말려서 옷을 짓는다."]],
		["pet", "짐승 기르기", "stalk", [KEY_E, KEY_X], ["길 잃은 개나 가축에게 걸어서 다가가 먹이를 준다. 몇 번이면 따라온다.", "내 짐승에게서는 달걀과 젖, 털을 얻는다."]],
	]],
	["탈것", [
		["drive", "타고 몰기", "v_drive", [KEY_E, KEY_W, KEY_A, KEY_S, KEY_D, KEY_L], ["좀비를 들이받으면 차도 상한다. 큰 차는 운전 교본을 읽어야 몬다."]],
		["fix", "고치고 덧대기", "car_doctor", [KEY_T, KEY_X, KEY_C], ["부품으로 고치고, 살펴보기에서 부품을 갈거나 철판을 덧댄다.", "버려진 차에서는 문짝과 배선, 타이어를 뗀다."]],
		["mount", "지붕 기관총", "hard_hit", [Keys.AIM, Keys.ATTACK], ["지붕에 받침을 세우고 기관총을 얹는다.", "쏘는 동안은 핸들을 못 잡는다. 동료가 타면 대신 맡는다."]],
	]],
	["세우기", [
		["house", "집 짓기", "path_life0", [KEY_B, Keys.ATTACK, KEY_X], ["망치와 판자, 못으로 벽과 문, 지붕을 세운다. 벽은 바라보는 쪽 칸 끝에 선다.", "가구는 안아서 옮길 수 있다."]],
		["mason", "벽돌과 재료", "double_wall", [KEY_E, KEY_B], ["삽을 들고 물가에서 진흙을 파고, 가마에 구우면 벽돌이 된다. 공사판에서 실어 와도 된다.", "벽돌과 콘크리트는 안 타고 잘 안 낡는다. 곁의 보관함과 짐칸에 둔 재료도 함께 쓴다."]],
		["draft", "설계도", "measure", [KEY_B, Keys.ATTACK, KEY_E], ["짓기 창의 설계도에서 집 한 채를 골라 땅에 통째로 그린다. 그리는 데는 재료가 안 든다.", "선을 보고 하나씩 짓는다. 손보기를 맡은 주민이 대신 짓기도 한다."]],
		["upper", "2층집", "climber", [KEY_B, Keys.ATTACK, KEY_X], ["계단으로 내 지붕에 올라가 짓기 창을 열면 2층을 올릴 수 있다. 창과 난간 너머로 내려다보고 쏜다.", "아래층이 뚫리면 놈들도 그 계단으로 올라온다."]],
		["mend", "집 손보기", "fast_build", [KEY_E], ["나무는 비바람에 낡고, 낡은 지붕은 비가 샌다. 망치를 지니고 상한 벽이나 새는 지붕 밑에서 고친다.", "주민에게 손보기를 맡기면 알아서 돌본다."]],
	], "home"],
	["지키기", [
		["yard", "담과 철조망", "spear_wall", [KEY_B, Keys.ATTACK, KEY_SPACE], ["기는 놈은 담을 넘고, 나머지도 몰리면 서로 밟고 넘는다. 위에 철조망을 얹으면 걸려 떨어진다.", "철조망을 얹은 담은 나도 못 넘는다. 드나들 문을 남겨 둔다."]],
		["gate", "문과 센서", "doorman", [KEY_B, Keys.ATTACK, KEY_E], ["문에 빗장을 달고 철판 문으로 바꾸면 오래 버틴다. 남의 집 문에도 단다.", "센서문은 전기로 저절로 열린다. 좀비에게도 열리니 카드 인식기를 같이 단다."]],
		["lamp", "조명과 종", "quick_study", [KEY_B, KEY_E], ["투광등은 앞에서 무엇이 움직이면 켜진다. 불빛은 놈들도 보고 온다.", "종은 깡통 줄이 울리거나 벽이 뚫리면 저절로 울려서 자는 사람을 깨운다."]],
		["moat", "해자와 도개교", "long_jump", [KEY_B, Keys.ATTACK, KEY_E], ["삽으로 땅을 파면 물이 고인다. 빠진 놈은 허우적거리느라 아주 느려진다.", "도개교는 기둥 곁에서 들어 올리고 내린다."]],
		["garage", "차고", "v_drive", [KEY_B, Keys.ATTACK], ["벽 자리에 셔터를 두 칸 나란히 단다. 전기가 들어오면 내 차가 다가갈 때 저절로 열리고 닫힌다."]],
	], "home"],
	["살기", [
		["trim", "꾸미기", "home_rest", [KEY_B, Keys.ATTACK, KEY_X], ["벽지와 바닥은 방 하나를 한 번에 바꾼다. 양탄자, 액자, 불빛, 가구가 갖춰질수록 아늑해진다.", "아늑한 집에서는 깊이 자고 마음이 빨리 풀린다."]],
		["water", "물과 벽난로", "pipe", [KEY_B, KEY_E], ["탱크에 빗물을 모으거나 우물을 두면 세면대와 욕조에서 물이 나온다.", "벽난로는 방을 데우고 목욕물을 끓인다. 낮에는 연기를 보고 놈들이 온다."]],
		["cellar", "지하실과 땅굴", "path_spear1", [KEY_B, Keys.ATTACK, KEY_E], ["삽으로 바닥에 뚜껑을 내면 밑에 방이 생긴다. 좀비는 사다리를 못 탄다.", "벽을 파서 굴을 내고, 끝에서 위로 비상구를 뚫는다. 한 칸에 판자가 하나씩 든다."]],
		["pier", "낚시터", "v_sail", [KEY_B, Keys.ATTACK, KEY_E], ["물 위로 널을 깔아 나가고, 끝에 낚시 자리를 놓는다. 둘레에 물이 많을수록 빨리 문다.", "통발은 가라앉혀 두면 저절로 고기가 든다."]],
	], "home"],
]

var tab := "keys"                 # keys 조작, how 요령, home 집
var mode := "foot"
var lesson := "walk"
var picked := 0                   # 옮기려고 고른 글쇠
var _over := 0                    # 마우스 밑의 글쇠
var _caps: Array = []             # [자리, 글쇠]
var _hot: Array = []              # [자리, 할 일]
var _said := ""                   # 방금 바꾼 것
var _said_t := 0.0
var _flash := {}                  # 방금 바뀐 글쇠 → 남은 시간
var _film: VideoStreamPlayer
var _t := 0.0


func _init() -> void:
	id = "guide"
	title = "조작과 요령"
	home = Vector2(INF, INF)
	size = BIG
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	visible = false
	_film = VideoStreamPlayer.new()
	_film.loop = true
	_film.expand = true
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film.visible = false
	add_child(_film)
	visibility_changed.connect(_turned)


## 열 때마다: 지금 하던 일에 맞는 쪽을 보여 줘요
func _turned() -> void:
	picked = 0
	if is_visible_in_tree() and player != null:
		mode = "ride" if player.vehicle != null else ("build" if player.building else "foot")
	_play()


func place() -> void:
	super.place()
	# 화면보다 크면 화면에 맞춰 줄여요
	var room := get_viewport_rect().size
	var k := minf(Difficulty.ui_pct / 100.0, minf(room.x / size.x, room.y / size.y))
	if k < scale.x:
		scale = Vector2.ONE * k
		position = ((room - size * k) * 0.5).max(Vector2.ZERO).round()


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	_said_t = maxf(0.0, _said_t - delta)
	for k: int in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)


## 옮길 자리를 기다리는 중이면 글쇠를 먼저 가로채요
func catching() -> bool:
	return picked != 0 and is_visible_in_tree()


func _input(event: InputEvent) -> void:
	if not catching() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	# 왼쪽 클릭은 그림에서 고르는 데 써요
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.is_echo():
		move_to(Keys.raw(event))


## 고른 글쇠의 일을 이 글쇠로 옮겨요
func move_to(k: int) -> void:
	var from := picked
	if k == KEY_ESCAPE or k == from:
		picked = 0
		Sfx.play("ui")
		return
	if not Keys.swap(from, k):
		_tell("%s: 이 키는 못 바꾼다" % Lang.t(Keys.name(k)))
		Sfx.play("empty")
		return
	picked = 0
	Difficulty.save_settings()
	_flash = {from: 1.2, k: 1.2}
	_tell("%s ↔ %s" % [Lang.t(Keys.name(from)), Lang.t(Keys.name(k))])
	Sfx.play("ui")


func _tell(s: String) -> void:
	_said = s
	_said_t = 3.0


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for h: Array in _hot:
		if h[0].has_point(event.position):
			Sfx.play("ui")
			h[1].call()
			return
	for c: Array in _caps:
		if c[0].has_point(event.position):
			press_cap(c[1])
			return
	picked = 0


## 그림의 글쇠를 눌렀을 때: 처음에는 고르고, 고른 것이 있으면 그리로 옮겨요
func press_cap(k: int) -> void:
	if picked != 0:
		move_to(k)
	elif Keys.fixed(k):
		_tell("%s: 이 키는 못 바꾼다" % Lang.t(Keys.name(k)))
		Sfx.play("empty")
	elif JOBS.has(Keys.job(k)):
		picked = k
		Sfx.play("ui")


func show_tab(to: String) -> void:
	tab = to
	picked = 0
	if to != "keys" and not _pages(to).any(func(g: Array) -> bool: return g[1].any(func(l: Array) -> bool: return l[0] == lesson)):
		lesson = _pages(to)[0][1][0][0]
	_play()


func show_mode(to: String) -> void:
	mode = to


func show_lesson(to: String) -> void:
	lesson = to
	_play()


func back_to_first() -> void:
	Keys.reset()
	picked = 0
	Difficulty.save_settings()
	_tell("키를 모두 처음대로 돌렸다")


## 이 쪽에 나오는 갈래들
static func _pages(to: String) -> Array:
	return LESSONS.filter(func(g: Array) -> bool: return (g[2] if g.size() > 2 else "how") == to)


static func find(what: String) -> Array:
	for g: Array in LESSONS:
		for l: Array in g[1]:
			if l[0] == what:
				return l
	return []


func _play() -> void:
	if _film == null:
		return
	# 창이 나오는 영상은 영어로 찍은 것이 따로 있어요
	var reel := FILMS % lesson
	if Lang.id == "en" and ResourceLoader.exists(FILMS % (lesson + "_en")):
		reel = FILMS % (lesson + "_en")
	var on := tab != "keys" and is_visible_in_tree() and ResourceLoader.exists(reel)
	_film.visible = on
	if not on:
		_film.stop()
		return
	_film.stream = load(reel)
	_film.play()


# ---------------------------------------------------------------- 그리기

func _draw() -> void:
	frame()
	_caps.clear()
	_hot.clear()
	_tab(Rect2(22, 44, 150, 42), "조작", "strongbox", tab == "keys", show_tab.bind("keys"))
	_tab(Rect2(180, 44, 150, 42), "요령", "digest", tab == "how", show_tab.bind("how"))
	_tab(Rect2(338, 44, 150, 42), "집", "home_rest", tab == "home", show_tab.bind("home"))
	if tab == "keys":
		_draw_keys()
	else:
		_draw_how()


func _tab(r: Rect2, name_of: String, _icon: String, on: bool, act: Callable) -> void:
	var over := r.has_point(get_local_mouse_position())
	box(r, Color(1, 1, 1, 0.12 if on else (0.07 if over else 0.03)), 7, Color(GOLD, 0.75) if on else LINE)
	text(r.position + Vector2(0, 27), name_of, 17, INK if on or over else DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hot.append([r, act])


## 그 일을 지금 보는 쪽에서 부르는 이름과 풀이. 없으면 빈 배열
func said_of(what: int, at := "") -> Array:
	if not JOBS.has(what):
		return []
	var d: Dictionary = JOBS[what][2]
	return d.get(at if at != "" else mode, d.get("all", []))


func _draw_keys() -> void:
	var x := 520.0
	for m: Array in MODES:
		var w := maxf(92.0, wide(m[1], 15) + 30.0)
		_tab(Rect2(x, 48, w, 34), m[1], "", mode == m[0], show_mode.bind(m[0]))
		x += w + 8.0
	if Keys.changed():
		var w := wide("처음대로", 15) + 34.0
		_tab(Rect2(size.x - 22.0 - w, 48, w, 34), "처음대로", "", false, back_to_first)
	_over = 0
	# 키보드
	box(Rect2(BOARD - Vector2(8, 8), Vector2(15 * U + 14, 6 * ROW + 22)), Color(0, 0, 0, 0.28), 10, LINE)
	var y := BOARD.y
	for i in BOARDS.size():
		x = BOARD.x
		for c: Array in BOARDS[i]:
			if c[0] != 0:
				_cap(Rect2(x, y, c[1] * U - 4.0, ROW - 4.0), c[0])
			x += c[1] * U
		y += ROW + (6.0 if i == 0 else 0.0)
	_mouse(Vector2(1010, 112))
	_legend(Vector2(BOARD.x, y + 26.0))
	_strip(Rect2(22, y + 46.0, size.x - 44, size.y - y - 64.0))


## 글쇠 하나
func _cap(r: Rect2, k: int, letter := true) -> void:
	_caps.append([r, k])
	var over := r.has_point(get_local_mouse_position())
	if over:
		_over = k
	var what := Keys.job(k)
	var said := said_of(what)
	var job: Array = JOBS.get(what, [])
	var tint: Color = TINT[job[0]] if not said.is_empty() else Color(0.55, 0.55, 0.58)
	var strong := 0.34 if not said.is_empty() else 0.1
	if over:
		strong += 0.14
	var edge := Color(tint, 0.75 if not said.is_empty() else 0.25)
	if k == picked:
		strong = 0.4 + 0.25 * sin(_t * 7.0)
		edge = Color("fff3d0")
	elif picked != 0 and over and not Keys.fixed(k):
		edge = Color("fff3d0")
	elif _flash.has(k):
		strong += 0.5 * float(_flash[k])
		edge = Color("fff3d0")
	box(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.4), 7)
	box(r, Color("23262b").lerp(tint, strong), 7, edge)
	if letter:
		text(r.position + Vector2(8, 18), Keys.name(k), 14, INK if not said.is_empty() else Color(DIM, 0.45))
	if not said.is_empty():
		var c := Vector2(r.end.x - 18.0, r.position.y + 18.0) if letter else Vector2(r.get_center().x, r.position.y + 28.0)
		var h := 12.0 if letter else 18.0
		Glyphs.draw(self, job[1], Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), Color(INK, 0.92))
		_fit(Rect2(r.position.x + 2, r.end.y - 20.0, r.size.x - 4, 18), said[0])
	if Keys.job(k) != k:
		draw_circle(r.position + Vector2(r.size.x - 6.0, 6.0), 3.2, GOLD)


## 칸 안에 들어가게 글씨를 줄여 가며
func _fit(r: Rect2, s: String) -> void:
	var px := 13
	while px > 9 and wide(s, px) > r.size.x:
		px -= 1
	text(r.position + Vector2(0, 13), s, px, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _mouse(at: Vector2) -> void:
	var body := Rect2(at + Vector2(46, 8), Vector2(226, 386))
	var s := StyleBoxFlat.new()
	s.bg_color = Color("1b1d21")
	s.border_color = LINE
	s.set_border_width_all(2)
	s.set_corner_radius_all(100)
	draw_style_box(s, body)
	draw_line(at + Vector2(159, 8), at + Vector2(159, -14), Color(LINE, 0.5), 5.0, true)
	_cap(Rect2(at + Vector2(60, 40), Vector2(74, 128)), Keys.ATTACK, false)
	_cap(Rect2(at + Vector2(184, 40), Vector2(74, 128)), Keys.AIM, false)
	_cap(Rect2(at + Vector2(138, 40), Vector2(42, 70)), Keys.WHEEL, false)
	_cap(Rect2(at + Vector2(138, 114), Vector2(42, 54)), -MOUSE_BUTTON_MIDDLE, false)
	_cap(Rect2(at + Vector2(14, 190), Vector2(72, 54)), -MOUSE_BUTTON_XBUTTON2, false)
	_cap(Rect2(at + Vector2(14, 250), Vector2(72, 54)), -MOUSE_BUTTON_XBUTTON1, false)


func _legend(at: Vector2) -> void:
	for t: Array in TINTS:
		draw_circle(at + Vector2(6, -5), 5.0, TINT[t[0]])
		text(at + Vector2(18, 0), t[1], 14, DIM)
		at.x += wide(t[1], 14) + 44.0


## 아래쪽: 마우스를 올린 글쇠가 하는 일, 옮기는 중이면 그 안내
func _strip(r: Rect2) -> void:
	box(r, Color(0, 0, 0, 0.25), 8, LINE)
	var k := picked if picked != 0 else _over
	var mid := r.position + Vector2(24, 0)
	if _said_t > 0.0:
		text(mid + Vector2(0, r.size.y * 0.5 + 8), _said, 21, Color(GOLD, minf(1.0, _said_t)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 48)
		return
	if k == 0 or not JOBS.has(Keys.job(k)):
		var s := "키를 누르고, 옮길 키를 누르면 서로 바뀐다"
		if k != 0:
			s = "숫자와 화살표는 창에서 고를 때 쓴다" if Keys.fixed(k) else "비어 있는 키"
		text(mid + Vector2(0, r.size.y * 0.5 + 6), s, 17, DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 48)
		return
	var what := Keys.job(k)
	var job: Array = JOBS[what]
	var key_box := Rect2(r.position + Vector2(20, (r.size.y - 84) * 0.5), Vector2(maxf(84.0, wide(Keys.name(k), 20) + 28.0), 84))
	box(key_box, Color("23262b").lerp(TINT[job[0]], 0.4), 9, TINT[job[0]])
	text(key_box.position + Vector2(0, 26), Keys.name(k), 18, INK, HORIZONTAL_ALIGNMENT_CENTER, key_box.size.x)
	Glyphs.draw(self, job[1], Rect2(key_box.position + Vector2(key_box.size.x * 0.5 - 21, 36), Vector2(42, 42)), INK)
	var x := key_box.end.x + 24.0
	if picked != 0:
		text(Vector2(x, r.get_center().y - 6), "옮길 키를 누른다", 21, Color("fff3d0"))
		text(Vector2(x, r.get_center().y + 22), "그림에서 골라도 된다. Esc로 그만둔다.", 15, DIM)
		return
	var rows: Array = []
	if job[2].has("all"):
		rows.append(["", job[2]["all"]])
	for m: Array in MODES:
		if job[2].has(m[0]):
			rows.append([m[1], job[2][m[0]]])
	var y := r.get_center().y - rows.size() * 14.0 + 20.0
	for row: Array in rows:
		var w := 0.0
		if row[0] != "":
			text(Vector2(x, y), row[0], 15, GOLD)
			w = 70.0
		text(Vector2(x + w, y), row[1][1], 16, INK)
		y += 28.0


const SHOW := Rect2(410, 108, 896, 504)

func _draw_how() -> void:
	var y := 108.0
	for g: Array in _pages(tab):
		text(Vector2(24, y + 14), g[0], 14, GOLD)
		y += 20.0
		var i := 0
		for l: Array in g[1]:
			var r := Rect2(22 + (i % 2) * 184.0, y, 178, 34)
			var on: bool = l[0] == lesson
			var over := r.has_point(get_local_mouse_position())
			box(r, Color(GOLD, 0.24) if on else Color(1, 1, 1, 0.09 if over else 0.04), 6, Color(GOLD, 0.8) if on else LINE)
			Glyphs.draw(self, l[2], Rect2(r.position + Vector2(8, 4), Vector2(26, 26)), INK if on or over else DIM)
			var px := 15
			while px > 11 and wide(l[1], px) > r.size.x - 48.0:
				px -= 1
			text(r.position + Vector2(42, 23), l[1], px, INK if on or over else DIM)
			_hot.append([r, show_lesson.bind(l[0])])
			i += 1
			if i % 2 == 0:
				y += 38.0
		y += 38.0 if i % 2 == 1 else 0.0
		y += 6.0
	var l := find(lesson)
	box(SHOW.grow(3), Color(0, 0, 0, 0.6), 6, LINE)
	_film.position = SHOW.position
	_film.size = SHOW.size
	if not _film.visible:
		Glyphs.draw(self, l[2], Rect2(SHOW.get_center() - Vector2(70, 70), Vector2(140, 140)), Color(INK, 0.4))
	# 쓰는 글쇠: 바꿨으면 바꾼 글쇠로 나와요
	var x := SHOW.position.x
	var ky := SHOW.end.y + 20.0
	for what: int in l[3]:
		var k := Keys.key(what)
		var w := maxf(40.0, wide(Keys.name(k), 16) + 24.0)
		var tint: Color = TINT[JOBS[what][0]]
		box(Rect2(x, ky + 3, w, 38), Color(0, 0, 0, 0.4), 7)
		box(Rect2(x, ky, w, 38), Color("23262b").lerp(tint, 0.38), 7, Color(tint, 0.85))
		text(Vector2(x, ky + 25), Keys.name(k), 16, INK, HORIZONTAL_ALIGNMENT_CENTER, w)
		x += w + 8.0
	var ty := ky + 72.0
	var px := 17
	for s: String in l[4]:
		while px > 13 and wide(s, px) > SHOW.size.x:
			px -= 1
	for s: String in l[4]:
		text(Vector2(SHOW.position.x, ty), s, px, INK)
		ty += 28.0
