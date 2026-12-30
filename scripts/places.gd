class_name Places
extends RefCounted
## 특별한 장소들: 학교, 경찰서, 군부대, 공항, 항구...
## region.gd가 지도를 만들 때 어느 구역에 어떤 장소가 있을지 정하고(scatter), sector.gd가 그 구역을 만들 때 지어요(lay).
##   layout   구역 하나를 통째로 써요. LAYOUTS에 배치가 있어요 (항구, 해변, 산장은 지형에 맞춰야 해서 함수로 지어요)
##   feature  보통 동네의 가장 넓은 구획 하나에 그 건물이 서요
##   district 건물 구성만 다른 거리예요 (차이나타운, 코리아타운)
## 새 장소를 넣으려면 LIST에 한 줄, layout이면 LAYOUTS에 배치를 더해요. 건물 종류는 buildings.gd에 있어요.

## zombies = 좀비 밀도 (도시 한 구역 기준량에 곱해요), count = 마을 등급(0 마을 ~ 3 대도시)마다 몇 곳, on = 어떤 구역에
const LIST := {
	"school": {"name": "학교", "how": "layout", "zombies": 1.3, "count": [0, 1, 2, 3], "on": [Region.RES]},
	"police": {"name": "경찰서", "how": "feature", "type": "police", "zombies": 1.5, "count": [0, 1, 1, 2], "on": [Region.COM]},
	"fire": {"name": "소방서", "how": "feature", "type": "firehouse", "zombies": 1.0, "count": [0, 1, 1, 2], "on": [Region.COM]},
	"museum": {"name": "박물관", "how": "feature", "type": "museum", "zombies": 1.2, "count": [0, 0, 1, 1], "on": [Region.COM, Region.DOWN]},
	"hospital": {"name": "병원", "how": "layout", "zombies": 1.8, "count": [0, 1, 2, 4], "on": [Region.RES, Region.COM]},
	# 대도시에 하나뿐인 대학병원. 구역 네 개를 한 울타리로 써요 (CAMPUS)
	"univ_a": {"name": "대학병원", "how": "layout", "zombies": 2.0},
	"univ_b": {"name": "대학병원", "how": "layout", "zombies": 2.0},
	"univ_c": {"name": "대학병원", "how": "layout", "zombies": 1.4},
	"univ_d": {"name": "대학병원", "how": "layout", "zombies": 1.8},
	"department": {"name": "백화점", "how": "feature", "type": "department", "wide": true, "zombies": 1.6, "count": [0, 1, 1, 4], "on": [Region.COM, Region.DOWN]},
	"hotel": {"name": "호텔", "how": "feature", "type": "hotel", "wide": true, "zombies": 1.3, "count": [0, 0, 1, 4], "on": [Region.COM, Region.DOWN]},
	"nightlife": {"name": "유흥가", "how": "district", "zombies": 1.5, "count": [0, 1, 1, 3], "on": [Region.COM]},
	"chinatown": {"name": "차이나타운", "how": "district", "zombies": 1.3, "count": [0, 0, 1, 2], "on": [Region.COM]},
	"koreatown": {"name": "코리아타운", "how": "district", "zombies": 1.3, "count": [0, 0, 1, 2], "on": [Region.COM]},
	"park": {"name": "공원", "how": "layout", "zombies": 0.5, "count": [0, 1, 2, 3], "on": [Region.RES]},
	"airport": {"name": "경비행장", "how": "layout", "zombies": 1.2, "count": [0, 0, 1, 1], "on": [Region.RES]},
	"factory": {"name": "공장", "how": "layout", "zombies": 1.0, "count": [0, 2, 4, 10], "on": [Region.IND]},      # plants.gd
	"logistics": {"name": "물류센터", "how": "layout", "zombies": 1.0, "count": [0, 0, 1, 2], "on": [Region.IND]},
	"port": {"name": "항구", "how": "layout", "zombies": 0.9},
	"beach": {"name": "해변", "how": "layout", "zombies": 0.4},
	"military": {"name": "군부대", "how": "layout", "zombies": 2.2},
	# 외딴 벌판의 초대형 군부대 (garrison.gd)
	"mil_out": {"name": "울타리 밖", "how": "layout", "zombies": 0.7}, "mil_way": {"name": "정문 앞길", "how": "layout", "zombies": 1.4}, "mil_gate": {"name": "정문", "how": "layout", "zombies": 1.6}, "mil_visit": {"name": "면회소", "how": "layout", "zombies": 1.2},
	"mil_hq": {"name": "사령부", "how": "layout", "zombies": 1.8}, "mil_parade": {"name": "연병장", "how": "layout", "zombies": 1.4}, "mil_barracks": {"name": "막사", "how": "layout", "zombies": 2.0}, "mil_tents": {"name": "천막 막사", "how": "layout", "zombies": 1.8}, "mil_mess": {"name": "취사장", "how": "layout", "zombies": 1.5},
	"mil_px": {"name": "복지관", "how": "layout", "zombies": 1.1}, "mil_clinic": {"name": "군 병원", "how": "layout", "zombies": 1.9}, "mil_homes": {"name": "관사", "how": "layout", "zombies": 0.8}, "mil_motor": {"name": "수송대", "how": "layout", "zombies": 1.0},
	"mil_tanks": {"name": "전차호", "how": "layout", "zombies": 1.1}, "mil_guns": {"name": "포 진지", "how": "layout", "zombies": 0.9}, "mil_store": {"name": "보급창", "how": "layout", "zombies": 1.2}, "mil_fuel": {"name": "유류고", "how": "layout", "zombies": 0.8},
	"mil_pads": {"name": "헬기장", "how": "layout", "zombies": 0.9}, "mil_hangar": {"name": "격납고", "how": "layout", "zombies": 1.0}, "mil_taxi": {"name": "유도로", "how": "layout", "zombies": 0.2}, "mil_run": {"name": "활주로", "how": "layout", "zombies": 0.12},
	"mil_ammo": {"name": "탄약고", "how": "layout", "zombies": 1.2}, "mil_range": {"name": "사격장", "how": "layout", "zombies": 0.5}, "mil_town": {"name": "시가지 훈련장", "how": "layout", "zombies": 1.0}, "mil_field": {"name": "훈련장", "how": "layout", "zombies": 0.4},
	"mil_radio": {"name": "통신소", "how": "layout", "zombies": 1.1},
	# 바닷가의 항구와 해군기지 (harbor.gd)
	"hb_trucks": {"name": "화물차 주차장", "how": "layout", "zombies": 0.7}, "hb_gate": {"name": "세관 검문소", "how": "layout", "zombies": 1.0}, "hb_yard": {"name": "컨테이너 야적장", "how": "layout", "zombies": 0.7}, "hb_store": {"name": "부두 창고", "how": "layout", "zombies": 0.9},
	"hb_park": {"name": "여객 주차장", "how": "layout", "zombies": 0.9}, "hb_way": {"name": "야자수 길", "how": "layout", "zombies": 1.2}, "hb_village": {"name": "어촌", "how": "layout", "zombies": 0.7}, "hb_rail": {"name": "화물 철길", "how": "layout", "zombies": 0.6},
	"hb_square": {"name": "바닷가 광장", "how": "layout", "zombies": 1.2}, "hb_nets": {"name": "그물 말리는 마당", "how": "layout", "zombies": 0.5}, "hb_street": {"name": "횟집 골목", "how": "layout", "zombies": 0.9}, "hb_ice": {"name": "얼음 공장과 배 수리터", "how": "layout", "zombies": 0.7},
	"hb_term": {"name": "여객선 터미널", "how": "layout", "zombies": 1.6}, "hb_market": {"name": "어시장", "how": "layout", "zombies": 1.2}, "hb_quay": {"name": "컨테이너 부두", "how": "layout", "zombies": 0.8}, "hb_ferry": {"name": "승선장", "how": "layout", "zombies": 1.6},
	"hb_fish": {"name": "어항", "how": "layout", "zombies": 0.8}, "hb_sea": {"name": "부두와 방파제", "how": "layout", "zombies": 0.5}, "mil_dockyard": {"name": "해군 조선소", "how": "layout", "zombies": 1.2}, "mil_anchor": {"name": "닻 광장", "how": "layout", "zombies": 1.2},
	"mil_drydock": {"name": "드라이독", "how": "layout", "zombies": 1.2}, "mil_quay": {"name": "군항", "how": "layout", "zombies": 1.4}, "mil_piers": {"name": "군함 부두", "how": "layout", "zombies": 1.0},
	# 작은 마을마다 하나씩인 한복판 (villages.gd). 번호는 Villages.LIST의 차례예요
	"heart_0": {"name": "성채 폐허", "how": "layout", "zombies": 0.8}, "heart_1": {"name": "장미 정자", "how": "layout", "zombies": 0.8}, "heart_2": {"name": "지붕 다리", "how": "layout", "zombies": 0.8},
	"heart_3": {"name": "천년 참나무", "how": "layout", "zombies": 0.8}, "heart_4": {"name": "제재소", "how": "layout", "zombies": 0.8}, "heart_5": {"name": "나무 전망대", "how": "layout", "zombies": 0.8},
	"heart_6": {"name": "멈춘 은광", "how": "layout", "zombies": 0.8}, "heart_7": {"name": "뭍의 돛배", "how": "layout", "zombies": 0.8}, "heart_8": {"name": "유리 온실", "how": "layout", "zombies": 0.8},
	"heart_9": {"name": "선돌 언덕", "how": "layout", "zombies": 0.8}, "heart_10": {"name": "해변 술집", "how": "layout", "zombies": 0.8}, "heart_11": {"name": "시계탑 광장", "how": "layout", "zombies": 0.8},
	"heart_12": {"name": "나무 교회", "how": "layout", "zombies": 0.8}, "heart_13": {"name": "하얀 교회", "how": "layout", "zombies": 0.8}, "heart_14": {"name": "물레방앗간", "how": "layout", "zombies": 0.8},
	"heart_15": {"name": "구리 제련소", "how": "layout", "zombies": 0.8}, "heart_16": {"name": "파란 돔 예배당", "how": "layout", "zombies": 0.8}, "heart_17": {"name": "웃는 급수탑", "how": "layout", "zombies": 0.8},
	"heart_18": {"name": "우유병 목장", "how": "layout", "zombies": 0.8}, "heart_19": {"name": "독수리 바위", "how": "layout", "zombies": 0.8}, "heart_20": {"name": "거인 나무꾼", "how": "layout", "zombies": 0.8},
	"heart_21": {"name": "증기 기차역", "how": "layout", "zombies": 0.8}, "heart_22": {"name": "무너진 예배당", "how": "layout", "zombies": 0.8}, "heart_23": {"name": "돌가마", "how": "layout", "zombies": 0.8},
	"heart_24": {"name": "풍차와 빵 마당", "how": "layout", "zombies": 0.8}, "heart_25": {"name": "샘물 회랑", "how": "layout", "zombies": 0.8}, "heart_26": {"name": "바람개비 언덕", "how": "layout", "zombies": 0.8},
	"heart_27": {"name": "큰 사과 과수원", "how": "layout", "zombies": 0.8}, "heart_28": {"name": "언덕 천문대", "how": "layout", "zombies": 0.8}, "heart_29": {"name": "열기구 포도밭", "how": "layout", "zombies": 0.8},
	# 대도시에 하나뿐인 종합운동장. 구역 네 개를 써요 (stadium.gd)
	"stad_a": {"name": "종합운동장", "how": "layout", "zombies": 1.0},
	"stad_b": {"name": "종합운동장", "how": "layout", "zombies": 1.0},
	"stad_c": {"name": "종합운동장", "how": "layout", "zombies": 1.0},
	"stad_d": {"name": "종합운동장", "how": "layout", "zombies": 1.0},
	"prison": {"name": "교도소", "how": "layout", "zombies": 1.1},      # prison.gd
	"funfair": {"name": "놀이공원", "how": "layout", "zombies": 1.3},     # funfair.gd
	"zoo": {"name": "동물원", "how": "layout", "zombies": 0.5},          # zoo.gd
	"lodge": {"name": "산장", "how": "layout", "zombies": 0.1},
	# 여러 구역에 걸친 공장 단지 (plants.gd)
	"refi_a": {"name": "정유 단지", "how": "layout", "zombies": 0.8}, "refi_b": {"name": "정유 단지", "how": "layout", "zombies": 0.8}, "refi_c": {"name": "정유 단지", "how": "layout", "zombies": 0.6},
	"refi_d": {"name": "정유 단지", "how": "layout", "zombies": 1.0}, "refi_e": {"name": "정유 단지", "how": "layout", "zombies": 0.6}, "refi_f": {"name": "정유 단지", "how": "layout", "zombies": 0.6},
	"refi_g": {"name": "정유소", "how": "layout", "zombies": 0.9}, "refi_h": {"name": "정유소", "how": "layout", "zombies": 0.7},
	"chip_a": {"name": "반도체 공장", "how": "layout", "zombies": 1.4}, "chip_b": {"name": "반도체 공장", "how": "layout", "zombies": 1.4},
	"chip_c": {"name": "반도체 공장", "how": "layout", "zombies": 1.1}, "chip_d": {"name": "반도체 공장", "how": "layout", "zombies": 0.8},
	"steel_a": {"name": "제철소", "how": "layout", "zombies": 1.1}, "steel_b": {"name": "제철소", "how": "layout", "zombies": 1.1},
	"auto_a": {"name": "자동차 공장", "how": "layout", "zombies": 1.3}, "auto_b": {"name": "자동차 공장", "how": "layout", "zombies": 1.3},
	"power_a": {"name": "발전소", "how": "layout", "zombies": 0.9}, "power_b": {"name": "발전소", "how": "layout", "zombies": 0.6},
	# 도시마다 하나씩 있는 명물 (themes.gd)
	"mirror": {"name": "거울 광장", "how": "layout", "zombies": 1.6}, "lighthouse": {"name": "등대 언덕", "how": "layout", "zombies": 0.6}, "casinos": {"name": "피라미드 카지노", "how": "layout", "zombies": 1.7},
	"jazzsquare": {"name": "나팔 광장", "how": "layout", "zombies": 1.2}, "college": {"name": "대학교", "how": "layout", "zombies": 1.4}, "fortress": {"name": "옛 성문", "how": "layout", "zombies": 0.9},
	"mills": {"name": "풍차 마을", "how": "layout", "zombies": 0.6}, "mine": {"name": "폐광", "how": "layout", "zombies": 0.9}, "skygarden": {"name": "하늘 정원", "how": "layout", "zombies": 0.8},
	"sheriffs": {"name": "보안관 거리", "how": "layout", "zombies": 0.9}, "springs": {"name": "노천 온천", "how": "layout", "zombies": 0.7}, "alpsquare": {"name": "분수 광장", "how": "layout", "zombies": 0.9},
	"ranch": {"name": "목장", "how": "layout", "zombies": 0.4}, "roadside": {"name": "길가 명물 거리", "how": "layout", "zombies": 0.9}, "hanokyard": {"name": "한옥 마당", "how": "layout", "zombies": 0.7},
	"redbridge_a": {"name": "끊긴 붉은 다리", "how": "layout", "zombies": 0.5}, "redbridge_b": {"name": "끊긴 붉은 다리", "how": "layout", "zombies": 0.4},
	"land_a": {"name": "꿈나라 랜드 · 질주 구역", "how": "layout", "zombies": 1.2}, "land_b": {"name": "꿈나라 랜드 · 동화 구역", "how": "layout", "zombies": 1.2}, "land_c": {"name": "꿈나라 랜드 · 서커스 구역", "how": "layout", "zombies": 1.3},
	"land_d": {"name": "꿈나라 랜드 · 공룡 구역", "how": "layout", "zombies": 1.0}, "land_e": {"name": "꿈나라 랜드 · 성", "how": "layout", "zombies": 1.5}, "land_f": {"name": "꿈나라 랜드 · 물놀이 구역", "how": "layout", "zombies": 1.0},
	"land_i": {"name": "꿈나라 랜드 · 호텔", "how": "layout", "zombies": 1.2},
	"park_speed": {"name": "꿈나라 랜드 · 질주 구역", "how": "layout", "zombies": 1.2}, "park_fairy": {"name": "꿈나라 랜드 · 동화 구역", "how": "layout", "zombies": 1.2}, "park_circus": {"name": "꿈나라 랜드 · 서커스 구역", "how": "layout", "zombies": 1.2}, "park_dino": {"name": "꿈나라 랜드 · 공룡 구역", "how": "layout", "zombies": 1.0}, "park_water": {"name": "꿈나라 랜드 · 물놀이 구역", "how": "layout", "zombies": 1.0}, "park_west": {"name": "꿈나라 랜드 · 서부 구역", "how": "layout", "zombies": 1.2}, "park_future": {"name": "꿈나라 랜드 · 미래 구역", "how": "layout", "zombies": 1.2}, "park_ghost": {"name": "꿈나라 랜드 · 유령 구역", "how": "layout", "zombies": 1.4}, "park_world": {"name": "꿈나라 랜드 · 세계 마을", "how": "layout", "zombies": 1.2}, "park_pirate": {"name": "꿈나라 랜드 · 해적 구역", "how": "layout", "zombies": 1.2}, "park_gate": {"name": "꿈나라 랜드 · 정문", "how": "layout", "zombies": 1.6}, "park_street": {"name": "꿈나라 랜드 · 중앙 거리", "how": "layout", "zombies": 1.7}, "park_lot": {"name": "꿈나라 랜드 · 주차장", "how": "layout", "zombies": 0.8},
	"souvenirs": {"name": "기념품 거리", "how": "district", "zombies": 1.4}, "strip": {"name": "네온 거리", "how": "district", "zombies": 1.6}, "frenchrow": {"name": "재즈 거리", "how": "district", "zombies": 1.3},
	"uniquarter": {"name": "대학가", "how": "district", "zombies": 1.4}, "hanokrow": {"name": "한옥 거리", "how": "district", "zombies": 1.0}, "flowercanal": {"name": "꽃시장", "how": "district", "zombies": 1.1},
	"fleamarket": {"name": "고물 거리", "how": "district", "zombies": 1.1}, "greenrow": {"name": "초록 거리", "how": "district", "zombies": 1.0},
	# 도시의 큰 경기장과 볼링장. 자리는 venue.gd가 골라요
	"ball_0": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_1": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_2": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_3": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_4": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_5": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_6": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_7": {"name": "야구장", "how": "layout", "zombies": 0.9}, "ball_8": {"name": "야구장", "how": "layout", "zombies": 0.9},
	"minor_0": {"name": "2군 야구장", "how": "layout", "zombies": 0.7}, "minor_1": {"name": "2군 야구장", "how": "layout", "zombies": 0.7}, "minor_2": {"name": "2군 야구장", "how": "layout", "zombies": 0.7}, "minor_3": {"name": "2군 야구장", "how": "layout", "zombies": 0.7},
	"hoop_0": {"name": "농구장", "how": "layout", "zombies": 1.1}, "hoop_1": {"name": "농구장", "how": "layout", "zombies": 1.1},
	"kick_0": {"name": "축구장", "how": "layout", "zombies": 0.9}, "kick_1": {"name": "축구장", "how": "layout", "zombies": 0.9}, "rink_0": {"name": "하키장", "how": "layout", "zombies": 1.0}, "rink_1": {"name": "하키장", "how": "layout", "zombies": 1.0},
	"race_0": {"name": "경주장", "how": "layout", "zombies": 0.5}, "race_1": {"name": "경주장", "how": "layout", "zombies": 0.5},
	"alley": {"name": "볼링장", "how": "layout", "zombies": 1.2},
	# 큰 도시 바깥의 국제공항. 한 줄이 한 구역이에요 (airport.gd)
	"rs_fore": {"name": "역 광장", "how": "layout", "zombies": 1.1}, "rs_hall": {"name": "역사", "how": "layout", "zombies": 1.5}, "rs_shed": {"name": "승강장", "how": "layout", "zombies": 1.0},
	"rs_yard": {"name": "역 구내 선로", "how": "layout", "zombies": 0.4}, "rs_halt": {"name": "승강장", "how": "layout", "zombies": 0.6},
	"hq_cop": {"name": "경찰 본부", "how": "layout", "zombies": 1.2}, "hq_fire": {"name": "소방 본부", "how": "layout", "zombies": 1.0},
	"cs_shell": {"name": "공사장", "how": "layout", "zombies": 0.8},
	# 어느 도시에나 있을 법한 시설 (amenity.gd)
	"am_gas": {"name": "주유소", "how": "layout", "zombies": 1.0}, "am_junk": {"name": "폐차장", "how": "layout", "zombies": 0.9}, "am_dump": {"name": "쓰레기 매립지", "how": "layout", "zombies": 0.9},
	"am_hall": {"name": "시청", "how": "layout", "zombies": 1.2}, "am_court": {"name": "법원", "how": "layout", "zombies": 1.1}, "am_bank": {"name": "은행", "how": "layout", "zombies": 1.0}, "am_carpark": {"name": "주차 빌딩", "how": "layout", "zombies": 1.0},
	"am_water": {"name": "정수장", "how": "layout", "zombies": 0.8}, "am_sewage": {"name": "하수처리장", "how": "layout", "zombies": 0.8}, "am_tv": {"name": "방송국", "how": "layout", "zombies": 1.1}, "am_mast": {"name": "송신소", "how": "layout", "zombies": 0.5}, "am_care": {"name": "요양원", "how": "layout", "zombies": 1.1},
	"am_toll": {"name": "요금소", "how": "layout", "zombies": 0.7}, "am_rest": {"name": "휴게소", "how": "layout", "zombies": 1.0},
	"am_icon": {"name": "랜드마크", "how": "layout", "zombies": 1.2},
	"am_golf": {"name": "골프장", "how": "layout", "zombies": 0.6}, "am_mini": {"name": "미니 골프장", "how": "layout", "zombies": 0.8}, "am_aqua": {"name": "수족관", "how": "layout", "zombies": 1.0}, "am_campsite": {"name": "캠핑장", "how": "layout", "zombies": 0.5},
	"am_cinema": {"name": "영화관", "how": "layout", "zombies": 1.1}, "am_books": {"name": "도서관", "how": "layout", "zombies": 0.9}, "am_playpark": {"name": "놀이터", "how": "layout", "zombies": 0.8}, "am_graves": {"name": "공동묘지", "how": "layout", "zombies": 0.9}, "am_swim": {"name": "수영장", "how": "layout", "zombies": 1.0},
	"uc_gate": {"name": "대학 정문", "how": "layout", "zombies": 1.2}, "uc_yard": {"name": "대학 캠퍼스", "how": "layout", "zombies": 1.4}, "uc_back": {"name": "대학 캠퍼스", "how": "layout", "zombies": 1.2},
	"ml_lot": {"name": "쇼핑몰 주차장", "how": "layout", "zombies": 0.9}, "ml_hall": {"name": "대형 쇼핑몰", "how": "layout", "zombies": 1.5},
	"sc_elem": {"name": "초등학교", "how": "layout", "zombies": 1.2}, "sc_mid": {"name": "중학교", "how": "layout", "zombies": 1.2}, "sc_high": {"name": "고등학교", "how": "layout", "zombies": 1.2},
	"fa_church": {"name": "큰 교회", "how": "layout", "zombies": 0.9},
	"tm_foot": {"name": "운해사 산기슭", "how": "layout", "zombies": 1.0}, "tm_gate": {"name": "운해사 일주문", "how": "layout", "zombies": 0.6}, "tm_hall": {"name": "운해사 대웅전", "how": "layout", "zombies": 0.7}, "tm_buddha": {"name": "운해사 큰 불상", "how": "layout", "zombies": 0.4}, "tm_peak": {"name": "운해사 뒷산", "how": "layout", "zombies": 0.2},
	"jl_way": {"name": "교도소 앞길", "how": "layout", "zombies": 0.8}, "jl_gate": {"name": "교도소 정문", "how": "layout", "zombies": 1.0}, "jl_cell": {"name": "수용동", "how": "layout", "zombies": 0.5}, "jl_hub": {"name": "교도소 한복판", "how": "layout", "zombies": 0.9},
	"jl_edge": {"name": "교도소 담 안", "how": "layout", "zombies": 0.7}, "jl_yard": {"name": "교도소 운동장", "how": "layout", "zombies": 0.9}, "jl_work": {"name": "교도소 작업장", "how": "layout", "zombies": 0.8},
	"air_land": {"name": "주차장", "how": "layout", "zombies": 0.7}, "air_term": {"name": "터미널", "how": "layout", "zombies": 1.4}, "air_apron": {"name": "주기장", "how": "layout", "zombies": 0.7},
	"air_taxi": {"name": "유도로", "how": "layout", "zombies": 0.2}, "air_run": {"name": "활주로", "how": "layout", "zombies": 0.12}, "air_mid": {"name": "화물 구역", "how": "layout", "zombies": 0.6}, "air_edge": {"name": "비행장 풀밭", "how": "layout", "zombies": 0.12},
	"complex": {"name": "아파트 단지", "how": "layout", "zombies": 1.5, "count": [0, 1, 3, 7], "on": [Region.RES]},
	"flats": {"name": "아파트 거리", "how": "district", "zombies": 1.2, "count": [0, 2, 6, 16], "on": [Region.RES, Region.COM]},
}

