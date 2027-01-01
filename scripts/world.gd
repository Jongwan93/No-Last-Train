class_name WorldMap
extends Node2D
## 도시 지도. 타일 한 칸의 종류를 글자로 적어요.
##   .  거리 (지상에서 걸을 수 있음)
##   #  속이 찬 낮은 것 (컨테이너, 작은 창고)
##   H  속이 찬 높은 것 (굴뚝, 탱크)
##   F  울타리 (지상에서는 막힘, 넘을 수 있음)
##   w  건물 벽,  f  건물 안 바닥,  d  닫힌 문,  o  열린 문,  u  가구 (건물 안은 buildings.gd가 만들어요)
##   ^  올라가는 계단,  v  내려가는 계단 (floors.gd)
##   T  상인의 가판대 (생존자 거점. 울타리로 완전히 둘러싸여 있어서 넘어서 들어가요)
##   W  작업대,  G  발전기,  P  텃밭 (플레이어가 자기 안전 구역 안에 짓는 시설)
##   D  침상 (주민 한 명이 살 수 있어요)
##   S  가판대 (내 가게. 안전 구역의 경계에 놓아서 안쪽은 내가, 바깥쪽은 손님이 써요)
##   B  바리케이드 (플레이어가 설치. 울타리처럼 막고 넘을 수 있지만 좀비가 부술 수 있음)
##   ,  풀밭,  :  모래,  ~  물,  t  나무,  R  바위
## 지도는 아주 넓어요 (20480 × 16384칸). 한꺼번에 다 만들 수 없으니까,
## 플레이어 주변의 "구역"(64칸짜리, sector.gd)만 만들어 두고 멀어지면 치워요.
## 큰 그림(강, 바다, 도시, 도로)은 region.gd가 씨앗 숫자 하나로 정해요.
## 아래 LAYOUT은 자동 시험에서만 쓰는 작은 손그림 지도예요.

## 어딘가에서 소리가 났을 때 알려요. 좀비가 듣고, 화면에 파문이 그려져요.
signal noise(pos: Vector2, radius: float)
## 막힌 공간이 새로 생겨 안전 구역이 됐을 때
signal zone_formed
## 좀비가 바리케이드를 부쉈을 때
signal barricade_broken(cell: Vector2i)
## 덩치 좀비가 울타리를 부쉈을 때
signal fence_broken(cell: Vector2i)
## 내가 지은 벽이 무너졌을 때, 받쳐 줄 벽을 잃은 지붕이 내려앉았을 때 (carpentry.gd)
signal wall_broken(e: Vector3i)
signal roof_fell(cells: Array)
signal sentry_down(cell: Vector2i)                   # 앞마당 터렛이 쓰러졌어요 (sentry.gd)
signal rattled(cell: Vector2i)                       # 깡통 줄에 무엇이 걸렸어요 (snares.gd)
## 좀비가 문을 부쉈을 때
signal door_broken(cell: Vector2i)
## 무엇이 맞거나 두드려졌어요: 칸이나 내 벽의 변, 세기(1이면 좀비의 주먹). 그림만 흔들려요 (tremor.gd)
signal jolted(what: Variant, power: float)
## 문이 열리거나 닫혔어요
signal turned(door: Vector2i, open: bool)
## 좀비가 길을 막고 세워 둔 차를 망가뜨렸을 때
signal car_broken(cell: Vector2i)
## 주민이 들어오거나 나갔을 때
signal residents_changed
var taken := {}                    # 거점 사람들이 쓰는 이름 (bonds.gd). 새로 오는 사람은 다른 이름을 써요

var built := {}                    # 내가 세운 벽과 문과 울타리: Vector3i(칸, 쪽) → {"id", "hp", "plate"} (carpentry.gd)
var plots := {}                    # 땅에 그려 둔 설계도 (blueprint.gd)
var lofts := {}                    # 내 집 2층의 벽: 변 → carpentry.gd의 built와 같은 모양 (loft.gd)
var slabs := {}                    # 내가 깐 마루와 지붕과 계단: 칸 → {"floor", "roof", "stair"}
var built_rev := 0                 # 위의 둘이 바뀔 때마다 올라가요

var relief: Relief = null           # 높낮이가 있는 산 (relief.gd)

const TILE := 48          # 게임 규칙에서 쓰는 한 칸 크기 (화면 크기와는 별개)

# 화면에 그릴 때의 아이소메트릭 크기
const ISO_W := 64.0       # 한 칸 마름모의 가로
const ISO_H := 32.0       # 한 칸 마름모의 세로
const LOW_H := 72.0       # 1층짜리 건물의 높이
const FLOOR_H := 54.0     # 2층부터 한 층마다 더해지는 높이

const BARRICADE_HP := 100.0
const DOOR_HP := 110.0          # 문 내구도 (좀비가 두드려 부숴요)
const GROUND := ".,:fo"         # 지상에서 걸을 수 있는 칸: 포장길, 풀밭, 모래, 건물 안 바닥, 열린 문
const OPEN := ".,:"             # 그중 지붕 없는 맨땅 (짓거나 나타날 수 있는 곳)
const FENCE_HP := 120.0        # 울타리 내구도 (덩치 좀비만 부술 수 있어요)
const TRAP_USES := 3
const FOUL_FROM := 125          # 감염 위험(%)이 이만큼은 돼야 공기로도 옮아요
const FOUL := {"hospital": 0.6, "unimain": 0.5, "uniward": 0.8, "unicancer": 0.5, "unier": 0.9, "unibirth": 0.3, "factory": 0.2, "school": 0.18, "terminal": 0.4, "armory": 0.3, "department": 0.12}
const NAMES: Array[String] = ["민준", "서연", "도윤", "하은", "지호", "수아", "태양", "유나", "건우", "지안", "현우", "소희", "준서", "나래", "성민", "보라",
	"영숙", "재훈", "미경", "동현", "은정", "상우", "혜린", "기태", "정아", "용수", "가람", "선영", "태호", "윤슬", "경민", "주희"]
const TRAP_DAMAGE := 60.0
const WARD := 1000000000          # 요새의 안전 구역 번호
const HOME := WARD + 1            # 담으로 둘러싸인 큰 거점(교도소)의 안전 구역 번호
const ZONE_MAX_CELLS := 120   # 이보다 넓으면 안전 구역으로 안 쳐요
const MAP_SIZE := 96          # (자동 시험용 지도에서만) 시작 지점에서 먼 정도를 재는 기준
const RESUPPLY_CHANCE := 0.12     # 아침마다 멀리 있는 빈 상자가 다시 채워질 확률
const RESUPPLY_MIN_DIST := 800.0  # 플레이어에게서 이만큼 떨어진 상자만 채워져요
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const ZIP_MAX := 10           # 짚라인이 닿는 거리 (칸)
const KEEP := 3               # 플레이어 구역에서 이만큼(구역 수)보다 멀어진 구역은 치워요

const LAYOUT: Array[String] = [
	"........................................",
	"..####.###...###.....HHHH....####..###..",
	"..####.###...###.....HHHH....####..###..",
	"..####.......###.....HHHH....####.......",
	"........................................",
	"..###...FFFFF....###.........####..###..",
	"..###...F...F....###..###..........###..",
	"..###...F...F.........###...FFFFF..###..",
	"........FF.FF....###..###...F...F.......",
	"..#####..........###........F...F..HHH..",
	"..#####..###..........##....FF.FF..HHH..",
	"..#####..###...####...##...........HHH..",
	"...............####..........####.......",
	"..FFFFFF.......####...###....####..###..",
	"..FT...F..............###....####..###..",
	"..F....F...###..##....###...............",
	"..FFFFFF...###..##.........###....####..",
	"...........###.............###....####..",
	"........................................",
]

var test_map := false         # true면 자동 시험용 손그림 지도를 써요
var start_cell := Vector2i.ZERO   # 플레이어가 시작하는 칸
var start_town := ""              # 새 지도를 만들 때, 이 도시의 어느 집에서 시작해요 (비었으면 조용한 시작 마을)
var zombie_target := 12       # (자동 시험용 지도에서만) 평소 좀비 수
## 지도가 바뀌었을 때 (바리케이드 설치/해체, 불러오기). 미니맵이 다시 그려져요.
signal changed
## 구역 하나가 새로 만들어져 지도에 올라왔을 때 / 멀어져서 치워지기 직전에
signal sector_loaded(key: Vector2i)
signal sector_unloaded(key: Vector2i)

var seed := 0                 # 지도 씨앗. 같은 숫자면 같은 지도가 나와요 (0이면 새로 뽑아요)
var plan: Region              # 지도 전체의 큰 그림 (자동 시험용 지도에서는 없어요)
var width := 0
var height := 0
var low := 0                  # 가장 위쪽 칸. 땅속(지하철)은 y가 음수인 자리에 있어요 (subway.gd)
var deep := false             # 플레이어가 땅속에 있는지 (underground.gd가 정해요)
var aboard := false               # 트레일러 안인지 (rig.gd)
var berth := Vector2.INF          # 그 트레일러가 밖에서 서 있는 자리
var away: bool:                   # 바깥 하늘과 이어지지 않은 곳: 땅속이거나 트레일러 안
	get: return deep or aboard
var darkness := 0.0           # 0 = 낮, 1 = 밤 (day_cycle.gd가 갱신해요)
var fog := 0.0                # 0 = 맑음, 1 = 자욱함 (day_cycle.gd가 갱신해요)
var rain := 0.0               # 0 = 안 옴, 1 = 퍼부음. 겨울에는 눈이에요 (day_cycle.gd가 갱신해요)
var wind := 0.0               # 0 ~ 1 (day_cycle.gd가 갱신해요)
var din := 0.0                # 비와 천둥이 다른 소리를 덮는 정도 (weather.gd가 갱신해요)
var rush := 1.0               # 잠든 동안 시간이 흐르는 빠르기 (sleep.gd가 정해요. 좀비와 사람의 움직임은 그대로예요)
var growth := 0.0             # 풀에 덮인 정도 0 ~ 1 (era.gd)
var mains := false            # 도시의 전기가 들어오는지
var grid := {}                # 켜진 발전기의 칸 → 전기가 닿는 거리(칸) (base_sim.gd가 적어요)
var grid_rev := 0
var season := 0               # 0 봄, 1 여름, 2 가을, 3 겨울 (day_cycle.gd가 갱신해요)

# 계절별 효과 (봄, 여름, 가을, 겨울 순서)
const SEASON_ZOMBIE_SPEED: Array[float] = [1.0, 1.12, 1.0, 0.88]
const SEASON_REGEN: Array[float] = [1.0, 1.0, 1.0, 0.7]
const SEASON_RESUPPLY: Array[float] = [1.0, 1.0, 2.0, 1.0]
var view_level := 0  # 0 = 지상을 보는 중, 1 = 지붕을 보는 중

# 아래 표들에는 지금 올라와 있는 구역의 것만 들어 있어요.
var barricade_hp := {}        # 칸 → 남은 내구도
var fence_hp := {}            # 맞은 적 있는 울타리 칸 → 남은 내구도
## 뒤질 수 있는 상자. 열쇠는 Vector3i(x, y, 층), 값은 {"items": {이름: 개수}, "searched": bool}
var loot := {}
## 거점 시설. 칸 → {"type": "W"/"G"/"P", ...시설별 상태}
var facilities := {}
## 건물들. 건물 번호 → {"x", "y", "w", "h", "type", "roof"}
var buildings := {}
## 가구. 칸 → {"type", "rot", "items", "searched"}
var furniture := {}
var door_hp := {}             # 맞은 적 있는 문 칸 → 남은 내구도
var broken_doors := {}        # 부서져서 못 닫는 문 칸
var decor := {}               # 칸마다 벽지, 바닥, 양탄자, 벽에 건 것 (decor.gd)
var fits := {}                # 문에 단 것들: 빗장, 철문, 센서 (doors.gd)
## 바닥에 깔린 덫. 칸 → 남은 사용 횟수
var traps := {}
var tracks: Array[Array] = []      # 들짐승의 발자국 (woods.gd)
var dug := {}                      # 파낸 자리 → [몇 번, 언제] (masonry.gd)
var picked := {}                   # 숲에서 이미 딴 자리 → 딴 때
var fireside := false              # 내가 모닥불 곁에 있는지
var snares := {}                   # 설치한 함정 (snares.gd)
## 지금까지 본 상인의 칸들 (구역이 치워져도 남아요)
var trader_cells := {}
## 세워 둔 큰 탈것이 차지한 칸 → Vehicle. 지상에서 길을 막아요 (vehicle.gd의 update_parking이 관리해요)
var parked := {}
## 옥상 사이에 걸친 널빤지 다리. Vector3i(x, y, 층) → 방향 (Vector2i). 짚라인처럼 구역과 따로 저장해요
var bridges := {}
var parked_up := {}                # 고가 위에 세워 둔 차가 막은 칸 → 탈것
var floors := Floors.new(self)   # 건물의 위층과 계단
var ziplines: Array[Dictionary] = []   # 걸어 둔 짚라인: {"a", "la", "b", "lb"} = 양 끝 칸과 층 (개수가 적어서 구역과 따로 저장해요)
var player_zone := -1         # 플레이어가 지금 들어가 있는 안전 구역 번호

