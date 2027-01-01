class_name Traces
extends RefCounted
## 살아남으려던 사람들이 남긴 것: 길을 막은 가구 더미, 뚫린 마을, 군 검문소, 막힌 피난길, 대피소, 마지막 집, 옥상 천막, 벽 글씨, 싸운 자리.
## region.gd가 지도를 만들 때 큰 곳(SITES)의 자리를 정하고(scatter), sector.gd가 구역을 만들 때 지어요(lay, sprinkle).
## 다른 스레드에서 돌아가니까 여기서는 게임 화면이나 노드를 건드리면 안 돼요. 난수도 따로 써서 건물 배치는 그대로예요.
##
## 구역의 things: 땅의 칸 → {"id", "rot"(0 동서, 1 남북), ...}. tops는 같은 모양인데 그 칸 건물의 옥상에 놓인 것이에요.
##   길을 막는 것은 그 칸의 글자가 "J"가 되고, 원래 바닥은 "under"에 적어요. "text"가 있으면 E로 읽어요.
##   벽에 붙은 것은 벽 앞 땅의 칸에 적어요: "side" 0 = 남쪽 벽, 1 = 동쪽 벽. "wide" = 걸친 칸 수

## name = 부르는 이름, solid = 길을 막음, give = 뜯으면 나오는 것, big = 차지하는 칸(rot 0일 때), turn = 방향이 두 가지인 그림
## high = 사람보다 높아서 너머가 안 보임, sheer = 매달릴 데가 없어서 못 넘음, fixed = 맨손으로 못 뜯음
const THINGS := {
	"heap_sofa": {"name": "소파 더미", "solid": true, "turn": true, "give": {"plank": 2}},
	"heap_desk": {"name": "책상 더미", "solid": true, "turn": true, "give": {"plank": 2, "scrap": 1}},
	"heap_cart": {"name": "카트 더미", "solid": true, "turn": true, "give": {"scrap": 2}},
	"heap_fridge": {"name": "냉장고와 잡동사니", "solid": true, "turn": true, "give": {"scrap": 2, "plank": 1}},
	"heap_boards": {"name": "널빤지 벽", "solid": true, "turn": true, "give": {"plank": 3}},
	"heap_metal": {"name": "함석 벽", "solid": true, "turn": true, "give": {"scrap": 2, "plank": 1}},
	"sand": {"name": "모래주머니", "solid": true, "turn": true, "give": {}},
	"block": {"name": "차단 막대", "solid": true, "turn": true, "give": {"plank": 1}},
	"wire": {"name": "철조망", "solid": true, "turn": true, "give": {"scrap": 1}, "sharp": true},
	"cot": {"name": "간이침대", "solid": true, "turn": true, "give": {"scrap": 1}},
	"board": {"name": "팻말", "solid": true, "turn": true, "give": {"plank": 2}},
	"table": {"name": "탁자", "solid": true, "turn": true, "give": {"plank": 1}},
	"tent": {"name": "천막", "solid": true, "turn": true, "give": {"plank": 1}, "big": Vector2i(2, 2)},
	"tower": {"name": "망루", "solid": true, "sheer": true, "give": {"plank": 4}},
	"barrel": {"name": "불통", "solid": true, "sheer": true, "give": {"scrap": 1}},
	"drum": {"name": "드럼통", "solid": true, "give": {"scrap": 1}},
	"tires": {"name": "타이어 더미", "solid": true, "give": {}},
	"lightpost": {"name": "조명등", "solid": true, "sheer": true, "give": {"scrap": 1, "part": 1}},
	"cage": {"name": "우리", "solid": true, "sheer": true, "give": {"scrap": 2}},
	"bucket": {"name": "빗물통", "solid": true, "give": {}},
	"gate": {"name": "요새의 문", "solid": true, "sheer": true, "turn": true, "give": {}}, "gateopen": {"name": "열린 문", "turn": true},
	# 사람 키보다 높이 쌓은 것: 막은 골목의 앞줄
	"tall_closet": {"name": "옷장과 매트리스", "solid": true, "high": true, "turn": true, "give": {"plank": 4, "wool": 1}},
	"tall_doors": {"name": "문짝을 이어 붙인 벽", "solid": true, "high": true, "turn": true, "give": {"plank": 5}},
	"tall_junk": {"name": "높이 쌓은 살림", "solid": true, "high": true, "turn": true, "give": {"plank": 2, "scrap": 3}},
	"tall_metal": {"name": "높은 함석 벽", "solid": true, "high": true, "turn": true, "give": {"scrap": 4, "plank": 1}},
	# 골목에 버려진 살림
	"mattress": {"name": "매트리스", "solid": true, "turn": true, "give": {"wool": 1}},
	"trolley": {"name": "쇼핑 카트", "solid": true, "turn": true, "give": {"scrap": 2}},
	"trash": {"name": "쓰레기 봉투"}, "luggage": {"name": "버린 짐"}, "stroller": {"name": "유모차"},
	# 군대의 것
	"twall": {"name": "콘크리트 방벽", "solid": true, "high": true, "sheer": true, "fixed": true, "turn": true},
	"hesco": {"name": "흙을 채운 방벽", "solid": true, "fixed": true, "turn": true},
	"jersey": {"name": "방호벽", "solid": true, "fixed": true, "turn": true},
	"hedgehog": {"name": "철골 장애물", "solid": true, "fixed": true},
	"nest": {"name": "기관총 자리", "solid": true, "fixed": true, "sheer": true, "turn": true},
	"mtower": {"name": "감시탑", "solid": true, "fixed": true, "sheer": true},
	"mast": {"name": "통신탑", "solid": true, "fixed": true, "sheer": true},
	"btent": {"name": "막사", "solid": true, "fixed": true, "high": true, "sheer": true, "turn": true, "big": Vector2i(4, 3)},
	"crates": {"name": "탄약 상자 더미", "solid": true, "fixed": true, "turn": true},
	"genset": {"name": "발전차", "solid": true, "fixed": true, "sheer": true, "turn": true},
	"igate": {"name": "쇠문", "solid": true, "fixed": true, "sheer": true, "turn": true}, "igateopen": {"name": "열린 쇠문", "turn": true}, "igatepost": {"name": "열린 쇠문", "turn": true},
	# 교도소 (prison.gd)
	"pwall": {"name": "교도소 담", "solid": true, "high": true, "up": 100.0, "sheer": true, "fixed": true, "turn": true}, "ptower": {"name": "망루", "solid": true, "high": true, "up": 150.0, "sheer": true, "fixed": true},
	"pgate": {"name": "철문", "solid": true, "high": true, "up": 86.0, "sheer": true, "fixed": true, "turn": true}, "pgateopen": {"name": "열린 철문", "fixed": true, "turn": true},
	# 놀이공원 (funfair.gd가 그려요). ride = 놀이기구가 차지한 칸
	"ride": {"name": "놀이기구", "solid": true, "sheer": true, "fixed": true}, "fairbox": {"name": "제어반", "solid": true, "sheer": true, "fixed": true}, "parkbox": {"name": "중앙 제어반", "solid": true, "sheer": true, "fixed": true}, "fairlamp": {"name": "장식등", "solid": true, "sheer": true, "fixed": true},
	"stall": {"name": "놀이 천막", "solid": true, "high": true, "up": 100.0, "sheer": true, "fixed": true, "big": Vector2i(2, 2)},
	# 동물원 (zoo.gd가 그려요)
	"zbar": {"name": "쇠창살", "solid": true, "sheer": true, "fixed": true, "turn": true}, "zgate": {"name": "열린 우리", "fixed": true},
	# 종합운동장 (stadium.gd가 그려요). "up" = 높이
	"stand": {"name": "관중석", "solid": true, "high": true, "sheer": true, "fixed": true}, "swall": {"name": "경기장 벽", "solid": true, "high": true, "sheer": true, "fixed": true},
	# 야구장과 농구장의 관중석과 벽 (venue.gd가 그려요)
	"bowl": {"name": "관중석", "solid": true, "high": true, "sheer": true, "fixed": true},
	# 터미널의 유리벽과, 여객기와 탑승교가 막은 칸 (airport.gd가 그려요)
	"cliff": {"name": "벼랑", "solid": true, "high": true, "sheer": true, "fixed": true},
	"airwall": {"name": "유리벽", "solid": true, "high": true, "sheer": true, "fixed": true}, "airjet": {"name": "비행기", "solid": true, "high": true, "sheer": true, "fixed": true},
	"hull": {"name": "배와 부두의 쇠", "solid": true, "high": true, "sheer": true, "fixed": true},      # harbor.gd
	"gatepost": {"name": "정문 기둥", "solid": true, "high": true, "sheer": true, "fixed": true},      # garrison.gd
	"bodybag": {"name": "시신 가방", "turn": true},
	"alarm": {"name": "비상 경보기", "solid": true, "sheer": true, "fixed": true, "art": "j_lightpost/0"},     # choices.gd
	"hopscotch": {"flat": true},                   # 분필로 그린 사방치기
	"patch": {"name": "텃밭", "solid": true, "give": {}, "art": "s_P/0"}, "laundry": {"name": "빨랫줄", "solid": true, "turn": true, "give": {"plank": 1}},
	# 불탄 마을 (ashes.gd). "var" = 그림이 몇 가지인지
	"stud": {"name": "타고 남은 벽", "solid": true, "turn": true, "var": 5, "give": {}}, "studpier": {"name": "숯이 된 기둥", "solid": true, "var": 2, "give": {}},
	"brick": {"name": "그을린 벽", "solid": true, "high": true, "sheer": true, "fixed": true, "turn": true, "var": 3},
	"bricklow": {"name": "무너진 벽", "solid": true, "fixed": true, "turn": true, "var": 2}, "brickpier": {"name": "무너진 벽", "solid": true, "fixed": true, "sheer": true, "var": 2},
	"chimney": {"name": "홀로 남은 굴뚝", "solid": true, "fixed": true, "sheer": true, "turn": true},
	"cinder": {"name": "잿더미", "solid": true, "var": 4, "give": {"scrap": 1}}, "rafters": {"name": "내려앉은 지붕", "solid": true, "fixed": true, "turn": true, "big": Vector2i(3, 2)},
	"bath": {"name": "그을린 욕조", "solid": true, "turn": true, "give": {}}, "stove": {"name": "녹슨 화덕", "solid": true, "turn": true, "give": {"scrap": 2}},
	"fridge": {"name": "타 버린 냉장고", "solid": true, "sheer": true, "turn": true, "give": {"scrap": 2}}, "bedframe": {"name": "침대 뼈대", "solid": true, "turn": true, "give": {"scrap": 1}},
	"boiler": {"name": "녹슨 물탱크", "solid": true, "sheer": true, "turn": true, "give": {"scrap": 2}}, "slab": {"name": "들고 일어난 길바닥", "solid": true, "fixed": true, "var": 3},
	"crack": {"flat": true, "of": 4}, "crater": {"flat": true, "of": 2}, "fissure": {"flat": true, "of": 2}, "blaze": {"flat": true},
	# 공장의 바깥 기계 (plants.gd). "m" = 종류
	"mach": {"name": "기계 설비", "solid": true, "high": true, "sheer": true, "fixed": true}, "machlow": {"name": "기계 설비", "solid": true, "sheer": true, "fixed": true}, "machover": {"name": "머리 위 구조물", "fixed": true},
	"part": {"solid": true},                       # 두 칸짜리의 나머지 칸 ("of" = 본체의 칸)
	"cone": {"name": "고깔"}, "cross": {"name": "무덤"}, "shrine": {"name": "추모 자리"}, "pot": {"name": "냄비"}, "offer": {"name": "상자"},
	"dead": {"flat": true}, "smear": {"flat": true, "of": 2}, "scorch": {"flat": true, "of": 2}, "glass": {"flat": true, "of": 2},
	"steps": {"flat": true}, "oil": {"flat": true}, "skid": {"flat": true},       # 사고와 죽음의 자리 (aftermath.gd). "of" = 그림이 몇 가지인지
	"shells": {"flat": true}, "drag": {"flat": true}, "blood": {"flat": true}, "note": {"name": "쪽지", "flat": true},
	"paint": {"flat": true},                       # 바닥에 크게 쓴 글씨 ("word", "w", "h" = 칸 수)
	# 지하철 (subway.gd)
	"mrail": {"name": "난간", "solid": true, "fixed": true, "sheer": true, "turn": true}, "msign": {"name": "지하철 입구", "solid": true, "fixed": true, "sheer": true, "turn": true},
	"manhole": {"flat": true, "fixed": true},
	# 지하 연구소 (lab.gd): 마룻바닥의 뚜껑, 계단통의 난간, 카드로 여는 쇠문
	# 동쪽 다리 (crossing.gd)
	"spanrail": {"name": "다리 난간", "solid": true, "fixed": true, "sheer": true}, "spanphone": {"name": "인터폰", "solid": true, "fixed": true, "sheer": true}, "dawncase": {"name": "서리 낀 통", "fixed": true},
	"spangate": {"name": "다리의 문", "solid": true, "high": true, "up": 88.0, "sheer": true, "fixed": true, "turn": true}, "spangateopen": {"name": "열린 다리의 문", "fixed": true, "turn": true},
	"hive": {"name": "벌통", "solid": true, "fixed": true},      # refuge.gd
	"labtrap": {"flat": true, "fixed": true}, "labrail": {"name": "난간", "solid": true, "fixed": true, "sheer": true},
	"labgate": {"name": "두꺼운 철문", "solid": true, "high": true, "up": 88.0, "sheer": true, "fixed": true, "turn": true}, "labgateopen": {"name": "열린 철문", "fixed": true, "turn": true},
	"mhole": {"fixed": true}, "mup": {"fixed": true}, "mstep": {"flat": true, "fixed": true},
	"mpillar": {"name": "기둥", "solid": true, "fixed": true, "sheer": true}, "mgate": {"name": "개찰구", "solid": true, "fixed": true}, "mticket": {"name": "발매기", "solid": true, "fixed": true, "sheer": true},
	"mstop": {"name": "선로의 끝", "solid": true, "fixed": true, "sheer": true, "turn": true},
	"plate": {"wall": true}, "msignexit": {"wall": true}, "mmap": {"wall": true, "name": "노선도"},
	"word": {"wall": true}, "paper": {"wall": true, "name": "벽보"}, "nailed": {"wall": true},
}

