extends "res://tests/base.gd"
## 관리자 모드 (admin.gd)
func send(code: int, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tapkey(code: int) -> void: send(code, true); send(code, false); await wait(0.15)
func quiet(m) -> void:
	for z in m.zombies.get_children(): z.queue_free()
## 켜고 끄기, 화살표로 다니기, 무적, 저장 안 하기
func roam(m) -> void:
	var p = m.player; var a = m.admin; quiet(m); await wait(0.1)
	ok(SaveGame.write(m), "a real save first"); var before := FileAccess.get_file_as_string(SaveGame.PATH)
	p.hurt(5.0); ok(p.health < 100.0 and not a.on and m.can_save() == p.in_safe_zone, "normal play is untouched")
	var from: Vector2 = p.position; send(KEY_RIGHT, true); await wait(0.3); send(KEY_RIGHT, false); ok(p.position.distance_to(from) < 80.0, "arrows only walk without it")
	await tapkey(KEY_F4); ok(a.on and a.used and p.god and p.admin and m.hud.admin.visible, "F4 turns it on"); await wait(0.2)
	from = p.position; send(KEY_RIGHT, true); send(KEY_UP, true); await wait(3.0); var gone: float = p.position.distance_to(from) / 48.0; send(KEY_RIGHT, false); send(KEY_UP, false); await wait(0.3)
	ok(gone > 40.0 and p.can_stand_here() and not p.glide and p.level == 0, "flew %d cells through walls and stands" % gone)
	from = p.position; send(KEY_D, true); await wait(0.4); send(KEY_D, false); send(KEY_A, true); await wait(0.4); send(KEY_A, false); ok(p.position.distance_to(from) < 120.0, "WASD still walks")
	for i in 20: p.hurt(500.0, "", false, "zombie")
	p.vit.infected = true; p.vit.virus = 99.9; p.hunger = 99.0; p.wet = 100.0; await wait(0.3)
	ok(not p.dead and p.health >= 100.0 and p.wounds.is_empty() and not p.vit.infected and p.hunger <= 20.0 and p.wet == 0.0, "nothing hurts")
	p.vit.drink(40.0); await wait(0.2); ok(p.vit.drunk > 30.0, "drink still works")
	# 좀비
	var c := yard(m, 7, 3); p.position = m.world.center_of(c); await wait(0.1); var z = m.make_zombie_at(m.world.center_of(c + Vector2i(3, 0)))
	ok(z._can_see(z.position.distance_to(p.position)), "a zombie sees me"); a.set_ghost(true); ok(not z._can_see(20.0), "not as a ghost"); a.set_ghost(false); z.queue_free()
	# 저장
	m._want_save = true; await wait(0.3); await tapkey(KEY_P); await wait(0.2); ok(not m._want_save and not m.can_save() and FileAccess.get_file_as_string(SaveGame.PATH) == before, "the real save is left alone")
	a.switch(false); ok(not p.god and not p.admin and not p.ghost and not m.can_save(), "off again, still no saving"); p.health = 100.0; p.hurt(20.0); ok(p.health < 100.0, "and I can be hurt")
	await tapkey(KEY_F4); await tapkey(KEY_F4); ok(not a.on and m.hud.admin.visible, "opening the window later does not switch it on"); m.close_menus(); ok(not m.hud.admin.visible, "Esc closes it")
	m._want_save = true; await wait(0.2); ok(FileAccess.get_file_as_string(SaveGame.PATH) == before, "still the old save")
	# 끄고 다시 켜면 원래 이야기예요
	m.queue_free(); await wait(0.3); m = boot(); await wait(0.6); ok(not m.admin.used and m.player.health >= 100.0 and m.player.money == int(JSON.parse_string(before)["player"]["money"]), "a restart brings the old story back")
## 층 오르내리기: 여러 건물과 옥상
func floors(m) -> void:
	var p = m.player; var a = m.admin; var w = m.world; a.switch(true); m.set_process(true)
	var kinds := {}; var bad := 0; var many := 0
	var ids: Array = w.buildings.keys(); var tried := 0
	for b in ids:
		if not w.buildings.has(b): continue
		var info: Dictionary = w.buildings[b]; var kind: String = info.get("type", "?")
		if kinds.has([kind, info["roof"]]) or tried >= 30: continue
		var r: Rect2i = Buildings.rect_of(info); var at := Vector2i(-1, -1)
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if at.x < 0 and w.tile_at(Vector2i(x, y)) == "f": at = Vector2i(x, y)
		if at.x < 0: continue
		kinds[[kind, info["roof"]]] = true; tried += 1; many += int(info["roof"] > 1); p.position = w.center_of(at); a._land(Rect2i()); await process_frame
		var tall: int = info["roof"]; var ups := 0; var said := ""
		while ups < 40:
			said = a.step(1)
			if said.begins_with("여기가") or said.begins_with("그 층"): break
			ups += 1; await process_frame
			if not w.can_stand(p.position, 1.0, p.level) or not r.has_point(w.cell_of(p.position)): bad += 1; print("bad spot ", kind, " ", said)
		var roof: bool = p.level == tall; var want: int = tall if info["st"] else 1
		if not roof or ups != want: print("  %s roof %d: %d steps up, %s, level %d" % [kind, tall, ups, said, p.level]); bad += int(roof != true and not said.begins_with("그 층"))
		var downs := 0
		while (p.level > 0 or w.floors.now > 0) and downs < 40: a.step(-1); downs += 1; await process_frame
		if p.level != 0 or w.floors.now != 0 or p.lift != 0.0 or not p.can_stand_here() or downs != ups: bad += 1; print("bad way down ", kind, " ", downs, "/", ups)
	ok(tried > 8 and many > 2 and bad == 0, "%d kinds of building up and down, %d with floors, %d bad" % [tried, many, bad])
	# 위층에서 밖으로 날아가면 땅이에요
	for b in w.buildings.keys():
		var info: Dictionary = w.buildings[b]
		if info["roof"] < 2 or not info["st"]: continue
		var r: Rect2i = Buildings.rect_of(info); p.position = w.center_of(r.get_center()); a._land(Rect2i()); await process_frame
		if w.building_at(w.cell_of(p.position)) != b: continue
		await tapkey(KEY_PAGEUP); ok(w.floors.now == 1 and p.lift == 0.0, "Page Up climbs"); send(KEY_LEFT, true); var t := 0.0
		while w.floors.now > 0 and t < 8.0: await wait(0.05); t += 0.05
		send(KEY_LEFT, false); await wait(0.2); ok(w.floors.now == 0 and p.level == 0 and p.can_stand_here(), "out of the wall is the ground"); break
## 지하철과 먼 곳으로 가기
func places0(m) -> void:
	var p = m.player; var a = m.admin; var w = m.world; a.switch(true)
	var stop: Vector2i = w.plan.stops.keys()[0]; print(a.jump(stop)); await wait(0.5); ok(w.sector_key(w.cell_of(p.position)) == stop and not w.deep, "jump to a town")
	quiet(m); await tapkey(KEY_PAGEDOWN); await wait(0.3); ok(w.deep and w.sector_key(w.cell_of(p.position)) == Subway.down(stop) and p.can_stand_here(), "down to the station %s" % w.place_name(p.position))
	send(KEY_UP, true); send(KEY_RIGHT, true); await wait(2.0); send(KEY_UP, false); send(KEY_RIGHT, false); await wait(0.2); ok(p.position.y < 0.0, "stay below while flying"); a.jump(Subway.down(stop)); await wait(0.2)
	await tapkey(KEY_PAGEUP); await wait(0.3); ok(not w.deep and p.position.y > 0.0 and p.can_stand_here(), "and back up"); await visit(m, 0, 13)
func places1(m) -> void:
	m.admin.switch(true); await visit(m, 13, 26)
## 갈 곳 목록의 from번째부터 to번째 앞까지 정말로 가 봐요
func visit(m, from: int, to: int) -> void:
	var p = m.player; var a = m.admin; var w = m.world
	var lost := 0; var went := 0; var at := -1; var list: Array = a.spots(); var names := {}
	for s in list:
		names[s[0]] = true
		at += 1
		if at < from or at >= to: continue
		went += 1; a.jump(s[1]); await process_frame; await process_frame
		if not p.can_stand_here() or w.sector_key(w.cell_of(p.position)) != s[1]: lost += 1; print("lost at ", s, " ", w.sector_key(w.cell_of(p.position)))
	ok(lost == 0 and went == to - from and names.size() == list.size() and list.size() > 60, "%d places, went to %d, %d lost" % [list.size(), went, lost])
	for n in ["교도소", "종합운동장", "놀이공원", "동물원", "대학병원", "지하철역 승강장", "멈춰 선 막차", "승강장 장터", "불탄 마을"]: if not names.has(n): ok(false, "no " + n)
## 좌표로 가기와 지하철역 입구
func coords(m) -> void:
	var p = m.player; var a = m.admin; var w = m.world; quiet(m); ok(a.go_to("5, 5").contains("먼저") and a.go_gate().contains("먼저"), "not without the mode"); var o: Vector2i = w.start_cell
	await tapkey(KEY_F4); var panel = m.hud.admin; panel.show_tab(0); ok(not panel.spot.visible, "only on the travel tab"); panel.show_tab(9); await wait(0.1); ok(panel.spot.visible, "a box to type in")
	# 진짜로 적고 Enter
	var from: Vector2 = p.position; panel.spot.grab_focus(); await wait(0.1); send(KEY_RIGHT, true); await wait(0.3); send(KEY_RIGHT, false); ok(p.position == from and panel.typing(), "arrows move the caret, not me")
	panel.spot.text = "%d, %d" % [o.x + 900, o.y]; await tapkey(KEY_ENTER); await wait(0.3); ok(Vector2(a.here() - o - Vector2i(900, 0)).length() < 40.0 and p.can_stand_here() and not panel.typing(), "typed and went to %s" % a.here())
	for bad in ["", "12", "a, b", "1 2 3", "-5, 40", "999999, 5", "99999999999, 5", "5, -99999"]:
		from = p.position; var said: String = a.go_to(bad); if p.position != from or said == "": ok(false, "moved for " + bad)
	w.focus(w.center_of(o)); var c := yard(m, 3, 3); a.go_to("%d %d" % [c.x + 1, c.y + 1]); ok(a.here() == c + Vector2i(1, 1), "to the very cell")
	# 입구: 땅 위 계단 앞이고, 정말로 그 역으로 내려가요
	a.go_to("%d, %d" % [o.x, o.y]); print(a.go_gate()); await wait(0.3); var here: Vector2i = a.here(); var key: Vector2i = w.sector_key(here); ok(w.plan.stops.has(key) and not w.deep and p.can_stand_here() and here == a.gate(), "at an entrance %s" % here)
	var stairs: Array = w._sectors[key].things.keys().filter(func(s): return w.thing_at(s)["id"] == "mhole" and Traces._cheb(s, here) <= 2); ok(not stairs.is_empty(), "stairs beside me")
	ok(w.sector_key(m.underground.partner(stairs[0])) == Subway.down(key), "they lead to the platform"); var shut: bool = m.underground.shut(Subway.down(key)); ok(a.go_gate().contains("막아 놨다") == shut and m.underground.cross(stairs[0]) == not shut, "says so when the way is barred"); if not w.deep: a.step(-1)
	var below: Vector2i = a.here(); a.go_to("%d, %d" % [o.x, o.y]); a.go_to("%d, %d" % [below.x, below.y]); ok(w.deep and p.can_stand_here(), "below by number too %s" % a.here())
	a.go_gate(); ok(not w.deep and a.here().y > 0, "and up to the entrance from below")
## 물건, 탈것, 시간
func items(m) -> void:
	var p = m.player; var a = m.admin; quiet(m); await tapkey(KEY_F4); var panel = m.hud.admin; var had := 0; var wrong := 0
	for tab in 8:
		panel.show_tab(tab); await wait(0.1)
		for r in a.rows(tab):
			var n: int = p.get_item(r[1]) if r[1] != "money" else p.money; a.pick(tab, r[1])
			var now: int = p.get_item(r[1]) if r[1] != "money" else p.money; had += 1
			if r[1] == "genny": now = int(p.hauling.get("type", "") == "genny")       # 가방이 아니라 두 팔에
			if now <= 0 or (now <= n and not r[1].begins_with("w:") and not r[1].begins_with("a:")) or r[0] == "" or r[0] == r[1]: wrong += 1; print("wrong ", r, " ", n, " ", now)
	ok(had > 150 and wrong == 0, "%d things, %d wrong" % [had, wrong])
	for id in Items.LIST: if id != "genny" and p.get_item(id) <= 0: ok(false, "missing " + id)
	ok(p.hauling.get("type", "") == "genny", "the generator is in both arms")
	for id in Gear.WEAPONS: if id != "fists" and not id.ends_with("+grip") and not p.weapons.has(id): ok(false, "missing " + id)
	m.bag_open = true; await wait(0.3); m.bag_open = false; ok(p.load_ratio() == 0.0, "weightless")
	var gun: String = Arsenal.GUNS.keys()[3]; a.pick(1, "w:" + gun); ok(p.equipped == gun and p.mags[gun] > 0, "a loaded gun in hand"); var plank: int = p.planks; a.pick(7, "plank", true); ok(p.planks == plank + 10, "shift gives ten")
	# 창의 단추를 진짜로 눌러 봐요
	panel.show_tab(5); await wait(0.1); panel.place(); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = panel._cell(0).get_center(); var b: int = p.bandages; panel._gui_input(e); ok(p.bandages == b + 1, "clicking a row works")
	panel.show_tab(6); a.learn_all(); ok(p.has_skill("railcar") and p.prof["plane"] == 3, "every skill")
	a.jump(m.world.plan.start_key); await wait(0.4); var kinds := 0; var no: Array = []
	for r in a.rows(8):
		if a.summon(r[1]).contains("놓을 자리가 없다"): no.append(r[1])
		else: kinds += 1
	print("no room for ", no); ok(kinds >= a.rows(8).size() - 3, "%d vehicles" % kinds)
	a.set_time(true); await wait(0.3); ok(m.cycle.is_night and m.world.darkness > 0.9, "night"); a.set_time(false); await wait(0.3); ok(not m.cycle.is_night and m.world.darkness < 0.1, "day"); var s: int = m.cycle.season(); print(a.next_season()); await wait(0.2); ok(m.cycle.season() == (s + 1) % 4, "next season")
