class_name Homestead
extends Node
## 살림: 물 긷기, 빗물 받기, 요리, 말리고 삭히기, 낚시, 물건 넣어 두는 보관함과 냉장고.
## 물은 네 군데서 나요. 아직 수도관에 남은 물(집마다 조금), 빗물통, 강가, 그리고 뒤져서 나오는 생수.
## 받은 물은 그냥 마시면 탈이 나기도 해서 끓여 마시는 게 좋아요.
## 날음식은 상해요. 얼마나 됐는지는 "언제 생긴 것인지"(born)의 평균으로 따지고, 겨울과 냉장고에서는 천천히 상해요.

## 내가 짓는 살림 시설의 처음 모습 (world.gd와 sector.gd가 같이 써요)
const BLANK := {
	"P": Farm.BLANK,                                               # 텃밭 (farm.gd)
	"C": {"type": "C", "heat": 0},                                 # 화덕. heat = 남은 불 (요리 몇 번)
	"V": {"type": "V", "water": 0.0, "at": 0.0},                    # 빗물통. at = 마지막으로 셈한 때
	"N": {"type": "N", "items": {}, "wear": {}},                    # 보관함
	"E": {"type": "E", "items": {}, "wear": {}, "powered": false},  # 냉장고
	"Z": {"type": "Z", "charge": 0.0, "live": false},              # 축전지. charge = 모아 둔 전기 (시설 하나가 쓰는 초)
	"O": {"type": "O", "items": {}, "powered": false},              # 전축 (music.gd). items = 꽂아 둔 음반
	"M": {"type": "M", "hp": 260.0, "rot": 0},                      # 망루 (carpentry.gd). rot = 사다리가 남쪽(0)인지 동쪽(1)인지
	"Q": {"type": "Q", "heat": 0, "at": 0.0},                       # 모닥불 (woods.gd). at = 마지막으로 셈한 때
	"I": {"type": "I", "rot": 0},                                  # 천막
	"Y": {"type": "Y", "jobs": []},                                 # 건조대와 장독. jobs = [[만들 것, 수, 다 되는 때]]
	"U": Fixture.BLANK,                                            # 벽돌 가마를 비롯한 여러 장치 (fixture.gd)
}
const HOLDS := {"N": 120.0, "E": 45.0}          # 들어가는 무게 (kg)
const BARREL := 24.0              # 빗물통에 차는 물 (병)
const RAIN_FILL := 0.006          # 퍼붓는 비가 1초에 채우는 병
const STACK := 4                  # 건조대에 한 번에 걸 수 있는 가짓수
const TAP_CHANCE := 0.42          # 수도에 물이 남아 있을 확률
const TAPS := {"sink": [1, 3], "bathtub": [3, 8], "cookline": [1, 4]}

