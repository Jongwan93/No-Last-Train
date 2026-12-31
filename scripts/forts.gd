class_name Forts
extends Node
## 사람이 사는 요새들. 자리와 모양은 traces.gd(fort_plan)가 정하고, 여기서는 그 안의 사람들과 마음을 맡아요.
##
## 믿음(trust)은 숫자로 보여 주지 않고 태도로만 드러나요:
##   0 다가가면 경고하고 쏨 → 1 총을 겨눔 → 2 총을 내리고 말을 함 → 3 문 앞에서 바꿔 줌 → 4 문을 열어 줌 → 5 잠자리와 동료
## 문 앞 상자에 물건을 두고, 근처 좀비를 치우고, 다친 사람을 데려오면 쌓여요.
## 요새마다 힘(power)이 있어서 돕지 않으면 천천히 기울다가 무너지고, 도우면 커져요. 무너진 자리는 뚫린 마을이 돼요.
## 담 밑의 기피제(smoke)는 며칠이면 다 타요. 그 뒤로는 좀비가 담까지 다가오고 더 빨리 기울어요. 새 통은 연구원들(refuge.gd)에게서 얻어다 줄 수 있어요.

const STEPS: Array[float] = [0.0, 15.0, 35.0, 60.0, 85.0]     # 태도가 바뀌는 믿음
const WARN := 400.0               # 문에서 이만큼 다가오면 멈추라고 해요
const SHOOT := 235.0              # 여기까지 오면 쏴요
const GRACE := 1.8
const NEAR_GATE := 120.0
const SMOKE_DAYS := 4.0           # 기피제 한 통이 타는 날
const SMOKE_MOST := 12.0
const SMOKE_LOW := 2.0            # 이만큼 남으면 연기가 가늘어져요

## wants = 받으면 반기는 것 → 하나의 값어치, gives = 바꿔 주는 것 [물건, 개수, 값어치], rival = 사이가 나쁜 쪽
const KINDS := {
	"apt": {"trust": 6.0, "people": "주민", "coat": ["7a6a5a", "5a6a7a", "8a5a4a", "6a7a5a"], "guns": 1, "rival": "army",
		"wants": {"food": 6, "can": 9, "ramen": 6, "water": 7, "soap": 8, "candle": 8, "battery": 9},
		"gives": [["scrap", 4, 26], ["water", 3, 20], ["battery", 3, 26], ["wool", 2, 24], ["painkiller", 2, 26], ["butane", 2, 20], ["journal", 1, 9]],
		"rule": "해가 지면 문을 안 열어요. 누가 와도요."},
	"army": {"trust": -8.0, "people": "군인", "coat": ["5a6448", "4f5a40", "626a4c"], "guns": 3, "rival": "faith",
		"wants": {"fuel": 25, "part": 20, "can": 9, "bandage": 12, "jerky": 14, "soju": 12, "battery": 9},
		"gives": [["ammo:9mm", 20, 34], ["ammo:rifle", 12, 40], ["ammo:shell", 8, 30], ["w:pistol", 1, 90], ["a:vest", 1, 130], ["a:helmet", 1, 80], ["part", 2, 40]],
		"rule": "안에서는 무기를 집어넣으십시오. 예외는 없습니다."},
	"clinic": {"trust": 14.0, "people": "의료진", "coat": ["c8d0d0", "8fb0b0", "b8c4c8"], "guns": 1, "rival": "",
		"wants": {"bandage": 12, "disinfect": 18, "antibiotic": 55, "painkiller": 14, "water": 7, "soap": 8, "fuel": 25, "food": 6},
		"gives": [["antibiotic", 1, 55], ["disinfect", 2, 34], ["bandage", 4, 44], ["painkiller", 3, 38], ["booster", 1, 90], ["shield", 1, 120], ["thermometer", 1, 12]],
		"rule": "안에서는 뛰지 마세요. 열이 있으면 못 들어와요."},
	"farm": {"trust": 10.0, "people": "농부", "coat": ["7a6a3a", "6a5a3a", "8a7a4a", "5a6a3a"], "guns": 1, "rival": "apt",
		"wants": {"scrap": 8, "part": 20, "plank": 4, "feed": 3, "fuel": 25, "wool": 13, "bandage": 12},
		"gives": [["food", 8, 44], ["veg", 6, 34], ["egg", 6, 28], ["milk", 3, 26], ["kimchi", 3, 30], ["jerky", 3, 40], ["feed", 10, 28]],
		"rule": "밭에 난 건 손대지 마요. 배고프면 말을 하고."},
	"faith": {"trust": 18.0, "people": "신도", "coat": ["6a6470", "5a5a62", "76706a"], "guns": 0, "rival": "clinic",
		"wants": {"plank": 4, "wool": 13, "food": 6, "candle": 8, "can": 9, "book": 10, "soap": 8},
		"gives": [["candle", 3, 24], ["fruitwine", 1, 26], ["soup", 2, 30], ["wool", 2, 26], ["driedfruit", 3, 26], ["harmonica", 1, 15], ["plank", 10, 38]],
		"rule": "밤에는 불빛을 내지 않습니다. 저들은 빛을 따라옵니다."},
	# 보육원: 어른 둘과 아이들. 총은 없고, 늘 모자라요. 겁이 많지만 문은 쉽게 열어 줘요
	"orphan": {"trust": 24.0, "people": "아이들", "coat": ["8a6a7a", "6a7a8a"], "guns": 0, "rival": "", "need": 3, "fade": 1.3,
		"wants": {"food": 6, "can": 9, "water": 7, "ramen": 6, "wool": 13, "bandage": 12, "candle": 8, "soap": 8, "antibiotic": 55, "milk": 9},
		"gives": [["candle", 2, 12], ["wool", 1, 10], ["journal", 1, 6], ["harmonica", 1, 10], ["driedfruit", 1, 8], ["tape_c", 1, 6]],
		"halt": ["거기 서요! 제발요! 애들밖에 없어요!", "더 오지 마세요! 여기 가져갈 거 없어요!"],
		"last": ["얘들아, 안으로 들어가! 얼른!", "가까이 오지 말라고 했잖아요!"],
		"cool": ["…애들이 놀라니까 천천히 와 줄래요?", "총이 없는 건 아실 거고… 부탁이에요. 소리만 내지 말아 줘요."],
		"warm": ["아, 왔네요. 애들이 아까부터 담 틈으로 보고 있었어요.", "들어와요. 문 앞에 작은 애들 있으니까 조심하고요."],
		"dear": ["왔다! 하고 소리 지르는 거 들었죠? 조용히 하랬는데.", "어서 와요. 다들 줄 서 있어요. 뭘 가져왔는지 궁금해서."],
		"rule": "뛰어도 돼요. 대신 소리는 지르지 않기. 애들이랑 한 약속이에요."},
	# 군 검문소: 부대가 통째로 있어요. 몸만 성하면 처음 보는 사람도 검문을 받고 들어갈 수 있어요
	"post": {"trust": 20.0, "people": "군인", "coat": ["545d42", "4c563c", "5c6549"], "guns": 20, "rival": "lair", "crew": [18, 21, 24], "need": 2, "fade": 0.45,
		"wants": {"fuel": 25, "part": 20, "can": 9, "bandage": 12, "jerky": 14, "battery": 9, "antibiotic": 55, "soju": 12},
		"gives": [["ammo:9mm", 30, 44], ["ammo:rifle", 20, 60], ["ammo:shell", 12, 44], ["w:rifle", 1, 190], ["a:vest", 1, 130], ["a:helmet", 1, 80], ["fuel", 1, 30]],
		"halt": ["정지! 더 접근하면 발포한다!", "손 들어! 그 자리에 서!", "정지! 마지막 경고가 아니라 첫 경고다!"],
		"last": ["경고했다! 물러서!", "사격 준비!", "한 발만 더 오면 쏜다!"],
		"cool": ["정지. 한 사람씩 문 앞으로 오십시오.", "민간인입니까? 무기 넣고 천천히 오십시오.", "검문 중입니다. 손 보이게 하십시오."],
		"warm": ["또 오셨습니까. 무기만 넣어 주십시오.", "이상 없으면 통과입니다."],
		"dear": ["문 열어! …들어오십시오.", "고생 많으십니다. 들어오십시오."],
		"rule": "안에서는 무기를 꺼내지 마십시오. 장비와 차량에는 손대지 마십시오."},
	# 승강장을 막고 사는 사람들 (subway.gd). 장터: 무기만 넣으면 아무나 들여요. 뭐든 있지만 싸지는 않아요
	"market": {"trust": 22.0, "people": "장사꾼", "coat": ["8a6a4a", "6a5a7a", "4a6a6a", "9a7a4a"], "guns": 2, "rival": "dark", "crew": [9, 12, 15], "need": 2, "fade": 0.6, "stalls": 4,
		"wants": {"battery": 9, "candle": 8, "can": 9, "soju": 12, "scrap": 8, "wool": 13, "ramen": 6, "painkiller": 14, "jerky": 14},
		"gives": [["battery", 3, 30], ["can", 4, 40], ["ramen", 5, 34], ["bandage", 3, 40], ["ammo:9mm", 14, 34], ["ammo:shell", 6, 30], ["part", 2, 44], ["antibiotic", 1, 66], ["soju", 2, 28], ["candle", 4, 36], ["disinfect", 1, 22], ["w:pistol", 1, 110]],
		"halt": ["거기! 총 내리고 천천히 와요!", "불 좀 내려요. 눈부셔서 못 쏘겠네."],
		"last": ["장사 안 해요! 돌아가요!", "한 발만 더 오면 문 앞에 눕힙니다!"],
		"cool": ["사러 왔어요, 팔러 왔어요? 구경은 공짜예요.", "무기 넣고 들어와요. 값은 안에서 봐요."],
		"warm": ["아, 단골이네. 오늘 물건 괜찮아요.", "밖에 비 와요? 여긴 그런 거 몰라서."],
		"dear": ["왔어요? 당신 건 따로 빼 놨어요.", "앉아요. 국부터 먹고 흥정해요."],
		"rule": "무기는 넣고 다녀요. 훔치면 선로로 내보내요. 불 끄고요."},
	# 선로반: 지하철을 고치던 사람들. 말수가 적고, 쓸모 있는 것을 알아봐요
	"crew": {"trust": 9.0, "people": "선로반", "coat": ["b8702a", "a8682e", "8a5a2a"], "guns": 1, "rival": "", "crew": [6, 8, 10], "need": 3, "fade": 0.7,
		"wants": {"part": 20, "scrap": 8, "battery": 9, "fuel": 25, "can": 9, "bandage": 12, "water": 7},
		"gives": [["part", 3, 44], ["scrap", 8, 40], ["battery", 4, 30], ["butane", 2, 20], ["fuel", 1, 30], ["w:pipe", 1, 40], ["plank", 10, 38]],
		"halt": ["정지! 선로에 사람 있다!", "멈춰! 거기 레일 밟고 서!"],
		"last": ["경고했어. 뒤로 가.", "우린 두 번 말 안 해!"],
		"cool": ["…사람이네. 거기서 말해.", "발소리 들으니까 산 사람이더라. 뭐가 필요해?"],
		"warm": ["왔어? 앞 구간은 조용하던가?", "손 비면 이것 좀 잡아 줘."],
		"dear": ["들어와. 문 열어!", "마침 잘 왔어. 물 끓었어."],
		"rule": "레일에 물건 놓지 마. 언젠가 다시 뭐라도 굴릴 거니까."},
	# 불 끈 사람들: 빛이 그것들을 부른다고 믿어요. 손전등을 끄고 다가가면 사람으로 쳐 줘요
	"dark": {"trust": 2.0, "people": "불 끈 사람들", "coat": ["3a3a40", "44404a", "36403e"], "guns": 1, "rival": "market", "crew": [6, 8, 10], "need": 2, "fade": 0.6,
		"wants": {"wool": 13, "can": 9, "jerky": 14, "water": 7, "bandage": 12, "soap": 8, "food": 6},
		"gives": [["jerky", 3, 42], ["wool", 2, 26], ["painkiller", 2, 26], ["antibiotic", 1, 58], ["fruitwine", 1, 26], ["driedfruit", 3, 26]],
		"halt": ["불 꺼! 당장 불 꺼!", "빛 치워! 다 불러올 셈이야?"],
		"last": ["끄라고 했지!", "불 든 건 사람으로 안 쳐!"],
		"cool": ["…그래. 그렇게 끄고 와. 발밑은 귀로 봐.", "껐네. 그럼 사람이지. 조용히 들어와."],
		"warm": ["발소리로 알았어. 왼쪽 신발이 닳았지?", "어서 와. 눈은 금방 익어."],
		"dear": ["왔구나. 네 자리 비워 뒀어.", "숨소리만 들어도 알아. 들어와."],
		"rule": "불은 안 돼. 한 번도, 잠깐도. 우리가 몇 달을 산 까닭이 그거야."},
}

