class_name Salon
extends UiWindow
## 머리와 수염을 손질하는 창. 얼굴 그림을 눌러 이리저리 대 보다가, 마음에 들면 아래 단추로 정말로 해요.
## 지금보다 긴 머리는 못 골라요: 자라기를 기다려야 해요. 어깨를 넘는 머리끼리는 가위 없이 묶고 풀 수 있어요

const SEEN := Rect2(14, 42, 214, 330)     # 왼쪽의 큰 모습
const CELL := Vector2(58, 72)
const PER := 6                            # 한 줄에 머리 모양 몇 개
const LEFT := 244.0                       # 고르는 칸들이 시작하는 곳
const WALL := Color("56616a")             # 거울에 비친 벽. 검은 머리도 잘 보이게 밝아요
const BEARDS: Array[String] = ["수염 없음", "까칠한 수염", "턱수염", "긴 수염"]
const CHIN: Array[float] = [0.0, 0.6, 1.1, 2.6]       # 그렇게 다듬은 다음의 수염 길이

var open := false
var chair := false                # 이발소에는 가위도 면도날도 있어요
var mop := ""                     # 대 보고 있는 머리 모양. ""는 민머리
var chin := 0                     # 대 보고 있는 수염 (tailor.gd의 beard_step)
var dye := 0                      # 대 보고 있는 물감 (Tailor.DYES의 몇 번째)
var _start := Vector2.ZERO
var _me: Player                   # 거울 속의 사람
var _glass: Control
var _hot: Array[Array] = []       # [Rect2, 눌렀을 때, 이름, 못 하는 까닭]


func _ready() -> void:
	id = "salon"
	title = "머리 손질"
	home = Vector2(INF, 130)
	size = Vector2(LEFT + PER * (CELL.x + 4.0) + 10.0, 500)
	visible = false
	closed.connect(shut)
	_me = Player.new()
	_glass = Control.new()                # 창 밖으로 삐져나온 몸은 잘라요
	_glass.position = SEEN.position
	_glass.size = SEEN.size
	_glass.clip_contents = true
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.draw.connect(_mirror)
	add_child(_glass)


func _exit_tree() -> void:
	if _me != null:
		_me.free()
		_me = null


func begin(at_shop := false) -> void:
	chair = at_shop
	as_is()
	_start = player.position
	open = true
	visible = true
	Sfx.play("ui")


func shut() -> void:
	open = false
	visible = false


## 지금 모습 그대로
func as_is() -> void:
	mop = Tailor.mop(player)
	chin = Tailor.beard_step(player)
	dye = player.hair_dye


func can(tool: String) -> bool:
	return chair or Bench.has_tool(player, tool)


## 이 머리를 못 하는 까닭. 할 수 있으면 ""
func why_mop(to: String) -> String:
	if to == Tailor.mop(player):
		return ""
	if to == "":
		return "" if can("shave") else "면도기나 칼이 있어야 한다"
	var step := Tailor.hair_step(player)
	var want: Dictionary = Mane.LIST[to]
	if step == 3 and want["step"] == 3:
		return ""
	if want["step"] > step or want["long"] > player.hair + 0.15:
		return "머리가 더 자라야 한다"
	return "" if can("cut") else "가위나 칼이 있어야 한다"


func why_chin(to: int) -> String:
	var now := Tailor.beard_step(player)
	if to == now:
		return ""
	if to > now:
		return "수염이 더 자라야 한다"
	if to == 0:
		return "" if can("shave") else "면도기나 칼이 있어야 한다"
	return "" if can("cut") else "가위나 칼이 있어야 한다"


func why_dye(to: int) -> String:
	if to == player.hair_dye:
		return ""
	if to == 0:
		return "물든 머리는 다 밀어야 없어진다"
	if Tailor.hair_step(player) == 0 or mop == "":
		return "물들일 머리가 없다"
	return "" if player.get_item(_bottle(to)) > 0 and player.get_item("water") > 0 else "%s 물이 있어야 한다" % Items.ko(Bench.BINDS[Tailor.DYES[to]]["name"], "과와")


