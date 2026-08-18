extends Control


var recordingTime := 0.0

@onready var recDot: TextureRect = $Control/dot
@onready var timer: RichTextLabel = $Control/timer

func _process(delta: float) -> void:
	recordingTime += delta
	updateTimer()
	updateRecBlink()


func updateTimer() -> void:
	var totalSeconds := int(recordingTime)

	var hours = totalSeconds / 3600
	var minutes = (totalSeconds % 3600) / 60
	var seconds = totalSeconds % 60

	timer.text = "%02d:%02d:%02d" % [
		hours,
		minutes,
		seconds
	]


func updateRecBlink() -> void:
	var pulse := (sin(recordingTime * 4.0) + 1.0) * 0.5
	recDot.modulate.a = lerp(0.35, 1.0, pulse)
