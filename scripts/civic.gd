class_name Civic
extends RefCounted
## 도시 스물두 곳의 경찰 본부와 소방 본부. 시내의 구역 하나를 통째로 써요. 덩이로 짓는 틀은 grand.gd.
## 정면은 늘 화면에서 보이는 쪽(남쪽이나 동쪽)의 큰길을 봐요. 이 구역의 북쪽과 서쪽 변에 난 길은 도시의 것이라 그대로 둬요 (Grand.KEEP).
## 멀리서도 알아보게 겉은 어디서나 같은 표시를 달아요. 경찰은 파란 띠와 흰 바둑무늬, 파란 등을 단 현관, 지붕의 POLICE와 경광등, 줄지어 선 순찰차.
## 소방은 빨간 차고 문과 빨간 띠, 탑에 붙은 커다란 119, 앞터의 소방차와 사다리차.
##   경찰  앞마당 → 본관(로비, 무기고, 상황실, 유치장)과 차고 → 울타리를 두른 순찰차 마당
##   소방  차가 뛰어나가는 앞터 → 소방차가 든 차고 다섯 칸과 대기실 → 훈련탑이 선 뒷마당
## 생김새는 도시마다 달라요: form = 몸통을 쌓는 법, 나머지는 재료와 색. 작은 도시의 것은 조금 낮아요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const MAIN := Rect2i(11, 12, 32, 24)            # 경찰 본관
const PORT := Rect2i(43, 15, 12, 21)            # 순찰차가 드나드는 차고
const HALL := Rect2i(9, 14, 36, 20)             # 소방차가 선 차고. 여섯 칸마다 문 하나
const WING := Rect2i(45, 14, 13, 22)            # 소방 대기실
const DRILL := Rect2i(38, 43, 10, 9)            # 불을 질러 놓고 연습하던 탑

