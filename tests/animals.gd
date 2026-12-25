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
	ok(m.player.stuff.get("meat", 0) == 3, "no blade, half the meat: %d" % m.player.stuff.get("meat", 0))
	var doe = herd[1]; doe.hurt(500.0, m.player.position); m.player.weapons["knife"] = 50; m.player.stuff = {}
	m.player.carve(doe); ok(m.player.stuff.get("meat", 0) == 5, "with a knife all of it: %d" % m.player.stuff.get("meat", 0))
	await wait(0.8); ok(not is_instance_valid(doe) or doe.is_queued_for_deletion(), "stripped carcass is cleared")
	# 덫에 걸려요
	var g: Array = m.wildlife.release("gorani", at(m, o, 7, 5), 1)
	m.world.place_trap(m.world.cell_of(g[0].position)); g[0]._go(0.02, 50.0, Vector2.RIGHT)
	ok(g[0].health < g[0].max_health and g[0].stun > 1.0 or g[0].dead(), "a snare holds it: %.0f" % g[0].health)
## 멧돼지: 경고하고 비켜 가요. 먼저 때리면 들이받아요
func boar(m) -> void:
	var o := await field(m)
	var b = m.wildlife.release("boar", at(m, o, 9, 5), 1)[0]
	m.player.set_process(false)
	m.player.moving = true; m.player.position = b.position - Vector2(110, 0)
	await wait(0.7)
	ok(b.state == Animal.State.STALK, "snorts a warning first")
	await wait(3.2)
	ok(m.player.health == 100.0 and b.position.distance_to(m.player.position) > 130.0, "then goes its own way: %.0f" % b.position.distance_to(m.player.position))
	b._rest(); b.position = at(m, o, 8, 5); b.home = b.position; m.player.position = b.position - Vector2(90, 0)
	b.hurt(30.0, m.player.position); ok(b._angry > 0.0, "struck, it turns on me")
	for i in 60:
		await wait(0.1)
		if m.player.health < 100.0: break
	ok(m.player.health < 100.0, "and charges: %.0f" % m.player.health)
	for kind in Animal.KINDS:
		if Animal.KINDS[kind]["mind"] in ["boar", "pack", "stalker"]: ok(Animal.KINDS[kind]["run"] <= Player.SPRINT_SPEED * 1.04, "%s cannot run me down at a sprint" % kind)
## 들개: 먼저 때리지 않으면 안 덤비고, 겁먹으면 다 달아나요
func pack(m) -> void:
	var o := await field(m)
	m.player.set_process(false); m.player.moving = true
	var fed: Array = m.wildlife.release("stray", at(m, o, 9, 5), 3)
	m.player.position = fed[0].position - Vector2(200, 0)
	await wait(1.5)
	ok(fed.all(func(a) -> bool: return not a.state in [Animal.State.HUNT, Animal.State.STALK]), "strays leave me alone")
	m.player.position = fed[0].position - Vector2(70, 0)
	await wait(2.5)
	ok(m.player.health == 100.0 and fed.any(func(a) -> bool: return a.state == Animal.State.FLEE or a.position.distance_to(m.player.position) > 110.0), "even up close they only back away")
	for a in fed: a._fear = 0.0; a._rest(); a.position = m.player.position + Vector2(80, 30 * fed.find(a)); a.home = a.position
	fed[0].hurt(4.0, m.player.position)
	ok(fed.all(func(a) -> bool: return a._angry > 0.0), "hit one and the pack is angry")
	for i in 80:
		await wait(0.1)
		if m.player.health < 100.0: break
	ok(m.player.health < 100.0, "and bites back: %.0f" % m.player.health)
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
	m.player.position = m.world.center_of(m.world.start_cell); await wait(0.1)      # 빈터는 들판일 수도 있어서, 시작한 동네로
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
	# 무리의 모두가 멀고 안 보이는 데서 나타나는지, 여러 번
	for kind: String in ["rat", "cat", "pigeon", "stray"]:
		var close := 0; var shown := 0; var n := 0; var far: Array = Wildlife.HERDS[kind]["far"]
		for i in 150:
			var at: Vector2 = m.wildlife._spot(kind, far)
			if not at.is_finite(): continue
			for a in m.wildlife.appear(kind, at, 3):
				n += 1; close += int(a.position.distance_to(m.player.position) < far[0]); shown += int(kind in ["rat", "cat"] and m.view.sight.sees(a.position)); a.free()
		ok(n > 50 and close == 0 and shown == 0, "%s: of %d none too close (%d) or in plain sight (%d)" % [kind, n, close, shown])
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
## 기르는 짐승 -----------------------------------------------------------------
## 바리케이드로 둘러막은 우리 (안쪽 5 x 4칸). 안쪽 왼쪽 위 칸을 돌려줘요
func pen(m, o: Vector2) -> Vector2i:
	var c: Vector2i = m.world.cell_of(o) + Vector2i(6, 2)
	for y in range(-1, 5):
		for x in range(-1, 6):
			if x < 0 or y < 0 or x > 4 or y > 3: m.world.place_barricade(c + Vector2i(x, y))
	return c
