class_name Leisure
extends RefCounted
## 골프장, 미니 골프장, 수족관, 캠핑장 (어느 도시에 있는지는 amenity.gd). 하는 일은 deeds.gd.
##   golf   아홉 홀 (3×3구역). 파인릿지는 숲속, 레드필드는 사막, 메이플턴은 반듯한 옛 코스, 글렌데일은 산자락, 포그헤이븐은 나무 없는 바닷가 모래밭
##   mini   바닷가의 샌디코브와 네온의 레드필드에만. 풍차와 화산과 해적선 사이로 공을 굴려요
##   aqua   그레이하버와 바다를 낀 두 도시, 놀이공원의 애쉬포드. 지붕과 앞마당의 큰 조형물이 저마다 달라요
##   camp   호수와 산과 숲의 도시와 마을. 돔, 줄 천막, 세모 오두막, 인디언 천막, 평상

const FAIR := 22                        # 바닥의 갈래: 줄지어 깎은 잔디
const GREEN := 23                       # 구멍이 있는 자리의 아주 짧은 잔디
const DUST := 24                        # 사막의 흙
const DECK := 25                        # 널빤지
const SIGNS := {
	"am_golf_4": "솔숲 컨트리클럽", "am_golf_5": "신기루 골프 클럽", "am_golf_8": "단풍 컨트리클럽", "am_golf_20": "골짜기 골프장", "am_golf_9": "안개 링크스", "am_range": "연습장", "am_golfshop": "골프 용품",
	"am_mini": "미니 골프", "am_putters": "채 빌리는 곳",
	"am_aqua_0": "그레이하버 수족관", "am_aqua_1": "꿈바다 수족관", "am_aqua_10": "조가비 수족관", "am_aqua_9": "안개만 해양관", "am_jelly": "해파리 방", "am_penguin": "펭귄 마을",
	"am_camp": "캠핑장", "am_campdesk": "관리소", "am_campwash": "샤워장",
}
const NOTES_GOLF: Array[String] = [
	"점수표\n\n1번 홀 4타, 2번 홀 5타, 3번 홀 3타.\n4번 홀은 달려서 지나감.\n5번 홀 칸에는 이름 넷 가운데 셋에 줄이 그어져 있다.",
	"클럽하우스 게시판\n\n회원 여러분께. 9번 홀 연못에서 손님을 보시면 공을 주우러 들어가지 마십시오.\n손님은 나오고 싶어 합니다.",
	"잔디 관리인의 수첩\n\n깎을 사람이 없으니 한 달이면 들이 된다.\n그래도 3번 그린만은 매일 깎았다. 왜 그랬는지는 모르겠다.",
]
const NOTES_MINI: Array[String] = [
	"빌린 채의 꼬리표\n\n보증금은 돌려 드립니다.\n\n아이 글씨: 풍차 홀은 날개가 멈춰서 이제 쉬워요.",
	"안내문\n\n공이 화산에 들어가면 다시 나옵니다. 사람이 들어가면 안 나옵니다.",
]
const NOTES_AQUA: Array[String] = [
	"사육사의 칠판\n\n전기가 나가면 산소는 네 시간.\n발전기 기름은 사흘.\n펭귄은 바다로 보냈다. 상어는 바다로 보낼 방법이 없었다.",
	"해설판에 덧쓴 글씨\n\n해파리에게는 뇌가 없습니다.\n그래서 걱정도 없습니다. 부럽습니다.",
	"견학 온 아이의 수첩\n\n큰 물고기가 유리 너머로 나를 봤다.\n내가 구경하는 줄 알았는데 구경당한 것 같다.",
]
const NOTES_CAMP: Array[String] = [
	"캠핑장 규칙\n\n밤 열 시부터는 조용히.\n음식은 매달아 두기.\n\n덧붙임: 이제 하루 종일 조용히. 음식보다 자기를 매달아 두기.",
	"방명록\n\n별이 정말 많아요. 또 올게요.\n\n마지막 줄: 또 왔어요. 이번에는 안 돌아가요.",
	"나무에 핀으로 꽂은 쪽지\n\n아빠는 물 뜨러 갔다. 불 꺼뜨리지 마.\n\n재는 차갑다. 며칠은 된 것 같다.",
]
## 두 가지 코스. 홀마다 [치는 자리, 꺾이는 자리들, 구멍]
const HOLES := [
	[[70, 50, 40, 60, 20, 84], [14, 98, 13, 128, 26, 150], [18, 164, 48, 178], [62, 182, 60, 152, 44, 126], [40, 108, 50, 84, 70, 70], [86, 80, 84, 120, 94, 150], [100, 166, 130, 179, 166, 176], [178, 162, 172, 130, 152, 108], [142, 94, 168, 74, 150, 54, 122, 50]],
	[[62, 48, 34, 52, 14, 72], [13, 86, 36, 106, 30, 130], [15, 142, 17, 176], [32, 181, 64, 170, 72, 142], [60, 126, 60, 96, 80, 68], [98, 62, 106, 92, 92, 124], [90, 142, 102, 176, 136, 180], [152, 181, 178, 160, 174, 124], [162, 112, 138, 98, 142, 66, 118, 48]],
]
const PONDS := [[[114, 108, 17, 20], [32, 118, 7, 9]], [[132, 142, 20, 13], [44, 152, 8, 8]]]


