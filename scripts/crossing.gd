class_name Crossing
extends Node
## 세상의 끝. 지도의 둘레는 넓은 강이 에워싸고 (region.gd의 rim), 강을 건너는 다리는 동쪽 끝에 하나 남아 있어요.
## 다리 저쪽은 아직 멀쩡한 바깥세상이에요. 군인들이 문을 닫고 지켜서 그냥은 못 넘어가요: 노란 선을 넘으면 총을 쏴요.
## 연구소 다섯 가운데 한 곳의 중심실 받침대에 치유약(새벽 0호)이 있고, 그걸 인터폰 앞에서 들어 보이면 문이 열려요.
## 문을 지나면 결말이 나와요 (start_screen.gd의 story와 end). 그 뒤에도 원하면 계속 살 수 있어요.
##   plan.crossing: 다리 앞 검문소의 구역. 다리는 거기서 동쪽으로 구역 셋(span)을 건너 지도의 끝까지 가요
## claim과 lay는 다른 스레드에서도 도니 노드를 건드리면 안 돼요.

const S := 64
const MID := 34                         # 다리가 놓이는 줄. 지도 그림은 마름모꼴로 기울어 있어서 여기가 오른쪽 끝의 가운데예요
const TOP := 26                         # 다리의 위쪽 난간 (구역 안의 y)
const BOT := 37                         # 아래쪽 난간
const LINE := Region.TW - 56            # 넘으면 쏘는 노란 선
const GATE := Region.TW - 34            # 저쪽 군인들의 문
const OUT := GATE + 5                   # 여기를 지나면 바깥세상
const TOWERS: Array[int] = [Region.TW - 150, Region.TW - 82]      # 줄을 매단 탑
const HANG := 40                        # 탑에서 줄이 땅에 닿는 데까지 (칸)
const TALL := 300.0
const WEEK := 5                         # 상자를 다시 부탁할 수 있을 때까지 (일)

var main: Node
var world: WorldMap
var player: Player
var known := false                      # 다리가 어디 있는지 (가 봤거나 이든한테 들었거나)
var taken := false                      # 받침대에서 약을 꺼냈는지
var lost := Vector2i(-1, -1)            # 죽으면서 약을 떨어뜨린 칸
var open := false                       # 문이 열렸는지
var ended := false                      # 약을 건넸는지
var gift := -99                         # 상자를 마지막으로 받은 날
var line_said := ""                     # 인터폰 너머의 마지막 말
var _hailed := false
var _over := 0.0                        # 선을 넘어가 있은 시간
var _shots := 0
var _tick := 0.0
var _cover := 0.0
var _pushed := 0.0


func _ready() -> void:
	world.sector_loaded.connect(func(key: Vector2i) -> void:
		if world.plan != null and key == world.plan.crossing + Vector2i(3, 0):
			_leaves())


# ---------------------------------------------------------------- 자리 (지도를 만들 때 맨 마지막에)

## 동쪽 끝에서 서쪽으로 곧게 뻗어 가장 가까운 도로와 만나는 줄을 골라요
static func claim(plan: Region) -> void:
	var best := INF
	var row := MID
	var from := Region.SW - 5
	for y in range(8, 84):
		if _busy(plan, Vector2i(Region.SW - 4, y)):
			continue
		var x := Region.SW - 5
		while x > 2 and not _busy(plan, Vector2i(x, y)) and not _meets(plan, x + 1, y):
			x -= 1
		var cost := (Region.SW - x) * 0.4 + absf(y - MID)
		if _meets(plan, x + 1, y) and cost < best:
			best = cost
			row = y
			from = x + 1
	plan.crossing = Vector2i(Region.SW - 4, row)
	for x in range(from, Region.SW - 4):
		plan.roads[row * Region.SW + x] |= 2
	plan.sites[plan.crossing] = "crossing"
	for i in 3:
		plan.sites[plan.crossing + Vector2i(i + 1, 0)] = "span"


## 새 길이 지나가면 안 되는 구역
static func _busy(plan: Region, k: Vector2i) -> bool:
	if plan.kind_at(k) != Region.WILD:
		return true
	for d: Dictionary in [plan.places, plan.sites, plan.ports, plan.venues, plan.lines, plan.ways, plan.canals, plan.shafts, plan.stops, plan.burrows]:
		if d.has(k):
			return true
	for g: Dictionary in plan.grands:
		if Rect2i(g["at"], g["size"]).has_point(k):
			return true
	return plan.relief != null and plan.relief.rect.intersects(Rect2i(k * S, Vector2i(S, S)))


## 구역의 왼쪽 위 모서리에 이미 도로가 지나는지
static func _meets(plan: Region, x: int, y: int) -> bool:
	return plan.roads_at(Vector2i(x, y)) != 0 or plan.roads_at(Vector2i(x - 1, y)) & 2 != 0 or plan.roads_at(Vector2i(x, y - 1)) & 1 != 0


