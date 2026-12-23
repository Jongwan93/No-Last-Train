class_name Goals
extends Node
## 첫 목표. 처음 하는 사람이 게임의 큰 흐름을 하나씩 익히게 해 줘요.
## 순서대로 하나씩 보여 주지만, 먼저 해낸 것은 바로 끝난 것으로 쳐요. Esc 창에서 끌 수 있어요.

signal notice(text: String)

const LIST: Array[Dictionary] = [
	{"id": "search", "text": "상자나 가구 뒤지기 (옆에서 F를 누르고 있기)"},
	{"id": "zone", "text": "건물에 들어가 문을 모두 닫기 (R). 막힌 곳은 안전 구역이 돼요"},
	{"id": "kill", "text": "좀비 한 마리 쓰러뜨리기 (왼쪽 클릭, 오른쪽 버튼은 조준)"},
	{"id": "trader", "text": "생존자 거점 찾아가기 (미니맵의 노란 곳)"},
	{"id": "bench", "text": "안전 구역 안에 작업대 짓기 (B로 고르고 E)"},
	{"id": "night", "text": "첫 밤 넘기기"},
	{"id": "power", "text": "발전기나 태양광판으로 작업대 돌리기"},
	{"id": "job", "text": "용병 의뢰 하나 끝내기 (상인 창에서 J)"},
	{"id": "shop", "text": "내 가판대에서 물건 팔기"},
]
const XP := 10.0

var world: WorldMap
var player: Player
var cycle: DayCycle
var bounty: Bounty
var done := {}

var _tick := 0.0


func _ready() -> void:
	add_to_group("bounty")   # 뒤지기와 좀비 처치 소식을 같이 들어요


func on_search(_pos: Vector2) -> void:
	finish("search")


func on_kill(_pos: Vector2) -> void:
	finish("kill")


func finish(id: String) -> void:
	if done.has(id):
		return
	done[id] = true
	if not Difficulty.show_goals:
		return
	player.gain_tree_xp("engineer" if id in ["bench", "power"] else ("trade" if id in ["trader", "job", "shop"] else "stealth"), XP)
	notice.emit("첫 목표를 모두 해냈어요. 이제 마음대로 살아가세요" if current().is_empty() else "목표 달성!  다음: %s" % current()["text"])


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or player.dead or done.size() >= LIST.size():
		return
	_tick = 0.5
	var here := world.cell_of(player.position)
	if player.level == 0 and world.is_settlement(here):
		finish("trader")
	elif player.in_safe_zone:
		finish("zone")
	if cycle.day >= 2:
		finish("night")
	if bounty.finished > 0:
		finish("job")
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "W":
			finish("bench")
			if f["powered"]:
				finish("power")
		elif f["type"] == "S" and f["till"] > 0:
			finish("shop")


## 지금 보여 줄 목표. 다 했으면 빈 Dictionary
func current() -> Dictionary:
	for g in LIST:
		if not done.has(g["id"]):
			return g
	return {}


func note() -> String:
	var g := current()
	return "목표: " + g["text"] if Difficulty.show_goals and not g.is_empty() else ""


func to_save() -> Array:
	return done.keys()


func from_save(ids: Array) -> void:
	done.clear()
	for id: String in ids:
		done[id] = true
