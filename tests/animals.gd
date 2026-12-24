extends "res://tests/base.gd"
## 짐승에 관한 시험. 어느 것이든 좀비가 없는 빈터에서 해요
func field(m) -> Vector2:
	m.wildlife.auto = false
	for z in m.zombies.get_children(): z.free()
	m.cycle.set_process(false); m.world.darkness = 0.0; m.world.rain = 0.0; m.weather.set_process(false)
	var c := yard(m, 14, 10)
	m.player.position = m.world.center_of(c + Vector2i(1, 5)); m.player.light_on = false
	await wait(0.1)
	return m.world.center_of(c)
func at(m, o: Vector2, x: int, y: int) -> Vector2: return o + Vector2(x, y) * 48.0
## 새 떼: 다가가면 한꺼번에 날아오르고, 그 소리가 나요
func birds(m) -> void:
	var o := await field(m)
	var heard := []
	m.world.noise.connect(func(p: Vector2, r: float) -> void: heard.append([p, r]))
	var flock: Array = m.wildlife.release("pigeon", at(m, o, 9, 5), 5)
	await wait(0.8)
	ok(flock.all(func(a) -> bool: return a.state != Animal.State.FLY), "calm while I stand far off")
	m.player.position = flock[0].position + Vector2(-60, 0); m.player.moving = true
	await wait(0.9)
	ok(flock.all(func(a) -> bool: return a.state == Animal.State.FLY), "whole flock takes off")
	ok(heard.any(func(h: Array) -> bool: return h[1] == Animal.FLAP_NOISE), "taking off is heard")
	ok(heard.filter(func(h: Array) -> bool: return h[1] == Animal.FLAP_NOISE).size() == 1, "one sound for the flock")
	ok(flock[0].lift > 0.4, "off the ground: %.2f" % flock[0].lift)
	ok(not flock[0] in m.player._foes(), "cannot be hit in the air")
	# 좀비가 다가가도 날아올라요
	var two: Array = m.wildlife.release("crow", at(m, o, 9, 5), 3)
	m.player.position = at(m, o, 1, 9) + Vector2(-1100, 0); m.player.set_process(false)
	var z = m.make_zombie_at(two[0].position + Vector2(40, 0)); z.set_process(false)
	await wait(0.8)
	ok(two.all(func(a) -> bool: return a.state == Animal.State.FLY), "a zombie startles crows")
## 사슴: 기척에 떼로 달아나고, 잡아서 손질하면 고기
func hunt(m) -> void:
	var o := await field(m)
	var herd: Array = m.wildlife.release("deer", at(m, o, 9, 5), 3)
	ok(herd[0].kind == "deer" and herd[1].kind == "doe", "one stag leads does")
	m.player.set_process(false); m.player.moving = false; m.player.sprinting = false
	m.player.position = herd[0].position - Vector2(280, 0)
	await wait(0.6)
	ok(herd.all(func(a) -> bool: return a.state != Animal.State.FLEE), "standing still they do not notice")
	m.player.sprinting = true; m.player.moving = true
	var d0: float = herd[0].position.distance_to(m.player.position)
	await wait(1.0)
	ok(herd.all(func(a) -> bool: return a.state == Animal.State.FLEE) and herd[0].position.distance_to(m.player.position) > d0 + 100.0, "running at them scatters the herd")
	m.player.sprinting = false; m.player.moving = false; m.player.set_process(true)
	var deer = herd[0]
	deer.hurt(500.0, m.player.position)
	ok(deer.dead() and not deer.is_in_group("prey"), "killed")
	m.player.position = deer.position + Vector2(20, 0); await wait(0.15)
	ok(m.player.near_animal == deer, "carcass in reach")
	m.player.weapons = {"club": 60}; m.player.food = 0
	m.player.carve(deer)
	ok(m.player.food == 3, "no blade, half the meat: %d" % m.player.food)
	var doe = herd[1]; doe.hurt(500.0, m.player.position); m.player.weapons["knife"] = 50; m.player.food = 0
	m.player.carve(doe); ok(m.player.food == 5, "with a knife all of it: %d" % m.player.food)
	await wait(0.8); ok(not is_instance_valid(doe) or doe.is_queued_for_deletion(), "stripped carcass is cleared")
	# 덫에 걸려요
	var g: Array = m.wildlife.release("gorani", at(m, o, 7, 5), 1)
	m.world.place_trap(m.world.cell_of(g[0].position)); g[0]._go(0.02, 50.0, Vector2.RIGHT)
	ok(g[0].health < g[0].max_health and g[0].stun > 1.0 or g[0].dead(), "a snare holds it: %.0f" % g[0].health)
## 멧돼지: 경고하고, 물러서면 그만두고, 버티면 들이받아요
func boar(m) -> void:
	var o := await field(m)
	var b = m.wildlife.release("boar", at(m, o, 9, 5), 1)[0]
	m.player.set_process(false)
	m.player.moving = true; m.player.position = b.position - Vector2(110, 0)
	await wait(0.7)
	ok(b.state == Animal.State.STALK, "snorts a warning first")
	m.player.position = b.position - Vector2(400, 0)
	await wait(1.8)
	ok(b.state in [Animal.State.IDLE, Animal.State.WANDER] and m.player.health == 100.0, "backs off if I do")
	m.player.position = b.position - Vector2(100, 0)
	await wait(3.2)
	ok(m.player.health < 100.0, "charges if I stay: %.0f" % m.player.health)
	b.hurt(60.0, m.player.position); ok(b._angry > 0.0, "wounded, it turns on me")
