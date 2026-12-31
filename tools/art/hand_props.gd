extends "sight_props.gd"
## 손으로 지은 것들 (carpentry.gd): 계단, 망루. own.py가 own.png에 모아요. 한 칸 = u, v 0~1, 네 방향으로 구워요
const PINE := "b98f5e"
const PINE2 := "a57c4c"
const PINE3 := "8c6840"
const NAIL := "5a5e64"


## 이름 → [조각들, 방향 수, 칸 크기, 발 자리]
func hand() -> Dictionary:
	var out := crops()
	out.merge({
		"o_stair": [steps_up(), 4, Vector2i(100, 150), Vector2i(50, 118)],
		"o_tower0": [lookout(false), 1, Vector2i(110, 210), Vector2i(55, 168)],       # 사다리가 남쪽
		"o_tower1": [lookout(true), 1, Vector2i(110, 210), Vector2i(55, 168)],        # 사다리가 동쪽
		"o_towerrail0": [handrails([1, 3], 1), 1, Vector2i(110, 210), Vector2i(55, 168)],
		"o_towerrail1": [handrails([1, 3], 3), 1, Vector2i(110, 210), Vector2i(55, 168)],
		# 함정 (snares.gd). 0 = 동서로 걸친 줄, 3이나 1 = 남북
		"o_wire": [wire_line(), 4, Vector2i(100, 80), Vector2i(50, 54)],
		"o_cans": [can_line(), 4, Vector2i(100, 80), Vector2i(50, 54)],
		"o_pit": [pit(false), 1, Vector2i(100, 80), Vector2i(50, 50)],
		# 숲 생활 (woods.gd)
		"o_tent": [tent(), 4, Vector2i(150, 130), Vector2i(75, 88)],
		"o_fire0": [campfire(false), 1, Vector2i(100, 80), Vector2i(50, 50)],
		"o_fire1": [campfire(true), 1, Vector2i(100, 80), Vector2i(50, 50)],
		"o_pitfull": [pit(true), 1, Vector2i(100, 80), Vector2i(50, 50)],
	})
	for n: int in [4, 8, 14, 20]:        # 벤 나무 (lumber.gd). 이름 끝의 b = 안 묶은 더미
		out["o_logs%d" % n] = [logs(n, true), 4, Vector2i(100, 90), Vector2i(50, 58)]
		out["o_logs%db" % n] = [logs(n, false), 4, Vector2i(100, 90), Vector2i(50, 58)]
	for id: String in ["mushroom", "badcap", "greens", "herb", "berry", "acorn", "ginseng"]:
		out["o_" + id] = [forage(id), 2, Vector2i(64, 60), Vector2i(32, 44)]
	return out


## 통나무 토막을 쌓은 것. 밑줄부터 하나씩 줄여 가며 쌓고, 묶었으면 밧줄을 두 군데 둘러요
func logs(n: int, tied: bool) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7 + 3
	var r := 0.066
	var row: int = {4: 3, 8: 4, 14: 5, 20: 6}[n]
	var left := n
	var z := r * Z
	var outline: Array = []
	while left > 0:
		var k := mini(row, left)
		outline.append([0.5 - (k - 1) * r, 0.5 + (k - 1) * r, z])
		for i in k:
			var u := 0.5 + (i - (k - 1) * 0.5) * r * 2.0
			var slip := rng.randf_range(-0.03, 0.03) * (1.0 if tied else 2.6)
			var bark: String = ["6e4f34", "7a5a3c", "644730", "82633f"][rng.randi() % 4]
			var fat := r * rng.randf_range(0.9, 1.0)
			out.append(stick(Vector3(u, 0.06 + slip, z), Vector3(u, 0.94 + slip, z), fat, fat * 0.96, bark))
			out.append(stick(Vector3(u, 0.05 + slip, z), Vector3(u, 0.95 + slip, z), fat * 0.82, fat * 0.8, "d9b680"))      # 갓 벤 단면
		left -= k
		row -= 1
		z += r * Z * 1.74
	if tied:
		for v: float in [0.27, 0.73]:
			var ring: Array[Vector3] = []
			var low: Array = outline[0]
			var top: Array = outline[-1]
			var o := r + 0.012
			ring.append_array([Vector3(low[0] - 0.02, v, low[2] - o * Z), Vector3(low[0] - o, v, low[2]), Vector3(top[0] - o * 0.8, v, top[2] + o * 0.6 * Z), Vector3(top[0], v, top[2] + o * Z),
				Vector3(top[1], v, top[2] + o * Z), Vector3(top[1] + o * 0.8, v, top[2] + o * 0.6 * Z), Vector3(low[1] + o, v, low[2]), Vector3(low[1] + 0.02, v, low[2] - o * Z)])
			for i in ring.size():
				out.append(stick(ring[i], ring[(i + 1) % ring.size()], 0.018, 0.018, "cdb27c", C))
	return out


