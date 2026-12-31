class_name Tailor
extends RefCounted
## 옷 수선과 꾸미기: 해지고 찢어지는 옷, 깁고 덧대기, 물들이기, 자라는 머리와 수염.
## 옷 하나의 상태는 수 하나에 담아요 (p.cloth: 옷 → 수). 온전한 옷은 적지 않아요.
##   성한 정도 0~100  +  128 × 덧댄 것(가리는 곳 순서대로 0~3)  +  2048 × 물감 번호
## 짐칸이나 바닥에 둘 때는 무기의 닳은 정도처럼 "a:옷" 이름으로 wear에 따라가요

const NEW := 100
## 해지는 옷과 그 감. 쇠나 플라스틱으로 된 것은 여기 없어요
const SOFT := {"jacket": "leather", "raincoat": "cloth", "fleece": "cloth", "furcoat": "leather", "furhat": "leather", "scarf": "cloth", "gloves": "leather",
	"jeans": "denim", "cargo": "cloth", "leatherpants": "leather", "moccasins": "leather"}
## 덧대는 감 1 천, 2 데님, 3 가죽: 더 막아 주는 비율, 덜 해지는 비율, 물려도 이빨이 안 닿는 비율, 한 번 기우면 나아지는 양
const PATCH: Array[String] = ["", "p_cloth", "p_denim", "p_leather"]
const GUARD: Array[float] = [0.0, 0.05, 0.12, 0.22]
const SPARE: Array[float] = [0.0, 0.25, 0.45, 0.7]
const BITE: Array[float] = [0.0, 0.1, 0.35, 0.65]
const MEND: Array[int] = [0, 25, 35, 45]
const SCRAPS := {"cloth": ["bandage", "붕대"], "denim": ["denim", "데님 조각"], "leather": ["leather", "가죽"]}
const WHERE := {"head": "머리", "neck": "목", "torso": "몸통", "arms": "소매", "hands": "손등", "thighs": "허벅지", "shins": "무릎", "feet": "발등"}

## 물감. 천에 들일 때와 머리에 들일 때 같이 써요
const DYES: Array[String] = ["", "d_red", "d_yellow", "d_green", "d_blue", "d_black", "d_white"]
const COLORS: Array[Color] = [Color.WHITE, Color("b5483c"), Color("dab24c"), Color("658f56"), Color("4f74b0"), Color("45464e"), Color("f0ebdf")]
const DYEABLE: Array[String] = ["jacket", "raincoat", "fleece", "scarf", "jeans", "cargo", "leatherpants", "sneakers", "schoolbag", "hikebag"]

## 머리와 수염. 날마다 이만큼 자라요
const DAY := 7200.0
const HAIR_DAY := 0.09
const BEARD_DAY := 0.24
const NATURAL: Array[Color] = [Color("4a3426"), Color("2b2523"), Color("6a4a30"), Color("54382a"), Color("3a3230"), Color("8a5c38"), Color("7c3b26")]


static func code(p: Player, id: String) -> int:
	return int(p.cloth.get(id, NEW))


static func hp(c: int) -> int:
	return c & 127


static func patch(c: int, i: int) -> int:
	return c >> (7 + 2 * i) & 3


static func dye(c: int) -> int:
	return c >> 11


static func pack(h: int, a: int, b: int, d: int) -> int:
	return clampi(h, 0, 100) | (a & 3) << 7 | (b & 3) << 9 | d << 11


static func put(p: Player, id: String, c: int) -> void:
	if c == NEW:
		p.cloth.erase(id)
	else:
		p.cloth[id] = c


static func with_hp(c: int, h: int) -> int:
	return c & ~127 | clampi(h, 0, 100)


static func with_patch(c: int, i: int, kind: int) -> int:
	return c & ~(3 << (7 + 2 * i)) | kind << (7 + 2 * i)


static func color(p: Player, id: String) -> Color:
	var d := dye(code(p, id))
	return COLORS[d] if d > 0 else Color(String(Gear.ARMORS[id]["color"]))


## 물들인 색. 안 들였으면 투명한 색
static func tint(p: Player, id: String) -> Color:
	var d := dye(code(p, id))
	return COLORS[d] if d > 0 else Color(0, 0, 0, 0)


static func word(p: Player, id: String) -> String:
	if not SOFT.has(id):
		return ""
	var h := hp(code(p, id))
	return "성하다" if h > 85 else ("조금 해졌다" if h > 55 else ("군데군데 찢어졌다" if h > 20 else "넝마가 다 됐다"))


