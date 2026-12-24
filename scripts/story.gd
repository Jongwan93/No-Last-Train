class_name Story
extends Node
## 한 가족의 이야기. 막차가 끊긴 날 헤어진 네 사람이 남긴 쪽지가 여러 곳에 이어져 있어요:
##   시작한 동네의 집 → 대피소 → 검문소 → 막힌 피난길 → 버려진 마을 → 지도에 없는 산장
## 쪽지를 읽으면 다음 자리를 짐작해서 지도에 적어요. 끝까지 따라가면 숨은 산장이 나와요.
## 자리는 traces.gd의 chain이 정하고, 쪽지는 그 구역이 올라올 때 여기서 놓아요.

const PLACES: Array[String] = ["냉장고에 붙어 있던 쪽지", "대피소 게시판 뒤", "검문소의 탁자 밑", "차 안의 가계부", "팻말 기둥에 묶인 봉투"]
const TEXTS: Array[String] = [
	"냉장고에 붙어 있던 쪽지\n\n은지야. 전화가 안 돼서 적어.\n민재는 내가 데리고 있어. 막차가 끊겨서 걸어가는 중이야.\n너는 서윤이하고 먼저 대피소로 가.\n거기서 만나. 꼭.\n\n정우",
	"대피소 게시판 뒤에 접어 둔 종이\n\n여보, 여기는 사흘 만에 꽉 찼어.\n기침하는 사람이 자꾸 늘어. 서윤이가 무섭대.\n군인들이 검문소에서 버스를 태운다고 해서 먼저 갈게.\n이걸 보면 바로 따라와.\n\n은지\n\n(그 밑에 다른 글씨) 봤어. 하루 늦었네. 지금 간다. 정우",
	"검문소의 탁자 밑에 붙인 종이\n\n민재가 열이 난다고 못 지나간다고 한다.\n감기라고 해도 듣지를 않는다.\n은지와 서윤이는 그저께 저쪽으로 넘어갔다고 한다.\n차를 얻어서 돌아가는 길을 찾아보겠다.\n큰길은 막혔다는데, 갈 수 있는 데까지.\n\n정우",
	"차 안의 가계부. 마지막 장\n\n기름이 떨어졌다. 앞뒤로 차가 끝이 없다.\n민재 열이 내렸다. 정말 감기였다. 둘이 한참 웃었다.\n보리가 어디서 나타나 따라온다. 은지가 풀어 줬나 보다.\n근처에 골목을 막고 사는 사람들이 있단다. 거기서 며칠 쉬어야겠다.\n\n정우",
	"팻말 기둥에 묶인 봉투\n\n골목이 못 버틴다. 오늘 밤이다.\n민재를 보리하고 먼저 보냈다. 장모님 산장으로.\n길도 없고 지도에도 안 나오니 저놈들도 못 찾을 거다.\n은지라면 거기로 갔을 거다. 늘 거기 이야기를 했으니까.\n나는 문이 닫힐 때까지 여기 있다가 가겠다.\n\n누가 이걸 읽거든, 그 사람들한테 전해 주시오.\n아빠가 늦어서 미안하다고.\n\n정우",
]

var main: Node
var world: WorldMap
var player: Player
var read := {}                    # 읽은 쪽지 번호 → true
var loading := false              # 불러오는 중 (people.gd의 loading과 같아요)
var lost: Array = []              # 산장에서 죽은 사람
var told := false                 # 산장 사람들에게 쪽지를 건넸는지
var last := 0                     # 산장에서 마지막으로 얻어먹은 날
var dog := false                  # 보리를 데려갔는지
var _chain: Array = []
var _home: Array = []             # 산장에 나와 있는 사람들 [이름, Survivor]


func _ready() -> void:
	world.sector_loaded.connect(arrive)
	world.sector_unloaded.connect(leave)


func chain() -> Array:
	if world.plan == null or not Era.traced():
		return []
	if _chain.is_empty():
		_chain = Traces.chain(world.plan)
	return _chain


