class_name Trail
extends Node
## 지하 연구소(lab.gd)로 이어지는 단서들.
##   큰 도시   서점과 사무실과 병원에 아주 드물게 떨어져 있는 신문, 잡지, 논문. 연구소마다 셋이고, 저마다 다른 도시에서 본 방향을 알려 줘요.
##             마을의 이름은 어디에도 없어요. 지도를 펴고 방향 셋을 겹쳐 봐야 해요
##   그 마을   집과 가게에 흩어진 글 셋. 목에 검은 카드를 건 군인, 허름한 집의 방향, 옷장. 다 읽으면 옷장을 밀 줄 알아요 (labs.gd의 sure)
## 지도에는 직접 찾아낸 곳만 적혀요. 마을 곁에는 뚜껑이 없는 똑같은 집도 있어요 (lab.gd의 decoys).
##   꿀벌 이야기   달아난 연구원들이 숨은 집으로 이어져요 (refuge.gd)
## 글은 그 구역이 올라올 때 아직 안 읽은 것으로 놓고, 다른 데서 이미 읽은 것이면 안 읽은 것으로 바꿔 둬요. 읽은 것은 오려서 모아 둬요 (소지품의 "오려 둔 글").

## 연구소의 성격(theme)마다 [신문, 잡지, 논문]. 신문은 가장 가까운 도시, 잡지는 둘째로 가까운 도시, 논문은 후보를 가장 많이 줄여 주는 또 다른 도시에서 본 방향이에요
const CITY := [
	["그레이하버 저널 6면\n\n작은 마을이 도시 하나만큼 전기를 쓴다\n\n전력 회사는 계기가 고장 났다고 했다. 세 번 갈았는데 세 번 다 같았다.\n%s에서 %s으로 한참 떨어진 마을이다.\n이름은 싣지 말라는 전화를 받았다.",
		"월간 정원사. 독자의 편지\n\n비료 트럭이 밤에만 옵니다. 온실은 한 채도 없는데 말이에요.\n빈집 마당에는 한겨울에도 꽃이 핍니다. 벌은 한 마리도 앉지 않아요.\n\n편지에 찍힌 소인은 %s의 %s에 있는 우체국 것이다.",
		"식물 세포의 끝없는 분열에 대하여. 로웬 외 넷\n\n시들지 않는 조직은 빛이 없어도 자란다. 심는 대상은 가리지 않는다.\n\n감사의 말. 땅 밑을 빌려준, %s에서 %s으로 가면 있는 작은 마을에 감사드린다.\n주민들은 아직 이 사실을 모른다."],
	["그레이하버 저널 사회면\n\n가축 실은 트럭 또 사라져\n\n이번 달에만 열한 대. 마지막으로 찍힌 곳은 모두 %s의 %s 길목이다.\n경찰은 그 앞에 작은 마을 하나밖에 없다며 수색을 접었다.",
		"주말 사냥꾼 12월호\n\n이상한 발자국 사진을 받았습니다.\n곰만 한데 발가락이 다섯이고, 두 발로 서서 달렸습니다.\n%s에서 %s으로 가다 나오는 마을의 정육점 주인이 보내 주셨습니다.\n그 뒤로 전화를 안 받으십니다.",
		"포유류의 회복 한계. 로웬 외 셋\n\n숨이 멎은 개체 마흔 가운데 서른아홉이 여섯 시간 안에 일어섰다.\n나머지 하나는 찾지 못했다.\n\n감사의 말. 짐승을 내준 농가들에 감사드린다. 돌려주지 못해 미안하다.\n농가들의 주소는 모두 %s에서 %s이다."],
	["그레이하버 저널 건강면\n\n무료 임상 시험, 돌아온 사람이 없다\n\n지원자 예순 명의 가족이 병원을 찾았지만 병원은 처음부터 없었다.\n버스는 %s에서 %s으로 떠났다고 한다.",
		"당신의 건강. 기적의 치료 특집\n\n말기 환자 여러분, 아직 늦지 않았습니다. 재워 드리고 먹여 드립니다.\n%s에서 %s 방향, 조용한 마을입니다. 밤에 우는 소리가 나도 놀라지 마십시오.\n\n마지막 줄은 누가 까맣게 칠해 놓았다.",
		"사망 이후의 언어 기능. 로웬 외 여섯\n\n환자 7호는 죽은 지 이틀째에 자기 이름을 말했다. 11호는 우리 이름을 말했다.\n\n감사의 말. 침대를 내어 준 마을에 감사드린다. 빈 침대는 이제 없다.\n마을은 %s에서 %s이라고만 적어 둔다."],
	["그레이하버 저널 2면\n\n국방부, 지도에 없는 도로를 닦다\n\n공사는 %s의 %s에서 멈췄다. 그 끝에는 작은 마을뿐이다.\n국방부는 도로가 없다고 했다. 기자가 서 있는 그 도로가.",
		"총과 사람 가을호\n\n이름 없는 총의 소문\n\n탄피가 없고, 벽 뒤를 쏘고, 얼리기도 한다는 총 이야기입니다.\n술집에서 떠들던 군인은 %s에서 %s으로 가는 버스를 탔습니다. 다음 주에도 떠들기로 했는데 안 왔습니다.",
		"물리지 않는 섬유에 대하여. 저자 이름은 지워져 있다\n\n이빨 이천 번을 견뎠다. 안에 든 것은 한 번도 다치지 않았다.\n무엇이 들어 있었는지는 적지 않는다.\n\n감사의 말. 소음을 참아 준 주민들께 감사드린다.\n시험장은 %s에서 %s으로 간 곳에 있었다. 더는 적지 않는다."],
	["그레이하버 저널 문화면\n\n도서관 다섯 곳에서 같은 책이 사라졌다\n\n모두 죽지 않는 세포에 관한 책이다. 빌려 간 사람의 주소는 다 같았다.\n%s에서 %s으로 가면 있는 마을. 그 주소에는 빈터만 있다.",
		"퍼즐과 암호 9월호. 이달의 정답자 없음\n\n이번 문제는 라디오에서 받아 적은 숫자였습니다. 저희도 답을 모릅니다.\n전파를 재 보니 %s의 %s 땅속에서 나왔습니다. 땅속에서요.",
		"기억의 보존과 복제. 로웬 외 둘\n\n사람은 잊지만 기록은 잊지 않는다. 그래서 사람을 기록으로 옮기기로 했다.\n열두 명을 옮겼다. 열두 명이 지금도 문을 열어 달라고 한다.\n\n감사의 말. 서늘한 지하를 내준 마을에 감사드린다.\n찾아올 사람을 위해 적는다. %s에서 %s."],
]

