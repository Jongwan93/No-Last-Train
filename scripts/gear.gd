class_name Gear
extends RefCounted
## 무기, 방어구, 탄약의 수치표. 숫자를 바꾸려면 여기만 고치면 돼요.
## 물건 이름 규칙: 무기는 "w:이름", 방어구는 "a:이름", 탄약은 "ammo:이름"

## 근접 무기: damage 피해, cooldown 다시 휘두를 수 있을 때까지(초), stamina 드는 스태미나,
##   reach 닿는 거리, noise 맞혔을 때 소리, durability 몇 번 맞히면 부서지는지 (0 = 안 부서짐).
##   모두 앞쪽에서 닿는 적을 한꺼번에 때려요
##   hands 2 = 두 손으로 들어야 해요, stab = 휘두르지 않고 내질러요, held = 손에 든 그림,
##   ups = 덧붙일 수 있는 것 (UPS), wrap = 그 그림이 놓이는 데 (bake_people.gd의 WRAPS), metal = 자루까지 쇠라 용접할 수 있어요
## 총은 arsenal.gd의 표에 있고, WEAPONS에 합쳐져요
const MELEE := {
	"fists": {"name": "맨손", "gun": false, "damage": 12.0, "cooldown": 0.4, "stamina": 6.0, "reach": 36.0, "noise": 40.0, "durability": 0, "weight": 0.0},
	"knife": {"name": "식칼", "gun": false, "damage": 28.0, "cooldown": 0.3, "stamina": 6.0, "reach": 38.0, "noise": 60.0, "durability": 80, "weight": 0.3, "ups": ["edge", "grip"]},
	"club": {"name": "나무 몽둥이", "gun": false, "damage": 34.0, "cooldown": 0.45, "stamina": 9.0, "reach": 46.0, "noise": 120.0, "durability": 60, "weight": 1.2, "ups": ["nail", "wire", "chain", "saw", "grip"], "wrap": "long"},
	"pipe": {"name": "쇠파이프", "gun": false, "damage": 50.0, "cooldown": 0.5, "stamina": 10.0, "reach": 48.0, "noise": 130.0, "durability": 120, "weight": 1.8, "ups": ["wire", "chain", "teeth", "grip"], "wrap": "long", "metal": true},
	"crowbar": {"name": "쇠지렛대", "gun": false, "damage": 46.0, "cooldown": 0.52, "stamina": 10.0, "reach": 47.0, "noise": 130.0, "durability": 220, "weight": 2.0, "ups": ["teeth", "grip"], "wrap": "neck", "metal": true},
	"hatchet": {"name": "손도끼", "gun": false, "damage": 65.0, "cooldown": 0.6, "stamina": 13.0, "reach": 44.0, "noise": 120.0, "durability": 100, "weight": 1.1, "ups": ["nail", "wire", "edge", "grip"], "wrap": "short"},
	# 고철로 지은 것들
	"nailbat": {"name": "못 박은 몽둥이", "gun": false, "held": "club", "damage": 48.0, "cooldown": 0.47, "stamina": 9.5, "reach": 46.0, "noise": 130.0, "durability": 70, "weight": 1.5, "ups": ["grip"], "wrap": "long", "on": "nail"},
	"spear": {"name": "식칼 창", "gun": false, "held": "spearknife", "hands": 2, "stab": true, "damage": 46.0, "cooldown": 0.52, "stamina": 9.0, "reach": 76.0, "noise": 70.0, "durability": 55, "weight": 1.4, "ups": ["grip"]},
	"scrapblade": {"name": "고철 칼", "gun": false, "held": "pipe", "damage": 58.0, "cooldown": 0.46, "stamina": 10.0, "reach": 48.0, "noise": 90.0, "durability": 90, "weight": 1.5, "ups": ["edge", "grip"]},
	"maul": {"name": "엔진 망치", "gun": false, "held": "hatchet", "damage": 96.0, "cooldown": 0.85, "stamina": 18.0, "reach": 50.0, "noise": 190.0, "durability": 140, "weight": 4.2, "ups": ["grip"]},
	# 집과 창고와 공사판에서 줍는 것들
	"bat": {"name": "야구방망이", "gun": false, "damage": 40.0, "cooldown": 0.44, "stamina": 9.0, "reach": 50.0, "noise": 130.0, "durability": 90, "weight": 1.0, "ups": ["nail", "wire", "chain", "saw", "grip"], "wrap": "long"},
	"metalbat": {"name": "쇠방망이", "gun": false, "damage": 47.0, "cooldown": 0.45, "stamina": 9.5, "reach": 50.0, "noise": 160.0, "durability": 190, "weight": 1.1, "ups": ["wire", "chain", "teeth", "grip"], "wrap": "long", "metal": true},
	"hammer": {"name": "망치", "gun": false, "damage": 38.0, "cooldown": 0.4, "stamina": 8.0, "reach": 38.0, "noise": 100.0, "durability": 200, "weight": 0.8, "ups": ["nail", "wire", "grip"], "wrap": "short"},
	"machete": {"name": "마체테", "gun": false, "damage": 60.0, "cooldown": 0.42, "stamina": 8.0, "reach": 48.0, "noise": 70.0, "durability": 140, "weight": 0.8, "ups": ["edge", "grip"]},
	"shovel": {"name": "삽", "gun": false, "hands": 2, "damage": 52.0, "cooldown": 0.6, "stamina": 11.0, "reach": 60.0, "noise": 130.0, "durability": 150, "weight": 1.9, "ups": ["wire", "teeth", "grip"], "wrap": "neck"},
	"axe": {"name": "도끼", "gun": false, "hands": 2, "damage": 92.0, "cooldown": 0.8, "stamina": 16.0, "reach": 56.0, "noise": 130.0, "durability": 160, "weight": 2.6, "ups": ["nail", "wire", "chain", "edge", "grip"], "wrap": "neck"},
	"pickaxe": {"name": "곡괭이", "gun": false, "hands": 2, "damage": 88.0, "cooldown": 0.85, "stamina": 17.0, "reach": 56.0, "noise": 140.0, "durability": 180, "weight": 3.0, "ups": ["nail", "wire", "grip"], "wrap": "neck"},
	"sledge": {"name": "큰 망치", "gun": false, "hands": 2, "damage": 118.0, "cooldown": 1.05, "stamina": 21.0, "reach": 56.0, "noise": 200.0, "durability": 220, "weight": 4.5, "ups": ["nail", "wire", "chain", "grip"], "wrap": "neck"},
	"fireaxe": {"name": "소방 도끼", "gun": false, "held": "axe", "hands": 2, "damage": 100.0, "cooldown": 0.82, "stamina": 16.5, "reach": 58.0, "noise": 130.0, "durability": 200, "weight": 2.9, "ups": ["edge", "grip"]},
	"tomahawk": {"name": "전술 도끼", "gun": false, "damage": 72.0, "cooldown": 0.54, "stamina": 12.0, "reach": 44.0, "noise": 110.0, "durability": 190, "weight": 0.9, "ups": ["edge", "grip"]},
	# 두 손으로 휘두르는 큰 칼
	"katana": {"name": "일본도", "gun": false, "hands": 2, "damage": 84.0, "cooldown": 0.58, "stamina": 12.0, "reach": 64.0, "noise": 70.0, "durability": 110, "weight": 1.3, "ups": ["edge", "grip"]},
	"longsword": {"name": "장식용 장검", "gun": false, "hands": 2, "damage": 78.0, "cooldown": 0.66, "stamina": 13.0, "reach": 66.0, "noise": 80.0, "durability": 90, "weight": 1.8, "ups": ["edge", "grip"]},
	"greatblade": {"name": "고철 대검", "gun": false, "hands": 2, "damage": 104.0, "cooldown": 0.88, "stamina": 17.0, "reach": 64.0, "noise": 110.0, "durability": 150, "weight": 3.6, "ups": ["edge", "grip"]},
	# 나무 창과, 그 끝에 묶은 것들 (bench.gd의 HEADS)
	"woodspear": {"name": "나무 창", "gun": false, "held": "spearw", "hands": 2, "stab": true, "damage": 30.0, "cooldown": 0.48, "stamina": 8.0, "reach": 72.0, "noise": 60.0, "durability": 35, "weight": 1.0, "ups": ["grip"]},
	"forkspear": {"name": "포크 창", "gun": false, "held": "spearfork", "hands": 2, "stab": true, "damage": 52.0, "cooldown": 0.52, "stamina": 9.0, "reach": 76.0, "noise": 70.0, "durability": 70, "weight": 1.3, "ups": ["grip"]},
	"machetespear": {"name": "마체테 창", "gun": false, "held": "spearmachete", "hands": 2, "stab": true, "damage": 78.0, "cooldown": 0.6, "stamina": 11.0, "reach": 82.0, "noise": 80.0, "durability": 120, "weight": 1.8, "ups": ["grip"]},
	"glassspear": {"name": "유리 창", "gun": false, "held": "spearglass", "hands": 2, "stab": true, "damage": 74.0, "cooldown": 0.52, "stamina": 9.0, "reach": 74.0, "noise": 70.0, "durability": 14, "weight": 1.2, "ups": ["grip"]},
}