## 불에 하는 요리. need 재료 (alt = 이 가운데 아무거나), make 나오는 것, slow = 화덕에서만
const COOK: Array[Dictionary] = [
	{"name": "물 끓이기", "need": {"rawwater": 1}, "make": {"water": 1}},
	{"name": "고기 굽기", "need": {"meat": 1}, "make": {"roast": 1}},
	{"name": "생선 굽기", "need": {"fish": 1}, "make": {"roastfish": 1}},
	{"name": "국 끓이기", "need": {"alt": 1, "veg": 1, "water": 1}, "make": {"soup": 2}},
	{"name": "라면 끓이기", "need": {"ramen": 1, "water": 1}, "make": {"hotramen": 1}},
	{"name": "달걀 부치기", "need": {"egg": 2}, "make": {"omelet": 1}},
	{"name": "통조림 볶음", "need": {"can": 1, "veg": 1}, "make": {"stirfry": 2}},
	{"name": "훈제하기", "need": {"alt": 2, "plank": 1}, "make": {"smoked": 2}, "slow": true},
	{"name": "감자 굽기", "need": {"potato": 1}, "make": {"bakedpotato": 1}},
	{"name": "옥수수 삶기", "need": {"corn": 2, "water": 1}, "make": {"boiledcorn": 2}},
	{"name": "호박죽 쑤기", "need": {"pumpkin": 1, "water": 1}, "make": {"porridge": 2}},
	{"name": "버섯 굽기", "need": {"mushroom": 2}, "make": {"roastmush": 1}},
	{"name": "버섯국 끓이기", "need": {"mushroom": 2, "greens": 1, "water": 1}, "make": {"soup": 2}},
	{"name": "나물 무치기", "need": {"greens": 2}, "make": {"namul": 1}},
	{"name": "도토리묵 쑤기", "need": {"acorn": 6, "water": 1}, "make": {"acornjelly": 2}},
	{"name": "약초 달이기", "need": {"herb": 2, "water": 1}, "make": {"herbtea": 1}},
]
const ALT: Array[String] = ["meat", "fish"]
## 말리고 삭히기. days = 걸리는 날
const KEEPING: Array[Dictionary] = [
	{"name": "육포 말리기", "need": {"meat": 2}, "make": "jerky", "n": 2, "days": 0.8},
	{"name": "생선 말리기", "need": {"fish": 2}, "make": "driedfish", "n": 2, "days": 0.8},
	{"name": "과일 말리기", "need": {"fruit": 2}, "make": "driedfruit", "n": 2, "days": 0.6},
	{"name": "김치 담그기", "need": {"veg": 3}, "make": "kimchi", "n": 3, "days": 1.5},
	{"name": "과일주 담그기", "need": {"fruit": 3, "bottle": 2}, "make": "fruitwine", "n": 2, "days": 3.0},
	{"name": "가죽 말리기", "need": {"rawhide": 2}, "make": "leather", "n": 2, "days": 0.8},
	{"name": "털가죽 말리기", "need": {"pelt": 1}, "make": "fur", "n": 1, "days": 0.8},
	{"name": "퇴비 삭히기", "need": {"rotten": 3}, "make": "compost", "n": 2, "days": 1.0},
]
const COOK_TIME := 6.0

var main: Node
var world: WorldMap
var player: Player
var tapped := {}                  # 수도 칸(층까지) → 이미 받아 쓴 병 수
var _tick := 0.0


static func parse(f: Dictionary) -> Dictionary:
	var t := String(f["type"])
	var out: Dictionary = BLANK[t].duplicate(true)
	for k: String in out:
		if not f.has(k) or k == "type":
			continue
		match typeof(out[k]):
			TYPE_INT: out[k] = int(f[k])
			TYPE_FLOAT: out[k] = float(f[k])
			TYPE_BOOL: out[k] = bool(f[k])
			TYPE_STRING: out[k] = String(f[k])
			TYPE_DICTIONARY: out[k] = Sector._items(f[k])
			TYPE_ARRAY: out[k] = f[k].map(func(j: Array) -> Array: return [String(j[0]), int(j[1]), float(j[2])])
	return out


func _process(delta: float) -> void:
	_tick += delta * world.rush
	if _tick < 2.0:
		return
	var secs := _tick
	_tick = 0.0
	# 추우면 덜 상해요.
	var slow: float = secs * ([0.0, -0.35, 0.0, 0.65][world.season] as float)
	for id: String in player.born:
		player.born[id] += slow
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "P" and not world.pending_left.has(world.sector_key(cell)):      # 떠나 있던 거점은 base_sim.gd가 먼저 정산해요
			Farm.grow(world, cell, f, world.now, hens(cell))
		if f["type"] in ["N", "E"]:
			for k: String in f["wear"]:
				if k.begins_with("born:"):
					f["wear"][k] = int(f["wear"][k] + (secs * 0.86 if f.get("powered", false) else maxf(slow, secs * 0.55) if cell.y < 0 and cell.y > Loft.SKY.y / 2 else slow))
	rot(player.stuff, player.born, "")
	Fixture.tick(world, secs)


