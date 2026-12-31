class_name Vehicle
extends Node2D
## 탈것: 자전거, 오토바이, 자동차, 보트, 헬기, 경비행기.
## 여기서는 규칙만 계산해요 (그리기는 iso_view.gd). 플레이어가 타고 있을 때만 움직여요.
##  - 땅 위 탈것은 맨땅(도로, 풀밭, 모래)만 다녀요. 도로에서 가장 빠르고 풀밭과 모래에서는 느려요.
##  - 보트는 물 위만 다녀요. 헬기와 비행기는 떠 있는 동안 무엇이든 넘어가요.
##  - 엔진 소리는 멀리 퍼져서 좀비를 불러요. 자전거와 노 젓는 보트만 조용해요.
##  - 숙련도(books.gd)가 낮으면 느리고 연료를 많이 써요. 헬기와 비행기는 교본을 읽어야 뜰 수 있어요.

## tank = 연료통 크기(가득 채우면 달릴 수 있는 초), noise = 소리가 퍼지는 거리, ram = 좀비를 칠 때의 위력,
## cover = 타고 있으면 좀비가 사람 대신 차체를 때림, trunk = 짐칸에 실을 수 있는 무게(kg), rough = 풀밭에서의 속도,
## len, wide = 길이와 폭(칸), need = 몰려면 있어야 하는 숙련도, armor = 받는 피해 배율, gun = 달린 포(GUNS), mount = 포탑 자리(칸, 앞이 +)
const KINDS := {
	"bicycle": {"name": "자전거", "speed": 430.0, "accel": 520.0, "turn": 6.0, "noise": 70.0, "tank": 0.0, "hp": 60.0,
		"trunk": 5.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.0, "rough": 0.7, "len": 1.35, "wide": 0.45},
	# 말은 연료 대신 숨이 차요. 풀밭에서도 안 느려지고 낮은 울타리를 뛰어넘어요. 내리면 짐승으로 돌아가요 (ranch.gd)
	"horse": {"name": "말", "speed": 610.0, "accel": 520.0, "turn": 4.4, "noise": 150.0, "tank": 0.0, "hp": 200.0,
		"trunk": 25.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.3, "rough": 1.0, "len": 1.6, "wide": 0.5},
	# 땅속 선로만 달리는 수레 (railcar.gd). pump = 저을 때 1초에 드는 숨
	"handcar": {"name": "수동 궤도차", "speed": 460.0, "accel": 150.0, "turn": 0.0, "noise": 260.0, "tank": 0.0, "hp": 170.0,
		"trunk": 120.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.95, "rough": 1.0, "len": 2.2, "wide": 1.0, "pump": 3.2},
	# 지상 철길을 달리는 기동차. 길은 선로가 정하고, 기름과 운전 솜씨가 있어야 가요 (railcar.gd)
	"railbus": {"name": "기동차", "speed": 1150.0, "accel": 150.0, "turn": 0.0, "noise": 900.0, "tank": 1400.0, "hp": 1300.0,
		"trunk": 600.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 3.2, "rough": 1.0, "len": 9.0, "wide": 1.8},
	"scooter": {"name": "스쿠터", "speed": 620.0, "accel": 480.0, "turn": 4.8, "noise": 360.0, "tank": 360.0, "hp": 90.0,
		"trunk": 14.0, "skill": "bike", "medium": "ground", "cover": false, "ram": 0.25, "rough": 0.55, "len": 1.6, "wide": 0.5},
	"motorcycle": {"name": "오토바이", "speed": 900.0, "accel": 640.0, "turn": 4.2, "noise": 520.0, "tank": 480.0, "hp": 120.0,
		"trunk": 10.0, "skill": "bike", "medium": "ground", "cover": false, "ram": 0.35, "rough": 0.7, "len": 1.65, "wide": 0.6},
	"compact": {"name": "경차", "speed": 740.0, "accel": 380.0, "turn": 3.1, "noise": 400.0, "tank": 520.0, "hp": 260.0,
		"trunk": 60.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 0.9, "rough": 0.5, "len": 2.4, "wide": 1.08},
	"car": {"name": "승용차", "speed": 820.0, "accel": 420.0, "turn": 2.8, "noise": 460.0, "tank": 600.0, "hp": 320.0,
		"trunk": 80.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.0, "rough": 0.55, "len": 3.1, "wide": 1.2},
	"taxi": {"name": "택시", "speed": 840.0, "accel": 430.0, "turn": 2.8, "noise": 460.0, "tank": 600.0, "hp": 320.0,
		"trunk": 80.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.0, "rough": 0.55, "len": 3.1, "wide": 1.2},
	"sports": {"name": "스포츠카", "speed": 1450.0, "accel": 900.0, "turn": 3.0, "noise": 720.0, "tank": 480.0, "hp": 260.0,
		"trunk": 30.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.0, "rough": 0.3, "len": 2.9, "wide": 1.26},
	# 경주장의 차 (speedway.gd). 아스팔트에서는 가장 빠르지만 풀밭에 나가면 기어요
	"racer": {"name": "경주용 자동차", "speed": 1700.0, "accel": 980.0, "turn": 2.9, "noise": 980.0, "tank": 360.0, "hp": 300.0,
		"trunk": 8.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.1, "rough": 0.22, "len": 3.2, "wide": 1.3},
	"formula": {"name": "바퀴 드러난 경주차", "speed": 1850.0, "accel": 1250.0, "turn": 3.5, "noise": 1100.0, "tank": 300.0, "hp": 150.0,
		"trunk": 2.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 0.6, "rough": 0.12, "len": 3.4, "wide": 1.3},
	"police": {"name": "경찰차", "speed": 1080.0, "accel": 620.0, "turn": 2.9, "noise": 520.0, "tank": 600.0, "hp": 400.0,
		"trunk": 80.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.2, "rough": 0.55, "len": 3.1, "wide": 1.2},
	"suv": {"name": "SUV", "speed": 860.0, "accel": 430.0, "turn": 2.6, "noise": 500.0, "tank": 700.0, "hp": 420.0,
		"trunk": 110.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.2, "rough": 0.78, "len": 3.05, "wide": 1.24},
	"pickup": {"name": "픽업트럭", "speed": 820.0, "accel": 400.0, "turn": 2.5, "noise": 520.0, "tank": 720.0, "hp": 420.0,
		"trunk": 170.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.3, "rough": 0.82, "len": 3.45, "wide": 1.27},
	"van": {"name": "봉고차", "speed": 740.0, "accel": 340.0, "turn": 2.4, "noise": 480.0, "tank": 700.0, "hp": 380.0,
		"trunk": 190.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.2, "rough": 0.5, "len": 3.3, "wide": 1.27},
	"ambulance": {"name": "구급차", "speed": 920.0, "accel": 430.0, "turn": 2.3, "noise": 560.0, "tank": 700.0, "hp": 460.0,
		"trunk": 150.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.4, "rough": 0.5, "len": 3.85, "wide": 1.42},
	"camper": {"name": "캠핑카", "speed": 640.0, "accel": 280.0, "turn": 2.1, "noise": 520.0, "tank": 800.0, "hp": 420.0,
		"trunk": 220.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.3, "rough": 0.5, "len": 3.9, "wide": 1.44},
	"truck": {"name": "화물트럭", "speed": 640.0, "accel": 260.0, "turn": 1.9, "noise": 640.0, "tank": 900.0, "hp": 600.0,
		"trunk": 420.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.7, "rough": 0.5, "len": 4.25, "wide": 1.56, "need": 1},
	"dump": {"name": "덤프트럭", "speed": 560.0, "accel": 220.0, "turn": 1.7, "noise": 760.0, "tank": 1000.0, "hp": 900.0,
		"trunk": 480.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 2.4, "rough": 0.75, "len": 4.5, "wide": 1.62, "need": 1},
	"firetruck": {"name": "소방차", "speed": 700.0, "accel": 290.0, "turn": 1.8, "noise": 720.0, "tank": 1000.0, "hp": 850.0,
		"trunk": 260.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 2.2, "rough": 0.55, "len": 4.95, "wide": 1.56, "need": 1},
	"bus": {"name": "버스", "speed": 640.0, "accel": 240.0, "turn": 1.6, "noise": 660.0, "tank": 1000.0, "hp": 700.0,
		"trunk": 300.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 2.2, "rough": 0.4, "len": 5.8, "wide": 1.58, "need": 1},
	"tractor": {"name": "트랙터", "speed": 380.0, "accel": 260.0, "turn": 2.6, "noise": 560.0, "tank": 700.0, "hp": 420.0,
		"trunk": 60.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.4, "rough": 1.0, "len": 2.35, "wide": 1.4},
	"jeep": {"name": "군용 지프", "speed": 900.0, "accel": 460.0, "turn": 2.7, "noise": 540.0, "tank": 700.0, "hp": 520.0,
		"trunk": 120.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 1.4, "rough": 0.92, "len": 3.05, "wide": 1.38},
	"armytruck": {"name": "군용 트럭", "speed": 680.0, "accel": 270.0, "turn": 1.9, "noise": 680.0, "tank": 1000.0, "hp": 800.0,
		"trunk": 420.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 2.2, "rough": 0.88, "len": 4.4, "wide": 1.56, "need": 1},
	"apc": {"name": "장갑차", "speed": 720.0, "accel": 290.0, "turn": 1.8, "noise": 820.0, "tank": 900.0, "hp": 1500.0,
		"trunk": 200.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 3.5, "rough": 0.88, "len": 4.45, "wide": 1.78, "need": 2, "armor": 0.35, "gun": "auto", "mount": 0.0},
	"tank": {"name": "탱크", "speed": 480.0, "accel": 230.0, "turn": 1.6, "noise": 1000.0, "tank": 800.0, "hp": 2600.0,
		"trunk": 120.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 7.0, "rough": 1.0, "len": 4.5, "wide": 2.25, "need": 2, "armor": 0.18, "gun": "cannon", "mount": -0.1},
	"spg": {"name": "자주포", "speed": 440.0, "accel": 200.0, "turn": 1.5, "noise": 1000.0, "tank": 800.0, "hp": 2000.0,
		"trunk": 150.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 6.0, "rough": 1.0, "len": 4.7, "wide": 2.2, "need": 2, "armor": 0.22, "gun": "howitzer", "mount": -0.45},
	# 차 뒤에 달아서 끌어요 (garage.gd)
	"trailer": {"name": "트레일러", "speed": 0.0, "accel": 1.0, "turn": 1.0, "noise": 0.0, "tank": 0.0, "hp": 220.0,
		"trunk": 260.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.0, "rough": 1.0, "len": 2.6, "wide": 1.25},
	# 군부대의 중장비 견인차와 그 뒤에 다는 초대형 트레일러 (rig.gd)
	"hauler": {"name": "중장비 견인차", "speed": 600.0, "accel": 230.0, "turn": 1.65, "noise": 860.0, "tank": 1500.0, "hp": 1300.0,
		"trunk": 160.0, "skill": "drive", "medium": "ground", "cover": true, "ram": 2.8, "rough": 0.85, "len": 6.0, "wide": 1.85, "need": 1},
	"bigtrailer": {"name": "초대형 트레일러", "speed": 0.0, "accel": 1.0, "turn": 1.0, "noise": 0.0, "tank": 0.0, "hp": 1800.0,
		"trunk": 700.0, "skill": "", "medium": "ground", "cover": false, "ram": 0.0, "rough": 1.0, "len": 10.5, "wide": 2.25},
	"boat": {"name": "보트", "speed": 560.0, "accel": 260.0, "turn": 2.0, "noise": 380.0, "tank": 500.0, "hp": 200.0,
		"trunk": 60.0, "skill": "sail", "medium": "water", "cover": false, "ram": 0.0, "rough": 1.0, "len": 1.95, "wide": 0.76},
	"helicopter": {"name": "헬기", "speed": 1300.0, "accel": 520.0, "turn": 2.4, "noise": 1100.0, "tank": 300.0, "hp": 250.0,
		"trunk": 60.0, "skill": "heli", "medium": "air", "cover": true, "ram": 0.0, "rough": 1.0, "len": 2.5, "wide": 0.9},
	"plane": {"name": "경비행기", "speed": 2100.0, "accel": 480.0, "turn": 1.3, "noise": 900.0, "tank": 360.0, "hp": 180.0,
		"trunk": 40.0, "skill": "plane", "medium": "air", "cover": true, "ram": 0.0, "rough": 1.0, "len": 3.0, "wide": 1.0},
}
## 차에 달린 포. reach = 사거리, near = 이보다 가까이는 못 쏴요, blast = 터지는 반지름 (0이면 총알), rounds = 처음에 실려 있을 수 있는 포탄 수
const GUNS := {
	"auto": {"reach": 620.0, "near": 0.0, "blast": 0.0, "damage": 45.0, "wait": 0.16, "fly": 0.0, "noise": 1000.0, "rounds": 240},
	"cannon": {"reach": 900.0, "near": 150.0, "blast": 120.0, "damage": 420.0, "wait": 3.6, "fly": 0.12, "noise": 2200.0, "rounds": 14},
	"howitzer": {"reach": 1900.0, "near": 420.0, "blast": 190.0, "damage": 600.0, "wait": 6.5, "fly": 1.3, "noise": 2800.0, "rounds": 10},
}
const REPAIR_HP := 40.0          # 수리 한 번에 돌아오는 내구도
const WRECK_PARTS := 3           # 완전히 망가진 것을 되살리는 첫 수리에 드는 부품 (그 뒤로는 1개씩)
const FUEL_PER_CAN := 150.0      # 연료통 하나로 채워지는 양 (달릴 수 있는 초)
const FLY_LIFT := 2.9            # 떠 있을 때의 높이 (낮은 건물 높이를 1로 쳤을 때). 높은 건물보다 높아요
const RADIUS := 15.0             # 두 바퀴와 물 위, 하늘의 탈것이 차지하는 폭의 반. 차는 radius()를 봐요
const KM := 0.0000325             # 1픽셀 움직이면 몇 km인지 (계기판의 시속도 이 값으로 재요)
const TAXI := 0.42               # 비행기가 땅에서 낼 수 있는 속도 (최고 속도 대비). 이 속도가 돼야 떠요
const CRUISE_MIN := 0.5          # 비행기는 떠 있는 동안 이보다 느려질 수 없어요

