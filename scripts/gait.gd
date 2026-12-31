class_name Gait
extends RefCounted
## 몸의 무게: 구워 둔 그림을 발을 축으로 기울이고 눌러서, 움직임이 뚝뚝 끊기지 않게 해요.
## 내딛을 때는 앞으로 쏠리고 멈출 때는 뒤로 버텨요. 총을 쏘면 어깨가 밀리고, 맞으면 움찔하고, 뛰어내리면 무릎이 꺾여요.

const PUSH := 0.00034             # 빠르기가 1초에 1픽셀 달라졌을 때 기우는 정도
const MOST := 0.11
const DUSTY := 120.0              # 이보다 빨리 뛰면 (화면의 1초) 발밑에서 먼지가 일어요
const SOFT := 7.0                 # 쏠린 몸이 돌아오는 빠르기
const BREATH := 0.0075
const LURCH := 0.045              # 저들이 걸을 때 좌우로 휘청이는 정도


## 이 사람을 그린 점들(from부터)에 무게를 실어요
static func weigh(v: IsoView, n: Node2D, m: IsoView.Mesh2, from: int) -> void:
	if m.pts.size() <= from or n.get("vehicle") != null or n.get("inside") == true:
		return
	var dt := clampf(v.get_process_delta_time(), 0.001, 0.05)
	var at := v._iso(n.position)
	var s: Array = n.get_meta("gait", [])
	if s.is_empty():
		s = [n.position, Vector2.ZERO, 0.0, 0.0, -9, 0]      # [지난 자리, 늦게 따라오는 빠르기, 지난 높이, 웅크림, 언제, 몇 번째 발]
		n.set_meta("gait", s)
	var frame := Engine.get_process_frames()
	var step := v._iso(n.position) - v._iso(s[0])
	if frame - int(s[4]) > 2 or step.length() > 60.0:
		step = Vector2.ZERO
		s[1] = Vector2.ZERO
	var go := step / dt
	s[1] = (s[1] as Vector2).lerp(go, 1.0 - exp(-SOFT * dt))
	s[0] = n.position
	s[4] = frame
	var lean := clampf((go.x - s[1].x) * PUSH, -MOST, MOST)
	var tall := 1.0 - clampf((s[1].y - go.y) * -PUSH * 0.35, -0.03, 0.03)
	# 뛰어내리면 무릎이 꺾였다가 펴져요
	var lift: float = n.lift if n.get("lift") != null else 0.0
	if s[2] > 0.22 and lift < 0.05:
		s[3] = 1.0
	s[2] = lift
	s[3] = move_toward(s[3], 0.0, dt * 4.5)
	tall -= 0.13 * s[3] * s[3]
	var look := v.yaw(n)
	# 맞으면 뒤로 움찔해요
	var hurt := clampf(float(n.get("hurt_flash")) / 0.2, 0.0, 1.0) if n.get("hurt_flash") != null else 0.0
	lean -= look.x * 0.085 * hurt * hurt
	tall -= 0.03 * hurt
	# 총을 쏘면 어깨가 밀려요
	var kick := v.kick_of(n)
	if kick > 0.0:
		lean -= look.x * 0.05 * kick
		tall += look.y * 0.016 * kick
	var ph: float = n.anim_phase if n.get("anim_phase") != null else 0.0
	if n is Zombie and go.length() > 6.0 and not n.runs:
		lean += LURCH * sin(ph + 0.6)
		tall += 0.014 * sin(ph * 2.0)
	# 뛰면 발밑에서 흙먼지가, 비가 오면 물이 튀어요
	var foot_ := int(ph / PI)
	if foot_ != s[5]:
		s[5] = foot_
		if go.length() > DUSTY and n is Player and n.sprinting and lift < 0.05 and n.level == 0 and v.world.roof_of(v.world.cell_of(n.position)) == 0:
			var wet := v.world.rain > 0.2
			v.dust(n.position, 3.0, Color(0.72, 0.80, 0.88, 0.7) if wet else Color(0.66, 0.60, 0.50, 0.55), 5 if wet else 3, 6.0)
	if go.length() < 6.0 and not n is Zombie:
		tall += BREATH * sin(v._time * 2.1 + float(n.get_instance_id() % 31))
	if absf(lean) < 0.004 and absf(tall - 1.0) < 0.002:
		return
	var foot := at - Vector2(0, lift * WorldMap.LOW_H)
	var bend := Transform2D(Vector2(1, 0), Vector2(-lean, tall), Vector2.ZERO)
	bend.origin = foot - bend * foot
	var body := bend * m.pts.slice(from)
	m.pts.resize(from)
	m.pts.append_array(body)