## 도시 → [경찰의 form, 소방의 form, 벽, 벽의 색 둘, 지붕의 재료, 지붕의 색, 테두리, 차고 문의 색]
const LOOK := {
	"그레이하버": ["slab", "slab", "grid", ["dfe4e6", "24465c"], "flat", "a4acb0", "eef1f2", "b3261e"],
	"애쉬포드": ["castle", "castle", "gothic", ["8e4636", "2b3338"], "slate", "48505a", "d8c8a4", "8c1f1a"],
	"밀브룩": ["gable", "gable", "gothic", ["b26a42", "2f3a40"], "tile", "8c4a34", "f0ece0", "2f5a8a"],
	"아이언턴": ["terrace", "terrace", "brutal", ["9a958a", "23282a"], "flat", "85827a", "aaa598", "c8641e"],
	"파인릿지": ["timber", "timber", "timber", ["9a6c42", "2f4038"], "green", "6f9048", "c89a66", "3a6a3c"],
	"레드필드": ["deco", "slab", "glassband", ["23242a", "3a2a46"], "flat", "2c2d33", "d8b04a", "d8303a"],
	"노스게이트": ["giwa", "giwa", "plaster", ["ece6d6", "6a4a34"], "giwa", "4a5058", "8a6a4a", "a8322a"],
	"스톤크릭": ["deco", "deco", "deco", ["cbb892", "2a3238"], "copper", "6f9a86", "e6d8b4", "7a2430"],
	"메이플턴": ["court", "court", "palace", ["b0644a", "2f3a40"], "slate", "5a6066", "ece6d8", "9a2a22"],
	"포그헤이븐": ["wave", "wave", "grid", ["f0f2f0", "2f5a74"], "lead", "c4ced2", "ffffff", "c8322a"],
	"샌디코브": ["wave", "deco", "plaster2", ["f2dcc0", "3a7a86"], "flat", "e8b8a0", "58b0b0", "e85a6a"],
	"웨스트엔드": ["west", "west", "planks", ["a87a52", "3a2f28"], "tin", "7a6a5a", "d8b888", "a83a22"],
	"레이크뷰": ["court", "gable", "planks", ["dfe6e8", "2f4454"], "slate", "586672", "ffffff", "3a6a9a"],
	"올드밀": ["gable", "castle", "timberframe", ["efe4cc", "5a3c28"], "tile", "7a4632", "8a5a3a", "8a2a20"],
	"브라이어": ["west", "gable", "planks", ["a83a30", "f0e8d8"], "tin", "8a9094", "f0e8d8", "f0ece0"],
	"콜드워터": ["timber", "timber", "grid", ["cfd8d0", "3f6a6a"], "lead", "8fa8a4", "e8ece4", "3a7a7a"],
	"하츠빌": ["gable", "court", "planks", ["e8d8a8", "4a4438"], "slate", "6a5a52", "fff8e4", "b8503a"],
	"던모어": ["castle", "gable", "arcade", ["8a5a4a", "2c3438"], "slate", "50565c", "d8cbb4", "6a2430"],
	"엘름허스트": ["giwa", "giwa", "plaster", ["f0ece0", "4a3a30"], "giwa", "585e62", "6a5444", "c8502a"],
	"폭스런": ["west", "west", "planks", ["c8b090", "4a3a2c"], "tin", "9a6a4a", "f0e0c0", "2f6a5a"],
	"글렌데일": ["castle", "timber", "timberframe", ["f0ead8", "6a4630"], "slate", "4a5258", "a8744a", "a02a24"],
	"헤이즐턴": ["terrace", "slab", "arcade", ["7a5244", "262b2d"], "tin", "6a6e70", "a88a72", "d08a28"],
}
const SIGNS := {
	"cv_cop_0": "그레이하버 경찰 본부", "cv_fire_0": "그레이하버 소방 본부",
	"cv_cop_1": "애쉬포드 경찰 본부", "cv_fire_1": "애쉬포드 소방 본부",
	"cv_cop_2": "밀브룩 경찰 본부", "cv_fire_2": "밀브룩 소방 본부",
	"cv_cop_3": "아이언턴 경찰 본부", "cv_fire_3": "아이언턴 소방 본부",
	"cv_cop_4": "파인릿지 경찰 본부", "cv_fire_4": "파인릿지 소방 본부",
	"cv_cop_5": "레드필드 경찰 본부", "cv_fire_5": "레드필드 소방 본부",
	"cv_cop_6": "노스게이트 경찰 본부", "cv_fire_6": "노스게이트 소방 본부",
	"cv_cop_7": "스톤크릭 경찰 본부", "cv_fire_7": "스톤크릭 소방 본부",
	"cv_cop_8": "메이플턴 경찰 본부", "cv_fire_8": "메이플턴 소방 본부",
	"cv_cop_9": "포그헤이븐 경찰 본부", "cv_fire_9": "포그헤이븐 소방 본부",
	"cv_cop_10": "샌디코브 경찰 본부", "cv_fire_10": "샌디코브 소방 본부",
	"cv_cop_11": "웨스트엔드 경찰 본부", "cv_fire_11": "웨스트엔드 소방 본부",
	"cv_cop_12": "레이크뷰 경찰 본부", "cv_fire_12": "레이크뷰 소방 본부",
	"cv_cop_13": "올드밀 경찰 본부", "cv_fire_13": "올드밀 소방 본부",
	"cv_cop_14": "브라이어 경찰 본부", "cv_fire_14": "브라이어 소방 본부",
	"cv_cop_15": "콜드워터 경찰 본부", "cv_fire_15": "콜드워터 소방 본부",
	"cv_cop_16": "하츠빌 경찰 본부", "cv_fire_16": "하츠빌 소방 본부",
	"cv_cop_17": "던모어 경찰 본부", "cv_fire_17": "던모어 소방 본부",
	"cv_cop_18": "엘름허스트 경찰 본부", "cv_fire_18": "엘름허스트 소방 본부",
	"cv_cop_19": "폭스런 경찰 본부", "cv_fire_19": "폭스런 소방 본부",
	"cv_cop_20": "글렌데일 경찰 본부", "cv_fire_20": "글렌데일 소방 본부",
	"cv_cop_21": "헤이즐턴 경찰 본부", "cv_fire_21": "헤이즐턴 소방 본부",
	"cv_police": "POLICE", "cv_119": "119", "cv_112": "112",
}
const NOTES_COP: Array[String] = [
	"당직 일지\n\n신고 전화 412통. 출동 9건.\n10건째부터는 순찰차가 돌아오지 않았다.\n전화선을 뽑은 건 나다. 이름은 적지 않겠다.",
	"유치장 열쇠에 묶인 쪽지\n\n주정뱅이 셋, 좀도둑 하나.\n새벽에 다 풀어 줬다.\n집에 가라고 했더니 여기가 더 안전하지 않냐고 물었다.",
	"무기고 반출 대장\n\n산탄총 12정 나감. 0정 들어옴.\n마지막 줄에는 총 이름 대신 이렇게 적혀 있다.\n아들 야구 방망이.",
	"상황판 옆에 붙은 종이\n\n빨간 불은 도움을 청한 곳.\n꺼진 불은 해결된 곳.\n\n누가 밑줄을 긋고 적었다. 해결된 게 아님.",
	"신입 경관의 수첩\n\n선배가 말했다. 다리만 막으면 된다고.\n다리는 막았다.\n강이 얕다는 건 아무도 말하지 않았다.",
]
const NOTES_FIRE: Array[String] = [
	"소방 일지\n\n1호차 출동. 2호차 출동. 3호차 출동.\n불은 껐다. 사람들이 우리를 물었다.\n4호차는 문을 열지 않기로 했다.",
	"사물함에 붙은 종이\n\n출동 벨이 울리면 뛰어라.\n벨이 멈추지 않으면 귀를 막아라.\n그래도 멈추지 않으면 내가 부순다. 미안하다 막내야.",
	"훈련탑 안전 수칙\n\n탑 안의 불은 진짜 불이다.\n인형은 인형이다. 둘 다 잊지 말 것.\n\n아래에 다른 글씨로. 3층 인형이 움직였다.",
	"물차 점검표\n\n물 가득. 기름 절반.\n사흘은 마실 수 있다. 이웃에게도 나눠 줄 것.\n\n마지막 줄이 지워져 있다.",
	"식당 칠판\n\n오늘 저녁 당번: 전원.\n내일 저녁 당번:",
]


