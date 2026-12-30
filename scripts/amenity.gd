class_name Amenity
extends RefCounted
## 어느 도시에나 있을 법한 시설들. 다 있으면 도시가 서로 닮아 보이니까, 도시의 크기와 성격에 따라 있는 곳과 없는 곳을 여기 표로 정해요.
## 덩이로 짓는 틀은 grand.gd이고, 갈래마다 짓는 파일이 따로 있어요:
##   fuel.gd     gas 주유소, junk 폐차장, dump 쓰레기 매립지
##   offices.gd  hall 시청, court 법원, bank 은행, carpark 주차 빌딩
##   utility.gd  water 정수장, sewage 하수처리장, tv 방송국, mast 송신탑, care 요양원
##   roadside.gd toll 요금소, rest 휴게소 (고속도로를 놓을 때 자리를 잡아요)
##   icons.gd    icon 도시마다 하나씩 있는 커다란 랜드마크
##   commons.gd  cinema 영화관, books 도서관, playpark 놀이터, graves 공동묘지, swim 수영장
##   leisure.gd  golf 골프장, mini 미니 골프장, aqua 수족관, camp 캠핑장
## 시내의 것은 빈 구역 하나를 쓰고, OUT에 있는 것은 도시 바깥의 들판에 크게 지어요.
## 이 파일은 다른 스레드에서도 돌아가니 노드를 건드리면 안 돼요.

