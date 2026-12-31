class_name Carpentry
extends RefCounted
## 손으로 짓는 집: 판자벽, 창, 문, 울타리, 마루, 지붕, 계단, 망루.
## 벽은 칸과 칸 사이의 선이에요 (sector.gd의 edge). world.built에 Vector3i(칸 x, 칸 y, 쪽)으로 적고, 쪽은 늘 그 칸의 북(0)이나 서(2)예요.
## 마루와 지붕, 계단은 칸마다 world.slabs에 적어요: {"t": 마루 밑의 땅, "floor", "roof", "stair": 오르는 쪽}
## 지붕을 덮은 칸은 구역의 지붕 높이가 1이 돼서, 비를 피하고 그 위를 걸을 수 있어요.

const NONE := Vector3i(-1, -1, -1)
const WOOD := Color("a88256")
const HIGH := 72.0                # 벽의 높이 (WorldMap.LOW_H와 같아요)
const MID := 50.0                 # 담의 높이
const STUB := 13.0                # 안이 보이게 낮게 자른 벽의 높이
const THICK := 0.05               # 벽 두께의 절반 (칸)
const SPAN := 3                   # 지붕이 벽에서 이만큼(칸)까지만 뻗어요
const PLATE := 320.0              # 철판이 더 버티는 만큼
## 벽에 서는 것들. see = 너머가 보여요, low = 넘어가고 너머로 때릴 수 있어요, mid = 키만 한 담 (지붕은 못 받쳐요), leaf = 여닫아요. mend, back은 재료의 것 대신
const PIECES := {
	"wall": {"name": "판자벽", "hp": 240.0}, "window": {"name": "창 낸 벽", "hp": 180.0, "see": true},
	"door": {"name": "판자문", "hp": 170.0, "leaf": true},
	"rail": {"name": "나무 울타리", "hp": 90.0, "see": true, "low": true}, "gate": {"name": "울타리 문", "hp": 80.0, "see": true, "low": true, "leaf": true},
	"yard": {"name": "널담", "hp": 150.0, "mid": true}, "mesh": {"name": "철망 담", "hp": 170.0, "see": true, "mid": true, "mend": {"wire": 1}, "back": {"wire": 1, "scrap": 1}},
	"ygate": {"name": "널대문", "hp": 150.0, "mid": true, "leaf": true},
	"shutter": {"name": "차고 셔터", "hp": 420.0, "leaf": true, "mend": {"scrap": 2}, "back": {"scrap": 4, "part": 1}},
	"draw": {"name": "도개교", "hp": 300.0, "mid": true, "mend": {"plank": 2, "nails": 2}, "back": {"plank": 4, "rope": 1}},
}
## 담 위에 얹는 것. hp = 얼마나 버티는지, cost = 새로 얹는 데 드는 것
const TOPS := {"wire": {"name": "철조망", "hp": 70.0}, "glass": {"name": "유리 조각", "hp": 48.0}}
## 집을 짓는 재료. hp, secs = 판자의 몇 배인지, burn = 불에 얼마나 상하는지 (1 = 다 탐), mend = 손보는 데 드는 것, back = 뜯어낸 벽에서 건지는 것
const MATS := {
	"wood": {"name": "판자", "hp": 1.0, "secs": 1.0, "burn": 1.0, "col": WOOD, "mend": {"plank": 1, "nails": 2}, "back": {"plank": 2, "nails": 2}},
	"log": {"name": "통나무", "hp": 1.8, "secs": 1.5, "burn": 0.55, "col": Color("8a6544"), "mend": {"log": 1, "nails": 1}, "back": {"log": 1, "nails": 1}},
	"brick": {"name": "벽돌", "hp": 3.4, "secs": 2.2, "burn": 0.0, "col": Color("a05a48"), "mend": {"brick": 2, "mortar": 1}, "back": {"brick": 4}},
	"con": {"name": "콘크리트", "hp": 5.5, "secs": 2.8, "burn": 0.0, "col": Color("a3a39c"), "mend": {"mortar": 1}, "back": {"rebar": 1}},
}
const SECS := {"wall": 5.0, "window": 6.0, "door": 7.0, "rail": 2.5, "gate": 4.0, "yard": 4.0, "mesh": 5.0, "ygate": 7.0, "shutter": 14.0, "draw": 22.0, "top": 5.0, "floor": 3.0, "pier": 5.0, "roof": 5.0, "stair": 9.0, "plate": 6.0, "M": 14.0}
const ALL: Array[Dictionary] = [
	{"id": "c:wall", "name": "판자벽", "cost": {"plank": 3, "nails": 4}, "zone": false, "desc": "바라보는 쪽 칸 끝에 세운다. 망치가 있어야 한다"},
	{"id": "c:window", "name": "창 낸 벽", "cost": {"plank": 3, "nails": 6}, "zone": false, "desc": "밖을 내다보고 쏠 수 있다. 급하면 넘어 다닌다"},
	{"id": "c:door", "name": "판자문", "cost": {"plank": 3, "nails": 6, "scrap": 1}, "zone": false, "desc": "여닫는 문"},
	{"id": "c:floor", "name": "마루", "cost": {"plank": 2, "nails": 3}, "zone": false, "desc": "맨땅에 널을 깐다. 가구를 놓을 수 있다"},
	{"id": "c:roof", "name": "지붕", "cost": {"plank": 3, "nails": 4}, "zone": false, "desc": "벽에서 세 칸까지 덮는다. 비를 막고, 위를 걸을 수 있다"},
	{"id": "c:stair", "name": "계단", "cost": {"plank": 6, "nails": 10}, "zone": false, "desc": "지붕을 덮은 칸에 놓으면 지붕 위로 걸어 올라간다"},
	{"id": "c:rail", "name": "나무 울타리", "cost": {"plank": 1, "nails": 3}, "zone": false, "desc": "허리 높이. 뛰어넘을 수 있고, 너머로 때릴 수 있다"},
	{"id": "c:gate", "name": "울타리 문", "cost": {"plank": 2, "nails": 3, "scrap": 1}, "zone": false, "desc": "울타리에 다는 문. 차도 드나든다"},
	{"id": "c:wall.log", "name": "통나무벽", "cost": {"log": 2, "nails": 2}, "zone": false, "desc": "판자보다 훨씬 두껍다. 불이 붙어도 한 번은 버틴다"},
	{"id": "c:window.log", "name": "창 낸 통나무벽", "cost": {"log": 2, "nails": 4}, "zone": false, "desc": "밖을 내다보고 쏠 수 있다"},
	{"id": "c:door.log", "name": "통나무집 문", "cost": {"log": 1, "plank": 2, "nails": 6, "scrap": 1}, "zone": false, "desc": "통나무 문틀에 단 문"},
	{"id": "c:roof.log", "name": "너와 지붕", "cost": {"log": 1, "nails": 6}, "zone": false, "desc": "통나무를 얇게 쪼개 비늘처럼 얹는다"},
	{"id": "c:wall.brick", "name": "벽돌벽", "cost": {"brick": 6, "mortar": 1}, "zone": false, "desc": "불에 안 타고 오래 버틴다. 흙손이 있어야 쌓는다"},
	{"id": "c:window.brick", "name": "창 낸 벽돌벽", "cost": {"brick": 5, "mortar": 1, "plank": 1}, "zone": false, "desc": "밖을 내다보고 쏠 수 있다"},
	{"id": "c:door.brick", "name": "벽돌집 문", "cost": {"brick": 4, "mortar": 1, "plank": 2, "nails": 4}, "zone": false, "desc": "벽돌 문틀에 단 문"},
	{"id": "c:floor.brick", "name": "벽돌 바닥", "cost": {"brick": 3, "sand": 1}, "zone": false, "desc": "모래를 깔고 벽돌을 맞춰 놓는다"},
	{"id": "c:roof.brick", "name": "기와 지붕", "cost": {"rooftile": 4, "plank": 2, "nails": 4}, "zone": false, "desc": "구운 기와를 얹는다. 불똥이 튀어도 안 탄다"},
	{"id": "c:wall.con", "name": "콘크리트벽", "cost": {"mortar": 3, "rebar": 1, "plank": 1}, "zone": false, "desc": "거푸집에 철근을 세우고 붓는다. 가장 단단하다"},
	{"id": "c:window.con", "name": "창 낸 콘크리트벽", "cost": {"mortar": 3, "rebar": 1, "plank": 2}, "zone": false, "desc": "밖을 내다보고 쏠 수 있다"},
	{"id": "c:door.con", "name": "콘크리트집 문", "cost": {"mortar": 2, "rebar": 1, "plank": 2, "nails": 4}, "zone": false, "desc": "콘크리트 문틀에 단 문"},
	{"id": "c:floor.con", "name": "콘크리트 바닥", "cost": {"mortar": 2}, "zone": false, "desc": "평평하게 부어 굳힌다"},
	{"id": "c:roof.con", "name": "슬래브 지붕", "cost": {"mortar": 3, "rebar": 2}, "zone": false, "desc": "평평한 옥상이 된다"},
	{"id": "c:yard", "name": "널담", "cost": {"plank": 2, "nails": 4}, "zone": false, "desc": "키만 한 담. 안이 안 보인다. 지붕은 못 얹는다"},
	{"id": "c:yard.log", "name": "통나무 울짱", "cost": {"log": 2, "wire": 1}, "zone": false, "desc": "끝을 깎은 통나무를 촘촘히 세운다"},
	{"id": "c:yard.brick", "name": "벽돌담", "cost": {"brick": 4, "mortar": 1}, "zone": false, "desc": "좀처럼 무너지지 않는다. 흙손이 있어야 쌓는다"},
	{"id": "c:yard.con", "name": "콘크리트담", "cost": {"mortar": 2, "rebar": 1}, "zone": false, "desc": "떼로 두드려도 한참 버틴다"},
	{"id": "c:mesh", "name": "철망 담", "cost": {"wire": 2, "scrap": 2}, "zone": false, "desc": "너머가 보이고, 쏠 수도 있다"},
	{"id": "c:ygate", "name": "널대문", "cost": {"plank": 4, "nails": 6, "scrap": 1}, "zone": false, "desc": "담에 다는 문. 차도 드나든다"},
	{"id": "c:shutter", "name": "차고 셔터", "cost": {"scrap": 8, "part": 2, "nails": 4}, "zone": false, "desc": "전기가 들어오면 내가 모는 차를 알아보고 저절로 말려 올라간다. 여느 문처럼 손으로도 연다"},
	{"id": "c:moat", "name": "해자", "cost": {}, "zone": false, "desc": "삽으로 땅을 파면 물이 고인다. 빠진 놈은 허우적거리느라 아주 느려진다. 판 데를 다시 짚으면 메운다"},
	{"id": "c:bridge", "name": "도개교", "cost": {"plank": 8, "log": 2, "nails": 10, "rope": 2}, "zone": false, "desc": "해자 세 칸까지 건너는 다리. 기둥 곁에서 들어 올리고 내린다"},
	{"id": "c:wire", "name": "철조망 얹기", "cost": {"barbwire": 1}, "zone": false, "desc": "울타리나 담 위에 감는다. 타고 넘던 놈이 걸려 떨어진다"},
	{"id": "c:glass", "name": "유리 조각 박기", "cost": {"glassbottle": 2, "mortar": 1}, "zone": false, "desc": "벽돌담이나 콘크리트담 위에 박는다. 넘어오긴 해도 크게 다친다"},
	{"id": "c:pier", "name": "잔교", "cost": {"plank": 3, "nails": 3, "log": 1}, "zone": false, "desc": "물 위에 말뚝을 박고 널을 깐다. 뭍에서부터 한 칸씩 이어 나간다"},
	{"id": "M", "name": "망루", "cost": {"plank": 8, "nails": 14, "rope": 1}, "zone": false, "desc": "사다리로 올라가 멀리 내다본다. 밑동을 두드리면 무너진다"},
	{"id": "c:plate", "name": "철판 덧대기", "cost": {"steel": 1, "nails": 6}, "zone": false, "desc": "세워 둔 벽이나 문에 박는다. 훨씬 오래 버틴다"},
]