# ---------------------------------------------------------------- 자리 고르기

## 도시마다 하나씩. 서로 떨어지고, 한복판과 끝 사이의 큰길가에
static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		if not LOOK.has(t["name"]):
			continue
		var taken: Array[Vector2i] = []
		for kind: String in ["cop", "fire"]:
			var pick := find(plan, i, kind, 0.42 if kind == "cop" else 0.55, taken)
			if pick.is_empty():
				push_warning("본부 자리가 없어요: %s %s" % [t["name"], kind])
				continue
			pick["look"] = LOOK.keys().find(t["name"])
			taken.append(pick["at"])
			Grand.settle(plan, pick, "hq_")


## 시내의 빈 구역 하나를 골라요. ring = 한복판에서 얼마나 떨어진 데를 좋아하는지 (도시 반지름의 배수), taken = 멀리 떨어질 자리들. 없으면 빈 사전
static func find(plan: Region, i: int, kind: String, ring: float, taken: Array[Vector2i], salt := 0, like := Region.COM) -> Dictionary:
	var t: Dictionary = plan.towns[i]
	var best := INF
	var pick := {}
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var k := Vector2i(x, y)
			if not fit(plan, k):
				continue
			var score := absf(Vector2(k - c).length() - r * ring) + float(Region._hash(x * 3 + 1 + salt, y * 7) % 100) * 0.012 + (0.0 if plan.kind_at(k) == like else 1.5)
			for o in taken:
				score += maxf(0.0, r * 0.7 - Vector2(k - o).length()) * 2.0
			if score >= best:
				continue
			for face: int in ([2, 3] if Region._hash(x, y) % 2 else [3, 2]):
				var to := k + (Vector2i.DOWN if face == 2 else Vector2i.RIGHT)
				if plan.town_at(to).is_empty() or plan.roads_at(to) & (2 if face == 2 else 1) == 0 or plan.canals.has(to) or plan.is_wet(to) or Park.inside(plan.places.get(to, "")):
					continue
				best = score
				pick = {"kind": kind, "at": k, "size": Vector2i.ONE, "long": 1, "deep": 1, "face": face, "town": i, "name": t["name"], "rows": [kind], "t0": 0, "t1": 0, "mid": 0, "look": 0, "way": []}
				break
	return pick


## 시내에서 아무것도 정해지지 않은 구역
static func fit(plan: Region, k: Vector2i, on: Array = [Region.RES, Region.COM]) -> bool:
	return plan.has(k) and not plan.town_at(k).is_empty() and plan.kind_at(k) in on and plan.dense_at(k) == 0 and plan.ash_at(k) == 0 and k != plan.start_key and not (plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k)
		or plan.shafts.has(k) or plan.burrows.has(k) or plan.trains.has(k) or plan.venues.has(k) or plan.ports.has(k) or plan.canals.has(k) or plan.lines.has(k) or plan.is_wet(k))


static func title(one: Dictionary) -> String:
	return "%s %s 본부" % [one["name"], "경찰" if one["kind"] == "cop" else "소방"]


# ---------------------------------------------------------------- 도면

static func _word(one: Dictionary, out: Dictionary, u: float, v: float, z: float, wide: float, board: String) -> void:
	out["signs"].append({"what": "word", "at": Vector2(u, v), "side": "n", "z": z, "wide": wide, "art": "cv_%s_%d" % [one["kind"], one["look"]], "flat": true, "board": board})


## 정면 위의 둥근 문장
static func _seal(out: Dictionary, u: float, v: float, z: float, r: float, art: String) -> void:
	out["signs"].append({"what": "seal", "at": Vector2(u, v), "side": "n", "z": z, "r": r, "art": art})


static func _flag(out: Dictionary, r: Rect2i, z: float, col: String, long := 90.0) -> void:
	out["signs"].append({"what": "mast", "at": Vector2(r.position) + Vector2(r.size) * 0.5, "z": z, "long": long, "flag": col, "late": r.size.x / 2 + r.size.y / 2})


## 벽을 두르는 띠와 지붕 끝에 얹은 경광등 (그리기는 grand.gd의 badge)
static func _stripe(out: Dictionary, r: Rect2i, z: float, style: String, sides := "nesw") -> void:
	var m := Vector2(r.position) + Vector2(r.size) * 0.5
	for e: Array in [["n", Vector2(m.x, r.position.y), r.size.x], ["s", Vector2(m.x, r.end.y), r.size.x], ["e", Vector2(r.end.x, m.y), r.size.y], ["w", Vector2(r.position.x, m.y), r.size.y]]:
		if e[0] in sides:
			out["signs"].append({"what": "stripe", "at": e[1], "side": e[0], "z": z, "wide": float(e[2]), "style": style})


