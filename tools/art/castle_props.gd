extends "town_props.gd"
## 꿈나라 랜드의 성 (themes.gd의 land_e). 모퉁이 탑, 성문, 성벽, 본성의 현관과 옥상의 첨탑들을 따로 구워서 게임에서 이어 붙여요
const ST := 12                     # 쌓은 돌
const TL := 13                     # 지붕 기와
const WALL := "eadfca"
const TRIM := "f8f1e2"
const ROOF := "3b5680"
const ROOF2 := "31496f"
const PANE := "27405e"
const FLAG := "b8283a"


## 한가운데가 (u, v)이고 ang 쪽을 보는 납작한 판. 벽에서 out만큼 나와요
func _plate(u: float, v: float, ang: float, out: float, thick: float, half: float, z0: float, z1: float, col: String, mat := O, kind := 0) -> Array:
	var c := Vector2(u, v) + Vector2.from_angle(ang) * out
	return [c.x - thick, c.y - half, c.x + thick, c.y + half, z0, z1, col, mat, 0.0, kind, 0.0, 0.0, 0.0, ang]


## 위가 둥근 창. out = 가운데에서 벽까지
func arch(u: float, v: float, ang: float, out: float, half: float, z0: float, z1: float, sill := true) -> Array:
	var top := z1 - half * Z
	var w := half + 0.07
	var row: Array = [_plate(u, v, ang, out, 0.05, w, z0 - 2, top, TRIM), _plate(u, v, ang, out, 0.05, w, top - w * Z, top + w * Z, TRIM, O, 4),
		_plate(u, v, ang, out, 0.07, half, z0, top, PANE, G), _plate(u, v, ang, out, 0.07, half, top - half * Z, top + half * Z, PANE, G, 4),
		_plate(u, v, ang, out, 0.08, 0.016, z0, z1, TRIM)]
	if sill:
		row.append(_plate(u, v, ang, out + 0.03, 0.09, w + 0.05, z0 - 5, z0 - 1.5, TRIM))
	return row


## 둥근 탑 꼭대기의 뾰족지붕과 금빛 꼭지, 깃발
func cone(u: float, v: float, r: float, z: float, tall: float, flag := true, col := ROOF) -> Array:
	var row: Array = [cz(u, v, r * 1.04, z - 3, z + 1, GOLD), [u - r * 1.1, v - r * 1.1, u + r * 1.1, v + r * 1.1, z, z + tall * 0.16, col, TL, 0.0, 2, 0.26],
		[u - r * 0.83, v - r * 0.83, u + r * 0.83, v + r * 0.83, z + tall * 0.155, z + tall, col, TL, 0.0, 2, 0.965],
		ball(u, v, 0.1 + r * 0.03, z + tall - 4, z + tall + 6, GOLD), cz(u, v, 0.028, z + tall, z + tall + 34, GOLD)]
	if flag:
		row.append([u + 0.02, v - 0.02, u + 0.62, v + 0.02, z + tall + 17, z + tall + 32, FLAG, C, 0.0])
	return row


## 밖으로 벌어진 난간과 총안
func gallery(u: float, v: float, r: float, z: float, n: int, wide := 1.26) -> Array:
	var row: Array = [trunk(r, r * wide, z - 20, z, u, v, WALL, ST), cz(u, v, r * wide + 0.03, z - 1, z + 3, TRIM, O), cz(u, v, r * wide, z + 3, z + 13, WALL, ST), cz(u, v, r * wide - 0.16, z + 12.4, z + 13.4, "8d8676", O)]
	for i in n:
		row.append(_plate(u, v, TAU * (i + 0.5) / n, r * wide - 0.08, 0.09, r * wide * 1.9 / n, z + 12, z + 23, TRIM))
	return row


