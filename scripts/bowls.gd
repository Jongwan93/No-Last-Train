class_name Bowls
extends RefCounted
## 네 면을 둘러싼 경기장들: 큰 도시마다 축구장(kick)과 농구장(hoop), 네 도시에는 하키장(rink).
## 도시마다 자리(한복판, 주택가, 도시 밖), 윤곽, 네 면의 관중석, 외벽, 지붕이 모두 달라요. 표(HOME) 한 줄이 경기장 하나예요.
## 그리는 방법은 venue.gd와 같아요: "안쪽 난간에서 바깥 벽까지 얼마나 왔는지"(t)와 "둘레를 따라 얼마나 갔는지"(s)로 그려요.
## 점마다의 값은 Vector4(t, s, 보는 사람 쪽일수록 1, 지붕이 솟은 비율). a의 s는 안쪽 난간, b의 s는 바깥 벽을 따라 재요.
## claim과 lay는 다른 스레드에서 돌아가니 노드를 건드리면 안 돼요.

const NAMES := {"kick": "축구장", "hoop": "농구장", "rink": "하키장"}
const HALF := {"kick": Vector2(57.0, 38.0), "hoop": Vector2(17.5, 11.0), "rink": Vector2(30.5, 13.0)}      # 안쪽 난간까지. 한 칸이 1미터예요
const ROUND := {"kick": 4.0, "hoop": 5.0, "rink": 8.5}
const DOORS := {"kick": [[-27.0, 27.0], [0.0]], "hoop": [[0.0], [0.0]], "rink": [[0.0], [0.0]]}            # 긴 면과 짧은 면에 난 통로

## 관중석 한 면. deck = 바깥 벽까지의 깊이, low = 아래층의 깊이, under = 위층 밑에 걸어 다니는 통로가 있는지, roof = [앞 끝, 앞 높이, 뒤 높이]
const STAND := {
	"grand": {"deck": 30.0, "low": 14.0, "under": true, "top": 546.0, "roof": [9.0, 604.0, 618.0], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 13.0, 16.0, 176.0], ["floor", 13.0, 14.0, 176.0, 176.0], ["wall", 14.0, "suite", 176.0, 246.0],
		["wall", 14.0, "ribbon", 246.0, 262.0], ["seat", 14.0, 27.0, 262.0, 520.0], ["wall", 27.0, "plain", 520.0, 546.0], ["floor", 27.0, 30.0, 546.0, 546.0]]},
	"mid": {"deck": 24.0, "low": 13.0, "under": true, "top": 384.0, "roof": [7.0, 436.0, 452.0], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 12.0, 16.0, 150.0], ["floor", 12.0, 13.0, 150.0, 150.0], ["wall", 13.0, "suite", 150.0, 200.0],
		["seat", 13.0, 22.0, 200.0, 360.0], ["wall", 22.0, "plain", 360.0, 384.0], ["floor", 22.0, 24.0, 384.0, 384.0]]},
	"steep": {"deck": 27.0, "low": 13.0, "under": true, "top": 500.0, "roof": [6.0, 560.0, 574.0], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 24.0, 16.0, 476.0], ["wall", 24.0, "plain", 476.0, 500.0], ["floor", 24.0, 27.0, 500.0, 500.0]]},
	"low": {"deck": 18.0, "low": 18.0, "under": false, "top": 200.0, "roof": [4.0, 256.0, 268.0], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 15.0, 16.0, 180.0], ["wall", 15.0, "plain", 180.0, 200.0], ["floor", 15.0, 18.0, 200.0, 200.0]]},
	"rise": {"deck": 11.0, "low": 11.0, "under": false, "top": 104.0, "roof": [], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["seat", 0.0, 10.0, 16.0, 104.0], ["floor", 10.0, 11.0, 104.0, 104.0]]},
	"bank": {"deck": 13.0, "low": 13.0, "under": false, "top": 0.0, "roof": [], "bands": [["wall", 0.0, "pad", 0.0, 16.0], ["grass", 0.0, 7.0, 16.0, 66.0], ["grass", 7.0, 13.0, 66.0, 0.0]]},
	"court": {"deck": 32.0, "low": 16.0, "under": true, "top": 500.0, "roof": [], "bands": [["wall", 0.0, "pad", 0.0, 14.0], ["seat", 0.0, 15.0, 14.0, 172.0], ["floor", 15.0, 17.0, 172.0, 172.0], ["wall", 17.0, "suite", 172.0, 234.0], ["wall", 17.0, "ribbon", 234.0, 250.0],
		["seat", 17.0, 29.0, 250.0, 470.0], ["wall", 29.0, "plain", 470.0, 500.0], ["floor", 29.0, 31.0, 500.0, 500.0]]},
	"ice": {"deck": 28.0, "low": 15.0, "under": true, "top": 456.0, "roof": [], "bands": [["wall", 0.0, "boards", 0.0, 50.0], ["seat", 0.4, 14.0, 20.0, 164.0], ["floor", 14.0, 15.5, 164.0, 164.0], ["wall", 15.5, "suite", 164.0, 220.0], ["wall", 15.5, "ribbon", 220.0, 236.0],
		["seat", 15.5, 25.0, 236.0, 430.0], ["wall", 25.0, "plain", 430.0, 456.0], ["floor", 25.0, 28.0, 456.0, 456.0]]},
}

## 도시 → 종류 → 경기장. team = 지어낸 팀, ink/glow = 팀 색, at = 한복판에서 반지름의 몇 배쯤인지 ("edge"면 도시 바로 밖), n = 한 변의 구역 수, mid = 한가운데 칸,
## turn = 남북으로 길게, out = [북, 동, 남, 서] 관중석의 폭, form = box(모서리 둥글기 r) / oval / octo, sides = [북, 동, 남, 서] "관중석:지붕",
## corner = fill(이어짐) / cut(모서리가 트임) / open(네 채가 따로), skin = 외벽, tone = 외벽 색 둘, high = 외벽 높이(지붕이 다 덮인 곳), dome = 지붕의 [모양, 솟은 높이, 색], sweep = 지붕의 흐름, more = 덧붙는 것
const HOME := {
	"그레이하버": {
		"kick": {"team": "나침반", "ink": "b3262e", "glow": "f2f0e8", "at": "edge", "n": 4, "mid": Vector2(126, 112), "out": [31, 32, 31, 32], "form": "oval", "sides": ["grand:clear", "grand:clear", "grand:clear", "grand:clear"], "corner": "fill", "skin": "louver", "tone": ["d5dadc", "2b3a44"], "sweep": "wave", "more": []},
		"hoop": {"at": 0.18, "mid": Vector2(63, 58), "out": [41, 35, 41, 35], "form": "oval", "skin": "stone", "tone": ["cbbfa6", "3a3f44"], "high": 400.0, "dome": ["sag", 110.0, "8f979a"], "more": ["cap"]},
		"rink": {"team": "얼음송곳", "ink": "1c4f9c", "glow": "f08a2c", "at": 0.8, "mid": Vector2(63, 54), "out": [30, 27, 30, 27], "form": "box", "r": 10.0, "skin": "brick", "tone": ["a4543c", "2a2f33"], "high": 380.0, "dome": ["arch", 250.0, "6d7a80"], "more": ["truss"]}},
	"애쉬포드": {
		"kick": {"team": "불꽃나비", "ink": "6a3fa0", "glow": "f0d25a", "at": 0.35, "mid": Vector2(95, 84), "out": [27, 27, 27, 27], "form": "box", "r": 3.0, "sides": ["mid:plate", "steep:plate", "mid:plate", "mid:plate"], "corner": "open", "skin": "lattice", "tone": ["c9ced2", "6a3fa0"], "cover": "8d979d", "more": ["lights"]},
		"hoop": {"at": 0.2, "mid": Vector2(60, 58), "out": [31, 37, 33, 34], "form": "box", "r": 14.0, "skin": "glassband", "tone": ["dfe5e8", "4a7c98"], "high": 420.0, "dome": ["tilt", 190.0, "aab6bc"], "more": ["spire"]}},
	"밀브룩": {
		"kick": {"team": "물총새", "ink": "e0701e", "glow": "f4f2ea", "at": 0.7, "mid": Vector2(95, 82), "out": [31, 32, 31, 32], "form": "box", "r": 34.0, "sides": ["grand:plate", "grand:plate", "grand:plate", "grand:plate"], "corner": "fill", "skin": "wave", "tone": ["cdd3d2", "35586a"], "sweep": "saddle", "more": ["arches"]},
		"hoop": {"at": "edge", "n": 3, "mid": Vector2(92, 84), "out": [36, 40, 36, 40], "form": "box", "r": 47.0, "skin": "timber", "tone": ["b98a58", "33454c"], "high": 360.0, "dome": ["dome", 230.0, "7f8f62"], "more": ["green"]}},
	"아이언턴": {
		"kick": {"team": "망치", "ink": "26292e", "glow": "e8a02a", "at": "edge", "n": 4, "mid": Vector2(120, 116), "turn": true, "out": [26, 30, 26, 30], "form": "box", "r": 3.0, "sides": ["steep:plate", "mid:plate", "none:", "mid:plate"], "corner": "open", "skin": "lattice", "tone": ["7a4a34", "e8a02a"], "cover": "6b5a50", "more": ["chimneys", "lights"]},
		"hoop": {"at": 0.25, "mid": Vector2(62, 58), "out": [33, 36, 33, 36], "form": "octo", "r": 26.0, "skin": "brick", "tone": ["8a4a38", "24282c"], "high": 390.0, "dome": ["step", 120.0, "4a4f54"], "more": ["truss"]},
		"rink": {"team": "제설차", "ink": "b8242c", "glow": "f4f4f0", "at": 0.4, "mid": Vector2(63, 56), "out": [31, 27, 31, 27], "form": "box", "r": 4.0, "skin": "ribs", "tone": ["9a9a94", "2c3136"], "high": 400.0, "dome": ["flat", 18.0, "565c60"], "more": []}},
	"파인릿지": {
		"kick": {"team": "전나무", "ink": "1f5a34", "glow": "e6c84a", "at": 0.22, "mid": Vector2(95, 86), "out": [18, 28, 27, 30], "form": "box", "r": 3.0, "sides": ["low:timber", "grand:green", "mid:green", "steep:timber"], "corner": "cut", "skin": "timber", "tone": ["8a5f3a", "2c3a34"], "more": ["lights"]},
		"hoop": {"at": 0.75, "mid": Vector2(62, 57), "out": [34, 36, 34, 36], "form": "box", "r": 8.0, "skin": "glass", "tone": ["dfe4e2", "33505e"], "high": 300.0, "dome": ["hip", 320.0, "5d6a58"], "more": ["green"]}},
	"레드필드": {
		"kick": {"team": "신기루", "ink": "17181c", "glow": "e0b04a", "at": "edge", "n": 4, "mid": Vector2(126, 112), "out": [31, 32, 31, 32], "form": "box", "r": 40.0, "sides": ["grand:clear", "grand:clear", "grand:clear", "grand:clear"], "corner": "fill", "skin": "black", "tone": ["15171b", "e8c46a"], "sweep": "tilt", "more": ["shut"]},
		"hoop": {"at": 0.3, "mid": Vector2(62, 58), "out": [35, 38, 35, 38], "form": "octo", "r": 32.0, "skin": "scales", "tone": ["b98842", "3a2a1c"], "high": 430.0, "dome": ["cone", 120.0, "a98a50"], "sweep": "zigzag", "more": ["neon"]}},
	"노스게이트": {
		"kick": {"team": "방패연", "ink": "c2282e", "glow": "f2efe4", "at": 0.85, "mid": Vector2(95, 84), "out": [31, 32, 31, 32], "form": "octo", "r": 38.0, "sides": ["grand:paper", "grand:paper", "grand:paper", "grand:paper"], "corner": "fill", "skin": "ribs", "tone": ["d8d6cc", "3a4046"], "sweep": "saddle", "more": ["masts"]},
		"hoop": {"at": "edge", "n": 3, "mid": Vector2(92, 80), "out": [40, 34, 40, 34], "form": "oval", "skin": "ribs", "tone": ["c8c4b8", "2f353a"], "high": 330.0, "dome": ["saddle", 260.0, "9aa4a7"], "sweep": "saddle", "more": []},
		"rink": {"team": "설표", "ink": "2a6fb0", "glow": "f4f6f6", "at": "edge", "n": 3, "mid": Vector2(94, 78), "out": [33, 29, 33, 29], "form": "oval", "skin": "pillow", "tone": ["e4eef2", "8fc0d8"], "high": 340.0, "dome": ["dome", 230.0, "c6d0d4"], "sweep": "spiral", "more": []}},
	"스톤크릭": {
		"kick": {"team": "가면", "ink": "2f7a4a", "glow": "e6b93c", "at": 0.5, "mid": Vector2(95, 84), "turn": true, "out": [32, 31, 32, 31], "form": "box", "r": 28.0, "sides": ["grand:paper", "grand:paper", "grand:paper", "grand:paper"], "corner": "fill", "skin": "scales", "tone": ["c9a35c", "3a2e20"], "sweep": "wave", "more": []},
		"hoop": {"at": 0.35, "mid": Vector2(62, 58), "out": [34, 36, 34, 36], "form": "box", "r": 20.0, "skin": "panel", "tone": ["2f6fa0", "d8b048"], "high": 380.0, "dome": ["cone", 230.0, "a9b6ba"], "more": ["cap"]}},
	"메이플턴": {
		"kick": {"team": "기관차", "ink": "a8242c", "glow": "f0f0ec", "at": "edge", "n": 4, "mid": Vector2(122, 122), "turn": true, "out": [11, 27, 24, 31], "form": "box", "r": 3.0, "sides": ["rise:", "mid:canopy", "mid:canopy", "grand:canopy"], "corner": "open", "skin": "mesh", "tone": ["8f9698", "b0343a"], "more": ["masts", "lights"]},
		"hoop": {"at": 0.2, "mid": Vector2(62, 57), "out": [35, 36, 35, 36], "form": "box", "r": 5.0, "skin": "stone", "tone": ["cfc6b2", "39444c"], "high": 420.0, "dome": ["arch", 280.0, "7d898e"], "more": []},
		"rink": {"team": "순록", "ink": "24408a", "glow": "f4f4f0", "at": 0.45, "mid": Vector2(63, 56), "out": [31, 27, 31, 27], "form": "octo", "r": 24.0, "skin": "brick", "tone": ["b09a72", "2e3438"], "high": 360.0, "dome": ["hip", 300.0, "7a4a3c"], "more": []}},
	"포그헤이븐": {
		"kick": {"team": "안개고래", "ink": "1f3f74", "glow": "e8e4d8", "at": 0.6, "mid": Vector2(95, 84), "out": [27, 11, 24, 24], "form": "box", "r": 3.0, "sides": ["mid:solar", "rise:", "mid:", "mid:solar"], "corner": "open", "skin": "mesh", "tone": ["b8c4c6", "1f3f74"], "more": ["lights"]},
		"hoop": {"at": 0.8, "mid": Vector2(62, 58), "out": [41, 36, 41, 36], "form": "oval", "skin": "swirl", "tone": ["f0f1ee", "4a7486"], "high": 350.0, "dome": ["dome", 150.0, "c3cac9"], "sweep": "spiral", "more": []}},
}
const ROOFS := {"plate": "b0b7ba", "clear": "bcd4de", "timber": "8a6442", "green": "6f8a4a", "paper": "cbc9c0", "canopy": "bcc2c2", "solar": "2c3f5c"}
const STONE := Color("bdbab0")
const GAP := 2.4                       # 모서리가 트인 폭의 절반


