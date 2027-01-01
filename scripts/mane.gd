class_name Mane
extends RefCounted
## 머리 모양들. 이름은 거리의 작은 사람(Art)과 창의 큰 사람(Figure)이 같이 써요.
## 그림은 tools/art의 bake_people.gd(작은 것)와 figure.gdshader(큰 것)에서 만들어요

## step = 길이 (tailor.gd의 hair_step: 1 짧은 머리, 2 귀를 덮는 머리, 3 어깨를 넘는 머리), long = 자른 다음의 길이, tied = 묶은 머리라 잡히지 않아요
const LIST := {
	"h_buzz": {"name": "바짝 민 머리", "step": 1, "long": 0.4}, "h_crop": {"name": "짧게 내린 머리", "step": 1, "long": 0.7},
	"h_comma": {"name": "쉼표 머리", "step": 1, "long": 1.2}, "h_quiff": {"name": "넘긴 머리", "step": 1, "long": 1.1},
	"h_part": {"name": "가르마 머리", "step": 1, "long": 1.4}, "h_curl": {"name": "곱슬머리", "step": 1, "long": 1.3},
	"h_shag": {"name": "울프컷", "step": 2, "long": 1.9}, "h_bob": {"name": "단발", "step": 2, "long": 2.0},
	"h_bang": {"name": "앞머리 단발", "step": 2, "long": 2.0}, "h_perm": {"name": "물결 단발", "step": 2, "long": 2.2},
	"h_long": {"name": "긴 생머리", "step": 3, "long": 2.8}, "h_wave": {"name": "긴 물결 머리", "step": 3, "long": 2.8},
	"h_half": {"name": "반묶음", "step": 3, "long": 2.7}, "h_pony": {"name": "높이 묶은 머리", "step": 3, "long": 2.6, "tied": true},
	"h_bun": {"name": "틀어 올린 머리", "step": 3, "long": 2.6, "tied": true}, "h_braid": {"name": "땋은 머리", "step": 3, "long": 2.7, "tied": true},
}
const TALL: Array[String] = ["h_comma", "h_quiff", "h_part", "h_curl", "h_bun"]      # 모자 밑에서는 눌려요


static func tied(id: String) -> bool:
	return LIST.get(id, {}).get("tied", false)


static func under(id: String) -> String:
	return "h_crop" if id in TALL else id


## 고른 모양이 지금 길이와 맞으면 그것, 아니면 그 길이의 수수한 모양
static func of(p: Player) -> String:
	var step := Tailor.hair_step(p)
	if LIST.has(p.mane) and LIST[p.mane]["step"] == step and (step > 1 or p.hair < LIST[p.mane]["long"] + 0.6):      # 바짝 민 머리는 자라면 모양이 바뀌어요
		return p.mane
	match step:
		0: return ""
		1: return "h_buzz" if p.hair < 0.5 else ("h_crop" if p.hair < 0.75 or p.lady else "h_quiff")
		2: return "h_bob" if p.lady else "h_shag"
	return "h_long"


## 이 모양으로 잘라요
static func cut(p: Player, id: String) -> void:
	p.mane = id
	p.hair = LIST[id]["long"] if id != "" else 0.0
