class_name Art
extends RefCounted
## 그림 한 장(assets/art/atlas.png)과 그 안의 자리표(atlas.json).
## 그림은 tools/art의 도구로 만들어요. 그림이 없거나 on이 false면 iso_view.gd가 예전처럼 도형으로 그려요.

static var on := true                 # F6으로 새 그림과 예전 그림을 바꿔 봐요
static var tex: Texture2D
static var _at := {}                  # 이름 → [무늬 자리(0~1), 무늬 크기(0~1), 크기, 기준점, 게임의 1픽셀이 무늬 좌표로 얼마인지]
static var _lit := {}             # 벽 그림 -> 유리 자리 (tools/art/lit_windows.py)
static var _people := {}              # 누구 → 동작 → [방향 * 장수 + 장] → 겹칠 조각들
static var _tried := false
static var _px := Vector2.ONE         # 그림의 점 하나가 무늬 좌표로 얼마인지
static var beasts: Texture2D           # 짐승 그림 (animals.png). 무늬 자리의 x에 2를 더해서 구분해요 (iso_view.gd의 셰이더)
static var _second := {}               # "누구/동작" → 짐승 그림 쪽에 있는 것
static var _px2 := Vector2.ONE
static var turns: Texture2D            # 8방향의 사이 방향 그림 (turns.png). 무늬 자리의 x에 4를 더해요
static var _third := {}                # "누구/동작" → 온전한 방향도 turns.png에 있는 것
static var _halves := {}               # 누구 → 동작 → 사이 방향의 장들
static var _px3 := Vector2.ONE
static var plant: Texture2D            # 공장 기계 그림 (plant.png). 무늬 자리의 x에 6을 더해요
static var base: Texture2D             # 군부대의 큰 물건들 (base.png). x에 14를 더해요
static var harbor: Texture2D           # 항구와 해군기지의 배와 크레인 (harbor.png). x에 18을 더해요
static var sight: Texture2D            # 시계탑과 절과 학교의 큰 물건들 (sight.png). x에 20을 더해요
static var civil: Texture2D            # 주유소와 시청 같은 도시 시설의 물건들 (civil.png). x에 22를 더해요
static var mark: Texture2D             # 도시마다의 커다란 랜드마크 (mark.png). x에 24를 더해요
static var armed: Texture2D            # 새 근접 무기와 차에 덧댄 것들 (armed.png). x에 26을 더해요
static var own: Texture2D              # 손으로 지은 것들 (own.png). x에 28을 더해요
static var words: Texture2D            # 간판과 표지판의 영어판 (sign_en.png). x에 30을 더해요. 영어로 둘 때만 써요
static var _english := {}              # 이름 → 영어판
static var _korean := {}               # 이름 → 갈아 끼운 동안 치워 둔 원래 그림
static var _held := {}                 # "누구" → armed.png에 있는 것
static var _folk := {}                 # "누구/동작" → atlas.png의 밑에 새로 모은 산 사람들 (folk.py)
static var _mane := {}                 # "누구/동작" → 나중에 더한 머리 모양, 모자, 뒤지는 자세들. turns.png의 밑에 모았어요 (mane.py)
static var _px4 := Vector2.ONE
static var street: Texture2D           # 도시마다 다른 길거리 (street.png). x에 16을 더해요
static var air: Texture2D              # 공항의 비행기와 시설 (air.png). x에 12를 더해요
static var ride: Texture2D             # 움직이는 놀이기구와 전구 (ride.png). 무늬 자리의 x에 10을 더해요
static var town: Texture2D             # 도시마다 다른 벽과 명물 (town.png). 무늬 자리의 x에 8을 더해요
static var _signs := {}               # 가게 종류 → 간판이 몇 가지인지


