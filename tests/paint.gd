extends "res://tests/tailor.gd"
## 차 꾸미기: 칠과 무늬(paintwork.gd), 지붕 기관총(roofgun.gd), 두 바퀴 철판(plating.gd)
var mine: Vehicle = null
func car_job(p, name: String) -> Dictionary:
	if is_instance_valid(mine) and p.vehicle == null: p.near_vehicle = mine
	for j in Bench.jobs(p)["car"]: if j["name"] == name: return j
	return {}
func do_car(p, name: String, bind := "") -> String:
	var j := car_job(p, name)
	if j.is_empty(): return "no such job"
	var said: String = Bench.start(p, j, bind, false); await work(p, 0.15); return said
func beside(m, kind: String) -> Array:
	var p = await stock(m); p.god = true; m.world.rain = 0.0; for v in m.vehicles.get_children(): v.queue_free()
	await wait(0.1); var v = car_at(m, kind, p.position + Vector2(0, -80)); await wait(0.2); mine = v; return [p, v]
func coats(m) -> void:
	# 모든 차에 그림이 있는지
	var gaps := []; var thin := {}; for kind in Paintwork.BODIES: for art in Paintwork.ARTS: for way in 32:
		var c := Vehicle.new(); c.kind = kind; c.art = art; c.paint = "s_blue"; c.hp = 9.0
		for one in Paintwork.looks(c, way):
			if Art.ready() and not Art.has(one[0]):
				if "solid" in one[0]: gaps.append(one[0])
				else: thin[one[0].get_slice("/", 0)] = thin.get(one[0].get_slice("/", 0), 0) + 1
		c.free()
	for k in thin: ok(thin[k] < 8, "%s is missing from %d sides" % [k, thin[k]])      # 상어 이빨은 뒤에서 안 보여요
	ok(gaps.is_empty(), "every coat is drawn: %s" % [gaps.slice(0, 5)])
	for b in Paintwork.COLORS: ok(Bench.BINDS.has(b) and Items.LIST.has(Bench.BINDS[b]["cost"].keys()[0]) and Figure.has(Bench.BINDS[b]["cost"].keys()[0]) or not Art.ready(), b)
	var got := {}; for list in [Items.LOOT, Items.GROWING]: for kind in list: for e in list[kind]: got[e[0]] = true
	for b in Paintwork.COLORS: ok(got.has(Bench.BINDS[b]["cost"].keys()[0]), "found somewhere: " + b)
	var two = await beside(m, "car"); var p = two[0]; var v = two[1]; p.stuff = {"sprayblue": 2}; var old: Color = Paintwork.color(v)
	ok(await do_car(p, "차 전체 칠하기", "s_blue") == "재료가 모자란다", "three cans for a car"); p.stuff["sprayblue"] = 4
	ok(await do_car(p, "차 전체 칠하기", "s_blue") == "", "painting"); ok(v.paint == "s_blue" and p.stuff["sprayblue"] == 1 and Paintwork.color(v) != old, "blue now: %s" % p.stuff)
	m.world.rain = 0.6; ok(car_job(p, "불길 그리기")["why"] != "" or m.world.roof_of(m.world.cell_of(v.position)) > 0, "not in the rain"); m.world.rain = 0.0
	p.stuff.merge({"sprayred": 2, "sprayyellow": 2, "ducttape": 1}, true); ok(await do_car(p, "불길 그리기") == "" and v.art == "flames", "flames"); ok(car_job(p, "불길 그리기").is_empty(), "not twice")
	ok(await do_car(p, "두 줄 긋기", "s_red") == "" and v.art == "stripe" and v.ink == "s_red", "stripes over it")
	var d: Dictionary = v.to_record(); var w := Vehicle.new(); w.from_record(JSON.parse_string(JSON.stringify(d))); ok(w.paint == "s_blue" and w.art == "stripe" and w.ink == "s_red", "remembered"); w.free()
	p.stuff.merge({"soju": 1}); p.bandages = 1; ok(await do_car(p, "무늬 지우기") == "" and v.art == "" and v.paint == "s_blue", "wiped off")
	v.hp = 0.0; ok(Paintwork.jobs(p, v).is_empty(), "no painting wrecks")
	var bike = car_at(m, "bicycle", p.position + Vector2(60, 40)); await wait(0.1); mine = bike; p.stuff["spraypink"] = 1; ok(await do_car(p, "차 전체 칠하기", "s_pink") == "" and bike.paint == "s_pink", "one can for a bicycle"); ok(car_job(p, "불길 그리기").is_empty(), "too thin for flames")
	m.hud.craft.show_cat("car"); await wait(0.3)