func own(m, kind: String, cell: Vector2i, heel := false):
	var r: Dictionary = m.ranch._new_rec(kind, m.world.center_of(cell), int(Ranch.FARM[kind]["grow"]))
	r["heel"] = heel
	return m.ranch._bring_out(r)
func dawn(m) -> void: m.cycle.day += 1; m.ranch._on_day(m.cycle.day)
## 먹이를 주면 따라오고, 우리에 들어오면 자리를 잡아요
func tame(m) -> void:
	var o := await field(m); var p = m.player
	var hen = m.wildlife.release("chicken", at(m, o, 9, 5), 1)[0]
	p.position = hen.position + Vector2(-40, 0); p.food = 0; await wait(0.15)
	ok(p.near_stray == hen and p.near_pet == null, "a loose hen in reach")
	ok(m.ranch.feed(hen).contains("없다") and hen.rec.is_empty(), "nothing to give")
	p.food = 1; print(m.ranch.feed(hen)); ok(not hen.rec.is_empty() and hen.rec["heel"] and p.food == 0, "a hen follows for one meal")
	ok(not hen in p._foes(), "I do not hit my own"); ok(m.goals.done.has("pet"), "goal done")
	p.set_process(false); hen.fed = 0.0; p.position = at(m, o, 1, 5); await wait(2.6)
	ok(hen.position.distance_to(p.position) < 130.0, "it walks after me: %.0f" % hen.position.distance_to(p.position))
	var horse = m.wildlife.release("horse", at(m, o, 9, 5), 1)[0]; p.feeds = 3; p.food = 5
	for i in 3: horse.fed = 0.0; ok(horse.rec.is_empty(), "a horse needs patience") if i == 2 else null; m.ranch.feed(horse)
	ok(not horse.rec.is_empty() and horse.rec["name"] != "" and p.feeds == 0 and p.food == 5, "then it is mine, fed on fodder first: %s" % horse.rec["name"])
	ok(m.ranch.feed(horse) == "", "not while still chewing")
	# 우리에 들어가면 자리를 잡아요
	var c := pen(m, o); ok(m.ranch.pen_of(c) >= 0, "closed pen")
	hen.position = m.world.center_of(c + Vector2i(1, 1)); hen.stun = 0.0; await wait(0.4)
	ok(not hen.rec["heel"], "settles once penned")
	m.ranch.call_or_leave(hen); await wait(0.3); ok(hen.rec["heel"], "but comes when called out")
	# 달려들면 놀라 달아나요
	var cow = m.wildlife.release("cow", at(m, o, 2, 8), 1)[0]
	p.position = cow.position + Vector2(-90, 0); p.sprinting = true; p.moving = true; await wait(0.6)
	ok(cow.state == Animal.State.FLEE, "running at a cow scares it")
	# 상인에게 사기
	p.sprinting = false; p.moving = false; p.money = 5000; var t = m.trader; t.reputation = 100.0; var n: int = m.ranch.count()
	var list: Array = t.catalog(4); ok(list.size() == 4 and list[0]["item"] == "feed", "livestock for sale: %s" % [list.map(func(g): return g["item"])])
	print(t.buy_gear(p, 0, 4), " / ", t.buy_gear(p, 1, 4)); ok(p.feeds == 5 and m.ranch.count() == n + 1, "bought fodder and a beast"); print(t.gear_menu_text(p, 4))