static func has(kind: String) -> bool:
	return NAMES.has(kind)


## 이 경기장의 표 한 줄. 표에 없는 이름이면 첫 도시의 것
static func plan_of(one: Dictionary) -> Dictionary:
	return HOME.get(one["name"], HOME["그레이하버"]).get(one["kind"], HOME["그레이하버"][one["kind"]])


static func size(town: String, kind: String) -> int:
	return int(HOME.get(town, {}).get(kind, {}).get("n", 3 if kind == "kick" else 2))


static func team(one: Dictionary) -> Array:
	var e := plan_of(one)
	if e.has("team"):
		return [e["team"], Color(e["ink"]), Color(e["glow"])]
	var t: Array = Venue.TEAMS.get(one["name"], ["", "", "2a4a6a", "e0c070"])
	return [t[1], Color(t[2]), Color(t[3])]


static func title(one: Dictionary) -> String:
	return "%s %s" % [team(one)[0], NAMES[one["kind"]]]


# ---------------------------------------------------------------- 자리 고르기

## 물길까지 다 놓인 뒤에 골라요. 그래서 있던 곳들은 그대로예요
static func claim(plan: Region) -> void:
	for kind: String in ["kick", "hoop", "rink"]:
		for i in plan.towns.size():
			var name: String = plan.towns[i]["name"]
			if int(plan.towns[i]["rank"]) >= 2 and HOME.has(name) and HOME[name].has(kind):
				if HOME[name][kind]["at"] is String:
					if not _outside(plan, i, kind):
						_inside(plan, i, kind, 0.9)
				else:
					_inside(plan, i, kind, HOME[name][kind]["at"])


static func _open(plan: Region, k: Vector2i) -> bool:
	return Venue._open(plan, k, false) and not plan.canals.has(k) and not plan.ports.has(k) and Vector2(k - plan.start_key).length() >= 3.0


static func _take(plan: Region, town: int, kind: String, at: Vector2i, n: int) -> void:
	var one := {"kind": kind, "at": at, "town": town, "name": plan.towns[town]["name"], "look": posmod(hash([plan.seed, plan.towns[town]["name"], kind]), 4)}
	for i in n * n:
		var k := at + Vector2i(i % n, i / n)
		plan.places[k] = kind + ("_1" if i > 0 else "_0")
		plan.venues[k] = one
		plan.roads[k.y * Region.SW + k.x] &= ~(int(i % n > 0) + 2 * int(i >= n))


static func _inside(plan: Region, town: int, kind: String, ring: float) -> bool:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var n := size(t["name"], kind)
	var best := INF
	var pick := Vector2i(-1, -1)
	for y in range(c.y - r, c.y + r + 2 - n):
		for x in range(c.x - r, c.x + r + 2 - n):
			var d := absf((Vector2(x, y) + Vector2.ONE * (n * 0.5)).distance_to(Vector2(c) + Vector2(0.5, 0.5)) - r * ring)
			if d >= best:
				continue
			var fits := true
			for i in n * n:
				if not _open(plan, Vector2i(x + i % n, y + i / n)):
					fits = false
					break
			if fits:
				best = d
				pick = Vector2i(x, y)
	if pick.x < 0:
		return false
	_take(plan, town, kind, pick, n)
	return true


## 도시의 땅은 하나도 안 쓰고, 도시 가장자리에 맞닿은 들판에 지어요. 둘레에 길을 놓아 도시의 길과 이어요
static func _outside(plan: Region, town: int, kind: String) -> bool:
	var t: Dictionary = plan.towns[town]
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var n := size(t["name"], kind)
	var best := INF
	var pick := Vector2i(-1, -1)
	for y in range(c.y - r - n - 2, c.y + r + 4):
		for x in range(c.x - r - n - 2, c.x + r + 4):
			if x < 3 or y < 3 or x + n > Region.SW - 3 or y + n > Region.SH - 3:
				continue
			# 고루 흩어지게, 도시와 종류마다 바라는 쪽이 달라요
			var to := (Vector2(x, y) + Vector2.ONE * (n * 0.5) - Vector2(c) - Vector2(0.5, 0.5))
			var want := Vector2.from_angle(TAU * float(posmod(hash([t["name"], kind]), 8)) / 8.0)
			var score := to.length() * 0.3 + absf(to.angle_to(want)) * 2.0
			if score >= best:
				continue
			var fits := true
			for i in n * n:
				var k := Vector2i(x + i % n, y + i / n)
				if not Airport._free(plan, k) or plan.ports.has(k) or plan.venues.has(k) or plan.canals.has(k) or not plan.town_at(k).is_empty() or Vector2(k - plan.start_key).length() < 4.0:
					fits = false
					break
			if not fits:
				continue
			var touch := 0
			for i in n:
				for k: Vector2i in [Vector2i(x + i, y - 1), Vector2i(x + i, y + n), Vector2i(x - 1, y + i), Vector2i(x + n, y + i)]:
					touch += int(plan.kind_at(k) != Region.WILD and plan.town_at(k) == t)
			if touch >= 1:
				best = score
				pick = Vector2i(x, y)
	if pick.x < 0:
		return false
	_take(plan, town, kind, pick, n)
	for i in n:
		for e: Array in [[pick + Vector2i(i, 0), 2], [pick + Vector2i(0, i), 1], [pick + Vector2i(i, n), 2], [pick + Vector2i(n, i), 1]]:
			var k: Vector2i = e[0]
			if not plan.is_wet(k) and not plan.ports.has(k) and not plan.canals.has(k):
				plan.roads[k.y * Region.SW + k.x] |= int(e[1])
	return true


# ---------------------------------------------------------------- 모양

static func _mid(e: Dictionary) -> Vector2:
	return e["mid"]


## 지도의 칸 → 경기장 한가운데에서 본 자리 (늘 동서로 길게)
static func _local(e: Dictionary, u: float, v: float) -> Vector2:
	var p := Vector2(u, v) - _mid(e)
	return Vector2(p.y, p.x) if e.get("turn", false) else p


static func _stand(e: Dictionary, kind: String, side: int) -> String:
	if kind != "kick":
		return "court" if kind == "hoop" else "ice"
	return String(e["sides"][side]).get_slice(":", 0)


static func _deck(e: Dictionary, kind: String, side: int) -> float:
	var s := _stand(e, kind, side)
	return float(STAND[s]["deck"]) if STAND.has(s) else 1.0


## 어느 면에 딸린 자리인지: 0 북, 1 동, 2 남, 3 서. (긴 쪽이 동서인 도면에서)
static func _side(p: Vector2, half: Vector2) -> int:
	var q := p.abs() - half
	if q.y >= q.x:
		return 0 if p.y < 0.0 else 2
	return 1 if p.x > 0.0 else 3


## 모서리의 트인 틈까지의 거리. 음수면 틈 안이에요
static func _gap(e: Dictionary, p: Vector2, half: Vector2) -> float:
	match String(e.get("corner", "fill")):
		"cut":
			var q := p.abs() - half
			return (absf(q.x - q.y) - GAP * 1.4) * 0.7 if maxf(q.x, q.y) > -1.0 and minf(q.x, q.y) > -GAP * 2.0 else 9.0
		"open":
			var q := p.abs() - half
			return maxf(-5.0 - q.x, -5.0 - q.y) if minf(q.x, q.y) > -13.0 else 9.0
	return 9.0


static func _sweep(way: String, a: float) -> float:
	match way:
		"saddle": return 1.0 + 0.13 * cos(a * 2.0)
		"wave": return 1.0 + 0.055 * sin(a * 8.0)
		"zigzag": return 1.0 + 0.1 * absf(fposmod(a / TAU * 14.0, 2.0) - 1.0)
		"tilt": return 1.0 - 0.13 * sin(a + PI * 0.25)
		"spiral": return 0.86 + 0.3 * fposmod(a / TAU + 0.62, 1.0)
	return 1.0


## 한 점의 [안쪽에서 잰 값, 바깥에서 잰 값]
static func _point(e: Dictionary, kind: String, u: float, v: float) -> Array:
	var half: Vector2 = HALF[kind]
	var r: float = ROUND[kind]
	var p := _local(e, u, v)
	var core := half - Vector2(r, r)
	var q := p.abs() - core
	var out := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0))
	var t := out.length() - r if out != Vector2.ZERO else maxf(q.x, q.y) - r
	var n := Vector2(out.x * signf(p.x), out.y * signf(p.y)).normalized()
	if e.get("turn", false):
		n = Vector2(n.y, n.x)
	var s := 0.0
	if q.x <= 0.0:
		s = p.x * signf(p.y if p.y != 0.0 else 1.0)
	elif q.y <= 0.0:
		s = p.y * -signf(p.x) + 200.0
	else:
		s = 400.0 + (atan2(p.y - signf(p.y) * core.y, p.x - signf(p.x) * core.x) + PI) * (r + 20.0)
	# 바깥 윤곽
	var o: Array = e["out"]
	var far := half + Vector2(float(o[1]) + float(o[3]), float(o[0]) + float(o[2])) * 0.5
	var w := p - Vector2(float(o[1]) - float(o[3]), float(o[2]) - float(o[0])) * 0.5
	var away := 0.0                    # 바깥 벽까지 남은 거리 (안쪽이 양수)
	var s2 := 0.0
	var ang := atan2(w.y / far.y, w.x / far.x)
	match String(e["form"]):
		"oval":
			var k0 := (w / far).length()
			var k1 := (w / (far * far)).length()
			away = -(k0 * (k0 - 1.0) / k1) if k1 > 0.0001 else minf(far.x, far.y)
			s2 = 400.0 + (ang + PI) * (far.x + far.y) * 0.5
		"octo":
			var b := w.abs() - far
			var cut := (absf(w.x) + absf(w.y) - (far.x + far.y - float(e["r"]))) * 0.7071
			away = -maxf(maxf(b.x, b.y), cut)
			if cut > maxf(b.x, b.y):
				s2 = 600.0 + (w.x * signf(w.y) - w.y * signf(w.x)) * 0.7071
			else:
				s2 = w.x * signf(w.y if w.y != 0.0 else 1.0) if b.y > b.x else w.y * -signf(w.x) + 200.0
		_:
			var rr: float = minf(float(e["r"]), minf(far.x, far.y))
			var c2 := far - Vector2(rr, rr)
			var g := w.abs() - c2
			var go := Vector2(maxf(g.x, 0.0), maxf(g.y, 0.0))
			away = -(go.length() - rr if go != Vector2.ZERO else maxf(g.x, g.y) - rr)
			if g.x <= 0.0 and (g.y > 0.0 or g.y > g.x):
				s2 = w.x * signf(w.y if w.y != 0.0 else 1.0)
			elif g.y <= 0.0:
				s2 = w.y * -signf(w.x) + 200.0
			else:
				s2 = 400.0 + (atan2(w.y - signf(w.y) * c2.y, w.x - signf(w.x) * c2.x) + PI) * rr
	var deck := _deck(e, kind, _side(p, half))
	if t > 0.0:
		t = deck * t / maxf(t + away, 0.001) if away > 0.0 else deck - away
	var front := smoothstep(-0.6, 0.6, n.x + n.y)
	var high := _sweep(e.get("sweep", ""), ang)
	if e.has("dome"):
		var rim := clampf(t / deck, 0.0, 1.0)      # 가장자리의 흐름은 한가운데로 갈수록 잦아들어요
		high = 1.0 + (high - 1.0) * rim * rim
	return [Vector4(t, s, front, high), Vector4(t, s2, front, high + _rise(e, w / far, t / deck, deck) if e.has("dome") else high)]


## 다 덮인 지붕이 외벽 높이의 몇 배만큼 더 솟았는지. k = 한가운데에서 바깥 벽까지를 1로 본 자리
static func _rise(e: Dictionary, k: Vector2, t: float, deck: float) -> float:
	var dome: Array = e["dome"]
	var up: float = float(dome[1]) / (float(e["high"]) + 34.0)
	var core := 11.0 / deck
	var far := clampf((t + core) / (1.0 + core), 0.0, 1.0)      # 한가운데 0, 가장자리 1
	k = k.clamp(-Vector2.ONE, Vector2.ONE)
	match String(dome[0]):
		"dome": return up * (1.0 - far * far)
		"cone": return up * (1.0 - far)
		"sag": return -up * (1.0 - far * far)
		"hip": return up * minf(1.0, (1.0 - far) * 1.5)
		"arch": return up * sqrt(maxf(0.0, 1.0 - k.y * k.y * 0.92)) - up * 0.28       # 동서로 누운 반원통
		"tilt": return up * (0.5 - 0.5 * k.y)                                          # 북쪽이 들린 판
		"saddle": return up * (k.x * k.x - k.y * k.y) * 0.5
		"step": return 0.0
	return up * minf(1.0, (1.0 - far) * 9.0)


