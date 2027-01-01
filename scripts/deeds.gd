class_name Deeds
extends Node
## 도시의 시설에서 하는 일 (시설은 amenity.gd). 정해 둔 물건(AT) 옆에서 E를 누르면 고를 수 있어요
##   주유기      땅속 탱크에 남은 기름을 통에 받거나 곁에 세운 차에 넣어요. 전기가 끊기면 손잡이를 돌려야 해서 느리고 시끄러워요
##   쌓인 폐차   연장으로 부품을 떼요. 시끄럽고, 가끔 위의 차가 미끄러져 내려요
##   압착기      기름을 넣고 돌려 고철을 뽑아요. 온 동네가 다 들어요
##   금고와 대여 금고, 창구, 인출기   조용히 오래 걸리거나 빠르고 시끄럽거나
##   도시 모형   그 도시의 거리를 모두 지도에 옮겨요.   판사석   마음에 걸리는 일을 털어놔요
##   밸브, 가스, 약장   맑은 물, 버너의 가스, 약.   송출 장치   노래를 틀어 놈들을 불러 모아요.   송신탑   올라가서 둘러봐요
##   영사기      영화를 틀어요. 보면 마음이 풀리지만 소리가 멀리 가요.   책장   책을 찾아요.   놀이기구   하루에 한 번은 웃어요
##   무덤        꽃을 놓거나, 파헤치거나 (죄책감, 가끔은 임자가 일어나요).   약재장과 약탕기   약을 찾고 달여요.   소독약, 샤워기, 다이빙대
##   쓰레기      뒤져요. 별게 다 나오지만 더러워지고 탈이 날 수 있어요

const REACH := 1.7                # 물건의 가장자리에서 손이 닿는 거리 (칸)
const DAY := 7200.0
const HOSE := 5.5                 # 주유 호스가 닿는 거리 (칸)
## 물건 → [하는 일의 갈래, 창의 제목]
const AT := {
	"fuelisle": ["pump", "주유기"], "fuelretro": ["pump", "주유기"], "fuelold": ["pump", "손잡이 주유기"],
	"wreckstack0": ["strip", "쌓인 폐차"], "wreckstack1": ["strip", "쌓인 폐차"], "wreckstack2": ["strip", "쌓인 폐차"],
	"vaultdoor": ["vault", "금고 문"], "depositwall": ["boxes", "대여 금고"], "tellerdesk": ["till", "창구"], "atm": ["atm", "현금 인출기"], "mapmodel": ["model", "도시 모형"], "courtbench": ["bench", "판사석"],
	"mkneedle": ["lookout", "하늘바늘 전망대"], "mkmill": ["lookout", "큰바람 풍차"], "mkfurnace": ["lookout", "제1 용광로"], "mkwheel": ["lookout", "하늘 동전"], "mkdome": ["lookout", "별지기 천문대"], "mklight": ["lookout", "안개 절벽 등대"],
	"mkboot": ["lookout", "거인의 장화"], "mkwater": ["lookout", "올드밀 큰물레"], "mksilos": ["lookout", "황금 이삭 탑"], "mkpools": ["lookout", "하얀 온천 계단"], "mkbell": ["lookout", "사랑의 종탑"], "mkdish": ["lookout", "하늘 귀"], "mkjump": ["lookout", "은빛 점프대"], "mkcool": ["lookout", "쌍둥이 냉각탑"], "mkstair": ["lookout", "돌아 오르는 계단"],
	"valvewheel": ["valve", "큰 밸브"], "gasvalve": ["gas", "가스 밸브"], "mixdesk": ["air", "송출 장치"], "bigmast": ["climb", "송신탑"], "medcab": ["meds", "약장"],
	"golfflag": ["putt", "골프 구멍"], "drivemat": ["swing", "연습 타석"], "tankring": ["net", "수조"], "fishwall": ["net", "수조"], "touchpool": ["net", "손 넣는 못"], "jellytube": ["gaze", "해파리 기둥"],
	"firering": ["camp", "모닥불 자리"], "domepod": ["tent", "돔 천막"], "bigtent": ["tent", "천막"], "aframe": ["tent", "세모 오두막"], "tipi": ["tent", "장대 천막"], "pyeongsang": ["tent", "평상"],
	"manhole": ["down", "맨홀"], "ladderup": ["up", "사다리"], "drainmap": ["drain", "하수도 도면"], "moonstill": ["still", "증류기"], "steampipes": ["steam", "증기 배관"], "shanty": ["tent", "판자 천막"], "gatorplush": ["gator", "하얀 악어"],
	"lbpod": ["pod", "유리 받침대"], "dawncase": ["case", "서리 낀 통"], "spanphone": ["span", "인터폰"],
	"labtrap": ["hatch", "마룻바닥의 뚜껑"], "labgate": ["seal", "두꺼운 철문"], "wardrobe": ["shove", "옷장"],
	"washer": ["launder", "세탁기"], "dryer": ["launder", "건조기"], "barberchair": ["trim", "이발 의자"],
	"projector": ["film", "영사기"], "bookwall": ["shelf", "벽 책장"], "bookstack": ["shelf", "책장"], "cardfile": ["card", "도서 카드함"], "bigglobe": ["globe", "큰 지구본"],
	"swings": ["ride", "그네"], "merrygo": ["ride", "뺑뺑이"], "springhorse": ["ride", "흔들 말"], "neolttwigi": ["ride", "널"], "highswing": ["ride", "높은 그네"], "seesaw": ["ride", "시소"], "pgtune": ["tune", "두드리는 악기"],
	"gvwhite": ["tomb", "하얀 비석"], "gvcelt": ["tomb", "고리 십자가"], "gvwood": ["tomb", "나무 십자가"], "gviron": ["tomb", "주물 십자가"], "gvroof": ["tomb", "지붕 얹은 십자가"], "gvmound": ["tomb", "봉분"], "gvvault": ["tomb", "땅 위의 납골당"], "gvtag": ["tomb", "이름표가 걸린 나무"],
	"herbtable": ["brew", "약탕기"], "chlorine": ["bleach", "소독약 통"], "showerwall": ["shower", "샤워기"], "divetower": ["dive", "다이빙대"], "lifechair": ["chair", "안전 요원 의자"],
	"crusher": ["press", "압착기"], "trashheap0": ["rummage", "쓰레기 더미"], "trashheap1": ["rummage", "쓰레기 더미"],
}
## 쓰레기 더미에서 나오는 것: [물건, 무게, 가장 많이 몇 개]
const JUNK := [["glassbottle", 9, 3], ["bottle", 9, 3], ["scrap", 14, 4], ["plank", 8, 3], ["rotten", 8, 2], ["can", 5, 2], ["part", 6, 2], ["tire", 3, 1], ["battery", 4, 2], ["alarmclock", 2, 1], ["journal", 3, 1], ["lighter", 3, 1], ["boombox", 1, 1], ["harmonica", 1, 1], ["tape_c", 1, 1], ["soap", 2, 1], ["radio", 1, 1]]

var main: Node
var world: WorldMap
var player: Player
var near := Vector2i(-1, -1)      # 손이 닿는 물건의 본래 칸
var what := ""                    # 그 물건의 이름
var log := {}                     # "x,y/일" → 때나 횟수
var tanks := {}                   # 주유소의 구역 "x,y" → 땅속 탱크에 남은 기름 (연료통)
var songs: Array = []            # 방송국에서 틀기로 한 노래 {"x", "y", "at" (때), "n" (남은 번)}
var _tick := 0.0


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_scan()
		_play()


