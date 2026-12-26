class_name Park
extends RefCounted
## 꿈나라 랜드: 애쉬포드의 4분의 1을 차지하는 놀이동산
##   claim   도시의 어느 쪽을 놀이동산으로 할지 고르고, 정문과 중앙 거리와 성과 열 가지 테마 구역을 나눠요 (지도를 만들 때 한 번)
##   lay     구역 하나를 지어요. 길의 모양 다섯 가지와, 테마마다 있는 작은 자리(18x18칸)와 큰 자리(34x34칸)를 짜 맞춰요
## 정문은 도심을 보고, 중앙 거리가 성까지 곧장 이어지고, 테마 구역들이 성을 부채꼴로 둘러싸요

const NAME := "꿈나라 랜드"
## 테마 → [이름, 건물의 성격(themes.gd), 지도의 색, 서커스 천막처럼 예전부터 있던 배치]
const LANDS := {
	"speed": ["질주 구역", "neon", "d88a5a", "land_a"], "fairy": ["동화 구역", "magic", "e0a0c8", "land_b"], "circus": ["서커스 구역", "magic", "d86a6a", "land_c"], "dino": ["공룡 구역", "log", "7a9a4a", "land_d"], "water": ["물놀이 구역", "diner", "6ab4d0", "land_f"],
	"west": ["서부 구역", "western", "c89a62", ""], "future": ["미래 구역", "glass", "a8b4d8", ""], "ghost": ["유령 구역", "campus", "7a6a8a", ""], "world": ["세계 마을", "", "a8c08a", ""], "pirate": ["해적 구역", "harbor", "5a8a9a", ""],
}
## 테마 → [길바닥의 색, 풀밭의 색, 나무 (빈 글자면 보통 나무), 빈 풀밭에 드문드문 놓는 것들]
const LOOK := {
	"speed": ["8f97a6", "ffffff", "palm", ["ship", "swing", "stallc", "cart", "stallf", "parasol", "topiary"]],
	"fairy": ["f0b8c4", "e6ffd8", "cherry", ["mushroom", "topiary", "teacup", "mushroom", "lollipop", "cherry", "stallc", "hotair"]],
	"circus": ["f2cf9a", "ffffff", "", ["ship", "stallc", "swing", "stallf", "balloon", "teacup", "donut", "topiary"]],
	"dino": ["b39a78", "d6e8a8", "", ["dino", "rex", "wagon", "longneck", "totem"]],
	"water": ["a9dcec", "f0ffe0", "palm", ["slide", "parasol", "stallf", "parasol", "palm", "cone", "teacup"]],
	"west": ["c98f5e", "ffffff", "cactus", ["cactus", "wagon", "windpump", "cactus", "watertower", "totem", "container"]],
	"future": ["dfe9ff", "c8f0e0", "topiary", ["robot", "supertree", "topiary", "robot", "supertree", "cart", "biodome"]],
	"ghost": ["7d7488", "a49a90", "deadtree", ["deadtree", "tomb", "deadtree", "wagon", "tomb", "founder"]],
	"world": ["e0a890", "f4ffe4", "cherry", ["lion", "founder", "cherry", "totem", "stallf", "pavilion", "jars", "topiary", "stallc"]],
	"pirate": ["b48a62", "f0eec0", "palm", ["palm", "jars", "ship", "totem", "stallf", "parasol", "palm"]],
	"": ["f0d2c4", "f0ffe4", "palm", []],
}
const RING: Array[String] = ["fairy", "circus", "speed", "future", "water", "pirate", "dino", "west", "ghost", "world"]
const FOLK: Array[String] = ["hanok", "canal", "alpine", "china"]      # 세계 마을은 구역마다 나라가 달라요