## 벽 글씨 → 걸치는 칸 수. 그림은 tools/art/writing.py가 만들어요
const WORDS := {"alive": 3, "inside": 5, "nowater": 3, "nofood": 4, "dead": 5, "keepout": 4, "sorry": 4, "gone": 5, "dontopen": 3, "sick": 4, "over": 4,
	"wait": 3, "look": 3, "help": 5, "sos": 3, "safe": 4, "liars": 5, "count": 4, "home": 3, "check": 3, "shelter": 3, "shoot": 5,
	"arrow": 2, "arrowback": 2, "cross": 2, "tally": 4}
const SPRAY: Array[Color] = [Color("a3211c"), Color("a3211c"), Color("16181a"), Color("e9e6dc"), Color("2b5f8c"), Color("c8741e")]

## 큰 곳들. 마을과 요새와 소굴은 동네 안의 골목 하나를 통째로 막은 것이에요 (block, lay_block): 양옆의 집이 담이고, 가구는 골목 양 끝과 집 사이에만 있어요. name = 지도에 뜨는 이름, zombies = 평소 떠도는 좀비의 밀도 (안에 있는 놈들은 따로 적어요)
const SITES := {
	"village": {"name": "버려진 마을", "zombies": 0.35},
	"jam": {"name": "막힌 피난길", "zombies": 0.25},
	"shelter": {"name": "대피소"},
	# 사람이 사는 요새 (forts.gd)
	"fort_apt": {"name": "아파트 주민회", "zombies": 0.3},
	"fort_army": {"name": "군인들의 진지", "zombies": 0.3},
	"fort_clinic": {"name": "야전 진료소", "zombies": 0.3},
	"fort_farm": {"name": "농장 공동체", "zombies": 0.3},
	"fort_faith": {"name": "기도원", "zombies": 0.3},
	"fort_orphan": {"name": "햇살 보육원", "zombies": 0.3},
	"fort_post": {"name": "군 검문소", "zombies": 0.12},
	"fort_base": {"name": "군부대 정문", "zombies": 0.0},      # 초대형 군부대 (garrison.gd)
	"fort_market": {"name": "승강장 장터", "zombies": 0.0},      # 지하철역에 사는 사람들 (subway.gd)
	"fort_crew": {"name": "선로반", "zombies": 0.0},
	"fort_dark": {"name": "불 끈 사람들", "zombies": 0.0},
	"lair": {"name": "약탈자 소굴", "zombies": 0.3},
	"haven": {"name": "", "zombies": 0.0},          # 지도에 안 나오는 산장 (story.gd)
	"hovel": {"name": "", "zombies": 0.2},          # 지하 연구소를 감춘 허름한 집 (lab.gd)
	"crossing": {"name": "동쪽 다리", "zombies": 0.2},      # 바깥세상으로 나가는 다리 앞의 검문소 (crossing.gd)
	"span": {"name": "", "zombies": 0.0},           # 그 다리
	"refuge": {"name": "", "zombies": 0.0},         # 달아난 연구원들의 집 (refuge.gd)
}
const LAIR_RULES: Array[String] = [
	"번호판을 뜯어 만든 팻말\n\n우리 구역.\n통행료: 가진 것 전부.\n\n밑에 줄 그은 이름이 열두 개 있다.",
	"함석에 못으로 긁은 글\n\n몫 나누기\n형님 셋, 나머지 하나씩.\n철창 밥은 하루 한 번.\n도망가면 다 같이 굶는다.",
]
const FORTS: Array[String] = ["fort_apt", "fort_farm", "fort_army", "fort_clinic", "fort_faith"]

const TALLS: Array[String] = ["tall_closet", "tall_doors", "tall_junk", "tall_metal"]
const HEAPS: Array[String] = ["heap_sofa", "heap_desk", "heap_cart", "heap_fridge", "heap_boards", "heap_metal"]
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func art_of(t: Dictionary) -> String:
	if THINGS[t["id"]].has("art"):
		return THINGS[t["id"]]["art"]
	if t["id"] == "igateopen" and t.get("end", false):
		return "j_igatepost%d/0" % int(t.get("rot", 0))
	if t["id"] == "gateopen":
		return "j_gateopen%s%d/0" % ["b" if t.get("end", false) else "", int(t.get("rot", 0))]
	return "j_%s%s%s/0" % [t["id"], str(int(t.get("n", 0)) % int(THINGS[t["id"]]["var"])) if THINGS[t["id"]].has("var") else "", str(int(t.get("rot", 0))) if THINGS[t["id"]].get("turn", false) else ""]


# ---------------------------------------------------------------- 어디에 둘지 (지도를 만들 때 한 번)

static func scatter(plan: Region) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed + 54054
	var own := RandomNumberGenerator.new()
	own.seed = plan.seed + 54055
	var late := {}                     # 나중에 넣은 바닷가 도시 (region.gd의 _add_harbor)
	var out := {}
	# 도시마다 둘레의 도로 구역을 가까운 것부터 살펴봐요.
	for t in plan.towns:
		var dice := own if t.has("late") else rng
		if t.has("late"):
			late = t
		var c := Vector2i(t["x"], t["y"])
		var r: int = t["r"]
		var grade: int = t["rank"]
		var near: Array[Vector2i] = []
		var gates: Array[Vector2i] = []          # 야외와 맞닿은 동네: 도시로 들어오는 길목
		var inner: Array[Vector2i] = []
		for sy in range(c.y - r - 9, c.y + r + 10):
			for sx in range(c.x - r - 9, c.x + r + 10):
				var key := Vector2i(sx, sy)
				if street(plan, out, key):
					inner.append(key)
					if plan.kind_at(key + Vector2i.LEFT) == Region.WILD or plan.kind_at(key + Vector2i.UP) == Region.WILD:
						gates.append(key)
				if not vacant(plan, out, key):
					continue
				var town := false
				for d in DIRS:
					town = town or plan.kind_at(key + d) != Region.WILD
				if town:
					near.append(key)
		Places._shuffle(dice, near)
		Places._shuffle(dice, gates)
		Places._shuffle(dice, inner)
		var want := {"jam": [0, 1, 2, 4][grade], "fort_post": [1, 1, 2, 5][grade], "village": [1, 2, 2, 3][grade]}
		for key in near:
			if want["jam"] > 0 and _apart(out, key, 2):
				out[key] = "jam"
				want["jam"] -= 1
		for id: String in ["fort_post", "village"]:
			for key in (inner if id == "village" else gates + inner):
				if want[id] > 0 and not plan.is_wet(key) and _apart(out, key, 3 if id == "fort_post" else 2):
					out[key] = id
					want[id] -= 1
	# 학교와 병원 가운데 몇 곳은 대피소였어요.
	for key: Vector2i in plan.places:
		if plan.places[key] in ["school", "hospital"] and (own if not late.is_empty() and plan.town_at(key) == late else rng).randf() < 0.6 and _cheb(key, plan.start_key) > 1:
			out[key] = "shelter"
	_settle(plan, out, rng)
	if not late.is_empty():
		var left := 3
		for i in 400:
			var key := Vector2i(int(late["x"]), int(late["y"])) + Vector2i(own.randi_range(-9, 9), own.randi_range(-9, 9))
			if left > 0 and street(plan, out, key) and _apart(out, key, 2):
				out[key] = [FORTS[own.randi_range(0, 4)], "lair", FORTS[own.randi_range(0, 4)]][left - 1]
				if out[key] == "fort_apt":
					out[key] = "fort_orphan" if own.randf() < 0.5 else "fort_apt"
				left -= 1
	return out


## 사람이 사는 요새들의 자리. 도시마다 몇 곳, 시작한 곳 둘레에는 꼭 몇 곳이 있어요. 가까운 것부터 종류를 돌아가며 정해요.
static func _settle(plan: Region, out: Dictionary, rng: RandomNumberGenerator) -> void:
	var picked: Array[Vector2i] = []
	var home: Array[Vector2i] = []
	for d in range(4, 15):
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				if maxi(absi(x), absi(y)) == d:
					home.append(plan.start_key + Vector2i(x, y))
	var lists: Array = [[home, 4]]
	for t in plan.towns:
		if t.has("late"):
			continue
		var c := Vector2i(t["x"], t["y"])
		var r: int = t["r"] + 8
		var list: Array[Vector2i] = []
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				list.append(Vector2i(x, y))
		Places._shuffle(rng, list)
		lists.append([list, [1, 1, 2, 3][t["rank"]]])
	for e: Array in lists:
		var left: int = e[1]
		for key: Vector2i in e[0]:
			if left <= 0:
				break
			if street(plan, out, key) and _apart(out, key, 1):
				var close := false
				for k in picked:
					close = close or _cheb(k, key) < 4
				if not close:
					picked.append(key)
					out[key] = "fort_apt"
					left -= 1
	picked.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := Vector2(a - plan.start_key).length_squared()
		var db := Vector2(b - plan.start_key).length_squared()
		return da < db if da != db else (a.y < b.y or a.y == b.y and a.x < b.x))
	var turn := rng.randi_range(0, 4)
	var flats := 0
	for i in picked.size():
		out[picked[i]] = FORTS[(i + turn) % 5]
		if out[picked[i]] == "fort_apt":
			# 아파트 두 곳 가운데 하나는 아이들만 남은 보육원이에요. 시작한 곳에서 가장 가까운 것부터
			if flats % 2 == 0:
				out[picked[i]] = "fort_orphan"
			flats += 1
	# 약탈자 소굴은 길목에
	for e: Array in lists:
		var left: int = 2 if e == lists[0] else e[1]
		for key: Vector2i in e[0]:
			if left <= 0:
				break
			if street(plan, out, key) and _apart(out, key, 2) and _cheb(key, plan.start_key) > 4:
				out[key] = "lair"
				left -= 1
	_hide(plan, out)


## 지도에 없는 산장: 이야기의 마지막 마을(story.gd)에서 몇 구역 떨어진, 길 없는 숲
static func _hide(plan: Region, out: Dictionary) -> void:
	var links := _links(out, plan.start_key)
	if links.size() < 5:
		return
	for d in range(3, 30):
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				var key: Vector2i = links[4] + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == d and plan.has(key) and key.x > 0 and key.y > 0 and key.x < Region.SW - 1 and key.y < Region.SH - 1 \
						and plan.kind_at(key) == Region.WILD and plan.roads_at(key) == 0 and not plan.is_wet(key) and not plan.places.has(key) \
						and _lonely(plan, key) and _apart(out, key, 1) and _cheb(key, plan.start_key) > 5 and plan.rockiness(key.x * 64 + 32, key.y * 64 + 32) < 4:
					out[key] = "haven"
					return


