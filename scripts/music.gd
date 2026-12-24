class_name Music
extends Node
## 음악: 카세트로 듣는 테이프, 전축으로 듣는 LP, 손으로 켜는 악기.
## 들으면 마음이 나아지지만, 소리가 나는 만큼 좀비도 들어요. 틀어 둔 채 두고 가면 훌륭한 미끼예요.
## 노래는 코드로 지은 짧은 곡들이에요. 처음 들을 때 뒤에서 한 번 만들어 두고 계속 써요.

## 곡: 빠르기(한 박의 초), 화음(근음의 반음 높이와 장·단), 가락(화음 안의 몇 번째 음), 음색
const SONGS := {
	"a": {"name": "막차", "beat": 0.42, "chords": [[0, 0], [7, 0], [9, 1], [5, 0]], "tune": [2, 1, 0, 1, 3, 2, 1, 0], "tone": 0},
	"b": {"name": "빗소리 블루스", "beat": 0.5, "chords": [[4, 1], [9, 1], [4, 1], [11, 1]], "tune": [0, 2, 3, 2, 1, 0, 1, 2], "tone": 1},
	"c": {"name": "여름밤", "beat": 0.33, "chords": [[5, 0], [9, 1], [2, 1], [7, 0]], "tune": [0, 1, 2, 3, 2, 3, 2, 1], "tone": 2},
	"d": {"name": "골목길", "beat": 0.38, "chords": [[2, 1], [7, 0], [0, 0], [9, 1]], "tune": [3, 2, 1, 2, 0, 1, 2, 1], "tone": 0},
}
const RATE := 11025
const HEAR := 330.0               # 좀비가 듣는 거리
const EAR := 700.0                # 내 귀에 들리는 거리
const TAPE_BATTERY := 3600.0

static var _made := {}

var main: Node
var world: WorldMap
var player: Player
var song := ""
var from := ""                    # "tape" 들고 다니는 카세트, "car" 차, "left" 내려놓은 카세트, "lp" 전축
var at := Vector2.ZERO            # 소리가 나는 자리 (들고 있으면 나를 따라와요)
var cell := Vector2i(-1, -1)      # 전축 칸
var power := 0.0
var _out: AudioStreamPlayer
var _job := -1
var _want := ""
var _noise := 0.0


func _ready() -> void:
	_out = AudioStreamPlayer.new()
	add_child(_out)


func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)


