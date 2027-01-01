class_name Experts
extends Node
## 내 쉘터에 데려와 같이 사는 전문가들. 지도 어딘가에 저마다 어울리는 곳에 한 사람씩 숨어 있어요.
## 찾아가서 부탁을 들어주면 따라나서고(friend.gd), 침상을 내주면 눌러앉아 제 일을 해요(resident.gd, bonds.gd).
##   날마다 만들어 두는 것(MAKES), 하루에 한 번 해 주는 일(serve), 있기만 해도 달라지는 것(has를 쓰는 곳들), 저마다의 싸움(ARMS)
## 쉘터가 뚫리면 안에 있던 사람은 모두 좀비에게 물려 죽을 수 있어요. 죽으면 며칠 뒤 같은 일을 하는 다른 사람이 다른 곳에 나타나고, 또 찾아가야 해요.
## 누구인지는 이름으로 알아요: NAMES에 든 이름은 다른 데서 안 써요.

const ORDER: Array[String] = ["hunter", "madsci", "gunsmith", "fighter", "mechanic", "surgeon", "cook", "carpenter", "farmer", "signal"]
const NAMES := {
	"hunter": ["무열", "석호", "단비", "우람", "솔찬"], "madsci": ["라온", "명석", "이채", "태을", "소린"], "gunsmith": ["철민", "하진", "도건", "규리", "범수"],
	"fighter": ["천일", "은결", "강산", "비호", "무진"], "mechanic": ["만복", "두리", "재윤", "창수", "보람"], "surgeon": ["세영", "유진", "한결", "지수", "윤재"],
	"cook": ["덕배", "미옥", "소담", "춘식", "향미"], "carpenter": ["목현", "판석", "나리", "대길", "옥분"], "farmer": ["순자", "봉길", "이삭", "말숙", "누리"],
	"signal": ["승태", "아람", "진솔", "예준", "다온"],
}
## at = 숨어 있을 만한 곳(places.gd), need = 부탁하는 것, icon = 하는 일의 그림, hold = 손에 든 것, gift = 같이 다닐 때의 재주
## sign = 가까이 가면 들리는 것, first/ask/thanks/come/full = 하는 말, does = 창에 적는 설명, tales = 지난 이야기, keep = 침상 밑에 있는 것
const JOBS := {
	"hunter": {"name": "수렵꾼", "icon": "ammo:arrow", "gift": "scout", "hold": "bowrecurve", "coat": "5c6440", "pants": "4a4234", "hat": "4e4a34",
		"at": ["lodge", "am_campsite"], "need": {"rope": 2, "wire": 3},
		"sign": "어디선가 활시위를 튕기는 소리가 난다", "does": "날마다 고기와 가죽을 들고 온다. 담 너머로 소리 없이 활을 쏜다",
		"first": "쉿. 저쪽 덤불에 노루가 있었는데, 당신 발소리에 갔어요.", "ask": "올무를 놓을 밧줄하고 철사가 떨어졌어요. 그것만 구해 주면 따라갈게요. 산에는 이제 혼자 있기 싫어요.",
		"thanks": "매듭을 묶을 줄 아는 사람이 고른 밧줄이네요. 짐은 벌써 쌌어요.", "tales": ["할아버지는 총을 싫어했어요. 짐승이 놀라서 죽는 건 사냥이 아니래요.", "그것들은 사슴처럼 물가로 모여요. 목이 마른 게 아니라 버릇이 남아서요.", "산에서 제일 무서운 건 조용한 날이에요. 새가 안 우는 날."], "keep": "깃을 새로 단 화살 세 대. 촉마다 이름이 새겨져 있다"},
	"madsci": {"name": "미친 박사", "icon": "venom", "gift": "nurse", "hold": "", "coat": "dfe0d2", "pants": "4a4a52", "hair": "c9c6ba",
		"at": ["uc_yard", "uc_back", "hospital"], "need": {"rotten": 2, "glassbottle": 2},
		"sign": "창 안쪽에서 유리병 부딪는 소리와 혼잣말이 새어 나온다", "does": "아침마다 정체 모를 약을 만들어 둔다. 몸에 바르는 냄새로 무리가 덜 몰려온다",
		"first": "움직이지 마세요! …아, 숨을 쉬네. 실망이에요. 아니, 다행이라고요.", "ask": "썩은 음식하고 빈 유리병이요. 묻지 말고요. 과학이에요.",
		"thanks": "완벽해요. 이 냄새. 이 색깔. 실험실을 옮깁시다, 당신 집으로.", "tales": ["학교에서 잘렸어요. 쥐가 저를 따라다녀서요. 쥐는 억울하대요.", "그것들은 냄새로 우리를 찾아요. 그러니까 우리가 냄새를 고르면 돼요.", "약이 안 터지면 성공이에요. 터지면 발견이고요."], "keep": "이름표가 붙은 유리병 열두 개. 마지막 병에는 '나'라고 적혀 있다"},
	"gunsmith": {"name": "총기 전문가", "icon": "w:m4", "gift": "fighter", "hold": "m4", "coat": "3f4650", "pants": "33363c", "hat": "2f3236",
		"at": ["police", "hq_cop", "sheriffs"], "need": {"part": 5, "scrap": 6},
		"sign": "노리쇠를 당겼다 놓는 소리가 또렷하게 들린다", "does": "날마다 탄을 만들고, 들고 온 총을 새것처럼 손본다. 포탑이 더 세게, 덜 쏘고 맞힌다",
		"first": "총구 내려요. 안전장치 풀렸어요. …됐어요, 이제 말해요.", "ask": "작업대째 옮길 거예요. 부품 다섯, 고철 여섯. 그거면 어디서든 총이 돌아가요.",
		"thanks": "나사산이 살아 있네. 물건 볼 줄 아네요. 가요.", "tales": ["서장님이 무기고 열쇠를 저한테 줬어요. 자기가 물리기 전에요.", "총은 거짓말을 안 해요. 안 닦으면 안 나가고, 닦으면 나가요.", "마지막 한 발은 늘 남겨 둬요. 누구 건지는 안 정했어요."], "keep": "기름 먹인 천에 싼 탄 한 발"},
	"fighter": {"name": "무술가", "icon": "w:woodspear", "gift": "fighter", "hold": "", "coat": "e2ddcf", "pants": "e2ddcf", "band": true,
		"at": ["tm_hall", "tm_foot", "am_court", "chinatown"], "need": {}, "bare": 3,
		"sign": "일정한 박자로 나무를 치는 소리가 난다", "does": "아침마다 무기 쓰는 법을 가르친다. 쉘터 사람들이 모두 더 세게 싸운다",
		"first": "신발 벗고 들어와요. …농담이에요. 신은 채로 있어요, 뛰어야 할지도 모르니까.", "ask": "맨손으로 셋을 쓰러뜨리고 와요. 무기 뒤에 숨는 사람하고는 같이 못 살아요.",
		"thanks": "주먹이 까졌네요. 됐어요. 그 손이면 믿을 수 있어요.", "tales": ["제자가 스물이었어요. 도장 문을 안에서 잠근 게 저예요.", "넘어지는 법부터 배워요. 다들 때리는 법부터 묻지만요.", "숨이 차면 숫자를 세요. 저는 아직 백까지 가 본 적이 없어요. 늘 그 전에 끝나서."], "keep": "하얀 띠 스무 개. 하나하나 이름이 적혀 있다"},
	"mechanic": {"name": "메카닉", "icon": "wrench", "gift": "porter", "hold": "crowbar", "coat": "2f4f7a", "pants": "2f4f7a", "hat": "8a3a2c",
		"at": ["am_junk", "am_gas", "auto_a"], "need": {"wrench": 1, "part": 3},
		"sign": "쇠를 두드리는 소리와 욕설이 번갈아 들린다", "does": "세워 둔 차를 날마다 손보고 부품을 모은다. 발전기가 기름을 덜 먹는다",
		"first": "시동 소리만 들어도 알아요. 당신 차, 오래 못 가요. 차 없다고요? 그럼 신발이요.", "ask": "제 렌치를 누가 집어 갔어요. 렌치 하나하고 부품 셋. 빈손으로는 어디 안 가요.",
		"thanks": "손에 딱 붙네. 좋아요, 뭐부터 고칠까요?", "tales": ["막차가 끊긴 날에 버스를 고치고 있었어요. 다 고쳤어요. 탈 사람이 없었죠.", "차는 사람보다 솔직해요. 아프면 소리를 내거든요.", "언젠가 비행기도 고쳐 볼 거예요. 설명서는 있어요. 왼쪽 날개까지만."], "keep": "비행기 정비 설명서. 뒷장이 뜯겨 나갔다"},
	"surgeon": {"name": "외과 의사", "icon": "bandage", "gift": "nurse", "hold": "", "coat": "6fa59c", "pants": "6fa59c", "hat": "6fa59c",
		"at": ["am_care", "hospital"], "need": {"bandage": 4, "disinfect": 2},
		"sign": "누가 낮은 목소리로 괜찮다고 거듭 말하고 있다", "does": "하루에 한 번 상처를 모두 꿰맨다. 쓰러진 사람을 절반은 살려 낸다",
		"first": "다친 데부터 보여 줘요. 인사는 그다음에 하고요.", "ask": "붕대 넷, 소독약 둘. 그게 있어야 다음 사람을 살려요. 당신일 수도 있고요.",
		"thanks": "고마워요. 이걸로 적어도 두 사람은 더 살아요. 병실은 어디예요?", "tales": ["마지막 수술이 끝나고 나오니까 복도에 아무도 없었어요. 환자는 살았는데요.", "손 떨리는 건 괜찮아요. 떨리는 걸 알면 돼요.", "이름을 물어보고 꿰매요. 이름을 알면 바늘이 덜 아파요. 저한테요."], "keep": "병원 이름표. 뒤에 사람 이름이 빼곡하다"},
	"cook": {"name": "요리사", "icon": "soup", "gift": "porter", "hold": "knife", "coat": "ece9df", "pants": "3c3a38", "hat": "f2efe6",
		"at": ["chinatown", "koreatown", "am_rest", "hb_street"], "need": {"meat": 2, "veg": 2, "water": 2},
		"sign": "이 난리 통에 파 볶는 냄새가 난다", "does": "날마다 따뜻한 음식을 해 둔다. 같은 재료로 두 배를 먹여서 굶는 사람이 줄어든다",
		"first": "앉아요. 서서 먹는 사람한테는 안 줘요.", "ask": "고기 둘, 채소 둘, 물 두 병. 냄비는 있어요. 먹을 사람이 없어서 그렇지.",
		"thanks": "이걸로 넷은 먹어요. 가면 몇 명이나 있어요? 많을수록 좋은데.", "tales": ["가게 간판 불을 아직 안 껐어요. 전기는 끊겼지만 스위치는 올려 뒀거든요.", "소금은 눈물하고 농도가 같아요. 그래서 간이 맞는 거예요.", "맛없다고 한 손님이 하나 있었어요. 그 사람도 살아 있으면 좋겠네요."], "keep": "손때 묻은 칼 한 자루와 가게 열쇠"},
	"carpenter": {"name": "목수", "icon": "w:hammer", "gift": "porter", "hold": "hammer", "coat": "a8743c", "pants": "4f5a68", "hat": "d8a83a",
		"at": ["cs_shell", "mills"], "need": {"nails": 12, "plank": 6},
		"sign": "망치 소리가 난다. 세 번 치고 한 번 쉰다", "does": "밤새 상한 담과 문, 벽을 아침마다 고쳐 놓는다. 판자와 못도 챙겨 둔다",
		"first": "거기 밟지 마요, 아직 못 안 박았어요. …이 건물, 다 지으면 오려고 했는데.", "ask": "못 열둘, 판자 여섯. 그거면 당신 집 문짝부터 다시 달아 줄게요. 안 봐도 알아요, 삐걱거리죠?",
		"thanks": "결이 고르네. 이런 판자면 집이 백 년은 가요.", "tales": ["십팔 층까지 올렸어요. 십구 층은 이제 하늘이 지어야죠.", "벽은 미는 쪽이 아니라 버티는 쪽을 보고 세우는 거예요.", "집 짓는 사람은 제 집이 없어요. 여기가 처음이에요."], "keep": "몽당연필 한 줌과 접힌 도면. 창문이 많은 작은 집이다"},
	"farmer": {"name": "농부", "icon": "veg", "gift": "porter", "hold": "shovel", "coat": "8a5a4a", "pants": "46586e", "hat": "d8c27a",
		"at": ["ranch", "heart_18", "heart_27", "heart_24", "heart_8", "heart_14"], "need": {"water": 3, "seed_potato": 1},
		"sign": "흙을 고르는 소리가 난다. 서두르지 않는 소리다", "does": "텃밭을 혼자 다 돌보고 날마다 거둔 것을 나눈다. 씨앗도 받아 둔다",
		"first": "밭고랑 밟지 말고 돌아서 와요. 그렇지, 잘하네.", "ask": "물 세 병하고 씨감자 하나만 있으면 돼요. 땅은 어디든 있으니까.",
		"thanks": "싹이 튼 놈으로 가져왔네. 그럼 가서 심어야지, 뭐 해요.", "tales": ["그것들은 밭을 안 밟아요. 이상하죠. 사람은 밟는데.", "비 오는 날은 쉬는 날이에요. 세상이 끝나도 그건 안 바뀌어요.", "작년에 심은 마늘이 올라왔어요. 심은 사람은 없는데."], "keep": "씨앗 봉투들. 하나에는 '내년 봄'이라고만 적혀 있다"},
	"signal": {"name": "무전병", "icon": "radio", "gift": "scout", "hold": "pistol", "coat": "5a6242", "pants": "4a5238", "hat": "4d573c",
		"at": ["am_mast", "am_tv", "airport"], "need": {"battery": 4, "wire": 2},
		"sign": "지직거리는 소리 사이로 누가 숫자를 부르고 있다", "does": "무리가 쉘터로 향하면 미리 무전으로 알린다. 다른 사람들이 어디 있는지도 듣는다",
		"first": "…응답하라. 응답… 어, 진짜 사람이네. 반년 만이에요.", "ask": "건전지 넷, 철사 둘. 안테나를 옮겨 달면 당신 집에서도 온 도시가 들려요.",
		"thanks": "이걸로 석 달은 떠들 수 있어요. 들을 사람이 생겼으니까요.", "tales": ["마지막 명령은 '대기하라'였어요. 취소 명령이 안 왔으니까 아직 대기 중이에요.", "밤마다 같은 시각에 누가 숨소리만 내요. 저는 잘 자라고 해 줘요.", "주파수마다 사람이 하나씩 있었어요. 지금은 셋이에요."], "keep": "글씨가 빼곡한 교신 일지. 마지막 줄은 '오늘도 이상 없음'"},
}
## 아침마다 만들어 두는 것. 배고프거나 슬픈 날에는 못 해요
const MAKES := {
	"hunter": {"meat": 2, "rawhide": 1, "feather": 2}, "gunsmith": {"ammo:9mm": 12, "ammo:556": 6}, "mechanic": {"part": 2, "scrap": 2}, "surgeon": {"bandage": 2},
	"cook": {"soup": 2, "bread": 1}, "carpenter": {"plank": 3, "nails": 6}, "farmer": {"veg": 2, "potato": 1}, "signal": {"battery": 1},
}
const BREWS: Array[String] = ["painkiller", "disinfect", "antibiotic", "venom", "painkiller", "smokecan", "booster"]      # 미친 박사가 오늘 만든 것
const STACK := 3                   # 안 가져가면 이만큼 모이고 더는 안 만들어요
## 싸우는 법: [거리, 피해, 간격, 소리의 크기, 소리]. 여기 없는 사람은 다른 주민처럼 창으로 찔러요
const ARMS := {"hunter": [360.0, 52.0, 1.7, 60.0, "bow"], "gunsmith": [400.0, 46.0, 1.0, 330.0, "gunshot"], "signal": [250.0, 26.0, 1.2, 300.0, "gunshot"]}
const BRAVE: Array[String] = ["hunter", "gunsmith", "fighter", "signal"]      # 시키지 않아도 나가 싸우는 사람들
const CLOSE := 1500.0              # 쉘터에서 이만큼 안이면 습격이 눈앞에서 벌어져요
const LASTS := 420.0               # 내가 없을 때 무리가 쉘터를 두드리는 시간. 그 안에 돌아오면 함께 막을 수 있어요
const EARLY := 500.0               # 무전병이 미리 알아채는 시간
const REACH := 44.0                # 침상이 이만큼(칸) 안이면 한 쉘터

