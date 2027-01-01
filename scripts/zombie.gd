class_name Zombie
extends Node2D
## 좀비. 평소엔 어슬렁거리다가, 소리를 들으면 확인하러 가고, 사람을 보면 쫓아와요.
## 종류가 셋이에요 (kind):
##   walker  보통 좀비. 울타리를 못 넘어요.
##   climber 기는 놈. 빠르고 약해요. 계단을 훨씬 빨리 오르고, 위층과 옥상의 사람도 멀리서 알아봐요.
##   listener 눈먼 놈. 나타난 지 한참 지난 뒤에야 보여요. 못 보는 대신 아주 작은 소리도 듣고 달려와요. 혀 차는 소리를 내요.
##   brute   덩치. 느리고 튼튼해요. 울타리와 바리케이드를 부수고 들어와요.
##   fat     부푼 놈. 느려요. 쓰러지면서 터지는데, 곁에 있으면 뒤집어써요.
##   soldier 군복을 입은 채 변한 놈. 방탄조끼와 철모 때문에 잘 안 쓰러져요.
##   half    허리 아래가 없는 놈. 시체처럼 엎드려 있다가 다가가면 기어 와요.
##   kid     물려서 변한 아이. 가볍고 빨라요. 쓰러진 자리에 한동안 누워 있다가 일어나요 (people.gd의 turned).
##   mother  갓난아이를 안은 채 변한 엄마. 아주 드물어요. 품의 아이가 울어서 다른 놈들을 불러요 (infants.gd).
##   giant   거인. 아주 드물어요. 걸을 때마다 땅이 울려요. 소리를 지르고 나면 곧장 달려와서 앞에 있는 것을 다 부숴요. 벽에 부딪히면 한동안 못 일어나요.
##   지하 연구소의 놈들(doctor부터 subject까지)은 strain.gd에 있어요.
## 위층이나 옥상에 있는 사람은 계단으로 쫓아와요 (floors.gd).

enum State { WANDER, INVESTIGATE, CHASE }
const RISING := 0.9             # 나자빠진 놈이 몸을 일으키기 시작하는 때 (남은 시간)

# 종류별 수치
const DEEP_SLEEP := 0.5            # 자는 놈은 소리를 이만큼만 멀리서 들어요
const BESIDE := 44.0               # 이 안에서 움직이면 깨요
const KINDS := {
	"walker": {"speed": 168.0, "health": 100.0, "damage": 12.0, "bash": 14.0, "size": 1.0, "push": 1.0},
	"climber": {"speed": 196.0, "health": 60.0, "damage": 9.0, "bash": 8.0, "size": 0.9, "push": 1.2},
	"listener": {"speed": 205.0, "health": 130.0, "damage": 22.0, "bash": 18.0, "size": 1.0, "push": 0.9},
	"brute": {"speed": 100.0, "health": 260.0, "damage": 25.0, "bash": 40.0, "size": 1.35, "push": 0.3},
	"fat": {"speed": 128.0, "health": 210.0, "damage": 14.0, "bash": 22.0, "size": 1.12, "push": 0.45},
	"soldier": {"speed": 160.0, "health": 130.0, "damage": 14.0, "bash": 16.0, "size": 1.0, "push": 0.8, "armor": 0.55},
	"half": {"speed": 58.0, "health": 55.0, "damage": 11.0, "bash": 4.0, "size": 0.9, "push": 1.0},
	"kid": {"speed": 186.0, "health": 45.0, "damage": 7.0, "bash": 5.0, "size": 0.72, "push": 1.4},
	"mother": {"speed": 128.0, "health": 90.0, "damage": 10.0, "bash": 9.0, "size": 1.0, "push": 1.0},
	"giant": {"speed": 118.0, "health": 1500.0, "damage": 46.0, "bash": 150.0, "size": 2.1, "push": 0.03},
	# 지하 연구소 (strain.gd)
	"doctor": {"speed": 164.0, "health": 95.0, "damage": 12.0, "bash": 12.0, "size": 1.0, "push": 1.0},
	"suit": {"speed": 124.0, "health": 150.0, "damage": 13.0, "bash": 14.0, "size": 1.05, "push": 0.8, "armor": 0.6},
	"spitter": {"speed": 142.0, "health": 120.0, "damage": 12.0, "bash": 12.0, "size": 1.0, "push": 0.9, "sight": 1.35},
	"screamer": {"speed": 176.0, "health": 85.0, "damage": 9.0, "bash": 8.0, "size": 1.0, "push": 1.2, "sight": 1.4},
	"glass": {"speed": 188.0, "health": 75.0, "damage": 18.0, "bash": 10.0, "size": 1.0, "push": 1.1},
	"patient": {"speed": 152.0, "health": 95.0, "damage": 13.0, "bash": 12.0, "size": 1.0, "push": 1.0, "numb": 0.6},
	"hunter": {"speed": 212.0, "health": 115.0, "damage": 20.0, "bash": 14.0, "size": 1.0, "push": 0.8, "sight": 1.5},
	"heavy": {"speed": 110.0, "health": 260.0, "damage": 23.0, "bash": 45.0, "size": 1.2, "push": 0.25, "armor": 0.32},
	"subject": {"speed": 114.0, "health": 2600.0, "damage": 44.0, "bash": 160.0, "size": 2.1, "push": 0.02, "armor": 0.85},
}

const RADIUS := 10.0
const SPEED_WANDER := 38.0
const SPEED_SHAMBLE := 105.0        # 안 뛰는 보통 좀비가 쫓아올 때 (플레이어 걷기 150보다 느려요)
const SPEED_INVESTIGATE := 80.0
const SIGHT_RANGE := 270.0          # 지상에 있는 사람을 보는 거리
const SIGHT_RANGE_ROOF := 150.0     # 보통 좀비는 지붕 위 사람을 가까이 있을 때만 알아봐요
const DOOR_PATIENCE := 26.0          # 소리만 들은 문은 이만큼 두드리다 안 부서지면 포기해요
const GRUDGE := [50.0, 110.0]        # 들어가는 것을 본 집이면 이만큼은 안 떠나요
const RALLY := 150.0                 # 두드리는 놈을 보고 이 안의 다른 놈들도 같은 문에 달라붙어요
const LOSE_TIME := 3.5              # 이만큼 못 보면 추격을 포기해요
const ATTACK_RANGE := 24.0
const ATTACK_WINDUP := 0.35         # 팔을 뻗고 나서 실제로 때리기까지
const ATTACK_COOLDOWN := 1.1
const BASH_INTERVAL := 0.9          # 바리케이드를 치는 간격
const BASH_NOISE := 170.0           # 치는 소리가 다른 좀비를 불러요
const NO_CELL := Vector2i(-1, -1)
const LURK := 135.0                 # 엎드린 놈이 고개를 드는 거리
const ROAR := 1.05                  # 거인이 소리를 지르고 달려들기까지
const RUSH := 1.25                  # 거인이 달려드는 시간
const RUSH_SPEED := 395.0
const ACTIVE_RANGE := 1700.0        # 플레이어에게서 이보다 멀면 가만히 있어요 (큰 지도에서 계산을 아끼려고)
const NIGHT_SIGHT := 0.7            # 밤에는 어두워서 덜 멀리 봐요
const LIGHT_SIGHT := 0.95           # 밤에 손전등이나 전조등을 켜면 더 멀리서 들켜요
const FOG_SIGHT := 0.6              # 안개가 자욱하면 이만큼만 봐요
const RAIN_SIGHT := 0.7            # 비나 눈이 퍼부으면 이만큼만 봐요
const NIGHT_HEARING := 1.3          # 대신 밤에는 소리에 더 예민해요
const PEOPLE_SIGHT := 190.0         # 주민이나 손님을 알아보는 거리

