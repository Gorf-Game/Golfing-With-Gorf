class_name Online extends Node
## Your player on the leaderboards, and the rounds you send there. The service behind it is Talo (docs.trytalo.com): everything that knows about it is in this file, so it can be swapped.
## One leaderboard, "rounds", holds every course: a round carries the name of its course as a prop, and Talo keeps each player's best for each course, afresh every month.
## A player is a name and a code the game makes up, which is the password at Talo. Both are kept in user://player.cfg, along with rounds that have not been sent yet.
signal changed

const FILE := "user://player.cfg"
const LIST := "rounds"
const PAGES := 4 ## at most this many pages of fifty when a leaderboard is read
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" ## of a code: none that look alike
const TIDY := "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789"
const AGAIN := 120.0 ## seconds until it tries again to send what it could not

static var base := "https://api.trytalo.com/v1"
static var key := "?" ## the game's own key, which anyone can read: assets/talo.txt

var name_ := "" ## your player, or nothing
var code := ""
var alias := 0
var id := ""
var waiting := {} ## course: {s = strokes, m = the month it was played in}, not sent yet
var lost := false ## Talo no longer knows your player and code
var asked := false ## whether you want to join, once
var _session := ""
var _sending := false
var _t := 0.0

## Whether there are leaderboards at all: not without a key.
static func on() -> bool:
	if key == "?": key = FileAccess.get_file_as_string("res://assets/talo.txt").strip_edges() if FileAccess.file_exists("res://assets/talo.txt") else ""
	return key != ""

func _ready() -> void:
	_load()
	send()

func _process(dt: float) -> void:
	_t += dt
	if _t > AGAIN: send()

func known() -> bool: return code != ""

static func month() -> String: return Time.get_datetime_string_from_system(true).left(7)

func _load() -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	name_ = str(c.get_value("player", "name", ""))
	code = str(c.get_value("player", "code", ""))
	alias = int(c.get_value("player", "alias", 0))
	id = str(c.get_value("player", "id", ""))
	asked = c.get_value("player", "asked", false) == true
	var w: Variant = c.get_value("rounds", "waiting", {})
	waiting = w if w is Dictionary else {}

func _save() -> void:
	var c := ConfigFile.new()
	c.set_value("player", "name", name_); c.set_value("player", "code", code); c.set_value("player", "alias", alias); c.set_value("player", "id", id)
	c.set_value("player", "asked", asked)
	c.set_value("rounds", "waiting", waiting)
	c.save(FILE)

# ---------- asking Talo ----------
## Returns {code = the HTTP code, or 0 if there was no answer, body = what it said}.
func _ask(method: int, path: String, body: Variant = null, mine := false) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = 12
	h.body_size_limit = 2000000
	add_child(h)
	var head := PackedStringArray(["Authorization: Bearer " + key, "Content-Type: application/json"])
	if mine: head.append_array(["x-talo-player: " + id, "x-talo-alias: %d" % alias, "x-talo-session: " + _session])
	if h.request(base + path, head, method, "" if body == null else JSON.stringify(body)) != OK:
		h.queue_free()
		return {code = 0, body = {}}
	var a: Array = await h.request_completed
	h.queue_free()
	var said: Variant = JSON.parse_string(a[3].get_string_from_utf8()) if a[3].size() else {}
	return {code = a[1] if a[0] == OK else 0, body = said if said is Dictionary else {}}

func _trouble(r: Dictionary) -> String:
	return "Could not reach the leaderboards. Check your internet and try again." if r.code == 0 else "The leaderboards are busy. Try again in a minute." if r.code == 429 or r.code >= 500 else "That did not work. Try again later."

func _take(r: Dictionary) -> bool:
	var a: Variant = r.body.get("alias")
	if r.code != 200 or not a is Dictionary or not a.get("player") is Dictionary or not r.body.get("sessionToken") is String: return false
	alias = int(a.id)
	id = str(a.player.id)
	_session = r.body.sessionToken
	lost = false
	return true

func _log_in(who: String, with: String) -> Dictionary:
	return await _ask(HTTPClient.METHOD_POST, "/players/auth/login", {identifier = who, password = with})

## Something only your player may do. Being logged in elsewhere ends it here, so it logs in again once.
func _mine(method: int, path: String, body: Variant) -> Dictionary:
	for i in 2:
		if _session == "":
			var r := await _log_in(name_, code)
			if not _take(r):
				if r.code == 401 or r.code == 403: lost = true
				return r
		var r := await _ask(method, path, body, true)
		if r.code != 401: return r
		_session = ""
	return {code = 401, body = {}}

# ---------- your player ----------
static func make_code() -> String:
	var out := ""
	var b := Crypto.new().generate_random_bytes(16)
	for i in 16: out += ("-" if i and i % 4 == 0 else "") + LETTERS[b[i] % 32]
	return out

