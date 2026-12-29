class_name Clocks
extends RefCounted
## 역 앞의 광장과 시계탑. 도시마다 탑의 생김새도, 바닥의 무늬도, 한가운데에 놓인 것도 달라요 (그림은 tools/art/sight_props.gd).
## 광장의 자리는 (정문 앞에서 옆으로, 앞길에서 안으로) 재요. 끝나는 역은 옆으로 -32와 32에, 지나가는 역은 0에 구역의 경계가 있어서 물건이 거기에 걸치면 안 돼요.

const TOWER := Vector2(42, 53)         # 탑의 한가운데
const MID := Vector2(0, 28)            # 광장의 한가운데

## [물건, 옆으로, 안으로, 세로로 놓기]. 자리는 물건의 한가운데. "tree"는 나무
const PLAN := {
	"그레이하버": [["pzgrand", 0, 28], ["pzbed0", -20, 18], ["pzbed0", 20, 18], ["pzbed2", -20, 38], ["pzbed2", 20, 38], ["pzbench", -19, 28, true], ["pzbench", 19, 28, true], ["pzbench", 0, 12], ["founder", -42, 28], ["founder", 42, 28],
		["pzbed0", -42, 14], ["pzbed0", 42, 14], ["pzbed2", -42, 42], ["pzbench", -38, 28, true], ["pzbench", 37, 28, true]],
	"애쉬포드": [["pziron", 0, 28], ["pzbed0", -14, 20], ["pzbed0", 14, 20], ["pzbed0", -14, 36], ["pzbed0", 14, 36], ["pzbed0", -24, 20], ["pzbed0", 24, 20], ["pzbed0", -24, 36], ["pzbed0", 24, 36], ["topiary", -19, 28], ["topiary", 19, 28], ["topiary", -27, 28], ["topiary", 27, 28],
		["pzbench", 0, 14], ["pzbench", 0, 42], ["pzbed2", -44, 16], ["pzbed2", 44, 16], ["pzbed2", -44, 40], ["founder", -44, 28], ["pzbench", 44, 30, true]],
	"밀브룩": [["pzpool", -14, 28], ["pzpool", 14, 28], ["pzpool", -36, 28], ["pzpool", 36, 28], ["pzbed1", -8, 20], ["pzbed0", -18, 20], ["pzbed1", -28, 20], ["pzbed0", -38, 20], ["pzbed1", 8, 20], ["pzbed0", 18, 20], ["pzbed1", 28, 20], ["pzbed0", 38, 20],
		["pzbed0", -14, 36], ["pzbed1", -26, 36], ["pzbed0", 14, 36], ["pzbed1", 26, 36], ["pzbench", -20, 40], ["pzbench", 20, 40], ["pzbench", -33, 15], ["pzbench", 33, 15], ["cherry", -44, 40], ["cherry", -36, 44], ["cherry", -44, 48], ["cherry", 46, 14], ["cherry", 46, 36]],
	"아이언턴": [["steamtrain", -20, 28], ["pzgear", 20, 28], ["pzbench", -20, 36], ["pzbench", 20, 36], ["pzbench", -20, 19], ["pzbench", 20, 19], ["pzgear", -44, 44], ["pzbed1", -40, 18], ["pzbed1", 40, 18], ["pzbed1", -40, 32], ["pzbed1", 40, 32], ["pzbed1", -8, 16], ["pzbed1", 8, 16]],
	"파인릿지": [["pzrock", -20, 28], ["pzrock", 22, 26], ["pzbench", -20, 37], ["pzbench", 22, 35], ["pzbench", -20, 17], ["pzbench", 22, 16], ["pzbed2", -36, 18], ["pzbed2", 38, 18], ["pzbed2", -36, 38], ["tree", -32, 22], ["tree", -30, 26], ["tree", -34, 30], ["tree", -42, 24], ["tree", -46, 32], ["tree", -40, 46], ["tree", -46, 44], ["tree", -34, 50], ["tree", -26, 48], ["tree", 32, 22], ["tree", 34, 28], ["tree", 40, 30], ["tree", 46, 24], ["tree", 46, 36], ["tree", 32, 38], ["tree", 48, 12], ["tree", -48, 12]],
	"레드필드": [["pzneon", 0, 28], ["dice", -18, 22], ["dice", 18, 34], ["palm", -14, 14], ["palm", 14, 14], ["palm", -14, 42], ["palm", 14, 42], ["palm", -24, 14], ["palm", 24, 14], ["palm", -24, 42], ["palm", 24, 42], ["palm", -38, 14], ["palm", 38, 14], ["palm", -48, 14], ["palm", 48, 14], ["palm", -38, 42], ["palm", -48, 42],
		["pzneon", -43, 28], ["pzneon", 43, 28], ["pzbench", -20, 30, true], ["pzbench", 20, 25, true]],
	"노스게이트": [["pzlotus", -20, 28], ["pzlotus", 20, 28], ["stonelamp", -6, 12], ["stonelamp", 6, 12], ["stonelamp", -6, 22], ["stonelamp", 6, 22], ["stonelamp", -6, 34], ["stonelamp", 6, 34], ["stonelamp", -6, 46], ["stonelamp", 6, 46], ["cherry", -31, 20], ["cherry", -34, 30], ["cherry", -30, 38], ["cherry", -44, 18], ["cherry", -42, 40], ["cherry", -46, 48],
		["cherry", 31, 20], ["cherry", 34, 32], ["cherry", 45, 18], ["cherry", 46, 34], ["pzbench", -20, 38], ["pzbench", 20, 38], ["pzbench", -20, 16], ["pzbench", 20, 16]],
	"스톤크릭": [["pzorb", 0, 28], ["pzbed1", -18, 16], ["pzbed1", 18, 16], ["pzbed1", -18, 40], ["pzbed1", 18, 40], ["pzbench", -14, 28, true], ["pzbench", 14, 28, true], ["pzbench", 0, 15], ["founder", -24, 28], ["founder", 24, 28], ["pzbed0", -44, 16], ["pzbed0", 44, 16], ["pzbed0", -44, 40], ["pzbench", -44, 28], ["pzbench", 44, 28]],
	"메이플턴": [["founder", 0, 28], ["pzbench", -8, 28, true], ["pzbench", 8, 28, true], ["pzbed1", -10, 16], ["pzbed1", 10, 16], ["pzbed1", -10, 40], ["pzbed1", 10, 40], ["tree", -18, 14], ["tree", -26, 14], ["tree", -18, 22], ["tree", -26, 22], ["tree", -18, 34], ["tree", -26, 34], ["tree", -18, 42], ["tree", -26, 42], ["tree", 18, 14], ["tree", 26, 14], ["tree", 18, 22], ["tree", 26, 22], ["tree", 18, 34], ["tree", 26, 34], ["tree", 18, 42], ["tree", 26, 42],
		["tree", -38, 14], ["tree", -46, 14], ["tree", -38, 22], ["tree", -46, 22], ["tree", -38, 34], ["tree", -46, 34], ["tree", -38, 42], ["tree", -46, 42], ["tree", 38, 14], ["tree", 46, 14], ["tree", 38, 22], ["tree", 46, 22], ["tree", 38, 34], ["tree", 46, 34]],
	"포그헤이븐": [["pzsail", -20, 28], ["pzsail", 20, 28], ["pzbench", -20, 38], ["pzbench", 20, 38], ["pzbench", -20, 18], ["pzbench", 20, 18], ["pzbed2", -36, 20], ["pzbed2", 36, 20], ["pzbed2", -36, 36], ["pzbed2", 36, 36], ["pzsail", -42, 48], ["palm", -46, 12], ["palm", -46, 28], ["palm", 46, 12], ["palm", 46, 28]],
}
## 메이플턴의 잔디밭: 벽돌 길이 가로지르는 네모들
const GREEN := [Rect2i(-30, 10, 16, 16), Rect2i(-30, 30, 16, 16), Rect2i(14, 10, 16, 16), Rect2i(14, 30, 16, 16), Rect2i(-50, 10, 16, 16), Rect2i(-50, 30, 16, 16), Rect2i(34, 10, 16, 16), Rect2i(34, 30, 16, 8)]

