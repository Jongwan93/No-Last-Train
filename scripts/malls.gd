class_name Malls
extends RefCounted
## 큰 도시마다 하나씩 있는 교외의 대형 쇼핑몰. 도시 바로 바깥에 5×4구역을 써요.
## 백화점 하나가 아니라, 유리 지붕을 인 넓은 복도를 따라 가게가 늘어서고 끝마다 큰 매장이 붙은 납작하고 넓은 건물이에요.
## 둘레는 온통 주차장. 평면은 도시마다 달라요: 아래 지도의 글자 하나가 16칸 네모예요.
##   . 주차장   s 가게   h v 유리 지붕 복도 (가로, 세로)   X 복도가 만나는 큰 홀   F 식당가   o 하늘이 트인 안뜰
##   A 백화점   B 대형 마트   C 영화관   D 가구와 공구
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const LONG := 5
const DEEP := 4
const G := 16
const TOP := 3                         # 지도의 첫 줄이 놓이는 줄 (앞쪽 세 줄은 주차장)
const HALL := "hvXF"
const PLAN := {
	"그레이하버": ["..AAA....svs....BBB.", "..AAAsssssvsssssBBB.", "..AAAXhhhhXhhhhXBBB.", "....svssssvssssvs...", "....svssssvssssvs...", "..CCCXhhhhXhhhhXDDD.", "..CCCssssFFFssssDDD.", "..CCC....FFF....DDD."],
	"애쉬포드": ["........svs.........", "........svs.........", "..AAAssssvssssBBB...", "..AAAhhhhXhhhhBBB...", "..AAAssssvssssBBB...", "........svs.........", "........FFF.........", "........FFF........."],
	"밀브룩": ["..AAAsvs............", "..AAAsvssssssss.....", "..AAAhXhhhhhhhXBBB..", ".....sssssssssvBBB..", ".............svBBB..", "........ssssssvs....", ".....CCCXhhhhhXs....", ".....CCCFFFssss.....", ".....CCCFFF........."],
	"아이언턴": ["..AAssssssvssssssBB.", "..AAhhhhXhhhXhhhhBB.", "..AAssssvsssvssssBB.", ".......svFFFvs......", ".......svFFFvs......", ".......sXhhhXs......", "........sssss......."],
	"파인릿지": ["......ssssvssss.....", "..AAAXhhhhXhhhhXBBB.", "..AAAvsooooooosvBBB.", "....svsooooooosvs...", "....svsooooooosvs...", ".....XhhhhXhhhhX....", ".....ssssFFFssss....", ".........FFF........"],
	"레드필드": ["..AAAAssssvssssBBBB.", "..AAAAhhhhXhhhhBBBB.", "..AAAAssssvssssBBBB.", ".........svs........", ".........svs........", "......CCChXhDDD.....", "......CCCFFFDDD.....", "......CCCFFFDDD....."],
	"노스게이트": ["...svssvssvssvs.....", "...svssvssvssvs.....", "...svssvssvssvs.....", "..AAXhhXhhXhhXhBBB..", "..AAssssFFFssssBBB..", "..AA....FFF....BBB.."],
	"스톤크릭": ["..AAAsvs....svsBBB..", "..AAAsvssssssvsBBB..", "..AAAhXhhhhhhXhBBB..", "..AAAsvssFFssvsBBB..", ".....svs.FF.svs.....", ".....CCC....DDD.....", ".....CCC....DDD....."],
	"메이플턴": ["....ssssssvssss.....", "..AAXhhhhhXhhhhBBB..", "..AAvssssssssssBBB..", "...svs..............", "...svsssssss........", "....XhhhhhhhCCC.....", "....ssFFFsssCCC.....", "......FFF...CCC....."],
	"포그헤이븐": ["..AAAssv............", "..AAAhhXsss.........", "..AAAssXhhXsss......", ".......sssXhhXss....", "..........sssXhhBBB.", "............FFFsBBB.", "............FFF.BBB."],
}
## 이름, 복도 지붕의 모양, 재료, 색, 복도 벽, 큰 홀의 지붕, 가게 벽과 색 둘, 테두리, 큰 매장의 색 넷
const LOOK := {
	"그레이하버": ["하버 스퀘어 몰", "arch", "glass", "8fb4c4", "glassband", "dome", "grid", ["d8dcda", "2c3a44"], "f4f6f4", ["3a4a58", "b8c4c8", "8a3a3a", "c8a05a"]],
	"애쉬포드": ["무지개 갤러리아", "ogee", "glass", "d8a8c8", "great", "dome", "plaster2", ["f4d8dc", "7a5a8a"], "fff4e8", ["b85a7a", "7ab0c8", "8a6ab0", "e8c070"]],
	"밀브룩": ["튤립 아케이드", "vault", "glass", "8fb0a4", "arcade", "hip", "arcade", ["a4604a", "2f3a40"], "f0e8d8", ["7a4034", "3a5a50", "4a4a5a", "a8784a"]],
	"아이언턴": ["옛 제철소 몰", "saw", "glass", "9ab0b4", "bays", "saw", "bays", ["8a4a34", "2a2e30"], "c8a888", ["5a5450", "9a6a4a", "3a4448", "b0823a"]],
	"파인릿지": ["숲안뜰 몰", "gable", "glass", "a4c49a", "timber", "hip", "timber", ["b08a5c", "2f4a3a"], "e8dcc0", ["5a7a4a", "c8b48a", "4a5a48", "a8683c"]],
	"레드필드": ["네온 가든 몰", "arch", "glass", "b088d8", "glassband", "sweep", "glassband", ["2c2440", "d84a9a"], "f0c04a", ["d84a8a", "3a8ac8", "4a2a6a", "f0a03a"]],
	"노스게이트": ["북문 장터 몰", "gable", "giwa", "4a525a", "plaster", "giwa", "plaster", ["efe6d2", "7a4a30"], "8a5a3a", ["8a4a34", "d8c8a4", "3f5a50", "6a4a34"]],
	"스톤크릭": ["강변 콩코스", "vault", "copper", "7aa890", "deco", "dome", "deco", ["d8c8a0", "2f3438"], "c8a04a", ["3a3a40", "c8a050", "6a2f34", "2f5a58"]],
	"메이플턴": ["단풍나무 몰", "fly", "lead", "c8ccc8", "grid", "hip", "planks", ["c86a3a", "f0e4d0"], "f4ece0", ["a83a2a", "e0d4c0", "3a4a6a", "d8983a"]],
	"포그헤이븐": ["파도 몰", "wave", "glass", "9cc8d4", "edge", "ogee", "plaster2", ["f4f6f4", "3f7a94"], "ffffff", ["3a7a94", "e8b48a", "2f4a5a", "e8dcc4"]],
}
const BIG := {"A": "dept", "B": "market", "C": "cinema", "D": "home"}
const SIGNS := {
	"ml_0": "하버 스퀘어 몰", "ml_1": "무지개 갤러리아", "ml_2": "튤립 아케이드", "ml_3": "옛 제철소 몰", "ml_4": "숲안뜰 몰", "ml_5": "네온 가든 몰", "ml_6": "북문 장터 몰", "ml_7": "강변 콩코스", "ml_8": "단풍나무 몰", "ml_9": "파도 몰",
	"ml_dept": "모란백화점", "ml_market": "한아름마트", "ml_cinema": "별빛시네마", "ml_home": "뚝딱홈",
}
const SHOPS: Array[String] = ["wear", "wear", "shoes", "books", "toys", "drug", "phone", "sport", "cafe", "gems", "wear", "home"]
const NOTES: Array[String] = [
	"안내 데스크의 종이\n\n길 잃은 아이 11명 보호 중.\n찾으러 온 부모 0명.\n\n밑에 다른 글씨로. 아이들은 우리가 데리고 나갔습니다. 3번 문.",
	"가게 셔터에 붙은 글\n\n폐점 정리. 전 품목 100퍼센트 할인.\n농담이 아닙니다. 다 가져가세요.",
	"경비원의 순찰 일지\n\n21:00 문을 다 잠갔다\n23:00 안에 있던 사람이 삼백 명이라는 걸 알았다\n01:00 잠근 게 잘한 일인지 모르겠다",
	"식당가 식판 밑의 쪽지\n\n여기서 열아흐레를 먹고 살았다.\n감자튀김은 사흘째에 끝났고 케첩은 마지막 날까지 있었다.",
	"주차권\n\n입차 09:12. 출차 칸은 비어 있다.\n\n뒷면에 적힌 글. C구역 14번, 파란 차. 열쇠는 앞바퀴 위.",
	"마네킹의 목에 걸린 종이\n\n밤에는 움직이지 마세요.\n우리도 당신을 마네킹으로 압니다.",
	"영화관 매표소의 메모\n\n마지막 회차는 매진이었다.\n아무도 나오지 않아서 문을 잠갔다.",
	"탈의실 벽의 글씨\n\n거울 속의 나를 보고 도끼를 들었다.\n거울이 깨졌다. 소리를 듣고 온다.",
]


