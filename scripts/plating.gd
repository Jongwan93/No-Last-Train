class_name Plating
extends RefCounted
## 차에 덧대는 것들: 쇠범퍼, 대못, 쐐기, 철판, 쇠창살, 바퀴 덮개, 지붕 짐대. 재료는 거의 다 버려진 차에서 떼어 내요 (PARTS).
## 자리마다 하나씩이고(앞, 옆, 창, 바퀴, 지붕, 뒤) 저마다 따로 닳아서, 다 닳으면 달리다가 떨어져 나가요.
## 차에는 v.armor = {자리: [이름, 남은 정도]}로 들어 있어요. 볼트로 조이면 빨리 되지만 헐겁고, 용접하면 오래 가요 (bench.gd의 BINDS).
## 그림은 tools/art/armor_parts.gd가 구운 것을 차 위에 그대로 겹쳐요.

const SLOTS := {"front": "앞", "side": "옆구리", "window": "창", "wheel": "바퀴", "roof": "지붕", "back": "뒤"}

## ram = 들이받는 힘, keep = 좀비를 칠 때 남는 속도(적어도), save = 그 자리로 받는 충격을 막는 정도, mass = 느려지는 정도, tough = 얼마나 버티는지, over = 이것이 이미 달려 있으면 cost 대신 add만 들어요
const PIECES := {
	"bumper": {"name": "쇠범퍼", "slot": "front", "icon": "steel", "cost": {"steel": 1, "scrap": 2}, "secs": 10.0, "ram": 0.45, "keep": 0.92, "save": 0.45, "mass": 0.02, "tough": 1.0,
		"note": "앞 범퍼에 철판을 덧댄다. 좀비를 쳐도 차가 덜 상한다"},
	"spikes": {"name": "대못 박은 범퍼", "slot": "front", "icon": "spike", "cost": {"steel": 1, "scrap": 2, "spike": 8}, "over": "bumper", "add": {"spike": 8}, "secs": 10.0, "ram": 0.95, "keep": 0.94, "save": 0.5, "mass": 0.03, "tough": 0.8,
		"note": "철판 범퍼에 대못을 줄줄이 박는다. 들이받는 족족 꿰뚫는다"},
	"plow": {"name": "쐐기 쟁기", "slot": "front", "icon": "steel", "cost": {"steel": 3, "scrap": 4}, "over": "bumper", "add": {"steel": 2, "scrap": 2}, "secs": 14.0, "ram": 0.75, "keep": 0.985, "save": 0.7, "mass": 0.07, "tough": 1.7,
		"note": "뾰족한 철판이 떼를 양옆으로 갈라 낸다. 무겁지만 속도가 거의 안 준다"},
	"sheets": {"name": "옆구리 철판", "slot": "side", "icon": "steel", "cost": {"steel": 2, "scrap": 2}, "secs": 12.0, "save": 0.5, "mass": 0.05, "tough": 1.2,
		"note": "문짝마다 철판을 댄다. 둘러싸여 두들겨 맞아도 오래 버틴다"},
	"spikesheets": {"name": "대못 박은 철판", "slot": "side", "icon": "spike", "cost": {"steel": 2, "scrap": 2, "spike": 10}, "over": "sheets", "add": {"spike": 10}, "secs": 12.0, "save": 0.55, "mass": 0.06, "tough": 1.1,
		"note": "차를 두드리는 놈이 제 손을 꿴다"},
	"bars": {"name": "창문 쇠창살", "slot": "window", "icon": "barbwire", "cost": {"scrap": 5, "wire": 1}, "secs": 9.0, "save": 0.1, "mass": 0.02, "tough": 1.0, "reach": 0.15,
		"note": "유리가 깨져도 팔이 못 들어온다"},
	"slits": {"name": "창문 철판", "slot": "window", "icon": "steel", "cost": {"steel": 2, "scrap": 1}, "secs": 11.0, "save": 0.2, "mass": 0.05, "tough": 1.5, "reach": 0.0,
		"note": "밖을 내다볼 틈만 남긴다. 팔도 눈길도 못 들어온다"},
	"guards": {"name": "바퀴 덮개", "slot": "wheel", "icon": "scrap", "cost": {"steel": 1, "scrap": 2}, "secs": 9.0, "save": 0.05, "mass": 0.02, "tough": 1.4, "tires": 0.35,
		"note": "타이어에 뼈나 유리가 안 박힌다"},
	"blades": {"name": "바퀴 톱날", "slot": "wheel", "icon": "sawblade", "cost": {"sawblade": 2, "scrap": 2}, "secs": 11.0, "save": 0.0, "mass": 0.03, "tough": 0.8, "tires": 0.8,
		"note": "바퀴 옆에 톱날을 단다. 스쳐 지나간 놈까지 다리를 벤다"},
	"rack": {"name": "지붕 짐대", "slot": "roof", "icon": "part", "cost": {"scrap": 6, "wire": 1}, "secs": 9.0, "save": 0.0, "mass": 0.02, "tough": 1.0, "trunk": 60.0,
		"note": "지붕에도 짐을 싣는다"},
	"gunmount": {"name": "기관총 받침", "slot": "roof", "icon": "steel", "cost": {"steel": 2, "scrap": 4, "part": 2}, "secs": 16.0, "save": 0.0, "mass": 0.04, "tough": 2.0,
		"note": "지붕을 둥글게 도려내고 받침을 세운다. 기관총은 따로 얹는다"},
	"autogun": {"name": "자동 터렛", "slot": "roof", "icon": "ammo:556", "cost": {"steel": 2, "part": 6, "wire": 3, "scrap": 3}, "secs": 18.0, "save": 0.0, "mass": 0.04, "tough": 1.8,
		"note": "지붕에서 저 혼자 돌며 달려드는 놈을 쏜다. 5.56mm 탄과 차 배터리를 먹는다. 세워 둔 차도 지킨다"},
	# 두 바퀴 (BIKES)
	"bikeshield": {"name": "앞 방패", "slot": "front", "bike": true, "icon": "steel", "cost": {"steel": 1, "scrap": 2}, "secs": 9.0, "ram": 0.3, "keep": 0.82, "save": 0.5, "mass": 0.03, "tough": 0.9, "hide": 0.25,
		"note": "손잡이 앞에 철판을 세운다. 하나쯤은 치고 지나가도 안 넘어간다"},
	"bikespikes": {"name": "대못 박은 방패", "slot": "front", "bike": true, "icon": "spike", "cost": {"steel": 1, "scrap": 2, "spike": 6}, "over": "bikeshield", "add": {"spike": 6}, "secs": 9.0, "ram": 0.65, "keep": 0.86, "save": 0.5, "mass": 0.04, "tough": 0.85, "hide": 0.25,
		"note": "방패에서 대못이 창처럼 뻗는다"},
	"leggings": {"name": "다리 철판", "slot": "side", "bike": true, "icon": "steel", "cost": {"steel": 2, "scrap": 1}, "secs": 9.0, "save": 0.4, "mass": 0.05, "tough": 1.0, "hide": 0.4,
		"note": "양옆에서 뻗는 손이 다리 대신 쇠를 긁는다"},
	"saddlebag": {"name": "가죽 짐가방", "slot": "back", "bike": true, "icon": "leather", "cost": {"leather": 2, "rope": 1}, "tie": true, "secs": 9.0, "save": 0.0, "mass": 0.02, "tough": 1.0, "trunk": 28.0,
		"note": "뒷바퀴 양옆에 건다. 며칠치 짐이 들어간다"},
}
## 덧댈 수 있는 차. 택시와 경찰차는 승용차와 뼈대가 같아요
const KINDS: Array[String] = ["car", "taxi", "police", "suv", "compact", "sports", "racer", "pickup", "van", "ambulance", "camper", "truck", "dump", "firetruck", "bus", "jeep", "armytruck", "hauler"]
## 두 바퀴. 다는 것이 따로 있어요
const BIKES: Array[String] = ["motorcycle", "scooter"]
const NO_RACK: Array[String] = ["taxi", "police", "dump", "firetruck", "hauler", "sports", "racer"]
## 그림을 겹치는 순서
const ORDER: Array[String] = ["side", "wheel", "window", "roof", "back", "front"]