## 방패는 이것 하나뿐이에요. 왼손에만 들고, 때리는 무기가 아니에요 (shield.gd)
const SHIELDS := {
	"riotshield": {"name": "경찰 방패", "gun": false, "shield": true, "damage": 18.0, "cooldown": 0.7, "stamina": 10.0, "reach": 36.0, "noise": 120.0, "durability": 160, "weight": 2.9},
}

## 근접 무기에 덧붙이는 것. 무기 이름 뒤에 붙어요: "bat+nail", "axe+wire+grip". 머리에는 하나만, 손잡이(grip)는 따로 감을 수 있어요.
## mul = 곱하는 값, weight = 더 무거워지는 만큼, snag = 걸린 좀비가 이만큼(초) 굼떠져요, shove = 이만큼 더 밀려나요
const UPS := {
	"nail": {"name": "못 박은", "mul": {"damage": 1.38, "durability": 0.95}, "weight": 0.15},
	"wire": {"name": "철조망 감은", "mul": {"damage": 1.22, "durability": 1.1}, "weight": 0.3, "snag": 1.6, "note": "가시에 걸린 놈은 한동안 굼뜨다"},
	"chain": {"name": "사슬 감은", "mul": {"damage": 1.26, "stamina": 1.15, "noise": 1.3, "durability": 1.25}, "weight": 0.9, "shove": 34.0, "note": "맞은 놈이 크게 밀려난다"},
	"saw": {"name": "톱날 박은", "mul": {"damage": 1.75, "noise": 1.15, "durability": 0.75}, "weight": 0.6, "note": "크게 베지만 날이 빨리 상한다"},
	"teeth": {"name": "톱니 붙인", "mul": {"damage": 1.42, "durability": 1.2}, "weight": 0.5},
	"edge": {"name": "날 세운", "mul": {"damage": 1.2, "noise": 0.9}, "weight": 0.0},
	"grip": {"name": "테이프 감은", "mul": {"cooldown": 0.92, "stamina": 0.88, "durability": 1.2}, "weight": 0.05, "note": "손에 착 붙어서 덜 지친다"},
}