static var _made := {}
static var _lock := Mutex.new()


## 구역 조각의 모양표. mask: 0 땅, 1 못 지나가는 관중석과 벽, 2 위층 아래의 통로, 3 지붕만 있는 자리. side = 칸마다 어느 면인지 (9 = 빈 곳)
static func shape(one: Dictionary, part: Vector2i) -> Dictionary:
	var name := "%s:%s:%d:%d" % [one["name"], one["kind"], part.x, part.y]
	_lock.lock()
	if not _made.has(name):
		_made[name] = _measure(one, part)
	var out: Dictionary = _made[name]
	_lock.unlock()
	return out


static func _measure(one: Dictionary, part: Vector2i) -> Dictionary:
	var e := plan_of(one)
	var kind: String = one["kind"]
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(65 * 65)
	b.resize(65 * 65)
	for y in 65:
		for x in 65:
			var got := _point(e, kind, part.x * 64 + x, part.y * 64 + y)
			a[y * 65 + x] = got[0]
			b[y * 65 + x] = got[1]
	var mask := PackedByteArray()
	var side := PackedByteArray()
	mask.resize(4096)
	side.resize(4096)
	var half: Vector2 = HALF[kind]
	var inside := kind != "kick"
	for i in 4096:
		var u := part.x * 64 + (i & 63)
		var v := part.y * 64 + (i >> 6)
		var j := (i >> 6) * 65 + (i & 63)
		var lo := minf(minf(a[j].x, a[j + 1].x), minf(a[j + 65].x, a[j + 66].x))
		var hi := maxf(maxf(a[j].x, a[j + 1].x), maxf(a[j + 65].x, a[j + 66].x))
		var p := _local(e, u + 0.5, v + 0.5)
		var at := _side(p, half)
		side[i] = at
		if hi <= 0.01:
			mask[i] = 3 if inside else 0
			continue
		var name := _stand(e, kind, at)
		var gap := _gap(e, p, half)
		if not STAND.has(name) or gap < 0.0 and lo > -1.0:
			side[i] = 9
			continue
		var st: Dictionary = STAND[name]
		var deck: float = st["deck"]
		if lo >= deck:
			side[i] = 9 if lo > deck + 1.5 else at
			continue
		if name == "bank":
			mask[i] = 1 if not _way(kind, p, at) else 0
			if mask[i] == 0:
				side[i] = 9
			continue
		if gap < 1.5:
			mask[i] = 1                        # 관중석이 끝나는 벽
		elif _way(kind, p, at):
			mask[i] = 3 if hi > deck - 1.0 or lo < float(st["low"]) + 1.0 else 2
		elif hi > deck - 1.0 or lo < float(st["low"]) + 1.0 or not st["under"]:
			mask[i] = 1
		else:
			mask[i] = 2
	return {"mask": mask, "a": a, "b": b, "side": side}


## 관중석을 가로질러 안으로 들어가는 통로인지
static func _way(kind: String, p: Vector2, side: int) -> bool:
	var along := p.x if side % 2 == 0 else p.y
	for at: float in DOORS[kind][side % 2]:
		if absf(along - at) < 2.0:
			return true
	return false


# ---------------------------------------------------------------- 짓기

static func lay(s: Sector, rng: RandomNumberGenerator, one: Dictionary) -> void:
	var e := plan_of(one)
	var kind: String = one["kind"]
	var part: Vector2i = s.key - one["at"]
	var n := size(one["name"], kind)
	var o := Vector2i(one["at"]) * 64
	var x0 := 4 if part.x == 0 else 0
	var y0 := 4 if part.y == 0 else 0
	s.fill_rect(Rect2i(s.ox + x0, s.oy + y0, (62 if part.x == n - 1 else 64) - x0, (62 if part.y == n - 1 else 64) - y0), ".")
	var form := shape(one, part)
	var mask: PackedByteArray = form["mask"]
	var a: PackedVector4Array = form["a"]
	for i in 4096:
		var c := Vector2i(s.ox + (i & 63), s.oy + (i >> 6))
		var t := a[(i >> 6) * 65 + (i & 63)].x
		if mask[i] == 1:
			s.set_tile(c, "J")
			s.things[c] = {"id": "bowl", "rot": 0, "under": ".", "low": t < 2.0}
		elif kind == "kick" and t < -0.5:
			s.set_tile(c, ",")
	var mid := Vector2i(_mid(e))
	_props(s, rng, o, one, e, mid)
	_outdoors(s, rng, one, form, part, n)
	_stalls(s, rng, form)
	_scene(s, rng, o + mid, one, kind)
	for i in 34:
		var c := Vector2i(s.ox + rng.randi_range(2, 61), s.oy + rng.randi_range(2, 61))
		if mask[(c.y & 63) * 64 + (c.x & 63)] >= 2 and s.tile_at(c) == ".":
			if rng.randf() < 0.42:
				Traces.foe(s, c, "walker~" if rng.randf() < 0.5 else "walker")
			elif rng.randf() < 0.5:
				Traces.put(s, c, ["trash", "luggage"][rng.randi_range(0, 1)])
			else:
				Traces.pile(s, c, Venue._snack(rng))


static func _turned(e: Dictionary, mid: Vector2i, x: int, y: int) -> Vector2i:
	return mid + (Vector2i(y, x) if e.get("turn", false) else Vector2i(x, y))


static func _props(s: Sector, rng: RandomNumberGenerator, o: Vector2i, one: Dictionary, e: Dictionary, mid: Vector2i) -> void:
	var put := func(id: String, at: Vector2i, turn := 0) -> void:
		if s.has(o + at):
			Plants.put(s, o + at, id, turn)
	match String(one["kind"]):
		"hoop":
			put.call("hoopa", mid + Vector2i(-17, -1))
			put.call("hoopb", mid + Vector2i(15, -1))
			put.call("scoretable", mid + Vector2i(-5, -10))
			if s.has(o + mid + Vector2i(-2, -2)):
				Themes.over(s, o + mid + Vector2i(-2, -2), "jumbo", 0, 0, 99)
		"rink":
			if s.has(o + mid + Vector2i(-2, -2)):
				Themes.over(s, o + mid + Vector2i(-2, -2), "jumbo", 0, 0, 99)
	# 정문 앞: 매표소와 간판
	var far: int = mid.y + int(HALF[one["kind"]].x if e.get("turn", false) else HALF[one["kind"]].y) + int(e["out"][1 if e.get("turn", false) else 2])
	for x: int in [-14, 11]:
		put.call("ticketbox", Vector2i(mid.x + x, far + 7))


## 벽 밖의 땅. 도시 밖의 경기장은 넓은 주차장 한가운데에 있고, 도시 안의 것은 나무가 선 광장이에요
static func _outdoors(s: Sector, rng: RandomNumberGenerator, one: Dictionary, form: Dictionary, part: Vector2i, n: int) -> void:
	var e := plan_of(one)
	var lot: bool = e["at"] is String
	var a: PackedVector4Array = form["a"]
	var side: PackedByteArray = form["side"]
	for y in range(8, 58, 9):
		for x in range(6, 58, 4):
			var i := y * 65 + x
			if side[y * 64 + x] != 9 or a[i].x < 24.0:
				continue
			var c := Vector2i(s.ox + x, s.oy + y)
			var ring := a[i].x
			if lot and x % 24 == 6 and ring > 40.0 and Venue._bare(s, c):      # 주차장 사이의 나무 섬
				s.set_tile(c, "k")
			elif lot or ring > 44.0:
				if ring > 40.0 and x % 24 > 3 and rng.randf() < (0.34 if lot else 0.3) and Venue._bare(s, c):
					s._add_vehicle(rng, ["car", "suv", "compact", "van", "car", "pickup"][rng.randi_range(0, 5)], c, PI * 0.5, 0.55)
			elif ring > 36.0 and rng.randf() < 0.3 and s.tile_at(c) == ".":
				s.set_tile(c, "k")
	if lot:
		s._paint.append([Rect2i(s.ox, s.oy, 64, 64), Sector.ASPHALT])


## 관중석 밑의 통로를 따라 놓인 매점
static func _stalls(s: Sector, rng: RandomNumberGenerator, form: Dictionary) -> void:
	var mask: PackedByteArray = form["mask"]
	for pass_no in 60:
		var turn := rng.randi_range(0, 1)
		var span := Vector2i(4, 2) if turn == 0 else Vector2i(2, 4)
		var at := Vector2i(rng.randi_range(2, 60 - span.x), rng.randi_range(2, 60 - span.y))
		var fits := true
		for y in range(at.y - 2, at.y + span.y + 2):
			for x in range(at.x - 2, at.x + span.x + 2):
				if mask[y * 64 + x] != 2 or s.things.has(Vector2i(s.ox + x, s.oy + y)):
					fits = false
		if fits and Plants.put(s, Vector2i(s.ox, s.oy) + at, "foodstand", turn):
			Traces.pile(s, Vector2i(s.ox, s.oy) + at + (Vector2i(1, 2) if turn == 0 else Vector2i(2, 1)), Venue._snack(rng), false)


const NOTES := {
	"kick": ["응원석 난간에 묶인 목도리\n\n목도리마다 이름표가 달려 있다.\n마지막 경기 날 여기 있던 사람들이다.\n\n이름표는 난간 끝까지 이어진다.", "심판의 수첩\n\n후반 12분. 경기 중단.\n관중이 운동장으로 내려옴. 막지 않음.\n운동장이 밖보다 안전해 보였음.",
		"잔디 관리인의 글\n\n물은 새벽에 줄 것. 스프링클러 소리에 놈들이 모인다.\n그래도 잔디는 깎는다. 그거라도 해야 한다.", "라커룸 칠판\n\n4-4-2가 지워져 있고 그 밑에 적혀 있다.\n북문 넷, 남문 넷, 옥상 둘.\n교대는 해 질 때."],
	"rink": ["정빙 기사의 일지\n\n냉각기 정지. 얼음이 아직은 버틴다.\n시장이 시신을 여기로 옮기자고 했다.\n여기가 도시에서 제일 추운 곳이라서.", "벌칙석 유리에 붙은 종이\n\n물린 사람은 여기서 두 시간 기다린다.\n문은 밖에서 잠근다. 미안하다.", "장비실 벽의 글씨\n\n골키퍼 장비는 물려도 안 뚫린다.\n무겁지만 두 번 살았다."],
	"hoop": ["작전판\n\n동그라미 다섯 개와 화살표.\n화살표는 모두 출구를 가리킨다.\n밑에 적혀 있다. 이번에는 진짜로 뛰어.", "매점 냉장고에 붙은 종이\n\n정전 4일째. 핫도그는 버렸음.\n나초는 아직 괜찮음.\n나초만 먹은 지 6일째.", "보안 일지\n\n남문 관중 1200명 내보냄.\n서문은 밖에서 들어오려는 사람이 더 많음.\n지붕이 있는 곳은 다들 안전한 줄 안다."],
}


## 경기장마다 다른 사연. c = 한가운데 칸
static func _scene(s: Sector, rng: RandomNumberGenerator, c: Vector2i, one: Dictionary, kind: String) -> void:
	var half: Vector2 = HALF[kind]
	if plan_of(one).get("turn", false):
		half = Vector2(half.y, half.x)
	var hx := int(half.x)
	var hy := int(half.y)
	var look := int(one["look"])
	for i in NOTES[kind].size():
		var at := c + Vector2i([-6, 9, -13, 14][i], [3, -4, 6, -7][i])
		if s.has(at) and i % 4 != (look + 1) % 4:
			Traces.put(s, at, "note", 0, {"text": NOTES[kind][i]})
	var grid := func(dx: int, dy: int, do: Callable) -> void:
		for y in range(-hy + 4, hy - 3, dy):
			for x in range(-hx + 5, hx - 4, dx):
				if (absi(x) > 3 or kind != "hoop") and s.has(c + Vector2i(x, y)) and s.has(c + Vector2i(x + 2, y + 2)):
					do.call(x, y)
	if kind == "rink" and look % 2 == 0:
		grid.call(3, 4, func(x: int, y: int) -> void:              # 얼음 위에 줄지어 누운 시신 가방
			if posmod(hash([x, y]), 9) > 0:
				Venue._things(s, c, [["bodybag", x, y, 0]]))
	elif kind != "kick":
		grid.call(3, 4, func(x: int, y: int) -> void:
			if posmod(hash([x, y, look]), 7) < 4:
				Venue._things(s, c, [["cot" if posmod(hash([x, y]), 6) else "bodybag", x, y, 0]]))
	elif look == 0:
		grid.call(7, 7, func(x: int, y: int) -> void:              # 천막 대피소
			var pick := posmod(hash([x, y, "tent"]), 7)
			if pick < 4:
				Venue._things(s, c, [["tent", x, y, pick % 2]])
			elif pick == 4:
				Venue._things(s, c, [["genset", x, y, 0], ["barrel", x + 2, y, 0]]))
	elif look == 1:
		grid.call(3, 3, func(x: int, y: int) -> void:              # 갈아엎은 밭
			if posmod(x + hx, 12) != 5 and rng.randf() < 0.7:
				Venue._things(s, c, [["patch", x, y, 0]]))
		Venue._things(s, c, [["bucket", -hx + 2, 0, 0], ["bucket", -hx + 2, 5, 0], ["trolley", hx - 3, 3, 0]])
	elif look == 2:
		grid.call(3, 5, func(x: int, y: int) -> void:              # 묘지가 된 운동장
			if y < hy - 14 and posmod(hash([x, y, "g"]), 11) > 0:
				Venue._things(s, c, [["cross", x, y, 0]]))
	else:
		for i in 60:                                               # 경기 도중 그대로
			var at := c + Vector2i(rng.randi_range(-hx + 2, hx - 2), rng.randi_range(-hy + 2, hy - 2))
			if s.has(at) and s.tile_at(at) == ",":
				if rng.randf() < 0.6:
					Traces.put(s, at, ["trash", "luggage", "blood"][rng.randi_range(0, 2)])
				else:
					Traces.foe(s, at, "walker~" if rng.randf() < 0.6 else "walker")
	for i in 5:
		var at := c + Vector2i(rng.randi_range(-hx + 2, hx - 2), rng.randi_range(-hy + 2, hy - 2))
		if s.has(at) and s.is_open(at):
			Traces.pile(s, at, Stadium._relief(rng))


