class_name Icons
extends RefCounted
## 도시마다 하나씩 있는 커다란 랜드마크. 멀리서도 그 도시인 줄 알아보게 크고, 서로 하나도 겹치지 않아요. 애쉬포드에는 이미 꿈나라 랜드의 성이 있어요 (park.gd).
## 자리와 수는 amenity.gd의 표("icon"), 큰 그림은 tools/art/mark_props.gd(mark.png), 꼭대기에 오르는 일은 deeds.gd의 "lookout".
## 이 파일은 다른 스레드에서도 돌아가니 노드를 건드리면 안 돼요.

const SIGNS := {
	"am_icon_0": "하늘바늘 전망대", "am_icon_2": "큰바람 풍차", "am_icon_3": "제1 용광로", "am_icon_4": "숲의 심장", "am_icon_5": "하늘 동전", "am_icon_6": "구름문",
	"am_icon_7": "스톤크릭 대극장", "am_icon_8": "별지기 천문대", "am_icon_9": "안개 절벽 등대",
	"am_icon_10": "조가비 음악당", "am_icon_11": "거인의 장화", "am_icon_12": "물 위의 무도회장", "am_icon_13": "올드밀 큰물레", "am_icon_14": "황금 이삭 탑", "am_icon_15": "하얀 온천 계단",
	"am_icon_16": "사랑의 종탑", "am_icon_17": "둥근 지붕 도서관", "am_icon_18": "엘름허스트 구층탑", "am_icon_19": "하늘 귀", "am_icon_20": "은빛 점프대", "am_icon_21": "쌍둥이 냉각탑",
	"am_icontick": "매표소", "am_iconshop": "기념품",
}
## 도시 → [이름, 큰 그림, 그 자리(도면의 칸), 오르면 보이는 거리(구역), 승강기가 있는지, 오른 뒤의 글]
const LIST := {
	"그레이하버": ["하늘바늘 전망대", "mkneedle", Vector2i(27, 32), 15, true, "바늘 끝에서 도시가 손바닥만 하다. 불 꺼진 창이 별보다 많다"],
	"밀브룩": ["큰바람 풍차", "mkmill", Vector2i(24, 24), 10, false, "날개 틈으로 물길이 은실처럼 보인다. 찢어진 천이 귓가에서 운다"],
	"아이언턴": ["제1 용광로", "mkfurnace", Vector2i(22, 34), 9, false, "쇳물 자국이 굳은 발판 위다. 식은 굴뚝들이 이쪽을 보고 서 있다"],
	"파인릿지": ["숲의 심장", "", Vector2i.ZERO, 0, false, ""],
	"레드필드": ["하늘 동전", "mkwheel", Vector2i(15, 32), 12, true, "칸이 꼭대기에서 잠깐 멈춘다. 사막까지 이어진 길과 꺼진 간판이 다 보인다"],
	"노스게이트": ["구름문", "mkstair", Vector2i(35, 31), 9, false, "맨 위 누각의 난간에 기댄다. 검은 기와가 물결처럼 끝없이 이어진다"],
	"스톤크릭": ["스톤크릭 대극장", "", Vector2i.ZERO, 0, false, ""],
	"메이플턴": ["별지기 천문대", "mkdome", Vector2i(32, 25), 9, false, "망원경을 땅으로 돌렸다. 멀리 옥상에서 누가 손을 흔든 것 같다"],
	"포그헤이븐": ["안개 절벽 등대", "mklight", Vector2i(32, 30), 13, false, "안개 위로 머리를 내밀었다. 바다가 끝없이 비어 있다"],
	"샌디코브": ["조가비 음악당", "mkshell", Vector2i(24, 24), 0, false, ""],
	"웨스트엔드": ["거인의 장화", "mkboot", Vector2i(28, 27), 8, false, "장화 목 밖으로 고개를 내민다. 먼지 낀 큰길에 그림자들이 서 있다"],
	"레이크뷰": ["물 위의 무도회장", "mkswan", Vector2i(12, 27), 0, false, ""],
	"올드밀": ["올드밀 큰물레", "mkwater", Vector2i(26, 41), 7, false, "물받이 판을 밟고 올랐다. 물길이 어디서 와서 어디로 가는지 다 보인다"],
	"브라이어": ["황금 이삭 탑", "mksilos", Vector2i(24, 32), 11, false, "들판이 바둑판 같다. 곡식 냄새가 여기까지 올라온다"],
	"콜드워터": ["하얀 온천 계단", "mkpools", Vector2i(23, 34), 6, false, "맨발이 따뜻하다. 김 사이로 지붕들이 나타났다 사라진다"],
	"하츠빌": ["사랑의 종탑", "mkbell", Vector2i(10, 26), 8, false, "종 밑에 서니 바람 소리도 종소리 같다. 못이 정말 하트 모양이다"],
	"던모어": ["둥근 지붕 도서관", "mkstair", Vector2i(19, 40), 8, false, "둥근 지붕의 채광창을 열고 나왔다. 책장 같은 거리들이 가지런하다"],
	"엘름허스트": ["엘름허스트 구층탑", "mkstair", Vector2i(37, 34), 10, false, "아홉 층을 다 올랐다. 처마 끝 풍경이 발밑에서 운다"],
	"폭스런": ["하늘 귀", "mkdish", Vector2i(28, 28), 10, false, "접시 가장자리에 앉았다. 하늘을 듣던 자리에서 땅의 소리가 들린다"],
	"글렌데일": ["은빛 점프대", "mkjump", Vector2i(18, 38), 12, false, "출발선에 섰다. 발밑의 눈길이 도시까지 곧장 떨어진다"],
	"헤이즐턴": ["쌍둥이 냉각탑", "mkcool", Vector2i(9, 32), 10, false, "테두리를 따라 걷는다. 속은 까맣고, 옆 탑은 입을 벌린 채 무너져 있다"],
}
const NOTES := {
	"그레이하버": ["승강기 안내문\n\n전망대까지 43초.\n\n그 밑에 긁어 쓴 글씨: 계단으로 41분. 내려올 때는 셋이 둘이 되었다.", "소원 자물쇠의 꼬리표\n\n우리 둘이 여기 다시 오기.\n\n자물쇠는 잠겨 있고 열쇠는 없다."],
	"밀브룩": ["방앗간 주인의 장부\n\n밀 40자루, 호밀 12자루.\n마지막 줄: 바람은 아직 공짜다.", "풍차 안벽의 글씨\n\n날개를 세워 두면 놈들이 모른다.\n날개가 돌면 온 들판이 고개를 든다."],
	"아이언턴": ["교대 일지\n\n용광로는 한번 식으면 다시 못 켠다.\n마지막 조는 새벽 네 시까지 불을 지켰다.\n그리고 다 같이 껐다.", "작업모 안쪽의 이름\n\n일곱 개의 이름에 여섯 개의 줄.\n남은 이름 옆에 오늘 날짜가 매일 적혀 있다."],
	"파인릿지": ["온실의 표지판\n\n이 나무는 천 살입니다. 만지지 마세요.\n\n연필로: 이제 만져도 뭐라 할 사람이 없는데 아무도 안 만진다.", "정원사의 수첩\n\n유리가 깨진 날부터 새가 들어온다.\n비도 들어온다. 나무는 좋아하는 것 같다."],
	"레드필드": ["안전 요원의 무전 기록\n\n17번 칸에 손님이 있다.\n전기가 나갔다.\n17번 칸이 아직 손을 흔든다.\n17번 칸이 이제 안 흔든다.", "관람차 승차권\n\n한 바퀴 25분. 두 번 타면 반값.\n뒷면: 꼭대기에서 청혼할 것. 떨지 말 것."],
	"노스게이트": ["문루의 안내판\n\n이 문은 삼백 년 동안 두 번 닫혔습니다.\n\n먹으로 덧쓴 글씨: 세 번.", "수문장 옷 주머니의 쪽지\n\n교대식은 하루 세 번이었다.\n보는 사람이 없어도 오늘까지는 했다."],
	"스톤크릭": ["마지막 공연의 안내지\n\n제3막에서 주인공이 죽었다 살아납니다.\n\n객석 앞줄의 누군가 적었다. 연기가 아니었다.", "분장실 거울의 글씨\n\n막은 올라야 한다.\n막은 올라야 한다.\n막은 내려도 된다."],
	"메이플턴": ["관측 일지\n\n도시의 불이 꺼지고 나서 은하수가 보인다.\n좋은 소식은 이것뿐이다.", "학생의 숙제\n\n저 별의 빛은 사백 년 전에 떠났습니다.\n그러니까 별은 우리가 아직 잘 지내는 줄 압니다."],
	"포그헤이븐": ["등대지기의 일지\n\n오늘도 불을 켰다. 배는 없었다.\n오늘도 불을 켰다. 배는 없었다.\n오늘은 배가 있었다. 불을 껐다.", "우편함 속의 편지\n\n아버지, 섬에는 놈들이 없대요.\n안개가 걷히는 날 등대로 갈게요.\n\n봉투가 뜯기지 않았다."],
	"샌디코브": ["여름 음악회 안내지\n\n마지막 밤: 파도와 함께 듣는 자장가.\n\n뒷면에 적혀 있다. 놈들도 그 노래에는 가만히 서 있었다.", "무대 뒤의 쪽지\n\n조가비 속에서 말하면 백 걸음 밖까지 들린다.\n그러니 여기서는 울지 말 것."],
	"웨스트엔드": ["장화 여관의 숙박부\n\n코 방 둘, 뒤꿈치 방 하나, 목 방은 전망이 좋아 두 배.\n마지막 손님: 온 마을.", "보안관보의 메모\n\n울타리 문은 해 지면 닫는다.\n누가 두드려도 이름을 대기 전에는 안 연다.\n이름을 못 대면 그 이름을 적어 둔다."],
	"레이크뷰": ["무도회 초대장\n\n호수에 불이 켜지면 시작합니다.\n흰 옷을 입고 오세요.\n\n옷은 이제 희지 않다.", "악단장의 악보\n\n마지막 곡 위에 적혀 있다.\n끊지 말고 계속. 다들 춤추는 동안은 모른다."],
	"올드밀": ["물레 관리인의 달력\n\n기름칠하는 날마다 동그라미.\n동그라미가 끝난 날부터 물레가 울기 시작했다.", "맷돌 위의 글씨\n\n물은 쉬지 않는데 물레가 쉰다.\n고치려면 굴대에 낀 것부터 꺼내야 한다.\n아무도 꺼내려 하지 않는다."],
	"브라이어": ["곡물 탑 재고표\n\n3번 통: 밀. 4번 통: 밀. 5번 통: 사람들.\n5번 통은 안에서 잠갔다.", "농부의 쪽지\n\n온 도시가 겨울을 날 만큼 있다.\n온 도시가 없으니 나 혼자 백 년을 먹겠다."],
	"콜드워터": ["온천 안내판\n\n이 물은 만 년에 걸쳐 돌계단을 쌓았습니다.\n신발을 벗어 주세요.\n\n신발이 아주 많이 놓여 있다.", "요양객의 엽서\n\n여기 물에 담그면 다 낫는대.\n물린 데만 빼고."],
	"하츠빌": ["종탑의 규칙\n\n둘이 함께 줄을 당기면 평생 헤어지지 않습니다.\n\n줄에는 손때가 반들반들하다.", "난간에 묶인 편지\n\n약속한 시간에 종을 쳤어.\n네가 아니라 다른 것들이 왔어.\n그래도 내일 또 칠게."],
	"던모어": ["대출 기록 카드\n\n마지막으로 나간 책: 겨울나기, 매듭법, 상처 꿰매기.\n반납일은 지났다.\n연체료는 받지 않는다.", "사서의 쪽지\n\n조용히.\n농담이 아니다. 정말로 조용히."],
	"엘름허스트": ["탑의 안내판\n\n못을 하나도 쓰지 않고 지은 탑입니다.\n지진에도 태풍에도 서 있었습니다.\n\n칼로 새긴 글씨: 이번에도.", "층계에 놓인 쪽지\n\n한 층에 한 사람씩 지키기로 했다.\n1층이 조용하면 2층이 내려다본다.\n지금 나는 9층이다."],
	"폭스런": ["관측소의 기록\n\n별에서 오는 소리는 늘 잡음이었다.\n그날 처음으로 규칙적인 신호가 왔다.\n땅에서 온 것이었다. 구해 달라고.", "연구원의 메모\n\n접시를 도시 쪽으로 돌렸다.\n하루 듣고 다시 하늘로 돌렸다."],
	"글렌데일": ["대회 기록판\n\n1위 128미터.\n\n분필로: 그날 밤 여기서 뛰어내린 사람이 더 멀리 갔다. 살았으니까.", "코치의 수첩\n\n뛰기 전에는 아래를 보지 마라.\n지금은 이 말이 다르게 들린다."],
	"헤이즐턴": ["발전소의 경보 기록\n\n2호 탑 균열. 보고함.\n2호 탑 균열 커짐. 보고함.\n보고받을 사람이 없음. 적어 둠.", "벽의 낙서\n\n김이 안 나는 날이 오면 도망치라고 했다.\n김이 안 난 지 오래되었다."],
}