static var _job := {}              # 이름 → 하는 일
static var here := {}              # 지금 쉘터에 살며 제 일을 하는 사람들: 일 → 이름 (다른 파일들이 has로 물어봐요)

var main: Node
var world: WorldMap
var player: Player
var loading := false
var auto := true                   # 시험에서 밤 습격을 끌 때
var state := {}                    # 일 → {"n" 몇 번째 사람, "is", "key", "back", "paid", "met", "heard", "goods", "used"}
var seek := ""                     # 게시판에 찾는다고 붙여 둔 일
var opened := false                # 게시판을 처음 열어 봤는지
var news: Array = []               # 게시판에 적힌 소식 (새것부터)
var raid := {}                     # 오늘 밤 쉘터로 오는 무리: {"at", "home", "n", "told", "came"}
var owed: Array = []               # 내가 없는 사이 당했는데, 아직 못 본 습격들
var breach := 0.0                  # 뚫린 뒤 좀비가 안의 사람들을 덮치는 시간
var _breach_at := Vector2.ZERO
var _folk := {}                    # 구역 → 거기 서 있는 전문가
var _walls := {}                   # 사람이 사는 안전 구역을 막고 있는 것들
var _missing := {}
var _tick := 0.0
var _heard := {}
var _call := 0.0


func _ready() -> void:
	add_to_group("experts")
	here = {}
	world.sector_loaded.connect(arrive)
	world.sector_unloaded.connect(leave)
	world.door_broken.connect(func(c: Vector2i) -> void: _on_break(c, world.center_of(c)))
	world.barricade_broken.connect(func(c: Vector2i) -> void: _on_break(c, world.center_of(c)))
	world.fence_broken.connect(func(c: Vector2i) -> void: _on_break(c, world.center_of(c)))
	world.wall_broken.connect(func(e: Vector3i) -> void: _on_break(e, Carpentry.middle(e)))


