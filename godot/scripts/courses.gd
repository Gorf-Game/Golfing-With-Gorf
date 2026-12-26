class_name Courses extends RefCounted
## The courses there are. Only add to the end of ALL: saved rounds and other players know a course by its place in it.

## A course is a dictionary in ALL. In its plan is each hole: par, the tee, a bend (or none), the green, the green's size, and which side the buggy path runs (1 is right).
## The first hole keeps the exact shape it had when it was the only one.
const PLAN := [
	{par = 4, at = [[0, 0], [45, -330]], r = 13.5, path = -1},
	{par = 3, at = [[95, -384], [205, -404]], r = 12.5, path = 1},
	{par = 4, at = [[205, -352], [165, -160], [185, 20]], r = 14.0, path = 1},
	{par = 5, at = [[238, 62], [292, -150], [285, -418]], r = 15.0, path = 1},
	{par = 3, at = [[332, -446], [470, -412]], r = 14.5, path = -1},
	{par = 4, at = [[488, -360], [425, -190], [452, -40]], r = 13.0, path = 1},
	{par = 5, at = [[498, 5], [520, 250], [330, 372]], r = 15.0, path = -1},
	{par = 3, at = [[285, 392], [165, 352]], r = 12.0, path = 1},
	{par = 4, at = [[215, 290], [178, 120], [48, 104]], r = 14.0, path = 1},
	{par = 4, at = [[-80, 24], [-108, -160], [-78, -334]], r = 13.5, path = -1},
	{par = 3, at = [[-112, -392], [-238, -404]], r = 13.0, path = 1},
	{par = 5, at = [[-222, -348], [-180, -130], [-192, 116]], r = 14.5, path = 1},
	{par = 4, at = [[-238, 160], [-292, 0], [-284, -186]], r = 13.0, path = 1},
	{par = 4, at = [[-322, -226], [-318, -400], [-432, -478]], r = 13.5, path = 1},
	{par = 5, at = [[-478, -440], [-452, -220], [-396, 8]], r = 15.0, path = -1},
	{par = 4, at = [[-398, 58], [-408, 240], [-292, 352]], r = 13.0, path = 1},
	{par = 4, at = [[-246, 382], [-110, 398], [22, 386]], r = 13.5, path = 1},
	{par = 4, at = [[74, 372], [62, 210], [-62, 128]], r = 15.0, path = 1}]

## Lakes: centre, half width, half length, turn, and a scale that keeps the first one as it was.
const LAKES := [
	[66.0, -205.0, 29.0, 58.0, 0.0, 30.0], [402.0, -425.0, 34.0, 22.0, .25, 24.0], [425.0, 200.0, 32.0, 62.0, -.15, 36.0],
	[-142.0, -40.0, 15.0, 46.0, .1, 18.0], [-20.0, 292.0, 42.0, 34.0, .3, 36.0], [-502.0, -150.0, 22.0, 56.0, -.1, 26.0],
	[-176.0, -432.0, 26.0, 13.0, -.1, 16.0], [-338.0, 212.0, 17.0, 30.0, .2, 20.0]]
const BUNKERS_1 := [[-13.0, -212.0, 8.5], [27.0, -322.0, 5.5], [62.0, -338.0, 6.0], [40.0, -309.0, 4.5]]
## The clubhouse: centre, half width, half depth, turn, height.
const HOUSE := [-22.0, 72.0, 13.0, 6.0, .25, 4.2]

