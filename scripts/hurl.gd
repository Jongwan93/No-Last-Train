class_name Hurl
extends Node
## 한손 도끼 던지기 (도끼 갈래에서 한손 도끼를 고르면 배우는 "던지기"). 왼손이 비어 있고 겨누고 있을 때 휘두르면 던져요.
## 도끼는 돌면서 날아가 처음 맞는 놈에게 박히고, 그 자리에 떨어져요. 다시 주워야 해요.

const SPEED := 620.0
const FAR := 230.0
const NEAR := 15.0                # 이만큼 가까이 지나가면 맞아요
const SNATCH := 40.0              # 낚아채기가 닿는 거리
const HARD_THROW := 1.5           # 휘두를 때보다 이만큼 더 아파요

var world: WorldMap
var player: Player
var live: Array[Dictionary] = []   # 날아가는 것들
var lying: Array[Dictionary] = []  # 떨어진 것들: {"id", "at", "cell", "level", "floor"}


static func ready(p: Player, id: String) -> bool:
	return p.aiming and p.axes != null and id == p.equipped and p.off_hand == "" and p.vehicle == null \
		and Gear.arm(id) == "axe1" and p.arm_f("hurl", 0.0, "axe1") > 0.0


func toss(dir: Vector2, id: String) -> void:
	var p := player
	var w: Dictionary = Gear.WEAPONS[id]
	var cost: float = w["stamina"] * p.perk_f("melee_stamina", 1.0) * p.arm_f("tire", 1.0, "axe1")
	if p.stamina < cost:
		p.message.emit("스태미나가 부족하다")
		return
	p.stamina -= cost
	var left: int = p.weapons[id] - int(p.arm_f("hurl_wear", 1.0, "axe1"))
	live.append({"id": id, "at": p.position + dir * 12.0, "dir": dir, "far": FAR * p.arm_f("hurl_far", 1.0, "axe1"), "gone": 0.0, "hit": [], "left": left,
		"level": p.level, "floor": world.floors.now, "lift": p.lift,
		"dmg": w["damage"] * HARD_THROW * p.perk_f("melee_damage", 1.0) * p.arm_f("dmg", 1.0, "axe1") * p.arm_f("hurl_dmg", 1.0, "axe1") * (1.0 - 0.4 * p.arm_pain())})
	p._lose_weapon(id)
	for other: String in p.weapons:
		if Gear.arm(other) == "axe1":
			p._take_right(other)      # 다음 도끼를 바로 뽑아요
			break
	p._start_swing("hit", dir, 0.45)
	Sfx.play("whoosh", p.position, 0.0, 1.2)


func _process(delta: float) -> void:
	for a: Dictionary in live.duplicate():
		_fly(a, delta)
	if not lying.is_empty():
		_snatch()


func _fly(a: Dictionary, delta: float) -> void:
	var left := SPEED * delta
	while left > 0.0:
		var step := minf(left, 8.0)
		left -= step
		var next: Vector2 = a["at"] + a["dir"] * step
		if not world.reach_clear(a["at"], next, a["level"]) or a["level"] == 0 and not world.walkable(world.cell_of(next), 0):
			Sfx.play("thud", a["at"], 0.0)
			_land(a)
			return
		a["at"] = next
		a["gone"] += step
		if _meet(a) or a["gone"] >= a["far"]:
			_land(a)
			return


## 지나가며 맞은 놈. 더 못 뚫고 나가면 true
func _meet(a: Dictionary) -> bool:
	for z: Node2D in player._foes():
		if z in a["hit"] or z.get("level") != a["level"] or not Melee._up(z) or z is Raider and z.climb_t >= 0.0 or z.position.distance_to(a["at"]) > NEAR:
			continue
		a["hit"].append(z)
		var blind: bool = z is Zombie and z.state != Zombie.State.CHASE
		Melee._strike(player, z, "axe1", a["dmg"] * (player.arm_f("hurl_unseen", 1.0, "axe1") if blind else 1.0), a["dir"], 9999.0, false, blind, a["hit"], a["id"])
		Sfx.play("hit", a["at"])
		world.make_noise(a["at"], 60.0)
		player.gain_tree_xp("axe", 5.0)
		player.gain_tree_xp("might", 2.0)
		if a["hit"].size() > int(player.arm_f("hurl_pierce", 0.0, "axe1")):
			return true
	return false


