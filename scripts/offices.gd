class_name Offices
extends RefCounted
## 시청, 법원, 은행, 주차 빌딩 (어느 도시에 있는지는 amenity.gd). 하는 일은 deeds.gd.
##   hall     도시의 얼굴이라 성격(Themes.TOWN)마다 따로 지었어요. 같은 성격의 작은 도시는 더 작고 탑이 한쪽에 치우쳐 있어요.
##            안은 어디나 같은 짜임: 로비 → 왼쪽 민원실, 오른쪽 시장실, 뒤쪽 가운데 의회 회의장, 뒤쪽 왼쪽 도시 계획실(모형과 지도)
##   court    네 가지: 돌기둥 신전, 뜬 지붕의 유리 법정, 기와 관아, 벽돌 재판소
##   bank     다섯 가지. 안쪽에 금고실이 있어요
##   carpark  층층이 뚫린 주차 빌딩. 헤이즐턴의 것은 반이 무너졌어요

const SIGNS := {
	"am_hall_0": "그레이하버 시청", "am_hall_1": "애쉬포드 시청", "am_hall_2": "밀브룩 시청", "am_hall_3": "아이언턴 시청", "am_hall_4": "파인릿지 시청", "am_hall_5": "레드필드 시청",
	"am_hall_6": "노스게이트 시청", "am_hall_7": "스톤크릭 시청", "am_hall_8": "메이플턴 시청", "am_hall_9": "포그헤이븐 시청", "am_hall_10": "샌디코브 시청", "am_hall_11": "웨스트엔드 시청",
	"am_hall_12": "레이크뷰 시청", "am_hall_13": "올드밀 시청", "am_hall_14": "브라이어 시청", "am_hall_15": "콜드워터 시청", "am_hall_16": "하츠빌 시청", "am_hall_17": "던모어 시청",
	"am_hall_18": "엘름허스트 시청", "am_hall_19": "폭스런 시청", "am_hall_20": "글렌데일 시청", "am_hall_21": "헤이즐턴 시청",
	"am_court": "법원", "am_court_long": "지방 법원", "am_bank_0": "은행나무 은행", "am_bank_1": "돌고래 은행", "am_bank_2": "황금열쇠 은행", "am_bank_3": "첫눈 은행", "am_bank_4": "사슴 은행",
	"am_park": "주차 빌딩", "am_park_in": "입구", "am_park_full": "만차",
}
const HALL := Rect2i(12, 15, 46, 28)            # 시청의 몸통
const LAW := Rect2i(13, 16, 44, 28)             # 법원의 몸통
const VAULT := Rect2i(16, 14, 30, 24)           # 은행의 몸통
const DECKS := Rect2i(9, 11, 50, 36)            # 주차 빌딩의 몸통
const MONEY := [["2f6a4a", "f0e0a0"], ["1f5a86", "eef4f6"], ["8a6a1c", "fff0c0"], ["3f4a6a", "eef2fa"], ["7a4a2c", "f6e8d0"]]
const NOTES_HALL: Array[String] = [
	"시장의 책상 위 메모\n\n발표문 1안: 걱정하지 마십시오.\n2안: 침착하십시오.\n3안: 문을 잠그십시오.\n4안에는 줄이 그어져 있다. 미안합니다.",
	"의회 회의록의 마지막 쪽\n\n안건 1. 다리를 막을 것인가. 찬성 6, 반대 6.\n안건 2. 의장이 한 표를 더 던진다.\n의장석이 비어 있어 회의를 미룬다.",
	"민원 접수증\n\n내용: 옆집에서 사흘째 문 긁는 소리가 남.\n처리: 담당자 방문 예정.\n그 밑에 다른 글씨: 담당자도 긁기 시작함.",
	"도시 계획실의 벽에 붙은 쪽지\n\n모형에 꽂힌 빨간 핀은 막힌 길, 파란 핀은 물.\n까만 핀은 묻지 말 것.\n까만 핀이 제일 많다.",
	"번호표 한 뭉치\n\n대기 인원 412명.\n현재 번호 37번.\n37번 손님은 아직 창구 앞에 있다.",
]
const NOTES_COURT: Array[String] = [
	"판결문 초안\n\n주문. 피고인을 징역 6년에 처한다.\n\n여백에 연필로 적혀 있다.\n감옥 문이 열렸다고 한다. 그럼 이 6년은 누구 것인가.",
	"배심원 대기실의 낙서\n\n열두 명이 들어왔다.\n열한 명이 유죄라고 했다.\n한 명은 말이 없더니 옆 사람을 물었다.",
	"증거물 꼬리표\n\n제14호. 피 묻은 야구 방망이.\n빌려 감. 돌려놓을 수 있으면 돌려놓겠음.\n서기 백.",
]
const NOTES_BANK: Array[String] = [
	"지점장의 쪽지\n\n금고는 닫아 두었다. 비밀번호는 내 머릿속에 있다.\n내 머리는 지금 2층에서 유리문에 부딪히고 있다.",
	"인출 신청서\n\n금액: 전부.\n사유: 전부.",
	"경비 일지\n\n강도 셋이 들어왔다. 돈은 그냥 두고 물통만 들고 나갔다.\n그제야 이 일이 진짜라는 걸 알았다.",
	"대여 금고 안내문\n\n고객님의 소중한 것을 백 년 동안 지켜 드립니다.\n\n올해로 백한 해째다.",
]
const NOTES_PARK: Array[String] = [
	"주차권\n\n들어온 때: 토요일 오전 9시 12분.\n나간 때: \n\n뒷면에 적혀 있다. 4층에 사람 있어요. 올라오지 마세요. 진짜로.",
	"정산소의 메모\n\n차단기를 올려 뒀다. 요금은 됐다.\n그래도 다들 엉켜서 한 대도 못 나갔다.",
	"기둥에 붙은 종이\n\n은색 해치백 주인님, 전조등 켜져 있어요.\n\n그 밑에: 이제 꺼졌어요.",
]