func _scan() -> void:
	near = Vector2i(-1, -1)
	what = ""
	if world.aboard or world.plan == null or player.vehicle != null or player.near_vehicle != null or player.dead or player.level != 0 or world.floors.now != 0:
		return
	var at := player.position / WorldMap.TILE
	var c := world.cell_of(player.position)
	var least := REACH
	for y in range(-2, 3):
		for x in range(-2, 3):
			var q := c + Vector2i(x, y)
			var t := world.thing_at(q)
			if t.is_empty():                   # 가게 안의 가구 (세탁기, 이발 의자)
				var f: String = world.furniture.get(q, {}).get("type", "")
				if f == "wardrobe" and not main.underground.labs.loose(q):
					continue
				if AT.has(f) and at.distance_to(at.clamp(Vector2(q), Vector2(q + Vector2i.ONE))) < least:
					least = at.distance_to(at.clamp(Vector2(q), Vector2(q + Vector2i.ONE)))
					near = q
					what = f
				continue
			var o := Vector2i(int(t["of"][0]), int(t["of"][1])) if t.has("of") else q
			var id: String = world.thing_at(o).get("m", "") if t.has("of") else t.get("m", t["id"])
			var d := at.distance_to(at.clamp(Vector2(q), Vector2(q + Vector2i.ONE)))
			if AT.has(id) and d < least:
				least = d
				near = o
				what = id


func hint() -> String:
	return "" if what == "" else "E: " + String(AT[what][1])


func touch() -> bool:
	if what == "" or player.vehicle != null:
		return false
	main.open_ask(DeedAsk.new(self, near, what))
	return true


## 이 칸이 든 큰 자리 (grand.gd)
func site(c: Vector2i) -> Dictionary:
	var k := world.sector_key(c)
	for one: Dictionary in world.plan.grands:
		if Rect2i(one["at"], one["size"]).has_point(k):
			return one
	return {}


func mark(c: Vector2i, id: String) -> float:
	return float(log.get("%d,%d/%s" % [c.x, c.y, id], 0.0))


func note(c: Vector2i, id: String, v: float) -> void:
	log["%d,%d/%s" % [c.x, c.y, id]] = v


## 창의 첫 설명
func line(c: Vector2i, id: String) -> String:
	match String(AT[id][0]):
		"pump":
			return "화면에 불이 들어와 있다." if world.power_at(c) else "화면이 꺼져 있다. 옆구리에 비상 손잡이가 접혀 있다."
		"strip":
			return "세 대가 포개져 있다. 맨 위의 것이 조금 기울었다." if mark(c, "strip") < 3.0 else "쓸 만한 것은 다 떼어 냈다."
		"press":
			return "유압 기름 냄새가 난다. 틀 안에 반쯤 눌린 차가 끼어 있다."
		"valve":
			return "관 속에서 물이 낮게 운다. 맑은 물이다."
		"gas":
			return "관이 미지근하다. 달걀 썩는 냄새가 난다."
		"air":
			return "바늘 두 개가 조용히 누워 있다." if not world.power_at(c) else "바늘 두 개가 가늘게 떤다."
		"climb":
			return "사다리가 구름 쪽으로 곧게 올라간다."
		"lookout":
			return "꼭대기를 보려면 고개를 한참 젖혀야 한다."
		"putt":
			return "공 하나가 구멍에서 세 걸음쯤에 멈춰 있다."
		"swing":
			return "바구니에 공이 수북하다. 멀리 철망이 보인다."
		"net":
			return "아직 살아 있는 것이 있다." if mark(c, "net") < 3.0 else "물만 남았다."
		"gaze":
			return "희미하게 빛나며 떠오르고 가라앉는다."
		"camp":
			return "재 밑에 불씨가 남아 있을 것 같다." if world.now - mark(c, "camp") > 2400.0 or mark(c, "camp") == 0.0 else "불이 탄다."
		"tent":
			return "주인은 짐을 두고 떠났다." if mark(c, "tent") == 0.0 else "안은 비었다."
		"pod", "case", "span":
			return main.crossing.line(c, String(AT[id][0]))
		"hatch", "seal", "shove":
			return main.underground.labs.line(c, String(AT[id][0]))
		"down":
			return "뚜껑의 구멍으로 물소리와 찬 바람이 올라온다."
		"up" when Lab.slot_at(c) >= 0:
			return "사다리 끝에 네모난 뚜껑이 보인다."
		"up":
			return "녹슨 사다리 끝에 동전만 한 빛이 몇 개 떠 있다."
		"drain":
			return "물길과 맨홀이 가는 선으로 그려져 있다."
		"still":
			return "구리 통에서 단내가 난다." if world.now - mark(c, "still") > DAY or mark(c, "still") == 0.0 else "통이 비었다. 다시 차려면 하루는 걸린다."
		"steam":
			return "배관이 아직 뜨겁다." if world.power_at(c) else "배관이 식어 미지근하다."
		"gator":
			return "누군가 하얗게 칠한 봉제 악어다. 이름표에 '진짜임'이라고 적혀 있다."
		"launder":
			return "둥근 유리문 안에 누군가의 빨래가 남아 있다."
		"trim":
			return "거울 속의 얼굴이 낯설다."
		"meds":
			return "유리문 안에 이름표 붙은 약봉지가 가득하다." if mark(c, "meds") == 0.0 else "약장은 비었다."
		"vault":
			return "둥근 강철 문이 닫혀 있다. 다이얼은 아직 매끄럽게 돈다." if mark(c, "vault") == 0.0 else "문이 열려 있다."
		"boxes":
			return "작은 문 여든네 개. 저마다 누군가의 비밀이다." if mark(c, "boxes") < 6.0 else "더 열 만한 문이 없다."
		"till":
			return "서랍이 반쯤 열려 있다." if mark(c, "till") == 0.0 else "서랍은 비었다."
		"atm":
			return "화면에 '잠시만 기다려 주십시오'라고 떠 있다." if world.power_at(c) else "화면이 꺼져 있다."
		"model":
			return "거리와 강을 그대로 줄여 놓았다. 누가 핀을 잔뜩 꽂아 두었다."
		"bench":
			return "빈 법정이 내려다보인다. 의사봉이 옆으로 굴러 있다."
		"film":
			return "필름이 걸린 채로 멈춰 있다." if not world.power_at(c) else "램프가 뜨뜻하다. 필름이 걸려 있다."
		"shelf":
			return "빠진 이처럼 군데군데 비었다." if mark(c, "shelf") == 0.0 else "볼 만한 것은 다 보았다."
		"card":
			return "작은 서랍마다 손글씨가 빼곡하다."
		"globe":
			return "바다 쪽에 손때가 묻었다."
		"ride":
			return "바람에 조금 흔들린다."
		"tune":
			return "색색의 관이 키대로 서 있다."
		"tomb":
			return "흙이 가라앉아 있다." if mark(c, "dug") == 0.0 else "파헤친 자리다."
		"brew":
			return "단지 밑에 재가 남았다. 쓴 냄새가 배어 있다."
		"bleach":
			return "눈이 맵다." if mark(c, "bleach") == 0.0 else "통이 비었다."
		"shower":
			return "꼭지에서 물이 한 방울씩 떨어진다." if world.power_at(c) else "꼭지가 말랐다."
		"dive":
			return "맨 위의 판이 하늘로 뻗어 있다."
		"chair":
			return "호루라기가 팔걸이에 걸려 있다."
		"rummage":
			return "파리가 새까맣게 앉았다 날아오른다." if mark(c, "rummage") < 3.0 else "더 뒤질 것이 없다."
	return ""


