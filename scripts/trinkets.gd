class_name Trinkets
extends RefCounted
## 잡동사니. 쓸모는 거의 없지만 누군가 살던 집이라면 있어야 할 것들이에요. 물건 표는 items.gd에 있고("junk"), 어디서 나오는지와 몇 가지 쓰임이 여기 있어요.
## F를 누르고 있어서 한꺼번에 챙길 때는 놔두고, 뒤지기 창에서 골라 집을 때만 가방에 들어와요.

## 통의 종류마다 [하나라도 나올 비율, 나올 만한 것들]
const ODDS := {
	"kitchen": [0.7, ["spoon", "spoon", "mug", "mug", "flyer", "keyring"]],
	"food": [0.3, ["spoon", "mug", "flyer"]],
	"snack": [0.2, ["flyer", "keyring"]],
	"desk": [0.75, ["pencil", "pencil", "pencil", "photo", "flyer", "magazine", "deck", "keyring", "wallet", "marbles"]],
	"books": [0.5, ["magazine", "magazine", "magazine", "photo", "deck", "pencil"]],
	"clothes": [0.6, ["wallet", "comb", "comb", "thimble", "photo", "teddy", "keyring", "marbles"]],
	"medicine": [0.6, ["toothbrush", "toothbrush", "comb", "mug"]],
	"locker": [0.5, ["wallet", "comb", "photo", "deck", "magazine", "keyring"]],
	"seat": [0.25, ["flyer", "magazine", "keyring", "teddy"]],
	"goods": [0.35, ["flyer", "magazine", "deck", "toothbrush", "teddy", "marbles"]],
	"cash": [0.5, ["pencil", "flyer", "keyring"]],
	"tools": [0.2, ["pencil", "keyring"]],
	"parts": [0.2, ["pencil", "flyer", "keyring"]],
}
const POCKET := ["wallet", "wallet", "keyring", "keyring", "photo", "comb", "flyer", "pencil", "deck"]     # 죽은 사람의 주머니

const PHOTOS := ["바닷가에서 셋이 웃고 있다. 뒷면에 '여름, 처음 본 바다'라고 적혀 있다", "생일 케이크 앞이다. 초가 일곱 개다", "졸업식 날이다. 꽃다발이 얼굴보다 크다",
	"개 한 마리만 찍혀 있다. 꼬리 쪽이 흔들렸다", "네 사람이 서 있는데 한 사람의 얼굴만 긁어 놓았다", "흐릿한 아기 사진이다. 뒷면에 몸무게가 적혀 있다"]
const FLYERS := ["'새로 연 국숫집, 첫 주 반값.' 날짜가 그날이다", "'고양이를 찾습니다.' 연락처 쪽이 다 뜯겨 나갔다", "'가까운 대피소를 확인하세요.' 누가 뒷면에 '거긴 이미 늦었다'고 썼다",
	"'막차 시간이 바뀝니다.' 이제는 아무 소용이 없다", "'기침이 나면 집에 머무르세요.' 웃는 그림이 그려져 있다", "'방 있음. 조용한 동네.' 지금은 정말 조용하다"]


static func is_junk(id: String) -> bool:
	return Items.LIST.has(id) and Items.LIST[id].get("junk", false)


## rng는 읽기만 해요 (items.gd의 add_loot와 같은 까닭이에요)
static func add(items: Dictionary, rng: RandomNumberGenerator, kind: String) -> void:
	if not ODDS.has(kind):
		return
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, kind, "odds"])
	var chance: float = ODDS[kind][0]
	while own.randf() < chance:
		var id: String = ODDS[kind][1][own.randi_range(0, ODDS[kind][1].size() - 1)]
		items[id] = items.get(id, 0) + 1
		chance *= 0.45


## 잡동사니만 골라내요 (items에서는 빠져요)
static func sift(items: Dictionary) -> Dictionary:
	var out := {}
	for id: String in items.keys():
		if is_junk(id):
			out[id] = items[id]
			items.erase(id)
	return out


static func all_junk(items: Dictionary) -> bool:
	for id: String in items:
		if not is_junk(id):
			return false
	return true


## 소지품 창의 쓰기 단추
static func use(p: Player, id: String) -> String:
	match id:
		"photo":
			return PHOTOS.pick_random()
		"flyer":
			return FLYERS.pick_random()
		"wallet":
			p.add_item(id, -1)
			var cash := randi_range(2, 24) if randf() < 0.75 else 0
			if cash > 0:
				p.money += cash
				Sfx.play("coin", p.position)
			if randf() < 0.3:
				p.add_item("photo", 1)
				return "지폐 %d원과 접힌 사진이 나왔다" % cash if cash > 0 else "돈은 없고 접힌 사진만 나왔다"
			return "지폐가 %d원 들었다. 신분증의 얼굴은 보지 않았다" % cash if cash > 0 else "영수증뿐이다"
		"teddy":
			p.vit.stress = maxf(0.0, p.vit.stress - 12.0)
			p.vit.cheer(p.vit.gloom * 0.05)
			return "한쪽 눈이 떨어졌다. 그래도 안고 있으면 조금 낫다"
		"deck":
			if p.busy_hands():
				return ""
			p.begin_chore(14.0, func() -> void:
				p.vit.cheer(2.0 + p.vit.gloom * 0.14)
				p.message.emit("혼자 하는 카드놀이가 %s" % ["딱 떨어졌다", "마지막 석 장에서 막혔다", "끝났다. 한 장이 모자랐다"].pick_random()), "page")
			return "패를 펼쳤다"
		"magazine":
			if p.busy_hands():
				return ""
			p.begin_chore(10.0, func() -> void:
				p.add_item(id, -1)
				p.add_item("paper", 2)
				p.vit.cheer(3.0 + p.vit.gloom * 0.12)
				p.message.emit("다 읽었다. 그때는 이런 게 걱정거리였다. 종이는 챙겨 뒀다"), "page")
			return "잡지를 폈다"
	return ""