func arrive(key: Vector2i) -> void:
	var i := -1 if loading else chain().find(key)
	if i < 0:
		return
	if i == 5:
		_open_home(key)
	elif not read.has(i):
		_lay(key, i)


func leave(key: Vector2i) -> void:
	if chain().size() > 5 and chain()[5] == key:
		_count()
		_close_home(key)


func _count() -> void:
	for i in _home.size():
		if not is_instance_valid(_home[i][1]) and not lost.has(_home[i][0]):
			lost.append(_home[i][0])


func _close_home(key: Vector2i) -> void:
	for e: Array in _home:
		if is_instance_valid(e[1]):
			e[1].queue_free()
	_home.clear()
	world.set_ward(key, Rect2i())


## 그곳의 눈에 띄는 자리 곁에 쪽지를 놓아요
func _lay(key: Vector2i, i: int) -> void:
	var s: Sector = world._sectors[key]
	for c: Vector2i in s.things:
		if s.things[c].get("story", -1) == i:
			return
	var near := world.start_cell if i == 0 else key * 64 + Vector2i(32, 32)
	if i > 0:
		var want: Array = [["cot", "board"], ["offer", "table"], ["note", "cross"], ["pot", "barrel", "table"]][i - 1]
		for id: String in want:
			var at := Vector2i(-1, -1)
			for c: Vector2i in s.things:
				if s.things[c]["id"] == id and (at.x < 0 or c < at):
					at = c
			if at.x >= 0:
				near = at
				break
	for r in range(1, 40):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := near + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or not s.has(c) or s.things.has(c) or world.has_loot(c, 0):
					continue
				# 첫 쪽지는 가까운 집 안 바닥에, 나머지는 그 곁의 땅에
				if world.tile_at(c) == "f" if i == 0 else (world.is_open(c) and world.walkable(c, 0)):
					world.put_thing(c, {"id": "note", "rot": 0, "story": i, "text": TEXTS[i]})
					return


## 쪽지를 읽었을 때 (main.gd)
func note(t: Dictionary) -> void:
	if not t.has("story"):
		return
	var i := int(t["story"])
	if read.has(i):
		return
	read[i] = true
	player.vit.cheer(-3.0 if i == 4 else 3.0)
	player.gain_tree_xp("stealth", 12.0)


## 지도에 적어 둔 다음 자리
func marks() -> Array:
	var out := []
	var all := chain()
	for i: int in read:
		if i + 1 < all.size() and not read.has(i + 1) and not (i == 4 and told):
			out.append([Vector2(all[i + 1] * 64 + Vector2i(32, 32)), ["", "정우가 간 대피소", "버스가 온다던 검문소", "돌아가는 큰길", "골목을 막은 마을", "길 없는 산장"][i + 1]])
	if told and all.size() > 5:
		out.append([Vector2(all[5] * 64 + Vector2i(32, 32)), "은지네 산장"])
	return out


# ---------------------------------------------------------------- 산장

func _open_home(key: Vector2i) -> void:
	var p := Traces.haven_plan(key)
	if world.thing_at(p["mail"]).get("id", "") != "board" or not _home.is_empty():
		return
	world.set_ward(key, p["rect"])
	var names := ["은지", "서윤", "민재"]
	for i in 3:
		if lost.has(names[i]):
			continue
		var s := Survivor.new()
		s.world = world
		s.player = player
		s.bed = Vector2i(-1, -1)
		s.duty = "home"
		s.who = names[i]
		s.coat = [Color("7a4f5a"), Color("c8a04a"), Color("4a6a8a")][i]
		s.gun = i == 0
		s.hold = "w_shotgun" if i == 0 else ""
		s.position = world._free_spot(world.center_of(p["door"]) + Vector2(i * 44 - 40, 40 + i * 30))
		for k in 5:
			s.spots.append(world._free_spot(world.center_of(p["door"]) + Vector2.from_angle(k * 1.3) * 110.0))
		main.residents.add_child(s)
		_home.append([names[i], s])


## 산장 식구가 되기 전에는 남의 침대예요
func no_bed(cell: Vector2i) -> String:
	if not told and not _home.is_empty() and Traces.haven_plan(chain()[5])["rect"].has_point(cell):
		return "남의 집 침대예요"
	return ""