## 마을에 흩어진 글 [수상한 사람들, 허름한 집의 방향, 옷장]. 가운데 글에만 방향이 들어가요
const TOWN := [
	["꽃집 외상 장부\n\n군화 신은 손님이 또 왔다. 꽃은 안 보고 제초제만 있는 대로 달라고 한다.\n목에 검은 카드를 걸고 있었다. 해 뜨는 그림이 찍힌 카드.\n어디서 왔냐고 하니까 땅을 보고 웃었다.",
		"아이의 그림일기\n\n마을 %s에 있는 낡은 집에 갔다. 마당에 꽃이 피어 있었다.\n꺾었더니 꽃이 내 손가락을 잡았다.\n엄마가 다시는 가지 말라고 했다.",
		"배관공의 견적서\n\n마을 끝 빈집. 수도 요금이 온 마을 것보다 많음.\n물이 새는 데를 찾다가 안방 구석 옷장 밑에서 멈춤. 마룻장에서 온기가 올라옴.\n옷장은 바닥에 자국이 나 있음. 자주 옮기는 옷장임.\n집주인이 돈을 두 배로 주고 돌려보냄."],
	["정육점 문에 붙은 종이\n\n군부대에 고기 안 팝니다.\n날것으로 백 근씩 가져가면서 뼈까지 달라는 이유를 말해 줄 때까지.\n\n밑에 다른 글씨. 검은 카드 목에 건 놈들은 외상도 안 됨.",
		"목장 주인의 쪽지\n\n송아지가 또 없어졌다. 핏자국은 마을 %s으로 난 숲길을 따라갔다.\n끝에는 다 쓰러져 가는 집 한 채뿐이다.\n땅에 귀를 대니 밑에서 무언가 뛰었다. 네 발이었다가, 두 발이었다.",
		"떠돌이의 수첩\n\n빈집에서 하룻밤 잤다. 구석의 옷장이 밤새 흔들렸다.\n아래에서 무언가가 밀어 올리는 것처럼.\n옷장을 부술까 하다가 생각했다. 저 무거운 것을 누가, 무엇을 막으려고 얹어 놓았나."],
	["약국 처방전 묶음\n\n같은 사람이 재우는 약을 상자째 가져간다. 환자 이름은 번호로 적혀 있다.\n목에 건 검은 카드에 피가 묻어 있었다.\n닦으라고 휴지를 줬더니 손을 떨었다.",
		"요양원 간호사의 편지\n\n언니, 밤마다 마을 %s에서 사람들이 울어. 거기에는 빈집 한 채밖에 없는데.\n어제는 우는 소리가 노래가 됐어. 우리 할아버지들이 다 같이 따라 불렀어.\n가사를 아무도 모르는데 다 같이.",
		"이사 업체 작업표\n\n품목 옷장 1. 요청 사항, 안방 구석의 뚜껑 위에 정확히 올려 둘 것.\n뚜껑이 뭐냐고 물으니 우물이라고 함. 우물에 자물쇠를 다는 집은 처음 봄.\n내리다가 밑에서 고맙습니다 하는 소리를 들음."],
	["술집 벽의 외상값\n\n김 상병 맥주 넷. 데이브 맥주 일곱, 부서진 의자 하나.\n데이브가 담보로 검은 카드를 맡겼다가 새벽에 울면서 찾으러 왔다.\n그게 없으면 문이 안 열리고, 문이 안 열리면 죽는다고.",
		"경비원의 순찰 기록\n\n땅이 또 울렸다. 창문이 떨릴 만큼.\n마을 %s에 있는 빈집 쪽이다. 가 보니 굴뚝에서 화약 냄새가 났다.\n굴뚝 밑에는 난로가 없었다.",
		"중고 가구상의 메모\n\n빈집에서 옷장을 사 오려다 못 들었다. 바닥에 볼트로 박아 놓은 줄 알았는데\n들어 보니 밑에 쇠뚜껑이 있었다. 군인이 나타나 총을 겨누었다. 빈집에서.\n옷장은 부수기 전에는 못 움직인다. 아는 사람이 밀면 몰라도."],
	["우체부의 불평\n\n주소 없는 소포가 매주 온다. 전부 책과 필름이다.\n받는 사람은 목에 검은 카드를 건 군인. 이름을 물으면 매번 다른 이름을 댄다.\n지난주에는 자기 이름을 잊어버렸다고 했다.",
		"전파상 주인의 노트\n\n라디오에서 숫자를 읽는 목소리가 난다. 안테나를 돌려 보니 마을 %s의 낡은 집이다.\n열흘 전부터 목소리가 숫자 대신 내 이름을 읽는다.\n이사 간다.",
		"빈집에서 주운 녹음 대본\n\n옷장 문을 열고, 닫고, 다시 연다. 안에는 옷이 없다.\n옷장 밑을 두드린다. 똑, 똑똑.\n아래에서 똑같이 두드린다.\n\n대본 끝에 빨간 글씨. 옷장을 절대로 치우지 말 것."],
]
const BEES := "계간 양봉. 할머니의 벌통\n\n%s에서 %s으로, 길이 끊긴 데서 한참 더 들어간 숲에 벌통을 치는 할머니가 있다.\n벌을 달랠 때 쓴쑥과 재를 섞어 태우는데, 그 연기 곁에는 짐승도 파리도 얼씬하지 않는다.\n손주가 유명한 박사라고 자랑하면서 이름은 끝내 안 알려 주었다.\n\n여백에 볼펜으로 적혀 있다. 로웬은 틀림없이 그리로 갔다. 우리도 가자. 하나."

