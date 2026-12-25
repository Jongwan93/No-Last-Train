extends "res://tests/choices.gd"
## 거점 사람들끼리의 관계 (bonds.gd)
var o := Vector2i.ZERO
## 울타리를 두른 마당에 화덕과 침상 여섯
func household(m, names: Array) -> void:
	setup(m); m.bonds.auto = false; m.wildlife.auto = false; var w = m.world; o = yard(m, 11, 9); w.facilities.clear()
	for y in 9: for x in 11:
		if x in [0, 10] or y in [0, 8]: w.set_tile(o + Vector2i(x, y), "#")
	w.place_facility(o + Vector2i(5, 4), "C"); m.player.position = w.center_of(o + Vector2i(5, 6)); m.player.level = 0; m.player.vehicle = null
	for i in names.size():
		var bed: Vector2i = o + Vector2i(2 + i % 4 * 2, 1 if i < 4 else 7); w.place_facility(bed, "D"); w.set_resident(bed, names[i])
	await wait(1.6); clear_out(m)
func act(m, who: String, start: String) -> bool:
	var a := Bonds.TalkAsk.new(m.bonds, m.bonds.body(who)); m.open_ask(a); var done := pick(a, start); print(a.text() if m.bonds.of.has(who) else who); return done
func spoon(m, n := 8) -> Dictionary:
	var c: Vector2i = o + Vector2i(9, 4); if not m.world.facilities.has(c): m.world.place_facility(c, "N")
	m.world.facilities[c]["items"] = {"can": n}; return m.world.facilities[c]["items"]
func chore(m) -> void:
	m.player._chore["need"] = 0.05; m.player.moving = false; await wait(0.4)

func ties(m) -> void:
	await household(m, ["민준", "서연", "도윤", "하은"]); var B = m.bonds; ok(B.of.size() == 4 and B.ties.size() == 6, "four people, six ties: %s" % B.ties); ok(m.world.zone_of(o + Vector2i(4, 5)) >= 0, "a base")
	ok(Bonds.spark("민준", "서연") == Bonds.spark("서연", "민준"), "chemistry is mutual")
	for i in 60: ok(not m.world.random_name() in ["민준", "서연", "도윤", "하은"], "no namesakes") if i == 0 else null
	var was: Dictionary = B.ties.duplicate(); for d in 12: B.on_day(7 + d)
	var moved := 0; for k in was: if absf(was[k] - B.ties[k]) > 8.0: moved += 1
	ok(moved >= 3, "ties move over the days: %s" % B.ties)
	# 저녁 자리: 친한 둘은 붙어 앉고 틀어진 사람은 떨어져 앉아요
	for k in B.ties: B.ties[k] = 0.0
	B.nudge("민준", "하은", 80.0); B.nudge("서연", "도윤", -80.0); B.begin_quarrel("서연", "도윤"); B.state["quarrel"]["loud"] = m.cycle.day; m.cycle.clock = DayCycle.DAY_LEN - 200.0; B._seat_at = 0.0; await wait(1.5)
	ok(B.seats.size() == 4, "everybody has a seat: %d" % B.seats.size()); var at := func(n: String) -> Vector2: return B.seats[n][0]
	var hearth: Vector2 = m.world.center_of(o + Vector2i(5, 4)); ok(at.call(B.state["quarrel"]["b"]).distance_to(hearth) > at.call("민준").distance_to(hearth), "one sits apart"); ok(at.call("민준").distance_to(at.call("하은")) < 130.0, "friends side by side: %.0f" % at.call("민준").distance_to(at.call("하은")))
	await wait(4.0); ok(B.body("민준").sitting and B.body("민준").position.distance_to(at.call("민준")) < 14.0, "sits down")
	m.make_zombie_at(hearth + Vector2(150, 60)).set_process(false); B._seat_at = 0.0; await wait(1.4); ok(B.seats.is_empty(), "nobody sits when they are close"); clear_out(m)
	# 말 걸기와 지난 이야기
	m.cycle.clock = 700.0; await wait(1.3); ok(B.seats.is_empty(), "day again"); var p = m.player; p.position = B.body("민준").position + Vector2(24, 0); await wait(0.4); ok(B.near != null and B.touch() and m.ask is Bonds.TalkAsk, "talk"); print(m.ask.text())
	var who: String = m.ask.who; var me: float = B.of[who]["me"]; pick(m.ask, "이야기"); ok(B.of[who]["me"] > me and m.ask.line != "", "a word a day"); me = B.of[who]["me"]; pick(m.ask, "이야기"); ok(B.of[who]["me"] == me, "once")
	for d in 14: m.cycle.day += 1; B.chat(who); B.chat(who); B.chat(who)
	ok(int(B.of[who]["told"]) == 3, "the whole story in the end"); m.ask = null
	# 굶으면 나눠 먹어요
	m.world.facilities[B.bed_of("민준")]["hungry"] = true; B.ties[Bonds.pair("민준", "하은")] = 80.0; B._share("민준"); ok(not m.world.facilities[B.bed_of("민준")]["hungry"], "half a bowl")
	ok(SaveGame.write(m), "save"); var keep: Dictionary = B.ties.duplicate(); B.ties = {}; ok(SaveGame.read(m), "load"); await wait(1.2); ok(B.of.size() == 4 and B.ties.size() == keep.size() and int(B.of[who]["told"]) == 3, "remembered"); B.on_day(30); ok(true, "goes on after loading")

