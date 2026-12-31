class_name Locks
extends Node
## 잠긴 문과 잠긴 차, 경보기.
## 바깥으로 난 문은 건물에 따라 잠겨 있을 수 있어요. 무엇이 잠겼는지는 지도 씨앗과 자리로 정해져서 늘 같고,
## 내가 연 것만 적어 둬요. 안에서 나갈 때는 그냥 열려요.
## 여는 길은 넷: 자물쇠를 따거나(조용하지만 철사와 손재주), 쇠지렛대로 젖히거나(시끄러움), 걷어차 부수거나(더 시끄러움),
## 문 주변을 더듬어 열쇠를 찾거나. 가게와 관공서에는 건전지로 도는 경보기가 아직 살아 있기도 해요.

const NEAR_HOME := 14             # 시작한 자리에서 이 칸 안의 문은 안 잠겨 있어요
## 건물 → [잠겼을 확률, 자물쇠가 얼마나 좋은지 0~2, 경보기가 살아 있을 확률]. 없으면 OTHER
const TYPES := {
	"house": [0.42, 0, 0.0], "office": [0.35, 1, 0.12], "warehouse": [0.5, 1, 0.1], "garage": [0.4, 1, 0.08],
	"convenience": [0.25, 1, 0.3], "grocer": [0.35, 1, 0.25], "department": [0.5, 2, 0.5], "bookstore": [0.35, 1, 0.12],
	"police": [0.7, 2, 0.45], "hospital": [0.2, 1, 0.1], "unimain": [0.15, 1, 0.05], "uniward": [0.2, 1, 0.1], "unicancer": [0.3, 1, 0.1], "unier": [0.05, 1, 0.0], "unibirth": [0.4, 2, 0.15], "museum": [0.7, 2, 0.6], "school": [0.35, 1, 0.1],
	"firehouse": [0.4, 1, 0.1], "barracks": [0.75, 2, 0.4], "armory": [0.95, 2, 0.7], "armyhq": [0.6, 2, 0.4], "armyhall": [0.3, 1, 0.1], "messhall": [0.3, 1, 0.0], "armypx": [0.6, 1, 0.15], "cellblock": [0.0, 2, 0.0], "prisonhall": [0.5, 2, 0.2], "prisonwork": [0.6, 1, 0.0], "bank": [0.9, 2, 0.8],
}
const OTHER := [0.3, 1, 0.12]
const GRADE_NAME: Array[String] = ["헐거운 현관 자물쇠다", "제법 단단한 자물쇠다", "좋은 자물쇠다. 쉽지 않겠다"]
const KEY_FOUND := 0.16           # 문 주변에서 열쇠가 나올 확률
const CROWBAR_TIME := 4.5
const CAR_LOCKED := 0.5
const CAR_KEY := 0.42             # 문을 연 차 안에 열쇠가 있을 확률
const CAR_ALARM := 0.3
const ALARM_TIME := 45.0
const NOISE_ALARM := 900.0
const NOISE_KICK := 300.0
const NOISE_PRY := 220.0
const NOISE_GLASS := 340.0

var main: Node
var world: WorldMap
var player: Player
var on := true                    # 자동 시험에서는 꺼 둬요
var opened := {}                  # 내가 연 문 칸 → true
var searched := {}                # 열쇠를 찾아본 문 칸 → true
var alarms: Array = []            # 울리는 경보: [자리, 남은 시간, 다음 소리까지, 다음 소음까지]
var _told := 0.0


func _ready() -> void:
	world.door_broken.connect(func(cell: Vector2i) -> void:
		if locked(cell, true):
			opened[cell] = true
			trip(cell))


## 같은 자리에서는 늘 같은 0~1 사이의 수
func _roll(cell: Vector2i, salt: String) -> float:
	return float(hash([world.seed, cell.x, cell.y, salt]) & 0xffff) / 65535.0


## 바깥으로 난 문이면 그 건물의 번호, 아니면 -1
func _front_of(cell: Vector2i) -> int:
	if world.floors.now != 0:
		return -1
	var b := world.building_at(cell)
	if b < 0:
		return -1
	for dir: Vector2i in WorldMap.DIRS:
		if world.building_at(cell + dir) != b:
			return b
	return -1


func info(cell: Vector2i) -> Array:
	var b := world.building_at(cell)
	return TYPES.get(world.buildings[b]["type"], OTHER) if b >= 0 else OTHER


## 문이 잠겨 있는지. broken = 막 부서진 문이라 칸이 이미 열려 있어도 따져요
func locked(cell: Vector2i, broken: bool = false) -> bool:
	if not on or opened.has(cell) or (not broken and world.tile_at(cell) != "d"):
		return false
	if _front_of(cell) < 0 or world.is_settlement(cell):
		return false
	var off := (cell - world.start_cell).abs()
	if maxi(off.x, off.y) <= NEAR_HOME:
		return false
	return _roll(cell, "lock") < info(cell)[0]


