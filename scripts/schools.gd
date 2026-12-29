class_name Schools
extends RefCounted
## 도시 스물두 곳의 초등학교, 중학교, 고등학교. 시내의 구역 하나씩이고, 덩이로 짓는 틀은 grand.gd.
## 정문은 늘 화면에서 보이는 쪽의 길을 봐요: 정문 → 운동장 → 교실 건물.
##   초등학교  무지개 정문, 흙 운동장, 고무 바닥의 놀이터(미끄럼틀 탑, 정글짐, 그네), 색색의 3층 교실, 급식실
##   중학교    잔디 운동장과 축구 골대, 농구장, 벽돌 4층 교실, 둥근 지붕의 강당
##   고등학교  달리기 트랙과 스탠드, 시계탑을 세운 5층 본관과 뒤로 꺾인 두 날개, 자전거 보관대, 현수막
## 지붕과 벽의 재료는 도시의 것(Civic.LOOK)을 물려받아요. lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const SAND := 16                       # 바닥의 갈래 (그리기는 grand.gd의 ground)
const SOFT := 17
const TRACK := 18
const TURF := 19

const WORDS := {"elem": "초등학교", "mid": "중학교", "high": "고등학교"}
const RING := {"elem": 0.5, "mid": 0.66, "high": 0.78}
const SIGNS := {
	"sc_ban_0": "교실에서 자지 말 것 · 3학년부", "sc_ban_1": "축 합격 우리 학교의 자랑", "sc_ban_2": "대피소 운영 중 · 강당",
}
const PASTEL := ["f08a80", "f4c64a", "8ccc7a", "78b8e8", "b896e0"]
const NOTES := {
	"elem": [
		"알림장\n\n내일 준비물: 마스크, 물통, 비상 연락처.\n선생님 말씀: 부모님이 늦게 오셔도 교실에서 기다리기.\n\n그 아래로 같은 글씨가 이어진다. 기다리기. 기다리기.",
		"칠판에 남은 글씨\n\n떠든 사람\n김민준\n이서연\n선생님",
		"급식 식단표\n\n월 카레라이스\n화 미역국\n수 없음\n목 없음\n금 문 열지 마세요",
		"보건실 장부\n\n1교시 물린 아이 하나.\n2교시 물린 아이 넷.\n3교시부터는 날짜만 적혀 있다.",
	],
	"mid": [
		"학급 일지\n\n결석 17명. 사유: 연락 안 됨.\n조퇴 9명. 사유: 부모님이 데려감.\n남은 사람 4명. 사유: 데리러 올 사람이 없음.",
		"사물함 안쪽에 붙은 쪽지\n\n농구공은 네가 가져.\n운동장 말고 옥상에서 던져.\n거기는 아직 안전해.",
		"강당 입구의 안내문\n\n대피하신 분은 신발을 벗고 들어와 주세요.\n\n신발이 백 켤레쯤 가지런히 놓여 있었다고 한다.",
		"체육 선생의 호루라기에 묶인 쪽지\n\n세 번 불면 뛰어라.\n나는 세 번 불었다.",
	],
	"high": [
		"책상에 새긴 글\n\n시험까지 41일.\n아래에 다른 글씨. 시험 없어졌대.\n그 아래. 그래도 풀자. 할 게 없잖아.",
		"방송실 원고\n\n학생 여러분은 교실 문을 잠그고 기다려 주십시오.\n이 방송은 녹음된 것입니다.\n이 방송은 녹음된 것입니다.",
		"야간 자습실 출석부\n\n마지막 날 출석 11명.\n옆에 연필로 적혀 있다. 11명 다 살아서 나감. 뒷산 쪽.",
		"과학실 냉장고 문\n\n선생님, 알코올이랑 거즈는 저희가 가져갔어요.\n이름 적어 둘게요. 나중에 혼내 주세요.",
	],
}


# ---------------------------------------------------------------- 자리 고르기

static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		var name: String = plan.towns[i]["name"]
		if not Civic.LOOK.has(name):
			continue
		var taken: Array[Vector2i] = []
		for kind: String in WORDS:
			var one := Civic.find(plan, i, kind, RING[kind], taken, 5 + WORDS.keys().find(kind), Region.RES)
			if one.is_empty():
				push_warning("학교 자리가 없어요: %s %s" % [name, kind])
				continue
			one["look"] = Civic.LOOK.keys().find(name)
			taken.append(one["at"])
			Grand.settle(plan, one, "sc_")


