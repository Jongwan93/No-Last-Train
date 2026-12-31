class_name Venom
extends RefCounted
## 독: 독버섯이나 약초를 달여 날붙이나 화살에 바르고, 맞은 놈의 몸에 퍼지게 해요 (의술의 "끊는 손").
## 무기마다 바른 독이 몇 번 벨 만큼 남았는지는 player.venom에, 지금 독이 퍼지는 놈들은 player.sick에 있어요.

const COAT := 12                  # 한 병으로 벨 수 있는 수
const DIP := 6                    # 한 병으로 묻힐 수 있는 화살. 화살의 독은 안 닳아요
const LAST := 8.0                 # 독이 도는 시간
const BITE := 7.5                 # 1초마다 깎이는 체력
const DROP := 3.0                 # 심장이 멎기까지
const EDGED: Array[String] = ["blade", "spear", "axe"]
const TOUGH: Array[String] = ["brute", "giant", "heavy", "subject"]      # 급소도 심장도 잘 안 듣는 덩치들


## 손에 든 날붙이에 발라요. 활을 들었으면 화살에
static func coat(p: Player) -> String:
	if Gear.WEAPONS.get(p.equipped, {}).get("string", false):
		return _dip(p, p.equipped)
	for id: String in [p.equipped, p.off_hand]:
		if Gear.school(id) in EDGED:
			p.add_item("venom", -1)
			p.venom[id] = roundi(COAT * p.perk_f("venom_hits", 1.0))
			p.gain_tree_xp("medic", 4.0)
			Sfx.play("splash", p.position, -8.0)
			return "%s 독을 얇게 펴 발랐다. 손에 안 묻게 조심하자" % (Gear.WEAPONS[id]["name"] + "에")
	return "도검, 창, 도끼나 활을 들어야 바를 수 있다"


## 화살을 독화살로. 메겨 둔 화살도 빼서 같이 묻혀요
static func _dip(p: Player, id: String) -> String:
	var plain: String = Gear.WEAPONS[id]["ammo"]
	if p.loaded(id) == plain and p.mags.get(id, 0) > 0:
		p.add_item("ammo:" + plain, p.mags[id])
		p.mags[id] = 0
	var n := mini(p.ammo.get(plain, 0), doses(p))
	if n <= 0:
		return "독을 묻힐 화살이 없다"
	p.add_item("venom", -1)
	_turn(p, plain, n)
	p.nock(plain + "_v")
	Sfx.play("splash", p.position, -8.0)
	return "%s %d발에 독을 묻혔다. 주워서 다시 쏴도 독은 남는다" % [Arsenal.AMMO[plain]["name"], n]


static func doses(p: Player) -> int:
	return roundi(DIP * p.perk_f("venom_hits", 1.0))


static func _turn(p: Player, plain: String, n: int) -> void:
	p.add_item("ammo:" + plain, -n)
	p.add_item("ammo:" + plain + "_v", n)
	p.gain_tree_xp("medic", 4.0)


## 독 바른 날에 베였어요. blind = 나를 못 본 놈
static func touch(p: Player, z: Node2D, id: String, blind: bool) -> void:
	if p.venom.get(id, 0) <= 0:
		return
	p.venom[id] -= 1
	if p.venom[id] <= 0:
		p.venom.erase(id)
		p.message.emit("날에 바른 독이 다 닳았다")
	infect(p, z, blind)


## 몸에 독이 퍼지기 시작해요
static func infect(p: Player, z: Node2D, blind: bool) -> void:
	p.gain_tree_xp("medic", 3.0)
	var stop := DROP if blind and p.perk_f("heart_stop", 0.0) > 0.0 and not z.kind in TOUGH else INF
	for s: Dictionary in p.sick:
		if is_same(s["z"], z):
			s["left"] = LAST              # 겹치지는 않고 오래 가요
			s["stop"] = minf(s["stop"], stop)
			return
	p.sick.append({"z": z, "left": LAST, "beat": 1.0, "stop": stop})
	if z is Zombie and p.perk_f("venom_slow", 1.0) < 1.0:
		z.slow(LAST, p.perk_f("venom_slow", 1.0))


static func tick(p: Player, delta: float) -> void:
	for s: Dictionary in p.sick.duplicate():
		if not is_instance_valid(s["z"]) or not Melee._up(s["z"]):
			p.sick.erase(s)
			continue
		var z: Node2D = s["z"]
		s["left"] -= delta
		s["beat"] -= delta
		s["stop"] -= delta
		if s["stop"] <= 0.0:
			_down(p, s)
		elif s["beat"] <= 0.0:
			s["beat"] += 1.0
			p.get_tree().call_group("fx_view", "burst", z.position, z.lift, Color("5f7a3a"), 3)
			if z.health <= BITE:
				_down(p, s)
			else:
				z.health -= BITE          # 살 속에서 도는 것이라 갑옷도 못 막고, 비틀거리지도 않아요
		if s["left"] <= 0.0:
			p.sick.erase(s)


static func _down(p: Player, s: Dictionary) -> void:
	p.sick.erase(s)
	var z: Node2D = s["z"]
	z.call("hurt", z.health / (z.armor() if z is Zombie else 1.0) + 1.0, z.position, false)


## 만들기 창의 일. 독을 달일 줄 알아야 보여요
static func jobs(p: Player) -> Array:
	if p.perk_f("brew", 0.0) <= 0.0:
		return []
	var out: Array = []
	for cost: Dictionary in [{"badcap": 2, "glassbottle": 1}, {"herb": 5, "glassbottle": 1}]:
		out.append({"name": Items.LIST["venom"]["name"], "icon": "venom", "cost": cost, "secs": 12.0, "sound": "splash", "note": "푸르스름한 버섯이나 약초를 졸인다. 날붙이나 화살에 바르면 맞은 놈의 몸에 퍼진다",
			"done": func(_b: String) -> void: Bench._make(p, "venom", 1); p.gain_tree_xp("medic", 5.0)})
	return out


## 독약을 가졌으면 화살을 묻히는 일도 보여요
static func arrows(p: Player) -> Array:
	var out: Array = []
	for plain: String in ["arrow", "bolt"]:
		if p.stuff.get("venom", 0) > 0 and (p.ammo.get(plain, 0) > 0 or p.weapons.keys().any(func(id: String) -> bool: return Gear.WEAPONS[id].get("ammo", "") == plain)):
			var n := doses(p)
			out.append({"name": "%s %d발" % [Arsenal.AMMO[plain + "_v"]["name"], n], "icon": "ammo:" + plain + "_v", "cost": {"ammo:" + plain: n, "venom": 1}, "secs": 8.0, "sound": "splash",
				"note": "촉에 독을 묻힌다. 도로 주워 써도 독은 남는다", "done": func(_b: String) -> void: Bench._make(p, "ammo:" + plain + "_v", n); p.gain_tree_xp("medic", 4.0)})
	return out
