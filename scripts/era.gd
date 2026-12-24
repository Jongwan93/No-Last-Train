class_name Era
extends RefCounted
## 언제 시작하는지. 새로 시작할 때 골라요.
##  - first: 막차가 끊긴 날. 전기와 물이 아직 나오고, 거리는 비교적 비어 있지만 날마다 나빠져요.
##  - now: 열하루 뒤. 처음부터 있던 기본 이야기예요.
##  - later: 10년 뒤. 도시는 풀에 덮였고, 남은 것은 거의 다 누가 가져갔어요.
## 도시는 어느 쪽이든 해가 갈수록 풀에 덮여 가요 (growth).

const LIST: Array[Dictionary] = [
	{"id": "first", "name": "막차가 끊긴 날", "desc": "첫날이에요. 아직 불이 켜지고 물도 나와요. 하지만 날마다 나빠져요.",
		"date": "2027-10-14", "age": 0, "loot": 1.35},
	{"id": "now", "name": "열하루 뒤", "desc": "방송은 끊겼고 거리는 저들 차지예요.",
		"date": "2027-10-25", "age": 11, "loot": 1.0},
	{"id": "later", "name": "10년 뒤", "desc": "길은 풀숲이 됐고 차는 다 녹슬었어요. 남은 게 별로 없어요.",
		"date": "2037-05-03", "age": 3480, "loot": 0.55},
]
const MAINS := 9                  # 첫날부터 시작하면 이날까지 전기가 들어와요
const TAPS := 13                  # 물은 이날까지
const FULL := 3650.0              # 다 덮이는 데 걸리는 날

static var id := "now"
static var today := 1             # 오늘이 며칠째인지 (day_cycle.gd가 갱신해요. 구역을 만드는 다른 스레드에서도 읽어요)

## 첫 며칠의 재난 문자: [날, 그날의 때(초), 글]
const ALERTS: Array[Array] = [
	[1, 40.0, "[긴급재난문자] 전 노선 막차 운행이 중단되었습니다. 역사 안에 계신 분은 안내에 따라 즉시 나가 주십시오."],
	[1, 700.0, "[긴급재난문자] 원인 모를 폭력 사태 확산 중. 귀가하여 문을 잠그고 외출을 삼가십시오."],
	[1, 1900.0, "[긴급재난문자] 물린 사람과 접촉하지 마십시오. 가족이라도 격리하십시오."],
	[1, 3300.0, "[긴급재난문자] 오늘 20시부터 통행이 금지됩니다."],
	[2, 500.0, "[긴급재난문자] 응급실 진료가 중단되었습니다. 구급대 연결이 어렵습니다."],
	[2, 2300.0, "[긴급재난문자] 대피소가 모두 찼습니다. 집에 머무르십시오."],
	[3, 600.0, "[긴급재난문자] 강을 건너는 다리가 모두 통제됩니다."],
	[4, 900.0, "[긴급재난문자] 식수를 받아 두십시오. 정수장 근무자가 부족합니다."],
	[5, 1200.0, "[긴급재난문자] 군이 작전 중입니다. 창가에 서지 마십시오."],
	[7, 800.0, "[긴급재난문자] 전력 공급이 불안정합니다. 불필요한 등은 꺼"],
	[9, 1500.0, "[긴급재난문자] 이 문자를 받는 분은 답장해 주십시오. 아무나요."],
]


static func info() -> Dictionary:
	for e in LIST:
		if e["id"] == id:
			return e
	return LIST[1]


static func start_date() -> String:
	return info()["date"]


## 사태가 난 뒤로 며칠째인지
static func age(day: int) -> int:
	return int(info()["age"]) + day


## 도시가 풀에 덮인 정도 0 ~ 1. 처음 몇 해에 빨리 자라요
static func growth(day: int) -> float:
	return clampf((sqrt(age(day) / FULL) - 0.05) / 0.93, 0.0, 1.0)


## 살아남으려던 사람들의 흔적(traces.gd)이 생길 만큼 날이 지났는지. 첫날에는 아직 아무도 길을 막지 않았어요
static func traced() -> bool:
	return id != "first" or today >= 8


static func mains(day: int, clock: float) -> bool:
	return id == "first" and (day < MAINS or day == MAINS and clock < 5200.0)


static func taps(day: int) -> bool:
	return id == "first" and day <= TAPS


## 거리에 나와 있는 좀비가 얼마나 되는지 (1 = 평소)
static func crowd(day: int) -> float:
	return clampf(0.22 + 0.068 * day, 0.22, 1.0) if id == "first" else (0.8 if id == "later" else 1.0)


## 방송국과 특수 좀비가 보는 날짜
static func late(day: int) -> int:
	return day + (75 if id == "later" else 0)
