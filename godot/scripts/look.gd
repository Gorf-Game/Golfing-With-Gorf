class_name Look extends RefCounted
## What a golfer looks like: a list of choices. It is saved, and sent to the other players, as plain numbers in the order of KEYS.
const SKIN: Array[Color] = [Color("f0c9ae"), Color("e2b08e"), Color("d09a75"), Color("bd8560"), Color("a06a48"), Color("80502f"), Color("5f3a24"), Color("432a1c")]
const HAIR: Array[Color] = [Color("17130f"), Color("33231a"), Color("543621"), Color("7b5130"), Color("a9743c"), Color("d2a862"), Color("e8d29a"), Color("7a4426"), Color("7d7b78"), Color("dedbd4"), Color("2f5f8a"), Color("b04a78")]
const EYES: Array[Color] = [Color("4a2f1b"), Color("7a5a2c"), Color("4f7350"), Color("4a7ba6"), Color("7f8a92")]
const CLOTH: Array[Color] = [Color("f2efe6"), Color("b9b6ae"), Color("6d7174"), Color("23272a"), Color("22344f"), Color("4a7fa8"), Color("9cc3d6"), Color("2f5d43"), Color("8fae6b"), Color("d8b13c"), Color("d27a35"), Color("b5362c"), Color("6e2436"), Color("d98ca0"), Color("705a8c"), Color("b89a6e")]
const TALL: Array[int] = [155, 156, 157, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172, 173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 189, 190, 191, 192, 193, 194, 195, 196, 197, 198, 199, 200, 201] ## cm; everything in figure.gd is laid out for STANDARD
const STANDARD := 178.0
const BUILD: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20] ## from slim to heavy
## Each choice: its names, or its colours, and what a new player starts with.
const ALL := {
	face = [["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18"], 0], skin = [SKIN, 1], eyes = [EYES, 3],
	hair = [["None", "Buzz cut", "Short", "Side parting", "Curly", "Long", "Ponytail", "Bun", "Bob", "Waves", "Low ponytail", "Plait", "Low bun", "Spiky", "Side swept", "Slicked back", "Mullet", "Mohawk", "Pixie cut", "Bunches", "Space buns", "Long with fringe", "Long side swept", "Afro"], 3], hair_c = [HAIR, 2],
	beard = [["None", "Stubble", "Moustache", "Goatee", "Beard"], 0], glasses = [["None", "Glasses", "Sunglasses", "Round glasses", "Round sunglasses", "Aviators", "Wraparounds", "Cat-eye glasses", "Heart sunglasses"], 0], glasses_c = [CLOTH, 3],
	hat = [["None", "Cap", "Cap backwards", "Visor", "Bucket hat", "Beanie", "Flat cap", "Frog hat", "Viking helmet", "Propeller cap", "Traffic cone"], 1], hat_c = [CLOTH, 0], hat_2 = [CLOTH, 4],
	top = [["Polo shirt", "T-shirt", "Long sleeves", "Jumper", "Knitted vest", "Hoodie", "Sleeveless polo", "Fitted polo", "Golf dress"], 0], top_c = [CLOTH, 5], top_2 = [CLOTH, 0], top_p = [["Plain", "Hoops", "Chest band", "Diamonds", "Slash", "Two-tone"], 0],
	legs = [["Trousers", "Slim trousers", "Shorts", "Plus fours", "Skort"], 0], legs_c = [CLOTH, 15],
	glove = [["None", "One hand", "Both hands"], 1], glove_c = [CLOTH, 0],
	shoes = [["Golf shoes", "Trainers", "High tops"], 0], shoes_c = [CLOTH, 0], shoes_2 = [CLOTH, 4],
	hat_b = [Brand.NAMES, 1], top_b = [Brand.NAMES, 1], glove_b = [Brand.NAMES, 1], shoes_b = [Brand.NAMES, 1],
	height = [TALL, 23], weight = [BUILD, 10],
	sex = [["Male", "Female"], 0],
	ears = [["None", "Studs", "Hoops", "Golf pencil"], 0], neck = [["None", "Chain", "Medal", "Neckerchief"], 0], wrist = [["None", "Watch", "Sweatbands", "Beads"], 0], extra_c = [CLOTH, 11],
	costume = [["None", "Golf ball", "Banana", "Frog"], 0], legs_2 = [CLOTH, 0],
	lefty = [["Right-handed", "Left-handed"], 0]} ## the only choice that changes how you play