const HALT: Array[String] = ["거기 서! 더 오면 쏜다!", "멈춰! 손 보이게 해!", "돌아가! 빈자리 없어!", "한 발짝만 더 와 봐!"]
const LAST: Array[String] = ["마지막이야! 물러서!", "쏜다고 했지!", "내 손 떨리는 거 안 보여? 가라고!"]
const COOL: Array[String] = ["…총은 내릴게요. 그래도 문은 안 돼요.", "상자에 두고 간 사람 맞죠? 거기까지만 와요.", "말은 할 수 있어요. 거기서요."]
const WARM: Array[String] = ["또 왔네요. 바꿀 거 있어요?", "아, 당신이군요. 잠깐만요.", "오늘은 좀 어때요?"]
const DEAR: Array[String] = ["들어와요. 문 열어 줄게요.", "왔어요? 다들 기다렸어요.", "어서 와요. 국 끓는 중이에요."]

## 아이들이 하는 말
const KID_SAYS: Array[String] = ["저 이제 안 울어요. 어제만 울었어요.", "우리 선생님이 모르는 사람이랑 말하지 말랬는데. 이제 아는 사람이죠?", "밖에 아직 학교 있어요?", "저 통조림 이름 다 읽을 줄 알아요.",
	"밤에 창문으로 별 세면 잠이 와요. 근데 그 사람들도 보여요.", "엄마가 금방 온댔어요. 그래서 문 옆에서 자요.", "사방치기 할 줄 알아요? 돌은 제 거 빌려줄게요.", "이거 보여 줄까요? 병뚜껑이에요. 열한 개 있어요.", "선생님은 밥 먹었다고 하는데요, 안 먹었어요. 제가 봤어요."]
const KID_CROWD := 8              # 보육원의 아이 수

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var auto := true                  # 시험할 때는 꺼 둬요
var state := {}                   # 구역 → {"trust", "power", "size", "met", "fallen", ...}
var plans := {}                   # 구역 → Traces.fort_plan
var here := {}                    # 지금 지도에 올라와 있는 요새 → {"folk", "warn", "grace", "heat", "say"}
var news: Array = []              # 라디오가 전할 소식 [날, 종류, 구역]
var near: Survivor = null
var near_box := Vector2i(-1, -1)  # 곁에 있는 물건 상자의 요새
var near_gate := Vector2i(-1, -1)
const INSPECT := 3.0              # 검문을 받는 시간

var _tick := 0.0


func _ready() -> void:
	add_to_group("forts")
	world.sector_loaded.connect(arrive)
	world.sector_unloaded.connect(leave)


# ---------------------------------------------------------------- 요새의 상태

func all_keys() -> Array:
	if world.plan == null or not Era.traced():
		return []
	return world.plan.sites.keys().filter(func(k: Vector2i) -> bool: return String(world.plan.sites[k]).begins_with("fort_"))


func plan_of(key: Vector2i) -> Dictionary:
	if world.plan == null or not Era.traced():
		return {}
	if not plans.has(key):
		plans[key] = Traces.fort_plan(world.plan, key)
	return plans[key]


