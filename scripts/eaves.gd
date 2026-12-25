class_name Eaves
extends Node
## 엿듣기: 라디오의 무전 대역. 요새, 군부대, 약탈자 소굴, 길 위의 두 사람이 저마다 제 주파수로 이야기해요.
## 나에게 하는 말이 아니라서 다 진짜예요: 몇 명 남았는지, 무엇이 모자란지, 나를 어떻게 생각하는지, 오늘 어디를 털지.
## 손에 드는 무전기라 멀리 못 가요. 높은 데 올라가면 더 멀리 들리고, 멀거나 비가 오면 말이 끊겨요. 끊긴 말은 못 알아들은 거예요.
## 늘 떠들지는 않아요. 천천히 훑다가 걸리면 멈추고, 한 번 잡은 주파수는 적어 둬요.

const LOW := 144.0                # MHz
const STEP := 0.25
const SLOTS := 48
const REACH := 8                  # 땅에서 들리는 거리 (구역)
const ROUND := 260.0              # 한 무리가 다시 입을 여는 간격 (초)
const LINE := 6.0                 # 한 마디

var main: Node
var world: WorldMap
var player: Player
var radio: Radio
var notes := {}                   # 적어 둔 주파수: "x,y" → {"slot", "name"}
var used := {}                    # 이미 지도에 적은 이야기 → 그날
var dens := {}                    # 엿들어서 알게 된 소굴 → true


func mhz(slot: int) -> String:
	return "%.2f" % (LOW + slot * STEP)


## 지금 있는 데서 들리는 거리. 높을수록 멀리까지 와요
func reach() -> int:
	var up := maxi(player.level * 3, world.floors.now * 2 if world.floors.now > 0 else 0)
	return REACH + mini(up, 14) + (2 if world.darkness > 0.6 else 0)


## 닿는 거리에 있는 무리들 [{"key", "kind", "slot", "far"}], 가까운 것부터
func groups() -> Array:
	var out := []
	if world.plan == null or not Era.traced():
		return out
	var here := world.sector_key(world.cell_of(player.position))
	var most := reach()
	for key: Vector2i in world.plan.sites:
		if key.y < 0:
			continue                  # 땅속까지는 전파가 안 닿아요
		var far := Traces._cheb(key, here)
		if far > most:
			continue
		if main.people.is_lair(key):
			if int(main.people.of(key)["cleared"]) == 0 and int(main.people.of(key)["left"]) > 1:
				out.append({"key": key, "kind": "lair", "far": far})
		elif String(world.plan.sites[key]).begins_with("fort_") and main.forts.alive(key):
			out.append({"key": key, "kind": main.forts.plan_of(key)["kind"], "far": far})
	# 길 위의 두 사람: 여덟 구역마다 한 쌍. 며칠 지나면 다른 사람들이에요
	var day: int = main.cycle.day
	for y in range(floori((here.y - most) / 8.0), floori((here.y + most) / 8.0) + 1):
		for x in range(floori((here.x - most) / 8.0), floori((here.x + most) / 8.0) + 1):
			var h := absi(hash([x, y, day / 3, world.seed, "pair"]))
			var key := Vector2i(x * 8 + h % 8, y * 8 + h / 8 % 8)
			if h / 64 % 5 < 2 and world.plan.has(key) and world.plan.kind_at(key) != Region.WILD and Traces._cheb(key, here) <= most and not world.plan.sites.has(key) and world.plan.ash_at(key) == 0:
				out.append({"key": key, "kind": "pair", "far": Traces._cheb(key, here)})
	for g: Dictionary in out:
		g["slot"] = absi(hash([g["key"].x, g["key"].y, world.seed, "freq"])) % SLOTS
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["far"] < b["far"])
	return out


## 이 무리가 지금 하고 있는 이야기에서 [몇 번째 이야기인지, 몇 번째 마디인지]
func _when(key: Vector2i) -> Array:
	var t := world.now + float(absi(hash([key.x, key.y, "talk"])) % int(ROUND))
	return [int(t / ROUND), int(fmod(t, ROUND) / LINE)]


## 이 주파수에서 지금 들리는 것: {"group", "line": [글, 알게 되는 것], "k": 끊기는 정도} 또는 빈 Dictionary
func on_air(slot: int) -> Dictionary:
	for g: Dictionary in groups():
		if g["slot"] != slot:
			continue
		var at := _when(g["key"])
		var all := talk(g, at[0])
		if at[1] < all.size():
			var wet: float = 0.3 * world.rain * float(not world.snowing())
			return {"group": g, "line": all[at[1]], "k": clampf(pow(float(g["far"]) / (reach() + 1.0), 2.0) * 0.6 + wet, 0.0, 0.8)}
	return {}