static func title(one: Dictionary) -> String:
	return LIST[one["name"]][0]


static func book(one: Dictionary) -> Dictionary:
	var out := Amenity.blank(Stations.PLAZA)
	var k := Amenity.dress(one)
	var body := {"r": Rect2i(18, 12, 30, 14), "z": 160.0, "roof": "flat", "rise": 0.0, "top": k[4], "tint": k[5], "trim": k[6], "skin": k[2], "tone": k[3], "inner": "d8d0bc"}
	var f: Array = out["floors"]
	var b: Array = out["blocks"]
	var add := func(x: int, y: int, w: int, h: int, more: Dictionary) -> void: b.append(body.merged({"r": Rect2i(x, y, w, h)}, true).merged(more, true))
	var on := func(x: int, y: int, w: int, h: int, more: Dictionary) -> void: b.append(body.merged({"r": Rect2i(x, y, w, h), "over": true}, true).merged(more, true))
	var porch := func(x: int, y: int, w: int, h: int, more: Dictionary) -> void:
		b.append({"r": Rect2i(x, y, w, h), "z": 140.0, "lift": 16.0, "roof": "flat", "rise": 0.0, "step": Vector2i(maxi(4, w / 4), maxi(3, h - 1)), "post": k[6], "stout": true, "top": k[4], "tint": k[5], "trim": k[6], "skin": "edge", "tone": [k[6], k[7]]}.merged(more, true))
	var word := func(u: float, v: float, z: float, wide: float, board: String) -> void: Amenity.word(out, "am_icon_%d" % one["look"], u, v, z, wide, board)
	match String(one["name"]):
		"그레이하버":                           # 유리 매표동 뒤로 바늘이 솟아요
			f.append_array([[Rect2i(9, 3, 16, 7), Airport.GRASS], [Rect2i(45, 3, 16, 7), Airport.GRASS], [Rect2i(9, 34, 14, 20), Airport.GRASS], [Rect2i(47, 34, 14, 20), Airport.GRASS], [Rect2i(17, 13, 36, 15), Stations.MARBLE]])
			add.call(17, 13, 36, 15, {"z": 130.0, "skin": "glassband"})
			on.call(20, 15, 30, 11, {"z": 176.0, "roof": "arch_u", "rise": 34.0, "top": "lead", "tint": "dfe6ea", "skin": "grid"})
			porch.call(25, 8, 20, 5, {"z": 112.0, "roof": "fly_u", "rise": 30.0})
			out["doors"].append_array([Rect2i(31, 13, 8, 1), Rect2i(31, 27, 8, 1)])
			out["walls"].append(Rect2i(42, 14, 1, 9))
			word.call(35.0, 13.0, 136.0, 17.0, "24465c")
			Amenity.word(out, "am_iconshop", 47.5, 13.0, 74.0, 5.0, "b3261e")
		"밀브룩":                               # 풍차와 곳간, 물레 못과 밀밭
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(30, 0, 5, 26), Stations.PLATFORM], [Rect2i(22, 21, 20, 22), Stations.PLATFORM], [Rect2i(42, 28, 6, 4), Stations.PLATFORM], [Rect2i(46, 20, 16, 22), Stations.PLATFORM], [Rect2i(9, 43, 36, 7), Harbor.WATER], [Rect2i(24, 43, 4, 7), Stations.PLATFORM], [Rect2i(24, 50, 4, 7), Stations.PLATFORM]])
			add.call(47, 21, 14, 20, {"z": 120.0, "roof": "gable_v", "rise": 120.0, "top": "tile", "skin": "timberframe", "tone": ["efe4cc", "5a3c28"]})
			out["doors"].append_array([Rect2i(47, 28, 1, 4), Rect2i(52, 21, 3, 1)])
			out["walls"].append(Rect2i(50, 33, 11, 1))
			word.call(54.0, 21.0, 128.0, 9.0, "2f5a8a")
		"아이언턴":                             # 용광로와 톱니 지붕의 주물 공장, 광재 더미
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.LOT], [Rect2i(10, 11, 36, 17), Stations.PLATFORM]])
			add.call(10, 11, 36, 17, {"z": 170.0, "roof": "saw_v", "n": 4, "rise": 70.0, "top": "tin", "tint": "7a6a5e", "skin": "arcade", "tone": ["7a4a3a", "262b2d"]})
			b.append({"r": Rect2i(49, 8, 13, 14), "z": 0.0, "roof": "mound", "rise": 130.0, "top": "trash", "tint": "5c5650", "trim": "4a4640", "skin": "edge", "tone": ["5c5650", "3c3834"], "solid": true})
			b.append({"r": Rect2i(8, 34, 11, 20), "z": 0.0, "roof": "mound", "rise": 110.0, "top": "trash", "tint": "6a5a4c", "trim": "4a4640", "skin": "edge", "tone": ["5c5650", "3c3834"], "solid": true})
			out["doors"].append_array([Rect2i(24, 11, 7, 1), Rect2i(30, 27, 6, 1), Rect2i(45, 17, 1, 4)])
			word.call(27.5, 11.0, 146.0, 15.0, "c8641e")
		"파인릿지":                             # 유리 돔 셋이 이어진 거대한 온실
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(33, 0, 5, 14), Stations.PLATFORM], [Rect2i(16, 14, 38, 38), Stations.PLATFORM], [Rect2i(20, 19, 11, 27), Airport.GRASS], [Rect2i(40, 19, 11, 27), Airport.GRASS], [Rect2i(31, 36, 9, 10), Airport.GRASS]])
			var glass := {"top": "glass", "tint": "8fc0b4", "skin": "grid", "tone": ["eef4ee", "5f9a8c"], "bone": "f2f6f0", "trim": "f2f6f0"}
			add.call(16, 14, 38, 38, glass.merged({"z": 70.0, "roof": "dome", "rise": 590.0}, true))
			on.call(8, 30, 17, 17, glass.merged({"z": 60.0, "roof": "dome", "rise": 280.0, "over": false}, true))
			on.call(46, 34, 17, 17, glass.merged({"z": 60.0, "roof": "dome", "rise": 280.0, "over": false}, true))
			porch.call(29, 9, 13, 5, {"z": 110.0, "roof": "arch_v", "rise": 60.0, "top": "green"})
			out["doors"].append_array([Rect2i(33, 14, 5, 1)])
			word.call(35.5, 9.0, 104.0, 9.0, "3a6a3c")
		"레드필드":                             # 네온 관람차와 카지노 같은 승강장
			f.append_array([[Rect2i(20, 12, 28, 13), Stations.MARBLE], [Rect2i(9, 44, 53, 11), Airport.LOT]])
			add.call(20, 12, 28, 13, {"z": 150.0, "skin": "deco", "tone": ["2a2630", "e84a9a"]})
			on.call(27, 13, 14, 11, {"z": 230.0, "roof": "fly_u", "rise": 60.0, "skin": "deco", "tone": ["2a2630", "d8a83a"]})
			porch.call(26, 7, 16, 5, {"z": 118.0, "roof": "fly_u", "rise": 40.0, "tone": ["e84a9a", "4ad8f0"]})
			out["doors"].append_array([Rect2i(31, 12, 6, 1), Rect2i(31, 24, 6, 1)])
			out["walls"].append(Rect2i(26, 13, 1, 7))
			word.call(34.0, 12.0, 164.0, 14.0, "8a1a5a")
			Amenity.word(out, "am_icontick", 23.0, 12.0, 82.0, 4.4, "d8303a")
		"노스게이트":                           # 돌로 쌓은 대 위의 세 겹 문루와 양쪽으로 뻗은 성벽, 네 귀의 망루
			f.append_array([[Rect2i(7, 0, 57, 57), Stations.PLAZA], [Rect2i(9, 3, 18, 14), Airport.GRASS], [Rect2i(44, 3, 18, 14), Airport.GRASS], [Rect2i(9, 42, 20, 13), Airport.GRASS], [Rect2i(42, 42, 20, 13), Airport.GRASS], [Rect2i(18, 20, 34, 19), Stations.PLATFORM]])
			var stone := {"skin": "palace", "tone": ["b4ac9a", "4a463e"], "top": "flat", "tint": "a8a08e", "trim": "8f8878"}
			var red := {"skin": "plaster", "tone": ["b8463a", "3f7a6a"], "roof": "giwa", "top": "giwa", "tint": "4a5058"}
			for e: Array in [[8, 25, 10, 10], [52, 25, 11, 10]]:
				add.call(e[0], e[1], e[2], e[3], stone.merged({"z": 190.0, "solid": true}, true))
			add.call(18, 20, 34, 19, stone.merged({"z": 250.0}, true))
			on.call(20, 22, 30, 15, red.merged({"z": 420.0, "rise": 130.0}, true))
			on.call(23, 24, 24, 11, red.merged({"z": 590.0, "rise": 110.0}, true))
			on.call(26, 26, 18, 8, red.merged({"z": 740.0, "rise": 190.0}, true))
			for e: Array in [[9, 26], [54, 26]]:      # 성벽 끝의 망루
				on.call(e[0], e[1], 8, 8, red.merged({"z": 330.0, "rise": 120.0}, true))
			out["doors"].append_array([Rect2i(31, 20, 8, 1), Rect2i(31, 38, 8, 1)])
			word.call(35.0, 20.0, 190.0, 10.0, "2a3a5a")
		"스톤크릭":                             # 구리 지붕의 대극장: 돌계단과 기둥, 둥근 지붕, 높은 무대 탑
			f.append_array([[Rect2i(11, 14, 48, 39), Stations.MARBLE], [Rect2i(20, 30, 30, 12), Stations.PLATFORM]])
			var stone := {"skin": "palace", "tone": ["dccfae", "2f3a40"], "top": "copper", "tint": "6f9a86", "trim": "efe4c8"}
			add.call(11, 14, 48, 39, stone.merged({"z": 290.0, "roof": "mansard", "rise": 90.0}, true))
			on.call(15, 40, 40, 12, stone.merged({"z": 620.0, "roof": "mansard", "rise": 80.0, "skin": "deco", "tone": ["dccfae", "7a2430"]}, true))
			on.call(20, 17, 30, 23, stone.merged({"z": 400.0, "roof": "mansard", "rise": 60.0, "skin": "arcade"}, true))
			on.call(24, 18, 22, 21, stone.merged({"z": 450.0, "roof": "dome", "rise": 230.0, "skin": "edge"}, true))
			on.call(33, 26, 4, 4, stone.merged({"z": 700.0, "roof": "spire", "rise": 110.0, "top": "gold", "tint": "e0b040", "skin": "ribs2"}, true))
			for x: int in [11, 51]:
				on.call(x, 14, 8, 9, stone.merged({"z": 400.0, "roof": "dome", "rise": 90.0}, true))
			porch.call(21, 8, 28, 6, {"z": 262.0, "lift": 40.0, "roof": "gable_v", "rise": 90.0, "step": Vector2i(4, 5), "post": "efe4c8", "tone": ["dccfae", "b0a488"]})
			out["walls"].append_array([Rect2i(12, 24, 46, 1), Rect2i(19, 25, 1, 27), Rect2i(50, 25, 1, 27)])
			out["doors"].append_array([Rect2i(24, 14, 4, 1), Rect2i(33, 14, 4, 1), Rect2i(42, 14, 4, 1), Rect2i(27, 24, 3, 1), Rect2i(40, 24, 3, 1), Rect2i(19, 44, 1, 3), Rect2i(50, 44, 1, 3), Rect2i(14, 24, 2, 1), Rect2i(54, 24, 2, 1)])
			word.call(35.0, 8.0, 240.0, 14.0, "7a2430")
		"메이플턴":                             # 언덕 위의 돔과 붉은 벽돌 별관
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(40, 0, 6, 26), Stations.PLATFORM], [Rect2i(29, 22, 28, 28), Stations.PLATFORM], [Rect2i(10, 18, 18, 30), Stations.MARBLE], [Rect2i(28, 34, 4, 5), Stations.PLATFORM]])
			add.call(10, 18, 18, 30, {"z": 170.0, "roof": "hip", "rise": 60.0, "skin": "palace"})
			on.call(12, 20, 9, 9, {"z": 330.0, "roof": "dome", "rise": 140.0, "top": "lead", "tint": "c8d2d6", "skin": "tower"})
			out["doors"].append_array([Rect2i(27, 34, 1, 4), Rect2i(17, 18, 4, 1)])
			out["walls"].append_array([Rect2i(11, 31, 11, 1)])
			word.call(19.0, 18.0, 142.0, 14.0, "9a2a22")
		"포그헤이븐":                           # 등대와 등대지기의 집, 바위와 바람에 누운 풀
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(38, 0, 5, 32), Stations.PLATFORM], [Rect2i(23, 24, 16, 4), Stations.PLATFORM], [Rect2i(10, 18, 15, 18), Stations.PLATFORM]])
			add.call(10, 18, 15, 18, {"z": 120.0, "roof": "gable_v", "rise": 110.0, "top": "slate", "tint": "a83024", "skin": "planks", "tone": ["f0f2f0", "2f4a5a"]})
			on.call(12, 26, 3, 3, {"z": 290.0, "skin": "ribs2", "tone": ["8a5a4a", "6a4438"]})
			out["doors"].append_array([Rect2i(24, 25, 1, 3), Rect2i(16, 18, 2, 1)])
			out["walls"].append(Rect2i(11, 28, 10, 1))
			word.call(17.0, 18.0, 128.0, 11.0, "2f5a74")
		"샌디코브":                             # 바닷가의 조가비 무대와 객석, 물결 지붕의 매점
			f.append_array([[Rect2i(7, 0, 57, 57), Stations.PLATFORM], [Rect2i(9, 3, 20, 14), Airport.GRASS], [Rect2i(42, 3, 20, 14), Airport.GRASS], [Rect2i(9, 44, 12, 11), Airport.GRASS], [Rect2i(50, 44, 12, 11), Airport.GRASS]])
			add.call(48, 20, 13, 20, {"z": 120.0, "roof": "vault_v", "n": 3, "rise": 44.0, "top": "tin", "tint": "58b0b0", "skin": "plaster2", "tone": ["fbeee0", "e85a6a"]})
			out["doors"].append_array([Rect2i(48, 28, 1, 5), Rect2i(53, 20, 3, 1)])
			word.call(54.5, 20.0, 124.0, 9.0, "e85a6a")
			Amenity.word(out, "am_iconshop", 48.0, 30.0, 124.0, 5.0, "2f7a86", "w")
		"웨스트엔드":                           # 통나무 울타리 요새 한가운데의 장화
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.LOT], [Rect2i(31, 0, 7, 26), Stations.PLATFORM]])
			var log := {"skin": "timber", "tone": ["8a6038", "4a3220"], "top": "flat", "tint": "7a5432", "trim": "6a4628", "solid": true, "z": 112.0}
			for e: Array in [[12, 9, 19, 1], [38, 9, 19, 1], [12, 53, 45, 1], [12, 10, 1, 43], [56, 10, 1, 43]]:
				add.call(e[0], e[1], e[2], e[3], log)
			for e: Array in [[10, 7], [53, 7], [10, 50], [53, 50]]:      # 네 귀의 망루
				add.call(e[0], e[1], 6, 6, log.merged({"z": 230.0, "roof": "hip", "rise": 70.0, "top": "tin", "tint": "8a5a3a"}, true))
			porch.call(30, 7, 9, 4, {"z": 176.0, "lift": 20.0, "step": Vector2i(8, 3), "post": "6a4628", "top": "flat", "tint": "7a5432", "tone": ["8a6038", "4a3220"]})
			add.call(15, 14, 13, 10, {"z": 110.0, "roof": "gable_v", "rise": 60.0})
			add.call(42, 14, 12, 10, {"z": 110.0, "roof": "gable_v", "rise": 60.0})
			out["doors"].append_array([Rect2i(27, 18, 1, 3), Rect2i(42, 18, 1, 3)])
			word.call(34.5, 7.0, 170.0, 10.0, "a83a22")
		"레이크뷰":                             # 못 위에 뜬 유리 무도회장
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(9, 13, 53, 43), Harbor.WATER], [Rect2i(33, 0, 5, 21), Stations.PLATFORM], [Rect2i(24, 19, 34, 31), Stations.PLATFORM], [Rect2i(11, 26, 12, 9), Stations.PLATFORM], [Rect2i(22, 29, 3, 3), Stations.PLATFORM]])
			add.call(26, 21, 30, 27, {"z": 170.0, "roof": "hip", "rise": 60.0, "skin": "grid", "tone": ["ffffff", "4a7a94"], "top": "slate"})
			on.call(32, 26, 18, 17, {"z": 300.0, "roof": "dome", "rise": 150.0, "top": "lead", "tint": "c8d6dc", "skin": "arcade", "tone": ["ffffff", "4a7a94"]})
			on.call(39, 33, 4, 4, {"z": 480.0, "roof": "spire", "rise": 90.0, "top": "gold", "tint": "e0b84a", "skin": "ribs2", "tone": ["ffffff", "c8b070"]})
			porch.call(31, 17, 9, 4, {"z": 130.0, "roof": "arch_v", "rise": 40.0})
			out["doors"].append_array([Rect2i(33, 21, 5, 1), Rect2i(26, 33, 1, 3)])
			word.call(35.5, 17.0, 126.0, 10.0, "3a6a9a")
		"올드밀":                               # 돌과 나무의 제분소, 물길과 큰 물레
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(32, 0, 5, 20), Stations.PLATFORM], [Rect2i(20, 17, 30, 23), Stations.PLATFORM], [Rect2i(9, 42, 17, 5), Harbor.WATER], [Rect2i(44, 42, 18, 5), Harbor.WATER], [Rect2i(25, 40, 20, 8), Stations.PLATFORM], [Rect2i(52, 14, 10, 28), Harbor.WATER]])
			add.call(22, 19, 26, 20, {"z": 190.0, "roof": "gable_u", "rise": 190.0, "skin": "timberframe"})
			on.call(26, 21, 8, 8, {"z": 380.0, "roof": "hip", "rise": 130.0, "skin": "timberframe"})
			out["doors"].append_array([Rect2i(32, 19, 5, 1), Rect2i(47, 30, 1, 3), Rect2i(33, 38, 4, 1)])
			out["walls"].append(Rect2i(38, 20, 1, 11))
			word.call(41.5, 19.0, 160.0, 11.0, "7a4632")
		"브라이어":                             # 곡물 탑과 붉은 헛간, 옥수수밭
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(32, 0, 6, 31), Airport.LOT], [Rect2i(20, 28, 42, 28), Airport.LOT], [Rect2i(38, 12, 5, 6), Stations.PLATFORM], [Rect2i(42, 8, 18, 17), Stations.PLATFORM]])
			add.call(42, 8, 18, 17, {"z": 150.0, "roof": "gable_u", "rise": 120.0, "top": "tin", "tint": "8a9094", "skin": "planks", "tone": ["a83a30", "f0e8d8"]})
			out["doors"].append_array([Rect2i(42, 13, 1, 5), Rect2i(50, 24, 5, 1)])
			word.call(51.0, 8.0, 150.0, 11.0, "a83a30")
		"콜드워터":                             # 욕장과 하얀 돌계단, 김이 나는 못
			f.append_array([[Rect2i(7, 0, 57, 57), Stations.PLATFORM], [Rect2i(9, 3, 18, 7), Airport.GRASS], [Rect2i(44, 3, 18, 7), Airport.GRASS], [Rect2i(10, 30, 11, 10), Harbor.WATER], [Rect2i(48, 30, 13, 10), Harbor.WATER], [Rect2i(10, 44, 11, 10), Harbor.WATER], [Rect2i(48, 44, 13, 10), Harbor.WATER], [Rect2i(20, 12, 31, 16), Stations.MARBLE]])
			add.call(20, 12, 31, 16, {"z": 150.0, "roof": "hip", "rise": 50.0, "skin": "arcade", "tone": ["eef0ea", "3f6a6a"], "top": "lead"})
			for u: int in [22, 40]:
				on.call(u, 15, 9, 9, {"z": 230.0, "roof": "dome", "rise": 110.0, "skin": "ribs2", "tone": ["eef0ea", "3f8a8a"], "top": "lead", "tint": "6fb0ac"})
			out["doors"].append_array([Rect2i(33, 12, 5, 1), Rect2i(33, 27, 5, 1)])
			out["walls"].append_array([Rect2i(30, 13, 1, 9), Rect2i(40, 13, 1, 9)])
			word.call(35.5, 12.0, 152.0, 11.0, "3a7a7a")
		"하츠빌":                               # 종탑과 하트 모양 못, 작은 찻집
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(32, 0, 6, 26), Stations.PLATFORM], [Rect2i(19, 25, 31, 30), Stations.PLATFORM], [Rect2i(9, 24, 12, 13), Stations.PLATFORM], [Rect2i(47, 6, 14, 14), Stations.MARBLE]])
			var wide: Array[Array] = [[4, 5], [2, 9], [1, 11], [0, 13], [0, 13], [0, 13]]      # 하트의 위쪽: 한쪽 볼록의 [어디서, 얼마나]
			for i in 6:
				f.append([Rect2i(21 + int(wide[i][0]), 28 + i, int(wide[i][1]), 1), Harbor.WATER])
				f.append([Rect2i(48 - int(wide[i][0]) - int(wide[i][1]), 28 + i, int(wide[i][1]), 1), Harbor.WATER])
			for i in 19:                        # 아래로 갈수록 좁아져요
				var half := int(round(13.5 * pow(1.0 - i / 19.0, 0.8)))
				f.append([Rect2i(34 - half, 34 + i, half * 2 + 1, 1), Harbor.WATER])
			add.call(47, 6, 14, 14, {"z": 120.0, "roof": "gable_v", "rise": 80.0, "top": "tile", "tint": "c8584a", "skin": "planks", "tone": ["fff4e4", "b8503a"]})
			out["doors"].append_array([Rect2i(47, 11, 1, 4), Rect2i(52, 6, 3, 1)])
			word.call(54.0, 6.0, 124.0, 10.0, "d83a4a")
		"던모어":                               # 큰 돔을 인 열람실과 네 귀의 탑
			f.append_array([[Rect2i(9, 3, 20, 6), Airport.GRASS], [Rect2i(42, 3, 20, 6), Airport.GRASS], [Rect2i(17, 13, 37, 34), Stations.MARBLE]])
			var stone := {"skin": "arcade", "tone": ["c8b494", "2c3438"], "top": "slate", "tint": "50565c", "trim": "e8dcc4"}
			add.call(17, 13, 37, 34, stone.merged({"z": 230.0, "roof": "mansard", "rise": 60.0}, true))
			on.call(22, 17, 27, 26, stone.merged({"z": 340.0, "skin": "grid"}, true))
			on.call(23, 18, 25, 24, stone.merged({"z": 350.0, "roof": "dome", "rise": 330.0, "top": "copper", "tint": "6f9a86", "skin": "edge"}, true))
			on.call(33, 28, 5, 5, stone.merged({"z": 700.0, "roof": "dome", "rise": 60.0, "skin": "ribs2", "top": "gold", "tint": "e0b84a"}, true))
			for e: Array in [[17, 13], [47, 13], [17, 40], [47, 40]]:
				on.call(e[0], e[1], 7, 7, stone.merged({"z": 330.0, "roof": "hip", "rise": 110.0, "skin": "tower"}, true))
			porch.call(26, 8, 19, 5, {"z": 210.0, "lift": 34.0, "roof": "gable_v", "rise": 70.0, "step": Vector2i(3, 4), "post": "e8dcc4", "tone": ["d8cbb4", "a89a80"]})
			out["doors"].append_array([Rect2i(32, 13, 7, 1), Rect2i(33, 46, 5, 1)])
			word.call(35.5, 8.0, 192.0, 12.0, "6a2430")
		"엘름허스트":                           # 아홉 겹의 나무 탑과 소나무 뜰
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(32, 0, 7, 20), Stations.PLATFORM], [Rect2i(20, 17, 31, 30), Stations.PLATFORM], [Rect2i(10, 46, 14, 9), Harbor.WATER]])
			var old := {"skin": "plaster", "tone": ["f0ece0", "6a3a26"], "roof": "giwa", "top": "giwa", "tint": "4a5054"}
			add.call(23, 20, 25, 24, old.merged({"z": 170.0, "rise": 70.0}, true))
			for i in range(1, 9):
				on.call(23 + i, 20 + i, 25 - i * 2, 24 - i * 2, old.merged({"z": 170.0 + i * 118.0, "rise": 56.0 if i < 8 else 150.0}, true))
			on.call(34, 31, 2, 2, old.merged({"z": 1240.0, "roof": "spire", "rise": 170.0, "top": "gold", "tint": "e0b84a", "skin": "ribs2", "tone": ["e0b84a", "a8842a"]}, true))
			out["doors"].append_array([Rect2i(33, 20, 5, 1), Rect2i(33, 43, 5, 1)])
			word.call(35.5, 20.0, 150.0, 9.0, "4a3a30")
		"폭스런":                               # 들판의 큰 접시와 납작한 관측소
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(17, 0, 5, 10), Airport.LOT], [Rect2i(36, 20, 5, 9), Airport.LOT], [Rect2i(10, 10, 30, 13), Stations.PLATFORM], [Rect2i(27, 27, 24, 24), Airport.LOT]])
			add.call(10, 10, 27, 12, {"z": 120.0, "skin": "glassband", "tone": ["d8d4c8", "2f6a5a"], "top": "flat", "tint": "a8a498"})
			on.call(12, 12, 10, 8, {"z": 190.0, "skin": "glassband", "tone": ["d8d4c8", "2f6a5a"], "top": "flat", "tint": "a8a498"})
			out["doors"].append_array([Rect2i(17, 10, 4, 1), Rect2i(36, 15, 1, 4)])
			out["walls"].append(Rect2i(25, 11, 1, 7))
			word.call(29.0, 10.0, 112.0, 9.0, "2f6a5a")
		"글렌데일":                             # 점프대와 산장
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.GRASS], [Rect2i(34, 0, 5, 36), Stations.PLATFORM], [Rect2i(12, 34, 48, 16), Stations.PLATFORM], [Rect2i(39, 18, 5, 4), Stations.PLATFORM], [Rect2i(43, 9, 18, 20), Stations.PLATFORM]])
			add.call(43, 9, 18, 20, {"z": 150.0, "roof": "gable_v", "rise": 170.0, "skin": "timberframe", "top": "slate"})
			on.call(45, 12, 3, 3, {"z": 340.0, "skin": "ribs2", "tone": ["8a8078", "6a6058"]})
			out["doors"].append_array([Rect2i(43, 18, 1, 4), Rect2i(50, 9, 4, 1)])
			out["walls"].append(Rect2i(48, 22, 12, 1))
			word.call(52.0, 9.0, 146.0, 11.0, "a02a24")
		"헤이즐턴":                             # 선 탑 하나, 무너진 탑 하나, 불 꺼진 터빈실
			f.append_array([[Rect2i(7, 0, 57, 57), Airport.LOT], [Rect2i(16, 10, 38, 17), Stations.PLATFORM]])
			add.call(16, 10, 38, 17, {"z": 180.0, "roof": "saw_v", "n": 4, "rise": 60.0, "skin": "arcade"})
			for e: Array in [[53, 9, 9, 13, 90.0]]:
				b.append({"r": Rect2i(e[0], e[1], e[2], e[3]), "z": 0.0, "roof": "mound", "rise": e[4], "top": "trash", "tint": "9a968a", "trim": "7a766c", "skin": "edge", "tone": ["7a766c", "55524a"], "solid": true})
			out["doors"].append_array([Rect2i(31, 10, 6, 1), Rect2i(26, 26, 5, 1), Rect2i(44, 26, 4, 1)])
			word.call(34.0, 10.0, 156.0, 12.0, "d08a28")
	return Amenity.keep(out)