## 널빤지로 짠 가파른 계단. 0 = 북쪽으로 올라가요 (v가 작은 쪽이 높아요)
func steps_up() -> Array:
	var out: Array = []
	var n := 7
	for i in n:
		var v := 0.94 - i * 0.13
		var z := (i + 1) * 72.0 / n
		out.append(b(0.12, v - 0.15, 0.88, v, z - 4.0, z, PINE if i % 2 else PINE2, W, 0.01))
		out.append(b(0.16, v - 0.145, 0.84, v - 0.125, z - 10.0, z - 3.0, PINE3, W))
	for u: float in [0.1, 0.9]:                  # 옆판과 난간
		out.append(rod(Vector3(u, 0.98, 2), Vector3(u, 0.04, 70), 0.035, 0.035, 0.0, PINE3))
		out.append(rod(Vector3(u, 0.98, 6), Vector3(u, 0.04, 74), 0.035, 0.035, 0.0, PINE3))
	for u: float in [0.12, 0.88]:
		out.append(b(u - 0.04, 0.03, u + 0.04, 0.11, 0, 72, PINE2, W, 0.01))
	return out


## 망루의 다리와 발판. 사다리는 남쪽(+v)이나 동쪽(+u)에 걸려 있어요
func lookout(east: bool) -> Array:
	var out: Array = []
	for u: float in [0.08, 0.92]:
		for v: float in [0.08, 0.92]:
			out.append(rod(Vector3(u, v, 0), Vector3(0.5 + (u - 0.5) * 0.92, 0.5 + (v - 0.5) * 0.92, 70), 0.05, 0.045, 0.0, PINE3))
			out.append(b(u - 0.09, v - 0.09, u + 0.09, v + 0.09, 0, 4, "8f8b80", ST, 0.03))
	for v: float in [0.09, 0.91]:                # 엇갈린 버팀목
		out += [rod(Vector3(0.09, v, 10), Vector3(0.91, v, 58), 0.025, 0.025, 0.0, PINE2), rod(Vector3(0.91, v, 10), Vector3(0.09, v, 58), 0.025, 0.025, 0.0, PINE2)]
	for u: float in [0.09, 0.91]:
		out += [rod(Vector3(u, 0.09, 10), Vector3(u, 0.91, 58), 0.025, 0.025, 0.0, PINE2), rod(Vector3(u, 0.91, 10), Vector3(u, 0.09, 58), 0.025, 0.025, 0.0, PINE2)]
	for i in 6:                                  # 발판의 널
		out.append(b(0.0, i / 6.0 + 0.008, 1.0, (i + 1) / 6.0 - 0.008, 68, 72, [PINE, PINE2, "c39a68"][i % 3], W, 0.005))
	out += [b(0.0, 0.0, 1.0, 0.05, 62, 68, PINE3, W), b(0.0, 0.95, 1.0, 1.0, 62, 68, PINE3, W)]
	for k: float in [0.34, 0.66]:                # 사다리
		out.append(rod(Vector3(1.1, k, 0), Vector3(1.0, k, 84), 0.025, 0.025, 0.0, PINE) if east else rod(Vector3(k, 1.1, 0), Vector3(k, 1.0, 84), 0.025, 0.025, 0.0, PINE))
	for i in 8:
		var at := 1.085 - i * 0.0115
		out.append(b(at, 0.33, at + 0.04, 0.67, 6 + i * 9.0, 9 + i * 9.0, PINE2, W) if east else b(0.33, at, 0.67, at + 0.04, 6 + i * 9.0, 9 + i * 9.0, PINE2, W))
	out += handrails([0, 2], -1)
	return out


## 난간. side: 0 북, 1 남, 2 서, 3 동. gap = 사다리가 올라오는 쪽. 앞쪽 난간은 위에 선 사람보다 나중에 그려요
func handrails(sides: Array, gap: int) -> Array:
	var out: Array = []
	for s: int in sides:
		var at: float = [0.03, 0.97, 0.03, 0.97][s]
		for p: float in [0.03, 0.97]:
			out.append(b(p - 0.03, at - 0.03, p + 0.03, at + 0.03, 72, 100, PINE3, W, 0.01) if s < 2 else b(at - 0.03, p - 0.03, at + 0.03, p + 0.03, 72, 100, PINE3, W, 0.01))
		for z: float in [82.0, 95.0]:
			for span: Array in ([[0.03, 0.32], [0.68, 0.97]] if s == gap else [[0.03, 0.97]]):
				out.append(b(span[0], at - 0.02, span[1], at + 0.02, z, z + 5.0, PINE, W, 0.005) if s < 2 else b(at - 0.02, span[0], at + 0.02, span[1], z, z + 5.0, PINE, W, 0.005))
	return out