## 버려진 차에서 떼어 낼 수 있는 것: [할 일, 나오는 것, 시간, 소리, 렌치가 꼭 있어야 하는지]. 저마다 한 번씩만 돼요
const PARTS := {
	"door": ["문짝 떼기", {"steel": 2}, 9.0, "bash", false], "hood": ["보닛 떼기", {"steel": 1}, 7.0, "bash", false],
	"bumper": ["범퍼 뜯기", {"scrap": 3}, 6.0, "bash", false], "springs": ["판스프링 뽑아 대못 만들기", {"spike": 6}, 11.0, "hammer", false],
	"wires": ["배선 걷기", {"wire": 3}, 5.0, "squeak", false], "tires": ["타이어 빼기", {"tire": 1}, 8.0, "squeak", true], "battery": ["배터리 떼기", {"carbattery": 1}, 5.0, "squeak", true],
	"chain": ["짐칸 쇠사슬 풀기", {"chain": 2}, 5.0, "clatter", false],
}
## 불타거나 뒤집힌 차에는 이런 것이 안 남아 있어요
const LOST := {"burnt": ["wires", "tires", "battery", "bumper"], "half": ["battery", "hood", "wires"], "strip": ["tires", "battery", "door", "hood"], "crash": ["bumper"]}


# ---------------------------------------------------------------- 덧대기