func touch() -> bool:
	var s: Survivor = main.forts.near
	if s == null or not is_instance_valid(s) or s.duty != "home":
		return false
	main.open_ask(HomeAsk.new(self, s))
	return true


## 산장에서 라디오로 내보내는 말 (radio.gd)
func call_out() -> String:
	if chain().is_empty() or not read.has(3) or told:
		return ""
	return ["…정우 씨. 우리 여기 있어요. 불은 안 켜고 굴뚝만 피워요. …듣고 있으면…", "…아빠, 나 서윤이. 민재 왔어. 보리도. 아빠만 오면 돼…"][main.cycle.day % 2]


class HomeAsk extends Ask:
	var story: Story
	var s: Survivor
	var line := ""

	func _init(h: Story, one: Survivor) -> void:
		story = h
		s = one
		if h.told:
			line = ["왔어요? 손부터 씻어요. 밥 있어요.", "서윤이가 또 언제 오냐고 물었어요.", "보리가 먼저 알아채더라고요. 당신 발소리를요."][randi() % 3]
		elif h.read.has(4):
			line = "누구세요? …여기는 길이 없는데. 어떻게 찾아왔어요?"
		else:
			line = "가까이 오지 마세요. …사람이네요. 미안해요. 여기까지 온 사람은 처음이라."

	func acts() -> Array:
		var out := []
		if not story.told and story.read.has(4):
			out.append(["정우의 쪽지를 건네기", func() -> void:
				story.told = true
				player.vit.cheer(30.0)
				player.gain_tree_xp("trade", 60.0)
				line = "(두 번 읽고, 아이들에게 건네요) …미안하기는. 민재는 왔어요. 신발 한 짝만 신고, 보리 목줄을 꼭 쥐고. …고마워요. 여기는 이제 당신 집이기도 해요."
				var p := Traces.haven_plan(story.chain()[5])
				story.world.drop_loot(p["stash"], 0, {"food": 8, "can": 6, "water": 6, "antibiotic": 2, "bandage": 5, "ammo:shell": 16, "candle": 3, "fuel": 2})])
		if story.told:
			if story.last != story.main.cycle.day:
				out.append(["밥상에 같이 앉기", func() -> void:
					story.last = story.main.cycle.day
					player.hunger = maxf(0.0, player.hunger - 60.0)
					player.vit.thirst = maxf(0.0, player.vit.thirst - 60.0)
					player.vit.cheer(24.0)
					line = "정우 씨 자리는 비워 뒀어요. 오늘은 거기 앉아요."])
			if not story.dog and player.level == 0:
				out.append(["보리와 놀아 주기", func() -> void:
					story.dog = true
					story.get_tree().call_group("ranch", "arrive", "dog")
					line = "(민재) 보리가 따라가고 싶대요. …괜찮아요. 가끔 데리고 와 주면 돼요."])
		out.append(["여기가 어떤 곳인지 묻기", func() -> void:
			line = "엄마 산장이에요. 지도에도 없어요. 밤에는 불을 안 켜고, 낮에 굴뚝만 조금 피워요."])
		return out

	func text() -> String:
		var out: Array[String] = ["%s  ·  지도에 없는 산장" % s.who, "", "\"%s\"" % line, ""]
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(s) and not s.is_queued_for_deletion() and s.position.distance_to(player.position) < 130.0


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	_count()
	return {"lost": lost, "read": read.keys(), "told": told, "last": last, "dog": dog}


func from_save(d: Dictionary) -> void:
	loading = false
	lost = d.get("lost", [])
	read.clear()
	for i: Variant in d.get("read", []):
		read[int(i)] = true
	told = bool(d.get("told", false))
	last = int(d.get("last", 0))
	dog = bool(d.get("dog", false))
	settle()


func settle() -> void:
	if _chain.size() > 5:
		_close_home(_chain[5])
	_chain = []
	for key: Vector2i in world.loaded_keys():
		arrive(key)