static func title(one: Dictionary) -> String:
	return LOOK[one["name"]][0]


## 큰 도시의 바로 바깥. 정면이 보이는 쪽을 먼저 골라요
static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		if not PLAN.has(plan.towns[i]["name"]):
			continue
		var one := {}
		for want: Array in [[0, 10, 7.0], [0, 24, 5.0], [0, 40, 3.0]]:
			one = Grand.seat(plan, i, "mall", LONG, DEEP, ["lot", "hall", "hall", "lot"], {"gap": [want[0], want[1]], "hide": want[2]})
			if not one.is_empty():
				break
		if one.is_empty():
			push_warning("쇼핑몰 자리가 없어요: %s" % plan.towns[i]["name"])
			continue
		one["look"] = PLAN.keys().find(one["name"])
		Grand.settle(plan, one, "ml_")


# ---------------------------------------------------------------- 도면

## 지도의 글자. cv는 도면의 맨 앞 줄부터 세어요
static func at(name: String, cu: int, cv: int) -> String:
	var rows: Array = PLAN[name]
	if cu < 0 or cv < TOP or cu >= LONG * 4 or cv >= TOP + rows.size():
		return "."
	return (rows[cv - TOP] as String)[cu]


## 같은 글자끼리 이어진 가장 큰 네모들 (글자, 16칸 단위의 네모)
static func rects(name: String) -> Array:
	var out: Array = []
	var seen := {}
	for cv in range(TOP, DEEP * 4):
		for cu in LONG * 4:
			var c := at(name, cu, cv)
			if c == "." or seen.has(Vector2i(cu, cv)):
				continue
			var same := func(x: int, y: int) -> bool: return at(name, x, y) == c and not seen.has(Vector2i(x, y))
			var w := 1
			while c != "X" and same.call(cu + w, cv):
				w += 1
			var h := 1
			while c != "X" and range(w).all(func(k: int) -> bool: return same.call(cu + k, cv + h)):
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
	var deep := DEEP * 64
	var f: Array = out["floors"]
	f.append_array([[Rect2i(5, 6, wide - 10, deep - 11), Airport.LOT], [Rect2i(wide / 2 - 9, 0, 18, 6), Airport.ROAD]])
	_lots(name, out)
	# 덩이: 가게, 큰 매장, 식당가, 복도, 큰 홀의 차례로 높아져요
	var all := rects(name)
	for want: String in ["s", "ABCD", "F", "hv", "X"]:
		for e: Array in all:
			if want.contains(e[0]):
				_block(out, k, e[0], Rect2i(e[1].position * G, e[1].size * G))
	for e: Array in all:
		var r := Rect2i(e[1].position * G, e[1].size * G)
		f.append([r, Stations.PLAZA if e[0] == "o" else Stations.MARBLE])
		if e[0] == "o":                  # 안뜰의 잔디밭
			f.append([r.grow_individual(-8, -8, -8, -8), Airport.GRASS])
			f.append([Rect2i(r.get_center().x - 4, r.position.y, 8, r.size.y), Stations.PLAZA])
	_holes(name, out)
	_names(one, out, all, k)
	# 평지붕 위의 환기 설비
	for e: Array in all:
		var z: float = {"s": 150.0, "A": 330.0, "B": 190.0, "C": 320.0, "D": 210.0}.get(e[0], 0.0)
		if z == 0.0:
			continue
		var q: Rect2i = e[1]
		for i in clampi(q.get_area() / 3, 1, 3):
			var n := posmod(hash([name, q.position, i]), 997)
			var p := Vector2i(q.position * G) + Vector2i(10 + (n + i * q.size.x * G / 3) % maxi(1, q.size.x * G - 24), 8 + n / 7 % maxi(1, q.size.y * G - 20) if q.size.y > 1 else 6)
			out["blocks"].append({"r": Rect2i(p, Vector2i(5 if n % 2 else 3, 3)), "z": z + 26.0 + n % 3 * 8, "roof": "flat", "top": "flat", "tint": "b4b6b2", "skin": "ribs2", "tone": ["b8bcba", "7c8284"], "trim": "c8cac6", "over": true})
	return out


