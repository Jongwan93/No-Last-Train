class_name Company
extends Node
## 같이 다니는 사람들을 챙겨요: 만나기, 말 걸기, 끼니, 헤어지기. 그리고 앞사람이 거점에 남긴 일지.

const MOST := 2

var main: Node
var world: WorldMap
var player: Player
var near: Friend = null
var diary := {}                   # {"by", "day", "levels": {갈래: 레벨}, "xp"}
var read_by := ""                 # 일지를 이미 읽은 사람


func all() -> Array:
	return main.residents.get_children().filter(func(r: Node) -> bool: return r is Friend and not r.is_queued_for_deletion())


func mates() -> Array:
	return all().filter(func(f: Friend) -> bool: return not f.wild)


func meet(pos: Vector2, wild: bool = true) -> Friend:
	var f := Friend.new()
	f.world = world
	f.bed = Vector2i(-1, -1)
	f.player = player
	f.company = self
	f.who = world.random_name()
	f.gift = Friend.GIFTS.keys()[randi() % 4]
	f.wild = wild
	f.position = world._free_spot(pos)
	main.residents.add_child(f)
	return f


func gone(f: Friend) -> void:
	if near == f:
		near = null


func _process(_delta: float) -> void:
	near = null
	var best := 86.0
	for f: Friend in all():
		var d := f.position.distance_to(player.position)
		if not f.inside and d < best and player.level == 0:
			best = d
			near = f


## 아침마다 한 끼씩 먹어요. 제 가방, 그다음 내 가방에서
func on_day(_day: int) -> void:
	for f: Friend in mates():
		var had := false
		for id: String in f.cargo.keys():
			if id == "food" or Items.LIST.has(id) and Items.LIST[id].has("eat") and Items.LIST[id]["eat"][0] >= 14 and Items.LIST[id].get("risk", 0.0) < 0.2:
				f.add_cargo(id, -1)
				had = true
				break
		if not had and f.near():
			if player.food > 0:
				player.food -= 1
				had = true
			else:
				for id: String in player.stuff.keys():
					if Items.LIST[id].has("eat") and Items.LIST[id]["eat"][0] >= 14 and Items.LIST[id].get("risk", 0.0) < 0.2:
						player.add_item(id, -1)
						had = true
						break
		f.fed = had
		f.bond = clampf(f.bond + (5.0 if had else -18.0), 0.0, 100.0)
		if f.bond <= 0.0:
			f.say("더는 못 하겠어요. 각자 가요")
			f.hurt_flash = 0.0
			gone(f)
			f.queue_free()


func touch() -> bool:
	if near == null:
		return false
	main.open_ask(TalkAsk.new(self, near))
	return true


## 주민과 같이 나가요
func take_out(bed: Vector2i) -> String:
	if mates().size() >= MOST:
		return "셋이 넘으면 눈에 띈다"
	var who: String = world.facilities[bed]["resident"]
	world.set_resident(bed, "")
	var f := meet(world.center_of(bed), false)
	f.who = who
	f.bond = 55.0
	return "%s 짐을 챙겨 따라나선다" % Items.ko(who, "이가")