func roof(m) -> void:
	var two = await beside(m, "pickup"); var p = two[0]; var v = two[1]
	for kind in Roofgun.MOUNT: ok(Vehicle.KINDS.has(kind) and Plating.can(kind, "gunmount"), kind)
	ok(not Plating.can("bus", "bikeshield") and not Plating.can("motorcycle", "rack") and not Plating.can("sports", "gunmount"), "each its own")
	p.stuff.merge({"steel": 4, "wrench": 1}, true); p.scrap = 9; p.parts = 9; p.give_weapon("k3"); p.mags["k3"] = 7; p.ammo = {"556": 150}; p.gun_mods["k3"] = {"sight": "reddot"}
	ok(car_job(p, "K3 얹기").is_empty(), "needs a mount"); ok(await do_car(p, "기관총 받침", "bolt") == "", "the mount"); ok(Plating.on(v, "roof") == "gunmount", "on the roof")
	ok(await do_car(p, "K3 얹기") == "" and v.mg.get("id") == "k3" and not p.weapons.has("k3") and v.mg["mag"] == 7, "gun up: %s" % v.mg); ok(car_job(p, "기관총 받침 떼어 내기")["why"] != "", "gun first")
	var w := Vehicle.new(); w.from_record(JSON.parse_string(JSON.stringify(v.to_record()))); ok(w.mg["id"] == "k3" and w.mg["mag"] == 7 and w.mg["mods"].has("sight"), "saved"); w.free()
	# 내가 쏘기
	quiet(m); p.position = v.position; p.vehicle = v; v.rider = p; v.aim = 0.0; var z = m.make_zombie_at(v.position + Vector2(220, 0)); z.set_process(false); z.set_physics_process(false); z.health = 60.0
	v.gunner = p; for i in 7: v.reload = 0.0; Roofgun.shoot(p, v)
	ok(v.mg["mag"] == 0 and (not is_instance_valid(z) or z.health < 60.0), "seven rounds"); v.reload = 0.0; Roofgun.shoot(p, v); ok(v.mg_load > 0.0 and p.ammo["556"] == 150, "a new belt"); v.mg_load = 0.01; Roofgun.tick(p, v, 0.1, false); ok(v.mg["mag"] == 100 and p.ammo["556"] == 50, "loaded: %s" % v.mg)
	ok(Roofgun.tick(p, v, 0.1, true) and v.gunner == p, "I am up"); ok(not Roofgun.tick(p, v, 0.1, false) and v.gunner == null, "and down again")
	p.god = false; var hit := [0, 0]
	for k in 2: p.manning = k == 1; for i in 60: p.health = 100.0; p.wounds = {}; v.hp = v.stats()["hp"]; p.hurt(8.0, "", false, "zombie"); hit[k] += int(p.health < 100.0)
	p.manning = false; p.god = true; p.health = 100.0; p.wounds = {}; print(hit); ok(hit[0] == 0 and hit[1] > 12 and hit[1] < 42, "bare up there %s" % [hit])
	# 동료가 맡기
	quiet(m); var f = p.company.meet(p.position + Vector2(40, 0), false); f._hide(true); var y = m.make_zombie_at(v.position + Vector2(0, 200)); y.set_process(false); y.set_physics_process(false); y.health = 40.0
	for i in 30: v.reload = 0.0; Roofgun.tick(p, v, 0.05, false)
	ok(v.gunner == f and v.mg["mag"] == 100, "holds fire at the ones that have not seen us"); y.state = Zombie.State.CHASE
	for i in 60: v.reload = 0.0; Roofgun.tick(p, v, 0.05, false)
	ok(v.mg["mag"] < 100 and (not is_instance_valid(y) or y.health < 40.0), "the friend shoots: %d" % v.mg["mag"]); await wait(0.3)
	p.vehicle = null; v.rider = null; v.gunner = null; p.position = v.position + Vector2(0, 70); ok(await do_car(p, "K3 내리기") == "" and p.weapons.has("k3") and v.mg.is_empty() and p.gun_mods["k3"].has("sight"), "taken down")
	v.mg = {"id": "k3", "mag": 3, "left": 1, "mods": {}}; Plating.rub(v, "roof", 9.0); ok(v.mg.is_empty() and m.world.loot[Vector3i(m.world.cell_of(v.position).x, m.world.cell_of(v.position).y, 0)]["items"].has("w:k3"), "falls off with the mount")