## 둘레에도 길과 마을이 없는지
static func _lonely(plan: Region, key: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if plan.kind_at(key + Vector2i(x, y)) != Region.WILD or plan.roads_at(key + Vector2i(x, y)) != 0:
				return false
	return true


## 이야기가 이어지는 구역들: 시작한 동네 → 대피소 → 검문소 → 막힌 피난길 → 버려진 마을. 앞의 것에서 가장 가까운 곳이에요
static func _links(sites: Dictionary, from: Vector2i) -> Array:
	var out := [from]
	for id: String in ["shelter", "fort_post", "jam", "village"]:
		var best := Vector2i(-1, -1)
		var far := INF
		for key: Vector2i in sites:
			var d := Vector2(key - Vector2i(out[-1])).length_squared()
			if sites[key] == id and (d < far or d == far and key < best):
				far = d
				best = key
		if best.x < 0:
			return out
		out.append(best)
	return out


static func chain(plan: Region) -> Array:
	var out := _links(plan.sites, plan.start_key)
	var last: Variant = plan.sites.find_key("haven")
	if out.size() == 5 and last != null:
		out.append(last)
	return out


## 산장의 모양 {"rect", "house", "door"(마당), "mail"(팻말), "stash"}
static func haven_plan(key: Vector2i) -> Dictionary:
	var at := key * 64 + Vector2i(20 + absi(key.x) % 8, 20 + absi(key.y) % 8)
	return {"rect": Rect2i(at, Vector2i(23, 20)), "house": Rect2i(at + Vector2i(6, 2), Vector2i(11, 9)), "door": at + Vector2i(11, 14), "mail": at + Vector2i(13, 18), "stash": at + Vector2i(15, 13)}


## 골목 하나를 막은 자리. 구역을 만들지 않아도 알 수 있어서 forts.gd와 people.gd도 같이 써요.
## 좌표는 spot(deep, along): deep = 골목 어귀에서 안쪽으로, along = 골목을 가로질러. 골목 바닥은 along 4부터 wide칸이고 그 양옆이 집이에요.
## {"rect"(집까지), "hold"(어귀와 뒷골목까지 비켜 줄 땅), "out"(바깥쪽), "west"(큰길이 서쪽인지), "deep", "wide", "first"(rect가 시작하는 along)}
static func block(plan: Region, key: Vector2i, salt: String, deep: int, wide: int, left: int, right: int, face := "") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([key.x, key.y, plan.seed, salt])
	var west := r.randf() < 0.5 if face == "" else face == "west"
	var span := left + wide + right
	var v := r.randi_range(5, 62 - span)
	var rect := Rect2i(key * Sector.S + (Vector2i(11, v) if west else Vector2i(v, 11)), Vector2i(deep, span) if west else Vector2i(span, deep))
	return {"rect": rect, "hold": rect.grow_side(SIDE_LEFT if west else SIDE_TOP, 7).grow_side(SIDE_RIGHT if west else SIDE_BOTTOM, 3), "out": Vector2i(-1, 0) if west else Vector2i(0, -1), "west": west,
		"deep": deep, "wide": wide, "first": 4 - left}


static func village_plan(plan: Region, key: Vector2i) -> Dictionary:
	return block(plan, key, "alley", 13, 8, 9, 8)


## 소굴: 거기에 "mid"(불통), "stash"(물건 쌓는 칸), "cages"
static func lair_plan(plan: Region, key: Vector2i) -> Dictionary:
	var f := block(plan, key, "den", 16, 10, 9, 8)
	f["mid"] = spot(f, 7, 8)
	f["stash"] = spot(f, 10, 5)
	f["cages"] = [spot(f, 13, 7), spot(f, 13, 9)]
	return f


## 요새: 거기에 "kind", "gate"(문 두 칸), "box"(물건 두는 상자)
static func fort_plan(plan: Region, key: Vector2i) -> Dictionary:
	var site: String = plan.sites.get(key, "")
	if not site.begins_with("fort_"):
		return {}
	if key.y < 0:
		return Subway.fort_plan(plan, key)
	if site == "fort_post":
		return post_plan(plan, key)
	if site == "fort_base":
		return Garrison.fort(plan.ports[key])
	var f := block(plan, key, "fort", 22, 12, 10, 8)
	f["kind"] = site.trim_prefix("fort_")
	f["gate"] = [spot(f, 0, 9), spot(f, 0, 10)]
	f["box"] = spot(f, -6, 9)
	return f


## 군 검문소: 도시 어귀의 거리 하나를 통째로 막고 부대가 들어앉았어요. 거기에 "leaf"(문의 종류), "mend"(메우는 것), "yard"(서성이는 데 [deep, along, 길이, 폭]), "posts"(보초 자리들)
static func post_plan(plan: Region, key: Vector2i) -> Dictionary:
	var f := block(plan, key, "post", 42, 26, 9, 9, "west" if plan.kind_at(key + Vector2i.LEFT) == Region.WILD or plan.kind_at(key + Vector2i.UP) != Region.WILD else "north")
	f["kind"] = "post"
	f["gate"] = [spot(f, 0, 15), spot(f, 0, 16), spot(f, 0, 17), spot(f, 0, 18)]
	f["box"] = spot(f, -2, 14)
	f["leaf"] = "igate"
	f["mend"] = "twall"
	f["yard"] = [2, 13, 34, 8]
	f["posts"] = []
	# 문 안쪽의 검문병, 기관총 사수, 감시탑의 저격수 순서로 채워요
	for e: Array in [[1, 14, ""], [1, 19, ""], [-1, 11, "mg"], [-1, 22, "mg"], [2, 6, "tower"], [2, 27, "tower"], [39, 6, "tower"], [39, 27, "tower"], [9, 20, ""], [23, 14, ""], [30, 19, ""], [12, 19, ""]]:
		f["posts"].append([spot(f, e[0], e[1]), e[2]])
	return f


static func spot(f: Dictionary, deep: int, along: int) -> Vector2i:
	if f.has("camp"):
		return Garrison.cell(f["camp"], deep, along)
	along -= f["first"]
	return f["rect"].position + (Vector2i(deep, along) if f["west"] else Vector2i(along, deep))


## 네모: 골목 안쪽으로 deep부터 long칸, 가로로 along부터 wide칸
static func area(f: Dictionary, deep: int, along: int, long: int, wide: int) -> Rect2i:
	return Rect2i(spot(f, deep, along), Vector2i(long, wide) if f["west"] else Vector2i(wide, long))


## 집이 늘어선 보통 동네인지 (도심의 대로변은 말고). 골목을 막은 곳은 여기에만 있어요
static func street(plan: Region, taken: Dictionary, key: Vector2i) -> bool:
	return plan.has(key) and plan.kind_at(key) in [Region.RES, Region.COM, Region.IND] and plan.dense_at(key) == 0 and not plan.is_wet(key) \
		and not plan.places.has(key) and not taken.has(key) and _cheb(key, plan.start_key) > 2


## 아무것도 없는 야외 도로 구역인지. 시작한 곳 바로 옆은 비워 둬요.
static func vacant(plan: Region, taken: Dictionary, key: Vector2i) -> bool:
	return plan.has(key) and key.x > 0 and key.y > 0 and key.x < Region.SW - 1 and key.y < Region.SH - 1 and plan.kind_at(key) == Region.WILD \
		and plan.roads_at(key) != 0 and not plan.places.has(key) and not taken.has(key) and _cheb(key, plan.start_key) > 2


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _apart(taken: Dictionary, key: Vector2i, gap: int) -> bool:
	for y in range(-gap, gap + 1):
		for x in range(-gap, gap + 1):
			if taken.has(key + Vector2i(x, y)):
				return false
	return true


# ---------------------------------------------------------------- 놓기

## 땅에 하나 놓아요. 길을 막는 것은 맨땅이나 방바닥에만, 문 앞은 비켜서. 놓았으면 true
static func put(s: Sector, cell: Vector2i, id: String, rot := 0, more := {}) -> bool:
	var info: Dictionary = THINGS[id]
	var t := s.tile_at(cell)
	if s.sealed(cell) or s.things.has(cell) or not ".,:f".contains(t) or t == "" or s.loot.has(Vector3i(cell.x, cell.y, 0)):
		return false
	if info.get("solid", false):
		if s._vehicle_near(cell, 2.0) or Vector2(cell - s.start_cell).length() < 5.0:
			return false
		s.set_tile(cell, "J")
	var one := {"id": id, "rot": rot}
	if info.get("solid", false):
		one["under"] = t
	one.merge(more, true)
	s.things[cell] = one
	return true


## 여러 칸을 차지하는 것 (천막, 막사). cell = 왼쪽 위
static func put_big(s: Sector, cell: Vector2i, id: String, rot := 0) -> bool:
	var size := span(id, rot)
	for y in size.y:
		for x in size.x:
			var c := cell + Vector2i(x, y)
			if not s.is_open(c) or s.things.has(c) or s.loot.has(Vector3i(c.x, c.y, 0)) or s._vehicle_near(c, 2.0):
				return false
	var main := cell + size - Vector2i.ONE
	put(s, main, id, rot)
	for y in size.y:
		for x in size.x:
			if cell + Vector2i(x, y) != main:
				put(s, cell + Vector2i(x, y), "part", 0, {"of": [main.x, main.y]})
	return true


## 차지하는 칸의 가로세로
static func span(id: String, rot := 0) -> Vector2i:
	var size: Vector2i = THINGS[id].get("big", Vector2i.ONE)
	return size if rot == 0 else Vector2i(size.y, size.x)


## 이 칸에 놓인 것이 너머를 가리는지. 막사의 나머지 칸은 막사로 쳐요
static func hides(things: Dictionary, cell: Vector2i) -> bool:
	var t: Dictionary = things.get(cell, {})
	if t.has("of"):
		t = things.get(Vector2i(int(t["of"][0]), int(t["of"][1])), {})
	return not t.is_empty() and THINGS[t["id"]].has("high") and not t.get("low", false)


static func pile(s: Sector, cell: Vector2i, items: Dictionary, bag := true) -> bool:
	var key := Vector3i(cell.x, cell.y, 0)
	if s.sealed(cell) or s.loot.has(key) or s.things.has(cell) or not ".,:f".contains(s.tile_at(cell)):
		return false
	var got := items.duplicate()
	if bag:
		got["drop"] = 1        # 주우면 없어지는 가방
	s.loot[key] = {"items": got, "searched": false}
	return true


static func foe(s: Sector, cell: Vector2i, kind := "walker") -> bool:
	if s.sealed(cell) or not ".,:fo".contains(s.tile_at(cell)):
		return false
	s.foes.append([cell.x, cell.y, kind])
	return true


## 벽 앞의 칸들에 글씨나 벽보를 붙여요. cell = 가운데 칸
static func on_wall(s: Sector, cell: Vector2i, side: int, id: String, wide: int, more := {}) -> bool:
	var along := Vector2i(1, 0) if side == 0 else Vector2i(0, 1)
	var from := cell - along * (wide / 2)
	for i in wide:
		var c := from + along * i
		var wall := c - (Vector2i(0, 1) if side == 0 else Vector2i(1, 0))
		if not s.has(c) or s.sealed(c) or not s.has(wall) or not s.is_open(c) or s.things.has(c) or s.roof_of(wall) == 0 or not ("w#".contains(s.tile_at(wall)) or s.walled(wall, 1 if side == 0 else 3)):
			return false
	var one := {"id": id, "side": side, "wide": wide}
	one.merge(more, true)
	s.things[cell] = one
	return true


static func spray(s: Sector, rng: RandomNumberGenerator, cell: Vector2i, side: int, word: String, tint := -1) -> bool:
	return on_wall(s, cell, side, "word", WORDS[word], {"word": word, "tint": tint if tint >= 0 else rng.randi_range(0, SPRAY.size() - 1), "z": rng.randi_range(24, 34)})


## 이 구역에서 글씨를 쓸 만한 벽 앞의 칸들: [칸, 남쪽 벽(0)인지 동쪽 벽(1)인지]
static func walls(s: Sector) -> Array[Array]:
	var out: Array[Array] = []
	for ly in range(1, Sector.S):
		for lx in range(1, Sector.S):
			if not Sector.OPEN.contains(s.tiles[ly * 64 + lx]) or s.roof[ly * 64 + lx] > 0:
				continue
			var here := Vector2i(s.ox + lx, s.oy + ly)
			if s.roof[(ly - 1) * 64 + lx] > 0 and ("w#".contains(s.tiles[(ly - 1) * 64 + lx]) or s.walled(here + Vector2i.UP, 1)):
				out.append([Vector2i(s.ox + lx, s.oy + ly), 0])
			elif s.roof[ly * 64 + lx - 1] > 0 and ("w#".contains(s.tiles[ly * 64 + lx - 1]) or s.walled(here + Vector2i.LEFT, 3)):
				out.append([Vector2i(s.ox + lx, s.oy + ly), 1])
	return out


static func _any(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]


static func someone(rng: RandomNumberGenerator) -> String:
	return _any(rng, WorldMap.NAMES)


## 싸운 자리의 핏자국과 탄피
static func mess(s: Sector, rng: RandomNumberGenerator, mid: Vector2i, wide: int, n: int, shots := true) -> void:
	for i in n:
		var c := mid + Vector2i(rng.randi_range(-wide, wide), rng.randi_range(-wide, wide))
		if s.is_open(c) and not s.things.has(c):
			put(s, c, "blood" if not shots or rng.randf() < 0.55 else "shells", rng.randi_range(0, 1), {"n": rng.randi_range(0, 3)})


# ---------------------------------------------------------------- 큰 곳들 (야외 도로 구역 하나를 써요)

static func lay(s: Sector, rng: RandomNumberGenerator, id: String, flags: int) -> void:
	match id:
		"jam": _jam(s, rng, flags)


# ---------------------------------------------------------------- 막은 골목

## 골목 하나를 막아요: 양옆에 집을 세우고, 골목 양 끝과 집 사이의 틈을 가구로 메워요.
## homes = 집 종류. 첫째 것은 왼쪽의 가장 큰 집이에요. 문은 모두 골목 쪽으로만 나요.
static func lay_block(s: Sector, rng: RandomNumberGenerator, f: Dictionary, homes: Array, walls: Array, loose := true) -> void:
	var deep: int = f["deep"]
	var wide: int = f["wide"]
	s.hold = f["hold"].intersection(Rect2i(s.ox, s.oy, Sector.S, Sector.S))
	s.fill_rect(s.hold, ".")
	var left: int = 4 - int(f["first"])
	var right: int = (f["rect"].size.y if f["west"] else f["rect"].size.x) - left - wide
	var rest := homes.slice(1)
	for side in 2:
		var thick := left if side == 0 else right
		var from := int(f["first"]) if side == 0 else 4 + wide
		# 어귀의 집 한 채씩. 여기는 막은 곳 바깥이에요
		_home(s, rng, f, -7, from, 6, thick, _any(rng, rest), side)
		var n := 3 if deep > 30 else (2 if side == 0 or deep < 18 or rng.randf() < 0.4 else 3)
		var gaps: Array[int] = []
		var solid := deep
		for i in n - 1:
			gaps.append(1 if deep < 16 else rng.randi_range(1, 2))
			solid -= gaps[i]
		var at := 0
		for i in n:
			var long := solid / n + int(i < solid % n)
			# 한 걸음 물러나 앉은 집도 있어요
			var back := int(rng.randf() < 0.35 and thick > 8)
			_home(s, rng, f, at, from, long, thick - back, homes[0] if side == 0 and i == 0 else _any(rng, rest), side)
			at += long + (gaps[i] if i < n - 1 else 0)
	# 네모의 변에서 집이 아닌 칸 = 골목 양 끝과 집 사이. 이런 데만 막아요
	var r: Rect2i = f["rect"]
	var mouths := [area(f, 0, 4, 1, wide), area(f, deep - 1, 4, 1, wide)]
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1:
				var c := Vector2i(x, y)
				# 골목 양 끝은 사람 키보다 높이 쌓았어요. 낮은 데가 드문드문 있어요
				var tall: bool = loose and (mouths[0].has_point(c) or mouths[1].has_point(c)) and rng.randf() < 0.75
				put(s, c, _any(rng, TALLS) if tall else _any(rng, walls), 1 if x == r.position.x or x == r.end.x - 1 else 0)
	# 골목 양 끝은 급한 대로 더 쌓았어요
	for a in range(4, 4 + wide) if loose else []:
		if absi(a * 2 - 7 - wide) > 4 and rng.randf() < 0.4:
			put(s, spot(f, 1, a), _any(rng, HEAPS), 1 if f["west"] else 0)
		if rng.randf() < 0.35:
			put(s, spot(f, deep - 2, a), _any(rng, HEAPS), 1 if f["west"] else 0)
	# 아스팔트와 가운데 줄
	var lane := wide / 2
	s._paint.append([area(f, -8, 4 + (wide - lane) / 2, deep + 11, lane), Sector.ASPHALT])
	s._paint.append([area(f, -7, 3 + wide / 2, deep + 9, 1), Sector.YELLOW_X if f["west"] else Sector.YELLOW_Y])


## 문이 골목 쪽으로만 나는 집. side 0 = 골목의 왼쪽 집, 1 = 오른쪽 집
static func _home(s: Sector, rng: RandomNumberGenerator, f: Dictionary, deep: int, along: int, long: int, thick: int, type: String, side: int) -> void:
	if side == 1:
		along += (int(f["first"]) + (f["rect"].size.y if f["west"] else f["rect"].size.x)) - along - thick
	var r := area(f, deep, along, long, thick)
	if type.begins_with("apt") and mini(long, thick) < 9:
		type = "house"
	var face := area(f, deep, along + thick if side == 0 else along - 1, long, 1)
	# 짓는 동안만 다른 쪽을 가려 둬요. 그러면 문이 골목으로만 나요
	var hid: Array[Vector2i] = []
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			var c := Vector2i(x, y)
			if not r.has_point(c) and not face.has_point(c) and s.has(c) and s.tile_at(c) == ".":
				s.set_tile(c, "t")
				hid.append(c)
	Buildings.build(s, rng, r, type, 0)
	for c in hid:
		s.set_tile(c, ".")


static func _by_door(s: Sector, c: Vector2i) -> bool:
	for d in DIRS:
		if s.tile_at(c + d) in ["d", "o"]:
			return true
	return false


## 골목 안에 살림을 놓아요. 집 문 앞이면 옆으로 비켜서
static func _stow(s: Sector, f: Dictionary, deep: int, along: int, id: String, more := {}) -> bool:
	for step: int in [0, 1, -1, 2, -2]:
		var c := spot(f, deep + step, along)
		if deep + step < 1 or deep + step > int(f["deep"]) - 2 or _by_door(s, c):
			continue
		var turn := 1 if f["west"] else 0
		if id == "tent":
			if not _by_door(s, c + Vector2i(1, 0)) and not _by_door(s, c + Vector2i(0, 1)) and not _by_door(s, c + Vector2i(1, 1)) and put_big(s, c, id, turn):
				return true
		elif put(s, c, id, turn if THINGS[id].get("turn", false) else 0, more):
			return true
	return false


## 막은 골목의 가운데: 끌려온 채 버려진 차와, 이고 지고 나왔다가 두고 간 살림
static func _clutter(s: Sector, rng: RandomNumberGenerator, f: Dictionary, cars: int, small: int) -> void:
	var deep: int = f["deep"]
	var wide: int = f["wide"]
	var turn := 1 if f["west"] else 0
	var way := 0.0 if f["west"] else PI * 0.5
	for i in small / 3:
		var c := spot(f, rng.randi_range(2, deep - 3), rng.randi_range(6, wide + 1))
		if not _by_door(s, c):
			put(s, c, _any(rng, ["mattress", "trolley", "trolley", "tires"]), rng.randi_range(0, 1))
	for i in cars * 12:
		if cars <= 0:
			break
		var was := s.vehicles.size()
		s._add_vehicle(rng, _any(rng, ["car", "van", "suv", "compact", "pickup", "taxi"]), spot(f, rng.randi_range(4, deep - 4), rng.randi_range(6, wide + 1)), way + rng.randf_range(-0.5, 0.5), 1.0)
		cars -= s.vehicles.size() - was
	# 어귀에도 한 대. 더미를 받치려고 밀어다 붙였어요
	if rng.randf() < 0.7:
		s._add_vehicle(rng, _any(rng, ["car", "van", "suv"]), spot(f, -2, 6 if rng.randf() < 0.5 else wide + 1), way + PI * 0.5 + rng.randf_range(-0.12, 0.12), 1.0)
	for i in small:
		var c := spot(f, rng.randi_range(-5, deep - 2), rng.randi_range(4, wide + 3))
		if not s._vehicle_near(c, 1.8) and not _by_door(s, c):
			put(s, c, _any(rng, ["trash", "trash", "luggage", "luggage", "stroller", "blood"]), turn, {"n": rng.randi_range(0, 3)})


## 사람이 사는 요새. 담 노릇을 하는 더미와 살림에는 "owner"가 적혀 있어서 못 뜯어요.
static func lay_fort(s: Sector, rng: RandomNumberGenerator, f: Dictionary) -> void:
	var kind: String = f["kind"]
	if kind == "post":
		lay_post(s, rng, f)
		return
	var walls: Array = {"apt": ["heap_fridge", "heap_sofa", "heap_boards", "heap_desk", "heap_metal", "heap_sofa"], "army": ["hesco", "heap_metal", "hesco", "sand"],
		"clinic": ["heap_desk", "heap_boards", "heap_desk", "heap_metal", "heap_fridge"], "farm": ["heap_boards", "heap_boards", "heap_cart", "heap_sofa"], "faith": ["heap_desk", "heap_boards", "heap_sofa"], "orphan": ["heap_desk", "heap_desk", "heap_boards", "heap_sofa"]}[kind]
	lay_block(s, rng, f, {"apt": ["apt_brick", "house", "shop", "house"], "army": ["police", "garage", "shop", "house"], "clinic": ["hospital", "house", "convenience", "shop"],
		"farm": ["house", "house", "warehouse", "house"], "faith": ["house", "house", "house", "shop"], "orphan": ["apt_brick", "house", "house", "house"]}[kind], walls)
	var side := 1 if f["west"] else 0          # 골목을 가로지르는 쪽
	for c: Vector2i in f["gate"]:
		if s.things.has(c):
			s.set_tile(c, s.things[c]["under"])
			s.things.erase(c)
		put(s, c, "gate", side)
	# 문 앞: 물건 두는 상자와 경고
	put(s, f["box"], "offer")
	put(s, spot(f, -5, 12), "board", side, {"word": "home", "text": HOME_SIGN} if kind == "orphan" else {"word": "keepout", "text": _any(rng, KEEP_OUT)})
	put(s, spot(f, -2, 6), "wire" if kind == "army" else "drum", side)
	put(s, spot(f, -2, 13), "wire" if kind == "army" else "tires", side)
	mess(s, rng, spot(f, -4, 9), 4, 5)
	# 문 안쪽: 망루와 불통
	put(s, spot(f, 2, 13), "tower")
	put(s, spot(f, 5, 11), "barrel")
	put(s, spot(f, 6, 12), "pot")
	put(s, spot(f, 3, 7), "board", side, {"word": "count", "text": (KID_RULES if kind == "orphan" else _any(rng, RULES)) % someone(rng)})
	_stow(s, f, 6, 5, "table")
	_stow(s, f, 9, 4, "bucket")
	_stow(s, f, 8, 14, "cot")
	_stow(s, f, 3, 4, "tent")
	# 텃밭은 길가의 흙을 갈아서
	var rows := {"apt": 4, "army": 0, "clinic": 2, "farm": 12, "faith": 6, "orphan": 6}[kind] as int
	for i in rows:
		var c := spot(f, 10 + (i / 2) % 6 + (i / 2) / 6, 13 + i % 2)
		if not _by_door(s, c):
			s.set_tile(c, ",")
			put(s, c, "patch")
	match kind:
		"orphan":
			_stow(s, f, 12, 6, "laundry")
			_stow(s, f, 16, 6, "laundry")
			_stow(s, f, 11, 4, "mattress")
			_stow(s, f, 13, 4, "mattress")
			_stow(s, f, 18, 13, "cot")
			put(s, spot(f, 5, 6), "stroller")
			put(s, spot(f, 14, 7), "hopscotch", 1 if f["west"] else 0)
		"army":
			_stow(s, f, 12, 13, "tent")
			_stow(s, f, 16, 13, "tent")
			_stow(s, f, 4, 6, "lightpost")
			_stow(s, f, 14, 5, "lightpost")
			_stow(s, f, 11, 4, "drum")
			_stow(s, f, 12, 5, "drum")
			for a: int in [7, 8, 12, 13]:
				put(s, spot(f, -3, a), "sand", side)
		"clinic":
			_stow(s, f, 14, 13, "tent")
			_stow(s, f, 11, 5, "cot")
			_stow(s, f, 13, 5, "cot")
		"faith":
			_stow(s, f, 5, 14, "shrine")
			for i in 4:
				_stow(s, f, 16 + (i / 2) * 2, 12 + (i % 2) * 2, "cross")
		_:
			_stow(s, f, 12, 7, "laundry")
			_stow(s, f, 14, 5, "tires")
	pile(s, spot(f, 7, 5), _stock(rng, kind), false)
	pile(s, spot(f, 7, 6), _stock(rng, kind), false)
	_clutter(s, rng, f, 1, 6)
	for c: Vector2i in s.things:
		if f["rect"].has_point(c) or c == f["box"]:
			s.things[c]["owner"] = 1


## 골목 끝의 더미에 난 구멍. 가운데 칸을 돌려줘요
static func _hole(s: Sector, rng: RandomNumberGenerator, f: Dictionary, deep: int, wide: int) -> Vector2i:
	var a := 4 + (int(f["wide"]) - wide) / 2 + rng.randi_range(-1, 1)
	for i in wide:
		for d: int in [deep, deep + (1 if deep == 0 else -1)]:
			var c := spot(f, d, a + i)
			if s.things.has(c) and s.things[c].has("under"):
				s.set_tile(c, s.things[c]["under"])
				s.things.erase(c)
	return spot(f, deep, a + wide / 2)


## 약탈자 소굴: 공장 골목이나 뒷골목을 막고 한쪽만 터 뒀어요. 철창과 빼앗은 물건 더미가 있어요
static func lay_lair(s: Sector, rng: RandomNumberGenerator, p: Dictionary) -> void:
	lay_block(s, rng, p, ["warehouse", "garage", "bar", "warehouse", "house"], ["heap_metal", "heap_metal", "heap_cart", "heap_fridge", "tires"])
	_hole(s, rng, p, 0, 3)
	put(s, p["mid"], "barrel")
	for c: Vector2i in p["cages"]:
		put(s, c, "cage")
	put(s, spot(p, -3, 5), "board", 1 if p["west"] else 0, {"word": "keepout", "text": _any(rng, LAIR_RULES)})
	_stow(s, p, 3, 11, "tent")
	_stow(s, p, 6, 11, "tent")
	_stow(s, p, 8, 5, "table")
	_stow(s, p, 4, 4, "tires")
	_stow(s, p, 5, 5, "drum")
	_stow(s, p, 10, 11, "drum")
	_stow(s, p, 9, 10, "cot")
	_clutter(s, rng, p, 2, 9)
	mess(s, rng, p["mid"], 4, 9)
	pile(s, p["stash"] + Vector2i(1, 0), Arsenal.add_loot({"can": rng.randi_range(4, 8), "water": 3, "soju": 2}, rng, "crate2"), false)
	pile(s, p["stash"] + Vector2i(1, 1), {"ammo:9mm": rng.randi_range(12, 30), "ammo:shell": rng.randi_range(4, 10), "part": rng.randi_range(1, 4), "fuel": 1, "bandage": 3}, false)
	if rng.randf() < 0.5:
		pile(s, p["stash"] + Vector2i(0, 1), {_any(rng, ["w:shotgun", "w:pistol", "w:rifle", "a:vest", "a:jacket"]): 1, "battery": 2, "scrap": rng.randi_range(3, 7)}, false)


## 지도에 없는 산장: 숲속의 외딴집. 두른 담도 없고, 텃밭과 빨랫줄과 우편함 노릇을 하는 팻말뿐이에요
static func lay_haven(s: Sector, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var o: Vector2i = p["rect"].position
	_clear(s, p["rect"].grow(-1))
	Buildings.build(s, rng, p["house"], "lodge", 0)
	put(s, p["mail"], "board", 0, {"word": "home", "text": "나무판에 연필로 쓴 글\n\n신발 털고 들어올 것.\n저녁은 해 지기 전에.\n정우 자리는 비워 둘 것."})
	for i in 6:
		put(s, o + Vector2i(2 + i % 2, 13 + i / 2), "patch")
	put(s, o + Vector2i(18, 14), "laundry", 0)
	put(s, o + Vector2i(9, 16), "pot")
	put(s, o + Vector2i(7, 14), "table", 0)
	put(s, o + Vector2i(19, 11), "bucket")
	for c: Vector2i in s.things:
		s.things[c]["owner"] = 1


## 여기를 막으면 옆 칸이 외톨이로 갇히는지
static func _corks(s: Sector, c: Vector2i) -> bool:
	for d in DIRS:
		if s.is_open(c + d) and not DIRS.any(func(k: Vector2i) -> bool: return k != -d and s.is_open(c + d + k)):
			return true
	return false


static func _stock(rng: RandomNumberGenerator, kind: String) -> Dictionary:
	return {"apt": {"water": 3, "can": rng.randi_range(2, 4)}, "army": {"ammo:rifle": rng.randi_range(8, 18), "ammo:9mm": 10}, "clinic": {"bandage": rng.randi_range(3, 5), "disinfect": 2},
		"farm": {"food": rng.randi_range(5, 8), "veg": 4, "seed_potato": 2, "wateringcan": 1}, "faith": {"candle": 3, "food": rng.randi_range(2, 4)}, "orphan": {"can": rng.randi_range(1, 2), "water": 1}}[kind]


## 도로에서 옆으로 u칸, 도로를 따라 v칸 간 자리. 서쪽 도로는 남북으로, 북쪽 도로는 동서로 나 있어요
static func _road(s: Sector, flags: int, u: int, v: int) -> Vector2i:
	return Vector2i(s.ox + u, s.oy + v) if flags & 1 else Vector2i(s.ox + v, s.oy + u)


static func _clear(s: Sector, r: Rect2i, t := ",") -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if s.has(Vector2i(x, y)) and "tR,".contains(s.tile_at(Vector2i(x, y))):
				s.set_tile(Vector2i(x, y), t)


## 골목을 막고 살던 마을. 한쪽 끝이 뚫렸어요. 구멍을 메우면 거점이 돼요.
static func lay_village(s: Sector, rng: RandomNumberGenerator, f: Dictionary) -> void:
	lay_block(s, rng, f, ["house", "house", "shop", "house"], ["heap_sofa", "heap_fridge", "heap_desk", "heap_boards", "heap_cart", "heap_metal"])
	var deep: int = f["deep"]
	var r: Rect2i = f["rect"]
	# 열린 문은 닫아 둬요. 안 그러면 집 안까지 한 마당이 돼서 거점으로 치기에 너무 넓어요
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var edge := false
			for d in DIRS:
				edge = edge or s.is_open(Vector2i(x, y) + d)
			if edge and s.tile_at(Vector2i(x, y)) == "o":
				s.set_tile(Vector2i(x, y), "d")
	# 무너진 쪽: 두세 칸이 비고, 둘레에 핏자국과 뜯긴 것들이 흩어져 있어요.
	var hole := _hole(s, rng, f, 0 if rng.randf() < 0.6 else deep - 1, rng.randi_range(2, 3))
	s.extra = {"facilities": {}, "traps": {}, "bhp": {}, "under": {}, "broken": {}, "left": -1.0}
	var made := 0
	for e: Array in [[3, 10, "P"], [4, 10, "P"], [5, 10, "P"], [6, 10, "P"], [8, 10, "D"], [10, 10, "D"], [9, 10, "D"], [7, 10, "D"]]:
		var c := spot(f, e[0], e[1])
		if _by_door(s, c) or _corks(s, c) or made >= 2 and e[2] == "D":
			continue
		made += int(e[2] == "D")
		_facility(s, c, Farm.BLANK.merged({"ready": rng.randi_range(0, 2)}, true) if e[2] == "P" else {"type": "D", "resident": "", "role": 0, "hungry": false})
	put(s, spot(f, 6, 7), "barrel")
	put(s, spot(f, 7, 8), "pot")
	_stow(s, f, 3, 5, "board", {"text": _any(rng, RULES) % someone(rng), "word": "count"})
	_stow(s, f, 5, 5, "table")
	_stow(s, f, 8, 4, "cot")
	_stow(s, f, 9, 5, "tent")
	pile(s, spot(f, 4, 6), {"food": rng.randi_range(3, 6), "plank": rng.randi_range(2, 5)}, false)
	pile(s, spot(f, 5, 6), {"bandage": rng.randi_range(1, 3), "scrap": rng.randi_range(2, 4), "ammo:9mm": rng.randi_range(4, 10)}, false)
	if rng.randf() < 0.5 + s.tier * 0.4:
		pile(s, spot(f, 10, 7), {"part": rng.randi_range(1, 3), "fuel": 1, _any(rng, ["w:hatchet", "w:pistol", "w:shotgun", "a:jacket"]): 1})
	_clutter(s, rng, f, 1, 12)
	mess(s, rng, hole, 3, 9)
	put(s, hole + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2)), "drag", rng.randi_range(0, 1))
	for i in rng.randi_range(9, 13):
		foe(s, spot(f, rng.randi_range(1, deep - 2), rng.randi_range(5, 10)), "walker" if rng.randf() < 0.85 else "brute")
	for i in 3:
		foe(s, hole + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-3, 3)))


