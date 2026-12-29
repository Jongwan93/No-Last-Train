class_name Shells
extends RefCounted
## 짓다가 멈춘 공사판. 주로 작은 마을에 하나씩, 큰 도시와 중간 도시에는 몇 곳만. 구역 하나씩이고 덩이로 짓는 틀은 grand.gd.
##   flats  콘크리트 뼈대만 올라간 아파트와 타워크레인      homes  나무 뼈대만 선 주택 단지
##   hall   지붕이 반만 덮인 철골 창고                      pit    물이 고인 기초 구덩이와 철근
##   resort 벽을 채우다 만 휴양 콘도. 풀과 나무가 자라 들어왔어요
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const MUD := 20                        # 바닥의 갈래 (그리기는 grand.gd의 ground)
const TYPES: Array[String] = ["homes", "flats", "resort", "hall", "pit"]
const WORDS := {"flats": "아파트 공사장", "homes": "주택 단지 공사장", "hall": "창고 공사장", "pit": "터파기 현장", "resort": "버려진 콘도 공사장"}
const SIGNS := {
	"cs_safe": "안전제일", "cs_stop": "공사 중단 · 유치권 행사 중", "cs_flats": "하늘숲 아파트 2027년 입주", "cs_homes": "햇살마을 전원주택 분양", "cs_hall": "공사 관계자 외 출입 금지", "cs_resort": "구름정원 콘도 회원 모집", "cs_pit": "추락 주의",
}
const NOTES: Array[String] = [
	"현장 소장의 작업 일보\n\n출근 41명. 철근 배근, 7층 거푸집.\n출근 12명. 청소.\n출근 1명. 나. 할 일 없음.",
	"컨테이너 벽의 달력\n\n준공일에 빨간 동그라미가 쳐 있다.\n동그라미는 세 번 옮겨졌고, 마지막에는 달력 바깥 벽에 그려져 있다.",
	"유치권 현수막 뒤의 글씨\n\n밀린 품삯 여덟 달치.\n돈은 됐고 문이나 달아 주시오. 여기서 살게.",
	"안전모 안쪽에 적힌 글\n\n꼭대기 층은 계단이 없어서 놈들이 못 올라온다.\n나도 못 내려간다.",
	"분양 전단\n\n방 셋, 볕 잘 드는 남향, 조용한 이웃.\n\n조용한 이웃에 밑줄이 두 번 그어져 있다.",
	"타워크레인 기사의 무전 기록\n\n위에서 보니 큰길이 다 막혔다.\n마을 쪽에서 사람들이 뛴다.\n나는 내려가지 않겠다. 도시락은 두 개 있다.",
]


static func title(one: Dictionary) -> String:
	return "%s %s" % [one["name"], WORDS[TYPES[one["look"]]]]


## 마을마다 하나, 도시는 세 곳에 한 곳꼴
static func claim(plan: Region) -> void:
	var n := 0
	for i in plan.towns.size():
		var name: String = plan.towns[i]["name"]
		var village := Villages.LIST.has(name)
		if not village and i % 3 != 1:
			continue
		var none: Array[Vector2i] = []
		var one := Civic.find(plan, i, "shell", 0.85, none, 23, Region.RES)
		if one.is_empty():
			continue                           # 자리가 없는 작은 마을
		one["look"] = n % TYPES.size()
		n += 1
		Grand.settle(plan, one, "cs_")


# ---------------------------------------------------------------- 도면

