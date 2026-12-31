class_name BaseSim
extends Node

## 멀리 떠나 있던 거점에 돌아와서, 그동안 있었던 일을 정산했을 때
signal settled(text: String)
## 거점 시설이 시간에 따라 하는 일.
##   발전기(G): 기름을 먹으며 둘레의 건물과 시설에 전기를 보내요 (power.gd). 계속 시끄러워서 좀비를 부르고 소음 수치를 올려요.
##   태양광판(L): 조용하지만 낮에만 전기를 만들어요.
##   작업대(W): 전기가 들어오면 창고의 재료로 부품, 덫, 탄약 중 고른 것을 자동으로 만들어요 (MAKES).
##   포탑(A):   전기와 창고의 9mm 탄으로 다가오는 좀비와 약탈자를 쏴요. 총소리가 또 좀비를 불러요.
##   텃밭(P):   심은 것이 자라요 (farm.gd). 주민이 살면 아침마다 물을 주고 벌레를 잡아요.
## 조용히 살면 안전하지만 가난하고, 공장을 돌리면 벌이가 좋지만 밤이 힘들어져요.

const POWER_RANGE := 6.0          # 태양광판과 축전지가 시설에 전기를 보내는 거리(칸)
## 작업대가 자동으로 만드는 것: time 한 번에 걸리는 시간(초), use 드는 재료, take 재료 수, out 나오는 수
const MAKES := {
	"part": {"name": "부품", "time": 20.0, "use": "scrap", "take": 1, "out": 1},
	"trap": {"name": "덫", "time": 30.0, "use": "part", "take": 2, "out": 1},
	"ammo": {"name": "9mm 탄", "time": 25.0, "use": "part", "take": 1, "out": 4},
}
const TURRET_RANGE := 300.0
const TURRET_EVERY := 0.7
const TURRET_DAMAGE := 40.0
const TURRET_NOISE := 240.0
const GEN_HEAT := 0.02            # 발전기 하나가 초당 올리는 소음 수치 (소리 자체로도 따로 쌓여요. 40분쯤 돌리면 가득 차요)
const GEN_NOISE := 260.0          # 발전기 소리가 퍼지는 거리
const GEN_NOISE_EVERY := 2.5
const TENDS := 3                  # 주민 하나가 돌보는 텃밭의 수
const MEALS: Array[String] = ["veg", "potato", "corn", "bakedpotato", "boiledcorn", "porridge", "pumpkin", "fruit", "bread", "soup", "stirfry", "kimchi", "can"]   # 주민이 보관함에서 꺼내 먹는 것
const RESTOCK_EVERY := 8.0        # 가게 보는 주민이 부품 하나를 진열하는 간격(초)
const RESTOCK_UP_TO := 3          # 진열대의 부품을 이 개수까지 채워요

# 떠나 있던 거점의 정산
const AWAY_MIN := 60.0            # 이보다 짧게 떠나 있었으면 정산하지 않아요
const AWAY_MAX_DAYS := 20         # 아무리 오래 떠나 있어도 이만큼만 따져요
const AWAY_CUSTOMERS := 0.5       # 내가 없으면 손님이 절반만 와요
const AWAY_ATTACK := 0.25         # 밤마다 좀비가 바리케이드를 두드릴 확률 (발전기를 켜 뒀으면 +0.35)
const AWAY_ATTACK_LOUD := 0.35
const GUARD_HELP := 0.5           # 경비 한 명마다 습격과 약탈이 성공할 확률이 이만큼 줄어요

var _restock := 0.0
var _rates := {}                  # 켜진 발전기 → 기름을 먹는 빠르기
var _rate_t := 0.0

var world: WorldMap
var player: Player
var cycle: DayCycle
var shop: ShopSim
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	cycle.day_started.connect(_on_day)


