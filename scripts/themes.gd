class_name Themes
extends RefCounted
## 도시의 명물 이름 → [폭, 깊이, 높이(픽셀)]. tools/art/town_props.gd가 이 크기로 구워요
const SIZE := {
	# 기차와 역 (railway.gd, stations.gd)
	"coacha": [18, 2, 108], "coachb": [18, 2, 108], "coachc": [18, 2, 108], "expresscar": [18, 2, 104], "expressnose": [18, 2, 104], "expresstail": [18, 2, 104], "locoa": [14, 2, 118], "locob": [14, 2, 118],
	"cth0": [20, 2, 128], "ctc0": [20, 2, 128], "cth1": [20, 2, 140], "ctc1": [20, 2, 108], "cth2": [20, 2, 128], "ctc2": [20, 2, 128], "cth3": [20, 2, 140], "ctc3": [20, 2, 108], "cth4": [20, 2, 117], "ctc4": [20, 2, 127], "cth5": [20, 2, 106], "ctc5": [20, 2, 106], "cth6": [20, 2, 106], "ctc6": [20, 2, 106], "cth7": [20, 2, 106], "ctc7": [20, 2, 106], "cth8": [20, 2, 117], "ctc8": [20, 2, 108], "cth9": [20, 2, 106], "ctc9": [20, 2, 106],
	"freightbox": [9, 2, 108], "tankcar": [9, 2, 112], "hopper": [9, 2, 112], "buffer": [2, 1, 44], "railsignal": [1, 1, 202], "levelgate": [1, 1, 142], "telegraph": [1, 1, 216], "truss": [12, 1, 154],
	"platbench": [5, 2, 44], "platsign": [4, 2, 106], "platclock": [2, 2, 154], "plazaclock": [4, 4, 316], "haltsign": [5, 1, 94], "signalbox": [4, 5, 202], "railtank": [4, 4, 246],
	"bigboard": [12, 1, 214], "ticketwall": [8, 2, 126], "infodesk": [6, 6, 206], "railshopa": [6, 4, 122], "railshopb": [6, 4, 122], "railshopc": [6, 4, 122],
	# 역의 시계탑과 광장 (clocks.gd)
	"clk0": [12, 12, 1350], "clk1": [12, 12, 1475], "clk2": [12, 12, 1250], "clk3": [12, 12, 1280], "clk4": [12, 12, 1190], "clk5": [12, 12, 1350], "clk6": [12, 12, 915], "clk7": [12, 12, 1285], "clk8": [12, 12, 1355], "clk9": [12, 12, 1295],
	"ht0": [5, 5, 460], "ht1": [5, 5, 445], "ht2": [5, 5, 410], "ht3": [5, 5, 435], "ht4": [5, 5, 412], "ht5": [5, 5, 410], "ht6": [5, 5, 415], "ht7": [5, 5, 405], "ht8": [5, 5, 440], "ht9": [5, 5, 400],
	"pzgrand": [14, 14, 305], "pziron": [10, 10, 220], "pzpool": [16, 5, 52], "pzgear": [8, 6, 250], "pzrock": [10, 8, 260], "pzneon": [12, 12, 172], "pzorb": [10, 10, 255], "pzsail": [10, 8, 250], "pzlotus": [12, 8, 150],
	"pzbed0": [5, 3, 34], "pzbed1": [5, 3, 34], "pzbed2": [5, 3, 34], "pzlamp": [2, 2, 216], "pzbench": [6, 1, 26],
	# 절의 해태와 돌탑, 다리, 등 (temple.gd)
	"haetae": [4, 4, 240], "pgmir": [10, 10, 660], "pgsk": [6, 6, 510], "pgda": [7, 7, 430], "pgjn": [5, 5, 480], "cairn": [2, 2, 112], "turtlestele": [4, 4, 226], "giwawall": [8, 1, 82], "bridgeside0": [16, 2, 106], "bridgeside1": [16, 2, 106], "stonerail": [4, 1, 45],
	# 도시마다 하나씩 있는 랜드마크 (icons.gd)
	"mkneedle": [16, 16, 1920], "mkmill": [16, 16, 1190], "mkfurnace": [26, 14, 1070], "mkwheel": [38, 8, 1500], "mkdome": [22, 22, 770], "mklight": [18, 18, 1595], "mklyre": [8, 5, 425], "mkshell": [22, 14, 620], "mkboot": [13, 9, 660], "mkswan": [10, 7, 400], "mkwater": [18, 6, 690], "mksilos": [22, 11, 1060], "mkpools": [22, 16, 450], "mkbell": [9, 9, 1060],
	"mkdish": [22, 22, 960], "mkjump": [34, 9, 1300], "mkcool": [18, 18, 960], "mkcoolb": [18, 18, 840], "mkstair": [4, 4, 190],
	# 주유소, 폐차장, 매립지 (fuel.gd)
	"gantry": [16, 1, 196], "tollbooth": [4, 1, 104], "hwpierc": [2, 2, 60], "hwpiers": [2, 2, 60], "hwpiern": [2, 2, 60], "hwpierr": [2, 2, 60],
	"fuelisle": [6, 2, 124], "fuelretro": [6, 2, 158], "fuelold": [3, 2, 150], "priceboard": [6, 2, 470], "gasglobe": [4, 2, 400], "airpost": [2, 1, 112], "washbrush": [6, 2, 142],
	"wreckstack0": [5, 3, 190], "wreckstack1": [5, 3, 190], "wreckstack2": [5, 3, 190], "crushbale": [4, 3, 96], "crusher": [12, 6, 214], "clawcrane": [8, 6, 520], "tirehill": [6, 5, 104], "partshelf": [6, 1, 112], "junkfence": [6, 1, 116],
	"courtbench": [10, 4, 128], "jurybox": [7, 3, 76], "scales": [4, 4, 262], "tellerdesk": [8, 2, 106], "vaultdoor": [5, 2, 158], "depositwall": [6, 1, 118], "atm": [2, 1, 96], "councildesk": [14, 6, 66], "mapmodel": [6, 4, 72], "filewall": [6, 1, 112], "flagset": [2, 1, 138], "paybooth": [3, 2, 108], "ticketgate": [6, 1, 64],
	# 지하 연구소 (lab.gd)
	"lbtank": [1, 1, 104], "lbtankb": [1, 1, 104], "lbtankbig": [3, 3, 160], "lbconsole": [2, 1, 70], "lbserver": [2, 1, 104], "lbtable": [2, 1, 62], "lbcryo": [1, 1, 100], "lbcage": [2, 2, 84], "lbcagex": [2, 2, 84],
	"lbarm": [2, 2, 110], "lbshower": [2, 1, 100], "lbrack": [2, 1, 88], "lbcrate": [1, 1, 40], "lbgenome": [2, 1, 86], "lbreactor": [4, 4, 170], "lbpod": [2, 2, 100], "lbfridge": [1, 1, 88], "lbbarrel": [1, 1, 50],
	"lbgurney": [2, 1, 44], "lbboard": [2, 1, 88], "lbturret": [1, 1, 62], "lbbunk": [2, 1, 84],
	"clarifier": [18, 18, 96], "clarifierb": [18, 18, 96], "chemtank": [4, 4, 250], "pumpset": [6, 4, 92], "valvewheel": [4, 2, 98], "ladderup": [1, 1, 150], "drainmap": [3, 1, 100], "sluice": [4, 1, 126], "pierbrick": [2, 2, 150], "pierstone": [2, 2, 150], "pierconc": [2, 2, 150], "chemvat": [4, 4, 128], "moonstill": [5, 3, 132], "shanty": [6, 4, 104], "steampipes": [9, 1, 112], "smugcrates": [4, 2, 88], "dinghy": [5, 2, 40], "gatorplush": [2, 1, 34], "pipebank": [10, 3, 74], "digester": [12, 12, 470], "gasvalve": [3, 2, 110], "screwpump": [11, 4, 170], "tvtower": [8, 8, 1240], "obvan": [9, 3, 230], "newsdesk": [9, 4, 172], "tvcam": [3, 3, 118], "lightrig": [6, 1, 186], "mixdesk": [6, 2, 78], "bigmast": [10, 10, 1700], "medcab": [4, 1, 116], "carebed": [5, 2, 66], "wheelchair": [2, 2, 66], "cardtable": [4, 4, 52],
	"golfflag": [1, 1, 128], "teemark": [2, 4, 62], "golfcart": [4, 2, 92], "drivemat": [3, 4, 34], "clubrack": [5, 1, 86], "yardsign": [2, 1, 104], "mailpost": [1, 1, 42], "birdbath": [1, 1, 36], "kennelwood": [2, 2, 46], "lawnswing": [3, 2, 88], "vegbed": [3, 2, 40], "paddlepool": [3, 3, 22], "trampoline": [3, 3, 33], "toolshed": [3, 3, 98], "woodstack": [3, 1, 44], "washline": [4, 1, 76], "hedge": [3, 1, 52], "barrelbbq": [2, 1, 58], "mgmill": [5, 5, 236], "mgvolc": [6, 6, 150], "mgpirate": [7, 4, 220], "mgcastle": [5, 4, 170], "mgdino": [8, 4, 220], "mgloop": [3, 2, 92], "mgoctopus": [6, 5, 116], "mgwhale": [7, 4, 110],
	"aqshark": [10, 5, 200], "aqwhale": [11, 6, 250], "aqocto": [8, 7, 230], "aqshell": [8, 6, 200], "sharkjaw": [4, 2, 130], "whalebone": [16, 3, 170], "touchpool": [6, 4, 40], "tankring": [10, 10, 176], "fishwall": [8, 2, 118], "jellytube": [2, 2, 150], "penguinice": [10, 6, 104],
	"domepod": [6, 6, 122], "bigtent": [6, 4, 98], "aframe": [6, 5, 152], "tipi": [5, 5, 206], "pyeongsang": [6, 4, 116], "firering": [3, 3, 30], "picnic": [4, 4, 46], "canoerack": [6, 2, 84], "canoe": [6, 2, 30],
	"compactor": [8, 5, 184], "bintruck": [9, 3, 164], "trashheap0": [6, 5, 78], "trashheap1": [5, 4, 62], "ventpipe": [1, 1, 210],
	"hoarding": [6, 1, 92], "toiletbox": [2, 2, 112], "excavator": [7, 4, 170], "cementmixer": [3, 2, 66], "sandmound": [7, 6, 64], "rebarpile": [8, 2, 26], "brickpallet": [3, 2, 54], "pipestack": [8, 4, 66], "scafftower": [5, 3, 230], "timberpile": [6, 2, 40],
	"labbench": [5, 3, 66], "readtable": [6, 3, 58], "bookstack": [6, 1, 112], "namestone": [7, 3, 96], "almamater": [5, 5, 190], "campusboard": [5, 1, 100], "festtent": [5, 4, 112],
	"classdesks": [4, 3, 46], "chalkboard": [5, 1, 104], "shoeshelf": [4, 1, 60], "trophycase": [5, 1, 92], "piano": [4, 3, 60], "lunchtable": [6, 2, 40], "playtower": [10, 6, 210], "junglegym": [6, 6, 130], "swings": [6, 3, 120], "seesaw": [5, 2, 44], "monkeybars": [6, 2, 112], "tirerow": [5, 1, 24], "goalpost": [6, 2, 92], "readstatue": [3, 3, 130], "generalstatue": [4, 4, 260], "bikerack": [6, 2, 86], "bleacher": [12, 3, 70],
	"copstar": [4, 3, 170], "coplamp": [2, 2, 150], "radiomast": [4, 4, 620], "laddertruck": [11, 4, 330], "firehelmet": [4, 4, 160], "sirenpole": [2, 2, 330], "bighydrant": [3, 3, 150],
	"lotusbed0": [6, 5, 54], "lotusbed1": [6, 5, 54], "lotusglow": [2, 2, 28], "lampline": [12, 1, 146], "lamptower": [4, 4, 284], "silklamp": [2, 2, 200],
	# 경찰과 소방 본부, 초대형 감옥, 교회와 절, 쇼핑몰 (civic.gd, bigjail.gd, faith.gd, malls.gd)
	"frontdesk": [9, 3, 86], "policerack": [5, 1, 98], "holdcage": [6, 5, 106], "dispatch": [9, 4, 66], "wallscreen": [12, 1, 202], "gearrack": [7, 1, 106], "hoserack": [4, 2, 76], "firebell": [1, 1, 78],
	"watchpost": [5, 5, 442], "visitbooth": [10, 3, 98], "messrow": [8, 3, 38], "pew": [7, 1, 50], "altar": [8, 4, 102], "pulpit": [2, 2, 74], "organ": [12, 4, 354], "font": [2, 2, 50], "candlestand": [4, 1, 66], "confess": [5, 2, 148], "rood": [3, 1, 252],
	"bigbuddha": [24, 21, 1125], "king0": [3, 3, 266], "king1": [3, 3, 246], "king2": [3, 3, 246], "king3": [3, 3, 246], "prayermat": [1, 1, 10], "goldtriad": [9, 5, 300], "stonelamp": [2, 2, 124], "censer": [4, 4, 102], "bellhouse": [8, 8, 286], "drumhouse": [8, 8, 286],
	"escalator": [12, 4, 204], "mallkiosk": [5, 3, 124], "mallmap": [2, 1, 124], "planterseat": [7, 4, 172], "clothrack": [4, 1, 62], "dummies": [4, 2, 76], "foodcounter": [10, 3, 142], "foodtable": [4, 4, 50], "cartcorral": [6, 2, 134], "pylonsign": [8, 2, 522], "photobooth": [2, 2, 122], "popcorn": [9, 3, 110],
	"mallshelf": [6, 2, 100], "showcase": [4, 2, 52], "seatrow": [10, 2, 56], "bedset": [4, 5, 60],
	# 항구와 해군기지 (harbor.gd). 배는 [폭, 길이, 높이]이고 뱃머리가 바다 쪽을 봐요
	"boxshipa": [20, 16, 430], "boxshipb": [20, 16, 430], "boxshipc": [20, 16, 280], "boxbridge": [20, 16, 600], "boxbow": [20, 24, 260], "cruisea": [22, 16, 420], "cruiseb": [22, 16, 570], "cruisec": [22, 16, 420], "cruised": [22, 16, 450], "cruisebow": [22, 28, 410],
	"carferry": [14, 46, 304], "destroyer": [10, 66, 432], "mercyship": [14, 60, 394], "subm": [6, 50, 194], "carrierbow": [24, 28, 200], "carrierisle": [7, 20, 428], "deckjet": [9, 12, 90],
	"trawler": [4, 14, 230], "trawlerb": [4, 14, 230], "tugboat": [5, 12, 190], "yacht": [3, 9, 240], "slipboat": [6, 14, 240], "stscrane": [50, 12, 640], "rtg": [24, 7, 390], "portalcrane": [9, 9, 512], "reacher": [4, 8, 180],
	"boxstacka": [14, 9, 232], "boxstackb": [14, 9, 308], "boxstackc": [14, 9, 156], "boxstackd": [14, 9, 156], "netrack": [6, 2, 66], "netheap": [3, 2, 34], "buoys": [4, 3, 70], "fishbins": [3, 2, 40], "icetower": [6, 6, 380],
	"anchormark": [5, 5, 160], "tetra": [3, 3, 78], "bollard": [1, 1, 28], "potstack": [2, 2, 54], "decknet": [6, 1, 48], "decktug": [2, 3, 42],
	"paifang": [5, 1, 158], "lanterns": [5, 1, 112], "stallc": [2, 1, 62], "stallf": [2, 1, 62], "lion": [1, 1, 52], "pagoda": [6, 6, 390],
	"mirror": [6, 6, 190], "cart": [2, 1, 66],
	"redtower": [9, 2, 440], "cable": [1, 16, 330], "lighthouse": [3, 3, 300], "tram": [4, 2, 76], "parasol": [1, 1, 52],
	"spire": [12, 12, 730], "keeproof": [10, 14, 214], "turret": [4, 4, 380], "bastion": [5, 5, 640], "guard": [5, 5, 400], "curtainwall": [5, 2, 94], "gatehouse": [15, 4, 480], "porch": [12, 4, 480],
	"parkgate": [21, 4, 390], "megacoaster": [34, 14, 440], "gianteye": [20, 5, 750], "carousel": [9, 9, 282], "mushroom": [4, 4, 142], "lollipop": [1, 1, 120], "hotair": [5, 5, 388], "volcano": [16, 16, 410], "longneck": [9, 3, 330], "rex": [6, 3, 216], "flume": [18, 12, 310],
	"goldhill": [20, 12, 340], "cactus": [1, 1, 92], "geodome": [14, 14, 484], "rocket": [5, 5, 620], "robot": [2, 2, 162], "mansion": [14, 11, 388], "deadtree": [1, 1, 152], "galleon": [15, 5, 398],
	 "topiary": [1, 1, 104], "banner": [1, 1, 152], "throne": [3, 2, 80], "armor": [1, 1, 74], "pillar": [1, 1, 72],
	"drop": [3, 3, 480], "ship": [6, 3, 190], "teacup": [6, 6, 58], "bigtop": [9, 9, 230], "slide": [8, 5, 190], "bigwheel": [12, 3, 480], "coaster": [22, 2, 330], "swing": [6, 6, 210], "balloon": [1, 1, 96],
	"cone": [1, 1, 124], "donut": [2, 1, 140], "dino": [5, 2, 170],
	"pyramid": [14, 14, 330], "starsign": [2, 1, 260], "fountain": [6, 6, 70], "dice": [2, 2, 78],
	"bandstand": [5, 5, 130], "horn": [2, 2, 130], "tomb": [2, 1, 52],
	"clock": [4, 4, 400], "founder": [1, 1, 92],
	"citygate": [9, 4, 230], "jars": [2, 1, 26], "totem": [1, 1, 80], "pavilion": [4, 4, 124],
	"mill": [5, 5, 340],
	"headframe": [4, 4, 290], "watertower": [2, 2, 210], "container": [3, 1, 46],
	"supertree": [4, 4, 350], "biodome": [10, 8, 190],
	"windpump": [1, 1, 170], "wagon": [2, 1, 60], "spring": [3, 2, 24],
	"palm": [1, 1, 150], "cherry": [1, 1, 96],
	"rampart": [4, 1, 74], "welcome": [3, 1, 62], "slot": [1, 1, 58], "roulette": [2, 2, 34],
	"vboard": [18, 2, 456], "sboard": [18, 2, 426], "floodlight": [2, 2, 632], "polelight": [1, 1, 410], "dugout": [14, 3, 88], "batter": [3, 3, 186], "bigball": [3, 3, 132], "bigglove": [3, 3, 114], "foulpole": [1, 1, 332],
	"winpodium": [7, 3, 150], "tirestack": [2, 2, 60], "pitcart": [4, 2, 122], "flagstand": [3, 3, 214],
	"ticketbox": [3, 2, 96], "foodstand": [4, 2, 136], "farmboard": [10, 2, 214], "hoopa": [4, 2, 156], "hoopb": [4, 2, 156], "scoretable": [10, 2, 40], "jumbo": [4, 4, 522], "hoopsign": [8, 2, 174], "dunker": [3, 3, 226],
	"pinwall": [3, 2, 98], "ballreturn": [1, 3, 40], "bowlseat": [3, 2, 48], "ballrack": [3, 1, 60], "shoerack": [3, 1, 94], "bigpin": [4, 4, 338],
	# 공항 (airport.gd)
	"linera0": [38, 38, 414], "linera0w": [38, 38, 170], "linerb0": [38, 38, 414], "linerb0w": [38, 38, 170], "linera1": [38, 38, 414], "linera1w": [38, 38, 170], "linerb1": [38, 38, 414], "linerb1w": [38, 38, 170], "linera2": [38, 38, 414], "linera2w": [38, 38, 170], "linerb2": [38, 38, 414], "linerb2w": [38, 38, 170], "linera3": [38, 38, 414], "linera3w": [38, 38, 170], "linerb3": [38, 38, 414], "linerb3w": [38, 38, 170],
	"cargojet0": [38, 38, 414], "cargojet0w": [38, 38, 170], "cargojet1": [38, 38, 414], "cargojet1w": [38, 38, 170], "jetwreck": [38, 38, 414], "bridge0": [11, 4, 220], "bridge1": [4, 11, 220], "bridge2": [11, 4, 220], "bridge3": [4, 11, 220],
	"atc": [8, 8, 1662], "radar": [5, 5, 456], "windsock": [2, 2, 218], "ilsmast": [12, 1, 68], "papi": [4, 1, 18], "bagtrain": [10, 2, 62], "airstairs": [6, 2, 162], "fueltruck": [8, 2, 88], "beltloader": [5, 2, 88], "airboxes": [4, 3, 60],
	# 초대형 군부대 (garrison.gd)
	"lifter0": [26, 26, 210], "lifter1": [26, 26, 210], "lifter2": [26, 26, 210], "lifter3": [26, 26, 210], "basegate": [22, 8, 214], "sentrybox": [2, 2, 108], "boomgate": [8, 1, 44], "guardtower": [3, 3, 364], "flagpole": [2, 2, 524], "oldtank": [9, 5, 128],
	"howitzer": [8, 3, 122], "rocketrig": [9, 3, 124], "shellrack": [4, 2, 60], "igloo": [10, 14, 176], "berm": [16, 4, 110], "pillbox": [6, 5, 84], "hardshelter": [16, 14, 240], "radome": [8, 8, 354], "uplink": [6, 6, 290], "basetank": [6, 6, 642],
	"climbtower": [6, 3, 348], "logbars": [7, 2, 60], "ropenet": [5, 1, 172], "targets": [2, 1, 82], "firingline": [16, 4, 124], "podium": [12, 6, 160],
	"rwall": [1, 1, 116], "pitberm": [9, 2, 82], "pitback": [7, 2, 82], "camonet": [9, 5, 106], "dometent": [11, 6, 110], "domegreen": [11, 6, 110], "peaktent": [10, 6, 122], "duckbunker": [6, 3, 80], "washbox": [6, 3, 128], "watercart": [3, 2, 72], "towerlamp": [2, 2, 256], "conex": [7, 3, 126], "armyfuel": [8, 2, 88],
	"pullup": [6, 1, 96], "gazebo": [5, 5, 126], "wedge": [8, 2, 60], "searchroof": [12, 8, 170], "detector": [3, 1, 108], "searchtable": [4, 1, 54], "kennel": [6, 3, 72], "gatetower": [4, 4, 326],
	# 도시마다 다른 길거리 (streets.gd)
	"shed": [10, 2, 126], "newsstand": [4, 2, 86], "streetcar": [9, 2, 124], "houseboat": [8, 2, 68], "boxcar": [9, 2, 114], "pipebridge": [5, 1, 132], "skygreen": [5, 3, 188],
	"silklamps": [5, 1, 114], "pennants": [5, 1, 122], "bulbs": [5, 1, 120], "bunting": [5, 1, 118], "bigneon": [3, 1, 264], "terrace": [3, 2, 86], "tilewall": [4, 1, 52],
	# 작은 마을의 상징물과 밭 (villages.gd)
	"oldkeep": [12, 12, 568], "rosedome": [12, 12, 400], "coverbridge": [18, 8, 285], "greatoak": [16, 16, 697], "sawmill": [17, 9, 300], "lookout": [8, 8, 720], "silverlode": [12, 10, 534], "beachedship": [10, 20, 517], "glasshouse": [14, 8, 200], "trilith": [6, 3, 210], "menhir": [3, 2, 185],
	"tikibar": [11, 9, 315], "bigsurf": [3, 1, 236], "brickclock": [8, 8, 778], "stavechurch": [12, 16, 608], "whitechurch": [11, 18, 702], "watermill": [15, 11, 372], "smelter": [14, 11, 642], "whitedome": [14, 13, 336], "smiletower": [9, 9, 755], "milkbottle": [8, 8, 660], "cowstatue": [6, 3, 183],
	"eagle": [12, 9, 595], "lumberjack": [8, 6, 732], "steamtrain": [15, 4, 220], "waterstop": [4, 4, 283], "chapelruin": [12, 16, 482], "limekiln": [14, 11, 402], "stoneblocks": [3, 3, 104], "flourmill": [12, 12, 698], "bigloaf": [12, 6, 256], "springhouse": [12, 12, 402], "turbine": [3, 3, 640],
	"bigapple": [10, 10, 528], "applecrates": [3, 2, 68], "observatory": [15, 15, 470], "airballoon": [11, 11, 768], "winebarrels": [4, 2, 112], "rosebed": [3, 1, 36], "tulipbed": [4, 1, 26], "lavender": [4, 1, 36], "vines": [4, 1, 66], "cornrow": [4, 1, 92], "sunflowers": [3, 1, 96], "hayround": [2, 2, 68], "logpile": [4, 2, 102], "beehives": [2, 1, 52], "appletree": [2, 2, 108], "pumpkins": [3, 3, 24],
	# 영화관, 도서관, 놀이터, 공동묘지, 수영장 (commons.gd)
	"cinescreen": [12, 2, 210], "driveboard": [22, 3, 452], "projector": [2, 2, 108], "speakerpost": [1, 1, 66], "posterwall": [6, 1, 114], "bookwall": [8, 2, 174], "cardfile": [5, 2, 82], "bigglobe": [3, 3, 114], "bookcart": [2, 1, 62], "pgship": [12, 7, 248], "pgrocket": [6, 8, 346], "pgtree": [10, 7, 266], "pgfort": [12, 7, 174], "pgwhale": [11, 6, 154], "pgpipes": [10, 5, 146], "pgtune": [11, 3, 184], "pgnet": [8, 8, 252], "pgfarm": [9, 6, 132], "merrygo": [4, 4, 52], "springhorse": [2, 1, 66], "neolttwigi": [6, 2, 40], "highswing": [5, 3, 272], "gvwhite": [1, 1, 50], "gvcelt": [2, 1, 126], "gvwood": [1, 1, 66], "gviron": [1, 1, 99], "gvroof": [1, 1, 104], "gvmound": [6, 7, 78], "gvpost": [1, 1, 120], "gvstele": [2, 1, 114], "gvvault": [4, 5, 148], "gvangel": [3, 3, 218], "gvmauso": [9, 9, 196], "gvtag": [1, 1, 16], "gvopen": [3, 4, 84], "lifechair": [2, 2, 188], "divetower": [5, 7, 440], "bigslide": [11, 12, 378], "poolladder": [1, 1, 48], "startblock": [1, 1, 31], "lounger": [3, 1, 40], "chlorine": [4, 2, 54], "showerwall": [4, 1, 112],
	"checkin": [12, 4, 106], "selfkiosk": [4, 1, 64], "flightboard": [8, 1, 174], "xray": [4, 6, 100], "bagbelt": [11, 6, 132], "gateseat": [6, 2, 40], "gatedesk": [4, 2, 152], "dutyfree": [7, 3, 108], "queue": [6, 3, 38], "airplanter": [4, 2, 58], "paperplanes": [6, 6, 306],
}
## 가로와 세로 두 쪽으로 다 놓는 것들. 나머지는 가로(0)만 구워요
const TURN: Array[String] = ["washline", "hedge", "woodstack", "lbserver", "lbtable", "cinescreen", "driveboard", "posterwall", "bookwall", "cardfile", "bookcart", "pgship", "pgrocket", "pgtree", "pgfort", "pgwhale", "pgpipes", "pgtune", "pgfarm", "springhorse", "neolttwigi", "highswing", "gvwhite", "gvcelt", "gvwood", "gviron", "gvroof", "gvmound", "gvstele", "gvvault", "gvmauso", "gvtag", "gvopen", "lifechair", "divetower", "bigslide", "poolladder", "startblock", "lounger", "chlorine", "showerwall",
	"mkfurnace", "mkwheel", "mklyre", "mkshell", "mkboot", "mkswan", "mkwater", "mksilos", "mkpools", "mkjump", "paifang", "lanterns", "stallc", "stallf", "cart", "tram", "coaster", "container", "wagon", "jars", "rampart", "slot", "curtainwall", "gatehouse", "armor", "parkgate", "sboard", "dugout", "ticketbox", "foodstand", "winpodium", "pitcart",
	"ilsmast", "papi", "bagtrain", "airstairs", "fueltruck", "beltloader", "airboxes", "checkin", "selfkiosk", "flightboard", "xray", "bagbelt", "gateseat", "gatedesk", "dutyfree", "queue", "airplanter",
	"basegate", "boomgate", "howitzer", "rocketrig", "shellrack", "igloo", "berm", "pillbox", "hardshelter", "climbtower", "logbars", "ropenet", "targets", "firingline", "podium", "oldtank",
	"gantry", "tollbooth", "pumpset", "valvewheel", "pipebank", "gasvalve", "screwpump", "obvan", "newsdesk", "tvcam", "lightrig", "mixdesk", "medcab", "carebed", "wheelchair", "cardtable",
	"golfcart", "drivemat", "teemark", "clubrack", "yardsign", "mgpirate", "mgcastle", "mgdino", "mgloop", "mgoctopus", "mgwhale", "aqshark", "aqwhale", "aqocto", "aqshell", "sharkjaw", "whalebone", "touchpool", "fishwall", "penguinice", "bigtent", "aframe", "pyeongsang", "canoerack", "canoe",
	"courtbench", "jurybox", "scales", "tellerdesk", "vaultdoor", "depositwall", "atm", "councildesk", "mapmodel", "filewall", "flagset", "paybooth", "ticketgate",
	"fuelisle", "fuelretro", "fuelold", "priceboard", "gasglobe", "airpost", "washbrush", "wreckstack0", "wreckstack1", "wreckstack2", "crushbale", "crusher", "partshelf", "junkfence", "compactor", "bintruck",
	"rwall", "pitberm", "pitback", "camonet", "dometent", "domegreen", "peaktent", "duckbunker", "washbox", "watercart", "conex", "armyfuel", "pullup", "wedge", "searchroof", "detector", "searchtable", "kennel",
	"shed", "newsstand", "streetcar", "houseboat", "boxcar", "pipebridge", "skygreen", "silklamps", "pennants", "bulbs", "bunting", "bigneon", "terrace", "tilewall",
	"cth0", "ctc0", "cth1", "ctc1", "cth2", "ctc2", "cth3", "ctc3", "cth4", "ctc4", "cth5", "ctc5", "cth6", "ctc6", "cth7", "ctc7", "cth8", "ctc8", "cth9", "ctc9",
	"coacha", "coachb", "coachc", "expresscar", "expressnose", "expresstail", "locoa", "locob", "freightbox", "tankcar", "hopper", "buffer", "levelgate", "telegraph", "truss", "platbench", "platsign", "platclock", "haltsign", "signalbox", "bigboard", "ticketwall", "railshopa", "railshopb", "railshopc",
	"frontdesk", "policerack", "holdcage", "dispatch", "wallscreen", "gearrack", "hoserack", "visitbooth", "messrow", "pew", "altar", "organ", "candlestand", "confess", "rood", "bigbuddha", "goldtriad", "king0", "king1", "king2", "king3",
	"escalator", "mallkiosk", "mallmap", "planterseat", "clothrack", "dummies", "foodcounter", "cartcorral", "pylonsign", "popcorn", "mallshelf", "showcase", "seatrow",
	"pzpool", "pzbed0", "pzbed1", "pzbed2", "pzbench", "giwawall", "bridgeside0", "bridgeside1", "stonerail", "lampline", "laddertruck", "copstar", "lotusbed0", "lotusbed1", "sandmound", "hoarding", "toiletbox", "excavator", "cementmixer", "rebarpile", "brickpallet", "pipestack", "scafftower", "timberpile", "labbench", "readtable", "bookstack", "namestone", "campusboard", "festtent", "classdesks", "chalkboard", "shoeshelf", "trophycase", "piano", "lunchtable", "playtower", "swings", "seesaw", "monkeybars", "tirerow", "goalpost", "bikerack", "bleacher"]