const KEYS := ["face", "skin", "eyes", "hair", "hair_c", "beard", "glasses", "hat", "hat_c", "hat_2", "top", "top_c", "top_2", "top_p", "legs", "legs_c", "glove", "glove_c", "shoes", "shoes_c", "shoes_2", "hat_b", "top_b", "glove_b", "shoes_b", "height", "weight", "lefty", "sex", "costume", "legs_2", "glasses_c", "ears", "neck", "wrist", "extra_c"]
const FIRST := 21 ## how many there were in the first version: a look from it has no brands
const BUILT := {top = ["polo", "tee", "long", "jumper", "vest", "hoodie", "sleeveless", "fitted", "dress"], legs = ["trousers", "slim", "shorts", "plus", "skort"], hat = ["", "cap", "cap", "visor", "bucket", "beanie", "flat", "beanie", "beanie", "cap", "bucket"],
	hair = ["", "buzz", "short", "parting", "curly", "long", "ponytail", "bun", "bob", "waves", "low", "plait", "knot", "spiky", "swept", "slick", "mullet", "mohawk", "pixie", "pigtails", "buns", "fringe", "sidelong", "afro"], beard = ["", "", "moustache", "goatee", "beard"], shoes = ["golf", "trainer", "boot"]}
const WOMEN := [3, 6, 8, 10, 12, 13, 14, 15, 16, 17] ## which faces are
## What builds before the first with women do not know, and what they see instead: [how many they know, what stands in for each one after those]. The real choice follows at the end of the list.
const LATER := {face = [12, [3, 6, 8, 10, 6, 10]], hair = [8, [5, 5, 6, 6, 7]], top = [6, [0, 0, 0]], legs = [4, [2]]}
const LATER_AT := 29 ## where in the list they are; a new entry of KEYS goes after them
## The same for what came with the bold, simple golfers: it goes after everything else.
const NEWEST := {hat = [7, [5, 5, 1, 4]], top_p = [4, [2, 2]]}
## And for the styles and glasses that came with the accessories: the real choice follows that. After it come the choices from KEY_AT on, which no earlier build knows.
const LATEST := {hair = [13, [2, 3, 2, 5, 1, 2, 6, 7, 5, 9, 4]], glasses = [3, [1, 2, 2, 2, 1, 2]]}
const KEY_AT := 31
const HIS := {13: 18, 14: 22, 15: 12, 16: 21, 17: 18} ## styles made for him alone, and what stands in for them on her
const HERS := {18: 14, 19: 16, 20: 7, 21: 5, 22: 5} ## and the other way round
var v := {}

func _init() -> void:
	for k: String in KEYS: v[k] = ALL[k][1]

func many(k: String) -> int:
	return ALL[k][0].size()

func shade(k: String) -> Color:
	return ALL[k][0][v[k]]

func mesh(k: String) -> String:
	return BUILT[k][style() if k == "hair" else v[k]]

## The hair as this golfer can wear it.
func style() -> int:
	return (HIS if woman() else HERS).get(v.hair, v.hair)

## What a build from before the latest styles shows for a choice.
func older(k: String) -> int:
	var i: int = style() if k == "hair" else v[k]
	return i if i < LATEST[k][0] else LATEST[k][1][i - LATEST[k][0]]

## The styles there are for this golfer.
func styles() -> Array:
	return range(many("hair")).filter(func(i: int) -> bool: return not i in (HIS if woman() else HERS))

## How tall, against the standard golfer, and how heavy, from -1 to 1. For looks only: nothing in the game goes by them.
func tall() -> float:
	return TALL[v.height] / STANDARD

func fat() -> float:
	return v.weight / 10.0 - 1

func woman() -> bool:
	return v.sex == 1

## How thick the arms and legs are, against the standard golfer. The hands change less.
func thick() -> float:
	return (.84 if woman() else 1.0) * _thick()

func _thick() -> float:
	return 1 + fat() * (.32 if fat() > 0 else .25)

## The legs: more at the top than below the knee.
func thigh() -> float:
	return (.97 if woman() else 1.0) + fat() * (.42 if fat() > 0 else .24)

func hand() -> float:
	return (.93 if woman() else 1.0) * (1 + (_thick() - 1) * .40)

