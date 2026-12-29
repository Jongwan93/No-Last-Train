class_name Utility
extends RefCounted
## 정수장, 하수처리장, 방송국, 송신탑, 요양원 (어느 도시에 있는지는 amenity.gd). 하는 일은 deeds.gd.
##   water   산이나 호수를 낀 도시의 바깥. 맑은 못과 둥근 침전지, 여과동, 물탱크 (3×2구역)
##   sewage  물가와 큰 도시의 바깥. 갈색 둥근 못, 알처럼 생긴 소화조, 폭기조 (3×2구역)
##   tv      네 도시뿐: 유리 방송 센터와 큰 탑, 네온 공개홀, 구리 지붕의 라디오 방송국, 대학의 작은 방송국
##   mast    산골과 외딴 마을의 산등성이에 선 붉고 흰 철탑 (1구역)
##   care    요양원: 가운데 뜰을 ㄷ자로 두른 낮은 집. 온천과 호수의 도시, 큰 도시에

const SIGNS := {
	"am_water": "정수장", "am_water_full": "상수도 정수장", "am_sewage": "하수처리장", "am_pump": "송수 펌프실", "am_control": "관제실",
	"am_tv_0": "그레이하버 방송 센터", "am_tv_5": "레드필드 공개홀", "am_tv_7": "스톤크릭 라디오", "am_tv_8": "메이플턴 교육 방송", "am_onair": "생방송", "am_studio": "1 스튜디오",
	"am_mast": "송신소", "am_care_0": "그레이하버 요양원", "am_care_2": "물가 요양원", "am_care_4": "솔숲 요양원", "am_care_6": "한마음 요양원", "am_care_7": "강변 요양원", "am_care_12": "호수 요양원", "am_care_15": "온천 요양원", "am_care_17": "느티나무 요양원", "am_dining": "식당",
}
const NOTES_WATER: Array[String] = [
	"수질 검사 기록\n\n탁도 정상. 염소 정상. 냄새 정상.\n마지막 줄: 물은 아직 깨끗하다. 마실 사람이 모자라다.",
	"관제실의 교대표\n\n야간 근무 이름 옆에 동그라미가 열한 번.\n혼자서 열하루를 돌렸다.\n열이틀째 칸에는 미안하다고 적혀 있다.",
	"밸브에 묶인 꼬리표\n\n전기가 없으면 손으로 스무 바퀴.\n급하게 돌리지 말 것. 물은 도망가지 않는다.",
]
const NOTES_SEWAGE: Array[String] = [
	"작업 일지\n\n거름망에 걸린 것: 물티슈, 인형, 틀니.\n오늘 걸린 것: 손.\n반지는 분실물함에 넣어 두었다.",
	"소화조의 경고문\n\n이 안에서는 가스가 나온다. 불씨 금지.\n\n연필로 덧붙임: 버너에 쓰면 라면이 끓는다. 비밀임.",
	"메모\n\n냄새가 지독해서 놈들도 우리를 못 찾는다.\n여기서 두 달을 살았다. 이제 냄새가 안 난다. 그게 제일 무섭다.",
]
const NOTES_TV: Array[String] = [
	"진행표\n\n18:00 뉴스. 18:20 일기 예보. 18:25 긴급 담화.\n18:25부터 끝까지 같은 글씨로 적혀 있다.\n계속 말할 것. 끊지 말 것.",
	"분장실 거울에 붙은 쪽지\n\n아나운서님, 창백해 보이십니다. 볼에 색을 더 올릴게요.\n그 밑에: 색이 안 먹음.",
	"대본\n\n시청자 여러분, 저희는 끝까지 이 자리에 있겠습니다.\n\n빨간 줄이 그어져 있다. 여백의 글씨.\n정말로 있겠다는 사람 손 드세요. 넷.",
]
const NOTES_MAST: Array[String] = [
	"송신소 점검표\n\n꼭대기 등: 정상. 바람: 초속 14미터.\n올라가면 도시 불빛이 보였다. 하나씩 꺼지는 것도 보였다.",
	"벽에 못으로 새긴 글\n\n여기서는 라디오가 잘 잡힌다.\n아무도 말하지 않는 것까지 잘 들린다.",
]
const NOTES_CARE: Array[String] = [
	"식당의 칠판\n\n오늘의 놀이: 숫자 맞추기, 노래 교실.\n오늘의 손님: 없음.\n없음에 줄을 긋고 누가 적었다. 많음.",
	"간호사의 쪽지\n\n12호 할아버지는 아직도 저를 딸이라고 부르세요.\n그래서 남기로 했어요.",
	"침대 맡의 편지\n\n얘야, 이번 주말에는 못 온다고 했지.\n괜찮다. 여기는 다들 친절하다.\n창문으로 보니 다음 주말에도 못 오겠구나.",
	"건강 기록부\n\n7호, 어제 돌아가심.\n7호, 오늘 아침 식당에 오심.\n그 뒤로는 아무도 적지 않았다.",
]