## 도시 이름 → 성격. 이름은 등급 차례로 붙어서 (region.gd) 처음 아홉은 늘 큰 도시예요
const TOWN := {
	"그레이하버": "glass", "애쉬포드": "magic", "밀브룩": "canal", "아이언턴": "rust", "파인릿지": "garden", "레드필드": "neon", "노스게이트": "hanok", "스톤크릭": "jazz", "메이플턴": "campus",
	"샌디코브": "diner", "웨스트엔드": "western", "레이크뷰": "clap", "올드밀": "alpine", "브라이어": "farm", "콜드워터": "spa", "하츠빌": "clap", "던모어": "campus", "엘름허스트": "hanok", "폭스런": "western", "글렌데일": "alpine", "헤이즐턴": "rust",
	"포그헤이븐": "harbor",
}
const SMALL: Array[String] = ["clap", "farm", "alpine", "log", "hanok", "western", "clap", "log"]

## 성격 → 건물 갈래마다 고르는 바깥벽 (tools/art/town_walls.py의 STYLES). 빈 글자는 원래 벽 그대로
const FACE := {
	"glass": {"tower": ["curtain", "bronze", "diagrid", "garden", "curtain", "bronze"], "shop": ["", "loft", "curtain", ""], "flat": ["brownstone"]},
	"china": {"tower": ["chinared", "chinagold"], "shop": ["chinared", "chinagold", "chinabrick"], "flat": ["chinabrick"], "home": ["chinabrick"]},
	"harbor": {"tower": ["curtain", "victorian", ""], "shop": ["victorian", "clapboard", "victorian"], "flat": ["victorian"], "home": ["victorian", "clapboard"]},
	"magic": {"tower": ["resort"], "shop": ["resort"], "flat": ["resort"], "home": ["clapboard"]},
	"neon": {"tower": ["casino", "casino", "bronze"], "shop": ["casino", "", "resort"], "flat": ["resort"]},
	"jazz": {"tower": ["creole", "loft"], "shop": ["creole"], "flat": ["creole"], "home": ["creole", "clapboard"]},
	"campus": {"tower": ["gothic", "loft"], "shop": ["gothic", ""], "flat": ["gothic"], "home": ["brownstone", ""], "civic": ["gothic"]},
	"hanok": {"tower": ["hanok"], "shop": ["hanok"], "flat": ["hanok"], "home": ["hanok"], "civic": ["hanok"]},
	"canal": {"tower": ["gable"], "shop": ["gable"], "flat": ["gable"], "home": ["gable"]},
	"rust": {"tower": ["loft"], "shop": ["loft", ""], "flat": ["loft"], "home": ["clapboard", ""], "civic": ["loft"]},
	"garden": {"tower": ["garden", "curtain", "garden"], "shop": ["garden", ""], "flat": ["garden"]},
	"western": {"tower": ["western"], "shop": ["western"], "flat": ["western"], "home": ["western", "log"]},
	"alpine": {"tower": ["timber"], "shop": ["timber"], "flat": ["timber"], "home": ["timber"], "civic": ["timber"]},
	"log": {"shop": ["log"], "home": ["log"], "flat": ["log"]},
	"farm": {"shop": ["clapboard", "log"], "home": ["clapboard"], "flat": ["clapboard"]},
	"clap": {"shop": ["clapboard", ""], "home": ["clapboard"], "flat": ["clapboard"]},
	"diner": {"tower": ["resort"], "shop": ["resort"], "flat": ["resort"], "home": ["clapboard"]},
	"spa": {"tower": ["hanok"], "shop": ["hanok"], "flat": ["hanok"], "home": ["hanok"]},
}
const GROUP := {
	"office": "tower", "hotel": "tower", "apt_cement": "tower", "department": "tower",
	"shop": "shop", "mall": "shop", "convenience": "shop", "grocer": "shop", "restaurant": "shop", "chinese": "shop", "bbq": "shop", "bar": "shop", "cafe": "shop", "laundromat": "shop", "barber": "shop", "drugstore": "shop", "herbshop": "shop", "bookstore": "shop", "karaoke": "shop", "hostess": "shop",
	"academy": "shop", "pcbang": "shop", "motel": "shop", "kiosk": "shop", "beachshop": "shop",
	"apt_brick": "flat", "house": "home", "lodge": "home", "school": "civic", "museum": "civic", "gym": "civic", "firehouse": "civic",
}
## 흰 바탕이라 집마다 색을 곱하는 벽
const TINTS := {
	"victorian": ["e8a0a0", "9cc4d8", "f0dca0", "b8d0a8", "d8b0d0", "f0b88a", "a8b8e0", "f4f0e8"], "clapboard": ["f0ece0", "b8ccd4", "d8b8a0", "c4d0b0", "e8d8a8", "c0b0b8"], "creole": ["f0c890", "e8a898", "a8c8b8", "f0e0c0", "b0b8d8", "d8a0b0"],
	"gable": ["b85a48", "d8a868", "7a8a94", "e8dcc8", "8a5a48", "a8b098"], "resort": ["f4b8a8", "a8dcd8", "f8e0a0", "e0c0e0", "f4ece0", "b0d4f0"], "western": ["b08a60", "c8a878", "9a7050", "a89478"],
}
const STEEP: Array[String] = ["hanok", "timber", "log"]
## 뾰족지붕 밑 세모 벽의 색 (칠하지 않는 벽들)
const GABLE := {"hanok": "e8e0d0", "timber": "e6dcc8", "log": "8a6444", "chinabrick": "9a8a80", "brownstone": "8a5a48"}
const ROOF := {"hanok": "3e444a", "timber": "6e4438", "chinabrick": "3a5a4c", "gable": "a8553c", "log": "4a4038"}
## 층 위로 튀어나온 처마의 색 (중국식, 한옥)
const EAVES := {"chinared": "2f7a5a", "chinagold": "a8661c", "chinabrick": "3f5a50", "hanok": "3a4046"}
## 지붕 위로 솟은 앞면 (crown_<이름>)
const CROWN := {"palace": "palace", "victorian": "victorian", "gable": "gable", "western": "western", "gothic": "gothic", "casino": "casino"}
const SIGN := {"china": "chinatown", "harbor": "surf", "magic": "souvenir", "neon": "casino", "jazz": "jazz", "campus": "campus", "hanok": "hanok", "canal": "canal", "rust": "rust", "garden": "garden", "western": "western", "alpine": "alpine", "spa": "spa", "diner": "souvenir"}
const TREE := {"harbor": "palm", "magic": "palm", "neon": "palm", "diner": "palm", "hanok": "cherry", "canal": "cherry", "spa": "cherry"}