## 할 수 있는 일들: [[글, 하는 일, 덧붙이는 말], ...]
func acts(c: Vector2i, id: String) -> Array:
	match String(AT[id][0]):
		"pump": return _pump(c)
		"strip": return _strip(c)
		"press": return _press(c)
		"rummage": return _rummage(c)
		"vault": return _vault(c)
		"valve": return _valve(c)
		"gas": return _gas(c)
		"air": return _air(c)
		"climb": return _climb(c)
		"lookout": return _lookout(c, id)
		"meds": return _meds(c)
		"putt": return _putt(c)
		"swing": return _swing(c)
		"net": return _net(c)
		"gaze": return _gaze(c)
		"camp": return _camp(c)
		"tent": return _tent(c)
		"launder": return _launder(c)
		"pod", "case", "span": return main.crossing.acts(c, String(AT[id][0]))
		"hatch", "seal", "shove": return main.underground.labs.acts(c, String(AT[id][0]))
		"down", "up": return _rungs(c, String(AT[id][0]) == "up")
		"drain": return _drain(c)
		"still": return _still(c)
		"steam": return _steam(c)
		"gator": return _gator(c)
		"trim": return _trim()
		"boxes": return _boxes(c)
		"till": return _till(c)
		"atm": return _atm(c)
		"model": return _model(c)
		"bench": return _bench(c)
		"film": return _film(c)
		"shelf": return _shelf(c)
		"card": return _card(c)
		"globe": return _daily(c, "globe", "지구본을 돌려 짚어 본다", 4.0, "", 0.0, 5.0, ["손가락이 바다 한가운데에 멈췄다", "가 본 적 없는 나라다. 아직 있을까", "여기다. 손톱보다 작다"])
		"ride": return _ride(c, id)
		"tune": return _daily(c, "tune", "채를 들고 두드려 본다", 6.0, "bell", 700.0, 12.0, ["아는 노래의 앞부분이 나왔다", "틀린 음이 제일 오래 울린다"], "멀리까지 울린다")
		"tomb": return _tomb(c, id)
		"brew": return _brew(c)
		"bleach": return _bleach(c)
		"shower": return _shower(c)
		"dive": return _dive(c)
		"chair": return _chair(c)
	return []


# ---------------------------------------------------------------- 주유소

static func stock(one: Dictionary) -> int:
	var h := absi(hash([one["at"], one["name"], "tank"]))
	if one["kind"] == "rest":
		return 4 + h % 7               # 고속도로의 휴게소는 탱크가 커요
	if one["kind"] != "gas":
		return h % 4
	if Fuel.small(one):
		return h % 6
	return 0 if h % 5 == 0 else (8 + h / 5 % 13 if Fuel.trucks(one) else 3 + h / 5 % 10)


func left(one: Dictionary) -> int:
	return int(tanks.get("%d,%d" % [one["at"].x, one["at"].y], stock(one)))


func draw_off(one: Dictionary, n: int) -> void:
	tanks["%d,%d" % [one["at"].x, one["at"].y]] = maxi(0, left(one) - n)


## 호스가 닿는 자리에 세워 둔 차
func parked() -> Vehicle:
	var best: Vehicle = null
	var least := HOSE * WorldMap.TILE
	for v: Vehicle in main.vehicles.get_children():
		var d := v.position.distance_to(player.position)
		if d < least and v.hp > 0.0 and float(Vehicle.KINDS[v.kind]["tank"]) > 0.0:
			least = d
			best = v
	return best


func _pump(c: Vector2i) -> Array:
	var one := site(c)
	if one.is_empty():
		return []
	var slow := 5.0 if world.power_at(c) else 12.0
	var loud := 170.0 if world.power_at(c) else 380.0
	var sound := "splash" if world.power_at(c) else "creak"
	var out: Array = [["기름을 통 하나에 받는다", func() -> void:
		_job(slow, sound, loud, func() -> String:
			if left(one) <= 0:
				return "헛바람 소리만 난다. 탱크가 비었다"
			draw_off(one, 1)
			player.add_item("fuel", 1)
			return "기름 한 통을 받았다"), "" if world.power_at(c) else "전기가 끊겨 손잡이를 돌려야 한다. 삐걱거리는 소리가 멀리 간다"]]
	var v := parked()
	if v != null:
		var room := ceili((float(Vehicle.KINDS[v.kind]["tank"]) - v.fuel) / Vehicle.FUEL_PER_CAN - 0.1)
		if room > 0:
			out.append(["%s에 가득 넣는다" % Vehicle.KINDS[v.kind]["name"], func() -> void:
				_job(slow * mini(room, maxi(1, left(one))) * 0.8, sound, loud, func() -> String:
					var n := 0
					while is_instance_valid(v) and left(one) > 0 and v.refuel():
						draw_off(one, 1)
						n += 1
					return "헛바람 소리만 난다. 탱크가 비었다" if n == 0 else "기름이 찰랑거린다" if left(one) > 0 else "넣다가 소리가 헛돈다. 탱크가 바닥났다")])
	out.append(["탱크에 자를 넣어 본다", func() -> void:
		_job(4.0, "clack", 0.0, func() -> String:
			var n := left(one)
			return "자가 마른 채로 올라온다. 텅 비었다" if n == 0 else "끝만 젖었다. %d통쯤 남았다" % n if n < 4 else "기름이 한참 올라와 있다. %d통쯤 된다" % n)])
	return out


# ---------------------------------------------------------------- 폐차장과 매립지

func _strip(c: Vector2i) -> Array:
	if mark(c, "strip") >= 3.0:
		return []
	var tool := player.weapons.has("crowbar")
	return [["부품을 떼어 낸다", func() -> void:
		_job(11.0 if tool else 19.0, "rattle", 420.0, func() -> String:
			note(c, "strip", mark(c, "strip") + 1.0)
			player.gain_tree_xp("engineer", 5.0)
			var got := {"scrap": randi_range(2, 4), "part": randi_range(1, 2)}
			if randf() < 0.22:
				got["tire"] = 1
			elif randf() < 0.18:
				got["carbattery"] = 1
			elif randf() < 0.2:
				got["fuel"] = 1
			_take(got)
			if randf() < 0.12:
				world.make_noise(player.position, 1100.0)
				Sfx.play("rattle", player.position, 4.0, 0.6)
				player.hurt(randf_range(5.0, 12.0), "", true, "미끄러진 차")
				return "맨 위의 차가 미끄러져 내렸다. 소리가 사방으로 퍼진다"
			return "떼어 낸 것: " + told(got)), "" if tool else "쇠지렛대가 있으면 빠르다"]]


