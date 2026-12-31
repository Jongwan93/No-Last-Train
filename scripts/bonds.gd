class_name Bonds
extends Node
## 거점 사람들끼리의 관계. 침상마다 사는 주민(resident.gd)에게 성격과 지난 이야기가 있고, 서로 정이 들거나 틀어져요.
## 정이 얼마인지는 어디에도 안 적어요. 저녁에 누가 누구 옆에 앉는지, 무슨 말이 오가는지, 침상 밑에 무엇이 있는지로 알아채요.
##   정      둘마다 -100 ~ 100. 타고난 궁합, 성격, 같은 일을 하는지, 굶는지에 따라 날마다 조금씩 움직여요
##   다툼    틀어진 둘은 저녁에 소리를 질러요 (좀비도 들어요). 말리지 않으면 주먹이 오가거나 한 사람이 떠나요
##   사랑    오래 붙어 지낸 둘. 잔치를 열어 줄 수 있어요. 한쪽을 잃으면 며칠 동안 아무것도 못 해요
##   도둑    보관함에서 먹을 것이 없어져요. 침상 밑을 들여다보면 알 수 있지만, 보는 앞에서 뒤지면 마음이 상해요
##   물림    좀비에게 물린 것을 숨겨요. 소매를 내리고, 물만 마시고, 저녁에 안 나와요. 밤에 거점 안에서 변해요
## 멀리 있는 거점의 사람들도 이름으로 적어 둬서 정은 계속 움직이지만, 큰일은 내가 있을 때 벌어져요.

const FRIENDS := 36.0
const LOVERS := 60.0
const FOES := -36.0
const REACH := 44.0                # 침상이 이만큼(칸) 안이면 같이 사는 사이
const NIP := 0.13                  # 좀비에게 한 대 맞을 때 물릴 확률
const DUSK := 420.0                # 해 지기 이만큼 전부터 모여 앉아요
const LATE := 900.0                # 해 지고 이만큼 뒤에 자러 가요
const SHOUT := 360.0               # 싸우는 소리

const TRAITS: Array[Dictionary] = [
	{"id": "lively", "text": "말이 많다. 조용한 것을 못 견딘다", "likes": ["easy", "timid", "lively"], "hates": ["quiet"]},
	{"id": "quiet", "text": "말수가 적다. 대답이 늘 한 박자 늦다", "likes": ["quiet", "neat"], "hates": ["lively", "hot"]},
	{"id": "neat", "text": "물건을 꼭 제자리에 둔다", "likes": ["quiet", "neat"], "hates": ["easy", "sly"]},
	{"id": "easy", "text": "서두르는 법이 없다. 아무 데나 기대서 존다", "likes": ["lively", "easy", "timid"], "hates": ["neat", "hot"]},
	{"id": "hot", "text": "금방 욱하고 금방 미안해한다", "likes": ["easy", "timid"], "hates": ["hot", "sly", "quiet"]},
	{"id": "timid", "text": "문소리에도 어깨가 들썩인다", "likes": ["quiet", "easy"], "hates": ["hot"]},
	{"id": "sly", "text": "남은 통조림이 몇 개인지 늘 알고 있다", "likes": ["lively"], "hates": ["neat", "hot"]},
]
## 지난 이야기: [친해지면 하는 말 셋, 침상 밑에 있는 것]
const PASTS: Array[Array] = [
	["버스를 몰았어요. 마을버스요. 7번.", "마지막 날에도 정류장마다 섰어요. 타는 사람이 없어도요.", "종점에서 한 분이 안 내리셨어요. 주무시는 줄 알았죠. …그 뒤로 뒷좌석을 못 봐요.", "버스 앞에 끼우던 플라스틱 숫자판. 7"],
	["빵집에서 일했어요. 새벽 네 시에 나갔어요.", "지금도 네 시면 눈이 떠져요. 반죽할 게 없는데도요.", "오븐에 넣어 둔 게 있었어요. 못 꺼내고 나왔어요. 바보같이 그게 제일 생각나요.", "밀가루가 말라붙은 앞치마. 네모반듯하게 접혀 있다"],
	["초등학교 선생님이었어요. 2학년 3반.", "스물여섯 명이었어요. 이름을 다 외워요. 매일 밤 외워요.", "스물네 명까지는 부모님이 데려가셨어요. 나머지 둘은… 다음에 얘기할게요.", "출석부. 스물네 개의 동그라미와 빈칸 둘"],
	["야구를 했어요. 2군이었지만요.", "공 하나는 잘 던져요. 그거 하나로 여기까지 왔네요.", "형이 1군이었어요. 형 공은 아무도 못 쳤어요. 그날 형이 문을 막았어요.", "실밥이 터진 야구공. 다른 사람의 이름이 적혀 있다"],
	["콜센터에 있었어요. 화내는 사람 달래는 일요.", "마지막 주에는 다들 같은 걸 물었어요. 언제 끝나냐고요.", "모른다고 하면 안 됐거든요. 곧 끝납니다, 고객님. 천 번쯤 말했어요.", "줄이 끊어진 헤드셋"],
	["아파트 경비였어요. 밤 근무요.", "택배를 다 맡아 뒀어요. 찾으러 온다고들 했으니까.", "203호 아주머니가 문을 열어 달라고 했는데, 손을 보고 못 열었어요. 두드리는 소리가 이틀 갔어요.", "열쇠가 서른 개 넘게 달린 고리"],
	["간판 그리는 일을 했어요. 붓으로요. 요즘은 그런 거 없죠.", "이 동네 간판 셋은 제 거예요. 아직 붙어 있더라고요.", "딸이 제 글씨를 좋아했어요. 가방에 이름을 써 줬는데, 그 가방만 찾았어요.", "털이 굳은 붓 한 자루와 아이 이름을 연습한 종이"],
	["고깃배를 탔어요. 저는 물 위가 편해요.", "바다로 나가면 산다고 다들 그랬죠. 배마다 하나씩은 물려 있었는데요.", "내가 줄을 끊었어요. 옆 배 줄을요. 아는 사람들이었어요.", "짠내가 나는 밧줄 한 토막. 끝이 칼로 잘려 있다"],
	["미용실 했어요. 여기 다들 머리가 엉망이네요, 정말.", "단골이 있었어요. 여든둘. 매주 화요일에 오셨어요.", "그 화요일에도 오셨어요. 비를 맞고. 예쁘게 해 달라고요. 해 드렸어요.", "은색 가위. 녹슬지 않게 기름종이에 싸 두었다"],
	["피아노를 가르쳤어요. 애들은 다 싫어했고요.", "손가락이 굳을까 봐 자기 전에 이불 위에서 쳐요. 웃기죠.", "윗집이 시끄럽다고 늘 뭐라 했는데, 마지막 밤에는 계속 쳐 달라고 하더라고요.", "모서리가 닳은 악보. 연필로 '천천히'라고 써 있다"],
	["구급차를 몰았어요. 사이렌 소리만 들으면 아직도 발에 힘이 들어가요.", "처음 물린 사람을 제가 실어 날랐을 거예요. 그땐 몰랐죠. 아무도.", "뒤에서 동료가 문을 두드렸어요. 세우라는 건지, 세우지 말라는 건지 모르겠더라고요. 안 세웠어요.", "두 사람이 웃고 있는 출입증"],
	["대학 떨어지고 재수하고 있었어요. 이제 시험은 안 봐도 되겠네요.", "엄마가 보온병에 국을 싸 줬어요. 아직 씻지도 못했어요.", "학원 화장실에 사흘 숨어 있었어요. 나와 보니까 아무도 없었어요. 정말로 아무도.", "뚜껑이 안 열리는 보온병"],
]
const SMALL: Array[String] = ["잠은 좀 주무셨어요? 얼굴이 말이 아니에요.", "밤에 바람 소리가 꼭 사람 말소리 같아요.", "비누 냄새 맡아 본 게 언제인지 모르겠어요.", "오늘은 조용하네요. 조용한 게 더 무서워요.",
	"다 끝나면 뭐 하고 싶어요? 저는 엘리베이터 타고 싶어요.", "아까 새가 울었어요. 진짜 새요.", "저 문, 경첩에 기름 좀 쳐야겠어요."]
