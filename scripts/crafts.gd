class_name Crafts
extends Node
## 작은 마을 서른 곳마다 하나씩 있는, 거기서만 하는 일. 한복판의 상징물 옆에서 E를 누르면 고를 수 있어요 (상징물은 villages.gd)
## 물레방아에서 곡식을 빻고, 천문대에서 먼 도시를 찾고, 증기 기관차를 고쳐 불을 때요. 어떤 일은 다른 마을과 이어져요:
##   옥수수밭(윈터셋) → 물레방아(리버사이드) → 빵 굽는 화덕(베이커스필), 술통과 벌통, 우유병 목장의 치즈
## 일 하나 = {id, name, note, need(드는 것), make(나오는 것), secs(걸리는 시간), sound, loud(소리가 닿는 거리), every(다시 하기까지 며칠),
##   xp([갈래, 만큼]), said(끝나고 하는 말), cheer, once(한 번만), after(먼저 해야 하는 일), night(밤에만), dusk(해 뜰 때와 질 때만), fx(_fx의 이름)}

const REACH := 84.0               # 상징물의 가장자리에서 손이 닿는 거리
const DAY := 7200.0
const HOUR := 300.0
const BURN := 2400.0              # 기관차의 불이 가는 시간 (초). 게임 속 여덟 시간
const CHIME := 1500.0             # 고친 시계탑의 종소리가 닿는 거리
const LIST := {
	"킹스포드": {"at": "oldkeep", "title": "성채의 대장간", "line": "숯은 식었지만 발로 돌리는 숫돌은 멀쩡하다.",
		"acts": [{"id": "hone", "name": "숫돌에 무기를 간다", "note": "손에 든 것이 새것처럼 된다", "secs": 14.0, "sound": "squeak", "loud": 260.0, "xp": ["engineer", 6.0], "fx": "hone"}]},
	"로즈힐": {"at": "rosedome", "title": "장미 정자", "line": "꽃잎이 구리 증류기 옆에 수북하다.",
		"acts": [{"id": "rose", "name": "장미수를 내린다", "need": {"bottle": 1}, "make": {"rosewater": 1}, "secs": 16.0, "every": 0.2, "cheer": 6.0, "said": "병에 장미 냄새가 찼다"}]},
	"윈터셋": {"at": "coverbridge", "title": "지붕 다리", "line": "다리 둘레의 옥수수밭은 아무도 거두지 않았다. 들보에는 이름들이 빼곡히 새겨져 있다.",
		"acts": [{"id": "reap", "name": "옥수수를 거둔다", "make": {"grain": 3}, "secs": 18.0, "sound": "hit", "every": 0.35, "said": "자루에 알곡을 채웠다. 빻을 데가 있으면 가루가 된다"},
			{"id": "carve", "name": "들보에 이름을 새긴다", "note": "여기까지 왔다는 표시", "secs": 12.0, "once": true, "cheer": 35.0, "fx": "carve"}]},
	"오크헤이븐": {"at": "greatoak", "title": "천년 참나무", "line": "벌통마다 벌이 붕붕거린다.",
		"acts": [{"id": "smoke", "name": "연기를 피우고 꿀을 딴다", "need": {"candle": 1}, "make": {"honey": 3}, "secs": 14.0, "every": 0.5, "said": "벌들이 잠잠해진 사이에 꿀을 떴다"},
			{"id": "rob", "name": "맨손으로 꿀을 딴다", "note": "쏘일지도 모른다", "make": {"honey": 2}, "secs": 7.0, "every": 0.5, "same": "smoke", "fx": "stung"}]},
	"블랙우드": {"at": "sawmill", "title": "제재소", "line": "톱날은 아직 서 있다. 발전기에 기름만 넣으면 돈다.",
		"acts": [{"id": "mill", "name": "통나무를 켠다", "note": "톱 소리가 숲 밖까지 들린다", "need": {"fuel": 1}, "make": {"plank": 14}, "secs": 16.0, "sound": "engine", "loud": 1500.0, "xp": ["engineer", 8.0], "said": "널빤지가 산더미로 쌓였다"}]},
	"페어뷰": {"at": "lookout", "title": "나무 전망대", "line": "계단이 구름까지 이어진 것 같다.",
		"acts": [{"id": "watch", "name": "꼭대기에 올라 둘러본다", "note": "놈들이 어디에 몰려 있는지 보인다", "secs": 12.0, "sound": "creak", "every": 0.1, "fx": "watch"}]},
	"실버레이크": {"at": "silverlode", "title": "멈춘 은광", "line": "갱도 안쪽 벽이 희끗희끗 빛난다. 쇠지렛대가 있으면 떼어 낼 만하다.",
		"acts": [{"id": "dig", "name": "은맥을 떼어 낸다", "note": "쇠지렛대가 있어야 한다", "have": "w:crowbar", "make": {"silver": 2}, "secs": 22.0, "sound": "clatter", "loud": 520.0, "every": 0.3, "said": "은덩이를 떼어 냈다. 상인이 좋아하겠다"}]},
	"이스트포트": {"at": "beachedship", "title": "뭍의 돛배", "line": "선장실 문이 열려 있다. 서랍마다 해도가 말려 있다.",
		"acts": [{"id": "charts", "name": "해도를 펼쳐 본다", "note": "뱃길이 닿던 마을들이 적혀 있다", "secs": 10.0, "sound": "page", "once": true, "fx": "charts"},
			{"id": "salt", "name": "돛대에 생선을 넌다", "need": {"fish": 2}, "make": {"driedfish": 2}, "secs": 12.0, "said": "소금기 밴 바람에 생선이 꾸덕꾸덕 말랐다"}]},
	"그린밸리": {"at": "glasshouse", "title": "유리 온실", "line": "깨진 유리 사이로 볕이 든다. 흙은 아직 검고 부드럽다.",
		"acts": [{"id": "sow", "name": "씨를 뿌리고 물을 준다", "note": "하루가 지나면 자란다", "need": {"water": 1}, "secs": 12.0, "sound": "splash", "fx": "sow"},
			{"id": "crop", "name": "다 자란 것을 거둔다", "make": {"veg": 4, "fruit": 2, "seed_tomato": 1, "seed_strawberry": 1}, "secs": 12.0, "after": "sow", "fx": "crop"}]},
	"하이랜드": {"at": "stoneblocks", "title": "선돌", "line": "해가 낮게 걸리면 돌 그림자들이 한곳에서 만난다고 한다.",
		"acts": [{"id": "shade", "name": "그림자가 만나는 자리를 판다", "note": "해 뜰 때나 질 때만 보인다", "dusk": true, "secs": 20.0, "sound": "clatter", "once": true, "make": {"silver": 3, "w:crowbar": 1, "antibiotic": 1}, "said": "흙 속에서 낡은 궤짝이 나왔다"},
			{"id": "sit", "name": "돌 사이에 앉아 숨을 고른다", "secs": 14.0, "every": 0.25, "fx": "calm"}]},
	"선셋베이": {"at": "tikibar", "title": "해변 술집", "line": "전구 줄 밑에 얼음 없는 셰이커가 놓여 있다.",
		"acts": [{"id": "mix", "name": "노을 한 잔을 만든다", "note": "마음은 풀리고 다리도 풀린다", "need": {"soju": 1, "fruit": 1}, "secs": 9.0, "sound": "glass", "cheer": 26.0, "fx": "mix"}]},
	"체스터필드": {"at": "brickclock", "title": "세 시에 멈춘 시계탑", "line": "톱니 하나가 빠져 있다.",
		"acts": [{"id": "fix", "name": "시계를 고친다", "note": "고치면 정각마다 종이 운다. 놈들도 듣는다", "need": {"part": 2}, "secs": 20.0, "sound": "tick", "once": true, "xp": ["engineer", 24.0], "said": "바늘이 움직인다. 정각마다 종이 울릴 것이다"},
			{"id": "stop", "name": "종을 묶어 둔다", "secs": 5.0, "sound": "creak", "after": "fix", "fx": "stop"}]},
	"버치우드": {"at": "stavechurch", "title": "나무 교회", "line": "제단 앞에 다 탄 초들이 늘어서 있다.",
		"acts": [{"id": "pray", "name": "떠난 이들을 위해 초를 켠다", "note": "마음에 걸리는 일이 옅어진다", "need": {"candle": 1}, "secs": 14.0, "fx": "pray"}]},
	"마운트홀리": {"at": "whitechurch", "title": "하얀 교회", "line": "종탑의 줄이 바닥까지 내려와 있다.",
		"acts": [{"id": "ring", "name": "종을 친다", "note": "온 동네의 놈들이 교회로 온다", "secs": 4.0, "sound": "creak", "fx": "ring"}]},
	"리버사이드": {"at": "watermill", "title": "물레방아", "line": "물이 바퀴를 천천히 민다. 맷돌이 낮게 운다.",
		"acts": [{"id": "grind", "name": "곡식을 빻는다", "need": {"grain": 2}, "make": {"flour": 2}, "secs": 14.0, "sound": "creak", "said": "하얀 가루가 자루에 쌓였다"},
			{"id": "sweep", "name": "창고 바닥의 알곡을 쓸어 모은다", "make": {"grain": 1}, "secs": 14.0, "every": 0.5, "said": "한 줌이라도 곡식은 곡식이다"}]},
	"코퍼힐": {"at": "smelter", "title": "구리 제련소", "line": "용광로에 불만 넣으면 아직 쇠를 녹인다.",
		"acts": [{"id": "melt", "name": "고철을 녹여 부품을 뽑는다", "need": {"scrap": 4, "fuel": 1}, "make": {"part": 5}, "secs": 20.0, "sound": "crackle", "loud": 700.0, "xp": ["engineer", 10.0], "said": "거푸집에서 반듯한 부품을 꺼냈다"}]},
	"화이트록": {"at": "whitedome", "title": "파란 돔 예배당", "line": "뒷방에 올리브기름 단지와 잿물 통이 그대로 있다.",
		"acts": [{"id": "soap", "name": "기름과 잿물로 비누를 굳힌다", "need": {"bottle": 1}, "make": {"soap": 3}, "secs": 16.0, "every": 0.3, "said": "하얀 비누를 네모나게 잘랐다"}]},
	"플레전트": {"at": "smiletower", "title": "웃는 급수탑", "line": "밸브를 돌리면 아직 물이 나온다. 깨끗한 물이다.",
		"acts": [{"id": "fill", "name": "빈 병을 모두 채운다", "note": "한 번에 열두 병까지", "have": "bottle", "secs": 10.0, "sound": "splash", "fx": "fill"}]},
	"메도우브룩": {"at": "milkbottle", "title": "우유병 목장", "line": "우유병 안은 서늘하다. 선반에 치즈 틀이 줄지어 있다.",
		"acts": [{"id": "cheese", "name": "우유를 굳혀 치즈를 만든다", "need": {"milk": 2}, "make": {"cheese": 2}, "secs": 16.0, "said": "단단한 치즈 두 덩이. 오래 두고 먹겠다"},
			{"id": "powder", "name": "분유 통을 긁어 우유를 탄다", "need": {"water": 1}, "make": {"milk": 2}, "secs": 10.0, "every": 0.5, "said": "멀건 우유가 두 병 나왔다"}]},
	"이글네스트": {"at": "eagle", "title": "독수리 바위의 정비 구덩이", "line": "바위 밑에 오토바이 패가 쓰던 연장이 가지런하다.",
		"acts": [{"id": "tune", "name": "옆에 세운 두 바퀴를 손본다", "note": "오토바이나 스쿠터를 바위 곁에 대 놓아야 한다", "need": {"part": 1}, "secs": 18.0, "sound": "clatter", "xp": ["engineer", 8.0], "fx": "tune"}]},
	"시더폴스": {"at": "lumberjack", "title": "거인 나무꾼", "line": "발치에 통나무와 받침이 놓여 있다. '이기면 도끼는 네 것'이라고 적혀 있다.",
		"acts": [{"id": "split", "name": "장작을 팬다", "note": "팔 힘이 붙는다", "make": {"plank": 3}, "secs": 16.0, "sound": "hit", "loud": 320.0, "every": 0.12, "xp": ["combat", 9.0], "fx": "split"}]},
	"윌로우크릭": {"at": "steamtrain", "title": "증기 기관차", "line": "보일러에 금이 갔고 관 하나가 떨어져 있다. 바퀴는 선로에 눌어붙었다.",
		"acts": [{"id": "fix", "name": "보일러를 때운다", "need": {"part": 3, "scrap": 4}, "secs": 30.0, "sound": "hammer", "loud": 420.0, "once": true, "xp": ["engineer", 40.0], "said": "보일러가 다시 물을 품는다. 이제 불만 넣으면 된다"},
			{"id": "fire", "name": "화실에 장작을 넣는다", "note": "몇 시간은 뜨겁다. 달리지는 못해도 물은 끓는다", "need": {"plank": 4}, "secs": 10.0, "sound": "crackle", "after": "fix", "cold": true, "fx": "fire"},
			{"id": "boil", "name": "받은 물을 끓여 거른다", "have": "rawwater", "secs": 8.0, "sound": "splash", "hot": true, "fx": "boil"},
			{"id": "whistle", "name": "기적을 울린다", "note": "아주 멀리까지 들린다", "secs": 1.0, "hot": true, "fx": "whistle"}]},
	"호손": {"at": "chapelruin", "title": "무너진 예배당의 묘지", "line": "흙이 무른 무덤이 몇 있다. 부장품이 있을지도 모르고, 아직 안 죽은 것이 있을지도 모른다.",
		"acts": [{"id": "grave", "name": "무덤을 판다", "note": "마음에 걸리는 일이다", "secs": 20.0, "sound": "clatter", "loud": 300.0, "every": 0.12, "fx": "grave"},
			{"id": "flowers", "name": "무너진 비석을 세운다", "secs": 14.0, "every": 0.5, "fx": "tend"}]},
	"라임스톤": {"at": "limekiln", "title": "돌가마", "line": "가마 옆에 부순 석회석이 언덕처럼 쌓여 있다.",
		"acts": [{"id": "burn", "name": "가마에 불을 때 석회를 굽는다", "note": "시체에 뿌리면 썩은 내가 사라진다", "need": {"plank": 3}, "make": {"lime": 3}, "secs": 18.0, "sound": "crackle", "said": "하얀 석회를 자루에 퍼 담았다"}]},
	"베이커스필": {"at": "bigloaf", "title": "빵 마당의 화덕", "line": "벽돌 화덕에서 아직 탄 빵 냄새가 난다.",
		"acts": [{"id": "bake", "name": "빵을 굽는다", "need": {"flour": 1, "water": 1, "plank": 1}, "make": {"bread": 3}, "secs": 16.0, "sound": "crackle", "cheer": 8.0, "said": "갓 구운 빵 냄새가 마당에 퍼진다"},
			{"id": "glean", "name": "풍차의 자루를 턴다", "make": {"flour": 1}, "secs": 12.0, "every": 0.6, "said": "자루 바닥에서 밀가루가 조금 나왔다"}]},
	"스프링데일": {"at": "springhouse", "title": "샘물 회랑", "line": "둥근 탕에서 김이 오른다.",
		"acts": [{"id": "bathe", "name": "샘에 몸을 담근다", "note": "씻기고, 녹고, 풀린다", "secs": 24.0, "sound": "splash", "every": 0.15, "fx": "bathe"}]},
	"노스필드": {"at": "turbine", "title": "바람개비 발전기", "line": "날개는 멀쩡한데 제어함의 퓨즈가 타 있다.",
		"acts": [{"id": "fix", "name": "제어함을 고친다", "need": {"part": 2}, "secs": 20.0, "sound": "clack", "once": true, "xp": ["engineer", 24.0], "said": "바람개비가 천천히 전기를 만들기 시작했다"},
			{"id": "charge", "name": "건전지를 충전한다", "note": "하루에 한 번", "make": {"battery": 4}, "secs": 14.0, "sound": "tick", "after": "fix", "every": 0.8, "said": "건전지가 가득 찼다"},
			{"id": "jump", "name": "곁에 세운 차의 배터리를 채운다", "secs": 12.0, "sound": "tick", "after": "fix", "fx": "jump"}]},
	"애플턴": {"at": "bigapple", "title": "큰 사과 과수원", "line": "가지마다 사과가 휘어지게 달렸다. 사과 속의 방에는 압착기가 있다.",
		"acts": [{"id": "pickup", "name": "사과를 딴다", "make": {"fruit": 5}, "secs": 14.0, "every": 0.35, "said": "제일 붉은 것들로 골라 담았다"},
			{"id": "press", "name": "압착기로 사과즙을 짠다", "need": {"fruit": 2, "bottle": 1}, "make": {"cider": 1}, "secs": 12.0, "sound": "creak", "said": "뿌연 사과즙이 병에 찼다"}]},
	"크레스트뷰": {"at": "observatory", "title": "천문대", "line": "지붕이 열려 있다. 망원경은 하늘보다 지평선을 보기에 좋다.",
		"acts": [{"id": "far", "name": "먼 불빛을 찾는다", "note": "맑은 밤이라야 한다", "night": true, "secs": 16.0, "every": 0.4, "fx": "far"},
			{"id": "sky", "name": "기압계와 구름을 읽는다", "note": "사흘 앞까지", "secs": 8.0, "sound": "page", "fx": "sky"}]},
	"서머셋": {"at": "airballoon", "title": "묶인 열기구", "line": "밧줄이 팽팽하다. 버너에 가스만 넣으면 다시 높이 뜬다.",
		"acts": [{"id": "rise", "name": "밧줄을 풀며 떠오른다", "note": "밧줄 끝까지 올라가서 온 들판을 지도에 옮긴다", "need": {"butane": 1}, "secs": 26.0, "sound": "spray", "every": 0.1, "cheer": 14.0, "fx": "rise"}]},
}

