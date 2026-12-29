class_name Roadside
extends RefCounted
## 고속도로의 요금소와 휴게소 (고속도로는 highway.gd). 덩이로 짓는 틀은 grand.gd, 도면의 말은 amenity.gd와 같아요.
## 도면의 u는 길과 나란한 쪽이에요. 요금소는 길이 지나는 구역에 바로 서고, 휴게소는 길 옆의 빈 구역을 하나 써요 (v = 0이 길 쪽).
## 공장 도시와 사막 도시, 바닷가 놀이 도시는 통행료를 안 받아서 요금소가 없어요. 휴게소는 여섯 곳이고 곳마다 파는 것과 사정이 달라요.

## 요금소가 서는 도시: 지붕
const TOLL := {
	"그레이하버": {"roof": "arch_v", "rise": 70.0, "z": 176.0, "top": "tin", "tint": "4a6a58", "post": "3c5748", "stout": true, "trim": "8aa894"},
	"레드필드": {"roof": "fly_v", "rise": 70.0, "z": 178.0, "top": "flat", "tint": "2c2436", "post": "e84a9a", "trim": "4ad8ff"},
	"애쉬포드": {"roof": "ogee_v", "rise": 92.0, "z": 168.0, "top": "slate", "tint": "4a6ab8", "post": "f0c8d8", "stout": true, "trim": "f0d890"},
	"파인릿지": {"roof": "gable_v", "rise": 96.0, "z": 160.0, "top": "tin", "tint": "4e5e42", "post": "7a5638", "stout": true, "trim": "c8a878"},
	"스톤크릭": {"roof": "arch_v", "rise": 60.0, "z": 166.0, "top": "copper", "tint": "6f9a86", "post": "d8ccb0", "stout": true, "trim": "e6d8b4"},
	"메이플턴": {"roof": "gable_v", "rise": 80.0, "z": 164.0, "top": "slate", "tint": "5a6066", "post": "a05a44", "stout": true, "trim": "f0e8d8"},
	"포그헤이븐": {"roof": "vault_u", "n": 4, "rise": 62.0, "z": 166.0, "top": "lead", "tint": "dfe8ea", "post": "ffffff", "trim": "6a9ab8", "sign": "2f6f8a"},
}
const ISLES := [26, 31, 36]                # 요금 받는 섬이 선 줄
## 휴게소 여섯: [이름, 어울리는 도시들, 몸통, 지붕의 재료, 지붕의 색, 벽, 벽의 색 둘, 도드라진 색]
const REST := [
	["화물차 휴게소", ["아이언턴", "폭스런"], "saw", "tin", "7a5a48", "panel", ["b09a84", "7a4a34"], "e8a02c"],
	["숲속 휴게소", ["파인릿지", "메이플턴"], "gable", "tin", "4e5e42", "planks", ["9a7450", "6e5238"], "3f7a4a"],
	["불야성 휴게소", ["레드필드"], "fly", "flat", "2c2436", "ribs2", ["3a3048", "e84a9a"], "e84a9a"],
	["바다 전망 휴게소", ["포그헤이븐", "샌디코브"], "vault", "lead", "dfe8ea", "panel", ["f4f6f6", "9ac0d0"], "2f7f9a"],
	["강변 휴게소", ["그레이하버", "스톤크릭"], "arch", "copper", "6f9a86", "brick", ["a86a50", "e0d0b0"], "8a3a2a"],
	["별궁 휴게소", ["애쉬포드"], "hip", "slate", "4a6ab8", "panel", ["f0d8e0", "c890a8"], "b04a7a"],
]
const SIGNS := {                          # 요금소의 번호는 civic.gd의 LOOK 차례
	"toll_0": "그레이하버 요금소", "toll_5": "레드필드 요금소", "toll_1": "애쉬포드 요금소", "toll_4": "파인릿지 요금소", "toll_7": "스톤크릭 요금소",
	"toll_8": "메이플턴 요금소", "toll_9": "포그헤이븐 요금소",
	"rest_0": "화물차 휴게소", "rest_1": "숲속 휴게소", "rest_2": "불야성 휴게소", "rest_3": "바다 전망 휴게소", "rest_4": "강변 휴게소", "rest_5": "별궁 휴게소",
	"rest_wc": "화장실", "rest_oil": "주유",
}
const NOTES_TOLL: Array[String] = [
	"요금소 근무 일지\n\n14시. 줄이 산 너머까지 보인다.\n15시. 요금을 안 받기로 했다. 그래도 줄은 안 줄어든다.\n16시. 차단기를 떼어 냈다. 내가 할 수 있는 건 다 했다.",
	"부스 유리에 붙은 쪽지\n\n잔돈은 됐습니다. 대신 뒤에 오는 은색 차에\n먼저 간다고 전해 주세요.",
	"통행권 뒷면의 글\n\n들어온 곳: 집.\n나갈 곳:\n\n빈칸으로 두고 간다.",
	"무전 받아 적은 종이\n\n상행선 전부 막힘. 하행선도 막힘.\n걸어가는 사람들을 막지 말 것.\n막을 수도 없음.",
]
const NOTES_REST: Array[String] = [
	"휴게소 게시판의 쪽지들\n\n엄마, 여기서 이틀 기다렸어. 외할머니네로 갈게.\n그 밑에 다른 글씨.\n엄마 왔다 간다. 하루 차이다.",
	"기사 식당의 외상 장부\n\n우동 둘. 갚음.\n우동 하나. 갚음.\n우동 쉰네 그릇. 이름 안 적음. 다들 떨고 있었다.",
	"화물차 운전석의 녹음을 받아 적은 종이\n\n나는 냉동고기를 싣고 있다. 문을 열어 두고 간다.\n상하기 전에 누구라도 먹어라.\n아니, 냄새를 맡고 오는 놈들이 먼저겠구나.",
	"관리실 칠판\n\n주차 412대. 자리는 180대.\n화장실 물 끊김. 자판기 비었음.\n마이크로 부를 이름이 너무 많음.",
	"안내소의 방송 원고\n\n아이를 찾습니다. 노란 장화를 신었습니다.\n\n같은 문장이 마흔 번 적혀 있다. 장화 색만 다르다.",
	"벤치에 새긴 글\n\n여기까지 온 것도 장하다.",
]


