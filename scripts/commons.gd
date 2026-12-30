class_name Commons
extends RefCounted
## 영화관, 도서관, 놀이터, 공동묘지, 수영장 (어느 도시에 있는지는 amenity.gd). 하는 일은 deeds.gd. 약국과 한약방은 거리의 가게예요 (buildings.gd)
##   cinema    유리 도시는 세 관짜리 복합관, 네온과 재즈의 도시는 큰 극장, 서부와 바닷가 길가는 자동차 극장, 나머지는 동네 극장
##   books     성, 온실, 한옥, 물결 지붕, 돔과 기둥, 시계탑이 있는 목조... 도서관마다 겉이 달라요
##   playpark  로켓, 해적선, 나무 위의 집, 관과 타이어, 널과 그네, 두드리는 악기, 고래, 통나무 요새, 헛간
##   graves    도시 바깥. 하얀 비석 줄, 주물 십자가, 봉분, 땅 위의 납골당, 고리 십자가, 나무 십자가, 지붕 얹은 십자가, 수목장
##   swim      실내 수영장, 물 미끄럼틀 공원, 다이빙대가 있는 옛 수영장, 바위틈의 바다 수영장, 마을 수영장, 물 빠진 수영장

const POOL := 26                        # 바닥의 갈래: 물 빠진 수영장의 타일
const POOLW := 27                       # 맑은 수영장 물 (건너지 못해요)
const CARPET := 28                      # 상영관과 열람실의 양탄자
const TILE := 29                        # 수영장 둘레의 젖은 타일
const SIGNS := {
	"cm_0": "은하수 시네마", "cm_3": "쇳물 극장", "cm_5": "황금 노을 극장", "cm_6": "북문 극장", "cm_7": "달빛 극장", "cm_8": "작은 영화관 낙엽", "cm_9": "등대 극장", "cm_10": "파도 자동차 극장",
	"cm_11": "마른 바람 자동차 극장", "cm_16": "첫눈 극장", "cm_19": "여우고개 자동차 극장", "cm_21": "굴뚝 극장", "cm_32": "해넘이 자동차 극장", "cm_39": "웃음 극장", "cm_food": "매점", "cm_seat": "상영관",
	"lb_0": "그레이하버 시립도서관", "lb_1": "성벽 도서관", "lb_2": "운하 도서관", "lb_4": "온실 도서관", "lb_6": "책 읽는 마루", "lb_7": "스톤크릭 중앙도서관", "lb_9": "항해 도서관", "lb_12": "물가 도서관",
	"lb_16": "하츠빌 도서관", "lb_18": "글 읽는 집", "lb_20": "산골 도서관", "lb_22": "킹스포드 책방", "lb_28": "실버레이크 작은 도서관", "lb_31": "하이랜드 작은 도서관", "lb_33": "체스터필드 작은 도서관", "lb_50": "크레스트뷰 작은 도서관", "lb_kids": "어린이 방",
	"pp_park": "어린이 공원", "gv_gate": "공동묘지", "gv_hanok": "선산 공원묘지", "gv_tree": "나무 아래 쉼터", "gv_desk": "관리사무소",
	"sw_hall": "실내 수영장", "sw_park": "물놀이 공원", "sw_town": "마을 수영장", "sw_lido": "달빛 수영장", "sw_sea": "바다 수영장", "sw_dry": "시민 수영장", "sw_room": "탈의실",
}
const NOTES_CINEMA: Array[String] = [
	"상영 시간표\n\n1회 매진, 2회 매진, 3회 매진.\n\n4회 칸에는 '문을 밖에서 잠갔음'이라고 적혀 있다.",
	"영사 기사의 일지\n\n관객이 셋뿐이어도 끝까지 돌렸다.\n오늘은 관객이 일어나지 않는다. 그래도 끝까지 돌렸다.",
	"구겨진 표\n\nG열 11번, G열 12번.\n\n뒷면: 결말은 말하지 마.",
	"매점 안내문\n\n팝콘 무료. 사장이 없음.\n\n덧붙임: 버터는 상했음.",
]
const NOTES_BOOKS: Array[String] = [
	"반납 독촉장\n\n연체 1년 2개월.\n\n사서의 글씨: 괜찮습니다. 살아서만 가져오세요.",
	"사서의 쪽지\n\n농사, 약초, 매듭, 우물 파기는 앞자리로 옮겨 두었습니다.\n소설은 그대로 두었습니다. 그것도 필요할 테니까요.",
	"대출 카드\n\n같은 이름이 스물세 번 적혀 있다.\n책 이름은 '혼자 사는 법'.",
]
const NOTES_PLAY: Array[String] = [
	"보물 지도 (크레파스)\n\n큰 나무에서 열 걸음. X표.\n\n그 자리에는 사탕 껍질을 묻은 자국이 있다.",
	"놀이터 규칙\n\n차례를 지킵시다.\n넘어진 친구는 일으켜 줍시다.\n\n둘째 줄 밑에 누군가 '물린 친구 빼고'라고 적었다.",
	"벤치에 새긴 글씨\n\n여기서 다섯 시까지 기다렸음.\n여섯 시까지 기다렸음.\n일곱 시",
]
const NOTES_GRAVES: Array[String] = [
	"묘지기의 장부\n\n3일 새 무덤 아홉.\n4일 새 무덤 스물.\n5일 빈 무덤 열하나. 판 자국은 안쪽에서 났다.",
	"꽃 사이의 편지\n\n엄마, 거기는 조용해요?\n여기는 다들 걸어 다녀요.",
	"말뚝에 묶은 천\n\n이름을 모르는 분들. 열네 분.\n아는 분이 오면 적어 주세요.",
]
const NOTES_SWIM: Array[String] = [
	"안전 요원의 칠판\n\n수온 26도. 수질 좋음.\n\n그 밑에: 들어가지 마시오. 바닥에 서 있는 사람이 있음.",
	"사물함에 붙은 쪽지\n\n열쇠는 신발 속에.\n신발은 네가 신고 갔잖아.",
	"수영 강습 출석부\n\n초급반 열둘. 물에 뜨는 것까지 배웠다.\n마지막 날에는 모두 떴다.",
]
## 동네 극장이 아닌 곳
const FILM := {"western": "drive", "diner": "drive", "neon": "palace", "jazz": "palace", "glass": "plex"}
const SWIM := {"glass": "hall", "campus": "hall", "rust": "hall", "diner": "park", "neon": "park", "jazz": "lido", "harbor": "sea"}
## 성격 → 놀이터 한가운데의 큰 것들 (둘째 놀이터는 둘째 것)
const PLAY := {"glass": ["pgrocket", "pgnet"], "canal": ["pgship"], "rust": ["pgpipes"], "garden": ["pgtree", "pgnet"], "jazz": ["pgtune"], "harbor": ["pgwhale"], "diner": ["pgwhale"], "western": ["pgfort"], "clap": ["pgship", "pgrocket"], "alpine": ["pgtree"], "farm": ["pgfarm"], "log": ["pgfort"]}
## 성격 → [무덤들, u 사이, v 사이, 차 있는 비율, 나무]
const TOMBS := {
	"glass": [["gvwhite"], 3, 4, 0.94, 0.012], "clap": [["gvwhite", "gvwhite", "gvcelt"], 4, 4, 0.86, 0.03], "rust": [["gviron"], 3, 4, 0.9, 0.006], "garden": [["gvtag"], 4, 4, 0.7, 0.13],
	"hanok": [["gvmound"], 10, 10, 0.95, 0.03], "jazz": [["gvvault"], 6, 9, 0.94, 0.004], "harbor": [["gvcelt"], 4, 5, 0.82, 0.004], "western": [["gvwood"], 4, 4, 0.66, 0.0],
	"campus": [["gvcelt", "gvwhite", "tomb"], 4, 4, 0.84, 0.05], "alpine": [["gvroof"], 3, 4, 0.8, 0.05], "farm": [["gvwhite", "gvwood", "tomb"], 4, 4, 0.74, 0.03], "log": [["gvwood", "gvroof"], 4, 4, 0.76, 0.07],
}
const PLOTS: Array[Rect2i] = [Rect2i(12, 24, 46, 18), Rect2i(70, 24, 46, 18), Rect2i(12, 50, 46, 32), Rect2i(70, 50, 46, 32), Rect2i(12, 90, 36, 28), Rect2i(80, 90, 36, 28)]


