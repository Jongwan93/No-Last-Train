class_name Buildings
extends RefCounted
## 건물 안을 만드는 곳: 벽, 바닥, 방, 문, 가구.
## 건물 종류(TYPES)마다 방 구성이 다르고, 방 종류(ROOMS)마다 놓이는 가구가 달라요.
## 가구(FURNITURE)는 종류마다 뒤졌을 때 나오는 물건이 달라요.
## 새 장소를 넣으려면 TYPES에 한 줄, 필요하면 ROOMS와 FURNITURE에 몇 줄을 더하면 돼요.

## loot = 뒤졌을 때 나오는 물건 종류 (빈 문자열이면 뒤질 수 없는 장식)
const FURNITURE := {
	"bed": {"name": "침대", "loot": ""},
	"wardrobe": {"name": "옷장", "loot": "clothes"},
	"fridge": {"name": "냉장고", "loot": "food"},
	"counter": {"name": "찬장", "loot": "kitchen"},
	"stove": {"name": "가스레인지", "loot": ""},
	"table": {"name": "식탁", "loot": ""},
	"sofa": {"name": "소파", "loot": ""},
	"tv": {"name": "텔레비전", "loot": ""},
	"bookshelf": {"name": "책장", "loot": "books"},
	"desk": {"name": "책상", "loot": "desk"},
	"toilet": {"name": "변기", "loot": ""},
	"sink": {"name": "세면대", "loot": "medicine"},
	"shelf": {"name": "진열대", "loot": "goods"},
	"register": {"name": "계산대", "loot": "cash"},
	"rack": {"name": "창고 선반", "loot": "parts"},
	"crates": {"name": "상자 더미", "loot": "planks"},
	"cabinet": {"name": "서류함", "loot": "desk"},
}

## 방 종류 → 그 방에 놓는 가구 (앞에서부터 차례로, 자리가 되는 만큼)
const ROOMS := {
	"living": ["sofa", "tv", "bookshelf", "table", "sofa"],
	"kitchen": ["fridge", "stove", "counter", "table", "counter"],
	"oneroom": ["bed", "fridge", "stove", "table", "wardrobe", "sofa", "tv"],
	"studio": ["fridge", "sofa", "stove", "table", "tv", "counter", "bookshelf"],
	"bedroom": ["bed", "wardrobe", "desk", "bookshelf"],
	"bath": ["toilet", "sink"],
	"shop": ["register", "shelf", "shelf", "fridge", "shelf", "shelf", "shelf"],
	"office": ["desk", "cabinet", "desk", "bookshelf", "desk", "cabinet"],
	"storage": ["rack", "crates", "rack", "crates", "rack", "rack"],
}

## 건물 종류. rooms = 방을 나눈 순서대로 붙는 방 종류. roof/wall/floor = 색
const TYPES := {
	"house": {"name": "주택", "bath": true, "rooms": ["living", "kitchen", "bedroom", "bedroom", "bedroom"],
		"roof": Color("8f6f5a"), "wall": Color("c9b8a0"), "floor": Color("8a6f52")},
	"shop": {"name": "가게", "rooms": ["shop", "storage", "office"],
		"roof": Color("5f7f8f"), "wall": Color("b9c2c8"), "floor": Color("9a9a92")},
	"office": {"name": "사무실", "bath": true, "rooms": ["office", "office", "storage", "office"],
		"roof": Color("7d848f"), "wall": Color("aab0b8"), "floor": Color("70757e")},
	"warehouse": {"name": "창고", "rooms": ["storage", "storage", "office"],
		"roof": Color("6f7a6a"), "wall": Color("9aa392"), "floor": Color("6a6a64")},
}


