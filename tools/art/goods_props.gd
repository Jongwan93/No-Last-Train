extends "interior_props.gd"
## 같은 가구의 다른 모습들 (wares.gd가 골라 써요). 진열대마다 다른 물건, 창고마다 다른 짐, 집마다 다른 소파와 침대.
## goods.py가 own.png에 모아요. 이름은 "sofa_2"처럼 가구 이름과 번호이고, 0번은 처음부터 있던 그림이에요

const STEEL := "767c7a"

## 물건 하나: [폭, 높이, 모양(0 상자, 2 통), 재질, 둥글기, 색들, 덧붙일 것]
const PRODUCTS := {
	"can": [0.078, 6.4, 2, M, 0.01, ["c23a30", "2f6fae", "d9a02c", "3f8a4c", "e6e0d2", "7a4a8a"], "lid"],
	"cola": [0.07, 7.2, 2, M, 0.01, ["c8242a", "2050a0", "2c8a48", "e08a24", "1e2024"], "lid"],
	"bottle": [0.066, 8.4, 2, G, 0.015, ["3f6a48", "7d4f28", "a8c8d4", "6b2e2c"], "neck"],
	"pet": [0.072, 8.2, 2, G, 0.02, ["a8d4e4", "e8a03a", "5a3420", "7ac46a", "d8e8ee"], "cap"],
	"cereal": [0.135, 10.2, 0, O, 0.006, ["e0a02c", "c8402f", "3a7ac0", "5a9a4a", "e8dcc0", "8a4a9a"], "band"],
	"bag": [0.14, 9.6, 0, C, 0.035, ["d8382c", "f0b428", "2f86c8", "3a9a52", "8a4aa0", "e87a34", "2c2e34"], "badge"],
	"milk": [0.08, 9.6, 0, O, 0.008, ["f4f4f0", "f0ece2", "f4e4e8"], "band"],
	"jar": [0.085, 6.2, 2, G, 0.015, ["a83a2c", "d8a040", "8a5a2c", "7a9a4a", "c8b88a"], "top"],
	"soap": [0.115, 9.4, 0, O, 0.03, ["f0f2f2", "2f86c8", "e86a9a", "4ab08a", "f0b428", "7a5ab8"], "cap"],
	"roll": [0.2, 9.0, 0, C, 0.045, ["f4f2ec", "eef0f2", "f2e8e4"], "badge"],
	"small": [0.075, 5.4, 0, O, 0.006, ["f0f4f2", "3a9a82", "d84a5a", "4a7ac0", "f0c040", "e8e0d4"], "band"],
	"cup": [0.115, 5.2, 2, O, 0.01, ["f0ece0", "c8302a", "e8a02c", "2f2c2c"], "top"],
	"tube": [0.06, 7.6, 2, O, 0.015, ["f4f0ee", "e8a0b4", "6ab0b8", "2a2c30", "d8b070"], "cap"],
	"fruit": [0.1, 4.4, 3, O, 0.05, ["d83a2a", "e88a24", "7aa83a", "f0d048", "8a2a4a"], ""],
	"leaf": [0.13, 6.0, 3, C, 0.06, ["5a9a3c", "7ab04a", "3f7a34", "c8d48a"], ""],
	"tray": [0.16, 2.6, 0, O, 0.008, ["f2f0ea", "2c2c2e", "e8e4dc"], "meat"],
	"paint": [0.12, 8.0, 2, M, 0.01, ["c8cccd", "b8bcbd", "d0d4d4"], "label"],
	"toy": [0.13, 7.6, 3, C, 0.05, ["c88a54", "e8a8b8", "7ab0d0", "f0d060", "8a8a92"], "ear"],
	"book": [0.045, 9.8, 0, O, 0.004, ["7a2f2b", "2f4a63", "b8923c", "3c6a50", "67435f", "d8d0bc", "2c2c30"], ""],
}


func box(u0: float, v0: float, u1: float, v1: float, z0: float, z1: float, col: String, mat := O, soft := 0.01, kind := 0) -> Array:
	return [u0, v0, u1, v1, z0, z1, col, mat, soft, kind]


## 선반 한 줄을 물건으로 채워요. 같은 물건이 두세 개씩 나란히 있고, 군데군데 비거나 쓰러져 있어요
func stock(u0: float, u1: float, v0: float, v1: float, z: float, room: float, kinds: Array, salt: int, gone := 0.14) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = salt * 7919 + 13
	var out: Array = []
	var u := u0 + r.randf() * 0.02
	while u < u1 - 0.04:
		var p: Array = PRODUCTS[kinds[r.randi() % kinds.size()]]
		var col: String = p[5][r.randi() % p[5].size()]
		var w: float = p[0]
		for i in r.randi_range(2, 4):
			if u + w > u1:
				u = u1
				break
			if r.randf() > gone:
				out += one(p, u, minf(v1, 1.0) - r.randf() * 0.025, w, v1 - v0, z, minf(p[1], room), col, r)
			u += w + 0.007
		u += 0.012 + (r.randf_range(0.05, 0.14) if r.randf() < gone else 0.0)
	return out