## 둥근 탑 하나. z0에서 z1까지가 몸통, 그 위로 한 단 좁은 방과 뾰족지붕
func tower(u: float, v: float, r: float, z0: float, z1: float, tall: float, rows: Array, n := 12, faces := [0.06, PI * 0.25, PI * 0.5 - 0.06]) -> Array:
	var out: Array = [cz(u, v, r, z0, z1 - 10, WALL, ST), trunk(r * 1.2, r, z0, z0 + 22, u, v, "cfc3ac", ST)]
	for z: float in rows:
		out += [cz(u, v, r + 0.05, z - 14, z - 10, TRIM, O)]
		for a: float in faces:
			out += arch(u, v, a, r - 0.02, 0.17 + r * 0.03, z, z + 36)
	out += gallery(u, v, r, z1, n)
	out += [cz(u, v, r * 0.84, z1, z1 + 52, WALL, ST), cz(u, v, r * 0.88, z1 + 44, z1 + 49, TRIM, O)]
	for a: float in faces:
		out += arch(u, v, a, r * 0.84 - 0.02, 0.16, z1 + 17, z1 + 41, false)
	return out + cone(u, v, r * 0.96, z1 + 52, tall)


## 지붕에 난 뾰족한 다락 창 (남쪽이나 동쪽을 봐요)
func dormer(u: float, v: float, east: bool, z: float, k := 1.0) -> Array:
	var h := 0.42 * k
	if east:
		return [b(u - 2.0, v - h, u, v + h, z, z + 24 * k, WALL, O), b(u - 0.02, v - h * 0.55, u + 0.02, v + h * 0.55, z + 3, z + 20 * k, PANE, G), b(u - 0.01, v - h * 0.7, u + 0.015, v + h * 0.7, z + 1, z + 22 * k, TRIM, O),
			[u - 2.2, v - h * 1.25, u + 0.1, v + h * 1.25, z + 24 * k, z + 52 * k, ROOF2, TL, 0.0, 0, 0.0, 0.0, 0.96], ball(u + 0.02, v, 0.06, z + 50 * k, z + 56 * k, GOLD)]
	return [b(u - h, v - 2.0, u + h, v, z, z + 24 * k, WALL, O), b(u - h * 0.55, v - 0.02, u + h * 0.55, v + 0.02, z + 3, z + 20 * k, PANE, G), b(u - h * 0.7, v - 0.01, u + h * 0.7, v + 0.015, z + 1, z + 22 * k, TRIM, O),
		[u - h * 1.25, v - 2.2, u + h * 1.25, v + 0.1, z + 24 * k, z + 52 * k, ROOF2, TL, 0.0, 0, 0.96, 0.0, 0.0], ball(u, v + 0.02, 0.06, z + 50 * k, z + 56 * k, GOLD)]


## 아치로 뚫린 벽. half = 뚫린 폭의 절반, z = 둥글어지기 시작하는 높이
func gate(u0: float, v0: float, u1: float, v1: float, top: float, half: float, z: float) -> Array:
	return [[u0, v0, u1, v1, 0, top, WALL, ST, 0.0, 6, half, 0.0, z / Z], [u0, v1 - 0.02, u1, v1 + 0.13, 0, top, TRIM, O, 0.0, 7, half, 0.0, z / Z]]