## 한 마디를 들어요. 군데군데 끊긴 말에서는 알아낼 수 없어요
func hear(slot: int) -> String:
	var got := on_air(slot)
	if got.is_empty():
		return ""
	var g: Dictionary = got["group"]
	var line: Array = got["line"]
	var said := Radio.garble(line[0], got["k"])
	var id := "%d,%d" % [g["key"].x, g["key"].y]
	if not notes.has(id):
		notes[id] = {"slot": slot, "name": "모르는 목소리"}
		if notes.size() > 6:
			notes.erase(notes.keys()[0])
	if line.size() > 1 and said.count("…") - String(line[0]).count("…") <= 1:
		_learn(g, line[1])
	Sfx.play("chatter", player.position, -9.0, 1.0, absi(hash([id, line[0].begins_with("  ")])))
	return said


## 들은 것을 수첩과 지도에 적어요
func _learn(g: Dictionary, what: Dictionary) -> void:
	var id := "%d,%d" % [g["key"].x, g["key"].y]
	if what.has("name") and notes.has(id):
		notes[id]["name"] = what["name"]
	if what.has("den"):
		dens[what["den"]] = true
	if what.has("fort"):
		main.forts.of(what["fort"])["known"] = true
	if what.has("warn"):
		main.choices.learn_warn()
	if what.has("event"):
		what["event"]["known"] = true
	if what.has("trapped"):
		main.people.heard_of(what["trapped"])["known"] = true
	if what.has("tip") and not used.has(what["tip"]):
		used[what["tip"]] = main.cycle.day
		main.people.tips.append({"x": what["at"].x, "y": what["at"].y, "good": what["good"], "day": main.cycle.day, "done": false, "note": what["note"]})


# ---------------------------------------------------------------- 하는 말