static func can(kind: String, piece: String) -> bool:
	if kind in BIKES or PIECES[piece].has("bike"):
		return kind in BIKES and PIECES[piece].has("bike")
	return kind in KINDS and not (piece == "rack" and kind in NO_RACK) and (not piece in ["gunmount", "autogun"] or Roofgun.can(kind))


static func on(v: Vehicle, slot: String) -> String:
	return v.armor[slot][0] if v.armor.has(slot) else ""


## 이 차에 할 수 있는 일들 (bench.gd의 일과 같은 모양)
static func jobs(p: Player, v: Vehicle) -> Array:
	var out: Array = []
	if v == null or not (v.kind in KINDS or v.kind in BIKES):
		return out
	if v.broken():
		return Roofgun.jobs(p, v)
	out.append_array(Roofgun.jobs(p, v))
	out.append_array(Sentry.jobs(p, v))
	for id: String in PIECES:
		var a: Dictionary = PIECES[id]
		var had := on(v, a["slot"])
		if not can(v.kind, id) or had == id:
			continue
		var add: bool = a.get("over", "-") == had
		var why := ""
		if had != "" and not add:
			why = "%s 먼저 떼야 한다" % Items.ko(PIECES[had]["name"], "을를")
		out.append({"name": a["name"], "icon": a["icon"], "cost": a["add"] if add else a["cost"], "binds": [] if a.has("tie") else ["bolt", "weld"], "secs": a["secs"], "sound": "hammer", "loud": 380.0, "note": a["note"], "why": why, "car": v, "piece": id,
			"done": func(b: String) -> void:
				v.armor[a["slot"]] = [id, Bench.BINDS[b]["k"] if b != "" else 1.0]
				v.used = true
				p.gain_tree_xp("engineer", 6.0)
				p.message.emit("%s에 %s 달았다" % [v.label(), Items.ko(a["name"], "을를")])})
	for slot: String in v.armor:
		var id: String = v.armor[slot][0]
		var a: Dictionary = PIECES[id]
		var left: float = v.armor[slot][1]
		if left < 0.6:
			out.append({"name": "%s 손보기" % a["name"], "icon": a["icon"], "cost": {"scrap": 2} if not a.has("tie") else {"rope": 1}, "binds": [] if a.has("tie") else ["bolt", "weld"], "secs": 5.0, "sound": "hammer", "loud": 300.0, "note": "덜렁거리는 것을 다시 붙인다", "car": v, "piece": id,
				"done": func(b: String) -> void:
					if v.armor.has(slot):
						v.armor[slot][1] = maxf(v.armor[slot][1], Bench.BINDS[b]["k"] if b != "" else 1.0)
						p.message.emit("다시 단단히 붙였다")})
		out.append({"name": "%s 떼어 내기" % a["name"], "icon": a["icon"], "cost": {}, "tools": ["pry"], "secs": 7.0, "sound": "clatter", "loud": 200.0, "note": "절반쯤은 다시 쓸 수 있다", "why": "기관총부터 내려야 한다" if id == "gunmount" and not v.mg.is_empty() else "", "car": v, "piece": id, "off": true,
			"done": func(_b: String) -> void:
				if not v.armor.has(slot) or slot == "roof" and not v.mg.is_empty():
					return
				if id == "autogun" and Sentry.rounds(v) > 0:
					p.ammo["556"] = int(p.ammo.get("556", 0)) + Sentry.rounds(v)
				v.armor.erase(slot)
				v.used = true
				for item: String in a["cost"]:
					p.add_item(item, int(a["cost"][item] * (0.5 if left > 0.3 else 0.25) + 0.5))
				p.message.emit("%s 떼었다" % Items.ko(a["name"], "을를"))})
	return out


