class_name Wildlife
extends Node
## 짐승들을 데리고 있는 곳. 플레이어 둘레의 동네에 어울리는 짐승을 눈에 안 띄는 데에 풀어 두고, 멀어지면 거둬요.
##  - 도시: 낮에는 비둘기와 까마귀, 골목과 빈 건물에는 고양이와 쥐. 밤이 되면 들개 떼가 돌아다녀요.
##  - 들과 숲: 사슴, 고라니, 멧돼지.
##  - 까마귀는 쓰러진 것 곁에 먼저 모여요. 먼 데서 새가 날아오르면 거기에 뭔가 있다는 뜻이에요.
## 들짐승은 저장하지 않아요. 돌아오면 또 다른 놈들이 있어요.

const FAR := 1700.0               # 이보다 멀어진 짐승은 거둬요
const MOST := 26                  # 한꺼번에 있을 수 있는 들짐승 수
## 무리마다: 몇 마리, 나타나는 거리, 다시 나타나기까지 걸리는 시간(초), 한꺼번에 있을 수 있는 무리 수
const HERDS := {
	"pigeon": {"n": [4, 8], "far": [620.0, 1250.0], "wait": [25.0, 70.0], "max": 2},
	"crow": {"n": [2, 5], "far": [620.0, 1300.0], "wait": [40.0, 110.0], "max": 1},
	"cat": {"n": [1, 1], "far": [420.0, 1000.0], "wait": [70.0, 200.0], "max": 1},
	"rat": {"n": [1, 3], "far": [260.0, 800.0], "wait": [40.0, 120.0], "max": 2},
	"stray": {"n": [3, 5], "far": [850.0, 1400.0], "wait": [320.0, 800.0], "max": 1},
	"deer": {"n": [2, 4], "far": [750.0, 1400.0], "wait": [80.0, 240.0], "max": 1},
	"gorani": {"n": [1, 2], "far": [700.0, 1300.0], "wait": [70.0, 200.0], "max": 1},
	"boar": {"n": [1, 2], "far": [750.0, 1400.0], "wait": [150.0, 420.0], "max": 1},
	# 주인을 잃은 것들. 먹이를 주면 데려올 수 있어요 (ranch.gd)
	"dog": {"n": [1, 1], "far": [600.0, 1100.0], "wait": [500.0, 1500.0], "max": 1},
	"chicken": {"n": [2, 4], "far": [650.0, 1200.0], "wait": [350.0, 1000.0], "max": 1},
	"pig": {"n": [1, 2], "far": [700.0, 1300.0], "wait": [500.0, 1400.0], "max": 1},
	"sheep": {"n": [2, 4], "far": [700.0, 1300.0], "wait": [500.0, 1400.0], "max": 1},
	"cow": {"n": [1, 3], "far": [700.0, 1300.0], "wait": [600.0, 1600.0], "max": 1},
	"horse": {"n": [1, 2], "far": [750.0, 1400.0], "wait": [800.0, 2200.0], "max": 1},
}
const CITY: Array[String] = ["pigeon", "crow", "cat", "rat", "stray", "dog", "chicken"]
const FIELD: Array[String] = ["deer", "gorani", "boar", "crow", "stray", "dog", "chicken", "pig", "sheep", "cow", "horse"]

var world: WorldMap
var player: Player
var view: IsoView
var sfx: Sfx
var auto := true                  # 저절로 나타나는지 (시험용 지도와 자동 시험에서는 꺼요)

var _wait := {}                   # 종류 → 다음에 나타날 수 있을 때까지 남은 시간
var _tick := 1.0
var _herd := 0
var _rng := RandomNumberGenerator.new()
var _job := -1
var _made := {}


func _ready() -> void:
	_rng.randomize()
	world.noise.connect(_on_noise)
	for kind: String in HERDS:
		_wait[kind] = _rng.randf_range(0.0, HERDS[kind]["wait"][0])
	_job = WorkerThreadPool.add_task(func() -> void: Calls.bake(_made))


func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


func _on_noise(pos: Vector2, radius: float) -> void:
	for a: Node in get_children():
		if a.position.distance_to(pos) < maxf(radius, 620.0):
			a.hear(pos, radius)


func _process(delta: float) -> void:
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		for id: String in _made:
			sfx.add(id, _made[id])
	for kind: String in _wait:
		_wait[kind] -= delta
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.6
	_sweep()
	if auto and not world.test_map and not player.flying and not player.dead:
		_populate()


## 멀어진 짐승과 썩은 짐승을 거둬요
func _sweep() -> void:
	for a: Animal in get_children():
		if not a.rec.is_empty():
			continue                  # 기르는 놈은 ranch.gd가 돌봐요
		if a.rotten() or a.position.distance_to(player.position) > FAR or world.tile_at(world.cell_of(a.position)) == " ":
			remove_child(a)
			a.queue_free()


