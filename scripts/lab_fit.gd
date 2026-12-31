class_name LabFit
extends RefCounted
## 지하 연구소 본동의 세간과 좀비 (방의 자리는 lab.gd의 layout). 두 구역이 같은 차례로 똑같이 계산하고, 제 칸에 드는 것만 놓아요.

const S := 64
## 큰 물건마다 차지하는 칸 [폭, 깊이]는 themes.gd의 SIZE

var s: Sector
var off := 0
var p := {}
var theme := 0
var salt := 0
var rng := RandomNumberGenerator.new()
var used := {}                        # 물건이 놓였거나 비워 둘 칸


func _init(p_s: Sector, p_off: int, plan: Dictionary, p_theme: int, p_salt: int) -> void:
	s = p_s
	off = p_off
	p = plan
	theme = p_theme
	salt = p_salt
	rng.seed = p_salt


func _in(x: int) -> bool:
	return x >= off and x < off + S


func _at(x: int, y: int) -> Vector2i:
	return Vector2i(s.ox + x - off, s.oy + y)


func _open(x: int, y: int) -> bool:
	return x > 0 and y > 0 and x < 127 and y < S and p["code"][y * 128 + x] > 0 and not used.has(Vector2i(x, y)) and not p["doors"].has(Vector2i(x, y))


## 큰 물건 하나. 자리가 없거나 두 구역에 걸치면 안 놓아요
func big(x: int, y: int, id: String, lay := 0) -> bool:
	var size := Plants.span(id, lay)
	if x < off + S and x + size.x > off + S and off == 0 or x < off and x + size.x > off or x < 64 and x + size.x > 64:
		return false
	for dy in size.y:
		for dx in size.x:
			if not _open(x + dx, y + dy):
				return false
	for dy in size.y:
		for dx in size.x:
			used[Vector2i(x + dx, y + dy)] = true
	if _in(x):
		Plants.put(s, _at(x, y), id, lay)
	return true


func furn(x: int, y: int, id: String, rot := 0) -> bool:
	if not _open(x, y):
		return false
	used[Vector2i(x, y)] = true
	if _in(x):
		var own := RandomNumberGenerator.new()
		own.seed = hash([salt, x, y])
		Subway._furn(s, own, x - off, y, id, rot)
	return true


func small(x: int, y: int, id: String, rot := 0, more := {}) -> void:
	if _open(x, y):
		used[Vector2i(x, y)] = true
		if _in(x):
			Traces.put(s, _at(x, y), id, rot, more)


func note(x: int, y: int, text: String) -> void:
	small(x, y, "note", 0, {"text": text})


func foe(x: int, y: int, kind: String) -> void:
	if _open(x, y) and _in(x):
		Lab._foe(s, x - off, y, kind)


## 바닥에 놓인 물건 더미
func drop(x: int, y: int, items: Dictionary, bag := true) -> void:
	if _open(x, y):
		used[Vector2i(x, y)] = true
		if _in(x):
			Traces.pile(s, _at(x, y), items, bag)


func blood(x: int, y: int) -> void:
	if _in(x) and p["code"][y * 128 + x] > 0:
		Traces.put(s, _at(x, y), "blood", 0, {"n": (x * 3 + y) % 4})


func fill(one: Dictionary) -> void:
	# 문 앞과 계단 앞은 비워 둬요
	for r: Dictionary in p["rooms"]:
		for k in range(-1, 3):
			used[r["door"] + r["in"] * k] = true
		var side := Vector2i(r["in"].y, r["in"].x)
		used[r["door"] + r["in"] + side] = true
		used[r["door"] + r["in"] - side] = true
	_lobby(p["lobby"])
	for r: Dictionary in p["rooms"]:
		_room(r)
	var hold: Rect2i = p["big"]
	if hold.has_area():
		_hall(hold)
	_core(p["core"], one)
	_corridors()


# ---------------------------------------------------------------- 로비와 복도

