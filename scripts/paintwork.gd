class_name Paintwork
extends RefCounted
## 차 칠하기: 스프레이로 차체를 다른 색으로 덮고, 그 위에 줄이나 불길, 상어 이빨, 얼룩, 들꽃을 그려요.
## 차에는 v.paint = 칠한 색(COLORS의 이름, 빈 글자 = 공장에서 나온 색), v.art = 무늬, v.ink = 줄무늬의 색으로 들어 있어요.
## 무늬 그림은 tools/art/armor_parts.gd의 PATTERNS를 차마다 32방향으로 구운 것이고, 차체의 칠 위에만 얹혀요.

const COLORS := {"s_red": Color("b9302a"), "s_orange": Color("dd7426"), "s_yellow": Color("e6b92f"), "s_green": Color("4c7d4a"), "s_blue": Color("2f5fae"), "s_pink": Color("dd8fa6"), "s_black": Color("26272b"), "s_white": Color("eceae4")}

## 공장에서 나온 색
const FACTORY: Array[Color] = [Color("e9eaea"), Color("2a2c30"), Color("b4b8bc"), Color("6b7076"), Color("e9eaea"), Color("26426e"), Color("a22a2c"), Color("3a6fae"), Color("2a2c30"), Color("44604e"), Color("c4b59a"), Color("8fb0c0")]
## 이런 차는 어울리는 색이 따로 있어요
const OWN := {
	"sports": [Color("d8342a"), Color("f0b01e"), Color("2b2d31"), Color("e9eaea"), Color("2f6fd0"), Color("e8641e")],
	"racer": [Color("d8342a"), Color("2f5fc0"), Color("f0b01e"), Color("2b2d31"), Color("2c8a4a"), Color("e8641e"), Color("7a3aa0"), Color("e9eaea")],
	"formula": [Color("c8242a"), Color("1f8a8a"), Color("e8781e"), Color("26345e"), Color("e9eaea"), Color("2c7a4a"), Color("f0c23c")],
	"dump": [Color("e2a02a"), Color("e2a02a"), Color("d86a24"), Color("5a7f9a")],
	"truck": [Color("3a6fae"), Color("e9eaea"), Color("4a8f6a"), Color("a22a2c")],
	"bus": [Color("2f6fc0"), Color("3f9a55"), Color("c8392e")],
	"camper": [Color("4a86a8"), Color("8a6a4a"), Color("6a8f5a")],
	"scooter": [Color("7fbfae"), Color("e9eaea"), Color("d8a23a"), Color("c8392e"), Color("2b2d31")],
	"motorcycle": [Color("c8302a"), Color("2b2d31"), Color("2f5fb0"), Color("3f8a4a"), Color("d87a1e")],
	"bicycle": [Color("3a7fb8"), Color("c8392e"), Color("2b2d31"), Color("4f9a6a")],
}
## 색을 곱하는 자리가 없이 정해진 색으로 구운 차. 덮어 칠하는 그림(_solid)을 한 겹 더 얹어요
const FIXED: Array[String] = ["taxi", "police", "ambulance", "firetruck", "jeep", "armytruck", "hauler", "camper", "truck", "bus"]
## 무늬를 그릴 만큼 몸이 큰 차
const BODIES: Array[String] = ["car", "taxi", "police", "suv", "compact", "sports", "racer", "pickup", "van", "ambulance", "camper", "truck", "dump", "firetruck", "bus", "jeep", "armytruck", "hauler"]
const SMALL: Array[String] = ["motorcycle", "scooter", "bicycle"]
const BIG: Array[String] = ["truck", "dump", "firetruck", "bus", "armytruck", "hauler", "camper", "ambulance"]

## 무늬: [이름, 드는 것, 시간, 설명]. 줄무늬만 색을 골라요
const ARTS := {
	"stripe": ["두 줄 긋기", {"ducttape": 1}, 14.0, "테이프를 대고 보닛부터 트렁크까지 줄을 긋는다"],
	"flames": ["불길 그리기", {"sprayred": 1, "sprayyellow": 1}, 22.0, "앞에서부터 불길이 뒤로 날린다. 더 빨라지지는 않는다"],
	"shark": ["상어 이빨 그리기", {"spraywhite": 1, "sprayred": 1, "sprayblack": 1}, 24.0, "앞 범퍼에 입을 벌려 놓는다. 어차피 물 놈은 정해져 있다"],
	"camo": ["얼룩무늬 칠하기", {"spraygreen": 2, "sprayblack": 1, "sprayyellow": 1}, 26.0, "풀숲에 세워 두면 제법 섞인다"],
	"daisy": ["들꽃 그리기", {"spraywhite": 1, "spraypink": 1, "sprayyellow": 1}, 22.0, "이런 세상에 꽃이라니. 그래서 그린다"],
}


