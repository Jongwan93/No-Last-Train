class_name Gear
extends RefCounted
## 무기, 방어구, 탄약의 수치표. 숫자를 바꾸려면 여기만 고치면 돼요.
## 물건 이름 규칙: 무기는 "w:이름", 방어구는 "a:이름", 탄약은 "ammo:이름"

## 근접 무기: damage 피해, cooldown 다시 휘두를 수 있을 때까지(초), stamina 드는 스태미나,
##   reach 닿는 거리, noise 맞혔을 때 소리, durability 몇 번 맞히면 부서지는지 (0 = 안 부서짐).
##   모두 앞쪽에서 닿는 적을 한꺼번에 때려요
## 총은 arsenal.gd의 표에 있고, WEAPONS에 합쳐져요
const MELEE := {
	"fists": {"name": "맨손", "gun": false, "damage": 12.0, "cooldown": 0.4, "stamina": 6.0, "reach": 36.0, "noise": 40.0, "durability": 0, "weight": 0.0},
	"knife": {"name": "식칼", "gun": false, "damage": 28.0, "cooldown": 0.3, "stamina": 6.0, "reach": 38.0, "noise": 60.0, "durability": 80, "weight": 0.3},
	"club": {"name": "나무 몽둥이", "gun": false, "damage": 34.0, "cooldown": 0.45, "stamina": 9.0, "reach": 46.0, "noise": 120.0, "durability": 60, "weight": 1.2},
	"pipe": {"name": "쇠파이프", "gun": false, "damage": 50.0, "cooldown": 0.5, "stamina": 10.0, "reach": 48.0, "noise": 130.0, "durability": 120, "weight": 1.8},
	"crowbar": {"name": "쇠지렛대", "gun": false, "held": "pipe", "damage": 46.0, "cooldown": 0.52, "stamina": 10.0, "reach": 47.0, "noise": 130.0, "durability": 220, "weight": 2.0},
	"hatchet": {"name": "손도끼", "gun": false, "damage": 65.0, "cooldown": 0.6, "stamina": 13.0, "reach": 44.0, "noise": 120.0, "durability": 100, "weight": 1.1},
	# 고철로 지은 것들
	"nailbat": {"name": "못 박은 몽둥이", "gun": false, "held": "club", "damage": 48.0, "cooldown": 0.47, "stamina": 9.5, "reach": 46.0, "noise": 130.0, "durability": 70, "weight": 1.5},
	"spear": {"name": "식칼 창", "gun": false, "held": "pipe", "damage": 44.0, "cooldown": 0.55, "stamina": 9.0, "reach": 70.0, "noise": 70.0, "durability": 55, "weight": 1.4},
	"scrapblade": {"name": "고철 칼", "gun": false, "held": "pipe", "damage": 58.0, "cooldown": 0.46, "stamina": 10.0, "reach": 48.0, "noise": 90.0, "durability": 90, "weight": 1.5},
	"maul": {"name": "엔진 망치", "gun": false, "held": "hatchet", "damage": 96.0, "cooldown": 0.85, "stamina": 18.0, "reach": 50.0, "noise": 190.0, "durability": 140, "weight": 4.2},
}

## 모든 무기: 근접 무기와 총
static var WEAPONS: Dictionary = _all_weapons()

