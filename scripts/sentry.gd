class_name Sentry
extends Node
## 저절로 쏘는 총: 문 곁의 높은 기둥에 다는 것, 앞마당에 세우는 것, 차 지붕에 박는 것.
## 땅의 것은 장치(fixture.gd의 "gategun", "yardgun")이고, 차의 것은 덧대기(plating.gd의 "autogun")예요.
## 저마다 제 탄통이 있어서 손으로 채워요. 남은 탄은 장치의 "n", 차는 armor["roof"][2]. 전기가 없으면 멈춰요.

## reach = 닿는 거리, every = 쏘는 사이, cap = 탄통에 드는 수, up = 총구의 높이(픽셀), cone = 퍼지는 각도(산탄), hp = 버티는 힘, pull = 밀어내는 거리
const GUNS := {
	"gategun": {"name": "정문 터렛", "ammo": "9mm", "reach": 400.0, "every": 0.6, "hurt": 36.0, "cap": 200, "up": 92.0, "noise": 300.0, "sound": "gunshot", "db": -8.0, "pitch": 1.0, "head": "h_gunhead", "turn": 3.2, "power": 3.5},
	"yardgun": {"name": "앞마당 터렛", "ammo": "shell", "reach": 205.0, "every": 1.15, "hurt": 62.0, "cap": 60, "up": 27.0, "noise": 420.0, "sound": "shotgun", "db": -5.0, "pitch": 0.95, "head": "h_shothead", "turn": 4.2, "cone": 0.24, "pull": 34.0, "hp": 260.0, "power": 3.0},
	"autogun": {"name": "지붕 자동 터렛", "ammo": "556", "reach": 380.0, "every": 0.42, "hurt": 42.0, "cap": 150, "up": 7.0, "noise": 380.0, "sound": "rifle", "db": -7.0, "pitch": 1.05, "head": "h_gunhead", "turn": 3.8, "power": 0.0},
}
const LOW := 20                   # 이만큼 남으면 깜빡여요
const BEAT := 0.12                # 겨누는 놈을 다시 고르는 사이
const TOUCH := 50.0               # 좀비의 손이 앞마당 터렛에 닿는 거리
const DRAIN := 0.0012             # 차 배터리가 한 발에 주는 만큼

var main: Node
var world: WorldMap
var player: Player
var aim := {}                     # 칸 → 지금 겨눈 각도 (저장 안 해요)
var _cool := {}
var _look := {}
var _mark := {}
var _feed := 0.0
static var spots := {}             # 켜져 있는 앞마당 터렛의 칸들. 좀비가 물어봐요


func _process(delta: float) -> void:
	if world.floors.now > 0 or world.deep:
		return
	spots.clear()
	for c: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[c]
		if f["type"] != "U" or not GUNS.has(f["kind"]):
			continue
		if f["kind"] == "yardgun":
			spots[c] = true
		_stand(c, f, delta)
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if on(v):
			_ride(v, delta)
	_feed -= delta
	if _feed <= 0.0:
		_feed = 8.0
		_refill()


## 총기 전문가가 살면 창고의 9mm 탄으로 정문 터렛을 알아서 채워요
func _refill() -> void:
	if not Experts.has("gunsmith") or player.stash_ammo <= 0:
		return
	for c: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "U" and f["kind"] == "gategun" and world.zone_of(c) >= 0 and int(f["n"]) < GUNS["gategun"]["cap"] / 2:
			var n := mini(player.stash_ammo, int(GUNS["gategun"]["cap"]) - int(f["n"]))
			player.stash_ammo -= n
			f["n"] = float(int(f["n"]) + n)


# ---------------------------------------------------------------- 겨누고 쏘기

func _stand(c: Vector2i, f: Dictionary, delta: float) -> void:
	var g: Dictionary = GUNS[f["kind"]]
	if not f["on"] or not f["powered"] or int(f["n"]) <= 0:
		_mark.erase(c)
		return
	var at := world.center_of(c)
	var high: bool = f["kind"] == "gategun"
	var foe := _pick(c, delta, func() -> Node2D: return seek(at, g["reach"], high, false))
	if not aim.has(c):
		aim[c] = Vector2(Movers.SIDES[int(f["rot"])]).angle()
	if _turn(c, g, at, foe, delta):
		f["n"] = float(int(f["n"]) - int(not Experts.has("gunsmith") or randf() < 0.65))
		_shoot(g, at, foe, 1.3 if Experts.has("gunsmith") else 1.0, float(g["up"]) / WorldMap.LOW_H - 0.35, high)