static func title(one: Dictionary) -> String:
	return "%s %s" % [one["name"], WORDS[one["kind"]]]


# ---------------------------------------------------------------- 도면

## 도시의 지붕을 물려받아요
static func roof_of(form: String, n := 5) -> Dictionary:
	return {"castle": {"roof": "gable_u", "rise": 96.0}, "gable": {"roof": "gable_u", "rise": 84.0}, "timber": {"roof": "sweep_u", "rise": 78.0}, "giwa": {"roof": "giwa", "rise": 92.0}, "court": {"roof": "hip", "rise": 66.0}, "wave": {"roof": "vault_v", "n": n, "rise": 40.0}, "west": {"roof": "gable_u", "rise": 52.0}}.get(form, {"roof": "flat"})


static func _board(out: Dictionary, one: Dictionary, u: float, v: float, z: float, wide: float, board: String) -> void:
	out["signs"].append({"what": "word", "at": Vector2(u, v), "side": "n", "z": z, "wide": wide, "art": "sc_%s_%d" % [one["kind"], one["look"]], "flat": true, "board": board})


static func book(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(7, 0, 57, 57), Airport.GRASS]], "marks": []}
	var k: Array = Civic.LOOK[one["name"]]
	var b: Array = out["blocks"]
	var look: int = one["look"]
	var wall: String = k[3][0]
	var body := {"roof": "flat", "top": k[4], "tint": k[5], "trim": k[6], "skin": "classes", "tone": [wall, "3a5462"], "inner": "e4e0d0"}
	var add := func(r: Rect2i, z: float, more := {}) -> void: b.append(body.merged({"r": r, "z": z}, true).merged(more, true))
	match String(one["kind"]):
		"elem": _elem(one, out, add, k, look)
		"mid": _mid(one, out, add, k, look)
		"high": _high(one, out, add, k, look)
	out["floors"].append_array([[Rect2i(0, 0, 7, 64), Grand.KEEP], [Rect2i(0, 57, 64, 7), Grand.KEEP]])
	return out


## 복도와 교실: r = 건물, hall = 앞쪽 복도의 폭, cuts = 칸막이가 서는 u들
static func _rooms(out: Dictionary, r: Rect2i, hall: int, cuts: Array) -> void:
	var v := r.position.y + hall + 1
	out["walls"].append(Rect2i(r.position.x + 1, v, r.size.x - 2, 1))
	var from := r.position.x + 1
	for u: int in cuts + [r.end.x - 1]:
		if u < r.end.x - 1:
			out["walls"].append(Rect2i(u, v + 1, 1, r.end.y - v - 2))
		out["doors"].append(Rect2i(from + 1, v, 2, 1))
		from = u + 1


static func _elem(one: Dictionary, out: Dictionary, add: Callable, k: Array, look: int) -> void:
	var main := Rect2i(10, 36, 50, 12)
	out["floors"].append_array([[Rect2i(29, 0, 8, 4), Stations.PLAZA], [Rect2i(9, 4, 36, 25), SAND], [Rect2i(47, 4, 15, 21), SOFT], [Rect2i(9, 29, 53, 7), Stations.PLAZA], [main, Stations.MARBLE], [Rect2i(10, 48, 14, 8), Stations.MARBLE], [Rect2i(26, 48, 36, 8), Airport.LOT]])
	add.call(main, 272.0, roof_of(k[0]).merged({"skin": "rainbow", "tone": [Color(k[3][0]).lerp(Color("f6f0e2"), 0.55).to_html(false), "4a7488"]}))
	add.call(Rect2i(10, 48, 14, 8), 118.0, {"tint": Color(PASTEL[look % 5]).darkened(0.12).to_html(false), "top": "flat"})
	add.call(Rect2i(30, 35, 10, 7), 352.0, {"over": true, "roof": "hip", "rise": 70.0, "skin": "edge", "tone": [PASTEL[(look + 2) % 5], "3a5462"]})
	_front(out, Rect2i(29, 32, 12, 4), PASTEL[(look + 1) % 5])
	out["signs"].append({"what": "clock", "at": Vector2(35, 35), "side": "n", "z": 312.0, "r": 30.0, "time": look * 0.7})
	_board(out, one, 35.0, 35.0, 236.0, 12.0, "3a6a8a")
	_gate(out, one, Rect2i(28, 1, 10, 2), ["e8584a", "f0a030", "4aa060", "3a80c8"][look % 4])
	out["doors"].append_array([Rect2i(33, 36, 4, 1), Rect2i(11, 47, 2, 2), Rect2i(42, 47, 2, 1), Rect2i(18, 55, 2, 1)])
	_rooms(out, main, 3, [20, 30, 40, 50])
	for e: Array in [[10.0, 5.0, 34.0, 0.14], [10.0, 27.8, 34.0, 0.14]]:
		out["marks"].append([e[0], e[1], e[2], e[3], Airport.WHITE])
	for u: float in [10.0, 26.9, 43.9]:
		out["marks"].append([u, 5.0, 0.14, 22.9, Airport.WHITE])


