extends "res://tests/builder.gd"
## 소지품 창의 큰 사람: 무기를 쥔 자세와 입은 옷 (figure.gd, tools/art/poses.gd)
class Board extends Control:
	var who: Player
	var drew := 0
	func _draw() -> void:
		Figure.person(self, who, Vector2(104, 382), 0.39); drew += 1
## 무기마다 알맞은 자세, 손이 비거나 방패를 들 때
func holds(m) -> void:
	await wait(0.1); var ones := Gear.WEAPONS.keys().filter(func(id): return not id in Gear.TWO_HANDED and id != "fists" and id != Shield.ID)
	for id in Gear.WEAPONS:
		if id in ["fists", Shield.ID]: continue
		var how: Array = Figure.stance(id, ""); var gun: bool = Arsenal.GUNS.has(id)
		if id in Gear.TWO_HANDED: ok(how[0] == how[1] and not how[0].begins_with("one"), "%s in both hands: %s" % [id, how[0]])
		else: ok(how == (["pistol", "pistol"] if gun else ["one_a", "one_a"]), "%s: %s" % [id, how])
	ok(["bowself", "bowrecurve", "bowcompound"].all(func(id): return Figure.stance(id, "")[0] == "bow") and Figure.stance("m4", "")[0] == "rifle" and Figure.stance("katana", "")[0] == "sword" and Figure.stance("axe", "")[0] == "pole", "a bow is held like a bow, a rifle like a rifle")
	ok(Figure.stance("m82", "")[0] == "long" and Figure.stance("bazooka", "")[0] == "long", "the longest ones point down")
	ok(Figure.stance("fists", "") == ["one_c", "one_a"] and Figure.stance("bat", Shield.ID) == ["one_a", "one_d"] and Figure.stance("pistol", "knife") == ["one_b", "one_b"] and Figure.stance("knife", "pistol") == ["one_a", "one_c"], "each hand on its own")
	ok(ones.size() > 10, "%d for one hand" % ones.size())
	if not Figure.ready(): return
	# 자세마다 모든 옷이 있고, 쥔 손은 무기 앞으로도 나와요
	for id in Figure.poses:
		if id == "held": continue
		var all: Dictionary = Figure.poses[id]["layers"]
		var miss := Gear.ARMORS.keys().filter(func(a): return not all.has(a) or (Gear.ARMORS[a]["slot"] == "back" and not all.has(a + "_")))
		ok(miss.is_empty() and ["nude", "nude_f", "shirt", "h_long", "h_long_s", "h_long_f", "h_long_fs", "beard", "beard2", "jacket_f", "gloves_f", "sealsuit_f"].all(func(a): return all.has(a)), "%s can wear everything %s" % [id, miss]); ok(ResourceLoader.exists("res://assets/art/pose_%s.png" % id), "its sheet")
	# 총은 손에 쥔 자리가 손 안에 있고, 칸 밖으로 멀리 안 나가요
	for id in Arsenal.GUNS:
		var how: Array = Figure.stance(id, ""); var e: Dictionary = Figure.poses[how[0]]["l" if how[0] == "bow" else "r"]; var x := Vector2(e["x"][0], e["x"][1]); var h: Vector2 = Arsenal.hold(id)
		var grip := Vector2(e["at"][0], e["at"][1]); var hand: Array = Figure.poses[how[0]]["layers"]["nude_f"]; var px := Rect2(hand[4], hand[5], hand[2], hand[3]).grow(6.0)
		var tip: Vector2 = grip + x * (Arsenal._book[id]["a"]["tip"][0] - h.x) * 0.01; var butt: Vector2 = grip - x * h.x * 0.01
		ok(px.has_point(Figure.MID + grip * Figure.METER) and maxf(absf(tip.x), absf(butt.x)) < 0.66 and maxf(tip.y, butt.y) < 0.06 and minf(tip.y, butt.y) > -1.96, "%s (%s) fits: %s to %s" % [id, how[0], butt.snapped(Vector2.ONE * 0.01), tip.snapped(Vector2.ONE * 0.01)])
	for id in Gear.WEAPONS: if Figure.LENGTH.has(Gear.base_of(id)): ok(Figure.poses["held"]["icons"].has(Figure._name("w:" + id)), "a large picture of " + id)
## 무엇을 들고 입어도 그려져요
func wears(m) -> void:
	await wait(0.1); var p = m.player; quiet(m); var b := Board.new(); b.who = p; m.hud.add_child(b); b.size = Vector2(208, 392); var n := 0; p.hair = 2.0; p.beard = 1.5; p.ammo = {"arrow_v": 3}; p.mags = {}
	var arms: Array = Gear.WEAPONS.keys(); var left := ["", "knife", "pistol", Shield.ID]; var slots := {}
	for a in Gear.ARMORS: slots[Gear.ARMORS[a]["slot"]] = slots.get(Gear.ARMORS[a]["slot"], []) + [a]
	for i in arms.size():
		p.equipped = arms[i]; p.off_hand = "" if arms[i] in Gear.TWO_HANDED else left[i % 4]; p.worn = {}; p.cloth = {}
		for s in slots: if (i + s.length()) % 5 != 0: p.worn[s] = slots[s][i % slots[s].size()]
		if i % 7 == 0: for s in p.worn: if Tailor.SOFT.has(p.worn[s]): p.cloth[p.worn[s]] = Tailor.pack(15, 1, 2, i % 7)
		b.queue_redraw(); await process_frame; await process_frame; n += 1
	ok(b.drew >= n, "%d outfits drawn %d times" % [n, b.drew]); b.queue_free()