## 목록의 이름을 [조각, 재료]로
static func cut(id: String) -> Array[String]:
	var a := id.trim_prefix("c:").split(".")
	return [a[0], a[1] if a.size() > 1 else "wood"]


## 벽이나 마루 한 조각의 재료
static func mat_of(b: Dictionary) -> String:
	return b.get("m", "wood")


## 이 칸에 깐 것(floor, roof)의 재료. 안 깔았으면 ""
static func laid(world: WorldMap, cell: Vector2i, id: String) -> String:
	var v: Variant = world.slabs.get(cell, {}).get(id, "")
	return v if v is String else "wood"


## 목록에서 이 조각을 찾아요
static func entry(id: String, m: String) -> Dictionary:
	var want := "c:" + id + ("" if m == "wood" else "." + m)
	for b: Dictionary in ALL:
		if b["id"] == want:
			return b
	return {}


# ---------------------------------------------------------------- 자리

## 이 칸의 dir 쪽 변의 이름
static func key(cell: Vector2i, dir: Vector2i) -> Vector3i:
	match dir:
		Vector2i.UP: return Vector3i(cell.x, cell.y, 0)
		Vector2i.DOWN: return Vector3i(cell.x, cell.y + 1, 0)
		Vector2i.LEFT: return Vector3i(cell.x, cell.y, 2)
	return Vector3i(cell.x + 1, cell.y, 2)


## 변의 앞(남이나 동)과 뒤(북이나 서)의 칸
static func sides(e: Vector3i) -> Array[Vector2i]:
	var c := Vector2i(e.x, e.y)
	return [c, c + WorldMap.DIRS[e.z]]


static func middle(e: Vector3i) -> Vector2:
	return (Vector2(e.x, e.y) + (Vector2(0.5, 0.0) if e.z == 0 else Vector2(0.0, 0.5))) * WorldMap.TILE


## 이 사람이 바라보는 쪽 변에 서 있는 내 벽. 없으면 NONE
static func facing(p: Player) -> Vector3i:
	if p.world.built.is_empty() or p.level != 0 or p.world.floors.now > 0:
		return NONE
	var e := key(p.world.cell_of(p.position), p.facing)
	return e if p.world.built.has(e) else NONE


static func name_of(world: WorldMap, e: Vector3i) -> String:
	var b: Dictionary = world.built[e]
	var one := entry(b["id"], mat_of(b))
	return one["name"] if not one.is_empty() else PIECES[b["id"]]["name"]


static func max_hp(b: Dictionary) -> float:
	return PIECES[b["id"]]["hp"] * MATS[mat_of(b)]["hp"]


## 문짝이 달린 변의 문 칸. 문이 아니면 (-1, -1)
static func leaf_cell(b: Dictionary) -> Vector2i:
	return b.get("at", Vector2i(-1, -1))


## 이 문 칸에 달린 내 문. 없으면 NONE
static func door_at(world: WorldMap, cell: Vector2i) -> Vector3i:
	if world.built.is_empty():
		return NONE
	var k := Sector.leaf_of(world.edge_of(cell))
	if k < 0:
		return NONE
	var e := key(cell, WorldMap.DIRS[k])
	return e if world.built.has(e) else NONE


## 두 칸 사이가 내 창이나 울타리라 너머가 보이는지. reach = 손이 닿는지(울타리만). 비스듬한 칸은 한쪽으로만 돌아가도 돼요
static func over(world: WorldMap, a: Vector2i, b: Vector2i, reach: bool) -> bool:
	var d := b - a
	if d.x == 0 or d.y == 0:
		return _passes(world, a, d.sign(), reach)
	var h := Vector2i(signi(d.x), 0)
	var v := Vector2i(0, signi(d.y))
	return _passes(world, a, h, reach) and _passes(world, a + h, v, reach) or _passes(world, a, v, reach) and _passes(world, a + v, h, reach)


static func _passes(world: WorldMap, c: Vector2i, dir: Vector2i, reach: bool) -> bool:
	if not world.barred(c, dir):
		return true
	var b: Dictionary = world.built.get(key(c, dir), {})
	return not b.is_empty() and PIECES[b["id"]].has("low" if reach else "see")


## 이 칸의 막힌 네 쪽 가운데 너머가 보이는 쪽들 (sight.gd)
static func see_through(world: WorldMap, cell: Vector2i) -> int:
	var out := 0
	for k in 4:
		var b: Dictionary = world.built.get(key(cell, WorldMap.DIRS[k]), {})
		if not b.is_empty() and PIECES[b["id"]].has("see"):
			out |= 1 << k
	return out


## 마루나 문이 가린 원래 땅
static func ground_of(world: WorldMap, cell: Vector2i, tile: String) -> String:
	if tile == "d" or tile == "o":
		var e := door_at(world, cell)
		if e != NONE:
			return world.built[e]["t"]
	return tile


# ---------------------------------------------------------------- 짓기

## 지금 바라보는 데에 id를 지을 수 없는 까닭. 지을 수 있으면 ""
static func why_not(p: Player, id: String, swap := false) -> String:
	if p.level > 0:
		return "여기에는 지을 수 없다"
	return refuse(p.world, p.world.cell_of(p.position), p.facing, id, swap, p)


## 이 칸(here)에 서서 dir 쪽에 지을 수 없는 까닭. 주민이 지을 때도 물어요 (upkeep.gd)
static func refuse(world: WorldMap, here: Vector2i, dir: Vector2i, id: String, swap: bool, who: Node) -> String:
	var front := here + dir
	if world.floors.now > 0 or here.y < 0 or not world.inside(front):
		return "여기에는 지을 수 없다"
	for c: Vector2i in [here, front]:
		if world.building_at(c) >= 0:
			return "이미 서 있는 건물에는 덧댈 수 없다"
		if world.is_settlement(c):
			return "남의 터에는 지을 수 없다"
	var t := world.tile_at(front)
	if PIECES.has(id):
		if not swap and (world.built.has(key(here, dir)) or world.barred(here, dir)):
			return "이미 막혀 있다"
		if world.parked.has(here) or world.parked.has(front):
			return "차가 걸린다"
		if not WorldMap.GROUND.contains(world.tile_at(here)) and world.tile_at(here) != "d" or " ~HT".contains(t):
			return "여기에는 지을 수 없다"
		if not swap and PIECES[id].has("leaf") and _leaf_spot(world, here, dir).x < 0:
			return "문이 드나들 자리가 막혀 있다"
		if who != null and _in_the_way(who, key(here, dir)):
			return "누가 서 있어서 지을 수 없다"
		return ""
	if world.barred(here, dir):
		return "벽 너머에는 못 짓는다"
	var s: Dictionary = world.slabs.get(front, {})
	match id:
		"pier":
			if t != "~":
				return "물 위에 놓아야 한다"
			var off := 0
			for y in range(-1, 2):
				for x in range(-1, 2):
					off += int(world.tile_at(front + Vector2i(x, y)) == "~")
			if off == 9 and not world.slabs.get(here, {}).has("pier"):
				return "뭍에서부터 이어 놓아야 한다"
		"floor":
			if s.has("floor") and not swap:
				return "이미 마루가 깔려 있다"
			if not swap and not world.is_open(front) or world.things_on(front) or world.parked.has(front):
				return "여기에는 마루를 깔 수 없다"
		"M":
			if not world.is_open(front) or world.things_on(front) or world.parked.has(front) or s.has("roof"):
				return "여기에는 망루를 세울 수 없다"
		"roof":
			if swap:
				return ""
			if s.has("roof"):
				return "이미 지붕이 덮여 있다"
			if world.roof_of(front) > 0 or not (WorldMap.GROUND + "du").contains(t) and not world.facilities.has(front) or world.deck_at(front) > 0:
				return "여기에는 지붕을 덮을 수 없다"
			if not _held_up(world, front):
				return "받쳐 줄 벽이 너무 멀다"
		"stair":
			if not s.has("roof"):
				return "먼저 그 위에 지붕을 덮어야 한다"
			if s.has("stair") or not ".,:f".contains(t) or world.things_on(front):
				return "여기에는 계단을 놓을 수 없다"
	return ""


