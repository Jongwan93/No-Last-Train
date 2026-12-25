extends SceneTree
## 프레임 시간 재기 (창이 필요해요. 혼자 돌려야 정확해요. 저장을 안 건드리게 APPDATA를 임시 폴더로 바꿔서 돌리세요):
##   --path . -s res://tests/perf.gd
## 달리기(1초에 900픽셀)와, 좀비 떼 75마리가 몰려올 때를 재요. 42초쯤 걸려요.
var m: Node
func _initialize() -> void: run()
func run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	m = load("res://scripts/main.gd").new(); m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	await create_timer(1.5).timeout
	m.cycle.set_process(false); m.world.darkness = 0.0
	var home: Vector2 = m.player.position
	await measure("시작 마을 달리기", 900.0, 6.0)
	m.player.position = m.world.center_of(m.world.plan.places.find_key("chinatown") * 64 + Vector2i(24, 1))
	await create_timer(1.5).timeout
	await measure("차이나타운 달리기", 900.0, 6.0)
	m.player.position = m.world.center_of(m.world.plan.places.find_key("complex") * 64 + Vector2i(50, 1))
	await create_timer(1.5).timeout
	await measure("아파트 단지 달리기", 900.0, 5.0)
	m.player.position = m.world.center_of(m.world.plan.places.find_key("univ_c") * 64 + Vector2i(22, 2))
	await create_timer(1.5).timeout
	await measure("대학병원 달리기", 900.0, 5.0)
	m.player.position = home
	await create_timer(1.5).timeout
	for i in 3: m._spawn_raid(25, "")
	await measure("좀비 떼", 0.0, 7.0)
	quit()
func measure(id: String, speed: float, secs: float) -> void:
	var ts: Array = []; var last := Time.get_ticks_usec(); var until := last + int(secs * 1e6)
	while last < until:
		await process_frame
		m.player.health = 100.0
		m.player.position.y += speed * minf(0.05, root.get_process_delta_time())
		var n := Time.get_ticks_usec(); ts.append((n - last) / 1000.0); last = n
	ts.sort()
	print("%s: 평균 %.1fms, 느린 1%% %.1fms, 가장 긴 것 %.1fms, 25ms 넘은 것 %d개 / %d" % [id, secs * 1000.0 / ts.size(), ts[int(ts.size() * 0.99)], ts[-1],
		ts.filter(func(t: float) -> bool: return t > 25.0).size(), ts.size()])