var id := ""
var kind := "car"
var world: WorldMap
var heading := Vector2.RIGHT     # 향하고 있는 방향 (지도 기준)
var speed := 0.0
var fuel := 0.0
var hp := 100.0
var air := false                 # 떠 있는지
var alt := 0.0                   # 화면에 보이는 높이 (0 = 내려앉음, 1 = 다 떴음)
var level := 0                   # 내려앉은 옥상의 층수 (0 = 땅). 고가 위면 1
var ramp := 0.0                  # 고속도로의 비탈에서 지금 층보다 높은 만큼 (highway.gd)
var _perch: Array[Vector2i] = []  # 고가 위에서 막고 있는 칸들
var _clear := 0.0                 # 아래 건물에 닿지 않게 더 떠오른 높이
var used := false                # 플레이어가 타거나 연료를 넣거나 고치거나 짐을 실은 적이 있는지 (그런 것만 저장해요)
var keyed := false               # 열쇠가 있거나 배선을 이어 둔 차 (locks.gd)
var looked := false              # 차 안에서 열쇠를 찾아봤는지
var wear := {}                   # 짐칸에 실은 무기의 남은 내구도: "w:이름" → 내구도
var cargo := {}                  # 짐칸에 실은 물건: 이름 → 개수
var rider: Player = null
var below := false               # 다리 밑에 있는지 (보트만, boating.gd)
var spin := 0.0                  # 프로펠러 회전 (그리기용)
var tint := 0                    # 색 (그리기용)
var fate := ""                   # 어떻게 부서졌는지 (aftermath.gd의 WRECKS). 빈 글자 = 그냥 망가졌거나 멀쩡해요
var shells := 0                  # 남은 포탄
var meter := -1.0                # 지금까지 달린 거리(km). 처음 볼 때 차마다 다르게 정해요
var trip := 0.0                  # 내가 타고 달린 거리(km)
var aim := 0.0                   # 포탑이 향한 방향 (지도 기준)
var reload := 0.0                # 다음 포를 쏠 때까지