var _sectors := {}            # 구역 좌표 → Sector (지금 올라와 있는 구역)
## 다녀온 사이에 시간이 흐른, 아직 정산 안 한 구역 → 떠난 시각 (base_sim.gd가 정산하고 지워요)
var pending_left := {}
var flood := 0.0             # 길에 찬 물의 높이, 쌓인 눈의 깊이, 태풍과 눈보라가 치는 정도 (weather.gd, storms.gd)
var drift := 0.0
var gale := 0.0
var blizzard := 0.0
var _hills: FastNoiseLite = null
var spell := ""              # 오늘의 이상한 날씨 (weather.gd의 spell_of)
var heat := 1.0               # 폭염이면 더 커요. 목이 그만큼 빨리 말라요 (events.gd)
var now := 0.0                # 게임이 시작된 뒤 흐른 시간(초). day_cycle.gd가 갱신해요
var _snaps := {}              # 구역 좌표 → 기억해 둔 내용 (바뀐 채로 치워졌고 아직 파일에 안 적은 구역)
var _on_disk := {}            # 파일로 저장돼 있는 구역들 (user://world/x_y.json)
var _beds_far := {}           # 치워진 구역 → 거기 있는, 주민이 사는 침상 칸들
const SAVE_DIR := "user://world"
var _jobs := {}               # 구역 좌표 → 다른 스레드에서 만드는 중인 작업
var _want: Array[Vector2i] = []    # 다른 스레드에서 미리 만들 구역들 (차례를 기다리는 중)
var _far: Array[Vector2i] = []     # 멀어져서 치울 구역들 (한 프레임에 하나씩)
var _center := Vector2i(-9999, -9999)
var _twin := Vector2i(-9999, -9999)   # 계단 건너편의 구역 (underground.gd)
var _last_key := Vector2i(-9999, -9999)
var _last: Sector = null
var _next_bid := 0
var _under := {}              # 바리케이드나 시설을 놓은 칸의 원래 바닥 글자
var panes := {}               # 깨졌거나 막은 1층 창문 (panes.gd)
var _zone_of := {}            # 칸 → 안전 구역 번호
var _zones := {}              # 안전 구역 번호 → {"cells", "walls", "trader", "mine"}
var _next_zone := 0
var wards := {}                   # 사람이 사는 요새: 구역 → 담까지의 네모 (forts.gd). 그 안은 언제나 안전 구역으로 쳐요
var soft_wards := {}              # 좀비 떼가 몰려와서 담이 부서질 수 있는 요새
var smokeless := {}               # 기피제가 다 타 버린 요새 (forts.gd). 좀비가 담까지 다가와요
var homes := {}                   # 내가 차지한 큰 거점: 구역 → 담 안의 네모 (prison.gd)
var grilles := {}                 # 쇠창살 칸. 너머가 보이고 창과 총이 닿지만, 아무도 못 부숴요 (prison.gd)
var pens := {}                    # 감방 안의 칸 → 그 방의 문 칸
var _kept := {}                   # 구역 → 그 안에 걸친, 좀비가 못 다가오는 네모들 (kept_out)
var _zone_rev := 0            # 안전 구역이 생기거나 없어질 때마다 올라가요
var _spilled := false         # 방금 올린 구역 때문에 이웃 구역에 걸친 안전 구역이 생겼는지
var _settlements := {}        # 상인이 있는 안전 구역 번호들
var things_rev := 0           # 사람들이 남긴 것(Sector.things)이 바뀔 때마다 올라가요
var things_at := {}           # 구역 → 마지막으로 바뀐 때의 things_rev
var _tops_block := {}         # 옥상에서 길을 막는 것이 있는 칸
var _claimed := {}            # 내 바리케이드나 시설이 있는 안전 구역 번호들


class GenBox:
	var result: Sector


func _ready() -> void:
	if test_map:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var s := Sector.from_layout(LAYOUT, rng)
		width = s.w
		height = s.h
		_install(s)
	else:
		new_world(seed if seed != 0 else (randi() % 2000000000) + 1)


## 씨앗으로 새 지도를 시작해요. 시작 구역부터 만들어서 시작 칸을 알아내요.
func new_world(p_seed: int) -> void:
	_reset()
	seed = p_seed
	plan = Region.new(seed)
	relief = plan.relief
	width = Region.TW
	height = Region.TH
	low = -Subway.DEEP * 64
	if start_town != "" and _start_in(start_town):
		focus(center_of(start_cell))
		return
	var s := _ensure(plan.start_key)
	start_cell = s.start_cell if s.start_cell.x >= 0 else plan.start_cell
	plan.start_cell = start_cell
	focus(center_of(start_cell))


## 고른 도시의 아무 주거 건물 하나를 시작 자리로 정해요. 얼마나 위험한지도 여기서부터 재요
func _start_in(name: String) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var was := plan.start_cell
	var tries := 0
	plan.spare(name)
	for key in plan.home_keys(name, rng):
		tries += 1
		if tries > 24:
			break
		plan.start_cell = key * Region.S + Vector2i(32, 32)
		start_cell = plan.start_cell
		_ensure(key)
		var at := _home_in(key, rng)
		if at.x >= 0 and _way_out(at):
			start_cell = at
			plan.start_cell = at
			return true
	plan.start_cell = was
	return false


## 이 구역의 주거 건물 하나에서 눈을 뜰 칸: 되도록 문이 다 닫힌 집의 침대 곁. 좀비가 숨어 있는 집은 빼요
func _home_in(key: Vector2i, rng: RandomNumberGenerator) -> Vector2i:
	var bad := {}
	for f: Array in foes_of(key):
		bad[building_at(Vector2i(int(f[0]), int(f[1])))] = true
	var best := Vector2i(-1, -1)
	var least := INF
	for id: int in buildings:
		var b: Dictionary = buildings[id]
		if not b["type"] in Buildings.HOMES or bad.has(id) or sector_key(Vector2i(int(b["x"]), int(b["y"]))) != key:
			continue
		var luck := rng.randf() * 4.0
		for y in range(int(b["y"]), int(b["y"]) + int(b["h"])):
			for x in range(int(b["x"]), int(b["x"]) + int(b["w"])):
				var c := Vector2i(x, y)
				if tile_at(c) != "f" or not walkable(c, 0) or building_at(c) != id or is_settlement(c):
					continue
				var cost := luck + rng.randf() + (0.0 if by_bed(c) else 20.0) + (0.0 if zone_of(c) >= 0 else 8.0)
				if cost < least:
					least = cost
					best = c
	return best


## 이 칸에서 문과 방을 지나 바깥 땅까지 나갈 수 있는지
func _way_out(from: Vector2i) -> bool:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var i := 0
	while i < queue.size() and i < 4000:
		var c := queue[i]
		i += 1
		if building_at(c) < 0 and is_open(c):
			return true
		for d: Vector2i in DIRS:
			var q := c + d
			if not seen.has(q) and (door_beside(c, d).x >= 0 or not barred(c, d) and walkable(q, 0)):
				seen[q] = true
				queue.append(q)
	return false


func by_bed(cell: Vector2i, sofa := false) -> bool:
	for dir: Vector2i in DIRS:
		if barred(cell, dir):
			continue
		var type := String(furniture.get(cell + dir, {}).get("type", ""))
		if type.contains("bed") or sofa and Sleep.BEDS.has(type):
			return true
	return false


## 시작 자리에서 가장 가까운 길바닥. 뒤를 이을 사람이 남의 방 안에서 나타나지 않게
func street_by_start() -> Vector2i:
	if building_at(start_cell) < 0:
		return start_cell
	for r in range(1, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := start_cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and is_open(c) and building_at(c) < 0 and zone_of(c) < 0:
					return c
	return start_cell


func _reset() -> void:
	_wait_jobs()
	built_rev += 1
	for d: Dictionary in [built, slabs, snares, barricade_hp, fence_hp, loot, facilities, buildings, furniture, door_hp, broken_doors, fits, decor, traps,
			pending_left, parked, trader_cells, _sectors, _snaps, _on_disk, _beds_far, _under, _zone_of, _zones, _settlements, _claimed, _tops_block, wards, soft_wards, smokeless, _kept, homes, grilles, pens, panes]:
		d.clear()
	things_rev += 1
	things_at.clear()
	ziplines.clear()
	bridges.clear()
	parked_up.clear()
	floors.reset()
	_forget_paths()
	_want.clear()
	_far.clear()
	_twin = Vector2i(-9999, -9999)
	deep = false
	_center = Vector2i(-9999, -9999)
	_last_key = Vector2i(-9999, -9999)
	_last = null


func _exit_tree() -> void:
	_wait_jobs()


func _wait_jobs() -> void:
	for key: Vector2i in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[key]["id"])
	_jobs.clear()


# ---------------------------------------------------------------- 구역 올리고 치우기

func sector_key(cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x >> 6, cell.y >> 6)


## 이 구역에 처음부터 서 있던 탈것들
func sector_vehicles(key: Vector2i) -> Array:
	return _sectors[key].vehicles if _sectors.has(key) else []


func is_loaded(key: Vector2i) -> bool:
	return _sectors.has(key)


func loaded_keys() -> Array:
	return _sectors.keys()


## 플레이어가 있는 곳을 알려 주면, 그 주변 구역을 준비하고 먼 구역을 치워요. 매 프레임 불러도 돼요.
## 바로 옆 구역(3×3)은 그 자리에서 만들고, 한 겹 더 바깥은 다른 스레드에서 미리 만들어 둬요.
func focus(pos: Vector2) -> void:
	if plan == null:
		return
	var k := sector_key(cell_of(pos))
	if k == _center:
		return
	_center = k
	relief = LabRelief.new(k, plan.labs[Lab.slot_of(k)]["theme"]) if Lab.is_gate(k) and Lab.slot_of(k) < plan.labs.size() else plan.relief      # 계단통의 깊이는 거기 있는 동안만
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			_ensure(k + Vector2i(dx, dy))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			_request(k + Vector2i(dx, dy))
	_clear_far()


func _clear_far() -> void:
	_far.clear()
	for key: Vector2i in _sectors:
		if not _near(key):
			_far.append(key)


## 계단 건너편(땅 위나 땅속)의 구역도 미리 만들어 두고 치우지 않아요. 없으면 (-9999, -9999)
func twin(key: Vector2i) -> void:
	if key == _twin:
		return
	_twin = key
	if key.x > -9999:
		for d: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			_request(key + d)
	_clear_far()


func _process(_delta: float) -> void:
	# 구역을 올리거나 치우는 일은 한 프레임에 하나씩만 해서 화면이 끊기지 않게 해요.
	if not _far.is_empty():
		_evict(_far.pop_back())
		return
	for key: Vector2i in _jobs:
		var job: Dictionary = _jobs[key]
		if WorkerThreadPool.is_task_completed(job["id"]):
			WorkerThreadPool.wait_for_task_completion(job["id"])
			_jobs.erase(key)
			if not _sectors.has(key) and _near(key):
				_arrive(job["box"].result)
			return
	# 미리 만들 구역은 한 번에 하나씩만 만들어요 (여러 개를 한꺼번에 돌리면 게임이 버벅여요).
	while _jobs.is_empty() and not _want.is_empty():
		var key: Vector2i = _want.pop_front()
		if _sectors.has(key) or not _near(key):
			continue
		var box := GenBox.new()
		var p := plan
		var snap: Dictionary = _snaps.get(key, {})
		var path := _snap_path(key) if _on_disk.has(key) else ""
		var id := WorkerThreadPool.add_task(func() -> void: box.result = _cook(p, key, snap, path))
		_jobs[key] = {"id": id, "box": box}


func _near(key: Vector2i) -> bool:
	return maxi(absi(key.x - _center.x), absi(key.y - _center.y)) <= KEEP or maxi(absi(key.x - _twin.x), absi(key.y - _twin.y)) <= 1


## 이 구역이 지금 꼭 필요해요: 없으면 그 자리에서 만들어 올려요.
func _ensure(key: Vector2i) -> Sector:
	if not plan.can_make(key):
		return null
	if _sectors.has(key):
		return _sectors[key]
	var s: Sector
	if _jobs.has(key):
		WorkerThreadPool.wait_for_task_completion(_jobs[key]["id"])
		s = _jobs[key]["box"].result
		_jobs.erase(key)
	else:
		s = _cook(plan, key, _snaps.get(key, {}), _snap_path(key) if _on_disk.has(key) else "")
	_arrive(s)
	return s


## 이 구역이 곧 필요할 거예요: 다른 스레드에서 만들기 시작해요.
func _request(key: Vector2i) -> void:
	if not plan.can_make(key) or _sectors.has(key) or _jobs.has(key):
		return
	if not _want.has(key):
		_want.append(key)


func _snap_path(key: Vector2i) -> String:
	return "%s/%d_%d.json" % [SAVE_DIR, key.x, key.y]


