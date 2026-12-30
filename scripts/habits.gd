class_name Habits
extends RefCounted
## 살아온 대로 몸과 마음이 바뀌어요. 같은 일을 오래 하면 특성이 붙고, 어떤 것은 떨어져 나가기도 해요.

## key가 at만큼 쌓이면 trait가 붙어요. drop이 있으면 그 특성은 떨어져요
const RULES: Array[Dictionary] = [
	{"key": "melee", "at": 120.0, "trait": "hardened", "say": "손바닥에 굳은살이 박였다. 이제 맞히는 법을 안다"},
	{"key": "kills", "at": 300.0, "trait": "numb", "drop": "jumpy", "say": "이제 저들을 봐도 별로 놀라지 않는다"},
	{"key": "sprint", "at": 1500.0, "trait": "lungs", "say": "예전만큼 숨이 차지 않는다"},
	{"key": "search", "at": 160.0, "trait": "scavenger", "say": "어디에 뭐가 있을지 손이 먼저 안다"},
	{"key": "hurt", "at": 420.0, "trait": "scarred", "say": "온몸이 흉터다. 웬만한 건 아프지도 않다"},
	{"key": "cook", "at": 35.0, "trait": "good_cook", "say": "이제 눈감고도 간을 맞춘다"},
	{"key": "farm", "at": 40.0, "trait": "green_thumb", "say": "흙만 만져 봐도 목마른지 안다"},
	{"key": "belly", "at": 5.0, "trait": "iron_belly", "say": "배 속이 단단해진 것 같다"},
	{"key": "drink", "at": 14.0, "trait": "drinker", "say": "술 생각이 자꾸 난다"},
	{"key": "play", "at": 70.0, "trait": "musician", "say": "손끝에서 제법 노래 같은 게 나온다"},
	{"key": "sad", "at": 2600.0, "trait": "downcast", "say": "웃는 법을 잊은 것 같다"},
	{"key": "glad", "at": 3600.0, "trait": "", "drop": "downcast", "say": "오랜만에 콧노래가 나왔다"},
	{"key": "fear", "at": 420.0, "trait": "jumpy", "unless": "numb", "say": "작은 소리에도 심장이 내려앉는다"},
	{"key": "dry", "at": 40000.0, "trait": "", "drop": "drinker", "say": "술 생각이 안 난 지 꽤 됐다"},
]

var p: Player
var n := {}


func add(key: String, v: float = 1.0) -> void:
	n[key] = n.get(key, 0.0) + v
	if key == "drink":
		n["dry"] = 0.0
	elif key == "sad":
		n["glad"] = 0.0
	for r in RULES:
		if r["key"] != key or n[key] < r["at"]:
			continue
		var gain: String = r["trait"]
		var drop: String = r.get("drop", "")
		var ok := gain != "" and not p.traits.has(gain) and not p.traits.has(r.get("unless", "-"))
		if ok:
			p.traits.append(gain)
		if drop != "" and p.traits.has(drop):
			p.traits.erase(drop)
			n[{"downcast": "sad", "drinker": "drink", "jumpy": "fear"}[drop]] = 0.0
			ok = true
		if ok:
			p.refresh_perks()
			var id := gain if gain != "" else drop
			p.felt.emit("t_" + id, Traits.LIST[id]["name"] if gain != "" else "", r["say"])
			Sfx.play("levelup", p.position, -6.0)


func from_save(d: Dictionary) -> void:
	n = {}
	for k: String in d:
		n[k] = float(d[k])