## 문짝을 달 칸: 변의 양쪽 가운데 걸을 수 있고 다른 문이 없는 칸
static func _leaf_spot(world: WorldMap, here: Vector2i, dir: Vector2i) -> Vector2i:
	for c: Vector2i in [here + dir, here]:
		if ".,:f".contains(world.tile_at(c)) and world.edge_of(c) < 16 and world.walkable(here + dir, 0):
			return c
	return Vector2i(-1, -1)


static func _in_the_way(p: Node, e: Vector3i) -> bool:
	for group in ["zombies", "residents", "customers", "raiders", "kids"]:
		for n: Node2D in p.get_tree().get_nodes_in_group(group):
			if touching(e, n.position, 13.0):
				return true
	return false


## 이 자리에 선 몸이 이 변에 걸치는지
static func touching(e: Vector3i, pos: Vector2, r: float) -> bool:
	var off := pos - middle(e)
	if e.z == 2:
		off = Vector2(off.y, off.x)
	return absf(off.y) < r and absf(off.x) < WorldMap.TILE * 0.5 + r


## B로 고른 것을 바라보는 데에 지어요
static func build(p: Player, item: Dictionary) -> void:
	var id := cut(item["id"])[0]
	var m := cut(item["id"])[1]
	var world := p.world
	if p.busy_hands():
		return
	if id in ["moat", "bridge"]:
		if id == "bridge" and Moat.at_hand(p) != NONE:
			_pry(p, "draw", world.cell_of(p.position) + p.facing)
			return
		Moat.build(p, item, id)
		return
	var tool := "trowel" if m in ["brick", "con"] or id == "glass" else "hammer"
	if not Bench.has_tool(p, tool):
		p.message.emit("망치가 있어야 한다" if tool == "hammer" else "흙손이 있어야 한다")
		return
	var here := world.cell_of(p.position)
	var dir := p.facing
	var e := key(here, dir)
	if id == "plate":
		_plate(p, item, e)
		return
	if TOPS.has(id):
		_top(p, item, e, id)
		return
	var old: Dictionary = world.built.get(e, {}) if PIECES.has(id) else {}
	if not old.is_empty() and old["id"] == id and mat_of(old) == m:
		_mend(p, e)
		return
	# 다른 재료나 다른 조각으로 짚으면 그 자리에서 바꿔요
	var swap := not old.is_empty() or id in ["floor", "roof"] and not laid(world, here + dir, id) in ["", m] and not world.barred(here, dir)
	if id == "pier" and world.slabs.get(here + dir, {}).has("pier") or id == "floor" and world.slabs.get(here + dir, {}).has("pier"):
		if id == "pier":
			_pry(p, "floor", here + dir)
		return
	if id == "roof" and laid(world, here + dir, id) == m and float(world.slabs[here + dir].get("worn", 0.0)) > 0.25:
		Upkeep.mend_roof(p, here + dir)
		return
	if not swap and _pry(p, id, here + dir):
		return
	var why := why_not(p, id, swap)
	if why == "" and not Masonry.can(p, item["cost"]):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"])
	if why != "":
		p.message.emit(why)
		return
	p.begin_chore(SECS[id] * MATS[m]["secs"] * p.perk_f("build_time", 1.0), func() -> void:
		var no := why_not(p, id, swap) if p.facing == dir and world.cell_of(p.position) == here else "자리에서 벗어났다"
		if no != "" or not Masonry.can(p, item["cost"]):
			p.message.emit(no if no != "" else "재료가 모자란다")
			return
		Masonry.pay(p, item["cost"])
		if PIECES.has(id):
			if swap and world.built.has(e):
				_salvage(p, world.built[e])
				pull(world, e, false)
				if PIECES[id].has("leaf") and _leaf_spot(world, here, dir).x < 0:
					_let_fall(world, sides(e))
					return
			raise(world, here, dir, id, m)
			if swap:
				_let_fall(world, sides(e))
			_step_back(p, e)
		elif id == "M":
			world.place_facility(here + dir, "M")
			world.facilities[here + dir]["rot"] = 0 if dir.y != 0 else 1
		else:
			if swap:
				_salvage(p, {"id": id, "m": laid(world, here + dir, id), "hp": 1.0, "plate": 0.0})
				world.slabs[here + dir][id] = true if m == "wood" else m
				Upkeep.fresh(world, here + dir)
				_changed(world, Vector3i(here.x + dir.x, here.y + dir.y, 0))
			else:
				lay(world, here + dir, "floor" if id == "pier" else id, WorldMap.DIRS.find(dir), m)
				if id == "pier":
					world.slabs[here + dir]["pier"] = true
					world.touch(here + dir)
		_noise(p, m), "squeak" if tool == "trowel" else "hammer")


static func _noise(p: Player, m := "wood") -> void:
	var soft := m in ["brick", "con"]                # 못질보다 조용해요
	p.world.make_noise(p.position, Player.NOISE_BUILD * (0.5 if soft else 1.0) * p.perk_f("build_noise", 1.0))
	Sfx.play("clack" if soft else "hammer")
	p.gain_tree_xp("engineer", 6.0)


## 벽이 선 자리에 몸이 걸쳤으면 칸 안쪽으로 물러서요
static func _step_back(p: Player, e: Vector3i) -> void:
	if not touching(e, p.position, Player.RADIUS + 1.0):
		return
	var c := (Vector2(p.world.cell_of(p.position)) + Vector2(0.5, 0.5)) * WorldMap.TILE
	var room := WorldMap.TILE * 0.5 - Player.RADIUS - 1.0
	p.position = p.position.clamp(c - Vector2(room, room), c + Vector2(room, room))


## 뜯어낸 벽에서 건지는 것
static func _salvage(p: Player, b: Dictionary) -> void:
	if b["plate"] > PLATE * 0.5:
		p.add_item("steel", 1)
	var whole: bool = b["hp"] > max_hp(b) * 0.5 if PIECES.has(b["id"]) else false
	var back: Dictionary = PIECES.get(b["id"], {}).get("back", MATS[mat_of(b)]["back"])
	if b.get("top", "") == "wire":
		p.add_item("barbwire", 1)
	for item: String in back:
		var n: int = back[item]
		if item in ["plank", "brick"] and (not whole or PIECES.get(b["id"], {}).has("low")):
			n = maxi(1, n / 2)
		p.add_item(item, n)


## 상한 벽을 손봐요: 판자벽이면 판자 하나와 못 두 개
static func _mend(p: Player, e: Vector3i) -> void:
	var b: Dictionary = p.world.built[e]
	if b["hp"] >= max_hp(b) - 0.5:
		p.message.emit("%s은(는) 멀쩡하다" % name_of(p.world, e))
		return
	var cost: Dictionary = PIECES[b["id"]].get("mend", MATS[mat_of(b)]["mend"])
	if not Masonry.can(p, cost):
		p.message.emit("손보려면 %s이(가) 있어야 한다" % p.cost_text(cost))
		return
	p.begin_chore(3.0, func() -> void:
		if p.world.built.get(e, {}) != b or not Masonry.can(p, cost):
			return
		Masonry.pay(p, cost)
		b["hp"] = minf(max_hp(b), b["hp"] + max_hp(b) * 0.6)
		p.world.touch(Vector2i(e.x, e.y))
		p.world.changed.emit()
		_noise(p, mat_of(b)), "hammer")


## 울타리나 담 위에 철조망이나 유리 조각을 얹을 수 없는 까닭
static func no_top(world: WorldMap, e: Vector3i, id: String) -> String:
	var b: Dictionary = world.built.get(e, {})
	if b.is_empty() or not (PIECES[b["id"]].has("low") or PIECES[b["id"]].has("mid")):
		return "울타리나 담을 바라보고 해야 한다"
	if id == "glass" and (b["id"] != "yard" or not mat_of(b) in ["brick", "con"]):
		return "유리 조각은 벽돌담이나 콘크리트담에만 박힌다"
	if b.get("top", "") == id and b["topp"] >= TOPS[id]["hp"] - 0.5:
		return "이미 얹혀 있다"
	return ""


static func _top(p: Player, item: Dictionary, e: Vector3i, id: String) -> void:
	var why := no_top(p.world, e, id)
	if why == "" and not Masonry.can(p, item["cost"]):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"])
	if why != "":
		p.message.emit(why)
		return
	p.begin_chore(SECS["top"], func() -> void:
		if no_top(p.world, e, id) != "" or not Masonry.can(p, item["cost"]):
			return
		Masonry.pay(p, item["cost"])
		crown(p.world, e, id)
		if id == "wire" and p.worn.get("hands", "") == "":
			p.hurt(2.0, ["l_hand", "r_hand"][randi() % 2], false, "wire")      # 맨손으로 만지면 긁혀요
		_noise(p, "con"), "squeak")


static func crown(world: WorldMap, e: Vector3i, id: String) -> void:
	world.built[e]["top"] = id
	world.built[e]["topp"] = float(TOPS[id]["hp"])
	world.built_rev += 1
	world.touch(Vector2i(e.x, e.y))
	world.changed.emit()


## 담 위의 것이 닳아요
static func fray(world: WorldMap, e: Vector3i, amount: float) -> void:
	var b: Dictionary = world.built.get(e, {})
	if not b.has("top"):
		return
	b["topp"] -= amount
	world.touch(Vector2i(e.x, e.y))
	if b["topp"] <= 0.0:
		b.erase("top")
		b.erase("topp")
		world.built_rev += 1
		Sfx.play("snap", middle(e))