# ---------------------------------------------------------------- 그리기: 관중석, 벽, 지붕

## 내가 어디 있는지에 따라: 0 그대로, 1 안에서 (지붕을 걷고 앞쪽을 낮춰요), 2 낮게 자른 모습
static func look(one: Dictionary, p: Vector2i) -> Vector2i:
	var e := plan_of(one)
	var kind: String = one["kind"]
	var q := _local(e, p.x + 0.5, p.y + 0.5)
	var b: Vector4 = _point(e, kind, p.x + 0.5, p.y + 0.5)[0]
	var side := _side(q, HALF[kind])
	if b.x < 1.5:
		return Vector2i(1, 1)
	if not STAND.has(_stand(e, kind, side)):
		return Vector2i.ZERO
	var deck := _deck(e, kind, side)
	if b.x < deck:
		return Vector2i(2, 2)
	return Vector2i(2, 2) if b.z < 0.35 and b.x < deck + 24.0 else Vector2i.ZERO


static var _bands := {}


## 이 면의 층들. mode 0은 밖에서 본 그대로, 1은 안에서 본 것, 2는 낮게 자른 것
static func _layers(one: Dictionary, e: Dictionary, kind: String, side: int, mode: int) -> Array:
	var key := "%s:%s:%d:%d" % [one["name"], kind, side, mode]
	if _bands.has(key):
		return _bands[key]
	var name := _stand(e, kind, side)
	var out := layers(name, String(e["sides"][side]).get_slice(":", 1) if kind == "kick" else "", e["skin"], mode, e if kind != "kick" else {})
	_bands[key] = out
	return out


## 관중석 하나의 층들. roof = 지붕 종류(없으면 빈 글자), dome = 건물을 통째로 덮는 실내 경기장의 표
static func layers(name: String, roof: String, outer: String, mode: int, dome_of := {}) -> Array:
	var st: Dictionary = STAND[name]
	var deck: float = st["deck"]
	var low: float = st["low"]
	var out: Array = []
	if name == "bank":
		out = st["bands"] if mode != 2 else [["wall", 0.0, "pad", 0.0, 12.0], ["grass", 0.0, 7.0, 12.0, 20.0], ["grass", 7.0, 13.0, 20.0, 0.0]]
	elif mode == 2:
		out = [["wall", 0.0, "pad", 0.0, 14.0], ["seat", 0.0, minf(low - 1.0, deck - 3.0), 14.0, 14.0], ["floor", minf(low - 1.0, deck - 3.0), minf(low + 1.0, deck), 14.0, 14.0], ["wall", deck - 1.0, "plain", 0.0, 40.0], ["floor", deck - 1.0, deck, 40.0, 40.0], ["face", deck, "stub", 0.0, 40.0]]
	elif mode == 0 and not dome_of.is_empty():
		var high: float = dome_of["high"]
		var dome: Array = dome_of["dome"]
		out = [["face", deck, outer, 0.0, high], ["face", deck, "crown", high, high + 34.0]]
		if dome[0] == "step":
			out += [["shell", deck * 0.45, deck, high + 34.0, high + 34.0], ["face", deck * 0.45, "glassband", high + 34.0, high + 34.0 + float(dome[1])], ["shell", -99.0, deck * 0.45, high + 34.0 + float(dome[1]), high + 34.0]]
		else:
			out.append(["shell", -99.0, deck, high + 34.0, high + 34.0])
	else:
		out = (st["bands"] as Array).duplicate()
		var top: float = st["top"]
		if roof != "":
			var r: Array = st["roof"]
			top = r[2]
			out += [["roof", r[0], deck, r[1], r[2], roof], ["wall", r[0], "lip", float(r[1]) - 15.0, r[1]]]
		if mode == 0:
			out.append(["face", deck, outer, 0.0, top])
		else:
			out += [["floor", deck - 1.0, deck, 24.0, 24.0], ["face", deck, "stub", 0.0, 24.0]]
	for l: Array in out:                 # 바깥벽은 마지막 칸의 안쪽에 서요
		if l[0] == "face" and l[1] == deck:
			l[1] = deck - 0.04
	return out


static var _near := false


static func cell(v: IsoView, one: Dictionary, at: Vector2i, mode: int) -> void:
	var kind: String = one["kind"]
	var part := Vector2i(at.x >> 6, at.y >> 6) - Vector2i(one["at"])
	var n := size(one["name"], kind)
	if part.x < 0 or part.y < 0 or part.x >= n or part.y >= n:
		return
	var form := shape(one, part)
	var x := at.x & 63
	var y := at.y & 63
	var m: int = form["mask"][y * 64 + x]
	var side: int = form["side"][y * 64 + x]
	if m == 0 or side == 9 or mode == 2 and m != 1 or mode == 1 and m == 3 and kind != "kick":
		return
	var e := plan_of(one)
	var i := y * 65 + x
	var a: PackedVector4Array = form["a"]
	var b: PackedVector4Array = form["b"]
	if kind == "kick" and a[i].x <= 0.01 and a[i + 1].x <= 0.01 and a[i + 65].x <= 0.01 and a[i + 66].x <= 0.01:
		return
	var p := PackedVector2Array([Vector2(at), Vector2(at.x + 1, at.y), Vector2(at.x + 1, at.y + 1), Vector2(at.x, at.y + 1)])
	var q := PackedVector4Array([a[i], a[i + 1], a[i + 66], a[i + 65]])
	var q2 := PackedVector4Array([b[i], b[i + 1], b[i + 66], b[i + 65]])
	var t := team(one)
	var over: float = STAND[_stand(e, kind, side)]["low"] if mode == 1 and m == 3 else -1.0      # 통로 위에는 지붕과 위층만
	raise(v, e, form["mask"] if mode != 0 or kind == "kick" else PackedByteArray(), _layers(one, e, kind, side, mode), at, m, p, q, q2, t[1], t[2], mode,
		_way(kind, _local(e, part.x * 64 + x + 0.5, part.y * 64 + y + 0.5), side), over)


## 관중석 한 칸을 세워요 (speedway.gd도 써요). q = 네 모서리의 (앞줄에서의 거리, 옆으로 간 거리, 앞쪽인지, 높이 배율), q2 = 지붕과 바깥벽의 것,
## mask가 비어 있으면 끝의 옆면을 안 그려요
static func raise(v: IsoView, e: Dictionary, mask: PackedByteArray, bands: Array, at: Vector2i, m: int, p: PackedVector2Array, q: PackedVector4Array, q2: PackedVector4Array, ink: Color, glow: Color, mode: int, gate: bool, over: float) -> void:
	var grad := Vector2(q[1].x + q[2].x - q[0].x - q[3].x, q[3].x + q[2].x - q[0].x - q[1].x).normalized()
	var toward := grad.x + grad.y >= 0.0
	var lo := minf(minf(q[0].x, q[1].x), minf(q[2].x, q[3].x))
	var hi := maxf(maxf(q[0].x, q[1].x), maxf(q[2].x, q[3].x))
	_near = mode == 1
	if over >= 0.0 and q[0].z > 0.4:
		return
	if not mask.is_empty():
		_ends(v, mask, bands, at.x & 63, at.y & 63, m, p, q)
	for j in bands.size():
		var l: Array = bands[j if toward else bands.size() - 1 - j]
		if over >= 0.0 and l[1] < over and l[0] != "roof":
			continue
		match String(l[0]):
			"seat":
				if hi > l[1] and lo < l[2]:
					_seats(v, p, q, l, ink, glow, grad, toward, mode == 2)
			"roof":
				if hi > l[1] and lo < l[2] and not (mode == 1 and q[0].z > 0.4):
					_plane(v, p, q2, l, ink, glow, at, e)
			"floor", "grass", "shell":
				if hi > l[1] and lo < l[2]:
					_plane(v, p, q2, l, ink, glow, at, e)
			"wall":
				if not toward and hi > l[1] and lo <= l[1]:
					_wall(v, p, q, l[1], l[2], l[3], l[4], -grad, ink, glow, e, false)
				elif toward and l[2] == "boards" and hi > l[1] and lo <= l[1]:
					_wall(v, p, q, l[1], "rail", l[3], l[4], grad, ink, glow, e, false)
			"face":
				if toward and hi > l[1] and lo <= l[1]:
					_wall(v, p, q2, l[1], l[2], l[3], l[4], grad, ink, glow, e, gate and l[3] == 0.0)


## 모서리의 높이
static func _z(q: Vector4, l: Array, e: Dictionary = {}) -> float:
	var k := clampf((q.x - float(l[1])) / maxf(float(l[2]) - float(l[1]), 0.001), 0.0, 1.0)
	var z := lerpf(l[3], l[4], k)
	match String(l[0]):
		"roof":
			return z * lerpf(1.0, q.w, k) * (lerpf(1.0, 0.3, q.z) if _near else 1.0)
		"shell":
			return z if String(e["dome"][0]) == "step" and float(l[1]) < 0.0 else z * q.w
	return z * lerpf(1.0, 0.3, q.z) if _near else z


static func _clip(p: PackedVector2Array, q: PackedVector4Array, a: float, b: float) -> Array:
	for pass_no in 2:
		var edge := a if pass_no == 0 else b
		var way := 1.0 if pass_no == 0 else -1.0
		var inside := true
		for e in q:
			if (e.x - edge) * way < 0.0:
				inside = false
				break
		if inside:
			continue
		var p2 := PackedVector2Array()
		var q2 := PackedVector4Array()
		var n := p.size()
		for i in n:
			var j := (i + 1) % n
			var da := (q[i].x - edge) * way
			var db := (q[j].x - edge) * way
			if da >= 0.0:
				p2.append(p[i])
				q2.append(q[i])
			if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
				var k := da / (da - db)
				p2.append(p[i].lerp(p[j], k))
				q2.append(q[i].lerp(q[j], k))
		p = p2
		q = q2
		if p.size() < 3:
			break
	return [p, q]


## t = c인 선이 이 칸을 지나는 토막 [p0, p1, q0, q1]. 화면에서 왼쪽 끝이 먼저예요
static func _cross(p: PackedVector2Array, q: PackedVector4Array, c: float) -> Array:
	var out: Array = []
	var n := p.size()
	c += 0.013                       # 곧은 면에서는 칸의 모서리와 딱 겹치니까 살짝 안쪽으로
	for i in n:
		var j := (i + 1) % n
		var da := q[i].x - c
		var db := q[j].x - c
		if (da < 0.0) != (db < 0.0):
			var k := da / (da - db)
			out.append([p[i].lerp(p[j], k), q[i].lerp(q[j], k)])
	if out.size() < 2:
		return []
	if out[0][0].x - out[0][0].y > out[1][0].x - out[1][0].y:
		return [out[1][0], out[0][0], out[1][1], out[0][1]]
	return [out[0][0], out[1][0], out[0][1], out[1][1]]


static func _plane(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, l: Array, ink: Color, glow: Color, at: Vector2i, e: Dictionary) -> void:
	var cut := _clip(p, q, l[1], l[2])
	var p2: PackedVector2Array = cut[0]
	var q2: PackedVector4Array = cut[1]
	if p2.size() < 3:
		return
	var h := Region._hash(at.x, at.y)
	var kind: String = l[0]
	var col := STONE.darkened(0.02 * (h % 4))
	var roof: String = l[5] if l.size() > 5 else ""
	var more: Array = e.get("more", [])
	match kind:
		"roof":
			col = (Color(e["cover"]) if e.has("cover") else Color(ROOFS[roof])).darkened(0.012 * (h % 3))
		"shell":
			col = Color(e["dome"][2]).darkened(0.01 * (h % 3))
			if "green" in more and q2[0].x < float(l[2]) - 3.0:
				col = Color("62803f").lerp(Color("7f9450"), 0.14 * (h % 6))
		"grass":
			col = (Color(e["lawn"]) if e.has("lawn") else Color("55713a")).lerp(Color("6d8248"), 0.12 * (h % 5)).darkened(0.12 if l[3] > l[4] else 0.0)
	if roof == "green":
		col = Color("62803f").lerp(Color("7f9450"), 0.14 * (h % 6))
	if v.world.season == 3:
		col = col.lerp(Color("eef3f8"), 0.55 + 0.4 * v._snowed)
	var top := PackedVector2Array()
	for i in p2.size():
		top.append(v._iso_t(p2[i].x, p2[i].y) - Vector2(0, _z(q2[i], l, e)))
	# 남쪽으로 기운 면은 밝고 동쪽으로 기운 면은 어두워요 (칸마다 똑같이 재려고 자르기 전의 네 모서리로)
	if kind in ["shell", "roof"]:
		var z0 := _z(q[0], l, e)
		var east := (_z(q[1], l, e) + _z(q[2], l, e) - z0 - _z(q[3], l, e)) * 0.5
		var south := (_z(q[3], l, e) + _z(q[2], l, e) - z0 - _z(q[1], l, e)) * 0.5
		var light := clampf(east * 0.028 - south * 0.03, -0.42, 0.18)
		col = col.darkened(-light) if light < 0.0 else col.lightened(light)
	v._m.poly(top, Color(col, 0.62) if roof == "clear" else col)
	if kind == "roof":
		var step := 3.0 if roof in ["timber", "solar"] else 6.0
		if roof == "solar":
			for c in range(ceili(l[1]), floori(l[2]), 3):
				_stripe(v, p2, q2, c, l, Color("9fb0c4"), 1.4, e)
		else:
			_ring(v, p2, q2, l[2] - 2.2, l[2], l, ink.lerp(Color("30363a"), 0.45), e)
			for k in 5:                       # 가로 도리
				_stripe(v, p2, q2, lerpf(l[1], l[2] - 2.2, k / 5.0) + 0.05, l, col.darkened(0.34 if k == 0 else 0.18), 3.0, e)
		_seams(v, p2, q2, step, l, col.darkened(0.3) if roof != "clear" else Color("f2f6f8"), e, 5.0)
		if roof in ["paper", "canopy", "plate"]:
			_seams(v, p2, q2, step / 3.0, l, col.darkened(0.12), e, 1.6)
	elif kind == "shell":
		var deck: float = l[2]
		var plain: bool = not "green" in more
		for i in 9:
			_stripe(v, p2, q2, -10.0 + i * 5.0, l, col.darkened(0.16 if i % 2 else 0.26), 3.0, e)
		_seams(v, p2, q2, 5.0, l, col.darkened(0.2), e, 3.0)
		if plain:
			_seams(v, p2, q2, 1.25, l, col.darkened(0.08), e, 1.4)
		_ring(v, p2, q2, deck - 0.9, deck, l, col.darkened(0.45), e)                # 처마의 물받이
		_ring(v, p2, q2, deck - 4.6, deck - 2.8, l, (glow if not "cap" in more else ink).darkened(0.14), e)
		if e["dome"][0] in ["dome", "cone", "arch"] and plain:                      # 하늘빛이 드는 창
			_ring(v, p2, q2, deck * 0.5, deck * 0.64, l, Color("6f93a4").darkened(0.05 * (h % 4)), e)
			for c: float in [deck * 0.5, deck * 0.57, deck * 0.64]:
				_stripe(v, p2, q2, c, l, col.lightened(0.1), 3.0, e)
			if q2[0].x > deck * 0.5 and q2[0].x < deck * 0.64:
				_seams(v, p2, q2, 2.5, l, col.lightened(0.1), e, 3.0)
		if "cap" in more:
			_ring(v, p2, q2, -99.0, -7.0, l, glow.darkened(0.12), e)
			_ring(v, p2, q2, -5.5, -3.5, l, ink, e)
		if e["dome"][0] in ["flat", "step", "sag"] and h % 149 == 0 and q[0].x > 2.0 and q[0].x < deck - 7.0:
			_box(v, at, _z(q[0], l, e))
	elif kind == "floor" and l[2] - l[1] > 1.5:
		_stripe(v, p2, q2, l[2] - 0.08, l, col.darkened(0.35), 2.0, e)


