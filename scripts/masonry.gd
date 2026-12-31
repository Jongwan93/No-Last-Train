class_name Masonry
extends RefCounted
## 집 지을 재료를 구하고 쓰는 일.
##  - 삽을 쥐고 물가의 풀밭을 파면 진흙이, 모래밭을 파면 모래가 나와요. 진흙은 가마(fixture.gd)에서 벽돌과 기와가 돼요.
##  - 공사판에 쌓인 벽돌, 철근, 목재, 시멘트도 덜어 오고, 불탄 마을의 무너진 벽에서도 성한 벽돌을 캐요.
##  - 지을 때는 내 짐뿐 아니라 곁의 보관함, 차 짐칸, 바닥에 쌓은 더미에서도 재료를 꺼내 써요. 무거운 벽돌을 다 메고 있을 필요가 없어요.

const NONE := Vector2i(-1, -1)
const REGROW := 7200.0 * 12.0      # 다 판 자리가 도로 메워지기까지
const SCOOPS := 4                  # 한 자리에서 파낼 수 있는 번수
const REACH := 5                   # 보관함이 이만큼(칸) 안에 있으면 꺼내 써요
## 덜어 올 수 있는 것: 이름 -> [나오는 것, 한 번에, 몇 번, 연장, 걸리는 시간, 하는 일]
const PILES := {
	"brickpallet": ["brick", 8, 6, "", 5.0, "벽돌 덜기"], "rebarpile": ["rebar", 4, 5, "", 5.0, "철근 덜기"], "timberpile": ["plank", 5, 5, "", 5.0, "목재 덜기"],
	"cementmixer": ["cement", 2, 3, "", 6.0, "시멘트 덜기"], "sandmound": ["sand", 6, 10, "shovel", 5.0, "모래 퍼 담기"],
	"brick": ["brick", 3, 3, "break", 7.0, "성한 벽돌 캐기"], "bricklow": ["brick", 3, 2, "break", 6.0, "성한 벽돌 캐기"], "brickpier": ["brick", 3, 2, "break", 6.0, "성한 벽돌 캐기"],
}
const BREAK := ["pickaxe", "hammer", "sledge", "maul", "crowbar", "shovel"]


# ---------------------------------------------------------------- 캐기

static func _held(p: Player, any: Array) -> bool:
	return any.has(Gear.base_of(p.equipped)) or any.has(Gear.base_of(p.off_hand))


## 바라보는 칸에서 캘 수 있는 것: {"at" 자리, "item", "n", "secs", "say", "sound"}. 없으면 빈 사전
static func dig(p: Player) -> Dictionary:
	var w := p.world
	if p.level != 0 or p.vehicle != null or w.floors.now != 0 or not p.hauling.is_empty():
		return {}
	var here := w.cell_of(p.position)
	var c := here + p.facing
	if w.barred(here, p.facing) or w.is_settlement(c):
		return {}
	var root := w.thing_root(c)
	var pile: Array = PILES.get(w.thing_at(root).get("id", ""), [])
	if not pile.is_empty():
		if pile[3] == "shovel" and not _held(p, ["shovel"]) or pile[3] == "break" and not _held(p, BREAK) or taken(w, root) >= pile[2]:
			return {}
		return {"at": root, "item": pile[0], "n": pile[1], "secs": pile[4], "say": pile[5], "sound": {"shovel": "rustle", "break": "hammer"}.get(pile[3], "clack")}
	if not _held(p, ["shovel"]) or not w.is_open(c) or w.things_on(c) or w.slabs.has(c) or w.has_loot(c, 0) or w.building_at(c) >= 0 or taken(w, c) >= SCOOPS:
		return {}
	var t := w.tile_at(c)
	if not ",:".contains(t) or not wet(w, c):
		return {}
	return {"at": c, "item": "clay" if t == "," else "sand", "n": 4, "secs": 5.5, "say": "진흙 파기" if t == "," else "모래 퍼 담기", "sound": "rustle"}


## 물에서 두 칸 안
static func wet(w: WorldMap, c: Vector2i) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			if absi(x) + absi(y) < 4 and w.tile_at(c + Vector2i(x, y)) == "~":
				return true
	return false


static func taken(w: WorldMap, c: Vector2i) -> int:
	var d: Array = w.dug.get(c, [])
	return 0 if d.is_empty() or w.now - d[1] > REGROW else int(d[0])


static func hint(p: Player) -> String:
	var d := dig(p)
	return "" if d.is_empty() else "E: " + d["say"]