## 우리에서 지내는 하루하루: 먹고, 내고, 크고, 새끼 치고, 굶어요
func barn(m) -> void:
	var o := await field(m); var p = m.player; p.set_process(false); p.position = at(m, o, 1, 5)
	var c := pen(m, o); var w = m.world
	for y in 4:
		for x in 5: w.set_tile(c + Vector2i(x, y), ".")
	ok(w.place_facility(c, "K"), "trough"); var k: Dictionary = w.facilities[c]; k["feed"] = 20.0
	ok(m.ranch._troughs(m.ranch.pen_of(c + Vector2i(1, 0))).size() == 1, "trough belongs to the pen")
	var hen = own(m, "chicken", c + Vector2i(1, 1)); var cow = own(m, "cow", c + Vector2i(3, 2)); var ewe = own(m, "sheep", c + Vector2i(1, 3)); var pig = own(m, "pig", c + Vector2i(4, 0))
	m.ranch.rng.seed = 3; var fat: int = pig.meat
	dawn(m)
	ok(hen.rec["ready"] == 1 and cow.rec["ready"] == 1 and ewe.rec["ready"] == 0, "egg and milk by morning")
	ok(absf(k["feed"] - (20.0 - 0.25 - 2.0 - 1.0 - 1.5)) < 0.01, "they ate: %.2f left" % k["feed"])
	ok(pig.meat == fat + 1, "the pig fattens")
	p.stuff = {}; print(m.ranch.collect(hen), " / ", m.ranch.collect(cow)); ok(p.stuff.get("egg", 0) == 1 and p.stuff.get("milk", 0) == 2 and hen.rec["ready"] == 0, "gathered: %s" % p.stuff)
	k["feed"] = 24.0
	for i in 3: dawn(m)
	p.weapons = {"club": 60}; ok(m.ranch.collect(ewe).contains("날붙이") and p.wool == 0, "shearing needs a blade")
	p.weapons["knife"] = 50; m.ranch.collect(ewe); ok(p.wool == 2, "wool"); ok(ewe.size() < 1.0, "shorn")
	ok(hen.rec["ready"] == 3, "eggs pile up to three")
	# 새끼
	k["feed"] = 24.0; own(m, "chicken", c + Vector2i(2, 1)); var n: int = m.ranch.count("chicken")
	for i in 12:
		k["feed"] = 24.0; dawn(m)
		if m.ranch.count("chicken") > n: break
	ok(m.ranch.count("chicken") > n, "a chick hatches"); await wait(0.5)
	var chick = m.ranch.body(m.ranch.pets.values().filter(func(r): return Ranch.young(r))[0]["id"])
	ok(chick != null and chick.art() == "chick", "and shows up small"); var small: float = chick.max_health
	for i in 3: k["feed"] = 24.0; dawn(m)
	ok(chick.art() == "chicken" and chick.max_health > small, "it grows up")
	for i in 40: k["feed"] = 24.0; dawn(m)
	ok(m.ranch.count("chicken") <= 8 and m.ranch.count() <= Ranch.PEN_MOST, "the pen does not overflow: %d" % m.ranch.count())
	# 굶기기
	k["feed"] = 0.0; hen.rec["ready"] = 0; dawn(m); ok(hen.rec["hunger"] == 1 and hen.rec["ready"] == 0, "no food, no eggs")
	for i in 3: dawn(m)
	ok(m.ranch.count() == 0 and hen.dead(), "starved after four days")
	# 풀밭이면 사료 없이도 살아요 (겨울만 빼고)
	for y in 4:
		for x in 5:
			if Vector2i(x, y) != Vector2i.ZERO: w.set_tile(c + Vector2i(x, y), ",")
	for d in range(1, 400):
		if DayCycle.season_of(d) == 0 and DayCycle.season_of(d + 1) == 0: m.cycle.day = d; break
	var two = own(m, "sheep", c + Vector2i(2, 2)); two.rec["day"] = m.cycle.day
	w.facilities[c]["feed"] = 1.0; dawn(m); ok(two.rec["hunger"] == 0 and w.facilities[c]["feed"] > 0.5, "grazes in spring: %.2f" % w.facilities[c]["feed"])
	for d in range(1, 400):
		if DayCycle.season_of(d) == 3: m.cycle.day = d; break
	two.rec["day"] = m.cycle.day; w.facilities[c]["feed"] = 0.0; dawn(m); ok(two.rec["hunger"] == 1, "but not in winter")
