class_name Grime
extends RefCounted
## 무너진 도시의 때: 벽에 흘러내린 물때, 떨어진 회벽과 벽돌, 금, 그을음, 이끼 / 길바닥의 금, 팬 자리, 웅덩이, 기름, 쓰레기, 낙엽, 돌무더기.
## 그림은 plant.png에 있어요 (tools/art/grime.py). 칸의 자리로 정해져서 다시 와도 늘 같은 모습이에요. 밟고 지나가는 데는 아무 영향이 없어요.

const TALL := 72.0                # 벽 한 층 높이쯤. 그림이 이보다 크면 잘라 써요


static func _at(id: String, n: int, salt: int) -> Array:
	return Art.at("g_%s%d" % [id, salt % n])


## 벽 한 칸에 얹어요 (iso_view.gd의 _dress_wall 끝). at = 벽에서 몇째 칸인지, mix = 건물마다 다른 수
static func wall(m: IsoView.Mesh2, mat: String, right: bool, foot: Vector2, slope: float, h: float, at: int, span: int, mix: int, tint: Color, kept: bool) -> void:
	if not Art.has("g_leak0"):
		return
	var s := Region._hash(at * 31 + (7 if right else 0), mix & 0xfffff)
	var age := 0.55 + 0.45 * float(mix >> 3 & 7) / 7.0             # 건물마다 낡은 정도가 달라요
	if kept:
		age *= 0.35                                                # 사람이 돌보는 집
	var sleek := mat.begins_with("glass") or mat == "whitemodern"
	var dim := 0.74 if right else 1.0
	# 지붕 끝에서 흘러내린 물때. 칸마다 길이가 달라요
	if s % 10 < (4 if sleek else 8):
		m.face(_at("leak", 6, s >> 4), foot, slope, 0.0, h - TALL, Color(dim, dim, dim, tint.a * age * (0.5 if sleek else 0.95)))
	# 높은 건물은 중간에도
	var z := h - TALL * 2.0
	while z > 20.0:
		var q := Region._hash(s, int(z))
		if q % 7 < 2:
			m.face(_at("leak", 6, q >> 4), foot, slope, 0.0, z, Color(dim, dim, dim, tint.a * age * 0.6))
		elif q % 41 == 0 and not sleek:
			m.face(_at("crack", 5, q >> 4), foot, slope, 0.0, z, Color(dim, dim, dim, tint.a * 0.8))
		z -= TALL
	# 벽 밑의 흙탕과 이끼는 거의 모든 칸에
	m.face(_at("moss", 4, s >> 9), foot, slope, 0.0, 0.0, Color(dim, dim, dim, tint.a * (0.5 + 0.5 * age)))
	if sleek:
		return
	if s % 7 == 3:                                                 # 떨어진 회벽은 창문을 피해서 층과 층 사이에
		var line := TALL * (1 + (s >> 7) % maxi(1, int(h / TALL)))
		m.face(_at("peel", 5, s >> 5), foot, slope, 0.0, minf(line - 13.0, h - 25.0), Color(dim, dim, dim, tint.a * minf(1.0, age + 0.2)))
	elif s % 11 == 4:
		m.face(_at("crack", 5, s >> 5), foot, slope, 0.0, float(s >> 6 & 15), Color(dim, dim, dim, tint.a * 0.85))
	elif s % 13 == 5 and h > 60.0:
		m.face(_at("rustrun", 3, s >> 5), foot, slope, 0.0, minf(h - 48.0, 30.0 + float(s >> 8 & 15)), Color(dim, dim, dim, tint.a * 0.85))
	elif (s >> 3) % 47 == 6 and at > 0 and at < span - 1 and not kept:
		m.face(_at("soot", 2, s >> 5), foot, slope, 0.0, minf(h - 56.0, 44.0), Color(dim, dim, dim, tint.a * 0.95))


## 땅 한 덩어리를 다 깐 다음에 적어 둔 길 칸마다 얹어요. 칸을 깔면서 바로 얹으면 다음 칸이 덮어서 잘려요
static func spread(v: IsoView, m: IsoView.Mesh2) -> void:
	for c: Vector3i in m.marks:
		street(v, m, c.x, c.y, c.z & 1 == 1, c.z & 2 == 2)
	m.marks.clear()


## 길바닥 한 칸. kept = 사람이 사는 곳
static func street(v: IsoView, m: IsoView.Mesh2, x: int, y: int, paved: bool, kept: bool) -> void:
	if not Art.has("g_rcrack0"):
		return
	var s := Region._hash(x * 5 + 3, y * 9 + 1)
	var c := v._iso_t(x + 0.3 + float(s >> 4 & 7) * 0.06, y + 0.3 + float(s >> 8 & 7) * 0.06).round()
	var near_wall := false                                          # 벽 밑에는 쓰레기와 낙엽이 몰려요
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		near_wall = near_wall or v.world.building_at(Vector2i(x, y) + d) >= 0 or v.world.tile_at(Vector2i(x, y) + d) == "F"
	var k := 0.85 + float(s >> 11 & 7) * 0.07
	var n := IsoView.CHUNK                                          # 덩어리 가장자리에서는 옆 덩어리가 덮으니 큰 것은 안 놓아요
	var rim := posmod(x, n) in [0, n - 1] or posmod(y, n) in [0, n - 1]
	if rim:
		k *= 0.6
	if not paved:
		if s % 10 == 0:
			m.sprite(_at("rcrack", 7, s >> 5), c, Color(1, 1, 1, 0.85), k)
		elif s % 71 == 1 and not kept and not rim:
			m.sprite(_at("hole", 3, s >> 5), c, Color.WHITE, k)
		elif s % 47 == 2:
			m.sprite(_at("oil", 3, s >> 5), c, Color(1, 1, 1, 0.85), k)
		elif s % 53 == 3 and v.world.season != 3 and not rim:
			m.sprite(_at("puddle", 4, s >> 5), c, Color(1, 1, 1, 0.9), k)
	elif s % 13 == 0:
		m.sprite(Art.at("g_rcrack%d" % (3 + (s >> 5) % 4)), c, Color(1, 1, 1, 0.8), k)
	if kept:
		return
	# 쓰레기는 몇몇 구석에 몰려 있고, 나머지 길은 비어 있어요
	var heap := Region._hash((x + 400) / 7, (y + 900) / 7) % 5 == 0
	if s % (5 if near_wall and heap else 19 if near_wall or heap else 97) == 4:
		m.sprite(_at("litter", 6, s >> 6), c, Color(0.92, 0.92, 0.92), k)
	elif s % (7 if near_wall else 79) == 3:
		m.sprite(_at("leaves", 3, s >> 6), c, Color(1, 1, 1, 0.95), k)
	elif near_wall and s % 41 == 7:
		m.sprite(_at("rubble", 4, s >> 6), c, Color.WHITE, k * 0.8)