func one(p: Array, u: float, v1: float, w: float, deep: float, z: float, h: float, col: String, r: RandomNumberGenerator) -> Array:
	var kind: int = p[2]
	var mat: int = p[3]
	var d := minf(deep, w * 1.06 if kind != 0 else maxf(0.1, minf(deep, 0.2)))       # 통은 둥글게, 상자는 뒤로 깊게
	var v0 := v1 - d
	if kind == 2 and r.randf() < 0.05:                       # 쓰러진 통
		return [box(u, v1 - w, minf(u + h / 39.0, u + w * 2.0), v1, z, z + w * 39.0, col, mat, 0.01, 4)]
	var out: Array = [box(u, v0, u + w, v1, z, z + h * (1.0 if p[6] in ["", "badge", "band", "lid", "meat", "label", "ear"] else 0.78), col, mat, p[4], kind)]
	var mid := u + w * 0.5
	match p[6]:
		"lid": out.append(box(u + w * 0.08, v0 + w * 0.08, u + w * 0.92, v1 - w * 0.08, z + h, z + h + 0.5, "d0d4d6", M, 0.0, 2))
		"neck":
			out.append(box(mid - w * 0.2, v1 - d * 0.5 - w * 0.2, mid + w * 0.2, v1 - d * 0.5 + w * 0.2, z + h * 0.74, z + h, col, mat, 0.0, 2))
			out.append(box(u - 0.001, v0 - 0.001, u + w + 0.001, v1 + 0.001, z + h * 0.24, z + h * 0.52, "efe8d6", O, 0.0, 2))
		"cap": out.append(box(mid - w * 0.24, v1 - d * 0.5 - w * 0.24, mid + w * 0.24, v1 - d * 0.5 + w * 0.24, z + h * 0.76, z + h, ["f4f4f4", "2c5aa0", "c83a30", "2c2e32"][r.randi() % 4], O, 0.0, 2))
		"top": out.append(box(u, v0, u + w, v1, z + h * 0.78, z + h, ["e8e4da", "c8302a", "3a3c40", "d8a43c"][r.randi() % 4], M, 0.0, 2))
		"band": out.append(box(u - 0.002, v1 - 0.006, u + w + 0.002, v1 + 0.004, z + h * 0.44, z + h * 0.72, ["f6f2e6", "2f5f9a", "d83a30", "f0c43c"][r.randi() % 4], O, 0.0))
		"badge": out.append(box(u + w * 0.2, v1 - 0.012, u + w * 0.8, v1 + 0.006, z + h * 0.34, z + h * 0.7, ["f8f4e6", "f0d040", "e8f0f4"][r.randi() % 3], O, 0.01))
		"label": out.append(box(u - 0.001, v0 - 0.001, u + w + 0.001, v1 + 0.001, z + h * 0.18, z + h * 0.72, ["3a78b8", "d8a02c", "b8402f", "4a8a5a", "e8e4da"][r.randi() % 5], O, 0.0, 2))
		"meat": out.append(box(u + w * 0.1, v0 + d * 0.12, u + w * 0.9, v1 - d * 0.12, z + h * 0.7, z + h + 1.0, ["c84a48", "e89a8a", "e8b070", "f0e4d4"][r.randi() % 4], O, 0.02))
		"ear":
			out.append(box(u + w * 0.12, v1 - d * 0.8, u + w * 0.88, v1 - d * 0.2, z + h * 0.55, z + h + 2.2, col, C, 0.05, 3))
	return out


## 색을 통째로 바꿔요. 원래의 밝고 어두운 차이는 그대로 남아요. want = {재질: 색}
func dye(parts: Array, want: Dictionary, keep: Array = []) -> Array:
	var top := {}
	for p: Array in parts:
		if want.has(p[7]) and not keep.has(p[6]):
			top[p[7]] = maxf(top.get(p[7], 0.01), Color(String(p[6])).get_luminance())
	return parts.map(func(p: Array) -> Array:
		if not want.has(p[7]) or keep.has(p[6]):
			return p
		var q := p.duplicate()
		var k: float = lerpf(1.0, Color(String(p[6])).get_luminance() / top[p[7]], 0.75)
		q[6] = Color(Color(String(want[p[7]])) * k, 1.0).to_html(false)
		return q)


## 꼭 집은 색만 바꿔요
func swap(parts: Array, want: Dictionary) -> Array:
	return parts.map(func(p: Array) -> Array:
		if not want.has(p[6]):
			return p
		var q := p.duplicate()
		q[6] = want[p[6]]
		return q)


func carton(u0: float, v0: float, u1: float, v1: float, z0: float, z1: float, col := "a8845a", tape := "d0bc90") -> Array:
	var mid := (v0 + v1) * 0.5
	return [box(u0, v0, u1, v1, z0, z1, col, O, 0.008), box(u0 - 0.002, mid - 0.025, u1 + 0.002, mid + 0.025, z1 - (z1 - z0) * 0.24, z1 + 0.3, tape, O, 0.0),
		box(u0 + (u1 - u0) * 0.14, v1 - 0.004, u0 + (u1 - u0) * 0.46, v1 + 0.004, z0 + (z1 - z0) * 0.3, z0 + (z1 - z0) * 0.62, "efe9dc", O, 0.0)]


func sack(u0: float, v0: float, u1: float, v1: float, z: float, h: float, col: String, mark: String) -> Array:
	return [box(u0, v0, u1, v1, z, z + h, col, C, minf(0.07, h / 90.0)), box(u0 + (u1 - u0) * 0.24, v1 - 0.05, u1 - (u1 - u0) * 0.24, v1 + 0.004, z + h * 0.3, z + h * 0.66, mark, O, 0.01)]


func drum(u: float, v: float, z: float, r: float, h: float, col: String) -> Array:
	var out := [box(u - r, v - r, u + r, v + r, z, z + h, col, M, 0.01, 2), box(u - r * 0.86, v - r * 0.86, u + r * 0.86, v + r * 0.86, z + h, z + h + 0.5, "3a3e42", M, 0.0, 2)]
	for k: float in [0.02, 0.34, 0.66, 0.96]:
		out.append(box(u - r - 0.008, v - r - 0.008, u + r + 0.008, v + r + 0.008, z + h * k, z + h * k + 1.3, col, M, 0.0, 2))
	out.append(box(u + r * 0.3, v - r * 0.2, u + r * 0.62, v + r * 0.12, z + h, z + h + 1.4, "b8bcbe", M, 0.0, 2))
	return out