# ---------------------------------------------------------------- 달릴 때

## 들이받는 힘에 더해지는 것
static func ram(v: Vehicle) -> float:
	return PIECES[v.armor["front"][0]]["ram"] if v.armor.has("front") else 0.0


## 좀비를 하나 칠 때 적어도 남는 속도의 비율
static func keep(v: Vehicle) -> float:
	return PIECES[v.armor["front"][0]]["keep"] if v.armor.has("front") else 0.0


## 무게만큼 느려져요. 큰 차는 덜 느껴요
static func drag(v: Vehicle) -> float:
	var sum := 0.0
	for slot: String in v.armor:
		sum += PIECES[v.armor[slot][0]]["mass"]
	return 1.0 - sum * (0.6 if v.stats()["ram"] >= 1.7 else 1.0)


static func trunk(v: Vehicle) -> float:
	var sum := 0.0
	for slot: String in v.armor:
		sum += PIECES[v.armor[slot][0]].get("trunk", 0.0)
	return sum


## 두 바퀴에 탄 사람 대신 맞아 줄 철판의 자리. 없으면 빈 글자
static func shelter(v: Vehicle) -> String:
	var k := randf()
	for slot: String in ["side", "front"]:
		if v.armor.has(slot):
			k -= float(PIECES[v.armor[slot][0]].get("hide", 0.0))
			if k < 0.0:
				return slot
	return ""


static func tires(v: Vehicle) -> float:
	return PIECES[v.armor["wheel"][0]]["tires"] if v.armor.has("wheel") else 1.0


## 창으로 팔이 들어올 여지: 1 = 맨 유리, 0 = 틈이 없음
static func gap(v: Vehicle) -> float:
	return PIECES[v.armor["window"][0]]["reach"] if v.armor.has("window") else 1.0


## 충격을 막아 주고 그만큼 닳아요. 남는 충격을 돌려줘요. how = front(들이받음), side(좀비가 두드림), 비면 골고루
static func soak(v: Vehicle, amount: float, how: String) -> float:
	if v.armor.is_empty():
		return amount
	var left := amount
	if v.armor.has(how):
		left *= 1.0 - PIECES[v.armor[how][0]]["save"]
		rub(v, how, amount * 0.0022)
	elif how == "":
		for slot: String in v.armor.keys():
			left *= 1.0 - PIECES[v.armor[slot][0]]["save"] * 0.4
			rub(v, slot, amount * 0.0009)
	return left


## 닳아요. 다 닳으면 떨어져 나가서 길에 철판이 남아요
static func rub(v: Vehicle, slot: String, amount: float) -> void:
	if not v.armor.has(slot):
		return
	var a: Dictionary = PIECES[v.armor[slot][0]]
	v.armor[slot][1] -= amount / a["tough"]
	if v.armor[slot][1] > 0.0:
		return
	var shots := Sentry.rounds(v) if v.armor[slot][0] == "autogun" else 0
	v.armor.erase(slot)
	Sfx.play("clatter", v.position, 2.0)
	v.world.make_noise(v.position, 420.0)
	var left := {"scrap": 2}
	if shots > 0:
		left["ammo:556"] = shots
	if slot == "roof" and not v.mg.is_empty():
		left["w:" + v.mg["id"]] = 1           # 얹어 둔 기관총도 함께 떨어져요
		v.mg = {}
	v.world.drop_loot(v.world.cell_of(v.position), v.level, left)
	if v.rider != null:
		v.rider.message.emit("쨍그랑! %s 떨어져 나갔다" % Items.ko(a["name"], "이가"))


## 옆을 스친 좀비의 다리를 톱날이 베어요. 들이받은 것이 아니라 옆으로 비껴 간 놈만
static func slash(v: Vehicle, z: Zombie, fast: float) -> void:
	if z.snag_t > 1.2:
		return                         # 방금 베였어요
	z.snag_t = 2.0
	z.hurt(fast * 0.14, v.position, false)
	z.push(v.position, 18.0, 0.3)
	Sfx.play("squeak", z.position, -4.0)
	rub(v, "wheel", 0.012)


## 차를 두드리는 놈이 대못에 찔려요
static func prick(v: Vehicle) -> void:
	if on(v, "side") != "spikesheets":
		return
	var best: Zombie = null
	var near := v.radius() + 46.0
	for z: Zombie in v.get_tree().get_nodes_in_group("zombies"):
		if z.level == v.level and v.gap_to(z.position) < near:
			near = v.gap_to(z.position)
			best = z
	if best != null:
		best.hurt(14.0, v.position, false)