static func book(one: Dictionary) -> Dictionary:
	match String(one["kind"]):
		"water": return _water(one)
		"sewage": return _sewage(one)
		"tv": return _tv(one)
		"mast": return _mast(one)
	return _care(one)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(one["kind"]):
		"water": _lay_water(s, rng, one)
		"sewage": _lay_sewage(s, rng, one)
		"tv": _lay_tv(s, rng, one)
		"mast": _lay_mast(s, rng, one)
		"care": _lay_care(s, rng, one)


# ---------------------------------------------------------------- 정수장 (192×128칸)

## 도시마다 다른 짜임: 0 네모 못이 나란한 큰 정수장, 1 둥근 못 셋, 2 계단처럼 이어진 못
static func form(one: Dictionary) -> int:
	return {"glass": 0, "campus": 0, "garden": 2, "hanok": 2, "clap": 1, "spa": 1, "jazz": 1}.get(Amenity.mood(one), 0)


static func _yard() -> Dictionary:
	return {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 192, 128), Airport.GRASS], [Rect2i(91, 0, 9, 30), Airport.ROAD], [Rect2i(10, 26, 172, 7), Airport.ROAD], [Rect2i(91, 33, 9, 82), Airport.ROAD], [Rect2i(10, 108, 172, 6), Airport.ROAD]], "marks": []}


static func _house(one: Dictionary, r: Rect2i, z: float, more := {}) -> Dictionary:
	var k := Amenity.dress(one)
	return {"r": r, "z": z, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "d4d6d0"}.merged(Schools.roof_of(k[0], 3), true).merged(more, true)


static func _water(one: Dictionary) -> Dictionary:
	var out := _yard()
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var hall := Rect2i(14, 40, 62, 26)          # 여과동
	var office := Rect2i(108, 6, 34, 16)        # 관제실
	var pumps := Rect2i(112, 84, 44, 20)        # 송수 펌프실
	b.append_array([_house(one, hall, 190.0), _house(one, office, 150.0), _house(one, pumps, 170.0)])
	if Amenity.mood(one) in ["glass", "campus", "jazz"]:
		b.append(_house(one, Rect2i(68, 40, 8, 10), 420.0, {"over": true, "roof": "flat", "rise": 0.0}))
	f.append_array([[hall, Stations.PLATFORM], [office, Stations.MARBLE], [pumps, Stations.PLATFORM]])
	for i in 4:                                 # 여과지: 건물 안의 네모난 못
		f.append([Rect2i(17 + i * 15, 47, 11, 14), Harbor.WATER])
	match form(one):
		0:
			for i in 3:
				for j in 2:
					f.append([Rect2i(106 + i * 27, 38 + j * 21, 24, 18), Stations.PLATFORM])
					f.append([Rect2i(107 + i * 27, 39 + j * 21, 22, 16), Harbor.WATER])
		2:
			for i in 4:
				f.append([Rect2i(106 + i * 6, 37 + i * 11, 68 - i * 12, 10), Stations.PLATFORM])
				f.append([Rect2i(107 + i * 6, 38 + i * 11, 66 - i * 12, 8), Harbor.WATER])
	out["doors"].append_array([Rect2i(74, 52, 2, 3), Rect2i(40, 40, 3, 1), Rect2i(122, 21, 3, 1), Rect2i(108, 12, 1, 2), Rect2i(112, 92, 1, 4), Rect2i(130, 84, 4, 1), Rect2i(134, 103, 3, 1)])
	out["walls"].append(Rect2i(128, 7, 1, 11))
	b.append({"r": Rect2i(88, 3, 15, 2), "z": 176.0, "lift": 40.0, "roof": "flat", "rise": 0.0, "step": Vector2i(14, 1), "post": "e4ecf0", "stout": true, "top": "flat", "tint": "2a6a9a", "trim": "f0f6f8", "skin": "edge", "tone": ["2a6a9a", "f0f6f8"]})
	Amenity.word(out, "am_water_full", 95.5, 3.0, 145.0, 10.0, "1f5680")
	Amenity.word(out, "am_control", 118.0, 6.0, 112.0, 5.0, "1f5680")
	Amenity.word(out, "am_pump", 121.0, 84.0, 124.0, 7.0, "1f5680")
	Amenity.word(out, "am_water", 76.0, 47.0, 140.0, 7.0, "1f5680", "e")
	return out


