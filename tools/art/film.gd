extends "res://tests/builder.gd"
## 요령 창(guide.gd)에 나오는 짧은 영상 찍기. 진짜 게임을 켜서 글쇠를 눌러 가며 장면마다 찍어요.
##   bash tools/art/film.sh [이름 ...]     → assets/film/이름.ogv
## 그림은 FILM 폴더에 한 장씩 쌓이고, tools/art/reel.gd가 영상 한 편으로 묶어요.

const FPS := 24
const SIZE := Vector2i(960, 540)
var _dir := OS.get_environment("FILM")
var _n := 0
var _each := Callable()           # 장면이 흐르는 동안 틀마다 할 일 (지난 시간을 받아요)
var _t := 0.0
var _cam: Camera2D                # 찍는 카메라. 사람을 천천히 따라가요
var _lead := Vector2.ZERO         # 사람을 화면 한가운데에서 얼마나 비켜 둘지
var _m: Node
var _still := Vector2.INF          # 따라가지 않고 가만히 볼 자리 (지도 좌표)

func roll(secs: float, each := Callable()) -> void:
	var t := 0.0
	while t < secs:
		if each.is_valid(): each.call(t)
		if _each.is_valid(): _each.call(_t)
		if _cam != null: _cam.position = _cam.position.lerp(_goal(), 0.16)
		await process_frame; await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image(); img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS); img.save_jpg("%s/%04d.jpg" % [_dir, _n], 0.95); _n += 1; t += 1.0 / FPS; _t += 1.0 / FPS
func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	await process_frame; var m := boot(); await wait(0.6); await call("f_" + OS.get_cmdline_user_args()[0], m); quit()
func _goal() -> Vector2:
	if _still.is_finite(): return _m.world.iso(_still) - Vector2(0, 24)
	return _m.world.iso(_m.player.position) - Vector2(0, _m.player.lift * WorldMap.LOW_H + 24) + _lead
func clear(m) -> void:
	for z in m.zombies.get_children(): m.zombies.remove_child(z); z.queue_free()
	for v in m.vehicles.get_children(): if v.kind in ["bicycle", "motorcycle", "scooter"] and m.player.vehicle != v: v.queue_free()      # 지나가던 자전거가 끼어들지 않게
## 찍을 채비: 화면 글을 치우고, 맑은 낮, 옷을 입혀요
func ready_set(m, zoom := 2.3) -> Node:
	Lang.use("en" if OS.get_environment("SPEAK") == "en" else "ko"); Difficulty.ui_pct = 160; m.events.auto = false; m.wildlife.auto = false; m.weather.set_process(false); m.world.rain = 0.0; m.cycle.set_process(false); m.cycle.clock = 1600.0; m.cycle.is_night = false; m.world.darkness = 0.0
	var h = m.hud
	for c in [h.watch, h.moodles, h.dash, h._hint, h._msg, h.thought, h._map_root, h._hurt]:
		if c != null: c.modulate.a = 0.0
	var p = m.player; p.position = m.world.center_of(yard(m, 9, 7) + Vector2i(4, 3)); await wait(0.4); clear(m)
	for v in m.vehicles.get_children(): v.queue_free()
	p.light_on = false; p.god = true
	p.weapons = {}; p.stuff = {}; p.armors = {}; p.worn = {}; p.equipped = "fists"; p.off_hand = ""; p.ammo = {}; p.scrap = 0; p.parts = 0; p.planks = 0; p.bandages = 0; p.wounds = {}
	for id in ["jacket", "hikebag"]: p.give_armor(id)
	_m = m
	if _cam == null: _cam = Camera2D.new(); m.add_child(_cam); _cam.make_current()
	near(m, zoom); snapcam(m); return p
func near(_who, zoom: float) -> void: _cam.zoom = Vector2.ONE * zoom * 1.6
func snapcam(_who) -> void: _cam.position = _goal()
func tap(k: int, shift := false) -> void:
	hold(k, true); await process_frame; hold(k, false)