# ---------------------------------------------------------------- 누구인지

## 이 이름이 맡은 일. 전문가가 아니면 ""
static func of(who: String) -> String:
	if _job.is_empty():
		for id: String in NAMES:
			for n: String in NAMES[id]:
				_job[n] = id
	return _job.get(who, "")


## 지금 쉘터에 이런 사람이 있는지
static func has(id: String) -> bool:
	return here.has(id)


static func title(who: String) -> String:
	return JOBS[of(who)]["name"] if of(who) != "" else ""


## 옷차림. 전문가가 아니면 {}
static func look(who: String) -> Dictionary:
	var j: Dictionary = JOBS.get(of(who), {})
	if j.is_empty():
		return {}
	var out := {"coat": Color(String(j["coat"])), "pants": Color(String(j["pants"]))}
	if j.has("hair"):
		out["hair"] = Color(String(j["hair"]))
	if j.has("hat"):
		out["hat"] = Color(String(j["hat"]))
		out["brim"] = {"cook": "hattall", "carpenter": "hathelm", "signal": "hathelm", "farmer": "hatwide", "surgeon": "hatknit"}.get(of(who), "hat")
	return out


## 손에 든 것의 그림들
static func held(who: String) -> Array[String]:
	var j: Dictionary = JOBS.get(of(who), {})
	var none: Array[String] = []
	return Gear.held_art(j["hold"]) if not j.is_empty() and j["hold"] != "" else none


static func long(who: String) -> bool:
	return of(who) in ["gunsmith", "hunter"]


## 맨몸으로 싸울 때 다른 사람보다 얼마나 센지
static func power(who: String) -> float:
	return (2.4 if of(who) == "fighter" else 1.0) * (1.4 if has("fighter") else 1.0)


func who_is(id: String) -> String:
	return NAMES[id][int(state[id]["n"]) % NAMES[id].size()]


## 활이나 총으로 싸우는 사람의 한 발. 쏠 것이 있으면 true (friend.gd, resident.gd)
static func fire(r: Resident, delta: float) -> bool:
	var a: Array = ARMS.get(of(r.resident_name()), [])
	if a.is_empty():
		return false
	r.shot_cool -= delta
	r.scan_t -= delta
	if r.scan_t <= 0.0:
		r.scan_t = 0.3
		r.mark = null
		var best: float = a[0]
		for group: String in ["zombies", "raiders"]:
			for z: Node2D in r.get_tree().get_nodes_in_group(group):
				var d := z.position.distance_to(r.position)
				if d < best and z.get("level") == 0 and not z.is_queued_for_deletion() and z.get("dozing") != true and r.world.sight_clear(r.position, z.position, true):
					best = d
					r.mark = z
	if r.mark == null or not is_instance_valid(r.mark) or r.mark.is_queued_for_deletion() or r.position.distance_to(r.mark.position) < 58.0:
		return false
	r._face(r.mark.position - r.position)
	if r.shot_cool <= 0.0:
		r.shot_cool = a[2] * randf_range(0.9, 1.25)
		r.stab_t = 0.25
		Sfx.play(a[4], r.position, -6.0)
		r.world.make_noise(r.position, a[3])
		var hit := randf() < 0.88
		var at: Vector2 = r.mark.position if hit else r.mark.position + Vector2.from_angle(randf() * TAU) * 30.0
		if a[4] == "gunshot":
			r.get_tree().call_group("fx_view", "tracer", r.position, at, 0.0)
		else:
			r.get_tree().call_group("fx_view", "burst", at, 0.3, Color("8a6a40"), 3)
		if hit:
			r.mark.set_meta("by_fort", true)
			r.mark.call("hurt", a[1], r.position, false)
			if is_instance_valid(r.mark) and not r.mark.is_queued_for_deletion():
				r.mark.remove_meta("by_fort")
	return true