static func _mid(one: Dictionary, out: Dictionary, add: Callable, k: Array, look: int) -> void:
	var main := Rect2i(9, 35, 35, 13)
	var gym := Rect2i(46, 32, 16, 22)
	out["floors"].append_array([[Rect2i(19, 0, 8, 4), Stations.PLAZA], [Rect2i(9, 4, 35, 24), TURF], [Rect2i(46, 4, 16, 23), SOFT], [Rect2i(9, 28, 53, 7), Stations.PLAZA], [main, Stations.MARBLE], [gym, Stations.PLATFORM], [Rect2i(9, 48, 36, 8), Airport.LOT]])
	add.call(main, 352.0, roof_of(k[1], 4).merged({"tone": [Color(k[3][0]).lerp(Color("a8604a"), 0.5).to_html(false), "3a5462"]}))
	add.call(gym, 150.0, {"roof": "arch_u" if look % 3 else "gable_v", "rise": 84.0, "top": "tin", "tint": ["5a86a8", "a85a4a", "6a9a6a"][look % 3], "skin": "ribs2", "tone": ["e6e4da", "7a8a92"]})
	_front(out, Rect2i(19, 31, 10, 4), k[7])
	_board(out, one, 24.0, 35.0, 300.0, 13.0, "26405a")
	_gate(out, one, Rect2i(18, 1, 10, 2), "a85a44")
	out["signs"].append({"what": "word", "at": Vector2(54, 32), "side": "n", "z": 116.0, "wide": 12.0, "art": "sc_ban_2", "flat": true, "board": "c8782a"})
	out["signs"].append({"what": "clock", "at": Vector2(38, 35), "side": "n", "z": 300.0, "r": 28.0, "time": look * 0.9})
	out["doors"].append_array([Rect2i(22, 35, 4, 1), Rect2i(36, 47, 2, 1), Rect2i(52, 32, 4, 1), Rect2i(46, 40, 1, 2)])
	_rooms(out, main, 3, [18, 27, 35])
	_pitch(out, Rect2(10, 5, 33, 22))
	for v: float in [5.0, 15.5, 26.0]:
		out["marks"].append([47.0, v, 14.0, 0.14, Airport.WHITE])
	for u: float in [47.0, 60.9]:
		out["marks"].append([u, 5.0, 0.14, 21.1, Airport.WHITE])