const PLAN_AUTUMN := [
	{par = 4, at = [[-233, -84], [-250, 89], [-218, 292]], r = 13.0, path = -1},
	{par = 5, at = [[-176, 365], [106, 329], [227, 187]], r = 14.0, path = 1},
	{par = 4, at = [[264, 152], [355, 330], [494, 391]], r = 15.0, path = -1},
	{par = 3, at = [[506, 330], [418, 213]], r = 13.5, path = 1},
	{par = 4, at = [[424, 152], [380, 15], [377, -155]], r = 14.5, path = -1},
	{par = 4, at = [[326, -165], [169, -126], [0, -119]], r = 13.0, path = 1},
	{par = 3, at = [[-38, -167], [76, -265]], r = 14.0, path = 1},
	{par = 4, at = [[105, -210], [226, -291], [319, -480]], r = 15.0, path = -1},
	{par = 5, at = [[268, -496], [70, -377], [-134, -191]], r = 13.5, path = 1},
	{par = 4, at = [[-163, -231], [-142, -376], [-219, -502]], r = 14.5, path = -1},
	{par = 3, at = [[-278, -484], [-405, -424]], r = 13.0, path = -1},
	{par = 4, at = [[-451, -384], [-523, -266], [-482, -51]], r = 14.0, path = -1},
	{par = 5, at = [[-441, -15], [-390, -281], [-248, -412]], r = 15.0, path = 1},
	{par = 4, at = [[-226, -362], [-328, -158], [-358, 6]], r = 13.5, path = -1},
	{par = 4, at = [[-324, 45], [-339, 219], [-422, 406]], r = 14.5, path = -1},
	{par = 3, at = [[-361, 416], [-234, 411]], r = 13.0, path = -1},
	{par = 5, at = [[-232, 349], [61, 153], [96, 6]], r = 14.0, path = -1},
	{par = 4, at = [[85, -42], [-88, -55], [-221, -182]], r = 15.0, path = -1}]
const LAKES_AUTUMN := [[460.0, 269.1, 42.4, 24.0, -2.21, 20.0], [-344.3, -452.6, 39.9, 24.0, 2.70, 20.0], [469.0, 83.5, 30.8, 55.3, -0.37, 29.3], [-125.9, -5.1, 32.3, 46.2, 0.10, 30.7], [416.1, -230.4, 19.7, 62.0, 0.16, 18.7], [-439.9, 238.2, 16.4, 50.3, -1.27, 15.6], [194.5, -68.2, 30.6, 44.9, 1.15, 29.0], [64.1, -438.2, 24.9, 22.0, 1.01, 20.9]]
const HOUSE_AUTUMN := [-189.0, -21.0, 13.0, 6.0, -1.5708, 4.2]

const PLAN_WINTER := [
	{par = 5, at = [[160, 12], [-51, 19], [-295, -150]], r = 13.0, path = -1},
	{par = 4, at = [[-334, -118], [-350, 15], [-278, 191]], r = 14.0, path = 1},
	{par = 3, at = [[-296, 238], [-305, 371]], r = 15.0, path = 1},
	{par = 4, at = [[-339, 411], [-441, 259], [-494, 128]], r = 13.5, path = 1},
	{par = 4, at = [[-491, 73], [-409, -132], [-462, -294]], r = 14.5, path = 1},
	{par = 5, at = [[-435, -342], [-220, -289], [-28, -68]], r = 13.0, path = -1},
	{par = 3, at = [[33, -60], [152, -99]], r = 14.0, path = -1},
	{par = 4, at = [[199, -124], [313, -216], [367, -374]], r = 15.0, path = -1},
	{par = 4, at = [[327, -420], [222, -250], [130, -170]], r = 13.5, path = 1},
	{par = 4, at = [[84, -156], [109, -385], [233, -492]], r = 14.5, path = 1},
	{par = 4, at = [[293, -502], [415, -459], [513, -278]], r = 13.0, path = 1},
	{par = 3, at = [[469, -236], [376, -135]], r = 14.0, path = -1},
	{par = 5, at = [[343, -92], [490, 101], [505, 377]], r = 15.0, path = 1},
	{par = 4, at = [[463, 415], [292, 410], [92, 330]], r = 13.5, path = -1},
	{par = 3, at = [[39, 329], [-91, 389]], r = 14.5, path = 1},
	{par = 4, at = [[-150, 394], [-114, 238], [23, 136]], r = 13.0, path = 1},
	{par = 4, at = [[70, 172], [185, 284], [392, 324]], r = 14.0, path = 1},
	{par = 5, at = [[436, 343], [376, 90], [210, -50]], r = 15.0, path = -1}]
