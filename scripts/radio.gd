class_name Radio
extends Node
## 휴대용 라디오. 건전지로 돌아가고, 다이얼을 돌리면 아직 남은 방송이 잡혀요.
## 방송은 진짜 정보예요: 내일 날씨, 오늘 떨어질 보급품, 지나가는 큰 무리, 도와 달라는 사람. 하지만 말한 사람이 진짜인지는 몰라요.
## 켜 두면 소리가 나서 가까운 좀비가 들어요. 날이 갈수록 방송국은 하나씩 조용해져요.

## 방송국: [주파수, 이름, 이날부터 조용해짐 (0 = 계속)]
const DIAL := [["88.1", "재난 방송", 0], ["94.3", "막차 라디오", 45], ["97.7", "동네 방송", 0], ["101.7", "군 통신", 60], ["107.9", "숫자 방송", 0], ["121.5", "조난 주파수", 0]]
const BATTERY := 5400.0           # 건전지 하나로 듣는 시간(초)
const NOISE := 95.0
const LINE := 8.5                 # 한 마디에서 다음 마디까지

## 막차 라디오 진행자의 이야기. 날마다 한 마디씩
const TALE: Array[String] = [
	"여기는 막차 라디오예요. 듣는 사람이 있을지 모르겠지만, 저는 아직 여기 있어요.",
	"방송국 옥상에 물통을 올려 뒀어요. 비가 오면 그걸로 하루를 살아요.",
	"어제 계단을 누가 두드렸어요. 세 번. 좀비는 세 번만 두드리지 않잖아요. 그래도 안 열었어요.",
	"신청곡 받아요. 농담이에요. 전화는 진작 끊겼죠.",
	"막차를 놓친 날 기억나세요? 저는 그날 놓쳐서 여기 남았어요. 그 버스는 다리 위에 아직 서 있어요.",
	"오늘은 옥상에서 불빛을 하나 봤어요. 여러분 가운데 한 명이었으면 좋겠어요.",
	"통조림이 여섯 개 남았어요. 하나를 이틀에 나눠 먹으면 열이틀이네요.",
	"기침이 나요. 물린 건 아니에요. 정말이에요.",
	"물린 데를 자르고 산 사람 이야기를 들었어요. 빨라야 한대요. 저라면 못 했을 거예요.",
	"누가 문 앞에 물 두 병을 두고 갔어요. 고마워요. 누구였는지 몰라도요.",
	"발전기가 오래 못 갈 것 같아요. 끊기면 그냥 기름이 떨어진 거예요. 걱정하지 마세요.",
	"오늘은 아무 말도 안 하고 음악만 틀고 싶은데, 음반이 세 장뿐이에요.",
]
const HINTS: Array[String] = [
	"빗물과 강물은 꼭 끓여 드세요. 배탈로 쓰러진 사람을 셋이나 봤어요.",
	"좀비는 소리를 따라가요. 자명종 하나가 총 한 자루보다 나을 때가 있어요.",
	"생고기는 하루면 상해요. 말리거나 연기를 쐬세요.",
	"혼자 오래 있으면 마음부터 무너져요. 누구든 곁에 두세요.",
	"가게 문을 따기 전에 경보기부터 떠올리세요.",
	"다친 데는 그날 안에 소독하세요. 붓고 뜨거워지면 늦어요.",
]
const OFFICIAL: Array[String] = [
	"이 방송은 자동으로 되풀이됩니다. 실내에 머무르십시오.",
	"물린 사람과 접촉하지 마십시오. 물린 곳이 팔다리라면 즉시 절단하십시오.",
	"상수도 공급은 중단되었습니다. 남은 물은 아껴 쓰십시오.",
	"불빛과 소리는 감염자를 부릅니다. 밤에는 불을 끄십시오.",
]
## 요새들이 돌아가며 내보내는 방송. %s = 어디인지. 무너진 곳은 마지막 날의 녹음이 그대로 되풀이돼요 (가 봐야 알아요)
const LOCAL := {
	"apt": ["아파트 주민회에서 알립니다. 오늘로 %d일째예요. %s, 아직 사람 살아요. 물건 바꾸러 오실 분은 해 있을 때 오세요.", "주민회 방송이에요. %d일째. %s 골목 어귀에 상자를 내놨어요. 말보다 물건으로 인사해 주세요."],
	"clinic": ["야전 진료소입니다. %d일째 문 열고 있습니다. %s. 다친 분은 데려오세요. 붕대와 소독약이 모자랍니다.", "진료소예요. %d일째. %s. 열이 나면 숨기지 말고 문밖에서 말해 주세요."],
	"farm": ["농장 공동체입니다. %d일째 되는 아침이에요. %s, 감자가 났어요. 연장하고 바꿉시다.", "여기는 농장이에요. %d일째. %s. 씨앗 가진 분 찾습니다. 밥은 드려요."],
	"faith": ["기도합시다. %d일째 아침입니다. %s, 문은 두드리는 이에게 열립니다.", "%d일째 밤을 넘겼습니다. %s. 떠난 이들의 이름을 읽겠습니다. …"],
}
const CRIES: Array[String] = ["…들려요? …%s…건물 안에… 창문을 두드릴게요. 세 번씩…", "…%s… 문 앞에 …네 마리… 못 나가… 물이…", "…누구든… %s… 불은 못 켜요… 두드리는 소리를 …"]
const ARMY: Array[String] = [
	"…여기는 …둘, 응답 바람. …교량은 이미 …반복한다, 교량은 …",
	"…연료 …사십 분. …착륙 불가. …",
	"…민간인 식별 …안 함. …움직이는 것은 전부 …",
	"…본부 응답 없음. …사흘째 응답 없음…",
]