## 모든 무기: 근접 무기와 거기에 덧붙인 것들, 그리고 총
static var WEAPONS: Dictionary = _all_weapons()

static func _all_weapons() -> Dictionary:
	var out := {}
	for id: String in MELEE:
		out[id] = MELEE[id].duplicate(true)
		for up: String in MELEE[id].get("ups", []):
			if up == "grip":
				out[id + "+grip"] = _upped(out[id], up)
			elif with_up(id, up) != id + "+" + up:
				continue                        # 못 박은 몽둥이는 예전부터 제 이름이 따로 있어요
			else:
				out[id + "+" + up] = _upped(out[id], up)
				out[id + "+" + up + "+grip"] = _upped(out[id + "+" + up], "grip")
	out.merge(SHIELDS)
	out.merge(Arsenal.build())
	return out


static func _upped(w: Dictionary, up: String) -> Dictionary:
	var u: Dictionary = UPS[up]
	var out := w.duplicate(true)
	for key: String in u["mul"]:
		out[key] = out[key] * u["mul"][key]
	out["durability"] = roundi(out["durability"])
	out["weight"] += u["weight"]
	for key: String in ["snag", "shove"]:
		if u.has(key):
			out[key] = u[key]
	if up == "grip":
		out["name"] += " (테이프)"
	else:
		out["name"] = u["name"] + " " + out["name"]
		out["on"] = up
	return out


## 무기의 갈래 (skills.gd의 ARMS). 맨손과 총과 방패는 빈 글
const SCHOOLS := {
	"knife": "blade", "machete": "blade", "scrapblade": "blade",
	"katana": "blade", "longsword": "blade", "greatblade": "blade",
	"spear": "spear", "woodspear": "spear", "forkspear": "spear", "machetespear": "spear", "glassspear": "spear",
	"club": "blunt", "nailbat": "blunt", "bat": "blunt", "metalbat": "blunt", "pipe": "blunt", "crowbar": "blunt", "hammer": "blunt", "maul": "blunt", "sledge": "blunt",
	"hatchet": "axe", "tomahawk": "axe", "axe": "axe", "fireaxe": "axe", "pickaxe": "axe", "shovel": "axe",
}
const SHARP: Array[String] = ["knife", "hatchet", "tomahawk", "machete", "scrapblade", "katana", "longsword"]      # 가죽을 벗기고 털을 깎을 수 있는 것


## 가진 것 가운데 날붙이가 있는지
static func sharp(weapons: Dictionary) -> bool:
	return weapons.keys().any(func(id: String) -> bool: return base_of(id) in SHARP)


static func school(id: String) -> String:
	return SCHOOLS.get(base_of(id), "")


## 갈래에 손의 수를 붙인 것: "blade1"은 한손 도검, "axe2"는 두손 도끼. 창과 둔기는 갈래 그대로예요 (player.gd의 arm_f)
static func arm(id: String) -> String:
	var s := school(id)
	return s + str(int(WEAPONS[id].get("hands", 1))) if s in ["blade", "axe"] else s