## 도심식 구역의 건물 구성을 바꿔요 (sector.gd의 CITY 위에 덮어요). down 도심, com 상가, res 주택가
const CITY := {
	"glass": {"down": {"low": [9, 17], "tall": [19, 34]}, "com": {"low": [4, 9], "tall": [11, 19]}},
	"harbor": {"down": {"low": [3, 6], "tall": [7, 12], "high": 0.3}, "com": {"low": [2, 4], "tall": [4, 5], "high": 0.1, "types": ["drugstore", "laundromat", "barber", "cafe", "cafe", "restaurant", "restaurant", "shop", "shop", "bookstore", "bar", "grocer", "apt_brick", "apt_brick", "motel", "convenience", "mall"]}, "res": {"low": [3, 4], "high": 0.0, "alley": 0.08, "types": ["apt_brick", "apt_brick", "apt_brick", "apt_brick", "cafe", "convenience"]}},
	"magic": {"down": {"low": [4, 8], "tall": [9, 15], "types": ["hotel", "hotel", "hotel", "office", "mall", "shop"]}, "com": {"low": [1, 3], "tall": [5, 9], "types": ["hotel", "motel", "shop", "shop", "shop", "restaurant", "restaurant", "cafe", "convenience", "mall", "karaoke"]}},
	"neon": {"down": {"low": [6, 10], "tall": [14, 24], "types": ["hotel", "hotel", "hotel", "hotel", "office", "mall", "bar"]}, "com": {"low": [2, 5], "tall": [8, 14], "high": 0.3, "types": ["laundromat", "hotel", "motel", "motel", "bar", "bar", "hostess", "karaoke", "shop", "shop", "restaurant", "convenience"]}},
	"jazz": {"down": {"low": [3, 5], "tall": [5, 8], "high": 0.2}, "com": {"low": [2, 3], "high": 0.0, "types": ["drugstore", "barber", "bar", "bar", "bar", "cafe", "cafe", "restaurant", "restaurant", "shop", "bookstore", "motel", "hostess", "apt_brick"]}, "res": {"low": [2, 3], "high": 0.0}},
	"campus": {"down": {"low": [3, 5], "tall": [6, 9], "high": 0.25}, "com": {"low": [2, 4], "tall": [4, 6], "high": 0.1, "types": ["drugstore", "laundromat", "bookstore", "bookstore", "cafe", "cafe", "academy", "academy", "pcbang", "convenience", "restaurant", "shop", "karaoke", "bar", "apt_brick"]}},
	"hanok": {"down": {"low": [2, 3], "tall": [3, 5], "high": 0.2, "types": ["shop", "restaurant", "cafe", "office", "house", "bbq", "grocer"]}, "com": {"low": [1, 2], "high": 0.0, "types": ["herbshop", "herbshop", "barber", "shop", "shop", "restaurant", "restaurant", "cafe", "bbq", "house", "house", "grocer", "motel", "bar"]}, "res": {"low": [1, 2], "high": 0.0, "types": ["house", "house", "house", "house", "cafe", "shop"]}},
	"canal": {"down": {"low": [3, 5], "tall": [5, 7], "high": 0.15, "alley": 0.05}, "com": {"low": [3, 4], "high": 0.0, "alley": 0.05, "types": ["cafe", "cafe", "restaurant", "shop", "shop", "bookstore", "grocer", "bar", "apt_brick", "apt_brick", "motel"]}, "res": {"low": [3, 5], "high": 0.0, "alley": 0.05}},
	"rust": {"down": {"low": [3, 6], "tall": [7, 10], "high": 0.2}, "com": {"low": [2, 4], "tall": [4, 6], "types": ["drugstore", "laundromat", "barber", "bar", "bar", "garage", "garage", "shop", "shop", "restaurant", "apt_brick", "apt_brick", "warehouse", "convenience", "motel", "office"]}},
	"garden": {"down": {"low": [6, 10], "tall": [12, 20]}, "com": {"low": [2, 5], "tall": [6, 10]}},
	"spa": {"com": {"low": [1, 3], "high": 0.0, "types": ["herbshop", "laundromat", "motel", "motel", "restaurant", "restaurant", "cafe", "shop", "house", "bar"]}},
	"western": {"com": {"low": [1, 2], "high": 0.0, "types": ["barber", "bar", "bar", "shop", "shop", "grocer", "motel", "garage", "house", "restaurant"]}, "down": {"low": [2, 3], "tall": [3, 4]}},
	"clap": {"com": {"types": ["drugstore", "laundromat", "barber", "mall", "shop", "shop", "office", "garage", "motel", "academy", "karaoke", "bar", "bbq", "grocer", "restaurant", "cafe", "bookstore", "convenience"]}},
	"farm": {"com": {"types": ["barber", "mall", "shop", "shop", "office", "garage", "motel", "academy", "karaoke", "bar", "bbq", "grocer", "restaurant", "cafe", "bookstore", "convenience"]}},
	"alpine": {"com": {"low": [2, 3], "high": 0.0}, "down": {"low": [2, 4], "tall": [4, 6]}},
	"diner": {"com": {"low": [1, 2], "tall": [3, 5], "types": ["laundromat", "mall", "shop", "shop", "office", "garage", "motel", "academy", "karaoke", "bar", "bbq", "grocer", "restaurant", "cafe", "bookstore", "convenience"]}, "down": {"low": [2, 4], "tall": [5, 7]}},
}