static func book(one: Dictionary) -> Dictionary:
	match String(one["kind"]):
		"golf": return _golf(one)
		"mini": return _mini(one)
		"aqua": return _aqua(one)
	return _camp(one)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(one["kind"]):
		"golf": _lay_golf(s, rng, one)
		"mini": _lay_mini(s, rng, one)
		"aqua": _lay_aqua(s, rng, one)
		"campsite": _lay_camp(s, rng, one)


## 풀밭으로 남은 칸에만 나무를 심어요. ring = 가장자리에서 이만큼은 빽빽하게
static func woods(s: Sector, rng: RandomNumberGenerator, one: Dictionary, ratio: float, ring := 0) -> void:
	var floor_of: PackedByteArray = Grand.sheet(one, s.key)["floor"]
	for y in 64:
		for x in 64:
			if not floor_of[y * 64 + x] in [Airport.GRASS, DUST]:
				continue
			var c := Vector2i(s.ox + x, s.oy + y)
			var p := Airport.local(one, c)
			var edge := mini(mini(p.x, p.y), mini(int(one["long"]) * 64 - p.x, int(one["deep"]) * 64 - p.y)) if ring > 0 else 99
			if rng.randf() < (0.2 if edge < ring else ratio) and p.y > 1 and not s.things.has(c) and s.tile_at(c) == ",":
				s.set_tile(c, "t")


## 줄마다의 네모로 둥근 자리를 깔아요
static func oval(f: Array, u: float, v: float, a: float, b: float, what: int) -> void:
	for y in range(int(v - b), int(v + b) + 1):
		var k := 1.0 - pow((y + 0.5 - v) / b, 2.0)
		if k > 0.0:
			var w := a * sqrt(k)
			f.append([Rect2i(roundi(u - w), y, maxi(1, roundi(w * 2.0)), 1), what])


# ---------------------------------------------------------------- 골프장 (192×192칸)

static func flip(one: Dictionary) -> bool:
	return int(one["look"]) in [4, 9]


static func course(one: Dictionary) -> int:
	return 1 if int(one["look"]) in [5, 20] else 0