static func book(one: Dictionary) -> Dictionary:
	match String(one["kind"]):
		"hall": return _hall(one)
		"court": return _court(one)
		"bank": return _bank(one)
	return _carpark(one)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(one["kind"]):
		"hall": _lay_hall(s, rng, one)
		"court": _lay_court(s, rng, one)
		"bank": _lay_bank(s, rng, one)
		"carpark": _lay_carpark(s, rng, one)


## 같은 성격의 도시들 가운데 작은 쪽
static func lesser(one: Dictionary) -> bool:
	return one["name"] in ["던모어", "엘름허스트", "폭스런", "글렌데일", "헤이즐턴", "하츠빌"]


# ---------------------------------------------------------------- 시청

static func _hall(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	out["floors"].append_array([[Rect2i(7, 43, 57, 14), Airport.LOT], [HALL, Stations.MARBLE], [Rect2i(9, 3, 14, 9), Airport.GRASS], [Rect2i(46, 3, 15, 9), Airport.GRASS]])
	out["walls"].append_array([Rect2i(13, 28, 44, 1), Rect2i(23, 16, 1, 12), Rect2i(46, 16, 1, 12), Rect2i(27, 29, 1, 13), Rect2i(44, 29, 1, 13)])
	out["doors"].append_array([Rect2i(32, 15, 6, 1), Rect2i(23, 21, 1, 3), Rect2i(46, 21, 1, 3), Rect2i(33, 28, 4, 1), Rect2i(17, 28, 3, 1), Rect2i(49, 28, 3, 1), Rect2i(27, 36, 1, 2), Rect2i(34, 42, 3, 1)])
	for i in 9:
		out["marks"].append([12.0 + i * 5.2, 48.0, 0.16, 7.0, Airport.WHITE])
	_raise(one, out, k)
	Amenity.word(out, "am_hall_%d" % one["look"], 35.0, HALL.position.y, 128.0, 15.0, Color(k[7] if Color(k[7]).get_luminance() < 0.6 else k[3][0]).darkened(0.25).to_html(false))
	return Amenity.keep(out)


## 시청의 겉모습: 성격마다 다르게 쌓아요
static func _raise(one: Dictionary, out: Dictionary, k: Array) -> void:
	var b: Array = out["blocks"]
	var body := {"r": HALL, "z": 170.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "d8d0bc"}
	var add := func(more: Dictionary) -> void: b.append(body.merged(more, true))
	var on := func(x: int, y: int, w: int, h: int, more: Dictionary) -> void: b.append(body.merged({"r": Rect2i(x, y, w, h), "over": true}, true).merged(more, true))
	var porch := func(x: int, w: int, more: Dictionary) -> void: b.append({"r": Rect2i(x, 9, w, 6), "z": 150.0, "lift": 20.0, "roof": "flat", "rise": 0.0, "step": Vector2i(maxi(4, w / 5), 5), "post": k[6], "stout": true, "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]}.merged(more, true))
	var less := lesser(one)
	var kk := 0.72 if less else 1.0
	var x := 14 if less else 31                 # 탑이 서는 자리
	match Amenity.mood(one):
		"glass":                                # 접시 같은 의회당을 감싼 높이가 다른 두 유리판
			add.call({"z": 150.0, "top": "flat", "skin": "glassband"})
			on.call(24, 19, 22, 18, {"z": 210.0, "roof": "dome", "rise": 110.0, "top": "lead", "tint": "dfe6ea", "skin": "ribs2", "tone": ["eef2f4", "c4ced4"]})
			on.call(13, 16, 8, 26, {"z": 940.0, "skin": "glassband"})
			on.call(49, 16, 8, 26, {"z": 690.0, "skin": "glassband"})
			on.call(15, 18, 4, 22, {"z": 980.0, "skin": "ribs2"})
			porch.call(23, 24, {"z": 132.0})
			Civic._flag(out, Rect2i(15, 18, 4, 22), 976.0, "2f5a9a", 150.0)
		"magic":                                # 동화책의 시청: 분홍 뾰족탑 넷과 별 달린 시계탑
			add.call({"z": 180.0, "roof": "gable_u", "rise": 130.0, "tint": "4a6ab8"})
			for e: Array in [[12, 15], [51, 15], [51, 36], [12, 36]]:
				on.call(e[0], e[1], 7, 7, {"z": 310.0, "roof": "spire", "rise": 190.0, "skin": "tower", "tint": "d86a9a", "tone": ["f4e0e4", "5a4a78"]})
			on.call(30, 15, 10, 10, {"z": 520.0, "roof": "spire", "rise": 270.0, "skin": "tower", "tint": "4a6ab8", "tone": ["f4e8dc", "5a4a78"]})
			Civic._clock(out, Rect2i(30, 15, 10, 10), 456.0)
			Civic._flag(out, Rect2i(30, 15, 10, 10), 784.0, "e8b030", 60.0)
		"canal":                                # 물가에 나란한 계단 박공과 가느다란 종탑
			add.call({"z": 230.0, "roof": "saw_v", "n": 3, "rise": 190.0, "skin": "great"})
			on.call(47, 17, 7, 7, {"z": 640.0, "roof": "spire", "rise": 210.0, "skin": "tower"})
			Civic._clock(out, Rect2i(47, 17, 7, 7), 580.0)
			porch.call(26, 18, {"roof": "gable_v", "rise": 60.0})
		"rust":                                 # 콘크리트 덩어리를 어긋나게 얹은 요새
			add.call({"z": 190.0 * kk + 20.0})
			on.call(16, 20, 38, 16, {"z": 560.0 * kk})
			on.call(20, 16, 7, 24, {"z": 660.0 * kk, "skin": "ribs2"})
			if not less:
				on.call(44, 16, 7, 24, {"z": 610.0, "skin": "ribs2"})
				on.call(30, 18, 11, 20, {"z": 420.0})
			porch.call(20, 30, {"z": 210.0 * kk + 10.0, "lift": 84.0, "tone": [k[3][0], "6a665e"], "post": "8a867c"})
		"garden":                               # 층마다 나무를 심은 언덕과 유리 온실 돔
			add.call({"z": 150.0, "roof": "sweep_u", "rise": 90.0, "top": "green"})
			on.call(13, 17, 13, 24, {"z": 330.0, "top": "green"})
			on.call(44, 17, 13, 24, {"z": 430.0, "top": "green"})
			on.call(47, 20, 7, 18, {"z": 560.0, "top": "green"})
			on.call(26, 19, 18, 18, {"z": 210.0, "roof": "dome", "rise": 170.0, "top": "glass", "skin": "timber"})
			porch.call(25, 20, {"top": "green", "roof": "arch_u", "rise": 40.0})
		"neon":                                 # 금빛 피라미드를 인 계단 탑
			add.call({"z": 200.0, "skin": "deco", "tone": ["2a2630", "d8a83a"]})
			on.call(17, 18, 36, 22, {"z": 390.0, "skin": "deco", "tone": ["2a2630", "d8a83a"]})
			on.call(23, 20, 24, 18, {"z": 610.0, "skin": "deco", "tone": ["2a2630", "c84a8a"]})
			on.call(28, 22, 14, 14, {"z": 800.0, "roof": "spire", "rise": 230.0, "top": "gold", "tint": "e0b040", "skin": "deco", "tone": ["2a2630", "d8a83a"]})
			Civic._flag(out, Rect2i(28, 22, 14, 14), 1024.0, "e84a9a", 90.0)
			porch.call(25, 20, {"roof": "fly_u", "rise": 70.0, "z": 150.0})
		"hanok":                                # 큰 대청 하나와 앞의 문루. 노스게이트는 두 겹 지붕에 양옆의 별당까지
			add.call({"z": 180.0, "roof": "giwa", "rise": 190.0 * kk})
			if not less:
				on.call(19, 20, 32, 18, {"z": 360.0, "roof": "giwa", "rise": 170.0})
			porch.call(26, 18, {"z": 166.0, "roof": "giwa", "rise": 96.0, "post": "9a3a2a"})
			for q: Rect2i in [Rect2i(9, 45, 14, 9), Rect2i(47, 45, 14, 9)] if not less else [Rect2i(47, 45, 14, 9)]:
				b.append({"r": q, "z": 150.0, "lift": 14.0, "roof": "giwa", "rise": 100.0, "step": Vector2i(12, 7), "post": "9a3a2a", "stout": true, "top": "giwa", "tint": k[5], "trim": k[6], "skin": "edge", "tone": ["2f7a6a", "b8402a"]})
		"jazz":                                 # 초록 구리의 다락 지붕과 가운데 시계탑
			add.call({"z": 260.0, "roof": "mansard", "rise": 100.0, "skin": "palace", "top": "copper"})
			for e: Array in [[12, 15], [48, 15]]:
				on.call(e[0], e[1], 10, 12, {"z": 300.0, "roof": "mansard", "rise": 130.0, "skin": "palace", "top": "copper"})
			on.call(30, 15, 10, 12, {"z": 540.0, "roof": "dome", "rise": 130.0, "skin": "deco", "top": "copper"})
			Civic._clock(out, Rect2i(30, 15, 10, 12), 470.0)
			Civic._flag(out, Rect2i(30, 15, 10, 12), 664.0, "7a2430", 90.0)
		"campus":                               # 둥근 지붕을 인 신전. 던모어는 돔 없이 시계탑
			add.call({"z": 220.0, "roof": "hip", "rise": 60.0, "skin": "palace"})
			porch.call(26, 18, {"z": 214.0, "roof": "gable_v", "rise": 84.0, "skin": "edge", "tone": ["ece6d8", "b0a890"], "step": Vector2i(4, 5)})
			if less:
				on.call(14, 16, 9, 9, {"z": 430.0, "roof": "hip", "rise": 90.0, "skin": "gothic"})
				Civic._clock(out, Rect2i(14, 16, 9, 9), 370.0)
			else:
				on.call(25, 20, 20, 18, {"z": 340.0, "skin": "arcade", "tone": ["ece6d8", "2f3a40"]})
				on.call(27, 21, 16, 16, {"z": 370.0, "roof": "dome", "rise": 190.0, "top": "gold", "tint": "d8b45a", "skin": "edge", "tone": ["ece6d8", "2f3a40"]})
				on.call(33, 27, 4, 4, {"z": 590.0, "roof": "spire", "rise": 60.0, "skin": "ribs2", "tone": ["ece6d8", "c0b8a0"]})
		"harbor":                               # 돛처럼 부푼 하얀 지붕들과 등대 탑
			add.call({"z": 160.0, "roof": "vault_v", "n": 3, "rise": 170.0, "top": "lead", "tint": "eef2f2"})
			on.call(48, 18, 9, 9, {"z": 640.0, "roof": "dome", "rise": 70.0, "skin": "ribs2", "tone": ["f4f4f0", "c8322a"], "top": "copper", "tint": "c8322a"})
			on.call(47, 17, 11, 11, {"z": 260.0, "skin": "grid"})
			on.call(48, 18, 9, 9, {"z": 640.0, "roof": "dome", "rise": 70.0, "skin": "ribs2", "tone": ["f4f4f0", "c8322a"], "tint": "c8322a"})
			porch.call(20, 24, {"roof": "wave_u", "rise": 40.0})
		"diner":                                # 볕 바랜 회벽과 종 달린 앞벽, 붉은 기와
			add.call({"z": 160.0, "roof": "hip", "rise": 70.0, "top": "tile", "tint": "c06a48", "skin": "arcade", "tone": ["f6e4c8", "3a7a86"]})
			on.call(26, 15, 18, 3, {"z": 300.0, "roof": "arch_u", "rise": 60.0, "skin": "plaster2"})
			on.call(13, 16, 8, 8, {"z": 440.0, "roof": "dome", "rise": 70.0, "top": "tile", "tint": "3a8a96", "skin": "tower", "tone": ["f6e4c8", "3a5a66"]})
			porch.call(12, 46, {"z": 126.0, "top": "tile", "tint": "c06a48", "skin": "arcade", "step": Vector2i(5, 5)})
		"western":                              # 높은 앞벽과 긴 마루, 지붕 위의 종루
			add.call({"z": 150.0, "roof": "gable_u", "rise": 80.0})
			on.call(12, 15, 46, 2, {"z": 236.0 * (0.9 if less else 1.0)})
			on.call(x - 4, 15, 16, 2, {"z": 290.0 * (0.9 if less else 1.0), "roof": "arch_u", "rise": 30.0})
			on.call(x, 22, 8, 8, {"z": 400.0 * kk + 30.0, "roof": "hip", "rise": 90.0, "skin": "planks"})
			Civic._clock(out, Rect2i(x, 22, 8, 8), 350.0 * kk + 30.0)
			porch.call(12, 46, {"z": 116.0, "tint": "7a5a40", "step": Vector2i(5, 5)})
		"clap":                                 # 하얀 널집과 뾰족한 첨탑
			add.call({"z": 170.0, "roof": "gable_u", "rise": 110.0})
			on.call(x - 3, 15, 14, 8, {"z": 220.0, "roof": "gable_v", "rise": 90.0})
			on.call(x, 17, 8, 8, {"z": 400.0 * (0.85 if less else 1.0), "skin": "planks"})
			on.call(x + 1, 18, 6, 6, {"z": 470.0 * (0.85 if less else 1.0), "roof": "spire", "rise": 230.0 * kk, "skin": "arcade", "tone": ["f4f6f4", "2f4454"]})
			Civic._clock(out, Rect2i(x, 17, 8, 8), 350.0 * (0.85 if less else 1.0))
			porch.call(x - 5, 18, {"z": 140.0, "roof": "gable_v", "rise": 50.0} if not less else {"z": 130.0})
		"alpine":                               # 나무를 엇댄 벽에 가파른 지붕
			add.call({"z": 190.0, "roof": "gable_u", "rise": 200.0 * (0.8 if less else 1.0)})
			for e: int in [15, 46] if not less else [44]:
				on.call(e, 15, 10, 14, {"z": 220.0, "roof": "gable_v", "rise": 150.0})
			on.call(x, 15, 8, 8, {"z": 470.0 * (0.85 if less else 1.0), "roof": "spire", "rise": 210.0, "skin": "timberframe"})
			Civic._clock(out, Rect2i(x, 15, 8, 8), 410.0 * (0.85 if less else 1.0))
		"farm":                                 # 빨간 헛간 같은 시청과 곡식 탑
			add.call({"z": 160.0, "roof": "mansard", "rise": 140.0})
			on.call(28, 15, 14, 10, {"z": 230.0, "roof": "gable_v", "rise": 100.0})
			on.call(47, 18, 9, 9, {"z": 430.0, "roof": "dome", "rise": 80.0, "top": "tin", "tint": "c4cacc", "skin": "ribs2", "tone": ["d8dcda", "b4babc"]})
			Civic._flag(out, Rect2i(28, 15, 14, 10), 326.0, "3a7a3a", 60.0)
		"spa":                                  # 긴 회랑과 유리 돔, 김이 오르는 못
			add.call({"z": 150.0, "roof": "hip", "rise": 60.0, "skin": "arcade", "tone": ["e4e8e0", "3f6a6a"]})
			on.call(25, 19, 20, 18, {"z": 240.0, "roof": "dome", "rise": 130.0, "top": "glass", "skin": "arcade", "tone": ["e4e8e0", "3f6a6a"]})
			porch.call(12, 46, {"z": 128.0, "roof": "arch_v", "rise": 36.0, "top": "glass", "step": Vector2i(5, 5)})
			out["floors"].append_array([[Rect2i(10, 4, 12, 7), Harbor.WATER], [Rect2i(47, 4, 13, 7), Harbor.WATER]])


static func _lay_hall(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var m := Amenity.mood(one)
	# 앞마당
	for u: int in [8, 60]:
		Airport._put_as(s, one, "flagpole", u, 13, Vector2i(2, 2))
	if m != "spa":
		Amenity.put(s, one, {"glass": "pzorb", "magic": "pzrock", "rust": "pzgear", "neon": "pzneon", "hanok": "pzlotus", "harbor": "anchormark", "garden": "supertree", "western": "wagon", "farm": "hayround"}.get(m, "founder"), 11, 3)
		Amenity.put(s, one, {"glass": "pzbed0", "hanok": "haetae", "campus": "readstatue", "jazz": "generalstatue", "rust": "generalstatue", "farm": "pumpkins"}.get(m, "pzbed1"), 50, 4)
	for u: int in [13, 51]:
		Amenity.put(s, one, "pzbench", u, 1)
	for i in 5:                                 # 청사를 지키려던 흔적
		Airport._drop(s, one, ["sand", "jersey", "sand", "tent", "jersey"][i], [30, 33, 38, 28, 41][i], 4 + i % 2)
	Airport._car(s, rng, one, "police", 40, 3.4, Vector2(1, 0.2), 0.7)
	# 로비와 양옆
	Amenity.put(s, one, "frontdesk", 31, 24)
	Amenity.put(s, one, "queue", 26, 18)
	for v: int in [18, 24]:
		Amenity.put(s, one, "gateseat", 39, v)
	Amenity.put(s, one, "tellerdesk", 14, 25)
	Amenity.put(s, one, "filewall", 14, 17)
	Amenity.put(s, one, "gateseat", 15, 21)
	Amenity.put(s, one, "bookstack", 49, 16)
	Amenity.put(s, one, "searchtable", 50, 22)
	Amenity.put(s, one, "flagset", 54, 20)
	# 의회와 계획실, 문서고
	Amenity.put(s, one, "councildesk", 29, 30)
	for u: int in [30, 37]:
		Amenity.put(s, one, "pew", u, 39)
	Amenity.put(s, one, "mapmodel", 16, 33)
	Amenity.put(s, one, "chalkboard", 15, 41)
	for v: int in [32, 35, 38]:
		Amenity.put(s, one, "filewall", 47, v)
	Amenity.piles(s, one, [[52, 25, {"money": 40, "soju": 1}], [20, 25, {"journal": 1, "battery": 1}], [54, 40, {"bandage": 2, "can": 2}], [24, 40, {"water": 3, "ramen": 2}], [35, 26, {"lighter": 1}], [41, 40, {"painkiller": 1}]])
	Amenity.note(s, one, 48, 24, NOTES_HALL, 0)
	Amenity.note(s, one, 36, 37, NOTES_HALL, 1)
	Amenity.note(s, one, 21, 31, NOTES_HALL, 2)
	for i in 5:
		Airport._car(s, rng, one, ["any", "van", "police", "any", "bus"][i], [14.6, 25.0, 35.4, 45.8, 56][i], 51, Vector2(0, -1), 0.4)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 20, ["trash", "blood", "trash", "luggage"])
	Amenity.foes(s, rng, one, Rect2i(10, 2, 50, 12), 8)
	Amenity.foes(s, rng, one, Rect2i(14, 17, 42, 24), 11, 0.5)


# ---------------------------------------------------------------- 법원

static func court_form(one: Dictionary) -> int:
	return {"glass": 1, "harbor": 1, "neon": 1, "hanok": 2, "western": 3, "rust": 3, "canal": 3}.get(Amenity.mood(one), 0)


static func _court(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	var b: Array = out["blocks"]
	out["floors"].append_array([[Rect2i(7, 44, 57, 13), Airport.LOT], [LAW, Stations.MARBLE], [Rect2i(9, 2, 12, 9), Airport.GRASS], [Rect2i(49, 2, 12, 9), Airport.GRASS]])
	# 로비를 지나 큰 법정, 왼쪽 작은 법정, 오른쪽 구치감과 증거물 보관실
	out["walls"].append_array([Rect2i(14, 24, 42, 1), Rect2i(24, 25, 1, 18), Rect2i(46, 25, 1, 18), Rect2i(47, 34, 9, 1)])
	out["doors"].append_array([Rect2i(31, 16, 8, 1), Rect2i(33, 24, 4, 1), Rect2i(18, 24, 2, 1), Rect2i(50, 24, 2, 1), Rect2i(46, 31, 1, 2), Rect2i(24, 38, 1, 2), Rect2i(50, 34, 2, 1), Rect2i(52, 43, 3, 1)])
	var body := {"r": LAW, "z": 210.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "c8b898"}
	var stone := {"skin": "palace", "tone": ["e4decc", "2f3a40"], "trim": "f4f0e2"}
	match court_form(one):
		0:                                      # 돌기둥이 늘어선 신전
			b.append(body.merged({"z": 236.0, "roof": "hip", "rise": 40.0}, true).merged(stone, true))
			b.append({"r": Rect2i(17, 8, 36, 8), "z": 250.0, "lift": 40.0, "roof": "gable_v", "rise": 96.0, "step": Vector2i(5, 7), "post": "f0eada", "stout": true, "top": k[4], "tint": k[5], "trim": "f4f0e2", "skin": "edge", "tone": ["e4decc", "b8b09a"]})
			if not lesser(one):
				b.append(body.merged({"r": Rect2i(26, 22, 18, 16), "z": 300.0, "roof": "dome", "rise": 90.0, "top": "copper", "tint": "7aa08c", "over": true}, true).merged(stone, true))
		1:                                      # 넓게 뜬 지붕 아래의 유리 상자
			b.append(body.merged({"z": 270.0, "skin": "glassband"}, true))
			b.append(body.merged({"r": Rect2i(19, 22, 32, 18), "z": 380.0, "skin": "ribs2", "tone": [Color(k[3][0]).lightened(0.1).to_html(false), Color(k[3][0]).darkened(0.25).to_html(false)], "over": true}, true))
			b.append({"r": Rect2i(10, 7, 50, 9), "z": 292.0, "lift": 22.0, "roof": "flat", "rise": 0.0, "step": Vector2i(9, 7), "post": k[6], "stout": true, "top": "flat", "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]})
		2:                                      # 기와를 인 관아
			b.append(body.merged({"z": 176.0, "roof": "giwa", "rise": 150.0}, true))
			b.append(body.merged({"r": Rect2i(25, 19, 20, 16), "z": 320.0, "roof": "giwa", "rise": 130.0, "over": true}, true))
			b.append({"r": Rect2i(13, 10, 44, 6), "z": 140.0, "lift": 14.0, "roof": "giwa", "rise": 60.0, "step": Vector2i(6, 5), "post": "8a3a2a", "stout": true, "top": "giwa", "tint": k[5], "trim": k[6], "skin": "edge", "tone": ["2f7a6a", "b8402a"]})
		3:                                      # 벽돌 아치와 한쪽에 치우친 네모난 탑
			b.append(body.merged({"z": 220.0, "roof": "hip", "rise": 110.0, "skin": "arcade" if Amenity.mood(one) != "canal" else "gothic", "tone": ["9a5a44", "2c3438"]}, true))
			b.append(body.merged({"r": Rect2i(13, 16, 10, 10), "z": 470.0, "roof": "hip", "rise": 130.0, "skin": "gothic", "tone": ["9a5a44", "2c3438"], "over": true}, true))
			b.append(body.merged({"r": Rect2i(29, 16, 12, 9), "z": 260.0, "roof": "gable_v", "rise": 110.0, "skin": "gothic", "tone": ["9a5a44", "2c3438"], "over": true}, true))
			Civic._clock(out, Rect2i(13, 16, 10, 10), 410.0)
	Amenity.word(out, "am_court_long" if int(one["look"]) < 10 else "am_court", 35.0, [8.0, 7.0, 16.0, 16.0][court_form(one)], [231.0, 281.0, 178.0, 178.0][court_form(one)], 11.0, "3a3226" if court_form(one) != 1 else k[7])
	for i in 9:
		out["marks"].append([12.0 + i * 5.2, 48.5, 0.16, 7.0, Airport.WHITE])
	return Amenity.keep(out)


static func _lay_court(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "scales", 13, 4)
	Amenity.put(s, one, "pzbed0", 52, 5)
	Airport._put_as(s, one, "flagpole", 22, 4, Vector2i(2, 2))
	for u: int in [30, 40]:
		Airport._drop(s, one, "jersey", u, 5)
	Airport._car(s, rng, one, "van", 45, 4, Vector2(1, -0.15), 0.6)
	# 로비: 금속 탐지문과 긴 의자
	Amenity.put(s, one, "detector", 32, 19)
	Amenity.put(s, one, "searchtable", 37, 19)
	Amenity.put(s, one, "frontdesk", 16, 19)
	for u: int in [43, 50]:
		Amenity.put(s, one, "gateseat", u, 19)
	# 큰 법정
	Amenity.put(s, one, "courtbench", 30, 38)
	Amenity.stand(s, one, "jurybox", 42, 30)
	for v: int in [27, 29, 31]:
		Amenity.put(s, one, "pew", 26, v)
		Amenity.put(s, one, "pew", 34, v)
	Amenity.put(s, one, "searchtable", 28, 35)
	Amenity.put(s, one, "searchtable", 36, 35)
	Amenity.put(s, one, "flagset", 27, 40)
	# 작은 법정, 구치감, 증거물
	Amenity.put(s, one, "searchtable", 17, 38)
	for v: int in [28, 31]:
		Amenity.put(s, one, "pew", 15, v)
	Amenity.put(s, one, "holdcage", 49, 26)
	Amenity.put(s, one, "filewall", 48, 41)
	Amenity.put(s, one, "partshelf", 48, 37)
	var proof: Array = [{"w:maul": 1}, {"w:hatchet": 1}, {"w:g17": 1}, {"w:crowbar": 1}]
	Amenity.piles(s, one, [[54, 38, proof[rng.randi_range(0, 3)], true], [48, 39, {"money": rng.randi_range(30, 120), "pick": 2}, true], [21, 41, {"journal": 1, "painkiller": 1}], [53, 32, {"bandage": 2}], [39, 41, {"water": 2}]])
	Amenity.note(s, one, 33, 36, NOTES_COURT, 0)
	Amenity.note(s, one, 20, 35, NOTES_COURT, 1)
	Amenity.note(s, one, 50, 40, NOTES_COURT, 2)
	for i in 4:
		Airport._car(s, rng, one, ["any", "police", "van", "any"][i], [14.6, 25.0, 40.6, 51.0][i], 52, Vector2(0, -1), 0.4)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 16)
	Amenity.foes(s, rng, one, Rect2i(10, 2, 50, 12), 5)
	Amenity.foes(s, rng, one, Rect2i(15, 18, 40, 24), 11, 0.5)


# ---------------------------------------------------------------- 은행

static func _bank(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	var no := (int(one["look"]) + int(one["n"]) * 2) % MONEY.size()
	var gold: Array = MONEY[no]
	var b: Array = out["blocks"]
	out["floors"].append_array([[Rect2i(47, 0, 17, 57), Airport.LOT], [Rect2i(7, 40, 57, 17), Airport.LOT], [VAULT, Stations.MARBLE], [Rect2i(9, 14, 5, 22), Airport.GRASS]])
	# 객장 → 창구 뒤 → 금고실과 대여 금고
	out["walls"].append_array([Rect2i(17, 28, 28, 1), Rect2i(31, 29, 1, 8), Rect2i(32, 32, 4, 1), Rect2i(41, 32, 4, 1)])
	out["doors"].append_array([Rect2i(28, 14, 5, 1), Rect2i(18, 28, 2, 1), Rect2i(38, 28, 3, 1), Rect2i(16, 32, 1, 2)])
	var body := {"r": VAULT, "z": 190.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "d4c8a8"}
	var on := func(r: Rect2i, more: Dictionary) -> void: b.append(body.merged({"r": r, "over": true}, true).merged(more, true))
	match Amenity.mood(one):
		"glass", "rust":
			b.append(body.merged({"z": 170.0, "skin": "glassband", "tone": ["d8dee0", gold[0]] if Amenity.mood(one) == "glass" else k[3]}, true))
			on.call(Rect2i(18, 16, 22, 18), {"z": 860.0 if Amenity.mood(one) == "glass" and int(one["n"]) == 0 else 520.0, "skin": "glassband" if Amenity.mood(one) == "glass" else "brutal"})
			on.call(Rect2i(21, 18, 16, 14), {"z": 930.0 if Amenity.mood(one) == "glass" and int(one["n"]) == 0 else 560.0, "skin": "ribs2", "tone": [gold[0], Color(gold[0]).darkened(0.2).to_html(false)]})
		"neon":
			b.append(body.merged({"z": 220.0, "skin": "deco", "tone": ["d8b04a", "4a3418"], "top": "gold", "tint": "e0b84a", "roof": "hip", "rise": 60.0}, true))
			on.call(Rect2i(24, 19, 14, 12), {"z": 460.0, "roof": "spire", "rise": 190.0, "skin": "deco", "tone": ["d8b04a", "4a3418"], "top": "gold", "tint": "e0b84a"})
		"hanok":
			b.append(body.merged({"z": 160.0, "roof": "giwa", "rise": 130.0}, true))
		"western":
			b.append(body.merged({"z": 150.0, "roof": "gable_v", "rise": 50.0}, true))
			on.call(Rect2i(16, 14, 30, 2), {"z": 250.0, "roof": "arch_u", "rise": 34.0})
		"clap", "alpine", "canal", "garden":
			b.append(body.merged({"z": 180.0}, true).merged(Schools.roof_of(k[0], 2), true))
			on.call(Rect2i(17, 15, 8, 8), {"z": 330.0, "roof": "hip", "rise": 90.0})
			Civic._clock(out, Rect2i(17, 15, 8, 8), 280.0)
		"diner", "harbor":
			b.append(body.merged({"z": 170.0, "roof": "vault_u", "n": 2, "rise": 60.0}, true))
			on.call(Rect2i(38, 15, 6, 6), {"z": 380.0, "skin": "ribs2", "tone": [gold[0], gold[1]]})
		_:                                      # 돌기둥을 세운 옛 은행
			b.append(body.merged({"z": 240.0, "roof": "hip", "rise": 40.0, "skin": "palace", "tone": ["e4dcc6", "2f3a40"]}, true))
	if Amenity.mood(one) in ["jazz", "campus", "magic"]:
		b.append({"r": Rect2i(20, 8, 22, 6), "z": 230.0, "lift": 34.0, "roof": "gable_v", "rise": 74.0, "step": Vector2i(4, 5), "post": "f0e8d4", "stout": true, "top": k[4], "tint": k[5], "trim": "f4eeda", "skin": "edge", "tone": ["e4dcc6", "b8ae94"]})
		Amenity.word(out, "am_bank_%d" % no, 31.0, 8.0, 212.0, 9.0, gold[0])
	else:
		b.append({"r": Rect2i(25, 10, 12, 4), "z": 122.0, "lift": 16.0, "roof": "flat", "rise": 0.0, "step": Vector2i(11, 3), "post": gold[1], "stout": true, "top": "flat", "tint": gold[0], "trim": gold[1], "skin": "edge", "tone": gold})
		Amenity.word(out, "am_bank_%d" % no, 31.0, 14.0, 142.0, 10.0, gold[0])
	Amenity.word(out, "am_bank_%d" % no, 46.0, 26.0, 142.0, 9.0, gold[0], "e")
	Amenity.word(out, "am_bank_%d" % no, 16.0, 26.0, 142.0, 9.0, gold[0], "w")
	if Amenity.mood(one) not in ["hanok", "canal"]:        # 차에 탄 채 돈을 찾던 자리
		b.append({"r": Rect2i(48, 22, 13, 10), "z": 140.0, "lift": 16.0, "roof": "flat", "rise": 0.0, "step": Vector2i(11, 8), "post": gold[1], "stout": true, "top": "flat", "tint": gold[0], "trim": gold[1], "skin": "edge", "tone": gold})
	for i in 8:
		out["marks"].append([13.0 + i * 5.4, 49.0, 0.16, 6.6, Airport.WHITE])
	return Amenity.keep(out)


static func _lay_bank(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "tellerdesk", 20, 24)
	Amenity.put(s, one, "tellerdesk", 30, 24)
	Amenity.put(s, one, "queue", 25, 18)
	for u: int in [18, 20, 42]:
		Amenity.put(s, one, "atm", u, 15)
	Amenity.put(s, one, "gateseat", 37, 18)
	Amenity.put(s, one, "airplanter", 18, 20)
	Amenity.put(s, one, "vaultdoor", 36, 32)
	Amenity.put(s, one, "depositwall", 18, 36)
	Amenity.put(s, one, "depositwall", 24, 36)
	Amenity.put(s, one, "searchtable", 21, 33)
	Amenity.put(s, one, "partshelf", 34, 36)
	for v: int in [24, 28]:
		Amenity.put(s, one, "atm", 53, v)
	Amenity.put(s, one, "pzbench", 11, 6)
	Amenity.put(s, one, "pzbed2", 40, 5)
	Airport._put_as(s, one, "flagpole", 20, 4, Vector2i(2, 2))
	Airport._trees(s, rng, one, Rect2i(9, 15, 5, 20), 0.12)
	Amenity.piles(s, one, [[19, 26, {"money": rng.randi_range(12, 40)}], [28, 30, {"journal": 1, "water": 1}], [29, 33, {"can": 2, "juice": 1}], [43, 20, {"painkiller": 1, "money": 8}]])
	Amenity.note(s, one, 24, 31, NOTES_BANK, 0)
	Amenity.note(s, one, 35, 22, NOTES_BANK, 1)
	Amenity.note(s, one, 42, 30, NOTES_BANK, 2)
	for i in 4:
		Airport._car(s, rng, one, ["any", "van", "any", "any"][i], [15.7, 31.9, 42.7, 51][i], [52.5, 52.5, 52.5, 27][i], Vector2(0, -1), 0.4)
	Airport._drop(s, one, "bodybag", 30, 12)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 14)
	Amenity.foes(s, rng, one, Rect2i(10, 2, 50, 12), 4)
	Amenity.foes(s, rng, one, Rect2i(18, 16, 26, 11), 6, 0.4)


# ---------------------------------------------------------------- 주차 빌딩

static func floors_of(one: Dictionary) -> int:
	return {"glass": 7, "neon": 6, "rust": 5, "magic": 5, "harbor": 5}.get(Amenity.mood(one), 4) - int(one["n"])


static func _carpark(one: Dictionary) -> Dictionary:
	var out := Amenity.blank()
	var k := Amenity.dress(one)
	var m := Amenity.mood(one)
	var b: Array = out["blocks"]
	var z := floors_of(one) * 92.0
	var paint: String = {"garden": "5a8a3c", "neon": "c83a8a", "magic": "e89ac0", "rust": "c8641e", "harbor": "2f7a9a", "jazz": "6f9a86", "campus": "8a3a2a"}.get(m, "2f5a9a")
	var body := {"r": DECKS, "z": z, "roof": "flat", "rise": 0.0, "top": "decks", "tint": "85888a", "trim": paint, "skin": "parkv" if m == "garden" else "park", "tone": ["b8b6ae" if m not in ["neon", "magic"] else ("3a3642" if m == "neon" else "f0dce4"), paint], "inner": "b4b2aa"}
	out["floors"].append_array([[DECKS, Stations.PLATFORM], [Rect2i(11, 27, 46, 5), Airport.ROAD], [Rect2i(17, 0, 7, 28), Airport.ROAD], [Rect2i(43, 0, 7, 28), Airport.ROAD]])
	out["doors"].append_array([Rect2i(17, 11, 6, 1), Rect2i(43, 11, 6, 1), Rect2i(30, 46, 6, 1), Rect2i(9, 28, 1, 3), Rect2i(58, 28, 1, 3)])
	if one["name"] == "헤이즐턴":                # 오른쪽 반이 주저앉았어요
		b.append(body.merged({"r": Rect2i(9, 11, 29, 36), "z": z}, true))
		b.append(body.merged({"r": Rect2i(38, 11, 21, 36), "z": 96.0, "skin": "burnt", "tone": ["8a867c", "3a3834"], "top": "rebar", "tint": "8a867c"}, true))
		b.append({"r": Rect2i(44, 20, 15, 18), "z": 0.0, "roof": "mound", "rise": 150.0, "top": "trash", "tint": "8f8b82", "trim": "7a766c", "skin": "edge", "tone": ["7a766c", "55524a"], "solid": true})
		out["doors"].append(Rect2i(38, 27, 1, 4))
		out["doors"].append(Rect2i(37, 27, 1, 4))
	else:
		b.append(body)
		b.append(body.merged({"r": Rect2i(29, 12, 9, 7), "z": z + 110.0, "skin": k[2] if m not in ["garden"] else "timber", "tone": k[3], "top": k[4], "tint": k[5], "over": true}, true).merged(Schools.roof_of(k[0], 1), true))     # 승강기 탑
		if m in ["glass", "neon", "harbor"]:    # 빙빙 도는 진입로 탑
			b.append(body.merged({"r": Rect2i(47, 34, 11, 12), "z": z + 46.0, "skin": "helix", "over": true}, true))
	for u: int in [16, 27, 38, 49]:
		for v: int in [17, 24, 34, 41]:
			if not (one["name"] == "헤이즐턴" and u > 36):
				out["posts"].append(Rect2i(u - (1 if u in [16] else 0), v, 1, 1))
	Amenity.word(out, "am_park", 33.5, 11.0, z - 40.0, 10.0, paint)
	if one["name"] != "헤이즐턴":
		Amenity.word(out, "am_park", 59.0, 28.0, z - 40.0, 9.0, paint, "e")
	Amenity.word(out, "am_park", 9.0, 28.0, z - 40.0, 9.0, paint, "w")
	Amenity.word(out, "am_park_in", 20.0, 11.0, 112.0, 3.0, "2f7a4a")
	Amenity.word(out, "am_park_full", 46.0, 11.0, 112.0, 3.0, "b8281c")
	for i in 14:
		if i not in [2, 3, 10, 11]:
			out["marks"].append([11.6 + i * 3.4, 13.0, 0.14, 6.0, Airport.WHITE])
		out["marks"].append([11.6 + i * 3.4, 38.5, 0.14, 6.5, Airport.WHITE])
	for u: float in [20.0, 46.0]:
		out["marks"].append_array([[u, 3.0, 0.24, 2.6, Airport.WHITE], [u - 0.5, 3.0 if u > 30.0 else 5.4, 1.2, 0.24, Airport.WHITE]])
	return Amenity.keep(out)


static func _lay_carpark(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "paybooth", 25, 8)
	Amenity.put(s, one, "ticketgate", 17, 9)
	Amenity.put(s, one, "ticketgate", 43, 9)
	Amenity.put(s, one, "bikerack", 52, 5)
	for i in 14:                                # 못 나간 차들
		if i not in [2, 3, 9, 10] and rng.randf() < 0.62:
			Airport._car(s, rng, one, "any", 13.3 + i * 3.4, 15.6, Vector2(0, -1), 0.35)
		if i != 6 and i != 7 and rng.randf() < 0.62:
			Airport._car(s, rng, one, "any", 13.3 + i * 3.4, 42, Vector2(0, 1), 0.35)
	for e: Array in [[20, 24, 0.2], [30, 29, 1.4], [46, 5, 0.1]]:      # 엉켜서 멈춘 줄
		Airport._car(s, rng, one, "any", e[0], e[1], Vector2(e[2], -1), 0.5)
	Amenity.piles(s, one, [[26, 21, {"battery": 1, "juice": 1}], [54, 23, {"part": 2, "scrap": 2}], [12, 34, {"can": 2, "water": 1}], [40, 35, {"tire": 1}], [31, 24, {"money": 14}]])
	Amenity.note(s, one, 28, 22, NOTES_PARK, 0)
	Amenity.note(s, one, 28, 9, NOTES_PARK, 1)
	for e: Array in [["cone", 35, 30], ["cone", 24, 30], ["trolley", 32, 22], ["mattress", 12, 24], ["bench", 33, 22], ["drum", 56, 24]]:
		if Traces.THINGS.has(e[0]):
			Airport._drop(s, one, e[0], e[1], e[2])
	Airport._trees(s, rng, one, Rect2i(9, 49, 50, 6), 0.08)
	Amenity.litter(s, rng, one, Rect2i(10, 1, 48, 45), 18)
	Amenity.foes(s, rng, one, Rect2i(11, 13, 46, 32), 13, 0.5)
