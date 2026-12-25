extends "res://tests/base.gd"
## 화면 오른쪽의 상태 그림에 관한 시험
func quiet(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.player.wounds = {}; m.player.vit.reset()
	m.set_process(true)
## 더위, 추위, 나쁜 공기, 썩는 냄새는 저마다 다른 그림이에요
func icons(m) -> void:
	quiet(m); var p = m.player; var v = p.vit; p.set_process(false); p.hunger = 40.0; await wait(0.1)
	m.set_process(false); var shows := func(id: String, lv: int) -> bool: return p.moods().any(func(x: Array) -> bool: return x[0] == id and x[1] == lv)
	p.position = m.world.center_of(yard(m, 5, 5)); p.level = 0; p.wet = 0.0; m.world.darkness = 0.0; v.thirst = 0.0; m.world.spell = "heat"; ok(not p.sheltered() and shows.call("heat", 1) and not shows.call("thirst", 1), "the sun has its own picture")
	v.thirst = 80.0; ok(shows.call("heat", 3) and shows.call("thirst", 2), "hotter when dry"); v.thirst = 0.0; m.world.spell = "cold"; ok(shows.call("cold", 1), "so does the cold"); p.wet = 50.0; ok(shows.call("cold", 3), "worse when wet"); p.wet = 0.0; m.world.spell = ""
	v.air = 30.0; v.rot = 50.0; ok(shows.call("air", 1) and shows.call("stench", 1) and not shows.call("belly", 2) and not shows.call("fever", 1), "bad air and rot too"); v.air = 0.0; v.rot = 0.0; m.set_process(true)
## 감기와 좋은 상태들 (든든함, 개운함, 약 기운)
func flu(m) -> void:
	quiet(m); var p = m.player; var v = p.vit; var w = m.world; p.set_process(false); m.set_process(false); await wait(0.1)
	var shows := func(id: String, lv: int) -> bool: return p.moods().any(func(x: Array) -> bool: return x[0] == id and x[1] == lv)
	p.position = w.center_of(yard(m, 5, 5)); p.level = 0; w.spell = ""; w.season = 0; w.rain = 0.0; p.tired = 20.0; p.hunger = 40.0; p.food_boost = 0.0
	ok(p.moods().all(func(x: Array) -> bool: return not x[0] in ["flu", "full", "rested", "meds"]), "nothing to show")
	# 한 번 젖고 말리면 괜찮고, 젖은 채로 다니면 걸려요
	p.wet = 100.0
	for i in 50: v.update(10.0); p.wet = maxf(0.0, p.wet - 12.5)
	ok(v.flu <= 0.0, "a soaking, then dry: fine (%.0f)" % v.soaked); p.wet = 100.0; var t := 0
	while v.flu <= 0.0 and t < 3000: v.update(10.0); t += 10
	ok(t > 400 and t < 1100 and shows.call("flu", 1), "wet too long: a cold after %ds" % t); var k: float = v.vigor()
	for i in 200: v.update(10.0)
	ok(v.flu > 90.0 and shows.call("flu", 3) and v.vigor() < k, "worse if I stay wet"); print(v._temperature())
	# 재채기 소리에 좀비가 와요. 자는 동안에는 안 해요
	var heard := [0, 0.0]; var ear := func(_at: Vector2, r: float) -> void: heard[0] += 1; heard[1] = r
	w.noise.connect(ear); p.wet = 0.0; v._sneeze = 0.0; v.update(0.1); ok(heard[0] == 1 and heard[1] > 180.0, "sneezes: %s" % [heard]); p.asleep = true; v._sneeze = 0.0; v.update(0.1); ok(heard[0] == 1, "not in my sleep"); p.asleep = false
	v._sneeze = 30.0; var n := 0
	for i in 600: v.update(1.0); n = heard[0]
	ok(n > 8 and n < 30, "%d sneezes in ten minutes" % n); w.noise.disconnect(ear)
	v.flu = 60.0; p.home.eat("soup") if p.stuff.get("soup", 0) > 0 else p.add_item("soup", 1); p.home.eat("soup"); ok(v.flu < 50.0 and p.food_boost > 0.0 and shows.call("full", 0), "hot soup helps")
	p.asleep = true; p.in_safe_zone = true; p.moving = false; t = 0
	while v.flu > 0.0 and t < 20000: p.hunger = 20.0; v.thirst = 10.0; v.update(10.0); t += 10
	p.asleep = false; ok(t < 4000, "rest cures it in %ds" % t)
	# 좋은 상태
	p.food_boost = 0.0; p.hunger = 10.0; ok(shows.call("full", 0), "full"); p.hunger = 30.0; ok(not shows.call("full", 0), "not for long")
	k = v.vigor(); v.rested(); ok(shows.call("rested", 0) and v.vigor() > k, "a good night"); v.drink(10.0); ok(not shows.call("meds", 0), "drink is no medicine"); p.stuff = {"painkiller": 1, "antibiotic": 1}; Items.use(p, "painkiller"); ok(shows.call("meds", 0), "pills")
	v.flu = 55.0; var kept: Dictionary = v.to_save(); v.reset(); ok(v.flu == 0.0 and v.fresh == 0.0, "gone"); v.from_save(kept); ok(v.flu == 55.0 and v.fresh > 0.0 and v.pill > 0.0, "kept in the save")
	for i in 100: v.update(20.0)
	ok(not shows.call("rested", 0) and not shows.call("meds", 0), "all of it wears off")