static func book(one: Dictionary) -> Dictionary:
	match String(one["kind"]):
		"cinema": return _cinema(one)
		"books": return _books(one)
		"playpark": return _play(one)
		"graves": return _graves(one)
	return _swim(one)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	match String(one["kind"]):
		"cinema": _lay_cinema(s, rng, one)
		"books": _lay_books(s, rng, one)
		"playpark": _lay_play(s, rng, one)
		"graves": _lay_graves(s, rng, one)
		"swim": _lay_swim(s, rng, one)


## 그 도시의 옷을 입은 덩이
static func _body(k: Array, r: Rect2i, z: float, more := {}) -> Dictionary:
	return {"r": r, "z": z, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "e4dac6"}.merged(more, true)


static func _awning(k: Array, r: Rect2i, z: float, lift: float, tint: String) -> Dictionary:
	return {"r": r, "z": z, "lift": lift, "roof": "flat", "rise": 0.0, "step": Vector2i(r.size.x - 1, r.size.y - 1), "post": k[6], "stout": true, "top": "flat", "tint": tint, "trim": k[6], "skin": "edge", "tone": [tint, k[6]]}


static func _all(s: Sector, one: Dictionary, list: Array) -> void:
	for e: Array in list:
		Amenity.put(s, one, e[0], e[1], e[2])


# ---------------------------------------------------------------- 영화관

static func film_of(one: Dictionary) -> String:
	return FILM.get(Amenity.mood(one), "small")


static func _cinema(one: Dictionary) -> Dictionary:
	var how := film_of(one)
	var k := Amenity.dress(one)
	var western := Amenity.mood(one) == "western"
	var out := Amenity.blank((Leisure.DUST if western else Airport.LOT) if how == "drive" else Stations.PLAZA)
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var art := "cm_%d" % one["look"]
	match how:
		"plex":
			var hall := Rect2i(10, 14, 50, 41)
			b.append(_body(k, hall, 250.0, {"skin": "glassband", "tone": ["dfe6ea", "2a3f5a"], "inner": "3a2c38"}))
			for i in 3:                          # 상영관마다 솟은 색색의 상자
				b.append(_body(k, Rect2i(11 + i * 16, 28, 16, 26), [370.0, 440.0, 330.0][i], {"over": true, "skin": "edge", "tone": [["c8465a", "8a2c3c"], ["2f3a4a", "1f2834"], ["e0a83a", "a87820"]][i], "tint": ["9a3444", "2a3240", "b8862c"][i]}))
			b.append(_awning(k, Rect2i(24, 9, 22, 5), 132.0, 16.0, "c8465a"))
			f.append_array([[hall, Stations.MARBLE], [Rect2i(11, 28, 48, 26), CARPET]])
			out["walls"].append_array([Rect2i(11, 27, 48, 1), Rect2i(26, 28, 1, 26), Rect2i(43, 28, 1, 26)])
			out["doors"].append_array([Rect2i(31, 14, 8, 1), Rect2i(17, 27, 3, 1), Rect2i(33, 27, 3, 1), Rect2i(50, 27, 3, 1), Rect2i(59, 19, 1, 3), Rect2i(10, 49, 1, 2), Rect2i(59, 49, 1, 2)])
			Amenity.word(out, art, 35.0, 9.0, 130.0, 15.0, "8a2436")
			Amenity.word(out, "cm_food", 18.0, 14.0, 118.0, 5.0, "8a2436")
		"palace":
			var neon := Amenity.mood(one) == "neon"
			var hall := Rect2i(14, 15, 40, 40)
			b.append(_body(k, hall, 250.0, {"inner": "5a2430"}))
			b.append(_body(k, Rect2i(18, 17, 32, 34), 330.0, {"over": true}))
			b.append(_body(k, Rect2i(24, 16, 20, 12), 420.0, {"over": true}))
			b.append(_body(k, Rect2i(29, 16, 10, 10), 500.0, {"over": true, "roof": "dome" if neon else "spire", "rise": 90.0 if neon else 130.0, "top": k[4], "tint": k[7] if neon else k[5]}))
			b.append(_awning(k, Rect2i(22, 10, 24, 5), 156.0, 46.0, k[7]))
			f.append_array([[hall, Stations.MARBLE], [Rect2i(15, 28, 38, 26), CARPET]])
			out["walls"].append(Rect2i(15, 27, 38, 1))
			out["doors"].append_array([Rect2i(30, 15, 8, 1), Rect2i(19, 27, 3, 1), Rect2i(32, 27, 4, 1), Rect2i(46, 27, 3, 1), Rect2i(14, 20, 1, 3), Rect2i(53, 47, 1, 2)])
			Amenity.word(out, art, 34.0, 10.0, 150.0, 17.0, "2a1016")
		"small":
			var hall := Rect2i(17, 16, 32, 34)
			b.append(_body(k, hall, 190.0, {"inner": "6a3a34"}.merged(Schools.roof_of(k[0], 3), true)))
			b.append(_body(k, Rect2i(22, 15, 22, 3), 268.0, {"solid": true}))      # 간판을 건 앞벽
			b.append(_awning(k, Rect2i(26, 11, 14, 4), 122.0, 14.0, k[7]))
			f.append_array([[hall, Stations.PLATFORM], [Rect2i(18, 26, 30, 23), CARPET]])
			out["walls"].append(Rect2i(18, 25, 30, 1))
			out["doors"].append_array([Rect2i(30, 15, 6, 3), Rect2i(24, 25, 3, 1), Rect2i(40, 25, 3, 1), Rect2i(48, 20, 1, 3), Rect2i(17, 43, 1, 2)])
			Amenity.word(out, art, 33.0, 15.0, 232.0, 14.0, "3a1c18")
			Amenity.word(out, "cm_seat", 33.0, 11.0, 118.0, 6.0, "3a1c18")
		"drive":
			var hut := Rect2i(29, 11, 14, 9)
			b.append(_body(k, hut, 122.0, {"inner": "e8d8b8"}.merged({"roof": "gable_u", "rise": 46.0} if western else {"trim": "e85a6a"}, true)))
			b.append(_awning(k, Rect2i(12, 2, 20, 2), 196.0, 52.0, k[7]))
			f.append([hut, Stations.PLATFORM])
			for v: int in [26, 35, 44]:            # 앞바퀴를 올리는 둔덕
				f.append([Rect2i(10, v, 50, 2), Shells.MUD if western else Stations.PLATFORM])
			out["doors"].append_array([Rect2i(33, 11, 4, 1), Rect2i(34, 19, 4, 1), Rect2i(29, 14, 1, 2)])
			Amenity.word(out, art, 22.0, 2.0, 190.0, 15.0, "5a2a1c" if western else "1f6a7a")
			Amenity.word(out, "cm_food", 36.0, 11.0, 104.0, 5.0, "8a2436")
	return Amenity.keep(out)