func _press(c: Vector2i) -> Array:
	return [["압착기를 돌려 고철을 뽑는다   ← 연료통 1", func() -> void:
		if mark(c, "press") > 0.0 and world.now - mark(c, "press") < DAY * 0.5:
			player.message.emit("유압이 아직 덜 찼다. 반나절은 있어야 한다")
		elif player.get_item("fuel") < 1:
			player.message.emit("연료통이 없다")
		else:
			_job(16.0, "engine", 1300.0, func() -> String:
				if player.get_item("fuel") < 1:
					return "연료통이 없다"
				player.add_item("fuel", -1)
				note(c, "press", world.now)
				var got := {"scrap": randi_range(9, 13), "part": randi_range(1, 3)}
				_take(got)
				return "차 한 대가 책상만 해졌다. 나온 것: " + told(got)), "아주 멀리까지 들린다"]]


func _rummage(c: Vector2i) -> Array:
	if mark(c, "rummage") >= 3.0:
		return []
	var safe: bool = player.worn.get("mask", "") != "" or player.worn.get("hands", "") != ""
	return [["뒤진다", func() -> void:
		_job(10.0, "step", 120.0, func() -> String:
			note(c, "rummage", mark(c, "rummage") + 1.0)
			player.vit.dirt = minf(100.0, player.vit.dirt + 12.0)
			var got := {}
			for i in randi_range(1, 3):
				var e := _draw(JUNK)
				got[e[0]] = got.get(e[0], 0) + randi_range(1, e[2])
			_take(got)
			if randf() < (0.05 if safe else 0.14):
				player.vit.belly = maxf(player.vit.belly, 700.0)
				return "나온 것: %s. 속이 뒤집힌다" % told(got)
			return "나온 것: " + told(got)), "" if safe else "맨손과 맨얼굴이다. 탈이 날지도 모른다"]]


# ---------------------------------------------------------------- 은행, 시청, 법원

## 금고: 귀를 대고 조용히 맞추거나, 기름을 태워 시끄럽게 잘라요. 전기가 있으면 경보가 울려요
func _vault(c: Vector2i) -> Array:
	if mark(c, "vault") > 0.0:
		return []
	return [["귀를 대고 다이얼을 맞춘다", func() -> void:
		_job(38.0, "tick", 0.0, func() -> String:
			player.gain_tree_xp("engineer", 6.0)
			if randf() < 0.24 + 0.12 * mark(c, "ear"):
				return _open_vault(c)
			note(c, "ear", minf(5.0, mark(c, "ear") + 1.0))
			return "하나는 알아냈다. 다시 하면 조금 더 쉬울 것이다"), "조용하지만 오래 걸리고, 한 번에 안 될 수도 있다"],
		["경첩을 불로 잘라 낸다   ← 연료통 1", func() -> void:
			if player.get_item("fuel") < 1:
				player.message.emit("연료통이 없다")
				return
			_job(24.0, "crackle", 900.0, func() -> String:
				if player.get_item("fuel") < 1:
					return "연료통이 없다"
				player.add_item("fuel", -1)
				if world.power_at(c):
					Sfx.play("siren", player.position, 2.0)
					world.make_noise(player.position, 2600.0)
				return _open_vault(c) + (". 경보가 울린다" if world.power_at(c) else "")), "꽤 시끄럽다" + (". 전기가 살아 있어 경보도 울릴 것이다" if world.power_at(c) else "")]]


func _open_vault(c: Vector2i) -> String:
	note(c, "vault", maxf(0.1, world.now))
	var got := {"money": randi_range(180, 460), "silver": randi_range(2, 5)}
	if randf() < 0.3:
		got["w:p226"] = 1
	_take(got)
	return "무거운 문이 밀린다. 나온 것: " + told(got)


func _boxes(c: Vector2i) -> Array:
	if mark(c, "boxes") >= 6.0:
		return []
	return [["작은 문 하나를 비틀어 연다", func() -> void:
		_job(9.0 if player.weapons.has("crowbar") else 16.0, "creak", 260.0, func() -> String:
			note(c, "boxes", mark(c, "boxes") + 1.0)
			var got: Dictionary = [{"money": randi_range(20, 90)}, {"silver": 1}, {"money": randi_range(8, 30), "battery": 1}, {"antibiotic": 1}, {"tape_b": 1}, {"harmonica": 1}, {}, {}, {"soju": 1, "money": 12}, {"ammo:9mm": randi_range(8, 20)}].pick_random()
			if got.is_empty():
				player.vit.feel("guilt", 3.0, "남의 편지")
				return ["아이가 그린 가족 그림 한 장. 도로 넣었다", "부치지 못한 편지 묶음. 읽지 않기로 했다", "젖니 하나와 이름표. 문을 닫아 주었다"].pick_random()
			_take(got)
			return "나온 것: " + told(got)), "" if player.weapons.has("crowbar") else "쇠지렛대가 있으면 빠르다"]]


func _till(c: Vector2i) -> Array:
	if mark(c, "till") > 0.0:
		return []
	return [["서랍을 뒤진다", func() -> void:
		_job(5.0, "page", 0.0, func() -> String:
			note(c, "till", 1.0)
			var got: Dictionary = [{"money": randi_range(6, 34)}, {"money": randi_range(4, 12), "journal": 1}, {"painkiller": 1}, {"lighter": 1, "money": 5}].pick_random()
			_take(got)
			return "나온 것: " + told(got))]]


func _atm(c: Vector2i) -> Array:
	if mark(c, "atm") > 0.0:
		return []
	return [["뒤판을 뜯는다", func() -> void:
		_job(15.0 if player.weapons.has("crowbar") else 26.0, "rattle", 700.0, func() -> String:
			note(c, "atm", 1.0)
			var got := {"money": randi_range(30, 120), "part": 1}
			_take(got)
			return "나온 것: " + told(got)), "시끄럽다"]]


## 시청의 모형: 도시 전체를 지도에 옮겨요
func _model(c: Vector2i) -> Array:
	if mark(c, "model") > 0.0:
		return []
	return [["핀이 꽂힌 자리를 지도에 옮긴다", func() -> void:
		_job(16.0, "page", 0.0, func() -> String:
			note(c, "model", 1.0)
			var t: Dictionary = world.plan.towns[site(c)["town"]]
			main.maps.learn(int(site(c)["town"]))
			for y in range(-int(t["r"]) - 1, int(t["r"]) + 2):
				for x in range(-int(t["r"]) - 1, int(t["r"]) + 2):
					var k := Vector2i(t["x"] + x, t["y"] + y)
					if x * x + y * y <= (int(t["r"]) + 1) * (int(t["r"]) + 1) and world.plan.has(k):
						main.maps.walked[k] = true
			main.maps.changed.emit()
			return "%s의 거리를 구석구석 옮겨 적었다" % t["name"])]]


func _bench(c: Vector2i) -> Array:
	var again := mark(c, "bench") > 0.0 and world.now - mark(c, "bench") < DAY
	return [["빈 법정에서 내가 한 일을 말한다", func() -> void:
		if again:
			player.message.emit("오늘은 더 할 말이 없다")
			return
		_job(14.0, "", 0.0, func() -> String:
			note(c, "bench", world.now)
			player.vit.feel("guilt", -22.0)
			return "아무도 대답하지 않는다. 그래도 말하고 나니 조금 가볍다"), "마음에 걸리는 일이 옅어진다"]]


# ---------------------------------------------------------------- 정수장, 하수처리장, 방송국, 송신탑, 요양원