## 구역 하나를 준비해요: 기억해 둔 내용(snap)이 있으면 그것, 아니면 파일(path)에서. 둘 다 없거나 깨졌으면 새로 만들어요.
## 다른 스레드에서도 돌아가니까, 여기서는 world의 변수를 건드리면 안 돼요.
static func _cook(p_plan: Region, key: Vector2i, snap: Dictionary, path: String) -> Sector:
	var s: Sector = null
	if not snap.is_empty():
		s = Sector.from_snapshot(key, snap)
	elif path != "":
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(d) == TYPE_DICTIONARY and d.has("rows"):
				s = Sector.from_snapshot(key, d)
	if s != null and p_plan != null and p_plan.sites.get(key, "") in ["hovel", "refuge"] and s.buildings.is_empty() or s != null and p_plan != null and (Crossing.stale(s, p_plan.sites.get(key, "")) or Lab.stale(s, key)):
		s = null                             # 연구소가 생기기 전에 저장한 빈 들판이에요
	if s == null:
		s = Sector.generate(p_plan, key)
	Subway.open_ways(s, p_plan)
	Sewer.open_lids(s, p_plan)
	if p_plan != null and p_plan.ways.has(key):
		s.deck = Highway.heights(p_plan, key)
		s.span = Highway.pieces(p_plan, key)
	if s.built:
		s.find_zones()
	return s


## 준비된 구역을 지도에 올려요. 다시 올라온 구역의 옛 기록은 지워요 (남겨 두면 저장할 때 새 기록을 덮어써요).
func _arrive(s: Sector) -> void:
	if _snaps.has(s.key):
		s.stale = true   # 파일에는 아직 안 적힌 내용이에요
		_snaps.erase(s.key)
	elif not s.dirty:
		_on_disk.erase(s.key)   # 파일이 깨져서 새로 만들었어요
	_install(s)


## 내가 지은 것이 있는 구역인지. 시설과 덫, 바리케이드는 수시로 바뀌니까 늘 새로 적어야 해요.
func _has_builds(s: Sector) -> bool:
	for d: Dictionary in [facilities, barricade_hp, traps, slabs, snares]:
		for c: Vector2i in d:
			if s.has(c):
				return true
	for e: Vector3i in built:
		if s.has(Vector2i(e.x, e.y)):
			return true
	for k: Vector4i in plots:
		if s.has(Vector2i(k.x, k.y)):
			return true
	for e: Vector3i in lofts:
		if s.has(Vector2i(e.x, e.y)):
			return true
	return false


## 바뀐 구역만 파일로 적어요. 저장할 때마다 부르는데, 지난번 저장 뒤로 바뀐 것만 쓰니까 금방 끝나요.
func flush() -> int:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var count := 0
	for key: Vector2i in _sectors:
		var s: Sector = _sectors[key]
		if s.dirty and (s.stale or not _on_disk.has(key) or _has_builds(s)):
			_write_snap(key, _snapshot(s))
			s.stale = false
			count += 1
	for key: Vector2i in _snaps:
		_write_snap(key, _snaps[key])
		count += 1
	_snaps.clear()
	return count


func _write_snap(key: Vector2i, snap: Dictionary) -> void:
	var f := FileAccess.open(_snap_path(key), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(snap))
		f.close()
		_on_disk[key] = true


## 저장해 둔 구역 파일을 전부 지워요 (새 게임을 시작할 때).
static func wipe_files() -> void:
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return
	for name in dir.get_files():
		dir.remove(name)


func _install(s: Sector) -> void:
	_forget_paths()
	_sectors[s.key] = s
	_beds_far.erase(s.key)
	_last_key = Vector2i(-9999, -9999)
	_stitch(s)
	s.bid_base = _next_bid
	_next_bid += s.buildings.size()
	for i in s.buildings.size():
		buildings[s.bid_base + i] = s.buildings[i]
	furniture.merge(s.furniture, true)
	loot.merge(s.loot, true)
	things_moved(Vector2i(s.ox, s.oy))
	for c: Vector2i in s.tops:
		if Traces.THINGS[s.tops[c]["id"]].get("solid", false):
			_tops_block[c] = true
	for c in s.traders:
		trader_cells[c] = true
	if not s.traders.is_empty():
		_keep_rects()
	var beds := false
	var own: Dictionary = s.extra.get("own", {})
	if not own.is_empty():
		Carpentry.arrive(self, s, own)
	if not s.extra.is_empty():
		facilities.merge(s.extra["facilities"], true)
		traps.merge(s.extra["traps"], true)
		barricade_hp.merge(s.extra["bhp"], true)
		_under.merge(s.extra["under"], true)
		broken_doors.merge(s.extra["broken"], true)
		fits.merge(s.extra.get("fits", {}), true)
		decor.merge(s.extra.get("decor", {}), true)
		if s.extra["left"] >= 0.0 and not (s.extra["facilities"].is_empty() and s.extra["bhp"].is_empty()):
			pending_left[s.key] = s.extra["left"]
		for c: Vector2i in s.extra["facilities"]:
			if s.extra["facilities"][c]["type"] == "D":
				beds = true
			elif s.extra["facilities"][c]["type"] == "M":
				s.roof[(c.y & 63) * 64 + (c.x & 63)] = 1
		s.extra = {}
	if s.built:
		_zone_pass(s)   # 건물도 울타리도 없는 들판에는 안전 구역이 있을 수 없어요
		_refresh_claims()
	if not own.is_empty():
		Carpentry.settle(self, own)
		_refresh_claims()
	sector_loaded.emit(s.key)
	if _spilled:
		_spilled = false
		changed.emit()
	if beds:
		residents_changed.emit()


## 구역 끝에 선 얇은 벽을 이웃 구역의 맞은편 칸에도 적어요
func _stitch(s: Sector) -> void:
	for k in 4:
		var from := Vector2i(s.ox + (s.w - 1 if k == 3 else 0), s.oy + (s.h - 1 if k == 1 else 0))
		for i in s.h if k > 1 else s.w:
			var c := from + (Vector2i(0, i) if k > 1 else Vector2i(i, 0))
			if edge_of(c) & 1 << k or edge_of(c + DIRS[k]) & 1 << (k ^ 1):
				bar(c, k, true)


func _evict(key: Vector2i) -> void:
	_leaving = key
	sector_unloaded.emit(key)
	_leaving = NOWHERE
	var s: Sector = _sectors[key]
	if s.dirty:
		# 파일에 적어 둔 것과 달라졌을 때만 기억해 둬요. 같으면 나중에 파일에서 다시 읽으면 돼요.
		if s.stale or not _on_disk.has(key) or _has_builds(s):
			_snaps[key] = _snapshot(s)
		var far_beds: Array = []
		for c: Vector2i in facilities:
			if s.has(c) and facilities[c]["type"] == "D" and facilities[c]["resident"] != "":
				far_beds.append(c)
		if far_beds.is_empty():
			_beds_far.erase(key)
		else:
			_beds_far[key] = far_beds
	for c: Vector2i in s.furniture:
		furniture.erase(c)
	for k: Vector3i in s.loot:
		loot.erase(k)
	things_rev += 1
	things_at.erase(key)
	for c: Vector2i in s.tops:
		_tops_block.erase(c)
	for i in s.buildings.size():
		buildings.erase(s.bid_base + i)
	var beds := false
	for e: Vector3i in built.keys():
		if s.has(Vector2i(e.x, e.y)):
			built.erase(e)
			built_rev += 1
	for e: Vector3i in lofts.keys():
		if s.has(Vector2i(e.x, e.y)):
			lofts.erase(e)
	for c: Vector2i in slabs:
		if s.has(c):
			Loft.loosen(self, c)
	for k: Vector4i in plots.keys():
		if s.has(Vector2i(k.x, k.y)):
			plots.erase(k)
	for d: Dictionary in [facilities, slabs, snares, traps, barricade_hp, fence_hp, door_hp, broken_doors, fits, decor, _under]:
		for c: Vector2i in d.keys():
			if s.has(c):
				if is_same(d, facilities) and d[c]["type"] == "D":
					beds = true
				d.erase(c)
	for id: int in _zones.keys():
		if s.has(_zones[id]["cells"][0]):
			_drop_zone(id)
	_sectors.erase(key)
	_forget_paths()
	pending_left.erase(key)
	_last_key = Vector2i(-9999, -9999)
	if beds:
		residents_changed.emit()


func _sector_at(cell: Vector2i) -> Sector:
	var k := Vector2i(cell.x >> 6, cell.y >> 6)
	if k != _last_key:
		_last_key = k
		_last = _sectors.get(k)
	return _last


## 이 칸이 있는 구역이 바뀌었다고 표시해요. 표시된 구역은 치워질 때 통째로 기억해요.
func touch(cell: Vector2i) -> void:
	var s := _sector_at(cell)
	if s != null:
		s.dirty = true
		s.stale = true


## 시작 지점에서 얼마나 멀고 위험한지. 0 = 시작 마을, 1 = 아주 먼 곳이나 큰 도시의 도심.
## 높을수록 높은 건물과 좀비가 많고 보급품이 좋아요.
func tier_of(cell: Vector2i) -> float:
	if plan == null:
		return clampf(Vector2(cell - start_cell).length() / (MAP_SIZE * 0.5), 0.0, 1.0)
	return plan.tier_at(cell)


## 지금 있는 곳의 이름 ("애쉬포드 · 주택가", "야외")
func place_name(pos: Vector2) -> String:
	if plan == null:
		return ""
	return plan.place_name(sector_key(cell_of(pos)))


func tile_at(cell: Vector2i) -> String:
	# 지도 밖은 넘을 수 없는 높은 벽으로 취급해요. 아직 안 만들어진 구역은 빈칸(" ")이에요.
	if not inside(cell):
		return "H"
	var s := _sector_at(cell)
	if s == null:
		return " "
	return s.tiles[(cell.y & 63) * 64 + (cell.x & 63)]


func set_tile(cell: Vector2i, t: String) -> void:
	var s := _sector_at(cell)
	if s != null:
		var i := (cell.y & 63) * 64 + (cell.x & 63)
		if Sector.tall(s.tiles[i]) != Sector.tall(t):
			s.busy_known = false
		s.tiles[i] = t
		if s.edge[i] > 15:
			bar(cell, Sector.leaf_of(s.edge[i]), t == "d")
		_forget_paths()
		s.dirty = true
		s.stale = true


## 칸 둘레의 얇은 벽 (sector.gd의 edge)
func edge_of(cell: Vector2i) -> int:
	var s := _sector_at(cell)
	return s.edge[(cell.y & 63) * 64 + (cell.x & 63)] if s != null else 0


## 이 칸을 덮은 지붕의 높이를 바꿔요 (내가 지은 지붕과 망루만)
func set_roof(cell: Vector2i, n: int) -> void:
	var s := _sector_at(cell)
	if s != null:
		s.roof[(cell.y & 63) * 64 + (cell.x & 63)] = n
		s.busy_known = false
		touch(cell)


func bar(cell: Vector2i, k: int, on: bool) -> void:
	for side in 2:
		var c: Vector2i = cell if side == 0 else cell + DIRS[k]
		var s := _sector_at(c)
		if s != null:
			var i := (c.y & 63) * 64 + (c.x & 63)
			var bit := 1 << (k if side == 0 else k ^ 1)
			s.edge[i] = s.edge[i] | bit if on else s.edge[i] & ~bit


## 이 칸에서 옆 칸(dir)으로 가는 길이 얇은 벽이나 닫힌 문짝에 막혀 있는지
func barred(cell: Vector2i, dir: Vector2i) -> bool:
	return edge_of(cell) & 1 << DIRS.find(dir) != 0


## 이 칸과 옆 칸(dir) 사이에 달린 문의 칸. 열려 있어도 돼요. 없으면 (-1, -1)
func door_on(cell: Vector2i, dir: Vector2i) -> Vector2i:
	var k := DIRS.find(dir)
	if edge_of(cell) & 16 << k and "do".contains(tile_at(cell)):
		return cell
	if edge_of(cell + dir) & 16 << (k ^ 1) and "do".contains(tile_at(cell + dir)):
		return cell + dir
	return Vector2i(-1, -1)


## 이 칸에서 문을 열거나 두드릴 수 있는 옆의 문. 문짝이 바로 옆에 없으면, 벽을 안 거치고 닿는 문 칸도 쳐요
func door_beside(cell: Vector2i, dir: Vector2i) -> Vector2i:
	var on := door_on(cell, dir)
	if on.x >= 0:
		return on
	return cell + dir if "do".contains(tile_at(cell + dir)) and not barred(cell, dir) else Vector2i(-1, -1)


## 문짝이 지나갈 자리에 이 사람의 몸이 걸치는지
func in_doorway(cell: Vector2i, pos: Vector2, radius: float) -> bool:
	var k := Sector.leaf_of(edge_of(cell))
	if k < 0:
		return cell_of(pos) == cell
	var off := pos - center_of(cell) - Vector2(DIRS[k]) * TILE * 0.5
	if DIRS[k].x != 0:
		off = Vector2(off.y, off.x)
	return absf(off.y) < radius + 1.0 and absf(off.x) < TILE * 0.5 + radius


## 이웃한 두 칸 사이가 얇은 벽에 막히지 않았는지. 비스듬히 붙은 칸이면 어느 쪽으로든 돌아갈 수 있으면 돼요
func joined(a: Vector2i, b: Vector2i) -> bool:
	var d := b - a
	if d.x == 0 or d.y == 0:
		return d == Vector2i.ZERO or not barred(a, d.sign())
	var h := Vector2i(signi(d.x), 0)
	var v := Vector2i(0, signi(d.y))
	return not barred(a, h) and not barred(a + h, v) or not barred(a, v) and not barred(a + v, h)


