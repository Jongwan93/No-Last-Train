extends SceneTree
## 묶은 게임에 함께 넣을 엔진 라이선스 글 만들기 (tools/export.sh가 불러요)
## 쓰는 법: godot --headless --path . -s tools/licenses.gd -- <파일>


func _initialize() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string("This game uses Godot Engine, available under the following license:\n\n" + Engine.get_license_text())
	out.store_string("\n\nThe music is played with instrument samples from VSCO 2 Community Edition by Versilian Studios (CC0 1.0).\n")
	out.store_string("\nThe Godot logo shown at startup is by Andrea Calabró, licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), used unmodified.\n")
	out.store_string("\nThe skill and trait icons are from game-icons.net by Lorc, Delapouite, Skoll, sbed and contributors, licensed under CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), recoloured.\n")
	out.store_string("\n\nGodot Engine includes the following third-party components:\n\n")
	for part in Engine.get_copyright_info():
		out.store_string("- %s\n" % part["name"])
		for one in part["parts"]:
			for who in one["copyright"]:
				out.store_string("    Copyright (c) %s\n" % who)
			out.store_string("    License: %s\n" % one["license"])
	var texts := Engine.get_license_info()
	for id in texts:
		out.store_string("\n\n==== %s ====\n\n%s\n" % [id, texts[id]])
	out.close()
	quit()
