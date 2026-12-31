class_name Blast
extends Node
## 포탄이나 로켓탄 하나: 잠시 날아가다가 떨어져 터져요. 가까울수록 크게 다치고, 문과 바리케이드, 세워 둔 차도 부서져요.

var _at := Vector2.ZERO
var _r := 100.0
var _power := 100.0
var _wait := 0.0
var _world: WorldMap


static func drop(from: Node2D, at: Vector2, r: float, power: float, wait: float) -> void:
	var b := Blast.new()
	b._at = at
	b._r = r
	b._power = power
	b._wait = wait
	b._world = from.get("world")
	from.get_parent().add_sibling(b)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		set_process(false)
		_go()
		queue_free()


func _go() -> void:
	var tree := get_tree()
	Sfx.play("boom", _at)
	_world.make_noise(_at, 1500.0)
	tree.call_group("fx_view", "explode", _at, _r)
	tree.call_group("fx_shake", "shake", 10.0)
	for group in ["zombies", "raiders", "residents", "customers", "animals", "player"]:
		for n: Node2D in tree.get_nodes_in_group(group):
			var d := n.position.distance_to(_at)
			if d > _r or int(n.get("level") if n.get("level") != null else 0) != 0:
				continue
			var got := _power * (1.0 - 0.75 * d / _r)
			if n is Player:
				n.hurt(minf(got * 0.4, 45.0 if n.vehicle != null else 200.0), "", true)
			elif n is Zombie or n is Raider or n is Animal:
				n.hurt(got, _at)
			else:
				n.call("hurt", got)
	# 건물 벽은 버티지만 문과 바리케이드, 세워 둔 차는 부서져요
	var done := {}
	var here := _world.cell_of(_at)
	var far := int(_r / WorldMap.TILE)
	# 부서지지 않을 만큼 떨어진 문과 울타리와 나무도 바람에 덜컹거려요
	for dy in range(-far * 2, far * 2 + 1):
		for dx in range(-far * 2, far * 2 + 1):
			var c := here + Vector2i(dx, dy)
			var gap := Vector2(dx, dy).length() * WorldMap.TILE / (_r * 2.0)
			if gap < 1.0 and "dtFB".contains(_world.tile_at(c)):
				_world.jolted.emit(c, 1.7 * (1.0 - gap))
	if _power >= 60.0:
		tree.call_group("player", "ignite_near", _at)
	Carpentry.shake(_world, _at, _r, _power)
	Snares.blow(_world, _at, _r)
	for dy in range(-far, far + 1):
		for dx in range(-far, far + 1):
			var c := here + Vector2i(dx, dy)
			if Vector2(dx, dy).length() * WorldMap.TILE > _r or not (_world.can_bash(c) or _world.tile_at(c) == "J"):
				continue
			if _world.parked.has(c):
				if done.has(_world.parked[c]):
					continue
				done[_world.parked[c]] = true
			_world.damage_barrier(c, _power)
