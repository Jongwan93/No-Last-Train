class_name Admin
extends Node
## 관리자 모드 (F4). 게임을 만들면서 여기저기 둘러보고 물건을 써 보는 용도예요. 혼자 하는 사람의 치트로도 써서 출시판에도 남겨요.
## 화살표로 벽을 뚫고 빠르게 다니고, Page Up / Down으로 층을 오르내려요. 걷기는 그대로 WASD예요.
## 한 번이라도 켜면 그 판은 저장하지 않아요. 진짜 이야기가 망가지지 않게요. 창은 admin_panel.gd

const SPEED := 1100.0             # 화살표로 다니는 빠르기 (달리기의 네 배쯤)
const FAST := 3.0                 # Shift를 누르면 이만큼 더
const REACH := 40                 # 설 자리를 찾아보는 거리 (칸)

var main: Node
var world: WorldMap
var player: Player

var on := false
var used := false                 # 이 판에서 켠 적이 있는지. 있으면 저장하지 않아요
var god := true                   # 무적
var ghost := false                # 좀비가 못 봐요
var gliding := false
var _made := 0


func _ready() -> void:
	process_priority = -1         # 플레이어와 지도보다 먼저 움직여야 새 자리의 지도가 바로 올라와요


func switch(to: bool) -> void:
	if to == on or player.dead:
		return
	on = to
	used = used or on
	if not on and gliding:
		_stop()
	_tell()
	main.hud.show_message("관리자 모드를 켰다. 이제부터 이 판은 저장되지 않는다" if on else "관리자 모드를 껐다. 이 판은 다시 불러올 때까지 저장되지 않는다", 4.0)


func set_god(to: bool) -> void:
	god = to
	_tell()


func set_ghost(to: bool) -> void:
	ghost = to
	_tell()


func _tell() -> void:
	player.admin = on
	player.god = on and god
	player.ghost = on and ghost


# ---------------------------------------------------------------- 다니기

func _able() -> bool:
	return on and not player.dead and not player.away and not player.asleep and not player.is_busy() and player.vehicle == null


## 화살표가 창의 쪽을 넘기는 중이면 움직이지 않아요 (paging은 main.gd가 넘겨줘요)
var paging := false

func _process(delta: float) -> void:
	var way := Vector2.ZERO
	if _able() and not paging:
		way.x = float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
		way.y = float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP))
	if way == Vector2.ZERO:
		if gliding:
			_stop()
		return
	glide(way, delta * (FAST if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0))


## 화면 방향 way로 미끄러져 가요. 벽도 물도 안 막아요
func glide(way: Vector2, delta: float) -> void:
	gliding = true
	player.glide = true
	player.look = way
	var step := Vector2(way.x + way.y, way.y - way.x).normalized() * SPEED * delta
	# 땅 위와 땅속은 따로예요. 그 사이의 빈 데와 지도 밖으로는 못 나가요.
	for part: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if _allowed(player.position + part):
			player.position += part
	_leave_floor()


func _allowed(pos: Vector2) -> bool:
	if (pos.y < 0.0) != (player.position.y < 0.0):
		return false
	var c := world.cell_of(pos)
	return world.inside(c) if world.plan == null else world.plan.can_make(world.sector_key(c))


## 위층이나 옥상에서 건물 밖으로 나가면 땅 높이로 내려와요
func _leave_floor() -> void:
	var c := world.cell_of(player.position)
	if player.level > 0 and world.roof_of(c) != player.level and not world.walkable(c, player.level) or world.floors.now > 0 and not world.floors.has(c):
		_to_ground()


func _to_ground() -> void:
	world.floors.go(world.floors.bid, 0)
	_set_level(0)
	player.floor_changed.emit()


func _set_level(to: int) -> void:
	player.level = to
	player.lift = world.lift_of(to)
	player._stair = Vector2i(-1, -1)
	player._stair_done = false
	player._rise = 0.0
	world.set_view_level(to)


## 멈춘 자리가 벽 속이면 가장 가까운 설 자리로 옮겨요
func _stop() -> void:
	gliding = false
	player.glide = false
	_land(Rect2i())


## 지금 층에서 설 수 있는 가장 가까운 자리로 가요. within을 주면 그 안에서만 찾아요. 없으면 false
func _land(within: Rect2i) -> bool:
	if world.can_stand(player.position, Player.RADIUS, player.level):
		return true
	var here := world.cell_of(player.position)
	if within.size == Vector2i.ZERO and (player.level > 0 or world.floors.now > 0):
		within = Buildings.rect_of(world.buildings[world.building_at(here)]) if world.building_at(here) >= 0 else Rect2i()
	for reach in REACH + 1:
		var near := INF
		var best := here
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1) if absi(dy) == reach else [-reach, reach]:
				var c := here + Vector2i(dx, dy)
				var d := world.center_of(c).distance_squared_to(player.position)
				if d < near and (within.size == Vector2i.ZERO or within.has_point(c)) and world.walkable(c, player.level):
					near = d
					best = c
		if near < INF:
			player.position = world.center_of(best)
			return true
	return false