## 이 자리에 선 몸이 얇은 벽에 걸치지 않는지
func _clear_of_walls(pos: Vector2, radius: float) -> bool:
	var c := cell_of(pos)
	var lo := cell_of(pos - Vector2(radius, radius))
	var hi := cell_of(pos + Vector2(radius, radius))
	if lo == hi:
		return true
	# 몸이 걸친 칸들 사이에 벽이 하나라도 있으면 안 돼요
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var m := edge_of(Vector2i(x, y))
			if m & 8 and x < hi.x or m & 2 and y < hi.y:
				return false
	return true


func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


func center_of(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func is_sidewalk(x: int, y: int) -> bool:
	var s := _sector_at(Vector2i(x, y))
	return s != null and s.paving[(y & 63) * 64 + (x & 63)] == Sector.WALK


## 바닥에 칠해진 것 (Sector.ASPHALT, WALK, YELLOW_Y...)
## 구역을 지나는 물길의 모양 (canals.gd). 없으면 빈 배열
var _canals := {}

func canal_at(key: Vector2i) -> PackedByteArray:
	if not _canals.has(key):
		_canals[key] = PackedByteArray() if plan == null or test_map else Canals.mask(plan, key)
	return _canals[key]


func paving_at(x: int, y: int) -> int:
	var s := _sector_at(Vector2i(x, y))
	return s.paving[(y & 63) * 64 + (x & 63)] if s != null else 0


# ---------------------------------------------------------------- 층과 건물

func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y < height and (cell.y >= 0 or cell.y < -Subway.GAP * 64 and cell.y >= low or cell.y < 0 and (deep or Lab.slot_at(cell) >= 0))


func _inside(cell: Vector2i) -> bool:
	return inside(cell)


## 지붕 없는 맨땅(포장길, 풀밭, 모래)인지
func is_open(cell: Vector2i) -> bool:
	return OPEN.contains(tile_at(cell)) and inside(cell) and not parked.has(cell)


## 이 칸에 선 건물의 층수. 0 = 건물 없음(바깥)
func roof_of(cell: Vector2i) -> int:
	if not inside(cell):
		return 3   # 지도 밖은 넘을 수 없는 높은 벽
	var s := _sector_at(cell)
	if s == null:
		return 0
	return s.roof[(cell.y & 63) * 64 + (cell.x & 63)]


## 이 칸이 속한 건물 번호. 건물이 아니면 -1
func building_at(cell: Vector2i) -> int:
	if not inside(cell):
		return -1
	var s := _sector_at(cell)
	if s == null:
		return -1
	var b := s.bid[(cell.y & 63) * 64 + (cell.x & 63)]
	return s.bid_base + b - 1 if b > 0 else -1


## 건물 안(지붕 아래의 바닥이나 문)인지
func is_indoor(cell: Vector2i) -> bool:
	if not slabs.is_empty() and slabs.has(cell):
		return slabs[cell].has("roof")
	return (roof_of(cell) > 0 or cell.y < 0) and "fodu^v".contains(tile_at(cell)) and inside(cell)


## 같은 덩어리로 그릴 칸끼리 같은 값이 나와요 (그리기용). 0 = 건물 아님
func block_key(cell: Vector2i) -> int:
	if not inside(cell):
		return 0
	var s := _sector_at(cell)
	if s == null:
		return 0
	var i := (cell.y & 63) * 64 + (cell.x & 63)
	if s.roof[i] == 0:
		return 0
	var b := s.bid[i]
	return (s.bid_base + b if b > 0 else 0) * 64 + s.roof[i]


## 밖이나 위에서 봤을 때 이 칸에 서면 몇 층인지.
## 건물이 있으면 그 층수(= 옥상 번호), 없으면 걸을 수 있는 땅은 0, 못 서는 곳은 -1
func surface_of(cell: Vector2i) -> int:
	var roof := roof_of(cell)
	if roof > 0:
		return roof
	return 0 if GROUND.contains(tile_at(cell)) and not parked.has(cell) else -1


## 이 칸에서 그 방향으로 뻗은 짚라인. {"to", "level", "len", "line"} 또는 빈 Dictionary
func zipline_from(cell: Vector2i, dir: Vector2i) -> Dictionary:
	for z in ziplines:
		for end: Array in [["a", "b", "lb"], ["b", "a", "la"]]:
			var gap: Vector2i = z[end[1]] - z[end[0]]
			if z[end[0]] == cell and gap.sign() == dir:
				return {"to": z[end[1]], "level": z[end[2]], "len": absi(gap.x) + absi(gap.y), "line": z}
	return {}


## 지붕 끝에서 그 방향으로 짚라인을 걸 수 있는 자리. 같은 높이의 지붕이 먼저고, 없으면 가장 가까운 낮은 지붕이에요.
func zipline_spot(cell: Vector2i, dir: Vector2i, level: int) -> Dictionary:
	if surface_of(cell) != level or surface_of(cell + dir) == level:
		return {}
	var low := {}
	for i in range(1, ZIP_MAX + 1):
		var at := cell + dir * i
		var s := surface_of(at)
		if s > level or not inside(at):
			break   # 더 높은 건물이 막고 있어요
		if s == level:
			return {"to": at, "level": level}
		if s > 0 and i > 1 and low.is_empty():
			low = {"to": at, "level": s}
	return low


## 층 번호 → 화면에서의 높이 (낮은 건물 높이를 1로 쳤을 때)
func lift_of(level: int) -> float:
	return height_of(level) / LOW_H


## n층짜리 건물의 높이 (화면 픽셀). 옥상과 위층 바닥의 높이이기도 해요.
static func height_of(n: int) -> float:
	return 0.0 if n <= 0 else LOW_H + (n - 1) * FLOOR_H


## 그 층에서 이 칸을 걸을 수 있는지. 0 = 맨땅과 건물 안 바닥, 1부터 = 그 층수짜리 건물의 옥상과 거기 걸친 다리
func walkable(cell: Vector2i, level: int) -> bool:
	if level == 0:
		var t := tile_at(cell)
		return (GROUND.contains(t) or t == "d" and edge_of(cell) > 15) and inside(cell) and not parked.has(cell)
	return inside(cell) and (roof_of(cell) == level and not _tops_block.has(cell) or bridges.has(Vector3i(cell.x, cell.y, level)) or level == 1 and deck_at(cell) > Highway.LIP and not parked_up.has(cell))


## 이 칸의 고속도로 높이 (highway.gd). 0 = 길이 아님
func deck_at(cell: Vector2i) -> int:
	var s := _sector_at(cell)
	return 0 if s == null or s.deck.is_empty() else s.deck[(cell.y & 63) * 64 + (cell.x & 63)]


func deck_of(key: Vector2i) -> PackedByteArray:
	return _sectors[key].deck if _sectors.has(key) else PackedByteArray()


## 옥상 끝에서 그 방향으로 널빤지를 걸칠 칸들. 건너편에 같은 높이의 옥상이 없거나 너무 멀면 빈 목록
func bridge_spot(cell: Vector2i, dir: Vector2i, level: int, reach: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if level <= 0 or not walkable(cell, level) or walkable(cell + dir, level):
		return out
	for i in range(1, reach + 2):
		var at := cell + dir * i
		if walkable(at, level):
			return out
		if roof_of(at) > level or not inside(at):
			break
		out.append(at)
	out.clear()
	return out


func place_bridge(cells: Array[Vector2i], dir: Vector2i, level: int) -> void:
	for c in cells:
		bridges[Vector3i(c.x, c.y, level)] = dir
	_forget_paths()


## 앞에 놓인 다리 하나를 통째로 걷어요. 걷은 칸 수를 돌려줘요.
func remove_bridge(cell: Vector2i, dir: Vector2i, level: int) -> int:
	var n := 0
	var at := Vector3i(cell.x + dir.x, cell.y + dir.y, level)
	while bridges.has(at) and absi(bridges[at].x) == absi(dir.x):
		bridges.erase(at)
		at += Vector3i(dir.x, dir.y, 0)
		n += 1
	if n > 0:
		_forget_paths()
	return n


## to 쪽으로 몸을 부드럽게 틀면서 갈 방향 (걷는 이마다 지난 방향을 기억해요). 다 와 가면 곧장 가요
static func steer(who: Node2D, to: Vector2, delta: float) -> Vector2:
	var want := to.normalized()
	var had: Vector2 = who.get_meta("way", want)
	var way := want
	if to.length() >= 20.0 and had != Vector2.ZERO:
		# 각도로 돌아요. 정반대로 돌아설 때도 멈칫하지 않아요
		var turn := had.angle_to(want)
		way = had.rotated(signf(turn) * minf(absf(turn), maxf(absf(turn) * (1.0 - exp((-8.0 if who is Zombie else -11.0) * delta)), (2.6 if who is Zombie else 4.0) * delta)))
	who.set_meta("way", way)
	return way


func can_stand(pos: Vector2, radius: float, level: int) -> bool:
	# 원의 네 귀퉁이가 전부 걸을 수 있는 칸 위에 있어야 해요.
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := cell_of(pos + off * radius)
		if not walkable(c, level) and (level != 0 or not beside(c, pos, radius)):
			return false
	return _clear_of_walls(pos, radius) if level == 0 else level != 1 or Loft.clear(self, pos, radius)


# 칸을 다 차지하지 않는 것들의 굵기(반지름). 나무는 줄기만 막고, 그 옆으로는 지나갈 수 있어요
const SLIM := {"t": 8.0, "k": 7.0, "l": 5.0, "x": 16.0}
const WEAVE := "tkl"              # 그중 길찾기가 옆으로 비켜 지나가는 것
const SNUG := 20.0                # 양옆이 이보다 가까우면 몸을 돌려야 지나가요


## 나무나 가로등이 선 칸에서, 이 자리의 몸이 줄기에 안 닿는지
func beside(cell: Vector2i, pos: Vector2, radius: float) -> bool:
	var thick: float = SLIM.get(tile_at(cell), 0.0)
	return thick > 0.0 and not parked.has(cell) and inside(cell) and pos.distance_to(center_of(cell)) >= thick + radius - 0.05


## 가려는 걸음이 줄기에 닿으면 옆으로 둘러 가는 걸음으로 바꿔요
func skirt(pos: Vector2, step: Vector2, radius: float) -> Vector2:
	var to := pos + step
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := cell_of(to + off * radius)
		var thick: float = SLIM.get(tile_at(c), 0.0)
		if thick <= 0.0:
			continue
		var mid := center_of(c)
		var gap := thick + radius
		if to.distance_to(mid) >= gap:
			continue
		var out := (pos - mid).normalized() if pos.distance_squared_to(mid) > 1.0 else Vector2(step.y, -step.x).normalized()
		var side := Vector2(-out.y, out.x)
		if side.dot(step) < 0.0:
			side = -side
		return mid + (out * gap + side * step.length()).normalized() * gap - pos
	return step


## 한 걸음 옮긴 자리. 줄기는 둘러 가고, 벽에 비스듬히 닿으면 미끄러져요
func tread(pos: Vector2, step: Vector2, radius: float, level: int) -> Vector2:
	if level == 0:
		step = skirt(pos, step, radius)
	if can_stand(pos + step, radius, level):
		return pos + step
	if can_stand(pos + Vector2(step.x, 0), radius, level):
		pos.x += step.x
	if can_stand(pos + Vector2(0, step.y), radius, level):
		pos.y += step.y
	return pos


## 나무와 나무, 차와 차 사이처럼 몸을 옆으로 돌려야 하는 좁은 틈인지
func pinched(pos: Vector2) -> bool:
	var here := cell_of(pos)
	var near := false
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := here + Vector2i(x, y)
			near = near or parked.has(c) or SLIM.has(tile_at(c))
	if not near:
		return false
	var shut := 0
	for k in 8:
		if _touches(here, pos, Vector2.from_angle(k * PI / 4.0) * SNUG):
			shut |= 1 << k
	for k in 4:
		if shut & 1 << k and shut & 1 << k + 4:
			return true
	return false


func _touches(here: Vector2i, pos: Vector2, arm: Vector2) -> bool:
	var at := pos + arm
	var c := cell_of(at)
	if not joined(here, c):
		return true
	var v: Variant = parked.get(c, parked.get(cell_of(at + arm * 0.5)))
	if v != null and is_instance_valid(v):
		return v.gap_to(at) < float(Vehicle.KINDS[v.kind]["wide"]) * TILE * 0.5
	var thick: float = SLIM.get(tile_at(c), 0.0)
	return at.distance_to(center_of(c)) < thick if thick > 0.0 else not walkable(c, 0)


## 길찾기가 지나갈 수 있는 칸인지. 나무가 선 칸도 둘레가 트여 있으면 줄기 옆으로 지나가요
func _threads(cell: Vector2i, level: int) -> bool:
	if walkable(cell, level):
		return true
	if level != 0 or not WEAVE.contains(tile_at(cell)) or parked.has(cell) or not inside(cell):
		return false
	var free := 0
	for dir in DIRS:
		var nb := cell + dir
		if (walkable(nb, 0) or WEAVE.contains(tile_at(nb)) and not parked.has(nb)) and not barred(cell, dir):
			free += 1
	return free >= 3


## 길찾기로 이 칸에 들어설 때 밟을 자리. 나무가 선 칸이면 줄기 옆이에요
func _foothold(cell: Vector2i, from_pos: Vector2, after: Vector2i, level: int) -> Vector2:
	var mid := center_of(cell)
	if level != 0 or walkable(cell, 0):
		return mid
	var best := mid
	var least := INF
	for dir in DIRS:
		var p := mid + Vector2(dir) * 23.0
		if not can_stand(p, 10.0, 0):
			continue
		var far := from_pos.distance_to(p) + p.distance_to(center_of(after))
		for leg: Vector2 in [from_pos, center_of(after)]:
			if Geometry2D.get_closest_point_to_segment(mid, leg, p).distance_to(mid) < 18.0:
				far += 60.0
		if far < least:
			least = far
			best = p
	return best


func set_view_level(level: int) -> void:
	view_level = level


## 칸 단위 좌표를 화면 좌표로 바꿔요.
func iso_t(tx: float, ty: float) -> Vector2:
	return Vector2((tx - ty) * ISO_W * 0.5, (tx + ty) * ISO_H * 0.5 - (relief.at(tx, ty) if relief != null else 0.0))


## 화면 좌표를 게임 좌표(픽셀)로 되돌려요. 마우스가 가리키는 바닥 위치를 알아낼 때 써요.
func from_iso(screen: Vector2) -> Vector2:
	if relief != null:
		var c := flat_from_iso(screen) / TILE
		if relief.rect.grow(120).has_point(Vector2i(c)):
			screen.y += relief.under(screen)
	return flat_from_iso(screen)


## 땅이 온통 평평하다고 칠 때의 자리
func flat_from_iso(screen: Vector2) -> Vector2:
	var a := screen.x / (ISO_W * 0.5)
	var b := screen.y / (ISO_H * 0.5)
	return Vector2((a + b) * 0.5, (b - a) * 0.5) * TILE


## 게임 좌표(픽셀)를 화면 좌표로 바꿔요.
func iso(pos: Vector2) -> Vector2:
	return iso_t(pos.x / TILE, pos.y / TILE)


## 사람(약탈자)이 지나갈 수 있는 칸인지. 거리는 물론이고 울타리, 바리케이드, 가판대도 넘어서 지나가요.
func passable_over(cell: Vector2i) -> bool:
	var t := tile_at(cell)
	return ".,:FBSJfod".contains(t) and inside(cell) and not (t == "J" and Traces.THINGS.get(thing_at(thing_root(cell)).get("id", ""), {}).has("sheer"))


func can_pass_over(pos: Vector2, radius: float) -> bool:
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not passable_over(cell_of(pos + off * radius)):
			return false
	return _clear_of_walls(pos, radius)


## next_step과 같지만 울타리를 넘어갈 수 있는 사람용이에요.
func next_step_over(from_pos: Vector2, target_pos: Vector2) -> Vector2:
	var start := cell_of(from_pos)
	var goal := cell_of(target_pos)
	if not passable_over(start) or start == goal:
		return target_pos
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	var best := start
	var best_d := Vector2(start - goal).length_squared()
	var head := 0
	while head < queue.size() and head < 2500:
		var c := queue[head]
		head += 1
		if c == goal:
			best = c
			break
		var d := Vector2(c - goal).length_squared()
		if d < best_d:
			best_d = d
			best = c
		for dir in DIRS:
			var nb := c + dir
			if not came.has(nb) and passable_over(nb) and not barred(c, dir):
				came[nb] = c
				queue.append(nb)
	if best == start:
		return center_of(start)
	var step := best
	while came[step] != start:
		step = came[step]
	if step == goal:
		return target_pos
	return center_of(step)


func make_noise(pos: Vector2, radius: float) -> void:
	if aboard and berth != Vector2.INF:
		pos = berth                  # 트레일러 안의 소리는 밖에서 작게 들려요
		radius *= 0.5
	noise.emit(pos, radius * muffle(radius))


## 빗소리와 천둥에 묻히고 남는 정도. 발소리는 잘 묻히고, 총소리처럼 큰 소리는 덜 묻혀요.
func muffle(radius: float) -> float:
	return 1.0 - din * clampf(1.0 - (radius - 200.0) / 700.0, 0.3, 1.0)


## 이 자리의 공기가 나쁜지: 병원과 실험실 같은 건물 가운데 몇 곳은 병균이 떠다녀요 (감염 위험을 높게 잡았을 때만)
func foul_at(pos: Vector2) -> bool:
	if Difficulty.infect_pct < FOUL_FROM or test_map:
		return false
	var b := building_at(cell_of(pos))
	if b < 0 or not buildings.has(b) or not is_indoor(cell_of(pos)):
		return false
	return foul(buildings[b])


func foul(b: Dictionary) -> bool:
	var odds: float = FOUL.get(b["type"], 0.0)
	return odds > 0.0 and (absi(hash([seed, b["x"], b["y"], "foul"])) % 1000) / 1000.0 < odds


## 땅의 높낮이 (0 = 제일 낮은 길, 1 = 언덕). 그림으로는 안 보이고, 물이 차면 드러나요
func rise_at(cell: Vector2i) -> float:
	if _hills == null:
		_hills = FastNoiseLite.new()
		_hills.seed = seed
		_hills.frequency = 1.0 / 90.0
		_hills.fractal_octaves = 3
	var v := smoothstep(-0.42, 0.42, _hills.get_noise_2d(cell.x, cell.y))
	return 0.1 + 0.85 * v + (0.0 if tile_at(cell) == "." else 0.045)


## 이 자리의 물 깊이 (0 ~ 1. 1이면 가슴까지). 집 안과 땅속에는 안 차요. roofed = 지붕 밑도 셈하는지
func depth_at(pos: Vector2, roofed := false) -> float:
	if not slabs.is_empty() and not deep and Moat.wet(self, cell_of(pos)):
		return Moat.DEPTH
	if flood <= 0.0 or deep or pos.y < 0.0:
		return 0.0
	var c := cell_of(pos)
	if not roofed and roof_of(c) > 0:
		return 0.0
	return clampf((flood * 0.62 - rise_at(c)) / 0.42, 0.0, 1.0)


## 물이나 눈 때문에 걸음이 얼마나 느려지는지 (1 = 그대로)
func mire(pos: Vector2) -> float:
	if not slabs.is_empty() and not deep and Moat.wet(self, cell_of(pos)):
		return Moat.MIRE
	if flood > 0.0:
		return 1.0 - 0.6 * depth_at(pos)
	if drift > 0.0 and not deep and roof_of(cell_of(pos)) <= 0:
		return 1.0 - 0.4 * drift
	return 1.0


## 내리는 것이 비가 아니라 눈인지
func snowing() -> bool:
	return season == 3


## 두 지점 사이에 건물이 시야를 가리는지 확인해요. 울타리는 시야를 안 가려요.
func sight_clear(a: Vector2, b: Vector2, over := false) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / 12.0))
	var last := cell_of(a)
	for i in range(1, steps + 1):
		var c := cell_of(a.lerp(b, float(i) / steps))
		if c == last:
			continue
		if not joined(last, c) and (built.is_empty() or not Carpentry.over(self, last, c, false)):
			return false
		last = c
		if i == steps:
			break
		var t := tile_at(c)
		if "#Hwd".contains(t) and not grilles.has(c) and not (t == "d" and edge_of(c) > 15) or t == "J" and not over and hides(c):
			return false
	return true


