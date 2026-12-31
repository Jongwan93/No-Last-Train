class_name Trader
extends Node
## 생존자 거점의 상인. 거점마다 따로 있고, 잘 쳐주는 물건과 평판, 의뢰가 서로 달라요.
## 내가 뭘 파느냐에 따라 그 거점이 달라져요:
##   부품을 팔면 방어가 올라서, 거점 주변의 좀비를 스스로 정리해요.
##   음식과 붕대를 팔면 인구가 늘어서, 내 가게에 손님이 더 자주 와요.
## 같은 물건을 많이 팔수록 값이 내려가고, 많이 살수록 값이 올라가요. 아침마다 절반쯤 회복돼요.

const SELL_BASE := {"scrap": 8, "food": 3, "bandage": 6, "plank": 2, "part": 20, "wool": 13}   # 상인이 사주는 값
const BUY_BASE := {"plank": 4, "food": 6, "bandage": 12, "fuel": 25}               # 상인이 파는 값
const SELL_ORDER: Array[String] = ["scrap", "food", "bandage", "plank"]   # 1~4번 키
const BUY_ORDER: Array[String] = ["plank", "food", "bandage"]             # 5~7번 키 (연료통은 C키)
const SELL_DROP := 0.06           # 하나 팔 때마다 값이 이만큼 내려가요
const SELL_FLOOR := 0.4
const BUY_RISE := 0.05            # 하나 살 때마다 값이 이만큼 올라가요
const BAGS := {"schoolbag": 40, "hikebag": 90, "armybag": 180}   # 파는 가방과 값 (작은 것부터)
const REP_PRICE := 0.002          # 평판 1마다 값이 0.2%씩 유리해져요 (100이면 20%)
const HIRE_REP := 50.0            # 이 평판부터 주민을 소개받을 수 있어요
const HIRE_PRICE := 150

var sell_mult := {"scrap": 1.0, "food": 1.0, "bandage": 1.0, "plank": 1.0, "part": 1.0, "wool": 1.0}
var buy_mult := {"plank": 1.0, "food": 1.0, "bandage": 1.0, "fuel": 1.0}
var contract := {}                # {"item", "count", "reward", "done"}

var cell := Vector2i.ZERO         # 이 상인이 있는 칸
var place_name := "생존자 거점"
var bias := {}                    # 이 거점이 특히 잘 쳐주는 물건: 이름 → 배수
var reputation := 10.0            # 이 거점에서의 내 평판 0~100
var defense := 0.0                # 0~100. 부품을 팔수록 올라요
var haggle := 0.0                 # 장사꾼 직업의 흥정 보너스 (main.gd가 정해요)
var population := 0.0             # 0~100. 음식과 붕대를 팔수록 올라요

## 장비 쪽의 갈래. 총과 부착물은 거점마다, 날마다 다른 것이 들어와요
const TABS: Array[String] = ["장비", "총", "탄약", "부착물", "가축", "생필품", "내 물건 넘기기"]
var stock_day := 0                # 총과 부착물이 몇 번 바뀌었는지

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_new_contract()


func sell_price(item: String) -> int:
	return maxi(1, roundi(SELL_BASE[item] * sell_mult[item] * bias.get(item, 1.0) * (1.0 + reputation * REP_PRICE + haggle)))


func buy_price(item: String) -> int:
	return maxi(1, roundi(BUY_BASE[item] * buy_mult[item] * (1.0 - reputation * REP_PRICE - haggle)))


## 플레이어가 상인에게 하나 팔아요. 결과 안내 문장을 돌려줘요.
func sell(p: Player, item: String) -> String:
	var name: String = Player.ITEM_NAME[item]
	if p.get_item(item) <= 0:
		return "팔 %s이(가) 없다" % name
	var price := sell_price(item)
	p.add_item(item, -1)
	p.money += price
	sell_mult[item] = maxf(SELL_FLOOR, sell_mult[item] - SELL_DROP)
	reputation = minf(100.0, reputation + 1.0)
	p.gain_tree_xp("trade", 2.0)
	# 판 물건이 이 거점을 바꿔요.
	if item == "part":
		defense = minf(100.0, defense + 3.0)
	elif item == "food" or item == "bandage":
		population = minf(100.0, population + 2.0)
	return "%s 1개를 %d원에 팔았다" % [name, price]


func buy(p: Player, item: String) -> String:
	var name: String = Player.ITEM_NAME[item]
	var price := buy_price(item)
	if p.money < price:
		return "돈이 모자란다 (%d원 필요)" % price
	p.money -= price
	p.add_item(item, 1)
	buy_mult[item] = minf(2.0, buy_mult[item] + BUY_RISE)
	return "%s 1개를 %d원에 샀다" % [name, price]