# ---------------------------------------------------------------- 어디에 있는지

## 이 일을 하는 사람이 숨어 있을 구역을 골라요. from에서 가까운 곳부터
func _place(id: String, from: Vector2i, wide: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.plan.seed, id, state.get(id, {}).get("n", 0), state.get(id, {}).get("move", 0)])
	var used := {}
	for other: String in state:
		if state[other].has("key"):
			used[state[other]["key"]] = true
	var all: Array = world.plan.places.keys().filter(func(k: Vector2i) -> bool: return world.plan.places[k] in JOBS[id]["at"] and not used.has(k) and Vector2(k - from).length() > 3.5)
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - from).length_squared() < Vector2(b - from).length_squared() or Vector2(a - from).length_squared() == Vector2(b - from).length_squared() and a < b)
	return all[rng.randi_range(0, mini(all.size(), wide) - 1)] if not all.is_empty() else Vector2i(-1, -1)


func _fill() -> void:
	var from := world.sector_key(world.cell_of(player.position))
	for id in ORDER:
		if not state.has(id):
			state[id] = {"n": 0, "move": 0, "is": "out", "back": 0, "paid": false, "met": false, "heard": false, "goods": {}, "used": 0, "bare": -1}
			state[id]["key"] = _place(id, from, 4)
	for key: Vector2i in world.loaded_keys():
		arrive(key)


func id_at(key: Vector2i) -> String:
	for id: String in state:
		if state[id]["is"] == "out" and state[id]["key"] == key:
			return id
	return ""


func arrive(key: Vector2i) -> void:
	if loading or world.plan == null or world.test_map or _folk.has(key) or world.floors.now > 0:
		return
	var id := id_at(key)
	if id == "":
		return
	var j: Dictionary = JOBS[id]
	var s := Survivor.new()
	s.world = world
	s.player = player
	s.bed = Vector2i(-1, -1)
	s.duty = "expert"
	s.who = who_is(id)
	s.coat = Color(String(j["coat"]))
	s.pants = Color(String(j["pants"]))
	s.position = _seat(key)
	s.look = Vector2(0, 1)
	for k in 3:
		s.spots.append(world._free_spot(s.position + Vector2.from_angle(k * 2.1) * 50.0))
	main.residents.add_child(s)
	_folk[key] = s


## 창가의 방 안. 건물이 없는 데면 한가운데 가까운 마른땅
func _seat(key: Vector2i) -> Vector2:
	var in_house: Array = main.people._window_seat(key)
	if not in_house.is_empty():
		return world.center_of(in_house[0])
	var mid := key * 64 + Vector2i(32, 32)
	for r in 30:
		for i in maxi(1, r * 8):
			var c := mid + Vector2i(Vector2.from_angle(i * TAU / maxi(1, r * 8)) * r)
			if world.walkable(c, 0) and world.is_open(c) and world.zone_of(c) < 0:
				return world.center_of(c)
	return world.center_of(mid)


func leave(key: Vector2i) -> void:
	if _folk.has(key):
		if is_instance_valid(_folk[key]):
			_folk[key].queue_free()
		_folk.erase(key)


func marks() -> Array:
	var out := []
	for id: String in state:
		if state[id]["heard"] and state[id]["is"] == "out":
			out.append([Vector2(Vector2i(state[id]["key"]) * 64 + Vector2i(32, 32)), JOBS[id]["name"]])
	if not raid.is_empty() and raid["told"]:
		out.append([Vector2(raid["home"]), "쉘터로 가는 무리"])
	return out


## 어디쯤에 있다는 소문
func rumour(id: String) -> String:
	var key: Vector2i = state[id]["key"]
	var c: Dictionary = main.trail.city_by(key, 0)
	var side := Trail.way(Vector2i(c["x"], c["y"]), key)
	var near := Vector2(Vector2i(c["x"], c["y"]) - key).length() < int(c["r"]) * 0.45
	return ("%s 한복판, %s" % [c["name"], Places.name_of(world.plan.places[key])]) if near else "%s에서 %s, %s" % [c["name"], side, Places.name_of(world.plan.places[key])]


func hear(id: String) -> String:
	state[id]["heard"] = true
	var said := "%s: %s" % [JOBS[id]["name"], rumour(id)]
	news.push_front(said)
	news = news.slice(0, 4)
	return said


# ---------------------------------------------------------------- 흐름

func _process(delta: float) -> void:
	if world.plan == null or world.test_map or player.dead:
		return
	if breach > 0.0:
		_swarm(delta)
	_tick -= delta * world.rush
	if _tick > 0.0:
		return
	_tick = 0.5
	if state.is_empty() and not loading:
		_fill()
	_count()
	_listen()
	_watch_raid()
	if not owed.is_empty():
		_look_back()


## 누가 곁에 있고, 누가 쉘터에 살고, 누가 사라졌는지
func _count() -> void:
	var beds := {}
	for bed in world.occupied_beds():
		beds[world.facilities[bed]["resident"]] = bed
	var mates := {}
	for f: Friend in main.company.mates():
		mates[f.who] = true
	here.clear()
	for id: String in state:
		var s: Dictionary = state[id]
		if not s["is"] in ["mate", "home"]:
			continue
		var who := who_is(id)
		if beds.has(who):
			s["is"] = "home"
			s["bed"] = beds[who]
		elif mates.has(who):
			s["is"] = "mate"
		elif s["is"] == "home" and not world.is_loaded(world.sector_key(s["bed"])):
			pass                       # 멀리 있는 쉘터에서 잘 지내요
		else:
			_missing[id] = int(_missing.get(id, 0)) + 1
			if _missing[id] >= 6:
				gone(who)
			continue
		_missing.erase(id)
		if s["is"] == "home" and not main.bonds.grief.has(who) and not (beds.has(who) and world.facilities[beds[who]]["hungry"]):
			here[id] = who
	_mind_walls()


## 가까이 가면 기척이 나요
func _listen() -> void:
	for key: Vector2i in _folk:
		var s: Survivor = _folk[key]
		if is_instance_valid(s) and not _heard.has(key) and s.position.distance_to(player.position) < 640.0 and player.vehicle == null and player.level == 0:
			_heard[key] = true
			player.message.emit(JOBS[of(s.who)]["sign"])


func on_day(day: int) -> void:
	if world.test_map or world.plan == null or state.is_empty():
		return
	for id: String in state:
		var s: Dictionary = state[id]
		if s["is"] in ["dead", "gone"] and day >= int(s["back"]):
			s["is"] = "out"
			s["key"] = _place(id, world.sector_key(world.cell_of(player.position)), 9)
			s["heard"] = false
			if world.is_loaded(s["key"]):
				arrive(s["key"])
	for id: String in here:
		_make(id)
	if here.has("carpenter"):
		mend()
	if here.has("mechanic"):
		_tune()
	# 게시판에 붙여 둔 쪽지에 답이 와요
	if seek != "" and state[seek]["is"] == "out" and not state[seek]["heard"] and (here.has("signal") or randf() < 0.45):
		var said := hear(seek)
		seek = ""
		if near_home() or here.has("signal") and player.get_item("radio") > 0:
			player.message.emit("찾던 사람의 소식이 왔다. " + said)