## Page Up / Down: 한 층 위나 아래로. 계단이 없어도 돼요. 땅에서 더 내려가면 지하철이에요
func step(up: int) -> String:
	if not _able():
		return "" if not on else "지금은 층을 옮길 수 없다"
	var fl := world.floors
	var b := world.building_at(world.cell_of(player.position))
	if player.position.y < 0.0:
		return _dive(true) if up > 0 else "여기가 제일 아래다"
	if up < 0 and player.level == 0 and fl.now == 0:
		return _dive(false)
	if b < 0:
		if player.level > 0:
			_to_ground()              # 옥상 사이의 널빤지 다리 위
			_land(Rect2i())
			return "땅"
		return "건물 안에서만 위로 갈 수 있다"
	var info: Dictionary = world.buildings[b]
	var top := int(info["roof"])
	var was := Vector2i(fl.now, player.level)
	var now := top if player.level > 0 else fl.now
	if now == top and up > 0:
		return "여기가 제일 위다"
	var to := now + up
	if not info["st"] and to > 0:
		to = top if up > 0 else 0     # 계단이 없는 건물은 위층이 없어요
	_go(b, to, top)
	if not _land(Buildings.rect_of(info)):
		_go(b, top if was.y > 0 else was.x, top)
		return "그 층에는 설 자리가 없다"
	player.floor_changed.emit()
	return "옥상" if to == top else "%d층" % (to + 1)


func _go(b: int, to: int, top: int) -> void:
	world.floors.go(b, 0 if to == top else to)
	_set_level(top if to == top else 0)


## 바로 밑의 지하철로 내려가거나, 바로 위의 땅으로 올라와요
func _dive(up: bool) -> String:
	var key := world.sector_key(world.cell_of(player.position))
	if not up and (world.plan == null or not (world.plan.rails.has(key) or world.plan.sewers.has(key))):
		return "이 밑에는 지하철도 하수도도 없다"
	_move_to(player.position + Vector2(0, Subway.DEEP * 64 * WorldMap.TILE * (1 if up else -1)))
	return world.place_name(player.position)


## 멀리 있는 구역의 한가운데로 가요
func jump(key: Vector2i) -> String:
	if not _able():
		return "지금은 갈 수 없다"
	_move_to(world.center_of(key * 64 + Vector2i(32, 32)))
	return world.place_name(player.position)


## 지금 있는 칸. 땅속은 y가 음수예요
func here() -> Vector2i:
	return world.cell_of(player.position)


## 적은 글에서 숫자 둘을 읽어 그 칸으로 가요: "10345, 1498" (쉼표나 빈칸으로 나눠요)
func go_to(typed: String) -> String:
	if not _able():
		return "지금은 갈 수 없다" if on else "관리자 모드를 먼저 켜야 한다"
	var found := RegEx.create_from_string("-?\\d+").search_all(typed)
	if found.size() != 2 or found.any(func(f: RegExMatch) -> bool: return f.get_string().length() > 7):
		return "가로와 세로를 숫자 둘로 적는다. 예: %d, %d" % [here().x, here().y]
	var c := Vector2i(int(found[0].get_string()), int(found[1].get_string()))
	if not world.inside(c) or world.plan != null and not world.plan.can_make(world.sector_key(c)):
		return "지도 밖이다. 가로와 세로 모두 0부터 %d까지" % (world.width - 1) if c.y >= 0 else "그 밑에는 지하철이 없다"
	return _arrive(c)


## 그 칸이나 가장 가까운 설 자리로 가요. 없으면 제자리로 돌아와요
func _arrive(c: Vector2i) -> String:
	var from := player.position
	if not _move_to(world.center_of(c)):
		_move_to(from)
		return "그 둘레에는 설 자리가 없다"
	return "%s (%d, %d)" % [world.place_name(player.position), here().x, here().y]