# 손보고 덧댄 것 (garage.gd)
var cond := {}                   # 부속의 상태 0 ~ 1: engine, tires, battery. 비어 있으면 처음 볼 때 정해요
var armor := {}                  # 덧댄 것 (plating.gd): 자리 → [이름, 남은 정도]
var paint := ""                  # 칠한 색 (paintwork.gd). 비면 공장에서 나온 색
var art := ""                    # 그 위에 그린 무늬
var ink := ""                    # 줄무늬의 색
var mg := {}                     # 지붕에 얹은 기관총 (roofgun.gd)
var mg_load := 0.0               # 새 탄띠를 거는 데 남은 시간
var gunner: Node2D = null        # 지붕 구멍에 올라선 사람
var taken := {}                  # 버려진 차에서 이미 떼어 낸 것
var fitted := false              # 살림을 들였는지
var water := 0.0                 # 살림차의 물통 (병)
var curtain := false
var stripped := 0                # 뜯어낸 횟수
var tow_id := ""                 # 뒤에 달고 다니는 것
var tow: Vehicle = null
var towed_by: Vehicle = null

var wind := 100.0                # 말의 숨. 달리면 줄고 걸으면 돌아와요
var rail := {}                   # 궤도차가 올라 있는 선로 (railcar.gd)
var lean := 0.0                  # 갈림길에서 가려고 기울인 쪽
var lean_t := 0.0
var told := Vector2i(-9999, 0)   # 갈림길을 알려 준 구역
var hop := 0.0                   # 울타리를 뛰어넘는 높이

var _noise_t := 0.0
var _sound_t := 0.0
var _dry_told := false
var _need_told := false
var _parked: Array[Vector2i] = []   # 지금 막고 있는 칸들
var _rest := 0                      # 가만히 서 있으면서 쉬어도 되는 남은 프레임
var _was := []


func _ready() -> void:
	add_to_group("vehicles")
	_tread()
	update_parking()


func _exit_tree() -> void:
	if not _parked.is_empty() and is_instance_valid(world) and world.is_inside_tree():
		world.unpark(self, _parked)
	_parked = []
	for c in _perch:
		if is_instance_valid(world) and world.parked_up.get(c) == self:
			world.parked_up.erase(c)
	_perch = []


## 세워 두면 길을 막고, 타거나 망가지면 풀어요. 바뀐 게 없으면 아무 일도 안 해요. 새 안전 구역이 생겼으면 true
func update_parking() -> bool:
	_perch_on()
	var cells: Array[Vector2i] = []
	if rider == null and not air and level == 0 and (not broken() or fate != "") and blocks() and (towed_by == null or not is_instance_valid(towed_by) or towed_by.rider == null):
		var reach := reach_of() * 0.8
		var steps := ceili(reach / 24.0)
		for i in steps * 2 + 1:
			var c := world.cell_of(position + heading * reach * (float(i) / steps - 1.0))
			if not cells.has(c) and WorldMap.GROUND.contains(world.tile_at(c)):
				cells.append(c)
	if cells == _parked:
		return false
	if not _parked.is_empty():
		world.unpark(self, _parked)
	_parked = cells
	return world.park(self, cells) if not cells.is_empty() else false


## 화면에 보이는 높이 (낮은 건물 높이를 1로 쳤을 때)
func height() -> float:
	return lerpf(world.lift_of(level) + ramp, FLY_LIFT + _clear, alt) + hop


## 고가 위에 세워 두면 그 위의 길을 막아요
func _perch_on() -> void:
	for c in _perch:
		if world.parked_up.get(c) == self:
			world.parked_up.erase(c)
	_perch.clear()
	if rider == null and not air and level == 1 and blocks() and (towed_by == null or not is_instance_valid(towed_by) or towed_by.rider == null):
		var reach := reach_of() * 0.8
		var steps := ceili(reach / 24.0)
		for i in steps * 2 + 1:
			var c := world.cell_of(position + heading * reach * (float(i) / maxi(1, steps) - 1.0))
			if world.deck_at(c) > Highway.LIP and not _perch.has(c):
				_perch.append(c)
				world.parked_up[c] = self


## 비탈을 오르내리면 층과 높이를 맞춰요
func _tread() -> void:
	if air or kind in Railcar.KINDS or KINDS[kind]["medium"] == "water":
		return
	if level > 1 or level == 1 and world.deck_at(world.cell_of(position)) == 0:
		ramp = 0.0
		return
	ramp = Highway.tread(world, self)