var world: WorldMap
var player: Player
var kind := "walker"
var runs := true                    # 보통 좀비가 뛰는 놈인지 (난이도의 '뛰는 좀비' 비율로 정해져요)

var state := State.WANDER
var target := Vector2.ZERO          # 지금 향하는 곳
var level := 0                      # 0 = 땅이나 지금 보는 층, 1부터 = 옥상, -1 = 안 보이는 다른 층
var floor_at := 0                   # 건물의 몇 층에 있는지 (floors.gd가 정해요)
var lift := 0.0                     # 화면에 보이는 높이
var _on_way := false                # 고속도로의 비탈이나 고가에 있는지
var attack_t := -1.0                # 0 이상이면 공격 동작 중
var bashing := false                # 바리케이드나 울타리를 치는 중
var max_health := 100.0
var health := 100.0
var salt := 0                       # 생김새를 고르는 숫자
var roar_t := -1.0                  # 0 이상이면 거인이 소리를 지르는 중
var tied := false                  # 침상에 묶인 채로 변했어요. 손이 닿는 데까지만 (bonds.gd)
var under := ""                    # 자는 데가 어디 밑인지: "snow" 눈, "water" 물 (storms.gd)
var dozing := false                # 쓰러져 자고 있어요. 바로 옆의 발소리나 큰 소리에 깨요 (stadium.gd)
var rise := 0.0                     # 물려서 쓰러진 뒤 다시 일어날 때까지 남은 시간
var rush_t := 0.0                   # 거인이 달려드는 남은 시간
var stun := 0.0                     # 맞거나 밀려서 비틀거리는 남은 시간
var hurt_flash := 0.0
var floored := 0.0                # 나자빠져서 못 일어나는 남은 시간 (melee.gd)
var pane_hurt := 0.0               # 창을 두드린 만큼 (panes.gd)
var fell_all := 0.0               # 나자빠진 때부터 다 일어날 때까지
var grip_t := -1.0                # 0 이상이면 사람을 붙들고 있은 시간 (grip.gd)
var slack := 0.0                  # 붙든 손이 풀린 정도. 1이면 놓쳐요
var snag_k := 0.45                 # 굼떠졌을 때의 빠르기
var snag_t := 0.0                 # 철조망 감은 무기에 맞아 굼떠져 있는 시간

# 지하 연구소의 놈들 (strain.gd)
var knack := 0.8                   # 재주를 다시 부릴 때까지
var wind := -1.0                   # 0 이상이면 재주를 부리려고 몸을 움츠리는 중
var leap_t := 0.0                  # 몸을 날리고 있는 남은 시간
var leap_all := 1.0
var leap_way := Vector2.ZERO
var twice := false                 # 한 번뿐인 일을 이미 했는지 (환자는 다시 일어나기, 실험체는 비명)
var shown := 0.0                   # 살이 비치는 놈이 또렷이 보이는 남은 시간
var chill := 0.0                   # 얼마나 얼었는지. 1이면 꽁꽁 얼었어요 (proto.gd)

# 그리기용 정보
var look := Vector2(0, 1)
var moving := false
var anim_phase := 0.0
var striding := false              # 성큼성큼 오는 중 (gait.gd)

var _stats: Dictionary = KINDS["walker"]
var _rng := RandomNumberGenerator.new()
var _cooldown := 0.0
var _lost := 0.0
var _repath := 0.0
var _waypoint := Vector2.ZERO
var _wait := 0.0
var _give_up := 0.0
var _door_tried := false
var _sure := false                 # 그 안에 사람이 있는 것을 알아요
var _siege := NO_CELL               # 부수려는 바리케이드 칸
var _bash := 0.0
var _trap_cd := 0.0
var _blocked := false               # 더 가까이 갈 길이 없음
var _climb_dur := 0.0
var _climb_from := Vector2.ZERO
var _climb_to := Vector2.ZERO
var _climb_level := 0
var _groan := 5.0
var _rush := 0.0                    # 눈먼 놈이 소리를 듣고 달려가는 남은 시간
var _rush_way := Vector2.ZERO
var _rush_cool := 3.0
var _foot := 0                      # 거인의 발걸음 (발이 땅에 닿을 때마다 울려요)
var _people_check := 0.0
var _people_cool := 0.0
var _prey: Node2D = null
static var _grid := {}              # 칸 → 거기 있는 좀비들 (서로 밀어낼 때 써요)
static var _grid_at := -1
static var _grid_world: WorldMap = null


func _ready() -> void:
	_rng.randomize()
	salt = _rng.randi() % 9973
	_build()
	max_health = _stats["health"]
	health = max_health
	add_to_group("zombies")
	world.noise.connect(_on_noise)
	target = position
	_waypoint = position
	_wait = _rng.randf_range(0.0, 2.0)


## 보통 좀비의 몸 (그림도 이대로 그려요): 마른 몸, 머리 긴 몸, 길쭉한 몸, 팔이 뜯긴 몸, 불에 탄 몸
const BODIES: Array[String] = ["zombie", "zombie2", "zombie", "ztall", "zarm", "zombie2", "zombie", "zombie2", "zarm", "ztall", "zombie", "zombie2", "zburn"]
## 몸마다 다른 점. speed, health, damage, push는 곱하고, reach는 팔이 닿는 거리, sight는 보는 거리, numb는 맞아도 덜 비틀거리는 정도
const BUILDS := {
	"ztall": {"reach": 1.45, "sight": 1.2, "damage": 0.9, "push": 1.15},
	"zarm": {"damage": 0.65, "push": 1.5, "speed": 1.06},
	"zburn": {"health": 1.35, "speed": 0.86, "sight": 0.7, "numb": 0.25},
}
## 맞으면 나자빠질 확률 (player.gd의 knock)
const KNOCK := {"brute": 0.38, "giant": 0.9, "fat": 0.2, "soldier": 0.06, "heavy": 0.3, "subject": 0.9, "hunter": 0.12}
var build := ""


func _build() -> void:
	_stats = KINDS[kind]
	build = BODIES[salt % BODIES.size()] if kind == "walker" else kind
	if BUILDS.has(build):
		_stats = _stats.duplicate()
		for k: String in BUILDS[build]:
			_stats[k] = float(_stats.get(k, 1.0)) * float(BUILDS[build][k])


func size() -> float:
	return _stats["size"]


## 팔이 닿는 거리
func arm() -> float:
	return ATTACK_RANGE * (float(_stats.get("reach", 1.0)) if not titan() else 1.75)


## 울타리와 바리케이드를 부수는 놈인지
func heavy() -> bool:
	return kind in ["brute", "heavy"] or titan()


## 집채만 한 놈인지: 안 넘어지고, 거의 안 밀려요
func titan() -> bool:
	return kind == "giant" or kind == "subject"