static func _block(out: Dictionary, k: Array, c: String, r: Rect2i) -> void:
	var b: Array = out["blocks"]
	var body := {"r": r, "skin": k[6], "tone": k[7], "trim": k[8], "inner": "e6e0d4", "z": 150.0, "roof": "flat", "rise": 0.0, "top": "flat", "tint": "a8a69c", "post": k[8]}
	match c:
		"s":
			b.append(body)
		"A", "B", "C", "D":
			var col: String = k[9]["ABCD".find(c)]
			var dark := "20262a" if Color(col).get_luminance() > 0.35 else "e8e0d0"
			b.append(body.merged({"z": {"A": 260.0, "B": 190.0, "C": 320.0, "D": 210.0}[c], "skin": {"A": "grid", "B": "edge", "C": "edge", "D": "ribs2"}[c], "tone": [col, dark], "tint": "9a9890"}, true))
			if c == "A":                   # 백화점 위의 한 층 더
				b.append(body.merged({"r": r.grow(-6), "z": 330.0, "skin": "glassband", "tone": [col, dark], "over": true, "tint": "8f8d86"}, true))
			if c == "C":                   # 영화관의 둥근 앞이마
				b.append(body.merged({"r": Rect2i(r.position + Vector2i(4, 0), Vector2i(r.size.x - 8, 6)), "z": 390.0, "skin": "edge", "tone": [Color(col).lightened(0.15).to_html(false), dark], "over": true}, true))
		"F":
			b.append(body.merged({"z": 210.0, "roof": "hip" if k[2] != "giwa" else "giwa", "rise": 110.0, "top": k[2], "tint": k[3], "skin": k[4]}, true))
		"h", "v":
			var axis := "_u" if c == "h" else "_v"
			var form: String = k[1]
			var n := 1
			if form == "saw":              # 톱니는 복도를 가로질러 줄줄이
				axis = "_v" if c == "h" else "_u"
				n = (r.size.x if c == "h" else r.size.y) / 8
			elif form == "wave" and c == "v":
				form = "arch"
			b.append(body.merged({"z": 225.0, "roof": form + axis, "rise": {"saw": 60.0, "wave": 80.0, "ogee": 150.0, "gable": 110.0, "fly": 60.0}.get(form, 105.0), "n": 40 if form == "wave" else n, "top": k[2], "tint": k[3], "skin": k[4]}, true))
		"X":
			var form: String = k[5]
			b.append(body.merged({"z": 270.0, "roof": {"saw": "saw_v", "ogee": "ogee_u", "sweep": "sweep_u"}.get(form, form), "n": 2, "rise": 170.0 if form != "saw" else 70.0, "top": k[2], "tint": Color(k[3]).lightened(0.12).to_html(false), "skin": k[4]}, true))