## 어디에나 있는 자리들. ["m", 이름, x, y, 방향]  ["row", 이름, x, y, 몇 개, dx, dy]  ["g", x, y, 폭, 높이, 바닥]  ["pond", 가운데 x, y, 반지름 x, y, 둘레 바닥]  ["b", x, y, 폭, 높이, 종류, 층]  ["trees", 비율]  ["v", 탈것, x, y, 방향, 망가졌을 확률]  ["fence", x, y, 폭, 높이, 틈들]
const COMMON := [
	[["g", 0, 0, 18, 18, "."], ["b", 1, 1, 13, 9, "restaurant", 1], ["row", "parasol", 1, 13, 5, 3, 0], ["row", "parasol", 3, 16, 5, 3, 0], ["m", "cart", 15, 5, 1]],
	[["b", 4, 2, 10, 7, "kiosk", 1], ["m", "balloon", 2, 11, 0], ["m", "cone", 15, 11, 0], ["m", "cart", 6, 13, 0], ["m", "stallc", 11, 13, 0], ["trees", 0.05]],
	[["g", 4, 4, 10, 10, "."], ["m", "fountain", 6, 6, 0], ["m", "topiary", 3, 3, 0], ["m", "topiary", 14, 3, 0], ["m", "topiary", 3, 14, 0], ["m", "topiary", 14, 14, 0], ["row", "cherry", 1, 8, 2, 15, 0], ["row", "cherry", 8, 1, 2, 0, 15]],
	[["pond", 9, 9, 7, 5, ":"], ["m", "parasol", 1, 2, 0], ["m", "parasol", 15, 15, 0], ["m", "stallf", 1, 16, 0], ["trees", 0.1]],
	[["b", 1, 2, 15, 10, "shop", 2], ["row", "balloon", 3, 14, 3, 5, 0], ["trees", 0.03]],
]
## 테마마다의 작은 자리들
const SPOTS := {
	"speed": [
		[["g", 3, 3, 12, 12, "."], ["m", "drop", 7, 6, 0], ["m", "stallc", 3, 14, 0], ["m", "stallf", 12, 14, 0], ["m", "balloon", 3, 3, 0], ["trees", 0.03]],
		[["g", 0, 1, 18, 15, "."], ["g", 4, 5, 10, 7, ","], ["row", "topiary", 5, 6, 3, 4, 0], ["v", "scooter", 2, 3, 0.0, 0.4], ["v", "scooter", 8, 2, 0.0, 0.5], ["v", "motorcycle", 15, 8, 1.57, 0.4], ["v", "scooter", 9, 14, 3.14, 0.5], ["v", "motorcycle", 2, 11, 1.57, 0.6]],
		[["m", "swing", 1, 1, 0], ["m", "drop", 11, 11, 0], ["m", "cart", 2, 13, 0], ["m", "cone", 14, 3, 0]],
		[["g", 0, 0, 18, 18, "."], ["b", 1, 1, 14, 10, "pcbang", 1], ["row", "stallc", 2, 14, 3, 5, 0]],
		[["m", "drop", 1, 1, 0], ["m", "drop", 13, 1, 0], ["m", "drop", 7, 11, 0], ["m", "balloon", 8, 5, 0], ["trees", 0.04]],
	],
	"fairy": [
		[["g", 2, 2, 14, 14, "."], ["m", "carousel", 4, 4, 0], ["row", "topiary", 2, 2, 2, 13, 0], ["row", "topiary", 2, 15, 2, 13, 0]],
		[["m", "teacup", 1, 1, 0], ["m", "teacup", 10, 9, 0], ["row", "lollipop", 9, 1, 4, 2, 1], ["row", "lollipop", 1, 10, 4, 2, 1]],
		[["m", "mushroom", 1, 1, 0], ["m", "mushroom", 11, 2, 0], ["m", "mushroom", 2, 11, 0], ["m", "mushroom", 12, 12, 0], ["row", "lollipop", 8, 3, 5, 0, 3], ["trees", 0.03]],
		[["m", "hotair", 2, 2, 0], ["m", "hotair", 11, 10, 0], ["m", "cart", 12, 3, 0], ["row", "cherry", 1, 12, 3, 3, 1]],
		[["b", 2, 2, 12, 8, "cafe", 1], ["m", "mushroom", 2, 12, 0], ["m", "mushroom", 12, 12, 0], ["row", "lollipop", 8, 12, 3, 0, 2]],
		[["m", "swing", 6, 6, 0], ["row", "cherry", 1, 1, 4, 5, 0], ["row", "cherry", 1, 16, 4, 5, 0], ["row", "lollipop", 2, 5, 3, 0, 4], ["row", "lollipop", 15, 5, 3, 0, 4]],
	],
	"circus": [
		[["m", "bigtop", 4, 3, 0], ["m", "stallc", 2, 14, 0], ["m", "stallf", 6, 14, 0], ["m", "stallc", 11, 14, 0], ["m", "balloon", 15, 11, 0]],
		[["g", 0, 0, 18, 18, "."], ["row", "stallc", 1, 2, 4, 4, 0], ["row", "stallf", 1, 8, 4, 4, 0], ["row", "stallc", 1, 14, 4, 4, 0], ["m", "balloon", 9, 5, 0], ["m", "balloon", 5, 11, 0]],
		[["m", "ship", 1, 2, 0], ["m", "ship", 9, 9, 0], ["m", "cone", 13, 3, 0], ["m", "donut", 3, 13, 0]],
		[["m", "bigtop", 1, 1, 0], ["m", "swing", 11, 11, 0], ["m", "cart", 2, 14, 0], ["m", "balloon", 14, 4, 0]],
		[["m", "teacup", 2, 2, 0], ["m", "ship", 10, 3, 0], ["b", 4, 11, 11, 6, "kiosk", 1]],
	],
	"dino": [
		[["m", "longneck", 4, 5, 0], ["m", "dino", 2, 13, 0], ["trees", 0.16]],
		[["m", "rex", 2, 2, 0], ["m", "rex", 9, 11, 0], ["g", 2, 7, 13, 3, ":"], ["trees", 0.13]],
		[["g", 2, 2, 14, 13, ":"], ["m", "dino", 3, 4, 0], ["m", "dino", 10, 8, 0], ["m", "dino", 3, 12, 0], ["trees", 0.08]],
		[["g", 0, 0, 18, 18, "."], ["b", 1, 1, 15, 11, "museum", 1], ["m", "rex", 2, 14, 0], ["m", "stallf", 13, 15, 0]],
		[["pond", 9, 10, 7, 5, ":"], ["m", "longneck", 4, 1, 0], ["trees", 0.18]],
	],
	"water": [
		[["g", 0, 0, 18, 18, ":"], ["g", 3, 3, 12, 9, "~"], ["row", "parasol", 1, 14, 6, 3, 0], ["row", "parasol", 2, 16, 5, 3, 0], ["row", "palm", 0, 1, 2, 17, 0]],
		[["g", 0, 0, 18, 18, "."], ["m", "slide", 1, 1, 0], ["m", "slide", 9, 1, 0], ["g", 1, 7, 16, 7, "~"], ["row", "parasol", 2, 15, 5, 3, 0]],
		[["g", 1, 1, 16, 16, "~"], ["g", 5, 5, 8, 8, ","], ["g", 8, 13, 2, 4, "."], ["g", 8, 1, 2, 4, "."], ["m", "palm", 6, 6, 0], ["m", "palm", 11, 6, 0], ["m", "palm", 6, 11, 0], ["m", "parasol", 9, 8, 0]],
		[["g", 0, 0, 18, 18, ":"], ["b", 2, 2, 12, 8, "beachshop", 1], ["row", "parasol", 2, 13, 5, 3, 0], ["row", "palm", 1, 16, 4, 5, 0]],
		[["m", "slide", 5, 2, 0], ["g", 3, 8, 12, 7, "~"], ["m", "stallf", 1, 16, 0], ["m", "cone", 15, 16, 0], ["row", "palm", 1, 3, 2, 0, 5]],
	],
	"west": [
		[["g", 0, 0, 18, 18, ":"], ["b", 1, 1, 13, 9, "bar", 2], ["m", "wagon", 3, 13, 0], ["m", "wagon", 10, 13, 1], ["m", "cactus", 16, 3, 0], ["m", "cactus", 1, 16, 0]],
		[["g", 0, 0, 18, 18, ":"], ["m", "headframe", 2, 2, 0], ["m", "watertower", 12, 3, 0], ["m", "wagon", 9, 9, 0], ["m", "container", 3, 12, 0], ["row", "cactus", 12, 12, 3, 2, 2]],
		[["g", 0, 0, 18, 18, ":"], ["row", "cactus", 2, 2, 4, 4, 1], ["row", "cactus", 1, 9, 4, 5, 1], ["row", "cactus", 3, 14, 4, 4, 0], ["m", "wagon", 8, 6, 0], ["m", "totem", 13, 10, 0]],
		[["fence", 2, 2, 14, 14, [[8, 15], [9, 15]]], ["m", "windpump", 5, 5, 0], ["m", "wagon", 9, 6, 0], ["m", "wagon", 5, 11, 1], ["m", "watertower", 11, 10, 0]],
		[["g", 0, 0, 18, 18, ":"], ["b", 1, 2, 8, 9, "police", 1], ["b", 10, 2, 7, 9, "grocer", 1], ["m", "wagon", 7, 14, 0], ["m", "totem", 2, 14, 0], ["m", "cactus", 15, 15, 0]],
	],
	"future": [
		[["g", 3, 3, 12, 12, "."], ["m", "rocket", 6, 6, 0], ["row", "robot", 2, 2, 2, 12, 0], ["row", "robot", 2, 14, 2, 12, 0]],
		[["m", "biodome", 4, 3, 0], ["m", "supertree", 1, 13, 0], ["m", "supertree", 12, 13, 0], ["trees", 0.04]],
		[["m", "supertree", 1, 1, 0], ["m", "supertree", 12, 2, 0], ["m", "supertree", 6, 11, 0], ["m", "robot", 8, 6, 0], ["pond", 14, 13, 3, 3, "."]],
		[["g", 0, 0, 18, 18, "."], ["b", 2, 1, 13, 10, "office", 4], ["row", "robot", 2, 14, 4, 4, 0]],
		[["g", 0, 0, 18, 18, "."], ["m", "drop", 2, 2, 0], ["m", "rocket", 10, 2, 0], ["m", "robot", 2, 12, 0], ["m", "cart", 8, 13, 0], ["m", "robot", 14, 13, 0]],
	],
	"ghost": [
		[["fence", 1, 1, 16, 16, [[8, 16], [9, 16]]], ["row", "tomb", 3, 3, 4, 3, 0], ["row", "tomb", 3, 6, 4, 3, 0], ["row", "tomb", 3, 9, 4, 3, 0], ["row", "tomb", 3, 12, 4, 3, 0], ["m", "deadtree", 15, 4, 0], ["m", "deadtree", 2, 14, 0]],
		[["row", "deadtree", 1, 2, 5, 4, 0], ["row", "deadtree", 3, 6, 4, 4, 1], ["row", "deadtree", 1, 11, 5, 4, 0], ["row", "deadtree", 2, 15, 4, 4, 0], ["m", "tomb", 8, 9, 0]],
		[["b", 3, 2, 12, 10, "house", 2], ["m", "deadtree", 1, 3, 0], ["m", "deadtree", 16, 8, 0], ["row", "deadtree", 2, 14, 4, 4, 1], ["m", "tomb", 12, 13, 0]],
		[["pond", 9, 8, 6, 5, ","], ["row", "deadtree", 1, 1, 3, 7, 0], ["row", "deadtree", 1, 15, 5, 4, 0], ["m", "wagon", 13, 13, 0]],
		[["b", 2, 2, 14, 9, "museum", 1], ["row", "tomb", 2, 13, 4, 4, 0], ["m", "deadtree", 1, 16, 0], ["m", "deadtree", 16, 16, 0]],
	],
	"world": [
		[["g", 2, 2, 14, 14, "."], ["m", "pagoda", 5, 3, 0], ["m", "lion", 4, 11, 0], ["m", "lion", 11, 11, 0], ["row", "stallc", 2, 14, 4, 4, 0]],
		[["m", "mill", 2, 2, 0], ["m", "stallf", 10, 3, 0], ["m", "stallf", 13, 6, 1], ["m", "wagon", 9, 10, 0], ["row", "cherry", 2, 14, 5, 3, 0]],
		[["pond", 9, 8, 7, 6, "."], ["g", 6, 5, 6, 6, "."], ["g", 8, 10, 2, 6, "."], ["m", "pavilion", 7, 6, 0], ["m", "jars", 2, 16, 0], ["m", "totem", 6, 16, 0], ["m", "totem", 11, 16, 0]],
		[["g", 0, 0, 18, 18, ":"], ["m", "pyramid", 1, 1, 0], ["m", "palm", 16, 3, 0], ["m", "palm", 16, 9, 0], ["row", "palm", 1, 16, 4, 5, 0]],
		[["g", 0, 0, 18, 18, "."], ["m", "clock", 6, 3, 0], ["m", "founder", 3, 9, 0], ["m", "founder", 13, 9, 0], ["row", "topiary", 2, 13, 5, 3, 0], ["m", "cart", 7, 15, 0]],
		[["g", 0, 0, 18, 18, "."], ["m", "redtower", 4, 6, 0], ["row", "lion", 3, 11, 2, 11, 0], ["m", "stallf", 7, 14, 0]],
		[["b", 2, 2, 13, 9, "restaurant", 2], ["m", "bandstand", 2, 12, 0], ["row", "parasol", 9, 13, 3, 3, 0]],
	],
	"pirate": [
		[["g", 0, 0, 18, 18, ":"], ["m", "ship", 2, 2, 0], ["m", "ship", 9, 8, 0], ["row", "palm", 1, 8, 2, 4, 3], ["m", "jars", 3, 15, 0], ["m", "stallf", 12, 15, 0]],
		[["pond", 9, 8, 8, 7, ":"], ["g", 6, 5, 6, 6, ":"], ["g", 8, 10, 2, 7, "."], ["m", "lighthouse", 7, 6, 0], ["row", "palm", 0, 0, 2, 17, 0]],
		[["g", 0, 0, 18, 18, "."], ["b", 1, 1, 13, 9, "bar", 2], ["m", "jars", 15, 3, 1], ["m", "wagon", 3, 13, 0], ["m", "stallf", 10, 13, 0], ["m", "palm", 16, 14, 0]],
		[["g", 0, 0, 18, 18, ":"], ["row", "palm", 2, 1, 4, 4, 1], ["row", "palm", 1, 14, 5, 4, 0], ["m", "totem", 8, 8, 0], ["m", "jars", 5, 9, 0], ["m", "jars", 11, 7, 0], ["m", "parasol", 3, 6, 0], ["m", "parasol", 14, 10, 0]],
		[["m", "slide", 2, 2, 0], ["g", 2, 8, 14, 7, "~"], ["row", "palm", 1, 16, 5, 4, 0], ["m", "stallf", 12, 3, 0]],
	],
}
## 테마마다 하나뿐인 대표 (34x34칸)
const GRAND := {
	"speed": [["g", 0, 15, 34, 4, "."], ["m", "megacoaster", 0, 1, 0], ["m", "drop", 1, 21, 0], ["m", "drop", 30, 21, 0], ["m", "coaster", 6, 22, 0], ["m", "coaster", 6, 28, 0], ["m", "stallc", 7, 17, 0], ["m", "stallf", 13, 17, 0], ["m", "cart", 20, 17, 0], ["m", "balloon", 26, 17, 0]],
	"fairy": [["g", 8, 8, 18, 18, "."], ["m", "carousel", 12, 12, 0], ["m", "hotair", 1, 1, 0], ["m", "hotair", 28, 1, 0], ["m", "mushroom", 1, 28, 0], ["m", "mushroom", 7, 29, 0], ["m", "mushroom", 29, 28, 0], ["m", "mushroom", 23, 29, 0], ["m", "teacup", 1, 14, 0], ["m", "teacup", 27, 14, 0], ["row", "lollipop", 9, 7, 6, 3, 0], ["row", "lollipop", 9, 26, 6, 3, 0], ["row", "topiary", 9, 9, 2, 15, 0], ["row", "topiary", 9, 24, 2, 15, 0], ["row", "cherry", 9, 2, 5, 4, 0]],
	"circus": [["g", 5, 3, 24, 13, "."], ["m", "gianteye", 7, 6, 0], ["m", "bigtop", 1, 20, 0], ["m", "bigtop", 24, 20, 0], ["g", 11, 18, 12, 14, "."], ["row", "stallc", 11, 19, 4, 3, 0], ["row", "stallf", 11, 24, 4, 3, 0], ["row", "balloon", 12, 28, 4, 3, 0], ["m", "donut", 1, 3, 0], ["m", "cone", 31, 4, 0]],
	"dino": [["m", "volcano", 9, 2, 0], ["g", 6, 18, 22, 4, ":"], ["m", "rex", 1, 20, 0], ["m", "rex", 27, 20, 0], ["m", "longneck", 3, 26, 0], ["m", "longneck", 20, 27, 0], ["m", "dino", 13, 24, 0], ["m", "dino", 1, 6, 0], ["trees", 0.12]],
	"water": [["m", "flume", 8, 0, 0], ["g", 0, 13, 34, 21, ":"], ["g", 4, 16, 26, 12, "~"], ["row", "parasol", 1, 15, 5, 0, 3], ["row", "parasol", 32, 15, 5, 0, 3], ["row", "parasol", 3, 30, 10, 3, 0], ["row", "parasol", 4, 32, 9, 3, 0], ["row", "palm", 2, 2, 3, 0, 4], ["row", "palm", 30, 2, 3, 0, 4]],
	"west": [["g", 0, 0, 34, 34, ":"], ["m", "goldhill", 7, 2, 0], ["m", "headframe", 1, 3, 0], ["m", "watertower", 30, 4, 0], ["b", 2, 19, 13, 9, "bar", 2], ["b", 19, 19, 12, 9, "shop", 1], ["m", "wagon", 4, 31, 0], ["m", "wagon", 13, 30, 1], ["m", "wagon", 24, 31, 0], ["row", "cactus", 2, 9, 3, 2, 3], ["row", "cactus", 29, 10, 3, 2, 2], ["m", "windpump", 16, 17, 0]],
	"future": [["g", 0, 0, 34, 34, "."], ["m", "geodome", 10, 4, 0], ["m", "rocket", 2, 3, 0], ["m", "rocket", 27, 3, 0], ["m", "supertree", 2, 21, 0], ["m", "supertree", 28, 21, 0], ["row", "robot", 8, 21, 5, 4, 0], ["g", 8, 25, 18, 7, "~"], ["m", "supertree", 2, 28, 0], ["m", "supertree", 28, 28, 0]],
	"ghost": [["m", "mansion", 10, 2, 0], ["g", 15, 13, 3, 21, "."], ["row", "tomb", 2, 17, 4, 3, 0], ["row", "tomb", 2, 21, 4, 3, 0], ["row", "tomb", 2, 25, 4, 3, 0], ["row", "tomb", 2, 29, 4, 3, 0], ["row", "tomb", 21, 17, 4, 3, 0], ["row", "tomb", 21, 21, 4, 3, 0], ["row", "tomb", 21, 25, 4, 3, 0], ["row", "tomb", 21, 29, 4, 3, 0], ["row", "deadtree", 2, 2, 3, 2, 4], ["row", "deadtree", 28, 2, 3, 2, 4], ["row", "deadtree", 13, 16, 5, 0, 4], ["row", "deadtree", 19, 16, 5, 0, 4]],
	"world": [["g", 0, 0, 34, 34, "."], ["m", "pyramid", 1, 1, 0], ["m", "pagoda", 26, 2, 0], ["m", "redtower", 16, 11, 0], ["m", "mill", 27, 13, 0], ["m", "clock", 3, 20, 0], ["m", "lighthouse", 28, 27, 0], ["m", "fountain", 14, 20, 0], ["m", "citygate", 12, 28, 0], ["m", "bandstand", 2, 28, 0], ["m", "pavilion", 23, 21, 0], ["row", "cherry", 17, 2, 4, 2, 1]],
	"pirate": [["g", 0, 0, 34, 34, ":"], ["pond", 17, 13, 16, 12, ":"], ["g", 9, 10, 15, 5, "."], ["g", 16, 15, 3, 14, "."], ["m", "galleon", 9, 10, 0], ["g", 26, 5, 5, 5, ":"], ["m", "lighthouse", 27, 6, 0], ["b", 2, 26, 11, 7, "bar", 1], ["m", "ship", 22, 28, 0], ["row", "palm", 0, 1, 3, 1, 9], ["row", "palm", 32, 2, 3, 0, 9], ["m", "jars", 14, 31, 0]],
}
## 큰 자리에 놓는 두 번째 것 (구역이 많으면 섞여요)
const LARGE := [
	[["m", "coaster", 6, 3, 0], ["m", "coaster", 6, 9, 0], ["m", "swing", 3, 16, 0], ["m", "drop", 25, 17, 0], ["b", 11, 22, 13, 9, "restaurant", 1], ["m", "teacup", 2, 26, 0], ["trees", 0.02]],
	[["m", "bigwheel", 11, 4, 0], ["pond", 17, 20, 13, 9, ":"], ["m", "stallc", 4, 9, 0], ["m", "stallf", 27, 9, 0], ["row", "cherry", 2, 31, 8, 4, 0], ["trees", 0.03]],
]
const STREET: Array[String] = ["shop", "cafe", "restaurant", "shop", "bookstore", "shop", "karaoke", "cafe", "convenience", "shop", "restaurant", "grocer"]