## 지붕 위의 공조기 하나
static func _box(v: IsoView, at: Vector2i, z: float) -> void:
	var c := v._iso_t(at.x + 1.6, at.y + 1.0) - Vector2(0, z)
	var col := Color("a7adad")
	v._m.poly(PackedVector2Array([c + Vector2(-54, -44), c + Vector2(-10, -22), c + Vector2(-10, 10), c + Vector2(-54, -12)]), col.darkened(0.14))
	v._m.poly(PackedVector2Array([c + Vector2(-10, -22), c + Vector2(22, -38), c + Vector2(22, -6), c + Vector2(-10, 10)]), col.darkened(0.36))
	v._m.poly(PackedVector2Array([c + Vector2(-54, -44), c + Vector2(-22, -60), c + Vector2(22, -38), c + Vector2(-10, -22)]), col.lightened(0.08))
	v._m.poly(v._ellipse(c + Vector2(-16, -41), 14.0, 7.0), col.darkened(0.55))


static func _ring(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, a: float, c: float, l: Array, col: Color, e: Dictionary) -> void:
	var cut := _clip(p, q, a, c)
	if cut[0].size() < 3:
		return
	var top := PackedVector2Array()
	for i in cut[0].size():
		top.append(v._iso_t(cut[0][i].x, cut[0][i].y) - Vector2(0, _z(cut[1][i], l, e)))
	v._m.poly(top, col.lerp(Color("eef3f8"), 0.6 * v._snowed) if v.world.season == 3 else col)


static func _stripe(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, c: float, l: Array, col: Color, w: float, e: Dictionary) -> void:
	var x := _cross(p, q, c)
	if not x.is_empty():
		v._m.line(v._iso_t(x[0].x, x[0].y) - Vector2(0, _z(x[2], l, e)), v._iso_t(x[1].x, x[1].y) - Vector2(0, _z(x[3], l, e)), col, w)


## 난간과 직각으로 난 이음매 (s가 step의 배수인 곳)
static func _seams(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, step: float, l: Array, col: Color, e: Dictionary, wide := 1.2) -> void:
	var lo := INF
	var hi := -INF
	for one in q:
		lo = minf(lo, one.y)
		hi = maxf(hi, one.y)
	if hi - lo > 4.0 or floorf(lo / step) == floorf(hi / step):
		return
	var c := floorf(hi / step) * step
	var out: Array = []
	for i in p.size():
		var j := (i + 1) % p.size()
		var da := q[i].y - c
		var db := q[j].y - c
		if (da < 0.0) != (db < 0.0):
			var k := da / (da - db)
			var at := p[i].lerp(p[j], k)
			out.append(v._iso_t(at.x, at.y) - Vector2(0, _z(q[i].lerp(q[j], k), l, e)))
	if out.size() == 2:
		v._m.line(out[0], out[1], col, wide)


## 의자 줄 (venue.gd의 것과 같은 생김새)
static func _seats(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, l: Array, ink: Color, glow: Color, grad: Vector2, toward: bool, flat: bool) -> void:
	var cut := _clip(p, q, l[1], l[2])
	var p2: PackedVector2Array = cut[0]
	var q2: PackedVector4Array = cut[1]
	if p2.size() < 3:
		return
	var top := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for i in p2.size():
		top.append(v._iso_t(p2[i].x, p2[i].y) - Vector2(0, _z(q2[i], l)))
		lo = minf(lo, q2[i].x)
		hi = maxf(hi, q2[i].x)
	var base := STONE.darkened(0.16)
	v._m.poly(top, base)
	var block := floori(q2[0].y / Venue.PITCH)
	var col := ink.lightened(0.1) if posmod(block, 5) != 2 else glow.darkened(0.12)
	col = col.lerp(Color("8f8c82"), 0.2)
	var first := floori(lo)
	var last := ceili(hi)
	for r in range(first, last + 1):
		var row := r if toward else last + first - r
		var x := _cross(p2, q2, row + 0.62)
		if x.is_empty() or row + 0.62 < l[1] or row + 0.62 > l[2]:
			continue
		var a0 := v._iso_t(x[0].x, x[0].y) - Vector2(0, _z(x[2], l))
		var a1 := v._iso_t(x[1].x, x[1].y) - Vector2(0, _z(x[3], l))
		var s0: float = x[2].y
		var s1: float = x[3].y
		var long: float = x[0].distance_to(x[1])
		if absf(s1 - s0) > long * 2.0 + 0.5:
			s1 = s0 + long
		var rise := 5.0 if flat else 7.0
		v._m.poly(PackedVector2Array([a0, a1, a1 + Vector2(0, rise), a0 + Vector2(0, rise)]), base.darkened(0.2 if not toward else 0.34))
		var tone := col.darkened(0.03 * posmod(row * 7 + block, 3))
		var fwd := Vector2((-grad.x + grad.y) * 32.0, (-grad.x - grad.y) * 16.0) * 0.4
		var from := minf(s0, s1)
		var to := maxf(s0, s1)
		if to - from < 0.02:
			continue
		var tall := 4.0 if flat else 11.0
		for i in range(floori(from * 2.0), ceili(to * 2.0)):
			var c0 := maxf(from, i * 0.5 + 0.05)
			var c1 := minf(to, i * 0.5 + 0.45)
			if c1 - c0 < 0.03:
				continue
			if fposmod(i * 0.5, Venue.PITCH) < 1.4:
				if fposmod(i * 0.5, Venue.PITCH) < 0.9:      # 계단 통로
					var g0 := a0.lerp(a1, (c0 - s0) / (s1 - s0))
					var g1 := a0.lerp(a1, (c1 - s0) / (s1 - s0))
					v._m.poly(PackedVector2Array([g0 + fwd, g1 + fwd, g1, g0]), Color("e4dfc8") if row % 2 else STONE)
				continue
			var wear := Region._hash(i + 4096, row * 31 + 7) % 41
			if wear == 0:
				continue
			var paint := tone.lerp(Color("6d6a60"), 0.35) if wear < 5 else tone
			var h0 := a0.lerp(a1, (c0 - s0) / (s1 - s0)) - Vector2(0, 2)
			var h1 := a0.lerp(a1, (c1 - s0) / (s1 - s0)) - Vector2(0, 2)
			var up := Vector2(0, -tall)
			if toward:
				v._m.poly(PackedVector2Array([h0 + fwd, h1 + fwd, h1, h0]), paint.lightened(0.1))
				v._m.poly(PackedVector2Array([h0 + up, h1 + up, h1, h0]), paint.darkened(0.24))
			else:
				v._m.poly(PackedVector2Array([h0 + up, h1 + up, h1, h0]), paint.darkened(0.12))
				v._m.poly(PackedVector2Array([h0, h1, h1 + fwd, h0 + fwd]), paint.lightened(0.12) if wear > 7 else paint)


## 벽 한 토막. n = 벽이 보는 쪽
static func _wall(v: IsoView, p: PackedVector2Array, q: PackedVector4Array, c: float, style: String, z0: float, z1: float, n: Vector2, ink: Color, glow: Color, e: Dictionary, gate: bool) -> void:
	var x := _cross(p, q, c)
	if x.is_empty():
		return
	var a := v._iso_t(x[0].x, x[0].y)
	var d := v._iso_t(x[1].x, x[1].y)
	var k0 := lerpf(1.0, 0.3, x[2].z) if _near else 1.0
	var k1 := lerpf(1.0, 0.3, x[3].z) if _near else 1.0
	var outer: bool = style in SKINS or style == "crown"
	if outer:                           # 바깥벽은 지붕의 흐름을 따라 오르내려요
		k0 *= x[2].w
		k1 *= x[3].w
	var shade := 0.1 + 0.26 * clampf(n.x, 0.0, 1.0)
	var quad := func(x0: float, x1: float, h0: float, h1: float, col: Color) -> void:
		var l := a.lerp(d, x0)
		var r := a.lerp(d, x1)
		var kl := lerpf(k0, k1, x0)
		var kr := lerpf(k0, k1, x1)
		v._m.poly(PackedVector2Array([l - Vector2(0, h1 * kl), r - Vector2(0, h1 * kr), r - Vector2(0, h0 * kr), l - Vector2(0, h0 * kl)]), col.darkened(shade))
	var s0: float = x[2].y
	var s1: float = x[3].y
	var long: float = x[0].distance_to(x[1])
	if absf(s1 - s0) > long * 2.0 + 0.5:
		s1 = s0 + long
	if style in SKINS:
		skin(style, quad, s0, s1, z0, z1, Color(e["tone"][0]), Color(e["tone"][1]), glow)
		if gate:                         # 유리 정문
			quad.call(0.0, 1.0, 0.0, 92.0, Color("1b2328"))
			quad.call(0.42, 0.58, 0.0, 88.0, Color("5b6a72"))
			quad.call(0.0, 1.0, 86.0, 100.0, glow)
		return
	match style:
		"pad":
			quad.call(0.0, 1.0, z0, z1, ink.lightened(0.04))
			quad.call(0.0, 1.0, z1 - 4.0, z1, glow)
		"boards":                       # 하키장의 판자와 그 위의 유리
			quad.call(0.0, 1.0, 0.0, 22.0, Color("f0f2f2"))
			quad.call(0.0, 1.0, 0.0, 4.0, Color("e8c23a"))
			Venue._each(s0, s1, 7.0, 5.0, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, 7.0, 18.0, [ink, glow.darkened(0.2), Color("2c3a44"), Color("b8342c")][posmod(i, 4)]))
			quad.call(0.0, 1.0, 22.0, 24.0, ink)
			quad.call(0.0, 1.0, 24.0, z1, Color(0.8, 0.92, 0.96, 0.2))
			Venue._each(s0, s1, 2.4, 0.08, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, 24.0, z1, Color("b8c4c8")))
		"fence":                        # 경주장의 바깥벽: 콘크리트 담과 그 위로 높이 친 철망
			quad.call(0.0, 1.0, 0.0, 22.0, Color("eceae2"))
			Venue._each(s0, s1, 16.0, 9.0, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, 5.0, 17.0, [ink, glow, Color("2c3a44"), Color("e8e8e2"), Color("2f6a9a")][posmod(i * 3, 5)]))
			quad.call(0.0, 1.0, 20.0, 22.0, ink)
			quad.call(0.0, 1.0, 22.0, 92.0, Color(0.75, 0.8, 0.84, 0.13))
			for h: float in [40.0, 58.0, 76.0, 91.0]:
				quad.call(0.0, 1.0, h, h + 1.3, Color(0.8, 0.84, 0.86, 0.6))
			Venue._each(s0, s1, 6.0, 0.22, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, 22.0, 96.0, Color("aab2b6")))
		"low":                          # 피트와 트랙 사이의 낮은 담
			quad.call(0.0, 1.0, 0.0, 20.0, Color("e6e4dc"))
			Venue._each(s0, s1, 4.0, 2.0, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, 4.0, 15.0, ink))
			quad.call(0.0, 1.0, 18.0, 20.0, Color("b8b6ae"))
		"tires":                        # 겹겹이 쌓은 타이어
			quad.call(0.0, 1.0, 0.0, 27.0, Color("1c1d20"))
			for r in 4:
				quad.call(0.0, 1.0, r * 6.8 + 0.8, r * 6.8 + 2.4, Color("34363a"))
			Venue._each(s0, s1, 0.7, 0.1, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, 0.0, 26.0, Color("0e0f11")))
			Venue._each(s0, s1, 8.0, 4.0, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, 7.4, 20.6, Color("c8322c") if i % 2 else Color("eeeee8")))
		"rail":
			quad.call(0.0, 1.0, 20.0, 24.0, ink)
			quad.call(0.0, 1.0, 24.0, z1, Color(0.8, 0.92, 0.96, 0.12))
		"plain": quad.call(0.0, 1.0, z0, z1, STONE.darkened(0.12))
		"stub": quad.call(0.0, 1.0, z0, z1, STONE.darkened(0.2))
		"lip":
			quad.call(0.0, 1.0, z0, z1, ink.lightened(0.06))
			quad.call(0.0, 1.0, z1 - 3.0, z1, Color("e8e8e2"))
			Venue._each(s0, s1, 9.0, 1.2, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 - 9.0, z0, Color("d8d8ce")))      # 처마 끝의 조명
		"suite":
			quad.call(0.0, 1.0, z0, z1, Color("ccc8bc"))
			var tall := z1 - z0
			for r in 2:
				var b0 := z0 + tall * (r + 0.16) * 0.5
				var b1 := z0 + tall * (r + 0.84) * 0.5
				Venue._each(s0, s1, 3.0, 2.7, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, b0, b1, Color("20303a").lerp(Color("5a7480"), 0.12 * posmod(i * 5 + r * 3, 5)))
					quad.call(x0, x1, b1 - 4.0, b1, Color("7d98a4")))
		"ribbon":
			quad.call(0.0, 1.0, z0, z1, Color("16181c"))
			Venue._each(s0, s1, 9.0, 6.0, func(x0: float, x1: float, i: int) -> void:
				quad.call(x0, x1, z0 + 4.0, z1 - 4.0, (glow if i % 2 else ink.lightened(0.25)).darkened(0.45)))
		"crown":
			quad.call(0.0, 1.0, z0, z1, ink if not "neon" in e.get("more", []) else Color("2a1420"))
			quad.call(0.0, 1.0, z0, z0 + 5.0, glow if not "neon" in e.get("more", []) else Color("ff3a8a"))
			quad.call(0.0, 1.0, z1 - 4.0, z1, Color("e4e6e4"))


