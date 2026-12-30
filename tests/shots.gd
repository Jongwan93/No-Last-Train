extends SceneTree
## 화면 확인용: 여러 장소로 가서 화면을 찍어요 (창이 필요해서 --headless 없이 돌려요)
##   godot --path . -s res://tests/shots.gd -- 저장할폴더 장면...
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	await process_frame
	var m: Node = load("res://scripts/main.gd").new()
	m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	await create_timer(0.5).timeout
	for i in range(1, args.size()):
		# at_종류 = 그 건물 앞길, in_종류 = 땅 층 안, up_종류 = 2층 안
		if args[i].substr(0, 3) in ["at_", "in_", "up_", "ni_"]: await visit(m, args[i].substr(3), args[i].substr(0, 2))
		else: await call("shot_" + args[i], m)
		await create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0] + "/" + args[i] + ".png")
	quit()
func go(m, id: String, at: Vector2i) -> void:
	var key: Vector2i = m.world.plan.places.find_key(id)
	m.player.position = m.world.center_of(key * 64 + at)
	m.player.level = 0; m.player.lift = 0.0
	await create_timer(1.0).timeout
	for z in m.zombies.get_children():
		if z.position.distance_to(m.player.position) < 700.0 and z.get_index() % 3 != 0: z.queue_free()
	m.player.health = 100.0; m.cam.reset_smoothing()
## 그 종류의 건물을 찾아가요. 앞길이 트인 것부터 찾아요
func visit(m, type: String, how: String) -> void:
	var pl = m.world.plan
	for i in range(pl.kind.size()):
		var key := Vector2i(i % Region.SW, i / Region.SW)
		if not pl.kind[i] in [Region.COM, Region.DOWN] and not pl.places.get(key, "") in ["hospital", "school"]: continue
		var s := Sector.generate(pl, key)
		for b in s.buildings:
			if b["type"] != type or mini(b["w"], b["h"]) < 7: continue
			var at := Vector2i(b["x"] + b["w"] + 1, b["y"] + b["h"] + 1)
			if at.x > s.ox + 58 or at.y > s.oy + 58: continue
			var free := true
			for k in 4: free = free and s.is_open(at + Vector2i(k, 0)) and s.is_open(at + Vector2i(0, k))
			if how == "at" and not free: continue
			m.player.level = 0; m.player.lift = 0.0; m.player.position = m.world.center_of(at)
			await create_timer(0.8).timeout
			for z in m.zombies.get_children():
				if z.position.distance_to(m.player.position) < 900.0: z.queue_free()
			var home := -1
			if how != "at":
				for y in range(b["y"] + b["h"] / 2, b["y"] + b["h"]):
					for x in range(b["x"] + b["w"] / 2, b["x"] + b["w"]):
						if home < 0 and m.world.tile_at(Vector2i(x, y)) == "f":
							m.player.position = m.world.center_of(Vector2i(x, y)); home = m.world.building_at(Vector2i(x, y))
			if how == "up":
				var stair: Vector2i = Buildings.stair_down(m.world.buildings[home], 1)
				if stair.x < 0: continue
				m.world.floors.go(home, 1); m.player.position = m.world.center_of(m.world.floors.landing(stair, 0)); m.player.floor_changed.emit()
			await create_timer(0.1).timeout
			m.player.health = 100.0; m.cam.reset_smoothing()
			if how == "ni": m.cycle.darkness = 1.0; m.cycle.set_process(false); m.world.darkness = 1.0; m.player.light_on = false; await create_timer(0.5).timeout
			return
	print("SCRIPT 없음: ", type)
## 그 종류의 건물 안, 가장 가까운 바닥
func inside(m, id: String, type: String) -> void:
	await go(m, id, Vector2i(30, 24))
	for b in m.world.buildings.values():
		if b["type"] == type:
			for y in range(b["y"] + b["h"] / 2, b["y"] + b["h"]):
				for x in range(b["x"] + b["w"] / 2, b["x"] + b["w"]):
					if m.world.tile_at(Vector2i(x, y)) == "f":
						m.player.position = m.world.center_of(Vector2i(x, y)); m.cam.reset_smoothing()
						return
## 상가 승강기: 문이 열린 모습과 안에서 본 모습
func shot_lift(m) -> void:
	await visit(m, "mall", "in")
	var id: int = m.world.building_at(m.world.cell_of(m.player.position))
	m.player.position = m.world.center_of(Interiors.lift_front(m.world.buildings[id])); await create_timer(0.1).timeout
	m.lift.press(); m.lift._left = 0.05; await create_timer(0.3).timeout; m.cam.reset_smoothing()
func shot_liftin(m) -> void:
	m.lift.press(); await create_timer(0.1).timeout; m.lift.choose(2); m.lift._left += 30.0; m.lift._doors = 0.5
func shot_start(m) -> void:
	m.player.position = m.world.center_of(m.world.start_cell); m.cam.reset_smoothing()
func shot_complex(m) -> void: await go(m, "complex", Vector2i(50, 22))
func shot_complex_low(m) -> void: await go(m, "complex", Vector2i(30, 59))
func shot_flats(m) -> void: await go(m, "flats", Vector2i(32, 1))
func shot_homes(m) -> void:
	m.player.position = m.world.center_of(m.world.start_cell + Vector2i(-14, 24)); m.player.settle(); await create_timer(1.0).timeout; m.cam.reset_smoothing()
func shot_down(m) -> void:
	var pl = m.world.plan; var k: int = -1
	for i in range(pl.kind.size()): if pl.kind[i] == Region.DOWN and not pl.is_wet(Vector2i(i % Region.SW, i / Region.SW)): k = i; break
	m.player.position = m.world.center_of(Vector2i(k % Region.SW, k / Region.SW) * 64 + Vector2i(1, 30)); await create_timer(1.0).timeout; m.player.health = 100.0; m.cam.reset_smoothing()
## 아파트 k층의 복도
func upstairs(m, id: String, type: String, k: int) -> void:
	await inside(m, id, type)
	var b: int = m.world.building_at(m.world.cell_of(m.player.position))
	var stair: Vector2i = Buildings.stair_down(m.world.buildings[b], k)
	m.world.floors.go(b, k); m.player.position = m.world.center_of(m.world.floors.landing(stair, 0))
	m.player.floor_changed.emit(); m.player.health = 100.0
func shot_up(m) -> void: await upstairs(m, "complex", "apt_korea", 4)
func shot_up1(m) -> void: await upstairs(m, "school", "school", 1)
func shot_bridge(m) -> void:
	await go(m, "chinatown", Vector2i(20, 30))
	for y in range(m.player.position.y / 48 - 40, m.player.position.y / 48 + 40):
		for x in range(m.player.position.x / 48 - 40, m.player.position.x / 48 + 40):
			var c := Vector2i(x, y); var lv: int = m.world.roof_of(c)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var s: Array[Vector2i] = m.world.bridge_spot(c, d, lv, 3)
				if lv > 1 and not s.is_empty():
					m.world.place_bridge(s, d, lv); m.player.level = lv; m.player.lift = m.world.lift_of(lv); m.player.position = m.world.center_of(s[0]); m.cam.reset_smoothing()
					return
func shot_military(m) -> void: await go(m, "military", Vector2i(32, 24))
func shot_airport(m) -> void: await go(m, "airport", Vector2i(32, 30))
func shot_chinatown(m) -> void: await go(m, "chinatown", Vector2i(32, 1))
func shot_port(m) -> void: await go(m, "port", Vector2i(18, 18))
func shot_beach(m) -> void: await go(m, "beach", Vector2i(32, 36))
func shot_school_in(m) -> void: await inside(m, "school", "school")
func shot_police_in(m) -> void: await inside(m, "police", "police")
func shot_factory_in(m) -> void: await inside(m, "factory", "factory")
func shot_night(m) -> void:
	await go(m, "koreatown", Vector2i(32, 1))
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	await create_timer(0.5).timeout
func shot_map(m) -> void: m.hud.toggle_world_map()
func shot_roof(m) -> void:
	await go(m, "school", Vector2i(30, 24))
	var b = m.world.buildings.values().filter(func(x): return x["type"] == "gym")[0]
	var c := Vector2i(b["x"] + b["w"] / 2, b["y"] + b["h"] / 2)
	var h = m._make_vehicle({"id": "h", "kind": "helicopter", "x": m.world.center_of(c).x, "y": m.world.center_of(c).y, "dir": 0.4, "fuel": 200.0, "hp": 250.0, "level": 1})
	m.player.level = 1; m.player.lift = 1.0; m.world.set_view_level(1)
	m.player.position = h.position + Vector2(100, 40); m.cam.reset_smoothing()
func shot_fog(m) -> void:
	await go(m, "school", Vector2i(24, 1))
	m.cycle.is_night = false; m.cycle.clock = 0.0
	for d in range(2, 60):
		if DayCycle.fog_of(d) > 0.85: m.cycle.day = d; break
func shot_road(m) -> void:
	await go(m, "police", Vector2i(3, 5))
	for i in 5: m.view.corpse(m.player.position + Vector2(-90 + i * 45, 60 + (i % 2) * 40), Vector2(1, i - 2), "walker")
func shot_drive(m) -> void:
	await go(m, "police", Vector2i(1, 24))
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	var v = m._make_vehicle({"id": "d", "kind": "car", "x": m.player.position.x, "y": m.player.position.y, "dir": PI / 2, "fuel": 200.0, "hp": 250.0})
	await create_timer(0.1).timeout
	m.player.near_vehicle = v; m.player.use_vehicle()
func shot_zip(m) -> void:
	await go(m, "chinatown", Vector2i(20, 30))
	var t = load("res://tests/base.gd").new()
	var f: Array = t.zip_place(m, 2, 1)
	if f.is_empty(): f = t.zip_place(m, 1, 1)
	t.free()
	var p = m.player; var w = m.world
	p.level = w.roof_of(f[0]); p.lift = w.lift_of(p.level); p.position = w.center_of(f[0]); p.facing = f[1]; p.skills["zipline"] = true; p.parts = 9; p.scrap = 9
	p.try_build(); await create_timer(0.1).timeout; p.try_action(); await create_timer(0.35).timeout; p.set_process(false)
func shot_trade(m) -> void:
	await go(m, "school", Vector2i(24, 1))
	var p = m.player; p.set_process(false)
	m.bounty.talk(m.trader); p.near_trader = true; p.near_kind = "T"; p.near_cell = m.trader.cell; m.trade_open = true
func shot_job(m) -> void:
	m.bounty.talk(m.trader); await create_timer(0.2).timeout
	m.hud.toggle_world_map()
func shot_shop(m) -> void:
	var t = load("res://tests/base.gd").new(); var c: Vector2i = t.yard(m, 5, 5); t.free()
	var p = m.player; p.position = m.world.center_of(c + Vector2i(0, 1)); p.set_process(false); m.world.place_facility(c, "S")
	p.weapons["pistol"] = 0; p.weapons["knife"] = 50; p.ammo["9mm"] = 20; m.bounty.talk(m.trader)
	m.shop.handle_key(7, c); m.shop.handle_key(8, c); p.near_kind = "S"; p.near_cell = c; m.shop_open = true
func shot_factory(m) -> void:
	var t = load("res://tests/base.gd").new(); var c: Vector2i = t.yard(m, 7, 6); t.free()
	var p = m.player; p.position = m.world.center_of(c + Vector2i(4, 4)); p.stash_ammo = 50; p.stash_scrap = 9
	m.world.place_facility(c + Vector2i(2, 2), "W"); m.world.place_facility(c + Vector2i(4, 2), "L"); m.world.place_facility(c + Vector2i(2, 4), "A"); m.world.place_facility(c + Vector2i(5, 2), "G")
func shot_pause(m) -> void:
	m.pause.open()
func shot_camp(m) -> void:
	var b = m.bounty; var o: Dictionary = b.offer_of(m.trader)
	while o["kind"] != "camp": b.offers.clear(); o = b.offer_of(m.trader)
	b.talk(m.trader); m.player.set_process(false); m.player.health = 9999.0
	m.player.position = m.world.center_of(b.target() * 64 + Vector2i(32, 32)); await create_timer(1.2).timeout
	m.player.position = b.fire_at() + Vector2(330, -120); m.player.light_on = false
	m.cycle.is_night = true; m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle._next_wave = 1e9; await create_timer(0.8).timeout