## 막대 하나. rod와 달리 재질을 골라요
func stick(p: Vector3, q: Vector3, r0: float, r1: float, col: String, mat := W) -> Array:
	return [p, q, r0, r1, col, mat, 0.0]


## 말뚝 셋에 감아 놓은 철조망
func wire_line() -> Array:
	var out: Array = []
	for u: float in [0.04, 0.5, 0.96]:
		out.append(stick(Vector3(u, 0.4, 0), Vector3(u + 0.03, 0.62, 25), 0.03, 0.024, PINE3))
		out.append(stick(Vector3(u, 0.62, 0), Vector3(u + 0.03, 0.4, 25), 0.03, 0.024, PINE2))
	var last := Vector3.ZERO
	for i in 41:                                 # 용수철처럼 말린 줄
		var a := i * TAU / 8.0
		var at := Vector3(i / 40.0, 0.51 + cos(a) * 0.17, 13.0 + sin(a) * 9.5)
		if i > 0:
			out.append(stick(last, at, 0.011, 0.011, "a9adb0" if i % 5 else "8a6a50", M))
		if i % 2:
			out.append(stick(at - Vector3(0.02, 0.012, 1.3), at + Vector3(0.02, 0.012, 1.3), 0.009, 0.004, "c6cacc", M))
		last = at
	return out


## 정강이 높이로 친 줄에 매단 깡통
func can_line() -> Array:
	var out: Array = []
	for u: float in [0.05, 0.95]:
		out.append(stick(Vector3(u, 0.5, 0), Vector3(u, 0.5, 21), 0.028, 0.024, PINE3))
	var last := Vector3(0.05, 0.5, 18)
	for i in range(1, 9):
		var k := i / 8.0
		var at := Vector3(0.05 + 0.9 * k, 0.5, 18.0 - sin(k * PI) * 4.0)
		out.append(stick(last, at, 0.009, 0.009, "d8d2c0", O))
		last = at
	var cans := ["b8433a", "c9ccce", "4f7d8f", "c99a3a", "b9bcbe"]
	for i in 5:
		var u := 0.17 + i * 0.165
		var lean := [0.02, -0.03, 0.03, -0.01, 0.02][i] as float
		out.append(stick(Vector3(u, 0.5, 15), Vector3(u, 0.5, 11), 0.006, 0.006, "d8d2c0", O))
		out.append(stick(Vector3(u, 0.5, 10.5), Vector3(u + lean, 0.5 + lean, 4.0), 0.044, 0.044, cans[i], M))
		out.append(stick(Vector3(u, 0.5, 10.9), Vector3(u, 0.5, 10.4), 0.047, 0.047, "d6d9da", M))
	return out


## 대못을 박은 널을 깔아 둔 구덩이. full = 몸으로 메워진 것
func pit(full: bool) -> Array:
	var out: Array = [b(0.08, 0.08, 0.92, 0.92, 0, 0.7, "17120d", ST, 0.12)]
	for i in 26:                                 # 파낸 흙이 둘레에 쌓였어요
		var a := i * TAU / 26.0
		var r := 0.47 + 0.035 * sin(i * 2.7)
		var at := Vector3(0.5 + cos(a) * r, 0.5 + sin(a) * r, 0.6)
		out.append(stick(at, at + Vector3(0.02 * sin(i * 1.3), 0.02 * cos(i * 1.9), 1.0), 0.075 + 0.02 * sin(i * 4.1), 0.05, ["4a3926", "3f3020", "544230"][i % 3], ST))
	if full:
		for i in 5:
			var u := 0.26 + i * 0.12
			out.append(stick(Vector3(u, 0.3 + 0.08 * (i % 2), 1), Vector3(u + 0.08, 0.68, 2), 0.075, 0.06, ["4c4a46", "5a2a24", "3f4a56", "5c5340", "4a2420"][i], O))
		return out
	for i in 4:
		for j in 4:
			var at := Vector3(0.24 + i * 0.17 + 0.03 * sin(j * 2.0 + i), 0.24 + j * 0.17 + 0.03 * cos(i * 3.0 + j), 0.6)
			out.append(stick(at, at + Vector3(0.02 * sin(i + j * 2.0), 0.02 * cos(i * 2.0 + j), 11.0), 0.02, 0.003, "b4b8ba" if (i + j) % 3 else "8f5a48", M))
	return out