static func _facility(s: Sector, c: Vector2i, f: Dictionary) -> void:
	if not s.is_open(c) or s.things.has(c):
		return
	s.extra["facilities"][c] = f
	s.extra["under"][c] = s.tile_at(c)
	s.set_tile(c, f["type"])


## 군 검문소: 콘크리트 방벽과 쇠문, 기관총 자리와 감시탑, 막사와 군용차. 앞의 큰길도 방호벽으로 좁혀 놓았어요.
static func lay_post(s: Sector, rng: RandomNumberGenerator, f: Dictionary) -> void:
	lay_block(s, rng, f, ["police", "warehouse", "garage", "shop", "convenience"], ["twall"], false)
	var side := 1 if f["west"] else 0          # 거리를 가로지르는 쪽
	var down := 1 - side                       # 거리를 따라가는 쪽
	s._paint.append([area(f, -8, 4, 53, 26), Sector.ASPHALT])
	s._paint.append([area(f, -8, 16, 52, 1), Sector.YELLOW_X if f["west"] else Sector.YELLOW_Y])
	for c: Vector2i in f["gate"]:
		if s.things.has(c):
			s.set_tile(c, s.things[c]["under"])
			s.things.erase(c)
		put(s, c, "igate", side)
	var row := func(deep: int, from: int, to: int, id: String, turn: int) -> void:
		for a in range(from, to + 1):
			put(s, spot(f, deep, a), id, turn)
	# 문 앞: 물건 두는 상자, 기관총 자리, 철조망과 철골
	put(s, f["box"], "offer")
	for a: int in [11, 22]:
		put(s, spot(f, -2, a), "nest", side)
		for d: int in [-1, 1]:
			put(s, spot(f, -2, a + d), "hesco", side)
			put(s, spot(f, -1, a + d), "hesco", down)
	row.call(-2, 5, 8, "hesco", side)
	row.call(-2, 25, 28, "hesco", side)
	row.call(-4, 4, 13, "wire", side)
	row.call(-4, 20, 29, "wire", side)
	for a: int in [5, 8, 11, 22, 25, 28]:
		put(s, spot(f, -6, a), "hedgehog")
	row.call(-6, 13, 14, "jersey", side)
	row.call(-6, 19, 20, "jersey", side)
	put(s, spot(f, -5, 13), "board", side, {"word": "check", "text": _any(rng, POST_SIGNS)})
	put(s, spot(f, -5, 20), "board", side, {"word": "shoot", "text": _any(rng, ORDERS)})
	put(s, spot(f, -3, 14), "cone")
	put(s, spot(f, -3, 19), "cone")
	mess(s, rng, spot(f, -5, 10), 4, 14)
	mess(s, rng, spot(f, -5, 23), 4, 14)
	put(s, spot(f, -5, 17), "drag", rng.randi_range(0, 1))
	# 큰길 위아래의 방호벽: 차는 천천히 꺾어야 지나가요
	for e: Array in [[2, 5], [31, 28]]:
		for d: int in [-11, -10]:
			if s.has(spot(f, d, e[0])):
				put(s, spot(f, d, e[0]), "jersey", side if f["west"] else 0)
		for d: int in [-9, -8]:
			put(s, spot(f, d, e[1]), "jersey", side if f["west"] else 0)
	# 방벽 바로 안쪽: 흙 방벽과 감시탑
	for a: int in [6, 27]:
		put(s, spot(f, 2, a), "mtower")
		put(s, spot(f, 39, a), "mtower")
	row.call(1, 7, 12, "hesco", side)
	row.call(1, 21, 26, "hesco", side)
	for a: int in [13, 20]:
		for d: int in [4, 21, 37]:
			put(s, spot(f, d, a), "lightpost")
	# 오른쪽 앞: 지휘소와 통신탑, 탄약
	put_big(s, area(f, 5, 23, 4, 3).position, "btent", down)
	put(s, spot(f, 5, 27), "mast")
	put(s, spot(f, 6, 21), "table", down)
	put(s, spot(f, 8, 21), "board", down, {"word": "count", "text": _any(rng, POST_BOARDS) % someone(rng)})
	for d: int in [11, 12, 13]:
		put(s, spot(f, d, 26), "crates", down)
		put(s, spot(f, d, 24), "crates", down)
	put(s, spot(f, 10, 27), "genset", down)
	row.call(9, 24, 27, "sand", side)
	for a: int in [8, 24]:
		put(s, spot(f, -8, a), "block", side)
	# 오른쪽 가운데: 격리 천막과 시신 가방
	put_big(s, area(f, 16, 23, 4, 3).position, "btent", down)
	for e: Array in [[21, 23], [21, 25]]:
		put(s, spot(f, e[0], e[1]), "cot", down)
	for e: Array in [[23, 24], [23, 26], [24, 25], [25, 24], [25, 26], [24, 27]]:
		put(s, spot(f, e[0], e[1]), "bodybag", side)
	# 뒤쪽: 막사 줄, 모닥불, 연료
	for a: int in [5, 9]:
		for d: int in [25, 30]:
			put_big(s, area(f, d, a, 4, 3).position, "btent", down)
	put_big(s, area(f, 35, 9, 4, 3).position, "btent", down)
	put(s, spot(f, 24, 14), "barrel")
	put(s, spot(f, 23, 18), "table", side)
	put(s, spot(f, 24, 19), "pot")
	for a in range(21, 25):
		put(s, spot(f, 38, a), "drum")
	put(s, spot(f, 38, 25), "bucket")
	put(s, spot(f, 36, 27), "crates", side)
	pile(s, spot(f, 12, 25), Arsenal.add_loot({"ammo:rifle": rng.randi_range(30, 60), "ammo:9mm": rng.randi_range(20, 50)}, rng, "crate2"), false)
	pile(s, spot(f, 14, 25), {"ammo:shell": rng.randi_range(8, 20), "ammo:rifle": rng.randi_range(20, 40), _any(rng, ["w:rifle", "a:vest", "a:helmet"]): 1}, false)
	pile(s, spot(f, 20, 27), {"bandage": rng.randi_range(4, 8), "disinfect": 2, "painkiller": 2}, false)
	pile(s, spot(f, 34, 6), {"can": rng.randi_range(6, 12), "water": 6, "fuel": 2}, false)
	# 세워 둔 군용차. 문 쪽을 보고 있어요
	var way := PI if f["west"] else -PI * 0.5
	for e: Array in [["tank", 8, 7], ["apc", 8, 11], ["armytruck", 14, 7], ["apc", 14, 11], ["jeep", 19, 7], ["jeep", 19, 11], ["armytruck", 31, 26]]:
		var was := s.vehicles.size()
		s._add_vehicle(rng, e[0], spot(f, e[1], e[2]), way, 0.12)
		if s.vehicles.size() > was:
			s.vehicles[-1]["fuel"] = float(s.vehicles[-1]["fuel"]) * 0.4
	s._add_vehicle(rng, "helicopter", spot(f, 31, 21), way + 0.4, 1.0)
	for c: Vector2i in s.things:
		if f["rect"].grow_side(SIDE_LEFT if f["west"] else SIDE_TOP, 7).has_point(c) and not THINGS[s.things[c]["id"]].has("flat"):
			s.things[c]["owner"] = 1