func castle() -> Dictionary:
	var out := {}
	var row: Array = []
	# ---- 본성 옥상 한가운데에 솟은 큰 첨탑 (12 x 12)
	row = [b(1.2, 1.2, 10.8, 10.8, 0, 96, WALL, ST), b(1.05, 1.05, 10.95, 10.95, 88, 93, TRIM, O), b(1.0, 1.0, 11.0, 11.0, 93, 97, GOLD),
		[1.0, 1.0, 11.0, 11.0, 97, 176, ROOF, TL, 0.0, 0, 0.62]]
	for i in 4:
		row += arch(2.6 + 2.27 * i, 10.8, PI * 0.5, -0.02, 0.42, 22, 78)
		row += arch(10.8, 2.6 + 2.27 * i, 0.0, -0.02, 0.42, 22, 78)
	row += dormer(4.6, 10.5, false, 103, 1.3) + dormer(7.4, 10.5, false, 103, 1.3) + dormer(10.5, 4.6, true, 103, 1.3) + dormer(10.5, 7.4, true, 103, 1.3)
	row += [cz(6, 6, 2.5, 90, 330, WALL, ST), cz(6, 6, 2.56, 196, 201, TRIM, O), cz(6, 6, 2.56, 262, 267, TRIM, O)]
	for a: float in [0.0, PI * 0.25, PI * 0.5]:
		row += arch(6, 6, a, 2.47, 0.3, 206, 254) + arch(6, 6, a, 2.47, 0.3, 272, 314)
	row += gallery(6, 6, 2.5, 342, 18, 1.2)
	row += [cz(6, 6, 1.95, 342, 420, WALL, ST), cz(6, 6, 2.02, 410, 416, TRIM, O)]
	for a: float in [0.0, PI * 0.25, PI * 0.5]:
		row += arch(6, 6, a, 1.93, 0.27, 364, 406, false)
	row += cone(6, 6, 2.1, 420, 250)
	for c: Vector2 in [Vector2(2.1, 9.9), Vector2(9.9, 9.9), Vector2(9.9, 2.1), Vector2(2.1, 2.1)]:
		row += [cz(c.x, c.y, 0.95, 0, 196, WALL, ST), cz(c.x, c.y, 1.0, 98, 103, TRIM, O), trunk(0.95, 1.16, 186, 200, c.x, c.y, WALL, ST), cz(c.x, c.y, 1.18, 199, 203, TRIM, O), cz(c.x, c.y, 0.98, 203, 226, WALL, ST)]
		if c.x + c.y > 10:
			row += arch(c.x, c.y, PI * 0.25, 0.94, 0.18, 122, 160)
		row += cone(c.x, c.y, 1.06, 226, 128, c.x + c.y > 14)
	out["spire"] = row
	# ---- 가파른 큰 지붕 (10 x 14)
	row = [b(0.3, 0.3, 9.7, 13.7, 0, 44, WALL, ST), b(0.12, 0.12, 9.88, 13.88, 42, 46, TRIM, O), b(0.08, 0.08, 9.92, 13.92, 46, 49, GOLD), [0.06, 0.06, 9.94, 13.94, 49, 190, ROOF, TL, 0.0, 0, 0.9, 0.0, 0.36], cv(5.0, 2.7, 11.3, 190, 0.1, GOLD), b(4.5, 2.62, 5.5, 11.38, 186, 190.5, ROOF2, TL)]
	for i in 9:
		row.append(ball(5.0, 3.0 + 1.0 * i, 0.12, 192, 204, GOLD))
	for i in 4:
		row += dormer(9.55, 2.5 + 3.0 * i, true, 55, 1.4) + arch(9.7, 2.5 + 3.0 * i, 0.0, -0.02, 0.26, 10, 36, false)
	for i in 2:
		row += dormer(3.3 + 3.4 * i, 13.6, false, 55, 1.4) + arch(3.3 + 3.4 * i, 13.7, PI * 0.5, -0.02, 0.26, 10, 36, false)
	for v: float in [2.4, 11.6]:
		row += [b(2.0, v - 0.35, 2.7, v + 0.35, 60, 200, WALL, ST), b(1.92, v - 0.43, 2.78, v + 0.43, 196, 202, TRIM, O)]
	out["keeproof"] = row
	# ---- 옥상 모퉁이의 작은 탑 (4 x 4)
	out["turret"] = tower(2, 2, 1.3, 0, 132, 150, [34, 86], 10)
	# ---- 본성에 기대어 선 큰 탑 (5 x 5)
	out["bastion"] = tower(2.5, 2.5, 1.85, 0, 336, 196, [48, 120, 192, 264], 13)
	# ---- 성벽 모퉁이의 낮고 굵은 탑 (5 x 5)
	row = tower(2.5, 2.5, 1.95, 0, 158, 142, [30, 96], 13)
	out["guard"] = row
	# ---- 성벽 (5 x 2)
	row = [b(0, 0.45, 5, 1.55, 0, 74, WALL, ST), b(0, 0.32, 5, 1.68, 0, 12, "cfc3ac", ST), b(0, 0.34, 5, 1.66, 68, 73, TRIM, O), b(0, 0.36, 5, 1.64, 73, 79, WALL, ST), b(0, 0.6, 5, 1.4, 78, 79.6, "8d8676", O)]
	for i in 5:
		row += [b(0.14 + i, 1.4, 0.72 + i, 1.64, 78, 92, TRIM, O), b(0.14 + i, 0.36, 0.72 + i, 0.6, 78, 92, TRIM, O)]
	for i in 2:
		row += [b(1.2 + 2.5 * i, 1.5, 1.3 + 2.5 * i, 1.57, 30, 56, "2a2c30", O), b(1.1 + 2.5 * i, 1.5, 1.4 + 2.5 * i, 1.565, 41, 45, "2a2c30", O)]
	row += [b(2.3, 1.5, 2.7, 1.86, 0, 50, "d8ccb4", ST), [2.3, 1.5, 2.7, 1.86, 50, 62, TRIM, O, 0.0, 0, 0.0, 0.0, 0.7]]
	out["curtainwall"] = row
	# ---- 성문 (15 x 4). 가운데 일곱 칸은 걸어서 지나가요
	row = tower(1.95, 2, 1.62, 0, 216, 160, [52, 132], 12) + tower(13.05, 2, 1.62, 0, 216, 160, [52, 132], 12)
	row += [b(3.2, 0.6, 11.8, 3.4, 180, 185, TRIM, O), b(3.2, 0.58, 11.8, 3.42, 185, 194, WALL, ST)] + gate(3.2, 0.7, 11.8, 3.3, 186, 3.5, 0)
	for i in 9:
		var u := 3.4 + 0.92 * i
		row += [b(u, 3.2, u + 0.52, 3.42, 194, 207, TRIM, O), b(u, 0.58, u + 0.52, 0.8, 194, 207, TRIM, O)]
	for i in 11:      # 반쯤 올라간 쇠창살
		row.append(b(4.22 + 0.655 * i, 1.94, 4.28 + 0.655 * i, 2.0, 92, 142, "3a3e42"))
	row += [b(4.0, 1.94, 11.0, 2.0, 104, 107, "3a3e42")]
	row += [[6.7, 3.3, 8.3, 3.44, 144, 180, GOLD, M, 0.06], [6.8, 3.36, 8.2, 3.48, 147, 177, FLAG, O, 0.05], ball(7.5, 3.47, 0.3, 151, 173, GOLD)]
	for u: float in [4.35, 10.65]:
		row += [b(u - 0.42, 3.34, u + 0.42, 3.4, 96, 172, FLAG, C), b(u - 0.42, 3.35, u + 0.42, 3.42, 100, 104, GOLD), b(u - 0.16, 3.36, u + 0.16, 3.42, 128, 146, GOLD), b(u - 0.5, 3.32, u + 0.5, 3.44, 171, 174, GOLD)]
	out["gatehouse"] = row
	# ---- 본성의 현관 (12 x 4). 가운데 네 칸으로 드나들어요
	row = [b(1.5, 0.0, 10.5, 2.1, 250, 256, TRIM, O),
		[1.5, 0.0, 10.5, 2.1, 256, 356, WALL, ST, 0.0, 0, 0.965, 0.0, 0.0], [1.3, 0.0, 10.7, 1.9, 262, 372, ROOF, TL, 0.0, 0, 0.965, 0.0, 0.0], b(1.5, 1.98, 10.5, 2.08, 132, 137, TRIM, O)]
	for s in 2:      # 박공의 금빛 테
		var u0 := 1.45 if s == 0 else 10.55
		row.append([minf(u0, 6.0), 2.05, maxf(u0, 6.0), 2.2, 256.0 + 51 - 4, 256.0 + 51 + 4, GOLD, M, 0.0, 4, 0.0, (102.0 if s == 0 else -102.0) / Z])
	row += gate(1.6, 0.0, 10.4, 2.0, 256, 2.0, 40)
	# 장미창
	row += [[4.35, 1.95, 7.65, 2.12, 194 - 1.65 * Z, 194 + 1.65 * Z, TRIM, O, 0.0, 1], [4.6, 1.97, 7.4, 2.15, 194 - 1.4 * Z, 194 + 1.4 * Z, "2f4f86", G, 0.0, 1]]
	for i in 8:
		row.append(_spoke(6.0, 2.13, 194, 1.42, PI * i / 8))
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8 + 0.2)
		row.append([6.0 + d.x * 0.98 - 0.24, 2.06, 6.0 + d.x * 0.98 + 0.24, 2.17, 194 + d.y * 0.98 * Z - 0.24 * Z, 194 + d.y * 0.98 * Z + 0.24 * Z, ["8a2a4a", "c8902a", "2a7a6a", "6a3a8a"][i % 4], G, 0.0, 1])
	row += [ring(6.0, 2.14, 194, 1.5, 0.05, GOLD), ring(6.0, 2.14, 194, 0.55, 0.05, GOLD), [5.6, 2.05, 6.4, 2.18, 194 - 0.4 * Z, 194 + 0.4 * Z, "c8902a", G, 0.0, 1]]
	for u: float in [1.3, 10.7]:
		row += [cz(u, 1.75, 1.12, 0, 262, WALL, ST), trunk(1.36, 1.12, 0, 20, u, 1.75, "cfc3ac", ST), cz(u, 1.75, 1.18, 132, 137, TRIM, O)]
		row += arch(u, 1.75, PI * 0.25, 1.1, 0.24, 52, 96) + arch(u, 1.75, PI * 0.25, 1.1, 0.24, 160, 210)
		row += gallery(u, 1.75, 1.12, 268, 10, 1.2) + [cz(u, 1.75, 0.95, 268, 306, WALL, ST)] + arch(u, 1.75, PI * 0.25, 0.93, 0.16, 282, 302, false) + cone(u, 1.75, 1.06, 306, 128)
	for u: float in [3.15, 8.85]:
		row += [b(u - 0.4, 2.0, u + 0.4, 2.08, 26, 124, FLAG, C), b(u - 0.4, 2.02, u + 0.4, 2.1, 32, 36, GOLD), b(u - 0.17, 2.04, u + 0.17, 2.1, 70, 88, GOLD), b(u - 0.5, 2.0, u + 0.5, 2.14, 122, 126, GOLD)]
	out["porch"] = row
	# ---- 안뜰: 나선으로 다듬은 나무, 깃대
	row = [b(0.18, 0.18, 0.82, 0.82, 0, 15, "d8ccb4", O, 0.03), b(0.14, 0.14, 0.86, 0.86, 13, 16, TRIM, O), cz(0.5, 0.5, 0.05, 14, 34, "6a4e36", W)]
	for i in 26:
		var a := i * 0.86
		var k := 1.0 - i / 30.0
		row.append(ball(0.5 + cos(a) * 0.19 * k, 0.5 + sin(a) * 0.19 * k, 0.09 + 0.17 * k, 28 + i * 2.5 - 9 * k, 34 + i * 2.5 + 7 * k, ["4a7a36", "3f6c30", "578a40"][i % 3], L))
	out["topiary"] = row
	out["banner"] = [cz(0.5, 0.5, 0.2, 0, 8, "d8ccb4", O), cz(0.5, 0.5, 0.04, 6, 146, "c8a040"), ball(0.5, 0.5, 0.07, 143, 150, GOLD), b(0.12, 0.47, 0.88, 0.53, 132, 135, "c8a040"), b(0.16, 0.51, 0.84, 0.54, 66, 132, FLAG, C), b(0.16, 0.53, 0.84, 0.55, 70, 73, GOLD), b(0.38, 0.53, 0.62, 0.55, 94, 112, GOLD),
		[0.16, 0.51, 0.5, 0.54, 56, 67, FLAG, C, 0.0, 0, 0.0, 0.0, 0.0], [0.5, 0.51, 0.84, 0.54, 60, 67, FLAG, C, 0.0]]
	# ---- 성 안: 옥좌, 갑옷, 기둥
	out["throne"] = [b(0.0, 0.0, 3.0, 2.0, 0, 5, "cfc3ac", ST), b(0.3, 0.1, 2.7, 1.6, 5, 10, "e4d8c0", O), b(0.9, 0.9, 2.1, 2.0, 4.6, 5.6, "8a1c2c", C), b(0.9, 0.5, 2.1, 1.62, 9.6, 10.6, "8a1c2c", C),
		b(1.05, 0.35, 1.95, 1.15, 10, 27, GOLD, M, 0.04), b(1.13, 0.45, 1.87, 1.2, 26, 31, "9a2034", C, 0.05), b(1.05, 0.3, 1.95, 0.46, 26, 68, GOLD, M, 0.05), b(1.14, 0.44, 1.86, 0.5, 31, 62, "9a2034", C, 0.04),
		b(1.0, 0.4, 1.14, 1.15, 28, 41, GOLD, M, 0.04), b(1.86, 0.4, 2.0, 1.15, 28, 41, GOLD, M, 0.04), ball(1.5, 0.38, 0.2, 60, 78, GOLD), ball(1.08, 0.38, 0.09, 66, 74, GOLD), ball(1.92, 0.38, 0.09, 66, 74, GOLD), ball(1.5, 0.47, 0.08, 65, 72, "b8283a", G),
		cz(0.42, 0.5, 0.05, 5, 58, GOLD), cz(0.42, 0.5, 0.2, 5, 10, GOLD), cz(0.42, 0.5, 0.17, 56, 60, GOLD), cz(0.42, 0.5, 0.05, 60, 70, "f4ecd8", O), cz(2.58, 0.5, 0.05, 5, 58, GOLD), cz(2.58, 0.5, 0.2, 5, 10, GOLD), cz(2.58, 0.5, 0.17, 56, 60, GOLD), cz(2.58, 0.5, 0.05, 60, 70, "f4ecd8", O)]
	out["armor"] = [b(0.2, 0.2, 0.8, 0.8, 0, 6, "5a3a28", W, 0.02), cz(0.4, 0.5, 0.075, 6, 27, "a8b0b6"), cz(0.6, 0.5, 0.075, 6, 27, "a8b0b6"), b(0.3, 0.42, 0.48, 0.7, 5, 10, "9aa2a8", M, 0.03), b(0.52, 0.42, 0.7, 0.7, 5, 10, "9aa2a8", M, 0.03),
		[0.32, 0.36, 0.68, 0.64, 26, 46, "b4bcc2", M, 0.07, 0, -0.18], b(0.32, 0.36, 0.68, 0.64, 25, 29, "6a4a30", C, 0.03), ball(0.26, 0.5, 0.12, 39, 49, "c4ccd0"), ball(0.74, 0.5, 0.12, 39, 49, "c4ccd0"), cz(0.24, 0.52, 0.055, 24, 42, "a8b0b6"), cz(0.76, 0.52, 0.055, 24, 42, "a8b0b6"),
		ball(0.5, 0.5, 0.13, 46, 59, "bcc4ca"), b(0.41, 0.6, 0.59, 0.635, 51, 53, "1a1c1e", O), [0.46, 0.38, 0.54, 0.56, 57, 68, "b8283a", C, 0.03, 0, 0.3], cz(0.86, 0.66, 0.022, 4, 62, "6a4a30", W), [0.8, 0.645, 0.92, 0.675, 58, 71, "c8d0d4", M, 0.0, 0, 0.95]]
	out["pillar"] = [b(0.14, 0.14, 0.86, 0.86, 0, 6, "d8ccb4", O, 0.02), cz(0.5, 0.5, 0.33, 6, 10, TRIM, O), cz(0.5, 0.5, 0.25, 10, 60, "e8dcc4", ST), cz(0.5, 0.5, 0.27, 12, 14, GOLD), cz(0.5, 0.5, 0.27, 56, 58, GOLD), trunk(0.25, 0.36, 59, 67, 0.5, 0.5, TRIM, O), b(0.12, 0.12, 0.88, 0.88, 67, 71, TRIM, O, 0.02)]
	return out


## 창살: (u, z)를 지나는 가는 막대를 각도 a로 눕혀요
func _spoke(u: float, v: float, z: float, r: float, a: float) -> Array:
	var d := Vector2(cos(a), sin(a)) * r
	return bar(v, u - d.x, z - d.y * Z, u + d.x, z + d.y * Z, 0.035, TRIM, O)