## 다 자란 닭이 밭 가까이에서 돌아다니는지. 벌레를 쪼아 먹어요
func hens(cell: Vector2i) -> bool:
	var at := world.center_of(cell)
	return main.ranch.pets.values().any(func(r: Dictionary) -> bool: return r["kind"] == "chicken" and not Ranch.young(r) and Vector2(r["x"], r["y"]).distance_to(at) < 480.0)


## 상한 것을 골라내요. holder = 물건들, ages = 생긴 때를 적어 둔 곳, pre = 거기 쓰는 이름 앞에 붙는 말
func rot(holder: Dictionary, ages: Dictionary, pre: String) -> void:
	for id: String in holder.keys():
		if freshness(id, ages.get(pre + id, world.now)) <= 0.0:
			var n: int = holder[id]
			holder.erase(id)
			ages.erase(pre + id)
			holder["rotten"] = holder.get("rotten", 0) + n


## 1 = 갓 난 것, 0 = 상함. 안 상하는 것은 늘 1
func freshness(id: String, since: float) -> float:
	var keep: float = Items.LIST.get(id, {}).get("keep", 0.0)
	return 1.0 if keep <= 0.0 else clampf(1.0 - (world.now - since) / keep, 0.0, 1.0)


static func fresh_word(k: float) -> String:
	return "싱싱함" if k > 0.7 else ("괜찮음" if k > 0.4 else ("시들함" if k > 0.18 else "상하기 직전"))


## 나와 보관함(또는 짐칸) 사이에 물건을 옮길 때 나이도 같이 옮겨요. box = cargo와 wear가 있는 것
func move_age(box: Object, id: String, n: int, taking: bool) -> void:
	if not Items.LIST.has(id) or not Items.LIST[id].has("keep"):
		return
	var k := "born:" + id
	if taking:
		player.incoming = float(box.wear.get(k, world.now))
		if n >= int(box.cargo.get(id, 0)):
			box.wear.erase(k)
		return
	var had: int = box.cargo.get(id, 0)
	box.wear[k] = int((float(box.wear.get(k, world.now)) * had + float(player.born.get(id, world.now)) * n) / maxi(1, had + n))


# ---------------------------------------------------------------- 먹고 마시기

## 먹거나 마셔요. 보여 줄 말을 돌려줘요
func eat(id: String) -> String:
	var it: Dictionary = Items.LIST[id]
	var e: Array = it["eat"]              # [배고픔, 목마름, 기분]
	var old := 1.0 - freshness(id, player.born.get(id, world.now))
	var good: float = player.perk_f("food_boost", 1.0)
	player.add_item(id, -1)
	player.hunger = clampf(player.hunger - e[0] * (good if e[0] > 0 else 1.0), 0.0, 100.0)
	player.vit.thirst = clampf(player.vit.thirst - e[1], 0.0, 100.0)
	player.vit.cheer(float(e[2]))
	if e[0] >= 15:
		player.food_boost = Player.FOOD_BOOST_TIME * good
	if e[0] >= 25:
		player.stamina = player.max_stamina()
		player.exhausted = false
	if id == "ginseng":
		player.tired = maxf(0.0, player.tired - 40.0)
		player.health = minf(player.health_cap(), player.health + 25.0)
	if id in ["soup", "hotramen", "herbtea", "ginseng"]:
		player.vit.warm_up()
	if it.has("left"):
		player.add_item(it["left"], 1)
	if it.has("drunk"):
		player.vit.drink(it["drunk"])
	Sfx.play("gulp" if e[1] > e[0] else "chew", player.position, -6.0)
	var risk: float = it.get("risk", 0.0) + maxf(0.0, old - 0.75)
	if randf() < risk * player.perk_f("belly", 1.0):
		player.vit.upset()
	return it.get("say", "%s 먹었다" % Items.ko(it["name"], "을를"))


