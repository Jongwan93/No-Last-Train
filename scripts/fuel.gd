class_name Fuel
extends RefCounted
## 주유소, 폐차장, 쓰레기 매립지 (어느 도시에 있는지는 amenity.gd). 하는 일은 deeds.gd.
##   gas   지붕 덮인 주유기 → 매점 → 세차장. 지붕과 매점의 생김새가 도시의 성격(STYLE)마다 달라요. 마을의 것은 처마를 늘인 작은 집에 주유기 한 줄
##   junk  눌러 쌓은 차의 골목, 압착기, 집게 기중기, 타이어 산. 짜임은 셋
##   dump  다져 쌓은 쓰레기 산 사이의 흙길, 저울, 다짐차, 오수 웅덩이 (3×2구역)

const TRASH := 21                       # 바닥의 갈래 (그리기는 grand.gd의 ground)
const BRANDS := 5
const SIGNS := {
	"am_gas_0": "솔개 주유소", "am_gas_1": "물결 석유", "am_gas_2": "느티 주유소", "am_gas_3": "번개 주유소", "am_gas_4": "두꺼비 석유", "am_gas_5": "마을 주유소",
	"am_shop": "24시 매점", "am_wash": "자동 세차", "am_diesel": "화물차 경유", "am_junk": "폐차 · 부품", "am_dump": "생활 폐기물 매립지", "am_weigh": "계근대",
}
## 상표마다의 색 둘
const PAINT := [["1f5fa8", "f0c030"], ["1c8a90", "f4f6f4"], ["2f7a44", "f2e8c8"], ["e0a818", "26282c"], ["7a3a8a", "f0d070"], ["b84a32", "f2e8d4"]]
## 성격 → 주유기 지붕. z = 높이, 나머지는 grand.gd의 덩이. more = 옆에 세우는 명물 [이름, u, v]
const STYLE := {
	"glass": {"roof": "flat", "z": 178.0, "top": "flat", "tint": "eef2f4", "post": "dfe6ea", "stout": true},
	"garden": {"roof": "sweep_u", "rise": 46.0, "z": 156.0, "top": "green", "tint": "6f9a48", "post": "8a6440", "more": [["supertree", 8, 28]]},
	"rust": {"roof": "flat", "z": 226.0, "top": "tin", "tint": "8a6a58", "post": "7a4a34", "more": [["silo", 9, 30], ["pipestack", 50, 26]]},
	"neon": {"roof": "fly_u", "rise": 84.0, "z": 168.0, "top": "flat", "tint": "2c2436", "post": "e84a9a", "more": [["starsign", 9, 8], ["cactus", 56, 28], ["cactus", 11, 30]]},
	"hanok": {"roof": "giwa", "rise": 92.0, "z": 146.0, "top": "giwa", "tint": "4a5058", "post": "8a4a34", "stout": true, "more": [["jars", 11, 30], ["totem", 9, 9]]},
	"jazz": {"roof": "arch_u", "rise": 62.0, "z": 150.0, "top": "copper", "tint": "6f9a86", "post": "e6d8b4", "stout": true},
	"campus": {"roof": "gable_u", "rise": 78.0, "z": 148.0, "top": "slate", "tint": "5a6066", "post": "a05a44", "stout": true, "more": [["founder", 10, 30]]},
	"harbor": {"roof": "vault_v", "n": 3, "rise": 58.0, "z": 152.0, "top": "lead", "tint": "dfe8ea", "post": "ffffff", "more": [["anchormark", 8, 28]]},
	"magic": {"roof": "ogee_u", "rise": 96.0, "z": 150.0, "top": "slate", "tint": "4a6ab8", "post": "f0c8d8", "stout": true, "more": [["lollipop", 9, 9], ["mushroom", 8, 28], ["lollipop", 56, 9]]},
	"diner": {"roof": "arch_v", "rise": 70.0, "z": 146.0, "top": "tin", "tint": "f0a8a8", "post": "58b0b0", "more": [["donut", 9, 9], ["parasol", 54, 28], ["parasol", 57, 30], ["palm", 10, 30]]},
	"western": {"roof": "gable_v", "rise": 62.0, "z": 134.0, "top": "tin", "tint": "8a6a4a", "post": "7a5638", "more": [["wagon", 9, 30], ["cactus", 9, 10], ["windpump", 57, 27]]},
	"alpine": {"roof": "gable_u", "rise": 104.0, "z": 138.0, "top": "tile", "tint": "7a4632", "post": "6a4630", "stout": true, "more": [["logpile", 9, 29]]},
	"farm": {"roof": "mansard", "rise": 58.0, "z": 134.0, "top": "tin", "tint": "a83a30", "post": "f0e8d8", "more": [["hayround", 9, 28], ["windpump", 57, 27]]},
	"clap": {"roof": "hip", "rise": 60.0, "z": 138.0, "top": "slate", "tint": "586672", "post": "f4f4f0", "more": [["parasol", 11, 29]]},
	"log": {"roof": "gable_u", "rise": 80.0, "z": 134.0, "top": "tin", "tint": "4a4038", "post": "8a6440", "more": [["logpile", 9, 29]]},
	"spa": {"roof": "giwa", "rise": 80.0, "z": 140.0, "top": "giwa", "tint": "56605c", "post": "8a6440"},
	"canal": {"roof": "gable_u", "rise": 90.0, "z": 140.0, "top": "tile", "tint": "8c4a34", "post": "f0ece0"},
}
const NOTES_GAS: Array[String] = [
	"계산대의 근무 일지\n\n휘발유 리터당 두 배. 세 배. 물물교환만.\n마지막 손님은 값을 묻지 않았다.\n거스름돈을 두고 갔다. 차 열쇠도.",
	"주유기에 붙은 종이\n\n1인당 통 하나.\n\n그 밑에 다른 글씨로 적혀 있다.\n가족당 통 하나.\n그 밑에 또 적혀 있다. 남은 거 다 가져가세요.",
	"탱크 점검표\n\n땅속 탱크에 자를 넣어 잰다. 전기가 없어도 비상 손잡이로 퍼 올릴 수 있다.\n천천히 돌릴 것. 삐걱거리는 소리가 멀리 간다.",
	"화장실 문에 적힌 글\n\n열쇠는 계산대에. 열쇠 돌려주지 않은 사람 때문에\n열쇠를 타이어에 묶었음.\n타이어도 돌려주지 않음.",
	"세차장 안내문\n\n창문을 닫고 기어를 풀어 주세요.\n솔이 돌면 놀라지 마세요.\n\n누군가 덧붙였다. 놀랐음. 솔이 아니었음.",
	"단골 장부\n\n박씨 트럭, 가득, 외상.\n박씨 트럭, 가득, 외상.\n박씨 트럭, 가득. 외상값 대신 총 한 자루.\n박씨 트럭은 뒷마당에 있다. 박씨도.",
]
const NOTES_JUNK: Array[String] = [
	"폐차장 주인의 장부\n\n오늘 들어온 차 서른네 대. 다 멀쩡하다.\n주인들이 걸어서 돌아가지 않았다는 게 문제다.",
	"압착기에 붙은 경고문\n\n누르기 전에 안을 볼 것.\n\n굵은 펜으로 고쳐 적혀 있다.\n누르기 전에 안에 대고 불러 볼 것.",
	"개집에 붙은 쪽지\n\n이 개는 착합니다. 이름은 볼트.\n밥은 부품 창고 둘째 칸.\n저는 언니를 데리러 갑니다. 사흘이면 됩니다.",
	"부품 창고의 칠판\n\n타이어 있음. 배터리 있음. 엔진 있음.\n운전할 사람 없음.",
]
const NOTES_DUMP: Array[String] = [
	"계근대의 마지막 기록\n\n들어온 차 11톤. 나간 차 4톤.\n들어온 차 11톤. 나간 차 11톤.\n무엇을 싣고 왔는지 보고 그냥 돌려보냈다.",
	"다짐차 운전석의 수첩\n\n여기 온 물건들은 다 한때 누군가의 새것이었다.\n요즘 들어오는 상자는 열어 보지 말라고 한다.",
	"고물 줍는 이의 쪽지\n\n남쪽 산에는 냉장고, 북쪽 산에는 옷.\n가운데는 가지 마라. 거기는 시에서 밤에 온다.",
	"환기구 앞의 표지\n\n가스가 올라온다. 불을 가까이하지 말 것.\n\n누가 라이터 그림에 웃는 얼굴을 그려 놓았다.",
]