static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var name: String = one["name"]
	var my: Array = LIST[name]
	if my[1] != "":
		Amenity.put(s, one, my[1], my[2].x, my[2].y)
	var put := func(list: Array) -> void:
		for e: Array in list:
			Amenity.put(s, one, e[0], e[1], e[2])
	var stand := func(list: Array) -> void:
		for e: Array in list:
			Amenity.stand(s, one, e[0], e[1], e[2])
	var texts: Array[String] = []
	texts.assign(NOTES[name])
	var notes: Array = []                       # 쪽지 두 장의 자리
	var inside := Rect2i(18, 14, 30, 10)        # 놈들이 모여 있는 안쪽
	match name:
		"그레이하버":
			put.call([["infodesk", 21, 18], ["queue", 30, 18], ["gateseat", 32, 23], ["mallshelf", 44, 16], ["mallshelf", 44, 20], ["photobooth", 39, 24], ["pzbed1", 12, 5], ["pzbed1", 53, 5], ["pzbench", 27, 5], ["pzbench", 37, 5], ["planterseat", 12, 27], ["planterseat", 54, 27], ["cart", 45, 9]])
			Amenity.piles(s, one, [[45, 24, {"juice": 2, "can": 1}], [22, 25, {"money": 24}], [29, 25, {"battery": 2}]])
			notes = [Vector2i(37, 25), Vector2i(25, 30)]
			inside = Rect2i(18, 14, 33, 12)
		"밀브룩":
			put.call([["wagon", 43, 24], ["pzbench", 24, 21], ["stallf", 37, 21], ["partshelf", 53, 38]])
			for i in 7:
				for j in 3:
					Amenity.put(s, one, "cornrow", 9 + i * 5 - (0 if i < 5 else -6), 5 + j * 4)
			Amenity.piles(s, one, [[58, 24, {"food": 3}], [59, 30, {"food": 2, "veg": 2}], [51, 36, {"nails": 6, "plank": 2}]])
			notes = [Vector2i(50, 30), Vector2i(42, 34)]
			inside = Rect2i(48, 22, 12, 18)
		"아이언턴":
			put.call([["crucible", 13, 14], ["crucible", 13, 21], ["press", 20, 23], ["press", 38, 22], ["partshelf", 37, 13], ["pzgear", 11, 3], ["container", 50, 26], ["rebarpile", 50, 31], ["hopper", 22, 51], ["hopper", 32, 51]])
			Amenity.piles(s, one, [[33, 14, {"scrap": 5}], [42, 25, {"part": 3}], [18, 26, {"scrap": 3, "part": 1}]])
			notes = [Vector2i(33, 24), Vector2i(20, 31)]
			inside = Rect2i(12, 13, 32, 13)
		"파인릿지":
			put.call([["supertree", 33, 38], ["supertree", 23, 24], ["supertree", 44, 24], ["rosebed", 32, 32], ["rosebed", 36, 32], ["rosebed", 24, 42], ["rosebed", 43, 42], ["pzbench", 31, 18], ["pzbench", 32, 48], ["planterseat", 9, 6], ["planterseat", 53, 6]])
			for r: Rect2i in [Rect2i(20, 29, 11, 12), Rect2i(40, 29, 11, 12), Rect2i(31, 43, 9, 3)]:
				Airport._trees(s, rng, one, r, 0.12)
			Airport._trees(s, rng, one, Rect2i(8, 1, 55, 9), 0.06)
			Amenity.piles(s, one, [[38, 30, {"veg": 4, "water": 2}], [21, 17, {"honey": 3}], [51, 48, {"veg": 2, "food": 1}]])
			notes = [Vector2i(39, 37), Vector2i(29, 17)]
			inside = Rect2i(22, 18, 28, 28)
		"레드필드":
			put.call([["tellerdesk", 21, 21], ["queue", 29, 16], ["showcase", 41, 15], ["showcase", 41, 19], ["popcorn", 38, 21], ["starsign", 12, 6], ["starsign", 55, 6], ["dice", 12, 12], ["dice", 54, 12], ["stallc", 10, 20], ["stallc", 54, 20], ["pzbench", 14, 27], ["pzbench", 44, 27], ["photobooth", 16, 17], ["pzbed1", 20, 3], ["pzbed1", 43, 3]])
			for i in 6:
				if rng.randf() < 0.6:
					Airport._car(s, rng, one, ["sports", "taxi", "any"][i % 3], 14 + i * 8, 49, Vector2(0, 1), 0.4)
			Amenity.piles(s, one, [[22, 19, {"money": 31}], [36, 23, {"juice": 2, "food": 1}], [45, 13, {"soju": 1}]])
			notes = [Vector2i(30, 22), Vector2i(34, 28)]
			inside = Rect2i(21, 13, 26, 11)
		"노스게이트":
			put.call([["haetae", 25, 12], ["haetae", 41, 12], ["stonelamp", 28, 6], ["stonelamp", 40, 6], ["stonelamp", 28, 47], ["stonelamp", 40, 47], ["jars", 21, 23], ["jars", 21, 25], ["trophycase", 21, 36], ["trophycase", 45, 36], ["showcase", 45, 23], ["showcase", 45, 27], ["showcase", 22, 29], ["pavilion", 14, 46], ["pavilion", 51, 46]])
			for r: Rect2i in [Rect2i(10, 4, 14, 12), Rect2i(47, 4, 14, 12), Rect2i(20, 43, 8, 11), Rect2i(43, 43, 7, 11)]:
				Airport._trees(s, rng, one, r, 0.07)
			Amenity.piles(s, one, [[42, 32, {"honey": 2, "food": 2}], [27, 22, {"candle": 3}], [49, 33, {"nails": 5}]])
			notes = [Vector2i(30, 28), Vector2i(41, 30)]
			inside = Rect2i(20, 22, 30, 14)
		"스톤크릭":
			put.call([["mklyre", 31, 0], ["tellerdesk", 13, 17], ["showcase", 44, 19], ["planterseat", 29, 19], ["organ", 29, 47], ["piano", 25, 44], ["pzbench", 11, 10], ["pzbench", 53, 10], ["pzbed1", 20, 2], ["pzbed1", 45, 2]])
			for j in 4:                         # 객석
				for u: int in [21, 39]:
					Amenity.put(s, one, "seatrow", u, 27 + j * 3)
			for v: int in [28, 32, 36]:         # 옆방: 분장실과 소품실
				Amenity.put(s, one, "partshelf", 12, v)
				Amenity.put(s, one, "clothrack", 53, v)
			Amenity.piles(s, one, [[15, 41, {"candle": 2, "wool": 3}], [55, 42, {"wool": 4}], [36, 45, {"soju": 1, "journal": 1}], [40, 22, {"money": 18, "juice": 1}]])
			notes = [Vector2i(34, 28), Vector2i(53, 48)]
			inside = Rect2i(20, 25, 30, 18)
		"메이플턴":
			put.call([["bookstack", 12, 33], ["bookstack", 12, 36], ["bookstack", 12, 39], ["readtable", 20, 42], ["chalkboard", 21, 20], ["labbench", 13, 24], ["labbench", 13, 27], ["trophycase", 21, 45], ["pzbench", 48, 20], ["pzbench", 32, 20], ["rosebed", 36, 8], ["rosebed", 47, 8], ["rosebed", 36, 14], ["rosebed", 47, 14]])
			for r: Rect2i in [Rect2i(9, 2, 28, 14), Rect2i(48, 2, 14, 18), Rect2i(9, 50, 53, 6), Rect2i(57, 22, 6, 30)]:
				Airport._trees(s, rng, one, r, 0.09)
			Amenity.piles(s, one, [[24, 27, {"battery": 2, "part": 1}], [12, 45, {"journal": 2}], [25, 23, {"water": 2}]])
			notes = [Vector2i(24, 39), Vector2i(30, 36)]
			inside = Rect2i(11, 20, 16, 26)
		"포그헤이븐":
			put.call([["foodtable", 12, 21], ["partshelf", 12, 33], ["genset", 19, 33], ["pzbench", 26, 22], ["wagon", 27, 14], ["stallf", 45, 16]])
			for e: Array in [["bed", 12, 30], ["stove", 21, 20], ["radio", 20, 30]]:
				if Traces.THINGS.has(e[0]):
					Airport._drop(s, one, e[0], e[1], e[2])
			Airport._trees(s, rng, one, Rect2i(9, 2, 27, 13), 0.03)
			Airport._trees(s, rng, one, Rect2i(9, 44, 20, 11), 0.05)
			Amenity.piles(s, one, [[22, 23, {"can": 3, "water": 2}], [17, 32, {"candle": 2, "soju": 1}], [20, 27, {"fuel": 1, "battery": 1}]])
			notes = [Vector2i(19, 24), Vector2i(40, 27)]
			inside = Rect2i(11, 19, 13, 16)
		"샌디코브":
			put.call([["piano", 14, 24], ["foodcounter", 50, 22], ["popcorn", 50, 36], ["pzbed1", 11, 5], ["pzbed1", 55, 5], ["cart", 45, 22], ["stallc", 40, 5], ["planterseat", 10, 34], ["pzbench", 30, 20]])
			var from := 41 if int(one["face"]) < 2 else 11      # 조가비는 늘 화면 앞쪽으로 입을 벌려요. 객석도 그쪽에
			for j in 4:
				for u: int in [23, 36]:
					Amenity.put(s, one, "seatrow", u, from + j * 3)
			for e: Array in [[43, 42], [46, 46], [20, 20], [16, 38], [47, 52]]:
				Amenity.put(s, one, "parasol", e[0], e[1])
			Airport._trees(s, rng, one, Rect2i(9, 3, 20, 14), 0.06)
			Airport._trees(s, rng, one, Rect2i(42, 3, 20, 14), 0.06)
			Amenity.piles(s, one, [[51, 32, {"juice": 4}], [58, 33, {"can": 2, "food": 2}], [21, 39, {"money": 9, "soju": 1}]])
			notes = [Vector2i(52, 29), Vector2i(26, 21)]
			inside = Rect2i(49, 21, 11, 18)
		"웨스트엔드":
			put.call([["frontdesk", 17, 15], ["showcase", 49, 15], ["partshelf", 47, 21], ["wagon", 18, 30], ["wagon", 47, 42], ["totem", 28, 13], ["totem", 41, 13], ["jars", 20, 48], ["pzbench", 30, 40], ["stallf", 44, 33], ["windpump", 17, 44]])
			Amenity.piles(s, one, [[24, 21, {"soju": 2, "money": 15}], [51, 20, {"plank": 4, "nails": 8}], [22, 46, {"food": 2, "water": 2}], [51, 47, {"honey": 1, "jerky": 2}]])
			notes = [Vector2i(20, 21), Vector2i(43, 27)]
			inside = Rect2i(16, 15, 11, 8)
			Amenity.foes(s, rng, one, Rect2i(14, 26, 40, 24), 7, 0.3)
		"레이크뷰":
			put.call([["piano", 29, 42], ["foodcounter", 44, 23], ["foodtable", 28, 24], ["foodtable", 50, 28], ["foodtable", 50, 34], ["foodtable", 50, 40], ["foodtable", 28, 36], ["airplanter", 33, 45], ["airplanter", 42, 45], ["canoe", 16, 24], ["pzbed1", 26, 3], ["pzbed1", 41, 3], ["pzbench", 26, 9], ["pzbench", 41, 9]])
			Airport._trees(s, rng, one, Rect2i(9, 1, 22, 11), 0.08)
			Airport._trees(s, rng, one, Rect2i(41, 1, 21, 11), 0.08)
			Amenity.piles(s, one, [[47, 26, {"fruitwine": 2, "cheese": 1}], [35, 43, {"candle": 3}], [53, 45, {"soju": 2, "food": 1}]])
			notes = [Vector2i(36, 23), Vector2i(34, 42)]
			inside = Rect2i(28, 23, 26, 22)
		"올드밀":
			put.call([["hopper", 25, 23], ["hopper", 25, 30], ["oven", 41, 22], ["partshelf", 40, 26], ["jars", 24, 27], ["jars", 24, 35], ["foodtable", 41, 33], ["wagon", 38, 15], ["wagon", 28, 15], ["pzbench", 26, 16], ["stallf", 41, 16]])
			Airport._trees(s, rng, one, Rect2i(9, 2, 21, 12), 0.09)
			Airport._trees(s, rng, one, Rect2i(9, 49, 53, 6), 0.09)
			Amenity.piles(s, one, [[36, 24, {"flour": 4}], [30, 34, {"grain": 5}], [45, 27, {"bread": 3}], [44, 36, {"honey": 1}]])
			notes = [Vector2i(37, 34), Vector2i(31, 27)]
			inside = Rect2i(23, 20, 24, 18)
		"브라이어":
			put.call([["hopper", 46, 11], ["partshelf", 52, 10], ["wagon", 45, 20], ["wagon", 56, 17], ["jars", 57, 22], ["pzbench", 33, 26], ["windpump", 28, 20], ["container", 53, 47], ["genset", 21, 30]])
			for i in 5:
				for j in 5:
					Amenity.put(s, one, "cornrow", 9 + i * 4, 4 + j * 4)
			Airport._car(s, rng, one, "van", 52, 33, Vector2(1, 0), 0.4)
			Amenity.piles(s, one, [[48, 16, {"grain": 6}], [54, 14, {"flour": 3, "fuel": 1}], [40, 45, {"grain": 4}], [58, 11, {"scrap": 3}]])
			notes = [Vector2i(47, 17), Vector2i(48, 35)]
			inside = Rect2i(44, 10, 14, 13)
		"콜드워터":
			put.call([["frontdesk", 31, 21], ["clothrack", 23, 14], ["clothrack", 43, 14], ["gateseat", 22, 24], ["gateseat", 43, 24], ["pzbench", 24, 30], ["pzbench", 40, 30], ["pzbench", 24, 53], ["pzbench", 40, 53], ["airplanter", 31, 14], ["pzbed1", 11, 5], ["pzbed1", 55, 5], ["stonelamp", 22, 41], ["stonelamp", 46, 41]])
			Airport._trees(s, rng, one, Rect2i(9, 3, 18, 7), 0.06)
			Airport._trees(s, rng, one, Rect2i(44, 3, 18, 7), 0.06)
			Amenity.piles(s, one, [[24, 18, {"soap": 3, "wool": 1}], [46, 18, {"soap": 1, "rosewater": 1}], [37, 25, {"water": 3}]])
			notes = [Vector2i(32, 30), Vector2i(41, 25)]
			inside = Rect2i(21, 13, 29, 14)
		"하츠빌":
			put.call([["foodcounter", 50, 16], ["foodtable", 49, 8], ["foodtable", 55, 8], ["pzbench", 24, 26], ["pzbench", 41, 26], ["pzbench", 22, 48], ["pzbench", 43, 48], ["rosebed", 21, 6], ["rosebed", 21, 10], ["rosebed", 21, 14], ["rosebed", 21, 18], ["rosebed", 43, 21], ["photobooth", 20, 23], ["flagset", 40, 22]])
			for r: Rect2i in [Rect2i(9, 2, 11, 20), Rect2i(9, 39, 9, 16), Rect2i(52, 24, 10, 30)]:
				Airport._trees(s, rng, one, r, 0.08)
			Amenity.piles(s, one, [[52, 13, {"cider": 2, "bread": 1}], [58, 14, {"honey": 2}], [42, 17, {"candle": 2, "juice": 1}]])
			notes = [Vector2i(33, 25), Vector2i(19, 25)]
			inside = Rect2i(48, 7, 12, 12)
		"던모어":
			put.call([["frontdesk", 31, 17], ["trophycase", 21, 15], ["trophycase", 45, 15]])
			for j in 5:                         # 한가운데 책상을 둘러싼 책장
				for u: int in [20, 45]:
					Amenity.put(s, one, "bookstack", u, 21 + j * 4)
			for e: Array in [[29, 24], [37, 24], [29, 30], [37, 30], [29, 36], [37, 36]]:
				Amenity.put(s, one, "readtable", e[0], e[1])
			put.call([["bookstack", 26, 43], ["bookstack", 40, 43], ["pzbed1", 13, 4], ["pzbed1", 53, 4], ["pzbench", 23, 10], ["pzbench", 47, 10], ["pzbench", 20, 51], ["pzbench", 44, 51]])
			Amenity.piles(s, one, [[28, 20, {"journal": 3}], [43, 28, {"candle": 2, "journal": 1}], [27, 41, {"can": 2, "water": 2}]])
			notes = [Vector2i(33, 21), Vector2i(35, 41)]
			inside = Rect2i(19, 15, 33, 30)
		"엘름허스트":
			put.call([["altar", 28, 38], ["jars", 25, 23], ["jars", 25, 25], ["trophycase", 25, 40], ["showcase", 42, 23], ["showcase", 42, 27], ["stonelamp", 29, 5], ["stonelamp", 40, 5], ["stonelamp", 29, 12], ["stonelamp", 40, 12], ["pavilion", 53, 46], ["pavilion", 12, 40], ["pzbench", 53, 22]])
			for r: Rect2i in [Rect2i(9, 2, 19, 34), Rect2i(43, 2, 19, 18), Rect2i(52, 25, 10, 19), Rect2i(26, 49, 25, 6)]:
				Airport._trees(s, rng, one, r, 0.1)
			Amenity.piles(s, one, [[29, 24, {"candle": 4}], [44, 32, {"food": 2, "kimchi": 1}], [27, 37, {"bandage": 2, "water": 1}]])
			notes = [Vector2i(33, 25), Vector2i(41, 39)]
			inside = Rect2i(25, 22, 21, 20)
		"폭스런":
			put.call([["wallscreen", 12, 20], ["mixdesk", 14, 16], ["labbench", 27, 12], ["labbench", 27, 17], ["partshelf", 12, 12], ["chalkboard", 32, 12], ["genset", 54, 30], ["trafo", 54, 36], ["pzbench", 41, 24]])
			Airport._trees(s, rng, one, Rect2i(41, 2, 21, 20), 0.04)
			Airport._trees(s, rng, one, Rect2i(9, 28, 17, 27), 0.04)
			Airport._car(s, rng, one, "any", 26, 5, Vector2(1, 0), 0.4)
			Amenity.piles(s, one, [[23, 14, {"battery": 3}], [33, 18, {"part": 3, "radio": 1}], [30, 15, {"juice": 2, "ramen": 1}]])
			notes = [Vector2i(22, 18), Vector2i(38, 25)]
			inside = Rect2i(12, 12, 23, 8)
		"글렌데일":
			put.call([["foodcounter", 48, 25], ["foodtable", 50, 13], ["foodtable", 55, 13], ["foodtable", 55, 17], ["partshelf", 45, 24], ["trophycase", 46, 10], ["pzbench", 24, 35], ["pzbench", 44, 35], ["flagset", 32, 32], ["flagset", 40, 32], ["stallf", 29, 33], ["stallc", 14, 34]])
			Airport._trees(s, rng, one, Rect2i(9, 2, 24, 28), 0.12)
			Airport._trees(s, rng, one, Rect2i(9, 51, 53, 5), 0.12)
			Amenity.piles(s, one, [[49, 18, {"jerky": 2, "cheese": 1}], [58, 27, {"can": 3}], [47, 15, {"wool": 3}], [16, 36, {"bandage": 2}]])
			notes = [Vector2i(47, 19), Vector2i(30, 35)]
			inside = Rect2i(45, 11, 14, 16)
		"헤이즐턴":
			put.call([["mkcoolb", 38, 32], ["genset", 19, 13], ["genset", 19, 19], ["pumpset", 24, 13], ["pumpset", 24, 19], ["pipebank", 38, 13], ["pipebank", 38, 19], ["trafo", 10, 12], ["trafo", 10, 19], ["partshelf", 47, 23]])
			for i in 3:
				Airport._car(s, rng, one, ["any", "van", "any"][i], 12 + i * 8, 5, Vector2(1, 0), 0.6)
			Amenity.piles(s, one, [[33, 23, {"part": 3}], [22, 24, {"scrap": 5}], [50, 14, {"carbattery": 1}], [30, 36, {"fuel": 1, "battery": 2}]])
			notes = [Vector2i(33, 17), Vector2i(31, 33)]
			inside = Rect2i(18, 12, 34, 13)
	for i in 2:
		Airport._drop(s, one, "note", notes[i].x, notes[i].y, {"text": texts[i]})
	Amenity.foes(s, rng, one, inside, 9, 0.4)
	Amenity.foes(s, rng, one, Rect2i(9, 1, 53, 10), 6)
	Amenity.litter(s, rng, one, inside, 8)
	Amenity.litter(s, rng, one, Rect2i(9, 1, 53, 54), 10)