## 안쪽에서 잡은 문인지 (안에서는 손잡이로 그냥 열려요)
func from_inside(cell: Vector2i) -> bool:
	var here := world.cell_of(player.position)
	return world.building_at(here) >= 0 and world.building_at(here) == world.building_at(cell)


## 걸어가다 잠긴 문에 부딪혔거나 E를 눌렀을 때. 막혔으면 true
func stops(cell: Vector2i) -> bool:
	if not locked(cell):
		return false
	if from_inside(cell):
		opened[cell] = true
		return false
	if _told <= 0.0:
		_told = 1.6
		Sfx.play("rattle", player.position)
		world.jolted.emit(cell, 0.4)
		world.make_noise(player.position, 60.0)
		player.message.emit("잠겨 있다")
	return true


func unlock(cell: Vector2i, loud: bool) -> void:
	opened[cell] = true
	if loud or randf() < 0.35:
		trip(cell)


## 경보기가 살아 있는 건물이면 울리기 시작해요
func trip(cell: Vector2i) -> void:
	if _roll(cell, "alarm") < info(cell)[2]:
		ring(world.center_of(cell), ALARM_TIME)


func ring(at: Vector2, long: float) -> void:
	alarms.append([at, long, 0.0, 0.0])
	player.message.emit("경보가 울린다! 온 동네가 다 듣겠다")


func _process(delta: float) -> void:
	_told = maxf(0.0, _told - delta)
	for i in range(alarms.size() - 1, -1, -1):
		var a: Array = alarms[i]
		a[1] -= delta
		a[2] -= delta
		a[3] -= delta
		if a[2] <= 0.0:
			a[2] = 0.62
			Sfx.play("siren", a[0], 2.0)
		if a[3] <= 0.0:
			a[3] = 1.6
			world.make_noise(a[0], NOISE_ALARM)
		if a[1] <= 0.0:
			alarms.remove_at(i)


# ---------------------------------------------------------------- 문

func door_ask(cell: Vector2i) -> Ask:
	return DoorAsk.new(self, cell)


func kick(cell: Vector2i) -> String:
	if player.stamina < 18.0 or player.is_busy():
		return "숨부터 골라야겠다"
	player.stamina -= 18.0
	player._act_cooldown = 0.6
	Sfx.play("bash", player.position)
	world.make_noise(player.position, NOISE_KICK)
	main.shake(3.0)
	world.damage_barrier(cell, 9.0 * player.perk_f("melee_damage", 1.0))
	if randf() < 0.12:
		player.hurt(4.0, "r_foot", true)
	return "문이 부서졌다" if world.tile_at(cell) != "d" else ""


func pry(cell: Vector2i) -> String:
	world.make_noise(player.position, NOISE_PRY * 0.6)
	Sfx.play("pry", player.position)
	player.begin_chore(CROWBAR_TIME * (1.4 if info(cell)[1] == 2 else 1.0), func() -> void:
		world.make_noise(player.position, NOISE_PRY)
		Sfx.play("break", player.position)
		if world.tile_at(cell) == "d":
			if randf() < 0.3:
				world.damage_barrier(cell, 9999.0)
			else:
				unlock(cell, true)
				player.open_door(cell)
		player.message.emit("우지끈, 문이 젖혀졌다"), "pry", func() -> void: world.jolted.emit(cell, 0.6))
	return "틈에 쇠지렛대를 밀어 넣었다"


func feel_for_key(cell: Vector2i) -> String:
	searched[cell] = true
	player.begin_chore(3.0, func() -> void:
		if _roll(cell, "key") < KEY_FOUND * (1.6 if info(cell)[1] == 0 else 0.5):
			opened[cell] = true
			Sfx.play("door", player.position)
			player.message.emit("화분 밑에 열쇠가 있었다")
		else:
			player.message.emit("열쇠는 없다"))
	return "문틀 위와 화분 밑을 더듬어 본다"


