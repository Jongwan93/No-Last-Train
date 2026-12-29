class_name Maps
extends Node
## 지도 모으기. 전체 지도(M)에는 지도를 주운 도시와 그 둘레의 길, 그리고 내가 걸어 본 데만 그려져요.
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
var _tick := 0.0


## 시작한 동네의 지리는 원래 알아요
func begin() -> void:
	known.clear()
	walked.clear()
	if world.plan == null:
		return
	for i in world.plan.towns.size():
		if world.plan.towns[i]["start"]:
			known[i] = true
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
		if _covers(world.plan.towns[i], key):
			return true
	return false


func _covers(t: Dictionary, key: Vector2i) -> bool:
	if world.plan.ports.has(key):
		return world.plan.ports[key]["name"] == t["name"]      # 공항은 그 도시의 지도에 끝까지 그려져 있어요
	var d := Vector2(key.x - int(t["x"]), key.y - int(t["y"])).length() - float(t["r"])
	return d < AROUND or d < ROADS and world.plan.roads_at(key) != 0


## 도시의 지도가 한가운데에서 몇 구역까지 닿는지
func reach(t: Dictionary, more: int) -> int:
	var r := int(t["r"]) + more
	for one: Dictionary in world.plan.airports:
		if one["name"] == t["name"]:
			var a: Vector2i = one["at"] - Vector2i(t["x"], t["y"])
			var b: Vector2i = a + one["size"]
			r = maxi(r, maxi(maxi(absi(a.x), absi(b.x)), maxi(absi(a.y), absi(b.y))) + 1)
	return r


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or world.plan == null:
		return
	_tick = 0.4
	var key := world.sector_key(world.cell_of(world.on_map(player.position)))
	if key.y >= 0 and not walked.has(key):
		walked[key] = true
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
	return "%s 지도" % world.plan.towns[town]["name"]


func learn(town: int) -> void:
	known[town] = true
	changed.emit()


func to_save() -> Dictionary:
	return {"all": open_all, "known": known.keys(), "walked": walked.keys().map(func(k: Vector2i) -> int: return k.y * Region.SW + k.x)}


func from_save(d: Dictionary) -> void:
	begin()
	open_all = bool(d.get("all", false))
	for i: Variant in d.get("known", []):
		known[int(i)] = true
	for i: Variant in d.get("walked", []):
		walked[Vector2i(int(i) % Region.SW, int(i) / Region.SW)] = true
	changed.emit()