func _land(a: Dictionary) -> void:
	live.erase(a)
	var w: Dictionary = Gear.WEAPONS[a["id"]]
	if a["left"] <= 0:
		player.message.emit("%s이(가) 부서졌다" % w["name"])
		Sfx.play("break", a["at"])
		return
	Sfx.play("clatter", a["at"], -6.0, 1.3)
	var c := world.cell_of(a["at"])
	world.drop_loot(c, a["level"], {"w:" + a["id"]: 1, "wear:" + a["id"]: a["left"]})
	world.changed.emit()
	lying.append({"id": a["id"], "cell": c, "level": a["level"], "floor": a["floor"]})


## 낚아채기: 던진 도끼 곁을 지나가면 저절로 집어요
func _snatch() -> void:
	for f: Dictionary in lying.duplicate():
		if f["floor"] != world.floors.now or f["level"] != player.level:
			continue
		var key := Vector3i(f["cell"].x, f["cell"].y, f["level"])
		var pile: Dictionary = world.loot[key]["items"] if world.has_loot(f["cell"], f["level"]) else {}
		if not pile.has("w:" + f["id"]):
			lying.erase(f)            # 벌써 손으로 주웠어요
			continue
		if player.arm_f("hurl_back", 0.0, "axe1") <= 0.0 or player.busy_hands() or player.vehicle != null or player.weapons.has(f["id"]) \
				or world.center_of(f["cell"]).distance_to(player.position) > SNATCH or not world.reach_clear(player.position, world.center_of(f["cell"]), f["level"]):
			continue
		if player.pack.fits("w:" + f["id"], 1) < 1:
			continue
		var worn: int = pile.get("wear:" + f["id"], 1)
		pile.erase("w:" + f["id"])
		pile.erase("wear:" + f["id"])
		if pile.keys().all(func(k: String) -> bool: return k == "drop"):
			world.take_loot(f["cell"], f["level"])
		world.touch(f["cell"])
		world.changed.emit()
		lying.erase(f)
		var bare := player.equipped == "fists"
		player.weapons[f["id"]] = worn
		if bare:
			player._take_right(f["id"])
		Sfx.play("pickup")


## 저장하기 직전: 아직 날아가던 것은 그 자리에 떨어뜨려요
func settle() -> void:
	for a: Dictionary in live.duplicate():
		_land(a)


func draw_on(v: IsoView) -> void:
	for a: Dictionary in live:
		if a["floor"] != world.floors.now:
			continue
		var at: Vector2 = v._iso(a["at"]) - Vector2(0, a["lift"] * WorldMap.LOW_H)
		v._m.poly(v._ellipse(at, 6.0, 3.0), Color(0, 0, 0, 0.3))
		var c := at + Vector2(0, -24.0)
		var way := Vector2(a["dir"].x - a["dir"].y, (a["dir"].x + a["dir"].y) * 0.5)
		var turn: float = a["gone"] * 0.075 * (1.0 if way.x >= 0.0 else -1.0)
		var up := Vector2.from_angle(turn)
		var out := up.orthogonal() * (-1.0 if way.x >= 0.0 else 1.0)
		var long := 9.0 if a["id"].begins_with("hatchet") else 10.0
		v._m.line(c - up * long, c + up * long, Color("8a5f38") if a["id"].begins_with("hatchet") else Color("26282b"), 2.4)
		v._m.poly(PackedVector2Array([c + up * (long - 5.0), c + up * (long - 7.0) + out * 7.0, c + up * (long + 2.0) + out * 7.0, c + up * long]), Color("c3cbd2"))