## 소지품 창과 몸 상태 창, 시계
func dress(m) -> void:
	var p = m.player
	for id in ["watch", "hikebag", "vest", "ironpads", "scarf", "gloves", "shinguard", "glasses", "jacket"]: p.give_armor(id)
	p.give_weapon("hatchet"); p.give_weapon("knife"); p.give_weapon("pistol"); p.hold("knife", true)
	p.ammo["9mm"] = 14; p.food = 3; p.bandages = 2; p.scrap = 2; p.money = 45; p.add_item("book:drive1", 1)
	p.hurt(9.0, "l_arm"); p.hurt(26.0, "r_thigh"); p.hurt(14.0, "head"); p.use_bandage("r_thigh"); p.hunger = 74.0
func shot_bag(m) -> void:
	dress(m); m.bag_open = true
func shot_body(m) -> void:
	dress(m); m.body_open = true
func shot_watch(m) -> void:
	dress(m); m.player.stamina = 5.0; m.player.set_process(false)
func shot_diff(m) -> void: m.diff_open = true
## 첫 화면들
func screen(m, mode: String) -> StartScreen:
	var s := StartScreen.new(); s.mode = mode; s.saved = true; m._show_start(s); await create_timer(1.6).timeout
	return s
func shot_title(m) -> void: await screen(m, "title")
func shot_newone(m) -> void: (await screen(m, "new")).job = 2; await create_timer(0.3).timeout
func shot_settings(m) -> void: await screen(m, "set")
func shot_keys(m) -> void: await screen(m, "help")
func shot_story(m) -> void:
	m._become_someone("hunter", "가람"); m._wake_at_home(); m._follow(); m.cam.reset_smoothing()
	m._begin_story({"job": "hunter", "name": "가람"}); await create_timer(8.0).timeout
func shot_home(m) -> void: m._wake_at_home(); m._follow(); m.cam.reset_smoothing(); await create_timer(0.8).timeout
func shot_help(m) -> void: m.hud.toggle_help()
func shot_build(m) -> void: m.build_open = true
func shot_note(m) -> void: m.note_open = true
## 시야: 골목에서 벽 너머와 등 뒤가 어두워지는지. 둘레에 좀비를 빙 둘러 세워요
func shot_sight(m) -> void:
	await go(m, "koreatown", Vector2i(32, 1))
	m.cycle.is_night = false; m.cycle.clock = 600.0
	_ring(m)
func shot_sight_night(m) -> void:
	await shot_sight(m)
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	await create_timer(0.4).timeout
func shot_sight_in(m) -> void:
	await inside(m, "school", "school")
	m.cycle.is_night = false; m.cycle.clock = 600.0
	_ring(m)
func _ring(m) -> void:
	m.player.set_process(false)
	for z in m.zombies.get_children(): z.queue_free()
	for i in 12:
		var at: Vector2 = m.player.position + Vector2.from_angle(TAU * i / 12.0) * (170.0 + (i % 3) * 90.0)
		if m.world.walkable(m.world.cell_of(at), 0):
			var z = m.make_zombie_at(at); z.set_process(false); z.look = Vector2(1, 1)
## 새 그림 견본: 주택가의 집과 골목. old_로 시작하면 예전 그림으로 찍어요
func _house(m) -> Dictionary:
	m.cycle.is_night = false; m.cycle.clock = 900.0
	# 앞마당이 트여 있고 가까이에 울타리와 나무가 있는 집
	var best := {}; var best_n := -1.0
	for b in m.world.buildings.values():
		if b["type"] != "house" or b["roof"] != 1 or b["w"] < 6: continue
		var n := 0.0
		for y in range(b["y"] + b["h"], b["y"] + b["h"] + 9):
			for x in range(b["x"] - 4, b["x"] + b["w"] + 8):
				var t: String = m.world.tile_at(Vector2i(x, y))
				if m.world.roof_of(Vector2i(x, y)) > 0: n -= 3.0
				elif t in "Ft": n += 4.0
				elif t == ",": n += 0.5
		if best.is_empty() or n > best_n: best = b; best_n = n
	return best
func _stage(m, at: Vector2i, look: Vector2) -> void:
	m.player.position = m.world.center_of(at); m.player.look = look
	m.player.set_process(false)
	for z in m.zombies.get_children(): z.queue_free()
	await create_timer(0.8).timeout
	m.cam.reset_smoothing()
func shot_art_street(m) -> void:
	await create_timer(0.6).timeout
	var b := _house(m)
	await _stage(m, Vector2i(b["x"] + b["w"] / 2, b["y"] + b["h"] + 1), Vector2(1, 0.4))
	m.cam.zoom = Vector2.ONE * 1.6
	for d in [Vector2(150, 60), Vector2(210, -10), Vector2(260, 110), Vector2(90, 190)]:
		var z = m.make_zombie_at(m.player.position + d); z.set_process(false); z.look = Vector2(-1, 0.2); z.moving = true; z.anim_phase = d.x; z.state = Zombie.State.CHASE if d.y > 50 else Zombie.State.WANDER
func shot_art_in(m) -> void:
	await create_timer(0.6).timeout
	var b := _house(m)
	for y in range(b["y"] + 2, b["y"] + b["h"]):
		for x in range(b["x"] + 2, b["x"] + b["w"]):
			if m.world.tile_at(Vector2i(x, y)) == "f": await _stage(m, Vector2i(x, y), Vector2(0.3, 1)); return
func shot_art_night(m) -> void:
	await shot_art_street(m)
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	await create_timer(0.4).timeout
func shot_old_street(m) -> void: m.view.swap_art(); await shot_art_street(m)
func shot_old_in(m) -> void: m.view.swap_art(); await shot_art_in(m)
func shot_old_night(m) -> void: m.view.swap_art(); await shot_art_night(m)
## 안쪽을 가까이서
func shot_art_room(m) -> void: await shot_art_in(m); m.cam.zoom = Vector2.ONE * 1.6
func shot_old_room(m) -> void: m.view.swap_art(); await shot_art_room(m)
## 사람들을 한 줄로: 플레이어, 약탈자 셋, 주민, 손님, 좀비 네 종류
func shot_cast(m) -> void:
	var t = load("res://tests/base.gd").new(); var c: Vector2i = t.yard(m, 9, 9); t.free()
	var p = m.player; p.position = m.world.center_of(c + Vector2i(-3, 3)); p.set_process(false)
	for w in {"head": "armyhelmet", "body": "vest", "legs": "cargo", "feet": "armyboots", "back": "hikebag"}.keys():
		p.worn[w] = {"head": "armyhelmet", "body": "vest", "legs": "cargo", "feet": "armyboots", "back": "hikebag"}[w]
	p.equipped = "rifle"; p.weapons["rifle"] = 0; p.look = Vector2(1, 1)
	m.view.sight.on = false; m.cam.zoom = Vector2.ONE * 1.6
	for z in m.zombies.get_children(): z.queue_free()
	var row := 0
	for arm in ["", "blade", "gun"]:
		var r = Raider.new(); r.world = m.world; r.player = p; r.weapon = arm; m.raiders.add_child(r); r.set_process(false)
		r.position = m.world.center_of(c + Vector2i(-2 + row, 2 - row)) + Vector2(12, 12); r.look = Vector2(1, 0.6); row += 1
	for kind in ["walker", "brute", "climber", "walker"]:
		var z = m.make_zombie_at(p.position); z.kind = kind; z.set_process(false); z.moving = true; z.anim_phase = row * 1.3
		z.position = m.world.center_of(c + Vector2i(-2 + row, 2 - row)); z.look = [Vector2(-1, 0.6), Vector2(0, 1), Vector2(1, 1)][row % 3]; row += 1
	for i in 2:
		var q = Customer.new(); q.world = m.world; q.shop_sim = m.shop; q.shop_cell = c; q.position = m.world.center_of(c + Vector2i(-1 + i, 4 - i)); m.customers.add_child(q); q.set_process(false); q.look = Vector2(0, 1)
	m.cam.reset_smoothing()
## 좀비들의 몸
func undead(m, at: Vector2, step := 1.0) -> void:
	var i := 0
	for e in [["walker", 0], ["walker", 1], ["walker", 3], ["walker", 4], ["walker", 12], ["fat", 3], ["soldier", 2], ["half", 5], ["listener", 1], ["climber", 4], ["brute", 7], ["giant", 0]]:
		var z = m.make_zombie_at(at); z.kind = e[0]; z.salt = e[1]; z.set_process(false); z.state = 2; z.moving = true; z.anim_phase = i * 1.3
		var u: float = (i % 6 - 2.5) * 62.0 * step; var v: float = (i / 6 - 0.5) * 150.0 * step
		z.position = at + Vector2(u + v, -u + v) * 0.72; z.look = [Vector2(-0.6, 1), Vector2(0, 1), Vector2(0.8, 1)][i % 3]; i += 1
func shot_zoo(m) -> void:
	var t = load("res://tests/base.gd").new(); var c: Vector2i = t.yard(m, 11, 11); t.free(); m.player.position = m.world.center_of(c + Vector2i(5, 5)); m.player.set_process(false); m.view.sight.on = false
	for z in m.zombies.get_children(): z.queue_free()
	await create_timer(0.6).timeout
	for z in m.zombies.get_children(): z.queue_free()
	undead(m, m.player.position + Vector2(20, 20)); m.player.position -= Vector2(300, 300) * 0.0; m.cam.zoom = Vector2.ONE * 2.0; m.cam.reset_smoothing()
func shot_giant(m) -> void:
	await go(m, "nightlife", Vector2i(32, 32)); m.view.sight.on = false; m.player.set_process(false); var p = m.player.position
	for z in m.zombies.get_children(): z.queue_free()
	var g = m.make_zombie_at(p + Vector2(10, 150), "giant"); g.salt = 0; g.look = Vector2(0.9, 0.5); g.roar_t = 0.4; g.set_process(false)
	for i in 9: var z = m.make_zombie_at(p + Vector2(-70 - i * 34, 95 + (i * 71) % 120), ["walker", "walker", "soldier", "fat", "half"][i % 5]); z.set_process(false); z.state = 2; z.moving = true; z.anim_phase = i; z.look = Vector2(1, 0.5)
## 사고 난 차와 시신이 많은 거리
func ruin(m, kinds: Array, skip := 0, zoom := 1.0) -> void:
	var pl = m.world.plan; var best := Vector2.ZERO; var most := 0
	for i in range(pl.kind.size()):
		var key := Vector2i(i % Region.SW, i / Region.SW)
		if not pl.kind[i] in kinds or pl.places.has(key) or pl.sites.has(key): continue
		skip -= 1
		if skip >= 0: continue
		if skip < -24: break
		var s := Sector.generate(pl, key)
		for v in s.vehicles:
			if v.get("fate", "") == "": continue
			var at := Vector2(v["x"], v["y"]); var n := 0
			for o in s.vehicles: n += 3 * int(o.get("fate", "") != "" and Vector2(o["x"], o["y"]).distance_to(at) < 420.0)
			for c in s.things: n += int(not Aftermath.dead_in(s.things[c]).is_empty() and s.roof_of(c) == 0 and m.world.center_of(c).distance_to(at) < 420.0)
			if n > most: most = n; best = at
	m.player.position = best + Vector2(70, 70); await create_timer(1.4).timeout
	for z in m.zombies.get_children():
		if z.position.distance_to(m.player.position) < 260.0: z.queue_free()
	m.player.set_process(false); m.player.health = 100.0; m.cam.zoom *= zoom; m._follow(); m.cam.reset_smoothing()
