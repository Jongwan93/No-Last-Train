class_name Wares
extends RefCounted
## 같은 가구도 놓인 곳마다 다르게, 같은 업종도 건물마다 다른 색으로.
## 그림은 tools/art/goods_props.gd가 굽고 goods.py가 own.png에 모아요. 이름은 "f_sofa_2/0"처럼 가구, 모습, 방향이고 모습 0은 원래 그림이에요

## 가구 → 다른 모습이 몇 가지인지 (원래 그림은 빼고)
const COUNT := {
	"gondola": 8, "opencase": 5, "cooler": 4, "shelf": 6, "rack": 7, "crates": 7, "pallet": 3, "bookshelf": 4, "clothesrack": 3, "sofa": 5, "loungesofa": 3, "vipsofa": 2, "bed": 5,
	"wardrobe": 4, "counter": 4, "desk": 3, "table": 3, "dinetable": 3, "tv": 2, "register": 3, "reception": 2, "coffeebar": 2, "schooldesk": 1, "bench": 2, "fridge": 4, "stove": 2, "cabinet": 3, "locker": 4,
	"drinkmachine": 3, "mannequin": 4, "curtainbed": 2, "cafetable": 2, "plant": 4,
}
## 한 방 안에서는 같은 모습으로 맞추는 것들. 나머지는 칸마다 달라요
const MATCH: Array[String] = ["sofa", "loungesofa", "vipsofa", "wardrobe", "counter", "desk", "table", "dinetable", "tv", "register", "reception", "coffeebar", "schooldesk", "bench", "fridge", "stove", "cabinet", "locker", "curtainbed", "cafetable"]
## 비어 버린 모습. 다 뒤진 것과, 누가 먼저 털어 간 것
const BARE := {"gondola": 6, "opencase": 5, "cooler": 4, "shelf": 6, "rack": 6}
## 곳마다 어울리는 물건 차례. "" = 아무 데나
const POOL := {
	"gondola": {"": [1, 2, 4, 3, 5, 8, 0], "drugstore": [7, 5, 7, 4], "hospital": [7, 5], "clinic": [7, 5], "convenience": [1, 8, 3, 2, 4, 5], "grocer": [2, 4, 3, 1, 5]},
	"opencase": {"": [1, 3, 4, 0], "grocer": [2, 3, 2, 4, 1], "convenience": [1, 3, 4, 0, 1]},
	"cooler": {"": [1, 3, 2, 0], "bar": [2], "hostess": [2], "karaoke": [2, 1]},
	"shelf": {"": [1, 2, 3, 5, 0], "house": [4], "lodge": [4], "apt_korea": [4], "apt_cement": [4], "grocer": [1, 2, 5]},
	"rack": {"": [1, 2, 4, 5, 3, 7, 0], "grocer": [5, 1, 4, 2], "convenience": [1, 5, 4], "garage": [7, 3, 2, 1], "factory": [3, 2, 7, 0, 1], "carworks": [7, 3, 2], "house": [3, 2, 4], "drugstore": [4, 2, 1]},
	"crates": {"": [1, 6, 2, 5, 4, 7, 0], "grocer": [2, 1, 4, 6], "restaurant": [2, 4, 1], "chinese": [2, 4, 1], "bbq": [4, 2], "bar": [4, 6], "garage": [3, 1, 5], "factory": [3, 6, 7, 1], "carworks": [3, 7], "warehouse": [1, 6, 7, 3, 2, 0], "house": [1, 7, 5]},
	"bookshelf": {"": [1, 0, 3, 4, 2], "bookstore": [0, 4, 0, 1]},
}