## 목소리의 높낮이. 몸집이 클수록 낮고, 같은 놈은 늘 같은 목소리예요
func throat() -> float:
	return {"brute": 0.74, "fat": 0.92, "giant": 0.5, "kid": 1.42, "mother": 1.28, "runner": 1.1, "subject": 0.55, "heavy": 0.8, "screamer": 1.35, "hunter": 1.15}.get(kind, 1.0) * (0.94 + 0.12 * float(salt % 7) / 6.0)


## 발을 끌며 걷는 소리. 가까이 있어야 들려요
func _shuffle(dist: float) -> void:
	var step := int(anim_phase / PI)
	if step == _foot:
		return
	_foot = step
	if dist < 330.0 and step % 2 == 0:
		Sfx.play("drag", position, -9.0 if state == State.CHASE else -12.0, _rng.randf_range(0.85, 1.15))


## 엎드려서 시체인 척하고 있는지. 막 물려 쓰러진 아이도 아직은 누워 있어요
func lurking() -> bool:
	return rise > 0.0 or dozing or kind == "half" and state == State.WANDER


## 사람을 쫓을 때의 속도
func chase_speed() -> float:
	# 계절에 따라 빨라지거나 굼떠져요.
	var k: float = WorldMap.SEASON_ZOMBIE_SPEED[world.season]
	if snag_t > 0.0:
		k *= snag_k                    # 살에 철조망이 걸렸거나 힘줄이 끊겼어요
	if kind == "walker" and not runs:
		return SPEED_SHAMBLE * k
	return _stats["speed"] * k


func _on_noise(pos: Vector2, radius: float) -> void:
	if position.distance_to(pos) > radius * 2.0 or world.kept_out(world.cell_of(pos)) and pos.distance_to(player.position) > 120.0:
		return                         # 기피제 너머에서 사람들이 내는 소리는 없는 셈 쳐요
	if dozing:
		if position.distance_to(pos) <= radius * DEEP_SLEEP:
			wake()
		return
	if kind == "listener":
		# 남들보다 두 배 멀리서 듣고, 듣자마자 그 자리로 뛰어들어요.
		if position.distance_to(pos) <= radius * 2.0:
			_rush = 6.0
			_lost = 0.0
			if state == State.CHASE:
				state = State.INVESTIGATE
			alert(pos)
		return
	if state == State.CHASE:
		# 놓치고 두리번거리는 놈은 다른 데서 난 큰 소리에 속아요.
		if _lost < 0.8 or radius < 300.0 or position.distance_to(pos) > radius:
			return
		state = State.INVESTIGATE
	if position.distance_to(pos) <= radius * lerpf(1.0, NIGHT_HEARING, world.darkness):
		alert(pos)


## 사람들이 사는 곳의 기피제 둘레 안에 들어와 있으면 코를 돌리고 나가요. 나가는 중이면 true
func _repelled(delta: float) -> bool:
	if not world.kept_out(world.cell_of(position)):
		_out = Vector2.INF
		return false
	if not _out.is_finite():
		var c := world.past_ward(world.cell_of(position))
		if c.x < 0:
			return false
		_out = world.center_of(c)
		_out_t = 0.0
		state = State.WANDER
	_out_t += delta
	_walk(delta, chase_speed(), _out, false)
	if _out_t > 9.0:                   # 담 안에 갇혔어요
		position = _out
	return true


## 그 자리에 설 수 있는지. 밖에서 기피제 둘레 안으로는 못 들어가요
func can_go(at: Vector2) -> bool:
	if not world.can_stand(at, RADIUS, level):
		return false
	return level > 0 or not world.kept_out(world.cell_of(at)) or world.kept_out(world.cell_of(position))


## 묶인 채로 당겨요. 가까이 온 사람 쪽으로 몸을 돌리고 으르렁거려요
func _tugging(delta: float) -> void:
	_groan -= delta
	if _groan <= 0.0:
		_groan = _rng.randf_range(3.0, 8.0)
		Sfx.play("groan", position, -5.0, throat(), salt)
	if position.distance_to(player.position) < 160.0:
		_face(player.position - position)


## 자다가 깨어나요. 몸을 일으키는 데 잠시 걸려요
func wake() -> void:
	if dozing:
		dozing = false
		rise = _rng.randf_range(0.5, 2.6)
		if under != "":
			Sfx.play("wade" if under == "water" else "step_snow", position, 0.0, 0.7)
			under = ""


## 쫓던 사람이 눈앞에서 집 안으로 숨었으면 그 집을 기억해요. 문 앞에서 돌아서지 않고 두드려요
func _recall() -> void:
	var cell := world.cell_of(player.position)
	_give_up = DOOR_PATIENCE
	if player.away or world.kept_out(cell) or target.distance_to(player.position) > 340.0 or not world.is_indoor(cell) and world.zone_of(cell) < 0:
		return
	_give_up = _rng.randf_range(GRUDGE[0], GRUDGE[1])
	target = player.position
	_sure = true
	_door_tried = false
	_blocked = false
	_repath = 0.0


## 이 지점을 확인하러 가게 해요 (소리를 들었을 때, 밤 습격으로 몰려올 때).
func alert(pos: Vector2) -> void:
	wake()
	if state == State.CHASE:
		return
	if _siege != NO_CELL and world.center_of(_siege).distance_to(pos) < 340.0:
		return                         # 벌써 그 집 문을 두드리는 중이에요
	if state != State.INVESTIGATE or target.distance_to(pos) > 60.0:
		_door_tried = false
		_sure = false
	state = State.INVESTIGATE
	_siege = NO_CELL
	target = pos
	_repath = 0.0
	_wait = 0.0
	_blocked = false