func shot_ruin_down(m) -> void: await ruin(m, [Region.DOWN])
func shot_ruin_com(m) -> void: await ruin(m, [Region.COM], 30)
func shot_ruin_res(m) -> void: await ruin(m, [Region.RES], 60)
func shot_ruin_near(m) -> void: await ruin(m, [Region.COM], 90, 1.7)
func shot_ruin_night(m) -> void: m.cycle.clock = 5000.0; await ruin(m, [Region.DOWN], 30)
## 탈것 여섯 가지
func shot_cars(m) -> void:
	await go(m, "airport", Vector2i(32, 48)); m.player.position += Vector2(0, 90)
	var i := 0
	for kind in ["car", "car", "motorcycle", "bicycle", "boat", "helicopter", "plane"]:
		m._make_vehicle({"id": "s%d" % i, "kind": kind, "x": m.player.position.x - 330 + (i % 4) * 170 + (i / 4) * 120, "y": m.player.position.y + 60 + (i % 4) * -90 - (i / 4) * 190, "dir": i * 0.9, "fuel": 100.0, "hp": 200.0 if i != 1 else 0.0})
		i += 1
	await create_timer(0.3).timeout; m.cam.reset_smoothing()
## 밤의 내 거점
func shot_home_night(m) -> void:
	await shot_factory(m)
	var p = m.player; var c: Vector2i = m.world.cell_of(p.position) - Vector2i(4, 4)
	m.world.place_facility(c + Vector2i(5, 5), "D"); m.world.place_facility(c + Vector2i(1, 5), "S"); m.world.place_facility(c + Vector2i(6, 4), "P")
	p.set_process(false); m.world.facilities[c + Vector2i(5, 2)]["on"] = true
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9
	m.cam.zoom = Vector2.ONE * 1.6
	await create_timer(0.6).timeout; m.cam.reset_smoothing()
## 밤에 불이 켜진 집 안의 거점, 상인, 겨울 거리, 오토바이
func shot_home_in(m) -> void:
	await shot_art_in(m)
	var c: Vector2i = m.world.cell_of(m.player.position); var n := 0
	for d in [Vector2i(1, 1), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(1, 0)]:
		if m.world.tile_at(c + d) == "f" and n < 3: m.world.place_facility(c + d, ["D", "W", "P"][n]); n += 1
	m.cycle.clock = DayCycle.DAY_LEN + 600.0; m.cycle.is_night = true; m.cycle._next_wave = 1e9; m.player.light_on = false
	m.cam.zoom = Vector2.ONE * 1.6
	await create_timer(0.4).timeout
func shot_trader(m) -> void:
	await create_timer(0.5).timeout
	await _stage(m, m.traders.keys()[0] + Vector2i(1, 2), Vector2(-1, -1)); m.cam.zoom = Vector2.ONE * 1.6
func shot_winter(m) -> void:
	while DayCycle.season_of(m.cycle.day) != 3: m.cycle.day += 5
	await shot_art_street(m)
func shot_ride(m) -> void:
	await go(m, "police", Vector2i(1, 24))
	var v = m._make_vehicle({"id": "d", "kind": "motorcycle", "x": m.player.position.x, "y": m.player.position.y, "dir": 0.3, "fuel": 100.0, "hp": 100.0})
	await create_timer(0.1).timeout
	m.player.near_vehicle = v; m.player.use_vehicle(); m.cam.zoom = Vector2.ONE * 1.6
## 주변 지도, 계단 중간
func shot_mini(m) -> void:
	await shot_homes(m); m.hud._map_root.visible = true
	await create_timer(1.0).timeout
func shot_stair(m) -> void:
	await upstairs(m, "school", "school", 1)
	var p = m.player; var b = m.world.buildings[m.world.building_at(m.world.cell_of(p.position))]
	m.world.floors.go(m.world.floors.bid, 0); p.set_process(false)
	var s: Vector2i = Buildings.stair_up(b, 0); var at: Vector2i = m.world.floors.landing(s, 0)
	var way := Vector2(s - at); p.position = m.world.center_of(s) - way * 24.0; p._on_stairs(p.position - way * 5.0, 0.01)
	p.position += way * 22.0; p._on_stairs(p.position - way * 22.0, 1.0); p.look = Vector2(way.x - way.y, way.x + way.y); p.aiming = true
	await create_timer(0.3).timeout; m.cam.reset_smoothing()
## 그 등급 도시의 한가운데 (0 마을 ~ 3 대도시). 구역 안의 자리 at
func core(m, grade: int, at := Vector2i(6, 30), off := Vector2i.ZERO) -> void:
	for t in m.world.plan.towns:
		if t["rank"] == grade:
			var key := Vector2i(t["x"], t["y"]) + off
			for i in 12:
				if m.world.plan.is_wet(key): key.x += 1
			m.player.position = m.world.center_of(key * 64 + at); m.player.level = 0; m.player.lift = 0.0
			break
	await create_timer(1.6).timeout
	m.player.settle(); m.player.health = 100.0; m.cam.reset_smoothing()
func shot_metro(m) -> void: await core(m, 3)
func shot_metro2(m) -> void: await core(m, 3, Vector2i(34, 7), Vector2i(3, 2))
func shot_metrores(m) -> void: await core(m, 3, Vector2i(3, 40), Vector2i(0, -18))
func shot_big(m) -> void: await core(m, 2)
func shot_mid(m) -> void: await core(m, 1, Vector2i(6, 30), Vector2i(1, 1))
func shot_village(m) -> void: await core(m, 0)
## 땅 위의 탈것 전부 (화면에 7개씩 네 줄)
func shot_garage(m) -> void:
	await go(m, "airport", Vector2i(32, 40)); m.player.position += Vector2(0, 240)
	var w = m.world; var mid: Vector2 = w.iso(m.player.position); var i := 0
	for v in m.vehicles.get_children(): v.queue_free()
	for kind in Vehicle.KINDS:
		if Vehicle.KINDS[kind]["medium"] != "ground": continue
		var at: Vector2 = w.from_iso(mid + Vector2((i % 6 - 2.5) * 285, (i / 6 - 1.5) * 235 + 30))
		m._make_vehicle({"id": "s%d" % i, "kind": kind, "x": at.x, "y": at.y, "dir": [0.35, 1.2, 2.0, -0.4, 0.0, 1.57][(i * 5 + i / 6) % 6], "fuel": 100.0, "hp": 200.0, "tint": i, "shells": 5})
		i += 1
	m.player.position += Vector2(20, 20)
	await create_timer(0.3).timeout; m.cam.reset_smoothing()
## 탱크를 몰며 쏘는 중
func shot_tank(m) -> void:
	await core(m, 2)
	var p = m.player
	var v = m._make_vehicle({"id": "t", "kind": "tank", "x": p.position.x, "y": p.position.y, "dir": -PI / 2, "fuel": 600.0, "hp": 2600.0, "shells": 9})
	for i in 5: m._make_vehicle({"id": "p%d" % i, "kind": ["taxi", "bus", "police", "sports", "suv"][i], "x": p.position.x + (110 if i % 2 else -110), "y": p.position.y - 360 + i * 170, "dir": PI / 2, "fuel": 100.0, "hp": 200.0, "tint": i})
	await create_timer(0.1).timeout
	p.near_vehicle = v; p.use_vehicle(); p.prof["drive"] = 3; await create_timer(0.3).timeout
	v.trip = 164.6
	print(v.fire(p.position + Vector2(10, -420))); v.aim = -PI / 2; p.set_process(false); await create_timer(0.38).timeout
func shot_ride2(m) -> void:
	await core(m, 1, Vector2i(3, 30))
	var p = m.player
	for i in 3:
		m._make_vehicle({"id": "b%d" % i, "kind": ["scooter", "bicycle", "van"][i], "x": p.position.x + 80 + i * 60, "y": p.position.y + 120 - i * 160, "dir": 0.8 + i, "fuel": 100.0, "hp": 100.0, "tint": i})
	var v = m._make_vehicle({"id": "d", "kind": "motorcycle", "x": p.position.x, "y": p.position.y, "dir": PI / 2, "fuel": 300.0, "hp": 100.0})
	await create_timer(0.1).timeout
	p.near_vehicle = v; p.use_vehicle(); p.prof["bike"] = 3
	var e := InputEventKey.new(); e.physical_keycode = KEY_W; e.keycode = KEY_W; e.pressed = true; Input.parse_input_event(e)
	await create_timer(0.9).timeout
## 총: 소지품 창의 총 칸, 모든 총의 옆모습, 손에 든 모습, 저격, 로켓
func arm(m, id: String, mods: Array) -> void:
	var p = m.player; p.give_weapon(id); p.equipped = id; p.off_hand = ""; p.mags[id] = Gear.WEAPONS[id]["mag"]; p.ammo[Gear.WEAPONS[id]["ammo"]] = 40
	for mod in mods: p.add_item("mod:" + mod, 1); p.attach(mod)
func shot_gunbag(m) -> void:
	dress(m); m.player.health = 100.0; m.player.wounds = {}; m.body_open = false
	for id in ["ak47", "m870", "python", "m24", "rpg7"]: m.player.give_weapon(id)
	arm(m, "m4", ["reddot", "suppressor", "vgrip", "extmag", "laser", "tacstock"]); m.player.add_item("mod:scope8", 1); m.player.add_item("mod:bipod", 1); m.bag_open = true