## 가장 급한 것부터 하나 먹거나 마셔요 (G키). 아무것도 못 찾으면 false
func snack() -> bool:
	var dry: float = player.vit.thirst
	if dry > maxf(player.hunger, 35.0):
		for id: String in ["water", "juice", "tea", "rawwater"]:
			if player.stuff.get(id, 0) > 0 and (id != "rawwater" or dry > 85.0):
				player.message.emit(eat(id))
				return true
	if player.food > 0:
		return false                  # 상하지 않는 음식은 예전처럼 player.gd가 먹어요
	var best := ""
	var low := 9.0
	for id: String in player.stuff:
		var it: Dictionary = Items.LIST[id]
		if not it.has("eat") or it["eat"][0] < 10 or it.get("risk", 0.0) > 0.2 or it.has("drunk"):
			continue
		var k := freshness(id, player.born.get(id, world.now))
		if k < low:
			low = k
			best = id
	if best == "":
		return false
	player.message.emit(eat(best))
	return true


# ---------------------------------------------------------------- 물

## 옆에 물이 있으면 그 종류: "V" 빗물통, "tap" 수도, "river" 물가. 없으면 ""
func water_near() -> String:
	if player.near_kind == "V":
		return "V"
	if player.near_kind == "U" and Fixture.at(world, player.near_cell).get("kind", "") in ["well", "tank"]:
		return Fixture.at(world, player.near_cell)["kind"]
	if player.level != 0:
		return ""
	var f: Dictionary = world.furniture.get(player.near_furniture, {})
	if TAPS.has(f.get("type", "")) and TAPS[f["type"]][1] > 0:
		return "tap"
	var here := world.cell_of(player.position)
	if world.floors.now == 0:
		for dir: Vector2i in WorldMap.DIRS:
			if world.tile_at(here + dir) == "~" or Moat.wet(world, here + dir):
				return "river"
	return ""


func _tap_key(cell: Vector2i) -> String:
	return "%d,%d,%d" % [cell.x, cell.y, world.floors.now]


## 이 수도에서 더 나오는 물 (병)
func tap_left(cell: Vector2i) -> int:
	var own := pipe_left(cell)
	if own > 0 or world.aboard:
		return own
	var from := Plumbing.source(world, cell) if TAPS.has(world.furniture.get(cell, {}).get("type", "")) else Fixture.NONE
	return int(world.facilities[from]["n"]) if from != Fixture.NONE else 0


## 그 가운데 수도관에 남은 물
func pipe_left(cell: Vector2i) -> int:
	var f: Dictionary = world.furniture.get(cell, {})
	var span: Array = TAPS.get(f.get("type", ""), [0, 0])
	var h := hash([world.seed, _tap_key(cell), "tap"]) & 0xffff
	if world.aboard:
		return main.rig.left() if span[1] > 0 else 0      # 트레일러의 물탱크
	if span[1] > 0 and Era.taps(main.cycle.day):
		return 9                        # 아직 물이 끊기지 않았어요
	if span[1] <= 0 or h / 65535.0 >= TAP_CHANCE * (0.25 if Era.id == "later" else 1.0):
		return 0
	return maxi(0, int(span[0]) + h % (int(span[1]) - int(span[0]) + 1) - int(tapped.get(_tap_key(cell), 0)))


## 빗물통을 지금까지 온 비로 채워요. 날씨는 때로 정해지니까, 집을 비운 동안 온 비도 그대로 쌓여 있어요
func barrel(f: Dictionary) -> float:
	var from := maxf(float(f["at"]), world.now - 7200.0 * 8.0)
	if f["at"] <= 0.0:
		from = world.now
	var step := maxf(60.0, (world.now - from) / 240.0)
	var t := from
	while t < world.now:
		f["water"] = minf(BARREL, f["water"] + Weather.rain_at(t, world.seed) * RAIN_FILL * minf(step, world.now - t))
		t += step
	f["at"] = world.now
	return f["water"]