## 여러 구역에 걸친 장소: 왼쪽 위 구역에서 얼마나 떨어진 조각인지. CUT = 그 조각에서 없애는 안쪽 도로 (1 서쪽, 2 북쪽)
const CAMPUS := {"univ_a": Vector2i(0, 0), "univ_b": Vector2i(1, 0), "univ_c": Vector2i(0, 1), "univ_d": Vector2i(1, 1)}
const CUT := {"ball_1": 1, "ball_2": 1, "ball_3": 2, "ball_4": 3, "ball_5": 3, "ball_6": 2, "ball_7": 3, "ball_8": 3, "minor_1": 1, "minor_2": 2, "minor_3": 3,
	"univ_b": 1, "univ_c": 2, "univ_d": 3, "stad_b": 1, "stad_c": 2, "stad_d": 3,
	"refi_b": 1, "refi_c": 1, "refi_d": 2, "refi_e": 3, "refi_f": 3, "refi_h": 1, "chip_b": 1, "chip_c": 2, "chip_d": 3, "steel_b": 1, "auto_b": 1, "power_b": 1, "redbridge_b": 3}

const DISTRICTS := {
	# 도심식 구역이면 sector.gd의 _city가 층수를 따로 정해요.
	"chinatown": {"yard": 0.0, "park": 0.02, "empty": 0.03, "high": 0.08, "tall": [3, 5], "types": ["chinese", "chinese", "chinese", "grocer", "shop", "restaurant", "karaoke", "bar"]},
	"flats": {"yard": 0.03, "park": 0.1, "empty": 0.03, "high": 0.0, "tall": [4, 6], "whole": true, "types": ["apt_brick", "apt_brick", "apt_cement", "apt_cement", "shop"]},
	"koreatown": {"yard": 0.0, "park": 0.02, "empty": 0.03, "high": 0.12, "tall": [4, 6], "types": ["bbq", "bbq", "bbq", "grocer", "pcbang", "karaoke", "bar", "mall", "cafe"]},
	"souvenirs": {"yard": 0.0, "park": 0.02, "empty": 0.03, "high": 0.0, "low": [1, 2], "tall": [2, 3], "types": ["shop", "shop", "shop", "restaurant", "cafe", "convenience", "karaoke"]},
	"strip": {"yard": 0.0, "park": 0.0, "empty": 0.02, "high": 0.7, "low": [5, 9], "tall": [12, 20], "types": ["hotel", "hotel", "hotel", "bar", "hostess"]},
	"frenchrow": {"yard": 0.0, "park": 0.02, "empty": 0.02, "high": 0.0, "low": [2, 3], "tall": [2, 3], "types": ["bar", "bar", "bar", "cafe", "restaurant", "hostess", "motel"]},
	"uniquarter": {"yard": 0.0, "park": 0.03, "empty": 0.02, "high": 0.0, "low": [2, 4], "tall": [3, 5], "types": ["bookstore", "cafe", "pcbang", "karaoke", "bar", "restaurant", "convenience", "academy"]},
	"hanokrow": {"yard": 0.0, "park": 0.04, "empty": 0.02, "high": 0.0, "low": [1, 2], "tall": [2, 2], "types": ["house", "house", "cafe", "restaurant", "shop", "bbq", "motel"]},
	"flowercanal": {"yard": 0.0, "park": 0.04, "empty": 0.02, "high": 0.0, "low": [3, 4], "tall": [3, 4], "types": ["shop", "shop", "cafe", "cafe", "grocer", "restaurant", "apt_brick"]},
	"fleamarket": {"yard": 0.0, "park": 0.0, "empty": 0.06, "high": 0.0, "low": [1, 3], "tall": [2, 3], "types": ["shop", "shop", "garage", "warehouse", "bar", "restaurant"]},
	"greenrow": {"yard": 0.0, "park": 0.1, "empty": 0.02, "high": 0.2, "low": [2, 4], "tall": [6, 9], "types": ["grocer", "cafe", "restaurant", "shop", "office", "apt_brick"]},
	"nightlife": {"yard": 0.0, "park": 0.0, "empty": 0.03, "high": 0.2, "tall": [4, 7], "types": ["motel", "motel", "bar", "bar", "hostess", "hostess", "karaoke", "karaoke", "pcbang", "bbq", "convenience"]},
}