func button(b: int, on: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = on; Input.parse_input_event(e)
func aim(m, at: Vector2) -> void: m.player.lens = m.world.iso(at) - Vector2(0, 26)
func dead_at(m, at: Vector2, chase := false, kind := "walker") -> Zombie:
	var z: Zombie = m.make_zombie_at(at, kind); z.state = Zombie.State.CHASE if chase else Zombie.State.WANDER; z.target = m.player.position if chase else at; z._wait = 99.0; return z
## 화면에서 본 쪽(가로, 세로)을 지도의 쪽으로
func way(x: float, y: float) -> Vector2: return Vector2(x + y * 2.0, y * 2.0 - x).normalized()
func give(p, id: String, n := 90) -> void: p.weapons[id] = n; p.equipped = id

# ------------------------------------------------- 움직이기
func f_walk(m) -> void:
	await ready_set(m); hold(KEY_D, true); await roll(1.5); hold(KEY_D, false); hold(KEY_A, true); await roll(0.9); hold(KEY_SHIFT, true); await roll(1.7); hold(KEY_A, false); hold(KEY_D, true); await roll(1.2); hold(KEY_D, false); hold(KEY_SHIFT, false); await roll(0.4)
func f_vault(m) -> void:
	var p = await ready_set(m); var w = m.world; var c: Vector2i = w.cell_of(p.position)
	for i in range(-3, 4): w.set_tile(c + Vector2i(i, 0), "F")
	p.position = w.center_of(c + Vector2i(-1, 3)); p.facing = Vector2i.UP; await wait(0.3); clear(m); var z := dead_at(m, w.center_of(c + Vector2i(-1, 6)), true); snapcam(m)
	hold(KEY_W, true); hold(KEY_D, true); await roll(0.75); p.facing = Vector2i.UP; await tap(KEY_SPACE); await roll(1.4); hold(KEY_W, false); hold(KEY_D, false); await roll(1.8)
func f_stairs(m) -> void:
	var p = await ready_set(m, 1.9); var w = m.world; var fl = w.floors; var id := tower(m, 2); var b = w.buildings[id]; var stair := Buildings.stair_up(b, 0); var at: Vector2i = fl.landing(stair, 0)
	p.position = w.center_of(at); p.level = 0; await wait(0.8); clear(m); snapcam(m)
	for k in keys_to(stair - at): hold(k, true)
	await roll(2.2)
	for k in keys_to(stair - at): hold(k, false)
	await roll(0.5)
	# 옥상
	fl.go(id, 0); near(m, 1.5); p.level = b["roof"]; p.lift = w.lift_of(p.level); p.position = w.center_of(Vector2i(b["x"] + 2, b["y"] + b["h"] - 3)); p.look = Vector2(1, 0); await wait(0.3); snapcam(m); hold(KEY_D, true); await roll(1.6); hold(KEY_D, false); await roll(0.6)

# ------------------------------------------------- 싸우기
func f_melee(m) -> void:
	var p = await ready_set(m); give(p, "bat"); var o: Vector2 = p.position; var zs := []
	for i in 3: zs.append(dead_at(m, o + way(1.0, -0.25 + i * 0.25) * (150.0 + i * 22), true))
	_lead = Vector2(60, 0); snapcam(m); aim(m, o + way(1, 0) * 90); await roll(0.9)
	for i in 6: button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(0.55)
	await roll(0.5)
func f_shove(m) -> void:
	var p = await ready_set(m); give(p, "bat"); var o: Vector2 = p.position
	for i in 2: dead_at(m, o + way(1.0, 0.04 - i * 0.08) * (110.0 + i * 130), true)
	_lead = Vector2(60, 0); snapcam(m); aim(m, o + way(1, 0) * 90); button(MOUSE_BUTTON_RIGHT, true); await roll(0.9)
	for i in 3:
		var t := 0.0
		while t < 2.0 and not m.zombies.get_children().any(func(z): return z.position.distance_to(p.position) < 38.0): await roll(0.05); t += 0.05
		p.stamina = 100.0; p._act_cooldown = 0.0; await tap(KEY_SPACE); await roll(0.75)
	button(MOUSE_BUTTON_RIGHT, false); await roll(0.3)
## 붙잡혔다가 뿌리치고, 비틀거리는 놈을 넘어뜨려 밟아요
func f_loose(m) -> void:
	var p = await ready_set(m, 2.6); var o: Vector2 = p.position; p.god = false; p.health = 100.0; Grip.odds = 0.0; seed(5)
	var z := dead_at(m, o + way(1.0, 0.42) * 95.0, true); _lead = Vector2(20, 0); snapcam(m); aim(m, o + way(1, 0) * 90)
	var t := 0.0
	while t < 2.5 and z.position.distance_to(p.position) > 36.0: await roll(0.05); t += 0.05
	z.attack_t = -1.0; z.stun = 0.0; Grip.odds = 1.0; print("JOBS seized ", Grip.seize(z)); await roll(0.5)
	for i in 4:
		if z.grip_t < 0.0: break
		p.stamina = 100.0; await tap(KEY_SPACE); await roll(0.24)
	Grip.odds = 0.0; await roll(1.3)
func f_stomp(m) -> void:
	var p = await ready_set(m, 2.6); var o: Vector2 = p.position; var z := dead_at(m, o + way(1.0, 0.0) * 27.0); z.health = 90.0; z.set_meta("seen", 1.0); z.look = Vector2(-1, 0.1); z.fell(9.0); p.armors["workboots"] = 90; p.worn["feet"] = "workboots"; snapcam(m); aim(m, z.position); await roll(0.9)
	for i in 3:
		p.stamina = 100.0; p._act_cooldown = 0.0; button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(0.75)
	await roll(0.5)
func f_yell(m) -> void:
	var p = await ready_set(m, 1.7); var o: Vector2 = p.position; p.perks["seen_range"] = 0.05; var zs := []
	for i in 5: var z := dead_at(m, o + way(-1.0, -0.45 + i * 0.2) * (190.0 + (i % 2) * 36)); z.look = Vector2(-1, 0); zs.append(z)
	_lead = Vector2(-90, -10); snapcam(m); await roll(0.8); await tap(KEY_Y); await roll(1.5); hold(KEY_W, true); hold(KEY_D, true); hold(KEY_SHIFT, true); await roll(1.5); hold(KEY_W, false); hold(KEY_D, false); hold(KEY_SHIFT, false); await roll(0.2)
## 이 집의 뒷벽에서 안에서 보이는 창
func rear(w, b: Dictionary) -> Vector2i:
	for x in range(b["x"] + 1, b["x"] + b["w"] - 1):
		var q := Vector2i(x, b["y"])
		if Panes.at(w, q, Vector2i.UP) != Panes.NONE and w.walkable(q, 0) and w.walkable(q + Vector2i.DOWN, 0): return q
	return Vector2i(-1, -1)
## 밖이 트인 1층 창문: [창 안쪽 칸, 바깥 칸]
func sill(m) -> Array:
	var w = m.world; var best := []; var far := INF
	for b in w.buildings.values():
		if not Buildings.thin(b["type"]) or b["roof"] > 2 or b["type"] != "house": continue
		for x in range(b["x"] + 1, b["x"] + b["w"] - 1):
			var c := Vector2i(x, b["y"] + b["h"] - 1); var q: float = Vector2(c).distance_to(Vector2(w.start_cell))
			if q < far and Panes.at(w, c + Vector2i.DOWN, Vector2i.UP) != Panes.NONE and w.walkable(c, 0) and _open(w, c) and w.walkable(c + Vector2i.UP, 0): far = q; best = [c, c + Vector2i.DOWN]
	return best
func quick(secs: float) -> void: Engine.time_scale = 2.0; await roll(secs); Engine.time_scale = 1.0
func f_window(m) -> void:
	var p = await ready_set(m, 2.3); var w = m.world; var c := sill(m); p.position = w.center_of(c[1]); p.facing = Vector2i.UP; p.look = Vector2(1, -1); p.planks = 4; p.worn["hands"] = "gloves"; await wait(0.8); clear(m); snapcam(m); p.facing = Vector2i.UP; p.look = Vector2(1, -1); await roll(0.5)
	await tap(KEY_SPACE); await roll(0.8); p._act_cooldown = 0.0; await tap(KEY_SPACE); await roll(1.4)
	# 안에서는 뒷벽의 창이 보여요: 유리를 걷어 내고 판자로 막아요
	var q := Vector2i(-1, -1)
	for b in w.buildings.values():
		if b["type"] == "house" and q.x < 0: q = rear(w, b)
	Panes.put(w, Panes.at(w, q, Vector2i.UP), Panes.SHARDS); p.position = w.center_of(q); snapcam(m); await wait(0.6)
	p.facing = Vector2i.UP; p.look = Vector2(1, -1); await roll(0.5); await tap(KEY_E); await quick(1.7); await roll(0.4); p.facing = Vector2i.UP; await tap(KEY_E); await quick(2.8); await roll(0.9); print("JOBS pane ", Panes.state(w, Panes.at(w, q, Vector2i.UP)))
func f_gun(m) -> void:
	var p = await ready_set(m, 2.0); give(p, "pistol", 0); p.mags = {"pistol": 12}; p.ammo = {"9mm": 30}; var o: Vector2 = p.position; seed(3)
	var a := dead_at(m, o + way(1.0, 0.0) * 330.0); a.health = 60.0; var b := dead_at(m, o + way(1.0, -0.3) * 290.0); b.health = 60.0
	_lead = Vector2(150, 20); snapcam(m); aim(m, a.position); await roll(0.3); button(MOUSE_BUTTON_RIGHT, true); await roll(1.9)
	button(MOUSE_BUTTON_LEFT, true); await roll(0.08); button(MOUSE_BUTTON_LEFT, false); await roll(0.5); var from := a.position if is_instance_valid(a) else o + way(1, 0) * 330.0
	await roll(0.4, func(t): aim(m, from.lerp(b.position if is_instance_valid(b) else from, t / 0.4)))
	for i in 5: button(MOUSE_BUTTON_LEFT, true); await roll(0.08); button(MOUSE_BUTTON_LEFT, false); await roll(0.22)
	await roll(0.8); button(MOUSE_BUTTON_RIGHT, false); await roll(0.2)
func f_bow(m) -> void:
	var p = await ready_set(m, 2.0); give(p, "bowrecurve", 0); p.mags = {"bowrecurve": 1}; p.ammo = {"arrow": 8}; var o: Vector2 = p.position; seed(4)
	var a := dead_at(m, o + way(1.0, 0.0) * 260.0); a.look = Vector2(1, 0); a.set_process(false)
	_lead = Vector2(120, 0); snapcam(m); aim(m, a.position); button(MOUSE_BUTTON_RIGHT, true); await roll(1.9); button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(0.9); button(MOUSE_BUTTON_RIGHT, false)
	hold(KEY_D, true); await roll(1.9); hold(KEY_D, false); await roll(0.5)
func f_throw(m) -> void:
	var p = await ready_set(m, 1.8); var o: Vector2 = p.position; p.stuff = {"noisemaker": 1, "molotov": 1}
	p.perks["seen_range"] = 0.05
	for i in 5: var z := dead_at(m, o + way(1.0, -0.5 + i * 0.16) * (250.0 + (i % 2) * 40)); z.look = Vector2(1, 0)
	var goal: Vector2 = o + way(1.0, 0.22) * 190.0; _lead = Vector2(140, 30); snapcam(m); aim(m, goal); Items.use(p, "noisemaker"); await roll(0.7); button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(3.0)
	Items.use(p, "molotov"); await roll(0.3); button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(2.0)

# ------------------------------------------------- 살아남기
## 옆에 설 수 있는 가구: [가구 칸, 설 칸]
func chest(m, types := []) -> Array:
	var w = m.world; var best := []; var far := INF
	for c in w.furniture:
		var f: Dictionary = w.furniture[c]
		if f["searched"] or not types.is_empty() and not f["type"] in types: continue
		for d in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
			if w.walkable(c + d, 0) and w.building_at(c + d) == w.building_at(c) and w.walkable(c + d * 2, 0):
				var q: float = Vector2(c).distance_to(Vector2(w.start_cell))
				if q < far: far = q; best = [c, c + d]
	return best
func f_search(m) -> void:
	var p = await ready_set(m); var c := chest(m, ["fridge", "wardrobe", "drawer", "shelf", "cabinet"]); if c.is_empty(): c = chest(m)
	p.position = m.world.center_of(c[1]); p.facing = c[0] - c[1]; p.look = Vector2(p.facing.x - p.facing.y, p.facing.x + p.facing.y); await wait(1.0); clear(m); snapcam(m)
	p.look = Vector2(p.facing.x - p.facing.y, p.facing.x + p.facing.y); m.world.furniture[c[0]]["items"] = {"can": 2, "battery": 1, "lighter": 1, "photo": 1, "spoon": 1}; await roll(0.4); m.hud.loot.position = Vector2(820, 130); await tap(KEY_F); await roll(3.4)
	hold(KEY_F, true); await roll(2.0); hold(KEY_F, false); await roll(0.6)
## 좀비들이 문 앞에 몰려와 두드려요
var _knock := 0.0
func pound(t: float, m, zs: Array, c: Vector2i, hard: float) -> void:
	for z in zs: z.state = Zombie.State.CHASE; z.target = m.world.center_of(c); z._lost = 0.0; z.health = 9999.0; z.stun = 0.0; z.set_meta("seen", 1.0)
	if t > 0.7 and t - _knock > 0.4: _knock = t; m.world.damage_barrier(c, hard); m.world.jolted.emit(c, 1.0)
## 문 앞이 훤히 트였는지
func _open(w, c: Vector2i) -> bool:
	for y in range(1, 3): if not w.walkable(c + Vector2i(0, y), 0): return false
	for x in range(-1, 4): for y in range(1, 5): if w.tile_at(c + Vector2i(x, y)) in ["t", "J"]: return false
	return true
func front(m) -> Vector2i:
	var w = m.world
	for b in w.buildings.values():
		if not Buildings.thin(b["type"]) or b["roof"] != 1 or b["w"] > 14: continue
		for x in range(b["x"], b["x"] + b["w"]):
			var c := Vector2i(x, b["y"] + b["h"] - 1)
			if w.tile_at(c) == "d" and Sector.leaf_of(w.edge_of(c)) == 1 and w.walkable(c + Vector2i.UP, 0) and _open(w, c): return c
	return Vector2i(-1, -1)
func f_door(m) -> void:
	var p = await ready_set(m); var w = m.world; var c := front(m); p.position = w.center_of(c + Vector2i(0, 2)); await wait(0.8); clear(m); snapcam(m)
	for k in keys_to(Vector2i.UP): hold(k, true)
	await roll(0.3)
	if w.tile_at(c) == "d": await tap(KEY_E)
	await roll(0.75)
	for k in keys_to(Vector2i.UP): hold(k, false)
	p.position = w.center_of(c + Vector2i.UP); p.facing = Vector2i.DOWN; await roll(0.2)
	if w.tile_at(c) == "o": w.toggle_door(c)
	await roll(0.6); var zs := [dead_at(m, w.center_of(c + Vector2i(0, 2)), true)]; await roll(3.4, pound.bind(m, zs, c, 0.8))
func f_wound(m) -> void:
	var p = await ready_set(m, 2.6); p.bandages = 3; p.stuff = {"disinfect": 1}; p.god = false; p.hurt(26.0, "l_arm"); p.hurt(22.0, "r_thigh"); p.hurt_flash = 0.0
	_lead = Vector2(-150, 0); snapcam(m); m.body_open = true; await wait(0.2); await roll(1.2); p.use_bandage("l_arm"); await roll(2.2); p.use_bandage("r_thigh"); await roll(2.0); m.body_open = false
func f_sleep(m) -> void:
	await ready_set(m); var c := await _bedside(m); m.set_process(true); var p = m.player; p.god = false; p.tired = 90.0; p.wounds = {}; m.cycle.clock = 5400.0; m.world.darkness = 0.45; near(m, 2.3); await wait(0.5); clear(m); snapcam(m); p.facing = c - m.world.cell_of(p.position)
	await roll(0.7); print("JOBS bed ", m.sleep.lie_down(c)); await roll(2.3); m.sleep.wake(""); m.sleep.lids = 0.0; await roll(1.2)
func f_craft(m) -> void:
	var p = await ready_set(m, 2.4); give(p, "bat"); p.weapons["hammer"] = 90; p.stuff = {"nails": 30, "wire": 2, "ducttape": 2}; _lead = Vector2(-150, 0); snapcam(m); m.craft_open = true; m.hud.craft.show_cat("up"); await wait(0.2); await roll(1.0)
	var j := job(p, "up", "w:bat+nail", "bat"); if j.is_empty(): print("JOBS ", Bench.jobs(p)["up"].map(func(q): return [q["icon"], q.get("from", "")])); return
	m.hud.craft._choose(j); await roll(1.2); print(Bench.start(p, j, "", false))
	if p.working(): p._chore["need"] = 2.0
	await roll(2.8); m.craft_open = false; aim(m, p.position + way(1, 0.2) * 80); await roll(0.3); button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); await roll(0.9)
