class_name Books
extends RefCounted
## 탈것 숙련도와 교본.
## 탈것 기술은 기술 포인트로 배우지 않아요. 돌아다니다 교본을 찾아서(주로 책장) 읽으면 숙련도가 올라요.
## 교본은 1권 → 2권 → 3권 순서로 읽어야 하고, 읽는 데 시간이 걸려요 (K키, 멈춰 서 있어야 해요).
## 죽으면 숙련도도 그 사람과 함께 사라져요.

const ORDER: Array[String] = ["drive", "bike", "sail", "heli", "plane"]
const SKILLS := {
	"drive": {"name": "운전", "book": "운전 교본",
		"levels": ["교본 없이도 몰 수는 있지만 서툴러요 (속도 60%, 연료 1.5배)", "속도 80%, 연료 1.2배", "제 속도를 내요", "속도 110%, 연료 15% 절약, 좀비를 치어도 차가 덜 상해요"]},
	"bike": {"name": "오토바이", "book": "오토바이 주행 교본",
		"levels": ["교본 없이도 탈 수는 있지만 서툴러요 (속도 60%, 연료 1.5배)", "속도 80%, 연료 1.2배", "제 속도를 내요", "속도 110%, 연료 15% 절약"]},
	"sail": {"name": "항해", "book": "소형 선박 조종 교본",
		"levels": ["노만 저을 수 있어요 (느리지만 조용하고 연료가 안 들어요)", "모터를 쓸 수 있어요", "속도 115%, 연료 20% 절약", "속도 130%, 연료 35% 절약"]},
	"heli": {"name": "헬기 조종", "book": "헬기 조종 교본",
		"levels": ["조종할 수 없어요", "이륙과 착륙을 할 수 있어요", "속도 115%, 연료 20% 절약", "속도 130%, 연료 35% 절약"]},
	"plane": {"name": "비행기 조종", "book": "경비행기 조종 교본",
		"levels": ["조종할 수 없어요", "이륙과 착륙을 할 수 있어요", "속도 115%, 연료 20% 절약", "속도 130%, 연료 35% 절약"]},
}
const MAX_LEVEL := 3
const READ_TIME: Array[float] = [45.0, 90.0, 150.0]   # 1, 2, 3권을 읽는 데 걸리는 시간(초)
## 책장에서 교본이 나올 때 어떤 책이 나오는지 (숫자가 클수록 흔해요). 헬기와 비행기 교본은 귀해요.
const DROPS: Array = [
	["drive1", 30], ["bike1", 22], ["sail1", 18], ["heli1", 6], ["plane1", 5],
	["drive2", 10], ["bike2", 8], ["sail2", 7], ["heli2", 3], ["plane2", 3],
	["drive3", 4], ["bike3", 3], ["sail3", 3], ["heli3", 1], ["plane3", 1],
]


## "drive2" → ["drive", 2]
static func parse(id: String) -> Array:
	return [id.substr(0, id.length() - 1), int(id.substr(id.length() - 1))]


static func title(id: String) -> String:
	var p := parse(id)
	return "%s %d권" % [SKILLS[p[0]]["book"], p[1]]


static func roll(rng: RandomNumberGenerator) -> String:
	var total := 0
	for d: Array in DROPS:
		total += d[1]
	var pick := rng.randi_range(1, total)
	for d: Array in DROPS:
		pick -= d[1]
		if pick <= 0:
			return d[0]
	return "drive1"


## 숙련도에 따른 속도 배율 (0이면 못 몰아요)
static func speed_factor(skill: String, level: int) -> float:
	match skill:
		"drive", "bike": return [0.6, 0.8, 1.0, 1.1][level]
		"sail": return [0.3, 1.0, 1.15, 1.3][level]
		"heli", "plane": return [0.0, 1.0, 1.15, 1.3][level]
	return 1.0


## 숙련도에 따른 연료 소모 배율
static func fuel_factor(skill: String, level: int) -> float:
	match skill:
		"drive", "bike": return [1.5, 1.2, 1.0, 0.85][level]
		"sail", "heli", "plane": return [1.0, 1.0, 0.8, 0.65][level]
	return 1.0