var main: Node
var world: WorldMap
var player: Player
var near := ""                    # 손이 닿는 상징물의 마을
var log := {}                     # "마을/일" → 마지막으로 한 때 (world.now)
var hot_until := -1.0             # 기관차의 불이 꺼지는 때
var tied := false                 # 시계탑의 종을 묶어 뒀는지
var _tick := 0.0
var _hour := -1
var _spots := {}                  # 마을 → 상징물이 놓인 네모 (칸)
var _of: Region = null


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.3
	_scan()
	_chime()


## 마을마다 상징물이 놓인 네모
func spots() -> Dictionary:
	if _of != world.plan:
		_of = world.plan
		_spots = {}
		if _of != null:
			for k: Vector2i in _of.places:
				var id: String = _of.places[k]
				if not id.begins_with("heart_"):
					continue
				var name: String = Villages.LIST.keys()[int(id.trim_prefix("heart_"))]
				for op: Array in Villages.LIST[name]["heart"]:
					if op[0] == "m" and op[1] == LIST[name]["at"]:
						_spots[name] = Rect2i(k * Region.S + Vector2i(op[2], op[3]), Plants.span(op[1], op[4]))
						break
	return _spots


## 이 자리에서 상징물의 가장자리까지
func far_from(name: String, pos: Vector2) -> float:
	var r := Rect2(spots()[name])
	var a := r.position * WorldMap.TILE
	return pos.distance_to(pos.clamp(a, a + r.size * WorldMap.TILE))