## from에서 to로 곧장 갈 때 처음 만나는, 내가 세운 막힌 벽. 없으면 NONE
static func on_way(world: WorldMap, from: Vector2, to: Vector2) -> Vector3i:
	var c := world.cell_of(from)
	var last := world.cell_of(to)
	for i in 60:
		if c == last:
			break
		var d := to - (Vector2(c) + Vector2(0.5, 0.5)) * WorldMap.TILE
		var dir := Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y)))
		if world.barred(c, dir):
			var e := key(c, dir)
			return e if world.built.has(e) else NONE
		c += dir
	return NONE


static func _plate(p: Player, item: Dictionary, e: Vector3i) -> void:
	var b: Dictionary = p.world.built.get(e, {})
	var door := Doors.target(p) if b.is_empty() else Doors.NONE
	if door != Doors.NONE and not p.world.is_settlement(door) and not p.world.broken_doors.has(door) and Doors.leaf(p.world, door) == "" and door.y >= 0:
		if Doors.of(p.world, door).get("plate", 0.0) >= PLATE - 0.5:
			p.message.emit("이미 철판이 덮여 있다")
		elif not Masonry.can(p, item["cost"]):
			p.message.emit("재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"]))
		else:
			p.begin_chore(SECS["plate"], func() -> void:
				if Doors.target(p) == door and Masonry.can(p, item["cost"]):
					Masonry.pay(p, item["cost"])
					Doors.fit(p.world, door, "plate", WorldMap.DIRS.find(-p.facing))
					_noise(p), "clang")
		return
	if b.is_empty() or PIECES[b["id"]].has("low") or PIECES[b["id"]].has("mid"):
		p.message.emit("철판은 벽이나 문에 댄다")
		return
	if b["plate"] >= PLATE - 0.5:
		p.message.emit("이미 철판이 덮여 있다")
		return
	if not Masonry.can(p, item["cost"]):
		p.message.emit("재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"]))
		return
	p.begin_chore(SECS["plate"], func() -> void:
		if not p.world.built.has(e) or not Masonry.can(p, item["cost"]):
			return
		Masonry.pay(p, item["cost"])
		p.world.built[e]["plate"] = PLATE
		p.world.touch(Vector2i(e.x, e.y))
		p.world.changed.emit()
		_noise(p), "clang")


## 깔아 둔 마루나 지붕, 계단을 같은 것으로 다시 짚으면 뜯어요. 뜯었으면 true
static func _pry(p: Player, id: String, cell: Vector2i) -> bool:
	var s: Dictionary = p.world.slabs.get(cell, {})
	if not s.has(id) or p.world.barred(p.world.cell_of(p.position), p.facing):
		return false
	if id == "floor" and (p.world.tile_at(cell) != "f" or p.world.things_on(cell)):
		p.message.emit("위에 놓인 것부터 치워야 한다")
		return true
	if id == "roof" and s.has("stair"):
		p.message.emit("계단부터 뜯어야 한다")
		return true
	if id == "roof" and Loft.loaded(p.world, cell):
		p.message.emit("위층부터 뜯어야 한다")
		return true
	p.begin_chore(2.5, func() -> void:
		if not p.world.slabs.get(cell, {}).has(id):
			return
		var m := laid(p.world, cell, id) if id != "stair" else "wood"
		strip(p.world, cell, id)
		match m:
			"wood": p.add_item("plank", {"floor": 1, "roof": 1, "stair": 3}[id])
			"log": p.add_item("plank", 1)
			"brick": p.add_item("brick" if id == "floor" else "rooftile", 2)
			"con":
				if id == "roof":
					p.add_item("rebar", 1)
		_noise(p, m), "creak")
	return true


## 바라보는 벽을 뜯어내요 (X). 뜯을 것이 있었으면 true
static func tear(p: Player) -> bool:
	var e := facing(p)
	if e == NONE:
		return false
	if p.busy_hands():
		return true
	p.begin_chore(3.0 * MATS[mat_of(p.world.built[e])]["secs"], func() -> void:
		if not p.world.built.has(e):
			return
		_salvage(p, p.world.built[e])
		if p.world.built[e].has("at") and Doors.of(p.world, p.world.built[e]["at"]).has("leaf"):
			Doors._give(p, Doors.LEAVES[Doors.leaf(p.world, p.world.built[e]["at"])]["back"])
		pull(p.world, e)
		_noise(p), "creak")
	return true


# ---------------------------------------------------------------- 지도에 적기

## 변에 벽을 세워요
static func raise(world: WorldMap, here: Vector2i, dir: Vector2i, id: String, m := "wood") -> void:
	var e := key(here, dir)
	var b := {"id": id, "hp": float(PIECES[id]["hp"]) * float(MATS[m]["hp"]), "plate": 0.0}
	if m != "wood":
		b["m"] = m
	if PIECES[id].has("leaf"):
		var at := _leaf_spot(world, here, dir)
		b["at"] = at
		b["t"] = world.tile_at(at)
	world.built[e] = b
	Blueprint.done(world, e.x, e.y, e.z, 0)
	_wake(world, e)
	if b.has("at"):
		var k := WorldMap.DIRS.find(dir if b["at"] == here else -dir)
		var s := world._sector_at(b["at"])
		s.edge[(b["at"].y & 63) * 64 + (b["at"].x & 63)] |= 16 << k
		world.set_tile(b["at"], "d")
	else:
		world.bar(here, WorldMap.DIRS.find(dir), true)
	_changed(world, e)


## 변의 벽을 없애요. fall = 받치던 지붕도 내려앉아요
static func pull(world: WorldMap, e: Vector3i, fall := true) -> void:
	var b: Dictionary = world.built.get(e, {})
	if b.is_empty():
		return
	world.built.erase(e)
	if b["id"] == "draw":
		Moat.drop(world, e, b)
	if b.has("at"):
		var at: Vector2i = b["at"]
		var s := world._sector_at(at)
		if s != null:
			s.edge[(at.y & 63) * 64 + (at.x & 63)] &= 15
		world.set_tile(at, b["t"])
		world.broken_doors.erase(at)
		world.door_hp.erase(at)
		world.fits.erase(at)
	world.bar(Vector2i(e.x, e.y), e.z, false)
	_changed(world, e)
	if fall:
		_let_fall(world, sides(e))


static func _wake(world: WorldMap, e: Vector3i) -> void:
	for c in sides(e):
		var s := world._sector_at(c)
		if s != null:
			s.busy_known = false


static func _changed(world: WorldMap, e: Vector3i) -> void:
	world.built_rev += 1
	world._forget_paths()
	var made := false
	for c in sides(e):
		world.touch(c)
		made = world._rezone(c) or made
	world.changed.emit()
	if made:
		world.zone_formed.emit()


## 칸에 마루, 지붕, 계단을 놓아요
static func lay(world: WorldMap, cell: Vector2i, id: String, rot := 0, m := "wood") -> void:
	var s: Dictionary = world.slabs.get_or_add(cell, {})
	Blueprint.done(world, cell.x, cell.y, 0, Blueprint.LAYERS[id])
	match id:
		"floor":
			s["t"] = world.tile_at(cell)
			s["floor"] = true if m == "wood" else m
			world.set_tile(cell, "f")
		"roof":
			s["roof"] = true if m == "wood" else m
			world.set_roof(cell, 1)
		"stair":
			s["stair"] = rot
			s["was"] = world.tile_at(cell)
			world.set_tile(cell, "^")
	_changed(world, Vector3i(cell.x, cell.y, 0))


static func strip(world: WorldMap, cell: Vector2i, id: String) -> void:
	var s: Dictionary = world.slabs.get(cell, {})
	if not s.has(id):
		return
	s.erase(id)
	match id:
		"floor":
			world.set_tile(cell, s["t"])
			s.erase("t")
			s.erase("pier")
		"roof":
			world.set_roof(cell, 0)
			Loft.fall(world, [cell])
			Upkeep.fresh(world, cell)
			if s.has("stair"):
				strip(world, cell, "stair")
		"stair":
			world.set_tile(cell, s["was"])
			s.erase("was")
	if s.is_empty():
		world.slabs.erase(cell)
	_changed(world, Vector3i(cell.x, cell.y, 0))
	if id == "roof":
		_let_fall(world, [cell + Vector2i.UP, cell + Vector2i.DOWN, cell + Vector2i.LEFT, cell + Vector2i.RIGHT])


## 이 칸 둘레에 키 큰 벽이 서 있는지
static func _walled(world: WorldMap, cell: Vector2i) -> bool:
	for dir in WorldMap.DIRS:
		var b: Dictionary = world.built.get(key(cell, dir), {})
		if not b.is_empty() and not PIECES[b["id"]].has("low") and not PIECES[b["id"]].has("mid"):
			return true
	return false


## 지붕널을 이 칸까지 이으면 벽이 받쳐 주는지: 벽에서 덮인 칸을 따라 SPAN칸 안
static func _held_up(world: WorldMap, cell: Vector2i) -> bool:
	var ring: Array[Vector2i] = [cell]
	var seen := {cell: true}
	for step in SPAN:
		var next: Array[Vector2i] = []
		for c in ring:
			if _walled(world, c):
				return true
			for dir in WorldMap.DIRS:
				if not seen.has(c + dir) and world.slabs.get(c + dir, {}).has("roof"):
					seen[c + dir] = true
					next.append(c + dir)
		ring = next
	return false