# ---------------------------------------------------------------- 자리 정하기 (지도를 만들 때 한 번)

static func inside(id: String) -> bool:
	return id.begins_with("land_") or id.begins_with("park_")


## 놀이동산 안쪽으로 이어진 쪽 (1 서, 2 북, 4 동, 8 남)
static func open(plan: Region, key: Vector2i) -> int:
	var out := 0
	for e: Array in [[1, Vector2i.LEFT], [2, Vector2i.UP], [4, Vector2i.RIGHT], [8, Vector2i.DOWN]]:
		if inside(plan.places.get(key + e[1], "")):
			out |= int(e[0])
	return out


## 구역의 테마 이름. 테마 구역이 아니면 빈 글자
static func land_of(plan: Region, key: Vector2i) -> String:
	return plan.park.get("cells", {}).get(key, {}).get("land", "")


static func theme(plan: Region, key: Vector2i) -> String:
	var land := land_of(plan, key)
	if land == "world":
		return FOLK[posmod(key.x * 3 + key.y * 5, FOLK.size())]
	return LANDS[land][1] if land != "" else "magic"


## 구역의 나무
static func tree(plan: Region, key: Vector2i) -> String:
	return LOOK[land_of(plan, key)][2]


## 이 구역의 길과 풀밭에 입히는 색. 놀이동산이 아니면 빈 목록
static func dye(plan: Region, key: Vector2i) -> Array:
	if not inside(plan.places.get(key, "")) or plan.places[key] == "park_lot":
		return []
	var look: Array = LOOK[land_of(plan, key)]
	return [Color(look[0]), Color(look[1])]