func _make(id: String) -> void:
	var g: Dictionary = state[id]["goods"]
	var made: Dictionary = MAKES.get(id, {})
	if id == "madsci":
		made = {BREWS[hash([world.seed, main.cycle.day]) % BREWS.size()]: 1}
	for item: String in made:
		if int(g.get(item, 0)) < int(made[item]) * STACK:
			g[item] = int(g.get(item, 0)) + int(made[item])


## 내가 쉘터 가까이에 있는지
func near_home() -> bool:
	for id: String in state:
		if state[id]["is"] == "home" and world.center_of(state[id]["bed"]).distance_to(player.position) < CLOSE:
			return true
	return false


## 사람이 사는 안전 구역의 담과 벽, 문을 고쳐요
func mend() -> int:
	var n := 0
	for zone: int in _zones():
		for c: Vector2i in world.zone_barricades(zone):
			if world.barricade_hp.has(c) and world.barricade_hp[c] < Snares.full(world, c):
				world.barricade_hp[c] = Snares.full(world, c)
				world.touch(c)
				n += 1
			if world.door_hp.has(c):
				world.door_hp.erase(c)
				world.touch(c)
				n += 1
		for e: Vector3i in world.zone_built(zone):
			if world.built.has(e) and world.built[e]["hp"] < Carpentry.max_hp(world.built[e]):
				world.built[e]["hp"] = Carpentry.max_hp(world.built[e])
				world.touch(Vector2i(e.x, e.y))
				n += 1
	return n


func _zones() -> Array:
	var out := []
	for bed in world.occupied_beds():
		var z: int = world._zone_of.get(bed, -1)
		if z < 0:
			for d in WorldMap.DIRS:
				z = maxi(z, world._zone_of.get(bed + d, -1))
		if z >= 0 and not out.has(z):
			out.append(z)
	return out


## 쉘터 곁에 세워 둔 차를 조금씩 고쳐요
func _tune() -> void:
	var bed: Vector2i = state["mechanic"]["bed"]
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if v.used and not v.broken() and v.can_repair() and v.position.distance_to(world.center_of(bed)) < 900.0:
			v.repair(1.0)


# ---------------------------------------------------------------- 하루에 한 번 해 주는 일

## 이 사람과 말할 때 더 할 수 있는 일 (bonds.gd의 TalkAsk)
func acts(who: String, ask: Ask) -> Array:
	var id := of(who)
	if id == "" or not state.has(id) or state[id]["is"] != "home":
		return []
	var out := []
	var s: Dictionary = state[id]
	if not s["goods"].is_empty():
		out.append(["만들어 둔 것을 받는다", func() -> void: ask.set("line", collect(id)), Refuge.words(s["goods"])])
	if int(s["used"]) != main.cycle.day and here.has(id):
		out.append([{"hunter": "활 쏘는 법을 배운다", "madsci": "주사를 맞아 본다", "gunsmith": "들고 있는 총을 맡긴다", "fighter": "한 수 배운다", "mechanic": "곁에 세운 차를 맡긴다",
			"surgeon": "상처를 보여 준다", "cook": "한 그릇 얻어먹는다", "carpenter": "담과 문을 봐 달라고 한다", "farmer": "씨앗을 나눠 받는다", "signal": "들은 것이 있는지 묻는다"}[id],
			func() -> void: ask.set("line", serve(id))])
	return out


func collect(id: String) -> String:
	var g: Dictionary = state[id]["goods"]
	for item: String in g:
		player.add_item(item, g[item])
	state[id]["goods"] = {}
	Sfx.play("pickup", player.position)
	return {"hunter": "덫에 걸린 놈들이에요. 가죽은 말려서 써요.", "madsci": "이건 드세요. 저건 바르세요. 바꾸면… 바꾸지 마세요.", "gunsmith": "하나씩 다 재 봤어요. 불발은 없어요.", "mechanic": "버릴 게 하나도 없는 세상이에요.",
		"surgeon": "삶아서 말린 거예요. 아껴 쓰지 말고 다치지를 마요.", "cook": "식기 전에요.", "carpenter": "남는 토막이에요. 남는 게 아니라 남긴 거지만.", "farmer": "오늘 아침에 딴 거예요. 흙은 털어서 먹어요.", "signal": "하나는 살아 있네요. 혀에 대 보면 알아요."}[id]


func serve(id: String) -> String:
	var s: Dictionary = state[id]
	var day: int = main.cycle.day
	match id:
		"hunter":
			player.gain_tree_xp("gun", 45.0)
			s["used"] = day
			return "숨을 반만 내쉬고 놓아요. 맞히려고 하지 말고요. 화살이 알아서 가요."
		"madsci":
			s["used"] = day
			player.vit.dull = maxf(player.vit.dull, 300.0)
			if randf() < 0.72:
				player.tired = maxf(0.0, player.tired - 45.0)
				player.health = minf(100.0, player.health + 25.0)
				player.vit.stress = 0.0
				return "어때요, 손끝이 따뜻하죠? 심장 뛰는 소리가 들리면 정상이에요. 두 개로 들리면 말하고요."
			player.vit.upset()
			return "음. 초록색이 아니었어야 하는데. 괜찮아요, 앞의 두 명도 이틀이면 나았어요. 쥐였지만요."
		"gunsmith":
			var gun := player.equipped
			if not Gear.WEAPONS[gun]["gun"]:
				return "총을 들고 와요. 눈으로만 봐서는 못 고쳐요."
			player.weapons[gun] = int(Gear.WEAPONS[gun]["durability"])
			s["used"] = day
			player.gain_tree_xp("gun", 20.0)
			return "약실이 새까맸어요. 이 꼴로 여태 나간 게 용하네. 이제 새 거예요."
		"fighter":
			var kind := Gear.tree_of(player.equipped)
			var tree := kind if player.tree_level.has(kind) else "might"
			player.gain_tree_xp(tree, 60.0)
			player.tired = minf(100.0, player.tired + 6.0)
			s["used"] = day
			return "어깨 힘 빼고. 다시. …다시. 지금 거요. 지금 그거 잊지 마요."
		"mechanic":
			var best: Vehicle = null
			for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
				if v.position.distance_to(player.position) < 420.0 and v.can_repair() and (best == null or v.position.distance_to(player.position) < best.position.distance_to(player.position)):
					best = v
			if best == null:
				return "고칠 차를 가까이 대 줘요. 제가 밀고 올 수는 없잖아요."
			best.hp = float(best.stats()["hp"])
			best.fate = ""
			best.used = true
			s["used"] = day
			return "소리가 달라졌죠? 앞 범퍼는 덤이에요."
		"surgeon":
			if player.wounds.is_empty() and player.health > 95.0:
				return "멀쩡하네요. 이런 날도 있어야죠. 물 많이 마셔요."
			for part: String in player.wounds:
				player.wounds[part]["bleed"] = 0.0
				player.wounds[part]["sev"] = float(player.wounds[part]["sev"]) * 0.35
				player.wounds[part]["band"] = true
				player.wounds[part].erase("germ")
			player.health = minf(100.0, player.health + 35.0)
			s["used"] = day
			return "따끔해요. …끝났어요. 이틀은 물 닿지 않게 하고, 안 지킬 거 아니까 붕대 더 감아 뒀어요."
		"cook":
			player.hunger = maxf(0.0, player.hunger - 70.0)
			player.vit.thirst = maxf(0.0, player.vit.thirst - 30.0)
			player.vit.cheer(16.0)
			s["used"] = day
			return "천천히 먹어요. 바닥까지 긁는 소리가 제일 좋은 소리예요."
		"carpenter":
			s["used"] = day
			return "손 좀 봤어요. 밀어 봐요, 꿈쩍도 안 하죠." if mend() > 0 else "멀쩡해요. 내가 세운 건 아니지만 그럭저럭 봐줄 만하네."
		"farmer":
			var seeds := ["seed_radish", "seed_spinach", "seed_carrot", "seed_cabbage", "seed_potato", "seed_tomato", "seed_corn", "seed_strawberry", "seed_pumpkin", "seed_wheat"]
			player.add_item(seeds[randi() % seeds.size()], 2)
			player.gain_tree_xp("life", 25.0)
			s["used"] = day
			return "두 알씩 심어요. 하나는 우리 거, 하나는 새 거."
		"signal":
			s["used"] = day
			for other in ORDER:
				if state[other]["is"] == "out" and not state[other]["heard"]:
					return "어제 새벽에 잡혔어요. %s 쪽에서, 틀림없어요. 지도에 적어 줄게요." % hear(other)
			return "오늘은 조용해요. 다들 자나 봐요. 자는 거면 좋겠네요."
	return ""