static func _fence(s: Sector, one: Dictionary) -> void:
	for r: Rect2i in [Rect2i(3, 4, 85, 1), Rect2i(103, 4, 86, 1), Rect2i(3, 5, 1, 70), Rect2i(3, 79, 1, 46), Rect2i(188, 5, 1, 120), Rect2i(3, 125, 100, 1), Rect2i(107, 125, 82, 1)]:
		Airport._strip(s, one, r, "F")


static func _lay_water(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_fence(s, one)
	if form(one) == 1:
		for e: Array in [[106, 38], [132, 38], [158, 38], [119, 60], [145, 60]]:
			Amenity.put(s, one, "clarifier", e[0], e[1])
	else:
		Amenity.put(s, one, "clarifier", 22, 76)
		Amenity.put(s, one, "clarifier", 50, 76)
	for u: int in [160, 172]:
		Amenity.put(s, one, "chemtank", u, 88)
	Amenity.put(s, one, "chemtank", 166, 96)
	Amenity.put(s, one, "watertower", 180, 14)
	Amenity.put(s, one, "railtank" if form(one) else "basetank", 168, 8)
	# 펌프실: 파란 펌프 넷과 손으로 돌리는 큰 밸브
	for u: int in [116, 126, 144]:
		Amenity.put(s, one, "pumpset", u, 88)
	Amenity.put(s, one, "valvewheel", 134, 97)
	Amenity.put(s, one, "valvewheel", 144, 97)
	Amenity.put(s, one, "pipebank", 116, 100)
	Amenity.put(s, one, "pipebank", 80, 70)
	# 관제실과 여과동
	Amenity.put(s, one, "wallscreen", 111, 20)
	Amenity.put(s, one, "dispatch", 112, 14)
	Amenity.put(s, one, "filewall", 132, 19)
	Amenity.put(s, one, "labbench", 132, 10)
	Amenity.put(s, one, "valvewheel", 30, 43)
	Amenity.put(s, one, "valvewheel", 60, 43)
	for i in 6:
		Airport._car(s, rng, one, ["any", "pickup", "van", "any", "truck", "any"][i], [148, 153, 158, 82, 94, 40][i], [14, 14, 14, 30, 60, 111][i], Vector2(0, -1) if i < 3 or i == 4 else Vector2(1, 0.1), 0.4)
	Amenity.piles(s, one, [[125, 9, {"water": 4, "can": 1}], [137, 16, {"bottle": 5, "soap": 1}], [150, 94, {"part": 3, "scrap": 4}], [118, 94, {"part": 2, "bottle": 3}], [70, 63, {"filter": 2}], [140, 9, {"bandage": 2, "disinfect": 1}]])
	Amenity.note(s, one, 116, 12, NOTES_WATER, 0)
	Amenity.note(s, one, 130, 100, NOTES_WATER, 1)
	Amenity.note(s, one, 135, 95, NOTES_WATER, 2)
	Airport._trees(s, rng, one, Rect2i(6, 7, 80, 18), 0.07)
	Airport._trees(s, rng, one, Rect2i(6, 96, 80, 11), 0.05)
	Airport._trees(s, rng, one, Rect2i(108, 115, 76, 9), 0.1)
	Amenity.litter(s, rng, one, Rect2i(10, 8, 172, 110), 34)
	Amenity.foes(s, rng, one, Rect2i(12, 26, 168, 88), 16)
	Amenity.foes(s, rng, one, Rect2i(114, 86, 40, 16), 5, 0.5)


# ---------------------------------------------------------------- 하수처리장 (192×128칸)

static func _sewage(one: Dictionary) -> Dictionary:
	var out := _yard()
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var flip: bool = Amenity.mood(one) in ["rust", "canal"]
	var press := Rect2i(14, 40, 50, 28)          # 찌꺼기를 짜는 곳
	var office := Rect2i(108, 6, 30, 15)
	b.append_array([_house(one, press, 220.0, {"skin": "ribs2", "tone": ["8a9a94", "6a7a74"], "top": "tin", "tint": "7a8a84", "roof": "gable_u" if flip else "saw_v", "rise": 60.0, "n": 4}), _house(one, office, 140.0)])
	f.append_array([[press, Stations.PLATFORM], [office, Stations.MARBLE]])
	for i in 4:                                 # 공기를 불어 넣던 네모 못
		var r := Rect2i(12 + i * 19, 74, 17, 30) if not flip else Rect2i(12, 73 + i * 9, 74, 7)
		f.append([r.grow(1), Stations.PLATFORM])
		b.append({"r": r, "z": 5.0, "roof": "flat", "rise": 0.0, "top": "sludge", "tint": ["6a5638", "745e3c", "5f4c32", "6e5a3a"][i], "trim": "a8a498", "skin": "edge", "tone": ["a8a498", "8a867a"], "solid": true})
	out["doors"].append_array([Rect2i(62, 48, 2, 4), Rect2i(34, 40, 4, 1), Rect2i(120, 20, 3, 1), Rect2i(108, 11, 1, 2)])
	b.append({"r": Rect2i(88, 3, 15, 2), "z": 176.0, "lift": 40.0, "roof": "flat", "rise": 0.0, "step": Vector2i(14, 1), "post": "c8c4b4", "stout": true, "top": "tin", "tint": "5a6a4a", "trim": "e8e4cc", "skin": "edge", "tone": ["5a6a4a", "e8e4cc"]})
	Amenity.word(out, "am_sewage", 95.5, 3.0, 145.0, 9.0, "46563a")
	Amenity.word(out, "am_control", 118.0, 6.0, 104.0, 5.0, "46563a")
	return out


static func _lay_sewage(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_fence(s, one)
	var flip: bool = Amenity.mood(one) in ["rust", "canal"]
	var eggs := {"glass": 4, "rust": 3, "neon": 3, "harbor": 3}.get(Amenity.mood(one), 2) as int
	for i in eggs:
		Amenity.put(s, one, "digester", 106 + i * 15 if not flip else 106 + (i % 2) * 15, 88 if not flip else 72 + (i / 2) * 16)
	for e: Array in ([[106, 38], [132, 38], [158, 38], [106, 62], [158, 62]] if not flip else [[106, 38], [130, 38], [154, 38], [154, 62]]):
		Amenity.put(s, one, "clarifierb", e[0], e[1])
	Amenity.put(s, one, "screwpump", 68, 40)
	Amenity.put(s, one, "screwpump", 68, 46)
	Amenity.put(s, one, "flare", 176, 96)
	Amenity.put(s, one, "pipebank", 68, 58)
	Amenity.put(s, one, "pipebank", 78, 66)
	Amenity.put(s, one, "chemtank", 150, 8)
	Amenity.put(s, one, "chemtank", 156, 8)
	Amenity.put(s, one, "gasvalve", 176, 90)
	Amenity.put(s, one, "gasvalve", 146, 84)
	Amenity.put(s, one, "crusher", 20, 46)
	Amenity.put(s, one, "trashheap0", 40, 58)
	Amenity.put(s, one, "trashheap1", 48, 50)
	Amenity.put(s, one, "conex", 20, 60)
	Amenity.put(s, one, "dispatch", 111, 14)
	Amenity.put(s, one, "filewall", 125, 18)
	for i in 5:
		Airport._car(s, rng, one, ["any", "truck", "pickup", "truck", "any"][i], [142, 84, 94, 60, 130][i], [14, 30, 70, 111, 111][i], Vector2(0, -1) if i in [0, 2] else Vector2(1, 0.1), 0.6)
	Amenity.piles(s, one, [[132, 9, {"filter": 2, "soap": 1}], [118, 16, {"can": 2, "soju": 1}], [56, 64, {"scrap": 5, "part": 2}], [28, 56, {"part": 2, "plank": 2}], [172, 104, {"butane": 1}]])
	Amenity.note(s, one, 114, 11, NOTES_SEWAGE, 0)
	Amenity.note(s, one, 174, 92, NOTES_SEWAGE, 1)
	Amenity.note(s, one, 52, 45, NOTES_SEWAGE, 2)
	Airport._trees(s, rng, one, Rect2i(6, 7, 80, 18), 0.05)
	Amenity.litter(s, rng, one, Rect2i(10, 8, 172, 110), 40, ["trash", "blood", "drum", "trash"])
	Amenity.foes(s, rng, one, Rect2i(12, 26, 168, 88), 17)
	Amenity.foes(s, rng, one, Rect2i(16, 42, 46, 24), 6, 0.5)


# ---------------------------------------------------------------- 방송국

const AIR := Rect2i(11, 14, 48, 30)

static func _tv(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	var b: Array = out["blocks"]
	out["floors"].append_array([[Rect2i(7, 45, 57, 12), Airport.LOT], [AIR, Stations.MARBLE], [Rect2i(30, 25, 28, 18), Stations.PLATFORM]])
	# 로비 → 왼쪽 라디오 부스와 분장실, 오른쪽 뒤 큰 스튜디오, 그 앞 조정실
	out["walls"].append_array([Rect2i(29, 24, 29, 1), Rect2i(29, 25, 1, 18), Rect2i(12, 32, 17, 1), Rect2i(42, 15, 1, 9)])
	out["doors"].append_array([Rect2i(30, 14, 6, 1), Rect2i(34, 24, 3, 1), Rect2i(42, 18, 1, 2), Rect2i(50, 24, 2, 1), Rect2i(29, 28, 1, 2), Rect2i(18, 32, 2, 1), Rect2i(29, 38, 1, 2), Rect2i(44, 43, 5, 1)])
	var body := {"r": AIR, "z": 200.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "4a4e5a"}
	var on := func(r: Rect2i, more: Dictionary) -> void: b.append(body.merged({"r": r, "over": true}, true).merged(more, true))
	match Amenity.mood(one):
		"glass":
			b.append(body.merged({"skin": "glassband", "tone": ["dfe6ea", "1f4a7a"]}, true))
			on.call(Rect2i(13, 18, 20, 22), {"z": 720.0, "skin": "glassband", "tone": ["dfe6ea", "1f4a7a"]})
			on.call(Rect2i(36, 20, 20, 18), {"z": 330.0, "roof": "dome", "rise": 60.0, "skin": "ribs2", "tone": ["c8322a", "a02820"]})
		"neon":
			b.append(body.merged({"z": 240.0, "skin": "deco", "tone": ["2a2434", "e84a9a"], "roof": "fly_u", "rise": 110.0}, true))
			on.call(Rect2i(11, 14, 10, 8), {"z": 520.0, "skin": "ribs2", "tone": ["e84a9a", "3a2a4a"]})
		"jazz":
			b.append(body.merged({"skin": "deco", "z": 220.0}, true))
			on.call(Rect2i(22, 16, 24, 20), {"z": 360.0, "skin": "deco"})
			on.call(Rect2i(28, 18, 12, 12), {"z": 520.0, "roof": "spire", "rise": 150.0, "top": "copper", "skin": "deco"})
		_:
			b.append(body.merged({"skin": "hall", "z": 190.0, "roof": "hip", "rise": 60.0}, true))
			on.call(Rect2i(13, 16, 10, 10), {"z": 360.0, "skin": "hall"})
	b.append({"r": Rect2i(25, 9, 16, 5), "z": 128.0, "lift": 16.0, "roof": "flat", "rise": 0.0, "step": Vector2i(15, 4), "post": k[6], "stout": true, "top": "flat", "tint": k[7], "trim": k[6], "skin": "edge", "tone": [k[7], k[6]]})
	Amenity.word(out, "am_tv_%d" % one["look"], 33.0, 14.0, 152.0, 16.0, "1c2a44" if Amenity.mood(one) != "neon" else "8a1f5a")
	Amenity.word(out, "am_onair", 54.0, 14.0, 130.0, 5.0, "c81f1a")
	Amenity.word(out, "am_studio", 59.0, 34.0, 130.0, 7.0, "1c2a44", "e")
	for i in 8:
		out["marks"].append([12.0 + i * 5.0, 49.5, 0.16, 6.6, Airport.WHITE])
	return Amenity.keep(out)


static func _lay_tv(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "tvtower", 52, 45)
	Amenity.put(s, one, "uplink", 9, 3)
	Amenity.put(s, one, "obvan", 44, 4)
	Amenity.put(s, one, "pzbench", 18, 6)
	Amenity.put(s, one, "frontdesk", 31, 20)
	Amenity.put(s, one, "gateseat", 14, 17)
	Amenity.put(s, one, "airplanter", 23, 16)
	# 조정실
	Amenity.put(s, one, "wallscreen", 45, 22)
	Amenity.put(s, one, "mixdesk", 47, 18)
	# 스튜디오: 뉴스 책상, 카메라 셋, 조명, 관객석
	Amenity.put(s, one, "newsdesk", 34, 39)
	for e: Array in [[33, 33], [38, 32], [43, 34]]:
		Amenity.put(s, one, "tvcam", e[0], e[1])
	Amenity.put(s, one, "lightrig", 32, 41)
	Amenity.put(s, one, "lightrig", 45, 28)
	Amenity.stand(s, one, "seatrow", 52, 28)
	Amenity.stand(s, one, "seatrow", 55, 28)
	# 라디오 부스와 분장실
	Amenity.put(s, one, "mixdesk", 14, 27)
	Amenity.put(s, one, "bookstack", 21, 30)
	Amenity.put(s, one, "clothrack", 13, 41)
	Amenity.put(s, one, "clothrack", 19, 41)
	Amenity.put(s, one, "showcase", 22, 35)
	Amenity.piles(s, one, [[15, 24, {"tape_a": 1, "battery": 2}], [25, 37, {"soap": 1, "juice": 2}], [55, 17, {"radio": 1, "battery": 2}], [14, 36, {"can": 1, "water": 2}], [47, 40, {"part": 3}], [26, 28, {["lp_a", "lp_b", "lp_c", "lp_d"][int(one["look"]) % 4]: 1}]])
	Amenity.note(s, one, 40, 36, NOTES_TV, 0)
	Amenity.note(s, one, 20, 38, NOTES_TV, 1)
	Amenity.note(s, one, 54, 20, NOTES_TV, 2)
	for i in 4:
		Airport._car(s, rng, one, ["van", "any", "van", "any"][i], [14.5, 24.5, 34.5, 44.5][i], 53, Vector2(0, -1), 0.4)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 16)
	Amenity.foes(s, rng, one, Rect2i(10, 2, 50, 11), 6)
	Amenity.foes(s, rng, one, Rect2i(13, 16, 44, 26), 11, 0.5)


# ---------------------------------------------------------------- 송신탑 (64×64칸)

static func _mast(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 64, 64), Airport.GRASS], [Rect2i(28, 0, 7, 20), Shells.MUD], [Rect2i(12, 14, 40, 38), Shells.MUD], [Rect2i(25, 26, 18, 18), Stations.PLATFORM]], "marks": []}
	var hut := Rect2i(44, 12, 13, 10)
	out["blocks"].append(_house(one, hut, 120.0, {"n": 1}))
	out["floors"].append([hut, Stations.PLATFORM])
	out["doors"].append_array([Rect2i(44, 16, 1, 2)])
	Amenity.word(out, "am_mast", 50.5, 12.0, 96.0, 5.0, "3a4450")
	return out


