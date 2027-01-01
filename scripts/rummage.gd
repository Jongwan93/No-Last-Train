class_name Rummage
extends RefCounted
## 둘레 뒤지기의 규칙: 손 닿는 통(상자, 가구, 발밑에 놓인 것)을 모으고, 하나씩 살펴보고, 골라서 꺼내요. 창은 loot_panel.gd.
##  - F를 짧게 누르면 창이 떠요. 누르고 있으면 예전처럼 다 챙겨요.
##  - 처음 보는 통은 서서 들여다보는 동안 물건이 하나씩 눈에 들어와요. 움직이면 멈춰요.
##  - 다 안 가져가도 돼요. 남긴 것은 그 통에 그대로 있어요.
##  - 잡동사니(trinkets.gd)만 남은 통은 "다 뒤진 것"으로 쳐요. 그래도 창에는 보이고 꺼낼 수 있어요.
## 통 하나 = {"kind": "crate"/"furn"/"body", "cell", "box": 세상에 적힌 사전 (body는 corpses.gd의 시체), "type"}

const AROUND: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]


## 손 닿는 통들. 바라보는 쪽의 것이 먼저예요
static func spots(p: Player) -> Array:
	var out: Array = []
	if p.dead or p.vehicle != null or p.away or p.asleep:
		return out
	var w := p.world
	var here := w.cell_of(p.position)
	var seen := {}
	for d: Vector2i in AROUND:
		var c := here + d
		if d != Vector2i.ZERO and not w.reach_clear(p.position, w.center_of(c).lerp(p.position, 0.3), p.level):
			continue
		var key := Vector3i(c.x, c.y, p.level)
		if w.has_loot(c, p.level):
			out.append({"kind": "crate", "cell": c, "box": w.loot[key], "type": "pile" if w.loot[key]["items"].has("drop") else "crate"})
		if p.level != 0 or absi(d.x) + absi(d.y) > 1:
			continue
		if w.tile_at(c) == "u" and not w.barred(here, d):
			var root := Plants.root(c, w.furniture.get(c, {}))
			var f: Dictionary = w.furniture.get(root, {})
			if not f.is_empty() and not seen.has(root) and Buildings.FURNITURE.get(f["type"], {}).get("loot", "") != "":
				seen[root] = true
				out.append({"kind": "furn", "cell": root, "box": f, "type": f["type"]})
	if p.corpses != null:
		var on := w.floors.now if p.level == 0 else -9
		for c: Dictionary in p.corpses.list:
			if c["floor"] == on and c["kind"] != "kid" and c["pos"].distance_squared_to(p.position) < Corpses.REACH * Corpses.REACH and w.reach_clear(p.position, c["pos"].lerp(p.position, 0.3), p.level):
				p.corpses.fill(c)
				out.append({"kind": "body", "cell": w.cell_of(c["pos"]), "box": c, "type": "body"})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank(p, a) < rank(p, b))
	return out


static func rank(p: Player, s: Dictionary) -> float:
	return spot(p, s).distance_to(p.position + Vector2(p.facing) * 26.0) + (500.0 if empty(s) else 0.0)


static func spot(p: Player, s: Dictionary) -> Vector2:
	return s["box"]["pos"] if s["kind"] == "body" else p.world.center_of(s["cell"])


static func name_of(s: Dictionary) -> String:
	return {"crate": "상자", "pile": "바닥에 놓인 것", "body": "시체"}.get(s["type"], "") if s["kind"] != "furn" else String(Buildings.FURNITURE[s["type"]]["name"])


static func same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a["kind"] == b["kind"] and a["cell"] == b["cell"] and (a["kind"] != "body" or is_same(a["box"], b["box"]))


## 안을 이미 들여다봤는지 (내가 내려놓은 것은 다 알아요)
static func known(s: Dictionary) -> bool:
	return s["box"].get("seen", false) or s["box"]["searched"] or s["type"] == "pile"


static func empty(s: Dictionary) -> bool:
	return known(s) and things(s).is_empty()


## 보이는 물건들 [[이름, 수]]. 닳은 정도 같은 꼬리표는 빼요
static func things(s: Dictionary) -> Array:
	var out: Array = []
	for name: String in s["box"].get("items", {}):
		if name != "drop" and not name.begins_with("wear:") and not name.begins_with("born:"):
			out.append([name, int(s["box"]["items"][name])])
	return out


## 다 들여다봤어요
static func found(p: Player, s: Dictionary) -> void:
	var box: Dictionary = s["box"]
	if known(s):
		return
	box["seen"] = true
	p.world.make_noise(p.position, Player.NOISE_SEARCH * p.perk_f("search_noise", 1.0))
	p.get_tree().call_group.call_deferred("bounty", "on_search", p.position)
	for name: String in box["items"].keys():
		if name.begins_with("ammo:"):
			box["items"][name] = roundi(box["items"][name] * p.perk_f("ammo_find", 1.0))
	p.gain_tree_xp("stealth", 4.0)
	p.habits.add("search")
	if s["kind"] == "body":
		p.corpses.peeked(s["box"])
	elif p.forts != null:
		p.forts.took(p.world.cell_of(p.position))
	settle(p, s)


## 하나(또는 name이 비면 전부) 꺼내요. 가방에 안 들어가는 것은 통에 남아요
static func take(p: Player, s: Dictionary, name := "") -> void:
	if not known(s) or not p.world.has_loot(s["cell"], p.level) and s["kind"] == "crate":
		return
	var items: Dictionary = s["box"]["items"]
	var mine := {}
	for one: String in items.keys():
		if name == "" or one == name or one == "wear:" + name or one == "born:" + name or name.begins_with("w:") and one == "wear:" + name.substr(2):
			if one != "drop":
				mine[one] = items[one]
				items.erase(one)
	var rest: Dictionary = p.stow(mine, true, true)
	for one: String in rest:
		items[one] = rest[one]
	settle(p, s)
	if s["kind"] != "body":
		p.world.touch(s["cell"])


## 쓸 만한 것이 더 없으면 다 뒤진 것이에요
static func settle(p: Player, s: Dictionary) -> void:
	if things(s).is_empty():
		clear(p, s)
	elif s["kind"] != "crate" and not s["box"]["searched"] and Trinkets.all_junk(s["box"]["items"]):
		s["box"]["searched"] = true
		p.world.changed.emit()


## 비었어요
static func clear(p: Player, s: Dictionary) -> void:
	if s["kind"] == "crate":
		p.world.take_loot(s["cell"], p.level)
		s["box"]["searched"] = true
	else:
		s["box"]["items"] = {}
		s["box"]["searched"] = true
		if s["kind"] != "body":
			p.world.touch(s["cell"])
	p.world.changed.emit()
