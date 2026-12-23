extends SceneTree
## 프레임 시간 재기 (창이 필요해요. 혼자 돌려야 정확해요): --path . -s res://tests/perf.gd
func _initialize() -> void: run()
func run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var m: Node = load("res://scripts/main.gd").new(); m.skip_intro = true; m.map_seed = 777; root.add_child(m)
	await create_timer(1.0).timeout
	for id in ["", "chinatown", "beach"]:
		if id != "":
			for k in m.world.plan.places:
				if m.world.plan.places[k] == id: m.player.position = m.world.center_of(k * 64 + Vector2i(24, 1)); break
		await create_timer(1.5).timeout
		for night in [false]:
			m.cycle.set_process(false); m.world.darkness = 1.0 if night else 0.0
			if "fog" in m.world: m.world.fog = 1.0
			await create_timer(0.3).timeout
			var ts: Array = []; var last := Time.get_ticks_usec(); var until := last + 4000000
			while last < until:
				await process_frame
				m.player.position.y += 900.0 * root.get_process_delta_time()
				var n := Time.get_ticks_usec(); ts.append((n - last) / 1000.0); last = n
			ts.sort()
			print("%s night=%s frames=%d avg=%.2fms p99=%.2fms max=%.2fms" % [id if id != "" else "start", night, ts.size(), 4000.0 / ts.size(), ts[int(ts.size() * 0.99)], ts[-1]])
	quit()