## 지도의 색
static func tint(plan: Region, key: Vector2i) -> Color:
	var land := land_of(plan, key)
	if land != "":
		return Color(LANDS[land][2])
	return Color({"land_e": "f0d8e8", "park_lot": "8f8d86", "land_i": "c8b0a0"}.get(plan.places.get(key, ""), "e0c8b0"))


static func claim(plan: Region, t: Dictionary) -> void:
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"]
	var from := c - Vector2i.ONE * (r + 2)
	var wide := r * 2 + 5
	var sums := PackedFloat32Array()            # 왼쪽 위에서부터 더한 불편함: 네모 하나를 단번에 재려고
	sums.resize((wide + 1) * (wide + 1))
	var urban := 0
	for y in wide:
		for x in wide:
			var k := from + Vector2i(x, y)
			var i := (y + 1) * (wide + 1) + x + 1
			urban += int(plan.kind_at(k) != Region.WILD and plan.town_at(k) == t)
			sums[i] = sums[i - 1] + sums[i - wide - 1] - sums[i - wide - 2] + _cost(plan, t, k)
	var best := INF
	var pick := Rect2i()
	var gate := Vector2i.ZERO
	for w in range(7, 12):
		var h := roundi(urban * 0.25 / w)
		if absi(w - h) > 2:
			continue
		for y in wide - h + 1:
			for x in wide - w + 1:
				var cost := sums[(y + h) * (wide + 1) + x + w] - sums[y * (wide + 1) + x + w] - sums[(y + h) * (wide + 1) + x] + sums[y * (wide + 1) + x]
				if cost >= best:
					continue
				var rect := Rect2i(from + Vector2i(x, y), Vector2i(w, h))
				var gap := c - (rect.position + rect.size / 2)
				for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
					if d.x * gap.x + d.y * gap.y < 3:
						continue
					var one := cost + (0.0 if d.x + d.y > 0 else 5.0)      # 남쪽이나 동쪽을 보는 정문은 앞모습이 잘 보여요
					var at := cell(rect, d, 0, 0)
					var front := at + d
					if plan.kind_at(front) == Region.WILD or plan.stops.has(at) or plan.shafts.has(at) or plan.is_wet(at):
						continue
					if plan.is_wet(cell(rect, d, depth(rect, d) / 2, 0)):
						one += 60.0
					if one < best:
						best = one
						pick = rect
						gate = d
	if best > 5000.0:
		return
	_build_plan(plan, t, pick, gate)