## 다리가 생기기 전에 저장해 둔 구역인지. 그러면 새로 만들어요
static func stale(s: Sector, what: String) -> bool:
	return s.tile_at(Vector2i(s.ox + S - 1, s.oy + TOP)) != "J" if what in ["crossing", "span"] else false


# ---------------------------------------------------------------- 만들기

static func lay(s: Sector, rng: RandomNumberGenerator, plan: Region) -> void:
	var o := Vector2i(s.ox, s.oy)
	var n := s.key.x - plan.crossing.x               # 0 = 검문소, 1~3 = 다리
	if n == 0:
		_post(s, rng, o)
	var from := o.x + (42 if n == 0 else 0)
	s.fill_rect(Rect2i(from, o.y + TOP - 1, o.x + S - from, BOT - TOP + 3), ".")
	for x in range(from, o.x + S):
		for y: int in [TOP, BOT]:
			Traces.put(s, Vector2i(x, o.y + y), "spanrail", 0, {"n": x % 8})
	s._paint.append([Rect2i(from, o.y + TOP + 1, S, 1), Sector.WALK])
	s._paint.append([Rect2i(from, o.y + BOT - 1, S, 1), Sector.WALK])
	s._paint.append([Rect2i(from, o.y + 31, S, 1), Sector.YELLOW_X])
	if n == 0:
		return
	var end := S
	if n == 3:
		end = LINE - o.x - 3
		for x: int in [LINE, LINE + 1]:
			s._paint.append([Rect2i(x, o.y + TOP + 1, 1, BOT - TOP - 1), Sector.YELLOW_Y])
		Traces.put(s, Vector2i(LINE - 2, o.y + BOT - 1), "spanphone")
		Traces.put(s, Vector2i(LINE - 2, o.y + TOP + 1), "board", 1, {"word": "shoot", "text": "흰 글씨로 쓴 군 표지판\n\n노란 선을 넘지 말 것.\n넘으면 경고 없이 쏜다.\n\n할 말이 있으면 인터폰으로."})
		for y in range(TOP + 1, BOT):
			Traces.put(s, Vector2i(GATE, o.y + y), "spangate", 1)
		for y: int in [TOP + 2, TOP + 3, BOT - 3, BOT - 2]:
			Traces.put(s, Vector2i(GATE - 6, o.y + y), "hedgehog")
			Traces.put(s, Vector2i(GATE - 3, o.y + y), "wire", 1)
		for y: int in [TOP + 2, BOT - 2]:
			Traces.put(s, Vector2i(GATE + 2, o.y + y), "nest", 1)
		Traces.mess(s, rng, Vector2i(LINE + 5, o.y + 31), 5, 26)
		for i in 7:
			Traces.put(s, Vector2i(LINE + rng.randi_range(2, 12), o.y + rng.randi_range(TOP + 2, BOT - 2)), "bodybag" if i % 3 == 0 else "smear", rng.randi_range(0, 1), {"n": i % 2})
	# 건너려다 버리고 간 차와 짐. 저쪽으로 갈수록 뜸해요
	for i: int in [7, 6, 3][n - 1]:
		var c := o + Vector2i(rng.randi_range(4, end - 4), [29, 30, 33, 34][rng.randi_range(0, 3)])
		s._add_vehicle(rng, "any", c, rng.randf_range(-0.25, 0.25), 0.55)
	for i in 9:
		Traces.put(s, o + Vector2i(rng.randi_range(2, end), rng.randi_range(TOP + 2, BOT - 2)), ["luggage", "trash", "cone", "stroller", "blood", "drag"][rng.randi_range(0, 5)], rng.randi_range(0, 1), {"n": rng.randi_range(0, 3)})
	for i: int in [9, 8, 4][n - 1]:
		Traces.foe(s, o + Vector2i(rng.randi_range(3, end - 1), rng.randi_range(TOP + 2, BOT - 2)), "walker" if i % 4 else "soldier")
	if n == 1:
		_note(s, o + Vector2i(40, 33), "핸들 위에 펴 놓은 종이\n\n다리만 건너면 된다고 했다.\n앞차가 안 움직인 지 이틀째다. 시동을 끄고 걸어간 사람들이 총소리가 나고 나서 안 돌아왔다.\n\n아이가 자꾸 묻는다. 강 건너 불빛은 누구네 집이냐고.")
	elif n == 2:
		_note(s, o + Vector2i(20, 30), "젖었다 마른 수첩\n\n폭파 명령이 내려왔다. 줄을 이은 차가 백 대가 넘는데.\n중대장이 전화기를 내려놓고 폭약의 선을 하나씩 뽑았다.\n\n다리는 남긴다. 대신 문을 닫는다.\n언젠가 저쪽에서 누가 뭘 들고 올지 모르니까.")