## 높은 건물 위를 지날 때는 부딪히지 않게 더 높이 떠요.
func _rise_over(delta: float) -> void:
	var need := 0.0
	for k: float in [0.0, 90.0, 190.0]:
		need = maxf(need, world.lift_of(world.roof_of(world.cell_of(position + heading * k * signf(speed + 0.01)))) + 0.7 - FLY_LIFT)
	_clear = lerpf(_clear, need, minf(1.0, delta * (4.0 if need > _clear else 1.2)))


## 여기 내려앉으면 몇 층인지. 못 내리면 -1. 헬기는 평평한 지붕에도 내려요.
func landing_level(pos: Vector2) -> int:
	var deck := world.deck_at(world.cell_of(pos))
	if deck > 1:                   # 고가 위에는 헬기만, 비탈에는 아무도 못 내려요
		return 1 if deck == Highway.FLAT and kind == "helicopter" and not world.parked_up.has(world.cell_of(pos)) else -1
	var was := air
	air = false
	var ok := fits(pos)
	air = was
	if ok:
		return 0
	if kind != "helicopter":
		return -1
	var roof := world.roof_of(world.cell_of(pos))
	for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := world.cell_of(pos + off * RADIUS)
		if roof <= 0 or not world.walkable(c, roof):
			return -1
	return roof


## 세워 두면 길을 막는 큰 탈것인지. 망가진 것은 밟고 넘어 다닐 수 있어요
func blocks() -> bool:
	return KINDS[kind]["medium"] != "water" and KINDS[kind]["wide"] > 0.8


## 가운데에서 앞(뒤)쪽 끝 바퀴까지의 거리
func reach_of() -> float:
	return (float(KINDS[kind]["len"]) * 0.5 - 0.5) * WorldMap.TILE if blocks() else 0.0


## 차지하는 폭의 반. 한 칸짜리 틈은 지나갈 수 있어야 해서 칸의 반보다 작아요
func radius() -> float:
	return clampf(float(KINDS[kind]["wide"]) * 0.36 * WorldMap.TILE, RADIUS, 22.0) if KINDS[kind]["medium"] == "ground" else RADIUS


## 이 자리에서 차체까지의 거리 (긴 차는 옆구리 어디로든 다가갈 수 있어요)
func gap_to(pos: Vector2) -> float:
	var r := reach_of()
	return pos.distance_to(position + heading * clampf((pos - position).dot(heading), -r, r))


## 궤도차에 함께 탄 일행의 수
func crew() -> int:
	if kind != "handcar" or rider == null or rider.company == null:
		return 0
	return rider.company.mates().filter(func(f: Friend) -> bool: return f.inside).size()


func stats() -> Dictionary:
	return KINDS[kind]


func label() -> String:
	return KINDS[kind]["name"]


func broken() -> bool:
	return hp <= 0.0


## 뼈대만 남아서 다시는 못 달리는지
func gone() -> bool:
	return broken() and Aftermath.GONE.has(fate)


func fuel_pct() -> int:
	var tank: float = KINDS[kind]["tank"]
	return 100 if tank <= 0.0 else roundi(fuel / tank * 100.0)


func skill_level() -> int:
	var skill: String = KINDS[kind]["skill"]
	if skill == "" or rider == null:
		return Books.MAX_LEVEL
	return int(rider.prof.get(skill, 0))


## 노를 젓는 중인지 (항해를 안 배웠거나 연료가 없는 보트)
func rowing() -> bool:
	return kind == "boat" and (skill_level() < 1 or fuel <= 0.0)


## 부속의 상태. 버려진 차는 저마다 조금씩 낡았어요
func part(what: String) -> float:
	if not cond.has(what):
		var luck := float(hash([id, what]) & 0xffff) / 65535.0
		cond[what] = lerpf(0.55, 1.0, luck) * (1.0 if Era.id != "later" else (0.05 if what == "battery" else 0.45)) if not id.begins_with("dev") else 1.0
	return cond[what]


func motor() -> bool:
	return KINDS[kind]["skill"] in ["drive", "bike"]


func drain(much: float) -> void:
	cond["battery"] = clampf(part("battery") - much, 0.0, 1.0)


var _drown_told := false

func _wear(what: String, much: float) -> void:
	cond[what] = maxf(0.0, part(what) - much)


## 뒤에 단 것을 끌어요. 앞차의 꽁무니를 따라 저절로 꺾여요
func pull() -> void:
	if tow == null:
		return
	var knot := position - heading * knot_back()
	var arm := tow_arm()
	var way := (knot - tow.position).normalized()
	if way == Vector2.ZERO:
		way = heading
	var bend := clampf(heading.angle_to(way), -1.15, 1.15)
	tow.heading = heading.rotated(bend)
	tow.position = knot - tow.heading * arm
	tow.speed = 0.0
	tow.used = true
	if level == 0 and ramp == 0.0 and tow.ramp == 0.0:
		tow.level = 0
	else:
		tow._tread()


## 내 가운데에서 뒤에 단 것을 잇는 자리까지
func knot_back() -> float:
	if tow.kind == Rig.KIND:
		return Rig.FIFTH * WorldMap.TILE      # 뒷바퀴 위의 둥근 판에 얹혀요
	return float(KINDS[kind]["len"]) * 0.5 * WorldMap.TILE + 5.0


func tow_arm() -> float:
	if tow.kind == Rig.KIND:
		return Rig.PIN * WorldMap.TILE
	return float(KINDS[tow.kind]["len"]) * 0.5 * WorldMap.TILE + (13.0 if tow.kind == "trailer" else 24.0)


## 뒤에 단 것이 벽에 걸리는지 (앞으로 갈 때만 봐요. 물러서면 빠져나와요)
func _snagged(move: Vector2) -> bool:
	if tow == null or speed <= 0.0 and tow.kind != Rig.KIND:
		return false
	var knot := position + move - heading * knot_back()
	var way := (knot - tow.position).normalized()
	var to := knot - way * tow_arm()
	if tow.kind == Rig.KIND:
		# 아주 길어서 꼬리와 허리도 봐요. 벌써 걸려 있던 데는 빠져나올 수 있게 봐줘요
		for k: float in [-4.6, -2.5, 0.0, 2.5]:
			for side: float in [-0.8, 0.8]:
				var off := Vector2(k, side) * WorldMap.TILE
				if not tow._ground_ok(world.cell_of(to + off.rotated(way.angle()))) and tow._ground_ok(world.cell_of(tow.position + off.rotated(tow.heading.angle()))):
					return true
		return false
	return not tow._ground_ok(world.cell_of(to)) and tow._ground_ok(world.cell_of(tow.position))


func _process(delta: float) -> void:
	if _resting():
		return
	if tow != null and not is_instance_valid(tow):
		tow = null
	if towed_by != null and not is_instance_valid(towed_by):
		towed_by = null
	if tow_id != "" and tow == null:
		for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
			if v.id == tow_id:
				tow = v
				v.towed_by = self
	update_parking()
	reload = maxf(0.0, reload - delta)
	if kind == "horse":
		hop = move_toward(hop, 0.42 if world.tile_at(world.cell_of(position)) == "F" else 0.0, delta * 3.5)
	if rider == null:
		aim = heading.angle()
	var up := air
	alt = move_toward(alt, 1.0 if up else 0.0, delta * 0.8)
	if alt > 0.0:
		_rise_over(delta)
	if rider != null and not kind in Railcar.KINDS and (air or absf(speed) > 10.0):
		spin += delta * (26.0 if air else 10.0)