const LAKES_WINTER := [[-300.5, 307.0, 34.8, 24.0, 1.64, 20.0], [420.4, -183.3, 37.1, 24.0, 2.32, 20.0], [166.3, -297.5, 17.6, 33.2, -1.44, 16.7], [336.4, 190.0, 20.3, 50.3, -0.86, 19.3], [-448.7, -387.8, 15.3, 45.6, 1.45, 14.6], [-221.4, 128.0, 27.5, 48.9, 0.91, 26.1], [-343.0, -213.9, 35.9, 44.8, -0.57, 34.2], [-17.5, -191.2, 24.6, 56.0, 1.28, 23.4]]
const HOUSE_WINTER := [144.7, -42.2, 13.0, 6.0, -.25, 4.2]

## In the manner of the great spring tournament course: wide fairways between tall pines, no water until the eleventh, then a creek before the short twelfth and the thirteenth.
const PLAN_SPRING := [
	{par = 4, at = [[232, -69], [254, 147], [176, 253]], r = 13.0, path = 1},
	{par = 5, at = [[149, 196], [155, -8], [15, -249]], r = 14.0, path = -1},
	{par = 4, at = [[-47, -261], [13, -80], [79, 41]], r = 15.0, path = 1},
	{par = 3, at = [[79, 91], [42, 234]], r = 13.5, path = 1},
	{par = 4, at = [[11, 281], [171, 350], [383, 281]], r = 14.5, path = -1},
	{par = 3, at = [[399, 223], [424, 62]], r = 13.0, path = 1},
	{par = 4, at = [[464, 24], [521, 206], [454, 366]], r = 14.0, path = 1},
	{par = 5, at = [[409, 391], [200, 415], [-67, 388]], r = 15.0, path = 1},
	{par = 4, at = [[-126, 379], [-98, 208], [-5, 43]], r = 13.5, path = -1},
	{par = 4, at = [[-31, -8], [-143, 23], [-313, -64]], r = 14.5, path = 1},
	{par = 4, at = [[-329, -146], [-294, -298], [-237, -425]], r = 13.0, path = 1},
	{par = 3, at = [[-289, -457], [-463, -481]], r = 14.0, path = 1, up = 3, creek = 137},
	{par = 5, at = [[-510, -499], [-499, -230], [-363, -96]], r = 15.0, path = -1},
	{par = 4, at = [[-281, -114], [-139, -272], [-94, -448]], r = 13.5, path = -1},
	{par = 5, at = [[-117, -501], [78, -474], [306, -251]], r = 14.5, path = -1},
	{par = 3, at = [[323, -301], [383, -463]], r = 13.0, path = 1},
	{par = 4, at = [[439, -487], [489, -377], [511, -204]], r = 14.0, path = 1},
	{par = 4, at = [[471, -157], [284, -185], [178, -117]], r = 15.0, path = -1}]
const LAKES_SPRING := [[-281.0, -419.0, 24, 13, -1.08, 14], [-427.0, -456.0, 8, 32, -3.0, 12], [-404.9, -102.7, 8, 34, 0.49, 12], [270.0, -278.2, 9.5, 25, 0.87, 13], [319.4, -394.9, 48, 19, -1.22, 20]]
const HOUSE_SPRING := [174.9, -48.6, 13.0, 6.0, -.35, 4.2]
const BRIDGES_SPRING := [[-408.3, -453.3, -447.9, -458.7]]