## 인도의 차도 쪽 줄에 놓는 것 (세로로 길게 놓아도 되는 것만 둘째 숫자가 1)
const CURB := {"glass": ["cart"], "china": ["stallc", "stallc", "stallc"], "harbor": ["parasol", "stallf"], "magic": ["balloon", "cart"], "neon": ["cart"], "hanok": ["totem", "jars"], "canal": ["stallf"], "garden": ["cart"], "spa": ["jars"], "campus": ["founder"], "diner": ["cart"], "western": ["wagon"]}
## 작은 마을의 풀밭에 놓는 것
const LAWN := {"farm": ["windpump", "wagon"], "log": ["totem", "wagon"], "western": ["windpump", "wagon"], "hanok": ["jars", "totem"], "alpine": ["wagon"], "clap": ["parasol"], "rust": ["container"], "spa": ["spring", "jars"], "diner": ["cone", "parasol"], "harbor": ["parasol"], "canal": ["parasol"], "garden": ["parasol"], "campus": ["founder"], "magic": ["cone", "balloon", "parasol"], "neon": ["dice"]}

## 도시에 처음 들어설 때의 한 줄
const LINES := {
	"glass": "유리로 된 탑들이 하늘을 가린다", "harbor": "안개 너머로 붉은 다리가 끊겨 있다", "magic": "멀리 성의 파란 지붕이 보인다", "neon": "꺼진 네온사인이 거리를 내려다본다", "jazz": "어디선가 나팔 소리가 들리는 것 같다", "campus": "시계탑이 멈춘 시각을 가리킨다",
	"hanok": "기와지붕이 물결처럼 이어진다", "canal": "길이 있을 자리에 물이 흐른다", "rust": "녹슨 쇠 냄새가 난다", "garden": "건물마다 숲이 자라고 있다", "western": "술집 문이 바람에 삐걱거린다", "alpine": "나무 기둥이 드러난 집들이 늘어서 있다", "spa": "땅에서 더운 김이 올라온다", "diner": "길가에 엄청나게 큰 도넛이 서 있다",
	"china": "붉은 등이 머리 위로 줄지어 걸려 있다",
}