func _process(delta: float) -> void:
	moving = false
	bashing = false
	hurt_flash = maxf(0.0, hurt_flash - delta)
	snag_t = maxf(0.0, snag_t - delta)
	if snag_t <= 0.0:
		snag_k = 0.45
	_rush = maxf(0.0, _rush - delta)
	_over_cool = maxf(0.0, _over_cool - delta)
	shown = maxf(0.0, shown - delta)
	if chill > 0.0 and stun <= 0.0:
		chill = 0.0 if chill >= 1.0 else maxf(0.0, chill - 0.09 * delta)
	if player.dead:
		if player.turned == self:
			_wake_as(delta)
		return
	if position.distance_squared_to(player.position) > ACTIVE_RANGE * ACTIVE_RANGE:
		return
	if dozing:
		if player.level == level and player.moving and position.distance_squared_to(player.position) < BESIDE * BESIDE:
			wake()
		return
	if rise > 0.0:
		rise -= delta
		if rise <= 0.0:
			Sfx.play("groan", position, -4.0, throat(), salt)
			state = State.WANDER
			alert(player.position if position.distance_to(player.position) < 420.0 else position)
		return
	if grip_t >= 0.0 and Grip.hold(self, delta):
		return
	if floored > 0.0:
		floored -= delta
		return
	if stun > 0.0:
		stun -= delta
		return
	if tied:
		_tugging(delta)
		return
	if not over.is_empty():
		_cross(delta)
		return
	if level == 0 and floor_at == 0 and _repelled(delta):
		return

	var dist := position.distance_to(player.position)
	if lurking() and (dist > LURK or player.away or player.level != level or not world.sight_clear(position, player.position)):
		return
	if titan() and wind < 0.0 and _giant(delta, dist):
		return
	# 가까이 있는 좀비는 가끔 신음해요.
	_groan -= delta
	if _groan <= 0.0:
		_groan = _rng.randf_range(4.0, 11.0)
		if kind == "listener":
			_groan *= 0.45
			Sfx.play("click", position, -2.0)
		elif titan():
			Sfx.play("groan", position, 5.0, 0.5, 0)
		else:
			Sfx.play({"fat": "gurgle", "half": "wheeze", "spitter": "gurgle", "suit": "wheeze", "patient": "wheeze", "glass": "wheeze"}.get(kind, "groan"), position, -3.0, throat(), salt)
	# 같은 높이에 있어야 때릴 수 있어요.
	var same_level := player.level == level and absf(player.lift - lift) < 0.3 and not (player.vehicle != null and player.vehicle.below)
	var sees := _can_see(dist)
	if sees:
		if state != State.CHASE:
			Sfx.play("alert", position, 1.0, throat(), salt)
		state = State.CHASE
		target = player.position
		_lost = 0.0
		if world.kept_out(world.cell_of(player.position)):
			_longing += delta
			if _longing > LONGING + posmod(salt, 20):
				_longing = 0.0
				_bored = world.now + BORED
				_start_wander()
		else:
			_longing = 0.0
	elif state == State.CHASE:
		_lost += delta
		if _lost > LOSE_TIME:
			state = State.INVESTIGATE   # 마지막으로 본 곳까지 가 봐요
			_wait = 0.0
			_recall()

	if kind in Strain.KIN and Strain.act(self, delta, dist, sees):
		_shuffle(dist)
		return
	# 공격: 팔을 뻗은 뒤, 그때도 닿는 거리에 있으면 피해를 줘요.
	if attack_t >= 0.0:
		attack_t += delta
		if attack_t >= ATTACK_WINDUP:
			if dist < arm() + 10.0 and same_level and world.reach_clear(position, player.position, level):
				if Melee.parry(player, self):
					_cooldown = ATTACK_COOLDOWN
					return
				if Grip.seize(self):
					attack_t = -1.0
					return
				player.hurt(_stats["damage"], "", false, "zombie", self)
				if not player.sealed():
					player.knock(position, KNOCK.get(kind, 0.0))
				if kind in Strain.KIN:
					Strain.after_bite(self)
				Sfx.play("bite", position, -2.0)
			attack_t = -1.0
			_cooldown = ATTACK_COOLDOWN
		return
	_cooldown -= delta
	if state == State.CHASE and sees and same_level and dist < arm() and _cooldown <= 0.0 \
			and world.reach_clear(position, player.position, level):
		attack_t = 0.0
		Sfx.play("lunge", position, -3.0, throat())
		_face(player.position - position)
		return

	# 거인은 계단을 못 올라가요
	if titan() or kind == "half" or not _to_stairs(delta):
		if level > 0:
			_on_roof(delta, dist, same_level)
		else:
			_on_ground(delta, dist, same_level)
	_separate()
	_shuffle(dist)


## 조금 전까지 나였던 몸. 누워 있다가 일어나 비척비척 걸어가요
func _wake_as(delta: float) -> void:
	floored = maxf(0.0, floored - delta)
	if floored > 0.0:
		return
	if position.distance_to(target) < 20.0:
		target = position + Vector2.from_angle(_rng.randf() * TAU) * 260.0
	_walk(delta, SPEED_WANDER, target, false)
	player.position = position         # 눈은 아직 그 몸을 따라가요


## 사람이 다른 층에 있으면 계단(이나 그 건물의 문)으로 가요. 그러는 중이면 true
func _to_stairs(delta: float) -> bool:
	if state == State.WANDER or (state == State.INVESTIGATE and level == 0 and target.distance_to(player.position) > 260.0):
		return false
	var ramp := Highway.way_to(world, self, player)
	if ramp.is_finite():               # 고가로 오르내리는 비탈로 돌아가요
		_walk(delta, chase_speed(), ramp, true)
		_blocked = false
		return true
	var own := Loft.way_to(world, self, player)      # 내가 지은 집의 계단
	if own.is_finite():
		if position.distance_to(own) < 14.0:
			Loft.climb(self)
			return true
		_walk(delta, chase_speed(), own, true)
		if _blocked and level == 0:
			return false               # 집이 막혀 있으면 벽부터 두드려요
		if not _blocked:
			return true
	var stair := world.floors.way_to(self, player)
	if not stair.is_finite():
		return false
	if position.distance_to(stair) < 30.0:
		world.floors.climb(self, world.floors.climb_time(self, player))
		return true
	if _siege != NO_CELL and world.tile_at(_siege) == "d":
		_do_siege(delta)
		return true
	_siege = NO_CELL
	_walk(delta, chase_speed(), stair, true)
	if _blocked:
		_blocked = false
		_siege = world.door_toward(position, stair)
		if _siege == NO_CELL:
			return false   # 갈 길이 없어요
	return true


func _on_ground(delta: float, dist: float, same_level: bool) -> void:
	var speed := chase_speed()
	if not Sentry.spots.is_empty() and level == 0 and (dist > 90.0 or not same_level):      # 손 닿는 데서 쏘아 대는 것부터 두드려요
		var gun := Sentry.within(world, position)
		if gun.x >= 0:
			_pound(delta, world.center_of(gun), func() -> void: Sentry.hit(world, gun, _stats["bash"]))
			return
	# 플레이어를 쫓는 중이 아니거나, 쫓는데 닿을 길이 없으면 가까운 주민이나 손님을 노려요.
	if (state != State.CHASE or _blocked) and _hunt_people(delta):
		return
	match state:
		State.CHASE:
			# 길이 막혔는데 바로 옆이 닫힌 문이면 문을 두드려 부숴요.
			if _blocked and player.level == 0:
				var door := _adjacent_with(func(c: Vector2i) -> bool: return world.tile_at(c) == "d")
				if door != NO_CELL:
					_bash_at(delta, door)
					_repath = 0.0
					_blocked = world.tile_at(door) == "d"
					return
				if Panes.batter(self, delta):
					_repath = 0.0
					return
			# 덩치: 길이 막히면 옆의 울타리나 바리케이드를 부숴요.
			if heavy() and _blocked and player.level == 0:
				var wall := _adjacent_with(func(c: Vector2i) -> bool:
					return world.tile_at(c) == "B" or (world.parked.has(c) and world.can_bash(c)) or world.can_break_fence(c))
				if wall != NO_CELL:
					_bash_at(delta, wall)
					# 부서져서 길이 났는지 다시 확인해요.
					_repath = 0.0
					_blocked = not world.walkable(wall, 0)
					return
			# 망루 위에 있으면 밑동을 두드려요
			if player.level == 1 and level == 0 and world.tile_at(world.cell_of(player.position)) == "M" and position.distance_to(player.position) < 62.0:
				_bash_at(delta, world.cell_of(player.position))
				return
			_update_siege()
			if _siege != NO_CELL or _plank != Carpentry.NONE:
				_do_siege(delta)
			# 같은 높이의 사람에게는 팔 닿는 거리까지만 다가가요.
			elif not same_level or dist > arm() - 5.0:
				_walk(delta, speed, target, true)
			else:
				_face(player.position - position)
		State.INVESTIGATE when camp != NO_CELL:
			_assault(delta)
		State.INVESTIGATE:
			# 소리나 사람이 사라진 곳이 닫힌 문 뒤면, 한동안 그 문을 두드려요.
			if _siege != NO_CELL or _plank != Carpentry.NONE:
				_give_up -= delta
				if _siege != NO_CELL and not world.can_bash(_siege) or _plank != Carpentry.NONE and not world.built.has(_plank) or _give_up <= 0.0:
					_siege = NO_CELL
					_plank = Carpentry.NONE
					_blocked = false
					_repath = 0.0
				else:
					_do_siege(delta)
					return
			elif _blocked and not _door_tried:
				_door_tried = true
				_siege = world.door_toward(position, target)
				if not _sure or _give_up <= 0.0:
					_give_up = DOOR_PATIENCE
				elif _siege == NO_CELL:
					_update_siege()        # 문이 없으면 막아 둔 판자라도
				if _siege != NO_CELL or _plank != Carpentry.NONE:
					return
			if position.distance_to(target) < 28.0 or _blocked:
				_wait += delta
				if _wait > 1.8:
					_start_wander()
			if position.distance_to(target) >= 28.0:
				_walk(delta, chase_speed() if _rush > 0.0 else SPEED_INVESTIGATE, target, true)
		State.WANDER:
			if _wait > 0.0:
				_wait -= delta
			elif position.distance_to(target) < 20.0 or _blocked:
				_start_wander()
			else:
				_walk(delta, SPEED_WANDER, target, true)


