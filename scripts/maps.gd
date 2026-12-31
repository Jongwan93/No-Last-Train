class_name Maps
extends Node
## 지도 모으기. 전체 지도(M)에는 지도를 주운 도시와 그 둘레의 땅, 그리고 내가 걸어 본 데만 그려져요.
## 온 땅을 가장 가까운 도시끼리 빈틈없이 나눠 가져서, 도시의 지도를 다 모으면 사이의 들판까지 전부 밝혀져요.
## 드물게 나오는 전국 지도("nationmap")는 온 땅의 모양과 길, 도시 이름을 한 번에 보여 줘요. 자세한 거리와 장소는 그 도시의 지도가 있어야 나와요.
## 지도는 책장, 계산대, 책상 같은 데서 나와요 (buildings.gd의 "citymap"). 집어 들면 어느 도시의 지도인지 정해져요.
## 새로 시작할 때 "처음부터 다 보인다"를 고르면 전부 보여요. 시작한 뒤에는 못 바꿔요.

signal changed

const AROUND := 8                 # 도시 둘레로 이만큼(구역)까지 그려져 있어요
const ROADS := 15                 # 길은 조금 더 멀리까지 이어서 그려져 있어요
const HERE := 0.72                # 주운 지도가 바로 이 도시의 것일 확률

var main: Node
var world: WorldMap
var player: Player
var open_all := false
var known := {}                   # 도시 번호 (Region.towns의 몇 번째) → true
var walked := {}                  # 지나온 구역 → true
var nation := false               # 전국 지도를 주웠는지
var rims := {}                    # 도시 번호 → 지도를 읽을 줄 알아서 더 그려 넣은 둘레 (구역). 한번 그리면 안 줄어요
var _here := Vector2i(-1, -1)     # 지금 서 있는 구역
var _owner := PackedByteArray()   # 구역마다 그 땅이 그려진 도시의 번호
var _lands: Array[Rect2i] = []    # 도시마다 그 지도가 닿는 네모 (구역)
var _lock := Mutex.new()          # 도시 지도를 그리는 일꾼들도 위의 둘을 읽어요 (map_panel.gd)
var _tick := 0.0


## 시작한 동네의 지리는 원래 알아요
func begin() -> void:
	known.clear()
	walked.clear()
	rims.clear()
	_here = Vector2i(-1, -1)
	nation = false
	_lock.lock()                      # 일꾼이 읽던 것은 그대로 두고 새것으로 갈아 끼워요
	_owner = PackedByteArray()
	_lands = []
	_lock.unlock()
	if world.plan == null:
		return
	if world.plan.home_town() >= 0:
		known[world.plan.home_town()] = true
	changed.emit()


func all() -> bool:
	return open_all or (main != null and main.admin != null and main.admin.on)


func knows(town: int) -> bool:
	return all() or known.has(town)


## 이 구역이 지도에 그려져 있는지
func shows(key: Vector2i) -> bool:
	if all() or walked.has(key):
		return true
	for i: int in known:
		if covers(i, key):
			return true
	return false


## 이 도시의 지도에 이 구역이 그려져 있는지: 다른 도시보다 가까운 땅은 모두, 그리고 이웃 땅으로 넘어간 둘레 조금
func covers(town: int, key: Vector2i, extra := -1) -> bool:
	var t: Dictionary = world.plan.towns[town]
	if not world.plan.has(key):
		return false
	var owner_of: PackedByteArray = _share()[0]
	if owner_of[key.y * Region.SW + key.x] == town:
		return true
	if world.plan.ports.has(key):
		return false              # 공항 같은 큰 시설은 한 도시의 지도에만 끝까지 그려져 있어요
	var d := Vector2(key.x - int(t["x"]), key.y - int(t["y"])).length() - float(t["r"])
	var more := rim(town) if extra < 0 else extra
	return d < AROUND + more or d < ROADS + more and world.plan.roads_at(key) != 0


## 이 도시의 지도가 닿는 네모 (구역)
func land(town: int, extra := -1) -> Rect2i:
	var lands: Array[Rect2i] = _share()[1]
	return lands[town].grow(rim(town) if extra < 0 else extra).intersection(Rect2i(0, 0, Region.SW, Region.SH))


## 이 도시의 지도에 더 그려 넣은 둘레
func rim(town: int) -> int:
	return int(rims.get(town, 0))


## 지도 읽는 솜씨가 늘면 이미 가진 지도에도 둘레를 더 그려 넣어요 (지능 기술)
func widen() -> void:
	var more := int(player.perk_f("map_rim", 0.0))
	for i: int in known:
		if more > rim(i):
			rims[i] = more
	changed.emit()


## 온 땅을 가장 가까운 도시에 나눠 줘요. 한 번만 해요.
## [구역마다 도시의 번호, 도시마다 네모]를 돌려줘요. 다 만든 다음에 내놓으니까 다른 일꾼이 반쯤 된 것을 보지 않아요
func _share() -> Array:
	_lock.lock()
	if _owner.is_empty():
		_divide()
	var out := [_owner, _lands]
	_lock.unlock()
	return out