## 덧댄 그림의 이름들. 뒤에서부터 겹쳐요
static func looks(v: Vehicle, way: int) -> Array[String]:
	var out: Array[String] = []
	var shape := "car" if v.kind in ["taxi", "police"] else v.kind
	var on_it := "_on" if v.rider != null and v.kind in BIKES else ""      # 앉은 사람에게 가리는 데를 뺀 그림
	for slot: String in ORDER:
		if v.armor.has(slot) and not v.armor[slot][0] in ["gunmount", "autogun"]:      # 받침은 총과 함께 돌아서 따로 그려요
			out.append("v_arm_%s_%s%s/%d" % [shape, v.armor[slot][0], on_it, way])
	return out


## 창에 띄울 글: 어디에 무엇이 달려 있고 얼마나 버티겠는지
static func words(v: Vehicle) -> String:
	var out: Array[String] = []
	for slot: String in SLOTS:
		if v.armor.has(slot):
			var k: float = v.armor[slot][1]
			out.append(PIECES[v.armor[slot][0]]["name"] + ("" if k > 0.6 else (" (헐겁다)" if k > 0.25 else " (덜렁거린다)")))
	return ", ".join(out)


## 저장에서. plate = 예전 저장의 덧댄 정도 0 ~ 3
static func load(d: Dictionary, plate: int, kind: String) -> Dictionary:
	var out := {}
	for slot: String in d:
		if SLOTS.has(slot) and PIECES.has(d[slot][0]) and PIECES[d[slot][0]]["slot"] == slot and can(kind, d[slot][0]):
			out[slot] = [String(d[slot][0]), float(d[slot][1])]
			if d[slot].size() > 3:               # 자동 터렛의 남은 탄과 켜짐
				out[slot].append_array([int(d[slot][2]), bool(d[slot][3])])
	if out.is_empty() and plate > 0 and kind in KINDS:
		for i in mini(plate, 3):
			out[["front", "side", "window"][i]] = [["bumper", "sheets", "bars"][i], 1.0]
	return out


# ---------------------------------------------------------------- 버려진 차에서 떼어 내기

## 아직 남아 있는 것들
static func remains(v: Vehicle) -> Array[String]:
	var out: Array[String] = []
	if not v.broken() or not v.stats()["skill"] in ["drive", "bike"]:
		return out
	for id: String in PARTS:
		if v.taken.has(id) or id in LOST.get(v.fate, []):
			continue
		if id in ["door", "hood", "springs", "bumper"] and not v.stats()["cover"] or id == "chain" and not v.kind in ["truck", "dump", "armytruck", "hauler", "pickup"]:
			continue
		if id == "tires" and v.part("tires") < 0.15 or id == "battery" and v.part("battery") < 0.15:
			continue
		out.append(id)
	return out


## 하나를 떼어 내요. 못 하면 까닭을 돌려줘요
static func take(p: Player, v: Vehicle, id: String) -> String:
	var a: Array = PARTS[id]
	var wrench := p.get_item("wrench") > 0
	if a[4] and not wrench:
		return "렌치가 있어야 푼다"
	if not Bench.has_tool(p, "pry"):
		return "지렛대나 렌치 같은 게 있어야 뗀다"
	if p.busy_hands():
		return "손이 비어 있어야 한다"
	var torch := p.get_item("welder") > 0
	p.begin_chore(a[2] * (0.75 if wrench else 1.0) * (0.7 if torch else 1.0) / (1.0 + 0.06 * p.level_of("engineer")), func() -> void:
		if v.taken.has(id) or not is_instance_valid(v):
			return
		v.taken[id] = true
		if id in ["tires", "battery"]:
			v.part(id)                 # 되살리더라도 그 자리는 비어 있어요
			v.cond[id] = 0.0
		v.used = true
		var got: Array[String] = []
		for item: String in a[1]:
			p.add_item(item, a[1][item])
			got.append("%s %d" % [Gear.label(item), a[1][item]])
		p.gain_tree_xp("engineer", 4.0)
		p.world.make_noise(p.position, 420.0 if a[3] in ["bash", "hammer"] else 160.0)
		p.message.emit(", ".join(got))
		if v.fate == "" and v.taken.has("door") and v.taken.has("hood") and v.kind in Aftermath.WRECKS["strip"]:
			v.fate = "strip", a[3])       # 뼈대가 드러나요
	return ""
