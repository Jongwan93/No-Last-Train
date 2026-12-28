class_name Venue
extends RefCounted
## 도시의 큰 경기장들. 큰 도시에는 아홉 구역짜리 야구장(ball)과 네 구역짜리 농구장(hoop), 중간 도시에는 네 구역짜리 2군 야구장(minor)이 있어요.
## 관중석은 칸마다 상자를 쌓지 않고, "안쪽 난간에서 얼마나 바깥인지"(t)와 "난간을 따라 얼마나 갔는지"(s)로 매끄럽게 그려요.
## t와 s는 칸 모서리마다 미리 재어 두고(_field), 한 칸 안에서는 곧게 이어진 것으로 봐요. 그래서 이웃한 칸과 틈 없이 이어져요.
## lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

## n = 한 변의 구역 수, home = 홈플레이트(u와 v가 같아요), foul/deep = 파울 기둥까지와 가운데 담장이 더 먼 만큼,
## back = 홈에서 뒤쪽 난간까지, pull = 파울 기둥 쪽에서 난간이 다가오는 만큼, round = 모서리의 둥글기,
## end = 내야 관중석이 끝나는 자리, deck = 내야 관중석의 깊이, low = 아래층의 깊이, rim = 외야 쪽의 깊이, base = 베이스 사이
const KIND := {
	"ball": {"n": 3, "home": 50.0, "foul": 88.0, "deep": 16.0, "back": 14.0, "pull": 9.0, "round": 16.0, "end": 141, "deck": 26.0, "low": 14.0, "rim": 11.0, "gate": 5.0, "base": 24.0},
	"minor": {"n": 2, "home": 30.0, "foul": 70.0, "deep": 11.0, "back": 10.0, "pull": 5.0, "round": 10.0, "end": 86, "deck": 15.0, "low": 15.0, "rim": 9.0, "gate": 4.0, "base": 24.0},
	"hoop": {"n": 2, "mid": Vector2(62.0, 60.0), "half": Vector2(17.5, 11.0), "round": 5.0, "deck": 32.0, "low": 16.0},
}
const NAMES := {"ball": "야구장", "minor": "2군 야구장", "hoop": "농구장", "alley": "볼링장"}
## 도시 → [야구팀, 농구팀, 짙은 색, 밝은 색]. 모두 지어낸 팀이에요
const TEAMS := {
	"그레이하버": ["폭풍", "첨탑", "1d3b66", "e2a63a"], "애쉬포드": ["기사단", "마술사", "5a2f7c", "e8c458"], "밀브룩": ["수달", "풍차", "1f6a8a", "f0e2c0"],
	"아이언턴": ["용광로", "강철", "9c3a1e", "d8d4cc"], "파인릿지": ["산사자", "올빼미", "1f5a3c", "e6d49a"], "레드필드": ["선인장", "잭팟", "b0242c", "f2bc3c"],
	"노스게이트": ["두루미", "도깨비", "2b3340", "d8503c"], "스톤크릭": ["나팔수", "늪악어", "47306c", "dca83e"], "메이플턴": ["단풍", "부엉이", "8a2c22", "ecdcb8"],
	"포그헤이븐": ["바다사자", "등대", "1c5866", "f0ece0"],
	"샌디코브": ["모래게", "", "c0632c", "f4e6c4"], "웨스트엔드": ["방울뱀", "", "7a4a28", "e8c078"], "레이크뷰": ["왜가리", "", "2f6f9c", "e8f0f2"], "올드밀": ["물레", "", "6a5a34", "ecd89c"],
	"브라이어": ["허수아비", "", "4a7030", "f0d050"], "콜드워터": ["송어", "", "2a7a86", "dcecec"], "하츠빌": ["수사슴", "", "7c2f38", "ead8b4"], "던모어": ["까마귀", "", "33363e", "c8b04a"],
	"엘름허스트": ["딱따구리", "", "2e5a4a", "e8a848"], "폭스런": ["붉은 여우", "", "c04a24", "f4ece0"], "글렌데일": ["산양", "", "46607c", "f0f0ec"], "헤이즐턴": ["광부", "", "4c4640", "e8b440"],
}
const STONE := Color("bdbab0")
const BRICK := Color("9a5a44")
const LINE := Color(0.95, 0.95, 0.92, 0.82)


# ---------------------------------------------------------------- 자리 고르기 (region.gd가 마지막에 불러요)

## 다른 것들이 자리를 다 잡은 뒤에 고르니까, 있던 곳들은 그대로예요
static func claim(plan: Region) -> void:
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var rank := int(t["rank"])
		if rank == 0:
			continue
		if rank >= 2:
			_seat(plan, i, "ball", 0.62)
			_seat(plan, i, "hoop", 0.45)
		else:
			_seat(plan, i, "minor", 0.6)
		for k: int in [0, 1, 2, 3][rank]:
			_seat(plan, i, "alley", 0.25 + 0.25 * k)


static func wide(kind: String) -> int:
	return int(KIND[kind]["n"]) if KIND.has(kind) else 1


static func _open(plan: Region, k: Vector2i, soft: bool) -> bool:
	if plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.burrows.has(k) or plan.is_wet(k) or plan.ash_at(k) > 0:
		return false
	var kind := plan.kind_at(k)
	return kind in [Region.RES, Region.COM] or not soft and kind in [Region.DOWN, Region.IND]


## 도시 한복판에서 반지름의 ring배쯤 떨어진 빈자리. 주택가와 상가를 먼저 찾고, 없으면 도심과 공단까지, 그래도 없으면 도시 바로 밖까지 봐요
static func _seat(plan: Region, town: int, kind: String, ring: float) -> void:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var n := wide(kind)
	for pass_no in 3:
		var best := INF
		var pick := Vector2i(-1, -1)
		var reach := r + (4 if pass_no == 2 else 0)
		for y in range(c.y - reach, c.y + reach + 2 - n):
			for x in range(c.x - reach, c.x + reach + 2 - n):
				var key := Vector2i(x, y)
				var mid := Vector2(key) + Vector2.ONE * (n * 0.5)
				var d := absf(mid.distance_to(Vector2(c) + Vector2(0.5, 0.5)) - r * ring)
				if d >= best or key.x < 2 or key.y < 2 or key.x + n > Region.SW - 2 or key.y + n > Region.SH - 2:
					continue
				var fits := true
				for i in n * n:
					var k := key + Vector2i(i % n, i / n)
					if not (_open(plan, k, pass_no == 0) or pass_no == 2 and plan.kind_at(k) == Region.WILD and _open_wild(plan, k)) or Vector2(k - plan.start_key).length() < 3.0:
						fits = false
						break
				if fits:
					best = d
					pick = key
		if pick.x < 0:
			continue
		var one := {"kind": kind, "at": pick, "town": town, "name": t["name"], "look": posmod(hash([plan.seed, t["name"], kind]), 4)}
		for i in n * n:
			var k := pick + Vector2i(i % n, i / n)
			plan.places[k] = kind if n == 1 else "%s_%d" % [kind, i]
			plan.venues[k] = one
			var cut := int(i % n > 0) + 2 * int(i >= n)
			plan.roads[k.y * Region.SW + k.x] &= ~cut
		return


static func _open_wild(plan: Region, k: Vector2i) -> bool:
	return not (plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.is_wet(k))


## 지도에 뜨는 이름 (도시마다 팀이 달라요)
static func title(one: Dictionary) -> String:
	var kind: String = one["kind"]
	if kind == "alley" or not TEAMS.has(one["name"]):
		return NAMES[kind]
	return "%s %s" % [TEAMS[one["name"]][int(kind == "hoop")], NAMES[kind]]


static func _team(one: Dictionary) -> Array:
	return TEAMS.get(one["name"], ["", "", "2a4a6a", "e0c070"])


# ---------------------------------------------------------------- 모양

## 내야 쪽: 안쪽 난간에서의 거리와, 난간을 따라 간 거리 (모서리 가운데가 0, +u 쪽이 양수)
static func _infield(k: Dictionary, u: float, v: float) -> Vector2:
	var h: float = k["home"]
	var slope: float = k["pull"] / k["foul"]
	var c := 1.0 / sqrt(1.0 + slope * slope)
	var a : float = (h - k["back"] + slope * maxf(u - h, 0.0) - v) * c
	var b : float = (h - k["back"] + slope * maxf(v - h, 0.0) - u) * c
	var r: float = k["round"]
	var q := Vector2(maxf(b + r, 0.0), maxf(a + r, 0.0))
	var t := q.length() - r if q != Vector2.ZERO else maxf(a, b)
	var arc: float = (r + k["low"]) * PI * 0.25
	if q.x <= 0.0 and q.y <= 0.0:
		return Vector2(t, arc - b - r if a > b else a + r - arc)
	if q.x <= 0.0:
		return Vector2(t, arc - b - r)
	if q.y <= 0.0:
		return Vector2(t, a + r - arc)
	return Vector2(t, (atan2(q.y, q.x) - PI * 0.25) * (r + k["low"]))


## 외야 쪽: 담장에서의 거리와, 담장을 따라 간 거리 (한가운데가 0)
static func _outfield(k: Dictionary, u: float, v: float) -> Vector2:
	var d := Vector2(u - k["home"], v - k["home"])
	var a := d.angle()
	var far: float = k["foul"] + k["deep"] * sin(2.0 * clampf(a, 0.0, PI * 0.5))
	return Vector2(d.length() - far, (a - PI * 0.25) * (k["foul"] + k["deep"]))


## 농구장: 마루 끝에서의 거리, 둘레를 따라 간 거리, 보는 사람 쪽일수록 1
static func _bowl(k: Dictionary, u: float, v: float) -> Vector3:
	var p: Vector2 = Vector2(u, v) - k["mid"]
	var r: float = k["round"]
	var core: Vector2 = k["half"] - Vector2(r, r)
	var q: Vector2 = p.abs() - core
	var out := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0))
	var t := out.length() - r if out != Vector2.ZERO else maxf(q.x, q.y) - r
	var n := Vector2(out.x * signf(p.x), out.y * signf(p.y)).normalized()
	var s := 0.0
	if q.x <= 0.0:
		s = p.x * signf(p.y if p.y != 0.0 else 1.0)
	elif q.y <= 0.0:
		s = p.y * -signf(p.x) + 200.0
	else:
		s = 400.0 + (atan2(p.y - signf(p.y) * core.y, p.x - signf(p.x) * core.x) + PI) * (r + 20.0)
	return Vector3(t, s, smoothstep(-0.6, 0.6, n.x + n.y))


static var _made := {}                 # "종류:조각" → {"mask", "a", "b"}. 도시마다 모양이 같아서 한 번만 재요
static var _lock := Mutex.new()


## 구역 조각의 모양표. mask: 0 땅, 1 못 지나가는 관중석과 벽, 2 위층 아래의 통로, 3 지붕만 있는 자리
## a, b = 칸 모서리(65×65)마다의 (t, s, 앞쪽인 정도). a는 내야나 농구장, b는 외야
static func shape(kind: String, part: Vector2i) -> Dictionary:
	var name := "%s:%d:%d" % [kind, part.x, part.y]
	_lock.lock()
	if not _made.has(name):
		_made[name] = _measure(kind, part)
	var out: Dictionary = _made[name]
	_lock.unlock()
	return out


static func _measure(kind: String, part: Vector2i) -> Dictionary:
	var k: Dictionary = KIND[kind]
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	a.resize(65 * 65)
	if kind != "hoop":
		b.resize(65 * 65)
	for y in 65:
		for x in 65:
			var u := float(part.x * 64 + x)
			var v := float(part.y * 64 + y)
			if kind == "hoop":
				a[y * 65 + x] = _bowl(k, u, v)
			else:
				var p := _infield(k, u, v)
				var q := _outfield(k, u, v)
				a[y * 65 + x] = Vector3(p.x, p.y, 0.0)
				b[y * 65 + x] = Vector3(q.x, q.y, 1.0)
	var mask := PackedByteArray()
	mask.resize(4096)
	for y in 64:
		for x in 64:
			mask[y * 64 + x] = _mask(kind, k, part.x * 64 + x, part.y * 64 + y, a, b, y * 65 + x)
	return {"mask": mask, "a": a, "b": b}