static func _high(one: Dictionary, out: Dictionary, add: Callable, k: Array, look: int) -> void:
	var main := Rect2i(9, 33, 52, 11)
	var brick: String = Color(k[3][0]).lerp(Color(["8a4a3a", "6a6e74", "b89a78"][look % 3]), 0.62).to_html(false)
	out["floors"].append_array([[Rect2i(29, 0, 8, 3), Stations.PLAZA], [Rect2i(9, 3, 47, 24), TRACK], [Rect2i(14, 7, 37, 16), TURF], [Rect2i(9, 27, 53, 6), Stations.PLAZA], [main, Stations.MARBLE], [Rect2i(9, 44, 13, 12), Stations.MARBLE], [Rect2i(48, 44, 13, 12), Stations.PLATFORM], [Rect2i(23, 45, 24, 11), Airport.LOT]])
	add.call(main, 440.0, roof_of(k[0], 6).merged({"tone": [brick, "33454f"]}))
	add.call(Rect2i(9, 44, 13, 12), 352.0, roof_of(k[0], 2).merged({"tone": [brick, "33454f"], "roof": "flat" if roof_of(k[0])["roof"] == "flat" else "hip", "rise": 60.0}))
	add.call(Rect2i(48, 44, 13, 12), 180.0, {"roof": "arch_u", "rise": 60.0, "top": "tin", "tint": "6a7a86", "skin": "ribs2", "tone": [brick, "33454f"]})
	var tower: Array = {"castle": ["spire", 170.0], "gable": ["hip", 110.0], "giwa": ["giwa", 80.0], "timber": ["gable_u", 60.0], "wave": ["dome", 80.0], "west": ["hip", 60.0], "court": ["dome", 90.0], "deco": ["spire", 110.0]}.get(k[0], ["flat", 0.0])
	add.call(Rect2i(31, 32, 8, 8), 570.0, {"over": true, "roof": tower[0], "rise": tower[1], "skin": "tower", "tone": [brick, "33454f"]})
	for e: Array in [["n", Vector2(35, 32)], ["e", Vector2(39, 36)]]:
		out["signs"].append({"what": "clock", "at": e[1], "side": e[0], "z": 506.0, "r": 36.0, "time": look * 0.5})
	_front(out, Rect2i(29, 29, 12, 4), k[7])
	_board(out, one, 35.0, 32.0, 372.0, 7.4, "1c2c40")
	_gate(out, one, Rect2i(28, 0, 10, 2), "5a5048")
	for e: Array in [[17.0, "sc_ban_1", "f0c030"], [51.0, "sc_ban_0", "3a7a4a"]]:
		out["signs"].append({"what": "word", "at": Vector2(e[0], 33), "side": "n", "z": 262.0, "wide": 11.0, "art": e[1], "flat": true, "board": Color(e[2]).darkened(0.25).to_html(false)})
	out["doors"].append_array([Rect2i(33, 33, 4, 1), Rect2i(10, 43, 2, 2), Rect2i(52, 43, 2, 2), Rect2i(33, 43, 3, 1), Rect2i(21, 50, 1, 2), Rect2i(48, 50, 1, 2)])
	_rooms(out, main, 3, [19, 29, 41, 51])
	_pitch(out, Rect2(15, 8, 35, 14))
	for i in 4:
		out["marks"].append_array([[10.0 + i, 4.0 + i * 0.8, 45.0 - i * 2.0, 0.1, Airport.WHITE], [10.0 + i, 26.0 - i * 0.8, 45.0 - i * 2.0, 0.1, Airport.WHITE], [10.0 + i, 4.0 + i * 0.8, 0.1, 22.0 - i * 1.6, Airport.WHITE], [55.0 - i, 4.0 + i * 0.8, 0.1, 22.0 - i * 1.6, Airport.WHITE]])


## 현관 지붕
static func _front(out: Dictionary, r: Rect2i, col: String) -> void:
	out["blocks"].append({"r": r, "z": 116.0, "lift": 14.0, "roof": "flat", "step": Vector2i(r.size.x - 1, 3), "post": "e8e4da", "top": "flat", "tint": Color(col).darkened(0.1).to_html(false), "trim": "f0ece0", "skin": "edge", "tone": [col, "f0ece0"]})


## 이름을 건 정문
static func _gate(out: Dictionary, one: Dictionary, r: Rect2i, col: String) -> void:
	out["blocks"].append({"r": r, "z": 168.0, "lift": 50.0, "roof": "flat", "stout": true, "step": Vector2i(r.size.x - 1, 1), "post": col, "top": "flat", "tint": Color(col).darkened(0.1).to_html(false), "trim": "f0ece0", "skin": "edge", "tone": [col, "f0ece0"]})
	_board(out, one, r.position.x + r.size.x * 0.5, r.position.y, 128.0, 8.0, Color(col).darkened(0.45).to_html(false))


