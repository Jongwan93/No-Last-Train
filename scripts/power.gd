class_name Power
extends RefCounted
## 휴대용 발전기. 두 팔로 안아 옮겨서 집 곁에 내려놓고, 연료통의 기름을 붓고, 줄을 당겨 시동을 걸어요.
## 돌아가는 동안에는 둘레의 건물과 시설에 도시의 전기가 들어온 것과 똑같이 전기가 들어와요 (world.gd의 power_at):
## 방과 창문의 불, 가게 간판, 작업대, 냉장고, 전축, 포탑, 주유기, 승강기까지. 길거리의 가로등과 신호등은 도시의 선이라 안 켜져요.
## 물린 것이 많고 건물이 클수록 기름을 빨리 먹어요. 시끄러워서 좀비를 부르고, 집 안에서 돌리면 배기가스에 쓰러져요.
## 놓인 발전기는 시설 "G"예요 (base_sim.gd가 돌려요). 들려 있거나 아직 주인 없이 놓인 것은 가구 "genny" (movers.gd).

const REACH := 20.0               # 전기가 닿는 거리 (칸)
const TANK := 5.0                 # 들어가는 기름 (연료통)
const CAN := 2400.0               # 보통으로 물렸을 때 한 통으로 도는 시간(초). 하루는 7200초
const LIFE := 7200.0 * 9.0        # 새것이 다 닳을 때까지 도는 시간(초)
const WIDE := 1200                # 이보다 넓은 건물(칸)은 통째로 못 밝히고 닿는 데까지만
const EATS: Array[String] = ["W", "A", "E", "O"]
const NAMES := {"W": "작업대", "A": "포탑", "E": "냉장고", "O": "전축"}
const FIX := 2                    # 한 번 고칠 때 드는 부품
## 버려진 발전기가 놓여 있는 건물 → 확률
const FOUND := {"garage": 0.22, "warehouse": 0.06, "firehouse": 0.45, "lodge": 0.3, "armory": 0.5}
const SWAP: Array[String] = ["crates", "rack", "toolbench", "pallet", "machine", "locker", "cabinet"]      # 이런 것 하나를 치우고 그 자리에


# ---------------------------------------------------------------- 전기가 닿는 곳

static func reach(p: Player) -> float:
	return REACH + p.perk_f("power_range", 0.0)


## 이 칸에 켜진 발전기의 전기가 닿는지. 건물은 한 귀퉁이만 닿아도 온 건물에 들어와요
static func reaches(world: WorldMap, cell: Vector2i) -> bool:
	var box := Rect2(cell, Vector2.ONE)
	var id := world.building_at(cell)
	if world.buildings.has(id):
		var r := Buildings.rect_of(world.buildings[id])
		if r.get_area() <= WIDE:
			box = Rect2(r)
	for g: Vector2i in world.grid:
		if gap(box, g) <= float(world.grid[g]):
			return true
	return false


static func gap(box: Rect2, g: Vector2i) -> float:
	var at := Vector2(g) + Vector2(0.5, 0.5)
	return at.distance_to(at.clamp(box.position, box.end))