static func _mask(kind: String, k: Dictionary, u: int, v: int, a: PackedVector3Array, b: PackedVector3Array, i: int) -> int:
	var lo := minf(minf(a[i].x, a[i + 1].x), minf(a[i + 65].x, a[i + 66].x))
	var hi := maxf(maxf(a[i].x, a[i + 1].x), maxf(a[i + 65].x, a[i + 66].x))
	var deck: float = k["deck"]
	if kind == "hoop":
		if lo >= deck:
			return 0
		if hi <= 0.01:
			return 3
		var way := aisle(kind, u, v)
		if hi > deck - 1.0:
			return 3 if way >= 0 and lo < deck - 0.2 else 1      # 정문의 유리문
		if lo >= float(k["low"]) + 1.0:
			return 2
		return 3 if way >= 0 else 1
	var end := int(k["end"])
	if u < end and v < end:
		if hi > 0.02 and lo < deck:
			if aisle(kind, u, v) >= 0:
				return 0 if hi <= float(k["low"]) + 0.6 or kind == "minor" else 2
			if kind == "ball" and lo >= float(k["low"]) and hi <= deck - 0.9 and u < end - 1 and v < end - 1:
				return 2
			return 1
		if hi >= deck:
			return 0
	elif lo < 1.0 and hi > 0.02 and kind == "minor" and mini(u, v) < 40 and maxi(u, v) >= end + 5 and maxi(u, v) < 102:
		return 1                                              # 관중석 끝에서 파울 기둥까지의 낮은 담
	if (lo + hi) * 0.5 > 0.0:
		return 0
	var l2 := minf(minf(b[i].x, b[i + 1].x), minf(b[i + 65].x, b[i + 66].x))
	var h2 := maxf(maxf(b[i].x, b[i + 1].x), maxf(b[i + 65].x, b[i + 66].x))
	if h2 <= 0.02 or l2 >= float(k["rim"]):
		return 0
	return 0 if absf((b[i].y + b[i + 66].y) * 0.5) < float(k["gate"]) else 1


## 관중석을 가로지르는 통로의 번호. 아니면 -1
static func aisle(kind: String, u: int, v: int) -> int:
	if kind == "hoop":
		var m: Vector2 = KIND["hoop"]["mid"]
		if absf(u + 0.5 - m.x) < 2.0:
			return 0 if v < m.y else 2
		if absf(v + 0.5 - m.y) < 2.0:
			return 3 if u < m.x else 1
		return -1
	var at: Array = [80, 114] if kind == "ball" else [58]
	for i in at.size():
		if u >= at[i] and u < at[i] + 3 and v < 60:
			return i
		if v >= at[i] and v < at[i] + 3 and u < 60:
			return i + 2
	return -1


## 이 칸의 구역 조각과 그 안의 번호로 모양표를 읽어요. 0이면 경기장이 아니에요
static func mask_at(world: WorldMap, cell: Vector2i) -> int:
	if world.plan == null or cell.y < 0:
		return 0
	var one: Dictionary = world.plan.venues.get(Vector2i(cell.x >> 6, cell.y >> 6), {})
	if one.is_empty():
		return Airport.mask_at(world, cell)
	if not KIND.has(one["kind"]):
		return 0
	return shape(one["kind"], Vector2i(cell.x >> 6, cell.y >> 6) - one["at"])["mask"][(cell.y & 63) * 64 + (cell.x & 63)]


## 비를 안 맞는 자리인지: 위층 관중석 아래와 농구장 안
static func covers(world: WorldMap, cell: Vector2i) -> bool:
	return mask_at(world, cell) >= 2


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, plan: Region) -> void:
	var one: Dictionary = plan.venues[s.key]
	var kind: String = one["kind"]
	if kind == "alley":
		_alley(s, rng)
		return
	var part: Vector2i = s.key - one["at"]
	var n := wide(kind)
	var o := Vector2i(one["at"]) * 64
	var x0 := 4 if part.x == 0 else 0
	var y0 := 4 if part.y == 0 else 0
	s.fill_rect(Rect2i(s.ox + x0, s.oy + y0, (62 if part.x == n - 1 else 64) - x0, (62 if part.y == n - 1 else 64) - y0), ".")
	var form := shape(kind, part)
	var mask: PackedByteArray = form["mask"]
	for i in 4096:
		var c := Vector2i(s.ox + (i & 63), s.oy + (i >> 6))
		if mask[i] == 1:
			s.set_tile(c, "J")
			var j := (i >> 6) * 65 + (i & 63)
			var t: float = form["a"][j].x
			var low: bool = t < 2.0 if kind == "hoop" else (t < 1.0 and (form["b"][j].x < 3.0 or kind == "minor") or t >= 0.0 and t < 1.5)
			s.things[c] = {"id": "bowl", "rot": 0, "under": ".", "low": low}
		elif mask[i] == 0 and kind != "hoop" and _on_field(form, i):
			s.set_tile(c, ",")
	var put := func(id: String, u: int, v: int, turn := 0) -> void:
		if s.has(o + Vector2i(u, v)):
			Plants.put(s, o + Vector2i(u, v), id, turn)
	match kind:
		"ball": _ballpark(s, rng, o, put, one)
		"minor": _minor(s, rng, o, put, one)
		"hoop": _arena(s, rng, o, put, one)


static func _on_field(form: Dictionary, i: int) -> bool:
	var j := (i >> 6) * 65 + (i & 63)
	return form["a"][j].x < 0.5 and form["b"][j].x < 0.5


static func _things(s: Sector, o: Vector2i, list: Array) -> void:
	for e: Array in list:
		var c := o + Vector2i(e[1], e[2])
		if s.has(c):
			var info: Dictionary = Traces.THINGS[e[0]]
			if info.has("big"):
				if s.has(c + Traces.span(e[0], e[3]) - Vector2i.ONE):
					Traces.put_big(s, c, e[0], e[3])
			else:
				Traces.put(s, c, e[0], e[3], e[4] if e.size() > 4 else {})


static func _build(s: Sector, rng: RandomNumberGenerator, o: Vector2i, r: Rect2i, type: String, floors: int) -> void:
	r.position += o
	if s.has(r.position) and s.has(r.end - Vector2i.ONE):
		Buildings.build(s, rng, r, type, floors)


static func _park(s: Sector, rng: RandomNumberGenerator, o: Vector2i, r: Rect2i, ratio: float) -> void:
	for y in range(r.position.y + 2, r.end.y - 2, 9):
		for x in range(r.position.x + 1, r.end.x - 1, 4):
			var c := o + Vector2i(x, y)
			if s.has(c - Vector2i(2, 3)) and s.has(c + Vector2i(2, 3)) and rng.randf() < ratio and _bare(s, c):
				s._add_vehicle(rng, ["car", "suv", "compact", "van", "car", "pickup"][rng.randi_range(0, 5)], c, PI * 0.5, 0.55)
	r.position += o
	s._paint.append([r.intersection(Rect2i(s.ox, s.oy, 64, 64)), Sector.ASPHALT])


## 차 한 대가 설 만큼 둘레가 빈 자리인지 (관중석이나 잔디 언덕에 안 걸치게)
static func _bare(s: Sector, c: Vector2i) -> bool:
	for y in range(-3, 4):
		for x in range(-2, 3):
			if s.things.has(c + Vector2i(x, y)) or s.tile_at(c + Vector2i(x, y)) != ".":
				return false
	return true


static func _grove(s: Sector, rng: RandomNumberGenerator, o: Vector2i, r: Rect2i, ratio: float) -> void:
	var here := Rect2i(o + r.position, r.size).intersection(Rect2i(s.ox + 1, s.oy + 1, 61, 61))
	if here.has_area():
		Places._trees(s, rng, here, ratio)
		for y in range(here.position.y, here.end.y):      # 잔디 언덕과 관중석 위에는 나무가 없어요
			for x in range(here.position.x, here.end.x):
				if s.things.get(Vector2i(x, y), {}).get("id", "") == "bowl":
					s.set_tile(Vector2i(x, y), "J")


const NOTES_BALL: Array[String] = [
	"기록원의 수첩\n\n7회 초, 2사 1루.\n전광판이 꺼짐. 관중이 웃음.\n방송: 자리에 그대로 계십시오.\n\n그 뒤로는 아무것도 적혀 있지 않다.",
	"더그아웃 벽에 테이프로 붙인 종이\n\n라커룸 문은 안에서 잠갔다.\n방망이는 다 가져가도 된다.\n공은 소리가 멀리 가니 던져서 꾀어낼 때 써라.",
	"표 뒷면의 글씨\n\n아빠랑 처음 온 야구장.\n끝나면 기념 공을 사 준댔다.\n아직 안 끝났다.",
	"구내방송 원고\n\n3루 쪽 출구가 막혔습니다. 가운데 담장 문으로 천천히 나가 주십시오.\n\n'천천히'에 줄이 세 번 그어져 있다.",
]
const NOTES_HOOP: Array[String] = [
	"작전판\n\n동그라미 다섯 개와 화살표.\n화살표는 모두 출구를 가리킨다.\n밑에 적혀 있다. 이번에는 진짜로 뛰어.",
	"매점 냉장고에 붙은 종이\n\n정전 4일째. 핫도그는 버렸음.\n나초는 아직 괜찮음.\n나초만 먹은 지 6일째.",
	"보안 일지\n\n남문 관중 1200명 내보냄.\n서문은 밖에서 들어오려는 사람이 더 많음.\n지붕이 있는 곳은 다들 안전한 줄 안다.",
]


static func _notes(s: Sector, o: Vector2i, texts: Array[String], at: Array) -> void:
	for i in mini(texts.size(), at.size()):
		if s.has(o + at[i]):
			Traces.put(s, o + at[i], "note", 0, {"text": texts[i]})


static func _snack(rng: RandomNumberGenerator) -> Dictionary:
	return [{"food": 2, "water": 1}, {"can": 2}, {"water": 3}, {"food": 1, "soju": 1}, {"bandage": 2}, {"battery": 1, "candle": 1}][rng.randi_range(0, 5)]


## 관중석 밑의 통로를 따라 놓인 매점과 짐. cells = [자리, 돌아선 쪽]
static func _concourse(s: Sector, rng: RandomNumberGenerator, o: Vector2i, stalls: Array) -> void:
	for e: Array in stalls:
		var c := o + Vector2i(e[0], e[1])
		if s.has(c) and Plants.put(s, c, "foodstand", e[2]):
			var front := c + (Vector2i(1, 2) if e[2] == 0 else Vector2i(2, 1))
			Traces.pile(s, front, _snack(rng), false)