## 그 물을 n병만큼 덜어 내요
func _draw_water(from: String, cell: Vector2i, n: int) -> void:
	if from == "V":
		world.facilities[cell]["water"] = maxf(0.0, world.facilities[cell]["water"] - n)
		world.touch(cell)
	elif from == "tank" or from == "tap" and not world.aboard and pipe_left(cell) <= 0:
		var c := cell if from == "tank" else Plumbing.source(world, cell)
		if c != Fixture.NONE:
			world.facilities[c]["n"] = maxf(0.0, world.facilities[c]["n"] - n)
	elif from == "tap" and world.aboard:
		main.rig.use(n)
	elif from == "tap":
		tapped[_tap_key(cell)] = int(tapped.get(_tap_key(cell), 0)) + n


func water_ask() -> Ask:
	var from := water_near()
	return WaterAsk.new(self, from, player.near_cell if from in ["V", "well", "tank"] else player.near_furniture)


class WaterAsk extends Ask:
	var home: Homestead
	var from: String
	var cell: Vector2i

	func _init(h: Homestead, f: String, c: Vector2i) -> void:
		home = h
		from = f
		cell = c

	func left() -> int:
		match from:
			"V": return int(home.barrel(world.facilities[cell])) if world.facilities.has(cell) else 0
			"tap": return home.tap_left(cell)
			"tank": return int(Plumbing.fill(home.world, home.world.facilities[cell])) if home.world.facilities.has(cell) else 0
		return 99

	func kind() -> String:
		return "water" if from == "tap" and not (home.world.aboard and home.main.rig.raw()) and not tanked() else "rawwater"

	## 물탱크에서 오는 꼭지인지
	func tanked() -> bool:
		return from == "tap" and not home.world.aboard and home.pipe_left(cell) <= 0 and home.tap_left(cell) > 0

	## 욕조에 받아 데울 수 있는지
	func tub() -> bool:
		return from == "tap" and left() >= Plumbing.BATH and home.world.furniture.get(cell, {}).get("type", "") == "bathtub" and Plumbing.hot(home.world, cell)

	func text() -> String:
		var n := left()
		var note: String = {"V": "빗물통이 비었다" if n <= 0 else ("바닥에 조금 있다" if n < 5 else "빗물이 찰랑거린다"),
			"tap": "꼭지를 돌려도 바람 소리만 난다" if n <= 0 else "쿨럭거리더니 물이 가늘게 나온다", "river": "흐린 물이다. 그냥 마시면 탈이 날지도 모른다",
			"well": "두레박이 어둠 속으로 한참 내려간다. 물은 차고 맑아 보인다", "tank": "탱크가 비었다. 두드리면 텅 소리가 난다" if n <= 0 else ("바닥에서 찰박거린다" if n < 10 else "두드리면 묵직한 소리가 난다")}[from]
		if tanked():
			note = "탱크에서 내려온 물이 콸콸 나온다. 마시려면 끓이는 게 좋겠다"
		if home.world.aboard and from == "tap":
			note = "탱크가 비었다. 밖에서 물을 이어야 한다" if n <= 0 else ("탱크에서 흐린 물이 나온다. 끓여 마시는 게 좋겠다" if home.main.rig.raw() else "탱크에서 맑은 물이 나온다")
		var lines: Array[String] = ["물", "", "[ %s ]" % note]
		if n > 0:
			lines.append("  1   바로 마시기")
			lines.append("  2   빈 병에 담기      (빈 병 %d개)" % player.stuff.get("bottle", 0))
			lines.append("  3   몸 씻기")
			if tub():
				lines.append("  4   뜨거운 물 받아 목욕하기")
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		if left() <= 0:
			return ""
		match n:
			1:
				home._draw_water(from, cell, 1)
				player.vit.thirst = maxf(0.0, player.vit.thirst - 36.0)
				Sfx.play("gulp", player.position)
				if randf() < {"tap": 0.0 if kind() == "water" else 0.3, "V": 0.12, "river": 0.35, "well": 0.1, "tank": 0.12}[from] * player.perk_f("belly", 1.0):
					player.vit.upset()
				return "벌컥벌컥 마셨다"
			2:
				var many: int = mini(player.stuff.get("bottle", 0), left())
				if many <= 0:
					return "담을 병이 없다"
				home._draw_water(from, cell, many)
				player.add_item("bottle", -many)
				player.add_item(kind(), many)
				Sfx.play("gulp", player.position)
				return "%d병을 담았다" % many
			3:
				home._draw_water(from, cell, mini(2, left()))
				return player.vit.wash()
			4:
				if not tub() or player.busy_hands():
					return ""
				home._draw_water(from, cell, Plumbing.BATH)
				Sfx.play("splash", player.position)
				player.begin_chore(8.0, func() -> void: player.message.emit(Plumbing.bathe(player)), "splash")
				return "물이 차오르고 김이 서린다"
		return ""

	func alive() -> bool:
		return home.water_near() == from and (from != "tap" or player.near_furniture == cell)