# ---------------------------------------------------------------- 잃는 것

## 죽었어요. 며칠 뒤에 같은 일을 하는 다른 사람이 어딘가에 나타나요
func lost(who: String) -> void:
	var id := of(who)
	if id == "" or not state.has(id) or not state[id]["is"] in ["mate", "home"]:
		return
	var s: Dictionary = state[id]
	s.merge({"is": "dead", "n": int(s["n"]) + 1, "move": int(s["move"]) + 1, "back": main.cycle.day + 3, "paid": false, "met": false, "heard": false, "goods": {}, "bare": -1}, true)
	here.erase(id)
	_missing.erase(id)
	news.push_front("%s, %s: 이제 없다" % [JOBS[id]["name"], who])
	news = news.slice(0, 4)
	player.vit.feel("guilt", 8.0, "%s, %s. 데려온 건 나였다" % [JOBS[id]["name"], who])


## 떠났어요. 같은 사람이 이튿날부터 다른 데서 지내요
func gone(who: String) -> void:
	var id := of(who)
	if id == "" or not state.has(id) or not state[id]["is"] in ["mate", "home"]:
		return
	state[id].merge({"is": "gone", "move": int(state[id]["move"]) + 1, "back": main.cycle.day + 1, "heard": false, "goods": {}}, true)
	here.erase(id)
	_missing.erase(id)


## 외과 의사가 있으면 쓰러진 사람을 절반은 살려요 (resident.gd)
func saves(who: String) -> bool:
	if not here.has("surgeon") or here["surgeon"] == who or randf() > 0.5:
		return false
	player.message.emit("%s 쓰러진 %s 안으로 끌고 들어간다" % [Items.ko(here["surgeon"], "이가"), Items.ko(who, "을를")])
	return true


## 맨손으로 쓰러뜨린 수를 세요 (무술가의 부탁)
func on_kill(at: Vector2) -> void:
	if state.has("fighter") and int(state["fighter"]["bare"]) >= 0 and player.equipped == "fists" and at.distance_to(player.position) < 90.0:
		state["fighter"]["bare"] = int(state["fighter"]["bare"]) + 1


# ---------------------------------------------------------------- 뚫렸을 때

func _mind_walls() -> void:
	_walls.clear()
	for zone: int in _zones():
		for c: Vector2i in world.zone_barricades(zone):
			_walls[c] = true
		for e: Vector3i in world.zone_built(zone):
			_walls[e] = true


func _on_break(what: Variant, at: Vector2) -> void:
	if not _walls.has(what) or world.floors.now > 0:
		return
	if breach <= 0.0 and at.distance_to(player.position) < CLOSE:
		main.hud.show_message("쉘터가 뚫렸다! 안에 있는 사람들이 위험하다", 4.0)
		Sfx.play("shout", at)
	breach = 45.0
	_breach_at = at


## 뚫린 틈으로 몰려들어 가까운 사람부터 덮쳐요. 안의 사람들도 있는 대로 맞서요
func _swarm(delta: float) -> void:
	breach -= delta
	_call -= delta
	if _call > 0.0:
		return
	_call = 0.8
	var folk: Array = get_tree().get_nodes_in_group("residents").filter(func(r: Node2D) -> bool: return not r is Survivor and r.position.distance_to(_breach_at) < 1100.0)
	if folk.is_empty():
		return
	for r: Resident in folk:
		r._rally = maxf(r._rally, 3.0)
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.get("level") != 0 or z.position.distance_to(_breach_at) > 900.0 or z.get("state") == Zombie.State.CHASE:
			continue
		var best: Node2D = folk[0]
		for r: Node2D in folk:
			if r.position.distance_squared_to(z.position) < best.position.distance_squared_to(z.position):
				best = r
		if z.position.distance_to(best.position) > 60.0:
			z.alert(best.position)


# ---------------------------------------------------------------- 쉘터로 오는 무리

## 사람이 가장 많이 사는 쉘터의 침상들
func _biggest() -> Array:
	var all := {}
	for who: String in main.bonds.of:
		if not main.bonds.of[who]["out"]:
			all[who] = main.bonds.bed_of(who)
	var best := []
	for who: String in all:
		var near: Array = all.keys().filter(func(o: String) -> bool: return Vector2(Vector2i(all[o]) - Vector2i(all[who])).length() < REACH)
		if near.size() > best.size():
			best = near
	return best.map(func(o: String) -> Vector2i: return all[o])


## 밤이 되면 내가 없는 쉘터로도 무리가 가기도 해요. 내가 안에 있으면 늘 오던 무리만 와요 (main.gd의 _on_night)
func on_night(day: int, _raid: int) -> void:
	raid = {}
	if not auto or world.test_map or world.plan == null or day < 3:
		return
	var beds := _biggest()
	if beds.is_empty():
		return
	var odds := 0.24 + minf(0.16, beds.size() * 0.02) - (0.1 if here.has("madsci") else 0.0)
	if randf() < odds * Difficulty.raid_pct / 100.0:
		plan_raid(beds[0], clampi(4 + int(day * 0.5) + beds.size(), 5, 22), randf_range(600.0, 2300.0))


func plan_raid(home: Vector2i, n: int, wait: float) -> void:
	raid = {"at": world.now + wait, "home": home, "n": n, "told": false, "came": false}


func _watch_raid() -> void:
	if raid.is_empty():
		return
	var home := Vector2i(raid["home"])
	var left: float = raid["at"] - world.now
	var at := world.center_of(home)
	var near := player.position.distance_to(at) < CLOSE and player.level == 0
	if not raid["told"] and left < EARLY and has("signal") and (near or player.get_item("radio") > 0):
		raid["told"] = true
		Sfx.play("static", player.position, -8.0)
		player.message.emit("무전: \"%s예요. 큰 무리가 쉘터로 오고 있어요. 돌아올 수 있으면 지금 와요!\"" % here["signal"] if not near else "%s 소리친다. \"무리가 이리로 오고 있어요!\"" % Items.ko(here["signal"], "이가"))
	if left > 0.0:
		return
	if near:
		if world.zone_of(world.cell_of(player.position)) >= 0 and left > -3.0 and randf() < 0.5:
			raid = {}                  # 불 켜진 집에 내가 있으면 그냥 지나치기도 해요
			return
		horde(home, maxi(3, int(int(raid["n"]) * (1.0 + left / LASTS * 0.4))))
		raid = {}
	elif left < -LASTS:
		owed.append({"home": home, "n": raid["n"]})
		raid = {}