func _lobby(r: Rect2i) -> void:
	var x := r.position.x
	var y := r.position.y
	for q in range(-1, 3):
		for k in 4:
			used[Vector2i(x + r.size.x / 2 - 1 + q, y + k)] = true
	big(x, y, "lbconsole")
	big(x + r.size.x - 2, y, "lbboard")
	big(x, y + r.size.y - 1, "lbcrate")
	furn(x + 1, y + r.size.y - 1, "locker")
	furn(x + 2, y + r.size.y - 1, "locker")
	big(x, y + 4, "lbturret")
	big(x + 5, y + r.size.y - 4, "lbconsole")
	note(x + 7, y + 5, WELCOME[theme])
	blood(x + 4, y + 6)
	blood(x + 8, y + 7)
	foe(x + 2, y + 7, "soldier")
	foe(x + 8, y + r.size.y - 2, "suit")


func _corridors() -> void:
	var hall: int = p["hall"]
	var kinds: Array = Lab.WHO[["tanks", "cages", "ward", "guard", "server"][theme]]
	for y in range(2, 62):
		for x in range(2, 126):
			if p["code"][y * 128 + x] != hall or p["lobby"].has_point(Vector2i(x, y)):
				continue
			var h := Region._hash(x * 31 + salt % 9973, y * 17 + theme)
			if h % 47 == 0:
				foe(x, y, kinds[h / 47 % 3])
			elif h % 41 == 1:
				blood(x, y)
			elif h % 149 == 2:
				small(x, y, "bodybag" if h % 2 else "trash")
			elif h % 97 == 3:
				var walls := 0
				for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					walls += int(p["code"][(y + d.y) * 128 + x + d.x] == 0)
				if walls == 1:
					big(x, y, "lbbarrel" if h % 3 else "lbcrate")


# ---------------------------------------------------------------- 방

func _room(one: Dictionary) -> void:
	var r: Rect2i = one["r"]
	var kind: String = one["kind"]
	call("_" + kind, r)
	var who: Array = Lab.WHO[kind]
	var n := clampi(roundi(r.get_area() / 24.0), 2, 6) + (2 if kind in ["armory", "chief"] else 0)
	for i in n * 4:
		if n <= 0:
			break
		var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
		if _open(c.x, c.y):
			foe(c.x, c.y, who[0] if rng.randf() < 0.55 else who[rng.randi_range(1, 2)])
			n -= 1
	if rng.randf() < 0.6:
		blood(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))


## 뒷벽을 따라 줄지어
func _back(r: Rect2i, ids: Array, gap := 0) -> void:
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var id: String = ids[i % ids.size()]
		i += 1
		if Themes.SIZE.has(id):
			big(x, r.position.y, id)
			x += int(Plants.span(id, 0).x) + gap
		else:
			furn(x, r.position.y, id)
			x += 1 + gap


## 방 가운데에 섬처럼
func _isles(r: Rect2i, id: String, dx: int, dy: int, other := "", odds := 0.0, top := 2) -> void:
	for y in range(r.position.y + top, r.end.y - 1, dy):
		for x in range(r.position.x + 1, r.end.x - 1, dx):
			var lucky := rng.randf() < odds
			big(x, y, other if lucky else id)


func _tanks(r: Rect2i) -> void:
	_back(r, ["lbconsole", "lbtank", "lbtank", "lbfridge"])
	_isles(r, "lbtank", 3, 3, "lbtankb", 0.3)


func _chem(r: Rect2i) -> void:
	_back(r, ["lbfridge", "drugshelf", "firstaid", "lbboard", "cabinet"])
	_isles(r, "lbtable", 4, 3)


func _genome(r: Rect2i) -> void:
	_back(r, ["lbgenome", "lbconsole", "lbfridge"])
	big(r.position.x + r.size.x / 2 - 1, r.position.y + r.size.y / 2, "lbarm")
	_isles(r, "lbtable", 5, 4)


func _ward(r: Rect2i) -> void:
	_back(r, ["lbgurney", "medcart"], 1)
	_isles(r, "lbgurney", 4, 3)
	furn(r.end.x - 1, r.position.y, "firstaid")


func _cryo(r: Rect2i) -> void:
	_back(r, ["lbcryo"])
	_isles(r, "lbcryo", 2, 4, "lbfridge", 0.2, 3)


func _office(r: Rect2i) -> void:
	_back(r, ["cabinet", "bookshelf", "lbboard", "cabinet"])
	for y in range(r.position.y + 2, r.end.y - 1, 3):
		for x in range(r.position.x + 1, r.end.x - 1, 3):
			furn(x, y, "desk")
	note(r.position.x + r.size.x / 2, r.end.y - 2, _paper())