func f_wear(m) -> void:
	var p = await ready_set(m, 2.4); _lead = Vector2(-150, 0); snapcam(m); m.bag_open = true; await wait(0.2); await roll(0.6)
	for id in ["jeans", "armyboots", "vest", "gloves", "scarf", "ironpads"]: p.give_armor(id); await roll(0.6)
	give(p, "bat"); await roll(1.4); m.bag_open = false

# ------------------------------------------------- 터 잡기
func f_wall(m) -> void:
	var p = await stock(m); await ready_set(m); var w = m.world; p.weapons = {"hammer": 500}; p.planks = 40; p.stuff = {"nails": 90}; var c := front(m); p.position = w.center_of(c + Vector2i.UP); p.facing = Vector2i.DOWN; await wait(0.8); clear(m); snapcam(m)
	await roll(0.4); w.place_barricade(c + Vector2i.DOWN); await roll(0.3)
	await roll(0.6); var zs := []
	for i in 3: zs.append(dead_at(m, w.center_of(c + Vector2i(i, 3)), true))
	await roll(4.4, pound.bind(m, zs, c + Vector2i.DOWN, 0.5))
func f_house(m) -> void:
	var p = await stock(m); var keep: Dictionary = p.stuff.duplicate(); await ready_set(m, 1.8); p.weapons = {"hammer": 500}; p.equipped = "hammer"; p.planks = 400; p.scrap = 50; p.stuff = keep; var o := field(m) + Vector2i(1, 0); p.position = m.world.center_of(o + Vector2i(1, 5)); snapcam(m); await roll(0.3)
	var steps := []
	for y in 3: for x in 3: steps.append(["c:floor", o + Vector2i(x, y + 1), Vector2i.UP])
	for i in 3: steps.append(["c:wall", o + Vector2i(i, 0), Vector2i.UP])
	for i in 3: steps.append(["c:wall", o + Vector2i(0, i), Vector2i.LEFT])
	for i in 3: steps.append(["c:window" if i == 1 else "c:wall", o + Vector2i(2, i), Vector2i.RIGHT])
	for i in 3: steps.append(["c:door" if i == 1 else "c:wall", o + Vector2i(i, 2), Vector2i.DOWN])
	var home: Vector2 = m.world.center_of(o + Vector2i(0, 5)); _still = m.world.center_of(o + Vector2i(1, 2)); snapcam(m)
	for s in steps: make(m, s[0], s[1], s[2]); p.position = home; p.look = Vector2(1, -0.4); await roll(0.13)
	for y in 3: for x in 3: make(m, "c:roof", o + (Vector2i(x, y + 1) if y < 2 else Vector2i(x, 1)), Vector2i.UP if y < 2 else Vector2i.DOWN); p.position = home; await roll(0.1)
	await roll(0.9)