## 나란히 앉은 둘이 주고받는 말. 사이마다
const TALKS := {
	"friend": [["너 그때 넘어진 거 생각하면 아직도 웃겨.", "그 얘기 좀 그만해라."], ["이거 반 먹어.", "너는?", "나는 아까 먹었어."], ["내일은 내가 물 길어 올게.", "지난번에도 그 말 했잖아."],
		["노래 하나 불러 봐.", "좀비 온다.", "그러니까 작게."], ["여기 온 지 얼마나 됐지?", "세는 거 그만뒀어. 너 오고 나서."]],
	"love": [["손 차다.", "원래 이래.", "이리 줘 봐."], ["안 자?", "너 먼저 자. 나 조금만 더 볼게."], ["우리 나중에 마당 있는 집 가자.", "여기도 마당 있어.", "울타리 말고, 마당."]],
	"foe": [["거기 내 자리야.", "이름 써 놨어?"], ["숟가락 쓰면 좀 씻어 놓지.", "네가 우리 엄마야?"], ["…", "할 말 있으면 해.", "없어."]],
	"plain": [["소금 있어요?", "저기 통에요. 조금만 남겨 줘요."], ["어젯밤에 무슨 소리 못 들었어요?", "저는 자느라고요."], ["그쪽은 어디서 왔어요?", "강 건너요.", "…거기 아직 있어요?"], ["춥네요.", "불 쪽으로 와요."]],
}
const WHY := {
	"noise": ["밤마다 떠들어요. 세 번 말했어요. 세 번.", "입을 다물고 살면 그게 산 거예요? 저는 말이라도 해야 버텨요."],
	"mess": ["먹고 나면 그대로 둬요. 쥐가 꼬이면 누가 책임지는데요.", "세상이 끝났는데 설거지 순서가 있어요? 숨이 막혀요."],
	"watch": ["저는 밤새 서 있는데 저 사람은 코를 골아요. 왜 저만 서요?", "저도 놀아요? 낮에는 제가 다 해요. 그건 안 보이나 봐요."],
	"food": ["제 몫이 줄었어요. 누가 먹었는지 다 아는데 말을 안 하는 거예요.", "제가 안 먹었어요. 안 먹었다고요. 눈으로 사람을 잡아요, 저 사람이."],
	"plain": ["그냥 싫어요. 숨 쉬는 소리까지요. 그런 사람 있잖아요.", "저도 노력했어요. 인사하면 돌아서요. 그럼 저도 돌아서야죠."],
}
const SHOUTS := [["왜 맨날 나만 갖고 그래!", "네가 먼저 시작했잖아!", "나가면 될 거 아냐, 나가면!"], ["한 번만 더 해 봐.", "하면? 하면 어쩔 건데?", "…둘 다 조용히 해요, 다 들려요!"],
	["네가 한 게 뭐가 있어!", "너보다는 많아!", "말 다 했어?"]]
const REASONS := {
	"hungry": "배가 고파서 잠이 안 왔어요. 그게 다예요. 창피해서 말을 못 했어요.",
	"hoard": "떨어지는 날이 올 거잖아요. 저번에도 그랬어요. 다들 괜찮다고 했는데, 저만 살았어요. 그래서 모았어요.",
	"kid": "담 밖에 애가 하나 와요. 밤에. 이름도 안 알려 줘요. 여기 들이자고 하면 다들 안 된다고 할까 봐요.",
	"love": "저 사람이 요새 통 못 먹어요. 아픈 것 같은데 말을 안 해요. 뭐라도 먹이려고요.",
}

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var auto := true
var of := {}                       # 이름 → {"trait", "past", "told", "me", "mood", "bed": [x, y], "day", "n", "out", "low"}
var ties := {}                     # "가|나" → 정
var loves: Array = []              # [이름, 이름]
var state := {}                    # "quarrel", "love", "theft" → 지금 벌어지는 일
var bites := {}                    # 이름 → {"from", "turn", "known", "tied", "no"}
var grief := {}                    # 이름 → {"who", "until", "sat"}
var feast := 0.0                   # 잔치가 끝나는 때 (world.now)
var near: Resident = null
var seats := {}                    # 이름 → [앉을 자리, 바라볼 곳]
var _spots := {}                   # 이름 → [서성일 자리, 언제까지]
var _queue: Array = []             # [언제, 이름 (""이면 설명), 글]
var _tick := 0.0
var _slow := 0.0
var _chat := 30.0
var _seat_at := 0.0


# ---------------------------------------------------------------- 사람과 정