## r 자리에 건물 한 채를 지어요. roof = 1 낮은 건물, 2 높은 건물
static func build(w: Sector, rng: RandomNumberGenerator, r: Rect2i, type: String, roof: int) -> void:
	# 바깥벽과 바닥
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			w.set_tile(Vector2i(x, y), "w" if edge else "f")
	w.add_building(r, type, roof)

	# 안쪽을 방으로 나눠요.
	var rooms: Array[Rect2i] = []
	var gaps := {}   # 방과 방 사이의 문 자리
	_split_rooms(w, rng, r.grow(-1), rooms, gaps, 0)

	# 바깥문: 밖이 길이고 안이 바닥인 벽 칸 중에서 골라요.
	var spots: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if w.tile_at(c) == "w" and w.is_open(c + dir) and w.tile_at(c - dir) == "f":
					spots.append(c)
	var doors: Array[Vector2i] = []
	var want := 2 if r.size.x + r.size.y >= 16 else 1
	for i in want:
		if spots.is_empty():
			break
		var c: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		# 문 두 개가 붙어 있지 않게 해요.
		var close := false
		for d in doors:
			if (d - c).length() < 3.0:
				close = true
		if close:
			continue
		doors.append(c)
		w.set_tile(c, "d" if rng.randf() < 0.6 else "o")
		gaps[c] = true

	# 방마다 가구를 벽에 붙여 놓아요.
	# 큰 방부터 차례로 방 종류를 정해요. 화장실은 방이 셋 이상일 때 가장 작은 방이에요.
	rooms.sort_custom(func(a: Rect2i, c: Rect2i) -> bool: return a.size.x * a.size.y > c.size.x * c.size.y)
	var kinds: Array = TYPES[type]["rooms"]
	var bath: bool = TYPES[type].get("bath", false) and rooms.size() >= 3
	var plain := rooms.size() - (1 if bath else 0)   # 화장실을 뺀 방 수
	for i in rooms.size():
		var kind: String = kinds[i % kinds.size()]
		if bath and i == rooms.size() - 1:
			kind = "bath"
		elif type == "house" and plain <= 2:
			# 방이 적은 집: 거실 겸 부엌 하나에 침실 하나, 단칸방이면 침대까지 한 방에 둬요.
			kind = "bedroom" if i == 1 else ("studio" if plain == 2 else "oneroom")
		_furnish(w, rng, r, rooms[i], kind, gaps)


static func _split_rooms(w: Sector, rng: RandomNumberGenerator, r: Rect2i, rooms: Array[Rect2i], gaps: Dictionary, depth: int) -> void:
	var along_x := r.size.x >= r.size.y
	var length := r.size.x if along_x else r.size.y
	if depth < 3 and length >= 5 and rng.randf() < 0.9:
		for attempt in 6:
			var p := rng.randi_range(2, length - 3)      # 벽이 설 줄
			var other := r.size.y if along_x else r.size.x
			var q := rng.randi_range(0, other - 1)        # 그 벽에서 문이 날 자리
			var line: Array[Vector2i] = []
			for k in other:
				line.append(Vector2i(r.position.x + p, r.position.y + k) if along_x else Vector2i(r.position.x + k, r.position.y + p))
			# 이 벽이 다른 문 자리를 막으면 안 돼요.
			var blocks := false
			for c in line:
				for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if gaps.has(c + dir):
						blocks = true
			if blocks:
				continue
			for k in other:
				if k == q:
					gaps[line[k]] = true
				else:
					w.set_tile(line[k], "w")
			if along_x:
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y, p, r.size.y), rooms, gaps, depth + 1)
				_split_rooms(w, rng, Rect2i(r.position.x + p + 1, r.position.y, r.size.x - p - 1, r.size.y), rooms, gaps, depth + 1)
			else:
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y, r.size.x, p), rooms, gaps, depth + 1)
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y + p + 1, r.size.x, r.size.y - p - 1), rooms, gaps, depth + 1)
			return
	rooms.append(r)