func deliver(p: Player) -> String:
	if contract["done"]:
		return "오늘 의뢰는 이미 끝냈다. 내일 아침에 새 의뢰가 나온다"
	var item: String = contract["item"]
	var count: int = contract["count"]
	if p.get_item(item) < count:
		return "%s이(가) 아직 모자란다 (%d / %d)" % [Player.ITEM_NAME[item], p.get_item(item), count]
	p.add_item(item, -count)
	p.money += contract["reward"]
	contract["done"] = true
	reputation = minf(100.0, reputation + 8.0)
	p.gain_tree_xp("trade", 15.0)
	return "의뢰 완료! %d원을 받았다" % contract["reward"]


func buy_bag(p: Player) -> String:
	var id := next_bag(p)
	if id == "":
		return "더 큰 가방은 없다"
	var price: int = BAGS[id]
	if p.money < price:
		return "돈이 모자란다 (%d원 필요)" % price
	p.money -= price
	p.give_armor(id)
	return "%s을(를) 샀다" % Gear.ARMORS[id]["name"]


## 지금 가진 것보다 한 단계 큰 가방
func next_bag(p: Player) -> String:
	var best := -1
	var ids: Array = BAGS.keys()
	for i in ids.size():
		if p.armors.has(ids[i]):
			best = i
	return ids[best + 1] if best + 1 < ids.size() else ""


## 평판이 높으면 이 거점 사람을 내 거점의 주민으로 소개받아요. 빈 침상이 있어야 해요.
func hire(p: Player, world: WorldMap) -> String:
	if reputation < HIRE_REP:
		return "아직 믿음이 부족하다 (평판 %d 필요, 지금 %d)" % [int(HIRE_REP), int(reputation)]
	var bed := world.free_bed()
	if bed.x < 0:
		return "내 거점에 빈 침상이 없다"
	if p.money < HIRE_PRICE:
		return "돈이 모자란다 (%d원 필요)" % HIRE_PRICE
	p.money -= HIRE_PRICE
	var who := world.random_name()
	world.set_resident(bed, who)
	return "%s이(가) 내 거점으로 갔다. 침상에서 일을 맡길 수 있다" % who


## 장비 쪽에서 파는 것들: [{"item", "count", "price", "rep"}]
func catalog(tab: int = 0) -> Array:
	if tab == 0:
		return Gear.CATALOG
	var out: Array = []
	if tab == 2:
		# 열 줄까지만 놓을 수 있어서, 화살과 큰 총의 탄은 하루씩 번갈아 나와요
		var off := ["9mm", "shell", "rifle"] + (["338", "50"] if stock_day % 2 == 0 else ["arrow", "bolt"])
		for id: String in Arsenal.AMMO:
			if not id in off and not Arsenal.AMMO[id].has("lab") and not Arsenal.AMMO[id].has("of"):      # 이 셋은 첫 갈래에 있어요
				var a: Dictionary = Arsenal.AMMO[id]
				out.append({"item": "ammo:" + id, "count": a["lot"], "price": a["price"], "rep": 0 if id in ["38", "arrow", "bolt"] else (75 if id in ["338", "50", "40mm", "rocket"] else 30)})
		return out
	var pick := RandomNumberGenerator.new()
	pick.seed = hash([cell, stock_day, tab])
	if tab == 4:
		# 사료는 늘 있고, 짐승은 날마다 두어 마리만 끌고 와요
		out.append({"item": "feed", "count": 5, "price": 14, "rep": 0})
		var kinds: Array = Ranch.FARM.keys().filter(func(k: String) -> bool: return Ranch.FARM[k]["price"] > 0)
		for i in 3:
			var kind: String = kinds.pop_at(pick.randi_range(0, kinds.size() - 1))
			out.append({"item": "pet:" + kind, "count": 1, "price": Ranch.FARM[kind]["price"], "rep": Ranch.FARM[kind]["rep"]})
		return out
	if tab == 5:
		return Items.shelf(hash([cell, stock_day, "shelf"]), 10)
	if tab == 6:
		return []
	var ids: Array = Arsenal.GUNS.keys().filter(func(id: String) -> bool: return not Proto.only_lab(id)) if tab == 1 else Arsenal.MODS.keys()
	var left := 8
	while left > 0 and not ids.is_empty():
		var id: String = ids.pop_at(pick.randi_range(0, ids.size() - 1))
		# 센 총일수록 드물게 들어와요
		if tab == 1 and pick.randi_range(0, 99) < Arsenal.rep(id) - 10:
			continue
		left -= 1
		if tab == 1:
			out.append({"item": "w:" + id, "count": 1, "price": Arsenal.price(id), "rep": Arsenal.rep(id)})
		else:
			out.append({"item": "mod:" + id, "count": 1, "price": Arsenal.MODS[id]["price"], "rep": 20})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["price"] < b["price"])
	return out