## 덧댄 것까지 한 줄로
static func note(p: Player, id: String) -> String:
	var out: Array[String] = []
	if SOFT.has(id):
		out.append(word(p, id))
	var c := code(p, id)
	var groups: Array = Gear.ARMORS[id]["covers"]
	for i in mini(2, groups.size()):
		if patch(c, i) > 0:
			out.append("%s에 %s 덧댔다" % [WHERE[groups[i]], Items.ko(Bench.BINDS[PATCH[patch(c, i)]]["name"], "을를")])
	return "   ·   ".join(out)


# ---------------------------------------------------------------- 막아 주고 해지기

## 걸친 것 하나가 그 부위로 흘려보내는 피해 (1이면 하나도 못 막음)
static func through(p: Player, id: String, group: String) -> float:
	var a: Dictionary = Gear.ARMORS[id]
	var i: int = a["covers"].find(group)
	if i < 0:
		return 1.0
	if not SOFT.has(id):
		return 1.0 - float(a["block"])
	var c := code(p, id)
	return (1.0 - float(a["block"]) * (0.3 + 0.7 * hp(c) / 100.0)) * (1.0 - GUARD[patch(c, i) if i < 2 else 0])


## 물렸을 때 덧댄 감이 이빨을 막을 확률
static func guard(p: Player, part: String) -> float:
	var best := 0.0
	for slot: String in p.worn:
		var i: int = Gear.ARMORS[p.worn[slot]]["covers"].find(Body.PARTS[part]["group"])
		if i >= 0 and i < 2 and SOFT.has(p.worn[slot]):
			best = maxf(best, BITE[patch(code(p, p.worn[slot]), i)])
	return best


## 맞은 자리의 옷이 해져요. 심해질 때마다 한마디 해요
static func tear(p: Player, part: String, amount: float, blunt: bool) -> void:
	var group: String = Body.PARTS[part]["group"]
	for slot: String in p.worn:
		var id: String = p.worn[slot]
		if not SOFT.has(id):
			continue
		var i: int = Gear.ARMORS[id]["covers"].find(group)
		if i < 0:
			continue
		var c := code(p, id)
		var was := hp(c)
		var loss := amount * (0.3 if blunt else 0.75) * (1.0 - SPARE[patch(c, i) if i < 2 else 0])
		var now := maxi(0, was - floori(loss) - (1 if randf() < fposmod(loss, 1.0) else 0))
		put(p, id, with_hp(c, now))
		for step: int in [55, 20]:
			if was > step and now <= step:
				p.message.emit("%s %s" % [Items.ko(Gear.ARMORS[id]["name"], "이가"), "찢어졌다. 반짇고리가 있으면 기울 수 있다" if step == 55 else "넝마가 됐다"])


## 찾은 옷은 새것이 아니에요
static func found(p: Player, id: String) -> void:
	if SOFT.has(id):
		put(p, id, randi_range(45, 100))


## 안 입는 옷을 뜯어서 나오는 것 [물건, 수, 이름]
static func scraps(id: String) -> Array:
	var kind: String = SOFT[id]
	return [SCRAPS[kind][0], 1 if id in ["scarf", "gloves", "furhat", "moccasins"] else 2, SCRAPS[kind][1]]


static func strip(p: Player, id: String) -> String:
	if not p.armors.has(id) or p.in_use("a:" + id):
		return "입고 있는 옷은 못 뜯는다"
	if SOFT[id] != "cloth" and not Bench.has_tool(p, "cut"):
		return "질겨서 손으로는 안 뜯긴다. 가위나 칼이 있어야 한다"
	var got := scraps(id)
	p._lose_armor(id)
	p.add_item(got[0], got[1])
	Sfx.play("rustle", p.position)
	return "%s 뜯어서 %s %d개를 얻었다" % [Items.ko(Gear.ARMORS[id]["name"], "을를"), got[2], got[1]]


# ---------------------------------------------------------------- 만들기 창에 나오는 일 (bench.gd)

