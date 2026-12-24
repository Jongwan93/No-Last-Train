class_name ShopSim
extends Node
## 내 가게. 가판대(S)에 물건을 올려두면 낮 동안 생존자 손님이 걸어와서 사 가요.
## 평판이 높을수록 손님이 자주 와요. 싸게 팔면 평판이 빨리 오르고, 비싸게 팔면 한 번에 많이 벌지만 손님이 덜 사요.
## 손님은 좀비가 가까이 있으면 도망가니까, 가게 주변을 조용하고 안전하게 지켜야 해요.

signal notice(text: String)

const ITEMS: Array[String] = ["part", "food", "bandage", "trap", "plank"]   # 가게 창의 1~5번
const RETAIL := {"part": 30, "food": 9, "bandage": 18, "trap": 40, "plank": 6}   # 보통 가격
## 무기와 탄약도 팔 수 있어요. 비싸게 팔리지만, 돌고 돌아 약탈자의 손에 들어가요.
## arms = 하나 팔 때마다 도시에 풀리는 무기 (0~100으로 쌓여요). 탄약은 6발 한 묶음으로 팔아요.
const ARMS := {
	"w:club": {"price": 14, "arms": 2.0}, "w:knife": {"price": 28, "arms": 3.0}, "w:pipe": {"price": 45, "arms": 4.0},
	"w:hatchet": {"price": 60, "arms": 4.0}, "w:pistol": {"price": 180, "arms": 10.0}, "w:shotgun": {"price": 260, "arms": 14.0},
	"w:rifle": {"price": 360, "arms": 18.0}, "ammo:9mm": {"price": 42, "arms": 3.0},
}
const AMMO_LOT := 6


## 그 무기의 가게 값과, 팔 때 도시에 풀리는 정도. 표에 없는 총은 상인이 파는 값에서 셈해요. 무기가 아니면 빈 표
static func arm(item: String) -> Dictionary:
	if ARMS.has(item):
		return ARMS[item]
	if item.begins_with("w:") and Arsenal.GUNS.has(item.substr(2)):
		var price := Arsenal.price(item.substr(2))
		return {"price": roundi(price * 0.7), "arms": clampf(price / 28.0, 8.0, 40.0)}
	return {}


const ARMS_FADE := 2.0                           # 풀린 무기가 하루에 줄어드는 양
const PRICE_NAMES: Array[String] = ["싸게", "보통", "비싸게"]
const PRICE_MULT: Array[float] = [0.8, 1.0, 1.3]
const BUY_MAX: Array[int] = [3, 2, 1]            # 가격대별로 손님 한 명이 사는 최대 개수
const REP_GAIN: Array[int] = [3, 2, 1]           # 가격대별로 판매 한 번에 오르는 평판
const EXPENSIVE_BUY_CHANCE := 0.6                # 비싸게 팔 때 손님이 사 갈 확률
const BASE_INTERVAL := 40.0                      # 평판 25일 때 손님이 오는 간격(초)
const MAX_CUSTOMERS := 2
const START_REP := 20.0
const RECRUIT_REP := 30.0                        # 평판이 이 이상이면 손님이 주민이 되기도 해요
const RECRUIT_CHANCE := 0.25

var world: WorldMap
var player: Player
var cycle: DayCycle
var customers: Node                              # 손님 노드들이 들어가는 곳
var reputation := START_REP                      # 0~100
var population_bonus := 0.0                      # 생존자 거점들의 인구가 많을수록 손님이 자주 와요 (0~1)
var grudge := 0.0                                # 0~100. 비싸게 팔수록 쌓이는 원한. 약탈단을 불러요

var arms := 0.0                                  # 0~100. 무기를 팔수록 쌓여요. 약탈자가 칼과 총을 들고 와요
var healed := 0                                  # 손님에게 판 붕대 수. 생존자 거점들의 인구가 늘어요 (main.gd가 가져가요)

var _rng := RandomNumberGenerator.new()
var _timer := 15.0


func _ready() -> void:
	_rng.randomize()