static func _lay_mast(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "bigmast", 28, 29)
	for r: Rect2i in [Rect2i(10, 9, 17, 1), Rect2i(36, 9, 23, 1), Rect2i(10, 10, 1, 44), Rect2i(59, 10, 1, 45), Rect2i(10, 54, 30, 1), Rect2i(43, 54, 16, 1)]:
		Airport._strip(s, one, r, "F")
	Amenity.put(s, one, "mixdesk", 47, 19)
	Amenity.put(s, one, "partshelf", 48, 14)
	Amenity.put(s, one, "chemtank", 14, 14)
	Amenity.put(s, one, "uplink", 14, 42)
	Airport._car(s, rng, one, "pickup", 38, 16, Vector2(0.3, -1), 0.3)
	Amenity.piles(s, one, [[55, 14, {"battery": 3, "part": 2}], [54, 19, {"radio": 1, "can": 2}], [46, 26, {"fuel": 1}]])
	Amenity.note(s, one, 53, 16, NOTES_MAST, 0)
	Airport._trees(s, rng, one, Rect2i(1, 56, 62, 7), 0.16)
	Airport._trees(s, rng, one, Rect2i(1, 1, 8, 54), 0.14)
	Amenity.litter(s, rng, one, Rect2i(12, 11, 46, 42), 6)
	Amenity.foes(s, rng, one, Rect2i(12, 11, 46, 42), 4)