# ---------------------------------------------------------------- 텃밭에 자라는 것들 (farm.gd). 흙의 높이는 5.5
const SOIL := 5.0
const SPOTS: Array[Vector2] = [Vector2(0.29, 0.3), Vector2(0.71, 0.27), Vector2(0.27, 0.72), Vector2(0.72, 0.7)]


func crops() -> Dictionary:
	var size := Vector2i(96, 110)
	var foot := Vector2i(48, 82)
	var out := {"o_crop_sprout": [sprouts(), 1, size, foot], "o_crow": [scarecrow(), 1, size, foot], "o_hoops": [hoops(), 1, size, foot]}
	for id: String in ["radish", "spinach", "carrot", "cabbage", "potato", "tomato", "corn", "strawberry", "pumpkin", "wheat"]:
		for k in 3:
			out["o_crop_%s%d" % [id, k]] = [crop(id, k), 1, size, foot]
	return out


## 뿌리에서 휘어 나온 잎 하나. a = 방향, long = 옆으로, up = 위로, wide = 너비
func leaf(at: Vector2, a: float, long: float, up: float, wide: float, col: String, z := SOIL) -> Array:
	var d := Vector2.from_angle(a)
	var mid := at + d * long * 0.55
	var tip := at + d * long
	return [stick(Vector3(at.x, at.y, z), Vector3(mid.x, mid.y, z + up), wide * 0.4, wide, col, L), stick(Vector3(mid.x, mid.y, z + up), Vector3(tip.x, tip.y, z + up * 0.72), wide, wide * 0.25, col, L)]


func tuft(at: Vector2, n: int, long: float, up: float, wide: float, cols: Array, z := SOIL, off := 0.0) -> Array:
	var out: Array = []
	for i in n:
		out += leaf(at, TAU * i / n + off + 0.3 * sin(i * 2.3 + at.x * 9.0), long * (0.85 + 0.25 * sin(i * 1.7 + at.y * 7.0)), up * (0.85 + 0.25 * cos(i * 2.9 + at.x * 5.0)), wide, cols[i % cols.size()], z)
	return out


func sprouts() -> Array:
	var out: Array = []
	for i in 9:
		var at := Vector2(0.24 + 0.26 * (i % 3) + 0.02 * sin(i * 3.1), 0.24 + 0.26 * (i / 3) + 0.02 * cos(i * 2.3))
		out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x, at.y, SOIL + 3.2), 0.008, 0.008, "9ac070", L))
		for s: float in [-1.0, 1.0]:
			out.append(stick(Vector3(at.x, at.y, SOIL + 3.0), Vector3(at.x + 0.05 * s, at.y - 0.03 * s, SOIL + 5.0), 0.012, 0.022, "7ab048" if i % 2 else "8cbc56", L))
	return out


