class_name CraftPanel
extends UiWindow
## 만들기 창 (O, 작업대 곁에서는 E). 왼쪽은 갈래, 가운데는 할 수 있는 일, 오른쪽은 고른 일에 드는 것과 붙이는 방법.
## 규칙은 모두 bench.gd에 있어요. 창을 띄워 둔 채로도 게임은 흘러가고, 움직이거나 맞으면 하던 일을 멈춰요.

const LIST := Rect2(118, 40, 262, 420)
const ROW := 42.0
const INFO := Rect2(392, 40, 296, 420)

var _cat := "up"
var _scroll := 0.0
var _pick := ""                   # 고른 일의 이름
var _from := ""                   # 고른 일이 손질하는 무기
var _bind := ""                   # 고른 붙이는 방법 (비면 저절로)
var _jobs := {}
var _next := 0.0
var _buttons: Array = []          # [Rect2, Callable]
var _doing := ""                  # 지금 하고 있는 일


func _ready() -> void:
	id = "craft"
	title = "만들기"
	home = Vector2(150, 90)
	size = Vector2(700, 472)
	visible = false


func at_bench() -> bool:
	return player.near_kind == "W" and player.level == 0


## 가진 것이 바뀌면 할 수 있는 일도 바뀌어요. 자주 세지는 않아요
func _process(delta: float) -> void:
	super(delta)
	if not visible or player == null:
		return
	_next -= delta
	if _next <= 0.0:
		refresh()


func refresh() -> void:
	_next = 0.3
	_jobs = Bench.jobs(player)
	for cat: String in _jobs:
		# 할 수 있는 것부터
		var able: Array = []
		var rest: Array = []
		for job: Dictionary in _jobs[cat]:
			job["no"] = Bench.why_not(player, job, Bench.best_bind(player, job), at_bench())
			(able if job["no"] == "" else rest).append(job)
		_jobs[cat] = able + rest
	if not player.working():
		_doing = ""


func picked() -> Dictionary:
	for job: Dictionary in _jobs.get(_cat, []):
		if job["name"] == _pick and job.get("from", "") == _from:
			return job
	return {}


func show_cat(cat: String) -> void:
	_cat = cat
	_scroll = 0.0
	_choose({})


func _choose(job: Dictionary) -> void:
	_pick = job.get("name", "")
	_from = job.get("from", "")
	_bind = ""


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_scroll += ROW if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ROW
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for b: Array in _buttons:
		if b[0].has_point(event.position):
			Sfx.play("ui")
			b[1].call()
			return
	if LIST.has_point(event.position):
		var i := int((event.position.y - LIST.position.y + _scroll) / ROW)
		var all: Array = _jobs.get(_cat, [])
		if i < all.size():
			Sfx.play("ui")
			_choose(all[i])


func make() -> void:
	var job := picked()
	if job.is_empty():
		return
	var said := Bench.start(player, job, _bind if _bind != "" else Bench.best_bind(player, job), at_bench())
	if said != "":
		player.message.emit(said)
	else:
		_doing = job["name"]


# ---------------------------------------------------------------- 그리기