static func ready() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists("res://assets/art/atlas.png") and FileAccess.file_exists("res://assets/art/atlas.json"):
			tex = load("res://assets/art/atlas.png")
			_px = Vector2.ONE / tex.get_size()
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/atlas.json"))
			for id: String in d:
				_at[id] = _entry(d[id], 0)
				if id.begins_with("sign_"):
					var kind := id.get_slice("_", 1)
					_signs[kind] = _signs.get(kind, 0) + 1
			_lit = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/lit.json"))
			_people = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/people.json"))
			if ResourceLoader.exists("res://assets/art/animals.png"):
				beasts = load("res://assets/art/animals.png")
				_px2 = Vector2.ONE / beasts.get_size()
				var more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/animals.json"))
				for id: String in more.get("@", {}):
					_at[id] = _entry(more["@"][id], 0, true)      # 사람들이 남긴 것들 (traces.gd)
					if id.begins_with("sign_"):
						_signs[id.get_slice("_", 1)] = _signs.get(id.get_slice("_", 1), 0) + 1
				more.erase("@")
				for who: String in more:
					for anim: String in more[who]:
						_people.get_or_add(who, {})[anim] = more[who][anim]
						_second[who + "/" + anim] = true
			if ResourceLoader.exists("res://assets/art/plant.png"):
				plant = load("res://assets/art/plant.png")
				_add_sheet(plant, "plant", 6.0)
			if ResourceLoader.exists("res://assets/art/town.png"):
				town = load("res://assets/art/town.png")
				_add_sheet(town, "town", 8.0)
				_lit.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/glow.json")))
			if ResourceLoader.exists("res://assets/art/ride.png"):
				ride = load("res://assets/art/ride.png")
				_add_sheet(ride, "ride", 10.0)
			if ResourceLoader.exists("res://assets/art/air.png"):
				air = load("res://assets/art/air.png")
				_add_sheet(air, "air", 12.0)
			if ResourceLoader.exists("res://assets/art/base.png"):
				base = load("res://assets/art/base.png")
				_add_sheet(base, "base", 14.0)
			if ResourceLoader.exists("res://assets/art/street.png"):
				street = load("res://assets/art/street.png")
				_add_sheet(street, "street", 16.0)
			if ResourceLoader.exists("res://assets/art/harbor.png"):
				harbor = load("res://assets/art/harbor.png")
				_add_sheet(harbor, "harbor", 18.0)
			if ResourceLoader.exists("res://assets/art/sight.png"):
				sight = load("res://assets/art/sight.png")
				_add_sheet(sight, "sight", 20.0)
			if ResourceLoader.exists("res://assets/art/civil.png"):
				civil = load("res://assets/art/civil.png")
				_add_sheet(civil, "civil", 22.0)
			if ResourceLoader.exists("res://assets/art/mark.png"):
				mark = load("res://assets/art/mark.png")
				_add_sheet(mark, "mark", 24.0)
			if ResourceLoader.exists("res://assets/art/turns.png"):
				turns = load("res://assets/art/turns.png")
				_px3 = Vector2.ONE / turns.get_size()
				_halves = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/turns.json"))
				for who: String in _halves:
					for anim: String in _halves[who].keys():
						if anim.ends_with("+"):      # 여기에만 있는 동작 (넘어지고 일어나기)
							_people.get_or_add(who, {})[anim.trim_suffix("+")] = _halves[who][anim]
							_third[who + "/" + anim.trim_suffix("+")] = true
							_halves[who].erase(anim)
			if ResourceLoader.exists("res://assets/art/armed.png"):
				armed = load("res://assets/art/armed.png")
				_px4 = Vector2.ONE / armed.get_size()
				_add_sheet(armed, "armed", 26.0)
			if ResourceLoader.exists("res://assets/art/own.png"):
				own = load("res://assets/art/own.png")
				_add_sheet(own, "own", 28.0)
			_gather()
			_mirror()
			if ResourceLoader.exists("res://assets/art/sign_en.png"):
				words = load("res://assets/art/sign_en.png")
				var px := Vector2.ONE / words.get_size()
				var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/sign_en.json"))
				for id: String in book:
					var e: Array = book[id]
					var k: float = e[6]
					_english[id] = [Vector2(e[0], e[1]) * px + Vector2(30.0, 0), Vector2(e[2], e[3]) * px, Vector2(e[2], e[3]) / k, Vector2(e[4], e[5]) / k, px * k]
			speak(Lang.id)
	return on and tex != null


