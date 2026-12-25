class_name Burrows
extends RefCounted
## 지하철 굴의 벽을 뚫고 사람들이 살던 자리. 세상을 통틀어 다섯 곳뿐이고, 크기도 방도 물건도 사연도 다 달라요.
## 평면은 글자 지도예요. 맨 아랫줄(남쪽이면 맨 윗줄)이 선로와 맞닿아요. 글자의 뜻은 KEY에 있어요.

## 글자 → [가구("f") 또는 남긴 것("t"), 이름]. 가구는 바위에 등을 대요
const KEY := {
	"b": ["f", "bed"], "h": ["f", "hotelbed"], "u": ["f", "crib"], "w": ["f", "wardrobe"], "r": ["f", "fridge"], "k": ["f", "counter"], "s": ["f", "stove"], "t": ["f", "table"], "o": ["f", "sofa"],
	"v": ["f", "tv"], "l": ["f", "bookshelf"], "e": ["f", "desk"], "q": ["f", "toilet"], "n": ["f", "sink"], "z": ["f", "bathtub"], "c": ["f", "crates"], "a": ["f", "cabinet"], "y": ["f", "toolbench"],
	"R": ["f", "rack"], "M": ["f", "machine"], "p": ["f", "plant"], "m": ["f", "medbed"], "C": ["f", "medcart"], "A": ["f", "firstaid"], "B": ["f", "curtainbed"], "j": ["f", "schooldesk"], "J": ["f", "blackboard"],
	"L": ["f", "locker"], "S": ["f", "sacks"], "N": ["f", "bench"], "K": ["f", "drums"], "E": ["f", "reception"], "V": ["f", "display"],
	"1": ["t", "cot"], "2": ["t", "mattress"], "3": ["t", "drum"], "4": ["t", "barrel"], "5": ["t", "bucket"], "6": ["t", "patch"], "7": ["t", "laundry"], "8": ["t", "lightpost"], "9": ["t", "shrine"],
	"0": ["t", "bodybag"], "%": ["t", "trash"], "&": ["t", "luggage"], "=": ["t", "cross"], "T": ["t", "tires"], "P": ["t", "pot"], "H": ["t", "heap_boards"],
}
## 그 밖의 글자: "." 바닥, " " 바위, "D" 문, "O" 부서진 문, "~" 무너진 돌, "@" 피, "!" 쪽지, "*" 물건 꾸러미, "$" 돈 꾸러미, "^" 좀비