static func book(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var small := int(one["look"]) >= 10
	if one["kind"] == "cop":
		_cop(one, out, LOOK[one["name"]], 0.72 if small else 1.0)
	else:
		_fire(one, out, LOOK[one["name"]], 0.78 if small else 1.0)
	out["floors"].append_array([[Rect2i(0, 0, 7, 64), Grand.KEEP], [Rect2i(0, 57, 64, 7), Grand.KEEP]])
	return out


static func _cop(one: Dictionary, out: Dictionary, k: Array, tall: float) -> void:
	var f: Array = out["floors"]
	f.append_array([[Rect2i(7, 0, 57, 57), Airport.LOT], [Rect2i(7, 0, 57, 12), Stations.PLAZA], [Rect2i(56, 0, 7, 57), Airport.ROAD], [MAIN, Stations.MARBLE], [PORT, Stations.PLATFORM]])
	for i in 11:
		out["marks"].append([9.0 + i * 4.2, 48.0, 0.16, 7.5, Airport.WHITE])
	for i in 3:                                     # 앞마당의 순찰차 자리
		out["marks"].append_array([[12.6 + i * 3.6, 1.0, 0.16, 6.0, Airport.WHITE], [33.6 + i * 3.6, 1.0, 0.16, 6.0, Airport.WHITE]])
	out["walls"].append_array([Rect2i(12, 22, 30, 1), Rect2i(21, 23, 1, 12), Rect2i(34, 23, 1, 12)])
	out["doors"].append_array([Rect2i(23, 12, 3, 1), Rect2i(28, 12, 3, 1), Rect2i(15, 22, 2, 1), Rect2i(26, 22, 3, 1), Rect2i(37, 22, 2, 1), Rect2i(42, 17, 2, 3), Rect2i(44, 15, 4, 1), Rect2i(50, 15, 4, 1), Rect2i(44, 35, 4, 1), Rect2i(50, 35, 4, 1)])
	stack(out, k[0], MAIN, k, 200.0, 620.0 * tall)
	out["blocks"].append({"r": PORT, "z": 130.0, "roof": "flat", "top": "flat", "tint": Color(k[5]).lightened(0.05).to_html(false), "trim": k[6], "skin": k[2], "tone": k[3], "face": {"n": ["bays", [k[3][0], "3a4650"]], "s": ["bays", [k[3][0], "3a4650"]]}})
	_word(one, out, 27.0, 12.0, 136.0, 17.0, "1c3050")
	_stripe(out, MAIN, 100.0, "cop", "nsw")
	_stripe(out, PORT, 100.0, "cop", "nes")
	# 파란 현관 지붕과 그 위의 경광등, 차고 지붕에 선 글씨
	out["blocks"].append({"r": Rect2i(21, 8, 12, 4), "z": 112.0, "lift": 16.0, "roof": "flat", "step": Vector2i(11, 3), "post": "e8ecf0", "top": "flat", "tint": "24508e", "trim": "f0f4f8", "skin": "edge", "tone": ["24508e", "f0f4f8"]})
	out["signs"].append({"what": "beacon", "at": Vector2(27, 8), "side": "n", "z": 114.0, "wide": 6.0, "cols": ["2f6af0", "e8302a"]})
	out["signs"].append({"what": "word", "at": Vector2(49, 15), "side": "n", "z": 142.0, "wide": 9.0, "art": "cv_police", "flat": true, "board": "24508e"})
	out["signs"].append({"what": "word", "at": Vector2(11, 26), "side": "w", "z": 136.0, "wide": 9.0, "art": "cv_police", "flat": true, "board": "24508e"})
	out["signs"].append({"what": "word", "at": Vector2(55, 25), "side": "e", "z": 142.0, "wide": 9.0, "art": "cv_police", "flat": true, "board": "24508e"})
	for u: float in [14.5, 39.5]:
		_seal(out, u, 12.0, 160.0, 34.0, "star")


static func _fire(one: Dictionary, out: Dictionary, k: Array, tall: float) -> void:
	var f: Array = out["floors"]
	f.append_array([[Rect2i(7, 0, 57, 57), Airport.LOT], [Rect2i(7, 0, 57, 14), Airport.ROAD], [Rect2i(59, 0, 5, 57), Stations.PLAZA], [HALL, Stations.PLATFORM], [WING, Stations.MARBLE]])
	for i in 5:                                     # 차마다 뛰어나가는 줄
		out["marks"].append_array([[15.2 + i * 6.0, 1.0, 0.2, 12.4, Airport.AMBER], [20.6 + i * 6.0, 1.0, 0.2, 12.4, Airport.AMBER]])
		if (i + int(one["look"])) % 5 in [1, 3]:   # 나머지는 빨간 문이 내려져 있어요
			out["doors"].append(Rect2i(16 + i * 6, 14, 4, 1))
		out["doors"].append(Rect2i(16 + i * 6, 33, 4, 1))
	out["walls"].append(Rect2i(46, 23, 11, 1))
	out["doors"].append_array([Rect2i(44, 18, 2, 3), Rect2i(50, 14, 3, 1), Rect2i(50, 23, 2, 1), Rect2i(46, 35, 2, 1)])
	var bays := ["bays", [k[3][0], ["c9281e", "b8231c", "d8362a"][int(one["look"]) % 3]]]
	var hall := {"r": HALL, "z": 206.0, "roof": "flat", "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "face": {"n": bays, "s": bays}, "inner": "d8d2c4"}
	hall.merge({"castle": {"roof": "gable_u", "rise": 90.0}, "gable": {"roof": "saw_v", "n": 3, "rise": 96.0}, "timber": {"roof": "sweep_u", "rise": 90.0}, "giwa": {"roof": "giwa", "rise": 96.0}, "court": {"roof": "hip", "rise": 70.0}, "wave": {"roof": "vault_v", "n": 6, "rise": 44.0}, "west": {"roof": "gable_u", "rise": 60.0}, "deco": {"roof": "flat"}}.get(k[1], {}), true)
	out["blocks"].append(hall)
	stack(out, k[1], WING, k, 236.0, 420.0 * tall, true)
	# 호스를 걸어 말리는 높은 탑
	var r := Rect2i(48, 26, 9, 9)
	var z := 560.0 * tall + 60.0
	var top: Array = {"castle": ["spire", 150.0], "gable": ["hip", 110.0], "giwa": ["giwa", 90.0], "timber": ["gable_u", 70.0], "wave": ["dome", 80.0], "west": ["hip", 60.0], "court": ["dome", 90.0], "deco": ["spire", 60.0]}.get(k[1], ["flat", 0.0])
	out["blocks"].append({"r": r, "z": z, "roof": top[0], "rise": top[1], "top": k[4], "tint": k[5], "trim": k[6], "skin": "tower" if k[1] in ["castle", "gable", "court"] else k[2], "tone": k[3], "solid": true})
	_flag(out, r, z + float(top[1]) - 6.0, "c8322a")
	out["blocks"].append({"r": DRILL, "z": 330.0, "roof": "flat", "top": "flat", "tint": "6a6660", "trim": "8a857c", "skin": "burnt", "tone": ["a09a8e", "141210"], "solid": true})
	out["blocks"].append({"r": Rect2i(DRILL.position, Vector2i(5, 9)), "z": 420.0, "roof": "flat", "top": "flat", "tint": "6a6660", "trim": "8a857c", "skin": "burnt", "tone": ["a09a8e", "141210"], "over": true})
	_word(one, out, 30.0, 14.0, 152.0, 15.0, "a81c16")
	_stripe(out, HALL, 136.0, "fire", "nsw")
	_stripe(out, WING, 136.0, "fire", "nes")
	_stripe(out, r, z - 24.0, "fire")
	for e: Array in [["n", Vector2(52.5, 26)], ["e", Vector2(57, 30.5)], ["w", Vector2(48, 30.5)]]:
		out["signs"].append({"what": "word", "at": e[1], "side": e[0], "z": z - 142.0, "wide": 5.4, "art": "cv_119", "flat": true, "board": "c9281e"})
	out["signs"].append({"what": "beacon", "at": Vector2(12.5, 14), "side": "n", "z": 208.0, "wide": 5.0, "cols": ["e8302a", "ff7a20"]})
	_seal(out, 51.5, 14.0, 172.0, 34.0, "cross")


## 몸통을 쌓는 법. r = 터, z = 아랫도리의 높이, top = 제일 높은 데. slim = 좁은 터라 덧붙이는 것을 줄여요
static func stack(out: Dictionary, form: String, r: Rect2i, k: Array, z: float, top: float, slim := false) -> void:
	var b: Array = out["blocks"]
	var body := {"r": r, "z": z, "roof": "flat", "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3]}
	var add := func(more: Dictionary) -> void: b.append(body.merged(more, true))
	var on := func(q: Rect2i, more: Dictionary) -> void: b.append(body.merged({"r": q, "over": true}, true).merged(more, true))
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	match form:
		"slab":                          # 나지막한 받침 위의 높은 유리판
			add.call({"top": "flat"})
			if not slim:
				on.call(Rect2i(p.x + 2, p.y + 7, 20, 13), {"z": top, "top": "flat"})
				on.call(Rect2i(p.x + 22, p.y + 9, 7, 10), {"z": top + 60.0, "top": "flat", "skin": "ribs2", "tone": [k[3][0], Color(k[3][1]).darkened(0.3).to_html(false)]})
				_flag(out, Rect2i(p.x + 22, p.y + 9, 7, 10), top + 56.0, "2f5a9a", 120.0)
			else:
				on.call(Rect2i(p.x, p.y + 4, w, h - 8), {"z": top, "top": "flat"})
		"castle":                        # 네 귀퉁이의 뾰족탑과 가파른 지붕
			add.call({"z": z + 40.0, "roof": "gable_u", "rise": 130.0})
			on.call(Rect2i(p.x + w / 2 - 5, p.y, 10, h / 2), {"z": z + 90.0, "roof": "gable_v", "rise": 120.0})
			var t := 7 if not slim else 5
			for q: Vector2i in [Vector2i(0, 0), Vector2i(w - t, 0), Vector2i(w - t, h - t), Vector2i(0, h - t)] if not slim else [Vector2i(0, 0), Vector2i(w - t, 0)]:
				on.call(Rect2i(p + q, Vector2i(t, t)), {"z": z + 130.0, "roof": "spire", "rise": 170.0, "skin": "tower"})
			if not slim:
				on.call(Rect2i(p.x + w - 12, p.y + h - 13, 10, 10), {"z": top, "roof": "spire", "rise": 190.0, "skin": "tower"})
				_flag(out, Rect2i(p.x + w - 12, p.y + h - 13, 10, 10), top + 184.0, "2f5a9a", 60.0)
		"gable":                         # 물가의 집처럼 나란한 박공들
			add.call({"z": z + 30.0, "roof": "saw_v", "n": 4 if not slim else 2, "rise": 130.0})
			if not slim:
				on.call(Rect2i(p.x + w / 2 - 6, p.y + 4, 12, 12), {"z": top * 0.8, "roof": "hip", "rise": 130.0, "skin": "tower"})
				_clock(out, Rect2i(p.x + w / 2 - 6, p.y + 4, 12, 12), top * 0.8 - 54.0)
				_flag(out, Rect2i(p.x + w / 2 - 6, p.y + 4, 12, 12), top * 0.8 + 124.0, "2f5a9a", 60.0)
		"terrace":                       # 층마다 물러나는 콘크리트
			add.call({"z": z + 10.0, "top": "flat"})
			on.call(Rect2i(p.x + 2, p.y + 4, w - 4, h - 6), {"z": lerpf(z, top, 0.36), "top": "flat"})
			on.call(Rect2i(p.x + 4, p.y + 8, w - 8, h - 12), {"z": lerpf(z, top, 0.68), "top": "flat"})
			if not slim:
				on.call(Rect2i(p.x + 8, p.y + 11, w - 18, h - 16), {"z": top * 0.95, "top": "flat"})
				_flag(out, Rect2i(p.x + 8, p.y + 11, w - 18, h - 16), top * 0.95 - 4.0, "2f5a9a", 130.0)
		"timber":                        # 굽은 풀 지붕과 나무 탑
			add.call({"roof": "sweep_u", "rise": 110.0})
			if not slim:
				on.call(Rect2i(p.x + w - 13, p.y + 6, 9, 9), {"z": top * 0.84, "roof": "gable_u", "rise": 60.0, "skin": "timber"})
				on.call(Rect2i(p.x + 3, p.y + 8, 14, 12), {"z": z + 170.0, "roof": "sweep_u", "rise": 60.0})
				_flag(out, Rect2i(p.x + w - 13, p.y + 6, 9, 9), top * 0.84 + 54.0, "2f5a9a", 70.0)
		"giwa":                          # 층층이 올린 기와지붕
			add.call({"z": z - 20.0, "roof": "giwa", "rise": 100.0})
			on.call(Rect2i(p + Vector2i(4, 4) if not slim else p + Vector2i(1, 3), r.size - (Vector2i(8, 8) if not slim else Vector2i(2, 8))), {"z": z + 130.0, "roof": "giwa", "rise": 100.0})
			if not slim:
				on.call(Rect2i(p + Vector2i(9, 7), r.size - Vector2i(18, 13)), {"z": z + 280.0, "roof": "giwa", "rise": 110.0})
		"deco":                          # 위로 갈수록 좁아지는 돌탑
			add.call({"top": "flat", "z": z + 20.0})
			on.call(Rect2i(p + Vector2i(3, 3), r.size - Vector2i(6, 6)), {"z": lerpf(z, top, 0.42), "top": "flat"})
			if not slim:
				on.call(Rect2i(p + Vector2i(7, 6), r.size - Vector2i(14, 11)), {"z": lerpf(z, top, 0.76), "top": "flat"})
				on.call(Rect2i(p + Vector2i(11, 8), Vector2i(10, 9)), {"z": top + 20.0, "roof": "spire", "rise": 110.0})
				_flag(out, Rect2i(p + Vector2i(11, 8), Vector2i(10, 9)), top + 124.0, "2f5a9a", 60.0)
		"court":                         # 돌기둥이 늘어선 현관과 둥근 지붕
			add.call({"z": z + 20.0, "roof": "hip", "rise": 60.0})
			on.call(Rect2i(p.x + w / 2 - 7 + int(slim), p.y, 14 - int(slim) * 2, 9), {"z": z + 50.0, "roof": "gable_v", "rise": 80.0, "skin": "palace", "tone": ["e6e0d0", "2f3a40"]})
			if not slim:
				on.call(Rect2i(p.x + w / 2 - 7, p.y + 9, 14, 14), {"z": z + 170.0, "roof": "flat", "skin": "arcade", "tone": ["e6e0d0", "2f3a40"]})
				on.call(Rect2i(p.x + w / 2 - 6, p.y + 10, 12, 12), {"z": z + 190.0, "roof": "dome", "rise": 130.0, "top": "copper", "tint": "7aa08c", "skin": "edge", "tone": ["e6e0d0", "2f3a40"]})
				_flag(out, Rect2i(p.x + w / 2 - 6, p.y + 10, 12, 12), z + 314.0, "2f5a9a", 70.0)
		"wave":                          # 하얀 물결 지붕과 둥근 등대
			add.call({"roof": "vault_v", "n": 4 if not slim else 2, "rise": 56.0})
			if not slim:
				on.call(Rect2i(p.x + w - 12, p.y + 5, 10, 10), {"z": top * 0.8, "roof": "dome", "rise": 70.0, "skin": "ribs2", "tone": [k[3][0], k[7]]})
				on.call(Rect2i(p.x + 2, p.y + 9, 16, 11), {"z": z + 180.0, "roof": "vault_v", "n": 2, "rise": 50.0})
				_flag(out, Rect2i(p.x + w - 12, p.y + 5, 10, 10), top * 0.8 + 64.0, "2f5a9a", 70.0)
		"west":                          # 널빤지 앞벽을 높이 세운 옛 서부의 관청
			add.call({"z": z - 10.0, "roof": "gable_v", "rise": 70.0})
			on.call(Rect2i(p.x, p.y, w, 3), {"z": z + 70.0, "top": "flat"})
			on.call(Rect2i(p.x + w / 2 - 6, p.y, 12, 3), {"z": z + 120.0, "top": "flat"})
			if not slim:
				on.call(Rect2i(p.x + w / 2 - 5, p.y + 8, 10, 10), {"z": top * 0.8, "roof": "hip", "rise": 90.0})
				_clock(out, Rect2i(p.x + w / 2 - 5, p.y + 8, 10, 10), top * 0.8 - 46.0)


static func _clock(out: Dictionary, r: Rect2i, z: float) -> void:
	var m := Vector2(r.position) + Vector2(r.size) * 0.5
	for e: Array in [["n", Vector2(m.x, r.position.y)], ["e", Vector2(r.end.x, m.y)], ["w", Vector2(r.position.x, m.y)]]:
		out["signs"].append({"what": "clock", "at": e[1], "side": e[0], "z": z, "r": 32.0, "time": m.x * 0.37})


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	if one["kind"] == "cop":
		_lay_cop(s, rng, one)
	else:
		_lay_fire(s, rng, one)
	for i in 10:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], rng.randi_range(9, 61), rng.randi_range(1, 55), {"n": rng.randi_range(0, 3)})


static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


## 돌려 놓기: 긴 쪽이 v를 따라가게
static func _stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][1], Themes.SIZE[id][0]))