## 산 사람들과 그 머리 모양, 처음부터 있던 무기 (folk.py). 예전 그림 대신 써요
static func _gather() -> void:
	if not FileAccess.file_exists("res://assets/art/folk.json"):
		return
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/folk.json"))
	for who: String in book["@whole"]:
		_held.erase(who)
		_people[who] = book["@whole"][who]
		_halves[who] = book["@half"].get(who, {})
		for anim: String in _people[who]:
			_folk[who + "/" + anim] = true
	if turns == null or not FileAccess.file_exists("res://assets/art/mane.json"):
		return
	book = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/mane.json"))
	for who: String in book["@whole"]:
		_people.get_or_add(who, {}).merge(book["@whole"][who], true)
		_halves.get_or_add(who, {}).merge(book["@half"].get(who, {}), true)
		for anim: String in book["@whole"][who]:
			_mane[who + "/" + anim] = true


## 글씨가 있는 그림을 그 언어의 것으로 갈아 끼워요 (lang.gd)
static func speak(to: String) -> void:
	_at.merge(_korean, true)
	_korean.clear()
	if to != "en":
		return
	for id: String in _english:
		if _at.has(id):
			_korean[id] = _at[id]
			_at[id] = _english[id]


## 한쪽으로만 구운 큰 물건은 옆으로 놓였을 때 좌우를 뒤집어 써요 (가로세로를 바꾼 것과 같은 모양이에요)
static func _mirror() -> void:
	for id: String in _at.keys():
		if not id.begins_with("m_") or not "_0/" in id:
			continue
		var turned := id.replace("_0/", "_1/")
		if not _at.has(turned):
			var e: Array = _at[id]
			_at[turned] = [e[0] + Vector2(e[1].x, 0), Vector2(-e[1].x, e[1].y), e[2], Vector2(e[2].x - e[3].x, e[3].y), e[4]]


## 따로 모은 그림 한 장의 자리표를 더해요. shift = 무늬 자리의 x에 더하는 수
static func _add_sheet(sheet: Texture2D, name: String, shift: float) -> void:
	var px := Vector2.ONE / sheet.get_size()
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/%s.json" % name))
	for who: String in made.get("@whole", {}):      # 손에 드는 것들 (armed.py)
		_people[who] = made["@whole"][who]
		_halves[who] = made["@half"].get(who, {})
		_held[who] = true
	made.erase("@whole")
	made.erase("@half")
	for id: String in made:
		var e: Array = made[id]
		var k: float = e[6]
		_at[id] = [Vector2(e[0], e[1]) * px + Vector2(shift, 0), Vector2(e[2], e[3]) * px, Vector2(e[2], e[3]) / k, Vector2(e[4], e[5]) / k, px * k]
		if id.begins_with("sign_"):
			_signs[id.get_slice("_", 1)] = _signs.get(id.get_slice("_", 1), 0) + 1


## 자리표의 일곱 숫자(자리, 크기, 기준점, 배율)를 그리기 좋은 모양으로. from = 어디서부터인지
static func _entry(e: Array, from: int, second := false, third := false, fourth := false) -> Array:
	var k: float = e[from + 6]
	var px := _px4 if fourth else (_px3 if third else (_px2 if second else _px))
	return [Vector2(e[from], e[from + 1]) * px + Vector2(26.0 if fourth else (4.0 if third else (2.0 if second else 0.0)), 0), Vector2(e[from + 2], e[from + 3]) * px,
		Vector2(e[from + 2], e[from + 3]) / k, Vector2(e[from + 4], e[from + 5]) / k, px * k]


static func has(id: String) -> bool:
	return _at.has(id)


static func at(id: String) -> Array:
	return _at[id]