## 구역 안 배치. 좌표는 구역 왼쪽 위에서 잰 칸이고, 도로(0~2)를 비워 4~61을 써요.
##   ["ground", x, y, 폭, 높이, 바닥]     ["fence", x, y, 폭, 높이, [[틈 x, 틈 y], ...]]   ["b", x, y, 폭, 높이, 건물 종류, 층수 (0 = 종류에 맞게)]
##   ["hold", x, y, 폭, 높이]  나중에 건물이 설 자리 (먼저 짓는 건물이 그쪽으로 바깥문을 안 내게)
##   ["link", 몇째 건물, 몇째 건물]  맞닿은 두 건물 사이에 문을 내요   ["gate", x, y, 안쪽 dx, dy]  옆 구역의 건물과 만나는 벽에 문을 내요
##   ["solid", x, y, 폭, 높이, "#" 또는 "H"]   ["trees", x, y, 폭, 높이, 비율]   ["v", 탈것, x, y, 방향, 망가졌을 확률]
const LAYOUTS := {
	"school": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[30, 60], [31, 60], [32, 60], [33, 60], [30, 5], [31, 5], [32, 5]]],
		["b", 8, 9, 21, 11, "school", 0], ["b", 34, 9, 21, 11, "school", 0], ["b", 8, 25, 15, 13, "gym", 1],
		["ground", 27, 25, 30, 30, ","], ["ground", 31, 29, 22, 22, ":"],
		["trees", 8, 42, 14, 14, 0.12],
		["v", "bicycle", 10, 22, 0.0, 0.0], ["v", "bicycle", 14, 22, 0.0, 0.0], ["v", "bus", 30, 22, 0.0, 0.3], ["v", "van", 45, 22, 0.0, 0.3], ["v", "compact", 51, 22, 0.0, 0.3],
	],
	# 본관과 병동, 응급실 앞에 구급차, 넓은 주차장
	"hospital": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 34, 13, "hospital", 0], ["b", 45, 7, 14, 18, "hospital", 4], ["b", 7, 25, 13, 11, "hospital", 2],
		["trees", 24, 24, 17, 5, 0.12], ["trees", 5, 40, 16, 20, 0.1], ["trees", 57, 30, 4, 30, 0.12],
		["v", "ambulance", 23, 33, 1.57, 0.2], ["v", "ambulance", 27, 33, 1.57, 0.4], ["v", "ambulance", 43, 27, 0.0, 0.3], ["v", "police", 33, 33, 1.57, 0.3],
		["v", "car", 26, 42, 1.57, 0.3], ["v", "suv", 30, 42, 1.57, 0.3], ["v", "compact", 34, 42, 1.57, 0.3], ["v", "taxi", 42, 42, 1.57, 0.3], ["v", "van", 46, 42, 1.57, 0.3],
		["v", "car", 28, 52, 1.57, 0.3], ["v", "compact", 36, 52, 1.57, 0.3], ["v", "bus", 48, 52, 1.57, 0.4],
	],
	# 대학병원. 본관(a) → 통로 → 입원동(b) → 통로 → 암센터(b) → 통로 → 여성·신생아센터(d), 본관 → 통로 → 응급의료센터(a). c는 주차장과 정원이에요
	"univ_a": [
		["ground", 4, 4, 60, 60, "."], ["trees", 4, 4, 60, 4, 0.09], ["trees", 5, 34, 13, 24, 0.12], ["trees", 46, 33, 16, 4, 0.12],
		["hold", 34, 32, 10, 6], ["hold", 22, 38, 38, 20],
		["b", 16, 12, 48, 20, "unimain", 12], ["b", 22, 38, 38, 20, "unier", 4], ["b", 34, 32, 10, 6, "passage", 1],
		["link", 0, 2], ["link", 2, 1], ["gate", 63, 14, -1, 0],
		["v", "ambulance", 25, 60, 0.0, 0.2], ["v", "ambulance", 32, 60, 0.0, 0.4], ["v", "ambulance", 39, 60, 0.0, 0.3], ["v", "police", 46, 60, 0.0, 0.3], ["v", "ambulance", 53, 60, 0.0, 0.5],
		["v", "taxi", 9, 14, 1.57, 0.3], ["v", "bus", 9, 24, 1.57, 0.4], ["v", "car", 13, 19, 1.57, 0.3], ["v", "ambulance", 24, 35, 0.0, 0.5],
	],
	"univ_b": [
		["ground", 0, 4, 62, 60, "."], ["trees", 0, 4, 62, 4, 0.09], ["trees", 2, 21, 20, 36, 0.1], ["trees", 57, 10, 4, 50, 0.12],
		["hold", 0, 13, 8, 5], ["hold", 26, 30, 10, 8], ["hold", 26, 38, 20, 26],
		["b", 8, 12, 48, 18, "uniward", 11], ["b", 26, 38, 20, 26, "unicancer", 9], ["b", 0, 13, 8, 5, "passage", 1], ["b", 26, 30, 10, 8, "passage", 1],
		["link", 2, 0], ["link", 0, 3], ["link", 3, 1], ["gate", 0, 14, 1, 0], ["gate", 28, 63, 0, -1],
		["ground", 6, 30, 10, 12, "."], ["v", "van", 50, 36, 1.57, 0.3], ["v", "suv", 53, 36, 1.57, 0.3], ["v", "car", 50, 46, 1.57, 0.3], ["v", "ambulance", 53, 46, 1.57, 0.4],
	],
	"univ_c": [
		["ground", 4, 0, 60, 62, "."], ["trees", 5, 3, 14, 12, 0.12], ["trees", 38, 4, 24, 16, 0.1], ["ground", 45, 8, 9, 7, "~"], ["ground", 43, 11, 2, 2, "."],
		["trees", 5, 56, 56, 5, 0.12], ["b", 6, 44, 12, 8, "convenience", 1],
		["v", "helicopter", 28, 12, 0.6, 0.15],
		["v", "car", 26, 26, 1.57, 0.3], ["v", "suv", 30, 26, 1.57, 0.3], ["v", "compact", 34, 26, 1.57, 0.3], ["v", "van", 42, 26, 1.57, 0.3], ["v", "taxi", 46, 26, 1.57, 0.3], ["v", "car", 54, 26, 1.57, 0.5],
		["v", "compact", 26, 36, 1.57, 0.3], ["v", "car", 34, 36, 1.57, 0.3], ["v", "sports", 38, 36, 1.57, 0.3], ["v", "suv", 46, 36, 1.57, 0.4], ["v", "car", 50, 36, 1.57, 0.3],
		["v", "bus", 26, 48, 1.57, 0.4], ["v", "van", 34, 48, 1.57, 0.3], ["v", "ambulance", 42, 48, 1.57, 0.4], ["v", "car", 50, 48, 1.57, 0.3], ["v", "motorcycle", 22, 40, 0.0, 0.3], ["v", "bicycle", 20, 48, 0.0, 0.0],
	],
	"univ_d": [
		["ground", 0, 0, 62, 62, "."], ["trees", 4, 4, 18, 14, 0.12], ["trees", 54, 2, 7, 58, 0.12], ["trees", 4, 54, 48, 6, 0.1],
		["hold", 26, 0, 10, 8],
		["b", 26, 8, 24, 44, "unibirth", 8], ["b", 26, 0, 10, 8, "passage", 1], ["link", 1, 0], ["gate", 28, 0, 0, 1],
		["v", "car", 8, 24, 1.57, 0.3], ["v", "suv", 12, 24, 1.57, 0.3], ["v", "van", 16, 24, 1.57, 0.3], ["v", "compact", 8, 34, 1.57, 0.3], ["v", "ambulance", 16, 34, 1.57, 0.4], ["v", "taxi", 20, 44, 1.57, 0.3], ["v", "car", 12, 44, 1.57, 0.3],
	],
	"complex": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[49, 60], [50, 60], [51, 60], [49, 5], [50, 5], [51, 5], [5, 21], [5, 22], [5, 39], [5, 40]]],
		["trees", 8, 19, 39, 2, 0.2], ["trees", 8, 37, 39, 2, 0.2], ["trees", 8, 55, 39, 3, 0.16],
		["b", 7, 7, 41, 10, "apt_korea", 0], ["b", 7, 25, 41, 10, "apt_korea", 0], ["b", 7, 43, 41, 10, "apt_korea", 0],
		["ground", 52, 9, 7, 8, ":"], ["trees", 52, 19, 7, 5, 0.15], ["b", 52, 27, 7, 7, "kiosk", 1],
		["v", "suv", 56, 37, 0.0, 0.3], ["v", "car", 56, 39, 0.0, 0.3], ["v", "van", 56, 43, 0.0, 0.3], ["v", "compact", 56, 45, 0.0, 0.3], ["v", "sports", 56, 49, 0.0, 0.3], ["v", "suv", 56, 51, 0.0, 0.3], ["v", "scooter", 51, 22, 0.0, 0.1],
		["v", "bicycle", 50, 36, 0.0, 0.0], ["v", "motorcycle", 51, 24, 0.0, 0.3],
	],
	"park": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.09],
		["ground", 4, 32, 58, 2, "."], ["ground", 32, 4, 2, 58, "."],
		["ground", 11, 11, 16, 14, ":"], ["ground", 13, 13, 12, 10, "~"],
		["ground", 38, 38, 13, 12, "."], ["b", 40, 40, 9, 7, "kiosk", 1],
		["v", "bicycle", 36, 30, 0.0, 0.0],
	],
	"airport": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 22, 12, "terminal", 1], ["b", 33, 7, 13, 12, "hangar", 1], ["b", 49, 7, 13, 12, "hangar", 1],
		["b", 7, 22, 5, 5, "tower", 5], ["solid", 16, 23, 3, 3, "#"], ["solid", 21, 23, 3, 3, "#"],
		["v", "plane", 38, 25, 0.0, 0.3], ["v", "plane", 9, 50, 0.0, 0.0], ["v", "helicopter", 53, 30, 0.6, 0.2],
		["v", "taxi", 26, 32, 0.0, 0.3], ["v", "taxi", 21, 32, 0.0, 0.3], ["v", "bus", 13, 32, 0.0, 0.3], ["v", "firetruck", 44, 34, 0.0, 0.2],
	],
	"logistics": [
		["ground", 4, 4, 58, 58, "."],
		["b", 7, 7, 22, 15, "depot", 1], ["b", 34, 7, 22, 15, "depot", 1], ["b", 44, 44, 13, 10, "office", 3],
		["solid", 8, 28, 5, 2, "#"], ["solid", 15, 28, 5, 2, "#"], ["solid", 22, 28, 5, 2, "#"],
		["solid", 8, 32, 5, 2, "#"], ["solid", 15, 32, 5, 2, "#"], ["solid", 22, 32, 5, 2, "#"],
		["solid", 8, 40, 5, 2, "#"], ["solid", 15, 40, 5, 2, "#"], ["solid", 8, 44, 5, 2, "#"], ["solid", 15, 44, 5, 2, "#"],
		["v", "truck", 12, 25, 1.57, 0.25], ["v", "truck", 20, 25, 1.57, 0.25], ["v", "van", 40, 25, 1.57, 0.25], ["v", "truck", 48, 25, 1.57, 0.25], ["v", "truck", 52, 25, 1.57, 0.3],
	],
	"military": [
		["ground", 4, 4, 58, 58, "."],
		["fence", 5, 5, 56, 56, [[30, 60], [31, 60], [32, 60], [5, 30], [5, 31], [5, 32], [60, 30], [60, 31], [60, 32], [30, 5], [31, 5], [32, 5]]],
		["solid", 7, 7, 2, 2, "H"], ["solid", 57, 7, 2, 2, "H"], ["solid", 7, 57, 2, 2, "H"], ["solid", 57, 57, 2, 2, "H"],
		["b", 11, 9, 16, 9, "barracks", 1], ["b", 11, 21, 16, 9, "barracks", 1], ["b", 11, 35, 16, 9, "barracks", 1],
		["b", 36, 9, 14, 10, "armory", 1], ["b", 36, 23, 15, 11, "office", 2], ["b", 11, 47, 14, 9, "garage", 1],
		["v", "helicopter", 48, 48, 0.8, 0.15], ["v", "jeep", 34, 44, 1.57, 0.2], ["v", "armytruck", 38, 44, 1.57, 0.25], ["v", "tank", 34, 53, 0.0, 0.3], ["v", "apc", 41, 53, 0.0, 0.3], ["v", "spg", 54, 55, 1.57, 0.4], ["v", "motorcycle", 30, 38, 0.0, 0.1],
	],
}