## 받쳐 주던 벽이 없어진 지붕이 내려앉아요
static func _let_fall(world: WorldMap, near: Array) -> void:
	var queue: Array = near.duplicate()
	var seen := {}
	var fell: Array[Vector2i] = []
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if seen.has(c) or not world.slabs.get(c, {}).has("roof"):
			continue
		seen[c] = true
		for dir in WorldMap.DIRS:
			queue.append(c + dir)
	for c: Vector2i in seen:
		if not _held_up(world, c):
			fell.append(c)
	if fell.is_empty():
		return
	for c in fell:
		var s: Dictionary = world.slabs[c]
		if s.has("stair"):
			world.set_tile(c, s["was"])
			s.erase("stair")
			s.erase("was")
		s.erase("roof")
		Loft.fall(world, [c])
		Upkeep.fresh(world, c)
		world.set_roof(c, 0)
		if s.is_empty():
			world.slabs.erase(c)
	_changed(world, Vector3i(fell[0].x, fell[0].y, 0))
	world.roof_fell.emit(fell)


static var dust := WOOD              # 방금 무너진 벽의 가루 색

## 벽이 맞았어요. 철판부터 상해요. 무너졌으면 true
static func hit(world: WorldMap, e: Vector3i, amount: float) -> bool:
	var b: Dictionary = world.built.get(e, {})
	if b.is_empty():
		return false
	world.jolted.emit(e, clampf(0.5 + amount / 30.0, 0.5, 2.0))
	var had: float = b["plate"]
	b["plate"] = maxf(0.0, had - amount)
	b["hp"] -= maxf(0.0, amount - had)
	world.touch(Vector2i(e.x, e.y))
	if had > 0.0 and b["plate"] <= 0.0 or had <= 0.0 and int((b["hp"] + amount) / max_hp(b) * 3.0) != int(b["hp"] / max_hp(b) * 3.0):
		world.built_rev += 1
	if b["hp"] > 0.0:
		return false
	dust = MATS[mat_of(b)]["col"]
	pull(world, e)
	world.wall_broken.emit(e)
	return true


## 이 둘레(반지름 r)의 내 벽 전부에 피해를 줘요 (폭발)
static func shake(world: WorldMap, at: Vector2, r: float, amount: float) -> void:
	for e: Vector3i in world.built.keys():
		if world.built.has(e) and middle(e).distance_to(at) < r:
			hit(world, e, amount)


## 불이 이 칸에서 다 탔어요. 철판을 댄 벽은 살아남고, 벽돌과 콘크리트는 안 타요
static func burn(world: WorldMap, cell: Vector2i) -> void:
	for dir in WorldMap.DIRS:
		var e := key(cell, dir)
		if world.built.has(e) and world.built[e]["plate"] <= 0.0:
			hit(world, e, max_hp(world.built[e]) * float(MATS[mat_of(world.built[e])]["burn"]) * 1.01)
	for id in ["stair", "roof", "floor"]:
		if world.slabs.get(cell, {}).has(id) and (id == "stair" or MATS[laid(world, cell, id)]["burn"] > 0.0) and (id != "floor" or world.tile_at(cell) == "f"):
			strip(world, cell, id)


## 차가 여기 있으면 내 벽에 걸치는지. 걸친 변, 없으면 NONE
static func bump(world: WorldMap, pos: Vector2, way: Vector2, half: float, r: float) -> Vector3i:
	var n := maxi(1, ceili(half * 2.0 / 30.0))
	for i in n + 1:
		var at := pos + way * lerpf(-half, half, float(i) / n) if half > 0.0 else pos
		var c := world.cell_of(at)
		for dir in WorldMap.DIRS:
			var e := key(c, dir)
			if world.built.has(e) and world.barred(c, dir) and touching(e, at, r):
				return e
		if half <= 0.0:
			break
	return NONE


## 넘거나 올라갈 수 있는 것 (player.gd의 _find_action). 없으면 빈 사전
static func action(p: Player) -> Dictionary:
	var world := p.world
	var here := world.cell_of(p.position)
	var front := here + p.facing
	if p.level == 1 and world.facilities.get(here, {}).get("type", "") == "M":
		var out := front
		for dir: Vector2i in [p.facing] + WorldMap.DIRS:
			if world.walkable(here + dir, 0) and world.roof_of(here + dir) == 0:
				out = here + dir
				break
		if not world.walkable(out, 0):
			return {}
		return {"kind": "climb", "target": world.center_of(out), "cost": 3.0, "time": 1.2, "end_level": 0, "arc": 0.0, "noise": 70.0, "xp": 0.0, "hint": "Space: 사다리로 내려가기"}
	if p.level != 0 or world.floors.now > 0:
		return {}
	if world.tile_at(front) == "M":
		if p.load_ratio() > 1.0:
			return {"kind": "blocked", "msg": "짐이 너무 무거워서 사다리를 못 탄다", "hint": "짐이 너무 무겁다"}
		return {"kind": "climb", "target": world.center_of(front), "cost": 8.0, "time": 1.7, "end_level": 1, "arc": 0.0, "noise": 70.0, "xp": 0.0, "hint": "Space: 망루에 오르기"}
	var e := facing(p)
	if e == NONE or not world.walkable(front, 0):
		return {}
	var b: Dictionary = world.built[e]
	var kind: Dictionary = PIECES[b["id"]]
	if not kind.has("see") and not kind.has("mid") or not world.barred(here, p.facing):
		return {}
	var low := kind.has("low")
	if b["id"] == "draw":
		return {}
	if b.has("top"):
		return {"kind": "blocked", "msg": "위에 얹은 %s 때문에 못 넘는다" % TOPS[b["top"]]["name"], "hint": ""}
	if kind.has("mid"):
		return {"kind": "vault", "target": world.center_of(front), "cost": 16.0, "time": 1.15, "end_level": 0, "arc": 0.8, "noise": 80.0, "xp": 2.0, "hint": "Space: 담 넘기"}
	return {"kind": "vault", "target": world.center_of(front), "cost": 5.0 if low else 9.0, "time": 0.3 if low else 0.85, "end_level": 0, "arc": 0.55 if low else 0.45,
		"noise": 100.0 if low else 60.0, "xp": 2.0, "hint": "Space: 넘기" if low else "Space: 창으로 넘기"}


## 내 벽 가까이에 선 몸의 그리는 차례 (rooms.gd의 nudge와 같아요)
static func nudge(world: WorldMap, pos: Vector2) -> float:
	var c := world.cell_of(pos)
	var f := pos / WorldMap.TILE - Vector2(c)
	if f.y < 0.5 and world.built.has(Vector3i(c.x, c.y, 0)) or f.x < 0.5 and world.built.has(Vector3i(c.x, c.y, 2)):
		return 0.4
	return -0.4 if f.y > 0.5 and world.built.has(Vector3i(c.x, c.y + 1, 0)) or f.x > 0.5 and world.built.has(Vector3i(c.x + 1, c.y, 2)) else 0.0


# ---------------------------------------------------------------- 저장

static func write(world: WorldMap, s: Sector) -> Dictionary:
	var walls: Array = []
	for e: Vector3i in world.built:
		if s.has(Vector2i(e.x, e.y)):
			var b: Dictionary = world.built[e]
			var one: Array = [e.x, e.y, e.z, b["id"], b["hp"], b["plate"]] + ([b["at"].x, b["at"].y, b["t"]] if b.has("at") else [])
			var more := {}
			for k: String in b:
				if not k in ["id", "hp", "plate", "at", "t"]:
					more[k] = b[k]
			if not more.is_empty():
				one.append(more)
			walls.append(one)
	var flat: Array = []
	for c: Vector2i in world.slabs:
		if s.has(c):
			var one: Dictionary = world.slabs[c].duplicate()
			one["x"] = c.x
			one["y"] = c.y
			flat.append(one)
	var snares := Snares.write(world, s)
	var plots := Blueprint.write(world, s)
	var lofts := Loft.write(world, s)
	return {} if walls.is_empty() and flat.is_empty() and snares.is_empty() and plots.is_empty() and lofts.is_empty() else {"walls": walls, "slabs": flat, "snares": snares, "plots": plots, "lofts": lofts}


static func read(d: Dictionary) -> Dictionary:
	var walls := {}
	for a: Array in d.get("walls", []):
		var b := {"id": String(a[3]), "hp": float(a[4]), "plate": float(a[5])}
		if a[-1] is Dictionary:               # 재료처럼 나중에 생긴 것들
			for k: String in a[-1]:
				b[k] = a[-1][k]
		if a.size() > 7:
			b["at"] = Vector2i(int(a[6]), int(a[7]))
			b["t"] = String(a[8])
		walls[Vector3i(int(a[0]), int(a[1]), int(a[2]))] = b
	var flat := {}
	for one: Dictionary in d.get("slabs", []):
		var s := {}
		for k: String in one:
			match k:
				"x", "y": pass
				"stair": s[k] = int(one[k])
				"put":
					s[k] = one[k].duplicate(true)
					s[k]["rot"] = int(s[k]["rot"])
					for item: String in s[k]["items"]:
						s[k]["items"][item] = int(s[k]["items"][item])
				_: s[k] = one[k]
		flat[Vector2i(int(one["x"]), int(one["y"]))] = s
	return {"walls": walls, "slabs": flat, "snares": Snares.read(d.get("snares", [])), "plots": Blueprint.read(d.get("plots", [])), "lofts": Loft.read(d.get("lofts", []))}


## 구역이 올라왔을 때: 지붕 높이를 다시 적고, 막힌 데를 다시 따져요
static func arrive(world: WorldMap, s: Sector, own: Dictionary) -> void:
	world.built.merge(own["walls"], true)
	world.slabs.merge(own["slabs"], true)
	world.snares.merge(own["snares"], true)
	world.plots.merge(own["plots"], true)
	world.lofts.merge(own["lofts"], true)
	world.built_rev += 1
	for c: Vector2i in own["slabs"]:
		if own["slabs"][c].has("roof"):
			s.roof[(c.y & 63) * 64 + (c.x & 63)] = 1
		if own["slabs"][c].has("put"):
			Loft.hold(world, c)