static func depth(rect: Rect2i, d: Vector2i) -> int:
	return rect.size.y if d.x == 0 else rect.size.x


## 정문 쪽에서 안으로 in 번째 줄, 가운데에서 옆으로 side 번째 구역
static func cell(rect: Rect2i, d: Vector2i, inn: int, side: int) -> Vector2i:
	var mid := rect.position + rect.size / 2
	match d:
		Vector2i.DOWN: return Vector2i(mid.x + side, rect.end.y - 1 - inn)
		Vector2i.UP: return Vector2i(mid.x + side, rect.position.y + inn)
		Vector2i.RIGHT: return Vector2i(rect.end.x - 1 - inn, mid.y + side)
	return Vector2i(rect.position.x + inn, mid.y + side)


## 이 구역을 놀이동산에 넣기가 얼마나 곤란한지
static func _cost(plan: Region, t: Dictionary, k: Vector2i) -> float:
	if k.x < 3 or k.y < 3 or k.x > Region.SW - 5 or k.y > Region.SH - 5 or plan.ash_at(k) > 0 or plan.kind_at(k) == Region.START or Vector2(k - Vector2i(t["x"], t["y"])).length() < 1.5:
		return 100000.0
	if plan.kind_at(k) == Region.WILD:
		return 2.0 + (12.0 if plan.is_wet(k) else 0.0) + (40.0 if plan.places.has(k) or plan.shafts.has(k) else 0.0)
	var out := 0.0
	out += 12.0 if plan.is_wet(k) else 0.0
	out += 60.0 if plan.stops.has(k) else 0.0
	out += 25.0 if plan.shafts.has(k) else 0.0
	out += 12.0 if plan.kind_at(k) == Region.SETTLE else 0.0
	out += 3.0 if plan.kind_at(k) == Region.DOWN else 0.0
	var id: String = plan.places.get(k, "")
	if id != "":
		out += 14.0 if _twin(id) else (40.0 if id in ["port", "beach"] else 1.0)
	return out + (1.5 if plan.sites.has(k) else 0.0)


## 여러 구역이 한 벌인 곳
static func _twin(id: String) -> bool:
	return id.get_slice("_", 0) in ["steel", "auto", "power", "refi", "chip", "univ", "stad"]


static func _build_plan(plan: Region, t: Dictionary, rect: Rect2i, d: Vector2i) -> void:
	var gate := cell(rect, d, 0, 0)
	var keys: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if not plan.stops.has(Vector2i(x, y)) and not plan.shafts.has(Vector2i(x, y)):      # 역과 비상구가 있는 구역은 그대로 둬요
				keys.append(Vector2i(x, y))
	_clear_out(plan, t, rect, keys, gate + d)
	# 정문 줄: 가운데가 정문, 그 옆이 주차장, 끝이 호텔
	var cells := {}
	var deep := depth(rect, d)
	var castle := cell(rect, d, deep / 2, 0)
	if not castle in keys:
		castle = keys.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return b if (b - castle).length_squared() < (a - castle).length_squared() else a)
	cells[castle] = {"id": "land_e", "land": ""}
	cells[gate] = {"id": "park_gate", "land": ""}
	for i in range(1, deep / 2):
		var k := cell(rect, d, i, 0)
		if k in keys and k != castle:
			cells[k] = {"id": "park_street", "land": "", "n": i}
	for k in keys:
		var side := absi((k - gate).x + (k - gate).y) if (k - gate).x * d.x + (k - gate).y * d.y == 0 else 0
		if side > 0 and not cells.has(k):
			cells[k] = {"id": "park_lot" if side <= 2 else "land_i", "land": ""}
	# 나머지를 성을 가운데 두고 부채꼴로 열 조각
	var rest: Array = keys.filter(func(k: Vector2i) -> bool: return not cells.has(k))
	var base := Vector2(d).angle()
	var turn := func(k: Vector2i) -> float: return fposmod(Vector2(k - castle).angle() - base, TAU)
	rest.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var p: float = turn.call(a)
		var q: float = turn.call(b)
		return p < q if not is_equal_approx(p, q) else (a - castle).length_squared() < (b - castle).length_squared())
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed + 90210
	var ring := RING.duplicate()
	if rng.randf() < 0.5:
		ring.reverse()
	for i in ring.size():
		var land: String = ring[i]
		var mine: Array = rest.slice(rest.size() * i / ring.size(), rest.size() * (i + 1) / ring.size())
		# 대표는 물이 없고 이 조각의 한가운데에 가까운 구역
		var mid := Vector2.ZERO
		for k: Vector2i in mine:
			mid += Vector2(k) / mine.size()
		mine.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var p := (Vector2(a) - mid).length() + (9.0 if plan.is_wet(a) else 0.0)
			var q := (Vector2(b) - mid).length() + (9.0 if plan.is_wet(b) else 0.0)
			return p < q if not is_equal_approx(p, q) else (a.y < b.y if a.y != b.y else a.x < b.x))
		var bag: Array[int] = []
		for j in mine.size():
			var k: Vector2i = mine[j]
			var one := {"id": "park_" + land, "land": land, "shape": [0, 1, 3, 4][(j + i) % 4], "q": []}
			if j == 0:
				one["shape"] = 2
				one["grand"] = true
			elif j == 1 and LANDS[land][3] != "" and not plan.is_wet(k):
				one["id"] = LANDS[land][3]
			elif j == 5 and not plan.is_wet(k):
				one["shape"] = 2
				one["n"] = i % LARGE.size()
			for q in 4:
				if bag.is_empty():
					for e in SPOTS[land].size():
						bag.append(e)
					bag.append(100 + (i + j) % COMMON.size())
					bag.append(100 + (i + j + 2) % COMMON.size())
					Places._shuffle(rng, bag)
				one["q"].append(bag.pop_back())
			cells[k] = one
	for k: Vector2i in cells:
		plan.places[k] = cells[k]["id"]
		var i := k.y * Region.SW + k.x
		plan.kind[i] = Region.COM
		plan.dense[i] = 0
		plan.rank[i] = int(t["rank"]) + 1
	plan.park = {"rect": rect, "gate": gate, "dir": d, "castle": castle, "cells": cells}
	# 안에는 찻길이 없고, 둘레에는 있어요
	for k: Vector2i in cells:
		plan.roads[k.y * Region.SW + k.x] = 3 & ~open(plan, k)
		for e: Array in [[Vector2i.RIGHT, 1], [Vector2i.DOWN, 2]]:
			if not cells.has(k + e[0]):
				plan.roads[(k.y + e[0].y) * Region.SW + k.x + e[0].x] |= int(e[1])