func quarrel(m) -> void:
	await household(m, ["민준", "서연", "도윤"]); var B = m.bonds; var p = m.player; for k in B.ties: B.ties[k] = 0.0
	B.nudge("민준", "서연", -70.0); B.begin_quarrel("민준", "서연"); var c: Dictionary = B.state["quarrel"]; m.cycle.clock = DayCycle.DAY_LEN - 200.0; var heard := [0.0]; m.world.noise.connect(func(_at, r): heard[0] = maxf(heard[0], r)); await wait(2.4); ok(heard[0] >= Bonds.SHOUT and int(c["loud"]) == m.cycle.day, "they shout and it carries")
	ok(act(m, "민준", "서연하고"), "ask one"); ok(m.ask.line != "", "his side"); ok(act(m, "서연", "민준하고"), "ask the other"); B.of["민준"]["me"] = 100.0; B.of["서연"]["me"] = 100.0
	ok(act(m, "서연", "둘을"), "sit them down"); await chore(m); ok(not B.state.has("quarrel") and B.tie("민준", "서연") > 0.0, "made up")
	# 편들기
	B.nudge("민준", "서연", -90.0); B.begin_quarrel("민준", "서연"); c = B.state["quarrel"]; act(m, "민준", "서연하고"); var me: float = B.of["서연"]["me"]; act(m, "민준", "네 말이"); ok(B.of["서연"]["me"] < me, "the other one heard")
	# 내버려두면
	var fights := 0; for i in 30:
		if not B.state.has("quarrel"): break
		c = B.state["quarrel"]; c["day"] = 0; B._stale_quarrel(m.cycle.day); fights += 1
	ok(fights >= 1 and B.of.size() == 2 and m.world.occupied_beds().size() == 2, "one of them leaves after %d" % fights)
	# 내보내면 친구가 등을 돌려요
	var left: Array = B.of.keys(); B.ties[Bonds.pair(left[0], left[1])] = 70.0; me = B.of[left[1]]["me"]; B.sent(left[0]); ok(B.of.size() == 1 and B.of[left[1]]["me"] < me, "his friend remembers")

func love(m) -> void:
	await household(m, ["민준", "서연", "도윤"]); var B = m.bonds; var p = m.player; for k in B.ties: B.ties[k] = 0.0
	B.nudge("민준", "서연", 85.0); B.begin_love("민준", "서연"); ok(B.lover("민준") == "서연", "together"); act(m, "민준", "요즘"); var box := spoon(m, 3); act(m, "민준", "조촐한"); ok(B.state.has("love"), "not enough food"); box = spoon(m, 9); var mood: float = B.of["도윤"]["mood"]; act(m, "민준", "조촐한"); ok(not B.state.has("love") and int(box["can"]) == 5 and B.of["도윤"]["mood"] > mood and B.gathering(), "a feast: %s" % box)
	await wait(1.4); ok(B.seats.size() == 3, "all sit down in the middle of the day"); B.feast = 0.0
	# 데리고 나갔다 오기
	m.ask = null; m.company.take_out(B.bed_of("서연")); await wait(1.3); ok(B.of["서연"]["out"] and B.lover("민준") == "서연", "out with me"); ok(B._urgent("민준")[0].contains("무사히"), "bring her back"); var f = m.company.mates()[0]
	f.hurt(999.0); await wait(1.4); ok(B.grief.has("민준") and not B.of.has("서연"), "lost her"); var r: Resident = B.body("민준"); await wait(1.0); ok(r.sitting and B.place(r) == r._home, "does nothing at all")
	ok(act(m, "민준", "말없이"), "sit with him"); await chore(m); ok(B.grief["민준"]["sat"], "it helps"); B.on_day(int(B.grief["민준"]["until"])); ok(B.grief.is_empty(), "time passes")
	# 뒤를 이어요
	B.nudge("민준", "도윤", 90.0); B.loves = [["민준", "도윤"]]; m.world.set_resident(B.bed_of("민준"), ""); B.inherit("민준"); ok(B.of["도윤"]["me"] >= 95.0 and not B.of.has("민준"), "inherits who loved him")