static func _note(s: Sector, c: Vector2i, words: String) -> void:
	for x in 8:
		if Traces.put(s, c + Vector2i(x, 0), "note", 0, {"text": words}):
			return


## 다리 앞의 검문소. 여기를 지키던 군인들은 아직 여기 있어요
static func _post(s: Sector, rng: RandomNumberGenerator, o: Vector2i) -> void:
	Traces._clear(s, Rect2i(o + Vector2i(4, 4), Vector2i(56, 56)))
	s.fill_rect(Rect2i(o.x, o.y, 3, BOT + 1), ".")
	s.fill_rect(Rect2i(o.x, o.y + TOP + 1, S, BOT - TOP - 1), ".")
	s.fill_rect(Rect2i(o.x + 4, o.y + 6, 34, 16), ".")
	Buildings.build(s, rng, Rect2i(o + Vector2i(24, 42), Vector2i(12, 9)), "warehouse", 1)
	for y in range(6, 59):                           # 군인들이 친 담. 다리 앞의 문은 뜯겨 있어요
		if y < TOP or y > BOT:
			Traces.put(s, o + Vector2i(41, y), "twall", 1)
	for q: Array in [[6, 7], [6, 12], [6, 17], [12, 7], [12, 17], [18, 7]]:
		Traces.put_big(s, o + Vector2i(q[0], q[1]), "btent", 0)
	for q: Array in [["mtower", 38, 23], ["mtower", 38, 40], ["nest", 39, 26], ["nest", 39, 37], ["mast", 24, 8], ["genset", 24, 12], ["crates", 24, 16], ["crates", 25, 16], ["crates", 26, 16], ["crates", 24, 18],
		["barrel", 19, 14], ["table", 20, 14], ["pot", 21, 14], ["lightpost", 30, 24], ["lightpost", 12, 24], ["lightpost", 30, 39], ["drum", 34, 8], ["drum", 35, 8], ["drum", 34, 9], ["block", 37, 27], ["block", 37, 36]]:
		Traces.put(s, o + Vector2i(q[1], q[2]), q[0], 1 if q[0] in ["nest", "block"] else 0)
	for i in 5:
		for x: int in [8, 20, 31]:
			Traces.put(s, o + Vector2i(x + i % 2 * 5, 27 + i * 2), "jersey" if i % 2 == 0 else "cone", 1)
	for i in 14:
		Traces.put(s, o + Vector2i(6 + i % 7 * 2, 44 + i / 7 * 3), "bodybag", 0)
	Traces.put(s, o + Vector2i(5, 25), "board", 1, {"word": "check", "text": "흰 글씨로 쓴 군 표지판\n\n동쪽 다리 검문소\n\n이 다리는 닫혔음.\n강을 건널 수 있는 다른 길은 없음.\n도시로 돌아가 구조를 기다릴 것."})
	_note(s, o + Vector2i(20, 16), "탄약 상자에 붙은 명령서\n\n발신: 강 건너 사령부\n\n다리 서쪽의 병력은 철수 대상이 아님.\n현 위치를 지킬 것.\n\n맨 밑에 볼펜으로\n우리도 이쪽 사람이라는 뜻이다. 다들 알고 있었다.")
	_note(s, o + Vector2i(16, 40), "식판 밑에 깔린 편지\n\n강 건너에 전화를 했다. 엄마가 받았다. 저녁에 뭘 먹었느냐고 했다.\n창밖을 보면 우리 집 불빛이 보인다고 말하지 않았다.\n\n열이 난다. 전화는 이제 안 한다.")
	Traces.pile(s, o + Vector2i(28, 16), {"ammo:rifle": rng.randi_range(40, 80), "ammo:shell": rng.randi_range(8, 16), "w:rifle": 1}, false)
	Traces.pile(s, o + Vector2i(28, 18), {"can": rng.randi_range(5, 9), "water": 5, "bandage": rng.randi_range(3, 6), "antibiotic": 1}, false)
	for e: Array in [["armytruck", 9, 33, 0.0], ["apc", 33, 20, 0.4], ["jeep", 18, 34, 0.2]]:
		s._add_vehicle(rng, e[0], o + Vector2i(e[1], e[2]), e[3], 0.5)
	for x: int in [14, 22, 28]:
		s._add_vehicle(rng, "any", o + Vector2i(x, 30), rng.randf_range(-0.1, 0.1), 0.5)
	for i in 22:
		Traces.foe(s, o + Vector2i(rng.randi_range(5, 54), rng.randi_range(6, 56)), "walker" if i % 3 == 0 else "soldier")
	Traces.mess(s, rng, o + Vector2i(34, 31), 6, 16)