## 구역 하나를 통째로 쓰는 명물 (places.gd의 LAYOUTS와 같은 문법). "m" = 명물 [이름, x, y, 방향], "over" = 가운데로 지나갈 수 있는 것 [이름, x, y, 방향, 지나갈 처음 칸, 끝 칸]
const LAYOUTS := {
	"mirror": [
		["ground", 4, 4, 58, 58, "."], ["m", "mirror", 29, 29, 0],
		["b", 7, 7, 15, 13, "office", 31], ["b", 43, 7, 15, 13, "hotel", 26], ["b", 7, 44, 15, 13, "office", 22], ["b", 43, 44, 15, 13, "office", 34],
		["trees", 26, 8, 12, 14, 0.12], ["trees", 26, 44, 12, 12, 0.12], ["trees", 8, 26, 12, 11, 0.12], ["trees", 44, 26, 12, 11, 0.12],
		["m", "cart", 24, 38, 0], ["m", "cart", 38, 25, 1], ["m", "cart", 40, 39, 0], ["v", "taxi", 23, 12, 1.57, 0.3], ["v", "taxi", 40, 52, 1.57, 0.4],
	],
	"lighthouse": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.04], ["ground", 30, 4, 4, 58, "."], ["ground", 22, 18, 20, 14, "."], ["m", "lighthouse", 30, 22, 0],
		["b", 10, 10, 9, 8, "house", 2], ["b", 45, 12, 12, 9, "cafe", 1], ["b", 44, 40, 13, 9, "restaurant", 2], ["m", "tram", 14, 34, 0], ["m", "stallf", 24, 36, 0], ["m", "stallf", 36, 36, 0],
		["m", "parasol", 46, 24, 0], ["m", "parasol", 50, 24, 0], ["m", "parasol", 54, 25, 0], ["v", "van", 12, 52, 0.4, 0.3], ["v", "bicycle", 28, 40, 0.0, 0.0],
	],
	"casinos": [
		["ground", 4, 4, 58, 58, "."], ["m", "pyramid", 24, 9, 0], ["b", 6, 7, 15, 24, "hotel", 18], ["b", 42, 7, 17, 24, "hotel", 22], ["m", "fountain", 28, 34, 0],
		["m", "starsign", 20, 44, 0], ["m", "starsign", 41, 44, 0], ["m", "dice", 13, 40, 0], ["m", "dice", 48, 40, 0], ["trees", 6, 50, 18, 9, 0.1], ["trees", 40, 50, 18, 9, 0.1],
		["v", "sports", 27, 48, 0.0, 0.2], ["v", "sports", 33, 52, 0.0, 0.4], ["v", "taxi", 24, 56, 0.0, 0.3],
	],
	"jazzsquare": [
		["ground", 4, 4, 58, 58, "."], ["trees", 22, 20, 20, 24, 0.07], ["ground", 27, 24, 10, 16, "."], ["m", "bandstand", 29, 28, 0], ["m", "horn", 31, 22, 0],
		["b", 6, 6, 14, 10, "bar", 3], ["b", 21, 6, 12, 10, "cafe", 2], ["b", 34, 6, 12, 10, "hostess", 3], ["b", 47, 6, 12, 10, "bar", 3],
		["b", 47, 20, 12, 11, "restaurant", 3], ["b", 47, 34, 12, 11, "motel", 4],
		["ground", 6, 42, 24, 17, ","], ["fence", 5, 41, 26, 19, [[17, 41], [18, 41]]],
		["m", "tomb", 8, 44, 0], ["m", "tomb", 12, 44, 0], ["m", "tomb", 22, 44, 0], ["m", "tomb", 26, 44, 0], ["m", "tomb", 8, 48, 0], ["m", "tomb", 12, 48, 0], ["m", "tomb", 22, 48, 0], ["m", "tomb", 26, 48, 0], ["m", "tomb", 8, 52, 0], ["m", "tomb", 12, 52, 0], ["m", "tomb", 22, 52, 0], ["m", "tomb", 26, 52, 0], ["m", "tomb", 8, 56, 0], ["m", "tomb", 22, 56, 0],
	],
	"college": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 22, 58, 20, 0.05], ["ground", 30, 4, 4, 58, "."], ["ground", 4, 32, 58, 3, "."], ["ground", 26, 24, 12, 16, "."], ["m", "clock", 30, 26, 0], ["m", "founder", 31, 37, 0],
		["b", 6, 7, 22, 12, "school", 3], ["b", 36, 7, 22, 12, "school", 3], ["b", 6, 44, 20, 13, "bookstore", 2], ["b", 40, 44, 16, 13, "gym", 1],
		["v", "bicycle", 28, 42, 0.0, 0.0], ["v", "bicycle", 28, 44, 0.0, 0.0], ["v", "scooter", 36, 42, 0.0, 0.2],
	],
	"fortress": [
		["ground", 4, 4, 58, 58, ","], ["trees", 5, 6, 56, 26, 0.05], ["ground", 29, 4, 5, 58, "."], ["ground", 4, 42, 58, 18, "."],
		["m", "rampart", 5, 36, 0], ["m", "rampart", 9, 36, 0], ["m", "rampart", 13, 36, 0], ["m", "rampart", 17, 36, 0], ["m", "rampart", 21, 36, 0], ["over", "citygate", 27, 34, 0, 3, 5], ["m", "rampart", 38, 36, 0], ["m", "rampart", 42, 36, 0], ["m", "rampart", 46, 36, 0], ["m", "rampart", 50, 36, 0], ["m", "rampart", 54, 36, 0],
		["ground", 8, 18, 14, 11, "~"], ["ground", 12, 21, 6, 6, "."], ["ground", 14, 27, 2, 3, "."], ["m", "pavilion", 13, 22, 0],
		["b", 8, 6, 13, 9, "house", 1], ["b", 40, 6, 15, 10, "restaurant", 1], ["b", 41, 21, 11, 9, "house", 1], ["m", "jars", 23, 10, 0], ["m", "jars", 54, 24, 1], ["m", "jars", 37, 18, 0],
		["b", 7, 46, 14, 10, "shop", 1], ["b", 42, 46, 14, 10, "cafe", 2], ["m", "totem", 28, 41, 0], ["m", "totem", 34, 41, 0],
	],
	"mills": [
		["ground", 4, 4, 58, 58, ","], ["water"], ["ground", 30, 4, 4, 58, "."], ["m", "mill", 14, 18, 0], ["m", "mill", 46, 18, 0], ["m", "mill", 14, 44, 0],
		["b", 42, 42, 14, 11, "cafe", 3], ["b", 8, 6, 12, 9, "house", 2], ["m", "stallf", 36, 26, 0], ["m", "stallf", 40, 26, 0], ["m", "wagon", 24, 40, 0], ["trees", 36, 6, 24, 9, 0.08], ["trees", 5, 53, 24, 7, 0.1], ["v", "bicycle", 28, 27, 0.0, 0.0], ["v", "bicycle", 35, 39, 0.0, 0.0],
	],
	"mine": [
		["ground", 4, 4, 58, 58, "."], ["m", "headframe", 28, 14, 0], ["m", "watertower", 40, 12, 0], ["b", 8, 8, 14, 12, "warehouse", 1], ["b", 46, 8, 13, 11, "office", 2],
		["ground", 8, 30, 20, 14, ":"], ["m", "container", 40, 30, 0], ["m", "container", 40, 32, 0], ["m", "container", 45, 30, 0], ["m", "container", 48, 36, 1], ["m", "container", 40, 40, 0],
		["b", 40, 46, 16, 11, "bar", 2], ["v", "dump", 14, 48, 0.0, 0.4], ["v", "dump", 32, 34, 1.57, 0.5], ["v", "truck", 24, 54, 0.0, 0.3], ["trees", 5, 56, 14, 5, 0.1],
	],
	"skygarden": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.05], ["ground", 4, 31, 58, 3, "."], ["ground", 31, 4, 3, 58, "."], ["ground", 38, 38, 18, 14, "~"], ["ground", 24, 24, 17, 17, "."],
		["m", "supertree", 26, 26, 0], ["m", "supertree", 35, 26, 0], ["m", "supertree", 26, 35, 0], ["m", "supertree", 12, 12, 0], ["m", "supertree", 48, 12, 0], ["m", "supertree", 18, 20, 0], ["m", "biodome", 10, 42, 0],
		["b", 38, 19, 14, 9, "cafe", 2], ["m", "cart", 30, 42, 0],
	],
	"sheriffs": [
		["ground", 4, 4, 58, 58, "."], ["b", 6, 8, 14, 10, "bar", 2], ["b", 22, 8, 11, 10, "shop", 1], ["b", 36, 8, 11, 10, "police", 1], ["b", 49, 8, 11, 10, "grocer", 1], ["b", 6, 40, 14, 10, "motel", 2], ["b", 44, 40, 15, 11, "restaurant", 1],
		["ground", 5, 24, 56, 12, ":"], ["m", "windpump", 12, 28, 0], ["m", "wagon", 24, 28, 0], ["m", "wagon", 38, 31, 0], ["m", "watertower", 50, 26, 0], ["m", "totem", 30, 42, 0], ["trees", 23, 46, 18, 12, 0.06],
	],
	"springs": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.06], ["ground", 29, 4, 4, 58, "."], ["ground", 10, 28, 42, 14, "."], ["m", "spring", 12, 30, 0], ["m", "spring", 18, 33, 0], ["m", "spring", 13, 37, 0], ["m", "spring", 38, 30, 0], ["m", "spring", 44, 33, 0], ["m", "spring", 39, 37, 0], ["m", "pavilion", 23, 33, 0],
		["b", 6, 8, 18, 12, "motel", 2], ["b", 38, 8, 18, 12, "motel", 3], ["b", 8, 47, 14, 10, "restaurant", 1], ["m", "jars", 25, 10, 1], ["m", "jars", 25, 14, 1], ["m", "totem", 28, 45, 0], ["m", "totem", 33, 45, 0],
	],
	"alpsquare": [
		["ground", 4, 4, 58, 58, "."], ["m", "fountain", 29, 28, 0], ["b", 6, 7, 14, 11, "bar", 3], ["b", 22, 7, 13, 11, "cafe", 2], ["b", 37, 7, 13, 11, "shop", 3], ["b", 6, 24, 12, 13, "restaurant", 2], ["b", 46, 24, 12, 13, "motel", 3], ["b", 8, 44, 14, 11, "house", 2], ["b", 42, 44, 14, 11, "house", 2],
		["trees", 25, 44, 14, 14, 0.1], ["m", "wagon", 22, 38, 0], ["m", "stallc", 38, 28, 0], ["m", "stallc", 38, 33, 0], ["m", "stallf", 23, 28, 0],
	],
	"ranch": [
		["ground", 4, 4, 58, 58, ","], ["ground", 30, 4, 3, 58, "."], ["b", 8, 8, 14, 11, "warehouse", 1], ["b", 40, 8, 11, 9, "house", 2], ["fence", 7, 26, 20, 28, [[26, 38], [26, 39]]], ["fence", 37, 24, 22, 18, [[37, 32], [37, 33]]],
		["m", "windpump", 25, 12, 0], ["m", "windpump", 35, 48, 0], ["m", "wagon", 26, 22, 0], ["m", "watertower", 54, 10, 0], ["trees", 37, 46, 22, 13, 0.08], ["v", "truck", 34, 14, 1.57, 0.3],
	],
	"roadside": [
		["ground", 4, 4, 58, 58, "."], ["m", "donut", 14, 26, 0], ["m", "cone", 46, 26, 0], ["m", "dino", 26, 40, 0], ["b", 8, 10, 16, 11, "cafe", 1], ["b", 38, 10, 17, 11, "restaurant", 1], ["b", 40, 44, 15, 11, "motel", 2],
		["ground", 6, 36, 16, 22, ","], ["trees", 6, 36, 16, 22, 0.08], ["m", "parasol", 40, 25, 0], ["m", "parasol", 42, 28, 0], ["m", "parasol", 51, 25, 0], ["v", "car", 27, 28, 1.57, 0.3], ["v", "suv", 31, 28, 1.57, 0.3], ["v", "sports", 35, 28, 1.57, 0.3],
	],
	"hanokyard": [
		["ground", 4, 4, 58, 58, ","], ["trees", 4, 4, 58, 58, 0.05], ["ground", 29, 4, 4, 58, "."], ["ground", 4, 32, 58, 3, "."], ["b", 7, 8, 15, 10, "house", 1], ["b", 38, 8, 17, 10, "restaurant", 1], ["b", 7, 42, 14, 10, "cafe", 1], ["b", 40, 42, 14, 11, "house", 1],
		["m", "pavilion", 40, 24, 0], ["m", "jars", 24, 10, 0], ["m", "jars", 24, 12, 0], ["m", "jars", 23, 44, 1], ["m", "totem", 28, 30, 0], ["m", "totem", 33, 30, 0], ["m", "wagon", 14, 28, 0],
	],
	# ---- 꿈나라 랜드의 구역들 (나머지와 전체의 짜임은 park.gd). 둘레의 담과 길은 _land가 깔아요
	"land_a": [["m", "coaster", 20, 14, 0], ["m", "coaster", 24, 22, 0], ["m", "drop", 11, 12, 0], ["m", "drop", 11, 40, 0], ["m", "coaster", 20, 44, 0], ["m", "cart", 26, 36, 0], ["m", "balloon", 40, 36, 0], ["trees", 40, 48, 20, 10, 0.08]],
	"land_b": [["m", "bigwheel", 38, 16, 0], ["m", "swing", 10, 12, 0], ["m", "teacup", 44, 40, 0], ["m", "swing", 12, 42, 0], ["m", "stallc", 20, 24, 0], ["m", "stallc", 24, 24, 0], ["m", "balloon", 38, 36, 0], ["m", "cone", 24, 38, 0], ["b", 8, 24, 10, 7, "kiosk", 1]],
	"land_c": [["m", "bigtop", 40, 12, 0], ["m", "ship", 12, 14, 0], ["m", "bigtop", 10, 40, 0], ["m", "stallc", 26, 36, 0], ["m", "stallc", 38, 36, 0], ["m", "cone", 24, 24, 0], ["b", 42, 42, 14, 10, "restaurant", 1]],
	"land_d": [["trees", 4, 6, 24, 20, 0.12], ["trees", 38, 40, 22, 20, 0.12], ["m", "dino", 10, 38, 0], ["m", "dino", 18, 46, 0], ["m", "dino", 42, 20, 0], ["m", "dino", 10, 14, 0], ["ground", 38, 8, 20, 9, ":"], ["b", 38, 24, 12, 6, "kiosk", 1]],
	"land_e": [      # 성. 해자, 성벽, 네 성문을 두르고 본성은 _castle이 지어요
		["ground", 1, 1, 27, 3, "~"], ["ground", 36, 1, 27, 3, "~"], ["ground", 1, 61, 27, 2, "~"], ["ground", 36, 61, 27, 2, "~"], ["ground", 1, 1, 3, 27, "~"], ["ground", 1, 36, 3, 27, "~"], ["ground", 61, 1, 2, 27, "~"], ["ground", 61, 36, 2, 27, "~"],
		["ground", 9, 9, 46, 46, "."], ["ground", 11, 41, 15, 12, ","], ["ground", 39, 41, 15, 12, ","],
		["m", "guard", 5, 5, 0], ["m", "guard", 55, 5, 0], ["m", "guard", 5, 55, 0], ["m", "guard", 55, 55, 0],
		["over", "gatehouse", 25, 5, 0, 4, 10], ["over", "gatehouse", 25, 55, 0, 4, 10], ["over", "gatehouse", 5, 25, 1, 4, 10], ["over", "gatehouse", 55, 25, 1, 4, 10],
		["walls"], ["keep"],
		["m", "fountain", 29, 44, 0], ["m", "topiary", 27, 41, 0], ["m", "topiary", 37, 41, 0], ["m", "topiary", 27, 46, 0], ["m", "topiary", 37, 46, 0], ["m", "topiary", 27, 51, 0], ["m", "topiary", 37, 51, 0], ["m", "topiary", 11, 41, 0], ["m", "topiary", 25, 41, 0], ["m", "topiary", 39, 41, 0], ["m", "topiary", 53, 41, 0], ["m", "topiary", 11, 52, 0], ["m", "topiary", 53, 52, 0],
		["m", "banner", 28, 39, 0], ["m", "banner", 36, 39, 0], ["m", "banner", 28, 53, 0], ["m", "banner", 36, 53, 0], ["m", "founder", 18, 46, 0], ["m", "founder", 46, 46, 0], ["m", "cart", 14, 44, 0], ["m", "stallf", 48, 49, 0], ["m", "balloon", 22, 50, 0], ["m", "cherry", 13, 49, 0], ["m", "cherry", 23, 44, 0], ["m", "cherry", 43, 43, 0], ["m", "cherry", 50, 44, 0], ["m", "cherry", 42, 50, 0]],
	"land_f": [["ground", 6, 8, 20, 18, ":"], ["ground", 9, 11, 14, 11, "~"], ["m", "slide", 38, 10, 0], ["m", "slide", 48, 10, 0], ["ground", 38, 16, 20, 8, "~"], ["m", "parasol", 6, 10, 0], ["m", "parasol", 6, 14, 0], ["m", "parasol", 6, 18, 0], ["m", "parasol", 25, 12, 0], ["m", "parasol", 25, 17, 0], ["m", "slide", 40, 42, 0], ["ground", 38, 48, 14, 8, "~"], ["b", 8, 42, 14, 9, "beachshop", 1]],
	"land_i": [["b", 8, 8, 20, 16, "hotel", 9], ["b", 40, 8, 17, 16, "hotel", 12], ["ground", 12, 38, 34, 18, ":"], ["ground", 16, 41, 24, 11, "~"], ["m", "parasol", 13, 42, 0], ["m", "parasol", 13, 47, 0], ["m", "parasol", 42, 42, 0], ["m", "parasol", 42, 47, 0], ["m", "parasol", 22, 54, 0], ["m", "parasol", 32, 54, 0], ["b", 48, 40, 10, 8, "bar", 1]],
}
## 성 안의 평면, 층마다 (layouts.gd의 틀). 1층은 가운데가 통째로 옥좌의 방이에요
const CASTLE := [
	["x", 7, ["y", 4, "+castlehall", 1.0, "bookhall", 0.8, "cookroom"], 1.0, "+thronehall", 7, ["y", 1.0, "banquet", 1.0, "relics"]],
	["y", 4, "+castlehall", 1.0, ["x", 1.0, "relics", 1.3, "banquet", 1.0, "bookhall"]],
	["y", 3, "+castlehall", 1.0, ["x", 1.0, "royalroom", 1.0, "royalroom", 4, "suitebath", 1.0, "royalroom"], 2, "+corridor", 1.0, ["x", 1.4, "bookhall", 4, "suitebath", 1.0, "royalroom"]],
	["y", 4, "+castlehall", 1.0, ["x", 1.5, "banquet", 0.6, "cookroom", 1.0, "relics"]],
	["y", 4, "+castlehall", 1.0, ["x", 1.6, "royalroom", 5, "suitebath", 1.0, "bookhall"]],
]
## 성격 → 도시마다 하나씩 있는 명물 구역과, 그 도시만의 거리 (차이나타운 자리를 물려받아요)
const MARK := {"glass": "mirror", "harbor": "lighthouse", "neon": "casinos", "jazz": "jazzsquare", "campus": "college", "hanok": "fortress", "canal": "mills", "rust": "mine", "garden": "skygarden", "western": "sheriffs", "spa": "springs", "alpine": "alpsquare", "farm": "ranch", "diner": "roadside", "clap": "alpsquare"}
const ROW := {"magic": "souvenirs", "neon": "strip", "jazz": "frenchrow", "campus": "uniquarter", "hanok": "hanokrow", "canal": "flowercanal", "rust": "fleamarket", "garden": "greenrow"}


