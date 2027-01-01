class_name Sleep
extends Node
## 잠자기. 침대나 소파, 빈 침상에 누우면 눈이 감기고 시간이 빨리 흘러요 (world.rush).
## 빨리 흐르는 것은 시계와 날씨, 몸, 거점의 기계뿐이에요. 좀비는 제 빠르기로 움직여요.
## 가까이에서 소리가 나거나 좀비가 다가오면 시간이 다시 천천히 흐르고, 코앞에 오면 깨요.
## 밤에는 날이 밝을 때까지, 낮에는 피로가 풀릴 때까지 자요. 낮에 시끄럽게 굴었으면 밤손님이 찾아와서 깨워요.

## 누울 수 있는 가구 → 잠이 편한 정도
const BEDS := {"bed": 1.0, "hotelbed": 1.15, "medbed": 0.9, "curtainbed": 0.9, "sofa": 0.75, "neonsofa": 0.7, "vipsofa": 0.75, "loungesofa": 0.6}
const COT := 0.85                 # 거점의 침상
const REST_TIME := 2700.0         # 쓰러질 듯 졸린 사람이 개운해지기까지 자는 시간 (게임 안의 초. 밤 하나가 3600초)
const RUSH := 230.0               # 푹 잠들었을 때 시간이 흐르는 빠르기 (밤새 자면 16초쯤)
const CLOSE_TIME := 1.3           # 눈이 감기는 데 걸리는 시간
const ENOUGH := 22.0              # 이보다 개운하면 낮에는 잠이 안 와요
const NEAR := 210.0               # 깨어 있는 좀비가 이 안에 오면 깨요
const STIR := 760.0               # 이 안에서 좀비가 뭔가를 쫓고 있으면 푹 잠들지 못해요
const STIR_MAX := 25.0            # 그렇게 뒤척이다가 이만큼 지나면 깨요 (초)
const FOUND := 0.55               # 소음이 가득 찼을 때 밤 무리 하나가 나를 찾아낼 확률
const SHUT := 0.4                 # 문을 닫고 자도 이만큼은 찾아와요. 낮에 시끄러웠을수록 더
const PROWL := 0.05               # 문이 열린 곳에서 자면, 둘레의 좀비 한 마리가 한 시간 안에 들어올 확률

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var lids := 0.0                   # 눈꺼풀이 감긴 정도 (0~1). mood.gd가 그려요

var _soft := 1.0                  # 누운 자리가 편한 정도
var _deep := 0.0                  # 잠든 지 얼마나 됐는지 (초)
var _stir := 0.0
var _hp := 0.0
var _since := 0.0                 # 잠든 시각
var _hour := 0.0                  # 문 열린 곳에서 다음에 운을 시험할 때까지 남은 시간
var _nod := 12.0                  # 다음에 깜빡 졸 때까지
var _nodding := 0.0


func _ready() -> void:
	world.noise.connect(_on_noise)
	player.woken.connect(wake)


## 누워요. 못 자면 그 까닭을 돌려줘요.
## soft > 0 이면 차 안에서 눕는 거예요 (garage.gd)
func lie_down(bed: Vector2i, soft: float = 0.0) -> String:
	if player.dead or player.asleep or player.is_busy() or (player.vehicle != null) != (soft > 0.0) or player.boarding.busy(player):
		return ""
	if player.bleeding() > 0.02:
		return "피가 나서 잘 수가 없다"
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if z.state == Zombie.State.CHASE and d < STIR or d < NEAR and z.state != Zombie.State.WANDER:
			return "가슴이 뛰어서 잠이 안 온다. 근처에 뭔가 있다"
	if player.hunger > 92.0:
		return "배가 고파서 잠이 안 온다"
	if player.tired < ENOUGH and not cycle.is_night:
		return "아직 안 졸리다"
	_soft = soft if soft > 0.0 else float(BEDS.get(world.furniture.get(bed, {}).get("type", ""), Woods.TENT if world.facilities.get(bed, {}).get("type", "") == "I" else COT))
	_soft *= 1.0 + 0.35 * Decor.cozy(world, world.cell_of(player.position)) if soft <= 0.0 else 1.0
	player.asleep = true
	player.lying = world.center_of(bed) if soft <= 0.0 else player.position
	player.building = false
	player.reading = ""
	_deep = 0.0
	_stir = 0.0
	_hp = player.health
	_since = world.now
	_hour = 360.0
	main.close_menus()
	Sfx.play("step", null, -10.0)
	return ""


## 일어나요. why = 화면에 띄울 말 (비우면 조용히)
func wake(why: String) -> void:
	if not player.asleep:
		return
	player.asleep = false
	world.rush = 1.0
	if world.now - _since > 300.0:
		main.goals.finish("sleep")
	if why != "":
		main.hud.show_message(why, 3.0)


## 밤 무리가 자고 있는 나를 못 찾고 지나가는지. 조용히 지낸 날일수록 그냥 지나가요. 찾아냈으면 깨요.
func passes_by() -> bool:
	if not player.asleep:
		return false
	if randf() >= cycle.heat / 100.0 * FOUND:
		return true
	wake("")
	return false