const POST_SIGNS: Array[String] = [
	"흰 글씨로 쓴 군 표지판\n\n정지. 엔진을 끌 것.\n한 사람씩 걸어서 문 앞으로.\n무기는 집어넣고 손이 보이게 할 것.\n\n물린 사람은 스스로 말할 것.\n숨기면 그 자리에서 사살함.",
	"흰 글씨로 쓴 군 표지판\n\n여기부터 통제 구역.\n검문을 받은 사람만 들어올 수 있음.\n\n구호품은 문 앞 상자로.\n해가 진 뒤에 움직이는 것은 모두 쏨.",
]
const POST_BOARDS: Array[String] = [
	"지휘소 앞 상황판\n\n총원 41. 현재원은 지웠다 다시 쓴 자국이 겹쳐 있다.\n본대 교신: 없음 (19일째)\n\n맨 아래에 작게\n\"%s 병장, 복귀하면 바로 보고할 것.\"",
	"지휘소 앞 상황판\n\n1. 도시에서 나오는 사람: 체온 확인 후 통과\n2. 체온 38도 이상: 격리 천막\n3. 격리 천막에서 못 나온 사람: %s 상병이 이름을 적을 것\n\n4번은 까맣게 칠해져 있다.",
]


## 도시에서 나가는 길에 늘어선 차들. 기름이 떨어져 버리고 간 것이라 트렁크에 짐이 남아 있어요.
static func _jam(s: Sector, rng: RandomNumberGenerator, flags: int) -> void:
	var way := PI * 0.5 if flags & 1 else 0.0
	var v := rng.randi_range(4, 7)
	while v < 60:
		for lane in 2:
			if rng.randf() < 0.14:
				continue
			var c := _road(s, flags, lane * 2, v + rng.randi_range(-1, 1))
			var was := s.vehicles.size()
			var type: String = _any(rng, ["car", "car", "suv", "suv", "van", "compact", "pickup", "taxi", "camper", "bus" if lane == 0 else "car"])
			s._add_vehicle(rng, type, c, way + (0.0 if rng.randf() < 0.75 else rng.randf_range(-0.22, 0.22)), 0.0, Vector2(-0.1 + lane * 0.2, 0.0) if flags & 1 else Vector2(0.0, -0.1 + lane * 0.2))
			if s.vehicles.size() > was:
				var car: Dictionary = s.vehicles[-1]
				car["fuel"] = 0.0 if rng.randf() < 0.85 else 1.0
				car["hp"] = float(car["hp"]) * 0.45
				car["cargo"] = trunk(rng, s.tier)
		v += rng.randi_range(5, 6)
	# 문을 열어 둔 채 흩어진 짐과, 걸어서 떠난 사람들의 흔적
	for i in rng.randi_range(4, 7):
		var c := _road(s, flags, rng.randi_range(3, 6), rng.randi_range(6, 58))
		if rng.randf() < 0.5:
			pile(s, c, trunk(rng, s.tier))
		else:
			mess(s, rng, c, 1, 3)
	put(s, _road(s, flags, 4, rng.randi_range(10, 50)), "cross", 0, {"text": "나무를 묶어 만든 십자가\n\n%s\n여기까지 같이 왔다." % someone(rng)})
	put(s, _road(s, flags, 4, rng.randi_range(28, 34)), "note", 0, {"text": "차 앞 유리에 끼워 둔 쪽지\n\n%s에게.\n기름이 다 떨어져서 걷기로 했어.\n앞쪽은 군인들이 막았대. 숲을 돌아서 갈게.\n이 쪽지를 보면 차에서 기다리지 마." % someone(rng)})
	for i in rng.randi_range(6, 10):
		foe(s, _road(s, flags, rng.randi_range(3, 7), rng.randi_range(4, 60)))


