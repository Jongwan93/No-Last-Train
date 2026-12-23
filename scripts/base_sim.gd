class_name BaseSim
extends Node

## 멀리 떠나 있던 거점에 돌아와서, 그동안 있었던 일을 정산했을 때
signal settled(text: String)
## 거점 시설이 시간에 따라 하는 일.
##   발전기(G): 켜 두면 주변 작업대를 돌리지만, 계속 시끄러워서 좀비를 부르고 소음 수치를 올려요.
##   작업대(W): 켜진 발전기 근처에 있으면 창고의 고철을 부품으로 자동 가공해요.
##   텃밭(P):   아침마다 음식이 하나씩 열려요.
## 조용히 살면 안전하지만 가난하고, 공장을 돌리면 벌이가 좋지만 밤이 힘들어져요.

const POWER_RANGE := 6.0          # 발전기가 작업대에 전기를 보내는 거리(칸)
const AUTO_CRAFT_TIME := 20.0     # 작업대 하나가 부품 하나를 만드는 시간(초)
const GEN_HEAT := 0.02            # 발전기 하나가 초당 올리는 소음 수치 (소리 자체로도 따로 쌓여요. 40분쯤 돌리면 가득 차요)
const GEN_NOISE := 260.0          # 발전기 소리가 퍼지는 거리
const GEN_NOISE_EVERY := 2.5
const GARDEN_MAX := 2             # 텃밭에 쌓아둘 수 있는 음식 수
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
	if not world.pending_left.is_empty():
		_settle_ready()
	_restock_shops(delta)
	var generators: Array[Vector2i] = []
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "G" and f["on"]:
			generators.append(cell)
			# 전기 기사는 발전기를 조용하게 돌려요.
			var quiet := player.perk_f("gen_noise", 1.0)
			cycle.heat = minf(100.0, cycle.heat + GEN_HEAT * quiet * delta)
			f["timer"] -= delta
			if f["timer"] <= 0.0:
				f["timer"] = GEN_NOISE_EVERY
				world.make_noise(world.center_of(cell), GEN_NOISE * quiet)
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] != "W":
			continue
		f["powered"] = false
		for g in generators:
			if Vector2(g - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
				f["powered"] = true
		# 전기가 있고 창고에 고철이 있을 때만 돌아가요.
		if not f["powered"] or player.stash_scrap <= 0:
			continue
		f["progress"] += delta / (AUTO_CRAFT_TIME * player.perk_f("auto_craft", 1.0))
		if f["progress"] >= 1.0:
			f["progress"] = 0.0
			player.stash_scrap -= 1
			player.stash_parts += 1
			player.gain_tree_xp("engineer", 2.0)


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
	# 텃밭은 여름에 두 배로 열리고 겨울에는 안 자라요.
	_grow_and_eat(world.facilities.keys(), world.season, {})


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
			_away_craft(cells, end - t, r)
			_away_shop(cells, end - t, r)
			_away_robbers(cells, (end - t) / DayCycle.DAY_LEN, r)
			t = end
		else:
			var dawn := (index + 1) * cycle_len
			var end := minf(until, dawn)
			_away_craft(cells, end - t, r)
			_away_night(keys, cells, (end - t) / DayCycle.NIGHT_LEN, r)
			t = end
			if end == dawn:
				_grow_and_eat(cells, DayCycle.season_of(index + 2), r)
	var notes: Array[String] = []
	if r["parts"] > 0:
		notes.append("부품 %d개 가공" % r["parts"])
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


func _has_power(cell: Vector2i) -> bool:
	for g: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[g]
		if f["type"] == "G" and f["on"] and Vector2(g - cell).length() <= POWER_RANGE + player.perk_f("power_range", 0.0):
			return true
	return false


func _away_craft(cells: Array[Vector2i], seconds: float, r: Dictionary) -> void:
	for c in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] != "W" or player.stash_scrap <= 0 or not _has_power(c):
			continue
		f["progress"] += seconds / (AUTO_CRAFT_TIME * player.perk_f("auto_craft", 1.0))
		var made := mini(floori(f["progress"]), player.stash_scrap)
		f["progress"] = fmod(f["progress"], 1.0)
		player.stash_scrap -= made
		player.stash_parts += made
		r["parts"] += made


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
	if world.damage_barricade(walls[rng.randi_range(0, walls.size() - 1)], rng.randf_range(40.0, 120.0)):
		r["broken"] += 1


## 아침: 텃밭이 열리고 주민이 하나씩 먹어요. 못 먹으면 그날은 일을 안 해요.
func _grow_and_eat(cells: Array, season: int, r: Dictionary) -> void:
	for c: Vector2i in cells:
		var f: Dictionary = world.facilities[c]
		if f["type"] == "P":
			f["ready"] = mini(GARDEN_MAX, f["ready"] + WorldMap.SEASON_GARDEN[season])
	r["hungry"] = 0
	for bed: Vector2i in cells:
		var d: Dictionary = world.facilities[bed]
		if d["type"] != "D" or d["resident"] == "":
			continue
		d["hungry"] = true
		for c: Vector2i in cells:
			var g: Dictionary = world.facilities[c]
			if g["type"] == "P" and g["ready"] > 0:
				g["ready"] -= 1
				d["hungry"] = false
				break
		if d["hungry"]:
			r["hungry"] += 1
	r["food"] = 0
	for c: Vector2i in cells:
		if world.facilities[c]["type"] == "P":
			r["food"] += world.facilities[c]["ready"]