func f_trap(m) -> void:
	var p = await ready_set(m, 2.0); var w = m.world; var o: Vector2i = w.cell_of(p.position); for i in range(-6, 7): for j in range(-4, 5): w.set_tile(o + Vector2i(i, j), ",")
	for j in 3: Snares.put(w, o + Vector2i(4, j - 1), "cans", 0); Snares.put(w, o + Vector2i(0, j - 1), "wire", 0)
	Snares.put(w, o + Vector2i(2, 0), "pit", 0); Snares.put(w, o + Vector2i(2, -1), "pit", 0)
	p.position = w.center_of(o + Vector2i(-5, 0)); _still = w.center_of(o + Vector2i(1, 0)); snapcam(m); await wait(1.2); clear(m); p.look = Vector2(1, 0.5); var z := []
	for j in 3: z.append(dead_at(m, w.center_of(o + Vector2i(6 + j, j - 1)), true)); z[-1].health = 240.0
	await roll(6.0, func(_t): for q in z: if is_instance_valid(q): q.state = Zombie.State.CHASE; q.target = p.position; q._lost = 0.0)
func f_farm(m) -> void:
	var p = await stock(m); await ready_set(m, 2.6); var w = m.world; var o := field(m) + Vector2i(1, 1); for i in 7: for j in 6: w.set_tile(o + Vector2i(i, j) - Vector2i(1, 1), ",")
	var crops := ["tomato", "corn", "carrot", "pumpkin"]; var beds := []
	for i in 4:
		var c := o + Vector2i(1 + i % 2 * 2, 1 + i / 2 * 2); w.place_facility(c, "P"); w.facilities[c].merge(Farm.BLANK.duplicate(true), false); Farm.sow(w.facilities[c], crops[i]); w.facilities[c]["wet"] = 0.1; beds.append(c)
	p.position = w.center_of(o + Vector2i(2, 1)); p.look = Vector2(-1, 0.5); snapcam(m); await wait(1.2); clear(m); await roll(0.6)
	for c in beds: w.facilities[c]["wet"] = 1.0; w.facilities[c]["at"] = w.now; await roll(0.25)
	await roll(3.0, func(t):
		for c in beds: w.facilities[c]["grow"] = minf(1.0, t / 2.6); w.facilities[c]["wet"] = 1.0)
	for c in beds: w.facilities[c]["ready"] = 4
	await roll(1.0)