## 피난 가던 사람의 트렁크
static func trunk(rng: RandomNumberGenerator, far: float) -> Dictionary:
	var out := {}
	if rng.randf() < 0.3:
		return out
	for i in rng.randi_range(1, 3):
		var k: String = _any(rng, ["food", "food", "food", "bandage", "scrap", "plank", "fuel", "part", "wool", "ammo:9mm"])
		out[k] = out.get(k, 0) + (rng.randi_range(3, 8) if k.begins_with("ammo") else rng.randi_range(1, 2))
	if rng.randf() < 0.1 + far * 0.1:
		out[_any(rng, ["w:club", "w:hatchet", "w:knife", "w:pistol", "a:jacket", "a:hikebag"])] = 1
	return out


const HOME_SIGN := "크레파스로 칠한 팻말\n\n햇살 보육원\n\n아이들이 있어요.\n쏘지 말아 주세요. 소리도 지르지 말아 주세요.\n\n(아래에 삐뚤빼뚤한 글씨로)\n먹을거 두고가면 그림 그려드림"
const KID_RULES := "우리 집 약속\n\n하나. 해가 지면 말은 귓속말로만.\n둘. 큰 아이가 작은 아이 손을 잡는다.\n셋. 배고프다는 말은 하루에 한 번만.\n넷. 우는 건 괜찮다. 대신 이불 속에서.\n\n오늘 당번: %s"
const KEEP_OUT: Array[String] = [
	"판자에 붉은 글씨\n\n여기서부터는 우리 땅.\n더 오면 쏜다.\n\n(아래에 작은 글씨로)\n줄 것이 있으면 상자에 두고 물러날 것.",
	"함석판에 페인트\n\n멈춰.\n손 보이게 해.\n우리는 한 번만 말한다.\n\n물건은 상자에.",
	"큼직하게 쓴 팻말\n\n사람 있음. 빈자리 없음.\n\n그 밑에 다른 글씨체로\n\"미안합니다. 저희도 살아야 해서요.\"",
]

# ---------------------------------------------------------------- 동네 곳곳의 작은 흔적 (건물이 다 선 뒤에)

## 구역마다 몇 군데씩: 막은 골목, 마지막 집, 옥상 천막, 글씨와 화살표, 벽보와 추모 자리, 싸운 자리
static func sprinkle(s: Sector, rng: RandomNumberGenerator, site: String) -> void:
	if s.kind == Region.WILD:
		if s.built and site == "" and rng.randf() < 0.4:
			_last_home(s, rng)
		return
	if site == "shelter":
		_shelter(s, rng)
	var town := s.kind == Region.START or s.kind == Region.SETTLE
	var busy := s.kind == Region.COM or s.kind == Region.DOWN
	_alleys(s, rng, rng.randi_range(2, 4) if busy else rng.randi_range(1, 2))
	if rng.randf() < (0.3 if town else 0.55):
		_last_home(s, rng)
	if rng.randf() < (0.4 if busy else 0.12):
		_roof_camp(s, rng)
	if rng.randf() < 0.3:
		_trail(s, rng)
	for i in rng.randi_range(1, 2):
		_fight(s, rng)
	if rng.randf() < 0.22:
		_mourning(s, rng)
	_writing(s, rng, rng.randi_range(3, 6))