## 신문이나 책이 있을 법한 곳. 앞의 것일수록 먼저 봐요
const SHELVES: Array[String] = ["magazines", "bookisland", "bookshelf", "cubicle", "desk", "reception", "register", "lectern", "schooldesk", "table", "cafetable", "bed"]
const READERS: Array[String] = ["bookstore", "office", "academy", "school", "hospital", "clinic", "unimain", "unicancer", "pcbang", "cafe", "convenience", "bank", "department", "mall", "hotel", "townhall", "library", "cityhall", "post"]
const LUCK := 4                        # 글 읽을 만한 건물이 있는 구역 백 곳 가운데 이만큼에 하나씩
const BEES_AT := 6                     # 이만큼 읽었는데도 꿀벌 이야기를 못 봤으면 다음은 꼭 그것이에요

var main: Node
var world: WorldMap
var player: Player
var loading := false
var read := {}                         # 읽은 글 → 읽은 차례 ("c03" 연구소 0의 넷째..., "t12", "bee")
var towns := {}                        # 어느 마을 밑인지 아는 연구소 번호
var carded := {}                       # 카드를 지닌 군인을 쓰러뜨린 마을


func _ready() -> void:
	world.sector_loaded.connect(arrive)


func labs() -> Array[Dictionary]:
	return world.plan.labs if world.plan != null and Era.traced() else ([] as Array[Dictionary])