## 네모난 덩어리마다 가까울 수 있는 도시만 먼저 추려서, 구역마다 모든 도시를 재지 않아요.
func _divide() -> void:
	var own := PackedByteArray()
	var lands: Array[Rect2i] = []
	const BLOCK := 8
	var towns: Array[Dictionary] = world.plan.towns
	var mids := PackedVector2Array()
	var rims := PackedFloat32Array()
	for t in towns:
		mids.append(Vector2(t["x"], t["y"]))
		rims.append(float(t["r"]))
	var full := Rect2i(0, 0, Region.SW, Region.SH)
	for i in towns.size():
		var r := int(rims[i]) + ROADS
		lands.append(Rect2i(Vector2i(mids[i]) - Vector2i(r, r), Vector2i(r, r) * 2 + Vector2i.ONE).intersection(full))
	own.resize(Region.SW * Region.SH)
	for by in range(0, Region.SH, BLOCK):
		for bx in range(0, Region.SW, BLOCK):
			var mid := Vector2(bx, by) + Vector2.ONE * BLOCK * 0.5
			var far := PackedFloat32Array()
			var least := INF
			for i in mids.size():
				far.append(mid.distance_to(mids[i]) - rims[i])
				least = minf(least, far[i])
			var some := PackedInt32Array()
			for i in mids.size():
				if far[i] <= least + BLOCK * 1.4143:
					some.append(i)
			for y in range(by, mini(by + BLOCK, Region.SH)):
				for x in range(bx, mini(bx + BLOCK, Region.SW)):
					var best := some[0]
					var gap := INF
					for i in some:
						var d := Vector2(x, y).distance_to(mids[i]) - rims[i]
						if d < gap:
							gap = d
							best = i
					own[y * Region.SW + x] = best
					var box := lands[best]
					if not box.has_point(Vector2i(x, y)):
						lands[best] = box.merge(Rect2i(x, y, 1, 1))
	# 도시의 이름이 붙은 공항과 역은 가까운 도시가 아니라 그 도시의 것이에요
	var names := {}
	for i in towns.size():
		names[towns[i]["name"]] = i
	for key: Vector2i in world.plan.ports:
		var whose: int = names.get(world.plan.ports[key]["name"], -1)
		if whose >= 0 and full.has_point(key):
			own[key.y * Region.SW + key.x] = whose
			lands[whose] = lands[whose].merge(Rect2i(key, Vector2i.ONE))
	_owner = own
	_lands = lands


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or world.plan == null:
		return
	_tick = 0.4
	var key := world.sector_key(world.cell_of(world.on_map(player.position)))
	if key.y < 0 or key == _here:
		return
	_here = key
	var r := int(player.perk_f("scout", 0.0))
	var fresh := false
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := key + Vector2i(x, y)
			if x * x + y * y <= r * r and not walked.has(k) and (k == key or world.plan.has(k)):
				walked[k] = true
				fresh = true
	if fresh:
		player.gain_tree_xp("mind", 0.5)      # 낯선 땅
		changed.emit()


## 주운 지도가 어느 도시의 것인지. 이미 가진 지도는 안 나와요. 더 없으면 -1
func pick(at: Vector2i) -> int:
	if world.plan == null:
		return -1
	var left: Array = range(world.plan.towns.size()).filter(func(i: int) -> bool: return not known.has(i))
	left.sort_custom(func(a: int, b: int) -> bool: return _far(a, at) < _far(b, at))
	if left.is_empty():
		return -1
	if _far(left[0], at) < 2.0 and randf() < HERE:
		return left[0]
	return left[randi() % mini(5, left.size())]


## 도시 가장자리까지의 거리 (구역 수)
func _far(town: int, at: Vector2i) -> float:
	var t: Dictionary = world.plan.towns[town]
	return maxf(0.0, Vector2(at.x - int(t["x"]), at.y - int(t["y"])).length() - float(t["r"]))


## 지도를 하나 집어 들었어요. 화면에 알릴 이름을 돌려줘요
func found(at: Vector2) -> String:
	var town := pick(world.sector_key(Subway.above(world.cell_of(at))))
	if town < 0:
		return ""
	learn(town)
	player.gain_tree_xp("mind", 15.0)
	# 지도 하나로 이웃 도시까지 짐작해요
	var mid := Vector2i(world.plan.towns[town]["x"], world.plan.towns[town]["y"])
	var also: Array = range(world.plan.towns.size()).filter(func(i: int) -> bool: return not known.has(i))
	also.sort_custom(func(a: int, b: int) -> bool: return _far(a, mid) < _far(b, mid))
	also = also.slice(0, int(player.perk_f("map_extra", 0.0)))
	for i: int in also:
		learn(i)
	var name: String = world.plan.towns[town]["name"]
	if also.is_empty():
		return "%s 지도" % name
	return "%s 지도 (이웃한 %s까지)" % [name, ", ".join(also.map(func(i: int) -> String: return world.plan.towns[i]["name"]))]


## 전국 지도를 집어 들었어요. 이미 있으면 도시 지도 하나로 쳐요
func found_nation(at: Vector2) -> String:
	if nation:
		return found(at)
	nation = true
	player.gain_tree_xp("mind", 40.0)
	changed.emit()
	return "전국 지도"


func learn(town: int) -> void:
	known[town] = true
	widen()


func to_save() -> Dictionary:
	return {"all": open_all, "known": known.keys(), "nation": nation, "rims": known.keys().map(rim), "walked": walked.keys().map(func(k: Vector2i) -> int: return k.y * Region.SW + k.x)}


func from_save(d: Dictionary) -> void:
	begin()
	open_all = bool(d.get("all", false))
	nation = bool(d.get("nation", false))
	for i: Variant in d.get("known", []):
		known[int(i)] = true
	var wide: Array = d.get("rims", [])
	for i in wide.size():
		if int(wide[i]) > 0:
			rims[int(d["known"][i])] = int(wide[i])
	for i: Variant in d.get("walked", []):
		walked[Vector2i(int(i) % Region.SW, int(i) / Region.SW)] = true
	changed.emit()
