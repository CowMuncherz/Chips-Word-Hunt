extends Node
## Copies high scores to the world table, a Google Sheet behind the script in cloud/Code.gs.
## Scores are always saved on the device first. Any the world table hasn't confirmed are sent
## at the next chance: at startup, after a new score, and every minute until it works.

const HighScores := preload("res://scripts/high_scores.gd")

## The web app address from step 5 in cloud/Code.gs. Empty means no world scores.
const URL := ""
const RETRY_AFTER := 60.0

signal updated  ## The world table answered, or couldn't be reached.

var busy := false
var failed := false  ## Whether the last try didn't get through.

var _url: String
var _scores: HighScores
var _http := HTTPRequest.new()
var _retry := Timer.new()
var _sending := []


func _init(scores: HighScores, url: String = URL) -> void:
	_scores = scores
	_url = url


func _ready() -> void:
	_http.timeout = 20.0
	_http.accept_gzip = false  # browsers unpack replies themselves
	_http.request_completed.connect(_on_reply)
	add_child(_http)
	_retry.one_shot = true
	_retry.timeout.connect(sync)
	add_child(_retry)
	sync()


func is_on() -> bool:
	return _url != ""


## Sends any scores that are waiting and fetches the latest world table.
func sync() -> void:
	if not is_on() or busy:
		return
	_retry.stop()
	_sending = _scores.unsent()
	# Plain text, because browsers would first ask permission for JSON and Google doesn't answer that.
	var error := _http.request(_url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify({ scores = _sending }))
	busy = error == OK
	if not busy:
		_fail()


func _on_reply(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	var json := JSON.new()
	var read := result == HTTPRequest.RESULT_SUCCESS and code == 200 and json.parse(body.get_string_from_utf8()) == OK
	var reply: Dictionary = json.data if read and json.data is Dictionary else {}
	if reply.get("ok") != true or not reply.get("world") is Dictionary:
		_fail()
		updated.emit()
		return
	failed = false
	_scores.mark_sent(_sending.map(func(entry: Dictionary) -> String: return entry.id), reply.world)
	if not _scores.unsent().is_empty():  # one was set while this was on its way
		sync()
	updated.emit()


func _fail() -> void:
	failed = true
	if not _scores.unsent().is_empty():
		_retry.start(RETRY_AFTER)