static func has(kind: String) -> bool:
	return kind == "toll" or kind == "rest"


static func title(one: Dictionary) -> String:
	return "%s 요금소" % one["name"] if one["kind"] == "toll" else String(REST[one["n"]][0])


# ---------------------------------------------------------------- 자리 (highway.gd의 claim이 불러요)

static func claim(plan: Region) -> void:
	for name: String in TOLL:
		var town := _town(plan, name)
		if town < 0:
			continue
		var best := INF
		var pick := Vector2i(-1, -1)
		for k: Vector2i in plan.ways:
			var d := _gap(plan, k, town)
			if d >= 2.0 and d < 26.0 and absf(d - 6.0) < best and int(plan.ways[k]["gate"]) == town and _plain(plan, k):
				best = absf(d - 6.0)
				pick = k
		if pick.x >= 0:
			_settle(plan, "toll", pick, 0 if Highway.flat(plan.ways[pick]["bits"]) else 1, town, 0)
	for n in REST.size():
		var best := INF
		var pick := {}
		for name: String in REST[n][1]:
			var town := _town(plan, name)
			if town < 0:
				continue
			for k: Vector2i in plan.ways:
				var d := absf(_gap(plan, k, town) - 14.0) + (20.0 if name != REST[n][1][0] else 0.0)
				if _gap(plan, k, town) < 5.0 or d >= best or d > 60.0 or not _plain(plan, k):
					continue
				var along := Highway.flat(plan.ways[k]["bits"])
				for side: int in [-1, 1]:                 # 정면이 보이는 북쪽과 서쪽을 먼저
					var at := k + (Vector2i(0, side) if along else Vector2i(side, 0))
					if not Grand.vacant(plan, at) or plan.ways.has(at) or plan.ash_at(at) > 0:
						continue
					best = d
					pick = {"way": k, "at": at, "face": (2 if side < 0 else 0) if along else (3 if side < 0 else 1), "town": town, "side": side}
					break
		if not pick.is_empty():
			_settle(plan, "rest", pick["at"], pick["face"], pick["town"], n)
			plan.ways[pick["way"]]["rest"] = pick["side"]