## 플레이어를 쫓는 중이 아닐 때, 가까이 보이는 사람(주민, 손님, 약탈자)에게 다가가서 때려요.
## 때리는 중이면 true를 돌려줘요.
func _hunt_people(delta: float) -> bool:
	_people_cool -= delta
	_people_check -= delta
	if _people_check <= 0.0:
		_people_check = 0.4
		_prey = null
		var best := PEOPLE_SIGHT
		for group in ["customers", "residents", "raiders", "prey", "kids"]:
			for p: Node2D in get_tree().get_nodes_in_group(group):
				if p is Survivor and (p.duty == "expert" or p.perch > 0.0 or p.kid > 0 and not p.at_risk()) or world.kept_out(world.cell_of(p.position)):
					continue
				var d := p.position.distance_to(position) / float(p.get_meta("hush", 1.0))      # 숨죽인 사람은 잘 안 보여요 (wary.gd)
				if d < best and world.sight_clear(position, p.position):
					best = d
					_prey = p
	if _prey == null or not is_instance_valid(_prey) or _prey.is_queued_for_deletion():
		_prey = null
		return false
	if camp != NO_CELL and (_siege != NO_CELL or _plank != Carpentry.NONE) and not world.reach_clear(position, _prey.position):
		return false                   # 벽부터 부숴요
	var dist := _prey.position.distance_to(position)
	if dist < ATTACK_RANGE + 4.0 and world.reach_clear(position, _prey.position):
		_face(_prey.position - position)
		bashing = true
		if _people_cool <= 0.0:
			_people_cool = ATTACK_COOLDOWN
			_prey.call("bite" if _prey is Survivor and _prey.kid > 0 else "hurt", _stats["damage"])
			if _prey is Resident:
				_prey.nipped()
		return true
	if state == State.CHASE:
		# 플레이어에게 못 가니 대신 이쪽으로 가요.
		_walk(delta, chase_speed(), _prey.position, false)
		return true
	# 그쪽으로 확인하러 가요.
	if camp != NO_CELL:
		target = _prey.position
	else:
		alert(_prey.position)
	return false


## 옥상에 올라온 좀비. 사람이 같은 높이에 있으면 쫓아요 (널빤지 다리도 건너요). 내려간 사람은 _to_stairs가 쫓아요.
func _on_roof(delta: float, dist: float, same_level: bool) -> void:
	if _blocked and state == State.CHASE and level == 1 and not world.lofts.is_empty():
		var e := Loft.to_bash(self, player)
		if e != Loft.NONE:
			_pound(delta, Carpentry.middle(e), func() -> void: Loft.hit(world, e, _stats["bash"]))
			_repath -= delta
			if _repath <= 0.0 or not world.lofts.has(e):
				_blocked = false
				_repath = 0.0
			return
	if state == State.CHASE and player.level == level:
		if not same_level or dist > ATTACK_RANGE - 5.0:
			_walk(delta, chase_speed(), target, true)
		else:
			_face(player.position - position)
		return
	if _wait > 0.0:
		_wait -= delta
	elif _blocked or position.distance_to(target) < 20.0:
		_start_wander()
	else:
		_walk(delta, SPEED_WANDER if state == State.WANDER else SPEED_INVESTIGATE, target, true)


## 주변 네 칸 중 조건에 맞고 플레이어에게 가장 가까운 칸
func _adjacent_with(test: Callable) -> Vector2i:
	var here := world.cell_of(position)
	var best := NO_CELL
	var best_d := INF
	for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var c := here + dir
		if world.edge_of(here) > 0:
			var leaf := world.door_beside(here, dir)
			if leaf.x >= 0:
				c = leaf                    # 얇은 벽에 달린 문짝은 내가 선 칸의 것일 수도 있어요
			elif world.barred(here, dir):
				continue
		if not test.call(c):
			continue
		var d := world.center_of(c).distance_squared_to(player.position)
		if d < best_d:
			best_d = d
			best = c
	return best


## 몽둥이에 맞았을 때. 잠깐 비틀거리고 살짝 밀려나요. 체력이 다하면 쓰러져요.
func hurt(amount: float, from_pos: Vector2, alert_to_player: bool = true) -> void:
	dozing = false
	health -= amount * float(_stats.get("armor", 1.0))
	hurt_flash = 0.2
	get_tree().call_group("fx_view", "burst", position, lift, Color("7a1f1f") if kind != "kid" else Color("6b6358"), 7 if kind != "kid" else 3)
	if kind in Strain.KIN:
		Strain.on_hurt(self)
		if health <= 0.0 and Strain.not_yet(self):
			return
	if health <= 0.0:
		if has_meta("card"):
			player.home.main.trail.dropped(self)
		Sfx.play("zdie", position, 0.0 if kind != "kid" else -7.0, throat())
		if kind != "kid":
			Sfx.play("gore", position, -5.0)
		elif not has_meta("by_fort") and position.distance_to(player.position) < 500.0:
			player.vit.feel("guilt", 5.0, "작았다. 신발 끈이 두 번 묶여 있었다")
		get_tree().call_group("fx_view", "corpse", position, look, kind, salt, floored > RISING)
		if kind == "mother":
			get_tree().call_group("infants", "leave", self)
		if has_meta("cell"):
			get_tree().call_group("prisons", "on_down", self)
		if kind == "fat":
			_burst()
		elif kind in Strain.KIN:
			Strain.down(self)
		elif kind == "giant":
			Sfx.play("stomp", position, 6.0, 0.7)
			get_tree().call_group("fx_shake", "shake", 9.0)
		get_tree().call_group("bounty", "on_kill", position)
		get_tree().call_group("player", "on_zombie_down", position)
		get_tree().call_group("forts", "on_kill", position)
		get_tree().call_group("experts", "on_kill", position)
		queue_free()
		return
	push(from_pos, 14.0, 0.35)
	if not alert_to_player:
		return
	# 맞으면 누가 때렸는지 알아채요.
	state = State.CHASE
	target = player.position
	_lost = 0.0