## 갈래 → [이름, 한복판에서 떨어진 정도 (도시 반지름의 배수), 짓는 파일]
const KIND := {
	"gas": ["주유소", 0.75, "fuel"], "junk": ["폐차장", 0.95, "fuel"], "dump": ["쓰레기 매립지", 0.0, "fuel"],
	"hall": ["시청", 0.35, "offices"], "court": ["법원", 0.45, "offices"], "bank": ["은행", 0.4, "offices"], "carpark": ["주차 빌딩", 0.45, "offices"],
	"toll": ["요금소", 0.0, "roadside"], "rest": ["휴게소", 0.0, "roadside"],
	"water": ["정수장", 0.0, "utility"], "sewage": ["하수처리장", 0.0, "utility"], "tv": ["방송국", 0.55, "utility"], "mast": ["송신소", 0.0, "utility"], "care": ["요양원", 0.85, "utility"],
	"golf": ["골프장", 0.0, "leisure"], "mini": ["미니 골프장", 0.7, "leisure"], "aqua": ["수족관", 0.6, "leisure"], "campsite": ["캠핑장", 0.0, "leisure"],
	"icon": ["랜드마크", 0.25, "icons"],
	"cinema": ["영화관", 0.5, "commons"], "books": ["도서관", 0.5, "commons"], "playpark": ["놀이터", 0.7, "commons"], "graves": ["공동묘지", 0.0, "commons"], "swim": ["수영장", 0.7, "commons"],
}
## 바깥에 짓는 것 → [가로 구역, 세로 구역, 도시 끝에서 떨어질 거리의 최소와 최대]
const OUT := {"dump": [3, 2, 2, 22], "water": [3, 2, 1, 20], "sewage": [3, 2, 1, 20], "mast": [1, 1, 3, 22], "golf": [3, 3, 1, 24], "campsite": [2, 2, 2, 24], "graves": [2, 2, 1, 20]}
## 도시 → 갈래마다의 수. 여기 없으면 그 도시에는 없는 거예요
##   법원은 큰 도시와 옛 도시에만, 주차 빌딩은 차가 넘치던 도시에만 있어요. 작은 산골 도시에는 은행도 없어요.
##   요양원은 큰 도시와 물 좋고 조용한 도시에만, 정수장은 물이 맑은 데에, 하수처리장은 크고 바다나 강을 낀 데에, 송신탑은 산골과 외딴 데에 있어요.
##   골프장은 여유 있는 다섯 도시에만, 수족관은 바다를 낀 데와 놀러 오는 도시에, 캠핑장은 숲과 호수와 산에 있어요.
##   영화관은 돈과 사람이 도는 도시에 (서부와 바닷가 길가는 자동차 극장), 도서관은 오래되고 점잖은 도시에. 메이플턴과 던모어는 대학과 랜드마크에 이미 있고, 노름의 도시 레드필드와 거친 도시에는 없어요.
##   놀이터는 아이들이 살던 도시에, 공동묘지는 오래된 도시의 바깥에, 수영장은 물이 귀한 데와 겨울이 긴 데에. 온천 도시 콜드워터와 호수 도시에는 필요 없어요.
##   밀브룩은 배로 다니는 도시, 콜드워터는 걸어 다니는 온천장이라 주유소가 없어요. 애쉬포드는 놀이공원의 도시라 지저분한 것을 두지 않아요.
const CITY := {
	"그레이하버": {"gas": 4, "junk": 1, "dump": 1, "hall": 1, "court": 1, "bank": 2, "carpark": 3, "water": 1, "sewage": 1, "tv": 1, "mast": 1, "care": 2, "aqua": 1, "icon": 1, "cinema": 2, "books": 1, "playpark": 2, "graves": 1, "swim": 1},
	"애쉬포드": {"gas": 1, "hall": 1, "bank": 1, "carpark": 1, "aqua": 1, "books": 1},
	"밀브룩": {"hall": 1, "court": 1, "bank": 1, "sewage": 1, "care": 1, "icon": 1, "books": 1, "playpark": 1},
	"아이언턴": {"gas": 2, "junk": 2, "dump": 1, "hall": 1, "court": 1, "bank": 1, "carpark": 1, "sewage": 1, "icon": 1, "cinema": 1, "playpark": 1, "graves": 1, "swim": 1},
	"파인릿지": {"gas": 1, "hall": 1, "bank": 1, "carpark": 1, "water": 1, "care": 1, "golf": 1, "campsite": 1, "icon": 1, "books": 1, "playpark": 2, "graves": 1},
	"레드필드": {"gas": 3, "dump": 1, "hall": 1, "court": 1, "bank": 2, "carpark": 2, "sewage": 1, "tv": 1, "golf": 1, "mini": 1, "icon": 1, "cinema": 1, "swim": 1},
	"노스게이트": {"gas": 1, "hall": 1, "court": 1, "bank": 1, "water": 1, "care": 1, "icon": 1, "cinema": 1, "books": 1, "playpark": 1, "graves": 1},
	"스톤크릭": {"gas": 2, "hall": 1, "court": 1, "bank": 1, "carpark": 1, "water": 1, "tv": 1, "care": 1, "icon": 1, "cinema": 1, "books": 1, "playpark": 1, "graves": 1, "swim": 1},
	"메이플턴": {"gas": 1, "hall": 1, "court": 1, "bank": 1, "carpark": 1, "water": 1, "tv": 1, "golf": 1, "icon": 1, "cinema": 1, "swim": 1},
	"포그헤이븐": {"gas": 2, "hall": 1, "court": 1, "bank": 1, "carpark": 1, "sewage": 1, "golf": 1, "aqua": 1, "icon": 1, "cinema": 1, "books": 1, "playpark": 1, "graves": 1, "swim": 1},
	"샌디코브": {"gas": 2, "hall": 1, "bank": 1, "mini": 1, "aqua": 1, "icon": 1, "cinema": 1, "playpark": 1, "swim": 1},
	"웨스트엔드": {"gas": 1, "junk": 1, "hall": 1, "court": 1, "bank": 1, "icon": 1, "cinema": 1, "playpark": 1, "graves": 1},
	"레이크뷰": {"gas": 1, "hall": 1, "bank": 1, "water": 1, "care": 1, "campsite": 1, "icon": 1, "books": 1, "playpark": 1, "graves": 1},
	"올드밀": {"gas": 1, "hall": 1, "mast": 1, "campsite": 1, "icon": 1, "playpark": 1},
	"브라이어": {"gas": 1, "junk": 1, "hall": 1, "campsite": 1, "icon": 1, "playpark": 1},
	"콜드워터": {"hall": 1, "water": 1, "care": 1, "icon": 1},
	"하츠빌": {"gas": 1, "hall": 1, "bank": 1, "icon": 1, "cinema": 1, "books": 1, "playpark": 1, "swim": 1},
	"던모어": {"gas": 1, "hall": 1, "court": 1, "care": 1, "icon": 1, "graves": 1, "swim": 1},
	"엘름허스트": {"gas": 1, "hall": 1, "campsite": 1, "icon": 1, "books": 1, "playpark": 1, "graves": 1},
	"폭스런": {"gas": 2, "dump": 1, "hall": 1, "mast": 1, "campsite": 1, "icon": 1, "cinema": 1},
	"글렌데일": {"gas": 1, "hall": 1, "bank": 1, "mast": 1, "golf": 1, "campsite": 1, "icon": 1, "books": 1, "playpark": 1, "graves": 1},
	"헤이즐턴": {"gas": 1, "junk": 1, "dump": 1, "hall": 1, "carpark": 1, "icon": 1, "cinema": 1, "swim": 1},
}
const VILLAGE := {
	"서머셋": {"swim": 1},
	"크레스트뷰": {"books": 1},
	"라임스톤": {"graves": 1},
	"메도우브룩": {"playpark": 1},
	"화이트록": {"swim": 1},
	"체스터필드": {"books": 1},
	"로즈힐": {"playpark": 1},
	"킹스포드": {"books": 1},
	"윈터셋": {"gas": 1, "graves": 1}, "블랙우드": {"gas": 1, "junk": 1, "graves": 1}, "이스트포트": {"gas": 1}, "선셋베이": {"gas": 1, "cinema": 1}, "버치우드": {"gas": 1, "campsite": 1}, "리버사이드": {"gas": 1},
	"코퍼힐": {"junk": 1}, "플레전트": {"gas": 1, "cinema": 1}, "호손": {"gas": 1}, "베이커스필": {"gas": 1}, "스프링데일": {"gas": 1}, "애플턴": {"gas": 1, "playpark": 1},
	"페어뷰": {"mast": 1}, "하이랜드": {"mast": 1, "books": 1}, "노스필드": {"mast": 1},
	"실버레이크": {"campsite": 1, "books": 1}, "오크헤이븐": {"campsite": 1}, "시더폴스": {"campsite": 1, "playpark": 1}, "그린밸리": {"campsite": 1, "playpark": 1},
}