# ---------------------------------------------------------------- 글 놓기

func arrive(key: Vector2i) -> void:
	if loading or key.y < 0 or world.test_map or labs().is_empty() or world.plan.kind_at(key) == Region.WILD:
		return
	var t := world.plan.town_at(key)
	if t.is_empty():
		return
	if int(t["rank"]) > 0:
		_in_city(key)
		return
	for i in labs().size():
		if labs()[i]["name"] == t["name"]:
			_in_town(key, i)


func _in_city(key: Vector2i) -> void:
	if posmod(hash([world.plan.seed, key.x, key.y, "trail"]), 100) >= LUCK:
		return
	var id := next_clue(key)
	var s: Sector = world._sectors.get(key)
	if id == "" or s == null:
		return
	for c: Vector2i in s.things:
		var t: Dictionary = s.things[c]
		if t.has("trail"):
			if read.has(t["trail"]) and not t.get("seen", false):
				t["trail"] = id
				t["text"] = city_text(id)
			return
	var at := _spot(s, READERS)
	if at.x >= 0:
		_put(at, id, city_text(id))


## 이 구역에 놓을, 아직 안 읽은 글
func next_clue(key: Vector2i) -> String:
	var left: Array[String] = []
	if not read.has("bee"):
		if pages() >= BEES_AT:
			return "bee"
		left.append("bee")
	for i in labs().size():
		for k in 3:
			var id := "c%d%d" % [i, k]
			if not read.has(id):
				left.append(id)
	return left[posmod(hash([key.x, key.y, world.plan.seed]), left.size())] if not left.is_empty() else ""


## 큰 도시에서 읽은 글의 수
func pages() -> int:
	return read.keys().filter(func(id: String) -> bool: return id[0] == "c").size()


## 마을의 구역들 가운데 글이 있는 세 곳
func town_keys(i: int) -> Array[Vector2i]:
	var one: Dictionary = world.plan.towns[labs()[i]["town"]]
	var all: Array[Vector2i] = []
	var r := int(one["r"]) + 1
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var key := Vector2i(int(one["x"]) + x, int(one["y"]) + y)
			if world.plan.kind_at(key) != Region.WILD and world.plan.town_at(key).get("name", "") == one["name"] and not world.plan.places.has(key) and not world.plan.is_wet(key):
				all.append(key)
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hash([a.x, a.y, world.plan.seed]) < hash([b.x, b.y, world.plan.seed]))
	return all.slice(0, 3)


func _in_town(key: Vector2i, i: int) -> void:
	var k := town_keys(i).find(key)
	if k < 0:
		return
	var s: Sector = world._sectors.get(key)
	if k == 0 and not carded.has(i):
		_guard(s, key, i)
	var id := "t%d%d" % [i, k]
	if read.has(id) or s == null or s.things.values().any(func(t: Dictionary) -> bool: return t.get("trail", "") == id):
		return
	var at := _spot(s, [])
	if at.x >= 0:
		_put(at, id, town_text(i, k))


## 출입증을 목에 건 채 마을을 헤매는 군인 하나
func _guard(s: Sector, key: Vector2i, i: int) -> void:
	for z: Node in main.zombies.get_children():
		if z.has_meta("card") and int(z.get_meta("card")) == i:
			return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key.x, key.y, "card"])
	for n in 60:
		var c := world.random_open_in(s.key, rng, false)
		if c.x >= 0 and world.zone_of(c) < 0 and not world.kept_out(c):
			main._make_zombie(c, "soldier").set_meta("card", i)
			return