## 마을의 분위기(villages.gd의 how) → 작은 시계탑
const FIT := {"clap": 0, "alpine": 1, "log": 2, "farm": 3, "western": 4, "spa": 5, "harbor": 6, "diner": 6, "rust": 7, "campus": 8, "canal": 8, "garden": 9}


static func at(name: String) -> int:
	return Stations.FORM.keys().find(name)


## 마을 역 열 곳에 작은 시계탑을 하나씩, 겹치지 않게 나눠요
static func share(halts: Array) -> void:
	var left := [1, 8, 0, 9, 3, 5, 2, 4, 7, 6]      # 남는 마을에는 어디에나 어울리는 것부터
	for one: Dictionary in halts:
		var no: int = FIT.get(Villages.LIST.get(one["name"], {}).get("how", ""), 0)
		if no in left:
			one["tower"] = no
			left.erase(no)
	for one: Dictionary in halts:
		if not one.has("tower"):
			one["tower"] = left.pop_front() if not left.is_empty() else 0


# ---------------------------------------------------------------- 바닥의 무늬

## 광장의 한 칸: [색, 바닥 그림]
static func paving(one: Dictionary, p: Vector2i) -> Array:
	if one.has("small"):
		return _yard(int(one.get("tower", 0)), p)
	var c := int(Stations.core(one)) if Stations.is_end(one) else int(one["long"]) * 32
	var d := Vector2(p.x - c + 0.5, p.y - MID.y + 0.5)
	var u := p.x - c
	var v := p.y
	var far := d.length()
	var turn := fposmod(d.angle() / TAU, 1.0)
	match at(one["name"]):
		0:                               # 나침반의 별과 둥근 띠
			if far < 21.0:
				var ray := absf(fposmod(turn * 8.0 + 0.5, 1.0) - 0.5) * 2.0
				if far > 18.6 or far > 9.0 and far < 10.4:
					return ["5e646a", "floor_tile"]
				return ["8f7458" if ray < 0.5 - far * 0.024 else "d8d0be", "floor_tile"]
			return ["7c7a76" if posmod(u, 8) == 0 or posmod(v, 8) == 0 else ("d2cab8" if (floori(u / 8.0) + floori(v / 8.0)) % 2 else "c2b9a6"), "floor_tile"]
		1:                               # 붉은 벽돌 위의 크림빛 마름모
			if posmod(u + v, 14) < 2 or posmod(u - v, 14) < 2:
				return ["e0cfa8", "floor_tile"]
			return ["a4584a" if (u + v / 2) % 2 else "964c40", "floor_tile"]
		2:                               # 물결치는 벽돌과 파란 타일의 띠
			if absi(v - 28) in [5, 6] or posmod(u, 24) == 0:
				return ["4a6f9c" if (u + v) % 2 else "e8ecee", "floor_tile"]
			return [["b8674c", "a85a42", "c07458"][posmod(u + v * 2, 3)], "floor_tile"]
		3:                               # 바닥에 박힌 옛 선로들
			if posmod(v, 12) in [2, 5]:
				return ["9aa0a2", "floor_tile"]
			if posmod(v, 12) in [3, 4] and posmod(u, 3) == 0:
				return ["6a4630", "floor_tile"]
			return ["6e6a66" if (u / 3 + v / 3) % 2 else "7a746e", "floor_tile"]
		4:                               # 나무판을 깐 마당
			return [["a87c50", "b88a5c", "9c7046"][posmod(v + (u >> 3) * 2, 3)] if posmod(u + (v % 2) * 5, 10) else "7a5634", "floor_wood"]
		5:                               # 검은 돌 위로 뻗는 금빛 햇살
			if far > 7.0 and fposmod(turn * 16.0, 1.0) < 0.4:
				return ["b08a3c" if fposmod(turn * 16.0, 1.0) < 0.1 else "5c2032", "floor_tile"]
			return ["2c2a34" if (u + v) % 2 else "24222c", "floor_tile"]
		6:                               # 넓은 박석과 가운데의 어도
			if absi(u) < 4 or u == 3:
				return ["d6d0c0" if absi(u) < 3 else "8e897c", "floor_tile"]
			return ["7f7b70" if posmod(v, 4) == 0 or posmod(u + (v >> 2) * 3, 6) == 0 else ("b4afa2" if (u / 6 + v / 4) % 2 else "a8a396"), "floor_bare"]
		7:                               # 부채꼴로 깐 자갈돌
			var row := v >> 3
			var q := Vector2(posmod(u + (row % 2) * 8, 16) - 7.5, posmod(v, 8) + 1)
			var ring := int(q.length())
			return [["c8ac8a", "b0947a", "dcc6a4"][ring % 3], "floor_tile"]
		8:                               # 붉은 벽돌 길
			return ["e4d6b4" if posmod(u, 20) in [9, 10] and posmod(v, 20) in [7, 8] else ("a4553c" if (u + v) % 2 else "b4644a"), "floor_tile"]
	# 포그헤이븐: 검고 흰 물결
	return ["f0f0ea" if fposmod((v + sin(u * 0.42) * 1.7) / 4.4, 1.0) < 0.5 else "39505e", "floor_tile"]