## In the manner of the Florida tournament course: flat, water beside nearly every hole, and a seventeenth green alone on its island. tools/water.py found the lakes.
const PLAN_SOUTH := [
	{par = 4, at = [[-18, -86], [-19, 98], [-72, 221]], r = 13.0, path = -1},
	{par = 5, at = [[-86, 269], [116, 248], [367, 141]], r = 14.0, path = -1},
	{par = 3, at = [[383, 194], [503, 319]], r = 15.0, path = 1},
	{par = 4, at = [[512, 380], [355, 393], [221, 343]], r = 13.5, path = -1},
	{par = 4, at = [[178, 369], [39, 409], [-170, 398]], r = 14.5, path = -1},
	{par = 4, at = [[-226, 379], [-247, 227], [-127, 47]], r = 13.0, path = -1},
	{par = 4, at = [[-101, -3], [-98, -139], [-156, -304]], r = 14.0, path = -1},
	{par = 3, at = [[-185, -358], [-292, -430]], r = 15.0, path = -1},
	{par = 5, at = [[-350, -414], [-171, -177], [-190, 3]], r = 13.5, path = -1},
	{par = 4, at = [[-237, -40], [-332, -148], [-442, -335]], r = 14.5, path = 1},
	{par = 5, at = [[-478, -386], [-341, -511], [-28, -507]], r = 13.0, path = -1},
	{par = 4, at = [[27, -509], [150, -431], [309, -404]], r = 14.0, path = 1},
	{par = 3, at = [[360, -381], [495, -312]], r = 15.0, path = 1},
	{par = 4, at = [[510, -255], [367, -187], [169, -243]], r = 13.5, path = 1},
	{par = 4, at = [[208, -289], [55, -410], [-83, -433]], r = 14.5, path = 1},
	{par = 5, at = [[-100, -386], [39, -232], [284, -72]], r = 13.0, path = -1},
	{par = 3, at = [[283, -11], [205, 90]], r = 14.0, path = 1, up = 1.5, island = true, sand = [[.75, 2.2]]},
	{par = 4, at = [[120, 130], [89, -67], [-21, -189]], r = 15.0, path = 1}]
const LAKES_SOUTH := [[213.5, 79.5, 48.0, 36.0, 2.23, 30.0], [52.7, 37.7, 74.9, 26.9, -1.88, 20.0], [171.8, -71.5, 75.8, 26.9, 0.46, 20.0], [430.5, -406.0, 77.0, 26.8, 0.47, 20.0], [-105.8, 349.0, 76.6, 26.9, -3.11, 20.0], [-81.7, -258.2, 63.8, 25.0, -1.88, 20.0], [-184.6, -460.6, 76.3, 26.0, 0.01, 20.0], [285.4, 311.3, 76.9, 26.6, -2.77, 20.0], [-294.2, -260.0, 76.8, 26.8, 0.96, 20.0], [205.8, -478.2, 76.7, 26.6, 0.32, 20.0], [108.2, 301.5, 75.4, 27.0, -0.26, 20.0], [453.7, -157.7, 76.7, 26.9, 2.92, 20.0], [-174.9, 234.0, 76.7, 26.9, -1.15, 20.0], [-432.1, -199.1, 76.9, 26.7, -2.26, 20.0], [-82.0, 98.0, 71.1, 26.4, 1.89, 20.0], [72.6, -324.7, 77.0, 26.9, -2.49, 20.0]]
const HOUSE_SOUTH := [-54.2, -134.5, 13.0, 6.0, -.4, 4.2]

