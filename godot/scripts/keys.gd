class_name Keys extends RefCounted
## Which key does what. The screen to change them is scripts/controls.gd. Keys are kept by where they are on the keyboard, and named by what is printed on them.
## The mouse, Esc, the arrow keys and the number keys for clubs always stay the same.

const WALK := 1
const PLAY := 2
## name: what it does, the key it starts with, and when it counts. Two things may share a key only if one is for walking and driving and the other for playing a shot.
const ALL := {
	forward = ["Forward", KEY_W, 3], back = ["Back", KEY_S, 3], left = ["Left", KEY_A, 3], right = ["Right", KEY_D, 3],
	run = ["Run", KEY_SHIFT, 3], jump = ["Jump, drift, or step up to the ball", KEY_SPACE, 3], go = ["Go to your ball or the next tee", KEY_F, 3],
	ride = ["Get in or out of the buggy", KEY_E, WALK], call = ["Call the buggy over", KEY_B, 3], horn = ["Horn, in the buggy (hold)", KEY_H, WALK], radio = ["Radio, in the buggy", KEY_V, WALK], map = ["Full map", KEY_M, 3],
	next = ["Next club", KEY_E, PLAY], prev = ["Previous club", KEY_Q, PLAY], putter = ["Putter", KEY_P, 3], spin = ["Spin (hold)", KEY_C, PLAY], crouch = ["Crouch, or slide at a run (hold)", KEY_C, WALK], shot = ["Shot type (hold)", KEY_X, PLAY], practice = ["Practice swing on or off", KEY_T, 3],
	range = ["Rangefinder", KEY_G, 3], card = ["Scorecard", KEY_TAB, 3], concede = ["Concede the hole in match play (hold)", KEY_K, 3], restart = ["Restart the hole", KEY_R, 3],
	mute = ["Sound on or off", KEY_N, 3], fps = ["Frame rate counter", KEY_F3, 3], full = ["Full screen", KEY_F11, 3]}
const FIXED := [KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_META]
static var now := {} ## name: the key, 0 for none

static func _static_init() -> void:
	reset()

static func reset() -> void:
	for k: String in ALL: now[k] = ALL[k][1]

static func is_it(e: InputEventKey, what: String) -> bool:
	return now[what] != 0 and e.physical_keycode == now[what]

static func down(what: String) -> bool:
	return now[what] != 0 and Input.is_physical_key_pressed(now[what])

## 1, -1 or 0, for a pair of keys that pull opposite ways.
static func pull(a: String, b: String) -> float:
	return float(down(a)) - float(down(b))

static func _clash(what: String, key: int) -> String:
	for k: String in ALL:
		if k != what and now[k] == key and ALL[k][2] & ALL[what][2]: return k
	return ""

## Gives something another key. If that key was taken, the two change places, or the other is left without one. Returns what to tell the player.
static func bind(what: String, key: int) -> String:
	if key in FIXED or key == 0: return "That key cannot be changed. Pick another." if key else "The game cannot tell that key apart. Pick another."
	var was: int = now[what]
	if key == was: return ""
	now[what] = key
	var said := ""
	var other := _clash(what, key)
	while other:
		now[other] = 0
		if was and not _clash(other, was): now[other] = was
		said = "%s is now %s." % [ALL[other][0], called(other)] if now[other] else "%s has no key now. Pick one for it." % ALL[other][0]
		other = _clash(what, key)
	return said

static func called(what: String) -> String:
	return printed(now[what]) if now[what] else "no key"

static func printed(key: int) -> String:
	var l := DisplayServer.keyboard_get_label_from_physical(key as Key) if DisplayServer.get_name() != "headless" else KEY_NONE
	return OS.get_keycode_string(l if l != KEY_NONE else key as Key)

## Puts the names of the keys into a text: {go} becomes F, and {walk} the four for moving.
static func fill(text: String) -> String:
	var four := ["forward", "left", "back", "right"].map(called)
	text = text.replace("{walk}", "".join(four) if four.all(func(s: String) -> bool: return s.length() == 1) else ", ".join(four))
	for k: String in ALL: text = text.replace("{%s}" % k, called(k))
	return text

static func from(c: ConfigFile) -> void:
	reset()
	for k: String in ALL:
		var v: Variant = c.get_value("keys", k, ALL[k][1])
		if v is int and v >= 0 and not v in FIXED: now[k] = v
	# saved before there was a key for these: whatever you use T, H or V for keeps it
	for k: String in ["practice", "horn", "radio"]: if not c.has_section_key("keys", k) and _clash(k, now[k]): now[k] = 0
	# until build 32 the map was on N and the sound on M: settings saved before then keep neither, unless one of them had been changed
	if not c.has_section_key("keys", "since") and now.map == KEY_N and now.mute == KEY_M: now.map = KEY_M; now.mute = KEY_N

static func to(c: ConfigFile) -> void:
	c.set_value("keys", "since", 32)
	for k: String in ALL: c.set_value("keys", k, now[k])