static func tree_of(one: String) -> String:
	return one.rstrip("12")


## 덧붙이기 전의 무기
static func base_of(id: String) -> String:
	return id.get_slice("+", 0)


## 머리에 붙은 것 (없으면 빈 글). 못 박은 몽둥이는 "nail"
static func head_of(id: String) -> String:
	return WEAPONS[id].get("on", "")


## 이 무기에 up을 붙이면 무엇이 되는지. 안 되면 빈 글
static func with_up(id: String, up: String) -> String:
	var base := base_of(id)
	var grip := id.ends_with("+grip")
	if not MELEE.has(base) or not up in MELEE[base].get("ups", []):
		return ""
	if up == "grip":
		return "" if grip else id + "+grip"
	if id.trim_suffix("+grip") != base or MELEE[base].has("on"):
		return ""
	return ("nailbat" if base == "club" and up == "nail" else base + "+" + up) + ("+grip" if grip else "")


## 머리에 붙은 것을 떼면 무엇이 되는지
static func bare(id: String) -> String:
	var base := base_of(id)
	return ("club" if base == "nailbat" else base) + ("+grip" if id.ends_with("+grip") else "")


## 손에 든 그림의 이름들: 무기와 그 위에 겹치는 것 (tools/art/bake_people.gd). behind = 방패를 앞에 세우고 그 옆으로 세워 든 모습
## 모자의 모양 (그림 이름). 나머지는 챙 달린 야구모자예요
const BRIMS := {"potlid": "hathelm", "helmet": "hathelm", "hardhat": "hathelm", "armyhelmet": "hathelm", "firehelmet": "hathelm", "sealarmy": "hathelm",
	"furhat": "hatknit", "beanie": "hatknit", "strawhat": "hatwide", "policecap": "hatpeak", "guardcap": "hatpeak", "toque": "hattall"}


static func brim(id: String) -> String:
	return BRIMS.get(id, "hat")


static func held_art(id: String, behind := false) -> Array[String]:
	var w: Dictionary = WEAPONS[id]
	if behind and not w["gun"]:
		var up := held_art(id)
		for i in up.size():
			up[i] += "_up"
		return up
	var out: Array[String] = ["w_" + String(w.get("held", base_of(id)))]
	var on: String = w.get("on", "")
	if on != "" and on != "edge" and w.has("wrap"):
		out.append("w_%s_%s" % [on, w["wrap"]])
	return out


## 몸에 걸치는 칸. 소지품 창에 이 순서로 나와요 (무기를 드는 두 손은 player.gd의 equipped와 off_hand).
const SLOTS := {
	"head": "헬멧", "eyes": "안경", "mask": "마스크", "neck": "목도리", "shoulder": "어깨갑옷", "body": "갑옷",
	"hands": "장갑", "wrist": "시계", "back": "가방", "legs": "바지", "shin": "정강이갑옷", "feet": "신발",
}

