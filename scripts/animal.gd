class_name Animal
extends Node2D
## 짐승 한 마리. 여기서는 규칙만 계산하고 그리기는 iso_view.gd가 해요. 어디에 나타날지는 wildlife.gd가 정해요.
## 마음(mind)에 따라 다르게 굴어요:
##   bird  비둘기, 까마귀. 떼로 앉아 모이를 쪼다가 사람이나 좀비가 다가오면 한꺼번에 날아올라요. 그 소리에 좀비가 돌아봐요.
##   small 고양이, 쥐. 구석에서 튀어나와 달아날 뿐이에요.
##   shy   사슴, 고라니. 풀을 뜯다가 기척이 나면 떼 지어 달아나요. 울타리도 뛰어넘어요.
##   boar  멧돼지. 가까이 가면 콧김을 뿜고 비켜 가요.
##   pack  들개. 떼로 다녀요. 다가가면 으르렁대며 물러나요. 큰 소리와 불빛을 싫어하고, 많이 다치면 다 달아나요.
##   stalker 호랑이. 멀리서 가만히 보다가, 가까워지면 슬그머니 자리를 떠요. 성이 나면 한 번 물고는 물러났다가 다시 와요.
## 들짐승은 내가 먼저 때렸을 때만 덤벼요(_angry). 한 마리를 때리면 곁의 무리가 함께 성을 내요. 좀비에게는 먼저 덤비기도 해요.
##   farm  닭, 돼지, 양, 소, 말. 먹이를 주면 따라와요. 기르는 놈은 울타리 안에서 지내요 (ranch.gd).
##   dog   길 잃은 개. 음식을 나눠 주면 따라다녀요. 안 보이는 좀비를 먼저 알아채고, 덤비는 놈을 물어요.

enum State { IDLE, WANDER, FLEE, FLY, STALK, HUNT, DEAD }

## art = 그림, dirs = 그림의 방향 수, size = 그림 배율, r = 몸의 반지름, wary = 사람을 알아채는 거리,
## meat = 손질하면 나오는 음식, hop = 울타리를 뛰어넘는지, body = 그림자 크기, bite = 무는 힘
const KINDS := {
	"pigeon": {"name": "비둘기", "art": "pigeon", "mind": "bird", "hp": 5.0, "walk": 22.0, "run": 330.0, "wary": 118.0, "r": 5.0, "meat": 1, "body": 5.0},
	"crow": {"name": "까마귀", "art": "crow", "mind": "bird", "hp": 6.0, "walk": 26.0, "run": 340.0, "wary": 165.0, "r": 5.0, "meat": 1, "body": 6.0},
	"cat": {"name": "고양이", "art": "cat", "mind": "small", "hp": 16.0, "walk": 42.0, "run": 265.0, "wary": 135.0, "r": 6.0, "meat": 1, "hop": true, "body": 7.0},
	"rat": {"name": "쥐", "art": "rat", "mind": "small", "hp": 3.0, "walk": 60.0, "run": 180.0, "wary": 95.0, "r": 4.0, "meat": 0, "body": 4.0},
	"deer": {"name": "사슴", "art": "deer", "mind": "shy", "hp": 95.0, "walk": 46.0, "run": 335.0, "wary": 330.0, "r": 11.0, "meat": 6, "hop": true, "body": 15.0},
	"doe": {"name": "암사슴", "art": "doe", "mind": "shy", "hp": 80.0, "walk": 46.0, "run": 335.0, "wary": 330.0, "r": 11.0, "meat": 5, "hop": true, "body": 14.0},
	"gorani": {"name": "고라니", "art": "doe", "size": 0.78, "mind": "shy", "hp": 55.0, "walk": 44.0, "run": 310.0, "wary": 260.0, "r": 9.0, "meat": 3, "hop": true, "body": 11.0},
	"boar": {"name": "멧돼지", "art": "boar", "mind": "boar", "hp": 180.0, "walk": 40.0, "run": 232.0, "wary": 150.0, "r": 11.0, "meat": 6, "bite": 21.0, "body": 15.0},
	# 동물원에서 나온 것들 (zoo.gd). deep = 목소리의 높낮이, heavy = 웬만큼 맞아서는 안 밀려요
	"tiger": {"name": "호랑이", "art": "tiger", "mind": "stalker", "hp": 270.0, "walk": 62.0, "run": 272.0, "wary": 640.0, "r": 13.0, "meat": 8, "bite": 30.0, "body": 21.0, "deep": 0.62, "heavy": 0.4},
	"lion": {"name": "사자", "art": "lion", "mind": "pack", "hp": 240.0, "walk": 58.0, "run": 240.0, "wary": 420.0, "r": 13.0, "meat": 8, "bite": 24.0, "body": 21.0, "deep": 0.6, "heavy": 0.4},
	"lioness": {"name": "암사자", "art": "lioness", "mind": "pack", "hp": 170.0, "walk": 66.0, "run": 250.0, "wary": 420.0, "r": 12.0, "meat": 6, "bite": 18.0, "body": 19.0, "deep": 0.7, "heavy": 0.5},
	"bear": {"name": "곰", "art": "bear", "mind": "boar", "hp": 420.0, "walk": 44.0, "run": 222.0, "wary": 215.0, "r": 15.0, "meat": 11, "bite": 34.0, "body": 24.0, "deep": 0.5, "heavy": 0.25},
	"elephant": {"name": "코끼리", "art": "elephant", "mind": "boar", "hp": 1500.0, "walk": 40.0, "run": 200.0, "wary": 150.0, "r": 21.0, "meat": 24, "bite": 58.0, "body": 48.0, "deep": 0.4, "heavy": 0.0},
	"zebra": {"name": "얼룩말", "art": "zebra", "mind": "shy", "hp": 170.0, "walk": 46.0, "run": 335.0, "wary": 300.0, "r": 12.0, "meat": 7, "body": 18.0},
	"giraffe": {"name": "기린", "art": "giraffe", "mind": "shy", "hp": 320.0, "walk": 42.0, "run": 285.0, "wary": 230.0, "r": 13.0, "meat": 12, "body": 22.0},
	"stray": {"name": "들개", "art": "dog", "mind": "pack", "hp": 52.0, "walk": 74.0, "run": 205.0, "wary": 340.0, "r": 8.0, "meat": 1, "bite": 9.0, "body": 10.0},
	"dog": {"name": "개", "art": "dog", "mind": "dog", "hp": 85.0, "walk": 78.0, "run": 318.0, "wary": 170.0, "r": 8.0, "meat": 1, "bite": 13.0, "body": 10.0},
	"chicken": {"name": "닭", "art": "chicken", "mind": "farm", "hp": 9.0, "walk": 24.0, "run": 205.0, "wary": 110.0, "r": 5.0, "meat": 1, "body": 6.0},
	"pig": {"name": "돼지", "art": "pig", "mind": "farm", "hp": 120.0, "walk": 32.0, "run": 215.0, "wary": 130.0, "r": 10.0, "meat": 5, "body": 13.0},
	"sheep": {"name": "양", "art": "sheep", "mind": "farm", "hp": 70.0, "walk": 32.0, "run": 235.0, "wary": 170.0, "r": 10.0, "meat": 4, "body": 13.0},
	"cow": {"name": "소", "art": "cow", "mind": "farm", "hp": 260.0, "walk": 34.0, "run": 220.0, "wary": 130.0, "r": 13.0, "meat": 10, "body": 20.0},
	"horse": {"name": "말", "art": "horse", "mind": "farm", "hp": 200.0, "walk": 46.0, "run": 430.0, "wary": 230.0, "r": 13.0, "meat": 7, "body": 19.0},
}
## 털빛: [털, 둘째 색]. 태어날 때 하나를 골라요
const COATS := {
	"pigeon": [["98a0ab", "565e70"], ["8a93a0", "4c5566"], ["c9c8c4", "8d8f95"], ["7a6a60", "5a4c46"]],
	"crow": [["35353d", "25252c"]],
	"cat": [["c98242", "f0eae0"], ["4a4a4e", "e8e6e2"], ["8d8478", "d9d2c6"], ["2f2f33", "2f2f33"], ["e6ded2", "c98242"]],
	"rat": [["7a7068", "7a7068"], ["5f5850", "5f5850"]],
	"doe": [["b27f50", "ddcbab"], ["a07148", "d6c3a2"]],
	"deer": [["a87448", "ddcbab"]],
	"boar": [["5f4c3e", "39302a"], ["4f433b", "2f2a26"]],
	"dog": [["b98a55", "e2cfae"], ["57483c", "a98d6a"], ["d9cdb8", "efe8da"], ["3b3532", "8a6c4c"], ["8f6a45", "d8c09a"]],
	"chicken": [["a2592f", "4a3626"], ["efe9dd", "dcd3c2"], ["4b3a30", "2c2825"], ["c08a4a", "6a4a30"]],
	"chick": [["f0cf62", "f0cf62"], ["e6bf55", "b98d45"]],
	"pig": [["e3aa9c", "d99a8c"], ["d8a294", "c98c7e"], ["6a5a55", "52443f"]],
	"sheep": [["e9e2d2", "4a413b"], ["ded5c2", "cdbfa8"], ["efe9dc", "2f2b29"]],
	"cow": [["efe9df", "2e2a28"], ["b0703c", "9a5f32"], ["efe9df", "8a4f2b"], ["3a332f", "2c2725"]],
	"calf": [["efe9df", "2e2a28"], ["b97a46", "a2683a"], ["efe9df", "8a4f2b"], ["453d38", "332d2a"]],
	"horse": [["8a5532", "2a211c"], ["3a2e28", "1f1a18"], ["b9804a", "e4d3b4"], ["c9c3b8", "8b867e"], ["6e3f28", "2a1d18"]],
	"tiger": [["c9742c", "efe2cc"], ["c26a24", "ecdcc0"]], "lion": [["bd8f52", "4f3320"]], "lioness": [["bd9158", "dcc7a0"], ["b58850", "d6bf96"]],
	"bear": [["3a302b", "8a6c50"], ["4a3a2e", "94765a"]], "elephant": [["8a8580", "7d7671"]], "zebra": [["e6e1d6", "2c2826"]], "giraffe": [["a2632f", "e6cfa0"], ["93582b", "e2cb9c"]],
}
const CATS: Array[String] = ["tiger", "lion", "lioness"]
const LOST := 1050.0              # 따라오던 가축이 이보다 멀어지면 놓쳐요
const CARCASS_TIME := 1500.0      # 쓰러진 짐승이 남아 있는 시간 (초)
const FLAP_NOISE := 185.0         # 새 떼가 날아오르는 소리
const BITE_RANGE := 27.0
const WRATH := 24.0               # 맞은 짐승이 성나 있는 시간 (초)