## 거리에는 버려진 차가 수백 대라서, 아무 일도 없는 차는 스무 프레임에 한 번만 살펴요
func _resting() -> bool:
	if rider != null or air or alt > 0.0 or reload > 0.0 or tow_id != "" or tow != null or towed_by != null or kind == "horse":
		_rest = 0
		return false
	_rest -= 1
	if _rest > 0 and position == _was[0] and heading == _was[1] and hp == _was[2] and fate == _was[3]:
		return true
	_rest = randi_range(15, 25)
	_was = [position, heading, hp, fate]
	return false


## 이 자리에 이 방향으로 설 수 있는지: 땅 위 탈것은 맨땅, 보트는 물, 땅에 있는 비행기는 포장된 길.
## 긴 차는 앞뒤 끝도 봐요. 이미 걸쳐 있던 곳은 빠져나올 수 있게 봐줘요.
func fits(pos: Vector2, way := Vector2.ZERO) -> bool:
	if air:
		return world.inside(world.cell_of(pos))
	if way == Vector2.ZERO:
		way = heading
	if _hits_parked(pos, way):
		return false
	var r := radius()
	if not world.built.is_empty() and level == 0 and Carpentry.bump(world, pos, way, reach_of(), r * 0.8) != Carpentry.NONE:
		return false
	for off: Vector2 in CORNERS:
		if not _ground_ok(world.cell_of(pos + off * r)):
			return false
	var end := reach_of()
	if end > 0.0 and KINDS[kind]["medium"] == "ground":
		for k: float in [-1.0, 1.0]:
			var tip := pos + way * end * k
			for off: Vector2 in CORNERS:
				var c := world.cell_of(tip + off * r * 0.7)
				if not _ground_ok(c) and not _over(c):
					return false
	return true


const CORNERS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]


func _ground_ok(c: Vector2i) -> bool:
	if world.plan != null and KINDS[kind]["medium"] == "ground" and not world.plan.ways.is_empty():
		var to := world.deck_at(c)
		var here := world.deck_at(world.cell_of(position))
		if level == 1 and here > 0:
			return to > 0                  # 고가 위: 난간을 못 넘어요
		if here > Highway.FOOT and here < Highway.FLAT:
			return to > 0                  # 비탈 위
		if to > Highway.FOOT and to < Highway.FLAT and (here == 0 or here >= Highway.FLAT):
			return false                   # 비탈의 옆벽과 고가 밑의 끝벽
	if not world.snares.is_empty() and level == 0 and KINDS[kind]["ram"] < 3.0 and KINDS[kind]["medium"] == "ground" and world.snares.get(c, {}).get("k", "") == "hedge":
		return false                       # 쇠 고슴도치에 걸려요. 장갑차와 전차는 밀고 가요
	var t := world.tile_at(c)
	match kind:
		"boat":
			return t == "~" or Boating.deck(world, c) or WorldMap.OPEN.contains(t) and world.depth_at(world.center_of(c)) > 0.3
		"plane":
			return t == "."
		"horse":
			if t == "F":
				return absf(speed) > 300.0 or world.tile_at(world.cell_of(position)) == "F"
	return WorldMap.OPEN.contains(t) or not world.slabs.is_empty() and Moat.garage(world, c, t)


## 지금 자리에서 앞뒤 끝이 이 칸에 걸쳐 있는지
func _over(c: Vector2i) -> bool:
	var r := radius()
	var end := reach_of()
	for k: float in [-1.0, 0.0, 1.0]:
		for off: Vector2 in CORNERS:
			if world.cell_of(position + heading * end * k + off * r * (0.7 if k != 0.0 else 1.0)) == c:
				return true
	return false


## 다른 세워 둔 탈것과 겹치는지. 이미 겹쳐 있던 칸은 빠져나올 수 있게 봐줘요.
func _hits_parked(pos: Vector2, way: Vector2) -> bool:
	var there: Dictionary = world.parked_up if level == 1 else world.parked
	if kind == "boat" or there.is_empty():
		return false
	var r := radius()
	var end := reach_of()
	for k: float in [-1.0, 0.0, 1.0] if end > 0.0 else [0.0]:
		for off: Vector2 in CORNERS:
			var c := world.cell_of(pos + way * end * k + off * r * (0.7 if k != 0.0 else 1.0))
			if there.has(c) and there[c] != self and there[c] != tow and not _over(c):
				if _crush(there[c]):
					continue
				return true
	return false


## 무한궤도 차는 세워 둔 차를 밟고 지나가요.
func _crush(other: Vehicle) -> bool:
	if KINDS[kind]["ram"] < 6.0 or absf(speed) < 60.0 or KINDS[other.kind].has("armor"):
		return false
	other.used = true
	other.damage(9999.0)
	other.update_parking()
	speed *= 0.7
	Sfx.play("break", position)
	get_tree().call_group("fx_shake", "shake", 6.0)
	return true


## 기동차의 엔진이 지금 낼 수 있는 빠르기. 기름과 엔진과 배터리가 있어야 해요 (railcar.gd)
func thrust(gas: float) -> float:
	var st: Dictionary = KINDS[kind]
	var why := ""
	if fuel <= 0.0:
		why = "연료가 떨어졌다"
	elif part("engine") <= 0.0:
		why = "엔진이 죽었다"
	elif part("battery") < 0.08 and absf(speed) < 5.0:
		why = "틱, 틱… 시동이 안 걸린다. 배터리가 나갔다"
	if why != "":
		if gas != 0.0 and not _need_told:
			_need_told = true
			rider.message.emit(why)
		return 0.0
	return float(st["speed"]) * Books.speed_factor(st["skill"], skill_level()) * lerpf(0.4, 1.0, minf(1.0, part("engine") * 2.0))