## 말 타기: 달리고, 뛰어넘고, 지치고, 내리면 다시 말이 돼요
func ride(m) -> void:
	var o := await field(m); var p = m.player
	var horse = own(m, "horse", m.world.cell_of(at(m, o, 2, 5))); p.position = horse.position + Vector2(-24, 0); await wait(0.15)
	ok(p.near_pet == horse, "beside the horse"); m._touch_pet()
	ok(p.vehicle != null and p.vehicle.kind == "horse" and m.ranch.body(1) == null, "mounted"); var v = p.vehicle; p.set_process(false)
	m.world.set_tile(m.world.cell_of(at(m, o, 6, 5)), "F")
	v.heading = Vector2.RIGHT; var top := 0.0; var hop := 0.0; var x0: float = v.position.x
	for i in 58: v.step(0.02, 1.0, 0.0); v._process(0.02); top = maxf(top, v.speed); hop = maxf(hop, v.hop)
	ok(top > 450.0 and v.position.x > at(m, o, 6, 5).x + 40.0, "gallops over a fence: %.0f" % top); ok(hop > 0.1, "jumping it: %.2f" % hop)
	v.wind = 0.0; v.speed = 300.0; m.world.set_tile(m.world.cell_of(at(m, o, 6, 5)), "."); v.position = at(m, o, 1, 5)
	for i in 50: v.position = at(m, o, 1, 5); v.step(0.02, 1.0, 0.0)
	ok(v.speed < 330.0, "a winded horse slows: %.0f" % v.speed)
	v.add_cargo("plank", 3); v.speed = 0.0; p.position = v.position
	ok(SaveGame.write(m), "save in the saddle"); ok(SaveGame.read(m), "load"); v = p.vehicle
	ok(v != null and v.kind == "horse" and m.ranch._ridden == v and v.cargo.get("plank", 0) == 3, "still riding after loading")
	p.dismount(); await wait(0.5)
	var h = m.ranch.body(1); ok(p.vehicle == null and h != null and h.rec["bag"].get("plank", 0) == 3, "back on its own feet, bags kept")
	ok(m.vehicles.get_children().filter(func(x) -> bool: return x.kind == "horse").is_empty(), "no spare horse left behind")
	print(m.ranch.mount(h)); v = p.vehicle; v.damage(9999.0); await wait(0.3)
	ok(p.vehicle == null and m.ranch.count() == 0, "killed under me"); ok(m.wildlife.get_children().any(func(a) -> bool: return a.kind == "horse" and a.dead()), "the body stays")
	ok(m.world.has_loot(m.world.cell_of(m.wildlife.get_children().filter(func(a) -> bool: return a.dead())[0].position), 0) or not m.world.loot.is_empty(), "with the bags")