static func name_of(id: String) -> String:
	return LIST[id]["name"] if LIST.has(id) else ""


# ---------------------------------------------------------------- 어디에 둘지 (지도를 만들 때 한 번)

## 구역 → 장소. 지도의 다른 부분이 달라지지 않게 난수를 따로 써요.
static func scatter(plan: Region) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed + 90210
	var own := RandomNumberGenerator.new()
	own.seed = plan.seed + 90211
	var out := {}
	for t in plan.towns:
		var dice := own if t.has("late") else rng
		var c := Vector2i(t["x"], t["y"])
		var r: int = t["r"]
		var spots: Array[Vector2i] = []
		var shore: Array[Vector2i] = []
		for sy in range(c.y - r - 1, c.y + r + 2):
			for sx in range(c.x - r - 1, c.x + r + 2):
				var key := Vector2i(sx, sy)
				var k := plan.kind_at(key)
				if k == Region.WILD or k == Region.SETTLE or k == Region.START:
					continue
				if not plan.is_wet(key):
					spots.append(key)
				elif k != Region.DOWN and _half_water(plan, key):
					shore.append(key)
		_shuffle(dice, spots)
		_shuffle(dice, shore)
		for i in mini(shore.size(), [1, 1, 2, 3][t["rank"]]):
			out[shore[i]] = "port"
		for id: String in LIST:
			var info: Dictionary = LIST[id]
			if not info.has("count"):
				continue
			var want: int = info["count"][t["rank"]]
			for key in spots:
				if want <= 0:
					break
				if out.has(key) or not plan.kind_at(key) in info["on"]:
					continue
				# 공항은 도시 가장자리에 있어요.
				if id == "airport" and Vector2(key - c).length() < r * 0.65:
					continue
				out[key] = id
				want -= 1
	_quad(plan, out, CAMPUS, 0.5)
	# 해변 가게: 대도시에서 가까운 바닷가
	var metro: Dictionary = plan.towns[0]
	var made := 0
	for i in 200:
		if made >= 5:
			break
		var sx := clampi(int(metro["x"]) + rng.randi_range(-34, 34), 2, Region.SW - 3)
		var coast := plan.coast_y(sx * Region.S + 32)
		var key := Vector2i(sx, floori(coast / Region.S))
		var inner := coast - key.y * Region.S
		if inner < 36.0 or inner > 58.0 or out.has(key) or plan.kind_at(key) != Region.WILD:
			continue
		out[key] = "beach"
		made += 1
	# 군부대는 야외 도로변에, 시작한 곳에서 멀리. 산장은 바위산에.
	var bases := 0
	var lodges := 0
	for i in 20000:
		if bases >= 4 and lodges >= 8:
			break
		var key := Vector2i(rng.randi_range(3, Region.SW - 4), rng.randi_range(3, Region.SH - 4))
		if out.has(key) or plan.kind_at(key) != Region.WILD or plan.is_wet(key):
			continue
		var road := plan.roads_at(key) != 0
		if bases < 4 and road and Vector2(key - plan.start_key).length() > 45.0:
			out[key] = "military"
			bases += 1
		elif lodges < 8 and not road and plan.rockiness(key.x * Region.S + 32, key.y * Region.S + 32) >= 6:
			out[key] = "lodge"
			lodges += 1
	return out