static func _ballpark(s: Sector, rng: RandomNumberGenerator, o: Vector2i, put: Callable, one: Dictionary) -> void:
	for e: Array in [["vboard", 144, 43, 0], ["sboard", 43, 144, 1], ["floodlight", 21, 6, 0], ["floodlight", 98, 7, 0], ["floodlight", 7, 98, 0], ["floodlight", 157, 92, 0], ["floodlight", 92, 157, 0], ["floodlight", 160, 36, 0], ["floodlight", 36, 160, 0],
			["dugout", 64, 39, 0], ["dugout", 39, 64, 1], ["batter", 146, 146, 0], ["bigball", 131, 158, 0], ["bigglove", 158, 131, 0], ["foulpole", 138, 49, 0], ["foulpole", 49, 138, 0],
			["ticketbox", 150, 160, 0], ["ticketbox", 160, 150, 1], ["foodstand", 168, 120, 0], ["foodstand", 120, 168, 1]]:
		put.call(e[0], e[1], e[2], e[3])
	_build(s, rng, o, Rect2i(5, 5, 13, 13), "clubhouse", 2)
	_build(s, rng, o, Rect2i(166, 98, 20, 13), "teamstore", 1)
	_build(s, rng, o, Rect2i(98, 166, 13, 20), "restaurant", 2)
	_park(s, rng, o, Rect2i(150, 5, 38, 28), 0.45)
	_park(s, rng, o, Rect2i(5, 150, 28, 38), 0.45)
	_park(s, rng, o, Rect2i(166, 166, 22, 22), 0.3)
	for r: Rect2i in [Rect2i(162, 60, 24, 30), Rect2i(60, 162, 30, 24), Rect2i(150, 172, 12, 16), Rect2i(172, 150, 16, 12)]:
		_grove(s, rng, o, r, 0.07)
	_concourse(s, rng, o, [[64, 20, 0], [84, 21, 0], [100, 23, 0], [122, 25, 0], [20, 64, 1], [21, 84, 1], [23, 100, 1], [25, 122, 1]])
	_notes(s, o, NOTES_BALL, [Vector2i(70, 43), Vector2i(43, 70), Vector2i(90, 21), Vector2i(124, 120)])
	# 더그아웃 앞의 방망이 통과 짐
	for e: Array in [[66, 43], [74, 43], [43, 66], [43, 74]]:
		if s.has(o + Vector2i(e[0], e[1])):
			Traces.pile(s, o + Vector2i(e[0], e[1]), {"w:club": 1, "wool": 1} if rng.randf() < 0.6 else {"w:nailbat": 1}, false)
	match int(one["look"]):
		0: _shelter(s, rng, o)
		1: _camp(s, rng, o)
		2: _farm(s, rng, o)
		_: _panic(s, rng, o)
	for i in 14:
		var c := Vector2i(s.ox + rng.randi_range(4, 59), s.oy + rng.randi_range(4, 59))
		if s.tile_at(c) == "," or s.tile_at(c) == ".":
			Traces.foe(s, c)


