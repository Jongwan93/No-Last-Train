class_name Roofgun
extends RefCounted
## 지붕 기관총. 받침(plating.gd의 gunmount)을 세우고 가진 기관총을 얹어요. 차에는 v.mg = {"id", "mag", "left", "mods"}로 들어 있어요.
## 오른쪽 버튼을 누르고 있으면 지붕 구멍으로 몸을 내밀고 쏴요. 그동안은 핸들을 못 잡아서 차가 저 혼자 굴러가다 서고, 몸이 드러나요.
## 같이 탄 사람이 있으면 내가 모는 동안 그 사람이 올라가서, 달려드는 놈만 골라 쏴요. 탄은 내 가방에서 나가요.

## 차마다 받침의 자리 [앞뒤(칸), 높이(픽셀)] (tools/art/armor_parts.gd의 mounts()가 센 것)
const MOUNT := {"car": [-0.29, 38.5], "suv": [-0.56, 45.8], "compact": [-0.35, 40.3], "pickup": [-0.02, 48.9], "van": [-0.39, 52.3], "ambulance": [-0.61, 69.7], "camper": [0.13, 72.3], "truck": [-0.64, 82.7], "bus": [2.08, 74.6], "jeep": [-0.19, 48.4], "armytruck": [1.54, 67.1]}
const TURN := 3.4                 # 1초에 도는 각도
const WAIST := 27.0               # 지붕 밑에 가려지는 아랫몸의 높이 (픽셀)
const BARED := 0.45               # 몸을 내밀었을 때 손이 닿는 비율


static func can(kind: String) -> bool:
	return MOUNT.has(kind)


static func spot(v: Vehicle) -> Vector2:
	return v.position + v.heading * float(MOUNT[v.kind][0]) * WorldMap.TILE


static func stats(v: Vehicle) -> Dictionary:
	if not v.has_meta("mg") or v.get_meta("mg")[0] != v.mg["id"]:
		v.set_meta("mg", [v.mg["id"], Arsenal.tuned(Gear.WEAPONS[v.mg["id"]], v.mg.get("mods", {}))])
	return v.get_meta("mg")[1]


## 얹기와 내리기 (bench.gd의 일과 같은 모양)
static func jobs(p: Player, v: Vehicle) -> Array:
	var out: Array = []
	if Plating.on(v, "roof") != "gunmount":
		return out
	if not v.mg.is_empty():
		var id: String = v.mg["id"]
		out.append({"name": "%s 내리기" % Gear.WEAPONS[id]["name"], "icon": "w:" + id, "cost": {}, "secs": 6.0, "sound": "clatter", "note": "받침에서 풀어 도로 든다", "car": v, "piece": "gunmount", "gun": false,
			"why": "같은 것을 이미 가지고 있다" if p.weapons.has(id) else "", "done": func(_b: String) -> void: take(p, v)})
		return out
	for id: String in p.weapons:
		if Gear.WEAPONS[id].get("kind", "") == "mg":
			out.append({"name": "%s 얹기" % Gear.WEAPONS[id]["name"], "icon": "w:" + id, "cost": {}, "secs": 8.0, "sound": "clatter", "note": "오른쪽 버튼을 누르고 있으면 지붕으로 몸을 내밀고 쏜다. 동료가 타면 대신 맡는다", "car": v, "piece": "gunmount", "gun": true,
				"done": func(_b: String) -> void: put(p, v, id)})
	return out


static func put(p: Player, v: Vehicle, id: String) -> void:
	if not p.weapons.has(id) or not v.mg.is_empty():
		return
	v.mg = {"id": id, "mag": int(p.mags.get(id, 0)), "left": int(p.weapons[id]), "mods": p.gun_mods.get(id, {}).duplicate()}
	v.used = true
	v.aim = v.heading.angle()
	p._lose_weapon(id)
	p.mags.erase(id)
	p.gun_mods.erase(id)
	p._tuned.erase(id)
	p.message.emit("%s 지붕에 얹었다" % Items.ko(Gear.WEAPONS[id]["name"], "을를"))


static func take(p: Player, v: Vehicle) -> void:
	if v.mg.is_empty() or p.weapons.has(v.mg["id"]):
		return
	var id: String = v.mg["id"]
	p.give_weapon(id)
	p.weapons[id] = int(v.mg["left"])
	p.mags[id] = int(v.mg["mag"])
	if not v.mg["mods"].is_empty():
		p.gun_mods[id] = v.mg["mods"].duplicate()
		p._tuned.erase(id)
	v.mg = {}
	v.used = true
	p.message.emit("%s 도로 내렸다" % Items.ko(Gear.WEAPONS[id]["name"], "을를"))


## 저장에서
static func load(d: Dictionary) -> Dictionary:
	if not Gear.WEAPONS.has(d.get("id", "")):
		return {}
	return {"id": String(d["id"]), "mag": int(d["mag"]), "left": int(d["left"]), "mods": d.get("mods", {}).duplicate()}


# ---------------------------------------------------------------- 쏘기