## 사람 키보다 높은 더미나 방벽이라 너머가 안 보이는 칸인지
func hides(cell: Vector2i) -> bool:
	var s := _sector_at(cell)
	return s != null and Traces.hides(s.things, cell)


## 두 지점 사이에 아무 장애물도 없는지 확인해요 (울타리 너머로는 못 때리게).
func reach_clear(a: Vector2, b: Vector2, level: int = 0) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / 6.0))
	var from := cell_of(a)
	var to := cell_of(b)
	var last := from
	for i in range(1, steps + 1):
		var c := cell_of(a.lerp(b, float(i) / steps))
		if level == 0 and c != last:
			if not joined(last, c) and (built.is_empty() or not Carpentry.over(self, last, c, true)):
				return false
			last = c
		elif level == 1 and c != last:
			if not lofts.is_empty() and Loft.stop(self, center_of(last), center_of(c), false) < 1.0:
				return false
			last = c
		# 서 있는 칸은 계단이라도 트여 있어요.
		if c != from and c != to and not walkable(c, level) and not (level == 0 and grilles.has(c)):
			return false
	return true


## from_pos에서 target_pos로 가려면 다음에 어디로 걸어야 하는지 알려줘요. level = 걷는 층 (0 거리, 1 낮은 지붕)
## 목표에 갈 수 없으면(지붕 위, 막힌 울타리 안) 갈 수 있는 곳 중 가장 가까운 칸으로 안내해요.
func next_step(from_pos: Vector2, target_pos: Vector2, level: int = 0) -> Vector2:
	var start := cell_of(from_pos)
	var goal := cell_of(target_pos)
	if start == goal or not _threads(start, level):
		return target_pos
	var way := _search(start, goal, level)
	if way[0] == start:
		return center_of(start)
	if way[1] == goal:
		return target_pos
	return _foothold(way[1], from_pos, way[2], level)


## start에서 갈 수 있는 곳 중 goal에 가장 가까운 칸과, 그리로 가는 첫 칸과 그다음 칸
func _search(start: Vector2i, goal: Vector2i, level: int, through := false) -> Array[Vector2i]:
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	var best := start
	var best_d := Vector2(start - goal).length_squared()
	var head := 0
	while head < queue.size() and head < 2000:
		var c := queue[head]
		head += 1
		if c == goal:
			best = c
			break
		var d := Vector2(c - goal).length_squared()
		if d < best_d:
			best_d = d
			best = c
		var shut := edge_of(c) if level == 0 else (Loft.bits(self, c) if level == 1 else 0)
		for k in 4:
			var nb := c + DIRS[k]
			if (shut & 1 << k == 0 or through and Panes.open(self, c, k)) and not came.has(nb) and (_threads(nb, level) or nb == goal and WEAVE.contains(tile_at(nb))):
				came[nb] = c
				queue.append(nb)

	_spent += head
	var step := best
	var after := best
	while came[step] != start:
		after = step
		step = came[step]
	return [best, step, after]


## 여럿이 같은 곳으로 갈 때 같이 쓰는 길 지도. 목표에서부터 거꾸로 번져 나가면서, 칸마다 목표 쪽 옆 칸을 적어요.
class Flow:
	var goal := Vector2i.ZERO
	var level := 0
	var through := false          # 깨진 창으로도 넘는 좀비들의 지도인지
	var came := {}
	var queue: Array[Vector2i] = []
	var head := 0
	var gap := -1.0               # 0 이상이면 "진짜 목표에 가장 가까운 칸"으로 가는 지도이고, 이 값은 그 칸과 목표의 거리(제곱)
	var aim := Vector2i.ZERO      # 진짜 목표

	func _init(p_goal: Vector2i, p_level: int) -> void:
		goal = p_goal
		aim = p_goal
		level = p_level
		came[goal] = goal
		queue.append(goal)


const FLOW_MAX := 6000            # 길 지도 하나가 번지는 칸 수의 한도
const PATH_BUDGET := 1000         # 한 프레임에 길찾기로 살펴보는 칸 수. 넘으면 다음 프레임으로 미뤄요
const LATER := Vector2.INF        # "아직 몰라요. 가던 대로 가다가 곧 다시 물어보세요"
var _flows: Array[Flow] = []      # 요즘 쓴 길 지도들 (새것이 뒤)
var _spent := 0                   # 이번 프레임에 길찾기로 살펴본 칸 수
var _spent_at := -1


## 지나갈 수 있는 칸이 달라졌으니 길 지도를 버려요.
func _forget_paths() -> void:
	_flows.clear()


func _path_left() -> bool:
	var f := Engine.get_process_frames()
	if f != _spent_at:
		_spent_at = f
		_spent = 0
	return _spent < PATH_BUDGET


## next_step과 같은데, 좀비 떼처럼 여럿이 같은 곳으로 갈 때 써요 (shared). 길 지도를 같이 써서 훨씬 빨라요.
## 이번 프레임에 길찾기를 너무 많이 했으면 LATER를 돌려줘요.
func crowd_step(from_pos: Vector2, target_pos: Vector2, level: int, shared: bool, through := false) -> Vector2:
	through = through and level == 0 and not panes.is_empty()
	var start := cell_of(from_pos)
	var goal := cell_of(target_pos)
	if start == goal or not _threads(start, level):
		return target_pos
	if not shared:
		return next_step(from_pos, target_pos, level) if _path_left() else LATER
	var main: Flow = null
	for f in _flows:
		if f.level == level and f.goal == goal and f.gap < 0.0 and f.through == through:
			main = f
	if main == null:
		main = _add_flow(Flow.new(goal, level))
		main.through = through
	if _spread(main, start):
		var step: Vector2i = main.came[start]
		return target_pos if step == goal else _foothold(step, from_pos, main.came[step], level)
	if main.head < main.queue.size() and main.head < FLOW_MAX:
		# 아직 여기까지 안 번졌어요. 목표가 조금 전에 있던 곳으로 가는 길이라도 알면 그리로 가요.
		for i in range(_flows.size() - 1, -1, -1):
			var f := _flows[i]
			if f.gap < 0.0 and f.level == level and f.through == through and f.came.has(start) and f.goal != start \
					and maxi(absi(f.goal.x - goal.x), absi(f.goal.y - goal.y)) <= 4:
				return _foothold(f.came[start], from_pos, f.came[f.came[start]], level)
		return LATER
	# 목표까지 갈 길이 없어요: 갈 수 있는 곳 중 목표에 가장 가까운 칸으로 가요.
	for f in _flows:
		if f.gap >= 0.0 and f.aim == goal and f.level == level and f.through == through and _spread(f, start):
			if Vector2(start - goal).length_squared() <= f.gap:
				return center_of(start)
			return _foothold(f.came[start], from_pos, f.came[f.came[start]], level)
	if not _path_left():
		return LATER
	var way := _search(start, goal, level, through)
	var side := Flow.new(way[0], level)
	side.through = through
	side.aim = goal
	side.gap = Vector2(way[0] - goal).length_squared()
	_add_flow(side)
	return _foothold(way[1], from_pos, way[2], level)