func _store(r: Rect2i) -> void:
	_back(r, ["rack", "rack", "lbcrate", "crates"])
	for y in range(r.position.y + 2, r.end.y - 1, 3):
		for x in range(r.position.x + 1, r.end.x - 1, 3):
			if rng.randf() < 0.4:
				furn(x, y, "pallet")
			else:
				big(x, y, ["lbcrate", "lbbarrel"][rng.randi_range(0, 1)])


func _bunks(r: Rect2i) -> void:
	_back(r, ["lbbunk", "locker"])
	for y in range(r.position.y + 3, r.end.y - 1, 3):
		for x in range(r.position.x + 1, r.end.x - 1, 4):
			big(x, y, "lbbunk")
	furn(r.end.x - 1, r.end.y - 1, "fridge")
	note(r.position.x + 1, r.end.y - 1, _paper())


func _morgue(r: Rect2i) -> void:
	_back(r, ["lbcryo", "lbcryo", "lbfridge"])
	_isles(r, "lbgurney", 3, 2)
	for i in 3:
		small(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), "bodybag")


func _cages(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y - 1, 4):
		for x in range(r.position.x, r.end.x - 1, 3):
			big(x, y, "lbcagex" if rng.randf() < 0.55 else "lbcage")


func _feed(r: Rect2i) -> void:
	_back(r, ["lbfridge", "lbfridge", "rack"])
	_isles(r, "lbbarrel", 3, 3, "lbtable", 0.3)


func _surgery(r: Rect2i) -> void:
	_back(r, ["firstaid", "lbconsole", "drugshelf", "medcart"])
	_isles(r, "lbarm", 5, 4, "", 0.0, 2)
	_isles(r, "lbgurney", 5, 5, "", 0.0, 4)


func _range(r: Rect2i) -> void:
	_back(r, ["gunrack", "lbrack", "armyrack"])
	_isles(r, "lbcrate", 4, 4, "lbtable", 0.3)


func _guard(r: Rect2i) -> void:
	_back(r, ["gunrack", "locker", "lbconsole", "locker"])
	furn(r.position.x + 1, r.position.y + r.size.y / 2, "table")
	big(r.end.x - 2, r.end.y - 2, "lbturret")
	big(r.position.x, r.end.y - 1, "lbcrate")


func _power(r: Rect2i) -> void:
	big(r.position.x + r.size.x / 2 - 2, r.position.y + maxi(1, r.size.y / 2 - 2), "lbreactor")
	_back(r, ["lbconsole", "lbbarrel"], 1)


func _server(r: Rect2i) -> void:
	_isles(r, "lbserver", 3, 3, "", 0.0, 0)
	big(r.position.x, r.end.y - 1, "lbconsole")


func _archive(r: Rect2i) -> void:
	_back(r, ["bookshelf", "cabinet"])
	for y in range(r.position.y + 2, r.end.y - 1, 3):
		for x in range(r.position.x + 1, r.end.x - 1):
			if (x - r.position.x) % 5 != 0:
				furn(x, y, "cabinet" if (x + y) % 3 else "bookshelf")
	note(r.position.x, r.end.y - 1, _paper())


func _wash(r: Rect2i) -> void:
	_back(r, ["lbshower", "locker"])
	_isles(r, "lbshower", 4, 4, "", 0.0, 3)


func _armory(r: Rect2i) -> void:
	_back(r, ["lbrack", "gunrack", "lbrack", "armyrack"])
	_isles(r, "lbcrate", 3, 3)
	var c := r.get_center()
	Lab.arm(self, r, c, theme)


func _chief(r: Rect2i) -> void:
	_back(r, ["bookshelf", "lbboard", "cabinet"])
	furn(r.get_center().x, r.position.y + 2, "desk")
	furn(r.get_center().x + 1, r.position.y + 2, "pc")
	furn(r.position.x, r.end.y - 1, "sofa")
	furn(r.end.x - 1, r.end.y - 1, "plant")
	var c := r.get_center()
	for d: Vector2i in [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 2), Vector2i(-2, 0)]:
		if _open(c.x + d.x, c.y + d.y):
			drop(c.x + d.x, c.y + d.y, {"redcard": 1, "labdisk": 1})
			break
	note(r.position.x + 1, r.position.y + 2, CHIEF[theme])


