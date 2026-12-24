class_name Lift
extends UiWindow
## 건물의 승강기. 문 앞에서 E로 부르면 잠시 뒤 와서 문이 열리고, 한 번 더 누르면 안에 타요.
## 안에서는 작은 창에 보이는 벽의 단추를 눌러 층을 골라요. 움직이는 동안에도 바깥은 그대로 흘러가요.
## 도착할 때 나는 "딩" 소리는 그 층의 좀비를 불러요. 쫓아오던 좀비는 계단으로 돌아서 따라와요.
## 어디에 승강기가 있는지는 interiors.gd의 lift_of가 정해요.

const WAIT := 0.9                 # 부르고 나서 적어도 이만큼은 기다려요
const PER_FLOOR := 0.45           # 한 층을 지나는 시간
const STAY := 7.0                 # 문이 열려 있는 시간
const NOISE_DING := 190.0
const STEEL := Color("8d9396")
const ART := 0.6                  # 안쪽 그림(840×660)을 줄이는 정도
const MID := Vector2(420, 330)

var world: WorldMap
var view: IsoView
var inside := false               # 안에 타고 있는지

var _state := ""                  # "" 조용함, "coming" 오는 중, "here" 문이 열려 있음, "ride" 움직이는 중
var _left := 0.0                  # 이 상태가 얼마나 남았는지
var _bid := -1
var _cabs := {}                   # 건물 자리 → 승강기가 서 있는 층
var _from := 0
var _to := 0
var _long := 1.0                  # 이번에 움직이는 데 걸리는 시간
var _doors := 1.0                 # 안에서 보이는 문이 열린 정도


func _ready() -> void:
	id = "lift"
	title = "승강기"
	home = Vector2(-84, 116)
	size = MID * 2.0 * ART + Vector2(0, BAR)
	closed.connect(step_out)
	visible = false


## 문 앞에서 E를 눌렀을 때
func press() -> void:
	var id := world.building_at(world.cell_of(player.position))
	if id < 0 or _state == "ride":
		return
	var b: Dictionary = world.buildings[id]
	if id != _bid:
		_reset()
		_bid = id
	if inside:
		step_out()
		return
	match _state:
		"":
			Sfx.play("ui", player.position)
			if not Interiors.lift_works(b):
				player.message.emit("단추를 눌러도 불이 안 들어와요")
				return
			_state = "coming"
			_left = WAIT + PER_FLOOR * absi(_cab(b) - world.floors.now)
			player.message.emit("단추에 불이 들어왔어요")
		"here":
			inside = true
			visible = true
			_doors = 1.0


## 승강기가 지금 몇 층에 있는지. 처음에는 아무 층에나 서 있어요
func _cab(b: Dictionary) -> int:
	var at := Vector2i(b["x"], b["y"])
	if not _cabs.has(at):
		_cabs[at] = Region._hash(at.x + 11, at.y + 5) % int(b["roof"])
	return _cabs[at]


## 타지 않고 내려요. 타고 있었으면 true
func step_out() -> bool:
	if not inside or _state == "ride":
		return false
	inside = false
	visible = false
	return true


func _reset() -> void:
	_state = ""
	_left = 0.0
	inside = false
	visible = false
	if view != null:
		view.lift_open = Vector2i(-1, -1)


func _process(delta: float) -> void:
	super(delta)
	if _state == "":
		return
	if _state == "ride":
		_left -= delta
		_doors = maxf(0.0, _doors - delta * 2.2)
		if player.dead:
			player.away = false
			_reset()
		elif _left <= 0.0:
			_arrive()
		return
	var here := world.cell_of(player.position)
	if not world.buildings.has(_bid) or world.building_at(here) != _bid or player.dead:
		_reset()
		return
	if inside and here != Interiors.lift_front(world.buildings[_bid]):
		step_out()
	_left -= delta
	if inside:
		_left = maxf(_left, 1.0)      # 안에 있으면 문이 닫히지 않아요
	if _left > 0.0:
		return
	if _state == "coming":
		_open_doors()
	else:
		Sfx.play("liftdoor", world.center_of(Interiors.lift_front(world.buildings[_bid])))
		_reset()


func _open_doors() -> void:
	var b: Dictionary = world.buildings[_bid]
	_cabs[Vector2i(b["x"], b["y"])] = world.floors.now
	_state = "here"
	_left = STAY
	view.lift_open = Interiors.lift_of(b)
	var at := world.center_of(Interiors.lift_front(b))
	Sfx.play("ding", at)
	Sfx.play("liftdoor", at)
	world.make_noise(at, NOISE_DING)


## k층 단추를 눌렀을 때
func choose(k: int) -> void:
	if not inside or _state != "here" or k < 0 or k >= int(world.buildings[_bid]["roof"]):
		return
	Sfx.play("ui")
	if k == world.floors.now:
		return
	_from = world.floors.now
	_to = k
	_long = WAIT + PER_FLOOR * absi(k - _from)
	_left = _long
	_state = "ride"
	view.lift_open = Vector2i(-1, -1)
	Sfx.play("liftdoor")
	# 쫓아오던 좀비는 내가 문 안으로 사라지자마자 계단으로 가요
	world.floors.pull(player.position, player.level, _long + Floors.STEP_TIME * absi(_to - _from))
	player.away = true


func _arrive() -> void:
	player.away = false
	var fl := world.floors
	var front := Interiors.lift_front(world.buildings[_bid])
	fl.go(_bid, _to)
	if not world.walkable(front, 0):
		# 그 층의 문 앞이 바리케이드 같은 것으로 막혀 있어요. 왔던 층으로 돌아가요.
		fl.go(_bid, _from)
		player.message.emit("문 앞이 막혀서 내릴 수 없어요")
	else:
		player.position = world.center_of(front)
		player.look = Vector2(front - Interiors.lift_of(world.buildings[_bid]))
	inside = false
	visible = false
	_open_doors()
	player.floor_changed.emit()