func _ride(v: Vehicle, delta: float) -> void:
	var g: Dictionary = GUNS["autogun"]
	if v.broken() or not awake(v) or rounds(v) <= 0 or v.part("battery") <= 0.03:
		_mark.erase(v)
		return
	var at := Roofgun.spot(v)
	var foe := _pick(v, delta, func() -> Node2D: return seek(at, g["reach"], true, true, v.level))
	if not aim.has(v):
		aim[v] = v.heading.angle()
	if foe == null and not aim.is_empty():
		aim[v] = rotate_toward(aim[v], v.heading.angle(), delta * 1.2)
		return
	if _turn(v, g, at, foe, delta):
		v.armor["roof"][2] = rounds(v) - 1
		v.used = true
		if v.motor():
			v.drain(DRAIN)
		_shoot(g, at, foe, 1.0, v.height() + (Roofgun.MOUNT[v.kind][1] + 14.0) / WorldMap.LOW_H - 0.4, true)


## 겨눌 놈을 이따금만 새로 골라요
func _pick(who: Variant, delta: float, find: Callable) -> Node2D:
	_look[who] = _look.get(who, 0.0) - delta
	if _look[who] <= 0.0:
		_look[who] = BEAT + randf() * 0.05
		_mark[who] = find.call()
	var foe: Variant = _mark.get(who)
	return foe if foe != null and is_instance_valid(foe) and not foe.is_queued_for_deletion() else null


## 그쪽으로 돌려요. 다 돌았고 쏠 때가 됐으면 참
func _turn(who: Variant, g: Dictionary, at: Vector2, foe: Node2D, delta: float) -> bool:
	_cool[who] = _cool.get(who, 0.0) - delta
	if foe == null:
		return false
	var way := (foe.position - at).angle()
	aim[who] = rotate_toward(aim[who], way, delta * float(g["turn"]))
	if _cool[who] > 0.0 or absf(angle_difference(aim[who], way)) > 0.1:
		return false
	_cool[who] = g["every"]
	return true


func _shoot(g: Dictionary, at: Vector2, foe: Node2D, k: float, lift: float, high: bool) -> void:
	Sfx.play(g["sound"], at, g["db"], g["pitch"])
	world.make_noise(at, g["noise"])
	var way := (foe.position - at).normalized()
	get_tree().call_group("fx_view", "tracer", at + way * 34.0, foe.position, lift)
	var hits: Array = [foe]
	if g.has("cone"):
		for z: Node2D in foes(0):
			var to := z.position - at
			if z != foe and to.length() < float(g["reach"]) and absf(way.angle_to(to)) < float(g["cone"]) and sees(world, at, z.position, high):
				hits.append(z)
				get_tree().call_group("fx_view", "tracer", at + way * 34.0, z.position, lift)
	for z: Node2D in hits.slice(0, 5):
		z.call("hurt", float(g["hurt"]) * k * (lerpf(1.0, 0.55, clampf(z.position.distance_to(at) / float(g["reach"]), 0.0, 1.0)) if g.has("cone") else 1.0), at, false)
		if g.has("pull") and is_instance_valid(z) and z.has_method("push"):
			z.call("push", at, g["pull"], 0.35)