## 외야에 천막을 친 대피소. 천막 줄 사이로 길이 나 있어요
static func _shelter(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	for i in 48:
		var at := Vector2i(84 + (i % 8) * 6, 84 + (i / 8) * 6)
		if _outfield(KIND["ball"], at.x + 3, at.y + 3).x > -9.0 or absi(at.x - at.y) < 4:
			continue
		var pick := posmod(hash([i, "tent"]), 6)
		if pick < 3:
			_things(s, o, [["tent", at.x, at.y, pick % 2]])
		elif pick < 5:
			_things(s, o, [["cot", at.x, at.y, 1], ["cot", at.x, at.y + 2, 1], ["cot", at.x + 2, at.y, 1]])
	_things(s, o, [["genset", 76, 80, 0], ["lightpost", 80, 80, 0], ["lightpost", 110, 82, 0], ["lightpost", 82, 110, 0], ["table", 78, 86, 0], ["table", 79, 86, 0], ["barrel", 92, 92, 0], ["barrel", 104, 98, 0], ["bucket", 100, 90, 0],
		["board", 82, 82, 0, {"text": "대피소 안내판\n\n배급은 2루에서.\n잃어버린 사람은 마운드에 이름을 남긴다.\n\n마운드에는 이름이 너무 많다."}], ["bodybag", 74, 104, 0], ["bodybag", 76, 104, 0], ["bodybag", 78, 104, 0]])
	for i in 7:
		var c := o + Vector2i(rng.randi_range(76, 118), rng.randi_range(76, 118))
		if s.has(c):
			Traces.pile(s, c, Stadium._relief(rng))


## 군인들이 진을 쳤던 외야
static func _camp(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	var list: Array = [["mtower", 100, 72, 0], ["mtower", 72, 100, 0], ["genset", 90, 78, 0], ["mast", 78, 90, 0], ["nest", 118, 112, 0], ["nest", 112, 118, 0], ["crates", 94, 88, 0], ["crates", 95, 88, 0], ["crates", 88, 94, 1], ["barrel", 98, 98, 0], ["table", 92, 100, 0]]
	for i in 3:
		list.append_array([["btent", 98 + i * 6, 80, 1], ["btent", 80, 98 + i * 6, 0]])
	for i in 22:
		list.append(["hesco", 74 + i * 2, 70, 0] if i % 5 else ["sand", 74 + i * 2, 70, 0])
		list.append(["hesco", 70, 74 + i * 2, 1] if i % 5 else ["sand", 70, 74 + i * 2, 1])
	_things(s, o, list)
	for e: Array in [["armytruck", 108, 100, 0.0], ["jeep", 100, 108, 0.8], ["apc", 88, 112, 1.57]]:
		var c := o + Vector2i(e[1], e[2])
		if s.has(c - Vector2i(4, 4)) and s.has(c + Vector2i(4, 4)):
			s._add_vehicle(rng, e[0], c, e[3], 0.4)
	for i in 6:
		var c := o + Vector2i(rng.randi_range(80, 112), rng.randi_range(80, 112))
		if s.has(c):
			Traces.pile(s, c, [{"ammo:rifle": rng.randi_range(8, 20)}, {"ammo:9mm": rng.randi_range(8, 20), "bandage": 2}, {"can": 3, "water": 2}, {"fuel": 1, "part": 2}][rng.randi_range(0, 3)])
		Traces.foe(s, Vector2i(s.ox + rng.randi_range(8, 56), s.oy + rng.randi_range(8, 56)), "soldier")


## 외야 잔디를 갈아엎어 만든 밭
static func _farm(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	for i in 13 * 14:
		var at := Vector2i(82 + (i % 14) * 3, 82 + (i / 14) * 3)
		if _outfield(KIND["ball"], at.x, at.y).x < -9.0 and posmod(at.x - 82, 12) != 9 and rng.randf() < 0.85:
			_things(s, o, [["patch", at.x, at.y, 0]])
	_things(s, o, [["bucket", 78, 84, 0], ["bucket", 78, 90, 0], ["bucket", 84, 78, 0], ["trolley", 80, 96, 0], ["laundry", 74, 78, 0], ["tent", 76, 72, 0], ["tent", 72, 80, 1], ["barrel", 77, 77, 0],
		["board", 80, 80, 0, {"text": "판자에 새긴 글\n\n감자는 우익수 자리, 콩은 중견수 자리.\n좌익수 자리는 비워 둔다.\n거기는 우리 식구들이 묻힌 곳이다."}], ["cross", 112, 84, 0], ["cross", 114, 84, 0], ["cross", 112, 87, 0], ["cross", 116, 86, 0]])
	for i in 4:
		var c := o + Vector2i(rng.randi_range(72, 82), rng.randi_range(72, 82))
		if s.has(c):
			Traces.pile(s, c, {"food": rng.randi_range(2, 5), "water": 2})


## 경기 도중에 버려진 그대로. 사람들이 가운데 담장 문으로 몰렸던 자리
static func _panic(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	for i in 90:
		var far := rng.randf()
		var c := o + Vector2i(roundi(lerpf(58, 124, far) + rng.randf_range(-14, 14) * (1.1 - far)), roundi(lerpf(58, 124, far) + rng.randf_range(-14, 14) * (1.1 - far)))
		if s.has(c) and s.tile_at(c) == ",":
			var pick := rng.randf()
			if pick < 0.5:
				Traces.put(s, c, ["trash", "luggage", "stroller"][rng.randi_range(0, 2)])
			elif pick < 0.75:
				Traces.put(s, c, "blood", 0, {"n": rng.randi_range(0, 3)})
			else:
				Traces.foe(s, c, "walker~" if rng.randf() < 0.6 else "walker")
	for e: Array in [["ambulance", 104, 96, 0.9], ["police", 116, 110, 0.7]]:
		var c := o + Vector2i(e[1], e[2])
		if s.has(c - Vector2i(4, 4)) and s.has(c + Vector2i(4, 4)):
			s._add_vehicle(rng, e[0], c, e[3], 0.7)


## 2군 야구장: 지붕 덮인 한 층짜리 관중석과, 돗자리를 깔던 외야 잔디 언덕
static func _minor(s: Sector, rng: RandomNumberGenerator, o: Vector2i, put: Callable, one: Dictionary) -> void:
	for e: Array in [["farmboard", 104, 23, 0], ["polelight", 14, 6, 0], ["polelight", 72, 5, 0], ["polelight", 5, 72, 0], ["polelight", 112, 52, 0], ["polelight", 52, 112, 0], ["foulpole", 100, 29, 0], ["foulpole", 29, 100, 0],
			["dugout", 38, 22, 0], ["dugout", 22, 38, 1], ["bigball", 104, 104, 0], ["ticketbox", 92, 110, 0], ["foodstand", 94, 12, 0], ["foodstand", 12, 94, 1]]:
		put.call(e[0], e[1], e[2], e[3])
	_build(s, rng, o, Rect2i(108, 74, 14, 12), "clubhouse", 1)
	_build(s, rng, o, Rect2i(74, 108, 12, 14), "restaurant", 1)
	_park(s, rng, o, Rect2i(98, 5, 26, 14), 0.4)
	_park(s, rng, o, Rect2i(5, 106, 28, 18), 0.4)
	for r: Rect2i in [Rect2i(104, 34, 18, 16), Rect2i(34, 104, 14, 18), Rect2i(108, 88, 14, 12), Rect2i(5, 5, 8, 20)]:
		_grove(s, rng, o, r, 0.09)
	_notes(s, o, NOTES_BALL, [Vector2i(44, 26), Vector2i(26, 44), Vector2i(90, 20)])
	for e: Array in [[42, 26], [26, 42]]:
		if s.has(o + Vector2i(e[0], e[1])):
			Traces.pile(s, o + Vector2i(e[0], e[1]), {"w:club": 1, "bandage": 1}, false)
	match int(one["look"]):
		0:
			_things(s, o, [["tent", 60, 60, 0], ["tent", 66, 58, 1], ["tent", 58, 67, 1], ["tent", 70, 66, 0], ["barrel", 64, 64, 0], ["laundry", 72, 60, 0], ["cot", 62, 70, 1], ["bucket", 56, 62, 0]])
		1:
			for i in 60:
				var at := Vector2i(56 + (i % 10) * 3, 56 + (i / 10) * 3)
				if posmod(i, 5) != 3:
					_things(s, o, [["patch", at.x, at.y, 0]])
			_things(s, o, [["bucket", 53, 58, 0], ["bucket", 58, 53, 0], ["tent", 50, 66, 0]])
		_:
			for i in 26:
				var c := o + Vector2i(rng.randi_range(36, 82), rng.randi_range(36, 82))
				if s.has(c) and s.tile_at(c) == ",":
					Traces.put(s, c, ["trash", "luggage", "blood"][rng.randi_range(0, 2)])
	for i in 7:
		Traces.foe(s, Vector2i(s.ox + rng.randi_range(5, 58), s.oy + rng.randi_range(5, 58)))


static func _arena(s: Sector, rng: RandomNumberGenerator, o: Vector2i, put: Callable, one: Dictionary) -> void:
	for e: Array in [["hoopa", 45, 59, 0], ["hoopb", 77, 59, 0], ["scoretable", 57, 50, 0], ["hoopsign", 98, 118, 0], ["dunker", 108, 108, 0], ["ticketbox", 84, 112, 0], ["ticketbox", 115, 78, 1]]:
		put.call(e[0], e[1], e[2], e[3])
	# 한가운데 매달린 전광판은 머리 위에 있어서 밑으로 지나갈 수 있어요
	if s.has(o + Vector2i(60, 58)):
		Themes.over(s, o + Vector2i(60, 58), "jumbo", 0, 0, 99)
	_concourse(s, rng, o, [[50, 23, 0], [70, 23, 0], [18, 50, 1], [18, 68, 1], [50, 94, 0], [70, 94, 0], [102, 50, 1], [102, 68, 1]])
	_build(s, rng, o, Rect2i(5, 106, 20, 16), "teamstore", 1)
	_park(s, rng, o, Rect2i(30, 108, 50, 15), 0.4)
	_park(s, rng, o, Rect2i(5, 5, 30, 12), 0.35)
	for r: Rect2i in [Rect2i(112, 8, 12, 40), Rect2i(112, 92, 12, 12), Rect2i(5, 20, 8, 24)]:
		_grove(s, rng, o, r, 0.08)
	_notes(s, o, NOTES_HOOP, [Vector2i(58, 53), Vector2i(66, 92), Vector2i(62, 100)])
	if int(one["look"]) % 2 == 0:
		# 마루 위의 간이침대 줄
		for i in 24:
			var at := Vector2i(50 + (i % 8) * 3, 54 + (i / 8) * 4)
			if absi(at.x - 62) > 2:
				_things(s, o, [["cot" if posmod(hash([i, 7]), 7) else "bodybag", at.x, at.y, 0]])
		_things(s, o, [["table", 52, 67, 0], ["table", 53, 67, 0], ["bucket", 55, 67, 0], ["board", 71, 67, 0, {"text": "침대 배정표\n\n줄마다 이름이 있고, 이름마다 줄이 그어져 있다.\n마지막 줄만 깨끗하다."}]])
		for i in 5:
			var c := o + Vector2i(rng.randi_range(48, 76), rng.randi_range(53, 67))
			if s.has(c):
				Traces.pile(s, c, Stadium._relief(rng))
	for i in 40:
		var c := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		var m: int = shape("hoop", s.key - one["at"])["mask"][(c.y & 63) * 64 + (c.x & 63)]
		if m >= 2 and s.tile_at(c) == ".":
			if rng.randf() < 0.45:
				Traces.foe(s, c, "walker~" if rng.randf() < 0.5 else "walker")
			elif rng.randf() < 0.5:
				Traces.put(s, c, ["trash", "luggage"][rng.randi_range(0, 1)])
			else:
				Traces.pile(s, c, _snack(rng))


# ---------------------------------------------------------------- 볼링장

## 볼링장의 방: 핀 뒤의 정비 통로, 왼쪽에 늘어선 뒷방들, 나머지는 통째로 레인 홀
static func rooms(w: Sector, rng: RandomNumberGenerator, room: Rect2i, named: Array[Array], gaps: Dictionary, public: Array[Rect2i]) -> void:
	var p := room.position
	for x in room.size.x:
		w.set_tile(p + Vector2i(x, 3), "w")
	for y in range(4, room.size.y):
		w.set_tile(p + Vector2i(8, y), "w")
	named.append([Rect2i(p, Vector2i(room.size.x, 3)), "pinroom"])
	var hall_at := Rect2i(p + Vector2i(9, 4), room.size - Vector2i(9, 4))
	named.append([hall_at, "bowlhall"])
	public.append(hall_at)
	var kinds: Array[String] = ["storage", "staffroom", "bath", "cookroom"]
	var tall := (room.size.y - 4 + 1) / kinds.size()
	for i in range(1, kinds.size()):                   # 벽을 다 세운 다음에 문을 내요
		for x in 8:
			w.set_tile(p + Vector2i(x, 3 + i * tall), "w")
	for i in kinds.size():
		var y := 4 + i * tall
		var h := tall - 1 if i < kinds.size() - 1 else room.size.y - y
		named.append([Rect2i(p + Vector2i(0, y), Vector2i(8, h)), kinds[i]])
		if i == 0:
			Interiors._door(w, rng, p + Vector2i(3, 3), gaps)
		if y + h / 2 >= 25 or i == 0:
			Interiors._door(w, rng, p + Vector2i(8, y + h / 2), gaps)
		else:
			Interiors._door(w, rng, p + Vector2i(4, y + h), gaps)      # 레인 옆으로는 문을 안 내고 아랫방으로 이어요


static func _alley(s: Sector, rng: RandomNumberGenerator) -> void:
	var o := Vector2i(s.ox, s.oy)
	s.fill_rect(Rect2i(o + Vector2i(4, 4), Vector2i(58, 58)), ".")
	Buildings.build(s, rng, Rect2i(o + Vector2i(5, 5), Vector2i(54, 46)), "bowling", 1)
	Plants.put(s, o + Vector2i(56, 55), "bigpin", 0)
	_park(s, rng, o, Rect2i(5, 53, 48, 9), 0.5)


## 레인이 있는 홀. 핀은 북쪽 벽, 레인은 남쪽으로 열여덟 칸, 그 앞에 공이 돌아오는 기계와 앉는 자리
static func hall(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary) -> void:
	var p := room.position
	var pairs := room.size.x / 3
	for i in pairs:
		var x := p.x + (room.size.x - pairs * 3) / 2 + i * 3
		Plants._set_one(w, rng, home, gaps, Vector2i(x, p.y), "pinwall", 0)
		Plants._set_one(w, rng, home, gaps, Vector2i(x + 1, p.y + 20), "ballreturn", 0)
		if room.size.y > 28:
			Plants._set_one(w, rng, home, gaps, Vector2i(x, p.y + 25), "bowlseat", 0)
	if room.size.y > 34:
		Interiors._by_door(w, rng, home, room, gaps, "register", 2)
		var cafe := Rect2i(Vector2i(room.end.x - 18, p.y + 29), Vector2i(17, room.size.y - 33))
		Interiors._grid(w, rng, home, cafe, gaps, ["dinetable"], 3, 3, 1, 0, 12)
		for i in 5:
			Plants._set_one(w, rng, home, gaps, Vector2i(p.x + 3 + i * 4, p.y + 31), "ballrack" if i % 2 else "shoerack", 0)
		for i in room.size.x / 6:
			Plants._set_one(w, rng, home, gaps, Vector2i(p.x + 2 + i * 6, room.end.y - 1), "ballrack", 0)
	Interiors._line(w, rng, home, Rect2i(p.x, p.y + 28, room.size.x, room.size.y - 28), gaps, "E", ["drinkmachine", "slot", "slot", "slot", "drinkmachine"], 6)


static var _halls := {}                # 건물이 있는 칸 → 레인 홀의 네모


static func _hall_of(b: Dictionary) -> Rect2i:
	var key := Vector2i(b["x"], b["y"])
	if not _halls.has(key):
		_halls[key] = Rect2i()
		for r: Array in b.get("rooms", {}).get("0", []):
			if r[4] == "bowlhall":
				_halls[key] = Rect2i(r[0], r[1], r[2], r[3])
	return _halls[key]


## 레인 바닥 한 칸. 세 칸에 레인 둘과 그 양옆의 도랑이 있어요
static func lane(v: IsoView, x: int, y: int, b: Dictionary, pts: PackedVector2Array) -> void:
	var r := _hall_of(b)
	if not r.has_point(Vector2i(x, y)) or y >= r.position.y + 24:
		return
	var pairs := r.size.x / 3
	var i := x - r.position.x - (r.size.x - pairs * 3) / 2
	if i < 0 or i >= pairs * 3:
		return
	var deep := y - r.position.y
	var from := Vector2(((x & 3) - (y & 3)) * 32 + 128, ((x & 3) + (y & 3)) * 16)
	if deep >= 20:
		v._m.tiled(Art.at("floor_wood"), pts, from, Color("e2bd86"))
		if deep == 20:
			v._m.line(v._iso_t(x, y), v._iso_t(x + 1, y), Color("3a2a1c"), 2.0)
		if deep == 22:
			for k in 2:
				var c := v._iso_t(x + 0.3 + k * 0.4, y + 0.5)
				v._m.poly(PackedVector2Array([c + Vector2(-2, 0), c + Vector2(0, -1), c + Vector2(2, 0), c + Vector2(0, 1)]), Color("5a3a22"))
		return
	var tall := func(a: float, c: float, col: Color) -> void:
		v._m.poly(PackedVector2Array([v._iso_t(x + a, y), v._iso_t(x + c, y), v._iso_t(x + c, y + 1), v._iso_t(x + a, y + 1)]), col)
	v._m.tiled(Art.at("floor_wood"), pts, from, Color("edcd98"))
	var gut := Color("4a4c50")
	var deepgut := Color("34363a")
	match i % 3:
		0:
			tall.call(0.0, 0.2, gut); tall.call(0.05, 0.15, deepgut)
		1:
			tall.call(0.25, 0.42, gut); tall.call(0.29, 0.38, deepgut)
			tall.call(0.42, 0.58, Color("8a6a48"))
			tall.call(0.58, 0.75, gut); tall.call(0.62, 0.71, deepgut)
		2:
			tall.call(0.8, 1.0, gut); tall.call(0.85, 0.95, deepgut)
	for k: float in [0.4, 0.6, 0.8] if i % 3 == 0 else ([0.1, 0.9] if i % 3 == 1 else [0.2, 0.4, 0.6]):
		v._m.line(v._iso_t(x + k, y), v._iso_t(x + k, y + 1), Color(0.35, 0.22, 0.1, 0.22), 1.0)
	if deep == 15:                      # 겨누는 화살표
		for k: float in [0.35, 0.65, 0.95] if i % 3 == 0 else ([0.1, 0.9] if i % 3 == 1 else [0.05, 0.35, 0.65]):
			v._m.poly(PackedVector2Array([v._iso_t(x + k, y + 0.2), v._iso_t(x + k + 0.05, y + 0.6), v._iso_t(x + k - 0.05, y + 0.6)]), Color("6a3420"))


# ---------------------------------------------------------------- 그리기: 관중석과 지붕

## 층마다의 생김새. ["seat"|"floor"|"roof"|"grass", t0, t1, z0, z1] / ["wall"(안쪽을 봐요)|"face"(바깥을 봐요), t, 무늬, z0, z1]
## 보는 사람한테서 먼 쪽부터 그려요
const BANDS := {
	"ball:a:0": [["wall", 0.0, "pad", 0.0, 30.0], ["seat", 0.0, 13.0, 30.0, 188.0], ["floor", 13.0, 14.0, 188.0, 188.0], ["wall", 14.0, "suite", 188.0, 270.0], ["wall", 14.0, "ribbon", 270.0, 290.0],
		["seat", 14.0, 25.0, 290.0, 520.0], ["wall", 25.0, "plain", 520.0, 546.0], ["floor", 25.0, 26.0, 546.0, 546.0], ["roof", 18.5, 26.0, 604.0, 618.0], ["wall", 18.5, "lip", 588.0, 604.0]],
	"ball:a:2": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 13.0, 16.0, 16.0], ["floor", 13.0, 15.0, 16.0, 16.0], ["wall", 25.0, "plain", 0.0, 40.0], ["floor", 25.0, 26.0, 40.0, 40.0]],
	"ball:b:0": [["floor", 0.0, 0.6, 44.0, 44.0], ["seat", 0.6, 8.0, 44.0, 100.0], ["floor", 8.0, 11.0, 100.0, 100.0], ["face", 11.0, "arcade", 0.0, 128.0]],
	"ball:b:2": [["floor", 0.0, 0.6, 16.0, 16.0], ["seat", 0.6, 8.0, 16.0, 16.0], ["floor", 8.0, 11.0, 16.0, 16.0], ["face", 11.0, "stub", 0.0, 20.0]],
	"minor:a:0": [["wall", 0.0, "pad", 0.0, 26.0], ["seat", 0.0, 13.0, 26.0, 168.0], ["wall", 13.0, "booth", 168.0, 206.0], ["floor", 13.0, 15.0, 206.0, 206.0], ["roof", 7.0, 15.0, 244.0, 262.0], ["wall", 7.0, "lip", 232.0, 244.0]],
	"minor:a:2": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 13.0, 16.0, 16.0], ["floor", 13.0, 15.0, 20.0, 20.0]],
	"minor:b:0": [["floor", 0.0, 0.5, 40.0, 40.0], ["grass", 0.5, 5.5, 36.0, 48.0], ["grass", 5.5, 9.0, 48.0, 0.0]],
	"minor:b:2": [["floor", 0.0, 0.5, 14.0, 14.0], ["grass", 0.5, 5.5, 12.0, 14.0], ["grass", 5.5, 9.0, 14.0, 0.0]],
	"minor:rail": [["wall", 0.0, "pad", 0.0, 34.0], ["floor", 0.0, 1.0, 34.0, 34.0]],
	"hoop:a:0": [["face", 32.0, "curtain", 0.0, 372.0], ["face", 32.0, "crown", 372.0, 412.0], ["shell", -99.0, 32.0, 412.0, 412.0]],
	"hoop:a:1": [["wall", 0.0, "pad", 0.0, 14.0], ["seat", 0.0, 15.0, 14.0, 172.0], ["floor", 15.0, 17.0, 172.0, 172.0], ["wall", 17.0, "suite", 172.0, 234.0], ["wall", 17.0, "ribbon", 234.0, 250.0],
		["seat", 17.0, 29.0, 250.0, 470.0], ["wall", 29.0, "plain", 470.0, 500.0], ["floor", 29.0, 31.0, 500.0, 500.0], ["floor", 31.0, 32.0, 24.0, 24.0], ["face", 32.0, "stub", 0.0, 24.0]],
	"hoop:a:2": [["wall", 0.0, "pad", 0.0, 14.0], ["seat", 0.0, 15.0, 14.0, 14.0], ["floor", 15.0, 17.0, 14.0, 14.0], ["wall", 31.0, "plain", 0.0, 40.0], ["floor", 31.0, 32.0, 40.0, 40.0], ["face", 32.0, "stub", 0.0, 40.0]],
}
const DOME := 104.0                    # 농구장 지붕 한가운데가 솟은 높이


