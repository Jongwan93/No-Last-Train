class_name Loud
extends RefCounted
## 소리마다 귀에 들려야 하는 크기 (dB). 파일마다 녹음된 크기가 제각각이라, 잰 값(assets/sound/levels.json, tools/sound/levels.py)과의 차이만큼 키우거나 줄여서 틀어요.
## 새 소리를 더하면 여기에 한 줄 적고 levels.py를 다시 돌려요. 부르는 쪽의 db는 그 자리의 사정(멀다, 살살 한다)만 나타내요.

const COMMON := -23.0
const LEVEL := {
	# 터지고 쏘는 것: 가장 커요
	"boom": -7.5, "cannon": -7.5, "launch": -9.0, "shotgun": -9.0, "rifle": -9.5, "gunshot": -10.5, "coil": -12.0, "seeker": -14.0, "zap": -14.0, "thunder": -11.0,
	# 멀리까지 들리라고 내는 것
	"airhorn": -12.0, "horn": -14.0, "siren": -15.0, "toll": -15.0, "whistle": -16.0, "ring": -19.0, "blackout": -18.0,
	# 저들의 목소리
	"screech": -13.0, "roar": -12.5, "pounce": -15.0, "lunge": -16.5, "alert": -17.0, "zdie": -18.5, "cry": -17.5, "groan": -19.5, "gurgle": -20.0, "wheeze": -21.0,
	# 사람의 목소리
	"shout": -16.0, "hurt": -18.0, "death": -16.0, "cough": -21.0, "sneeze": -20.0, "chatter": -20.0, "pant": -24.0,
	# 때리고 부수는 것
	"stomp": -15.5, "break": -16.0, "glass": -16.0, "bash": -17.0, "hit": -17.5, "crack": -17.5, "trap": -17.0, "clang": -18.0, "gore": -18.5, "bite": -19.0, "thud": -20.0, "shove": -20.5, "swing": -22.0, "land": -21.0,
	"squelch": -22.0, "spit": -18.0, "frost": -17.0, "hammer": -19.5, "snap": -20.0, "cans": -17.0, "clatter": -19.0, "bow": -20.0, "xbow": -19.0, "nock": -27.0, "reload": -21.5, "empty": -24.0,
	# 짐승
	"lion": -13.5, "trumpet": -14.5, "scream": -15.5, "bark": -17.5, "growl": -19.0, "neigh": -18.0, "moo": -19.0, "squeal": -19.0, "rooster": -19.0, "yelp": -19.5, "snort": -21.0, "baa": -21.0, "oink": -22.0, "meow": -22.0,
	"whine": -23.0, "caw": -21.0, "hiss": -23.0, "cluck": -24.0, "coo": -26.0, "squeak": -26.0, "chirp": -27.0, "hoof": -22.0, "wade": -22.0, "flap": -24.0, "bird0": -18.0, "bird1": -18.0,
	# 문과 차
	"door": -21.0, "creak": -23.5, "clack": -21.0, "rattle": -21.0, "pry": -21.0, "liftdoor": -22.0, "cardoor": -19.0, "carlatch": -23.0, "carslide": -20.0, "engine": -20.0, "rotor": -17.0, "drone": -19.0,
	# 손으로 하는 자잘한 일
	"climb": -24.0, "rustle": -25.0, "wire": -25.0, "crackle": -23.0, "sizzle": -23.0, "spray": -20.0, "splash": -21.0, "gulp": -23.0, "chew": -25.0, "drip": -27.0, "write": -27.0, "page": -25.0, "drag": -23.0,
	"strum": -19.0, "harmonica": -19.0, "static": -22.0, "whoosh": -19.0, "needle": -24.0, "quiet": -25.0, "click": -22.0,
	# 발소리. 달리면 이만큼이고, 걸으면 부르는 쪽에서 줄여요
	"step": -25.0, "step_grass": -25.0, "step_wood": -24.5, "step_snow": -25.0,
	# 화면에서 나는 것
	"ui": -28.0, "tick": -28.0, "pickup": -25.5, "coin": -25.0, "levelup": -22.5, "bell": -23.0, "ding": -22.0, "notice": -20.0,
	# 먼 데서 들리는 것
	"far": -17.0, "far_scream": -18.0, "far_shots": -18.0, "far_dog": -19.0, "far_metal": -19.0, "far_door": -20.0, "far_siren": -18.0, "night": -18.0,
}

static var _heard := {}


## 이 소리의 이 파일을 몇 dB 키우거나 줄여야 하는지
static func trim(sound: String, file: String) -> float:
	if _heard.is_empty():
		var path := Sfx.DIR + "levels.json"
		_heard = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {"": 0.0}
	if not _heard.has(file):
		return 0.0
	return clampf(float(LEVEL.get(sound, COMMON)) - float(_heard[file]), -24.0, 14.0)
