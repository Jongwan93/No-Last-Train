class_name Gear
extends RefCounted
## 무기, 방어구, 탄약의 수치표. 숫자를 바꾸려면 여기만 고치면 돼요.
## 물건 이름 규칙: 무기는 "w:이름", 방어구는 "a:이름", 탄약은 "ammo:이름"

## 근접 무기: damage 피해, cooldown 다시 휘두를 수 있을 때까지(초), stamina 드는 스태미나,
##   reach 닿는 거리, noise 맞혔을 때 소리, durability 몇 번 맞히면 부서지는지 (0 = 안 부서짐)
## 총: range 사거리, mag 탄창, ammo 쓰는 탄약, pellets 한 번에 나가는 탄 수, spread 퍼지는 각도(라디안),
##   pierce 한 발이 꿰뚫는 수, reload 재장전 시간(초)
const WEAPONS := {
	"fists": {"name": "맨손", "gun": false, "damage": 12.0, "cooldown": 0.4, "stamina": 6.0, "reach": 36.0, "noise": 40.0, "durability": 0, "weight": 0.0},
	"knife": {"name": "식칼", "gun": false, "damage": 28.0, "cooldown": 0.3, "stamina": 6.0, "reach": 38.0, "noise": 60.0, "durability": 80, "weight": 0.3},
	"club": {"name": "나무 몽둥이", "gun": false, "damage": 34.0, "cooldown": 0.45, "stamina": 9.0, "reach": 46.0, "noise": 120.0, "durability": 60, "weight": 1.2},
	"pipe": {"name": "쇠파이프", "gun": false, "damage": 50.0, "cooldown": 0.5, "stamina": 10.0, "reach": 48.0, "noise": 130.0, "durability": 120, "weight": 1.8},
	"hatchet": {"name": "손도끼", "gun": false, "damage": 65.0, "cooldown": 0.6, "stamina": 13.0, "reach": 44.0, "noise": 120.0, "durability": 100, "weight": 1.1},
	"pistol": {"name": "권총", "gun": true, "durability": 0, "damage": 70.0, "cooldown": 0.45, "range": 430.0, "noise": 520.0, "mag": 12, "ammo": "9mm", "pellets": 1, "spread": 0.03, "pierce": 1, "reload": 1.4, "weight": 1.0},
	"shotgun": {"name": "산탄총", "gun": true, "durability": 0, "damage": 42.0, "cooldown": 1.0, "range": 250.0, "noise": 700.0, "mag": 2, "ammo": "shell", "pellets": 6, "spread": 0.22, "pierce": 1, "reload": 2.2, "weight": 3.2},
	"rifle": {"name": "소총", "gun": true, "durability": 0, "damage": 140.0, "cooldown": 1.2, "range": 640.0, "noise": 820.0, "mag": 5, "ammo": "rifle", "pellets": 1, "spread": 0.01, "pierce": 2, "reload": 2.4, "weight": 3.8},
}

## block = 막아주는 피해 비율. 몸에 하나, 머리에 하나 입을 수 있어요.
const ARMORS := {
	"jacket": {"name": "가죽 재킷", "slot": "body", "block": 0.2, "weight": 2.0},
	"vest": {"name": "방검복", "slot": "body", "block": 0.35, "weight": 4.0},
	"riot": {"name": "진압 방호복", "slot": "body", "block": 0.5, "weight": 8.0},
	"helmet": {"name": "오토바이 헬멧", "slot": "head", "block": 0.1, "weight": 1.2},
}

const AMMO_NAMES := {"9mm": "9mm 탄", "shell": "산탄", "rifle": "소총탄"}
const AMMO_WEIGHT := 0.02

## 상인이 파는 장비. rep = 그 거점에서 필요한 평판. 상인 창에서 E로 열고 번호로 사요 (열 번째는 0번).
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


static func is_gear(item: String) -> bool:
	return item.begins_with("w:") or item.begins_with("a:") or item.begins_with("ammo:")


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
		return AMMO_WEIGHT
	if item.begins_with("book:"):
		return Player.ITEM_WEIGHT["manual"]
	return Player.ITEM_WEIGHT[item]


## 화면에 보여줄 이름
static func label(item: String) -> String:
	if item.begins_with("w:"):
		return WEAPONS[item.substr(2)]["name"]
	if item.begins_with("a:"):
		return ARMORS[item.substr(2)]["name"]
	if item.begins_with("ammo:"):
		return AMMO_NAMES[item.substr(5)]
	if item.begins_with("book:"):
		return Books.title(item.substr(5))
	return Player.ITEM_NAME.get(item, item)