var world: WorldMap
var player: Player
var kind := "pigeon"
var herd := 0                     # 같이 다니는 무리의 번호
var home := Vector2.ZERO          # 이 둘레에서 서성여요
var state := State.IDLE
var health := 10.0
var max_health := 10.0
var meat := 0
var coat := 0
var rec := {}                     # 내가 기르는 놈이면 그 기록 (ranch.gd). 비어 있으면 임자 없는 짐승
var trust := 0                    # 먹이를 몇 번 받아먹었는지
var fed := 0.0                    # 받은 먹이를 먹는 중 (남은 시간)

# 다른 것들과 같은 이름 (공격 판정과 그리기에 쓰여요)
var level := 0
var lift := 0.0
var stun := 0.0
var hurt_flash := 0.0
var look := Vector2(0, 1)
var moving := false
var fast := false
var anim_phase := 0.0
var anim := ""                    # 특별한 동작: "eat", "bite", "sit", "lie"
var anim_t := 0.0                 # 그 동작이 지난 정도 (0~1)

var tint := PackedColorArray()    # 재질마다 곱할 색 (그리기용)

var _k: Dictionary
var _t := 0.0                     # 지금 하는 일이 남은 시간
var _goal := Vector2.ZERO
var _scan := 0.0
var _cool := 0.0
var _bite := -1.0                 # 0 이상이면 무는 중
var _way := Vector2.RIGHT         # 달아나는 쪽
var _fear := 0.0                  # 들개가 겁먹은 정도. 1이 넘으면 달아나요
## 큰 짐승이 들이받으면 나자빠질 확률 (player.gd의 knock)
const HEAVY := {"boar": 0.4, "bear": 0.5, "elephant": 0.95, "tiger": 0.45, "lion": 0.45, "lioness": 0.4, "deer": 0.2, "giraffe": 0.7, "zebra": 0.4}
var _angry := 0.0
var _foe: Node2D = null
var _repath := 0.0
var _waypoint := Vector2.ZERO
var _spin := 1.0                  # 노려보며 도는 쪽
var _trap_cd := 0.0
var _age := 0.0
var _voice := 4.0
var _warned := 0.0                # 다음에 으르렁거려 알려 줄 때까지