func _scan() -> void:
	near = ""
	if world.away or world.plan == null or player.vehicle != null or player.dead or player.level != 0 or world.floors.now != 0:
		return
	var id: String = world.plan.places.get(world.sector_key(world.cell_of(player.position)), "")
	if not id.begins_with("heart_"):
		return
	var name: String = Villages.LIST.keys()[int(id.trim_prefix("heart_"))]
	if spots().has(name) and far_from(name, player.position) < REACH:
		near = name


func hint() -> String:
	return "" if near == "" else "E: " + String(LIST[near]["title"])


func touch() -> bool:
	if near == "" or player.vehicle != null:
		return false
	main.open_ask(CraftAsk.new(self, near))
	return true


func act_of(name: String, id: String) -> Dictionary:
	for a: Dictionary in LIST[name]["acts"]:
		if a["id"] == id:
			return a
	return {}


func when(name: String, id: String) -> float:
	return float(log.get(name + "/" + id, -1.0))


func hot() -> bool:
	return world.now < hot_until


## 지금 못 하는 까닭. 할 수 있으면 ""
func why_not(name: String, a: Dictionary) -> String:
	var last := when(name, a.get("same", a["id"]))
	if a.has("same"):
		last = maxf(last, when(name, a["id"]))
	else:
		for b: Dictionary in LIST[name]["acts"]:
			if b.get("same", "") == a["id"]:
				last = maxf(last, when(name, b["id"]))
	if a.has("every") and last >= 0.0 and world.now - last < float(a["every"]) * DAY:
		return "얼마 전에 했다. 좀 더 있어야 한다"
	if a["id"] == "crop" and world.now - when(name, "sow") < DAY:
		return "아직 덜 자랐다"
	if a.get("night", false) and world.darkness < 0.6:
		return "아직 밝다. 밤에 와야 한다"
	if a.get("night", false) and world.rain > 0.1:
		return "구름이 하늘을 덮었다"
	if a.get("dusk", false) and (world.darkness < 0.02 or world.darkness > 0.85):
		return "해가 낮게 걸릴 때 와야 한다"
	if a.has("have") and player.get_item(a["have"]) <= 0:
		return "%s 없다" % Items.ko(Gear.label(a["have"]), "이가")
	if a.has("need") and not main.home.has_need(a["need"]):
		return "모자라다"
	if a.get("fx", "") in ["tune", "jump"] and _car(a["fx"] == "tune") == null:
		return "곁에 세워 둔 것이 없다"
	if a.get("fx", "") == "hone" and (not player.weapons.has(player.equipped) or Gear.WEAPONS[player.equipped]["gun"]):
		return "갈 만한 것을 들고 있지 않다"
	return ""