# ---------------------------------------------------------------- 어디가 어떤 도시인지

## 도시 하나의 성격
static func of(t: Dictionary) -> String:
	if t.is_empty():
		return ""
	var name: String = t["name"]
	if TOWN.has(name):
		return TOWN[name]
	if Villages.LIST.has(name):
		return Villages.LIST[name]["how"]
	return SMALL[absi(hash(name)) % SMALL.size()] if int(t["rank"]) == 0 else "clap"


## 구역의 성격. 도시 안의 다른 거리(차이나타운)는 그 거리를 따라요
static func at(plan: Region, key: Vector2i) -> String:
	if plan == null or key.y < 0:
		return ""
	var place: String = plan.places.get(key, "")
	if place == "chinatown":
		return "china"
	if Park.inside(place):
		return Park.theme(plan, key)
	if place.begins_with("redbridge"):
		return "harbor"
	if place == "rs_halt":               # 마을의 역은 마을과 같은 모습이에요
		return of(plan.towns[plan.ports[key]["town"]])
	if plan.kind_at(key) == Region.WILD:
		return ""
	return of(plan.town_at(key))


## 명물 구역들의 자리. 다른 것들을 다 정한 뒤에 빈자리를 골라요
static func scatter(plan: Region) -> void:
	Villages.scatter(plan)
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var how := of(t)
		if ROW.has(how):
			for key: Vector2i in plan.places:
				if plan.places[key] == "chinatown" and plan.town_at(key) == t:
					plan.places[key] = ROW[how]
		if int(t["rank"]) == 0 or t["start"]:
			continue
		if how == "magic":
			Park.claim(plan, t)
			continue
		if how == "harbor":
			_bridge(plan, t)
		if MARK.has(how):
			var key := _spot(plan, t, 0.2 if int(t["rank"]) == 3 else 0.42)
			if key.x >= 0:
				plan.places[key] = "hanokyard" if how == "hanok" and int(t["rank"]) == 1 else MARK[how]