const SKINS: Array[String] = ["glass", "louver", "scales", "brick", "ribs", "mesh", "lattice", "pillow", "wave", "swirl", "timber", "stone", "panel", "black", "glassband"]


## 바깥벽의 생김새. a, b = 그 벽의 색 둘, glow = 팀의 밝은 색. quad(왼쪽, 오른쪽, 아래, 위, 색)
static func skin(style: String, quad: Callable, s0: float, s1: float, z0: float, z1: float, a: Color, b: Color, glow: Color) -> void:
	var tall := z1 - z0
	match style:
		"glass":                        # 유리벽과 엇갈린 쇠살
			quad.call(0.0, 1.0, z0, z1, b)
			Venue._each(s0, s1, 1.0, 0.94, func(x0: float, x1: float, i: int) -> void:
				for r in 6:
					quad.call(x0, x1, z0 + tall * r / 6.0 + 2.0, z0 + tall * (r + 1) / 6.0 - 1.0, b.lerp(Color("9cbcc8"), 0.08 * r + 0.035 * posmod(i * 7 + r * 13, 9))))
			Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:
				var k := fposmod(i * 0.25, 12.0) / 12.0
				for way: float in [k, 1.0 - k]:
					var h := z0 + tall * way
					quad.call(x0, x1, maxf(z0, h - 8.0), minf(z1, h + 8.0), a))
		"glassband":                    # 층층이 두른 유리 띠
			quad.call(0.0, 1.0, z0, z1, a)
			for r in 5:
				Venue._each(s0, s1, 2.0, 1.9, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, z0 + tall * (r + 0.2) / 5.0, z0 + tall * (r + 0.84) / 5.0, b.lerp(Color("a8ccd8"), 0.06 * posmod(i * 5 + r * 3, 7))))
				quad.call(0.0, 1.0, z0 + tall * (r + 0.84) / 5.0, z0 + tall * (r + 0.88) / 5.0, a.darkened(0.25))
		"louver":                       # 은빛 가로 살이 겹겹이
			quad.call(0.0, 1.0, z0, z1, b)
			quad.call(0.0, 1.0, z0, z0 + 70.0, b.lightened(0.12))
			Venue._each(s0, s1, 5.0, 0.5, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, z0 + 84.0, Color("c8ccce")))
			var n := int((tall - 84.0) / 22.0)
			for r in n:
				var h := z0 + 84.0 + r * 22.0
				quad.call(0.0, 1.0, h, h + 15.0, a.darkened(0.16 * (1.0 - float(r) / n)))
				quad.call(0.0, 1.0, h + 13.0, h + 15.0, a.lightened(0.3))
			Venue._each(s0, s1, 8.0, 0.14, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 84.0, z1, a.darkened(0.3)))
		"scales":                       # 비늘처럼 겹친 쇠판
			quad.call(0.0, 1.0, z0, z1, b)
			var n := int(tall / 26.0)
			for r in range(1, n):
				Venue._each(s0 + (r % 2) * 0.8, s1 + (r % 2) * 0.8, 1.6, 1.5, func(x0: float, x1: float, i: int) -> void:
					var h := z0 + r * 26.0
					var tone := a.lightened(0.05 * posmod(i * 7 + r * 5, 5)).darkened(0.05 * posmod(i * 3 + r * 11, 4))
					quad.call(x0, x1, h, h + 24.0, tone)
					quad.call(x0, x1, h, h + 5.0, tone.darkened(0.3)))
		"brick":                        # 아치가 늘어선 벽돌
			quad.call(0.0, 1.0, z0, z1, a)
			for i in int(tall / 14.0):
				quad.call(0.0, 1.0, z0 + 14.0 * i, z0 + 14.0 * i + 1.0, a.darkened(0.15))
			quad.call(0.0, 1.0, z0, z0 + 10.0, Color("8d8a80"))
			var rows := maxi(1, int(tall / 130.0))
			var one := (tall - 40.0) / rows
			for r in rows:
				var foot := z0 + 10.0 + one * r
				Venue._each(s0, s1, 0.4, 0.4, func(x0: float, x1: float, i: int) -> void:
					var bay := fposmod((i + 0.5) * 0.4, 7.0) - 3.5
					if absf(bay) < 2.4:
						var arch := sqrt(maxf(0.0, 1.0 - bay * bay / 5.8))
						quad.call(x0, x1, foot + 4.0, foot + one * 0.46 + one * 0.34 * arch, Color("d2c6ac"))
						if absf(bay) < 2.1:
							quad.call(x0, x1, foot + 4.0, foot + one * 0.42 + one * 0.32 * arch, b.lerp(Color("7f9aa4"), 0.2 if posmod(i, 5) == 0 else 0.08))
					elif absf(bay) > 3.1:
						quad.call(x0, x1, foot, foot + one, a.lightened(0.1)))
				quad.call(0.0, 1.0, foot + one - 8.0, foot + one - 3.0, Color("d8ccb2"))
			quad.call(0.0, 1.0, z1 - 26.0, z1 - 8.0, a.darkened(0.12))
			quad.call(0.0, 1.0, z1 - 8.0, z1, Color("e0d6be"))
		"stone":                        # 굵은 돌기둥 사이의 높은 창
			quad.call(0.0, 1.0, z0, z1, a)
			Venue._each(s0, s1, 4.0, 2.6, func(x0: float, x1: float, i: int) -> void:
				quad.call(x0, x1, z0 + 40.0, z1 - 60.0, b)
				for r in 5:
					quad.call(x0, x1, z0 + 44.0 + (tall - 108.0) * r / 5.0, z0 + 38.0 + (tall - 108.0) * (r + 1) / 5.0, b.lerp(Color("8fa8b2"), 0.1 + 0.07 * posmod(i * 3 + r * 5, 5))))
			quad.call(0.0, 1.0, z0, z0 + 28.0, a.darkened(0.25))
			quad.call(0.0, 1.0, z1 - 46.0, z1 - 40.0, a.darkened(0.2))
			quad.call(0.0, 1.0, z1 - 12.0, z1, a.lightened(0.25))
		"ribs":                         # 콘크리트 갈비
			quad.call(0.0, 1.0, z0, z1, b)
			for r in range(1, 4):
				quad.call(0.0, 1.0, z0 + tall * r / 4.0 - 7.0, z0 + tall * r / 4.0 + 7.0, a.darkened(0.3))
			Venue._each(s0, s1, 3.0, 1.0, func(x0: float, x1: float, _i: int) -> void:
				quad.call(x0, x1, z0, z1, a)
				quad.call(lerpf(x0, x1, 0.7), x1, z0, z1, a.darkened(0.24)))
			quad.call(0.0, 1.0, z1 - 26.0, z1, a.lightened(0.1))
		"mesh":                         # 색이 번져 오르는 쇠그물
			quad.call(0.0, 1.0, z0, z0 + 76.0, Color("2c3438"))
			Venue._each(s0, s1, 4.0, 0.4, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, z0 + 76.0, Color("b4babc")))
			for r in 10:
				quad.call(0.0, 1.0, z0 + 76.0 + (tall - 76.0) * r / 10.0, z0 + 76.0 + (tall - 76.0) * (r + 1) / 10.0, b.lerp(a, r / 9.0))
			Venue._each(s0, s1, 2.0, 0.1, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0 + 76.0, z1, a.darkened(0.3)))
			quad.call(0.0, 1.0, z1 - 5.0, z1, Color("eceeec"))
		"lattice":                      # 속이 들여다보이는 쇠뼈대
			quad.call(0.0, 1.0, z0, z1, Color("33393d"))
			var n := maxi(2, int(tall / 96.0))
			for r in n:
				quad.call(0.0, 1.0, z0 + tall * r / n, z0 + tall * r / n + 12.0, STONE)
				Venue._each(s0, s1, 3.0, 1.6, func(x0: float, x1: float, i: int) -> void:
					if posmod(i * 5 + r * 3, 4):
						quad.call(x0, x1, z0 + tall * r / n + 14.0, z0 + tall * (r + 0.6) / n, Color("55626a").lerp(b, 0.3)))
			Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:
				var k := fposmod(i * 0.25, 6.0) / 6.0
				for r in n:
					var h := z0 + tall * (r + (k if (int(floorf(i * 0.25 / 6.0)) + r) % 2 else 1.0 - k)) / n
					quad.call(x0, x1, h - 5.0, h + 5.0, a))
			Venue._each(s0, s1, 6.0, 0.6, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, z1, a.darkened(0.1)))
			quad.call(0.0, 1.0, z1 - 14.0, z1, b)
		"pillow":                       # 공기를 넣은 하얀 방석들
			quad.call(0.0, 1.0, z0, z1, b)
			var n := int(tall / 44.0)
			for r in n:
				Venue._each(s0 + (r % 2) * 1.5, s1 + (r % 2) * 1.5, 3.0, 2.86, func(x0: float, x1: float, i: int) -> void:
					var h := z0 + tall * r / n
					var tone := a.lerp(b, 0.12 * posmod(i * 5 + r * 7, 4))
					quad.call(x0, x1, h + 2.0, h + tall / n - 2.0, tone)
					quad.call(lerpf(x0, x1, 0.15), lerpf(x0, x1, 0.6), h + tall / n * 0.5, h + tall / n - 7.0, tone.lightened(0.5)))
		"wave":                         # 물결치는 하얀 판과 그 아래의 유리
			quad.call(0.0, 1.0, z0, z1, b)
			Venue._each(s0, s1, 2.0, 1.9, func(x0: float, x1: float, i: int) -> void:
				for r in 4:
					quad.call(x0, x1, z0 + 10.0 + r * 42.0, z0 + 48.0 + r * 42.0, b.lerp(Color("9ac0cc"), 0.1 + 0.06 * posmod(i * 3 + r * 5, 6))))
			Venue._each(s0, s1, 0.5, 0.5, func(x0: float, x1: float, i: int) -> void:
				var h := z0 + tall * 0.36 + 52.0 * sin(i * 0.5 * 0.21)
				quad.call(x0, x1, h, z1, a.darkened(0.02 * posmod(i / 4, 4)))
				quad.call(x0, x1, h, h + 7.0, a.darkened(0.35)))
			for r in 4:
				quad.call(0.0, 1.0, z0 + tall * (0.62 + r * 0.1), z0 + tall * (0.62 + r * 0.1) + 2.0, a.darkened(0.16))
		"swirl":                        # 깎아 놓은 사과 껍질처럼 비스듬히 감긴 하얀 띠
			quad.call(0.0, 1.0, z0, z1, b)
			Venue._each(s0, s1, 0.5, 0.5, func(x0: float, x1: float, i: int) -> void:
				var slip := fposmod(i * 0.5 * 1.5, 92.0)
				var h := z0 - 92.0 + slip
				while h < z1:
					quad.call(x0, x1, maxf(z0, h), clampf(h + 58.0, z0, z1), a)
					quad.call(x0, x1, clampf(h, z0, z1), clampf(h + 8.0, z0, z1), a.darkened(0.28))
					h += 92.0)
		"timber":                       # 세로 나무 살
			quad.call(0.0, 1.0, z0, z1, b)
			quad.call(0.0, 1.0, z0, z0 + 66.0, b.lerp(Color("7fa0a8"), 0.3))
			Venue._each(s0, s1, 0.5, 0.34, func(x0: float, x1: float, i: int) -> void: quad.call(x0, x1, z0 + 66.0, z1, a.lightened(0.05 * posmod(i * 7, 4)).darkened(0.05 * posmod(i * 3, 5))))
			Venue._each(s0, s1, 6.0, 0.5, func(x0: float, x1: float, _i: int) -> void: quad.call(x0, x1, z0, z1, a.darkened(0.3)))
			for r in range(1, 4):
				quad.call(0.0, 1.0, z0 + 66.0 + (tall - 66.0) * r / 4.0, z0 + 71.0 + (tall - 66.0) * r / 4.0, a.darkened(0.42))
		"panel":                        # 파란 네모판이 흩어진 벽
			quad.call(0.0, 1.0, z0, z1, a.darkened(0.4))
			var n := int(tall / 38.0)
			for r in n:
				Venue._each(s0, s1, 2.0, 1.94, func(x0: float, x1: float, i: int) -> void:
					var h := Region._hash(i + 512, r) % 12
					quad.call(x0, x1, z0 + tall * r / n + 1.0, z0 + tall * (r + 1) / n - 1.0, b if h == 0 else a.lerp(Color("bcd8e4"), 0.05 * h)))
		"black":                        # 검은 유리에 금빛 줄
			quad.call(0.0, 1.0, z0, z1, a)
			for r in 7:
				Venue._each(s0, s1, 2.5, 2.42, func(x0: float, x1: float, i: int) -> void:
					quad.call(x0, x1, z0 + tall * r / 7.0 + 1.0, z0 + tall * (r + 1) / 7.0 - 1.0, a.lightened(0.05 + 0.025 * posmod(i * 5 + r * 3, 6))))
			Venue._each(s0, s1, 0.25, 0.25, func(x0: float, x1: float, i: int) -> void:
				var h := z0 + tall * (0.3 + 0.55 * fposmod(i * 0.25 / 60.0, 1.0))
				quad.call(x0, x1, h, h + 9.0, b))