## 이 그림이 담긴 장과, 무늬 자리의 x에 더해 둔 수 (창 안에 그림을 직접 그릴 때)
static func sheet_of(e: Array) -> Array:
	var n := int(minf(e[0].x, e[0].x + e[1].x) / 2.0)
	return [[tex, beasts, turns, plant, town, ride, air, base, street, harbor, sight, civil, mark, armed, own, words][n], n * 2.0]


## 벽 그림에서 유리가 있는 자리들 [왼쪽, 위, 오른쪽, 아래] (비율)
static func panes(wall: String) -> Array:
	return _lit.get(wall, [])


## 건물 종류마다 바깥벽의 모양 (tools/art/facades.py의 STYLES). 여러 개면 건물마다 하나를 골라요
const FACADES := {
	"house": ["siding"], "lodge": ["siding"], "hovel": ["siding"], "beachshop": ["siding"], "kiosk": ["whitemodern"],
	"shop": ["mixed", "brickwhite", "bricktan", "concrete", "whitemodern", "brickred", "mixed", "panel"],
	"office": ["glassblue", "glassdark", "glassgreen", "panel", "officetel", "limestone", "glassblue", "whitemodern"],
	"warehouse": ["metal"], "garage": ["metal"], "hangar": ["metal"], "depot": ["metal"], "gym": ["metal"], "bowling": ["whitemodern"], "clubhouse": ["bricktan"], "railhouse": ["siding"], "teamstore": ["brickred"], "factory": ["plant"], "ramenworks": ["plant"], "drinkworks": ["metal"], "canworks": ["metal"], "carworks": ["plant"], "clothworks": ["brickred"], "woodworks": ["metal"], "tvworks": ["whitemodern"], "steelworks": ["metal"],
	"pillworks": ["whitemodern"], "partworks": ["plant"], "chipworks": ["whitemodern"], "powerhall": ["metal"], "chipoffice": ["glassblue"], "refinery": ["panel"],
	"police": ["police"], "firehouse": ["fire"], "museum": ["culture"], "castle": ["palace"], "school": ["school"], "terminal": ["glassgreen"], "tower": ["glassdark"],
	"cellblock": ["concrete"], "prisonmess": ["military"], "prisonwork": ["metal"], "prisonhall": ["police"],
	"barracks": ["military"], "armory": ["military"], "armyhq": ["panel"], "armyhall": ["military"], "messhall": ["military"], "armypx": ["concrete"],
	"apt_brick": ["brickred", "bricktan", "brickdark", "villa", "limestone"], "apt_cement": ["officetel", "concrete", "whitemodern", "villa"],
	"apt_korea": ["danji"],
	"laundromat": ["washfront"], "barber": ["barberfront"], "drugstore": ["drugfront"], "herbshop": ["herbfront"],
	"convenience": ["conv"], "cafe": ["cafe"], "bookstore": ["bookshop"], "restaurant": ["eatery"], "chinese": ["chinahouse"], "bbq": ["grillhouse"], "bar": ["pub"],
	"hostess": ["hostclub"], "karaoke": ["singroom"], "pcbang": ["pczone"], "academy": ["tutor"], "grocer": ["greengrocer"], "mall": ["mixed"],
	"hotel": ["hotel"], "motel": ["motel"], "hospital": ["hospital"], "unimain": ["hospital"], "uniward": ["hospital"], "unicancer": ["glassgreen"], "unier": ["whitemodern"], "unibirth": ["whitemodern"], "passage": ["glassblue"], "department": ["department"],
}
const SHOPFRONTS: Array[String] = ["mixed", "brickwhite", "bricktan", "brickdark", "concrete", "whitemodern"]
## 1층에 간판을 달 띠가 있는 모양들
const BANDED: Array[String] = ["mixed", "panel", "concrete", "brickred", "bricktan", "brickdark", "brickwhite", "limestone", "whitemodern", "officetel",
	"conv", "cafe", "bookshop", "eatery", "chinahouse", "grillhouse", "pub", "hostclub", "singroom", "pczone", "tutor", "greengrocer", "washfront", "barberfront", "drugfront", "herbfront"]
