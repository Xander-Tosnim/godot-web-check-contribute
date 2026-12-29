class_name WebStatus
extends Object
## Tells godot-web-check (https://github.com/jeffrey-nz/godot-web-check) what the game is doing.
##
## Call report() every frame with whatever you want to check. In a web build whose address has
## ?web_check=1 it prints one "STATUS {json}" line to the browser's console, ten times a second.
## Everywhere else it does nothing.
##
##     func _process(_delta: float) -> void:
##         WebStatus.report({"screen": "title", "start": WebStatus.rect($Start)})
##
## In a release export it stays silent unless in_release is true, so players cannot read it.

static var in_release := false
## Seconds between two lines.
static var every := 0.1

static var _asked := false
static var _on := false
static var _next := 0


## Whether the page was opened by the checker.
static func on() -> bool:
	if not _asked:
		_asked = true
		if OS.has_feature("web"):
			_on = str(JavaScriptBridge.eval("location.search", true)).contains("web_check=1")
	return _on and (OS.is_debug_build() or in_release)


## Prints the status when it is due. "fps" is added when you do not give one.
static func report(status: Dictionary) -> void:
	if not on() or Time.get_ticks_msec() < _next:
		return
	_next = Time.get_ticks_msec() + int(every * 1000.0)
	var out := {"fps": Engine.get_frames_per_second()}
	out.merge(status, true)
	print("STATUS ", JSON.stringify(out))


## Where a control is on the page, as [x, y, width, height] in CSS pixels. Empty when it is hidden, so
## a check that presses it waits, then fails.
static func rect(control: Control) -> Array:
	if control == null or not control.is_visible_in_tree():
		return []
	return page_rect(control.get_viewport(), control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size))


## The same for a rectangle of your own, in the viewport's coordinates (an enemy, a door).
static func page_rect(viewport: Viewport, area: Rect2) -> Array:
	var r := viewport.get_screen_transform() * area
	var ratio := 1.0
	if OS.has_feature("web"):
		ratio = maxf(float(JavaScriptBridge.eval("window.devicePixelRatio || 1", true)), 0.01)
	return [r.position.x / ratio, r.position.y / ratio, r.size.x / ratio, r.size.y / ratio].map(
			func(v: float) -> float: return snappedf(v, 0.1))