# ---------------------------------------------------------------- 다리 위

func _row() -> int:
	return world.plan.crossing.y * S


func on_deck(c: Vector2i) -> bool:
	return c.y > _row() + TOP and c.y < _row() + BOT and c.x >= world.plan.crossing.x * S + 42


func _process(delta: float) -> void:
	if world.plan == null or world.test_map or world.aboard or player.dead or world.plan.crossing.x < 0:
		return
	_stream(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	var c := world.cell_of(player.position)
	if world.sector_key(c) == world.plan.crossing:
		known = true
	if player.level != 0 or not on_deck(c) or c.x < LINE - 20:
		_hailed = false
		_over = 0.0
		return
	if not _hailed:
		_hailed = true
		_hail()
	_sweep()
	if open:
		if c.x >= OUT:
			finish()
	elif c.x > LINE and not ended and player.get_item("dawn") < 1:
		_over += 0.2
		_warn()
	else:
		_over = maxf(0.0, _over - 0.6)


func _hail() -> void:
	Sfx.play("notice", player.position, -4.0)
	if ended:
		main.hud.show_message("\"당신이군. 다들 당신 이름을 안다. 필요한 게 있으면 인터폰으로 말해라.\"", 5.0)
	elif player.get_item("dawn") > 0:
		main.hud.show_message("\"멈춰라. …손에 든 그건 뭐지? 천천히, 인터폰 앞으로 와라.\"", 5.0)
	else:
		main.hud.show_message("\"멈춰라. 다리는 닫혔다. 노란 선을 넘으면 쏜다.\"", 5.0)


## 선을 넘어가면 처음 둘은 빗맞혀 주고, 그다음부터는 맞혀요
func _warn() -> void:
	if _over < 1.2 + _shots * 1.7:
		return
	_shots += 1
	Sfx.play("rifle", world.center_of(Vector2i(GATE + 2, _row() + 28)), 2.0, 0.8)
	if _shots == 1:
		main.hud.show_message("발밑의 콘크리트가 튄다. 저쪽 탑에서 쏜 것이다", 3.0)
	elif _shots == 2:
		main.hud.show_message("\"마지막이다! 돌아가라!\"", 3.0)
	elif player.vehicle != null:
		player.vehicle.damage(70.0, "front")
	else:
		player.hurt(24.0, ["l_thigh", "r_shin", "belly", "l_arm"][randi() % 4], false, "shot")


## 선을 넘은 좀비는 저쪽에서 쏴 넘어뜨려요
func _sweep() -> void:
	_cover -= 0.2
	if _over <= 0.0:
		_shots = 0
	if _cover > 0.0:
		return
	for z: Zombie in main.zombies.get_children():
		var c := world.cell_of(z.position)
		if c.x > LINE and on_deck(c) and z.health > 0.0:
			_cover = 1.1
			Sfx.play("rifle", world.center_of(Vector2i(GATE + 2, _row() + 28)), 0.0, 0.8)
			z.hurt(140.0, world.center_of(Vector2i(GATE, c.y)), false)
			return


## 둘레의 강은 가운데로 갈수록 물살이 세서 배를 도로 밀어내요
func _stream(delta: float) -> void:
	_pushed -= delta
	var v: Vehicle = player.vehicle
	if v == null or v.kind != "boat":
		return
	var at := v.position / WorldMap.TILE
	var far := Region.edge(at)
	if far > 34.0:
		return
	var way := Vector2.ZERO
	if at.x < 34.0: way.x += 1.0
	if at.x > Region.TW - 34.0: way.x -= 1.0
	if at.y < 34.0: way.y += 1.0
	if at.y > Region.TH - 34.0: way.y -= 1.0
	var to := v.position + way * (34.0 - far) / 34.0 * 620.0 * delta
	if world.tile_at(world.cell_of(to)) == "~":
		v.position = to
		player.position = to
	if _pushed <= 0.0:
		_pushed = 14.0
		player.message.emit("물살이 갑자기 세진다. 노가 말을 안 듣고 배가 도로 밀려난다")


# ---------------------------------------------------------------- 인터폰과 문

func line(c: Vector2i, what: String) -> String:
	match what:
		"pod":
			return "유리 받침대 안에 금빛 약병이 떠 있다. 차가운 김이 틈으로 새어 나온다." if _full(c) else "유리 받침대가 비어 있다. 병이 있던 자리만 동그랗게 하얗다."
		"case":
			return "찌그러진 통에 아직 서리가 앉아 있다. 병은 깨지지 않았다."
	if line_said != "":
		return "\"%s\"" % line_said
	return "단추를 누르자 지직거리고, 누군가 숨을 고른다." if not ended else "단추를 누르기도 전에 저쪽에서 먼저 받는다."


## 이 받침대에 약이 있는지
func _full(c: Vector2i) -> bool:
	var i := Lab.slot_at(c)
	return i >= 0 and i < world.plan.labs.size() and world.plan.labs[i]["cure"] and not taken


func acts(c: Vector2i, what: String) -> Array:
	match what:
		"pod":
			if not _full(c):
				return []
			return [["병을 꺼낸다", func() -> void:
				main.deeds._job(6.0, "click", 260.0, func() -> String: return lift_out()), ""]]
		"case":
			return [["통을 집어 든다", func() -> void:
				world.take_thing(c)
				lost = Vector2i(-1, -1)
				player.add_item("dawn", 1)
				Sfx.play("pickup", player.position, -6.0)
				player.message.emit("새벽 0호를 도로 챙겼다"), ""]]
	var say := func(words: String) -> Callable:
		return func() -> void:
			line_said = words
			Sfx.play("notice", player.position, -10.0)
			main.open_ask(Deeds.DeedAsk.new(main.deeds, c, "spanphone"))
	if ended:
		var out := [["강 건너의 소식을 묻는다", say.call(NEWS[main.cycle.day % NEWS.size()]), ""]]
		if main.cycle.day - gift >= WEEK:
			out.append(["필요한 것을 부탁한다", func() -> void:
				gift = main.cycle.day
				for e: Array in [["can", 6], ["water", 4], ["antibiotic", 2], ["bandage", 4], ["ammo:rifle", 30]]:
					if e[0].begins_with("ammo:"):
						player.ammo[e[0].substr(5)] = int(player.ammo.get(e[0].substr(5), 0)) + e[1]
					else:
						player.add_item(e[0], e[1])
				Sfx.play("pickup", player.position, -4.0)
				say.call("문 밑으로 상자를 하나 밀어 놨다. 규정에는 없는 일이다. 못 본 걸로 해라.").call(), ""])
		return out
	if open:
		return []
	var all := [["누구냐고 묻는다", say.call("강 건너다. 여기는 아직 아침마다 학교 종이 울리고 빵집이 문을 연다. 그래서 못 연다. 미안하다."), ""],
		["넘어갈 방법이 없는지 묻는다", say.call("연구소에서 약을 만들다 말았다고 들었다. 새벽 뭐라고 하는 거. 그걸 들고 오면 그때는 이 문이 열린다. 빈손이면 돌아가라."), ""]]
	if player.get_item("dawn") > 0:
		all.push_front(["금빛 약병을 들어 보인다", func() -> void:
			player.begin_chore(3.0, open_up, ""), ""])
	return all


const NEWS: Array[String] = [
	"공장이 밤새 돌아간다. 병이 모자라서 잼 병에도 담는다더라.",
	"우리 부대 막내가 그쪽에서 온 편지를 받았다. 하루 종일 그것만 읽는다.",
	"여기 역 앞에 이름을 적은 벽이 생겼다. 당신이 불러 준 이름들이다. 꽃이 많다.",
	"다리 상판을 다시 재고 있다. 기차가 지나갈 만한지 본다고 한다. 두고 보자고.",
	"첫 상자가 도착했다. 순서대로 나간다. 그쪽 사람들 것도 따로 빼 놨다.",
]


func lift_out() -> String:
	if taken:
		return ""
	taken = true
	player.add_item("dawn", 1)
	Sfx.play("levelup", player.position, -4.0)
	world.make_noise(player.position, 500.0)
	return "유리가 열리고 김이 쏟아진다. 새벽 0호를 품에 넣었다. 어디선가 경보가 울린다"


## 저쪽에서 문을 열어요
func open_up() -> void:
	if open or ended or player.get_item("dawn") < 1:
		return
	open = true
	known = true
	line_said = ""
	_leaves()
	Sfx.play("creak", world.center_of(Vector2i(GATE, _row() + 31)), 2.0, 0.6)
	main.hud.show_message("\"…병을 돌려 봐라. 균주 전체에 유효. …문 열어! 문 열라고! 저 사람 들여보내!\"", 6.0)


## 문짝들을 지금 상태에 맞춰요
func _leaves() -> void:
	for y in range(_row() + TOP + 1, _row() + BOT):
		var c := Vector2i(GATE, y)
		var id: String = world.thing_at(c).get("id", "")
		if id == ("spangate" if open else "spangateopen"):
			world.take_thing(c)
			world.put_thing(c, {"id": "spangateopen" if open else "spangate", "rot": 1})


## 죽으면 약은 그 자리에 남아요. 이야기가 끊기지 않게 지도에도 적어 둬요. 놓을 자리가 없으면 false
func drop() -> bool:
	var at := world.cell_of(player.position)
	for far in range(0, 9):
		for y in range(-far, far + 1):
			for x in range(-far, far + 1):
				if maxi(absi(x), absi(y)) == far and world.put_thing(at + Vector2i(x, y), {"id": "dawncase"}):
					lost = at + Vector2i(x, y)
					return true
	return false


func marks() -> Array:
	var out := []
	if world.plan == null or world.plan.crossing.x < 0:
		return out
	if known:
		out.append([Vector2(world.plan.crossing * S + Vector2i(48, 31)), "동쪽 다리"])
	if lost.x >= 0:
		var at := lost if lost.y >= 0 else Lab.above(lost)
		out.append([Vector2(at), "새벽 0호를 떨어뜨린 곳"])
	return out


# ---------------------------------------------------------------- 결말

func finish() -> void:
	if ended or player.get_item("dawn") < 1:
		return
	player.add_item("dawn", -player.get_item("dawn"))
	ended = true
	open = false
	_leaves()
	var to := world.center_of(Vector2i(LINE - 5, _row() + 32))
	if player.vehicle != null:
		player.vehicle.speed = 0.0
		player.vehicle.position = to
		player.vehicle.heading = Vector2.LEFT
	player.position = to
	world.focus(to)
	if not main.admin.used:
		SaveGame.write(main)
	var screen := StartScreen.new()
	screen.mode = "story"
	screen.ending = "%s  ·  막차가 끊기고 %d일" % [Lang.t(player.char_name), days()]
	screen.lines = words()
	screen.stay = func() -> void:
		main.hud.show_message("문이 등 뒤에서 닫혔다. 이쪽에 아직 데려와야 할 사람들이 있다", 6.0)
	Sfx.play("levelup")
	main._show_start(screen)


## 막차가 끊긴 날부터 센 날수
func days() -> int:
	return main.cycle.day + {"first": 0, "now": 10, "later": 3650}.get(Era.id, 0) as int


func words() -> Array[String]:
	var out: Array[String] = ["하얀 장갑을 낀 손이 약병을 받았다. 그 손이 떨리고 있었다."]
	if player.vit.infected:
		out.append("팔에 바늘이 들어왔다. 첫 번째로 맞은 사람은 나였다. 밤새 열이 내렸다.")
	else:
		out.append("누군가 어깨에 담요를 덮어 주었다. 빵 냄새가 났다. 갓 구운 빵이었다.")
	if main.refuge.met:
		out.append("로웬, 하나, 이든. 약을 만든 사람들의 이름을 먼저 불러 주었다.")
	if not main.company.mates().is_empty() or not world.occupied_beds().is_empty() or not world.remote_beds().is_empty():
		out.append("그리고 강 저쪽에 남은 사람들의 이름을 하나씩 불렀다. 받아 적는 데 한참이 걸렸다.")
	else:
		out.append("혼자였느냐고 물었다. 고개를 끄덕이는 데 한참이 걸렸다.")
	out.append("이듬해 봄, 역에 불이 들어왔다.")
	out.append("막차가 아니라 첫차였다.")
	return out


# ---------------------------------------------------------------- 그림

func _seen(v: IsoView) -> bool:
	return world.plan != null and not world.test_map and not world.deep and not world.aboard and world.plan.crossing.x >= 0


func draw_on(v: IsoView) -> void:
	if not _seen(v):
		return
	var here := world.cell_of(player.position)
	if here.x < (world.plan.crossing.x - 1) * S or absi(here.y - _row() - 32) > 90:
		return
	var y0 := float(_row() + TOP)
	var y1 := float(_row() + BOT + 1)
	# 물 위로 드러난 옆면과 교각
	var x := maxi(world.plan.crossing.x * S + 42, here.x - 50)
	while x < mini(Region.TW, here.x + 60):
		if world.tile_at(Vector2i(x, int(y1) + 1)) == "~":
			var a := v._iso_t(x, y1)
			var b := v._iso_t(x + 1, y1)
			if x % 16 < 3:
				v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 74), a + Vector2(0, 74)]), Color("6a6c69"))
				v._m.poly(PackedVector2Array([a + Vector2(0, 68), b + Vector2(0, 68), b + Vector2(0, 76), a + Vector2(0, 76)]), Color(0.78, 0.86, 0.88, 0.35 + 0.15 * sin(v._time * 1.7 + x)))
			v._m.poly(PackedVector2Array([a, b, b + Vector2(0, 26), a + Vector2(0, 26)]), Color("868883"))
			v._m.poly(PackedVector2Array([a + Vector2(0, 20), b + Vector2(0, 20), b + Vector2(0, 26), a + Vector2(0, 26)]), Color("5c5e5b"))
			v._m.poly(PackedVector2Array([a + Vector2(0, 26), b + Vector2(0, 26), b + Vector2(0, 40), a + Vector2(0, 40)]), Color(0.02, 0.05, 0.08, 0.32))
		x += 1
	for t in TOWERS:
		_leg(v, t, y0 - 1.6, TALL, Color("8c4a3c"))
	_leg(v, GATE + 1, y0 - 1.8, 150.0, Color("7c807a"))
	_cable(v, y0 - 0.6)