## k: 0 어린 것, 1 무성한 것, 2 다 익은 것
func crop(id: String, k: int) -> Array:
	var out: Array = []
	var big: float = [0.6, 1.0, 1.0][k]
	for i in 4:
		var at := SPOTS[i]
		var turn := i * 1.3
		match id:
			"radish":
				out += tuft(at, 6, 0.16 * big, 11.0 * big, 0.034, ["4f8a34", "5f9a3e", "467c30"], SOIL, turn)
				if k == 2:
					out += [stick(Vector3(at.x, at.y, SOIL), Vector3(at.x, at.y, SOIL + 4.0), 0.062, 0.05, "f0ece4", O), stick(Vector3(at.x, at.y, SOIL + 3.6), Vector3(at.x, at.y, SOIL + 5.2), 0.052, 0.03, "a8c878", O)]
			"spinach":
				out += tuft(at, 7, 0.15 * big, 6.5 * big, 0.044 * big, ["2f6a2c", "3a7a34", "2a5e28"], SOIL, turn)
				if k == 2:
					out += tuft(at, 5, 0.09, 9.0, 0.045, ["448a3c", "3a7a34"], SOIL, turn + 0.5)
			"carrot":
				for j in 9:                          # 깃털 같은 잎
					var a := j * TAU / 9.0 + turn
					var d := Vector2.from_angle(a) * 0.14 * big * (0.7 + 0.3 * (j % 2))
					out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x + d.x, at.y + d.y, SOIL + (12.0 + 3.0 * (j % 3)) * big), 0.007, 0.018, ["5a9a3a", "6aa844", "4e8a34"][j % 3], L))
				if k == 2:
					out.append(stick(Vector3(at.x, at.y, SOIL - 1.0), Vector3(at.x, at.y, SOIL + 3.4), 0.05, 0.042, "e47a2a", O))
			"cabbage":
				out += tuft(at, 8, 0.19 * big, 5.0 * big, 0.056 * big, ["6a9a58", "7aaa62", "5c8c4e"], SOIL, turn)
				if k > 0:
					var r := 0.075 if k == 1 else 0.125
					out.append(ball(at.x, at.y, r, SOIL, SOIL + r * 100.0, "a8cc7c", L))
					for j in 4 if k == 2 else 0:
						var d := Vector2.from_angle(j * 1.6 + turn) * 0.07
						out.append(ball(at.x + d.x, at.y + d.y, 0.075, SOIL + 0.5, SOIL + 9.5, ["94bc68", "9cc470"][j % 2], L))
			"potato":
				for j in 3 + k * 2:
					var d := Vector2.from_angle(j * 2.1 + turn) * 0.075 * big
					out += tuft(at + d, 4, 0.09 * big, 3.0, 0.036 * big, ["3f7030", "4a7e38", "38662c"], SOIL + 5.0 * big + (j % 3) * 2.6, turn + j)
					out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x + d.x, at.y + d.y, SOIL + 6.0 * big + (j % 3) * 2.6), 0.012, 0.01, "5a8a44", L))
				if k == 2:
					for j in 3:                      # 흙 위로 비어져 나온 알
						var d := Vector2.from_angle(j * 2.2 + turn) * 0.13
						out.append(ball(at.x + d.x, at.y + d.y, 0.045, SOIL - 1.0, SOIL + 3.6, ["c09a64", "b48c56"][j % 2], O))
			"tomato":
				var tall := 24.0 * big
				out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x, at.y, SOIL + 29.0), 0.013, 0.011, "a8845a"))
				for j in 3 + k * 2:
					out += tuft(at, 4, 0.12, 2.0, 0.036, ["457a34", "52883c", "3c6c2e"], SOIL + 3.0 + tall * j / (3.0 + k * 2), turn + j * 0.8)
				for j in 5 if k == 2 else 0:
					var d := Vector2.from_angle(j * 1.5 + turn) * 0.1
					out.append(ball(at.x + d.x, at.y + d.y, 0.045, SOIL + 4.0 + j * 4.0, SOIL + 8.0 + j * 4.0, "d23a28" if j % 4 else "e08a30", O))
			"corn":
				var tall: float = [20.0, 42.0, 44.0][k]
				out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x, at.y, SOIL + tall), 0.022, 0.014, "7a9a48", L))
				for j in 4 + k:
					out += leaf(at, j * 2.5 + turn, 0.2 * big, 9.0 * big, 0.026, ["5a8c38", "689a40", "50802f"][j % 3], SOIL + tall * (0.08 + 0.17 * j))
				for j in 3 if k > 0 else 0:             # 수꽃
					var d := Vector2.from_angle(j * 2.1 + turn) * 0.045
					out.append(stick(Vector3(at.x, at.y, SOIL + tall), Vector3(at.x + d.x, at.y + d.y, SOIL + tall + 6.0), 0.008, 0.009, "c8ac68", L))
				for j in 2 if k == 2 else 0:
					var d := Vector2.from_angle(j * 2.6 + turn + 0.6) * 0.055
					var z := SOIL + 16.0 + j * 7.0
					out += [stick(Vector3(at.x + d.x * 0.4, at.y + d.y * 0.4, z - 3.0), Vector3(at.x + d.x, at.y + d.y, z + 3.0), 0.03, 0.034, "8cae54", L), stick(Vector3(at.x + d.x, at.y + d.y, z + 3.0), Vector3(at.x + d.x * 1.35, at.y + d.y * 1.35, z + 8.0), 0.032, 0.014, "f0c63c", O)]
			"strawberry":
				out += tuft(at, 8, 0.14 * big, 5.0 * big, 0.044 * big, ["3f7c38", "4c8a42", "376e32"], SOIL, turn)
				for j in 2 if k == 1 else 0:
					var d := Vector2.from_angle(j * 3.0 + turn) * 0.09
					out.append(ball(at.x + d.x, at.y + d.y, 0.02, SOIL + 6.0, SOIL + 7.8, "f8f4ec", O))
				for j in 5 if k == 2 else 0:
					var d := Vector2.from_angle(j * 1.26 + turn) * 0.15
					out.append(stick(Vector3(at.x + d.x, at.y + d.y, SOIL + 3.6), Vector3(at.x + d.x * 1.06, at.y + d.y * 1.06, SOIL + 0.8), 0.036, 0.012, "d42a3a", O))
			"pumpkin":
				if i in [1, 2]:                      # 두 포기가 밭을 덮어요
					continue
				for j in 7 if k > 0 else 4:
					var d := Vector2.from_angle(j * 0.9 + turn * 2.0) * (0.1 + 0.05 * (j % 3)) * big * 1.5
					out.append(stick(Vector3(at.x, at.y, SOIL), Vector3(at.x + d.x, at.y + d.y, SOIL + 6.0), 0.01, 0.01, "6a9a48", L))
					out.append([at.x + d.x - 0.085 * big, at.y + d.y - 0.085 * big, at.x + d.x + 0.085 * big, at.y + d.y + 0.085 * big, SOIL + 5.0 + (j % 3) * 1.5, SOIL + 7.5 + (j % 3) * 1.5, ["44803a", "508e42", "3a7032"][j % 3], L, 0.0, 3])
			"wheat":
				for j in 9:
					var a := j * 2.4 + turn
					var from := at + Vector2.from_angle(a) * 0.1 * sqrt(j / 9.0)
					var to := at + Vector2.from_angle(a) * 0.17 * sqrt(j / 9.0)
					var tall: float = [12.0, 23.0, 25.0][k] + 2.5 * sin(j * 1.9 + i)
					var col: String = [["6aa040", "78ac48"], ["8aac50", "7ca048"], ["d4aa4c", "c89c40"]][k][j % 2]
					out.append(stick(Vector3(from.x, from.y, SOIL), Vector3(to.x, to.y, SOIL + tall), 0.009, 0.008, col, L))
					if k > 0:
						out.append(stick(Vector3(to.x, to.y, SOIL + tall), Vector3(to.x + (to.x - at.x) * 0.25, to.y + (to.y - at.y) * 0.25, SOIL + tall + 5.5), 0.017, 0.012, "a8bc60" if k == 1 else "e4be5c", L))
	if id == "pumpkin" and k == 2:
		for s: Array in [[0.66, 0.34, 0.12], [0.36, 0.66, 0.13], [0.72, 0.76, 0.09]]:
			for j in 6:                              # 골이 진 호박
				var d := Vector2.from_angle(j * TAU / 6.0) * float(s[2]) * 0.42
				out.append([s[0] + d.x - s[2] * 0.72, s[1] + d.y - s[2] * 0.72, s[0] + d.x + s[2] * 0.72, s[1] + d.y + s[2] * 0.72, SOIL - 0.5, SOIL + float(s[2]) * 78.0, ["dc7a24", "d06e1e"][j % 2], O, 0.0, 3])
			out.append(stick(Vector3(s[0], s[1], SOIL + s[2] * 74.0), Vector3(s[0] + 0.02, s[1], SOIL + s[2] * 74.0 + 4.0), 0.018, 0.012, "6a7a3a", L))
	return out