static func settle(world: WorldMap, own: Dictionary) -> void:
	var open := {}
	for e: Vector3i in own["walls"]:
		for c in sides(e):
			var z: int = world._zone_of.get(c, -1)
			if z >= 0 and not world._zones[z].has("own"):
				world._drop_zone(z)
			if z >= 0 and world._zones.has(z) or open.has(c) or not world.walkable(c, 0):
				continue
			world._flood_zone(c, open)


# ---------------------------------------------------------------- 그리기

## 화면마다 한 번 셈해 두는 것 (iso_view.gd가 하나 갖고 있어요)
class Look:
	extends RefCounted
	var v: IsoView
	var rows := {}                # 대각선 → 거기 선 변들
	var high := {}                # 대각선 → 거기 선 위층 벽들 (loft.gd)
	var veil := {}                # 위층 바깥에 선 나를 가려서 비쳐 보이는 위층 방
	var up := {}                  # 위층에 들어와 있어서 위층 지붕을 걷은 칸들
	var under := {}               # 지붕을 걷고 안을 보여 줄 칸들
	var faint := {}               # 나를 가려서 비쳐 보이는 칸들
	var _rev := -1
	var _at := Vector2i(-1, -1)
	var _me := Vector2i(-1, -1)

	func _init(p_view: IsoView) -> void:
		v = p_view

	func update() -> void:
		var w := v.world
		if w.built.is_empty() and w.slabs.is_empty():
			rows.clear()
			under.clear()
			faint.clear()
			high.clear()
			up.clear()
			veil.clear()
			return
		_me = w.cell_of(v.player.position)
		if _rev != w.built_rev:
			rows.clear()
			for e: Vector3i in w.built:
				rows.get_or_add(e.x + e.y, []).append(e)
			for d: int in rows:
				rows[d].sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.x < b.x)
			high.clear()
			for e: Vector3i in w.lofts:
				high.get_or_add(e.x + e.y, []).append(e)
				rows.get_or_add(e.x + e.y, [])
			for d: int in high:
				high[d].sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.x < b.x)
		var at := _me if v.player.level == 0 else Vector2i(-1, -1)
		veil = Loft.hiding(w, _me) if v.player.level == 1 and not Loft.covered(w, _me) and not w.lofts.is_empty() else {}
		up = Loft._house(w, _me, true) if v.player.level == 1 and Loft.covered(w, _me) else {}
		if _rev == w.built_rev and at == _at:
			return
		_rev = w.built_rev
		_at = at
		under = _house(at) if at.x >= 0 else {}
		faint.clear()
		if at.x >= 0 and under.is_empty():
			for j in range(1, 4 if w.lofts.is_empty() else 6):
				for off: Vector2i in [Vector2i(j, j), Vector2i(j, j - 1), Vector2i(j - 1, j)]:
					if w.slabs.get(at + off, {}).has("roof") and not faint.has(at + off):
						faint.merge(_house(at + off))

	## 이어진 내 집의 칸들 (마루나 지붕이 있는 칸)
	func _house(at: Vector2i) -> Dictionary:
		var w := v.world
		if not w.slabs.has(at):
			return {}
		var out := {at: true}
		var queue: Array[Vector2i] = [at]
		while not queue.is_empty() and out.size() < 400:
			var c: Vector2i = queue.pop_back()
			for dir in WorldMap.DIRS:
				if w.slabs.has(c + dir) and not out.has(c + dir):
					out[c + dir] = true
					queue.append(c + dir)
		return out

	## 대각선 d에 선 벽들
	func draw_row(d: int) -> void:
		if not rows.has(d) or v.world.floors.now > 0:
			return
		for e: Vector3i in rows[d]:
			var c := Vector2i(e.x, e.y)
			var at := v._iso_t(c.x + 0.5, c.y + 0.5)
			if at.x < v._view.position.x - 80.0 or at.x > v._view.end.x + 80.0 or at.y < v._view.position.y - 60.0 or at.y > v._view.end.y + 100.0:
				continue
			var a := c + WorldMap.DIRS[e.z]
			var b: Dictionary = v.world.built[e]
			var tall := not under.has(a)
			if tall and v.player.level == 0:
				for j in 3:                    # 바로 뒤에 내가 서 있으면 낮게 잘라요
					if _me == a - Vector2i(j, j) or j > 0 and (_me == a - Vector2i(j - 1, j) or _me == a - Vector2i(j, j - 1)):
						tall = false
			var from := v._m.cols.size()
			var first := v._m.pts.size()
			Carpentry.draw_piece(v, e, b, tall, under.has(c) or v.world.slabs.has(c) and not v.world.slabs.has(a))
			if v.tremor.live.has(e):
				v.tremor.sway(v._m, first, at.y, v.tremor.at(e))
			if not v._see_all() and not v.sight.cell_seen(c) and not v.sight.cell_seen(a) and not v._floodlit(c):
				v._dim_from(from, 1.0 - 0.7 * v._dusk())
		if not high.is_empty():
			Loft.draw_row(v, self, d)


static func _p(v: IsoView, e: Vector3i, u: float, w: float) -> Vector2:
	return v._iso_t(e.x + u, e.y + w) if e.z == 0 else v._iso_t(e.x + w, e.y + u)


static func _bar(v: IsoView, e: Vector3i, u0: float, u1: float, w0: float, w1: float, z0: float, z1: float, col: Color) -> void:
	if e.z == 0:
		v._slab(e.x + u0, e.y + w0, e.x + u1, e.y + w1, z0, z1, col)
	else:
		v._slab(e.x + w0, e.y + u0, e.x + w1, e.y + u1, z0, z1, col)