static func pair(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## 글마다 고르게 흩어진 수 (짧은 이름의 hash는 아래 자리가 비슷비슷해요)
static func _mix(text: String) -> int:
	var h := absi(hash(text))
	h = (h ^ (h >> 15)) * 2246822519 & 0x7fffffff
	return (h ^ (h >> 13)) * 3266489917 & 0x7fffffff


## 타고난 궁합 (-1 ~ 1). 이름 둘이면 늘 같아요
static func spark(a: String, b: String) -> float:
	return float(_mix(pair(a, b)) % 201 - 100) / 100.0


func tie(a: String, b: String) -> float:
	return ties.get(pair(a, b), 0.0)


func nudge(a: String, b: String, v: float) -> void:
	ties[pair(a, b)] = clampf(tie(a, b) + v, -100.0, 100.0)


func nature(who: String) -> Dictionary:
	return TRAITS[int(of[who]["trait"])]


## 성격끼리 맞는 정도
func fits(a: String, b: String) -> float:
	var v := 0.0
	for e: Array in [[a, b], [b, a]]:
		if nature(e[1])["id"] in nature(e[0])["likes"]:
			v += 1.0
		if nature(e[1])["id"] in nature(e[0])["hates"]:
			v -= 1.3
	return v


## 새 식구. 처음 며칠의 인상은 궁합과 성격이 정해요
func meet(who: String, bed: Vector2i) -> void:
	of[who] = {"trait": _mix(who + "성격") % TRAITS.size(), "past": _mix(who + "지난날") % PASTS.size(), "told": 0, "me": 30.0, "mood": 60.0, "bed": [bed.x, bed.y], "day": -1, "n": 0, "out": false, "low": 0}
	for b: String in circle(who):
		ties[pair(who, b)] = spark(who, b) * 26.0 + fits(who, b) * 9.0


func bed_of(who: String) -> Vector2i:
	return Vector2i(int(of[who]["bed"][0]), int(of[who]["bed"][1]))


## 같이 사는 사람들 (나 말고). 나와 함께 나가 있는 사람은 빼요
func circle(who: String) -> Array:
	return of.keys().filter(func(b: String) -> bool: return b != who and not of[b]["out"] and not of[who]["out"] and Vector2(bed_of(b) - bed_of(who)).length() < REACH)


func lover(who: String) -> String:
	for l: Array in loves:
		if who in l:
			return l[1] if l[0] == who else l[0]
	return ""


## 화면에 있는 그 사람
func body(who: String) -> Resident:
	for r: Resident in main.residents.get_children():
		if _plain(r) and r.resident_name() == who:
			return r
	return null


static func _plain(r: Resident) -> bool:
	return not r is Friend and not r is Survivor and not r.is_queued_for_deletion()


func facility(who: String) -> Dictionary:
	return world.facilities.get(bed_of(who), {}) if of.has(who) else {}


func tell(text: String, wait := 0.0) -> void:
	_queue.append([_clock() + wait, "", text])


func say(who: String, text: String, wait := 0.0) -> void:
	_queue.append([_clock() + wait, who, text])


static func _clock() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------- 하루

func on_day(day: int) -> void:
	_tidy()
	for who: String in of:
		var r: Dictionary = of[who]
		var f := facility(who)
		r["mood"] = lerpf(r["mood"], 55.0 + 35.0 * Decor.cozy(world, bed_of(who)), 0.18)       # 아늑한 방에서 지내면 오래 머물러요
		if f.get("hungry", false):
			r["mood"] = maxf(0.0, r["mood"] - 15.0)
			_share(who)
	for i in of.size():
		for j in range(i + 1, of.size()):
			var a: String = of.keys()[i]
			var b: String = of.keys()[j]
			if b in circle(a):
				_drift(a, b)
	for who: String in grief.keys():
		if day >= int(grief[who]["until"]):
			grief.erase(who)
		elif auto and not grief[who]["sat"] and randf() < 0.22 and body(who) != null:
			tell("%s 침상이 비어 있다. 담요가 반듯하게 개어져 있고, 문은 밖에서 살며시 닫혀 있다" % who, 5.0)
			player.vit.feel("guilt", 12.0, "%s 곁에 한 번도 앉아 주지 않았다" % who)
			leave(who)
	if state.has("quarrel"):
		_stale_quarrel(day)
	if state.has("theft"):
		_steal(state["theft"])
	if state.has("love") and day - int(state["love"]["day"]) > 6:
		state.erase("love")
	if auto:
		_begin(day)
	for who: String in of.keys():
		_unhappy(who)


## 하루 치의 정
func _drift(a: String, b: String) -> void:
	var v := spark(a, b) * 5.0 + fits(a, b) * 2.6 + randf_range(-2.5, 2.5)
	var fa := facility(a)
	var fb := facility(b)
	if int(fa.get("role", 0)) == int(fb.get("role", 0)) and int(fa.get("role", 0)) > 0:
		v += 3.0                      # 같이 서 있으면 싫어도 말을 섞게 돼요
	if fa.get("hungry", false) or fb.get("hungry", false):
		v -= 4.0
	if lover(a) == b:
		v = maxf(v, 1.0)
	nudge(a, b, v)


## 굶는 사람이 있으면 정이 든 사람이 제 몫을 반 갈라 줘요
func _share(who: String) -> void:
	for b: String in circle(who):
		if tie(who, b) >= FRIENDS and not facility(b).get("hungry", true):
			facility(who)["hungry"] = false
			of[who]["mood"] += 8.0
			nudge(who, b, 6.0)
			if _by(who):
				tell("%s 제 그릇에서 반을 덜어 %s에게 밀어 준다" % [Items.ko(b, "이가"), who], 8.0)
			return


## 내가 그 사람이 사는 데 있는지
func _by(who: String) -> bool:
	return world.center_of(bed_of(who)).distance_to(player.position) < 900.0


func _begin(_day: int) -> void:
	var homes := of.keys().filter(func(w: String) -> bool: return body(w) != null and not bites.has(w))
	homes.shuffle()
	for a: String in homes:
		for b: String in circle(a):
			if not b in homes:
				continue
			if not state.has("quarrel") and tie(a, b) <= FOES and randf() < 0.6:
				begin_quarrel(a, b)
			elif tie(a, b) >= LOVERS and spark(a, b) > 0.1 and lover(a) == "" and lover(b) == "" and not state.has("love") and randf() < 0.6:
				begin_love(a, b)
	if not state.has("theft") and not main.choices.state.has("thief") and randf() < 0.3:
		for a: String in homes:
			var why := _want(a)
			if why != "" and not circle(a).is_empty():
				begin_theft(a, why)
				break
	for a: String in homes:
		var r: Dictionary = of[a]
		if r["me"] >= 70.0 and not r.has("gave") and _by(a) and randf() < 0.4:
			r["gave"] = true
			var id: String = ["can", "bandage", "candle"][randi() % 3]
			player.add_item(id, 1)
			tell("자고 일어나니 머리맡에 %s 놓여 있다. 쪽지에 %s 적혀 있다" % [Items.ko(Gear.label(id), "이가"), "\"아껴 둔 거예요. %s\"가" % a], 9.0)
			break


## 마음이 바닥인 채로 이틀이면 떠나요
func _unhappy(who: String) -> void:
	var r: Dictionary = of[who]
	r["low"] = int(r["low"]) + 1 if r["mood"] < 12.0 else 0
	if int(r["low"]) >= 2 and auto and body(who) != null and not grief.has(who):
		if _by(who):
			tell("%s 짐을 싸서 나갔다. 벽에 숯으로 '잘 있어요'라고만 써 놨다" % Items.ko(who, "이가"), 6.0)
		leave(who)


# ---------------------------------------------------------------- 떠나고, 잃고

func forget(who: String) -> void:
	of.erase(who)
	bites.erase(who)
	grief.erase(who)
	seats.erase(who)
	_spots.erase(who)
	loves = loves.filter(func(l: Array) -> bool: return not who in l)
	for k: String in ties.keys():
		if who in k.split("|"):
			ties.erase(k)
	for id: String in state.keys():
		if who in [state[id].get("a", ""), state[id].get("b", ""), state[id].get("who", "")]:
			state.erase(id)


func _empty_bed(who: String) -> void:
	if facility(who).get("resident", "") == who:
		world.set_resident(bed_of(who), "")


## 제 발로 떠나요
func leave(who: String) -> void:
	main.experts.gone(who)
	for b: String in circle(who):
		if tie(who, b) >= FRIENDS:
			of[b]["mood"] = maxf(0.0, of[b]["mood"] - 14.0)
	_empty_bed(who)
	forget(who)


## 내가 내보냈어요. 친한 사람은 나를 다시 보고, 사이가 나빴던 사람은 숨을 돌려요
func sent(who: String) -> void:
	if not of.has(who):
		return
	for b: String in circle(who):
		var t := tie(who, b)
		of[b]["me"] = clampf(of[b]["me"] + (-16.0 if t >= FRIENDS else (6.0 if t <= FOES else -3.0)), 0.0, 100.0)
	var l := lover(who)
	if l != "" and body(l) != null:
		say(l, "그럼 저도 가요. 어디든 둘이면 돼요.", 2.0)
		var at := l
		leave(who)
		leave(at)
		return
	leave(who)


## 죽거나 돌아오지 못했어요
func died(who: String) -> void:
	main.experts.lost(who)
	if not of.has(who):
		return
	var l := lover(who)
	for b: String in circle(who) if not of[who]["out"] else of.keys():
		if b != who and tie(who, b) >= FRIENDS:
			of[b]["mood"] = maxf(0.0, of[b]["mood"] - 24.0)
	if l != "" and of.has(l):
		grief[l] = {"who": who, "until": cycle.day + 5, "sat": false}
		of[l]["mood"] = 20.0
		if body(l) != null and _by(l):
			say(l, "아니에요. 아니에요, 방금까지 여기 있었어요. 방금까지요…", 3.0)
	forget(who)


## 내가 죽고 그 사람이 되었어요. 사이가 좋던 사람은 나를 믿고, 틀어졌던 사람은 등을 돌려요
func inherit(who: String) -> void:
	main.experts.lost(who)
	if not of.has(who):
		return
	var l := lover(who)
	for b: String in circle(who):
		of[b]["me"] = clampf(40.0 + tie(who, b) * 0.5, 0.0, 100.0)
	if l != "" and of.has(l):
		of[l]["me"] = 95.0
		say(l, "당신이라도 남아서 다행이에요. …정말 다행이에요.", 6.0)
	if bites.has(who):
		player.vit.infected = true
	forget(who)


## 침상과 이름을 맞춰요
func _tidy() -> void:
	var here := {}
	for bed: Vector2i in world.occupied_beds():
		here[world.facilities[bed]["resident"]] = bed
	var mates := {}
	for f: Friend in main.company.mates():
		mates[f.who] = f
	for who: String in here:
		if not of.has(who):
			meet(who, here[who])
		of[who]["bed"] = [here[who].x, here[who].y]
		of[who]["out"] = false
	for who: String in of.keys():
		if here.has(who) or not of.has(who):
			continue
		if mates.has(who):
			of[who]["out"] = true
		elif of[who]["out"] or world.is_loaded(world.sector_key(bed_of(who))):
			leave(who)                # 길에서 헤어졌거나, 침상을 치웠어요
	world.taken = of


# ---------------------------------------------------------------- 다툼

func begin_quarrel(a: String, b: String) -> void:
	var ia: String = nature(a)["id"]
	var ib: String = nature(b)["id"]
	var why := "plain"
	var first := a
	if facility(a).get("hungry", false) or facility(b).get("hungry", false) or state.has("theft"):
		why = "food"
	elif "lively" in [ia, ib] and ia != ib:
		why = "noise"
		first = b if ia == "lively" else a
	elif "neat" in [ia, ib] and ia != ib:
		why = "mess"
		first = a if ia == "neat" else b
	elif int(facility(a).get("role", 0)) == 1 or int(facility(b).get("role", 0)) == 1:
		why = "watch"
		first = a if int(facility(a).get("role", 0)) == 1 else b
	state["quarrel"] = {"a": first, "b": b if first == a else a, "why": why, "day": cycle.day, "loud": -1, "heard": [], "tried": -1}


## 저녁에 한 번씩 소리를 질러요. 담 밖에서도 들려요
func _shouting(c: Dictionary) -> void:
	if int(c["loud"]) == cycle.day or not gathering():
		return
	var ra := body(c["a"])
	var rb := body(c["b"])
	if ra == null or rb == null or ra.position.distance_to(player.position) > 900.0:
		return
	c["loud"] = cycle.day
	c["until"] = world.now + 14.0
	var lines: Array = SHOUTS[randi() % SHOUTS.size()]
	var third := circle(c["a"]).filter(func(w: String) -> bool: return w != c["b"] and body(w) != null)
	for i in 3:
		var who: String = [c["a"], c["b"], c["a"]][i]
		if i == 2 and String(lines[2]).begins_with("…"):
			if third.is_empty():
				continue
			who = third[0]
		say(who, lines[i], 1.0 + i * 3.4)
	world.make_noise.call_deferred(ra.position, SHOUT)
	for w: String in third:
		of[w]["mood"] = maxf(0.0, of[w]["mood"] - 5.0)


func _stale_quarrel(day: int) -> void:
	var c: Dictionary = state["quarrel"]
	var a: String = c["a"]
	var b: String = c["b"]
	if tie(a, b) > FOES * 0.5:
		state.erase("quarrel")
		return
	if day - int(c["day"]) < 3 or body(a) == null or body(b) == null:
		return
	if randf() < 0.5:
		# 주먹이 오갔어요
		for who: String in [a, b]:
			body(who).health = 30.0
			of[who]["mood"] = maxf(0.0, of[who]["mood"] - 14.0)
		nudge(a, b, -12.0)
		c["day"] = day
		if _by(a):
			tell("%s 눈두덩이 부었고 %s 입술이 터졌다. 아무도 무슨 일인지 말하지 않는다" % [Items.ko(a, "은는"), Items.ko(b, "은는")], 6.0)
	else:
		var goes: String = a if of[a]["me"] + of[a]["mood"] < of[b]["me"] + of[b]["mood"] else b
		if _by(goes):
			tell("%s 새벽에 나갔다. 통조림 몇 개가 같이 없어졌고, 담요에는 쪽지가 있다. \"둘 중 하나는 가야 했어요\"" % Items.ko(goes, "이가"), 6.0)
		_take(2)
		state.erase("quarrel")
		leave(goes)


func _quarrel_acts(who: String, ask: TalkAsk) -> Array:
	var c: Dictionary = state["quarrel"]
	if not who in [c["a"], c["b"]]:
		return []
	var other: String = c["b"] if who == c["a"] else c["a"]
	if not who in c["heard"]:
		return [["%s하고 왜 그러는지 묻기" % other, func() -> void:
			c["heard"].append(who)
			of[who]["me"] = minf(100.0, of[who]["me"] + 4.0)
			ask.line = WHY[c["why"]][0 if who == c["a"] else 1]]]
	var out := [["네 말이 맞다고 하기", func() -> void:
		of[who]["me"] = minf(100.0, of[who]["me"] + 12.0)
		of[other]["me"] = maxf(0.0, of[other]["me"] - 16.0)
		of[other]["mood"] = maxf(0.0, of[other]["mood"] - 18.0)
		nudge(who, other, -6.0)
		c["day"] = cycle.day - 2
		ask.line = "거봐요. 저만 그렇게 생각하는 거 아니죠?"
		if body(other) != null:
			say(other, "…다 들었어요.", 3.0)]]
	if other in c["heard"] and int(c["tried"]) != cycle.day:
		out.append(["둘을 앉혀 놓고 이야기하기", func() -> void:
			c["tried"] = cycle.day
			ask.done = true
			player.begin_chore(7.0, func() -> void: _settle(c), "")])
	return out


## 둘을 앉혀 놓았어요. 나를 믿을수록 잘 돼요
func _settle(c: Dictionary) -> void:
	var a: String = c["a"]
	var b: String = c["b"]
	if not of.has(a) or not of.has(b):
		return
	if randf() < 0.3 + (of[a]["me"] + of[b]["me"]) / 170.0:
		ties[pair(a, b)] = 4.0
		for who: String in [a, b]:
			of[who]["me"] = minf(100.0, of[who]["me"] + 8.0)
			of[who]["mood"] = minf(100.0, of[who]["mood"] + 10.0)
		state.erase("quarrel")
		player.vit.cheer(8.0)
		say(a, "…미안해. 내가 좀 심했어.", 0.5)
		say(b, "나도. 물 마실래?", 3.5)
	else:
		say(a, "됐어요. 더 말해 봤자예요.", 0.5)
		tell("%s 먼저 일어난다. 오늘은 아닌 것 같다" % Items.ko(a, "이가"), 3.5)


# ---------------------------------------------------------------- 사랑

func begin_love(a: String, b: String) -> void:
	loves.append([a, b])
	state["love"] = {"a": a, "b": b, "day": cycle.day}
	for who: String in [a, b]:
		of[who]["mood"] = minf(100.0, of[who]["mood"] + 20.0)


func _love_acts(who: String, ask: TalkAsk) -> Array:
	var c: Dictionary = state["love"]
	if not who in [c["a"], c["b"]]:
		return []
	var other: String = c["b"] if who == c["a"] else c["a"]
	if not c.get("told", false):
		return [["요즘 좋아 보인다고 하기", func() -> void:
			c["told"] = true
			ask.line = "티 나요? …%s요. 이런 때에 웃기죠. 근데 이런 때니까요." % other]]
	var n := eats()
	return [["조촐한 잔치를 열어 주기      (먹을 것 넷)", func() -> void:
		if n < 4:
			ask.line = "마음만 받을게요. 다들 배고픈데 잔치는요."
			return
		_take(4)
		throw_feast()
		ask.done = true]]


## 다 같이 모여 앉아서 먹어요
func throw_feast() -> void:
	var c: Dictionary = state["love"]
	feast = world.now + 420.0
	_seat_at = 0.0
	for who: String in circle(c["a"]) + [c["a"]]:
		of[who]["mood"] = minf(100.0, of[who]["mood"] + 26.0)
		of[who]["me"] = minf(100.0, of[who]["me"] + 9.0)
		for b: String in circle(who):
			if who < b:
				nudge(who, b, 9.0)
	player.vit.cheer(30.0)
	player.vit.feel("proud", 14.0, "%s 웃으니까 다들 따라 웃었다" % Items.ko(c["a"], "이가"))
	say(c["a"], "반지는 없어요. 너트예요. 맞는 걸 찾느라 사흘 걸렸어요.", 14.0)
	say(c["b"], "커. …안 뺄 거야.", 18.0)
	state.erase("love")


# ---------------------------------------------------------------- 도둑

const EATS: Array[String] = ["food", "can", "ramen", "jerky"]


## 나와 거점이 가진 먹을 것의 수
func eats() -> int:
	var n := 0
	for id in EATS:
		n += player.get_item(id)
	for e: Array in main.choices.pantry():
		n += int(e[1][e[2]])
	return n


## 보관함부터 덜고, 모자라면 내 가방에서
func _take(n: int) -> void:
	for e: Array in main.choices.pantry():
		var k := mini(n, int(e[1][e[2]]))
		e[1][e[2]] = int(e[1][e[2]]) - k
		if int(e[1][e[2]]) <= 0:
			e[1].erase(e[2])
		world.touch(e[0])
		n -= k
	for id in EATS:
		var k := mini(maxi(n, 0), player.get_item(id))
		if k > 0:
			player.add_item(id, -k)
			n -= k


## 훔칠 까닭이 있는지
func _want(who: String) -> String:
	if lover(who) != "" and bites.has(lover(who)):
		return "love"
	if facility(who).get("hungry", false):
		return "hungry"
	if of[who]["me"] > 65.0:
		return ""
	if nature(who)["id"] == "sly":
		return "hoard"
	return "kid" if randf() < 0.12 else ""


func begin_theft(who: String, why: String) -> void:
	if main.choices.pantry().is_empty():
		return
	state["theft"] = {"who": who, "why": why, "day": cycle.day, "n": 0, "found": false}
	_steal(state["theft"])


func _steal(c: Dictionary) -> void:
	if not of.has(c["who"]):
		state.erase("theft")
		return
	var all: Array = main.choices.pantry()
	if all.is_empty() or body(c["who"]) == null:
		return
	var one: Array = all[randi() % all.size()]
	var n := mini(2, int(one[1][one[2]]) - 1)
	one[1][one[2]] = int(one[1][one[2]]) - n
	world.touch(one[0])
	c["n"] = int(c["n"]) + 1
	if _by(c["who"]):
		tell(["%s 수가 안 맞는다. 자물쇠도 문도 멀쩡하다" % Gear.label(one[2]), "%s 또 줄었다. 밖에서 들어온 자국은 없다" % Items.ko(Gear.label(one[2]), "이가"), "이제 다들 서로의 가방을 본다. %s 또 줄었다" % Items.ko(Gear.label(one[2]), "이가")][mini(int(c["n"]), 3) - 1], 7.0)
	if int(c["n"]) >= 3:
		var living := circle(c["who"]) + [c["who"]]
		for i in living.size():
			for j in range(i + 1, living.size()):
				nudge(living[i], living[j], -6.0)
	if int(c["n"]) >= 5:
		# 들통나서 밤중에 쫓겨나요
		var who: String = c["who"]
		if _by(who):
			tell("밤새 말다툼 소리가 났다. 아침에 보니 %s 침상이 비었고, 통조림 여섯 개가 한가운데 쌓여 있다" % who, 7.0)
			player.add_item("can", 6)
		for b: String in circle(who):
			of[b]["mood"] = maxf(0.0, of[b]["mood"] - 10.0)
		leave(who)


## 다른 사람들은 누구를 의심하는지. 사이가 나쁜 사람을 먼저 대요. 가끔은 정말 봤어요
func _blame(who: String, c: Dictionary) -> String:
	var others := circle(who)
	if others.is_empty():
		return "글쎄요. 저는 아니에요."
	if c["who"] in others and tie(who, c["who"]) < FRIENDS and absi(hash([who, c["day"]])) % 3 == 0:
		return "…말해도 돼요? %s 밤에 깨 있더라고요. 뭘 까는 소리도 났고." % Items.ko(c["who"], "이가")
	others.sort_custom(func(a: String, b: String) -> bool: return tie(who, a) < tie(who, b))
	if tie(who, others[0]) < 0.0:
		return "%s요. 본 건 아니에요. 근데 그럴 사람이 또 있어요?" % others[0]
	return "여기 그럴 사람 없어요. 숫자를 잘못 세신 거 아니에요?"


func _theft_acts(who: String, ask: TalkAsk) -> Array:
	var c: Dictionary = state["theft"]
	if int(c["n"]) <= 0 or not (who == c["who"] or c["who"] in circle(who)):
		return []
	if who == c["who"] and c["found"]:
		if not c.get("said", false):
			return [["깡통을 내려놓고 묻기", func() -> void:
				c["said"] = true
				ask.line = REASONS[c["why"]]]]
		return [["아무에게도 말하지 않겠다고 하기", func() -> void:
			of[who]["me"] = minf(100.0, of[who]["me"] + 26.0)
			of[who]["mood"] = minf(100.0, of[who]["mood"] + 12.0)
			state.erase("theft")
			player.vit.feel("proud", 8.0, "%s 그 뒤로 내 눈을 똑바로 본다" % Items.ko(who, "이가"))
			ask.line = "…다시는 안 그럴게요. 정말로요."],
			["모두 앞에서 말하기", func() -> void:
			for b: String in circle(who):
				nudge(who, b, -30.0)
				of[b]["me"] = minf(100.0, of[b]["me"] + 4.0)
			of[who]["me"] = maxf(0.0, of[who]["me"] - 30.0)
			of[who]["mood"] = maxf(0.0, of[who]["mood"] - 30.0)
			player.add_item("can", mini(3, int(c["n"])))
			state.erase("theft")
			player.vit.feel("guilt", 8.0, "%s 고개를 못 들었다. 다들 보고 있었다" % Items.ko(who, "이가"))
			ask.done = true
			say(who, "…여기요. 남은 거예요.", 0.5)]]
	return [["없어진 통조림 이야기를 꺼내기", func() -> void:
		ask.line = "저요? 저는 아니에요. 왜 저한테 그러세요?" if who == c["who"] else _blame(who, c)],
		["네가 가져갔느냐고 묻기", func() -> void:
		of[who]["me"] = maxf(0.0, of[who]["me"] - (6.0 if who == c["who"] else 18.0))
		of[who]["mood"] = maxf(0.0, of[who]["mood"] - 10.0)
		ask.line = "무슨 소리예요. 뒤져 보시든가요." if who == c["who"] else "지금 저를 도둑으로 보는 거예요? …그래요, 뒤져 봐요. 다 봐요."]]


## 침상 밑을 들여다봐요
func look_under(bed: Vector2i) -> String:
	var who: String = world.facilities.get(bed, {}).get("resident", "")
	if who == "":
		return "먼지뿐이다"
	_tidy()
	var out := String(PASTS[int(of[who]["past"])][3]) if Experts.of(who) == "" else String(Experts.JOBS[Experts.of(who)]["keep"])
	var c: Dictionary = state.get("theft", {})
	if c.get("who", "") == who:
		c["found"] = true
		out = "빈 통조림 깡통이 셋. 하나에는 숟가락이 꽂혀 있다"
	elif bites.has(who):
		bites[who]["known"] = true
		out = "둘둘 말아 숨긴 붕대. 안쪽이 검게 말라붙었다"
	elif lover(who) != "":
		out += ". 그 옆에 마른 꽃을 꽂은 컵이 있다"
	var r := body(who)
	if r != null and r.position.distance_to(player.position) < 220.0 and not player.asleep:
		of[who]["me"] = maxf(0.0, of[who]["me"] - 9.0)
		out += "\n%s 이쪽을 보고 있다" % Items.ko(who, "이가")
	return out


# ---------------------------------------------------------------- 물린 것을 숨기는 밤

## 좀비에게 맞았어요 (zombie.gd). 가끔은 물린 거예요
func nip(r: Resident) -> void:
	var who := r.resident_name()
	if who == "" or r.health <= 0.0 or bites.has(who) or randf() >= NIP:
		return
	infect(who)
	if r.position.distance_to(player.position) < 420.0 and randf() < 0.45:
		tell("%s 팔을 등 뒤로 감춘다" % Items.ko(who, "이가"), 4.0)


## 다음 밤에 변해요. 남은 밤이 짧으면 그다음 밤에
func infect(who: String) -> void:
	_tidy()
	var wait := maxf(0.0, DayCycle.DAY_LEN - cycle.clock) + randf_range(700.0, 2900.0)
	if cycle.is_night:
		wait = randf_range(900.0, 1500.0) if cycle.clock < DayCycle.DAY_LEN + 1500.0 else DayCycle.DAY_LEN * 2.0 - cycle.clock + DayCycle.NIGHT_LEN + randf_range(700.0, 2500.0)
	elif wait < 1500.0:
		wait += DayCycle.DAY_LEN + DayCycle.NIGHT_LEN
	bites[who] = {"from": world.now, "turn": world.now + wait, "known": false, "tied": false, "no": 0}


## 얼마나 번졌는지 (0 ~ 1)
func spread(who: String) -> float:
	if not bites.has(who):
		return 0.0
	var b: Dictionary = bites[who]
	return clampf((world.now - float(b["from"])) / maxf(1.0, float(b["turn"]) - float(b["from"])), 0.0, 1.0)


func _signs(who: String) -> String:
	var k := spread(who)
	if bites[who]["tied"]:
		return "손목이 침상에 묶여 있다. 풀어 달라고는 하지 않는다"
	return "소매를 손목까지 내려 잡고 있다" if k < 0.4 else ("이마가 번들거린다. 물만 마신다" if k < 0.75 else "입술이 하얗다. 이름을 두 번 불러야 고개를 든다")


func _bite_acts(who: String, ask: TalkAsk) -> Array:
	var b: Dictionary = bites.get(who, {})
	if not b.get("known", false):
		return [["팔을 걷어 보라고 하기", func() -> void:
			if b.is_empty():
				of[who]["me"] = maxf(0.0, of[who]["me"] - 5.0)
				ask.line = "…아무것도 없어요. 됐죠? 다음에는 그냥 물어봐 주세요."
			elif of[who]["me"] >= 34.0 or int(b["no"]) >= 1:
				b["known"] = true
				ask.line = "…말하려고 했어요. 오늘은 말하려고 했는데. 어제도요."
			else:
				b["no"] = int(b["no"]) + 1
				ask.line = "긁힌 거예요. 철조망에요. 안 보여 드릴래요."]]
	if b["tied"]:
		return [["묶은 것을 풀어 주기", func() -> void:
			b["tied"] = false
			ask.line = "…고마워요. 근데, 괜찮겠어요?"]]
	var out := []
	var cure := "cure" if player.get_item("cure") > 0 else ("booster" if player.get_item("booster") > 0 and player.get_item("antibiotic") > 0 else "")
	if cure != "":
		out.append(["귀한 약을 쓰기      (%s)" % ("시제품 치료제" if cure == "cure" else "면역제와 항생제"), func() -> void:
			player.add_item(cure, -1)
			if cure == "booster":
				player.add_item("antibiotic", -1)
			heal(who)
			ask.line = "이걸 저한테요? 저한테 쓰면 안 되는 거잖아요. …고맙습니다. 살게요. 어떻게든 살게요."])
	out.append(["밤에는 침상에 묶어 두자고 하기", func() -> void:
		b["tied"] = true
		of[who]["me"] = minf(100.0, of[who]["me"] + 4.0)
		ask.line = "그래요. 그게 맞아요. 세게 묶어 줘요. 제가 뭐라고 해도요."])
	if spread(who) > 0.55:
		out.append(["마지막까지 곁에 있어 주기", func() -> void:
			ask.done = true
			player.begin_chore(12.0, func() -> void: _last_hour(who), "")])
	return out


func heal(who: String) -> void:
	player.gain_tree_xp("medic", 20.0)
	bites.erase(who)
	of[who]["me"] = 100.0
	of[who]["mood"] = 80.0
	for b: String in circle(who):
		if tie(who, b) >= FRIENDS:
			of[b]["me"] = minf(100.0, of[b]["me"] + 15.0)
	player.vit.feel("proud", 30.0, "%s 열이 내린 날 아침에 창문을 열었다" % Items.ko(who, "이가"))


func _last_hour(who: String) -> void:
	var r := body(who)
	if r == null or not bites.has(who):
		return
	say(who, String(["창문 좀 열어 줄래요. …바람 좋다.", "다음 사람한테 제 자리 주세요. 볕이 잘 들어요.", "이제 안 무서워요. 이상하죠."][absi(hash(who)) % 3]))
	get_tree().call_group("fx_view", "corpse", r.position, r.look, "person")
	player.vit.feel("guilt", 10.0, "%s 손이 식을 때까지 잡고 있었다" % who)
	player.vit.feel("proud", 8.0, "%s 혼자가 아니었다" % Items.ko(who, "은는"))
	var l := lover(who)
	died(who)
	if grief.has(l):
		grief[l]["sat"] = true             # 작별은 했어요
	world.set_resident(r.bed, "")


## 물린 사람이 변해요
func turn(who: String) -> void:
	var r := body(who)
	if r == null:
		return                       # 멀리 있어요. 돌아왔을 때 알게 돼요
	var b: Dictionary = bites[who]
	var late := world.now - float(b["turn"]) > 240.0
	var tied: bool = b["tied"]
	var knew: bool = b["known"]
	var home := r.position.distance_to(player.position) < 900.0
	var names := [who]
	if late and not tied:
		for o: String in circle(who):
			if body(o) != null and randf() < 0.3:
				names.append(o)
	for n: String in names:
		var one := body(n)
		var z := rise(one, tied and n == who)
		if late:
			z.rise = 0.0
			z.state = Zombie.State.WANDER
		died(n)
		world.set_resident(one.bed, "")
		one.queue_free()
	if late:
		tell("거점이 너무 조용하다. 문 안쪽에 손톱자국이 나 있다" if not tied else "%s 침상에서 뭔가가 끈을 당기는 소리가 난다" % who, 2.0)
	elif home:
		tell("%s 묶인 침상이 덜컹거린다. 이제 이름을 불러도 대답하지 않는다" % Items.ko(who, "이가") if tied else "어두운 방에서 누가 침상째 넘어지는 소리가 났다", 0.5)
		if player.asleep and not tied:
			main.sleep.wake("")
	player.vit.feel("guilt", 20.0 if knew and not tied else 9.0, "%s 물린 것을 알고 있었다" % Items.ko(who, "이가") if knew else "%s 왜 소매를 내리고 있는지 묻지 않았다" % Items.ko(who, "이가"))


## 그 사람의 옷을 그대로 입은 좀비로 일어나요
func rise(r: Resident, tied: bool) -> Zombie:
	var z: Zombie = main.make_zombie_at(r.position, "walker")
	var look := looks(r.resident_name())
	z.rise = randf_range(2.5, 4.5)
	z.tied = tied
	z.look = r.look
	z.set_meta("look", ["zombie2" if look["body"] == "woman" else "zombie", Art.tints(look["coat"].darkened(0.12), Color("9a9d88"), look["pants"], Color("33302e"), look["hair"])])
	return z


## 사람마다 다른 옷과 머리
static func looks(who: String) -> Dictionary:
	var salt := _mix(who + "옷")
	var out := {
		"coat": [Color("5f8a68"), Color("a8703a"), Color("5a7a96"), Color("9a5a52"), Color("7a6a92"), Color("b59a5a"), Color("4f6a5a"), Color("8a8478")][salt % 8],
		"pants": [Color("565c4e"), Color("4a4a56"), Color("5e5044"), Color("3f4a58")][salt / 8 % 4],
		"skin": Folk.skin(salt), "hair": Folk.hair(salt), "body": Folk.body(salt), "mop": Folk.mop(salt),
	}
	out.merge(Experts.look(who), true)
	return out


# ---------------------------------------------------------------- 저녁 자리와 서성임

func gathering() -> bool:
	if world.now < feast or world.gale > 0.4 or world.blizzard > 0.4:
		return true
	return cycle.clock > DayCycle.DAY_LEN - DUSK and cycle.clock < DayCycle.DAY_LEN + LATE


## 이 사람이 지금 있을 자리. 정해 줄 것이 없으면 Vector2.INF
func place(r: Resident) -> Vector2:
	var who := r.resident_name()
	if not of.has(who):
		return Vector2.INF
	if grief.has(who) or bites.has(who) and (bites[who]["tied"] or spread(who) > 0.4):
		return r._home
	if r.role() == 1:
		return Vector2.INF
	var c: Dictionary = state.get("quarrel", {})
	if world.now < float(c.get("until", 0.0)) and who == c.get("a", "") and body(c["b"]) != null:
		var foe := body(c["b"])
		return foe.position + (r.position - foe.position).normalized() * 40.0
	if seats.has(who):
		return seats[who][0]
	if r.role() >= 2 or r.hungry():
		return Vector2.INF
	return _stroll(r, who)


## 앉아 있을지
func sits(r: Resident) -> bool:
	var who := r.resident_name()
	if grief.has(who) or bites.has(who) and (bites[who]["tied"] or spread(who) > 0.4):
		return true
	return seats.has(who) and r.role() != 1 and world.now >= float(state.get("quarrel", {}).get("until", 0.0))


func faces(r: Resident) -> Vector2:
	var who := r.resident_name()
	return seats[who][1] if seats.has(who) else Vector2.INF


## 낮에는 정이 든 사람 곁을 오가요
func _stroll(r: Resident, who: String) -> Vector2:
	var s: Array = _spots.get(who, [Vector2.INF, 0.0])
	if world.now > float(s[1]):
		var at := r._home
		var best := lover(who)
		if best == "" or body(best) == null:
			best = ""
			for b: String in circle(who):
				if tie(who, b) >= FRIENDS * 0.6 and body(b) != null and (best == "" or tie(who, b) > tie(who, best)):
					best = b
		if best != "" and randf() < 0.55:
			at = _beside(body(best).position)
		elif randf() < 0.45:
			at = _beside(r._home + Vector2.from_angle(randf() * TAU) * 110.0)
		s = [at, world.now + randf_range(12.0, 45.0)]
		_spots[who] = s
	return s[0]


## 그 곁의 설 수 있는 칸 (거점 안에서만)
func _beside(at: Vector2) -> Vector2:
	var c := world.cell_of(at)
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.ZERO]:
		if world.walkable(c + d, 0) and world.zone_of(c + d) >= 0:
			return world.center_of(c + d)
	return Vector2.INF