## 가까이에서 나는 소리에 깨요. 늘 돌아가는 발전기 소리에는 안 깨요.
func _on_noise(pos: Vector2, radius: float) -> void:
	if not player.asleep or _deep < 0.5 or pos.distance_to(player.position) > radius * 1.5:
		return
	if world.facilities.get(world.cell_of(pos), {}).get("type", "") in ["G", "Q"]:
		return
	var knock := get_tree().get_nodes_in_group("zombies").any(func(z: Zombie) -> bool: return z.bashing and z.position.distance_to(pos) < 20.0)
	wake("문 두드리는 소리에 잠이 깼다" if knock else "무슨 소리에 잠이 깼다")


func _process(delta: float) -> void:
	if not player.asleep:
		world.rush = 1.0
		lids = move_toward(lids, _drowse(delta), delta * (1.6 if lids > 0.5 else 3.0))
		return
	_deep += delta
	lids = move_toward(lids, 1.0, delta / CLOSE_TIME)
	if player.dead:
		wake("")
		return
	if player.health < _hp - 0.5:
		wake("아악!")
		return
	_hp = player.health
	# 다가오는 좀비가 있으면 시간이 제 빠르기로 흘러요.
	var stirred := false
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.state == Zombie.State.WANDER:
			continue
		var d := z.position.distance_to(player.position)
		if d < NEAR:
			wake("코앞에서 신음 소리가 난다")
			return
		stirred = stirred or d < STIR
	if stirred:
		_stir += delta
		world.rush = 1.0
		if _stir > STIR_MAX:
			wake("뒤척이다가 깼다")
		return
	_stir = maxf(0.0, _stir - delta)
	world.rush = 1.0 + (RUSH - 1.0) * smoothstep(CLOSE_TIME, CLOSE_TIME + 2.0, _deep)
	if _deep < CLOSE_TIME:
		return
	var passed := delta * world.rush
	player.tired = maxf(0.0, player.tired - 100.0 / REST_TIME * _soft * (0.7 if player.wet > 40.0 else 1.0) * passed)
	if player.hunger > 97.0:
		wake("배가 고파서 깼다")
		return
	_prowl(passed)
	# 밤에는 날이 밝을 때까지, 낮에는 피로가 풀릴 때까지 자요.
	if world.darkness < 0.5 and not cycle.is_night and (player.tired <= 0.0 or world.now - _since > 200.0 and cycle.clock < 200.0 and player.tired < 30.0):
		if player.tired < 5.0:
			player.vit.rested()
		var snug := Decor.cozy(world, world.cell_of(player.position))
		if player.tired < 5.0 and snug >= 0.5:
			player.vit.cheer(10.0 * snug)
		wake("오랜만에 집에서 잔 것 같다" if player.tired < 5.0 and snug >= 0.5 else ("푹 잤다" if player.tired < 5.0 else "날이 밝았다"))


## 자는 곳이 얼마나 드러나 있는지 (0 ~ 1). 문을 닫아도 문일 뿐이에요. 기피제를 피운 데와 사람들이 지키는 곳만 마음을 놓아요
func exposed() -> float:
	if not player.in_safe_zone:
		return 1.0
	var cell := world.cell_of(player.position)
	if player.level != 0 or world.kept_out(cell) or world.is_settlement(cell) or world.zone_of(cell) >= WorldMap.WARD:
		return 0.0
	return SHUT * lerpf(0.5, 1.4, cycle.heat / 100.0)


## 자는 동안 떠돌던 좀비가 찾아와요. 문이 열려 있으면 그냥 들어오고, 닫혀 있으면 두드려요.
func _prowl(passed: float) -> void:
	_hour -= passed
	if _hour > 0.0:
		return
	_hour = 360.0
	var close: Zombie = null
	var n := 0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(player.position)
		if d < 1300.0:
			n += 1
			if close == null or d < close.position.distance_to(player.position):
				close = z
	# 차 안은 문이 잠겨 있고, 커튼까지 치면 거의 못 알아채요.
	var odds := PROWL if player.vehicle == null else (PROWL * (0.12 if player.vehicle.curtain else 0.5))
	if Woods.tented(player):
		odds *= 0.6                       # 천막 안은 겉에서 안 보여요
	odds *= exposed()
	if close == null and cycle.is_night and randf() < odds * 2.0:
		close = _stray()                  # 가까이에 없으면 먼 데서 흘러 들어와요
		n = 99
	n = mini(n, 6) if n != 99 else 99
	if close != null and randf() > pow(1.0 - odds, n):
		close.alert(player.position)


## 멀리서 걸어오는 놈 하나. 설 자리가 없으면 null
func _stray() -> Zombie:
	for i in 24:
		var at := player.position + Vector2.from_angle(randf() * TAU) * randf_range(950.0, 1250.0)
		var c := world.cell_of(at)
		if world.is_open(c) and world.walkable(c, 0) and world.zone_of(c) < 0 and not world.kept_out(c):
			return main.make_zombie_at(world.center_of(c))
	return null


## 너무 졸리면 깨어 있어도 가끔 눈이 스르르 감겨요. 돌려주는 값 = 감길 정도
func _drowse(delta: float) -> float:
	if player.tired < Player.SLEEPY or player.dead:
		return 0.0
	if _nodding > 0.0:
		_nodding -= delta
		return 0.8
	_nod -= delta
	if _nod <= 0.0:
		_nod = randf_range(9.0, 22.0)
		_nodding = 0.7
	return 0.12
