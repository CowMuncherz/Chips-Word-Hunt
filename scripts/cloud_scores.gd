extends Node
## Copies high scores to the world table, a Google Sheet behind the script in cloud/Code.gs.
## Scores are always saved on the device first. Any the world table hasn't confirmed wait there
## and are tried again when the game is next opened, or along with the next request before that.

const HighScores := preload("res://scripts/high_scores.gd")

## The web app address from step 5 in cloud/Code.gs. Empty means no world scores.
const URL := "https://script.google.com/macros/s/AKfycbywuYJ5XgqZaWnN6y_b3iT2H-Yh4E_KilDwnR0Gt5zooCkA5dS6HyXf6SbDF86iIs--/exec"

signal updated  ## The world table answered, or couldn't be reached.

var busy := false
var failed := false  ## Whether the last try didn't get through.

var _url: String
var _scores: HighScores
var _http := HTTPRequest.new()
var _sending := []
var _redirected := false


func _init(scores: HighScores, url: String = URL) -> void:
	_scores = scores
	_url = url


func _ready() -> void:
	_http.timeout = 20.0
	_http.accept_gzip = false  # browsers unpack replies themselves
	_http.max_redirects = 0  # see _follow
	_http.request_completed.connect(_on_reply)
	add_child(_http)
	sync()


func is_on() -> bool:
	return _url != ""


## Sends any scores that are waiting and fetches the latest world table.
func sync() -> void:
	if not is_on() or busy:
		return
	_sending = _scores.unsent()
	_redirected = false
	# Plain text, because browsers would first ask permission for JSON and Google doesn't answer that.
	var error := _http.request(_url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify({ scores = _sending }))
	busy = error == OK
	failed = not busy


## Google answers from a second address. Browsers go there by themselves, but elsewhere Godot
## would repeat the first request's headers, which Google turns down, so ask for it afresh.
func _follow(headers: PackedStringArray) -> bool:
	for header in headers:
		if header.to_lower().begins_with("location:"):
			_redirected = true
			return _http.request(header.substr(9).strip_edges()) == OK
	return false


func _on_reply(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 302 and not _redirected and _follow(headers):
		return
	busy = false
	var json := JSON.new()
	var read := result == HTTPRequest.RESULT_SUCCESS and code == 200 and json.parse(body.get_string_from_utf8()) == OK
	var reply: Dictionary = json.data if read and json.data is Dictionary else {}
	if reply.get("ok") != true or not reply.get("world") is Dictionary:
		failed = true
		updated.emit()
		return
	_scores.mark_sent(_sending.map(func(entry: Dictionary) -> String: return entry.id), reply.world)
	if not _scores.unsent().is_empty():  # one was set while this was on its way
		sync()
	updated.emit()