func gear_price(index: int, tab: int = 0) -> int:
	return maxi(1, roundi(catalog(tab)[index]["price"] * (1.0 - reputation * REP_PRICE - haggle)))


## 장비 창에서 번호를 눌렀을 때
func buy_gear(p: Player, index: int, tab: int = 0) -> String:
	if tab == 6:
		return _take_stuff(p, index)
	var all := catalog(tab)
	if index < 0 or index >= all.size():
		return ""
	var g: Dictionary = all[index]
	var name := Gear.label(g["item"])
	if reputation < g["rep"]:
		return "이 거점의 평판이 %d는 돼야 판다 (지금 %d)" % [g["rep"], int(reputation)]
	var item: String = g["item"]
	if Gear.is_single(item) and p.get_item(item) > 0:
		return "%s은(는) 이미 있다" % name
	var price := gear_price(index, tab)
	if p.money < price:
		return "돈이 모자란다 (%d원 필요)" % price
	p.money -= price
	if item.begins_with("pet:"):
		p.get_tree().call_group("ranch", "arrive", item.substr(4))
		return "%s을(를) 넘겨받았다. 이제 따라온다" % name
	p.add_item(item, g["count"])
	return "%s 샀다" % Items.ko(name, "을를")


## 내 자잘한 물건 가운데 넘길 수 있는 것 (열 가지까지)
func _stuff_of(p: Player) -> Array:
	return p.stuff.keys().filter(func(id: String) -> bool: return id != "rotten").slice(0, 10)


func stuff_price(id: String) -> int:
	return maxi(1, roundi(Items.worth(id) * (1.0 + reputation * REP_PRICE + haggle)))


func _take_stuff(p: Player, index: int) -> String:
	var ids := _stuff_of(p)
	if index < 0 or index >= ids.size():
		return ""
	var id: String = ids[index]
	var price := stuff_price(id)
	p.add_item(id, -1)
	p.money += price
	if Items.LIST[id].has("eat"):
		population = minf(100.0, population + 0.5)
	return "%s 넘기고 %d원을 받았다" % [Items.ko(Items.LIST[id]["name"], "을를"), price]


func gear_menu_text(p: Player, tab: int = 0) -> String:
	var lines: Array[String] = [
		"%s · %s      가진 돈 %d원      평판 %d" % [place_name, TABS[tab], p.money, int(reputation)],
		"◀      %s      ▶" % "  ".join(range(TABS.size()).map(func(i: int) -> String: return "[%s]" % TABS[i] if i == tab else TABS[i])), "",
	]
	var all := catalog(tab)
	if tab == 6:
		var ids := _stuff_of(p)
		for i in ids.size():
			lines.append("  %d   %s   +%d원      (가진 것 %d)" % [(i + 1) % 10, Items.LIST[ids[i]]["name"], stuff_price(ids[i]), p.stuff[ids[i]]])
		if ids.is_empty():
			lines.append("넘길 만한 잔물건이 없다")
	for i in all.size():
		var g: Dictionary = all[i]
		var item: String = g["item"]
		var name := Gear.label(item)
		if g["count"] > 1:
			name += (" %d포" if item == "feed" else " %d발") % g["count"]
		if tab == 1:
			var w: Dictionary = Gear.WEAPONS[item.substr(2)]
			name = "%s   (%s, %s)" % [name, Arsenal.KINDS[w["kind"]]["label"], Arsenal.AMMO[w["ammo"]]["name"]]
		elif tab == 3:
			name = "%s   (%s)" % [name, Arsenal.MODS[item.substr(4)]["note"]]
		var note := ""
		if reputation < g["rep"]:
			note = "   (평판 %d 필요)" % g["rep"]
		lines.append("  %d   %s   -%d원%s" % [(i + 1) % 10, name, gear_price(i, tab), note])
	lines.append("")
	if tab in [1, 3, 4, 5]:
		lines.append("아침마다 들어오는 %s 다르다" % ("짐승이" if tab == 4 else "물건이"))
	if tab == 4:
		lines.append("내 짐승을 이 거점에 데려오면 넘길 수도 있다 (곁에서 X)")
	lines.append("지금 든 것: %s" % p.weapon_text())
	if tab == 0:
		lines.append("방어구: %s" % p.armor_text())
	lines.append("")
	lines.append("Q: 물건 사고팔기로 돌아가기      E: 닫기")
	return "\n".join(lines)