## 카드를 지닌 놈이 쓰러졌어요 (zombie.gd)
func dropped(z: Zombie) -> void:
	carded[int(z.get_meta("card"))] = true
	world.drop_loot(world.cell_of(z.position), z.level, {"labcard": 1})
	player.message.emit("쓰러진 군인의 목줄에서 검은 카드가 떨어졌다")


func _put(c: Vector2i, id: String, text: String) -> void:
	world.put_thing(c, {"id": "note", "rot": 0, "trail": id, "text": text})


## 건물 안에서 책상이나 책장 앞의 바닥. 건물이 없으면 길가
func _spot(s: Sector, types: Array[String]) -> Vector2i:
	if s == null:
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_n := 99
	for b: Dictionary in s.buildings:
		if not types.is_empty() and not b["type"] in types:
			continue
		for y in range(int(b["y"]), int(b["y"]) + int(b["h"])):
			for x in range(int(b["x"]), int(b["x"]) + int(b["w"])):
				var c := Vector2i(x, y)
				if not s.has(c) or s.tile_at(c) != "f" or s.things.has(c) or world.has_loot(c, 0) or not world.walkable(c, 0):
					continue
				var n := SHELVES.size()
				for d in WorldMap.DIRS:
					if world.furniture.has(c + d):
						var k := SHELVES.find(world.furniture[c + d]["type"])
						if k >= 0:
							n = mini(n, k)
				if n < best_n:
					best = c
					best_n = n
	if best.x >= 0 or not types.is_empty():
		return best
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.key.x, s.key.y, "spot"])
	return world.random_open_in(s.key, rng, true)


# ---------------------------------------------------------------- 글

## 화면에 보이는 방향 (forts.gd의 bearing과 같아요)
static func way(from: Vector2i, to: Vector2i) -> String:
	var v := Vector2(to - from)
	return ["동쪽", "남동쪽", "남쪽", "남서쪽", "서쪽", "북서쪽", "북쪽", "북동쪽"][posmod(roundi(Vector2(v.x - v.y, (v.x + v.y) * 0.5).angle() / (PI / 4.0)), 8)]


## 그 자리에서 가까운 큰 도시 (n = 몇 번째로 가까운지)
func city_by(key: Vector2i, n: int) -> Dictionary:
	var all: Array = world.plan.towns.filter(func(t: Dictionary) -> bool: return int(t["rank"]) > 0)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Vector2(int(a["x"]) - key.x, int(a["y"]) - key.y).length_squared() < Vector2(int(b["x"]) - key.x, int(b["y"]) - key.y).length_squared())
	return all[mini(n, all.size() - 1)]


## 논문에 적힐 도시의 차례: 앞의 두 방향으로도 남는 마을을 가장 많이 걸러 내는, 되도록 가까운 도시
func third_city(at: Vector2i) -> int:
	var left: Array[Vector2i] = []
	for t in world.plan.towns:
		if int(t["rank"]) == 0:
			left.append(Vector2i(t["x"], t["y"]))
	var from := func(k: int) -> Vector2i: return Vector2i(city_by(at, k)["x"], city_by(at, k)["y"])
	for k in 2:
		var c: Vector2i = from.call(k)
		left = left.filter(func(v: Vector2i) -> bool: return way(c, v) == way(c, at))
	var best := 2
	var least := left.size() + 1
	for k in range(2, 14):
		var c: Vector2i = from.call(k)
		var n := left.filter(func(v: Vector2i) -> bool: return way(c, v) == way(c, at)).size()
		if n < least:
			least = n
			best = k
	return best


func city_text(id: String) -> String:
	if id[0] == "h":                       # 연구원들에게 들은 말
		return main.refuge.recall(int(id[1]), int(id[2]))
	if id == "bee":
		var c := city_by(world.plan.refuge, 0)
		return BEES % [c["name"], way(Vector2i(c["x"], c["y"]), world.plan.refuge)]
	var i := int(id[1])
	var k := int(id[2])
	var one := labs()[i]
	var t: Dictionary = world.plan.towns[one["town"]]
	var at := Vector2i(t["x"], t["y"])
	var text: String = CITY[int(one["theme"])][k]
	var city := city_by(at, third_city(at) if k == 2 else k)
	return text % [city["name"], way(Vector2i(city["x"], city["y"]), at)]