## A code as it was typed, or out of a message.
static func tidy_code(s: String) -> String:
	var out := ""
	for c: String in s.to_upper():
		if c in TIDY and out.length() < 16: out += c
	return "-".join([out.substr(0, 4), out.substr(4, 4), out.substr(8, 4), out.substr(12, 4)]) if out.length() == 16 else ""

## Makes a player of this name. Returns what went wrong, or nothing.
func join(who: String) -> String:
	who = Party.tidy(who)
	if who.length() < 2: return "Choose a name of at least two letters."
	var c := make_code()
	var r := await _ask(HTTPClient.METHOD_POST, "/players/auth/register", {identifier = who, password = c, verificationEnabled = false})
	if r.body.get("errorCode") == "IDENTIFIER_TAKEN": return "Someone already plays as %s. Choose another name." % who
	if not _take(r): return _trouble(r)
	_become(who, c)
	return ""

## Your player from another computer.
func come_back(who: String, with: String) -> String:
	who = Party.tidy(who)
	with = tidy_code(with)
	if who == "" or with == "": return "Type your player name and all sixteen letters and numbers of the code."
	var r := await _log_in(who, with)
	if r.code in [400, 401, 403]: return "That name and code do not belong together."
	if not _take(r): return _trouble(r)
	_become(who, with)
	return ""

func _become(who: String, with: String) -> void:
	name_ = who
	code = with
	_save()
	changed.emit()
	send()

## Your player and its rounds go from the leaderboards, for good.
func leave() -> String:
	var r := await _mine(HTTPClient.METHOD_DELETE, "/players/auth", {currentPassword = code})
	if r.code != 204 and r.code != 200 and not lost: return _trouble(r)
	forget()
	return ""

## Only this computer forgets your player.
func forget() -> void:
	name_ = ""; code = ""; alias = 0; id = ""; _session = ""; lost = false; waiting = {}
	_save()
	changed.emit()

# ---------- rounds ----------
static func board(course: int) -> String: return Courses.ALL[course].name

## You have finished a round that counts.
func finished(course: int, strokes: int) -> void:
	var b := board(course)
	var was: Variant = waiting.get(b)
	if was is Dictionary and was.get("m") == month() and int(was.get("s", 999)) <= strokes: return
	waiting[b] = {s = strokes, m = month()}
	_save()
	send()

## Sends what is waiting. A round from a month that is over stays off this month's list.
func send() -> void:
	_t = 0
	if _sending or not on(): return
	for b: String in waiting.keys():
		if not waiting[b] is Dictionary or waiting[b].get("m") != month(): waiting.erase(b)
	if not known() or lost or waiting.is_empty(): return
	_sending = true
	for b: String in waiting.keys():
		var w: Dictionary = waiting[b]
		var r := await _mine(HTTPClient.METHOD_POST, "/leaderboards/%s/entries" % LIST, {score = int(w.s), props = [{key = "course", value = b}]})
		if r.code != 200: break
		if waiting.get(b) == w: waiting.erase(b) # not if you have played a better one since
	_sending = false
	_save()
	changed.emit()

## This month's best rounds on a course: {why = what went wrong, rows = [{n = name, s = strokes, at = place, me = whether it is you}]}.
func best(course: int) -> Dictionary:
	var found := {}
	for page in PAGES:
		var r := await _ask(HTTPClient.METHOD_GET, "/leaderboards/%s/entries?page=%d&propKey=course&propValue=%s" % [LIST, page, board(course).uri_encode()])
		if r.code != 200 or not r.body.get("entries") is Array: return {why = _trouble(r), rows = []}
		for e: Variant in r.body.entries: _read(e, board(course), found)
		if r.body.get("isLastPage", true): break
	var rows: Array = found.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s or a.s == b.s and a.n.naturalnocasecmp_to(b.n) < 0)
	for i in rows.size(): rows[i].at = rows[i - 1].at if i and rows[i].s == rows[i - 1].s else i + 1 # the same score, the same place
	return {why = "", rows = rows}

## Others can send anything: only what could be a round is shown.
func _read(e: Variant, course: String, found: Dictionary) -> void:
	if not e is Dictionary or not e.get("playerAlias") is Dictionary or not e.playerAlias.get("player") is Dictionary or not e.get("score") is float: return
	var on_it := false
	for p: Variant in e.get("props", []): on_it = on_it or p is Dictionary and p.get("key") == "course" and p.get("value") == course
	var who := Party.tidy(e.playerAlias.get("identifier"))
	var s := int(e.score)
	if not on_it or who == "" or s < 18 or s > 999 or s != e.score: return
	var p := str(e.playerAlias.player.get("id"))
	if found.has(p) and found[p].s <= s: return
	found[p] = {n = who, s = s, at = 0, me = id != "" and p == id}
