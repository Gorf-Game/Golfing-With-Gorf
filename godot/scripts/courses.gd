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
	{par = 4, at = [[188.5, -495.2], [-82.9, -496.1], [-226.0, -533.0]], r = 13.0, path = -1, wide = 21, traps = [[-92.4, -508.8, 5.5], [-78.6, -511.7, 5.5], [-215.4, -514.7, 5]]},
	{par = 5, at = [[-287.4, -470.9], [-188.9, -251.7], [14.7, -141.1]], r = 14.0, path = -1, wide = 24, traps = [[-224.9, -262.4, 5], [-213.2, -260.4, 5.5], [5.3, -161.9, 5.5], [-2.0, -124.7, 6]]},
	{par = 4, at = [[53.9, -90.7], [-134.8, -120.8], [-277.9, -156.6]], r = 14.0, path = -1, wide = 16, traps = [[-204.8, -107.2, 6.5], [-191.0, -110.1, 6], [-179.3, -108.1, 5], [-186.7, -99.4, 4.5], [-285.3, -132.4, 5.5]]},
	{par = 3, at = [[-272.6, -198.4], [-458.1, -80.0]], r = 14.0, path = 1, traps = [[-450.1, -102.0, 6], [-438.1, -67.9, 6]]},
	{par = 4, at = [[-527.0, -89.7], [-377.5, 150.9], [-204.8, 229.4]], r = 14.0, path = -1, wide = 21, traps = [[-362.7, 122.7, 6.5], [-347.9, 135.3, 6.5], [-182.0, 228.3, 5.5]]},
	{par = 3, at = [[-226.0, 167.3], [-271.5, 14.1]], r = 13.0, path = -1, up = 2, traps = [[-275.8, 35.4, 5.5], [-266.2, 39.3, 5]]},
	{par = 4, at = [[-346.8, -16.0], [-113.6, -50.9], [85.7, -64.5]], r = 12.0, path = 1, wide = 16, traps = [[69.1, -75.7, 5], [67.1, -61.3, 4], [73.0, -48.0, 5], [92.8, -82.0, 4], [104.5, -63.1, 4]]},
	{par = 5, at = [[185.3, -83.9], [-27.7, -262.4], [-113.6, -406.9], [-200.5, -454.4]], r = 13.0, path = -1, wide = 18, traps = [[-18.2, -284.7, 6.5], [-8.7, -275.9, 6], [-3.4, -265.3, 6]]},
	{par = 4, at = [[-265.2, -502.9], [8.3, -409.8], [149.3, -448.6]], r = 13.0, path = -1, from = 120, wide = 18, traps = [[140.0, -468.8, 6], [128.5, -456.5, 6]]},
	{par = 4, at = [[251.0, -466.1], [271.2, -243.9], [440.8, -53.8]], r = 14.0, path = -1, wide = 22, traps = [[360.2, -134.3, 6.5], [370.8, -122.7, 6.5], [378.2, -110.1, 6], [419.4, -64.6, 6.5]]},
	{par = 4, at = [[527.7, -93.6], [511.8, 165.4], [435.5, 289.6]], r = 12.0, path = 1, from = 95, wide = 21, traps = [[427.0, 309.0, 4]]},
	{par = 3, at = [[398.4, 270.2], [399.4, 407.9]], r = 11.0, path = -1, up = 2, creek = 85, way = [999, [[413, 262], [414, 285], [416, 302], [424.6, 317.4], [430.6, 325.4], [440, 338], [449.4, 350.6], [455.4, 358.6], [451, 382], [434, 402], [427, 422], [414, 440], [402, 452]]], traps = [[386.4, 397.2, 3.2], [386.3, 419.9, 4], [398.3, 425.2, 3.6]]},
	{par = 5, at = [[389.9, 451.5], [205.5, 236.2], [22.1, 261.4]], r = 14.0, path = -1, from = 118, way = [165, [[380, 446], [360, 442], [341, 447], [333.4, 438.6], [328, 431], [321, 421], [314, 411], [308.6, 403.4], [300, 385]]], wide = 21, traps = [[-0.7, 261.4, 5.5], [5.7, 276.4, 5], [30.8, 281.3, 4.5], [58.1, 282.8, 6]]},
	{par = 4, at = [[7.2, 225.5], [233.0, 142.1], [399.4, 42.2]], r = 15.0, path = -1, wide = 19, traps = []},
	{par = 5, at = [[469.4, -16.0], [278.6, 22.8], [-88.2, 89.7]], r = 14.0, path = 1, wide = 20, traps = [[-93.6, 67.5, 5.5]]},
	{par = 3, at = [[-54.2, 160.5], [-199.5, 66.5]], r = 14.0, path = 1, up = 1.5, traps = [[-207.8, 45.2, 5.5], [-174.0, 66.5, 5], [-216.0, 81.5, 5]]},
	{par = 4, at = [[-136.9, 37.4], [13.6, 7.3], [226.7, -46.1]], r = 14.0, path = -1, wide = 18, traps = [[207.5, -58.4, 5.5], [205.7, -35.8, 6]]},
	{par = 4, at = [[318.9, -30.5], [170.5, -263.3], [191.7, -416.6]], r = 14.0, path = 1, wide = 19, traps = [[155.6, -296.3, 7], [156.7, -283.7, 5], [154.6, -274.0, 5], [177.2, -398.2, 6], [214.9, -413.4, 6]]}]
