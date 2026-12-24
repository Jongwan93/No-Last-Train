class_name Ask
extends RefCounted
## 고르는 창 하나. 잠긴 문, 쓰러진 시체, 라디오처럼 "옆에 있는 것에 할 수 있는 일"을 번호로 보여 줘요.
## main.gd의 open_ask()로 띄워요. 글로 된 다른 창처럼 게임을 멈추지 않고, 한 번에 하나만 떠요.

var main: Node
var player: Player
var world: WorldMap
var done := false                 # true로 두면 창이 닫혀요


## 창에 적을 글. 첫 줄이 제목이고, "  1   글" 꼴의 줄은 눌러서도 골라요
func text() -> String:
	return ""


## 번호(0~9)를 눌렀을 때. 보여 줄 말을 돌려줘요
func pressed(_n: int, _shift: bool) -> String:
	return ""


## 화살표(-1 왼쪽, 1 오른쪽)를 눌렀을 때
func turned(_way: int) -> void:
	pass


## 창이 떠 있어도 되는지. 멀어지면 false를 돌려줘서 닫아요
func alive() -> bool:
	return true


## 글 도우미: 할 수 있는 일들을 번호 붙은 줄로. acts = [[글, 하는 일(Callable), 덧붙이는 말]]
static func list(acts: Array) -> Array[String]:
	var out: Array[String] = []
	for i in acts.size():
		out.append("  %d   %s" % [(i + 1) % 10, acts[i][0]])
		if acts[i].size() > 2 and acts[i][2] != "":
			out.append("        " + acts[i][2])
	return out