## 화덕 둘레에 자리를 나눠요. 친한 사람끼리 붙어 앉고, 틀어진 사람은 떨어져서 등을 돌려요
func arrange() -> void:
	seats.clear()
	var left := of.keys().filter(func(w: String) -> bool: return body(w) != null and not grief.has(w) and int(facility(w).get("role", 0)) != 1 and not (bites.has(w) and spread(w) > 0.4))
	while not left.is_empty():
		var first: String = left[0]
		var group := [first] + circle(first).filter(func(w: String) -> bool: return w in left)
		for w: String in group:
			left.erase(w)
		if group.size() < 2:
			continue
		var mid := Vector2.ZERO
		for w: String in group:
			mid += Vector2(bed_of(w)) / group.size()
		var hearth := Vector2i(-1, -1)
		var far := 20.0
		for cell: Vector2i in world.facilities:
			if world.facilities[cell]["type"] == "C" and Vector2(cell).distance_to(mid) < far:
				far = Vector2(cell).distance_to(mid)
				hearth = cell
		if hearth.x < 0:
			hearth = world.cell_of(body(first)._home)
		if _danger(world.center_of(hearth)):
			continue
		# 줄 세우기: 바로 앞사람과 제일 친한 사람이 그다음에
		var row := [group.pop_front()]
		while not group.is_empty():
			group.sort_custom(func(a: String, b: String) -> bool: return tie(row[-1], a) > tie(row[-1], b))
			row.append(group.pop_front())
		var out: Array[Vector2i] = []
		var ring: Array[Vector2i] = []
		for y in range(-6, 7):
			for x in range(-6, 7):
				var c := hearth + Vector2i(x, y)
				var d := Vector2(x, y).length()
				if d < 1.1 or d > 6.0 or not world.walkable(c, 0) or world.zone_of(c) < 0:
					continue
				if d < 2.3:
					ring.append(c)
				elif d > 3.0:
					out.append(c)
		var at := func(c: Vector2i) -> float: return Vector2(c - hearth).angle()
		ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return at.call(a) < at.call(b))
		var foes: Array = [state["quarrel"]["b"]] if state.has("quarrel") else []
		for w: String in row:
			if w in foes and not out.is_empty() or ring.is_empty():
				if out.is_empty():
					continue
				var c: Vector2i = out.pop_at(randi() % out.size())
				seats[w] = [world.center_of(c), world.center_of(c) * 2.0 - world.center_of(hearth)]
			else:
				var c: Vector2i = ring.pop_front()
				if ring.size() > row.size():
					ring.pop_front()       # 여유가 있으면 한 칸씩 띄워요
				seats[w] = [world.center_of(c), world.center_of(hearth)]


