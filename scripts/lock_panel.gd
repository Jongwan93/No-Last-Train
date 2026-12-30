class_name LockPanel
extends UiWindow
## 자물쇠 따는 창. 마우스를 좌우로 움직여 철사의 각도를 잡고, 왼쪽 버튼을 누르고 있으면 자물쇠를 돌려요.
## 각도가 맞을수록 많이 돌아가고, 안 맞는 채로 계속 힘을 주면 철사가 부러져요. 소리와 떨림으로 짐작해야 해요.

const TOLERANCE: Array[float] = [11.0, 7.5, 4.5]   # 자물쇠 등급마다 봐주는 각도
const SLACK := 34.0               # 이만큼 벗어나면 꿈쩍도 안 해요
const STRAIN := 0.75              # 막힌 채로 이만큼(초) 힘을 주면 부러져요

var locks: Locks
var cell := Vector2i(-1, -1)
var car: Vehicle = null
var open := false
var angle := 0.0                  # 철사 각도 -80 ~ 80
var turn := 0.0                   # 자물쇠가 돌아간 정도 0 ~ 90
var holding := false
var sweet := 0.0                  # 열리는 각도
var _strain := 0.0
var _grade := 0
var _start := Vector2.ZERO
var _tick := 0.0
var by_hand := true               # 자동 시험에서는 false로 두고 angle과 holding을 직접 넣어요


func _ready() -> void:
	id = "lock"
	title = "자물쇠"
	home = Vector2(INF, 150)
	size = Vector2(300, 300)
	visible = false
	closed.connect(shut)


func begin(at: Vector2i, v: Vehicle) -> void:
	cell = at
	car = v
	_grade = 1 if v != null else locks.info(at)[1]
	sweet = randf_range(-70.0, 70.0)
	turn = 0.0
	_strain = 0.0
	_start = player.position
	open = true
	visible = true


func shut() -> void:
	open = false
	visible = false
	holding = false


func tolerance() -> float:
	return TOLERANCE[_grade] + minf(5.0, player.level_of("engineer") * 0.8) + player.perk_f("pick", 0.0)


## 지금 각도에서 돌아갈 수 있는 데까지
func limit() -> float:
	return 90.0 * clampf(1.0 - (absf(angle - sweet) - tolerance()) / SLACK, 0.0, 1.0)


func _process(delta: float) -> void:
	super(delta)
	if not open:
		return
	if player.dead or player.position.distance_to(_start) > 12.0 or (car != null and not is_instance_valid(car)):
		shut()
		return
	if by_hand:
		var m := get_local_mouse_position()
		if Rect2(Vector2(0, BAR), size - Vector2(0, BAR)).has_point(m):
			holding = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			if not holding:
				angle = clampf((m.x / size.x - 0.5) * 200.0, -80.0, 80.0)
		else:
			holding = false
	work(delta)


func work(delta: float) -> void:
	if not holding:
		turn = maxf(0.0, turn - 260.0 * delta)
		_strain = maxf(0.0, _strain - delta)
		return
	var most := limit()
	_tick -= delta
	if turn < most:
		turn = minf(most, turn + 130.0 * delta)
		if _tick <= 0.0:
			_tick = 0.16
			Sfx.play("tick", player.position, -6.0)
	if turn >= 89.5:
		_done()
	elif turn >= most - 0.1:
		_strain += delta
		if _tick <= 0.0:
			_tick = 0.1
			Sfx.play("tick", player.position, -2.0, 0.7)
		if _strain > STRAIN:
			_snap()


func _snap() -> void:
	_strain = 0.0
	turn = 0.0
	holding = false
	Sfx.play("snap", player.position)
	world_noise(70.0)
	player.add_item("pick", -1)
	if player.stuff.get("pick", 0) <= 0:
		player.message.emit("마지막 철사가 부러졌다")
		shut()
	else:
		player.message.emit("철사가 부러졌다")


func _done() -> void:
	shut()
	Sfx.play("door", player.position, -4.0)
	world_noise(50.0)
	player.gain_tree_xp("engineer", 10.0 + 6.0 * _grade)
	if car != null:
		car.used = true
		player.message.emit("딸깍, 차 문이 열렸다")
	else:
		locks.unlock(cell, false)
		player.message.emit("딸깍, 자물쇠가 풀렸다")


func world_noise(r: float) -> void:
	player.world.make_noise(player.position, r)


func _draw() -> void:
	frame()
	var c := Vector2(size.x * 0.5, 170.0)
	var shake := Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6)) if holding and turn >= limit() - 0.1 and turn < 89.0 else Vector2.ZERO
	c += shake
	draw_circle(c, 86.0, Color("4a4d50"))
	draw_circle(c, 82.0, Color("8d8a80"))
	draw_circle(c, 62.0, Color("6a675e"))
	# 돌아가는 속통과 열쇠 구멍
	var a := deg_to_rad(turn)
	draw_circle(c, 58.0, Color("b59a5a"))
	draw_arc(c, 57.0, 0.0, TAU, 40, Color("6f5d34"), 2.0, true)
	var along := Vector2.DOWN.rotated(a)
	var side := along.orthogonal()
	draw_circle(c - along * 8.0, 11.0, Color("17150f"))
	draw_colored_polygon(PackedVector2Array([c - side * 5.0, c + side * 5.0, c + along * 34.0 + side * 7.0, c + along * 34.0 - side * 7.0]), Color("17150f"))
	# 철사
	var way := Vector2.UP.rotated(deg_to_rad(angle))
	draw_line(c - along * 4.0, c + way * 128.0, Color("22252a"), 5.0, true)
	draw_line(c - along * 4.0, c + way * 128.0, Color("c8ccd0"), 2.6, true)
	# 돌리개
	draw_line(c + along * 24.0, c + along * 24.0 + side * 92.0, Color("9aa0a6"), 4.0, true)
	text(Vector2(0, size.y - 16), "철사 따개 %d개" % player.stuff.get("pick", 0), 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, size.x)