class Rack extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("1b1d21")); var i := 0
		for id in Arsenal.GUNS:
			var at := Vector2(12 + (i % 9) * 212, 10 + (i / 9) * 128); i += 1
			Arsenal.draw(self, id, Rect2(at + Vector2(4, 24), Vector2(196, 84))); draw_string(UiPanel.font(), at + Vector2(6, 16), Gear.WEAPONS[id]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
func shot_rack(m) -> void:
	var r := Rack.new(); r.size = Vector2(1920, 1080); m.hud.add_child(r); await create_timer(0.3).timeout
func shot_held(m) -> void:
	var p = m.player; p.set_process(false); p.aiming = false; var i := 0; var v = m.view
	for c in m.hud.get_children(): if c is Rack: c.free()
	m.close_menus(); m.zombies.process_mode = Node.PROCESS_MODE_DISABLED
	var sheet := Image.create(1200, 1000, false, Image.FORMAT_RGBA8)
	for id in ["pistol", "mp5", "m4", "ak47", "rifle", "m870", "m249", "m24", "rpg7", "bazooka", "m79", "shotgun"]:
		p.equipped = id; p.weapons[id] = 0
		for k in 2:
			p.look = [Vector2(1, 1), Vector2(1, 0)][k]; p.aiming = k == 1; await create_timer(0.05).timeout; await RenderingServer.frame_post_draw
			var im: Image = root.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(im, Rect2i(im.get_width() / 2 - 75, im.get_height() / 2 - 85, 150, 160), Vector2i((i % 4) * 300 + k * 150, (i / 4) * 320))
		i += 1
	sheet.save_png(OS.get_cmdline_user_args()[0] + "/held_all.png"); p.aiming = false
func shot_snipe(m) -> void:
	var p = m.player; arm(m, "m24", ["scope8", "bipod"]); p.set_process(false); p.aiming = true; p.aim_time = 3.0; p.look = Vector2(1, 0.3)
	Input.warp_mouse(Vector2(1700, 700)); await create_timer(1.0).timeout
func shot_rocket(m) -> void:
	var p = m.player; p.set_process(false); arm(m, "rpg7", []); p.aiming = true; p.aim_time = 3.0; p._aim_far = 420.0; p.look = Vector2(1, 1); p._act_cooldown = 0.0
	for i in 5: m.make_zombie_at(p.position + Vector2(400 + i * 14, (i - 2) * 30))
	p.attack(Vector2.RIGHT); await create_timer(0.02).timeout
## 날씨: 비 오는 거리, 비 오는 밤, 집 안에서 보는 비, 눈
func sky(m, rain: float, season: int, night := false) -> void:
	m.cycle.set_process(false); m.cycle.darkness = 1.0 if night else 0.0
	m.world.rain = rain; m.world.wind = 0.5; m.world.fog = 0.15; m.world.season = season; m.world.darkness = m.cycle.darkness
	await create_timer(0.8).timeout
func shot_rain(m) -> void: await go(m, "koreatown", Vector2i(32, 1)); await sky(m, 0.95, 0)
func shot_drizzle(m) -> void: await shot_homes(m); await sky(m, 0.35, 0)
func shot_rain_night(m) -> void: await go(m, "koreatown", Vector2i(32, 1)); await sky(m, 0.9, 0, true)
func shot_bolt(m) -> void: await shot_rain_night(m); m.weather.set_process(false); m.weather.flash = 0.9
func shot_rain_home(m) -> void: await shot_home(m); await sky(m, 0.95, 0)
func shot_snow(m) -> void: await go(m, "koreatown", Vector2i(32, 1)); await sky(m, 0.9, 3)
## 눕기, 잠든 화면, 졸음
func shot_bed(m) -> void:
	await shot_home(m); m.sleep.set_process(false); m.player.asleep = true
	m.player.lying = m.world.center_of(m.player.near_bed); m.sleep.lids = 0.35
func shot_asleep(m) -> void: await shot_bed(m); m.sleep.lids = 1.0; dress(m)
func shot_drowsy(m) -> void: await shot_home(m); m.sleep.set_process(false); m.player.tired = 95.0; m.player.wet = 80.0; m.body_open = true; m.sleep.lids = 0.12
## 짐승들: 도시와 들판
func beasts(m, wild: bool) -> Vector2:
	m.wildlife.auto = false
	for z in m.zombies.get_children(): z.free()
	if wild:
		var p: Region = m.world.plan
		for i in p.kind.size():
			var k := Vector2i(i % Region.SW, i / Region.SW)
			if p.kind[i] == Region.WILD and not p.places.has(k) and not p.is_wet(k) and p.roads_at(k) == 0 and k.x > 8 and k.y > 8:
				m.player.position = m.world.center_of(k * 64 + Vector2i(32, 32)); break
		await create_timer(1.4).timeout
	for z in m.zombies.get_children(): z.free()
	m.cycle.set_process(false); m.weather.set_process(false); m.world.rain = 0.0; m.world.fog = 0.0; m.cycle.darkness = 0.0; m.world.darkness = 0.0
	m.player.set_process(false); m.player.look = Vector2(1, 0.4); m._follow(); m.cam.reset_smoothing()
	return m.player.position
func put(m, kind: String, off: Vector2, n := 1) -> Array:
	var a: Array = m.wildlife.release(kind, m.player.position + m.world.from_iso(off), n)
	for x in a: x.set_process(false)
	return a
func shot_birds(m) -> void:
	await beasts(m, false)
	var a := put(m, "pigeon", Vector2(110, 40), 7); var c := put(m, "crow", Vector2(-160, 60), 4)
	for i in a.size():
		if i % 2: a[i].anim = "eat"
	for i in 3: c[i].state = Animal.State.FLY; c[i].lift = 0.6 + i * 0.5; c[i].anim_phase = i * 1.6
	put(m, "cat", Vector2(60, -70)); put(m, "rat", Vector2(-40, 70))
	put(m, "cat", Vector2(150, -90))[0].anim = "sit"
	m.cam.zoom = Vector2.ONE * 1.8
func shot_game(m) -> void:
	await beasts(m, true)
	put(m, "deer", Vector2(170, 20), 3); put(m, "gorani", Vector2(-150, 90), 2)
	var b := put(m, "boar", Vector2(-190, -60), 2); b[1].moving = true; b[1].fast = true; b[1].anim_phase = 2.0
	var d = put(m, "deer", Vector2(40, 90))[0]; d.hurt(999.0, m.player.position); await create_timer(0.3).timeout
	m.cam.zoom = Vector2.ONE * 1.8
func shot_pack(m) -> void:
	await beasts(m, false)
	m.cycle.darkness = 0.85; m.world.darkness = 0.85
	var a := put(m, "stray", Vector2(150, 40), 5)
	for i in 5:
		a[i].position = m.player.position + Vector2.from_angle(i * 0.9 - 1.6) * (100.0 + i * 14.0); a[i]._face(m.player.position - a[i].position)
		if i % 2: a[i].moving = true; a[i].anim_phase = i * 1.3
	a[2].anim = "bite"; a[2].anim_t = 0.5; a[2].moving = false
	m.cam.zoom = Vector2.ONE * 1.8
## 기르는 짐승들: 우리, 말 타기, 개
func shot_barn(m) -> void:
	await beasts(m, true)
	var c: Vector2i = m.world.cell_of(m.player.position) + Vector2i(-3, -3)
	for y in range(-1, 6):
		for x in range(-1, 8):
			var e := c + Vector2i(x, y)
			if x < 0 or y < 0 or x > 6 or y > 4: m.world.set_tile(e, "B" if (x == 7 and y == 2) else "F")
			else: m.world.set_tile(e, ",")
	m.world.place_barricade(c + Vector2i(7, 1)); m.world._rezone(c)
	m.world.place_facility(c + Vector2i(1, 0), "K"); m.world.facilities[c + Vector2i(1, 0)]["feed"] = 9.0; m.world.place_facility(c + Vector2i(3, 0), "K")
	var i := 0
	for e: Array in [["cow", 5, 1, 9], ["cow", 4, 3, 1], ["sheep", 1, 2, 9], ["sheep", 2, 3, 9], ["pig", 5, 4, 9], ["pig", 6, 3, 1], ["chicken", 0, 1, 9], ["chicken", 1, 1, 9], ["chicken", 0, 3, 0], ["horse", 3, 4, 9], ["dog", 4, 2, 9]]:
		var r: Dictionary = m.ranch._new_rec(e[0], m.world.center_of(c + Vector2i(e[1], e[2])), e[3]); r["coat"] = i; i += 1
		var a = m.ranch._bring_out(r); a.set_process(false); a.look = Vector2.from_angle(i * 1.1)
		if i % 4 == 1: a.anim = "eat"
		if e[0] == "dog": a.anim = "sit"
		if e[0] == "chicken" and i == 8: a.anim = "lie"
	m.player.position += Vector2(60, 60); m._follow(); m.cam.zoom = Vector2.ONE * 1.8; m.cam.reset_smoothing()
func shot_horse(m) -> void:
	await beasts(m, true)
	for i in 5:
		var v = m._make_vehicle({"id": "h%d" % i, "kind": "horse", "x": m.player.position.x + [0, 110, -110, 90, -100][i], "y": m.player.position.y + [0, -90, 60, 100, -70][i], "dir": i * 1.25, "fuel": 0.0, "hp": 200.0, "tint": i})
		v.speed = [420.0, 0.0, 120.0, 600.0, 0.0][i]; v.rider = m.player if i != 4 else null
		if i == 0: m.player.vehicle = v
		v.set_process(false); v.hop = 0.35 if i == 3 else 0.0
	m.ranch.set_process(false); m.cam.zoom = Vector2.ONE * 1.8
func shot_herd(m) -> void:
	await shot_barn(m); m.player.near_pet = m.ranch.body(1); m.pet_of = m.ranch.body(1); m.ranch.pets[1]["hunger"] = 1
func shot_market(m) -> void:
	m.player.position = m.world.center_of(m.trader.cell + Vector2i(0, 1)); m.player.set_process(false); m.player.near_trader = true; m.player.near_kind = "T"; m.player.near_cell = m.trader.cell
	m.player.wool = 3; m.trade_open = true; m.gear_page = true; m.gear_tab = 4; await create_timer(0.6).timeout
## 살림: 화덕, 빗물통, 보관함, 냉장고, 건조대와 요리 창
func shot_living(m) -> void:
	var w = m.world; var c: Vector2i = w.cell_of(m.player.position)
	for r in range(2, 30):
		var o := c + Vector2i(r, 3); var good := true
		for y in 5:
			for x in 8: good = good and w.is_open(o + Vector2i(x, y))
		if good: c = o; break
	m.player.position = w.center_of(c + Vector2i(3, 3)); m.cycle.darkness = 0.0; m.cycle.set_process(false); w.darkness = 0.0
	var i := 0
	for t in ["C", "V", "N", "E", "Y"]: w.place_facility(c + Vector2i(i, 1), t); i += 1
	w.facilities[c + Vector2i(0, 1)]["heat"] = 3; w.facilities[c + Vector2i(1, 1)]["water"] = 20.0; w.facilities[c + Vector2i(3, 1)]["powered"] = true
	w.facilities[c + Vector2i(4, 1)]["jobs"] = [["jerky", 2, 9e9], ["driedfruit", 2, 9e9], ["driedfish", 2, 9e9]]
	m.player.stuff = {"meat": 2, "rawwater": 2, "veg": 1, "water": 1}; m.player.planks = 3; m.player.vit.thirst = 80.0; m.player.vit.gloom = 80.0; m.player.vit.stress = 60.0; m.player.vit.dirt = 90.0
	m.player.near_kind = "C"; m.player.near_cell = c + Vector2i(0, 1); w.redraw_all() if w.has_method("redraw_all") else null
	await create_timer(0.4).timeout; m.cam.reset_smoothing(); m.open_ask(m.home.cook_ask(c + Vector2i(0, 1)))
## 하늘에서 벌어지는 일: 떨어진 헬기, 낙하산, 천막, 라디오 창
func shot_sky(m) -> void:
	var w = m.world; var ev = m.events; m.cycle.set_process(false); m.cycle.darkness = 0.0; w.darkness = 0.0; w.now = 9000.0
	var p: Vector2 = m.player.position
	var add := func(kind: String, off: Vector2, roll: float) -> void:
		ev.live.append({"kind": kind, "at": 8800.0, "until": 9e9, "x": p.x + off.x, "y": p.y + off.y, "roll": roll, "step": 2, "known": false})
	add.call("crash", Vector2(-260, -420), 0.6); add.call("camp", Vector2(330, -60), 0.8); add.call("drop", Vector2(-420, 60), 0.9)
	await create_timer(1.0).timeout
	for r in m.raiders.get_children(): r.queue_free()
	for z in m.zombies.get_children(): z.set_process(false)
	ev.falling.append({"at": p + Vector2(40, 330), "left": 3.6, "ev": ev.live[2]}); ev._launch("helicopter", p + Vector2(200, -250), p + Vector2(3000, 200), "pass", ev.live[0])
	m.player.stuff = {"radio": 1, "battery": 1}; Items.use(m.player, "radio"); m.cam.reset_smoothing()
## 불타는 집과 시체들, 피를 뒤집어쓴 나, 눈먼 놈
func shot_blaze(m) -> void:
	var w = m.world; m.cycle.set_process(false); m.cycle.darkness = 0.75; w.darkness = 0.75; w.wind = 0.4; w.season = 2
	var p: Vector2 = m.player.position; m.player.vit.guts = 90.0; m.player.set_process(false)
	for i in 9: m.corpses.add(p + Vector2(-160 + i * 34, 90 + (i * 37) % 80), Vector2(1, i - 4), ["walker", "raider", "climber", "listener"][i % 4], 0); m.corpses.list[-1]["at"] = w.now - i * 4000.0
	var z = m.make_zombie_at(p + Vector2(120, 40), "listener"); z.set_process(false); z.look = Vector2(-1, 0.4)
	var n := 0
	for y in range(-9, 10):
		for x in range(-9, 10):
			var c: Vector2i = w.cell_of(p) + Vector2i(x, y)
			if w.tile_at(c) in ["f", "u", "F", ",", "t", "d"] and (x * 7 + y * 3) % 3 == 0 and n < 60 and y < 2: m.fire.ignite(c, 1.1); n += 1
	for i in 5: m.fire.burnt[Vector3i(w.cell_of(p).x - 2 + i, w.cell_of(p).y + 3, 0)] = true
	m.cam.reset_smoothing()
## 둘이 같이 다니기: 동료 셋과 전축
func shot_mates(m) -> void:
	var w = m.world; m.cycle.set_process(false); m.cycle.darkness = 0.1; w.darkness = 0.1; var p: Vector2 = m.player.position; var c: Vector2i = w.cell_of(p)
	for z in m.zombies.get_children(): z.queue_free()
	for i in 3:
		var f = m.company.meet(p + Vector2(-90 + i * 90, 70), i == 2); f.weapon = ["club", "", ""][i]; f.look = Vector2(1, 0.5 - i * 0.6); f.set_process(false)
	w.place_facility(c + Vector2i(1, -1), "O"); w.facilities[c + Vector2i(1, -1)]["powered"] = true if w.facilities.has(c + Vector2i(1, -1)) else false
	m.player.set_process(false); await create_timer(0.3).timeout; m.open_ask(Company.TalkAsk.new(m.company, m.company.all()[0])); m.cam.reset_smoothing()
## 칸을 차지하는 가방
func shot_grid(m) -> void:
	dress(m); var p = m.player; p.worn["back"] = "schoolbag"; p.armors["schoolbag"] = true; p.weapons = {"maul": 80, "spear": 50, "shotgun": 0, "pistol": 0, "knife": 50, "club": 40}; p.equipped = "maul"; p.scrap = 3; p.planks = 5; p.food = 4; p.parts = 9; p.bandages = 6; p.ammo = {"9mm": 60, "shell": 12}
	p.stuff = {"water": 4, "tape_a": 1, "lp_b": 1, "can": 3, "meat": 2, "guitar": 1, "candle": 2, "soju": 1, "radio": 1}; m.bag_open = true; await create_timer(0.3).timeout; m.hud.bag._pick = "can"
	var c: Vector2i = m.world.cell_of(p.position); m.world.place_facility(c + Vector2i(2, 0), "Z"); m.world.facilities[c + Vector2i(2, 0)]["charge"] = 5000.0
## 덧댄 차와 트레일러, 뜯는 창
func shot_convoy(m) -> void:
	var w = m.world; var p: Vector2 = m.player.position; m.cycle.set_process(false); m.cycle.darkness = 0.0; w.darkness = 0.0
	for v in m.vehicles.get_children(): v.queue_free()
	for z in m.zombies.get_children(): z.queue_free()
	await create_timer(0.1).timeout
	var i := 0
	for row in [["pickup", 0.45, Vector2(-90, -150)], ["suv", 2.0, Vector2(150, 60)], ["bus", -0.5, Vector2(330, -330)]]:
		var v = m._make_vehicle({"id": "dev%d" % i, "kind": row[0], "x": p.x + row[2].x, "y": p.y + row[2].y, "dir": row[1], "fuel": 300.0, "hp": 300.0, "tint": i + 1}); v.used = true; v.armor = {"front": ["spikes", 1.0], "side": ["sheets", 1.0], "window": ["bars", 1.0]}
		var t = m._make_vehicle({"id": "devt%d" % i, "kind": "trailer" if i < 2 else "car", "x": v.position.x - v.heading.x * 180, "y": v.position.y - v.heading.y * 180, "dir": row[1], "fuel": 0.0, "hp": 200.0, "tint": 3}); m.garage.hitch(v, t); t.position = v.position; v.pull(); v.pull()
		if i == 0: t.add_cargo("scrap", 70)
		i += 1
	m.player.position = p + Vector2(-40, -60); m.player.stuff["tire"] = 1
	await create_timer(0.3).timeout; m.garage.ask(m.vehicles.get_child(m.vehicles.get_child_count() - 6)); m.cam.reset_smoothing()
## 풀에 덮인 도시와 첫날 밤
func shot_wild(m) -> void: Era.id = "later"; await create_timer(0.2).timeout; await core(m, 2); m.world.growth = 0.95; m.cycle.set_process(false)
func shot_wildhome(m) -> void: Era.id = "later"; await create_timer(0.4).timeout; m.cam.reset_smoothing()
func shot_wild3(m) -> void: await core(m, 1, Vector2i(6, 30), Vector2i(1, 1)); m.cycle.set_process(false); m.world.growth = 0.5; m.world.season = 1
func shot_firstnight(m) -> void: Era.id = "first"; m.cycle.clock = 4200.0; m.cycle.is_night = true; await create_timer(0.3).timeout; await core(m, 1, Vector2i(6, 30), Vector2i(1, 1))
## 사람들이 남긴 것 (traces.gd). 그 종류가 든 구역을 시작한 곳에서 가까운 것부터 찾아요
func trace(m, id: String, off := Vector2i(0, 3)) -> void:
	var pl = m.world.plan; var keys: Array = []
	for i in range(pl.kind.size()): if pl.kind[i] != Region.WILD: keys.append(Vector2i(i % Region.SW, i / Region.SW))
	keys.sort_custom(func(a, b): return Traces._cheb(a, pl.start_key) < Traces._cheb(b, pl.start_key))
	for key in keys:
		var s := Sector.generate(pl, key)
		var all: Dictionary = s.tops if id == "paint" else s.things
		for c in all:
			var t: Dictionary = all[c]
			if t["id"] != id and t.get("word", "") != id or (id == "paint" and s.roof_of(c) > 4): continue
			if id == "paint": off = Vector2i(1, 2)
			if id != "paint" and not s.is_open(c + off): continue
			if t.get("under", "") == "f": continue
			m.player.position = m.world.center_of(c + off)
			await create_timer(0.8).timeout
			m.player.level = s.roof_of(c) if id == "paint" else 0; m.player.lift = m.world.lift_of(m.player.level)
			for z in m.zombies.get_children(): if z.position.distance_to(m.player.position) < 260.0: z.queue_free()
			m.player.health = 100.0; await create_timer(0.3).timeout; m._follow(); m.cam.reset_smoothing(); return
	print("SCRIPT 없음: ", id)
func site(m, id: String, near: String, off := Vector2i(3, 3)) -> void:
	var key: Vector2i = m.world.plan.sites.find_key(id)
	for c in Sector.generate(m.world.plan, key).things:
		if m.world.plan.sites[key] == id and Sector.generate(m.world.plan, key).things[c]["id"] == near:
			m.player.position = m.world.center_of(c + off); break
	await create_timer(1.0).timeout
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing()
func shot_tr_village(m) -> void: await site(m, "village", "barrel", Vector2i(1, 2))
func shot_tr_jam(m) -> void: await site(m, "jam", "note", Vector2i(1, 0))
func shot_tr_shelter(m) -> void: await site(m, "shelter", "board", Vector2i(2, 4))
func shot_tr_alley(m) -> void: await trace(m, "heap_sofa")
func shot_tr_alley2(m) -> void: await trace(m, "heap_boards", Vector2i(3, 0))
func shot_tr_home(m) -> void: await trace(m, "nailed", Vector2i(1, 3))
func shot_tr_words(m) -> void: await trace(m, "arrow", Vector2i(1, 3))
func shot_tr_shrine(m) -> void: await trace(m, "shrine", Vector2i(1, 2))
func shot_tr_fight(m) -> void: await trace(m, "drag", Vector2i(1, 2))
func shot_tr_roof(m) -> void: await trace(m, "paint")
func fort(m, kind: String, deep: int, along: int, trust := 70.0) -> void:
	var key: Vector2i = m.world.plan.sites.find_key("fort_" + kind)
	m.forts.of(key)["trust"] = trust
	m.player.position = m.world.center_of(Traces.spot(m.forts.plan_of(key), deep, along))
	await create_timer(1.6).timeout
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing()
func post(m, deep: int, along: int, trust := 40.0, fell := false, zoom := 1.0) -> void:
	for key in m.world.plan.sites:
		if m.world.plan.sites[key] != "fort_post" or m.forts.alive(key) == fell: continue
		m.forts.of(key)["trust"] = trust
		m.player.equipped = "fists"; m.player.position = m.world.center_of(Traces.spot(m.forts.plan_of(key), deep, along)); break
	await create_timer(1.8).timeout
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom *= zoom; await create_timer(0.3).timeout
func shot_po_gate(m) -> void: await post(m, -5, 17)
func shot_po_yard(m) -> void: await post(m, 10, 16)
func shot_po_back(m) -> void: await post(m, 27, 16)
func shot_po_road(m) -> void: await post(m, -9, 10)
func shot_po_fell(m) -> void: await post(m, 3, 17, 40.0, true)
func shot_po_all(m) -> void: await post(m, 14, 16, 40.0, false, 0.42)
func shot_po_night(m) -> void: m.cycle.clock = 5000.0; await post(m, 8, 16, 90.0)
func shot_ft_apt(m) -> void: await fort(m, "apt", 5, 9)
func shot_ft_army(m) -> void: await fort(m, "army", -7, 9, 5.0)
func shot_ft_clinic(m) -> void: await fort(m, "clinic", -2, 10)
func shot_ft_farm(m) -> void: await fort(m, "farm", 9, 14)
func shot_ft_faith(m) -> void: await fort(m, "faith", 6, 14)
func shot_ft_village(m) -> void: await site(m, "village", "barrel", Vector2i(0, 2))
## 멀리서 본 요새: 낮의 연기, 무너진 날의 검은 연기, 밤의 불빛
func far_fort(m, night: bool, fell := false) -> void:
	var key: Vector2i = m.world.plan.sites.find_key("fort_apt"); var gate: Vector2 = m.forts.gate_at(key)
	for a in 60:
		var at := gate + Vector2.from_angle(a * 0.4 + 2.0) * 3000.0
		m.player.position = at; await create_timer(0.25).timeout
		if m.world.is_open(m.world.cell_of(at)): break
	if fell: m.forts.fall(key, m.cycle.day)
	m.cycle.clock = 5000.0 if night else 1200.0
	await create_timer(6.0).timeout
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing()
func shot_sg_smoke(m) -> void: await far_fort(m, false)
func shot_sg_black(m) -> void: await far_fort(m, false, true)
func shot_sg_glow(m) -> void: await far_fort(m, true)
func shot_sg_haven(m) -> void:
	var p := Traces.haven_plan(m.world.plan.sites.find_key("haven"))
	m.player.position = m.world.center_of(p["door"] + Vector2i(2, 1)); await create_timer(1.5).timeout
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing()
func shot_ft_lair(m) -> void: await site(m, "lair", "barrel", Vector2i(0, 9))
## 무전 엿듣기: 소굴 근처의 밤, 라디오 창
func shot_eaves(m) -> void:
	m.cycle.clock = 4300.0; m.cycle.day = 5
	var den := Vector2i(-1, -1); var pl = m.world.plan
	for k in pl.sites: if m.people.is_lair(k) and pl.kind_at(k + Vector2i(1, 0)) in [Region.RES, Region.COM] and (den.x < 0 or Traces._cheb(k, pl.start_key) < Traces._cheb(den, pl.start_key)): den = k
	m.player.position = m.world._free_spot(m.world.center_of((den + Vector2i(1, 0)) * 64 + Vector2i(32, 32))); await create_timer(1.0).timeout
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.player.stuff["radio"] = 1; var R = m.radio; var E = R.eaves; R.on = true; R.power = 3000.0; R.short = true; m.world.rain = 0.0
	for g in E.groups().slice(0, 4): E.notes["%d,%d" % [g["key"].x, g["key"].y]] = {"slot": g["slot"], "name": {"lair": "소굴", "pair": "모르는 목소리"}.get(g["kind"], "모르는 목소리")}
	for g in E.groups():
		if g["key"] == den: R.slot = g["slot"]; R.last = E.talk(g, 1)[3][0].strip_edges(); R._next = 99.0
	m.open_ask(Radio.RadioAsk.new(R)); await create_timer(0.4).timeout; m.cam.reset_smoothing()
## 바위산: 시작한 곳에서 가까운, 바위가 많은 들판
func crags(m, zoom: float) -> void:
	var pl = m.world.plan; var best := Vector2i(-1, -1)
	for y in range(3, 330): for x in range(3, 330):
		var k := Vector2i(x, y)
		if pl.kind_at(k) == Region.WILD and pl.rockiness(x * 64 + 32, y * 64 + 32) >= 30 and not pl.is_wet(k) and (best.x < 0 or Traces._cheb(k, pl.start_key) < Traces._cheb(best, pl.start_key)): best = k
	m.player.position = m.world.center_of(best * 64 + Vector2i(32, 32)); await create_timer(1.5).timeout
	m.player.position = m.world._free_spot(m.player.position); await create_timer(1.0).timeout
	for z in m.zombies.get_children(): z.queue_free()
	m.player.health = 100.0; m.world.rain = 0.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom *= zoom; await create_timer(0.4).timeout
func shot_crags(m) -> void: await crags(m, 1.0)
func shot_crags_far(m) -> void: await crags(m, 0.45)
func shot_crags_snow(m) -> void: await crags(m, 1.4); m.cycle.set_process(false); m.world.season = 3; await create_timer(1.2).timeout
## 불탄 마을 (ashes.gd). how = 1 반쯤, 2 싹
func ashes(m, how: int, zoom: float, off := Vector2i(1, 0), night := false) -> void:
	var a: Dictionary = m.world.plan.ashes.filter(func(e: Dictionary) -> bool: return e["how"] == how)[0]
	if night: m.cycle.clock = 5000.0
	var key := Vector2i(a["x"], a["y"]) + off
	m.player.position = m.world.center_of(key * 64 + Vector2i(30, 30)); await create_timer(1.5).timeout
	m.player.position = m.world._free_spot(m.player.position); await create_timer(1.5).timeout
	m.player.health = 100.0; m.world.rain = 0.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom *= zoom; await create_timer(2.5).timeout; m.player.health = 100.0
func shot_ash_full(m) -> void: await ashes(m, 2, 1.0)
func shot_ash_far(m) -> void: await ashes(m, 2, 0.5)
func shot_ash_half(m) -> void: await ashes(m, 1, 1.0)
func shot_ash_half2(m) -> void: await ashes(m, 1, 0.6, Vector2i(0, 0))
func shot_ash_night(m) -> void: await ashes(m, 2, 1.0, Vector2i(0, 1), true)
## 보육원 요새
func orphans(m, deep: int, zoom: float, night := false) -> void:
	var key: Vector2i = m.world.plan.sites.find_key("fort_orphan"); var f: Dictionary = m.forts.plan_of(key)
	m.forts.of(key)["trust"] = 90.0; m.player.level = 0; m.player.lift = 0.0; m.cycle.clock = 4900.0 if night else 900.0
	m.player.position = m.world.center_of(Traces.spot(f, deep, 9)); await create_timer(1.6).timeout
	for z in m.zombies.get_children(): z.queue_free()
	m.cam.zoom = Vector2.ONE * zoom; m.cam.position = m.player.position if false else m.cam.position; m.cam.reset_smoothing(); await create_timer(2.4).timeout
func shot_orphan(m) -> void: await orphans(m, 8, 1.5)
func shot_orphan_far(m) -> void: await orphans(m, 8, 0.8)
func shot_orphan_gate(m) -> void: await orphans(m, -5, 1.2)
func shot_orphan_night(m) -> void: await orphans(m, 6, 1.2, true)
func shot_siblings(m) -> void:
	m.cycle.clock = 900.0; for z in m.zombies.get_children(): z.queue_free()
	m.player.equipped = "fists"; var s = m.people.meet("kids", m.world._free_spot(m.player.position + Vector2(90, 30))); s.mind["near"] = true; s.mind["said"] = true
	m.cam.zoom = Vector2.ONE * 1.7; await create_timer(2.0).timeout; m.open_ask(People.RoamAsk.new(m.people, s)); await create_timer(0.4).timeout
## 어려운 선택들 (choices.gd)
func still(m) -> void:
	m.cycle.clock = 900.0; m.cycle.day = 6; m.choices.auto = false; m.people.auto = false; m.forts.auto = false; m.player.equipped = "fists"
	for z in m.zombies.get_children(): z.queue_free()
func shot_yield(m) -> void:
	still(m); var r := Raider.new(); r.world = m.world; r.player = m.player; r.position = m.world._free_spot(m.player.position + Vector2(80, 20)); m.raiders.add_child(r); m.choices.give_up(r)
	m.cam.zoom = Vector2.ONE * 1.7; await create_timer(1.6).timeout; m.choices.talk(m.choices.actor("surrender")); await create_timer(0.4).timeout
func shot_deal(m) -> void:
	still(m); var k: Vector2i = m.forts.all_keys()[0]; m.choices.state["deal"] = {"key": [k.x, k.y], "den": [0, 0], "day": 6, "at": 0.0}; m.choices.send_envoy(m.choices.state["deal"], m.world._free_spot(m.player.position + Vector2(90, 10)))
	m.cam.zoom = Vector2.ONE * 1.7; await create_timer(1.6).timeout; m.choices.talk(m.choices.actor("deal")); await create_timer(0.4).timeout
func shot_thief(m) -> void:
	still(m); var Q = m.choices; var at: Vector2 = Q._nook(m.player.position); m.player.position = at; await create_timer(1.2).timeout; at = Q._nook(at); m.player.position = m.world._free_spot(at + Vector2(80, 30)); m.player.level = 0; await create_timer(0.8).timeout
	var s = m.people._make(at, "roam", "", 1); s.mind = Q._mind("thief", ""); Q.cast["thief"] = s; Q.state["thief"] = {"day": 6, "step": "nest", "took": {"can": 2}, "n": 1, "at": [0, 0], "nest": [at.x, at.y], "seen": true}; Q._little_ones(s)
	for z in m.zombies.get_children(): z.queue_free()
	m.player.add_item("can", 4); m.cam.zoom = Vector2.ONE * 1.6; await create_timer(1.6).timeout; Q.talk(s); await create_timer(0.4).timeout
func shot_hardwinter(m) -> void:
	still(m); await orphans(m, 6, 1.4); m.choices.begin("winter"); m.player.add_item("antibiotic", 1); m.player.add_item("can", 6); m.player.vit.feel("guilt", 40.0, "x"); m.player.vit.feel("proud", 40.0, "x"); m.player.vit.feel("doubt", 40.0, "x")
	var key: Vector2i = m.world.plan.sites.find_key("fort_orphan"); m.forts.of(key)["graves"] = 2; m.choices.note(key, "x"); m.player.position = m.forts.here[key]["folk"][0].position + Vector2(40, 0); m.open_ask(Forts.FortAsk.new(m.forts, key, m.forts.here[key]["folk"][0])); await create_timer(0.6).timeout
func shot_seats(m) -> void:
	still(m); await orphans(m, 6, 1.2); var key: Vector2i = m.world.plan.sites.find_key("fort_orphan"); var c := {"key": [key.x, key.y], "day": 6, "step": "ask", "took": []}; m.choices.state["seats"] = c
	m.open_ask(Choices.SeatsAsk.new(m.choices, c)); m.ask.pressed(1, false); m.ask.pressed(3, false); await create_timer(0.5).timeout
func shot_hardpage(m) -> void:
	still(m); await create_timer(0.5).timeout; m.pause.open(); m.pause.press(KEY_9); m.pause.press(KEY_3); await create_timer(0.4).timeout
func shot_harddoor(m) -> void:
	var s := StartScreen.new(); m._show_start(s); await create_timer(1.0).timeout; s.open("hard"); s.line = 2; Difficulty.flip_choice("thief"); await create_timer(1.4).timeout
## 문을 두드리는 손님 (visits.gd)
func shot_visit(m) -> void:
	still(m); var w = m.world; var at: Vector2i = w.cell_of(m.player.position)
	for r in range(1, 60):
		for y in range(-r, r + 1): for x in range(-r, r + 1):
			var c := at + Vector2i(x, y)
			if maxi(absi(x), absi(y)) != r or w.tile_at(c) != "d" or not w.is_open(c + Vector2i(0, 1)) or not w.is_indoor(c - Vector2i(0, 1)) or w.zone_of(c - Vector2i(0, 1)) < 0 or w.is_settlement(c - Vector2i(0, 1)): continue
			m.player.position = w.center_of(c - Vector2i(0, 1)); await create_timer(1.0).timeout
			for z in m.zombies.get_children(): z.queue_free()
			var s = m.visits.call_on("stay"); if s == null: continue
			s.position = m.visits.now["out"]; m.cam.zoom = Vector2.ONE * 1.6; await create_timer(1.4).timeout; m.visits.talk(s); m.ask.pressed(1, false); m.ask.pressed(2, false); await create_timer(0.4).timeout; return
## 물려서 변한 아이들: 하나는 막 쓰러졌고, 하나는 서 있고, 하나는 다가와요
func shot_turned(m) -> void:
	still(m); await orphans(m, 8, 1.9); var key: Vector2i = m.world.plan.sites.find_key("fort_orphan"); var kids: Array = m.forts.here[key]["folk"].filter(func(s): return s.kid > 0); var at: Vector2 = m.player.position
	for i in 4:
		var to: Vector2 = m.world._free_spot(at + [Vector2(-70, 30), Vector2(40, 60), Vector2(90, -20), Vector2(-20, -80)][i]); kids[i].position = to; var z = m.people.lie_down(kids[i]); z.set_process(false); z.look = Vector2(at.x - to.x - at.y + to.y, at.x - to.x + at.y - to.y)
		if i > 0: z.rise = 0.0; z.state = [0, 0, 2, 2][i]
	await create_timer(0.8).timeout
## 엄마 좀비와, 쓰러진 자리에 남은 포대기
func shot_mother(m) -> void:
	still(m); var w = m.world; var p = m.player; await create_timer(0.5).timeout
	for z in m.zombies.get_children(): z.queue_free()
	for i in 2:
		var z = m.make_zombie_at(w._free_spot(p.position + [Vector2(70, 10), Vector2(-60, 60)][i]), "mother"); z.set_process(false); z.look = Vector2(0.3, 1) if i == 0 else Vector2(1, 0.4); z.state = 2
	for i in 3: m.infants.loose.append({"pos": w._free_spot(p.position + [Vector2(20, 70), Vector2(100, 70), Vector2(-20, -60)][i]), "floor": 0, "salt": 11 + i * 7})
	m.infants.hushed["l25"] = w.now + 9000.0; m.cam.zoom = Vector2.ONE * 2.4; await create_timer(1.2).timeout
## 대학병원
func campus(m, part: String, at: Vector2i, zoom: float) -> void:
	still(m); m.cycle.clock = 800.0; m.world.rain = 0.0; var key: Vector2i = m.world.plan.places.find_key(part); m.player.level = 0; m.player.lift = 0.0
	m.player.position = m.world.center_of(key * 64 + at); await create_timer(2.6).timeout
	m.player.position = m.world._free_spot(m.world.center_of(key * 64 + at)); m.player.health = 100.0
	m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(2.6).timeout; m.player.health = 100.0
func shot_univ_far(m) -> void: await campus(m, "univ_d", Vector2i(6, 4), 0.3)
func shot_univ_er(m) -> void: await campus(m, "univ_a", Vector2i(40, 61), 0.6)
func shot_univ_yard(m) -> void: await campus(m, "univ_b", Vector2i(16, 34), 0.5)
func shot_univ_birth(m) -> void: await campus(m, "univ_d", Vector2i(16, 58), 0.45)
func campus_floor(m, part: String, type: String, k: int, kind: String, zoom: float) -> void:
	await campus(m, part, Vector2i(6, 58) if part == "univ_a" else Vector2i(14, 32), 1.0); var w = m.world; var i := -1
	for n in w.buildings: if w.buildings[n]["type"] == type: i = n
	var b: Dictionary = w.buildings[i]; var stair: Vector2i = Buildings.stairs_of(Buildings.rect_of(b), type)[0]
	m.player.position = w.center_of(w.floors.landing(stair, 0)); if k > 0: w.floors.go(i, k)
	var best := Vector2i(-1, -1)
	for r in b["rooms"][str(k)]: if r[4] == kind: best = Vector2i(r[0] + r[2] / 2, r[1] + r[3] / 2)
	m.player.position = w._free_spot(w.center_of(best)); m.player.floor_changed.emit(); await create_timer(0.5).timeout
	for z in m.zombies.get_children(): if z.position.distance_to(m.player.position) < 260.0: z.queue_free()
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(2.2).timeout; m.player.health = 100.0
func shot_univ_nicu(m) -> void: await campus_floor(m, "univ_d", "unibirth", 2, "nicu", 1.5)
func shot_univ_nicu_far(m) -> void: await campus_floor(m, "univ_d", "unibirth", 2, "nursery", 0.75)
func shot_univ_erbay(m) -> void: await campus_floor(m, "univ_a", "unier", 0, "erbay", 1.0)
func shot_univ_pass(m) -> void: await campus_floor(m, "univ_b", "passage", 0, "corridor", 1.0)
func shot_univ_baby(m) -> void:
	await campus_floor(m, "univ_d", "unibirth", 2, "nicu", 3.0); var w = m.world
	for c in w.furniture: if Infants.BEDS.has(w.furniture[c]["type"]) and m.infants.in_bed(c, 2):
		m.player.position = w._free_spot(w.center_of(c + Vector2i(1, 1))); w.make_noise(m.player.position, 700.0); break
	await create_timer(1.4).timeout; print(m.infants._spots.size(), " babies near, awake ", m.infants.awake.size()); m._follow(); m.cam.reset_smoothing(); await create_timer(0.3).timeout
## 지하철
func metro(m, rank: int, at: Vector2i, zoom: float, down := true, light := true) -> void:
	still(m); m.cycle.clock = 700.0; var w = m.world; var key := Vector2i(-1, -1); m.people.auto = false
	for k in w.plan.stops: if key.x < 0 and w.plan.stops[k]["rank"] == rank and k != w.plan.start_key: key = k
	var c: Vector2i = Subway.down(key) * 64 + at
	if not down:
		m.player.position = w.center_of(key * 64 + Vector2i(32, 32)); await create_timer(1.0).timeout; var side: Array = m.underground._side(key, at.x); c = side[0] + Vector2i(1, 4 if at.x == 1 else -3)
	m.player.level = 0; m.player.lift = 0.0; m.player.light_on = light; m.player.position = w.center_of(c); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.6).timeout
	m.player.position = w._free_spot(w.center_of(c)); m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); await create_timer(1.8).timeout; m.player.health = 100.0