## 지금 손님을 받을 수 있는 가판대들 (경계에 제대로 놓였고 물건이 있는 곳)
func open_shops() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "S" and stock_count(f) > 0 and world.shop_spot(cell).x >= 0:
			out.append(cell)
	return out


func has_shop() -> bool:
	for cell: Vector2i in world.facilities:
		if world.facilities[cell]["type"] == "S":
			return true
	return false


func stock_count(f: Dictionary) -> int:
	var n := 0
	for item: String in f["stock"]:
		n += f["stock"][item]
	return n


func price_of(f: Dictionary, item: String) -> int:
	return roundi((RETAIL[item] if RETAIL.has(item) else arm(item)["price"]) * PRICE_MULT[f["price"]])


static func label(item: String) -> String:
	return "%s(%d발)" % [Gear.label(item), AMMO_LOT] if item.begins_with("ammo:") else Gear.label(item)


## 진열한 물건을 도로 챙겨요. 이미 가진 무기는 또 들 수 없어서 남겨요 (closing이면 헐값에 넘겨요).
static func take_back(f: Dictionary, p: Player, closing: bool = false) -> void:
	for item: String in f["stock"].keys():
		var n: int = f["stock"][item]
		if n <= 0:
			continue
		if item.begins_with("w:"):
			if p.get_item(item) == 0:
				p.add_item(item, 1)
				p.weapons[item.substr(2)] = f.get("wear", {}).get(item, 0)
				n -= 1
			if closing:
				p.money += n * int(arm(item)["price"]) / 2
				n = 0
			f["stock"][item] = n
			continue
		p.add_item(item, n * (AMMO_LOT if item.begins_with("ammo:") else 1))
		f["stock"][item] = 0


## 지금 가게에 내놓을 수 있는 무기: 손에 들지 않은 것 중 첫 번째
func spare_weapon() -> String:
	for id: String in player.weapons:
		if id != player.equipped and id != player.off_hand and not arm("w:" + id).is_empty():
			return "w:" + id
	return ""


func _process(delta: float) -> void:
	if player.dead or cycle.is_night:
		return
	var shops := open_shops()
	if shops.is_empty() or customers.get_child_count() >= MAX_CUSTOMERS:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	# 평판이 높을수록 자주 와요.
	_timer = interval() * _rng.randf_range(0.7, 1.3)
	var shop := shops[_rng.randi_range(0, shops.size() - 1)]
	var spot := world.shop_spot(shop)
	for i in 40:
		var pos := world.center_of(spot) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(480.0, 1100.0)
		var cell := world.cell_of(pos)
		if world.is_open(cell) and world.zone_of(cell) < 0 and (i > 30 or pos.distance_to(player.position) > 900.0):
			var c := Customer.new()
			c.world = world
			c.shop_sim = self
			c.shop_cell = shop
			c.position = world.center_of(cell)
			customers.add_child(c)
			return


## 손님이 가판대 앞에 도착해서 물건을 살 때
func purchase(shop: Vector2i) -> void:
	var f: Dictionary = world.facilities.get(shop, {})
	if f.get("type", "") != "S":
		return
	if stock_count(f) <= 0:
		reputation = maxf(0.0, reputation - 1.0)
		notice.emit("손님이 왔지만 팔 물건이 없었어요 (평판 -1)")
		return
	var tier: int = f["price"]
	if tier == 2 and _rng.randf() > EXPENSIVE_BUY_CHANCE:
		grudge = minf(100.0, grudge + 3.0)
		reputation = maxf(0.0, reputation - 1.0)
		notice.emit("손님이 비싸다며 그냥 갔어요 (평판 -1)")
		return
	var sale := _sell(f)
	var bought: Dictionary = sale["items"]
	player.gain_tree_xp("trade", 5.0)
	var parts: Array[String] = []
	for item: String in bought:
		parts.append("%s %d" % [label(item), bought[item]])
	notice.emit("손님이 %s개를 사 갔어요 (+%d원, 금고에 보관)" % [", ".join(parts), sale["total"]])
	# 평판이 좋고 빈 침상이 있으면, 물건을 사 간 손님이 가끔 눌러앉아요.
	var bed := world.free_bed()
	if bed.x >= 0 and reputation >= RECRUIT_REP and _rng.randf() < RECRUIT_CHANCE:
		var who := world.random_name()
		world.set_resident(bed, who)
		notice.emit("손님 %s이(가) 거점에 살기로 했어요. 침상에서 일을 맡기세요" % who)