func height_text() -> String:
	var inches := roundi(TALL[v.height] / 2.54)
	return "%d ft %d in (%d cm)" % [inches / 12, inches % 12, TALL[v.height]]

func weight_text() -> String:
	var kg := (24.0 + fat() * (13.0 if fat() > 0 else 6.0)) * pow(TALL[v.height] / 100.0, 2)
	var lb := roundi(kg * 2.20462)
	return "%d st %d lb (%d kg)" % [lb / 14, lb % 14, roundi(kg)]

## The sleeves come down to the wrist.
func long() -> bool:
	return mesh("top") in ["long", "jumper", "hoodie"]

func lefty() -> bool:
	return v.lefty == 1

## One glove goes on the hand nearer the target.
func gloved(hand: int) -> bool: # 0 is the left
	return v.glove == 2 or v.glove == 1 and hand == v.lefty

## How far down the upper arm sleeves come, for those that end there.
func sleeve() -> float:
	return {"fitted": .085, "sleeveless": .004, "dress": .004}.get(mesh("top"), .155)

## Faces of the same sex as the body, and the one worn now.
func faces() -> Array:
	return range(many("face")).filter(func(i: int) -> bool: return (i in WOMEN) == woman() or i == v.face)

func pack() -> Array:
	var o := KEYS.map(func(k: String) -> int:
		var q: Array = LATER.get(k, NEWEST.get(k, []))
		var i: int = older(k) if k in LATEST else v[k]
		return i if not q or i < q[0] else q[1][i - q[0]])
	return o.slice(0, LATER_AT) + LATER.keys().map(func(k: String) -> int: return older(k) if k in LATEST else v[k]) + o.slice(LATER_AT, KEY_AT) + NEWEST.keys().map(func(k: String) -> int: return v[k]) + LATEST.keys().map(func(k: String) -> int: return v[k]) + o.slice(KEY_AT)
## From a file or from another player's computer, so nothing in it is trusted. Without one, each place in the group has its own.
static func from(list: Variant, place := 0) -> Look:
	var o := Look.new()
	if list is Array and list.size() >= FIRST:
		for k: String in KEYS.slice(list.size()): if k.ends_with("_b"): o.v[k] = 0
		var keys := KEYS.slice(0, LATER_AT) + LATER.keys() + KEYS.slice(LATER_AT, KEY_AT) + NEWEST.keys() + LATEST.keys() + KEYS.slice(KEY_AT)
		if list.size() <= LATER_AT + LATER.size(): o.v.legs_2 = -1
		for i in mini(keys.size(), list.size()):
			var n: Variant = list[i]
			if (n is float or n is int) and is_finite(n): o.v[keys[i]] = clampi(int(clampf(n, 0, 99)), 0, o.many(keys[i]) - 1)
		if o.v.legs_2 < 0: o.v.legs_2 = o.v.top_c # saved before there was one: it goes with the top
	else:
		o.v.merge([{}, {top_c = 5, skin = 5, hair = 1, hair_c = 0, legs_c = 2, hat = 3}, {top_c = 12, skin = 0, hair = 6, hair_c = 5, hat_c = 12, legs_c = 0}, {top_c = 0, top_2 = 7, skin = 3, hair_c = 1, legs_c = 7, hat = 4}][clampi(place, 0, 3)], true)
	return o

func shuffle() -> void:
	for k: String in KEYS: if k != "lefty": v[k] = randi() % many(k)
	for k: String in ["height", "weight"]: v[k] = roundi((randf() + randf()) * .5 * (many(k) - 1)) # mostly near the middle
	v.face = faces().filter(func(i: int) -> bool: return (i in WOMEN) == woman()).pick_random()
	v.hair = styles().pick_random()
	if woman(): v.beard = 0; v.height = maxi(0, v.height - 6)
	elif randf() < .9: # anybody can wear anything, but by chance it is rare
		v.top = mini(v.top, 5); v.legs = mini(v.legs, 3)
		if v.hair in range(8, 13): v.hair -= 7
	if randf() < .85: v.costume = 0
	for k: String in ["glasses", "ears", "neck", "wrist"]: if randf() < .6: v[k] = 0
	if v.hat > 6 and randf() < .5: v.hat = randi() % 7
	if v.hair_c > 9 and randf() < .7: v.hair_c = randi() % 10