## 한 프레임 움직여요. 모는 방법:
##   gas = 1 (W: 앞으로), -1 (S: 브레이크, 멈춘 뒤에는 후진), 0 (손을 뗌)
##   steer = -1 (A: 왼쪽으로 꺾기), 1 (D: 오른쪽으로 꺾기)
## 후진할 때는 차 꽁무니가 꺾는 쪽으로 돌아요 (실제 차처럼 좌우가 반대로 느껴져요).
func step(delta: float, gas: float, steer: float) -> void:
	if kind in Railcar.KINDS:
		Railcar.step(self, delta, gas, steer)
		return
	var st: Dictionary = KINDS[kind]
	var skill: String = st["skill"]
	var lvl := skill_level()
	var top: float = st["speed"] * (Books.speed_factor(skill, lvl) if skill != "" else 1.0)
	var motor: bool = st["tank"] > 0.0 and not rowing()
	if kind == "boat" and rowing():
		top = st["speed"] * 0.3
	elif st["tank"] > 0.0 and fuel <= 0.0:
		top = 0.0
		if not _dry_told and gas != 0.0:
			_dry_told = true
			rider.message.emit("연료가 떨어졌다")
	if kind == "bicycle" and rider.exhausted:
		top *= 0.5
	if kind == "horse":
		wind = clampf(wind + delta * (-3.2 if absf(speed) > 330.0 else (3.0 if absf(speed) > 40.0 else 8.0)), 0.0, 100.0)
		if wind < 25.0:
			top *= lerpf(0.38, 1.0, wind / 25.0)
	if broken():
		top = 0.0
	if motor():
		# 엔진이 낡으면 힘이 빠지고, 타이어가 닳으면 미끄러지고, 배터리가 비면 시동이 안 걸려요.
		top *= lerpf(0.4, 1.0, minf(1.0, part("engine") * 2.0)) * lerpf(0.45, 1.0, minf(1.0, part("tires") * 2.5)) * Plating.drag(self)
		if part("engine") <= 0.0 or part("battery") < 0.08 and absf(speed) < 5.0:
			top = 0.0
			if gas != 0.0 and not _need_told:
				_need_told = true
				rider.message.emit("엔진이 죽었다" if part("engine") <= 0.0 else "틱, 틱… 시동이 안 걸린다. 배터리가 나갔다")
		if tow != null:
			top *= 0.78
	if lvl < int(st.get("need", 0)):
		top = 0.0
		if gas != 0.0 and not _need_told:
			_need_told = true
			rider.message.emit("이런 큰 차는 몰 줄 모른다. '%s %d권'까지 읽어야 한다" % [Books.SKILLS[skill]["book"], st["need"]])
	var min_speed := 0.0
	var back := top * 0.35          # 후진 최고 속도
	if st["medium"] == "air":
		if air and kind == "plane":
			min_speed = top * CRUISE_MIN
			back = 0.0
		elif not air:
			# 헬기는 땅에서 못 굴러가고, 비행기는 도로 위를 천천히 달려요.
			top = 0.0 if kind == "helicopter" else top * TAXI
			back = 0.0 if kind == "helicopter" else top * 0.3
	else:
		# 길이 아닌 곳에서는 느려요.
		var way := world.deck_at(world.cell_of(position))
		var under := world.tile_at(world.cell_of(position)) if level == 0 else "."
		if way > 0 and (level == 1 or way < Highway.FLAT) and motor:
			top *= Highway.BOOST           # 곧고 넓은 길
		if under == ",":
			top *= st["rough"]
		elif under == ":":
			top *= st["rough"] * 0.75
		# 물에 잠긴 길과 눈길. 물이 엔진까지 차면 서 버려요
		if st["medium"] == "ground":
			var depth := world.depth_at(position) if level == 0 else 0.0
			top *= 1.0 - 0.75 * depth
			if world.drift > 0.0 and world.roof_of(world.cell_of(position)) <= 0:
				top *= 1.0 - (0.62 if motor else 0.4) * world.drift
			if motor and depth > Storms.STALL and top > 0.0:
				_wear("engine", delta / 14.0)
				_wear("battery", delta / 9.0)
				if not _drown_told:
					_drown_told = true
					Sfx.play("wade", position, 2.0, 0.6)
					rider.message.emit("보닛 밑으로 물이 들어온다. 엔진이 꿀럭거린다")
			elif depth <= Storms.STALL * 0.6:
				_drown_told = false
		back = top * 0.35

	# 가속, 브레이크, 후진. 젖거나 눈 쌓인 길에서는 잘 안 서고 덜 꺾여요.
	var accel: float = st["accel"]
	if tow != null:
		accel *= 0.65
	var slick := (1.0 - 0.4 * world.rain) * (lerpf(0.55, 1.0, minf(1.0, part("tires") * 2.5)) if motor() else 1.0) if st["medium"] != "air" and st["medium"] != "water" else 1.0
	if gas > 0.0:
		speed = move_toward(speed, maxf(top, min_speed), accel * delta * (2.2 if speed < 0.0 else 1.0))
	elif gas < 0.0:
		if speed > maxf(min_speed, 15.0):
			speed = move_toward(speed, min_speed, accel * 2.4 * slick * delta)   # 브레이크
		else:
			speed = move_toward(speed, minf(-back, min_speed), accel * 0.7 * delta)   # 후진
	else:
		speed = move_toward(speed, min_speed, accel * 0.6 * delta)   # 손을 떼면 서서히 멈춰요
	if speed > top and gas >= 0.0 and top >= min_speed:
		speed = move_toward(speed, top, accel * 1.5 * delta)       # 풀밭에 들어서면 느려져요

	# 핸들: 달리고 있어야 꺾여요 (헬기는 제자리에서도 돌아요). 후진 중에는 반대로 돌아요.
	if steer != 0.0:
		var grip := clampf(absf(speed) / 220.0, 0.0, 1.0)
		if kind == "helicopter" and air:
			grip = 1.0
		elif kind == "bicycle":
			grip = clampf(absf(speed) / 90.0, 0.0, 1.0)
		if absf(speed) > 200.0:
			grip *= lerpf(1.0, slick, 0.6)
		var way := -1.0 if speed < 0.0 else 1.0
		var turned := heading.rotated(steer * way * st["turn"] * grip * delta)
		# 긴 차는 옆이 벽에 걸리면 그쪽으로 못 돌아요
		if reach_of() <= 0.0 or air or fits(position, turned):
			heading = turned

	if motor and top > 0.0:
		if gas != 0.0:
			fuel = maxf(0.0, fuel - delta * Books.fuel_factor(skill, lvl))
		elif air:
			fuel = maxf(0.0, fuel - delta * 0.5 * Books.fuel_factor(skill, lvl))   # 떠 있기만 해도 연료가 줄어요
	if kind == "bicycle" and gas != 0.0:
		rider.stamina = maxf(0.0, rider.stamina - 5.0 * delta)
		if rider.stamina <= 0.0:
			rider.exhausted = true

	# 움직이기: 막히면 벽을 따라 미끄러지고, 세게 박으면 탈것이 상해요.
	var before := position
	var move := heading * speed * delta
	if move != Vector2.ZERO:
		if _snagged(move):
			speed *= 0.4
		elif fits(position + move):
			position += move
		else:
			var hit := absf(speed)
			var wall := Carpentry.bump(world, position + move, heading, reach_of(), radius() * 0.8) if hit > 120.0 and not world.built.is_empty() else Carpentry.NONE
			if fits(position + Vector2(move.x, 0)):
				position.x += move.x
				speed *= 0.6
			elif fits(position + Vector2(0, move.y)):
				position.y += move.y
				speed *= 0.6
			else:
				speed = 0.0
			if wall != Carpentry.NONE:
				Carpentry.hit(world, wall, hit * 0.45)      # 벽을 들이받았어요
				Sfx.play("bash", position)
			if hit > 320.0:
				damage((hit - 320.0) * (0.25 if kind == "plane" else 0.06), "front")
				if motor():
					_wear("engine", (hit - 320.0) * 0.00012)
					_wear("tires", (hit - 320.0) * 0.00005 * Plating.tires(self))
				if kind != "horse":
					rider.message.emit("쿵! %s이(가) 상했다" % label())
				Sfx.play("bash" if kind != "horse" else "neigh", position)
				get_tree().call_group("fx_shake", "shake", 6.0)
	if level == 0 and not world.snares.is_empty():
		Snares.crush(self)
	var km := before.distance_to(position) * KM
	meter = odometer() + km
	trip += km
	if motor() and km > 0.0:
		var rough_road := world.tile_at(world.cell_of(position)) != "."
		_wear("tires", km / (90.0 if rough_road else 260.0) * Plating.tires(self))
		_wear("engine", km / (420.0 if tow == null else 260.0))
		drain(-delta / 320.0)
	_tread()
	pull()
	if kind == "boat":
		Boating.step(self)
	if not air and st["medium"] != "water":
		_ram(st)

	# 엔진 소리: 좀비가 듣고 몰려와요.
	if absf(speed) > 30.0 or air:
		_noise_t -= delta
		if _noise_t <= 0.0:
			_noise_t = 0.6
			var loud: float = 60.0 if (rowing() or kind == "bicycle") else st["noise"]
			world.make_noise(position, loud * (0.55 + 0.45 * minf(1.0, absf(speed) / maxf(1.0, st["speed"]))))
		_sound_t -= delta
		if _sound_t <= 0.0 and motor:
			_sound_t = 0.22 if air else 0.3
			Sfx.play("rotor" if air else "engine", null, -9.0)
		elif _sound_t <= 0.0 and kind == "horse":
			_sound_t = 0.34 if absf(speed) > 330.0 else 0.5
			Sfx.play("hoof", null, -4.0 if absf(speed) > 330.0 else -10.0)

	# 떠 있는데 연료가 떨어지면 그 자리에 떨어져요.
	if air and fuel <= 0.0:
		_fall()