func _populate() -> void:
	var alive := {}
	var total := 0
	for a: Animal in get_children():
		if a.dead() or not a.rec.is_empty():
			continue
		total += 1
		alive.get_or_add(_group_of(a.kind), {})[a.herd] = true
	if total >= MOST:
		return
	var key := world.sector_key(world.cell_of(player.position))
	var wild := world.plan.kind_at(key) == Region.WILD and not world.plan.places.has(key)
	for kind: String in FIELD if wild else CITY:
		var h: Dictionary = HERDS[kind]
		if _wait[kind] > 0.0 or alive.get(kind, {}).size() >= int(h["max"]) or _rng.randf() > likes(kind, wild):
			continue
		var at := _spot(kind, h["far"])
		if not at.is_finite():
			continue
		_wait[kind] = _rng.randf_range(h["wait"][0], h["wait"][1])
		Woods.trail(world, player.position, appear(kind, at, _rng.randi_range(h["n"][0], h["n"][1])))
		return


static func _group_of(kind: String) -> String:
	return {"doe": "deer", "lioness": "lion"}.get(kind, kind)


## 지금 이 짐승이 나타날 만한지 (0~1). 새는 낮에 맑을 때, 들개는 밤에 변두리에서
func likes(kind: String, wild: bool) -> float:
	var night := world.darkness
	if world.gale > 0.2 or world.blizzard > 0.2:
		return 0.0
	# 큰바람이 오기 하루 전부터 새가 안 보여요
	if kind in ["pigeon", "crow"] and Weather.spell_of(int(world.now / 7200.0) + 2, world.seed) in ["typhoon", "blizzard"]:
		return 0.0
	match kind:
		"pigeon": return (1.0 - night) * (1.0 - world.rain)
		"crow": return (1.0 - night) * (1.0 - 0.7 * world.rain) * 0.6
		"cat": return 0.12 + 0.2 * night
		"rat": return 0.2 + 0.35 * night
		"stray":
			var rough := 1.0 if wild else lerpf(0.35, 1.0, world.tier_of(world.cell_of(player.position)))
			return lerpf(0.03, 0.3, night) * rough
		"deer": return 0.3 * (1.0 - 0.6 * night)
		"gorani": return 0.3
		"boar": return 0.1 + 0.15 * night
		"dog": return 0.3
		"chicken": return 0.3 if wild or world.tier_of(world.cell_of(player.position)) < 0.35 else 0.0      # 변두리 마을에도 있어요
		"pig", "sheep", "cow", "horse": return 0.3
	return 0.0


## 나타날 자리: 화면 밖이거나 벽 너머
func _spot(kind: String, far: Array) -> Vector2:
	if kind == "crow":
		# 쓰러진 것이 있으면 그 곁에 내려앉아요
		var bodies: Array = view.fallen()
		for a: Animal in get_children():
			if a.dead() and float(a.info()["r"]) > 7.0:
				bodies.append(a.position)
		bodies.shuffle()
		for p: Vector2 in bodies:
			var d := p.distance_to(player.position)
			if d > 330.0 and d < 1300.0 and world.is_open(world.cell_of(p)):
				return p
	for i in 24:
		var at := player.position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(far[0], far[1])
		var cell := world.cell_of(at)
		var t := world.tile_at(cell)
		if world.is_settlement(cell) or world.is_my_zone(cell) or world.parked.has(cell):
			continue
		match kind:
			"rat":
				if t != "f" and not (t == "." and _rng.randf() < 0.3):
					continue
			"cat":
				if not world.is_open(cell):
					continue
			"deer", "gorani", "boar", "sheep", "cow", "horse", "pig":
				if t != "," and t != ":":
					continue
			_:
				if not world.is_open(cell):
					continue
		if _hidden(kind, world.center_of(cell)):
			return world.center_of(cell)
	return Vector2.INF


## 저절로 나타나는 무리. 따라온 놈들도 첫 놈처럼 멀고 안 보이는 데에 놓아요
func appear(kind: String, at: Vector2, n: int) -> Array[Animal]:
	var out := release(kind, at, n)
	for a in out:
		if not _hidden(kind, a.position):
			a.position = at
	return out


## 갑자기 나타나도 어색하지 않은 자리인지: 충분히 멀고, 쥐와 고양이는 눈에 안 보이는 데
func _hidden(kind: String, at: Vector2) -> bool:
	return at.distance_to(player.position) >= float(HERDS[kind]["far"][0]) and not (kind in ["rat", "cat"] and view.sight.sees(at))


## 한 무리를 풀어놔요
func release(kind: String, at: Vector2, n: int) -> Array[Animal]:
	_herd += 1
	var out: Array[Animal] = []
	for i in n:
		var pos := at
		for j in 8:
			var p := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 60.0 if i > 0 else 1.0)
			if world.can_stand(p, 10.0, 0):
				pos = p
				break
		var a := make({"deer": "doe", "lion": "lioness"}.get(kind, kind) if i > 0 else kind, pos, _herd, {})
		a.home = at
		out.append(a)
	return out


## 한 마리를 세워요. rec = 기르는 놈의 기록 (들짐승은 비워요)
func make(kind: String, pos: Vector2, herd: int, rec: Dictionary) -> Animal:
	var a := Animal.new()
	a.world = world
	a.player = player
	a.kind = kind
	a.herd = herd
	a.rec = rec
	a.position = pos
	add_child(a)
	return a