static func _bottle(i: int) -> String:
	return Bench.BINDS[Tailor.DYES[i]]["cost"].keys()[0]


func changed() -> bool:
	return mop != Tailor.mop(player) or chin != Tailor.beard_step(player) or dye != player.hair_dye


## 고른 대로 정말로 해요. 못 하면 그 까닭
func go() -> String:
	if not changed():
		return ""
	for no: String in [why_mop(mop), why_chin(chin), "" if mop == "" else why_dye(dye)]:
		if no != "":
			return no
	if player.busy_hands():
		return "손이 비어 있어야 한다"
	var p := player
	var to := mop
	var cut := to != Tailor.mop(p)
	var tie: bool = cut and to != "" and Mane.LIST[to]["step"] == 3      # 자르지 않고 묶거나 풀기만
	var shave := chin != Tailor.beard_step(p)
	var beard := CHIN[chin]
	var wash := dye if dye != p.hair_dye and to != "" else 0
	var good := chair or Tailor.mirror(p)
	var secs := (4.0 if tie else (9.0 if cut else 0.0)) + (5.0 if shave else 0.0) + (12.0 if wash > 0 else 0.0)
	p.begin_chore(secs, func() -> void:
		var was := p.hair
		if cut:
			p.mane = to
			if not tie:
				p.hair = minf(p.hair, Mane.LIST[to]["long"]) if to != "" else 0.0
			if to == "":
				p.hair_dye = 0
		if shave:
			p.beard = beard
		if wash > 0 and p.get_item(_bottle(wash)) > 0 and p.get_item("water") > 0:
			p.add_item(_bottle(wash), -1)
			p.add_item("water", -1)
			p.hair_dye = wash
			p.vit.cheer(10.0)
		if was - p.hair > 0.2 or shave:
			p.vit.cheer(12.0 if good else 3.0)
		p.message.emit("머리를 헹궜다. 딴사람 같다" if wash > 0 else ("머리를 매만졌다" if tie and not shave else ("거울 속에 아는 얼굴이 돌아왔다" if good else "손끝으로 더듬어 잘랐다. 삐뚤빼뚤하다"))),
		"splash" if wash > 0 and not cut and not shave else ("rustle" if tie and not shave else "clack"))
	shut()
	return ""


func _process(delta: float) -> void:
	super(delta)
	if open and (player.dead or player.vehicle != null or player.position.distance_to(_start) > 24.0):
		shut()
	if open:
		_glass.queue_redraw()