## 가장 가까운 지하철역 입구의 계단 앞 칸 (땅 위). 없으면 (-1, -1)
func gate() -> Vector2i:
	if world.plan == null:
		return Vector2i(-1, -1)
	var me := Subway.above(here())
	var keys: Array = world.plan.stops.keys()
	var far := func(k: Vector2i) -> float: return Vector2(k * 64 + Vector2i(32, 32) - me).length()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far.call(a) < far.call(b))
	var best := INF
	var out := Vector2i(-1, -1)
	for key: Vector2i in keys:
		if far.call(key) - 46.0 > best:
			break                     # 이 뒤의 역은 어디에 있어도 더 멀어요
		for n in 2:
			for stair: Vector2i in main.underground._side(key, n):
				var c: Vector2i = main.underground.foot(stair)
				if c.x >= 0 and Vector2(c - me).length() < best:
					best = Vector2(c - me).length()
					out = c
	return out


func go_gate() -> String:
	if not _able():
		return "지금은 갈 수 없다" if on else "관리자 모드를 먼저 켜야 한다"
	var c := gate()
	if c.x < 0:
		return "지하철역이 없다"
	_arrive(c)
	var key := world.sector_key(c)
	return "%s 입구 (%d, %d)%s" % [world.plan.stops[key]["name"], here().x, here().y, ". 사람들이 계단 밑을 막아 놨다. Page Down으로 내려간다" if main.underground.shut(Subway.down(key)) else ""]


## 설 자리를 찾아 내려섰으면 true
func _move_to(pos: Vector2) -> bool:
	_to_ground()
	player.position = pos
	world.focus(pos)
	world.deep = pos.y < 0.0
	main.rig._sync()
	main.cycle.set_air()
	var stood := _land(Rect2i())
	player.floor_changed.emit()
	return stood


## 갈 만한 곳들: [글, 구역]. 같은 이름은 가장 가까운 것만
func spots() -> Array:
	if world.plan == null:
		return []
	var plan := world.plan
	var here := world.sector_key(Subway.above(world.cell_of(player.position)))
	var best := {}
	var add := func(name: String, key: Vector2i) -> void:
		var d := Vector2((Subway.up(key) if key.y < 0 else key) - here).length()
		if name != "" and (not best.has(name) or d < best[name][0]):
			best[name] = [d, key]
	for key: Vector2i in plan.places:
		add.call(Places.name_of(plan.places[key]), key)
	for key: Vector2i in plan.sites:
		add.call(Traces.SITES[plan.sites[key]]["name"], key)
	for key: Vector2i in plan.stops:
		add.call("지하철역 승강장", Subway.down(key))
	for key: Vector2i in plan.trains:
		add.call("멈춰 선 막차", Subway.down(key))
	for key: Vector2i in plan.sewers:
		add.call(Sewer.CITY[plan.sewers[key]["city"]]["name"], Subway.down(key))
	for i in plan.labs.size():
		add.call("연구소 위의 낡은 집 " + String(Lab.NAMES[plan.labs[i]["theme"]]), plan.labs[i]["key"])
		add.call("지하 연구소 " + String(Lab.NAMES[plan.labs[i]["theme"]]), Lab.main_key(i))
	for a: Dictionary in plan.ashes:
		add.call("불탄 마을", Vector2i(a["x"], a["y"]))
	var out: Array = []
	for name: String in best:
		out.append([name, best[name][1]])
	for t: Dictionary in plan.towns:
		out.append(["%s: %s" % [["마을", "소도시", "도시", "대도시"][int(t["rank"])], t["name"]], Vector2i(t["x"], t["y"])])
	return out


# ---------------------------------------------------------------- 물건과 탈것

const TABS: Array[String] = ["근접 무기", "총", "탄약과 부착물", "옷", "먹을 것", "약", "연장과 잡동사니", "재료와 책", "탈것", "이동"]

## 그 갈래의 줄들: [글, 이름]
func rows(tab: int) -> Array:
	var ids: Array = []
	var guns := func(gun: bool) -> Array:
		return Gear.WEAPONS.keys().filter(func(id: String) -> bool: return id != "fists" and not id.ends_with("+grip") and Gear.WEAPONS[id]["gun"] == gun).map(func(id: String) -> String: return "w:" + id)
	var group := func(g: String) -> Array:
		return Items.LIST.keys().filter(func(id: String) -> bool: return Items.LIST[id]["group"] == g)
	match tab:
		0: ids = guns.call(false)
		1: ids = guns.call(true)
		2: ids = Arsenal.AMMO.keys().map(func(id: String) -> String: return "ammo:" + id) + Arsenal.MODS.keys().map(func(id: String) -> String: return "mod:" + id)
		3: ids = Gear.ARMORS.keys().map(func(id: String) -> String: return "a:" + id)
		4: ids = ["food"] + group.call("d")
		5: ids = ["bandage"] + group.call("t")
		6: ids = ["trap"] + group.call("o")
		7:
			ids = ["plank", "scrap", "part", "wool", "fuel", "feed", "money"] + group.call("k")
			for skill in Books.ORDER:
				for lv in range(1, Books.MAX_LEVEL + 1):
					ids.append("book:%s%d" % [skill, lv])
		8: return Vehicle.KINDS.keys().filter(func(k: String) -> bool: return not k in ["horse", "handcar", "railbus"]).map(func(k: String) -> Array: return [Vehicle.KINDS[k]["name"], k])
		9: return spots()
	return ids.map(func(id: String) -> Array: return ["돈" if id == "money" else Gear.label(id), id])