## 모는 동안 프레임마다. want = 내가 몸을 내밀려고 하는지. 내가 올라가 있으면 참을 돌려줘요
static func tick(p: Player, v: Vehicle, delta: float, want: bool) -> bool:
	v.gunner = null
	if v.mg.is_empty() or v.broken():
		return false
	if v.mg_load > 0.0:
		v.mg_load -= delta
		if v.mg_load <= 0.0:
			_fill(p, v)
	if want:
		v.gunner = p
		var to := p.world.from_iso(p.get_global_mouse_position())
		var way := (to - spot(v)).angle()
		v.aim = rotate_toward(v.aim, way, delta * TURN)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and absf(angle_difference(v.aim, way)) < 0.16:
			shoot(p, v)
		return true
	var mate := _mate(p)
	if mate == null:
		return false
	v.gunner = mate
	var foe := _foe(p, v)
	if foe == null:
		v.aim = rotate_toward(v.aim, v.heading.angle(), delta * TURN * 0.4)
		return false
	var to_foe := (foe.position - spot(v)).angle()
	v.aim = rotate_toward(v.aim, to_foe, delta * TURN * 0.8)
	if absf(angle_difference(v.aim, to_foe)) < 0.07:
		shoot(p, v)
	return false


static func _mate(p: Player) -> Friend:
	for f: Friend in p.company.mates() if p.company != null else []:
		if f.inside and f.health > 28.0:
			return f
	return null


## 동료가 쏠 놈: 이미 달려드는 것 가운데 가장 가까운 것. 가만있는 놈을 깨우지는 않아요
static func _foe(p: Player, v: Vehicle) -> Node2D:
	var best: Node2D = null
	var near := 520.0
	for z: Node2D in p.get_tree().get_nodes_in_group("zombies") + p.get_tree().get_nodes_in_group("raiders"):
		if z is Zombie and z.state != Zombie.State.CHASE or int(z.get("level")) != v.level:
			continue
		var d: float = z.position.distance_to(v.position)
		if d < near and p.world.sight_clear(v.position, z.position):
			near = d
			best = z
	return best


## 한 발. 받침에 물려 있어서 손에 들었을 때보다 덜 튀지만, 달리면 흔들려요
static func shoot(p: Player, v: Vehicle) -> void:
	if v.reload > 0.0 or v.mg_load > 0.0:
		return
	var w := stats(v)
	if int(v.mg["mag"]) <= 0:
		if p.ammo.get(w["ammo"], 0) <= 0:
			v.reload = 0.6
			Sfx.play("empty", v.position)
			if v.gunner == p:
				p.message.emit("%s 없다" % Items.ko(Arsenal.AMMO[w["ammo"]]["name"], "이가"))
			return
		reload(p, v)
		return
	v.mg["mag"] = int(v.mg["mag"]) - 1
	v.reload = w["cooldown"]
	v.used = true
	Sfx.play("quiet" if w["quiet"] else w["sound"], v.position, w["db"], w["pitch"])
	p.world.make_noise(v.position, w["noise"])
	p.get_tree().call_group("fx_shake", "shake", 1.2)
	var wide: float = w["spread"] * 0.8 + 0.05 * minf(1.0, absf(v.speed) / 600.0) + (0.02 if v.gunner != p else 0.0)
	var d := Vector2.from_angle(v.aim + randf_range(-wide, wide))
	var from := spot(v)
	var end := v._first_wall(from, from + d * float(w["range"])) if v.level == 0 else from + d * float(w["range"])
	var far := from.distance_to(end)
	var hits: Array = []
	for z: Node2D in p._foes():
		var to := z.position - from
		var along := to.dot(d)
		if along > 0.0 and along < far and absf(to.cross(d)) < 16.0 * (maxf(1.0, z.size()) if z is Zombie else 1.0) and int(z.get("level")) == v.level:
			hits.append([along, z])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(hits.size(), int(w["pierce"])):
		var z: Node2D = hits[i][1]
		if i == int(w["pierce"]) - 1:
			end = z.position
		z.call("hurt", w["damage"] * (p.perk_f("gun_damage", 1.0) if v.gunner == p else 0.85) * pow(0.8, i), from)
		if v.gunner == p:
			p.gain_tree_xp("combat", 3.0)
	p.get_tree().call_group("fx_view", "tracer", from + d * 56.0, end, v.height() + MOUNT[v.kind][1] / WorldMap.LOW_H - 0.4)


static func reload(p: Player, v: Vehicle) -> void:
	var w := stats(v)
	if v.mg_load > 0.0 or int(v.mg["mag"]) >= int(w["mag"]) or p.ammo.get(w["ammo"], 0) <= 0:
		return
	v.mg_load = w["reload"]
	Sfx.play("reload", v.position)


static func _fill(p: Player, v: Vehicle) -> void:
	var w := stats(v)
	var n := mini(int(w["mag"]) - int(v.mg["mag"]), int(p.ammo.get(w["ammo"], 0)))
	p.ammo[w["ammo"]] = int(p.ammo.get(w["ammo"], 0)) - n
	v.mg["mag"] = int(v.mg["mag"]) + n
	v.mg_load = 0.0