static func can(v: Vehicle) -> bool:
	return v.kind in BODIES or v.kind in SMALL


## 차체의 색 (부서진 차는 iso_view.gd가 더 어둡게 해요)
static func color(v: Vehicle) -> Color:
	if COLORS.has(v.paint):
		return COLORS[v.paint]
	var all: Array = OWN.get(v.kind, FACTORY)
	return all[v.tint % all.size()]


## 차 위에 겹칠 칠과 무늬 [그림, 색]들
static func looks(v: Vehicle, way: int) -> Array:
	var out: Array = []
	if v.fate != "" and v.broken() or not v.kind in BODIES:
		return out
	if v.paint != "" and v.kind in FIXED:
		out.append(["v_arm_%s_solid/%d" % [v.kind, way], COLORS[v.paint]])
	if v.art != "":
		out.append(["v_arm_%s_%s/%d" % [v.kind, v.art, way], COLORS.get(v.ink, Color.WHITE) if v.art == "stripe" else Color.WHITE])
	return out


## 전체를 칠하는 데 드는 통의 수
static func cans(v: Vehicle) -> int:
	return 1 if v.kind in SMALL else (4 if v.kind in BIG else 3)


## 이 차에 할 수 있는 칠 (bench.gd의 일과 같은 모양)
static func jobs(p: Player, v: Vehicle) -> Array:
	var out: Array = []
	if v == null or not can(v) or v.broken():
		return out
	var why := ""
	if p.world.rain > 0.15 and p.world.roof_of(p.world.cell_of(v.position)) == 0:
		why = "젖은 차에는 칠이 안 먹는다"
	var binds := COLORS.keys()
	out.append({"name": "차 전체 칠하기", "icon": "sprayred", "cost": {}, "binds": binds.filter(func(b: String) -> bool: return b != v.paint or v.art != ""), "times": cans(v), "secs": 12.0 + 5.0 * cans(v), "sound": "spray", "loud": 90.0,
		"note": "먼저 그린 무늬도 덮인다. 냄새가 독하다", "why": why, "car": v, "piece": "", "coat": "all", "done": func(b: String) -> void:
			v.paint = b
			v.art = ""
			_done(p, v, "%s 새로 칠했다" % Items.ko(v.label(), "을를"))})
	if v.kind in BODIES:
		for id: String in ARTS:
			var a: Array = ARTS[id]
			if v.art == id and id != "stripe":
				continue
			var job := {"name": a[0], "icon": "spraywhite", "cost": a[1], "secs": a[2], "sound": "spray", "loud": 70.0, "note": a[3], "why": why, "car": v, "piece": "", "coat": id, "done": func(b: String) -> void:
				v.art = id
				v.ink = b
				_done(p, v, "%s에 그림이 생겼다" % v.label())}
			if id == "stripe":
				job["binds"] = binds
			out.append(job)
		if v.art != "":
			out.append({"name": "무늬 지우기", "icon": "bandage", "cost": {"bandage": 1, "soju": 1}, "secs": 10.0, "sound": "rustle", "note": "천에 소주를 적셔 문지른다. 밑칠은 남는다", "car": v, "piece": "", "coat": "off",
				"done": func(_b: String) -> void:
					v.art = ""
					v.used = true
					p.message.emit("무늬를 닦아 냈다")})
	return out


static func _done(p: Player, v: Vehicle, said: String) -> void:
	v.used = true
	p.vit.cheer(7.0)
	p.message.emit(said)
	p.gain_tree_xp("engineer", 3.0)


## 창에서 미리 볼 때: 이 일을 하고 나면 [칠, 무늬, 줄 색]
static func preview(v: Vehicle, coat: String, bind: String) -> Array:
	match coat:
		"all": return [bind, "", ""]
		"off": return [v.paint, "", ""]
		"": return [v.paint, v.art, v.ink]
	return [v.paint, coat, bind]