func clicked(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for h: Array in _hot:
		if h[0].has_point(event.position):
			if h[3] != "":
				Sfx.play("ui", Vector2.INF, -8.0, 0.7)
				player.message.emit(h[3])
			else:
				Sfx.play("ui")
				h[1].call()
			return


# ---------------------------------------------------------------- 그리기

func _mirror() -> void:
	_me.lady = player.lady
	_me.hair = Mane.LIST[mop]["long"] if mop != "" else 0.0
	_me.mane = mop
	_me.beard = CHIN[chin]
	_me.hair_own = player.hair_own
	_me.hair_dye = dye
	_me.cloth = player.cloth
	_me.worn = player.worn.duplicate()
	for slot: String in ["head", "mask", "eyes", "neck", "back"]:      # 머리를 만질 때는 벗어 둬요
		_me.worn.erase(slot)
	_me.equipped = "fists"
	var k := 0.95
	Figure.person(_glass, _me, Vector2(SEEN.size.x * 0.5, 1.93 * Figure.METER * k), k)


func _pick(r: Rect2, on: bool, what: Callable, name: String, no: String) -> void:
	var over := r.has_point(get_local_mouse_position())
	box(r, Color(0.85, 0.72, 0.45, 0.26) if on else Color(1, 1, 1, 0.14 if over and no == "" else 0.05), 5, Color(0.85, 0.75, 0.5, 0.75) if on else LINE)
	_hot.append([r, what, name, no])


func _draw() -> void:
	frame()
	_hot.clear()
	box(SEEN, WALL, 6, LINE)
	var tone := Tailor.COLORS[dye] if dye > 0 else Tailor.NATURAL[clampi(player.hair_own, 0, Tailor.NATURAL.size() - 1)]
	var all: Array = [""] + Mane.LIST.keys()
	for i in all.size():
		var to: String = all[i]
		var r := Rect2(Vector2(LEFT + i % PER * (CELL.x + 4.0), 42.0 + i / PER * (CELL.y + 4.0)), CELL)
		var no := why_mop(to)
		_pick(r, mop == to, func() -> void: mop = to, "민머리" if to == "" else Mane.LIST[to]["name"], no)
		box(r.grow(-2.0), WALL.darkened(0.25), 4)
		Figure.bust(self, r.grow(-2.0), player.lady, to, tone)
		if no != "":
			box(r.grow(-1.0), Color(0.06, 0.065, 0.075, 0.72), 5)
	var y := 42.0 + 3.0 * (CELL.y + 4.0) + 12.0
	if not player.lady or player.beard >= 0.3:
		for i in BEARDS.size():
			var r := Rect2(Vector2(LEFT + i * (CELL.x + 4.0), y), Vector2(CELL.x, 58))
			var no := why_chin(i)
			_pick(r, chin == i, func() -> void: chin = i, BEARDS[i], no)
			box(r.grow(-2.0), WALL.darkened(0.25), 4)
			Figure.bust(self, r.grow(-2.0), player.lady, mop, tone, i, 1.5)
			if no != "":
				box(r.grow(-1.0), Color(0.06, 0.065, 0.075, 0.72), 5)
		y += 70.0
	for i in Tailor.DYES.size():
		var r := Rect2(LEFT + i * 44.0, y, 40, 40)
		var no := why_dye(i)
		var col := Tailor.COLORS[i] if i > 0 else Tailor.NATURAL[clampi(player.hair_own, 0, Tailor.NATURAL.size() - 1)]
		_pick(r, dye == i, func() -> void: dye = i, "타고난 색" if i == 0 else Bench.BINDS[Tailor.DYES[i]]["name"], no)
		draw_circle(r.get_center(), 13.0, col if no == "" else Color(col, 0.3), true, -1.0, true)
	# 마우스를 올린 것의 이름과, 못 하는 까닭
	var mouse := get_local_mouse_position()
	for h: Array in _hot:
		if h[0].has_point(mouse):
			text(Vector2(SEEN.position.x, SEEN.end.y + 26), h[2], 17, INK, HORIZONTAL_ALIGNMENT_CENTER, SEEN.size.x)
			if h[3] != "":
				text(Vector2(LEFT, size.y - 62), h[3], 14, Color("d99a80"))
			break
	if not chair and not Tailor.mirror(player):
		text(Vector2(SEEN.position.x, SEEN.end.y + 50), "비춰 볼 거울이 없다", 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, SEEN.size.x)
	var on := changed()
	var back := Rect2(LEFT, size.y - 52, 110, 40)
	var ok := Rect2(LEFT + 118, size.y - 52, size.x - LEFT - 118 - 14, 40)
	_pick(back, false, as_is, "", "")
	text(back.position + Vector2(0, 26), "지금 그대로", 15, INK if on else DIM, HORIZONTAL_ALIGNMENT_CENTER, back.size.x)
	_pick(ok, on, func() -> void:
		var no := go()
		if no != "":
			player.message.emit(no), "", "")
	text(ok.position + Vector2(0, 26), "이대로 한다", 17, INK if on else DIM, HORIZONTAL_ALIGNMENT_CENTER, ok.size.x)