func draw_over(v: IsoView) -> void:
	if not _seen(v):
		return
	var here := world.cell_of(player.position)
	if here.x > (world.plan.crossing.x - 1) * S and absi(here.y - _row() - 32) < 90:
		var y0 := float(_row() + TOP)
		var y1 := float(_row() + BOT + 1)
		for t in TOWERS:
			for z: float in [150.0, TALL - 24.0]:
				_beam(v, t, y0 - 1.0, y1 + 1.0, z, 20.0, Color("8c4a3c"))
			_leg(v, t, y1 + 0.4, TALL, Color("8c4a3c"))
		_beam(v, GATE + 1, y0 - 1.0, y1 + 1.0, 118.0, 30.0, Color("7c807a"))
		_leg(v, GATE + 1, y1 + 0.4, 150.0, Color("7c807a"))
		for i in 5:                                    # 문 위의 불. 저쪽에는 전기가 있어요
			var at := v._iso_t(GATE + 0.4, y0 + 1.6 + i * 2.2) - Vector2(0, 122)
			v._m.circle(at, 4.0, Color(1, 1, 0.94))
			v._m.circle(at, 9.0, Color(1, 1, 0.9, 0.25))
		_cable(v, y1 + 0.6)
	_mist(v, here)


static func _leg(v: IsoView, x: float, y: float, h: float, col: Color) -> void:
	if not v._view.grow(h + 60.0).has_point(v._iso_t(x, y)):
		return
	v._slab(x - 0.7, y - 0.3, x + 0.7, y + 1.3, 0.0, 14.0, Color("8a8c87"))
	v._slab(x - 0.42, y, x + 0.42, y + 1.0, 14.0, h, col)


