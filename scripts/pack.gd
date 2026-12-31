class_name Pack
extends RefCounted
## 칸을 차지하는 가방. 물건마다 자리를 차지하는 모양이 있고, 저절로 차곡차곡 쌓여요.
## 자리가 모자라면 더 주울 수 없고, 억지로 안고 있으면(만들거나 받은 것) 두 팔이 차서 달리지 못해요.

const WIDE := 10
const POCKETS := 5                # 가방이 없을 때의 줄 수 (주머니와 허리춤)
const ROW_KG := 3.5               # 가방이 더해 주는 무게 이만큼마다 한 줄

## 물건: [가로, 세로, 한 자리에 겹치는 수]
const SIZES := {
	"plank": [1, 1, 2], "log": [2, 1, 1], "scrap": [2, 1, 1], "part": [1, 1, 4], "food": [1, 1, 2], "bandage": [1, 1, 5], "trap": [2, 1, 1], "fuel": [2, 2, 1],
	"feed": [2, 1, 2], "wool": [2, 1, 2],
	"tire": [3, 3, 1], "carbattery": [2, 2, 1], "rod": [1, 1, 1], "saw": [2, 1, 1], "burner": [2, 1, 1], "boombox": [3, 2, 1], "guitar": [2, 2, 1], "extinguisher": [2, 3, 1],
	"lp_a": [2, 2, 4], "lp_b": [2, 2, 4], "lp_c": [2, 2, 4], "lp_d": [2, 2, 4], "noisemaker": [2, 1, 1], "peg": [2, 1, 1],
	"sprayred": [1, 1, 2], "sprayorange": [1, 1, 2], "sprayyellow": [1, 1, 2], "spraygreen": [1, 1, 2], "sprayblue": [1, 1, 2], "spraypink": [1, 1, 2], "sprayblack": [1, 1, 2], "spraywhite": [1, 1, 2],
	"nails": [1, 1, 60], "casing": [1, 1, 60], "weldrod": [1, 1, 20], "spike": [1, 1, 8], "steel": [2, 2, 1], "welder": [2, 2, 1], "press": [2, 1, 1], "chain": [1, 1, 2], "tent": [3, 2, 1], "rawhide": [2, 1, 2], "pelt": [2, 1, 2], "barbwire": [1, 1, 2], "wrench": [1, 1, 1], "w:riotshield": [2, 3, 1],
}
const SLOT := {"body": [3, 2], "head": [2, 2], "back": [3, 2], "feet": [2, 1], "legs": [2, 2], "shoulder": [2, 1], "shin": [2, 1]}

static var wood := 1              # 통나무와 판자가 한 자리에 몇 배로 쌓이는지 (기술 "어깨에 메기")

var p: Player
var slots: Array = []             # [[물건, 수, Rect2i]]
var deep := 0                     # 쓰는 줄 수
var spill := 0                    # 가방 밖으로 삐져나온 칸 수
var _key := 0


static func size_of(item: String) -> Array:
	if item in ["plank", "log"]:
		return [SIZES[item][0], SIZES[item][1], SIZES[item][2] * wood]
	if SIZES.has(item):
		return SIZES[item]
	if item.begins_with("w:"):
		return [2, 1, 1] if Gear.WEAPONS[item.substr(2)]["gun"] else [1, 1, 1]      # 총만 두 칸
	if item.begins_with("a:"):
		return SLOT.get(Gear.ARMORS[item.substr(2)]["slot"], [1, 1]) + [1]
	if item.begins_with("ammo:"):
		return [1, 1, maxi(3, int(1.2 / maxf(0.004, Gear.weight_of(item))))]
	if item.begins_with("mod:"):
		return [1, 1, 1]
	var kg := Gear.weight_of(item)
	return [1, 1, 10 if kg <= 0.06 else (6 if kg <= 0.12 else (4 if kg <= 0.2 else (3 if kg <= 0.35 else 2)))]