## 벽 한 토막. inside = 앞면이 집 안쪽이에요 (기둥이 보여요). alpha < 1이면 지을 자리를 보여 주는 그림
static func draw_piece(v: IsoView, e: Vector3i, b: Dictionary, tall: bool, inside: bool, alpha := 1.0, ghost := Color.WHITE) -> void:
	var kind: Dictionary = PIECES[b["id"]]
	var m := v._m
	var dim := 0.0 if e.z == 0 else 0.24
	var mat := mat_of(b)
	var base: Color = MATS[mat]["col"]
	var pre := "own_" if mat == "wood" else "own_%s_" % mat
	var hurt := clampf(1.0 - float(b["hp"]) / max_hp(b), 0.0, 1.0)
	var tint := Color(ghost.darkened(dim + floorf(hurt * 3.0) * 0.07), alpha)
	var wood := Color(base.lerp(ghost, 0.4 if alpha < 1.0 else 0.0).darkened(dim), alpha)
	var foot := _p(v, e, 0.0 if e.z == 0 else 1.0, THICK)
	var slope := 0.5 if e.z == 0 else -0.5
	var salt := Region._hash(e.x * 3 + 1, e.y * 5 + e.z)
	var plated: bool = b["plate"] > 0.0
	if not Art.ready() or not Art.has(pre + "wall_0"):
		_bar(v, e, 0.0, 1.0, -THICK, THICK, 0.0, (30.0 if kind.has("low") else HIGH) if tall else STUB, wood)
		return
	var shut: bool = not b.get("open", false) and (not b.has("at") or v.world.tile_at(b["at"]) != "o")
	if kind.has("low"):
		if not kind.has("leaf"):
			_bar(v, e, -0.05, 0.05, -0.05, 0.05, 0.0, 34.0, wood)
			m.face(Art.at("own_rail_%d" % (salt & 1)), foot, slope, 0.0, 0.0, tint)
			_draw_top(m, b, foot, slope, 28.0, tint)
			return
		_bar(v, e, 0.0, 0.12, -0.06, 0.06, 0.0, 37.0, wood)
		_bar(v, e, 0.88, 1.0, -0.06, 0.06, 0.0, 37.0, wood)
		if shut:
			m.face(Art.at("own_gate"), foot, slope, 5.5, 1.0, tint)
		else:
			_bar(v, e, 0.13, 0.19, 0.0, 0.72, 4.0, 31.0, wood)
		if shut:
			_draw_top(m, b, foot, slope, 28.0, tint)
		return
	if b["id"] == "draw":
		Moat.draw_gate(v, e, b, alpha)
		return
	if kind.has("mid"):
		_draw_yard(v, e, b, tall, inside, alpha, tint, wood, foot, slope, salt, shut)
		return
	if b["id"] == "shutter":
		Moat.draw_shutter(v, e, b, foot, slope, tall, alpha, dim)
		return
	var up := Vector2(0, -(HIGH if tall else STUB))
	if not tall:
		if b["id"] == "door":
			_bar(v, e, 0.0, 0.17, -THICK, THICK, 0.0, STUB, wood)
			if shut:
				_bar(v, e, 0.17, 0.83, -0.03, 0.03, 0.0, STUB - 4.0, Color("8e9298") if plated or b.has("at") and Doors.leaf(v.world, b["at"]) != "" else wood.darkened(0.15))
			elif not b.has("at") or Doors.leaf(v.world, b["at"]) != "slide":
				_bar(v, e, 0.17, 0.23, 0.0, 0.62, 0.0, STUB + 14.0, wood.darkened(0.1))
			_bar(v, e, 0.83, 1.0, -THICK, THICK, 0.0, STUB, wood)
		else:
			_bar(v, e, 0.0, 1.0, -THICK, THICK, 0.0, STUB, wood)
			if plated:
				_bar(v, e, 0.04, 0.96, THICK, THICK + 0.02, 0.0, STUB - 1.0, Color("9298a0"))
		return
	var skin: Array = Decor.skin(v.world, Vector2i(e.x, e.y)) if inside and alpha >= 1.0 else []
	if b["id"] == "door":
		var art := Art.at(pre + "studs_0" if inside else pre + "wall_%d" % (salt & 3))
		if not skin.is_empty():
			art = skin
		m.face(art, foot, slope, 0.0, 0.0, tint, 0.0, 0.17)
		m.face(art, foot, slope, 32.0 * 0.83, 0.0, tint, 0.83, 1.0)
		if not shut:                       # 열린 문 너머는 어두워요
			var far := foot + Vector2(32.0 * 0.83, 32.0 * 0.83 * slope)
			var near := foot + Vector2(32.0 * 0.17, 32.0 * 0.17 * slope)
			m.poly(PackedVector2Array([near + Vector2(0, -62), far + Vector2(0, -62), far, near]), Color(0.05, 0.045, 0.04, 0.35 * alpha))
		var lintel := Art.at(pre + "wall_%d" % (salt & 3)) if skin.is_empty() else skin
		_top_strip(m, lintel, foot, slope, 10.0, tint)
		var own: Dictionary = Doors.of(v.world, b["at"]) if b.has("at") else {}
		var new: Array = Doors.art(v.world, b["at"]) if not own.is_empty() else []
		var slides: bool = own.get("leaf", "") == "slide"
		var turn: float = v.tremor.turn(b["at"]) if slides and b.has("at") else -1.0
		if shut or turn >= 0.0:
			if new.is_empty():
				m.face(Art.at("own_leaf"), foot, slope, 5.5, 0.0, tint)
			else:
				Doors.panel(m, new, foot, slope, 5.5, Vector2(21, 62), 0.0, maxf(0.0, turn), slides, tint)
			if plated:
				m.face(Art.at("own_leafplate"), foot, slope, 5.5, 0.0, tint)
		elif slides:
			Doors.panel(m, new, foot, slope, 5.5, Vector2(21, 62), 0.0, 1.0, true, tint)
		elif not new.is_empty():
			_bar(v, e, 0.17, 0.23, 0.0, 0.62, 0.0, 61.0, Color(Color("767d84").darkened(dim), alpha))
		else:
			_bar(v, e, 0.17, 0.22, 0.0, 0.62, 0.0, 61.0, Color(WOOD.darkened(dim + 0.08), alpha))
		if not own.is_empty():
			Doors.extras(m, own, foot, slope, 5.5, Vector2(21, 62), 0.0, shut, tint)
	else:
		var name := pre + ("window_%d" % (salt & 1) if b["id"] == "window" else ("studs_%d" % (salt & 1) if inside else "wall_%d" % (salt & 3)))
		if b["id"] == "window" and not inside:
			var a := foot + Vector2(8.0, 8.0 * slope)
			var drawn: bool = not v.world.decor.is_empty() and Decor.of(v.world, Vector2i(e.x, e.y) + WorldMap.DIRS[e.z]).get("h%d" % (e.z + 1), "") == "curtain"
			m.poly(PackedVector2Array([a + Vector2(0, -55), a + Vector2(16, 16 * slope - 55), a + Vector2(16, 16 * slope - 31), a + Vector2(0, -31)]), Color(Color("8a5a4c").darkened(0.25 + dim), alpha) if drawn else Color(0.05, 0.045, 0.04, 0.45 * alpha))
		m.face(Art.at(name), foot, slope, 0.0, 0.0, tint)
		if not skin.is_empty():
			if b["id"] == "window":            # 창틀은 두고 둘레만
				m.face(skin, foot, slope, 0.0, 0.0, tint, 0.0, 0.1)
				m.face(skin, foot, slope, 32.0 * 0.9, 0.0, tint, 0.9, 1.0)
				m.face(skin, foot, slope, 0.0, 0.0, tint, 0.0, 1.0, 25.5)
				_top_strip(m, skin, foot, slope, 12.0, tint)
			else:
				m.face(skin, foot, slope, 0.0, 0.0, tint)
		if plated and skin.is_empty():
			if b["id"] == "window":        # 창은 남기고 아래만 덮어요
				m.face(Art.at("own_plate_%d" % (salt & 1)), foot, slope, 0.0, 0.0, tint, 0.0, 1.0, 30.0)
			else:
				m.face(Art.at("own_plate_%d" % (salt & 1)), foot, slope, 0.0, 0.0, tint)
	if inside and alpha >= 1.0 and not v.world.decor.is_empty():
		Decor.draw_hung(v, Vector2i(e.x, e.y), e.z, foot, slope, tint)
	if hurt > 0.34:                        # 갈라진 자리
		for i in 2 + int(hurt * 4.0):
			var u := float((salt >> i * 3) & 7) / 8.0 * 26.0 + 3.0
			var z := 10.0 + float((salt >> i * 2) & 15) * 3.6
			var a := foot + Vector2(u, u * slope - z)
			m.line(a, a + Vector2(5.0, 5.0 * slope + (3.0 if i % 2 else -4.0)), Color(0.12, 0.09, 0.07, 0.8 * alpha), 1.2)
	var q0 := _p(v, e, 1.0, -THICK)
	var q1 := _p(v, e, 1.0, THICK)
	m.poly(PackedVector2Array([q1 + up, q0 + up, q0, q1]), Color(wood.darkened(0.3 if e.z == 0 else 0.1), alpha))
	m.poly(PackedVector2Array([_p(v, e, -THICK, -THICK) + up, _p(v, e, 1.0 + THICK, -THICK) + up, _p(v, e, 1.0 + THICK, THICK) + up, _p(v, e, -THICK, THICK) + up]), Color(base.lightened(0.12), alpha))


## 담 위의 철조망이나 유리 조각
static func _draw_top(m: IsoView.Mesh2, b: Dictionary, foot: Vector2, slope: float, z: float, tint: Color) -> void:
	if b.has("top"):
		var worn: float = 0.6 + 0.4 * b["topp"] / TOPS[b["top"]]["hp"]
		m.face(Art.at("own_coil" if b["top"] == "wire" else "own_shards"), foot, slope, 0.0, z, Color(tint, tint.a * worn))


static func _draw_yard(v: IsoView, e: Vector3i, b: Dictionary, tall: bool, _inside: bool, alpha: float, tint: Color, wood: Color, foot: Vector2, slope: float, salt: int, shut: bool) -> void:
	var m := v._m
	var id: String = b["id"]
	var mat := mat_of(b)
	var iron := Color(Color("8d9498").darkened(0.0 if e.z == 0 else 0.24), alpha)
	if not Art.has("own_mesh"):
		_bar(v, e, 0.0, 1.0, -THICK, THICK, 0.0, MID if tall else STUB, wood)
		return
	if id == "mesh":
		_bar(v, e, -0.035, 0.035, -0.035, 0.035, 0.0, MID + 2.0, iron)
		m.face(Art.at("own_mesh"), foot, slope, 0.0, 0.0, tint)
		_draw_top(m, b, foot, slope, MID - 2.0, tint)
		return
	if id == "ygate":
		_bar(v, e, 0.0, 0.13, -0.08, 0.08, 0.0, MID + 5.0 if tall else STUB, wood)
		if shut:
			if tall:
				m.face(Art.at("own_ygate"), foot, slope, 5.5, 1.0, tint)
			else:
				_bar(v, e, 0.13, 0.87, -0.03, 0.03, 0.0, STUB - 3.0, wood.darkened(0.12))
		else:
			_bar(v, e, 0.13, 0.19, 0.0, 0.72, 2.0, 46.0 if tall else STUB, wood.darkened(0.1))
		_bar(v, e, 0.87, 1.0, -0.08, 0.08, 0.0, MID + 5.0 if tall else STUB, wood)
		if tall and shut:
			_draw_top(m, b, foot, slope, MID - 3.0, tint)
		return
	if not tall:
		_bar(v, e, 0.0, 1.0, -THICK, THICK, 0.0, STUB, wood)
		return
	m.face(Art.at("own_yard_%d" % (salt & 1) if mat == "wood" else "own_%s_yard_%d" % [mat, salt & 1]), foot, slope, 0.0, 0.0, tint)
	if mat in ["brick", "con"]:
		var up := Vector2(0, -MID)
		var cap := Color(Color("b6b0a4") if mat == "brick" else Color("b0b1ac"), alpha)
		m.poly(PackedVector2Array([_p(v, e, 1.0, THICK) + up, _p(v, e, 1.0, -THICK) + up, _p(v, e, 1.0, -THICK), _p(v, e, 1.0, THICK)]), Color(wood.darkened(0.3 if e.z == 0 else 0.1), alpha))
		m.poly(PackedVector2Array([_p(v, e, -THICK, -THICK) + up, _p(v, e, 1.0 + THICK, -THICK) + up, _p(v, e, 1.0 + THICK, THICK) + up, _p(v, e, -THICK, THICK) + up]), cap)
	_draw_top(m, b, foot, slope, MID - 1.0, tint)


## 그림의 위쪽 tall만큼만 (문 위의 벽)
static func _top_strip(m: IsoView.Mesh2, e: Array, foot: Vector2, slope: float, tall: float, col: Color) -> void:
	var a := foot - Vector2(0, HIGH - tall)
	var b := a + Vector2(32.0, 32.0 * slope)
	var up := Vector2(0, tall)
	m.quad(e, PackedVector2Array([a - up, b - up, b, a]), PackedVector2Array([Vector2(0, 0), Vector2(32, 0), Vector2(32, tall), Vector2(0, tall)]), col)


## 마루 한 칸 (땅과 같이 그려요)
static func draw_floor(v: IsoView, x: int, y: int, pts: PackedVector2Array) -> void:
	var tint := Color("d8d0c4") if v.world.slabs.get(Vector2i(x, y), {}).has("roof") else Color.WHITE
	var mat := laid(v.world, Vector2i(x, y), "floor")
	var redo: Dictionary = Decor.of(v.world, Vector2i(x, y)) if not v.world.decor.is_empty() else {}
	if redo.has("floor") and Art.ready():
		var f: Dictionary = Decor.FLOORS[redo["floor"]]
		v._m.tiled(Art.at(f["art"]), pts, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), Color(String(f["tint"])) * tint)
		if redo.has("rug"):
			Decor.draw_rug(v, Vector2i(x, y))
		return
	var name := ("own_floor_%d" if mat in ["", "wood", "log"] else "own_%s_floor_%%d" % mat) % (Region._hash(x, y) % 3)
	if Art.ready() and Art.has(name):
		_lay_art(v._m, name, pts, tint)
		if redo.has("rug"):
			Decor.draw_rug(v, Vector2i(x, y))
	else:
		v._m.poly(pts, MATS.get(mat, MATS["wood"])["col"] * tint)