## 놀이동산이 들어설 자리에 있던 것들을 도시의 다른 자리로 옮겨요
static func _clear_out(plan: Region, t: Dictionary, rect: Rect2i, keys: Array[Vector2i], front: Vector2i) -> void:
	var c := Vector2i(t["x"], t["y"])
	var r: int = t["r"] + 1
	var free: Array[Vector2i] = []
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var k := Vector2i(x, y)
			if not rect.has_point(k) and k != front and plan.kind_at(k) in [Region.RES, Region.COM, Region.IND] and plan.town_at(k) == t and not plan.places.has(k) and not plan.sites.has(k) and not plan.stops.has(k) and not plan.shafts.has(k) and not plan.is_wet(k):
				free.append(k)
	var take := func(near: Vector2i, fits: Callable) -> Vector2i:
		var best := -1
		for i in free.size():
			if fits.call(free[i]) and (best < 0 or (free[i] - near).length_squared() < (free[best] - near).length_squared()):
				best = i
		return free.pop_at(best) if best >= 0 else Vector2i(-1, -1)
	var any := func(_k: Vector2i) -> bool: return true
	var quiet := func(k: Vector2i) -> bool: return plan.dense_at(k) == 0
	var homes := func(k: Vector2i) -> bool: return plan.dense_at(k) == 0 and plan.kind_at(k) == Region.RES
	for k in keys:
		var id: String = plan.places.get(k, "")
		if _twin(id):      # 한 벌의 나머지 조각도 보통 공단으로
			for y in range(-3, 4):
				for x in range(-3, 4):
					var o := k + Vector2i(x, y)
					if o != k and String(plan.places.get(o, "")).get_slice("_", 0) == id.get_slice("_", 0):
						plan.places.erase(o)
						plan.roads[o.y * Region.SW + o.x] |= 3
		elif id != "" and not id in ["flats", "park", "complex", "factory"]:
			var to: Vector2i = front if id == "souvenirs" and not plan.places.has(front) else take.call(k, any)
			if to.x >= 0:
				plan.places[to] = id
				if plan.sites.get(k, "") == "shelter":
					plan.sites[to] = "shelter"
					plan.sites.erase(k)
		plan.places.erase(k)
		var site: String = plan.sites.get(k, "")
		if site != "":
			plan.sites.erase(k)
			if site != "jam" and site != "shelter":
				var to: Vector2i = take.call(k, quiet)
				if to.x >= 0:
					plan.sites[to] = site
		if plan.kind_at(k) == Region.SETTLE:
			var to: Vector2i = take.call(k, homes)
			if to.x >= 0:
				plan.kind[to.y * Region.SW + to.x] = Region.SETTLE
	# 정문 앞은 기념품 거리
	if not plan.places.has(front) and not plan.sites.has(front) and not plan.stops.has(front) and not plan.shafts.has(front) and plan.kind_at(front) in [Region.RES, Region.COM, Region.DOWN]:
		var was: Variant = plan.places.find_key("souvenirs")
		if was != null and plan.town_at(was) == t:
			plan.places.erase(was)
		plan.places[front] = "souvenirs"


# ---------------------------------------------------------------- 짓기 (다른 스레드)

static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var how := s.how
	match id:
		"park_gate": _gate(s, rng)
		"park_street": _street(s, rng, int(how.get("n", 1)))
		"park_lot": _lot(s, rng)
		_:
			var land: String = how.get("land", "fairy")
			_ground(s, int(how.get("shape", 0)))
			if int(how.get("shape", 0)) == 2:
				_spot(s, rng, Vector2i(15, 15), GRAND[land] if how.has("grand") else LARGE[int(how.get("n", 0))], 34)
				if how.has("grand"):
					Traces.put(s, Vector2i(s.ox, s.oy) + BOX, "fairbox")
				_scatter(s, rng, land)
				_edge(s, rng, land)
			else:
				var o := Vector2i(s.ox, s.oy)
				for i in 4:
					var n: int = how["q"][i]
					# 자리마다 큰길로 나가는 길
					s.fill_rect(Rect2i(o + Vector2i(24 if i % 2 == 0 else 34, 14 if i < 2 else 48), Vector2i(6, 2)), ".")
					s.fill_rect(Rect2i(o + Vector2i(14 if i % 2 == 0 else 48, 24 if i < 2 else 34), Vector2i(2, 6)), ".")
					_spot(s, rng, Vector2i(6 if i % 2 == 0 else 40, 6 if i < 2 else 40), COMMON[n - 100] if n >= 100 else SPOTS[land][n], 18)
				_heart(s, land, int(how["shape"]))
				_scatter(s, rng, land)
				_edge(s, rng, land)
	s._paint.append([Rect2i(s.ox, s.oy, 64, 64), Sector.WALK])
	for i in 14:
		Traces.foe(s, Vector2i(s.ox + rng.randi_range(4, 60), s.oy + rng.randi_range(4, 60)))
	for i in 3:
		Aftermath.body(s, rng, Vector2i(s.ox + rng.randi_range(8, 56), s.oy + rng.randi_range(28, 36)), "fallen")


