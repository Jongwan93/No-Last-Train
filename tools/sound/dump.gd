extends SceneTree
## 게임이 켤 때 코드로 만드는 소리들을 wav로 꺼내요. levels.py가 크기를 재는 데 써요.
##   godot --headless --path . -s res://tools/sound/dump.gd -- <폴더>


func _initialize() -> void:
	var to := OS.get_cmdline_user_args()[0]
	var s := Sfx.new()
	root.add_child(s)
	await process_frame
	var calls := {}
	Calls.bake(calls)
	var sky := Ambience.new()
	calls.merge({"bird0": sky._chirp(true), "bird1": sky._chirp(false)})
	sky.free()
	s._streams.merge(calls)
	for id: String in s._streams:
		if not Sfx._sets.has(id):
			s._streams[id].save_to_wav("%s/%s.wav" % [to, id])
	print(s._streams.size())
	quit()