## 좀비가 가까우면 자리를 접어요
func _danger(at: Vector2) -> bool:
	for z: Node2D in get_tree().get_nodes_in_group("zombies"):
		if z.get("level") == 0 and not z.get("dozing") and not z.get("tied") and z.position.distance_to(at) < 330.0:
			return true
	return false


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	near = null
	for e: Array in _queue.duplicate():
		if _clock() >= float(e[0]):
			_queue.erase(e)
			_speak(e)
			break
	if player.dead:
		return
	var best := 62.0
	if player.level == 0 and player.vehicle == null and world.floors.now == 0:
		for r: Resident in main.residents.get_children():
			if _plain(r) and r.position.distance_to(player.position) < best:
				best = r.position.distance_to(player.position)
				near = r
	_slow -= 0.2
	if _slow > 0.0:
		return
	_slow = 1.0
	_tidy()
	for who: String in bites.keys():
		if bites.has(who) and world.now >= float(bites[who]["turn"]):
			turn(who)
	if state.has("quarrel"):
		_shouting(state["quarrel"])
	if not gathering():
		if not seats.is_empty():
			seats.clear()
	elif world.now > _seat_at or world.now < _seat_at - 60.0:
		_seat_at = world.now + 20.0
		arrange()
	_chat -= 1.0
	if _chat <= 0.0:
		_chat = randf_range(28.0, 70.0)
		_overhear()


