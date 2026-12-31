class_name Nightwatch
extends Node
## 밤을 지키는 것들: 움직이면 켜지는 투광등, 마당등, 뚫리면 울리는 종. 장치 자체는 fixture.gd의 KINDS에 있어요.
## 빛은 나만 보는 것이 아니에요. 어두울수록 멀리서 어슬렁거리던 놈들이 불 켜진 쪽으로 걸어와요.

const SEES := 430.0                # 투광등의 눈이 앞을 보는 거리
const STAY := 9.0                  # 아무도 없어도 켜져 있는 시간
const LURE := {"flood": 1050.0, "yardlamp": 520.0}      # 빛이 좀비를 부르는 거리 (아주 어두울 때)
const SMOKE := 950.0               # 굴뚝 연기가 보이는 거리
const EARSHOT := 900.0             # 종이 지키는 둘레
const TOLL := 7.0                  # 종이 흔들리는 시간
const LOUD := 760.0                # 종소리가 퍼지는 거리

var world: WorldMap
var player: Player
var _beat := 0.0
var _call := 0.0
var _ring := {}                    # 울리는 종 → [남은 시간, 다음 소리까지]


func _ready() -> void:
	world.door_broken.connect(func(c: Vector2i) -> void: alarm(world.center_of(c), "문이 뚫렸다"))
	world.wall_broken.connect(func(e: Vector3i) -> void: alarm(Carpentry.middle(e), "벽이 뚫렸다"))
	world.barricade_broken.connect(func(c: Vector2i) -> void: alarm(world.center_of(c), "바리케이드가 무너졌다"))
	world.fence_broken.connect(func(c: Vector2i) -> void: alarm(world.center_of(c), "담이 뚫렸다"))
	world.rattled.connect(func(c: Vector2i) -> void: alarm(world.center_of(c), ""))


func _process(delta: float) -> void:
	_toll(delta)
	_beat -= delta
	if _beat > 0.0:
		return
	var step := 0.2 - _beat
	_beat = 0.2
	_call -= step
	var calling := _call <= 0.0
	if calling:
		_call = 3.0
	if world.floors.now != 0 or world.deep:
		return
	for c: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "U" and f["kind"] == "hearth" and f["n"] > 0.0 and calling:
			_lure(world.center_of(c), SMOKE * clampf(1.0 - world.darkness * 2.0, 0.0, 1.0) * (1.0 - 0.7 * world.fog), 0.12)      # 낮에는 굴뚝 연기가 멀리서 보여요
		if f["type"] != "U" or not LURE.has(f["kind"]):
			continue
		if f["kind"] == "flood":
			_look(c, f, step)
		if calling and Fixture.lit(world, c, f):
			_lure(world.center_of(c), LURE[f["kind"]] * clampf((world.darkness - 0.2) / 0.6, 0.0, 1.0) * lerpf(1.0, 0.35, world.fog))


## 투광등 하나. tag가 ""면 움직이는 것이 있을 때만, "on"이면 늘, "off"면 꺼 둬요
func _look(c: Vector2i, f: Dictionary, step: float) -> void:
	var was: bool = f["on"]
	if f["tag"] == "":
		if world.darkness > 0.15 and world.power_at(c) and _sees(c, Vector2(Movers.SIDES[int(f["rot"])])):
			f["n"] = STAY
		else:
			f["n"] = maxf(0.0, f["n"] - step)
	f["on"] = f["tag"] == "on" or f["tag"] == "" and f["n"] > 0.0
	if f["on"] != was:
		if world.power_at(c):
			Sfx.play("clack", world.center_of(c), -4.0, 1.5)
		world.touch(c)