## 부푼 몸이 터져요. 곁에 있으면 뒤집어써서 속이 뒤집혀요
func _burst() -> void:
	Sfx.play("gore", position, 4.0, 0.7)
	world.make_noise(position, 240.0)
	for i in 5:
		get_tree().call_group("fx_view", "stain", position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 52.0), _rng.randf_range(8.0, 17.0))
	get_tree().call_group("fx_view", "burst", position, lift, Color("5c5a24"), 26)
	get_tree().call_group("fx_view", "burst", position, lift, Color("6a1c1c"), 20)
	if player.position.distance_to(position) < 62.0 and player.level == level and player.vehicle == null:
		player.vit.stink(8, 34.0)
		player.vit.dirt = minf(100.0, player.vit.dirt + 45.0)


## 거인의 일: 발걸음, 소리 지르기, 달려들기. 여기서 다 했으면 true
func _giant(delta: float, dist: float) -> bool:
	var step := int(anim_phase / PI)
	if step != _foot:
		_foot = step
		Sfx.play("stomp", position, 3.0)
		if dist < 420.0:
			get_tree().call_group("fx_shake", "shake", lerpf(4.5, 0.6, dist / 420.0))
	_rush_cool -= delta
	if roar_t >= 0.0:
		roar_t += delta
		_face(player.position - position)
		if roar_t >= ROAR:
			roar_t = -1.0
			rush_t = RUSH
			_rush_way = (player.position - position).normalized()
		return true
	if rush_t > 0.0:
		_charge(delta)
		return true
	if state == State.CHASE and _rush_cool <= 0.0 and level == 0 and player.level == 0 and dist > 110.0 and dist < 340.0 \
			and world.sight_clear(position, player.position):
		roar_t = 0.0
		attack_t = -1.0
		_rush_cool = _rng.randf_range(7.0, 11.0)
		Sfx.play("roar", position, 5.0)
		world.make_noise(position, 620.0)
		get_tree().call_group("fx_shake", "shake", 5.0)
		return true
	return false


## 곧장 달려요. 방향을 못 바꿔서 옆으로 비키면 지나쳐요
func _charge(delta: float) -> void:
	rush_t -= delta
	moving = true
	striding = true
	anim_phase += Gait.turn(RUSH_SPEED * delta, Gait.REACH * Gait.LIMBS["giant"], delta)
	_face(_rush_way)
	var next := position + _rush_way * RUSH_SPEED * delta
	if player.level == level and player.position.distance_to(next) < 36.0 and absf(player.lift - lift) < 0.3:
		if player.vehicle != null:
			player.vehicle.damage(170.0, "side")      # 차째로 들이받아요
		player.hurt(_stats["damage"] * (1.2 if player.vehicle == null else 0.5), "", true, "zombie", self)
		if not player.sealed():
			player.knock(position, 1.0)
		get_tree().call_group("fx_shake", "shake", 10.0)
		rush_t = 0.0
		_cooldown = 1.6
		return
	# 앞에 선 다른 놈들도 치여요
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z != self and z.level == level and z.position.distance_squared_to(next) < 900.0:
			z.push(position, 46.0, 1.0)
	if can_go(next):
		position = next
		return
	var cell := world.cell_of(position + _rush_way * 34.0)
	Sfx.play("break", position, 4.0, 0.7)
	get_tree().call_group("fx_shake", "shake", 9.0)
	world.make_noise(position, 500.0)
	var wall := Carpentry.bump(world, next, _rush_way, 0.0, RADIUS + 4.0) if not world.built.is_empty() else Carpentry.NONE
	if wall != Carpentry.NONE or world.can_bash(cell) or world.can_break_fence(cell):
		if wall != Carpentry.NONE:
			Carpentry.hit(world, wall, 420.0)
		else:
			world.damage_barrier(cell, 420.0)  # 부수고 그대로 지나가요
		rush_t -= 0.25
		if world.can_stand(next, RADIUS, level):
			return
	rush_t = 0.0
	stun = 2.6                              # 단단한 벽에 부딪혀서 비틀거려요


## 방탄조끼와 철모를 뚫고 들어오는 비율
func armor() -> float:
	return float(_stats.get("armor", 1.0))


## 나자빠져요. 덩치와 부푼 놈은 금방 일어나고, 거인은 꿈쩍도 안 해요
func fell(seconds: float) -> void:
	if titan() or kind == "half" or tied or dozing or rise > 0.0 or health <= 0.0:
		return
	if floored <= 0.0:
		fell_all = 0.0
	floored = maxf(floored, maxf(1.5, seconds) * (0.5 if kind in ["brute", "fat", "heavy"] else 1.0))
	fell_all = maxf(fell_all, floored)
	attack_t = -1.0
	bashing = false
	Sfx.play("land", position, -4.0)


## 잠깐 굼떠져요. k = 그동안의 빠르기
func slow(seconds: float, k: float) -> void:
	snag_k = minf(snag_k, k) if snag_t > 0.0 else k
	snag_t = maxf(snag_t, seconds)


## from_pos 반대쪽으로 밀려나고 seconds 동안 비틀거려요. 덩치는 거의 안 밀려요.
func push(from_pos: Vector2, distance: float, seconds: float) -> void:
	if not over.is_empty() and over["t"] < over["need"] * 0.6:
		_drop_back(1.0)                # 담을 타던 놈은 도로 떨어져요
	var resist: float = _stats["push"]
	stun = maxf(stun, seconds * minf(1.0, resist) * float(_stats.get("numb", 1.0)))
	attack_t = -1.0
	var away := (position - from_pos).normalized()
	# 벽에 막히면 갈 수 있는 데까지만 밀려요.
	var steps := 6
	for i in steps:
		var next := position + away * distance * resist / steps
		if not can_go(next):
			break
		position = next


func _can_see(dist: float) -> bool:
	if player.ghost or player.vehicle != null and player.vehicle.below:
		return false                   # 다리 밑의 배는 위에서 안 보여요
	if world.kept_out(world.cell_of(player.position)):
		if world.now < _bored or level > 0 or player.level > 0:
			return false               # 연기는 막아 줄 뿐 숨겨 주지는 않아요. 둘레 밖에서 한참 기다리다가 지쳐야 가요
	if kind == "listener":
		# 숨소리가 들릴 만큼 가까워야 알아요. 가만히 서 있으면 코앞을 지나가기도 해요.
		return level == player.level and not player.away and dist < (52.0 if player.moving or player.vehicle != null else 21.0) and world.sight_clear(position, player.position)
	# 커튼을 친 차 안은 들여다보이지 않아요.
	if player.vehicle != null and player.vehicle.curtain and absf(player.vehicle.speed) < 5.0:
		return false
	var player_up := player.level >= 1 or player.lift > 0.3
	if level > 0:
		# 지붕 위에서는 탁 트여서 잘 보여요.
		return dist < SIGHT_RANGE
	if player_up:
		# 기는 놈은 낮은 지붕 위 사람도 멀리서 알아봐요.
		if kind == "climber":
			return dist < SIGHT_RANGE
		return dist < SIGHT_RANGE_ROOF
	var sight := SIGHT_RANGE * float(_stats.get("sight", 1.0)) * lerpf(1.0, LIGHT_SIGHT if player.has_light() else NIGHT_SIGHT, world.darkness) * lerpf(1.0, FOG_SIGHT, world.fog) * lerpf(1.0, RAIN_SIGHT, world.rain) * (0.6 if player.asleep else 1.0) * player.perk_f("seen_range", 1.0) * player.arm_f("seen", 1.0)
	sight *= player.vit.hidden()
	if player.vehicle != null and absf(player.vehicle.speed) < 5.0 and Plating.on(player.vehicle, "window") == "slits":
		sight *= 0.45                  # 틈만 남긴 창으로는 안이 잘 안 보여요
	return not player.away and dist < sight and world.sight_clear(position, player.position)