func _speak(e: Array) -> void:
	if e[1] == "":
		player.message.emit(e[2])
		return
	var r := body(e[1])
	if r == null or r.position.distance_to(player.position) < 460.0:
		player.message.emit("%s: %s" % [e[1], e[2]])


## 가까이 있는 둘의 말이 들려요
func _overhear() -> void:
	if not _queue.is_empty() or main.ask != null or player.asleep:
		return
	for r: Resident in main.residents.get_children():
		if not _plain(r) or r.position.distance_to(player.position) > 300.0 or not of.has(r.resident_name()):
			continue
		var a := r.resident_name()
		for b: String in circle(a):
			var o := body(b)
			if o == null or o.position.distance_to(r.position) > 125.0 or grief.has(a) or grief.has(b):
				continue
			var t := tie(a, b)
			var kind := "love" if lover(a) == b else ("friend" if t >= FRIENDS else ("foe" if t <= FOES * 0.6 else "plain"))
			var lines: Array = TALKS[kind][randi() % TALKS[kind].size()]
			for i in lines.size():
				say([a, b][i % 2], lines[i], i * 2.8)
			return


# ---------------------------------------------------------------- 말 걸기

func hint() -> String:
	return "E: 말 걸기" if near != null else ""


func touch() -> bool:
	if near == null:
		return false
	talk(near)
	return true