static func book(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(7, 0, 57, 57), MUD]], "marks": []}
	var kind := TYPES[one["look"]]
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var h: int = absi(hash(one["name"]))
	var body := {"roof": "flat", "rise": 0.0, "top": "rebar", "tint": "a5a196", "trim": "b8b4a8", "skin": "frame", "tone": [["aaa598", "b0a698", "9ea29e"][h % 3], ["8f9290", "a8604a", "b4ab98"][h / 3 % 3]], "inner": "aaa69a", "post": "a5a196"}
	var frame := func(r: Rect2i, z: float, more := {}) -> void:
		b.append(body.merged({"r": r, "z": z}, true).merged(more, true))
		if more.has("over"):
			return
		f.append([r, Stations.PLATFORM])
		for v in range(r.position.y + 5, r.end.y - 2, 5):           # 안쪽의 기둥들
			for u in range(r.position.x + 5, r.end.x - 2, 6):
				out["posts"].append(Rect2i(u, v, 1, 1))
		for u in range(r.position.x + 2, r.end.x - 4, 8):            # 뻥 뚫린 아래층
			out["doors"].append_array([Rect2i(u, r.position.y, 3, 1), Rect2i(u + 1, r.end.y - 1, 3, 1)])
		for v in range(r.position.y + 2, r.end.y - 4, 8):
			out["doors"].append_array([Rect2i(r.position.x, v, 1, 3), Rect2i(r.end.x - 1, v, 1, 3)])
	match kind:
		"flats":
			frame.call(Rect2i(11, 30, 24, 20), 704.0)
			frame.call(Rect2i(11, 38, 24, 12), 792.0, {"over": true})
			frame.call(Rect2i(11, 38, 10, 12), 880.0, {"over": true})
			frame.call(Rect2i(44, 32, 16, 18), 264.0)
			b.append({"r": Rect2i(38, 28, 3, 3), "z": 1030.0, "roof": "flat", "top": "tin", "tint": "d8a020", "trim": "e8b030", "skin": "girder", "tone": ["e8b030", "4a4a44"], "solid": true})
			out["signs"].append({"what": "jib", "at": Vector2(39.5, 29.5), "z": 1030.0, "wide": 62.0})
		"homes":
			for i in 6:
				var r := Rect2i(11 + i % 3 * 17, 12 + i / 3 * 22, 13, 11)
				f.append([r.grow(1), Stations.PLATFORM])
				if i == (h % 6):                   # 기초만 부어 놓은 집
					continue
				b.append(body.merged({"r": r, "z": 128.0 if i % 2 else 216.0, "roof": "gable_u", "rise": 76.0, "top": "rafters" if (i + h) % 4 else "tin", "tint": "6a4c30" if (i + h) % 4 else "8a9094", "skin": "studs", "tone": ["d8b078", "c8a468"], "trim": "e0bc84", "inner": "d8c09a"}, true))
				out["doors"].append_array([Rect2i(r.position.x + 5, r.position.y, 2, 1), Rect2i(r.position.x + 7, r.end.y - 1, 2, 1), Rect2i(r.end.x - 1, r.position.y + 4, 1, 2)])
			f.append([Rect2i(8, 25, 54, 7), Airport.LOT])
		"hall":
			f.append([Rect2i(11, 22, 48, 30), Stations.PLATFORM])
			var steel := {"lift": 22.0, "z": 250.0, "roof": "gable_u", "rise": 90.0, "step": Vector2i(6, 1), "post": "a8482a", "trim": "a8482a", "skin": "edge", "tone": ["a8482a", "7a3420"]}
			b.append(body.merged(steel.merged({"r": Rect2i(11, 22, 22, 30), "roof": "gable_v", "top": "tin", "tint": "9aa4a8"}), true))
			b.append(body.merged(steel.merged({"r": Rect2i(33, 22, 26, 30), "roof": "gable_v", "top": "rafters", "tint": "5a3426"}), true))
		"pit":
			f.append_array([[Rect2i(13, 14, 46, 38), Stations.PLATFORM], [Rect2i(16, 17, 40, 32), MUD], [Rect2i(21, 21, 20, 12), Harbor.WATER], [Rect2i(18, 24, 12, 13), Harbor.WATER], [Rect2i(44, 38, 10, 8), Harbor.WATER]])
			for e: Array in [[13, 14, 46, 2], [13, 16, 2, 36], [57, 16, 2, 20], [15, 50, 26, 2]]:       # 흙막이 벽
				b.append(body.merged({"r": Rect2i(e[0], e[1], e[2], e[3]), "z": 46.0 if e[1] == 14 else 62.0, "solid": true, "skin": "edge", "tone": ["a5a196", "7a766c"]}, true))
			out["doors"].append(Rect2i(30, 14, 8, 2))
			b[0]["r"] = Rect2i(13, 14, 16, 2)
			b.append(body.merged({"r": Rect2i(38, 14, 21, 2), "z": 46.0, "solid": true, "skin": "edge", "tone": ["a5a196", "7a766c"]}, true))
			for i in 8:                              # 올라오다 만 기둥
				b.append(body.merged({"r": Rect2i(32 + i % 4 * 6, 35 if i < 4 else 46, 2, 2), "z": 70.0 + (i * 37 + h) % 50, "solid": true, "skin": "edge", "tone": ["b0aca0", "8a867a"]}, true))
		"resort":
			frame.call(Rect2i(10, 32, 50, 13), 440.0, {"skin": "frameold"})
			frame.call(Rect2i(10, 45, 14, 11), 352.0, {"skin": "frameold"})
			frame.call(Rect2i(28, 32, 14, 13), 528.0, {"over": true, "skin": "frameold"})
			out["doors"].append(Rect2i(14, 44, 5, 2))
			f.append_array([[Rect2i(12, 8, 22, 12), Stations.PLATFORM], [Rect2i(14, 10, 18, 8), Harbor.WATER]])      # 채우다 만 수영장
	# 문: 노란 철골에 건 현수막
	b.append({"r": Rect2i(28, 2, 12, 2), "z": 176.0, "lift": 40.0, "roof": "flat", "rise": 0.0, "top": "tin", "tint": "c89018", "trim": "e8b030", "step": Vector2i(6, 0), "post": "d8a020", "skin": "edge", "tone": ["e8b030", "3a3a34"]})
	out["signs"].append({"what": "word", "at": Vector2(34, 2), "side": "n", "z": 142.0, "wide": 6.0, "art": "cs_safe", "flat": true, "board": "1f7a46"})
	var spot: Array = {"flats": [23.0, 30.0, 330.0], "resort": [35.0, 32.0, 330.0]}.get(kind, [])
	if not spot.is_empty():
		out["signs"].append({"what": "word", "at": Vector2(spot[0], spot[1]), "side": "n", "z": spot[2], "wide": 15.0, "art": "cs_" + kind, "flat": true, "board": "2a5a8a" if kind == "flats" else "8a5a7a"})
		out["signs"].append({"what": "word", "at": Vector2(spot[0], spot[1]), "side": "n", "z": spot[2] - 86.0, "wide": 13.0, "art": "cs_stop", "flat": true, "board": "a82a20"})
	f.append_array([[Rect2i(0, 0, 7, 64), Grand.KEEP], [Rect2i(0, 57, 64, 7), Grand.KEEP]])
	return out