const LAKES_SPRING := [[533.0, 286.2, 7.5, 35.4, 1.282, 10], [485.3, 308.9, 7.5, 49.9, 1.015, 10], [429.6, 347.2, 7.5, 58.3, 0.928, 10], [375.6, 387.6, 7.5, 49.6, 0.933, 10], [319.9, 423.4, 7.5, 56.6, 1.055, 10], [470.4, 277.9, 10, 20.5, 0.077, 12], [-43.6, 94.6, 11, 27.7, -0.0, 12], [-171.9, 96.0, 10, 41.0, -1.297, 12], [-123.2, 121.8, 12, 44.2, -0.986, 13]]
const HOUSE_SPRING := [232.0, -521.4, 13.0, 6.0, 0.0, 4.2]
const BRIDGES_SPRING := [[428.5, 322.7, 451.5, 353.3], [330.5, 434.5, 311.5, 407.5]]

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

## The driving range: a field with small greens to aim at, each of them kept as a short hole from the middle of the row of mats. marks: flags without a green, and how many yards off.
const PLAN_RANGE := [
	{par = 3, at = [[0, 300], [-13, 256.2]], r = 6.0, path = 1, traps = []},
	{par = 3, at = [[0, 300], [17, 233.6]], r = 6.5, path = 1, traps = []},
	{par = 3, at = [[0, 300], [-27, 212.6]], r = 7.5, path = 1, traps = [[-22.0, 225.5, 4]]},
	{par = 3, at = [[0, 300], [9, 186.1]], r = 8.0, path = 1, traps = [[4.2, 171.9, 4.5]]},
	{par = 3, at = [[0, 300], [-40, 168.8]], r = 8.5, path = 1, traps = [[-26.7, 177.9, 5], [-52.8, 176.5, 4]]},
	{par = 3, at = [[0, 300], [36, 144.1]], r = 9.0, path = 1, traps = [[46.0, 131.5, 4.5]]},
	{par = 3, at = [[0, 300], [-14, 117.7]], r = 9.5, path = 1, traps = [[-4.7, 132.1, 5], [-9.4, 101.1, 5]]},
	{par = 3, at = [[0, 300], [24, 72.7]], r = 10.5, path = 1, traps = [[12.9, 87.9, 5.5]]}]