## 옷과 방어구. slot = 걸치는 칸, block = 가려 주는 곳(covers)을 맞았을 때 막아 주는 피해 비율,
## carry = 더 들 수 있는 무게(kg), perks = 입고 있는 동안의 효과 (특성과 같은 방식), rip = 찢어서 붕대로 쓸 수 있는지
const ARMORS := {
	"jacket": {"name": "가죽 재킷", "slot": "body", "block": 0.3, "covers": ["torso", "arms"], "weight": 2.0, "color": "5a4130", "rip": true},
	"raincoat": {"name": "비옷", "slot": "body", "block": 0.08, "covers": ["torso", "arms"], "weight": 0.5, "color": "c9a43a", "perks": {"soak": 0.2}, "note": "비를 거의 안 맞는다"},
	"fleece": {"name": "양털 외투", "slot": "body", "block": 0.3, "covers": ["torso", "arms"], "weight": 1.6, "color": "d8cdb4", "warm": 0.5, "note": "겨울에 덜 지친다"},
	# 지하 연구소의 방호복: 온몸을 덮어요. seal = 좀비의 이빨, 산, 가스가 안 통해요 (player.gd의 sealed)
	"sealsuit": {"name": "밀폐 방호복", "slot": "body", "block": 0.5, "covers": ["torso", "arms", "head", "neck", "hands", "thighs", "shins", "feet"], "weight": 11.0, "color": "dfe5e2", "seal": true, "perks": {"sprint_drain": 1.6, "step_noise": 1.25, "soak": 0.0, "gun_spread": 1.1}, "note": "솔기 하나 없이 막혀 있다. 이빨도 공기도 안 들어온다. 오래 뛰지는 못한다"},
	"sealarmy": {"name": "전투 밀폐복", "slot": "body", "block": 0.72, "covers": ["torso", "arms", "head", "neck", "hands", "thighs", "shins", "feet"], "weight": 16.0, "color": "5b6248", "seal": true, "perks": {"sprint_drain": 1.9, "step_noise": 1.4, "soak": 0.0}, "note": "밀폐복 위에 방탄판을 둘렀다. 이빨도 공기도 안 들어온다. 몹시 무겁다"},
	"vest": {"name": "방검복", "slot": "body", "block": 0.55, "covers": ["torso"], "weight": 4.0, "color": "2f3540"},
	"riot": {"name": "진압 방호복", "slot": "body", "block": 0.65, "covers": ["torso", "arms"], "weight": 8.0, "color": "22252b"},
	"tirevest": {"name": "타이어 갑옷", "slot": "body", "block": 0.45, "covers": ["torso", "arms"], "weight": 4.6, "color": "1f2023", "perks": {"sprint_drain": 1.1}, "note": "이빨이 안 들어간다. 뛰면 숨차다"},
	"platevest": {"name": "표지판 흉갑", "slot": "body", "block": 0.62, "covers": ["torso"], "weight": 6.5, "color": "3f7a55", "perks": {"step_noise": 1.15}, "note": "걸을 때 덜컹거린다"},
	"potlid": {"name": "용접 투구", "slot": "head", "block": 0.66, "covers": ["head", "neck"], "weight": 2.2, "color": "8a8f94", "perks": {"gun_spread": 1.15}, "note": "앞이 좁게 보인다"},
	"chainneck": {"name": "사슬 목가리개", "slot": "neck", "block": 0.6, "covers": ["neck"], "weight": 0.9, "color": "9aa0a6"},
	"tapeglove": {"name": "테이프 감은 장갑", "slot": "hands", "block": 0.6, "covers": ["hands"], "weight": 0.35, "color": "a8a49a"},
	"helmet": {"name": "오토바이 헬멧", "slot": "head", "block": 0.6, "covers": ["head"], "weight": 1.2, "color": "b0413a"},
	"hardhat": {"name": "안전모", "slot": "head", "block": 0.4, "covers": ["head"], "weight": 0.5, "color": "e0b840"},
	"armyhelmet": {"name": "방탄모", "slot": "head", "block": 0.75, "covers": ["head"], "weight": 1.4, "color": "4a5236"},
	"glasses": {"name": "안경", "slot": "eyes", "block": 0.0, "covers": [], "weight": 0.05, "color": "2b2d30", "perks": {"gun_spread": 0.9}, "note": "멀리까지 또렷하다"},
	"goggles": {"name": "고글", "slot": "eyes", "block": 0.15, "covers": ["head"], "weight": 0.2, "color": "4f8fc9"},
	"dustmask": {"name": "방진 마스크", "slot": "mask", "block": 0.05, "covers": ["head"], "weight": 0.05, "color": "dfe3e4"},
	"gasmask": {"name": "방독면", "slot": "mask", "block": 0.25, "covers": ["head"], "weight": 0.8, "color": "2f3330", "perks": {"sprint_drain": 1.15}, "note": "숨이 조금 찬다"},
	"scarf": {"name": "목도리", "slot": "neck", "block": 0.3, "covers": ["neck"], "weight": 0.2, "color": "a23b3b", "warm": 0.5, "rip": true, "note": "겨울에 덜 지친다"},
	"pads": {"name": "어깨 보호대", "slot": "shoulder", "block": 0.35, "covers": ["arms"], "weight": 1.2, "color": "33363a"},
	"ironpads": {"name": "철판 어깨갑옷", "slot": "shoulder", "block": 0.55, "covers": ["arms", "neck"], "weight": 3.0, "color": "7d848a", "perks": {"step_noise": 1.1}, "note": "걸을 때 철컥거린다"},
	"gloves": {"name": "가죽 장갑", "slot": "hands", "block": 0.45, "covers": ["hands"], "weight": 0.2, "color": "4a3824"},
	"watch": {"name": "손목시계", "slot": "wrist", "block": 0.0, "covers": [], "weight": 0.05, "color": "1c1d20", "note": "날짜와 시각을 볼 수 있다"},
	"jeans": {"name": "청바지", "slot": "legs", "block": 0.15, "covers": ["thighs", "shins"], "weight": 0.7, "color": "2f3b52", "rip": true},
	"cargo": {"name": "작업 바지", "slot": "legs", "block": 0.2, "covers": ["thighs", "shins"], "weight": 0.9, "color": "5a5640", "carry": 2.0, "rip": true},
	"leatherpants": {"name": "가죽 바지", "slot": "legs", "block": 0.35, "covers": ["thighs", "shins"], "weight": 1.6, "color": "2a2320"},
	"shinguard": {"name": "정강이 보호대", "slot": "shin", "block": 0.4, "covers": ["shins"], "weight": 0.8, "color": "3f4a55"},
	"ironshin": {"name": "철판 정강이갑옷", "slot": "shin", "block": 0.65, "covers": ["shins"], "weight": 2.4, "color": "7d848a", "perks": {"step_noise": 1.1}, "note": "걸을 때 철컥거린다"},
	"sneakers": {"name": "운동화", "slot": "feet", "block": 0.1, "covers": ["feet"], "weight": 0.6, "color": "c9ccd0", "perks": {"step_noise": 0.9}, "note": "발소리가 작다"},
	"workboots": {"name": "안전화", "slot": "feet", "block": 0.45, "covers": ["feet"], "weight": 1.4, "color": "7a5230"},
	"armyboots": {"name": "군화", "slot": "feet", "block": 0.5, "covers": ["feet", "shins"], "weight": 1.6, "color": "1b1b1f"},
	"furcoat": {"name": "털가죽 외투", "slot": "body", "block": 0.4, "covers": ["torso", "arms"], "weight": 2.6, "color": "6e5238", "warm": 0.8, "note": "눈보라 속에서도 한참 버틴다"},
	"furhat": {"name": "털모자", "slot": "head", "block": 0.2, "covers": ["head"], "weight": 0.3, "color": "7a5c40", "warm": 0.4, "note": "귀까지 덮는다"},
	"moccasins": {"name": "가죽신", "slot": "feet", "block": 0.2, "covers": ["feet"], "weight": 0.4, "color": "8a6238", "perks": {"step_noise": 0.75}, "note": "발소리가 거의 안 난다"},
	# 직업마다 입고 시작하는 옷 (jobs.gd의 wear). 그림은 tools/art/figure.gdshader의 100번부터예요
	"policeshirt": {"name": "경찰 근무복", "slot": "body", "block": 0.08, "covers": ["torso", "arms"], "weight": 0.4, "color": "26324a", "rip": true},
	"guardshirt": {"name": "경비 근무복", "slot": "body", "block": 0.08, "covers": ["torso", "arms"], "weight": 0.4, "color": "aebccb", "rip": true},
	"firecoat": {"name": "방화복 상의", "slot": "body", "block": 0.35, "covers": ["torso", "arms"], "weight": 2.8, "color": "b08a4a", "warm": 0.4, "note": "두껍고 무겁다. 웬만해서는 안 찢어진다"},
	"fatigues": {"name": "전투복 상의", "slot": "body", "block": 0.18, "covers": ["torso", "arms"], "weight": 0.9, "color": "5f6a48", "rip": true, "carry": 1.0},
	"labcoat": {"name": "의사 가운", "slot": "body", "block": 0.06, "covers": ["torso", "arms"], "weight": 0.4, "color": "e8ecee", "rip": true, "carry": 1.0, "note": "주머니가 깊다"},
	"scrubs": {"name": "간호복 상의", "slot": "body", "block": 0.05, "covers": ["torso", "arms"], "weight": 0.3, "color": "3f9a90", "rip": true},
	"flannel": {"name": "체크 셔츠", "slot": "body", "block": 0.1, "covers": ["torso", "arms"], "weight": 0.5, "color": "a04038", "rip": true, "warm": 0.2},
	"safetyvest": {"name": "형광 조끼", "slot": "body", "block": 0.06, "covers": ["torso"], "weight": 0.3, "color": "e08a30", "rip": true, "note": "멀리서도 눈에 띈다"},
	"overalls": {"name": "정비복 상의", "slot": "body", "block": 0.14, "covers": ["torso", "arms"], "weight": 1.0, "color": "3a5578", "rip": true, "carry": 1.5},
	"linejacket": {"name": "전기 작업복", "slot": "body", "block": 0.18, "covers": ["torso", "arms"], "weight": 1.1, "color": "b89058", "rip": true, "warm": 0.2},
	"chefcoat": {"name": "조리복", "slot": "body", "block": 0.12, "covers": ["torso", "arms"], "weight": 0.6, "color": "eceeec", "rip": true},
	"bibs": {"name": "멜빵 작업복", "slot": "body", "block": 0.1, "covers": ["torso"], "weight": 0.7, "color": "4f78b0", "rip": true, "carry": 1.0},
	"courier": {"name": "배송 조끼", "slot": "body", "block": 0.08, "covers": ["torso"], "weight": 0.5, "color": "6a7078", "rip": true, "carry": 1.5, "note": "주머니마다 송장이 남아 있다"},
	"tracktop": {"name": "운동복 상의", "slot": "body", "block": 0.08, "covers": ["torso", "arms"], "weight": 0.4, "color": "2a5fd0", "rip": true, "perks": {"sprint_drain": 0.95}, "note": "가벼워서 덜 숨차다"},
	"leotard": {"name": "체조복", "slot": "body", "block": 0.03, "covers": ["torso"], "weight": 0.2, "color": "c0303f", "rip": true, "perks": {"sprint_drain": 0.95}, "note": "몸에 걸리는 데가 없다"},
	"hoodie": {"name": "후드티", "slot": "body", "block": 0.1, "covers": ["torso", "arms"], "weight": 0.6, "color": "84888c", "rip": true, "warm": 0.2},
	"darkhood": {"name": "검은 후드티", "slot": "body", "block": 0.1, "covers": ["torso", "arms"], "weight": 0.6, "color": "26282c", "rip": true, "warm": 0.2, "perks": {"step_noise": 0.95}, "note": "옷깃 스치는 소리도 안 난다"},
	"waistcoat": {"name": "양복 조끼", "slot": "body", "block": 0.07, "covers": ["torso"], "weight": 0.5, "color": "5a3e2e", "rip": true},
	"huntvest": {"name": "사냥 조끼", "slot": "body", "block": 0.14, "covers": ["torso"], "weight": 0.9, "color": "d86a2a", "rip": true, "carry": 2.0, "note": "탄약 넣는 주머니가 줄줄이 달렸다"},
	"blazer": {"name": "교복 재킷", "slot": "body", "block": 0.1, "covers": ["torso", "arms"], "weight": 0.8, "color": "2c3650", "rip": true},
	"slacks": {"name": "근무복 바지", "slot": "legs", "block": 0.1, "covers": ["thighs", "shins"], "weight": 0.5, "color": "1e2536", "rip": true},
	"firepants": {"name": "방화복 바지", "slot": "legs", "block": 0.3, "covers": ["thighs", "shins"], "weight": 1.6, "color": "a8844a", "warm": 0.2},
	"camopants": {"name": "전투복 바지", "slot": "legs", "block": 0.2, "covers": ["thighs", "shins"], "weight": 0.9, "color": "5a6444", "rip": true, "carry": 1.5},
	"scrubpants": {"name": "간호복 바지", "slot": "legs", "block": 0.05, "covers": ["thighs", "shins"], "weight": 0.3, "color": "3a9088", "rip": true},
	"dresspants": {"name": "정장 바지", "slot": "legs", "block": 0.08, "covers": ["thighs", "shins"], "weight": 0.5, "color": "34363e", "rip": true},
	"overallpants": {"name": "정비복 바지", "slot": "legs", "block": 0.16, "covers": ["thighs", "shins"], "weight": 0.9, "color": "36506f", "rip": true, "carry": 1.0},
	"chefpants": {"name": "조리복 바지", "slot": "legs", "block": 0.1, "covers": ["thighs", "shins"], "weight": 0.5, "color": "909090", "rip": true},
	"trackpants": {"name": "운동복 바지", "slot": "legs", "block": 0.08, "covers": ["thighs", "shins"], "weight": 0.4, "color": "24324e", "rip": true, "perks": {"sprint_drain": 0.97}},
	"dressshoes": {"name": "구두", "slot": "feet", "block": 0.2, "covers": ["feet"], "weight": 0.8, "color": "1a1a1c", "perks": {"step_noise": 1.1}, "note": "바닥을 또각거린다"},
	"rubberboots": {"name": "고무장화", "slot": "feet", "block": 0.35, "covers": ["feet", "shins"], "weight": 1.2, "color": "3a6a44", "note": "물이 안 샌다"},
	"fireboots": {"name": "소방 장화", "slot": "feet", "block": 0.5, "covers": ["feet", "shins"], "weight": 1.9, "color": "26262a"},
	"policecap": {"name": "경찰 정모", "slot": "head", "block": 0.08, "covers": ["head"], "weight": 0.15, "color": "222c42"},
	"guardcap": {"name": "경비 모자", "slot": "head", "block": 0.05, "covers": ["head"], "weight": 0.1, "color": "222c42", "rip": true},
	"firehelmet": {"name": "소방 헬멧", "slot": "head", "block": 0.55, "covers": ["head"], "weight": 1.3, "color": "c8352a"},
	"fieldcap": {"name": "전투모", "slot": "head", "block": 0.05, "covers": ["head"], "weight": 0.1, "color": "566044", "rip": true},
	"toque": {"name": "조리모", "slot": "head", "block": 0.03, "covers": ["head"], "weight": 0.1, "color": "f0f0ee", "rip": true},
	"strawhat": {"name": "밀짚모자", "slot": "head", "block": 0.06, "covers": ["head"], "weight": 0.1, "color": "d8b870"},
	"couriercap": {"name": "배송 모자", "slot": "head", "block": 0.05, "covers": ["head"], "weight": 0.1, "color": "4a525c", "rip": true},
	"beanie": {"name": "비니", "slot": "head", "block": 0.06, "covers": ["head"], "weight": 0.1, "color": "2a2a2e", "rip": true, "warm": 0.2},
	"huntcap": {"name": "사냥 모자", "slot": "head", "block": 0.06, "covers": ["head"], "weight": 0.1, "color": "c8622c", "rip": true},
	"hidebag": {"name": "가죽 배낭", "slot": "back", "block": 0.0, "covers": [], "weight": 1.2, "color": "7a5434", "carry": 11.0},
	"schoolbag": {"name": "책가방", "slot": "back", "block": 0.0, "covers": [], "weight": 0.6, "color": "3b5a8a", "carry": 6.0},
	"hikebag": {"name": "등산 가방", "slot": "back", "block": 0.0, "covers": [], "weight": 1.4, "color": "5b6b3a", "carry": 14.0},
	"armybag": {"name": "군용 배낭", "slot": "back", "block": 0.0, "covers": [], "weight": 2.0, "color": "4a5236", "carry": 20.0},
}
const WORN_WEIGHT := 0.4          # 입고 있는 것은 이만큼만 무겁게 느껴져요
const START_CLOTHES: Array[String] = ["jeans", "sneakers"]
## 두 손으로 들어야 하는 무기 (왼손이 비어 있어야 해요)
static var TWO_HANDED: Array = WEAPONS.keys().filter(func(id: String) -> bool: return WEAPONS[id].get("hands", 1) == 2)