# ---------------------------------------------------------------- 짓기

static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var kind := TYPES[one["look"]]
	# 가림막: 앞과 오른쪽은 판, 뒤와 왼쪽은 철망. 한두 장은 넘어가 드나들 수 있어요
	for u: int in [8, 14, 20, 42, 48, 54]:
		if u != 48 or kind == "pit":
			_set_at(s, one, "hoarding", u, 1)
	for v in range(4, 52, 6):
		if v != 22:
			Airport._put_as(s, one, "hoarding", 62, v, Vector2i(1, 6))
	for r: Rect2i in [Rect2i(8, 3, 1, 26), Rect2i(8, 33, 1, 23), Rect2i(9, 56, 24, 1), Rect2i(37, 56, 25, 1)]:
		Airport._strip(s, one, r, "F")
	# 현장마다 있는 것들
	_set_at(s, one, "conex", 43, 5)
	_set_at(s, one, "toiletbox", 52, 5)
	_set_at(s, one, "excavator", 12, 4 if kind != "homes" else 3)
	_set_at(s, one, "cementmixer", 22, 5)
	if kind != "resort":
		_set_at(s, one, "sandmound", 53, 4 if kind == "homes" else 9)
	match kind:
		"flats":
			for e: Array in [["rebarpile", 12, 14], ["rebarpile", 12, 17], ["brickpallet", 22, 13], ["brickpallet", 26, 13], ["brickpallet", 22, 16], ["pipestack", 48, 18], ["scafftower", 13, 26], ["scafftower", 25, 26], ["timberpile", 30, 20], ["cementmixer", 40, 22], ["rebarpile", 47, 26]]:
				_set_at(s, one, e[0], e[1], e[2])
			Airport._car(s, rng, one, "truck", 38, 15, Vector2(0, 1), 0.5)
		"homes":
			Airport._put_as(s, one, "scafftower", 24, 36, Vector2i(3, 5))
			for e: Array in [["timberpile", 26, 24], ["timberpile", 52, 25], ["brickpallet", 25, 46], ["timberpile", 9, 24], ["pipestack", 27, 50]]:
				_set_at(s, one, e[0], e[1], e[2])
			Airport._car(s, rng, one, "truck", 40, 28, Vector2(1, 0), 0.5)
			Airport._car(s, rng, one, "any", 18, 28, Vector2(1, 0), 0.5)
		"hall":
			for e: Array in [["pipestack", 14, 26], ["pipestack", 14, 32], ["scafftower", 36, 28], ["scafftower", 46, 42], ["rebarpile", 38, 36], ["timberpile", 22, 44], ["brickpallet", 48, 28], ["excavator", 24, 14]]:
				_set_at(s, one, e[0], e[1], e[2])
			Airport._car(s, rng, one, "truck", 45, 16, Vector2(1, 0), 0.5)
		"pit":
			for e: Array in [["excavator", 46, 26], ["rebarpile", 44, 21], ["rebarpile", 20, 41], ["rebarpile", 20, 44], ["pipestack", 23, 7], ["timberpile", 46, 33], ["cementmixer", 42, 18]]:
				_set_at(s, one, e[0], e[1], e[2])
			Airport._car(s, rng, one, "truck", 40, 10, Vector2(1, 0), 0.5)
		"resort":
			for e: Array in [["brickpallet", 40, 14], ["brickpallet", 44, 14], ["scafftower", 44, 28], ["timberpile", 36, 24], ["rebarpile", 50, 22], ["cementmixer", 30, 46]]:
				_set_at(s, one, e[0], e[1], e[2])
			Airport._trees(s, rng, one, Rect2i(9, 21, 52, 9), 0.06)      # 자라 들어온 나무
			Airport._trees(s, rng, one, Rect2i(26, 47, 35, 9), 0.1)
			Airport._trees(s, rng, one, Rect2i(36, 8, 25, 12), 0.05)
	var tools: Array = [{"plank": 5, "nails": 15}, {"w:hammer": 1, "nails": 10}, {"w:crowbar": 1}, {"plank": 4}, {"part": 2, "battery": 1}, {"water": 2, "can": 1}, {"bandage": 2}]
	for i in 6:
		Airport._pile(s, one, rng.randi_range(12, 58), rng.randi_range(12, 50), tools[(i + int(one["look"])) % tools.size()], false)
	var n: int = absi(hash(one["name"]))
	for i in 2:
		Airport._drop(s, one, "note", 40 + i * 2, 6 + i, {"text": NOTES[(n + i * 3) % NOTES.size()]})
	for i in 10:
		Airport._drop(s, one, ["cone", "trash", "cone", "blood", "trash"][i % 5], rng.randi_range(10, 60), rng.randi_range(5, 54), {"n": rng.randi_range(0, 3)})
	for i in 9:
		Airport._foe(s, one, rng.randi_range(11, 60), rng.randi_range(6, 54), "walker~" if rng.randf() < 0.3 else "walker")