## 경기장마다 지금 보여 주는 모습: 0 그대로, 1 지붕을 걷은 농구장, 2 낮게 자른 모습 (내가 안이나 뒤에 있을 때)
static func looks(v: IsoView) -> void:
	v.venue_mode.clear()
	v.venue_boards.clear()
	var plan := v.world.plan
	if plan == null or plan.venues.is_empty() or v.world.test_map:
		return
	var here := v.world.cell_of(v.player.position)
	var up: bool = v.player.level > 0 or v.player.flying or v.world.floors.now > 0 or here.y < 0
	for y in range(-3, 2):
		for x in range(-3, 2):
			var one: Dictionary = plan.venues.get(Vector2i(here.x >> 6, here.y >> 6) + Vector2i(x + 1, y + 1), {})
			if one.is_empty() or not KIND.has(one["kind"]) or v.venue_mode.has(one["at"]):
				continue
			var d := board_cell(one)
			v.venue_boards.get_or_add(d.x + d.y, []).append(one)
			v.venue_mode[one["at"]] = Vector2i.ZERO if up else _look(one, here - Vector2i(one["at"]) * 64)


static func _look(one: Dictionary, p: Vector2i) -> Vector2i:
	var kind: String = one["kind"]
	var k: Dictionary = KIND[kind]
	var u := p.x + 0.5
	var w := p.y + 0.5
	var deck: float = k["deck"]
	if kind == "hoop":
		var b := _bowl(k, u, w)
		if b.x < 1.5:
			return Vector2i(1, 1)
		if b.x < deck:
			return Vector2i(2, 2)
		return Vector2i(2, 2) if b.z < 0.35 and b.x < deck + 22.0 else Vector2i.ZERO
	var a := _infield(k, u, w)
	var b := _outfield(k, u, w)
	var out := Vector2i.ZERO
	var end := float(k["end"])
	if a.x > 1.5 and a.x < deck + (24.0 if kind == "ball" else 9.0) and u < end + 6.0 and w < end + 6.0:
		out.x = 2
	if a.x < 0.0 and b.x > (-6.0 if kind == "ball" else -3.0) and b.x < 2.0:
		out.y = 2
	return out


## 이 줄(대각선 d)에서 x가 든 여덟 칸 묶음. 만들어 두고 쓰고, 모습이 바뀌면 다른 묶음을 써요
static func put(v: IsoView, one: Dictionary, x: int, d: int) -> void:
	var mode: Vector2i = v.venue_mode.get(one["at"], Vector2i.ZERO)
	var key := Vector4i(x >> 3, d, mode.x, mode.y)
	var made: IsoView.Mesh2 = v.venue_mesh.get(key)
	var rev := v.world.season * 8 + roundi(v._snowed * 4.0)
	if made == null or made.rev != rev:
		if made == null:
			v._drop_oldest(v.venue_mesh, 5000)
		made = IsoView.Mesh2.new()
		made.rev = rev
		made.base = Vector2(v._ox, v._oy)
		var was: IsoView.Mesh2 = v._m
		v._m = made
		var from := (x >> 3) << 3
		for i in range(from, from + 8):
			_cell(v, one, Vector2i(i, d - i), mode)
			made.crates.append(Vector2i(i, made.pts.size()))      # 칸마다 어디까지인지 (밤의 밝기)
		made.pad()
		v._m = was
		v.venue_mesh[key] = made
	else:
		made.rebase(Vector2(v._ox, v._oy))
	if made.pts.is_empty():
		return
	v._join(made)
	var k := 1.0 - 0.7 * v._dusk()
	if k >= 1.0 or v._see_all():
		v._batch.cols.append_array(made.cols)
		return
	var dark := made.dimmed(k)
	var at := 0
	for e: Vector2i in made.crates:
		if e.y > at:
			var c := Vector2i(e.x, d - e.x)
			v._batch.cols.append_array((made.cols if v.sight.cell_seen(c) else dark).slice(at, e.y))
			at = e.y


## 지금 모습에서 이 칸의 땅에 놓인 것을 안 그려도 되는지
static func shuts(v: IsoView, one: Dictionary, m: int) -> bool:
	if m == 1:
		return true
	if m == 4:
		return false                     # 공항 처마 밑
	var mode: Vector2i = v.venue_mode.get(one["at"], Vector2i.ZERO)
	return mode.x == 0 or mode.x == 1 and m == 2


static func _cell(v: IsoView, one: Dictionary, cell: Vector2i, mode: Vector2i) -> void:
	if one["kind"] == "port":
		Airport.cell(v, one, cell, mode.x)
		return
	var part := Vector2i(cell.x >> 6, cell.y >> 6) - Vector2i(one["at"])
	var kind: String = one["kind"]
	var n := wide(kind)
	if part.x < 0 or part.y < 0 or part.x >= n or part.y >= n:
		return
	var form := shape(kind, part)
	var x := cell.x & 63
	var y := cell.y & 63
	var m: int = form["mask"][y * 64 + x]
	if m == 0 or kind == "hoop" and mode.x == 2 and m != 1 or kind == "hoop" and mode.x == 1 and m == 3:
		return
	var i := y * 65 + x
	var k: Dictionary = KIND[kind]
	var u := part.x * 64 + x
	var w := part.y * 64 + y
	var a: PackedVector3Array = form["a"]
	var side := "a"
	var rail := kind == "minor" and maxi(u, w) >= int(k["end"])
	if kind != "hoop" and (maxf(maxf(a[i].x, a[i + 1].x), maxf(a[i + 65].x, a[i + 66].x)) <= 0.02 or maxi(u, w) >= int(k["end"]) and form["b"][i + 66].x > 0.0):
		a = form["b"]
		side = "b"
	if m == 2 and mode.x == 2:
		return
	var name := "%s:%s:%d" % [kind, side, mode.x if side == "a" else mode.y]
	if side == "a" and rail:
		name = "minor:rail"
	var p := PackedVector2Array([Vector2(cell), Vector2(cell.x + 1, cell.y), Vector2(cell.x + 1, cell.y + 1), Vector2(cell.x, cell.y + 1)])
	var q := PackedVector3Array([a[i], a[i + 1], a[i + 66], a[i + 65]])
	if side == "b":                     # 가운데 문의 옆을 반듯하게 잘라요
		var g: float = k["gate"]
		if minf(q[0].y, minf(q[1].y, minf(q[2].y, q[3].y))) < g and maxf(q[0].y, maxf(q[1].y, maxf(q[2].y, q[3].y))) > -g:
			var cut := _clip(p, q, 1, g, 999.0) if q[0].y + q[2].y > 0.0 else _clip(p, q, 1, -999.0, -g)
			p = cut[0]
			q = cut[1]
			if p.size() < 3:
				return
	var grad := Vector2(a[i + 1].x + a[i + 66].x - a[i].x - a[i + 65].x, a[i + 65].x + a[i + 66].x - a[i].x - a[i + 1].x).normalized()
	var toward := grad.x + grad.y >= 0.0         # 바깥으로 갈수록 보는 사람에게 가까운지
	var bands: Array = BANDS[name]
	var team := _team(one)
	var ink := Color(team[2])
	var glow := Color(team[3])
	var lo := minf(q[0].x, minf(q[1].x, q[2].x))
	var hi := maxf(q[0].x, maxf(q[1].x, q[2].x))
	for e in q:
		lo = minf(lo, e.x)
		hi = maxf(hi, e.x)
	var flat := mode.x == 2 if side == "a" else mode.y == 2
	_near = kind == "hoop" and mode.x == 1
	# 끝이나 통로 옆의 드러난 벽
	if side == "a" and name != "minor:rail" and not (kind == "hoop" and mode.x == 0):
		_ends(v, form, kind, bands, cell, x, y, m, p, q)
	for j in bands.size():
		var b: Array = bands[j if toward else bands.size() - 1 - j]
		match String(b[0]):
			"seat":
				if hi > b[1] and lo < b[2]:
					_seats(v, p, q, b, ink, glow, grad, toward, flat)
			"floor", "roof", "grass", "shell":
				if hi > b[1] and lo < b[2]:
					_plane(v, p, q, b, ink, glow, cell)
			"wall":
				if not toward and hi > b[1] and lo <= b[1]:
					_wall(v, p, q, b[1], b[2], b[3], b[4], -grad, ink, glow)
			"face":
				if toward and hi > b[1] and lo <= b[1]:
					_wall(v, p, q, b[1], b[2], b[3], b[4], grad, ink, glow)


## 모서리의 높이. 농구장에서 보는 사람 쪽은 낮게 지어 안이 보여요
static func _z(q: Vector3, b: Array) -> float:
	var z := lerpf(b[3], b[4], clampf((q.x - b[1]) / maxf(b[2] - b[1], 0.001), 0.0, 1.0))
	if b[0] == "shell":
		return b[3] + DOME * (1.0 - pow(clampf((q.x + 11.0) / 43.0, 0.0, 1.0), 2.0))
	return z * lerpf(1.0, 0.3, q.z) if _near else z


static var _near := false              # 농구장 안을 그리는 중 (앞쪽을 낮춰요)


## 다각형에서 어느 값(which: 0 = t, 1 = s)이 a와 b 사이인 부분만
static func _clip(p: PackedVector2Array, q: PackedVector3Array, which: int, a: float, b: float) -> Array:
	for pass_no in 2:
		var edge := a if pass_no == 0 else b
		var way := 1.0 if pass_no == 0 else -1.0
		var inside := true
		for e in q:
			if (e[which] - edge) * way < 0.0:
				inside = false
				break
		if inside:
			continue
		var p2 := PackedVector2Array()
		var q2 := PackedVector3Array()
		var n := p.size()
		for i in n:
			var j := (i + 1) % n
			var da := (q[i][which] - edge) * way
			var db := (q[j][which] - edge) * way
			if da >= 0.0:
				p2.append(p[i])
				q2.append(q[i])
			if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
				var k := da / (da - db)
				p2.append(p[i].lerp(p[j], k))
				q2.append(q[i].lerp(q[j], k))
		p = p2
		q = q2
		if p.size() < 3:
			break
	return [p, q]


## t = c인 선이 이 칸을 지나는 토막 [p0, p1, q0, q1]. 화면에서 왼쪽 끝이 먼저예요
static func _cross(p: PackedVector2Array, q: PackedVector3Array, c: float) -> Array:
	var out: Array = []
	var n := p.size()
	for i in n:
		var j := (i + 1) % n
		var da := q[i].x - c
		var db := q[j].x - c
		if (da < 0.0) != (db < 0.0):
			var k := da / (da - db)
			out.append([p[i].lerp(p[j], k), q[i].lerp(q[j], k)])
	if out.size() < 2:
		return []
	if out[0][0].x - out[0][0].y > out[1][0].x - out[1][0].y:
		return [out[1][0], out[0][0], out[1][1], out[0][1]]
	return [out[0][0], out[1][0], out[0][1], out[1][1]]


