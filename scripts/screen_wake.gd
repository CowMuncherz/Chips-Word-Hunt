extends Node
## Keeps a phone or tablet from dimming its screen while the player is thinking.
## Godot's own keep-screen-on setting does nothing in browsers, so there this asks the browser.

const IDLE_LIMIT := 300.0  ## Seconds without a touch before the screen may sleep, so a forgotten game doesn't drain the battery.

## Browsers let go of the screen whenever the page is hidden, so it is asked for again on return.
## They can also say no, as some do to save power. Then the screen just dims as usual.
const SCRIPT := """(() => {
	if (!navigator.wakeLock) return;
	let wanted = false, asking = false, lock = null;
	const update = async () => {
		if (asking) return;
		if (!wanted) {
			if (lock) lock.release().catch(() => {});
			lock = null;
		} else if (!lock && document.visibilityState === 'visible') {
			asking = true;
			try {
				const got = await navigator.wakeLock.request('screen');
				lock = got;
				got.addEventListener('release', () => { if (lock === got) lock = null; });
			} catch {}
			asking = false;
			if (!wanted) update();
		}
	};
	document.addEventListener('visibilitychange', update);
	window.keepScreenAwake = (on) => { wanted = on; update(); };
})()"""

var playing := false  ## Whether a board is in play, with no card over it.

var _awake := false
var _idle := 0.0


func _ready() -> void:
	var on_web := OS.has_feature("web")
	set_process(on_web)
	set_process_input(on_web)
	if on_web:
		JavaScriptBridge.eval(SCRIPT, true)


func _process(delta: float) -> void:
	_idle += minf(delta, 1.0)  # time spent in another app doesn't count
	var awake := playing and _idle < IDLE_LIMIT
	if awake != _awake:
		_set_awake(awake)


func _input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	_idle = 0.0
	if _awake:  # in case the browser said no last time
		_set_awake(true)


func _set_awake(awake: bool) -> void:
	_awake = awake
	JavaScriptBridge.eval("window.keepScreenAwake?.(%s)" % awake, true)
