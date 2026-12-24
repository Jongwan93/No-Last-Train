class_name Body
extends RefCounted
## 몸의 부위와 상처. 신체 상태 창(body_panel.gd)과 플레이어의 다치고 낫는 규칙이 이 표를 같이 써요.
## chance = 맞을 확률의 무게, group = 옷과 방어구가 가려 주는 묶음 (gear.gd의 covers)

const PARTS := {
	"head": {"name": "머리", "group": "head", "chance": 6},
	"neck": {"name": "목", "group": "neck", "chance": 4},
	"chest": {"name": "가슴", "group": "torso", "chance": 14},
	"belly": {"name": "배", "group": "torso", "chance": 12},
	"l_arm": {"name": "왼팔", "group": "arms", "chance": 13},
	"r_arm": {"name": "오른팔", "group": "arms", "chance": 13},
	"l_hand": {"name": "왼손", "group": "hands", "chance": 7},
	"r_hand": {"name": "오른손", "group": "hands", "chance": 7},
	"l_thigh": {"name": "왼쪽 허벅지", "group": "thighs", "chance": 7},
	"r_thigh": {"name": "오른쪽 허벅지", "group": "thighs", "chance": 7},
	"l_shin": {"name": "왼쪽 정강이", "group": "shins", "chance": 5},
	"r_shin": {"name": "오른쪽 정강이", "group": "shins", "chance": 5},
	"l_foot": {"name": "왼발", "group": "feet", "chance": 2},
	"r_foot": {"name": "오른발", "group": "feet", "chance": 2},
}
const ARMS: Array[String] = ["l_arm", "r_arm", "l_hand", "r_hand"]
const LEGS: Array[String] = ["l_thigh", "r_thigh", "l_shin", "r_shin", "l_foot", "r_foot"]

## 상처 종류. bleed = 처음에 1초마다 빠지는 체력
const WOUNDS := {
	"bruise": {"name": "멍", "bleed": 0.0},
	"scratch": {"name": "긁힌 상처", "bleed": 0.05},
	"cut": {"name": "찢어진 상처", "bleed": 0.22},
	"deep": {"name": "깊은 상처", "bleed": 0.45},
}
const BLEED_STOP := 0.0012        # 피는 저절로도 조금씩 멎어요 (1초마다 줄어드는 양)
const HEAL := 0.03                # 상처가 1초마다 아무는 양 (크기는 0~100)
const HEAL_BANDAGED := 0.09


static func random_part() -> String:
	var total := 0
	for id: String in PARTS:
		total += PARTS[id]["chance"]
	var r := randi() % total
	for id: String in PARTS:
		r -= PARTS[id]["chance"]
		if r < 0:
			return id
	return "chest"


## 피해 크기로 상처 종류를 정해요. blunt = 부딪히거나 떨어져서 다쳤는지
static func kind_of(amount: float, blunt: bool) -> String:
	if blunt:
		return "bruise" if amount < 25.0 else "deep"
	return "scratch" if amount < 9.0 else ("cut" if amount < 20.0 else "deep")


const _RANK: Array[String] = ["bruise", "scratch", "cut", "deep"]


static func worse(a: String, b: String) -> String:
	return a if _RANK.find(a) >= _RANK.find(b) else b


## 상처 하나를 말로
static func describe(w: Dictionary) -> String:
	var text: String = "잘라 낸 자리" if w.get("stump", false) else ("물린 상처" if w.get("bite", false) else WOUNDS[w["kind"]]["name"])
	if w.get("germ", 0.0) > 30.0:
		return text + (", 붉게 부었어요" if w["germ"] < 60.0 else ", 곪았어요")
	if w["band"]:
		return text + ", 붕대를 감았어요"
	if w["bleed"] > 0.15:
		return text + ", 피가 많이 나요"
	if w["bleed"] > 0.0:
		return text + ", 피가 나요"
	return text


static func from_save(d: Dictionary) -> Dictionary:
	var out := {}
	for id: String in d:
		if PARTS.has(id):
			var w: Dictionary = d[id]
			out[id] = {"kind": String(w["kind"]), "sev": float(w["sev"]), "bleed": float(w["bleed"]), "band": bool(w["band"])}
			if w.has("germ"):
				out[id]["germ"] = float(w["germ"])
			for more: String in ["bite", "stump"]:
				if w.get(more, false):
					out[id][more] = true
	return out