## 잔교의 앞면과 말뚝. 물 칸(x, y)을 그린 다음에, 그 북쪽과 서쪽 칸의 잔교가 드리우는 만큼
static func pier_side(v: IsoView, x: int, y: int) -> void:
	for k in 2:
		var c := Vector2i(x, y - 1) if k == 0 else Vector2i(x - 1, y)
		if not v.world.slabs.get(c, {}).has("pier"):
			continue
		var a := v._iso_t(x, y) if k == 0 else v._iso_t(x, y + 1)
		var b := v._iso_t(x + 1, y) if k == 0 else v._iso_t(x, y)
		var dim := 0.18 if k == 0 else 0.36
		v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 13), a + Vector2(0, 13)]), Color(0.02, 0.05, 0.07, 0.55))
		for t: float in [0.12, 0.88]:
			var q := a.lerp(b, t)
			v._m.line(q, q + Vector2(0, 12), WOOD.darkened(0.42 + dim * 0.5), 4.0)
			v._m.line(q + Vector2(-1, 0), q + Vector2(-1, 11), WOOD.darkened(0.2 + dim * 0.5), 1.2)
		v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 4), a + Vector2(0, 4)]), WOOD.darkened(dim))


static func _lay_art(m: IsoView.Mesh2, name: String, pts: PackedVector2Array, tint: Color) -> void:
	m.quad(Art.at(name), pts, PackedVector2Array([Vector2(0.3, 0.3), Vector2(47.7, 0.3), Vector2(47.7, 47.7), Vector2(0.3, 47.7)]), tint)


## 지붕과 계단, 망루: 칸을 그릴 차례에 불려요
static func draw_cell(v: IsoView, look: Look, cell: Vector2i) -> void:
	var s: Dictionary = v.world.slabs.get(cell, {})
	var from := v._m.cols.size()
	if v.world.facilities.get(cell, {}).get("type", "") == "M":
		var rot: int = v.world.facilities[cell]["rot"]
		v._prop_art("o_tower%d/0" % rot, v._iso_t(cell.x + 0.5, cell.y + 0.5))
		if not (v.player.level == 1 and v.world.cell_of(v.player.position) == cell):
			v._prop_art("o_towerrail%d/0" % rot, v._iso_t(cell.x + 0.5, cell.y + 0.5))
	if s.has("stair"):
		v._prop_art("o_stair/%d" % [0, 2, 3, 1][int(s["stair"])], v._iso_t(cell.x + 0.5, cell.y + 0.5))
	var lit := v._see_all() or v._floodlit(cell)
	var seen := lit or v.sight.cell_seen(cell)
	if not seen:
		v._dim_from(from, 1.0 - 0.7 * v._dusk())
	from = v._m.cols.size()
	if s.has("roof") and not look.under.has(cell):
		var alpha := 0.35 if look.faint.has(cell) else 1.0
		var up := Vector2(0, -HIGH)
		var x := cell.x
		var y := cell.y
		var pts := PackedVector2Array([v._iso_t(x, y) + up, v._iso_t(x + 1, y) + up, v._iso_t(x + 1, y + 1) + up, v._iso_t(x, y + 1) + up])
		var tint := Color(Color.WHITE.lerp(Color("eef3f8"), v.world.drift * 0.8), alpha)
		var mat := laid(v.world, cell, "roof")
		var lip := Color((MATS[mat]["col"] as Color).darkened(0.3), alpha)
		var slate := ("own_roof_%d" if mat == "wood" else "own_%s_roof_%%d" % mat) % (Region._hash(x, y) % 3)
		if s.has("stair"):
			# 계단이 올라오는 구멍
			v._m.poly(pts, Color(0.06, 0.05, 0.045, 0.55 * alpha))
			for i in 4:
				v._m.line(pts[i], pts[(i + 1) % 4], Color(WOOD.darkened(0.15), alpha), 3.0)
			v._prop_art("o_stair/%d" % [0, 2, 3, 1][int(s["stair"])], v._iso_t(x + 0.5, y + 0.5), Color(1, 1, 1, alpha))
		elif Art.ready() and Art.has(slate):
			var worn: float = s.get("worn", 0.0)
			if s.has("roof2"):              # 위층의 마루
				slate = "own_floor_%d" % (Region._hash(x, y) % 3)
			_lay_art(v._m, slate, pts, tint.darkened(0.3 * worn))
			if worn > Upkeep.LEAK:         # 들뜬 널과 뚫린 자리
				var h := Region._hash(x * 3, y * 7)
				for i in 2 + int(worn * 3.0):
					var q := pts[0].lerp(pts[1], ((h >> i * 3 & 7) + 0.5) / 8.0).lerp(pts[3].lerp(pts[2], ((h >> i * 3 & 7) + 0.5) / 8.0), ((h >> i * 2 + 5 & 7) + 0.5) / 8.0)
					v._m.poly(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(1, -2.6), q + Vector2(5, 0.6), q + Vector2(-1, 2.8)]), Color(0.09, 0.07, 0.05, 0.75 * alpha))
					v._m.line(q + Vector2(-5, 0), q + Vector2(2, -4.5), Color(lip.lightened(0.18), alpha), 1.6)
			if v.world.drift > 0.1 and not s.has("roof2"):
				v._m.poly(pts, Color(0.93, 0.96, 1.0, minf(0.85, v.world.drift) * alpha))
		else:
			v._m.poly(pts, lip.lightened(0.2))
		if Fixture.at(v.world, cell).get("kind", "") == "hearth":
			Plumbing.chimney(v, cell, HIGH, alpha)
		if not v.world.slabs.get(cell + Vector2i.DOWN, {}).has("roof"):      # 처마
			v._m.poly(PackedVector2Array([pts[3], pts[2], pts[2] + Vector2(0, 5), pts[3] + Vector2(0, 5)]), lip)
		if not v.world.slabs.get(cell + Vector2i.RIGHT, {}).has("roof"):
			v._m.poly(PackedVector2Array([pts[2], pts[1], pts[1] + Vector2(0, 5), pts[2] + Vector2(0, 5)]), Color(lip.darkened(0.25), alpha))
	if (s.has("roof2") or s.has("put")) and not look.under.has(cell):
		Loft.draw_cell(v, look, cell, s)
	# 창으로 들여다보이는 칸이라고 그 위의 지붕까지 환하지는 않아요. 지붕에 올라가 있을 때만 보이는 만큼 밝아요
	if not lit and not (seen and v.player.level == 1 and not s.has("roof2")):
		v._dim_from(from, 1.0 - 0.7 * v._dusk())


## 망루에 선 사람 앞의 난간
static func draw_rail(v: IsoView) -> void:
	var cell := v.world.cell_of(v.player.position)
	if v.player.level == 1 and v.world.facilities.get(cell, {}).get("type", "") == "M":
		v._prop_art("o_towerrail%d/0" % int(v.world.facilities[cell]["rot"]), v._iso_t(cell.x + 0.5, cell.y + 0.5))


## 지을 자리를 비쳐 보여 줘요. 그렸으면 true
static func draw_ghost(v: IsoView, item: Dictionary) -> bool:
	var id: String = item["id"]
	if Blueprint.draw_ghost(v, item) or Loft.draw_ghost(v, item):
		return true
	if not id.begins_with("c:") and id != "M" or v.player.level > 0:
		return false
	var m := cut(id)[1]
	id = cut(id)[0]
	var p := v.player
	var here := v.world.cell_of(p.position)
	var e := key(here, p.facing)
	var front := here + p.facing
	var had: bool = v.world.built.has(e) and (id == "plate" or TOPS.has(id) and no_top(v.world, e, id) == "" or PIECES.has(id)) or v.world.slabs.get(front, {}).has(id)
	var ok: bool = Masonry.can(p, item["cost"]) and (had or id != "plate" and not TOPS.has(id) and (Moat.why_not(p, id) if id in ["moat", "bridge"] else why_not(p, id)) == "")
	var col := Color(1.0, 0.75, 0.3) if had else (Color("dff2df") if ok else Color(1.0, 0.45, 0.4))
	if PIECES.has(id) and not had:
		draw_piece(v, e, {"id": id, "hp": PIECES[id]["hp"] * MATS[m]["hp"], "plate": 0.0, "m": m}, true, false, 0.45, col)
		return true
	var up := Vector2(0, -HIGH if id == "roof" else 0.0)
	var pts := PackedVector2Array([v._iso_t(front.x, front.y) + up, v._iso_t(front.x + 1, front.y) + up, v._iso_t(front.x + 1, front.y + 1) + up, v._iso_t(front.x, front.y + 1) + up])
	if id == "plate" or PIECES.has(id) or TOPS.has(id):
		var a := _p(v, e, 0.0, 0.0)
		var b := _p(v, e, 1.0, 0.0)
		var kind: Dictionary = PIECES[v.world.built[e]["id"]] if v.world.built.has(e) else {}
		var z := HIGH if kind.is_empty() or not (kind.has("low") or kind.has("mid")) else (MID if kind.has("mid") else 32.0)
		pts = PackedVector2Array([a - Vector2(0, z), b - Vector2(0, z), b, a])
	elif id == "stair" and ok and not had:
		v._prop_art("o_stair/%d" % [0, 2, 3, 1][WorldMap.DIRS.find(p.facing)], v._iso_t(front.x + 0.5, front.y + 0.5), Color(col, 0.5))
	v._m.poly(pts, Color(col, 0.16))
	for i in 4:
		v._m.line(pts[i], pts[(i + 1) % 4], Color(col, 0.6), 2.0)
	return true