## 창에 보일 일들. 이미 끝낸 것과 아직 때가 아닌 것은 빼요
func open_acts(name: String) -> Array:
	return LIST[name]["acts"].filter(func(a: Dictionary) -> bool:
		if a.get("once", false) and when(name, a["id"]) >= 0.0:
			return false
		if a.has("after") and when(name, a["after"]) < 0.0:
			return false
		if a["id"] == "sow" and when(name, "sow") >= 0.0:
			return false
		if a.get("hot", false) and not hot() or a.get("cold", false) and hot():
			return false
		return true)


## 일을 시작해요. 드는 것은 다 끝나야 없어져요
func begin(name: String, a: Dictionary) -> String:
	var no := why_not(name, a)
	if no != "":
		return no
	player.begin_chore(a["secs"], func() -> void: _done(name, a), a.get("sound", ""))
	return "일을 시작했다"


func _done(name: String, a: Dictionary) -> void:
	var no := why_not(name, a)
	if no != "":
		player.message.emit(no)
		return
	main.home.pay(a.get("need", {}))
	log[name + "/" + String(a["id"])] = world.now
	for id: String in a.get("make", {}):
		player.add_item(id, a["make"][id])
	if a.has("xp"):
		player.gain_tree_xp(a["xp"][0], a["xp"][1])
	if a.has("cheer"):
		player.vit.cheer(a["cheer"])
	if a.has("loud"):
		world.make_noise(player.position, a["loud"])
	var said: String = _fx(name, a["fx"]) if a.has("fx") else String(a["said"])
	if said != "":
		player.message.emit(said)
	Sfx.play("pickup", player.position, -6.0)