## 들개: 배고픈 떼만 덤비고, 겁먹으면 다 달아나요
func pack(m) -> void:
	var o := await field(m)
	m.player.set_process(false); m.player.moving = true
	var fed: Array = m.wildlife.release("stray", at(m, o, 9, 5), 3)
	for a in fed: a.hungry = false
	m.player.position = fed[0].position - Vector2(260, 0)
	await wait(1.2)
	ok(fed.all(func(a) -> bool: return a.state != Animal.State.HUNT), "a fed pack leaves me alone")
	for a in fed: a.hungry = true
	await wait(1.0)
	ok(fed.any(func(a) -> bool: return a.state == Animal.State.STALK or a.state == Animal.State.HUNT), "a hungry one stalks me")
	for a in fed: a._t = 0.0
	await wait(3.5)
	ok(m.player.health < 100.0, "and bites: %.0f" % m.player.health)
	m.player.health = 100.0
	fed[0].hurt(500.0, m.player.position); m.world.make_noise(m.player.position, 700.0)
	await wait(0.5)
	ok(fed.slice(1).all(func(a) -> bool: return a.state == Animal.State.FLEE), "a gunshot and a dead mate drive them off")
	# 좀비와도 싸워요
	for a in fed: a.free()
	m.player.position += Vector2(-1100, 0)
	var dogs: Array = m.wildlife.release("stray", at(m, o, 9, 5), 3)
	var z = m.make_zombie_at(dogs[0].position + Vector2(50, 0)); z.set_process(false)
	await wait(2.5)
	ok(z.health < 100.0, "strays fight zombies: %.0f" % z.health)
	# 좀비도 짐승을 노려요
	for a in dogs.slice(1): a.free()
	dogs[0].set_process(false); dogs[0].position = z.position + Vector2(18, 0); m.player.position = z.position + Vector2(-900, 0)
	z.set_process(true); z.health = 100.0
	await wait(2.0); ok(dogs[0].health < dogs[0].max_health, "zombies go for animals: %.0f" % dogs[0].health)
## 저절로 나타나고, 멀어지면 거둬요
func wild(m) -> void:
	await field(m)
	m.wildlife.auto = true
	var seen := {}
	for i in 60:
		for k in m.wildlife._wait: m.wildlife._wait[k] = 0.0
		m.wildlife._populate()
		for a in m.wildlife.get_children(): seen[a.kind] = true
		ok(m.wildlife.get_child_count() <= Wildlife.MOST + 8, "not too many") if i == 59 else null
	ok(seen.has("pigeon") and seen.has("crow"), "city birds by day: %s" % [seen.keys()])
	ok(not seen.has("deer"), "no deer downtown")
	for a in m.wildlife.get_children():
		if a.position.distance_to(m.player.position) < 250.0: ok(false, "popped up in my face: " + a.kind)
	m.wildlife.auto = false
	m.player.position += Vector2(6000, 0); await wait(1.5)
	ok(m.wildlife.get_children().filter(func(a) -> bool: return a.position.distance_to(m.player.position) > 1800.0).is_empty(), "left behind ones are gone")
	# 들판
	var p: Region = m.world.plan
	var key := Vector2i(-1, -1)
	for i in p.kind.size():
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if p.kind[i] == Region.WILD and not p.places.has(k) and not p.is_wet(k) and k.x > 3 and k.y > 3: key = k; break
	m.player.position = m.world.center_of(key * 64 + Vector2i(32, 32)); await wait(1.6)
	for a in m.wildlife.get_children(): a.free()
	seen = {}
	for i in 80:
		for k in m.wildlife._wait: m.wildlife._wait[k] = 0.0
		m.wildlife._populate()
		for a in m.wildlife.get_children(): seen[a.kind] = true
	ok(seen.has("deer") and seen.has("gorani") and not seen.has("pigeon"), "game in the fields: %s" % [seen.keys()])
	# 새 소리들이 다 만들어졌는지
	for i in 60:
		if m.wildlife._job < 0: break
		await wait(0.1)
	for id in ["flap", "caw", "growl", "scream", "clatter"]: ok(m.sfx._streams.has(id) and m.sfx._streams[id].data.size() > 1000, "sound " + id)
## 차로 치면 짐승도 차도 다쳐요
func roadkill(m) -> void:
	var o := await field(m)
	var v = m._make_vehicle({"id": "t1", "kind": "car", "x": at(m, o, 2, 5).x, "y": at(m, o, 2, 5).y, "dir": 0.0, "fuel": 100.0, "hp": 320.0})
	var deer = m.wildlife.release("deer", at(m, o, 9, 5), 1)[0]; deer.set_process(false)
	m.player.vehicle = v; v.rider = m.player; v.speed = 600.0; m.player.set_process(false)
	for i in 40:
		v.step(0.02, 1.0, 0.0)
		if deer.dead(): break
	ok(deer.dead(), "hit by a car"); ok(v.hp < 320.0, "the car is dented: %.0f" % v.hp)
