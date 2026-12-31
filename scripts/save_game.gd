class_name SaveGame
extends RefCounted
## 저장과 불러오기. 게임 전체 상태를 파일 하나(JSON)에 적어요.
## 파일 위치는 Godot의 사용자 폴더예요. 윈도우에서는
## %APPDATA%\Godot\app_userdata\mygame\save.json 이에요.
## 지도는 너무 커서, 뭔가 바뀐 구역만 구역마다 따로 world 폴더에 적어요 (world.gd의 flush).
## 각 부분(플레이어, 지도, 시간, 상인)이 자기 상태를 to_save()로 내놓고 from_save()로 되살려요.

const PATH := "user://save.json"
const VERSION := 8


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func delete() -> void:
	if exists():
		DirAccess.remove_absolute(PATH)
	WorldMap.wipe_files()


static func write(main: Node) -> bool:
	main.player.axes.settle()              # 날아가던 도끼는 땅에 내려놓고
	var spots: Array = []
	for z: Zombie in main.zombies.get_children():
		var spot: Array = [z.position.x, z.position.y, z.kind, z.runs]
		if z.has_meta("nest"):             # 어느 마을에 살던 놈인지. 없으면 불러온 뒤 떠날 때 잊혀요
			spot.append_array([z.get_meta("nest").x, z.get_meta("nest").y, z.dozing])
		spots.append(spot)
	var data := {
		"version": VERSION,
		"era": Era.id,
		"maps": main.maps.to_save(),
		"arrived": main.arrived.keys(),
		"player": main.player.to_save(),
		"world": main.world.to_save(),
		"cycle": main.cycle.to_save(),
		"traders": _traders_to_save(main),
		"shop": main.shop.to_save(),
		"bounty": main.bounty.to_save(),
		"goals": main.goals.to_save(),
		"zombies": spots,
		"vehicles": main.vehicles_to_save(),
		"ranch": main.ranch.to_save(),
		"locks": main.locks.to_save(),
		"home": main.home.to_save(),
		"music": main.music.to_save(),
		"company": main.company.to_save(),
		"bonds": main.bonds.to_save(),
		"forts": main.forts.to_save(),
		"people": main.people.to_save(),
		"choices": main.choices.to_save(),
		"visits": main.visits.to_save(),
		"story": main.story.to_save(),
		"trail": main.trail.to_save(),
		"refuge": main.refuge.to_save(),
		"experts": main.experts.to_save(),
		"crossing": main.crossing.to_save(),
		"corpses": main.corpses.to_save(),
		"infants": main.infants.to_save(),
		"prison": main.prison.to_save(),
		"funfair": main.funfair.to_save(),
		"midway": main.midway.to_save(),
		"zoo": main.zoo.to_save(),
		"crafts": main.crafts.to_save(),
		"deeds": main.deeds.to_save(),
		"laps": main.laps.to_save(),
		"storms": main.storms.to_save(),
		"fire": main.fire.to_save(),
		"events": main.events.to_save(),
		"radio": main.radio.to_save(),
		"underground": main.underground.to_save(),
		"rig": main.rig.to_save(),
		"zactive": main._zactive.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y]),
		"nests": main._nests.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y, main._nests[k]]),
		"zpop": main._zpop.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y, main._zpop[k][0], main._zpop[k][1]]),
	}
	# 다른 이름으로 다 적은 다음에 바꿔치기해요. 적다가 꺼져도 앞의 저장이 남아요.
	var f := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var done := f.store_string(JSON.stringify(data))
	f.close()
	return done and DirAccess.rename_absolute(PATH + ".new", PATH) == OK


static func _traders_to_save(main: Node) -> Dictionary:
	var out := {}
	for cell: Vector2i in main.traders:
		out["%d,%d" % [cell.x, cell.y]] = main.traders[cell].to_save()
	return out