static func has(kind: String) -> bool:
	return KIND.has(kind)


## 이 도시에 있기로 한 것
static func due(name: String) -> Dictionary:
	return CITY.get(name, VILLAGE.get(name, {}))


static func title(one: Dictionary) -> String:
	if one["kind"] == "icon":
		return Icons.title(one)
	return Roadside.title(one) if Roadside.has(one["kind"]) else "%s %s" % [one["name"], KIND[one["kind"]][0]]


static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		var name: String = plan.towns[i]["name"]
		var due_here := due(name)
		var taken := {}
		for kind: String in KIND:
			for n in int(due_here.get(kind, 0)):
				var one := {}
				if OUT.has(kind):
					var o: Array = OUT[kind]
					var rows: Array = []
					rows.resize(o[1])
					rows.fill(kind)
					one = Grand.seat(plan, i, kind, o[0], o[1], rows, {"gap": [o[2], o[3]]})
				else:
					one = _find(plan, i, kind, taken.get(kind, []))
				if one.is_empty():
					push_warning("자리가 없어요: %s %s" % [name, kind])
					break
				one["look"] = look_of(name)
				one["n"] = n
				taken.get_or_add(kind, []).append(one["at"])
				Grand.settle(plan, one, "am_")


## 도시는 civic.gd의 LOOK 차례, 마을은 그 다음 번호
static func look_of(name: String) -> int:
	var i := Civic.LOOK.keys().find(name)
	return i if i >= 0 else Civic.LOOK.size() + Villages.LIST.keys().find(name)


## 시내의 빈 구역 하나. taken = 같은 갈래가 이미 선 자리들. 마을이 꽉 찼으면 바로 바깥의 들판에
static func _find(plan: Region, i: int, kind: String, taken: Array) -> Dictionary:
	var far: Array[Vector2i] = []
	far.assign(taken)
	var salt := absi(hash(kind)) % 97 + taken.size() * 13
	var one := Civic.find(plan, i, kind, KIND[kind][1], far, salt, Region.IND if kind == "junk" else Region.RES)
	if one.is_empty() and Villages.LIST.has(plan.towns[i]["name"]):
		one = Schools._edge(plan, i)
		if not one.is_empty():
			one["kind"] = kind
			one["rows"] = [kind]
	return one