## 홀 하나의 점들
static func hole(one: Dictionary, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var e: Array = HOLES[course(one)][n]
	for i in e.size() / 2:
		out.append(Vector2(192.0 - e[i * 2] if flip(one) else float(e[i * 2]), e[i * 2 + 1]))
	return out


## 뒤집힌 코스에서의 자리
static func _u(one: Dictionary, u: int, wide: int) -> int:
	return 192 - u - wide if flip(one) else u


static func _golf(one: Dictionary) -> Dictionary:
	var k := Amenity.dress(one)
	var mood := Amenity.mood(one)
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 192, 192), DUST if mood == "neon" else Airport.GRASS]], "marks": []}
	var f: Array = out["floors"]
	var b: Array = out["blocks"]
	# 연습장
	f.append([Rect2i(_u(one, 132, 54), 8, 54, 28), FAIR])
	f.append([Rect2i(_u(one, 126, 7), 7, 7, 30), Stations.PLATFORM])
	for n in 9:
		var p := hole(one, n)
		for i in p.size() - 1:
			var lo := {}
			var hi := {}
			var steps := int(p[i].distance_to(p[i + 1]) / 2.0) + 1
			for j in steps + 1:
				var c := p[i].lerp(p[i + 1], float(j) / steps)
				for y in range(int(c.y) - 6, int(c.y) + 7):
					var w := sqrt(maxf(0.0, 40.0 - pow(y + 0.5 - c.y, 2.0)))
					lo[y] = minf(lo.get(y, 999.0), c.x - w)
					hi[y] = maxf(hi.get(y, -1.0), c.x + w)
			for y: int in lo:
				if hi[y] > lo[y]:
					f.append([Rect2i(roundi(lo[y]), y, roundi(hi[y]) - roundi(lo[y]), 1), FAIR])
	if mood != "harbor":
		for e: Array in PONDS[course(one)]:
			oval(f, 192.0 - e[0] if flip(one) else float(e[0]), e[1], e[2] + 1.0, e[3] + 1.0, Schools.SAND if mood == "neon" else Airport.GRASS)
			oval(f, 192.0 - e[0] if flip(one) else float(e[0]), e[1], e[2], e[3], Harbor.WATER)
	for n in 9:
		var p := hole(one, n)
		var end := p[-1]
		var back := (p[-2] - end).normalized()
		for i in 4 if mood == "harbor" else 2:   # 구덩이 모래밭
			var at := end + back.rotated([0.9, -1.2, 2.2, -2.4][i]) * 8.0
			oval(f, at.x, at.y, 3.4 if mood != "harbor" else 2.3, 2.5 if mood != "harbor" else 2.3, Schools.SAND)
		if mood == "harbor":
			oval(f, p[1].x + 4.0, p[1].y, 2.2, 2.2, Schools.SAND)
			oval(f, p[1].x - 5.0, p[1].y + 3.0, 2.2, 2.2, Schools.SAND)
		oval(f, end.x, end.y, 5.6, 4.6, GREEN)
		f.append([Rect2i(int(p[0].x) - 3, int(p[0].y) - 2, 6, 4), GREEN])
	# 클럽하우스와 주차장
	f.append_array([[Rect2i(62, 0, 70, 11), Airport.LOT], [Rect2i(70, 11, 54, 25), Stations.PLAZA]])
	var main := Rect2i(74, 13, 46, 19)
	var body := {"r": main, "z": 160.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "e8dfca"}.merged(Schools.roof_of(k[0], 4), true)
	b.append(body)
	match mood:
		"campus": b.append(body.merged({"r": Rect2i(92, 16, 10, 10), "z": 300.0, "over": true, "roof": "spire", "rise": 130.0}, true))
		"neon": b.append(body.merged({"r": Rect2i(84, 16, 26, 13), "z": 260.0, "over": true}, true))
		"harbor": b.append(body.merged({"r": Rect2i(76, 15, 9, 9), "z": 330.0, "over": true, "roof": "dome", "rise": 60.0}, true))
		"garden": b.append(body.merged({"r": Rect2i(88, 16, 18, 13), "z": 210.0, "over": true, "roof": "dome", "rise": 70.0, "top": "glass"}, true))
		_: b.append(body.merged({"r": Rect2i(78, 15, 14, 14), "z": 230.0, "over": true}, true))
	b.append({"r": Rect2i(89, 7, 16, 6), "z": 126.0, "lift": 14.0, "roof": "flat", "rise": 0.0, "step": Vector2i(15, 5), "post": k[6], "stout": true, "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]})
	b.append({"r": Rect2i(_u(one, 125, 6), 6, 6, 32), "z": 128.0, "lift": 12.0, "roof": "flat", "rise": 0.0, "step": Vector2i(5, 6), "post": k[6], "top": "tin", "tint": k[7], "trim": k[6], "skin": "edge", "tone": [k[7], k[6]]})
	b.append({"r": Rect2i(_u(one, 50, 18), 14, 18, 11), "z": 118.0, "lift": 12.0, "roof": "flat", "rise": 0.0, "step": Vector2i(5, 9), "post": k[6], "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]})
	f.append_array([[main, Stations.MARBLE], [Rect2i(_u(one, 50, 24), 13, 24, 13), Stations.PLATFORM]])
	out["walls"].append_array([Rect2i(88, 14, 1, 17), Rect2i(105, 14, 1, 17), Rect2i(106, 22, 13, 1)])
	out["doors"].append_array([Rect2i(95, 13, 4, 1), Rect2i(95, 31, 4, 1), Rect2i(88, 20, 1, 3), Rect2i(105, 17, 1, 2), Rect2i(105, 26, 1, 2), Rect2i(74, 21, 1, 3), Rect2i(119, 25, 1, 3)])
	Amenity.word(out, "am_golf_%d" % one["look"], 97.0, 7.0, 128.0, 14.0, "24402e")
	Amenity.word(out, "am_golfshop", 81.0, 13.0, 128.0, 6.0, "24402e")
	Amenity.word(out, "am_range", _u(one, 125, 6) + 3.0, 6.0, 122.0, 5.0, "24402e")
	for i in 13:
		out["marks"].append([66.0 + i * 5.0, 7.5, 0.16, 6.0, Airport.WHITE])
	return out


static func _lay_golf(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var mood := Amenity.mood(one)
	for n in 9:
		var p := hole(one, n)
		Amenity.put(s, one, "golfflag", int(p[-1].x), int(p[-1].y))
		Amenity.put(s, one, "teemark", int(p[0].x) - 6, int(p[0].y) - 2)
		if n % 2 == 0:
			Amenity.put(s, one, "golfcart", int(p[1].x) + 7, int(p[1].y) - 1)
	for i in 5:
		Amenity.put(s, one, "drivemat", _u(one, 129, 3), 8 + i * 6)
	for u: int in [142, 156, 172]:
		Amenity.put(s, one, "yardsign", _u(one, u, 2), 21)
	for i in 3:
		Amenity.put(s, one, "golfcart", _u(one, 51 + i * 6, 4), 15)
	Amenity.put(s, one, "golfcart", _u(one, 54, 4), 20)
	# 안: 가운데 로비, 용품점, 식당과 갈아입는 곳
	Amenity.put(s, one, "frontdesk", 92, 24)
	Amenity.put(s, one, "trophycase", 97, 16)
	Amenity.put(s, one, "clubrack", 76, 15)
	Amenity.put(s, one, "clubrack", 82, 15)
	Amenity.put(s, one, "clothrack", 77, 19)
	Amenity.put(s, one, "showcase", 77, 27)
	Amenity.put(s, one, "clothrack", 83, 28)
	for e: Array in [[107, 24], [113, 24], [108, 28]]:
		Amenity.put(s, one, "foodtable", e[0], e[1])
	Amenity.put(s, one, "gearrack", 109, 15)
	Amenity.put(s, one, "pzbench", 72, 34)
	Amenity.put(s, one, "pzbench", 110, 34)
	if mood == "neon":
		Amenity.put(s, one, "fountain", 63, 14)
		for i in 26:
			Airport._put_as(s, one, "cactus", rng.randi_range(4, 186), rng.randi_range(40, 186), Vector2i.ONE)
	elif mood == "alpine":
		Amenity.put(s, one, "timberpile", 122, 30)
	for i in 6:
		Airport._car(s, rng, one, ["suv", "sports", "any", "suv", "any", "sports"][i], [68, 73, 83, 113, 118, 128][i], 7, Vector2(0, -1), 0.3)
	Amenity.piles(s, one, [[78, 24, {"bandage": 1, "juice": 2}], [117, 18, {"soap": 2, "money": 18}], [116, 29, {"can": 3, "soju": 2}], [_u(one, 131, 1), 20, {"juice": 2}], [90, 29, {"water": 3}]])
	Amenity.note(s, one, 93, 21, NOTES_GOLF, 0)
	Amenity.note(s, one, 107, 20, NOTES_GOLF, 1)
	Amenity.note(s, one, _u(one, 52, 1), 23, NOTES_GOLF, 2)
	woods(s, rng, one, {"garden": 0.12, "alpine": 0.07, "campus": 0.05, "neon": 0.0, "harbor": 0.004}.get(mood, 0.05), 5 if mood in ["garden", "alpine", "campus"] else 0)
	Amenity.litter(s, rng, one, Rect2i(8, 4, 176, 180), 30)
	Amenity.foes(s, rng, one, Rect2i(8, 40, 176, 144), 16)
	Amenity.foes(s, rng, one, Rect2i(76, 14, 42, 16), 6, 0.5)


# ---------------------------------------------------------------- 미니 골프장

## 홀: 이어 붙인 네모들과 구멍
const LANES := [[[9, 13, 14, 4], [19, 13, 4, 12], [20, 23]], [[9, 28, 14, 4], [9, 28, 4, 12], [10, 38]], [[27, 13, 5, 18], [27, 27, 12, 4], [37, 28]], [[36, 13, 14, 4], [46, 13, 4, 11], [47, 22]], [[54, 13, 5, 20], [54, 13, 5, 20], [56, 31]], [[17, 36, 5, 15], [17, 47, 16, 4], [31, 48]], [[27, 36, 14, 5], [37, 36, 4, 15], [38, 49]], [[45, 30, 5, 21], [45, 47, 14, 4], [57, 48]]]


static func _mini(one: Dictionary) -> Dictionary:
	var neon := Amenity.mood(one) == "neon"
	var out := Amenity.blank(Airport.GRASS if not neon else DUST)
	var k := Amenity.dress(one)
	var f: Array = out["floors"]
	f.append_array([[Rect2i(7, 0, 57, 11), Stations.PLAZA], [Rect2i(24, 11, 2, 45), Stations.PLAZA], [Rect2i(42, 18, 2, 38), Stations.PLAZA], [Rect2i(9, 33, 50, 2), Stations.PLAZA]])
	oval(f, 50.0, 42.5, 3.0, 3.5, Airport.GRASS)
	for e: Array in LANES:
		for i in 2:
			f.append([Rect2i(e[i][0], e[i][1], e[i][2], e[i][3]).grow(1), Stations.PLATFORM])
	for e: Array in LANES:
		for i in 2:
			f.append([Rect2i(e[i][0], e[i][1], e[i][2], e[i][3]), GREEN if not neon else FAIR])
	var hut := Rect2i(44, 3, 15, 7)
	f.append([hut, Stations.MARBLE])
	out["blocks"].append({"r": hut, "z": 124.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "f0e4d0"}.merged(Schools.roof_of(k[0], 2), true))
	out["blocks"].append({"r": Rect2i(12, 1, 22, 3), "z": 190.0, "lift": 46.0, "roof": "flat", "rise": 0.0, "step": Vector2i(21, 2), "post": k[7], "stout": true, "top": "flat", "tint": k[7], "trim": "f8f4e8", "skin": "edge", "tone": [k[7], "f8f4e8"]})
	out["doors"].append_array([Rect2i(44, 6, 1, 2), Rect2i(49, 9, 3, 1)])
	Amenity.word(out, "am_mini", 23.0, 1.0, 158.0, 14.0, "8a2a6a" if neon else "1f7a8a")
	Amenity.word(out, "am_putters", 51.0, 3.0, 100.0, 8.0, "8a2a6a" if neon else "1f7a8a")
	return Amenity.keep(out)


static func _lay_mini(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var neon := Amenity.mood(one) == "neon"
	for e: Array in LANES:
		Amenity.put(s, one, "golfflag", e[2][0], e[2][1])
	for e: Array in ([["mgmill", 11, 18], ["mgvolc", 30, 18], ["mgpirate", 9, 42], ["mgcastle", 38, 20], ["mgdino", 28, 42], ["mgloop", 55, 21], ["mgoctopus", 52, 36], ["mgwhale", 51, 52]] if not neon else [["mgvolc", 11, 18], ["dice", 33, 20], ["dice", 36, 18], ["starsign", 30, 33], ["starsign", 53, 39], ["mgcastle", 38, 22], ["mgloop", 55, 21], ["mgdino", 28, 42], ["mgoctopus", 9, 43], ["fountain", 52, 40]]):
		Amenity.put(s, one, e[0], e[1], e[2])
	Amenity.put(s, one, "clubrack", 46, 4)
	Amenity.put(s, one, "showcase", 53, 5)
	Amenity.put(s, one, "pzbench", 10, 6)
	Amenity.put(s, one, "pzbench", 30, 7)
	Amenity.piles(s, one, [[56, 8, {"juice": 3, "money": 12}], [47, 8, {"tape_b": 1, "can": 1}], [41, 45, {"water": 1}]])
	Amenity.note(s, one, 53, 8, NOTES_MINI, 0)
	Amenity.note(s, one, 27, 34, NOTES_MINI, 1)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 52, 52), 16)
	Amenity.foes(s, rng, one, Rect2i(9, 8, 52, 46), 9)


# ---------------------------------------------------------------- 수족관

static func _aqua(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	var b: Array = out["blocks"]
	var hall := Rect2i(10, 16, 50, 28)
	out["floors"].append_array([[Rect2i(7, 46, 57, 11), Airport.LOT], [hall, Stations.MARBLE]])
	var body := {"r": hall, "z": 176.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "2a4a68"}
	match Amenity.mood(one):
		"glass":                               # 물결치는 유리 지붕
			b.append(body.merged({"skin": "glassband", "tone": ["dfe6ea", "2a6a94"], "roof": "wave_u", "rise": 80.0, "n": 17, "top": "glass", "tint": "4f8fb0"}, true))
			b.append(body.merged({"r": Rect2i(12, 18, 12, 24), "z": 420.0, "over": true, "skin": "glassband", "tone": ["dfe6ea", "2a6a94"]}, true))
		"magic":                               # 분홍 첨탑과 파란 둥근 지붕
			b.append(body.merged({"top": "slate", "tint": "4a6ab8"}, true))
			b.append(body.merged({"r": Rect2i(22, 19, 26, 22), "z": 230.0, "over": true, "roof": "dome", "rise": 150.0, "top": "glass", "tint": "5aa0d8"}, true))
			for u: int in [11, 52]:
				b.append(body.merged({"r": Rect2i(u, 17, 7, 7), "z": 330.0, "over": true, "roof": "spire", "rise": 130.0, "top": "slate", "tint": "e87aa8"}, true))
		"harbor":                              # 바람을 받은 돛 셋
			b.append(body.merged({"skin": "glassband", "tone": ["f0f2f0", "3a7a9a"], "roof": "vault_v", "rise": 170.0, "n": 3, "top": "flat", "tint": "f4f2ea"}, true))
		_:                                     # 조가비 지붕
			b.append(body.merged({"skin": "plaster2", "tone": ["f8d0b8", "3a8a98"], "z": 150.0}, true))
			b.append(body.merged({"r": Rect2i(16, 18, 38, 25), "z": 170.0, "over": true, "roof": "vault_u", "rise": 150.0, "n": 1, "top": "tile", "tint": "f08a7a", "skin": "plaster2", "tone": ["f8d0b8", "3a8a98"]}, true))
	b.append({"r": Rect2i(27, 11, 16, 5), "z": 126.0, "lift": 14.0, "roof": "flat", "rise": 0.0, "step": Vector2i(15, 4), "post": k[6], "stout": true, "top": "flat", "tint": "2a7aa8", "trim": k[6], "skin": "edge", "tone": ["2a7aa8", k[6]]})
	out["walls"].append_array([Rect2i(11, 24, 48, 1), Rect2i(34, 25, 1, 18), Rect2i(35, 33, 24, 1)])
	out["doors"].append_array([Rect2i(33, 16, 5, 1), Rect2i(20, 24, 4, 1), Rect2i(45, 24, 4, 1), Rect2i(34, 28, 1, 3), Rect2i(34, 38, 1, 3), Rect2i(46, 33, 4, 1), Rect2i(20, 43, 4, 1)])
	Amenity.word(out, "am_aqua_%d" % one["look"], 35.0, 11.0, 128.0, 14.0, "134a6e")
	Amenity.word(out, "am_penguin", 60.0, 38.0, 112.0, 7.0, "134a6e", "e")
	Amenity.word(out, "am_jelly", 53.0, 16.0, 112.0, 6.0, "5a2a7a")
	for i in 9:
		out["marks"].append([11.0 + i * 5.0, 50.5, 0.16, 6.6, Airport.WHITE])
	return Amenity.keep(out)


static func _lay_aqua(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	Amenity.put(s, one, {"glass": "aqshark", "magic": "aqwhale", "harbor": "aqocto"}.get(Amenity.mood(one), "aqshell"), 12, 3)
	Amenity.put(s, one, "pzbench", 46, 5)
	Amenity.put(s, one, "pzbench", 46, 10)
	Amenity.put(s, one, "tellerdesk", 24, 19)
	Amenity.put(s, one, "sharkjaw", 13, 18)
	Amenity.put(s, one, "whalebone", 40, 19)
	Amenity.put(s, one, "touchpool", 14, 20)
	# 큰 원통 수조와 벽의 수조들
	Amenity.put(s, one, "tankring", 17, 29)
	Amenity.put(s, one, "fishwall", 12, 26)
	Amenity.put(s, one, "fishwall", 25, 41)
	Amenity.put(s, one, "fishwall", 11, 41)
	Amenity.put(s, one, "touchpool", 27, 26)
	# 해파리 방: 빛나는 기둥들
	for e: Array in [[38, 27], [42, 29], [38, 31], [50, 27], [54, 29], [50, 31]]:
		Amenity.put(s, one, "jellytube", e[0], e[1])
	# 펭귄 마을
	Amenity.put(s, one, "penguinice", 48, 36)
	Amenity.put(s, one, "fishwall", 36, 41)
	Amenity.piles(s, one, [[26, 22, {"money": 20, "juice": 2}], [57, 26, {"can": 2, "battery": 2}], [38, 35, {"fish": 3}], [31, 38, {"water": 3, "disinfect": 1}], [56, 21, {"part": 2, "bandage": 1}]])
	Amenity.note(s, one, 31, 34, NOTES_AQUA, 0)
	Amenity.note(s, one, 46, 28, NOTES_AQUA, 1)
	Amenity.note(s, one, 28, 22, NOTES_AQUA, 2)
	for i in 5:
		Airport._car(s, rng, one, ["any", "bus", "van", "any", "any"][i], [13.5, 28.5, 38.5, 43.5, 48.5][i], 52, Vector2(0, -1), 0.4)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 18)
	Amenity.foes(s, rng, one, Rect2i(10, 8, 48, 7), 5)
	Amenity.foes(s, rng, one, Rect2i(12, 17, 46, 26), 12, 0.5)


# ---------------------------------------------------------------- 캠핑장 (128×128칸)

const PITCH := [[14, 36], [14, 58], [14, 82], [34, 106], [58, 104], [40, 50], [40, 76], [64, 44], [92, 40], [104, 56]]


static func _camp(one: Dictionary) -> Dictionary:
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 128, 128), Airport.GRASS]], "marks": []}
	var f: Array = out["floors"]
	var k := Amenity.dress(one)
	# 흙길 한 바퀴와 자리마다의 다진 흙
	f.append_array([[Rect2i(60, 0, 7, 30), Shells.MUD], [Rect2i(28, 28, 74, 5), Shells.MUD], [Rect2i(28, 28, 5, 74), Shells.MUD], [Rect2i(28, 96, 48, 5), Shells.MUD], [Rect2i(58, 60, 4, 40), Shells.MUD], [Rect2i(28, 66, 40, 4), Shells.MUD], [Rect2i(40, 4, 50, 18), Shells.MUD]])
	for e: Array in PITCH:
		oval(f, e[0] + 5.0, e[1] + 5.0, 8.0, 7.0, Shells.MUD)
	oval(f, 96.0, 92.0, 23.0, 19.0, Schools.SAND)
	oval(f, 96.0, 92.0, 21.0, 17.0, Harbor.WATER)
	f.append_array([[Rect2i(70, 90, 20, 3), DECK], [Rect2i(86, 87, 6, 9), DECK]])
	var desk := Rect2i(72, 7, 15, 11)
	var wash := Rect2i(42, 8, 13, 9)
	var body := {"z": 126.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": "planks", "tone": ["9a6e44", "33291f"], "inner": "c8a878"}.merged({"roof": "gable_u", "rise": 78.0}, true)
	if Amenity.mood(one) in ["hanok", "clap", "garden", "alpine"]:
		body = body.merged({"skin": k[2], "tone": k[3]}, true).merged(Schools.roof_of(k[0], 1), true)
	out["blocks"].append_array([body.merged({"r": desk}, true), body.merged({"r": wash, "z": 112.0}, true)])
	out["blocks"].append({"r": Rect2i(56, 2, 15, 2), "z": 172.0, "lift": 34.0, "roof": "flat", "rise": 0.0, "step": Vector2i(14, 1), "post": "7a5636", "stout": true, "top": "tin", "tint": "7a5636", "trim": "5a3e26", "skin": "edge", "tone": ["7a5636", "5a3e26"]})
	f.append_array([[desk, DECK], [wash, Stations.PLATFORM]])
	out["walls"].append(Rect2i(48, 9, 1, 7))
	out["doors"].append_array([Rect2i(77, 17, 3, 1), Rect2i(72, 11, 1, 3), Rect2i(44, 16, 2, 1), Rect2i(51, 16, 2, 1)])
	Amenity.word(out, "am_camp", 63.5, 2.0, 148.0, 9.0, "5a3e26")
	Amenity.word(out, "am_campdesk", 79.5, 7.0, 102.0, 6.0, "5a3e26")
	Amenity.word(out, "am_campwash", 48.5, 8.0, 92.0, 6.0, "2a5a6a")
	return out


static func _lay_camp(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var tent: Array = {"garden": ["domepod", "domepod", "bigtent"], "clap": ["bigtent", "bigtent", "domepod"], "alpine": ["aframe", "aframe", "bigtent"], "western": ["tipi", "tipi", "bigtent"], "hanok": ["pyeongsang", "bigtent", "pyeongsang"], "log": ["aframe", "bigtent", "tipi"]}.get(Amenity.mood(one), ["bigtent", "domepod", "bigtent"])
	for i in PITCH.size():
		var e: Array = PITCH[i]
		var id: String = tent[i % 3]
		Amenity.put(s, one, id, e[0], e[1])
		Amenity.put(s, one, "firering", e[0] + 7, e[1] + 8)
		if i % 2 == 0:
			Amenity.put(s, one, "picnic", e[0] + 8, e[1] + 1)
	Amenity.put(s, one, "canoerack", 72, 80)
	Amenity.put(s, one, "canoerack", 72, 84)
	Amenity.put(s, one, "canoe", 67, 86)
	Amenity.put(s, one, "canoe", 67, 95)
	Amenity.put(s, one, "timberpile", 89, 9)
	Amenity.put(s, one, "campusboard", 57, 5)
	Amenity.put(s, one, "partshelf", 80, 8)
	Amenity.put(s, one, "bookstack", 73, 8)
	Airport._car(s, rng, one, "camper", 50, 24, Vector2(1, 0.1), 0.2)
	Airport._car(s, rng, one, "suv", 84, 22, Vector2(1, -0.1), 0.3)
	Airport._car(s, rng, one, "any", 35, 45, Vector2(0.1, 1), 0.3)
	Airport._car(s, rng, one, "pickup", 76, 30, Vector2(1, 0), 0.3)
	Amenity.piles(s, one, [[84, 13, {"burner": 1, "butane": 2}], [44, 11, {"soap": 2, "water": 2}], [24, 45, {"can": 3, "lighter": 1}], [50, 55, {"rod": 1}], [88, 91, {"fish": 1, "bottle": 2}], [70, 52, {"ramen": 2, "candle": 1}]])
	Amenity.note(s, one, 75, 12, NOTES_CAMP, 0)
	Amenity.note(s, one, 80, 14, NOTES_CAMP, 1)
	Amenity.note(s, one, 22, 68, NOTES_CAMP, 2)
	woods(s, rng, one, {"garden": 0.1, "log": 0.11, "alpine": 0.09, "western": 0.02}.get(Amenity.mood(one), 0.06), 7)
	Amenity.litter(s, rng, one, Rect2i(8, 6, 110, 110), 16)
	Amenity.foes(s, rng, one, Rect2i(10, 20, 80, 90), 9, 0.4)