## E키. 할 일이 있었으면 true
static func use(p: Player) -> bool:
	var d := dig(p)
	if d.is_empty():
		return false
	if not p.busy_hands():
		_start(p, d)
	return true


static func _start(p: Player, d: Dictionary) -> void:
	p.begin_chore(d["secs"], func() -> void:
		var now := dig(p)
		if now.is_empty() or now["at"] != d["at"]:
			return
		if p.stamina < 8.0:
			p.message.emit("숨이 차서 팔이 안 올라간다")
			return
		p.stamina -= 8.0
		p.world.dug[d["at"]] = [taken(p.world, d["at"]) + 1, p.world.now]
		p.add_item(d["item"], d["n"])
		p.world.make_noise(p.position, 220.0 if d["sound"] == "hammer" else 90.0)
		p.gain_tree_xp("engineer", 2.0)
		p.message.emit("%s %d" % [Gear.label(d["item"]), d["n"]])
		if not dig(p).is_empty() and p.load_ratio() < 1.0:
			_start(p, dig(p)), d["sound"])     # 움직일 때까지 이어서 해요


static func write(w: WorldMap) -> Array:
	var out: Array = []
	for c: Vector2i in w.dug:
		if taken(w, c) > 0:
			out.append([c.x, c.y, w.dug[c][0], w.dug[c][1]])
	return out


static func read(w: WorldMap, a: Array) -> void:
	w.dug = {}
	for one: Array in a:
		w.dug[Vector2i(int(one[0]), int(one[1]))] = [int(one[2]), float(one[3])]


# ---------------------------------------------------------------- 곁에 쌓아 둔 재료

## 곁의 더미들: 물건 이름 -> 수가 적힌 사전과 그 칸
static func _stores(p: Player) -> Array:
	var w := p.world
	var here := w.cell_of(p.position)
	var out: Array = []
	if p.level != 0 or w.floors.now != 0:
		return out
	for y in range(-REACH, REACH + 1):
		for x in range(-REACH, REACH + 1):
			var c := here + Vector2i(x, y)
			if w.facilities.has(c) and w.facilities[c]["type"] == "N":
				out.append([w.facilities[c]["items"], c, "box"])
			elif absi(x) <= 3 and absi(y) <= 3 and w.has_loot(c, 0) and w.loot[Vector3i(c.x, c.y, 0)]["items"].has("drop"):
				out.append([w.loot[Vector3i(c.x, c.y, 0)]["items"], c, "pile"])
	for v: Vehicle in p.get_tree().get_nodes_in_group("vehicles"):
		if not v.cargo.is_empty() and v.level == 0 and v.position.distance_squared_to(p.position) < 90000.0 and v.gap_to(p.position) < 190.0:
			out.append([v.cargo, v, "car"])
	return out


static func have(p: Player, item: String, stores := []) -> int:
	var n := p.get_item(item)
	if item.contains(":"):
		return n
	for s: Array in (stores if not stores.is_empty() else _stores(p)):
		n += int(s[0].get(item, 0))
	return n


static func can(p: Player, cost: Dictionary) -> bool:
	if p._has_cost(cost):
		return true
	var stores := _stores(p)
	if stores.is_empty():
		return false
	for item: String in cost:
		if have(p, item, stores) < cost[item]:
			return false
	return true


## 더미들에서 이만큼 덜어 내요
static func draw(w: WorldMap, cost: Dictionary, stores: Array) -> void:
	for item: String in cost:
		var left: int = cost[item]
		for s: Array in stores:
			var n := mini(left, int(s[0].get(item, 0)))
			if n <= 0:
				continue
			left -= n
			match s[2]:
				"pile": Lumber._change(w, s[1], item, -n)
				"car": s[1].add_cargo(item, -n)
				_:
					s[0][item] -= n
					if s[0][item] <= 0:
						s[0].erase(item)
					w.touch(s[1])


## 내 짐에서 먼저, 모자라면 곁의 더미에서
static func pay(p: Player, cost: Dictionary) -> void:
	var stores: Array = [] if p._has_cost(cost) else _stores(p)
	for item: String in cost:
		var left: int = cost[item]
		if stores.is_empty() or item.contains(":"):
			p._pay({item: left})
			continue
		var mine := mini(left, p.get_item(item))
		if mine > 0:
			p.add_item(item, -mine)
			left -= mine
		draw(p.world, {item: left}, stores)