func tote(u0: float, v0: float, u1: float, v1: float, z: float, h: float, col: String, lid := "") -> Array:
	var out := [box(u0, v0, u1, v1, z, z + h, col, O, 0.015), box(u0 - 0.012, v0 - 0.012, u1 + 0.012, v1 + 0.012, z + h - 1.6, z + h, col if lid == "" else lid, O, 0.01)]
	if lid == "":
		out.append(box(u0 + 0.03, v0 + 0.03, u1 - 0.03, v1 - 0.03, z + h - 0.5, z + h + 0.2, "3a3a3c", O, 0.0))
	out.append(box(u0 + (u1 - u0) * 0.34, v1 - 0.002, u1 - (u1 - u0) * 0.34, v1 + 0.006, z + h * 0.42, z + h * 0.68, "f0ece0", O, 0.0))
	return out


# ---------------------------------------------------------------- 가게 진열대

func gondola(edge: String, board: String, rows: Array, salt: int, gone := 0.1) -> Array:
	var out: Array = [box(0.0, 0.2, 1.0, 0.8, 0, 3, board, M), box(0.0, 0.47, 1.0, 0.53, 0, 37, board, M), box(0.0, 0.24, 1.0, 0.76, 13, 14.4, board, M), box(0.0, 0.28, 1.0, 0.72, 25, 26.4, board, M),
		box(0.0, 0.755, 1.0, 0.77, 12.6, 15, edge, O, 0.0), box(0.0, 0.715, 1.0, 0.73, 24.6, 27, edge, O, 0.0)]
	for i in 3:
		var z: float = [3.0, 14.4, 26.4][i]
		out += stock(0.02, 0.98, 0.56, [0.75, 0.73, 0.69][i], z, [9.4, 9.8, 9.6][i], rows[i], salt + i, gone)
		out += stock(0.02, 0.98, 0.28, 0.45, z, [9.4, 9.8, 9.6][i], rows[i], salt + 10 + i, gone + 0.1)
	return out


func open_case(trim: String, rows: Array, salt: int, gone := 0.08, body := "e8ebec") -> Array:
	var out: Array = [box(0.0, 0.0, 1.0, 0.08, 0, 58, body, M), box(0.0, 0.0, 1.0, 0.56, 0, 9, body, M, 0.02), box(0.0, 0.0, 1.0, 0.42, 54, 59, body, M, 0.02), box(0.02, 0.38, 0.98, 0.41, 53, 54.2, "f4fbff", X, 0.0), box(0.0, 0.415, 1.0, 0.43, 55, 58.4, trim, O, 0.0),
		box(0.0, 0.08, 1.0, 0.44, 21, 22.2, "c4cacc", M), box(0.0, 0.08, 1.0, 0.38, 32, 33.2, "c4cacc", M), box(0.0, 0.08, 1.0, 0.34, 43, 44.2, "c4cacc", M), box(0.0, 0.56, 1.0, 0.575, 3, 6, trim, O, 0.0)]
	for i in 4:
		out += stock(0.03, 0.97, [0.2, 0.18, 0.16, 0.14][i], [0.52, 0.42, 0.36, 0.32][i], [9.0, 22.2, 33.2, 44.2][i], [10.5, 9.2, 9.2, 8.8][i], rows[i], salt + i, gone)
	return out


func cooler(head: String, body: String, rows: Array, salt: int, gone := 0.1) -> Array:
	var out: Array = [box(0.08, 0.0, 0.92, 0.46, 0, 54, body, M, 0.02), box(0.12, 0.44, 0.88, 0.475, 5, 46, "39505a", G), box(0.08, 0.44, 0.92, 0.48, 47, 53, head, O), box(0.485, 0.45, 0.515, 0.54, 5, 46, "c4c9ca", M), box(0.08, 0.44, 0.92, 0.48, 1, 4.5, "8e9698", M),
		box(0.455, 0.53, 0.47, 0.55, 18, 32, "e4e8ea", M), box(0.53, 0.53, 0.545, 0.55, 18, 32, "e4e8ea", M), box(0.3, 0.478, 0.7, 0.486, 48.6, 51.4, "f8f6ee", O, 0.0)]
	for i in 4:
		out.append(box(0.13, 0.44, 0.87, 0.53, 5.0 + i * 10.2, 5.7 + i * 10.2, "c4cacc", M, 0.0))
		out += stock(0.14, 0.86, 0.44, 0.53, 5.7 + i * 10.2, 8.6, rows[i % rows.size()], salt + i, gone)
	return out


## 벽에 붙은 쇠 선반 (가게)
func wall_shelf(board: String, back: String, rows: Array, salt: int, gone := 0.14) -> Array:
	var out: Array = [box(0.02, 0.02, 0.98, 0.08, 0, 50, back, O), box(0.02, 0.04, 0.98, 0.5, 0, 4, board, W)]
	for i in 3:
		out.append(box(0.02, 0.04, 0.98, [0.48, 0.44, 0.4][i], 16.0 + i * 12.0, 17.3 + i * 12.0, board, W))
		out.append(box(0.02, [0.48, 0.44, 0.4][i], 0.98, [0.49, 0.45, 0.41][i], 15.6 + i * 12.0, 17.6 + i * 12.0, "f2eee2", O, 0.0))
	for i in 4:
		out += stock(0.06, 0.94, 0.1, [0.48, 0.46, 0.42, 0.36][i], [4.0, 17.3, 29.3, 41.3][i], [11.0, 9.8, 9.8, 8.6][i], rows[i], salt + i, gone)
	out += [box(0.0, 0.02, 0.04, 0.5, 0, 50, board, W), box(0.96, 0.02, 1.0, 0.5, 0, 50, board, W)]
	return out


# ---------------------------------------------------------------- 창고