## 축구장의 줄
static func _pitch(out: Dictionary, r: Rect2) -> void:
	var m: Array = out["marks"]
	var p := r.position
	var e := r.end
	for q: Array in [[p.x, p.y, r.size.x, 0.12], [p.x, e.y, r.size.x, 0.12], [p.x, p.y, 0.12, r.size.y], [e.x, p.y, 0.12, r.size.y], [p.x + r.size.x * 0.5, p.y, 0.12, r.size.y]]:
		m.append(q + [Airport.WHITE])
	for s: float in [p.x, e.x - 4.5]:
		var c := p.y + r.size.y * 0.5
		m.append_array([[s, c - 4.5, 4.5, 0.12, Airport.WHITE], [s, c + 4.5, 4.5, 0.12, Airport.WHITE], [s + (4.4 if s == p.x else 0.0), c - 4.5, 0.12, 9.0, Airport.WHITE]])


# ---------------------------------------------------------------- 짓기

static func _set_at(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


static func _stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][1], Themes.SIZE[id][0]))


static func _note(s: Sector, one: Dictionary, u: int, v: int, n: int) -> void:
	var texts: Array = NOTES[one["kind"]]
	Airport._drop(s, one, "note", u, v, {"text": texts[(int(one["look"]) + n) % texts.size()]})


## 교실 하나: 칠판, 교탁, 책상 줄
static func _class(s: Sector, one: Dictionary, r: Rect2i) -> void:
	_set_at(s, one, "chalkboard", r.position.x + 2, r.end.y - 1)
	for i in (r.size.x - 1) / 4:         # 옆으로 한 칸은 지나다니게 비워 둬요
		_set_at(s, one, "classdesks", r.position.x + 1 + i * 4, r.position.y + mini(2, r.size.y - 4))


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var kind: String = one["kind"]
	var gate: int = {"elem": 28, "mid": 18, "high": 28}[kind]
	for r: Rect2i in [Rect2i(8, 1, gate - 8, 1), Rect2i(gate + 10, 1, 53 - gate, 1), Rect2i(8, 2, 1, 54), Rect2i(62, 2, 1, 54)]:
		Airport._strip(s, one, r, "F")
	match kind:
		"elem": _lay_elem(s, rng, one)
		"mid": _lay_mid(s, rng, one)
		"high": _lay_high(s, rng, one)
	for i in 8:
		Airport._drop(s, one, ["trash", "blood", "luggage"][rng.randi_range(0, 2)], rng.randi_range(10, 60), rng.randi_range(4, 54), {"n": rng.randi_range(0, 3)})
	# 물가와 길가의 나무
	for i in 26:
		var u := rng.randi_range(9, 61)
		var c := Airport.area(one, Rect2i(u, [2, 3, 56, 30][i % 4], 1, 1)).position
		if s.has(c) and s.tile_at(c) == "," and not s.things.has(c):
			s.set_tile(c, "t")
	for i in 9:
		Airport._foe(s, one, rng.randi_range(12, 58), rng.randi_range(36, 46), "walker~" if rng.randf() < 0.3 else "walker")
	for i in 9:
		Airport._foe(s, one, rng.randi_range(10, 60), rng.randi_range(4, 32), "walker")


