class_name Movers
extends RefCounted
## 가구를 들어 옮기는 일. 앞에 있는 가구를 X로 들면 두 팔에 안고 천천히 걸어요. E로 앞 칸에 내려놓고, R로 돌려요.
## 안고 있는 동안에는 싸우거나 뛰거나 넘을 수 없어요. 트레일러 안을 집으로 꾸밀 때 써요 (rig.gd).

const SLOW := 0.55                    # 안고 걷는 빠르기
const LIFT_TIME := 2.0
## 혼자 들 수 있는 것들
const LIGHT: Array[String] = ["bed", "wardrobe", "fridge", "counter", "stove", "table", "sofa", "tv", "bookshelf", "desk", "toilet", "sink", "bathtub", "shelf", "rack", "crates", "cabinet", "locker",
	"toolbench", "pc", "karaoke", "bench", "firstaid", "medbed", "medcart", "clothesrack", "mannequin", "cooler", "hotelbed", "gamepc", "neonsofa", "vipsofa", "songtable", "viptable", "roundtable", "cafetable", "plant", "magazines", "armor", "schooldesk", "gunrack", "genny"]
## 판자로 짜 맞추는 것들 (player.gd의 BUILDABLES에 "f:이름"으로 있어요)
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]      # 등을 대는 쪽 0~3


## 앞에 있는, 들 수 있는 가구의 칸. 없으면 (-1, -1)
static func target(p: Player) -> Vector2i:
	if p.level != 0 or p.vehicle != null or not p.hauling.is_empty() or p.near_kind != "":
		return Vector2i(-1, -1)
	var c := p.build_cell()
	var f: Dictionary = p.world.furniture.get(c, {})
	return c if p.world.tile_at(c) == "u" and LIGHT.has(f.get("type", "")) and not Plants.is_machine(f["type"]) else Vector2i(-1, -1)


## X키: 가구 들기. 들기 시작했으면 true
static func lift(p: Player) -> bool:
	if p.near_kind == "G" and p.level == 0 and p.vehicle == null:
		Power.lift(p)
		return true
	var c := target(p)
	if c.x < 0:
		return false
	p.begin_chore(LIFT_TIME, func() -> void:
		var skin := Wares.of(p.world, c, p.world.furniture.get(c, {"type": ""}))
		var f: Dictionary = p.world.take_furniture(c)
		if f.is_empty():
			return
		p.hauling = f
		p.hauling["turn"] = 0
		if skin > 0:
			p.hauling["skin"] = skin
		if f["type"] == "genny":
			p.hauling.merge(Power.found(p.world, c))
		p.building = false
		p.stamina = maxf(0.0, p.stamina - 14.0)
		p.world.make_noise(p.position, 160.0)
		p.message.emit("%s 안아 들었다" % Items.ko(name(f), "을를")), "step")
	return true


static func name(f: Dictionary) -> String:
	return Buildings.FURNITURE[f["type"]]["name"]


## 지금 내려놓으면 등이 어느 쪽인지. 벽이 있으면 벽에, 없으면 내 반대쪽에 대요
static func rot(p: Player) -> int:
	var c := p.build_cell()
	var base := maxi(0, SIDES.find(p.facing))
	if not p.world.barred(c, SIDES[base]):
		for k in 4:
			if SIDES[k] != -p.facing and p.world.barred(c, SIDES[k]):
				base = k
				break
	return (base + int(p.hauling.get("turn", 0))) % 4


static func can_put(p: Player) -> bool:
	var c := p.build_cell()
	var t := p.world.tile_at(c)
	if c.x < 0 or t != "f" and not (p.world.is_open(c) and t != "~") or not p.world.walkable(c, 0) or p.world.things_on(c):
		return false
	for group: String in ["zombies", "survivors", "residents", "customers", "animals"]:
		for n: Node2D in p.get_tree().get_nodes_in_group(group):
			if p.world.cell_of(n.position) == c:
				return false
	return true


## E키: 내려놓기
static func put(p: Player) -> void:
	if not can_put(p) and Lumber.hauled(p) <= 0:
		p.message.emit("여기에는 못 내려놓는다")
		return
	if p.hauling["type"] == "logs":
		Lumber.put(p)
		return
	if p.hauling["type"] == "genny":
		if not Power.put(p):
			return
	else:
		var f := p.hauling.duplicate()
		f["rot"] = rot(p)
		f.erase("turn")
		p.world.set_furniture(p.build_cell(), f)
		p.hauling = {}
	p.world.make_noise(p.position, 200.0)
	Sfx.play("bash", p.position, -14.0, 1.3)


## 안고 있는 가구와 내려놓을 자리를 그려요
static func draw(v: IsoView, p: Player) -> void:
	if Lumber.hauled(p) > 0:
		Lumber.draw_load(v, p)
		return
	var at := v._iso(p.position + Vector2(p.facing) * WorldMap.TILE * 0.42) - Vector2(0, 15)
	v._prop_art(Wares.art(p.world, p.build_cell(), p.hauling if p.hauling.has("skin") else p.hauling.merged({"skin": 0}), rot(p)), at, Color.WHITE, Color.WHITE, 1.0, false)