static func _beam(v: IsoView, x: float, y0: float, y1: float, z: float, thick: float, col: Color) -> void:
	if v._view.grow(400.0).has_point(v._iso_t(x, y0)):
		v._slab(x - 0.3, y0, x + 0.3, y1, z, z + thick, col.darkened(0.08))


## 탑에서 늘어진 줄과, 거기서 내려온 가는 줄들
func _cable(v: IsoView, y: float) -> void:
	var from := TOWERS[0] - HANG
	var last := TOWERS[1] + HANG
	var was := Vector2.INF
	for x in range(from, last + 1, 4):
		var at := v._iso_t(x, y)
		var top := at - Vector2(0, _sag(x))
		if was.is_finite() and v._view.grow(420.0).has_point(at):
			v._m.line(was, top, Color("4a3230"), 4.0)
			v._m.line(top, at - Vector2(0, 26), Color(0.22, 0.2, 0.2, 0.75), 1.2)
		was = top


static func _sag(x: float) -> float:
	var span := float(TOWERS[1] - TOWERS[0])
	if x > TOWERS[0] and x < TOWERS[1]:
		var k := (x - TOWERS[0]) / span * 2.0 - 1.0
		return 60.0 + (TALL - 66.0) * k * k
	var far := (TOWERS[0] - x if x <= TOWERS[0] else x - TOWERS[1]) / HANG
	return lerpf(TALL - 6.0, 26.0, clampf(far, 0.0, 1.0))


