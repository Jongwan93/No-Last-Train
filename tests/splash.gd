extends SceneTree
## 켜질 때 나오는 로고 (splash.gd, boot.tscn)
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c: fails += 1
func _initialize() -> void:
	run()
func press(key: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = key; e.keycode = key; e.pressed = true; Input.parse_input_event(e)
func run() -> void:
	await process_frame
	call(OS.get_cmdline_user_args()[0])
## 로고 둘을 지나 첫 화면까지 가고, 로고가 치워지는지
func logos() -> void:
	ok(ProjectSettings.get_setting("application/run/main_scene") == "res://boot.tscn", "the game opens on the logos")
	change_scene_to_file("res://boot.tscn"); await process_frame; await process_frame
	var s: Splash = current_scene
	ok(s.at == 0 and s._state == 0, "engine logo first")
	for l: Array in Splash.LOGOS: ok(ResourceLoader.exists(l[0]), "picture: " + l[0])
	press(KEY_SPACE)
	for i in 600:
		if s.at == 1: break
		await process_frame
	ok(s.at == 1 and s._t < 1.0 and s._state == 0, "a key skips to the studio logo")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 45000 and (current_scene == null or current_scene.scene_file_path != "res://main.tscn"): await process_frame
	ok(current_scene != null and current_scene.scene_file_path == "res://main.tscn", "then the game")
	var first: StartScreen = null
	for n in current_scene.find_children("*", "", true, false):
		if n is StartScreen: first = n
	ok(first != null and first.mode == "title", "on the title screen")
	t = Time.get_ticks_msec()
	while is_instance_valid(s) and Time.get_ticks_msec() - t < 8000: await process_frame
	ok(not is_instance_valid(s) and paused, "the logo screen is gone and the game waits")
	print("DONE logos FAILS ", fails); quit(fails)