static func read(main: Node) -> bool:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	# 파일이 깨졌거나 예전 형식이면 무시하고 새 게임으로 시작해요.
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != VERSION:
		return false
	Era.id = String(data.get("era", "now"))
	main.story.loading = true
	main.trail.loading = true
	main.refuge.loading = true
	main.experts.loading = true
	main.people.loading = true               # 사람들은 지도가 다 올라온 뒤에 (people.from_save)
	main.vehicles_from_save(data.get("vehicles", {}))
	main.world.from_save(data["world"])
	main.player.from_save(data["player"])
	main.world.focus(main.player.position)   # 플레이어 주변의 지도를 올려요
	main.mount_saved(String(data["player"].get("riding", "")))
	main.cycle.from_save(data["cycle"])
	# 지도가 바뀌었으니 상인들을 새 지도에 맞게 다시 세운 뒤 상태를 되살려요.
	main.setup_traders()
	var saved: Dictionary = data.get("traders", {})
	for cell: Vector2i in main.traders:
		var key := "%d,%d" % [cell.x, cell.y]
		if saved.has(key):
			main.traders[cell].from_save(saved[key])
	main._zactive.clear()
	for k: Array in data.get("zactive", []):
		main._zactive[Vector2i(int(k[0]), int(k[1]))] = true
	main._zpop.clear()
	for k: Array in data.get("zpop", []):
		main._zpop[Vector2i(int(k[0]), int(k[1]))] = [int(k[2]), int(k[3])]
	main._nests.clear()
	for k: Array in data.get("nests", []):
		main._nests[Vector2i(int(k[0]), int(k[1]))] = k[2]
	main.shop.from_save(data.get("shop", {}))
	main.bounty.from_save(data.get("bounty", {}))
	main.goals.from_save(data.get("goals", []))
	main.ranch.from_save(data.get("ranch", {}))
	main.locks.from_save(data.get("locks", {}))
	main.home.from_save(data.get("home", {}))
	main.music.from_save(data.get("music", {}))
	main.company.from_save(data.get("company", {}))
	main.bonds.from_save(data.get("bonds", {}))
	main.forts.from_save(data.get("forts", {}))
	main.people.from_save(data.get("people", {}))
	main.choices.from_save(data.get("choices", {}))
	main.visits.from_save(data.get("visits", {}))
	main.story.from_save(data.get("story", {}))
	main.trail.from_save(data.get("trail", {}))
	main.refuge.from_save(data.get("refuge", {}))
	main.experts.from_save(data.get("experts", {}))
	main.crossing.from_save(data.get("crossing", {}))
	main.corpses.from_save(data.get("corpses", []))
	main.infants.from_save(data.get("infants", {}))
	main.prison.from_save(data.get("prison", {}))
	main.funfair.from_save(data.get("funfair", {}))
	main.midway.from_save(data.get("midway", {}))
	main.crafts.from_save(data.get("crafts", {}))
	main.deeds.from_save(data.get("deeds", {}))
	main.laps.from_save(data.get("laps", {}))
	main.zoo.from_save(data.get("zoo", {}))
	main.storms.from_save(data.get("storms", {}))
	main.fire.from_save(data.get("fire", {}))
	main.events.from_save(data.get("events", {}))
	main.radio.from_save(data.get("radio", {}))
	main.underground.from_save(data.get("underground", {}))
	main.rig.from_save(data.get("rig", {}))
	main.maps.from_save(data.get("maps", {}))
	main.arrived = {}
	for id: String in data.get("arrived", []):
		main.arrived[id] = true
	for z: Node in main.zombies.get_children():
		main.zombies.remove_child(z)
		z.queue_free()
	for spot: Array in data["zombies"]:
		var z: Zombie = main.make_zombie_at(Vector2(spot[0], spot[1]), String(spot[2]) if spot.size() > 2 else "walker")
		if spot.size() > 3:
			z.runs = bool(spot[3])
		if spot.size() > 6:
			z.set_meta("nest", Vector2i(int(spot[4]), int(spot[5])))
			z.dozing = bool(spot[6])
	main.player.settle()
	return true