## 건물 사이의 좁은 길을 가로지르는 더미. 셋 중 둘은 벌써 한쪽이 뚫려 있어요.
static func _alleys(s: Sector, rng: RandomNumberGenerator, want: int) -> void:
	var spots: Array[Array] = []      # [첫 칸, 폭, 동서로 놓이는지]
	for turn in 2:
		var along := Vector2i(1, 0) if turn == 0 else Vector2i(0, 1)
		var way := Vector2i(along.y, along.x)
		for a in range(3, 61):
			var run := 0
			for b in range(3, 62):
				var c := Vector2i(s.ox, s.oy) + along * b + way * a
				if s.is_open(c) and s.is_open(c + way) and s.is_open(c - way) and s.is_open(c + way * 2) and s.is_open(c - way * 2):
					run += 1
					continue
				if run >= 1 and run <= 5 and s.roof_of(c) > 0 and s.roof_of(c - along * (run + 1)) > 0 and "w#fu".contains(s.tile_at(c)) and "w#fu".contains(s.tile_at(c - along * (run + 1))):
					spots.append([c - along * run, run, turn])
				run = 0
	var made: Array[Vector2i] = []
	for i in 60:
		if want <= 0 or spots.is_empty():
			return
		var e: Array = _any(rng, spots)
		var at: Vector2i = e[0]
		var close := false
		for m in made:
			close = close or (m - at).length() < 12.0
		if close:
			continue
		made.append(at)
		want -= 1
		_block_way(s, rng, at, e[1], e[2])


static func _block_way(s: Sector, rng: RandomNumberGenerator, at: Vector2i, wide: int, turn: int) -> void:
	var along := Vector2i(1, 0) if turn == 0 else Vector2i(0, 1)
	var hole := -1
	if wide >= 4 or rng.randf() < 0.62:
		hole = rng.randi_range(0, wide - 1)
	for i in wide:
		if i == hole or (wide >= 4 and i == hole + 1):
			continue
		put(s, at + along * i, _any(rng, HEAPS), turn)
	if hole >= 0:
		var c := at + along * hole
		mess(s, rng, c, 2, 4, rng.randf() < 0.5)
		if rng.randf() < 0.4:
			pile(s, c + Vector2i(along.y, along.x) * (1 if rng.randf() < 0.5 else -1) * 2, {"plank": rng.randi_range(1, 3)})
		if rng.randf() < 0.35:
			foe(s, c)


## 창문을 막고 버틴 집. 문 안쪽에 가구를 쌓아 뒀고, 집주인은 아직 안에 있어요.
static func _last_home(s: Sector, rng: RandomNumberGenerator) -> void:
	var homes: Array[Dictionary] = []
	for b in s.buildings:
		if b["type"] in ["house", "lodge", "shop", "convenience", "grocer", "cafe", "restaurant"] and int(b["w"]) * int(b["h"]) <= 150 and not s.sealed(Vector2i(int(b["x"]), int(b["y"]))):
			homes.append(b)
	if homes.is_empty():
		return
	var b: Dictionary = _any(rng, homes)
	var r := Buildings.rect_of(b)
	var floor_cells: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			var t := s.tile_at(c)
			if edge and "do".contains(t):
				# 문은 닫혀 있고, 안쪽에 더미가 기대어 있어요 (이웃 건물과 이어진 뒷문은 그대로 둬요)
				for d in DIRS:
					if s.is_open(c - d) and r.has_point(c + d):
						s.set_tile(c, "d")
						if s.tile_at(c + d) == "f":
							put(s, c + d, _any(rng, HEAPS), 0 if d.x == 0 else 1)
				continue
			if t == "f":
				floor_cells.append(c)
			if edge:
				for side in 2:
					if not s.walled(c, 1 if side == 0 else 3) or r.has_point(c + WorldMap.DIRS[1 if side == 0 else 3]):
						continue
					# 창문이 그려지는 칸에만 (iso_view.gd의 _block_art와 같은 셈이에요)
					var phase := x - r.position.x if side == 0 else r.end.y - 1 - y
					if not b["type"] in ["house", "lodge", "hovel"]:
						phase = Region._hash(x, y) if side == 0 else Region._hash(y, x)
					if phase & 1 == 0:
						on_wall(s, c + (Vector2i(0, 1) if side == 0 else Vector2i(1, 0)), side, "nailed", 1, {"n": rng.randi_range(0, 2), "z": 40})
	floor_cells = floor_cells.filter(func(c: Vector2i) -> bool: return s.tile_at(c) == "f")
	if floor_cells.size() < 4:
		return
	Places._shuffle(rng, floor_cells)
	var who := someone(rng)
	foe(s, floor_cells[0])
	put(s, floor_cells[1], "note", 0, {"text": _any(rng, DIARIES) % who})
	pile(s, floor_cells[2], {"food": rng.randi_range(2, 5), "bandage": rng.randi_range(0, 2) + 1})
	put(s, floor_cells[3], "blood", 0, {"n": rng.randi_range(0, 3)})
	# 문 옆 벽의 글씨
	for i in 12:
		var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), r.end.y) if rng.randf() < 0.5 else Vector2i(r.end.x, rng.randi_range(r.position.y, r.end.y - 1))
		if spray(s, rng, c, 0 if c.y == r.end.y else 1, _any(rng, ["alive", "inside", "keepout", "dontopen", "count", "help"])):
			break


## 옥상의 천막, 빗물통, 바닥에 크게 쓴 글씨. 헬기는 오지 않았어요.
static func _roof_camp(s: Sector, rng: RandomNumberGenerator) -> void:
	var all: Array[Dictionary] = []
	for b in s.buildings:
		if b.get("st", false) and b["type"] != "castle" and int(b["roof"]) >= 2 and int(b["roof"]) <= 7 and mini(b["w"], b["h"]) >= 7 and Buildings.stair_up(b, int(b["roof"]) - 1).x >= 0:
			all.append(b)
	if all.is_empty():
		return
	var b: Dictionary = _any(rng, all)
	var r := Buildings.rect_of(b).grow(-1)
	var used := {Buildings.stair_up(b, int(b["roof"]) - 1): true}
	for d in DIRS:
		used[Buildings.stair_up(b, int(b["roof"]) - 1) + d] = true
	for k: Vector3i in s.loot:
		used[Vector2i(k.x, k.y)] = true
	var word: String = _any(rng, ["sos", "help", "sos", "alive"])
	var size := Vector2i(5, 3) if word == "sos" else Vector2i(6, 2)
	size = Vector2i(mini(size.x, r.size.x), size.y)
	var o := r.end - size
	for y in range(o.y, r.end.y):
		for x in range(o.x, r.end.x):
			if used.has(Vector2i(x, y)):
				return
			used[Vector2i(x, y)] = true
	s.tops[o] = {"id": "paint", "word": word, "w": size.x, "h": size.y}
	for e: Array in [["tent", Vector2i(3, 2)], ["bucket", Vector2i(4, 1)], ["bucket", Vector2i(4, 0)], ["pot", Vector2i(2, 3)], ["cot", Vector2i(5, 2)], ["heap_boards", Vector2i(0, 4)]]:
		var c: Vector2i = r.position + e[1]
		if used.has(c) or not r.has_point(c):
			continue
		if e[0] == "tent":
			var free := true
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, -1)]:
				free = free and not used.has(c + d) and r.has_point(c + d)
			if not free:
				continue
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, -1)]:
				used[c + d] = true
				s.tops[c + d] = {"id": "part", "of": [c.x, c.y]}
		used[c] = true
		s.tops[c] = {"id": e[0], "rot": 0}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if not used.has(c) and not s.loot.has(Vector3i(x, y, b["roof"])):
				s.loot[Vector3i(x, y, b["roof"])] = {"items": {"food": rng.randi_range(1, 3), "bandage": rng.randi_range(1, 2), "drop": 1}, "searched": false}
				used[c] = true
				for d in DIRS:
					if not used.has(c + d) and r.has_point(c + d):
						s.tops[c + d] = {"id": "note", "text": _any(rng, ROOF_NOTES) % someone(rng)}
						return


## 화살표를 따라가면 숨겨 둔 물자가 나와요. 가끔은 함정이에요.
static func _trail(s: Sector, rng: RandomNumberGenerator) -> void:
	var nooks: Array[Vector2i] = []
	for ly in range(8, 60):
		for lx in range(8, 60):
			var c := Vector2i(s.ox + lx, s.oy + ly)
			if s.is_open(c) and not s.things.has(c) and not s.sealed(c):
				var shut := 0
				for d in DIRS:
					shut += int(not s.is_open(c + d))
				if shut >= 2 and shut < 4 and s.roof_of(c + Vector2i.UP) + s.roof_of(c + Vector2i.LEFT) > 0:
					nooks.append(c)
	if nooks.is_empty():
		return
	var cache: Vector2i = _any(rng, nooks)
	# 숨긴 자리에서부터 번져 나가서, 서른 칸쯤 떨어진 곳에서 시작해요.
	var came := {cache: cache}
	var far := {cache: 0}
	var queue: Array[Vector2i] = [cache]
	var ends: Array[Vector2i] = []
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		if far[c] >= 28:
			ends.append(c)
			if far[c] >= 40:
				continue
		for d in DIRS:
			if not came.has(c + d) and s.is_open(c + d):
				came[c + d] = c
				far[c + d] = far[c] + 1
				queue.append(c + d)
	if ends.is_empty():
		return
	var path: Array[Vector2i] = [_any(rng, ends)]
	while path[-1] != cache:
		path.append(came[path[-1]])
	var tint := rng.randi_range(0, 3)
	var made: Array[Vector2i] = []
	var i := 0
	while i < path.size() - 3:
		var way := path[mini(i + 6, path.size() - 1)] - path[i]
		var done := false
		# 길에서 네 칸 안에 있는 벽에, 가는 쪽과 맞는 화살표를
		for reach in 5:
			if done:
				break
			if absi(way.x) >= absi(way.y):
				done = spray(s, rng, path[i] - Vector2i(0, reach), 0, "arrow" if way.x > 0 else "arrowback", tint)
			else:
				done = spray(s, rng, path[i] - Vector2i(reach, 0), 1, "arrow" if way.y < 0 else "arrowback", tint)
			if done:
				made.append(path[i] - (Vector2i(0, reach) if absi(way.x) >= absi(way.y) else Vector2i(reach, 0)))
		i += 7 if done else 2
	if made.size() < 2:
		for c in made:
			s.things.erase(c)
		return
	if rng.randf() < 0.22:
		# 따라온 사람을 노린 자리
		pile(s, cache, {"plank": 1})
		mess(s, rng, cache, 2, 5, false)
		for k in 4:
			foe(s, cache + DIRS[k])
	else:
		pile(s, cache, {"food": rng.randi_range(3, 6), "bandage": rng.randi_range(2, 4), "ammo:9mm": rng.randi_range(6, 14), _any(rng, ["part", "fuel", "scrap"]): rng.randi_range(1, 2)})


static func _fight(s: Sector, rng: RandomNumberGenerator) -> void:
	for i in 40:
		var c := Vector2i(s.ox + rng.randi_range(4, 59), s.oy + rng.randi_range(4, 59))
		if not s.is_open(c) or not s.is_open(c + Vector2i(2, 0)) or not s.is_open(c + Vector2i(0, 2)) or Vector2(c - s.start_cell).length() < 8.0:
			continue
		var shots := rng.randf() < 0.6
		put(s, c, "drag", rng.randi_range(0, 1))
		mess(s, rng, c, 2, rng.randi_range(4, 8), shots)
		if rng.randf() < 0.6:
			var got := {"bandage": 1} if rng.randf() < 0.5 else {"food": 1}
			if shots:
				got["ammo:9mm"] = rng.randi_range(2, 7)
			if rng.randf() < 0.07 + s.tier * 0.1:
				got[_any(rng, ["w:pistol", "w:pistol", "w:shotgun", "w:hatchet"])] = 1
			pile(s, c + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-3, 3)), got)
		return


## 촛불과 꽃, 사진. 둘레의 벽에는 사람을 찾는 벽보가 줄지어 붙어 있어요.
static func _mourning(s: Sector, rng: RandomNumberGenerator) -> void:
	var all := walls(s)
	for i in 30:
		if all.is_empty():
			return
		var e: Array = _any(rng, all)
		var c: Vector2i = e[0]
		var along := Vector2i(1, 0) if e[1] == 0 else Vector2i(0, 1)
		var n := 0
		var seen := {}
		for k in range(-3, 4):
			if k != 0 and on_wall(s, c + along * k, e[1], "paper", 1, missing(rng, seen)):
				n += 1
		if n < 3:
			continue
		put(s, c, "shrine", 0, {"text": "촛불과 시든 꽃\n\n사진 여러 장이 비에 젖어 말려 있다.\n그 가운데 하나에 적힌 글: \"%s, 보고 싶다.\"" % someone(rng)})
		return