## 이 자리의 발전기에 물리는 건물들
static func houses(world: WorldMap, g: Vector2i, far: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var r := Buildings.rect_of(b)
		if r.get_area() <= WIDE and gap(Rect2(r), g) <= far:
			out.append(b)
	return out


## 기름을 먹는 빠르기. 1 = 보통
static func rate(world: WorldMap, g: Vector2i, far: float) -> float:
	var k := 0.5
	for c: Vector2i in world.facilities:
		if world.facilities[c]["type"] in EATS and gap(Rect2(c, Vector2.ONE), g) <= far:
			k += 0.12
	for b in houses(world, g, far):
		k += Buildings.rect_of(b).get_area() * maxi(1, int(b.get("roof", 1))) / 5000.0
	return minf(k, 2.5)


# ---------------------------------------------------------------- 돌아가는 동안 (base_sim.gd가 불러요)

static func run(world: WorldMap, p: Player, cell: Vector2i, f: Dictionary, delta: float, speed: float) -> void:
	f["gas"] = maxf(0.0, float(f["gas"]) - delta * speed / CAN)
	f["wear"] = maxf(0.0, float(f["wear"]) - delta / LIFE)
	var why := ""
	if f["gas"] <= 0.0:
		why = "발전기가 몇 번 쿨럭이더니 멎었다. 기름이 떨어졌다"
	elif f["wear"] <= 0.0:
		why = "발전기에서 쇠 갈리는 소리가 나더니 멎었다. 고쳐야 한다"
	elif f["wear"] < 0.2 and randf() < delta / 1200.0:
		why = "발전기가 털털거리다 저 혼자 꺼졌다"
	if why == "":
		return
	f["on"] = false
	world.touch(cell)
	if world.center_of(cell).distance_to(p.position) < 1100.0:
		Sfx.play("blackout", world.center_of(cell), -8.0)
		p.message.emit(why)


## 떠나 있던 동안 돌고 나면 줄어드는 만큼
static func spend(f: Dictionary, secs: float, speed: float) -> void:
	var ran := minf(secs, float(f["gas"]) * CAN / speed)
	f["gas"] = maxf(0.0, float(f["gas"]) - ran * speed / CAN)
	f["wear"] = maxf(0.0, float(f["wear"]) - ran / LIFE)
	if f["gas"] <= 0.001 or f["wear"] <= 0.0:
		f["on"] = false


## 내가 마시는 배기가스 0 ~ 1. 같은 건물 안에서 돌고 있으면 문을 열어 두어도 쌓여요
static func fumes(world: WorldMap, p: Player) -> float:
	if world.grid.is_empty() or p.vehicle != null:
		return 0.0
	var here := world.cell_of(p.position)
	var id := world.building_at(here)
	if id < 0 or world.floors.now == 0 and (p.level != 0 or not world.is_indoor(here)):
		return 0.0
	for g: Vector2i in world.grid:
		if world.building_at(g) == id and Vector2(g - here).length() < 18.0:
			return 0.5 if world.floors.now > 0 else 1.0
	return 0.0


# ---------------------------------------------------------------- 옮기기

## 주인 없는 발전기의 처음 상태. 자리마다 정해져 있어요
static func found(world: WorldMap, c: Vector2i) -> Dictionary:
	var h := absi(hash([world.seed, c.x, c.y, "genny"]))
	return {"gas": [0.0, 0.0, 0.4, 1.2][h % 4], "wear": 0.3 + (h / 4 % 60) / 100.0}


## X키: 놓인 발전기를 안아 들어요
static func lift(p: Player) -> void:
	var c := p.near_cell
	var f: Dictionary = p.world.facilities.get(c, {})
	if not p.hauling.is_empty():
		p.message.emit("두 팔이 차 있다")
	elif f.get("on", false):
		p.message.emit("돌고 있는 것을 들 수는 없다. 먼저 꺼야 한다")
	else:
		p.begin_chore(Movers.LIFT_TIME, func() -> void:
			var g: Dictionary = p.world.facilities.get(c, {})
			if g.get("type", "") != "G" or g["on"] or not p.hauling.is_empty():
				return
			p.hauling = armful(g["gas"], g["wear"])
			p.world.remove_facility(c)
			p.building = false
			p.stamina = maxf(0.0, p.stamina - 18.0)
			p.world.make_noise(p.position, 160.0)
			p.message.emit("발전기를 안아 들었다. 허리가 뻐근하다"), "step")


static func armful(gas: float, wear: float) -> Dictionary:
	return {"type": "genny", "rot": 0, "turn": 0, "items": {}, "searched": true, "gas": gas, "wear": wear}


## 안고 있던 것을 앞 칸에 내려놓아요. 놓았으면 true
static func put(p: Player) -> bool:
	var c := p.build_cell()
	if p.world.floors.now > 0:
		p.message.emit("위층에서는 울려서 못 쓴다. 맨 아래층이나 밖에 놓아야 한다")
		return false
	var way := Movers.rot(p)
	if not p.world.place_facility(c, "G"):
		p.message.emit("여기에는 못 내려놓는다")
		return false
	var f: Dictionary = p.world.facilities[c]
	f["gas"] = float(p.hauling.get("gas", 0.0))
	f["wear"] = float(p.hauling.get("wear", 0.6))
	f["rot"] = way
	p.world.touch(c)
	p.hauling = {}
	return true


## 짐칸에는 숫자 하나로 적어 둬요 (vehicle.gd의 wear)
static func pack(f: Dictionary) -> int:
	return roundi(float(f["gas"]) * 100.0) * 1000 + roundi(float(f["wear"]) * 100.0)


static func unpack(n: int) -> Dictionary:
	return armful((n / 1000) / 100.0, (n % 1000) / 100.0)


## 안고 있는 발전기를 실을 수 있는 옆의 탈것. 없으면 null
static func trunk(p: Player) -> Vehicle:
	if p.hauling.get("type", "") != "genny" or p.vehicle != null or p.world.floors.now > 0:
		return null
	var v := p.trunk_vehicle() as Vehicle
	return v if v != null and v.room_for("genny") > 0 else null


static func load_up(p: Player, v: Vehicle) -> void:
	v.add_cargo("genny", 1)
	v.wear["genny"] = pack(p.hauling)
	p.hauling = {}
	p.stamina = maxf(0.0, p.stamina - 10.0)
	Sfx.play("bash", p.position, -14.0, 1.2)
	p.message.emit("발전기를 짐칸에 실었다")


static func unload(p: Player, v: Object) -> String:
	if p.vehicle != null:
		return "내려서 꺼내야 한다"
	if not p.hauling.is_empty():
		return "두 팔이 차 있다"
	p.hauling = unpack(int(v.wear.get("genny", 60)))
	v.add_cargo("genny", -1)
	p.building = false
	return "발전기를 안아 내렸다"


# ---------------------------------------------------------------- 세상에 놓기

## 정비소나 창고를 지은 뒤: 물건 하나를 발전기로 바꿔요. 난수를 더 뽑지 않아서 다른 것은 그대로예요
static func leave(s: Sector, rng: RandomNumberGenerator, r: Rect2i, type: String) -> void:
	if not FOUND.has(type):
		return
	var h := absi(hash([rng.state, r.position.x, r.position.y, "genny"]))
	if h % 1000 >= int(FOUND[type] * 1000.0):
		return
	var spots: Array[Vector2i] = []
	for c: Vector2i in s.furniture:
		if r.has_point(c) and s.furniture[c]["type"] in SWAP:
			spots.append(c)
	if spots.is_empty():
		return
	spots.sort()
	var at := spots[h / 1000 % spots.size()]
	s.furniture[at] = {"type": "genny", "rot": s.furniture[at]["rot"], "items": {}, "searched": true}


# ---------------------------------------------------------------- 그리기

## 놓인 발전기: 켜져 있으면 덜덜 떨리고 배기가스를 뿜어요. 가까운 건물까지 노란 전선이 이어져요
static func draw(v: IsoView, cell: Vector2i, f: Dictionary) -> void:
	var at := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	var on: bool = f.get("on", false)
	var way := int(f.get("rot", 0)) % 4
	var id := "f_genny/%d" % way
	if not Art.has(id):
		id = "s_G/0"
	if on:
		_cord(v, cell)
	v._prop_art(id, at + (Vector2(roundf(sin(v._time * 41.0)) * 0.7, roundf(sin(v._time * 53.0)) * 0.4) if on else Vector2.ZERO))
	if not on:
		return
	var weak := float(f.get("wear", 1.0)) < 0.35
	var from: Vector2 = at + [Vector2(17, -22), Vector2(-3, -10), Vector2(-17, -22), Vector2(3, -26)][way]
	for i in 6:
		var k := fposmod(v._time * 0.7 + i / 6.0, 1.0)
		var grey := 0.32 if weak else 0.72
		v._m.circle(from + Vector2(sin(i * 2.1 + v._time) * (1.0 + 5.0 * k) + 10.0 * k, -34.0 * k), 2.0 + 7.0 * k, Color(grey, grey, grey, 0.3 * (1.0 - k) * minf(1.0, k * 8.0)))


## 땅에 늘어진 전선. 여덟 칸 안에 건물이 있을 때만
static func _cord(v: IsoView, cell: Vector2i) -> void:
	var at := Vector2(cell) + Vector2(0.5, 0.5)
	var to := Vector2.INF
	var near := 8.0
	for b in houses(v.world, cell, near):
		var r := Rect2(Buildings.rect_of(b))
		var p := at.clamp(r.position, r.end)
		var d := at.distance_to(p)
		if d > 0.8 and d < near:
			near = d
			to = p
	if to == Vector2.INF:
		return
	var side := (to - at).orthogonal().normalized()
	var line := PackedVector2Array()
	for i in 17:
		var k := i / 16.0
		var q := at.lerp(to, k) + side * (sin(k * PI) * 0.35 + sin(k * PI * 3.0) * 0.12) * minf(1.0, near / 3.0)
		line.append(v._iso_t(q.x, q.y))
	for i in 16:
		v._m.line(line[i] + Vector2(0, 1.4), line[i + 1] + Vector2(0, 1.4), Color(0, 0, 0, 0.3), 2.4)
	for i in 16:
		v._m.line(line[i], line[i + 1], Color("d89a24"), 1.8)


# ---------------------------------------------------------------- 살피는 창

class GenAsk extends Ask:
	var cell: Vector2i
	var _reached := ""

	func _init(c: Vector2i) -> void:
		cell = c

	func rec() -> Dictionary:
		return world.facilities.get(cell, {})

	func alive() -> bool:
		return rec().get("type", "") == "G" and player.near_kind == "G" and player.near_cell == cell and player.vehicle == null

	func text() -> String:
		var f := rec()
		if f.is_empty():
			return ""
		var gas: float = f["gas"]
		var wear: float = f["wear"]
		var out: Array[String] = ["발전기", "", "돌고 있다. 귀가 먹먹하다." if f["on"] else "멈춰 있다."]
		out.append("기름통이 말랐다." if gas <= 0.0 else ("기름이 바닥에서 찰랑인다." if gas < TANK * 0.25 else ("기름이 반쯤 찼다." if gas < TANK * 0.75 else "기름이 가득하다.")))
		out.append("엔진이 눌어붙었다." if wear <= 0.0 else ("금방이라도 설 것 같다." if wear < 0.2 else ("소리가 고르지 않다." if wear < 0.5 else "엔진은 멀쩡하다.")))
		if world.is_indoor(cell):
			out.append("여기서 돌리면 배기가스가 빠질 데가 없다.")
		if _reached == "":
			_reached = "선이 닿는 곳: " + Power.told(world, player, cell)
		out.append(_reached)
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 물러서기"])
		return "\n".join(out)

	func acts() -> Array:
		var f := rec()
		if f["on"]:
			return [["끈다", stop]]
		var out: Array = [["줄을 당겨 시동을 건다", start, "시끄럽다. 좀비가 들을 것이다"]]
		if f["gas"] <= TANK - 0.5:
			out.append(["기름을 붓는다   ← 연료통 1", pour])
		if f["gas"] >= 1.0:
			out.append(["기름을 통에 도로 뺀다", drain])
		if f["wear"] < 0.85:
			out.append(["손본다   ← 부품 %d" % FIX, fix])
		return out

	func pressed(n: int, _shift: bool) -> String:
		var all := acts()
		if n >= 1 and n <= all.size():
			return all[n - 1][1].call()
		return ""

	func stop() -> String:
		rec()["on"] = false
		world.touch(cell)
		Sfx.play("clack", player.position)
		return "발전기를 껐다. 갑자기 조용하다"

	func start() -> String:
		var c := cell
		var w := world
		var p := player
		p.begin_chore(1.8, func() -> void:
			var f: Dictionary = w.facilities.get(c, {})
			if f.get("type", "") != "G" or f["on"]:
				return
			w.make_noise(p.position, 180.0)
			if f["wear"] <= 0.0:
				p.message.emit("줄이 꿈쩍도 안 한다. 엔진부터 고쳐야 한다")
			elif f["gas"] <= 0.0:
				p.message.emit("컥컥거리기만 한다. 기름이 없다")
			elif w.depth_at(w.center_of(c), true) > 0.22:
				p.message.emit("물에 잠겨서 안 걸린다")
			elif randf() > float(f["wear"]) * 2.0 + 0.15:
				p.message.emit("부르릉하다가 도로 꺼졌다. 한 번 더 당겨 본다")
			else:
				f["on"] = true
				f["timer"] = 0.0
				w.touch(c)
				Sfx.play("engine", w.center_of(c))
				p.message.emit("시동이 걸렸다" + (". 둘레에 불이 들어온다" if not w.mains else ". 도시의 전기도 아직 살아 있다")), "rattle")
		return ""

	func pour() -> String:
		if player.fuel <= 0:
			return "연료통이 없다"
		var c := cell
		var w := world
		var p := player
		p.begin_chore(3.0, func() -> void:
			var f: Dictionary = w.facilities.get(c, {})
			if f.get("type", "") != "G" or f["on"] or p.fuel <= 0:
				return
			p.add_item("fuel", -1)
			f["gas"] = minf(TANK, f["gas"] + 1.0)
			w.touch(c)
			p.message.emit("기름을 부었다"), "splash")
		return ""

	func drain() -> String:
		var c := cell
		var w := world
		var p := player
		p.begin_chore(4.0, func() -> void:
			var f: Dictionary = w.facilities.get(c, {})
			if f.get("type", "") != "G" or f["on"] or f["gas"] < 1.0:
				return
			f["gas"] -= 1.0
			p.add_item("fuel", 1)
			w.touch(c)
			p.message.emit("기름 한 통을 뺐다"), "splash")
		return ""

	func fix() -> String:
		if player.get_item("part") < FIX:
			return "부품이 모자란다"
		var c := cell
		var w := world
		var p := player
		p.begin_chore(9.0, func() -> void:
			var f: Dictionary = w.facilities.get(c, {})
			if f.get("type", "") != "G" or f["on"] or p.get_item("part") < FIX:
				return
			p.add_item("part", -FIX)
			f["wear"] = minf(1.0, f["wear"] + 0.35)
			w.touch(c)
			p.gain_tree_xp("engineer", 5.0)
			p.message.emit("점화 플러그를 닦고 벨트를 갈았다. 소리가 한결 낫다"), "clack")
		return ""


## 전기가 닿는 것들을 말로
static func told(world: WorldMap, p: Player, cell: Vector2i) -> String:
	var far := reach(p)
	var many := {}
	for c: Vector2i in world.facilities:
		var t: String = world.facilities[c]["type"]
		if NAMES.has(t) and gap(Rect2(c, Vector2.ONE), cell) <= far:
			many[NAMES[t]] = many.get(NAMES[t], 0) + 1
	var r := ceili(far)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > far * far:
				continue
			var c := cell + Vector2i(dx, dy)
			var id := String(world.thing_at(c).get("m", "")) if world.tile_at(c) == "J" else ""
			if Deeds.AT.has(id) and String(Deeds.AT[id][0]) in ["pump", "valve"]:
				many[Deeds.AT[id][1]] = many.get(Deeds.AT[id][1], 0) + 1
	var out: Array[String] = []
	var n := houses(world, cell, far).size()
	if n > 0:
		out.append("건물 %d채" % n)
	for name: String in many:
		out.append(name if many[name] == 1 else "%s %d" % [name, many[name]])
	return ", ".join(out) if not out.is_empty() else "아무것도 없다"