## 손님 한 명 몫을 팔아요: 진열대에서 빼고, 금고에 돈을 넣고, 평판과 원한을 바꿔요.
func _sell(f: Dictionary) -> Dictionary:
	var tier: int = f["price"]
	var bought := {}
	var total := 0
	for i in _rng.randi_range(1, BUY_MAX[tier] + int(player.perk_f("buy_max", 0.0))):
		var have: Array[String] = []
		for item: String in f["stock"]:
			if f["stock"][item] > 0:
				have.append(item)
		if have.is_empty():
			break
		var item := have[_rng.randi_range(0, have.size() - 1)]
		f["stock"][item] -= 1
		bought[item] = bought.get(item, 0) + 1
		total += price_of(f, item)
		# 파는 물건이 도시를 바꿔요: 무기는 약탈자에게, 붕대는 생존자 거점에.
		if not arm(item).is_empty():
			arms = minf(100.0, arms + arm(item)["arms"])
		elif item == "bandage":
			healed += 1
	f["till"] += total
	reputation = minf(100.0, reputation + REP_GAIN[tier] + player.perk_f("rep_gain", 0.0))
	# 비싸게 팔면 원한이 쌓이고, 싸게 팔면 풀려요.
	var anger: float = [-2.0, 0.0, 4.0][tier]
	if anger > 0.0:
		anger *= player.perk_f("grudge", 1.0)
	grudge = clampf(grudge + anger, 0.0, 100.0)
	return {"items": bought, "total": total}


## 손님이 오는 평균 간격(초)
func interval() -> float:
	return BASE_INTERVAL / (0.5 + reputation / 50.0) / (1.0 + population_bonus) * player.perk_f("customer_rate", 1.0)


## 내가 멀리 있는 동안 가게 보는 주민이 혼자 판 것. 번 돈을 돌려줘요.
func sell_away(f: Dictionary, visits: int) -> int:
	var total := 0
	for i in visits:
		if stock_count(f) <= 0:
			break
		if f["price"] == 2 and _rng.randf() > EXPENSIVE_BUY_CHANCE:
			continue
		total += _sell(f)["total"]
	return total


func customer_killed() -> void:
	reputation = maxf(0.0, reputation - 6.0)
	notice.emit("손님이 가게 앞에서 좀비에게 당했어요 (평판 -6)")


func scared_away() -> void:
	reputation = maxf(0.0, reputation - 2.0)
	notice.emit("손님이 좀비를 보고 도망갔어요 (평판 -2)")


## 가게 창에서 번호를 눌렀을 때
func handle_key(n: int, shop: Vector2i) -> String:
	var f: Dictionary = world.facilities.get(shop, {})
	if f.get("type", "") != "S":
		return ""
	if n >= 1 and n <= ITEMS.size():
		var item := ITEMS[n - 1]
		if player.get_item(item) <= 0:
			return "올려놓을 %s이(가) 없어요" % Player.ITEM_NAME[item]
		player.add_item(item, -1)
		f["stock"][item] = f["stock"].get(item, 0) + 1
		return "%s 1개를 진열했어요" % Player.ITEM_NAME[item]
	if n == 7:
		var item := spare_weapon()
		if item == "":
			return "내놓을 무기가 없어요 (손에 든 것은 빼고)"
		var id := item.substr(2)
		var worn: Dictionary = f.get_or_add("wear", {})
		var left: int = player.weapons[id]
		worn[item] = mini(left, worn.get(item, left)) if f["stock"].get(item, 0) > 0 else left
		f["stock"][item] = f["stock"].get(item, 0) + 1
		player.unload(id)
		player.weapons.erase(id)
		return "%s을(를) 진열했어요" % label(item)
	if n == 8:
		if player.get_item("ammo:9mm") < AMMO_LOT:
			return "9mm 탄이 %d발은 있어야 해요" % AMMO_LOT
		player.add_item("ammo:9mm", -AMMO_LOT)
		f["stock"]["ammo:9mm"] = f["stock"].get("ammo:9mm", 0) + 1
		return "9mm 탄 %d발을 진열했어요" % AMMO_LOT
	if n == 6:
		take_back(f, player)
		return "진열한 물건을 전부 도로 챙겼어요"
	if n == 9:
		f["price"] = (f["price"] + 1) % 3
		return "가격을 '%s'로 바꿨어요" % PRICE_NAMES[f["price"]]
	if n == 0:
		if f["till"] <= 0:
			return "금고가 비어 있어요"
		var got: int = f["till"]
		player.money += got
		f["till"] = 0
		return "금고에서 %d원을 꺼냈어요" % got
	return ""