func _start_wander() -> void:
	state = State.WANDER
	_blocked = false
	_siege = NO_CELL
	_door_tried = false
	_sure = false
	_repath = 0.0
	_wait = _rng.randf_range(1.0, 3.5)
	if kind == "half":
		target = position
		return
	var cell := world.cell_of(position)
	for i in 12:
		var c := cell + Vector2i(_rng.randi_range(-5, 5), _rng.randi_range(-5, 5))
		if world.walkable(c, level) and (level > 0 or not world.kept_out(c)):
			target = world.center_of(c)
			return
	target = position


func _walk(delta: float, speed: float, goal: Vector2, track_block: bool) -> void:
	if level == 0:
		speed *= world.mire(position) * (1.0 - 0.3 * world.blizzard)
		if world.relief != null:
			speed *= world.relief.pace(position, goal - position)
	_repath -= delta
	if _repath <= 0.0:
		var next := world.crowd_step(position, goal, level, state != State.WANDER, true)
		if next == WorldMap.LATER:
			_repath = 0.03   # 다른 좀비들이 길을 찾는 중이에요. 가던 대로 가다가 다시 물어봐요
		else:
			_waypoint = next
			_repath = _rng.randf_range(0.2, 0.35)
			if track_block:
				_blocked = _waypoint.distance_to(position) < 3.0
	var to := _waypoint - position
	if level == 0 and not world.panes.is_empty() and Panes.cross(self, _waypoint):
		return
	if to.length() < 2.0:
		_repath = 0.0   # 중간 지점에 도착했으니 바로 다음 길을 찾아요
		return
	if level == 0 and not world.snares.is_empty():
		speed *= Snares.drag(world, position)
	var step := WorldMap.steer(self, to, delta) * minf(speed * Gait.hitch(self) * delta, to.length())
	var before := position
	if level == 0:
		step = world.skirt(position, step, RADIUS)
	if can_go(position + step):
		position += step
	else:
		if can_go(position + Vector2(step.x, 0)):
			position.x += step.x
		if can_go(position + Vector2(0, step.y)):
			position.y += step.y
	if world.deck_at(world.cell_of(position)) > 0 or _on_way:
		var up := Highway.tread(world, self)
		_on_way = world.deck_at(world.cell_of(position)) > 0
		lift = world.lift_of(level) + up
	# 덫을 밟으면 크게 다쳐요.
	_trap_cd -= delta
	if level == 0 and _trap_cd <= 0.0 and world.traps.has(world.cell_of(position)):
		_trap_cd = 1.0
		Sfx.play("trap", position)
		hurt(world.trigger_trap(world.cell_of(position)), position, false)
		stun = 0.6
	if level == 0 and not world.snares.is_empty():
		Snares.tread(world, self, before)
	if position != before:
		Gait.lurch(self, position - before, delta)


var _out := Vector2.INF            # 기피제 둘레에서 나가는 자리
var _out_t := 0.0
const LONGING := 30.0              # 기피제 둘레 안의 사람을 바라보며 이만큼은 서성여요
const BORED := 45.0                # 지치고 나면 이만큼은 다시 안 봐요
var _longing := 0.0
var _bored := 0.0
var _plank := Carpentry.NONE       # 두드리는 중인, 사람이 세운 벽 (carpentry.gd)

var camp := NO_CELL                 # 노리고 온 쉘터의 침상 (experts.gd)

