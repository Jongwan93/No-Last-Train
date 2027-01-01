class_name Bench
extends RefCounted
## 만들기의 규칙표. 무기에 못을 박고 철조망을 감고, 창끝을 묶고, 탄을 채우고, 재료를 다듬는 일들.
## 손으로 되는 일은 어디서나, 연장을 물려야 하는 일은 작업대 곁에서 해요. 창은 craft_panel.gd, 무기의 수치는 gear.gd의 MELEE와 UPS.
## 일 하나 = {"cat" 갈래, "name", "icon" 그림으로 쓸 물건, "cost" 드는 것, "tools" 있어야 하는 연장, "binds" 붙이는 방법들,
##   "bench" 작업대가 있어야 하는지, "secs" 걸리는 시간, "sound", "loud" 소리가 퍼지는 거리, "note", "why" 못 하는 까닭, "done" 다 되면 할 일(붙인 방법을 받아요)}

const CATS := {"up": "무기 손질", "arm": "무기", "ammo": "탄약", "mat": "재료", "wear": "옷과 방어구", "sew": "옷 수선", "car": "자동차", "etc": "그 밖"}

## 붙이는 방법. k = 다 만든 것이 얼마나 튼튼한지, metal = 쇠끼리만 돼요
const BINDS := {
	"tape": {"name": "테이프", "cost": {"ducttape": 1}, "k": 0.8, "secs": 4.0, "sound": "step", "note": "빠르지만 헐겁다"},
	"rope": {"name": "밧줄", "cost": {"rope": 1}, "k": 0.92, "secs": 8.0, "sound": "step", "note": "제법 버틴다"},
	"glue": {"name": "본드", "cost": {"glue": 1}, "k": 1.05, "secs": 14.0, "sound": "", "note": "마를 때까지 오래 걸린다"},
	"weld": {"name": "용접", "cost": {"weldrod": 2}, "tools": ["welder"], "k": 1.3, "secs": 9.0, "sound": "crackle", "loud": 260.0, "metal": true, "note": "가장 단단하다"},
	"bolt": {"name": "볼트", "cost": {"part": 1}, "tools": ["wrench"], "k": 0.75, "secs": 6.0, "sound": "clatter", "note": "달리다 보면 조금씩 풀린다"},
	"p_cloth": {"name": "천", "cost": {"bandage": 1}, "k": 1.0, "secs": 0.0, "sound": "rustle", "note": "흔하지만 얇다"},
	"p_denim": {"name": "데님", "cost": {"denim": 1}, "k": 1.0, "secs": 2.0, "sound": "rustle", "note": "질기다. 청바지를 뜯으면 나온다"},
	"p_leather": {"name": "가죽", "cost": {"leather": 1}, "k": 1.0, "secs": 5.0, "sound": "rustle", "note": "이빨이 거의 안 들어간다"},
	"d_red": {"name": "빨강", "cost": {"dyered": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "산딸기를 으깨도 이 색이 난다"},
	"d_yellow": {"name": "노랑", "cost": {"dyeyellow": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "약초를 오래 달이면 이 색이 난다"},
	"d_green": {"name": "초록", "cost": {"dyegreen": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "산나물을 삶은 물"},
	"d_blue": {"name": "파랑", "cost": {"dyeblue": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "가게나 옷장에서 찾는 수밖에 없다"},
	"d_black": {"name": "검정", "cost": {"dyeblack": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "도토리 물에 녹슨 못을 담가 둔다"},
	"d_white": {"name": "하양", "cost": {"bleach": 1}, "k": 1.0, "secs": 0.0, "sound": "splash", "note": "색을 빼서 하얗게 만든다"},
	"s_red": {"name": "빨강", "cost": {"sprayred": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_orange": {"name": "주황", "cost": {"sprayorange": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_yellow": {"name": "노랑", "cost": {"sprayyellow": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_green": {"name": "초록", "cost": {"spraygreen": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_blue": {"name": "파랑", "cost": {"sprayblue": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_pink": {"name": "분홍", "cost": {"spraypink": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_black": {"name": "검정", "cost": {"sprayblack": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
	"s_white": {"name": "하양", "cost": {"spraywhite": 1}, "k": 1.0, "secs": 0.0, "sound": "spray", "note": "공구 상자나 창고에서 나온다"},
}

## 연장. 이 가운데 하나만 있으면 돼요
const TOOLS := {
	"hammer": {"name": "망치", "any": ["w:hammer", "w:sledge", "w:maul"]}, "press": {"name": "탄약 틀", "any": ["press"]}, "welder": {"name": "용접기", "any": ["welder"]},
	"axe": {"name": "도끼", "any": ["w:axe", "w:hatchet", "w:tomahawk", "w:fireaxe"]}, "whetstone": {"name": "숫돌", "any": ["whetstone"]}, "sew": {"name": "반짇고리", "any": ["sewkit"]}, "cut": {"name": "가위나 칼", "any": ["scissors", "w:knife", "w:scrapblade"]}, "shave": {"name": "면도기나 칼", "any": ["razor", "w:knife"]}, "blade": {"name": "깎을 날", "any": ["w:knife", "w:machete", "w:hatchet", "w:axe", "w:scrapblade", "w:tomahawk", "w:katana", "saw"]},
	"shovel": {"name": "삽", "any": ["w:shovel"]}, "trowel": {"name": "흙손", "any": ["trowel"]}, "wrench": {"name": "렌치", "any": ["wrench"]}, "pry": {"name": "지렛대나 렌치", "any": ["wrench", "w:crowbar", "w:pipe", "w:hatchet", "w:maul"]},
}

## 덧붙이기: [드는 것, 연장, 붙이는 방법, 시간, 소리, 퍼지는 거리]
const ADD := {
	"nail": [{"nails": 8}, ["hammer"], [], 8.0, "hammer", 260.0],
	"wire": [{"barbwire": 1}, [], [], 8.0, "squeak", 60.0],
	"chain": [{"chain": 1}, [], ["tape", "rope", "weld"], 6.0, "clatter", 120.0],
	"saw": [{"sawblade": 1}, [], ["tape", "glue", "rope"], 6.0, "squeak", 60.0],
	"teeth": [{"scrap": 3}, [], ["weld"], 6.0, "crackle", 200.0],
	"edge": [{}, ["whetstone"], [], 14.0, "squeak", 120.0],
	"grip": [{"ducttape": 1}, [], [], 4.0, "step", 20.0],
}

## 나무 창끝에 묶는 것 -> 창. [물건, 창]. 무기를 묶으면 그 무기의 닳은 정도가 이어져요
const HEADS := [["w:knife", "spear"], ["fork", "forkspear"], ["w:machete", "machetespear"], ["glassbottle", "glassspear"]]

## 탄약: 한 번에 만드는 수, 화약, 납. 탄피는 만드는 수만큼 들어요. 유탄과 로켓은 손으로 못 만들어요
const ROUNDS := {
	"9mm": [12, 1, 1], "38": [12, 1, 1], "45": [10, 1, 1], "magnum": [8, 1, 1], "57": [12, 1, 1], "shell": [8, 1, 2],
	"556": [15, 2, 1], "762": [12, 2, 1], "rifle": [8, 2, 1], "338": [5, 2, 1], "50": [4, 3, 2],
}

## 시제품 총의 탄: [갈래, 수, 드는 것, 설명]. 그 총을 가진 사람만 만들 줄 알아요
const FEEDS := [
	["cell", 12, {"battery": 2, "wire": 1, "part": 1}, "건전지를 한데 묶어 한 번에 쏟아지게 한다"],
	["dart", 8, {"nails": 4, "painkiller": 1}, "바늘 속에 진통제를 진하게 졸여 넣는다"],
	["cryo", 60, {"extinguisher": 1, "ducttape": 1}, "소화기 속의 냉매를 옮겨 담는다"],
	["caseless", 24, {"powder": 2, "lead": 1, "glue": 1}, "화약을 본드로 굳혀 탄피 없이 뭉친다"],
]

## 화살: [갈래, 수, 드는 것, 설명]
const SHAFTS := [
	["arrow", 6, {"plank": 1, "nails": 6, "bandage": 1}, "널을 가늘게 켜서 촉을 박고 천 깃을 단다. 맞히고 나서 도로 주울 수 있다"],
	["arrow", 8, {"plank": 1, "nails": 6, "feather": 2}, "깃털을 달아 곧게 난다"],
	["bolt", 6, {"plank": 1, "scrap": 1, "nails": 2}, "짧고 굵은 석궁 화살. 쇠촉을 물린다"],
]

## 재료: [만드는 것, 수, 드는 것, 연장, 작업대, 시간, 소리, 설명]
const MATERIALS := [
	["mortar", 8, {"cement": 1, "sand": 3}, [], false, 8.0, "rustle", "시멘트와 모래에 물을 부어 갠다. 벽돌 사이에 바르고 거푸집에 붓는다"],
	["mortar", 4, {"lime": 1, "sand": 2}, [], false, 8.0, "rustle", "시멘트가 없으면 석회로도 된다"],
	["mortar", 1, {"clay": 2, "sand": 1}, [], false, 7.0, "rustle", "진흙과 모래로 갠 흙반죽. 옛날 집은 이걸로 쌓았다"],
	["trowel", 1, {"scrap": 1, "plank": 1}, ["hammer"], false, 9.0, "hammer", "쇠판을 두드려 펴고 손잡이를 박는다"],
	["rebar", 1, {"scrap": 3}, ["hammer"], true, 9.0, "hammer", "고철을 길게 두드려 편다"],
	["nails", 10, {"scrap": 1}, ["hammer"], false, 7.0, "hammer", "고철을 두드려 가늘게 편다"],
	["spike", 4, {"scrap": 2}, ["hammer"], true, 9.0, "hammer", "굵은 철근 토막을 뾰족하게 두드린다"],
	["barbwire", 1, {"wire": 2}, ["pry"], false, 8.0, "squeak", "철사를 꼬아 가시를 세운다"],
	["chain", 1, {"wire": 1, "part": 2}, [], true, 10.0, "clatter", "고리를 하나씩 잇는다"],
	["sawblade", 1, {"steel": 1, "part": 1}, ["hammer"], true, 16.0, "squeak", "철판을 둥글게 자르고 이를 세운다"],
	["steel", 1, {"scrap": 5, "weldrod": 2}, ["welder"], false, 12.0, "crackle", "고철을 이어 붙여 판을 만든다"],
	["weldrod", 4, {"wire": 1, "scrap": 1}, [], true, 8.0, "squeak", "철사에 가루를 입혀 굳힌다"],
	["sewkit", 1, {"wire": 1, "bandage": 2}, ["blade"], false, 14.0, "squeak", "철사를 갈아 바늘을 만들고 천에서 실을 뽑는다"],
	["poultice", 2, {"herb": 2, "bandage": 1}, [], false, 6.0, "rustle", "약초를 찧어 천에 바른다. 곪은 상처에 붙인다"],
	["tent", 1, {"vinyl": 2, "rope": 1, "plank": 2, "bandage": 2}, ["blade"], false, 24.0, "step", "비닐과 천을 이어 기둥에 씌운다"],
	["dyered", 1, {"berry": 4}, [], false, 8.0, "splash", "산딸기를 으깨 물을 짜낸다"],
	["dyeyellow", 1, {"herb": 3}, [], false, 10.0, "splash", "약초를 노란 물이 나올 때까지 우린다"],
	["dyegreen", 1, {"greens": 4}, [], false, 8.0, "splash", "산나물을 으깨 물을 짜낸다"],
	["dyeblack", 1, {"acorn": 4, "nails": 2}, [], false, 12.0, "splash", "떫은 도토리 물에 쇠를 담그면 까매진다"],
	["rope", 1, {"bandage": 3}, [], false, 8.0, "step", "천을 길게 꼬아 줄을 만든다"],
	["journal", 1, {"paper": 4, "glue": 1}, [], false, 10.0, "page", "종이를 엮어 표지를 붙인다"],
	["whetstone", 1, {"scrap": 1, "lime": 1}, [], true, 14.0, "squeak", "석회 반죽에 쇳가루를 섞어 굳힌다"],
	["powder", 1, {"firecracker": 2}, [], false, 8.0, "step", "폭죽을 까서 화약만 모은다"],
	["lead", 6, {"carbattery": 1}, ["hammer"], false, 12.0, "hammer", "배터리를 깨서 납판을 꺼낸다"],
	["casing", 12, {"scrap": 1}, ["press"], true, 8.0, "clack", "얇은 쇠를 눌러 탄피를 뜬다"],
	["press", 1, {"part": 5, "scrap": 4, "spike": 1}, ["hammer"], true, 24.0, "hammer", "손잡이를 누르면 탄이 물리는 틀"],
	["wrench", 1, {"scrap": 3, "part": 1}, ["hammer"], true, 12.0, "hammer", "버려진 차에서 부속을 뗄 때 쓴다"],
]


## 가죽으로 짓는 옷: [옷, 드는 것, 시간, 설명]
const SEWN := [
	["gloves", {"leather": 1}, 12.0, "손을 물려도 이빨이 덜 들어간다"],
	["moccasins", {"leather": 2}, 16.0, "바닥이 부드러워 발소리가 거의 안 난다"],
	["leatherpants", {"leather": 4}, 24.0, "질긴 가죽을 겹쳐 박는다"],
	["jacket", {"leather": 5}, 28.0, "가슴과 두 팔을 덮는다"],
	["hidebag", {"leather": 5, "rope": 1}, 28.0, "등산 가방만은 못해도 넉넉하다"],
	["furhat", {"fur": 1, "leather": 1}, 14.0, "귀까지 덮는다. 겨울에 덜 지친다"],
	["furcoat", {"fur": 4, "leather": 2}, 32.0, "눈보라 속에서도 한참 버틴다"],
]


# ---------------------------------------------------------------- 무엇을 할 수 있는지

## 지금 창에 보여 줄 일들. 갈래 -> 일의 목록
static func jobs(p: Player) -> Dictionary:
	var out := {}
	for cat: String in CATS:
		out[cat] = []
	for id: String in p.weapons:
		if not Gear.WEAPONS[id]["gun"]:
			_weapon_jobs(p, id, out["up"])
	out["arm"].append({"name": "나무 창", "icon": "w:woodspear", "cost": {"plank": 1}, "tools": ["blade"], "secs": 9.0, "sound": "squeak", "note": "끝을 깎은 창. 끝에 다른 것을 묶으면 더 세진다",
		"done": func(_b: String) -> void: _make(p, "w:woodspear", 1)})
	out["arm"].append({"name": "망치", "icon": "w:hammer", "cost": {"scrap": 2, "plank": 1}, "bench": true, "secs": 10.0, "sound": "clatter", "note": "못을 박고 쇠를 편다. 만들 게 많다면 먼저 챙기자",
		"done": func(_b: String) -> void: _make(p, "w:hammer", 1)})
	out["arm"].append({"name": "깎아 만든 활", "icon": "w:bowself", "cost": {"plank": 2, "rope": 1}, "tools": ["blade"], "secs": 18.0, "sound": "squeak", "note": "소리가 거의 안 난다. 나를 못 본 놈에게 더 깊이 박힌다",
		"why": "같은 것을 이미 가지고 있다" if p.weapons.has("bowself") else "", "done": func(_b: String) -> void: _make(p, "w:bowself", 1)})
	out["arm"].append({"name": "판스프링 석궁", "icon": "w:xbowscrap", "cost": {"plank": 2, "spike": 2, "steel": 1, "part": 2, "wire": 1}, "tools": ["hammer"], "bench": true, "secs": 26.0, "sound": "hammer", "loud": 260.0,
		"note": "차에서 뜯은 판스프링이 활이 된다. 시위를 거는 데 오래 걸리지만 둘을 꿰뚫는다", "why": "같은 것을 이미 가지고 있다" if p.weapons.has("xbowscrap") else "", "done": func(_b: String) -> void: _make(p, "w:xbowscrap", 1)})
	for a: Array in SHAFTS:
		out["ammo"].append({"name": "%s %d발" % [Arsenal.AMMO[a[0]]["name"], a[1]], "icon": "ammo:" + a[0], "cost": a[2], "tools": ["blade"], "secs": 12.0, "sound": "squeak", "note": a[3],
			"done": func(_b: String) -> void: _make(p, "ammo:" + a[0], a[1])})
	out["ammo"] += Venom.arrows(p)
	for ammo: String in ROUNDS:
		var r: Array = ROUNDS[ammo]
		out["ammo"].append({"name": "%s %d발" % [Arsenal.AMMO[ammo]["name"], r[0]], "icon": "ammo:" + ammo, "cost": {"casing": r[0], "powder": r[1], "lead": r[2]}, "tools": ["press"], "bench": true,
			"secs": 10.0, "sound": "clack", "note": "탄피에 화약과 납을 눌러 담는다", "done": func(_b: String) -> void: _make(p, "ammo:" + ammo, r[0])})
	for a: Array in FEEDS:
		if p.weapons.keys().any(func(id: String) -> bool: return Gear.WEAPONS[id].get("ammo", "") == a[0]):
			out["ammo"].append({"name": "%s %d발" % [Arsenal.AMMO[a[0]]["name"], a[1]], "icon": "ammo:" + a[0], "cost": a[2], "bench": true, "secs": 14.0, "sound": "clack", "note": a[3],
				"done": func(_b: String) -> void: _make(p, "ammo:" + a[0], a[1])})
	for m: Array in MATERIALS:
		out["mat"].append({"name": Gear.label(m[0]) + (" %d개" % m[1] if m[1] > 1 else ""), "icon": m[0], "cost": m[2], "tools": m[3], "bench": m[4], "secs": m[5], "sound": m[6], "loud": 260.0 if m[6] == "hammer" else 80.0,
			"note": m[7], "weld": "welder" in m[3], "done": func(_b: String) -> void: _make(p, m[0], m[1])})
	out["mat"] += Venom.jobs(p)
	out["mat"].append({"name": Gear.label("plank") + (" %d개" % Lumber.planks(p) if Lumber.planks(p) > 1 else ""), "icon": "plank", "cost": {"log": 1}, "tools": ["axe"], "secs": 3.0 * Lumber.pace(p), "sound": "hammer", "loud": Lumber.LOUD * p.perk_f("chop_noise", 1.0),
		"note": "통나무를 결대로 쪼갠다", "done": func(_b: String) -> void: _make(p, "plank", Lumber.planks(p))})
	for s: Array in SEWN:
		out["wear"].append({"name": Gear.ARMORS[s[0]]["name"], "icon": "a:" + s[0], "cost": s[1], "tools": ["sew"], "secs": s[2], "sound": "step", "note": s[3],
			"done": func(_b: String) -> void: _make(p, "a:" + s[0], 1)})
	for i in Player.RECIPES.size():
		var r: Dictionary = Player.RECIPES[i]
		var id: String = r["id"]
		if id in ["w:nailbat", "w:spear"]:
			continue                       # 손질하는 일과 창끝 묶는 일에 들어 있어요
		out["arm" if id.begins_with("w:") else ("wear" if id.begins_with("a:") else ("mat" if id == "part" else "etc"))].append({"name": r["name"], "icon": id, "cost": p.recipe_cost(i), "bench": true,
			"secs": 8.0, "sound": "hammer", "loud": 200.0, "note": r["desc"], "pays": true, "done": func(_b: String) -> void: p.message.emit(p.craft(i))})
	out["sew"] = Tailor.jobs(p)
	var near: Vehicle = p.near_vehicle if p.vehicle == null else null
	out["car"] = Plating.jobs(p, near) + Paintwork.jobs(p, near)
	return out


static func _weapon_jobs(p: Player, id: String, out: Array) -> void:
	var w: Dictionary = Gear.WEAPONS[id]
	if w["durability"] <= 0:
		return
	var left := worn(p, id)
	for up: String in Gear.MELEE.get(Gear.base_of(id), {}).get("ups", []):
		var to := Gear.with_up(id, up)
		if to == "":
			continue
		var a: Array = ADD[up]
		var binds: Array = a[2].filter(func(b: String) -> bool: return not BINDS[b].has("metal") or w.get("metal", false) or up == "teeth")
		out.append({"name": Gear.WEAPONS[to]["name"], "icon": "w:" + to, "from": id, "cost": a[0], "tools": a[1], "binds": binds, "secs": a[3], "sound": a[4], "loud": a[5], "prick": up == "wire",
			"note": change(id, to), "why": "같은 것을 이미 가지고 있다" if p.weapons.has(to) else "", "done": func(b: String) -> void: _turn(p, id, to, left * _firm(b))})
	if Gear.base_of(id) == "woodspear":
		for h: Array in HEADS:
			var to: String = h[1] + ("+grip" if id.ends_with("+grip") else "")
			var with := holding(p, h[0])
			var cost := {(with if with != "" else h[0]): 1}
			out.append({"name": Gear.WEAPONS[to]["name"], "icon": "w:" + to, "from": id, "cost": cost, "binds": ["tape", "rope", "glue"], "secs": 5.0, "sound": "step", "note": change(id, to),
				"why": "같은 것을 이미 가지고 있다" if p.weapons.has(to) else "", "done": func(b: String) -> void:
					var k := worn(p, with.substr(2)) if with.begins_with("w:") else 1.0
					p._pay({with: 1})
					_turn(p, id, to, k * _firm(b)), "late": true})
	if left < 0.85:
		out.append({"name": "%s 손보기" % w["name"], "icon": "w:" + id, "from": id, "cost": {}, "binds": ["tape", "glue"] + (["weld"] if w.get("metal", false) else []), "secs": 5.0, "sound": "step",
			"note": "금 간 데를 메운다. 새것처럼 되지는 않는다", "done": func(b: String) -> void:
				p.weapons[id] = roundi(full(p, id) * maxf(left, minf(0.9, left + {"tape": 0.25, "glue": 0.4, "weld": 0.6}[b])))
				p.message.emit("%s 손봤다" % Items.ko(w["name"], "을를"))})
	var back := _apart(id)
	if back[0] != "":
		out.append({"name": "%s에서 떼어 내기" % w["name"], "icon": "w:" + back[0], "from": id, "cost": {}, "secs": 5.0, "sound": "squeak", "note": "%s 남는다" % Items.ko(Gear.WEAPONS[back[0]]["name"], "이가"),
			"why": "같은 것을 이미 가지고 있다" if p.weapons.has(back[0]) or String(back[1]).begins_with("w:") and p.weapons.has(back[1].substr(2)) else "", "done": func(_b: String) -> void:
				_turn(p, id, back[0], left)
				if String(back[1]).begins_with("w:"):
					p.weapons[back[1].substr(2)] = maxi(1, roundi(full(p, back[1].substr(2)) * left))
				elif back[1] != "":
					p.add_item(back[1], back[2])})


## 떼어 내면 [남는 무기, 도로 나오는 것, 수]
static func _apart(id: String) -> Array:
	for h: Array in HEADS:
		if h[1] == Gear.base_of(id):
			return ["woodspear" + ("+grip" if id.ends_with("+grip") else ""), h[0] if h[0] != "glassbottle" else "", 1]
	match Gear.head_of(id):
		"nail": return [Gear.bare(id), "nails", 4]
		"wire": return [Gear.bare(id), "barbwire", 1]
		"chain": return [Gear.bare(id), "chain", 1]
		"saw": return [Gear.bare(id), "sawblade", 1]
	return ["", "", 0]


static func full(p: Player, id: String) -> float:
	return Gear.WEAPONS[id]["durability"] * p.perk_f("durability", 1.0)


## 얼마나 남았는지 0 ~ 1
static func worn(p: Player, id: String) -> float:
	return clampf(float(p.weapons.get(id, 0)) / maxf(1.0, full(p, id)), 0.0, 1.3)


static func _firm(bind: String) -> float:
	return BINDS[bind]["k"] if bind != "" else 1.0


## 가진 것 가운데 item으로 쓸 수 있는 것. 무기는 날을 세우거나 테이프를 감은 것도 돼요
static func holding(p: Player, item: String) -> String:
	if p.get_item(item) > 0:
		return item
	if item.begins_with("w:"):
		for id: String in p.weapons:
			if Gear.base_of(id) == item.substr(2):
				return "w:" + id
	return ""


## 무엇이 나아지는지를 말로
static func change(from: String, to: String) -> String:
	var a: Dictionary = Gear.WEAPONS[from]
	var b: Dictionary = Gear.WEAPONS[to]
	var out: Array[String] = []
	var k: float = b["damage"] / a["damage"]
	if k > 1.05:
		out.append("훨씬 아프다" if k > 1.6 else ("더 아프다" if k > 1.25 else "조금 더 아프다"))
	if b["reach"] > a["reach"] + 2.0:
		out.append("더 멀리 닿는다")
	k = b["durability"] / float(a["durability"])
	if k > 1.08 or k < 0.92:
		out.append("더 오래 간다" if k > 1.0 else ("금방 깨진다" if k < 0.5 else "빨리 상한다"))
	if b["cooldown"] < a["cooldown"] - 0.01:
		out.append("더 빨리 휘두른다")
	for up: String in Gear.UPS:
		if (Gear.head_of(to) == up and Gear.head_of(from) != up or up == "grip" and to.ends_with("+grip") and not from.ends_with("+grip")) and Gear.UPS[up].has("note"):
			out.append(Gear.UPS[up]["note"])
	return ". ".join(out)


# ---------------------------------------------------------------- 되는지, 그리고 하기

static func has_tool(p: Player, tool: String) -> bool:
	return TOOLS[tool]["any"].any(func(item: String) -> bool: return holding(p, item) != "")


## 이 일에 드는 것 전부 (붙이는 재료까지)
static func cost_of(job: Dictionary, bind: String) -> Dictionary:
	var out: Dictionary = job["cost"].duplicate()
	if bind != "":
		for item: String in BINDS[bind]["cost"]:
			out[item] = out.get(item, 0) + BINDS[bind]["cost"][item] * int(job.get("times", 1))
	return out


static func tools_of(job: Dictionary, bind: String) -> Array:
	return job.get("tools", []) + (BINDS[bind].get("tools", []) if bind != "" else [])


## 붙이는 방법 가운데 지금 되는 것을 먼저 골라 줘요
static func best_bind(p: Player, job: Dictionary) -> String:
	var binds: Array = job.get("binds", [])
	for b: String in binds:
		if p._has_cost(cost_of(job, b)) and tools_of(job, b).all(func(t: String) -> bool: return has_tool(p, t)):
			return b
	return binds[0] if not binds.is_empty() else ""


## 못 하는 까닭. 할 수 있으면 빈 글
static func why_not(p: Player, job: Dictionary, bind: String, at_bench: bool) -> String:
	if job.get("why", "") != "":
		return job["why"]
	if job.has("car") and (not is_instance_valid(job["car"]) or job["car"].gap_to(p.position) > 130.0 or absf(job["car"].speed) > 5.0 or p.vehicle != null):
		return "세워 둔 차 곁에서 한다"
	if job.has("from") and not p.weapons.has(job["from"]):
		return "손질할 무기가 없다"
	if job.get("bench", false) and not at_bench:
		return "작업대가 있어야 한다"
	for t: String in tools_of(job, bind):
		if not has_tool(p, t):
			return "%s 있어야 한다" % Items.ko(TOOLS[t]["name"], "이가")
	if not p._has_cost(cost_of(job, bind)):
		return "재료가 모자란다"
	return ""


## 일을 시작해요. 움직이거나 맞으면 그만두고, 재료는 다 됐을 때 들어요
static func start(p: Player, job: Dictionary, bind: String, at_bench: bool) -> String:
	var no := why_not(p, job, bind, at_bench)
	if no != "":
		return no
	if p.busy_hands():
		return "손이 비어 있어야 한다"
	var secs: float = (job["secs"] + (BINDS[bind]["secs"] if bind != "" else 0.0)) * (0.7 if at_bench else 1.0) / (1.0 + 0.06 * p.level_of("engineer"))
	var sound: String = BINDS[bind]["sound"] if bind == "weld" else job.get("sound", "")
	var spot := p.position
	p.begin_chore(secs, func() -> void:
		if why_not(p, job, bind, at_bench) != "" or p.position.distance_to(spot) > 60.0:
			return
		var cost := cost_of(job, bind)
		if job.get("late", false):
			cost.erase(job["cost"].keys()[0])        # 묶는 무기는 닳은 정도를 본 다음에 들어요
		if not job.has("pays"):                    # 예전부터 있던 것들은 craft()가 스스로 치러요
			p._pay(cost)
		job["done"].call(bind)
		if job.get("prick", false) and not p.worn.has("hands"):
			p.hurt_softly(3.0, "맨손으로 가시를 만지다 손을 긁혔다")
		if bind == "weld" or job.get("weld", false):
			glare(p)
		p.world.make_noise(p.position, maxf(job.get("loud", 40.0), BINDS[bind].get("loud", 0.0) if bind != "" else 0.0))
		p.gain_tree_xp("engineer", 6.0), sound)
	return ""


## 용접 불꽃: 눈을 가리지 않으면 상해요
static func glare(p: Player) -> void:
	if p.worn.get("head", "") == "potlid" or p.worn.get("eyes", "") == "goggles":
		return
	p.hurt_softly(4.0, "불꽃을 맨눈으로 봤다. 눈앞에 하얀 점이 떠다닌다. 고글이나 용접 투구가 있으면 좋겠다")


static func _make(p: Player, item: String, n: int) -> void:
	p.add_item(item, n)
	p.message.emit("%s 만들었다" % Items.ko(Gear.label(item) + (" %d개" % n if n > 1 else ""), "을를"))


## 무기를 다른 무기로 바꿔요. 들고 있던 손은 그대로고, 두 손으로 들 것이면 왼손을 비워요
static func _turn(p: Player, from: String, to: String, k: float) -> void:
	var left := p.off_hand == from
	var right := p.equipped == from
	p._lose_weapon(from)
	p.weapons[to] = maxi(1, roundi(full(p, to) * k))
	if left and not to in Gear.TWO_HANDED:
		p.off_hand = to
	elif right or left:
		p._take_right(to)
	p.message.emit("%s 됐다" % Items.ko(Gear.WEAPONS[to]["name"], "이가"))