# ---------------------------------------------------------------- 요양원

static func _care(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Airport.GRASS)
	var k := Amenity.dress(one)
	var b: Array = out["blocks"]
	var main := Rect2i(10, 13, 50, 14)          # 로비, 식당, 간호사실
	var west := Rect2i(10, 27, 14, 27)          # 방이 늘어선 두 날개
	var east := Rect2i(46, 27, 14, 27)
	var soft := {"glass": ["e8e4d8", "4a6a78"], "canal": k[3], "rust": k[3]}.get(Amenity.mood(one), k[3]) as Array
	var body := {"z": 142.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2] if Amenity.mood(one) != "glass" else "plaster2", "tone": soft, "inner": "e4dcc8"}
	var tall := 90.0 if Amenity.mood(one) != "glass" else 0.0
	b.append(body.merged({"r": west}, true).merged(Schools.roof_of(k[0], 2), true))
	b.append(body.merged({"r": east}, true).merged(Schools.roof_of(k[0], 2), true))
	b.append(body.merged({"r": main, "z": 156.0}, true).merged(Schools.roof_of(k[0], 5), true))
	if tall == 0.0:                             # 큰 도시의 것은 층이 높아요
		for q: Rect2i in [Rect2i(12, 15, 46, 10), Rect2i(12, 29, 10, 23), Rect2i(48, 29, 10, 23)]:
			b.append(body.merged({"r": q, "z": 400.0, "over": true}, true))
	b.append({"r": Rect2i(28, 7, 14, 6), "z": 126.0, "lift": 14.0, "roof": "flat", "rise": 0.0, "step": Vector2i(13, 5), "post": k[6], "stout": true, "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]}.merged(Schools.roof_of(k[0], 1).merged({"rise": 46.0}, true) if k[0] not in ["slab", "terrace", "deco"] else {}, true))
	# 뜰 쪽으로 난 유리 회랑
	b.append({"r": Rect2i(24, 27, 22, 4), "z": 112.0, "lift": 12.0, "roof": "flat", "rise": 0.0, "step": Vector2i(7, 3), "post": "f0ece0", "top": "glass", "tint": "b8d0d4", "trim": "f0ece0", "skin": "edge", "tone": ["f0ece0", "c8d4d0"]})
	out["floors"].append_array([[main, Stations.MARBLE], [west, Stations.PLATFORM], [east, Stations.PLATFORM], [Rect2i(28, 0, 14, 13), Stations.PLAZA], [Rect2i(7, 5, 21, 7), Airport.LOT], [Rect2i(24, 27, 22, 6), Stations.PLAZA], [Rect2i(33, 33, 4, 21), Stations.PLAZA], [Rect2i(27, 41, 16, 3), Stations.PLAZA]])
	out["walls"].append_array([Rect2i(24, 14, 1, 12), Rect2i(45, 14, 1, 12), Rect2i(11, 34, 9, 1), Rect2i(11, 41, 9, 1), Rect2i(11, 48, 9, 1), Rect2i(50, 34, 9, 1), Rect2i(50, 41, 9, 1), Rect2i(50, 48, 9, 1)])
	out["doors"].append_array([Rect2i(33, 13, 4, 1), Rect2i(24, 19, 1, 3), Rect2i(45, 19, 1, 3), Rect2i(33, 26, 4, 1), Rect2i(19, 26, 3, 1), Rect2i(48, 26, 3, 1), Rect2i(19, 27, 3, 1), Rect2i(48, 27, 3, 1), Rect2i(23, 30, 1, 2), Rect2i(46, 30, 1, 2), Rect2i(20, 53, 2, 1)])
	if Amenity.mood(one) == "spa":              # 뜰 한가운데의 더운물 못
		out["floors"].append([Rect2i(28, 36, 14, 12), Stations.PLAZA])
		out["floors"].append([Rect2i(30, 38, 10, 8), Harbor.WATER])
	Amenity.word(out, "am_care_%d" % one["look"], 35.0, 7.0, 128.0, 12.0, "3a6a5a")
	Amenity.word(out, "am_dining", 52.0, 13.0, 124.0, 4.0, "3a6a5a")
	return Amenity.keep(out)


static func _lay_care(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, "frontdesk", 31, 21)
	Amenity.put(s, one, "gateseat", 26, 16)
	Amenity.put(s, one, "piano", 40, 15)
	Amenity.put(s, one, "wheelchair", 38, 18)
	# 간호사실과 약장, 식당
	Amenity.put(s, one, "medcab", 12, 15)
	Amenity.put(s, one, "medcab", 17, 15)
	Amenity.put(s, one, "searchtable", 13, 21)
	for e: Array in [[47, 15], [53, 15], [47, 21], [53, 21]]:
		Amenity.put(s, one, "cardtable", e[0], e[1])
	# 방 여덟: 침대와 바퀴 의자
	for u: int in [12, 51]:
		for i in 4:
			var v: int = [29, 36, 43, 50][i]
			Amenity.put(s, one, "carebed", u, v)
			if (i + u) % 3:
				Amenity.put(s, one, "wheelchair", u + 5, v + 2)
	# 뜰
	if Amenity.mood(one) != "spa":
		Amenity.put(s, one, {"hanok": "pavilion", "garden": "topiary", "glass": "gazebo", "clap": "gazebo"}.get(Amenity.mood(one), "fountain"), 28, 34)
	for e: Array in [["pzbench", 25, 45], ["pzbench", 38, 45], ["rosebed", 26, 50], ["rosebed", 40, 50], ["rosebed", 26, 47], ["rosebed", 40, 38]]:
		Amenity.put(s, one, e[0], e[1], e[2])
	Amenity.put(s, one, "wheelchair", 31, 46)
	Airport._car(s, rng, one, "van", 21, 8.5, Vector2(1, 0.04), 0.4)
	Airport._car(s, rng, one, "any", 12, 8.5, Vector2(1, -0.06), 0.4)
	Amenity.piles(s, one, [[21, 23, {"bandage": 3, "disinfect": 1}], [56, 25, {"can": 3, "fruit": 1}], [18, 33, {"journal": 1, "candle": 1}], [57, 38, {"harmonica": 1}], [18, 46, {"tape_c": 1}], [57, 53, {"money": 22}], [40, 24, {"juice": 2}]])
	Amenity.note(s, one, 50, 24, NOTES_CARE, 0)
	Amenity.note(s, one, 20, 19, NOTES_CARE, 1)
	Amenity.note(s, one, 17, 39, NOTES_CARE, 2)
	Amenity.note(s, one, 56, 46, NOTES_CARE, 3)
	Airport._trees(s, rng, one, Rect2i(26, 33, 6, 20), 0.05)
	Airport._trees(s, rng, one, Rect2i(43, 2, 18, 9), 0.1)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 14)
	Amenity.foes(s, rng, one, Rect2i(11, 14, 48, 12), 9, 0.4)
	Amenity.foes(s, rng, one, Rect2i(12, 29, 10, 23), 5, 0.7)
	Amenity.foes(s, rng, one, Rect2i(48, 29, 10, 23), 5, 0.7)
