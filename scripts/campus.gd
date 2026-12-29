class_name Campus
extends RefCounted
## 큰 도시마다 하나씩 있는 종합대학. 도시 바깥에 5×4구역을 써요. 덩이로 짓는 틀은 grand.gd.
## 캠퍼스는 도시마다 짜임이 달라요: 아래 지도의 글자 하나가 16칸 네모이고, 첫 줄이 정문 쪽이에요.
##   바닥  . 잔디와 나무   y 숲   q 안뜰 잔디   p 돌바닥 길과 광장   c 주차장   w 물   b 다리   t 육상 트랙   k 농구장   s 돌계단 극장
##   건물  M 본관   L 도서관   H 강의동   E 공학관과 실험실   R 기숙사   U 학생회관   C 예배당   T 탑   O 둥근 지붕의 도서관
##         N 고리 모양의 연구동   P 기둥을 두른 작은 별채   V 풀밭 지붕을 인 유리 골짜기 건물
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 5
const DEEP := 4
const G := 16
const HOUSE := "MLHERUCTONPV"
const PATH := "pbs"
const PLAN := {
	"그레이하버": ["cccccc..pppp..cccccc", "cccccc..pppp..cccccc", "........pppp........", ".HHHHHH.pppp.HHHHHH.", ".HHqqHH.pppp.HHqqHH.", ".HHqqHHppppppHHqqHH.", ".HHqqHH.pppp.HHqqHH.", ".HHHHHH.pppp.HHHHHH.", ".......pppppp.......", ".EEEE.ppOOOOpp.UUUU.", ".EEEE.ppOOOOpp.UUUU.", ".EEEE.ppOOOOpp.UUUU.", ".......pppppp.......", "tttttt..pp..RRR..RRR", "tttttt..pp..RRR..RRR", "tttttt......RRR..RRR"],
	"애쉬포드": ["yyyyyy..pppp..cccccc", "yyyyyy..pppp..cccccc", ".MMMMMMMMTTMMMMMMM..", ".MMMMMMMMTTMMMMMMM..", ".MMqqqqqqppqqqqqMM..", ".MMqqqqqqppqqqqqMM..", ".MMqqqqqqppqqqqqMM..", ".MMqqqqqqppqqqqqMM..", ".LLLLLLLppppUUUUUU..", ".LLLLLLLppppUUUUUU..", "........pppp........", ".RRRR.qqqpppqqq.CCC.", ".RqqR.qqqpppqqq.CCC.", ".RqqR.EEEEEEEEE.CCC.", ".RRRR.EEEEEEEEE.CCC.", "yyyyyyyyyyyyyyyyyyyy"],
	"밀브룩": ["cccc....pppp....cccc", "cccc....pppp....cccc", ".HHHHHH.pppp.HHHHHH.", ".HHHHHH.pppp.HHHHHH.", "........pppp........", "wwwwwwwwbbbbwwwwwwww", "wwwwwwwwbbbbwwwwwwww", ".....pppppppppp.....", ".LLLLppqqqqqqpp.MMMM", ".LLLLppqqqqqqpp.MMMM", ".LLLLppqqqqqqpp.MMMM", ".LLLLppppppppppTMMMM", "........pppp........", ".RR.RR.EEEEEEE.UUUU.", ".RR.RR.EEEEEEE.UUUU.", "yyyyyyyyyyyyyyyyyyyy"],
	"아이언턴": ["ccccccccppppcccccccc", "ccccccccppppcccccccc", "........pppp........", ".EEEEEEEppppMMMMMMM.", ".EEEEEEEppppMMMMMMM.", ".EEEEEEEppppMMMMMMM.", "........pppppp......", ".LLLLL.pppppp.HHHHHH", ".LLLLL.ppTTpp.HHHHHH", ".LLLLL.ppTTpp.HHqqqq", ".LLLLL.pppppp.HHqqqq", ".......pppppp.HHHHHH", "kkkkkk..pppp..HHHHHH", "kkkkkk.UUUUUU.RRRRRR", "kkkkkk.UUUUUU.RRRRRR", "yyyyyyyyyyyyyyyyyyyy"],
	"파인릿지": ["yyyyyyyyppppyyyyyyyy", "yy..yyyypppp..cccccc", "yy.MMMMMpppp..cccccc", "yy.MMMMMpppp.HHHHHH.", "yy......pppp.HHHHHH.", "y.wwwwwwwppp........", "y.wwwwwwwwpp.LLLLLL.", "y.wwwwwwwwpp.LLLLLL.", "y.wwwwwwwwpp.LLLLLL.", "y..wwwwwwppp........", "yy......pppppp.UUUU.", ".RRR.RRR.ppppp.UUUU.", ".RRR.RRR.ppp...UUUU.", "yy.......ppp.EEEEEE.", "yyyyyyyyyyyy.EEEEEE.", "yyyyyyyyyyyyyyyyyyyy"],
	"레드필드": ["cccccc..pppp..cccccc", "......ppppppp.......", ".....NNNNNNNNNN.....", ".....NNNNNNNNNN.....", ".HHH.NNqqqqqqNN.EEE.", ".HHH.NNqqppqqNN.EEE.", ".HHH.NNqqppqqNN.EEE.", ".HHH.NNqqqqqqNN.EEE.", ".HHH.NNNNNNNNNN.EEE.", ".HHH.NNNNNNNNNN.EEE.", "......pppppppp......", ".LLLLLpppppppp.TTT..", ".LLLLLpppppppp.TTT..", ".LLLLL.UUUUUU..TTT..", ".......UUUUUU.......", "kkkkkk........RRRRRR"],
	"노스게이트": ["yyyyyyyyppppyyyyyyyy", "yy......pppp......yy", "yy.HHHH.pppp.HHHH.yy", "yy.HHHH.pppp.HHHH.yy", "yy.....pppppp.....yy", "yy.LLLLpMMMMpUUUU.yy", "yy.LLLLpMMMMpUUUU.yy", "yy.LLLLpMMMMpUUUU.yy", "yy.....pppppp.....yy", "yy.wwwwwbbwwwwwww.yy", "yy.wwwwwbbwwwwwww.yy", "yy.....pppppp.....yy", "yy.RRR.EEEEEE.RRR.yy", "yy.RRR.EEEEEE.RRR.yy", "yy................yy", "yyyyyyyyyyyyyyyyyyyy"],
	"스톤크릭": ["cccc....pppp....cccc", "qqqqqqqqppppqqqqqqqq", "qqqqqqqqppppqqqqqqqq", "qqqqqqqqppppqqqqqqqq", "qqqqqqppppppppqqqqqq", "qqqqqqppTTTTppqqqqqq", "qqqqqqppTTTTppqqqqqq", "qqqqqqppTTTTppqqqqqq", "qqqqqqppppppppqqqqqq", "......pppppppp......", ".LLLLL.pppppp.MMMMM.", ".LLLLL.pppppp.MMMMM.", ".LLLLL.pppppp.MMMMM.", "........pppp........", ".HHHHHH.EEEE.RRRRRR.", ".HHHHHH.EEEE.RRRRRR."],
	"메이플턴": ["cccc....pppp....cccc", "........pppp........", ".HHHHH..pppp..HHHHH.", ".HHHHH..pppp..HHHHH.", "......pppppppp......", ".EEE.PpqqqqqqpP.UUU.", ".EEE..pqqqqqqp..UUU.", ".EEE.PpqqqqqqpP.UUU.", "......pqqqqqqp......", ".RRR.PpqqqqqqpP.RRR.", ".RRR..pqqqqqqp..RRR.", ".RRR.PpqqqqqqpP.RRR.", "......pppppppp......", "yyyy...pOOOOp...yyyy", "yyyy...pOOOOp...yyyy", "yyyy...pOOOOp...yyyy"],
	"포그헤이븐": ["cccccc..pppp..cccccc", "........pppp........", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", ".VVVVVVVppppVVVVVVV.", "........ssss........", ".LLLLL.pppppp.MMMMM.", ".LLLLL.pppppp.MMMMM.", ".LLLLL.pppppp.MMMMM.", "...wwwwwbbwwwwww....", ".RRRRRR.pp..UUUUUU..", ".RRRRRR.pp..UUUUUU.."],
}
## 이름, 벽, 색 둘, 지붕, 지붕 재료, 지붕 색, 테두리, 탑과 본관의 벽, 정문의 색
const LOOK := {
	"그레이하버": ["그레이하버 대학교", "hall", ["d8cdb4", "3a4a54"], "mansard", "copper", "6a9a88", "f0e8d4", "palace", "8a8474"],
	"애쉬포드": ["애쉬포드 대학교", "hallg", ["b8a890", "3a3f4a"], "gable", "slate", "4a4f5a", "e0d4bc", "hallg", "8a7a64"],
	"밀브룩": ["밀브룩 대학교", "hall", ["a4563c", "2f3a40"], "gable", "tile", "8c4a34", "f0e8d8", "hall", "8c4a34"],
	"아이언턴": ["아이언턴 공과대학교", "brutal", ["a29c90", "23282a"], "flat", "flat", "85827a", "b8b2a4", "brutal", "8a4a2a"],
	"파인릿지": ["파인릿지 산림대학교", "timber", ["9a6c42", "2f4038"], "gable", "green", "6f9048", "d0a874", "timber", "6a4a2c"],
	"레드필드": ["레드필드 과학기술원", "glassband", ["2a2a34", "4a3a68"], "flat", "flat", "34353e", "b088d8", "glass", "3a2a4a"],
	"노스게이트": ["노스게이트 대학교", "timberframe", ["ece6d6", "6a4a34"], "giwa", "giwa", "4a5058", "8a6a4a", "timberframe", "8a3a2a"],
	"스톤크릭": ["스톤크릭 대학교", "hallg", ["c4bca8", "2a3238"], "hip", "copper", "6f9a86", "e6d8b4", "hallg", "8a7a54"],
	"메이플턴": ["메이플턴 대학교", "hall", ["a8543e", "2f3a40"], "hip", "slate", "5a6066", "f4ece0", "hall", "a8543e"],
	"포그헤이븐": ["포그헤이븐 여자대학교", "grid", ["f0f2f0", "2f5a74"], "wave", "lead", "c4ced2", "ffffff", "glassband", "4a7a8c"],
}
const HIGH := {"M": 480.0, "L": 400.0, "H": 384.0, "E": 352.0, "R": 528.0, "U": 264.0, "C": 300.0, "O": 330.0, "N": 352.0, "P": 200.0, "V": 230.0}
const SIGNS := {
	"uc_0": "그레이하버 대학교", "uc_1": "애쉬포드 대학교", "uc_2": "밀브룩 대학교", "uc_3": "아이언턴 공과대학교", "uc_4": "파인릿지 산림대학교", "uc_5": "레드필드 과학기술원", "uc_6": "노스게이트 대학교", "uc_7": "스톤크릭 대학교", "uc_8": "메이플턴 대학교", "uc_9": "포그헤이븐 여자대학교",
	"uc_M": "대학 본부", "uc_L": "중앙도서관", "uc_H": "인문사회관", "uc_E": "공학관", "uc_R": "학생생활관", "uc_U": "학생회관", "uc_C": "대학 예배당", "uc_N": "중앙연구동", "uc_V": "골짜기 강의동",
}
const NOTES: Array[String] = [
	"강의실 칠판의 글씨\n\n오늘 휴강.\n그 밑에 날짜가 스무 개쯤 적혀 있고, 모두 줄이 그어져 있다.",
	"도서관 대출대의 쪽지\n\n연체료는 받지 않습니다.\n책은 태우셔도 됩니다. 시집만은 남겨 주세요.",
	"기숙사 게시판\n\n통금 시간 변경 안내\n앞으로 통금은 해가 질 때부터 해가 뜰 때까지입니다. 사감도 지킵니다.",
	"학생회관 벽의 대자보\n\n학교는 우리를 버렸지만 우리는 학교를 버리지 않는다.\n\n서명 212명. 그 가운데 190명의 이름에 줄이 그어져 있다.",
	"연구 일지\n\n시료 14번이 유리를 두드린다.\n박자가 있다.\n지도교수님이 좋아하시던 노래다.",
	"시험지\n\n1번. 다음 중 살아남기 위해 버려야 할 것을 고르고 이유를 서술하시오.\n\n답안은 비어 있고 눈물 자국만 있다.",
	"동아리방 문에 붙은 종이\n\n신입 부원 모집.\n조건: 물리지 않았을 것. 노래를 못해도 됨.",
	"총장실 책상의 편지\n\n졸업식은 그대로 하겠습니다. 단 한 명이 와도 이름을 부르겠습니다.",
]


static func title(one: Dictionary) -> String:
	return LOOK[one["name"]][0]


static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		if not PLAN.has(plan.towns[i]["name"]):
			continue
		var one := {}
		for want: Array in [[0, 10, 7.0], [0, 24, 5.0], [0, 44, 3.0]]:
			one = Grand.seat(plan, i, "univ", LONG, DEEP, ["gate", "yard", "yard", "back"], {"gap": [want[0], want[1]], "hide": want[2]})
			if not one.is_empty():
				break
		if one.is_empty():
			push_warning("대학 자리가 없어요: %s" % plan.towns[i]["name"])
			continue
		one["look"] = PLAN.keys().find(one["name"])
		Grand.settle(plan, one, "uc_")


# ---------------------------------------------------------------- 도면

static func at(name: String, cu: int, cv: int) -> String:
	if cu < 0 or cv < 0 or cu >= LONG * 4 or cv >= DEEP * 4:
		return "."
	return (PLAN[name][cv] as String)[cu]


## 같은 글자끼리 이어진 가장 큰 네모들 (글자, 16칸 단위의 네모)
static func rects(name: String) -> Array:
	var out: Array = []
	var seen := {}
	for cv in DEEP * 4:
		for cu in LONG * 4:
			var c := at(name, cu, cv)
			if c == "." or seen.has(Vector2i(cu, cv)):
				continue
			var same := func(x: int, y: int) -> bool: return at(name, x, y) == c and not seen.has(Vector2i(x, y))
			var w := 1
			while same.call(cu + w, cv):
				w += 1
			var h := 1
			while range(w).all(func(k: int) -> bool: return same.call(cu + k, cv + h)):
				h += 1
			for y in h:
				for x in w:
					seen[Vector2i(cu + x, cv + y)] = true
			out.append([c, Rect2i(cu, cv, w, h)])
	return out


static func book(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [], "marks": []}
	var name: String = one["name"]
	var k: Array = LOOK[name]
	var wide := LONG * 64
	var f: Array = out["floors"]
	f.append_array([[Rect2i(5, 6, wide - 10, DEEP * 64 - 11), Airport.GRASS], [Rect2i(wide / 2 - 9, 0, 18, 6), Airport.ROAD]])
	var named := {}
	for e: Array in rects(name):
		var c: String = e[0]
		var r := Rect2i(e[1].position * G, e[1].size * G)
		match c:
			"p", "b", "s": f.append([r, Stations.PLAZA])
			"c":
				f.append([r.intersection(Rect2i(6, 6, wide - 12, 999)), Airport.LOT])
				for i in range(1, r.size.x / 4):
					for v in range(maxi(r.position.y, 8), r.end.y - 6, 16):
						out["marks"].append([r.position.x + i * 4.0, v + 2.0, 0.16, 6.2, Airport.WHITE])
			"w": _water(name, out, e[1])
			"y": pass
			"q": _quad(name, out, r)
			"t":
				f.append_array([[r.grow_individual(-6, -1, 0, -7), Schools.TRACK], [Rect2i(r.position + Vector2i(13, 7), r.size - Vector2i(20, 20)), Schools.TURF]])
				Schools._pitch(out, Rect2(r.position + Vector2i(14, 8), r.size - Vector2i(22, 22)))
			"k":
				f.append([r.grow_individual(-6, 0, 0, 0 if r.end.y < DEEP * 64 else -6), Schools.SOFT])
				for i in r.size.x / G:
					var p := Vector2(r.position.x + i * G, r.position.y)
					if i > 0:
						out["marks"].append([p.x, p.y + 1.0, 0.16, r.size.y - 8.0, Airport.WHITE])
			_:
				f.append([r, Stations.MARBLE])
				_block(out, one, k, c, r, named)
	_holes(name, out)
	_gate(out, one, k)
	return out


## 물가: 잔디 둑을 두고 파여요. 다리 쪽은 바짝 붙어요
static func _water(name: String, out: Dictionary, e: Rect2i) -> void:
	var tall := range(e.position.y, e.end.y)
	var broad := range(e.position.x, e.end.x)
	var a := 0 if tall.any(func(y: int) -> bool: return at(name, e.position.x - 1, y) in ["b", "w"]) else 4
	var b := 0 if tall.any(func(y: int) -> bool: return at(name, e.end.x, y) in ["b", "w"]) else 4
	var up := 0 if broad.any(func(x: int) -> bool: return at(name, x, e.position.y - 1) == "w") else 3
	var down := 0 if broad.any(func(x: int) -> bool: return at(name, x, e.end.y) == "w") else 3
	var r := Rect2i(e.position * G, e.size * G)
	out["floors"].append([r.grow_individual(-a, -up, -b, -down), Harbor.WATER])


## 안뜰의 잔디밭: 가운데를 지나는 돌길
static func _quad(name: String, out: Dictionary, r: Rect2i) -> void:
	var c := r.get_center()
	if r.size.x >= 32:
		out["floors"].append([Rect2i(r.position.x, c.y - 1, r.size.x, 3), Stations.PLAZA])
	if r.size.y >= 32:
		out["floors"].append([Rect2i(c.x - 1, r.position.y, 3, r.size.y), Stations.PLAZA])
	if r.size.x >= 64 and r.size.y >= 48:
		out["floors"].append([Rect2i(c - Vector2i(6, 6), Vector2i(13, 13)), Stations.PLAZA])


static func _roof(form: String, r: Rect2i) -> Dictionary:
	var u := r.size.x >= r.size.y
	var short := mini(r.size.x, r.size.y)
	match form:
		"gable": return {"roof": "gable_u" if u else "gable_v", "rise": 40.0 + short * 2.2}
		"wave": return {"roof": "vault_v" if u else "vault_u", "n": maxi(2, maxi(r.size.x, r.size.y) / 14), "rise": 38.0}
		"flat": return {"roof": "flat", "rise": 0.0}
		"giwa": return {"roof": "giwa", "rise": 50.0 + short * 1.6}
		"hip": return {"roof": "hip", "rise": 40.0 + short * 1.3}
	return {"roof": form, "rise": 90.0}


static func _block(out: Dictionary, one: Dictionary, k: Array, c: String, r: Rect2i, named: Dictionary) -> void:
	var b: Array = out["blocks"]
	var body := {"r": r, "z": HIGH.get(c, 300.0), "skin": k[1], "tone": k[2], "top": k[4], "tint": k[5], "trim": k[6], "post": k[6], "inner": "e8e2d2"}.merged(_roof(k[3], r))
	var mid := Vector2(r.get_center())
	var front := at(one["name"], int(mid.x) / G, r.position.y / G - 1)
	match c:
		"T": _tower(b, one, k, body, r)
		"O":                             # 둥근 지붕의 도서관과 기둥 현관
			b.append(body.merged({"roof": "flat", "top": "flat", "tint": "c8c0ac", "skin": k[7]}, true))
			b.append(body.merged({"r": r.grow_individual(-12, -4, -12, -4), "z": 420.0, "roof": "dome", "rise": 230.0, "over": true, "skin": "edge", "tone": [Color(k[6]).to_html(false), k[2][1]]}, true))
			b.append(body.merged({"r": Rect2i(r.position.x + 16, r.position.y - 5, r.size.x - 32, 5), "z": 220.0, "lift": 34.0, "roof": "gable_v", "rise": 70.0, "stout": true, "step": Vector2i(4, 4), "skin": "edge", "tone": [k[6], k[2][1]]}, true))
			_word(out, "uc_L", mid.x, r.position.y, 250.0, 16.0, "3a4a54")
			return
		"C":                             # 뾰족지붕의 예배당과 종탑
			b.append(body.merged({"roof": "gable_v", "rise": 150.0}, true))
			b.append(body.merged({"r": Rect2i(int(mid.x) - 6, r.position.y, 12, 12), "z": 540.0, "roof": "spire", "rise": 240.0, "over": true, "skin": "tower"}, true))
		"N":                             # 고리 모양의 유리 연구동
			b.append(body.merged({"roof": "flat", "tint": "3a3c46", "skin": "glassband", "tone": ["3a3850", "7a5ab0"]}, true))
		"V":                             # 풀밭 지붕, 골짜기 쪽은 온통 유리
			b.append(body.merged({"roof": "flat", "top": "green", "tint": "6d8a4e", "skin": "glassband", "tone": ["b8ccd0", "4a7a8c"], "trim": "e8ecea"}, true))
			for i in 3:
				b.append(body.merged({"r": Rect2i(r.position + Vector2i(18 + i * 30, 22 + i * 26), Vector2i(14, 8)), "z": 262.0, "over": true, "roof": "gable_u", "rise": 22.0, "top": "glass", "tint": "8fb4c4", "skin": "glassband"}, true))
		"P":
			b.append(body)
			b.append(body.merged({"r": Rect2i(r.end.x if r.position.x < LONG * 32 else r.position.x - 3, r.position.y + 2, 3, 12), "z": 130.0, "lift": 14.0, "roof": "flat", "step": Vector2i(2, 3), "skin": "edge", "tone": [k[6], k[2][1]]}, true))
			return
		"E": b.append(body.merged({"roof": "saw_v", "n": r.size.x / 10, "rise": 58.0, "top": "tin"}, true) if one["name"] == "아이언턴" else body)
		"M":
			b.append(body.merged({"skin": k[7]}, true))
			if r.size.x >= 48 and not one["name"] in ["애쉬포드", "노스게이트"]:      # 본관 한가운데가 솟아요
				var form := _roof(k[3] if k[3] != "wave" else "flat", Rect2i(0, 0, 20, 14))
				b.append(body.merged({"r": Rect2i(int(mid.x) - 10, r.position.y - 1, 20, 14), "z": 600.0, "over": true, "skin": k[7]}, true).merged(form, true))
				if at(one["name"], int(mid.x) / G, r.position.y / G - 1) in ["p", "."]:
					out["signs"].append({"what": "clock", "at": Vector2(mid.x, r.position.y - 1), "side": "n", "z": 550.0, "r": 34.0, "time": one["look"] * 0.8})
		_: b.append(body)
	# 건물마다 이름은 한 번씩만
	if named.has(c) or HOUSE.contains(front) or r.size.x < 32 or not SIGNS.has("uc_" + c):
		return
	named[c] = true
	if c == "M":
		_word(out, "uc_M", mid.x, r.position.y - (1 if r.size.x >= 48 and not one["name"] in ["애쉬포드", "노스게이트"] else 0), 330.0, 13.0, "2a3038")
	else:
		_word(out, "uc_" + c, mid.x if c != "V" else mid.x + 30, r.position.y, minf(HIGH[c] - 36.0, 224.0) if c != "C" else 180.0, 13.0, "2a3038")


static func _word(out: Dictionary, art: String, u: float, v: float, z: float, wide: float, board: String) -> void:
	out["signs"].append({"what": "word", "at": Vector2(u, v), "side": "n", "z": z, "wide": wide, "art": art, "flat": true, "board": board})


## 캠퍼스마다 하나씩 우뚝한 탑
static func _tower(b: Array, one: Dictionary, k: Array, body: Dictionary, r: Rect2i) -> void:
	match String(one["name"]):
		"스톤크릭":                      # 마천루처럼 층층이 물러서는 배움의 탑
			for e: Array in [[0, 268.0, "flat"], [5, 856.0, "flat"], [10, 1190.0, "flat"], [15, 1360.0, "hip"]]:
				b.append(body.merged({"r": r.grow_individual(-e[0] - (0 if e[0] == 0 else 5), -e[0], -e[0] - (0 if e[0] == 0 else 5), -e[0]), "z": e[1], "roof": e[2], "rise": 130.0, "over": e[0] > 0, "skin": "hallg", "top": "flat" if e[2] == "flat" else k[4], "tint": "b0a488" if e[2] == "flat" else k[5]}, true))
		"레드필드":                      # 통유리 연구 탑
			b.append(body.merged({"z": 780.0, "skin": "glass", "tone": ["4a4468", "8a6ad0"]}, true))
			b.append(body.merged({"r": r.grow(-12), "z": 850.0, "over": true, "skin": "ribs2", "tone": ["b088d8", "2a2a34"]}, true))
		"아이언턴":                      # 옛 용광로 굴뚝을 닮은 콘크리트 시계탑
			b.append(body.merged({"z": 200.0, "roof": "flat"}, true))
			b.append(body.merged({"r": r.grow(-8), "z": 720.0, "roof": "flat", "over": true, "skin": "slits"}, true))
			b.append(body.merged({"r": r.grow(-11), "z": 810.0, "roof": "flat", "over": true, "skin": "ribs2", "tone": ["a8562e", "5a3420"]}, true))
		_:                               # 애쉬포드의 문루, 밀브룩의 종탑
			b.append(body.merged({"z": 660.0, "roof": "spire", "rise": 250.0, "skin": "tower"}, true))


## 문: 붙은 건물끼리는 훤히, 돌길과 안뜰 쪽으로는 유리문. 칸과 칸 사이에는 칸막이
static func _holes(name: String, out: Dictionary) -> void:
	for cv in DEEP * 4:
		for cu in LONG * 4:
			var c := at(name, cu, cv)
			if not HOUSE.contains(c):
				continue
			var p := Vector2i(cu, cv) * G
			if c in ["H", "E", "R", "M", "V", "N"]:
				if at(name, cu + 1, cv) == c:
					out["walls"].append(Rect2i(p.x + G, p.y, 1, G))
					out["doors"].append(Rect2i(p.x + G - 1, p.y + 6, 2, 4))
				if at(name, cu, cv + 1) == c:
					out["walls"].append(Rect2i(p.x, p.y + G, G, 1))
					out["doors"].append(Rect2i(p.x + 6, p.y + G - 1, 4, 2))
			for d: Vector2i in WorldMap.DIRS:
				var to := at(name, cu + d.x, cv + d.y)
				var w := 0
				if HOUSE.contains(to):
					w = 6
				elif to in ["p", "q"]:
					w = 4
				elif to in [".", "y"] and (cu + cv) % 2 == 0 and Rect2i(0, 0, LONG * 4, DEEP * 4).has_point(Vector2i(cu + d.x, cv + d.y)):
					w = 2
				if w == 0:
					continue
				var a := (G - w) / 2
				if d.x != 0:
					out["doors"].append(Rect2i(p.x + (G - 1 if d.x > 0 else -1), p.y + a, 2, w))
				else:
					out["doors"].append(Rect2i(p.x + a, p.y + (G - 1 if d.y > 0 else -1), w, 2))


## 정문: 이름을 건 큰 문. 도시마다 모양이 달라요
static func _gate(out: Dictionary, one: Dictionary, k: Array) -> void:
	var r := Rect2i(LONG * 32 - 11, 6, 22, 3)
	var top := _roof(k[3] if not k[3] in ["wave", "mansard"] else "flat", Rect2i(0, 0, 22, 4))
	out["blocks"].append({"r": r, "z": 236.0, "lift": 62.0, "stout": true, "step": Vector2i(7, 2), "post": k[8], "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[8], k[6]]}.merged(top))
	_word(out, "uc_%d" % one["look"], LONG * 32, 6, 186.0, 14.0, Color(k[8]).darkened(0.5).to_html(false))
	out["signs"].append({"what": "word", "at": Vector2(LONG * 32, 9), "side": "s", "z": 186.0, "wide": 14.0, "art": "uc_%d" % one["look"], "flat": true, "board": Color(k[8]).darkened(0.5).to_html(false)})      # 나가는 쪽에서도 보이게


# ---------------------------------------------------------------- 짓기

static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


static func _loot(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, from: Array, chance: float) -> void:
	if rng.randf() < chance * 1.7:
		Airport._pile(s, one, p.x + rng.randi_range(6, 9), p.y + rng.randi_range(6, 9), from[rng.randi_range(0, from.size() - 1)], false)


static func _foes(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, n: int) -> void:
	for i in n:
		Airport._foe(s, one, p.x + rng.randi_range(2, 13), p.y + rng.randi_range(2, 13), "walker~" if rng.randf() < 0.35 else "walker")


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var o := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32)) / 64 * 4
	var name: String = one["name"]
	for y in 4:
		for x in 4:
			var cu := o.x + x
			var cv := o.y + y
			var c := at(name, cu, cv)
			var p := Vector2i(cu, cv) * G
			var n := posmod(hash([name, cu, cv]), 997)
			if HOUSE.contains(c):
				_room(s, rng, one, p, c, n)
			else:
				_open(s, rng, one, p, c, n, cu, cv)


## 방 하나 (16×16). 가운데로는 지나다닐 수 있게 비워 둬요
static func _room(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, c: String, n: int) -> void:
	var kind: String = {"H": "class", "M": ["office", "class", "lobby"][n % 3], "L": "books", "O": "books", "E": ["lab", "lab", "class"][n % 3], "N": ["lab", "office", "lab"][n % 3], "R": "dorm", "U": ["eat", "club"][n % 2], "C": "pews", "T": "lobby", "P": "office", "V": ["class", "books", "eat", "class"][n % 4]}[c]
	match kind:
		"class":
			_set_at(s, one, "chalkboard", p.x + 5, p.y + 14)
			for v: int in [2, 11]:
				_set_at(s, one, "classdesks", p.x + 1, p.y + v)
				_set_at(s, one, "classdesks", p.x + 11, p.y + v)
			_loot(s, rng, one, p, [{"paper": 2}, {"battery": 1}, {"water": 1}], 0.2)
		"books":
			for v: int in [2, 4, 11, 13]:
				for u: int in [1, 9]:
					if rng.randf() < 0.9:
						_set_at(s, one, "bookstack", p.x + u, p.y + v)
			if n % 2:
				_set_at(s, one, "readtable", p.x + 1, p.y + 7)
			_loot(s, rng, one, p, [{"candle": 2}, {"paper": 3}, {"battery": 1}], 0.2)
		"lab":
			for v: int in [2, 11]:
				for u: int in [1, 10]:
					_set_at(s, one, "labbench", p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"disinfect": 1, "bandage": 1}, {"battery": 3}, {"part": 2}], 0.3)
		"dorm":
			for u: int in [1, 11]:
				for v: int in [1, 10]:
					_set_at(s, one, "bedset", p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"ramen": 3}, {"a:jacket": 1}, {"soap": 1, "water": 1}, {"soju": 1, "ramen": 1}], 0.35)
		"eat":
			_set_at(s, one, "lunchtable", p.x + 1, p.y + 2)
			_set_at(s, one, "lunchtable", p.x + 9, p.y + 2)
			_set_at(s, one, "foodcounter", p.x + 3, p.y + 11)
			_loot(s, rng, one, p, [{"can": 3}, {"food": 3}, {"ramen": 2, "water": 2}], 0.5)
		"club":
			_set_at(s, one, "piano", p.x + 1, p.y + 2)
			_set_at(s, one, "trophycase", p.x + 10, p.y + 13)
			_set_at(s, one, "foodtable", p.x + 11, p.y + 3)
			_loot(s, rng, one, p, [{"w:bat": 1}, {"juice": 2}, {"battery": 2}], 0.4)
		"office":
			_set_at(s, one, "readtable", p.x + 1, p.y + 2)
			_set_at(s, one, "trophycase", p.x + 1, p.y + 13)
			_set_at(s, one, "bookstack", p.x + 9, p.y + 13)
			_loot(s, rng, one, p, [{"radio": 1}, {"candle": 1, "lighter": 1}], 0.25)
		"lobby":
			_set_at(s, one, "planterseat", p.x + 1, p.y + 2)
			_set_at(s, one, "campusboard", p.x + 10, p.y + 13)
		"pews":
			for v: int in [2, 5, 10, 13]:
				_set_at(s, one, "pew", p.x, p.y + v)
				_set_at(s, one, "pew", p.x + 9, p.y + v)
	_foes(s, rng, one, p, 1 + rng.randi_range(0, 1))
	if rng.randf() < 0.3:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], p.x + 8, p.y + 5, {"n": rng.randi_range(0, 3)})
	if n % 17 == 3:
		Airport._note(s, one, p.x + 7, p.y + 6, NOTES, n)