## 도시 밖의 큰 곳들. 요새와 지하철까지 다 정한 뒤에 빈자리를 골라서, 다른 것들의 자리가 달라지지 않아요
## near = 시작한 곳에서 이만큼은 떨어져요, town = 가장 가까운 도시 끝에서 [최소, 최대], apart = 같은 것끼리의 거리
const BEYOND := {
	"prison": {"count": 2, "near": 9.0, "town": [1.0, 9.0], "apart": 30.0},
	"funfair": {"count": 2, "near": 7.0, "town": [1.0, 5.0], "apart": 40.0, "rank": 2},
	"zoo": {"count": 1, "near": 8.0, "town": [1.0, 6.0], "apart": 1.0, "rank": 2},
}

static func beyond(plan: Region) -> void:
	plan.stadium = _quad(plan, plan.places, Stadium.PART, 0.75)
	for id: String in BEYOND:
		var want: Dictionary = BEYOND[id]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([plan.seed, id])
		var made: Array[Vector2i] = []
		for i in 30000:
			if made.size() >= int(want["count"]):
				break
			var key := Vector2i(rng.randi_range(3, Region.SW - 4), rng.randi_range(3, Region.SH - 4))
			if plan.kind_at(key) != Region.WILD or plan.roads_at(key) & 1 == 0 or plan.places.has(key) or plan.sites.has(key) or plan.shafts.has(key) or plan.is_wet(key):
				continue
			if Vector2(key - plan.start_key).length() < want["near"] or made.any(func(k: Vector2i) -> bool: return Vector2(k - key).length() < want["apart"]):
				continue
			var gap := INF
			for t in plan.towns:
				if int(t.get("rank", 0)) < int(want.get("rank", 0)):
					continue                # 작은 마을 옆에는 안 생겨요
				gap = minf(gap, Vector2(key - Vector2i(t["x"], t["y"])).length() - float(t["r"]))
			if gap < want["town"][0] or gap > want["town"][1]:
				continue
			plan.places[key] = id
			made.append(key)
	Plants.scatter(plan)
	Themes.scatter(plan)