## 칸막이와 문: 가게마다 복도 쪽으로 넓은 입구, 복도끼리는 훤히 트이고, 바깥으로는 유리문
static func _holes(name: String, out: Dictionary) -> void:
	for cv in range(TOP, DEEP * 4):
		for cu in LONG * 4:
			var c := at(name, cu, cv)
			if c in [".", "o"]:
				continue
			var p := Vector2i(cu, cv) * G
			if c == "s":
				if at(name, cu + 1, cv) == "s":
					out["walls"].append(Rect2i(p.x + G, p.y, 1, G))
				if at(name, cu, cv + 1) == "s":
					out["walls"].append(Rect2i(p.x, p.y + G, G, 1))
			for d: Vector2i in WorldMap.DIRS:
				var to := at(name, cu + d.x, cv + d.y)
				var w := 0
				if HALL.contains(c):
					if HALL.contains(to):
						w = 12
					elif to in ["A", "B", "C", "D"]:
						w = 10
					elif to in ["s", "o"]:
						w = 8
					elif to == "." and (c in ["X", "F"] or (c == "v") == (d.y != 0)):
						w = 8
				if w == 0:
					continue
				var a := (G - w) / 2
				if d.x != 0:
					out["doors"].append(Rect2i(p.x + (G - 1 if d.x > 0 else -1), p.y + a, 2, w))
				else:
					out["doors"].append(Rect2i(p.x + a, p.y + (G - 1 if d.y > 0 else -1), w, 2))