func _add_flow(f: Flow) -> Flow:
	_flows.append(f)
	if _flows.size() > 12:
		_flows.pop_front()
	return f


## 길 지도를 start에 닿을 때까지 더 번지게 해요. 닿았으면 true
func _spread(f: Flow, start: Vector2i) -> bool:
	if f.came.has(start):
		return true
	if not _path_left():
		return false
	var was := f.head
	var skirt := f.level == 0 and not _kept.is_empty() and not kept_out(f.goal)      # 사람들이 사는 곳은 돌아서 가요
	if walkable(f.goal, f.level) or f.level == 0 and WEAVE.contains(tile_at(f.goal)):
		while f.head < f.queue.size() and f.head < FLOW_MAX and _spent + f.head - was < PATH_BUDGET:
			var c := f.queue[f.head]
			f.head += 1
			var shut := edge_of(c) if f.level == 0 else (Loft.bits(self, c) if f.level == 1 else 0)
			for k in 4:
				var nb := c + DIRS[k]
				if (shut & 1 << k == 0 or f.through and Panes.open(self, c, k)) and not f.came.has(nb) and _threads(nb, f.level) and not (skirt and kept_out(nb)):
					f.came[nb] = c
					f.queue.append(nb)
			if f.came.has(start):
				break
	else:
		f.head = f.queue.size()
	_spent += f.head - was
	return f.came.has(start)


# ---------------------------------------------------------------- 바리케이드와 시설

func place_barricade(cell: Vector2i) -> bool:
	var t := tile_at(cell)
	if not walkable(cell, 0) or t == "d":
		return false
	_under[cell] = "f" if t == "o" else t
	set_tile(cell, "B")
	barricade_hp[cell] = BARRICADE_HP
	var made := _rezone(cell)
	changed.emit()
	if made:
		zone_formed.emit()
	return true