static func _town(plan: Region, name: String) -> int:
	for i in plan.towns.size():
		if plan.towns[i]["name"] == name:
			return i
	return -1


static func _gap(plan: Region, k: Vector2i, town: int) -> float:
	var t: Dictionary = plan.towns[town]
	return Vector2(t["x"] - k.x, t["y"] - k.y).length() - float(t["r"])


## 곧고 땅에 붙어 있고 아무것도 안 만나는 구역
static func _plain(plan: Region, k: Vector2i) -> bool:
	var one: Dictionary = plan.ways[k]
	return one["bits"] in [Highway.E | Highway.W, Highway.N | Highway.SO] and (one["ups"] as Array).is_empty() and not one.has("rest") and plan.kind_at(k) == Region.WILD and plan.roads_at(k) == 0 and not plan.ports.has(k) and not plan.lines.has(k) and not plan.is_wet(k) and plan.ash_at(k) == 0


static func _settle(plan: Region, kind: String, at: Vector2i, face: int, town: int, n: int) -> void:
	var name: String = plan.towns[town]["name"]
	Grand.settle(plan, {"kind": kind, "at": at, "size": Vector2i.ONE, "long": 1, "deep": 1, "face": face, "town": town, "name": name, "rows": [kind], "t0": 0, "t1": 0, "mid": 0, "look": Amenity.look_of(name), "n": n, "way": []}, "am_")


# ---------------------------------------------------------------- 도면

static func book(one: Dictionary) -> Dictionary:
	return _toll(one) if one["kind"] == "toll" else _rest(one)