## 이야기 하나: [[글, 알게 되는 것], ...]. 들여쓴 줄은 상대방의 목소리예요
func talk(g: Dictionary, turn: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([g["key"].x, g["key"].y, turn, world.seed])
	if g["kind"] == "lair":
		return _lair_talk(g["key"], r)
	if g["kind"] == "pair":
		return _pair_talk(g["key"], r)
	return _fort_talk(g["key"], g["kind"], r)


func _lair_talk(key: Vector2i, r: RandomNumberGenerator) -> Array:
	var tonight: Array = main.choices.overheard(key)
	if not tonight.is_empty():
		return tonight
	var l: Dictionary = main.people.of(key)
	var where: String = radio.town(key)
	var me := {"name": "소굴", "den": key}
	var out := []
	# 오늘 내 거점을 털 생각이면, 가장 가까운 소굴이 그 이야기를 해요
	var plan: Dictionary = main.raid_plan()
	if not plan.is_empty() and main.people._lair_near(plan["key"], 14) == key:
		return [["다들 일어나. 오늘 일 있다."], ["  어디요?"], ["%s에 물건 쌓아 놓고 사는 놈. 고철이 산더미래." % radio.town(plan["key"]), {"name": "소굴"}], ["  총은 있대요?"],
			["몰라. 그러니까 %d명이 가지." % plan["count"]], ["  언제요?"], ["%s. 해 있을 때 끝내." % radio.hour_text(plan["at"]).trim_prefix("오늘 "), {"den": key}], ["  …그 집 문은 튼튼해요?"], ["튼튼하면 두드려야지. 채널 비워."]]
	out.append_array([[["야, 들려?"], ["  들려요. 지직거려요."]], [["교대. 누구 자는 놈 없지?"], ["  없어요. 추워서 못 자요."]]][r.randi() % 2])
	var parts := [
		[["너희 지금 어디야?"], ["  어디긴요, %s이죠. 드럼통에 불 피워 놨어요." % where, me], ["불빛 줄여. 멀리서도 보여."]],
		[["몇 명 남았어?"], ["  저까지 %d명이요." % int(l["left"]), {"name": "소굴"}], ["…둘은?"], ["  묻지 마세요."]],
	]
	if not l["held"].is_empty():
		parts.append([["철창에 있는 %s 말이야. 물은 줬어?" % l["held"][0], me], ["  어제 줬잖아요."], ["죽으면 아무도 안 데려가. 오늘도 줘."]])
	if not l["stash"].is_empty():
		parts.append([["저번에 그 집에서 가져온 거, 그대로 있지?", me], ["  그대로예요. 세어 놨어요."], ["손대는 놈은 문밖에서 자는 거야."]])
	var id := "ambush %d,%d %d" % [key.x, key.y, main.cycle.day / 2]
	if r.randf() < 0.55:
		var at := _spot(key, id)
		if at.is_finite():
			parts.append([["%s에 수레 세워 놓은 거, 아직 있어?" % _place(at)], ["  있어요. 셋이 숨어 있어요.", {"tip": id, "at": at, "good": false, "note": "매복한다던 곳", "name": "소굴"}], ["먹을 거 보이게 놔. 그래야 멈춰."]])
	return _pick(out, parts, r, 2) + [["말 많다. 끊어."]]


func _pair_talk(key: Vector2i, r: RandomNumberGenerator) -> Array:
	var two := RandomNumberGenerator.new()
	two.seed = hash([key.x, key.y, main.cycle.day / 3, "names"])
	var a := Traces.someone(two)
	var b := Traces.someone(two)
	while b == a:
		b = Traces.someone(two)
	var me := {"name": "%s, %s" % [a, b]}
	var out := [["%s, 나 %s. 살아 있어?" % [b, a], me], ["  …살아 있어. 목소리 낮춰."]]
	var parts := [
		[["오늘 뭐 먹었어?"], ["  라면 반 개. 나머지 반은 내일."], ["난 어제 먹은 걸로 버텨."]],
		[["그날 막차에서 내리지 말 걸 그랬어."], ["  내렸으니까 살았지."], ["…그런가."]],
		[["밤마다 누가 이 채널을 듣는 것 같아."], ["  듣기만 하는 사람은 안 무서워."], ["…듣고 있으면, 우리 좀 내버려 둬요."]],
	]
	var id := "cache %d,%d %d" % [key.x, key.y, main.cycle.day / 3]
	var at := _spot(key, id)
	if at.is_finite():
		parts.append([["짐은 %s에 뒀어. 수레 밑이야." % _place(at), {"tip": id, "at": at, "good": true, "note": "짐을 숨겼다던 곳"}], ["  나 못 가. 다리가 이래서."], ["그럼 먼저 찾는 사람이 임자지."], ["  …농담이라도 그러지 마."]])
		parts.append(parts[-1])      # 이 이야기를 자주 해요
	var stuck: Array = main.people.calls(key)
	if not stuck.is_empty():
		parts.append([["%s 창문에서 두드리는 소리 들었어. 세 번씩." % world.plan.place_name(stuck[0]), {"trapped": stuck[0]}], ["  좀비는 세 번 안 두드려."], ["알아. 근데 문 앞에 너무 많아서… 그냥 왔어."]])
	return _pick(out, parts, r, 2) + [["건전지 아껴. 끊을게."], ["  응. 내일도 불러 줘."]]


func _fort_talk(key: Vector2i, kind: String, r: RandomNumberGenerator) -> Array:
	var forts: Forts = main.forts
	var f := forts.of(key)
	var troop := kind in ["army", "post"]
	var me := {"name": forts.title(key), "fort": key}
	var where: String = radio.town(key)
	var out: Array = [["초소 하나, 이상 무."], ["  초소 둘, 이상 무. 여기는 %s, %s." % [where, forts.title(key)], me]] if troop else [["정문, 들려요?"], ["  들려요. %s %s, 아직 멀쩡해요." % [where, forts.title(key)], me]]
	var parts := []
	var wish: Dictionary = f["wish"]
	if not wish.is_empty() and not wish.get("done", false):
		var thing := Gear.label(wish["item"])
		parts.append([["%s %d개면 됩니다. 어디서 못 구합니까." % [thing, wish["n"]], {"fort": key}], ["  밖에 나갈 인원이 없습니다."]] if troop else [["%s 딱 %d개만 있으면 며칠은 더 버티는데." % [thing, wish["n"]], {"fort": key}], ["  그걸 누가 들고 오겠어요."]])
	if f["power"] < 32.0:
		parts.append([["솔직히 말해 줘요. 며칠 남았어요?"], ["  …%d일이요." % maxi(1, ceili(f["power"] / 3.0)), {"fort": key}], ["애들한테는 말하지 마요."]] if not troop else [["본부 응답은?"], ["  없습니다. 보급은 앞으로 %d일치입니다." % maxi(1, ceili(f["power"] / 2.0)), {"fort": key}], ["병사들에게는 내가 말한다."]])
	elif f["power"] > 65.0:
		parts.append([["오늘은 다들 웃더라고요."], ["  국에 고기가 들어갔거든요."]] if not troop else [["취사반 전달. 오늘은 고기가 있다."], ["  …박수 소리 들리십니까."]])
	if f["met"]:
		match forts.mood(key):
			0, 1: parts.append([["저번에 문 앞까지 왔던 그 사람, 또 오면 어떡해요?"], ["  한 번 소리치고, 그래도 오면 쏴요."]])
			2, 3: parts.append([["가끔 오는 그 사람 말이에요."], ["  아직 몰라요. 그래도 총은 내려도 될 것 같아요."]])
			_: parts.append([["그 사람 오면 문 열어 줘요. 묻지 말고."], ["  알아요. 다들 기다려요."]])
	var den: Vector2i = main.people._lair_near(key, 9)
	if den.x >= 0:
		var many := int(main.people.of(den)["left"])
		parts.append([["%s 약탈자들, 또 접근했습니다." % radio.town(den), {"den": den}], ["  몇 명인가."], ["%d명입니다. 전원 무장했습니다." % many, {"den": den}]] if troop else [["%s에 산다는 그놈들, 또 왔었어요." % radio.town(den), {"den": den}], ["  몇 명이나요?"], ["%d명쯤. 전부 무기를 들었어요." % many, {"den": den}]])
	if troop:
		for e: Dictionary in main.events.live:
			if e["step"] <= 1 and e["kind"] in ["drop", "gunship", "heli"]:
				var hour: String = radio.hour_text(e["at"])
				parts.append([[{"drop": "투하 예정. %s, %s." % [hour, radio.place(e)], "gunship": "건십 한 대, %s 이 일대를 정리한다. 전원 지붕 밑으로." % hour, "heli": "정찰 헬기, %s 통과한다." % hour}[e["kind"]], {"event": e}], ["  민간인이 다가오면 어떻게 합니까."], ["…경고해라. 한 번은."]])
	parts.append([["뒷문은 조용해요?"], ["  조용해요. 너무 조용해서 싫어요."]] if not troop else [["철조망 쪽 소리 들었나."], ["  바람입니다. …바람이었습니다."]])
	return _pick(out, parts, r, 3 if troop else 2) + [["계속 듣고 있을게요."]] if not troop else _pick(out, parts, r, 3) + [["이상. 교신 끝."]]


func _pick(out: Array, parts: Array, r: RandomNumberGenerator, n: int) -> Array:
	var left := parts.duplicate()
	for i in n:
		if left.is_empty():
			break
		var one: Array = left.pop_at(r.randi() % left.size())
		left = left.filter(func(p: Array) -> bool: return p != one)
		out.append_array(one)
	return out


## 이야기에 나오는 자리. 같은 이야기면 언제 들어도 같은 곳이에요. 못 찾으면 INF
func _spot(key: Vector2i, id: String) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, world.seed])
	for i in 24:
		var k := key + Vector2i(r.randi_range(-3, 3), r.randi_range(-3, 3))
		if i < 16 and world.plan.has(k) and world.plan.kind_at(k) == Region.WILD:
			continue              # 되도록 마을 안에
		if world.plan.has(k) and k != key and not world.plan.sites.has(k) and world.plan.roads_at(k) != 0:
			return world.center_of(k * 64 + Vector2i(r.randi_range(24, 40), r.randi_range(24, 40)))
	return Vector2.INF