## 지도의 끝은 물안개에 잠겨 있어요
func _mist(v: IsoView, here: Vector2i) -> void:
	if Region.edge(Vector2(here)) > 70.0:
		return
	const DEEP := 20.0
	var tone := Color(0.78, 0.83, 0.86).darkened(world.darkness * 0.15)
	var thin := Color(tone, 0.0)
	var lo := Vector2(here) - Vector2(80, 80)
	var hi := Vector2(here) + Vector2(80, 80)
	for side: Array in [[Vector2(0, lo.y), Vector2(0, hi.y), Vector2.RIGHT, here.x], [Vector2(Region.TW, lo.y), Vector2(Region.TW, hi.y), Vector2.LEFT, Region.TW - here.x],
			[Vector2(lo.x, 0), Vector2(hi.x, 0), Vector2.DOWN, here.y], [Vector2(lo.x, Region.TH), Vector2(hi.x, Region.TH), Vector2.UP, Region.TH - here.y]]:
		if float(side[3]) > 70.0:
			continue
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var way: Vector2 = side[2]
		v._m.poly(PackedVector2Array([v._iso_t2(a - way * 90.0), v._iso_t2(b - way * 90.0), v._iso_t2(b), v._iso_t2(a)]), tone)
		var steps := 10
		for i in 16:                                   # 물결치듯 들쭉날쭉한 가장자리
			var p := a.lerp(b, i / 16.0)
			var q := a.lerp(b, (i + 1) / 16.0)
			var dp := DEEP + 4.0 * sin(v._time * 0.23 + p.x * 0.11 + p.y * 0.13)
			var dq := DEEP + 4.0 * sin(v._time * 0.23 + q.x * 0.11 + q.y * 0.13)
			for k in steps:
				var k0 := k / float(steps)
				var k1 := (k + 1) / float(steps)
				var c0 := tone.lerp(thin, smoothstep(0.0, 1.0, k0))
				var c1 := tone.lerp(thin, smoothstep(0.0, 1.0, k1))
				v._m.poly_c(PackedVector2Array([v._iso_t2(p + way * dp * k0), v._iso_t2(q + way * dq * k0), v._iso_t2(q + way * dq * k1), v._iso_t2(p + way * dp * k1)]), PackedColorArray([c0, c0, c1, c1]))