## 허수아비: 밭 뒤쪽 모서리에 서요
func scarecrow() -> Array:
	var u := 0.16
	var v := 0.16
	var out: Array = [stick(Vector3(u, v, 0), Vector3(u, v, 46), 0.026, 0.022, PINE3), stick(Vector3(u - 0.2, v + 0.2, 36), Vector3(u + 0.2, v - 0.2, 36), 0.018, 0.018, PINE2),
		stick(Vector3(u, v, 20), Vector3(u, v, 37), 0.085, 0.07, "7a4238", C), stick(Vector3(u, v, 14), Vector3(u, v, 21), 0.095, 0.08, "6c3a32", C),
		stick(Vector3(u, v, 36), Vector3(u - 0.17, v + 0.17, 34), 0.045, 0.04, "7a4238", C), stick(Vector3(u, v, 36), Vector3(u + 0.17, v - 0.17, 34), 0.045, 0.04, "7a4238", C),
		ball(u, v, 0.068, 38, 48, "cdb58a", C), cz(u, v, 0.13, 45, 46.4, "8a6c3c", C), cz(u, v, 0.07, 46, 51, "96763f", C)]
	for i in 6:                                      # 소매와 옷자락으로 삐져나온 짚
		var s := -1.0 if i % 2 else 1.0
		out.append(stick(Vector3(u + 0.17 * s, v - 0.17 * s, 34), Vector3(u + (0.22 + 0.012 * i) * s, v - (0.22 - 0.01 * i) * s, 30.0 - i), 0.008, 0.005, "d8b860", L))
		var d := Vector2.from_angle(i * 1.05) * 0.08
		out.append(stick(Vector3(u + d.x, v + d.y, 15), Vector3(u + d.x * 1.3, v + d.y * 1.3, 10), 0.008, 0.005, "d8b860", L))
	out += [b(u + 0.055, v + 0.03, u + 0.075, v + 0.045, 42.4, 44, "241c18", O), b(u + 0.03, v + 0.055, u + 0.045, v + 0.075, 42.4, 44, "241c18", O)]
	return out