static func _lay_elem(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_set_at(s, one, "playtower", 49, 5)
	_set_at(s, one, "junglegym", 48, 13)
	_set_at(s, one, "swings", 55, 15)
	_set_at(s, one, "seesaw", 49, 21)
	_set_at(s, one, "monkeybars", 55, 21)
	_set_at(s, one, "tirerow", 57, 12)
	_stand(s, one, "goalpost", 10, 13)
	_stand(s, one, "goalpost", 42, 13)
	_set_at(s, one, "readstatue", 25, 32)
	_set_at(s, one, "generalstatue", 43, 32)
	_set_at(s, one, "flagpole", 21, 31)
	for u: int in [11, 50, 56]:
		_set_at(s, one, "airplanter", u, 33)
	# 복도의 신발장과 교실
	for u: int in [12, 22, 42, 52]:
		_set_at(s, one, "shoeshelf", u + 3, 39)
	for i in 5:
		var r := Rect2i(11 + i * 10, 41, 9 if i < 4 else 8, 6)
		if i == 2:
			_set_at(s, one, "classdesks", r.position.x + 3, r.position.y + 1)
			_set_at(s, one, "trophycase", r.position.x + 1, 46)
		elif i == 4:
			_set_at(s, one, "piano", r.position.x + 2, r.position.y + 2)
			_set_at(s, one, "chalkboard", r.position.x + 2, 46)
		else:
			_class(s, one, r)
	for i in 2:
		_set_at(s, one, "lunchtable", 12, 50 + i * 3)
	Airport._pile(s, one, 21, 50, {"can": 3, "food": 2, "water": 3}, false)
	Airport._pile(s, one, 38, 42, {"bandage": 3, "disinfect": 1}, false)
	Airport._pile(s, one, 58, 45, {"candle": 2, "battery": 1}, false)
	_note(s, one, 32, 38, 0)
	_note(s, one, 13, 42, 1)
	_note(s, one, 20, 54, 2)
	Airport._car(s, rng, one, "bus", 34, 53, Vector2(1, 0), 0.4)
	Airport._car(s, rng, one, "any", 45, 51, Vector2(0, -1), 0.4)
	Airport._car(s, rng, one, "any", 51, 51, Vector2(0, -1), 0.4)


static func _lay_mid(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_stand(s, one, "goalpost", 10, 13)
	_stand(s, one, "goalpost", 41, 13)
	_set_at(s, one, "hoopa", 52, 5)
	_set_at(s, one, "hoopb", 52, 24)
	_set_at(s, one, "flagpole", 14, 30)
	_set_at(s, one, "readstatue", 32, 30)
	_set_at(s, one, "bikerack", 36, 30)
	_set_at(s, one, "bleacher", 28, 28)
	for u: int in [10, 47, 57]:
		_set_at(s, one, "airplanter", u, 29)
	for u: int in [14, 23, 32]:
		_set_at(s, one, "shoeshelf", u, 38)
	for e: Array in [[10, 8], [19, 8], [28, 7]]:
		_class(s, one, Rect2i(e[0], 40, e[1], 7))
	_set_at(s, one, "trophycase", 37, 46)
	_set_at(s, one, "lunchtable", 37, 42)
	# 강당: 대피소로 쓰던 흔적
	_set_at(s, one, "hoopa", 52, 34)
	_set_at(s, one, "hoopb", 52, 50)
	for i in 8:
		Airport._drop(s, one, "cot", 48 + (i % 2) * 10, 36 + (i / 2) * 3)
	Airport._pile(s, one, 50, 44, {"water": 4, "can": 3, "food": 2}, false)
	Airport._pile(s, one, 58, 48, {"bandage": 2, "candle": 2}, false)
	Airport._pile(s, one, 42, 45, {"battery": 2}, false)
	_note(s, one, 24, 37, 0)
	_note(s, one, 12, 41, 1)
	_note(s, one, 54, 35, 2)
	for i in 4:
		Airport._car(s, rng, one, "any", 13 + i * 7, 52, Vector2(0, -1), 0.4)


static func _lay_high(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	_stand(s, one, "goalpost", 15, 12)
	_stand(s, one, "goalpost", 48, 12)
	for u: int in [11, 43]:
		_set_at(s, one, "bleacher", u, 27)
	_set_at(s, one, "flagpole", 25, 30)
	_set_at(s, one, "generalstatue", 57, 28)
	for v: int in [4, 11, 18]:
		_stand(s, one, "bikerack", 58, v)
	for u: int in [14, 24, 46, 56]:
		_set_at(s, one, "shoeshelf", u, 36)
	for e: Array in [[10, 9], [20, 9], [42, 9], [52, 8]]:
		_class(s, one, Rect2i(e[0], 38, e[1], 5))
	_set_at(s, one, "trophycase", 31, 42)
	_set_at(s, one, "classdesks", 33, 38)
	# 도서관이 된 왼쪽 날개와 급식실
	for i in 3:
		_set_at(s, one, "mallshelf", 11, 46 + i * 3)
	for v: int in [46, 50]:
		_set_at(s, one, "lunchtable", 51, v)
	Airport._pile(s, one, 58, 53, {"can": 4, "food": 3, "water": 3}, false)
	Airport._pile(s, one, 19, 53, {"battery": 2, "candle": 2}, false)
	Airport._pile(s, one, 44, 39, {"w:bat": 1}, false)
	Airport._pile(s, one, 38, 41, {"bandage": 3, "disinfect": 2}, false)
	_note(s, one, 35, 35, 0)
	_note(s, one, 22, 39, 1)
	_note(s, one, 12, 54, 2)
	for i in 4:
		Airport._car(s, rng, one, "bus" if i == 3 else "any", 27 + i * 5, 51, Vector2(0, -1), 0.4)