var main: Node
var world: WorldMap
var player: Player
var events: WorldEvents
var on := false
var dial := 0
var power := 0.0
var last := ""                    # 지금 들리는 말
var _next := 0.0
var _turn := 0
var eaves: Eaves = null           # 무전 대역 (eaves.gd)
var short := false                # 무전 대역을 듣고 있는지
var slot := 0
var scan := false                 # 천천히 훑는 중
var _swept := 0


func _process(delta: float) -> void:
	if not on:
		return
	if player.stuff.get("radio", 0) <= 0 or player.dead:
		on = false
		return
	power -= delta * world.rush
	if power <= 0.0:
		on = false
		power = 0.0
		Sfx.play("tick", player.position)
		player.message.emit("라디오가 스르르 꺼졌다. 건전지가 다 됐다")
		return
	_next -= delta
	if _next <= 0.0:
		if short:
			_listen_in()
			return
		_next = LINE
		say()


## 무전 대역: 훑는 중이면 한 칸씩 넘어가다가 누가 말하고 있으면 멈춰요
func _listen_in() -> void:
	if scan:
		_next = 0.4
		slot = posmod(slot + 1, Eaves.SLOTS)
		_swept += 1
		if not eaves.on_air(slot).is_empty():
			scan = false
			_next = 0.1
		elif _swept >= Eaves.SLOTS:
			scan = false
			last = "지금은 아무도 말을 안 한다"
			return
		last = "지지직…"
		if _swept % 3 == 0:
			Sfx.play("squelch", player.position, -20.0)
		return
	_next = Eaves.LINE
	world.make_noise(player.position, NOISE)
	var said := eaves.hear(slot)
	if said == "":
		_next = 2.0
		last = "지지직…"
		# 바로 옆 주파수의 말이 새어 들어와요
		for by: int in [-1, 1]:
			var beside := eaves.on_air(posmod(slot + by, Eaves.SLOTS))
			if not beside.is_empty():
				last = garble(beside["line"][0], 0.75)
				Sfx.play("squelch", player.position, -14.0)
		return
	last = said.strip_edges()
	if not main.ask is RadioAsk:
		player.message.emit("무전: " + last)


## 다음 한 마디
func say() -> void:
	var all := lines(dial)
	Sfx.play("static", player.position, -14.0)
	if not all.is_empty() and dial != 4:
		Sfx.play("chatter", player.position, -12.0, 1.0, dial)
	world.make_noise(player.position, NOISE)
	if all.is_empty():
		last = "지지직…"
		return
	var it: Array = all[_turn % all.size()]
	_turn += 1
	if it.size() > 1:
		it[1]["known"] = true
	last = garble(it[0], 0.4 * world.rain * float(not world.snowing()) + (0.12 if dial == 3 else 0.0))
	# 창을 닫아 두면 귀에 들어오는 말만 가끔 떠요.
	if not main.ask is RadioAsk and (it.size() > 1 or _turn % 3 == 0):
		player.message.emit("라디오: " + last)