const MATS := [[-14, 300], [-10, 300], [-6, 300], [-2, 300], [2, 300], [6, 300], [10, 300], [14, 300]]
const MARKS := [[20, 269.4, 40], [42, 229.2, 90], [-58, 212.3, 115], [-6, 172.1, 140], [-46, 99.5, 225], [50, 100.4, 225], [-22, 49.5, 275], [14, 26.0, 300], [-8, -1.6, 330]]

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
		sky = {low = Vector3(.60, .57, .55), mid = Vector3(.27, .39, .54), top = Vector3(.09, .19, .37), glow = Vector3(.44, .26, .13), shaded = Vector3(.25, .30, .38), sunlit = Vector3(.56, .43, .32), earth = Vector3(.30, .33, .35), clouds = .70}},
	"spring": {sun = Vector3(-.62, .46, -.55), colour = Color(1.0, .89, .70), energy = 2.4, ambient = .74, haze = Color(.50, .58, .62), fog = .0008, rich = 1.10, hills = [Color("7f9478"), Color("a3b0a2")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 130, falling = [Color("f3e3ea"), Color("eaa6c2"), Color("f6f0ee"), Color("d96a9a")], straw = 1.0, lush = .85, sand = Vector3(.80, .775, .72), blooms = ["gorse", "birch"],
		wall = Color("ece9df"), roof = Color("4a5450"), flag = Vector3(.78, .56, .03),
		sky = {low = Vector3(.70, .73, .72), mid = Vector3(.30, .52, .78), top = Vector3(.08, .24, .55), glow = Vector3(.42, .28, .13), sunlit = Vector3(.82, .72, .56), clouds = .70}},
	"south": {sun = Vector3(-.50, .62, -.42), colour = Color(1.0, .92, .77), energy = 2.2, ambient = .68, haze = Color(.50, .62, .70), fog = .0008, rich = 1.12, hills = [Color("86a08c"), Color("a6b8b4")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .7, sand = Vector3(.74, .67, .53),
		wall = Color("eadfc6"), roof = Color("a4532f"), flag = Vector3(.70, .70, .66),
		sky = {low = Vector3(.66, .76, .80), mid = Vector3(.24, .52, .80), top = Vector3(.05, .22, .56), glow = Vector3(.36, .28, .16), sunlit = Vector3(.88, .80, .66), clouds = .69}},
	"links": {sun = Vector3(-.72, .38, -.30), colour = Color(1.0, .90, .74), energy = 2.45, ambient = .80, haze = Color(.55, .60, .64), fog = .0006, rich = 1.04, hills = [Color("939a88"), Color("aab0ab")], high = .35,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], dry = 1.0, plots = 1.0, sand = Vector3(.66, .59, .45), blooms = [],
		wall = Color("b9a98a"), roof = Color("5a5f66"), flag = Vector3(.72, .56, .04),
		sky = {low = Vector3(.72, .74, .73), mid = Vector3(.32, .50, .70), top = Vector3(.09, .24, .48), glow = Vector3(.44, .32, .17), shaded = Vector3(.34, .38, .43), sunlit = Vector3(.86, .78, .64), earth = Vector3(.30, .32, .27), clouds = .60}},

	"heath": {sun = Vector3(-.70, .40, -.34), colour = Color(1.0, .88, .69), energy = 2.6, ambient = .74, haze = Color(.50, .59, .69), fog = .00012, rich = 1.12, hills = [Color("939a88"), Color("aab0ab")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], dry = .50, lush = .45, heath = 1.0, plots = 1.0, sand = Vector3(.76, .70, .56), blooms = ["gorse"], bloom = .6, map = ["7a5f60", "6f5a54", "87904f"],
		wall = Color("e6e0d2"), roof = Color("4c5158"), flag = Vector3(.72, .06, .05),
		sky = {low = Vector3(.70, .76, .80), mid = Vector3(.25, .48, .76), top = Vector3(.05, .20, .50), glow = Vector3(.44, .32, .17), shaded = Vector3(.36, .41, .48), sunlit = Vector3(.90, .80, .64), earth = Vector3(.28, .30, .24), clouds = .66}},
	"coast": {sun = Vector3(.58, .47, .52), colour = Color(1.0, .90, .74), energy = 2.5, ambient = .74, haze = Color(.56, .64, .70), fog = .00022, rich = 1.06, hills = [Color("7d8a86"), Color("9aa7a8")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .6, sand = Vector3(.74, .69, .58), rocky = 1.0, forest = .8, blooms = [],
		wall = Color("e2dac8"), roof = Color("5b544c"), walls = [Color("b9a78a"), Color("d8cfbd"), Color("8d7a62"), Color("a59882"), Color("e4ddcf")], roofs = [Color("5f564c"), Color("4b4844"), Color("6d5a48"), Color("8a5a44")], pitch = .5, flag = Vector3(.72, .56, .04),
		map = ["6f7748", "7b8350", "7f9150"], shoal = Vector3(.045, .17, .165), depths = Vector3(.008, .050, .085),
		sky = {low = Vector3(.70, .76, .79), mid = Vector3(.28, .50, .74), top = Vector3(.06, .22, .52), glow = Vector3(.40, .30, .17), sunlit = Vector3(.88, .80, .66), earth = Vector3(.20, .27, .31), clouds = .70}},
	"blossom": {sun = Vector3(-.40, .50, .62), colour = Color(1.0, .90, .76), energy = 2.45, ambient = .80, haze = Color(.60, .66, .72), fog = .00016, rich = 1.08, hills = [Color("7d8a86"), Color("9aa7a8")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 260, falling = [Color("f7dbe4"), Color("f3bfd0"), Color("fbeef2"), Color("eea6bf")], petals = 1.0, lush = .75, sand = Vector3(.80, .76, .68), rocky = 1.0, stone = Vector3(.62, .60, .62), forest = .9, cherries = .85, blooms = ["gorse"], bloom = .6,
		wall = Color("ece6d8"), roof = Color("3f464c"), walls = [Color("e6dfd0"), Color("d8cfbd"), Color("8a6a4c"), Color("efeadf"), Color("7a5c44")], roofs = [Color("3f464c"), Color("4a5157"), Color("384046"), Color("55504a")], pitch = .55, flag = Vector3(.70, .05, .05),
		map = ["5f7044", "6a7c4b", "79934f"], shoal = Vector3(.050, .20, .20), depths = Vector3(.008, .055, .100),
		sky = {low = Vector3(.76, .79, .84), mid = Vector3(.33, .53, .78), top = Vector3(.08, .24, .55), glow = Vector3(.46, .31, .19), sunlit = Vector3(.93, .84, .76), earth = Vector3(.20, .27, .31), clouds = .66}},
	"downs": {sun = Vector3(-.62, .60, -.30), colour = Color(1.0, .94, .83), energy = 2.15, ambient = .72, haze = Color(.60, .70, .80), fog = .00012, rich = 1.12, hills = [Color("8fa07a"), Color("a9b8a8")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .85, dry = .18, sand = Vector3(.82, .80, .74), rocky = 1.0, chalk = 1.0, boards = 1.0, stone = Vector3(3.0, 3.0, 2.9), blooms = [],
		wall = Color("a5523c"), roof = Color("8f9698"), walls = [Color("a5523c"), Color("c9c2b0"), Color("8c4a38"), Color("b9b4a4"), Color("a5523c")], roofs = [Color("8f9698"), Color("7d3f33"), Color("8f9698"), Color("858c8e")], pitch = .8, flag = Vector3(.72, .06, .05),
		map = ["7a8a48", "86944f", "8aa055"], shoal = Vector3(.095, .33, .32), depths = Vector3(.012, .105, .160),
		sky = {low = Vector3(.72, .82, .90), mid = Vector3(.24, .50, .86), top = Vector3(.045, .19, .56), glow = Vector3(.34, .30, .22), sunlit = Vector3(1.0, .96, .88), earth = Vector3(.12, .26, .30), clouds = .74}},
	"arctic": {sun = Vector3(.52, .50, .60), colour = Color(.74, .85, 1.0), energy = 1.3, ambient = 2.7, haze = Color(.13, .18, .30), fog = .00016, rich = 1.10, hills = [Color("3a4252"), Color("4a5366")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .60, dry = .25, polar = 1.0, sand = Vector3(.70, .69, .66), rocky = 1.0, stone = Vector3(.74, .82, .95), blooms = [], boards = 1.0,
		wall = Color("7a1f18"), roof = Color("3c4238"), walls = [Color("7a1f18"), Color("7a1f18"), Color("8a2a1e"), Color("d8d4c8"), Color("7a1f18")], roofs = [Color("3c4238"), Color("33383c"), Color("4a5038"), Color("33383c")], flag = Vector3(.85, .42, .04),
		map = ["6d6a4a", "7a6f4c", "7c8a58"], shoal = Vector3(.030, .085, .095), depths = Vector3(.006, .020, .038),
		sky = {day = .16, aurora = 1.0, low = Vector3(.115, .175, .30), mid = Vector3(.034, .068, .165), top = Vector3(.008, .017, .060), glow = Vector3(.16, .20, .26), dusk_dir = Vector3(-.80, 0, -.60), ember = Vector3(.90, .30, .085), shaded = Vector3(.030, .045, .090), sunlit = Vector3(.10, .13, .20), earth = Vector3(.05, .07, .11), clouds = .85}},
	"mist": {sun = Vector3(.80, .27, -.44), colour = Color(1.0, .85, .64), energy = 2.35, ambient = .95, haze = Color(.72, .74, .76), fog = .0011, low_mist = [3.6, .016], rich = 1.06, hills = [Color("9aa89a"), Color("b9c2bd")],
		autumn = 0.0, bare = false, frost = 0.0, leaves = 60, falling = [Color("f4f1e6"), Color("f0ece0"), Color("8fa04a")], lush = .80, plots = 1.0, bells = 1.0, sand = Vector3(.72, .64, .50), blooms = ["gorse"], bloom = .8,
		wall = Color("8a4a36"), roof = Color("5a4a44"), walls = [Color("9a5640"), Color("a8634a"), Color("8c4c3a"), Color("c9bfae"), Color("a05a44"), Color("b06e55")], roofs = [Color("7a4634"), Color("5c5552"), Color("6e4236"), Color("4f4d4e")], pitch = .8, flag = Vector3(.72, .06, .05),
		map = ["5b7044", "668048", "7a9450"],
		sky = {low = Vector3(.86, .80, .70), mid = Vector3(.50, .63, .76), top = Vector3(.16, .34, .60), glow = Vector3(.66, .42, .18), sunlit = Vector3(1.0, .84, .64), earth = Vector3(.42, .42, .38), clouds = .52}},
	"savanna": {sun = Vector3(-.70, .34, .46), colour = Color(1.0, .83, .58), energy = 2.75, ambient = .72, haze = Color(.68, .60, .50), fog = .00020, rich = 1.08, hills = [Color("9a8a70"), Color("b0a490")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], dry = .85, lush = .50, veld = 1.0, sand = Vector3(.80, .73, .60), rocky = .6, stone = Vector3(.66, .70, .76), blooms = [],
		wall = Color("c9a878"), roof = Color("8a7350"), walls = [Color("c9a878"), Color("b8946a"), Color("d4ba90"), Color("bfa27a"), Color("ae8a62")], roofs = [Color("8a7350"), Color("7c6746"), Color("94805c"), Color("84704a")], pitch = 1.25, flag = Vector3(.72, .08, .04),
		map = ["9a8352", "a68e5a", "8b9152"], shoal = Vector3(.090, .115, .070), depths = Vector3(.030, .052, .040),
		sky = {low = Vector3(.86, .76, .62), mid = Vector3(.38, .54, .72), top = Vector3(.09, .24, .52), glow = Vector3(.62, .36, .12), sunlit = Vector3(.95, .78, .56), earth = Vector3(.26, .21, .13), clouds = .74}},
	"desert": {sun = Vector3(-.66, .42, .50), colour = Color(1.0, .87, .66), energy = 2.75, ambient = .70, haze = Color(.62, .60, .60), fog = .00012, rich = 1.08, hills = [Color("9a7f70"), Color("b09a90")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .5, sand = Vector3(.78, .73, .63), rocky = 1.0, arid = 1.0, stone = Vector3(1.75, .98, .66), blooms = [],
		wall = Color("d9bf98"), roof = Color("8a4a32"), walls = [Color("b9a083"), Color("c9b598"), Color("a08468"), Color("b0957a"), Color("d3c4aa")], roofs = [Color("80543f"), Color("74493a"), Color("8a6150"), Color("6a5146")], pitch = .45, flag = Vector3(.72, .56, .04),
		map = ["a5805c", "b28d68", "7f9150"],
		sky = {low = Vector3(.80, .78, .73), mid = Vector3(.30, .52, .78), top = Vector3(.06, .22, .54), glow = Vector3(.50, .33, .16), sunlit = Vector3(.92, .80, .62), earth = Vector3(.30, .21, .15), clouds = .76}},
	# alp: over a wooded valley the trees thin out, then bare rock, then snow
	# jungle: rainforest up to the foot of green cliffs
	"tropic": {sun = Vector3(-.40, .60, -.52), colour = Color(1.0, .93, .80), energy = 2.45, ambient = .76, haze = Color(.58, .67, .71), fog = .00022, rich = 1.12, hills = [Color("6f8f80"), Color("9ab0ac")], high = 0.0,
		autumn = 0.0, bare = false, frost = 0.0, leaves = 0, falling = [Color("7f8a3a")], lush = .85, sand = Vector3(.80, .75, .64), rocky = .9, jungle = 1.0, stone = Vector3(.44, .40, .38), blooms = [],
		wall = Color("eadfc6"), roof = Color("5d6a58"), flag = Vector3(.72, .56, .04), map = ["2f4a2a", "38562f", "6a8f45"],
		sky = {low = Vector3(.72, .80, .83), mid = Vector3(.28, .53, .78), top = Vector3(.05, .21, .53), glow = Vector3(.36, .29, .17), sunlit = Vector3(.90, .84, .72), earth = Vector3(.10, .17, .09), clouds = .78}},
	"mountain": {sun = Vector3(-.70, .31, .50), colour = Color(1.0, .84, .62), energy = 2.75, ambient = .80, haze = Color(.60, .60, .64), fog = .00010, rich = 1.10, hills = [Color("6f7f86"), Color("93a3ad")], high = 0.0,
		autumn = .6, bare = false, frost = 0.0, leaves = 220, falling = [Color("e8b52a"), Color("f0c747"), Color("d79a22"), Color("c9b04a")], lush = .42, sand = Vector3(.80, .77, .70), rocky = 1.0, forest = 1.0, alp = 1.0, stone = Vector3(.86, .98, 1.26), blooms = [],
		wall = Color("b8a98f"), roof = Color("4c5650"), flag = Vector3(.72, .10, .06), map = ["4e573a", "5a6040", "7d8a4a"], shoal = Vector3(.115, .270, .250), depths = Vector3(.020, .105, .115),
		sky = {low = Vector3(.86, .77, .66), mid = Vector3(.34, .51, .72), top = Vector3(.08, .21, .48), glow = Vector3(.58, .36, .14), sunlit = Vector3(.95, .76, .54), earth = Vector3(.14, .15, .10), clouds = .68}},
}

## The places in ALL of the courses you play a round on: all but the driving range.
static func played() -> Array:
	return range(ALL.size()).filter(func(i: int) -> bool: return not ALL[i].has("mats"))

## A few words on where or when it is.
static func setting(i: int) -> String: return "Endless balls" if ALL[i].has("mats") else ALL[i].time

## The place of the driving range in ALL.
static func practice() -> int:
	for i in ALL.size(): if ALL[i].has("mats"): return i
	return -1

## name and time are what the title screen says. For the later courses, at, rolls and hills shape the land, mix says how much pine, spruce, birch and oak grows,
## trees at most how many, and woods how close they come.
const ALL := [
	{name = "Low Sun", time = "Late summer", season = "summer", plan = PLAN, lakes = LAKES, house = HOUSE},
	{name = "Amberwood", time = "Autumn", season = "autumn", plan = PLAN_AUTUMN, lakes = LAKES_AUTUMN, house = HOUSE_AUTUMN, at = Vector2(2310, -1740), rolls = 1.0, hills = 1.25, mix = [.06, .10, .38, .5], trees = 3600, woods = 1.0},
	{name = "Frostmere", time = "Winter", season = "winter", plan = PLAN_WINTER, lakes = LAKES_WINTER, house = HOUSE_WINTER, at = Vector2(-1420, 3150), rolls = 1.15, hills = .8, mix = [0.0, .10, .40, .5], trees = 2600, woods = .55},
	{name = "Pinebloom", time = "Spring", season = "spring", plan = PLAN_SPRING, lakes = LAKES_SPRING, house = HOUSE_SPRING, bridges = BRIDGES_SPRING, at = Vector2(4210, 1980), rolls = .8, hills = 1.2, trees = 3900, woods = 1.15, hollow = 120.0, wide = 19, rough = 20, bushes = 2600, fall = 20.0, rim = 8.0, layout = 2},
	{name = "Palmwater", time = "Midsummer", season = "south", plan = PLAN_SOUTH, lakes = LAKES_SOUTH, house = HOUSE_SOUTH, at = Vector2(-3080, -2210), rolls = .6, hills = .45, trees = 2300, woods = .5, bushes = 300},
	{name = "Driving range", time = "Late summer", season = "summer", plan = PLAN_RANGE, lakes = [[39.0, 181.0, 15.0, 10.0, .2, 12.0]], house = [0.0, 346.0, 13.0, 6.0, 0.0, 4.2], mats = MATS, marks = MARKS, at = Vector2(610, 940), rolls = .35, hills = .5, mix = [.3, .12, .2, .38], trees = 1100, woods = 1.1, bushes = 160, hollow = 24.0},
	{name = "Auldmarram", time = "By the sea", season = "links", plan = Auldmarram.PLAN, twins = Auldmarram.TWINS, land = Auldmarram.LAND, pots = Auldmarram.POTS, out = Auldmarram.OUT, roads = Auldmarram.PATHS, houses = Auldmarram.HOUSES, sea = Auldmarram.SEA, shore = {sand = 26.0, rise = 46.0, dunes = 3.2, bed = .06}, lakes = [],
		streams = [{at = Auldmarram.BURNS[0], wide = 2.7, bank = .85, deep = .45, wall = true, pace = .9}], bridges = [[-190.2, 1045.9, -176.0, 1046.5, .3, .75], [-85.6, 970.6, -82.9, 977.8, .5, .3], [-209.0, 991.8, -202.1, 996.1, .5, .3], [-168.6, 955.7, -163.9, 949.4, .5, .3], [-182.0, 1071.5, -178.0, 1077.1, .6, .3]],
		house = [84.4, 1158.4, 13.0, 6.0, .945, 8.6], at = Vector2(1730, -860), rolls = .62, hills = .30, rim = 3.0, trees = 0, bushes = 3600, rough = 9},
	{name = "Saltcliff", time = "Above the ocean", season = "coast", plan = Saltcliff.PLAN, twins = [], land = Saltcliff.LAND, relief = true, sandy = true, sea = Saltcliff.SEA, islets = Saltcliff.ISLETS, shore = {cliff = 7.0, bed = .22}, roads = Saltcliff.PATHS, houses = Saltcliff.HOUSES, lakes = [],
		bridges = Saltcliff.BRIDGES,
		streams = [{at = Saltcliff.BURNS[0], wide = 5.0, bank = .7, reach = 9.0}, {at = Saltcliff.BURNS[1], wide = 4.7, bank = .7, reach = 9.0}, {at = Saltcliff.BURNS[2], wide = 4.2, bank = .6, reach = 8.0}], house = [-664.0, -116.0, 13.0, 6.0, 1.45, 8.6], at = Vector2(1210, 2460), rolls = .22, hills = .5, trees = 2300, woods = 1.15, bushes = 700, rough = 11},
	{name = "Emberrock", time = "In the desert", season = "desert", plan = Emberrock.PLAN, twins = [], land = Emberrock.LAND, relief = true, sandy = true, desert = true, ponds = Emberrock.PONDS, roads = Emberrock.PATHS, houses = Emberrock.HOUSES, lakes = [], seen = 7400.0, hollow = 30.0,
		house = [614.0, -79.0, 13.0, 6.0, 0.0, 8.6], at = Vector2(-1890, 1340), rolls = .30, hills = .5, trees = 1500, woods = .7, bushes = 2200, rough = 12},
	{name = "Greyspire", time = "Mountain autumn", season = "mountain", plan = Greyspire.PLAN, twins = [], land = Greyspire.LAND, relief = true, sandy = true, sea = Greyspire.SEA, river = Greyspire.FLOW, falls = Greyspire.FALLS, upper = Greyspire.UPPER, shore = {cliff = 3.4, bed = .16}, ponds = Greyspire.PONDS, roads = Greyspire.PATHS, houses = Greyspire.HOUSES, bridges = Greyspire.BRIDGES, lakes = [], seen = 7600.0,
		house = [202.0, -389.0, 13.0, 6.0, 0.0, 8.6], at = Vector2(2670, -1980), rolls = .6, hills = .5, mix = [.35, .5, .10, .05], trees = 6200, woods = 1.7, bushes = 900, rough = 11},
	{name = "Jadefall", time = "In the rainforest", season = "tropic", plan = Jadefall.PLAN, twins = [], land = Jadefall.LAND, relief = true, sandy = true, roads = Jadefall.PATHS, houses = [], bridges = Jadefall.BRIDGES, lakes = [], seen = 7600.0,
		streams = [{at = Jadefall.BURNS[0], wide = 4.8, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 3.2}, {at = Jadefall.BURNS[1], wide = 5.4, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 3.6}, {at = Jadefall.BURNS[2], wide = 4.4, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 2.8}, {at = Jadefall.BURNS[3], wide = 5.6, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 3.4}, {at = Jadefall.BURNS[4], wide = 4.4, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 2.6}, {at = Jadefall.BURNS[5], wide = 6.4, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 2.4}, {at = Jadefall.BURNS[6], wide = 5.0, bank = .9, deep = .55, reach = 11.0, pace = 1.2, step = 2.0}, 
			{at = Jadefall.POOL, wide = 2.0, broad = Jadefall.BROAD, flat = 57.0, bank = .8, deep = .8, reach = 34.0, pace = .12, vary = 0.0}],
		house = [610.0, 372.0, 13.0, 6.0, 0.0, 8.6], threads = [[-700.0, 640.0, 5.0, 330.0], [-560.0, 760.0, 4.0, 300.0], [-250.0, 900.0, 5.0, 380.0], [150.0, 1050.0, 4.0, 320.0]], at = Vector2(-2270, 3080), rolls = .35, hills = .5, trees = 5000, woods = 1.7, bushes = 3600, rough = 11},
	{name = "Heatherdune", time = "In the heather", season = "heath", models = [["hotel", 65.0, 990.0, 3.75, 1.0]], plan = Heatherdune.PLAN, twins = [], land = Heatherdune.LAND, relief = true, sandy = true, sea = Heatherdune.SEA, roads = Heatherdune.PATHS, houses = Heatherdune.HOUSES, lakes = [], shore = {sand = 58.0, rise = 40.0, dunes = 3.2, bed = .05},
		seen = 7000.0, house = [44.0, 826.0, 13.0, 6.0, 1.2, 8.6], at = Vector2(1330, 3260), rolls = .55, hills = .3, trees = 0, bushes = 2600, heather = 12000, marram = 2200, rough = 9},
	{name = "Sakurane", time = "Cherry blossom", season = "blossom", models = [["torii", 238.0, -838.0, -.41, 0.0], ["pagoda", -188.0, -160.0, .6, 0.6, 1.3]], lanterns = true, volcano = [-3600.0, -4550.0, 1900.0], plan = Sakurane.PLAN, twins = [], land = Sakurane.LAND, relief = true, sandy = true, sea = Sakurane.SEA, roads = Sakurane.PATHS, houses = Sakurane.HOUSES, lakes = [], islets = Sakurane.ISLETS, shore = {cliff = 7.0, bed = .22},
		seen = 7600.0, house = [-352.0, 596.0, 13.0, 6.0, 1.2, 8.6], at = Vector2(-3110, 1160), rolls = .22, hills = .5, trees = 2600, woods = 1.3, bushes = 900, rough = 11},
	{name = "Thornveld", time = "On the savanna", season = "savanna", lodge = ["lodge", 13.0], models = [["lodge", 22.0, -285.0, 0.0, 0.0], ["baobab_0", -430.0, 30.0, 0.0, 0.2], ["baobab_1", 330.0, 40.0, 1.0, 0.2], ["baobab_0", 700.0, -170.0, 2.0, 0.2, 0.9], ["baobab_1", -990.0, 60.0, 3.0, 0.2, 0.85], ["baobab_0", 130.0, 320.0, 4.0, 0.2, 1.1]],
		herds = [["elephant", 560.0, -215.0, 55.0, 7], ["elephant", -380.0, 90.0, 70.0, 5], ["giraffe", 200.0, 20.0, 90.0, 6], ["giraffe", -330.0, -40.0, 80.0, 4], ["zebra", 640.0, 115.0, 60.0, 9], ["zebra", -850.0, 40.0, 80.0, 8], ["hippo", 345.0, 330.0, 62.0, 6], ["hippo", 600.0, -335.0, 45.0, 5], ["hippo", -785.0, 215.0, 26.0, 3], ["hippo", 0.0, -185.0, 26.0, 2]], mounds = 110, plan = Thornveld.PLAN, twins = [], land = Thornveld.LAND, relief = true, sandy = true, sea = Thornveld.SEA, roads = Thornveld.PATHS, houses = Thornveld.HOUSES, lakes = [], shore = {cliff = 3.0, bed = .12}, ponds = Thornveld.PONDS,
		seen = 7000.0, house = [22.0, -285.0, 13.0, 6.0, 0.0, 8.6], at = Vector2(3390, 910), rolls = .3, hills = .5, trees = 1900, woods = .9, bushes = 2400, rough = 14},
	{name = "Northlight", time = "Northern lights", season = "arctic", lodge = ["cabin_1", 3.9], models = [["hall", -295.0, 62.0, 0.4, 0.0], ["lighthouse", 20.0, -503.0, 2.6, 0.2],
		["cabin_0", -536.0, -95.0, 2.55, 0.0], ["cabin_2", -517.0, -87.0, 2.62, 0.0], ["cabin_1", -500.0, -73.0, 2.5, 0.0], ["cabin_0", -481.0, -60.0, 2.6, 0.0], ["cabin_2", -429.0, -33.0, 2.9, 0.0], ["cabin_1", -404.0, -33.0, -2.6, 0.0], ["rack", -548.0, -58.0, 1.0, 0.0], ["rack", -524.0, -48.0, 1.0, 0.0],
		["cabin_1", 300.0, -348.0, 3.2, 0.0], ["cabin_0", 362.0, -401.0, 3.08, 0.0], ["cabin_2", 224.0, -291.0, -1.9, 0.0], ["cabin_1", 725.0, -477.0, 2.41, 0.0], ["cabin_0", 737.0, -463.0, 2.2, 0.0], ["rack", 700.0, -470.0, 0.4, 0.0],
		["boat_0", -512.0, -118.0, 0.5, 0.0], ["boat_1", -478.0, -92.0, 2.4, 0.0], ["boat_0", -420.0, -84.0, -.4, 0.0], ["boat_1", 190.0, -400.0, 0.9, 0.0], ["boat_0", 330.0, -424.0, -2.2, 0.0], ["boat_1", 760.0, -492.0, 1.9, 0.0]], plan = Northlight.PLAN, twins = [], land = Northlight.LAND, relief = true, sandy = true, sea = Northlight.SEA, roads = Northlight.PATHS, houses = Northlight.HOUSES, lakes = [], islets = Northlight.ISLETS, shore = {cliff = 4.0, bed = .2}, ponds = Northlight.PONDS,
		seen = 7000.0, house = [-295.0, 62.0, 13.0, 6.0, 0.4, 8.6], at = Vector2(-860, -3420), rolls = .4, hills = .4, trees = 260, woods = .35, bushes = 700, rough = 9},
	{name = "Shearwater", time = "On the ridges", season = "downs", lodge = ["shed", 6.0], models = [["woolshed", -120.0, 244.0, 0.0, 0.0], ["pump", -430.0, 660.0, 0.6, 0.0], ["pump", 190.0, 130.0, 2.0, 0.0], ["pump", -190.0, -720.0, 1.0, 0.0]],
		herds = [["sheep", -430.0, 700.0, 70.0, 14], ["sheep", 48.0, 432.0, 50.0, 7], ["sheep", 168.0, 102.0, 60.0, 9], ["sheep", -477.0, -213.0, 45.0, 9], ["sheep", -80.0, -590.0, 50.0, 9], ["sheep", -222.0, 1077.0, 65.0, 12], ["sheep", 228.0, -528.0, 45.0, 6]], plan = Shearwater.PLAN, twins = [], land = Shearwater.LAND, relief = true, sandy = true, sea = Shearwater.SEA, roads = Shearwater.PATHS, houses = Shearwater.HOUSES, lakes = [], islets = Shearwater.ISLETS, shore = {cliff = 7.0, bed = .22},
		seen = 7000.0, house = [-120.0, 244.0, 13.0, 6.0, 0.0, 8.6], at = Vector2(880, 4130), rolls = .3, hills = .4, trees = 300, woods = .3, bushes = 400, rough = 11},
	{name = "Skerneside", time = "Misty morning", season = "mist", models = [["club", -168.0, 134.0, 3.142, 0.0], ["phone", -98.0, -216.0, 0.5, 0.0]], plan = Skerneside.PLAN, twins = Skerneside.TWINS, land = Skerneside.LAND, relief = true, sandy = true, sea = [], roads = Skerneside.PATHS, houses = Skerneside.HOUSES, wood = Skerneside.WOODS, lakes = [], ponds = Skerneside.PONDS,
		seen = 5000.0, house = [-168.0, 134.0, 13.0, 7.0, 0.0, 8.0], at = Vector2(5120, 2210), rolls = .3, hills = .4, trees = 3400, woods = .8, bushes = 700, bluebells = 24000, rough = 11},
]
