class_name BaseSim
extends Node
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

var _restock := 0.0

var world: WorldMap
var player: Player
var cycle: DayCycle


func _ready() -> void:
	cycle.day_started.connect(_on_day)


func _process(delta: float) -> void:
	if player.dead:
		return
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
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "P":
			# 여름에는 두 배로 열리고 겨울에는 안 자라요.
			f["ready"] = mini(GARDEN_MAX, f["ready"] + WorldMap.SEASON_GARDEN[world.season])
	# 주민은 아침마다 텃밭 열매를 하나씩 먹어요. 못 먹으면 그날은 일을 안 해요.
	for bed in world.occupied_beds():
		var fed := false
		for cell: Vector2i in world.facilities:
			var g: Dictionary = world.facilities[cell]
			if g["type"] == "P" and g["ready"] > 0:
				g["ready"] -= 1
				fed = true
				break
		world.facilities[bed]["hungry"] = not fed