class TalkAsk extends Ask:
	var home: Company
	var f: Friend

	func _init(h: Company, one: Friend) -> void:
		home = h
		f = one

	func acts() -> Array:
		if f.wild:
			var out := [["같이 가자고 하기", func() -> void:
				if home.mates().size() >= Company.MOST:
					f.say("일행이 너무 많네요. 저는 따로 갈게요")
					return
				f.wild = false
				f.say(["고마워요. 뒤에서 따라갈게요", "정말요? 짐은 제가 들게요", "사람을 만난 게 얼마 만인지 몰라요"][randi() % 3])
				player.vit.cheer(15.0)
				done = true]]
			out.append(["먹을 것을 나눠 주고 보내기", func() -> void:
				if not _feed():
					player.message.emit("나눠 줄 것이 없다")
					return
				f.say("잊지 않을게요")
				player.vit.cheer(12.0)
				for t: Trader in home.main.traders.values():
					t.reputation = minf(100.0, t.reputation + 4.0)
				home.gone(f)
				f.queue_free()
				done = true])
			return out
		var out := [["따라오라고 하기" if f.stay else "여기서 기다리라고 하기", func() -> void:
			f.stay = not f.stay
			f._home = f.position
			f.say("알겠어요" if f.stay else "가요")]]
		out = home.main.choices.friend_acts(f) + out
		out.append(["가방 나눠 들기", func() -> void:
			home.main.close_text()
			player.chest = f
			home.main.trunk_of = f
			home.main.trunk_open = true
			home.main.trunk_taking = false
			home.main.trunk_page = 0])
		out.append(["먹을 것 주기", func() -> void:
			if not _feed():
				player.message.emit("줄 것이 없다")
				return
			f.fed = true
			f.bond = minf(100.0, f.bond + 7.0)
			f.say("잘 먹을게요")])
		if f.health < Friend.FULL - 5.0:
			out.append(["상처 감아 주기      (붕대 %d)" % player.bandages, func() -> void:
				if player.bandages <= 0:
					player.message.emit("붕대가 없다")
					return
				player.bandages -= 1
				f.health = minf(Friend.FULL, f.health + 45.0 * player.perk_f("bandage", 1.0))
				player.gain_tree_xp("medic", 8.0)
				f.bond = minf(100.0, f.bond + 6.0)
				f.say("훨씬 나아요")])
		if player.equipped != "fists" and not Gear.WEAPONS[player.equipped]["gun"] and player.equipped != f.weapon:
			out.append(["%s 쥐여 주기" % Items.ko(Gear.WEAPONS[player.equipped]["name"], "을를"), func() -> void:
				var id: String = player.equipped
				var left: int = player.weapons[id]
				player._lose_weapon(id)
				f.give_back()
				f.weapon = id
				f.grip = left
				f.bond = minf(100.0, f.bond + 5.0)
				f.say("이거면 든든하네요")])
		if player.in_safe_zone and world.free_bed().x >= 0:
			out.append(["거점에서 지내라고 하기", func() -> void:
				var bed := world.free_bed()
				for id: String in f.cargo:
					player.add_item(id, f.cargo[id])
				f.give_back()
				world.set_resident(bed, f.who)
				home.gone(f)
				f.remove_from_group("residents")
				f.get_parent().remove_child(f)
				f.queue_free()
				done = true
				player.message.emit(("%s 침상에 짐을 풀었다" % Items.ko(f.who, "이가")) if Experts.of(f.who) == "" else "%s 짐을 풀었다. 이제 쉘터에 %s 있다" % [Items.ko(f.who, "이가"), Items.ko(Experts.title(f.who), "이가")])])
		out.append(["헤어지기", func() -> void:
			f.say("몸조심해요")
			if not f.cargo.is_empty():
				world.drop_loot(world.cell_of(f.position), 0, f.cargo)
			f.give_back()
			player.vit.cheer(-8.0)
			home.gone(f)
			f.queue_free()
			done = true])
		return out

	func _feed() -> bool:
		if player.food > 0:
			player.food -= 1
			return true
		for id: String in player.stuff.keys():
			if Items.LIST[id].has("eat") and Items.LIST[id]["eat"][0] >= 14:
				player.add_item(id, -1)
				return true
		return false

	func text() -> String:
		var out: Array[String] = [f.who, ""]
		if f.wild:
			out.append("[ %s ]" % ["지쳐 보인다", "겁에 질려 있다", "당신을 살펴본다"][f.who.length() % 3])
		else:
			var body := "많이 다쳤다" if f.health < 35.0 else ("조금 다쳤다" if f.health < 80.0 else "멀쩡해 보인다")
			var heart := "서먹해한다" if f.bond < 25.0 else ("곧잘 말을 건다" if f.bond < 60.0 else "당신을 믿는다")
			out.append("[ %s · %s%s ]" % [body, heart, "" if f.fed else " · 배고파한다"])
			out.append(Friend.GIFTS[f.gift] if Experts.of(f.who) == "" else "%s. 거점의 빈 침상 곁으로 데려가면 자리를 잡는다" % Experts.title(f.who))
		out.append_array(Ask.list(acts()))
		out.append_array(["", "E: 그만 말하기"])
		return "\n".join(out)

	func pressed(n: int, _shift: bool) -> String:
		var list := acts()
		if n >= 1 and n <= list.size():
			list[n - 1][1].call()
		return ""

	func alive() -> bool:
		return is_instance_valid(f) and not f.is_queued_for_deletion() and not f.inside and f.position.distance_to(player.position) < 110.0


# ---------------------------------------------------------------- 일지

## 거점의 침상 맡에서 그동안 배운 것을 적어 둬요. 뒤를 잇는 사람이 읽고 절반쯤 익혀요
func write() -> String:
	if player.stuff.get("journal", 0) <= 0 and diary.get("by", "") != player.char_name:
		return "적을 공책이 없다"
	player.begin_chore(9.0, func() -> void:
		if diary.get("by", "") != player.char_name:
			player.add_item("journal", -1)
		var levels := {}
		for t: String in player.tree_level:
			levels[t] = player.tree_level[t]
		diary = {"by": player.char_name, "day": main.cycle.day, "levels": levels, "prof": player.prof.duplicate()}
		player.vit.cheer(8.0)
		player.message.emit("그동안 배운 것을 적어서 머리맡에 뒀다"), "write")
	return ""


func can_read() -> bool:
	return not diary.is_empty() and diary["by"] != player.char_name and read_by != player.char_name


func read() -> String:
	if not can_read():
		return ""
	player.begin_chore(14.0, func() -> void:
		read_by = player.char_name
		player.gain_tree_xp("mind", 20.0)
		var got: Array[String] = []
		for t: String in diary["levels"]:
			var to := int(diary["levels"][t]) / 2
			if player.tree_level.has(t) and to > player.tree_level[t]:
				player.tree_points[t] += to - player.tree_level[t]
				player.tree_level[t] = to
				got.append(Skills.TREES[t]["name"] if Skills.TREES.has(t) else t)
		for s: String in diary.get("prof", {}):
			if player.prof.has(s):
				player.prof[s] = maxi(player.prof[s], int(diary["prof"][s]) / 2)
		player.vit.cheer(6.0)
		player.message.emit("%s의 글씨다. %s" % [diary["by"], "몇 가지는 알 것 같다: " + ", ".join(got) if not got.is_empty() else "이미 아는 이야기들이다"]), "write")
	return ""


func to_save() -> Dictionary:
	return {"friends": all().map(func(f: Friend) -> Dictionary: return f.to_save()), "diary": diary, "read_by": read_by}


func from_save(d: Dictionary) -> void:
	near = null
	for f: Friend in all():
		main.residents.remove_child(f)
		f.queue_free()
	for r: Dictionary in d.get("friends", []):
		var f := meet(Vector2(float(r["x"]), float(r["y"])))
		f.from_save(r)
	diary = d.get("diary", {})
	Skills.inherit(diary.get("levels", {}))
	read_by = String(d.get("read_by", ""))