const LIST := {
	# 한 사람이 숟가락과 곡괭이로 판 굴. 누우면 꽉 차요
	"mole": {"name": "혼자 판 굴", "at": Vector2i(29, 23), "floor": Subway.DIRT, "loot": ["books", "snack"], "map": [
		"  2.l ",
		" !^.5 ",
		" *..  ",
		"  ..  ",
		"  .   ",
	], "notes": ["숟가락에 감아 둔 종이\n\n첫날 한 뼘.\n열흘째 무릎까지 들어간다.\n오십 일째 누울 수 있다.\n\n이제 이 굴은 내 것이다.\n혼자 누우면 딱 맞는다. 둘이면 안 맞는다.\n\n그래서 문을 두드리는 소리에 대답하지 않았다.\n그 사람은 사흘을 두드렸다."]},
	# 네 식구의 집. 벽지를 바르고 문을 달았어요
	"home": {"name": "네 식구의 집", "at": Vector2i(20, 12), "floor": Subway.HOME, "loot": ["food", "clothes", "kitchen"], "map": [
		"wh.wl b..ubw nz",
		"..... J....p ..",
		"e...p ..^^.. .q",
		"...*. .j.j.. ..",
		" D      D    D ",
		"...............",
		"p.............7",
		"    D      .   ",
		"v.......  ....r",
		"........ .....k",
		".^.oo..! ..t..s",
		"l....... ..t..k",
		"p....p.l .^.a.c",
		"  D            ",
		"  .            ",
		"  .            ",
	], "notes": ["현관에 붙은 종이\n\n우리 집 규칙\n\n하나. 신발은 벗고 들어온다.\n둘. 여덟 시에 불을 끈다. 밖이 밤이 아니어도 끈다.\n셋. 생일은 꼭 챙긴다.\n넷. 아빠가 문을 세 번 두드리면 연다. 두 번이면 안 연다.\n\n맨 밑에 아이 글씨가 있다.\n두 번 두드렸는데 내가 열었어."]},
	# 의사 하나와 간호사 둘이 버티던 진료소
	"clinic": {"name": "땅속 진료소", "at": Vector2i(15, 10), "floor": Subway.WARD, "loot": ["medicine", "firstaid"], "map": [
		"B.B.B.B.B.B.B AAaC.A ",
		"............. ...... ",
		"............. ..m...C",
		".^...........D..8..^.",
		"............. ......n",
		"B.B.B.B.B.B.B .@..C.A",
		"............. ...... ",
		"      .          D   ",
		"......................",
		"NN.......!......C.....",
		"....E.E.........      ",
		"NN...........p.. 0.0.0",
		"................ ......",
		"NN.....*........D.^.0..",
		"................ 0.0.^.",
		"      D          ......",
		"      ..               ",
		"      ..               ",
	], "notes": ["차트 뒤에 쓴 글\n\n오늘 온 사람 열아홉. 나간 사람 넷.\n마취제는 화요일에 끝났다. 그 뒤로는 노래를 불러 준다.\n\n안쪽 방 문은 열지 말 것.\n우리가 못 살린 사람들이 아직 안에서 걸어 다닌다.\n\n김 선생이 말했다. 그래도 환자라고."]},
	# 햇빛 없이 먹을 것을 기르던 넓은 굴 (선로 남쪽)
	"farm": {"name": "땅속 농장", "at": Vector2i(10, 36), "floor": Subway.DIRT, "south": true, "loot": ["food", "tools", "food"], "map": [
		"                    ..                   ",
		"                    ..                   ",
		"  6666.6666.6666....H..666666666.6666.   ",
		" .8......8......8..........8......8...55 ",
		" .6666.6666.6666......6666.6666.6666..55 ",
		"................^..!.................... ",
		" .6666.6666.6666......6666.6666.6666...K ",
		" .8......8......8..........8......8....K ",
		"  6666.6666.6666..*...6666.6666.6666.^.  ",
		"        ........................         ",
		"SSS.S.   D                    D  1.1.1.2 ",
		"......   .                    .  ....... ",
		"....*..............  ..............^.... ",
		"RR.y.c.......M.M.K.  k.s.P.t.t.k..7..... ",
	], "notes": ["씨앗 봉투에 쓴 글\n\n버섯은 잘된다. 감자는 창백하지만 먹을 만하다.\n상추는 전등을 해로 안다.\n\n발전기가 하루 여섯 시간 돈다. 그게 우리 낮이다.\n열한 명이 먹고 두 자루가 남았다.\n\n마지막 줄은 급하게 썼다.\n기름이 떨어졌다. 오늘은 해가 안 뜬다."]},
	# 땅 밑으로 은행 금고를 노린 사람들. 금고 문이 잠긴 채로 세상이 끝났어요
	"vault": {"name": "금고로 가는 굴", "at": Vector2i(8, 2), "floor": Subway.DIRT, "loot": ["cash", "tools"], "map": [
		"LLLLLLLLLLLLLL                      ",
		"$..$.....$...L                      ",
		"......VV......                      ",
		".$..^.....$..L       ~.             ",
		"......VV......       ...~           ",
		"$...$...^..$.L      ~.......        ",
		"L.............  ~   ....  ....      ",
		"LLLLL.LLLLLLLL ......       ...     ",
		"    ~.~     ......~~          ..    ",
		"     .....  ...                ..   ",
		"         .....~                 ..  ",
		"                                 .. ",
		"                                 .. ",
		"                           ..   ..  ",
		"                         ....... .  ",
		"                        ..       .  ",
		"                       ..   y.R...  ",
		"                      ...  3.....c  ",
		"                     .... .....!..  ",
		"                     ...........*.  ",
		"                        1.1.T..^..  ",
		"                               ..   ",
		"                               ..   ",
		"                               ..   ",
		"                               ..   ",
		"                               ..   ",
	], "notes": ["벽에 분필로 그린 도면 옆의 글\n\n선로에서 금고 바닥까지 서른두 걸음.\n하루에 한 걸음 반.\n\n스무하루째. 위에서 사이렌이 운다. 우리 때문은 아니다.\n스무사흘째. 사이렌이 그쳤다. 아무것도 안 들린다.\n스무나흘째. 뚫었다.\n\n돈이 이렇게 많은데 살 게 없다."]},
}