## 앞쪽에 움직이는 것이 있는지. 가만히 선 것은 못 봐요
func _sees(c: Vector2i, way: Vector2) -> bool:
	var at := world.center_of(c)
	if player.level == 0 and player.moving and _within(at, way, player.position):
		return true
	for group: String in ["zombies", "raiders", "residents", "customers", "animals"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if (n.get("level") == null or n.get("level") == 0) and n.get("moving") != false and _within(at, way, n.position):
				return true
	return false


func _within(at: Vector2, way: Vector2, pos: Vector2) -> bool:
	var to := pos - at
	var d := to.length()
	return d < SEES and (d < 70.0 or to.dot(way) > d * 0.5)


## 불빛이나 연기를 본 놈들이 하나둘 돌아서요
func _lure(at: Vector2, r: float, odds := 0.3) -> void:
	if r < 60.0:
		return
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.get("level") == 0 and z.get("state") == Zombie.State.WANDER and z.position.distance_to(at) < r and randf() < odds:
			z.alert(at + Vector2(randf_range(-60, 60), randf_range(-60, 60)))


# ---------------------------------------------------------------- 종

## 이 자리에서 무슨 일이 났어요. 가까운 종이 울려요. 울린 종의 칸을 돌려줘요
func alarm(at: Vector2, what: String) -> Vector2i:
	var best := Fixture.NONE
	var near := EARSHOT
	for c: Vector2i in world.facilities:
		if Fixture.at(world, c).get("kind", "") == "bell" and world.center_of(c).distance_to(at) < near:
			near = world.center_of(c).distance_to(at)
			best = c
	if best == Fixture.NONE or _ring.has(best) or player.level > 0:
		return best
	ring(best)
	if what != "" and player.position.distance_to(world.center_of(best)) < 1600.0:
		player.message.emit("종이 울린다. %s에서 %s" % [Snares.toward(player.position, at), what])
	return best


func ring(c: Vector2i) -> void:
	_ring[c] = [TOLL, 0.0]
	world.make_noise(world.center_of(c), LOUD)
	# 듣고 뛰쳐나와 함께 막아요
	for r: Node2D in get_tree().get_nodes_in_group("residents"):
		if r.position.distance_to(world.center_of(c)) < LOUD:
			r._rally = maxf(r._rally, 14.0)


func _toll(delta: float) -> void:
	for c: Vector2i in _ring.keys():
		var r: Array = _ring[c]
		r[0] -= delta
		r[1] -= delta
		if r[0] <= 0.0 or Fixture.at(world, c).get("kind", "") != "bell":
			_ring.erase(c)
		elif r[1] <= 0.0:
			r[1] = 0.62
			Sfx.play("toll", world.center_of(c), 2.0)


## 종이 지금 기운 쪽: 0 가운데, 1과 2는 양옆
func swing(c: Vector2i, t: float) -> int:
	if not _ring.has(c):
		return 0
	var s := sin(t * 10.0)
	return 0 if absf(s) < 0.35 else 1 if s > 0.0 else 2


# ---------------------------------------------------------------- 땅에 번지는 빛 (iso_view.gd)

static func glow(v: IsoView) -> void:
	var w := v.world
	if w.darkness < 0.05 or w.floors.now != 0 or not Art.has("pool"):
		return
	var e := Art.at("pool")
	for c: Vector2i in w.facilities:
		var f: Dictionary = w.facilities[c]
		if f["type"] != "U" or not LURE.has(f["kind"]) or not Fixture.lit(w, c, f):
			continue
		var at := Vector2(c) + Vector2(0.5, 0.5)
		var r := 190.0
		var col := Color("ffdca0")
		if f["kind"] == "flood":
			at += Vector2(Movers.SIDES[int(f["rot"])]) * 3.6
			r = 270.0
			col = Color("dfeaff")
		var p := v._iso_t(at.x, at.y)
		col.a = 0.5 * w.darkness
		v._m = v._batch
		v._m.quad(e, PackedVector2Array([p + Vector2(-r, -r * 0.5), p + Vector2(r, -r * 0.5), p + Vector2(r, r * 0.5), p + Vector2(-r, r * 0.5)]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), col)