## 달리다가 좀비를 치면 좀비가 다치고 탈것도 조금 상해요. 자전거로는 부딪히면 멈출 뿐이에요.
func _ram(st: Dictionary) -> void:
	var fast := absf(speed)
	if fast < 120.0:
		return
	var hit_at := 16.0 + radius()
	for a: Animal in Animal.targets(get_tree()):
		var big := float(a.info()["r"])
		if kind == "horse" and not a.rec.is_empty():
			continue                  # 말은 제 식구를 피해 가요
		if a.lift > 0.5 or level > 0 or gap_to(a.position) > 6.0 + big + radius():
			continue
		# 큰 짐승을 치면 차도 크게 상하고 휘청해요. 작은 것은 밟고 지나가요
		a.hurt(fast * 0.42 * maxf(0.3, st["ram"]), position, false)
		Sfx.play("hit", position)
		if big >= 8.0:
			damage(fast * 0.022 / maxf(0.5, st["ram"]), "front")
			speed *= 0.62 if st["ram"] < 1.6 else 0.9
			get_tree().call_group("fx_shake", "shake", 5.0)
			if a.is_in_group("prey"):
				a.push(position, 60.0, 0.6)
	var blades := Plating.on(self, "wheel") == "blades"
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.level != level:
			continue
		var near := gap_to(z.position)
		if near > hit_at:
			if blades and near < hit_at + 16.0:
				Plating.slash(self, z, fast)
			continue
		var ram: float = st["ram"] + (0.0 if st["ram"] <= 0.0 else Plating.ram(self))
		if ram <= 0.0:
			speed *= 0.3
			z.push(position, 40.0, 0.3)
			return
		z.hurt(fast * 0.22 * ram, position, false)
		z.push(position, 70.0 * ram, 0.5)
		var tough := 0.5 if skill_level() >= 3 else 1.0
		damage(3.0 * tough / ram, "front")
		speed *= maxf(Plating.keep(self), clampf(0.86 + (ram - 1.0) * 0.07, 0.86, 0.99) if ram >= 0.9 else 0.5)
		Sfx.play("hit", position)


## how = 어디로 받은 충격인지 (plating.gd의 자리). 비면 온몸으로
func damage(amount: float, how := "") -> void:
	hp -= Plating.soak(self, amount * float(KINDS[kind].get("armor", 1.0)), how)
	if hp <= 0.0:
		hp = 0.0
		speed = 0.0
		if rider != null and not air:
			if kind != "horse":
				rider.message.emit("%s이(가) 완전히 망가졌다" % label())
			rider.dismount()


## 처음 만난 차도 저마다 달린 거리가 있어요
func odometer() -> float:
	if meter < 0.0:
		meter = 2000.0 + absi(hash(id)) % 180000
	return meter


## 포나 기관포를 to(지도 자리)로 쏴요. 화면에 띄울 말을 돌려줘요.
func fire(to: Vector2) -> String:
	if not KINDS[kind].has("gun") or reload > 0.0 or broken():
		return ""
	var gun: Dictionary = GUNS[KINDS[kind]["gun"]]
	if shells <= 0:
		reload = 0.6
		Sfx.play("empty")
		return "포탄이 떨어졌다"
	var from := position + heading * float(KINDS[kind].get("mount", 0.0)) * WorldMap.TILE
	var way := to - from
	if way.length() < gun["near"]:
		reload = 0.6
		return "너무 가까워서 겨눌 수 없다"
	reload = gun["wait"]
	shells -= 1
	used = true
	var dir := way.normalized()
	aim = dir.angle()
	world.make_noise(position, gun["noise"])
	get_tree().call_group("fx_shake", "shake", 3.0 if gun["blast"] <= 0.0 else 12.0)
	if gun["blast"] <= 0.0:
		Sfx.play("rifle", position)
		_burst(from, dir.rotated(randf_range(-0.03, 0.03)), gun)
		return ""
	Sfx.play("cannon", position)
	var spot := from + dir * minf(way.length(), gun["reach"])
	if kind == "tank":
		spot = _first_wall(from, spot)      # 직사포는 건물에 막혀요. 자주포는 넘겨서 쏴요
	get_tree().call_group("fx_view", "muzzle", from + dir * 150.0, 46.0)
	Blast.drop(self, spot, gun["blast"], gun["damage"], gun["fly"])
	return ""


## 기관포 한 발: 그 줄에 있는 적 셋까지 맞아요
func _burst(from: Vector2, dir: Vector2, gun: Dictionary) -> void:
	var end := _first_wall(from, from + dir * float(gun["reach"]))
	var far := from.distance_to(end)
	var hits: Array = []
	for z: Node2D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders") + Animal.targets(get_tree()):
		var along := (z.position - from).dot(dir)
		if along > 0.0 and along < far and absf((z.position - from).cross(dir)) < 18.0 and z.get("level") == 0:
			hits.append([along, z])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(3, hits.size()):
		hits[i][1].call("hurt", gun["damage"], from)
	get_tree().call_group("fx_view", "tracer", from + dir * 90.0, end, 0.35)