func _valve(c: Vector2i) -> Array:
	return [["빈 병을 맑은 물로 채운다", func() -> void:
		if player.get_item("bottle") < 1:
			player.message.emit("빈 병이 없다")
			return
		_job(8.0 if world.power_at(c) else 18.0, "splash" if world.power_at(c) else "creak", 0.0 if world.power_at(c) else 260.0, func() -> String:
			var n := mini(16, player.get_item("bottle"))
			player.add_item("bottle", -n)
			player.add_item("water", n)
			return "거른 물을 %d병 받았다" % n), "한 번에 열여섯 병까지" if world.power_at(c) else "전기가 끊겨 손으로 돌려야 한다"],
		["쏟아지는 물에 몸을 씻는다", func() -> void:
			_job(14.0, "splash", 0.0, func() -> String:
				player.vit.wash()
				player.vit.dirt = 0.0
				player.wet = maxf(player.wet, 70.0)
				return "뼛속까지 차갑다. 그래도 깨끗하다"), "흠뻑 젖는다"]]


func _gas(c: Vector2i) -> Array:
	return [["가스를 통에 받는다", func() -> void:
		if mark(c, "gas") > 0.0 and world.now - mark(c, "gas") < DAY * 0.6:
			player.message.emit("압력이 떨어졌다. 다시 찰 때까지 두어야 한다")
			return
		_job(16.0, "creak", 120.0, func() -> String:
			note(c, "gas", world.now)
			player.vit.dirt = minf(100.0, player.vit.dirt + 6.0)
			if player.worn.get("mask", "") == "" and randf() < 0.2:
				player.vit.choke(8.0)
				player.add_item("butane", 1)
				return "가스를 들이마셨다. 머리가 핑 돈다. 한 통은 받았다"
			player.add_item("butane", 2)
			return "버너에 쓸 가스를 두 통 받았다"), "" if player.worn.get("mask", "") != "" else "입과 코를 가리지 않았다"]]


## 방송국에서는 노래를 틀어 놈들을 불러 모으고, 송신소에서는 먼 신호를 들어요
func _air(c: Vector2i) -> Array:
	if site(c).get("kind", "") == "mast":
		return [["주파수를 훑는다", func() -> void:
			if mark(c, "air") > 0.0 and world.now - mark(c, "air") < DAY:
				player.message.emit("오늘은 더 잡히는 것이 없다")
				return
			_job(18.0, "tick", 0.0, func() -> String:
				note(c, "air", world.now)
				var got: Array[String] = main.crafts._learn(2)
				return "지지직거리는 말소리에서 지명을 건졌다: " + ", ".join(got) if not got.is_empty() else "이제 모르는 이름은 나오지 않는다"), "먼 도시의 이름이 들릴지도 모른다"]]
	return [["옥상 스피커로 노래를 튼다%s" % ("" if world.power_at(c) else "   ← 연료통 1"), func() -> void:
		if not world.power_at(c) and player.get_item("fuel") < 1:
			player.message.emit("전기가 없다. 비상 발전기에 넣을 연료통이 있어야 한다")
			return
		_job(9.0, "clack", 0.0, func() -> String:
			if not world.power_at(c):
				if player.get_item("fuel") < 1:
					return "연료통이 없다"
				player.add_item("fuel", -1)
			songs.append({"x": player.position.x, "y": player.position.y, "at": world.now + 120.0, "n": 6})
			return "시계를 맞췄다. 2분 뒤에 온 도시가 듣는다"), "2분 뒤에 나온다. 놈들이 모두 이리로 온다"]]


func _climb(c: Vector2i) -> Array:
	return [["사다리를 오른다", func() -> void:
		if player.stamina < 45.0:
			player.message.emit("팔에 힘이 없다. 숨부터 골라야 한다")
			return
		_job(24.0, "creak", 0.0, func() -> String:
			player.stamina = maxf(0.0, player.stamina - 40.0)
			main.crafts._reveal(9)
			if world.rain > 0.3 and randf() < 0.35:
				player.hurt(randf_range(8.0, 18.0), "", true, "미끄러진 사다리")
				return "내려오다 젖은 단을 놓쳤다. 그래도 멀리까지 보았다"
			return "바람이 몸을 민다. 들판과 길이 끝까지 내려다보인다"), "보이는 데까지 지도에 옮긴다" + (". 비에 젖어 미끄럽다" if world.rain > 0.3 else "")]]


## 랜드마크의 꼭대기: 승강기가 있고 전기가 들어오면 금방, 아니면 숨이 차게 걸어서. 높을수록 멀리까지 지도에 옮겨요
func _lookout(c: Vector2i, id: String) -> Array:
	var my: Array = Icons.LIST[site(c)["name"]]
	var lift: bool = my[4] and world.power_at(c)
	var way := "승강기를 타고 오른다" if lift else ("비상계단으로 오른다" if my[4] else "꼭대기까지 오른다")
	if id == "mkwheel":
		way = "빈 칸을 골라 탄다" if lift else "바큇살의 사다리로 오른다"
	var out: Array = [[way, func() -> void:
		if not lift and player.stamina < 45.0:
			player.message.emit("다리가 풀렸다. 숨부터 골라야 한다")
			return
		_job(12.0 if lift else 30.0, "" if lift else "creak", 160.0 if lift else 0.0, func() -> String:
			if not lift:
				player.stamina = maxf(0.0, player.stamina - 40.0)
			main.crafts._reveal(int(my[3]))
			if mark(c, "top") == 0.0:            # 먼저 올라와 버티던 사람의 짐
				note(c, "top", 1.0)
				_take({"food": 2, "water": 2, "bandage": 1})
				return String(my[5]) + ". 누군가 여기서 버티다 짐만 두고 갔다"
			return String(my[5])), "보이는 데까지 지도에 옮긴다" + (". 기계 소리가 크다" if lift else ". 숨이 차다")]]
	if id == "mkbell":
		out.append(["종 줄을 당긴다", func() -> void:
			_job(5.0, "", 0.0, func() -> String:
				Sfx.play("bell", player.position, 2.0, 0.55)
				world.make_noise(player.position, 2600.0)
				player.vit.cheer(8.0)
				return "종소리가 도시 끝까지 간다. 어디선가 누가, 아니면 무언가가 듣고 있다"), "온 도시가 듣는다"])
	return out


func _meds(c: Vector2i) -> Array:
	if mark(c, "meds") > 0.0:
		return []
	return [["약을 챙긴다", func() -> void:
		_job(8.0, "glass", 0.0, func() -> String:
			note(c, "meds", 1.0)
			var got := {"painkiller": randi_range(1, 3), "bandage": randi_range(1, 2)}
			if randf() < 0.4:
				got["antibiotic"] = 1
			if randf() < 0.5:
				got["disinfect"] = 1
			_take(got)
			return "나온 것: " + told(got))]]


## 틀어 놓은 노래: 때가 되면 스무 초마다 멀리까지 울려요
func _play() -> void:
	for one: Dictionary in songs.duplicate():
		if world.now < float(one["at"]):
			continue
		var at := Vector2(one["x"], one["y"])
		one["at"] = world.now + 20.0
		one["n"] = int(one["n"]) - 1
		world.make_noise(at, float(one.get("loud", 3400.0)))
		if at.distance_to(player.position) < 7000.0:
			Sfx.play_toward("bell", at, clampf(2.0 - player.position.distance_to(at) / 300.0, -26.0, 2.0), 1.3)
		if int(one["n"]) <= 0:
			songs.erase(one)


