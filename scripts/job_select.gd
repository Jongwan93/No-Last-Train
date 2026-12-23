class_name JobSelect
extends Node
## 직업 고르는 화면. 고르는 동안 게임은 멈춰 있어요.
## ↑↓ 또는 W S로 옮기고 Enter 또는 Space로 정해요.

signal chosen(id: String)

var hud: Hud
var index := 0
var title := "직업을 고르세요"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_show()


func _show() -> void:
	var left: Array[String] = [title, "↑ ↓ 로 고르고 Enter로 정해요", ""]
	for i in Jobs.LIST.size():
		left.append(("▶  " if i == index else "     ") + Jobs.LIST[i]["name"])
	var j: Dictionary = Jobs.LIST[index]
	var right: Array[String] = [j["name"], "", j["desc"], "", "[ 특성 ]"]
	right.append_array(Traits.describe(j["traits"]))
	right.append("")
	right.append("[ 시작 물건 ]")
	right.append(Jobs.items_text(j))
	hud.show_jobs("\n".join(left), "\n".join(right))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	var key: int = event.physical_keycode
	if key == KEY_UP or key == KEY_W:
		index = (index - 1 + Jobs.LIST.size()) % Jobs.LIST.size()
		Sfx.play("ui")
		_show()
	elif key == KEY_DOWN or key == KEY_S:
		index = (index + 1) % Jobs.LIST.size()
		Sfx.play("ui")
		_show()
	elif (key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE) and not event.echo:
		choose(Jobs.LIST[index]["id"])
	get_viewport().set_input_as_handled()


func choose(id: String) -> void:
	hud.show_jobs("", "")
	get_tree().paused = false
	Sfx.play("levelup")
	chosen.emit(id)
	queue_free()