## 아침마다: 값이 원래대로 절반쯤 돌아오고 새 의뢰가 나와요.
func on_new_day() -> void:
	stock_day += 1
	for item: String in sell_mult:
		sell_mult[item] = lerpf(sell_mult[item], 1.0, 0.5)
	for item: String in buy_mult:
		buy_mult[item] = lerpf(buy_mult[item], 1.0, 0.5)
	_new_contract()


func _new_contract() -> void:
	var items: Array[String] = ["scrap", "food", "plank"]
	var item := items[_rng.randi_range(0, items.size() - 1)]
	var count := _rng.randi_range(3, 5)
	# 의뢰는 그냥 파는 것보다 60% 더 쳐줘요.
	var reward: int = roundi(SELL_BASE[item] * count * 1.6) + 5
	contract = {"item": item, "count": count, "reward": reward, "done": false}


func menu_text(p: Player, bounty: String = "") -> String:
	var likes: Array[String] = []
	for item: String in bias:
		likes.append(Player.ITEM_NAME[item])
	var lines: Array[String] = [
		"%s      가진 돈 %d원" % [place_name, p.money],
		"평판 %d   방어 %d   인구 %d      잘 쳐주는 것: %s" % [int(reputation), int(defense), int(population), ", ".join(likes)],
		"", "[ 팔기 ]",
	]
	for i in SELL_ORDER.size():
		var item := SELL_ORDER[i]
		lines.append("  %d   %s   +%d원      (가진 것 %d)" % [i + 1, Player.ITEM_NAME[item], sell_price(item), p.get_item(item)])
	lines.append("  0   부품   +%d원      (가진 것 %d)" % [sell_price("part"), p.get_item("part")])
	if p.wool > 0:
		lines.append("  V   양털   +%d원      (가진 것 %d)" % [sell_price("wool"), p.wool])
	lines.append("")
	lines.append("[ 사기 ]")
	for i in BUY_ORDER.size():
		var item := BUY_ORDER[i]
		lines.append("  %d   %s   -%d원" % [i + 5, Player.ITEM_NAME[item], buy_price(item)])
	lines.append("  C   연료통   -%d원      (가진 것 %d)" % [buy_price("fuel"), p.fuel])
	lines.append("")
	if contract["done"]:
		lines.append("[ 의뢰 ]  오늘 의뢰 완료. 내일 아침에 새 의뢰가 나온다")
	else:
		var item: String = contract["item"]
		lines.append("[ 의뢰 ]  %s %d개 납품 → 보상 %d원   (가진 것 %d)" % [
			Player.ITEM_NAME[item], contract["count"], contract["reward"], p.get_item(item)])
		lines.append("  8   납품하기")
	if bounty != "":
		lines.append(bounty)
	lines.append("")
	var bag := next_bag(p)
	lines.append("  9   %s   -%d원" % [Gear.ARMORS[bag]["name"], BAGS[bag]] if bag != "" else "  9   (더 큰 가방은 없다)")
	lines.append("  Y   주민 소개받기   -%d원   (평판 %d부터, 빈 침상 필요)" % [HIRE_PRICE, int(HIRE_REP)])
	lines.append("부품을 팔면 방어가 올라 이 근처 좀비가 줄고,")
	lines.append("음식·붕대를 팔면 인구가 늘어 내 가게에 손님이 늘어난다.")
	lines.append("Q: 무기·방어구·탄약·가축 보기      E: 닫기")
	return "\n".join(lines)


func to_save() -> Dictionary:
	return {"sell_mult": sell_mult, "buy_mult": buy_mult, "contract": contract,
		"reputation": reputation, "defense": defense, "population": population, "stock_day": stock_day}


func from_save(d: Dictionary) -> void:
	for item: String in d["sell_mult"]:
		sell_mult[item] = float(d["sell_mult"][item])
	for item: String in d["buy_mult"]:
		buy_mult[item] = float(d["buy_mult"][item])
	reputation = float(d.get("reputation", reputation))
	defense = float(d.get("defense", 0.0))
	population = float(d.get("population", 0.0))
	stock_day = int(d.get("stock_day", 0))
	var c: Dictionary = d["contract"]
	contract = {"item": String(c["item"]), "count": int(c["count"]), "reward": int(c["reward"]), "done": bool(c["done"])}