static func _spot(plan: Region, t: Dictionary, ring: float) -> Vector2i:
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var best := INF
	var pick := Vector2i(-1, -1)
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var key := Vector2i(x, y)
			if not plan.kind_at(key) in [Region.RES, Region.COM, Region.DOWN] or plan.places.has(key) or plan.sites.has(key) or plan.stops.has(key) or plan.shafts.has(key) or plan.is_wet(key) or plan.ash_at(key) > 0:
				continue
			var d := absf(Vector2(key - c).length() - r * ring)
			if d < best:
				best = d
				pick = key
	return pick


## 바다로 뻗다 끊긴 붉은 다리: 바닷가 구역과 그 남쪽의 물뿐인 구역
static func _bridge(plan: Region, t: Dictionary) -> void:
	var best := INF
	var pick := Vector2i(-1, -1)
	for x in range(int(t["x"]) - int(t["r"]), int(t["x"]) + int(t["r"]) + 1):
		if x < 3 or x > Region.SW - 4:
			continue
		var coast := plan.coast_y(x * Region.S + 32)
		var key := Vector2i(x, floori(coast / Region.S))
		var inner := coast - key.y * Region.S
		if inner < 18.0 or inner > 46.0 or plan.places.has(key) or plan.sites.has(key) or plan.stops.has(key) or plan.places.has(key + Vector2i.DOWN) or key.y > Region.SH - 4:
			continue
		var d := absf(x - float(t["x"]) - 3.0)
		if d < best:
			best = d
			pick = key
	if pick.x < 0:
		return
	plan.places[pick] = "redbridge_a"
	plan.places[pick + Vector2i.DOWN] = "redbridge_b"
	plan.roads[pick.y * Region.SW + pick.x] |= 2


# ---------------------------------------------------------------- 짓기 (다른 스레드)

static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	if id.begins_with("redbridge"):
		_deck(s, rng, id)
		return
	if id.begins_with("land_"):
		_land(s)
	for op: Array in LAYOUTS[id]:
		if op[0] == "b":
			s.fill_rect(Rect2i(s.ox + op[1], s.oy + op[2], op[3], op[4]).grow(1), ".")
	for op: Array in LAYOUTS[id]:
		match op[0]:
			"m":
				_clear(s, op[1], Vector2i(s.ox + op[2], s.oy + op[3]), op[4])
				Plants.put(s, Vector2i(s.ox + op[2], s.oy + op[3]), op[1], op[4])
			"over":
				_clear(s, op[1], Vector2i(s.ox + op[2], s.oy + op[3]), op[4])
				over(s, Vector2i(s.ox + op[2], s.oy + op[3]), op[1], op[4], op[5], op[6])
			"walls":
				for i: int in [10, 15, 20, 40, 45, 50]:
					for at: int in [6, 56]:
						Plants.put(s, Vector2i(s.ox + i, s.oy + at), "curtainwall", 0)
						Plants.put(s, Vector2i(s.ox + at, s.oy + i), "curtainwall", 1)
			"keep": _castle(s, rng)
			_: Places._do(s, rng, op)
	if id in ["mine", "sheriffs", "ranch", "roadside"]:
		pass
	elif id.begins_with("land_"):
		s._paint.append([Rect2i(s.ox, s.oy, 64, 64), Sector.WALK])
		if id != "land_e":
			_fill(s, rng, ["teacup", "swing", "ship", "drop"], 2)
			_fill(s, rng, ["stallc", "stallf", "cart", "balloon", "parasol", "cone", "stallc"], 9)
		for y in range(5, 60):
			for x in range(5, 60):
				var c := Vector2i(s.ox + x, s.oy + y)
				if s.tile_at(c) == "," and rng.randf() < 0.035:
					s.set_tile(c, "t")
	else:
		s._paint.append([Rect2i(s.ox + 4, s.oy + 4, 56, 56), Sector.WALK])
	if id.begins_with("land_"):
		for i in 16:
			Traces.foe(s, Vector2i(s.ox + rng.randi_range(8, 56), s.oy + rng.randi_range(8, 56)))
		for i in 3:
			Aftermath.body(s, rng, Vector2i(s.ox + rng.randi_range(8, 56), s.oy + rng.randi_range(28, 36)), "fallen")


## 남은 풀밭에 이것저것 더 놓아요
static func _fill(s: Sector, rng: RandomNumberGenerator, ids: Array, left: int) -> void:
	for i in left * 30:
		if left <= 0:
			return
		var c := Vector2i(s.ox + rng.randi_range(7, 57), s.oy + rng.randi_range(7, 57))
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		var turn := rng.randi_range(0, 1) if id in TURN else 0
		var size := Plants.span(id, turn)
		var ok := true
		for y in range(-1, size.y + 1):
			for x in range(-1, size.x + 1):
				ok = ok and s.tile_at(c + Vector2i(x, y)) == ","
		if ok and Plants.put(s, c, id, turn):
			left -= 1


## 명물이 설 자리의 나무를 치워요
static func _clear(s: Sector, id: String, cell: Vector2i, lay_: int) -> void:
	var size := Plants.span(id, lay_)
	for y in size.y:
		for x in size.x:
			if s.tile_at(cell + Vector2i(x, y)) == "t":
				s.set_tile(cell + Vector2i(x, y), ",")


## 가운데로 지나다니는 것 (패루, 성문, 머리 위의 등). 긴 쪽으로 from~to 칸은 비어 있고 나머지는 막혀요
static func over(s: Sector, cell: Vector2i, id: String, turn: int, from: int, to: int) -> bool:
	var size := Plants.span(id, turn)
	for y in size.y:
		for x in size.x:
			var c := cell + Vector2i(x, y)
			if not ".,:".contains(s.tile_at(c)) or s.tile_at(c) == "" or s.things.has(c) or s.sealed(c) or s._vehicle_near(c, 2.0):
				return false
	var main := cell + size - Vector2i.ONE
	for y in size.y:
		for x in size.x:
			var c := cell + Vector2i(x, y)
			var k := y if turn else x
			var free := k >= from and k <= to
			if c == main:
				if free:
					s.things[c] = {"id": "machover", "rot": turn, "m": id}
				else:
					Traces.put(s, c, "mach", turn, {"m": id})
			elif free:
				s.things[c] = {"id": "machover", "rot": turn, "of": [main.x, main.y]}
			else:
				Traces.put(s, c, "part", 0, {"of": [main.x, main.y]})
	return true


## 꿈나라 랜드의 바닥: 잔디 사이로 십자 길이 이웃 조각까지 이어지고, 바깥쪽에는 담이 있어요
static func _land(s: Sector) -> void:
	var open := s.open
	Plants._yard(s, open, 15)
	for y in 64:
		for x in 64:
			var c := Vector2i(s.ox + x, s.oy + y)
			if s.tile_at(c) == "." and not (x >= 29 and x <= 35 or y >= 29 and y <= 35) and x > (0 if open & 1 else 5) and y > (0 if open & 2 else 5) and x < (63 if open & 4 else 60) and y < (63 if open & 8 else 60):
				s.set_tile(c, ",")
	s.fill_rect(Rect2i(s.ox + 24, s.oy + 24, 17, 17), ".")


## 본성: 안에 들어갈 수 있는 다섯 층짜리 건물에 현관과 큰 탑들을 기대어 세우고, 옥상에 첨탑과 뾰족지붕을 얹어요
static func _castle(s: Sector, rng: RandomNumberGenerator) -> void:
	var r := Rect2i(s.ox + 15, s.oy + 12, 34, 22)
	Buildings.build(s, rng, r, "castle", 5)
	var b: Dictionary = s.buildings[-1]
	if b["type"] != "castle" or int(b["roof"]) != 5:
		return
	over(s, Vector2i(s.ox + 26, s.oy + 34), "porch", 0, 4, 7)
	for c: Vector2i in [Vector2i(15, 34), Vector2i(44, 34), Vector2i(49, 12), Vector2i(49, 29)]:
		Plants.put(s, Vector2i(s.ox, s.oy) + c, "bastion", 0)
	var high := 0
	for e: Array in [["spire", 26, 16], ["keeproof", 15, 15], ["keeproof", 39, 15], ["turret", 15, 30], ["turret", 21, 30], ["turret", 39, 30], ["turret", 45, 30]]:
		var size: Array = SIZE[e[0]]
		var main := Vector2i(s.ox + e[1] + size[0] - 1, s.oy + e[2] + size[1] - 1)
		for y in int(size[1]):
			for x in int(size[0]):
				s.tops[main - Vector2i(x, y)] = {"id": "part", "of": [main.x, main.y]}
		s.tops[main] = {"id": "mach", "rot": 0, "m": e[0]}
		high = maxi(high, size[2])
	b["cap"] = high                  # 지붕 위로 얼마나 더 솟았는지 (iso_view.gd의 _find_talls)