static func jobs(p: Player) -> Array:
	var out: Array = []
	for id: String in p.armors:
		var name: String = Gear.ARMORS[id]["name"]
		var c := code(p, id)
		if SOFT.has(id):
			if hp(c) < 100:
				out.append({"name": name + " 깁기", "icon": "a:" + id, "cost": {}, "binds": PATCH.slice(1), "tools": ["sew"], "secs": 7.0, "sound": "rustle", "loud": 10.0,
					"note": "%s. 질긴 감으로 기울수록 오래간다" % word(p, id), "done": func(b: String) -> void: mend(p, id, b)})
			var groups: Array = Gear.ARMORS[id]["covers"]
			for i in mini(2, groups.size()):
				if patch(c, i) < 3:
					out.append({"name": "%s %s에 덧대기" % [name, WHERE[groups[i]]], "icon": "a:" + id, "cost": {}, "binds": PATCH.slice(patch(c, i) + 1), "tools": ["sew"], "secs": 11.0, "sound": "rustle", "loud": 10.0,
						"note": "한 겹을 더 댄다. 덜 해지고, 물려도 이빨이 살까지 안 닿을 때가 많다", "done": func(b: String) -> void: sew_on(p, id, i, b)})
		if id in DYEABLE:
			out.append({"name": name + " 물들이기", "icon": "a:" + id, "cost": {"water": 1}, "binds": DYES.slice(1), "secs": 12.0, "sound": "splash", "loud": 20.0,
				"note": "물에 풀어 담갔다가 말린다", "why": "" if not p.in_use("a:" + id) else "벗어야 물들일 수 있다", "done": func(b: String) -> void: colour(p, id, b)})
	return out


static func mend(p: Player, id: String, b: String) -> void:
	var c := code(p, id)
	put(p, id, with_hp(c, hp(c) + MEND[PATCH.find(b)] + 2 * p.level_of("engineer")))
	p.message.emit("%s 기웠다. %s" % [Items.ko(Gear.ARMORS[id]["name"], "을를"), "감쪽같다" if hp(code(p, id)) >= 100 else "아직 해진 데가 남았다"])


static func sew_on(p: Player, id: String, i: int, b: String) -> void:
	put(p, id, with_patch(code(p, id), i, PATCH.find(b)))
	p.message.emit("%s에 %s 덧댔다" % [Gear.ARMORS[id]["name"], Items.ko(Bench.BINDS[b]["name"], "을를")])


static func colour(p: Player, id: String, b: String) -> void:
	put(p, id, code(p, id) & 2047 | DYES.find(b) << 11)
	p.message.emit("%s 물들였다" % Items.ko(Gear.ARMORS[id]["name"], "을를"))


# ---------------------------------------------------------------- 머리와 수염

static func fresh_face(p: Player) -> void:
	p.hair = randf_range(0.8, 1.3) if not p.lady else 2.0
	p.beard = 0.0
	p.hair_dye = 0
	p.hair_own = randi() % NATURAL.size()


static func grow(p: Player, secs: float) -> void:
	p.hair = minf(3.0, p.hair + secs / DAY * HAIR_DAY)
	p.beard = minf(3.0, p.beard + secs / DAY * BEARD_DAY)


## 0 민머리, 1 짧은 머리, 2 귀를 덮는 머리, 3 어깨를 넘는 머리
static func hair_step(p: Player) -> int:
	return 0 if p.hair < 0.3 else (1 if p.hair < 1.7 else (2 if p.hair < 2.5 else 3))


## 몸에 겹쳐 그릴 머리 모양
static func mop(p: Player) -> String:
	match hair_step(p):
		1: return "h_crop" if p.hair < 0.75 else "h_quiff"
		2: return "h_bob" if p.lady else "h_shag"
	return "h_long"


## 0 없음, 1 까칠한 수염, 2 턱수염, 3 가슴까지 내려온 수염
static func beard_step(p: Player) -> int:
	return 0 if p.beard < 0.3 else (1 if p.beard < 1.0 else (2 if p.beard < 2.4 else 3))


static func hair_color(p: Player) -> Color:
	return COLORS[p.hair_dye] if p.hair_dye > 0 else NATURAL[clampi(p.hair_own, 0, NATURAL.size() - 1)]


## 머리와 수염도 겨울에는 조금 따뜻해요
static func shag(p: Player) -> float:
	return 0.04 * maxi(0, hair_step(p) - 1) + 0.04 * maxi(0, beard_step(p) - 1)


## 묶지 않은 긴 머리는 잡혀요. 머리에 뭘 쓰면 괜찮아요
static func grabbed(p: Player, part: String) -> bool:
	return hair_step(p) == 3 and not p.worn.has("head") and Body.PARTS[part]["group"] in ["head", "neck"]