## 쉘터 둘레에 무리를 풀어요. 안에 있는 사람을 노리고, 막혀 있으면 부수기 시작해요
func horde(home: Vector2i, n: int) -> int:
	var at := world.center_of(home)
	var from := randf() * TAU
	var placed := 0
	for i in n * 40:
		if placed >= n:
			break
		var c := world.cell_of(at + Vector2.from_angle(from + randf_range(-0.7, 0.7)) * randf_range(560.0, 1050.0))
		if not world.is_open(c) or not world.walkable(c, 0) or world.zone_of(c) >= 0 or world.center_of(c).distance_to(player.position) < 420.0:
			from += 0.05
			continue
		var z: Zombie = main.make_zombie_at(world.center_of(c), "brute" if main.cycle.day > 6 and placed % 9 == 8 else "walker")
		z.runs = placed % 4 == 3
		z.camp = home
		z.alert(at)
		placed += 1
	if placed > 0:
		main.hud.show_message("쉘터 쪽에서 신음 소리가 몰려온다!", 4.0)
		Sfx.play("night")
	return placed


## 이 쉘터가 얼마나 버티는지. pay = 포탑이 쓴 탄을 치러요
func strength(beds: Array, pay := false) -> float:
	var out := 0.0
	for bed: Vector2i in beds:
		var f: Dictionary = world.facilities[bed]
		if f["hungry"]:
			continue
		var id := of(f["resident"])
		out += {"fighter": 5.0, "gunsmith": 4.5, "hunter": 4.0, "signal": 2.5}.get(id, 3.0 if f["role"] == 1 else 0.8) * (1.3 if has("fighter") else 1.0)
	var home := Vector2(beds[0])
	for c: Vector2i in world.facilities:
		if Vector2(c).distance_to(home) > REACH:
			continue
		var f: Dictionary = world.facilities[c]
		if f["type"] == "A" and f["powered"] and player.stash_ammo >= 10:
			out += 4.0 * (1.3 if has("gunsmith") else 1.0)
			if pay:
				player.stash_ammo -= 10
		elif Fixture.at(world, c).get("kind", "") in ["bell", "flood"]:
			out += 0.7
		elif Sentry.GUNS.has(Fixture.at(world, c).get("kind", "")) and f["on"] and f["powered"] and int(f["n"]) >= 10:
			out += Sentry.GUNS[f["kind"]]["power"] * (1.3 if has("gunsmith") else 1.0)
			if pay:
				f["n"] = float(int(f["n"]) - 10)
	var traps := 0.0
	for c: Vector2i in world.snares:
		traps += float(Vector2(c).distance_to(home) < REACH)
	for c: Vector2i in world.traps:
		traps += float(Vector2(c).distance_to(home) < REACH)
	out += minf(5.0, traps * 0.6)
	var hold := 0.0
	var walls := 0
	for zone: int in _zones():
		for c: Vector2i in world.zone_barricades(zone):
			walls += 1
			hold += world.barricade_hp.get(c, 70.0) / 100.0
		for e: Vector3i in world.zone_built(zone):
			if world.built.has(e):
				walls += 1
				hold += (world.built[e]["hp"] + float(world.built[e].get("plate", 0.0))) / 160.0
	return out + (clampf(3.0 * hold / walls, 0.5, 9.0) if walls > 0 else 0.0)


## 내가 없는 사이 다녀간 무리를, 쉘터가 다시 보이면 셈해요
func _look_back() -> void:
	for o: Dictionary in owed.duplicate():
		var home := Vector2i(o["home"])
		if world.is_loaded(world.sector_key(home)) and not world.pending_left.has(world.sector_key(home)):
			owed.erase(o)
			aftermath(home, int(o["n"]))