func town_text(i: int, k: int) -> String:
	var one := labs()[i]
	var t: Dictionary = world.plan.towns[one["town"]]
	var text: String = TOWN[int(one["theme"])][k]
	return text % way(Vector2i(t["x"], t["y"]), one["key"]) if k == 1 else text


## 글을 읽었을 때 (main.gd)
func note(t: Dictionary) -> void:
	var id := String(t.get("trail", ""))
	if id == "":
		return
	t["seen"] = true
	if read.has(id):
		return
	read[id] = read.size()
	for key: Vector2i in world.loaded_keys():      # 곁의 구역에 놓인 같은 글은 다른 글로 바뀌어요
		arrive(key)
	player.gain_tree_xp("mind", 14.0)
	if player.get_item("scraps") < 1:
		player.add_item("scraps", 1)
	if id == "bee":
		player.message.emit("꿀벌 이야기를 오려 두었다. 숲이라는 말에 볼펜으로 밑줄이 그어져 있다")
		return
	var i := int(id[1])
	if id[0] == "c" and not towns.has(i) and _all("c", i):
		know_town(i)
		player.message.emit("세 글이 한 마을을 이야기하는 것 같다. 방향을 겹쳐 보면 어디인지 짚을 수 있을지도 모른다")
	elif id[0] == "t" and _all("t", i):
		know_house(i)
		player.message.emit("허름한 집, 구석의 옷장. 무엇을 찾아야 하는지 알겠다")


func _all(what: String, i: int) -> bool:
	return read.has("%s%d0" % [what, i]) and read.has("%s%d1" % [what, i]) and read.has("%s%d2" % [what, i])


func know_town(i: int) -> void:
	towns[i] = true


func know_house(i: int) -> void:
	towns[i] = true
	main.underground.labs.sure[i] = true


## 연구원들에게 들은 말도 오려 둔 글 사이에 적어 둬요 (refuge.gd)
func heard(n: int, i: int) -> void:
	read["h%d%d" % [n, i]] = read.size()
	if player.get_item("scraps") < 1:
		player.add_item("scraps", 1)


## 지도에 적힌 자리: 직접 찾아낸 곳뿐이에요
func marks() -> Array:
	var out := []
	for i: int in main.underground.labs.opened:
		if i < labs().size():
			out.append([Vector2(Vector2i(labs()[i]["key"]) * 64 + Vector2i(32, 32)), "허름한 집"])
	if main.refuge.met and not labs().is_empty():
		out.append([Vector2(world.plan.refuge * 64 + Vector2i(32, 32)), "로웬 박사의 집"])
	return out


## 오려 둔 글을 넘겨 보는 창
class ScrapAsk extends Ask:
	var trail: Trail
	var at := 0

	func _init(t: Trail) -> void:
		trail = t
		at = maxi(0, t.read.size() - 1)

	func all() -> Array:
		var out: Array = trail.read.keys()
		out.sort_custom(func(a: String, b: String) -> bool: return int(trail.read[a]) < int(trail.read[b]))
		return out

	func text() -> String:
		var ids := all()
		if ids.is_empty():
			return "오려 둔 글\n\n아직 아무것도 없다."
		var id: String = ids[clampi(at, 0, ids.size() - 1)]
		return (trail.town_text(int(id[1]), int(id[2])) if id[0] == "t" else trail.city_text(id)) + ("\n\n◀  넘겨 보기  ▶" if ids.size() > 1 else "")

	func turned(way: int) -> void:
		at = posmod(at + way, maxi(1, trail.read.size()))
		Sfx.play("page")


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"read": read, "towns": towns.keys(), "carded": carded.keys()}


func from_save(d: Dictionary) -> void:
	loading = false
	read = {}
	for id: String in d.get("read", {}):
		read[id] = int(d["read"][id])
	towns = {}
	for i: Variant in d.get("towns", []):
		towns[int(i)] = true
	carded = {}
	for i: Variant in d.get("carded", []):
		carded[int(i)] = true
	for key: Vector2i in world.loaded_keys():
		arrive(key)