func theft(m) -> void:
	await household(m, ["민준", "서연", "도윤"]); var B = m.bonds; var p = m.player; for k in B.ties: B.ties[k] = 0.0
	var box := spoon(m, 9); B.begin_theft("서연", "kid"); ok(int(box["can"]) == 7, "two cans short"); act(m, "도윤", "없어진"); ok(m.ask.line != "", "somebody has a guess"); act(m, "서연", "없어진"); ok(m.ask.line.contains("아니에요"), "not me"); var me: float = B.of["도윤"]["me"]; act(m, "도윤", "네가"); ok(B.of["도윤"]["me"] < me - 10.0, "wrong one")
	m.ask = null; p.position = B.body("도윤").position + Vector2(30, 0); me = B.of["도윤"]["me"]; print(B.look_under(B.bed_of("도윤"))); ok(B.of["도윤"]["me"] < me, "he was watching"); print(B.look_under(B.bed_of("서연"))); ok(B.state["theft"]["found"], "empty tins"); act(m, "서연", "깡통을"); ok(m.ask.line == Bonds.REASONS["kid"], "why"); act(m, "서연", "아무에게도"); ok(not B.state.has("theft") and B.of["서연"]["me"] > 45.0, "our secret")
	box = spoon(m, 20); B.begin_theft("민준", "hoard"); for i in 6: if B.state.has("theft"): B._steal(B.state["theft"])
	ok(not B.of.has("민준") and B.state.is_empty(), "found out by the others")
	# 침상 창에서도
	var bed: Vector2i = B.bed_of("도윤"); p.position = m.world.center_of(bed) + Vector2(0, 48); print(m._bed_menu_text(bed)); await wait(0.3); print(m._bed_key(5, bed)); ok(m.ask is Bonds.TalkAsk or B.body("도윤").position.distance_to(p.position) > 140.0, "from the bed"); ok(m._bed_key(6, bed) != "", "under it")

func bite(m) -> void:
	await household(m, ["민준", "서연", "도윤"]); var B = m.bonds; var p = m.player; for k in B.ties: B.ties[k] = 0.0
	var n := 0; for i in 400: B.bites.clear(); B.nip(B.body("민준")); n += B.bites.size()
	ok(n > 25 and n < 90, "a bite now and then: %d of 400" % n); B.bites.clear(); B.infect("민준"); var b: Dictionary = B.bites["민준"]; var turn := fmod(m.cycle.clock + float(b["turn"]) - m.world.now, 7200.0); ok(turn > DayCycle.DAY_LEN + 500.0, "at night: %.0f" % turn)
	ok(B.glimpse("민준").size() == 2, "sleeves down"); B.nudge("민준", "서연", 50.0); ok(B._urgent("서연")[0].contains("팔"), "a friend worries"); B.of["민준"]["me"] = 10.0; act(m, "민준", "팔을"); ok(not b["known"], "won't show me"); act(m, "민준", "팔을"); ok(b["known"], "shows me"); var me: float = B.of["도윤"]["me"]; act(m, "도윤", "팔을"); ok(B.of["도윤"]["me"] < me, "nothing there")
	p.add_item("booster", 1); p.add_item("antibiotic", 1); act(m, "민준", "귀한"); ok(not B.bites.has("민준") and B.of["민준"]["me"] == 100.0 and feels(m, "proud") > 20.0, "cured")
	# 숨긴 채로 밤이 오면
	B.infect("도윤"); B.bites["도윤"]["from"] = m.world.now - 1000.0; B.bites["도윤"]["turn"] = m.world.now + 0.5; await wait(1.8); var zs: Array = m.zombies.get_children().filter(func(z): return z.position.distance_to(m.world.center_of(o + Vector2i(5, 4))) < 330.0 and not z.is_queued_for_deletion())
	ok(not B.of.has("도윤") and zs.size() == 1 and zs[0].has_meta("look"), "it gets up inside"); ok(m.world.occupied_beds().size() == 2, "an empty bed"); clear_out(m)
	# 묶어 두면
	B.infect("서연"); B.bites["서연"]["known"] = true; act(m, "서연", "밤에는"); ok(B.bites["서연"]["tied"], "tied"); B.bites["서연"]["turn"] = m.world.now + 0.3; await wait(1.6); zs = m.zombies.get_children().filter(func(z): return z.tied and not z.is_queued_for_deletion()); ok(zs.size() == 1, "still tied"); var at: Vector2 = zs[0].position; p.position = at + Vector2(200, 0); p.set_process(false); await wait(5.5); ok(is_instance_valid(zs[0]) and zs[0].position.distance_to(at) < 2.0, "stays put"); p.set_process(true); clear_out(m)
	# 마지막까지
	B.infect("민준"); B.bites["민준"]["known"] = true; B.bites["민준"]["from"] = m.world.now - 9000.0; act(m, "민준", "마지막까지"); await chore(m); ok(B.of.is_empty() and m.world.occupied_beds().is_empty(), "not alone")

func far(m) -> void:
	await household(m, ["민준", "서연"]); var B = m.bonds; B.infect("민준"); B.ties = {Bonds.pair("민준", "서연"): 50.0}; await leave(m); ok(B.of.size() == 2 and m.world.occupied_beds().is_empty(), "still know them from afar"); B.on_day(9); ok(B.of.size() == 2, "a day away"); B.bites["민준"]["turn"] = m.world.now - 1000.0; await wait(1.3); ok(B.bites.has("민준"), "waits for me"); await back(m); await wait(1.5); clear_out(m); ok(not B.of.has("민준"), "too quiet here"); var i: int = B.of.size(); ok(m.world.occupied_beds().size() == i, "beds agree: %d" % i)