func _place(at: Vector2) -> String:
	var name := world.place_name(world.cell_of(at))
	return "마을 밖 큰길가" if name in ["야외", "도로", ""] else name


## 약탈자의 주머니에서 나온 종이: 그놈이 있던 소굴의 주파수
func scrap_of_paper() -> String:
	var here := world.sector_key(world.cell_of(player.position))
	var key: Vector2i = main.people._lair_near(here, 14) if world.plan != null and Era.traced() else Vector2i(-1, -1)
	if key.x < 0:
		return ""
	var slot := absi(hash([key.x, key.y, world.seed, "freq"])) % SLOTS
	notes["%d,%d" % [key.x, key.y]] = {"slot": slot, "name": "주머니 속 종이에 적힌 숫자"}
	return "구겨진 종이에 %s이라고 적혀 있다" % mhz(slot)


func marks() -> Array:
	var out := []
	for key: Vector2i in dens:
		if main.people.is_lair(key) and int(main.people.of(key)["cleared"]) == 0:
			out.append([Vector2(key * 64 + Vector2i(32, 32)), "엿들은 소굴"])
	return out


func to_save() -> Dictionary:
	return {"notes": notes, "used": used, "dens": dens.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y])}


func from_save(d: Dictionary) -> void:
	notes = d.get("notes", {})
	for id: String in notes:
		notes[id]["slot"] = int(notes[id]["slot"])
	used = d.get("used", {})
	dens.clear()
	for e: Array in d.get("dens", []):
		dens[Vector2i(int(e[0]), int(e[1]))] = true