func f_hunt(m) -> void:
	var p = await ready_set(m, 2.0); give(p, "rifle", 0); p.weapons["knife"] = 90; p.mags = {"rifle": 5}; p.ammo = {"rifle": 9}; var o: Vector2 = p.position; seed(5)
	var d = m.wildlife.release("deer", o + way(1, 0) * 300.0, 1)[0]; d.set_process(false); d.health = 60.0; _lead = Vector2(130, 0); snapcam(m); aim(m, d.position); button(MOUSE_BUTTON_RIGHT, true); await roll(1.6); button(MOUSE_BUTTON_LEFT, true); await roll(0.1); button(MOUSE_BUTTON_LEFT, false); d.set_process(true); await roll(0.6); button(MOUSE_BUTTON_RIGHT, false)
	hold(KEY_D, true); hold(KEY_SHIFT, true); var t := 0.0
	while p.position.distance_to(d.position) > 40.0 and t < 3.0: await roll(0.1); t += 0.1
	hold(KEY_D, false); hold(KEY_SHIFT, false); hold(KEY_F, true); await roll(2.6); hold(KEY_F, false)
func f_pet(m) -> void:
	var p = await ready_set(m, 2.3); var o: Vector2 = p.position; p.food = 6; p.feeds = 6; var d = m.wildlife.release("dog", o + way(1, 0) * 130.0, 1)[0]; await wait(0.2); hold(KEY_D, true); await roll(0.8); hold(KEY_D, false); p.position = d.position - way(1, 0) * 40.0; await roll(0.3)
	for i in 4: d.fed = 0.0; print("JOBS dog ", m.ranch.feed(d)); await roll(0.35)
	await roll(0.5); d.fed = 0.0; hold(KEY_A, true); await roll(2.6); hold(KEY_A, false); await roll(1.2)