func foes(level: int) -> Array:
	return (get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders")).filter(func(z: Node2D) -> bool: return int(z.get("level")) == level and not z.is_queued_for_deletion())


## 닿는 거리에서 가장 가까운 놈. chasing = 달려드는 놈과 코앞의 놈만 (차의 터렛은 잠든 놈을 깨우지 않아요)
func seek(at: Vector2, reach: float, high: bool, chasing: bool, level := 0) -> Node2D:
	var best: Node2D = null
	var near := reach
	for z: Node2D in foes(level):
		var d := z.position.distance_to(at)
		if d >= near or chasing and z is Zombie and z.state != Zombie.State.CHASE and d > 110.0:
			continue
		if sees(world, at, z.position, high) if level == 0 else true:
			near = d
			best = z
	return best


## 총구에서 보이는지. high = 높이 달려서 담과 울타리와 모래주머니 너머를 내려다봐요. 집의 벽은 누구도 못 뚫어요
static func sees(w: WorldMap, a: Vector2, b: Vector2, high: bool) -> bool:
	if not high:
		return w.sight_clear(a, b, true)
	var n := maxi(1, ceili(a.distance_to(b) / 12.0))
	var last := w.cell_of(a)
	for i in range(1, n + 1):
		var c := w.cell_of(a.lerp(b, float(i) / n))
		if c == last:
			continue
		if not w.joined(last, c) and (_roofed(w, last) or _roofed(w, c)):
			return false
		last = c
		if i < n and "#H".contains(w.tile_at(c)) and _roofed(w, c):
			return false
	return true


static func _roofed(w: WorldMap, c: Vector2i) -> bool:
	return w.building_at(c) >= 0 or w.roof_of(c) > 0 or w.slabs.get(c, {}).has("roof")


# ---------------------------------------------------------------- 땅에 세운 것

## 세울 수 없는 까닭. 정문 터렛은 문이나 대문, 바리케이드 곁에만
static func why_not(w: WorldMap, kind: String, cell: Vector2i) -> String:
	if kind == "gategun" and not by_gate(w, cell):
		return "문이나 대문 바로 곁에 세워야 한다"
	for c: Vector2i in w.facilities:
		if (c - cell).length() < 2.5 and GUNS.has(Fixture.at(w, c).get("kind", "")):
			return "이미 가까이에 하나 있다"
	return ""


static func by_gate(w: WorldMap, cell: Vector2i) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			var c := cell + Vector2i(x, y)
			if "do".contains(w.tile_at(c)) and w.inside(c) or w.tile_at(c) == "B" or Carpentry.door_at(w, c) != Carpentry.NONE:
				return true
	return false


## E키가 지금 무슨 일을 하는지: fix 고치기, load 탄 채우기, off 끄기, on 켜기
static func duty(p: Player, f: Dictionary) -> String:
	var g: Dictionary = GUNS[f["kind"]]
	if g.has("hp") and f["hp"] < 0.65 * float(g["hp"]) and Masonry.can(p, {"scrap": 2}):
		return "fix"
	if int(f["n"]) < int(g["cap"]) and int(p.ammo.get(g["ammo"], 0)) > 0 and (int(f["n"]) < int(g["cap"]) * 0.8 or not f["on"]):
		return "load"
	return "off" if f["on"] else "on"


static func hint(p: Player, f: Dictionary) -> String:
	var g: Dictionary = GUNS[f["kind"]]
	var act: String = {"fix": "E: 고철로 고치기", "load": "E: 탄 채우기", "off": "E: 끄기", "on": "E: 켜기"}[duty(p, f)]
	return act + "   " + ("전기 없음   " if not f["powered"] else ("%s 없음   " % Arsenal.AMMO[g["ammo"]]["name"] if int(f["n"]) <= 0 else ("탄이 얼마 안 남았다   " if int(f["n"]) <= LOW else "")))


static func use(p: Player, f: Dictionary) -> void:
	if p.busy_hands():
		return
	var g: Dictionary = GUNS[f["kind"]]
	var spot := p.near_cell
	match duty(p, f):
		"fix":
			p.begin_chore(5.0, func() -> void:
				if p.world.facilities.get(spot) == f and Masonry.can(p, {"scrap": 2}):
					Masonry.pay(p, {"scrap": 2})
					f["hp"] = float(g["hp"])
					p.world.touch(spot)
					p.message.emit("다시 똑바로 섰다"), "hammer")
		"load":
			p.begin_chore(2.6, func() -> void:
				if p.world.facilities.get(spot) != f:
					return
				var n := mini(int(p.ammo.get(g["ammo"], 0)), int(g["cap"]) - int(f["n"]))
				p.ammo[g["ammo"]] = int(p.ammo.get(g["ammo"], 0)) - n
				f["n"] = float(int(f["n"]) + n)
				f["on"] = true
				Sfx.play("reload", p.position)
				p.message.emit("%s %d발을 채웠다" % [Arsenal.AMMO[g["ammo"]]["name"], n] if f["powered"] else "탄은 채웠는데 전기가 안 들어온다"), "clatter")
		_:
			f["on"] = not f["on"]
			Sfx.play("ui", p.position)
			p.message.emit("총구가 고개를 든다" if f["on"] else "총구가 고개를 숙인다")
			p.world.touch(spot)


## 걷을 때 남은 탄을 돌려받아요
static func unload(p: Player, f: Dictionary) -> void:
	var g: Dictionary = GUNS[f["kind"]]
	if int(f["n"]) > 0:
		p.ammo[g["ammo"]] = int(p.ammo.get(g["ammo"], 0)) + int(f["n"])
		f["n"] = 0.0


## 손이 닿는 곳의 앞마당 터렛. 좀비가 두드려요
static func within(w: WorldMap, pos: Vector2) -> Vector2i:
	for c: Vector2i in spots:
		if pos.distance_squared_to(w.center_of(c)) < TOUCH * TOUCH and w.facilities.has(c):
			return c
	return Fixture.NONE


static func hit(w: WorldMap, c: Vector2i, amount: float) -> void:
	var f := Fixture.at(w, c)
	if f.is_empty():
		return
	f["hp"] -= amount
	w.jolted.emit(c, clampf(0.6 + amount / 25.0, 0.6, 2.0))
	if f["hp"] > 0.0:
		return
	var left := {"scrap": 3, "part": 2}
	if int(f["n"]) > 0:
		left["ammo:" + GUNS[f["kind"]]["ammo"]] = int(f["n"])
	spots.erase(c)
	w.remove_facility(c)
	w.drop_loot(c, 0, left)
	Sfx.play("clatter", w.center_of(c), 3.0)
	w.make_noise(w.center_of(c), 320.0)
	w.sentry_down.emit(c)


# ---------------------------------------------------------------- 차 지붕의 것

static func on(v: Vehicle) -> bool:
	return Plating.on(v, "roof") == "autogun"


static func rounds(v: Vehicle) -> int:
	return int(v.armor["roof"][2]) if v.armor["roof"].size() > 2 else 0


static func awake(v: Vehicle) -> bool:
	return bool(v.armor["roof"][3]) if v.armor["roof"].size() > 3 else true


static func set_awake(v: Vehicle, yes: bool) -> void:
	v.armor["roof"] = [v.armor["roof"][0], v.armor["roof"][1], rounds(v), yes]
	v.used = true


## 채운 수를 돌려줘요
static func load_car(p: Player, v: Vehicle) -> int:
	var g: Dictionary = GUNS["autogun"]
	var n := mini(int(p.ammo.get(g["ammo"], 0)), int(g["cap"]) - rounds(v))
	if n > 0:
		p.ammo[g["ammo"]] = int(p.ammo.get(g["ammo"], 0)) - n
		v.armor["roof"] = [v.armor["roof"][0], v.armor["roof"][1], rounds(v) + n, true]
		v.used = true
	return maxi(0, n)


## 차를 꾸미는 창에 나올 일들 (bench.gd의 일과 같은 모양)
static func jobs(p: Player, v: Vehicle) -> Array:
	if not on(v):
		return []
	var g: Dictionary = GUNS["autogun"]
	var why := "탄통이 가득 찼다" if rounds(v) >= int(g["cap"]) else ("5.56mm 탄이 없다" if int(p.ammo.get(g["ammo"], 0)) <= 0 else "")
	return [
		{"name": "터렛 탄 채우기", "icon": "ammo:556", "cost": {}, "secs": 3.0, "sound": "clatter", "note": "5.56mm 탄을 지붕의 탄통에 넣는다. 지금 %d발" % rounds(v), "car": v, "piece": "autogun", "why": why,
			"done": func(_b: String) -> void: p.message.emit("%s %d발을 채웠다" % [Arsenal.AMMO[g["ammo"]]["name"], load_car(p, v)])},
		{"name": "터렛 끄기" if awake(v) else "터렛 켜기", "icon": "battery", "cost": {}, "secs": 0.5, "sound": "ui", "note": "켜 두면 세워 둔 동안에도 다가오는 놈을 쏜다. 총소리가 난다", "car": v, "piece": "autogun", "why": "",
			"done": func(_b: String) -> void: set_awake(v, not awake(v))},
	]


# ---------------------------------------------------------------- 그리기

static func head(k: String, a: float) -> String:
	return "%s/%d" % [GUNS[k]["head"], posmod(roundi(a / TAU * 16.0), 16)]


static func draw(v: IsoView, cell: Vector2i, f: Dictionary, top: Vector2) -> void:
	var g: Dictionary = GUNS[f["kind"]]
	var me: Sentry = v.get_tree().get_first_node_in_group("sentry")
	var a: float = me.aim.get(cell, Vector2(Movers.SIDES[int(f["rot"])]).angle()) if me != null else 0.0
	var live: bool = f["on"] and f["powered"] and int(f["n"]) > 0
	var tone := Color.WHITE if f["hp"] >= 0.4 * float(g.get("hp", 1.0)) else Color(0.72, 0.66, 0.62)
	v._prop_art("h_gategun/%d" % (int(f["rot"]) % 4) if f["kind"] == "gategun" else "h_yardgun/0", top, tone)
	v._prop_art(head(f["kind"], a), top + Vector2(0, -float(g["up"]) + (0.0 if live else 2.0)), tone)
	if me != null and float(me._cool.get(cell, 0.0)) > float(g["every"]) - 0.07:
		flash(v, top + Vector2(0, -float(g["up"]) - 13.0), a, 40.0 if f["kind"] == "gategun" else 34.0)
	var blink := live and int(f["n"]) <= LOW and fmod(v._time, 0.8) < 0.4
	v._m.circle(top + Vector2(0, -float(g["up"]) - 27.0), 2.2, Color("6fdc6f") if live and not blink else (Color("ff6b5e") if f["on"] else Color("70757c")))


## 해가 땅에 눕히는 그림자 (sunshine.gd). 머리는 돌아가니까 앞을 본 모습으로만 눕혀요
static func cast(v: IsoView, m: IsoView.Mesh2, cell: Vector2i, f: Dictionary, lean: Vector2) -> void:
	if not GUNS.has(f.get("kind", "")) or not Art.has("h_yardgun/0"):
		return
	var at := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	Sunshine.lay(m, Art.at("h_gategun/%d" % (int(f["rot"]) % 4) if f["kind"] == "gategun" else "h_yardgun/0"), at, lean, Color.BLACK)
	Sunshine.lay(m, Art.at(head(f["kind"], 0.0)), at + lean * float(GUNS[f["kind"]]["up"]), lean, Color.BLACK)


## 총구의 불꽃. a = 지도에서 겨눈 각도
static func flash(v: IsoView, from: Vector2, a: float, long: float) -> void:
	var d := Vector2.from_angle(a) * long
	var at := from + Vector2(d.x - d.y, (d.x + d.y) * 0.5) * 0.95
	for i in 3:
		v._m.circle(at, 11.0 - i * 3.6, Color(1.0, 0.72 + i * 0.12, 0.32 + i * 0.26, 0.3 + i * 0.3))


## 차 지붕 위의 것 (iso_view.gd의 _roof_gun)
static func draw_car(v: IsoView, car: Vehicle, own: Color) -> void:
	var me: Sentry = v.get_tree().get_first_node_in_group("sentry")
	var at := v._iso(Roofgun.spot(car)) - Vector2(0, car.height() * WorldMap.LOW_H + float(Roofgun.MOUNT[car.kind][1]))
	v._prop_art("h_autobase/0", at, own)
	v._prop_art(head("autogun", me.aim.get(car, car.heading.angle()) if me != null else car.heading.angle()), at + Vector2(0, -7), own)
	if me != null and float(me._cool.get(car, 0.0)) > float(GUNS["autogun"]["every"]) - 0.07:
		flash(v, at + Vector2(0, -20), me.aim[car], 40.0)
	if awake(car):
		v._m.circle(at + Vector2(0, -34), 1.8, Color("6fdc6f") if rounds(car) > LOW else Color("ff6b5e"))