# ---------------------------------------------------------------- 요리

func has_need(need: Dictionary) -> bool:
	for id: String in need:
		if id == "alt":
			if ALT.reduce(func(sum: int, a: String) -> int: return sum + player.get_item(a), 0) < need[id]:
				return false
		elif player.get_item(id) < need[id]:
			return false
	return true


func pay(need: Dictionary) -> void:
	for id: String in need:
		var n: int = need[id]
		if id != "alt":
			player.add_item(id, -n)
			continue
		for a in ALT:
			var take := mini(n, player.get_item(a))
			player.add_item(a, -take)
			n -= take


static func need_text(need: Dictionary) -> String:
	var out: Array[String] = []
	for id: String in need:
		out.append("%s %d" % ["고기나 생선" if id == "alt" else Gear.label(id), need[id]])
	return ", ".join(out)


## 화덕이나 휴대용 버너에서 요리하는 창. cell이 (-1, -1)이면 버너예요
func cook_ask(cell: Vector2i) -> Ask:
	return CookAsk.new(self, cell)


class CookAsk extends Ask:
	var home: Homestead
	var cell: Vector2i
	var page := 0

	func _init(h: Homestead, c: Vector2i) -> void:
		home = h
		cell = c

	func stove() -> bool:
		return cell.x >= 0

	func camp() -> bool:
		return world.facilities.get(cell, {}).get("type", "") == "Q"

	func heat() -> int:
		return int(world.facilities.get(cell, {}).get("heat", 0)) if stove() else player.stuff.get("butane", 0) * 4 + player.gas

	func text() -> String:
		var lines: Array[String] = [("모닥불" if camp() else "화덕") if stove() else "휴대용 버너", "", "[ %s ]" % ("불씨가 남아 있다" if heat() > 0 else ("불이 꺼졌다" if stove() else "가스가 떨어졌다"))]
		for i in dishes().size():
			var c: Dictionary = dishes()[i]
			lines.append("  %d   %s   ← %s%s" % [i + 1, c["name"], Homestead.need_text(c["need"]), "" if home.has_need(c["need"]) else "      (모자람)"])
		if stove():
			lines.append("  9   장작 넣기   ← 판자 1      (가진 것 %d)" % player.planks)
		lines.append_array(["", "◀      다른 요리      ▶", "E: 물러서기"])
		return "\n".join(lines)

	## 이 쪽에 적힌 요리들. 여덟 가지씩
	func dishes() -> Array:
		var all := Homestead.COOK.filter(func(c: Dictionary) -> bool: return stove() or not c.get("slow", false))
		return all.slice(page * 8, page * 8 + 8)

	func turned(way: int) -> void:
		page = posmod(page + way, ceili(Homestead.COOK.filter(func(c: Dictionary) -> bool: return stove() or not c.get("slow", false)).size() / 8.0))

	func pressed(n: int, _shift: bool) -> String:
		if n == 9 and stove() and camp():
			return Woods.feed(player, cell)
		if n == 9 and stove():
			if player.planks <= 0:
				return "땔 판자가 없다"
			player.planks -= 1
			world.facilities[cell]["heat"] = mini(12, heat() + 4)
			world.touch(cell)
			Sfx.play("crackle", player.position)
			return "불길이 살아났다"
		if n < 1 or n > dishes().size():
			return ""
		var c: Dictionary = dishes()[n - 1]
		if heat() <= 0:
			return "불이 있어야 한다"
		if not home.has_need(c["need"]):
			return "재료가 모자란다 (%s)" % Homestead.need_text(c["need"])
		player.begin_chore(Homestead.COOK_TIME * (2.5 if c.get("slow", false) else 1.0), func() -> void:
			if heat() > 0 and home.has_need(c["need"]):
				home.pay(c["need"])
				if stove():
					world.facilities[cell]["heat"] -= 1
					world.touch(cell)
				else:
					if player.gas <= 0:
						player.add_item("butane", -1)
						player.gas = 4
					player.gas -= 1
				player.habits.add("cook")
				player.gain_tree_xp("life", 6.0)
				for id: String in c["make"]:
					player.add_item(id, c["make"][id])
				player.message.emit("다 됐다. 김이 모락모락 난다"), "sizzle")
		return ""

	func alive() -> bool:
		if stove():
			return player.near_kind in ["C", "Q"] and player.near_cell == cell
		if player.vehicle != null:
			return Garage.homely(player.vehicle) and absf(player.vehicle.speed) < 5.0   # 살림차의 버너
		return player.stuff.get("burner", 0) > 0 and not player.moving