## 비닐을 씌울 활대
func hoops() -> Array:
	var out: Array = []
	for v: float in [0.07, 0.5, 0.93]:
		for i in 10:
			var a := PI * i / 10.0
			var c := PI * (i + 1) / 10.0
			out.append(stick(Vector3(0.5 - cos(a) * 0.43, v, 6.0 + sin(a) * 27.0), Vector3(0.5 - cos(c) * 0.43, v, 6.0 + sin(c) * 27.0), 0.011, 0.011, "c8ced0", M))
	out.append(stick(Vector3(0.5, 0.07, 33.4), Vector3(0.5, 0.93, 33.4), 0.01, 0.01, "c8ced0", M))
	return out


# ---------------------------------------------------------------- 숲 생활 (woods.gd)

## 기둥 둘에 천을 씌운 천막. 0 = 남쪽으로 열려요
func tent() -> Array:
	var hut := func(u: float, v0: float, v1: float, z: float, col: String) -> Array: return [0.5 - u, v0, 0.5 + u, v1, 0, z, col, O, 0.008, 0, 0.965, 0.0, 0.0]
	var out: Array = [b(-0.04, -0.2, 1.04, 1.14, 0, 0.7, "4a4636", C, 0.05), hut.call(0.5, -0.18, 1.1, 46.0, "6a7552"), hut.call(0.52, 1.075, 1.105, 47.5, "535d40"), hut.call(0.52, -0.185, -0.155, 47.5, "535d40"),
		hut.call(0.31, 1.09, 1.116, 33.0, "1c1d16"), hut.call(0.52, -0.185, 1.105, 3.5, "4b5539")]
	out[-1][10] = 0.06
	for v: float in [0.25, 0.67]:                    # 천을 이은 자리
		out.append(hut.call(0.508, v, v + 0.02, 46.8, "535d40"))
	for side: float in [-1.0, 1.0]:                  # 걷어 놓은 문 자락과 땅에 박은 줄
		out.append(stick(Vector3(0.5 + side * 0.03, 1.125, 33), Vector3(0.5 + side * 0.3, 1.14, 3), 0.018, 0.04, "7d8763", C))
		out.append(stick(Vector3(0.5 + side * 0.17, 1.135, 19), Vector3(0.5 + side * 0.2, 1.16, 16), 0.034, 0.03, "d8c79a", C))
		for v: float in [-0.16, 0.46, 1.08]:
			out.append(stick(Vector3(0.5 + side * 0.36, v, 14), Vector3(0.5 + side * 0.68, v, 1), 0.007, 0.007, "d8d2c0", O))
			out.append(stick(Vector3(0.5 + side * 0.68, v, 0), Vector3(0.5 + side * 0.7, v, 5), 0.015, 0.012, PINE3))
	for v: float in [-0.17, 1.09]:
		out.append(stick(Vector3(0.5, v, 40), Vector3(0.5, v, 53), 0.02, 0.018, PINE2))
	out.append(stick(Vector3(0.42, 1.12, 1.5), Vector3(0.62, 1.18, 1.5), 0.05, 0.05, "9a5a3c", C))      # 문간에 나온 담요 끝
	return out


## 돌을 두른 모닥불. 0 = 꺼진 것, 1 = 타는 것
func campfire(lit: bool) -> Array:
	var out: Array = [cz(0.5, 0.5, 0.27, 0, 1.0, "2a2420" if not lit else "3a1c10", ST)]
	for i in 11:
		var a := i * TAU / 11.0
		var r := 0.055 + 0.012 * sin(i * 2.7)
		out.append(ball(0.5 + cos(a) * 0.31, 0.5 + sin(a) * 0.31, r, 0, 8.0 + 2.5 * sin(i * 1.9), ["8a867e", "77736c", "98948a"][i % 3], ST))
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		out.append(stick(Vector3(0.5 + cos(a) * 0.25, 0.5 + sin(a) * 0.25, 1.5), Vector3(0.5 - cos(a) * 0.03, 0.5 - sin(a) * 0.03, 13.0 if lit else 6.0), 0.036, 0.028, ["5a3c24", "3a2a1e", "6a4a2c"][i % 3] if lit else ["2c2622", "3a322c", "241f1c"][i % 3]))
	for i in 7 if lit else 0:
		out.append(ball(0.5 + 0.12 * cos(i * 2.4), 0.5 + 0.12 * sin(i * 2.4), 0.03, 1, 4.5, "ff8a2a" if i % 2 else "e8541c", O))
	return out


