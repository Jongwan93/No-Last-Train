class_name Folk
extends RefCounted
## 산 사람의 생김새: 몸(남자, 여자)과 머리 모양, 살색과 머리색. salt = 사람마다 다른 수
## 그림은 tools/art의 bake_people.gd와 folk.py가 만들어요. 몸은 민머리고, 머리 모양을 그 위에 겹쳐 그려요

const BODIES: Array[String] = ["human", "woman"]
const MOPS := {"human": ["h_quiff", "h_crop", "h_comma", "h_part", "h_curl", "h_shag", "h_crop", "h_buzz"],
	"woman": ["h_long", "h_bob", "h_pony", "h_wave", "h_bang", "h_half", "h_perm", "h_bun", "h_braid", "h_shag"]}
const SKINS: Array[Color] = [Color("e2b698"), Color("d6a584"), Color("c69272"), Color("e8c2a6"), Color("a87454"), Color("d9ad90"), Color("7f5540")]
const HAIRS: Array[Color] = [Color("3a2a20"), Color("5a3f2a"), Color("2a2322"), Color("7d5a38"), Color("8c4a2c"), Color("b08a55"), Color("6f6c69")]
const SMALL := 0.965              # 여자는 조금 작아요


static func body(salt: int) -> String:
	return BODIES[_mix(salt, 3) & 1]


static func mop(salt: int, b := "") -> String:
	var all: Array = MOPS[b if b != "" else body(salt)]
	return all[_mix(salt, 11) % all.size()]


static func skin(salt: int) -> Color:
	return SKINS[_mix(salt, 5) % SKINS.size()]


static func hair(salt: int) -> Color:
	return HAIRS[_mix(salt, 7) % HAIRS.size()]


## 겹쳐 그릴 그림들: 몸, 가방, 머리, 모자, 손에 든 것
static func who(salt: int, pack := false, hat := false, held := []) -> Array:
	var b := body(salt)
	var out: Array = [b]
	if pack:
		out.append("pack")
	out.append(Mane.under(mop(salt, b)) if hat else mop(salt, b))
	if hat:
		out.append("hat")
	out.append_array(held)
	return out


static func _mix(salt: int, k: int) -> int:
	return absi(hash(salt * 31 + k))