static func _plane(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, b: Array, ink: Color, glow: Color, cell: Vector2i) -> void:
	var cut := _clip(p, q, 0, b[1], b[2])
	var p2: PackedVector2Array = cut[0]
	var q2: PackedVector3Array = cut[1]
	if p2.size() < 3:
		return
	var h := Region._hash(cell.x, cell.y)
	var col := STONE.darkened(0.02 * (h % 4))
	match String(b[0]):
		"roof":
			col = Color("d9dbd8").darkened(0.015 * (h % 3))
		"shell":
			col = Color("c9ced0").lerp(ink, 0.12)
		"grass":
			col = Color("55713a").lerp(Color("6d8248"), 0.12 * (h % 5)).darkened(0.12 if b[3] > b[4] else 0.0)
	if v.world.season == 3:
		col = col.lerp(Color("eef3f8"), 0.55 + 0.4 * v._snowed)
	var top := PackedVector2Array()
	for i in p2.size():
		top.append(v._iso_t(p2[i].x, p2[i].y) - Vector2(0, _z(q2[i], b)))
	v._m.poly(top, col)
	if b[0] == "roof":                  # 지붕판의 이음매와 앞쪽의 띠
		for c: float in [b[1] + 0.02, (b[1] + b[2]) * 0.5]:
			_stripe(v, p2, q2, c, b, col.darkened(0.2), 1.5)
		_seams(v, p2, q2, 6.0, b, col.darkened(0.13))
	elif b[0] == "shell":
		for i in 9:
			_stripe(v, p2, q2, -10.0 + i * 5.0, b, col.darkened(0.12 if i % 2 else 0.2), 1.4)
		_seams(v, p2, q2, 5.0, b, col.darkened(0.1))
		_ring(v, p2, q2, 27.0, 29.5, b, glow.darkened(0.08))
		_ring(v, p2, q2, 20.0, 24.0, b, Color("41525c"))      # 하늘빛이 드는 창
	elif b[0] == "floor" and b[2] - b[1] > 1.5:
		_stripe(v, p2, q2, b[2] - 0.08, b, col.darkened(0.35), 2.0)


static func _ring(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, a: float, c: float, b: Array, col: Color) -> void:
	var cut := _clip(p, q, 0, a, c)
	if cut[0].size() < 3:
		return
	var top := PackedVector2Array()
	for i in cut[0].size():
		top.append(v._iso_t(cut[0][i].x, cut[0][i].y) - Vector2(0, _z(cut[1][i], b)))
	v._m.poly(top, col)


static func _stripe(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, c: float, b: Array, col: Color, w: float) -> void:
	var e := _cross(p, q, c)
	if not e.is_empty():
		v._m.line(v._iso_t(e[0].x, e[0].y) - Vector2(0, _z(e[2], b)), v._iso_t(e[1].x, e[1].y) - Vector2(0, _z(e[3], b)), col, w)


## 난간과 직각으로 난 이음매 (s가 step의 배수인 곳)
static func _seams(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, step: float, b: Array, col: Color) -> void:
	var lo := INF
	var hi := -INF
	for e in q:
		lo = minf(lo, e.y)
		hi = maxf(hi, e.y)
	if hi - lo > 4.0 or floorf(lo / step) == floorf(hi / step):
		return
	var c := floorf(hi / step) * step
	var out: Array = []
	for i in p.size():
		var j := (i + 1) % p.size()
		var da := q[i].y - c
		var db := q[j].y - c
		if (da < 0.0) != (db < 0.0):
			var k := da / (da - db)
			var at := p[i].lerp(p[j], k)
			out.append(v._iso_t(at.x, at.y) - Vector2(0, _z(q[i].lerp(q[j], k), b)))
	if out.size() == 2:
		v._m.line(out[0], out[1], col, 1.2)


const PITCH := 13.0                    # 계단 통로 사이의 거리


## 의자 줄. 한 줄이 한 칸이고, 의자 하나가 반 칸이에요
static func _seats(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, b: Array, ink: Color, glow: Color, grad: Vector2, toward: bool, flat: bool) -> void:
	var cut := _clip(p, q, 0, b[1], b[2])
	var p2: PackedVector2Array = cut[0]
	var q2: PackedVector3Array = cut[1]
	if p2.size() < 3:
		return
	var top := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for i in p2.size():
		top.append(v._iso_t(p2[i].x, p2[i].y) - Vector2(0, _z(q2[i], b)))
		lo = minf(lo, q2[i].x)
		hi = maxf(hi, q2[i].x)
	var snow: bool = v.world.season == 3 and b[1] < 1.0 and not _near
	var base := STONE.darkened(0.16)
	v._m.poly(top, base.lerp(Color("eef3f8"), 0.6) if snow else base)
	var block := floori(q2[0].y / PITCH)
	var col := ink.lightened(0.1) if posmod(block, 5) != 2 else glow.darkened(0.12)
	col = col.lerp(Color("8f8c82"), 0.2)
	var first := floori(lo)
	var last := ceili(hi)
	for r in range(first, last + 1):
		var row := r if toward else last + first - r      # 먼 줄부터
		var e := _cross(p2, q2, row + 0.62)
		if e.is_empty() or row + 0.62 < b[1] or row + 0.62 > b[2]:
			continue
		var a0 := v._iso_t(e[0].x, e[0].y) - Vector2(0, _z(e[2], b))
		var a1 := v._iso_t(e[1].x, e[1].y) - Vector2(0, _z(e[3], b))
		var s0: float = e[2].y
		var s1: float = e[3].y
		var long: float = e[0].distance_to(e[1])
		if absf(s1 - s0) > long * 2.0 + 0.5:
			s1 = s0 + long                   # 직선과 모서리가 만나는 칸
		# 한 줄이 솟은 단의 앞면
		var rise := 5.0 if flat else 7.0
		v._m.poly(PackedVector2Array([a0, a1, a1 + Vector2(0, rise), a0 + Vector2(0, rise)]), base.darkened(0.2 if not toward else 0.34))
		var tone := col.darkened(0.03 * posmod(row * 7 + block, 3))
		var fwd := Vector2((-grad.x + grad.y) * 32.0, (-grad.x - grad.y) * 16.0) * 0.4      # 의자 앞쪽 (경기장 쪽)
		var from := minf(s0, s1)
		var to := maxf(s0, s1)
		if to - from < 0.02:
			continue
		var tall := 4.0 if flat else 11.0
		var i0 := floori(from * 2.0)
		var i1 := ceili(to * 2.0)
		for i in range(i0, i1):
			var c0 := maxf(from, i * 0.5 + 0.05)
			var c1 := minf(to, i * 0.5 + 0.45)
			if c1 - c0 < 0.03:
				continue
			if fposmod(i * 0.5, PITCH) < 1.4:
				if fposmod(i * 0.5, PITCH) < 0.9:      # 계단 통로
					var g0 := a0.lerp(a1, (c0 - s0) / (s1 - s0))
					var g1 := a0.lerp(a1, (c1 - s0) / (s1 - s0))
					v._m.poly(PackedVector2Array([g0 + fwd, g1 + fwd, g1, g0]), Color("e4dfc8") if row % 2 else STONE)
				continue
			var wear := Region._hash(i + 4096, row * 31 + 7) % 41
			if wear == 0:
				continue                    # 뜯겨 나간 의자
			var paint := tone.lerp(Color("6d6a60"), 0.35) if wear < 5 else tone
			var h0 := a0.lerp(a1, (c0 - s0) / (s1 - s0)) - Vector2(0, 2)
			var h1 := a0.lerp(a1, (c1 - s0) / (s1 - s0)) - Vector2(0, 2)
			var up := Vector2(0, -tall)
			if toward:
				v._m.poly(PackedVector2Array([h0 + fwd, h1 + fwd, h1, h0]), paint.lightened(0.1))
				v._m.poly(PackedVector2Array([h0 + up, h1 + up, h1, h0]), paint.darkened(0.24))
			else:
				v._m.poly(PackedVector2Array([h0 + up, h1 + up, h1, h0]), paint.darkened(0.12))
				v._m.poly(PackedVector2Array([h0, h1, h1 + fwd, h0 + fwd]), paint.lightened(0.12) if wear > 7 else paint)


## 벽 한 토막. n = 벽이 보는 쪽
static func _wall(v: IsoView, p: PackedVector2Array, q: PackedVector3Array, c: float, style: String, z0: float, z1: float, n: Vector2, ink: Color, glow: Color) -> void:
	var e := _cross(p, q, c)
	if e.is_empty():
		return
	var a := v._iso_t(e[0].x, e[0].y)
	var d := v._iso_t(e[1].x, e[1].y)
	var k0 := lerpf(1.0, 0.3, e[2].z) if _near else 1.0
	var k1 := lerpf(1.0, 0.3, e[3].z) if _near else 1.0
	var shade := 0.14 + 0.26 * clampf(n.x, 0.0, 1.0)
	var quad := func(x0: float, x1: float, h0: float, h1: float, col: Color) -> void:
		var l := a.lerp(d, x0)
		var r := a.lerp(d, x1)
		var kl := lerpf(k0, k1, x0)
		var kr := lerpf(k0, k1, x1)
		v._m.poly(PackedVector2Array([l - Vector2(0, h1 * kl), r - Vector2(0, h1 * kr), r - Vector2(0, h0 * kr), l - Vector2(0, h0 * kl)]), col.darkened(shade))
	var s0: float = e[2].y
	var s1: float = e[3].y
	var long: float = e[0].distance_to(e[1])
	if absf(s1 - s0) > long * 2.0 + 0.5:
		s1 = s0 + long
	match style:
		"pad":
			quad.call(0.0, 1.0, z0, z1, ink.lightened(0.04))
			quad.call(0.0, 1.0, z1 - 4.0, z1, glow)
		"plain":
			quad.call(0.0, 1.0, z0, z1, STONE.darkened(0.12))
		"stub":
			quad.call(0.0, 1.0, z0, z1, STONE.darkened(0.2))
		"lip":
			quad.call(0.0, 1.0, z0, z1, ink.lightened(0.06))
			quad.call(0.0, 1.0, z1 - 3.0, z1, Color("e8e8e2"))
			_each(s0, s1, 6.0, 0.3, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 - 64.0, z0, Color("8f9698")))      # 지붕을 받치는 기둥
		"suite", "booth":
			quad.call(0.0, 1.0, z0, z1, Color("ccc8bc"))
			var tall := z1 - z0
			var rows := 2 if style == "suite" else 1
			for r in rows:
				var b0 := z0 + tall * (r + 0.16) / rows
				var b1 := z0 + tall * (r + 0.84) / rows
				_each(s0, s1, 3.0, 2.7, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, b0, b1, Color("20303a").lerp(Color("5a7480"), 0.12 * posmod(i * 5 + r * 3, 5)))
					quad.call(x0, x1, b1 - 4.0, b1, Color("7d98a4")))
		"ribbon":                       # 꺼진 띠 전광판
			quad.call(0.0, 1.0, z0, z1, Color("16181c"))
			_each(s0, s1, 9.0, 6.0, func(x0: float, x1: float, i: int) -> void:
				quad.call(x0, x1, z0 + 5.0, z1 - 5.0, (glow if i % 2 else ink.lightened(0.25)).darkened(0.45)))
		"arcade": _arcade(quad, s0, s1, z1, ink)
		"curtain": _curtain(quad, s0, s1, z0, z1, ink, glow)
		"crown":
			quad.call(0.0, 1.0, z0, z1, ink)
			quad.call(0.0, 1.0, z0, z0 + 5.0, glow)
			quad.call(0.0, 1.0, z1 - 4.0, z1, Color("e4e6e4"))


## s0에서 s1까지를 step마다 끊어, 앞쪽 wide만큼을 그려요. draw(시작, 끝, 몇 번째) — 시작과 끝은 이 토막 안에서 0 ~ 1
static func _each(s0: float, s1: float, step: float, wide_s: float, draw: Callable) -> void:
	if absf(s1 - s0) < 0.001:
		return
	var lo := minf(s0, s1)
	var hi := maxf(s0, s1)
	for i in range(floori(lo / step), ceili(hi / step)):
		var a := maxf(lo, i * step)
		var b := minf(hi, i * step + wide_s)
		if b - a > 0.004:
			var x0 := (a - s0) / (s1 - s0)
			var x1 := (b - s0) / (s1 - s0)
			draw.call(minf(x0, x1), maxf(x0, x1), i)