## 이 요새의 상태. 처음이면 씨앗으로 정해요
func of(key: Vector2i) -> Dictionary:
	if state.has(key):
		return state[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash([key.x, key.y, world.seed, "folk"])
	var kind: String = plan_of(key)["kind"]
	state[key] = {"trust": KINDS[kind]["trust"], "power": r.randf_range(42.0, 78.0), "size": 1, "met": false, "fallen": 0, "ruined": false,
		"given": 0.0, "wish": {}, "stock": [], "dead": 0, "care": 0, "lent": -9, "letter": [], "talked": 0, "grudge": "", "siege": 0.0, "boss": Traces.someone(r),
		"smoke": 4.0 + posmod(hash([key.x, key.y, world.seed, "smoke"]), 7)}
	if kind == "orphan":
		state[key]["kids"] = KID_CROWD
		state[key]["power"] = r.randf_range(30.0, 48.0)
	if kind == "post" and r.randf() < ((0.5 if Era.id == "later" else 0.0) if plan_of(key).has("camp") else (0.8 if Era.id == "later" else 0.34)):
		state[key]["fallen"] = 1       # 벌써 무너진 부대
	_refresh(key, 1)
	return state[key]


## 이 요새의 사람들이 하는 말. 따로 없으면 두루 쓰는 말이에요
func words(key: Vector2i, how: String) -> String:
	var list: Array = KINDS[plan_of(key)["kind"]].get(how, {"halt": HALT, "last": LAST, "cool": COOL, "warm": WARM, "dear": DEAR}[how])
	return list[randi() % list.size()]


## 문을 열어 주는 태도
func need(key: Vector2i) -> int:
	return KINDS[plan_of(key)["kind"]].get("need", 4)


func title(key: Vector2i) -> String:
	if key.y < 0:
		return Subway.place_name(world.plan, key)
	if plan_of(key).has("name"):
		return plan_of(key)["name"]
	return Traces.SITES["fort_" + plan_of(key)["kind"]]["name"]


func alive(key: Vector2i) -> bool:
	return not plan_of(key).is_empty() and int(of(key)["fallen"]) == 0


## 태도 0 ~ 5
func mood(key: Vector2i) -> int:
	var t: float = of(key)["trust"]
	var out := 5
	for i in STEPS.size():
		if t < STEPS[i]:
			out = i
			break
	if plan_of(key)["kind"] == "dark" and out < 3 and t > -30.0:
		return 0 if player.has_light() and not inside(key, player.position) else 2      # 불을 끄면 사람으로 쳐요
	return out


## 믿음이 바뀌어요. deed = 남들도 알 만한 일이면 사이가 나쁜 쪽이 싫어해요
func like(key: Vector2i, v: float, deed := false) -> void:
	var f := of(key)
	var was := mood(key)
	f["trust"] = clampf(f["trust"] + v, -50.0, 100.0)
	f["met"] = true
	var now := mood(key)
	if now > was and here.has(key):
		here[key]["say"] = 0.0
		if now == 4:
			player.message.emit("담 안쪽에서 빗장 푸는 소리가 난다")
	if not deed or v <= 0.0:
		return
	for k: Vector2i in state:
		if k == key or not alive(k) or not state[k]["met"]:
			continue
		if rivals(key, k):
			state[k]["trust"] = maxf(-20.0, state[k]["trust"] - v * 0.35)
			state[k]["grudge"] = title(key)


func rivals(a: Vector2i, b: Vector2i) -> bool:
	var ka: String = plan_of(a)["kind"]
	var kb: String = plan_of(b)["kind"]
	if of(a).get("peace", []).has("%d,%d" % [b.x, b.y]):
		return false
	return KINDS[ka]["rival"] == kb or KINDS[kb]["rival"] == ka


func _make_peace(a: Vector2i, b: Vector2i) -> void:
	for e: Array in [[a, b], [b, a]]:
		var list: Array = of(e[0]).get("peace", [])
		list.append("%d,%d" % [e[1].x, e[1].y])
		of(e[0])["peace"] = list


## 그날의 바꿀 물건과 부탁
func _refresh(key: Vector2i, day: int) -> void:
	var f: Dictionary = state[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash([key.x, key.y, day, world.seed])
	var k: Dictionary = KINDS[plan_of(key)["kind"]]
	var gives: Array = k["gives"].duplicate()
	f["stock"] = []
	for i in 2 + int(f["size"]) + int(k.get("stalls", 0)):
		if gives.is_empty():
			break
		var g: Array = gives.pop_at(r.randi_range(0, gives.size() - 1))
		var want: String = k["wants"].keys()[r.randi_range(0, k["wants"].size() - 1)]
		if want == g[0]:
			continue
		f["stock"].append([g[0], g[1], want, maxi(1, roundi(g[2] * 1.25 / k["wants"][want]))])
	if f["wish"].is_empty() or f["wish"].get("done", false) or day - int(f["wish"].get("day", day)) > 4:
		var want: String = k["wants"].keys()[r.randi_range(0, k["wants"].size() - 1)]
		f["wish"] = {"item": want, "n": clampi(roundi(r.randf_range(34.0, 60.0) / k["wants"][want]), 1, 10), "day": day, "done": false}


## 아침마다. 먹을 것이 줄고, 사람이 늘거나 떠나요. 돌보지 않은 요새는 언젠가 무너져요.
func on_day(day: int) -> void:
	if not auto:
		return
	for key: Vector2i in all_keys():
		pass_day(key, day, randf())


func pass_day(key: Vector2i, day: int, luck: float) -> void:
	if not alive(key):
		return
	var f := of(key)
	f["given"] = 0.0
	f["dead"] = maxi(0, int(f["dead"]) - 1)
	_refresh(key, day)
	f["power"] = minf(100.0, f["power"] - lerpf(1.0, 4.4, luck) * (1.0 if f["met"] else 0.4) * (1.35 if cycle.season() == 3 else 1.0) * float(KINDS[plan_of(key)["kind"]].get("fade", 1.0)) * (0.8 + 0.2 * f["size"]) * (1.0 if smoking(key) else 1.4))
	if smoking(key):
		f["smoke"] = maxf(0.0, float(f["smoke"]) - 1.0)
		if not smoking(key):
			news.append([day, "smoke", key])
			world.set_smoke(key, false)
			if here.has(key) and player.position.distance_to(gate_at(key)) < 1600.0:
				player.message.emit("%s의 담 밑에서 오르던 연기가 끊겼다" % title(key))
	if f["power"] > 82.0 and int(f["size"]) < 3:
		f["size"] = int(f["size"]) + 1
		f["power"] -= 18.0
		news.append([day, "grow", key])
		if here.has(key):
			_people(key)
			_dress(key)
	elif f["power"] <= 0.0:
		if here.has(key):
			besiege(key)
		else:
			fall(key, day)
	elif here.has(key):
		_people(key)
	news = news.filter(func(n: Array) -> bool: return day - int(n[0]) < 6)


## 보육원에 지금 있는 아이들의 번호. 떠난 아이(gone)는 앞에서부터, 물린 아이(bit)는 제 번호가 비어요
func kid_slots(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var bit: Array = f.get("bit", []).map(func(n: Variant) -> int: return int(n))
	var skip := int(f.get("gone", 0))
	var n := 2
	while out.size() < int(f.get("kids", 0)):
		if not n in bit:
			if skip > 0:
				skip -= 1
			else:
				out.append(n)
		n += 1
	return out


## 아이가 물려서 쓰러졌어요 (people.gd)
func bitten(s: Survivor) -> void:
	if not state.has(s.fort):
		return
	var f := of(s.fort)
	if plan_of(s.fort)["kind"] == "orphan":
		f["kids"] = maxi(0, int(f.get("kids", 0)) - 1)
		var bit: Array = f.get("bit", [])
		bit.append(int(s.get_meta("no")))
		f["bit"] = bit
		f["power"] = maxf(1.0, f["power"] - 7.0)
	elif s.get_meta("taken", false):
		f["took"] = maxi(0, int(f.get("took", 0)) - 1)
	else:
		lost(s)


func fall(key: Vector2i, day: int) -> void:
	of(key)["fallen"] = maxi(1, day)
	if plan_of(key)["kind"] == "orphan" and Difficulty.kids_turn:
		# 다 데리고 나가지는 못해요
		var n := int(of(key).get("kids", 0))
		of(key)["caught"] = clampi(roundi(n * 0.3), mini(1, n), n)
		of(key)["kids"] = n - int(of(key)["caught"])
	if int(of(key).get("kids", 0)) > 0:
		_kids_leave(key)
	news.append([day, "fall", key])


## 무너지기 전에 큰아이들이 작은아이들을 뒷문으로 데리고 나가요. 가까운 요새에 닿으면 거기서 지내요
func _kids_leave(key: Vector2i) -> void:
	var f := of(key)
	var to := pen_pal(key)
	if to.x >= 0:
		take_in(to, int(f["kids"]))
		f["went"] = [to.x, to.y]
	f["kids"] = 0


## 아이들을 맡아요
func take_in(key: Vector2i, n: int) -> void:
	var f := of(key)
	var what := "kids" if plan_of(key)["kind"] == "orphan" else "took"
	f[what] = int(f.get(what, 0)) + n
	if here.has(key):
		_people(key)


## 기피제가 타고 있는지
func smoking(key: Vector2i) -> bool:
	return float(of(key)["smoke"]) > 0.0


## 새 통을 묻어요
func light(key: Vector2i, n: int) -> void:
	of(key)["smoke"] = minf(SMOKE_MOST, float(of(key)["smoke"]) + SMOKE_DAYS * n)
	world.set_smoke(key, true)


## 기피제가 떨어진 요새 가운데 가장 가까운 곳. 없으면 (-1, -1)
func dry(from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	for key: Vector2i in all_keys():
		if key.y >= 0 and alive(key) and not smoking(key) and (best.x < 0 or Vector2(key - from).length_squared() < Vector2(best - from).length_squared()):
			best = key
	return best


## 물건을 준 만큼 힘이 돼요
func feed(key: Vector2i, worth: float) -> void:
	of(key)["power"] = minf(100.0, of(key)["power"] + worth / 5.0)


# ---------------------------------------------------------------- 지도에 올라오고 내려갈 때

func arrive(key: Vector2i) -> void:
	var p := plan_of(key)
	if p.is_empty() or here.has(key):
		return
	var g: Vector2i = p["gate"][0]
	if not world.thing_at(g).get("id", "") in [leaf(p), leaf(p) + "open"]:
		return                    # 요새가 생기기 전에 적어 둔 구역이거나, 벌써 무너진 곳이에요
	if not alive(key):
		_ruin(key)
		return
	world.set_smoke(key, smoking(key))
	world.set_ward(key, p["rect"])
	here[key] = {"folk": [], "grace": 0.0, "heat": 0, "say": 0.0, "rule": 0.0, "seen": {}}
	set_gate(key, false)
	_dress(key)
	_people(key)


func leave(key: Vector2i) -> void:
	if not here.has(key):
		return
	for s: Variant in here[key]["folk"]:
		if is_instance_valid(s):
			s.queue_free()
	here.erase(key)
	world.set_ward(key, Rect2i())
	if float(of(key)["siege"]) > 0.0:       # 지키지 않고 떠났어요
		of(key)["siege"] = 0.0
		fall(key, cycle.day)


## 불러온 뒤: 이미 올라와 있는 구역을 다시 차려요
func settle() -> void:
	for key: Vector2i in here.keys():
		for s: Variant in here[key]["folk"]:
			if is_instance_valid(s):
				s.get_parent().remove_child(s)
				s.queue_free()
		world.set_ward(key, Rect2i())
	here.clear()
	for key: Vector2i in world.loaded_keys():
		arrive(key)


## 요새 사람들을 불러내요. 모자란 만큼만 더해요
func _people(key: Vector2i) -> void:
	var p := plan_of(key)
	var f := of(key)
	var k: Dictionary = KINDS[p["kind"]]
	var folk: Array = here[key]["folk"]
	folk.assign(folk.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.is_queued_for_deletion()))
	var crew: Array = p.get("crew", k.get("crew", [5, 7, 9]))
	var want: int = maxi(1, int(crew[int(f["size"]) - 1]) - int(f["dead"]))
	var orphan: bool = p["kind"] == "orphan"
	var slots: Array[int] = []
	if orphan:
		# 어른 둘, 나머지는 다 아이예요
		slots = kid_slots(f)
		want = 2 if slots.is_empty() else slots[-1] + 1
		crew = [want]
		for s: Survivor in folk.duplicate():
			var no := int(s.get_meta("no"))
			if no >= 2 and not no in slots:
				s.queue_free()            # 줄어든 만큼 안 보여요
				folk.erase(s)
	var taken := 0 if orphan else mini(3, int(f.get("took", 0)))      # 맡아 키우는 아이들
	want += taken
	if taken > 0:
		crew = [want]
	var r := RandomNumberGenerator.new()
	r.seed = hash([key.x, key.y, world.seed, "names"])
	var spots: Array[Vector2] = []
	var yard: Array = p.get("yard", [2, 4, 8, 12])
	for d in range(yard[0], yard[0] + yard[2]):
		for a in range(yard[1], yard[1] + yard[3]):
			var c := Traces.spot(p, d, a)
			if world.walkable(c, 0):
				spots.append(world.center_of(c))
	if spots.is_empty():
		return
	var posts: Array = p.get("posts", [[Traces.spot(p, 2, 8), ""], [Traces.spot(p, 2, 11), ""], [Traces.spot(p, 3, 14), ""]])
	var troop: bool = p["kind"] in ["army", "post"]
	for i in int(crew[-1]):
		var who := Traces.someone(r)
		if i == 0:
			who = f["boss"]
		if i >= want:
			break
		if orphan and i >= 2 and not i in slots:
			continue
		if folk.any(func(s: Survivor) -> bool: return s.get_meta("no") == i):
			continue
		var s := Survivor.new()
		s.set_meta("no", i)
		s.world = world
		s.player = player
		s.forts = self
		s.fort = key
		s.bed = Vector2i(-1, -1)
		s.who = who
		var guard := i > 0 and i <= (posts.size() if p.has("posts") else (1 if orphan else 1 + int(f["size"])))
		if i > 0 and (i >= want - taken or not guard and not troop and (orphan or i % 4 == 0)):
			guard = false
			s.kid = 1 + absi(who.hash()) % 2      # 다른 요새에도 아이가 한둘 있어요
			s.set_meta("taken", i >= want - taken)
		s.duty = "boss" if i == 0 else ("guard" if guard else "folk")
		s.coat = Color(k["coat"][i % k["coat"].size()])
		s.pants = Color("5a6448") if troop else Color("4a4a56")
		s.gun = (guard or p["kind"] == "post" and i > 0 and i % 4 != 0) and i <= int(k["guns"]) + int(f["size"]) - 1 and f["power"] > 22.0
		s.hold = (("w_ar" if p["kind"] == "post" else "w_rifle") if troop else "w_shotgun") if s.gun else ("w_pipe" if guard else "")
		s.helmet = troop and (guard or i % 3 == 0)
		s.vest = p["kind"] == "post" and guard
		s.spots = spots
		var at := world.center_of(posts[i - 1][0]) if guard and i <= posts.size() else spots[r.randi_range(0, spots.size() - 1)]
		if guard and i <= posts.size():
			s.set_role(posts[i - 1][1], posts[i - 1][2] if posts[i - 1].size() > 2 else Vector2(p["out"]))
		if not world.can_stand(at, Survivor.RADIUS, 0) and s.perch <= 0.0:
			at = spots[(i * 7) % spots.size()]
		if guard:
			s.post = at
		s.position = at
		main.residents.add_child(s)
		folk.append(s)


## 커진 만큼 살림이 늘어요. 망가진 담은 사람들이 다시 메워요
func _dress(key: Vector2i) -> void:
	var p := plan_of(key)
	var r: Rect2i = p["rect"]
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			var c := Vector2i(x, y)
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			if edge and not c in p["gate"] and not c in p.get("back", []) and world.walkable(c, 0) and _clear_of_people(c):
				world.put_thing(c, {"id": p.get("mend", "heap_boards"), "rot": 0 if y == r.position.y or y == r.end.y - 1 else 1, "owner": 1})
	_keepsakes(key)
	var size := int(of(key)["size"])
	if p["kind"] == "post":
		return
	if p.has("under"):
		# 커진 만큼 승강장에 잠자리와 불이 늘어요
		for i in (size - 1) * 3:
			var c: Vector2i = p["note"] + Vector2i([-22, -13, -8, 9, 14, 21][i], 1)
			if world.walkable(c, 0) and _clear_of_people(c):
				world.put_thing(c, {"id": "mattress" if i % 2 == 1 or p["kind"] == "dark" else "barrel", "rot": 0, "owner": 1})
		return
	if size >= 2:
		_add(p, 2, 6, "tower")
		_add(p, 9, 12, "patch")
		_add(p, 10, 12, "patch")
	if size >= 3:
		_add(p, 7, 13, "table")
		_add(p, 14, 8, "laundry")
		_add(p, 16, 8, "barrel")


## 내 앞으로 남긴 쪽지는 문 앞에, 떠난 아이들의 자리는 마당 안쪽에 (choices.gd)
func _keepsakes(key: Vector2i) -> void:
	var p := plan_of(key)
	var f := of(key)
	var notes: Array = f.get("notes", [])
	for d: int in [-2, -3, -4]:
		for a in range(6, 14):
			var c := Traces.spot(p, d, a)
			if not notes.is_empty() and world.walkable(c, 0) and world.put_thing(c, {"id": "note", "rot": 0, "text": notes[0]}):
				notes.pop_front()
	for d in range(15, 21):
		for a in range(8, 14):
			if int(f.get("dug", 0)) >= int(f.get("graves", 0)):
				return
			if (d + a) % 2 == 0 and world.put_thing(Traces.spot(p, d, a), {"id": "cross", "rot": 0}):
				f["dug"] = int(f.get("dug", 0)) + 1


func _add(p: Dictionary, deep: int, along: int, id: String) -> void:
	var c := Traces.spot(p, deep, along)
	if world.walkable(c, 0) and _clear_of_people(c):
		world.put_thing(c, {"id": id, "rot": 1 if p["west"] else 0, "owner": 1})


func _clear_of_people(c: Vector2i) -> bool:
	var at := world.center_of(c)
	if player.position.distance_to(at) < 46.0:
		return false
	for v: Vehicle in main.vehicles.get_children():
		if v.kind == "handcar" and v.gap_to(at) < 62.0:
			return false
	for group: String in ["residents", "kids", "zombies", "raiders", "animals"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if n.position.distance_to(at) < 42.0:
				return false
	return true


## 무너진 요새: 문이 뜯기고, 담 한쪽이 비고, 안에는 그 사람들이 서성여요
func _ruin(key: Vector2i) -> void:
	var p := plan_of(key)
	var f := of(key)
	if f["ruined"]:
		return
	f["ruined"] = true
	world.set_ward(key, Rect2i())
	var r: Rect2i = p["rect"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key.x, key.y, f["fallen"]])
	for x in range(r.position.x - 7, r.end.x + 7):
		for y in range(r.position.y - 7, r.end.y + 7):
			var t := world.thing_at(Vector2i(x, y))
			t.erase("owner")
	var big: bool = p["kind"] == "post"
	for c: Vector2i in p["gate"] + p.get("back", []) + p.get("weak", []) + ([] if p.has("under") or p.has("camp") else [Traces.spot(p, 0, 21), Traces.spot(p, 1, 21), Traces.spot(p, -2, 21), Traces.spot(p, -1, 21)] if big else ([] if p.has("under") else [Traces.spot(p, 0, 11), Traces.spot(p, 0, 8)])):
		world.take_thing(c)
	for i in 50 if big else 14:
		var c := Traces.spot(p, rng.randi_range(-4, 36 if big else 8), rng.randi_range(5, int(p["wide"]) + 2))
		if world.walkable(c, 0):
			world.put_thing(c, {"id": ["blood", "blood", "shells", "drag"][rng.randi_range(0, 3)], "rot": rng.randi_range(0, 1), "n": rng.randi_range(0, 3)})
	var note: Vector2i = p.get("note", Traces.spot(p, 7, 20) if big else Traces.spot(p, 7, 5))
	if world.walkable(note, 0):
		world.put_thing(note, {"id": "note", "rot": 0, "text": _last_words(key)})
	# 여기 살던 사람들
	var kinds: Array = main._nests.get(key, world.foes_of(key)).duplicate()
	for i in 26 if big else (4 if p["kind"] == "orphan" else 5 + int(f["size"]) * 3):
		var c := Traces.spot(p, rng.randi_range(1, int(p["deep"]) - 8), rng.randi_range(5, int(p["wide"]) + 2))
		if not world.walkable(c, 0):
			continue
		# 군인들이 지키던 곳에서는 군복을 입은 놈들이 일어나요
		var who := "walker"
		if rng.randf() < (0.8 if big else (0.65 if p["kind"] == "army" else 0.0)):
			who = "soldier"
		elif rng.randf() < 0.12:
			who = "half"
		if main._zactive.has(key):
			main._make_zombie(c, who).set_meta("nest", key)
			if not main._nests.has(key):
				main._nests[key] = []
		else:
			kinds.append([c.x, c.y, who])
	# 못 빠져나간 아이들
	for i in 40:
		if int(f.get("lain", 0)) >= int(f.get("caught", 0)):
			break
		var c := Traces.spot(p, rng.randi_range(2, 14), rng.randi_range(4, 14))
		if world.walkable(c, 0):
			f["lain"] = int(f.get("lain", 0)) + 1
			if main._zactive.has(key):
				main._make_zombie(c, "kid").set_meta("nest", key)
			else:
				kinds.append([c.x, c.y, "kid"])
	if not main._zactive.has(key):
		main._nests[key] = kinds


func _last_words(key: Vector2i) -> String:
	var f := of(key)
	if plan_of(key)["kind"] == "orphan":
		var went := "어디든 불빛이 있는 데로 가라고 했다."
		if f.has("went"):
			went = "%s까지 가라고 했다. 큰애가 길을 안다고 했다." % title(Vector2i(int(f["went"][0]), int(f["went"][1])))
		return "보육원 생활 기록부. 마지막 장\n\n아이들은 뒷문으로 먼저 보냈다.\n%s\n둘씩 손을 잡고, 뒤돌아보지 않기로 약속했다.\n\n%s나는 문을 잡고 있기로 했다." % [went, "%s 이미 열이 난다. 데리고 나갈 수가 없었다. 자장가를 불러 달라고 했다.\n\n" % ["", "한 아이는", "두 아이는", "세 아이는"][mini(3, int(f["caught"]))] if int(f.get("caught", 0)) > 0 else ""]
	var tail := "길 건너에서 누가 우리를 보고만 있었다."
	if not f["met"]:
		tail = "아무도 오지 않았다. 연기를 그렇게 피웠는데."
	elif f["trust"] >= STEPS[2]:
		tail = "아래에서 오던 그 사람, 요즘은 통 안 보인다.\n무사했으면 좋겠다. 오면 상자 밑을 보라고 해 줘."
	elif f["trust"] >= STEPS[1]:
		tail = "상자에 물건을 두고 가던 사람이 있었다.\n고맙다는 말을 못 했다."
	return "%s의 장부. 마지막 장\n\n남은 것 없음. 망루 설 사람 둘.\n어젯밤 문이 한 번 휘었다. 오늘은 못 버틴다.\n%s" % [title(key), tail]


## 요새 사람이 쓰러졌어요
func lost(s: Survivor) -> void:
	if not state.has(s.fort):
		return
	var f := of(s.fort)
	f["dead"] = int(f["dead"]) + 1
	f["power"] = maxf(1.0, f["power"] - 7.0)


# ---------------------------------------------------------------- 몰려온 밤

## 기운이 다한 요새로 떼가 몰려와요. 기피제가 타고 있으면 약탈자, 다 탔으면 좀비예요. 같이 막아 주면 버티고, 아니면 무너져요
func besiege(key: Vector2i) -> void:
	var f := of(key)
	if float(f["siege"]) > 0.0:
		return
	f["siege"] = world.now + 150.0
	f["power"] = 6.0
	here[key]["kills"] = 0
	var p := plan_of(key)
	var gate := gate_at(key)
	var made := 0
	var dead := not smoking(key)
	var most := (30 if dead else 16) if p["kind"] == "post" else (14 if dead else 9)
	if dead:
		world.soft_wards[key] = true
	var inside := world.center_of((p["rect"] as Rect2i).get_center())
	for i in 260:
		if made >= most:
			break
		var way := Vector2(p["out"]).rotated(randf_range(-1.0, 1.0) * (0.9 + i / 80.0))
		var cell := world.cell_of(gate + way * randf_range(620.0, 1050.0))
		if p.has("under"):
			# 땅속에서는 선로를 따라 양쪽에서 와요
			var out: Vector2i = p["gate"][0] + Vector2i(-randi_range(9, 24), randi_range(-4, 1)) if i % 2 == 0 else p["back"][0] + Vector2i(randi_range(9, 24), randi_range(-4, 1))
			cell = out
		if (world.is_open(cell) or p.has("under") and world.walkable(cell, 0)) and world.zone_of(cell) < 0:
			made += 1
			if dead:
				var z: Zombie = main._make_zombie(cell, "brute" if made % 14 == 1 else "walker")
				z.set_meta("siege", key)
				z.alert(gate)
				continue
			var r := Raider.new()
			r.world = world
			r.player = player
			r.camp = gate if made % 2 == 1 else gate.lerp(inside, 0.5)
			r.position = world.center_of(cell)
			r.weapon = "gun" if made % 3 == 1 else ("blade" if made % 3 == 2 else "")
			r.set_meta("lair", true)
			r.set_meta("siege", key)
			main.raiders.add_child(r)
	Sfx.play_toward("gunshot", gate, -10.0, 0.7)
	if player.position.distance_to(gate) < 2200.0:
		player.message.emit(("%s 쪽에서 종을 마구 친다. 무리가 몰려가고 있다" if dead else "%s 쪽에서 종을 마구 친다. 약탈자 떼가 몰려가고 있다") % title(key))


func _hold(key: Vector2i) -> void:
	var f := of(key)
	var gate := gate_at(key)
	var left := 0
	for r: Raider in get_tree().get_nodes_in_group("raiders"):
		if r.has_meta("siege") and r.get_meta("siege") == key and not r.is_queued_for_deletion() and r.position.distance_to(gate) < 1500.0:
			left += 1
	for z: Zombie in main.zombies.get_children():
		if z.has_meta("siege") and z.get_meta("siege") == key and not z.is_queued_for_deletion() and z.position.distance_to(gate) < 1500.0:
			left += 1
			if z.state != Zombie.State.CHASE and randf() < 0.3:
				z.alert(gate)
	if left > 2 and world.now < f["siege"]:
		return
	f["siege"] = 0.0
	world.soft_wards.erase(key)
	for r: Raider in get_tree().get_nodes_in_group("raiders"):
		if r.has_meta("siege") and r.get_meta("siege") == key:
			r.camp = Vector2.INF        # 남은 놈들은 흩어져요
			r.state = Raider.State.FLEE
	if left <= 2:
		f["power"] = 46.0
		if int(here[key].get("kills", 0)) >= 3:
			like(key, 26.0, true)
			player.message.emit("담 위에서 누가 손을 흔든다. 버텨 냈다")
		return
	fall(key, cycle.day)
	for s: Variant in here[key]["folk"]:
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			if s.kid > 0 and int(f.get("caught", 0)) > int(f.get("lain", 0)):
				f["lain"] = int(f.get("lain", 0)) + 1
				main.people.lie_down(s)
				continue
			if s.kid == 0:
				get_tree().call_group("fx_view", "corpse", s.position, s.look, "person")
			s.queue_free()
	here.erase(key)
	Sfx.play("break", gate)
	_ruin(key)
	if player.position.distance_to(gate) < 1600.0:
		player.message.emit("문이 무너지는 소리가 난다. 비명이 길게 이어지다가 끊겼다")


## 쳐들어온 약탈자가 쓰러졌어요 (raider.gd)
func raider_down(r: Raider) -> void:
	if r.has_meta("by_fort") or not r.has_meta("siege") or not here.has(r.get_meta("siege")):
		return
	var it: Dictionary = here[r.get_meta("siege")]
	it["kills"] = int(it.get("kills", 0)) + 1


## 좀비가 쓰러질 때마다 (zombie.gd). 요새 근처를 치워 주면 그쪽 사람들이 봐요
func on_kill(at: Vector2) -> void:
	if here.is_empty() or player.position.distance_to(at) > 800.0:
		return
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.has_meta("by_fort") and z.position == at:
			return
	for key: Vector2i in here:
		if gate_at(key).distance_to(at) < 900.0:
			here[key]["kills"] = int(here[key].get("kills", 0)) + 1
			like(key, 0.9 if mood(key) < 4 else 0.35)
			of(key)["power"] = minf(100.0, of(key)["power"] + 0.4)


# ---------------------------------------------------------------- 문

func gate_at(key: Vector2i) -> Vector2:
	var g: Array = plan_of(key)["gate"]
	if near_back(key):
		g = plan_of(key)["back"]          # 문이 둘이면 내 쪽의 문
	return (world.center_of(g[0]) + world.center_of(g[-1])) * 0.5


## 문의 종류. 열리면 뒤에 "open"이 붙어요
static func leaf(p: Dictionary) -> String:
	return p.get("leaf", "gate")


## 뒷문이 더 가까운지
func near_back(key: Vector2i) -> bool:
	var p := plan_of(key)
	return p.has("back") and world.center_of(p["back"][0]).distance_squared_to(player.position) < world.center_of(p["gate"][0]).distance_squared_to(player.position)


func gate_open(key: Vector2i) -> bool:
	var p := plan_of(key)
	return world.thing_at(p["back" if p.has("camp") and near_back(key) else "gate"][0]).get("id", "").ends_with("open")


func set_gate(key: Vector2i, open: bool) -> void:
	var p := plan_of(key)
	swing(key, p["gate"] + p.get("back", []), open)


## 문짝들을 한꺼번에 여닫아요
func swing(key: Vector2i, all: Array, open: bool) -> void:
	var p := plan_of(key)
	if world.thing_at(all[0]).get("id", "").ends_with("open") == open:
		return
	if not open:
		for c: Vector2i in all:
			if not _clear_of_people(c):
				return
	for c: Vector2i in all:
		world.take_thing(c)
		world.put_thing(c, {"id": leaf(p) + ("open" if open else ""), "rot": 1 if p["west"] else 0, "owner": 1, "end": c == all[-1] if p.has("camp") else c == p["gate"][-1]})
	Sfx.play("door", gate_at(key), -4.0, 0.7)


func inside(key: Vector2i, pos: Vector2) -> bool:
	return plan_of(key)["rect"].has_point(world.cell_of(pos))


## 지금 들여보내지 않는 까닭. 없으면 빈 글자
func barred(key: Vector2i) -> String:
	var kind: String = plan_of(key)["kind"]
	if kind == "apt" and cycle.is_night:
		return "해 떨어지면 안 열어요. 규칙이에요. 아침에 봐요"
	if kind == "post":
		if cycle.is_night and mood(key) < 4:
			return "야간 통행 금지입니다. 해 뜨면 오십시오"
		if player.vit.infected and player.vit.virus > 10.0:
			return "체온 이상. …뒤로 물러나십시오. 두 번 말 안 합니다"
	if kind == "clinic" and player.vit.infected and player.vit.virus > 18.0:
		return "잠깐만요. 얼굴이 벌겋네요… 열이 있으면 못 들여요. 미안해요"
	if kind == "market" and player.equipped != "fists":
		return "무기 넣고요. 다들 그렇게 해요. 저기 할머니도요"
	if kind in ["army", "post"] and not player.equipped == "fists":
		return "무기부터 집어넣으십시오. 그다음에 엽니다"
	if kind == "post" and mood(key) < 5 and float(here[key].get("search", 0.0)) < INSPECT:
		return ["움직이지 마십시오. 체온 재겠습니다", "소매 걷으십시오. 물린 데 있는지 보겠습니다", "가방 열어 두십시오. 금방 끝납니다"][randi() % 3]
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.get("level") == 0 and z.position.distance_to(gate_at(key)) < 190.0:
			return "지금은 못 열어요! 문 앞부터 치워요!"
	return ""


# ---------------------------------------------------------------- 흐름

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := 0.2 - _tick
	_tick = 0.2
	near = null
	near_box = Vector2i(-1, -1)
	near_gate = Vector2i(-1, -1)
	player.dots = 0
	for key: Vector2i in here.keys():
		if float(of(key)["siege"]) > 0.0:
			_hold(key)
		if here.has(key):
			_watch(key, dt)
	if player.level != 0 or player.dead or player.vehicle != null:
		return
	var best := 84.0
	for s: Survivor in get_tree().get_nodes_in_group("survivors"):
		var d := s.position.distance_to(player.position)
		if d < best and not s.fire and s.duty != "gone":
			best = d
			near = s


func _hush(key: Vector2i, text: String, gap := 5.0) -> void:
	var h: Dictionary = here[key]
	if h["say"] > world.now:
		return
	h["say"] = world.now + gap * world.rush
	var s := _speaker(key)
	if s != null:
		s.say(text)


## 지금 말할 사람: 가장 가까운 보초, 없으면 아무나
func _speaker(key: Vector2i) -> Survivor:
	var best := INF
	var out: Survivor = null
	for s: Variant in here[key]["folk"]:
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			var d: float = s.position.distance_to(player.position) + (0.0 if s.duty == "guard" else 300.0)
			if d < best:
				best = d
				out = s
	return out


func seen(key: Vector2i, reach := 340.0) -> bool:
	for s: Variant in here[key]["folk"]:
		if is_instance_valid(s) and s.position.distance_to(player.position) < reach and world.sight_clear(s.position, player.position, s.over()):
			return true
	return false


func _watch(key: Vector2i, dt: float) -> void:
	var h: Dictionary = here[key]
	var p := plan_of(key)
	if p.has("camp"):
		Inspection.watch(self, key, dt)
		return
	var gate := gate_at(key)
	var d := gate.distance_to(player.position)
	var m := mood(key)
	var within := inside(key, player.position) and player.level == 0
	var gone := player.dead or player.away or player.flying or player.level > 0
	if d < 1500.0:
		of(key)["met"] = true
	var aim := false
	var fire := false
	if gone or _speaker(key) == null:
		h["grace"] = 0.0
	elif within and m < need(key):
		# 담을 넘어 들어온 사람
		aim = true
		h["grace"] += dt
		fire = h["grace"] > (GRACE if m >= 2 else 0.6)
		_hush(key, ["담 넘었다! 안에 있어!", "나가! 당장 나가!"][randi() % 2], 4.0)
		if not h["seen"].has("wall"):
			h["seen"]["wall"] = true
			like(key, -18.0)
	elif m <= 1:
		if d < WARN and seen(key, 700.0):
			aim = true
			var close := d < SHOOT
			h["grace"] = h["grace"] + dt if close else maxf(0.0, h["grace"] - dt * 0.4)
			fire = close and h["grace"] > (GRACE if m == 1 else 0.9)
			_hush(key, words(key, "last" if close else "halt"), 4.5)
		else:
			h["grace"] = maxf(0.0, h["grace"] - dt)
	elif d < 260.0 and not within:
		h["seen"].erase("wall")
		if h["say"] <= world.now and not h["seen"].has("hi"):
			h["seen"]["hi"] = true
			var f := of(key)
			if f["grudge"] != "" and m < 5:
				_hush(key, "%s 사람들한테 퍼 준다면서요. 우리도 귀는 있어요" % f["grudge"], 8.0)
				f["grudge"] = ""
			else:
				_hush(key, words(key, "cool" if m == 2 else ("warm" if m == 3 else "dear")), 8.0)
	elif d > 900.0:
		h["seen"].clear()
	if within and m >= need(key):
		aim = _rules(key, dt)
	# 검문: 무기를 넣고 문 앞에 가만히 서 있으면 돼요
	if within:
		h["search"] = INSPECT
	elif d < NEAR_GATE and player.equipped == "fists" and not player.moving:
		h["search"] = float(h.get("search", 0.0)) + dt
	elif d > 420.0:
		h["search"] = 0.0
	for s: Variant in h["folk"]:
		if is_instance_valid(s):
			s.aim = aim and (s.gun or s.duty == "guard")
			s.fire = fire
	# 문
	# 궤도차는 빨라서 멀리서부터 알아보고 열어요
	var rolling := player.vehicle != null and player.vehicle.kind in Railcar.KINDS
	var by_gate := d < NEAR_GATE * (4.0 if rolling else 1.0) and player.level == 0 and not gone
	if by_gate and player.vehicle == null:
		near_gate = key
	var want := false
	if by_gate and within:
		want = true                  # 나가는 사람은 안 막아요
	elif by_gate and m >= need(key):
		var why := barred(key)
		want = why == ""
		if why != "":
			_hush(key, why, 7.0)
	elif gate_open(key) and d < NEAR_GATE + 40.0 and not gone:
		want = true
	if want != gate_open(key):
		set_gate(key, want)
	if not within and player.level == 0 and player.vehicle == null and (world.center_of(p["box"]).distance_to(player.position) < 74.0 or p.has("box2") and world.center_of(p["box2"]).distance_to(player.position) < 74.0):
		near_box = key


## 안에서 지킬 것. 어기는 중이면 true (총을 겨눠요)
func _rules(key: Vector2i, dt: float) -> bool:
	var h: Dictionary = here[key]
	var kind: String = plan_of(key)["kind"]
	var bad := ""
	match kind:
		"army", "post":
			if player.equipped != "fists":
				bad = "무기 집어넣으십시오. 지금!"
		"market":
			if player.equipped != "fists":
				bad = "총이든 칼이든 넣어요. 장사하는 데예요"
		"dark":
			if player.has_light():
				bad = "불! 불 꺼!"
		"faith":
			if cycle.darkness > 0.5 and player.has_light():
				bad = "불 꺼요! 불빛은 저들을 부릅니다"
		"clinic":
			if player.sprinting:
				bad = "뛰지 마세요! 환자들 놀라요"
	if bad == "":
		h["rule"] = maxf(0.0, h["rule"] - dt)
		return false
	_hush(key, bad, 3.5)
	h["rule"] += dt
	if h["rule"] > 6.0:
		h["rule"] = 0.0
		like(key, -7.0)
		_hush(key, "말로 해서는 안 되겠네요", 1.0)
	return h["rule"] > 1.5 and kind != "clinic"


## 요새 안의 상자나 가구에서 물건을 꺼냈을 때 (player.gd). 누가 보고 있으면 도둑질이에요
func took(cell: Vector2i) -> void:
	for key: Vector2i in here:
		if not plan_of(key)["rect"].has_point(cell):
			continue
		if seen(key):
			like(key, -26.0)
			here[key]["say"] = 0.0
			_hush(key, ["그거 내려놔요. …믿었는데.", "도둑이야! 저 사람 잡아!"][int(mood(key) < 3)], 6.0)
		else:
			of(key)["trust"] = of(key)["trust"] - 5.0        # 나중에 비어 있는 걸 알아채요
			of(key)["power"] = maxf(1.0, of(key)["power"] - 3.0)


## 검문소 안에 세워 둔 차에 올라탔을 때 (player.gd)
func drove(v: Vehicle) -> void:
	for key: Vector2i in here:
		if plan_of(key)["kind"] != "post" or v.used or not String(v.id).begins_with("%d,%d," % [key.x, key.y]) or not seen(key, 700.0):
			continue
		like(key, -70.0)
		here[key]["say"] = 0.0
		_hush(key, ["차에서 내려! 내리라고!", "군용 차량 탈취다! 문 막아!"][randi() % 2], 4.0)


## 켜 둔 조명등의 자리 (main.gd). 발전차가 있는 검문소만 밤에도 환해요
func floodlights() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for key: Vector2i in here:
		var p := plan_of(key)
		if p.has("lamps"):
			for c: Vector2i in p["lamps"]:
				if world.center_of(c).distance_to(player.position) < 3200.0 and not world.thing_at(c).is_empty():
					out.append(c)
		elif p["kind"] == "post" and gate_at(key).distance_to(player.position) < 3200.0:
			for a: int in [13, 20]:
				for d: int in [4, 21, 37]:
					var c := Traces.spot(p, d, a)
					if world.thing_at(c).get("id", "") == "lightpost":
						out.append(c)
	return out


## 요새의 침대에 누우려 할 때. 안 되는 까닭
func no_bed(cell: Vector2i) -> String:
	for key: Vector2i in here:
		if plan_of(key)["rect"].has_point(cell) and mood(key) < 5:
			return "아직 자고 가라는 말은 못 들었다"
	return ""


# ---------------------------------------------------------------- 말 걸기

func hint() -> String:
	if near_box.x >= 0:
		return "E: 상자에 두고 가기"
	if near != null and is_instance_valid(near):
		if near.fort.x < 0 or mood(near.fort) >= 2:
			return "E: 말 걸기"
	elif near_gate.x >= 0 and mood(near_gate) >= 2:
		return "E: 말 걸기"
	return ""


func touch() -> bool:
	if hint() == "":
		return false
	if near_box.x >= 0:
		main.open_ask(BoxAsk.new(self, near_box))
		return true
	if near != null and is_instance_valid(near) and near.fort.x < 0:
		return false
	var key := near.fort if near != null and is_instance_valid(near) else near_gate
	var s := near if near != null and is_instance_valid(near) else _speaker(key)
	if s == null:
		return false
	main.open_ask(FortAsk.new(self, key, s))
	return true


## 물건을 건네요. 반기는 것이면 믿음과 힘이 돼요. 하루에 너무 많이 주면 덜 반가워해요
func give(key: Vector2i, item: String, n: int) -> void:
	var worth: float = (34.0 if item == "smokecan" else float(KINDS[plan_of(key)["kind"]]["wants"].get(item, 1.0))) * n
	if item == "smokecan":
		light(key, n)
	var f := of(key)
	var k: float = 1.0 / (1.0 + f["given"] / 60.0)
	f["given"] += worth
	feed(key, worth)
	like(key, worth * 0.3 * k, true)


## 내가 가진 것 가운데 이 요새가 반기는 것들
func offers(key: Vector2i) -> Array:
	return (["smokecan"] + KINDS[plan_of(key)["kind"]]["wants"].keys()).filter(func(i: String) -> bool: return player.get_item(i) > 0)


## 곁에 있는, 돌봐 줄 만한 사람
func hurt_friend(key: Vector2i) -> Friend:
	for f: Friend in main.company.all():
		if not f.inside and f.health < 60.0 and (f.position.distance_to(gate_at(key)) < 260.0 or inside(key, f.position)):
			return f
	return null


func stray_friend(key: Vector2i) -> Friend:
	for f: Friend in main.company.all():
		if not f.inside and (f.position.distance_to(gate_at(key)) < 260.0 or inside(key, f.position)):
			return f
	return null


## 편지를 보낼 만한 다른 요새
func pen_pal(key: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var far := INF
	for k: Vector2i in all_keys():
		if k != key and alive(k):
			var d := Vector2(k - key).length() * (0.6 if rivals(k, key) else 1.0)
			if d < far:
				far = d
				best = k
	return best if far < 40.0 else Vector2i(-1, -1)


## 전체 지도에 남는 표시: 만난 요새와 편지를 받을 곳
func marks() -> Array:
	var out := []
	for key: Vector2i in state:
		var f: Dictionary = state[key]
		if f["met"] or f.get("told", false) or f.get("known", false):
			out.append([Vector2(Subway.above(plan_of(key)["gate"][0])), ("무너진 " if f["ruined"] else "") + title(key)])
	return out


class BoxAsk extends Ask:
	var forts: Forts
	var key: Vector2i

	func _init(f: Forts, k: Vector2i) -> void:
		forts = f
		key = k

	func text() -> String:
		var out: Array[String] = ["문 앞의 상자", "", "안쪽에서 누가 지켜본다. 두고 물러나라는 뜻 같다.", ""]
		var list := forts.offers(key)
		if list.is_empty():
			out.append("이 사람들이 반길 만한 것이 없다.")
			out.append("%s 같은 걸 찾는 눈치다." % ", ".join(Forts.KINDS[forts.plan_of(key)["kind"]]["wants"].keys().slice(0, 4).map(func(i: String) -> String: return Gear.label(i))))
		for i in mini(9, list.size()):
			out.append("  %d   %s 두고 가기      (가진 것 %d)" % [i + 1, Gear.label(list[i]), player.get_item(list[i])])
		out.append_array(["", "Shift와 함께 누르면 다섯 개씩      E: 닫기"])
		return "\n".join(out)

	func pressed(n: int, shift: bool) -> String:
		var list := forts.offers(key)
		if n < 1 or n > list.size():
			return ""
		var item: String = list[n - 1]
		var many := mini(5 if shift else 1, player.get_item(item))
		player.add_item(item, -many)
		forts.give(key, item, many)
		Sfx.play("pickup", player.position, -4.0)
		return "%s 상자에 넣었다" % Items.ko(Gear.label(item), "을를")

	func alive() -> bool:
		var p := forts.plan_of(key)
		return minf(forts.world.center_of(p["box"]).distance_to(player.position), forts.world.center_of(p.get("box2", p["box"])).distance_to(player.position)) < 100.0 and forts.alive(key)


class FortAsk extends Ask:
	var forts: Forts
	var key: Vector2i
	var s: Survivor
	var side := ""
	var line := ""

	func _init(f: Forts, k: Vector2i, one: Survivor) -> void:
		forts = f
		key = k
		s = one
		var st := f.of(k)
		var m := f.mood(k)
		if one.kid > 0:
			line = Forts.KID_SAYS[randi() % Forts.KID_SAYS.size()]
			if f.main.choices.opening(k, one) != "":
				line = f.main.choices.opening(k, one)
			return
		line = f.words(k, "cool" if m == 2 else ("warm" if m == 3 else "dear"))
		if st["power"] < 20.0 and not f.plan_of(k).has("posts"):
			line = ["며칠째 제대로 못 먹었어요. 망루 설 사람도 없고요.", "솔직히 말할게요. 오래 못 버텨요."][randi() % 2]
		if f.main.choices.opening(k, one) != "":
			line = f.main.choices.opening(k, one)

	func label(item: String, n: int) -> String:
		return Gear.label(item) + (" %d" % n if n > 1 else "")

	func acts() -> Array:
		var st := forts.of(key)
		var m := forts.mood(key)
		var kind: String = forts.plan_of(key)["kind"]
		var out := []
		if side == "":
			out = forts.main.choices.fort_acts(self)
		if s.kid > 0:
			return out + _kid_acts(st)
		if side == "trade":
			for e: Array in st["stock"]:
				out.append(["%s  →  %s" % [label(e[2], int(e[3])), label(e[0], int(e[1]))], _swap.bind(e), "가진 것 %d" % player.get_item(e[2])])
			out.append(["다른 이야기", func() -> void: side = ""])
			return out
		var w: Dictionary = st["wish"]
		if not w["done"]:
			if player.get_item(w["item"]) >= int(w["n"]):
				out.append(["부탁한 %s 건네기" % label(w["item"], int(w["n"])), func() -> void:
					player.add_item(w["item"], -int(w["n"]))
					w["done"] = true
					forts.give(key, w["item"], int(w["n"]))
					forts.like(key, 7.0, true)
					player.vit.cheer(6.0)
					line = ["정말 가져왔네요. …고마워요.", "이걸로 며칠은 버텨요. 안 잊을게요."][randi() % 2]])
			else:
				out.append(["뭐가 필요한지 묻기", func() -> void:
					line = "%s. 그것만 있으면 숨통이 트이겠어요." % label(w["item"], int(w["n"]))])
		if m >= 3 and not st["stock"].is_empty():
			out.append(["물건 바꾸기", func() -> void: side = "trade"])
		var f := forts.hurt_friend(key)
		if f != null and int(st["care"]) != forts.cycle.day:
			out.append(["다친 %s 봐 달라고 하기" % Items.ko(f.who, "을를"), func() -> void:
				st["care"] = forts.cycle.day
				f.health = Friend.FULL
				f.bond = minf(100.0, f.bond + 8.0)
				forts.like(key, 13.0)
				line = "일단 앉혀요. …사람을 버리고 다니는 사람은 아니네요."])
		var one := forts.stray_friend(key)
		if one != null and m >= 2:
			out.append(["%s 여기서 지내게 해 달라고 하기" % Items.ko(one.who, "을를"), func() -> void:
				forts.like(key, 16.0, true)
				forts.of(key)["power"] = minf(100.0, forts.of(key)["power"] + 12.0)
				st["dead"] = int(st["dead"]) - 1
				one.say("여기라면 살 수 있을 것 같아요. 고마웠어요")
				if not one.cargo.is_empty():
					forts.world.drop_loot(forts.world.cell_of(player.position), 0, one.cargo)
				one.give_back()
				forts.main.company.gone(one)
				one.queue_free()
				player.vit.cheer(10.0)
				line = "손이 하나 늘었네요. 잘 돌볼게요."])
		var mail: Array = _mail()
		if not mail.is_empty():
			out.append(["편지 건네기", func() -> void:
				var from: Vector2i = mail[0]
				forts.of(from)["letter"] = []
				forts._make_peace(from, key)
				forts.like(from, 9.0)
				forts.like(key, 9.0)
				st["grudge"] = ""
				line = "…저쪽에서 먼저 편지를 다 쓰네요. 알겠어요. 우리도 총은 내릴게요."])
		elif m >= 3 and st["letter"].is_empty() and forts.pen_pal(key).x >= 0 and not st.get("peace", []).has("%d,%d" % [forts.pen_pal(key).x, forts.pen_pal(key).y]):
			out.append(["전할 말이 있는지 묻기", func() -> void:
				var to := forts.pen_pal(key)
				st["letter"] = [to.x, to.y]
				forts.of(to)["told"] = true
				line = "%s에 이 편지를 전해 줄래요? 사이가 좋진 않지만… 언제까지 이러겠어요. 지도에 표시해 줄게요." % forts.title(to)])
		if kind == "crew" and m >= 4 and not Railcar.can_make(player):
			out.append(["선로에서 굴릴 만한 게 있는지 묻기", func() -> void:
				Railcar.teach(player)
				Sfx.play("levelup")
				line = "…도면이라면 아직 있어. 잃어버린 줄 알았는데 서랍 뒤로 넘어가 있더라고. 이리 와. 한 번만 보여 줄 거야. 손잡이, 크랭크, 축. 재료는 네가 구해."])
		if m >= 4:
			_favors(kind, st, out)
		if m >= 5 and forts.cycle.day - int(st["lent"]) >= 5:
			out.append(["같이 갈 사람이 있는지 묻기", func() -> void:
				if forts.main.company.mates().size() >= Company.MOST:
					line = "벌써 일행이 많잖아요."
					return
				st["lent"] = forts.cycle.day
				var g: Friend = forts.main.company.meet(player.position, false)
				g.bond = 50.0
				forts.of(key)["power"] = maxf(5.0, forts.of(key)["power"] - 8.0)
				line = "%s 가고 싶대요. 꼭 살려서 데려다줘요." % Items.ko(g.who, "이가")])
		out.append(["지킬 것을 묻기", func() -> void: line = Forts.KINDS[kind]["rule"]])
		if m >= 2:
			out.append(["다른 사람들 소식 묻기", _rumor])
			if player.get_item("smokecan") > 0:
				out.append(["기피제 통 건네기", func() -> void:
					player.add_item("smokecan", -1)
					forts.give(key, "smokecan", 1)
					Sfx.play("pickup", player.position, -4.0)
					line = ["이걸… 어디서 났어요? 아니, 됐어요. 고마워요. 오늘은 다들 자겠네요.", "당장 묻을게요. 나흘은 가요. 나흘이면 많은 거예요."][randi() % 2]])
			out.append(["담 밑의 통이 무엇인지 묻기", func() -> void:
				var left := float(st["smoke"])
				line = "숲에서 온 사람들이 주고 갔어요. 타는 동안은 그것들이 담까지 안 온다고요. 정말이더라고요. 꿀 냄새가 나는 사람들이었어요." if left > Forts.SMOKE_LOW else ("거의 다 탔어요. 들어 보면 가벼워요. 그 사람들이 다시 오지 않으면… 모르겠네요." if left > 0.0 else "꺼졌어요. 어젯밤부터 그것들이 담을 긁어요. 그 숲 사람들, 어디 사는지 알아요?")])
		return out

	## 아이에게 말을 걸면
	func _kid_acts(st: Dictionary) -> Array:
		var out := []
		var snack := ""
		for id: String in ["driedfruit", "milk", "can", "ramen", "food"]:
			if snack == "" and player.get_item(id) > 0:
				snack = id
		if snack != "":
			out.append(["%s 쥐여 주기" % Items.ko(Gear.label(snack), "을를"), func() -> void:
				player.add_item(snack, -1)
				forts.feed(key, 6.0)
				forts.like(key, 3.0)
				player.vit.cheer(4.0)
				line = ["반은 동생 줄 거예요.", "이거 진짜 저 주는 거예요? 진짜로요?", "…아껴 먹을게요. 열 번에 나눠서요."][randi() % 3]])
		if int(st.get("tale", 0)) != forts.cycle.day:
			out.append(["옛날이야기 해 주기", func() -> void:
				st["tale"] = forts.cycle.day
				player.vit.cheer(14.0)
				player.vit.stress = maxf(0.0, player.vit.stress - 25.0)
				forts.like(key, 4.0)
				line = ["그래서요? 그래서 어떻게 됐어요?", "거짓말. 지하철이 진짜로 밤에도 다녔어요?", "내일도 해 줄 거죠? 약속이에요."][randi() % 3]])
		out.append(["더 들어 주기", func() -> void: line = Forts.KID_SAYS[randi() % Forts.KID_SAYS.size()]])
		return out

	## 요새마다 다른 도움. 하루에 한 번이에요
	func _favors(kind: String, st: Dictionary, out: Array) -> void:
		if int(st["talked"]) == forts.cycle.day:
			return
		var what: String = {"apt": "씻고 물 채우기", "army": "탄약 나눠 달라고 하기", "clinic": "진료받기", "farm": "밥 한 끼 얻어먹기", "faith": "같이 앉아 있기", "post": "보급품 나눠 달라고 하기", "orphan": "아이들과 놀아 주기", "market": "국밥 한 그릇 얻어먹기", "crew": "공구 빌려 손보기", "dark": "어둠 속에 같이 앉아 있기"}[kind]
		out.append([what, _favor.bind(kind, st)])

	func _favor(kind: String, st: Dictionary) -> void:
		st["talked"] = forts.cycle.day
		match kind:
			"apt":
				player.vit.dirt = 0.0
				player.vit.thirst = 0.0
				player.vit.cheer(8.0)
				player.add_item("water", 2)
				line = "물탱크가 아직 살아 있어요. 따뜻하진 않지만요."
			"army":
				player.add_item("ammo:9mm", 6)
				player.add_item("ammo:rifle", 3)
				line = "많이는 못 드립니다. 헛쏘지 마십시오."
			"post":
				player.add_item("ammo:9mm", 10)
				player.add_item("ammo:rifle", 8)
				player.add_item("can", 2)
				line = "보급대장에는 안 적겠습니다. 몸조심하십시오."
			"clinic":
				for id: String in player.wounds:
					player.wounds[id]["band"] = true
					player.wounds[id]["bleed"] = 0.0
					player.wounds[id]["sev"] *= 0.4
				player.vit.clean("")
				if player.vit.infected:
					player.vit.virus *= 0.6
					player.vit.antibody += 12.0
				line = "움직이지 말아요. …됐어요. 며칠은 무리하지 말고요."
			"orphan":
				player.vit.cheer(24.0)
				player.vit.stress = maxf(0.0, player.vit.stress - 45.0)
				line = "애들이 저렇게 웃는 거, 오랜만에 들었어요. 담 밖까지 들릴까 봐 조마조마했지만요."
			"market":
				player.hunger = maxf(0.0, player.hunger - 48.0)
				player.vit.warm_up()
				player.vit.cheer(9.0)
				line = "고기는 묻지 말고 먹어요. …농담이에요. 통조림이에요."
			"crew":
				player.add_item("part", 1)
				player.add_item("scrap", 4)
				player.gain_tree_xp("engineer", 20.0)
				line = "연장은 쓰고 제자리에. 남은 쇳조각은 가져가."
			"dark":
				player.vit.stress = maxf(0.0, player.vit.stress - 55.0)
				player.vit.cheer(12.0)
				line = "들려? 아무 소리도 안 나지. 그 소리 들으러 다들 여기 있는 거야."
			"farm":
				player.hunger = maxf(0.0, player.hunger - 55.0)
				player.vit.cheer(9.0)
				line = "찬은 없지만 많이 먹어요. 우리 밭에서 난 거예요."
			"faith":
				player.vit.cheer(26.0)
				player.vit.stress = maxf(0.0, player.vit.stress - 40.0)
				line = "아무 말 안 해도 돼요. 같이 앉아 있으면 돼요."

	func _mail() -> Array:
		for k: Vector2i in forts.state:
			if forts.state[k]["letter"] == [key.x, key.y] or forts.state[k]["letter"] == [float(key.x), float(key.y)]:
				return [k]
		return []

	func _swap(e: Array) -> void:
		if player.get_item(e[2]) < int(e[3]):
			line = "그걸로는 모자라요. 우리도 빠듯해서요."
			return
		if Gear.is_single(e[0]) and player.get_item(e[0]) > 0:
			line = "그건 벌써 갖고 있잖아요."
			return
		player.add_item(e[2], -int(e[3]))
		player.add_item(e[0], int(e[1]))
		player.gain_tree_xp("trade", 6.0)
		forts.of(key)["stock"].erase(e)
		forts.feed(key, 10.0)
		forts.like(key, 2.0, true)
		Sfx.play("pickup", player.position, -4.0)
		line = "좋아요. 서로 손해는 아니네요."

	func _rumor() -> void:
		var pick := []
		for k: Vector2i in forts.all_keys():
			if k != key and Vector2(k - key).length() < 45.0:
				pick.append(k)
		if pick.is_empty():
			line = "글쎄요. 요즘은 라디오도 조용해요."
			return
		pick.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - key).length_squared() < Vector2(b - key).length_squared())
		var k: Vector2i = pick[randi() % mini(3, pick.size())]
		var st := forts.of(k)
		var where := forts.bearing(forts.gate_at(key), forts.gate_at(k))
		if not forts.alive(k):
			line = "%s에 %s 있었죠. 며칠 전부터 연기가 안 보여요." % [where, Items.ko(forts.title(k), "이가")]
		elif forts.rivals(k, key):
			line = "%s에 %s 있어요. 그쪽 이야기는 하고 싶지 않네요." % [where, Items.ko(forts.title(k), "이가")]
		else:
			line = "%s에 %s 있어요. %s" % [where, Items.ko(forts.title(k), "이가"), "꽤 커졌다던데요." if int(st["size"]) > 1 else "처음엔 상자에 뭐라도 두고 물러나요. 우리가 그랬듯이요."]
		st["told"] = true

	func text() -> String:
		var out: Array[String] = ["%s  ·  %s" % [s.who + (" (아이)" if s.kid > 0 else ""), forts.title(key)], "", "\"%s\"" % line, ""]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		if not is_instance_valid(s) or s.is_queued_for_deletion() or s.fire or not forts.alive(key):
			return false
		return s.position.distance_to(player.position) < 130.0 or forts.gate_at(key).distance_to(player.position) < 150.0


## 어느 쪽으로 얼마나 (화면에 보이는 방향으로 말해요)
func bearing(from: Vector2, to: Vector2) -> String:
	var deep := Subway.DEEP * 64.0 * WorldMap.TILE      # 땅속은 바로 위의 자리로 쳐요
	var v := to + Vector2(0, deep if to.y < 0.0 else 0.0) - from - Vector2(0, deep if from.y < 0.0 else 0.0)
	var a := Vector2(v.x - v.y, (v.x + v.y) * 0.5).angle()
	var way: String = ["동쪽", "남동쪽", "남쪽", "남서쪽", "서쪽", "북서쪽", "북쪽", "북동쪽"][posmod(roundi(a / (PI / 4.0)), 8)]
	var far := v.length() / (WorldMap.TILE * 64.0)
	return "%s으로 %s" % [way, "조금 가면 되는 데" if far < 6.0 else ("한참 걸어야 하는 데" if far < 16.0 else "차로 가야 하는 데")]


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	var out := {}
	for key: Vector2i in state:
		out["%d,%d" % [key.x, key.y]] = state[key]
	return {"state": out, "news": news.map(func(n: Array) -> Array: return [n[0], n[1], n[2].x, n[2].y])}


func from_save(d: Dictionary) -> void:
	state.clear()
	plans.clear()
	var saved: Dictionary = d.get("state", {})
	for id: String in saved:
		var at := id.split(",")
		var key := Vector2i(int(at[0]), int(at[1]))
		if plan_of(key).is_empty():
			continue
		of(key).merge(saved[id], true)
	news = d.get("news", []).map(func(n: Array) -> Array: return [int(n[0]), String(n[1]), Vector2i(int(n[2]), int(n[3]))])
	settle()