func shot_metro_hall(m) -> void: await metro(m, 2, Vector2i(31, 16), 0.75)
func shot_metro_far(m) -> void: await metro(m, 2, Vector2i(31, 27), 0.36)
func shot_metro_plat(m) -> void: await metro(m, 1, Vector2i(24, 25), 1.2)
func shot_metro_small(m) -> void: await metro(m, 0, Vector2i(30, 26), 0.8)
func shot_metro_in(m) -> void: await metro(m, 2, Vector2i(1, 0), 1.2, false)
func shot_metro_in0(m) -> void: await metro(m, 1, Vector2i(0, 0), 1.0, false)
func tube(m, want: Callable, at: Vector2i, zoom: float) -> void:
	for k in m.world.plan.rails:
		if m.world.plan.stops.has(k) or not want.call(k): continue
		still(m); m.people.auto = false; m.player.level = 0; m.player.lift = 0.0; m.player.light_on = true; var c: Vector2i = Subway.down(k) * 64 + at; m.player.position = m.world.center_of(c); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.6).timeout
		m.player.position = m.world._free_spot(m.world.center_of(c)); m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); await create_timer(1.6).timeout; m.player.health = 100.0; return
func bright(m) -> void: m.cycle.set_process(false); m.world.darkness = 0.0; await create_timer(0.4).timeout
func shot_lit_bend(m) -> void: await tube(m, func(k): return m.world.plan.rails[k] == (Subway.E | Subway.SO), Vector2i(36, 36), 1.0); await bright(m)
func shot_lit_fork(m) -> void: await tube(m, func(k): return m.world.plan.rails[k] == (Subway.E | Subway.W | Subway.SO), Vector2i(32, 33), 0.8); await bright(m)
func shot_lit_plat(m) -> void: await metro(m, 2, Vector2i(24, 25), 0.6); await bright(m)
func shot_lit_rest(m) -> void:
	await tube(m, func(k): var s := Sector.generate(m.world.plan, Subway.down(k)); return s.things.values().any(func(t): return t["id"] == "cot"), Vector2i(31, 31), 0.45); await bright(m)