## 네 구역짜리의 자리: 제일 큰 도시에서, 한복판에서 반지름의 ring배쯤 떨어지고 네 구역이 다 비어 있는 곳. 왼쪽 위 구역을 돌려줘요
static func _quad(plan: Region, out: Dictionary, parts: Dictionary, ring: float) -> Vector2i:
	var t: Dictionary = plan.towns[0]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var best := INF
	var pick := Vector2i(-1, -1)
	for sy in range(c.y - r, c.y + r):
		for sx in range(c.x - r, c.x + r):
			var key := Vector2i(sx, sy)
			var fits := true
			for id: String in parts:
				var k: Vector2i = key + parts[id]
				if out.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.ash_at(k) > 0 or not plan.kind_at(k) in [Region.RES, Region.COM] or plan.is_wet(k):
					fits = false
					break
			var d := absf((Vector2(key - c) + Vector2(0.5, 0.5)).length() - r * ring)
			if fits and d < best:
				best = d
				pick = key
	if pick.x < 0:
		return pick
	for id: String in parts:
		var k: Vector2i = pick + parts[id]
		out[k] = id
		plan.roads[k.y * Region.SW + k.x] &= ~int(CUT.get(id, 0))
	return pick


## 물과 땅이 알맞게 섞인 구역인지 (항구 자리)
static func _half_water(plan: Region, key: Vector2i) -> bool:
	var segs := plan.segments_near(Rect2(key.x * Region.S, key.y * Region.S, Region.S, Region.S))
	var water := 0
	for j in 5:
		for i in 5:
			if plan.water_at(key.x * Region.S + 6 + i * 13, key.y * Region.S + 6 + j * 13, segs) == 2:
				water += 1
	return water >= 4 and water <= 13