func talk(r: Resident) -> void:
	_tidy()
	if not of.has(r.resident_name()):
		return
	r._face(player.position - r.position)
	main.open_ask(TalkAsk.new(self, r))


## 침상 창에 적을, 그 사람의 겉모습
func glimpse(who: String) -> Array[String]:
	var out: Array[String] = []
	if not of.has(who):
		return out
	out.append(nature(who)["text"])
	if bites.has(who):
		out.append(_signs(who))
	if grief.has(who):
		out.append("빈 침상 쪽만 보고 있다. 부르면 고개만 끄덕인다")
	elif of[who]["mood"] < 25.0:
		out.append("짐을 풀지 않고 머리맡에 세워 두었다")
	var l := lover(who)
	if l != "":
		out.append("%s 같은 컵을 쓴다" % Items.ko(l, "과와"))
	else:
		var best := ""
		for b: String in circle(who):
			if absf(tie(who, b)) >= FRIENDS and (best == "" or absf(tie(who, b)) > absf(tie(who, best))):
				best = b
		if best != "":
			out.append(("%s 자주 붙어 있다" % Items.ko(best, "과와")) if tie(who, best) > 0.0 else ("%s 들어오면 자리에서 일어난다" % Items.ko(best, "이가")))
	return out


## 이야기 나누기. 급한 일부터, 그다음에는 지난 이야기
func chat(who: String) -> String:
	var r: Dictionary = of[who]
	var fresh := int(r["day"]) != cycle.day
	r["n"] = 1 if fresh else int(r["n"]) + 1
	if fresh:
		r["day"] = cycle.day
		r["me"] = minf(100.0, r["me"] + 7.0)
		r["mood"] = minf(100.0, r["mood"] + 4.0)
	if grief.has(who):
		return ["…", "어제 걔 신발을 닦아 놨어요. 왜 그랬는지 모르겠어요.", "밥은 두 그릇 푸게 돼요. 아직도요."][mini(int(r["n"]), 3) - 1]
	var urgent := _urgent(who)
	if int(r["n"]) <= urgent.size():
		return urgent[int(r["n"]) - 1]
	if fresh or int(r["n"]) == urgent.size() + 1:
		var told := int(r["told"])
		if told < 3 and r["me"] >= [0.0, 38.0, 58.0][told] and int(r.get("told_day", -1)) != cycle.day:
			r["told"] = told + 1
			r["told_day"] = cycle.day
			return PASTS[int(r["past"])][told] if Experts.of(who) == "" else Experts.JOBS[Experts.of(who)]["tales"][told]
	return SMALL[absi(hash([who, cycle.day, r["n"]])) % SMALL.size()]