## 생김새(Interiors.LOOKS) → 다른 배색들. 적은 것만 바뀌어요. wash = 벽 그림에 덧입히는 색, wall "@이름" = 벽지 (decor.gd)
## 첫 번째 {}는 원래 모습이에요. 건물마다 하나씩, 살림집은 방마다 하나씩 골라요
const COATS := {
	"sleep": [{}, {"floor": "floor_wood", "tint": "c89a68", "paint": "b8ccd8", "cap": "4a6070"}, {"tint": "8a9ab0", "paint": "e2e6ea", "cap": "5a6674"}, {"floor": "floor_wood", "tint": "a87848", "paint": "c4d0b4", "cap": "5c6a4c"}, {"floor": "floor_wood", "tint": "d8b48a", "wall": "@flower", "paint": "e8d8d0", "cap": "8a6a5c"},
		{"tint": "c8a0a0", "paint": "f0d4d0", "cap": "8a5c5c"}, {"floor": "floor_wood", "tint": "7a5638", "paint": "7c8ea0", "cap": "34404c"}, {"tint": "d8d0c0", "wall": "@stripe", "paint": "d4dce0", "cap": "64707a"}, {"tint": "a4a88e", "paint": "e8dcb4", "cap": "7a6c44"}, {"tint": "a898b8", "paint": "d8cce0", "cap": "665878"}],
	"den": [{}, {"tint": "8a5a38", "paint": "dcc896", "cap": "5e4a2a"}, {"floor": "floor_tile", "tint": "e4ded2", "paint": "f0ece4", "cap": "8a8478"}, {"tint": "d8b890", "paint": "acc4bc", "cap": "46605a"}, {"tint": "6a4a34", "wall": "@panel", "paint": "a8845c", "cap": "4a3422"},
		{"floor": "floor_carpet", "tint": "a8a49a", "paint": "ccd2d8", "cap": "565e68"}, {"tint": "c08a58", "paint": "e0b090", "cap": "7a4a34"}, {"tint": "a87850", "wall": "@leaf", "paint": "c8d4b8", "cap": "55643f"}, {"floor": "floor_gloss", "tint": "dcd4c8", "paint": "b4bcc4", "cap": "3c444c"}],
	"homekit": [{}, {"floor": "floor_checker", "tint": "ffffff", "paint": "cfe4da", "cap": "4a7062"}, {"floor": "floor_small", "tint": "e8c8a0", "wall": "kitchen", "paint": "eef0ec", "cap": "7a6a50"}, {"tint": "c89878", "paint": "f2e0ac", "cap": "8a6c34"}, {"floor": "floor_small", "tint": "a8c4cc", "paint": "f2f4f2", "cap": "5a7078"}, {"tint": "84888e", "paint": "d8dad8", "cap": "3a3e42"},
		{"floor": "floor_checker", "tint": "d88a74", "paint": "f4ecd8", "cap": "7a3a2c"}, {"floor": "floor_wood", "tint": "c49a6a", "paint": "a8c0cc", "cap": "3e5664"}],
	"bath": [{}, {"tint": "f0f0ec", "wall": "tiles", "paint": "e8ece8", "cap": "7a8486"}, {"floor": "floor_tile", "tint": "5c646c", "wall": "tiles", "paint": "dfe4e4", "cap": "2e3438"}, {"tint": "ecc4bc", "wall": "tiles", "wash": "fcdcd4", "paint": "f0d0c8", "cap": "9a6258"}, {"tint": "b4d8bc", "wall": "tiles", "wash": "cfeed8", "paint": "c8e4d0", "cap": "4a7a5a"},
		{"tint": "dcc49c", "wall": "tiles", "wash": "f4e0bc", "paint": "ecd8b4", "cap": "806438"}, {"floor": "floor_checker", "tint": "ffffff", "wall": "tiles", "paint": "eceeec", "cap": "303438"}],
	"shop": [{}, {"floor": "floor_wood", "tint": "c89a68", "wash": "c8dcec", "paint": "c0d4e2", "cap": "345670"}, {"floor": "floor_vinyl", "tint": "d8dcd4", "wash": "d0e8d0", "paint": "c8dec8", "cap": "2f6e42"}, {"floor": "floor_bare", "tint": "c8c4bc", "wall": "cafe", "paint": "b8866a", "cap": "3a2c24"}, {"floor": "floor_small", "tint": "c8ccd0", "wash": "fcd8ac", "paint": "f0cc9c", "cap": "a8602c"},
		{"floor": "floor_wood", "tint": "7a5438", "wall": "office", "paint": "cfd4d8", "cap": "2c3036"}, {"floor": "floor_marble", "tint": "f4f0ee", "wash": "f4c8cc", "paint": "ecc0c4", "cap": "8a3a4a"}, {"floor": "floor_checker", "tint": "d8d8d8", "wash": "f4eed4", "paint": "ece4c8", "cap": "8a7424"}],
	"conv": [{}, {"floor": "floor_tile", "tint": "e4ece8", "wall": "shop", "wash": "e4f6ec", "paint": "dceee4", "cap": "1f7a4a", "trim": "3ac07a"}, {"floor": "floor_vinyl", "tint": "e8ecf0", "wall": "office", "paint": "dce4f0", "cap": "2454a0", "trim": "3a8af0"}, {"floor": "floor_small", "tint": "ece4d8", "wall": "shop", "wash": "fff0d8", "paint": "f4e4c8", "cap": "c8582a", "trim": "ff9a3a"}],
	"market": [{}, {"floor": "floor_bare", "tint": "d0ccc4", "wall": "shop", "wash": "d4e6c4", "paint": "ccdcbc", "cap": "3c6a34"}, {"floor": "floor_vinyl", "tint": "dcdcd8", "wall": "shop", "paint": "ece6da", "cap": "b83430", "trim": "e85a4a"}, {"floor": "floor_tile", "tint": "c8d0d8", "wall": "office", "paint": "d0dae2", "cap": "2a5a9a"}, {"floor": "floor_checker", "tint": "e4dcc8", "wall": "eat", "paint": "e4cfa4", "cap": "6a4420"}],
	"store": [{}, {"tint": "98a2aa", "wall": "office", "paint": "b4c0c8", "cap": "3a464e"}, {"tint": "c4b498", "wall": "shop", "wash": "dccca8", "paint": "ccbc98", "cap": "665838"}, {"tint": "a89088", "wall": "cafe", "paint": "9a6a54", "cap": "3e2a22"}, {"floor": "floor_vinyl", "tint": "b4bcb8", "wall": "kitchen", "paint": "ccd4d0", "cap": "4c5a56"}, {"floor": "floor_wood", "tint": "9a7a58", "wall": "@panel", "paint": "a08460", "cap": "44321f"}, {"tint": "8c9a88", "wash": "c4dcb8", "paint": "98a88c", "cap": "3c4a36"}],
	"office": [{}, {"tint": "54688c", "wall": "shop", "paint": "ece6da", "cap": "2e3c54"}, {"tint": "7c8e7a", "wash": "dcf0d8", "paint": "c8d8c4", "cap": "44583f"}, {"floor": "floor_vinyl", "tint": "dcdad4", "wall": "", "paint": "f0e8d8", "cap": "7c7058"}, {"floor": "floor_wood", "tint": "b89070", "wall": "lobby", "paint": "d6cfc2", "cap": "4c4034"}, {"tint": "a87a5a", "wash": "ffe4cc", "paint": "e8ccb4", "cap": "6e4a34"}, {"tint": "64666c", "wall": "", "paint": "a8b0ba", "cap": "24282e"}],
	"lobby": [{}, {"tint": "ffffff", "wall": "dept", "paint": "ece6dc", "cap": "6e6656"}, {"floor": "floor_tile", "tint": "b8a48c", "wall": "cafe", "paint": "b08064", "cap": "3a2a20"}, {"floor": "floor_gloss", "tint": "d0d4d8", "wall": "office", "paint": "ccd4da", "cap": "3a444c"}, {"floor": "floor_marble", "tint": "c8d4cc", "wall": "shop", "wash": "cfe0d4", "paint": "c4d6ca", "cap": "3c5a4a"}],
	"eat": [{}, {"floor": "floor_checker", "tint": "e8e4dc", "wall": "shop", "wash": "c0e0d4", "paint": "b4d4c8", "cap": "2f6a5a"}, {"floor": "floor_wood", "tint": "b07a4c", "wall": "cafe", "paint": "a87054", "cap": "3c261a"}, {"floor": "floor_tile", "tint": "c8b8a0", "wall": "pub", "paint": "5e3c28", "cap": "22140c", "glow": ["ffc070"]}, {"tint": "c8705a", "wall": "shop", "wash": "ffdcb8", "paint": "f4cca4", "cap": "8a2f20"}, {"floor": "floor_wood", "tint": "d8b48a", "wall": "kitchen", "wash": "cfe6e8", "paint": "c4dcde", "cap": "3a6670"}, {"floor": "floor_bare", "tint": "a8a49c", "wall": "store", "paint": "9a9890", "cap": "2c2a28", "glow": ["ffb060"]}],
	"cafe": [{}, {"floor": "floor_tile", "tint": "e8e4dc", "wall": "shop", "paint": "ece6da", "cap": "2c2c30"}, {"tint": "7a5a40", "wall": "@leaf", "paint": "b8c8a4", "cap": "40502e"}, {"floor": "floor_checker", "tint": "f0ece4", "wall": "dept", "paint": "e8e0d4", "cap": "8a5a4a"}, {"floor": "floor_bare", "tint": "c8c4bc", "wall": "store", "paint": "a8a69e", "cap": "33302c"}, {"tint": "b88860", "wall": "shop", "wash": "b8d0d8", "paint": "a8c4cc", "cap": "2c4c5a"}],
	"kitchen": [{}, {"floor": "floor_tile", "tint": "b87058"}, {"floor": "floor_checker", "tint": "d4d4d4", "wash": "e0ecec"}, {"tint": "e4d8bc", "wash": "f8ecd0", "paint": "ece0c4", "cap": "7a6a48"}, {"floor": "floor_tile", "tint": "8a9296", "wash": "d8e4ea", "paint": "ccd8de", "cap": "3c4a52"}],
	"hosp": [{}, {"tint": "d4daea", "wall": "office", "paint": "dce2ee", "cap": "5a6a94"}, {"tint": "f0e4d4", "wall": "shop", "paint": "f2e8da", "cap": "a8845c"}, {"tint": "d4e6d4", "wall": "shop", "wash": "dcf2dc", "paint": "d2e8d2", "cap": "4c8058"}, {"floor": "floor_tile", "tint": "e4e8ea", "wall": "kitchen", "paint": "e6ecec", "cap": "5c8492"}],
	"class": [{}, {"tint": "c09a68", "wall": "shop", "wash": "d4e6f2", "paint": "c8dae6", "cap": "40607a"}, {"floor": "floor_vinyl", "tint": "e0d8c4", "wall": "shop", "wash": "fff0c4", "paint": "f0e2b4", "cap": "8a7030"}, {"floor": "floor_vinyl", "tint": "c8d4dc", "wall": "office", "paint": "d0d8de", "cap": "4c5a66"}, {"tint": "a87c50", "wash": "ffe4d4", "paint": "e8d0b8", "cap": "6e4c34"}],
	"book": [{}, {"tint": "6e4a32", "cap": "22160e"}, {"floor": "floor_carpet", "tint": "5c6c5c"}, {"tint": "d8b48a", "glow": ["fff0d0"]}, {"floor": "floor_carpet", "tint": "8a4440"}],
	"hotel": [{}, {"tint": "3c5c80", "wash": "d0e0f0", "paint": "b8c4cc", "cap": "26384c"}, {"tint": "4c6e54", "wash": "dcecd4", "paint": "bcc8a8", "cap": "2c4030"}, {"floor": "floor_carpet", "tint": "9a8670", "wall": "@panel", "paint": "a8845c", "cap": "4a3422"}, {"floor": "floor_carpet", "tint": "6a6e78", "wall": "office", "paint": "ccd0d6", "cap": "34383f", "glow": ["ffe0b8"]}],
	"hotellobby": [{}, {"floor": "floor_gloss", "tint": "3c4048", "wall": "dept", "paint": "e4dccc", "cap": "3a3428"}, {"tint": "f4f4f4", "wall": "hotel", "paint": "c8b48e", "cap": "4a2e1e"}, {"floor": "floor_wood", "tint": "a87850", "wall": "cafe", "paint": "a87054", "cap": "3a261a"}],
	"motel": [{}, {"floor": "floor_carpet", "tint": "b06848", "wall": "", "paint": "e4c8a0", "cap": "5a3420", "trim": "ffb05a", "glow": ["ffb870"]}, {"tint": "3c7a7c", "wall": "@stripe", "paint": "c8d8dc", "cap": "204448", "trim": "5ae0e0", "glow": ["8ae8ff"]}, {"floor": "floor_wood", "tint": "9a6e48", "wall": "@panel", "paint": "a8845c", "cap": "3a2818", "trim": "ff7a5a", "glow": ["ffa070"]}],
	"dept": [{}, {"tint": "ffffff", "wash": "ecf0f8", "paint": "e4e8f0", "cap": "4c5464", "trim": "c8d8f0"}, {"tint": "d4c0b8", "wash": "fce4e0", "paint": "f0d8d4", "cap": "8a5a5c", "trim": "f0b8b0"}, {"floor": "floor_gloss", "tint": "55585e", "wall": "lobby", "paint": "d4ccbe", "cap": "2c2a28"}],
	"pub": [{}, {"tint": "5e3c2a", "wall": "cafe", "paint": "9a6248", "cap": "2c1a12"}, {"floor": "floor_bare", "tint": "8a8680", "wall": "store", "paint": "8a8880", "cap": "242424", "glow": ["ff7a5a", "ffb060"]}, {"floor": "floor_checker", "tint": "9a5a4c", "wash": "c8e0c8", "paint": "4a5240", "cap": "1c2418", "glow": ["8aff9a", "ffc060"]}],
	"grill": [{}, {"floor": "floor_bare", "tint": "a09488", "wall": "cafe", "paint": "9a6248", "cap": "2c1a12"}, {"floor": "floor_tile", "tint": "9c8c78", "wall": "store", "paint": "8a8880", "cap": "2a2826"}, {"floor": "floor_wood", "tint": "8a6040", "wall": "eat", "paint": "dcc498", "cap": "4a2e1a"}],
	"china": [{}, {"floor": "floor_wood", "tint": "8a5238"}, {"floor": "floor_gloss", "tint": "7a3a32", "glow": ["ffb04a"]}, {"floor": "floor_tile", "tint": "d8c8a8", "wall": "eat", "paint": "d8b878", "cap": "7a1e18", "trim": "e84a3a"}],
	"barber": [{}, {"tint": "ffffff", "wash": "c4dce8", "paint": "b8d0dc", "cap": "28465c", "trim": "4a9ad8"}, {"floor": "floor_wood", "tint": "8a6040", "wall": "pub", "paint": "5a3a26", "cap": "20140c"}, {"floor": "floor_tile", "tint": "f0d8dc", "wash": "ffd4e0", "paint": "f4c4d0", "cap": "a04a6a", "trim": "ff7aa8"}],
	"wash": [{}, {"floor": "floor_tile", "tint": "f0e4c0", "wall": "kitchen", "wash": "fff0c8", "paint": "f0e0b0", "cap": "b88a2c"}, {"tint": "f0b8c0", "wall": "kitchen", "paint": "e8ecec", "cap": "a84a5c"}],
	"drug": [{}, {"tint": "e0e8f4", "wall": "office", "paint": "e0e8f0", "cap": "2458a0", "trim": "4a9aff", "glow": ["dcecff"]}, {"floor": "floor_tile", "tint": "f0ece0", "wall": "shop", "paint": "f0e8dc", "cap": "b8342c", "trim": "ff5a4a", "glow": ["fff4e0"]}],
	"herb": [{}, {"tint": "6e4a32", "glow": ["ffd890"]}, {"floor": "floor_tile", "tint": "c8b898"}],
	"pc": [{}, {"tint": "4a3440", "trim": "ff4a6a", "glow": ["ff3a5a", "ff9a3a"]}, {"floor": "floor_gloss", "tint": "4a5058", "trim": "4aff9a", "glow": ["3aff8a", "2ac8ff"]}],
	"karaoke": [{}, {"floor": "floor_gloss", "tint": "7a3a6a", "trim": "ffd02a"}, {"floor": "floor_carpet", "tint": "3a4a8a", "trim": "4aff8a"}],
	"vip": [{}, {"tint": "2f4a8a", "trim": "4ab8ff", "glow": ["4a8aff", "ffb04a"]}, {"floor": "floor_gloss", "tint": "4a4440", "glow": ["ffb04a"]}],
	"works": [{}, {"tint": "a49a88", "trim": "3a8ac8", "cap": "3c4a5a"}, {"tint": "84948c", "wall": "cafe", "paint": "9a6a54", "cap": "3a2a22", "trim": "d8c02a"}],
}
const HOME: Array[String] = ["sleep", "den", "homekit", "bath"]      # 방마다 따로 고르는 것들