func _ready() -> void:
	_k = KINDS[kind]
	max_health = _k["hp"]
	if not rec.is_empty():
		coat = rec["coat"]
		if Ranch.young(rec):
			max_health *= 0.4
		health = maxf(1.0, max_health * float(rec["hp"]))
	else:
		health = max_health
		coat = randi() % COATS[_k["art"]].size()
	refresh()
	home = position
	_waypoint = position
	_t = randf_range(0.0, 3.0)
	_scan = randf() * 0.3
	_spin = 1.0 if randf() < 0.5 else -1.0
	look = Vector2.from_angle(randf() * TAU)
	add_to_group("animals")
	if _k["mind"] in ["shy", "boar", "pack", "farm", "dog"]:
		add_to_group("prey")          # 좀비가 노리는 것들


## 자라거나 살이 오르거나 털을 깎았을 때 모습과 고기를 다시 셈해요
func refresh() -> void:
	meat = _k["meat"]
	if not rec.is_empty():
		if Ranch.young(rec):
			meat = ceili(meat * 0.3)
		elif kind == "pig":
			meat += rec["fat"]                # 돼지는 잘 먹일수록 살이 올라요
		if not Ranch.young(rec) and max_health < _k["hp"]:
			health += float(_k["hp"]) - max_health
			max_health = _k["hp"]
	paint()


## 그림의 이름. 병아리와 송아지는 그림이 따로 있어요
func art() -> String:
	if not rec.is_empty() and Ranch.young(rec):
		return {"chicken": "chick", "cow": "calf"}.get(_k["art"], _k["art"])
	return _k["art"]


## 털빛을 정해요
func paint() -> void:
	var of: Array = COATS[art()]
	var c: Array = of[coat % of.size()]
	tint = PackedColorArray()
	tint.resize(11)
	tint.fill(Color.WHITE)
	tint[0] = Color(String(c[0]))
	tint[1] = Color(String(c[1]))