static func _shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ---------------------------------------------------------------- 짓기 (구역을 만들 때)

static func lay(s: Sector, rng: RandomNumberGenerator, id: String, plan: Region) -> void:
	match id:
		"port": _port(s, rng)
		"beach": _beach(s, rng)
		"lodge": _lodge(s, rng)
		"prison": Prison.lay(s, rng)
		"funfair": Funfair.lay(s, rng)
		"zoo": Zoo.lay(s, rng)
		"stad_a", "stad_b", "stad_c", "stad_d": Stadium.lay(s, rng, id)
		_ when Venue.KIND.has(id.get_slice("_", 0)) or Bowls.has(id.get_slice("_", 0)) or Speedway.has(id.get_slice("_", 0)) or id == "alley":
			Venue.lay(s, rng, plan)
		_ when id.begins_with("air_") or id.begins_with("mil_") or id.begins_with("hb_") or id.begins_with("rs_") or id.begins_with("sc_") or id.begins_with("uc_") or id.begins_with("cs_") or id.begins_with("am_") or id.begins_with("hq_") or id.begins_with("jl_") or id.begins_with("tm_") or id.begins_with("fa_") or id.begins_with("ml_"):
			Airport.lay(s, rng, plan)
		_ when id.begins_with("heart_"):
			Villages.lay(s, rng, id)
		_ when id.begins_with("park_"):
			Park.lay(s, rng, id)
		_ when Themes.LAYOUTS.has(id) or id.begins_with("redbridge"):
			Themes.lay(s, rng, id)
		_ when not LAYOUTS.has(id):
			Plants.lay(s, rng, id)
		_:
			for op: Array in LAYOUTS[id]:
				_do(s, rng, op)