## 비바람에는 말이 군데군데 끊겨요
static func garble(text: String, k: float) -> String:
	if k <= 0.02:
		return text
	var words := Lang.t(text).split(" ")      # 끊긴 말은 옮길 수 없으니 먼저 옮겨요
	var out: Array[String] = []
	for w in words:
		if randf() < k:
			if out.is_empty() or out[-1] != "…":
				out.append("…")
		else:
			out.append(w)
	return " ".join(out)


## 이 주파수에서 돌아가며 나오는 말: [글, (알려 주는 일)]
func lines(at: int) -> Array:
	var day: int = Era.late(main.cycle.day)
	var gone: int = DIAL[at][2]
	if gone > 0 and day >= gone:
		return []
	var out := []
	match at:
		0:
			out.append([OFFICIAL[day % OFFICIAL.size()]])
			out.append(["기상 정보입니다. " + forecast(day, world.seed)])
			out.append(["내일은 " + forecast(day + 1, world.seed)])
			for e: Dictionary in events.live:
				if e["step"] > 1:
					continue
				var where := place(e)
				var hour := hour_text(e["at"])
				match e["kind"]:
					"drop": out.append(["구호물자를 알립니다. %s, %s에 물자를 떨어뜨릴 예정입니다." % [hour, where], e])
					"horde": out.append(["경고합니다. %s 큰 무리가 이 일대를 지나갈 것으로 보입니다. 밖에 나가지 마십시오." % hour, e])
					"rescue": out.append(["구조 방송입니다. %s, %s에 구조 헬기가 도착합니다. 눈에 띄는 곳에서 기다리십시오." % [hour, where], e])
			if day + 1 == WorldEvents.rescue_day(world.seed):
				out.append(["구조 방송입니다. 내일 오전, 이 지역에 구조 헬기를 보냅니다. 내일 다시 이 주파수를 들으십시오."])
		1:
			out.append([TALE[(day - 1) % TALE.size()]])
			out.append([HINTS[(day * 5 + 1) % HINTS.size()]])
			if main.base_wealth() >= 260:
				out.append(["요즘 물건을 꽤 쌓아 둔 사람이 있다는 소문이 돌아요. 소문은 약탈자도 들어요. 문단속하세요."])
			for t: Trader in main.traders.values().slice(0, 2):
				out.append(["%s 쪽 사람들은 아직 문을 열어요. 빈손으로 가지는 마세요." % t.place_name])
			for e: Dictionary in events.live:
				if e["kind"] == "camp" and e["step"] >= 2:
					out.append(["%s 쪽에서 연기를 봤다는 사람이 있어요. 좋은 사람들인지는 모르겠네요." % place(e), e])
				elif e["kind"] == "crash" and e["step"] >= 2:
					out.append(["헬기가 떨어졌어요. %s 근처예요. 살아남은 사람이 있을까요?" % place(e), e])
		2:
			out.append_array(_local())
		3:
			out.append([ARMY[day % ARMY.size()]])
			for e: Dictionary in events.live:
				if e["step"] > 1:
					continue
				match e["kind"]:
					"gunship": out.append(["…건십 하나, %s …구역 정리 …움직이는 것은 전부 …" % hour_text(e["at"])])
					"heli": out.append(["…정찰 …%s 통과 예정 …" % hour_text(e["at"])])
					"drop": out.append(["…투하 …%s …%s …" % [hour_text(e["at"]), place(e)], e])
		4:
			if world.darkness > 0.5:
				var r := RandomNumberGenerator.new()
				r.seed = hash([day, _turn / 2, world.seed])
				out.append(["%d …%d …%d …%d …" % [r.randi_range(0, 9), r.randi_range(0, 9), r.randi_range(0, 9), r.randi_range(0, 9)]])
		5:
			var here := world.sector_key(world.cell_of(player.position))
			for key: Vector2i in main.people.calls(here):
				out.append([CRIES[absi(hash(key)) % 3] % world.plan.place_name(key), main.people.heard_of(key)])
			var home: String = main.story.call_out()
			if home != "":
				out.append([home])
			var bees: String = main.refuge.call_out()
			if bees != "":
				out.append([bees])
			for e: Dictionary in events.live:
				if e["kind"] == "call" and world.now >= e["at"]:
					var who := int(e["roll"] * 1000.0)
					out.append([["제발… 누구 없어요? %s에 숨어 있어요. 물이 다 떨어졌어요." % place(e),
						"들리는 분 있으면 와 주세요. %s이에요. 다리를 다쳐서 못 움직여요." % place(e),
						"여기 %s인데요, 먹을 것도 약도 많아요. 사람만 오면 돼요. 어서 오세요." % place(e)][2 if e["roll"] < 0.2 else who % 2], e])
	return out