static func _open(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, c: String, n: int, cu: int, cv: int) -> void:
	var name: String = one["name"]
	var spot := Vector2i(cu, cv)
	match c:
		"y": Airport._trees(s, rng, one, Rect2i(p.x, p.y, 16, 16), 0.09)
		".":
			Airport._trees(s, rng, one, Rect2i(p.x + 2, p.y + 2, 12, 12), 0.045)
			if n % 6 == 0:
				_set_at(s, one, "airplanter", p.x + 5, p.y + 7)
		"q":
			Airport._trees(s, rng, one, Rect2i(p.x + 1, p.y + 1, 5, 5), 0.1)
			Airport._trees(s, rng, one, Rect2i(p.x + 10, p.y + 10, 5, 5), 0.1)
			if n % 5 == 0:
				Airport._put_as(s, one, "gateseat", p.x + 3, p.y + 6, Vector2i(6, 2))
		"p":
			var side := at(name, cu - 1, cv) != "p" or at(name, cu + 1, cv) != "p"
			if spot == Vector2i(8, 1):
				_set_at(s, one, "namestone", p.x + 1, p.y + 6)
			elif spot == Vector2i(11, 1):
				_set_at(s, one, "campusboard", p.x + 9, p.y + 8)
			elif side:
				if n % 3 != 0:
					_set_at(s, one, ["festtent", "festtent", "campusboard", "bikerack"][n % 4], p.x + 5, p.y + 6)
				Airport._drop(s, one, "lightpost", p.x + 2, p.y + 2)
			elif n % 3 == 0 and cv > 1:
				_set_at(s, one, "planterseat", p.x + 5, p.y + 6)
			_loot(s, rng, one, p, [{"water": 2}, {"food": 1}, {"juice": 1}], 0.08)
		"b":
			if at(name, cu - 1, cv) == "w":
				for i in 4:
					Airport._put_as(s, one, "stonerail", p.x, p.y + i * 4, Vector2i(1, 4))
			if at(name, cu + 1, cv) == "w":
				for i in 4:
					Airport._put_as(s, one, "stonerail", p.x + 15, p.y + i * 4, Vector2i(1, 4))
		"s":
			_set_at(s, one, "bleacher", p.x + 2, p.y + 4)
			_set_at(s, one, "bleacher", p.x + 2, p.y + 9)
		"c":
			for i in 4:
				if rng.randf() < 0.42 and p.x + i * 4 > 6 and p.x + i * 4 < LONG * 64 - 9:
					Airport._car(s, rng, one, "bus" if n % 23 == 0 and i == 1 else "any", p.x + 2 + i * 4, p.y + (13 if cv == 0 else 5), Vector2(0, 1), 0.5)
		"k":
			if at(name, cu, cv - 1) != "k":
				_set_at(s, one, "hoopa", p.x + 6, p.y + 2)
			if at(name, cu, cv + 1) != "k":
				_set_at(s, one, "hoopb", p.x + 6, p.y + 7)
		"t":
			var ball := at(name, cu, cv - 1) == "t" and at(name, cu, cv + 1) == "t"
			if ball and at(name, cu - 1, cv) != "t":
				Airport._put_as(s, one, "goalpost", p.x + 14, p.y + 2, Vector2i(2, 6))
			elif ball and at(name, cu + 1, cv) != "t":
				Airport._put_as(s, one, "goalpost", p.x + 6, p.y + 2, Vector2i(2, 6))
		"w":
			if n % 3 == 0:
				_set_at(s, one, "lotusbed0", p.x + 5, p.y + 6)
	# 캠퍼스마다의 상징: 책을 든 어머니상, 그 앞의 분수
	if c == "p" and spot == MOTHER.get(name, Vector2i.ZERO) - Vector2i(0, 2):
		_set_at(s, one, "fountain", p.x + 12, p.y + 5)
	if spot == MOTHER.get(name, Vector2i(-1, -1)):
		_set_at(s, one, "almamater", p.x + 13, p.y + 5)
	if c != "w" and rng.randf() < 0.55:
		_foes(s, rng, one, p, 1)
	if c != "w" and rng.randf() < 0.18:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], p.x + rng.randi_range(2, 13), p.y + rng.randi_range(2, 13), {"n": rng.randi_range(0, 3)})


const MOTHER := {
	"그레이하버": Vector2i(9, 7), "애쉬포드": Vector2i(9, 10), "밀브룩": Vector2i(9, 7), "아이언턴": Vector2i(9, 4), "파인릿지": Vector2i(9, 3),
	"레드필드": Vector2i(9, 10), "노스게이트": Vector2i(9, 4), "스톤크릭": Vector2i(9, 3), "메이플턴": Vector2i(9, 4), "포그헤이븐": Vector2i(9, 11),
}