## 주차장의 줄과 화단. 건물이 없는 줄만 골라 칠해요
static func _lots(name: String, out: Dictionary) -> void:
	for cv in DEEP * 4:
		for cu in LONG * 4:
			if not parks(name, cu, cv):
				continue
			for i in range(1 if cu % 4 == 0 else 0, 4):      # 화단 자리에는 줄이 없어요
				out["marks"].append([cu * G + i * 4.0, cv * G + 2.0, 0.16, 6.2, Airport.WHITE])
	for cu in range(1, LONG):
		for cv in DEEP * 4:
			if parks(name, cu * 4, cv) and parks(name, cu * 4 - 1, cv):
				out["floors"].append([Rect2i(cu * 64 - 2, cv * G + 2, 4, 7), Airport.GRASS])


## 이 네모가 차를 대는 줄인지
static func parks(name: String, cu: int, cv: int) -> bool:
	return at(name, cu, cv) == "." and at(name, cu, cv - 1) == "." and at(name, cu, cv + 1) == "." and cu > 0 and cu < LONG * 4 - 1 and cv > 0 and cv < DEEP * 4 - 1 and not (cv < 3 and cu in [9, 10])


## 간판: 정문 위의 몰 이름, 큰 매장마다의 이름, 길가의 높은 간판
static func _names(one: Dictionary, out: Dictionary, all: Array, k: Array) -> void:
	var art := "ml_%d" % one["look"]
	var name: String = one["name"]
	out["signs"].append({"what": "word", "at": Vector2(186, 7), "side": "n", "z": 424.0, "wide": 7.0, "art": art, "flat": true, "board": "2a2e34"})
	for e: Array in all:
		var r := Rect2i(e[1].position * G, e[1].size * G)
		var c: String = e[0]
		var mid := Vector2(r.get_center())
		if c == "v" and at(name, e[1].position.x, e[1].position.y - 1) == ".":
			out["signs"].append({"what": "word", "at": Vector2(mid.x, r.position.y), "side": "n", "z": 170.0, "wide": 11.0, "art": art, "flat": true, "board": k[9][0] if Color(k[9][0]).get_luminance() < 0.4 else "2a2e34"})
		if BIG.has(c):
			var dark: String = "2a2e34" if Color(k[9]["ABCD".find(c)]).get_luminance() > 0.3 else "14181c"
			var z: float = {"A": 190.0, "B": 130.0, "C": 250.0, "D": 145.0}[c]
			if at(name, e[1].position.x + e[1].size.x / 2, e[1].position.y - 1) == ".":
				out["signs"].append({"what": "word", "at": Vector2(mid.x, r.position.y), "side": "n", "z": z, "wide": 17.0, "art": "ml_" + BIG[c], "flat": true, "board": dark})
				out["doors"].append(Rect2i(int(mid.x) - 4, r.position.y, 8, 1))
			if at(name, e[1].end.x, e[1].position.y + e[1].size.y / 2) == ".":
				out["signs"].append({"what": "word", "at": Vector2(r.end.x, mid.y), "side": "e", "z": z, "wide": 17.0, "art": "ml_" + BIG[c], "flat": true, "board": dark})
				out["doors"].append(Rect2i(r.end.x - 1, int(mid.y) - 4, 1, 8))


# ---------------------------------------------------------------- 짓기

static func _stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][1], Themes.SIZE[id][0]))


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var o := Airport.local(one, Vector2i(s.ox + 32, s.oy + 32)) / 64 * 4
	var name: String = one["name"]
	for y in 4:
		for x in 4:
			var cu := o.x + x
			var cv := o.y + y
			var c := at(name, cu, cv)
			var p := Vector2i(cu, cv) * G
			match c:
				"s": _shop(s, rng, one, p, SHOPS[posmod(hash([name, cu, cv]), SHOPS.size())])
				"h", "v", "X": _walk(s, rng, one, p, c, posmod(hash([cu, cv, name]), 12))
				"F": _food(s, rng, one, p, at(name, cu, cv + 1) != "F")
				"A", "B", "C", "D": _big(s, rng, one, p, c, at(name, cu, cv + 1) != c)
				"o": _yard(s, rng, one, p)
				_: _park(s, rng, one, p, parks(name, cu, cv), cu, cv)