## 벽돌 아치가 늘어선 바깥벽 (야구장)
static func _arcade(quad: Callable, s0: float, s1: float, top: float, ink: Color) -> void:
	quad.call(0.0, 1.0, 0.0, top, BRICK)
	for i in 14:                        # 벽돌 줄
		quad.call(0.0, 1.0, 9.0 * i + 1.0, 9.0 * i + 2.0, BRICK.darkened(0.16))
	quad.call(0.0, 1.0, 0.0, 9.0, Color("8d8a80"))
	_each(s0, s1, 0.34, 0.34, func(x0: float, x1: float, i: int) -> void:
		var at := (i + 0.5) * 0.34
		var bay := fposmod(at, 6.0) - 3.0
		if absf(bay) < 2.0:              # 아치로 뚫린 자리와 둘레의 돌
			var arch := sqrt(maxf(0.0, 1.0 - bay * bay / 4.0))
			var big := sqrt(maxf(0.0, 1.0 - bay * bay / 5.3))
			quad.call(x0, x1, 9.0, 60.0 + 34.0 * big, Color("d2c6ac"))
			quad.call(x0, x1, 9.0, 54.0 + 32.0 * arch, Color("1c1f22"))
			quad.call(x0, x1, 9.0, 30.0, Color("2c2f30"))
			if posmod(i, 2) == 0:
				quad.call(x0, x0 + (x1 - x0) * 0.35, 9.0, 52.0 + 32.0 * arch, Color("4b5053"))      # 쇠창살
		elif absf(bay) > 2.62:           # 기둥
			quad.call(x0, x1, 9.0, top - 22.0, BRICK.lightened(0.09)))
	quad.call(0.0, 1.0, top - 24.0, top - 19.0, Color("d8ccb2"))
	quad.call(0.0, 1.0, top - 19.0, top - 7.0, ink)
	quad.call(0.0, 1.0, top - 7.0, top, Color("e0d6be"))


## 유리벽과 비스듬한 쇠살 (농구장)
static func _curtain(quad: Callable, s0: float, s1: float, z0: float, z1: float, ink: Color, glow: Color) -> void:
	quad.call(0.0, 1.0, z0, z1, Color("33505e"))
	var tall := (z1 - z0) / 7.0
	_each(s0, s1, 1.0, 0.94, func(x0: float, x1: float, i: int) -> void:
		for r in 7:
			var h := posmod(i * 7 + r * 13 + (i * r) % 5, 9)
			quad.call(x0, x1, z0 + tall * r + 2.0, z0 + tall * (r + 1) - 1.0, Color("2b4654").lerp(Color("8fb2be"), 0.08 * r + 0.035 * h)))
	for r in range(1, 7):
		quad.call(0.0, 1.0, z0 + tall * r - 2.0, z0 + tall * r + 2.0, Color("d4d8d6"))
	_each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:      # 엇갈려 오르는 굵은 살
		var k := fposmod(i * 0.25, 12.0) / 12.0
		for way: float in [k, 1.0 - k]:
			var h := z0 + (z1 - z0) * way
			quad.call(x0, x1, maxf(z0, h - 9.0), minf(z1, h + 9.0), Color("e6e8e4")))
	quad.call(0.0, 1.0, z0, z0 + 14.0, Color("8a8c88"))
	_each(s0, s1, 200.0, 2.0, func(x0: float, x1: float, _i: int) -> void: _door(quad, x0, x1, glow))
	_each(s0 + 2.0, s1 + 2.0, 200.0, 2.0, func(x0: float, x1: float, _i: int) -> void: _door(quad, x0, x1, glow))


## 네 방향의 유리 정문 (s가 0이나 200인 곳)
static func _door(quad: Callable, x0: float, x1: float, glow: Color) -> void:
	quad.call(x0, x1, 0.0, 96.0, Color("1b2328"))
	quad.call(x0, x1, 88.0, 100.0, glow)


## 통로 옆과 관중석 끝의 드러난 벽: 옆 칸이 비었으면 이 칸의 오른쪽(+x)이나 아래(+y) 모서리에 세워요
static func _ends(v: IsoView, form: Dictionary, kind: String, bands: Array, cell: Vector2i, x: int, y: int, m: int, p: PackedVector2Array, q: PackedVector3Array) -> void:
	if m != 1 or p.size() != 4:
		return
	var mask: PackedByteArray = form["mask"]
	for side in 2:
		if side == 0 and (x == 63 or mask[y * 64 + x + 1] == 1) or side == 1 and (y == 63 or mask[(y + 1) * 64 + x] == 1):
			continue
		var i := 1 if side == 0 else 3
		if absf(q[i].x - q[2].x) < 0.5:
			continue                    # 난간과 나란한 쪽은 따로 그려요
		var z := [0.0, 0.0]
		for b: Array in bands:
			if b[0] in ["seat", "floor"]:
				for j in 2:
					var e := q[i] if j == 0 else q[2]
					var o := q[2] if j == 0 else q[i]
					var t := clampf(e.x, minf(e.x, o.x) + 0.02, maxf(e.x, o.x) - 0.02)
					if t >= b[1] and t <= b[2]:
						z[j] = maxf(z[j], _z(Vector3(t, e.y, e.z), b))
		if z[0] <= 0.0 and z[1] <= 0.0:
			continue
		var a := v._iso_t(p[i].x, p[i].y)
		var c := v._iso_t(p[2].x, p[2].y)
		v._m.poly(PackedVector2Array([a - Vector2(0, z[0]), c - Vector2(0, z[1]), c, a]), STONE.darkened(0.46 if side == 0 else 0.3))
		v._m.line(a - Vector2(0, z[0]), c - Vector2(0, z[1]), STONE.lightened(0.15), 2.0)


# ---------------------------------------------------------------- 그리기: 바닥

## 경기장 안팎의 땅 한 칸. 직접 그렸으면 true
static func ground(v: IsoView, x: int, y: int, tile: String, one: Dictionary) -> bool:
	if one["kind"] == "alley" or not Art.ready():
		return false
	var kind: String = one["kind"]
	var part := Vector2i(x >> 6, y >> 6) - Vector2i(one["at"])
	var form := shape(kind, part)
	var i := (y & 63) * 65 + (x & 63)
	var m: int = form["mask"][(y & 63) * 64 + (x & 63)]
	var p := PackedVector2Array([Vector2(x, y), Vector2(x + 1, y), Vector2(x + 1, y + 1), Vector2(x, y + 1)])
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	var near := Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16)
	var u := x - int(one["at"].x) * 64
	var w := y - int(one["at"].y) * 64
	if kind == "hoop":
		var t: float = form["a"][i].x
		if m == 0 or maxf(t, maxf(form["a"][i + 1].x, maxf(form["a"][i + 65].x, form["a"][i + 66].x))) > float(KIND[kind]["deck"]) - 0.01:
			return false                 # 외벽이 지나는 칸은 바깥 땅이 보여요
		if t < -0.5 and m == 3:
			v._m.tiled(Art.at("floor_wood"), pts, near, Color("e6bf84") if absf(u + 0.5 - 62.0) < 14.0 and absf(w + 0.5 - 60.0) < 7.5 else Color(_team(one)[2]).lerp(Color("c8b8a0"), 0.3))
		else:
			v._m.tiled(Art.at("floor_tile"), pts, near, Color("b9b6ae") if (u / 4 + w / 4) % 2 else Color("aeaba4"))
		return true
	var rim: float = maxf(form["b"][i].x, form["b"][i + 66].x)
	if m >= 1 and (maxf(form["a"][i].x, form["a"][i + 66].x) > 0.0 or rim < float(KIND[kind]["rim"]) and absf(form["b"][i].y) > float(KIND[kind]["gate"]) + 1.5):
		v._m.tiled(Art.at("floor_bare"), pts, near, Color("9c9a92"))
		return true
	if not _on_field(form, (y & 63) * 64 + (x & 63)):
		# 문 앞의 광장: 담장과 나란한 띠로 깔았어요
		var ring: float = form["b"][i].x
		if tile != "." or form["a"][i].x > 0.0 or ring > (54.0 if kind == "ball" else 26.0) or absf(form["b"][i].y) > (66.0 if kind == "ball" else 40.0) or maxi(u, w) > wide(kind) * 64 - 27:
			return false
		var clay := Color("d8c8b4") if posmod(floori(ring / 5.0), 2) else Color("b8a394")
		if posmod(floori(form["b"][i].y / 9.0), 4) == 0:
			clay = clay.lerp(Color(_team(one)[2]), 0.28)
		v._m.tiled(Art.at("walk"), pts, from, clay)
		if v.world.season == 3:
			v._m.tiled(Art.at("slush"), pts, from, Color.WHITE)
		return true
	# 잔디: 깎은 줄무늬가 아직 희미하게 남아 있어요
	var k: Dictionary = KIND[kind]
	var tone := Color("a8c07c") if ((u + w) / 7) % 2 else Color("c0d494")
	tone = tone.lerp(Color("cfc58c"), 0.16 * (1.0 + sin(u * 0.21 + w * 0.13) * sin(w * 0.17)))
	if v.world.season == 2:
		tone *= Color(1.0, 0.88, 0.7)
	v._m.tiled(Art.at("grass"), pts, from, tone)
	var q := PackedVector3Array()
	var hit := false
	for e in p:
		var c := Vector2(e.x - int(one["at"].x) * 64, e.y - int(one["at"].y) * 64)
		var j := i + (1 if q.size() in [1, 2] else 0) + (65 if q.size() in [2, 3] else 0)
		var d := _dirt(k, c, form["a"][j].x, form["b"][j].x)
		hit = hit or d < 0.0
		q.append(Vector3(d, 0, 0))
	if hit:
		var cut := _clip(p, q, 0, -999.0, 0.0)
		var top := PackedVector2Array()
		for e: Vector2 in cut[0]:
			top.append(v._iso_t(e.x, e.y))
		if top.size() >= 3:
			_tile_poly(v, Art.at("sand"), pts[0], top, from, Color("d29a72"))
	if v.world.season == 3:
		v._m.tiled(Art.at("snow"), pts, from, Color.WHITE)
	return true


## 여러 모의 다각형에 무늬를 입혀요. from = at이 놓일 그림 속 자리
static func _tile_poly(v: IsoView, e: Array, at: Vector2, p: PackedVector2Array, from: Vector2, col: Color) -> void:
	v._m.pad()
	var o: Vector2 = e[0] + from * e[4]
	for i in range(2, p.size()):
		for j: int in [0, i - 1, i]:
			v._m.pts.append(p[j])
			v._m.uvs.append(o + (p[j] - at) * e[4])
			v._m.cols.append(col)


## 흙바닥이면 음수: 담장 앞의 띠, 내야, 홈, 마운드
static func _dirt(k: Dictionary, p: Vector2, a: float, b: float) -> float:
	var h: float = k["home"]
	var base: float = k["base"]
	var c := p - Vector2(h, h)
	var out := minf(-a - 3.6, -b - 4.4)                                  # 담장 앞
	out = minf(out, c.length() - 4.2)                                    # 홈
	var mound := Vector2.ONE * (base * 0.755 * sqrt(0.5))
	out = minf(out, c.distance_to(mound) - 2.7)
	var skin := maxf(c.distance_to(mound) - 28.0, maxf(-c.x - 1.4, -c.y - 1.4))      # 내야의 둥근 흙
	var g := (c - Vector2.ONE * (base * 0.5)).abs() - Vector2.ONE * (base * 0.5 - 2.2)
	var lawn := maxf(g.x, g.y)                                           # 그 안의 네모난 잔디
	lawn = maxf(lawn, minf(3.9 - c.distance_to(Vector2(base, 0)), INF))
	lawn = maxf(lawn, 3.9 - c.distance_to(Vector2(0, base)))
	lawn = maxf(lawn, 3.9 - c.distance_to(Vector2(base, base)))
	return minf(out, maxf(skin, -lawn))