## 얼굴을 비춰 볼 데가 곁에 있는지
static func mirror(p: Player) -> bool:
	var c := p.world.cell_of(p.position)
	for y in range(-2, 3):
		for x in range(-2, 3):
			if p.level == 0 and p.world.furniture.get(c + Vector2i(x, y), {}).get("type", "") in ["sink", "barberchair", "bathtub", "wardrobe"]:
				return true
	return false


## 가위, 면도기, 물감을 쓰거나 이발 의자에 앉으면 뜨는 창
class TrimAsk extends Ask:
	var chair := false            # 이발소에는 가위도 면도날도 있어요
	var dyeing := false

	func _init(p: Player, at_shop := false, colours := false) -> void:
		player = p
		chair = at_shop
		dyeing = colours

	func can(tool: String) -> bool:
		return chair or Bench.has_tool(player, tool)

	func acts() -> Array:
		var h := Tailor.hair_step(player)
		var b := Tailor.beard_step(player)
		var out: Array = []
		if dyeing:
			for i in range(1, Tailor.DYES.size()):
				var id: String = Bench.BINDS[Tailor.DYES[i]]["cost"].keys()[0]
				out.append([Bench.BINDS[Tailor.DYES[i]]["name"], "" if player.get_item(id) > 0 and player.get_item("water") > 0 else "물감과 물이 있어야 한다", colour.bind(i, id)])
			return out
		var cut := "" if can("cut") else "가위나 칼이 있어야 한다"
		var shave := "" if can("shave") else "면도기나 칼이 있어야 한다"
		if h == 3:
			out.append(["귀를 덮는 길이로 자르기", cut, crop.bind(1.75, -1.0)])
		if h >= 2:
			out.append(["짧게 치기", cut, crop.bind(0.9, -1.0)])
		if h >= 1:
			out.append(["머리를 밀기", shave, crop.bind(0.0, -1.0)])
		if b == 3:
			out.append(["수염 다듬기", cut, crop.bind(-1.0, 1.1)])
		if b >= 1:
			out.append(["수염 밀기", shave, crop.bind(-1.0, 0.0)])
		if h >= 1:
			out.append(["물들이기", "", func() -> void: dyeing = true])
		return out

	func text() -> String:
		var lines: Array[String] = ["물들이기" if dyeing else "머리와 수염", "",
			"[ %s, %s ]" % [["민머리", "짧은 머리", "귀를 덮는 머리", "어깨를 넘는 머리"][Tailor.hair_step(player)], ["수염 없음", "까칠한 수염", "덥수룩한 수염", "가슴까지 내려온 수염"][Tailor.beard_step(player)]]]
		var all := acts()
		for i in all.size():
			lines.append("  %d   %s%s" % [i + 1, all[i][0], "" if all[i][1] == "" else "      (%s)" % all[i][1]])
		lines.append_array(["", "거울이 있다" if chair or Tailor.mirror(player) else "비춰 볼 거울이 없다", "E: 물러서기"])
		return "\n".join(lines)

	func alive() -> bool:
		return not player.dead and player.vehicle == null

	func pressed(n: int, _shift: bool) -> String:
		var all := acts()
		if n < 1 or n > all.size():
			return ""
		if all[n - 1][1] != "":
			return all[n - 1][1]
		if player.busy_hands():
			return "손이 비어 있어야 한다"
		all[n - 1][2].call()
		return ""

	func crop(to: float, chin: float) -> void:
		var good := chair or Tailor.mirror(player)
		var p := player
		p.begin_chore(9.0, func() -> void:
			if to >= 0.0:
				p.hair = to
				if to < 0.3:
					p.hair_dye = 0
			if chin >= 0.0:
				p.beard = chin
			p.vit.cheer(12.0 if good else 3.0)
			p.message.emit("거울 속에 아는 얼굴이 돌아왔다" if good else "손끝으로 더듬어 잘랐다. 삐뚤빼뚤하다"), "clack")

	func colour(i: int, id: String) -> void:
		var p := player
		p.begin_chore(12.0, func() -> void:
			if p.get_item(id) <= 0 or p.get_item("water") <= 0 or Tailor.hair_step(p) == 0:
				return
			p.add_item(id, -1)
			p.add_item("water", -1)
			p.hair_dye = i
			p.vit.cheer(10.0)
			p.message.emit("머리를 헹궜다. 딴사람 같다"), "splash")