static func _litter(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, n: int, foes: int) -> void:
	for i in n:
		Airport._drop(s, one, ["luggage", "trash", "trash", "blood", "stroller", "trolley"][rng.randi_range(0, 5)], p.x + rng.randi_range(2, 13), p.y + rng.randi_range(2, 13), {"n": rng.randi_range(0, 3)})
	for i in foes:
		Airport._foe(s, one, p.x + rng.randi_range(2, 13), p.y + rng.randi_range(2, 13), "walker~" if rng.randf() < 0.45 else "walker")


static func _loot(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, from: Array, chance := 0.5) -> void:
	if rng.randf() < chance:
		Airport._pile(s, one, p.x + rng.randi_range(6, 9), p.y + rng.randi_range(2, 13), from[rng.randi_range(0, from.size() - 1)], false)


static func _shop(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, kind: String) -> void:
	match kind:
		"wear", "shoes":
			for v: int in [3, 6, 9, 12]:
				for u: int in [1, 11]:
					if rng.randf() < 0.85:
						Stations._set_at(s, one, "clothrack" if kind == "wear" or v % 6 == 0 else "showcase", p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"a:jacket": 1}, {"bandage": 2}, {"a:jacket": 1, "soap": 1}], 0.4)
		"books", "toys", "drug", "sport", "home":
			for v: int in [2, 6, 10]:
				for u: int in [1, 9]:
					if rng.randf() < 0.9:
						Stations._set_at(s, one, "mallshelf", p.x + u, p.y + v)
			_loot(s, rng, one, p, {"books": [{"candle": 2}, {"paper": 2}], "toys": [{"battery": 3}, {"battery": 1, "part": 1}], "drug": [{"bandage": 3}, {"disinfect": 1, "bandage": 2}], "sport": [{"w:bat": 1}, {"water": 3}], "home": [{"candle": 2, "soap": 1}, {"lighter": 1}]}[kind], 0.6)
		"phone", "gems":
			for v: int in [3, 7, 11]:
				for u: int in [1, 11]:
					Stations._set_at(s, one, "showcase", p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"battery": 3}, {"radio": 1}, {"battery": 2, "part": 1}], 0.5)
		"cafe":
			Stations._set_at(s, one, "foodcounter", p.x + 3, p.y + (2 if rng.randf() < 0.5 else 11))
			for e: Vector2i in [Vector2i(1, 6), Vector2i(11, 6)]:
				Stations._set_at(s, one, "foodtable", p.x + e.x, p.y + e.y)
			_loot(s, rng, one, p, [{"food": 2, "water": 1}, {"juice": 2}, {"food": 1}], 0.7)
	if kind in ["wear", "shoes"]:
		Stations._set_at(s, one, "dummies", p.x + 6, p.y + 7)
	_litter(s, rng, one, p, 1, 1 if rng.randf() < 0.6 else 0)
	if rng.randf() < 0.06:
		Airport._note(s, one, p.x + 7, p.y + 5, NOTES, p.x + p.y)


static func _walk(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, c: String, n: int) -> void:
	var side := c == "v"                 # 세로 복도에서는 돌려 놓아요
	var put := func(id: String) -> void:
		var z: Array = Themes.SIZE[id]
		var size := Vector2i(z[1], z[0]) if side else Vector2i(z[0], z[1])
		Airport._put_as(s, one, id, p.x + (G - size.x) / 2, p.y + (G - size.y) / 2, size)
	if c == "X":
		Stations._set_at(s, one, "fountain" if n % 2 else "planterseat", p.x + 5, p.y + 5)
		for e: Vector2i in [Vector2i(2, 2), Vector2i(12, 13)]:
			Stations._set_at(s, one, "mallmap", p.x + e.x, p.y + e.y)
	else:
		put.call(["planterseat", "mallkiosk", "escalator", "planterseat", "mallkiosk", "gateseat", "escalator", "mallkiosk", "planterseat", "popcorn", "gateseat", "mallkiosk"][n])
	_loot(s, rng, one, p, Airport.BAGS, 0.14)
	_litter(s, rng, one, p, 3, 2 + rng.randi_range(0, 2))
	if n == 4 or c == "X" and n == 2:
		Airport._note(s, one, p.x + 3, p.y + 12, NOTES, p.x * 3 + p.y)


static func _food(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, last: bool) -> void:
	if last:
		Stations._set_at(s, one, "foodcounter", p.x + 3, p.y + 11)
		_loot(s, rng, one, p, [{"food": 3, "water": 2}, {"can": 2, "juice": 1}, {"ramen": 2}], 0.8)
	for e: Vector2i in ([Vector2i(2, 2), Vector2i(10, 2)] if last else [Vector2i(2, 2), Vector2i(10, 2), Vector2i(2, 9), Vector2i(10, 9)]):
		if rng.randf() < 0.9:
			Stations._set_at(s, one, "foodtable", p.x + e.x, p.y + e.y)
	_litter(s, rng, one, p, 3, 3)