func menu_text(shop: Vector2i) -> String:
	var f: Dictionary = world.facilities.get(shop, {})
	if f.get("type", "") != "S":
		return ""
	var lines: Array[String] = [
		"내 가게      평판 %d / 100      금고 %d원" % [int(reputation), f["till"]],
		"원한 %d / 100  (비싸게 팔면 쌓이고, 쌓일수록 약탈단이 자주 와요)" % int(grudge), "",
		"[ 진열하기 ]  번호를 누르면 가진 것에서 하나씩 올려요",
	]
	for i in ITEMS.size():
		var item := ITEMS[i]
		lines.append("  %d   %s   %d원      진열 %d   (가진 것 %d)" % [
			i + 1, Player.ITEM_NAME[item], price_of(f, item), f["stock"].get(item, 0), player.get_item(item)])
	var spare := spare_weapon()
	lines.append("  7   무기: %s" % ("%s   %d원" % [label(spare), price_of(f, spare)] if spare != "" else "내놓을 것이 없어요"))
	lines.append("  8   9mm 탄 %d발   %d원      진열 %d   (가진 것 %d발)" % [AMMO_LOT, price_of(f, "ammo:9mm"), f["stock"].get("ammo:9mm", 0), player.get_item("ammo:9mm")])
	var shown: Array[String] = []
	for item: String in f["stock"]:
		if item.begins_with("w:") and f["stock"][item] > 0:
			shown.append("%s %d" % [label(item), f["stock"][item]])
	if not shown.is_empty():
		lines.append("      진열한 무기: %s" % ", ".join(shown))
	lines.append("도시에 풀린 무기 %d / 100  (무기를 팔면 약탈자가 무장하고 와요)" % int(arms))
	lines.append("")
	lines.append("  6   진열한 물건 전부 도로 챙기기")
	lines.append("  9   가격: %s   (싸게 = 많이 사고 평판 빨리 오름, 비싸게 = 덜 삼)" % PRICE_NAMES[f["price"]])
	lines.append("  0   금고에서 돈 꺼내기")
	lines.append("")
	if world.shop_spot(shop).x < 0:
		lines.append("지금은 닫혀 있어요: 가판대 바깥쪽에 손님이 설 자리가 없어요")
	elif cycle.is_night:
		lines.append("밤에는 손님이 안 와요")
	elif stock_count(f) <= 0:
		lines.append("진열한 물건이 없어서 손님이 안 와요")
	else:
		lines.append("영업 중: 낮 동안 손님이 걸어와서 사 가요")
	lines.append("손님은 좀비가 가까이 있으면 도망가요")
	lines.append("")
	lines.append("E: 닫기")
	return "\n".join(lines)


func to_save() -> Dictionary:
	return {"reputation": reputation, "grudge": grudge, "arms": arms}


func from_save(d: Dictionary) -> void:
	reputation = float(d.get("reputation", START_REP))
	grudge = float(d.get("grudge", 0.0))
	arms = float(d.get("arms", 0.0))