func _first_wall(from: Vector2, to: Vector2) -> Vector2:
	var n := maxi(1, int(from.distance_to(to) / 20.0))
	for i in range(1, n + 1):
		var at := from.lerp(to, float(i) / n)
		if world.roof_of(world.cell_of(at)) > 0:
			return from.lerp(to, float(i - 1) / n)
	return to


## Space: 이륙하거나 착륙해요. 화면에 띄울 말을 돌려줘요.
func toggle_flight() -> String:
	var st: Dictionary = KINDS[kind]
	if st["medium"] != "air":
		return ""
	if not air:
		if skill_level() < 1:
			return "%s 조종법을 모른다. '%s 1권'을 찾아서 읽어야 한다" % [label(), Books.SKILLS[st["skill"]]["book"]]
		if broken():
			return "망가져서 뜰 수 없다"
		if fuel <= 0.0:
			return "연료가 없다"
		if kind == "plane" and speed < st["speed"] * Books.speed_factor("plane", skill_level()) * TAXI * 0.9:
			return "속도가 모자란다. 곧게 뻗은 도로나 활주로를 더 달려야 한다"
		air = true
		return "이륙!"
	# 내리기: 헬기는 빈 땅이나 평평한 지붕, 비행기는 도로 위에만 내려요.
	var floor_at := landing_level(position)
	if floor_at < 0:
		return "여기에는 내릴 수 없다 (%s)" % ("포장된 도로나 활주로에만 내린다" if kind == "plane" else "빈 땅이나 평평한 지붕 위에서 내린다")
	air = false
	level = floor_at
	if kind == "helicopter":
		speed = 0.0
	return "지붕에 내려앉았다" if level > 0 else "착륙했다"


## 떠 있다가 연료가 떨어졌을 때: 아래가 내릴 수 있는 곳이면 거칠게 내려앉고, 아니면 추락해요.
func _fall() -> void:
	var floor_at := landing_level(position)
	air = false
	level = maxi(0, floor_at)
	if floor_at >= 0:
		speed *= 0.5
		hp = maxf(1.0, hp - 40.0)
		rider.message.emit("연료가 떨어져서 거칠게 내려앉았다")
		rider.hurt(12.0, "", true)
		return
	# 가까운 빈 땅을 찾아 거기에 처박혀요.
	var here := world.cell_of(position)
	var spot := here
	var best := INF
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			var c := here + Vector2i(dx, dy)
			if world.is_open(c) and Vector2(dx, dy).length_squared() < best:
				best = Vector2(dx, dy).length_squared()
				spot = c
	position = world.center_of(spot)
	speed = 0.0
	hp = 0.0
	alt = 0.0
	var who := rider
	who.message.emit("연료가 떨어져서 추락했다!")
	get_tree().call_group("fx_shake", "shake", 14.0)
	Sfx.play("break", position)
	who.dismount()
	who.hurt(70.0, "", true)


## 연료통 하나를 넣어요. 넣었으면 true
func refuel() -> bool:
	var tank: float = KINDS[kind]["tank"]
	if tank <= 0.0 or fuel >= tank - 1.0:
		return false
	fuel = minf(tank, fuel + FUEL_PER_CAN)
	_dry_told = false
	used = true
	return true


func hp_pct() -> int:
	return ceili(hp / float(KINDS[kind]["hp"]) * 100.0)


func can_repair() -> bool:
	return hp < float(KINDS[kind]["hp"]) and not gone()


## 다음 수리 한 번에 드는 부품 수
func repair_cost() -> int:
	return WRECK_PARTS if broken() else 1


## 한 번 고쳐요. 부품은 부르는 쪽(player.gd)에서 내요.
func repair(k := 1.0) -> void:
	hp = minf(KINDS[kind]["hp"], hp + REPAIR_HP * k)
	fate = ""
	used = true


# ---------------------------------------------------------------- 짐칸

func trunk_cap() -> float:
	return KINDS[kind]["trunk"] + Plating.trunk(self)


func cargo_weight() -> float:
	var total := 0.0
	for item: String in cargo:
		total += cargo[item] * Gear.weight_of(item)
	return total


## 이 물건이 몇 개까지 더 들어가는지
func room_for(item: String) -> int:
	if (Gear.is_single(item) or item == "genny") and cargo.has(item):
		return 0
	return maxi(0, floori((trunk_cap() - cargo_weight()) / Gear.weight_of(item) + 0.001))


## 짐칸의 물건 수를 n만큼 바꿔요 (빼려면 음수).
func add_cargo(item: String, n: int) -> void:
	cargo[item] = int(cargo.get(item, 0)) + n
	if cargo[item] <= 0:
		cargo.erase(item)
		wear.erase(item)
	used = true


func to_record() -> Dictionary:
	return {"id": id, "kind": kind, "x": position.x, "y": position.y, "dir": heading.angle(),
		"fuel": fuel, "hp": hp, "air": air, "tint": tint, "cargo": cargo.duplicate(), "wear": wear.duplicate(), "level": level,
		"shells": shells, "meter": meter, "trip": trip, "keyed": keyed, "looked": looked,
		"cond": cond.duplicate(), "armor": armor.duplicate(true), "paint": paint, "art": art, "ink": ink, "mg": mg.duplicate(true), "taken": taken.duplicate(), "fitted": fitted, "water": water, "curtain": curtain, "stripped": stripped, "tow": tow_id, "fate": fate}


func from_record(d: Dictionary) -> void:
	id = String(d["id"])
	kind = String(d["kind"])
	position = Vector2(float(d["x"]), float(d["y"]))
	heading = Vector2.from_angle(float(d["dir"]))
	fuel = float(d["fuel"])
	hp = float(d["hp"])
	air = bool(d.get("air", false))
	alt = 1.0 if air else 0.0
	tint = int(d.get("tint", 0))
	level = int(d.get("level", 0))
	shells = int(d.get("shells", 0))
	meter = float(d.get("meter", -1.0))
	trip = float(d.get("trip", 0.0))
	keyed = bool(d.get("keyed", d.has("trip")))   # 예전 저장에서 타던 차는 열쇠가 있던 걸로 쳐요
	looked = bool(d.get("looked", keyed))
	aim = heading.angle()
	cond = {}
	for what: String in d.get("cond", {}):
		cond[what] = float(d["cond"][what])
	armor = Plating.load(d.get("armor", {}), int(d.get("plate", 0)), kind)
	paint = String(d.get("paint", ""))
	art = String(d.get("art", ""))
	ink = String(d.get("ink", ""))
	mg = Roofgun.load(d.get("mg", {}))
	taken = {}
	for what: String in d.get("taken", {}):
		taken[what] = true
	fitted = bool(d.get("fitted", false))
	water = float(d.get("water", 0.0))
	curtain = bool(d.get("curtain", false))
	stripped = int(d.get("stripped", 0))
	fate = String(d.get("fate", ""))
	tow_id = String(d.get("tow", ""))
	cargo = {}
	for item: String in d.get("cargo", {}):
		cargo[item] = int(d["cargo"][item])
	wear = {}
	for item: String in d.get("wear", {}):
		wear[item] = int(d["wear"][item])