## 한 줄을 골랐을 때
func pick(tab: int, what: Variant, many := false) -> String:
	if not on:
		return "관리자 모드를 먼저 켜야 한다"
	if TABS[tab] == "탈것":
		return summon(what)
	if TABS[tab] == "이동":
		return jump(what)
	return give(what, 10 if many else 1)


func give(id: String, n: int) -> String:
	if id.begins_with("w:"):
		var w := id.substr(2)
		var info: Dictionary = Gear.WEAPONS[w]
		player.give_weapon(w)
		if info["gun"]:
			player.mags[w] = info["mag"]
			player.add_item("ammo:" + info["ammo"], int(info["mag"]) * 5)
		if player.equipped != w and player.can_hold(w):
			player.hold(w, false)
		return "%s을(를) 들었다" % info["name"]
	if id.begins_with("ammo:"):
		n *= 30
	elif id == "money":
		n *= 100
	player.add_item(id, n)
	return "%s %d개를 받았다" % ["돈" if id == "money" else Gear.label(id), n] if not id.begins_with("a:") else "%s을(를) 받았다" % Gear.label(id)


## 그 갈래의 물건을 하나씩 전부
func give_all(tab: int) -> String:
	if not on or tab >= 8:
		return ""
	var list := rows(tab)
	for r: Array in list:
		give(r[1], 1)
	return "%s %d가지를 전부 받았다" % [TABS[tab], list.size()]


## 가까운 빈자리에 탈것을 놓아요. 배는 물 위에
func summon(kind: String) -> String:
	var probe := Vehicle.new()
	probe.kind = kind
	probe.world = world
	var here := world.cell_of(player.position)
	var spot := Vector2i(-1, -1)
	var best := INF
	for dy in range(-60, 61):
		for dx in range(-60, 61):
			var d := Vector2(dx, dy).length_squared()
			if d < best and d >= 2.0 and probe.fits(world.center_of(here + Vector2i(dx, dy))):
				best = d
				spot = here + Vector2i(dx, dy)
	probe.free()
	var info: Dictionary = Vehicle.KINDS[kind]
	if best == INF:
		return "가까이에 %s을(를) 놓을 자리가 없다" % info["name"]
	_made += 1
	var v: Vehicle = main._make_vehicle({"id": "dev,%d,%d" % [Time.get_ticks_msec(), _made], "kind": kind,
		"x": world.center_of(spot).x, "y": world.center_of(spot).y, "dir": 0.0, "fuel": info["tank"], "hp": info["hp"], "keyed": true, "air": false,
		"tint": _made % 12, "shells": Vehicle.GUNS[info["gun"]]["rounds"] if info.has("gun") else 0})
	v.used = true
	main._veh_used[v.id] = true
	return "%s을(를) %d칸 떨어진 곳에 놓았다" % [v.label(), int(sqrt(best))]


## 기술을 전부 배우고 탈것 숙련도도 끝까지
func learn_all() -> String:
	for tree in Skills.ORDER:
		for s: Dictionary in Skills.list(tree):
			player.skills[s["id"]] = true
	for skill: String in player.prof:
		player.prof[skill] = Books.MAX_LEVEL
	player.refresh_perks()
	main.maps.widen()
	return "기술과 탈것 숙련도를 전부 익혔다"


# ---------------------------------------------------------------- 시간

func set_time(night: bool) -> String:
	var c: DayCycle = main.cycle
	if night:
		if not c.is_night:
			c.clock = DayCycle.DAY_LEN + 1.0
		return "밤이 됐다"
	if c.is_night:
		c.clock = DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	else:
		c.clock = DayCycle.DAY_LEN * 0.4
	return "낮이 됐다"


func next_season() -> String:
	var c: DayCycle = main.cycle
	var was := c.season()
	for i in 400:
		c.day += 1
		if c.season() != was:
			break
	return "%s이 됐다" % ["봄", "여름", "가을", "겨울"][c.season()]
