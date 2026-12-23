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
		await call("shot_" + args[i], m)
		await create_timer(0.7).timeout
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
func shot_start(m) -> void:
	m.player.position = m.world.center_of(m.world.start_cell); m.cam.reset_smoothing()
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
	m._wheel = 1.6; m.cam.zoom = Vector2.ONE * 1.6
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
func shot_art_room(m) -> void: await shot_art_in(m); m._wheel = 1.6; m.cam.zoom = Vector2.ONE * 1.6
func shot_old_room(m) -> void: m.view.swap_art(); await shot_art_room(m)