## 통로 옆과 관중석 끝의 드러난 벽
static func _ends(v: IsoView, mask: PackedByteArray, bands: Array, x: int, y: int, m: int, p: PackedVector2Array, q: PackedVector4Array) -> void:
	if m != 1:
		return
	for side in 2:
		if side == 0 and (x == 63 or mask[y * 64 + x + 1] == 1) or side == 1 and (y == 63 or mask[(y + 1) * 64 + x] == 1):
			continue
		var i := 1 if side == 0 else 3
		if absf(q[i].x - q[2].x) < 0.5:
			continue
		var z := [0.0, 0.0]
		for l: Array in bands:
			if l[0] in ["seat", "floor", "grass"]:
				for j in 2:
					var e := q[i] if j == 0 else q[2]
					var o := q[2] if j == 0 else q[i]
					var t := clampf(e.x, minf(e.x, o.x) + 0.02, maxf(e.x, o.x) - 0.02)
					if t >= l[1] and t <= l[2]:
						z[j] = maxf(z[j], _z(Vector4(t, e.y, e.z, e.w), l))
		if z[0] <= 0.0 and z[1] <= 0.0:
			continue
		var a := v._iso_t(p[i].x, p[i].y)
		var c := v._iso_t(p[2].x, p[2].y)
		v._m.poly(PackedVector2Array([a - Vector2(0, z[0]), c - Vector2(0, z[1]), c, a]), STONE.darkened(0.46 if side == 0 else 0.3))
		v._m.line(a - Vector2(0, z[0]), c - Vector2(0, z[1]), STONE.lightened(0.15), 2.0)


# ---------------------------------------------------------------- 그리기: 바닥

static func ground(v: IsoView, x: int, y: int, tile: String, one: Dictionary) -> bool:
	var e := plan_of(one)
	var kind: String = one["kind"]
	var form := shape(one, Vector2i(x >> 6, y >> 6) - Vector2i(one["at"]))
	var i := (y & 63) * 65 + (x & 63)
	var j := (y & 63) * 64 + (x & 63)
	var m: int = form["mask"][j]
	var a: PackedVector4Array = form["a"]
	var t := a[i].x
	var pts := PackedVector2Array([v._iso_t(x, y), v._iso_t(x + 1, y), v._iso_t(x + 1, y + 1), v._iso_t(x, y + 1)])
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	var near := Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16)
	var p := _local(e, x - int(one["at"].x) * 64 + 0.5, y - int(one["at"].y) * 64 + 0.5)
	var ink: Color = team(one)[1]
	var side: int = form["side"][j]
	if side == 9 or m == 0 and t > 0.5:
		if m == 0 and t > 0.0 and t < 24.0 + _deck(e, kind, _side(p, HALF[kind])) and tile == "." and not e["at"] is String:
			var clay := Color("cfc9bc") if posmod(floori(t / 4.0), 2) else Color("b7b0a4")      # 문 앞의 광장
			if posmod(floori(form["b"][i].y / 8.0), 4) == 0:
				clay = clay.lerp(ink, 0.24)
			v._m.tiled(Art.at("walk"), pts, from, clay)
			if v.world.season == 3:
				v._m.tiled(Art.at("slush"), pts, from, Color.WHITE)
			return true
		if m == 0 and t > 0.0 and e["at"] is String and tile == "." and posmod(y, 9) in [4, 5] and t > 60.0 and posmod(x, 24) > 3:
			v._ground_art(x, y, pts, tile, false, false, Region._hash(x, y))        # 주차선
			if posmod(x, 4) == 0:
				v._m.line(v._iso_t(x, y), v._iso_t(x, y + 1), Color(0.9, 0.9, 0.86, 0.5), 2.0)
			return true
		return false
	if t < -0.5 or m == 3 and t < 0.5:
		match kind:
			"hoop":
				var pair: Array = [["e6bf84", "c8b8a0"], ["d8a468", "b89a78"], ["f0d2a0", "c8b8a0"], ["c89a68", "9a8268"]][posmod(hash(one["name"]), 4)]
				v._m.tiled(Art.at("floor_wood"), pts, near, Color(pair[0]) if absf(p.x) < 14.0 and absf(p.y) < 7.5 else ink.lerp(Color(pair[1]), 0.3))
			"rink":
				# 도시에 전기가 있는 동안은 얼음, 끊긴 뒤에는 녹아서 물기만 남은 하얀 바닥
				var cold: bool = v.world.mains
				v._m.poly(pts, (Color("e6f0f5") if cold else Color("c3cbcd")).darkened(0.012 * (Region._hash(x, y) % 4)))
				v._m.tiled(Art.at("snow"), pts, from, Color(1, 1, 1, 0.32) if cold else Color(0.55, 0.62, 0.66, 0.4))
			_:
				var tone := Color("a4c078") if posmod(floori((p.x + 57.0) / 9.5), 2) else Color("bcd48e")
				if absf(p.x) > 53.5 or absf(p.y) > 35.0:
					tone = Color("98ac74")
				tone = tone.lerp(Color("cfc58c"), 0.14 * (1.0 + sin(x * 0.21 + y * 0.13) * sin(y * 0.17)))
				if v.world.season == 2:
					tone *= Color(1.0, 0.88, 0.7)
				v._m.tiled(Art.at("grass"), pts, from, tone)
				if v.world.season == 3:
					v._m.tiled(Art.at("snow"), pts, from, Color.WHITE)
		return true
	if maxf(maxf(t, a[i + 1].x), maxf(a[i + 65].x, a[i + 66].x)) > _deck(e, kind, side) - 0.01:
		return false                     # 외벽이 지나는 칸은 바깥 땅이 보여요
	v._m.tiled(Art.at("floor_tile"), pts, near, Color("b9b6ae") if (x / 4 + y / 4) % 2 else Color("aeaba4"))
	return true


static var _drawn := {}


## 바닥에 그은 줄 [시작, 끝, 굵기, 색] (경기장 왼쪽 위에서 잰 칸)
static func lines(one: Dictionary) -> Array:
	var name := "%s:%s" % [one["name"], one["kind"]]
	if _drawn.has(name):
		return _drawn[name]
	var e := plan_of(one)
	var out: Array = []
	var ink: Color = team(one)[1]
	var glow: Color = team(one)[2]
	var add := func(a: Vector2, b: Vector2, w: float, col: Color) -> void:
		if e.get("turn", false):
			out.append([_mid(e) + Vector2(a.y, a.x), _mid(e) + Vector2(b.y, b.x), w, col])
		else:
			out.append([_mid(e) + a, _mid(e) + b, w, col])
	var loop := func(list: Array, w: float, col: Color) -> void:
		for i in list.size() - 1:
			add.call(list[i], list[i + 1], w, col)
	var arc := func(c: Vector2, r: float, a0: float, a1: float) -> Array:
		var way: Array = []
		var n := maxi(8, ceili(r * absf(a1 - a0) / 0.7))
		for i in n + 1:
			way.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
		return way
	var disc := func(c: Vector2, r: float, col: Color, from := -1.0, to := 1.0) -> void:      # 속을 채운 원 (from ~ to는 가로로 자를 때)
		var n := maxi(5, ceili(r * 12.0))
		for i in n:
			var y := (float(i) + 0.5) / n * 2.0 - 1.0
			var x := sqrt(1.0 - y * y)
			add.call(c + Vector2(maxf(-x, from), y) * r, c + Vector2(minf(x, to), y) * r, r * 2.0 / n + 0.02, col)
	match String(one["kind"]):
		"kick":
			var L := Vector2(52.5, 34.0)
			var w := 0.17
			loop.call([-L, Vector2(L.x, -L.y), L, Vector2(-L.x, L.y), -L], w, Venue.LINE)
			add.call(Vector2(0, -L.y), Vector2(0, L.y), w, Venue.LINE)
			loop.call(arc.call(Vector2.ZERO, 9.15, 0.0, TAU), w, Venue.LINE)
			disc.call(Vector2.ZERO, 0.3, Venue.LINE)
			for s: float in [-1.0, 1.0]:
				var x := s * L.x
				loop.call([Vector2(x, -20.15), Vector2(x - s * 16.5, -20.15), Vector2(x - s * 16.5, 20.15), Vector2(x, 20.15)], w, Venue.LINE)
				loop.call([Vector2(x, -9.16), Vector2(x - s * 5.5, -9.16), Vector2(x - s * 5.5, 9.16), Vector2(x, 9.16)], w, Venue.LINE)
				var spot := Vector2(x - s * 11.0, 0)
				disc.call(spot, 0.26, Venue.LINE)
				var half := acos(5.5 / 9.15)
				var face := PI if s > 0.0 else 0.0
				loop.call(arc.call(spot, 9.15, face - half, face + half), w, Venue.LINE)
				for t: float in [-1.0, 1.0]:
					var from := (Vector2(-s, 0)).angle()
					var to := from + angle_difference(from, Vector2(0, -t).angle())
					loop.call(arc.call(Vector2(x, t * L.y), 1.0, from, to), w, Venue.LINE)
		"rink":
			var red := Color("c8303a")
			var blue := Color("2a58b0")
			add.call(Vector2(0, -12.8), Vector2(0, 12.8), 0.34, red)
			loop.call(arc.call(Vector2.ZERO, 4.57, 0.0, TAU), 0.12, blue)
			disc.call(Vector2.ZERO, 3.2, ink)
			disc.call(Vector2.ZERO, 1.9, glow)
			disc.call(Vector2.ZERO, 1.1, ink)
			for s: float in [-1.0, 1.0]:
				add.call(Vector2(s * 7.6, -12.8), Vector2(s * 7.6, 12.8), 0.34, blue)
				add.call(Vector2(s * 27.1, -11.6), Vector2(s * 27.1, 11.6), 0.1, red)
				disc.call(Vector2(s * 27.1, 0), 1.9, Color("86bfe4"), -1.0 if s > 0.0 else 0.0, 0.0 if s > 0.0 else 1.0)
				for t: float in [-1.0, 1.0]:
					loop.call(arc.call(Vector2(s * 21.0, t * 6.7), 4.57, 0.0, TAU), 0.1, red)
					disc.call(Vector2(s * 21.0, t * 6.7), 0.3, red)
					disc.call(Vector2(s * 6.1, t * 6.7), 0.3, red)
		"hoop":
			var L := Vector2(14.3, 7.6)
			for s: float in [-1.0, 1.0]:
				add.call(Vector2(s * L.x, 0), Vector2(s * (L.x - 5.8), 0), 4.9, Color(ink, 0.92))
				loop.call([Vector2(s * L.x, -2.45), Vector2(s * (L.x - 5.8), -2.45), Vector2(s * (L.x - 5.8), 2.45), Vector2(s * L.x, 2.45)], 0.09, Color.WHITE)
				loop.call(arc.call(Vector2(s * (L.x - 5.8), 0), 1.8, 0.0, TAU), 0.09, Color.WHITE)
				var hoop := Vector2(s * (L.x - 1.6), 0)
				var half := acos(6.7 / 7.24)
				loop.call([Vector2(s * L.x, -6.7), hoop + Vector2(-s * 7.24 * sin(half), -6.7)], 0.09, Color.WHITE)
				loop.call([Vector2(s * L.x, 6.7), hoop + Vector2(-s * 7.24 * sin(half), 6.7)], 0.09, Color.WHITE)
				var a0 := PI * 0.5 - half if s < 0.0 else PI * 0.5 + half
				loop.call(arc.call(hoop, 7.24, -a0 if s < 0.0 else a0, a0 if s < 0.0 else TAU - a0), 0.09, Color.WHITE)
			loop.call(arc.call(Vector2.ZERO, 1.8, 0.0, TAU), 0.09, Color.WHITE)
			disc.call(Vector2.ZERO, 1.7, ink)
			disc.call(Vector2.ZERO, 0.9, glow)
			add.call(Vector2(0, -L.y), Vector2(0, L.y), 0.09, Color.WHITE)
			loop.call([-L, Vector2(L.x, -L.y), L, Vector2(-L.x, L.y), -L], 0.12, Color.WHITE)
	_drawn[name] = out
	return out


# ---------------------------------------------------------------- 따로 서 있는 것들: 간판, 골대, 돛대, 아치, 조명탑

static var _extras := {}