# ---------------------------------------------------------------- 골프장, 수족관, 캠핑장, 세탁소, 미용실

func _putt(c: Vector2i) -> Array:
	return [["공을 굴려 본다", func() -> void:
		_job(4.0, "clack", 0.0, func() -> String:
			var day := floorf(world.now / DAY) + 1.0
			var fresh := mark(c, "putt") != day      # 같은 구멍은 하루에 한 번만 재미있어요
			if randf() < 0.4:
				if fresh:
					note(c, "putt", day)
					player.vit.cheer(8.0)
				return "또르르, 달그락. 들어갔다"
			return ["아깝게 비껴갔다", "너무 셌다. 한참을 굴러간다", "구멍을 한 바퀴 돌고 나왔다"][randi() % 3]), "아무도 점수를 적지 않는다"]]


## 멀리 떨어지는 공 소리로 놈들을 저쪽으로 보내요
func _swing(c: Vector2i) -> Array:
	return [["힘껏 멀리 친다", func() -> void:
		if player.stamina < 12.0:
			player.message.emit("팔이 무겁다")
			return
		_job(2.6, "hit", 160.0, func() -> String:
			player.stamina = maxf(0.0, player.stamina - 9.0)
			var one := site(c)
			var far := Airport.spot(one, float(Leisure._u(one, 178, 1)), 20.0) * WorldMap.TILE
			world.make_noise(far, 1300.0)
			Sfx.play_toward("rattle", far, clampf(-far.distance_to(player.position) / 220.0, -20.0, -2.0), 1.2)
			return ["공이 한참 뒤에 저쪽 철망을 때렸다", "빗맞았다. 그래도 멀리서 요란하게 튄다"][randi() % 2]), "공이 떨어진 데로 놈들이 몰려간다"]]


func _net(c: Vector2i) -> Array:
	if mark(c, "net") >= 3.0:
		return []
	return [["뜰채로 건진다", func() -> void:
		_job(12.0, "splash", 0.0, func() -> String:
			note(c, "net", mark(c, "net") + 1.0)
			player.wet = minf(100.0, player.wet + 12.0)
			if randf() < 0.25:
				return "꼬리로 물만 튀기고 달아났다"
			player.add_item("fish", 1)
			return "미끄러운 것을 한 마리 건졌다"), "구경하던 것을 먹게 될 줄은 몰랐다"]]


func _gaze(c: Vector2i) -> Array:
	return [["가만히 바라본다", func() -> void:
		_job(12.0, "", 0.0, func() -> String:
			var day := floorf(world.now / DAY) + 1.0
			if float(log.get("gaze", 0.0)) == day:
				return "오늘은 충분히 보았다"
			log["gaze"] = day
			player.vit.cheer(16.0)
			return "숨이 느려진다. 잠깐은 아무 일도 없었던 것 같다"), ""]]


func _camp(c: Vector2i) -> Array:
	return [["모닥불을 피운다   ← 널빤지 2", func() -> void:
		if player.get_item("plank") < 2:
			player.message.emit("땔 나무가 모자란다")
			return
		_job(12.0, "crackle", 160.0, func() -> String:
			if player.get_item("plank") < 2:
				return "땔 나무가 모자란다"
			player.add_item("plank", -2)
			note(c, "camp", world.now)
			player.vit.warm_up()
			player.wet = 0.0
			player.vit.cheer(9.0)
			return "불가에 앉아 몸을 말렸다"), "몸이 마르고 따뜻해진다"]]


func _tent(c: Vector2i) -> Array:
	if mark(c, "tent") > 0.0:
		return []
	return [["안을 뒤진다", func() -> void:
		_job(7.0, "step", 0.0, func() -> String:
			note(c, "tent", 1.0)
			var got: Dictionary = [{"can": 2, "lighter": 1}, {"ramen": 2, "water": 1}, {"battery": 2, "candle": 1}, {"burner": 1, "butane": 1}, {"harmonica": 1, "soju": 1}, {"bandage": 2, "journal": 1}, {"rod": 1, "can": 1}, {}][absi(hash([c, world.seed])) % 8]
			if got.is_empty():
				return "침낭 안에 온기가 남아 있는 것 같아 얼른 덮었다"
			_take(got)
			return "나온 것: " + told(got))]]


func _launder(c: Vector2i) -> Array:
	var on: bool = world.power_at(c)
	return [["옷을 빨아 말린다%s" % ("" if on else "   ← 비누 1, 생수 2"), func() -> void:
		if not on and (player.get_item("soap") < 1 or player.get_item("water") < 2):
			player.message.emit("기계가 돌지 않는다. 손으로 빨려면 비누 한 장과 물 두 병이 있어야 한다")
			return
		_job(16.0 if on else 24.0, "engine" if on else "splash", 420.0 if on else 0.0, func() -> String:
			if not on:
				if player.get_item("soap") < 1 or player.get_item("water") < 2:
					return "비누와 물이 모자란다"
				player.add_item("soap", -1)
				player.add_item("water", -2)
			player.vit.dirt = maxf(0.0, player.vit.dirt - 70.0)
			player.wet = 0.0
			player.vit.cheer(5.0)
			return "마른 옷에서 비누 냄새가 난다"), "덜컹거리는 소리가 밖까지 들린다" if on else "전기가 끊겨 손으로 비벼야 한다"]]


func _trim() -> Array:
	return [["거울을 보고 머리를 다듬는다", func() -> void:
		_job(12.0, "clack", 0.0, func() -> String:
			var day := floorf(world.now / DAY) + 1.0
			if day - float(log.get("trim", -9.0)) < 4.0:
				return "더 자를 머리가 없다"
			log["trim"] = day
			var mop := Tailor.mop(player)            # 하던 모양은 그대로, 삐져나온 것만 쳐요
			if mop != "":
				player.hair = minf(player.hair, Mane.LIST[mop]["long"])
			player.beard = 0.0
			player.vit.cheer(15.0)
			player.vit.dirt = maxf(0.0, player.vit.dirt - 12.0)
			return "거울 속에 아는 얼굴이 돌아왔다"), "사람 꼴을 하고 있으면 마음이 덜 무너진다"],
		["머리 모양을 고른다", func() -> void: main.open_salon(true), "가위도 면도날도 여기 있다"]]


# ---------------------------------------------------------------- 영화관, 도서관, 놀이터, 묘지, 수영장, 한약방 (commons.gd)

func _day() -> float:
	return floorf(world.now / DAY) + 1.0


## 하루에 한 번만 마음이 풀리는 일
func _daily(c: Vector2i, key: String, title: String, secs: float, sound: String, loud: float, v: float, says: Array, hint_of := "") -> Array:
	return [[title, func() -> void:
		_job(secs, sound, loud, func() -> String:
			if float(log.get(key, 0.0)) != _day():      # 같은 놀이를 옮겨 다니며 되풀이해도 하루에 한 번
				log[key] = _day()
				player.vit.cheer(v)
			return says[randi() % says.size()]), hint_of]]