## 잔디와 길. 강이나 호수는 그대로 두고, 길은 물 위로도 다리처럼 지나가요
## shape: 0 네모 광장, 1 둥근 광장, 2 가운데를 크게 도는 길, 3 자리들을 빙 두르는 산책길, 4 구불구불한 길
static func _ground(s: Sector, shape: int, half := 3) -> void:
	var o := s.open
	for y in range(0 if o & 2 else 4, 64 if o & 8 else 62):
		for x in range(0 if o & 1 else 4, 64 if o & 4 else 62):
			var i := y * 64 + x
			var u := x - 32
			var v := y - 32
			var on := false
			match shape:
				0: on = absi(u) <= half or absi(v) <= half or absi(u) <= 8 and absi(v) <= 8
				1: on = absi(u) <= half or absi(v) <= half or u * u + v * v <= 82
				2: on = (absi(u) <= half or absi(v) <= half) and (absi(u) > 17 or absi(v) > 17) or maxi(absi(u), absi(v)) >= 18 and maxi(absi(u), absi(v)) <= 21
				3: on = absi(u) <= half - 1 or absi(v) <= half - 1 or maxi(absi(u), absi(v)) in [26, 27] or absi(u) + absi(v) <= 9
				_:
					var bend := 1.0 - minf(maxf(absf(u), absf(v)) / 32.0, 1.0)
					on = absf(u - sin(v * 0.2) * 3.0 * bend * 2.0) <= half - 0.5 or absf(v - sin(u * 0.2) * 3.0 * bend * 2.0) <= half - 0.5 or u * u + v * v <= 50
			if on:
				s.tiles[i] = "."
			elif s.tiles[i] != "~":
				s.tiles[i] = ":" if s.how.get("land", "") == "west" else ","
	# 길가의 가로등
	for i in range(10, 64, 11):
		for c: Vector2i in [Vector2i(32 - half, i), Vector2i(i, 32 + half)]:
			if s.tiles[c.y * 64 + c.x] == "." and maxi(absi(c.x - 32), absi(c.y - 32)) > 9:
				s.tiles[c.y * 64 + c.x] = "l"
	# 담: 바깥쪽에만. 가운데에 드나드는 틈이 있어요
	for i in 64:
		for e: Array in [[1, 5, i], [2, i, 5], [4, 60, i], [8, i, 60]]:
			if o & int(e[0]) or i >= 30 and i <= 33 or i < (0 if o & (2 if int(e[0]) in [1, 4] else 1) else 5) or i > (63 if o & (8 if int(e[0]) in [1, 4] else 4) else 60):
				continue
			if s.tiles[int(e[2]) * 64 + int(e[1])] != "~":
				s.tiles[int(e[2]) * 64 + int(e[1])] = "F"


## 자리 하나. at = 구역 안에서의 왼쪽 위 칸, size = 한 변
static func _spot(s: Sector, rng: RandomNumberGenerator, at: Vector2i, ops: Array, size: int) -> void:
	var o := Vector2i(s.ox, s.oy) + at
	for op: Array in ops:      # 바닥을 먼저 다 깔아요
		match op[0]:
			"g":
				for y in int(op[4]):
					for x in int(op[3]):
						s.set_tile(o + Vector2i(int(op[1]) + x, int(op[2]) + y), op[5])
			"pond":
				for y in size:
					for x in size:
						var d := Vector2((x - float(op[1])) / float(op[3]), (y - float(op[2])) / float(op[4])).length() + 0.07 * sin(x * 1.3) + 0.07 * cos(y * 1.1)
						if d < 1.0:
							s.set_tile(o + Vector2i(x, y), "~" if d < 0.78 else op[5])
			"b": s.fill_rect(Rect2i(o + Vector2i(op[1], op[2]), Vector2i(op[3], op[4])).grow(1), ".")
	for op: Array in ops:
		match op[0]:
			"m": Plants.put(s, o + Vector2i(op[2], op[3]), op[1], op[4])
			"row":
				for i in int(op[4]):
					Plants.put(s, o + Vector2i(int(op[2]) + int(op[5]) * i, int(op[3]) + int(op[6]) * i), op[1], 0)
			"b": Buildings.build(s, rng, Rect2i(o + Vector2i(op[1], op[2]), Vector2i(op[3], op[4])), op[5], op[6])
			"fence":
				s._fence(Rect2i(o + Vector2i(op[1], op[2]), Vector2i(op[3], op[4])))
				for g: Array in op[5]:
					s.set_tile(o + Vector2i(g[0], g[1]), ".")
			"v": s._add_vehicle(rng, op[1], o + Vector2i(op[2], op[3]), op[4], op[5])
	for op: Array in ops:
		if op[0] == "trees":
			for y in size:
				for x in size:
					var c := o + Vector2i(x, y)
					if s.tile_at(c) == "," and not s.things.has(c) and rng.randf() < float(op[1]):
						s.set_tile(c, "t")


## 빈 풀밭에 테마에 맞는 것들을 드문드문. 둘레에 한 칸씩은 비워 둬요
static func _scatter(s: Sector, rng: RandomNumberGenerator, land: String) -> void:
	var ids: Array = LOOK[land][3]
	var n := rng.randi_range(0, ids.size() - 1)
	var left := 16
	for i in 260:
		if left == 0:
			return
		var id: String = ids[n % ids.size()]
		var size := Plants.span(id, 0)
		var at := Vector2i(rng.randi_range(1, 62 - size.x), rng.randi_range(1, 62 - size.y))
		var fits := true
		for y in range(-1, size.y + 1):
			for x in range(-1, size.x + 1):
				var c := at + Vector2i(x, y)
				if not fits or not s.tiles[c.y * 64 + c.x] in [",", ":"] or s.things.has(Vector2i(s.ox, s.oy) + c):
					fits = false
					break
		if fits and Plants.put(s, Vector2i(s.ox, s.oy) + at, id, 0):
			n += 1
			left -= 1
		elif i % 26 == 25:
			n += 1                  # 이 크기는 들어갈 데가 없어요


const HEART := {"speed": "cone", "fairy": "fountain", "circus": "donut", "dino": "dino", "water": "fountain", "west": "watertower", "future": "robot", "ghost": "founder", "world": "bandstand", "pirate": "totem"}
const POSTS := {"speed": "topiary", "fairy": "lollipop", "circus": "banner", "dino": "palm", "water": "palm", "west": "cactus", "future": "topiary", "ghost": "deadtree", "world": "cherry", "pirate": "palm"}

## 길이 만나는 광장의 한가운데와 네 모퉁이
static func _heart(s: Sector, land: String, shape: int) -> void:
	var o := Vector2i(s.ox + 32, s.oy + 32)
	var size := Plants.span(HEART[land], 0)
	Plants.put(s, o - size / 2, HEART[land], 0)
	var far := 7 if shape == 0 else (5 if shape == 1 else 4)
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		Plants.put(s, o + d * far, POSTS[land], 0)