## 큰 탈것이 이 칸들에 세워졌어요. 새 안전 구역이 생겼으면 true
func park(v: Vehicle, cells: Array[Vector2i]) -> bool:
	_forget_paths()
	var made := false
	var rev := _zone_rev
	# 버려진 차는 수백 대예요. 옆으로 돌아갈 수 있는 자리면 갇힌 곳이 생길 수 없으니 따져 보지 않아요.
	var tight: Array[Vector2i] = []
	for c in cells:
		parked[c] = v
		if v.used or _pinches(c):
			tight.append(c)
	for c in tight:
		made = _rezone(c) or made
	# 그 자리에 서 있던 사람과 좀비는 끼지 않게 옆으로 비켜나요.
	var far := pow(v.reach_of() + TILE * 2.0, 2.0)
	for group in ["player", "zombies", "residents", "customers"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if n.position.distance_squared_to(v.position) > far:
				continue
			if (n is Player and (n.vehicle != null or n.is_busy())) or ((n is Player or n is Zombie) and n.level != 0):
				continue
			for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				if parked.get(cell_of(n.position + off * 12.0)) == v:
					n.position = _free_spot(n.position)
					break
	if _zone_rev != rev:
		changed.emit()   # 땅 색은 안전 구역이 달라졌을 때만 바뀌어요
	return made


## 이 칸이 막히면 둘레의 길이 둘로 나뉘는지, 또는 안전 구역에 닿아 있는지
func _pinches(cell: Vector2i) -> bool:
	if floors.has(cell) or _zone_of.has(cell):
		return true
	var parts := 0
	var side := false            # 지금 이어지고 있는 길이 이 칸과 맞닿았는지
	var first := false           # 첫 칸에서 시작한 길은 마지막 칸과 이어져요
	var open := false
	for i in 8:
		var c := cell + RING[i]
		if _zone_of.has(c):
			return true
		open = walkable(c, 0)
		if open:
			side = side or i % 2 == 0
			first = first or i == 0
		if side and not open:
			parts += 1
		if not open:
			side = false
	if side and not first:
		parts += 1
	return parts > 1


const RING: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## 탈것이 떠났거나 망가져서 더는 막지 않아요.
func unpark(v: Vehicle, cells: Array[Vector2i]) -> void:
	var gone: Array[Vector2i] = []
	for c in cells:
		if parked.get(c) == v:
			parked.erase(c)
			_forget_paths()
			gone.append(c)
	var rev := _zone_rev
	for c in gone:
		if _leaving == NOWHERE or _stays(c):
			_rezone(c)
	if _zone_rev != rev:
		changed.emit()


const NOWHERE := Vector2i(-9999, -9999)
var _leaving := NOWHERE           # 지금 치우는 중인 구역

## 치우는 구역의 차가 빠질 때, 남아 있을 안전 구역을 건드리는 칸인지. 같이 사라질 땅은 다시 따져 볼 필요가 없어요
func _stays(cell: Vector2i) -> bool:
	if sector_key(cell) != _leaving:
		return true
	for d: Vector2i in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if _zone_of.has(cell + d) and sector_key(_zones[_zone_of[cell + d]]["cells"][0]) != _leaving:
			return true
	return false


## 가장 가까운, 지상에서 설 수 있는 칸의 가운데
func _free_spot(pos: Vector2) -> Vector2:
	var here := cell_of(pos)
	var best := pos
	var best_d := INF
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := here + Vector2i(dx, dy)
			var d := center_of(c).distance_squared_to(pos)
			if d < best_d and walkable(c, 0):
				best_d = d
				best = center_of(c)
	return best


## 좀비가 두드려 뚫을 수 있는 칸인지: 바리케이드, 닫힌 문, 길을 막은 차
func can_bash(cell: Vector2i) -> bool:
	return "Bd".contains(tile_at(cell)) or (parked.has(cell) and not parked[cell].broken())


func remove_barricade(cell: Vector2i) -> bool:
	if tile_at(cell) != "B":
		return false
	set_tile(cell, _under.get(cell, "."))
	_under.erase(cell)
	barricade_hp.erase(cell)
	snares.erase(cell)                 # 모래주머니 같은 것이면 함께 (snares.gd)
	_rezone(cell)
	changed.emit()
	return true


## 바리케이드에 피해를 줘요. 부서지면 true를 돌려줘요.
func damage_barricade(cell: Vector2i, amount: float) -> bool:
	if tile_at(cell) != "B":
		return false
	barricade_hp[cell] -= amount
	touch(cell)
	if barricade_hp[cell] > 0.0:
		return false
	remove_barricade(cell)
	barricade_broken.emit(cell)
	return true


## 이 칸에 전기가 들어오는지: 도시의 전기가 살아 있거나, 켜진 발전기가 가까이 있거나 (power.gd)
func power_at(cell: Vector2i) -> bool:
	return mains or not grid.is_empty() and (Power.reaches(self, cell) or Cellar.deep(cell) and Power.reaches(self, Cellar.above(cell)))


## 자기 안전 구역 안의 빈 칸에 시설을 지어요.
func place_facility(cell: Vector2i, type: String) -> bool:
	var t := tile_at(cell)
	if not walkable(cell, 0) or t == "o" or t == "d":
		return false
	_under[cell] = t
	set_tile(cell, type)
	match type:
		"W": facilities[cell] = {"type": "W", "progress": 0.0, "powered": false, "make": "part"}
		"G": facilities[cell] = {"type": "G", "on": false, "timer": 0.0, "gas": 0.0, "wear": 1.0, "rot": 0}
		"L": facilities[cell] = {"type": "L"}
		"A": facilities[cell] = {"type": "A", "powered": false, "cool": 0.0, "aim": 0.8}
		"S": facilities[cell] = {"type": "S", "stock": {}, "wear": {}, "till": 0, "price": 1}
		"D": facilities[cell] = {"type": "D", "resident": "", "role": 0, "hungry": false}
		"K": facilities[cell] = {"type": "K", "feed": 0.0}
		_:
			if Homestead.BLANK.has(type):
				facilities[cell] = Homestead.BLANK[type].duplicate(true)
				if type in ["V", "P"]:
					facilities[cell]["at"] = maxf(1.0, now)
				elif type == "M":
					set_roof(cell, 1)
	_rezone(cell)
	changed.emit()
	return true


func remove_facility(cell: Vector2i) -> bool:
	if not facilities.has(cell):
		return false
	var was_bed: bool = facilities[cell]["type"] == "D"
	if facilities[cell]["type"] == "M":
		set_roof(cell, 0)
	set_tile(cell, _under.get(cell, "."))
	_under.erase(cell)
	facilities.erase(cell)
	_rezone(cell)
	changed.emit()
	if was_bed:
		residents_changed.emit()
	return true


## 이 칸에 사람들이 남긴 것. 없으면 빈 Dictionary
func ash_near(cell: Vector2i) -> float:
	return plan.ash_near(cell) if plan != null and Era.traced() else 0.0


func thing_at(cell: Vector2i) -> Dictionary:
	var s := _sector_at(cell)
	return s.things.get(cell, {}) if s != null else {}


## 이 칸의 옥상에 남긴 것
func top_at(cell: Vector2i) -> Dictionary:
	var s := _sector_at(cell)
	return s.tops.get(cell, {}) if s != null else {}


## 두 칸짜리의 나머지 칸이면 본체가 있는 칸을 돌려줘요.
func thing_root(cell: Vector2i) -> Vector2i:
	var t := thing_at(cell)
	return Vector2i(int(t["of"][0]), int(t["of"][1])) if t.has("of") else cell


## 남긴 것을 치워요. 길을 막던 자리는 원래 바닥으로 돌아가요. 있던 것을 돌려줘요.
func take_thing(cell: Vector2i) -> Dictionary:
	var root := thing_root(cell)
	var was := thing_at(root)
	if was.is_empty():
		return {}
	var around: Array[Vector2i] = [root]
	var size := Traces.span(was["id"], int(was.get("rot", 0)))
	for y in size.y:
		for x in size.x:
			if x + y > 0:
				around.append(root - Vector2i(x, y))
	for c in around:
		var t := thing_at(c)
		if t.is_empty():
			continue
		_sector_at(c).things.erase(c)
		touch(c)
		things_moved(c)
		if tile_at(c) == "J":
			set_tile(c, t.get("under", "."))
			_rezone(c)
	changed.emit()
	return was


## 이 칸에 남아 있던 것이 달라졌다고 알려요
func things_moved(cell: Vector2i) -> void:
	things_rev += 1
	things_at[sector_key(cell)] = things_rev
	var s: Sector = _sectors.get(sector_key(cell))
	if s != null:
		s.busy_known = false


## 하나를 새로 놓아요. 놓았으면 true
func put_thing(cell: Vector2i, one: Dictionary) -> bool:
	var s := _sector_at(cell)
	if s == null or s.things.has(cell) or not walkable(cell, 0) or tile_at(cell) == "d":
		return false
	if Traces.THINGS[one["id"]].get("solid", false):
		one["under"] = tile_at(cell)
		set_tile(cell, "J")
		_rezone(cell)
	s.things[cell] = one
	touch(cell)
	things_moved(cell)
	changed.emit()
	return true


func things_on(cell: Vector2i) -> bool:
	return not thing_at(cell).is_empty()


## 지도에 표시할 내 자리. 트레일러 안에 있으면 그 트레일러가 서 있는 데예요
func on_map(pos: Vector2) -> Vector2:
	return berth if aboard and berth != Vector2.INF else pos


## 지금 지하 연구소에 있는지. 거기는 불이 환해요
func in_lab() -> bool:
	return deep and Lab.slot_of(_center) >= 0


## 가구를 들어내요 (movers.gd). 있던 가구를 돌려줘요
func take_furniture(cell: Vector2i) -> Dictionary:
	var s := _sector_at(cell)
	if s == null or not furniture.has(cell) or tile_at(cell) != "u":
		return {}
	var f: Dictionary = furniture[cell].duplicate(true)
	furniture.erase(cell)
	s.furniture.erase(cell)
	set_tile(cell, _under.get(cell, "f"))
	_under.erase(cell)
	_rezone(cell)
	changed.emit()
	return f


## 가구를 놓아요. f = {"type", "rot", "searched", "items"}
func set_furniture(cell: Vector2i, f: Dictionary) -> void:
	var s := _sector_at(cell)
	_under[cell] = tile_at(cell)
	set_tile(cell, "u")
	furniture[cell] = f
	s.furniture[cell] = f
	_rezone(cell)
	changed.emit()


## 이 구역에 처음부터 있던 좀비들
func foes_of(key: Vector2i) -> Array:
	return _sectors[key].foes if _sectors.has(key) else []


## 주민이 없는 내 거점의 침상 하나. 없으면 (-1, -1). 버려진 마을의 침상은 둘레를 막기 전까지는 안 쳐요.
func free_bed() -> Vector2i:
	for cell: Vector2i in facilities:
		var f: Dictionary = facilities[cell]
		if f["type"] == "D" and f["resident"] == "" and by_zone(cell):
			return cell
	return Vector2i(-1, -1)


## 주민이 사는 침상들
func occupied_beds() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in facilities:
		var f: Dictionary = facilities[cell]
		if f["type"] == "D" and f["resident"] != "":
			out.append(cell)
	return out


## 지도에서 치워진(먼) 구역에 있는, 주민이 사는 침상들
func remote_beds() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for key: Vector2i in _beds_far:
		for c: Vector2i in _beds_far[key]:
			out.append(c)
	return out


## 내 거점이거나 생존자 거점인 안전 구역인지 (문만 닫힌 빈 건물은 아니에요)
func is_base(cell: Vector2i) -> bool:
	var z := zone_of(cell)
	return z >= 0 and (_claimed.has(z) or _settlements.has(z))


## 이 칸 바로 옆이 안전 구역인지 (시설은 안전 구역의 칸으로 안 쳐서, 옆을 봐야 해요)
func by_zone(cell: Vector2i) -> bool:
	for dir in DIRS:
		if _zone_of.has(cell + dir) or not homes.is_empty() and zone_of(cell + dir) == HOME:
			return true
	return false


## 침상에 주민을 들이거나(name) 내보내요(빈 문자열).
func set_resident(cell: Vector2i, name: String) -> void:
	var f: Dictionary = facilities.get(cell, {})
	if f.get("type", "") != "D":
		return
	touch(cell)
	f["resident"] = name
	f["role"] = 0
	f["hungry"] = false
	residents_changed.emit()


func random_name() -> String:
	var free := NAMES.filter(func(n: String) -> bool: return not taken.has(n))
	return free[randi() % free.size()] if not free.is_empty() else NAMES[randi() % NAMES.size()]


## 가판대 바깥쪽에서 손님이 설 칸. 없으면 (-1, -1).
## 가판대는 한쪽이 내 안전 구역, 다른 쪽이 바깥 거리여야 가게 노릇을 해요.
func shop_spot(cell: Vector2i) -> Vector2i:
	var inside := false
	var outside := Vector2i(-1, -1)
	for dir in DIRS:
		var nb := cell + dir
		if not walkable(nb, 0):
			continue
		if zone_of(nb) >= 0 and not is_settlement(nb):
			inside = true
		elif zone_of(nb) < 0:
			outside = nb
	return outside if inside else Vector2i(-1, -1)


func place_trap(cell: Vector2i) -> bool:
	if (not is_open(cell) and tile_at(cell) != "f") or traps.has(cell):
		return false
	traps[cell] = TRAP_USES
	touch(cell)
	return true


## 좀비가 이 칸을 밟았을 때. 덫이 있으면 피해량을 돌려주고 사용 횟수를 하나 줄여요.
func trigger_trap(cell: Vector2i) -> float:
	if not traps.has(cell):
		return 0.0
	traps[cell] -= 1
	if traps[cell] <= 0:
		traps.erase(cell)
	return TRAP_DAMAGE


## 문을 열거나 닫아요. 부서진 문은 못 닫아요. 바뀌었으면 true
## forced = 철창을 열쇠나 조작반으로 여닫는 것 (prison.gd)
func toggle_door(cell: Vector2i, forced := false) -> bool:
	if grilles.has(cell) and not forced:
		return false
	var t := tile_at(cell)
	if t == "d":
		set_tile(cell, "o")
	elif t == "o" and not broken_doors.has(cell):
		set_tile(cell, "d")
	else:
		return false
	turned.emit(cell, t == "d")
	var made := _rezone(cell)
	changed.emit()
	if made and tile_at(cell) == "d":
		zone_formed.emit()
	return true


## from에서 걸어서 닿을 수 있는 닫힌 문 가운데 goal에 가장 가까운 것. 없으면 (-1, -1)
## 좀비가 문 뒤의 소리나 사람을 쫓을 때 써요. 가까운 곳만 살펴요.
func door_toward(from: Vector2, goal: Vector2) -> Vector2i:
	var start := cell_of(from)
	var best := Vector2i(-1, -1)
	if not walkable(start, 0):
		return best
	var best_d := 300.0 * 300.0   # 문이 목표에서 이보다 멀면 상관없는 문이에요
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size() and head < 500:
		var c := queue[head]
		head += 1
		for dir in DIRS:
			var nb := c + dir
			if barred(c, dir):
				var leaf := door_on(c, dir)
				if leaf.x >= 0 and center_of(leaf).distance_squared_to(goal) < best_d:
					best_d = center_of(leaf).distance_squared_to(goal)
					best = leaf
				continue
			if seen.has(nb):
				continue
			seen[nb] = true
			if tile_at(nb) == "d" and edge_of(nb) < 16:
				var d := center_of(nb).distance_squared_to(goal)
				if d < best_d:
					best_d = d
					best = nb
			elif walkable(nb, 0):
				queue.append(nb)
	return best


## 이 울타리를 덩치 좀비가 부술 수 있는지. 생존자 거점의 울타리는 못 부숴요.
func can_break_fence(cell: Vector2i) -> bool:
	if tile_at(cell) == "J":
		var t := thing_at(thing_root(cell))
		if Traces.THINGS.get(t.get("id", ""), {}).has("fixed") and t["id"] != "igate":
			return false              # 콘크리트와 흙 방벽은 덩치도 못 부숴요
		return not t.has("owner") or soft_wards.has(sector_key(cell))
	if tile_at(cell) != "F":
		return false
	for dir in DIRS:
		if is_settlement(cell + dir):
			return false
	return true


## 바리케이드나 울타리에 피해를 줘요.
func damage_barrier(cell: Vector2i, amount: float) -> void:
	jolted.emit(cell, clampf(0.6 + amount / 25.0, 0.6, 2.0))
	if grilles.has(cell):
		return                      # 쇠창살은 흔들리기만 해요
	if parked.has(cell):
		var v: Vehicle = parked[cell]
		if v.broken():
			return              # 벌써 고철이에요
		v.used = true
		v.damage(amount * 0.5)
		if v.broken():
			v.update_parking()
			car_broken.emit(cell)
	elif tile_at(cell) == "B":
		damage_barricade(cell, amount)
	elif tile_at(cell) == "M":
		facilities[cell]["hp"] -= amount
		if facilities[cell]["hp"] <= 0.0:
			remove_facility(cell)
			roof_fell.emit([cell])
	elif tile_at(cell) == "d" and Carpentry.door_at(self, cell) != Carpentry.NONE:
		Carpentry.hit(self, Carpentry.door_at(self, cell), Doors.soak(self, cell, amount))
	elif tile_at(cell) == "d":
		amount = Doors.soak(self, cell, amount)
		if amount <= 0.0:
			return
		door_hp[cell] = door_hp.get(cell, DOOR_HP) - amount
		if door_hp[cell] <= 0.0:
			# 부서진 문은 열린 채로 남고 다시 닫을 수 없어요.
			door_hp.erase(cell)
			fits.erase(cell)
			broken_doors[cell] = true
			set_tile(cell, "o")
			_rezone(cell)
			changed.emit()
			door_broken.emit(cell)
	elif can_break_fence(cell):
		fence_hp[cell] = fence_hp.get(cell, FENCE_HP) - amount
		if fence_hp[cell] <= 0.0:
			fence_hp.erase(cell)
			if tile_at(cell) == "J":
				take_thing(cell)
				fence_broken.emit(cell)
				return
			set_tile(cell, ".")
			_rezone(cell)
			changed.emit()
			fence_broken.emit(cell)


# ---------------------------------------------------------------- 안전 구역
# 사방이 막힌 작은 땅(120칸 이하)이 안전 구역이에요: 울타리 친 마당, 문을 다 닫은 건물, 바리케이드로 막은 골목.
# 지도가 넓어서 전체를 다시 훑을 수는 없으니까, 구역이 올라올 때 그 구역만 훑고,
# 그 뒤로는 뭔가 바뀐 칸 주변만 다시 따져요.

## 이 칸이 속한 안전 구역 번호. 안전 구역이 아니면 -1.
func zone_of(cell: Vector2i) -> int:
	for key: Vector2i in homes:
		if homes[key].has_point(cell):
			return HOME
	if floors.now > 0 and floors.rect.has_point(cell):
		return floors.zone_of(cell)
	for key: Vector2i in wards:
		if wards[key].has_point(cell):
			return WARD
	return _zone_of.get(cell, -1)


## 요새를 안전 구역으로 두거나(r) 거둬요(빈 네모).
func set_ward(key: Vector2i, r: Rect2i) -> void:
	if r.has_area():
		wards[key] = r
		_settlements[WARD] = true
	else:
		wards.erase(key)
		soft_wards.erase(key)
	_keep_rects()
	changed.emit()


## 요새의 기피제가 타고 있는지
func set_smoke(key: Vector2i, on: bool) -> void:
	if on == smokeless.has(key):
		if on:
			smokeless.erase(key)
		else:
			smokeless[key] = true
		_keep_rects()


## 사람들이 모여 사는 곳의 담 밑에는 기피제 통이 묻혀 있어요 (refuge.gd). 타고 있는 동안 좀비는 그 둘레로 다가오지 않아요
const WARD_GAP := 4                  # 담에서 이만큼 떨어진 데까지
const SHOP_GAP := 7               # 상인의 자리에서 이만큼

func _keep_rects() -> void:
	_kept.clear()
	var all: Array[Rect2i] = []
	for key: Vector2i in wards:
		if not smokeless.has(key):
			all.append((wards[key] as Rect2i).grow(WARD_GAP))
	if not test_map:
		for c: Vector2i in trader_cells:
			all.append(Rect2i(c, Vector2i.ONE).grow(SHOP_GAP))
	for r in all:
		var a := sector_key(r.position)
		var b := sector_key(r.end - Vector2i.ONE)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				if not _kept.has(Vector2i(x, y)):
					_kept[Vector2i(x, y)] = []
				_kept[Vector2i(x, y)].append(r)


## 이 칸(땅바닥)에 좀비가 못 다가오는지
func kept_out(cell: Vector2i) -> bool:
	if _kept.is_empty():
		return false
	for r: Rect2i in _kept.get(sector_key(cell), []):
		if r.has_point(cell):
			return true
	return false


## 그 둘레에서 가장 가까운 바깥 칸. 없으면 (-1, -1)
func past_ward(cell: Vector2i) -> Vector2i:
	for r in range(1, 60):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dx in range(-r, r + 1):
			for dy: int in ([-r, r] if absi(dx) < r else range(-r, r + 1)):
				var c := cell + Vector2i(dx, dy)
				var d := Vector2(dx, dy).length_squared()
				if d < best_d and not kept_out(c) and walkable(c, 0) and zone_of(c) < 0:
					best = c
					best_d = d
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## 담 안 전체를 내 거점으로 두거나(r) 거둬요(빈 네모)
func set_home(key: Vector2i, r: Rect2i) -> void:
	if r.has_area():
		homes[key] = r
	else:
		homes.erase(key)
	_zone_rev += 1
	_refresh_claims()
	changed.emit()


## 내 거점으로 표시할 안전 구역인지: 지금 내가 들어가 있거나, 내 바리케이드나 시설이 있는 곳.
## (문이 다 닫힌 빈 건물도 안전 구역이지만, 그런 곳까지 초록으로 칠하지는 않아요.)
func is_my_zone(cell: Vector2i) -> bool:
	var z := zone_of(cell)
	return z >= 0 and (z == player_zone or _claimed.has(z))


## 이 안전 구역을 이루는 칸들
func zone_cells(id: int) -> Array:
	return _zones[id]["cells"] if _zones.has(id) else []


## 이 칸이 상인이 있는 생존자 거점 안인지
func is_settlement(cell: Vector2i) -> bool:
	return _settlements.has(zone_of(cell))


## 그 안전 구역을 막고 있는 바리케이드와 닫힌 문의 칸들
func zone_barricades(zone: int) -> Array:
	return _zones[zone]["walls"] if _zones.has(zone) else []


## 그 안전 구역을 막고 있는, 내가 세운 벽들
func zone_built(zone: int) -> Array:
	return _zones[zone].get("own", []) if _zones.has(zone) else []


func _on_border(cell: Vector2i) -> bool:
	return cell.x <= 0 or cell.y == 0 or cell.x >= width - 1 or cell.y >= height - 1


## start에서 걸어서 닿는 땅을 훑어요. 사방이 막힌 작은 땅이면 안전 구역으로 등록하고 번호를 돌려줘요.
## 아니면 -1을 돌려주고, 훑은 칸들을 open에 적어 둬서 같은 곳을 또 훑지 않게 해요.
func _flood_zone(start: Vector2i, open: Dictionary) -> int:
	var cells: Array[Vector2i] = [start]
	var seen := {start: true}
	var walls := {}
	var own := {}
	var trader := false
	var mine := false
	var is_open_land := _on_border(start)
	var head := 0
	while head < cells.size() and not is_open_land:
		var c := cells[head]
		head += 1
		for dir in DIRS:
			var nb := c + dir
			if barred(c, dir):
				var leaf := door_on(c, dir)
				if leaf.x >= 0:
					walls[leaf] = true
				if not built.is_empty() and built.has(Carpentry.key(c, dir)):
					mine = true
					own[Carpentry.key(c, dir)] = true
				continue
			if seen.has(nb):
				continue
			var t := tile_at(nb)
			if parked.has(nb):
				walls[nb] = true
				if parked[nb].used:
					mine = true   # 내가 쓰는 차로 막았으면 내 거점이에요
			elif GROUND.contains(t) or WEAVE.contains(t) or t == "d" and edge_of(nb) > 15:      # 나무 사이로는 드나들 수 있어요
				if open.has(nb) or cells.size() >= ZONE_MAX_CELLS or _on_border(nb):
					is_open_land = true
					break
				seen[nb] = true
				cells.append(nb)
			elif t == " ":
				is_open_land = true   # 아직 안 만들어진 구역으로 이어져요
				break
			elif t == "T":
				trader = true
			elif t == "B":
				walls[nb] = true
				mine = true
			elif t == "d":
				walls[nb] = true
	if is_open_land:
		for c in cells:
			open[c] = true
		return -1
	cells = cells.filter(func(c: Vector2i) -> bool: return not WEAVE.contains(tile_at(c)))
	return _add_zone({"cells": cells, "walls": walls.keys(), "trader": trader, "mine": mine, "own": own.keys()})


func _add_zone(z: Dictionary) -> int:
	var id := _next_zone
	_next_zone += 1
	_zone_rev += 1
	_zones[id] = z
	for c: Vector2i in z["cells"]:
		_zone_of[c] = id
	if z["trader"]:
		_settlements[id] = true
	return id


func _drop_zone(id: int) -> void:
	_zone_rev += 1
	for c: Vector2i in _zones[id]["cells"]:
		_zone_of.erase(c)
	_zones.erase(id)
	_settlements.erase(id)
	_claimed.erase(id)


## 새로 올라온 구역 안의 안전 구역을 전부 찾아요.
func _zone_pass(s: Sector) -> void:
	var open := {}
	if s.zoned:
		# 구역 안에서 닫힌 땅은 미리 찾아 뒀어요. 이웃 구역과 이어진 작은 땅만 여기서 따져요.
		for z: Dictionary in s.shut:
			_add_zone(z)
		for cell in s.loose:
			if not _zone_of.has(cell) and not open.has(cell):
				if _flood_zone(cell, open) >= 0:
					_spilled = true
		s.shut = []
		s.loose = []
		# 먼저 와서 서 있던 차가 있으면 그 둘레만 다시 따져요.
		for c: Vector2i in parked:
			if s.has(c):
				_rezone(c)
		return
	for ly in s.h:
		for lx in s.w:
			if GROUND.contains(s.tiles[ly * 64 + lx]) or s.tiles[ly * 64 + lx] == "d" and s.edge[ly * 64 + lx] > 15:
				var cell := Vector2i(s.ox + lx, s.oy + ly)
				if not _zone_of.has(cell) and not open.has(cell) and not parked.has(cell):
					_flood_zone(cell, open)


## 이 칸이 바뀌었으니 그 주변의 안전 구역을 다시 따져요. 새 안전 구역이 생겼으면 true
func _rezone(cell: Vector2i) -> bool:
	if floors.has(cell):
		return floors.rezone()
	var around: Array[Vector2i] = [cell]
	for dir in DIRS:
		around.append(cell + dir)
	for c in around:
		if _zone_of.has(c):
			_drop_zone(_zone_of[c])
	var open := {}
	var made := false
	for c in around:
		if walkable(c, 0) and not _zone_of.has(c) and not open.has(c):
			if _flood_zone(c, open) >= 0:
				made = true
	_refresh_claims()
	return made


func _refresh_claims() -> void:
	_claimed.clear()
	if not homes.is_empty():
		_claimed[HOME] = true
	for id: int in _zones:
		if _zones[id]["mine"]:
			_claimed[id] = true
	for cell: Vector2i in facilities:
		for dir in DIRS:
			if facilities[cell]["type"] == "G" and barred(cell, dir):
				continue                   # 벽 밖에 둔 발전기로는 남의 집이 내 집이 되지 않아요
			if _zone_of.has(cell + dir):
				_claimed[_zone_of[cell + dir]] = true


# ---------------------------------------------------------------- 파밍

## 이 칸, 이 층에 아직 안 뒤진 상자가 있는지
func has_loot(cell: Vector2i, level: int) -> bool:
	var key := Vector3i(cell.x, cell.y, level)
	return loot.has(key) and not loot[key]["searched"]


## 상자를 뒤져서 내용물을 가져가요.
func take_loot(cell: Vector2i, level: int) -> Dictionary:
	var key := Vector3i(cell.x, cell.y, level)
	if not has_loot(cell, level):
		return {}
	touch(cell)
	var items: Dictionary = loot[key]["items"]
	if items.has("drop"):
		loot.erase(key)      # 바닥에 내려놓은 것은 주우면 없어져요
		if _sector_at(cell) != null:
			_sector_at(cell).loot.erase(key)
	else:
		loot[key]["searched"] = true
	return items


## 물건을 바닥에 내려놓아요. 이미 뭔가 있으면 거기에 더해요. "drop" 표시가 있으면 상자가 아니라 바닥에 놓인 짐이에요.
func drop_loot(cell: Vector2i, level: int, items: Dictionary) -> void:
	var key := Vector3i(cell.x, cell.y, level)
	if not loot.has(key):
		loot[key] = {"items": {"drop": 1}, "searched": false}
	var pile: Dictionary = loot[key]["items"].duplicate() if not loot[key]["searched"] else {}
	for name: String in items:
		pile[name] = items[name] if name.begins_with("wear:") or name.begins_with("born:") else int(pile.get(name, 0)) + int(items[name])
	loot[key] = {"items": pile, "searched": false}
	var s := _sector_at(cell)
	if s != null:
		s.loot[key] = loot[key]   # 구역과 함께 기억해요
	touch(cell)


## 아침마다 부르면, 플레이어에게서 먼 빈 상자 일부가 다시 채워져요.
## 가까운 곳은 계속 고갈되니까 점점 멀리 나가야 해요.
func resupply(player_pos: Vector2) -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var count := 0
	for key: Vector3i in loot:
		if not loot[key]["searched"]:
			continue
		var cell := Vector2i(key.x, key.y)
		if center_of(cell).distance_to(player_pos) < RESUPPLY_MIN_DIST:
			continue
		if rng.randf() < RESUPPLY_CHANCE * SEASON_RESUPPLY[season]:
			loot[key] = {"items": Sector.roll_items(rng, Sector.grade(key.z), 0.0 if test_map else tier_of(cell)), "searched": false}
			count += 1
	return count


## 이 구역 안에서 아무 맨땅 칸이나 하나 골라요 (좀비를 놓을 자리). 못 찾으면 (-1, -1)
func random_open_in(key: Vector2i, rng: RandomNumberGenerator, indoor_too: bool) -> Vector2i:
	var s: Sector = _sectors.get(key)
	if s == null:
		return Vector2i(-1, -1)
	for i in 30:
		var lx := rng.randi_range(0, s.w - 1)
		var ly := rng.randi_range(0, s.h - 1)
		var t := s.tiles[ly * 64 + lx]
		if (OPEN.contains(t) or (indoor_too and t == "f")) and not parked.has(Vector2i(s.ox + lx, s.oy + ly)) \
				and not floors.has(Vector2i(s.ox + lx, s.oy + ly)):
			return Vector2i(s.ox + lx, s.oy + ly)
	return Vector2i(-1, -1)


# ---------------------------------------------------------------- 저장

## 구역 하나를 통째로 적어요 (바뀐 구역을 치우거나 저장할 때).
func _snapshot(s: Sector) -> Dictionary:
	return floors.on_ground(s, _write_down.bind(s))


func _write_down(s: Sector) -> Dictionary:
	var rows: Array = []
	for y in 64:
		rows.append("".join(s.tiles.slice(y * 64, y * 64 + 64)))
	var furn: Array = []
	for c: Vector2i in s.furniture:
		var f: Dictionary = furniture[c]
		furn.append([c.x, c.y, f["type"], f["rot"], f["searched"], f["items"]] + ([f["skin"]] if f.has("skin") else []))
	var crates: Array = []
	for k: Vector3i in s.loot:
		crates.append([k.x, k.y, k.z, loot[k]["searched"], loot[k]["items"]])
	var fac: Array = []
	for c: Vector2i in facilities:
		if s.has(c):
			var f: Dictionary = facilities[c].duplicate(true)
			f["x"] = c.x
			f["y"] = c.y
			fac.append(f)
	var trap_list: Array = []
	for c: Vector2i in traps:
		if s.has(c):
			trap_list.append([c.x, c.y, traps[c]])
	var bhp: Array = []
	for c: Vector2i in barricade_hp:
		if s.has(c):
			bhp.append([c.x, c.y, barricade_hp[c]])
	var under: Array = []
	for c: Vector2i in _under:
		if s.has(c):
			under.append([c.x, c.y, _under[c]])
	var broken: Array = []
	for c: Vector2i in broken_doors:
		if s.has(c):
			broken.append([c.x, c.y])
	for side: Dictionary in [s.things, s.tops]:
		for c: Vector2i in side:
			side[c]["x"] = c.x
			side[c]["y"] = c.y
	return {"own": Carpentry.write(self, s), "kind": s.kind, "tier": s.tier, "edge": Marshalls.raw_to_base64(s.edge.compress(FileAccess.COMPRESSION_DEFLATE)), "things": s.things.values().duplicate(true), "tops": s.tops.values().duplicate(true), "foes": s.foes, "pave": Marshalls.raw_to_base64(s.paving.compress(FileAccess.COMPRESSION_DEFLATE)), "w": s.w, "h": s.h, "vehicles": s.vehicles.duplicate(true), "rows": rows, "buildings": s.buildings.duplicate(true), "furniture": furn,
		"loot": crates, "facilities": fac, "traps": trap_list, "bhp": bhp, "under": under, "broken": broken, "fits": Doors.write(self, s), "decor": decor.keys().filter(s.has).map(func(c: Vector2i) -> Array: return [c.x, c.y, decor[c]]),
		"upper": Floors.pack(s.upper), "left": pending_left.get(s.key, now)}


func to_save() -> Dictionary:
	if test_map:
		return {"seed": 0, "start": [0, 0], "snaps": {"0,0": _snapshot(_sectors[Vector2i.ZERO])}, "traders": []}
	# 구역은 구역마다 따로 파일에 적고(바뀐 것만), 여기에는 목록만 남겨요.
	flush()
	var keys: Array = []
	for key: Vector2i in _on_disk:
		keys.append([key.x, key.y])
	var beds: Array = []
	for key: Vector2i in _beds_far:
		for c: Vector2i in _beds_far[key]:
			beds.append([key.x, key.y, c.x, c.y])
	var known: Array = []
	for c: Vector2i in trader_cells:
		known.append([c.x, c.y])
	return {"seed": seed, "start": [start_cell.x, start_cell.y], "sectors": keys, "beds": beds, "traders": known, "panes": Panes.to_save(self), "cellars": plan.cellars.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y]),
		"bridges": bridges.keys().map(func(k: Vector3i) -> Array: return [k.x, k.y, k.z, bridges[k].x, bridges[k].y]),
		"zips": ziplines.map(func(z: Dictionary) -> Array: return [z["a"].x, z["a"].y, z["la"], z["b"].x, z["b"].y, z["lb"]])}