## 무기에 맞을 수 있는 짐승들 (쓰러졌거나 날고 있는 것은 빼요)
static func targets(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("animals").filter(func(a: Animal) -> bool: return a.state != State.DEAD and a.lift < 1.0)


func info() -> Dictionary:
	return _k


func mind() -> String:
	return _k["mind"]


func dead() -> bool:
	return state == State.DEAD


func size() -> float:
	var s: float = _k.get("size", 1.0)
	if not rec.is_empty():
		if Ranch.young(rec) and art() == _k["art"]:
			s *= 0.56
		elif kind == "sheep" and int(rec["ready"]) == 0 and int(rec["step"]) < 3:
			s *= 0.9                          # 털을 깎으면 홀쭉해요
	return s


func _process(delta: float) -> void:
	hurt_flash = maxf(0.0, hurt_flash - delta)
	moving = false
	fast = false
	_age += delta
	if state == State.DEAD:
		return
	_cool = maxf(0.0, _cool - delta)
	_angry = maxf(0.0, _angry - delta)
	_warned = maxf(0.0, _warned - delta)
	if stun > 0.0:
		stun -= delta
		return
	_scan -= delta
	var looked := _scan <= 0.0
	if looked:
		_scan = randf_range(0.18, 0.3)
	if state == State.FLY:
		_fly(delta)
		return
	match _k["mind"]:
		"bird": _bird(delta, looked)
		"small": _small(delta, looked)
		"shy": _shy(delta, looked)
		"boar": _boar(delta, looked)
		"pack": _pack(delta, looked)
		"stalker": _stalker(delta, looked)
		"farm": _farm(delta, looked)
		"dog": _dog(delta, looked)
	if _k.get("hop", false):
		var over := world.tile_at(world.cell_of(position)) == "F"
		lift = move_toward(lift, 0.42 if over else 0.0, delta * 3.5)


# ---------------------------------------------------------------- 둘레 살피기

## 사람이 얼마나 가까운지. 달리면 멀리서도, 가만히 서 있으면 가까이 가도 못 알아채요. 탈것은 시끄러워요
func _player_near(reach: float) -> bool:
	if player.dead or player.away or player.level != 0 or player.flying:
		return false
	var k := 1.0
	if player.vehicle != null:
		k = 1.7 if absf(player.vehicle.speed) > 40.0 else 0.6
	elif player.sprinting:
		k = 1.45
	elif not player.moving:
		k = 0.62
	k *= lerpf(1.0, 0.75, world.rain) * player.perk_f("seen_range", 1.0) * player.arm_f("seen", 1.0) * player.perk_f("wary", 1.0)
	return position.distance_to(player.position) < reach * k


## 이 안에서 가장 가까운 좀비
func _zombie_near(reach: float) -> Zombie:
	var best := reach
	var found: Zombie = null
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var d := z.position.distance_to(position)
		if d < best and z.level == 0:
			best = d
			found = z
	return found


func _mates() -> Array:
	return get_tree().get_nodes_in_group("animals").filter(func(a: Animal) -> bool: return a.herd == herd and not a.dead())


## 소리를 들었을 때 (wildlife.gd가 알려 줘요)
func hear(pos: Vector2, radius: float) -> void:
	if state == State.DEAD or state == State.FLY:
		return
	var d := position.distance_to(pos)
	match _k["mind"]:
		"bird":
			if d < radius * 0.7 and radius > 100.0:
				startle(pos)
		"small", "shy":
			if d < radius * 0.9 and radius > 100.0:
				startle(pos)
		"boar":
			if d < radius and radius > 400.0 and _angry <= 0.0:
				startle(pos)
		"pack":
			# 총소리나 폭발처럼 큰 소리에는 움찔해요
			if radius >= 430.0 and d < 620.0:
				_fear += 0.55 if d < 300.0 else 0.3
		"stalker":
			if radius >= 430.0 and d < 560.0:
				_fear += 0.6 if d < 320.0 else 0.35
		"farm":
			if radius >= 430.0 and d < 520.0:
				startle(pos)
		"dog":
			if rec.is_empty() and radius >= 230.0 and d < radius:
				startle(pos)


## 무리가 함께 놀라요
func startle(from: Vector2) -> void:
	if state == State.FLEE or state == State.FLY or state == State.DEAD:
		return
	if _k["mind"] == "bird":
		world.make_noise.call_deferred(position, FLAP_NOISE)
		Sfx.play("flap", position)
		if kind == "crow":
			Sfx.play("caw", position, -3.0)
	elif _k["mind"] == "farm":
		Sfx.play(Ranch.FARM[kind]["call"], position)
	for a: Animal in _mates():
		if a.position.distance_to(position) < 420.0:
			a._run_from(from)


func _run_from(from: Vector2) -> void:
	anim = ""
	_way = (position - from).normalized().rotated(randf_range(-0.45, 0.45))
	if _way == Vector2.ZERO:
		_way = Vector2.from_angle(randf() * TAU)
	if _k["mind"] == "bird":
		state = State.FLY
		_t = randf_range(-0.35, 0.0)      # 조금씩 늦게 날아올라요
		return
	state = State.FLEE
	_t = randf_range(3.0, 5.5) if _k["mind"] != "small" else randf_range(1.8, 3.2)


# ---------------------------------------------------------------- 마음마다

func _bird(delta: float, looked: bool) -> void:
	if looked:
		if _player_near(_k["wary"]):
			startle(player.position)
			return
		var z := _zombie_near(62.0)
		if z != null:
			startle(z.position)
			return
		if kind == "pigeon" and randf() < 0.008:
			Sfx.play("coo", position, -8.0)
	_loiter(delta, 60.0, 0.72)


func _small(delta: float, looked: bool) -> void:
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			_rest()
		return
	if looked:
		var z := _zombie_near(70.0)
		if _player_near(_k["wary"]) or z != null:
			Sfx.play("squeak" if kind == "rat" else ("hiss" if randf() < 0.4 else "meow"), position, -2.0)
			if kind == "cat":
				if randf() < 0.3:
					# 달아나다가 뭔가를 쓰러뜨려요
					Sfx.play("clatter", position)
					world.make_noise.call_deferred(position, 210.0)
			_run_from(player.position if z == null else z.position)
			return
	_loiter(delta, 90.0, 0.35)


func _shy(delta: float, looked: bool) -> void:
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			home = position
			_rest()
		return
	if looked:
		if _player_near(_k["wary"]) and (position.distance_to(player.position) < 110.0 or world.sight_clear(position, player.position)):
			startle(player.position)
			return
		var z := _zombie_near(150.0)
		if z != null:
			startle(z.position)
			return
	if kind == "gorani" and world.darkness > 0.5:
		_voice -= delta
		if _voice <= 0.0:
			_voice = randf_range(25.0, 70.0)
			Sfx.play_toward("scream", position, -14.0 - position.distance_to(player.position) / 120.0)   # 한밤의 고라니 울음은 사람 비명 같아요
	_loiter(delta, 170.0, 0.65)


func _boar(delta: float, looked: bool) -> void:
	match state:
		State.FLEE:
			_t -= delta
			_flee(delta)
			if _t <= 0.0:
				home = position
				_rest()
			return
		State.STALK:
			# 콧김을 뿜으며 노려봐요. 물러서면 그만둬요
			_t -= delta
			if _foe == null or not is_instance_valid(_foe):
				_rest()
				return
			_face(_foe.position - position)
			if _t <= 0.0:
				if _angry > 0.0 or _foe is Zombie and position.distance_to(_foe.position) < 165.0:
					state = State.HUNT
					_way = (_foe.position - position).normalized()
					_t = 1.5
				elif position.distance_to(_foe.position) < float(_k["wary"]) * 1.1:
					# 안 물러서면 제가 비켜 가요
					_run_from(_foe.position)
					_t = 1.6
				else:
					_rest()
			return
		State.HUNT:
			# 곧장 들이받아요. 방향은 조금밖에 못 틀어요
			_t -= delta
			if _foe != null and is_instance_valid(_foe):
				var want := (_foe.position - position).normalized()
				if want.dot(_way) > 0.2:
					_way = _way.slerp(want, minf(1.0, delta * 1.6)).normalized()
				if position.distance_to(_foe.position) < BITE_RANGE:
					_ram_into(_foe)
					return
			if not _go(delta, _k["run"], _way):
				_t = 0.0
				stun = 0.8            # 벽에 머리를 박았어요
			if _t <= 0.0:
				_after_charge()
			return
	if looked:
		var z := _zombie_near(80.0)
		if z != null:
			_threaten(z, 0.5)
			return
		if _angry > 0.0 or (_player_near(_k["wary"]) and world.sight_clear(position, player.position)):
			if player.level == 0 and not player.dead and position.distance_to(player.position) < 420.0:
				_threaten(player, 0.45 if _angry > 0.0 else 1.5)
				return
	_loiter(delta, 150.0, 0.7)


func _threaten(who: Node2D, secs: float) -> void:
	state = State.STALK
	anim = ""
	_foe = who
	_t = secs
	_say("snort")


func _after_charge() -> void:
	if health < max_health * 0.3:
		_run_from(player.position)
		_t = 6.0
	elif _angry > 0.0 and _foe != null and is_instance_valid(_foe):
		state = State.STALK
		_t = 0.9
	else:
		_run_from(position - _way * 10.0)
		_t = 2.0


func _ram_into(foe: Node2D) -> void:
	var hard: float = _k["bite"]
	Sfx.play("hit", position)
	_say("snort")
	if foe is Player:
		if foe.vehicle != null and foe.vehicle.stats()["cover"]:
			stun = 1.0
		foe.hurt(hard, "l_thigh" if randf() < 0.5 else "r_thigh", true)
	else:
		foe.hurt(hard * 2.5, position, false)
		foe.push(position, 60.0, 1.0)
	_t = 0.0
	_after_charge()
	_cool = 1.0


## 짐승의 목소리. 큰 놈은 낮게 울고, 깽깽거리지 않아요
func _say(id: String, db := 0.0) -> void:
	var deep: float = _k.get("deep", 1.0)
	if deep < 1.0:
		if kind == "elephant":
			id = "trumpet"
			deep = 1.0
		elif id in ["yelp", "squeal", "bark"]:
			id = "growl"
			db += 3.0
		elif id == "growl":
			db += 3.0
	Sfx.play(id, position, db, deep * randf_range(0.94, 1.06))


# ---------------------------------------------------------------- 호랑이

## 내가 이쪽을 보고 있는지
func _watched() -> bool:
	if _dazzled():
		return true
	var gaze := Vector2(player.look.x + player.look.y, player.look.y - player.look.x).normalized()
	var to := position - player.position
	return to.length() < 640.0 and to.normalized().dot(gaze) > 0.62 and world.sight_clear(position, player.position)


func _stalker(delta: float, looked: bool) -> void:
	_fear = maxf(0.0, _fear - delta * 0.04)
	if _bite >= 0.0:
		_biting(delta)
		if _bite < 0.0:
			# 한 번 물고는 어둠 속으로 물러났다가 다시 와요
			_run_from(player.position)
			_t = randf_range(2.5, 4.5)
		return
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			home = position
			_rest()
		return
	if _fear >= 1.0:
		_say("growl")
		_fear = 0.2
		_foe = null
		_run_from(player.position)
		_t = randf_range(9.0, 14.0)
		return
	var open_to: bool = player.level == 0 and not player.dead and not player.away and not player.in_safe_zone and (player.vehicle == null or not player.vehicle.stats()["cover"])
	var d := position.distance_to(player.position)
	if looked and _foe == null:
		var z := _zombie_near(70.0)
		if z != null:
			_foe = z
			state = State.HUNT
			_t = 4.0
		elif open_to and _angry > 0.0 and d < 900.0:
			_foe = player
			state = State.STALK
			_t = randf_range(5.0, 9.0)      # 눈싸움을 견디는 시간
		elif open_to and d < 250.0 and world.sight_clear(position, player.position):
			_give_way()
			return
	if _foe == null or not is_instance_valid(_foe) or _foe.is_queued_for_deletion() or (_foe is Player and (not open_to or d > 900.0 or _angry <= 0.0)):
		if _foe != null or state in [State.STALK, State.HUNT]:
			_foe = null
			home = position
			_rest()
		_loiter(delta, 460.0, 0.1)
		return
	if state == State.HUNT:
		_t -= delta
		if _t <= 0.0:
			_foe = null
			home = position
			_run_from(player.position)
			_t = 5.0
			return
		_chase(delta)
		return
	# 살금살금. 보고 있으면 엎드려서 꼼짝도 안 해요
	var watched := _watched()
	if d < 95.0 or (d < 250.0 and (not watched or player.sprinting)):
		_say("growl")
		state = State.HUNT
		anim = ""
		_t = 3.6
		return
	if watched:
		_t -= delta
		anim = "lie"
		_face(player.position - position)
		if _t <= 0.0:
			# 눈을 피하지 않으면 물러가요
			_foe = null
			_angry = 0.0
			_run_from(player.position)
			_t = randf_range(3.0, 6.0)
		return
	anim = "stalk"
	_follow_path(delta, 96.0, player.position)
	anim = "stalk"


# ---------------------------------------------------------------- 들개

func _pack(delta: float, looked: bool) -> void:
	_fear = maxf(0.0, _fear - delta * 0.05)
	if _bite >= 0.0:
		_biting(delta)
		return
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			home = position
			_rest()
		return
	if _fear >= 1.0:
		_scatter()
		return
	if looked:
		_choose_foe()
	match state:
		State.STALK:
			_circle(delta)
		State.HUNT:
			_chase(delta)
		_:
			# 두목을 따라 느릿느릿 돌아다녀요
			var boss: Animal = _mates()[0]
			if boss != self:
				home = boss.position
				_loiter(delta, 70.0, 0.4)
			else:
				_loiter(delta, 420.0, 0.3)


## 불빛을 들이대고 있는지 (밤에 손전등이 이쪽을 비춰요)
func _dazzled() -> bool:
	if world.darkness < 0.4 or not player.has_light():
		return false
	var beam := Vector2(player.look.x + player.look.y, player.look.y - player.look.x).normalized()
	var to := position - player.position
	return to.length() < 230.0 and to.normalized().dot(beam) > 0.86


func _choose_foe() -> void:
	var z := _zombie_near(95.0)
	if z != null:
		_foe = z
		state = State.HUNT
		return
	if _foe is Zombie:
		_foe = null
		_rest()
	var open_to: bool = player.level == 0 and not player.dead and not player.away and (player.vehicle == null or not player.vehicle.stats()["cover"])
	var d := position.distance_to(player.position)
	if state == State.STALK or state == State.HUNT:
		if not open_to or d > 620.0 or player.in_safe_zone or _angry <= 0.0:
			_foe = null
			home = position
			_rest()
		return
	if open_to and _angry > 0.0:
		_foe = player
		state = State.STALK
		anim = ""
		_t = randf_range(0.6, 2.4)
	elif open_to and _player_near(130.0) and world.sight_clear(position, player.position):
		_give_way()


## 때리지도 않은 사람과는 다투지 않아요. 으르렁거리고는 자리를 떠요
func _give_way() -> void:
	if _warned <= 0.0:
		_say("growl", -4.0)
	for a: Animal in _mates():
		if a.position.distance_to(position) < 380.0 and a.state != State.FLEE:
			a._warned = 9.0
			a._run_from(player.position)
			a._t = randf_range(1.6, 2.8)


## 거리를 두고 빙 돌면서 으르렁대요. 등을 보이고 달리면 바로 쫓아와요
func _circle(delta: float) -> void:
	var to := position - player.position
	var d := to.length()
	_voice -= delta
	if _voice <= 0.0:
		_voice = randf_range(1.5, 4.0)
		_say("growl" if randf() < 0.6 else "bark", -2.0)
		if randf() < 0.25:
			world.make_noise.call_deferred(position, 260.0)
	var dazzled := _dazzled()
	_t -= delta * (0.25 if dazzled else 1.0)
	if dazzled:
		_fear += delta * 0.09
	var keep := 175.0 if dazzled else 135.0
	var step := to.normalized().rotated(_spin * 1.45) + to.normalized() * clampf((keep - d) / 50.0, -1.3, 1.3)
	if not _go(delta, _k["walk"] * 1.6, step.normalized()):
		_spin = -_spin
	_face(player.position - position)
	if _t <= 0.0 or d < 48.0:
		state = State.HUNT
		_t = randf_range(4.0, 8.0)


func _chase(delta: float) -> void:
	if _foe == null or not is_instance_valid(_foe) or _foe.is_queued_for_deletion():
		_foe = null
		_rest()
		return
	var d := position.distance_to(_foe.position)
	if d < BITE_RANGE and _cool <= 0.0 and world.reach_clear(position, _foe.position):
		_bite = 0.0
		_face(_foe.position - position)
		return
	if d > BITE_RANGE - 5.0:
		if _cool > 0.4 and d < 70.0:
			_go(delta, _k["walk"] * 1.4, (position - _foe.position).normalized().rotated(_spin * 0.9))   # 물고 나서 잠깐 물러나요
			_face(_foe.position - position)
		else:
			_follow_path(delta, _k["run"], _foe.position)
	else:
		_face(_foe.position - position)


func _biting(delta: float) -> void:
	var before := _bite
	_bite += delta / 0.42
	anim = "bite"
	anim_t = clampf(_bite, 0.0, 0.99)
	if before < 0.5 and _bite >= 0.5 and _foe != null and is_instance_valid(_foe):
		if position.distance_to(_foe.position) < BITE_RANGE + 9.0:
			Sfx.play("bite", position)
			if _foe is Player:
				_foe.hurt(_k["bite"], "", false, "", self)
				_foe.knock(position, HEAVY.get(kind, 0.0))
			elif _foe is Zombie:
				_foe.hurt(float(_k["bite"]) * 1.6, position, false)
				if mind() == "dog" and is_instance_valid(_foe):
					_foe.push(position, 5.0, 0.35)      # 바짓가랑이를 물고 늘어져요
			elif _foe is Raider or _foe is Animal:
				_foe.hurt(_k["bite"], position, false)
			else:
				_foe.call("hurt", _k["bite"])
	if _bite >= 1.0:
		_bite = -1.0
		anim = ""
		_cool = randf_range(0.8, 1.3)


func _scatter() -> void:
	_say("yelp")
	for a: Animal in _mates():
		a._fear = 0.0
		a._foe = null
		a._bite = -1.0
		a._run_from(player.position)
		a._t = randf_range(6.0, 9.0)


# ---------------------------------------------------------------- 가축

## 달려들거나 차를 몰고 오면 놀라요. 걸어서 다가가면 가만히 있어요
func _spooked() -> bool:
	if not (player.sprinting or player.vehicle != null and absf(player.vehicle.speed) > 120.0):
		return false
	return _player_near(_k["wary"])


func _farm(delta: float, looked: bool) -> void:
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			if rec.is_empty():
				home = position
			_rest()
		return
	if looked:
		var z := _zombie_near(130.0)
		if z != null and world.sight_clear(position, z.position):
			startle(z.position)
			_t = 2.0
			return
		if rec.is_empty() and _spooked():
			startle(player.position)
			return
	_bleat(delta)
	if fed > 0.0:
		_munch(delta)
		return
	if not rec.is_empty() and rec["heel"]:
		_heel(delta)
		return
	if state == State.IDLE and anim == "lie":
		_t -= delta * 0.4        # 누우면 한참 있어요
	_loiter(delta, 130.0, 0.6)


## 가끔 울어요. 배가 고프면 자주 울고, 그 소리는 좀비도 들어요
func _bleat(delta: float) -> void:
	_voice -= delta
	if _voice > 0.0:
		return
	var starving: bool = not rec.is_empty() and int(rec["hunger"]) > 0
	_voice = randf_range(18.0, 45.0) if starving else randf_range(70.0, 230.0)
	var k: Dictionary = Ranch.FARM[kind]
	var baby: bool = not rec.is_empty() and Ranch.young(rec)
	Sfx.play("chirp" if baby and kind == "chicken" else String(k["call"]), position, -4.0, 1.5 if baby and kind != "chicken" else randf_range(0.93, 1.07))
	if not player.asleep:
		world.make_noise.call_deferred(position, float(k["loud"]) * (0.5 if baby else 1.0))


## 먹이를 받아먹어요
func take_food(from: Vector2) -> void:
	fed = 3.0
	state = State.IDLE
	_face(from - position)


func _munch(delta: float) -> void:
	fed = maxf(0.0, fed - delta)
	anim = "eat" if fed > 0.0 else ""
	anim_t = fmod(_age * 0.8, 1.0)


## 하던 일을 멈춰요
func calm() -> void:
	_foe = null
	_bite = -1.0
	_rest()


## 주인을 따라가요. 가까이 오면 멈춰 서요
func _heel(delta: float) -> void:
	var d := position.distance_to(player.position)
	var herder := kind != "dog"
	if herder and player.level == 0 and get_tree().get_first_node_in_group("ranch").settles(self):
		_rest()
		return
	if herder and d > LOST:
		get_tree().call_group("ranch", "strayed", self)
		_rest()
		return
	if player.level != 0 or world.floors.now > 0 or player.away or player.dead or d > LOST:
		_loiter(delta, 50.0, 0.2)       # 못 올라오는 데로 가면 아래에서 기다려요
		return
	var keep := 46.0 + float(_k["r"]) + float(absi(herd) % 5) * 13.0
	if state == State.WANDER:
		keep *= 0.75
	if d < keep:
		if state == State.WANDER:
			_rest()
		state = State.IDLE
		anim_t = fmod(_age * 0.8, 1.0)
		if not herder and anim == "" and d < 130.0 and not player.moving:
			_t -= delta
			if _t <= 0.0:
				anim = "sit"
		elif player.moving:
			anim = ""
		return
	anim = ""
	state = State.WANDER
	var speed: float = _k["walk"] * 2.1
	if d > 130.0 or player.sprinting:
		speed = _k["run"]
		if not herder and player.vehicle != null:
			speed *= 1.45                 # 말이나 자전거를 탄 주인을 따라 힘껏 달려요
	_follow_path(delta, speed, player.position, true)


# ---------------------------------------------------------------- 개

func _dog(delta: float, looked: bool) -> void:
	if _bite >= 0.0:
		_biting(delta)
		return
	if state == State.FLEE:
		_t -= delta
		_flee(delta)
		if _t <= 0.0:
			if rec.is_empty():
				home = position
			_rest()
		return
	if fed > 0.0:
		_munch(delta)
		return
	if rec.is_empty():
		_lost_dog(delta, looked)
		return
	if looked:
		_guard()
	if state == State.HUNT:
		_chase(delta)
		return
	if state == State.STALK:
		# 안 보이는 쪽을 노려보며 으르렁거려요
		_t -= delta
		if _t <= 0.0:
			_rest()
		return
	if int(rec["hunger"]) > 0 and position.distance_to(player.position) < 260.0:
		_voice -= delta
		if _voice <= 0.0:
			_voice = randf_range(16.0, 40.0)
			Sfx.play("whine", position, -5.0)
	if rec["heel"]:
		_heel(delta)
	else:
		_loiter(delta, 110.0, 0.0)


## 길 잃은 개: 사람이 그립지만 겁이 많아요. 가만히 서 있으면 슬금슬금 다가와 앉아요
func _lost_dog(delta: float, looked: bool) -> void:
	var d := position.distance_to(player.position)
	if looked:
		var z := _zombie_near(140.0)
		if z != null:
			_run_from(z.position)
			return
		if _spooked() and trust == 0 or d < 40.0 and player.sprinting:
			Sfx.play("yelp", position, -6.0)
			_run_from(player.position)
			return
	var friendly: bool = d < 330.0 and player.level == 0 and not player.dead and player.vehicle == null and not player.aiming and world.sight_clear(position, player.position)
	if not friendly:
		_loiter(delta, 160.0, 0.0)
		return
	home = position
	if not player.moving and d > 62.0:
		anim = ""
		if not _go(delta, _k["walk"] * 0.8, (player.position - position).normalized()):
			anim = "sit"
	else:
		state = State.IDLE
		anim = "sit"
		_face(player.position - position)
		_voice -= delta
		if _voice <= 0.0:
			_voice = randf_range(9.0, 20.0)
			Sfx.play("whine", position, -6.0)


## 주인과 저에게 덤비는 놈을 물고, 주인이 못 본 놈은 으르렁거려서 알려 줘요
func _guard() -> void:
	if state == State.HUNT:
		if _foe == null or not is_instance_valid(_foe) or _foe.is_queued_for_deletion() or _foe is Animal and _foe.dead() \
				or rec["heel"] and _foe.position.distance_to(player.position) > 330.0:
			calm()
		return
	var near: Node2D = null
	var best := 165.0
	var unseen: Node2D = null
	for foe: Node2D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders") + get_tree().get_nodes_in_group("prey"):
		if foe is Animal and not (foe.mind() == "pack" and (foe.state == State.STALK or foe.state == State.HUNT)):
			continue
		if int(foe.get("level")) != 0:
			continue
		var d := foe.position.distance_to(position)
		if d < best and world.sight_clear(position, foe.position):
			best = d
			near = foe
		if d < 430.0 and foe is Zombie and foe.get_meta("seen", 1.0) < 0.5:
			unseen = foe
	if near != null and health > max_health * 0.3 and player.vehicle == null:
		_foe = near
		state = State.HUNT
		anim = ""
		if _warned <= 0.0:
			_warned = 6.0
			Sfx.play("bark", position)
			world.make_noise.call_deferred(position, 260.0)
	elif unseen != null and _warned <= 0.0 and position.distance_to(player.position) < 420.0:
		_warned = randf_range(9.0, 14.0)
		state = State.STALK
		anim = ""
		_t = 1.6
		_face(unseen.position - position)
		Sfx.play("growl", position)


# ---------------------------------------------------------------- 움직이기

func _rest() -> void:
	state = State.IDLE
	anim = ""
	_t = randf_range(1.0, 4.0)


## home 둘레에서 서성이다 멈췄다 해요. eats = 멈췄을 때 풀을 뜯거나 쪼는 비율
func _loiter(delta: float, roam: float, eats: float) -> void:
	_t -= delta
	if state == State.WANDER:
		if position.distance_to(_goal) < 8.0 or _t <= 0.0 or not _go(delta, _k["walk"], (_goal - position).normalized()):
			_rest()
			if randf() < eats:
				anim = "eat"
				_t = randf_range(2.0, 7.0)
			elif kind in CATS and randf() < (0.75 if world.darkness < 0.4 else 0.35):
				anim = "lie" if randf() < 0.7 else "sit"
				_t = randf_range(6.0, 18.0)
			elif kind == "cat" or (_k["art"] == "dog" and randf() < 0.4):
				anim = "sit"
				_t = randf_range(3.0, 10.0)
			elif _lies_down():
				anim = "lie"
				_t = randf_range(6.0, 16.0)
		return
	state = State.IDLE
	anim_t = fmod(_age * 0.8, 1.0)
	if _t <= 0.0:
		anim = ""
		state = State.WANDER
		_t = randf_range(2.0, 6.0)
		_goal = home + Vector2.from_angle(randf() * TAU) * roam * sqrt(randf())
		if not rec.is_empty():
			# 기르는 놈은 울타리 안에서만 어슬렁거려요
			var pen := world.zone_of(world.cell_of(position))
			for i in 6:
				if pen < 0 or world.zone_of(world.cell_of(_goal)) == pen:
					break
				_goal = home + Vector2.from_angle(randf() * TAU) * roam * sqrt(randf())


## 누울 만한지: 가축과 기르는 개가 밤에, 알을 품은 닭은 낮에도
func _lies_down() -> bool:
	if not _k["mind"] in ["farm", "dog"] or kind == "horse":
		return false
	if kind == "chicken" and not rec.is_empty() and int(rec["ready"]) > 0:
		return randf() < 0.7
	return randf() < (0.8 if world.darkness > 0.5 else 0.15)


## 이 쪽으로 가요. 막혔으면 옆으로 비켜 가요. 아예 못 가면 false
func _go(delta: float, speed: float, dir: Vector2) -> bool:
	if dir == Vector2.ZERO:
		return true
	var r: float = _k["r"]
	var hop: bool = _k.get("hop", false)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var way := dir.rotated(turn * _spin)
		var far := position + way * (r + speed * 0.09)
		if (world.can_pass_over(far, r) if hop else world.can_stand(far, r, 0)) and not world.parked.has(world.cell_of(far)):
			var next := position + way * speed * delta
			if world.can_pass_over(next, r) if hop else world.can_stand(next, r, 0):
				_moved(next, way, speed)
				return true
	return false


func _moved(to: Vector2, way: Vector2, speed: float) -> void:
	var d := position.distance_to(to)
	position = to
	moving = true
	fast = speed > float(_k["walk"]) * 2.2
	# 걸음은 몸집에 맞춰요: 작은 짐승일수록 잰걸음
	anim_phase += d * (0.045 if fast else 0.075) * (14.0 / maxf(5.0, float(_k["body"])))
	_face(way)
	_step_on_trap()
	Woods.step(self, way, d)


## 길을 찾아서 쫓아가요
func _follow_path(delta: float, speed: float, goal: Vector2, shared := false) -> void:
	_repath -= delta
	if _repath <= 0.0:
		var next := world.crowd_step(position, goal, 0, shared or _foe is Player)
		if next == WorldMap.LATER:
			_repath = 0.03
		else:
			_waypoint = next
			_repath = randf_range(0.2, 0.32)
	var to := _waypoint - position
	if to.length() < 2.0:
		_repath = 0.0
		return
	_go(delta, minf(speed, to.length() / delta), WorldMap.steer(self, to, delta))


func _flee(delta: float) -> void:
	if not _go(delta, _k["run"], _way):
		_way = _way.rotated(randf_range(1.2, 2.4) * _spin)
		_spin = -_spin


var _trod := Vector2.ZERO          # 방금 전의 자리

func _step_on_trap() -> void:
	if not world.snares.is_empty() and float(_k["r"]) >= 6.0 and lift < 0.1:
		Snares.tread(world, self, _trod)
	_trod = position
	_trap_cd -= get_process_delta_time()
	if _trap_cd > 0.0 or float(_k["r"]) < 6.0 or lift > 0.1 or not world.traps.has(world.cell_of(position)):
		return
	_trap_cd = 1.0
	Sfx.play("trap", position)
	hurt(world.trigger_trap(world.cell_of(position)), position, false)
	stun = 3.0                      # 발이 묶여요


func _face(world_dir: Vector2) -> void:
	if world_dir != Vector2.ZERO:
		look = Vector2(world_dir.x - world_dir.y, world_dir.x + world_dir.y)


## 날아가는 중. 멀리 가서 트인 땅에 다시 내려앉아요
func _fly(delta: float) -> void:
	_t += delta
	if _t < 0.0:
		return
	moving = true
	fast = true
	anim_phase += delta * 21.0
	var landing := _t > 3.2
	position += _way * float(_k["run"]) * delta * clampf(_t * 2.5, 0.25, 1.0)
	_way = _way.rotated(sin(_t * 1.3 + herd) * 0.25 * delta)
	_face(_way)
	if not landing:
		lift = move_toward(lift, 3.4, delta * 2.6)
		return
	# 내려앉을 만한 데가 나오면 내려와요
	var ground := world.is_open(world.cell_of(position)) and position.distance_to(player.position) > 420.0
	if ground or lift < 1.6 and world.roof_of(world.cell_of(position)) == 0:
		lift = move_toward(lift, 0.0, delta * 1.6)
		if lift <= 0.0:
			if world.can_stand(position, _k["r"], 0):
				home = position
				_rest()
			else:
				lift = 0.4
	else:
		lift = move_toward(lift, 3.0, delta * 2.0)


# ---------------------------------------------------------------- 다치고 쓰러지기

func hurt(amount: float, from_pos: Vector2 = Vector2.INF, _alert: bool = true) -> void:
	if state == State.DEAD:
		return
	health -= amount
	hurt_flash = 0.2
	get_tree().call_group("fx_view", "burst", position, lift, Color("9c2020"), 3 if float(_k["r"]) < 7.0 else 7)
	if health <= 0.0:
		_fall()
		return
	var from := from_pos if from_pos.is_finite() else position + Vector2.from_angle(randf() * TAU)
	if from_pos.is_finite():
		push(from_pos, 8.0, 0.12)
	# 내가 때렸으면 곁의 무리까지 성을 내요
	if _k["mind"] in ["boar", "pack", "stalker"] and from_pos.is_finite() and from_pos.distance_to(player.position) < 60.0:
		_angry = WRATH
		for a: Animal in _mates():
			if a.position.distance_to(position) < 520.0:
				a._angry = maxf(a._angry, WRATH * 0.75)
	match _k["mind"]:
		"boar":
			_say("squeal", -4.0)
			if health < max_health * 0.25:
				startle(from)
			elif _angry > 0.0 and state != State.HUNT:
				_threaten(player, 0.5)      # 달아나던 중이라도 돌아서요
		"pack":
			_say("yelp", -3.0)
			_fear += amount / max_health * 0.7
			for a: Animal in _mates():
				a._fear += 0.12
			if health < max_health * 0.35:
				_run_from(from)
				_t = 8.0
		"stalker":
			_say("growl")
			_fear += amount / max_health * 1.6
			if health < max_health * 0.4:
				_foe = null
				_run_from(from)
				_t = 16.0
		"dog":
			Sfx.play("yelp", position, -3.0)
			if rec.is_empty() or health < max_health * 0.3:
				_run_from(from)
		_:
			startle(from)


func _fall() -> void:
	state = State.DEAD
	_age = 0.0
	anim = ""
	remove_from_group("prey")
	lift = 0.0
	if not rec.is_empty():
		get_tree().call_group("ranch", "fell", self)
	match _k["mind"]:
		"pack", "dog", "stalker": _say("yelp")
		"farm": Sfx.play(Ranch.FARM[kind]["call"], position)
		"boar": _say("squeal")
		_: Sfx.play("land", position, -6.0)
	get_tree().call_group("fx_view", "stain", position, clampf(float(_k["body"]) * 1.1, 4.0, 18.0))
	for a: Animal in _mates():
		if a._k["mind"] == "pack":
			a._fear += 0.55
		else:
			a._run_from(position)
			a._t = 5.0
	if meat <= 0:
		_age = CARCASS_TIME - 60.0


## 처음부터 쓰러져 있던 것으로 (맹수가 먹다 남긴 것)
func leave_dead() -> void:
	state = State.DEAD
	health = 0.0
	remove_from_group("prey")
	get_tree().call_group("fx_view", "stain", position, 12.0)


func push(from_pos: Vector2, distance: float, seconds: float) -> void:
	if state == State.DEAD or state == State.FLY:
		return
	var heavy: float = _k.get("heavy", 1.0)
	distance *= heavy
	seconds *= heavy
	stun = maxf(stun, seconds)
	if heavy > 0.5:
		_bite = -1.0
	var away := (position - from_pos).normalized()
	for i in 6:
		var next := position + away * distance * clampf(10.0 / float(_k["r"]), 0.5, 1.4) / 6.0
		if not world.can_stand(next, _k["r"], 0):
			break
		position = next


## 피가 빠져요 (woods.gd). 다 빠지면 쓰러져요
func bleed(amount: float) -> void:
	health -= amount
	if health <= 0.0 and state != State.DEAD:
		_fall()


var trod := 0.0                   # 마지막 발자국에서 얼마나 걸었는지


## 쓰러진 짐승을 손질해요. blade = 날붙이가 있는지 (없으면 절반만 건져요). 나온 음식의 수를 돌려줘요
func butcher(blade: bool) -> int:
	var n := meat if blade else ceili(meat * 0.5)
	meat = 0
	return n


func rotten() -> bool:
	return state == State.DEAD and (_age > CARCASS_TIME or meat <= 0 and _k["meat"] > 0)