static func _toll(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 64, 64), Airport.GRASS]], "marks": []}
	var st: Dictionary = TOLL[one["name"]]
	var f: Array = out["floors"]
	f.append([Rect2i(12, 20, 40, 24), Airport.ROAD])      # 넓어지는 마당
	f.append([Rect2i(0, 26, 64, 12), Airport.ROAD])
	for v: int in ISLES:
		f.append([Rect2i(25, v, 14, 1), Stations.PLATFORM])
	out["blocks"].append({"r": Rect2i(27, 19, 9, 26), "lift": 26.0, "step": Vector2i(5, 1), "skin": "edge", "tone": [st["tint"], st["trim"]]}.merged(st))
	Amenity.word(out, "toll_%d" % one["look"], 36.0, 32.0, float(st["z"]) - 21.0, 17.0, st.get("sign", st["tint"]), "e")
	Amenity.word(out, "toll_%d" % one["look"], 27.0, 32.0, float(st["z"]) - 21.0, 17.0, st.get("sign", st["tint"]), "w")
	# 사무소
	var k := Amenity.dress(one)
	var hut := Rect2i(23, 48, 17, 9)
	out["blocks"].append({"r": hut, "z": 118.0, "roof": "flat", "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "e4e0d4"}.merged(Schools.roof_of(k[0], 2), true))
	f.append_array([[hut, Stations.MARBLE], [Rect2i(22, 45, 19, 3), Airport.LOT]])
	out["doors"].append_array([Rect2i(30, 48, 2, 1), Rect2i(39, 52, 1, 2)])
	return out


static func _rest(one: Dictionary) -> Dictionary:
	var r: Array = REST[one["n"]]
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 64, 64), Airport.GRASS]], "marks": []}
	var f: Array = out["floors"]
	var b: Array = out["blocks"]
	f.append_array([[Rect2i(17, 0, 6, 8), Airport.ROAD], [Rect2i(43, 0, 6, 8), Airport.ROAD], [Rect2i(4, 6, 56, 22), Airport.LOT], [Rect2i(4, 28, 56, 5), Stations.PLAZA]])
	var body := {"top": r[3], "tint": r[4], "trim": "f0ece0", "skin": r[5], "tone": r[6], "inner": "e8e2d4"}
	var form: Dictionary = {"saw": {"roof": "saw_u", "n": 4, "rise": 34.0}, "gable": {"roof": "gable_u", "rise": 84.0}, "fly": {"roof": "fly_u", "rise": 66.0}, "vault": {"roof": "vault_u", "n": 5, "rise": 40.0},
		"arch": {"roof": "arch_u", "rise": 58.0}, "hip": {"roof": "hip", "rise": 64.0}}[r[2]]
	var hall := Rect2i(7, 33, 36, 16)
	b.append(body.merged({"r": hall, "z": 148.0}).merged(form))
	if int(one["n"]) == 5:                      # 별궁의 뾰족탑 둘
		for u: int in [7, 38]:
			b.append(body.merged({"r": Rect2i(u, 33, 5, 5), "z": 236.0, "roof": "spire", "rise": 120.0, "skin": "tower", "over": true}))
	elif int(one["n"]) == 2:
		b.append(body.merged({"r": Rect2i(22, 33, 6, 5), "z": 330.0, "roof": "flat", "over": true}))
	elif int(one["n"]) == 3:                    # 바다가 보이는 망루
		b.append(body.merged({"r": Rect2i(36, 42, 7, 7), "z": 300.0, "roof": "dome", "rise": 44.0, "over": true}))
	b.append({"r": Rect2i(8, 30, 34, 3), "z": 108.0, "lift": 12.0, "roof": "flat", "step": Vector2i(8, 1), "post": "e4e4de", "top": "flat", "tint": r[7], "trim": "f0ece0", "skin": "edge", "tone": [r[7], "f0ece0"]})
	Amenity.word(out, "rest_%d" % one["n"], 25.0, 33.0, 118.0, 13.0, r[7])
	# 화장실
	var wash := Rect2i(48, 34, 12, 11)
	b.append(body.merged({"r": wash, "z": 112.0, "roof": "flat", "top": "flat"}))
	Amenity.word(out, "rest_wc", 54.0, 34.0, 88.0, 5.0, r[7])
	f.append_array([[hall, Stations.MARBLE], [wash, Stations.PLATFORM]])
	out["walls"].append_array([Rect2i(8, 43, 14, 1), Rect2i(26, 43, 16, 1), Rect2i(53, 36, 1, 8)])
	out["doors"].append_array([Rect2i(15, 33, 3, 1), Rect2i(31, 33, 3, 1), Rect2i(22, 48, 2, 1), Rect2i(14, 43, 2, 1), Rect2i(34, 43, 2, 1), Rect2i(50, 34, 2, 1), Rect2i(56, 34, 2, 1)])
	# 주유하는 지붕
	b.append({"r": Rect2i(44, 48, 17, 11), "z": 172.0, "lift": 22.0, "roof": "flat", "step": Vector2i(13, 1), "post": "d8d8d0", "top": "tin", "tint": r[4], "trim": r[7], "skin": "edge", "tone": [r[7], "f0ece0"]})
	f.append_array([[Rect2i(41, 46, 22, 16), Airport.LOT], [Rect2i(60, 20, 3, 30), Airport.ROAD], [Rect2i(49, 52, 8, 4), Stations.PLATFORM]])
	Amenity.word(out, "rest_oil", 52.0, 48.0, 154.0, 5.0, r[7])
	Amenity.word(out, "rest_oil", 61.0, 53.0, 154.0, 5.0, r[7], "e")
	# 큰 차의 칸과 작은 차의 칸
	for i in 7:
		out["marks"].append([7.0 + i * 4.0, 9.5, 0.16, 7.0, Airport.WHITE])
	for i in 9:
		out["marks"].append([34.0 + i * 3.0, 20.0, 0.16, 6.0, Airport.WHITE])
	return out