## 물건이 나오는 것 말고 일마다 다른 결과
func _fx(name: String, what: String) -> String:
	var mid := Rect2(spots()[name]).get_center() * WorldMap.TILE if spots().has(name) else player.position
	match what:
		"hone":
			player.weapons[player.equipped] = Gear.WEAPONS[player.equipped]["durability"]
			return "날이 새것처럼 섰다"
		"carve":
			player.vit.feel("proud", 20.0, "지붕 다리에 새긴 이름")
			return "'%s, %d일째.' 다음에 올 사람이 읽을 것이다" % [player.char_name if player.char_name != "" else "나", main.cycle.day]
		"stung":
			if randf() < 0.65:
				player.hurt(randf_range(4.0, 9.0), "", true, "벌")
				return "꿀은 떴지만 온 팔을 쏘였다"
			return "용케 한 방도 안 쏘였다"
		"watch":
			_reveal(4)
			return "사방이 내려다보인다. %s에 놈들이 제일 많다" % _thick()
		"rise":
			_reveal(11)
			return "마을이 손바닥만 해졌다. 보이는 대로 지도에 옮겨 그렸다"
		"charts":
			var got := _learn(3)
			return "뱃길을 따라 지도에 옮겨 적었다: %s" % ", ".join(got) if not got.is_empty() else "이미 다 아는 곳들이다"
		"far":
			var got := _learn(1)
			return "지평선 끝에 %s의 윤곽이 보인다. 지도에 표시했다" % got[0] if not got.is_empty() else "더 찾을 불빛이 없다"
		"sky":
			var out: Array[String] = []
			for i in 3:
				out.append("%s: %s" % [["오늘", "내일", "모레"][i], _weather_word(main.cycle.day + i)])
			return "  ".join(out)
		"sow":
			return "젖은 흙냄새가 난다. 하루 뒤에 와 보자"
		"crop":
			log.erase(name + "/sow")
			return "온실 가득한 것을 한 아름 거뒀다"
		"calm":
			player.vit.stress = 0.0
			player.vit.cheer(12.0)
			return "바람 소리만 들린다. 머릿속이 조용해졌다"
		"mix":
			player.vit.drink(22.0)
			player.vit.thirst = maxf(0.0, player.vit.thirst - 12.0)
			return "달고 독하다. 잠깐은 휴가 같다"
		"stop":
			tied = not tied
			return "종을 묶었다. 시계는 조용히 간다" if tied else "종을 풀었다. 다음 정각부터 다시 운다"
		"pray":
			player.vit.feel("guilt", -35.0)
			player.vit.feel("doubt", -25.0)
			player.vit.cheer(12.0)
			return "불꽃이 흔들리다 곧게 선다"
		"ring":
			Sfx.play("bell", player.position, 2.0, 0.6)
			world.make_noise(mid, 3000.0)
			return "종소리가 지붕들을 넘어간다. 곧 몰려온다"
		"fill":
			var n := mini(12, player.get_item("bottle"))
			player.add_item("bottle", -n)
			player.add_item("water", n)
			return "맑은 물을 %d병 받았다" % n
		"boil":
			var n := player.get_item("rawwater")
			player.add_item("rawwater", -n)
			player.add_item("water", n)
			return "끓인 물 %d병을 식혔다" % n
		"tune":
			var v := _car(true)
			for part: String in ["engine", "tires", "battery"]:
				v.cond[part] = 1.0
			v.hp = 100.0
			return "%s 새것처럼 가르릉거린다" % Items.ko(Vehicle.KINDS[v.kind]["name"], "이가")
		"jump":
			_car(false).cond["battery"] = 1.0
			return "배터리가 가득 찼다"
		"split":
			player.stamina = maxf(0.0, player.stamina - 25.0)
			if when(name, "won") < 0.0 and randf() < 0.34:
				log[name + "/won"] = world.now
				player.add_item("w:hatchet", 1)
				return "받침까지 쪼개졌다. 나무꾼 발치의 도끼를 빼 들었다"
			return "장작을 쪼갰다. 어깨가 뻐근하다"
		"fire":
			hot_until = world.now + BURN
			player.vit.warm_up()
			return "굴뚝에서 연기가 솟는다. 쇠가 뜨거워진다"
		"whistle":
			Sfx.play("horn", player.position, 2.0, 0.7)
			world.make_noise(mid, 4200.0)
			return "기적 소리가 들판 끝까지 간다"
		"grave":
			player.vit.feel("guilt", 9.0, "파헤친 무덤")
			if randf() < 0.3:
				var z: Zombie = main.make_zombie_at(player.position + Vector2(30, 12))
				z._on_noise(player.position, 400.0)
				return "흙이 움직인다. 관 속의 것이 손을 뻗었다"
			var gift: Dictionary = [{"silver": 1}, {"money": 35}, {"candle": 2}, {"harmonica": 1}, {"silver": 2}].pick_random()
			for id: String in gift:
				player.add_item(id, gift[id])
			return "관 속에서 %s 나왔다" % Items.ko("돈" if gift.has("money") else String(Gear.label(gift.keys()[0])), "이가")
		"tend":
			player.vit.feel("guilt", -14.0)
			player.vit.feel("proud", 6.0, "다시 세운 비석")
			return "이름이 다시 하늘을 본다"
		"bathe":
			player.vit.wash()
			player.vit.dirt = 0.0
			player.vit.warm_up()
			player.wet = 60.0
			player.tired = maxf(0.0, player.tired - 18.0)
			player.vit.stress = 0.0
			player.health = minf(Player.MAX_HEALTH, player.health + 12.0)
			player.vit.cheer(16.0)
			return "뜨거운 물이 어깨까지 찼다. 뼈마디가 풀린다"
	return ""


