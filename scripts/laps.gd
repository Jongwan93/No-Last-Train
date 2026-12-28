class_name Laps
extends Node
## 경주장(speedway.gd)에서 차로 한 바퀴를 돌면 시간을 재요. 화면에 시계를 띄우지 않고, 출발선을 지날 때 한마디로 알려 줘요.
## 지름길을 막으려고 트랙을 여덟 토막으로 나누어, 차례대로 다 지나야 한 바퀴로 쳐요. 가장 빠른 기록은 순위 기둥에 떠요.

const PARTS := 8
const OFF := 26.0                  # 선에서 이만큼 벗어나면 그 바퀴는 무효예요 (칸)

static var best := {}              # 경주장 번호 → 가장 빠른 한 바퀴 (초)

var main: Node
var world: WorldMap
var player: Player
var runs := 0                      # 지금까지 돈 바퀴
var _n := -1                       # 달리는 경주장. -1이면 재고 있지 않아요
var _part := 0                     # 지금까지 차례대로 지난 토막
var _clock := 0.0
var _last := 0.0


func _process(delta: float) -> void:
	step(delta)


## 한 바퀴를 다 돌았으면 걸린 시간, 아니면 0
func step(delta: float) -> float:
	var car: Vehicle = player.vehicle
	if car == null or world.plan == null or car.air or player.position.y < 0.0:
		_n = -1
		return 0.0
	var one: Dictionary = world.plan.venues.get(world.sector_key(world.cell_of(player.position)), {})
	if one.get("kind", "") != "race":
		_n = -1
		return 0.0
	var n: int = one["n"]
	var w := Speedway.way(n)
	var at := player.position / WorldMap.TILE - Vector2(one["at"]) * 64.0
	var q := Speedway.near(w, at)
	var s := fposmod(q.y - float(w["start"]), float(w["long"])) / float(w["long"])
	var was := _last
	_last = s
	if absf(q.x) > OFF:
		_n = -1
		return 0.0
	var crossed := was > 0.8 and s < 0.2
	if _n != n:
		if crossed and absf(q.x) < float(Speedway.TRACKS[n]["half"]) + 2.0:      # 출발
			_n = n
			_part = 0
			_clock = 0.0
		return 0.0
	_clock += delta
	if crossed:
		var took := _clock
		var whole := _part == PARTS - 1
		_part = 0
		_clock = 0.0
		if whole:
			_tell(n, took)
			return took
	elif int(s * PARTS) == _part + 1:
		_part += 1
	return 0.0


func _tell(n: int, took: float) -> void:
	runs += 1
	var old: float = best.get(n, 0.0)
	var time := "%d분 %d초" % [int(took) / 60, int(took) % 60] if took >= 60.0 else "%d초" % int(took)
	if old <= 0.0 or took < old:
		best[n] = took
		player.vit.cheer(14.0 if old <= 0.0 else 8.0)
		player.message.emit("한 바퀴 %s. %s" % [time, "빈 관중석이 박수를 치는 것 같다" if old <= 0.0 else "지금까지 가장 빠르다"])
	else:
		player.message.emit("한 바퀴 %s. 가장 빨랐을 때보다 %d초 늦다" % [time, maxi(1, roundi(took - old))])


func to_save() -> Dictionary:
	return {"best": [best.get(0, 0.0), best.get(1, 0.0)], "runs": runs}


func from_save(d: Dictionary) -> void:
	best = {}
	var list: Array = d.get("best", [0.0, 0.0])
	for i in list.size():
		if float(list[i]) > 0.0:
			best[i] = float(list[i])
	runs = int(d.get("runs", 0))
	_n = -1