## 게시판에 그릴 막대들: [그림, 이름, 0~3]
func defences(near: Vector2i) -> Array:
	var walls := 0
	var hold := 0.0
	var z := -1
	for d: Vector2i in [Vector2i.ZERO, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		z = maxi(z, world._zone_of.get(near + d, -1))
	for zone: int in _zones() + ([z] if z >= 0 and not z in _zones() else []):
		for c: Vector2i in world.zone_barricades(zone):
			walls += 1
			hold += minf(1.6, world.barricade_hp.get(c, world.door_hp.get(c, 100.0)) / 100.0)
		for e: Vector3i in world.zone_built(zone):
			if world.built.has(e):
				walls += 1
				hold += world.built[e]["hp"] / Carpentry.max_hp(world.built[e])
	var fight := 0.0
	var hungry := 0
	var folk := 0
	for bed in world.occupied_beds():
		if Vector2(bed - near).length() > REACH:
			continue
		var f: Dictionary = world.facilities[bed]
		folk += 1
		hungry += int(f["hungry"])
		fight += 2.0 if of(f["resident"]) in BRAVE else (1.0 if f["role"] == 1 else 0.25)
	var guns := 0
	var power := 0
	var food := 0
	for c: Vector2i in world.facilities:
		if Vector2(c - near).length() > REACH:
			continue
		var f: Dictionary = world.facilities[c]
		match f["type"]:
			"A": guns += int(f["powered"] and player.stash_ammo > 0)
			"U": guns += int(Sentry.GUNS.has(f["kind"]) and f["on"] and f["powered"] and int(f["n"]) > 0)
			"G": power += 2 * int(f["on"])
			"L", "Z": power += 1
			"P": food += int(f["ready"])
			"N", "E":
				for item: String in BaseSim.MEALS:
					food += int(f["items"].get(item, 0))
	var traps := 0
	for c: Vector2i in world.snares:
		traps += int(Vector2(c - near).length() < REACH)
	for c: Vector2i in world.traps:
		traps += int(Vector2(c - near).length() < REACH)
	return [
		["plank", "담과 문", 0 if walls == 0 else clampi(ceili(hold / walls * 3.0 - 0.15), 1, 3)], ["w:spear", "지키는 사람", clampi(ceili(fight / 2.0), 0, 3)], ["ammo:9mm", "포탑", mini(3, guns)],
		["trap", "장애물", clampi(ceili(traps / 3.0), 0, 3)], ["food", "먹을 것", 0 if folk > 0 and hungry == folk else clampi(ceili(food / maxf(1.0, folk) * 0.75), 0, 3)], ["battery", "전기", 3 if world.mains else mini(3, power)],
	]


func aftermath(home: Vector2i, n: int, luck := -1.0) -> Array:
	var beds: Array = world.occupied_beds().filter(func(b: Vector2i) -> bool: return Vector2(b - home).length() < REACH)
	if beds.is_empty():
		return []
	luck = randf_range(0.7, 1.35) if luck < 0.0 else luck
	var ratio := n * luck / (strength(beds, true) + 2.0)
	var edges: Array = _walls.keys()
	if ratio < 1.0:
		if not edges.is_empty():
			_dent(edges[randi() % edges.size()], 45.0)
		if world.center_of(home).distance_to(player.position) < CLOSE or has("signal") and player.get_item("radio") > 0:
			player.message.emit("쉘터에 밤손님이 다녀갔다. 담에 손톱자국만 남기고 돌아갔다")
		return []
	if not edges.is_empty():
		_dent(edges[randi() % edges.size()], 9999.0)
	var dead: Array[String] = []
	var odds := clampf(0.22 + (ratio - 1.0) * 0.45, 0.22, 0.75) * (0.6 if has("surgeon") else 1.0)
	beds.shuffle()
	for bed: Vector2i in beds:
		var who: String = world.facilities[bed]["resident"]
		if randf() > odds * (0.55 if of(who) in BRAVE else 1.0):
			continue
		dead.append(who)
		var r: Resident = main.bonds.body(who)
		var at := r.position if r != null else world.center_of(bed)
		if r != null and randf() < 0.45:
			main.bonds.rise(r, false)
		else:
			get_tree().call_group("fx_view", "corpse", at, Vector2(0, 1), "person")
		get_tree().call_group("fx_view", "stain", at + Vector2(14, 6), 15.0)
		main.bonds.died(who)
		world.set_resident(bed, "")
	for i in clampi(int(ratio * 2.0), 1, 5):
		main.make_zombie_at(world._free_spot(world.center_of(home) + Vector2.from_angle(i * 1.9) * 110.0), "walker")
	var said := "쉘터가 뚫려 있다."
	if dead.is_empty():
		said += " 모두 용케 살아 있다"
	else:
		said += " %s 보이지 않는다" % Items.ko(", ".join(dead), "이가")
	main.hud.show_message(said, 6.0)
	Sfx.play("night")
	return dead


func _dent(what: Variant, amount: float) -> void:
	if what is Vector3i:
		if world.built.has(what):
			Carpentry.hit(world, what, amount)
	elif world.can_bash(what):
		world.damage_barrier(what, amount)


# ---------------------------------------------------------------- 처음 만나서 하는 말

func touch() -> bool:
	var s: Survivor = main.forts.near
	if s == null or not is_instance_valid(s) or s.duty != "expert":
		return false
	main.open_ask(MeetAsk.new(self, s))
	return true


## 부탁을 다 들어줬는지
func ready_for(id: String) -> bool:
	var j: Dictionary = JOBS[id]
	if j.has("bare"):
		return int(state[id]["bare"]) >= int(j["bare"])
	return main.refuge.can_give(j["need"])


func pay(id: String) -> void:
	for item: String in JOBS[id]["need"]:
		player.add_item(item, -int(JOBS[id]["need"][item]))
	state[id]["paid"] = true
	player.gain_tree_xp("trade", 30.0)
	player.vit.cheer(10.0)
	Sfx.play("levelup", player.position, -6.0)


## 따라나서요
func join(id: String) -> Friend:
	var key: Vector2i = state[id]["key"]
	var s: Survivor = _folk.get(key)
	var at: Vector2 = s.position if s != null and is_instance_valid(s) else player.position
	leave(key)
	var f: Friend = main.company.meet(at, false)
	f.who = who_is(id)
	f.gift = JOBS[id]["gift"]
	f.bond = 60.0
	state[id]["is"] = "mate"
	state[id]["heard"] = false
	if id == "signal" and player.get_item("radio") < 1:
		player.add_item("radio", 1)
	if seek == id:
		seek = ""
	return f


class MeetAsk extends Ask:
	var home: Experts
	var s: Survivor
	var id := ""
	var line := ""
	var asked := false
	var told := 0

	func _init(h: Experts, one: Survivor) -> void:
		home = h
		s = one
		id = Experts.of(one.who)
		var st: Dictionary = home.state[id]
		asked = st["met"]
		line = JOBS[id]["ask"] if st["met"] and not st["paid"] else (JOBS[id]["first"] if not st["met"] else JOBS[id]["thanks"])
		st["heard"] = true

	func acts() -> Array:
		var st: Dictionary = home.state[id]
		var out := []
		if st["paid"]:
			out.append(["같이 쉘터로 가자고 한다", func() -> void:
				if home.main.company.mates().size() >= Company.MOST:
					line = "일행이 너무 많아요. 한 사람 데려다주고 다시 와요. 여기 있을게요."
					return
				var f := home.join(id)
				f.say("가요. 침상 하나만 비워 줘요")
				done = true])
		elif not asked:
			out.append(["쉘터에 와 달라고 한다", func() -> void:
				asked = true
				st["met"] = true
				if int(st["bare"]) < 0:
					st["bare"] = 0
				line = JOBS[id]["ask"]])
		elif JOBS[id].has("bare"):
			out.append(["까진 주먹을 보여 준다", func() -> void:
				if home.ready_for(id):
					home.pay(id)
					line = JOBS[id]["thanks"]
				else:
					line = ["손이 깨끗하네요. 아직이에요.", "하나. 눈빛은 달라졌네요.", "둘. 하나 남았어요."][clampi(int(st["bare"]), 0, 2)]])
		else:
			out.append(["부탁한 것을 건넨다", func() -> void:
				if home.ready_for(id):
					home.pay(id)
					line = JOBS[id]["thanks"]
				else:
					line = "아직 모자라요. 급할 건 없어요. 나는 여기 있으니까.", Refuge.words(JOBS[id]["need"])])
		out.append(["무슨 일을 하는 사람인지 묻는다", func() -> void:
			line = JOBS[id]["tales"][told % 3]
			told += 1])
		return out

	func text() -> String:
		var out: Array[String] = ["%s  ·  %s" % [s.who, JOBS[id]["name"]], "", "\"%s\"" % line, "", "[ %s ]" % JOBS[id]["does"], ""]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(s) and not s.is_queued_for_deletion() and s.position.distance_to(player.position) < 130.0


# ---------------------------------------------------------------- 저장

static func _cell(v: Variant) -> Array:
	return [v.x, v.y]


func to_save() -> Dictionary:
	var st := {}
	for id: String in state:
		var s: Dictionary = state[id].duplicate(true)
		for k: String in ["key", "bed"]:
			if s.has(k):
				s[k] = _cell(s[k])
		st[id] = s
	var r := raid.duplicate()
	if not r.is_empty():
		r["home"] = _cell(Vector2i(r["home"]))
	return {"state": st, "seek": seek, "opened": opened, "news": news, "raid": r, "owed": owed.map(func(o: Dictionary) -> Dictionary: return {"home": _cell(Vector2i(o["home"])), "n": o["n"]})}


func from_save(d: Dictionary) -> void:
	loading = false
	for key: Vector2i in _folk.keys():
		leave(key)
	state = {}
	_missing.clear()
	breach = 0.0
	for id: String in d.get("state", {}):
		var s: Dictionary = d["state"][id]
		for k: String in ["key", "bed"]:
			if s.has(k):
				s[k] = Vector2i(int(s[k][0]), int(s[k][1]))
		for k: String in ["n", "move", "back", "used", "bare"]:
			s[k] = int(s.get(k, 0))
		for item: String in s["goods"]:
			s["goods"][item] = int(s["goods"][item])
		state[id] = s
	seek = String(d.get("seek", ""))
	opened = bool(d.get("opened", false))
	news = d.get("news", [])
	raid = d.get("raid", {})
	if not raid.is_empty():
		raid["home"] = Vector2i(int(raid["home"][0]), int(raid["home"][1]))
	owed = d.get("owed", []).map(func(o: Dictionary) -> Dictionary: return {"home": Vector2i(int(o["home"][0]), int(o["home"][1])), "n": int(o["n"])})
	if not state.is_empty():
		_count()
		for key: Vector2i in world.loaded_keys():
			arrive(key)