## 난간 한 칸 (iso_view.gd가 불러요)
static func draw_rail(v: IsoView, c: Vector2i, t: Dictionary, a: float) -> void:
	v._slab(c.x, c.y + 0.32, c.x + 1.0, c.y + 0.68, 0.0, 9.0, Color(0.6, 0.61, 0.58, a))
	if int(t.get("n", 0)) % 2 == 0:
		v._slab(c.x + 0.42, c.y + 0.42, c.x + 0.58, c.y + 0.58, 9.0, 27.0, Color(0.5, 0.27, 0.22, a))
	for z: float in [16.0, 26.0]:
		v._m.line(v._iso_t(c.x, c.y + 0.5) - Vector2(0, z), v._iso_t(c.x + 1, c.y + 0.5) - Vector2(0, z), Color(0.56, 0.31, 0.25, a), 2.6)


static func draw_phone(v: IsoView, c: Vector2i, a: float) -> void:
	v._slab(c.x + 0.4, c.y + 0.4, c.x + 0.6, c.y + 0.6, 0.0, 36.0, Color(0.36, 0.38, 0.38, a))
	v._slab(c.x + 0.24, c.y + 0.3, c.x + 0.76, c.y + 0.72, 36.0, 58.0, Color(0.85, 0.66, 0.16, a))
	var f := v._iso_t(c.x + 0.5, c.y + 0.72) - Vector2(0, 47)
	for i in 3:
		v._m.line(f + Vector2(-7, -5 + i * 3), f + Vector2(1, -1 + i * 3), Color(0.15, 0.14, 0.1, a), 1.4)
	v._m.circle(f + Vector2(6, 5), 2.4, Color(0.95, 0.2, 0.14, a) if fposmod(v._time, 1.6) < 0.8 else Color(0.4, 0.1, 0.08, a))


static func draw_case(v: IsoView, c: Vector2i, a: float) -> void:
	v._slab(c.x + 0.28, c.y + 0.36, c.x + 0.74, c.y + 0.64, 0.0, 13.0, Color(0.72, 0.8, 0.84, a))
	v._slab(c.x + 0.44, c.y + 0.36, c.x + 0.56, c.y + 0.64, 13.0, 15.0, Color(0.95, 0.78, 0.35, a))
	v._m.circle(v._iso_t(c.x + 0.5, c.y + 0.5) - Vector2(0, 14), 13.0 + 2.0 * sin(v._time * 2.0), Color(1.0, 0.85, 0.45, 0.16 * a))


## 문 위의 투광등: [자리, 높이, 색, 밝기, 크기]
func lights() -> Array[Array]:
	var out: Array[Array] = []
	if not _seen(null) or player.position.x < world.center_of(Vector2i(LINE - 50, 0)).x or absi(world.cell_of(player.position).y - _row() - 32) > 40:
		return out
	for y: int in [TOP + 3, BOT - 3]:
		for x: int in [GATE - 5, LINE + 2]:
			out.append([world.center_of(Vector2i(x, _row() + y)), 30.0, Color(0.92, 0.97, 1.0), world.darkness * 1.1, 2.6])
	return out


# ---------------------------------------------------------------- 저장

func to_save() -> Dictionary:
	return {"known": known, "taken": taken, "lost": [lost.x, lost.y], "open": open, "ended": ended, "gift": gift}


func from_save(d: Dictionary) -> void:
	known = bool(d.get("known", false))
	taken = bool(d.get("taken", false))
	open = bool(d.get("open", false))
	ended = bool(d.get("ended", false))
	gift = int(d.get("gift", -99))
	var at: Array = d.get("lost", [-1, -1])
	lost = Vector2i(int(at[0]), int(at[1]))
	line_said = ""
	if world.plan != null and world.plan.crossing.x >= 0:
		_leaves()