## 상인이 파는 장비. rep = 그 거점에서 필요한 평판. 상인 창에서 Q로 열고 번호로 사요 (열 번째는 0번).
const CATALOG: Array[Dictionary] = [
	{"item": "w:knife", "count": 1, "price": 40, "rep": 0},
	{"item": "a:jacket", "count": 1, "price": 90, "rep": 0},
	{"item": "a:helmet", "count": 1, "price": 70, "rep": 10},
	{"item": "ammo:9mm", "count": 6, "price": 36, "rep": 0},
	{"item": "w:pistol", "count": 1, "price": 260, "rep": 30},
	{"item": "ammo:shell", "count": 4, "price": 34, "rep": 30},
	{"item": "a:vest", "count": 1, "price": 220, "rep": 40},
	{"item": "w:shotgun", "count": 1, "price": 380, "rep": 50},
	{"item": "w:rifle", "count": 1, "price": 520, "rep": 70},
	{"item": "ammo:rifle", "count": 5, "price": 45, "rep": 70},
]


## 같은 칸의 것끼리 어느 쪽이 나은지 견주는 값
static func rank(id: String) -> float:
	var a: Dictionary = ARMORS[id]
	return a["block"] * (1.0 + a["covers"].size() * 0.2) * 10.0 + a.get("carry", 0.0)