static func _lay_cop(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	# 앞마당: 깃대, 화단, 막아 세운 순찰차와 방호벽
	Airport._put_as(s, one, "flagpole", 9, 4, Vector2i(2, 2))
	for u: int in [13, 37]:
		Airport._put_as(s, one, "airplanter", u, 9, Vector2i(4, 2))
	_set_at(s, one, "copstar", 25, 2)
	for u: int in [20, 33]:
		_set_at(s, one, "coplamp", u, 9)
	for i in 4:                            # 언제나 앞에 줄지어 선 순찰차
		Airport._car(s, rng, one, "police", [14.0, 17.6, 35.0, 38.6][i], 4, Vector2(0, -1), 0.12)
	for i in 2:
		Airport._car(s, rng, one, "police", 45.5 + i * 6, 6, Vector2(0.12 - i * 0.2, -1), 0.12)
	for i in 4:
		Airport._drop(s, one, "jersey" if i % 2 else "sand", [21, 23, 30, 32][i], 6)
	_set_at(s, one, "radiomast", 47, 41)
	# 로비
	_set_at(s, one, "frontdesk", 23, 17)
	for u: int in [13, 35]:
		Airport._put_as(s, one, "gateseat", u, 14, Vector2i(6, 2))
	Airport._put_as(s, one, "airplanter", 13, 19, Vector2i(4, 2))
	# 무기고: 빈 자리가 더 많은 총기대
	for v: int in [26, 30, 34]:
		_set_at(s, one, "policerack", 13, v)
	var guns: Array[String] = ["g17", "m870", "mp5", "m10", "m9", "p226"]
	for i in 3:
		Airport._pile(s, one, 19, 25 + i * 4, {"w:" + guns[rng.randi_range(0, guns.size() - 1)]: 1} if i < 2 else {"ammo:9mm": rng.randi_range(18, 40), "ammo:shell": rng.randi_range(4, 12)}, false)
	Airport._pile(s, one, 19, 27, {"w:riotshield": 1}, false)      # 진압대가 두고 간 방패
	# 상황실과 유치장
	_set_at(s, one, "wallscreen", 22, 34)
	_set_at(s, one, "dispatch", 23, 28)
	_set_at(s, one, "holdcage", 35, 29)
	Airport._pile(s, one, 32, 25, {"battery": 3, "part": 2}, false)
	_note(s, one, 26, 20, NOTES_COP, 0)
	_note(s, one, 30, 25, NOTES_COP, 1)
	_note(s, one, 18, 24, NOTES_COP, 2)
	# 차고와 순찰차 마당
	for e: Array in [[45, 27, "police"], [51, 22, "van"], [51, 30, "police"]]:
		if rng.randf() < 0.75:
			Airport._car(s, rng, one, e[2], e[0], e[1], Vector2(0, -1), 0.35)
	for r: Rect2i in [Rect2i(8, 38, 1, 18), Rect2i(8, 56, 47, 1), Rect2i(8, 38, 34, 1)]:
		Airport._strip(s, one, r, "F")
	for i in 10:
		if rng.randf() < 0.85:
			Airport._car(s, rng, one, ["police", "police", "police", "police", "van", "suv"][rng.randi_range(0, 5)], 10 + i * 4.2, 51, Vector2(0, -1), 0.3)
	Airport._drop(s, one, "mast", 11, 41)
	for u: int in [16, 34]:
		Airport._drop(s, one, "lightpost", u, 41)
	for i in 4:
		Aftermath.body(s, rng, Airport.area(one, Rect2i(rng.randi_range(12, 41), rng.randi_range(2, 21), 1, 1)).position, ["fsoldier", "fallen", "person"][rng.randi_range(0, 2)])
	for i in 9:
		Airport._foe(s, one, rng.randi_range(13, 41), rng.randi_range(13, 34), "walker~" if rng.randf() < 0.4 else "walker")
	for i in 8:
		Airport._foe(s, one, rng.randi_range(9, 60), rng.randi_range(1, 11) if i % 2 else rng.randi_range(39, 55), "walker")


static func _lay_fire(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	# 차고: 절반은 나가서 돌아오지 않았어요
	for i in 5:
		if (i + int(one["look"])) % 5 in [0, 2] or rng.randf() < 0.35:
			Airport._car(s, rng, one, "ambulance" if i == 4 else "firetruck", 17.5 + i * 6, 23, Vector2(0, -1), 0.3)
	for i in 4:                            # 앞터에 머리를 길 쪽으로 두고 선 차들
		Airport._car(s, rng, one, ["firetruck", "firetruck", "ambulance", "firetruck"][i], [17.5, 23.5, 29.5, 35.5][i], 7, Vector2(0, -1), 0.12)
	_set_at(s, one, "laddertruck", 46, 3)
	_set_at(s, one, "firehelmet", 40, 4)
	_set_at(s, one, "sirenpole", 59, 10)
	_set_at(s, one, "bighydrant", 10, 4)
	for v: int in [16, 24]:
		_stand(s, one, "gearrack", 10, v)
	_set_at(s, one, "hoserack", 11, 31)
	Airport._pile(s, one, 12, 20, {"w:crowbar": 1, "w:hatchet": 1}, false)
	Airport._pile(s, one, 12, 28, {"extinguisher": 1, "filter": 2}, false)
	_set_at(s, one, "firebell", 46, 16)
	# 대기실과 숙소
	Airport._put_as(s, one, "gateseat", 47, 20, Vector2i(6, 2))
	Airport._drop(s, one, "table", 55, 18)
	for i in 3:
		Airport._drop(s, one, "cot", 46, 25 + i * 3)
	Airport._pile(s, one, 47, 32, {"bandage": 3, "disinfect": 1}, false)
	Airport._pile(s, one, 55, 20, {"can": 3, "water": 4}, false)
	_note(s, one, 53, 17, NOTES_FIRE, 0)
	_note(s, one, 14, 26, NOTES_FIRE, 1)
	_note(s, one, 34, 46, NOTES_FIRE, 2)
	# 뒷마당: 연습용으로 태운 차, 호스, 물통
	Airport._car(s, rng, one, "car", 28, 49, Vector2(0.8, 0.6), 1.0)
	Airport._car(s, rng, one, "compact", 21, 44, Vector2(0.2, 1.0), 1.0)
	_set_at(s, one, "hoserack", 11, 40)
	_set_at(s, one, "railtank", 11, 48)
	for i in 6:
		Airport._drop(s, one, ["cone", "tires", "drum"][i % 3], 17 + i * 3, 39 + (i % 2) * 14)
	for u: int in [33, 52]:
		Airport._drop(s, one, "lightpost", u, 54)
	for i in 8:
		Airport._foe(s, one, rng.randi_range(10, 56), rng.randi_range(15, 34), "walker~" if rng.randf() < 0.4 else "walker")
	for i in 7:
		Airport._foe(s, one, rng.randi_range(9, 62), rng.randi_range(1, 12) if i % 2 else rng.randi_range(37, 55), "walker")


static func _note(s: Sector, one: Dictionary, u: int, v: int, texts: Array[String], salt: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": texts[(int(one["look"]) + salt * 2) % texts.size()]})