class DoorAsk extends Ask:
	var locks: Locks
	var cell: Vector2i

	func _init(l: Locks, c: Vector2i) -> void:
		locks = l
		cell = c

	func _acts() -> Array:
		var out: Array = []
		if player.stuff.get("pick", 0) > 0:
			out.append(["자물쇠 따기", func() -> String:
				main.open_lock(cell, null)
				return "", "조용하다. 철사 따개 %d개" % player.stuff["pick"]])
		if player.weapons.has("crowbar"):
			out.append(["쇠지렛대로 젖히기", func() -> String: return locks.pry(cell), "빠르지만 소리가 크다"])
		out.append(["문 걷어차기", func() -> String: return locks.kick(cell), "여러 번 차야 하고 아주 시끄럽다"])
		if not locks.searched.has(cell):
			out.append(["열쇠 찾아보기", func() -> String: return locks.feel_for_key(cell), ""])
		return out

	func text() -> String:
		var lines: Array[String] = ["잠긴 문", "", "[ %s ]" % Locks.GRADE_NAME[locks.info(cell)[1]]]
		lines.append_array(Ask.list(_acts()))
		lines.append_array(["", "E: 물러서기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := _acts()
		return acts[n - 1][1].call() if n >= 1 and n <= acts.size() else ""

	func alive() -> bool:
		return locks.locked(cell) and world.center_of(cell).distance_to(player.position) < 90.0 and player.vehicle == null


# ---------------------------------------------------------------- 차

static func lockable(v: Vehicle) -> bool:
	var st := v.stats()
	return st["cover"] and st["skill"] == "drive" and not st.has("gun")


func _car(v: Vehicle, salt: String) -> float:
	return float(hash([world.seed, v.id, salt]) & 0xffff) / 65535.0


func car_locked(v: Vehicle) -> bool:
	return on and lockable(v) and not v.used and not v.broken() and _car(v, "lock") < CAR_LOCKED


## 열쇠가 없어서 시동을 못 거는 차인지
func no_key(v: Vehicle) -> bool:
	return on and lockable(v) and not v.keyed


## 처음 문을 연 차: 안에 열쇠가 있는지 봐요. 보여 줄 말을 돌려줘요
func look_in(v: Vehicle) -> String:
	if v.keyed or not on or not lockable(v):
		return ""
	if not v.looked:
		v.looked = true
		if _car(v, "key") < CAR_KEY:
			v.keyed = true
			return ["햇빛 가리개에 열쇠가 꽂혀 있다", "시동 장치에 열쇠가 그대로 있다", "수납함에 열쇠가 있었다"][hash(v.id) % 3]
	return "열쇠가 없다. 배선을 이으면 걸릴지도 모른다"


func car_ask(v: Vehicle) -> Ask:
	return CarAsk.new(self, v)


func smash(v: Vehicle) -> String:
	v.used = true
	v.damage(12.0)
	Sfx.play("glass", v.position)
	world.make_noise(player.position, NOISE_GLASS)
	if randf() < 0.25 and not player.worn.has("hands"):
		player.hurt(6.0, "r_hand")
	if _car(v, "alarm") < CAR_ALARM:
		ring(v.position, 25.0)
	return "유리창을 깨고 문을 열었다"


func hotwire(v: Vehicle) -> String:
	var knack: int = player.level_of("engineer")
	player.begin_chore(maxf(4.0, 11.0 - knack), func() -> void:
		if randf() < 0.55 + 0.06 * knack:
			v.keyed = true
			Sfx.play("engine", v.position, 4.0)
			player.message.emit("불꽃이 튀더니 시동이 걸렸다")
		else:
			Sfx.play("ui", v.position)
			world.make_noise(v.position, 120.0)
			player.message.emit("푸드득, 다시 꺼졌다. 한 번 더 해 봐야겠다"), "wire")
	return "핸들 밑의 덮개를 뜯고 전선을 꺼냈다"


class CarAsk extends Ask:
	var locks: Locks
	var car: Vehicle

	func _init(l: Locks, v: Vehicle) -> void:
		locks = l
		car = v

	func _acts() -> Array:
		var out: Array = []
		if player.vehicle == car:
			out.append(["배선을 이어 시동 걸기", func() -> String:
				done = true
				return locks.hotwire(car), "시간이 걸리고, 한 번에 안 될 수도 있다"])
			out.append(["내리기", func() -> String:
				done = true
				player.dismount()
				return "", ""])
			return out
		if player.stuff.get("pick", 0) > 0:
			out.append(["자물쇠 따기", func() -> String:
				main.open_lock(Vector2i(-1, -1), car)
				return "", "조용하다. 철사 따개 %d개" % player.stuff["pick"]])
		out.append(["유리창 깨기", func() -> String: return locks.smash(car), "소리가 크고, 도난 경보가 울릴 수도 있다"])
		return out

	func text() -> String:
		var lines: Array[String] = ["열쇠 없는 %s" % car.label() if player.vehicle == car else "잠긴 %s" % car.label(), ""]
		lines.append_array(Ask.list(_acts()))
		lines.append_array(["", "E: 닫기"])
		return "\n".join(lines)

	func pressed(n: int, _shift: bool) -> String:
		var acts := _acts()
		return acts[n - 1][1].call() if n >= 1 and n <= acts.size() else ""

	func alive() -> bool:
		if not is_instance_valid(car):
			return false
		return locks.no_key(car) if player.vehicle == car else (locks.car_locked(car) and car.gap_to(player.position) < 90.0)


func to_save() -> Dictionary:
	var pack := func(d: Dictionary) -> Array: return d.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y])
	return {"opened": pack.call(opened), "searched": pack.call(searched)}


func from_save(d: Dictionary) -> void:
	alarms.clear()
	opened.clear()
	searched.clear()
	for c: Array in d.get("opened", []):
		opened[Vector2i(int(c[0]), int(c[1]))] = true
	for c: Array in d.get("searched", []):
		searched[Vector2i(int(c[0]), int(c[1]))] = true