func rack_frame(post: String, beam: String) -> Array:
	var out: Array = []
	for u: float in [0.04, 0.91]:
		for v: float in [0.05, 0.47]:
			out.append(box(u, v, u + 0.05, v + 0.05, 0, 54, post, M, 0.0))
	for z: float in [4.0, 21.0, 38.0]:
		out.append(box(0.04, 0.05, 0.96, 0.52, z, z + 1.6, "9aa09e", M, 0.0))
		out.append(box(0.04, 0.5, 0.96, 0.535, z - 0.8, z + 2.0, beam, M, 0.0))
	return out


func racks() -> Array:
	var blue := rack_frame("2f4f7a", "e07a24")
	var grey := rack_frame("5d6362", "8a908e")
	var green := rack_frame("3a5a48", "3a5a48")
	return [
		# 크기가 다른 종이 상자들
		blue + carton(0.1, 0.1, 0.5, 0.48, 5.6, 17) + carton(0.54, 0.14, 0.88, 0.48, 5.6, 14, "b8946a") + carton(0.12, 0.1, 0.38, 0.46, 22.6, 32, "9a764c") + carton(0.41, 0.1, 0.88, 0.47, 22.6, 35) + carton(0.16, 0.12, 0.62, 0.46, 39.6, 51, "b08c60") + carton(0.66, 0.14, 0.86, 0.42, 39.6, 47, "c8a87c"),
		# 색색의 플라스틱 통
		grey + tote(0.1, 0.1, 0.36, 0.47, 5.6, 11, "2f6fae") + tote(0.38, 0.1, 0.64, 0.47, 5.6, 11, "2f6fae") + tote(0.66, 0.1, 0.9, 0.47, 5.6, 11, "c8402f") + tote(0.1, 0.1, 0.36, 0.47, 22.6, 11, "d8a02c") + tote(0.38, 0.1, 0.64, 0.47, 22.6, 11, "3f8a5a") + tote(0.1, 0.1, 0.5, 0.47, 39.6, 12, "c8d0d2", "2f6fae") + tote(0.54, 0.1, 0.9, 0.47, 39.6, 12, "c8d0d2", "c8402f"),
		# 페인트와 연장
		green + stock(0.1, 0.9, 0.2, 0.47, 5.6, 9, ["paint"], 701, 0.1) + stock(0.1, 0.56, 0.2, 0.47, 22.6, 9, ["paint", "soap"], 702, 0.1) + [box(0.6, 0.14, 0.88, 0.42, 22.6, 30, "b8342a", M, 0.02), box(0.62, 0.26, 0.86, 0.3, 30, 32.4, "2a2c2e", M, 0.01, 4), box(0.14, 0.2, 0.34, 0.4, 39.6, 48, "e0a02c", M, 0.03, 2), box(0.16, 0.22, 0.32, 0.38, 48, 49, "3a3c3e", O, 0.0, 2),
			box(0.42, 0.16, 0.84, 0.22, 39.6, 43, "8a6238", W, 0.01), box(0.42, 0.26, 0.88, 0.32, 39.6, 43, "9a7044", W, 0.01), box(0.44, 0.2, 0.86, 0.26, 43, 46.4, "93683c", W, 0.01)],
		# 휴지와 종이 묶음
		grey + [box(0.1, 0.1, 0.46, 0.48, 5.6, 18, "f2f0ea", C, 0.05), box(0.49, 0.1, 0.88, 0.48, 5.6, 18, "eef2f4", C, 0.05), box(0.16, 0.47, 0.4, 0.486, 9, 14, "3a86c0", O, 0.01), box(0.56, 0.47, 0.8, 0.486, 9, 14, "e07a9a", O, 0.01), box(0.14, 0.1, 0.5, 0.48, 22.6, 34, "f4f2ec", C, 0.05), box(0.2, 0.47, 0.44, 0.486, 26, 31, "3a86c0", O, 0.01)]
			+ carton(0.55, 0.12, 0.88, 0.47, 22.6, 27.4, "e8e4dc", "3a78b8") + carton(0.55, 0.12, 0.88, 0.47, 27.6, 32.4, "e8e4dc", "3a78b8") + carton(0.2, 0.12, 0.54, 0.47, 39.6, 44.4, "e8e4dc", "c8402f") + carton(0.22, 0.13, 0.56, 0.47, 44.6, 49.4, "e8e4dc", "c8402f"),
		# 포대와 통조림 상자
		blue + sack(0.1, 0.1, 0.5, 0.48, 5.6, 8, "e0d4b8", "b83a2c") + sack(0.52, 0.1, 0.9, 0.48, 5.6, 8, "d8ccb0", "b83a2c") + sack(0.12, 0.12, 0.48, 0.48, 13.0, 6.5, "e0d4b8", "b83a2c") + [box(0.1, 0.12, 0.5, 0.48, 22.6, 24.4, "b08c60", O), box(0.54, 0.12, 0.9, 0.48, 22.6, 24.4, "b08c60", O)]
			+ stock(0.11, 0.49, 0.2, 0.47, 23.6, 7, ["can"], 721, 0.0) + stock(0.55, 0.89, 0.2, 0.47, 23.6, 7, ["jar"], 722, 0.1) + stock(0.1, 0.7, 0.2, 0.46, 39.6, 9, ["jar", "soap"], 723, 0.2),
		# 거의 다 가져간 선반
		grey + carton(0.58, 0.14, 0.84, 0.44, 5.6, 13, "9a764c") + [box(0.16, 0.3, 0.3, 0.4, 22.6, 24.0, "b8b0a0", O), box(0.44, 0.2, 0.52, 0.28, 22.6, 29, "c23a30", M, 0.01, 2), box(0.2, 0.16, 0.56, 0.44, 39.6, 40.8, "a8845a", O), box(0.54, 0.3, 0.74, 0.42, 39.6, 41.0, "b8946a", O)],
		# 타이어와 호스
		green + [box(0.1, 0.1, 0.46, 0.46, 5.6, 11, "1c1d20", O, 0.05, 2), box(0.1, 0.1, 0.46, 0.46, 11.2, 16.6, "202124", O, 0.05, 2), box(0.52, 0.1, 0.88, 0.46, 5.6, 11, "1c1d20", O, 0.05, 2), box(0.2, 0.2, 0.36, 0.36, 15.8, 16.9, "3c4044", M, 0.0, 2), box(0.62, 0.2, 0.78, 0.36, 10.4, 11.3, "3c4044", M, 0.0, 2),
			box(0.14, 0.12, 0.46, 0.44, 22.6, 27, "3f8a4c", O, 0.04, 2), box(0.22, 0.2, 0.38, 0.36, 26.4, 27.4, "26402c", O, 0.0, 2), box(0.54, 0.14, 0.88, 0.44, 22.6, 32, "b8342a", M, 0.02), box(0.58, 0.43, 0.84, 0.446, 25, 29.4, "e8e4da", O, 0.0), box(0.14, 0.14, 0.44, 0.42, 39.6, 49, "2c5a8a", O, 0.03), box(0.5, 0.18, 0.68, 0.36, 39.6, 50, "e8b42c", O, 0.02, 2)],
	]