## 저장한 지도를 되살려요. 이 뒤에 focus()를 불러야 플레이어 주변 구역이 올라와요.
func from_save(data: Dictionary) -> void:
	_reset()
	if test_map:
		_install(Sector.from_snapshot(Vector2i.ZERO, data["snaps"]["0,0"]))
		changed.emit()
		return
	seed = int(data["seed"])
	plan = Region.new(seed)
	relief = plan.relief
	width = Region.TW
	height = Region.TH
	low = -Subway.DEEP * 64
	start_cell = Vector2i(int(data["start"][0]), int(data["start"][1]))
	plan.start_cell = start_cell
	if plan.home_town() >= 0:
		plan.spare(plan.towns[plan.home_town()]["name"])
	for k: Array in data.get("cellars", []):
		plan.cellars[Vector2i(int(k[0]), int(k[1]))] = true
	for k: Array in data.get("sectors", []):
		_on_disk[Vector2i(int(k[0]), int(k[1]))] = true
	for b: Array in data.get("beds", []):
		var key := Vector2i(int(b[0]), int(b[1]))
		if not _beds_far.has(key):
			_beds_far[key] = []
		_beds_far[key].append(Vector2i(int(b[2]), int(b[3])))
	# 예전 저장 파일은 구역이 한 파일 안에 다 들어 있었어요.
	for name: String in data.get("snaps", {}):
		var parts := name.split(",")
		_snaps[Vector2i(int(parts[0]), int(parts[1]))] = data["snaps"][name]
	Panes.from_save(self, data.get("panes", []))
	for z: Array in data.get("zips", []):
		ziplines.append({"a": Vector2i(int(z[0]), int(z[1])), "la": int(z[2]), "b": Vector2i(int(z[3]), int(z[4])), "lb": int(z[5])})
	for b: Array in data.get("bridges", []):
		bridges[Vector3i(int(b[0]), int(b[1]), int(b[2]))] = Vector2i(int(b[3]), int(b[4]))
	for c: Array in data.get("traders", []):
		trader_cells[Vector2i(int(c[0]), int(c[1]))] = true
	_keep_rects()
	changed.emit()