func _weather_word(day: int) -> String:
	return Radio.forecast(day, world.seed).get_slice(".", 0)


## 둘레의 구역을 지도에 그려 넣어요
func _reveal(r: int) -> void:
	var key := world.sector_key(world.cell_of(player.position))
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := key + Vector2i(x, y)
			if x * x + y * y <= r * r and world.plan.has(k):
				main.maps.walked[k] = true
	main.maps.changed.emit()


## 제일 많이 몰려 있는 쪽
func _thick() -> String:
	var key := world.sector_key(world.cell_of(player.position))
	var sum: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for y in range(-4, 5):
		for x in range(-4, 5):
			if x != 0 or y != 0:
				var k := key + Vector2i(x, y)
				if world.plan.has(k):
					sum[posmod(roundi(Vector2(x, y).angle() / (PI / 4.0)), 8)] += world.plan.density_at(k) / Vector2(x, y).length()
	return ["동쪽", "남동쪽", "남쪽", "남서쪽", "서쪽", "북서쪽", "북쪽", "북동쪽"][sum.find(sum.max())]


## 아직 지도가 없는 가까운 도시 n곳을 알아내요
func _learn(n: int) -> Array[String]:
	var key := world.sector_key(world.cell_of(player.position))
	var left: Array = range(world.plan.towns.size()).filter(func(i: int) -> bool: return not main.maps.known.has(i))
	left.sort_custom(func(a: int, b: int) -> bool: return main.maps._far(a, key) < main.maps._far(b, key))
	var out: Array[String] = []
	for i: int in left.slice(0, n):
		main.maps.learn(i)
		out.append(world.plan.towns[i]["name"])
	return out