func crate_wood(u0: float, v0: float, u1: float, v1: float, z: float, h: float, tone: String, slat: String) -> Array:
	var out: Array = [box(u0 + 0.01, v0 + 0.01, u1 - 0.01, v1 - 0.01, z, z + h, tone, W, 0.0)]
	for i in 3:
		var a := z + h * (0.03 + i * 0.335)
		out.append(box(u0, v1 - 0.012, u1, v1 + 0.006, a, a + h * 0.27, slat, W, 0.0))
		out.append(box(u1 - 0.012, v0, u1 + 0.006, v1, a, a + h * 0.27, slat, W, 0.0))
	return out


func heaps() -> Array:
	var beer := func(u0: float, v0: float, z: float, col: String, full: bool) -> Array:
		var out := [box(u0, v0, u0 + 0.38, v0 + 0.3, z, z + 9, col, O, 0.012), box(u0 + 0.025, v0 + 0.025, u0 + 0.355, v0 + 0.275, z + 8.4, z + 9.2, "1e1e20", O, 0.0), box(u0 + 0.1, v0 + 0.298, u0 + 0.28, v0 + 0.306, z + 3, z + 6, "f4f0e4", O, 0.0)]
		if full:
			for i in 12:
				var u := u0 + 0.06 + (i % 4) * 0.087
				var v := v0 + 0.06 + (i / 4) * 0.088
				out.append(box(u - 0.022, v - 0.022, u + 0.022, v + 0.022, z + 8, z + 12, "6a4420", G, 0.0, 2))
		return out
	return [
		# 크기가 다른 종이 상자 더미
		carton(0.05, 0.06, 0.52, 0.5, 0, 16) + carton(0.55, 0.1, 0.94, 0.48, 0, 12, "b8946a") + carton(0.1, 0.54, 0.44, 0.92, 0, 11, "9a764c") + carton(0.1, 0.1, 0.46, 0.44, 16, 28, "b08c60") + carton(0.56, 0.14, 0.86, 0.44, 12, 20, "c8a87c") + [box(0.52, 0.6, 0.9, 0.9, 0, 1.4, "b8946a", O), box(0.56, 0.56, 0.94, 0.84, 1.4, 2.8, "a8845a", O)],
		# 쌀과 밀가루 포대
		sack(0.06, 0.08, 0.5, 0.5, 0, 9, "e4dac0", "2f6a9a") + sack(0.52, 0.06, 0.95, 0.48, 0, 9, "dcd0b4", "b83a2c") + sack(0.08, 0.52, 0.5, 0.92, 0, 8.5, "e0d4b8", "b83a2c") + sack(0.16, 0.14, 0.6, 0.54, 8.6, 8.5, "e8dec6", "2f6a9a") + sack(0.6, 0.54, 0.94, 0.9, 0, 15, "d8c8a4", "3f7a4a"),
		# 기름통
		drum(0.28, 0.3, 0, 0.21, 31, "2f5f9a") + drum(0.72, 0.3, 0, 0.21, 31, "b8402c") + drum(0.5, 0.72, 0, 0.21, 31, "3f6a4c"),
		# 병이 든 상자
		beer.call(0.06, 0.08, 0.0, "c8302a", false) + beer.call(0.06, 0.08, 9.4, "c8302a", false) + beer.call(0.06, 0.08, 18.8, "c8302a", true) + beer.call(0.54, 0.1, 0.0, "2f6a3c", false) + beer.call(0.54, 0.1, 9.4, "2f6a3c", true) + beer.call(0.3, 0.56, 0.0, "e0a02c", true),
		# 청소 도구와 사다리
		[box(0.1, 0.5, 0.42, 0.82, 1, 13, "e8b42c", O, 0.02), box(0.14, 0.54, 0.38, 0.78, 12.4, 13.4, "4a6a74", G, 0.0), box(0.25, 0.64, 0.28, 0.67, 10, 50, "b08a5a", W, 0.0, 2), box(0.18, 0.6, 0.35, 0.72, 11, 16, "e8e4da", C, 0.03),
			box(0.14, 0.06, 0.18, 0.1, 0, 54, "d8d4ca", M, 0.0), box(0.46, 0.06, 0.5, 0.1, 0, 54, "d8d4ca", M, 0.0)] + range(6).map(func(i: int) -> Array: return box(0.15, 0.065, 0.49, 0.095, 6.0 + i * 8.4, 7.6 + i * 8.4, "c8c4ba", M, 0.0))
			+ tote(0.56, 0.08, 0.92, 0.44, 0, 15, "2f6fae") + stock(0.58, 0.92, 0.5, 0.62, 0, 9, ["soap"], 741, 0.0) + [box(0.6, 0.68, 0.9, 0.9, 0, 7, "f2f0ea", C, 0.05)],
		# 새 나무 궤짝
		crate_wood(0.05, 0.06, 0.54, 0.5, 0, 18, "b08a58", "c8a26c") + crate_wood(0.57, 0.08, 0.95, 0.44, 0, 14, "a47e4e", "bc9660") + crate_wood(0.1, 0.1, 0.48, 0.44, 18, 13, "b8925e", "d0aa74") + crate_wood(0.42, 0.52, 0.88, 0.92, 0, 15, "a8824f", "c29c66"),
		# 비닐로 감싼 짐과 접힌 상자
		[box(0.06, 0.1, 0.56, 0.6, 0, 3, "b08a58", W), box(0.08, 0.12, 0.54, 0.58, 3, 27, "c8d8e0", G, 0.03), box(0.12, 0.16, 0.5, 0.5, 4, 26, "b8946a", O)] + range(5).map(func(i: int) -> Array: return box(0.62 + i * 0.05, 0.06, 0.645 + i * 0.05, 0.56, 0, 26.0 - i * 2.0, ["a8845a", "b8946a", "9a764c", "b08c60", "c8a87c"][i], O, 0.0))
			+ carton(0.3, 0.64, 0.66, 0.94, 0, 10, "b8946a") + [box(0.72, 0.66, 0.92, 0.86, 0, 5, "d8c49a", O, 0.02, 2), box(0.77, 0.71, 0.87, 0.81, 4.4, 5.3, "3a3026", O, 0.0, 2)],
	]