static func _yard(no: int, p: Vector2i) -> Array:
	var tone: Array = [["cfd4d0", "a8b8c0"], ["a8a498", "8e8a7e"], ["a87c50", "94683e"], ["b8a078", "a04a3a"], ["b09468", "94784e"], ["b4afa2", "8e897c"], ["e4dcc8", "4a7a94"], ["a86a50", "6e5a50"], ["a4553c", "e0d0ac"], ["d8c0a8", "b88a80"]][no]
	var a := posmod(p.x - 47, 8)
	var b := posmod(p.y - 12, 8)
	return [tone[1] if a == 0 or b == 0 or (absi(a - 4) + absi(b - 4) < 2) else tone[0], "floor_wood" if no == 2 or no == 4 else "floor_tile"]


# ---------------------------------------------------------------- 놓기

## 물건 하나를 한가운데 자리로 놓아요. 둘레가 다른 물건도 역이 어느 쪽을 보든 화면에 같은 모양으로 서요
static func _stand(s: Sector, rng: RandomNumberGenerator, one: Dictionary, id: String, u: float, v: float, tall := false) -> void:
	if id == "tree":
		if s.has(Airport.area(one, Rect2i(int(u), int(v), 1, 1)).position):
			Airport._trees(s, rng, one, Rect2i(int(u), int(v), 1, 1), 1.0)
		return
	var d := Vector2i(Themes.SIZE[id][0], Themes.SIZE[id][1])
	if tall if id in Themes.TURN else int(one["face"]) % 2 == 1:
		d = Vector2i(d.y, d.x)
	Airport._put_as(s, one, id, floori(u - d.x * 0.5 + 0.01), floori(v - d.y * 0.5 + 0.01), d)