func shot_tube_bend(m) -> void: await tube(m, func(k): return m.world.plan.rails[k] == (Subway.E | Subway.SO), Vector2i(36, 36), 1.1)
func shot_tube_fork(m) -> void: await tube(m, func(k): return m.world.plan.rails[k] == (Subway.E | Subway.W | Subway.SO), Vector2i(32, 33), 0.7)
func shot_tube_exit(m) -> void: await tube(m, func(k): return m.world.plan.shafts.has(k) and m.world.plan.rails[k] == (Subway.E | Subway.W), Vector2i(Subway.shaft_at(m.world.plan, m.world.plan.shafts.keys().filter(func(k): return m.world.plan.rails[k] == (Subway.E | Subway.W))[0]) + 1, 29), 1.0)
func shot_metro_map(m) -> void: still(m); m.underground.known = true; m.hud.toggle_world_map(); await create_timer(0.4).timeout
func train(m, want: Callable, at: Callable, zoom: float) -> void:
	for k in m.world.plan.trains:
		var row: int = m.world.plan.trains[k]
		if not want.call(k, row): continue
		still(m); m.people.auto = false; m.player.level = 0; m.player.lift = 0.0; m.player.light_on = true; var c: Vector2i = Subway.down(k) * 64 + at.call(row); m.player.position = m.world.center_of(c); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.6).timeout
		m.player.position = m.world.center_of(c); m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); await create_timer(1.6).timeout; m.player.health = 100.0; return