## 사람을 찾는 벽보 한 장. 나이대에 맞는 사진이 붙어요. seen = 이 벽에 이미 붙은 사진들
static func missing(rng: RandomNumberGenerator, seen := {}) -> Dictionary:
	var age := rng.randi_range(6, 71)
	var photo := ""
	for i in 8:
		photo = "miss_%d_%d" % [0 if age < 13 else (1 if age < 36 else (2 if age < 58 else 3)), rng.randi_range(0, FACES - 1)]
		if not seen.has(photo):
			break
		age = rng.randi_range(6, 71)
	seen[photo] = true
	return {"n": rng.randi_range(0, 2), "art": photo, "text": poster(rng, age), "z": rng.randi_range(19, 31)}


static func poster(rng: RandomNumberGenerator, age: int) -> String:
	var who := someone(rng)
	var worn: String = _any(rng, WEARING)
	if worn == "교복 차림" and (age < 13 or age > 18) or worn == "작업복, 턱수염" and age < 25:
		worn = WEARING[0]
	return "찾습니다\n\n%s, %d살\n%s\n마지막으로 본 곳: %s\n%s" % [who, age, worn, _any(rng, LAST_SEEN), _any(rng, PLEAS)]


## 그 일이 있기 전부터 붙어 있던 전단들. 차례는 fly_* 그림과 같아요 (tools/art/shops.py)
const FACES := 7
const FLYERS: Array[String] = [
	"강아지를 찾습니다\n\n이름은 보리. 겁이 많고 사람을 잘 따른다.\n붉은 목줄을 했다.",
	"고양이를 찾습니다\n\n창문으로 나가서 사흘째 안 들어온다.\n참치 냄새를 맡으면 나온다.",
	"원룸\n\n보증금 없음. 바로 입주.\n누가 밑에 적었다: 창문 튼튼함?",
	"수학 과외\n\n중학생, 고등학생. 첫 수업은 무료.\n번호표가 세 장 뜯겨 나갔다.",
	"골목 음악회\n\n토요일 저녁, 비가 오면 쉽니다.\n그 토요일은 오지 않았다.",
	"헌혈하세요\n\n피가 모자랍니다.\n날짜는 모두가 아프기 시작한 그 주다.",
	"차 삽니다\n\n폐차도 됩니다. 어디든 갑니다.",
	"연극 마지막 등대지기\n\n소극장 봄. 마지막 공연이라고 적혀 있다.",
	"나눔 장터\n\n안 쓰는 물건을 가져오세요.\n사과와 잼도 있습니다.",
	"영화 복도 끝\n\n불을 끄지 마라.",
	"포장이사\n\n당일 이사, 사다리차 있음.\n떠나려던 사람이 많았는지 번호가 다 뜯겼다.",
	"구의원 후보 2번\n\n한결같이 곁에 있겠습니다.\n누가 얼굴 옆에 적었다: 지금 어디 있나?",
	"손 씻기\n\n비누로 삼십 초. 열이 나면 집에 머무르세요.",
	"파마 반값\n\n새로 연 미용실. 개업 첫 주만.",
]


static func flyer(rng: RandomNumberGenerator) -> Dictionary:
	var i := rng.randi_range(0, FLYERS.size() - 1)
	return {"n": 3, "art": "fly_%d" % i, "text": FLYERS[i], "z": rng.randi_range(19, 31)}


static func _writing(s: Sector, rng: RandomNumberGenerator, want: int) -> void:
	var all := walls(s)
	if all.is_empty():
		return
	for i in 80:
		if want <= 0:
			return
		var e: Array = _any(rng, all)
		var c: Vector2i = e[0]
		var crowd := false
		for near: Vector2i in s.things:
			if s.things[near]["id"] == "word" and (near - c).length() < 9.0:
				crowd = true
		if crowd:
			continue
		if rng.randf() < 0.3:
			if on_wall(s, c, e[1], "paper", 1, missing(rng) if rng.randf() < 0.45 else flyer(rng)):
				want -= 1
				# 전단은 붙은 자리에 또 붙어요
				var along := Vector2i(1, 0) if e[1] == 0 else Vector2i(0, 1)
				if rng.randf() < 0.4:
					on_wall(s, c + along, e[1], "paper", 1, flyer(rng))
		elif rng.randf() < 0.12:
			if on_wall(s, c, e[1], "paper", 1, {"n": 4, "text": _any(rng, ORDERS), "z": 26}):
				want -= 1
		elif spray(s, rng, c, e[1], _any(rng, ["nowater", "nofood", "dead", "keepout", "sorry", "gone", "dontopen", "sick", "over", "wait", "look", "safe", "liars", "home", "cross", "cross", "tally"])):
			want -= 1


## 학교 체육관이나 병원 마당의 대피소. 밖에서 문을 막아 잠갔고, 안에는 그때 그 사람들이 있어요.
static func _shelter(s: Sector, rng: RandomNumberGenerator) -> void:
	var o := Vector2i(s.ox, s.oy)
	var school := s.place == "school"
	# 마당의 천막 줄
	var yard: Rect2i = Rect2i(o + Vector2i(31, 29), Vector2i(20, 18)) if school else Rect2i(o + Vector2i(24, 45), Vector2i(22, 13))
	for y in range(yard.position.y, yard.end.y - 2, 5):
		for x in range(yard.position.x, yard.end.x - 2, 5):
			if rng.randf() < 0.75:
				put_big(s, Vector2i(x, y), "tent", 0 if rng.randf() < 0.8 else 1)
			else:
				put(s, Vector2i(x, y), "cot", 0)
				put(s, Vector2i(x, y + 2), "cot", 0)
	put(s, yard.position + Vector2i(-2, 3), "board", 1, {"text": ORDERS[0], "word": "shelter"})
	put(s, yard.position + Vector2i(-2, 6), "table", 1)
	put(s, yard.position + Vector2i(-2, 8), "lightpost")
	mess(s, rng, yard.get_center(), 8, 14, false)
	for i in 6:
		foe(s, yard.position + Vector2i(rng.randi_range(0, yard.size.x - 1), rng.randi_range(0, yard.size.y - 1)))
	pile(s, yard.position + Vector2i(-2, 7), {"bandage": rng.randi_range(2, 5), "food": rng.randi_range(1, 3)}, false)
	# 문을 막아 버린 곳
	var hall := {}
	for b in s.buildings:
		if b["type"] == ("gym" if school else "hospital") and (hall.is_empty() or int(b["w"]) * int(b["h"]) < int(hall["w"]) * int(hall["h"])):
			hall = b
	if hall.is_empty():
		return
	var r := Buildings.rect_of(hall)
	var inside: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			if edge and "do".contains(s.tile_at(c)):
				s.set_tile(c, "d")
				for d in DIRS:
					if s.is_open(c + d) and not r.has_point(c + d):
						put(s, c + d, _any(rng, HEAPS), 0 if d.x == 0 else 1)
						# 문 바로 옆 벽의 경고
						for k: int in [3, -3, 4, -4]:
							if (d.y > 0 and spray(s, rng, c + d + Vector2i(k, 0), 0, "dead" if absi(k) == 3 else "dontopen", 0)) or (d.x > 0 and spray(s, rng, c + d + Vector2i(0, k), 1, "dontopen", 0)):
								break
			elif s.tile_at(c) == "f":
				inside.append(c)
	Places._shuffle(rng, inside)
	var beds := 0
	for c in inside:
		if beds < 9 and Buildings._still_joined(s, c) and put(s, c, "cot", rng.randi_range(0, 1)):
			beds += 1
	inside = inside.filter(func(c: Vector2i) -> bool: return s.tile_at(c) == "f")
	for i in mini(inside.size(), rng.randi_range(10, 14)):
		foe(s, inside[i])
	if inside.size() > 20:
		pile(s, inside[15], {"food": rng.randi_range(6, 10), "bandage": rng.randi_range(4, 7)}, false)
		pile(s, inside[16], Arsenal.add_loot({"ammo:9mm": rng.randi_range(8, 16), "fuel": 1, "part": 2}, rng, "crate1"), false)
		put(s, inside[17], "note", 0, {"text": "출석부 뒷장에 쓴 글\n\n기침하던 사람들이 밤사이 일어났다.\n선생님들이 밖에서 문을 막기로 했다.\n안에 아직 스물세 명이 있다.\n우리도 안다. 막으라고 한 건 우리다.\n\n%s" % someone(rng)})


# ---------------------------------------------------------------- 글

const RULES: Array[String] = [
	"마을 규칙\n\n하나. 해가 지면 문을 잠근다.\n둘. 물린 사람은 숨기지 않는다.\n셋. 먹을 것은 똑같이 나눈다.\n\n(그 아래 다른 글씨로) 둘째를 어긴 사람이 있다. %s",
	"보초 순서\n\n월요일 %s\n화요일 (지워짐)\n수요일 (지워짐)\n목요일 (지워짐)\n\n맨 아래: 이제 잘 사람이 없다.",
	"우리 마을\n\n처음 온 날 서른한 명.\n지금 열두 명.\n서쪽 벽이 약하다. 내일 꼭 고칠 것. %s",
]
const ORDERS: Array[String] = [
	"대피 안내\n\n가까운 학교나 병원으로 모이십시오.\n짐은 한 사람에 하나만 허락됩니다.\n열이 있거나 물린 사람은 반드시 알리십시오.\n구조 헬기는 이틀 안에 도착합니다.",
	"통행 금지\n\n이 앞은 군이 통제합니다.\n차에서 내리지 마십시오.\n검사를 거부하면 발포합니다.",
	"검문 지침 (손으로 고침)\n\n통과: 열이 없는 사람\n격리: 열이 있는 사람\n\n(볼펜으로) 이제 구분하지 않는다. 아무도 통과시키지 말 것.",
]
const DIARIES: Array[String] = [
	"%s의 일기\n\n1일째. 텔레비전에서 집에 있으라고 했다. 창문을 막았다.\n4일째. 윗집 발소리가 멈췄다. 물을 욕조에 받아 뒀다.\n9일째. 누가 문을 두드렸다. 열지 않았다. 아는 목소리였다.\n12일째. 팔이 가렵다. 긁힌 것뿐이다.",
	"벽에서 뜯은 달력 뒷장\n\n통조림 여섯 개. 하루에 반 개씩.\n밖에 나간 아내가 사흘째 안 온다.\n돌아오면 문을 열어 줘야 하니까 여기 있을 거다.\n\n%s",
	"공책 한 쪽\n\n이걸 읽는 사람에게. 나는 %s.\n냄비 밑에 먹을 것이 조금 있어요.\n나는 이제 못 먹으니까 가져가요.\n대신 나를 보면 망설이지 말아 줘요.",
	"구겨진 종이\n\n아이는 옆방에 있다. 조용해졌다.\n문 앞에 소파를 밀어 놨다.\n나는 %s. 좋은 부모이고 싶었다.",
	"영수증 뒷면\n\n가게 물건은 다 나눠 줬다. 착한 일을 하면 돌아올 줄 알았다.\n어제 그 사람들이 칼을 들고 다시 왔다.\n문을 막았다. 피가 안 멎는다. %s",
]
const ROOF_NOTES: Array[String] = [
	"천으로 감싼 수첩\n\n헬기가 두 번 지나갔다. 둘 다 못 봤다.\n글씨를 더 크게 썼다.\n비가 와서 물은 넉넉하다. 먹을 것이 없다.\n옆 건물까지 널빤지를 걸쳐 보기로 했다.\n\n%s",
	"젖은 종이\n\n계단은 막았다. 놈들은 문을 못 연다.\n여기서 보면 도시가 조용해서 예쁘다.\n아홉 밤을 셌다. %s",
]
const WEARING: Array[String] = ["회색 후드티, 왼손에 흉터", "노란 비옷", "빨간 배낭을 멤", "교복 차림", "안경, 검은 외투", "꽃무늬 원피스", "작업복, 턱수염", "파란 모자, 말이 느림"]
const LAST_SEEN: Array[String] = ["버스 터미널", "시민 병원 앞", "초등학교 체육관", "강변 다리", "지하철역 3번 출구", "큰길 검문소", "시장 골목"]
const PLEAS: Array[String] = ["보신 분은 이 벽에 적어 주세요.", "우리는 북쪽으로 갑니다. 꼭 따라와.", "집 열쇠는 늘 두던 곳에 있다.", "엄마가 기다린다.", "살아만 있어 줘."]