func bikes(m) -> void:
	var gaps := []; for kind in Plating.BIKES: for id in Plating.PIECES: if Plating.can(kind, id): for way in 32: for on in ["", "_on"]:
		var look := "v_arm_%s_%s%s/%d" % [kind, id, on, way]; if Art.ready() and not Art.has(look): gaps.append(look)
	ok(gaps.is_empty(), "drawn %s" % [gaps.slice(0, 4)])
	var two = await beside(m, "motorcycle"); var p = two[0]; var v = two[1]; p.stuff.merge({"steel": 6, "spike": 8, "wrench": 1, "leather": 3, "rope": 2}, true); p.scrap = 20; p.parts = 9; var room: float = v.trunk_cap()
	for name in ["앞 방패", "대못 박은 방패", "다리 철판", "가죽 짐가방"]: var binds: Array = car_job(p, name).get("binds", []); ok(await do_car(p, name, "bolt" if not binds.is_empty() else "") == "", name)
	ok(v.armor.size() == 3 and Plating.on(v, "front") == "bikespikes" and v.trunk_cap() == room + 28.0, "%s" % v.armor); print(Plating.words(v)); ok(car_job(p, "쇠범퍼").is_empty(), "no car parts")
	var w := Vehicle.new(); w.from_record(JSON.parse_string(JSON.stringify(v.to_record()))); ok(w.armor.size() == 3, "saved"); w.free()
	quiet(m); p.position = v.position; p.vehicle = v; v.rider = p; p.god = false; var hit := [0, 0]; var fit: Dictionary = v.armor.duplicate(true)
	for k in 2: for i in 100: v.armor = fit.duplicate(true) if k == 1 else {}; p.health = 100.0; p.wounds = {}; v.hp = v.stats()["hp"]; p.hurt(8.0, "", false, "zombie"); hit[k] += int(p.health < 100.0)
	print(hit); ok(hit[0] == 100 and hit[1] > 18 and hit[1] < 55, "plates take the blows %s" % [hit]); p.god = true; p.health = 100.0; p.wounds = {}
	var kept := []; for k in 2:
		v.armor = fit.duplicate(true) if k == 1 else {}; v.hp = v.stats()["hp"]; v.speed = 600.0; v.heading = Vector2.RIGHT; var z = m.make_zombie_at(v.position + Vector2(20, 0)); z.set_process(false); z.set_physics_process(false); z.health = 300.0; v._ram(v.stats()); kept.append(v.speed); z.queue_free(); await wait(0.05)
	ok(kept[1] > kept[0] * 1.3, "runs one down without falling over: %s" % [kept]); await wait(0.3)