## 온실의 배양 홀과 대장간의 사격장
func _hall(r: Rect2i) -> void:
	if theme == 3:
		for y in range(r.position.y + 2, r.end.y - 2, 3):
			big(r.position.x + 3, y, "lbtable", 1)
			big(r.position.x + 10, y, "lbcrate")
			big(r.position.x + 26 + (y % 2) * 6, y, "lbgurney")
			big(r.end.x - 8, y, "lbtankb" if y % 2 else "lbbarrel")
		for x: int in [16, 34, 46]:
			for k in 5:
				small(r.position.x + x, r.position.y + 5 + k * 2, "sand", 1)
		for k in 9:
			foe(r.position.x + 12 + k * 5, r.position.y + 4 + (k * 7) % 11, "heavy" if k % 3 == 0 else "soldier")
		return
	for y: int in [3, 12]:
		for x in range(4, r.size.x - 5, 7):
			big(r.position.x + x, r.position.y + y, "lbtankbig")
	for x in range(1, r.size.x - 2, 4):
		big(r.position.x + x, r.position.y, "lbconsole")
	for x in range(3, r.size.x - 2, 5):
		big(r.position.x + x, r.position.y + 8, "lbtank" if x % 2 else "lbtankb")
	for k in 9:
		foe(r.position.x + 3 + k * 4, r.position.y + 7 + (k % 3) * 2, ["glass", "spitter", "hunter"][k % 3])


## 붉은 문 뒤의 중심실. 한가운데의 받침대에 약이 있는 곳은 다섯 가운데 하나뿐이에요
func _core(r: Rect2i, one: Dictionary) -> void:
	var c := r.get_center()
	big(c.x - 1, c.y - 1, "lbpod")
	for x in range(r.position.x + 1, r.end.x - 2, 4):
		big(x, r.position.y, "lbconsole")
	for q: Vector2i in [Vector2i(-6, -6), Vector2i(4, -6), Vector2i(-6, 4)]:
		big(c.x + q.x, c.y + q.y, "lbtankbig")
	for k in 4:
		big(r.position.x, r.position.y + 3 + k * 3, "lbcryo")
		big(r.end.x - 1, r.position.y + 3 + k * 3, "lbserver", 1)
	for k in 7:
		var a := k * TAU / 7.0
		foe(c.x + int(cos(a) * 6.5), c.y + int(sin(a) * 6.5), Lab.WHO["core"][k % 3])
	foe(c.x + 2, c.y + 3, "subject")
	for k in 5:
		blood(c.x - 4 + k * 2, c.y + 2 + k % 3)
	note(c.x - 3, c.y + 2, (CORE_CURE if one["cure"] else CORE_NONE)[theme])


# ---------------------------------------------------------------- 글

func _paper() -> String:
	return PAPERS[rng.randi_range(0, PAPERS.size() - 1)]