## 가까운 요새들의 방송과 소식. 군인들은 여기 안 나와요
func _local() -> Array:
	var out: Array = main.choices.air()
	var forts: Forts = main.forts
	var here := world.sector_key(world.cell_of(player.position))
	var near: Array = forts.all_keys().filter(func(k: Vector2i) -> bool: return Traces._cheb(k, here) <= 16 and LOCAL.has(forts.plan_of(k)["kind"]))
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - here).length_squared() < (b - here).length_squared())
	var voice := ""
	for key: Vector2i in near.slice(0, 4):
		var f := forts.of(key)
		var alive := forts.alive(key)
		var day: int = main.cycle.day if alive else maxi(1, int(f["fallen"]) - 1)
		var all: Array = LOCAL[forts.plan_of(key)["kind"]]
		out.append([all[(day + absi(hash(key))) % all.size()] % [day, town(key)], f])
		if alive and voice == "":
			voice = forts.title(key)
	if voice != "":
		for n: Array in forts.news:
			if not near.has(n[2]):
				continue
			if n[1] == "grow":
				out.append(["%s입니다. %s 쪽에 사람이 늘었답니다. 반가운 소식은 오랜만이네요." % [voice, forts.title(n[2])]])
			elif n[1] == "smoke":
				if forts.alive(n[2]) and not forts.smoking(n[2]):
					out.append(["%s입니다. %s, 담 밑의 연기가 끊겼답니다. 밤마다 긁는 소리가 난대요. 근처에 계신 분들은 조심하세요." % [voice, forts.title(n[2])]])
			elif main.cycle.day - int(n[0]) >= 2:
				out.append(["%s입니다. %s, 불러도 대답이 없어요. 방송은 나오는데… 누가 가서 봐 주실래요?" % [voice, forts.title(n[2])]])
	return out


## 어느 도시인지 ("애쉬포드 북쪽")
func town(key: Vector2i) -> String:
	var t: Dictionary = world.plan.town_at(key)
	if t.is_empty():
		return "마을 바깥"
	var v := Vector2(key.x - int(t["x"]), key.y - int(t["y"]))
	if v.length() < 1.5:
		return "%s 한가운데" % t["name"]
	return "%s %s" % [t["name"], main.forts.bearing(Vector2.ZERO, v).split("으로")[0]]


func place(e: Dictionary) -> String:
	var name := world.place_name(WorldEvents.spot(e))
	return name if name != "" else "마을 바깥"


## 방송에서 말하는 때 ("오늘 오후 3시쯤")
func hour_text(at: float) -> String:
	var day := int(at / 7200.0) + 1
	var into := fmod(at, 7200.0)
	var h := 6.0 + into / 3600.0 * 14.0 if into < 3600.0 else 20.0 + (into - 3600.0) / 3600.0 * 10.0
	var when: String = "오늘" if day == main.cycle.day else "내일"
	h = fmod(h, 24.0)
	return "%s %s %d시쯤" % [when, "새벽" if h < 6.0 else ("오전" if h < 12.0 else ("오후" if h < 18.0 else "저녁" if h < 21.0 else "밤")), int(h) if h < 13.0 else int(h) - 12]


