class_name Lures
extends Node
## 소리로 꾀어내는 것들. 던지거나 내려놓으면 잠시 뒤 시끄럽게 울려서 좀비를 그쪽으로 불러요.
## 나를 똑똑히 보고 쫓아오는 놈은 안 속지만, 놓치고 두리번거리는 놈과 어슬렁거리는 놈은 소리 쪽으로 가요.

## wait = 던지고 나서 울리기까지, long = 울리는 시간, noise = 소리가 퍼지는 거리, beat = 소리 사이의 간격
const KINDS := {
	"alarmclock": {"wait": 7.0, "long": 26.0, "noise": 430.0, "beat": 0.55, "sound": "ring", "color": "d8473c"},
	"firecracker": {"wait": 1.8, "long": 5.5, "noise": 680.0, "beat": 0.16, "sound": "crack", "color": "c23b2a"},
	"noisemaker": {"wait": 3.0, "long": 75.0, "noise": 520.0, "beat": 0.9, "sound": "clang", "color": "8f8a5a"},
	"molotov": {"wait": 0.0, "long": 0.0, "noise": 420.0, "beat": 1.0, "sound": "glass", "color": "d87a2a"},
	"glassbottle": {"wait": 0.0, "long": 0.0, "noise": 330.0, "beat": 1.0, "sound": "glass", "color": "5f8a6a"},
}
const REACH := 360.0              # 던질 수 있는 거리
const FLY := 0.55
const NOISE_HORN := 820.0

var world: WorldMap
var player: Player
var live: Array = []              # {"kind", "from", "at", "fly", "wait", "left", "beat", "floor", "bash"}


func throw(kind: String, target: Vector2) -> void:
	var from := player.position
	var at := landing(target)
	live.append({"kind": kind, "from": from, "at": at, "fly": 0.0, "wait": KINDS[kind]["wait"], "left": KINDS[kind]["long"],
		"beat": 0.0, "call": 0.0, "floor": world.floors.now, "bash": 0.0})
	player.add_item(kind, -1)
	Sfx.play("swing", from)


## 실제로 떨어지는 자리. 벽이나 닫힌 문에 막히면 그 앞에 떨어져요
func landing(target: Vector2) -> Vector2:
	var way := (target - player.position).limit_length(REACH * player.perk_f("throw", 1.0))
	var at := player.position
	for i in 24:
		var next := player.position + way * (i + 1) / 24.0
		if not world.sight_clear(player.position, next) or not world.inside(world.cell_of(next)):
			break
		at = next
	return at


func _process(delta: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		var l: Dictionary = live[i]
		var k: Dictionary = KINDS[l["kind"]]
		if l["fly"] < 1.0:
			l["fly"] = minf(1.0, l["fly"] + delta / FLY)
			if l["fly"] >= 1.0:
				_land(l)
			continue
		if l["wait"] > 0.0:
			l["wait"] -= delta
			continue
		l["left"] -= delta
		if l["left"] <= 0.0:
			live.remove_at(i)
			continue
		l["beat"] -= delta
		if l["beat"] <= 0.0:
			l["beat"] = k["beat"] * randf_range(0.8, 1.2)
			Sfx.play(k["sound"], l["at"], 1.0)
		l["call"] -= delta
		if l["call"] <= 0.0:
			l["call"] = 1.2
			world.make_noise(l["at"], k["noise"])
			# 좀비가 둘러싸면 밟혀서 부서져요.
			for z: Node2D in get_tree().get_nodes_in_group("zombies"):
				if z.position.distance_to(l["at"]) < 40.0:
					l["bash"] += 1.0
			if l["bash"] > 14.0:
				Sfx.play("break", l["at"])
				live.remove_at(i)


func _land(l: Dictionary) -> void:
	var at: Vector2 = l["at"]
	if l["kind"] == "molotov":
		Sfx.play("glass", at)
		player.fire.splash(at)
		return
	if l["kind"] != "glassbottle":
		Sfx.play("land", at, -6.0)
		world.make_noise(at, 70.0)
		return
	Sfx.play("glass", at)
	world.make_noise(at, KINDS["glassbottle"]["noise"])
	get_tree().call_group("fx_view", "burst", at, 0.0, Color("9ad0b0"), 6)
	for z: Node2D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders"):
		if z.position.distance_to(at) < 26.0 and z.level == player.level:
			z.hurt(9.0, player.position)
			break


const NOISE_YELL := 620.0
var _hoarse := 0.0                # 다음에 소리 지를 수 있을 때까지

## 소리를 질러 저들을 불러요. 사람들 곁이 아니라 내 쪽으로 끌 때 써요
func yell() -> void:
	if world.now < _hoarse:
		return
	_hoarse = world.now + 1.4
	Sfx.play("shout", player.position, 2.0, 1.12 if player.lady else 0.95)
	player.vit.loud = 5.0
	world.make_noise(player.position, NOISE_YELL)
	player.yelled = 0.9


## 에어혼: 손에 들고 바로 울려요. 여섯 번쯤 쓰면 비어요
func honk() -> String:
	Sfx.play("airhorn", player.position, 4.0)
	world.make_noise(player.position, NOISE_HORN)
	if randf() < 0.17:
		player.add_item("airhorn", -1)
		return "피식, 에어혼이 비었다"
	return ""


func draw_on(v: IsoView) -> void:
	for l: Dictionary in live:
		if l["floor"] != world.floors.now:
			continue
		var k: float = l["fly"]
		var at: Vector2 = v._iso(l["from"].lerp(l["at"], k))
		if not v._view.has_point(at):
			continue
		v._m.poly(v._ellipse(at, 5.0, 2.5), Color(0, 0, 0, 0.35))
		var up := Vector2(0, -sin(k * PI) * 46.0 - (1.0 - k) * 24.0 - 3.0)
		var shake := sin(v._time * 60.0) * 1.4 if k >= 1.0 and l["wait"] <= 0.0 else 0.0
		var c := at + up + Vector2(shake, 0)
		var col := Color(String(KINDS[l["kind"]]["color"]))
		if l["kind"] == "firecracker":
			v._m.line(c + Vector2(-5, 0), c + Vector2(5, -2), col, 4.0)
			if k >= 1.0 and l["wait"] <= 0.0 and randf() < 0.5:
				v._m.circle(c + Vector2(randf_range(-9, 9), randf_range(-9, 3)), randf_range(2.0, 4.5), Color("ffe08a"))
		elif l["kind"] in ["glassbottle", "molotov"]:
			v._m.line(c + Vector2(0, 3), c + Vector2(0, -7), col, 4.0)
		else:
			v._m.circle(c + Vector2(0, -3), 5.5, col.darkened(0.35))
			v._m.circle(c + Vector2(0, -3), 4.2, Color("e8e4d8") if l["kind"] == "alarmclock" else col)
			v._m.line(c + Vector2(0, -3), c + Vector2(0, -6), Color("26282b"), 1.2)
	# 던질 자리: 손에 들고 있을 때만 바닥에 흐린 동그라미
	if player.throwing != "" and player.vehicle == null:
		var p: Vector2 = v._iso(landing(world.from_iso(player.pointer())))
		var ring: PackedVector2Array = v._ellipse(p, 11.0, 5.5)
		for i in ring.size():
			v._m.line(ring[i], ring[(i + 1) % ring.size()], Color(1, 1, 1, 0.28), 1.4)