static var _worn := {}      # "sleep#3" → 배색까지 입힌 생김새


## 이 가구가 몇 번째 모습인지. 0이면 원래 그림
static func of(w: WorldMap, cell: Vector2i, f: Dictionary) -> int:
	if f.has("skin"):
		return int(f["skin"])      # 들어서 옮긴 것은 모습을 그대로 가지고 다녀요
	var id: String = f["type"]
	var n: int = COUNT.get(id, 0)
	if n == 0:
		return 0
	var salt := Region._hash(cell.x * 11 + 5, cell.y * 7 + 3)
	if BARE.has(id) and (f["searched"] and f["items"].is_empty() or salt % 9 == 0):
		return BARE[id]
	var bid := w.building_at(cell)
	var b: Dictionary = w.buildings[bid] if bid >= 0 else {}
	var seed := Region._hash(cell.x >> 3, cell.y >> 3)
	if not b.is_empty():
		seed = Region._hash(int(b["x"]) + 77, int(b["y"]) * 3 + 1)
		for r: Array in b.get("rooms", {}).get(str(w.floors.now), []):
			if Rect2i(r[0], r[1], r[2], r[3]).has_point(cell):
				seed = Region._hash(int(r[0]) * 5 + w.floors.now, int(r[1]) * 9 + 2)
				break
	if POOL.has(id):
		var pool: Array = POOL[id].get(b.get("type", ""), POOL[id][""])
		# 진열대는 세 칸씩 같은 물건, 나머지는 옆 칸과 늘 달라요
		var step := cell.x / 3 + cell.y if id == "gondola" else cell.x + cell.y * 2
		return pool[(seed + step) % pool.size()]
	if MATCH.has(id):
		return (seed ^ id.hash()) % (n + 1)
	return (seed + cell.x + cell.y * 2) % (n + 1)