## 성의 문: 현관 아치 밑에 넓게 하나, 양옆에 작은 문
static func doors(w: Sector, r: Rect2i, gaps: Dictionary) -> void:
	for at: Vector2i in [Vector2i(16, 21), Vector2i(17, 21), Vector2i(0, 10), Vector2i(33, 10)]:
		w.set_tile(r.position + at, "o")
		gaps[r.position + at] = true


## 옥좌의 방: 안쪽 가운데에 옥좌, 양쪽으로 돌기둥과 갑옷, 그 앞에 긴 의자들
static func throne(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary) -> void:
	var mid := room.size.x / 2
	Plants._set_one(w, rng, home, gaps, room.position + Vector2i(mid - 1, 1), "throne", 0)
	var y := 3
	while y < room.size.y - 2:
		for x: int in [mid - 5, mid + 5]:
			if x > 0 and x < room.size.x - 1:
				Plants._set_one(w, rng, home, gaps, room.position + Vector2i(x, y), "pillar", 0)
		for x: int in [0, room.size.x - 1]:
			if rng.randf() < 0.85:
				Plants._set_one(w, rng, home, gaps, room.position + Vector2i(x, y + 1), "armor", 1)
		if y >= 6:
			for x: int in [mid - 4, mid - 3, mid + 3, mid + 4]:
				if rng.randf() < 0.8:
					Plants._set_one(w, rng, home, gaps, room.position + Vector2i(x, y), "bench", 0)
		y += 3
	Interiors._line(w, rng, home, room, gaps, "N", ["armor", "plant", "bookshelf"], 6)


## 다리: 아홉 칸 폭의 상판이 바다로 나가다가 가운데에서 끊겨요. 양쪽 줄이 난간이에요
static func _deck(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	const X := 28
	var end := 64 if id == "redbridge_a" else 27
	for y in range(3 if id == "redbridge_a" else 0, end):
		for x in 9:
			if id == "redbridge_b" and y > end - 5 and rng.randf() < (y - end + 6) * 0.17:
				continue              # 부서진 끝
			s.set_tile(Vector2i(s.ox + X + x, s.oy + y), ".")
	for x: int in [X + 1, X + 7]:
		s._paint.append([Rect2i(s.ox + x, s.oy, 1, end), Sector.WALK])
	s._paint.append([Rect2i(s.ox + X + 2, s.oy + 3, 5, end), Sector.ASPHALT])
	s._paint.append([Rect2i(s.ox + X + 4, s.oy + 4, 1, end), Sector.YELLOW_Y])
	if id == "redbridge_a":
		over(s, Vector2i(s.ox + X, s.oy + 42), "redtower", 0, 2, 6)
		for x: int in [X, X + 8]:
			over(s, Vector2i(s.ox + x, s.oy + 44), "cable", 0, 9, 8)
		if s.tile_at(Vector2i(s.ox + 12, s.oy + 10)) == ".":
			Buildings.build(s, rng, Rect2i(s.ox + 10, s.oy + 8, 11, 8), "shop", 2)
		s._add_vehicle(rng, "bus", Vector2i(s.ox + X + 3, s.oy + 38), 1.57, 0.5)
	else:
		for i in 3:
			s._add_vehicle(rng, ["car", "taxi", "van"][i], Vector2i(s.ox + X + 3 + i % 2 * 2, s.oy + 5 + i * 6), 1.57, 0.5)
		Traces.pile(s, Vector2i(s.ox + X + 4, s.oy + 21), {"food": 2, "water": 2, "medkit": 1}, false)
	for i in 7:
		Traces.foe(s, Vector2i(s.ox + X + rng.randi_range(2, 6), s.oy + rng.randi_range(6, end - 6)))


# ---------------------------------------------------------------- 건물과 거리의 옷

## 방금 지은 건물에 이 도시의 겉모습을 적어 둬요 (buildings.gd의 build)
static func mark(s: Sector, b: Dictionary) -> void:
	if b["type"] == "castle":
		b["face"] = "palace"
	if s.theme == "":
		return
	var mix := Region._hash(int(b["x"]) + 5, int(b["y"]) * 3)
	var own: Dictionary = Villages.LIST.get(s.village, {})
	var group: String = GROUP.get(b["type"], "")
	var all: Array = own.get("wall", {}).get(group, FACE.get(s.theme, {}).get(group, []))
	b["th"] = s.theme
	if not all.is_empty() and all[(mix >> 4) % all.size()] != "":
		b["face"] = all[(mix >> 4) % all.size()]
	if not own.is_empty():               # 마을마다 다른 벽과 지붕의 색 (iso_view.gd)
		b["top"] = own["top"][(mix >> 9) % own["top"].size()]
		if own.has("tint") and TINTS.has(b.get("face", "")):
			b["paint"] = own["tint"][(mix >> 6) % own["tint"].size()]
	# 낮은 집에는 뾰족지붕을 얹어요. 옥상이 없으니 단층에는 계단도 없어요
	if int(b["roof"]) <= 2 and b.get("face", "") in STEEP and not Buildings.TYPES[b["type"]].get("pitched", false):
		b["pit"] = true
		if int(b["roof"]) == 1:
			b["st"] = false
	if s.theme in ["glass", "neon"] and int(b["roof"]) >= 6 and mix % 3 == 0:
		b["scr"] = 1 + (mix >> 8) % 8      # 벽을 덮은 큰 화면


static func city(s: Sector, d: Dictionary) -> void:
	var more: Dictionary = CITY.get(s.theme, {}).get({Region.DOWN: "down", Region.RES: "res"}.get(s.kind, "com"), {})
	d.merge(more, true)


## 넓은 대로가 있는 구역을 꾸며요. xs, ys = 구획들 (둘이면 사이에 안쪽 길이 있어요)
static func dress(s: Sector, rng: RandomNumberGenerator, xs: Array[Vector2i], ys: Array[Vector2i]) -> void:
	var cx := xs[0].x + xs[0].y if xs.size() == 2 else -1        # 안쪽 길 서쪽 인도의 칸
	var cy := ys[0].x + ys[0].y if ys.size() == 2 else -1
	if s.theme == "china":
		for e: Array in [[cx, 0], [cy, 1]]:
			var c: int = e[0]
			if c < 0:
				continue
			var cross := cy if e[1] == 0 else cx
			for v: int in [Sector.AVENUE + 2, Sector.S - 4]:
				over(s, Vector2i(s.ox + c, s.oy + v) if e[1] == 0 else Vector2i(s.ox + v, s.oy + c), "paifang", e[1], 1, 3)
			for v in range(Sector.AVENUE + 6, Sector.S - 6, 5):
				if cross < 0 or v < cross - 1 or v > cross + 5:
					over(s, Vector2i(s.ox + c, s.oy + v) if e[1] == 0 else Vector2i(s.ox + v, s.oy + c), "lanterns", e[1], 0, 4)
	var ids: Array = CURB.get(s.theme, [])
	if ids.is_empty():
		return
	for i in 5 if s.theme == "china" else 2:
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		var turn := 1 if SIZE[id][0] == SIZE[id][1] or id in TURN and rng.randf() < 0.5 else 0
		var v := rng.randi_range(12, 56)
		if turn == 1 and SIZE[id][0] == SIZE[id][1]:
			turn = 0
			if rng.randf() < 0.5:
				Plants.put(s, Vector2i(s.ox + Sector.AVENUE, s.oy + v), id, 0)
				continue
		Plants.put(s, Vector2i(s.ox + Sector.AVENUE, s.oy + v) if turn else Vector2i(s.ox + v, s.oy + Sector.AVENUE), id, turn)


## 보통 동네의 풀밭에 하나둘
static func lawn(s: Sector, rng: RandomNumberGenerator) -> void:
	if Villages.LIST.has(s.village) and s.kind != Region.START:
		Villages.fields(s, rng, s.village)
		return
	var ids: Array = LAWN.get(s.theme, [])
	if ids.is_empty() or s.kind == Region.START:
		return
	_fill(s, rng, ids, 2)


## 도시로 들어오는 길목의 큰 간판. 북쪽이나 서쪽이 들판인 구역의 길가에 서요
static func welcome(s: Sector, plan: Region, flags: int) -> void:
	if plan.kind_at(s.key) != Region.WILD or flags == 0 or s.place != "" or plan.sites.has(s.key):
		return
	for d: Vector2i in WorldMap.DIRS:
		var k := s.key + d
		if plan.kind_at(k) == Region.WILD or plan.ash_at(k) > 0:
			continue
		var name: String = plan.town_at(k).get("name", "")
		# 바깥에서부터 도시로 곧장 들어가는 길이 이 구역의 변을 따라 나 있을 때만
		var way := 1 if d.x == 0 else 2
		if name == "" or flags & way == 0 or plan.kind_at(s.key - d) != Region.WILD or plan.roads[(s.key.y - d.y) * Region.SW + s.key.x - d.x] & way == 0:
			continue
		var at := Vector2i(5, 40 if d.y > 0 else 12) if d.x == 0 else Vector2i(40 if d.x > 0 else 12, 5)
		var c := Vector2i(s.ox, s.oy) + at
		for x in range(-1, 4):
			for y in range(-1, 3):
				if s.tile_at(c + Vector2i(x, y)) in ["t", "R"]:
					s.set_tile(c + Vector2i(x, y), ",")
		if Plants.put(s, c, "welcome", 0):
			s.things[c + Vector2i(2, 0)]["town"] = Region.TOWN_NAMES.find(name)
		return


## 카지노 호텔 1층: 슬롯머신이 줄지어 있고 사이사이에 룰렛판이 있어요
static func casino(w: Sector, rng: RandomNumberGenerator, home: Rect2i, room: Rect2i, gaps: Dictionary) -> void:
	Interiors._line(w, rng, home, room, gaps, "N", ["bar"], 4)
	Interiors._by_door(w, rng, home, room, gaps, "register", 2)
	var y := 2
	var row := 0
	while y < room.size.y - 1:
		var x := 1
		while x < room.size.x - 1:
			if row % 3 == 2:
				Plants._set_one(w, rng, home, gaps, room.position + Vector2i(x, y), "roulette", 0)
				x += 4
			else:
				if x % 6 != 5 and rng.randf() < 0.92:
					Plants._set_one(w, rng, home, gaps, room.position + Vector2i(x, y), "slot", 0)
				x += 1
		y += 3 if row % 3 == 2 else 2
		row += 1


# ---------------------------------------------------------------- 그리기 (iso_view.gd)

## 이 구역의 나무. 빈 글자면 원래 나무
static func tree(plan: Region, key: Vector2i) -> String:
	if plan != null and key.y >= 0 and plan.rank_at(key) == 0:
		var own: Dictionary = Villages.LIST.get(plan.town_at(key).get("name", ""), {})
		if own.has("tree"):
			return own["tree"]
	return Park.tree(plan, key) if Park.inside(plan.places.get(key, "")) else TREE.get(at(plan, key), "")