# ---------------------------------------------------------------- 차려 놓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	if one["kind"] == "toll":
		_lay_toll(s, rng, one)
	else:
		_lay_rest(s, rng, one)


static func _lay_toll(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	for v: int in ISLES:
		Airport._put_as(s, one, "tollbooth", 30, v, Vector2i(4, 1))
	Amenity.put(s, one, "frontdesk", 26, 51)
	Amenity.put(s, one, "filewall", 24, 49)
	Amenity.piles(s, one, [[37, 50, {"money": rng.randi_range(60, 160)}], [25, 54, {"water": 1, "juice": 1}], [36, 54, {"battery": 2, "journal": 1}], [35, 25, {"money": rng.randi_range(15, 50)}]])
	Amenity.note(s, one, 32, 50, NOTES_TOLL, 0)
	Amenity.note(s, one, 28, 24, NOTES_TOLL, 1)
	for e: Array in [[14, 23], [14, 41], [48, 23], [48, 41]]:
		Airport._drop(s, one, "lightpost", e[0], e[1])
	# 칸마다 줄지어 섰다가 버려진 차들
	for e: Array in [[18, 34, 1], [12, 34, 1], [21, 39, 1], [44, 29, -1], [50, 29, -1], [43, 23, -1], [19, 29, -1]]:
		if rng.randf() < 0.7:
			Airport._car(s, rng, one, ["any", "any", "van", "truck"][rng.randi_range(0, 3)], e[0], e[1], Vector2(e[2], 0.04), 0.5)
	Airport._trees(s, rng, one, Rect2i(2, 2, 60, 15), 0.05)
	Airport._trees(s, rng, one, Rect2i(43, 47, 18, 14), 0.06)
	Amenity.litter(s, rng, one, Rect2i(10, 21, 44, 22), 10, ["trash", "cone", "blood", "luggage"])
	Amenity.foes(s, rng, one, Rect2i(10, 21, 44, 22), 9)
	Amenity.foes(s, rng, one, Rect2i(25, 50, 13, 5), 2, 0.8)


static func _lay_rest(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var n: int = one["n"]
	# 먹는 곳
	Amenity.put(s, one, "foodcounter", 9, 39)
	Amenity.put(s, one, "foodcounter", 20, 39)
	for e: Array in [[10, 35], [21, 35], [26, 35]]:
		Amenity.put(s, one, "foodtable", e[0], e[1])
	Amenity.put(s, one, "mallshelf", 34, 38)
	Amenity.put(s, one, "mallshelf", 34, 41)
	Amenity.put(s, one, "atm", 40, 34)
	Amenity.put(s, one, "mallmap", 20, 34)
	# 주방과 창고
	for e: Array in [["freezer", 9, 46], ["shelf", 12, 47]]:
		if Traces.THINGS.has(e[0]):
			Airport._drop(s, one, e[0], e[1], e[2])
	Amenity.put(s, one, "fuelisle", 50, 53)
	Amenity.put(s, one, "priceboard", 52, 2)
	Amenity.piles(s, one, [[18, 45, {"ramen": 3, "water": 2}], [28, 46, {"can": 3, "food": 2}], [38, 46, {"butane": 2, "burner": 1}], [40, 41, {"juice": 2, "food": 1}], [50, 40, {"soap": 1, "water": 2}], [57, 42, {"bandage": 2}], [30, 41, {"money": rng.randi_range(20, 70)}]])
	Amenity.note(s, one, 19, 37, NOTES_REST, n)
	Amenity.note(s, one, 32, 45, NOTES_REST, n + 1)
	Amenity.note(s, one, 45, 31, NOTES_REST, n + 2)
	for u: int in [6, 30, 58]:
		Airport._drop(s, one, "lightpost", u, 28)
	# 곳마다 다른 것
	match n:
		0:                                        # 화물차 휴게소: 짐칸이 줄지어 서 있어요
			for u: int in [9, 13, 17, 25, 29]:
				Airport._car(s, rng, one, "truck", u, 13, Vector2(0, -1), 0.4)
			for e: Array in [["container", 6, 52], ["container", 6, 55], ["pipestack", 14, 52], ["bintruck", 28, 53], ["timberpile", 14, 58]]:
				Amenity.put(s, one, e[0], e[1], e[2])
			Amenity.piles(s, one, [[11, 51, {"tire": 2, "part": 3}], [24, 56, {"fuel": 1}], [40, 52, {"carbattery": 1}]])
		1:                                        # 숲속: 오두막과 나무 식탁
			for e: Array in [["picnic", 7, 52], ["picnic", 14, 54], ["picnic", 21, 52], ["aframe", 30, 52], ["firering", 26, 58], ["logpile", 38, 54]]:
				Amenity.put(s, one, e[0], e[1], e[2])
			Airport._trees(s, rng, one, Rect2i(3, 50, 37, 13), 0.12)
		2:                                        # 불야성: 밤새 놀던 곳
			for e: Array in [["photobooth", 35, 35], ["dice", 40, 30], ["starsign", 10, 3], ["cactus", 6, 30], ["cactus", 46, 30], ["popcorn", 8, 53], ["pzneon", 22, 50]]:
				Amenity.put(s, one, e[0], e[1], e[2])
		3:                                        # 바다 전망: 돛배와 그늘막
			for e: Array in [["anchormark", 8, 53], ["parasol", 18, 53], ["parasol", 23, 55], ["parasol", 28, 53], ["dinghy", 33, 56], ["buoys", 16, 58], ["mallkiosk", 24, 58]]:
				Amenity.put(s, one, e[0], e[1], e[2])
		4:                                        # 강변: 군이 차렸던 대피소
			for e: Array in [["bigtent", 7, 52], ["bigtent", 15, 52], ["bigtent", 23, 52], ["toiletbox", 32, 52], ["toiletbox", 35, 52], ["medcab", 36, 35], ["bigtent", 7, 57], ["cot", 16, 59]]:
				if Plants.has(e[0]) or Themes.SIZE.has(e[0]):
					Amenity.put(s, one, e[0], e[1], e[2])
			Airport._car(s, rng, one, "armytruck", 27, 59, Vector2(1, 0), 0.4)
			Airport._car(s, rng, one, "ambulance", 39, 12, Vector2(0, -1), 0.4)
			Amenity.piles(s, one, [[12, 51, {"bandage": 3, "painkiller": 1}], [20, 57, {"antibiotic": 1, "water": 2}], [31, 56, {"can": 4}]])
		5:                                        # 별궁: 놀이공원 가는 길의 사진 찍는 곳
			for e: Array in [["carousel", 8, 51], ["mushroom", 20, 52], ["lollipop", 26, 53], ["lollipop", 28, 57], ["topiary", 31, 52], ["topiary", 34, 55], ["photobooth", 35, 35], ["mushroom", 22, 58]]:
				Amenity.put(s, one, e[0], e[1], e[2])
	if n != 0:
		for u: int in [9, 17, 25]:
			Airport._car(s, rng, one, ["bus", "truck", "bus", "camper"][rng.randi_range(0, 3)], u, 13, Vector2(0, -1), 0.45)
	for i in 8:
		if rng.randf() < 0.6:
			Airport._car(s, rng, one, "any", 35.2 + i * 3.0, 23, Vector2(0, 1), 0.45)
	Airport._car(s, rng, one, "any", 52, 50, Vector2(1, 0.05), 0.4)
	Airport._trees(s, rng, one, Rect2i(1, 1, 14, 4), 0.08)
	Amenity.litter(s, rng, one, Rect2i(6, 7, 52, 25), 14, ["trash", "luggage", "blood", "trash"])
	Amenity.litter(s, rng, one, Rect2i(9, 34, 32, 8), 6, ["trash", "blood"])
	Amenity.foes(s, rng, one, Rect2i(6, 7, 52, 25), 11)
	Amenity.foes(s, rng, one, Rect2i(9, 34, 32, 13), 8, 0.5)
	Amenity.foes(s, rng, one, Rect2i(49, 35, 10, 9), 3, 0.7)