static func _all_weapons() -> Dictionary:
	var out := MELEE.duplicate(true)
	out.merge(Arsenal.build())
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
	"raincoat": {"name": "비옷", "slot": "body", "block": 0.08, "covers": ["torso", "arms"], "weight": 0.5, "color": "c9a43a", "perks": {"soak": 0.2}, "note": "비를 거의 안 맞아요"},
	"fleece": {"name": "양털 외투", "slot": "body", "block": 0.3, "covers": ["torso", "arms"], "weight": 1.6, "color": "d8cdb4", "note": "겨울에 덜 지쳐요"},
	"vest": {"name": "방검복", "slot": "body", "block": 0.55, "covers": ["torso"], "weight": 4.0, "color": "2f3540"},
	"riot": {"name": "진압 방호복", "slot": "body", "block": 0.65, "covers": ["torso", "arms"], "weight": 8.0, "color": "22252b"},
	"tirevest": {"name": "타이어 갑옷", "slot": "body", "block": 0.45, "covers": ["torso", "arms"], "weight": 4.6, "color": "1f2023", "perks": {"sprint_drain": 1.1}, "note": "이빨이 안 들어가요. 뛰면 숨차요"},
	"platevest": {"name": "표지판 흉갑", "slot": "body", "block": 0.62, "covers": ["torso"], "weight": 6.5, "color": "3f7a55", "perks": {"step_noise": 1.15}, "note": "걸을 때 덜컹거려요"},
	"potlid": {"name": "용접 투구", "slot": "head", "block": 0.66, "covers": ["head", "neck"], "weight": 2.2, "color": "8a8f94", "perks": {"gun_spread": 1.15}, "note": "앞이 좁게 보여요"},
	"chainneck": {"name": "사슬 목가리개", "slot": "neck", "block": 0.6, "covers": ["neck"], "weight": 0.9, "color": "9aa0a6"},
	"tapeglove": {"name": "테이프 감은 장갑", "slot": "hands", "block": 0.6, "covers": ["hands"], "weight": 0.35, "color": "a8a49a"},
	"helmet": {"name": "오토바이 헬멧", "slot": "head", "block": 0.6, "covers": ["head"], "weight": 1.2, "color": "b0413a"},
	"hardhat": {"name": "안전모", "slot": "head", "block": 0.4, "covers": ["head"], "weight": 0.5, "color": "e0b840"},
	"armyhelmet": {"name": "방탄모", "slot": "head", "block": 0.75, "covers": ["head"], "weight": 1.4, "color": "4a5236"},
	"glasses": {"name": "안경", "slot": "eyes", "block": 0.0, "covers": [], "weight": 0.05, "color": "2b2d30", "perks": {"gun_spread": 0.9}, "note": "멀리까지 또렷해요"},
	"goggles": {"name": "고글", "slot": "eyes", "block": 0.15, "covers": ["head"], "weight": 0.2, "color": "4f8fc9"},
	"dustmask": {"name": "방진 마스크", "slot": "mask", "block": 0.05, "covers": ["head"], "weight": 0.05, "color": "dfe3e4"},
	"gasmask": {"name": "방독면", "slot": "mask", "block": 0.25, "covers": ["head"], "weight": 0.8, "color": "2f3330", "perks": {"sprint_drain": 1.15}, "note": "숨이 조금 차요"},
	"scarf": {"name": "목도리", "slot": "neck", "block": 0.3, "covers": ["neck"], "weight": 0.2, "color": "a23b3b", "rip": true, "note": "겨울에 덜 지쳐요"},
	"pads": {"name": "어깨 보호대", "slot": "shoulder", "block": 0.35, "covers": ["arms"], "weight": 1.2, "color": "33363a"},
	"ironpads": {"name": "철판 어깨갑옷", "slot": "shoulder", "block": 0.55, "covers": ["arms", "neck"], "weight": 3.0, "color": "7d848a", "perks": {"step_noise": 1.1}, "note": "걸을 때 철컥거려요"},
	"gloves": {"name": "가죽 장갑", "slot": "hands", "block": 0.45, "covers": ["hands"], "weight": 0.2, "color": "4a3824"},
	"watch": {"name": "손목시계", "slot": "wrist", "block": 0.0, "covers": [], "weight": 0.05, "color": "1c1d20", "note": "날짜와 시각을 볼 수 있어요"},
	"jeans": {"name": "청바지", "slot": "legs", "block": 0.15, "covers": ["thighs", "shins"], "weight": 0.7, "color": "2f3b52", "rip": true},
	"cargo": {"name": "작업 바지", "slot": "legs", "block": 0.2, "covers": ["thighs", "shins"], "weight": 0.9, "color": "5a5640", "carry": 2.0, "rip": true},
	"leatherpants": {"name": "가죽 바지", "slot": "legs", "block": 0.35, "covers": ["thighs", "shins"], "weight": 1.6, "color": "2a2320"},
	"shinguard": {"name": "정강이 보호대", "slot": "shin", "block": 0.4, "covers": ["shins"], "weight": 0.8, "color": "3f4a55"},
	"ironshin": {"name": "철판 정강이갑옷", "slot": "shin", "block": 0.65, "covers": ["shins"], "weight": 2.4, "color": "7d848a", "perks": {"step_noise": 1.1}, "note": "걸을 때 철컥거려요"},
	"sneakers": {"name": "운동화", "slot": "feet", "block": 0.1, "covers": ["feet"], "weight": 0.6, "color": "c9ccd0", "perks": {"step_noise": 0.9}, "note": "발소리가 작아요"},
	"workboots": {"name": "안전화", "slot": "feet", "block": 0.45, "covers": ["feet"], "weight": 1.4, "color": "7a5230"},
	"armyboots": {"name": "군화", "slot": "feet", "block": 0.5, "covers": ["feet", "shins"], "weight": 1.6, "color": "1b1b1f"},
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