# ---------------------------------------------------------------- 안에서 보는 모습

## 단추에 적는 글자. 우리나라 건물은 4층을 F로 적는 곳이 많아요
static func label(k: int) -> String:
	return "F" if k == 3 else str(k + 1)


func _plate(n: int) -> Rect2:
	var cols := 2 if n <= 16 else 3
	var rows := ceili(float(n) / cols)
	return Rect2(MID.x + 222, MID.y - rows * 23.0 - 8, cols * 50 + 22, rows * 46 + 26)


func _button(k: int, n: int) -> Vector2:
	var p := _plate(n)
	var cols := 2 if n <= 16 else 3
	var rows := ceili(float(n) / cols)
	return p.position + Vector2(36 + (k % cols) * 50, 36 + (rows - 1 - k / cols) * 46)


## 창 안의 자리를 안쪽 그림의 자리로
func _inside(at: Vector2) -> Vector2:
	return (at - Vector2(0, BAR)) / ART


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT or not world.buildings.has(_bid):
		return
	var n := int(world.buildings[_bid]["roof"])
	for k in n:
		if _inside(event.position).distance_to(_button(k, n)) < 21.0:
			choose(k)


func _input(event: InputEvent) -> void:
	if inside and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
		choose(event.physical_keycode - KEY_1)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not world.buildings.has(_bid):
		return
	frame()
	draw_set_transform(Vector2(0, BAR), 0.0, Vector2.ONE * ART)
	var mid := MID
	var riding := _state == "ride"
	# 철판을 댄 벽
	var room := Rect2(mid - Vector2(420, 330), Vector2(840, 660))
	draw_rect(room, STEEL.darkened(0.45))
	for i in 7:
		var x := room.position.x + i * 120.0
		draw_polygon(PackedVector2Array([Vector2(x + 2, room.position.y), Vector2(x + 118, room.position.y), Vector2(x + 118, room.end.y), Vector2(x + 2, room.end.y)]),
			PackedColorArray([STEEL.darkened(0.2), STEEL.darkened(0.34), STEEL.darkened(0.58), STEEL.darkened(0.48)]))
	# 천장의 등과 바닥
	draw_rect(Rect2(room.position, Vector2(room.size.x, 26)), Color("d8dcd6"))
	draw_rect(Rect2(room.position + Vector2(0, 26), Vector2(room.size.x, 5)), STEEL.darkened(0.6))
	draw_rect(Rect2(room.position.x, room.end.y - 40, room.size.x, 40), Color("26282b"))
	# 문
	var door := Rect2(mid.x - 190, mid.y - 210, 380, 500)
	draw_rect(door.grow(10), STEEL.darkened(0.68))
	draw_rect(door, Color("0d1013"))
	draw_polygon(PackedVector2Array([door.position, Vector2(door.end.x, door.position.y), door.end, Vector2(door.position.x, door.end.y)]),
		PackedColorArray([Color("1c2126"), Color("1c2126"), Color("3b3a36"), Color("3b3a36")]))
	var shut := 190.0 * (1.0 - _doors * 0.94)
	for s in 2:
		var leaf := Rect2(door.position.x if s == 0 else door.end.x - shut, door.position.y, shut, door.size.y)
		draw_polygon(PackedVector2Array([leaf.position, Vector2(leaf.end.x, leaf.position.y), leaf.end, Vector2(leaf.position.x, leaf.end.y)]),
			PackedColorArray([STEEL.lightened(0.12), STEEL, STEEL.darkened(0.38), STEEL.darkened(0.28)]))
		draw_line(Vector2(leaf.end.x if s == 0 else leaf.position.x, leaf.position.y), Vector2(leaf.end.x if s == 0 else leaf.position.x, leaf.end.y), Color("1a1c1f"), 2.0)
	# 층 표시
	var at := world.floors.now
	if riding:
		at = roundi(lerpf(_from, _to, clampf(1.0 - (_left - 0.35) / maxf(0.1, _long - WAIT), 0.0, 1.0)))
	box(Rect2(mid.x - 70, mid.y - 282, 140, 54), Color("08090a"), 5, STEEL.darkened(0.5))
	text(Vector2(mid.x - 60, mid.y - 242), label(at), 38, Color("ff5a30"), HORIZONTAL_ALIGNMENT_CENTER, 90)
	if riding:
		var up := 1.0 if _to > _from else -1.0
		var c := Vector2(mid.x + 44, mid.y - 255 - fposmod(Time.get_ticks_msec() / 90.0, 8.0) * up + 4.0 * up)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 7 * up), c + Vector2(9, 7 * up), c + Vector2(0, -8 * up)]), Color("ff5a30"))
	# 단추
	var n := int(world.buildings[_bid]["roof"])
	box(_plate(n), STEEL.lightened(0.1), 8, STEEL.darkened(0.5))
	var mouse := _inside(get_local_mouse_position())
	for k in n:
		var p := _button(k, n)
		var lit := riding and k == _to
		draw_circle(p, 19.0, STEEL.darkened(0.55))
		draw_circle(p, 17.0, Color("fff0d8") if lit else (Color("eceff0") if p.distance_to(mouse) < 19.0 else Color("d4d8da")))
		draw_arc(p, 16.0, 0.0, TAU, 28, Color("ff7a2a") if lit else STEEL.darkened(0.2), 2.5)
		text(p + Vector2(-17, 7), label(k), 18, Color("c8501a") if lit else Color("26292c"), HORIZONTAL_ALIGNMENT_CENTER, 34)