func _process(delta: float) -> void:
	if player.dead:
		return
	var real := delta
	delta *= world.rush        # 자는 동안에는 가공과 발전기가 그만큼 빨리 돌아요. 포탑은 좀비와 같은 빠르기예요
	if not world.pending_left.is_empty():
		_settle_ready()
	_restock_shops(delta)
	_store(delta)
	var generators: Array[Vector2i] = []
	var grid := {}
	var far := Power.reach(player)
	_rate_t -= real
	if _rate_t <= 0.0:
		_rate_t = 2.0
		_rates.clear()
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "G" and f["on"]:
			if not _rates.has(cell):
				_rates[cell] = Power.rate(world, cell, far)
			Power.run(world, player, cell, f, delta, _rates[cell] * (0.7 if Experts.has("mechanic") else 1.0))
			if not f["on"]:
				continue
			grid[cell] = far
			# 전기 기사는 발전기를 조용하게 돌려요.
			var quiet := player.perk_f("gen_noise", 1.0)
			cycle.heat = minf(100.0, cycle.heat + GEN_HEAT * quiet * delta)
			f["timer"] -= real
			if f["timer"] <= 0.0:
				f["timer"] = GEN_NOISE_EVERY
				world.make_noise(world.center_of(cell), GEN_NOISE * quiet)
		elif f["type"] == "L" and not cycle.is_night:
			generators.append(cell)
	if grid != world.grid:
		world.grid = grid
		world.grid_rev += 1
	# 축전지는 다른 전기가 안 닿는 시설에만 풀어요.
	var banks: Array[Vector2i] = []
	for cell: Vector2i in world.facilities:
		if world.facilities[cell]["type"] == "Z" and world.facilities[cell]["charge"] > 0.0:
			banks.append(cell)
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if not f["type"] in ["W", "A", "E", "O"] and not (f["type"] == "U" and Sentry.GUNS.has(f["kind"])):
			continue
		f["powered"] = world.power_at(cell)
		for g in generators:
			if Vector2(g - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
				f["powered"] = true
		if not f["powered"]:
			for b in banks:
				if Vector2(b - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
					f["powered"] = true
					world.facilities[b]["live"] = true
					world.facilities[b]["charge"] = maxf(0.0, world.facilities[b]["charge"] - delta * USE.get(f["type"], 1.0))
					break
		if not f["powered"]:
			continue
		if f["type"] == "A":
			_turret(cell, f, real)
			continue
		if f["type"] in ["E", "O", "U"]:
			continue                   # 냉장고는 homestead.gd가 돌봐요
		# 창고에 재료가 있을 때만 돌아가요.
		var m: Dictionary = MAKES[f["make"]]
		if _batches(m) <= 0:
			continue
		f["progress"] += delta / (m["time"] * player.perk_f("auto_craft", 1.0))
		if f["progress"] >= 1.0:
			f["progress"] = 0.0
			_produce(f["make"], 1)
			player.gain_tree_xp("engineer", 2.0)


const BANK := 9000.0              # 축전지에 담기는 전기 (시설 하나가 쓰는 초)
const USE := {"E": 0.5, "O": 0.4, "A": 0.6, "U": 0.4}   # 시설이 먹는 전기 (작업대 = 1)

## 낮에 가까운 태양광판마다 전기를 모아요. 겨울과 궂은 날에는 덜 모여요.
func _store(delta: float) -> void:
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] != "Z":
			continue
		f["live"] = false
		if not cycle.is_night:
			f["charge"] = minf(BANK, f["charge"] + delta * 1.5 * _panels(cell) * (1.0 - 0.7 * world.rain) * (0.6 if world.season == 3 else 1.0))


func _panels(cell: Vector2i) -> int:
	var n := 0
	for c: Vector2i in world.facilities:
		if world.facilities[c]["type"] == "L" and Vector2(c - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
			n += 1
	return n


static func charge_word(f: Dictionary) -> String:
	var k: float = f["charge"] / BANK
	return "텅 비었다" if k <= 0.0 else ("조금 남았다" if k < 0.3 else ("반쯤 찼다" if k < 0.75 else "가득 찼다"))


static func make_text(id: String) -> String:
	var m: Dictionary = MAKES[id]
	return "%s %d개  ← %s %d개, %d초" % [m["name"], m["out"], Player.ITEM_NAME[m["use"]], m["take"], int(m["time"])]


## 창고의 재료로 몇 번이나 만들 수 있는지
func _batches(m: Dictionary) -> int:
	return (player.stash_scrap if m["use"] == "scrap" else player.stash_parts) / int(m["take"])


func _produce(id: String, times: int) -> void:
	var m: Dictionary = MAKES[id]
	if m["use"] == "scrap":
		player.stash_scrap -= m["take"] * times
	else:
		player.stash_parts -= m["take"] * times
	match id:
		"part": player.stash_parts += m["out"] * times
		"trap": player.stash_traps += m["out"] * times
		"ammo": player.stash_ammo += m["out"] * times


## 포탑: 보이는 적 가운데 가장 가까운 것을 쏴요. 창고의 9mm 탄을 한 발씩 써요.
func _turret(cell: Vector2i, f: Dictionary, delta: float) -> void:
	f["cool"] -= delta
	if f["cool"] > 0.0 or player.stash_ammo <= 0:
		return
	f["cool"] = 0.3
	var at := world.center_of(cell)
	var foe: Node2D = null
	var best := TURRET_RANGE
	for group in ["zombies", "raiders"]:
		for z: Node2D in get_tree().get_nodes_in_group(group):
			var d := z.position.distance_to(at)
			if d < best and z.get("level") == 0 and not z.is_queued_for_deletion() and world.sight_clear(at, z.position):
				best = d
				foe = z
	if foe == null:
		return
	f["cool"] = TURRET_EVERY
	f["aim"] = (foe.position - at).angle()
	if not Experts.has("gunsmith") or randf() < 0.65:
		player.stash_ammo -= 1
	Sfx.play("gunshot", at, -9.0)
	world.make_noise(at, TURRET_NOISE)
	get_tree().call_group("fx_view", "tracer", at, foe.position, 0.0)
	foe.call("hurt", TURRET_DAMAGE * (1.3 if Experts.has("gunsmith") else 1.0), at, false)


## 가게 보는 주민이 있으면 창고의 부품을 진열대로 옮겨요.
## 발전기 → 작업대 → 창고 → 진열대 → 손님으로 이어지는 자동 흐름의 마지막 고리예요.
func _restock_shops(delta: float) -> void:
	_restock -= delta
	if _restock > 0.0 or player.stash_parts <= 0:
		return
	var keeper := false
	for cell in world.occupied_beds():
		var f: Dictionary = world.facilities[cell]
		if f["role"] == 2 and not f["hungry"]:
			keeper = true
	if not keeper:
		return
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "S" and f["stock"].get("part", 0) < RESTOCK_UP_TO:
			_restock = RESTOCK_EVERY
			player.stash_parts -= 1
			f["stock"]["part"] = f["stock"].get("part", 0) + 1
			return


func _on_day(_day: int) -> void:
	# 주민은 밤사이 다친 데가 낫고, 원한은 날마다 조금씩 풀려요.
	for r: Resident in get_tree().get_nodes_in_group("residents"):
		r.health = Resident.MAX_HEALTH
	_grow_and_eat(world.facilities.keys(), world.season, {}, world.now)


# ---------------------------------------------------------------- 떠나 있던 거점의 정산
# 멀어진 거점은 지도에서 치워져서 멈춰 있어요. 돌아오면 떠난 시각부터 지금까지를 낮과 밤으로 나눠 따라잡아요:
#   작업대는 자동 가공을 하고, 텃밭은 열리고, 주민은 먹고, 가게 보는 주민이 있으면 가게도 돌아가요.
#   대신 밤에는 좀비가 바리케이드를 두드리고, 낮에는 약탈단이 금고와 창고를 털 수 있어요. 경비가 있으면 덜 당해요.

## 이웃 구역까지 다 올라온 거점부터 정산해요 (거점이 구역 경계에 걸쳐 있을 수 있어서요).
func _settle_ready() -> void:
	for key: Vector2i in world.pending_left.keys():
		var group: Array[Vector2i] = []
		var ready := true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var k := key + Vector2i(dx, dy)
				if world.pending_left.has(k):
					group.append(k)
				if world.plan != null and world.plan.has(k) and not world.is_loaded(k):
					ready = false
		if not ready:
			continue
		var left: float = world.now
		for k in group:
			left = minf(left, world.pending_left[k])
			world.pending_left.erase(k)
		if world.now - left >= AWAY_MIN:
			var text := settle(group, left, world.now)
			if text != "":
				settled.emit(text)
		return


## 이 구역들에 있는 시설을 left부터 until까지 따라잡아요. 무슨 일이 있었는지 한 줄로 돌려줘요.
func settle(keys: Array[Vector2i], left: float, until: float) -> String:
	var cycle_len := DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	var t := maxf(left, until - AWAY_MAX_DAYS * cycle_len)
	var cells: Array[Vector2i] = []
	for cell: Vector2i in world.facilities:
		if world.sector_key(cell) in keys:
			cells.append(cell)
	var r := {"parts": 0, "money": 0, "food": 0, "stolen": 0, "robbed": 0, "broken": 0, "hungry": 0}
	while t < until:
		var index := floori(t / cycle_len)
		var dusk := index * cycle_len + DayCycle.DAY_LEN
		if t < dusk:
			var end := minf(until, dusk)
			_away_craft(cells, end - t, r, true)
			_away_shop(cells, end - t, r)
			_away_robbers(cells, (end - t) / DayCycle.DAY_LEN, r)
			_away_burn(cells, end - t)
			t = end
		else:
			var dawn := (index + 1) * cycle_len
			var end := minf(until, dawn)
			_away_craft(cells, end - t, r, false)
			_away_night(keys, cells, (end - t) / DayCycle.NIGHT_LEN, r)
			_away_burn(cells, end - t)
			t = end
			if end == dawn:
				_grow_and_eat(cells, DayCycle.season_of(index + 2), r, dawn)
	var notes: Array[String] = []
	if r["parts"] > 0:
		notes.append("부품 %d개 가공" % r["parts"])
	if r.get("trap", 0) > 0:
		notes.append("덫 %d개 제작" % r["trap"])
	if r.get("ammo", 0) > 0:
		notes.append("9mm 탄 %d발 제작" % r["ammo"])
	if r["money"] > 0:
		notes.append("가게 수입 %d원" % r["money"])
	if r["food"] > 0:
		notes.append("텃밭에 음식 %d개" % r["food"])
	if r["hungry"] > 0:
		notes.append("굶은 주민 있음")
	if r["robbed"] > 0:
		notes.append("약탈 %d번 (%d원어치 잃음)" % [r["robbed"], r["stolen"]])
	if r["broken"] > 0:
		notes.append("바리케이드 %d개 부서짐" % r["broken"])
	return "비운 사이 거점: " + ", ".join(notes) if not notes.is_empty() else ""


func _workers(cells: Array[Vector2i], role: int) -> int:
	var n := 0
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "D" and f["resident"] != "" and f["role"] == role and not f["hungry"]:
			n += 1
	return n


## 떠나 있던 secs초 가운데 이 시설에 전기가 들어온 시간. 발전기는 기름이 떨어지면 멎어요
func _power_secs(cell: Vector2i, secs: float, day: bool) -> float:
	var best := 0.0
	var far := Power.reach(player)
	for g: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[g]
		if f["type"] == "G" and f["on"] and Power.gap(Rect2(cell, Vector2.ONE), g) <= far:
			best = maxf(best, minf(secs, f["gas"] * Power.CAN / Power.rate(world, g, far)))
		elif (f["type"] == "L" and day or f["type"] == "Z" and not day and _panels(g) > 0) and Vector2(g - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
			return secs
	return best


## 떠나 있던 동안 발전기가 먹은 기름
func _away_burn(cells: Array[Vector2i], secs: float) -> void:
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "G" and f["on"]:
			Power.spend(f, secs, Power.rate(world, c, Power.reach(player)))


func _away_craft(cells: Array[Vector2i], seconds: float, r: Dictionary, day: bool) -> void:
	# 부품부터 만들어야 그 부품으로 덫과 탄을 만들 수 있어요.
	for id: String in MAKES:
		var m: Dictionary = MAKES[id]
		for c in cells:
			var f: Dictionary = world.facilities[c]
			if f["type"] != "W" or f["make"] != id or _batches(m) <= 0:
				continue
			f["progress"] += _power_secs(c, seconds, day) / (m["time"] * player.perk_f("auto_craft", 1.0))
			var made := mini(floori(f["progress"]), _batches(m))
			f["progress"] = fmod(f["progress"], 1.0)
			_produce(id, made)
			var key: String = "parts" if id == "part" else id
			r[key] = r.get(key, 0) + made * int(m["out"])


func _away_shop(cells: Array[Vector2i], seconds: float, r: Dictionary) -> void:
	if _workers(cells, 2) <= 0:
		return   # 가게 보는 사람이 없으면 내가 없는 동안에는 문을 닫아요
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] != "S" or world.shop_spot(c).x < 0:
			continue
		var visits := roundi(seconds / shop.interval() * AWAY_CUSTOMERS)
		for i in visits:
			# 가게 보는 주민은 팔리는 대로 창고의 부품을 채워 놔요.
			while player.stash_parts > 0 and f["stock"].get("part", 0) < RESTOCK_UP_TO:
				player.stash_parts -= 1
				f["stock"]["part"] = f["stock"].get("part", 0) + 1
			if shop.stock_count(f) <= 0:
				break
			r["money"] += shop.sell_away(f, 1)


## 낮에 약탈단이 다녀갔는지. share = 하루 낮 가운데 지난 비율
func _away_robbers(cells: Array[Vector2i], share: float, r: Dictionary) -> void:
	var till := 0
	var has_stash := false
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "S":
			till += f["till"]
		elif f["type"] == "W":
			has_stash = true
	var wealth := till + (player.stash_scrap * 8 + player.stash_parts * 20 if has_stash else 0)
	if wealth < 80:
		return
	var chance := clampf(0.15 + wealth / 1000.0 + shop.grudge / 100.0, 0.0, 0.95) * share * pow(GUARD_HELP, _workers(cells, 1))
	if rng.randf() >= chance:
		return
	r["robbed"] += 1
	var part := rng.randf_range(0.3, 0.6)
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "S":
			var gone := roundi(f["till"] * part)
			f["till"] -= gone
			r["stolen"] += gone
	if has_stash:
		var scrap := roundi(player.stash_scrap * part)
		var parts := roundi(player.stash_parts * part)
		player.stash_scrap -= scrap
		player.stash_parts -= parts
		r["stolen"] += scrap * 8 + parts * 20
	shop.grudge = maxf(0.0, shop.grudge - 20.0)


## 밤에 좀비가 바리케이드를 두드렸는지. 오래 비우면 언젠가는 뚫려요.
func _away_night(keys: Array[Vector2i], cells: Array[Vector2i], share: float, r: Dictionary) -> void:
	var loud := false
	for c in cells:
		if world.facilities[c]["type"] == "G" and world.facilities[c]["on"]:
			loud = true
	var chance := (AWAY_ATTACK + (AWAY_ATTACK_LOUD if loud else 0.0)) * share * pow(GUARD_HELP, _workers(cells, 1))
	if rng.randf() >= chance:
		return
	var walls: Array[Vector2i] = []
	for c: Vector2i in world.barricade_hp:
		if world.sector_key(c) in keys:
			walls.append(c)
	if walls.is_empty():
		return
	# 전기가 들어오는 포탑과 탄이 있으면 탄을 쓰고 막아내요.
	for c in cells:
		if world.facilities[c]["type"] == "A" and player.stash_ammo >= 10 and _power_secs(c, 60.0, false) > 0.0:
			player.stash_ammo -= 10
			return
	if world.damage_barricade(walls[rng.randi_range(0, walls.size() - 1)], rng.randf_range(40.0, 120.0)):
		r["broken"] += 1


## 아침: 텃밭이 열리고 주민이 하나씩 먹어요. 못 먹으면 그날은 일을 안 해요.
func _grow_and_eat(cells: Array, season: int, r: Dictionary, at: float) -> void:
	var hands: int = 99 if Experts.has("farmer") else TENDS * cells.filter(func(c: Vector2i) -> bool: return world.facilities[c]["type"] == "D" and world.facilities[c]["resident"] != "").size()
	for c: Vector2i in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "P":
			Farm.grow(world, c, f, at)
			if hands > 0:
				hands -= 1
				Farm.tend(f, season)
	r["hungry"] = 0
	var pot := false                   # 요리사가 있으면 한 사람 몫으로 둘이 먹어요
	for bed: Vector2i in cells:
		var d: Dictionary = world.facilities[bed]
		if d["type"] != "D" or d["resident"] == "":
			continue
		d["hungry"] = true
		if pot:
			pot = false
			d["hungry"] = false
			continue
		for c: Vector2i in cells:
			var g: Dictionary = world.facilities[c]
			if g["type"] == "P" and g["ready"] > 0:
				g["ready"] -= 1
				if g["ready"] <= 0:
					Farm.spent(g)
				d["hungry"] = false
				break
			if g["type"] in ["N", "E"]:
				var got := MEALS.filter(func(id: String) -> bool: return g["items"].get(id, 0) > 0)
				if not got.is_empty():
					g["items"][got[0]] -= 1
					if g["items"][got[0]] <= 0:
						g["items"].erase(got[0])
					world.touch(c)
					d["hungry"] = false
					break
		pot = not d["hungry"] and Experts.has("cook")
		if d["hungry"]:
			r["hungry"] += 1
	r["food"] = 0
	for c: Vector2i in cells:
		if world.facilities[c]["type"] == "P":
			r["food"] += world.facilities[c]["ready"]