## 땅 한 덩어리(16×16칸) 위의 하얀 줄. 이웃 칸을 다 칠한 뒤에 그어요
static func paint(v: IsoView, key: Vector2i) -> void:
	var c0 := key * IsoView.CHUNK
	var one: Dictionary = v.world.plan.venues.get(Vector2i(c0.x >> 6, c0.y >> 6), {}) if v.world.plan != null and not v.world.test_map else {}
	if one.is_empty() or not KIND.has(one["kind"]) or v.world.season == 3 and one["kind"] != "hoop":
		return
	var o := Vector2(one["at"]) * 64.0
	var box := Rect2(Vector2(c0) - o, Vector2.ONE * IsoView.CHUNK)
	for e: Array in _lines(one):
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var n := maxi(1, ceili(a.distance_to(b) / 2.0))
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			if box.has_point((p + q) * 0.5):
				var side := (q - p).normalized().orthogonal() * float(e[2]) * 0.5
				var on := func(w: Vector2) -> Vector2: return v._iso_t(w.x + o.x, w.y + o.y)
				v._m.poly(PackedVector2Array([on.call(p + side), on.call(q + side), on.call(q - side), on.call(p - side)]), Color(e[3], e[3].a * (0.7 + 0.3 * float(Region._hash(int(p.x * 3), int(p.y * 5)) % 4) / 3.0)))


static var _drawn := {}                # 종류와 색 → 줄들 [시작, 끝, 굵기, 색]


static func _lines(one: Dictionary) -> Array:
	var name: String = one["kind"] + (one["name"] if one["kind"] == "hoop" else "")
	if _drawn.has(name):
		return _drawn[name]
	var out: Array = []
	var loop := func(list: Array, w: float, col: Color) -> void:
		for i in list.size() - 1:
			out.append([list[i], list[i + 1], w, col])
	var arc := func(c: Vector2, r: float, a0: float, a1: float) -> Array:
		var way: Array = []
		var n := maxi(8, ceili(r * absf(a1 - a0) / 0.7))
		for i in n + 1:
			way.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
		return way
	if one["kind"] == "hoop":
		var m: Vector2 = KIND["hoop"]["mid"]
		var ink := Color(_team(one)[2])
		var L := Vector2(14.3, 7.6)
		for s: float in [-1.0, 1.0]:
			# 페인트 존은 팀 색으로
			out.append([m + Vector2(s * L.x, 0), m + Vector2(s * (L.x - 5.8), 0), 4.9, Color(ink, 0.92)])
			loop.call([m + Vector2(s * L.x, -2.45), m + Vector2(s * (L.x - 5.8), -2.45), m + Vector2(s * (L.x - 5.8), 2.45), m + Vector2(s * L.x, 2.45)], 0.09, Color.WHITE)
			loop.call(arc.call(m + Vector2(s * (L.x - 5.8), 0), 1.8, 0.0, TAU), 0.09, Color.WHITE)
			var hoop := m + Vector2(s * (L.x - 1.6), 0)
			var half := acos(6.7 / 7.24)
			loop.call([m + Vector2(s * L.x, -6.7), hoop + Vector2(-s * 7.24 * sin(half), -6.7)], 0.09, Color.WHITE)
			loop.call([m + Vector2(s * L.x, 6.7), hoop + Vector2(-s * 7.24 * sin(half), 6.7)], 0.09, Color.WHITE)
			var a0 := PI * 0.5 - half if s < 0.0 else PI * 0.5 + half
			loop.call(arc.call(hoop, 7.24, -a0 if s < 0.0 else a0, a0 if s < 0.0 else TAU - a0), 0.09, Color.WHITE)
		loop.call(arc.call(m, 1.8, 0.0, TAU), 0.09, Color.WHITE)
		loop.call(arc.call(m, 0.75, 0.0, TAU), 1.5, Color(ink, 0.92))
		loop.call([m + Vector2(0, -L.y), m + Vector2(0, L.y)], 0.09, Color.WHITE)
		loop.call([m - L, m + Vector2(L.x, -L.y), m + L, m + Vector2(-L.x, L.y), m - L], 0.12, Color.WHITE)
	else:
		var k: Dictionary = KIND[one["kind"]]
		var h := Vector2.ONE * float(k["home"])
		var base: float = k["base"]
		out.append([h + Vector2(1.4, 0), h + Vector2(k["foul"], 0), 0.16, LINE])
		out.append([h + Vector2(0, 1.4), h + Vector2(0, k["foul"]), 0.16, LINE])
		var turn := func(p: Vector2) -> Vector2: return h + p.rotated(PI * 0.25)      # 투수 쪽이 +x
		for s: float in [-1.0, 1.0]:                                      # 타석
			loop.call([Vector2(-0.95, s * 0.4), Vector2(0.95, s * 0.4), Vector2(0.95, s * 1.6), Vector2(-0.95, s * 1.6), Vector2(-0.95, s * 0.4)].map(turn), 0.11, LINE)
		loop.call([Vector2(-0.95, -0.65), Vector2(-3.0, -0.65), Vector2(-3.0, 0.65), Vector2(-0.95, 0.65)].map(turn), 0.11, LINE)
		out.append([turn.call(Vector2(-0.35, 0)), turn.call(Vector2(0.35, 0)), 0.6, Color("f6f4ec")])
		for p: Vector2 in [Vector2(base, 0.2), Vector2(0.2, base), Vector2(base, base)]:
			out.append([h + p - Vector2(0.35, 0), h + p + Vector2(0.35, 0), 0.7, Color("f6f4ec")])
		var mound: float = base * 0.755
		out.append([turn.call(Vector2(mound, -0.35)), turn.call(Vector2(mound, 0.35)), 0.2, Color("f6f4ec")])
	_drawn[name] = out
	return out


# ---------------------------------------------------------------- 가운데 문 위의 큰 간판

## 간판이 걸린 칸 (u와 v가 같아요)
static func board_cell(one: Dictionary) -> Vector2i:
	var o := Vector2i(one["at"]) * 64
	match String(one["kind"]):
		"ball": return o + Vector2i(131, 131)
		"minor": return o + Vector2i(93, 93)
	return o + Vector2i(101, 92)


## 보는 사람을 똑바로 향한 간판이라 그림을 안 기울여요. 내가 뒤에 있으면 비쳐 보여요
static func board(v: IsoView, one: Dictionary) -> void:
	var kind: String = one["kind"]
	var mode: Vector2i = v.venue_mode.get(one["at"], Vector2i.ZERO)
	if kind == "hoop" and mode.x != 0:
		return
	var c := board_cell(one)
	var at := v._iso_t(c.x + 0.5, c.y + 0.5)
	var team := _team(one)
	var ink := Color(team[2])
	var glow := Color(team[3])
	var big := {"ball": Vector2(520, 150), "minor": Vector2(300, 84), "hoop": Vector2(640, 104)}[kind] as Vector2
	var z := {"ball": 168.0, "minor": 104.0, "hoop": 250.0}[kind] as float
	var body := v._iso(v.player.position)
	var behind: bool = kind != "hoop" and v.player.level == 0 and absf(body.x - at.x) < big.x * 0.5 + 20.0 and body.y < at.y and body.y > at.y - z - big.y - 40.0
	var alpha := 0.3 if behind else 1.0
	var from := v._m.cols.size()
	var rect := func(x0: float, x1: float, z0: float, z1: float, col: Color) -> void:
		v._m.poly(PackedVector2Array([at + Vector2(x0, -z1), at + Vector2(x1, -z1), at + Vector2(x1, -z0), at + Vector2(x0, -z0)]), Color(col, col.a * alpha))
	var w := big.x * 0.5
	if kind != "hoop":
		var legs := 4 if kind == "ball" else 2
		for i in legs:                  # 벽돌 기둥 사이로 드나들어요
			var x := lerpf(-w + 22.0, w - 22.0, float(i) / (legs - 1))
			rect.call(x - 20.0, x + 20.0, 0.0, z, BRICK.darkened(0.1))
			rect.call(x + 6.0, x + 20.0, 0.0, z, BRICK.darkened(0.26))
			for r in int(z / 18.0):
				rect.call(x - 20.0, x + 20.0, r * 18.0, r * 18.0 + 1.0, BRICK.darkened(0.34))
			rect.call(x - 24.0, x + 24.0, 0.0, 14.0, Color("a8a294"))
			rect.call(x - 24.0, x + 24.0, z - 10.0, z, Color("d8ccb2"))
	rect.call(-w - 8.0, w + 8.0, z - 6.0, z + big.y + 8.0, Color("d8ccb2") if kind != "hoop" else Color("e8eae6"))
	rect.call(-w, w, z, z + big.y, ink)
	rect.call(-w + 7.0, w - 7.0, z + 7.0, z + 9.0, glow)
	rect.call(-w + 7.0, w - 7.0, z + big.y - 9.0, z + big.y - 7.0, glow)
	var word := "vn_%s_%d" % [kind, TEAMS.keys().find(one["name"])]      # tools/art/ride.py가 써요
	if Art.has(word):
		var e := Art.at(word)
		var fit := minf((big.x - 50.0) / e[2].x, (big.y - 30.0) / e[2].y)
		v._m.sprite(e, at + Vector2(-e[2].x * fit * 0.5, -z - big.y * 0.5 - e[2].y * fit * 0.5) + e[3] * fit, Color(glow.lightened(0.35), alpha), fit)
	if kind == "ball":
		# 꼭대기의 큰 야구공
		var top := at + Vector2(0, -z - big.y - 44.0)
		v._m.circle(top, 48.0, Color(Color("d8ccb2"), alpha))
		v._m.circle(top, 43.0, Color(Color("f4f1e8"), alpha))
		for s: float in [-1.0, 1.0]:
			var was := Vector2.INF
			for i in 13:
				var a := lerpf(-0.95, 0.95, i / 12.0)
				var p := top + Vector2(s * (58.0 - cos(a) * 36.0), sin(a) * 40.0)
				if was != Vector2.INF:
					v._m.line(was, p, Color(Color("b8322a"), alpha), 2.0)
					v._m.line(p + Vector2(-s * 5, -2), p + Vector2(s * 4, 2), Color(Color("b8322a"), alpha), 1.4)
				was = p
	if not v._see_all() and not v.sight.cell_seen(c + Vector2i.ONE):
		v._dim_from(from, 1.0 - 0.7 * v._dusk())


## 화면 아래로 벗어나 있어도 솟은 데가 보이는 자리들 (iso_view.gd의 _find_talls): 16×16칸마다 가장 높은 곳
static func talls(world: WorldMap, sec: Sector) -> Array:
	var one: Dictionary = world.plan.venues.get(sec.key, {}) if world.plan != null else {}
	var out: Array = []
	if one.is_empty() or not KIND.has(one["kind"]):
		return out
	var form := shape(one["kind"], sec.key - one["at"])
	sec.venue = one
	sec.venue_mask = form["mask"]
	sec.busy_known = false
	var kind: String = one["kind"]
	for i in 16:
		var from := Vector2i((i % 4) * 16, (i / 4) * 16)
		var high := 0.0
		for y in range(from.y, from.y + 16, 3):
			for x in range(from.x, from.x + 16, 3):
				if form["mask"][y * 64 + x] == 0:
					continue
				var t: float = form["a"][y * 65 + x].x
				high = maxf(high, 520.0 if kind == "hoop" else (130.0 if t < 0.0 else (620.0 if kind == "ball" else 262.0)))
		var r := Rect2i(Vector2i(sec.ox, sec.oy) + from, Vector2i(16, 16))
		if r.has_point(board_cell(one)):
			high = maxf(high, 420.0)
		if high > 0.0:
			out.append([r, world.iso_t(r.position.x, r.end.y).x, world.iso_t(r.end.x, r.position.y).x, world.iso_t(r.position.x, r.position.y).y, high])
	return out