# ---------------------------------------------------------------- 말리고 삭히기

class DryAsk extends Ask:
	var home: Homestead
	var cell: Vector2i

	func _init(h: Homestead, c: Vector2i) -> void:
		home = h
		cell = c

	func jobs() -> Array:
		return world.facilities.get(cell, {}).get("jobs", [])

	func text() -> String:
		var lines: Array[String] = ["건조대와 장독", ""]
		for j: Array in jobs():
			var left: float = j[2] - world.now
			lines.append("%s %d      %s" % [Gear.label(j[0]), j[1], "다 됐다" if left <= 0.0 else ("거의 다 됐다" if left < 1800.0 else ("내일쯤이면 되겠다" if left < 8000.0 else "아직 한참 걸린다"))])
		if not jobs().is_empty():
			lines.append("  9   다 된 것 거두기")
			lines.append("")
		for i in Homestead.KEEPING.size():
			var k: Dictionary = Homestead.KEEPING[i]
			lines.append("  %d   %s   ← %s%s" % [i + 1, k["name"], Homestead.need_text(k["need"]), "" if home.has_need(k["need"]) else "      (모자람)"])
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		if n == 9:
			var got: Array[String] = []
			for j: Array in jobs().duplicate():
				if j[2] <= world.now:
					player.add_item(j[0], j[1])
					got.append("%s %d" % [Gear.label(j[0]), j[1]])
					jobs().erase(j)
			world.touch(cell)
			return "거뒀다: " + ", ".join(got) if not got.is_empty() else "아직 다 된 것이 없다"
		if n < 1 or n > Homestead.KEEPING.size():
			return ""
		var k: Dictionary = Homestead.KEEPING[n - 1]
		if jobs().size() >= Homestead.STACK:
			return "자리가 꽉 찼다"
		if not home.has_need(k["need"]):
			return "재료가 모자란다 (%s)" % Homestead.need_text(k["need"])
		home.pay(k["need"])
		jobs().append([k["make"], int(k["n"]), world.now + float(k["days"]) * 7200.0])
		world.touch(cell)
		world.changed.emit()
		return "이제 기다리면 된다"

	func alive() -> bool:
		return player.near_kind == "Y" and player.near_cell == cell


# ---------------------------------------------------------------- 낚시

