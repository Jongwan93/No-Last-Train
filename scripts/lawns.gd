class_name Lawns
extends RefCounted
## 단독 주택의 마당: 길가의 우체통, 뒷마당의 그네와 텃밭과 개집과 창고, 빨랫줄, 산울타리, 야외 식탁.
## 집마다 사는 모습이 달라요: 아이가 있던 집, 개를 키우던 집, 밭을 가꾸던 집, 손님이 잦던 집, 아무것도 안 하던 집.
## 구역을 다 지은 뒤에 놓아요. 난수를 따로 굴려서 다른 것은 그대로예요 (sector.gd의 generate).

## 집의 결 → [놓고 싶은 것들]
const WAYS := [
	["lawnswing", "paddlepool", "washline"],
	["trampoline", "lawnswing", "paddlepool", "washline"],
	["kennelwood", "washline", "woodstack"],
	["toolshed", "vegbed", "vegbed", "vegbed"],
	["picnic", "barrelbbq", "birdbath", "woodstack"],
	["toolshed", "woodstack", "washline"],
	["birdbath", "vegbed", "kennelwood"],
]


## lots = [[구획, 집, 차 대는 길, 울타리를 둘렀는지], ...]
static func dress(s: Sector, lots: Array) -> void:
	for e: Array in lots:
		var b: Rect2i = e[0]
		var home: Rect2i = e[1]
		var own := RandomNumberGenerator.new()
		own.seed = hash([b.position, "lawn"])
		var drive: Rect2i = e[2]
		# 우체통은 차 대는 길의 어귀 옆에
		var left := drive.position.x <= b.position.x + 1
		if own.randf() < 0.85:
			Plants.put(s, Vector2i(drive.end.x if left else drive.position.x - 1, b.end.y - (2 if e[3] else 1)), "mailpost")
		# 산울타리: 울타리가 없는 집의 앞이나 옆
		if not e[3] and own.randf() < 0.45:
			var y := b.end.y - 1
			for x in range(b.position.x, b.end.x - 2, 3):
				if not Rect2i(drive.position.x - 2, b.position.y, drive.size.x + 4, b.size.y).intersects(Rect2i(x, y, 3, 1)) and _free(s, Rect2i(x, y, 3, 1)):
					Plants.put(s, Vector2i(x, y), "hedge")
		var want: Array = WAYS[own.randi_range(0, WAYS.size() - 1)]
		var keep := drive.grow_individual(1, 0, 1, 0)     # 차에서 내릴 자리
		for id: String in want:
			if own.randf() < 0.12:
				continue
			var spots: Array[Array] = []
			for lay in 2 if id in Themes.TURN else 1:
				var size := Plants.span(id, lay)
				for y in range(b.position.y, b.end.y - size.y + 1):
					for x in range(b.position.x, b.end.x - size.x + 1):
						var r := Rect2i(Vector2i(x, y), size)
						if not r.intersects(home) and not r.intersects(keep) and _free(s, r):
							spots.append([r, lay])
			for t in mini(4, spots.size()):
				var one: Array = spots[own.randi_range(0, spots.size() - 1)]
				if _passes(s, b.grow(1), one[0]) and Plants.put(s, one[0].position, id, one[1]):
					break


## 네모가 다 빈 잔디이고, 문간을 막지 않는지
static func _free(s: Sector, r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if s.tile_at(Vector2i(x, y)) != ",":
				return false
	var near := r.grow(2)
	for y in range(near.position.y, near.end.y):
		for x in range(near.position.x, near.end.x):
			if "do".contains(s.tile_at(Vector2i(x, y))):
				return false
	return true


## 여기 놓아도 마당의 길이 안 끊기는지 (갇힌 땅이 생기지 않게)
static func _passes(s: Sector, area: Rect2i, r: Rect2i) -> bool:
	return _parts(s, area, r) <= _parts(s, area, Rect2i())


static func _parts(s: Sector, area: Rect2i, shut: Rect2i) -> int:
	var seen := {}
	var n := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if seen.has(c) or shut.has_point(c) or not s.is_open(c):
				continue
			n += 1
			seen[c] = true
			var todo: Array[Vector2i] = [c]
			while not todo.is_empty():
				var at: Vector2i = todo.pop_back()
				for dir in WorldMap.DIRS:
					var to := at + dir
					if area.has_point(to) and not seen.has(to) and not shut.has_point(to) and s.is_open(to):
						seen[to] = true
						todo.append(to)
	return n