func _button(r: Rect2, label: String, act: Callable, on := false, dim := false) -> void:
	var over := r.has_point(get_local_mouse_position())
	box(r, Color("5a6a4a") if on else (Color(1, 1, 1, 0.13) if over else Color(1, 1, 1, 0.06)), 4, LINE)
	text(r.position + Vector2(0, r.size.y * 0.5 + 5), label, 14, Color(1, 1, 1, 0.45) if dim else INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_buttons.append([r, act])


## 긴 글을 낱말마다 끊어서 여러 줄로. 끝난 자리의 y를 돌려줘요
func _wrap(at: Vector2, s: String, wide: float, col := DIM) -> float:
	var line := ""
	for word: String in Lang.t(s).split(" "):
		var more := word if line == "" else line + " " + word
		if line != "" and font().get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > wide:
			text(at, line, 14, col)
			at.y += 20.0
			line = word
		else:
			line = more
	if line != "":
		text(at, line, 14, col)
		at.y += 20.0
	return at.y


func _draw() -> void:
	_buttons.clear()
	title = "만들기  ·  작업대" if at_bench() else "만들기  ·  맨손"
	frame()
	var y := 40.0
	for cat: String in Bench.CATS:
		var r := Rect2(10, y, 98, 32)
		_button(r, Bench.CATS[cat], show_cat.bind(cat), cat == _cat)
		if cat != _cat and _jobs.get(cat, []).any(func(j: Dictionary) -> bool: return j["no"] == ""):
			draw_circle(r.position + Vector2(9, 16), 2.6, Color("a8c878"))
		y += 35.0
	if at_bench():
		var f: Dictionary = player.world.facilities.get(player.near_cell, {})
		text(Vector2(12, 330), "저절로 가공", 14, Color("d8c9a4"))
		text(Vector2(12, 350), ("%d%%" % int(f.get("progress", 0.0) * 100.0)) if f.get("powered", false) else "전기가 없다", 14, DIM)
		_button(Rect2(10, 358, 98, 30), BaseSim.MAKES[f.get("make", "part")]["name"], func() -> void: player.message.emit(player.next_make()))
		text(Vector2(12, 410), "창고 탄 %d발" % player.stash_ammo, 14, DIM)
		_button(Rect2(10, 418, 98, 30), "꺼내기", func() -> void: player.message.emit(player.take_stash_ammo()), false, player.stash_ammo <= 0)
	_draw_list()
	_draw_info()


func _draw_list() -> void:
	box(LIST.grow(3), Color(0, 0, 0, 0.25), 5)
	var all: Array = _jobs.get(_cat, [])
	_scroll = snappedf(clampf(_scroll, 0.0, maxf(0.0, all.size() * ROW - LIST.size.y)), ROW)
	var mouse := get_local_mouse_position()
	if all.is_empty():
		text(LIST.position + Vector2(10, 26), {"up": "손질할 무기가 없다", "car": "손볼 차 곁에서 연다"}.get(_cat, "만들 것이 없다"), 14, DIM)
	for i in range(int(_scroll / ROW), mini(all.size(), int(_scroll / ROW) + int(LIST.size.y / ROW))):
		var job: Dictionary = all[i]
		var r := Rect2(LIST.position.x, LIST.position.y + i * ROW - _scroll, LIST.size.x, ROW - 3.0)
		var on: bool = job["name"] == _pick and job.get("from", "") == _from
		box(r, Color("4c5a40") if on else (Color(1, 1, 1, 0.1) if r.has_point(mouse) else Color(1, 1, 1, 0.045)), 4)
		draw_set_transform(Vector2.ZERO)
		if job.has("car"):
			_car(job, Rect2(r.position + Vector2(3, 2), Vector2(47, 35)), Bench.best_bind(player, job))
		else:
			Figure.icon(self, job["icon"], Rect2(r.position + Vector2(4, 2), Vector2(44, 35)))
		text(r.position + Vector2(54, 25), job["name"], 14, INK if job["no"] == "" else Color(1, 1, 1, 0.42), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60)
	if all.size() * ROW > LIST.size.y:
		var h := LIST.size.y * LIST.size.y / (all.size() * ROW)
		box(Rect2(LIST.end.x + 4, LIST.position.y + (LIST.size.y - h) * _scroll / (all.size() * ROW - LIST.size.y), 4, h), Color(1, 1, 1, 0.35), 2)


## 이 일을 마친 차의 모습: 새로 달거나 떼어 낸 것, 고른 색까지
func _car(job: Dictionary, r: Rect2, bind: String) -> void:
	var v: Vehicle = job["car"]
	if not is_instance_valid(v) or not Art.ready():
		return
	var way := 0                   # 앞과 옆구리가 함께 보이는 쪽
	var add: String = job["piece"]
	var was := [v.armor, v.paint, v.art, v.ink]
	v.armor = v.armor.duplicate()
	if add != "" and job.has("off"):
		v.armor.erase(Plating.PIECES[add]["slot"])
	elif add != "":
		v.armor[Plating.PIECES[add]["slot"]] = [add, 1.0]
	var coat := Paintwork.preview(v, job.get("coat", ""), bind)
	v.paint = coat[0]
	v.art = coat[1]
	v.ink = coat[2]
	var ids: Array = [["v_%s/%d" % [v.kind, way], Color.WHITE], ["v_%s/%dp" % [v.kind, way], Paintwork.color(v)]]
	ids.append_array(Paintwork.looks(v, way))
	for id: String in Plating.looks(v, way):
		ids.append([id, Color.WHITE])
	if Plating.on(v, "roof") == "gunmount":
		ids.append(["v_arm_%s/%d" % ["roofgun" if job.get("gun", not v.mg.is_empty()) else "roofring", way], Color.WHITE])
	v.armor = was[0]
	v.paint = was[1]
	v.art = was[2]
	v.ink = was[3]
	if not Art.has(ids[0][0]):
		return
	var body: Array = Art.at(ids[0][0])
	var k := minf(r.size.x / body[2].x, r.size.y / body[2].y) * 0.98
	var from: Vector2 = r.get_center() - body[2] * k * 0.5 + body[3] * k
	for one: Array in ids:
		if not Art.has(one[0]):
			continue
		var e: Array = Art.at(one[0])
		var sheet := Art.sheet_of(e)
		var full: Vector2 = sheet[0].get_size()
		var at := from
		if one[0].begins_with("v_arm_roof"):
			var m: Array = Roofgun.MOUNT[v.kind]
			at += Vector2(m[0] * 32.0, m[0] * 16.0 - m[1]) * k      # 앞 = 화면 오른쪽 아래
		draw_texture_rect_region(sheet[0], Rect2(at - e[3] * k, e[2] * k), Rect2((e[0] - Vector2(sheet[1], 0)) * full, e[1] * full), one[1])


func _draw_info() -> void:
	var job := picked()
	if job.is_empty():
		text(INFO.position + Vector2(4, 26), "왼쪽에서 할 일을 고른다", 14, DIM)
		return
	var bind := _bind if _bind != "" else Bench.best_bind(player, job)
	var at := INFO.position
	box(Rect2(at, Vector2(96, 82)), Color(1, 1, 1, 0.05), 5, LINE)
	if job.has("car"):
		_car(job, Rect2(at + Vector2(3, 3), Vector2(90, 76)), bind)
	else:
		Figure.icon(self, job["icon"], Rect2(at + Vector2(6, 5), Vector2(84, 72)))
	_wrap(at + Vector2(106, 18), job["name"], INFO.size.x - 108, Color("f0dfb4"))
	if job.has("from"):
		text(at + Vector2(106, 76), "지금 %d%%" % roundi(100.0 * minf(1.0, Bench.worn(player, job["from"]))), 14, DIM)
	var y := _wrap(at + Vector2(2, 104), job["note"], INFO.size.x - 4)
	# 드는 것: 가진 수가 모자라면 붉게
	y += 6.0
	var cost := Bench.cost_of(job, bind)
	for item: String in cost:
		var have := player.get_item(item)
		Figure.icon(self, item, Rect2(at.x, y - 4, 30, 24))
		text(Vector2(at.x + 38, y + 14), Gear.label(item), 14, INK, HORIZONTAL_ALIGNMENT_LEFT, 170)
		text(Vector2(at.x + 200, y + 14), "%d / %d" % [have, cost[item]], 14, Color("a8c878") if have >= cost[item] else Color("f0705a"), HORIZONTAL_ALIGNMENT_RIGHT, 90)
		y += 27.0
	for t: String in Bench.tools_of(job, bind):
		var ok := Bench.has_tool(player, t)
		text(Vector2(at.x + 2, y + 14), "연장: " + Bench.TOOLS[t]["name"], 14, INK)
		text(Vector2(at.x + 200, y + 14), "있다" if ok else "없다", 14, Color("a8c878") if ok else Color("f0705a"), HORIZONTAL_ALIGNMENT_RIGHT, 90)
		y += 23.0
	if job.get("bench", false):
		text(Vector2(at.x + 2, y + 14), "작업대에서 한다", 14, DIM if at_bench() else Color("f0705a"))
		y += 23.0
	# 붙이는 방법
	var binds: Array = job.get("binds", [])
	if not binds.is_empty():
		var wide := (INFO.size.x - 6.0 * (binds.size() - 1)) / binds.size()
		for i in binds.size():
			var b: String = binds[i]
			_button(Rect2(at.x + i * (wide + 6.0), INFO.end.y - 94, minf(wide, 92), 28), Bench.BINDS[b]["name"], func() -> void: _bind = b, b == bind)
		text(Vector2(at.x + 2, INFO.end.y - 48), Bench.BINDS[bind]["note"], 14, DIM)
	var r := Rect2(at.x, INFO.end.y - 36, INFO.size.x, 36)
	if player.working():
		box(r, Color(1, 1, 1, 0.06), 5, LINE)
		box(Rect2(r.position, Vector2(maxf(8.0, r.size.x * player.chore_progress()), r.size.y)), Color("5a6a4a"), 5)
		text(r.position + Vector2(0, 24), (_doing if _doing != "" else "하던 일") + "…", 15, INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		return
	var no := Bench.why_not(player, job, bind, at_bench())
	_button(r, no if no != "" else "만들기", make, no == "", no != "")