static func _lay_cinema(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var how := film_of(one)
	var mood := Amenity.mood(one)
	match how:
		"plex":
			for i in 3:
				var u: int = [12, 29, 45][i]
				Amenity.put(s, one, "cinescreen", u, 52)
				Amenity.put(s, one, "projector", u + [1, 9, 1][i], 28)
				for v: int in [32, 36, 40, 44]:
					Amenity.put(s, one, "seatrow", u + 1, v)
			_all(s, one, [["popcorn", 13, 22], ["tellerdesk", 41, 21], ["posterwall", 11, 12], ["posterwall", 50, 12], ["posterwall", 24, 25], ["pzbench", 50, 17], ["ticketgate", 32, 23]])
			Amenity.piles(s, one, [[24, 20, {"juice": 3, "food": 1}], [47, 24, {"money": 24}], [13, 48, {"food": 2}], [41, 50, {"battery": 3}], [57, 34, {"juice": 2, "can": 1}]])
			Amenity.note(s, one, 28, 20, NOTES_CINEMA, 0)
			Amenity.note(s, one, 35, 30, NOTES_CINEMA, 1)
			Amenity.foes(s, rng, one, Rect2i(12, 16, 46, 10), 6, 0.4)
			Amenity.foes(s, rng, one, Rect2i(12, 29, 46, 22), 16, 0.7)
		"palace":
			_all(s, one, [["cinescreen", 28, 52], ["projector", 38, 28], ["popcorn", 16, 22], ["tellerdesk", 42, 22], ["posterwall", 15, 13], ["posterwall", 47, 13], ["showcase", 27, 18], ["showcase", 40, 18]])
			for v: int in [31, 34, 37, 40, 43]:
				for u: int in [16, 28, 42]:
					Amenity.put(s, one, "seatrow", u, v)
			_all(s, one, [["organ", 15, 49], ["piano", 43, 50]] if mood == "jazz" else [["starsign", 18, 51], ["starsign", 48, 51], ["starsign", 18, 6], ["starsign", 49, 6]])
			Amenity.piles(s, one, [[18, 18, {"soju": 2, "juice": 2}], [50, 20, {"money": 40}], [26, 48, {"candle": 2, "tape_c": 1}], [51, 29, {"battery": 2}]])
			Amenity.note(s, one, 25, 24, NOTES_CINEMA, 1)
			Amenity.note(s, one, 27, 30, NOTES_CINEMA, 2)
			Amenity.foes(s, rng, one, Rect2i(16, 17, 36, 9), 5, 0.4)
			Amenity.foes(s, rng, one, Rect2i(16, 29, 36, 22), 15, 0.7)
		"small":
			_all(s, one, [["cinescreen", 27, 47], ["projector", 31, 26], ["popcorn", 19, 21], ["ticketbox", 40, 19], ["posterwall", 18, 13], ["posterwall", 42, 13], ["pzbench", 41, 6], ["pzbench", 20, 6]])
			for v: int in [29, 32, 35, 38, 41]:
				for u: int in [19, 36]:
					Amenity.put(s, one, "seatrow", u, v)
			Amenity.piles(s, one, [[29, 23, {"juice": 2, "food": 1}], [46, 23, {"money": 14}], [46, 45, {"candle": 2}], [20, 45, {"battery": 2}]])
			Amenity.note(s, one, 36, 20, NOTES_CINEMA, 0)
			Amenity.note(s, one, 32, 31, NOTES_CINEMA, 1)
			Amenity.foes(s, rng, one, Rect2i(19, 18, 28, 6), 3, 0.4)
			Amenity.foes(s, rng, one, Rect2i(19, 28, 28, 18), 9, 0.7)
			Airport._car(s, rng, one, "any", 12, 9, Vector2(1, 0), 0.3)
		"drive":
			_all(s, one, [["driveboard", 24, 52], ["popcorn", 31, 13], ["projector", 40, 16], ["ticketbox", 34, 4], ["posterwall", 45, 8]])
			for row in 3:
				var v: int = [22, 31, 40][row]
				for i in 6:
					Amenity.put(s, one, "speakerpost", 17 + i * 8, v + 1)
					if (row * 5 + i * 3 + int(one["look"])) % 7 < 4:
						Airport._car(s, rng, one, ["any", "pickup", "any", "suv", "any", "van"][(row + i) % 6], 13 + i * 8, v, Vector2(0.04 * (i % 3 - 1), 1), 0.35)
			if mood == "western":
				_all(s, one, [["wagon", 10, 12], ["windpump", 57, 9], ["cactus", 12, 50], ["cactus", 56, 53], ["cactus", 19, 53], ["cactus", 59, 30]])
			else:
				_all(s, one, [["cone", 26, 15], ["donut", 45, 13], ["palm", 10, 52], ["palm", 58, 52], ["palm", 58, 8], ["picnic", 48, 13]])
			Amenity.piles(s, one, [[32, 17, {"juice": 3, "food": 2}], [20, 24, {"can": 1, "soju": 1}], [46, 43, {"bandage": 1, "water": 1}], [38, 5, {"money": 16}]])
			Amenity.note(s, one, 39, 13, NOTES_CINEMA, 3)
			Amenity.note(s, one, 28, 33, NOTES_CINEMA, 2)
			Amenity.foes(s, rng, one, Rect2i(10, 20, 50, 28), 12, 0.3)
	Amenity.litter(s, rng, one, Rect2i(9, 3, 52, 50), 16)


# ---------------------------------------------------------------- 도서관

static func cosy(one: Dictionary) -> bool:
	return Villages.LIST.has(one["name"])


static func _books(one: Dictionary) -> Dictionary:
	var k := Amenity.dress(one)
	var out := Amenity.blank(Airport.GRASS)
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	var art := "lb_%d" % one["look"]
	if cosy(one):                              # 마을의 작은 도서관: 방 하나
		var hut := Rect2i(20, 16, 28, 25)
		b.append(_body(k, hut, 134.0, {"roof": "gable_u", "rise": 86.0}))
		b.append(_body(k, Rect2i(30, 12, 9, 5), 118.0, {"roof": "gable_v", "rise": 60.0, "lift": 14.0, "step": Vector2i(8, 4), "post": k[6], "stout": true, "skin": "edge", "tone": [k[6], k[7]]}))
		f.append_array([[Rect2i(30, 0, 8, 16), Stations.PLAZA], [hut, CARPET]])
		out["doors"].append_array([Rect2i(32, 16, 4, 1), Rect2i(47, 32, 1, 2)])
		Amenity.word(out, art, 34.5, 12.0, 116.0, 9.0, "3a2a1c")
		return Amenity.keep(out)
	var hall := Rect2i(11, 14, 48, 36)
	f.append_array([[Rect2i(7, 0, 57, 14), Stations.PLAZA], [hall, Stations.MARBLE], [Rect2i(12, 25, 46, 24), CARPET]])
	var body := _body(k, hall, 200.0)
	match Amenity.mood(one):
		"glass":                               # 어긋나게 쌓은 유리 상자
			body.merge({"skin": "glassband", "tone": ["e8ecee", "2f5a74"], "z": 180.0}, true)
			b.append(body)
			b.append(body.merged({"r": Rect2i(15, 17, 40, 30), "z": 290.0, "over": true, "skin": "ribs2", "tone": ["dfe4e6", "3a5a6a"]}, true))
			b.append(body.merged({"r": Rect2i(22, 19, 28, 24), "z": 390.0, "over": true, "roof": "wave_u", "rise": 40.0, "n": 14, "top": "glass"}, true))
		"magic":                               # 네 귀퉁이에 둥근 탑을 세운 성
			b.append(body.merged(Schools.roof_of("gable", 3), true))
			for p: Vector2i in [Vector2i(11, 14), Vector2i(50, 14), Vector2i(11, 41), Vector2i(50, 41)]:
				b.append(body.merged({"r": Rect2i(p, Vector2i(9, 9)), "z": 330.0, "over": true, "roof": "spire", "rise": 130.0, "tint": "4a6ab8"}, true))
		"garden":                              # 온실 지붕
			b.append(body.merged({"skin": "glassband", "tone": ["e8efe4", "4a8a6a"], "z": 150.0}, true))
			b.append(body.merged({"r": Rect2i(18, 17, 34, 30), "z": 160.0, "over": true, "roof": "dome", "rise": 190.0, "top": "glass", "tint": "8ac8a8", "skin": "glassband", "tone": ["e8efe4", "4a8a6a"]}, true))
		"hanok":
			b.append(body.merged({"z": 150.0}.merged(Schools.roof_of("giwa"), true), true))
			b.append(body.merged({"r": Rect2i(27, 16, 16, 14), "z": 270.0, "over": true}.merged(Schools.roof_of("giwa"), true), true))
		"jazz":                                # 기둥을 세운 현관과 큰 돔
			b.append(body.merged({"skin": "palace", "tone": ["e0d4b8", "3a4a52"], "z": 220.0}, true))
			b.append(body.merged({"r": Rect2i(25, 22, 20, 20), "z": 280.0, "over": true, "roof": "dome", "rise": 130.0, "tint": "6f9a86", "skin": "palace", "tone": ["e0d4b8", "3a4a52"]}, true))
		"harbor":                              # 뒤집어 놓은 배 세 척
			b.append(body.merged({"roof": "vault_v", "n": 3, "rise": 120.0, "z": 160.0, "tint": "3a5a74"}, true))
		"canal":                               # 나란한 박공 셋
			b.append(body)
			for i in 3:
				b.append(body.merged({"r": Rect2i(11 + i * 16, 14, 16, 36), "over": true, "z": 210.0, "roof": "gable_v", "rise": 110.0, "tone": [["b26a42", "2f3a40"], ["e0c48a", "3a4a4a"], ["6a7f8a", "e8e4d8"]][i]}, true))
		_:                                     # 박공지붕과 시계탑
			b.append(body.merged({"z": 170.0}.merged(Schools.roof_of(k[1], 3), true), true))
			b.append(body.merged({"r": Rect2i(31, 14, 9, 9), "z": 360.0, "over": true, "roof": "spire", "rise": 110.0}, true))
	if Amenity.mood(one) == "jazz":
		b.append({"r": Rect2i(22, 9, 26, 5), "z": 200.0, "lift": 26.0, "roof": "gable_u", "rise": 46.0, "step": Vector2i(5, 4), "post": "e8dcc0", "stout": true, "top": "lead", "tint": "b8b0a0", "trim": "e8dcc0", "skin": "edge", "tone": ["e8dcc0", "c8b890"]})
		Amenity.word(out, art, 35.0, 9.0, 192.0, 16.0, "4a3a28")
	else:
		b.append(_awning(k, Rect2i(28, 10, 15, 4), 124.0, 14.0, k[7]))
		Amenity.word(out, art, 35.5, 10.0, 122.0, 14.0, "3a2a1c")
	out["walls"].append_array([Rect2i(12, 24, 46, 1), Rect2i(43, 25, 1, 24)])
	out["doors"].append_array([Rect2i(33, 14, 5, 1), Rect2i(17, 24, 4, 1), Rect2i(32, 24, 5, 1), Rect2i(49, 24, 4, 1), Rect2i(43, 31, 1, 3), Rect2i(43, 43, 1, 3), Rect2i(58, 18, 1, 3), Rect2i(11, 46, 1, 2)])
	Amenity.word(out, "lb_kids", 59.0, 36.0, 104.0, 7.0, k[7], "e")
	return Amenity.keep(out)


static func _lay_books(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var mood := Amenity.mood(one)
	if cosy(one):
		for v: int in [21, 25, 29, 33]:
			Amenity.put(s, one, "bookstack", 22, v)
		_all(s, one, [["bookwall", 22, 38], ["bookwall", 31, 38], ["cardfile", 24, 18], ["readtable", 37, 21], ["readtable", 37, 27], ["bigglobe", 43, 34], ["bookcart", 32, 33], ["pzbench", 23, 8], ["bikerack", 41, 9]])
		Amenity.piles(s, one, [[45, 19, {"candle": 2, "book": 1}], [30, 22, {"book:" + Books.roll(rng): 1}], [41, 36, {"journal": 1, "water": 1}], [35, 36, {"citymap": 1}]])
		Amenity.note(s, one, 36, 19, NOTES_BOOKS, 0)
		Amenity.note(s, one, 34, 30, NOTES_BOOKS, 1)
		Amenity.foes(s, rng, one, Rect2i(22, 18, 24, 20), 4, 0.5)
	else:
		for v: int in [29, 33, 37, 41]:
			for u: int in [13, 21]:
				Amenity.put(s, one, "bookstack", u, v)
		_all(s, one, [["bookwall", 13, 47], ["bookwall", 22, 47], ["bookwall", 31, 47], ["readtable", 30, 28], ["readtable", 30, 34], ["readtable", 30, 40], ["bigglobe", 38, 27], ["bookcart", 38, 33], ["bookcart", 28, 45],
			["frontdesk", 40, 19], ["cardfile", 13, 17], ["cardfile", 20, 17], ["pzbench", 25, 21], ["readstatue", 20, 5], ["bikerack", 51, 7], ["pzbench", 42, 8]])
		# 어린이 방: 도시마다 다른 큰 장난감
		_all(s, one, [["bookstack", 45, 27], ["bookstack", 52, 27], ["bookstack", 45, 46], ["readtable", 46, 32], [{"glass": "robot", "magic": "carousel", "garden": "mushroom", "hanok": "jars", "harbor": "canoe", "jazz": "piano"}.get(mood, "dino"), 47, 37], ["springhorse", 55, 34], ["springhorse", 55, 46]])
		Amenity.piles(s, one, [[56, 16, {"money": 8, "juice": 1}], [28, 31, {"book": 1}], [37, 45, {"book:" + Books.roll(rng): 1}], [53, 44, {"harmonica": 1, "juice": 2}], [13, 27, {"book:" + Books.roll(rng): 1}], [38, 38, {"candle": 2, "journal": 1}]])
		Amenity.note(s, one, 38, 20, NOTES_BOOKS, 0)
		Amenity.note(s, one, 28, 37, NOTES_BOOKS, 1)
		Amenity.note(s, one, 50, 35, NOTES_BOOKS, 2)
		Amenity.foes(s, rng, one, Rect2i(13, 16, 44, 7), 4, 0.4)
		Amenity.foes(s, rng, one, Rect2i(13, 26, 44, 21), 10, 0.5)
	Airport._trees(s, rng, one, Rect2i(8, 43 if cosy(one) else 51, 54, 5), 0.16)
	Airport._trees(s, rng, one, Rect2i(8, 2, 10, 40) if cosy(one) else Rect2i(60, 14, 3, 34), 0.1)
	Amenity.litter(s, rng, one, Rect2i(9, 2, 52, 50), 12, ["trash", "trash", "blood"])


# ---------------------------------------------------------------- 놀이터

## 좌우를 바꾼 도면에서의 자리
static func _m(one: Dictionary, u: int, wide: int) -> int:
	return 71 - u - wide if (int(one["look"]) + int(one.get("n", 0))) % 2 else u


static func centre(one: Dictionary) -> String:
	var list: Array = PLAY.get(Amenity.mood(one), ["highswing"])
	return list[(int(one["look"]) if Villages.LIST.has(one["name"]) else int(one.get("n", 0))) % list.size()]


static func _play(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Airport.GRASS)
	var f: Array = out["floors"]
	var k := Amenity.dress(one)
	var c := _m(one, 26, 0) + 0.5
	var d := _m(one, 50, 0) + 0.5
	Leisure.oval(f, c, 30.0, 17.5, 15.0, Stations.PLAZA)
	f.append_array([[Rect2i(32, 0, 6, 18), Stations.PLAZA], [Rect2i(_m(one, 40, 8), 28, 8, 4), Stations.PLAZA], [Rect2i(33, 44, 4, 13), Stations.PLAZA]])
	Leisure.oval(f, d, 16.0, 9.5, 9.0, Stations.PLAZA)
	Leisure.oval(f, d, 42.0, 11.0, 11.0, Stations.PLAZA)
	Leisure.oval(f, c, 30.0, 15.5, 13.0, Schools.SAND if Amenity.mood(one) in ["hanok", "western", "log"] else Schools.SOFT)
	Leisure.oval(f, d, 16.0, 7.5, 7.0, Schools.SAND)
	Leisure.oval(f, d, 42.0, 9.0, 9.0, Schools.SOFT)
	out["blocks"].append({"r": Rect2i(28, 2, 14, 2), "z": 168.0, "lift": 34.0, "roof": "flat", "rise": 0.0, "step": Vector2i(13, 1), "post": k[7], "stout": true, "top": "flat", "tint": k[7], "trim": k[6], "skin": "edge", "tone": [k[7], k[6]]})
	Amenity.word(out, "pp_park", 35.0, 2.0, 158.0, 11.0, k[7])
	return Amenity.keep(out)


static func _lay_play(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var mood := Amenity.mood(one)
	var id := centre(one)
	var w: int = Themes.SIZE[id][0]
	var c := _m(one, 26, 0)
	var d := _m(one, 50, 0)
	Amenity.put(s, one, id, c - w / 2, 28)
	match mood:
		"hanok": _all(s, one, [["neolttwigi", c - 11, 21], ["neolttwigi", c + 3, 21], ["pavilion", c - 2, 37], ["totem", 30, 5], ["totem", 39, 5], ["jars", c + 8, 33]])
		"rust": _all(s, one, [["tirerow", c - 9, 21], ["pgpipes", c - 9, 37], ["tirerow", c + 3, 22]])
		"jazz": _all(s, one, [["bandstand", c - 2, 20], ["horn", c + 8, 23], ["horn", c - 11, 23]])
		"diner": _all(s, one, [["mgoctopus", c - 3, 20], ["donut", c + 9, 24], ["cone", c - 11, 25]])
		"harbor": _all(s, one, [["mgpirate", c - 3, 21], ["buoys", c + 7, 24]])
		"western", "log": _all(s, one, [["wagon", c - 11, 22], ["totem", c + 9, 24], ["logbars", c - 3, 22]])
		"farm": _all(s, one, [["hayround", c - 10, 24], ["hayround", c + 8, 23], ["pumpkins", c - 1, 22]])
		_: _all(s, one, [["monkeybars", c - 8, 20], ["seesaw", c + 3, 21], ["tirerow", c - 3, 40]])
	_all(s, one, [["swings", d - 3, 13], ["merrygo", d - 7, 38], ["springhorse", d + 1, 37], ["springhorse", d + 4, 39], ["springhorse", d + 1, 41], ["seesaw", d - 3, 46], ["pzbench", _m(one, 9, 6), 12], ["pzbench", _m(one, 9, 6), 47], ["pzbench", _m(one, 54, 6), 28], ["gazebo", _m(one, 22, 5), 49], ["picnic", _m(one, 11, 4), 7]])
	Amenity.piles(s, one, [[_m(one, 14, 1), 9, {"juice": 2, "food": 1}], [d, 19, {"harmonica": 1}], [_m(one, 25, 1), 47, {"bandage": 1, "water": 1}], [_m(one, 47, 1), 33, {"can": 1}]])
	Amenity.note(s, one, _m(one, 16, 1), 12, NOTES_PLAY, 0)
	Amenity.note(s, one, d + 5, 17, NOTES_PLAY, 1)
	Amenity.note(s, one, 35, 50, NOTES_PLAY, 2)
	Leisure.woods(s, rng, one, 0.07, 0)
	Amenity.litter(s, rng, one, Rect2i(9, 4, 52, 50), 8, ["trash", "trash", "blood"])
	Amenity.foes(s, rng, one, Rect2i(9, 8, 52, 46), 8, 0.35)


# ---------------------------------------------------------------- 공동묘지 (128×128칸)

static func _graves(one: Dictionary) -> Dictionary:
	var mood := Amenity.mood(one)
	var k := Amenity.dress(one)
	var way: int = {"hanok": Stations.PLAZA, "western": Shells.MUD, "log": Shells.MUD, "garden": Shells.MUD, "jazz": Stations.PLATFORM}.get(mood, Stations.BALLAST)
	var out := {"blocks": [], "doors": [], "walls": [], "posts": [], "signs": [], "floors": [[Rect2i(0, 0, 128, 128), Leisure.DUST if mood == "western" else Airport.GRASS]], "marks": []}
	var f: Array = out["floors"]
	f.append_array([[Rect2i(61, 0, 6, 104), way], [Rect2i(10, 44, 108, 4), way], [Rect2i(10, 84, 108, 4), way], [Rect2i(8, 20, 3, 100), way], [Rect2i(118, 20, 3, 100), way], [Rect2i(8, 18, 113, 3), way], [Rect2i(68, 4, 34, 14), way]])
	Leisure.oval(f, 70.0, 106.0, 15.0, 13.0, way)
	if mood == "jazz":                         # 납골당 사이의 골목
		for r in PLOTS:
			f.append([r, Stations.PLATFORM])
	if mood == "harbor":                       # 바다 쪽 끝은 물에 깎였어요
		Leisure.oval(f, 118.0, 122.0, 26.0, 15.0, Schools.SAND)
		Leisure.oval(f, 122.0, 126.0, 25.0, 14.0, Harbor.WATER)
	var desk := Rect2i(76, 7, 15, 10)
	f.append([desk, Stations.PLATFORM])
	out["blocks"].append(_body(k, desk, 122.0, Schools.roof_of(k[0], 1)))
	out["doors"].append_array([Rect2i(76, 11, 1, 3), Rect2i(82, 16, 3, 1)])
	Amenity.word(out, "gv_desk", 83.5, 7.0, 102.0, 7.0, "3a4038")
	out["blocks"].append({"r": Rect2i(55, 2, 18, 2), "z": 184.0, "lift": 36.0, "roof": "flat", "rise": 0.0, "step": Vector2i(17, 1), "post": "4a4640" if mood in ["rust", "glass"] else k[6], "stout": true, "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": ["3a3a38", k[6]]})
	Amenity.word(out, {"hanok": "gv_hanok", "garden": "gv_tree"}.get(mood, "gv_gate"), 64.0, 2.0, 170.0, 11.0, "2a2c2a")
	return out


static func _lay_graves(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var mood := Amenity.mood(one)
	var t: Array = TOMBS.get(mood, TOMBS["clap"])
	# 앞과 옆을 두른 담. 군데군데 쓰러졌어요
	for r: Rect2i in [Rect2i(6, 4, 47, 1), Rect2i(75, 4, 47, 1), Rect2i(5, 5, 1, 58), Rect2i(5, 68, 1, 55), Rect2i(122, 5, 1, 50), Rect2i(122, 60, 1, 40)]:
		Airport._strip(s, one, r, "F")
	# 길 끝의 큰 것. 구역의 이음매(64)에 걸리지 않게 조금 오른쪽에 서요
	match mood:
		"hanok": _all(s, one, [["gvmound", 67, 104], ["gvpost", 65, 101], ["gvpost", 75, 101], ["gvstele", 60, 104], ["stonelamp", 64, 98], ["stonelamp", 76, 98], ["pavilion", 78, 106]])
		"garden": _all(s, one, [["fountain", 67, 102], ["rosebed", 56, 100], ["rosebed", 77, 100], ["pzbench", 56, 108], ["pzbench", 75, 108]])
		"western": _all(s, one, [["deadtree", 70, 105], ["wagon", 58, 101], ["gvopen", 74, 102], ["gvopen", 60, 106]])
		"rust": _all(s, one, [["founder", 69, 104], ["gvangel", 60, 103], ["gvangel", 76, 103]])
		"log": Amenity.put(s, one, "chapelruin", 65, 100)
		"alpine": _all(s, one, [["gvangel", 69, 104], ["logpile", 58, 106], ["pzbench", 76, 106]])
		_: _all(s, one, [["gvmauso", 66, 103], ["gvangel", 60, 101], ["gvangel", 78, 101]])
	var big: Array = Themes.SIZE[t[0][0]]
	for r in PLOTS:
		var v := r.position.y - int(t[2])
		while true:
			v += int(t[2])
			if v < 64 and v + int(big[1]) > 64:      # 이음매에 걸리는 줄은 그 너머에서
				v = 64
			if v + int(big[1]) > r.end.y:
				break
			for u in range(r.position.x, r.end.x - int(big[0]) + 1, int(t[1])):
				var c := Vector2i(Airport.spot(one, u + 0.5, v + 0.5).floor())
				if not s.has(c):
					continue
				var h := Region._hash(c.x, c.y)       # 구역마다 따로 지어도 늘 같은 자리
				if (h % 100) / 100.0 >= float(t[3]):
					continue
				if h % 43 == 0 and mood != "jazz" and Amenity.put(s, one, "gvopen", u, v):     # 안에서 파헤친 무덤
					Airport._foe(s, one, u + 1, v - 1, "walker")
				else:
					Amenity.put(s, one, t[0][(h >> 7) % t[0].size()], u, v)
	_all(s, one, [["filewall", 80, 14], ["partshelf", 84, 8], ["pzbench", 95, 8], ["pzbench", 50, 14], ["toiletbox", 98, 13]])
	Airport._car(s, rng, one, "van", 72, 13, Vector2(0.1, 1), 0.3)
	Airport._car(s, rng, one, "any", 95, 15, Vector2(1, 0), 0.4)
	Amenity.piles(s, one, [[88, 10, {"scrap": 2, "plank": 1}], [79, 9, {"candle": 4, "lighter": 1}], [88, 15, {"water": 1, "soju": 2}], [62, 98, {"candle": 2}], [52, 86, {"plank": 3}]])
	Amenity.note(s, one, 86, 12, NOTES_GRAVES, 0)
	Amenity.note(s, one, 60, 50, NOTES_GRAVES, 1)
	Amenity.note(s, one, 66, 92, NOTES_GRAVES, 2)
	Leisure.woods(s, rng, one, t[4], 4 if mood in ["garden", "log", "alpine", "campus", "hanok"] else 0)
	if mood == "western":
		for i in 14:
			Airport._put_as(s, one, "cactus", rng.randi_range(8, 118), rng.randi_range(22, 118), Vector2i.ONE)
	Amenity.litter(s, rng, one, Rect2i(8, 6, 110, 110), 8, ["trash", "blood"])
	Amenity.foes(s, rng, one, Rect2i(10, 22, 108, 98), 7, 0.45)


# ---------------------------------------------------------------- 수영장

static func swim_of(one: Dictionary) -> String:
	return "dry" if one["name"] == "헤이즐턴" else SWIM.get(Amenity.mood(one), "town")


static func _swim(one: Dictionary) -> Dictionary:
	var how := swim_of(one)
	var k := Amenity.dress(one)
	var out := Amenity.blank(TILE if how == "hall" else Stations.PLAZA if how == "lido" else Airport.GRASS)
	var b: Array = out["blocks"]
	var f: Array = out["floors"]
	if how == "hall":
		var hall := Rect2i(10, 13, 50, 42)
		var rust := Amenity.mood(one) == "rust"
		f.append_array([[Rect2i(7, 0, 57, 13), Stations.PLAZA], [hall, TILE], [Rect2i(18, 30, 34, 16), POOLW]])
		b.append(_body(k, hall, 190.0, {"inner": "bcd8de"}.merged({"roof": "saw_u", "n": 5, "rise": 60.0} if rust else {"roof": "vault_v", "n": 1, "rise": 110.0, "skin": "glassband", "tone": ["e8ecee", "3a7a94"]}, true)))
		b.append(_body(k, Rect2i(10, 13, 50, 10), 210.0 if rust else 170.0, {"over": true}))
		b.append(_awning(k, Rect2i(27, 9, 14, 4), 122.0, 14.0, "2a8ab0"))
		out["walls"].append_array([Rect2i(11, 22, 48, 1), Rect2i(24, 14, 1, 8), Rect2i(45, 14, 1, 8)])
		out["doors"].append_array([Rect2i(31, 13, 6, 1), Rect2i(24, 17, 1, 2), Rect2i(45, 17, 1, 2), Rect2i(16, 22, 3, 1), Rect2i(51, 22, 3, 1), Rect2i(33, 22, 3, 1), Rect2i(59, 47, 1, 2)])
		Amenity.word(out, "sw_hall", 34.0, 9.0, 120.0, 12.0, "14506e")
		return Amenity.keep(out)
	var house := Rect2i(9, 43, 24, 11)
	var water := POOL if how == "dry" else POOLW
	match how:
		"park":
			f.append([Rect2i(7, 0, 57, 57), Schools.SAND if Amenity.mood(one) == "diner" else Stations.PLAZA])
			Leisure.oval(f, 24.0, 25.0, 15.0, 11.0, TILE)
			Leisure.oval(f, 47.0, 28.0, 14.0, 13.0, TILE)
			Leisure.oval(f, 24.0, 25.0, 13.0, 9.0, water)
			Leisure.oval(f, 47.0, 28.0, 12.0, 11.0, water)
			f.append_array([[Rect2i(32, 24, 8, 5), water], [Rect2i(34, 18, 4, 12), TILE]])
			Leisure.oval(f, 21.0, 25.0, 2.6, 2.4, Airport.GRASS)
		"lido":
			house = Rect2i(9, 42, 52, 12)
			f.append_array([[Rect2i(12, 11, 46, 20), TILE], [Rect2i(15, 14, 40, 14), water]])
			Leisure.oval(f, 15.0, 21.0, 5.0, 7.0, water)
			Leisure.oval(f, 55.0, 21.0, 5.0, 7.0, water)
		"sea":
			f.append([Rect2i(7, 0, 57, 57), Schools.SAND])
			f.append_array([[Rect2i(8, 6, 54, 4), Leisure.DECK], [Rect2i(31, 0, 6, 8), Leisure.DECK]])
			Leisure.oval(f, 34.0, 25.0, 25.0, 13.0, Stations.PLATFORM)
			Leisure.oval(f, 27.0, 24.0, 15.0, 10.0, water)
			Leisure.oval(f, 45.0, 27.0, 12.0, 9.0, water)
		_:
			f.append_array([[Rect2i(32, 0, 6, 12), Stations.PLAZA], [Rect2i(11, 11, 48, 21), TILE], [Rect2i(14, 14, 29, 14), water], [Rect2i(14, 32, 14, 11), TILE]])
			Leisure.oval(f, 51.0, 21.0, 5.5, 6.0, water)
	var roof: Dictionary = {"park": {"roof": "wave_u", "n": 12, "rise": 24.0}, "lido": {"roof": "flat"}, "sea": {"roof": "gable_u", "rise": 60.0}}.get(how, {"roof": "gable_u", "rise": 58.0})
	f.append([house, TILE])
	b.append(_body(k, house, 124.0, {"inner": "bcd8de"}.merged(roof, true)))
	if how == "lido":
		b.append(_body(k, Rect2i(29, 42, 12, 12), 230.0, {"over": true}))
		b.append(_body(k, Rect2i(32, 43, 6, 8), 330.0, {"over": true, "roof": "dome", "rise": 40.0}))
	b.append(_awning(k, Rect2i(26, 2, 18, 2), 158.0, 34.0, "2a8ab0"))
	var mid := house.position.x + house.size.x / 2
	out["walls"].append(Rect2i(mid, house.position.y + 1, 1, house.size.y - 2))
	out["doors"].append_array([Rect2i(mid - 6, house.position.y, 3, 1), Rect2i(mid + 4, house.position.y, 3, 1)])
	Amenity.word(out, "sw_" + how, 35.0, 2.0, 146.0, 12.0, "14506e")
	Amenity.word(out, "sw_room", mid + 0.5, house.position.y, 102.0, 6.0, "14506e")
	return Amenity.keep(out)


static func _lay_swim(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var how := swim_of(one)
	var mood := Amenity.mood(one)
	if how == "hall":
		for i in 4:
			Amenity.stand(s, one, "startblock", 53, 31 + i * 4)
		_all(s, one, [["frontdesk", 27, 18], ["gearrack", 12, 15], ["gearrack", 12, 20], ["showerwall", 12, 24], ["gearrack", 47, 15], ["gearrack", 47, 20], ["showerwall", 54, 24], ["lifechair", 34, 47], ["lifechair", 34, 27], ["poolladder", 20, 29], ["poolladder", 49, 29],
			["bleacher", 13, 50], ["bleacher", 27, 50], ["bleacher", 41, 50], ["chlorine", 54, 50], ["pzbench", 14, 7], ["pzbench", 47, 7], ["bikerack", 20, 3], ["trophycase", 38, 15]])
		Amenity.piles(s, one, [[21, 18, {"soap": 3}], [56, 18, {"a:jacket": 1}], [42, 18, {"juice": 2, "money": 12}], [30, 48, {"bandage": 2}], [57, 48, {"disinfect": 2}]])
		Amenity.note(s, one, 32, 26, NOTES_SWIM, 0)
		Amenity.note(s, one, 53, 18, NOTES_SWIM, 1)
		Amenity.note(s, one, 26, 48, NOTES_SWIM, 2)
		Amenity.foes(s, rng, one, Rect2i(12, 15, 46, 7), 5, 0.4)
		Amenity.foes(s, rng, one, Rect2i(12, 24, 5, 26), 4, 0.4)
		Amenity.foes(s, rng, one, Rect2i(53, 24, 5, 26), 4, 0.4)
	else:
		for r: Rect2i in [Rect2i(8, 3, 17, 1), Rect2i(45, 3, 17, 1), Rect2i(62, 4, 1, 24), Rect2i(62, 33, 1, 22), Rect2i(8, 55, 55, 1)]:
			Airport._strip(s, one, r, "F")
		var in_house := 43
		match how:
			"park":
				_all(s, one, [["bigslide", 40, 42], ["lifechair", 36, 36], ["palm", 20, 25], ["palm", 22, 26], ["lounger", 10, 37], ["lounger", 15, 37], ["lounger", 20, 37], ["lounger", 25, 37], ["parasol", 13, 38], ["parasol", 23, 38], ["lounger", 10, 11], ["lounger", 15, 11], ["parasol", 13, 10], ["foodstand", 52, 9], ["foodtable", 46, 9]])
				_all(s, one, [["bigsurf", 40, 9], ["cone", 57, 15]] if mood == "diner" else [["starsign", 40, 10], ["starsign", 57, 13], ["mgvolc", 56, 40]])
			"lido":
				in_house = 42
				_all(s, one, [["divetower", 33, 29], ["lifechair", 24, 30], ["lifechair", 45, 30], ["fountain", 12, 34], ["fountain", 53, 34], ["poolladder", 20, 29], ["poolladder", 50, 29], ["bandstand", 25, 35], ["lounger", 13, 9], ["lounger", 19, 9], ["lounger", 25, 9], ["lounger", 43, 9], ["lounger", 49, 9], ["parasol", 17, 9], ["parasol", 47, 9]])
			"sea":
				_all(s, one, [["tetra", 10, 14], ["tetra", 9, 22], ["tetra", 57, 17], ["stoneblocks", 37, 13], ["stoneblocks", 34, 38], ["tetra", 58, 32], ["lifechair", 40, 38], ["slipboat", 54, 38], ["canoe", 41, 47], ["buoys", 46, 50], ["lounger", 14, 39], ["lounger", 20, 39], ["parasol", 18, 39], ["poolladder", 27, 34]])
			_:
				_all(s, one, [["lifechair", 27, 29], ["poolladder", 17, 28], ["poolladder", 39, 28], ["lounger", 32, 36], ["lounger", 38, 36], ["lounger", 44, 36], ["parasol", 36, 36], ["parasol", 48, 36], ["foodtable", 50, 40], ["foodstand", 54, 34], ["swings", 40, 45], ["springhorse", 52, 48], ["springhorse", 56, 46]])
				if how == "dry":                  # 바닥이 드러난 수영장
					_all(s, one, [["trashheap1", 16, 16], ["wedge", 24, 19], ["wedge", 32, 23], ["tirerow", 34, 16]])
					Amenity.piles(s, one, [[22, 24, {"soju": 2, "glassbottle": 2}], [38, 20, {"battery": 1, "tape_d": 1}]])
					Amenity.foes(s, rng, one, Rect2i(15, 15, 27, 12), 9, 0.2)
				Airport._trees(s, rng, one, Rect2i(36, 38, 25, 16), 0.05)
		# 탈의실과 샤워실
		var u := 10
		_all(s, one, [["gearrack", u, in_house + 8], ["showerwall", u, in_house + 4], ["gearrack", 25 if how != "lido" else 40, in_house + 8], ["chlorine", 28 if how != "lido" else 54, in_house + 4], ["ticketbox", 38, 5], ["pzbench", 12, 6], ["pzbench", 50, 6]])
		Amenity.piles(s, one, [[u + 9, in_house + 7, {"soap": 2}], [24 if how != "lido" else 38, in_house + 4, {"disinfect": 1, "bandage": 1}], [40, 8, {"money": 9, "juice": 1}], [58, 11, {"water": 1, "food": 1}]])
		Amenity.note(s, one, 31, 6, NOTES_SWIM, 0)
		Amenity.note(s, one, u + 8, in_house + 3, NOTES_SWIM, 1)
		Amenity.note(s, one, 45, 38, NOTES_SWIM, 2)
		Amenity.foes(s, rng, one, Rect2i(9, 5, 52, 6), 5, 0.3)
		Amenity.foes(s, rng, one, Rect2i(9, 30, 52, 12), 7, 0.4)
	Amenity.litter(s, rng, one, Rect2i(9, 4, 52, 50), 10)
