class_name Crosshair
extends Control
## 총을 겨누는 동안 마우스 커서 대신 보이는 조준점.
## 네 갈래가 벌어진 만큼이 탄이 퍼질 수 있는 폭이에요. 폭이 몸통보다 좁으면 거의 맞아요.
## 그래서 멀리 겨눌수록, 막 겨눴을수록, 걷거나 이어 쏠수록 벌어지고, 숨을 고르면 모여요.

const WIDE := 0.94                 # 게임 거리 1이 화면에서 차지하는 폭 (가장 넓게 보이는 쪽)
const LEAST := 3.0
const MOST := 170.0
const ARM := 11.0
const INK := Color(0.96, 0.95, 0.9, 0.92)
const EDGE := Color(0.0, 0.0, 0.0, 0.55)

var player: Player
var gap := 40.0                    # 지금 벌어진 폭 (화면 픽셀)
var _off := Vector2.ZERO           # 반동으로 들린 만큼
var _dim := false                  # 사거리 밖이거나 재장전 중


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	visible = false


func _exit_tree() -> void:
	_swap(false)


## 지금 조준점을 보여 줄 때인지
func wanted() -> bool:
	if player == null or not is_instance_valid(player) or player.dead or player.away:
		return false
	if player.vehicle != null:
		return player.manning and not player.vehicle.mg.is_empty()
	return player.aiming and player.throwing == "" and Gear.WEAPONS[player._attack_hand()]["gun"]


## 조준점이 보이는 동안에는 원래 커서를 숨겨요
func _swap(on: bool) -> void:
	if visible == on:
		return
	visible = on
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var on := wanted()
	var fresh := on and not visible
	_swap(on)
	if not on:
		return
	var to := aim_gap()
	gap = to if fresh else lerpf(gap, to, 1.0 - exp(-24.0 * delta))
	queue_redraw()


## 지금 겨눈 거리에서 탄이 퍼질 수 있는 폭 (화면 픽셀)
func aim_gap() -> float:
	_off = Vector2.ZERO
	_dim = false
	if player.vehicle != null:
		_dim = player.vehicle.mg_load > 0.0
		return 12.0
	var w := player.gun(player._attack_hand())
	var to := player.mark() - player.position
	var far := maxf(24.0, to.length())
	var scale_now := player.get_canvas_transform().get_scale().x
	_dim = far > float(w["range"]) or player.reload_t > 0.0
	# 반동으로 들린 총구는 겨눈 곳에서 벗어난 자리를 가리켜요
	_off = (player.world.iso(player.position + to.rotated(player.drift)) - player.world.iso(player.position + to)) * scale_now
	_off = _off.limit_length(MOST)
	return clampf(tan(minf(player.gun_spread(w), 1.2)) * far * WIDE * scale_now, LEAST, MOST)


func _draw() -> void:
	# 영상을 찍을 때는 마우스 대신 정해 둔 자리에
	var at := player.get_canvas_transform() * player.lens if player.lens.is_finite() else get_local_mouse_position()
	paint(at + _off)


func paint(at: Vector2) -> void:
	var ink := Color(INK, 0.4) if _dim else INK
	var edge := Color(EDGE, 0.25) if _dim else EDGE
	var pellets: bool = player.vehicle == null and int(player.gun(player._attack_hand())["pellets"]) > 1
	for pass_: Array in [[edge, 5.2, 1.2], [ink, 2.6, 0.0]]:
		for i in 4:
			var d := Vector2.from_angle(i * PI * 0.5)
			if pellets:
				# 산탄은 둥근 테로: 이 안에 고루 흩어져요
				draw_arc(at, gap + 3.0, i * PI * 0.5 + 0.3, (i + 1) * PI * 0.5 - 0.3, 14, pass_[0], pass_[1], true)
			else:
				draw_line(at + d * (gap + 2.0 - pass_[2]), at + d * (gap + 2.0 + ARM + pass_[2]), pass_[0], pass_[1], true)
		draw_circle(at, pass_[1] * 0.62, pass_[0])