# ---------------------------------------------------------------- 도시의 성격

static func mood(one: Dictionary) -> String:
	return Themes.TOWN[one["name"]] if Themes.TOWN.has(one["name"]) else Villages.LIST[one["name"]]["how"]


## civic.gd의 LOOK과 같은 차례의 여덟: [몸통, 몸통, 벽, 벽의 색 둘, 지붕의 재료, 지붕의 색, 테두리, 도드라진 색]
static func dress(one: Dictionary) -> Array:
	if Civic.LOOK.has(one["name"]):
		return Civic.LOOK[one["name"]]
	var v: Dictionary = Villages.LIST[one["name"]]
	var skin: Array = Schools.HOMELY.get(v["wall"]["home"][0], Schools.HOMELY[""])
	return ["gable", "gable", skin[0], [v.get("tint", [skin[1]])[0], skin[2]], "tin" if skin[0] == "planks" else "slate", v["top"][0], "f0ece0", v.get("tint", [skin[1]])[-1]]


static func blank(floor_of := Airport.LOT) -> Dictionary:
	return {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(7, 0, 57, 57), floor_of]], "marks": []}


## 도시의 길이 지나는 북쪽과 서쪽 변을 비워요. 도면의 맨 끝에 불러요
static func keep(out: Dictionary) -> Dictionary:
	out["floors"].append_array([[Rect2i(0, 0, 7, 64), Grand.KEEP], [Rect2i(0, 57, 64, 7), Grand.KEEP]])
	return out


static func word(out: Dictionary, art: String, u: float, v: float, z: float, wide: float, board := "", side := "n") -> void:
	var e := {"what": "word", "at": Vector2(u, v), "side": side, "z": z, "wide": wide, "art": art, "flat": true}
	if board != "":
		e["board"] = board
	out["signs"].append(e)


static func book(one: Dictionary) -> Dictionary:
	match String(KIND[one["kind"]][2]):
		"fuel": return Fuel.book(one)
		"offices": return Offices.book(one)
		"utility": return Utility.book(one)
		"leisure": return Leisure.book(one)
		"commons": return Commons.book(one)
		"roadside": return Roadside.book(one)
		"icons": return Icons.book(one)
	return blank()


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(KIND[one["kind"]][2]):
		"fuel": Fuel.lay(s, rng, one)
		"offices": Offices.lay(s, rng, one)
		"utility": Utility.lay(s, rng, one)
		"leisure": Leisure.lay(s, rng, one)
		"commons": Commons.lay(s, rng, one)
		"roadside": Roadside.lay(s, rng, one)
		"icons": Icons.lay(s, rng, one)


# ---------------------------------------------------------------- 놓기 도우미

static func put(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Stations._set_at(s, one, id, u, v)


## 긴 쪽이 v를 따라가게
static func stand(s: Sector, one: Dictionary, id: String, u: int, v: int) -> bool:
	return Airport._put_as(s, one, id, u, v, Vector2i(Themes.SIZE[id][1], Themes.SIZE[id][0]))


static func note(s: Sector, one: Dictionary, u: int, v: int, texts: Array[String], salt: int) -> void:
	Airport._drop(s, one, "note", u, v, {"text": texts[(int(one["look"]) + int(one.get("n", 0)) * 3 + salt * 2) % texts.size()]})


## 물건 묶음 여러 개: [[u, v, {물건: 수}], ...]
static func piles(s: Sector, one: Dictionary, list: Array) -> void:
	for e: Array in list:
		Airport._pile(s, one, e[0], e[1], e[2], e.size() > 3)


static func foes(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, n: int, asleep := 0.35) -> void:
	for i in n:
		Airport._foe(s, one, rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), "walker~" if rng.randf() < asleep else "walker")


static func litter(s: Sector, rng: RandomNumberGenerator, one: Dictionary, r: Rect2i, n: int, what: Array = ["trash", "blood", "trash"]) -> void:
	for i in n:
		Airport._drop(s, one, what[i % what.size()], rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), {"n": rng.randi_range(0, 3)})