static func plaza(s: Sector, rng: RandomNumberGenerator, one: Dictionary, c: int) -> void:
	_stand(s, rng, one, "clk%d" % at(one["name"]), c + TOWER.x, TOWER.y)
	for e: Array in PLAN[one["name"]]:
		_stand(s, rng, one, e[0], c + e[1], e[2], e.size() > 3)
	for v: int in [8, 24, 42, 58]:       # 정문까지 이어지는 등
		for u: int in [-52, -30, -11, 11, 30, 52]:
			_stand(s, rng, one, "pzlamp", c + u, v)


## 마을 역의 마당: 역사 옆의 광장과 한가운데의 시계탑
static func yard(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var no: int = one.get("tower", 0)
	_stand(s, rng, one, "ht%d" % no, 47.5, 13.5)
	for e: Array in [["pzbed%d" % (no % 3), 34, 9], ["pzbed%d" % ((no + 1) % 3), 34, 18], ["pzbed%d" % ((no + 1) % 3), 58, 9], ["pzbed%d" % (no % 3), 58, 18], ["pzbench", 41, 14, true], ["pzbench", 54, 14, true], ["pzlamp", 29, 7], ["pzlamp", 41, 7], ["pzlamp", 54, 7], ["pzlamp", 29, 20], ["pzlamp", 41, 20], ["pzlamp", 54, 20]]:
		_stand(s, rng, one, e[0], e[1], e[2], e.size() > 3)
	for p: Vector2i in [Vector2i(34, 13), Vector2i(31, 13), Vector2i(61, 5), Vector2i(61, 13), Vector2i(61, 21)]:
		_stand(s, rng, one, "tree", p.x, p.y)