func rows() -> int:
	var kg := 0.0
	for slot: String in p.worn:
		kg += float(Gear.ARMORS[p.worn[slot]].get("carry", 0.0))
	return POCKETS + ceili(kg / ROW_KG)


## 가방에 든 것 전부 (걸치거나 손에 든 것은 빼요)
func contents() -> Dictionary:
	var out := {}
	for id: String in p.weapons:
		if id != "fists" and not p.in_use("w:" + id):
			out["w:" + id] = 1
	for id: String in p.armors:
		if not p.in_use("a:" + id):
			out["a:" + id] = 1
	for id: String in p.ammo:
		out["ammo:" + id] = p.ammo[id]
	for id: String in p.mods:
		out["mod:" + id] = p.mods[id]
	for id: String in p.manuals:
		out["book:" + id] = p.manuals[id]
	for id: String in ["food", "bandage", "trap", "fuel", "feed", "plank", "scrap", "part", "wool"]:
		out[id] = p.get_item(id)
	out.merge(p.stuff)
	return out


## 큰 것부터 빈자리에 채워요. [자리들, 쓴 줄 수]
static func arrange(items: Dictionary, limit: int = 999) -> Array:
	var stacks: Array = []
	for item: String in items:
		var s := size_of(item)
		var left: int = items[item]
		while left > 0:
			stacks.append([item, mini(left, s[2]), s[0], s[1]])
			left -= s[2]
	stacks.sort_custom(func(a: Array, b: Array) -> bool:
		var x: int = a[2] * a[3]
		var y: int = b[2] * b[3]
		return x > y if x != y else (a[0] < b[0] if a[0] != b[0] else a[1] > b[1]))
	var lines: Array[int] = []       # 줄마다 찬 칸을 비트로
	var out: Array = []
	var open := 0                    # 여기보다 위의 줄은 다 찼어요
	for s: Array in stacks:
		var w: int = s[2]
		var h: int = s[3]
		var mask := (1 << w) - 1
		var y := open
		var x := -1
		while x < 0:
			while lines.size() < y + h:
				lines.append(0)
			var used := 0
			for k in h:
				used |= lines[y + k]
			for i in WIDE - w + 1:
				if used & (mask << i) == 0:
					x = i
					break
			if x < 0:
				y += 1
		if y + h > limit:
			return []
		for k in h:
			lines[y + k] |= mask << x
		while open < lines.size() and lines[open] == (1 << WIDE) - 1:
			open += 1
		out.append([s[0], s[1], Rect2i(x, y, w, h)])
	return [out, lines.size()]


## 바뀐 것이 있을 때만 다시 쌓아요
func refresh() -> void:
	var now := hash([p.weapons.keys(), p.armors.keys(), p.ammo, p.mods, p.manuals, p.stuff, p.worn, p.equipped, p.off_hand,
		p.food, p.bandages, p.traps, p.fuel, p.feeds, p.planks, p.scrap, p.parts, p.wool, wood])
	if now == _key:
		return
	_key = now
	var got := arrange(contents())
	slots = got[0]
	deep = got[1]
	spill = 0
	var top := rows()
	for s: Array in slots:
		var r: Rect2i = s[2]
		spill += r.size.x * maxi(0, r.end.y - maxi(top, r.position.y))


## 이 물건이 몇 개까지 더 들어가는지
func fits(item: String, n: int) -> int:
	if item == "money":
		return n
	refresh()
	if spill > 0:
		return 0
	var all := contents()
	var had: int = all.get(item, 0)
	# 이미 있는 묶음의 빈자리에 다 들어가면 셈할 것도 없어요.
	var many: int = size_of(item)[2]
	if had % many > 0 and n <= many - had % many:
		return n
	for k in range(n, 0, -1):
		all[item] = had + k
		if not arrange(all, rows()).is_empty():
			return k
	return 0
