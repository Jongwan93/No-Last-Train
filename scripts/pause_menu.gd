class_name PauseMenu
extends Node
## Esc로 여는 일시정지 창. 열려 있는 동안 게임은 멈춰 있어요.
## 소리 크기와 전체 화면은 난이도와 같은 user://settings.json에 적혀요.

var main: Node
var hud: Hud
var _page := ""                   # "hard" 어려운 선택을 하나씩 고르는 쪽
var _sure := ""                   # 한 번 더 눌러야 하는 것 ("quit" 끝내기, "title" 처음 화면으로)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply()


## 저장된 소리 크기와 화면 설정을 적용해요.
static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, Difficulty.volume / 100.0)))
	AudioServer.set_bus_mute(0, Difficulty.volume <= 0)
	var music := AudioServer.get_bus_index(Score.bus())
	AudioServer.set_bus_volume_db(music, linear_to_db(maxf(0.0001, Difficulty.bgm / 100.0)))
	AudioServer.set_bus_mute(music, Difficulty.bgm <= 0)
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != Difficulty.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Difficulty.fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED)


var is_open := false


func open() -> void:
	# 직업을 고르는 중처럼 이미 멈춰 있으면 열지 않아요.
	if is_open or get_tree().paused:
		return
	is_open = true
	_sure = ""
	_page = ""
	get_tree().paused = true
	Sfx.play("ui")
	hud.set_trade(text())


func close() -> void:
	is_open = false
	hud.guide.visible = false
	get_tree().paused = false
	hud.set_trade("")


func _hard_text() -> String:
	var lines: Array[String] = ["어려운 선택", "", "마주치면 어느 쪽이든 마음에 남는 일들이다.", "끄면 앞으로 안 생기고, 벌어지던 일도 거기서 끝난다.", "", "  -   전부: %s" % ("켬" if Difficulty.hard else "끔"), ""]
	for i in Choices.LIST.size():
		var e: Array = Choices.LIST[i]
		lines.append("  %d   %s: %s" % [(i + 1) % 10, e[1], "켬" if Choices.allowed(e[0]) else "끔"])
		lines.append("        " + e[2])
	lines.append_array(["", "  =   아이도 물리면 변한다: %s" % ("켬" if Difficulty.kids_turn else "끔"), "        끄면 아이와 갓난아이 좀비가 나오지 않는다", "", "  Esc   뒤로"])
	return "\n".join(lines)


func text() -> String:
	if _page == "hard":
		return _hard_text()
	var lines: Array[String] = [
		"잠깐 멈춤", "",
		"  Esc   이어서 하기",
		"  F1   조작과 요령", "",
		"  1 ◀  소리 크기  %d%%  ▶ 2" % Difficulty.volume,
		"  - ◀  배경음악  %d%%  ▶ =" % Difficulty.bgm,
		"  3   전체 화면: %s" % ("켬" if Difficulty.fullscreen else "끔"),
		"  6 ◀  창 크기  %d%%  ▶ 7" % Difficulty.ui_pct,
		"  4   수첩에 첫 목표 적기: %s" % ("켬" if Difficulty.show_goals else "끔"),
		"  5   화면 아래 조작 힌트: %s" % ("켬" if Difficulty.show_hints else "끔"),
		"  9   어려운 선택: %s" % Difficulty.choices_text(),
		"  L   언어 (Language): %s" % Lang.LIST[int(Lang.id == "en")][1], "",
		"  8   %s" % ("저장하고 처음 화면으로" if main.can_save() else "처음 화면으로"),
		"  0   %s" % ("저장하고 끝내기" if main.can_save() else "끝내기"),
	]
	if not main.can_save():
		lines.append("        관리자 모드를 켠 판은 저장하지 않는다" if main.admin.used else "        안전 구역 밖이라 지금은 저장할 수 없다")
	if _sure != "":
		lines.append("")
		lines.append("한 번 더 누르면 %s" % ("처음 화면으로 간다" if _sure == "title" else "끝낸다") + ". 마지막 저장 뒤에 한 일은 사라진다")
	lines.append("")
	lines.append("난이도는 F2 (이 창을 닫고 누르기)")
	return "\n".join(lines)


func _input(event: InputEvent) -> void:
	if not is_open or not event is InputEventKey or hud.guide.catching():
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo:
		press(event.physical_keycode)


func press(key: int) -> void:
	var asked := _sure
	_sure = ""
	if _page == "hard":
		if key == KEY_ESCAPE:
			_page = ""
		elif key == KEY_MINUS:
			Difficulty.flip_choice()
		elif key == KEY_EQUAL:
			Difficulty.kids_turn = not Difficulty.kids_turn
			Difficulty.save_settings()
		elif key >= KEY_0 and key <= KEY_9:
			Difficulty.flip_choice(Choices.LIST[posmod(key - KEY_1, 10)][0])
		Sfx.play("ui")
		hud.set_trade(text())
		return
	match key:
		KEY_ESCAPE:
			if not hud.close_help():
				close()
			return
		KEY_F1:
			hud.toggle_help()
			Sfx.play("ui")
			return
		KEY_1, KEY_2:
			Difficulty.volume = clampi(Difficulty.volume + (-10 if key == KEY_1 else 10), 0, 100)
			Difficulty.save_settings()
			apply()
			Sfx.play("ui")
		KEY_MINUS, KEY_EQUAL:
			Difficulty.bgm = clampi(Difficulty.bgm + (-10 if key == KEY_MINUS else 10), 0, 100)
			Difficulty.save_settings()
			apply()
		KEY_3:
			Difficulty.fullscreen = not Difficulty.fullscreen
			Difficulty.save_settings()
			apply()
		KEY_4:
			Difficulty.show_goals = not Difficulty.show_goals
			Difficulty.save_settings()
		KEY_5:
			Difficulty.show_hints = not Difficulty.show_hints
			Difficulty.save_settings()
		KEY_6, KEY_7:
			Difficulty.ui_pct = clampi(Difficulty.ui_pct + (-10 if key == KEY_6 else 10), 80, 160)
			Difficulty.save_settings()
		KEY_L:
			Difficulty.next_lang()
			main.speak()
			Sfx.play("ui")
		KEY_9:
			_page = "hard"
			Sfx.play("ui")
		KEY_8, KEY_0:
			var how := "title" if key == KEY_8 else "quit"
			if main.can_save():
				if SaveGame.write(main):
					_go(how)
					return
				hud.show_message("저장에 실패했다", 3.0)
			if asked == how:
				_go(how)
				return
			_sure = how
	hud.set_trade(text())


func _go(how: String) -> void:
	if how == "quit":
		get_tree().quit()
		return
	close()
	get_tree().reload_current_scene()