# ------------------------------------------------- 탈것
func ride(m, kind: String) -> Vehicle:
	for v in m.vehicles.get_children(): v.queue_free()
	return car_at(m, kind, m.player.position + way(1, 0) * 90.0, way(1, 0).angle())
func f_drive(m) -> void:
	var p = await ready_set(m, 1.7); p.prof["drive"] = 3; var v := ride(m, "car"); await wait(0.3); clear(m); snapcam(m); await roll(0.3); p.near_vehicle = v; await tap(KEY_E); await roll(1.6); hold(KEY_W, true); await roll(0.95); await roll(1.7, func(_t): hold(KEY_D, v.heading.angle() < -0.12); hold(KEY_A, v.heading.angle() > 0.12)); hold(KEY_D, false); hold(KEY_A, false); hold(KEY_W, false); hold(KEY_S, true); await roll(0.8); hold(KEY_S, false)
func f_fix(m) -> void:
	var p = await ready_set(m, 2.3); p.parts = 60; var v := ride(m, "pickup"); v.hp = v.stats()["hp"] * 0.3; p.position = v.position + Vector2(20, 78); p.look = Vector2(0, -1); await wait(0.3); clear(m); snapcam(m); hold(KEY_T, true); await roll(2.4); hold(KEY_T, false); v.hp = v.stats()["hp"]
	for a in [["front", ["bumper", 1.0]], ["side", ["sheets", 1.0]], ["window", ["bars", 1.0]], ["roof", ["gunmount", 1.0]]]: v.armor[a[0]] = a[1]; Sfx.play("wood"); await roll(0.6)
	await roll(0.7)
func f_mount(m) -> void:
	var p = await ready_set(m, 1.7); p.prof["drive"] = 3; var v := ride(m, "pickup"); v.armor = {"roof": ["gunmount", 1.0]}; v.mg = {"id": "k3", "mag": 90, "left": 100, "mods": {}}; p.ammo = {"556": 200}; await wait(0.2); clear(m); p.near_vehicle = v; p.use_vehicle(); await wait(1.4); snapcam(m)
	var o: Vector2 = v.position; var zs := []
	for i in 6: zs.append(dead_at(m, o + way(1.0, -0.6 + i * 0.24) * (300.0 + (i % 3) * 30), true))
	_lead = Vector2(130, 0); snapcam(m); aim(m, zs[0].position); button(MOUSE_BUTTON_RIGHT, true); await roll(0.9); button(MOUSE_BUTTON_LEFT, true)
	await roll(3.6, func(t):
		for z in zs: if is_instance_valid(z) and z.health > 0.0: aim(m, z.position); break)
	button(MOUSE_BUTTON_LEFT, false); button(MOUSE_BUTTON_RIGHT, false); await roll(0.4)