## [이름, 칸(경기장 왼쪽 위에서), 자료]의 목록. 줄마다 차례가 되면 extra()가 그려요
static func extras(one: Dictionary) -> Array:
	var key := "%s:%s" % [one["name"], one["kind"]]
	if _extras.has(key):
		return _extras[key]
	var e := plan_of(one)
	var kind: String = one["kind"]
	var half: Vector2 = HALF[kind]
	var mid := _mid(e)
	var out: Array = []
	var spot := func(p: Vector2) -> Vector2: return mid + (Vector2(p.y, p.x) if e.get("turn", false) else p)
	# 큰 간판은 보는 사람 쪽으로 가장 나온 외벽에 걸려요
	var c := mid
	for i in range(5, 86, 5):
		var way := Vector2.from_angle(deg_to_rad(i))
		var p := mid + way * 12.0
		while _point(e, kind, p.x, p.y)[1].x < maxf(1.0, _deck(e, kind, _side(_local(e, p.x, p.y), half))) and p.distance_to(mid) < 130.0:
			p += way * 0.5
		if p.x + p.y > c.x + c.y:
			c = p
	c += Vector2(0.6, 0.6)
	out.append(["sign", c, {}])
	if kind == "kick":
		for s: float in [-1.0, 1.0]:
			out.append(["goal", spot.call(Vector2(s * 52.5, 0)), {"way": spot.call(Vector2(s, 0)) - mid}])
	elif kind == "rink":
		for s: float in [-1.0, 1.0]:
			out.append(["cage", spot.call(Vector2(s * 27.1, 0)), {"way": Vector2(s, 0)}])
	var o: Array = e["out"]
	var far := [Vector2(half.x + float(o[1]), half.y + float(o[2])), Vector2(-half.x - float(o[3]), half.y + float(o[2])), Vector2(half.x + float(o[1]), -half.y - float(o[0])), Vector2(-half.x - float(o[3]), -half.y - float(o[0]))]
	for id: String in e["more"]:
		match id:
			"masts", "lights":
				for i in 4:
					var k := 0.86 if e["form"] == "octo" and id == "masts" else 1.0
					out.append([id, spot.call(far[i] * k + far[i].sign() * (3.0 if id == "masts" else 2.0)), {"to": [spot.call(Vector2(far[i].x * 0.62, far[i].y * 0.8)), spot.call(Vector2(far[i].x * 0.86, far[i].y * 0.45)), spot.call(Vector2(far[i].x * 0.3, far[i].y * 0.82))]}])
			"arches":
				for s: float in [-1.0, 1.0]:      # 긴 면을 따라 지붕을 매단 큰 아치 둘
					out.append(["arch", spot.call(Vector2(half.x + 26.0, s * (half.y + 13.0))), {"from": spot.call(Vector2(-half.x - 26.0, s * (half.y + 13.0))), "s": s}])
			"spire":
				out.append(["spire", mid + Vector2(half.x + float(o[1]) + 4.0, half.y + float(o[2]) - 8.0), {}])
			"chimneys":
				for i in 3:
					out.append(["chimney", mid + Vector2(-26.0 + i * 13.0, half.x + 26.0), {"i": i}])
	_extras[key] = out
	return out


static func extra(v: IsoView, one: Dictionary, x: Array) -> void:
	var mode: int = v.venue_mode.get(one["at"], Vector2i.ZERO).x
	var o := Vector2(one["at"]) * 64.0
	var p: Vector2 = o + x[1]
	var at := v._iso_t(p.x, p.y)
	var t := team(one)
	var ink: Color = t[1]
	var glow: Color = t[2]
	var e := plan_of(one)
	var from := v._m.cols.size()
	var fade := 0.35 if mode == 1 else 1.0
	var pole := func(a: Vector2, z0: float, b: Vector2, z1: float, w: float, col: Color) -> void:
		v._m.line(v._iso_t(o.x + a.x, o.y + a.y) - Vector2(0, z0), v._iso_t(o.x + b.x, o.y + b.y) - Vector2(0, z1), Color(col, col.a * fade), w)
	match String(x[0]):
		"sign":
			if mode == 0:
				_sign(v, one, e, at, ink, glow)
		"goal", "cage":
			if mode == 0 and one["kind"] != "kick":
				return
			fade = 1.0
			var way: Vector2 = x[2]["way"]
			var wide := 3.66 if x[0] == "goal" else 0.92
			var tall := 46.0 if x[0] == "goal" else 23.0
			var deep := 2.0 if x[0] == "goal" else 1.0
			var side := Vector2(absf(way.y), absf(way.x))
			var a: Vector2 = x[1] - side * wide
			var b: Vector2 = x[1] + side * wide
			var net := Color(0.95, 0.95, 0.93, 0.34)
			var n := 9 if x[0] == "goal" else 5
			for i in n + 1:                  # 그물
				var c := a.lerp(b, float(i) / n)
				pole.call(c, tall, c + way * deep * 0.5, tall * 0.9, 1.0, net)
				pole.call(c + way * deep * 0.5, tall * 0.9, c + way * deep, 0.0, 1.0, net)
			for i in 6:
				var k := i / 5.0
				pole.call(a + way * deep * lerpf(1.0, 0.5, k), tall * 0.9 * k, b + way * deep * lerpf(1.0, 0.5, k), tall * 0.9 * k, 1.0, net)
				pole.call(a, tall * k, a + way * deep * lerpf(1.0, 0.5, k), tall * 0.9 * k, 1.0, net)
				pole.call(b, tall * k, b + way * deep * lerpf(1.0, 0.5, k), tall * 0.9 * k, 1.0, net)
			var post := Color("f6f6f2") if x[0] == "goal" else Color("c8303a")
			pole.call(a, 0.0, a, tall, 3.4, post)
			pole.call(b, 0.0, b, tall, 3.4, post)
			pole.call(a, tall, b, tall, 3.4, post)
		"masts":
			var foot: Vector2 = x[1]
			var top := 860.0
			var lean := (foot - _mid(e)).normalized() * 5.0
			for to: Vector2 in x[2]["to"]:
				pole.call(foot + lean, top - 10.0, to, 600.0, 4.0, Color("dfe3e4"))
			pole.call(foot + lean, top - 30.0, foot + lean * 2.4, 0.0, 5.0, Color("c8cdd0"))
			pole.call(foot, 0.0, foot + lean, top, 34.0, Color("8d979c"))
			pole.call(foot + Vector2(-0.1, 0.1), 0.0, foot + lean + Vector2(-0.1, 0.1), top, 12.0, Color("e8ecec"))
		"lights":
			var foot: Vector2 = x[1]
			var top := 700.0
			pole.call(foot, 0.0, foot, top, 22.0, Color("7f888c"))
			pole.call(foot + Vector2(-0.08, 0.08), 0.0, foot + Vector2(-0.08, 0.08), top, 7.0, Color("d8dcdc"))
			var head := v._iso_t(o.x + foot.x, o.y + foot.y) - Vector2(0, top)
			v._m.poly(PackedVector2Array([head + Vector2(-112, -150), head + Vector2(112, -150), head + Vector2(98, 30), head + Vector2(-98, 30)]), Color(Color("3a4146"), fade))
			var on := 1.0 + 2.4 * v._seen_night if v.world.mains else 0.8
			for r in 4:
				for i in 6:
					v._m.circle(head + Vector2(-86 + i * 34.4, -126 + r * 42), 13.0, Color(0.96 * on, 0.95 * on, 0.88 * on, fade))
		"arch":
			var a: Vector2 = x[2]["from"]
			var b: Vector2 = x[1]
			var was := Vector2.ZERO
			for i in 41:
				var k := i / 40.0
				var h := 1000.0 * (1.0 - pow(absf(k * 2.0 - 1.0), 2.2))
				var q := v._iso_t(o.x + lerpf(a.x, b.x, k), o.y + lerpf(a.y, b.y, k)) - Vector2(0, h)
				if i > 0:
					var up := Vector2(0, -62)              # 두 줄의 관을 엇갈린 살로 이은 아치
					v._m.line(was if i % 2 else was + up, q + up if i % 2 else q, Color(Color("b6bfc2"), fade), 6.0)
					v._m.line(was, q, Color(Color("c2cacd"), fade), 20.0)
					v._m.line(was + up, q + up, Color(Color("e6ebeb"), fade), 20.0)
					v._m.line(was + up + Vector2(0, -5), q + up + Vector2(0, -5), Color(Color("ffffff"), fade), 5.0)
				if i % 3 == 1 and h > 640.0:
					v._m.line(q, v._iso_t(o.x + lerpf(a.x, b.x, k), o.y + lerpf(a.y, b.y, k)) - Vector2(0, 612.0), Color(Color("e4e8e8"), 0.8 * fade), 4.0)
				was = q
		"spire":
			var col := Color("dbe3e6")
			for r in 14:
				var z0 := r * 62.0
				var w := lerpf(46.0, 20.0, r / 13.0)
				v._m.poly(PackedVector2Array([at + Vector2(-w, -z0 - 58), at + Vector2(0, -z0 - 58 + w * 0.5), at + Vector2(0, -z0 + w * 0.5), at + Vector2(-w, -z0)]), Color(col.darkened(0.12), fade))
				v._m.poly(PackedVector2Array([at + Vector2(0, -z0 - 58 + w * 0.5), at + Vector2(w, -z0 - 58), at + Vector2(w, -z0), at + Vector2(0, -z0 + w * 0.5)]), Color(col.darkened(0.34), fade))
				v._m.poly(PackedVector2Array([at + Vector2(-w * 0.8, -z0 - 48), at + Vector2(-w * 0.1, -z0 - 48 + w * 0.35), at + Vector2(-w * 0.1, -z0 - 12 + w * 0.35), at + Vector2(-w * 0.8, -z0 - 12)]), Color(ink.lerp(Color("7fb0c4"), 0.6), fade))
			v._m.poly(PackedVector2Array([at + Vector2(-20, -868), at + Vector2(0, -1010), at + Vector2(20, -868), at + Vector2(0, -858)]), Color(glow, fade))
		"chimney":
			var h: float = [560.0, 640.0, 520.0][x[2]["i"]]
			fade = 1.0
			for r in 16:
				var z0 := h * r / 16.0
				var w := lerpf(30.0, 21.0, r / 15.0)
				v._m.poly(PackedVector2Array([at + Vector2(-w, -z0 - h / 16.0), at + Vector2(0, -z0 - h / 16.0 + 8), at + Vector2(0, -z0 + 8), at + Vector2(-w, -z0)]), Color("8a4c36").darkened(0.05 * (r % 2)))
				v._m.poly(PackedVector2Array([at + Vector2(0, -z0 - h / 16.0 + 8), at + Vector2(w, -z0 - h / 16.0), at + Vector2(w, -z0), at + Vector2(0, -z0 + 8)]), Color("6a3828").darkened(0.05 * (r % 2)))
			v._m.poly(v._ellipse(at - Vector2(0, h), 24.0, 11.0), Color("2a1c18"))
	if not v._see_all() and x[0] not in ["goal", "cage"]:
		v._dim_from(from, 1.0 - 0.7 * v._dusk())


## 보는 사람을 똑바로 향한 큰 글씨 간판
static func _sign(v: IsoView, one: Dictionary, e: Dictionary, at: Vector2, ink: Color, glow: Color) -> void:
	board(v, "vn_%s_%d" % [one["kind"], Venue.TEAMS.keys().find(one["name"])], at, ink, glow, 210.0 if one["kind"] == "kick" else 230.0, e.get("corner", "fill") != "fill")


static func board(v: IsoView, word: String, at: Vector2, ink: Color, glow: Color, z: float, gap: bool) -> void:
	var big := Vector2(620, 100)
	var w := big.x * 0.5
	var rect := func(x0: float, x1: float, z0: float, z1: float, col: Color) -> void:
		v._m.poly(PackedVector2Array([at + Vector2(x0, -z1), at + Vector2(x1, -z1), at + Vector2(x1, -z0), at + Vector2(x0, -z0)]), col)
	if gap:                              # 트인 모서리에서는 기둥 위에 얹은 문이 돼요
		for x: float in [-w + 16.0, w - 16.0]:
			rect.call(x - 13.0, x + 13.0, 0.0, z, Color("8f989c"))
			rect.call(x + 3.0, x + 13.0, 0.0, z, Color("6d767a"))
	rect.call(-w - 7.0, w + 7.0, z - 6.0, z + big.y + 7.0, Color("e8eae6"))
	rect.call(-w, w, z, z + big.y, ink)
	rect.call(-w + 7.0, w - 7.0, z + 7.0, z + 9.0, glow)
	rect.call(-w + 7.0, w - 7.0, z + big.y - 9.0, z + big.y - 7.0, glow)
	if Art.has(word):
		var g := Art.at(word)
		var fit := minf((big.x - 50.0) / g[2].x, (big.y - 30.0) / g[2].y)
		v._m.sprite(g, at + Vector2(-g[2].x * fit * 0.5, -z - big.y * 0.5 - g[2].y * fit * 0.5) + g[3] * fit, glow.lightened(0.35), fit)


## 화면 아래로 벗어나 있어도 솟은 데가 보이는 자리들
static func talls(world: WorldMap, sec: Sector, one: Dictionary) -> Array:
	var form := shape(one, sec.key - one["at"])
	sec.venue = one
	sec.venue_mask = form["mask"]
	sec.busy_known = false
	var e := plan_of(one)
	var top := 760.0
	if one["kind"] != "kick":
		top = (float(e["high"]) + 40.0) * 1.2 + float(e["dome"][1]) + 40.0
	var out: Array = []
	var posts := {}
	for x: Array in extras(one):
		if x[0] in ["masts", "lights", "spire", "chimney", "arch"]:
			posts[Vector2i(x[1])] = 1080.0
			if x[0] == "arch":
				for k in 9:
					posts[Vector2i((x[2]["from"] as Vector2).lerp(x[1], k / 8.0))] = 1080.0
	for i in 16:
		var from := Vector2i((i % 4) * 16, (i / 4) * 16)
		var high := 0.0
		for y in range(from.y, from.y + 16, 3):
			for x in range(from.x, from.x + 16, 3):
				if form["mask"][y * 64 + x] > 0:
					high = top
		var r := Rect2i(Vector2i(sec.ox, sec.oy) + from, Vector2i(16, 16))
		var here := Rect2i((sec.key - Vector2i(one["at"])) * 64 + from, Vector2i(16, 16))
		for c: Vector2i in posts:
			if here.has_point(c):
				high = maxf(high, posts[c])
		if high > 0.0:
			out.append([r, world.iso_t(r.position.x, r.end.y).x, world.iso_t(r.end.x, r.position.y).x, world.iso_t(r.position.x, r.position.y).y, high])
	return out