## 다섯 곳의 자리 (지도를 만들 때 한 번): 시작한 곳에서 가까운 데부터 먼 데까지 고르게, 곧은 굴에만
static func settle(plan: Region) -> void:
	var list: Array = plan.rails.keys().filter(func(k: Vector2i) -> bool:
		return int(plan.rails[k]) == (Subway.E | Subway.W) and not plan.stops.has(k) and not plan.shafts.has(k) and not plan.trains.has(k) and Subway._dry(plan, k))
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - plan.start_key).length_squared()
		var db := (b - plan.start_key).length_squared()
		return da < db or da == db and a < b)
	var ids: Array = LIST.keys()
	for i in ids.size():
		for apart: float in [16.0, 8.0, 2.0]:
			for j in range(int(list.size() * [0.03, 0.2, 0.4, 0.62, 0.85][i]), list.size()):
				var key: Vector2i = list[j]
				if not plan.burrows.values().has(ids[i]) and not plan.burrows.keys().any(func(k: Vector2i) -> bool: return Vector2(k - key).length() < apart):
					plan.burrows[key] = ids[i]
			if plan.burrows.values().has(ids[i]):
				break


static func build(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var one: Dictionary = LIST[id]
	var map: Array = one["map"]
	var o: Vector2i = one["at"]
	if not one.get("south", false):
		o.y = 28 - map.size()            # 맨 아랫줄이 선로에 닿게
	var spots: Array[Array] = []
	for y in map.size():
		var row: String = map[y]
		for x in row.length():
			if row[x] == " ":
				continue
			var c := o + Vector2i(x, y)
			var code: int = one["floor"]
			if id == "vault" and y < 8 and x < 14:
				code = Subway.VAULT
			s.tiles[c.y * 64 + c.x] = "f"
			s.paving[c.y * 64 + c.x] = code
			if row[x] != ".":
				spots.append([c, row[x]])
	var notes: Array = one["notes"].duplicate()
	var loot: Array = one["loot"]
	# 가구의 등은 바위에 닿은 쪽이라서 바닥을 다 깐 뒤에 놓아요
	for spot: Array in spots:
		var c: Vector2i = spot[0]
		var what: String = spot[1]
		var at := Vector2i(s.ox, s.oy) + c
		match what:
			"D", "O":
				s.tiles[c.y * 64 + c.x] = "d" if what == "D" else "o"
			"~":
				s.tiles[c.y * 64 + c.x] = "R"
				s.paving[c.y * 64 + c.x] = Subway.RUBBLE
			"@": Subway._dead(s, rng, c.x, c.y)
			"!": Subway._put(s, c.x, c.y, "note", 0, {"text": notes.pop_front()})
			"*":
				Traces.pile(s, at, _bundle(s, rng, loot + loot))
			"$": Traces.pile(s, at, Buildings.roll(rng, "cash", 1.0))
			"^": s.foes.append([at.x, at.y, "walker"])
			_:
				var k: Array = KEY[what]
				if k[0] == "t":
					Subway._put(s, c.x, c.y, k[1], _back(s, c) if k[1] in ["cot", "mattress", "laundry"] else 0)
				else:
					Subway._furn(s, rng, c.x, c.y, k[1], _back(s, c))


static func _bundle(s: Sector, rng: RandomNumberGenerator, kinds: Array) -> Dictionary:
	var got := {}
	for kind: String in kinds:
		got.merge(Buildings.roll(rng, kind, s.tier))
	return got


## 바위에 닿은 쪽 (0 북, 1 동, 2 남, 3 서). 아무 데도 안 닿으면 북쪽
static func _back(s: Sector, c: Vector2i) -> int:
	for k: Array in [[0, Vector2i.UP], [3, Vector2i.LEFT], [1, Vector2i.RIGHT], [2, Vector2i.DOWN]]:
		var n: Vector2i = c + k[1]
		if n.x < 0 or n.y < 0 or n.x > 63 or n.y > 63 or s.tiles[n.y * 64 + n.x] == " ":
			return k[0]
	return 0