func shot_train_out(m) -> void: await train(m, func(k, r): return m.world.plan.stops.has(k) and r == 32 and m.world.plan.stops[k]["rank"] >= 1, func(_r): return Vector2i(40, 38), 0.6); await bright(m)
func shot_train_dark(m) -> void: await train(m, func(k, r): return m.world.plan.stops.has(k) and r == 32 and m.world.plan.stops[k]["rank"] >= 1, func(_r): return Vector2i(40, 38), 1.0)
func shot_train_in(m) -> void: await train(m, func(k, r): return Subway.folk(m.world.plan, Subway.down(k)) != "", func(r): return Vector2i(29, r + 1), 1.0); await bright(m)
func shot_train_tube(m) -> void: await train(m, func(k, r): return not m.world.plan.stops.has(k) and r == 28, func(r): return Vector2i(56, r + 6), 0.6); await bright(m)
func folk(m, kind: String, at: Vector2i, zoom: float, lit := true) -> void:
	for k in m.world.plan.sites:
		if m.world.plan.sites[k] != "fort_" + kind: continue
		still(m); m.people.auto = false; m.forts.like(k, 60.0); m.player.light_on = kind != "dark"; m.player.position = m.world.center_of(k * 64 + at); m.cam.zoom = Vector2.ONE * zoom; await create_timer(2.0).timeout
		m.player.position = m.world.center_of(k * 64 + at); m._follow(); m.cam.reset_smoothing(); await create_timer(1.6).timeout
		if lit: await bright(m)
		return
func shot_folk_market(m) -> void: await folk(m, "market", Vector2i(26, 17), 0.75)
func shot_folk_crew(m) -> void: await folk(m, "crew", Vector2i(20, 25), 0.8)
func shot_folk_dark(m) -> void: await folk(m, "dark", Vector2i(26, 17), 0.75)
func shot_folk_gate(m) -> void: await folk(m, "market", Vector2i(-3, 33), 0.8)
func shot_folk_night(m) -> void: await folk(m, "market", Vector2i(24, 38), 1.0, false)
## 궤도차를 타고 있는 모습. mate = 일행과 함께
func cart(m, want: Callable, at: Vector2i, zoom: float, mate: bool, lit := true, way := Vector2.RIGHT) -> void:
	for k in m.world.plan.rails:
		if not want.call(k): continue
		still(m); m.people.auto = false; m.forts.auto = false; m.player.level = 0; m.player.lift = 0.0; m.player.light_on = true; var c: Vector2 = m.world.center_of(Subway.down(k) * 64 + at); m.player.position = c; m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.6).timeout
		m.player.position = c; if mate: m.company.meet(c + Vector2(40, 0), false)
		var v: Vehicle = m.place_handcar(Railcar.find(m.world, c, way, 4.0)); m.player.near_vehicle = v; m.player.use_vehicle(); v.spin = 0.9; v.cargo = {"plank": 6}; m._follow(); m.cam.reset_smoothing(); await create_timer(1.6).timeout; m.player.health = 100.0
		if lit: await bright(m)
		return
func plain(m, k: Vector2i, bits: int) -> bool: return m.world.plan.rails[k] == bits and not m.world.plan.stops.has(k) and not m.world.plan.trains.has(k)
func shot_cart(m) -> void: await cart(m, func(k): return plain(m, k, Subway.E | Subway.W), Vector2i(20, 30), 1.7, false)
func shot_cart_two(m) -> void: await cart(m, func(k): return plain(m, k, Subway.E | Subway.W), Vector2i(20, 33), 1.7, true)
func shot_cart_down(m) -> void: await cart(m, func(k): return plain(m, k, Subway.N | Subway.SO), Vector2i(33, 20), 1.4, true, true, Vector2.DOWN)
func shot_cart_dark(m) -> void: await cart(m, func(k): return plain(m, k, Subway.E | Subway.SO), Vector2i(36, 36), 1.0, true, false, Vector2(1, -1).normalized())
## 교도소
func jail(m, at: Vector2i, zoom: float, shut := false) -> void:
	await campus(m, "prison", at, zoom); var key: Vector2i = m.world.plan.places.find_key("prison"); m.set_process(false)
	for z in m.zombies.get_children(): if not z.has_meta("cell") and shut: z.queue_free()
	if shut: await create_timer(0.3).timeout; m.prison.push_gate(key); await create_timer(1.0).timeout
	m._follow(); m.cam.reset_smoothing(); await create_timer(0.5).timeout; m.player.health = 100.0
func shot_jail_far(m) -> void: await jail(m, Vector2i(30, 32), 0.32)
func shot_jail_gate(m) -> void: await jail(m, Vector2i(2, 32), 0.8, true)
func shot_jail_yard(m) -> void: await jail(m, Vector2i(26, 32), 0.6, true)
func shot_jail_hall(m) -> void: await jail(m, Vector2i(24, 16), 1.0, true)
func shot_jail_near(m) -> void: await jail(m, Vector2i(22, 16), 1.9, true)
func shot_jail_room(m) -> void:
	await jail(m, Vector2i(13, 17), 1.4, true); await create_timer(0.3).timeout
	for c in m.world.furniture: if m.world.furniture[c]["type"] == "cellpanel" and absi(c.y - m.world.cell_of(m.player.position).y) < 12: for d in WorldMap.DIRS: if m.world.walkable(c + d, 0): m.player.position = m.world.center_of(c + d)
	m.set_process(true); await create_timer(0.9).timeout; m.prison.touch(); await create_timer(0.4).timeout
func shot_jail_wall(m) -> void: await jail(m, Vector2i(30, 56), 1.0, true)
## 종합운동장
func arena(m, part: String, at: Vector2i, zoom: float) -> void:
	await campus(m, part, at, zoom); m.set_process(false); m.player.health = 100.0
	for z in m.zombies.get_children(): if not z.dozing: z.queue_free()
	print(m.zombies.get_child_count(), " here"); m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(0.6).timeout; m.player.health = 100.0
func shot_arena_far(m) -> void: await arena(m, "stad_d", Vector2i(0, 40), 0.3)
func shot_arena_field(m) -> void: await arena(m, "stad_d", Vector2i(0, 24), 0.55)
func shot_arena_near(m) -> void: await arena(m, "stad_a", Vector2i(60, 58), 1.2)
func shot_arena_close(m) -> void: await arena(m, "stad_b", Vector2i(12, 54), 2.0)
func shot_arena_stand(m) -> void: await arena(m, "stad_a", Vector2i(63, 46), 0.9)
func shot_arena_gate(m) -> void: await arena(m, "stad_c", Vector2i(63, 50), 0.8)
func shot_arena_top(m) -> void: await arena(m, "stad_a", Vector2i(62, 25), 0.6)
## 놀이공원. on = 전기를 넣은 채로
func fair(m, at: Vector2i, zoom: float, on := false, dark := 0.0) -> void:
	await campus(m, "funfair", at, zoom); m.set_process(false); m.player.health = 100.0; m.cycle.set_process(false); m.world.darkness = dark
	var F = m.funfair; var key: Vector2i = m.world.plan.places.find_key("funfair"); F._scan(); var p: Dictionary = F.park(key)
	if on: p["on"] = true; p["left"] = 999.0; p["spin"] = 1.0
	m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.4).timeout; m._update_street_lamps(); m.player.health = 100.0; await create_timer(0.15).timeout; m._update_street_lamps()