static func art(w: WorldMap, cell: Vector2i, f: Dictionary, rot: int) -> String:
	var n := of(w, cell, f)
	var id := "f_%s_%d/%d" % [f["type"], n, rot]
	return id if n > 0 and Art.has(id) else "f_%s/%d" % [f["type"], rot]


## 생김새 이름에 배색 번호를 붙여요. r = 방의 자리 (살림집은 방마다, 가게는 건물마다)
static func coat(look: String, b: Dictionary, r: Array) -> String:
	if not COATS.has(look):
		return look
	var h := Region._hash(int(r[0]) * 7 + 3, int(r[1]) * 13 + 5) if HOME.has(look) and not r.is_empty() else Region._hash(int(b["x"]) * 3 + 11, int(b["y"]) * 5 + 7)
	return "%s#%d" % [look, (h >> 3) % COATS[look].size()]


## "sleep#3" → 생김새. 없는 이름이면 빈 사전
static func look(name: String) -> Dictionary:
	if not name.contains("#"):
		return Interiors.LOOKS.get(name, {})
	if not _worn.has(name):
		var id := name.get_slice("#", 0)
		var out: Dictionary = Interiors.LOOKS[id].duplicate()
		out.merge(COATS[id][int(name.get_slice("#", 1))], true)
		_worn[name] = out
	return _worn[name]


## 벽 한 칸의 그림과 그 위에 입힐 색
static func wall(look: Dictionary, salt: int) -> Array:
	var kind: String = look["wall"]
	if kind == "":
		return [Art.at("inner_%d" % (salt & 3)), Color(String(look["paint"]))]
	if kind[0] == "@":
		return [Art.at("own_skin_" + kind.substr(1)) if Art.has("own_skin_" + kind.substr(1)) else Art.at("inner_0"), Color.WHITE]
	if kind == "tiles":      # 욕실의 흰 타일. 부엌 벽에서 국자가 걸린 칸만 빼요
		return [Art.at("in_kitchen_%d" % [0, 1, 0, 3][salt & 3]), Color(String(look.get("wash", "ffffff")))]
	return [Art.at("in_%s_%d" % [kind, [0, 1, 0, 2, 1, 3, 0, 2][salt & 7]]), Color(String(look.get("wash", "ffffff")))]