const FLOORS := {
	"house": "floor_wood", "lodge": "floor_wood", "hovel": "floor_wood", "museum": "floor_wood", "gym": "floor_wood", "bar": "floor_wood", "bbq": "floor_wood",
	"chinese": "floor_wood", "beachshop": "floor_wood", "apt_brick": "floor_wood", "apt_cement": "floor_wood", "apt_korea": "floor_wood", "school": "floor_wood",
	"bookstore": "floor_wood", "cafe": "floor_wood", "restaurant": "floor_wood", "motel": "floor_wood", "hotel": "floor_wood", "hostess": "floor_wood",
	"warehouse": "floor_bare", "garage": "floor_bare", "hangar": "floor_bare", "depot": "floor_bare", "factory": "floor_bare", "ramenworks": "floor_bare", "drinkworks": "floor_bare", "canworks": "floor_bare", "carworks": "floor_bare", "clothworks": "floor_bare", "woodworks": "floor_bare", "steelworks": "floor_bare", "partworks": "floor_bare", "powerhall": "floor_bare", "firehouse": "floor_bare", "armory": "floor_bare",
}


## 이 건물의 바깥벽 모양. salt = 건물마다 다른 수
static func facade(type: String, salt: int) -> String:
	var all: Array = FACADES.get(type, SHOPFRONTS)
	return all[salt % all.size()]


## 이 종류의 가게가 쓰는 간판이 몇 가지인지 (0 = 간판이 없어요)
static func signs(kind: String) -> int:
	return _signs.get(kind, 0)


## 재질마다 곱할 색을 한 줄로. 번호는 tools/art/bake_people.gd의 재질 번호와 같아요 (9 = 제 색 그대로인 피와 무기)
static func tints(shirt: Color, skin: Color, pants: Color, shoes: Color, hair: Color, pack := Color("5b6b3a"), hat := Color("6b6b66")) -> PackedColorArray:
	return PackedColorArray([shirt, skin, pants, shoes, hair, pack, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, hat])


## 한 사람의 한 장을 이루는 조각들: [재질 번호, 그림] 여러 개. 그런 동작이 없으면 빈 목록
static func layers(who: String, anim: String, i: int) -> Array:
	var half := i >= HALF
	var all: Array = _halves.get(who, {}).get(anim, []) if half else _people.get(who, {}).get(anim, [])
	if half and all.is_empty():
		all = _people[who].get(anim, [])      # 사이 방향이 없는 그림은 가까운 방향으로
		half = false
	i %= HALF
	if i >= all.size():
		return []
	var f: Array = all[i]
	if not f.is_empty() and f[0].size() > 2:
		# 처음 쓰는 장은 여기서 그리기 좋은 모양으로 바꿔 둬요.
		var made := []
		for e: Array in f:
			made.append([int(e[0]), _entry(e, 1, _second.has(who + "/" + anim), half or _mane.has(who + "/" + anim) or _third.has(who + "/" + anim), _held.has(who)) if not _folk.has(who + "/" + anim) else _entry(e, 1)])
		all[i] = made
		f = made
	return f


## 겨눈 채 걷는 다리 (바지와 신발만). go = 바라보는 쪽에서 가는 쪽까지 (0 앞, 1 오른쪽 앞 … 4 뒤 … 7 왼쪽 앞), stride = 걸음의 진행도
## 네 방향만 구워 두고, 반대쪽은 같은 걸음을 거꾸로 밟아요
static func tread(look: Vector2, go: int, stride: float, who := "human") -> Array:
	var anim := "legs%d" % (go % 4)
	if not _people.get(who, {}).has(anim):
		return []
	var way := _way(who, look, anim)
	return layers(who, anim, way[0] * 8 + int(fposmod(stride if go < 4 else -stride, TAU) / TAU * 8.0) % 8 + way[1])


## 발밑의 것을 짓밟는 다리
static func stamp(look: Vector2, t: float, who := "human") -> Array:
	if not _people.get(who, {}).has("legst"):
		return []
	var way := _way(who, look, "legst")
	return layers(who, "legst", way[0] * 6 + clampi(int(t * 6.0), 0, 5) + way[1])