## What each season looks like. sun: where it stands. colour, energy: its light. ambient: light from the sky. haze, fog: the distance. rich: how strong colours are.
## autumn: turned and fallen leaves, 0 to 1. bare: no leaves on the trees. frost: 0 to 1. leaves: how many blow past. sky: see shaders/sky.gdshader.
## straw: pine needles on the ground under the trees. lush: how green the grass is kept. sand: its colour. blooms: what is in flower. wall, roof, flag: colours of the clubhouse and the flags.
const LOOKS := {
	"summer": {sun = Vector3(-.78, .3, -.5), colour = Color(1.0, .83, .60), energy = 2.5, ambient = .85, haze = Color(.50, .56, .60), fog = .0007, rich = 1.04, hills = [Color("8f9a88"), Color("a9aea0")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 160, falling = [Color("7f8a3a"), Color("c29a3c"), Color("b8742c"), Color("8a4f26")], sky = {}},
	"autumn": {sun = Vector3(-.70, .27, -.62), colour = Color(1.0, .75, .46), energy = 2.75, ambient = .82, haze = Color(.62, .54, .44), fog = .0010, rich = 1.10, hills = [Color("a08a68"), Color("b9a88e")],
		autumn = 1.0, bare = false, frost = 0.0, leaves = 420, falling = [Color("c9541c"), Color("d9861f"), Color("e0a52c"), Color("8a3a1c")],
		sky = {low = Vector3(.86, .68, .47), mid = Vector3(.42, .53, .66), top = Vector3(.13, .26, .48), glow = Vector3(.62, .34, .10), sunlit = Vector3(.92, .60, .32), earth = Vector3(.16, .11, .05)}},
	"winter": {sun = Vector3(-.80, .22, -.42), colour = Color(1.0, .84, .66), energy = 2.2, ambient = .56, haze = Color(.40, .47, .56), fog = .0012, rich = 1.0, hills = [Color("8d98a2"), Color("a7b0b7")],
		autumn = 0.0, bare = true, frost = 1.0, leaves = 0, falling = [Color("8a7a5a")],
		sky = {low = Vector3(.60, .57, .55), mid = Vector3(.27, .39, .54), top = Vector3(.09, .19, .37), glow = Vector3(.44, .26, .13), shaded = Vector3(.25, .30, .38), sunlit = Vector3(.56, .43, .32), earth = Vector3(.30, .33, .35), clouds = .70}},	"spring": {sun = Vector3(-.62, .46, -.55), colour = Color(1.0, .89, .70), energy = 2.4, ambient = .74, haze = Color(.50, .58, .62), fog = .0008, rich = 1.10, hills = [Color("7f9478"), Color("a3b0a2")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 130, falling = [Color("f3e3ea"), Color("eaa6c2"), Color("f6f0ee"), Color("d96a9a")], straw = 1.0, lush = .85, sand = Vector3(.80, .775, .72), blooms = ["gorse", "birch"],
		wall = Color("ece9df"), roof = Color("4a5450"), flag = Vector3(.78, .56, .03),
		sky = {low = Vector3(.70, .73, .72), mid = Vector3(.30, .52, .78), top = Vector3(.08, .24, .55), glow = Vector3(.42, .28, .13), sunlit = Vector3(.82, .72, .56), clouds = .70}},
	"south": {sun = Vector3(-.50, .62, -.42), colour = Color(1.0, .92, .77), energy = 2.2, ambient = .68, haze = Color(.50, .62, .70), fog = .0008, rich = 1.12, hills = [Color("86a08c"), Color("a6b8b4")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .7, sand = Vector3(.74, .67, .53),
		wall = Color("eadfc6"), roof = Color("a4532f"), flag = Vector3(.70, .70, .66),
		sky = {low = Vector3(.66, .76, .80), mid = Vector3(.24, .52, .80), top = Vector3(.05, .22, .56), glow = Vector3(.36, .28, .16), sunlit = Vector3(.88, .80, .66), clouds = .69}},

}

## name and time are what the title screen says. For the later courses, at, rolls and hills shape the land, mix says how much pine, spruce, birch and oak grows,
## trees at most how many, and woods how close they come.
const ALL := [
	{name = "Low Sun", time = "Late summer", season = "summer", plan = PLAN, lakes = LAKES, house = HOUSE},
	{name = "Amberwood", time = "Autumn", season = "autumn", plan = PLAN_AUTUMN, lakes = LAKES_AUTUMN, house = HOUSE_AUTUMN, at = Vector2(2310, -1740), rolls = 1.0, hills = 1.25, mix = [.06, .10, .38, .5], trees = 3600, woods = 1.0},
	{name = "Frostmere", time = "Winter", season = "winter", plan = PLAN_WINTER, lakes = LAKES_WINTER, house = HOUSE_WINTER, at = Vector2(-1420, 3150), rolls = 1.15, hills = .8, mix = [0.0, .10, .40, .5], trees = 2600, woods = .55},
	{name = "Pinebloom", time = "Spring", season = "spring", plan = PLAN_SPRING, lakes = LAKES_SPRING, house = HOUSE_SPRING, bridges = BRIDGES_SPRING, at = Vector2(4210, 1980), rolls = .8, hills = 1.9, trees = 3600, woods = 1.15, hollow = 150.0, wide = 19, rough = 20, bushes = 2600},
	{name = "Palmwater", time = "Midsummer", season = "south", plan = PLAN_SOUTH, lakes = LAKES_SOUTH, house = HOUSE_SOUTH, at = Vector2(-3080, -2210), rolls = .6, hills = .45, trees = 2300, woods = .5, bushes = 300},
]