static func _furnish(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, kind: String, gaps: Dictionary) -> void:
	if room.size.x < 2 or room.size.y < 2:
		return   # 복도처럼 좁은 방은 비워 둬요
	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	# 벽에 붙어 있고, 문 앞이 아닌 바닥 칸
	var spots: Array[Vector2i] = []
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var c := Vector2i(x, y)
			if w.tile_at(c) != "f" or gaps.has(c):
				continue
			var by_wall := false
			var by_door := false
			for dir in dirs:
				if w.tile_at(c + dir) == "w":
					by_wall = true
				if gaps.has(c + dir):
					by_door = true
			if by_wall and not by_door:
				spots.append(c)
	# 섞기
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var list: Array = ROOMS[kind]
	var limit := mini(list.size(), ceili(room.size.x * room.size.y * 0.4))
	var placed := 0
	for c in spots:
		if placed >= limit:
			break
		w.set_tile(c, "u")
		# 가구 때문에 못 가는 곳이 생기면 그 자리는 포기해요.
		if not _all_reachable(w, building):
			w.set_tile(c, "f")
			continue
		var id: String = list[placed]
		# 등을 댈 벽이 어느 쪽인지: 0 = 위(y-1), 1 = 오른쪽(x+1), 2 = 아래(y+1), 3 = 왼쪽(x-1)
		var rot := 0
		var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		for k in 4:
			if w.tile_at(c + sides[k]) == "w":
				rot = k
				break
		var loot_kind: String = FURNITURE[id]["loot"]
		w.furniture[c] = {
			"type": id, "rot": rot,
			"items": roll(rng, loot_kind, w.tier),
			"searched": loot_kind == "",
		}
		placed += 1


## 건물 안의 바닥과 문 칸이 전부 서로 이어져 있는지
static func _all_reachable(w: Sector, r: Rect2i) -> bool:
	var total := 0
	var start := Vector2i(-1, -1)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if "fod".contains(w.tile_at(Vector2i(x, y))):
				total += 1
				start = Vector2i(x, y)
	if total == 0:
		return true
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var nb := c + dir
			if not seen.has(nb) and r.has_point(nb) and "fod".contains(w.tile_at(nb)):
				seen[nb] = true
				queue.append(nb)
	return queue.size() == total


## 가구를 뒤졌을 때 나올 물건을 정해요. far = 시작 지점에서 먼 정도(0~1): 멀수록 조금 더 나와요.
static func roll(rng: RandomNumberGenerator, kind: String, far: float) -> Dictionary:
	var items := {}
	var bonus := 1 if far > 0.55 and rng.randf() < 0.5 else 0
	match kind:
		"food":
			items["food"] = rng.randi_range(1, 2) + bonus
		"kitchen":
			if rng.randf() < 0.7:
				items["food"] = rng.randi_range(1, 2)
			if rng.randf() < 0.15:
				items["bandage"] = 1
			if rng.randf() < 0.1:
				items["w:knife"] = 1
		"clothes":
			if rng.randf() < 0.1:
				items["a:jacket"] = 1
			elif rng.randf() < 0.05:
				items["a:helmet"] = 1
			if rng.randf() < 0.3:
				items["bandage"] = 1
		"books":
			# 책장: 기술 경험치를 주는 책이나, 탈것 교본이 나와요.
			var r := rng.randf()
			if r < 0.33:
				items["book"] = 1
			elif r < 0.6:
				items["book:" + Books.roll(rng)] = 1
		"desk":
			if rng.randf() < 0.35:
				items["money"] = rng.randi_range(3, 15)
			if rng.randf() < 0.25:
				items["scrap"] = 1
			if rng.randf() < 0.08 + far * 0.1:
				items["ammo:9mm"] = rng.randi_range(2, 5)
			if rng.randf() < 0.05:
				items["book:" + Books.roll(rng)] = 1
		"medicine":
			if rng.randf() < 0.7:
				items["bandage"] = rng.randi_range(1, 2)
		"goods":
			for i in rng.randi_range(1, 2) + bonus:
				var pick: String = ["food", "food", "bandage", "plank", "scrap"][rng.randi_range(0, 4)]
				items[pick] = items.get(pick, 0) + 1
		"cash":
			items["money"] = rng.randi_range(10, 40)
		"parts":
			if rng.randf() < 0.8:
				items["scrap"] = rng.randi_range(1, 3) + bonus
			if rng.randf() < 0.3:
				items["part"] = 1
			if rng.randf() < 0.3:
				items["plank"] = rng.randi_range(1, 2)
			if rng.randf() < 0.2:
				items["fuel"] = 1
		"planks":
			items["plank"] = rng.randi_range(1, 3)
			if rng.randf() < 0.4:
				items["scrap"] = 1
			if rng.randf() < 0.12:
				items["fuel"] = 1
	return items