## 개: 길들이고, 지키고, 같이 타고, 굶으면 떠나요
func dog(m) -> void:
	var o := await field(m); var p = m.player
	p.set_process(false); p.position = at(m, o, 2, 5); p.moving = false; p.look = Vector2(1, 1)
	var d = m.wildlife.release("dog", at(m, o, 6, 5), 1)[0]; await wait(3.0)
	ok(d.position.distance_to(p.position) < 110.0, "a lost dog edges closer when I stand still: %.0f" % d.position.distance_to(p.position))
	p.feeds = 5; p.food = 3
	for i in 3: d.fed = 0.0; print(m.ranch.feed(d))
	ok(not d.rec.is_empty() and p.food == 0 and p.feeds == 5, "won over with real food"); d.fed = 0.0
	var z = m.make_zombie_at(d.position + Vector2(110, 0)); z.set_process(false); z.set_meta("seen", 1.0)
	await wait(2.6); ok(not is_instance_valid(z) or z.health < 100.0, "goes for a zombie near me"); if is_instance_valid(z): z.free()
	d.calm(); d._warned = 0.0; d.position = p.position + Vector2(40, 0)
	z = m.make_zombie_at(d.position + Vector2(330, 0)); z.set_process(false); m.view.set_process(false); z.set_meta("seen", 0.0); await wait(0.6)
	ok(d.state == Animal.State.STALK, "growls at one I cannot see: %d" % d.state)
	# 자는 동안
	p.set_process(true); p.asleep = true; z.state = Zombie.State.INVESTIGATE; z.position = p.position + Vector2(560, 0); await wait(0.9); ok(not p.asleep, "wakes me before it comes")
	z.free(); p.set_process(false); d.calm()
	# 차에 같이 타요
	var v = m._make_vehicle({"id": "t1", "kind": "car", "x": p.position.x + 60, "y": p.position.y, "dir": 0.0, "fuel": 100.0, "hp": 320.0})
	p.vehicle = v; v.rider = p; await wait(0.6); ok(d == null or not is_instance_valid(d) or m.ranch.pets.values()[0]["car"], "hops into the car")
	p.dismount(); await wait(0.6); d = m.ranch.body(m.ranch.pets.keys()[0]); ok(d != null and d.position.distance_to(p.position) < 120.0, "and out again")
	# 배고프면 떠나요
	dawn(m); ok(d.rec["hunger"] == 1, "hungry by morning"); p.food = 1; d.fed = 0.0; m.ranch.feed(d); ok(d.rec["hunger"] == 0, "a meal settles it")
	for i in 3: dawn(m)
	ok(m.ranch.count() == 0 and d.rec.is_empty() and not d.dead(), "three days unfed and it leaves")
	# 죽으면 끝
	var e = own(m, "dog", m.world.cell_of(at(m, o, 3, 5)), true); e.hurt(999.0, p.position); ok(m.ranch.count() == 0, "a dead dog is gone for good")
## 멀리 떠나 있던 우리도 돌아오면 지난 날만큼 흘러 있어요
func farpen(m) -> void:
	var o := await field(m); var p = m.player; p.set_process(false); p.position = at(m, o, 1, 5)
	var c := pen(m, o); m.world.place_facility(c, "K"); m.world.facilities[c]["feed"] = 24.0
	m.ranch.rng.seed = 11; own(m, "cow", c + Vector2i(3, 2)); own(m, "dog", c + Vector2i(1, 1)); var hen = own(m, "chicken", c + Vector2i(2, 1)); hen.rec["hunger"] = 1
	var news := []; m.ranch.notice.connect(func(t: String) -> void: news.append(t))
	await leave(m); await wait(0.5)   # 목장은 0.35초마다 치워요
	ok(m.ranch._live.is_empty() and m.ranch.count() == 3, "off the map but in the book: %d live, %d kept %s" % [m.ranch._live.size(), m.ranch.count(), news])
	m.cycle.day += 3; await wait(0.6); ok(m.ranch.pets.values()[0]["ready"] == 0, "nothing happens until I return")
	ok(SaveGame.write(m) and SaveGame.read(m), "save and load from afar"); ok(m.ranch.count() == 3, "all three kept")
	await back(m); await wait(0.6)
	ok(m.ranch._live.size() == m.ranch.count() and m.ranch.count() >= 2, "back in the pen: %d" % m.ranch.count())
	var cow: Dictionary = m.ranch.pets.values().filter(func(r) -> bool: return r["kind"] == "cow")[0]
	ok(cow["ready"] == 2 and cow["day"] == m.cycle.day, "milk waits, up to a limit"); ok(m.world.facilities[c]["feed"] < 24.0, "and the trough went down: %.1f" % m.world.facilities[c]["feed"]); print(news)
	# 울타리 밖에 두고 떠나면 없어지기 쉬워요
	m.ranch.pets.clear(); for a in m.wildlife.get_children(): a.free()
	m.ranch._live.clear()
	for i in 6: own(m, "sheep", m.world.cell_of(at(m, o, 1 + i % 3, 6 + i / 3)))
	await wait(0.5); await leave(m); await wait(0.5); m.cycle.day += 6; await back(m); await wait(0.6); ok(m.ranch.count() < 5, "strays vanish: %d left" % m.ranch.count())
