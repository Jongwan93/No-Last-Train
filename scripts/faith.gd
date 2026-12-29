class_name Faith
extends RefCounted
## 도시마다 하나씩 있는 큰 교회. 시내의 구역 하나를 써요. 제일 큰 도시에는 교회 대신 산 위의 절이 있어요 (temple.gd).
## 앞마당 → 문간 → 긴 의자가 늘어선 본당 → 제단과 뒤의 후진. 옆에는 묘지, 다른 옆에는 뜰.
## 생김새는 도시마다 달라요: form = 몸통을 쌓는 법, 나머지는 벽, 벽의 색 둘, 지붕의 재료와 색, 테두리.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const NAVE := Rect2i(20, 12, 26, 34)
const APSE := Rect2i(26, 45, 14, 9)
const LOOK := {
	"애쉬포드": ["cathedral", "gothic", ["8a4434", "20282c"], "slate", "444c54", "dccca8", "애쉬포드 대성당"],
	"밀브룩": ["belfry", "gothic", ["a8683e", "2f3a40"], "tile", "84462f", "f0ece0", "밀브룩 종루 교회"],
	"아이언턴": ["brutal", "brutal", ["a39e92", "20262a"], "flat", "8d8a80", "b4afa2", "아이언턴 노동자 교회"],
	"파인릿지": ["aframe", "timber", ["94683e", "2a3a34"], "green", "6a8a48", "c89a66", "파인릿지 숲속 교회"],
	"레드필드": ["shard", "glassband", ["2a2430", "7a3a6a"], "glass", "8a6aa8", "e8b84a", "레드필드 유리 예배당"],
	"노스게이트": ["giwa", "plaster", ["ece6d6", "6a4a34"], "giwa", "454b53", "8a6a4a", "노스게이트 기와 교회"],
	"스톤크릭": ["triple", "palace", ["ece6d8", "2c363e"], "slate", "4c5660", "ffffff", "스톤크릭 대성당"],
	"메이플턴": ["dome", "palace", ["d8cbb0", "30383e"], "copper", "78a08c", "f0e8d8", "메이플턴 돔 교회"],
	"포그헤이븐": ["sail", "grid", ["f4f6f6", "3a6a86"], "glass", "a8c8d4", "ffffff", "포그헤이븐 돛 교회"],
	"샌디코브": ["mission", "tower", ["f6ead4", "3a6a7a"], "tile", "c07048", "ffffff", "샌디코브 바닷가 성당"],
	"웨스트엔드": ["mission", "tower", ["d8b088", "4a3424"], "tile", "9a5434", "e8cca4", "웨스트엔드 선교 교회"],
	"레이크뷰": ["steeple", "planks", ["f4f4f0", "2f4454"], "slate", "4f5c68", "ffffff", "레이크뷰 하얀 교회"],
	"올드밀": ["onion", "palace", ["f4ecd8", "4a4034"], "copper", "6a9a84", "d8b878", "올드밀 양파탑 교회"],
	"브라이어": ["steeple", "planks", ["b8402f", "f0e8d8"], "tin", "8f9598", "f8f0e0", "브라이어 들녘 교회"],
	"콜드워터": ["aframe", "ribs2", ["dfe6e2", "3f6a6a"], "lead", "86a2a0", "f0f4f0", "콜드워터 샘터 교회"],
	"하츠빌": ["steeple", "arcade", ["9a5040", "f0e8d8"], "slate", "565860", "fff8e8", "하츠빌 언덕 교회"],
	"던모어": ["tower", "arcade", ["a8a090", "262e33"], "slate", "4a5056", "d8d0c0", "던모어 대학 교회"],
	"엘름허스트": ["giwa", "plaster", ["f4eee0", "8a3a2a"], "giwa", "5a6064", "2f7f6c", "엘름허스트 한옥 교회"],
	"폭스런": ["west", "planks", ["c0a884", "4a3a2c"], "tin", "8a5a40", "f0e0c0", "폭스런 판자 교회"],
	"글렌데일": ["onion", "timberframe", ["f0ead8", "6a4630"], "slate", "464e54", "a8744a", "글렌데일 산마을 교회"],
	"헤이즐턴": ["belfry", "arcade", ["7e4a3c", "242a2d"], "tin", "60666a", "b89a80", "헤이즐턴 벽돌 교회"],
}
const SIGNS := {
	"fa_0": "애쉬포드 대성당", "fa_1": "밀브룩 종루 교회", "fa_2": "아이언턴 노동자 교회", "fa_3": "파인릿지 숲속 교회", "fa_4": "레드필드 유리 예배당", "fa_5": "노스게이트 기와 교회", "fa_6": "스톤크릭 대성당",
	"fa_7": "메이플턴 돔 교회", "fa_8": "포그헤이븐 돛 교회", "fa_9": "샌디코브 바닷가 성당", "fa_10": "웨스트엔드 선교 교회", "fa_11": "레이크뷰 하얀 교회", "fa_12": "올드밀 양파탑 교회", "fa_13": "브라이어 들녘 교회",
	"fa_14": "콜드워터 샘터 교회", "fa_15": "하츠빌 언덕 교회", "fa_16": "던모어 대학 교회", "fa_17": "엘름허스트 한옥 교회", "fa_18": "폭스런 판자 교회", "fa_19": "글렌데일 산마을 교회", "fa_20": "헤이즐턴 벽돌 교회",
}
const NOTES: Array[String] = [
	"주보 뒷면\n\n이번 주 예배는 쉽니다.\n다음 주 예배도 쉽니다.\n\n그 아래 연필로. 매일 모이고 있습니다. 옆문으로 오세요.",
	"고해실에 남은 글\n\n물린 걸 숨겼습니다.\n여기 앉아서 문을 잠갔습니다.\n두드려도 열지 마세요. 저일 수도 있고 아닐 수도 있습니다.",
	"종지기의 쪽지\n\n종을 치면 산 사람도 오고 저것들도 온다.\n산 사람이 더 많이 오던 날까지는 쳤다.",
	"묘지 관리 장부\n\n이달 새 무덤 마흔일곱.\n빈 무덤 열둘.\n\n판 건 우리가 아니다. 안에서 나왔다.",
	"헌금함의 종이\n\n가져가세요. 갚지 않아도 됩니다.\n대신 다음 사람 몫을 하나 남겨 주세요.",
	"성가대 악보에 적힌 글\n\n소리 내지 말고 부를 것.\n입만 벌려도 다 같이 부르면 들린다.",
]