static func can(who: String, anim: String) -> bool:
	return _people.get(who, {}).has(anim)


const HALF := 100000                   # 장 번호에 이만큼 더하면 사이 방향(22.5도 돌아간 쪽)의 그림이에요


## 보는 쪽 → [8방향 가운데 하나, 사이 방향이면 HALF]. whole = 사이 방향이 없는 그림
static func _way(who: String, look: Vector2, anim: String) -> Array:
	if not _halves.get(who, {}).has(anim):
		return [posmod(roundi(look.angle() / (PI / 4.0)), 8), 0]
	var d := posmod(roundi(look.angle() / (PI / 8.0)), 16)
	return [d / 2, HALF if d % 2 == 1 else 0]


## 한 방향이 n장인 동작의 i번째 장. 사이 방향까지 열여섯 방향이에요
static func turned(who: String, anim: String, look: Vector2, n := 1, i := 0) -> int:
	var way := _way(who, look, anim)
	return way[0] * n + i + way[1]


## 짐승의 모습 → [동작 이름, 몇 번째 장]
static func beast(who: String, look: Vector2, anim: String, ph: float, t: float, time: float) -> Array:
	var all: Dictionary = _people.get(who, {})
	if not all.has(anim):
		anim = "run" if anim == "walk" else "idle"
	var frames: Array = all[anim]
	var dirs := 16 if who == "horse" or who == "saddle" else 8
	var n := frames.size() / dirs
	var i := int(time * 1.6)
	if anim in ["walk", "run", "fly", "stalk"]:
		i = int(fposmod(ph, TAU) / TAU * n)
	elif anim == "bite":
		i = clampi(int(t * n), 0, n - 1)
	if dirs == 8:
		var way := _way(who, look, anim)
		return [anim, way[0] * n + i % n + way[1]]
	return [anim, posmod(roundi(look.angle() / (TAU / dirs)), dirs) * n + i % n]


## 사람의 자세 → [동작 이름, 몇 번째 장]. 없는 자세면 서 있는 모습
## who = 누구, t = 동작이 얼마나 지났는지 (0~1. 때리기처럼 한 번 하고 끝나는 동작)
## pose "one" = 한 손에 무기를 들고, "long" = 긴 총을 들고 서 있거나 걷는 중
static func frame(who: String, look: Vector2, ph: float, moving: bool, fast: bool, pose: String, t: float, time: float) -> Array:
	var anim := pose
	var i := 0
	var step := -1.0                  # 걸음의 진행도 (0~1). 장수는 사람마다 달라요
	match pose:
		"ride", "scoot", "cycle", "horse":
			# 두 바퀴와 말에 앉은 자세는 32방향으로 구워 뒀어요. 자전거는 페달을 밟아요
			if pose == "cycle":
				anim = "cyc" + "abcd"[int(fposmod(ph, TAU) / TAU * 4.0) % 4]
			return [anim, posmod(roundi(look.angle() / (PI / 16.0)), 32)]
		"climb":
			i = int(time * 9.0)
		"shamble", "reach":
			if moving:
				step = fposmod(ph, TAU) / TAU
			else:
				anim = "idle"
				i = int(time * 1.7)
		"", "one", "long":
			var held: String = {"one": "b", "long": "g"}.get(pose, "")
			if moving:
				anim = held + ("run" if fast else "walk")
				step = fposmod(ph, TAU) / TAU
			else:
				anim = held + "idle"
				i = int(time * 1.7)
	var all: Array = _people[who].get(anim, [])
	if all.is_empty():
		anim = "idle"
		all = _people[who]["idle"]
	var n := all.size() / 8
	if step >= 0.0:
		i = int(step * n)
	if pose in ["swing", "lunge", "trip", "knock", "rise", "riseb", "kneel", "rummage"]:
		i = clampi(int(t * n), 0, n - 1)
	var way := _way(who, look, anim)
	return [anim, way[0] * n + i % n + way[1]]