func shot_fair_far(m) -> void: await fair(m, Vector2i(31, 38), 0.32)
func shot_fair_ring(m) -> void: await fair(m, Vector2i(33, 36), 1.1)
func shot_fair_wheel(m) -> void: await fair(m, Vector2i(45, 18), 0.75)
func shot_fair_coaster(m) -> void: await fair(m, Vector2i(40, 47), 0.7)
func shot_fair_gate(m) -> void: await fair(m, Vector2i(9, 32), 0.9)
func shot_fair_stall(m) -> void: await fair(m, Vector2i(30, 14), 1.3)
func shot_fair_night(m) -> void: await fair(m, Vector2i(33, 36), 0.6, true, 0.9)
func shot_fair_nightw(m) -> void: await fair(m, Vector2i(45, 19), 0.75, true, 0.9)
func shot_fair_nightc(m) -> void: await fair(m, Vector2i(33, 38), 1.5, true, 0.9)
func shot_fair_nightg(m) -> void: await fair(m, Vector2i(11, 32), 1.2, true, 0.9)
func shot_fair_box(m) -> void: await fair(m, Vector2i(49, 34), 1.4, true, 0.5)
func shot_fair_mask(m) -> void:
	await fair(m, Vector2i(31, 38), 2.2)
	var o: Vector2 = m.player.position; for z in m.zombies.get_children(): z.queue_free()
	for i in 4:
		var z = m.make_zombie_at(o + Vector2(-60 + i * 40, -70 - i * 14)); var fur: Color = [Color("c88a4a"), Color("e8e2d4"), Color("d888a0"), Color("7f9fc8")][i]; z.set_process(false); z.set_physics_process(false); z.look = Vector2.from_angle(i * 1.2 + 0.4); z.set_meta("mask", fur); z.set_meta("look", ["zombie", Art.tints(fur, fur.darkened(0.12), fur.darkened(0.05), fur.darkened(0.3), fur)])
	await create_timer(0.5).timeout

## 동물원과 거기서 나온 것들
func zoo(m, at: Vector2i, zoom: float, who := []) -> void:
	m.zoo.set_process(false); await campus(m, "zoo", at, zoom); m.set_process(false); m.cycle.set_process(false)
	for a in m.wildlife.get_children(): a.queue_free()
	for z in m.zombies.get_children(): if z.position.distance_to(m.player.position) < 3000.0: z.queue_free()
	m.player.set_process(false); m.player.set_physics_process(false); m.player.look = Vector2(0, -1); m.player.hurt_flash = 0.0
	for e in who:
		var a: Animal = m.wildlife.make(e[0], m.player.position + e[1], 77, {}); a.set_process(false); a.look = Vector2.from_angle(e[2]); a.anim = e[3]; a.anim_phase = 1.0; a.moving = e[3] in ["walk", "stalk"]; a.fast = false
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.0).timeout; m.player.health = 100.0
func shot_zoo_far(m) -> void: await zoo(m, Vector2i(31, 33), 0.34)
func shot_zoo_mid(m) -> void: await zoo(m, Vector2i(31, 33), 0.75)
func shot_zoo_gate(m) -> void: await zoo(m, Vector2i(9, 33), 1.0)
func shot_zoo_pen(m) -> void: await zoo(m, Vector2i(17, 26), 1.6, [["tiger", Vector2(15, -315), 2.6, "walk"], ["tiger", Vector2(-190, -290), 0.9, "lie"]])
func shot_zoo_lions(m) -> void: await zoo(m, Vector2i(44, 28), 1.5, [["lion", Vector2(-165, -345), 0.9, "lie"], ["lioness", Vector2(-45, -345), 2.4, "walk"], ["lioness", Vector2(-75, -465), 1.4, "sit"], ["lioness", Vector2(-270, -360), 0.2, ""]])
func shot_zoo_giants(m) -> void: await zoo(m, Vector2i(30, 33), 1.0, [["elephant", Vector2(-190, -30), 0.7, "walk"], ["elephant", Vector2(-330, 60), 0.4, ""], ["giraffe", Vector2(190, -60), 2.3, ""], ["giraffe", Vector2(290, 30), 0.5, "walk"], ["zebra", Vector2(20, 120), 0.3, ""], ["zebra", Vector2(130, 150), 2.8, "walk"], ["bear", Vector2(-60, -130), 1.2, "sit"]])
## 도심 한복판의 호랑이
func shot_zoo_city(m) -> void:
	m.zoo.set_process(false); still(m); var pl = m.world.plan; var key := Vector2i.ZERO; var best := 0
	for i in range(pl.kind.size()):
		var k := Vector2i(i % Region.SW, i / Region.SW)
		if pl.kind[i] == Region.DOWN and pl.dense[i] > best and not pl.is_wet(k) and not pl.places.has(k): best = pl.dense[i]; key = k
	m.player.position = m.world.center_of(key * 64 + Vector2i(1, 30)); await create_timer(3.0).timeout; m.player.position = m.world._free_spot(m.world.center_of(key * 64 + Vector2i(1, 30))); m.set_process(false)
	for z in m.zombies.get_children(): if z.position.distance_to(m.player.position) < 600.0: z.queue_free()
	m.player.set_process(false); m.player.set_physics_process(false); m.player.look = Vector2(0, -1)
	for e in [["tiger", Vector2(60, -150), 1.9, "stalk"]]:
		var a: Animal = m.wildlife.make(e[0], m.player.position + e[1], 77, {}); a.set_process(false); a.look = Vector2.from_angle(e[2]); a.anim = e[3]; a.moving = e[3] == "stalk"; a.anim_phase = 1.0
	m.player.health = 100.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * 1.9; await create_timer(1.5).timeout; m.player.health = 100.0

## 거점 사람들의 저녁
func bonds(m, zoom: float, dark := 0.75, how := "") -> void:
	still(m); m.people.auto = false; m.bonds.auto = false; m.wildlife.auto = false; m.world.rain = 0.0; m.cycle.set_process(false); m.cycle.clock = DayCycle.DAY_LEN + 100.0; m.world.darkness = dark; m.cycle.darkness = dark
	var w = m.world; var o := Vector2i(-1, -1); var c0: Vector2i = w.start_cell
	for r in range(4, 60):
		for dy in range(-r, r + 1): for dx in range(-r, r + 1):
			if o.x >= 0 or maxi(absi(dx), absi(dy)) != r: continue
			var c := c0 + Vector2i(dx, dy); var good: bool = w.sector_key(c) == w.sector_key(c + Vector2i(10, 8))
			for y in 9: for x in 11: good = good and w.is_open(c + Vector2i(x, y)) and not w.parked.has(c + Vector2i(x, y))
			if good: o = c
	for y in 9: for x in 11:
		if x in [0, 10] or y in [0, 8]: w.set_tile(o + Vector2i(x, y), "F")
	m.player.position = w.center_of(o + Vector2i(8, 6)); w.focus(m.player.position); await create_timer(1.5).timeout
	for car in m.vehicles.get_children(): if car.position.distance_to(w.center_of(o + Vector2i(5, 4))) < 300.0: car.position += Vector2(900, 0); car.visible = false
	m.player.light_on = false; w.place_facility(o + Vector2i(5, 4), "C"); w.facilities[o + Vector2i(5, 4)]["heat"] = 8; w.place_facility(o + Vector2i(9, 2), "N")
	var names := ["민준", "서연", "도윤", "하은", "지호", "수아"]
	for i in 6: w.place_facility(o + Vector2i(2 + i % 3 * 2, 1 if i < 3 else 7), "D"); w.set_resident(o + Vector2i(2 + i % 3 * 2, 1 if i < 3 else 7), names[i])
	for z in m.zombies.get_children(): z.queue_free()
	await create_timer(1.3).timeout; var B = m.bonds; for k in B.ties: B.ties[k] = 5.0
	B.nudge("민준", "서연", 80.0); B.loves = [["민준", "서연"]]; B.nudge("하은", "지호", -80.0); B.begin_quarrel("하은", "지호"); B.state["quarrel"]["loud"] = m.cycle.day if how != "shout" else -1; w.facilities[B.bed_of("수아")]["role"] = 1
	B._seat_at = 0.0; m.player.set_process(false); m.player.look = Vector2(-1, -0.6); await create_timer(5.0).timeout
	for z in m.zombies.get_children(): z.queue_free()
	if how == "talk": m.player.position = B.body("도윤").position + Vector2(40, 30); B.infect("도윤"); B.of["도윤"]["me"] = 50.0; m.open_ask(Bonds.TalkAsk.new(B, B.body("도윤"))); m.ask.line = B.chat("도윤")
	m.player.health = 100.0; m.player.hurt_flash = 0.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(0.6).timeout
func shot_bonds_fire(m) -> void: await bonds(m, 2.6)
func shot_bonds_dusk(m) -> void: await bonds(m, 2.0, 0.3)
func shot_bonds_shout(m) -> void: await bonds(m, 1.7, 0.3, "shout")
func shot_bonds_talk(m) -> void: await bonds(m, 1.7, 0.2, "talk")
## 태풍, 홍수, 눈보라 (storms.gd). near = 그 칸 둘레에서 물이 깊은 길
func stormy(m, zoom: float, air: Dictionary, dark := 0.25, car := "") -> void:
	still(m); m.bonds.auto = false; m.storms.auto = false; var w = m.world; m.cycle.set_process(false); w.season = 3 if air.has("drift") or air.has("blizzard") else 1
	for k in air: w.set(k, air[k])
	w.darkness = dark; m.cycle.darkness = dark; w.fog = air.get("fog", 0.0)
	var c0: Vector2i = w.start_cell; var best := Vector2i(-1, -1); var most := -1.0
	for y in range(-60, 61, 2): for x in range(-60, 61, 2):
		var c := c0 + Vector2i(x, y); if w.tile_at(c) != "." or not w.is_loaded(w.sector_key(c)): continue
		var d: float = w.depth_at(w.center_of(c)); var walls := 0
		for i in 8:
			if w.roof_of(c + Vector2i(Vector2.from_angle(i * PI / 4) * 9.0)) > 0: walls += 1
			if w.roof_of(c + Vector2i(Vector2.from_angle(i * PI / 4) * 4.0)) > 0 or w.roof_of(c + Vector2i(2, 2) + Vector2i(i, i)) > 0: walls -= 3
		var v: float = -absf(d - 0.55) * 8.0 + walls + randf() * 0.1; if w.flood <= 0.0: v = walls
		if best.x < 0 or v > most: best = c; most = v
	m.player.position = w._free_spot(w.center_of(best)); w.focus(m.player.position); m.player.look = Vector2(1, 0.4); await create_timer(2.2).timeout
	for z in m.zombies.get_children(): z.queue_free()
	for i in 6:
		var z = m.make_zombie_at(w._free_spot(m.player.position + Vector2.from_angle(i * 1.05) * (110.0 + 30.0 * i))); z.set_process(false)
		if i % 2 == 1: z.dozing = true; z.under = "water" if w.flood > 0.0 else "snow"
	if car != "":
		var v := Vehicle.new(); v.world = w; v.kind = car; v.position = w._free_spot(m.player.position + Vector2(70, -50)); v.heading = Vector2(1, 0); m.vehicles.add_child(v)
	m.player.health = 100.0; m.player.hurt_flash = 0.0; m._follow(); m.cam.reset_smoothing(); m.cam.zoom = Vector2.ONE * zoom; await create_timer(1.6).timeout
	print("depth ", w.depth_at(m.player.position), " prints ", m.storms.prints.size()); m.player.hurt_flash = 0.0
func shot_flood_near(m) -> void: await stormy(m, 3.0, {"flood": 0.9})
func shot_flood_far(m) -> void: await stormy(m, 0.6, {"flood": 0.9})
func shot_flood_boat(m) -> void: await stormy(m, 1.5, {"flood": 1.0}, 0.15, "boat")
func shot_flood_storm(m) -> void: await stormy(m, 1.1, {"flood": 0.6, "gale": 1.0, "rain": 1.0, "wind": 1.0}, 0.45)
func shot_blizzard(m) -> void: await stormy(m, 1.3, {"drift": 0.7, "blizzard": 1.0, "rain": 1.0, "wind": 1.0, "fog": 0.95}, 0.3)
func shot_snow_far(m) -> void: await stormy(m, 0.6, {"drift": 1.0}, 0.1)
func shot_snow_near(m) -> void:
	await stormy(m, 1.8, {"drift": 0.9}, 0.1); var p: Vector2 = m.player.position
	for i in 26: m.storms._print(p + Vector2(-17.0 * i, 46.0 * sin(i * 0.25)), Vector2(-1, 0), 1.0)
	await create_timer(0.4).timeout