func pallets() -> Array:
	var base: Array = []
	for i in 5:
		base.append(box(0.04, 0.05 + i * 0.196, 0.96, 0.14 + i * 0.196, 3, 5, ["a8824f", "b8925e"][i % 2], W, 0.0))
	for u: float in [0.05, 0.45, 0.85]:
		base.append(box(u, 0.05, u + 0.1, 0.92, 0, 3, "8a683e", W, 0.0))
	var water: Array = []
	for i in 9:
		water.append_array([box(0.07 + (i % 3) * 0.29, 0.07 + (i / 3) * 0.285, 0.34 + (i % 3) * 0.29, 0.335 + (i / 3) * 0.285, 5, 16, "b8dcea", G, 0.03), box(0.07 + (i % 3) * 0.29, 0.07 + (i / 3) * 0.285, 0.34 + (i % 3) * 0.29, 0.335 + (i / 3) * 0.285, 9, 12.6, "3a86c0", O, 0.03)])
	for i in 5:
		water.append_array([box(0.07 + (i % 3) * 0.29, 0.07 + (i / 3) * 0.285, 0.34 + (i % 3) * 0.29, 0.335 + (i / 3) * 0.285, 16.4, 27, "b8dcea", G, 0.03), box(0.07 + (i % 3) * 0.29, 0.07 + (i / 3) * 0.285, 0.34 + (i % 3) * 0.29, 0.335 + (i / 3) * 0.285, 20, 23.6, "3a86c0", O, 0.03)])
	var bricks: Array = []
	for i in 24:
		var z := 5.0 + (i / 8) * 6.2
		bricks.append(box(0.1 + (i % 4) * 0.2, 0.12 + (i / 4 % 2) * 0.38, 0.29 + (i % 4) * 0.2, 0.48 + (i / 4 % 2) * 0.38, z, z + 5.8, ["a8543c", "b4604a", "9a4a36", "bc6c52"][(i * 7 + i / 3) % 4], O, 0.006))
	return [base + water, base + bricks,
		base + sack(0.08, 0.08, 0.5, 0.48, 5, 8, "c8ccc8", "3a5a8a") + sack(0.52, 0.08, 0.92, 0.48, 5, 8, "c0c4c0", "3a5a8a") + sack(0.08, 0.5, 0.5, 0.9, 5, 8, "c4c8c4", "3a5a8a") + sack(0.52, 0.5, 0.92, 0.9, 5, 8, "c8ccc8", "3a5a8a") + sack(0.1, 0.1, 0.5, 0.5, 12.4, 8, "ccd0cc", "3a5a8a") + sack(0.5, 0.12, 0.9, 0.5, 12.4, 8, "c4c8c4", "3a5a8a") + sack(0.24, 0.2, 0.66, 0.6, 19.6, 8, "c8ccc8", "3a5a8a")]


# ---------------------------------------------------------------- 살림살이

func books(wood: String, back: String, salt: int, rows: Array) -> Array:
	var out: Array = [box(0.05, 0.0, 0.95, 0.05, 0, 54, back, W), box(0.03, 0.0, 0.08, 0.34, 0, 55, wood, W), box(0.92, 0.0, 0.97, 0.34, 0, 55, wood, W), box(0.03, 0.0, 0.97, 0.35, 53.4, 55.4, wood, W), box(0.05, 0.0, 0.95, 0.33, 0, 4, wood, W)]
	for i in 3:
		out.append(box(0.05, 0.0, 0.95, 0.33, 15.4 + i * 12.6, 16.8 + i * 12.6, wood, W))
	for i in 4:
		out += stock(0.1, 0.92, 0.08, 0.29, [4.0, 16.8, 29.4, 42.0][i], 10.0, rows[i], salt + i, 0.16)
	return out