## 두드려서 열 안전 구역: 쫓는 사람이 든 곳이나, 노리고 온 쉘터
func _shut_zone() -> int:
	if camp != NO_CELL and state != State.CHASE:
		for d: Vector2i in [Vector2i.ZERO, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
			if world.zone_of(camp + d) >= 0:
				return world.zone_of(camp + d)
		return -1
	return world.zone_of(world.cell_of(player.position))


## 쉘터로 몰려온 놈. 막혀 있으면 담을 부수고, 뚫렸으면 안으로 들어가요
func _assault(delta: float) -> void:
	_update_siege()
	if _siege != NO_CELL or _plank != Carpentry.NONE:
		_do_siege(delta)
		return
	if position.distance_to(target) < 40.0:
		if _prey == null and position.distance_to(world.center_of(camp)) < 90.0:
			camp = NO_CELL             # 아무도 없어요
			_start_wander()
			return
		target = world.center_of(camp)
	_walk(delta, chase_speed(), target, true)
	if _blocked and _shut_zone() < 0:
		_wait += delta
		if _wait > 14.0:
			camp = NO_CELL
			_start_wander()


## 쫓는 사람이 안전 구역 안에 있어서 닿을 수 없으면, 그 구역의 바리케이드를 노려요.
func _update_siege() -> void:
	var zone := _shut_zone()
	if _plank != Carpentry.NONE and (zone < 0 or not world.built.has(_plank)):
		_plank = Carpentry.NONE
		_blocked = false
		_repath = 0.0
	if _plank != Carpentry.NONE:
		return
	if _siege != NO_CELL:
		if not world.can_bash(_siege) or zone < 0:
			_siege = NO_CELL
			_blocked = false
			_repath = 0.0
		return
	if not _blocked or zone < 0:
		return
	var best_d := INF
	for cell: Vector2i in world.zone_barricades(zone):
		var d := position.distance_squared_to(world.center_of(cell))
		if d < best_d:
			best_d = d
			_siege = cell
	for e: Vector3i in world.zone_built(zone):
		var d := position.distance_squared_to(Carpentry.middle(e))
		if d < best_d and not Carpentry.leaf_cell(world.built[e]).x >= 0:
			best_d = d
			_siege = NO_CELL
			_plank = e
	# 마당에 둘린 담처럼 그 앞에 먼저 막아선 것이 있으면 그것부터
	if not world.built.is_empty() and (_plank != Carpentry.NONE or _siege != NO_CELL):
		var first := Carpentry.on_way(world, position, Carpentry.middle(_plank) if _plank != Carpentry.NONE else world.center_of(_siege))
		if first != Carpentry.NONE and first != _plank and not (_siege != NO_CELL and Carpentry.leaf_cell(world.built[first]) == _siege):
			_plank = first
			_siege = NO_CELL
	_repath = 0.0


func _do_siege(delta: float) -> void:
	var here := world.cell_of(position)
	if _plank != Carpentry.NONE:
		var two := Carpentry.sides(_plank)
		var home := _shut_zone()
		var out := two[0] if world.zone_of(two[0]) != home else two[1]
		if world.zone_of(two[0]) != home and world.zone_of(two[1]) != home and position.distance_squared_to(world.center_of(two[1])) < position.distance_squared_to(world.center_of(two[0])):
			out = two[1]               # 마당의 담이면 내가 있는 쪽으로
		if here != out and here != two[0] and here != two[1]:
			_walk(delta, chase_speed(), world.center_of(out), false)
			return
		if _climb_over(_plank):
			return
		_pound(delta, Carpentry.middle(_plank), func() -> void: Carpentry.hit(world, _plank, _stats["bash"]))
		return
	var gap := (here - _siege).abs()
	var by_door := WorldMap.DIRS.any(func(d: Vector2i) -> bool: return world.door_on(here, d) == _siege)
	if gap.x + gap.y != 1 and not by_door or gap.x + gap.y == 1 and world.barred(here, _siege - here) and not by_door:
		_walk(delta, chase_speed(), world.center_of(_siege), false)
		return
	if not world.built.is_empty():
		var e := Carpentry.door_at(world, _siege)
		if e != Carpentry.NONE and _climb_over(e):
			return
	_bash_at(delta, _siege)


# ---------------------------------------------------------------- 담 넘기

const CROWD := {"low": 3, "mid": 5}        # 이만큼 몰리면 서로 밟고 넘어와요
var over := {}                     # 넘고 있는 담: {"e", "t", "need", "from", "to", "tried"}
var _over_cool := 0.0

## 내가 세운 울타리나 담을 넘기 시작해요. 기는 놈은 혼자서도, 나머지는 떼로 몰려야 넘어요. 시작했으면 true
func _climb_over(e: Vector3i) -> bool:
	if _over_cool > 0.0 or not world.built.has(e) or not kind in ["climber", "runner", "walker", "hunter", "screamer"]:
		return false
	var piece: Dictionary = Carpentry.PIECES[world.built[e]["id"]]
	var how := "low" if piece.has("low") else ("mid" if piece.has("mid") else "")
	if how == "":
		return false
	_over_cool = _rng.randf_range(1.0, 3.0)
	if kind != "climber":
		var n := 0
		var here := world.cell_of(position)
		for y in range(-1, 2):
			for x in range(-1, 2):
				n += _grid.get(here + Vector2i(x, y), []).size() if _grid_world == world else 0
		if n < CROWD[how]:
			return false
	var two := Carpentry.sides(e)
	var here := world.cell_of(position)
	var to := two[1] if here == two[0] else two[0]
	if not here in two or not world.walkable(to, 0):
		return false
	over = {"e": e, "t": 0.0, "need": (0.9 if how == "low" else 1.7) * (0.7 if kind == "climber" else 1.3), "from": position, "to": world.center_of(to).lerp(position, 0.3), "tried": false}
	_face(over["to"] - position)
	Sfx.play("land", position, -8.0, 0.8)
	return true


func _cross(delta: float) -> void:
	if over.has("loft"):
		Loft.cross(self, delta)
		return
	over["t"] += delta
	moving = true
	anim_phase += delta * 5.0
	var k: float = over["t"] / over["need"]
	if k >= 0.45 and not over["tried"]:
		over["tried"] = true
		var b: Dictionary = world.built.get(over["e"], {})
		match b.get("top", ""):
			"wire":                    # 걸려서 도로 떨어져요
				Sfx.play("wire", position)
				Carpentry.fray(world, over["e"], 7.0)
				_drop_back(2.4)
				slow(4.0, 0.45)
				hurt(16.0, position, false)
				return
			"glass":
				Sfx.play("wire", position, 0.0, 1.3)
				Carpentry.fray(world, over["e"], 6.0)
				slow(5.0, 0.4)
				health -= 26.0
				hurt_flash = 0.2
				get_tree().call_group("fx_view", "burst", position, lift, Color("7a1f1f"), 8)
	var from: Vector2 = over["from"]
	position = from.lerp(over["to"], smoothstep(0.3, 0.9, k))
	lift = world.lift_of(level) + sin(clampf(k, 0.0, 1.0) * PI) * (0.75 if Carpentry.PIECES.get(world.built.get(over["e"], {}).get("id", ""), {}).has("mid") else 0.45)
	if k >= 1.0:
		over = {}
		lift = world.lift_of(level)
		_plank = Carpentry.NONE
		_siege = NO_CELL
		_blocked = false
		_repath = 0.0
		Sfx.play("land", position, -3.0)
		if health <= 0.0:
			hurt(1.0, position, false)


func _drop_back(seconds: float) -> void:
	position = over["from"]
	lift = world.lift_of(level)
	over = {}
	stun = maxf(stun, seconds)
	_over_cool = 5.0
	Sfx.play("land", position, -3.0)


## 바로 옆 칸의 바리케이드나 울타리를 쳐요.
func _bash_at(delta: float, cell: Vector2i) -> void:
	var k := Sector.leaf_of(world.edge_of(cell))
	_pound(delta, world.center_of(cell) + (Vector2(WorldMap.DIRS[k]) * WorldMap.TILE * 0.5 if k >= 0 else Vector2.ZERO), func() -> void:
		world.damage_barrier(cell, _stats["bash"])
		if not world.snares.is_empty():
			Snares.struck(world, self, cell))


func _pound(delta: float, at: Vector2, blow: Callable) -> void:
	bashing = true
	_face(at - position)
	_bash -= delta
	if _bash <= 0.0:
		_bash = BASH_INTERVAL
		world.make_noise(position, BASH_NOISE)
		Sfx.play("bash", position)
		_rally()
		blow.call()


## 옆에서 어슬렁거리던 놈들도 두드리는 쪽으로 몰려와 같은 문을 두드려요
func _rally() -> void:
	if level != 0 or _siege == NO_CELL or world.tile_at(_siege) != "d" or _grid_world != world:
		return
	var here := world.cell_of(position)
	for y in range(-3, 4):
		for x in range(-3, 4):
			for z: Zombie in _grid.get(here + Vector2i(x, y), []):
				if z == self or not is_instance_valid(z) or z.level != 0 or z.dozing or z.tied or z._siege != NO_CELL or z.state == State.CHASE or z.kind == "half" or z.titan() or z.position.distance_to(position) > RALLY:
					continue
				z.state = State.INVESTIGATE
				z.target = target
				z._siege = _siege
				z._sure = _sure
				z._give_up = maxf(_give_up, 12.0)


func _face(world_dir: Vector2) -> void:
	# 지도 방향 → 화면 방향
	look = Vector2(world_dir.x - world_dir.y, world_dir.x + world_dir.y)


## 같은 높이의 좀비끼리 겹치지 않게 살짝 밀어내요.
func _separate() -> void:
	var frame := Engine.get_process_frames()
	if frame != _grid_at or _grid_world != world:
		# 가까이 있는 놈만 보려고, 프레임마다 한 번 칸별로 나눠 둬요.
		_grid_at = frame
		_grid_world = world
		_grid.clear()
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			var c := world.cell_of(z.position)
			if _grid.has(c):
				_grid[c].append(z)
			else:
				_grid[c] = [z]
	var here := world.cell_of(position)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for other: Variant in _grid.get(here + Vector2i(dx, dy), []):
				if not is_instance_valid(other) or other == self or other.level != level:
					continue
				var off: Vector2 = position - other.position
				var d := off.length()
				if d > 0.01 and d < 18.0:
					var push_by := off / d * (18.0 - d) * 0.5
					if can_go(position + push_by):
						position += push_by