## 곁에 세워 둔 탈것 (bike = 두 바퀴만, 아니면 배터리가 있는 네 바퀴)
func _car(bike: bool) -> Vehicle:
	var best: Vehicle = null
	var least := 360.0
	for v: Vehicle in main.vehicles.get_children():
		var d := v.position.distance_to(player.position)
		if d < least and Vehicle.KINDS[v.kind]["skill"] == ("bike" if bike else "drive"):
			least = d
			best = v
	return best


## 고친 시계탑: 정각마다 종이 울려서 놈들이 광장으로 모여요. 멀리 있으면 안 들려요
func _chime() -> void:
	var hour := int(world.now / HOUR)
	if hour == _hour:
		return
	var first := _hour < 0
	_hour = hour
	if first or tied or when("체스터필드", "fix") < 0.0 or not spots().has("체스터필드"):
		return
	var mid := Rect2(spots()["체스터필드"]).get_center() * WorldMap.TILE
	if mid.distance_to(player.position) > 6000.0:
		return
	Sfx.play_toward("bell", mid, clampf(-2.0 - player.position.distance_to(mid) / 260.0, -30.0, -2.0), 0.7)
	world.make_noise(mid, CHIME)


## 불을 땐 기관차의 굴뚝 연기
func draw_over(v: IsoView) -> void:
	if not hot() or not spots().has("윌로우크릭") or world.floors.now > 0 or world.away:
		return
	var r: Rect2i = spots()["윌로우크릭"]
	var at: Vector2 = v._iso((Vector2(r.position) + Vector2(r.size.x - 3.6, r.size.y * 0.5)) * WorldMap.TILE)
	if v._view.grow(500.0).has_point(at):
		WorldEvents.smoke(v, at - Vector2(0, 168), Color(0.86, 0.86, 0.84, 0.5), 420.0, world.wind + 0.1)