## 영화 한 편: 전기가 있거나 기름을 태워야 해요. 큰 소리가 놈들을 부르지만, 끝까지 보면 마음이 많이 풀려요
func _film(c: Vector2i) -> Array:
	var on: bool = world.power_at(c)
	return [["영화를 튼다%s" % ("" if on else "   ← 연료통 1"), func() -> void:
		if not world.power_at(c) and player.get_item("fuel") < 1:
			player.message.emit("전기가 없다. 비상 발전기에 넣을 연료통이 있어야 한다")
			return
		if float(log.get("film", 0.0)) == _day():
			player.message.emit("오늘은 한 편으로 충분하다")
			return
		_job(30.0, "tick", 900.0, func() -> String:
			if not world.power_at(c):
				if player.get_item("fuel") < 1:
					return "연료통이 없다"
				player.add_item("fuel", -1)
			log["film"] = _day()
			player.vit.cheer(34.0)
			player.vit.stress = maxf(0.0, player.vit.stress - 40.0)
			return ["마지막 장면에서 둘은 끝내 만난다. 불이 켜지고도 한참 앉아 있었다", "우스운 영화였다. 웃음소리가 혼자라서 조금 크게 들렸다", "중간이 타서 없어진 필름이다. 빠진 데는 마음대로 채웠다"][randi() % 3]), "소리가 문밖까지 크게 새어 나간다"],
		["필름을 걸어 둔 채 소리만 크게 틀어 둔다%s" % ("" if on else "   ← 연료통 1"), func() -> void:
			if not world.power_at(c) and player.get_item("fuel") < 1:
				player.message.emit("전기가 없다. 비상 발전기에 넣을 연료통이 있어야 한다")
				return
			_job(6.0, "clack", 0.0, func() -> String:
				if not world.power_at(c):
					if player.get_item("fuel") < 1:
						return "연료통이 없다"
					player.add_item("fuel", -1)
				songs.append({"x": player.position.x, "y": player.position.y, "at": world.now + 60.0, "n": 4, "loud": 1700.0})
				return "1분 뒤에 첫 장면이 나온다. 그 전에 나가야 한다"), "1분 뒤부터 동네의 놈들이 이리로 온다"]]


func _shelf(c: Vector2i) -> Array:
	if mark(c, "shelf") > 0.0:
		return []
	return [["책등을 훑는다", func() -> void:
		_job(11.0, "page", 0.0, func() -> String:
			note(c, "shelf", 1.0)
			if not site(c).get("kind", "") in ["books", "uni"] and randf() < 0.5 or randf() < 0.55:
				return ["소설뿐이다", "빌려 간 자리만 남았다", "물을 먹어 책장이 붙었다", "잡지 더미다. 재작년 여름 것이다"][randi() % 4]
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var got := {"book:" + Books.roll(rng): 1} if randf() < 0.55 else {"journal": 1}
			_take(got)
			return "꺼낸 것: " + told(got))]]


## 카드함: 아직 모르는 마을 이름을 찾거나, 빌려 간 사람들의 이름을 읽어요
func _card(c: Vector2i) -> Array:
	if mark(c, "card") > 0.0:
		return []
	return [["향토 자료 칸을 찾아본다", func() -> void:
		_job(14.0, "page", 0.0, func() -> String:
			note(c, "card", 1.0)
			var got: Array[String] = main.crafts._learn(1)
			return "오래된 지도의 이름을 옮겨 적었다: " + ", ".join(got) if not got.is_empty() else "아는 이름뿐이다")]]


func _ride(c: Vector2i, id: String) -> Array:
	var my: Array = {
		"swings": ["그네를 탄다", ["쇠사슬이 삐걱거린다. 발끝이 하늘에 닿았다", "두 번 구르고 나니 멈추기가 싫다"]], "merrygo": ["밀고 올라탄다", ["세상이 한 바퀴 돌고 제자리에 왔다", "어지럽다. 그런데 웃음이 난다"]],
		"springhorse": ["올라타 본다", ["무릎이 귀에 닿는다. 말은 아직 튼튼하다"]], "neolttwigi": ["널 끝에 서서 굴러 본다", ["혼자서는 높이 뜨지 않는다. 그래도 담 너머가 잠깐 보였다"]],
		"highswing": ["두 발로 서서 구른다", ["소나무 꼭대기와 눈이 맞았다", "바람이 귀를 울린다. 잠깐은 아무 데도 아니었다"]], "seesaw": ["한쪽에 앉는다", ["맞은편이 비어서 땅에 붙어 있다. 그래도 앉아 있었다"]]}[id]
	return _daily(c, "ride", my[0], 8.0, "creak", 180.0, 14.0, my[1], "하루에 한 번쯤은 괜찮다")


## 무덤: 꽃 대신 물을 붓고 풀을 뽑거나, 파헤치거나
func _tomb(c: Vector2i, id: String) -> Array:
	var out: Array = [["풀을 뽑고 물을 붓는다   ← 생수 1", func() -> void:
		if player.get_item("water") < 1:
			player.message.emit("부을 물이 없다")
			return
		_job(10.0, "step", 0.0, func() -> String:
			if player.get_item("water") < 1:
				return "부을 물이 없다"
			player.add_item("water", -1)
			if float(log.get("tomb", 0.0)) != _day():
				log["tomb"] = _day()
				player.vit.feel("guilt", -10.0)
				player.vit.cheer(6.0)
			return ["이름을 소리 내어 읽었다", "모르는 사람이지만 인사를 했다", "비석이 조금 밝아졌다"][randi() % 3]), "마음에 걸리는 일이 조금 옅어진다"]]
	if mark(c, "dug") == 0.0 and id != "gvtag":      # 수목장에는 팔 것이 없어요
		out.append(["돌판을 밀어 연다" if id == "gvvault" else "무덤을 판다", func() -> void:
			_job(12.0 if id == "gvvault" else 24.0, "clatter", 320.0, func() -> String:
				note(c, "dug", 1.0)
				player.vit.feel("guilt", 16.0, "파헤친 무덤")
				player.vit.dirt = minf(100.0, player.vit.dirt + 14.0)
				if randf() < 0.3:
					var to := player.position + Vector2(WorldMap.TILE, 0.0)
					for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
						if world.walkable(world.cell_of(player.position) + d, 0):
							to = player.position + Vector2(d) * WorldMap.TILE
							break
					main.make_zombie_at(to, "walker")
					return "안에서 먼저 손이 나왔다"
				var got: Dictionary = [{"silver": 1}, {"silver": 2}, {"money": randi_range(5, 30)}, {"harmonica": 1}, {}, {}].pick_random()
				if got.is_empty():
					return "빈 관이다. 스스로 나간 자국이 있다"
				_take(got)
				return "나온 것: " + told(got)), "마음에 걸리는 일이다. 안에 있는 것이 자고 있지 않을지도 모른다"])
	return out


