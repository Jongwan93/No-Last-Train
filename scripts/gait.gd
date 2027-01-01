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

## 걸음: 그림 한 바퀴(두 걸음)에 몸이 나아가는 길이 (미터). 그림을 다시 구워 보폭이 달라지면 여기만 고쳐요 (tools/art/bake_people.gd의 _pose).
## 걸음의 진행도(anim_phase)는 늘 실제로 나아간 거리에서 나와요. 그래야 디딘 발이 땅에서 미끄러지지 않아요
const GROUND := 0.02694           # 게임의 1픽셀이 땅 위의 몇 미터인지 (사람 그림은 1미터가 화면의 35픽셀)
const WALK := 1.9
const RUN := 3.0
const LEGS := [1.38, 1.1, 0.73, 1.1]      # 겨눈 채 걷는 다리: 앞뒤, 비스듬히, 옆, 비스듬히
const SHAMBLE := 0.89             # 저들이 어슬렁거릴 때
const REACH := 1.9                # 저들이 성큼성큼 올 때
const CRAWL := 1.15               # 두 팔로 몸을 끌 때
const QUICK := 2.8                # 1초에 이 바퀴보다 빨리 발을 놀리지는 못해요
const TROT := 170.0               # 이보다 빨리 가면 뛰는 걸음이에요 (픽셀/초. 몸집에 비례해요)
const STRIDE := 58.0              # 저들이 이보다 빨리 가면 성큼성큼 걸어요
const HITCH := 0.35               # 절뚝이는 걸음이 한 걸음마다 빨라졌다 느려지는 정도
const LIMBS := {"kid": 0.61, "brute": 1.36, "giant": 1.79, "subject": 2.0, "heavy": 1.08, "climber": 0.94, "listener": 1.04, "screamer": 1.14, "ztall": 1.3}


## d 픽셀을 나아가는 동안 걸음이 얼마나 진행되는지 (TAU = 두 걸음)
static func turn(d: float, metres: float, delta: float) -> float:
	return TAU * minf(d * GROUND / metres, QUICK * delta)


## 사람의 한 걸음. way = 실제로 나아간 만큼. 빠르면 뛰는 그림으로 바꾸고, 몸은 나아가는 쪽을 봐요
static func step(n: Node2D, way: Vector2, delta: float, size := 1.0) -> void:
	var d := way.length()
	if d <= 0.0:
		return
	n.moving = true
	n.running = d > delta * TROT * size * (0.88 if n.running else 1.0)
	n.anim_phase += turn(d, (RUN if n.running else WALK) * size, delta)
	if d > 12.0 * delta:              # 밀려서 조금 움직인 것만으로는 돌아서지 않아요
		n.look = Vector2(way.x - way.y, way.x + way.y)


## 저들의 한 걸음
static func lurch(z: Zombie, way: Vector2, delta: float) -> void:
	var d := way.length()
	var limb: float = LIMBS.get(z.build, 1.0)
	z.moving = true
	z.striding = d > delta * STRIDE * sqrt(limb) * (0.85 if z.striding else 1.0)
	z.anim_phase += turn(d, CRAWL if z.kind == "half" else (REACH if z.striding else SHAMBLE) * limb, delta)
	z.look = Vector2(way.x - way.y, way.x + way.y)


## 절뚝이는 놈은 고르게 나아가지 않아요. 발을 딛고 몸을 넘길 때 쏠리고, 두 발이 다 닿으면 멈칫해요 (평균은 그대로예요)
static func hitch(z: Zombie) -> float:
	return 1.0 if z.striding or z.kind == "half" else (1.0 - HITCH * cos(z.anim_phase * 2.0)) / sqrt(1.0 - HITCH * HITCH)


## 몸이 아직 안 돌아간 쪽으로는 천천히 가요. 등 뒤로 미끄러지지 않아요
static func swing(n: Node2D, dir: Vector2) -> float:
	if dir == Vector2.ZERO or not n.has_meta("yaw"):
		return 1.0
	return clampf(1.3 - 0.5 * absf(angle_difference(n.get_meta("yaw"), Vector2(dir.x - dir.y, dir.x + dir.y).angle())), 0.45, 1.0)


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
	if n is Zombie and go.length() <= 6.0 and n.attack_t < 0.0 and n.grip_t < 0.0 and n.floored <= 0.0 and not n.dozing and n.rise <= 0.0:
		lean += 0.035 * sin(v._time * 1.9 + float(n.salt % 29))      # 가만히 서 있을 때도 몸이 흔들려요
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