func cap(at: Vector2, tall: float, r: float, top: String, stem: String, ring := false) -> Array:
	var lean := Vector2(0.02 * sin(at.x * 40.0), 0.02 * cos(at.y * 33.0))
	var q := at + lean
	var out: Array = [stick(Vector3(at.x, at.y, 0), Vector3(q.x, q.y, tall), r * 0.34, r * 0.28, stem, O), ball(q.x, q.y, r, tall - 1.5, tall + r * 34.0, top, O), cz(q.x, q.y, r * 0.93, tall - 1.6, tall - 0.2, stem, O)]
	if ring:
		out.append(cz(at.x + lean.x * 0.6, at.y + lean.y * 0.6, r * 0.5, tall * 0.58, tall * 0.58 + 1.0, "f0ece0", O))
	return out


func forage(id: String) -> Array:
	var c := Vector2(0.5, 0.5)
	match id:
		"mushroom":
			return cap(Vector2(0.44, 0.46), 8.0, 0.105, "9a6432", "e8dcc2") + cap(Vector2(0.62, 0.52), 5.5, 0.075, "a87040", "e8dcc2") + cap(Vector2(0.46, 0.66), 4.0, 0.055, "8c5a2c", "e8dcc2")
		"badcap":
			return cap(Vector2(0.46, 0.46), 11.0, 0.1, "8d9d78", "eceadc", true) + cap(Vector2(0.62, 0.58), 7.5, 0.07, "9aa888", "eceadc", true)
		"greens":
			return tuft(c, 7, 0.17, 8.0, 0.034, ["6aa648", "5c963e", "78b456"], 0.0) + tuft(c, 4, 0.08, 12.0, 0.026, ["8cc466", "7ab456"], 0.0, 0.5)
		"herb":
			var out := tuft(c, 6, 0.15, 7.0, 0.024, ["5a8a5c", "6a9a6a"], 0.0)
			for i in 5:
				var d := Vector2.from_angle(i * 1.26) * 0.07
				out.append(stick(Vector3(c.x, c.y, 0), Vector3(c.x + d.x, c.y + d.y, 15.0 + 2.0 * sin(i * 2.0)), 0.008, 0.006, "6a9a5a", L))
				out.append(ball(c.x + d.x, c.y + d.y, 0.026, 14.0 + 2.0 * sin(i * 2.0), 17.0 + 2.0 * sin(i * 2.0), "b49ae0" if i % 2 else "cbb6ee", O))
			return out
		"berry":
			var out := tuft(c, 9, 0.24, 11.0, 0.05, ["3f7a3a", "4a8a42", "356a32"], 0.0) + tuft(c, 6, 0.13, 16.0, 0.045, ["4f9048", "5a9a50"], 0.0, 0.4)
			for i in 9:
				var a := i * 2.4
				out.append(ball(c.x + cos(a) * (0.09 + 0.02 * (i % 4)), c.y + sin(a) * (0.09 + 0.02 * (i % 4)), 0.03, 10.5 + 2.0 * (i % 3), 14.0 + 2.0 * (i % 3), ["cc2444", "b01a3a", "dc3a50"][i % 3], G))
			return out
		"acorn":
			var out: Array = []
			for i in 6:
				var at := c + Vector2.from_angle(i * 2.4) * (0.06 + 0.03 * i)
				var way := Vector2.from_angle(i * 1.7) * 0.05
				out.append(stick(Vector3(at.x, at.y, 1.8), Vector3(at.x + way.x, at.y + way.y, 1.8), 0.036, 0.022, "b07c3c", O))
				out.append(stick(Vector3(at.x - way.x * 0.35, at.y - way.y * 0.35, 1.9), Vector3(at.x, at.y, 1.9), 0.026, 0.042, "6a4a2a", O))
			for i in 4:
				out += leaf(c + Vector2.from_angle(i * 1.57 + 0.4) * 0.1, i * 1.57, 0.12, 1.4, 0.045, ["a8742c", "8a5a28", "b88a3c"][i % 3], 0.2)
			return out
	var out := tuft(c, 5, 0.17, 10.0, 0.04, ["4a8a48", "5a9a52"], 0.0)        # 산삼: 빨간 열매
	out.append(stick(Vector3(0.5, 0.5, 0), Vector3(0.5, 0.5, 15), 0.01, 0.008, "7aa05a", L))
	for i in 7:
		var d := Vector2.from_angle(i * 0.9) * 0.035
		out.append(ball(0.5 + d.x, 0.5 + d.y, 0.024, 14.0 + (i % 2) * 1.6, 17.0 + (i % 2) * 1.6, "d8241c", G))
	return out