static func _big(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, c: String, last: bool) -> void:
	match c:
		"A":
			if last:
				Stations._set_at(s, one, "escalator", p.x + 2, p.y + 6)
			for v: int in ([2, 12] if last else [2, 6, 11]):
				for u: int in [2, 10]:
					Stations._set_at(s, one, ["clothrack", "showcase", "dummies"][rng.randi_range(0, 2)], p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"a:jacket": 1}, {"soap": 2}, {"soju": 2}], 0.4)
		"B":
			for v: int in [2, 6, 10]:
				for u: int in [1, 8]:
					Stations._set_at(s, one, "mallshelf", p.x + u, p.y + v)
			_loot(s, rng, one, p, [{"can": 4}, {"water": 5}, {"ramen": 4, "can": 1}, {"food": 3}, {"candle": 2, "battery": 2}], 0.75)
		"C":
			if last:
				Stations._set_at(s, one, "wallscreen", p.x + 2, p.y + 13)
			for v: int in ([3, 7] if last else [2, 6, 10]):
				Stations._set_at(s, one, "seatrow", p.x + 3, p.y + v)
			_loot(s, rng, one, p, [{"juice": 2}, {"food": 2}], 0.25)
		"D":
			for v: int in [2, 9]:
				Stations._set_at(s, one, "bedset", p.x + 2, p.y + v)
				Stations._set_at(s, one, "mallshelf", p.x + 8, p.y + v + 1)
			_loot(s, rng, one, p, [{"w:hammer": 1, "nails": 12}, {"w:crowbar": 1}, {"plank": 4}, {"battery": 2, "part": 2}], 0.55)
	_litter(s, rng, one, p, 1, 1 + rng.randi_range(0, 1))


## 하늘이 트인 안뜰
static func _yard(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i) -> void:
	Airport._trees(s, rng, one, Rect2i(p.x + 1, p.y + 1, 14, 14), 0.05)
	_litter(s, rng, one, p, 1, 1)


static func _park(s: Sector, rng: RandomNumberGenerator, one: Dictionary, p: Vector2i, row: bool, cu: int, cv: int) -> void:
	if row:
		for i in 4:
			if (cu * 4 + i) % 16 in [0, 15]:
				continue                       # 화단
			if rng.randf() < (0.5 if cv < TOP else 0.3):
				Airport._car(s, rng, one, "any", p.x + 2 + i * 4, p.y + 5, Vector2(0, 1), 0.5)
		if cu % 4 == 2 and rng.randf() < 0.35:
			Stations._set_at(s, one, "cartcorral", p.x + 5, p.y + 12)
		if cu % 4 == 0:
			Airport._drop(s, one, "lightpost", p.x + 2, p.y + 10)
	if cv == 0 and cu == 11:                 # 길가의 높은 간판
		Stations._set_at(s, one, "pylonsign", p.x + 6, p.y + 7)
	if cv == 0 and cu in [4, 5, 6]:          # 버스 타는 곳
		Airport._put_as(s, one, "gateseat", p.x + 5, p.y + 12, Vector2i(6, 2))
	if cu == 0 or cu == LONG * 4 - 1 or cv == DEEP * 4 - 1:
		Airport._trees(s, rng, one, Rect2i(p.x + (0 if cu == 0 else 11), p.y, 5, 16) if cv < DEEP * 4 - 1 else Rect2i(p.x, p.y + 11, 16, 5), 0.12)
	elif cv > TOP + 2 and not row and rng.randf() < 0.1:      # 뒷마당의 짐차
		Airport._car(s, rng, one, "truck", p.x + 8, p.y + 8, Vector2(1, 0), 0.5)
	if rng.randf() < 0.35:
		Airport._foe(s, one, p.x + rng.randi_range(2, 13), p.y + rng.randi_range(2, 13), "walker")
	if rng.randf() < 0.2:
		Airport._drop(s, one, ["trash", "trolley", "blood", "luggage"][rng.randi_range(0, 3)], p.x + rng.randi_range(2, 13), p.y + rng.randi_range(9, 14), {"n": rng.randi_range(0, 3)})