func to_save() -> Dictionary:
	return {"log": log, "hot": hot_until, "tied": tied}


func from_save(d: Dictionary) -> void:
	log = {}
	for k: String in d.get("log", {}):
		log[k] = float(d["log"][k])
	hot_until = float(d.get("hot", -1.0))
	tied = bool(d.get("tied", false))
	_hour = -1


class CraftAsk extends Ask:
	var way: Crafts
	var name: String

	func _init(c: Crafts, village: String) -> void:
		way = c
		name = village

	func text() -> String:
		var one: Dictionary = Crafts.LIST[name]
		var line: String = one["line"]
		if name == "윌로우크릭" and way.when(name, "fix") >= 0.0:
			line = "보일러가 뜨겁다. 압력계의 바늘이 떨린다." if way.hot() else "때운 보일러가 차갑게 식어 있다."
		elif name == "체스터필드" and way.when(name, "fix") >= 0.0:
			line = "시계는 제대로 간다. " + ("종은 묶여 있다." if way.tied else "정각마다 종이 운다.")
		elif name == "노스필드" and way.when(name, "fix") >= 0.0:
			line = "제어함에 초록 불이 들어와 있다."
		elif name == "그린밸리" and way.when(name, "sow") >= 0.0:
			line = "잎이 유리에 닿도록 자랐다." if way.world.now - way.when(name, "sow") >= Crafts.DAY else "싹이 막 올라오고 있다."
		var lines: Array[String] = [one["title"], "", line, ""]
		var acts := way.open_acts(name)
		for i in acts.size():
			var a: Dictionary = acts[i]
			var label: String = "종을 푼다" if a["id"] == "stop" and way.tied else a["name"]
			lines.append("  %d   %s%s" % [i + 1, label, "   ← " + Homestead.need_text(a["need"]) if a.has("need") else ""])
			var no := way.why_not(name, a)
			var note: String = no if no != "" else a.get("note", "")
			if note != "":
				lines.append("        " + note)
		if acts.is_empty():
			lines.append("더 할 일은 없다.")
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := way.open_acts(name)
		if n < 1 or n > acts.size():
			return ""
		var a: Dictionary = acts[n - 1]
		done = way.why_not(name, a) == ""
		return way.begin(name, a)

	func alive() -> bool:
		return way.near == name