static func paint_of(one: Dictionary) -> int:
	return 5 if small(one) else (int(one["look"]) + int(one["n"]) * 2) % BRANDS


static func small(one: Dictionary) -> bool:
	return int(one["look"]) >= Civic.LOOK.size()


## 화물차를 받는 큰 주유소인지: 공장 도시와 사막 도시의 첫째 것
static func trucks(one: Dictionary) -> bool:
	return Amenity.mood(one) in ["rust", "western", "neon"] and int(one["n"]) == 0 and not small(one)


static func book(one: Dictionary) -> Dictionary:
	match String(one["kind"]):
		"gas": return _hut(one) if small(one) else _gas(one)
		"junk": return _junk(one)
	return _dump(one)


# ---------------------------------------------------------------- 주유소

static func _gas(one: Dictionary) -> Dictionary:
	var out := Amenity.blank()
	var k := Amenity.dress(one)
	var paint: Array = PAINT[paint_of(one)]
	var no := paint_of(one)
	var st: Dictionary = STYLE[Amenity.mood(one)].duplicate()
	st.erase("more")
	st["z"] = maxf(st["z"], 178.0)           # 옛 주유기의 유리공보다 높아야 해요
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var wide := trucks(one)
	var can := Rect2i(14, 8, 42 if wide else 34, 17)
	f.append_array([[Rect2i(7, 0, 57, 3), Stations.PLAZA], [Rect2i(16, 0, 9, 3), Airport.ROAD], [Rect2i(43, 0, 9, 3), Airport.ROAD]])
	for v: int in [12, 20]:                     # 주유기가 선 섬
		for i in isles(one):
			f.append([Rect2i(17 + i * 13, v - 1, 8, 4), Stations.PLATFORM])
	var canopy := {"r": can, "lift": 24.0, "step": Vector2i(can.size.x - 4 if can.size.x < 38 else 19, 15), "trim": paint[1], "skin": "edge", "tone": paint}
	b.append(canopy.merged(st).merged({"rise": 0.0}))
	Amenity.word(out, "am_gas_%d" % no, 35.0 if wide else 31.0, 8.0, float(st["z"]) - 17.0, 9.0, paint[0])
	Amenity.word(out, "am_gas_%d" % no, 56.0 if wide else 48.0, 16.5, float(st["z"]) - 17.0, 7.0, paint[0], "e")
	Amenity.word(out, "am_gas_%d" % no, 14.0, 16.5, float(st["z"]) - 17.0, 7.0, paint[0], "w")
	# 매점: 도시의 벽과 지붕
	var shop := Rect2i(15, 33, 24, 14)
	var body := {"r": shop, "z": 138.0, "roof": "flat", "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "e4e0d4"}
	b.append(body.merged(Schools.roof_of(k[0], 3), true))
	if Amenity.mood(one) in ["western", "farm"]:
		b.append(body.merged({"r": Rect2i(15, 33, 24, 2), "z": 204.0, "over": true}, true))
	elif Amenity.mood(one) in ["magic", "campus", "alpine"]:
		b.append(body.merged({"r": Rect2i(33, 33, 6, 6), "z": 250.0, "roof": "spire", "rise": 120.0, "skin": "tower", "over": true}, true))
	elif Amenity.mood(one) in ["neon", "jazz", "diner"]:
		b.append(body.merged({"r": Rect2i(24, 33, 5, 5), "z": 300.0, "roof": "flat", "skin": "ribs2", "tone": [paint[0], paint[1]], "over": true}, true))
	b.append({"r": Rect2i(17, 30, 20, 3), "z": 104.0, "lift": 12.0, "roof": "flat", "rise": 0.0, "step": Vector2i(19, 2), "post": "e4e4de", "top": "flat", "tint": Color(paint[0]).darkened(0.1).to_html(false), "trim": paint[1], "skin": "edge", "tone": paint})
	Amenity.word(out, "am_shop", 27.0, 33.0, 112.0, 6.0, paint[0])
	f.append([shop, Stations.MARBLE])
	out["walls"].append_array([Rect2i(16, 43, 22, 1)])
	out["doors"].append_array([Rect2i(25, 33, 4, 1), Rect2i(20, 43, 2, 1), Rect2i(31, 46, 2, 1), Rect2i(33, 43, 2, 1)])
	# 세차장: 앞뒤가 트인 두 칸. 화물차 주유소에는 대신 높은 경유 지붕
	if wide:
		b.append({"r": Rect2i(44, 32, 17, 12), "z": 250.0, "lift": 26.0, "roof": "flat", "rise": 0.0, "step": Vector2i(15, 10), "post": "9aa0a2", "stout": true, "top": "tin", "tint": "a8aeb0", "trim": paint[1], "skin": "edge", "tone": paint})
		Amenity.word(out, "am_diesel", 52.0, 32.0, 232.0, 8.0, "2a2e32")
		f.append([Rect2i(49, 36, 8, 4), Stations.PLATFORM])
	else:
		var wash := Rect2i(47, 31, 12, 19)
		b.append(body.merged({"r": wash, "z": 142.0, "roof": "flat", "rise": 0.0, "top": "flat", "tint": "c4ccd0", "face": {"n": ["bays", [k[3][0], paint[0]]], "s": ["bays", [k[3][0], paint[0]]]}}, true))
		f.append([wash, Stations.PLATFORM])
		out["doors"].append_array([Rect2i(50, 31, 6, 1), Rect2i(50, 49, 6, 1)])
		Amenity.word(out, "am_wash", 53.0, 31.0, 150.0, 7.0, paint[0])
	for i in 6:
		out["marks"].append([12.0 + i * 4.4, 50.0, 0.16, 5.6, Airport.WHITE])
	for u: float in [20.0, 47.0]:                # 들어오고 나가는 화살표
		out["marks"].append_array([[u, 4.0, 0.24, 2.4, Airport.WHITE], [u - 0.5, 4.0, 1.2, 0.24, Airport.WHITE]])
	return Amenity.keep(out)


## 주유기 한 줄에 선 섬의 수
static func isles(one: Dictionary) -> int:
	return 3 if trucks(one) else (2 if int(one["n"]) % 2 == 0 else 3)


## 마을의 주유소: 처마를 앞으로 길게 뺀 작은 집
static func _hut(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Airport.GRASS)
	var k := Amenity.dress(one)
	var st: Dictionary = STYLE.get(Amenity.mood(one), STYLE["clap"]).duplicate()
	var more: int = int(one["look"]) % 3
	st.erase("more")
	st["z"] = 164.0
	st["rise"] = minf(st.get("rise", 0.0), 64.0)
	out["floors"].append_array([[Rect2i(12, 0, 44, 30), Airport.LOT if more else Shells.MUD], [Rect2i(26, 15, 16, 4), Stations.PLATFORM], [Rect2i(22, 26, 24, 13), Stations.MARBLE]])
	var body := {"r": Rect2i(22, 26, 24, 13), "z": 132.0, "roof": "gable_u", "rise": 72.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "e4dcc8"}
	out["blocks"].append(body.merged([{}, {"roof": "hip"}, {"roof": "gable_v"}][more], true))
	out["blocks"].append({"r": Rect2i(25, 11, 18, 15), "lift": 14.0, "step": Vector2i(16, 13), "trim": k[6], "skin": "edge", "tone": [PAINT[5][0], PAINT[5][1]]}.merged(st).merged({"top": k[4], "tint": k[5]}, true))
	Amenity.word(out, "am_gas_5", 34.0, 11.0, 148.0, 8.0, PAINT[5][0])
	out["walls"].append(Rect2i(37, 27, 1, 11))
	out["doors"].append_array([Rect2i(29, 26, 3, 1), Rect2i(37, 31, 1, 2), Rect2i(40, 38, 2, 1)])
	if more != 1:                                # 옆에 붙은 정비 칸
		out["blocks"].append(body.merged({"r": Rect2i(46, 28, 11, 12), "z": 132.0, "roof": "flat", "rise": 0.0, "top": "tin", "tint": "8a9094", "face": {"n": ["bays", [k[3][0], PAINT[5][0]]]}}, true))
		out["floors"].append([Rect2i(46, 28, 11, 12), Stations.PLATFORM])
		out["doors"].append(Rect2i(49, 28, 5, 1))
	return Amenity.keep(out)


static func _lay_gas(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var look: int = one["look"]
	var old := Amenity.mood(one) in ["western", "diner", "jazz", "farm", "magic"]
	for v: int in [12, 20]:
		for i in isles(one):
			Amenity.put(s, one, "fuelretro" if old else "fuelisle", 18 + i * 13, v)
			if (i + v) % 3 != 1:                 # 기름을 넣다가 두고 간 차들
				Airport._car(s, rng, one, "any", 21 + i * 13, v - 3 if v == 12 else v + 4, Vector2(1 if i % 2 else -1, 0.05), 0.45)
	Amenity.put(s, one, "priceboard" if not old else "gasglobe", 10, 4)
	for e: Array in STYLE[Amenity.mood(one)].get("more", []):
		if Themes.SIZE.has(e[0]) or Plants.has(e[0]):
			Amenity.put(s, one, e[0], e[1], e[2])
	if trucks(one):
		Amenity.put(s, one, "fuelisle", 50, 37)
		Airport._car(s, rng, one, "truck", 53, 46, Vector2(1, 0), 0.5)
		Airport._car(s, rng, one, "tanker" if Vehicle.KINDS.has("tanker") else "truck", 52, 34, Vector2(-1, 0), 0.6)
	else:
		for u: int in [48, 56]:
			Amenity.stand(s, one, "washbrush", u, 36)
		Airport._car(s, rng, one, "any", 53, 41, Vector2(0, -1), 0.5)
		Amenity.put(s, one, "airpost", 44, 29)
	# 매점과 창고
	Amenity.put(s, one, "frontdesk", 17, 36)
	for e: Array in [[29, 36], [29, 39]]:
		Amenity.put(s, one, "mallshelf", e[0], e[1])
	var give := rng.randi_range(0, 2)
	Amenity.piles(s, one, [[36, 37, {"juice": 2, "food": 1}], [23, 41, {"water": 2, "ramen": 2}], [17, 45, {"part": 2, "battery": 1}], [36, 45, [{"fuel": 1}, {"tire": 1}, {"carbattery": 1}][give]], [27, 45, {"lighter": 1, "soju": 1}]])
	Amenity.note(s, one, 27, 41, NOTES_GAS, 0)
	Amenity.note(s, one, 25, 31, NOTES_GAS, 1)
	for i in 3:
		Airport._car(s, rng, one, "any", 14.2 + i * 8.8, 53, Vector2(0, -1), 0.4)
	for u: int in [12, 41, 61]:
		Airport._drop(s, one, "lightpost", u, 28)
	Airport._drop(s, one, "tires", 41, 46)
	Airport._drop(s, one, "drum", 42, 48)
	Amenity.litter(s, rng, one, Rect2i(9, 3, 53, 52), 14, ["trash", "cone", "blood", "trash"])
	Amenity.foes(s, rng, one, Rect2i(10, 3, 50, 28), 7 + look % 3)
	Amenity.foes(s, rng, one, Rect2i(16, 34, 22, 12), 3, 0.7)


static func _lay_hut(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var more: int = int(one["look"]) % 3
	for u: int in [28, 33, 38]:
		if u != 33 or more == 2:
			Amenity.put(s, one, "fuelold", u, 16)
	Amenity.put(s, one, "gasglobe", 17, 5)
	Airport._car(s, rng, one, ["pickup", "any", "van"][more], 34, 12, Vector2(1, 0.04), 0.45)
	Airport._car(s, rng, one, "any", 17, 22, Vector2(0.2, -1), 0.7)
	Amenity.put(s, one, "mallshelf", 24, 34)
	Airport._drop(s, one, "table", 26, 30)
	Amenity.piles(s, one, [[31, 34, {"can": 1, "juice": 2}], [40, 29, {"fuel": 1}], [43, 36, {"part": 2, "scrap": 3}], [54, 37, {"tire": 1, "part": 1}]])
	Amenity.note(s, one, 28, 31, NOTES_GAS, 0)
	for e: Array in [["tires", 20, 36], ["tires", 19, 34], ["drum", 20, 30], ["bench", 24, 24], ["drum", 58, 36]]:
		if Traces.THINGS.has(e[0]):
			Airport._drop(s, one, e[0], e[1], e[2])
	Airport._trees(s, rng, one, Rect2i(9, 42, 53, 13), 0.09)
	Airport._trees(s, rng, one, Rect2i(8, 3, 4, 38), 0.08)
	Amenity.litter(s, rng, one, Rect2i(13, 2, 42, 24), 6)
	Amenity.foes(s, rng, one, Rect2i(12, 3, 44, 38), 5)


# ---------------------------------------------------------------- 폐차장

## 짜임 셋: 0 나란한 골목, 1 가운데 기중기를 둘러싼 고리, 2 어긋난 미로
static func form(one: Dictionary) -> int:
	return (int(one["look"]) + int(one["n"])) % 3


static func _junk(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Shells.MUD)
	var k := Amenity.dress(one)
	var hut := Rect2i(10, 5, 15, 9)
	var shed := Rect2i(43, 40, 18, 14)
	out["blocks"].append({"r": hut, "z": 112.0, "roof": "gable_u", "rise": 54.0, "top": "tin", "tint": "7a6a5a", "trim": k[6], "skin": k[2] if Amenity.mood(one) != "glass" else "ribs2", "tone": k[3], "inner": "cfc6b0"})
	out["blocks"].append({"r": shed, "z": 176.0, "lift": 16.0, "roof": "gable_v", "rise": 52.0, "step": Vector2i(8, 12), "post": "6a4a38", "top": "tin", "tint": "9a7a62", "trim": "6a4a38", "skin": "edge", "tone": ["8a5a40", "5a3a2a"]})
	out["floors"].append_array([[hut, Stations.PLATFORM], [shed, Stations.PLATFORM], [Rect2i(28, 0, 9, 57), Airport.LOT]])
	out["doors"].append_array([Rect2i(22, 13, 2, 1), Rect2i(24, 8, 1, 2)])
	# 정문: 함석 기둥에 건 간판
	out["blocks"].append({"r": Rect2i(27, 1, 11, 2), "z": 186.0, "lift": 46.0, "roof": "flat", "rise": 0.0, "step": Vector2i(10, 1), "post": "6a4a38", "top": "tin", "tint": "7a5a48", "trim": "c8a060", "skin": "edge", "tone": ["8a5a3a", "4a3226"]})
	Amenity.word(out, "am_junk", 32.5, 1.0, 148.0, 7.0, "3a2a22")
	return Amenity.keep(out)


static func _lay_junk(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	# 함석 울타리. 한 장은 벌어져 있어요
	for u in range(8, 62, 6):
		if u != 26 and u != 32:
			Amenity.put(s, one, "junkfence", u, 1)
	for v in range(3, 53, 6):
		Amenity.stand(s, one, "junkfence", 62, v)
	for r: Rect2i in [Rect2i(8, 3, 1, 21), Rect2i(8, 27, 1, 29), Rect2i(9, 55, 52, 1)]:
		Airport._strip(s, one, r, "F")
	var kinds := ["wreckstack0", "wreckstack1", "wreckstack2"]
	var spots: Array = []
	match form(one):
		0:
			for v: int in [18, 23, 30, 35]:
				for u: int in [10, 16, 22]:
					spots.append([u, v])
			for u: int in [40, 46, 52]:
				spots.append_array([[u, 24], [u, 29]])
			spots.append_array([[10, 45], [16, 45], [22, 45], [10, 50], [22, 50]])
		1:
			for e: Array in [[10, 18], [16, 18], [22, 18], [10, 26], [10, 32], [10, 38], [16, 46], [22, 46], [10, 46], [41, 18], [47, 18], [53, 18], [55, 25], [55, 32], [40, 34], [46, 34]]:
				spots.append(e)
		2:
			for i in 22:
				spots.append([10 + (i * 7) % 18 + (i / 3) % 2, 17 + (i / 3) * 5] if i % 3 != 2 else [40 + (i * 5) % 14, 17 + (i / 3) * 3])
	for i in spots.size():
		var id: String = kinds[(i * 2 + int(one["look"])) % 3]
		if i % 4 == 3:
			Amenity.stand(s, one, id, spots[i][0], spots[i][1])
		else:
			Amenity.put(s, one, id, spots[i][0], spots[i][1])
	Amenity.put(s, one, "clawcrane", 41 if form(one) != 1 else 16, 6 if form(one) != 1 else 30)
	Amenity.put(s, one, "crusher", 46, 43)
	Amenity.put(s, one, "tirehill", 54, 5)
	Amenity.put(s, one, "tirehill", 38 if form(one) else 54, 47 if form(one) else 34)
	for e: Array in [[40, 40], [40, 44], [50, 50]]:
		Amenity.put(s, one, "crushbale", e[0], e[1])
	# 사무실
	Amenity.put(s, one, "partshelf", 12, 11)
	Airport._drop(s, one, "table", 14, 7)
	for e: Array in [["any", 34, 12, 0.6], ["any", 31, 26, 1.0], ["pickup", 33, 41, 0.5], ["any", 31, 50, 1.0]]:
		Airport._car(s, rng, one, e[0], e[1], e[2], Vector2(0.12, -1), e[3])
	Amenity.piles(s, one, [[19, 8, {"part": 3, "scrap": 4}], [12, 9, {"tire": 1, "carbattery": 1}], [44, 52, {"part": 2, "scrap": 5}], [58, 42, {"w:crowbar": 1, "scrap": 2}], [22, 11, {"fuel": 1}], [27, 40, {"tire": 1}], [36, 22, {"scrap": 4}]])
	Amenity.note(s, one, 20, 10, NOTES_JUNK, 0)
	Amenity.note(s, one, 48, 41, NOTES_JUNK, 1)
	Amenity.put(s, one, "kennel", 11, 15)
	Amenity.litter(s, rng, one, Rect2i(9, 3, 53, 51), 16, ["tires", "trash", "drum", "trash", "blood"])
	Amenity.foes(s, rng, one, Rect2i(9, 4, 52, 50), 11)


# ---------------------------------------------------------------- 매립지 (192×128칸)

const HILLS := [Rect2i(10, 24, 50, 40), Rect2i(70, 40, 54, 44), Rect2i(134, 18, 48, 46), Rect2i(14, 74, 46, 44), Rect2i(128, 76, 54, 42)]

static func _dump(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 192, 128), Airport.GRASS], [Rect2i(4, 8, 184, 116), TRASH]], "marks": []}
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var h: int = one["look"]
	var dry := Amenity.mood(one) in ["neon", "western"]
	f.append_array([[Rect2i(90, 0, 11, 38), Airport.LOT], [Rect2i(62, 24, 7, 98), Shells.MUD], [Rect2i(125, 24, 7, 98), Shells.MUD], [Rect2i(62, 30, 70, 7), Shells.MUD], [Rect2i(62, 88, 66, 7), Shells.MUD]])
	for i in HILLS.size():
		var r: Rect2i = HILLS[i]
		var done := (i + h) % 5 == 0             # 다 차서 흙과 풀로 덮은 산
		b.append({"r": r, "z": 0.0, "roof": "mound", "rise": 250.0 + float((i * 83 + h * 37) % 150), "top": "sod" if done else "trash", "tint": ("a08a5c" if dry else "5f7a42") if done else "8a8272", "trim": "6a6254", "skin": "edge", "tone": ["6a6254", "4a443a"], "solid": true, "soft": true})
	# 저울과 사무실, 분류장
	var k := Amenity.dress(one)
	var office := Rect2i(104, 10, 16, 10)
	b.append({"r": office, "z": 124.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "dcd6c4"})
	var shed := Rect2i(72, 100, 44, 20)
	b.append({"r": shed, "z": 214.0, "roof": "gable_u", "rise": 70.0, "top": "tin", "tint": "7f9a92", "trim": "5a6a66", "skin": "ribs2", "tone": ["b8c4c0", "7f9a92"], "inner": "9aa49e"})
	f.append_array([[office, Stations.MARBLE], [shed, Stations.PLATFORM], [Rect2i(74, 14, 14, 9) if h % 2 else Rect2i(104, 23, 16, 9), Harbor.WATER]])
	out["doors"].append_array([Rect2i(104, 14, 1, 2), Rect2i(110, 19, 2, 1), Rect2i(84, 100, 8, 1), Rect2i(100, 100, 8, 1), Rect2i(72, 108, 1, 4)])
	b.append({"r": Rect2i(87, 4, 17, 2), "z": 190.0, "lift": 48.0, "roof": "flat", "rise": 0.0, "step": Vector2i(16, 1), "post": "4a6a5a", "stout": true, "top": "tin", "tint": "3a5a4a", "trim": "e8d8a0", "skin": "edge", "tone": ["3f6a56", "e8d8a0"]})
	Amenity.word(out, "am_dump", 95.5, 4.0, 150.0, 11.0, "244438")
	Amenity.word(out, "am_weigh", 104.0, 14.5, 92.0, 4.0, "244438", "w")
	return out


static func _lay_dump(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	for r: Rect2i in [Rect2i(3, 7, 85, 1), Rect2i(103, 7, 86, 1), Rect2i(3, 8, 1, 60), Rect2i(3, 72, 1, 53), Rect2i(188, 8, 1, 117), Rect2i(3, 125, 96, 1), Rect2i(104, 125, 85, 1)]:
		Airport._strip(s, one, r, "F")
	for e: Array in [["compactor", 80, 31], ["compactor", 126, 60], ["bintruck", 63, 50], ["bintruck", 92, 24], ["excavator", 64, 68], ["conex", 108, 24], ["toiletbox", 121, 12], ["bintruck", 104, 90]]:
		var size: Array = Themes.SIZE[e[0]]
		if e[1] in [126, 63, 64, 92]:
			Airport._put_as(s, one, e[0], e[1], e[2], Vector2i(size[1], size[0]))
		else:
			Amenity.put(s, one, e[0], e[1], e[2])
	for e: Array in [[60, 26], [124, 40], [132, 70], [60, 72], [126, 92], [70, 96], [184, 66]]:
		Amenity.put(s, one, "ventpipe", e[0], e[1])
	for i in 26:                               # 다지지 않은 더미들
		Amenity.put(s, one, "trashheap%d" % (i % 2), rng.randi_range(6, 178), [66, 70, 119, 12, 38, 96][i % 6] + rng.randi_range(0, 3))
	for e: Array in [[76, 106], [84, 112], [96, 106], [106, 112]]:
		Amenity.put(s, one, "trashheap1", e[0], e[1])
	Amenity.put(s, one, "frontdesk", 107, 13)
	for i in 9:
		Airport._car(s, rng, one, "any" if i % 3 else "truck", [66, 128, 74, 112, 65, 128, 96, 90, 150][i], [40, 54, 92, 34, 106, 104, 32, 91, 71][i], Vector2(0.2 * (i % 3 - 1), -1) if i in [0, 1, 4, 5, 6] else Vector2(1, 0.1), 0.9)
	Amenity.piles(s, one, [[116, 13, {"can": 2, "water": 2}], [115, 17, {"filter": 1, "bandage": 1}], [76, 103, {"scrap": 6, "part": 2}], [112, 116, {"glassbottle": 4, "scrap": 3}], [90, 116, {"plank": 5}], [66, 110, {"scrap": 5}]])
	Amenity.note(s, one, 106, 17, NOTES_DUMP, 0)
	Amenity.note(s, one, 88, 104, NOTES_DUMP, 1)
	Amenity.note(s, one, 66, 80, NOTES_DUMP, 2)
	Amenity.litter(s, rng, one, Rect2i(62, 9, 70, 112), 60, ["trash", "trash", "tires", "trash", "drum"])
	Amenity.litter(s, rng, one, Rect2i(5, 9, 180, 14), 30)
	Amenity.foes(s, rng, one, Rect2i(62, 24, 70, 98), 26)
	Amenity.foes(s, rng, one, Rect2i(73, 101, 42, 18), 7, 0.6)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(one["kind"]):
		"gas":
			if small(one):
				_lay_hut(s, rng, one)
			else:
				_lay_gas(s, rng, one)
		"junk": _lay_junk(s, rng, one)
		"dump": _lay_dump(s, rng, one)