static func is_gear(item: String) -> bool:
	return item.begins_with("w:") or item.begins_with("a:") or item.begins_with("ammo:") or item.begins_with("mod:")


## 한 종류를 하나씩만 가질 수 있는 물건인지 (무기와 방어구)
static func is_single(item: String) -> bool:
	return item.begins_with("w:") or item.begins_with("a:")


## 물건 하나의 무게 (kg)
static func weight_of(item: String) -> float:
	if item.begins_with("w:"):
		return WEAPONS[item.substr(2)]["weight"]
	if item.begins_with("a:"):
		return ARMORS[item.substr(2)]["weight"]
	if item.begins_with("ammo:"):
		return Arsenal.AMMO[item.substr(5)]["weight"]
	if item.begins_with("mod:"):
		return Arsenal.MODS[item.substr(4)]["weight"]
	if item.begins_with("book:"):
		return Player.ITEM_WEIGHT["manual"]
	return Items.LIST[item]["weight"] if Items.LIST.has(item) else Player.ITEM_WEIGHT[item]


## 화면에 보여줄 이름
static func label(item: String) -> String:
	if item == "money":
		return "돈"
	if item.begins_with("w:"):
		return WEAPONS[item.substr(2)]["name"]
	if item.begins_with("a:"):
		return ARMORS[item.substr(2)]["name"]
	if item.begins_with("ammo:"):
		return Arsenal.AMMO[item.substr(5)]["name"]
	if item.begins_with("mod:"):
		return Arsenal.MODS[item.substr(4)]["name"]
	if item.begins_with("book:"):
		return Books.title(item.substr(5))
	if item.begins_with("pet:"):
		return Animal.KINDS[item.substr(4)]["name"]
	return Items.LIST[item]["name"] if Items.LIST.has(item) else Player.ITEM_NAME.get(item, item)