## 가장자리의 잔디에 나무와 테마에 맞는 것들
static func _edge(s: Sector, rng: RandomNumberGenerator, land: String) -> void:
	for i in 12:
		var c := Vector2i(rng.randi_range(1, 62), rng.randi_range(1, 62))
		if rng.randf() < 0.5:
			c.x = [2, 3, 11, 61][rng.randi_range(0, 3)]
		else:
			c.y = [2, 3, 11, 61][rng.randi_range(0, 3)]
		if s.tiles[c.y * 64 + c.x] == ",":
			Plants.put(s, Vector2i(s.ox, s.oy) + c, POSTS[land], 0)
	var many: float = {"dino": 0.09, "west": 0.0, "future": 0.012, "ghost": 0.012}.get(land, 0.022)
	for i in 64 * 64:
		if s.tiles[i] == "," and rng.randf() < many and not s.things.has(Vector2i(s.ox + i % 64, s.oy + i / 64)):
			s.tiles[i] = "t"


const BOX := Vector2i(37, 52)      # 대표 구역에서 차단기가 서는 자리 (한 바퀴 도는 길의 남쪽)

## 중앙 제어반이 서는 칸: 정문 마당의 매표소 옆
static func _panel(gate: Vector2i, d: Vector2i) -> Vector2i:
	return gate * 64 + _turned(18, 22, 1, 1, d.x != 0).position


## 제어반이 있는 칸 → "main" 또는 테마 이름 (midway.gd)
static func boxes(plan: Region) -> Dictionary:
	var out := {}
	if plan == null or plan.park.is_empty():
		return out
	out[_panel(plan.park["gate"], plan.park["dir"])] = "main"
	for k: Vector2i in plan.park["cells"]:
		if plan.park["cells"][k].has("grand"):
			out[k * 64 + BOX] = plan.park["cells"][k]["land"]
	return out


## 가로로 적은 자리를 정문이 난 쪽에 맞게 돌려요. across = 정문 길이 동서로 났는지
static func _turned(x: int, y: int, w: int, h: int, across: bool) -> Rect2i:
	return Rect2i(y, x, h, w) if across else Rect2i(x, y, w, h)


## 정문: 큰 문을 지나면 분수가 있는 넓은 마당이고, 양옆이 매표소와 기념품 가게예요
static func _gate(s: Sector, rng: RandomNumberGenerator) -> void:
	var d: Vector2i = s.how["dir"]
	var across := d.x != 0
	var o := Vector2i(s.ox, s.oy)
	_ground(s, 0, 5)
	# 문이 난 쪽의 담을 넓게 터요
	for i in range(21, 44):
		for k: int in ([4, 5, 6] if d.x + d.y < 0 else [59, 60, 61]):
			s.set_tile(o + (Vector2i(k, i) if across else Vector2i(i, k)), ".")
	var line := 6 if d.x + d.y < 0 else 56                 # 문이 설 줄
	for e: Array in [[20, line - 1, 24, 6, "."], [16, 14, 32, 36, "."]]:
		s.fill_rect(Rect2i(o + _turned(e[0], e[1], e[2], e[3], across).position, _turned(e[0], e[1], e[2], e[3], across).size), e[4])
	var at := Vector2i(line, 22) if across else Vector2i(22, line)
	Themes.over(s, o + at, "parkgate", 1 if across else 0, 6, 14)
	for e: Array in [[7, 16, 9, 12, "kiosk"], [48, 16, 9, 12, "shop"], [7, 34, 9, 13, "shop"], [48, 34, 9, 13, "cafe"]]:
		var r := _turned(e[0], e[1], e[2], e[3], across)
		r.position += o
		s.fill_rect(r.grow(1), ".")
		Buildings.build(s, rng, r, e[4], 1)
	Plants.put(s, o + Vector2i(29, 29), "fountain", 0)
	Traces.put(s, _panel(Vector2i(s.ox >> 6, s.oy >> 6), d), "parkbox")
	for e: Array in [["lollipop", 21, 21], ["lollipop", 42, 21], ["lollipop", 21, 42], ["lollipop", 42, 42], ["balloon", 26, 24], ["balloon", 37, 39], ["cart", 38, 25], ["topiary", 25, 33], ["topiary", 38, 33], ["banner", 24, 18], ["banner", 39, 18], ["banner", 24, 45], ["banner", 39, 45]]:
		Plants.put(s, o + Vector2i(e[1], e[2]), e[0], 0)
	_edge(s, rng, "fairy")


## 중앙 거리: 양옆에 가게가 늘어선, 정문에서 성까지 곧게 뻗은 길
static func _street(s: Sector, rng: RandomNumberGenerator, n: int) -> void:
	var across: bool = s.how["dir"].x != 0
	var o := Vector2i(s.ox, s.oy)
	_ground(s, 0, 4)
	var road := _turned(24, 0, 17, 64, across)
	s.fill_rect(Rect2i(o + road.position, road.size), ".")
	for i in 6:
		var y: int = [3, 15, 39, 51][i / 2 if i < 4 else 2] if i < 4 else [39, 51][i - 4]
		for side in 2:
			if i % 2 == 1 and i < 4:
				continue
			var r := _turned(7 if side == 0 else 42, y, 16, 10, across)
			r.position += o
			s.fill_rect(r.grow(1), ".")
			Buildings.build(s, rng, r, STREET[(n * 5 + i * 2 + side) % STREET.size()], 1 + (n + i + side) % 2)
	for i in 5:
		for side in 2:
			var c := _turned(25 if side == 0 else 39, 5 + i * 13, 1, 1, across).position
			Plants.put(s, o + c, ["banner", "topiary", "lollipop"][(i + n) % 3], 0)
	Plants.put(s, o + Vector2i(30, 30), ["pavilion", "founder", "clock"][n % 3], 0)
	for i in 5:
		var c := _turned(rng.randi_range(28, 36), rng.randi_range(4, 58), 1, 1, across).position
		Plants.put(s, o + c, ["balloon", "cart", "cone", "stallc", "balloon"][i], 0)
	_edge(s, rng, "fairy")


## 주차장: 줄마다 버려진 차들
static func _lot(s: Sector, rng: RandomNumberGenerator) -> void:
	_ground(s, 0)
	var o := Vector2i(s.ox, s.oy)
	s.fill_rect(Rect2i(o + Vector2i(7, 7), Vector2i(51, 51)), ".")
	for y: int in [18, 32, 46]:
		s.fill_rect(Rect2i(o + Vector2i(9, y), Vector2i(20, 1)), ",")
		s.fill_rect(Rect2i(o + Vector2i(37, y), Vector2i(19, 1)), ",")
		for x in range(10, 56, 5):
			if s.tile_at(o + Vector2i(x, y)) == ",":
				Plants.put(s, o + Vector2i(x, y), "palm", 0)
	Buildings.build(s, rng, Rect2i(o + Vector2i(46, 8), Vector2i(10, 7)), "kiosk", 1)
	for row: int in [12, 24, 38, 52]:
		for x in range(10, 57, 4):
			if rng.randf() < 0.34 and s.vehicles.size() < 13 and not (row == 12 and x > 40):
				s._add_vehicle(rng, "bus" if row == 52 and rng.randf() < 0.3 else "any", o + Vector2i(x, row), PI * 0.5, 0.4)