func bloom(pot: String, kind: int) -> Array:
	if kind == 0:                                  # 길쭉한 잎
		var out: Array = [box(0.34, 0.34, 0.66, 0.66, 0, 17, pot, O, 0.02, 2), box(0.37, 0.37, 0.63, 0.63, 16.6, 17.6, "4a3826", O, 0.0, 2)]
		for i in 9:
			var at := Vector2.from_angle(i * 2.4) * (0.03 + 0.012 * i) + Vector2(0.5, 0.5)
			out.append([at.x - 0.035, at.y - 0.012, at.x + 0.035, at.y + 0.012, 17, 33.0 + (i * 7 % 5) * 3.6, ["4a7a44", "5d8f50", "3d6a3c"][i % 3], C, 0.02, 0, 0.35])
		return out
	if kind == 1:                                  # 선인장
		return [box(0.3, 0.3, 0.7, 0.7, 0, 11, pot, O, 0.03, 2), box(0.34, 0.34, 0.66, 0.66, 10.6, 11.6, "b89a6a", O, 0.0, 2), box(0.43, 0.43, 0.57, 0.57, 11, 42, "4f8a52", C, 0.06, 2), box(0.57, 0.46, 0.7, 0.55, 22, 26, "4f8a52", C, 0.04), box(0.63, 0.455, 0.72, 0.555, 23, 35, "579458", C, 0.05, 2), box(0.3, 0.46, 0.43, 0.55, 18, 22, "4f8a52", C, 0.04), box(0.28, 0.455, 0.37, 0.555, 19, 30, "579458", C, 0.05, 2), box(0.46, 0.46, 0.54, 0.54, 41, 45, "e8789a", L_, 0.03, 3)]
	var out: Array = [box(0.3, 0.3, 0.7, 0.7, 0, 14, pot, O, 0.02), box(0.33, 0.33, 0.67, 0.67, 13.6, 14.6, "4a3826", O, 0.0)]      # 넓은 잎과 꽃
	for i in 8:
		var at := Vector2.from_angle(i * 2.4) * (0.1 + 0.014 * i) + Vector2(0.5, 0.5)
		out.append(box(at.x - 0.12, at.y - 0.12, at.x + 0.12, at.y + 0.12, 15.0 + (i * 5 % 7) * 1.7, 25.0 + (i * 5 % 7) * 1.9, ["3f7a40", "55904a", "477f3c"][i % 3], C, 0.08, 3))
	for i in 5:
		var at := Vector2.from_angle(i * 1.26 + 0.3) * 0.15 + Vector2(0.5, 0.5)
		out.append(box(at.x - 0.04, at.y - 0.04, at.x + 0.04, at.y + 0.04, 27.0 + i % 3, 31.0 + i % 3, ["f4f0ea", "f0b8c8", "f2d35a"][i % 3], C, 0.03, 3))
	return out
const L_ := 3