static func _do(s: Sector, rng: RandomNumberGenerator, op: Array) -> void:
	if op[0] == "v":
		s._add_vehicle(rng, op[1], Vector2i(s.ox + op[2], s.oy + op[3]), op[4], op[5])
		return
	if op[0] == "water":
		Canals.fill(s, s.flow)
		return
	if op[0] == "link":
		_link(s, s.buildings[op[1]], s.buildings[op[2]])
		return
	if op[0] == "gate":
		_open_wall(s, Vector2i(s.ox + op[1], s.oy + op[2]), -Vector2i(op[3], op[4]))
		return
	var r := Rect2i(s.ox + op[1], s.oy + op[2], op[3], op[4])
	match op[0]:
		"hold": s.fill_rect(r, "w")
		"ground", "solid": s.fill_rect(r, op[5])
		"b": Buildings.build(s, rng, r, op[5], op[6])
		"trees": _trees(s, rng, r, op[5])
		"fence":
			s._fence(r)
			for g: Array in op[5]:
				s.set_tile(Vector2i(s.ox + g[0], s.oy + g[1]), ".")


## 바깥벽 한 칸을 out 쪽으로 열린 문으로. 그 자리에 가구가 있으면 치워요
static func _open_wall(s: Sector, c: Vector2i, out: Vector2i) -> void:
	for at: Vector2i in [c] if s.tile_at(c) != "w" else [c, c - out]:
		if s.tile_at(at) == "u":
			s.set_tile(at, "f")
			s.furniture.erase(at)
	s.set_tile(c, "o")
	s.bar(c, WorldMap.DIRS.find(out), false)


## 맞닿은 두 건물을 이어요. 복도나 넓은 홀끼리 만나는 자리를 먼저 고르고, 되면 두 칸 폭으로 터요
static func _link(s: Sector, a: Dictionary, b: Dictionary) -> void:
	var ra := Buildings.rect_of(a)
	var rb := Buildings.rect_of(b)
	var shut := [Interiors.lift_of(a), Interiors.lift_of(b)]
	var spots: Array[Array] = []
	for y in range(ra.position.y, ra.end.y):
		for x in range(ra.position.x, ra.end.x):
			var c := Vector2i(x, y)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if ra.has_point(c + d) or not rb.has_point(c + d) or not ra.grow(-1).has_point(c - d) or not rb.grow(-1).has_point(c + d * 2):
					continue
				if c in shut or c + d in shut or not "fu".contains(s.tile_at(c - d)) or not "fu".contains(s.tile_at(c + d * 2)) \
						or not "fuw".contains(s.tile_at(c)) or not "fuw".contains(s.tile_at(c + d)):
					continue
				spots.append([_hall_at(a, c - d) + _hall_at(b, c + d * 2), c, d])
	if spots.is_empty():
		return
	spots.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	spots = spots.filter(func(p: Array) -> bool: return p[0] == spots[0][0])
	var from := spots.size() / 2
	for e: Array in spots.slice(from, from + 2):
		if e[1].distance_to(spots[from][1]) > 1.1:
			break
		_open_wall(s, e[1], e[2])
		_open_wall(s, e[1] + e[2], -e[2])


static func _hall_at(b: Dictionary, c: Vector2i) -> int:
	for r: Array in b["rooms"]["0"]:
		if Rect2i(r[0], r[1], r[2], r[3]).has_point(c):
			return 1 if r[4] in ["corridor", "waiting", "nurse"] else 0
	return 0


static func _trees(s: Sector, rng: RandomNumberGenerator, r: Rect2i, ratio: float) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if rng.randf() < ratio:
				if not s.things.has(Vector2i(x, y)):      # 놓인 물건 위에는 자라지 않아요
					s.set_tile(Vector2i(x, y), "t")
			elif s.tile_at(Vector2i(x, y)) == ".":
				s.set_tile(Vector2i(x, y), ",")


## 물이 한 칸도 없는 네모인지
static func _dry(s: Sector, r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not ".,tR".contains(s.tile_at(Vector2i(x, y))):
				return false
	return true


## 항구: 땅인 자리에만 창고와 컨테이너를 놓고, 물가에 배를 띄워요.
static func _port(s: Sector, rng: RandomNumberGenerator) -> void:
	var first := true
	for gy in 4:
		for gx in 4:
			var at := Vector2i(s.ox + 5 + gx * 14, s.oy + 5 + gy * 14)
			var lot := Rect2i(at, Vector2i(12, 11))
			if not _dry(s, lot):
				continue
			if first or rng.randf() < 0.3:
				Buildings.build(s, rng, Rect2i(at, Vector2i(12, 9)), "depot" if first else "warehouse", 1)
				first = false
				continue
			for row in 3:
				for col in 2:
					if rng.randf() < 0.75:
						s.fill_rect(Rect2i(at + Vector2i(col * 6, row * 3), Vector2i(5, 2)), "#")
	var boats := 3
	for i in 400:
		if boats <= 0:
			break
		var c := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		if s.tile_at(c) != "~" or s._vehicle_near(c, 5.0):
			continue
		for dir: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			if ".:".contains(s.tile_at(c + dir)):
				s._add_vehicle(rng, "boat", c, rng.randf() * TAU, 0.15)
				boats -= 1
				break


## 해변: 모래밭 바로 위에 가게들이 늘어서요.
static func _beach(s: Sector, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var x := s.ox + 6 + i * 14
		var y := s.oy + 4
		while y < s.oy + 62 and _dry(s, Rect2i(x - 1, y, 13, 1)):
			y += 1        # 비스듬한 해안에서도 모래에 걸리지 않게, 가게 폭 전체가 땅인 데까지만
		var r := Rect2i(x, y - 10, 11, 8)
		if r.position.y < s.oy + 5 or not _dry(s, r.grow(1)):
			continue
		s.fill_rect(r.grow(1), ".")
		Buildings.build(s, rng, r, "beachshop" if i % 3 != 2 else "bar", 1)


## 산장: 바위산 한가운데의 외딴집
static func _lodge(s: Sector, rng: RandomNumberGenerator) -> void:
	var r := Rect2i(s.ox + rng.randi_range(14, 38), s.oy + rng.randi_range(14, 38), 11, 9)
	s.fill_rect(r.grow(2), ",")
	Buildings.build(s, rng, r, "lodge", 0)
