extends Control
## The smallest game with something to check: a title, a button that beeps, a pause key, a save.

var screen := "title"
var paused := false
var visits := 0
var start := Button.new()
var beep := AudioStreamPlayer.new()


func _ready() -> void:
	var file := ConfigFile.new()
	file.load("user://visits.cfg")
	visits = int(file.get_value("game", "visits", 0)) + 1
	file.set_value("game", "visits", visits)
	file.save("user://visits.cfg")

	start.text = "Start"
	start.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	start.custom_minimum_size = Vector2(240, 90)
	start.position -= Vector2(120, 45)
	start.pressed.connect(_on_start)
	add_child(start)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)
	for i in 11025:
		data.encode_s16(i * 2, int(sin(i * TAU * 440.0 / 22050.0) * 12000.0))
	wav.data = data
	beep.stream = wav
	add_child(beep)


func _on_start() -> void:
	screen = "game"
	start.hide()
	beep.play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and screen == "game":
		paused = not paused


func _process(_delta: float) -> void:
	WebStatus.report({
		"screen": screen, "paused": paused, "visits": visits,
		"start": WebStatus.rect(start),
	})