static func bake(id: String) -> AudioStreamWAV:
	var s: Dictionary = SONGS[id]
	var beat: float = s["beat"]
	var bars: Array = s["chords"]
	var n := int(bars.size() * 8 * beat * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var kind: int = s["tone"]
	for b in bars.size():
		var root: float = 110.0 * pow(2.0, bars[b][0] / 12.0)
		var third := 3 if bars[b][1] == 1 else 4
		var chord := [0, third, 7, 12]
		var start := b * 8 * beat
		_note(out, start, beat * 7.6, root * 0.5, 0.32, 1)
		_note(out, start + beat * 4.0, beat * 3.6, root * 0.75, 0.22, 1)
		for i in 8:
			_note(out, start + i * beat, beat * 2.4, root * 2.0 * pow(2.0, chord[(i * 2 + b) % 4] / 12.0), 0.1, kind)
			if i % 2 == 0 or (i + b) % 3 == 0:
				_note(out, start + i * beat, beat * 3.0, root * 4.0 * pow(2.0, chord[s["tune"][(i + b * 3) % 8]] / 12.0), 0.15, kind)
	for i in n:
		out[i] = clampf(out[i], -1.0, 1.0)
	return Sfx.pack(out, 0.8, RATE, true)


static func _note(out: PackedFloat32Array, t0: float, dur: float, hz: float, loud: float, tone: int) -> void:
	var a := int(t0 * RATE)
	var n := int(dur * RATE)
	var w := TAU * hz / RATE
	var fall := [3.2, 1.7, 2.4][tone] / RATE as float
	for i in n:
		var j := (a + i) % out.size()
		var env := exp(-i * fall) * minf(1.0, i / 60.0) * minf(1.0, (n - i) / 300.0)
		var s := sin(w * i)
		if tone == 0:
			s += 0.45 * sin(w * 2.0 * i) * exp(-i * fall * 2.0) + 0.2 * sin(w * 3.0 * i) * exp(-i * fall * 4.0)
		elif tone == 2:
			s = s * 0.8 + 0.3 * sin(w * 4.0 * i) * exp(-i * fall * 5.0)
		out[j] += s * env * loud


func start(id: String, how: String) -> void:
	song = id
	from = how
	at = player.position
	_want = id


func stop() -> void:
	song = ""
	from = ""
	cell = Vector2i(-1, -1)
	_out.stop()


func playing() -> bool:
	return song != ""


func _process(delta: float) -> void:
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
	if song == "":
		return
	if from == "tape":
		at = player.position
		if player.stuff.get("boombox", 0) <= 0 or player.dead:
			stop()
			return
	elif from == "car":
		at = player.position
		if player.vehicle == null:
			stop()
			return
	elif from == "lp" and not (world.facilities.has(cell) and world.facilities[cell].get("powered", false)):
		if world.is_loaded(world.sector_key(cell)):
			stop()
			return
	if from in ["tape", "left"]:
		power -= delta * world.rush
		if power <= 0.0:
			var spot := at
			var was := from
			stop()
			Sfx.play("tick", spot)
			if was == "tape":
				player.message.emit("노래가 늘어지더니 멈췄어요. 건전지가 다 됐어요")
			else:
				world.drop_loot(world.cell_of(spot), 0, {"boombox": 1})
			return
	# 소리: 다 만들어졌으면 틀고, 멀면 작게
	if _want != "" and _job < 0:
		if _made.has(_want):
			_out.stream = _made[_want]
			_want = ""
		else:
			var id := _want
			_job = WorkerThreadPool.add_task(func() -> void: _made[id] = bake(id))
	if _want == "" and _out.stream != null:
		if Sfx.muted:
			_out.stop()
		else:
			if not _out.playing:
				_out.play()
			_out.volume_db = lerpf(-11.0, -44.0, clampf(at.distance_to(player.position) / EAR, 0.0, 1.0))
	if at.distance_to(player.position) < EAR * 0.6:
		player.vit.soothe(delta, 1.0 if from != "lp" else 1.5)
	_noise -= delta
	if _noise <= 0.0:
		_noise = 2.0
		world.make_noise(at, HEAR * (0.5 if from == "car" else 1.0))


## 카세트나 차에서 테이프를 골라요
class TapeAsk extends Ask:
	var music: Music

	func _init(m: Music) -> void:
		music = m

	func tapes() -> Array:
		return Music.SONGS.keys().filter(func(id: String) -> bool: return player.stuff.get("tape_" + id, 0) > 0)

	func in_car() -> bool:
		return player.vehicle != null and player.vehicle.stats()["cover"]

	func text() -> String:
		var out: Array[String] = ["차 카세트" if in_car() else "카세트", ""]
		out.append("[ %s ]" % ("♪ " + Music.SONGS[music.song]["name"] if music.playing() and music.from in ["tape", "car"] else "멈춰 있어요"))
		var ids := tapes()
		for i in ids.size():
			out.append("  %d   %s" % [i + 1, Music.SONGS[ids[i]]["name"]])
		if ids.is_empty():
			out.append("넣을 테이프가 없어요")
		if music.playing():
			out.append("  8   끄기")
		if music.from == "tape" and not in_car():
			out.append("  9   틀어 둔 채 내려놓기")
		out.append_array(["", "E: 닫기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var ids := tapes()
		if n >= 1 and n <= ids.size():
			if not in_car():
				if music.power <= 0.0:
					if player.stuff.get("battery", 0) <= 0:
						return "건전지가 있어야 돌아가요"
					player.add_item("battery", -1)
					music.power = Music.TAPE_BATTERY
			elif player.vehicle.fuel <= 0.0:
				return "차에 힘이 없어요"
			Sfx.play("tick", player.position)
			music.start(ids[n - 1], "car" if in_car() else "tape")
		elif n == 8 and music.playing():
			music.stop()
		elif n == 9 and music.from == "tape" and not in_car():
			music.from = "left"
			music.at = player.position
			player.add_item("boombox", -1)
			done = true
			return "노래가 나오는 채로 내려놓았어요"
		return ""

	func alive() -> bool:
		return player.stuff.get("boombox", 0) > 0 or in_car()


## 전축: 전기가 있어야 돌아가요
class RecordAsk extends Ask:
	var music: Music
	var cell: Vector2i

	func _init(m: Music, c: Vector2i) -> void:
		music = m
		cell = c

	func records() -> Array:
		return Music.SONGS.keys().filter(func(id: String) -> bool: return player.stuff.get("lp_" + id, 0) > 0 or world.facilities.get(cell, {}).get("items", {}).has(id))

	func text() -> String:
		var f: Dictionary = world.facilities.get(cell, {})
		var out: Array[String] = ["전축", ""]
		if not f.get("powered", false):
			out.append("[ 전기가 안 들어와요 ]")
		else:
			out.append("[ %s ]" % ("♪ " + Music.SONGS[music.song]["name"] if music.playing() and music.cell == cell else "바늘이 쉬고 있어요"))
		var ids := records()
		for i in ids.size():
			out.append("  %d   %s" % [i + 1, Music.SONGS[ids[i]]["name"]])
		if ids.is_empty():
			out.append("걸 음반이 없어요")
		if music.playing() and music.cell == cell:
			out.append("  8   바늘 들기")
		out.append_array(["", "E: 물러서기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var ids := records()
		if n >= 1 and n <= ids.size():
			if not world.facilities[cell].get("powered", false):
				return "전기가 있어야 해요"
			# 음반은 전축 옆에 꽂아 둬요.
			if player.stuff.get("lp_" + ids[n - 1], 0) > 0:
				player.add_item("lp_" + ids[n - 1], -1)
				world.facilities[cell]["items"][ids[n - 1]] = 1
				world.touch(cell)
			music.start(ids[n - 1], "lp")
			music.at = world.center_of(cell)
			music.cell = cell
		elif n == 8 and music.cell == cell:
			music.stop()
		return ""

	func alive() -> bool:
		return player.near_kind == "J" and player.near_cell == cell


## 악기를 손에 들고 켜요. 서툴러도 마음은 풀려요
func strum(id: String) -> String:
	if player.vit.hands_lost() > 0:
		return "한 손으로는 켤 수 없어요"
	var tune := func(again: Callable) -> void:
		var loud := 300.0 if id == "guitar" else 190.0
		player.begin_chore(4.0, func() -> void:
			player.vit.soothe(26.0, 2.2)
			player.vit.skill += 1
			player.habits.add("play")
			again.call(again), "strum" if id == "guitar" else "harmonica")
		world.make_noise(player.position, loud)
	tune.call(tune)
	return "기타 줄을 튕겨요. 움직이면 멈춰요" if id == "guitar" else "하모니카를 불어요. 움직이면 멈춰요"


func to_save() -> Dictionary:
	return {"power": power, "left": [at.x, at.y] if from == "left" else []}


func from_save(d: Dictionary) -> void:
	stop()
	power = float(d.get("power", 0.0))
	var l: Array = d.get("left", [])
	if l.size() == 2:
		world.drop_loot(world.cell_of(Vector2(float(l[0]), float(l[1]))), 0, {"boombox": 1})