func _urgent(who: String) -> Array[String]:
	var out: Array[String] = []
	if bites.has(who):
		if of[who]["me"] >= 62.0 and not bites[who]["known"]:
			bites[who]["known"] = true
			out.append("…할 말이 있어요. 문 좀 닫고요. 저 물렸어요. 다른 사람들한테는, 아직요.")
		elif not bites[who]["known"]:
			out.append("감기예요. 요 며칠 밤에 추웠잖아요. 가까이 오지 마세요, 옮아요.")
		else:
			out.append("오늘은 좀 괜찮은 것 같아요. …안 괜찮은 거 알아요.")
	for b: String in circle(who):
		if bites.has(b) and not bites[b]["known"]:
			if lover(who) == b:
				out.append("%s요? 감기예요. 제가 볼게요. 들어가지 마세요, 지금 자요. …자니까 들어가지 마시라고요." % b)
			elif tie(who, b) >= 14.0 and of[who]["me"] >= 24.0:
				out.append("저기, %s 팔 좀 봐 주세요. 저한테는 괜찮다고만 해요. 씻지도 않으려고 하고요." % b)
	var l := lover(who)
	if l != "" and of[l]["out"]:
		out.append("%s 무사히 데려와 주세요. 약속해요. 저는 그거면 돼요." % Items.ko(l, "을를"))
	elif l != "":
		out.append("%s 웃을 때 한쪽만 올라가는 거 봤어요? …아무것도 아니에요." % Items.ko(l, "이가"))
	for b: String in circle(who):
		if tie(who, b) <= FOES and out.size() < 3:
			out.append("%s하고는 같은 조에 넣지 말아 주세요. 부탁이에요." % b)
			break
	return out


func case_acts(who: String, ask: TalkAsk) -> Array:
	var out := []
	if grief.has(who):
		if not grief[who]["sat"]:
			out.append(["말없이 곁에 앉아 있기", func() -> void:
				ask.done = true
				player.begin_chore(10.0, func() -> void:
					if not grief.has(who):
						return
					grief[who]["sat"] = true
					grief[who]["until"] = int(grief[who]["until"]) - 2
					of[who]["me"] = minf(100.0, of[who]["me"] + 18.0)
					of[who]["mood"] += 14.0
					player.vit.stress = maxf(0.0, player.vit.stress - 15.0)
					say(who, "…고마워요. 아무 말도 안 해 줘서.", 0.3), "")])
		return out
	if state.has("quarrel"):
		out += _quarrel_acts(who, ask)
	if state.has("love"):
		out += _love_acts(who, ask)
	if state.has("theft"):
		out += _theft_acts(who, ask)
	return out + _bite_acts(who, ask)


class TalkAsk extends Ask:
	var home: Bonds
	var r: Resident
	var who := ""
	var line := ""

	func _init(h: Bonds, one: Resident) -> void:
		home = h
		r = one
		who = one.resident_name()

	func acts() -> Array:
		if not home.of.has(who):
			return []
		var out := [["이야기 나누기", func() -> void: line = home.chat(who)]]
		out += home.main.experts.acts(who, self)
		out += home.case_acts(who, self)
		if home.grief.has(who):
			return out
		var f: Dictionary = home.facility(who)
		out.append(["다른 일을 맡기기      (지금은 %s)" % (main.ROLE_NAMES[int(f.get("role", 0))] if int(f.get("role", 0)) > 0 or Experts.of(who) == "" else Experts.title(who)), func() -> void:
			f["role"] = (int(f.get("role", 0)) + 1) % 4
			world.touch(r.bed)
			home._seat_at = 0.0
			line = ["그럼 좀 쉴게요.", "창은 제가 들게요. 서 있을게요.", "가게요? 네, 셈은 자신 있어요.", "망치질이요? 재료만 보관함에 넣어 두세요."][f["role"]]])
		out.append(["같이 나가자고 하기", func() -> void:
			if home.bites.has(who):
				line = "저는… 오늘은 안 될 것 같아요. 다음에요."
				return
			var said: String = main.company.take_out(r.bed)
			player.message.emit(said)
			done = true])
		out.append(["나가 달라고 하기", func() -> void:
			var bed := r.bed
			player.message.emit("%s 한참 서 있다가 가방을 멘다" % Items.ko(who, "이가"))
			home.sent(who)
			world.set_resident(bed, "")
			done = true])
		return out

	func text() -> String:
		if not home.of.has(who):
			return who
		var out: Array[String] = [who if Experts.of(who) == "" else "%s  ·  %s" % [who, Experts.title(who)], ""]
		for l in home.glimpse(who):
			out.append("[ %s ]" % l)
		if line != "":
			out.append_array(["", "\"%s\"" % line])
		out.append("")
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(r) and not r.is_queued_for_deletion() and home.of.has(who) and r.position.distance_to(player.position) < 150.0


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"of": of, "ties": ties, "loves": loves, "state": state, "bites": bites, "grief": grief}


func from_save(d: Dictionary) -> void:
	of = d.get("of", {})
	ties = d.get("ties", {})
	loves = d.get("loves", [])
	state = d.get("state", {})
	bites = d.get("bites", {})
	grief = d.get("grief", {})
	state.get("quarrel", {}).erase("until")
	feast = 0.0
	near = null
	seats.clear()
	_spots.clear()
	_queue.clear()
	world.taken = of