## 물가에서 낚싯대를 드리워요. 움직일 때까지 이어서 해요
func fish() -> String:
	if water_near() != "river":
		return "물가에서만 할 수 있다"
	if not WorldMap.DIRS.any(func(d: Vector2i) -> bool: return world.tile_at(world.cell_of(player.position) + d) == "~"):
		return "내가 판 해자다. 고기가 살 리 없다"
	_cast()
	return "낚싯줄을 던졌다. 가만히 기다린다"


## 자리에 앉았으면 그 자리, 아니면 (-1, -1)
func _cast(seat := Vector2i(-1, -1)) -> void:
	var sat := seat.x >= 0
	var bait: bool = player.stuff.get("rotten", 0) > 0
	var luck := (0.6 if bait else 1.0) * (0.7 if world.rain > 0.1 and not world.snowing() else 1.0) * (1.7 if world.season == 3 else 1.0) * (Fixture.fishy(world, seat) if sat else 1.0)
	player.begin_chore(randf_range(9.0, 26.0) * luck, func() -> void:
		if bait and randf() < 0.5:
			player.add_item("rotten", -1)
		if sat:
			player.vit.cheer(1.5)                  # 물을 바라보고 앉아 있으면 마음이 풀려요
			player.vit.stress = maxf(0.0, player.vit.stress - 12.0)
		if randf() < (0.84 if sat else 0.72):
			var big := sat and randf() < 0.18
			player.add_item("fish", 3 if big else 1)
			player.gain_tree_xp("life", 9.0 if big else 5.0)
			player.message.emit("낚싯대가 활처럼 휜다. 팔뚝만 한 놈이다" if big else "찌가 쑥 들어갔다. 한 마리 잡았다")
			Sfx.play("splash", player.position)
			world.make_noise(player.position, 60.0)
		elif not sat and randf() < 0.12:
			player.add_item("rod", -1)
			player.message.emit("낚싯대가 부러졌다")
			return
		else:
			player.message.emit("미끼만 떼였다")
		if not sat or player.near_cell == seat:
			_cast(seat))


# ---------------------------------------------------------------- 보관함

## 보관함이나 냉장고를 탈것의 짐칸처럼 쓰게 감싸요 (player.gd의 짐칸 창이 그대로 다뤄요)
class Chest extends RefCounted:
	var home: Homestead
	var cell: Vector2i
	var cargo: Dictionary
	var wear: Dictionary
	var kind: String

	func _init(h: Homestead, c: Vector2i) -> void:
		home = h
		cell = c
		var f: Dictionary = h.world.facilities[c]
		cargo = f["items"]
		wear = f["wear"]
		kind = f["type"]
		h.rot(cargo, wear, "born:")

	func label() -> String:
		return "냉장고" if kind == "E" else "보관함"

	func trunk_cap() -> float:
		return Homestead.HOLDS[kind]

	func cargo_weight() -> float:
		var total := 0.0
		for item: String in cargo:
			total += cargo[item] * Gear.weight_of(item)
		return total

	func room_for(item: String) -> int:
		if Gear.is_single(item) and cargo.has(item):
			return 0
		return maxi(0, floori((trunk_cap() - cargo_weight()) / Gear.weight_of(item) + 0.001))

	func add_cargo(item: String, n: int) -> void:
		cargo[item] = int(cargo.get(item, 0)) + n
		if cargo[item] <= 0:
			cargo.erase(item)
			wear.erase(item)
		home.world.touch(cell if cell.y > Loft.SKY.y / 2 else cell - Loft.SKY)

	func near() -> bool:
		return home.world.facilities.has(cell) and home.player.near_cell == cell and home.player.near_kind == kind and home.player.vehicle == null


func to_save() -> Dictionary:
	return {"tapped": tapped, "picked": Woods.save_picked(world), "dug": Masonry.write(world)}


func from_save(d: Dictionary) -> void:
	Woods.load_picked(world, d.get("picked", []))
	Masonry.read(world, d.get("dug", []))
	tapped = {}
	for k: String in d.get("tapped", {}):
		tapped[k] = int(d["tapped"][k])