const WELCOME: Array[String] = [
	"안내판에서 떨어진 종이\n\n온실에 오신 것을 환영합니다.\n시료에 말을 걸지 마십시오. 대답하는 시료는 즉시 보고하십시오.",
	"안내판에서 떨어진 종이\n\n마구간 출입 수칙.\n하나, 우리의 빗장은 두 번 확인한다.\n둘, 빈 우리를 보면 뛰지 말고 걸어서 나간다.\n\n밑에 볼펜으로 덧썼다. 걸으면 죽어요. 뛰세요.",
	"안내판에서 떨어진 종이\n\n요람의 환자는 모두 자원자입니다.\n\n자원자라는 글자에 누가 줄을 그어 놓았다.",
	"안내판에서 떨어진 종이\n\n대장간에서는 귀마개를 꼭 하십시오.\n시험 대상의 소리를 듣고 잠을 못 자는 직원이 늘고 있습니다.",
	"안내판에서 떨어진 종이\n\n서고의 모든 기록은 사본이 없습니다.\n가지고 나가려는 사람은 기록과 함께 보관합니다.",
]
const PAPERS: Array[String] = [
	"실험 기록 14호\n\n감염된 쥐가 죽은 지 여섯 시간 만에 쳇바퀴를 돌렸다.\n모두 박수를 쳤다. 아무도 그 쥐의 눈을 보지 않았다.",
	"회의록\n\n사람의 병을 전부 없애는 바이러스를 만들자는 것이 새벽 계획의 시작이었다.\n죽지 않는 세포는 완성했다. 멈추는 법은 아직이다.",
	"구겨진 전보\n\n지상의 도시에서 첫 환자 발생. 우리 것이 맞는지 확인 바람.\n\n답신: 맞음.",
	"사직서\n\n일신상의 이유로 그만두고자 합니다.\n\n반려 도장이 찍혀 있다. 사유: 나가는 문이 없음.",
	"메모\n\n방호복은 물어도 안 뚫린다. 할퀴어도 안 뚫린다.\n벗는 순간이 문제다. 입었으면 끝까지 입고 올라가라.",
	"실험 기록 88호\n\n유리처럼 비치는 개체가 생겼다. 불빛 아래에서도 윤곽만 보인다.\n발소리는 난다. 귀를 믿을 것.",
	"사내 전보\n\n목이 부은 개체가 뱉는 것은 산이다. 정면에 서지 말 것.\n우는 개체는 먼저 재울 것. 한 번 울면 층 전체가 깬다.",
	"벽에 붙어 있던 쪽지\n\n로웬 박사, 할머니 말씀이 맞았어요.\n우리가 새벽을 부른 게 아니라 밤을 부른 거였어요.\n\n먼저 올라갑니다. 살아 있으면 거기서 봐요.",
	"보안 공지\n\n붉은 카드는 소장실에만 둔다.\n무기고와 중심실은 붉은 카드로만 열리고, 카드는 한 번 쓰면 기계가 삼킨다.",
]
const CHIEF: Array[String] = [
	"소장의 일기\n\n온실의 꽃은 다 졌다. 세포가 서로를 먹고 자란다.\n상부는 치료제부터 만들라고 한다. 만들고는 있다. 어느 동에서 만드는지는 나도 모른다.",
	"소장의 일기\n\n짐승에게 먼저 시험하자고 한 것은 나였다.\n짐승은 우리보다 빨리 배웠다. 문 여는 법까지.",
	"소장의 일기\n\n환자 7호가 오늘 자기 이름을 말했다. 죽은 지 이틀째였다.\n기뻐해야 하는지 모르겠다.",
	"소장의 일기\n\n군은 병을 고치는 데에는 관심이 없다. 병을 입힐 총과 막을 옷을 원한다.\n둘 다 만들었다. 창고에 있다.",
	"소장의 일기\n\n다섯 동의 기록을 합쳐야 전체가 보인다. 그래서 나눠 둔 것이다.\n치료제가 완성된 동에는 불이 하나 더 켜져 있다고 한다. 나는 그 불을 본 적이 없다.",
]
const CORE_CURE: Array[String] = [
	"유리 받침대의 명판\n\n새벽 0호. 모든 균주에 듣는 하나뿐인 완성품.\n다시 만들 수 있는 사람은 이제 없다.",
	"유리 받침대의 명판\n\n새벽 0호. 물린 짐승 마흔 마리가 모두 돌아왔다.\n남은 것은 이 한 병이다.",
	"유리 받침대의 명판\n\n새벽 0호. 환자 7호가 이 약으로 돌아왔다. 두 번째 이름을 스스로 지었다.\n남은 것은 이 한 병이다.",
	"유리 받침대의 명판\n\n새벽 0호. 무기가 아닌 것은 이것 하나뿐이다.\n밖으로 가지고 나갈 것. 제발.",
	"유리 받침대의 명판\n\n새벽 0호. 모든 기록을 태워도 이 한 병은 남길 것.\n바깥의 누군가에게 전할 것.",
]
const CORE_NONE: Array[String] = [
	"유리 받침대의 명판\n\n새벽 0호를 둘 자리.\n\n받침대는 처음부터 비어 있었다. 먼지 위에 자국 하나 없다.",
	"유리 받침대의 명판\n\n이송 예정. 완성품은 다른 동에 있음.\n\n날짜 칸은 비어 있다.",
	"유리 받침대의 명판\n\n여기는 실패한 것들의 자리다.\n유리 안쪽에서 두드린 손자국이 있다.",
	"유리 받침대의 명판\n\n시험용 가짜. 진짜를 아는 사람은 셋뿐이다.\n셋 다 올라갔다.",
	"유리 받침대의 명판\n\n사본도 없음. 원본도 없음.\n그 아래 연필로 적었다. 다른 네 곳 가운데 하나.",
]