## 그날의 날씨를 말로
static func forecast(day: int, salt: int) -> String:
	var spell := Weather.spell_of(day, salt)
	match spell:
		"heat": return "폭염이 이어지겠습니다. 물을 자주 드시고 그늘에 머무르십시오."
		"cold": return "강한 한파가 찾아옵니다. 젖은 옷은 위험합니다."
		"typhoon": return "태풍이 지나갑니다. 저녁부터 낮은 길이 물에 잠기겠습니다. 가까운 지하철역은 차수문이 닫혀 있어 안전합니다."
		"blizzard": return "눈보라가 몰려옵니다. 한 치 앞이 안 보이겠습니다. 바람이 닿지 않는 지하에 머무르십시오."
		"dust": return "짙은 먼지바람이 불겠습니다. 입과 코를 가리십시오."
	if Weather.flood_at((day - 1) * 7200.0 + 1200.0, salt) > 0.35:
		return "물에 잠긴 길이 아직 많습니다. 차를 몰고 들어가지 마십시오."
	if Weather.drift_at((day - 1) * 7200.0 + 1200.0, salt) > 0.5:
		return "쌓인 눈에 문이 막힌 집이 많습니다. 눈 밑을 조심하십시오."
	var from := (day - 1) * 7200.0
	var wet := 0
	for i in 24:
		wet += int(Weather.rain_at(from + i * 300.0, salt) > 0.1)
	var what := "눈" if DayCycle.season_of(day) == 3 else "비"
	var fog := DayCycle.fog_of(day) > 0.5
	if wet == 0:
		return "맑겠습니다." if not fog else "비 소식은 없지만 안개가 짙겠습니다."
	return "한때 %s 오겠습니다." % Items.ko(what, "이가") if wet < 9 else "온종일 %s 오락가락하겠습니다." % Items.ko(what, "이가")


func flip() -> String:
	if on:
		on = false
		Sfx.play("tick", player.position)
		return "라디오를 껐다"
	if power <= 0.0:
		if player.stuff.get("battery", 0) <= 0:
			return "건전지가 없어서 안 켜진다"
		player.add_item("battery", -1)
		power = BATTERY
	on = true
	_next = 0.6
	last = "지지직…"
	Sfx.play("tick", player.position)
	return ""


class RadioAsk extends Ask:
	var radio: Radio

	func _init(r: Radio) -> void:
		radio = r

	func text() -> String:
		var out: Array[String] = ["라디오", ""]
		if radio.on:
			out.append("◀      %s MHz      ▶" % (radio.eaves.mhz(radio.slot) if radio.short else Radio.DIAL[radio.dial][0]))
			out.append("[ %s ]" % (radio.last if radio.last != "" else "지지직…"))
			if radio.power < 900.0:
				out.append("소리가 점점 작아진다")
		else:
			out.append("[ 꺼져 있다 ]")
		out.append_array(["", "  1   %s" % ("끄기" if radio.on else "켜기")])
		if radio.on:
			out.append("  2   %s" % ("방송 듣기" if radio.short else "무전 엿듣기"))
			if radio.short:
				out.append("  3   %s" % ("그만 훑기" if radio.scan else "천천히 훑기"))
				var kept := radio.eaves.notes.values()
				if not kept.is_empty():
					out.append_array(["", "손등에 적어 둔 숫자"])
				for i in kept.size():
					out.append("  %d   %s   %s" % [i + 4, radio.eaves.mhz(kept[i]["slot"]), kept[i]["name"]])
		out.append_array(["", "E: 주머니에 넣기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		if n == 1:
			return radio.flip()
		if not radio.on:
			return ""
		if n == 2:
			radio.short = not radio.short
			radio.scan = false
			_hiss()
		elif n == 3 and radio.short:
			radio.scan = not radio.scan
			radio._swept = 0
			radio._next = 0.3
		elif n >= 4 and radio.short and n - 4 < radio.eaves.notes.size():
			radio.slot = radio.eaves.notes.values()[n - 4]["slot"]
			radio.scan = false
			_hiss()
		return ""

	func _hiss() -> void:
		radio.last = "지지직…"
		radio._next = 0.8
		Sfx.play("static", player.position, -10.0, 1.2)

	func turned(way: int) -> void:
		if not radio.on:
			return
		if radio.short:
			radio.slot = posmod(radio.slot + way, Eaves.SLOTS)
			radio.scan = false
		else:
			radio.dial = posmod(radio.dial + way, Radio.DIAL.size())
			radio._turn = 0
		_hiss()

	func alive() -> bool:
		return player.stuff.get("radio", 0) > 0


func to_save() -> Dictionary:
	return {"on": on, "dial": dial, "power": power, "short": short, "slot": slot, "eaves": eaves.to_save()}


func from_save(d: Dictionary) -> void:
	on = bool(d.get("on", false))
	dial = clampi(int(d.get("dial", 0)), 0, DIAL.size() - 1)
	power = float(d.get("power", 0.0))
	short = bool(d.get("short", false))
	slot = clampi(int(d.get("slot", 0)), 0, Eaves.SLOTS - 1)
	scan = false
	eaves.from_save(d.get("eaves", {}))
	last = ""