## 약재를 달여요: 물 두 병과 불 땔 널빤지 하나로 진통제 둘. 하루에 한 솥
func _brew(c: Vector2i) -> Array:
	return [["남은 약재를 달인다   ← 생수 2, 널빤지 1", func() -> void:
		if mark(c, "brew") > 0.0 and world.now - mark(c, "brew") < DAY:
			player.message.emit("오늘 고른 약재는 다 썼다. 내일 다시 골라야 한다")
			return
		if player.get_item("water") < 2 or player.get_item("plank") < 1:
			player.message.emit("물 두 병과 불을 땔 널빤지가 있어야 한다")
			return
		_job(22.0, "crackle", 90.0, func() -> String:
			if player.get_item("water") < 2 or player.get_item("plank") < 1:
				return "물이나 땔감이 모자란다"
			player.add_item("water", -2)
			player.add_item("plank", -1)
			note(c, "brew", world.now)
			player.vit.warm_up()
			player.add_item("painkiller", 2)
			return "쓴 약을 두 첩 달였다. 김을 쐬니 몸이 따뜻하다"), "하루에 한 솥"]]


func _bleach(c: Vector2i) -> Array:
	if mark(c, "bleach") > 0.0:
		return []
	return [["작은 병에 덜어 담는다", func() -> void:
		_job(9.0, "splash", 0.0, func() -> String:
			note(c, "bleach", 1.0)
			var got := {"disinfect": randi_range(2, 3)}
			_take(got)
			if player.worn.get("mask", "") == "" and randf() < 0.3:
				player.vit.choke(6.0)
				return "나온 것: %s. 독한 김에 목이 탄다" % told(got)
			return "나온 것: " + told(got)), "" if player.worn.get("mask", "") != "" else "입과 코를 가리지 않았다"]]


func _shower(c: Vector2i) -> Array:
	return [["씻는다", func() -> void:
		if not world.power_at(c):
			if player.get_item("water") < 2:
				player.message.emit("물이 나오지 않는다. 생수 두 병은 있어야 씻는다")
				return
		_job(12.0, "splash", 0.0, func() -> String:
			if not world.power_at(c):
				if player.get_item("water") < 2:
					return "물이 모자란다"
				player.add_item("water", -2)
			player.wet = maxf(player.wet, 45.0)
			return player.vit.wash()), "더운물이 나온다" if world.power_at(c) else "전기가 끊겨 물이 안 나온다. 생수 두 병을 쓴다"]]


func _dive(c: Vector2i) -> Array:
	return [["맨 위까지 올라가 둘러본다", func() -> void:
		if player.stamina < 30.0:
			player.message.emit("다리가 풀렸다. 숨부터 골라야 한다")
			return
		_job(12.0, "creak", 0.0, func() -> String:
			player.stamina = maxf(0.0, player.stamina - 22.0)
			main.crafts._reveal(2)
			return "지붕 너머로 동네가 다 보인다. 뛰어내리지는 않았다"), "가까운 거리를 지도에 옮긴다"]]


func _chair(c: Vector2i) -> Array:
	return [["호루라기를 분다", func() -> void:
		_job(1.5, "", 0.0, func() -> String:
			Sfx.play("whistle", player.position, 0.0)
			world.make_noise(player.position, 1500.0)
			return "뛰지 마세요, 하고 말할 뻔했다"), "멀리서도 돌아본다"]]


# ---------------------------------------------------------------- 하수도 (sewer.gd)

func _rungs(c: Vector2i, up: bool) -> Array:
	var bar := player.weapons.has("crowbar")
	return [["사다리를 올라 뚜껑을 민다" if up else "뚜껑을 들추고 내려간다", func() -> void:
		_job(4.0 if up else (3.0 if bar else 7.0), "creak", 180.0, func() -> String: return main.underground.climb(c)), "" if up or bar else "쇠지렛대가 있으면 빠르다"]]


func _drain(c: Vector2i) -> Array:
	var city: String = world.plan.sewers.get(Subway.up(world.sector_key(c)), {}).get("city", "")
	if city == "" or main.underground.pipes.has(city):
		return []
	return [["물길을 지도에 옮긴다", func() -> void:
		_job(6.0, "page", 0.0, func() -> String:
			main.underground.pipes[city] = true
			return "%s의 물길을 지도에 옮겼다" % city), "맨홀의 자리도 함께 적힌다"]]


func _still(c: Vector2i) -> Array:
	if mark(c, "still") > 0.0 and world.now - mark(c, "still") <= DAY:
		return []
	return [["고인 술을 병에 받는다   ← 빈 유리병 1", func() -> void:
		if player.get_item("glassbottle") < 1:
			player.message.emit("담을 유리병이 없다")
			return
		_job(8.0, "splash", 0.0, func() -> String:
			if player.get_item("glassbottle") < 1:
				return "담을 유리병이 없다"
			var n := mini(3, player.get_item("glassbottle"))
			player.add_item("glassbottle", -n)
			note(c, "still", world.now)
			player.add_item("soju", n)
			return "독한 술 %d병을 받았다" % n), "한 번에 세 병까지"]]


func _steam(c: Vector2i) -> Array:
	return [["배관에 기대어 옷을 말린다", func() -> void:
		_job(10.0 if world.power_at(c) else 18.0, "", 0.0, func() -> String:
			player.wet = 0.0 if world.power_at(c) else player.wet * 0.5
			if world.power_at(c):
				player.vit.warm_up()
			return "뼛속까지 따뜻해졌다" if world.power_at(c) else "조금 말랐다"), ""]]


func _gator(c: Vector2i) -> Array:
	if mark(c, "gator") > 0.0:
		return []
	return [["악수를 한다", func() -> void:
		_job(2.0, "", 0.0, func() -> String:
			note(c, "gator", 1.0)
			player.vit.cheer(12.0)
			return "소문은 진짜였다"), ""]]


# ---------------------------------------------------------------- 도우미

func _job(secs: float, sound: String, loud: float, done: Callable) -> void:
	if loud > 0.0:
		world.make_noise(player.position, loud * 0.5)
	player.begin_chore(secs, func() -> void:
		if loud > 0.0:
			world.make_noise(player.position, loud)
		player.message.emit(done.call()), sound)


func _take(got: Dictionary) -> void:
	for id: String in got:
		player.add_item(id, got[id])
	Sfx.play("pickup", player.position, -6.0)


static func _draw(list: Array) -> Array:
	var sum := 0
	for e: Array in list:
		sum += e[1]
	var n := randi() % sum
	for e: Array in list:
		n -= e[1]
		if n < 0:
			return e
	return list[0]


static func told(got: Dictionary) -> String:
	var out: Array[String] = []
	for id: String in got:
		out.append("%s %d" % ["돈" if id == "money" else String(Gear.label(id)), got[id]])
	return ", ".join(out)


func to_save() -> Dictionary:
	return {"log": log, "tanks": tanks, "songs": songs.duplicate(true)}


func from_save(d: Dictionary) -> void:
	log = {}
	tanks = {}
	songs = d.get("songs", []).duplicate(true)
	for k: String in d.get("log", {}):
		log[k] = float(d["log"][k])
	for k: String in d.get("tanks", {}):
		tanks[k] = int(d["tanks"][k])


class DeedAsk extends Ask:
	var way: Deeds
	var at: Vector2i
	var id: String

	func _init(d: Deeds, cell: Vector2i, thing: String) -> void:
		way = d
		at = cell
		id = thing

	func text() -> String:
		var lines: Array[String] = [Deeds.AT[id][1], "", way.line(at, id), ""]
		lines.append_array(Ask.list(way.acts(at, id)))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var all := way.acts(at, id)
		if n < 1 or n > all.size():
			return ""
		done = true
		all[n - 1][1].call()
		return ""

	func alive() -> bool:
		return way.near == at