static func title(one: Dictionary) -> String:
	return LOOK[one["name"]][6]


static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		var name: String = plan.towns[i]["name"]
		if not LOOK.has(name) or i == 0 and plan.relief != null:
			continue
		var taken: Array[Vector2i] = []
		for o: Dictionary in plan.grands:
			if o["kind"] in ["cop", "fire"] and o["town"] == i:
				taken.append(o["at"])
		var one := Civic.find(plan, i, "church", 0.34, taken, 3)
		if one.is_empty():
			push_warning("교회 자리가 없어요: %s" % name)
			continue
		one["look"] = LOOK.keys().find(name)
		Grand.settle(plan, one, "fa_")


# ---------------------------------------------------------------- 도면

static func _cross(out: Dictionary, r: Rect2i, z: float, h := 60.0, col := "d8b45a") -> void:
	out["signs"].append({"what": "cross", "at": Vector2(r.position) + Vector2(r.size) * 0.5, "z": z, "h": h * 1.7, "col": col, "late": r.size.x / 2 + r.size.y / 2})


static func book(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var k: Array = LOOK[one["name"]]
	out["floors"].append_array([[Rect2i(16, 0, 34, 12), Stations.PLAZA], [NAVE, Stations.MARBLE], [APSE, Stations.MARBLE], [Rect2i(52, 0, 4, 56), Stations.PLAZA], [Rect2i(46, 28, 8, 3), Stations.PLAZA], [Rect2i(0, 0, 7, 64), Grand.KEEP], [Rect2i(0, 57, 64, 7), Grand.KEEP]])
	out["doors"].append_array([Rect2i(30, 12, 6, 1), Rect2i(28, 45, 10, 1), Rect2i(45, 28, 1, 3), Rect2i(20, 38, 1, 2)])
	for v: int in [20, 28, 36]:
		out["posts"].append(Rect2i(23, v, 1, 1))
		if v < 36:                       # 제단 쪽은 파이프오르간 자리
			out["posts"].append(Rect2i(42, v, 1, 1))
	var b: Array = out["blocks"]
	var body := {"r": NAVE, "z": 200.0, "roof": "gable_v", "rise": 170.0, "top": k[3], "tint": k[4], "trim": k[5], "skin": k[1], "tone": k[2], "inner": "e0d8c8", "post": k[5]}
	var add := func(r: Rect2i, more := {}) -> void: b.append(body.merged({"r": r}, true).merged(more, true))
	var on := func(r: Rect2i, more: Dictionary) -> void: b.append(body.merged({"r": r, "over": true}, true).merged(more, true))
	var rock := func(r: Rect2i, more: Dictionary) -> void: b.append(body.merged({"r": r, "solid": true}, true).merged(more, true))
	var sign := Vector3(33, 12, 142)       # 정문 위의 이름
	var wide := 11.0
	match String(k[0]):
		"cathedral":                       # 쌍탑, 옆 회랑, 십자로 가로지른 날개, 한가운데의 첨탑
			add.call(NAVE, {"z": 170.0, "rise": 40.0})
			on.call(Rect2i(24, 12, 18, 34), {"z": 330.0, "rise": 190.0})
			on.call(Rect2i(20, 30, 26, 10), {"z": 320.0, "roof": "gable_u", "rise": 170.0})
			add.call(APSE, {"z": 250.0, "roof": "hip", "rise": 130.0})
			for u: int in [15, 43]:
				rock.call(Rect2i(u, 10, 8, 8), {"z": 600.0, "roof": "flat", "skin": "tower"})
				on.call(Rect2i(u + 1, 11, 6, 6), {"z": 690.0, "roof": "spire", "rise": 470.0, "skin": "arcade"})
				_cross(out, Rect2i(u + 1, 11, 6, 6), 1156.0, 54.0)
				for q: Vector2i in [Vector2i(0, 0), Vector2i(7, 0), Vector2i(7, 7), Vector2i(0, 7)]:
					on.call(Rect2i(Vector2i(u, 10) + q, Vector2i(1, 1)), {"z": 650.0, "roof": "spire", "rise": 110.0, "skin": "edge"})
			on.call(Rect2i(31, 33, 4, 4), {"z": 540.0, "roof": "spire", "rise": 420.0, "skin": "edge"})
			_cross(out, Rect2i(31, 33, 4, 4), 956.0, 50.0)
			out["signs"].append({"what": "clock", "at": Vector2(33, 12), "side": "n", "z": 300.0, "r": 40.0, "time": 1.7})
		"triple":                          # 하얀 대성당: 가운데가 높은 세 첨탑
			add.call(NAVE, {"z": 260.0, "rise": 180.0})
			add.call(APSE, {"z": 230.0, "roof": "hip", "rise": 110.0})
			on.call(Rect2i(28, 11, 10, 10), {"z": 540.0, "roof": "flat", "skin": "tower"})
			on.call(Rect2i(29, 12, 8, 8), {"z": 640.0, "roof": "spire", "rise": 560.0, "skin": "arcade"})
			_cross(out, Rect2i(29, 12, 8, 8), 1196.0, 60.0)
			for u: int in [18, 42]:
				rock.call(Rect2i(u, 11, 6, 6), {"z": 480.0, "roof": "spire", "rise": 380.0, "skin": "tower"})
				_cross(out, Rect2i(u, 11, 6, 6), 856.0, 44.0)
			for e: Array in [["n", Vector2(33, 11)], ["e", Vector2(38, 16)]]:
				out["signs"].append({"what": "clock", "at": e[1], "side": e[0], "z": 400.0, "r": 34.0, "time": 1.7})
			sign.y = 11.0
		"belfry":                          # 물가의 높은 종탑 하나
			add.call(NAVE, {"z": 210.0, "rise": 210.0})
			add.call(APSE, {"z": 180.0, "roof": "hip", "rise": 110.0})
			rock.call(Rect2i(9, 12, 11, 11), {"z": 640.0, "roof": "flat", "skin": "tower"})
			on.call(Rect2i(11, 14, 7, 7), {"z": 760.0, "roof": "spire", "rise": 360.0, "skin": "arcade"})
			_cross(out, Rect2i(11, 14, 7, 7), 1116.0, 54.0)
			for e: Array in [["n", Vector2(14.5, 12)], ["e", Vector2(20, 17.5)]]:
				out["signs"].append({"what": "clock", "at": e[1], "side": e[0], "z": 560.0, "r": 42.0, "time": 2.4})
		"tower":                           # 네모난 돌탑과 낮은 지붕의 대학 예배당
			add.call(NAVE, {"z": 250.0, "rise": 110.0})
			add.call(APSE, {"z": 220.0, "roof": "hip", "rise": 80.0})
			on.call(Rect2i(26, 34, 14, 12), {"z": 560.0, "roof": "flat", "skin": "tower"})
			for q: Vector2i in [Vector2i(0, 0), Vector2i(12, 0), Vector2i(12, 10), Vector2i(0, 10)]:
				on.call(Rect2i(Vector2i(26, 34) + q, Vector2i(2, 2)), {"z": 610.0, "roof": "spire", "rise": 90.0, "skin": "tower"})
			_cross(out, Rect2i(26, 34, 14, 12), 558.0, 90.0)
		"steeple":                         # 하얀 널빤지 교회와 뾰족한 종탑
			add.call(NAVE, {"z": 170.0, "rise": 170.0})
			add.call(APSE, {"z": 140.0, "roof": "gable_v", "rise": 90.0})
			on.call(Rect2i(28, 12, 10, 9), {"z": 400.0, "roof": "flat"})
			on.call(Rect2i(29, 13, 8, 7), {"z": 480.0, "roof": "flat", "skin": "arcade", "tone": [k[5], "3a4046"]})
			on.call(Rect2i(30, 13, 6, 6), {"z": 505.0, "roof": "spire", "rise": 450.0, "skin": "edge", "tone": [k[5], "3a4046"]})
			_cross(out, Rect2i(30, 13, 6, 6), 951.0, 46.0)
			out["signs"].append({"what": "clock", "at": Vector2(33, 12), "side": "n", "z": 330.0, "r": 26.0, "time": 3.1})
		"west":                            # 앞벽만 높이 세운 판잣집 교회
			add.call(NAVE, {"z": 140.0, "rise": 120.0})
			add.call(APSE, {"z": 120.0, "roof": "gable_v", "rise": 60.0})
			on.call(Rect2i(20, 12, 26, 2), {"z": 230.0, "roof": "flat"})
			on.call(Rect2i(26, 12, 14, 2), {"z": 300.0, "roof": "flat"})
			on.call(Rect2i(29, 14, 8, 8), {"z": 390.0, "roof": "hip", "rise": 110.0})
			_cross(out, Rect2i(29, 14, 8, 8), 496.0, 60.0, "e8e0d0")
		"mission":                         # 두꺼운 흙벽과 둥근 종탑 둘
			add.call(NAVE, {"z": 210.0, "roof": "arch_v", "rise": 70.0})
			add.call(APSE, {"z": 190.0, "roof": "dome", "rise": 110.0})
			on.call(Rect2i(24, 12, 18, 3), {"z": 330.0, "roof": "arch_v", "rise": 60.0, "top": "flat", "tint": k[2][0]})
			for u: int in [13, 43]:
				rock.call(Rect2i(u, 11, 10, 10), {"z": 340.0, "roof": "flat", "top": "flat", "tint": k[2][0]})
				on.call(Rect2i(u + 1, 12, 8, 8), {"z": 430.0, "roof": "dome", "rise": 90.0, "skin": "arcade"})
				_cross(out, Rect2i(u + 1, 12, 8, 8), 516.0, 44.0)
			_cross(out, Rect2i(31, 12, 4, 3), 388.0, 50.0)
		"onion":                           # 높은 흰 탑 위에 양파 모양의 구리 지붕
			add.call(NAVE, {"z": 200.0, "rise": 190.0})
			add.call(APSE, {"z": 170.0, "roof": "hip", "rise": 90.0})
			on.call(Rect2i(27, 12, 12, 11), {"z": 500.0, "roof": "hip", "rise": 60.0, "skin": "tower"})
			on.call(Rect2i(29, 14, 8, 8), {"z": 600.0, "roof": "dome", "rise": 210.0, "skin": "arcade"})
			on.call(Rect2i(31, 16, 4, 4), {"z": 830.0, "roof": "dome", "rise": 90.0, "skin": "edge"})
			on.call(Rect2i(32, 17, 2, 2), {"z": 910.0, "roof": "spire", "rise": 170.0, "skin": "edge"})
			_cross(out, Rect2i(32, 17, 2, 2), 1076.0, 48.0)
		"dome":                            # 돌기둥 현관과 큰 둥근 지붕
			add.call(NAVE, {"z": 230.0, "roof": "hip", "rise": 60.0})
			add.call(APSE, {"z": 200.0, "roof": "dome", "rise": 100.0})
			on.call(Rect2i(24, 12, 18, 7), {"z": 270.0, "roof": "gable_v", "rise": 90.0, "tone": ["f0e8d8", "30383e"]})
			on.call(Rect2i(23, 23, 20, 20), {"z": 400.0, "roof": "flat", "skin": "arcade", "tone": ["f0e8d8", "30383e"]})
			on.call(Rect2i(24, 24, 18, 18), {"z": 420.0, "roof": "dome", "rise": 250.0, "skin": "edge"})
			on.call(Rect2i(31, 31, 4, 4), {"z": 720.0, "roof": "dome", "rise": 50.0, "skin": "tower"})
			_cross(out, Rect2i(31, 31, 4, 4), 766.0, 70.0)
		"aframe":                          # 땅에서부터 솟은 세모 지붕
			add.call(NAVE, {"z": 26.0, "rise": 470.0, "face": {"n": ["great", k[2]]}})
			add.call(APSE, {"z": 26.0, "roof": "gable_v", "rise": 250.0})
			rock.call(Rect2i(10, 14, 5, 5), {"z": 640.0, "roof": "flat"})
			_cross(out, Rect2i(10, 14, 5, 5), 636.0, 110.0, "f0ece0")
			_cross(out, Rect2i(31, 12, 4, 3), 490.0, 70.0, "f0ece0")
			sign.z = 150.0
		"shard":                           # 보랏빛 유리 조각
			add.call(NAVE, {"z": 90.0, "rise": 420.0, "bone": "e8b84a"})
			add.call(APSE, {"z": 80.0, "roof": "spire", "rise": 380.0, "bone": "e8b84a"})
			rock.call(Rect2i(48, 12, 6, 6), {"z": 300.0, "roof": "spire", "rise": 460.0, "bone": "e8b84a"})
			_cross(out, Rect2i(48, 12, 6, 6), 756.0, 60.0)
			_cross(out, Rect2i(31, 12, 4, 3), 506.0, 60.0)
			sign.z = 150.0
		"sail":                            # 바람을 받은 돛처럼 겹겹이 선 하얀 지붕
			add.call(NAVE, {"z": 80.0, "roof": "ogee_v", "rise": 260.0})
			on.call(Rect2i(21, 22, 24, 24), {"z": 100.0, "roof": "ogee_v", "rise": 380.0, "top": "lead", "tint": "eef2f2"})
			on.call(Rect2i(23, 34, 20, 12), {"z": 120.0, "roof": "ogee_v", "rise": 520.0, "top": "lead", "tint": "f8fafa"})
			add.call(APSE, {"z": 80.0, "roof": "ogee_v", "rise": 200.0})
			rock.call(Rect2i(11, 13, 4, 4), {"z": 700.0, "roof": "flat", "skin": "edge"})
			_cross(out, Rect2i(11, 13, 4, 4), 696.0, 110.0, "f8fafa")
			sign.z = 150.0
		"brutal":                          # 창 없는 콘크리트 덩이들과 떨어져 선 종탑
			add.call(NAVE, {"z": 230.0, "roof": "flat"})
			on.call(Rect2i(22, 16, 22, 28), {"z": 330.0, "roof": "flat"})
			on.call(Rect2i(26, 28, 14, 16), {"z": 520.0, "roof": "flat"})
			add.call(APSE, {"z": 260.0, "roof": "flat"})
			for u: int in [9, 14]:
				rock.call(Rect2i(u, 13, 3, 9), {"z": 680.0, "roof": "flat"})
			_cross(out, Rect2i(31, 32, 4, 4), 516.0, 110.0, "3a3f42")
		"giwa":                            # 두 겹 기와지붕 위의 십자가
			add.call(NAVE, {"z": 170.0, "roof": "giwa", "rise": 110.0})
			on.call(Rect2i(23, 17, 20, 24), {"z": 300.0, "roof": "giwa", "rise": 150.0})
			add.call(APSE, {"z": 150.0, "roof": "giwa", "rise": 80.0})
			rock.call(Rect2i(9, 13, 8, 8), {"z": 300.0, "roof": "giwa", "rise": 90.0})
			_cross(out, Rect2i(31, 17, 4, 4), 440.0, 70.0)
			_cross(out, Rect2i(9, 13, 8, 8), 384.0, 50.0)
	out["signs"].append({"what": "word", "at": Vector2(sign.x, sign.y), "side": "n", "z": sign.z, "wide": wide, "art": "fa_%d" % one["look"], "flat": true, "board": "2a2420"})
	return out


# ---------------------------------------------------------------- 짓기

static func _stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][1], Themes.SIZE[id][0]))


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var n: int = one["look"]
	# 본당: 긴 의자. 앞쪽 몇 줄은 누가 끌어다 문을 막았어요
	for v in range(17, 38, 3):
		for u: int in [24, 34]:
			if rng.randf() < 0.86:
				Stations._set_at(s, one, "pew", u, v)
	Stations._set_at(s, one, "altar", 29, 47)
	Stations._set_at(s, one, "rood", 31, 52)
	Stations._set_at(s, one, "pulpit", 25, 42)
	Stations._set_at(s, one, "font", 38, 42)
	Stations._set_at(s, one, "candlestand", 21, 44)
	Stations._set_at(s, one, "candlestand", 40, 44)
	_stand(s, one, "organ", 41, 31)
	_stand(s, one, "confess", 21, 15)
	_stand(s, one, "confess", 21, 22)
	# 피난처: 옆 복도에 깐 자리와 나눠 쓰던 것들
	for v: int in [30, 32, 34]:
		Airport._drop(s, one, "cot", 21, v)
	Airport._pile(s, one, 22, 27, {"can": 2, "water": 3}, false)
	Airport._pile(s, one, 27, 52, {"candle": 5, "bandage": 2}, false)
	Airport._pile(s, one, 38, 51, {"soju": 1, "food": 2}, false)
	_note(s, one, 32, 14, n)
	_note(s, one, 24, 24, n + 1)
	_note(s, one, 40, 29, n + 4)
	# 묘지: 비석 줄, 파헤쳐진 무덤, 마른 나무
	for r: Rect2i in [Rect2i(56, 13, 7, 1), Rect2i(56, 55, 7, 1), Rect2i(63, 13, 1, 43)]:
		Airport._strip(s, one, r, "F")
	for v in range(16, 54, 4):
		for u: int in [57, 60]:
			if rng.randf() < 0.85:
				Airport._put_as(s, one, "tomb", u, v, Vector2i(2, 1))
			if rng.randf() < 0.3:
				Airport._foe(s, one, u, v + 1, "walker~")
	for i in 4:
		Airport._drop(s, one, "cross", rng.randi_range(47, 50), 34 + i * 5)
	# 뜰과 앞마당
	Airport._trees(s, rng, one, Rect2i(8, 25, 11, 30), 0.12)
	Airport._trees(s, rng, one, Rect2i(47, 33, 5, 22), 0.08)
	for u: int in [18, 44]:
		Airport._put_as(s, one, "airplanter", u, 5, Vector2i(4, 2))
		Airport._drop(s, one, "lightpost", u + 2, 9)
	Airport._drop(s, one, "shrine", 27, 9)
	Airport._drop(s, one, "shrine", 38, 9)
	Airport._car(s, rng, one, "any", 12, 6, Vector2(0.3, 1.0), 0.5)
	for i in 8:
		Airport._foe(s, one, rng.randi_range(22, 43), rng.randi_range(14, 43), "walker~" if rng.randf() < 0.5 else "walker")
	for i in 6:
		Airport._foe(s, one, rng.randi_range(9, 61), rng.randi_range(1, 11), "walker")
	for i in 8:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], rng.randi_range(9, 54), rng.randi_range(1, 55), {"n": rng.randi_range(0, 3)})


static func _note(s: Sector, one: Dictionary, u: int, v: int, n: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": NOTES[posmod(n, NOTES.size())]})