## base = 처음부터 있던 가구들의 조각
func goods(base: Dictionary) -> Dictionary:
	var out := {}
	var add := func(id: String, list: Array) -> void:
		for i in list.size():
			out["%s_%d" % [id, i + 1]] = list[i]
	add.call("gondola", [
		gondola("e8a02c", "e8ecec", [["bag"], ["bag", "cereal"], ["bag", "cup"]], 100), gondola("2f8a4a", "dfe3e4", [["can", "jar"], ["can"], ["jar", "can"]], 120), gondola("2f6fb8", "e4e7e8", [["pet"], ["pet", "bottle"], ["cola"]], 140),
		gondola("c83a30", "d8cdb8", [["cereal"], ["cereal", "small"], ["cup", "cereal"]], 160), gondola("7a4ab0", "eceff0", [["roll"], ["soap"], ["soap", "tube"]], 180), gondola("8a9296", "d4d8d8", [["cereal"], ["can"], ["bag"]], 200, 0.72),
		gondola("2a9a82", "f4f6f6", [["small"], ["small", "tube"], ["tube", "small"]], 220), gondola("3a3c40", "4a4e54", [["cola", "pet"], ["cup"], ["bag"]], 240)])
	add.call("opencase", [open_case("2f6fb8", [["pet"], ["cola"], ["pet", "cola"], ["bottle"]], 300), open_case("3f9a4a", [["fruit"], ["leaf"], ["fruit"], ["leaf", "fruit"]], 320, 0.04, "3c4448"), open_case("c8402f", [["tray"], ["tray"], ["tray"], ["jar"]], 340), open_case("e8b42c", [["milk"], ["milk", "pet"], ["cup"], ["small"]], 360), open_case("8a9296", [["tray"], ["pet"], ["milk"], ["small"]], 380, 0.74)])
	add.call("cooler", [cooler("c8242a", "c8302a", [["cola"], ["cola"], ["pet"], ["cola"]], 400), cooler("2c6a3c", "24282c", [["bottle"]], 420), cooler("2f86c8", "eef0f0", [["pet"], ["pet"], ["milk"], ["pet"]], 440), cooler("8a9296", "d0d4d4", [["cola", "pet"]], 460, 0.68)])
	add.call("shelf", [wall_shelf("b08a5c", "e8e0d0", [["cereal"], ["jar", "can"], ["small", "jar"], ["cup"]], 500), wall_shelf("e4e8e8", "cfd6d8", [["roll"], ["soap"], ["tube", "soap"], ["small"]], 520), wall_shelf("4a4e54", "6a7078", [["paint"], ["paint", "jar"], ["small"], ["can"]], 540),
		wall_shelf("d8b48a", "7ab0b8", [["toy"], ["toy", "small"], ["book"], ["toy"]], 560), wall_shelf("7a5232", "d8ccb4", [["bottle"], ["bottle"], ["jar"], ["bottle"]], 580), wall_shelf("a8aeb0", "c8cccc", [["cereal"], ["can"], ["soap"], ["small"]], 600, 0.74)])
	add.call("rack", racks())
	add.call("crates", heaps())
	add.call("pallet", pallets())
	add.call("bookshelf", [books("ece8de", "d8d4ca", 800, [["book"], ["book"], ["toy", "book"], ["book"]]), books("2c2c30", "3c3c42", 820, [["book"], ["jar", "book"], ["book"], ["small"]]), books("c8a06a", "b48c58", 840, [["roll"], ["book"], ["book"], ["toy"]]), books("6a3c28", "58301f", 860, [["book"], ["book"], ["book"], ["bottle"]])])
	add.call("clothesrack", [["e8e4da", "b8c8d4", "d8b8c0", "c8d4b8", "f0e8d0"], ["2c3440", "3c3c40", "5a3a34", "24282c", "6a6e74"], ["d84a3a", "e8a83a", "3a8ac0", "4aa068", "e87a9a"]].map(func(cols: Array) -> Array:
		return [box(0.08, 0.26, 0.11, 0.3, 0, 44, "8a8f92", M), box(0.89, 0.26, 0.92, 0.3, 0, 44, "8a8f92", M), box(0.06, 0.12, 0.13, 0.46, 0, 2, "8a8f92", M), box(0.87, 0.12, 0.94, 0.46, 0, 2, "8a8f92", M), box(0.06, 0.26, 0.94, 0.3, 43, 45, "b8bcbe", M)] + _row(0.13, 0.87, 0.12, 0.46, 12.0, 29, 15, cols, C, 900 + cols[0].hex_to_int() % 97)))
	var cloth := func(id: String, cols: Array) -> void: add.call(id, cols.map(func(c: String) -> Array: return dye(base[id], {C: c}, ["8a5a3f"])))
	var wood := func(id: String, cols: Array) -> void: add.call(id, cols.map(func(c: String) -> Array: return dye(base[id], {W: c})))
	cloth.call("sofa", ["4a6690", "a4a8ae", "c8963c", "a8503f", "d4c4a4"])
	cloth.call("loungesofa", ["4a5a6a", "8a9a84", "b8503c"])
	cloth.call("vipsofa", ["2c2c30", "c8a878"])
	add.call("bed", [["47597a", "b8503f", "8d97a6", "e0a898", "5c4129", "e8e2d4", "54402b", "d8d2c4", "3d2d1e", "c8c2b4"], ["47597a", "6a8a6c", "8d97a6", "b8c8b0", "5c4129", "3a2a20", "54402b", "33251c", "3d2d1e", "2a1e16"], ["47597a", "d8d0c0", "8d97a6", "8a8478", "5c4129", "b08a5c", "54402b", "a07c50", "3d2d1e", "8a683e"],
		["47597a", "e0b048", "8d97a6", "f0dca0", "5c4129", "8a9096", "54402b", "7a8086", "3d2d1e", "6a7076"], ["47597a", "8a6a9a", "8d97a6", "d0bcd8", "5c4129", "c89a6a", "54402b", "b88a5c", "3d2d1e", "a07a50"]].map(func(s: Array) -> Array:
			var want := {}
			for i in s.size() / 2:
				want[s[i * 2]] = s[i * 2 + 1]
			return swap(base["bed"], want)))
	wood.call("wardrobe", ["ece8de", "4a342a", "a4b4a4", "d0aa78"])
	wood.call("counter", ["eceae4", "44586a", "4a3a30", "9aac98"])
	wood.call("desk", ["e8e4da", "4a3a32", "c8a070"])
	wood.call("table", ["e8e2d4", "4a3428", "c89a62"])
	wood.call("dinetable", ["ece6da", "5a3a28", "8a9a90"])
	wood.call("tv", ["e4e0d6", "2c2c30"])
	wood.call("register", ["e4e0d8", "4a6a7a", "a8502f"])
	wood.call("reception", ["e8e4dc", "4a5a68"])
	wood.call("coffeebar", ["3f5a4a", "e4ded2"])
	wood.call("schooldesk", ["d8c8a8"])
	wood.call("bench", ["4a7a9a", "b8bcbe"])
	add.call("fridge", ["3a3e44", "f0f2f0", "b8483c", "a8c8b8"].map(func(c: String) -> Array: return dye(base["fridge"], {M: c}, ["5a5f62"])))
	add.call("stove", ["3a3c40", "f0f0ec"].map(func(c: String) -> Array: return dye(base["stove"], {M: c}, ["24262a", "3a3c40", "6d6a63", "2b2b2b"])))
	add.call("cabinet", ["c8c0a8", "4a5058", "7a92a4"].map(func(c: String) -> Array: return dye(base["cabinet"], {M: c}, ["a9aca6"])))
	add.call("locker", ["4a7aa4", "c8ccc4", "b86a3c", "5a8a6a"].map(func(c: String) -> Array: return dye(base["locker"], {M: c}, ["9a9f9c", "2b353b"])))
	add.call("drinkmachine", ["2f6fc0", "2c8a58", "2c3036"].map(func(c: String) -> Array: return swap(base["drinkmachine"], {"c8302a": c})))
	add.call("mannequin", ["2f5f8a", "4a7a5a", "e0a83a", "2c2c34"].map(func(c: String) -> Array: return swap(base["mannequin"], {"b8452f": c})))
	add.call("curtainbed", [["a8bce0", "b8c8e8", "b4b8d8"], ["e8c8a0", "f0d4b0", "d8c0a8"]].map(func(c: Array) -> Array: return swap(base["curtainbed"], {"7ec0b8": c[0], "8accc4": c[1], "8fc4c8": c[2]})))
	add.call("cafetable", [swap(base["cafetable"], {"f0ece4": "a87848"}), swap(base["cafetable"], {"f0ece4": "3a3a3e"})])
	add.call("plant", [bloom("e8e4da", 0), bloom("b8603c", 1), bloom("3c4450", 2), swap(base["plant"], {"e4e0d6": "b8663c"})])
	return out
